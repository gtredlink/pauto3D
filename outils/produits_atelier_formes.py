#!/usr/bin/env python3
"""Emballages et échantillons de la vue « produits_atelier ».

    python3 outils/produits_atelier_formes.py            # écrit scad/produits_atelier_formes.scad (pièces du cache comprises)
    python3 outils/produits_atelier_formes.py gants      # refait seulement les produits dont le nom commence ainsi

Repère : X vers le lecteur (étiquettes), Y vers la droite, Z vers le haut, sol à z = 0. Chaque produit renvoie {morceau: maillage}.
"""
import os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import compact, scad_module, reunir, tube, normales
from freinage_formes import arrondi2, fuseau, uni, oter
from suspension_ar_formes import alleger, bouge, rr2, sens, vis
from filtres_outils import bague, secteur, courbe, feuille
from emballages_outils import *
from emballages_outils import base_x
ICI = os.path.dirname(os.path.abspath(__file__)); CACHE = os.path.expanduser("~/.cache/produits_atelier_formes.pkl")

# ================================================================ implantation (x, y, z du centre du fond)
ZE, ZP = 185., 16.; XE, XP, XC = 0., 158., 226.                 # étagère haute, rangée avant, échantillons devant
LIEU = {"degrippant": (XE, -330, ZE), "frein": (XE, -222, ZE), "contacts": (XE, -122, ZE), "fap": (XE, -28, ZE), "gants": (XE, 238, ZE),
        "absorbant": (96, -606, 0), "papier": (40, 512, 0),
        "cartouche": (XP, -372, ZP), "pot_graisse": (XP - 6, -268, ZP), "additif": (XP, -160, ZP), "silicone": (XP, -56, ZP), "anaerobie": (XP, 30, ZP),
        "faible": (XP, 98, ZP), "moyen": (XP, 158, ZP), "fort": (XP, 218, ZP), "pinceau": (XP, 290, ZP), "ceramique": (XP, 366, ZP)}
