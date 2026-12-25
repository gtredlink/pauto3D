#!/usr/bin/env python3
"""Pièces de la vue « suspension_arriere_bras_tires » : train arrière à tube, bras tirés, barres de torsion.

    python3 outils/suspension_bt_formes.py            # écrit scad/suspension_arriere_bras_tires_formes.scad
    python3 outils/suspension_bt_formes.py bras kit   # refait seulement ces groupes (les autres viennent du cache)

Repère : X vers l'avant, Y vers la gauche, Z vers le haut ; origine sur l'axe de roue arrière, au milieu de la voiture.
Côté gauche monté ; le côté droit est la symétrie en Y, sauf les bras et les longerons : la barre du bras gauche passe
derrière le tube et s'ancre dans le longeron droit, celle du bras droit passe devant et s'ancre dans le longeron gauche.
Moyeu et fusée : modules de scad/suspension_arriere_formes.scad (bride à Y = 750, platine de fusée à Y = 686).
"""
import os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module, reunir, tube, compact
from freinage_formes import arrondi2, cyl, fuseau, plaque, uni, oter
from portiere_formes import ss
from suspension_ar_formes import alleger, fondre, sens, base, axe_y, bouge, prof, vis, ecrou, filet, rr2
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, "..", "scad", "suspension_arriere_bras_tires_formes.scad")
CACHE = os.environ.get("SUSP_BT_CACHE", os.path.expanduser("~/.cache/suspension_bt_formes.pkl"))

PX, PZ = 350., -10.                # axe d'articulation des bras (centre du tube)
DB = 66.                           # décalage de chaque barre de torsion, devant ou derrière le tube
YA0, YA1 = 510., 598.              # moyeu d'articulation du bras
YL0, YL1 = 438., 500.              # longeron du train (deux joues)
YD = 469.                          # plan de l'amortisseur
E1, E2 = np.array([325., YD, -105.]), np.array([5., YD, 25.]); LA = np.linalg.norm(E2 - E1); W = (E2 - E1) / LA
LEV = (PX - 46., PZ + 54.)         # fixation du levier de barre stabilisatrice sur le bras
XB = 150.; YB = 612.; ZB = 32.     # butée, sur le bras
AVS, ARS = (468., 39.), (-75., 70.)      # supports élastiques avant et arrière (X, face d'appui Z)

def art(M, dx=0, dz=0): return axe_y(M, PX + dx, 0, PZ + dz)                      # z local = Y
def vert(M, x, y, z): return bouge(M, (x, y, z))
def retourne(M): return base(M, (0, 0, 0), (1, 0, 0), (0, -1, 0), (0, 0, -1))
def amo(M): return base(M, E1, (W[2], 0, -W[0]), (0, 1, 0), W)
def dents(R, r, n, z0, z1, trou=0, ext=None):
    """arbre cannelé (n dents entre r et R), percé de trou ; ou, avec ext, bague extérieure ext à cannelures intérieures"""
    k = 4 * n; a = np.arange(k) * 2 * np.pi / k; e = np.where(np.arange(k) % 4 < 2, R, r) if ext is None else np.full(k, ext)
    i = np.full(k, trou) if ext is None else np.where(np.arange(k) % 4 < 2, R, r); ch = .8 if ext is None else 0
    L = [(i, z0), (e - ch, z0)] + ([(e, z0 + ch), (e, z1 - ch)] if ch else []) + [(e - ch, z1), (i, z1)]
    P = np.vstack([np.c_[q * np.cos(a), q * np.sin(a), np.full(k, z)] for q, z in L]); m = len(L); T = []
    for s in range(m):
        for j in range(k): j2 = (j + 1) % k; s2 = (s + 1) % m; T += [[s * k + j, s * k + j2, s2 * k + j2], [s * k + j, s2 * k + j2, s2 * k + j]]
    return sens((P, np.array(T)))

