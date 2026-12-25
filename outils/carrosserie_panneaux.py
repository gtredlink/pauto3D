#!/usr/bin/env python3
"""Panneaux de carrosserie découpés dans la surface de la berline (outils/carrosserie.py), pour la vue « carrosserie ».

    python3 outils/carrosserie_panneaux.py            # écrit scad/carrosserie_panneaux.scad
    python3 outils/carrosserie_panneaux.py --stl DIR  # écrit aussi des STL de contrôle

La surface lissée n'est pas redessinée : elle est affinée près des joints, coupée le long des mêmes tracés que ceux de
carrosserie.py (joints d'ouvrants et de boucliers), avec un jeu réel entre panneaux, puis épaissie vers l'intérieur.
Ce qui n'est pas un panneau déposable (pavillon, ailes arrière) devient `pan_reste`, le contexte translucide.
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import *
import carrosserie as ca
from carrosserie import tracer

TOLE, PEAU, VERRE = 1.5, 3.0, 4.0                               # épaisseurs : panneaux d'acier, peaux de plastique, vitrages
JEU = 1.9                                                       # demi-jeu entre deux panneaux
# ---- tracés des joints : mêmes points que details() de carrosserie.py
CAPOT_COTE = [(-560, 742), (-400, 757), (0, 764), (400, 752), (610, 722), (700, 640), (752, 500), (782, 300), (792, 0)]
CAPOT_ARR = [(-560, 742), (-520, 590), (-480, 400), (-458, 200), (-452, 0)]
PORTE_AV = [(-712, 925), (-672, 860), (-640, 740), (-622, 560), (-622, 400), (-634, 258)]
BOUCLIER_AV = [(505, 672), (440, 640), (330, 560)]
BOUCLIER_AR = [(-3420, 800), (-3260, 720), (-3040, 610), (-2972, 520)]
MALLE = [(-3262, 0), (-3252, 200), (-3222, 400), (-3180, 560), (-3190, 655), (-3300, 690), (-3480, 672), (-3580, 640)]
MALLE_AR = [(632, 1040), (628, 930), (612, 790), (585, 640), (545, 590), (400, 575), (0, 570)]
PORTES = [([(-1738, 960), (-1732, 700), (-1728, 450), (-1728, 258)], {}), ([(-634, 258), (-900, 258), (-1300, 258), (-1700, 258), (-2160, 258)], {}),
          ([(-2752, 990), (-2715, 930), (-2650, 860), (-2560, 782)] + ca.arc(ca.XAR, ca.WR, 446, 80, 12, 10) + [(-2158, 330), (-2160, 264)], {}),
          ([(-3105, 880), (-2960, 880), (-2945, 865), (-2945, 745), (-2960, 730), (-3105, 730), (-3120, 745), (-3120, 865)], dict(pas=12, ferme=True))]
tr = lambda p: [tuple(q) for q in tracer(p)]


def dist(poly, uv):
    """distance signée au polygone (positive à l'intérieur)"""
    a = np.asarray(poly, float); b = np.roll(a, -1, 0); d = np.full(len(uv), 1e9); dans = np.zeros(len(uv), bool)
    for p, q in zip(a, b):
        e = q - p; w = uv - p; t = np.clip((w @ e) / max(e @ e, 1e-9), 0, 1); d = np.minimum(d, np.linalg.norm(w - t[:, None] * e, axis=1))
        c = (p[1] > uv[:, 1]) != (q[1] > uv[:, 1])
        if abs(e[1]) > 1e-12: dans ^= c & (uv[:, 0] < e[0] * (uv[:, 1] - p[1]) / e[1] + p[0])
    return np.where(dans, d, -d)


def haut_vitres(larg=32):
    """bord supérieur du cadre de porte, vu de côté : contour réel des vitres, lissé et écarté de la largeur du cadre ; de l'arrière vers l'avant"""
    P, F, tags = ca.construire(3); T = triangles(P, F[np.asarray(tags) == "vl"]); T = T[P[T].mean(1)[:, 1] > 0]
    b = max(ca.boucles(None, T), key=len); q = P[b][:, [0, 2]]; i, j = q[:, 0].argmax(), q[:, 0].argmin()                      # coins avant et arrière
    A, B = (q[i:j + 1], np.vstack([q[j:], q[:i + 1]])) if i < j else (np.vstack([q[i:], q[:j + 1]]), q[j:i + 1])
    h = A if A[:, 1].mean() > B[:, 1].mean() else B; h = h[np.argsort(h[:, 0])]
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(h, axis=0), axis=1))]; u = np.linspace(0, d[-1], 70); h = np.c_[np.interp(u, d, h[:, 0]), np.interp(u, d, h[:, 1])]
    for _ in range(4): h[1:-1] = (h[:-2] + 2 * h[1:-1] + h[2:]) / 4
    t = np.gradient(h, axis=0); n = np.c_[-t[:, 1], t[:, 0]] / np.linalg.norm(t, axis=1, keepdims=True); return [tuple(map(float, v)) for v in h + n * larg]


