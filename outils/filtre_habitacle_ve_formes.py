#!/usr/bin/env python3
"""Pièces de la vue « filtre_habitacle_ve » : bloc de climatisation ouvert en coupe, volet de recyclage, couvercle, flèches d'air, aérosol.

    python3 outils/filtre_habitacle_ve_formes.py            # écrit scad/filtre_habitacle_ve_formes.scad

Repère local : origine en plan sur l'axe du pulseur, X vers l'avant, Y vers la gauche, Z vers le haut (cotes z de scad/climatisation.scad,
dont le pulseur et l'évaporateur sont repris). Chemin de l'air : entrée (dessus), filtre, pulseur, évaporateur, sortie vers +Y. Unités : mm."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import reunir, boite as pave, sortie
from freinage_formes import contourer, uni, oter, arrondi2, boite, cyl, droit
from suspension_ar_formes import alleger, base, bouge, lisser, vis
from filtres_outils import cadre, courbe, tuyau, secteur, feuille

E = 2.4                                         # paroi du bloc
ZF = 585.                                       # dessous du filtre (épaisseur 30)
YM = 116.                                       # demi-largeur du logement de filtre
XC = -18.                                       # plan de coupe du bas du bloc
YE, ZE = 204., 510.                             # évaporateur : centre
S0 = np.array([-10., 772.]); SD = np.array([-.7101, -.7041]); SN = np.array([.7041, -.7101])   # face inclinée du recyclage : haut, sens, normale intérieure
SOL = 354.

# ================================================================ peau du bloc (distance signée, extérieur positif)
def spirale(x, y):
    t = np.degrees(np.arctan2(y, x)); R = 83 + 41 * ((t - 30) % 360) / 330
    return np.minimum((np.hypot(x, y) - R) * .97, arrondi2(np.abs(x - 88.5) - 33.5, np.abs(y - 55) - 60, 1))
def smax(k, *d): return -uni(k, *[-e for e in d])
def F(p):
    x, y, z = p.T
    v = arrondi2(spirale(x, y), np.abs(z - 496.5) - 44.5, 10)
    s = np.clip((y - 104) / 66, 0, 1); s = s * s * (3 - 2 * s); L = lambda a, b: a + (b - a) * s
    x0, x1, z0, z1 = L(55, -99.6), L(122, 99.6), L(452, 381.8), L(541, 642.2)
    q = arrondi2(np.abs(x - (x0 + x1) / 2) - (x1 - x0) / 2, np.abs(z - (z0 + z1) / 2) - (z1 - z0) / 2, 8)
    b = np.maximum(q, np.abs(y - 184) - 84) * .8
    c = smax(16, -128 - x, x - 112, z - 772, 534 - z, (x - S0[0]) * -SN[0] + (z - S0[1]) * -SN[1], np.abs(y) - YM)
    return uni(14, uni(8, v, b), c)
def grad(p, h=.4):
    g = np.stack([F(p + h * e) - F(p - h * e) for e in np.eye(3)], 1); return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)

rr = lambda a, b, A, B, r: arrondi2(np.abs(a) - A, np.abs(b) - B, r)
def coupe(p):  x, y, z = p.T; return np.maximum(x - XC, np.minimum(z - 566, 121 - y))                       # < 0 : retiré (bas du bloc)
def fenetre(p): x, y, z = p.T; return np.maximum(rr(x + 6, z - 650, 88, 73, 16), 100 - y)                    # panneau latéral retiré
def ouvertures(p):
    x, y, z = p.T; s = (x - S0[0]) * SD[0] + (z - S0[1]) * SD[1]; n = (x - S0[0]) * SN[0] + (z - S0[1]) * SN[1]
    return np.minimum.reduce([np.maximum(rr(y, z - ZF - 15, 104, 19.5, 5), x + 115),                       # fente du filtre
        np.maximum(rr(x - 53, y, 45, 90, 10), 760 - z), np.maximum(rr(s - 74, y, 46, 88, 8), n - 9),        # air extérieur, air recyclé
        np.maximum(np.hypot(x, y) - 78, z - 470), 262 - y])                                                # pulseur, sortie
ouv = ouvertures

def rogner(P, T, g):
    """garde g > 0 ; les triangles à cheval sont recoupés sur g = 0"""
    v = g(P); v = np.where(np.abs(v) < 1e-5, 1e-5, v); s = v > 0; P = list(P); M = {}; R = []
    def m(a, b):
        k = (min(a, b), max(a, b))
        if k not in M: a, b = k; t = v[a] / (v[a] - v[b]); M[k] = len(P); P.append(P[a] + (P[b] - P[a]) * t)
        return M[k]
    n = s[T].sum(1); R = [tuple(t) for t in T[n == 3]]
    for t in T[(n == 1) | (n == 2)]:
        i = next(i for i in range(3) if s[t[i]] != s[t[i - 1]] and s[t[i]] != s[t[(i + 1) % 3]]); a, b, c = t[i], t[(i + 1) % 3], t[(i + 2) % 3]; ab, ac = m(a, b), m(a, c)
        R += [(a, ab, ac)] if s[a] else [(ab, b, c), (ab, c, ac)]
    P, T = np.array(P), np.array(R); u, i = np.unique(T, return_inverse=True); P, T = P[u], i.reshape(-1, 3)
    q, i = np.unique(np.round(P / .02).astype(int), axis=0, return_inverse=True); Q = np.zeros((len(q), 3)); Q[i.reshape(-1)] = P; T = i.reshape(-1)[T]
    return Q, T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]
def bords(T):
    e = {(a, b) for t in T.tolist() for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0]))}; return [(a, b) for a, b in e if (b, a) not in e]
def coque(P, T, err=.02, lmax=26):
    """peau -> paroi d'épaisseur E, tranches comprises ; renvoie la paroi et le liseré des coupes"""
    P, T = alleger(P, T, err, lmax); n = len(P); Q = P - grad(P) * E; W = bords(T)
    M = np.vstack([P, Q]), np.vstack([T, T[:, ::-1] + n] + [[[b, a, a + n], [b, a + n, b + n]] for a, b in W]); print("   paroi", len(M[1]), flush=True)
    A = P * 1.; gc, gf = np.abs(coupe(P)), np.abs(fenetre(P)); V, U, deg = [], [], {}
    for a, b in W:
        k = 0 if max(gc[a], gc[b]) < .06 else 1 if max(gf[a], gf[b]) < .06 else None
        if k is None: continue
        f = coupe if k == 0 else fenetre; mid = (P[[a, b]].mean(0) + Q[[a, b]].mean(0))[None] / 2
        d = np.array([(f(mid + h) - f(mid - h))[0] for h in np.eye(3) * .3]); 
        d = -d / np.linalg.norm(d)
        U.append((a, b, d))
    # une lame fine par segment, réunie en rubans : chaque sommet garde sa normale moyenne
    S = {}
    for a, b, d in U:
        for i in (a, b): S.setdefault(i, []).append(d)
    I = {i: 4 * k for k, i in enumerate(S)}
    for i in S: d = np.mean(S[i], 0); d = d / max(np.linalg.norm(d), .5) * .22; V += [P[i] + d, Q[i] + d, P[i] - d * .2, Q[i] - d * .2]
    L = []
    for a, b, _ in U:
        i, j = I[a], I[b]
        for r, s in ((0, 1), (1, 3), (3, 2), (2, 0)): L += [[j + r, i + r, i + s], [j + r, i + s, j + s]]
    for i in S:
        if len(S[i]) == 1: k = I[i]; o = next(1 if a == i else -1 for a, b, _ in U if i in (a, b)); t = [[k, k + 2, k + 3], [k, k + 3, k + 1]]; L += t if o > 0 else [q[::-1] for q in t]
    return M, (np.array(V), np.array(L))

