#!/usr/bin/env python3
"""Carrosserie de la berline de l'accueil : une cage de points symétrique, lissée par subdivision de Catmull-Clark.

    python3 outils/carrosserie.py            # écrit scad/vehicule_carrosserie.scad
    python3 outils/carrosserie.py --stl DIR  # écrit aussi des STL, pour regarder la forme sans OpenSCAD

Repère de common.scad (mm) : X vers l'avant, Y vers la gauche, Z vers le haut, essieu avant à x = 0.
La cage : une bande qui fait le tour de la voiture (rangées R0 à R5, du bas de caisse à la ceinture) et un dessus
(rangées 0 à 5, du plan médian à la ceinture) qui porte capot, pare-brise, pavillon, lunette et coffre.
"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import *

ICI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WR, XAR, R_ARCHE = 316, -2600, 366
NIVEAUX = 2


def courbe(*pts, doux=True):
    """courbe passant par les points (x, valeur) : spline cubique naturelle, ou cubique monotone sans dépassement"""
    x, y = np.array(sorted(pts), float).T
    h, d = np.diff(x), np.diff(y) / np.diff(x)
    if doux:
        A = np.diag(np.r_[2 * h[0], 2 * (h[:-1] + h[1:]), 2 * h[-1]]) + np.diag(np.r_[h[0], h[:-1]], 1) + np.diag(np.r_[h[1:], h[-1]], -1)
        m = np.linalg.solve(A, 3 * np.r_[h[0] * d[0], h[1:] * d[:-1] + h[:-1] * d[1:], h[-1] * d[-1]])
    else:
        w1, w2 = 2 * h[1:] + h[:-1], h[1:] + 2 * h[:-1]
        ok = d[:-1] * d[1:] > 0
        mi = np.where(ok, (w1 + w2) / (w1 / np.where(ok, d[:-1], 1) + w2 / np.where(ok, d[1:], 1)), 0)
        m = np.r_[d[0], mi, d[-1]]
    def f(q):
        i = np.clip(np.searchsorted(x, q) - 1, 0, len(h) - 1); t = (q - x[i]) / h[i]
        return (1 + 2 * t) * (1 - t) ** 2 * y[i] + t * (1 - t) ** 2 * h[i] * m[i] + t * t * (3 - 2 * t) * y[i + 1] + t * t * (t - 1) * h[i] * m[i + 1]
    return f


# ---------------------------------------------------------------- lignes directrices
# demi-largeur au plus fort (portes), hauteur de la ligne de caisse et de la ceinture, le long de la voiture
W = courbe((-3560, 846), (-3260, 882), (-2965, 904), (-2600, 912), (-2235, 906), (-1700, 899), (-1000, 897), (-400, 899),
           (0, 906), (365, 897), (640, 852), doux=False)
Z_CAISSE = courbe((640, 756), (400, 780), (0, 808), (-400, 829), (-1000, 850), (-1700, 868), (-2600, 893), (-3260, 915), (-3560, 925))
Z_CEINT = courbe((640, 806), (400, 832), (0, 868), (-470, 912), (-690, 934), (-1180, 949), (-1700, 961), (-2420, 980), (-2850, 996), (-3260, 1022), (-3560, 1032))
Y_CEINT = courbe((640, 755), (400, 792), (0, 806), (-470, 806), (-690, 802), (-1180, 802), (-1700, 803), (-2420, 804), (-2850, 806), (-3260, 795), (-3560, 740))

# colonnes de flanc : x par rangée R0..R5 ; None = sur le cercle du passage de roue
COL = ["a0", "a1", "a2", "a3", "a4", "a5", "a6", "a7", "a8", "a9", "a10", "a11", "a12", "a13", "a14", "a15", "a16", "a17", "a18"]
X_BAS = dict(a0=590, a1=None, a5=None, a6=-640, a7=-890, a8=-1170, a9=-1430, a10=-1690, a11=-1960, a12=None, a16=None, a17=-3215, a18=-3440)
X_CAISSE = dict(a0=610, a1=395, a2=190, a3=0, a4=-190, a5=-395, a6=-650, a7=-890, a8=-1170, a9=-1430, a10=-1690, a11=-1960,
                a12=-2225, a13=-2415, a14=-2600, a15=-2790, a16=-2990, a17=-3230, a18=-3440)
X_CEINT = dict(X_CAISSE, a0=600, a5=-440, a6=-690, a7=-915, a8=-1180, a12=-2210, a14=-2610, a15=-2840, a16=-3040, a17=-3240, a18=-3440)

# avant et arrière : colonnes 0..5 du milieu au coin -> (y, x de la pointe)
AVANT = [(0, 893), (175, 889), (345, 875), (505, 850), (645, 808), (762, 728)]
ARRIERE = [(0, -3742), (175, -3738), (345, -3726), (505, -3703), (645, -3662), (765, -3580)]
#            R0          R1          R2          R3          R4          R5      (z, recul par rapport à la pointe)
AV_RANG = [(196, 62), (252, 14), (412, 0), (650, 16), (738, 40), (776, 74)]
AR_RANG = [(262, 60), (345, 12), (520, 0), (806, 34), (926, 36), (1066, 24)]

# dessus : colonne de flanc -> 6 points du milieu (0) vers la ceinture (5 = R5) : (x, y, z)
def ligne_capot(x0, z0, y5, z5, dx=0):
    """capot : bombé léger, nervure sur la rangée 3, joint d'aile entre 4 et 5"""
    r = []
    for y, c, b in ((0, 0, 0), (190, .03, 0), (385, .13, 0), (560, .27, 7), (695, .55, 0)):
        r.append((x0 + dx * (y / 800) ** 2, y, z0 - (z0 - z5) * c + b))
    return r


