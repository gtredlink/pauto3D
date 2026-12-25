#!/usr/bin/env python3
"""Portière avant gauche ouverte en couches, découpée dans la surface de la berline (outils/carrosserie.py), pour la vue
« carrosserie_portiere ».

    python3 outils/portiere_formes.py            # écrit scad/portiere_formes.scad
    python3 outils/portiere_formes.py --stl DIR  # écrit aussi des STL de contrôle

Toutes les tôles, le film et la garniture sont des nappes y = f(x, z) : un contour et des ajours donnés par distance signée,
des emboutis donnés par des marches douces de cette distance, un maillage affiné là où la nappe tourne, puis une épaisseur.
Repère véhicule : x vers l'avant, y vers la gauche (extérieur de la porte), z vers le haut, mm.
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import *
import carrosserie as ca
from carrosserie_panneaux import Peau, dist, coque, ferme, retroviseur, chaines

PLAN, RAIL_X, TAMB = 768.0, -1180.0, (-1052.0, 610.0)          # plan de la doublure ; axe du rail ; axe du tambour (x, z)
zb = lambda x: 935 - (np.asarray(x) + 718) * .0268               # ligne de ceinture
HAUT = [(-745, 992), (-770, 1004), (-854, 1047), (-949, 1098), (-1048, 1153), (-1150, 1207), (-1253, 1257), (-1356, 1301), (-1458, 1334), (-1558, 1356), (-1658, 1369), (-1690, 1372)]


def ss(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


rampe = lambda a, b, v: np.clip((v - a) / (b - a), 0, 1)


def arr(pts, r):
    """polygone aux angles arrondis (rayon r, ou un rayon par sommet)"""
    P = np.asarray(pts, float); n = len(P); r = np.broadcast_to(r, (n,)); out = []
    for i in range(n):
        a, b, c = P[i - 1], P[i], P[(i + 1) % n]; u, v = a - b, c - b; lu, lv = np.linalg.norm(u), np.linalg.norm(v); u, v = u / lu, v / lv
        th = np.arccos(np.clip(u @ v, -1, 1)); d = min(r[i] / np.tan(th / 2), lu * .48, lv * .48) if r[i] else 0
        if d < .5 or th > 3.0: out.append(b); continue
        rr = d * np.tan(th / 2); o = b + (u + v) / np.linalg.norm(u + v) * rr / np.sin(th / 2); p, q = b + u * d - o, b + v * d - o
        k = max(2, int(np.ceil((np.pi - th) / .3))); a0 = np.arctan2(p[1], p[0]); da = (np.arctan2(q[1], q[0]) - a0 + np.pi) % (2 * np.pi) - np.pi
        out += [o + rr * np.array([np.cos(a0 + da * t), np.sin(a0 + da * t)]) for t in np.linspace(0, 1, k + 1)]
    return np.array(out)


def decale(P, d):
    """polygone décalé de d vers l'extérieur (d scalaire ou par sommet)"""
    P = np.asarray(P, float); e = np.roll(P, -1, 0) - P; e /= np.linalg.norm(e, axis=1, keepdims=True); s = np.sign(np.sum(P[:, 0] * np.roll(P[:, 1], -1) - P[:, 1] * np.roll(P[:, 0], -1)))
    n = np.c_[e[:, 1], -e[:, 0]] * s; m = n + np.roll(n, 1, 0); m /= np.maximum((m * n).sum(1, keepdims=True), .5); return P + m * np.reshape(d, (-1, 1))


def echant(P, pas, clos=True):
    """points régulièrement espacés sur une ligne, puis adoucis"""
    P = np.asarray(P, float); P = np.vstack([P, P[:1]]) if clos else P; s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    n = int(np.ceil(s[-1] / pas)); t = np.linspace(0, s[-1], n + 1)[:-1 if clos else None]; return np.stack([np.interp(t, s, P[:, k]) for k in range(P.shape[1])], 1)


poly = lambda p, r=0: (lambda A: (lambda uv: dist(A, uv)))(arr(p, r))
cercle = lambda x, z, r: (lambda uv: r - np.hypot(uv[:, 0] - x, uv[:, 1] - z))
rect = lambda x, z, l, h, r: poly([(x - l / 2, z - h / 2), (x + l / 2, z - h / 2), (x + l / 2, z + h / 2), (x - l / 2, z + h / 2)], r)
def seg(a, b, r):
    a, b = np.array(a, float), np.array(b, float); d = b - a
    return lambda uv: r - np.linalg.norm(uv - a - np.clip(((uv - a) @ d) / (d @ d), 0, 1)[:, None] * d, axis=1)
moins = lambda s, *h: (lambda uv: np.min([s(uv)] + [-k(uv) for k in h], 0))