COTE = lambda P: P[:, [0, 2]]
PLAN = lambda P: np.c_[P[:, 0], np.abs(P[:, 1])]
FACE = lambda P: np.c_[np.abs(P[:, 1]), P[:, 2]]
capot_poly = tr(CAPOT_COTE) + [(x, -y) for x, y in tr(CAPOT_COTE)[::-1][1:]] + [(x, -y) for x, y in tr(CAPOT_ARR)[1:]][:-1] + tr(CAPOT_ARR)[::-1][:-1]
HAUT = haut_vitres()                                            # de l'arrière vers l'avant
PORTE_AR = tr(PORTES[2][0])                                     # bord arrière de la porte arrière, de haut en bas
porte_av = tr(PORTE_AV)[::-1] + [q for q in HAUT[::-1] if -1738 < q[0] < -712] + [(-1738, float(np.interp(-1738, *zip(*HAUT)))), (-1738, 960)] + [(-1732, 700), (-1728, 450), (-1728, 258)]
porte_ar = [(-1728, 258), (-1728, 450), (-1732, 700), (-1738, 960), (-1738, float(np.interp(-1738, *zip(*HAUT))))] + [q for q in HAUT[::-1] if -2752 < q[0] < -1738] + [(-2752, float(np.interp(-2752, *zip(*HAUT))))] + PORTE_AR[:-1] + [(-2158, 258)]
COFFRE = tr(MALLE) + [(-3585, 640), (-4000, 640), (-4000, 0)]
CHAMPS = {   # nom : (polygone, projection, sommets concernés)
    "capot": (capot_poly, PLAN, lambda P: (P[:, 2] > 640) & (P[:, 0] > -700)),
    "auvent": (tr(CAPOT_ARR)[4:][::-1][::-1] + [(-452, -50), (-760, -50), (-760, 560), (-640, 672)], PLAN, lambda P: (P[:, 2] > 900) & (P[:, 0] > -760) & (P[:, 0] < -400)),
    "montant": ([(-900, 752), (-560, 744), (-528, 640), (-640, 560), (-900, 560)], PLAN, lambda P: (P[:, 2] > 900) & (P[:, 0] > -900) & (P[:, 0] < -450)),   # pied de montant : reste à la caisse
    "malle": (tr(MALLE_AR) + [(-50, 570), (-50, 1300), (640, 1300)], FACE, lambda P: P[:, 0] < -3400),
    "coffre": (COFFRE, PLAN, lambda P: (P[:, 2] > 985) & (P[:, 0] < -3100)),
    "porte_av": (porte_av, COTE, lambda P: (P[:, 0] < -560) & (P[:, 0] > -1900) & (np.abs(P[:, 1]) > 420)),
    "porte_ar": (porte_ar, COTE, lambda P: (P[:, 0] < -1600) & (P[:, 0] > -2900) & (np.abs(P[:, 1]) > 420)),
    "parechocs_av": ([(60, 100), (60, 160), (230, 500)] + tr(BOUCLIER_AV)[::-1] + [(614, 684), (611, 760), (611, 900), (1300, 900), (1300, 100)], COTE, lambda P: P[:, 0] > 40),
    "parechocs_ar": ([(-2700, 100), (-2880, 440)] + tr(BOUCLIER_AR)[::-1] + [(-3450, 815), (-3950, 815), (-3950, 100)], COTE, lambda P: P[:, 0] < -2650),
    "aile": (tr(PORTE_AV)[::-1] + [(-712, 990), (1300, 1000), (1300, 258)], COTE, lambda P: (P[:, 0] > -760) & (np.abs(P[:, 1]) > 600)),
    "bas_caisse": ([(-250, 258), (-2350, 258), (-2350, 100), (-250, 100)], COTE, lambda P: (P[:, 0] < -200) & (P[:, 0] > -2400)),
}


