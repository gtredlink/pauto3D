#!/usr/bin/env python3
"""Compacte les modèles pour la mise en ligne.

    python3 pack.py                  # un .glb (+ .glb.gz) par thème prêt, dans web/models/
    python3 pack.py --dist dist      # en plus : dossier de déploiement sans les STL de travail

Pour chaque thème, tous les STL (un par morceau de géométrie) sont réunis dans un seul fichier glTF binaire :
- sommets fusionnés (un STL répète chaque sommet pour chaque triangle) et triangles indexés ;
- positions quantifiées sur 16 bits par morceau (extension standard KHR_mesh_quantization, lue nativement
  par three.js) : la boîte englobante du morceau est découpée en 65 535 pas, soit moins de 0,1 mm d'erreur ;
- un nœud par morceau, nommé « <pièce>__<n> » comme le STL d'origine ; la translation et l'échelle du nœud
  déquantifient les positions.
Le repère reste celui d'OpenSCAD (mm, Z vers le haut) : c'est un format interne au visualiseur.
"""
import hashlib
import gzip, json, os, shutil, struct, sys
import numpy as np

ROOT = os.path.dirname(os.path.abspath(__file__))
WEB = os.path.join(ROOT, "web")


def read_stl(path):
    data = open(path, "rb").read()
    n = struct.unpack_from("<I", data, 80)[0]
    rec = np.frombuffer(data, dtype=[("n", "<f4", 3), ("v", "<f4", (3, 3)), ("a", "<u2")], count=n, offset=84)
    return rec["v"].reshape(-1, 3)


def index_mesh(tri_vertices):
    """fusion des sommets identiques (à 1 µm près) -> (sommets uniques, indices)"""
    key = np.round(tri_vertices.astype(np.float64) * 1000).astype(np.int64)
    uniq, inverse = np.unique(key, axis=0, return_inverse=True)
    return uniq.astype(np.float64) / 1000, inverse.reshape(-1).astype(np.uint32)


def pad4(b):
    return b + b"\0" * (-len(b) % 4)


def pack_theme(theme):
    """écrit web/models/<id>.glb et .glb.gz ; renvoie (octets STL, octets GLB, octets gzip)"""
    nodes, meshes, accessors, views, blob = [], [], [], [], bytearray()
    stl_bytes = 0

    def add_view(data, target):
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), "target": target})
        blob.extend(pad4(data))
        return len(views) - 1

    for p in theme["pieces"]:
        for i, g in enumerate(p["geo"]):
            path = os.path.join(WEB, g["file"])
            if not os.path.exists(path):
                raise FileNotFoundError(path)
            stl_bytes += os.path.getsize(path)
            verts, idx = index_mesh(read_stl(path))
            lo, hi = verts.min(axis=0), verts.max(axis=0)
            span = np.where(hi - lo > 1e-9, hi - lo, 1.0)
            q = np.round((verts - lo) / span * 65535).astype(np.uint16)           # positions normalisées 0..1
            pos_view = add_view(q.tobytes(), 34962)
            accessors.append({"bufferView": pos_view, "componentType": 5123, "normalized": True, "count": len(q),
                              "type": "VEC3", "min": q.min(axis=0).tolist(), "max": q.max(axis=0).tolist()})
            pos_acc = len(accessors) - 1
            if len(q) < 65536:
                ib, ct = idx.astype(np.uint16).tobytes(), 5123
            else:
                ib, ct = idx.astype(np.uint32).tobytes(), 5125
            idx_view = add_view(ib, 34963)
            accessors.append({"bufferView": idx_view, "componentType": ct, "count": len(idx), "type": "SCALAR"})
            meshes.append({"primitives": [{"attributes": {"POSITION": pos_acc}, "indices": len(accessors) - 1}]})
            nodes.append({"name": f"{p['id']}__{i}", "mesh": len(meshes) - 1,
                          "translation": lo.tolist(), "scale": span.tolist()})

    gltf = {"asset": {"version": "2.0", "generator": "openscad_models/pack.py"},
            "extensionsUsed": ["KHR_mesh_quantization"], "extensionsRequired": ["KHR_mesh_quantization"],
            "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes,
            "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    bin_ = bytes(blob)
    glb = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bin_)) \
        + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(bin_), 0x004E4942) + bin_
    out = os.path.join(WEB, "models", f"{theme['id']}.glb")
    open(out, "wb").write(glb)
    gz = gzip.compress(glb, compresslevel=9, mtime=0)
    open(out + ".gz", "wb").write(gz)
    return stl_bytes, len(glb), len(gz)