def nervure(P, T, k, c, h, e, garde):
    """nervure plate de hauteur h, épaisseur e, posée sur la peau dans le plan coordonnée k = c, là où garde > 0"""
    v = P[:, k] - c; v = np.where(np.abs(v) < 1e-4, 1e-4, v); s = v > 0; K = {}
    for t in T[(s[T].sum(1) % 3) != 0]:
        r = [];
        for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
            if s[a] != s[b]: a, b = min(a, b), max(a, b); r.append((a, b))
        for i in (0, 1): K.setdefault(r[i], []).append(r[1 - i])
    pt = lambda e: P[e[0]] + (P[e[1]] - P[e[0]]) * (v[e[0]] / (v[e[0]] - v[e[1]])); vu, R = set(), []
    for d in sorted(K, key=lambda q: len(K[q])):
        if d in vu: continue
        C = [d]; vu.add(d)
        while True:
            n = [q for q in K[C[-1]] if q not in vu]
            if not n: break
            C.append(n[0]); vu.add(n[0])
        X = np.array([pt(q) for q in C] + ([pt(d)] if len(K[d]) > 1 else [])); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(X, axis=0), axis=1))]
        if L[-1] < 12: continue
        t = np.linspace(0, L[-1], int(L[-1] / 2.5) + 2); X = np.stack([np.interp(t, L, X[:, i]) for i in range(3)], 1); G = garde(X) > 0
        i = 0
        while i < len(X):
            if not G[i]: i += 1; continue
            j = i
            while j + 1 < len(X) and G[j + 1]: j += 1
            if j - i >= 3: R.append(X[i:j + 1])
            i = j + 1
    M = []
    for X in R:
        N = grad(X); N[:, k] = 0; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-6); w = np.eye(3)[k] * e / 2; hh = np.minimum(h, .4 + np.minimum(np.arange(len(X)), np.arange(len(X))[::-1]) * 2.2)[:, None]
        g = [0]                                                        # allège les parties droites
        for i in range(1, len(X) - 1):
            if N[i] @ N[g[-1]] < .9995 or abs(hh[i, 0] - hh[g[-1], 0]) > .3 or np.linalg.norm(X[i] - X[g[-1]]) > 60: g += [i - 1, i] if i - 1 != g[-1] else [i]
        g.append(len(X) - 1); X, N, hh = X[g], N[g], hh[g]; b = .5
        A = [X - N * .9 - w, X + N * (hh - b) - w, X + N * hh - w * .4, X + N * hh + w * .4, X + N * (hh - b) + w, X - N * .9 + w]; m = len(X); q = 6; V = np.stack(A, 1).reshape(-1, 3); U = []
        for i in range(m - 1):
            for r in range(q): s_ = (r + 1) % q; U += [[i * q + r, (i + 1) * q + r, (i + 1) * q + s_], [i * q + r, (i + 1) * q + s_, i * q + s_]]
        for r in range(1, q - 1): U += [[0, r, r + 1], [(m - 1) * q, (m - 1) * q + r + 1, (m - 1) * q + r]]
        M.append(droit((V - V.mean(0), np.array(U)))); M[-1] = bouge(M[-1], V.mean(0))
    return reunir(*M)