class Peau:
    """maillage dont chaque sommet porte ses champs ; les coupes créent un seul sommet par arête, donc restent jointives"""
    def __init__(s, P, T, tag): s.P, s.T, s.tag = P, np.asarray(T), np.asarray(tag)

    def _aretes(s):
        E = np.sort(np.stack([s.T, np.roll(s.T, -1, 1)], 2).reshape(-1, 2), 1)
        U, inv = np.unique(E, axis=0, return_inverse=True); return U, inv.reshape(-1, 3)

    def diviser(s, marque, t):
        """coupe les arêtes marquées à la fraction t ; triangles redécoupés selon 1, 2 ou 3 arêtes"""
        U, inv = s._aretes(); n = len(s.P); num = np.full(len(U), -1); num[marque] = n + np.arange(marque.sum())
        a, b = s.P[U[marque, 0]], s.P[U[marque, 1]]; s.P = np.vstack([s.P, a + (b - a) * t[marque][:, None]])
        M = num[inv]; k = (M >= 0).sum(1); T, G = [s.T[k == 0]], [s.tag[k == 0]]
        def aj(sel, *tri):
            for q in tri: T.append(np.stack(q, 1)); G.append(s.tag[sel])
        for r in range(3):
            i, j, l = r, (r + 1) % 3, (r + 2) % 3
            q = (k == 1) & (M[:, i] >= 0); A, B, C, m = s.T[q, i], s.T[q, j], s.T[q, l], M[q, i]; aj(q, (A, m, C), (m, B, C))
            q = (k == 2) & (M[:, i] < 0); A, B, C, m, o = s.T[q, i], s.T[q, j], s.T[q, l], M[q, j], M[q, l]   # AB entière
            aj(q, (o, m, C))
            c = np.linalg.norm(s.P[A] - s.P[m], axis=1) < np.linalg.norm(s.P[B] - s.P[o], axis=1)
            aj(q, (A, np.where(c, B, B), np.where(c, m, o)), (np.where(c, A, B), m, o))
        q = k == 3; A, B, C = s.T[q].T; x, y, z = M[q].T; aj(q, (A, x, z), (x, B, y), (z, y, C), (x, y, z))
        s.T, s.tag = np.vstack(T), np.concatenate(G)

    def champ(s, c):
        poly, proj, ou = c; v = np.full(len(s.P), np.nan); m = ou(s.P); v[m] = dist(poly, proj(s.P[m])); return v

    def couper(s, champs, fin, jeu=JEU):
        for _ in range(4):                                        # affinage près des tracés
            U, _i = s._aretes(); L = np.linalg.norm(s.P[U[:, 0]] - s.P[U[:, 1]], axis=1); mq = np.zeros(len(U), bool)
            for c in champs:
                v = s.champ(c); w = v[U]; mq |= (L > fin) & np.isfinite(w).all(1) & ((w[:, 0] * w[:, 1] < 0) | (np.abs(w).min(1) < fin * .5))
            if not mq.any(): break
            s.diviser(mq, np.full(len(U), .5))
        for c in champs:
            for g in ((jeu, -jeu) if jeu else (0,)):
                U, _i = s._aretes(); v = s.champ(c) - g; v[np.abs(v) < .35] = 0; w = v[U]; mq = np.isfinite(w).all(1) & (w[:, 0] * w[:, 1] < 0)
                t = np.zeros(len(U)); t[mq] = w[mq, 0] / (w[mq, 0] - w[mq, 1]); s.diviser(mq, t)

    def etat(s, c, jeu=JEU):
        """+1 dedans, 0 dans le jeu, -1 dehors, par triangle"""
        v = s.champ(c)[s.T].mean(1); v = np.nan_to_num(v, nan=-1e9); return np.where(v > jeu, 1, np.where(v < -jeu, -1, 0))


def partager(niv, fin):
    P, F, tags = ca.construire(niv)
    T, G = [], []
    for t in sorted(set(tags)): q = triangles(P, F[tags == t]); T.append(q); G += [t] * len(q)
    s = Peau(P, np.vstack(T), np.array(G, object)); aire0 = aire(s.P, s.T); s.couper(list(CHAMPS.values()), fin)
    vl = Peau(None, None, None)
    nom = s.tag.copy(); tole = s.tag == "tole"; reste = tole.copy(); et = {k: s.etat(c) for k, c in CHAMPS.items()}
    def donner(k, cible, ou): nonlocal reste; e = et[k]; nom[reste & ou & (e == 1)] = cible; nom[reste & ou & (e == 0)] = "jeu"; reste &= ~(ou & (e >= 0))
    tout = np.ones(len(nom), bool)
    donner("capot", "capot", tout); donner("auvent", "auvent", tout); donner("porte_av", "porte_av", tout); donner("montant", "reste", tout); donner("malle", "coffre", tout); donner("coffre", "coffre", tout)
    for k in ("parechocs_av", "parechocs_ar", "aile", "bas_caisse", "porte_ar"): donner(k, k, tout)
    nom[reste] = "reste"
    N = normales(s.P, s.T); s.N = N; s.nom = nom
    d = abs(aire(s.P, s.T) - aire0) / aire0; assert d < 1e-6, d
    print(f"niveau {niv} : {len(s.T)} triangles, écart d'aire {d:.1e}, jeu {aire(s.P, s.T[nom == 'jeu']) / aire0:.4f}")
    return s


def aire(P, T): return np.linalg.norm(np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]), axis=1).sum() / 2


def region(s, *noms, garder=None):
    q = np.isin(s.nom, noms)
    if garder is not None: q &= garder(s.P[s.T].mean(1))
    u, inv = np.unique(s.T[q], return_inverse=True); return s.P[u], inv.reshape(-1, 3), s.N[u]


def coque(R, e, h=0.0):
    """panneau fermé : peau, contre-peau à e mm vers l'intérieur, tranches"""
    P, T, N = R; n = len(P); A = P + N * h; w = []
    for a, b in bord(T): w += [[b, a, n + a], [b, n + a, n + b]]
    M = np.vstack([A, A - N * e]), np.vstack([T, T[:, ::-1] + n, np.array(w).reshape(-1, 3)]).astype(int); ferme(M); return M


def ferme(M):
    c = {}
    for t in M[1]:
        for i in range(3): k = (int(t[i]), int(t[(i + 1) % 3])); c[k] = c.get(k, 0) + 1
    mauvais = sum(1 for (a, b), v in c.items() if c.get((b, a), 0) != v); assert not mauvais, f"{mauvais} arêtes ouvertes"


