#!/usr/bin/env python3
"""Formes de la vue « entretien_vehicule » : flacons, brosses, seaux, polisseuse, nettoyeur haute pression, aspirateur, aile et roue de contexte.

    python3 outils/entretien_vehicule_formes.py            # écrit scad/entretien_vehicule_formes.scad (cache compris)
    python3 outils/entretien_vehicule_formes.py seau       # refait les ensembles dont le nom commence ainsi

Repère : X vers le lecteur, Y vers la droite, Z vers le haut, sol à z = 0. Emballages génériques, sans marque.
"""
import json, os, pickle, re, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import compact, scad_module, reunir, tube, boite as pave
from freinage_formes import arrondi2, uni, oter, polygone, barre, boite, cyl
from suspension_ar_formes import alleger, bouge, rr2, sens, tourne
from filtres_outils import bague, secteur, courbe, feuille
from emballages_outils import *
from produits_atelier_formes import etiqueter, cylindre, aero, retourne
ICI = os.path.dirname(os.path.abspath(__file__)); SCAD = os.path.join(ICI, "..", "scad"); CACHE = os.path.expanduser("~/.cache/entretien_vehicule_formes.pkl")
CORROSIF = """union() { translate([-.44,-.40]) square([.36,.09]); translate([.06,-.40]) square([.40,.09]); translate([-.40,-.27]) square([.28,.05]); translate([.10,-.27]) square([.30,.05]);
 translate([-.30,.30]) rotate(-28) square([.36,.10]); translate([.02,.36]) rotate(-28) square([.36,.10]);
 translate([-.26,.06]) circle(.045,$fn=10); translate([-.24,-.10]) circle(.045,$fn=10); translate([.20,.10]) circle(.045,$fn=10); translate([.24,-.08]) circle(.045,$fn=10); }"""

# ================================================================ implantation (montée)
ZH, ZB = 520., 146.                                                       # dessus des plateaux du chariot
LIEU = {"seau_lavage": (330, -830, 0), "seau_rincage": (330, -190, 0), "nhp": (-60, 1050, 0), "aspirateur": (440, 1165, 0), "contexte": (0, 0, 0),
        "shampooing": (100, 72, ZH), "jantes": (100, 176, ZH), "ferreux": (100, 272, ZH), "polish": (100, 362, ZH), "protection": (100, 456, ZH), "plastiques": (100, 552, ZH), "vitres": (100, 648, ZH), "tissus": (100, 744, ZH), "clim": (100, 838, ZH),
        "gant": (292, 135, ZH), "argile": (300, 330, ZH), "cire": (300, 470, ZH), "desodorisant": (300, 700, ZH),
        "polisseuse": (190, 140, ZB), "mousses": (120, 505, ZB), "canon": (315, 470, ZB), "microfibres": (125, 690, ZB), "brosses": (290, 735, ZB - 1.8)}

# ================================================================ flacons
def gachette():
    """tête de pulvérisateur : bague crantée, corps, levier, buse réglable ; pied du col à z = 0"""
    def f(p):
        x, y, z = p.T
        c = arrondi2(polygone(x, z, [(-34, 24), (-37, 36), (-26, 48), (18, 53), (33, 50), (33, 33), (14, 27), (11, 17), (-12, 17), (-18, 24)]), np.abs(y) - 11 + .10 * np.maximum(z - 34, 0), 4)
        return c
    def lev(p):
        x, y, z = p.T; return arrondi2(polygone(x, z, [(15, 31), (29, 31), (31, 14), (39, -8), (45, -17), (39, -20), (31, -10), (24, 10), (20, 22)]), np.abs(y) - 7.5, 2.4)
    return {"tete": mouler(f, (-40, -13, 14), (36, 13, 56), 1.5, .08, 25), "levier": mouler(lev, (12, -9, -24), (48, 9, 34), 1.4, .07, 25),
            "buse": base_x(secteur([(0, 0), (8.6, 0), (9, 1), (9, 12), (8, 13), (3, 13), (2.6, 11), (0, 11)], n=72, mod=lambda q, z, t: np.where((q > 8) & (z > .5) & (z < 12.5), q + .5 * np.cos(4 * t), q)), (33.2, 0, 42)),
            "bague": bouge(bouchon(15.6, 19, 26), (0, 0, -1.6))}
