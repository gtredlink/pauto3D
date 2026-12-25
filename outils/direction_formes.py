#!/usr/bin/env python3
"""Pièces de la vue « direction » : écrit scad/direction_formes.scad (modules dir_...).

    python3 outils/direction_formes.py             # tout ; les pièces de fonderie déjà calculées viennent du cache
    python3 outils/direction_formes.py carter      # recalcule la ou les pièces de fonderie nommées (ou « toutes »)

Repère véhicule de train_avant : X vers l'avant, Y vers la gauche, Z vers le haut, origine au sol ; mm.
Montage repris de deux documents de formation constructeur : crémaillère, poussoir, rotules axiales et soufflets d'une part,
colonne à assistance électrique (moteur, vis sans fin, capteur, calculateur) d'autre part.
Repère de colonne : x vers le haut, y vers la gauche, z le long de l'arbre vers le conducteur, z = 0 au croisillon supérieur.
"""
import os, pickle, sys
import numpy as np
ICI = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.join(ICI, "outils"))
from echappement_outils import (X, Y, Z, bague, boite as tole, cadre, capsule, cercle, chemin, contour, dehors, disque, ecrou, filets, hexa,
                                nappe, plaque, pose, ressort, selon, tour, uni as uni2, vis)
from freinage_formes import arrondi2, barre, boite, cyl, fuseau, oter, uni
from maillage import miroir, reunir, scad_module, tube
from train_avant_formes import fondre
CACHE = os.environ.get("DIR_CACHE", "/tmp/direction_formes.pkl"); PAS = float(os.environ.get("PAS", 1))
n1 = lambda v: np.asarray(v, float) / np.linalg.norm(v)
M = {}

# ================================================================ cotes communes
CR = np.array([-162., 0, 345])                # axe de crémaillère (TA_CREM)
FIX = np.array([-190., 170, 292])             # bossages du berceau (TA_CREM_FIX)
RB, LB = 12.5, 330                            # barre : rayon, demi-longueur
YP, INC = 208, np.radians(35)                 # pignon : position en Y, inclinaison
U = np.array([-np.sin(INC), 0, np.cos(INC)]); W = np.array([np.cos(INC), 0, np.sin(INC)])      # axe du pignon, axe du poussoir
RP, NP, BETA = 7.45, 7, np.radians(20)        # pignon : rayon primitif, dents, hélice
PASD = 2 * np.pi * RP / NP                    # pas de la denture le long de la barre
CC = CR + [0, YP, 0]; PC = CC - W * (8 + RP)
A = CR + [0, 352, 0]                          # centre de la rotule axiale
B = np.array([-140., 640, 386])               # centre de la rotule de direction, au-dessus de l'œil du pivot (face haute Z 362)
TB = n1(B - A); LT = np.linalg.norm(B - A)
VC = np.array([-np.cos(np.radians(24)), 0, np.sin(np.radians(24))]); XC = np.cross(Y, VC)      # axe de colonne
J1 = PC + U * 108; J2 = np.array([-492., 360, 607]); S = n1(J2 - J1); LS = np.linalg.norm(J2 - J1)
colonne = lambda m: pose(m, J2, XC, Y)
pignon = lambda m: pose(m, PC, W, Y)
le_long_y = lambda m, y0=0: pose(m, CR + [0, y0, 0], Z, X)      # z local = Y véhicule
biel = lambda m, d=0: selon(m, B - TB * d, -TB)                 # z local : de la rotule vers la crémaillère

# ================================================================ outils
def loft(G):
    """surface entre anneaux de points, deux bouts fermés"""
    m, n = G.shape[:2]; P = np.vstack([G.reshape(-1, 3), G[0].mean(0)[None], G[-1].mean(0)[None]]); j = np.arange(n); k = (j + 1) % n; b = (m - 1) * n
    return dehors((P, np.vstack([nappe(G), np.c_[np.full(n, m * n), j, k], np.c_[np.full(n, m * n + 1), b + k, b + j]])))
def dents(r0, r1, z0, z1, n, helice=0, k=(.30, .16), m=2):
    """cylindre denté ou cannelé d'axe Z : creux r0, sommet r1, n dents ; helice : tangente de l'angle"""
    a = 2 * np.pi / n; q = [(r0, -.5 + k[0] * .5), (r1, -k[1]), (r1, k[1]), (r0, .5 - k[0] * .5)]
    t = np.array([(r, (i + f) * a) for i in range(n) for r, f in q]); G = []
    for z in np.linspace(z0, z1, m): f = t[:, 1] + helice * z / ((r0 + r1) / 2); G.append(np.c_[t[:, 0] * np.cos(f), t[:, 0] * np.sin(f), np.full(len(t), z)])
    return loft(np.array(G))
def roulement(r0, r1, h, n=9):
    """roulement à billes vu de face : deux bagues, joint en retrait, de z = 0 à z = h"""
    e = (r1 - r0) * .26; return reunir(bague(r0, r0 + e, h, .5, 44), bague(r1 - e, r1, h, .5, 48), tour([(r0 + e - .2, 1), (r1 - e + .2, 1), (r1 - e + .2, h - 1), (r0 + e - .2, h - 1)], 44))
def sdf(nom, f, lo, hi, pas, err=.05, lmax=30):
    g = np.stack(np.meshgrid(*[np.linspace(a, b, 60) for a, b in zip(lo, hi)], indexing="ij"), -1)          # une pièce qui touche le bord de sa grille serait mal maillée
    for k in range(3):
        for i in (0, -1): assert f(np.take(g, i, k).reshape(-1, 3)).min() > 0, f"{nom} : grille trop petite, axe {k}, bout {i}"
    if nom not in C or nom in REFAIRE or "toutes" in REFAIRE:
        print("  ", nom, end=" "); C[nom] = fondre(f, lo, hi, pas * PAS, err, lmax); pickle.dump(C, open(CACHE, "wb"))
    return C[nom]
def collier(r, w=8, oreille=True):
    """collier serré à la pince : bande fine et oreille pincée, axe Z, de z = 0 à z = w"""
    b = bague(r, r + .9, w, .25, 48)
    if not oreille: return b
    o = tube(np.array([(r + .4, -6.5, 0), (r + 3.4, -4.6, 0), (r + 5, -2.4, 0), (r + 3.6, -.7, 0), (r + 3.6, .7, 0), (r + 5, 2.4, 0), (r + 3.4, 4.6, 0), (r + .4, 6.5, 0)]), .5, 4)
    P = o[0].copy(); P[:, 2] = np.where(P[:, 2] > 0, w - .3, .3); return reunir(b, (P, o[1]))

