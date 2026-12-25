#!/usr/bin/env python3
"""Roues, freins, sièges et habitacle de la berline de l'accueil, calculés avec les outils de maillage.py.

    python3 outils/equipement.py            # écrit scad/vehicule_equipement.scad
    python3 outils/equipement.py --stl DIR  # écrit aussi des STL de contrôle
Repère de common.scad (mm)."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import *

WR, XAR, YR = 316, -2600, 760
rad = np.radians


def quatre(M):
    """pièce dessinée autour de l'axe de roue (Z local vers l'extérieur) -> les quatre roues"""
    P, T = M; g = np.stack([P[:, 0], P[:, 2] + YR, WR - P[:, 1]], 1); R = []
    for x in (0, XAR):
        G = (g + [x, 0, 0], T); R += [G, miroir(G)]
    return reunir(*R)


# ---------------------------------------------------------------- roues
def pneu():
    """225/45 R18 : quatre rainures circulaires, pavés d'épaule, flanc lisse avec cordon de protection"""
    Re, L = 330, 112
    p = [(231, 92), (238, 102), (254, 108.5), (272, 112.2), (290, 110.5), (306, 105), (319, 96)]     # flanc
    b = [(326, 86), (328, 76), (328.6, 64)]                                                                                           # épaule
    r = [(328.8, 60), (320, 59), (320, 49), (329.4, 48), (330, 24), (321, 23), (321, 12), (330, 11)]                                  # rainures
    d = p + b + r; prof = d + [(a, -z) for a, z in d[::-1]]
    pas = 48; n = pas * 4; P, T = revolution(prof, n); m = len(prof); k = len(p + b)
    # 48 pavés d'épaule séparés par des rainures étroites (4 mm, flancs droits) ouvertes vers l'extérieur ; flanc et bande restent lisses
    creux = np.array([0, 0.08, 0.70, 0.78])                                                    # degrés : bord, fond, fond, bord
    a = rad(np.concatenate([q * 360 / pas + creux for q in range(pas)])); rr = np.array([q[0] for q in prof], float)
    for i in range(n):
        for j in range(m):
            jj = min(j, m - 1 - j); r_ = min(rr[j], 322.5) if i % 4 in (1, 2) and k - 3 <= jj <= k else rr[j]
            P[i * m + j, :2] = r_ * np.cos(a[i]), r_ * np.sin(a[i])
    return bien((P, T))


def prisme(sections):
    """bras à section rectangulaire (4 points par section), fermé"""
    m = len(sections); P = np.vstack(sections); T = []
    for i in range(m - 1):
        for j in range(4):
            a, b = i * 4 + j, i * 4 + (j + 1) % 4; T += [[a, b, b + 4], [a, b + 4, a + 4]]
    T += [[0, 2, 1], [0, 3, 2], [m * 4 - 4, m * 4 - 3, m * 4 - 2], [m * 4 - 4, m * 4 - 2, m * 4 - 1]]
    return P, np.array(T)


def tourner(M, a):
    P, T = M; c, s = np.cos(rad(a)), np.sin(rad(a)); return P @ np.array([[c, s, 0], [-s, c, 0], [0, 0, 1]]), T


def bien(M):
    """oriente un solide fermé vers l'extérieur (volume positif)"""
    P, T = M; v = np.einsum("ij,ij->i", P[T[:, 0]], np.cross(P[T[:, 1]], P[T[:, 2]])).sum(); return (P, T if v > 0 else T[:, ::-1])