def dessus():
    L = {}
    for c, x0, z0, dx in (("a0", 690, 817, -75), ("a1", 455, 858, -55), ("a2", 235, 888, -45), ("a3", 20, 913, -25), ("a4", -190, 933, -15), ("a5", -415, 951, -40)):
        L[c] = ligne_capot(x0, z0, Y_CEINT(X_CEINT[c]), float(Z_CEINT(X_CEINT[c])), dx)
    L["a6"] = [(-520, 0, 975), (-526, 200, 973), (-545, 400, 968), (-592, 585, 958), (-650, 716, 946)]
    L["a7"] = [(-770, 0, 1123), (-775, 185, 1121), (-794, 370, 1112), (-838, 548, 1092), (-878, 700, 1056)]
    L["a8"] = [(-1050, 0, 1279), (-1055, 175, 1277), (-1074, 345, 1267), (-1116, 512, 1246), (-1150, 655, 1212)]
    L["a9"] = [(-1330, 0, 1407), (-1335, 165, 1405), (-1352, 330, 1396), (-1390, 487, 1377), (-1425, 616, 1338)]
    L["a10"] = [(-1660, 0, 1452), (-1662, 162, 1450), (-1668, 325, 1441), (-1680, 482, 1421), (-1692, 600, 1378)]
    L["a11"] = [(-1950, 0, 1459), (-1950, 162, 1457), (-1950, 325, 1448), (-1950, 482, 1428), (-1950, 598, 1386)]
    L["a12"] = [(-2220, 0, 1444), (-2220, 162, 1442), (-2218, 325, 1433), (-2212, 480, 1413), (-2205, 598, 1371)]
    L["a13"] = [(-2475, 0, 1408), (-2472, 162, 1406), (-2462, 323, 1397), (-2440, 476, 1377), (-2415, 602, 1330)]
    L["a14"] = [(-2720, 0, 1345), (-2715, 162, 1343), (-2700, 323, 1334), (-2660, 474, 1313), (-2620, 620, 1250)]
    L["a15"] = [(-2965, 0, 1232), (-2960, 168, 1230), (-2944, 335, 1221), (-2905, 494, 1198), (-2838, 722, 1068)]
    L["a16"] = [(-3215, 0, 1092), (-3209, 178, 1090), (-3190, 356, 1084), (-3140, 535, 1070), (-3065, 738, 1030)]
    L["a17"] = [(-3400, 0, 1086), (-3397, 180, 1085), (-3384, 362, 1081), (-3350, 540, 1071), (-3300, 690, 1053)]
    L["a18"] = [(-3580, 0, 1090), (-3577, 178, 1089), (-3562, 352, 1086), (-3528, 520, 1078), (-3480, 655, 1064)]
    return L


