#!/usr/bin/env python3
"""Pièces de la vue « suspension_arriere_multibras » : berceau, porte-fusée, quatre bras transversaux, bras longitudinal, ressort, amortisseur, barre.

    python3 outils/suspension_mb_formes.py              # écrit scad/suspension_arriere_multibras_formes.scad
    python3 outils/suspension_mb_formes.py berceau bras   # refait seulement les pièces dont le nom commence ainsi (le reste vient du cache)

Repère : celui de suspension_ar_formes (axe de roue à X = 0, Z = 0 ; Y depuis le milieu de la voiture ; bride de moyeu à Y = 750).
Tout est modélisé côté gauche, monté ; le .scad fait la symétrie. Cinq barres par roue : quatre bras transversaux et un bras
longitudinal, tous articulés aux deux bouts, soit un seul mouvement libre, le débattement.
"""
import os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import suspension_ar_formes as S
from suspension_ar_formes import base, bouge, prof, vis, ecrou, filet, six, fondre, roue, axe_y, sens, rr2, YR, reunir, compact, scad_module, tube, ss, alleger, tourne
from freinage_formes import arrondi2, cyl, boite, fuseau, plaque, uni, oter, barre
from maillage import miroir
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, "..", "scad", "suspension_arriere_multibras_formes.scad")
CACHE = os.environ.get("MB_CACHE", os.path.expanduser("~/.cache/suspension_mb_formes.pkl"))

# ================================================================ points d'articulation (x, y, z)
SUP = np.array([[30., 300, 112], [30, 635, 128]])          # bras supérieur : berceau, porte-fusée
AVB = np.array([[95., 270, -62], [95, 640, -75]])          # bras inférieur avant
RES = np.array([[-75., 150, -92], [-75, 640, -104]])       # bras porte-ressort (excentrique de carrossage côté berceau)
PIN = np.array([[-160., 268, -12], [-160, 640, 8]])        # bras de pincement (excentrique de parallélisme côté berceau)
LON = np.array([[470., 575, 14], [140, 640, 10]])          # bras longitudinal : caisse, porte-fusée (axe transversal)
AMO = np.array([-75., 560, -88])                           # œil d'amortisseur, dans le bras porte-ressort
MAV, MAR = (262, 390), (-240, 335)                         # fixations du berceau sous la caisse
BX, BY, BZ = 205., 498., 23.4                               # barre : axe transversal, plan des leviers, hauteur
BIH, BIB = np.array([66., 520, BZ]), np.array([66., 520, -77.5])      # rotules de biellette
PAL = 200.                                                 # palier de barre (Y)
RB, LB, TB = 21., 20., 24.3                                # silent-bloc : rayon, demi-longueur de bague, demi-longueur de douille
JOUE = 24.5                                                # face intérieure des chapes
# formes communes avec l'essieu à traverse, replacées ici
S.C = LON[0]; S.OBL = np.radians(-11); S.AX = np.array([-np.sin(S.OBL), np.cos(S.OBL), 0]); S.AV = np.array([np.cos(S.OBL), np.sin(S.OBL), 0])
S.R = (-75., 400.); S.ZC = -112.; S.ZR0 = -106.; S.HR = 300.
INC = np.radians(4)
def amo(M): return base(tourne(M, np.pi / 2), AMO, (1, 0, 0), (0, np.cos(INC), np.sin(INC)), (0, -np.sin(INC), np.cos(INC)))      # penché vers l'intérieur
S.amo = amo
def bx(M, P=(0, 0, 0), s=1): return base(M, P, (0, 1, 0), (0, 0, s), (s, 0, 0))                    # z local vers ±X
def by(M, P=(0, 0, 0), s=1): return base(M, P, (1, 0, 0), (0, 0, -s), (0, s, 0))                   # z local vers ±Y
def rampe(t): t = np.clip(t, 0, 1); return t * t * (3 - 2 * t)

# ================================================================ silent-blocs
def sb_metal(): return reunir(prof([(19.2, -LB), (RB, -LB), (RB, LB), (19.2, LB)], .7, 60), prof([(6.2, -TB), (10, -TB), (10, TB), (6.2, TB)], .5, 48))
def sb_gomme(): return prof([(10, -21.5, 0), (13, -21.5, 1), (15.5, -16.5, 2), (19.2, -17.5, .5), (19.2, 17.5, .5), (15.5, 16.5, 2), (13, 21.5, 1), (10, 21.5, 0)], .6, 60)
TRANS = [SUP[0], SUP[1], AVB[0], AVB[1], RES[0], RES[1], PIN[0], PIN[1]]
def sbs(f, pts): return reunir(*[bx(f(), p) for p in pts])