# ================================================================ crémaillère
def carter(p):
    x, y, z = p.T; ay = np.abs(y); rr = np.hypot(x - CR[0], z - CR[2])
    R = 18 + 1.6 * np.clip((ay - 150) / 40, 0, 1) + np.where(ay > 236, .9, 0) - np.where((ay > 242.5) & (ay < 250.5), 1.2, 0)
    d = arrondi2(rr - R, ay - 258, 1.2)
    q = np.stack([(p - PC) @ W, y - YP, (p - PC) @ U], 1); s = np.stack([(p - CC) @ U, y - YP, (p - CC) @ W], 1)
    d = uni(9, d, cyl(q, 2, (0, 0), 22, -41, 52, 2)); d = uni(4, d, cyl(q, 2, (0, 0), 25.5, 43, 52, 1.5)); d = uni(9, d, cyl(s, 2, (0, 0), 21.5, 4, 46, 1.5))
    pied = np.stack([x, ay, z], 1)
    d = uni(9, d, cyl(pied, 2, (FIX[0], FIX[1]), 19.5, 294.6, 327.5, 1.5)); d = uni(8, d, barre(pied, (-186, 160, 306), (-160, 118, 330), 6, 4), barre(pied, (-176, 178, 304), (-150, 186, 326), 7, 6))
    ner = lambda a, b, h0, h1: arrondi2(np.maximum(np.abs(x - CR[0]) - 1.9, z - CR[2] - 17 - h0 - (h1 - h0) * np.clip((y - a) / (b - a), 0, 1)), np.maximum(np.maximum(a - y, y - b), CR[2] - z), 1.2)      # nervures du dessus
    d = uni(5, d, ner(-228, -20, 5, 2), ner(20, 190, 2, 9))
    for y0 in (-20, 20, -105, 105): d = uni(4, d, arrondi2(rr - 20.4, np.abs(y - y0) - 2.2, 1))
    for a in np.radians([60, 180, 300]): d = uni(4, d, barre(q, (22 * np.cos(a), 22 * np.sin(a), 2), (24 * np.cos(a), 24 * np.sin(a), 45), 2, 2.4))
    d = uni(5, d, cyl(np.stack([x, y, z], 1), 2, (-162, -60), 7, 350, 369, 1))                      # bossage de l'évent
    return oter(0, d, rr - 13.3, cyl(q, 2, (0, 0), 9.9, -30, 40), cyl(q, 2, (0, 0), 14.1, -60, -22), cyl(q, 2, (0, 0), 17.6, 21, 70), cyl(s, 2, (0, 0), 16.05, 6, 70),
                cyl(pied, 2, (FIX[0], FIX[1]), 15, 280, 340), cyl(pied, 2, (FIX[0], FIX[1]), 12.4, 320, 420), cyl(p, 2, (-162, -60), 3.4, 345, 380))
def barre_taillee():
    """barre Ø 25, denture taillée au pas du pignon, inclinée de l'angle d'hélice, bouts taraudés"""
    st = [(-LB, 0, .9), (-LB + .9, 0, 0), (-LB + 220, 0, 0)]; K = 12; g = lambda k: YP + k * PASD
    st += [(g(-K) - 5.5, 0, 0), (g(-K) - 3.5, 10, 0)]
    for k in range(-K, K + 1): st += [(g(k) - 2.42, 10, 0), (g(k) - .72, 5.55, 0), (g(k) + .72, 5.55, 0), (g(k) + 2.42, 10, 0)]
    st += [(g(K) + 3.5, 10, 0), (g(K) + 5.5, 0, 0), (LB - .9, 0, 0), (LB, 0, .9)]; G = []; nf, na = 4, 26
    for y, h, ch in st:
        r = RB - ch; h = h or r; uh = np.sqrt(max(r * r - h * h, 0)); a0 = np.arctan2(uh, h); u = np.linspace(-1, 1, nf + 1) * uh; a = np.linspace(a0, 2 * np.pi - a0, na + 1)[1:-1]
        w = np.r_[np.full(nf + 1, h), r * np.cos(a)]; v = np.r_[u, r * np.sin(a)]; f = np.tan(BETA) if 0 < h < RB - 1 else 0
        G.append(CR + np.outer(-w, W) + np.outer(v, U) + np.outer(y - f * v, Y))
    b = loft(np.array(G)); bout = lambda s: pose(tour([(0, 0), (6.8, 0), (7.6, .35), (0, .35)], 28), CR + [0, s * (LB - .1), 0], Z, X * s)
    return reunir(b, bout(1), bout(-1))
def pignon_arbre():
    p = np.array([(5.15, -.40), (6.3, -.325), (7.45, -.205), (8.7, -.10), (9.35, -.055), (9.35, .055), (8.7, .10), (7.45, .205), (6.3, .325), (5.15, .40)]); t = np.array([(r, i * 2 * np.pi / NP + f) for i in range(NP) for r, f in p]); G = []
    for z in np.linspace(-19, 19, 13): f = t[:, 1] - np.tan(BETA) * z / RP; G.append(np.c_[t[:, 0] * np.cos(f), t[:, 0] * np.sin(f), np.full(len(t), z)])
    return reunir(loft(np.array(G)), tour([(0, -38), (5.4, -38), (6, -37.4), (6, -21), (7.4, -20), (7.4, -18.9), (0, -18.9)], 36), tour([(0, 18.9), (7.8, 18.9), (9, 20.5), (9, 62), (8.2, 63), (8.2, 65), (0, 65)], 44), dents(7.7, 8.45, 64.9, 88, 30), tour([(0, 87.9), (7.4, 87.9), (6.8, 89), (0, 89)], 30))
def cremaillere():
    M["carter"] = sdf("carter", carter, (-252, -262, 290), (-92, 262, 412), 2.1, .36, 60)
    M["barre"] = barre_taillee(); M["pignon"] = pignon(pignon_arbre())
    M["roulements"] = pignon(reunir(pose(roulement(6, 14, 10), (0, 0, -34)), pose(roulement(9, 17.5, 13), (0, 0, 24)), tour([(9.4, 38), (17.4, 38), (17.4, 41), (9.4, 41)], 44)))
    M["joint_pignon"] = pignon(tour([(9.1, 44), (17.5, 44), (17.5, 52.1), (25.4, 52.1), (25.4, 54), (24, 55.4), (15, 57.5), (13, 61), (9.1, 61.5), (9.1, 58), (11.5, 55), (11.5, 49), (9.1, 48)], 56))
    M["bouchon"] = pignon(reunir(tour([(0, -46.5), (17, -46.5), (18.5, -45.4), (18.5, -41.1), (13.9, -41.1), (13.9, -37), (0, -37)], 44), pose(hexa(19, 5), (0, 0, -51.5))))
    s = lambda m, d=0: pose(m, CC + W * d, Y, U)                                                   # z local = W
    def yoke(p):
        x, y, z = p.T; d = cyl(p, 2, (0, 0), 15.8, 2, 30, 1)
        return oter(0, d, np.hypot(y, z) - 12.6, cyl(p, 2, (0, 0), 10, 20, 40), np.maximum(15 - np.hypot(x, y), np.abs(z - 24.5) - 1.5))
    M["poussoir"] = s(sdf("poussoir", yoke, (-17, -17, 0), (17, 17, 32), 1.05, .03, 14))
    M["poussoir_joint"] = s(reunir(pose(tour([(15 + 1.02 * np.cos(a), 1.3 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 9)[:-1]], 40), (0, 0, 24.5)), pose(tour([(14.6 + 1.3 * np.cos(a), 1.3 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 9)[:-1]], 40), (0, 0, 35.4))))
    M["poussoir_ressort"] = s(ressort(7.2, 1.25, 3.5, 14.5, 20, 7), 20)
    six = [cercle(0, 0, 8.2, 6)]
    M["poussoir_vis"] = s(reunir(tour([(0, 34.6), (13.4, 34.6), (13.4, 36.4)] + filets(16, 37.2, 50.5, 1.5) + [(14.8, 51.5), (0, 51.5)], 40), plaque(cercle(0, 0, 14.4, 40), six, 6, .6, 51.4)))
    M["poussoir_ecrou"] = s(plaque(cercle(0, 0, 24, 6), [cercle(0, 0, 16.05, 40)], 7, .9, 46.1))
    f = np.array([FIX[0], FIX[1], 0])
    for c, k in (("g", 1), ("d", -1)):
        m = lambda q: q if k > 0 else miroir(q)
        M["sb_caoutchouc_" + c] = m((lambda q: (q[0] + f, q[1]))(tour([(9, 292.8), (17.5, 292.8), (19, 293.5), (18.6, 294.4), (14.9, 294.4), (14.9, 326.5), (13.8, 327.5), (11.5, 326), (9, 327.3)], 48)))
        M["sb_douille_" + c] = m((lambda q: (q[0] + f, q[1]))(tour([(6.4, 292), (8.6, 292), (9, 292.4), (9, 328.4), (8.6, 328.8), (6.4, 328.8)], 40)))
        M["sb_vis_" + c] = m((lambda q: (q[0] + f + [0, 0, 328.9], q[1]))(vis(12, 66, 18, 34)))