VITRES = {("a6", 0): "pb", ("a7", 0): "pb", ("a8", 0): "pb", ("a13", 0): "lu", ("a14", 0): "lu", ("a15", 0): "lu"}


def cage():
    C = Cage()
    # ---- flancs
    RET = {0: 34, 1: 2, 2: 16, 3: 0, 4: 9}                   # retrait de chaque rangée sous la demi-largeur
    ZB = {0: 192, 1: 262, 2: 400, 3: 625}
    r_ctrl = R_ARCHE / 0.975                                   # la courbe lissée passe en dedans de ses points
    angles = np.linspace(-19, 199, 11)
    trou = {}
    for av, noms in ((True, ["a1", "a2", "a3", "a4", "a5"]), (False, ["a12", "a13", "a14", "a15", "a16"])):
        cles = [(noms[0], r) for r in range(4)] + [(n, 3) for n in noms[1:4]] + [(noms[4], r) for r in (3, 2, 1, 0)]
        for k, a in zip(cles, np.radians(angles)): trou[k] = ((0 if av else XAR), a)
    for c in COL:
        for r in range(6):
            n = f"{c}R{r}"
            if (c, r) in trou:
                x0, a = trou[(c, r)]
                for suf, R, dy in (("", r_ctrl + 42, 0), ("b", r_ctrl + 9, 9), ("c", r_ctrl, 7), ("d", r_ctrl - 1, -46)):
                    x, z = x0 + R * np.cos(a), WR + R * np.sin(a)
                    y = float(W(x)) - np.interp(z, [190, 262, 400, 625, 800], [26, 6, 6, 0, 4]) + dy
                    C.v(n + suf, (x, y, z))
                continue
            if r <= 3 and c in ("a2", "a3", "a4", "a13", "a14", "a15"): continue
            if r <= 3:
                x = X_BAS[c]; z = ZB[r]
                if c == "a0": x, z = (610, 604, 598, 592)[r], (196, 256, 410, 668)[r]
                if c == "a17": z = (222, 300, 455, 700)[r]
                if c == "a18": z = (246, 330, 505, 792)[r]
                ret = RET[r] + (12 if r == 2 and c in ("a7", "a8", "a9", "a10", "a11") else 0)
                C.v(n, (x, float(W(x)) - ret, z))
            elif r == 4:
                x = X_CAISSE[c]; C.v(n, (x, float(W(x)) - RET[4], float(Z_CAISSE(x))))
            else:
                x = X_CEINT[c]; C.v(n, (x, float(Y_CEINT(x)), float(Z_CEINT(x))))
    # ---- boucliers
    for nom, P, RG, s in (("f", AVANT, AV_RANG, -1), ("r", ARRIERE, AR_RANG, 1)):
        for i, (y, x) in enumerate(P):
            for r, (z, rec) in enumerate(RG):
                k = i / 5
                dz = {2: 14, 3: -34 + 62 * k, 4: 12 * k ** 2, 5: 22 * k ** 2}.get(r, 0) if nom == "f" else {4: -4, 5: -14, 3: -14}.get(r, 0) * k ** 2
                C.v(f"{nom}{i}R{r}", (x + s * rec * (1 - .25 * k), y - rec * .30 * k ** 2, z + dz))
    # ---- retour sous la caisse
    bas = [f"f{i}" for i in range(6)] + COL + [f"r{i}" for i in range(5, -1, -1)]
    for c in bas:
        if c in ("a2", "a3", "a4", "a13", "a14", "a15"): continue
        p = C.pts[C.noms[c + "R0"]].copy()
        cx, cy = np.clip(p[0], -3300, 500), p[1]
        if c[0] == "a": p[1] -= 110
        else: p[0] += np.sign(cx - p[0]) * 110; p[1] *= .9
        p[2] -= 6
        C.v(c + "S", p)
    # ---- dessus
    D = dessus()
    for c in COL:
        for t in range(5): C.v(f"{c}T{t}", D[c][t])
        C.noms[f"{c}T5"] = C.noms[f"{c}R5"]
    for i in range(6):
        C.noms[f"f_T{i}"] = C.noms[f"f{i}R5"]; C.noms[f"r_T{i}"] = C.noms[f"r{i}R5"]
    # faces de la bande (vues de l'extérieur, sens direct)
    for a, b in zip(bas[:-1], bas[1:]):
        for r in range(5):
            q = [f"{a}R{r}", f"{b}R{r}", f"{b}R{r+1}", f"{a}R{r+1}"]
            if not all(n in C.noms for n in q): continue
            dans = all((n[:-2], int(n[-1])) in trou for n in q)
            if dans: continue
            tag = "tole"
            if a[0] == "f" and b[0] == "f":
                i = int(a[1])
                if r == 1 and i <= 3: tag = "prise"
                if r == 3 and i <= 2: tag = "calandre"
            if r == 3 and (a in ("f3", "f4", "f5")): tag = "phare"
            if r == 3 and (b in ("r3", "r4", "r5")) or (r == 3 and a == "r3"): tag = "feu"
            if r == 0 and a[0] == "r" and int(a[1]) <= 4: tag = "diffuseur"
            C.f([q[0], q[1], q[2], q[3]] if True else q, tag)
        if a + "S" in C.noms and b + "S" in C.noms:
            C.f([a + "S", b + "S", b + "R0", a + "R0"], "tole")
    # lèvres des passages de roue
    for noms in (["a1", "a2", "a3", "a4", "a5"], ["a12", "a13", "a14", "a15", "a16"]):
        cles = [f"{noms[0]}R{r}" for r in range(4)] + [f"{n}R3" for n in noms[1:4]] + [f"{noms[4]}R{r}" for r in (3, 2, 1, 0)]
        for a, b in zip(cles[:-1], cles[1:]):
            for s0, s1 in (("", "b"), ("b", "c"), ("c", "d")): C.f([a + s0, a + s1, b + s1, b + s0], "tole")
            C.net(a + "b", b + "b", 1.4); C.net(a + "c", b + "c", 2.5)
    # faces du dessus
    st = ["f_"] + COL + ["r_"]
    for a, b in zip(st[:-1], st[1:]):
        for t in range(5):
            tag = "tole"
            if t <= 2: tag = VITRES.get((a, 0), "tole")
            if t == 4 and a in ("a6", "a7", "a8", "a9", "a10", "a11", "a12", "a13", "a14"): tag = "vl"
            C.f([f"{a}T{t}", f"{a}T{t+1}", f"{b}T{t+1}", f"{b}T{t}"], tag)
    # ---- arêtes marquées
    def chaine(noms, s):
        for a, b in zip(noms[:-1], noms[1:]): C.net(a, b, s)
    chaine([f"{c}R4" for c in ["f3", "f4", "f5"] + COL + ["r5", "r4", "r3"]], 2.2)      # ligne de caisse
    chaine([f"{c}T3" for c in ("f_", "a0", "a1", "a2", "a3", "a4")], 1.3)                       # nervure de capot
    chaine([f"{c}R5" for c in COL[5:17]], 1.5)                                                     # ceinture
    chaine([f"r{i}R5" for i in range(6)], 1.6)                                                   # becquet
    chaine([f"f{i}R5" for i in range(6)], 1.0)
    chaine([f"{c}R1" for c in ("a5", "a6", "a7", "a8", "a9", "a10", "a11", "a12")], 1.2)      # bas de caisse
    chaine([f"{c}R0" for c in bas if c + "S" in C.noms], 1.5)
    # contour net de chaque zone (vitrages, calandre, optiques)
    vu = {}
    for f, t in zip(C.faces, C.tags):
        for i in range(4):
            vu.setdefault(tuple(sorted((f[i], f[(i + 1) % 4]))), []).append(t)
    for (i, j), t in vu.items():
        if len(t) == 2 and t[0] != t[1]: C.nets[(i, j)] = 9
    return C