# ================================================================ bras transversaux
def oeil(p, P, r=25., l=LB - .3): return cyl(p, 0, (P[1], P[2]), r, P[0] - l, P[0] + l, 1.2)
def perce(p, P, r=RB + .4): return cyl(p, 0, (P[1], P[2]), r, P[0] - 60, P[0] + 60)
def axe(y, A, B, fl): t = np.clip((y - A[1]) / (B[1] - A[1]), 0, 1); return A[2] + (B[2] - A[2]) * t + fl * 4 * t * (1 - t), t
def bras_sup(p):
    """bras forgé en aluminium : section en I, cintré au-dessus du ressort, deux ajours"""
    x, y, z = p.T; u = np.abs(x - SUP[0, 0]); c, t = axe(y, *SUP, 24); pl = np.maximum(np.abs(z - c) - 15 - 4 * (2 * t - 1) ** 2, np.maximum(SUP[0, 1] + 12 - y, y - SUP[1, 1] + 12)) * .97
    h = 3 + 9.5 * (1 - ss(4.6, 8.4, -pl)); d = arrondi2(pl, (u - h) * .8, 2.2)
    d = uni(9, d, oeil(p, SUP[0], 25.5), oeil(p, SUP[1], 25.5))
    for a, b in ((372, 428), (505, 560)):
        ca, _ = axe(np.array([a, b]), *SUP, 24); f = fuseau(y, z, (a, ca[0]), (b, ca[1]), 6, 6); d = uni(3, d, arrondi2(np.abs(f - 1.6) - 1.8, u - 4.6, 1)); d = oter(1, d, f)
    return oter(0, d, perce(p, SUP[0]), perce(p, SUP[1]))
def bras_av(p):
    """bras inférieur avant, acier forgé en I, léger ventre vers le bas ; bossage percé de la biellette"""
    x, y, z = p.T; u = np.abs(x - AVB[0, 0]); c, t = axe(y, *AVB, -7); pl = np.maximum(np.abs(z - c) - 14 - 3.5 * (1 - 4 * t * (1 - t)) - 5.5 * (1 - ss(8, 38, np.abs(y - BIB[1]))), np.maximum(AVB[0, 1] + 12 - y, y - AVB[1, 1] + 12)) * .98
    h = 3 + 9 * (1 - ss(4, 7.4, -pl)); d = arrondi2(pl, (u - h) * .8, 2)
    d = uni(8, d, oeil(p, AVB[0]), oeil(p, AVB[1])); d = uni(5, d, cyl(p, 0, (BIB[1], BIB[2]), 13.5, 90, 100, 1.2))
    d = uni(4, d, barre(np.stack([u, y, z], 1), (1, 330, -69), (1, 480, -76), 4, 4))
    return oter(0, d, perce(p, AVB[0]), perce(p, AVB[1]), cyl(p, 0, (BIB[1], BIB[2]), 5.2, 70, 120))
def fond(y): return np.interp(y, [150, 290, 330, 470, 520, 640], [-116.5, -116, -114, -114, -124, -128])
def haut(y): return np.interp(y, [150, 220, 300, 470, 535, 585, 640], [-80, -88, -92, -92, -69, -69, -86])
def bras_ressort(p):
    """grand bras en tôle emboutie : cuvette de ressort, bords relevés puis tombés, ajours ; l'amortisseur se boulonne entre ses joues"""
    x, y, z = p.T; v = x - RES[0, 0]; zf, zh = fond(y), haut(y)
    pl = uni(34, fuseau(y, v, (168, 0), (345, 0), 23.2, 44), np.hypot(y - 400, v) - 78, fuseau(y, v, (455, 0), (530, 0), 40, 23.2)); pl = np.maximum(np.minimum(pl, np.maximum(np.abs(v) - 23.2, np.maximum(168 - y, y - 622))), np.maximum(160 - y, y - 624))
    r = np.hypot(y - 400, v); f = zf + 5.5 * (1 - ss(17, 29, r)) + 2.2 * ss(71, 75, r)
    nerv = 3.2 * (1 - ss(5, 9, np.abs(v))) * ss(478, 492, y) * (1 - ss(520, 536, y))
    sol = arrondi2(pl, (np.abs(z - f - nerv + .1) - 1.75) * .85, 1)
    mur = arrondi2(np.abs(pl + 1.75) - 1.75, np.abs(z - (zf + zh) / 2) - (zh - zf) / 2, 1)
    k = ss(200, 250, y) * (1 - ss(480, 520, y)); lev = arrondi2(np.maximum(-pl - 3, pl - 7.5 * k), np.abs(z - zh + 1.75) - 1.75, 1)      # bord tombé vers l'extérieur
    d = uni(3.5, sol, mur); d = uni(3, d, lev)
    d = uni(5, d, oeil(p, RES[0], 25), oeil(p, RES[1], 25))
    tr = [fuseau(y, v, (232, 0), (292, 0), 11, 17)]
    d = uni(2.5, d, arrondi2(np.abs(tr[0] - 1.4) - 1.6, np.abs(z - zf - 2.2) - 3.6, 1))                                                  # collerette de l'ajour
    for q in tr: d = oter(.8, d, np.maximum(q, np.abs(z - zf) - 14))
    for a in np.radians([40, 140, 220, 320]): d = oter(0, d, np.maximum(np.hypot(y - 400 - 31 * np.cos(a), v - 31 * np.sin(a)) - 4, np.abs(z - zf) - 12))
    for P in RES: d = oter(0, d, perce(p, P))
    return oter(0, d, cyl(p, 2, S.R, 9, -140, -80), cyl(p, 0, (AMO[1], AMO[2]), 6.3, -140, 0))
def bras_pinc(p):
    """bras de pincement : tube rétreint, un œil soudé à chaque bout"""
    x, y, z = p.T; c, t = axe(y, *PIN, 5); r = 9.2 - 1.4 * (1 - ss(0, .1, np.abs(t - .13)) + 1 - ss(0, .1, np.abs(t - .87)))
    e = 1 + .35 * (1 - ss(.03, .12, np.minimum(t, 1 - t))); d = arrondi2(np.hypot((x - PIN[0, 0]) / e, z - c) - r, np.maximum(PIN[0, 1] + 12 - y, y - PIN[1, 1] + 12), 1) * .8
    d = uni(6, d, oeil(p, PIN[0], 24.6), oeil(p, PIN[1], 24.6)); return oter(0, d, perce(p, PIN[0]), perce(p, PIN[1]))