def jante():
    fut = bien(revolution([(214, 82), (206, 70), (203, 10), (205, -60), (222, -92), (232, -96), (232, -90), (212, -58), (210, 10), (212, 66), (222, 90)], 72))
    pieces = [bien(revolution([(232, 104), (226, 106), (220, 101), (212, 82), (222, 88), (232, 96)], 96))]                   # rebord poli
    bras = []
    for s in (-1, 1):                                             # cinq paires de bras fins, plus larges au moyeu
        S = []
        for t in np.linspace(0, 1, 7):
            r = 44 + (216 - 44) * t; a = s * (7 + 8.5 * t ** 1.2); l = 11.5 - 3.5 * t + 3 * max(0, t - .8) * 5
            zf = 74 + 20 * t ** 1.4; e = 34 - 12 * t
            o = np.array([np.cos(rad(a)), np.sin(rad(a))]); n = np.array([-o[1], o[0]])
            S.append(np.array([[*(o * r + n * l * .72), zf], [*(o * r + n * l), zf - e], [*(o * r - n * l), zf - e], [*(o * r - n * l * .72), zf]]))
        bras.append(bien(prisme(S)))
    for k in range(5): pieces += [tourner(b, 72 * k + 18) for b in bras]
    pieces.append(bien(revolution([(0, 82), (28, 81), (31, 78), (33, 74), (60, 74), (66, 66), (66, 36), (0, 36)], 48)))
    for k in range(5):
        P, T = bien(revolution([(0, 80), (7, 80), (8.5, 78), (8.5, 70), (0, 70)], 10)); a = rad(72 * k + 54); pieces.append((P + [48 * np.cos(a), 48 * np.sin(a), 0], T))
    return reunir(*pieces), fut


def disque():
    D = bien(revolution([(82, 20), (158, 20), (158, 10), (150, 10), (150, 6), (158, 6), (158, -6), (82, -6), (82, 0), (78, 34), (0, 34), (0, 28), (70, 28), (74, 0)], 72))
    trous = []
    for k in range(24):
        for i, r in enumerate((100, 118, 138)):
            a = rad(15 * k + 5 * i); b = np.arange(6) * np.pi / 3; P = np.stack([r * np.cos(a) + 4.5 * np.cos(b), r * np.sin(a) + 4.5 * np.sin(b), 0 * b + 20.6], 1); trous.append((P, np.array([[0, t, t + 1] for t in range(1, 5)])))
    return quatre(reunir(D)), quatre(reunir(*trous))


def etrier():
    S = []
    for a in np.linspace(118, 186, 9):
        o = np.array([np.cos(rad(a)), np.sin(rad(a))]); b = 0 if 120 < a < 184 else 6
        S.append(np.array([[*(o * (172 - b)), 46 - b], [*(o * (172 - b)), -34 + b], [*(o * (104 + b)), -34 + b], [*(o * (104 + b)), 46 - b]]))
    corps = bien(prisme(S)); p = []
    for a in (138, 166):
        P, T = bien(revolution([(0, 52), (17, 52), (21, 48), (21, 40), (0, 40)], 20)); p.append((P + [132 * np.cos(rad(a)), 132 * np.sin(rad(a)), 0], T))
    return quatre(reunir(corps, *p))


# ---------------------------------------------------------------- sièges
def coussin(us, vs, ws, forme, niv=1):
    """coussin lissé, renvoie (tissu, similicuir) : la partie centrale du dessus est en tissu"""
    P, F, C = grille_boite(us, vs, ws); Q = np.array([forme(*p) for p in P])
    m = Q; t = np.where((C[:, 0] == 2) & (np.abs([(vs[int(c[2])] + vs[int(c[2]) + 1]) / 2 if c[0] == 2 else 9 for c in C]) < .6), "tissu", "cuir")
    N = {}; t = list(t)
    for _ in range(niv): Q, F, t, N = catmull_clark(Q, F, t, N)
    F = F if np.einsum('ij,ij->i', Q[F[:, 0]], np.cross(Q[F[:, 1]], Q[F[:, 2]]) + np.cross(Q[F[:, 2]], Q[F[:, 3]])).sum() > 0 else F[:, ::-1]   # le dossier échange deux axes : on le retourne vers l'extérieur
    t = np.array(t); return [compact(Q, triangles(Q, F[t == k])) for k in ("tissu", "cuir")]


V = [-1, -.93, -.70, -.62, -.54, -.27, 0, .27, .54, .62, .70, .93, 1]


