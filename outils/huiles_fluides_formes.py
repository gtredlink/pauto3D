#!/usr/bin/env python3
"""Emballages de la vue « huiles_fluides ».

    python3 outils/huiles_fluides_formes.py            # écrit scad/huiles_fluides_formes.scad (pièces du cache comprises)
    python3 outils/huiles_fluides_formes.py aus32      # refait seulement les produits dont le nom commence ainsi

Repère : X vers le lecteur (étiquettes), Y vers la droite, Z vers le haut, sol à z = 0. Chaque produit renvoie {morceau: maillage}.
"""
import os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import compact, scad_module, reunir, boite as pave
from freinage_formes import arrondi2, barre, polygone, uni, oter
from suspension_ar_formes import bouge, base, rr2, sens, six
from filtres_outils import bague, secteur, tore
from emballages_outils import *
from suspension_ar_formes import alleger
ICI = os.path.dirname(os.path.abspath(__file__)); CACHE = os.path.expanduser("~/.cache/huiles_fluides_formes.pkl")

# ================================================================ implantation (x, y, z du centre du fond)
ZE = 185.; XE, XP = 0., 158.; ZP = 16.                     # étagère haute, rangée avant sur son socle bas
LIEU = {"moteur5": (XE, -335, ZE), "refroid": (XE, -118, ZE), "lave": (XE, 84, ZE), "frigo": (XE, 298, ZE), "aus32": (56, -628, 0),
        "moteur1": (XP, -388, ZP), "auto": (XP, -276, ZP), "manuelle": (XP, -164, ZP), "direction": (XP, -50, ZP),
        "dot4": (XP, 58, ZP), "dot5": (XP, 154, ZP), "comp": (XP, 240, ZP), "comp_ve": (XP, 240, ZP), "reducteur": (XP, 340, ZP)}
Y0, Y1 = -452., 414.

def fermer(D, r, h, c, rb=None, hb=None, stries=48, inv=True):
    """ajoute col, opercule, bague et bouchon en position montée ; c : pied du col"""
    rb = rb or r + 4.4; hb = hb or h - 2; D["corps"] = reunir(D["corps"], bouge(col(r, h), c)); c = np.array(c, float)
    D["opercule"] = bouge(opercule(r - .4), c + [0, 0, h + .05])
    if inv: D["bague"] = bouge(inviolable(rb, 4.2), c + [0, 0, 4.7])
    z = 4.7 + 5.4 if inv else 5.; D["bouchon"] = bouge(bouchon(rb, h + 2.2 + 2.8 - z, stries), c + [0, 0, z]); return D
def etiqueter(D, peau, *a, **k):
    for n, m in zip(("fond", "couleur", "clair", "texte"), imprimer(peau, *a, **k)): D[n] = m
    return D