def bras_long(p):
    """bras longitudinal : lame de tôle emboutie sur chant, bords tombés vers l'intérieur, ajours à collerette, fourreau du gros silent-bloc"""
    x, y, z = p.T; t = np.clip((x - 140) / 330, 0, 1); yb = 653 - 78 * ss(.12, .92, t); s = (y - yb) * (1 - .06 * ss(0, .2, t) * (1 - ss(.8, 1, t)))
    pl = uni(30, fuseau(x, z, (143, 10), (300, -3), 21, 35), fuseau(x, z, (300, -3), (440, 12), 35, 32)); pl = np.maximum(pl, np.maximum(136 - x, x - 446))
    rel = 3.4 * (1 - ss(6, 12, np.abs(z - 4))) * ss(180, 200, x) * (1 - ss(214, 232, x))
    ame = arrondi2(pl, np.abs(s + rel) - 1.75, 1); prf = 25 - 9 * ss(400, 440, x)
    d = uni(3.5, ame, arrondi2(np.abs(pl + 1.75) - 1.75, np.abs(s + prf / 2 - .8) - prf / 2 - .8, 1))
    tr = [fuseau(x, z, (262, 0), (300, -2), 14, 16), fuseau(x, z, (356, 2), (378, 4), 14, 12)]
    for q in tr: d = uni(2.5, d, arrondi2(np.abs(q - 1.6) - 1.7, np.abs(s + 2.6) - 4.4, 1)); d = oter(.8, d, np.maximum(q, np.abs(s) - 14))
    d = uni(6, d, cyl(p, 1, (LON[1, 0], LON[1, 2]), 25, 640 - LB + .3, 640 + LB - .3, 1.2))
    q = p - LON[0]; b = np.stack([q @ S.AV, q[:, 2], q @ S.AX], 1); f = np.hypot(b[:, 0], b[:, 1]); d = uni(6, d, arrondi2(f - 38, np.abs(b[:, 2]) - 31.5, 1.2))
    return oter(0, d, np.where(np.abs(b[:, 2]) < 60, f - 34.5, 9.), cyl(p, 1, (LON[1, 0], LON[1, 2]), RB + .4, 590, 690))

# ================================================================ porte-fusée en fonte
def porte_fusee(p):
    """fonte : anneau du moyeu et cinq fourches ; chaque oreille est portée par un membre galbé, un voile mince relie les deux membres"""
    x, y, z = p.T; r = np.hypot(x, z); d = arrondi2(r - 58, np.abs(y - 675.5) - 11.5, 4)
    def fourche(P, R, yk=667, f=.45):
        m = []; K = P[[0, 2]] + f * (np.array(R) - P[[0, 2]]); l = R - P[[0, 2]]; h = abs(l[1]) > abs(l[0])
        for s in (-1, 1):
            X = P[0] + s * (JOUE + 4.2); k = (X - s, yk, K[1]) if h else (X, 675, P[2]); q = (R[0] + s * 17, 675, R[1]) if h else (R[0], 675, R[1])
            m += [cyl(p, 0, (P[1], P[2]), 14.5, X - 4.2, X + 4.2, 1.6), barre(p, (X, P[1] + 2, P[2]), k, 8.5, 10), barre(p, k, q, 10, 13)]
        v = plaque(fuseau(x, z, P[[0, 2]] + .22 * (R - P[[0, 2]]) if h else (P[0], P[2]), R, JOUE + 3 if h else 11, 26), y, 670, 676, 2); return uni(12, *m, v)
    e = [fourche(SUP[1], (10, 46)), fourche(AVB[1], (40, -36)), fourche(RES[1], (-32, -42)), fourche(PIN[1], (-46, 3))]
    L = LON[1]; e += [uni(9, cyl(p, 1, (L[0], L[2]), 14.5, L[1] + JOUE, L[1] + JOUE + 8.4, 1.6), barre(p, (L[0] - 4, 669, L[2]), (52, 673, 5), 8, 15), cyl(p, 1, (L[0], L[2]), 14.5, L[1] - JOUE - 8.4, L[1] - JOUE, 1.6),
          barre(p, (L[0] - 3, 611, L[2]), (106, 616, 9), 7.5, 10), barre(p, (106, 616, 9), (60, 670, 6), 10, 15), plaque(fuseau(x, z, (112, 9), (60, 6), 11, 16), y, 634, 672, 3) + 4)]
    c = [plaque(fuseau(x, z, q, (q[0] * .5, q[1] * .5), 12, 17), y, 672, 683, 3) for q in ((-92, 58), (-46, 104))]; e.append(uni(12, *c, plaque(fuseau(x, z, (-84, 60), (-48, 96), 8, 8), y, 674, 680, 2), plaque(np.hypot(x + 46, z - 52) - 30, y, 674, 679, 2)))
    for q in e: d = uni(16, d, q)
    for P in (SUP[1], AVB[1], RES[1], PIN[1]):                                                      # place de l'œil, perçages, portées de vis et d'écrou
        d = oter(1.5, d, cyl(p, 0, (P[1], P[2]), 26.4, P[0] - JOUE, P[0] + JOUE)); d = oter(0, d, cyl(p, 0, (P[1], P[2]), 6.4, P[0] - 70, P[0] + 70), cyl(p, 0, (P[1], P[2]), 13.8, P[0] + GR, P[0] + 48), cyl(p, 0, (P[1], P[2]), 13.8, P[0] - 48, P[0] - GR))
    d = oter(1.5, d, cyl(p, 1, (L[0], L[2]), 26.6, L[1] - JOUE, L[1] + JOUE)); d = oter(0, d, cyl(p, 1, (L[0], L[2]), 6.7, 580, 700), cyl(p, 1, (L[0], L[2]), 13.8, L[1] + JOUE + 8, 700), cyl(p, 1, (L[0], L[2]), 13.8, 580, L[1] - JOUE - 8))
    d = oter(0, d, cyl(p, 1, (0, 0), 36.9, 600, 720), cyl(p, 1, (0, 0), 41, 685.2, 720)); d = np.maximum(d, y - 686.6)
    for a in np.radians([45, 135, 225, 315]): d = oter(0, d, cyl(p, 1, (49 * np.cos(a), 49 * np.sin(a)), 6.3, 640, 700), cyl(p, 1, (49 * np.cos(a), 49 * np.sin(a)), 13, 640, 664.2))
    for q in ((-92, 58), (-46, 104)): d = oter(0, d, cyl(p, 1, q, 5.6, 640, 700))
    return d