_G = {}
def spray(titre, lignes, dangers=(), w=86., d=56., h=150.):
    """pulvérisateur de 500 ml"""
    S = [(0, w - 20, d - 18, 10), (0, w - 4, d - 3, 16, 0, 4), (6, w, d, 18, 0, 5), (h, w, d, 18, 0, 26), (h + 34, 34, 32, 15, 0, 14), (h + 42, 25, 25, 12.4), (h + 60, 25, 25, 12.4)]
    R = rangs(S); D = {"corps": flacon(R, 9)}; _G.update(_G or gachette())
    for n, m in _G.items(): D[n] = bouge(m, (0, 0, h + 45))
    dd = 10.; etiqueter(D, peau_flacon(R), w - 12, 13, h - 14, titre, lignes, part=.34, r=5, utile=.9, pied=2 * dd + 2 if dangers else 0); picto(D, peau_flacon(R), dangers, 13, h - 14, dd); return D
def picto(D, P, dangers, z0, z1, dd):
    R = [pictogramme(P, q, z0 + .045 * (z1 - z0) + dd + 2, (i - (len(dangers) - 1) / 2) * 2.2 * dd, dd) for i, q in enumerate(dangers)]
    if R: D["danger"] = reunir(*[a for a, _ in R]); D["texte"] = reunir(D["texte"], *[b for _, b in R])
def jantes(): return spray(["NETTOYANT", "JANTES"], [("JANTES FROIDES", .8), ("500 ml", .8)], (CORROSIF, EXCLAMATION))
def ferreux(): return spray(["DÉCONTA-", "MINANT"], [("FERREUX", 1.1), ("500 ml", .8)], (EXCLAMATION,))
def protection(): return spray(["PROTECTION"], [("CÉRAMIQUE", 1), ("CARROSSERIE", .85), ("500 ml", .8)])
def plastiques(): return spray(["RÉNOVATEUR"], [("PLASTIQUES", 1), ("EXTÉRIEURS", .85), ("500 ml", .8)])
def vitres(): return spray(["NETTOYANT", "VITRES"], [("SANS TRACE", .9), ("500 ml", .8)], (FLAMME,))
def tissus(): return spray(["NETTOYANT"], [("TISSUS", 1.15), ("ET CUIR", 1.15), ("500 ml", .85)])
def rabat(r, h):
    """bouchon à capsule basculante"""
    return reunir(bague([(0, 0), (r, 0), (r, h - 9), (r - .6, h - 8.4), (0, h - 8.4)], r=.6, n=48, k=2), bague([(0, h - 8), (r - .6, h - 8), (r, h - 7.4), (r - .4, h - 2, 3), (r - 4, h, 3), (0, h)], r=.8, n=48), bouge(sens(tube(np.array([(-r, -6, h - 8.2), (-r, 6, h - 8.2)]), 1.5, 8)), (0, 0, 0)))
def shampooing():
    w, d, h = 98., 62., 205.; S = [(0, w - 22, d - 20, 12), (0, w - 4, d - 3, 18, 0, 4), (6, w, d, 22, 0, 6), (h, w, d, 22, 0, 26), (h + 28, 38, 36, 17, 0, 10), (h + 34, 34, 34, 17), (h + 46, 34, 34, 17)]
    R = rangs(S); D = {"corps": flacon(R, 9), "bouchon": bouge(rabat(19, 30), (0, 0, h + 46.1))}; return etiqueter(D, peau_flacon(R), w - 14, 16, h - 16, ["SHAMPOOING", "AUTO"], [("pH NEUTRE", 1.1), ("À DILUER", .8), ("1 L", 1)], part=.32, r=6, utile=.9)
def polish():
    w, d, h = 78., 48., 165.; S = [(0, w - 20, d - 16, 10), (0, w - 4, d - 3, 18, 0, 4), (6, w, d, 21, 0, 6), (h, w - 4, d - 2, 20, 0, 22), (h + 20, 40, 34, 16, 0, 8), (h + 26, 36, 34, 16.5), (h + 28, 36, 34, 16.5)]
    R = rangs(S); D = {"corps": flacon(R, 9), "bouchon": bouge(rabat(21, 34), (0, 0, h + 28.1))}; return etiqueter(D, peau_flacon(R), w - 12, 14, h - 14, ["POLISH"], [("FINITION", 1.05), ("ABRASIF FIN", .85), ("500 ml", .85)], part=.3, r=5, utile=.88)
def clim():
    """mousse pour évaporateur : longue canule souple sur la valve"""
    r, h = 32.5, 160.; D = aero(r, h, ["NETTOYANT", "CLIMATISATION"], [("ÉVAPORATEUR", 1), ("400 ml", .9)], (FLAMME,), part=.32)
    for n in ("poussoir", "gicleur", "capuchon"): D.pop(n, None)
    D["bouton"] = bague([(2.4, h + 26), (7, h + 26), (15, h + 27), (16, h + 29), (15, h + 38), (9, h + 41), (7.6, h + 49), (5, h + 49.4), (0, h + 49.4), (0, h + 31.3), (2.4, h + 31.3)], r=1, n=40)
    C, _ = courbe([(0, 0, h + 49.6), (0, 0, h + 62), (8, 4, h + 80), (26, 12, h + 74), (38, 16, h + 40), (39, 16, h - 30), (39, 16, 40)], 50); D["sonde"] = sens(tube(C, 2.6, 12)); return D