Y0, Y1 = -412., 402.
def doux(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def retourne(M, h): return M[0] * [1, -1, -1] + [0, 0, h], M[1]
def etiqueter(D, peau, *a, **k):
    for n, m in zip(("fond", "couleur", "clair", "texte"), imprimer(peau, *a, **k)): D[n] = m
    return D
def cylindre(r, h): return peau_flacon(rangs([(0, 2 * r, 2 * r, r), (h, 2 * r, 2 * r, r)]))
def tour(r): return 1 if r == 0 else r

# ================================================================ AÉROSOLS
def aero(r, h, titre, lignes, dangers=(), paille=None, dd=10.5, part=.3, z0=20., fins=(), **k):
    D = bombe(r, h, **k); P = cylindre(r + .38, h); z1 = h - 12
    etiqueter(D, P, r * 2.2, z0, z1, titre, lignes, part=part, r=4, utile=.76, pied=2 * dd + 1 if dangers else 0, fins=fins)
    R = [pictogramme(P, d, z0 + .045 * (z1 - z0) + dd + 2, (i - (len(dangers) - 1) / 2) * 2.15 * dd, dd) for i, d in enumerate(dangers)]
    if R: D["danger"] = reunir(*[a for a, _ in R]); D["texte"] = reunir(D["texte"], *[b for _, b in R])
    if not k.get('plongeur'): D.pop('plongeur')                                       # corps de valve caché dans la bombe fermée
    if paille:
        a = np.radians(76); c = (r + 1.75) * np.array([np.cos(a), np.sin(a)]); z = 26.
        D["paille"] = bouge(bague([(.65, 0), (1.45, 0), (1.45, paille), (.65, paille)], r=.2, n=16, k=2), (*c, z))
        t = np.radians(np.linspace(62, 90, 15)); rb = r + .3 + 3.1 * np.exp(-((np.degrees(t) - 76) / 5.2) ** 2)
        D["ruban"] = reunir(*[bouge(feuille(np.c_[rb * np.cos(t), rb * np.sin(t)], .02, .16, 0, 9), (0, 0, z + q)) for q in (14, paille - 26)])
    return D
def degrippant(): return aero(32.5, 176, ["DÉGRIPPANT"], [("ROUILLE", 1), ("500 ml", 1)], (FLAMME,), 128, part=.24)
def frein(): return aero(32.5, 176, ["NETTOYANT", "FREINS"], [("DISQUES", 1), ("500 ml", 1)], (FLAMME, EXCLAMATION))
def contacts(): return aero(26, 122, ["NETTOYANT", "CONTACTS"], [("CONNECTEURS", .9), ("200 ml", .9)], (FLAMME,), 104, 8., bas=True, plongeur=True, z0=14)
def fap():
    """400 ml, sonde souple vissée sur la valve : elle passe par la prise du capteur de pression"""
    r, h = 32.5, 150; D = aero(r, h, ["NETTOYANT", "FILTRE"], [("FAP", 1.6), ("400 ml", .85)], fins=("FAP",))
    for n in ("poussoir", "gicleur", "capuchon"): D.pop(n)
    D["bouton"] = bague([(2.4, h + 26), (7, h + 26), (15, h + 27), (16, h + 29), (15, h + 38), (9, h + 41), (7.6, h + 49), (5, h + 49.4), (0, h + 49.4), (0, h + 31.3), (2.4, h + 31.3)], r=1, n=48)
    C, _ = courbe([(0, 0, h + 49.6), (0, 1, h + 62), (3, 14, h + 78), (8, 30, h + 74), (11, 40, h + 50), (12, 42, h), (12, 42, 70), (12, 42, 34)], 64)
    D["sonde"] = sens(tube(C, 2.9, 14)); D["embout"] = bouge(bague([(0, 0), (2, 0), (3.2, 2.5), (3.2, 10), (2.7, 11), (2.7, 13), (3.7, 13.6), (3.7, 21), (0, 21)], r=.5, n=24, k=2), (12, 42, 12.9)); return D

# ================================================================ GRAISSES
def cartouche():
    """400 g : tube, piston suiveur, capuchon côté piston, opercule à tirette et couvercle côté sortie"""
    r, h = 26.5, 235.; D = {"corps": bague([(r - 1, 2), (r, 2), (r, h), (r - 1, h)], r=.3, n=72, k=2)}
    D["capuchon"] = bague([(0, 0), (r - 1, 0), (r + 1.2, 1.2), (r + 1.2, 13), (r + .15, 13), (r + .15, 1.6), (0, 1.6)], r=.7, n=72, k=2)
    D["piston"] = bague([(0, 14), (7, 14), (8, 10), (20, 10), (22, 5), (r - 1.2, 4), (r - 1.2, 9), (r - 2.2, 14), (r - 2.2, 17), (r - 1.2, 22), (r - 3, 22.4), (r - 6, 18), (0, 18)], r=.8, n=72, k=3)
    D["graisse"] = nappe(r - 1.15, 24, lambda q, a: h - 6 + 1.6 * np.cos(2 * a - q * .42) * np.minimum(q / 9, 1) * (q < 24) + 3 * np.exp(-(q / 4) ** 2), 14, 56)
    D["opercule"] = bouge(opercule(r - .3, 22), (0, 0, h + .05))
    D["couvercle"] = bague([(r + .15, h - 12), (r + 1.2, h - 12), (r + 1.2, h + 2), (r - .5, h + 3.6), (r - 4, h + 3.6), (r - 5, h + 2.9), (0, h + 2.9), (0, h + 1.9), (r + .15, h + 1.9)], r=.6, n=72, k=2)
    return etiqueter(D, cylindre(r, h), 60, 44, 196, ["GRAISSE"], [("NLGI 2", 1.3), ("LITHIUM", .9), ("400 g", .9)], part=.2, r=4, utile=.76)
def pot_graisse():
    r, h = 57., 106.; D = {"corps": bague([(0, 1), (r - 7, 1), (r - 5, 0), (r - 2, 0), (r - .6, 3), (r, 80), (r + 1.6, 81), (r + 1.6, 84), (r, 85), (r - .4, h), (r - 1.8, h), (r - 1.8, 4), (0, 2.6)], r=1, n=72)}
    D["matiere"] = nappe(r - 2.2, 40, lambda q, a: 91 + 2.2 * np.cos(3 * a - q * .24) * np.minimum(q / 16, 1) * np.minimum((r - 2.2 - q) / 8, 1) + 7 * np.exp(-(q / 9) ** 2), 26, 84)
    D["couvercle"] = secteur([(r + .1, 87), (r + 2.4, 87), (r + 2.4, 88.5), (r + 2.4, h), (r + 1.4, h + 2.2), (r - 2, h + 3), (r - 6, h + 3), (r - 7.5, h + 1.8), (0, h + 1.8), (0, h + .4), (r - 5, h + .4), (r + .1, h + .4)], n=216, mod=lambda R, z, t: np.where((R > r + 2) & (z > 88) & (z < h + 1), R - .7 * (.5 - .5 * np.cos(72 * t)) ** 2, R))
    return etiqueter(D, cylindre(r, h), 104, 13, 77, ["GRAISSE"], [("MULTI-USAGE", 1.1), ("LITHIUM  -  1 kg", .8)], part=.3, r=4, utile=.8)

# ================================================================ ADDITIF
def additif():
    """300 ml, boîte métallique étroite ; long bec verseur retenu au col, à visser à la place du bouchon"""
    r, h = 26., 140.; D = {"corps": reunir(bague([(0, 6), (r - 8, 4), (r - 3, 0), (r + .8, 0), (r + .8, 3), (r, 4), (r, h), (r + .7, h + .6), (r + .7, h + 3), (r - 1.5, h + 3.4), (r - 4, h + 6, 3), (14, h + 13, 4), (11.5, h + 15), (11.5, h + 34), (9.8, h + 34), (9.8, h + 12), (0, h + 10)], r=.7, n=72, k=2), helice(11.6, .9, h + 22, 3.6, 2))}
    D["decor"] = bague([(r + .02, 5), (r + .25, 5.3), (r + .25, h - 1.3), (r + .02, h - 1)], r=0, n=72)
    D["opercule"] = bouge(opercule(11.2, 8), (0, 0, h + 34.05)); D["bouchon"] = bouge(bouchon(15.4, 18, 40), (0, 0, h + 20.4))
    zb = h + 17; bec = bouge(retourne(bague([(12.6, -16), (15.2, -16), (15.2, 0), (13, 2), (12, 3), (11, 6), (6, 96), (4.8, 96), (9.7, 6), (9.7, 1), (12.6, 0)], r=.8, n=44, k=2), 0), (2, 45, h + 22))
    D["bec"] = reunir(bague([(11.8, zb), (14.6, zb), (14.6, zb + 2.4), (11.8, zb + 2.4)], r=.5, n=40, k=2), bec, sens(tube(courbe([(0, 14, zb + 1.2), (0, 18, zb + 3), (1, 22, zb + 13), (2, 30.4, zb + 17)], 14)[0], 2.4, 10, ry=None)))
    return etiqueter(D, cylindre(r + .38, h), 57, 16, 128, ["NETTOYANT", "INJECTION"], [("DIESEL", 1.25), ("ADDITIF", .9), ("300 ml", .9)], part=.32, r=4, utile=.76)

# ================================================================ TUBES SOUPLES (debout sur le bouchon)
def souple(r, L, rb, titre, lignes, z0, z1, w, part=.3, utile=.84, hb=20.):
    """tête filetée en bas, vissée dans le bouchon qui sert de pied"""
    zt = hb + 1.; R = rangs_tube(r, L, zt); D = {"corps": reunir(flacon(R, 12), bague([(3, 5), (6, 5), (6, zt - 2), (r * .86, zt - .6), (r * .86, zt + 1), (0, zt + 1), (0, zt - 1), (3, zt - 2)], r=.5, n=40, k=2), helice(6.1, .8, 8, 2.6, 2.6))}
    D["bouchon"] = retourne(bouchon(rb, hb, 36, e=min(rb - 7.4, 3), creux_=.6), hb); E = R + [0, .3, .5, .25, 0]; return etiqueter(D, peau_flacon(E), w, zt + z0, zt + z1, titre, lignes, part=part, r=3, utile=utile)
def silicone():
    """70 ml, canule à couper et clé d'enroulement ; cordon continu déposé sur une bride"""
    r, L = 17.5, 128.; D = souple(r, L, 13.5, ["PÂTE", "À JOINT"], [("SILICONE", 1.1), ("NEUTRE", 1.1), ("70 ml", .95)], 20, 102, 42, part=.36); zc = 21 + L - 5; w = np.pi * r / 2
    f = lambda p: uni(2, oter(.2, arrondi2(np.hypot(p[:, 0], p[:, 2] - zc) - 3.7, np.abs(p[:, 1] - 2) - w - 5, .8), np.maximum(np.abs(p[:, 0]) - 1.45, np.maximum(p[:, 1] - w - 1.2, p[:, 2] - zc - 40))),
        arrondi2(oter(1, uni(5, np.hypot(p[:, 1] - w - 15, p[:, 2] - zc - 8) - 9.5, np.hypot(p[:, 1] - w - 15, p[:, 2] - zc + 8) - 9.5), np.hypot(p[:, 1] - w - 15, p[:, 2] - zc - 8) - 5, np.hypot(p[:, 1] - w - 15, p[:, 2] - zc + 8) - 5), np.abs(p[:, 0]) - 1.8, .8))
    D["cle"] = mouler(f, (-5, -w - 6, zc - 19), (5, w + 27, zc + 19), .85, .08, 40)
    D["canule"] = bouge(bague([(6.6, 0), (9, 0), (9, 11), (7.6, 12.5), (6.6, 16), (1.9, 62), (1.1, 62), (5.4, 16), (6.6, 11)], r=.7, n=40, k=2), (XC - XP - 2, 34, 0))
    b = lambda p: arrondi2(oter(0, rr2(p[:, 0], p[:, 1], 17, 24, 8), np.hypot(np.abs(p[:, 0]) - 0, p[:, 1]) - 5), np.abs(p[:, 2] - 2.5) - 2.5, .6); c = np.array([XC - XP, -8, 0])
    D["bride"] = bouge(mouler(b, (-18, -25, -1), (18, 25, 6), .9, .05, 40), c)
    a = np.linspace(0, 2 * np.pi, 73)[:-1]; k = 1 / (np.abs(np.cos(a) / 12) ** 4 + np.abs(np.sin(a) / 19) ** 4) ** .25
    D["cordon"] = bouge(sens(tube(np.c_[k * np.cos(a), k * np.sin(a), np.full(72, 6.2)], 1.6 + .12 * np.sin(5 * a), 10, ferme=True)), c); return D
def anaerobie(): return souple(14.5, 112., 12, ["PÂTE", "À JOINT"], [("ANAÉROBIE", 1), ("CARTERS", 1), ("50 ml", 1)], 18, 88, 36, part=.36)
def ceramique(): return souple(19., 136., 14, ["PÂTE", "CÉRAMIQUE"], [("SANS MÉTAL", 1), ("100 ml", .9)], 24, 104, 44, part=.38)

# ================================================================ FREIN-FILET
def filet_(txt):
    """50 ml : flacon ovale, embout compte-gouttes sous un haut capuchon conique ; vis enduite devant le flacon"""
    S = [(0, 40, 26, 12), (0, 45, 31, 14, 0, 3), (5, 47, 33, 15, 0, 4), (70, 47, 33, 15, 0, 12), (84, 24, 24, 12, 0, 8), (90, 21, 21, 10.5)]
    R = rangs(S); D = {"corps": flacon(R, 12)}
    D["embout"] = reunir(bague([(0, 88), (8.4, 88), (8.4, 101), (9.6, 101.4), (9.6, 103), (6.4, 104), (2.6, 134), (1.3, 134), (1.3, 126), (0, 126)], r=.5, n=36, k=2), helice(8.5, .8, 91, 2.8, 2.6))
    D["capuchon"] = secteur([(10, 90.6), (12, 90.6), (12, 92), (11.6, 106), (10.6, 108), (6.4, 139), (5, 141), (0, 141), (0, 139.4), (4.2, 139.4), (9.4, 108), (10, 105)], n=144, mod=lambda q, z, t: np.where((q > 10.5) & (z > 91.5) & (z < 107), q - .5 * (.5 - .5 * np.cos(36 * t)) ** 2, q))
    c = (XC - XP, 31, 0); D["vis"] = bouge(retourne(vis(8, 26, 13, 7.6, 1.25, 8.6), 7.6), c)
    t = np.linspace(0, 1, 97); a = 2 * np.pi * 8 * t; D["resine"] = bouge(secteur([(3.4, 17), (4.25, 17), (4.55, 18), (4.6, 22), (4.55, 26), (4.2, 27), (3.4, 27)], n=48, mod=lambda q, z, t: np.where(q > 4, q + .16 * np.sin(3 * t + z), q)), c)
    return etiqueter(D, peau_flacon(R), 54, 10, 68, ["FREIN-FILET"], [(txt, 1.35), ("50 ml", .8)], part=.28, r=3, utile=.78)
def faible(): return filet_("FAIBLE")
def moyen(): return filet_("MOYEN")
def fort(): return filet_("FORT")

# ================================================================ PÂTE CUIVRE À PINCEAU
def pinceau():
    """250 g : boîte métallique à col large, pinceau fixé sous le bouchon"""
    r, h = 35., 74.; hc = h + 19; D = {"corps": reunir(bague([(0, 3), (r - 6, 3), (r - 3, 0), (r + .8, 0), (r + .8, 3), (r, 4), (r, h), (r + .7, h + .6), (r + .7, h + 3), (r - 2, h + 3.4), (27, h + 5.5, 2), (24, h + 7), (24, hc), (22.6, hc), (22.6, h + 5), (r - 1.4, h + 1.4), (r - 1.4, 5), (0, 4.4)], r=.7, n=80, k=2), helice(24.1, .9, h + 9.5, 4, 1.5))}
    D["matiere"] = nappe(r - 1.6, 5, lambda q, a: 58 - 42 * (1 - doux(7.2, 10.5, q)) + 1.1 * np.cos(2 * a - q * .5) * (q > 10) * np.minimum((r - 1.6 - q) / 5, 1), 26, 64)
    D["bouchon"] = bouge(bouchon(27.4, 18, 60), (0, 0, h + 6.6)); zc = h + 6.6 + 15
    D["tige"] = bague([(0, 44), (3.4, 44), (3.4, 40), (3.9, 40), (3.9, 54), (2.2, 55), (2.2, zc - 6), (7, zc - 4), (7, zc + .3), (0, zc + .3)], r=.4, n=32, k=2)
    g = np.random.default_rng(3); B = [bague([(0, 24), (2.6, 24), (4.4, 28), (4.9, 34), (3.3, 41), (0, 41)], r=1, n=28)]
    for i in range(46):
        a, q = g.uniform(0, 6.283), 3.1 * np.sqrt(g.uniform(.25, 1)); l = g.uniform(19.5, 23); e = np.array([np.cos(a), np.sin(a)]); B.append(tube([(*(e * q), 41.5), (*(e * (q + 1.9)), 33), (*(e * q * .95), l)], .42, 5))
    D["poils"] = reunir(*[sens(b) for b in B]); D["charge"] = secteur([(0, 18.9), (1.5, 19.2), (4.3, 21.5), (5.5, 25), (5.6, 29), (5.2, 32.5), (4.6, 33), (3, 30), (0, 30)], n=40, mod=lambda q, z, t: q * (1 + .06 * np.sin(4 * t + z * .7)))
    D["echantillon"] = bouge(noix(15, 9), (XC - XP, 0, 2.2)); D["verre"] = bouge(coupelle(19, 7)[0], (XC - XP, 0, 0))
    return etiqueter(D, cylindre(r, h), 70, 9, 66, ["PÂTE CUIVRE"], [("ANTI-GRIPPAGE", 1.1), ("250 g", 1)], part=.3, r=3, utile=.78)

# ================================================================ ABSORBANT
def absorbant():
    """sac papier de 10 L entamé, bord roulé ; granulés minéraux visibles dedans et répandus au pied"""
    w, d = 236., 118.; S = [(0, w - 26, d - 26, 14), (0, w - 8, d - 8, 22, 0, 6), (9, w, d, 28, 0, 8), (60, w + 6, d + 8, 36, 0, 30), (190, w + 8, d + 10, 38, 0, 60), (306, w - 2, d - 6, 34, 0, 20)]
    A = [rangs(S, 7)]; z = np.linspace(20, 300, 24); B = A[0]; e = [np.interp(z, B[:, 0] + np.arange(len(B)) * 1e-6, B[:, i]) for i in range(1, 5)]; bas = B[B[:, 0] < 19]; C = np.vstack([bas, np.c_[z, np.array(e).T]])
    bord = [(306, w - 2, d - 6, 34, 0), (309, w + 7, d + 3, 36, 0), (307, w + 13, d + 9, 38, 0), (311, w + 15, d + 11, 39, 0), (330, w + 16, d + 12, 39, 0), (346, w + 14, d + 10, 38, 0), (351, w + 9, d + 5, 36, 0), (351, w + 3, d - 1, 34, 0), (346, w - 1, d - 5, 33, 0), (325, w - 3, d - 7, 32, 0), (300, w - 4, d - 8, 32, 0), (288, w - 5, d - 9, 32, 0)]
    R = np.vstack([C, np.array(bord, float)]); k = 26; P = []; m = 4 * k
    for z_, ww, dd, r, cy in R:                                                     # points répartis aussi le long des côtés plats
        q = np.linspace(-1, 1, 9)[1:-1]; a, b = dd / 2 - r, ww / 2 - r; t = lambda i: np.radians(90 * i + np.linspace(0, 90, k - 7))
        P += [np.c_[a + r * np.cos(t(0)), b + r * np.sin(t(0))], np.c_[-q * a, np.full(7, b + r)], np.c_[-a + r * np.cos(t(1)), b + r * np.sin(t(1))], np.c_[np.full(7, -a - r), -q * b], np.c_[-a + r * np.cos(t(2)), -b + r * np.sin(t(2))], np.c_[q * a, np.full(7, -b - r)], np.c_[a + r * np.cos(t(3)), -b + r * np.sin(t(3))], np.c_[np.full(7, a + r), q * b]]
    P = np.c_[np.vstack(P), np.repeat(R[:, 0], m)]; x, y, z = P.T; a = np.arctan2(y / w, x / d); loin = 1 - (1 - doux(88, 106, np.abs(y))) * (1 - doux(258, 276, z)) * doux(30, 44, z) * (x > 0)
    pli = 1.9 * np.sin(5 * a + .021 * z + 1) * np.sin(.034 * z + 2 * a) + 1.3 * np.sin(11 * a - .03 * z) * np.sin(.05 * z + 3 * a) + .8 * np.sin(23 * a + .02 * z); ni = np.c_[np.cos(np.arctan2(y, x)), np.sin(np.arctan2(y, x)), 0 * x]
    n = len(R); k_ = np.repeat(np.r_[np.ones(n - 11), np.linspace(1, .35, 11)], m); P = P + ni * (pli * loin * doux(2, 26, z) * k_)[:, None]
    D = {"corps": sens(grille(P, m))}; g = np.random.default_rng(5)
    D["lit"] = flacon(np.array([(288.2, w - 22, d - 26, 28, 0), (335, w - 22, d - 26, 28, 0)], float), 9); ch = g.uniform([-46, -108], [46, 108], (5200, 2)); T = []
    for c in ch:
        if rr2(np.array([c[0]]), np.array([c[1]]), d / 2 - 15, w / 2 - 13, 26)[0] < 0 and all((c[0] - e[0]) ** 2 + (c[1] - e[1]) ** 2 > 40 for e in T): T.append(c)
    cx, cy = 158., 20.; tas = nappe(52, 0, lambda q, a: .2 + 25 * (1 - doux(0, 50 + 4 * np.sin(3 * a), q)), 10, 40); U = []
    for _ in range(5200):
        q, a = 60 * np.sqrt(g.uniform()), g.uniform(0, 6.283); c = (q * np.cos(a), q * np.sin(a))
        if (q < 50 or g.uniform() < .25) and all((c[0] - e[0]) ** 2 + (c[1] - e[1]) ** 2 > 25 for e in U): U.append((*c, max(2.2, 1.6 + 25 * (1 - doux(0, 50 + 4 * np.sin(3 * a), q)))))
    D["grains"] = grains([(*c, 337 + g.uniform(-1, 1.5)) for c in T], 9.5, 7); D["tas"] = bouge(reunir(tas, grains(U, 8.6, 9)), (cx, cy, 0)); print("   grains", len(T), len(U))
    L = R[: len(C) + 1].copy(); return etiqueter(D, peau_flacon(L), 176, 54, 248, ["ABSORBANT"], [("GRANULÉS", 1.25), ("HUILES, CARBURANTS", .62), ("10 L", .95)], part=.25, r=7, utile=.88)

# ================================================================ GANTS, PAPIER
def gants():
    """boîte distributrice de 100 gants, fente ovale sur le dessus, un gant à demi tiré"""
    w, d, h = 236., 72., 122.; s = lambda z, a, b, r: (z, a, b, r, 0)
    R = np.array([s(0, w - 3, d - 3, 1), s(1.2, w, d, 2), s(h - 1.2, w, d, 2), s(h, w - 3, d - 3, 1.6), s(h, 168, 42, 20.8), s(h - 1, 168, 42, 20.8), s(h - 1, w - 2.4, d - 2.4, 1), s(1.2, w - 2.4, d - 2.4, 1)], float); D = {"corps": flacon(R, 12)}
    D["bord"] = cadre_oval(h)
    def pile(p):
        x, y, z = p.T; b = arrondi2(rr2(x, y, 33, 114, 8), np.abs(z - 59 - 2.5 * np.sin(y * .09 + 1) * np.cos(x * .13) - 1.5 * np.sin(y * .23 + x * .2)) - 54, 6); return oter(4, b, np.maximum(np.maximum(np.abs(x) - 5.3, np.abs(y) - 62), 3 - z))
    D["pile"] = mouler(pile, (-35, -116, 3), (35, 116, 120), 3.6, .3, 60)
    def gant(p):
        x, y, z = p.T; z = z - 8; u = np.maximum(z - 120, 0); x = x - 5 * np.sin(np.maximum(z - 116, 0) / 118 * 2.4) - .0009 * u * u * doux(-45, 25, y) * .8 + .5 * np.sin(z * .19 + y * .05) * np.sin(y * .13 + 1)
        bas = 1.6 * np.exp(-((z - 58) / 20) ** 2); q = uni(14, rr2(y + 1, z - 86, 41 - 3 * bas, 60, 24), rr2(y + 1, z - 26, 43, 26, 8))
        t = 3.7 + .7 * np.sin(z * .11 + y * .06) + .45 * np.sin(z * .31 - y * .09) * doux(100, 40, z) - bas * .6; paume = arrondi2(q, np.abs(x) - t, 3.4)
        F = [((27, 112), (45, 184), 10, 7.4), ((10, 112), (19, 216), 11, 8), ((-9, 112), (-11, 226), 11, 8.2), ((-28, 112), (-41, 209), 10.6, 8), ((-22, 66), (-70, 146), 15, 8.4)]; D_ = []
        for i, (a, b, ra, rb) in enumerate(F):
            e = fuseau(y, z, a, b, ra, rb); xx = x - (i - 2) * 1.3 * doux(150, 215, z) * (i < 4) - (5 * doux(90, 146, z) if i == 4 else 0); D_.append(np.hypot(np.maximum(e + 5.6, 0), xx * 1.22) - 5.6)
        return uni(7, paume, uni(4, *D_))
    D["gant"] = mouler(gant, (-14, -84, 5), (26, 56, 246), 1.6, .1, 34)
    return etiqueter(D, peau_flacon(np.array([s(0, w, d, 2), s(h, w, d, 2)], float)), 212, 10, 112, ["GANTS NITRILE"], [("EN ISO 374", 1.05), ("TAILLE L  -  100 PIÈCES", .8)], part=.38, r=6, utile=.86)
def cadre_oval(h):
    """bord de la fente : film plastique mince collé autour de l'ovale"""
    s = lambda z, a, b, r: (z, a, b, r, 0); R = [s(h + .05, 182, 54, 26.8), s(h + .5, 181, 53, 26.3), s(h + .5, 169, 43, 21.3), s(h + .05, 168.4, 42.4, 21)]
    P = flacon(np.array(R, float), 12); m = 48; Q = P[0][:4 * m]; T = []
    for i in range(4):
        for j in range(m): k = (j + 1) % m; i2 = (i + 1) % 4; T += [[i * m + j, i * m + k, i2 * m + k], [i * m + j, i2 * m + k, i2 * m + j]]
    return sens((Q, np.array(T)))
def papier():
    """bobine d'essuyage 2 plis, diamètre 190, laize 200 ; feuille entamée"""
    r, h = 95., 200.; f = [(31.6, 1)] + [(q, z) for q in np.arange(36, 92, 5.) for z in ()]; haut = [(q, h + .6 * (-1) ** round((q - 33) / 2.05)) for q in np.arange(33, 93, 2.05)]
    D = {"corps": secteur([(31.6, 0), (r - 1.5, 0), (r, 1.5), (r, h - 1.5), (r - 1.2, h), *haut[::-1], (31.6, h)], n=108)}
    D["mandrin"] = bague([(29.4, -0. + .2), (31.4, .2), (31.4, h + 1.5), (29.4, h + 1.5)], r=.4, n=72, k=2)
    a = np.radians(np.linspace(56, 78, 14)); A = np.c_[(r + .5) * np.cos(a), (r + .5) * np.sin(a)]; t = np.array([-np.sin(a[-1]), np.cos(a[-1])]); n = np.array([np.cos(a[-1]), np.sin(a[-1])]); s = np.linspace(0, 1, 14)[1:, None]
    C = np.vstack([A, A[-1] + t * s * 46 + n * (17 * s ** 2 + 3 * np.sin(s * 7) * s)]); D["feuille"] = bouge(feuille(C, -.25, .25, 1, h - 1), (0, 0, 0))
    return etiqueter(D, cylindre(r, h), 158, 34, 160, ["PAPIER", "D'ESSUYAGE"], [("2 PLIS", 1.2), ("450 FEUILLES", .8)], part=.42, r=6, utile=.8)

# ================================================================ PRÉSENTOIR, COUPELLE
def presentoir():
    def d(*a):
        x0, x1, y0, y1, z0, z1, r = a; w, l = y1 - y0, x1 - x0; P, T = flacon(np.array([(z0, w - 3, l - 3, r, 0), (z0 + 1.5, w, l, r, 0), (z1 - 1.5, w, l, r, 0), (z1, w - 3, l - 3, r, 0)], float), 8); return P + [(x0 + x1) / 2, (y0 + y1) / 2, 0], T
    return {"haut": reunir(d(-64, 76, Y0, Y1, ZE - 9, ZE - .05, 12), *[d(-58, 70, y - 4, y + 4, 0, ZE - 9.05, 3) for y in (Y0 + 24, (Y0 + Y1) / 2, Y1 - 24)]), "bas": d(86, 254, Y0, Y1, 0, ZP - .05, 12)}
def echantillon(): return {"verre": bouge(coupelle(19, 7)[0], (XC, -372, ZP)), "graisse": bouge(noix(15, 11), (XC, -372, ZP + 2.2))}

FIN = {"corps": .05, "capuchon": .025, "bouchon": .012, "couvercle": .015, "opercule": .02, "dome": .035, "valve": .03, "plongeur": .01, "piston": .03, "bec": .03, "sonde": .02, "vis": .05, "matiere": .06, "graisse": .05, "mandrin": .01, "feuille": .02,
       "bouton": .02, "embout": .015, "decor": .01, "echantillon": .03, "charge": .02, "canule": .02, "verre": .01, "resine": .01, "tige": .01, "cordon": .02}
def leger(n, m):
    """retire les sommets inutiles des grandes faces ; textes et étiquettes gardés tels quels"""
    if n == "corps" and len(m[1]) > 7600: return compact(*alleger(*compact(*m), .16, 60))         # sac plissé, bobine
    e = FIN.get(n, 0); return compact(*alleger(*compact(*m), e, 60)) if e else m
PRODUITS = [degrippant, frein, contacts, fap, cartouche, pot_graisse, additif, silicone, anaerobie, ceramique, faible, moyen, fort, pinceau, absorbant, gants, papier, presentoir, echantillon]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for f in PRODUITS:
        k = f.__name__
        if k in M and not any(k.startswith(v) for v in voulu) and "--tout" not in sys.argv: continue
        t = time.time(); M[k] = {n: leger(n, m) for n, m in f().items()}; print(f"{k}: {sum(len(m[1]) for m in M[k].values())} triangles, {time.time() - t:.0f} s", {n: len(m[1]) for n, m in M[k].items()}, flush=True); pickle.dump(M, open(CACHE, "wb"))
    S = {f"pat_{f.__name__}_{n}": bouge(m, LIEU.get(f.__name__, (0, 0, 0))) for f in PRODUITS for n, m in M[f.__name__].items()}; print("total", sum(len(m[1]) for m in S.values()), "triangles")
    txt = "// Fichier produit par outils/produits_atelier_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items())
    open(os.path.join(ICI, "..", "scad", "produits_atelier_formes.scad"), "w").write(txt)
if __name__ == "__main__": main()
