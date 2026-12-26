#!/usr/bin/env python3
"""appliquer_ecarts.py ECARTS.json : déplace des pièces dans l'éclaté (manifestes seulement, aucune forme recalculée).
Liste de {"vue", "piece", "forme" (null = pièce entière, sinon indice dans « geo »), "ancien", "nouveau"}.
Tout est contrôlé avant d'écrire : si une valeur actuelle ne correspond plus à « ancien », rien n'est modifié."""
import json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
E = json.load(open(sys.argv[1])); D = {}; faux = []
for x in E:
    f = f"{R}/scad/themes/{x['vue']}.json"
    d = D.setdefault(f, json.load(open(f)))
    p = next((p for p in d["pieces"] if p["id"] == x["piece"]), None)
    if p is None: faux.append(f"{x['vue']}/{x['piece']} : pièce inconnue"); continue
    cible = p if x["forme"] is None else p["geo"][x["forme"]]
    actuel = cible.get("explode", p.get("explode", [0, 0, 0]))
    if [round(v, 2) for v in actuel] != [round(v, 2) for v in x["ancien"]]:
        faux.append(f"{x['vue']}/{x['piece']}/{x['forme']} : {actuel} au lieu de {x['ancien']}"); continue
    cible["explode"] = x["nouveau"]
if faux: print("\n".join(faux)); sys.exit("rien n'a été modifié")
for f, d in D.items():
    brut = open(f).read(); k = re.match(r'\{\n( +)"', brut)      # garde la mise en forme du fichier
    t = f + ".tmp"
    with open(t, "w") as h: h.write(json.dumps(d, ensure_ascii=False, indent=len(k.group(1)) if k else None) + ("\n" if brut.endswith("\n") else ""))
    os.replace(t, f)
print(len(E), "écarts appliqués ;", " ".join(sorted(os.path.basename(f)[:-5] for f in D)))