def assise(l, L=265, creux=(-.45, .1, .6)):
    us = sorted([-1, -.9, -.7, .8, .93, 1] + [c + d for c in creux for d in (-.05, 0, .05)])
    def f(u, v, w):
        a = abs(v); z = 62 * w
        if w > 0:
            z += 46 * np.clip((a - .62) / .14, 0, 1) * (1 - .5 * max(0, u)) - (15 if abs(a - .62) < .02 else 0) + 14 * u
            if a < .6 and any(abs(u - c) < .01 for c in creux): z -= 13
            z -= 16 * (abs(u) > .95) + 18 * (a > .97)
        else: z += 10 * u
        return (L * u * (1 - .06 * (a > .97)), l / 2 * v * (1 + .03 * (w > 0)), z)
    return us, V, [-1, 0, 1], f


def dossier(l, H=315, bour=52):
    creux = (-.5, -.1, .3)
    us = sorted([-1, -.93, .55, .78, .94, 1] + [c + d for c in creux for d in (-.04, 0, .04)])
    def f(u, v, w):                                                    # u vers le haut, w vers l'avant
        a = abs(v); t = 52 * w; e = 1 - .20 * np.clip((u - .1) / .9, 0, 1) ** 2
        if w > 0:
            t += bour * np.clip((a - .62) / .14, 0, 1) * np.clip(1.1 - .75 * max(0, u), 0, 1) - (14 if abs(a - .62) < .02 else 0) + 16 * np.exp(-((u + .45) / .3) ** 2)
            if a < .6 and any(abs(u - c) < .01 for c in creux): t -= 12
            t -= 20 * (abs(u) > .97) + 16 * (a > .97)
        return (t, l / 2 * v * e, H * u - 26 * (u > .97) * a ** 3)
    return us, V, [-1, 0, 1], f


def placer(M, p, a=0):
    P, T = M; c, s = np.cos(rad(a)), np.sin(rad(a)); return P @ np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]]) + p, T


def appui(l=250, h=165):
    def f(u, v, w): return (46 * u - 10 * w * w + (8 if u > 0 else 0), l / 2 * v * (1 - .10 * w), h / 2 * w)
    M = bloc((np.zeros(3), np.ones(3)), f, (2, 4, 3))
    return M, [tube([[-6, s * 52, -h / 2 + 12], [-6, s * 52, -h / 2 - 90]], 6, 8) for s in (-1, 1)]


def sieges():
    tissu, cuir, metal, fil = [], [], [], []
    def siege(x, y, l, L, z0, incl, H, hz, tetes, bour=52, xd=-255):
        for (g, M) in zip((tissu, cuir), coussin(*assise(l, L))): g.append(placer(M, (x, y, z0)))
        base = np.array([x + xd, y, z0 + 20])
        R = lambda M: placer(placer(M, (0, 0, H + 10)), base, -incl)
        for (g, M) in zip((tissu, cuir), coussin(*dossier(l * .97, H, bour))): g.append(R(M))
        for ty in tetes:
            M, t = appui(); cuir.append(R((M[0] + [-8, ty, H + hz], M[1]))); metal.extend(R((P + [-8, ty, H + hz], T)) for P, T in t)
        # surpiqûres claires le long des bourrelets
        for s in (-1, 1):
            q = np.array([[52 + 5, s * .665 * l * .97 / 2 * (1 - .20 * np.clip((u - .1) / .9, 0, 1) ** 2), H * u] for u in np.linspace(-.8, .72, 14)]); fil.append(R(tube(q, 1.8, 4)))
            q = np.array([[L * u, s * .665 * l / 2 * 1.03, 62 + 6 + 14 * u] for u in np.linspace(-.78, .84, 12)]); fil.append(placer(tube(q, 1.8, 4), (x, y, z0)))
    for y in (-365, 365):
        siege(-1640, y, 530, 262, 452, 17, 310, 118, (0,))
        for s in (-1, 1): metal.append(boite((-1650, y + s * 190, 330), (520, 34, 30), 4))          # glissières
        cuir.append(boite((-1650, y, 372), (440, 400, 60), 12))
    siege(-2425, 0, 1230, 250, 448, 23, 280, 72, (-370, 0, 370), 22, -240)
    return tissu, cuir, metal, fil