def chaines(T):
    """boucles de bord ordonnées"""
    return [b for b in ca.boucles(None, T) if len(b) > 3]


def repli(R, larg, prof, dec=0.0, mini=8):
    """bord plié (panneaux) ou cadre (calandres) : section larg x prof qui suit le bord, vers l'intérieur du panneau"""
    P, T, N = R; out = []
    for b in chaines(T):
        if len(b) < mini: continue
        X, NN = P[b], N[b]; t = np.roll(X, -1, 0) - np.roll(X, 1, 0); c = np.cross(NN, t); c /= np.maximum(np.linalg.norm(c, axis=1, keepdims=True), 1e-9)
        for _ in range(2): c = np.roll(c, 1, 0) + 2 * c + np.roll(c, -1, 0); c /= np.linalg.norm(c, axis=1, keepdims=True)
        S = [X - NN * dec, X + c * larg - NN * dec, X + c * larg - NN * (dec + prof), X - NN * (dec + prof)]; n = len(b); Q = np.vstack(S); F = []
        for i in range(n):
            j = (i + 1) % n
            for k in range(4): l = (k + 1) % 4; F += [[k * n + i, k * n + j, l * n + j], [k * n + i, l * n + j, l * n + i]]
        out.append((Q, np.array(F)))
    return reunir(*out)


def balayage(C, sec):
    """section fermée étoilée [(vers l'avant, z)...] poussée le long d'un chemin horizontal C"""
    C = np.asarray(C, float); t = np.gradient(C, axis=0); a = np.c_[t[:, 1], -t[:, 0], 0 * t[:, 0]]; a /= np.linalg.norm(a, axis=1, keepdims=True)
    m, n = len(sec), len(C); P = np.vstack([C[i] + np.outer(np.array(sec)[:, 0], a[i]) + np.outer(np.array(sec)[:, 1], [0, 0, 1]) for i in range(n)]); T = []
    for i in range(n - 1):
        for j in range(m): k = (j + 1) % m; T += [[i * m + j, (i + 1) * m + k, i * m + k], [i * m + j, (i + 1) * m + j, (i + 1) * m + k]]
    ctr = np.mean(sec, 0); P = np.vstack([P, C[0] + a[0] * ctr[0] + [0, 0, ctr[1]], C[-1] + a[-1] * ctr[0] + [0, 0, ctr[1]]])
    for j in range(m): k = (j + 1) % m; T += [[m * n, j, k], [m * n + 1, (n - 1) * m + k, (n - 1) * m + j]]
    T = np.array(T); v = np.einsum("ij,ij->i", P[T[:, 0]], np.cross(P[T[:, 1]], P[T[:, 2]])).sum()
    return P, (T if v > 0 else T[:, ::-1])


def section(prof, h, r=6, gorge=8):
    """caisson à gorge centrale en face avant"""
    p, z = prof / 2, h / 2
    return [(-p, -z + r), (-p + r, -z), (p - r, -z), (p, -z + r), (p, -z * .35), (p - gorge, -z * .22), (p - gorge, z * .22), (p, z * .35), (p, z - r), (p - r, z), (-p + r, z), (-p, z - r)]


def traverse(S, sens, z, ym, recul, prof, h, xl):
    """poutre cintrée derrière le bouclier, deux boîtes d'absorption et leurs platines vissées aux longerons (y = ±420)"""
    ys = np.linspace(-ym, ym, 33); X, _ = S.poser([(y, z) for y in ys], 0, sens); C = X.copy(); C[:, 0] -= sens * (recul + prof / 2); C[:, 2] = z
    for _ in range(6): C[1:-1, 0] = (C[:-2, 0] + 2 * C[1:-1, 0] + C[2:, 0]) / 4
    if sens < 0: C = C[::-1]
    M = [balayage(C, section(prof, h))]
    for s in (-1, 1):
        x = np.interp(s * 420, ys, C[::sens, 0] if sens > 0 else C[::-1, 0]) - sens * (prof / 2 - 6); L = abs(x - xl)
        P, T = bloc_plis(L); P = P * [sens, 1, 1] + [xl, s * 420, z]; M.append((P, T if sens > 0 else T[:, ::-1]))
        M.append(boite((xl + sens * 2.5, s * 420, z), (5, 140, 150), 1.5))
        for dy in (-60, 60):
            for dz in (-64, 64): M.append(tube([(xl + sens * 5, s * 420 + dy, z + dz), (xl + sens * 12, s * 420 + dy, z + dz)], 7, 6))
    return reunir(*M), C