def desodorisant():
    """gel parfumé en pot ajouré"""
    D = {"corps": bague([(0, 0), (30, 0), (33, 3), (33, 34), (31, 35), (0, 35)], r=1, n=60), "gel": bague([(0, 35.1), (27, 35.1), (27, 47), (24, 50), (0, 50)], r=2, n=40)}
    B = [pave((0, 0, 0), (3, 6, 19), .6)]; D["capot"] = reunir(*[tourne(bouge(B[0], (30.6, 0, 44.6)), a) for a in np.arange(12) * np.pi / 6], bague([(0, 54), (32.4, 54), (32.6, 56), (29, 61, 3), (0, 62)], r=1, n=60))
    return etiqueter(D, cylindre(33, 34), 52, 4, 32, ["DÉSODORISANT"], [("HABITACLE", 1)], part=.5, r=3, utile=.88)
def cire():
    r = 52.; D = {"corps": bague([(0, 0), (r - 3, 0), (r, 2), (r, 40), (r - 1.4, 40), (r - 1.4, 3), (0, 2)], r=.5, n=80), "matiere": nappe(r - 1.6, 4, lambda q, a: 34 + .7 * np.cos(q * .8 + a) - 3 * np.exp(-((q - 24) / 11) ** 2) * (np.cos(a) > .1), 18, 60),
        "couvercle": bague([(r + .15, 31), (r + 1.6, 31), (r + 1.6, 43), (r, 45), (r - 5, 45), (r - 6.5, 44), (0, 44), (0, 42.5), (r + .15, 42.5)], r=.6, n=60, k=2)}
    return etiqueter(D, cylindre(r, 40), 84, 3, 29.5, ["CIRE"], [("PROTECTION", 1)], part=.55, r=2, utile=.8)
def argile():
    """barre d'argile entamée dans son boîtier"""
    b = lambda p: arrondi2(rr2(p[:, 0] + 2 * np.sin(p[:, 1] * .08), p[:, 1], 22, 36, 9), np.abs(p[:, 2] - 14 - 1.2 * np.sin(p[:, 1] * .11 + 1)) - 9 - 1.2 * np.sin(p[:, 0] * .12) * np.cos(p[:, 1] * .09), 5) + .25 * np.sin(p[:, 0] * .5 + p[:, 1] * .2)
    s = lambda z, a, r=8: (z, 104 - a, 74 - a, r, 0)
    fond = flacon(np.array([s(0, 4), s(1.5, 0), s(22, -1), s(22, 3), s(3, 4), s(2.4, 8)], float), 8); couv = flacon(np.array([s(22.3, 3), s(22.3, -2), s(30, -1.4), s(31.5, 3), s(30.2, 8), s(29, 4.5)], float)[::1], 8)
    return {"barre": mouler(b, (-28, -42, 2), (28, 42, 28), 1.8, .12, 25), "boitier": fond, "couvercle": couv}

# ================================================================ textiles et brosses
def gant():
    """gant de lavage à longues mèches de microfibre, poignet élastique vers l'arrière"""
    def f(p):
        x, y, z = p.T; b = arrondi2(rr2(x, y, 68, 92, 46), np.abs(z - 22) - 15, 14); return b - 4.2 * (np.abs(np.sin(x * .27 + .6 * np.sin(y * .1)) * np.sin(y * .27 + .5 * np.sin(x * .13))) ** .7) * (1 - .55 * (z < 8))
    M = mouler(f, (-74, -98, 2), (74, 98, 44), 4., .6, 40); return {"corps": bouge(M, (0, 0, -M[0][:, 2].min()))}
def microfibres():
    D = {}
    for i, n in enumerate(("bleue", "grise", "jaune")):
        L, e = 78. - 2 * i, 4.4; C = [(L, 0), (-L, 0)]; t = np.radians(np.linspace(90, 270, 9)); C = [(L - 4, 0)] + [(-L + 6 + e * .56 * 2 * np.cos(q) * .5, e * .56 - e * .56 * np.sin(q)) for q in t] + [(L - 6, e * 1.12)]
        t2 = np.radians(np.linspace(-90, 90, 9)); C += [(L - 6 + e * .56 * np.cos(q), e * 1.68 + e * .56 * np.sin(q)) for q in t2] + [(-L + 12, e * 2.24)]
        P, T = feuille(np.array(C, float), -e / 2, e / 2, -96 + 2 * i, 96 - 2 * i); y = P[:, 2]; D[n] = bouge(sens((np.c_[P[:, 0], y, P[:, 1] + e / 2 + .35 * np.sin(y * .05 + i)], T)), (0, 0, .4 + i * (e * 3.24 + .15)))
    return D
