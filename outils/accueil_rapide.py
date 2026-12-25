#!/usr/bin/env python3
"""accueil_rapide.py MODULE… : refabrique seulement les formes de l'accueil dont l'appel commence par un des noms donnés,
sans relire toute la voiture, et les copie dans les quatre motorisations ; lancer ensuite build.py vehicule vehicule_diesel vehicule_ev vehicule_hybride.
Exemple : outils/accueil_rapide.py atelier_ conso_ hab_ecran"""
import json, os, subprocess, sys, tempfile, shutil
from concurrent.futures import ThreadPoolExecutor
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, R); import build
V = ("vehicule", "vehicule_diesel", "vehicule_ev", "vehicule_hybride"); cibles = {}
for v in V:
    for p in json.load(open(f"{R}/scad/themes/{v}.json"))["pieces"]:
        for i, g in enumerate(p["geo"]):
            if g["call"].startswith(tuple(sys.argv[1:])): cibles.setdefault(g["call"], []).append(f"{R}/web/models/{v}/{p['id']}__{i}.stl")
def faire(c):
    src = "vehicule_atelier" if c.startswith(("atelier_", "conso_", "pont_")) else "vehicule_equipement"
    with tempfile.TemporaryDirectory() as t:
        open(f"{t}/p.scad", "w").write(f"include <{R}/scad/common.scad>\ninclude <{R}/scad/{src}.scad>\n{c}\n")
        r = subprocess.run(build.NICE + [build.OPENSCAD, "-o", f"{t}/a.stl", f"{t}/p.scad"], capture_output=True, text=True)
        if r.returncode or "WARNING" in r.stderr: return f"ERREUR {c} {r.stderr[-300:]}"
        n = build.ascii_to_binary(f"{t}/a.stl", f"{t}/b.stl")
        for d in cibles[c]: shutil.copy(f"{t}/b.stl", d); open(os.path.join(os.path.dirname(d), "." + os.path.basename(d)[:-4] + ".call"), "w").write(c)
    return f"{c} {n}"
with ThreadPoolExecutor(2) as x: print("\n".join(x.map(faire, cibles)))
