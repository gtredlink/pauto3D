"""écrit scad/themes/produits_atelier.json (matériaux, morceaux, éclaté) en conservant les fiches"""
import json, sys, os
J = "scad/themes/produits_atelier.json"; d = json.load(open(J)); pid = "produits_atelier_"
P = lambda c, r=.38, m=0., **k: dict(color=c, metalness=m, roughness=r, **k)
ET = {"graisse": [.13, .29, .58], "degrippant": [.86, .43, .04], "frein": [.08, .42, .22], "contacts": [.80, .64, .05], "injection": [.47, .11, .43], "joint": [.24, .26, .30], "anaerobie": [.08, .36, .50], "faible": [.40, .19, .60], "moyen": [.07, .24, .66], "fort": [.68, .07, .07], "montage": [.62, .30, .12], "ceramique": [.30, .42, .50], "absorbant": [.22, .43, .13], "gants": [.05, .42, .52], "papier": [.10, .34, .62]}
d["materiaux"] = {pid + k: v for k, v in {**{"et_" + k: P(c) for k, c in ET.items()}, "etiquette": P([.93, .93, .91]), "encre": P([.09, .10, .12], .39), "encre_claire": P([.97, .97, .96], .39), "danger": P([.76, .03, .04]),
  "fer_blanc": P([.80, .81, .83], .27, .92), "alu": P([.84, .85, .87], .3, .85), "opercule": P([.86, .87, .88], .24, .9), "tube_alu": P([.86, .87, .87], .34, .25), "plastique_blanc": P([.88, .89, .88], .37), "plastique_noir": P([.085, .085, .095], .36), "rouge": P([.80, .05, .04], .3),
  "translucide": P([.93, .95, .96], .3, opacity=.45), "ruban": P([.95, .95, .9], .2, opacity=.4), "verre": P([.92, .96, .98], .08, opacity=.16), "carton": P([.60, .45, .28], .85), "boite": P([.90, .91, .90], .5), "sac": P([.80, .74, .62], .8), "papier": P([.93, .93, .90], .9),
  "nitrile": P([.10, .30, .72], .45), "granules": P([.67, .56, .41], .9), "graisse": P([.58, .39, .03], .36), "cuivre": P([.50, .21, .05], .38, .5), "silicone": P([.05, .05, .055], .3), "acier": P([.62, .63, .65], .32, .9), "bride": P([.66, .67, .69], .45, .8), "bois": P([.55, .56, .58], .3, .9), "poils": P([.20, .16, .12], .7),
  "r_faible": P([.42, .12, .66], .2), "r_moyen": P([.03, .20, .80], .2), "r_fort": P([.75, .03, .03], .2), "presentoir": P([.80, .84, .88], .25, opacity=.3)}.items()}
A = 100                                                                              # la rangée avant s'avance d'un bloc
def bloc(k, et, L, lab=None, dx=0):
    """L : (morceau, matériau, montée à l'éclaté[, précision[, déplacement complet]])"""
    R = []
    for q in [("fond", "etiquette", 0), ("couleur", "et_" + et, 0), ("clair", "encre_claire", 0), ("texte", "encre", 0)] + L:
        n, m, z = q[:3]; e = list(q[4]) if len(q) > 4 else [0, 0, z]; e[0] += dx; g = {"call": f"pat_{k}_{n}();", "mat": pid + m, "explode": e}; t = " : ".join(x for x in (lab, q[3] if len(q) > 3 else None) if x)
        if t: g["label"] = t
        R.append(g)
    i = next(i for i, g in enumerate(R) if "_corps" in g["call"]); return [R[i]] + R[:i] + R[i + 1:]