def bloc_plis(L):
    """boîte d'absorption : tube carré à plis d'amorçage, axe X de 4 à L"""
    r = []
    for x, k in ((4, 1.1), (.3 * L, 1.0), (.36 * L, .9), (.42 * L, .98), (.6 * L, .96), (.66 * L, .86), (.72 * L, .94), (L, .9)):
        a = [(52, 30), (40, 42), (-40, 42), (-52, 30), (-52, -30), (-40, -42), (40, -42), (52, -30)]; r.append([(x, y * k, z * k) for y, z in a])
    P = np.array(r).reshape(-1, 3); n = len(r); T = []
    for i in range(n - 1):
        for j in range(8): k = (j + 1) % 8; T += [[i * 8 + j, i * 8 + k, (i + 1) * 8 + k], [i * 8 + j, (i + 1) * 8 + k, (i + 1) * 8 + j]]
    for j in range(1, 7): T += [[0, j + 1, j], [(n - 1) * 8, (n - 1) * 8 + j, (n - 1) * 8 + j + 1]]
    T = np.array(T); v = np.einsum("ij,ij->i", P[T[:, 0]], np.cross(P[T[:, 1]], P[T[:, 2]])).sum(); return P, (T if v > 0 else T[:, ::-1])


def absorbeur(C, prof, z, h, ym):
    """mousse : semelle continue contre la poutre et plots vers la peau"""
    C = C[np.abs(C[:, 1]) < ym]; f = lambda ep, dec, hh, c: balayage(c + [0, 0, 0], [(dec, -hh / 2), (dec + ep, -hh / 2 + 4), (dec + ep, hh / 2 - 4), (dec, hh / 2)])
    fin = np.array([[np.interp(y, *sorted_xy(C)), y, z] for y in np.linspace(C[:, 1].min(), C[:, 1].max(), 121)])
    if C[0, 1] > C[-1, 1]: fin = fin[::-1]
    M = [f(15, prof / 2 + .5, h, fin[::4])]
    y = fin[:, 1]; k = np.clip((np.cos(y * 2 * np.pi / 112) + .55) * 1.6, 0, 1); k = k * k * (3 - 2 * k) * np.clip((ym - np.abs(y)) / 40, 0, 1)      # bossages doux, un tous les 112 mm
    hh = h - 12; av = [(-.5, 0), (-.47, .62), (-.41, .9), (-.32, 1), (0, 1.04), (.32, 1), (.41, .9), (.47, .62), (.5, 0)]; m = len(av); P, _ = balayage(fin, [(d, w * hh) for w, d in av])
    sec = np.array(av); t = np.gradient(fin, axis=0); a = np.c_[t[:, 1], -t[:, 0], 0 * y]; a /= np.linalg.norm(a, axis=1, keepdims=True); P, T = balayage(fin, [(d, w * hh) for w, d in av])
    for i in range(len(fin)):
        for q in range(m): P[i * m + q] = fin[i] + a[i] * (prof / 2 + 15.6 + 24 * sec[q, 1] * max(k[i], .06)) + [0, 0, sec[q, 0] * hh * (.86 + .14 * k[i])]
    P[-2] = P[:m].mean(0); P[-1] = P[(len(fin) - 1) * m:len(fin) * m].mean(0); M.append((P, T))
    return reunir(*M)


def sorted_xy(C): o = np.argsort(C[:, 1]); return C[o, 1], C[o, 0]


def pareboue():
    """coquille de passage de roue avant gauche : arche nervurée, retour vers le moteur, fixations"""
    n, m = 73, 13; a = np.radians(np.linspace(-14, 194, n)); v = np.linspace(0, 1, m); g = []
    for ep in (0, 2):
        for i, t in enumerate(a):
            for k, u in enumerate(v):
                y = 636 + 206 * u; r = 361 - ep - (5 if (k in (3, 4, 5, 8, 9) and 6 < i < n - 7) else 0) - (22 * (1 - u / .08) if u < .08 else 0)
                r -= 5 * (abs(((np.degrees(t) + 14) % 26) - 13) < 2.8) * (2 < k < 11)
                g.append((r * np.cos(t), y, ca.WR + r * np.sin(t)))
    P = np.array(g); k0 = n * m; T = []
    q = lambda i, j: i * m + j
    for i in range(n - 1):
        for j in range(m - 1): A, B, C, D = q(i, j), q(i + 1, j), q(i + 1, j + 1), q(i, j + 1); T += [[A, B, C], [A, C, D], [k0 + A, k0 + C, k0 + B], [k0 + A, k0 + D, k0 + C]]
    for A, B in bord(np.array(T[:0] + [t for t in T if max(t) < k0])): T += [[B, A, k0 + A], [B, k0 + A, k0 + B]]
    T = np.array(T); vol = np.einsum("ij,ij->i", P[T[:, 0]], np.cross(P[T[:, 1]], P[T[:, 2]])).sum(); M = [(P, T if vol > 0 else T[:, ::-1])]; ferme(M[0])
    for d in (8, 40, 72, 108, 140, 172):                     # agrafes en bord d'aile
        t = np.radians(d); c = np.array([np.cos(t), 0, np.sin(t)]); p = np.array([0, 826, ca.WR]) + c * 353; M.append(tube([p, p + c * 5], 7, 12))
    return reunir(*M)