def poils(A, B, r=.7): return reunir(*[sens(tube(np.array([a, b]), r, 3)) for a, b in zip(A, B)])
def brosses():
    """brosse à jante conique, pinceau de détail, brosse souple ; axes suivant X, poils vers le lecteur"""
    g = np.random.default_rng(4); ax = lambda M, o: (np.c_[M[0][:, 2], M[0][:, 1], -M[0][:, 0]] + np.asarray(o, float), M[1]); D = {}
    m1 = ax(bague([(0, -150), (8, -149, 3), (13, -140, 5), (14, -110, 6), (10.5, -85, 6), (14, -50, 6), (15, -20, 4), (17, -14), (17, -8), (8, -6), (5, 4), (3, 6), (3, 118), (0, 120)], r=1, n=36), (0, -45, 31))
    n = 430; x = 10 + 106 * g.uniform(size=n); a = g.uniform(0, 2 * np.pi, n); R = 28 - 12 * np.maximum((x - 70) / 46, 0) + g.uniform(-1.5, 1, n)
    pente = lambda M: (M[0] + np.c_[0 * M[0][:, 0], 0 * M[0][:, 0], .07 * (M[0][:, 0] - 50)], M[1])
    D["poils_jante"] = poils(np.c_[x, 2.5 * np.cos(a) - 45, 2.5 * np.sin(a) + 31], np.c_[x + 3, R * np.cos(a) - 45, R * np.sin(a) + 31], .75)
    m2 = ax(bague([(0, -120), (6, -119, 3), (9, -110, 4), (8, -60, 8), (10, -10, 5), (10, 0), (0, 0)], r=1, n=30), (20, 14, 13.7)); D["virole"] = ax(bague([(0, .1), (11.5, .1), (11.8, 3), (11.8, 21), (11.2, 23), (0, 23)], r=.5, n=36), (20, 14, 13.7))
    n = 230; q = 10 * np.sqrt(g.uniform(size=n)); a = g.uniform(0, 6.283, n); D["poils_pinceau"] = poils(np.c_[np.full(n, 42.5), q * np.cos(a) + 14, q * np.sin(a) + 13.7], np.c_[82 + g.uniform(-3, 2, n), q * 1.4 * np.cos(a) + 14, q * 1.4 * np.sin(a) + 13.7], .55)
    D["poils_jante"] = pente(D["poils_jante"]); D["manches"] = reunir(pente(m1), m2); return {n: tourne(m, np.pi / 2) for n, m in D.items()}

# ================================================================ seaux
def seau(txt, coul):
    D = {"corps": bague([(0, 5), (122, 5), (126, 0), (131, 0), (133, 5), (148, 292), (156, 294), (156, 306), (154, 308), (147, 308), (146, 296), (130, 9), (0, 9)], r=1.2, n=72, k=2)}
    a = np.radians(np.linspace(0, 180, 41)); K = np.c_[-np.sin(a) * 60, 159.5 * np.cos(a), 284 + np.sin(a) * 128]; K = np.vstack([(0, 154, 284), K, (0, -154, 284)]); D["anse"] = sens(tube(K, 2.6, 10))
    c = K[21]; D["poignee"] = sens(tube(courbe([K[17], K[19], K[21], K[23], K[25]], 20)[0], np.r_[7, np.full(18, 9.), 7], 14)); D["oreilles"] = reunir(*[bouge(pave((0, 0, 0), (24, 9, 24), 3), (0, s * 152.5, 284)) for s in (-1, 1)])
    P = peau_flacon(rangs([(5, 266, 266, 133), (292, 296, 296, 148)]))
    D["bandeau"] = etiquette(P, 220, 105, 185, 14); D["texte"] = ecrire_sur(P, txt, 40, 125, 0, 185, fin=1)
    B = [bague([(R - 1.6, 62), (R + 1.6, 62), (R + 1.6, 67), (R - 1.6, 67)], r=0, n=40) for R in (22, 38, 54, 70, 86, 102, 118)] + [tourne(pave((62, 0, 64.4), (112, 3, 4)), q) for q in np.arange(12) * np.pi / 6]
    D["grille"] = reunir(*B, *[tourne(pave((86, 0, 35.6), (64, 4, 53), 1), q + .26) for q in np.arange(4) * np.pi / 2]); return D