# ================================================================ moyeu-roulement à deux brides, 5 x 108 (z = Y - YR)
A5 = np.radians(90 + 72 * np.arange(5)); A4 = np.radians([45, 135, 225, 315])
def moyeu_fixe():
    def f(p):
        x, y, z = p.T; r = np.hypot(x, y); b = np.min([fuseau(x, y, (0, 0), (49 * np.cos(a), 49 * np.sin(a)), 24, 14) for a in A4], 0)
        d = uni(5, arrondi2(r - 40, np.maximum(-51 - z, z + 10), 1.4), plaque(uni(14, r - 44, b), z, -50.9, -39, 1.4)); d = np.minimum(d, arrondi2(r - 35.9, np.maximum(-72 - z, z + 45), 1))
        for a in A4: d = oter(0, d, cyl(p, 2, (49 * np.cos(a), 49 * np.sin(a)), 6.1, -60, -30))
        return oter(0, d, cyl(p, 2, (0, 0), 31, -90, 0))
    return roue(fondre(f, (-66, -66, -73), (66, 66, -9), 1.6, .13, 30))
def moyeu_bride():
    def f(p):
        x, y, z = p.T; r = np.hypot(x, y); q = np.min([fuseau(x, y, (0, 0), (54 * np.cos(a), 54 * np.sin(a)), 40, 14.5) for a in A5], 0)
        d = uni(7, arrondi2(r - 27, np.maximum(-64 - z, z - 4), 1), plaque(uni(20, r - 44, q), z, 1, 12, 1.3)); d = uni(2, d, arrondi2(r - 32.4, np.maximum(4 - z, z - 22), 1.4))
        d = oter(3, d, cyl(p, 2, (0, 0), 21, 6, 40)); return oter(0, d, *[cyl(p, 2, (54 * np.cos(a), 54 * np.sin(a)), 6.35, -5, 20) for a in A5])
    return roue(fondre(f, (-70, -70, -65), (70, 70, 23), 1.6, .13, 30))
def moyeu_joints(): return roue(reunir(prof([(27, -12), (40, -12), (40, -9), (34, -8.2), (30, -6), (27, -6.4)], .4, 72), prof([(0, -76), (30, -76), (36.4, -74), (36.4, -71.9), (30.9, -71.9), (30.9, -66), (30, -66), (30, -73.5), (0, -73.5)], .7, 72)))
def goujons():
    g = reunir(prof([(0, -1.6), (8.4, -1.6), (8.4, 1.1), (0, 1.1)], .7, 40), prof([(0, .5), (6.3, .5), (6.3, 12.4), (6, 13), (0, 13)], .2, 40), bouge(filet(5.95, 0, 26, 1.5, 22, 1.2), (0, 0, 12.6)))
    return reunir(*[roue(bouge(g, (54 * np.cos(a), 54 * np.sin(a), 0))) for a in A5])
def moyeu_vis(): return reunir(*[roue(base(vis(12, 36, 16, 11, 1.5, 11.5, 24), (49 * np.cos(a), 49 * np.sin(a), -73.8), (1, 0, 0), (0, -1, 0), (0, 0, -1))) for a in A4])      # par l'intérieur

# ================================================================ berceau en tôle emboutie (moitié gauche, puis symétrie)
def plan_berceau(x, y):
    d = fuseau(x, y, MAV, (178, 312), 37, 33)
    for a, b, ra, rb in (((178, 312), (40, 278), 32, 30), ((40, 278), (-168, 274), 30, 30), ((-168, 274), MAR, 30, 36)): d = uni(24, d, fuseau(x, y, a, b, ra, rb))
    arc = 14 * (y / 250) ** 2
    av = arrondi2(np.abs(x - 193 - arc) - 41, y - 292, 34); ar = np.maximum(np.abs(x + 75) - 35, y - 270); return uni(46, d, av, ar)