# ================================================================ biellettes et rotules
def embout(p):
    x, y, z = p.T; a = (B - p) @ TB; o = np.linalg.norm(p - B + a[:, None] * TB, axis=1)        # a : distance le long de la biellette
    h = n1(np.cross(TB, Z)); v = np.cross(h, TB); q = p - B; e1, e2 = q @ h, q @ v; six = np.maximum(np.maximum(np.abs(e1), np.abs(.5 * e1 + .866 * e2)), np.abs(.5 * e1 - .866 * e2)) - 10.4
    d = uni(9, cyl(p, 2, (B[0], B[1]), 17.4, 375.6, 395.5, 3), arrondi2(o - 10.6 - 1.2 * np.clip((44 - a) / 30, 0, 1), np.abs(a - 38) - 40, 1)); d = uni(2, d, arrondi2(six, np.abs(a - 76) - 13, 1.2))
    d = uni(3, d, cyl(p, 2, (B[0], B[1]), 13, 390, 397.4, 1.2))
    return oter(0, d, np.maximum(o - 7.1, 26 - a), cyl(p, 2, (B[0], B[1]), 10.6, 360, 386))
def soufflet(pl=6, m_=32):
    """soufflet à plis fins ; il suit la biellette, inclinée à partir de la rotule axiale"""
    n = 13; y0, y1 = 263, 414; k = n * pl; t = np.arange(k + 1) / k; y = y0 + (y1 - y0) * t; onde = .5 - .5 * np.cos(2 * np.pi * np.arange(k + 1) / pl); onde = onde ** .8
    ri = np.interp(y, [y0, 372, y1], [20.8, 19.6, 11]); re = ri + np.interp(y, [y0, y1], [6.2, 5]) * onde
    pts = [(238, 22), (258.5, 22), (260, 21.6)] + list(zip(y, re + .0)) + [(416, 10), (431, 9.8)]; dedans = [(431, 7.7), (416, 7.7)] + [(q, r - 1.7) for q, r in zip(y[::-1], re[::-1])][::2] + [(259.6, 20.4), (258.5, 20.65), (238, 20.65)]
    dx = lambda y: np.where(y > 352, y - 352, 0) + 6 * np.exp(-np.abs(y - 352) / 12); G = []; a = np.arange(m_) * 2 * np.pi / m_
    for y, r in pts + dedans + pts[:1]:
        o = CR + [0, y, 0] + np.array([TB[0], 0, TB[2]]) / TB[1] * (float(dx(np.array(y))) if y > 300 else 0); inc = np.clip((y - 335) / 34, 0, 1); d = n1(Y * (1 - inc) + TB * inc); u = n1(np.cross(d, X)); v = np.cross(d, u)
        G.append(o + r * (np.outer(np.cos(a), u) + np.outer(np.sin(a), v)))
    G = np.array(G); m = len(G) - 1; T = nappe(G); T = np.where(T >= m * m_, T - m * m_, T); return dehors((G[:-1].reshape(-1, 3), T))
def rotules(cote="g"):
    """côté droit, resté monté et loin de l'observateur : filets et facettes réduits"""
    g = {}; leger = cote == "d"; filets_ = (lambda r, a, b, p: [(r, a), (r, b)]) if leger else filets; q_ = .6 if leger else 1
    cor = tour([(0, 316), (6, 316)] + filets_(6.75, 317, 329.5, 1.5) + [(6.75, 330.1), (15.2, 330.1), (16.6, 331.5), (16.6, 358), (15.6, 362.5), (13.2, 366.5), (12.6, 366.5), (0, 353)], int(48 * q_))
    plat = plaque(contour(lambda p: np.maximum(disque(0, 0, 18.4)(p), np.abs(p[..., 1]) - 15.2), (-20, -20), (20, 20), .8, .05), [], 9, .8, 336)
    L = LT - 34
    tige = selon(tour([(0, 0), (6, 0), (6.6, 12), (6.8, 40), (7.4, 46), (7.4, L - 78), (7, L - 77)] + filets_(7, L - 76, L - 1.5, 1.5) + [(6.2, L), (0, L)], int(30 * q_)), A, TB)
    six = selon(pose(hexa(13.4, 16), (0, 0, 118)), A, TB); bille = tour([(12.4 * np.sin(q), 12.4 * -np.cos(q)) for q in np.linspace(0, np.pi, 12)], 30)
    g["axiale"] = reunir(le_long_y(cor), le_long_y(plat), tige, six, (bille[0] + A, bille[1]))
    g["soufflet"] = soufflet(4, 26) if leger else soufflet()
    g["colliers"] = reunir(pose(collier(22.05, 8), CR + [0, 242.5, 0], n1((.45, 0, 1)), n1((1, 0, -.45))), selon(collier(9.95, 6), A + TB * ((420.5 - 352) / TB[1]), TB))
    g["embout_corps"] = sdf("embout", embout, (-164, 546, 358), (-120, 660, 400), 1.4, .09, 22)
    r = lambda pr, n=40: (lambda q: (q[0] + [B[0], B[1], 0], q[1]))(tour(pr, int(n * q_)))
    g["embout_queue"] = r([(0, 305.5), (5.2, 305.5)] + filets_(5.95, 306.5, 332, 1.5) + [(5.95, 333), (7.3, 334.6), (8.95, 361), (8, 364), (7.6, 371), (8.8, 377)] + [(11.4 * np.cos(q), 386 + 11.4 * np.sin(q)) for q in np.linspace(-.65, 1.2, 8)] + [(0, 396.6)])
    g["embout_soufflet"] = r([(9, 362.3), (13.4, 362.3), (14.6, 363.4), (14.2, 365), (17.6, 367.6), (18.8, 371), (18.2, 374), (18.4, 376), (18.4, 379), (17.45, 379.4), (17.45, 375.4), (11, 375.4), (10, 368), (9, 366)], 48)
    bg = [(18.4 + .7 * np.cos(q), 377.6 + .7 * np.sin(q)) for q in np.linspace(0, 2 * np.pi, 6)[:-1]]; g["embout_jonc"] = reunir(r(bg, 40), r([(14.6 + .7 * np.cos(q), 364.4 + .7 * np.sin(q)) for q in np.linspace(0, 2 * np.pi, 6)[:-1]], 40))
    g["contre_ecrou"] = biel(hexa(22, 9, 0, 7.05), 89.2)
    e = ecrou(12, 18, 10); bn = tour([(5.9, 9.9), (8.2, 9.9), (8.2, 11.6), (7.4, 12.6), (5.9, 12.6)], 30)
    g["ecrou_rotule"] = selon(e, (B[0], B[1], 333.8), -Z); g["ecrou_rotule_bague"] = selon(bn, (B[0], B[1], 333.8), -Z)
    for n, m in g.items(): M[n + "_" + cote] = miroir(m) if leger else m