def contre_portes():
    """garnitures de portes : peau simple tournée vers l'intérieur. Vue de dehors, la porte la plus proche ne cache donc rien ;
    celle du côté opposé montre accoudoir, insert en tissu, haut-parleur et bac."""
    import carrosserie as ca
    P, F, _ = ca.construire(); S = ca.Surface(P, triangles(P, F)); tissu, dur, metal = [], [], []
    for x0, x1, coupe in ((-745, -1690, 0), (-1775, -2560, 1)):
        nx, nz = 30, 26; G = np.zeros((nx, nz, 3)); tag = {}
        for i, a in enumerate(np.linspace(0, 1, nx)):
            for j, c in enumerate(np.linspace(0, 1, nz)):
                z = 300 + 625 * c; x = x0 + (x1 - x0) * a
                if coupe: x = max(x, XAR + np.sqrt(max(0, 455 ** 2 - (z - WR) ** 2))) if z < 770 else x           # contourne le passage de roue
                q, _ = S.poser([(x, z)], 1); y = min(q[0, 1] if len(q) else 890, 895) - 62
                acc = np.exp(-((z - 690 - 30 * (1 - a)) / 38) ** 4) * np.clip(a / .12, 0, 1) * np.clip((1 - a) / .06, 0, 1)
                y -= 62 * acc + 16 * np.exp(-((z - 905) / 30) ** 2) + 26 * np.exp(-((z - 385) / 60) ** 4) * np.clip((a - .1) / .08, 0, 1) * np.clip((.9 - a) / .06, 0, 1)
                G[i, j] = (x, y, z)
        ins = lambda i, j: 3 <= i < nx - 4 and 18 <= j < 22
        Q = G.reshape(-1, 3)
        for quoi, dest in ((True, tissu), (False, dur)):
            f = [[i * nz + j, i * nz + j + 1, (i + 1) * nz + j + 1, (i + 1) * nz + j] for i in range(nx - 1) for j in range(nz - 1) if ins(i, j) == quoi]
            T = triangles(Q, np.array(f)); n = normales(Q, T); T = T if n[T[0, 0], 1] < 0 else T[:, ::-1]
            M = compact(Q, T); dest += [M, miroir(M)]
        xm = x0 + (x1 - x0) * .16                                                                       # commande d'ouverture et bague de haut-parleur
        c = G[int(nx * .17), 21]; M = (np.array([[c[0] + dx, c[1] - 7, c[2] + dz] for dx, dz in ((-55, -11), (55, -7), (55, 9), (-55, 11))]), np.array([[0, 1, 2], [0, 2, 3]]))
        metal += [M, miroir(M)]
    return tissu, dur, metal


