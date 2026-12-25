#!/usr/bin/env python3
"""Photographie chaque vue dans le visualiseur du site : web/thumbs/<vue>.webp (fond transparent).

vignettes.py           vues dont le modèle, les matières, l'éclaté ou la caméra ont changé depuis la vignette
vignettes.py --noter   retient l'état actuel comme déjà photographié, sans rien refaire
vignettes.py ID...     ces vues seulement
vignettes.py --tout    toutes (après un changement de matières ou de lumière)
"""
import hashlib, json, os, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); W = os.path.join(R, "web"); PORT = 8797
DOUX = ["chrt", "--idle", "0", "nice", "-n", "19", "ionice", "-c3", "taskset", "-c", os.environ.get("COEURS", "0,1")]
args = [a for a in sys.argv[1:] if a[0] != "-"]
site = json.load(open(f"{W}/site.json")); M = json.load(open(f"{W}/themes.json")); T = {t["id"]: t for t in M["themes"]}; prets = {i for i, t in T.items() if t.get("glb")}
ids = [t["id"] for r in site["rubriques"] for t in r["themes"] if t["id"] in prets]
out = lambda i: f"{W}/thumbs/{i}.webp"
NOTES = f"{W}/thumbs/.empreintes.json"; vu = json.load(open(NOTES)) if os.path.exists(NOTES) else {}
def empreinte(i):
    """ce qui se voit sur la photo : géométrie, matières, éclaté, caméra (pas les textes)"""
    t = T[i]; pieces = [[p["id"], p.get("explode"), p.get("contexte"), p.get("geo")] for p in t["pieces"]]
    mats = {g["mat"]: M["materiaux"].get(g["mat"]) for p in t["pieces"] for g in p["geo"]}
    return hashlib.sha1(open(f"{W}/models/{i}.glb", "rb").read() + json.dumps([pieces, mats, t.get("camera")], sort_keys=True).encode()).hexdigest()
def noter(l):
    vu.update({i: empreinte(i) for i in l}); json.dump(vu, open(NOTES, "w"), indent=0)
if "--noter" in sys.argv: noter(ids); sys.exit()
vieux = lambda i: not os.path.exists(out(i)) or vu.get(i) != empreinte(i)
faire = args or (ids if "--tout" in sys.argv else [i for i in ids if vieux(i)])

def photo(i):
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d:
        carte, logiciel = ["--ignore-gpu-blocklist", "--use-angle=vulkan"], ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"]
        essais = [(logiciel, 9000), (logiciel, 40000), (logiciel, 120000)] if os.environ.get("CHROME_LOGICIEL") else [(carte, 9000), (carte, 40000), (logiciel, 40000)]
        for gpu, budget in essais:                              # une vue lourde demande plus de temps avant d'apparaître
            p = f"{d}/v.png"
            try:
                subprocess.run(DOUX + ["google-chrome", "--headless=new", "--no-first-run", *gpu, f"--user-data-dir={d}/c", "--window-size=1200,900",
                                "--default-background-color=00000000", f"--virtual-time-budget={budget}", f"--screenshot={p}",
                                f"http://localhost:{PORT}/?vignette#/t/{i}"], capture_output=True, timeout=240)
            except subprocess.TimeoutExpired: continue
            if not os.path.exists(p): continue
            im = Image.open(p).convert("RGBA"); box = im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
            if not box or (box[2] - box[0]) * (box[3] - box[1]) < 40000: continue      # image vide : on essaie l'autre mode
            im = im.crop(box); im.thumbnail((640, 480), Image.LANCZOS); im.save(out(i), quality=80, alpha_quality=70, method=6)
            return i, os.path.getsize(out(i))
    return i, 0

if faire:
    srv = subprocess.Popen([sys.executable, f"{R}/serve.py", str(PORT)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); time.sleep(1)
    try:
        with ThreadPoolExecutor(1) as ex: res = list(ex.map(photo, faire))
    finally: srv.terminate()
    ko = [i for i, n in res if not n]; noter([i for i, n in res if n])
    print(f"vignettes : {len(res) - len(ko)} faites, {sum(n for _, n in res) // 1024} Ko" + (f" ; échecs : {', '.join(ko)}" if ko else ""))
    sys.exit(bool(ko))
