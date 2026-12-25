#!/usr/bin/env python3
"""Pièces de fonderie, disque et tôles de la vue « freinage_avant ».

    python3 outils/freinage_formes.py            # écrit scad/freinage_avant_formes.scad
    python3 outils/freinage_formes.py etrier     # refait une seule pièce (les autres viennent du cache)

Repère véhicule centré sur le disque : X vers l'avant, Y vers la roue (extérieur), Z vers le haut ; axe de roue = Y.
Une pièce de fonderie est décrite par un champ de distance (volumes simples réunis avec un congé), puis maillée
par contourage dual : les alésages et les faces usinées gardent des arêtes nettes, les congés restent galbés.
"""
import os, pickle, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import revolution, scad_module, reunir
from portiere_formes import alleger
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, "..", "scad", "freinage_avant_formes.scad")
CACHE = os.environ.get("FREIN_CACHE", "/tmp/freinage_formes.pkl")

# ================================================================ champs de distance (négatif = matière)
def arrondi2(a, b, r):
    """intersection de deux distances avec arête arrondie de rayon r"""
    return np.minimum(np.maximum(a, b) + r, 0) + np.hypot(np.maximum(a + r, 0), np.maximum(b + r, 0)) - r
def cyl(p, axe, c, r, h0, h1, rr=.01):
    """cylindre d'axe 0, 1 ou 2 ; c : centre dans les deux autres coordonnées (ordre croissant)"""
    u, v = [i for i in range(3) if i != axe]
    return arrondi2(np.hypot(p[:, u] - c[0], p[:, v] - c[1]) - r, np.abs(p[:, axe] - (h0 + h1) / 2) - (h1 - h0) / 2, rr)
def boite(p, lo, hi, r=.01):
    lo, hi = np.array(lo, float), np.array(hi, float); q = np.abs(p - (lo + hi) / 2) - (hi - lo) / 2 + r
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r
def fuseau(x, z, a, b, ra, rb):
    """contour effilé : disques de rayon ra en a et rb en b, reliés"""
    a, b = np.array(a, float), np.array(b, float); d = b - a; L2 = d @ d
    t = np.clip(((x - a[0]) * d[0] + (z - a[1]) * d[1]) / L2, 0, 1)
    return np.hypot(x - a[0] - t * d[0], z - a[1] - t * d[1]) - ra - (rb - ra) * t
def plaque(d2, y, y0, y1, r=.01): return arrondi2(d2, np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2, r)
def barre(p, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float); d = b - a; t = np.clip((p - a) @ d / (d @ d), 0, 1)
    return np.linalg.norm(p - a - t[:, None] * d, axis=1) - ra - (rb - ra) * t
def polygone(x, z, V):
    V = np.array(V, float); W = np.roll(V, -1, 0); d = np.full(len(x), 1e9); s = np.ones(len(x))
    for a, b in zip(V, W):
        e = b - a; wx, wz = x - a[0], z - a[1]; t = np.clip((wx * e[0] + wz * e[1]) / (e @ e), 0, 1)
        d = np.minimum(d, (wx - e[0] * t) ** 2 + (wz - e[1] * t) ** 2)
        c1, c2, c3 = z >= a[1], z < b[1], e[0] * wz > e[1] * wx
        s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
    return s * np.sqrt(d)
def uni(k, *d):
    """réunion avec congé d'environ k mm"""
    r = d[0]
    for e in d[1:]:
        h = np.maximum(k - np.abs(r - e), 0) / k; r = np.minimum(r, e) - h ** 3 * k / 6
    return r
def oter(k, a, *d):
    for e in d: a = -uni(k, -a, e) if k else np.maximum(a, -e)
    return a