def contenu(f, lo, hi, niveau, pas=2.4): return mouler(lambda p: arrondi2(f(p) + 2.5, p[:, 2] - niveau, .3), lo, (hi[0], hi[1], niveau + 2), pas, .04, 40)
def doux(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

# ================================================================ BIDONS MOULÉS
def moteur5():
    """5 L, poignée latérale moulée dans le corps, col déporté"""
    C = [(-94, 0), (94, 0), (94, 228), (74, 272), (6, 283), (-26, 262), (-94, 250)]
    def f(p):
        x, y, z = p.T; k = doux(36, 58, y) * doux(66, 108, z); o = polygone(y, z, C)
        h = 56 - 37 * k - 5 * doux(228, 285, z) + .8 * np.cos(np.clip(z, 0, 240) / 240 * np.pi - np.pi / 2)
        pan = rr2(y + 24, z - 128, 60, 86, 10); h = h - 1.3 * (1 - doux(-1.5, 1.5, pan))                             # cuvette de l'étiquette
        d = arrondi2(o, np.abs(x) - h, 17)
        a, b = np.array([62, 116.]), np.array([52, 226.]); v = b - a; t = np.clip(((y - a[0]) * v[0] + (z - a[1]) * v[1]) / (v @ v), 0, 1)
        d = oter(9, d, np.hypot(y - a[0] - t * v[0], z - a[1] - t * v[1]) - 13.5)
        d = oter(2, d, np.maximum(np.hypot(np.abs(x) - h, z - 20) - 1.6, 14 - np.abs(x)))                         # filet creux au pied
        return uni(10, d, np.maximum(np.hypot(x, y + 58) - 24, np.abs(z - 246) - 14))
    D = {"corps": mouler(f, (-60, -97, -1), (60, 97, 287), 2.2)}; fermer(D, 20, 24, (0, -58, 258), 25.5)
    return etiqueter(D, peau_moulee(f), 108, 46, 210, ["HUILE MOTEUR"], [("5W-30", 1.5), ("ACEA C3", .72), ("5 L", .72)], part=.24, u0=-24)
def refroid():
    """5 L translucide, anse sur le dessus, col au coin"""
    A = [(-66, 226), (-66, 272), (-48, 291), (-4, 291), (16, 272), (20, 226)]
    def f(p):
        x, y, z = p.T; gr = 1.6 * sum(np.exp(-((z - g) / 2.6) ** 2) for g in (26, 34, 196, 204)); pan = rr2(y, z - 115, 78, 66, 8)
        q = rr2(x + 0 * z, y, 58, 91, 26) + gr + 1.2 * (1 - doux(-1.5, 1.5, pan)) * (x > 20); d = arrondi2(q, np.abs(z - 117) - 117 + 5 * doux(20, 91, np.abs(y)) * (z > 117), 22)
        a = uni(6, *[barre(p * [.8, 1, 1], (0, *A[i]), (0, *A[i + 1]), 12.5, 12.5) for i in range(5)]); d = uni(16, d, a)
        return uni(12, d, np.maximum(np.hypot(x, y - 58) - 24, np.abs(z - 234) - 10))
    lo, hi = (-61, -94, -1), (61, 94, 307); D = {"corps": creux(mouler(f, lo, hi, 2.2), 1.6), "liquide": contenu(f, lo, hi, 186)}; fermer(D, 19, 23, (0, 58, 243), 24.4)
    return etiqueter(D, peau_moulee(f), 146, 56, 174, ["LIQUIDE DE", "REFROIDISSEMENT"], [("OAT", 1.5), ("PRÊT À L'EMPLOI", .72), ("5 L", .72)], part=.38)
def aus32():
    """10 L, jerrican empilable à poignée plate, bec flexible logé dans la face avant"""
    C = [(-104, 240), (-104, 322), (38, 322), (56, 240)]
    def f(p):
        x, y, z = p.T; q = rr2(x, y, 76, 116, 24); q = np.maximum(q, (np.abs(x) + np.abs(y)) * .7071 - 121) + 2.2 * doux(6, 0, np.abs(np.abs(z - 134) - 104))
        d = arrondi2(q, np.abs(z - 135) - 135, 20)
        a = arrondi2(oter(0, polygone(y, z, C) , rr2(y + 28, z - 285, 46, 17, 15)), np.abs(x) - 17, 9); d = uni(14, d, a)
        d = oter(4, d, np.maximum(rr2(y - 74, z - 128, 26, 88, 14), 58 - x))                                        # logement du bec
        return uni(12, d, np.maximum(np.hypot(x, y - 80) - 27, np.abs(z - 268) - 10))
    lo, hi = (-79, -119, -1), (79, 119, 325); D = {"corps": creux(mouler(f, lo, hi, 2.6), 1.8), "liquide": contenu(f, lo, hi, 226, 2.8)}; fermer(D, 23, 25, (0, 80, 277), 28.6)
    B = [flexible([(67.5, 63, 62), (67.5, 62, 120), (67.5, 63, 165), (67.5, 72, 188), (67.5, 84, 176), (67.5, 86, 140), (67.5, 86, 104)], 7.4)]
    B.append(bouge(bouchon(15.5, 14, 40, creux_=.6), (74.6 - .3, 64, 48))); D["bec"] = reunir(*B)
    return etiqueter(D, peau_moulee(f), 134, 44, 212, ["SOLUTION D'URÉE"], [("AUS 32", 1.4), ("ISO 22241", .72), ("10 L", .72)], part=.22, u0=-36)

# ================================================================ FLACONS
def simple(S, z0, z1, w, titre, lignes, r, h, part=.3, cy=0., k=9, utile=.86, **kw):
    R = rangs(S); D = {"corps": flacon(R, k)}; fermer(D, r, h, (0, cy, S[-1][0] - 1), **kw); return etiqueter(D, peau_flacon(R), w, z0, z1, titre, lignes, part=part, r=4, utile=utile)
def lave():
    """5 L, bouteille carrée nervurée à anneau de portage"""
    S = [(0, 128, 128, 34), (0, 150, 150, 38, 0, 9), (12, 158, 158, 40, 0, 8)]
    for z in (22, 34, 46): S += [(z, 158, 158, 40, 0, 3), (z + 4, 152, 152, 38, 0, 3), (z + 8, 158, 158, 40, 0, 3)]
    S += [(60, 158, 158, 40, 0, 2), (62, 156, 156, 39, 0, 2), (168, 156, 156, 39, 0, 2), (170, 158, 158, 40, 0, 2)]
    for z in (176, 188): S += [(z, 158, 158, 40, 0, 3), (z + 4, 152, 152, 38, 0, 3), (z + 8, 158, 158, 40, 0, 3)]
    S += [(206, 158, 158, 42, 0, 26), (246, 84, 84, 42, 0, 26), (266, 40, 40, 20, 0, 8), (270, 39, 39, 19.5)]
    R = rangs(S, 4); D = {"corps": creux(flacon(R, 9), 1.2)}; L = R[(R[:, 0] < 196)].copy(); L[:, 1:3] -= 4; L[:, 3] -= 2; L[:, 0] = np.maximum(L[:, 0], 2.2); L = np.vstack([L, [196, *L[-1, 1:]]]); D["liquide"] = flacon(L, 8)
    c = (0, 0, 269); fermer(D, 18, 24, c, 23)
    a = np.radians(np.arange(40) * 9.); an = np.c_[17 * np.sin(a), 50 - 24 * np.cos(a), 272.4 + 6 * (1 - np.cos(a))]
    D["anse"] = reunir(bague([(21, 271.6), (25.4, 271.6), (25.4, 273.4), (21, 273.4)], r=.4, n=60), sens(tube(an, 2.9, 12, ferme=True)))
    return etiqueter(D, peau_flacon(R), 128, 65, 165, ["LAVE-GLACE"], [("HIVER", 1.4), ("PRÊT À L'EMPLOI", .72), ("5 L", .72)], part=.28)
def moteur1():
    S = [(0, 80, 46, 16), (0, 92, 58, 18, 0, 5), (8, 98, 64, 20, 0, 6), (150, 98, 64, 20, 0, 16), (188, 82, 58, 24, -6, 26), (214, 42, 42, 21, -20, 14), (222, 36, 36, 18, -21)]
    return simple(S, 24, 142, 86, ["HUILE MOTEUR"], [("0W-20", 1.5), ("ACEA C5", .75), ("1 L", .75)], 15.5, 19, .24, -21)
def manuelle():
    """1 L rond, bec souple vissé à la place du bouchon"""
    S = [(0, 62, 62, 31), (0, 74, 74, 37, 0, 5), (7, 80, 80, 40, 0, 5), (168, 80, 80, 40, 0, 22), (200, 50, 50, 25, 0, 20), (214, 36, 36, 18, 0, 6), (218, 35, 35, 17.5)]
    D = simple(S, 24, 152, 96, ["BOÎTE", "MANUELLE"], [("75W-80", 1.4), ("API GL-4", .8), ("1 L", .8)], 15.5, 19, .34, 0, 14, utile=.74); e = D.pop("bouchon"); z = 217.
    D["bouchon"] = reunir(bouge(bague([(17.4, 0), (20.4, 0), (20.4, 10), (18.4, 11.6), (13, 11.6), (13, 10.2), (17.4, 10.2)], r=.6, n=48, k=2), (0, 0, z + 10.2)), bouge(bec_souple(14, 4.2, 82), (0, 0, z + 21.2)))
    D["pointe"] = bouge(bague([(5.1, 0), (6.6, 0), (6, 15), (4, 17), (0, 17), (0, 15.6), (4.3, 15)], r=.6, n=28, k=2), (0, 0, z + 21.2 + 70)); return D
def auto():
    S = [(0, 78, 50, 20), (0, 88, 60, 22, 0, 4), (6, 92, 64, 24, 0, 5), (120, 92, 64, 24, 0, 2)]
    for z in (128, 137, 146, 155): S += [(z, 90, 62, 24, 0, 2.5), (z + 4, 84, 56, 23, 0, 2.5)]
    S += [(166, 91, 63, 25, 0, 6), (188, 84, 60, 27, 6, 18), (210, 42, 42, 21, 18, 12), (218, 36, 36, 18, 18)]
    return simple(S, 18, 118, 84, ["BOÎTE AUTO"], [("ATF", 1.6), ("1 L", .75)], 15.5, 19, .27, 18)
def direction():
    S = [(0, 74, 50, 24), (0, 82, 60, 28, 0, 5), (7, 88, 66, 30, 0, 6), (50, 88, 66, 30, 0, 30), (104, 80, 58, 27, 0, 40), (152, 88, 66, 30, 0, 26), (196, 44, 44, 22, 0, 24), (212, 35, 35, 17.5)]
    return simple(S, 28, 146, 78, ["DIRECTION", "ASSISTÉE"], [("HYDRAULIQUE", .9), ("1 L", .9)], 15.5, 19, .36, 0, 14)
def reducteur():
    S = [(0, 72, 52, 10), (0, 82, 62, 12, 0, 4), (6, 86, 66, 13, 0, 4), (172, 86, 66, 13, 0, 7), (196, 58, 52, 16, 12, 7), (208, 38, 38, 19, 21, 7), (215, 35, 35, 17.5, 21)]
    return simple(S, 26, 158, 72, ["RÉDUCTEUR"], [("VE", 1.7), ("ÉLECTRIQUE", .75), ("1 L", .75)], 15.5, 19, .22, 21)
def dot4():
    S = [(0, 62, 40, 16), (0, 70, 48, 19, 0, 4), (6, 75, 52, 21, 0, 4), (112, 75, 52, 21, 0, 16), (148, 46, 40, 20, 0, 16), (156, 40, 40, 20, 0, 4), (160, 39, 39, 19.5)]
    return simple(S, 20, 112, 72, ["LIQUIDE DE FREIN"], [("DOT 4", 1.5), ("500 ml", .7)], 17, 21, .24, 0, 12, stries=44)
def dot5():
    S = [(0, 50, 50, 25), (0, 58, 58, 29, 0, 4), (5, 62, 62, 31, 0, 4), (118, 62, 62, 31, 0, 9), (136, 40, 40, 20, 0, 9), (142, 31, 31, 15.5)]
    return simple(S, 20, 110, 74, ["LIQUIDE DE FREIN"], [("DOT 5", 1.5), ("SILICONE", .75)], 13.5, 18, .24, 0, 13, utile=.74)
def comp(huile="PAG 46"):
    """250 ml, boîte métallique sertie"""
    r = 28.; R = rangs([(0, 2 * r, 2 * r, r), (130, 2 * r, 2 * r, r)])
    D = {"corps": bague([(0, 3), (r - 5, 3), (r - 3, 0), (r + .7, 0), (r + .7, 2.6), (r, 3.6), (r, 122), (r + .7, 123), (r + .7, 125.6), (r - 1, 126), (r - 3, 124.5), (r - 7, 131, 5), (15, 134, 3), (14, 136), (0, 136)], r=.6, n=64, k=2)}
    fermer(D, 11.5, 16, (0, 0, 135), 15.6, stries=40, inv=False); return etiqueter(D, peau_flacon(R), 66, 14, 112, ["HUILE", "COMPRESSEUR"], [(huile, 1.3), ("250 ml", .7)], part=.34, r=4, utile=.76)

# ================================================================ BOUTEILLE DE FLUIDE FRIGORIGÈNE
def comp_ve(): return {"texte": comp("POE")["texte"]}      # électrique et hybride : seule l'étiquette change
def frigo():
    r = 100.; R = rangs([(0, 2 * r, 2 * r, r), (400, 2 * r, 2 * r, r)])
    D = {"corps": reunir(bague([(0, 18), (62, 20, 20), (96, 34, 22), (r, 62, 16), (r, 136, 1), (r + 1.4, 138, 1), (r + 1.4, 144, 1), (r, 146, 1), (r, 226, 24), (90, 262, 26), (52, 283, 20), (18, 287), (18, 296), (0, 296)], r=1, n=84, k=4)),
         "pied": bague([(87, 0), (95, 0), (95, 40), (92.2, 40), (92.2, 4), (87, 4)], r=1.5, n=72, k=2)}
    def g(p):
        x, y, z = p.T; q = np.hypot(x, y); a = np.arctan2(y, x) * 80; a2 = np.minimum(np.abs(a), 80 * np.pi - np.abs(a)); s = np.abs(np.abs(a) - 40 * np.pi)
        d = arrondi2(np.abs(q - 80 - .04 * (z - 262)) - 2.3, np.abs(z - 325) - 65, 2); d = oter(1.5, d, rr2(a2, z - 326, 50, 38, 30)); d = oter(1.5, d, rr2(s, z - 368, 21, 9, 8.8))
        return uni(2, d, np.hypot(q - 85, z - 388) - 4)
    D["collerette"] = mouler(g, (-91, -91, 258), (91, 91, 394), 1.5, .1, 30)
    v = [bouge(six(30, 0, 14), (0, 0, 296.5)), bague([(0, 308), (12, 308), (13, 312), (13, 336), (10, 340), (8.5, 342), (8.5, 350), (0, 350)], r=1, n=40, k=2)]
    so = reunir(bague([(0, 0), (9, 0), (9, 14), (11, 15), (11, 18), (9.4, 19), (9.4, 33), (5, 33), (5, 24), (0, 24)], r=.5, n=36, k=2), helice(9.4, .7, 20, 1.8, 6)); v.append(base(so, (6, 0, 324), (0, 1, 0), (0, 0, 1), (1, 0, 0))); D["vanne"] = reunir(*v)
    D["volant"] = secteur([(3, 350.3), (12, 350.3), (12, 353), (24, 352, 1), (27, 354), (27, 361), (24, 363), (10, 361), (0, 362), (0, 354), (3, 354)], n=120, mod=lambda q, z, t: np.where(q > 20, q + 1.8 * np.cos(7 * t), q))
    D["obturateur"] = base(bague([(10.6, 0), (13, 0), (13, 15), (11, 17), (0, 17), (0, 14.6), (10.6, 14.6)], r=.8, n=54), (25.4, 0, 324), (0, 1, 0), (0, 0, 1), (1, 0, 0))
    return etiqueter(D, peau_flacon(R), 190, 66, 134 + 0, ["FLUIDE FRIGORIGÈNE"], [("R1234yf", 1.4)], part=.36, r=5)

# ================================================================ PRÉSENTOIR, COUPELLES
def presentoir():
    def d(*a):
        x0, x1, y0, y1, z0, z1, r = a; w, l = y1 - y0, x1 - x0; P, T = flacon(np.array([(z0, w - 3, l - 3, r, 0), (z0 + 1.5, w, l, r, 0), (z1 - 1.5, w, l, r, 0), (z1, w - 3, l - 3, r, 0)], float), 8); return P + [(x0 + x1) / 2, (y0 + y1) / 2, 0], T
    return {"haut": reunir(d(-88, 100, Y0, Y1, ZE - 9, ZE - .05, 12), *[d(-80, 92, y - 4, y + 4, 0, ZE - 9.05, 3) for y in (Y0 + 24, (Y0 + Y1) / 2, Y1 - 24)]), "bas": d(106, 252, Y0, Y1, 0, ZP - .05, 12)}
TEINTES = {"moteur1": "ambre", "manuelle": "miel", "auto": "rouge", "dot4": "paille", "dot5": "violet", "comp": "clair"}
def coupelles():
    D = {}
    for k in TEINTES: v, l = coupelle(17, 10); c = (228, LIEU[k][1], ZP); D["v_" + k] = bouge(v, c); D["f_" + k] = bouge(l, c)
    return D

FIN = {"corps": .06, "liquide": .12, "bouchon": .012, "opercule": .02, "bague": .02, "vanne": .02, "bec": .05, "pied": .03, "collerette": .16}
def leger(n, m):
    """retire les sommets inutiles des grandes faces ; textes et étiquettes gardés tels quels"""
    e = FIN.get(n, .01 if n[:2] in ("v_", "f_") else 0); return compact(*alleger(*compact(*m), e, 60)) if e else m
PRODUITS = [moteur5, refroid, aus32, lave, moteur1, manuelle, auto, direction, reducteur, dot4, dot5, comp, comp_ve, frigo, presentoir, coupelles]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for f in PRODUITS:
        k = f.__name__
        if k in M and not any(k.startswith(v) for v in voulu) and "--tout" not in sys.argv: continue
        t = time.time(); M[k] = {n: leger(n, m) for n, m in f().items()}; print(f"{k}: {sum(len(m[1]) for m in M[k].values())} triangles, {time.time() - t:.0f} s", flush=True); pickle.dump(M, open(CACHE, "wb"))
    S = {f"hfl_{f.__name__}_{n}": bouge(m, LIEU.get(f.__name__, (0, 0, 0))) for f in PRODUITS for n, m in M[f.__name__].items()}; print("total", sum(len(m[1]) for m in S.values()), "triangles")
    txt = "// Fichier produit par outils/huiles_fluides_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items())
    open(os.path.join(ICI, "..", "scad", "huiles_fluides_formes.scad"), "w").write(txt)
if __name__ == "__main__": main()