# ================================================================ bras tiré (fonte) ; s = -1 : barre derrière le tube (gauche), +1 : devant (droit)
yc = lambda x: np.interp(x, np.arange(-40, 400, 2.), _Y)
_Y = np.interp(np.arange(-100, 460, 2.), [-40, 30, 170, 290, 400], [650, 645, 603, 562, 556]); _Y = np.convolve(_Y, np.hanning(61) / np.hanning(61).sum(), "valid")
def bras(s):
    def f(p):
        x, y, z = p.T; r = np.hypot(x - PX, z - PZ); zc = PZ + (0 - PZ) * (1 - ss(0, 300, x))
        dy = np.interp(x, np.arange(-40, 400, 2.), np.gradient(_Y, 2.)); c = 1 / np.hypot(1, dy); u = (y - yc(x)) * c; v = z - zc
        k = ss(0, 300, x); hw, hh = 23 + 6 * k, 31 + 3 * k
        poutre = arrondi2(arrondi2(np.abs(u) - hw, np.abs(v) - hh, 9), np.maximum(-8 - x, x - PX), 4)
        poche = arrondi2(arrondi2(np.maximum(5 - u, u - 60), np.abs(v) - hh + 9, 6), np.maximum(70 - x, x - 262), 8)   # évidement extérieur
        poche2 = arrondi2(arrondi2(np.maximum(-60 - u, u + 5), np.abs(v) - hh + 9, 6), np.maximum(70 - x, x - 285), 8)
        d = oter(3, poutre, poche, poche2)
        for q in (118., 190.): d = uni(3, d, np.maximum(np.maximum(np.abs(x - q) - 3, np.abs(u) - hw + 2), np.abs(v) - hh + 4))      # nervures
        d = uni(10, d, plaque(r - 38, y, YA0, YA1, 2))
        d = uni(9, d, plaque(np.hypot(x, z) - 57, y, 672, 686, 2))
        d = uni(8, d, plaque(np.minimum(np.hypot(x - PX - s * DB, z - PZ) - 23, fuseau(x, z, (PX, PZ), (PX + s * DB, PZ), 34, 20)), y, 562, YA1, 2))
        d = uni(8, d, plaque(fuseau(x, z, (PX, PZ), LEV, 30, 13), y, 578, YA1, 1.5))
        d = uni(6, d, plaque(fuseau(x, z, (PX - 4, PZ - 20), (E1[0], E1[2]), 26, 17), y, 511, 533, 2)); d = uni(3, d, plaque(np.hypot(x - E1[0], z - E1[2]) - 14, y, YD + 19.2, 533, 1))
        d = uni(6, d, arrondi2(np.hypot(x - XB, y - YB) - 21, np.maximum(z - ZB, 8 - z), 1.5))
        A = np.c_[x - PX, y, z - PZ]; d = np.maximum(d, np.where(x > PX - 120, np.maximum(y - YA1 - .5 * np.maximum(PX - 90 - x, 0), np.where(z > PZ - 45, YA0 - y, -9)), np.where(np.abs(x) < 60, y - 685.6, -9))); d = np.maximum(d, np.where(z < PZ - 66, y - 533, -9))      # faces usinées planes
        d = oter(0, d, cyl(A, 1, (0, 0), 26, 500, 572.5), cyl(A, 1, (0, 0), 24, 570, 610), cyl(A, 1, (s * DB, 0), 15, 515, 610))
        d = oter(0, d, cyl(p, 1, LEV, 5.05, 572, 610), cyl(p, 1, (E1[0], E1[2]), 6.2, 480, 540), cyl(p, 1, (0, 0), 15.2, 660, 700), cyl(p, 2, (XB, YB), 4.1, 5, 40))
        for a in (-1, 1):
            for b in (-1, 1): d = oter(0, d, cyl(p, 1, (28.28 * a, 28.28 * b), 5.05, 660, 700))
        return d
    lo = (-62, 484, -126); hi = (394 if s < 0 else 444, 692, 66)
    return fondre(f, lo, hi, 2.1, .5, 80)
def bras_dents(s): return art(dents(12.95, 11.6, 32, 566, YA1 - .3, ext=15.4), s * DB)
def bras_portees():
    return art(prof([(24.05, YA1), (37, YA1), (37, YA1 + .4), (24.05, YA1 + .4)], .1, 96))

# ================================================================ train : tube et longerons ; s = côté de l'ancrage (+1 devant : longeron gauche)
def profil(x, z):
    a = uni(30, fuseau(x, z, (PX, PZ), (E2[0], E2[2]), 52, 30), fuseau(x, z, (PX, PZ), (PX + 116, PZ + 11), 50, 38)); return uni(20, a, fuseau(x, z, (E2[0], E2[2]), (ARS[0], ARS[1] - 24), 30, 24))