def berceau(p):
    p = p.copy(); x, y, z = p.T; P = plan_berceau(x, y)
    def niveaux(x, y):                                                                                  # traverse arrière descendue vers les bras porte-ressort
        bas = (1 - ss(170, 256, y)) * (1 - ss(36, 82, np.abs(x + 75))); return 88 - 52 * bas - 7 * (1 - ss(110, 220, y)) * (1 - bas), 45 - 78 * bas
    zt, zb = niveaux(x, y); m = (zt + zb) / 2; pente = np.hypot(1, np.hypot(sum(niveaux(x + 1, y)) / 2 - m, sum(niveaux(x, y + 1)) / 2 - m))
    e = 4 * (1 - ss(6, 22, np.abs(x - 193 - 14 * (y / 250) ** 2))) * (1 - ss(130, 170, y))                               # gorge emboutie de la traverse avant
    d = arrondi2(P, (np.abs(z - m + e / 2) - (zt - zb) / 2 + e / 2) * .8, 9) * .9
    trou = np.minimum(np.minimum(fuseau(x, y, (62, 279), (100, 288), 11, 11), fuseau(x, y, (-32, 274), (-4, 275), 9, 9)), np.minimum(fuseau(x, y, (-75, 40), (-75, 108), 15, 15), np.hypot(x - 226, y - 344) - 11))
    d = uni(4, d, arrondi2(np.maximum(trou - 4.4, -trou), np.abs(z - zt + .4) - 2, 1.2))
    cr = np.maximum(d + 3.3, trou - 14); d = np.maximum(d, -cr); d = np.minimum(d, arrondi2(P - 6.5, (np.abs(z - m) - 1.8 * pente) / pente, .8))        # joint des deux demi-coques
    for q in (MAV, MAR): d = uni(8, d, cyl(p, 2, q, 34, 43, 101, 1.5))
    def flasques(P, pts, ep=4.):
        g = np.abs(x - P[0]); c = pts[0]
        for q in pts[1:]: c = uni(12, c, q)
        return plaque(c, g, JOUE, JOUE + ep, 1)
    d = uni(5, d, flasques(SUP[0], [fuseau(y, z, (300, 112), (286, 80), 17, 30)]))
    d = uni(5, d, flasques(AVB[0], [fuseau(y, z, (270, -62), (272, 0), 18, 19), fuseau(y, z, (272, 0), (280, 52), 19, 30)]))
    d = uni(5, d, flasques(RES[0], [fuseau(y, z, (150, -92), (150, -20), 21, 48)]))
    d = uni(5, d, flasques(PIN[0], [fuseau(y, z, (268, -12), (274, 52), 21, 32)]))
    # voiles qui ferment les chapes basses, côté intérieur
    d = uni(4, d, plaque(np.maximum(np.abs(x - AVB[0, 0]) - JOUE - 3.5, np.abs(z - 7) - 41), y, 252.5, 256, 1)); d = uni(4, d, plaque(np.maximum(np.abs(x - RES[0, 0]) - JOUE - 3.5, np.abs(z + 48) - 26), y, 113, 116.5, 1))
    for P in (SUP[0], AVB[0]): d = oter(0, d, cyl(p, 0, (P[1], P[2]), 6.4, P[0] - 60, P[0] + 60))
    for P in (RES[0], PIN[0]):                                                                          # lumière et butées de l'excentrique
        g = np.abs(x - P[0]); d = uni(1.5, d, arrondi2(arrondi2(np.abs(np.abs(y - P[1]) - 20) - 1.6, np.abs(z - P[2] - 2) - 11, 1), np.abs(g - JOUE - 4.6) - 2.6, .8))
        d = oter(0, d, np.maximum(fuseau(y, z, (P[1] - 5, P[2]), (P[1] + 5, P[2]), 6.4, 6.4), g - 60))
    d = oter(0, d, *[cyl(p, 0, (P[1], P[2]), 26.5, P[0] - JOUE, P[0] + JOUE) for P in (SUP[0], AVB[0], RES[0], PIN[0])])
    d = oter(0, d, *[cyl(p, 2, q, 30.8, 0, 130) for q in (MAV, MAR)], *[cyl(p, 2, (BX + s * 31, PAL), 4.3, 30, 66) for s in (-1, 1)], np.maximum(trou, m - z))
    return np.maximum(d, -y)
def berceau_entier():
    P, T = fondre(berceau, (-280, 0, -116), (302, 430, 134), float(os.environ.get("PAS", 2.5)), 1.6, 80)
    P = P.copy(); P[np.abs(P[:, 1]) < .02, 1] = 0; T = T[~(P[T][:, :, 1] == 0).all(1)]
    P, T = reunir((P, T), miroir((P, T))); _, i, j = np.unique(np.round(P * 1e4).astype(int), axis=0, return_index=True, return_inverse=True)
    T = j.reshape(-1)[T]; return P[i], T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]
def sbb_metal(): return reunir(*[bouge(reunir(prof([(27.6, 44), (30, 44), (30, 101.5), (35, 101.8), (35, 103.8), (27.6, 103.8)], .6, 72), prof([(7, 43), (12.5, 43), (12.5, 109), (7, 109)], .5, 48)), (*q, 0)) for q in (MAV, MAR)])
def sbb_gomme(): return reunir(*[bouge(prof([(12.5, 47), (16, 47), (20, 53), (27.6, 50), (27.6, 103.9), (33, 104), (33, 107), (22, 108), (18, 101), (12.5, 105)], 1.2, 72), (*q, 0)) for q in (MAV, MAR)])
def sbb_vis(): return reunir(*[base(vis(12, 92, 18, 12, 2, 15, 24), (*q, 42.8), (1, 0, 0), (0, -1, 0), (0, 0, -1)) for q in (MAV, MAR)])