def fondre(f, lo, hi, pas, err=.02, lmax=22):
    P, T = droit(contourer(f, lo, hi, pas)); n = len(T); P, T = alleger(P, T, err, lmax); print(f"   {n} -> {len(T)}", flush=True); return P, T
def sur_x(M, y, z, x):                          # local (u, v, w) -> y, z, vers l'arrière (-X)
    return base(M, (x, y, z), (0, -1, 0), (0, 0, 1), (-1, 0, 0))
def pente(M, s, y, n=0.):                       # local (u le long de la pente, v = y, w vers l'intérieur)
    o = S0 + SD * s + SN * n; u, w = np.array([SD[0], 0, SD[1]]), np.array([SN[0], 0, SN[1]]); v = np.cross(w, u); return base(M, (o[0], y, o[1]), u, v, w)
col = lambda b, h, e=2.: lisser([(0, -b), (e, -b), (e, h), (0, h)], .5, 2)
def petite_vis(d=4., L=12, s=7): return vis(d, L, s, 4.4, 1.4)

import suspension_ar_formes as _s; _s.LEGER = True          # petites vis : moins de facettes
M, COUL = {}, {}
def bloc():
    print("peau", flush=True); P, T = droit(contourer(F, (-130, -130, 378), (126, 270, 776), 3.)); print("  ", len(T), flush=True)
    A = rogner(P, T, ouv); B = rogner(*A, lambda p: np.minimum(coupe(p), fenetre(p))); C = rogner(*A, lambda p: -coupe(p))
    M["fhv_paroi"], M["fhv_tranche"] = coque(*B); M["fhv_paroi_retiree"], _ = coque(*C, .03, 30)
    ok = lambda m: (lambda p: np.minimum.reduce([coupe(p) - 1, fenetre(p) - 1, ouv(p) - m])); R = []
    for k, c, h, e, m in ((2, 637.4, 8, 2, 1), (2, 634.9, 8, 2, 1), (1, 252, 7, 2, 1), (1, 176, 5, 2, 1), (1, 214, 5, 2, 1), (0, 60, 4, 1.8, 6), (0, 20, 4, 1.8, 6), (0, 98, 4, 1.8, 4),
                          (2, 497, 7, 2, 1), (2, 494.5, 7, 2, 1), (1, -60, 4, 1.8, 6), (1, 60, 4, 1.8, 6)):
        g = ok(m)
        if k == 1 and abs(c) < 100: g = (lambda g0: lambda p: np.minimum(g0(p), np.minimum(560 - p[:, 2], p[:, 0] + 200)))(g)
        if k == 0: g = (lambda g0: lambda p: np.minimum.reduce([g0(p), np.where((p[:, 1] > 125) | (p[:, 1] < -100), 1, -1), np.where((p[:, 2] > 645) & (p[:, 1] < 125), -1, 1), 250 - p[:, 1]]))(g)
        R.append(nervure(P, T, k, c, h, e, g))
    M["fhv_nervures"] = reunir(*R)
    V = []                                       # vis du plan de joint, avec leur bossage
    for x, y in ((-128, -98), (-128, 98), (112, -90), (112, 0), (112, 90), (-60, -116), (40, -116), (92, 116), (-104, 116)):
        n = np.array([np.sign(x), 0.]) if abs(x) in (128, 112) else np.array([0., np.sign(y)]); o = np.array([x, y]) + n * 6.6
        V.append(("b", bouge(secteur(lisser([(2.2, 630.2), (5.6, 630.2), (5.6, 639.4), (2.2, 639.4)], .5, 2), n=28), (*o, 0)))); V.append(("v", bouge(petite_vis(L=9), (*o, 639.5))))
    M["fhv_bossages"] = reunir(*[m for k, m in V if k == "b"]); M["fhv_vis"] = reunir(*[m for k, m in V if k == "v"])
    # glissières du filtre, encadrement de la fente, collerette d'entrée, siège et grille du recyclage, écoulement d'eau, lugs du couvercle
    G = []
    for s in (-1, 1): G += [pave((-6, s * 107.4, ZF - 1.3), (232, 12.6, 2.4), .4), pave((-6, s * 108.6, ZF + 32.2), (232, 10.2, 2), .4), pave((-6, s * 103.4, ZF + 34), (232, 1.8, 5), .4)]
    G += [pave((104.4, 0, ZF - 1.3), (10.6, 200, 2.4), .4), pave((106, 0, ZF + 32.2), (7.4, 200, 2), .4)]
    G.append(sur_x(cadre(col(2.2, 4., 2.2), 104, 19.5, 5), 0, ZF + 15, -128)); G.append(bouge(cadre(col(2.2, 13, 2.2), 45, 90, 10), (53, 0, 772)))
    G.append(bouge(cadre(lisser([(0, 9), (7, 9), (7, 11.2), (0, 11.2)], .4, 2), 47, 92, 11), (53, 0, 772)))
    G.append(pente(cadre(col(2.2, 6.6), 46, 88, 8), 74, 0)); 
    for i in range(1, 9): G.append(pente(pave((-46 + i * 92 / 9, 0, 1.6), (1.8, 177, 5), .5), 74, 0))
    for i in (-1, 0, 1): G.append(pente(pave((0, i * 44, 2.2), (93, 2.4, 3.4), .5), 74, 0))
    G.append(bouge(tuyau([(0, 0, 0), (0, 0, -14), (0, 0, -26)], [9, 8.6, 8], [6.4, 6.4, 6.4], 32), (55, 222, 383)))
    w = np.array([(-120.2, 115.4), (-113.4, 115.4), (-113.4, 119.4), (-114.4, 119.4)]); n = len(w)          # rampe d'accrochage du clip
    q = np.vstack([np.c_[w, np.full(n, z)] for z in (ZF + 10, ZF + 20)]); G.append(droit((q - q.mean(0), np.array([[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7]] + [t for i in range(4) for t in ([i, (i + 1) % 4, 4 + (i + 1) % 4], [i, 4 + (i + 1) % 4, 4 + i])])))); G[-1] = bouge(G[-1], q.mean(0))
    for z in (ZF - 8, ZF + 38): G.append(pave((-126.5, -119.6, z), (8, 9, 3), .5))                          # chapes et axe de la charnière
    G.append(bouge(secteur([(0.05, ZF - 9), (1.9, ZF - 9), (1.9, ZF + 39), (0.05, ZF + 39)], n=20), (-127, -121, 0)))
    M["fhv_glissieres"] = reunir(*G)
    M["fhv_joint_entree"] = bouge(cadre(lisser([(-.6, 11.25), (7.4, 11.25), (7.4, 20), (-.6, 20)], 1.6, 3), 47, 92, 11), (53, 0, 772))
    # plaque entre le logement du filtre et la volute, avec son pavillon d'entrée
    a = np.radians(np.arange(0, 360, 2.5)); r = np.linspace(40, 180, 1500); D = np.array([r[np.argmax(spirale(r * np.cos(t), r * np.sin(t)) > -2.7)] for t in a])
    O = np.c_[D * np.cos(a), D * np.sin(a)]; open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scad", "filtre_habitacle_ve_plaque.scad"), "w").write(
        "// Fichier produit par outils/filtre_habitacle_ve_formes.py : ne pas modifier à la main.\nFHV_PLAQUE = [" + ",".join("[%.2f,%.2f]" % tuple(p) for p in O) + "];\n")
    M["fhv_pavillon"] = secteur(lisser([(72, 538.3), (66, 538.3), (60.5, 536), (58.4, 530), (60, 530), (61.6, 534.6), (66.4, 536.3), (72, 536.3)], 2.2, 5), n=120)