def longeron(s):
    def f(p):
        x, y, z = p.T; q = profil(x, z); ym = (YL0 + YL1) / 2; dy = np.abs(y - ym); D = (YL1 - YL0) / 2
        zl = np.interp(x, [-100, E2[0], PX, 480], [44, 34, PZ + 8, PZ + 16])
        joues = plaque(q, dy, D - 4, D, 1); toit = np.maximum(arrondi2(np.abs(q + 2) - 2, dy - D, .8), zl - z)
        pads = np.minimum(np.maximum(rr2(x - AVS[0], y - ym, 36, D, 6), np.abs(z - AVS[1] + 2.5) - 2.5), np.maximum(rr2(x - ARS[0], y - ym, 30, D, 6), np.abs(z - ARS[1] + 2.5) - 2.5))
        d = uni(3, joues, toit, pads)
        d = uni(3, d, plaque(np.hypot(x - PX + s * -DB, z - PZ) - 22, y, YL0 + 1, YL1, 1))                                  # bossage cannelé d'ancrage
        for a in (YL0 + 7.9, YL1 - 7.9): d = uni(1, d, plaque(np.hypot(x - E2[0], z - E2[2]) - 11, np.abs(y - a), -1, 4, .4))
        nerv = np.abs(fuseau(x, z, (250, 6), (75, 24), 21, 13)); d = uni(2, d, np.maximum(nerv - 2.5, np.abs(dy - D + 1) - 3))      # nervure emboutie des joues
        A = np.c_[x - PX, y, z - PZ]
        d = oter(0, d, cyl(A, 1, (0, 0), 30.6, 420, 520), cyl(A, 1, (s * DB, 0), 14.6, 420, 520), plaque(fuseau(x, z, (PX - s * DB, PZ - 7), (PX - s * DB, PZ + 7), 15, 15), y, 420, 520))
        d = oter(0, d, cyl(p, 1, (E2[0], E2[2]), 6.3, 420, 520), cyl(p, 2, (AVS[0], YD), 6.3, 30, 60), cyl(p, 2, (ARS[0], YD), 6.3, 60, 90))
        for q in (AVS, ARS): d = oter(0, d, cyl(p, 2, (q[0], YD), 15, q[1] - 24, q[1] - 5.2))      # logement de la tête de vis
        d = np.maximum(d, np.maximum(dy - D, z - np.where(x > 200, np.where(x > AVS[0] - 40, AVS[1], 999), np.where(x < ARS[0] + 34, ARS[1], 999))))      # faces d'appui planes
        return d
    return fondre(f, (-110, 435, -66), (512, 503, 76), 1.8, .5, 90)
def longeron_dents(s): return art(dents(12.05, 10.7, 30, YL0 + 28, YL1 - .3, ext=14.9), s * DB)
def tube_():
    c = [art(tube(np.array([[36.0 * 0 + 32.2 * np.cos(t), -32.2 * np.sin(t), y] for t in np.arange(0, 2 * np.pi, .09)]), 2.6 , 8, ferme=True)) for y in (YL0 - .5, -YL0 + .5)]
    return reunir(art(prof([(25.05, -YL1), (31, -YL1), (31, YL1), (25.05, YL1)], .8, 110)), *[sens(q) for q in c])

# ================================================================ kit de réparation : axe de bras, roulements à aiguilles, entretoise, joints
def kit_axe(): return art(prof([(15, 420, 1), (23.5, 420, 1), (25, 423, 1), (25, 511.5, .4), (22, 512, .4), (22, 572, .4), (20, 573, .4), (20, 595, .4), (18.6, 596.5, .3), (15, 596.5, 1)], .4, 96))
def aiguilles(R, r, y0, y1):
    n = 24; e = (R - 1.2 - r - .12) / 2; m = r + .06 + e; a = np.arange(n) * 2 * np.pi / n
    return art(reunir(*[bouge(prof([(0, y0 + 2), (e, y0 + 2), (e, y1 - 2), (0, y1 - 2)], .4, 14), (m * np.cos(t), m * np.sin(t), 0)) for t in a]))