def leve(L, z): return [(q[0], q[1], q[2] + z, *q[3:]) for q in L]
AER = lambda et, cap: [("corps", "fer_blanc", 0), ("decor", "et_" + et, 0), ("dome", "fer_blanc", 0), ("valve", "alu", 0), ("poussoir", "plastique_blanc", 34, "poussoir (diffuseur)"), ("gicleur", "rouge", 34, "poussoir (diffuseur)"), ("capuchon", cap, 82, "capuchon")]
TUBE = lambda et: [("corps", "tube_alu", 34), ("bouchon", "plastique_noir", 0, "bouchon à visser")]
def tube(k, et, lab, plus=()): R = bloc(k, et, TUBE(et) + list(plus), lab, A); [g["explode"].__setitem__(2, 34) for g in R if any(f"_{n}()" in g["call"] for n in ("fond", "couleur", "clair", "texte"))]; return R
def monte(R, z, sauf): [g["explode"].__setitem__(2, z) for g in R if not any(f"_{n}()" in g["call"] for n in sauf)]; return R
FF = lambda k, lab, v: bloc(k, k, [("corps", "plastique_blanc", 0), ("embout", "plastique_blanc", 0), ("capuchon", "et_" + k, 58, "capuchon"), ("vis", "acier", 0, "filetage enduit"), ("resine", "r_" + k, 0, "filetage enduit")], lab, A)
con = AER("contacts", "plastique_noir"); con = [q for q in con if q[0] not in ("valve", "poussoir", "gicleur", "capuchon")] + [("valve", "alu", 116, "valve et tube plongeur"), ("plongeur", "plastique_blanc", 116, "valve et tube plongeur"), ("poussoir", "plastique_blanc", 136, "poussoir (diffuseur)"), ("gicleur", "rouge", 136, "poussoir (diffuseur)"), ("capuchon", "plastique_noir", 172, "capuchon")]
G = {"graisse": monte(bloc("cartouche", "graisse", [("corps", "plastique_blanc", 62), ("graisse", "graisse", 62), ("piston", "plastique_noir", 30, "piston suiveur"), ("capuchon", "plastique_noir", 0, "capuchon, retiré côté piston"), ("opercule", "opercule", 84, "opercule à tirette"), ("couvercle", "plastique_noir", 104, "couvercle")], "Cartouche 400 g", A), 62, ("piston", "capuchon", "opercule", "couvercle"))
     + [{"call": f"pat_echantillon_{n}();", "mat": pid + m, "explode": [A, 0, 0], "label": "Échantillon de graisse"} for n, m in (("verre", "verre"), ("graisse", "graisse"))]
     + bloc("pot_graisse", "graisse", [("corps", "plastique_blanc", 0), ("matiere", "graisse", 0), ("couvercle", "et_graisse", 62, "couvercle à visser")], "Pot 1 kg", A),
 "degrippant": bloc("degrippant", "degrippant", AER("degrippant", "rouge") + [("paille", "rouge", 0, "tube prolongateur", (0, 14, 74)), ("ruban", "ruban", 0)]),
 "nettoyant_frein": bloc("frein", "frein", [*AER("frein", "et_frein"), ("danger", "danger", 0)]),
 "nettoyant_contacts": bloc("contacts", "contacts", con + [("danger", "danger", 0), ("paille", "rouge", 0, "tube prolongateur", (0, 16, 60)), ("ruban", "ruban", 0)]),
 "nettoyant_injection": bloc("additif", "injection", [("corps", "fer_blanc", 0), ("decor", "et_injection", 0), ("opercule", "opercule", 14, "opercule"), ("bec", "plastique_noir", 40, "long bec verseur"), ("bouchon", "plastique_noir", 74, "bouchon à visser")], "Additif pour carburant (flacon)", A)
     + bloc("fap", "injection", [("corps", "fer_blanc", 0), ("decor", "et_injection", 0), ("dome", "fer_blanc", 0), ("valve", "alu", 0), ("bouton", "plastique_noir", 46, "sonde souple"), ("sonde", "plastique_noir", 46, "sonde souple"), ("embout", "rouge", 46, "sonde souple")], "Nettoyant de filtre à particules (aérosol à sonde)"),
 "pate_joint": tube("silicone", "joint", "Silicone neutre", [("cle", "acier", 62, "clé d'enroulement"), ("canule", "translucide_b", 0, "canule à couper"), ("bride", "bride", 0, "cordon continu autour du trou de fixation"), ("cordon", "silicone", 0, "cordon continu autour du trou de fixation")]) + tube("anaerobie", "anaerobie", "Pâte anaérobie"),
 "frein_filet": FF("faible", "Résistance faible", 0) + FF("moyen", "Résistance moyenne", 0) + FF("fort", "Résistance forte", 0),
 "pate_montage": bloc("pinceau", "montage", [("corps", "fer_blanc", 0), ("matiere", "cuivre", 0), ("bouchon", "plastique_noir", 84, "bouchon et pinceau"), ("tige", "acier", 84, "bouchon et pinceau"), ("poils", "poils", 84, "bouchon et pinceau"), ("charge", "cuivre", 84, "bouchon et pinceau"), ("verre", "verre", 0, "échantillon"), ("echantillon", "cuivre", 0, "échantillon")], "Pot à pinceau", A) + tube("ceramique", "ceramique", "Tube"),
 "absorbant": bloc("absorbant", "absorbant", [("corps", "sac", 0), ("lit", "granules", 0), ("grains", "granules", 0), ("tas", "granules", 0, "Granulés répandus")]),
 "consommables": bloc("gants", "gants", [("corps", "boite", 0), ("bord", "et_gants", 0), ("pile", "nitrile", 0), ("gant", "nitrile", 104, "gant tiré")], "Boîte de gants nitrile") + bloc("papier", "papier", [("corps", "papier", 0), ("feuille", "papier", 0), ("mandrin", "carton", 92, "mandrin")], "Rouleau d'essuyage"),
 "presentoir": [{"call": "pat_presentoir_haut();", "mat": pid + "presentoir"}, {"call": "pat_presentoir_bas();", "mat": pid + "presentoir", "explode": [A, 0, 0]}]}
G["degrippant"].insert(6, {"call": "pat_degrippant_danger();", "mat": pid + "danger", "explode": [0, 0, 0]}) if not any("danger" in g["call"] for g in G["degrippant"]) else None
d["materiaux"][pid + "translucide_b"] = d["materiaux"].pop(pid + "translucide"); del d["materiaux"][pid + "bois"]
sys.path.insert(0, "outils"); import produits_atelier_textes as T
for p in d["pieces"]:
    p["geo"] = G[p["id"]]; p["explode"] = [0, 0, 0]; p.update(T.FICHES.get(p["id"], {})); p.pop("ancre", None)
    if p["id"] in T.ANCRES: p["ancre"] = T.ANCRES[p["id"]]
d["pieces"][-1]["contexte"] = True; d["camera"] = [.95, .08, .34]; d["sources"] = T.SOURCES(d["sources"])
json.dump(d, open(J, "w"), ensure_ascii=False, indent=1); print({k: len(v) for k, v in G.items()})