def seau_lavage(): return seau("LAVAGE", 0)
def seau_rincage(): return seau("RINÇAGE", 1)

# ================================================================ polisseuse orbitale et mousses
def polisseuse():
    """corps suivant Y ; plateau et mousse sous la tête, posée sur sa mousse"""
    def corps(p):
        x, y, z = p.T; t = np.array([0, 0, 84.]); d = barre(p, (0, 30, 100), (0, 150, 104), 37, 34); d = uni(22, d, barre(p, (0, 150, 104), (0, 262, 108), 28, 25)); d = uni(14, d, arrondi2(np.hypot(x, y) - 41, np.abs(z - 86) - 31, 10))
        d = uni(8, d, arrondi2(polygone(y, z, [(60, 70), (150, 74), (170, 84), (60, 90)]), np.abs(x) - 17, 6)); f = np.zeros(len(x)) + 1e3
        for q in (-1, 0, 1, 2, 3): f = np.minimum(f, np.maximum(np.maximum(np.abs(y - 236 - 7 * q) - 1.5, np.abs(z - 108) - 13), 23 - np.abs(x)))
        return oter(.6, d, f)
    def poignee(p):
        x, y, z = p.T; a = uni(12, barre(p, (-62, -18, 104), (-62, -58, 122), 9, 12), barre(p, (62, -18, 104), (62, -58, 122), 9, 12), barre(p, (-62, -58, 122), (62, -58, 122), 13, 13), barre(p, (-62, -18, 104), (-36, 8, 98), 9, 9), barre(p, (62, -18, 104), (36, 8, 98), 9, 9)); return np.maximum(a, 41.1 - np.hypot(x, y))
    D = {"corps": mouler(corps, (-46, -44, 50), (46, 292, 142), 2.6, .14, 40), "poignee": mouler(poignee, (-78, -74, 86), (78, 20, 138), 2.4, .12, 35)}
    D["variateur"] = bouge(secteur([(0, 0), (15, 0), (15, 5), (13, 7), (0, 7)], n=60, mod=lambda q, z, t: np.where(q > 12, q + .5 * np.cos(20 * t), q)), (0, 205, 132.6)); D["gachette"] = mouler(lambda p: arrondi2(polygone(p[:, 1], p[:, 2], [(178, 84), (232, 84), (236, 78), (200, 74), (180, 77)]), np.abs(p[:, 0]) - 10, 2.5), (-12, 174, 72), (12, 240, 88), 1.5, .07, 25)
    D["cable"] = sens(tube(courbe([(0, 282, 108), (0, 300, 106), (6, 325, 80), (12, 340, 34), (40, 322, 8), (78, 270, 4.2), (95, 200, 4.2), (90, 130, 4.2)], 70)[0], np.r_[np.linspace(8, 4, 12), np.full(58, 4.)], 12)); D["plateau"] = bague([(0, 28.2), (60, 28.2), (62, 30), (61, 37), (48, 41), (20, 44), (14, 55.4), (0, 55.4)], r=1.5, n=72)
    D["mousse"] = pad(0); return D
def pad(k):
    m = [lambda q, z, t: q, lambda q, z, t: q, lambda q, z, t: q][k]; P = [(0, 0), (66, 0), (74, 4), (75, 13), (71, 23), (66, 25), (0, 25)]
    return reunir(secteur([(0, 3)] + [(R, 0 + 1.3 * (i % 2)) for i, R in enumerate(np.arange(8, 70, 6.))] + [(74, 5), (75.5, 12), (74, 19), (69, 24), (0, 24)], n=56, mod=None), bague([(0, 24.1), (64, 24.1), (64, 27.9), (0, 27.9)], r=.5, n=44, k=2))
def mousses(): return {"coupe": pad(0), "lustrage": bouge(pad(0), (0, 0, 27.95))}