# ================================================================ contourage dual
def contourer(f, lo, hi, pas):
    lo, hi = np.array(lo, float) - 1.37 * pas, np.array(hi, float) + 1.61 * pas
    n = np.ceil((hi - lo) / pas).astype(int) + 1; ax = [lo[i] + pas * np.arange(n[i]) for i in range(3)]
    G = np.stack(np.meshgrid(*ax, indexing="ij"), -1).reshape(-1, 3)
    D = np.concatenate([f(G[i:i + 200000]) for i in range(0, len(G), 200000)]).reshape(n); S = D < 0
    m = n - 1; A = np.zeros((*m, 3, 3)); B = np.zeros((*m, 3)); C = np.zeros((*m, 3)); N = np.zeros(m); quads = []
    for k in range(3):
        u, v = (k + 1) % 3, (k + 2) % 3
        s0 = [slice(None)] * 3; s1 = [slice(None)] * 3; s0[k] = slice(None, -1); s1[k] = slice(1, None)
        I = np.argwhere(S[tuple(s0)] != S[tuple(s1)]); J = I.copy(); J[:, k] += 1
        a = lo + pas * I; b = lo + pas * J; sa = S[tuple(I.T)]
        for _ in range(12):                                            # dichotomie : point exact de l'arête
            c = (a + b) / 2; w = (f(c) < 0) == sa; a[w] = c[w]; b[~w] = c[~w]
        x = (a + b) / 2; g = np.stack([f(x + h) - f(x - h) for h in np.eye(3) * .004], 1); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
        cel = []
        for du, dv in ((0, 0), (1, 0), (1, 1), (0, 1)):
            q = I.copy(); q[:, u] -= du; q[:, v] -= dv; cel.append(q); t = tuple(q.T)
            np.add.at(A, t, g[:, :, None] * g[:, None, :]); np.add.at(B, t, g * (g * x).sum(1, keepdims=True)); np.add.at(C, t, x); np.add.at(N, t, 1)
        quads.append((cel, sa))
    act = N > 0; ids = np.full(m, -1); ids[act] = np.arange(act.sum()); c = C[act] / N[act][:, None]; a = A[act]; b = B[act] - np.einsum("nij,nj->ni", a, c)
    w, U = np.linalg.eigh(a); wi = np.where(w > .08 * w[:, -1:], 1 / np.maximum(w, 1e-12), 0)
    P = c + np.einsum("nij,nj,nkj,nk->ni", U, wi, U, b)
    o = lo + pas * np.argwhere(act); P = np.clip(P, o - .15 * pas, o + 1.15 * pas); T = []
    for cel, sa in quads:
        q = np.stack([ids[tuple(e.T)] for e in cel], 1); q[~sa] = q[~sa][:, ::-1]
        d1 = np.linalg.norm(P[q[:, 0]] - P[q[:, 2]], axis=1) <= np.linalg.norm(P[q[:, 1]] - P[q[:, 3]], axis=1)
        T += [np.where(d1[:, None], q[:, [0, 1, 2]], q[:, [0, 1, 3]]), np.where(d1[:, None], q[:, [0, 2, 3]], q[:, [1, 2, 3]])]
    return P, np.vstack(T)
def fondre(f, lo, hi, pas, err=.004, lmax=16):
    P, T = contourer(f, lo, hi, pas); n = len(T); P, T = alleger(P, T, err, lmax); v = P[T]
    vol = np.einsum("ij,ij->i", v[:, 0], np.cross(v[:, 1], v[:, 2])).sum() / 6
    if vol < 0: T = T[:, ::-1]
    print(f"   {n} -> {len(T)} triangles, {abs(vol) / 1000:.1f} cm3"); return P, T

# ================================================================ cotes communes
PX, PR = 122, 27                       # axe du piston, rayon du piston
GX, GZ = 138, 84                       # colonnettes de guidage
LX, LZ = 78, 62                        # vis de fixation du support
DOS = 31.4                             # dos des plaquettes, cale comprise
def roue(p): return np.hypot(p[:, 0], p[:, 2])

def etrier(p):
    x, y, z = p.T; az = np.abs(z); q = np.stack([x, y, az], 1); R = roue(p)
    corps = cyl(p, 1, (PX, 0), 35.5, -88, -38, 7)
    joue = plaque(arrondi2(arrondi2(az - 47 + (168 - x) * .16, x - 172, 6), 118 - x, 6), y, -70, -39, 5)
    pont = arrondi2(arrondi2(np.abs(R - 162) - 7, az - 49 + 3 * np.cos(y / 22), 5), np.abs(y + 10.5) - 57, 5)
    doigts = plaque(np.maximum(arrondi2(az - 49 + (166 - x) * .12, 95 - x, 9), -(np.where(x < 112, az, np.hypot(x - 112, z)) - 17)), y, DOS + .1, 46.5, 4)
    doigts = arrondi2(doigts, R - 169, 4)
    oreille = plaque(fuseau(x, az, (PX + 3, 26), (GX, GZ), 17, 12.5), y, -72, -62, 3)
    d = uni(11, corps, joue); d = uni(9, d, pont); d = uni(8, d, doigts); d = uni(9, d, oreille)
    d = uni(5, d, barre(q, (168.3, -50, 31), (168.3, 34, 31), 4.2, 3.4))                         # nervures du pont
    d = uni(6, d, barre(q, (PX + 4, -84, 22), (GX - 4, -71, 66), 5, 3.5))                        # nervures des oreilles
    d = uni(5, d, cyl(p, 2, (108, -76), 8, 20, 42, 1.5), cyl(p, 1, (128, -10), 11, -93, -76, 1.5))   # purge, arrivée
    d = oter(3, d, plaque(arrondi2(az - 17, np.abs(y - 1) - 15, 6), x, 140, 190))                     # fenêtre
    d = arrondi2(d, DOS + .1 - np.where((x < 154) & (y > 0), y, 1e3), .01)
    # usinages : alésage, gorge du joint carré, logement du soufflet, perçages
    d = oter(0, d, cyl(p, 1, (PX, 0), PR + .1, -78, -20), cyl(p, 1, (PX, 0), 30.4, -50, -46), cyl(p, 1, (PX, 0), 32.3, -42, -20),
             cyl(p, 1, (128, -10), 5.1, -100, -70), cyl(p, 2, (108, -76), 3.6, 14, 60), cyl(q, 1, (GX, GZ), 4.4, -80, -50))
    return oter(0, d, cyl(q, 1, (GX, GZ), 9.6, -90, -72), cyl(p, 1, (128, -10), 9, -100, -92.6))