# ---------------------------------------------------------------- planche de bord, console, volant, garnitures
def habitacle():
    dur, ecran, deco, cuir, tapis, aff = [], [], [], [], [], []
    # planche de bord : profil doux, casquette devant le conducteur, retombée vers les genoux
    vs = [-1, -.97, -.75, -.5, -.25, -.08, .08, .25, .38, .52, .66, .8, .97, 1]
    us = [-1, -.8, -.3, .3, .8, 1]; ws = [-1, -.5, .1, .6, 1]
    def f(u, v, w):
        y = 690 * v; cas = np.exp(-((v - .53) / .2) ** 4) if v > 0 else 0
        z = 830 + 105 * w + (30 * cas if w > .9 and u < .5 else 0) - 26 * (w > .9) * (abs(u) > .9) - 10 * v * v * (w > 0)
        x = -865 + 190 * u - (u < 0) * (40 * (1 - abs(w - .1)) - 26 * cas * (w > .5)) + (55 * (w < 0) * -w * (u < 0)) - 40 * v * v * (u > 0) - (u > 0) * (w < 0) * 130 * -w - (u > .9) * (w > .9) * 30
        return (x, y * (1 - .03 * (abs(u) > .9)), z)
    P, F, _ = grille_boite(us, vs, ws); P = np.array([f(*p) for p in P]); t, N = ["x"] * len(F), {}
    for _ in range(1): P, F, t, N = catmull_clark(P, F, t, N)
    dur.append((P, triangles(P, F)))
    A1, A2 = 8, 14                    # écrans tournés vers le conducteur et légèrement vers le plafond (angle positif), jamais vers le sol
    assert min(A1, A2) >= 0
    def dalle(c, l, h, e, a, r=6):
        M = boite((0, 0, 0), (e, l, h), r); return placer(M, c, a)
    ecran += [dalle((-1075, 20, 948), 330, 190, 14, A1), dalle((-1052, 366, 930), 300, 120, 12, A2)]
    # affichages : cadrans et tuiles clairs à la surface des dalles
    def sur(c, a, y, z, ly, lz): return placer(boite((-8.2, y, z), (1.6, ly, lz)), c, a)
    for y, z, ly, lz in ((-105, 35, 92, 86), (-3, 35, 92, 86), (105, 35, 104, 86), (-55, -56, 192, 62), (105, -56, 104, 62)): aff.append(sur((-1075, 20, 948), A1, y, z, ly, lz))
    for y in (-88, 88):
        q = [[-8, y + 44 * np.cos(t), 44 * np.sin(t)] for t in np.linspace(-.7, 3.84, 22)]; aff.append(placer(tube(q, 3, 5), (-1052, 366, 930), A2))
    aff.append(sur((-1052, 366, 930), A2, 0, 0, 60, 74))
    for y in (-600, -190, 190 + 40, 610):                                                    # aérateurs
        for k in range(4): deco.append(boite((-1062 + 14 * (abs(y) > 500), y, 838 + 13 * k), (10, 120, 4)))
    q = np.array([[-1082 + 18 * (abs(v)) ** 3, 640 * v, 818] for v in np.linspace(-1, 1, 24)]); deco.append(tube(q, 5, 6))
    dur.append(tube([[-1052, 366, 905], [-1010, 366, 900]], 40, 10))
    # console centrale, levier, accoudoir
    def g(u, v, w): return (-1420 + 400 * u, 108 * v * (1 - .12 * (w > 0)), 440 + 90 * w + (55 * np.clip(u - .3, 0, 1) / .7 * 1.6 if w > 0 else 0))
    dur.append(bloc((np.zeros(3), np.ones(3)), g, (6, 3, 3)))
    cuir.append(bloc((np.array([-1690, 0, 585]), (165, 92, 36)), lambda u, v, w: (u, v, w), (3, 3, 2)))
    deco += [boite((-1300, 0, 556), (190, 120, 6), 2)]; cuir.append(bloc((np.array([-1290, 0, 600]), (30, 26, 38)), lambda u, v, w: (u, v * (1 + .2 * w), w), (2, 2, 3)))
    for y in (-34, 34): dur.append(bien(revolution([(30, 0), (36, 0), (36, 9), (30, 9)], 24))); dur[-1] = (dur[-1][0] + [-1455, y, 536], dur[-1][1])
    # moquette : plancher, tunnel, tablier, coffre ; tapis de sol
    prof = [(-655, 330), (-640, 262), (-170, 262), (-120, 380), (120, 380), (170, 262), (640, 262), (655, 330)]
    def nappe(xs, prof, e=14):
        S = np.array([[(x, y, z) for y, z in p] for x, p in zip(xs, prof)]); a, b = S.shape[:2]; P = np.vstack([S.reshape(-1, 3), S.reshape(-1, 3) - [0, 0, e]]); T = []
        for i in range(a - 1):
            for j in range(b - 1):
                q = [i * b + j, i * b + j + 1, (i + 1) * b + j + 1, (i + 1) * b + j]; m = a * b
                T += [[q[0], q[2], q[1]], [q[0], q[3], q[2]], [q[0] + m, q[1] + m, q[2] + m], [q[0] + m, q[2] + m, q[3] + m]]
        return P, np.array(T)
    tapis.append(nappe([-2290, -2200, -1200, -760, -660], [[(y * .97, z + 90 - 0 * y) for y, z in prof], prof, prof, prof, [(y * .86, 430 + (z - 262) * .1) for y, z in prof]]))
    for y in (-400, 400):
        for x, l in ((-1090, 430), (-2060, 300)): tapis.append(boite((x, y, 270), (l, 420, 12), 4))
    bac = [(-560, 525), (-545, 437), (-515, 425), (515, 425), (545, 437), (560, 525)]
    tapis.append(nappe([-3560, -3530, -2960, -2935], [[(y, max(z, 500)) for y, z in bac], bac, bac, [(y, max(z, 500)) for y, z in bac]]))      # bac de coffre
    tapis.append(boite((-3000, 0, 1000), (300, 1090, 18), 6))                                   # tablette arrière
    # rétroviseur intérieur
    dur.append(bloc((np.array([-1235, 0, 1262]), (16, 118, 33)), lambda u, v, w: (u, v, w), (2, 4, 2))); dur.append(tube([[-1222, 0, 1290], [-1190, 0, 1338]], 8, 8))
    return dur, ecran, deco, cuir, tapis, aff


