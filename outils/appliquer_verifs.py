#!/usr/bin/env python3
"""appliquer_verifs.py DOSSIER [VUE…] : applique DOSSIER/corrections.json aux manifestes, puis range les registres dans docs/refonte/verifs/.
Une correction dont le passage a changé entre-temps est signalée et laissée de côté."""
import json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); D = sys.argv[1]; vues = sys.argv[2:]
faites = set(); n = 0
for x in json.load(open(f"{D}/corrections.json")):
    if vues and x["vue"] not in vues: continue
    p = f"{R}/scad/themes/{x['vue']}.json"; t = open(p).read(); d = json.loads(t)
    o = next(q for q in d["pieces"] if q["id"] == x["piece"]); *ch, der = x["champ"].split(".")
    for k in ch: o = o[k]
    if o[der].count(x["ancien"]) != 1: print("laissée :", x["vue"], x["piece"], x["ancien"][:80]); continue
    o[der] = o[der].replace(x["ancien"], x["nouveau"]); n += 1; faites.add(x["vue"])
    k = re.match(r'\{\n( +)"', t); open(p, "w").write(json.dumps(d, ensure_ascii=False, indent=len(k.group(1)) if k else None) + ("\n" if t.endswith("\n") else ""))
os.makedirs(f"{R}/docs/refonte/verifs", exist_ok=True); r = 0
for f in sorted(os.listdir(D)):
    v = f[:-5]
    if not f.endswith(".json") or v == "corrections" or (vues and v not in vues) or not os.path.exists(f"{R}/scad/themes/{v}.json"): continue
    c = f"{R}/docs/refonte/verifs/{v}.json"; vieux = json.load(open(c)) if os.path.exists(c) else []; neuf = json.load(open(f"{D}/{f}"))
    cle = lambda x: (x["piece"], x["champ"], x["extrait"]); m = {cle(x): x for x in vieux}
    for x in neuf:                                   # nouvelle passe : les sources s'ajoutent, sans doublon
        a = m.get(cle(x)); urls = {s["url"] for s in x["sources"]}
        if a: x = {**x, "sources": x["sources"] + [s for s in a["sources"] if s["url"] not in urls]}
        m[cle(x)] = x
    json.dump(list(m.values()), open(c, "w"), ensure_ascii=False, indent=1); r += 1
print(n, "corrections,", r, "registres ; vues modifiées :", " ".join(sorted(faites)))
for f in os.listdir(f"{R}/docs/refonte/verifs"):          # un passage réécrit depuis n'est plus dans la fiche : sa ligne de registre part avec lui
    c = f"{R}/docs/refonte/verifs/{f}"; P = {p["id"]: p for p in json.load(open(f"{R}/scad/themes/{f}"))["pieces"]}
    def champ(x):
        o = P.get(x["piece"], {})
        for k in x["champ"].split("."): o = o.get(k, "") if isinstance(o, dict) else ""
        return o or ""
    a = json.load(open(c)); b = [x for x in a if x["extrait"] in champ(x)]
    if len(a) != len(b): json.dump(b, open(c, "w"), ensure_ascii=False, indent=1); print("registre", f, ":", len(a) - len(b), "passages périmés retirés")