def support(p):
    x, y, z = p.T; az = np.abs(z); q = np.stack([x, y, az], 1); R = roue(p)
    patte = cyl(q, 1, (LX, LZ), 14, -58, -44, 2.5)
    bras = plaque(fuseau(x, az, (LX, LZ), (120, 74), 12, 9.5), y, -54, -43, 3.5)
    trav = plaque(fuseau(x, az, (73, 0), (LX - 1, LZ), 8, 10), y, -56, -46, 3.5)
    butee = arrondi2(boite(q, (104, -45, 64), (157, 33, 83), 5), R - 173, 5)
    douille = cyl(q, 1, (GX, GZ), 10, -42, 10, 2)
    d = uni(9, patte, bras); d = uni(8, d, trav); d = uni(8, d, butee); d = uni(5, d, douille)
    d = uni(6, d, plaque(fuseau(x, az, (110, 71), (92, 58), 7.5, 6.5), y, 18, 30.8, 3))
    d = uni(6, d, plaque(fuseau(x, az, (92, 58), (88, 0), 6.5, 6), y, 18, 30.8, 3))
    d = oter(1.5, d, plaque(R - 152.6, y, -15.8, 15.8, 1.5), boite(p, (96, -44, -63.9), (170, 34, 63.9)))   # passage du disque et des plaquettes
    d = oter(0, np.maximum(d, -58 - y), cyl(q, 1, (GX, GZ), 10.6, -62, -42), boite(q, (117.1, -60, 40), (130.9, 40, 75.1)))                                      # glissières des plaquettes
    return oter(0, d, cyl(q, 1, (GX, GZ), 5.7, -60, 3), cyl(q, 1, (LX, LZ), 5.9, -70, -30))

COS, SIN = np.cos(np.radians(125)), np.sin(np.radians(125))      # capteur ABS : vers l'arrière et le haut
def pivot(p):
    x, y, z = p.T; az = np.abs(z); q = np.stack([x, y, az], 1)
    d = cyl(p, 1, (0, 0), 48, -73, -37.6, 4)
    d = uni(14, d, plaque(fuseau(x, az, (28, 26), (LX, LZ), 15, 13), y, -72, -58.2, 3))
    d = uni(16, d, barre(p, (0, -62, 40), (-4, -84, 120), 19, 15)); d = uni(10, d, boite(p, (-11, -106, 108), (3, -66, 178), 4))
    d = uni(16, d, barre(p, (0, -60, -40), (0, -68, -112), 19, 16)); d = uni(6, d, cyl(p, 2, (0, -68), 18, -136, -108, 3))
    d = uni(14, d, barre(p, (-38, -62, -16), (-118, -80, -34), 14, 10)); d = uni(6, d, cyl(p, 2, (-122, -80), 13, -44, -24, 2.5))
    r = x * COS + z * SIN; t = -x * SIN + z * COS; e = np.stack([r, y, t], 1)
    d = uni(7, d, boite(e, (47, -91, -20), (71.4, -62, 12), 4))                                          # bossage du capteur
    d = oter(0, np.maximum(d, y + 37.6), cyl(q, 1, (LX, LZ), 16, -58.2, -30), cyl(q, 1, (LX, LZ), 13, -90, -72.2))
    trous = [cyl(p, 1, (0, 0), 30.5, -120, -20), cyl(p, 1, (0, 0), 44, -120, -72), cyl(q, 1, (LX, LZ), 6.6, -90, -40), cyl(p, 2, (0, -68), 9, -150, -100),
             cyl(p, 2, (-122, -80), 6.5, -60, 0), cyl(p, 0, (-95, 125), 6.3, -40, 40), cyl(p, 0, (-95, 162), 6.3, -40, 40), cyl(e, 0, (-81, 0), 7.2, 30, 90), cyl(e, 0, (-81, -15), 2.6, 55, 90)]
    for a in (90, 200, 300): trous.append(cyl(p, 1, (47 * np.cos(np.radians(a)), 47 * np.sin(np.radians(a))), 2.6, -55, -30))
    return oter(0, d, *trous)