def volant():
    """volant à trois branches, méplat bas, coussin central ; axe incliné, placé devant le siège conducteur"""
    a = np.linspace(0, 2 * np.pi, 64, endpoint=False); R = 183 + 0 * a
    x, y = R * np.sin(a), R * np.cos(a); x = np.maximum(x, -158)
    C = np.stack([x, y, 0 * x], 1); jante_ = tube(C, 15 + 2.2 * np.cos(2 * a) ** 2, 12, True)
    coussin_ = bloc((np.array([-6, 0, 4]), (58, 74, 26)), lambda u, v, w: (u, v * (1 + .1 * u), w), (3, 3, 2))
    B = []
    for an in (0, 180, 270):
        o = np.array([np.sin(rad(an)), np.cos(rad(an))]); n = np.array([-o[1], o[0]]); fin = 156 if an == 270 else 176
        if an != 270: o = np.array([0, 1 if an == 0 else -1.]); n = np.array([-o[1], o[0]])
        S = [np.array([[*(o * r + n * l), 5 - z], [*(o * r + n * l), -10 - z], [*(o * r - n * l), -10 - z], [*(o * r - n * l), 5 - z]]) for r, l, z in ((45, 30, -4), (110, 19, 0), (fin, 15, 0))]
        B.append(bien(prisme(S)))
    M = lambda m: placer(m, (-1240, 366, 938), -66)
    # le volant local regarde +Z : basculé de 66° vers l'arrière pour faire face au conducteur
    return M(reunir(jante_, coussin_)), M(reunir(*B)), tube([[-1228, 366, 933], [-1040, 366, 850]], 30, 14)


def main():
    ti, cu, me, fi = sieges(); du, ec, de, cu2, ta, af = habitacle(); v, vb, vc = volant(); dq, tr = disque()
    ct, cd, cm = contre_portes(); j, jf = jante()
    M = dict(roues_pneu=quatre(pneu()), roues_jante=quatre(j), roues_fut=quatre(jf), roues_disque=dq, roues_percage=tr, roues_etrier=etrier(),
             hab_tissu=reunir(*ti, *ct), hab_cuir=reunir(*cu, *cu2), hab_metal=reunir(*me, *de, *cm), hab_fil=reunir(*fi), hab_plastique=reunir(*du), hab_ecran=reunir(*ec), hab_affichage=reunir(*af),
             hab_moquette=reunir(*ta), hab_portes=reunir(*cd), volant_cuir=v, volant_branches=vb, volant_colonne=vc)
    coul = dict(roues_pneu="pneu", roues_jante="alu", roues_fut="noir", hab_portes="gris", roues_disque="alu", roues_percage="noir", roues_etrier="rouge", hab_tissu="gris", hab_cuir="cuir", hab_metal="alu", hab_fil="led",
                hab_plastique="noir", hab_ecran="vitre", hab_affichage="led", hab_moquette="pneu", volant_cuir="cuir", volant_branches="alu", volant_colonne="noir")
    sortie(M, "vehicule_equipement.scad", "equipement.py", coul)
    print({k: len(m[1]) for k, m in M.items()})


if __name__ == "__main__":
    main()