def alleger(P, T, err, lmax=70):
    """supprime les sommets intérieurs inutiles (quadriques d'erreur, fusion vers un voisin existant) sans toucher au bord"""
    import heapq
    T = [list(map(int, t)) for t in T]; V = [set() for _ in P]; Q = np.zeros((len(P), 4, 4)); fixe = {i for e in bord(np.array(T)) for i in e}
    n = np.cross(P[[t[1] for t in T]] - P[[t[0] for t in T]], P[[t[2] for t in T]] - P[[t[0] for t in T]]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    for i, t in enumerate(T):
        h = np.r_[n[i], -n[i] @ P[t[0]]]; K = np.outer(h, h)
        for a in t: V[a].add(i); Q[a] += K
    vif = np.ones(len(T), bool); mort = set(); tas = []; H = np.c_[P, np.ones(len(P))]; L = [tuple(p) for p in P]
    def voisins(a): return {b for i in V[a] for b in T[i]} - {a}
    def proposer(a):
        if a in fixe or a in mort: return
        b = list(voisins(a)); K = Q[a] + Q[b]; c = np.einsum("ni,nij,nj->n", H[b], K, H[b])
        for x, y in zip(b, c):
            if y < err: heapq.heappush(tas, (float(y) + 1e-6 * float(np.linalg.norm(P[a] - P[x])), a, x))
    def nor(a, b, c):
        u = (b[0] - a[0], b[1] - a[1], b[2] - a[2]); v = (c[0] - a[0], c[1] - a[1], c[2] - a[2]); m = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]); l = (m[0] ** 2 + m[1] ** 2 + m[2] ** 2) ** .5
        w = (b[0] - c[0], b[1] - c[1], b[2] - c[2]); g = max(u[0] ** 2 + u[1] ** 2 + u[2] ** 2, v[0] ** 2 + v[1] ** 2 + v[2] ** 2, w[0] ** 2 + w[1] ** 2 + w[2] ** 2); return m, l, g
    for a in range(len(P)): proposer(a)
    while tas:
        c, a, b = heapq.heappop(tas)
        if a in mort or b in mort: continue
        na = voisins(a)
        if b not in na or len(na & voisins(b)) != 2: continue
        h = H[b]; c2 = float(h @ (Q[a] + Q[b]) @ h)
        if c2 > err: continue
        ok = True
        for i in V[a]:
            if b in T[i]: continue
            t = [b if x == a else x for x in T[i]]; m, l, g = nor(L[t[0]], L[t[1]], L[t[2]]); m0, l0, g0 = nor(*[L[x] for x in T[i]])
            if m[1] <= 0 or l < .06 * g and l / g < .8 * l0 / g0 or g > lmax ** 2 or m[0] * m0[0] + m[1] * m0[1] + m[2] * m0[2] < .9 * l * l0: ok = False; break
        if not ok: continue
        for i in list(V[a]):
            if b in T[i]:
                vif[i] = False
                for x in T[i]: V[x].discard(i)
            else: T[i] = [b if x == a else x for x in T[i]]; V[b].add(i)
        V[a] = set(); mort.add(a); Q[b] += Q[a]; proposer(b)
        for x in voisins(b): proposer(x)
    T = np.array(T)[vif]; u, inv = np.unique(T, return_inverse=True); return P[u], inv.reshape(-1, 3)