# plaquette extérieure (côté doigts) ; l'intérieure est son image par rapport au plan du disque
def contour_support(x, z):
    az = np.abs(z); R = np.hypot(x, z)
    c = arrondi2(arrondi2(az - 62, R - 149, 5), 98.5 + .0014 * z * z - x, 3)
    return uni(3, c, arrondi2(az - 73, np.abs(x - 124) - 6, 1.2))
def plaque_acier(p):
    x, y, z = p.T
    d = plaque(contour_support(x, z), y, 25.1, 30.6, .5)
    return oter(0, d, cyl(p, 1, (124, 26), 4, 29.4, 40), cyl(p, 1, (124, -26), 4, 29.4, 40))
def garniture(p):
    x, y, z = p.T; az = np.abs(z); R = np.hypot(x, z)
    d = plaque(arrondi2(arrondi2(az - 57.5, R - 147.5, 4), 102.5 + .0012 * z * z - x, 3), y, 14.2, 25.2)
    d = np.maximum(d, (az * .94 - y * .34) - (50 * .94 - 14.2 * .34))                                    # chanfreins d'entrée et de sortie
    return oter(0, d, boite(np.stack([x, y, z - (x - 124) * .12], 1), (90, 0, -1.5), (160, 22.6, 1.5), .4))   # rainure de dépoussiérage

# ================================================================ disque ventilé et tôle de protection
def tourner_y(M): P, T = M; return P[:, [0, 2, 1]] * [1, 1, -1], T
def prisme(C, y0, y1):
    """contour convexe ou étoilé (x, z) entre deux plans y"""
    C = np.array(C, float); n = len(C); P = np.vstack([np.c_[C[:, 0], np.full(n, y0), C[:, 1]], np.c_[C[:, 0], np.full(n, y1), C[:, 1]]]); T = []
    for i in range(n): j = (i + 1) % n; T += [[i, j, n + j], [i, n + j, n + i]]
    m = n // 2                                                      # contour fait de deux rives : bande de quadrilatères
    for i in range(m - 1): a, b, c, d = i, i + 1, n - 2 - i, n - 1 - i; T += [[a, c, b], [a, d, c], [n + a, n + b, n + c], [n + a, n + c, n + d]]
    return P, np.array(T)
def droit(M):
    P, T = M; v = P[T]; return (P, T[:, ::-1]) if np.einsum("ij,ij->i", v[:, 0], np.cross(v[:, 1], v[:, 2])).sum() < 0 else (P, T)
def disque():
    c = lambda P, n=180: droit(tourner_y(revolution(P, n)))
    ext = c([(69.5, 6), (69.5, 29.1), (70.5, 30), (75, 30), (76, 29), (76, 17.5), (75, 16.4), (75, 14.6), (76.6, 13.4), (89, 13.4), (90.5, 14), (149, 14), (150, 13), (150, 5.8), (149.2, 5), (78, 5), (76, 6)])
    int_ = c([(86, -5.8), (86.8, -5), (149.2, -5), (150, -5.8), (150, -13), (149, -14), (89, -14), (86, -12)])
    A = []
    for k in range(37):
        r = np.linspace(88, 149, 9); a = np.radians(k * 360 / 37 + 26 * ((r - 88) / 60) ** .9); e = np.array([1.2, 2.1, 2.4, 2.5, 2.6, 2.7, 2.7, 2.6, 2.3]) / r
        A.append(droit(prisme(np.r_[np.c_[r * np.cos(a - e), r * np.sin(a - e)], np.c_[r * np.cos(a + e), r * np.sin(a + e)][::-1]], -5.2, 5.2)))
    return reunir(ext, int_, *A)