def volet():
    s0 = 14.; f = lambda p: (lambda x, y, z: uni(1.2, rr2_(x - 60, y, 62, 97, 4, z, 1.2), uni(1.5, cyl(p, 1, (0, 0), 4.6, -113, 113, .6), np.maximum.reduce([np.abs(z - 3.4) - 3.6, np.abs(x - 58) - 54, np.min([np.abs(y - c) for c in (-80, -40, 0, 40, 80)], 0) - .9]), np.maximum.reduce([np.abs(z - 2.6) - 2.8, np.min([np.abs(x - c) for c in (40, 80, 112)], 0) - .9, np.abs(y) - 92]))))(*p.T)
    def rr2_(a, b, A, B, r, z, e): return arrondi2(rr(a, b, A, B, r), np.abs(z) - e, .6)
    M["fhv_volet"] = pente(fondre(f, (-6, -115, -6), (124, 115, 9), 1.5), s0, 0, 11)
    M["fhv_volet_joint"] = pente(cadre(lisser([(-5, -1.25), (3, -1.25), (1.6, -4.3), (-3.4, -4.3)], .8, 3), 51, 91, 7), 74, 0, 11)
    g = lambda p: (lambda x, y, z: uni(2, arrondi2(rr(x - 8, z - 748, 31, 19, 7), np.abs(y - 128.5) - 9.5, 2.2), arrondi2(np.hypot(x + 12, z - 754) - 13, np.abs(y - 130) - 9.5, 1), arrondi2(rr(x - 45, z - 744, 9, 9, 2), np.abs(y - 128) - 7, 1),
        *[arrondi2(np.hypot(x - a, z - b) - 5.6, np.abs(y - 118.9) - 2.4, .6) for a, b in ((-26, 729), (43, 764), (20, 726))]))(*p.T)
    h = lambda p: oter(0, g(p), arrondi2(rr(p[:, 1] - 128, p[:, 2] - 744, 5.4, 7.4, 1.4), 44 - p[:, 0], .2))
    M["fhv_actionneur"] = fondre(h, (-34, 116, 718), (56, 141, 772), 1.1)
    Y = lambda m, x, z: base(m, (x, 121.4, z), (1, 0, 0), (0, 0, -1), (0, 1, 0)); M["fhv_actionneur_vis"] = reunir(*[Y(petite_vis(3.5, 4.8, 5.5), a, b) for a, b in ((-26, 729), (43, 764), (20, 726))])
    M["fhv_actionneur_broches"] = reunir(*[pave((47, 124.6 + 2.3 * i, 744), (9, .7, 1.6), .1) for i in range(4)])