# ================================================================ nettoyeur haute pression, canon à mousse
def nhp():
    def corps(p):
        x, y, z = p.T; k = np.clip((z - 60) / 560, 0, 1); d = arrondi2(rr2(x + 6 * k, y, 118 - 34 * k, 135 - 32 * k, 42), np.abs(z - 340) - 275, 26)
        d = uni(18, d, boite(p, (-96, -128, 34), (100, 128, 92), 18)); return oter(7, d, np.maximum(rr2(y, z - 505, 62, 66, 22), 70 - x), np.maximum(np.hypot(y, z - 262) - 108, 86 - x))
    D = {"corps": mouler(corps, (-125, -140, 30), (125, 140, 622), 5.5, .5, 120)}
    D["facade"] = mouler(lambda p: arrondi2(rr2(p[:, 1], p[:, 2] - 505, 53, 57, 16), np.abs(p[:, 0] - 73) - 5, 3), (66, -56, 444), (80, 56, 566), 2.6, .12, 40)
    D["bouton"] = base_x(secteur([(0, 0), (22, 0), (22, 11), (19, 14), (0, 14)], n=72, mod=lambda q, z, t: np.where(q > 18, q + .8 * np.cos(18 * t), q)), (78.2, 0, 485))
    D["enrouleur"] = reunir(base_x(bague([(0, 0), (100, 0), (100, 4), (41.2, 5), (41.2, 52), (90, 53), (90, 57), (30, 57), (28, 50), (0, 50)], r=1, n=80), (86.1, 0, 262)), sens(tube(np.array([(136, 0, 262), (146, 0, 262), (147, 46, 262)]), 6, 10)), bouge(base_x(bague([(0, 0), (9, 0), (9, 26), (0, 28)], r=2, n=24), (0, 0, 0)), (146, 50, 262)))
    D["roues"] = reunir(*[bouge(axe_y(bague([(20, -19), (78, -19), (90, -13, 4), (90, 13, 4), (78, 19), (20, 19)], r=2, n=52, k=2)), (-64, s * 160, 90)) for s in (-1, 1)]); D["moyeux"] = reunir(*[bouge(axe_y(bague([(0, -20), (30, -20), (52, -16), (58, -20), (62, -20), (62, 20), (58, 20), (52, 16), (30, 20), (0, 20)], r=1, n=40, k=2)), (-64, s * 160, 90)) for s in (-1, 1)] + [bouge(axe_y(bague([(0, -165), (9, -165), (9, 165), (0, 165)], r=1, n=20)), (-64, 0, 90))])
    D["guidon"] = sens(tube(courbe([(-72, -88, 540), (-80, -88, 700), (-84, -86, 830), (-86, -70, 868), (-86, 0, 876), (-86, 70, 868), (-84, 86, 830), (-80, 88, 700), (-72, 88, 540)], 70)[0], 11, 16))
    spi = [bouge(base_x(bague([(R - 5.5, -5.5), (R + 5.5, -5.5), (R + 5.5, 5.5), (R - 5.5, 5.5)], r=4, n=36, k=1), (0, 0, 0)), (X, 0, 262)) for X in (97.5, 108.6, 119.7) for R in (46.8, 57.9, 69, 80.1)]
    D["flexible"] = reunir(*spi, sens(tube(courbe([(124, 78, 285), (136, 104, 330), (120, 160, 420), (70, 196, 470), (48, 205, 520), (45, 196, 580), (45, 185.5, 606)], 60)[0], 5.5, 12)))
    # pistolet et lance rangés à la verticale, sur le flanc droit
    o = np.array([45, 185, 0.])
    def pist(p):
        x, y, z = (p - o).T; a = polygone(x, z, [(-16, 600), (-18, 770), (-6, 800), (22, 800), (26, 770), (24, 740), (62, 724), (112, 706), (118, 684), (110, 670), (60, 690), (22, 700), (18, 600)]); return arrondi2(a, np.abs(y) - 16, 8)
    def pist2(p):
        x, y, z = (p - o).T; return oter(3, arrondi2(uni(16, barre(np.c_[x, 0 * y, z], (0, 0, 620), (4, 0, 770), 17, 19), barre(np.c_[x, 0 * y, z], (4, 0, 764), (100, 0, 716), 18, 15)), np.abs(y) - 15, 7))
    D["pistolet"] = mouler(pist2, (20, 166, 598), (165, 204, 795), 2.6, .12, 40); D["detente"] = mouler(lambda p: arrondi2(polygone(p[:, 0] - 45, p[:, 2], [(24, 742), (84, 712), (86, 704), (60, 700), (32, 716), (20, 728)]), np.abs(p[:, 1] - 185) - 6, 2.5), (60, 176, 694), (136, 194, 748), 1.6, .07, 30)
    D["lance"] = reunir(bouge(bague([(0, 236), (11, 236), (12, 240), (12, 604), (0, 604)], r=1, n=28), o), bouge(bague([(3, 150), (13, 150), (16, 158), (18, 215), (13, 232), (12, 240), (3, 240)], r=2, n=36), o)); D["supports"] = reunir(*[bouge(pave((0, 0, 0), (26, 62, 14), 3), (45, 143, z)) for z in (300, 520)], *[bouge(bague([(12.2, -7), (18, -7), (18, 7), (12.2, 7)], r=1, n=30), (45, 185, z)) for z in (300, 520)])
    return D
