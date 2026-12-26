#!/usr/bin/env python3
"""couverture_sources.py [VUE…] : pour chaque vue, combien de passages chiffrés des fiches sont vérifiés, et par combien de sources indépendantes.
Lit docs/refonte/verifs/<vue>.json (reste sur le poste) : liste de {"piece","champ","extrait","verdict","sources":[{"url","type"}]}.
verdict : confirme, corrige, nuance, non_verifie. Un passage compte double s'il a deux sources de domaines différents."""
import glob, json, os, re, sys
from urllib.parse import urlparse
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); CH = ("precision", "conseil", "qte", "position")
NB = re.compile(r"\d[\d  ]*(?:[.,]\d+)?\s*(?:à|et|-|–)?\s*(?:\d+(?:[.,]\d+)?)?\s*(?:mm²|mm|cm|µm|m\b|km/h|km|bar|psi|N·m|Nm|kN|V\b|kV|A\b|mA|kA|kWh|kW|W\b|Ω|kΩ|MΩ|°C|°|L\b|ml|g\b|kg|t\b|%|min\b|minutes|heures|h\b|jours|mois|ans|tr/min|tours?\b|dents|Hz|kHz)")
def textes(p):
    for c in CH:
        if isinstance(p.get(c), str): yield c, p[c]
    for m, s in (p.get("selon") or {}).items():
        for c in CH:
            if isinstance(s.get(c), str): yield f"selon.{m}.{c}", s[c]
tot = [0, 0, 0, 0]; lignes = []
for f in sorted(glob.glob(f"{R}/scad/themes/*.json")):
    v = os.path.basename(f)[:-5]
    if (sys.argv[1:] and v not in sys.argv[1:]) or v.startswith("vehicule"): continue
    V = f"{R}/docs/refonte/verifs/{v}.json"; faits = json.load(open(V)) if os.path.exists(V) else []; n = un = deux = perdu = 0
    for p in json.load(open(f))["pieces"]:
        for c, t in textes(p):
            for m in NB.finditer(t):
                if re.search(r"représenté", t[max(0, m.start() - 160):m.start()], re.I): continue      # cote de notre modèle : rien à sourcer
                if re.fullmatch(r"(12|48)\s*V", m.group().strip()): continue      # nom de réseau : rien à sourcer
                n += 1; best = 0
                for x in faits:
                    if x["piece"] != p["id"] or x["champ"] != c or x["verdict"] == "non_verifie": continue
                    i = t.find(x["extrait"])
                    if i >= 0 and i <= m.start() < i + len(x["extrait"]): best = max(best, len({urlparse(s["url"]).netloc.removeprefix("www.") for s in x["sources"]}))
                un += best == 1; deux += best >= 2
    for x in faits:
        p = next((p for p in json.load(open(f))["pieces"] if p["id"] == x["piece"]), {}); perdu += x["extrait"] not in dict(textes(p)).get(x["champ"], "")
    lignes.append((deux / n if n else 1, f"{v:38} {n:4} chiffrés, {deux:4} à deux sources, {un:4} à une, {n - un - deux:4} sans" + (f" ; {perdu} extraits introuvables" if perdu else "")))
    for i, k in enumerate((n, deux, un, n - un - deux)): tot[i] += k
for _, l in sorted(lignes): print(l)
print("TOTAL %d chiffrés, %d à deux sources, %d à une, %d sans" % tuple(tot))