# ---------------------------------------------------------------- couvercle : u = -y, v = z - (ZF + 15), w vers l'arrière ; appui à w = 0 (x = -133,2)
def couvercle():
    def f(p):
        u, v, w = p.T; b = 2.6 * np.clip(1 - (v / 29) ** 2, 0, 1); q = rr(u, v, 114.5, 29, 8)
        d = arrondi2(q, np.abs(w - b * .8 - 1.1) - 1.1, .7); d = uni(.8, d, arrondi2(np.abs(q + 1) - 1, np.abs(w + 1.6) - 2.8, .5))
        d = uni(.8, d, np.maximum(np.abs(rr(u, v, 106, 20.5, 5)) - .8, np.abs(w - b * .8 - 2.2) - .75))                                                    # filet en relief
        d = np.minimum(d, np.maximum.reduce([np.min([np.abs(u - c) for c in range(-90, 91, 30)], 0) - .7, np.abs(v) - 15, w - 1.5, -2.6 - w]))             # raidisseurs au dos
        # clip à œillet, côté +Y (u < 0), et patte de doigt
        a = arrondi2(rr(u + 117.6, v, 1.05, 11, .6), np.abs(w + 12) - 14.2, .4); a = np.maximum(a, -arrondi2(np.abs(v) - 6, np.abs(w + 16) - 5, 1.))
        a = uni(1.2, a, arrondi2(np.abs(u + 115.2) - 3.5, np.maximum(np.abs(v) - 11, np.abs(w - 1.1) - 1.1), .4)); t = np.clip((-w - 23) / 7, 0, 1); a = uni(1, a, np.maximum.reduce([np.abs(u + 117.6 + 4.5 * t) - 1, np.abs(v) - 11, np.abs(w + 27) - 4]))
        d = uni(.8, d, a)
        for c in (-13, 13):                                                                                                                                 # agrafes de charnière en C
            r = np.hypot(u - 121, w + 6.2); k = np.maximum.reduce([np.abs(r - 3.3) - 1.15, np.abs(v - c) - 5, -np.maximum(np.abs(u - 121.6) - 1.7, w + 6.2)])
            d = uni(.8, d, k, np.maximum.reduce([np.abs(u - 118.2) - 1.1 - .3, np.abs(v - c) - 5, np.abs(w + 1.8) - 3.8]), np.maximum.reduce([np.abs(u - 115.5) - 3.8, np.abs(v - c) - 5, np.abs(w - 1) - 1]))
        return d
    M["fhv_couvercle"] = sur_x(fondre(f, (-126, -31, -33), (127, 31, 6), 1.0), 0, ZF + 15, -133.2)
    M["fhv_couvercle_joint"] = sur_x(cadre(lisser([(-2.6, -1.15), (3.4, -1.15), (3.4, 1.3), (-2.6, 1.3)], .3, 2), 105.2, 20.6, 5.5), 0, ZF + 15, -133.2)

