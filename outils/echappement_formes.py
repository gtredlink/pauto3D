#!/usr/bin/env python3
"""Pièces de la vue « echappement » (ligne essence) : écrit scad/echappement_formes.scad, un polyèdre par morceau.

    python3 outils/echappement_formes.py

Repère véhicule : x vers l'avant, y vers la gauche, z vers le haut ; origine au centre de la face d'échappement de la
culasse, à hauteur des conduits. Conduits à y = ±42,5 et ±127,5 et goujons décalés de (28, 14) comme dans culasse.scad.
La ligne descend derrière le moteur puis file vers l'arrière (-x) à z = ZL ; tubes droits raccourcis (1,9 m au lieu de 3,8 environ)."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from echappement_outils import *
from maillage import miroir, scad_module
ICI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
M = {}
R, EP = 26.0, 1.5                    # tube principal Ø 52
XC, ZL, ZA = -95.0, -450.0, -365.0   # axe de la descente, axe sous plancher, axe après le passage d'essieu
PORTS = [-127.5, -42.5, 42.5, 127.5]
droit = lambda x0, x1, z=ZL, y=0: [(x0, y, z), (x1, y, z)]


# ------------------------------------------------------------------ collecteur tubulaire et son joint
def formes_bride(marge):
    F = [f for y in PORTS for f in (cadre(y, 0, 38 + 2 * marge, 27 + 2 * marge, 13 + marge), disque(y - 28, 14, 8.5 + marge * .3), disque(y + 28, -14, 8.5 + marge * .3))]
    return contour(uni(16, *F, capsule((-127, 0), (127, 0), 9)), (-185, -45), (185, 45), 1.6, .09)
GOUJONS = [(y + s * 28, -s * 14) for y in PORTS for s in (1, -1)]
trous_g = lambda r: [cercle(*p, r, 20) for p in GOUJONS]
def collecteur():
    lum = [contour(cadre(y, 0, 38.6, 27.2, 13), (y - 25, -20), (y + 25, 20), 1, .04) for y in PORTS]
    M["joint_collecteur"] = reunir(yz(plaque(formes_bride(5), lum + trous_g(4.4), 1.2, .15), -1.4), *[cordon(np.c_[np.full(len(c), x), c], .75, 6) for y in PORTS for x in (-.7,)
                                   for c in [contour(cadre(y, 0, 43.5, 32, 15.5), (y - 30, -25), (y + 30, 25), 2, .08)]])
    T, S = [], []
    for y in PORTS:
        e, s = abs(y) > 100, np.sign(y); xb = XC + (-19.6 if e else 19.6)
        P = [(-3, y, 0), (-66, y, 0), (xb, s * 19.6, -58), (xb, s * 19.6, -126)] if e else [(-3, y, 0), (-70, y, 0), (xb, s * 19.6, -62), (xb, s * 19.6, -126)]
        C = chemin(P, (44, 44) if e else (34, 34), 6); C = np.vstack([[C[0]], [C[0] - X * d for d in (6, 12, 18, 24) if C[0][0] - d > C[1][0] + 2], C[1:]]); l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
        k = np.clip((l - 9) / 40, 0, 1); k = k * k * (3 - 2 * k); sec = np.c_[19.2 + (19 - 19.2) * k, 13.4 + (19 - 13.4) * k, 2.6 - .6 * k]
        T.append(tuyau(C, sec, 1.6, 36, 20, bouts=(1, 0))); S.append(soudure((-13.0, y, 0), -X, 19.8, 14.0, 1.7, 48, 2.6)); S.append(soudure((xb, s * 19.6, -109.6), -Z, 19.4, r=1.6, n=52))
    M["collecteur_tubes"] = reunir(*T)
    st = profil([(-109, 38, 38, 4.5), (-112, 40.5, 40.5, 4.2), (-128, 40.5, 40.5, 4), (-172, 26, 26, 2), (-188, 26, 26, 2)], 10); C = np.c_[np.full(len(st), XC), np.zeros(len(st)), st[:, 0]]
    toit = [(p[0], p[1]) for p in anneaux([(0, 0, 0), (0, 0, -1)], (38.5, 38.5, 4.5), np.arange(64) * 2 * np.pi / 64, X)[0]]
    b3, q = bride3(R + .1, 50, 11); g = [pose(M_, (XC + a, b, z)) for a, b in q for M_, z in ((tour([(0, -28), (3.9, -28)] + filets(4.9, -27, -3) + [(4.9, 11), (4.4, 12), (0, 12)], 22), -190),)]
    M["collecteur_corps"] = reunir(yz(plaque(formes_bride(4.5), [contour(cadre(y, 0, 38.8, 27.4, 13), (y - 25, -20), (y + 25, 20), 1, .04) for y in PORTS] + trous_g(4.4), 10, .9), -11.4),
                                   coque(C, st[:, 1:], EP, 64, haut=X), pose(plaque(toit, ep=2, b=.5), (XC, 0, -111)), pose(b3, (XC, 0, -190)), *g, soudure((XC, 0, -177.5), -Z, R + .4, r=1.6), *S)
    M["joint_1"] = pose(reunir(bride3(R + .8, 50, 1.8, 5.6, rb=11, marge=6)[0], *[tour([(r, 1.0), (r + 1, .8), (r + 1, 2.0), (r, 2.0)], 56) for r in (29, 32)]), (XC, 0, -192))
    M["goujons"] = reunir(*[selon(tour([(0, -34), (3.0, -34)] + filets(3.95, -33, -13, 2.8) + [(3.95, 2)] + filets(3.95, 3, 18, 2.8) + [(3, 19), (0, 19)], 14), (0, y, z), X) for y, z in GOUJONS])
    M["ecrous_collecteur"] = reunir(*[selon(ecrou(8, 12), (-11.45, y, z), -X) for y, z in GOUJONS])
    M["ecrous_descente"] = reunir(*[selon(ecrou(10), (XC + a, b, -203.05), -Z) for a, b in q])


# ------------------------------------------------------------------ tube de descente, rotule à ressorts, flexible
SA_O, SA_D = np.array([XC, 0, -227.0]), np.array([-.78, .55, .30]); SA_D = SA_D / np.linalg.norm(SA_D)
BOULON2 = 53.0
def descente():
    z = profil([(-204, R, R, 2), (-234, R, R, 2), (-262, 54, 54, 2), (-268, 54, 54, 2), (-270, 55.6, 55.6, 2), (-276, 55.6, 55.6, 2), (-278, 54, 54, 2), (-334, 54, 54, 2), (-336, 55.6, 55.6, 2), (-342, 55.6, 55.6, 2), (-344, 54, 54, 2), (-348, 54, 54, 2), (-371, R, R, 2)], 9)
    C1 = np.c_[np.full(len(z), XC), np.zeros(len(z)), z[:, 0]]; C2 = chemin([(XC, 0, -371.5), (XC, 0, ZL), (-227, 0, ZL)], 76, 6); C = np.vstack([C1, C2]); S = np.vstack([z[:, 1:], np.tile([R, R, 2], (len(C2), 1))])
    corps = tuyau(C, S, EP, 52, 50, X); b3, _ = bride3(R + .1, 50, 11); b = SA_O + SA_D * (R - 4)
    M["descente"] = reunir(corps, pose(b3, (XC, 0, -203)), soudure((XC, 0, -205), -Z, R + .4), selon(tour([(9.1, 0), (14.5, 0), (14, 9), (12.6, 14), (9.1, 14)], 40), b, SA_D), soudure(SA_O + SA_D * (R + 2.4), SA_D, 14.6, r=1.5),
                           soudure((XC, 0, -232), -Z, R + .4), soudure((XC, 0, -372), -Z, R + .4), pose(yz(bride2(R + .1, BOULON2, 8), 0), (-204, 0, ZL)), soudure((-194.8, 0, ZL), -X, R + .4), 
                           # patte de reprise sur le carter moteur
                           pose(reunir(plaque(contour(uni(8, cadre(0, 0, 44, 30, 6), capsule((0, 0), (0, 34), 13)), (-30, -22), (30, 55), 1.2), [cercle(0, 34, 5.5, 24)], 3, .6)), (XC + 53.5, 0, -304), Y, Z))
    # rotule : bague graphitée à portée sphérique, serrée par deux vis à ressort
    M["joint_2"] = selon(tour([(R + .15, 0), (39.5, 0)] + [(np.sqrt(max(43.5 ** 2 - (3 + q) ** 2, 0)) - 3.8, q) for q in np.linspace(1, 15, 10)] + [(R + .15, 16.5)], 64), (-204.2, 0, ZL), -X)
    M["vis_rotule"] = reunir(*[selon(reunir(tour([(0, -74), (3.6, -74)] + filets(4.9, -73, -53, 1.5) + [(5.1, -52), (5.1, 0), (12.5, 0), (12.5, 2), (0, 2)], 28), hexa(15, 6, 1.6)), (-267, s * BOULON2, ZL), -X) for s in (1, -1)])
    M["ressorts_rotule"] = reunir(*[selon(ressort(8.8, 1.6, 5.4, 30.6, 20, 7), (-236.2, s * BOULON2, ZL), -X) for s in (1, -1)])
    M["ecrous_rotule"] = reunir(*[selon(ecrou(10), (-195.95, s * BOULON2, ZL), X) for s in (1, -1)])


def flexible():
    ev = np.array([(-211, 43.9), (-215, 42.6), (-219, 40.0), (-223, 36.0), (-227.5, 31.0), (-236, R + .5), (-244, R + .5), (-262, R + .5)])
    fl = np.arange(-262, -423, -161.0)
    M["flexible_corps"] = reunir(coque(np.c_[ev[:, 0], 0 * ev[:, 0], 0 * ev[:, 0] + ZL], rond(ev[:, 1] + 1.4), 1.4, 60), pose(yz(bride2(40.5, BOULON2, 8, marge=5), 0), (-236, 0, ZL)), soudure((-227.6, 0, ZL), X, 40.4, r=1.4),
                                 *[selon(bague(R + .3, 36.2, 20, 1.6, 60), (x, 0, ZL), -X) for x in (-272, -388)], *[selon(tour([(R + .2, 0), (35.4, 0), (36.8, 1.2), (35.4, 2.6), (R + .2, 2.6)], 60), (x, 0, ZL), -X) for x in (-275, -286, -391, -402)],
                                 coque(droit(-262, -291), (R + .5, R + .5, 2), 1.4, 48), tuyau(droit(-389, -429), R, EP, 48, 30, bouts=(0, 1)), pose(yz(bride2(R + .1, 50, 10), 0), (-434, 0, ZL)), soudure((-423, 0, ZL), X, R + .4), soudure((-262, 0, ZL), X, R + .9))
    n = 15; x = np.linspace(-290, -390, 4 * n + 1); M["flexible_soufflet"] = selon(tour([(24.5, 0)] + [(29.4 + 1.6 * np.cos(np.pi * k / 2), -290 - q) for k, q in enumerate(x)] + [(24.5, 100)], 26), (-290, 0, ZL), -X)
    M["flexible_tresse"] = tresse(-289, -391, 32.6, ZL, 26, 5.2, 185, lambda t: 32.4 + 1.6 * np.sin(np.pi * np.clip(t, 0, 1)) ** .6)


def boulons(x0, x1, ec, z=ZL, d=10):
    """vis (tête à l'arrière) et écrous d'une bride serrée entre x0 (avant) et x1 (arrière)"""
    return reunir(*[selon(vis(d, x0 - x1 + 18, filet=18), (x1 - .05, s * ec, z), -X) for s in (1, -1)]), reunir(*[selon(ecrou(d), (x0 + .05, s * ec, z), X) for s in (1, -1)])
def joint_plat(x, ec=50): return pose(yz(reunir(bride2(R + .8, ec, 1.8, 5.6, 10.5, 6), *[tour([(r, .8), (r + 1, .6), (r + 1, 2.0), (r, 2.0)], 56) for r in (28.5,)]), 0), (x, 0, ZL))


# ------------------------------------------------------------------ catalyseur et filtre à particules, coupés
def pot(nom, st, fen, a0, a1, n=66):
    """enveloppe d'axe -x : corps fixe, et panneau découpé de fen[0] à fen[1] entre les angles a0 et a1"""
    f = lambda s: np.c_[s[:, 0], 0 * s[:, 0], 0 * s[:, 0] + ZL]
    st = st[np.argsort(-st[:, 0])]; g = lambda x0, x1: (lambda q: q[np.argsort(-q[:, 0])])(entre(st[::-1], x1, x0))
    A, B, D = g(st[0, 0], fen[0]), g(*fen), g(fen[1], st[-1, 0]); jeu = .12
    M[nom + "_fenetre"] = coque(f(g(fen[0] - jeu, fen[1] + jeu)), g(fen[0] - jeu, fen[1] + jeu)[:, 1:], 1.5, n, a0 + .12, a1 - .12)
    return [coque(f(A), A[:, 1:], 1.5, n), coque(f(B), B[:, 1:], 1.5, n, a1, a0 + 360), coque(f(D), D[:, 1:], 1.5, n)]


SB_O, SB_D = np.array([-737.0, 0, ZL]), np.array([0, .42, .91]); SB_D = SB_D / np.linalg.norm(SB_D)
def bourrelet(x, a, b, e, h=1.7): return [(x, a, b, e), (x - 2, a + h, b + h, e), (x - 7, a + h, b + h, e), (x - 9, a, b, e)]
def catalyseur():
    a, b, e = 80, 57, 2.2; st = profil([(-437, R, R, 2), (-458, R, R, 2), (-500, a, b, e), (-506, a, b, e), *bourrelet(-508, a, b, e), *bourrelet(-655, a, b, e), (-668, a, b, e), (-712, R, R, 2), (-768, R, R, 2)], 11)
    c, n, _ = bloc_coupe(a - 6, b - 6, e, -512, -585, -656, 4.8, .9)
    M["catalyseur_corps"] = reunir(*pot("catalyseur", st, (-520, -704), -2, 104), pose(yz(bride2(R + .1, 50, 10), 0), (-446, 0, ZL)), soudure((-447.5, 0, ZL), -X, R + .4), soudure((-459, 0, ZL), -X, R + .5),
                                   pose(yz(bride2(R + .1, 50, 10), 0), (-770, 0, ZL)), soudure((-758.5, 0, ZL), X, R + .4), soudure((-714, 0, ZL), -X, R + .4), selon(tour([(9.1, 0), (14.5, 0), (14, 9), (12.6, 14), (9.1, 14)], 40), SB_O + SB_D * (R - 4), SB_D), soudure(SB_O + SB_D * (R + 2.4), SB_D, 14.6))
    M["catalyseur_monolithe"] = c[0] + [0, 0, ZL], c[1]; M["catalyseur_nappe"] = n[0] + [0, 0, ZL], n[1]


PRISES = [(-846.0, 128), (-1022.0, 128)]
CAPT = np.array([-934.0, -78.0, ZL + 168])
def filtre():
    a = 70; st = profil([(-773, R, R, 2), (-796, R, R, 2), (-834, a, a, 2), (-856, a, a, 2), *bourrelet(-858, a, a, 2), *bourrelet(-1004, a, a, 2), (-1034, a, a, 2), (-1074, R, R, 2), (-1117, R, R, 2)], 11)
    c, n, bo = bloc_coupe(a - 6, a - 6, 2, -862, -935, -1008, 4.7, .95, True); L = pot("filtre", st, (-872, -1066), -4, 100); Mt = []
    for x, g in PRISES:
        d = np.array([0, np.cos(rad(g)), np.sin(rad(g))]); p = np.array([x, 0, ZL]) + d * (a - 2); C = chemin([p, p + d * 26, [x, p[1] + d[1] * 26, p[2] + d[2] * 26 + 34]], 14, 10)
        Mt += [tuyau(C, 4, .8, 20, 12, X, (0, 1)), selon(tour([(4, 0), (9, 0), (8, 3.5), (5.2, 6), (4, 6)], 28), p, d), pose(tour([(3.9, 0), (4.0, 0), (5.0, 1.6), (4.0, 3.6), (3.9, 3.6)], 24), C[-1] - [0, 0, 8])]
    M["filtre_corps"] = reunir(*L, *Mt, pose(yz(bride2(R + .1, 50, 10), 0), (-782, 0, ZL)), soudure((-783.5, 0, ZL), -X, R + .4), soudure((-797, 0, ZL), -X, R + .5), soudure((-1076, 0, ZL), -X, R + .4))
    for k, m in (("monolithe", c), ("nappe", n), ("bouchons", bo)): M["filtre_" + k] = m[0] + [0, 0, ZL], m[1]


def capteur():
    o = CAPT; bx = lambda *k, **q: boite(*k, **q); lo = lambda m, d=(0, 0, 0): (m[0] + o + np.array(d, float), m[1]); D, col = [], []
    corps = [lo(bx(50, 32, 20, 5, 1.6), (0, 0, -8)), lo(bx(44, 26, 4, 4, 1.2), (0, 0, 12)), *[lo(bx(3, 24, 1.4, 1, .4), (k * 7, 0, 15.6)) for k in range(-2, 3)]]
    for s in (1, -1):
        corps.append(lo(tour([(0, -28), (2.4, -28), (4.6, -23), (3.7, -22.6), (3.7, -19), (4.6, -18.6), (3.7, -14), (3.7, -10), (6, -10), (6, -7), (0, -7)], 28), (s * 14, 0, 0)))
        corps.append(lo(reunir(plaque(contour(uni(6, disque(0, 0, 9), cadre(-s * 8, 0, 12, 18, 2)), (-20, -14), (20, 14), .9), [cercle(0, 0, 4.2, 20)], 6, .6)), (s * 33, 0, -7)))
    corps.append(selon(reunir(boite(24, 14, 18, 3, .8, 0), boite(21, 11, 6, 2, .5, 18, trous=[cercle(q, 0, 1.4, 12) for q in (-6, 0, 6)]), boite(7, 2.6, 13, .8, .4, 5, 0, 8)), o + [0, 15.5, 2], Y))
    M["capteur"] = reunir(*corps)
    # patte de tôle pliée et deux vis M6
    P = lo(plaque(contour(cadre(0, 0, 92, 24, 6), (-50, -16), (50, 16), 1.2), [cercle(s * 33, 0, 3.4, 18) for s in (1, -1)], 2, .4), (0, 0, -9.05)); ail = pose(plaque(contour(uni(4, cadre(0, 12, 34, 28, 6)), (-20, -6), (20, 30), 1), [cercle(0, 17, 4.3, 22)], 2, .4), o + [0, -12, -9], X, Z)
    M["capteur_patte"] = reunir(P, ail, *[lo(vis(6, 14), (s * 33, 0, -.95)) for s in (1, -1)])
    for i, (x, g) in enumerate(PRISES):
        d = np.array([np.cos(rad(g)), np.sin(rad(g))]); r = 68 + 26; b = np.array([x, d[0] * r, ZL + d[1] * r + 34 - 15]); h = o + [(14, -14)[i], 0, -12.5]; q = b[2] + 34
        D.append(tuyau(chemin([b, [x, b[1], q], [h[0], h[1], h[2] - 34], h], 24, 9), 6.4, 2.35, 24, 18, X))
        for p, s in ((b + [0, 0, 4], 1), (h - [0, 0, 9], -1)): col.append(pose(reunir(bague(6.4, 7.3, 6, .3, 28), pose(boite(5, 4, 6, 1, .4), (0, 8.6, 0))), p))
    M["capteur_durites"] = reunir(*D); M["capteur_colliers"] = reunir(*col)


# ------------------------------------------------------------------ silencieux, manchons, suspentes
def silencieux(nom, C, a, b, e, s0, s1, fen, a0, a1, cloisons, haut=Z, n=70):
    """corps serti d'axe C(s), fonds emboutis, panneau de visite entre fen[0] et fen[1] ; cloisons : [(s, trous)]"""
    f = lambda s: np.array([C(q) for q in s]); g = 2.4; bo = lambda s, d: [(s, a, b, e), (s + d * 1.5, a + g, b + g, e), (s + d * 6, a + g, b + g, e)]
    st = np.array(bo(s0 + 8, -1)[::-1] + bo(s1 - 8, 1)); st = np.vstack([st[:3], st[3:]]); mil = lambda p, q: entre(st, p, q)
    def fond(s, d):                                               # embouti bombé, serti sur la virole
        k = [(s + d * 6, a + g - .6, b + g - .6, e), (s + d * 6, a - 4, b - 4, e), (s + d * 3, a - 8, b - 8, e), (s + d * 7.5, a * .72, b * .66, e), (s + d * 9, a * .35, b * .3, e)]
        t = np.arange(n) * 2 * np.pi / n; return np.array([C(q[0]) + ovale(*q[1:], t) @ np.array([v, haut]) for q in k])
    w = C(1.0) - C(0.0); w = w / np.linalg.norm(w); v = np.cross(w, haut); F = []
    for s, d in ((s0 + 8, -1), (s1 - 8, 1)):
        G = fond(s, d); G2 = fond(s - d * 1.4, d); m = len(G); P = np.vstack([G.reshape(-1, 3), G[-1].mean(0), G2.reshape(-1, 3), G2[-1].mean(0)]); N = m * n + 1; j = np.arange(n); j2 = (j + 1) % n; q = (m - 1) * n
        T = np.vstack([nappe(G), np.c_[q + j, np.full(n, m * n), q + j2], nappe(G2)[:, ::-1] + N, np.c_[q + j, q + j2, np.full(n, m * n)] + N, np.c_[j, j2, N + j2], np.c_[j, N + j2, N + j]]); F.append(dehors((P, T)))
    p, q = fen; ens = [coque(f(mil(st[0, 0], p)[:, 0]), mil(st[0, 0], p)[:, 1:], 1.2, n, haut=haut), coque(f([p, q]), (a, b, e), 1.2, n, a1, a0 + 360, haut), coque(f(mil(q, st[-1, 0])[:, 0]), mil(q, st[-1, 0])[:, 1:], 1.2, n, haut=haut)]
    M[nom + "_fenetre"] = coque(f([p + .12, q - .12]), (a, b, e), 1.2, n, a0 + .1, a1 - .1, haut)
    cl = []
    for s, tr in cloisons:
        c2 = ovale(a - 1.4, b - 1.4, e, np.arange(64) * 2 * np.pi / 64); cl.append(pose(plaque(c2, tr, 1.4, .2), C(s), v, haut) if np.dot(np.cross(v, haut), w) > 0 else pose((lambda m: (m[0] * [1, 1, -1], m[1][:, ::-1]))(plaque(c2, tr, 1.4, .2)), C(s), v, haut))
        cl.append(cordon(f([s])[0] + (ovale(a - 1.6, b - 1.6, e, np.arange(64) * 2 * np.pi / 64) @ np.array([v, haut])) + w * .7, 1.5))
    return ens + F + cl


def crochet(p, z0, y1=1, x1=1): return tige((p[0], p[1], z0 + 4.6), 34, 34, sens=X * x1, cote=Y * y1)
def intermediaire():
    a, b, e = 76, 56, 2.3; C0 = lambda s: np.array([-s, 0, ZL]); k = [(q, r) for q, r in ((-52, 14), (52, 14), (-50, -16), (50, -16), (0, 40), (0, -40))]
    trous = [cercle(0, 0, R + .1, 40)] + [cercle(q, r, 7, 18) for q, r in k]
    L = silencieux("inter", C0, a, b, e, 1168, 1392, (1186, 1374), -8, 118, [(1234, trous), (1322, trous)])
    C = chemin([(-1386, 0, ZL), (-1446, 0, ZL), (-1530, 0, ZA), (-1595.5, 0, ZA)], 75, 6)
    avant = np.array([(-1094, R + 2.0), (-1118, R + 2.0), (-1126, R + .2), (-1174, R)])
    M["inter_corps"] = reunir(*L, tuyau(np.c_[avant[:, 0], 0 * avant[:, 0], 0 * avant[:, 0] + ZL], rond(avant[:, 1]), 1.6, 42, 30, bouts=(1, 0)), tuyau(C, R, EP, 42, 30, bouts=(0, 1)), soudure((-1159, 0, ZL), X, R + .8, r=1.8), soudure((-1401, 0, ZL), -X, R + .8, r=1.8),
                                crochet((-1150, 0), ZL + R), crochet((-1560, 0), ZA + R))
    M["inter_perfore"] = reunir(perfore((-1172, 0, ZL), -X, R - .1, 216, 1.2, 14, .31))


XS, YS0, YS1 = -1722.0, -112.0, -478.0      # axe du silencieux arrière, extrémités
def arriere():
    a, b, e = 112, 74, 2.5; C0 = lambda s: np.array([XS, -s, ZA]); d = 48.0
    # a = demi-axe le long de x ; le côté (angle 0) regarde l'arrière du véhicule
    tr = lambda pris: [cercle(-s * d, 0, R + .1, 40) for s in (1, -1) if s in pris] + [cercle(0, 0, R - 5.9, 36)] + [cercle(x, y, 7, 18) for x in (-24, 24) for y in (44, -44)] + [cercle(0, y, 7, 18) for y in (50, -50)]
    L = silencieux("arriere", C0, a, b, e, -YS0, -YS1, (-YS0 + 20, -YS1 - 20), -10, 118, [(218, tr((1, -1))), (372, tr((1, -1)))])
    C = np.vstack([[(-1572, 0, ZA), (-1596, 0, ZA), (-1604, 0, ZA)], chemin([(-1606, 0, ZA), (XS + d, 0, ZA), (XS + d, -124, ZA)], 66, 6)]); rr = np.r_[R + 2.0, R + 2.0, R + .2, np.full(len(C) - 3, R)]
    so = chemin([(XS - d, -466, ZA), (XS - d, -566, ZA), (XS - d - 92, -566, ZA)], 70, 6); ys = -566.0; xs = XS - d - 92
    M["arriere_corps"] = reunir(*L, tuyau(C, rond(rr), 1.6, 42, 34, bouts=(1, 0)), tuyau(so, R, EP, 42, 30, bouts=(0, 1)), soudure((XS + d, YS0 + 9, ZA), Y, R + .8, r=1.8), soudure((XS - d, YS1 - 9, ZA), -Y, R + .8, r=1.8),
                                  crochet((XS + 12, -190), ZA + b, 1), crochet((XS + 12, -420), ZA + b, -1))
    M["arriere_tubes"] = reunir(perfore((XS + d, -124, ZA), -Y, R - .1, 262, 1.2, 12, .31), perfore((XS - d, -466, ZA), Y, R - .1, 262, 1.2, 12, .31), perfore((XS, -196, ZA), -Y, 20, 198, 1.2, 12, .31))
    # embout poli : double paroi, lèvre roulée
    st = np.array([(xs + 18, 27.2, 27.2, 2), (xs + 6, 27.2, 27.2, 2), (xs - 8, 33, 31, 2.1), (xs - 22, 41, 35, 2.2), (xs - 40, 45, 37, 2.3), (xs - 98, 47, 38.5, 2.3), (xs - 103, 46.6, 38.1, 2.3), (xs - 105, 45, 36.5, 2.3)])
    inn = np.array([(xs - 105, 45, 36.5, 2.3), (xs - 103, 43, 34.5, 2.3), (xs - 92, 41.8, 33.3, 2.3), (xs - 40, 40, 32, 2.3), (xs - 22, 36, 30.5, 2.2), (xs + 1, 26.2, 26.2, 2)]); f = lambda q: np.c_[q[:, 0], 0 * q[:, 0] + ys, 0 * q[:, 0] + ZA]
    G = np.vstack([anneaux(f(st), st[:, 1:], np.arange(60) * 2 * np.pi / 60), anneaux(f(inn), inn[:, 1:], np.arange(60) * 2 * np.pi / 60)]); T = nappe(np.vstack([G, G[:1]])); T = np.where(T >= len(G) * 60, T - len(G) * 60, T)
    M["embout"] = reunir(dehors((G.reshape(-1, 3), T)), selon(vis(6, 9), (xs + 12, ys, ZA - 27.4), -Z))


def a_gauche():
    """le silencieux arrière est dessiné côté droit ; il est monté à gauche, sortie vers l'observateur"""
    for k in ("arriere_corps", "arriere_fenetre", "arriere_tubes", "embout", "suspentes_arriere"): M[k] = miroir(M[k])


def accessoires():
    for nom, o, r, inc in (("collier_1", (-1106, 0, ZL), R + 2.3, 52), ("collier_2", (-1586, 0, ZA), R + 2.3, 52)):
        for m, k in zip(collier(r, 36), ("bande", "vis")): M[f"{nom}_{k}"] = pose(m, o, (0, np.cos(rad(inc)), np.sin(rad(inc))), (0, -np.sin(rad(inc)), np.cos(rad(inc))))
    pl = lambda p: pose(suspente(), p, X, Z); h = 34 + 4.6
    M["suspentes_inter"] = reunir(pl((-1150, 23.6, ZL + R + h)), pl((-1560, 23.6, ZA + R + h)))
    M["suspentes_arriere"] = reunir(pl((XS + 12, -190 + 23.6, ZA + 74 + h)), pl((XS + 12, -420 - 23.6, ZA + 74 + h)))
    for nom, o, d, cab in (("sonde_amont", SA_O + SA_D * (R + 10), SA_D, [(0, 0, 52), (0, 0, 92), (0, 46, 126), (20, 130, 130)]), ("sonde_aval", SB_O + SB_D * (R + 10), SB_D, [(0, 0, 52), (0, 0, 92), (-34, 0, 128), (-104, 0, 128)])):
        # rondelle-joint de 2 mm entre bossage et six pans
        c, _, n = sonde(cab); M[nom] = selon(reunir(c, tour([(9.2, -2), (12, -2), (12.4, -1), (12, 0), (9.2, 0)], 36)), o + d * 2, d); M[nom + "_cable"] = selon(n, o + d * 2, d)


def main():
    collecteur(); descente(); flexible(); catalyseur(); filtre(); capteur(); intermediaire(); arriere(); accessoires(); a_gauche()
    M["joint_3"] = joint_plat(-436); M["joint_4"] = joint_plat(-772)
    M["vis_3"], M["ecrous_3"] = boulons(-424, -446, 50); M["vis_4"], M["ecrous_4"] = boulons(-760, -782, 50)
    ent = "// Écrit par outils/echappement_formes.py : ne pas modifier à la main.\n"
    open(os.path.join(ICI, "scad", "echappement_formes.scad"), "w").write(ent + "".join(scad_module("ech_" + n, m, f"{len(m[1])} triangles") for n, m in M.items()))
    if "--quoi" in sys.argv:
        for n, m in M.items(): print(f"{n:24s}{len(m[1]):7d}  " + " ".join(f"{a:.0f}..{b:.0f}" for a, b in zip(m[0].min(0), m[0].max(0))))
    print(sum(len(m[1]) for m in M.values()), "triangles,", len(M), "morceaux")


if __name__ == "__main__": main()