def pistes():
    """surface usinée : très fines ondes concentriques laissées par l'outil"""
    r = np.linspace(92, 148.6, 25); h = 14.10 + .06 * (np.arange(25) % 2); S = []
    for s in (1, -1): S.append(droit(tourner_y(revolution([(92, 13.9 * s)] + [(a, b * s) for a, b in zip(r, h)] + [(148.6, 13.9 * s)], 180))))
    return reunir(*S)
def tole():
    """déflecteur embouti : tôle de 1 mm, pied tombé, nervures rayonnantes, bord relevé, découpe à l'étrier"""
    n = 150; Th = np.radians(np.linspace(53, 307, n)); r0 = np.r_[56, 57.5, 59, 61, 63.5, 66, 68, 70, 73, 78, 84, 90, 96, 102, 108, 114, 120, 126, 132, 137, 141, 144.5, 147.5, 150, 152, 153.2, 153.6]
    ss = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1)); m = len(r0)
    bout = np.minimum(Th - Th[0], Th[-1] - Th[0] - (Th - Th[0])) * 150; u = np.clip(1 - bout / 22, 0, 1); rext = 153.6 - 22 * (1 - np.sqrt(1 - u ** 2 * .999))
    R = 56 + (r0[None, :] - 56) * ((rext - 56) / (153.6 - 56))[:, None]; T_ = np.repeat(Th[:, None], m, 1)
    Y = -36.9 + 12.4 * ss(57, 70, R) - 2.2 * ss(96, 101, R) * (1 - ss(110, 115, R)) + 7.5 * ss(146, 153.6, R) ** 1.4
    for a in np.radians([82, 118, 154, 206, 242, 278]):
        d = np.abs(R * np.sin(T_ - a)); Y -= 3 * (1 - ss(2.5, 8, d)) * ss(74, 82, R) * (1 - ss(134, 142, R)) * (np.cos(T_ - a) > 0)
    X = np.stack([R * np.cos(T_), Y, R * np.sin(T_)], -1); N = np.cross(np.gradient(X, axis=0), np.gradient(X, axis=1)); N /= np.linalg.norm(N, axis=2, keepdims=True)
    P = np.vstack([(X + N * .5).reshape(-1, 3), (X - N * .5).reshape(-1, 3)]); q = n * m; T = []
    for i in range(n - 1):
        for j in range(m - 1): a, b, c, d = i * m + j, (i + 1) * m + j, (i + 1) * m + j + 1, i * m + j + 1; T += [[a, b, c], [a, c, d], [q + a, q + c, q + b], [q + a, q + d, q + c]]
    B = [i * m for i in range(n)] + [(n - 1) * m + j for j in range(1, m)] + [i * m + m - 1 for i in range(n - 2, -1, -1)] + [j for j in range(m - 2, 0, -1)]
    for a, b in zip(B, B[1:] + B[:1]): T += [[a, q + b, b], [a, q + a, q + b]]
    return alleger(*droit((P, np.array(T))), .0006, 26)

PIECES = {
    "etrier": (lambda: fondre(etrier, (85, -94, -98), (174, 48, 98), 1.7, .012), "corps d'étrier flottant, fonte"),
    "support": (lambda: fondre(support, (63, -59, -96), (158, 35, 96), 1.7, .012), "support d'étrier, fonte"),
    "pivot": (lambda: fondre(pivot, (-137, -108, -138), (93, -36, 180), 3.2, .02, 40), "pivot, contexte"),
    "plaque": (lambda: fondre(plaque_acier, (96, 24, -75), (151, 32, 75), 1.5, .001, 30), "support acier de plaquette extérieure"),
    "garniture": (lambda: fondre(garniture, (100, 14, -60), (150, 26, 60), 1.5, .001, 30), "garniture de plaquette extérieure"),
    "disque": (disque, "disque ventilé : deux joues, 37 ailettes incurvées, paroi du bol"),
    "pistes": (pistes, "pistes de frottement usinées"),
    "tole": (tole, "tôle de protection emboutie"),
}
if __name__ == "__main__":
    M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for k, (f, _) in PIECES.items():
        if k not in M or not sys.argv[1:] or k in sys.argv[1:]: print(k, flush=True); M[k] = f(); print("  ", len(M[k][1]), "triangles")
    pickle.dump(M, open(CACHE, "wb"))
    with open(SORTIE, "w") as s:
        s.write("// Écrit par outils/freinage_formes.py : ne pas modifier à la main.\n")
        for k, (_, c) in PIECES.items(): s.write(scad_module("fa_m_" + k, M[k], c))