def construire(niv=NIVEAUX):
    P, F, tags, nets = cage().symetrique()
    for _ in range(niv): P, F, tags, nets = catmull_clark(P, F, tags, nets)
    return P, F, np.array(tags)


# ================================================================ détails posés sur la surface
class Surface:
    """surface lissée complète, pour y projeter des tracés : cote maximale de la peau le long d'un axe"""
    def __init__(self, P, T):
        self.P, self.T, self.N = P, T, normales(P, T)

    def poser(self, uv, axe, sens=1, h=0.0):
        """uv : points dans le plan perpendiculaire à l'axe (0 : (y,z), 1 : (x,z), 2 : (x,y)) -> points sur la peau, normales"""
        a, b = [(1, 2), (0, 2), (0, 1)][axe]
        A = self.P[self.T]; n = np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
        ok = n[:, axe] * sens > .08
        A, T = A[ok], self.T[ok]; X, nn = [], []
        u0, v0, u1, v1, u2, v2 = A[:, 0, a], A[:, 0, b], A[:, 1, a], A[:, 1, b], A[:, 2, a], A[:, 2, b]
        det = (v1 - v2) * (u0 - u2) + (u2 - u1) * (v0 - v2)
        for u, v in np.asarray(uv, float):
            l0 = ((v1 - v2) * (u - u2) + (u2 - u1) * (v - v2)) / det; l1 = ((v2 - v0) * (u - u2) + (u0 - u2) * (v - v2)) / det; l2 = 1 - l0 - l1
            i = np.nonzero((l0 > -1e-3) & (l1 > -1e-3) & (l2 > -1e-3))[0]
            if not len(i): continue
            w = l0[i] * A[i, 0, axe] + l1[i] * A[i, 1, axe] + l2[i] * A[i, 2, axe]; j = i[np.argmax(w * sens)]
            L = np.array([l0[j], l1[j], l2[j]]); N = L @ self.N[T[j]]; N /= np.linalg.norm(N)
            X.append(L @ A[j] + N * h); nn.append(N)
        return np.array(X), np.array(nn)