def cage(R, r, y0, y1): return art(prof([(r + .25, y0), (R - .05, y0), (R - .05, y1), (r + .25, y1), (r + .25, y1 - 1.2), (R - 1.15, y1 - 1.2), (R - 1.15, y0 + 1.2), (r + .25, y0 + 1.2)], .3, 96))
RI, RO = (26, 22, 516, 537), (24, 20, 574, 594.5)
def kit_bague(): return art(prof([(22.3, 538), (25.4, 538), (25.4, 571), (22.3, 571)], .6, 72))
def kit_joint(): return art(prof([(25.1, 501, .5), (35, 501, 1), (37, 505, 1.5), (36, 509.4, 1), (30, 509.4, .5), (29, 506.5, .5), (27, 506.5, .5), (26.6, 509.6, .5), (25.1, 509.6, .3)], .5, 96))
def kit_joint2(): return art(prof([(20.1, 595, .2), (23.9, 595, .2), (23.9, 598.3, .3), (22, 598.9, .4), (20.1, 598, .2)], .2, 72))

# ================================================================ barres
def barre_torsion():
    """barre du bras gauche, à l'origine sur son axe : grosses cannelures dans le bras, petites dans le longeron opposé"""
    y0, y1 = -499., 597.5
    c = prof([(0, y0 + 30, 0), (10.2, y0 + 30, 1), (10, y0 + 38, 6), (10, y1 - 46, 6), (12.2, y1 - 34, 1), (12.2, y1 - 30, 0), (0, y1 - 30, 0)], 0, 48)
    return art(reunir(c, dents(12, 10.7, 30, y0, y0 + 30.5, 4), dents(12.9, 11.6, 32, y1 - 31, y1, 4)), -DB)
def barre_torsion_repere():
    """anneaux de peinture d'identification"""
    return art(reunir(*[prof([(9.9, y), (10.25, y), (10.25, y + 9), (9.9, y + 9)], .1, 48) for y in (250, 268)]), -DB)
def barre_torsion_vis():
    v = reunir(bouge(vis(8, 24, 13, 9, 1.25), (0, 0, 601.2)), prof([(4.3, 598.4), (16.5, 598.4), (16.5, 601.2), (4.3, 601.2)], .4, 56))
    w = retourne(reunir(bouge(vis(8, 24, 13, 9, 1.25), (0, 0, 503.2)), prof([(4.3, 500.3), (16.5, 500.3), (16.5, 503.2), (4.3, 503.2)], .4, 56)))
    return art(reunir(v, w), -DB)
def barre_stab(): return art(reunir(prof([(0, -592), (10, -592), (11, -586), (11, 586), (10, 592), (0, 592)], 1, 56), dents(9.9, 8.7, 28, 590, 610), dents(9.9, 8.7, 28, -610, -590)))
def stab_levier():
    def f(p):
        x, y, z = p.T; d = plaque(fuseau(x, z, (PX, PZ), LEV, 27, 14), y, 599.4, 603.4, .8); d = uni(3, d, plaque(np.hypot(x - PX, z - PZ) - 17, y, 599.4, 609, 1))
        return oter(0, d, cyl(np.c_[x - PX, y, z - PZ], 1, (0, 0), 12, 590, 620), cyl(p, 1, LEV, 5.4, 590, 620))
    return reunir(fondre(f, (LEV[0] - 16, 598, PZ - 29), (PX + 29, 611, LEV[1] + 16), 1.3, .1, 24), art(dents(9.95, 8.75, 28, 599.6, 608.8, ext=12.3)))
def stab_vis(): return axe_y(bouge(vis(10, 24, 15, 9, 1.5), (0, 0, 603.5)), LEV[0], 0, LEV[1])
def stab_cap(): return art(prof([(0, 610.3, 0), (13, 610.3, .4), (13, 606.9, 0), (0, 606.9, 0)][:0] + [(0, 610.2, 0), (16.5, 610.2, .5), (16.5, 612.4, 1), (8, 613.6, 2), (0, 613.6, 0)], .5, 64))

# ================================================================ amortisseur à deux œils
def oeil(z, s):
    def f(p):
        x, y, h = p.T; d = arrondi2(np.hypot(x, h - z) - 18.5, np.abs(y) - 16, .8); k = 21 if s > 0 else 9
        d = uni(5, d, arrondi2(np.hypot(x, y) - k * (1 - .25 * (1 - ss(18, 30, np.abs(h - z)))), np.maximum((h - z) * -s + 12, (h - z) * s - 32), 1.5)); return oter(0, d, cyl(np.c_[x, y, h - z], 1, (0, 0), 15.6, -30, 30))
    return fondre(f, (-23, -23, min(z - 20, z + 33 * s)), (23, 23, max(z + 20, z + 33 * s)), 1.4, .04, 16)