def axe_y(M): P, T = M; return np.c_[P[:, 0], P[:, 2], -P[:, 1]], T
def canon():
    """canon à mousse : flacon de 1 L, tête, buse à éventail, raccord rapide"""
    h = 128.; S = [(0, 74, 74, 30), (0, 92, 92, 40, 0, 5), (6, 96, 96, 44, 0, 6), (h, 96, 96, 44, 0, 24), (h + 22, 58, 58, 28.5, 0, 8), (h + 28, 54, 54, 27), (h + 42.6, 54, 54, 27)]
    R = rangs(S); D = {"corps": flacon(R, 9), "bague": bouge(bouchon(33, 20, 30), (0, 0, h + 25.75))}
    def f(p):
        x, y, z = p.T; z = z - h - 45; d = arrondi2(np.hypot(x, y) - 19, np.abs(z - 14) - 14, 3); return uni(6, d, arrondi2(np.hypot(y, z - 24) - 14.5, np.abs(x - 4) - 34, 3))
    D["tete"] = mouler(f, (-34, -22, h + 45), (42, 22, h + 86), 1.8, .09, 30); D["buse"] = reunir(base_x(secteur([(0, 0), (19, 0), (20, 2), (20, 20), (17, 24), (12, 24), (10, 18), (0, 18)], n=72, mod=lambda q, z, t: np.where((q > 18) & (z > 1), q + .7 * np.cos(16 * t), q)), (38.1, 0, h + 69)), pave((66, 0, h + 80), (22, 34, 3), .8), pave((66, 0, h + 58), (22, 34, 3), .8))
    D["raccord"] = base_x(bague([(0, 0), (7, 0), (8.5, 3), (8.5, 16), (6.5, 18), (6.5, 22), (9, 24), (9, 34), (0, 34)], r=.6, n=32, k=2), (-64, 0, h + 69)); return etiqueter(D, peau_flacon(R), 76, 18, h - 16, ["MOUSSE"], [("CANON", 1), ("1 L", 1)], part=.4, r=5, utile=.85)

# ================================================================ aspirateur eau et poussière
def aspirateur():
    r = 150.; D = {"cuve": bague([(0, 74), (r - 8, 74), (r, 82), (r, 300), (r + 3, 302), (r + 3, 308), (0, 308)], r=1.5, n=80, k=2)}
    def tete(p):
        x, y, z = p.T; q = np.hypot(x, y); d = arrondi2(q - 153 + .0016 * np.maximum(z - 312, 0) ** 2, np.abs(z - 352) - 43.6, 16); d = uni(12, d, arrondi2(np.hypot(x, y) - 92, np.abs(z - 402) - 26, 14)); f = np.full(len(x), 1e3)
        for a in range(-3, 4): f = np.minimum(f, np.maximum(np.abs(y - 13 * a) - 2.6, np.abs(z - 402) - 11))
        return oter(1, d, np.maximum(f, 60 - x))
    D["tete"] = mouler(tete, (-156, -156, 306), (156, 156, 432), 4.6, .3, 80); D["poignee"] = sens(tube(courbe([(0, -86, 418), (0, -84, 450), (0, -60, 466), (0, 0, 470), (0, 60, 466), (0, 84, 450), (0, 86, 418)], 40)[0], 10, 14))
    D["interrupteur"] = bouge(pave((0, 0, 0), (12, 34, 18), 2), (138, 60, 352)); D["attaches"] = reunir(*[bouge(pave((0, 0, 0), (34, 11, 62), 3), (0, s * 158.6, 318)) for s in (-1, 1)])
    D["embase"] = bague([(0, 52), (r - 2, 52), (r + 6, 58), (r + 6, 76), (r + 1, 81.7), (r + .3, 81.7), (r - 7, 73.7), (0, 73.7)], r=1.5, n=64, k=2); R = []
    for a in np.arange(4) * np.pi / 2 + np.pi / 4: c = np.array([128 * np.cos(a), 128 * np.sin(a), 0]); R += [bouge(axe_y(bague([(0, -10), (20, -10), (24, -6), (24, 6), (20, 10), (0, 10)], r=1.5, n=24, k=1)), c + [0, 0, 24]), bouge(bague([(0, 44), (14, 44), (14, 52.5), (0, 52.5)], r=1, n=24), c), bouge(pave((0, 0, 0), (12, 27, 6), 1), c + [0, 0, 47]), *[bouge(pave((0, 0, 0), (12, 3, 34), .8), c + [0, s * 12, 30]) for s in (-1, 1)]]
    D["roulettes"] = reunir(*R); D["entree"] = base_x(bague([(0, 0), (34, 0), (34, 6), (25, 8), (25, 34), (0, 34)], r=1, n=48), (143, -40, 230))
    D["flexible"] = flexible([(166, -40, 230), (205, -42, 226), (240, -80, 150), (238, -150, 60), (190, -215, 19), (90, -238, 17.5), (-20, -215, 17.5), (-60, -190, 17.5)], 17, 10, 12)
    return etiqueter(D, cylindre(r, 300), 200, 112, 200, ["EAU ET POUSSIÈRE"], [("20 L", 1)], part=.5, u0=62, r=6, utile=.86)