def tracer(pts, pas=25, ferme=False):
    """courbe douce (Catmull-Rom) passant par les points, rééchantillonnée"""
    p = np.asarray(pts, float); q = np.vstack([p[-1], p, p[:2]]) if ferme else np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); r = []
    for i in range(1, len(q) - 2):
        n = max(1, int(np.linalg.norm(q[i + 1] - q[i]) / pas))
        for k in range(n):
            t = k / n; r.append(.5 * (2 * q[i] + (q[i + 1] - q[i - 1]) * t + (2 * q[i - 1] - 5 * q[i] + 4 * q[i + 1] - q[i + 2]) * t * t + (3 * q[i] - q[i - 1] - 3 * q[i + 1] + q[i + 2]) * t ** 3))
    return np.array(r + ([] if ferme else [p[-1]]))


def ruban(X, N, l, ferme=False, h=0.0):
    """bande de largeur l couchée sur la peau le long des points X (normales N)"""
    t = np.roll(X, -1, 0) - np.roll(X, 1, 0) if ferme else np.gradient(X, axis=0)
    c = np.cross(N, t); c /= np.maximum(np.linalg.norm(c, axis=1, keepdims=True), 1e-9)
    n = len(X); P = np.vstack([X - c * l / 2, X + c * l / 2]) + np.vstack([N, N]) * h; T = []
    for i in range(n if ferme else n - 1):
        j = (i + 1) % n; T += [[i, j, n + j], [i, n + j, n + i]]
    return P, np.array(T)


