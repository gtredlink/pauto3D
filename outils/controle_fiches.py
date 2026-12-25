#!/usr/bin/env python3
"""Contrôle de cohérence de toutes les fiches : champs vides, pièces associées inconnues, repères en double,
même pièce sous deux noms ou vendue par deux canaux selon la vue, vue non déclarée, valeurs qui se contredisent.
Sortie 1 s'il reste une anomalie ; les simples écarts à relire sont marqués « à relire »."""
import collections, glob, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(R)
site = json.load(open("scad/site.json")); T = {}
for f in sorted(glob.glob("scad/themes/*.json")): d = json.load(open(f)); T[d["id"]] = d
COMMUNS = set(json.load(open("scad/materiaux.json"))).union(*(json.load(open(f)).get("materiaux", {}) for f in glob.glob("scad/themes/*.json")))      # build.py les met tous en commun
declares = {t["id"] for r in site["rubriques"] for t in r["themes"] if not t.get("a_venir")}; voitures = {m["vehicule"] for m in site["motorisations"]}
ko, lire = [], []
for t in sorted(set(T) - declares - voitures): ko.append(f"{t} : vue fabriquée mais absente du site")
for t in sorted(declares - set(T)): ko.append(f"{t} : déclarée dans le site, sans manifeste")
rub = {r["id"] for r in site["rubriques"]}
for r in site["rubriques"]:                       # une vue proposée dans une motorisation y montre au moins une pièce
    for t in r["themes"]:
        for m in (m["id"] for m in site["motorisations"]):
            if t["id"] in T and all(m in x.get("motorisations", [m]) for x in (r, t)) and not any(m in p.get("motorisations", [m]) and any(m in g.get("motorisations", [m]) for g in p["geo"]) for p in T[t["id"]]["pieces"] if not p.get("contexte")): ko.append(f"{t['id']} : vue vide en {m}")
canal = lambda c: re.sub(r"\([^)]*\)", "", c or "").split(";")[0].split(",")[0].strip().replace("  ", " ")
L, mots = collections.defaultdict(dict), collections.defaultdict(set)
for t, d in T.items():
    ids = {p["id"] for p in d["pieces"]}; nums = [p["num"] for p in d["pieces"] if p.get("num") and not p.get("contexte")]
    if len(nums) != len(set(nums)): ko.append(f"{t} : deux pièces ont le même repère")
    for p in d["pieces"]:
        if t in voitures and p.get("rubrique") and p["rubrique"] not in rub: ko.append(f"{t}/{p['id']} : rubrique inconnue {p['rubrique']}")
        for a in p.get("associees") or []:
            if a not in ids: ko.append(f"{t}/{p['id']} : pièce associée inconnue {a}")
        for g in p.get("geo", []):
            if g.get("mat") not in d.get("materiaux", {}) and g.get("mat") not in COMMUNS: ko.append(f"{t}/{p['id']} : matériau inconnu {g.get('mat')}")
        if t in voitures or not p.get("vendable"): continue
        for k in ("canal", "sous_familles", "conseil", "position", "precision") + (() if t == "produits_atelier" else ("qte",)):
            if not p.get(k): ko.append(f"{t}/{p['id']} : champ vide « {k} »")
        for k in ("canal", "conseil", "position", "precision"):
            if re.search(r"sources? lues?|sources? consultées?|notice lue|fiches? lues?|gamme lue|pages lues|documents lus|bulletin lu|SSP \d", p.get(k) or ""): ko.append(f"{t}/{p['id']} : note de travail visible du lecteur dans « {k} »")
        L[p["libelle"]][t] = p; mots[frozenset(w.rstrip("s") for w in re.findall(r"[a-zà-ÿ0-9]{3,}", p["libelle"].lower()) if w not in ("des", "les", "pour", "avec"))].add(p["libelle"])
for v in mots.values():
    if len(v) > 1: ko.append("même pièce sous deux noms : " + " / ".join(sorted(v)))
for l, x in sorted(L.items()):
    c = {t: canal(p.get("canal")) for t, p in x.items()}
    if len(set(c.values())) > 1: lire.append(f"canal, {l} : " + " · ".join(f"{t} = {v}" for t, v in c.items()))
print("\n".join("ANOMALIE  " + k for k in ko)); print("\n".join("à relire  " + k for k in lire) if "--tout" in sys.argv else f"{len(lire)} écarts de canal à relire (--tout)")
print(f"{len(T)} vues, {sum(len(x) for x in L.values())} fiches, {len(ko)} anomalie(s)"); sys.exit(bool(ko))