# ================================================================ contexte : aile et roue avant gauche
def lire(fichier, nom):
    t = open(os.path.join(SCAD, fichier)).read(); i = t.index(f"module {nom}("); s = t[i:t.index(";\n", i)]; P = json.loads(re.search(r"points=(\[.*?\]\])", s, re.S).group(1)); F = json.loads(re.search(r"faces=(\[.*?\]\])", s, re.S).group(1)); return np.array(P, float), np.array(F)[:, [0, 2, 1]]
YR = -500.; XR = -330.
def contexte():
    """aile : repère véhicule tourné d'un quart de tour ; l'avant de la voiture regarde vers la gauche"""
    P, T = lire("carrosserie_panneaux.scad", "pan_aile_g"); aile = compact(*alleger(np.c_[P[:, 1] - 890 + XR, -P[:, 0] + YR, P[:, 2]], T, 1.1, 120)); t = lambda M: (np.c_[M[0][:, 1] + XR - 130, -M[0][:, 0] + YR, M[0][:, 2] + 316], M[1])
    J = [t(compact(*alleger(*lire("roues_formes.scad", n), e, 60))) for n, e in (("rdm_j_alliage", 4.), ("rdm_j_polie", .4), ("rdm_j_cache", .15))]
    pr = [(206, -82), (222, -86), (268, -102, 14), (296, -96, 14), (312, -80, 8), (316, -40, 4), (316, 40, 4), (312, 80, 8), (296, 96, 14), (268, 102, 14), (222, 86), (206, 82)]
    pn = secteur([(206, -80), (224, -84), (250, -99), (272, -102), (294, -97), (309, -84), (315, -64), (316, -44), (309, -43), (309, -35), (316, -34), (316, -6), (308.5, -5), (308.5, 5), (316, 6), (316, 34), (308.5, 35), (308.5, 43), (316, 44), (315, 64), (309, 84), (294, 97), (272, 102), (250, 99), (224, 84), (206, 80)], n=84)
    return {"aile": aile, "jante": J[0], "jante_polie": J[1], "cache": J[2], "pneu": t(axe_y(pn))}

FIN = {"fond": .008, "couleur": .008, "capot": .04, "gel": .04, "enrouleur": .05, "roulettes": .05, "tete": .14, "lance": .04, "supports": .04, "entree": .05, "manches": .04, "virole": .03, "dome": .05, "corps": .06, "bouchon": .02, "bague": .02, "matiere": .05, "bouton": .03, "sonde": .03, "poignee": .05, "cable": .06, "flexible": .12, "cuve": .04, "roues": .06, "moyeux": .06, "anse": .06, "buse": .02, "couvercle": .02, "pneu": .1, "valve": .05, "decor": .01, "plateau": .05, "mousse": .05, "coupe": .05, "lustrage": .05, "embase": .06, "guidon": .08}
def leger(n, m): e = FIN.get(n, 0); return compact(*alleger(*compact(*m), e, 80)) if e else m
TOUT = [shampooing, jantes, ferreux, polish, protection, plastiques, vitres, tissus, clim, desodorisant, cire, argile, gant, microfibres, brosses, seau_lavage, seau_rincage, polisseuse, mousses, nhp, canon, aspirateur, contexte]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for f in TOUT:
        k = f.__name__
        if k in M and not any(k.startswith(v) for v in voulu) and "--tout" not in sys.argv: continue
        t = time.time(); M[k] = {n: leger(n, m) for n, m in f().items()}; print(f"{k}: {sum(len(m[1]) for m in M[k].values())} triangles, {time.time() - t:.0f} s", {n: len(m[1]) for n, m in M[k].items()}, flush=True); pickle.dump(M, open(CACHE, "wb"))
    S = {f"ev_{f.__name__}_{n}": bouge(m, LIEU[f.__name__]) for f in TOUT for n, m in M[f.__name__].items()}; print("total", sum(len(m[1]) for m in S.values()), "triangles")
    open(os.path.join(SCAD, "entretien_vehicule_formes.scad"), "w").write("// Fichier produit par outils/entretien_vehicule_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()))
if __name__ == "__main__": main()