def mark_packed(manifest):
    """ajoute « glb » aux thèmes dont le fichier compacté est à jour (plus récent que tous leurs STL)"""
    for t in manifest["themes"]:
        glb = os.path.join(WEB, "models", f"{t['id']}.glb")
        stls = [os.path.join(WEB, g["file"]) for p in t["pieces"] for g in p["geo"]]
        fresh = os.path.exists(glb) and all(os.path.exists(f) and os.path.getmtime(f) <= os.path.getmtime(glb) for f in stls)
        if fresh: t["glb"] = f"models/{t['id']}.glb"; t["glb_octets"] = os.path.getsize(glb); t["glb_v"] = hashlib.sha1(open(glb, "rb").read()).hexdigest()[:10]   # taille réelle (barre de progression) et empreinte (URL versionnée, jamais de vieux modèle en cache)
        else: t.pop("glb", None); t.pop("glb_octets", None); t.pop("glb_v", None)


def main():
    manifest = json.load(open(os.path.join(WEB, "themes.json")))
    tot = [0, 0, 0]
    for t in manifest["themes"]:
        if not t.get("pret"):
            print(f"  {t['id']}: pas prêt, ignoré")
            continue
        glb = os.path.join(WEB, "models", f"{t['id']}.glb")
        stls = [os.path.join(WEB, g["file"]) for p in t["pieces"] for g in p["geo"]]
        if "--force" not in sys.argv and os.path.exists(glb + ".gz") and all(os.path.getmtime(f) <= os.path.getmtime(glb) for f in stls):
            g, z = os.path.getsize(glb), os.path.getsize(glb + ".gz")
            s = sum(os.path.getsize(f) for f in stls)
            tot = [a + b for a, b in zip(tot, (s, g, z))]
            continue                                              # déjà compacté et à jour
        s, g, z = pack_theme(t)
        tot = [a + b for a, b in zip(tot, (s, g, z))]
        print(f"  {t['id']:24} STL {s/1e6:6.1f} Mo -> glb {g/1e6:5.2f} Mo -> gzip {z/1e6:5.2f} Mo")
    print(f"TOTAL  STL {tot[0]/1e6:.1f} Mo -> glb {tot[1]/1e6:.1f} Mo -> gzip {tot[2]/1e6:.1f} Mo")
    mark_packed(manifest)
    tmp = os.path.join(WEB, "themes.json.tmp")
    json.dump(manifest, open(tmp, "w"), ensure_ascii=False, indent=1); os.replace(tmp, os.path.join(WEB, "themes.json"))

    if "--dist" in sys.argv:
        dist = os.path.abspath(sys.argv[sys.argv.index("--dist") + 1])
        if os.path.exists(dist):
            shutil.rmtree(dist)
        os.makedirs(os.path.join(dist, "models")); os.makedirs(os.path.join(dist, "thumbs"))
        for f in ("index.html", "app.js", "style.css", "theme-init.js", "matieres.js", "site.json", "themes.json"):
            shutil.copy2(os.path.join(WEB, f), dist)
        shutil.copytree(os.path.join(WEB, "vendor"), os.path.join(dist, "vendor"))          # three.js hébergé localement
        for t in manifest["themes"]:
            if t.get("pret"):
                for ext in (".glb", ".glb.gz"):
                    shutil.copy2(os.path.join(WEB, "models", t["id"] + ext), os.path.join(dist, "models"))
                img = os.path.join(WEB, "thumbs", t["id"] + ".webp")
                if os.path.exists(img):
                    shutil.copy2(img, os.path.join(dist, "thumbs"))
        size = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(dist) for f in fs if not f.endswith(".gz"))
        gz = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(dist) for f in fs if f.endswith(".gz"))
        print(f"dossier de déploiement : {dist} — {size/1e6:.1f} Mo (dont modèles .glb), versions gzip {gz/1e6:.1f} Mo")


if __name__ == "__main__":
    main()