def amo_corps(): return amo(reunir(oeil(0, 1), prof([(0, 30, 0), (22, 30, 1), (22, 197, 0), (22.5, 198, .5), (22.5, 201, .8), (20, 204, 2), (6.6, 204, 0), (0, 204, 0)], .5, 84)))
def amo_oeil(): return amo(oeil(LA, -1))
def amo_tige(): return amo(prof([(0, 204.5), (6.2, 204.5), (6.2, LA - 30), (0, LA - 30)], .3, 48))
def amo_joint(): return amo(prof([(6.3, 203.6), (12, 203.6), (11, 206), (8, 208), (6.3, 207.6)], .4, 48))
def _2(f): return amo(reunir(*[axe_y(f, 0, 0, z) for z in (0, LA)]))
def amo_gomme(): return _2(prof([(9.4, -15.5), (13, -15.5), (15.7, -14.5), (15.7, 14.5), (13, 15.5), (9.4, 15.5)], .6, 56))
def amo_douille(): return _2(prof([(6.2, -19), (9.5, -19), (9.5, 19), (6.2, 19)], .5, 48))
def amo_vis1(): return axe_y(bouge(vis(12, 98, 18, 12, 1.5, 13, 28), (0, 0, 533.2)), E1[0], 0, E1[2])
def amo_ecrou1(): return axe_y(bouge(retourne(ecrou(12, 18, 10.5, 13)), (0, 0, YD - 19.2)), E1[0], 0, E1[2])
def amo_vis2(): return axe_y(bouge(vis(12, 78, 18, 12, 1.5, 13, 26), (0, 0, YL1 + .2)), E2[0], 0, E2[2])
def amo_ecrou2(): return axe_y(bouge(retourne(ecrou(12, 18, 10.5, 13)), (0, 0, YL0 - .2)), E2[0], 0, E2[2])

# ================================================================ supports élastiques, butée, caisse
def sup(P, n=80): return lambda c: vert(prof(P, .7, n, 4), c[0], YD, c[1])
def sup_gomme(k): return sup([(9.3, 3.2, 0), (29, 3.2, 1), (27, 10, 6), (25.5, 18, 8), (27, 26, 6), (29, 32.8, 1), (9.3, 32.8, 0)])((AVS, ARS)[k])
def sup_metal(k):
    c = (AVS, ARS)[k]
    return vert(reunir(prof([(6.4, .1), (30, .1), (30, 3.1), (6.4, 3.1)], .6, 80), prof([(9.4, 32.9), (30, 32.9), (30, 35.9), (6.4, 35.9), (6.4, 3.3), (9.2, 3.3)], .5, 80)), c[0], YD, c[1])
def sup_vis(k): c = (AVS, ARS)[k]; return vert(reunir(retourne(vis(12, 62, 18, 11, 1.5, 14, 30)), bouge(ecrou(12, 18, 10, 13), (0, 0, 45.2))), c[0], YD, c[1] - 5.2)
def sup_caisse(k): c = (AVS, ARS)[k]; return vert(prof([(6.6, 36, 0), (34, 36, 2), (39, 41, 4), (54, 41, 0), (54, 39 , 0), (54, 39, 0), (39.8, 39, 4), (34.8, 34, 2), (31, 34, 0), (31, 36.0, 0)][:4] + [(54, 43, 0), (38, 43, 4), (33, 38, 2), (6.6, 38, 0)], .5, 80, 4), c[0], YD, c[1])
def butee(): return vert(prof([(0, .2, 0), (20, .2, 1), (20, 7, 2), (15.5, 11, 2.5), (18, 17, 3), (18, 21, 3), (14, 26, 2.5), (15.5, 32, 3), (13, 42, 5), (0, 44, 0)], 1, 64, 5), XB, YB, ZB)
def butee_vis(): return vert(filet(3.95, -22, .4, 1.25, 20), XB, YB, ZB)
def butee_caisse(): return vert(prof([(0, 72, 0), (26, 72, 4), (31, 64, 3), (33, 64, 0), (27.2, 74, 4), (0, 74, 0)], .4, 72, 4), XB, YB, ZB)

