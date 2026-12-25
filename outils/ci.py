#!/usr/bin/env python3
"""Chaîne de publication (GitHub Actions, .github/workflows/site.yml). Seules les vues dont la géométrie a changé sont refabriquées.

ci.py plan PUBLIE [--tout]   liste (JSON) des vues à fabriquer ; PUBLIE est une copie de la branche gh-pages
ci.py monter PUBLIE NEUFS    remplit web/ : modèles repris de PUBLIE ou, s'ils sont refabriqués, de NEUFS ; écrit web/themes.json et web/site.json
ci.py site DOSSIER           écrit le site prêt à servir par GitHub Pages
"""
import base64, glob, gzip, hashlib, json, os, re, shutil, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, R); import build
W = f"{R}/web"; sha = lambda b: hashlib.sha1(b).hexdigest(); lire = lambda f: open(f, "rb").read()

def geometrie(t):
    """tout ce qui décide des formes : sources OpenSCAD incluses, appels dans l'ordre, programme de compactage"""
    h = hashlib.sha1(lire(f"{R}/pack.py"))
    for f in sorted(build.scad_deps(t["scad"])): h.update(os.path.basename(f).encode() + lire(f))
    h.update(json.dumps([[p["id"], [g["call"] for g in p["geo"]]] for p in t["pieces"]]).encode()); return h.hexdigest()

def manifeste():
    m, site = build.load_manifest(); return m, site, {t["id"]: geometrie(t) for t in m["themes"]}

def plan(publie, tout):
    g = manifeste()[2]; f = f"{publie}/empreintes.json"; vu = json.load(open(f)) if os.path.exists(f) else {}
    print(json.dumps([i for i in g if tout or vu.get(i) != g[i] or not os.path.exists(f"{publie}/models/{i}.glb.gz")]))

def monter(publie, neufs):
    m, site, _ = manifeste(); os.makedirs(f"{W}/models", exist_ok=True); os.makedirs(f"{W}/thumbs", exist_ok=True)
    for f in glob.glob(f"{publie}/thumbs/*.webp") + glob.glob(f"{publie}/thumbs/.empreintes.json"): shutil.copy(f, f"{W}/thumbs/")
    for t in m["themes"]:
        i = t["id"]; src = next((f for f in (f"{neufs}/{i}.glb.gz", f"{publie}/models/{i}.glb.gz") if os.path.exists(f)), None)
        if not src: sys.exit(f"modèle absent : {i}")
        z = lire(src); b = gzip.decompress(z); open(f"{W}/models/{i}.glb.gz", "wb").write(z); open(f"{W}/models/{i}.glb", "wb").write(b)
        for p in t["pieces"]:
            for n, g in enumerate(p["geo"]): g["file"] = f"models/{i}/{p['id']}__{n}.stl"
        t.update(pret=True, glb=f"models/{i}.glb", glb_octets=len(b), glb_v=sha(b)[:10])
    build.write_json_atomic(f"{W}/themes.json", m); build.write_json_atomic(f"{W}/site.json", site)

def site(d):
    shutil.rmtree(d, ignore_errors=True); os.makedirs(f"{d}/models"); os.makedirs(f"{d}/thumbs"); shutil.copytree(f"{W}/vendor", f"{d}/vendor")
    m = json.load(open(f"{W}/themes.json")); g = manifeste()[2]
    for t in m["themes"]:
        i = t["id"]
        if not t.get("glb"): sys.exit(f"vue pas prête : {i}")
        shutil.copy(f"{W}/models/{i}.glb.gz", f"{d}/models/"); t["glb"] += ".gz"
        if not os.path.exists(f"{W}/thumbs/{i}.webp"): sys.exit(f"vignette absente : {i}")
        shutil.copy(f"{W}/thumbs/{i}.webp", f"{d}/thumbs/")
    shutil.copy(f"{W}/thumbs/.empreintes.json", f"{d}/thumbs/"); shutil.copy(f"{W}/site.json", d); shutil.copy(f"{R}/LICENSE", d)
    for t in m["themes"]:                                                   # sources (leurs adresses citent des marques) et appels OpenSCAD : inutiles au visiteur
        t.pop("sources", None)
        for p in t["pieces"]:
            p.pop("sources", None)
            for q in p["geo"]: q.pop("call", None)
    json.dump(m, open(f"{d}/themes.json", "w"), ensure_ascii=False, separators=(",", ":")); json.dump(g, open(f"{d}/empreintes.json", "w"), indent=0)
    for f in ("matieres.js", "style.css", "theme-init.js", "apercu.jpg"): shutil.copy(f"{W}/{f}", d)
    v = lambda f: sha(lire(f"{d}/{f}"))[:10]                                # une empreinte dans l'adresse : jamais un ancien script avec une page neuve
    open(f"{d}/app.js", "w").write(open(f"{W}/app.js").read().replace("./matieres.js", f"./matieres.js?v={v('matieres.js')}"))
    s = open(f"{W}/index.html").read()
    for f in ("app.js", "style.css", "theme-init.js"): s = s.replace(f'"{f}"', f'"{f}?v={v(f)}"')
    (table,) = re.findall(r'<script type="importmap">(.*?)</script>', s, re.S); e = base64.b64encode(hashlib.sha256(table.encode()).digest()).decode()
    s = s.replace('<meta charset="utf-8">', f'''<meta charset="utf-8">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'self' 'sha256-{e}'; style-src 'self'; img-src 'self' data:; connect-src 'self'; font-src 'self'; base-uri 'none'; form-action 'none'; object-src 'none'">
<meta name="referrer" content="no-referrer">''', 1)
    open(f"{d}/index.html", "w").write(s); open(f"{d}/.nojekyll", "w").close()
    print(f"{len(m['themes'])} vues, {sum(os.path.getsize(os.path.join(a, f)) for a, _, l in os.walk(d) for f in l) / 1e6:.0f} Mo")

a = sys.argv[1:]
if a[0] == "plan": plan(a[1], "--tout" in a)
elif a[0] == "monter": monter(a[1], a[2])
elif a[0] == "site": site(a[1])