# ================================================================ arbre à cardans
def chape(p, pince=True):
    """chape forgée, croisillon en z = 0, moyeu vers -z, bras selon x"""
    x, y, z = p.T; ax = np.abs(x); q = np.stack([ax, y, z], 1); fond = -46 if pince else -34
    bras = arrondi2(fuseau(y, z, (0, 0), (0, -22), 11, 12.5), np.abs(ax - 16.4 + .10 * np.maximum(-z - 6, 0)) - 3.3, 1.5)
    d = uni(8, bras, arrondi2(np.hypot(x, y) - 14.2, np.abs(z - (fond - 19) / 2) - (-19 - fond) / 2, 2))
    if pince: d = uni(5, d, arrondi2(fuseau(y, z, (8, -34), (17.5, -34), 9, 8), ax - 12, 2)); d = oter(0, d, boite(p, (-1.5, 0, -60), (1.5, 40, -18)), cyl(p, 0, (17.5, -34), 4.4, -30, 30))
    return oter(0, oter(4, d, np.hypot(np.hypot(x, y) * .92, z) - 13.4), np.maximum(np.hypot(x, y) - (8.55 if pince else 7), z + 10), cyl(q, 0, (0, 0), 6.9, 5, 40))
def croisillon():
    bras = lambda u, v: [pose(reunir(tour([(0, -13), (5, -13), (5, 13), (0, 13)], 24), *[pose(tour([(0, 11.8), (6.2, 11.8), (6.85, 12.4), (6.85, 19), (6.3, 19.6), (4.4, 19.6), (4, 19.1), (0, 19.1)], 30), (0, 0, 0), X, Y * s) for s in (1, -1)]), (0, 0, 0), u, v)]
    return reunir(*bras(Y, Z), *bras(Z, X), pose(tour([(0, -6.5), (7, -6.5), (8, -5), (8, 5), (7, 6.5), (0, 6.5)], 24)))
def cardans():
    ch = sdf("chape", chape, (-22, -16, -48), (22, 28, 14), 1.35, .15, 18); cs = sdf("chape_tube", lambda p: chape(p, False), (-22, -16, -36), (22, 16, 14), 1.35, .10, 18)
    v = pose(reunir(vis(8, 25, 13, 12)), (12, 17.5, -34), Y, Z)
    a1 = n1(np.cross(U, S)); a2 = n1(np.cross(S, VC)); T1, T2 = .60 * LS, .40 * LS
    def joint(J, axe, ax):      # axe : du moyeu à pince vers le croisillon ; ax : bras de la chape à pince
        t = S if J is J1 else -S; b2 = n1(np.cross(t, ax)); return pose(ch, J, ax, np.cross(axe, ax)), pose(v, J, ax, np.cross(axe, ax)), pose(cs, J, b2, np.cross(-t, b2)), pose(croisillon(), J, ax, np.cross(t, ax))
    b, h = joint(J1, U, a1), joint(J2, -VC, a2)
    M["cardan_bas"] = reunir(b[0], b[2], selon(reunir(tour([(0, 20), (13.6, 20), (13.6, 34), (9.6, 37), (9.6, 60), (0, 60)], 36), dents(7.9, 9, 59.9, T1, 24), tour([(0, T1 - .1), (7.8, T1 - .1), (7, T1 + 1), (0, T1 + 1)], 24)), J1, S))
    z = lambda d: LS - d
    M["cardan_haut"] = reunir(h[0], h[2], selon(tour([(9.15, T2), (12, T2), (12.4, T2 + .6), (12.4, T2 + 18), (11.6, T2 + 20), (11.6, T2 + 34), (12.4, T2 + 36), (12.4, z(38)), (13.8, z(34)), (13.8, z(20)), (9.15, z(20))], 40), J1, S))
    M["cardan_croisillons_bas"], M["cardan_croisillons_haut"] = b[3], h[3]; M["cardan_vis_bas"], M["cardan_vis_haut"] = b[1], h[1]
    zt = .635 * LS; pr = [(12.45, 4), (13.6, 2.5), (14.6, 4)]
    for i in range(5): pr += [(18 + i * 2.6, 6 + i * 1.3), (19.4 + i * 2.6, 10.5 + i * 1.3), (20.2 + i * 2.6, 6.5 + i * 1.3)]
    pr += [(34, 11), (47, 14), (48.5, 15), (48.5, 18), (46, 18.8), (34, 17)] + [(20.4 + i * 2.6 - .9, 13 + i * .8) for i in (4, 2, 0)] + [(15, 11), (15, 20), (12.45, 20)]
    M["cardan_tablier"] = selon(tour(pr, 56), J1 + S * zt, S)

# ================================================================ colonne, réducteur, capteur (repère de colonne)
VX, VZ = -56, 77                               # axe de la vis sans fin et du moteur
def carter_red(p):
    x, y, z = p.T; r = np.hypot(x, y)
    d = uni(6, cyl(p, 2, (0, 0), 53, 62, 107.8, 4), cyl(p, 2, (0, 0), 24, 47.5, 66, 2)); d = uni(9, d, cyl(p, 1, (VX, VZ), 17.5, -46, 42, 3)); d = uni(4, d, cyl(p, 1, (VX, VZ), 14, 40, 47, 1.5))
    for a in np.radians([30, 150, 270]): d = uni(6, d, cyl(p, 2, (58 * np.cos(a), 58 * np.sin(a)), 8.5, 84, 107.8, 1.5))
    for a in np.radians([0, 45, 90, 135, 225, 270, 315]): d = uni(4, d, barre(p, (22 * np.cos(a), 22 * np.sin(a), 58), (50 * np.cos(a), 50 * np.sin(a), 63), 2.6, 2))
    d = uni(6, d, arrondi2(uni(14, *[fuseau(x, z, (VX, VZ), (VX + 41 * np.cos(a), VZ + 41 * np.sin(a)), 24, 8.5) for a in np.radians([38, 142, 218, 322])]), np.abs(y + 47) - 4, 1.2))
    d = np.maximum(d, z - 107.8)                                                                  # plan de joint de la platine
    trous = [cyl(p, 1, (VX + 41 * np.cos(a), VZ + 41 * np.sin(a)), 3.2, -60, -40) for a in np.radians([38, 142, 218, 322])] + [cyl(p, 2, (58 * np.cos(a), 58 * np.sin(a)), 3.2, 90, 120) for a in np.radians([30, 150, 270])]
    return oter(0, d, cyl(p, 2, (0, 0), 48.6, 67, 130), cyl(p, 2, (0, 0), 17.05, 40, 90), cyl(p, 2, (0, 0), 12, 30, 60), cyl(p, 1, (VX, VZ), 13.5, -70, 38), boite(p, (-13.6, 40, 86), (13.6, 70, 130)), *trous)
def antivol(p):
    x, y, z = p.T; r = np.hypot(x, y); q = np.stack([x, -y, z], 1); a, b = (-14, 26, 352), (-44, 74, 366)
    d = uni(9, cyl(p, 2, (0, 0), 28, 334, 372, 2), barre(q, a, b, 15, 15)); d = uni(6, d, boite(p, (22, -20, 340), (34, 20, 366), 3)); d = np.maximum(d, -(((np.array(b) - q) @ n1(np.subtract(b, a))) + 2))
    return oter(0, d, r - 21.05, cyl(p, 0, (12, 353), 3.3, 20, 40), cyl(p, 0, (-12, 353), 3.3, 20, 40))