# ================================================================ visserie des bras
def boulon_t(P, g, L): return bx(bouge(vis(12, L, 18, 11.5, 2, 13, 20), (0, 0, g)), P)
def boulon_e(P, g): return bx(bouge(ecrou(12, 18, 10.5, 13), (0, 0, g)), P, -1)
GR = JOUE + 8                                                    # joues du porte-fusée ; tôles du berceau : JOUE + 4
def vis_roue(): return reunir(*[boulon_t(P, GR + .1, 78) for P in (SUP[1], AVB[1], RES[1], PIN[1])], boulon_t(AMO, 23.4, 60))
def ecrous_roue(): return reunir(*[boulon_e(P, GR + .1) for P in (SUP[1], AVB[1], RES[1], PIN[1])], boulon_e(AMO, 23.4))
def vis_berceau(): return reunir(*[boulon_t(P, JOUE + 4.1, 71) for P in (SUP[0], AVB[0])])
def ecrous_berceau(): return reunir(*[boulon_e(P, JOUE + 4.1) for P in (SUP[0], AVB[0])])
def vis_long(): return by(bouge(vis(12, 79, 18, 11.5, 2, 13, 20), (0, 0, JOUE + 8.1)), LON[1])
def ecrou_long(): return by(bouge(ecrou(12, 18, 10.5, 13), (0, 0, JOUE + 8.1)), LON[1], -1)
def came(h=3.4, e=5.):
    """disque excentré gradué, percé au passage de la vis"""
    n = 60; a = np.arange(n) * 2 * np.pi / n; R = 18.3; out = []; q = lambda r, z, o: np.c_[r * np.cos(a), r * np.sin(a) + o, np.full(n, z)]
    A = [q(6.1, 0, 0), q(R - .5, 0, e), q(R, .5, e), q(R, h - .5, e), q(R - .5, h, e), q(6.1, h, 0)]; P = np.vstack(A); T = []; m = len(A)
    for i in range(m):
        for j in range(n): k = (j + 1) % n; b = (i + 1) % m; T += [[i * n + j, i * n + k, b * n + k], [i * n + j, b * n + k, b * n + j]]
    g = [bouge(tourne(bouge(S.sens(prof([(0, 0), (.55, 0), (.55, .5), (0, .5)], 0, 12)), (0, 0, h - .1)), 0), (r * np.cos(t), r * np.sin(t) + e, 0)) for t in np.radians(np.arange(40, 141, 20)) for r in (13.4, 14.4, 15.4, 16.4)]
    return reunir(sens((P, np.array(T))), *g)
def exc_vis(): return reunir(*[bx(bouge(reunir(came(), bouge(vis(12, 78, 18, 11.5, 2, 11.5, 22), (0, 0, 3.4))), (0, 0, JOUE + 4.2)), P) for P in (RES[0], PIN[0])])
def exc_came(): return reunir(*[base(came(), (P[0] - JOUE - 4.2, P[1], P[2]), (0, -1, 0), (0, 0, 1), (-1, 0, 0)) for P in (RES[0], PIN[0])])
def exc_ecrou(): return reunir(*[boulon_e(P, JOUE + 7.7) for P in (RES[0], PIN[0])])