def nappe(s, f, e, pas=30, tol=.4, lmin=4.5, fin=11, passes=7, plis=(), leger=.012):
    """tôle fermée d'épaisseur e, de contour s(uv) > 0, posée sur y = f(uv) ; plis : [(champ, valeurs)] suivis par
    des arêtes du maillage, pour des emboutis nets ; renvoie aussi la peau"""
    x0, x1, z0, z1 = -1760, -600, 240, 1420; nx, nz = int((x1 - x0) / pas), int((z1 - z0) / pas); X, Z = np.meshgrid(np.linspace(x0, x1, nx + 1), np.linspace(z0, z1, nz + 1), indexing="ij")
    i = np.arange((nx + 1) * (nz + 1)).reshape(nx + 1, nz + 1); a, b, c, d = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel(); alt = ((np.arange(len(a)) // nz + np.arange(len(a)) % nz) % 2)[:, None] > 0
    T = np.vstack([np.where(alt, np.c_[a, c, b], np.c_[a, d, b]), np.where(alt, np.c_[a, d, c], np.c_[d, c, b])])
    p = Peau(np.c_[X.ravel(), 0 * X.ravel(), Z.ravel()], T, np.zeros(len(T), int)); q = lambda P: P[:, [0, 2]]
    def garder(ok): u, inv = np.unique(p.T[ok], return_inverse=True); p.P, p.T, p.tag = p.P[u], inv.reshape(-1, 3), p.tag[ok]
    def couper(c, g):
        v = c(q(p.P)) - g; v[np.abs(v) < .45] = 0; U, _ = p._aretes(); w = v[U]; mq = w[:, 0] * w[:, 1] < 0; t = np.zeros(len(U)); t[mq] = w[mq, 0] / (w[mq, 0] - w[mq, 1]); p.diviser(mq, t)
    for k in range(3 if plis else 0):                              # maille de 30 à 15 mm le long des plis, puis coupe
        U, _ = p._aretes(); A, B = q(p.P)[U[:, 0]], q(p.P)[U[:, 1]]; L = np.linalg.norm(A - B, axis=1); mq = np.zeros(len(U), bool)
        for c, g in plis: v = c((A + B) / 2); mq |= (L > 17) & (v > g[0] - L * .5) & (v < g[-1] + L * .5)
        p.diviser(mq, np.full(len(U), .5))
    for c, g in plis:
        for h in g: couper(c, h)
    for k in range(passes):
        v = s(q(p.P)); garder(v[p.T].max(1) > -pas * 1.5 / 2 ** min(k, 3)); U, _ = p._aretes(); A, B = q(p.P)[U[:, 0]], q(p.P)[U[:, 1]]; M = (A + B) / 2; L = np.linalg.norm(A - B, axis=1); v = s(M)
        err = np.max([np.abs(f(A + (B - A) * t) - f(A) * (1 - t) - f(B) * t) for t in (.25, .5, .75)], 0); mq = ((err > tol) & (L > lmin) & (v > -L)) | ((L > fin) & (np.abs(v) < L * .55))
        if not mq.any(): break
        p.diviser(mq, np.full(len(U), .5))
    couper(s, 0); garder(s(q(p.P))[p.T].mean(1) > 0)
    p.P[:, 1] = f(q(p.P)); P, T = alleger(p.P, p.T, leger); R = P, T, normales(P, T); return coque(R, e), R


def profile(C, U, sec, clos=False):
    """section fermée [(selon U, selon V)...] le long de C ; V = tangente x U"""
    C, U = np.asarray(C, float), np.broadcast_to(np.asarray(U, float), np.shape(C)); t = np.roll(C, -1, 0) - np.roll(C, 1, 0) if clos else np.gradient(C, axis=0); t = t / np.linalg.norm(t, axis=1, keepdims=True)
    U = U - t * (U * t).sum(1, keepdims=True); U = U / np.linalg.norm(U, axis=1, keepdims=True); V = np.cross(t, U); S = np.asarray(sec, float); n, m = len(C), S.shape[-2]; S = np.broadcast_to(S, (n, m, 2))
    P = (C[:, None] + S[:, :, :1] * U[:, None] + S[:, :, 1:] * V[:, None]).reshape(-1, 3); T = []
    for i in range(n if clos else n - 1):
        k = (i + 1) % n
        for j in range(m): l = (j + 1) % m; T += [[i * m + j, k * m + j, k * m + l], [i * m + j, k * m + l, i * m + l]]
    if not clos:
        c = oreilles(S[0]); T += [[a, b, d] for a, b, d in c] + [[(n - 1) * m + a, (n - 1) * m + d, (n - 1) * m + b] for a, b, d in oreilles(S[-1])]
    T = np.array(T); M = P, T
    try: ferme(M)
    except AssertionError: T[-2 * (m - 2):] = T[-2 * (m - 2):, ::-1]; ferme(M)
    v = np.einsum("ij,ij->i", P[T[:, 0]], np.cross(P[T[:, 1]], P[T[:, 2]])).sum(); return P, (T if v > 0 else T[:, ::-1])


def oreilles(S):
    """triangulation d'un polygone simple"""
    I = list(range(len(S))); cr = lambda a, b, c: (S[b][0] - S[a][0]) * (S[c][1] - S[a][1]) - (S[b][1] - S[a][1]) * (S[c][0] - S[a][0]); s = np.sign(np.sum(S[:, 0] * np.roll(S[:, 1], -1) - S[:, 1] * np.roll(S[:, 0], -1))); T = []
    while len(I) > 3:
        for k in range(len(I)):
            a, b, c = I[k - 1], I[k], I[(k + 1) % len(I)]
            if cr(a, b, c) * s > 1e-9 and not any(min(cr(a, b, p) * s, cr(b, c, p) * s, cr(c, a, p) * s) > -1e-9 for p in I if p not in (a, b, c)): T.append((a, b, c)); I.pop(k); break
        else: I.pop(0) if False else T.append((I[-1], I[0], I[1])) or I.pop(0)
    return T + [tuple(I)]


rond = lambda r, n=10, a=1.0: [(r * np.cos(t), a * r * np.sin(t)) for t in np.arange(n) * 2 * np.pi / n]
cadre = lambda l, h, r: arr([(-l / 2, -h / 2), (l / 2, -h / 2), (l / 2, h / 2), (-l / 2, h / 2)], r)

# ------------------------------------------------------------------ surfaces de référence
_P, _F, _t = ca.construire(3); _T = triangles(_P, _F); _m = _P[_T].mean(1)
_S = ca.Surface(_P, _T[(_m[:, 1] > 300) & (_m[:, 0] > -1850) & (_m[:, 0] < -520)])        # flanc gauche seul : projections rapides


def surface():
    gx, gz = np.arange(-1760, -599, 14.5), np.arange(240, 961, 12.0); G = np.full((len(gx), len(gz)), np.nan)
    for i, x in enumerate(gx):
        for j, z in enumerate(gz):
            p, _ = _S.poser([(x, z)], 1)
            if len(p): G[i, j] = p[0][1]
        k = np.isfinite(G[i]); G[i] = np.interp(gz, gz[k], G[i][k])
    G[:, 0] = G[:, 1] = G[:, 2]                                    # sous le bas de porte la peau rentre : on prolonge
    for _ in range(3): G[1:-1] = (G[:-2] + 2 * G[1:-1] + G[2:]) / 4; G[:, 1:-1] = (G[:, :-2] + 2 * G[:, 1:-1] + G[:, 2:]) / 4
    def f(uv):
        a = np.clip((uv[:, 0] - gx[0]) / 14.5, 0, len(gx) - 1.001); b = np.clip((uv[:, 1] - gz[0]) / 12, 0, len(gz) - 1.001); i, j = a.astype(int), b.astype(int); a, b = a - i, b - j
        return G[i, j] * (1 - a) * (1 - b) + G[i + 1, j] * a * (1 - b) + G[i, j + 1] * (1 - a) * b + G[i + 1, j + 1] * a * b
    return f


TOLE = surface()
_q = np.unique(triangles(_P, _F[_t == "vl"])); _q = _q[(_P[_q, 1] > 0) & (_P[_q, 0] > -1800)]; _V = _P[_q]
_b = lambda uv: np.stack([((uv[:, 0] + 1200) / 500) ** i * ((uv[:, 1] - 1100) / 200) ** j for i in range(4) for j in range(4)], 1)
_c = np.linalg.lstsq(_b(_V[:, [0, 2]]), _V[:, 1], rcond=None)[0]
def VERRE(uv):
    """surface du vitrage, prolongée dans la porte par une courbe qui se redresse"""
    x = uv[:, 0]; z0 = zb(x) + 4; h = np.c_[x, np.maximum(uv[:, 1], z0)]; d = np.maximum(z0 - uv[:, 1], 0); return _b(h) @ _c + 45 * (1 - np.exp(-d / 92))

AVANT = [(-637, 262), (-625, 400), (-625, 560), (-643, 740), (-675, 860), (-712, 923)]
xav = lambda z: np.interp(z, [p[1] for p in AVANT], [p[0] for p in AVANT])
W = arr([(-1690, float(zb(-1690))), (-745, float(zb(-745)))] + HAUT, [12, 9] + [0] * 11 + [26])          # jour de vitre
_h = decale(np.array([(-1690, 900), (-745, 900)] + HAUT), 24)[2:]; _h[0] = (-722, _h[0][1] - 6)
CONTOUR = arr(AVANT + [tuple(p) for p in _h[:-1]] + [(-1733, 1397), (-1733, 262)], [16, 0, 0, 0, 0, 14] + [8] + [0] * 10 + [26, 16])
D = lambda uv: dist(CONTOUR, uv)
CORPS = arr(AVANT + [(-716, float(zb(-716)) - 4), (-1733, float(zb(-1733)) - 4), (-1733, 262)], [16, 0, 0, 0, 0, 0, 3, 3, 16])
hautp = lambda uv: ss(0, 26, uv[:, 1] - zb(uv[:, 0]))              # 0 dans la porte, 1 dans le cadre de vitre

# ajours de la doublure
AJ = {"av": poly([(-748, 610), (-950, 560), (-968, 850), (-800, 868), (-748, 800)], 30), "ar": poly([(-1262, 470), (-1590, 540), (-1590, 846), (-1262, 850)], 38),
      "hp": cercle(-838, 428, 80), "bas": poly([(-1262, 335), (-1590, 335), (-1590, 470), (-1262, 408)], 26), "mil": poly([(-990, 350), (-1118, 350), (-1118, 512), (-990, 512)], 26)}
PETITS = [cercle(*TAMB, 31), rect(-1689.5, 690, 28, 19, 5), rect(-668, 560, 16, 26, 4), cercle(-1130, 800, 11), cercle(-1010, 800, 11), rect(-1630, 610, 26, 40, 8), cercle(-1650, 420, 10), cercle(-705, 420, 9), cercle(-705, 700, 9), rect(-1400, 885, 60, 14, 6), rect(-900, 893, 60, 12, 5)]
NERV = [seg((-985, 690), (-985, 830), 7), seg((-1240, 440), (-1240, 850), 7), seg((-1620, 330), (-1620, 560), 7), seg((-730, 540), (-930, 535), 7), seg((-1290, 440), (-1570, 505), 9)]


AJM = lambda uv: np.max([k(uv) for k in AJ.values()], 0)
NEM = lambda uv: np.where(AJM(uv) < -14, np.max([k(uv) for k in NERV], 0), -40)
EMB = lambda uv: -np.abs(np.hypot(uv[:, 0] - TAMB[0], uv[:, 1] - TAMB[1]) - 78)


def DOUBLURE(uv):
    s = D(uv); h = hautp(uv); aj = np.max([k(uv) for k in AJ.values()], 0); ne = np.max([k(uv) for k in NERV], 0)
    t = TOLE(uv); y = t - 1.35; y = y + (t - 48 - y) * rampe(12, 18, s); y = y + (PLAN - y) * rampe(36, 40.5, s)
    y = y + 5 * rampe(-9, -4, aj) + 5 * rampe(-1, 4, ne) * (aj < -14) + 4 * rampe(-7, -3, EMB(uv))
    v = VERRE(uv); c = v - 6 - 14 * rampe(5, 10, s); return y * (1 - h) + c * h


POIGN = rect(-1556, 822, 214, 46, 22)
def PEAU(uv): return TOLE(uv) - 11 * ss(0, 20, POIGN(uv))
BARILLET = (-1672, 822)

# ------------------------------------------------------------------ garniture
def bord_int(d, zh):
    """contour du corps de porte rentré de d, arrêté sous la ceinture"""
    C = decale(np.array(AVANT[:5] + [(-690, 1000), (-1733, 1000), (-1733, 262)]), -d); C[5] = (np.interp(935 + zh, [860, 925], [C[4][0], C[4][0] - 26]), 0); C[5][1] = zb(C[5][0]) + zh; C[6][1] = zb(C[6][0]) + zh; return C

GARN = lambda uv: dist(_G, uv); _G = arr(bord_int(62, 3), [30, 0, 0, 0, 12, 16, 16, 30])
INSERT = arr([(-1010, 734), (-1624, 716), (-1624, 868), (-1400, 878), (-1000, 872), (-880, 850), (-800, 812), (-860, 770)], [40, 26, 26, 0, 0, 60, 24, 60])
ACC = lambda uv: dist(arr([(-960, 610), (-1640, 600), (-1660, 690), (-1500, 704), (-1100, 716), (-900, 742), (-850, 700)], [60, 40, 26, 0, 0, 80, 30]), uv)
CUVE = rect(-1010, 806, 150, 62, 28)                              # cuvette de la poignée intérieure
HP = (-838, 428)


def GARNITURE(uv):
    s = GARN(uv); z = uv[:, 1]; k = z - zb(uv[:, 0]); y = 714 + 42 * (1 - ss(-6, 26, s)) * (k < -46) + 0
    y = np.where(k >= -46, 714 + 42 * np.maximum((1 - ss(-6, 26, np.minimum(s, 60 + k))) * (k < 0), 0), y)
    lat = np.min([uv[:, 0] - (-1671), xav(z) - 62 - uv[:, 0], z - 324], 0); y = 714 + 43 * (1 - ss(-4, 24, lat)) ** 1.4; y = np.minimum(y + 46 * ss(-58, 4, k) ** 2, 764)
    y = y + 10 * ss(0, 26, dist(INSERT, uv)); y = y - 38 * ss(-4, 46, ACC(uv)) - 7 * ss(-30, 30, HAUTB(uv)); y = y + 15 * ss(0, 14, CUVE(uv)); return y - 5 * ss(-6, 4, 90 - np.hypot(uv[:, 0] - HP[0], z - HP[1]))


HAUTB = poly([(-700, 300), (-1660, 300), (-1660, 500), (-1250, 520), (-900, 560), (-700, 560)], 40)
BAC = arr([(-960, 330), (-1600, 330), (-1622, 470), (-1300, 478), (-1000, 500), (-944, 500)], [50, 50, 10, 0, 0, 10])
def BACF(uv):
    b = GARNITURE(uv); s = np.min([uv[:, 0] + 1622, -944 - uv[:, 0], (uv[:, 1] - 328) * .8], 0); return b - 1.8 - 48 * np.sqrt(np.clip(1 - (1 - np.clip(s / 58, 0, 1)) ** 2, 0, 1))


FILM_C = arr(bord_int(66, -40), 26)
AGRAFES = [(-1662, 380), (-1662, 560), (-1662, 720), (-697, 400), (-697, 560), (-710, 700), (-1610, 333), (-1190, 333), (-760, 333)]
def FILM(uv):
    s = dist(FILM_C, uv); x, z = uv.T; poche = ss(-14, 16, np.max([48 - np.hypot(x - TAMB[0], z - TAMB[1]), seg((TAMB[0] - 26, TAMB[1] - 36), (TAMB[0] + 142, TAMB[1] - 36), 30)(uv), seg((TAMB[0] + 10, TAMB[1]), (TAMB[0] + 56, TAMB[1]), 30)(uv)], 0))
    pli = 1.6 * np.sin(x / 31 + 1.3 * np.sin(z / 47)) * np.sin(z / 39 + x / 90) + 1.1 * np.sin((x + z) / 21) * np.sin((x - z) / 57)
    return PLAN - 5.5 - 41 * poche + (pli - 3 + 7 * ss(6, 26, np.max([k(uv) for k in AJ.values()], 0))) * ss(10, 40, s) * (1 - poche)


def bourrelet(C, f, dec, r, pas=16, n=8, a=1.0):
    uv = echant(C, pas); return profile(np.c_[uv[:, 0], f(uv) + dec, uv[:, 1]], [0, 1, 0], rond(r, n, a), True)


def main():
    M = {}
    # ---- panneau extérieur : tôle, bord serti ; doublure ; renfort
    trous = [rect(-1476, 822, 30, 20, 6), rect(-1630, 822, 40, 20, 6), cercle(*BARILLET, 12.6)]
    M["pf_panneau"], R = nappe(moins(lambda uv: dist(CORPS, uv), *trous), PEAU, 1.2, tol=.3)
    b = max(chaines(R[1]), key=len); X, N = R[0][b], R[2][b]; t = np.roll(X, -1, 0) - np.roll(X, 1, 0); c = np.cross(N, t); c[:, 1] = 0; c /= np.linalg.norm(c, axis=1, keepdims=True)
    for _ in range(3): c = np.roll(c, 1, 0) + 2 * c + np.roll(c, -1, 0); c /= np.linalg.norm(c, axis=1, keepdims=True)
    I = X + c * 10.5; ly = lambda Q, d: np.c_[Q[:, 0], PEAU(Q[:, [0, 2]]) - d, Q[:, 2]]; E = X + c * .9
    S = [ly(X, 1.0), ly(E, 1.0), ly(E, 2.7), ly(I, 2.7), ly(I, 3.6), ly(X, 3.6)]; n = len(b); T = []; ok = X[:, 2] < zb(X[:, 0]) - 16; k0 = next(i for i in range(n) if ok[i] and not ok[i - 1]); b_ = [(k0 + i) % n for i in range(ok.sum())]; S = [q[b_] for q in S]; n = len(b_)
    for k in range(1, 5): T += [[0, k * n, (k + 1) * n], [n - 1, (k + 1) * n + n - 1, k * n + n - 1]]
    for i in range(n - 1):
        for k in range(6): j, l = i + 1, (k + 1) % 6; T += [[k * n + i, k * n + j, l * n + j], [k * n + i, l * n + j, l * n + i]]
    M["pf_serti"] = np.vstack(S), np.array(T); ferme(M["pf_serti"])
    M["pf_doublure"], R = nappe(moins(D, lambda uv: dist(decale(W, 1.5), uv), *AJ.values(), *PETITS), DOUBLURE, 1.0, tol=1.1, lmin=9, fin=13,
        plis=[(D, (5, 10, 12, 18, 36, 40.5)), (AJM, (-9, -4)), (NEM, (-1, 4)), (EMB, (-7, -3))], leger=.012)
    a, e = [np.array([x, float(TOLE(np.array([[x, z]]))[0]) - 39.4, z]) for x, z in ((-668, 640.), (-1690, 440.))]; C = np.array([a + (e - a) * t + [0, 17 * ss(0, .12, t) * ss(0, .12, 1 - t), 0] for t in np.linspace(0, 1, 25)]); sec = []
    for t in np.linspace(0, 1, 25): q = ss(.0, .09, t) * ss(0, .09, 1 - t); sec.append(rond(14, 24)); sec[-1] = [(u * (.42 + .58 * q), v * (1.32 - .32 * q)) for u, v in sec[-1]]
    pat = []
    for p in (a, e): L = rect(p[0], p[2], 30, 78, 8); pat.append(nappe(moins(L, cercle(p[0], p[2] + 28, 4), cercle(p[0], p[2] - 28, 4)), lambda uv: DOUBLURE(uv) * 0 + TOLE(uv) - 45.2, 1.8, pas=20)[0])
    M["pf_renfort"] = reunir(profile(C, [0, 1, 0], np.array(sec)), *pat)
    # ---- cadre extérieur noir, vitre, coulisse, lécheurs, joint
    M["pf_cadre"], _ = nappe(moins(lambda uv: np.minimum(D(uv) - 1, uv[:, 1] - zb(uv[:, 0]) - 1), lambda uv: dist(decale(W, 5.6), uv)), lambda uv: VERRE(uv) + .2, 1.2)
    M["pf_vitre"], _ = nappe(poly([(-1694, float(zb(-1694)) - 46), (-742, float(zb(-742)) - 40)] + [(x, z + 2) for x, z in HAUT[1:-1]] + [(-1691, 1371)], [14, 14] + [0] * 10 + [44]), lambda uv: VERRE(uv) - 7, 3.2, tol=.25)
    V = np.array([(-1692, 800), (-1692, 860)] + [(-1692, float(zb(-1692)))] + [tuple(p) for p in decale(W, 2)[::-1] if p[1] > zb(p[0]) + 14] + [(-743, float(zb(-743))), (-741, 850), (-741, 730)]); uv = echant(V, 13, False)
    for _ in range(2): uv[1:-1] = (uv[:-2] + 2 * uv[1:-1] + uv[2:]) / 4
    U = np.c_[VERRE(uv - [4, 0]) - VERRE(uv + [4, 0]), 0 * uv[:, 0] + 8, VERRE(uv - [0, 4]) - VERRE(uv + [0, 4])] / 8; U /= np.linalg.norm(U, axis=1, keepdims=True); C = np.c_[uv[:, 0], VERRE(uv) - 7, uv[:, 1]] - 1.6 * U; sg = [(-5.6, 3.2), (5.4, 3.2), (6, 2), (6, -9), (4.6, -10), (2.3, -6), (4.2, -5), (4.2, .8), (-3.8, .8), (-3.8, -5), (-2.2, -6), (-4.4, -10), (-6, -9), (-6, 2)]
    t = np.gradient(C, axis=0)[len(C) // 2]; v = np.cross(t, [0, 1, 0]); M["pf_coulisse"] = profile(C, U, sg if v[2] > 0 else [(a_, -b_) for a_, b_ in sg])
    xs = np.linspace(-1728, -724, 60); uv = np.c_[xs, zb(xs) - 4]; C = np.c_[xs, TOLE(uv), uv[:, 1]]
    s1 = [(-3.2, -9), (-2.4, -9), (-2.3, 1.2), (.7, 1.2), (.9, -13), (1.8, -14.5), (3.2, -13), (3.4, 2.5), (1.8, 5), (-1.2, 5.6), (-3, 4), (-3.2, 0)]; k = np.sign(np.cross(C[1] - C[0], [0, 1, 0])[2]); M["pf_lecheur_ext"] = profile(C, [0, 1, 0], np.stack([np.stack([a_ + TOLE(uv + [0, min(b_, 0)]) - TOLE(uv), 0 * xs + b_ * k], 1) for a_, b_ in s1], 1))
    uvi = np.c_[np.linspace(-1682, -752, 56), zb(np.linspace(-1682, -752, 56)) - 6]; y1 = DOUBLURE(np.c_[uvi[:, 0], uvi[:, 1] - 12]); y2 = VERRE(uvi) - 10.4; S = []
    for a_, b_ in zip(y1 * 0 + 768.2, y2): g = b_ - a_; S.append([(0, -11 * k), (3, -12 * k), (3, -3 * k), (g - 3, 0), (g, 5 * k), (g - 1.6, 5.6 * k), (g - 5, 2.4 * k), (4, 1.5 * k), (4, 4 * k), (g - 3, 8 * k), (g - .6, 13 * k), (g - 2, 13.8 * k), (g - 6, 10.6 * k), (0, 8 * k)])
    S = np.array(S); dz = np.stack([VERRE(uvi + np.c_[0 * uvi[:, 0], S[:, j, 1] * k]) - VERRE(uvi) for j in range(S.shape[1])], 1); S[:, :, 0] += np.where(S[:, :, 0] > 6, dz - .7, 0)
    M["pf_lecheur_int"] = profile(np.c_[uvi[:, 0], 0 * y1 + 768.2, uvi[:, 1]], [0, 1, 0], S)
    uv = echant(CONTOUR, 15); nn = np.roll(uv, -1, 0) - np.roll(uv, 1, 0); nn /= np.linalg.norm(nn, axis=1, keepdims=True); nn = np.c_[-nn[:, 1], nn[:, 0]]; nn *= np.sign((D(uv + nn * 5) - 2).mean()); h = ss(-60, 20, uv[:, 1] - zb(uv[:, 0]))
    uv = uv + nn * (55 * (1 - h) + 15.5 * h)[:, None]
    for _ in range(3): uv = (np.roll(uv, 1, 0) + 2 * uv + np.roll(uv, -1, 0)) / 4
    nn = np.roll(uv, -1, 0) - np.roll(uv, 1, 0); nn /= np.linalg.norm(nn, axis=1, keepdims=True); nn = np.c_[-nn[:, 1], nn[:, 0]]; bas = lambda: np.min([DOUBLURE(uv + nn * d) for d in (-6, -3, 0, 3, 6)], 0); y = bas()
    for _ in range(4): y = (np.roll(y, 1) + 2 * y + np.roll(y, -1)) / 4
    y = np.minimum(y, bas() - 1.2 * h); M["pf_joint"] = profile(np.c_[uv[:, 0], y - 1.3, uv[:, 1]], [0, -1, 0], [(0, -6), (0, 6), (2.4, 6), (3.4, 3), (6, 6), (10, 6.4), (13.6, 4), (15, 0), (13.6, -4), (10, -6.4), (6, -6), (3.4, -3), (2.4, -6)], True)
    # ---- film et son cordon de butyle
    ft = [cercle(x, z, 8) for x, z in AGRAFES] + [rect(-1345, 791, 64, 18, 8), rect(-1010, 806, 60, 26, 8), cercle(-838, 428, 74), cercle(-1120, 690, 7)]
    M["pf_film"], _ = nappe(moins(lambda uv: dist(FILM_C, uv), *ft), FILM, .7, tol=.5, lmin=11, fin=16, leger=.06)
    M["pf_butyle"] = bourrelet(decale(FILM_C, -19), FILM, 1.6, 4.6, 20, 6, 1.0); P, T = M["pf_butyle"]; P[:, 1] = np.clip(P[:, 1], FILM(P[:, [0, 2]]) - .2, PLAN - 1.05); M["pf_butyle"] = P, T
    # ---- garniture
    M["pf_garniture"], _ = nappe(moins(GARN, cercle(*HP, 76)), GARNITURE, 2.4, tol=.6, lmin=8)
    ins = lambda uv: dist(decale(INSERT, -3), uv); M["pf_insert"], _ = nappe(moins(ins, lambda uv: CUVE(uv) + 4), lambda uv: GARNITURE(uv) - 1.4 - 5 * ss(0, 14, np.minimum(ins(uv), -CUVE(uv) - 4)), 1.3, tol=.3)
    M["pf_bac"], _ = nappe(lambda uv: dist(BAC, uv), BACF, 2.2, tol=.5, lmin=6); uv = echant(np.array([(-1621, 470.5), (-1300, 478), (-1000, 500), (-945, 500)]), 12, False); M["pf_bac_bord"] = profile(np.c_[uv[:, 0], BACF(uv) - 1.1, uv[:, 1]], [0, 1, 0], rond(3.4, 10))
    L = echant(decale(INSERT, 1.5), 12); y = GARNITURE(L); L3 = np.c_[L[:, 0], y - .6, L[:, 1]]; L3 = L3[CUVE(L) < -3] if (CUVE(L) > -3).any() else L3; M["pf_jonc"] = profile(L3, [0, 1, 0], rond(2.6, 8), True)
    # surpiqûre : points de fil à 9 mm du bord du tissu
    L = echant(decale(INSERT, -11), 8.5); L = L[CUVE(L) < -16]; J = lambda uv: GARNITURE(uv) - 1.4 - 5 * ss(0, 14, np.minimum(ins(uv), -CUVE(uv) - 4)); pt = []
    for i in range(len(L)):
        a_, b_ = L[i], L[(i + 1) % len(L)]
        if np.linalg.norm(b_ - a_) < 12: q = np.array([a_ + (b_ - a_) * u for u in (.1, .36, .62)]); yy = J(q) - .3; pt.append(tube(np.c_[q[:, 0], yy, q[:, 1]], [.5, .8, .5], 4))
    M["pf_fil"] = reunir(*pt)
    # accoudoir rembourré : coussin galbé posé sur l'avancée de la garniture
    P, T = bloc((np.array([-1330, 668, 682]), (262, 32, 27)), lambda u, v, w: (u, v * (1 - .12 * u) + .1 * u * u - .12, w * (1 - .22 * (v < 0)) + .2 * u + .22 * u * abs(u)), (6, 2, 2), 3); M["pf_accoudoir"] = P, T
    d = [];                                                         # grille de haut-parleur : disque bombé et rangs de perçages
    for r in range(1, 8):
        for k in range(6 * r): t = 2 * np.pi * k / (6 * r); x, z = HP[0] + 9.6 * r * np.cos(t), HP[1] + 9.6 * r * np.sin(t); y = np.interp(9.6 * r, [0, 40, 78], [699.8, 700.8, 704.0]) + .35; d.append(tube([(x, y + 1, z), (x, y - .5, z)], 2.7, 6))
    M["pf_hp_trous"] = reunir(*d); P, T = revolution([(0.01, 704.2 - 4.4), (40, 704.2 - 3.4), (78, 704.2 - .2), (84, 705), (84, 708.4), (76, 708.4), (40, 706), (.01, 705)], 60); P = np.c_[P[:, 0] + HP[0], P[:, 2], P[:, 1] + HP[1]]; v = np.einsum("ij,ij->i", P[T[:, 0]], np.cross(P[T[:, 1]], P[T[:, 2]])).sum(); M["pf_hp"] = P, (T if v > 0 else T[:, ::-1])
    # ---- lève-vitre : rail profilé cintré et câbles, dans l'axe des gorges de poulies
    zz = np.linspace(366, 860, 26); yr = VERRE(np.c_[0 * zz + RAIL_X, zz]) - 35; yr[zz > 0] = np.poly1d(np.polyfit(zz, yr, 2))(zz); C = np.c_[0 * zz + RAIL_X, yr, zz]; ps = np.poly1d(np.polyfit(zz, yr, 2))
    M["pf_rail"] = profile(C, [0, 1, 0], arr([(-5, -9), (-5, 9), (5, 9), (5, 17), (3.4, 17), (3.4, 10.6), (-6.6, 10.6), (-6.6, -10.6), (3.4, -10.6), (3.4, -17), (5, -17), (5, -9)], .6))
    rp, rt = 17.0, 25.0; cx = RAIL_X + rp; pts = {"h": (cx, 880.0), "b": (cx, 346.0)}; yc = lambda z: float(ps(z)) + 1; ytam = 797.0; ca_ = []
    for k, (px, pz) in pts.items():
        s = 1 if k == "h" else -1; v = np.array(TAMB) - [px, pz]; L = np.linalg.norm(v); al = np.arctan2(v[1], v[0]); be = np.arccos((rp - rt) / L) if False else np.arccos((rt - rp) / L * -1); th = al + s * be       # tangente extérieure commune poulie/tambour
        n_ = np.array([np.cos(th), np.sin(th)]); A, B = np.array([px, pz]) + rp * n_, np.array(TAMB) + rt * n_; an = np.linspace(np.pi, (th % (2 * np.pi)) if s > 0 else (th % (2 * np.pi)), 9)
        zc = 838 if k == "h" else 818; ch = [(RAIL_X, yc(zc), zc)] + [(px + rp * np.cos(q), yc(pz), pz + rp * np.sin(q)) for q in an] + [(B[0], ytam + s * 3, B[1])]; ca_.append(tube(ch, 1.15, 8)); print("câble", k, np.round(np.degrees(an[[0, -1]])), np.round(B))
    M["pf_cables"] = reunir(*ca_); print("rail y(z) :", [round(yc(z) - 1, 1) for z in (346, 480, 610, 800, 828, 880)], " vitre au chariot y =", round(float(VERRE(np.array([[RAIL_X, 905.]]))[0]) - 8.6, 1), " bas de vitre z =", round(float(zb(RAIL_X)) - 44, 1))
    # ---- poignée extérieure : palette galbée
    x = np.linspace(-1652, -1462, 25); u = np.linspace(-1, 1, 25); y0 = float(TOLE(np.array([[-1556, 822.]]))[0]); C = np.c_[x, y0 + 17 - 10 * np.abs(u) ** 2.6, 822 + 1.5 * (1 - u * u)]
    e = np.sqrt(np.clip(1 - np.abs(u) ** 7, .04, 1)); base = arr([(-5.5, -13), (4, -12), (6, 0), (4, 12), (-5.5, 13)], [4, 5, 0, 5, 4]); M["pf_poignee"] = profile(C, [0, 1, 0], np.array([base * [k_ ** .5, k_] for k_ in e])); print("peau à la poignée y0 =", round(y0, 1), " barillet :", np.round(TOLE(np.array([[-1672, 822.]])), 1))
    # ---- rétroviseur : tête de la vue « éléments extérieurs », ouverte en pièces ; le pied reste avec le bas de carcasse
    r = retroviseur(3)
    for k_ in ("coque", "bas", "clig", "glace"): M["pf_retro_" + k_] = r[k_]
    q, nq = _S.poser([(-772, 912)], 1); print("embase", np.round(q), np.round(nq, 2)); q = q[0]
    M["pf_retro_pied"] = profile(np.array([q + [0, 4, 3], q + [0, 11, 7], q + [-2, 22, 16], q + [-5, 38, 36], q + [-9, 62, 58]]), [1, 0, 0], np.array([arr(np.array(cadre(l, h, 9)), 0) for l, h in ((64, 44), (60, 40), (50, 32), (46, 28), (44, 26))]))
    sortie(M, "portiere_formes.scad", "portiere_formes.py", {})
    for k_, (P, T) in M.items(): print(f"  {k_:18s} {len(T):6d}  {np.round(P.min(0)).astype(int)} {np.round(P.max(0)).astype(int)}")
    print("total", sum(len(T) for _, T in M.values()))


if __name__ == "__main__": main()