def retroviseur(niv=3):
    """même tête et même pied que caisse_retro ; coque peinte, bas noir, répétiteur et miroir découpés dans la tête"""
    P, T = bloc((np.array([0, 0, 0]), (62, 118, 62)), lambda u, v, w: (u * (1 - .22 * v) - .2 * v, v, w * (1 - .16 * v) + .1 * v), (2, 2, 2), niv); P = P + [-778, 985, 1028]
    s = Peau(P, T, np.array(["t"] * len(T), object)); arr = lambda P: P[:, 0] < -805; tout = lambda P: np.ones(len(P), bool)
    glace = ([tuple(p) for p in tracer([(906, 1000), (922, 985), (1000, 989), (1060, 999), (1081, 1018), (1081, 1048), (1062, 1068), (1000, 1076), (925, 1078), (906, 1062)], 6, True)], FACE, arr)
    bas = ([(-2000, 1003), (2000, 1003), (2000, 0), (-2000, 0)], COTE, tout)
    face = ([(-806, 0), (-806, 2000), (-3000, 2000), (-3000, 0)], COTE, tout)
    clig = ([(985, 1024), (1075, 1032), (1140, 1034), (1140, 1048), (1075, 1046), (985, 1032)], FACE, lambda P: P[:, 0] > -800)
    s.couper([glace, bas, clig, face], 11, .8); s.N = normales(s.P, s.T); nom = np.array(["coque"] * len(s.T), object); arriere = s.P[s.T].mean(1)[:, 0] < -805
    e = s.etat(bas, .8); nom[e == 1] = "bas"; nom[e == 0] = "jeu"; e = s.etat(clig, .8); nom[e == 1] = "clig"; nom[e == 0] = "jeu"
    e = s.etat(face, .8); nom[(e == 1) & (nom == "coque")] = "bas"; nom[(e == 0) & (nom == "coque")] = "jeu"; e = s.etat(glace, .8); nom[e == 1] = "glace"; nom[e == 0] = "jeu"; s.nom = nom
    return {k: coque(region(s, k), 2) for k in ("coque", "bas", "clig")} | {"glace": coque(region(s, "glace"), 3, -2.5)}


