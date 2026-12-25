#!/usr/bin/env python3
"""Fabrique les modèles web à partir des sources OpenSCAD.

    python3 build.py                 # tous les thèmes
    python3 build.py embiellage      # un seul thème
    python3 build.py --force         # ignore le cache

Pour chaque morceau de géométrie déclaré dans scad/themes.json :
  OpenSCAD exporte un STL (ASCII), converti ici en STL binaire (5 à 6 fois plus léger)
  dans web/models/<thème>/<pièce>__<n>.stl.
Manifestes : scad/materiaux.json + scad/themes/<thème>.json (un fichier par thème, qui peut
ajouter ses propres matériaux sous la clé "materiaux") ; l'ordre et les rubriques viennent de
scad/site.json. Le tout est réuni dans web/themes.json et web/site.json.
Un morceau n'est refait que si sa source .scad (ou un fichier qu'elle inclut) est plus récente que son STL.
"""
import json, os, re, shutil, struct, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor, as_completed
import numpy as np

ROOT = os.path.dirname(os.path.abspath(__file__))
SCAD = os.path.join(ROOT, "scad")
WEB = os.path.join(ROOT, "web")
OPENSCAD = shutil.which("openscad-nightly") or shutil.which("openscad")
# OpenSCAD en priorité minimale (CPU et disque) pour ne pas gêner le reste du poste,
# et au plus la moitié des cœurs en parallèle.
NICE = ["chrt", "--idle", "0", "nice", "-n", "19", "ionice", "-c3", "taskset", "-c", os.environ.get("COEURS", "0,1")]      # ne tourne que sur le temps libre du processeur, 2 cœurs au plus
# 2 à 3 modélisations peuvent tourner en même temps : chacune se limite à un quart des cœurs (2 sur 8)
WORKERS = int(os.environ.get("BUILD_WORKERS", 1))


def ascii_to_binary(src, dst):
    txt = open(src, "r", encoding="ascii", errors="ignore").read()
    v = np.array(re.findall(r"vertex\s+(\S+)\s+(\S+)\s+(\S+)", txt), dtype=np.float32).reshape(-1, 3, 3)
    n = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    rec = np.zeros(len(v), dtype=[("n", "<f4", 3), ("v", "<f4", (3, 3)), ("a", "<u2")])
    rec["n"], rec["v"] = n, v
    with open(dst, "wb") as f:
        f.write(b"openscad_models".ljust(80, b" "))
        f.write(struct.pack("<I", len(v)))
        f.write(rec.tobytes())
    return len(v)


def scad_deps(name, seen=None):
    """fichier .scad + tout ce qu'il inclut (include/use), récursivement"""
    seen = seen if seen is not None else set()
    path = os.path.join(SCAD, name)
    if path in seen or not os.path.exists(path):
        return seen
    seen.add(path)
    for inc in re.findall(r"(?:include|use)\s*<([^>]+)>", open(path).read()):
        scad_deps(os.path.basename(inc), seen)
    return seen


def write_json_atomic(path, data):
    tmp = path + f".{os.getpid()}.tmp"
    with open(tmp, "w") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
    os.replace(tmp, path)


def load_manifest():
    materiaux = json.load(open(os.path.join(SCAD, "materiaux.json")))
    site = json.load(open(os.path.join(SCAD, "site.json")))
    order = [t["id"] for r in site["rubriques"] for t in r["themes"]]
    themes = {}
    for f in sorted(os.listdir(os.path.join(SCAD, "themes"))):
        if f.endswith(".json"):
            t = json.load(open(os.path.join(SCAD, "themes", f)))
            materiaux.update(t.pop("materiaux", {}))
            themes[t["id"]] = t
    ordered = [themes[i] for i in order if i in themes] + [t for i, t in themes.items() if i not in order]
    return {"materiaux": materiaux, "themes": ordered}, site


def build_piece(theme, piece_id, idx, call, force):
    out_dir = os.path.join(WEB, "models", theme["id"])
    os.makedirs(out_dir, exist_ok=True)
    dst = os.path.join(out_dir, f"{piece_id}__{idx}.stl")
    src_mtime = max(os.path.getmtime(p) for p in scad_deps(theme["scad"]))
    key = os.path.join(out_dir, f".{piece_id}__{idx}.call")
    same_call = os.path.exists(key) and open(key).read() == call
    if not force and same_call and os.path.exists(dst) and os.path.getmtime(dst) > src_mtime:
        return dst, None, 0.0
    t0 = time.time()
    with tempfile.TemporaryDirectory() as tmp:
        wrapper = os.path.join(tmp, "piece.scad")
        with open(wrapper, "w") as f:
            f.write(f"include <{os.path.join(SCAD, theme['scad'])}>\n{call}\n")
        raw = os.path.join(tmp, "piece.stl")
        r = subprocess.run(NICE + [OPENSCAD, "-o", raw, wrapper], capture_output=True, text=True)
        if r.returncode != 0 or not os.path.exists(raw):
            raise RuntimeError(f"{theme['id']}/{piece_id}: {call}\n{r.stderr[-2000:]}")
        tris = ascii_to_binary(raw, dst)
    open(key, "w").write(call)
    return dst, tris, time.time() - t0