def boucles(P, T):
    """bords d'une région, sous forme de listes de sommets chaînés"""
    suiv = dict(bord(T)); B = []
    while suiv:
        a = next(iter(suiv)); l = []
        while a in suiv: l.append(a); a = suiv.pop(a)
        B.append(l)
    return B


def arc(cx, cz, r, a0, a1, n=16):
    a = np.radians(np.linspace(a0, a1, n)); return [(cx + r * np.cos(t), cz + r * np.sin(t)) for t in a]


def details(S, regions):
    """joints d'ouvrants, garnitures, optiques, calandre, plaques, rétroviseurs, poignées"""
    J, deux = [], []
    cote = lambda pts, l=4.5, **k: deux.append(ruban(*S.poser(tracer(pts, **k), 1, 1), l, k.get("ferme", False), 1.2))
    # portes : bord avant, bas, montant central, bord arrière qui contourne le passage de roue
    cote([(-712, 925), (-672, 860), (-640, 740), (-622, 560), (-622, 400), (-634, 270)])
    cote([(-634, 270), (-900, 258), (-1300, 258), (-1700, 258), (-2160, 264)])
    cote([(-1738, 1392), (-1738, 1200), (-1738, 960), (-1732, 700), (-1728, 450), (-1728, 258)])
    cote([(-2752, 990), (-2715, 930), (-2650, 860), (-2560, 782)] + arc(XAR, WR, 446, 80, 12, 10) + [(-2158, 330), (-2160, 264)])
    cote([(-3105, 880), (-2960, 880), (-2945, 865), (-2945, 745), (-2960, 730), (-3105, 730), (-3120, 745), (-3120, 865)], l=4, pas=12, ferme=True)      # trappe
    cote([(505, 672), (440, 640), (330, 560)]); cote([(-3420, 800), (-3260, 720), (-3040, 610), (-2972, 520)])                                       # boucliers
    X, N = S.poser(tracer([(-560, 742), (-400, 757), (0, 764), (400, 752), (610, 722), (700, 640), (752, 500), (782, 300), (792, 0)]), 2); deux.append(ruban(X, N, 4.5, False, 1.2))   # capot
    X, N = S.poser(tracer([(-560, 742), (-520, 590), (-480, 400), (-458, 200), (-452, 0)]), 2); deux.append(ruban(X, N, 5, False, 1.2))
    X, N = S.poser(tracer([(-3262, 0), (-3252, 200), (-3222, 400), (-3180, 560), (-3190, 655), (-3300, 690), (-3480, 672), (-3580, 640)]), 2); deux.append(ruban(X, N, 4.5, False, 1.2))   # malle
    X, N = S.poser(tracer([(632, 1040), (628, 930), (612, 790), (585, 640), (545, 590), (400, 575), (0, 570)]), 0, -1); deux.append(ruban(X, N, 4.5, False, 1.2))
    joints = reunir(*deux, *[miroir(m) for m in deux])
    # entourage chromé des vitres latérales, joints noirs du pare-brise et de la lunette, montant central
    garn, noir = [], []
    for r, l, dest in (("vl", 13, garn), ("pb", 26, noir), ("lu", 26, noir)):
        P, T = regions[r]; N = normales(P, T)
        for b in boucles(P, T): dest.append(ruban(P[b], N[b], l, True, 1.6 if r == "vl" else 1.0))
    for r in ("phare", "feu"):                                                  # filet autour des optiques : leur contour reste net devant la mécanique
        P, T = regions[r]; N = normales(P, T)
        for b in boucles(P, T): garn.append(ruban(P[b], N[b], 7, True, 1.4))
    m = ruban(*S.poser([(-1738, z) for z in np.linspace(966, 1382, 16)], 1), 96, False, .8); noir += [m, miroir(m)]
    m = ruban(*S.poser([(-2712 + (z - 990) * .06, z) for z in np.linspace(990, 1178, 10)], 1), 42, False, .8); noir += [m, miroir(m)]
    # optiques : fond en creux, signature lumineuse, modules
    fond, led, feu_led = [], [], []
    for r, dest, d in (("phare", led, 58), ("feu", feu_led, 40)):
        P, T = regions[r]; N = normales(P, T); fond.append(enfoncer(P, T, N, d))
        for b in boucles(P, T):
            X, NN = P[b], N[b]; z0, z1 = X[:, 2].min(), X[:, 2].max(); Y = np.abs(X[:, 1])
            haut = r == "feu"
            y = np.linspace(Y.min() + 18, Y.max() - 1, 14)
            c = X.mean(0); sg = np.sign(c[1])
            # ligne lumineuse parallèle au bord (bas des projecteurs, haut des feux)
            idx = np.array(b); k = int(np.argmin(Y)); X = np.roll(X, -k, 0); NN = np.roll(NN, -k, 0)
            zc = np.array([(X[np.argsort(np.abs(np.linalg.norm(X[:, :2] - p[:2], axis=1) - 0) + (np.abs(X[:, 2] - p[2]) < 25) * 1e4)[0], 2] + p[2]) / 2 for p in X])
            sel = (X[:, 2] > zc) if haut else (X[:, 2] < zc)
            L = X[sel]; M = NN[sel]; o = np.argsort(L[:, 0] * (-1 if haut else 1) - np.abs(L[:, 1])); L, M = L[o], M[o]
            L = L - M * 14; L[:, 2] += -16 if haut else 19
            for _ in range(3): L[1:-1] = (L[:-2] + 2 * L[1:-1] + L[2:]) / 4
            dest.append(tube(L[1:-1], 6 if haut else 7.5, 6))
            if not haut:
                for yy in (560, 640, 718):
                    q, nq = S.poser([(sg * yy, 712)], 0, 1)
                    if len(q): dest.append(boite(q[0] - np.array([36, 0, -2]), (12, 48, 32)))
    Pf = regions["feu"][0]; yb = np.abs(Pf[np.abs(Pf[:, 2] - 893) < 30][:, 1]).min() + 4                          # le bandeau s'arrête au bord intérieur des feux
    X, N = S.poser([(y, 893) for y in np.linspace(-yb, yb, 40)], 0, -1); feu_led.append(ruban(X, N, 11, False, 1.5))
    X, N = S.poser([(y, 893) for y in np.linspace(-yb, yb, 40)], 0, -1); fond.append(ruban(X, N, 34, False, .6))
    # calandre et prise d'air : fond ajouré sombre en retrait, barrettes claires
    gr, barres = [], []
    for r, d in (("calandre", 34), ("prise", 45), ("diffuseur", 4)):
        P, T = regions[r]; gr.append(enfoncer(P, T, normales(P, T), d))
    for z, ym in ((652, 500), (684, 520), (716, 520)):
        X, N = S.poser([(y, z - 34 * 0 + (abs(y) / 500) ** 2 * (752 - z) * .12) for y in np.linspace(-ym, ym, 41)], 0, 1); barres.append(tube(X - N * 13, 4.2, 6))
    for z in (300, 345):
        X, N = S.poser([(y, z) for y in np.linspace(-600, 600, 41)], 0, 1); barres.append(tube(X - N * 22, 4, 6))
    # plaques vierges
    pl = []
    for z, s in ((492, 1), (690, -1)):
        q, n = S.poser([(0, z)], 0, s); pl.append(boite(q[0] + [s * 5, 0, 0], (9, 520, 112), 3))
    # rétroviseurs tenus à la porte, poignées affleurantes
    retro = bloc((np.array([0, 0, 0]), (62, 118, 62)), lambda u, v, w: (u * (1 - .22 * v) - .2 * v, v, w * (1 - .16 * v) + .1 * v), (2, 2, 2))
    P, T = retro; retro = (P + [-778, 985, 1028], T)
    q, _ = S.poser([(-772, 912)], 1); pied = tube([q[0] - [0, 12, 4], q[0] + [2, 22, 22], [-782, 925, 1002]], [30, 24, 26], 10)
    glace = boite((-836, 990, 1032), (5, 176, 92), 2)
    poig = []
    for x in (-1560, -2480):
        X, N = S.poser([(x + t, 822 + t * -.012) for t in np.linspace(-100, 100, 9)], 1)
        poig.append(tube(X + N * (6 + 9 * np.sin(np.linspace(0, np.pi, 9)))[:, None], [5, 8, 9, 9, 9, 9, 9, 8, 5], 8))
    ext = [retro, pied] + poig
    # essuie-glaces au repos en bas du pare-brise : bras, balai, axe
    es = []
    for p0, b0, b1 in (((-508, -210), (-556, -330), (-566, 285)), ((-520, 330), (-560, 205), (-628, 560))):
        L = np.array([b0, b1], float); X, N = S.poser([L[0] + (L[1] - L[0]) * t for t in np.linspace(0, 1, 14)], 2)
        es += [tube(X + N * 7, 4.5, 6), tube(X[2:-2] + N[2:-2] * 14, 3, 6)]
        q, n = S.poser([p0], 2); m = (X[7] + N[7] * 18); es += [tube([q[0] + n[0] * 16, (q[0] + m) / 2 + [0, 0, 22], m], [9, 7, 4.5], 8), tube([q[0] - [0, 0, 25], q[0] + n[0] * 22], 13, 12)]
    return dict(joints=joints, garniture=reunir(*garn), noir=reunir(*noir), fond=reunir(*fond), led=reunir(*led), feu_led=reunir(*feu_led),
                grille=reunir(*gr), barres=reunir(*barres), plaques=reunir(*pl), retro=reunir(*ext, *[miroir(m) for m in ext]), glace=reunir(glace, miroir(glace)), essuie=reunir(*es))


NOMS = dict(tole="caisse_tole : tôle lissée", pb="", lu="", vl="", phare="", feu="")


def main():
    P, F, tags = construire()
    T = triangles(P, F); S = Surface(P, T)
    regions = {t: compact(P, triangles(P, F[tags == t])) for t in sorted(set(tags))}
    D = details(S, regions)
    M = dict(caisse_tole=regions["tole"], caisse_vitres=reunir(regions["pb"], regions["lu"], regions["vl"]),
             caisse_phares=regions["phare"], caisse_feux=regions["feu"], **{"caisse_" + k: v for k, v in D.items()})
    coul = dict(caisse_tole="tole", caisse_vitres="vitre", caisse_phares="verre", caisse_feux="verre", caisse_joints="noir", caisse_garniture="alu", caisse_noir="noir",
                caisse_fond="noir", caisse_led="led", caisse_feu_led="rouge", caisse_grille="noir", caisse_barres="alu", caisse_plaques="clair", caisse_retro="tole", caisse_glace="alu", caisse_essuie="noir")
    sortie(M, "vehicule_carrosserie.scad", "carrosserie.py", coul)
    print({k: len(v[1]) for k, v in M.items()}, P.min(0), P.max(0))


if __name__ == "__main__":
    main()