def main():
    fin = partager(3, 42); gros = partager(2, 42); fond = partager(2, 60); S = ca.Surface(fin.P, fin.T)     # panneaux vus de près, autres panneaux, contexte
    G = lambda p: p[:, 1] > 0
    D = lambda p: p[:, 1] < 0
    M = {}
    R = region(fin, "capot"); M["pan_capot"] = reunir(coque(R, TOLE), repli(R, TOLE, 11, .3))
    # doublure du capot : cadre et nervures en V, à 16 mm sous la peau
    Rg = region(fond, "capot"); s = Peau(Rg[0], Rg[1], np.array(["t"] * len(Rg[1]), object))
    dents = []
    for y0, y1, x0, x1 in ((40, 300, -330, 40), (40, 330, 130, 640), (400, 610, -350, 60), (440, 610, 150, 560)):
        k = 34; dents.append([(x0 + k, y0), (x1 - k, y0), (x1, y0 + k), (x1 - 20, y1 - k), (x1 - k - 20, y1), (x0 + k, y1), (x0, y1 - k), (x0, y0 + k)])
    tout = lambda P: np.ones(len(P), bool)
    ch = [(d, PLAN, tout) for d in dents]; s.couper(ch, 90, 0); s.N = normales(s.P, s.T); nom = np.array(["d"] * len(s.T), object)
    for c in ch: nom[s.etat(c, 0) == 1] = "vide"
    s.nom = nom; Rd = region(s, "d"); M["pan_capot_doublure"] = reunir(coque(Rd, 1.2, -13), repli(Rd, 1.2, 10, 3.2))
    M["pan_auvent"] = coque(region(fin, "auvent"), 2.5)
    X = []
    for y in np.arange(-560, 561, 14):                       # lames de la grille d'auvent
        if 285 < abs(y) or abs(y) < 200:
            q, n = S.poser([(-478 - (y / 600) ** 2 * 62, y), (-500 - (y / 600) ** 2 * 66, y)], 2)
            if len(q) == 2: X.append(boite(q.mean(0) + n[0] * 1.2, (22, 5, 3)))
    M["pan_auvent"] = reunir(M["pan_auvent"], *X)
    for c, f in (("g", G), ("d", D)):
        cote = fin if c == "g" else gros                             # côté droit plus léger : loin de l'œil dans la vue par défaut
        R = region(cote, "aile", garder=f); M[f"pan_aile_{c}"] = reunir(coque(R, TOLE), repli(R, TOLE, 10, .3))
        R = region(gros, "bas_caisse", garder=f); M[f"pan_bas_caisse_{c}"] = coque(R, PEAU)
        for nv in ("av", "ar"):
            R = region(gros if c == "g" else fond, f"porte_{nv}", garder=f); M[f"pan_porte_{nv}_{c}"] = reunir(coque(R, TOLE), repli(R, TOLE, 16, .3))
            if c == "g": M[f"pan_porte_{nv}_doublure_g"] = doublure_porte(region(fond, f"porte_{nv}", garder=f), nv)
        for nv, a, b in (("av", -1687, -776), ("ar", -2690, -1789)):
            M[f"pan_vitre_{nv}_{c}"] = vitre(cote, S, f, a, b)
    R = region(gros, "coffre"); M["pan_coffre"] = reunir(coque(R, TOLE), repli(R, TOLE, 12, .3))
    R = region(gros, "parechocs_av"); M["pan_parechocs_av"] = coque(R, PEAU)
    R = region(gros, "parechocs_ar"); M["pan_parechocs_ar"] = coque(R, PEAU)
    M["pan_diffuseur"] = reunir(coque(region(gros, "diffuseur"), PEAU), *[boite((S.poser([(y, 300)], 0, -1)[0][0] + [-6, 0, 0]), (30, 4, 58), 1.5) for y in (-420, -210, 0, 210, 420)])
    q, _ = S.poser([(0, 492)], 0, 1); M["pan_plaque_av"] = boite(q[0] + [5, 0, 0], (9, 520, 112), 3)
    # calandre et grille basse : cadre au bord de l'ouverture, barrettes claires, grillage vertical en retrait
    for nom_, tag, zs, ym, cz, pas in (("calandre", "calandre", (652, 684, 716), 500, 752, 24), ("grille_basse", "prise", (300, 345), 600, None, 30)):
        R = region(fin, tag); M[f"pan_{nom_}"] = repli(R, 6, 34 if cz else 40, 1.0); L = []; P = R[0]
        for y in np.arange(-ym + 6, ym - 5, pas):
            z = P[np.abs(P[:, 1] - y) < 26, 2]; q, n = S.poser([(y, z.min() + 5), (y, z.mean()), (y, z.max() - 5)], 0, 1)
            L.append(tube(q - n * (28 if cz else 34), 2.6, 4))
        for z in (zs if not cz else (636, 668, 700, 732)) if cz else (276, 322, 368, 398):
            q, n = S.poser([(y, z) for y in np.linspace(-ym + (0 if cz else 6), ym, 25)], 0, 1); L.append(tube(q - n * (28 if cz else 34), 2.6, 4))
        M[f"pan_{nom_}"] = reunir(M[f"pan_{nom_}"], *L); B = []
        for z in zs:
            q, n = S.poser([(y, z + ((abs(y) / 500) ** 2 * (cz - z) * .12 if cz else 0)) for y in np.linspace(-ym - 8, ym + 8, 41)], 0, 1); B.append(tube(q - n * (13 if cz else 22), 4.2, 6))
        M[f"pan_{nom_}_barres"] = reunir(*B)
    # chaîne de choc
    M["pan_traverse_av"], C = traverse(S, 1, 505, 590, 48, 42, 90, 648); M["pan_absorbeur_av"] = absorbeur(C, 42, 505, 88, 560)
    M["pan_traverse_ar"], C = traverse(S, -1, 505, 570, 44, 40, 86, -3530)
    pb = pareboue(); M["pan_pareboue_g"], M["pan_pareboue_d"] = pb, miroir(pb)
    # vitrages collés, avec leur bande sérigraphiée
    for n_, t in (("parebrise", "pb"), ("lunette", "lu")):
        R = region(fin if t == "pb" else gros, t); M[f"pan_{n_}"] = coque(R, VERRE); b = []
        for l in chaines(R[1]): b.append(ruban_int(R[0][l], R[2][l], 34))
        M[f"pan_{n_}_bande"] = reunir(*b)
    M["pan_lunette_fils"] = fils(S)
    q, n = S.poser([(-772, 912)], 1); pied = tube([q[0] + [0, 2, 0], q[0] + [2, 22, 22], [-782, 925, 1002]], [30, 24, 26], 14)
    joint = tube([q[0] - [0, 6, 0], q[0] + [0, 3, 0]], [34, 34], 18); gj = [tube([q[0] + [dx, -26, dz], q[0] + [dx, -5, dz]], 4, 8) for dx, dz in ((-18, -10), (18, -10), (0, 18))]
    for c, niv in (("g", 3), ("d", 2)):                        # côté droit plus léger
        r = retroviseur(niv); r["bas"] = reunir(r["bas"], pied, joint, *gj)
        for k, v in r.items(): M[f"pan_retro_{k}_{c}"] = v if c == "g" else miroir(v)
    # ---- contexte : reste de la caisse, silhouette des panneaux déposés, joints, poignées
    M["pan_reste"] = region(fond, "reste")[:2]; M["pan_silhouette"] = region(fond, "capot", "auvent", "parechocs_av", "parechocs_ar", "aile", "bas_caisse", "diffuseur", "porte_av", "porte_ar", "coffre")[:2]
    M["pan_silhouette_vitres"] = region(fond, "pb", "lu", "vl")[:2]
    J = []
    for p, k in PORTES: J.append(ca.ruban(*S.poser(tracer(p, **k), 1, 1), 4.5, k.get("ferme", False), 1.2))
    J.append(ca.ruban(*S.poser(tracer([(-1738, 1392), (-1738, 1200), (-1738, 960)]), 1, 1), 4.5, False, 1.2))
    J = J + [miroir(m) for m in J] + [ca.ruban(*S.poser(tracer(p + [(x, -y) for x, y in p[::-1][1:]] if p[-1][1] == 0 else p[::-1] + [(x, -y) for x, y in p[1:]]), 2), 4.5, False, 1.2) for p in (MALLE,)]
    m = ca.ruban(*S.poser(tracer(MALLE_AR), 0, -1), 4.5, False, 1.2); J += [m, miroir(m)]; M["pan_joints"] = reunir(*J)
    lame = lambda x0, x1, z0, z1, l: ca.ruban(*S.poser([(x0 + (x1 - x0) * k, z0 + (z1 - z0) * k) for k in np.linspace(0, 1, 16)], 1), l, False, .8)      # montants noirs, portés par les portes
    for c in "gd":
        f = G if c == "g" else D; mi = (lambda m: m) if c == "g" else miroir
        M[f"pan_montant_av_{c}"] = reunir(mi(lame(-1712, -1712, 962, 1384, 46)), vitre(gros, S, f, -774, -714)); M[f"pan_montant_ar_{c}"] = reunir(mi(lame(-1764, -1764, 964, 1386, 46)), mi(lame(-2712, -2701, 990, 1184, 42)))
    po = []
    for x in (-1560, -2480):
        q, n = S.poser([(x + t, 822 + t * -.012) for t in np.linspace(-100, 100, 9)], 1); po.append(tube(q + n * (6 + 9 * np.sin(np.linspace(0, np.pi, 9)))[:, None], [5, 8, 9, 9, 9, 9, 9, 8, 5], 8))
    M["pan_poignee_av_g"], M["pan_poignee_ar_g"] = po; M["pan_poignee_av_d"], M["pan_poignee_ar_d"] = [miroir(p) for p in po]; q, n = S.poser([(0, 690)], 0, -1); M["pan_plaque_ar"] = boite(q[0] - [5, 0, 0], (9, 520, 112), 3)
    sortie(M, "carrosserie_panneaux.scad", "carrosserie_panneaux.py", {})
    for k, (P, T) in M.items(): print(f"  {k:26s} {len(T):6d}  {np.round(P.min(0)).astype(int)} {np.round(P.max(0)).astype(int)}")