def vis_sans_fin():
    pas = 2 * np.pi * 46 / 52; ph = 14; z = np.arange(-20, 20.01, pas / 6); G = []
    for q in z: a = np.arange(ph) * 2 * np.pi / ph; f = (q / pas - a / (2 * np.pi)) % 1; e = np.minimum(np.abs(f - .5), .5); r = np.interp(e, [0, .13, .36, .5], [11.2, 11.2, 7.6, 7.6]); G.append(np.c_[r * np.cos(a), r * np.sin(a), np.full(ph, q)])
    return loft(np.array(G))
def colonne_():
    lob = [(58 * np.cos(a), 58 * np.sin(a)) for a in np.radians([30, 150, 270])]; T3 = [cercle(a, b, 3.3, 20) for a, b in lob]
    M["red_carter"] = colonne(sdf("carter_red", carter_red, (-112, -70, 38), (72, 70, 115), 1.8, .22, 40))
    M["red_roue"] = colonne(pose(dents(43.6, 47.2, -6.5, 6.5, 52, np.tan(np.radians(5)), (.34, .15)), (0, 0, VZ), n1((-1, 0, 0)), (0, -1, 0)))
    M["red_arbre"] = colonne(reunir(dents(7.8, 8.45, 19, 46.6, 30), tour([(0, 46.5), (9, 46.5), (9, 61), (17, 62), (17, 68), (38, 69.5), (38, 84.5), (18, 85.5), (18, 88), (0, 88)], 56), pose(roulement(9, 17, 13), (0, 0, 48.5)), tour([(38, 70.4), (39.5, 70.4), (39.5, 83.6), (38, 83.6)], 56)))
    wx = lambda m: pose(m, (VX, 0, VZ), X, -Z)                                                      # z local = +y
    M["red_vis"] = colonne(wx(reunir(vis_sans_fin(), tour([(0, -41), (5, -41), (5, -24), (7, -21), (7, -19.9), (0, -19.9)], 28), tour([(0, 19.9), (7, 19.9), (7, 21), (5, 23), (5, 38), (0, 38)], 28), pose(roulement(5, 13.4, 9), (0, 0, 27)), pose(roulement(5, 13.4, 8), (0, 0, -33)))))
    M["red_accouplement"] = colonne(wx(pose(dents(8.5, 11.5, -10, 0, 6, 0, (.35, .2)), (0, 0, -41))))
    o4 = [(41 * np.cos(a), 41 * np.sin(a)) for a in np.radians([38, 142, 218, 322])]; mot = lambda m: pose(m, (VX, -51.2, VZ), X, Z)      # z local = -y
    fl = contour(uni2(14, *[capsule((0, 0), o, 25, 8.5) for o in o4]), (-54, -54), (54, 54), 1, .05)
    M["moteur"] = colonne(mot(reunir(plaque(fl, [cercle(*o, 3.3, 18) for o in o4], 4, .8), tour([(0, 3.9), (37.5, 3.9), (37.5, 6), (36, 8), (36, 20), (36.6, 20.6), (36.6, 24), (36, 24.6), (36, 84), (34.6, 89), (31, 92), (19, 92.6), (18, 96), (15.5, 98), (0, 98)], 72))))
    M["moteur_vis"] = colonne(mot(reunir(*[pose(vis(6, 16, 10, 5), (*o, 4.1)) for o in o4])))
    pl = lambda f, lo, hi, tr=(), ep=3, z0=0, b=.5: plaque(contour(f, lo, hi, .9, .05), tr, ep, b, z0)
    M["moteur_prise"] = colonne(mot(reunir(*[pose(m, (0, 33, 58), X, -Z) for m in (tole(30, 34, 10, 5, .8), tole(24, 24, 22, 4, .8, 9.9), tole(27, 3, 8, 1, .5, 14, 0, 6))])))
    # capteur : boîtier annulaire, prise à six voies vers le calculateur
    M["capteur"] = colonne(reunir(tour([(19, 89), (45.5, 89), (47, 90.4), (47, 100), (45, 102), (41, 102.4), (40, 104), (22, 104), (20.5, 102.6), (19, 102.6)], 80), *[pose(tole(2.4, 15, 1.6, 1, .4), (31 * np.cos(a), 31 * np.sin(a), 103.8), (np.cos(a), np.sin(a), 0) @ np.array([[0, -1, 0], [1, 0, 0], [0, 0, 1.]]) * -1, (np.cos(a), np.sin(a), 0)) for a in np.arange(12) * np.pi / 6],
                                       pose(tole(24, 15, 24, 2.5, .8), (0, 42, 96), X, -Z), pose(tole(28, 2.5, 7, 1, .5), (0, 58, 104), X, -Z)))
    M["capteur_bague"] = colonne(tour([(11, 88.1), (18.4, 88.1), (18.4, 105.5), (17.6, 106.2), (11, 106.2)], 56)); M["capteur_contacts"] = colonne(reunir(*[pose(tole(1, 1, 7, .2, .2), (-7.5 + 3 * i, 65.9, 96), Z, X) for i in range(6)]))
    # calculateur : semelle à ailettes, couvercle, trois prises, patte vissée sur la platine
    cal = lambda m, x=0, y=0, z=0: pose(m, (-14 + x, 78 + y, 74 + z), Z, X)                                      # x local = z, y local = x, épaisseur vers +y
    dent = [(-41, 0)] + sum([[(-41 + 6 * i, 0), (-41 + 6 * i, 9), (-41 + 6 * i + 2, 9), (-41 + 6 * i + 2, 0)] for i in range(14)], [])[1:] + [(41, 0), (41, -5), (-41, -5)]
    M["calculateur_semelle"] = colonne(pose(plaque(np.array(dent)[::-1], [], 104, .3), (-66, 108, 100), Z, Y) if 0 else pose(plaque(np.array(dent), [], 104, .3), (38, 106, 100), Z, Y))
    bx = lambda l, h, ep, x, y, z, r=3: pose(tole(l, h, ep, r, .9), (x, y, z), Z, X)
    M["calculateur_couvercle"] = colonne(reunir(bx(84, 106, 24, -14, 77.2, 100, 5), bx(76, 98, 3, -14, 74.4, 100, 4), bx(30, 38, 20, -84, 80, 81, 3), bx(30, 38, 20, -84, 80, 119, 3)))
    M["calculateur_prises"] = colonne(reunir(*[pose(tole(24, 14, 14, 3, .7), (-66, 90, z), Z, -Y) for z in (81, 119)], *[pose(tole(19, 9, 25, 2, .6), (-66, 90, z), Z, -Y) for z in (81, 119)]))
    del M["calculateur_couvercle"]; M["calculateur_couvercle"] = colonne(reunir(bx(84, 106, 24, -14, 77.2, 100, 5), bx(76, 98, 3, -14, 74.4, 100, 4)))
    t = pl(uni2(6, capsule(lob[0], (0, 72), 9, 9), cadre(-10, 66, 80, 12, 3)), (-60, 10), (70, 86), [T3[0]], 2.5, 111.2); t2 = pose(tole(38, 78, 2.4, 4, .5), (-10, 71.9, 94), Z, X)
    M["calculateur_patte"] = colonne(reunir(t, t2))
    # platine et tubes
    f = uni2(22, disque(0, 0, 44), *[disque(*o, 11) for o in lob]); trous = T3 + [cercle(0, 0, 22, 48), cercle(-36, 12, 5, 20), cercle(36, -12, 5, 20), cercle(-30, -24, 4, 18)]
    M["col_platine"] = colonne(reunir(pl(f, (-72, -72), (72, 72), trous, 3, 108), *[pose(vis(6, 14, 10, 5), (*o, 113.8 if i == 0 else 111.1)) for i, o in enumerate(lob)]))
    tub = [(21.9, 111), (30, 111), (26, 114), (24, 118), (24, 300), (21.9, 300)]
    cote = pl(uni2(8, cadre(2, 236, 76, 78, 6), capsule((-28, 236), (-28, 200), 9, 7)), (-44, 180), (44, 282), [cercle(24, 212, 5.5, 20), cercle(24, 228, 5.5, 20), cercle(24, 244, 5.5, 20), cercle(24, 260, 5.5, 20), cercle(8, 268, 4, 18), cercle(-14, 268, 4, 18), contour(capsule((-29, 224), (-29, 250), 5), (-40, 210), (-20, 262), .8, .05)], 2.6)
    flanc = lambda y: pose(cote, (0, y, 0), X, Z)      # épaisseur vers -y
    ail = lambda s: pl(uni2(10, cadre(s * 47, 236, 46, 56, 9), cadre(s * 30, 236, 14, 76, 3)), (-75 if s < 0 else 18, 190), (-18 if s < 0 else 75, 280), [contour(capsule((s * 52, 228), (s * 52, 246), 5.6), (s * 52 - 9, 215), (s * 52 + 9, 260), .8, .05)], 2.8)
    sup = reunir(flanc(27), flanc(-24.4), *[pose(ail(s), (40.6, 0, 0), Y, Z) for s in (1, -1)], pose(pl(cadre(0, 236, 56, 40, 6), (-32, 212), (32, 260), [cercle(0, 236, 9, 28)], 2.4), (40.8, 0, 0), Y, Z))
    M["col_tube"] = colonne(reunir(tour(tub, 72), sup)); M["col_tube_haut"] = colonne(tour([(19.6, 250), (21, 250), (21, 398), (23.6, 401), (23.6, 421), (22, 422), (19.6, 422)], 64))
    ty = lambda m, y: pose(m, (-29, y, 236), Z, X)                                                  # z local = +y
    M["col_axe"] = colonne(reunir(ty(tour([(0, -36), (4, -36), (4, 47), (0, 47)], 24), 0), ty(hexa(13, 6), -36), ty(bague(4, 10, 2.4), 27.2), ty(bague(4, 12, 5, 1), 30), ty(hexa(13, 7, 0, 4), 42)))
    lev = np.array([(0, 0), (-10, 26), (-20, 60), (-22, 92)]); lf = uni2(6, capsule((0, 0), (-9, 26), 11, 7.5), capsule((-9, 26), (-21, 66), 7.5, 6.5))
    M["col_levier"] = colonne(pose(pl(lf, (-34, -14), (14, 80), [cercle(0, 0, 4.1, 20)], 4, 0, .8), (-29, 39.6, 236), X, Z)); M["col_levier"] = (M["col_levier"][0], M["col_levier"][1])
    M["col_poignee"] = colonne(sdf("poignee", lambda p: arrondi2(uni(6, fuseau(p[:, 0], p[:, 2], (-45, 278), (-51, 318), 9, 10.5), fuseau(p[:, 0], p[:, 2], (-51, 318), (-62, 344), 10.5, 8)), np.abs(p[:, 1] - 37.6) - 5.5 - .06 * (p[:, 2] - 278).clip(0, 60), 3.5), (-76, 24, 264), (-32, 52, 356), 1.7, .05, 20))
    M["antivol"] = colonne(sdf("antivol", antivol, (-66, -100, 330), (38, 32, 392), 1.9, .14, 30)); a, b = np.array((-14, -26, 352.)), np.array((-44, -74, 366.)); d = n1(b - a)
    M["antivol_barillet"] = colonne(reunir(selon(reunir(tour([(0, -4), (11.6, -4), (11.6, 1.5), (10.6, 2.6), (0, 2.6)], 40), pose(tole(2.2, 11, .8, .9, .2), (0, 0, 2.5))), b - d * 2, d), *[pose(vis(6, 14, 10, 5), (34.1, s * 12, 353), Y, Z) for s in (1, -1)]))
    M["arbre"] = colonne(reunir(tour([(0, 88.2), (6, 88.2), (6, 106.4), (9.4, 107), (9.4, 150), (10, 151), (10, 404), (9.6, 405), (9.6, 437), (0, 437)], 40), dents(8.1, 9, 436.9, 452, 36), tour([(6.1, 451.9), (7, 451.9), (6.6, 453), (6.1, 453)], 28)))
    M["arbre_roulements"] = colonne(reunir(pose(roulement(9.45, 21.8, 11), (0, 0, 132)), pose(roulement(9.65, 19.5, 11), (0, 0, 407)), tour([(9.7, 418.2), (15, 418.2), (15, 419.4), (9.7, 419.4)], 36)))