# ================================================================ barre stabilisatrice, paliers, biellette
def barre_stab(n=20, r=10.):
    if S.LEGER: n = 14
    C = np.array([(BIH[0], BY, BZ), (BX, BY, BZ), (BX, 0, BZ)], float); pts = [C[0] - [15.5, 0, 0]]; R = 52; u, v = (C[0] - C[1]), (C[2] - C[1]); u /= np.linalg.norm(u); v /= np.linalg.norm(v); o = C[1] + (u + v) * R
    pts += [o - R * (np.cos(t) * v + np.sin(t) * u) for t in np.linspace(0, np.pi / 2, 15)] + [C[2]]
    b = pts[0]; s = [0, .8, 3, 6.5, 11, 15.5, 22, 30, 36, 42, 48, 54, 60]; D = np.array([b + [t, 0, 0] for t in s] + pts[1:]); D = np.r_[D, D[-2::-1] * [1, -1, 1]]; N = len(D); L = []; t = np.gradient(D, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    for i in range(N):
        k = min(i, N - 1 - i); q = s[k] if k < len(s) else 99; w = 1 - rampe((q - 30) / 30); rz, ry, e = r + 5.5 * w, r - 5.5 * w, 2 / (2 + 5 * w)
        if q < 15.5: rz *= max(.12, np.sqrt(1 - ((15.5 - q) / 15.5) ** 2))
        h = np.cross([0, 0, 1], t[i]); h /= np.linalg.norm(h); g = np.cross(t[i], h); ca, sa = np.cos(a), np.sin(a); L.append(D[i] + np.outer(ry * np.sign(ca) * np.abs(ca) ** e, h) + np.outer(rz * np.sign(sa) * np.abs(sa) ** e, g))
    P = np.vstack(L + [D[:1], D[-1:]]); T = []
    for i in range(N - 1):
        for j in range(n): A, B, c, d = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j; T += [(A, B, c), (A, c, d)]
    T += [(N * n, (j + 1) % n, j) for j in range(n)] + [(N * n + 1, (N - 1) * n + j, (N - 1) * n + (j + 1) % n) for j in range(n)]; return sens((P, np.array(T)))
def palier_gomme():
    def f(p):
        x, y, z = p.T; u, h = x - BX, z - BZ; c = arrondi2(np.where(h < 0, np.hypot(u, h) - 18, np.abs(u) - 18), h - 21, 2); d = arrondi2(c, np.abs(y - PAL) - 16, 1.4)
        d = uni(2, d, arrondi2(c - 2.6, np.abs(np.abs(y - PAL) - 14.4) - 1.8, 1)); d = np.maximum(d, h - 20.9); return oter(0, d, cyl(p, 1, (BX, BZ), 10.3, 150, 250), boite(p, (BX, 150, BZ - .5), (BX + 60, 250, BZ + .5)))
    return fondre(f, (BX - 22, PAL - 18, BZ - 22), (BX + 22, PAL + 18, BZ + 22), 1.3, .1, 24)
def palier_bride():
    def f(p):
        x, y, z = p.T; u, h = x - BX, z - BZ; c = np.where(h < 0, np.hypot(u, h) - 18.2, np.abs(u) - 18.2); d = arrondi2(arrondi2(np.abs(c - 1.6) - 1.5, h - 20.9, .6), np.abs(y - PAL) - 12, 1)
        d = uni(4, d, arrondi2(rr2(np.abs(u) - 30, y - PAL, 13, 12, 8), np.abs(h - 19.2) - 1.6, .7)); d = oter(0, d, np.maximum(np.abs(u) - 18.2, -h)); return oter(0, d, cyl(np.stack([np.abs(u), y, z], 1), 2, (31, PAL), 4.4, 30, 70))
    return fondre(f, (BX - 46, PAL - 14, BZ - 23), (BX + 46, PAL + 14, BZ + 23), 1.2, .12, 24)
def palier_vis(): return reunir(*[base(vis(8, 20, 13, 7.5, 1.25, 9), (BX + s * 31, PAL, BZ + 17.5), (1, 0, 0), (0, -1, 0), (0, 0, -1)) for s in (-1, 1)])
def bi_corps():
    def f(p):
        x, y, z = p.T; d = barre(p, BIH - [0, 0, 8], BIB + [0, 0, 8], 5.6, 5.6)
        d = uni(6, d, cyl(p, 1, (BIH[0], BIH[2]), 13, BIH[1] - 7, BIH[1] + 9, 2), cyl(p, 0, (BIB[1], BIB[2]), 13, BIB[0] - 9, BIB[0] + 7, 2)); return oter(.5, d, cyl(p, 1, (BIH[0], BIH[2]), 8, BIH[1] - 20, BIH[1] - 4), cyl(p, 0, (BIB[1], BIB[2]), 8, BIB[0] + 4, BIB[0] + 20))
    return fondre(f, (50, 502, -94), (82, 537, 40), 1.3, .06, 20)
def bi_souf(): m = prof([(5.1, 14.6), (7.4, 14.6), (7.8, 12.6), (11, 10.8), (11.6, 8), (10.6, 6.9), (8.2, 7.1), (5.1, 9)], .8, 44); return reunir(by(m, BIH, -1), bx(m, BIB))
def bi_goujon():
    c = [prof([(0, 4), (5, 4), (5, 14.7), (9.5, 14.7), (9.5, 16.9), (0, 16.9)], .4, 40)]
    h = reunir(*c, ecrou_b(26.6)); b = reunir(prof([(0, 4), (5, 4), (5, 14.7), (9.5, 14.7), (9.5, 23.8), (5.05, 23.8), (5.05, 34.1), (0, 34.1)], .3, 40), ecrou_b(34.1)); return reunir(by(h, BIH, -1), bx(b, BIB))
def ecrou_b(z): return reunir(bouge(ecrou(10, 15, 9, 10), (0, 0, z)), bouge(filet(5.0, 0, 15, 1.25, 20, .8), (0, 0, z)))

PIECES = {
    "berceau": (berceau_entier, "berceau en tôle emboutie, chapes des bras"), "porte_fusee": (lambda: fondre(porte_fusee, (-208, 600, -124), (162, 690, 150), 1.9, .2, 45), "porte-fusée en fonte"),
    "bras_sup": (lambda: fondre(bras_sup, (6, 270, 80), (54, 664, 172), 1.8, .22, 60), "bras supérieur forgé"), "bras_av": (lambda: fondre(bras_av, (72, 242, -104), (118, 668, -34), 1.8, .22, 60), "bras inférieur avant forgé"),
    "bras_ressort": (lambda: fondre(bras_ressort, (-164, 122, -134), (14, 668, -64), 1.9, .3, 70), "bras porte-ressort en tôle"), "bras_pinc": (lambda: fondre(bras_pinc, (-184, 240, -40), (-136, 668, 36), 1.8, .18, 60), "bras de pincement"),
    "bras_long": (lambda: fondre(bras_long, (112, 530, -44), (512, 664, 56), 1.8, .3, 70), "bras longitudinal en tôle"),
    "sb_metal": (lambda: sbs(sb_metal, TRANS), "bagues et douilles des silent-blocs transversaux"), "sb_gomme": (lambda: sbs(sb_gomme, TRANS), "caoutchouc des silent-blocs transversaux"),
    **{f"sb_{n}_{k}": (lambda f=f, i=i: sbs(f, TRANS[i:i + 2]), f"silent-blocs du bras « {k} »") for i, k in ((0, "sup"), (2, "av"), (4, "res"), (6, "pin")) for n, f in (("metal", sb_metal), ("gomme", sb_gomme))},
    "sbl_metal": (lambda: by(sb_metal(), LON[1]), "silent-bloc arrière du bras longitudinal"), "sbl_gomme": (lambda: by(sb_gomme(), LON[1]), "son caoutchouc"),
    "sba_metal": (S.silent_metal, "gros silent-bloc avant"), "sba_gomme": (S.silent_gomme, "son caoutchouc"), "sba_vis": (S.silent_vis, "vis du palier"), "sba_ecrou": (S.silent_ecrou, "écrou du palier"),
    "palier_av": (S.g_palier, "palier fixé à la caisse"), "palier_av_vis": (S.palier_vis, "vis du palier"),
    "moyeu_fixe": (moyeu_fixe, "bague extérieure à bride"), "moyeu_bride": (moyeu_bride, "moyeu 5 x 108"), "moyeu_joints": (moyeu_joints, "joint et capuchon arrière"), "goujons": (goujons, "goujons M12"), "moyeu_vis": (moyeu_vis, "4 vis de moyeu"),
    "sbb_metal": (sbb_metal, "silent-blocs de berceau"), "sbb_gomme": (sbb_gomme, "leur caoutchouc"), "sbb_vis": (sbb_vis, "vis de berceau"),
    "vis_roue": (vis_roue, "vis des bras, côté roue"), "ecrous_roue": (ecrous_roue, "leurs écrous"), "vis_berceau": (vis_berceau, "vis des bras, côté berceau"), "ecrous_berceau": (ecrous_berceau, "leurs écrous"), "vis_long": (vis_long, "vis du bras longitudinal"), "ecrou_long": (ecrou_long, "son écrou"),
    "exc_vis": (exc_vis, "vis à excentrique"), "exc_came": (exc_came, "rondelles excentrées"), "exc_ecrou": (exc_ecrou, "écrous d'excentrique"),
    "barre": (barre_stab, "barre stabilisatrice"), "palier_gomme": (palier_gomme, "palier de barre"), "palier_bride": (palier_bride, "bride de palier"), "palier_vis": (palier_vis, "vis de bride"),
    "bi_corps": (bi_corps, "biellette"), "bi_souf": (bi_souf, "soufflets de rotule"), "bi_goujon": (bi_goujon, "goujons et écrous"),
    "ressort": (S.helice, "ressort"), "assise_bas": (S.assise_bas, "assise inférieure"), "assise_haut": (S.assise_haut, "assise supérieure"), "caisse": (S.caisse, "appui de caisse"),
    **{k: (getattr(S, k), k) for k in ("amo_corps", "amo_joint", "amo_gomme", "amo_douille", "amo_tige", "amo_goujon", "soufflet", "butee", "coup_tole", "coup_rondelles", "coup_gomme", "coup_ecrou", "coup_vis")},
}
FONDUES = ("berceau", "porte_fusee", "bras", "sba_gomme", "palier_av", "moyeu_fixe", "moyeu_bride", "palier_gomme", "palier_bride", "bi_corps", "amo_corps", "coup_tole")
ERR = {"berceau": 1.7, "porte_fusee": .7, "bras_ressort": .8, "bras_long": .8, "bras_sup": .5, "bras_av": .5, "ressort": .004, "barre": .004, "soufflet": .8}      # tolérance d'allégement (mm²)
UNE = ("berceau", "barre")                         # pièces d'un seul tenant pour les deux côtés
if __name__ == "__main__":
    M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for k, (f, _) in PIECES.items():
        if k in M and (not sys.argv[1:] or not any(k.startswith(a) for a in sys.argv[1:])): continue
        t = time.time(); S.LEGER = False; M[k] = compact(*f()); fd = k.startswith(FONDUES) and not k.endswith("vis")
        M[k] = alleger(*M[k], ERR.get(k, .15 if fd else .4), 80)
        if k not in UNE: S.LEGER = True; M[k + "_l"] = alleger(*(M[k] if fd else compact(*f())), 1.8 if fd else .03 if k == "ressort" else 3., 80); S.LEGER = False
        print(k, len(M[k][1]), len(M.get(k + "_l", ((), ()))[1]), "triangles", f"{time.time() - t:.1f} s", flush=True)
        pickle.dump(M, open(CACHE, "wb"))
    print("total", sum(len(m[1]) for m in M.values()))
    j = os.path.join(ICI, "..", "scad", "themes", "suspension_arriere_multibras.json"); appels = open(j).read() if os.path.exists(j) else ""      # seuls les modules appelés sont écrits
    with open(SORTIE, "w") as s:
        s.write("// Écrit par outils/suspension_mb_formes.py : ne pas modifier à la main. Suffixe _l : exemplaire allégé du côté droit.\n")
        for k, (_, c) in PIECES.items():
            for q in (k, k + "_l"):
                if q in M and (not appels or f"mb_m_{q}()" in appels): s.write(scad_module("mb_m_" + q, M[q], c))