PIECES = {
    "bras_g": (lambda: bras(-1), "bras tiré gauche"), "bras_d": (lambda: bras(1), "bras tiré droit, dessiné à gauche"), "bras_dents_g": (lambda: bras_dents(-1), "cannelures du bras"), "bras_dents_d": (lambda: bras_dents(1), "cannelures du bras"),
    "bras_portees": (bras_portees, "face usinée du moyeu"),
    "longeron_g": (lambda: longeron(1), "longeron gauche, ancrage devant"), "longeron_d": (lambda: longeron(-1), "longeron droit, ancrage derrière, dessiné à gauche"),
    "longeron_dents_g": (lambda: longeron_dents(1), "cannelures d'ancrage"), "longeron_dents_d": (lambda: longeron_dents(-1), "cannelures d'ancrage"), "tube": (tube_, "tube et cordons"),
    "kit_axe": (kit_axe, "axe de bras creux étagé"), "kit_aig1": (lambda: aiguilles(*RI), "aiguilles, roulement intérieur"), "kit_cage1": (lambda: cage(*RI), "bague du roulement intérieur"),
    "kit_aig2": (lambda: aiguilles(*RO), "aiguilles, roulement extérieur"), "kit_cage2": (lambda: cage(*RO), "bague du roulement extérieur"), "kit_bague": (kit_bague, "entretoise"), "kit_joint": (kit_joint, "joint à lèvre"), "kit_joint2": (kit_joint2, "joint extérieur"),
    "barre_torsion": (barre_torsion, "barre Ø 20, cannelures 32 et 30 dents"), "barre_torsion_repere": (barre_torsion_repere, "peinture"), "barre_torsion_vis": (barre_torsion_vis, "vis M8 et rondelles"),
    "stab_barre": (barre_stab, "barre Ø 22"), "stab_levier": (stab_levier, "levier cannelé"), "stab_vis": (stab_vis, "vis M10"), "stab_cap": (stab_cap, "obturateur"),
    "amo_corps": (amo_corps, "tube et œil"), "amo_oeil": (amo_oeil, "œil de tige"), "amo_tige": (amo_tige, "tige"), "amo_joint": (amo_joint, "joint"), "amo_gomme": (amo_gomme, "silent-blocs"), "amo_douille": (amo_douille, "douilles"),
    "amo_vis1": (amo_vis1, "vis côté bras"), "amo_ecrou1": (amo_ecrou1, "écrou côté bras"), "amo_vis2": (amo_vis2, "vis côté longeron"), "amo_ecrou2": (amo_ecrou2, "écrou côté longeron"),
    **{f"sup_{n}{k}": ((lambda f=f, k=k: f(k)), n) for n, f in (("gomme", sup_gomme), ("metal", sup_metal), ("vis", sup_vis), ("caisse", sup_caisse)) for k in (0, 1)},
    "butee": (butee, "butée polyuréthane"), "butee_vis": (butee_vis, "goujon"), "butee_caisse": (butee_caisse, "appui de caisse"),
}
FONDUES = ("bras_g", "bras_d", "longeron_g", "longeron_d", "stab_levier")
LEGERES = [k for k in PIECES if k.startswith(("amo", "sup", "butee", "stab_v", "stab_c", "stab_l", "kit_axe", "kit_joint", "bras_portees"))]      # exemplaires droits, jamais éclatés
if __name__ == "__main__":
    M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}; M = {k: v for k, v in M.items() if k.removesuffix("_l") in PIECES}
    for k, (f, _) in PIECES.items():
        if k not in M or not sys.argv[1:] or any(k.startswith(a) for a in sys.argv[1:]):
            t = time.time(); M[k] = compact(*f())
            if k not in FONDUES: M[k] = alleger(*M[k], .0005 if k in ("butee_caisse", "stab_cap") else .02, 60)
            if k in LEGERES: M[k + "_l"] = alleger(*M[k], .0005 if k in ("butee_caisse", "stab_cap") else .3, 60)
            print(k, len(M[k][1]), "triangles", f"{time.time() - t:.1f} s", flush=True)
    os.makedirs(os.path.dirname(CACHE), exist_ok=True); pickle.dump(M, open(CACHE, "wb")); print("total", sum(len(M[k][1]) for k in M))
    with open(SORTIE, "w") as s:
        s.write("// Écrit par outils/suspension_bt_formes.py : ne pas modifier à la main. Suffixe _l : exemplaire allégé du côté droit.\n")
        for k, (_, c) in PIECES.items():
            for q in (k, k + "_l"):
                if q in M: s.write(scad_module("bt_m_" + q, M[q], c))