# ================================================================ volant (repère de colonne)
ZV, RJ = 508, 178                              # plan de la jante, rayon de la jante
def jante():
    a = np.arange(168) * 2 * np.pi / 168; bosse = lambda c, l: np.exp(-(((a - c + np.pi) % (2 * np.pi) - np.pi) / l) ** 2)
    e = 1 + .13 * (bosse(np.radians(62), .16) + bosse(np.radians(298), .16)); R = RJ - 6 * bosse(np.pi, .34) ** 1; s = np.arange(24) * 2 * np.pi / 24; G = []
    for t, k, r in zip(a, e, R):
        u = np.array([np.cos(t), np.sin(t), 0]); q = 1 - .045 * np.exp(-((np.abs((np.degrees(t) + 45) % 90 - 45) - 0) / .9) ** 2) * (abs(np.sin(2 * t)) < .1) ; ra, rb = 13.6 * k * q, 15.6 * (1 + (k - 1) * .5) * q
        c = np.cos(s); G.append(u * (r + ra * c - 2.2 * (k - 1) / .13 * np.maximum(-c, 0))[:, None] * 1 + np.outer(rb * np.sin(s), Z))
    G = np.array(G); m = len(G); H = np.concatenate([G, G[:1]]); T = nappe(H); T = np.where(T >= m * 24, T - m * 24, T); P = G.reshape(-1, 3) + [0, 0, ZV]; fil = []
    for i in range(0, 168):
        if i % 42 in (0, 41): continue
        u = np.array([np.cos(a[i] + .018), np.sin(a[i] + .018), 0]); v = np.array([-u[1], u[0], 0]); r = R[i] - 13.6 * e[i] - 2.2 * (e[i] - 1) / .13 - .05; o = u * r + [0, 0, ZV]
        fil.append(tube([o + v * -1.6 + Z * 1.7, o - u * .5, o + v * 1.6 - Z * 1.7], .6, 3))
    return dehors((P, T)), reunir(*fil)
def coussin2(x, y): return np.linalg.norm(np.stack([np.maximum(np.abs(x + 4) - 32, 0), np.maximum(np.abs(y) - 44 + .16 * (np.maximum(-x, 0)), 0)], 1), axis=1) - 30
def coussin(p):
    x, y, z = p.T; r = np.hypot(x + 4, y); return oter(1.5, arrondi2(coussin2(x, y), np.maximum(z - (527 - r * r / 900), 486 - z), 7), arrondi2(np.abs(np.hypot((x + 4) * 1.18, y) - 40) - .7, 519 - z, .3))