def fleche(P, W, l=9., tete=30., e=1.6, n=40, coupe_=0.):
    """flèche plate le long de la courbe P, large suivant W"""
    C, x = courbe(P, n); s = np.r_[x[:-1], x[-1]]; t = np.gradient(C, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); L = x[-1]; X = []
    for a in np.r_[np.linspace(0, L - tete, n), L - tete + .01, np.linspace(L - tete + 4, L - .3, 6)]:
        c = np.array([np.interp(a, x, C[:, k]) for k in range(3)]); d = np.array([np.interp(a, x, t[:, k]) for k in range(3)]); w = np.asarray(W, float) - d * (np.asarray(W, float) @ d); w /= np.linalg.norm(w); m = np.cross(d, w)
        h = l * min(1, .55 + .45 * a / (L * .3)) if a <= L - tete else (L - a) / tete * l * 2.1; X.append([c - w * h - m * e / 2, c + w * h - m * e / 2, c + w * h + m * e / 2, c - w * h + m * e / 2])
    V = np.array(X).reshape(-1, 3); q = len(X); U = [[0, 2, 1], [0, 3, 2], [4 * q - 4, 4 * q - 3, 4 * q - 2], [4 * q - 4, 4 * q - 2, 4 * q - 1]]
    for i in range(q - 1):
        for r in range(4): s_ = (r + 1) % 4; U += [[4 * i + r, 4 * i + s_, 4 * i + 4 + s_], [4 * i + r, 4 * i + 4 + s_, 4 * i + 4 + r]]
    o = V.mean(0); return bouge(droit((V - o, np.array(U))), o)