def doublure_porte(R, nv):
    """caisson intérieur de porte : tôle emboutie à 45 mm sous la peau, grands ajours, bord replié"""
    s = Peau(R[0], R[1], np.array(["t"] * len(R[1]), object)); tout = lambda P: np.ones(len(P), bool); k = 40
    def trou(x0, x1, z0, z1): return [(x0 + k, z0), (x1 - k, z0), (x1, z0 + k), (x1, z1 - k), (x1 - k, z1), (x0 + k, z1), (x0, z1 - k), (x0, z0 + k)]
    tr_ = [trou(-1180, -760, 470, 800), trou(-1640, -1240, 430, 800), trou(-1580, -820, 320, 390)] if nv == "av" else [trou(-2130, -1800, 430, 820), trou(-2480, -2190, 560, 820)]
    ch = [(t, COTE, tout) for t in tr_] + [([(-4000, 880), (0, 880), (0, 3000), (-4000, 3000)], COTE, tout)]     # sous la ceinture seulement
    s.couper(ch, 90, 0); s.N = normales(s.P, s.T); nom = np.array(["d"] * len(s.T), object)
    for c in ch: nom[s.etat(c, 0) == 1] = "vide"
    s.nom = nom; Rd = region(s, "d"); return reunir(coque(Rd, 1.2, -45), repli(Rd, 1.2, 38, 6))


def vitre(s, S, f, a, b):
    """glace de porte : part de la bande vitrée comprise entre deux montants"""
    P, T, N = region(s, "vl", garder=f); p = Peau(P, T, np.array(["t"] * len(T), object)); c = ([(a, 0), (b, 0), (b, 3000), (a, 3000)], COTE, lambda P: np.ones(len(P), bool))
    p.couper([c], 30, 0); p.N = normales(p.P, p.T); p.nom = np.where(p.etat(c, 0) == 1, "v", "x"); return coque(region(p, "v"), 3.2, -2.5)


def ruban_int(X, N, l):
    """bande fermée de largeur l, du bord vers l'intérieur du vitrage"""
    t = np.roll(X, -1, 0) - np.roll(X, 1, 0); c = np.cross(N, t); c /= np.maximum(np.linalg.norm(c, axis=1, keepdims=True), 1e-9); n = len(X); P = np.vstack([X, X + c * l]) + np.vstack([N, N]) * .6; T = []
    for i in range(n): j = (i + 1) % n; T += [[i, j, n + j], [i, n + j, n + i]]
    T = np.array(T); return np.vstack([P, P - np.vstack([N, N]) * (VERRE + 1.4)]), np.vstack([T, T[:, ::-1] + 2 * n])               # visible du dehors et du dedans


def fils(S):
    """fils de dégivrage de la lunette"""
    L = []
    for k in np.linspace(.12, .88, 11):
        x = -2470 - 470 * k; ym = 440 + 40 * k; q, n = S.poser([(x + 25 * (y / 480) ** 2, y) for y in np.linspace(-ym, ym, 19)], 2); L.append(ca.ruban(q, n, 2.6, False, .3))
    return reunir(*L)


if __name__ == "__main__":
    main()