def branches(p):
    x, y, z = p.T; ay = np.abs(y); h = ZV - 9 * np.clip((150 - np.hypot(x, y)) / 80, 0, 1)
    c2 = coussin2(x, y) - 7
    br = np.minimum(fuseau(x, ay, (6, 60), (3, RJ - 6), 27, 17), np.minimum(fuseau(x, y, (-52, 17), (-RJ + 16, 23), 13, 9.5), fuseau(x, y, (-52, -17), (-RJ + 16, -23), 13, 9.5)))
    d = uni(14, arrondi2(c2, np.maximum(z - 506, 462 - z + 16 * np.clip((np.hypot(x, y) - 40) / 45, 0, 1)), 8), arrondi2(br, np.abs(z - h) - 8.2, 4.5))
    fen = arrondi2(fuseau(x, y, (-86, 0), (-RJ + 30, 0), 5, 9.5), np.abs(z - 500) - 60, .5)
    touche = arrondi2(np.linalg.norm(np.stack([np.maximum(np.abs(x - 5) - 12, 0), np.maximum(np.abs(ay - 110) - 14, 0)], 1), axis=1) - 5, h + 6.5 - z, .5)
    d = np.maximum(oter(2, d, fen), np.hypot(x, y) - RJ + 9); return oter(0, d, np.maximum(coussin2(x, y) - 1.1, 484 - z), cyl(p, 2, (0, 0), 14, 400, 520), touche, np.maximum(np.hypot(np.hypot(x, y) - RJ, z - ZV) - 12.8, -999))
def volant():
    j, fil = jante(); M["volant_jante"] = colonne(j); M["volant_couture"] = colonne(fil)
    M["volant_branches"] = colonne(sdf("branches", branches, (-174, -178, 458), (70, 178, 522), 2.2, .22, 40)); M["volant_coussin"] = colonne(sdf("coussin", coussin, (-70, -78, 484), (62, 78, 530), 2.0, .09, 30))
    ins = []; tou = []
    for s in (1, -1):
        zf = lambda y: ZV - 9 * np.clip((150 - abs(y)) / 80, 0, 1) + 8.2
        q = plaque(contour(uni2(4, capsule((-60, s * 17.5), (-RJ + 22, s * 22.8), 9, 6.5)), (-RJ, -40), (-40, 40), 1, .05), [], 1.4, .5); rq = np.hypot(q[0][:, 0], q[0][:, 1]); ins.append((q[0] + np.outer(ZV - 9 * np.clip((150 - rq) / 80, 0, 1) + 7.7, Z), q[1]))
        for i, (a, b) in enumerate([(13, 101), (13, 119), (-3.4, 101), (-3.4, 119)]): tou.append(pose(tole(15, 16.4, 5.2, 3.4, .8), (a, s * b, zf(b) - 5.6), X, n1((0, 1, 9 / 80 * s * 1.0))))
    M["volant_inserts"] = colonne(reunir(*ins)); M["volant_touches"] = colonne(reunir(*tou))
    M["volant_moyeu"] = colonne(reunir(tour([(9.05, 438), (15, 438), (17, 441), (17, 460), (24, 462), (24, 466), (9.05, 466)], 48), pose(plaque(cercle(0, 0, 46, 60), [cercle(0, 0, 9.1, 40)] + [cercle(33 * np.cos(q), 33 * np.sin(q), 6, 24) for q in np.radians([45, 135, 225, 315])], 3.5, .7), (0, 0, 465.8))))
    M["volant_vis"] = colonne(pose(vis(12, 17.2, 17, 11), (0, 0, 469.5)))

# ================================================================ variante : assistance hydraulique (groupe présenté à part, à sa place à l'éclaté)
H0 = np.array([190., -300, 640])               # centre de la pompe ; axe de poulie vers -X
def pompe(p):
    x, y, z = p.T; r = np.hypot(y, z); d = uni(6, cyl(p, 0, (0, 0), 37, -24, 26, 4), cyl(p, 0, (0, 0), 30, 24, 44, 5)); d = uni(6, d, cyl(p, 0, (0, 0), 19, -38, -20, 2))
    for a in np.radians([90, 210, 330]): d = uni(8, d, arrondi2(fuseau(y, z, (30 * np.cos(a), 30 * np.sin(a)), (50 * np.cos(a), 50 * np.sin(a)), 14, 9.5), np.abs(x + 14) - 8, 1.5))
    d = uni(7, d, cyl(p, 2, (8, 0), 11, 24, 48, 1.5), barre(p, (12, -22, 24), (12, 30, 28), 9, 9)); d = uni(6, d, cyl(np.stack([x, y, z], 1), 1, (30, 0), 10, -46, -10, 1.5))
    for a in np.radians([30, 60, 120, 150, 240, 270, 300]): d = uni(4, d, barre(p, (-10, 37 * np.cos(a), 37 * np.sin(a)), (30, 30 * np.cos(a), 30 * np.sin(a)), 2.4, 2))
    return oter(0, d, *[cyl(p, 0, (50 * np.cos(a), 50 * np.sin(a)), 4.3, -40, 20) for a in np.radians([90, 210, 330])], cyl(p, 2, (8, 0), 6.5, 34, 60), cyl(p, 0, (0, 0), 8.5, -50, -20))
def distributeur(p):
    x, y, z = p.T; d = uni(5, cyl(p, 2, (0, 0), 24, -34, 30, 3), cyl(p, 2, (0, 0), 28, 22, 32, 2)); d = uni(6, d, cyl(p, 1, (0, 10), 11, 12, 38, 1.5), cyl(p, 1, (0, -18), 11, 12, 38, 1.5))
    for a in np.radians([20, 160]): d = uni(6, d, arrondi2(fuseau(x, y, (18 * np.cos(a), 18 * np.sin(a) - 10), (36 * np.cos(a), 36 * np.sin(a) - 10), 12, 8.5), np.abs(z + 28) - 6, 1.2))
    for zz in (-20, -4, 12): d = uni(3, d, arrondi2(np.hypot(x, y) - 26, np.abs(z - zz) - 1.6, .8))
    return oter(0, d, cyl(p, 1, (0, 10), 7, 30, 50), cyl(p, 1, (0, -18), 7, 30, 50), cyl(p, 2, (0, 0), 14, 20, 50), *[cyl(p, 2, (36 * np.cos(a), 36 * np.sin(a) - 10), 4.4, -50, 0) for a in np.radians([20, 160])])