def air():
    M["fhv_air_entree"] = reunir(*[fleche([(74, y, 905), (70, y, 870), (62, y, 830), (52, y, 789)], (0, 1, 0), 11, 36, n=24) for y in (-46, 46)],
                                 fleche([(76, 46, 745), (72, 46, 700), (64, 46, 655), (60, 46, 624)], (1, 0, -.1), 9, 32, n=24))
    th = np.radians(np.linspace(125, 350, 24)); R = (75.4 + 83 + 41 * ((np.degrees(th) - 30) % 360) / 330 - 2.4) / 2
    M["fhv_air_volute"] = fleche(np.vstack([np.c_[R * np.cos(th), R * np.sin(th), np.full(24, 497.)], [(98, 20, 498), (92, 60, 500), (72, 105, 504), (40, 145, 508), (18, 172, 510)]]), (0, 0, 1), 12, 40, n=90)
    M["fhv_air_sortie"] = reunir(*[fleche([(x, 236, z), (x, 280, z), (x, 334, z)], (1, 0, 0) , 9, 30, n=12) for x, z in ((50, 450), (50, 570), (-50, 450), (-50, 570))])

# ---------------------------------------------------------------- aérosol (axe Z, posé à z = 0)
def aerosol():
    R = 26.2; T = lambda P, r=.8, k=4: secteur(lisser(P, r, k), n=96)
    M["fhv_aerosol_corps"] = T([(.05, 7), (12, 5), (20, 3), (23.6, .6), (R, 0, .5), (R + .9, 1.6), (R + .9, 3.4), (R, 4.8), (R, 168), (R + .5, 169.5), (R + .5, 171.6), (24.4, 173.5, 1), (22.6, 178, 5), (17, 184.5, 4), (15.8, 186), (15.8, 187), (.05, 187)], .8)
    M["fhv_aerosol_metal"] = reunir(T([(12, 186.6), (16.8, 186.6), (17.3, 188.2), (16.8, 190), (14.6, 190.2), (13.6, 187.6), (5, 187.4), (4.6, 193.4), (.05, 193.4), (.05, 186.6)], .6))
    f = lambda p: (lambda x, y, z: oter(.8, uni(2.5, arrondi2(np.hypot(x, y) - (15.6 - .055 * (z - 190)), np.abs(z - 200) - 9.6, 2), arrondi2(rr(x - 2, y, 13, 7.5, 5), np.abs(z - 213 - .16 * x) - 6, 2.5), arrondi2(np.hypot(y, z - 213) - 4.4, np.abs(x - 15) - 7, .8)),
        arrondi2(np.hypot(x + 6, (z - 226)) - 9, np.abs(y) - 30, .5), arrondi2(np.hypot(x, y) - 11.6, z - 197, .5), np.hypot(y, z - 213) - 1.95 + np.maximum(14 - x, 0)))(*p.T)
    M["fhv_aerosol_diffuseur"] = fondre(f, (-17, -17, 189), (24, 17, 222), 1.)
    C, _ = courbe([(14.4, 0, 213), (30, 0, 213), (60, 1, 214), (100, 8, 205), (128, 26, 170), (122, 58, 128), (92, 82, 96), (56, 92, 74)], 70); M["fhv_aerosol_canule"] = tuyau(C, 1.75, 1.1, 14)
    d = C[-1] - C[-2]; d /= np.linalg.norm(d); u = np.cross(d, (0, 0, 1)); u /= np.linalg.norm(u)
    M["fhv_aerosol_embout"] = base(secteur(lisser([(1.8, -8), (2.9, -8), (2.9, 4), (3.6, 5), (3.6, 9), (2.6, 12), (.05, 12.6), (.05, .1), (1.8, .1)], .5, 3), n=28), C[-1], u, np.cross(d, u), d)

if __name__ == "__main__":
    for f in (bloc, volet, couvercle, air, aerosol): print(f.__name__, flush=True); f()
    for k, v in M.items(): print(k, len(v[1]))
    sortie(M, "filtre_habitacle_ve_formes.scad", "filtre_habitacle_ve_formes.py", COUL)