def thumb_alpha(path):
    """rend transparent le fond uni de l'aperçu OpenSCAD (couleur du coin), avec un bord adouci"""
    from PIL import Image
    import numpy as np
    im = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    bg = im[2, 2]
    d = np.abs(im - bg).max(axis=2)
    alpha = np.clip((d - 4) * 12, 0, 255).astype(np.uint8)
    out = Image.fromarray(np.dstack([im.astype(np.uint8), alpha]), "RGBA")
    box = out.getbbox()                                   # recadrage sur la pièce, avec une marge de 6 %
    if box:
        w, h = box[2] - box[0], box[3] - box[1]; m = int(max(w, h) * 0.06)
        out = out.crop((max(box[0]-m, 0), max(box[1]-m, 0), min(box[2]+m, out.width), min(box[3]+m, out.height)))
    out.save(path)


def build_thumb(theme, materiaux, force):
    """vignette PNG de la vue éclatée (aperçu OpenSCAD, couleurs des matériaux)"""
    out = os.path.join(WEB, "thumbs", f"{theme['id']}.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    stls = [os.path.join(WEB, g["file"]) for p in theme["pieces"] for g in p["geo"]]
    newest = max([os.path.getmtime(f) for f in stls if os.path.exists(f)] + [0])
    if not force and os.path.exists(out) and os.path.getmtime(out) > newest:
        return "cache"
    lines = [f"include <{os.path.join(SCAD, theme['scad'])}>"]
    for p in theme["pieces"]:
        for g in p["geo"]:
            m = materiaux.get(g["mat"], {"color": [0.6, 0.6, 0.6]})
            r, gg, b = m["color"]; a = max(m.get("opacity", 1), 0.25)
            e = g.get("explode", p["explode"])
            lines.append(f"color([{r},{gg},{b},{a}]) translate([{e[0]},{e[1]},{e[2]}]) {g['call']}")
    d = [x * 1000 for x in theme.get("camera", [-0.62, -0.82, 0.5])]
    with tempfile.TemporaryDirectory() as tmp:
        wrapper = os.path.join(tmp, "thumb.scad")
        open(wrapper, "w").write("\n".join(lines) + "\n")
        r = subprocess.run(NICE + [OPENSCAD, "-o", out, "--imgsize=800,600", "--projection=p", "--colorscheme=Tomorrow",
                            f"--camera={d[0]},{d[1]},{d[2]},0,0,0", "--autocenter", "--viewall", wrapper],
                           capture_output=True, text=True, timeout=300)
    if r.returncode == 0 and os.path.exists(out):
        thumb_alpha(out)
    return "ok" if r.returncode == 0 and os.path.exists(out) else f"échec ({r.stderr.strip().splitlines()[-1:]})"


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    force = "--force" in sys.argv
    manifest, site = load_manifest()
    jobs = []
    for theme in manifest["themes"]:
        if args and theme["id"] not in args:
            continue
        for p in theme["pieces"]:
            for i, g in enumerate(p["geo"]):
                g["file"] = f"models/{theme['id']}/{p['id']}__{i}.stl"
                jobs.append((theme, p["id"], i, g["call"]))
    print(f"OpenSCAD : {OPENSCAD} — {len(jobs)} morceaux")
    errors = 0
    with ThreadPoolExecutor(max_workers=WORKERS) as ex:
        futs = {ex.submit(build_piece, t, pid, i, c, force): (t["id"], pid, i) for t, pid, i, c in jobs}
        for fut in as_completed(futs):
            tid, pid, i = futs[fut]
            try:
                dst, tris, dt = fut.result()
                state = "cache" if tris is None else f"{tris:>7} triangles  {dt:5.1f} s"
                print(f"  {tid}/{pid}__{i}: {state}")
            except Exception as e:
                errors += 1
                print(f"  ERREUR {e}", file=sys.stderr)
    for t in manifest["themes"]:
        if args and t["id"] not in args:
            continue
        try:
            pass                                          # vignettes : photographiées dans le visualiseur par outils/vignettes.py
        except Exception as e:
            print(f"  vignette {t['id']}: échec ({e})")
    # Le manifeste web décrit tous les thèmes. Il est relu ici (et non réutilisé depuis le début du
    # lancement) car d'autres fabrications ont pu modifier des manifestes entre-temps ; un thème n'est
    # « prêt » que si tous ses fichiers STL existent.
    manifest, site = load_manifest()
    for t in manifest["themes"]:
        files = []
        for p in t["pieces"]:
            for i, g in enumerate(p["geo"]):
                g["file"] = f"models/{t['id']}/{p['id']}__{i}.stl"
                files.append(os.path.join(WEB, g["file"]))
        t["pret"] = all(os.path.exists(f) for f in files)
    # modèles compactés pour la mise en ligne (pack.py) : thèmes fabriqués à ce lancement, puis marquage
    import pack
    for t in manifest["themes"]:
        if t["pret"] and (not args or t["id"] in args):
            try:
                s, g, z = pack.pack_theme(t)
                print(f"  compactage {t['id']}: {s/1e6:.1f} Mo -> {g/1e6:.2f} Mo (gzip {z/1e6:.2f} Mo)")
            except Exception as e:
                print(f"  compactage {t['id']}: échec ({e})")
    pack.mark_packed(manifest)
    write_json_atomic(os.path.join(WEB, "themes.json"), manifest)
    write_json_atomic(os.path.join(WEB, "site.json"), site)
    size = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(os.path.join(WEB, "models")) for f in fs if f.endswith(".stl"))
    print(f"web/models : {size/1e6:.1f} Mo au total" + (f" — {errors} erreur(s)" if errors else ""))
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