def hydraulique():
    o = H0; OD = o + [30, -240, -70]; OR = o + [30, 95, 108]
    M["pompe"] = (lambda q: (q[0] + o, q[1]))(sdf("pompe", pompe, (-42, -58, -44), (50, 58, 64), 1.8, .36, 30))
    px = lambda m, d=0: pose(m, o + [d, 0, 0], Y, Z)                                                 # z local = +x
    g = [(60, -58)] + sum([[(60.5, -56.5 + 3.56 * i), (57.6, -55 + 3.56 * i)] for i in range(6)], []) + [(60.5, -56.5 + 21.4), (61.5, -34.5), (59, -34), (55, -36), (55, -57.4)]
    fen = [contour(lambda p, a=a: np.maximum(np.abs(np.hypot(p[..., 0], p[..., 1]) - 38) - 9 + 2, np.abs((np.arctan2(p[..., 1], p[..., 0]) - a + np.pi) % (2 * np.pi) - np.pi) * 38 - 13 + 2) - 2, (-52, -52), (52, 52), 1, .06) for a in np.radians([0, 72, 144, 216, 288]) - np.pi + .2]
    M["pompe_poulie"] = px(reunir(tour(g, 84), plaque(cercle(0, 0, 55.5, 84), fen + [cercle(0, 0, 8, 30)], 3, .5, -46), tour([(0, -52), (8, -52), (8, -20), (0, -20)], 30), pose(hexa(22, 9), (0, 0, -55.5)), tour([(8, -48), (17, -48), (17, -43), (8, -43)], 40)))
    # réservoir : corps, bouchon à jauge, embouts
    rs = lambda m: (m[0] + OR, m[1])
    M["reservoir"] = rs(reunir(tour([(0, 0), (30, 0), (37, 4), (39, 10), (39, 40), (40.6, 41), (40.6, 45), (39, 46), (39, 74), (34, 82), (25, 86), (25, 94), (0, 94)], 72), *[pose(tole(20, 1.4, 1.2, .5, .3), (38.6 * np.cos(q), 38.6 * np.sin(q), z), (-np.sin(q), np.cos(q), 0), Z) for z in (26, 60) for q in np.radians([180, 205])],
                              tour([(5, -22), (9, -22), (10, -20), (9, -17), (9, 1), (5, 1)], 32), selon(tour([(4, 30), (7.4, 30), (8, 57), (7.2, 59), (4, 59)], 30), (0, 0, 16), -Y), pose(tole(16, 40, 5, 4, .8), (38, 0, 34), Y, Z)))
    M["reservoir_bouchon"] = rs(reunir(pose(dents(29.6, 31, 88, 102, 40), (0, 0, 0)), tour([(0, 101.9), (29, 101.9), (28, 104), (0, 105)], 56), pose(tole(44, 7, 5, 3, .9), (0, 0, 104))))
    M["distributeur"] = (lambda q: (q[0] + OD, q[1]))(sdf("distributeur", distributeur, (-46, -30, -36), (46, 40, 34), 1.7, .28, 26)); M["distributeur_arbre"] = (lambda q: (q[0] + OD, q[1]))(reunir(tour([(0, -52), (6, -52), (6, -30), (0, -30)], 24), dents(6, 9.3, -72, -50, 7, .3, m=7), tour([(8, 26), (13.8, 26), (13.8, 33), (8, 33)], 36), tour([(0, 20), (8, 20), (8, 44), (0, 44)], 32), dents(7.3, 8.1, 43.9, 66, 28)))
    # flexibles : tube, sertissage, gaine, sertissage, tube, raccord
    def serti(P, R, r, t0, t1, coul):
        C_ = chemin(P, R, 9); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C_, axis=0), axis=1))]; L = s[-1]; at = lambda q: np.array([np.interp(q, s, C_[:, k]) for k in range(3)])
        part = lambda a, b: np.array([at(a)] + [C_[i] for i in range(len(C_)) if a + .5 < s[i] < b - .5] + [at(b)])
        man = lambda a, d: selon(tour([(r - 1, 0), (r + 1.4, 0), (r + 2, .8), (r + 2, 6), (r + 1.3, 7), (r + 1.3, 11), (r + 2, 12), (r + 2, 17), (r + 1.3, 18), (r + 1.3, 21), (r + 1.8, 22), (r + 1.8, 24), (r - 1, 24)], 30), at(a), d)
        d0 = at(t0 + 1) - at(t0); d1 = at(L - t1 - 1) - at(L - t1)
        return tube(part(t0 + 1, L - t1 - 1), r, 18), reunir(tube(part(0, t0 + 6), 4.6, 14), tube(part(L - t1 - 6, L), 4.6, 14), man(t0, d0), man(L - t1, d1))
    p0 = o + [8, 0, 47.4]; d0 = OD + [0, 38, 10]; rac = lambda q, d: selon(reunir(tour([(4.7, -8), (6.4, -8), (6.4, 1), (4.7, 1)], 24), hexa(17, 13, 1, 4.65), tour([(4.7, 13.9), (7, 13.9), (6, 17), (4.7, 17)], 26)), q, d)
    ca, me = serti([p0 + [0, 0, -8], p0 + [0, 0, 82], o + [30, -100, 116], o + [30, -100, -60], d0 + [0, -8, 0]], [30, 34, 30], 7.6, 40, 40, 0); M["hp_gaine"] = ca; M["hp_tubes"] = reunir(me, rac(p0, Z), rac(d0, Y))
    r0 = OD + [0, 38, -18]; r1 = OR + [0, -59, 16]
    C2 = chemin([r0 + [0, 22, 0], r0 + [0, 62, 0], r0 + [70, 120, 20], r1 + [66, -90, -10], r1 + [0, -40, 0], r1 + [0, 16, 0]], [26, 46, 46, 28], 9)
    M["retour"] = tube(C2, 9.6, 18); M["retour_raccord"] = reunir(tube([r0 + [0, -8, 0], r0 + [0, 40, 0]], 4.6, 14), rac(r0, Y))
def finir_hydraulique():
    o = H0; OR = o + [30, 95, 108]; a0 = OR + [0, 0, -2]; a1 = o + [56, 0, 0]
    C3 = chemin([a0, a0 + [0, 0, -62], a1 + [44, 40, 0], a1 + [30, 0, 0], a1 + [-6, 0, 0]], [30, 24, 10], 9); M["aspiration"] = tube(C3, 11.6, 20)
    M["pompe_embout"] = pose(tour([(5, 38), (9, 38), (9, 62), (9.6, 63), (8.8, 66), (5, 66)], 30), o, Y, Z)
    r1 = OR + [0, -59, 16]; M["hyd_colliers"] = reunir(pose(collier(11.7, 9), a0 + [0, 0, -14]), selon(collier(11.7, 9), a1 + [-2, 0, 0], X), selon(collier(9.7, 8), r1 + [0, 6, 0], Y), selon(collier(9.7, 8), OR * 0 + H0 + [30, -240, -70] + [0, 38, -18] + [0, 25, 0], Y))


def orienter():
    """le groupe du réducteur est dessiné moteur à droite, le groupe hydraulique distributeur à droite : tous deux sont montés en miroir"""
    for n in M:
        if n.startswith(("red_", "moteur", "capteur", "calculateur", "col_platine")): P, T = M[n]; M[n] = (P * [1, -1, 1] + [0, 2 * J2[1], 0], T[:, ::-1])
        if n in ("pompe", "pompe_poulie", "pompe_embout", "reservoir", "reservoir_bouchon", "distributeur", "distributeur_arbre", "retour", "retour_raccord", "aspiration") or n.startswith(("hp_", "hyd_")): P, T = M[n]; M[n] = (P * [1, -1, 1] + [0, 2 * H0[1], 0], T[:, ::-1])


def main():
    cremaillere(); rotules(); rotules("d"); cardans(); colonne_(); volant(); hydraulique(); finir_hydraulique(); orienter()
    open(os.path.join(ICI, "scad", "direction_formes.scad"), "w").write("// Écrit par outils/direction_formes.py : ne pas modifier à la main.\n" + "".join(scad_module("dir_" + n, m, f"{len(m[1])} triangles") for n, m in M.items()))
    for n, m in M.items():
        if n.endswith("_d") and n[:-2] + "_g" in M: continue
        v = m[0][m[1]]; vol = np.einsum("ij,ij->", v[:, 0], np.cross(v[:, 1], v[:, 2])) / 6e3; print(f"{n:24s}{len(m[1]):7d} {vol:8.1f} cm3  " + " ".join(f"{a:.0f}..{b:.0f}" for a, b in zip(m[0].min(0), m[0].max(0))))
    print(sum(len(m[1]) for m in M.values()), "triangles,", len(M), "morceaux"); pickle.dump(M, open(CACHE + ".m", "wb"))
if __name__ == "__main__":
    REFAIRE = sys.argv[1:]; C = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    main()
