#!/usr/bin/env python3
"""Pièces soufflées et moulées de la vue « circuit_carburant » : réservoir à selle, carburant, filtre à charbon actif.

    python3 outils/circuit_carburant_formes.py            # écrit scad/circuit_carburant_formes.scad
    python3 outils/circuit_carburant_formes.py reservoir  # refait une seule pièce (les autres viennent du cache)

Repère de la vue : X vers l'avant, Y vers la gauche, Z vers le haut, origine au centre du réservoir.
"""
import os, pickle, sys, tempfile
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from freinage_formes import arrondi2, cyl, boite, barre, uni, oter, contourer
from maillage import scad_module
from portiere_formes import bord
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, "..", "scad", "circuit_carburant_formes.scad")
CACHE = os.environ.get("CARBURANT_CACHE", os.path.join(tempfile.gettempdir(), "circuit_carburant_formes.pkl"))
M, RV, NIV = (0, -215), (120, 215), -50          # module, soupape de ventilation, niveau du carburant

def alleger(P, T, err, lmax=70):
    """comme portiere_formes.alleger, mais pour une pièce fermée (toutes les orientations de faces) : supprime les sommets intérieurs inutiles (quadriques d'erreur, fusion vers un voisin existant) sans toucher au bord"""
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
            if l <= 0 or l < .06 * g and l / g < .8 * l0 / g0 or g > lmax ** 2 or m[0] * m0[0] + m[1] * m0[1] + m[2] * m0[2] < .9 * l * l0: ok = False; break
        if not ok: continue
        for i in list(V[a]):
            if b in T[i]:
                vif[i] = False
                for x in T[i]: V[x].discard(i)
            else: T[i] = [b if x == a else x for x in T[i]]; V[b].add(i)
        V[a] = set(); mort.add(a); Q[b] += Q[a]; proposer(b)
        for x in voisins(b): proposer(x)
    T = np.array(T)[vif]; u, inv = np.unique(T, return_inverse=True); return P[u], inv.reshape(-1, 3)

def fondre(f, lo, hi, pas, err, lmax):
    P, T = contourer(f, lo, hi, pas); n = len(T); P, T = alleger(P, T, err, lmax); v = P[T]
    vol = np.einsum("ij,ij->i", v[:, 0], np.cross(v[:, 1], v[:, 2])).sum() / 6
    if vol < 0: T = T[:, ::-1]
    print(f"   {n} -> {len(T)} triangles, {abs(vol) / 1000:.1f} cm3", flush=True); return P, T

def volume(p):
    """extérieur : deux lobes, un pont au-dessus du tunnel, gorges de raidissage"""
    a = boite(p, (-240, -370, -105), (240, -78, 108), 38)
    b = boite(p, (-232, 78, -100), (232, 370, 108), 38)
    c = boite(p, (-226, -110, -22), (226, 110, 101), 30)
    v = uni(34, a, b, c)
    g = [barre(p, (x, -34, 103), (x, 34, 103), 8, 8) for x in (-170, -90, 90, 170)]
    g += [barre(p, (x, 165, 111), (x, 285, 111), 8, 8) for x in (-190, -125, 45)]
    g += [barre(p, (-150, -165, 111), (-150, -240, 111), 8, 8), barre(p, (178, -262, 111), (178, -168, 111), 8, 8)]
    for y in (-315, -165, 165, 315): g += [barre(p, (s * (243 if y < 0 else 235), y, -52), (s * (243 if y < 0 else 235), y, 48), 8, 8) for s in ((1,) if y == -315 else (-1, 1))]
    g += [barre(p, (x, 373, -50), (x, 373, 48), 8, 8) for x in (-120, -40, 40, 120)] + [barre(p, (x, -373, -50), (x, -373, 48), 8, 8) for x in (-150, -85)]
    return oter(9, v, *g)

def reservoir(p):
    v = volume(p)
    d = np.minimum(np.maximum(v, -v - 5.6), np.maximum(np.maximum(v - 6, -v - 2), np.abs(p[:, 2] + 3) - 2.8))       # paroi, plan de joint
    col = np.maximum(np.maximum(np.hypot(p[:, 0] - M[0], p[:, 1] - M[1]) - 90, -v - 5.6), arrondi2(np.hypot(p[:, 0] - M[0], p[:, 1] - M[1]) - 90, p[:, 2] - 112, 3))
    d = uni(6, d, np.maximum(col, 60 - p[:, 2]))
    pad = lambda x, y, r, z: np.maximum(arrondi2(np.hypot(p[:, 0] - x, p[:, 1] - y) - r, p[:, 2] - z, 2), np.maximum(-v - 5.6, 60 - p[:, 2]))
    d = uni(5, d, pad(*RV, 28, 111), pad(-176, -318, 15, 112), pad(95, 60, 9, 107), pad(145, 60, 9, 107), pad(-20, 215, 15, 110))
    emb = np.maximum(cyl(p, 0, (-300, 20), 30, -285, -215, 1.5), -v - 5.6)
    d = uni(12, d, emb); d = np.minimum(d, cyl(p, 0, (-300, 20), 31.4, -283, -279, 1))
    trous = [cyl(p, 2, M, 57, 60, 140), cyl(p, 0, (-300, 20), 24.4, -330, -180), cyl(p, 2, RV, 17.2, 60, 140), cyl(p, 2, (-176, -318), 2.7, 60, 140)]
    return oter(0, d, *trous)

def carburant(p):
    d = arrondi2(volume(p) + 6, p[:, 2] - NIV, .4)
    t = [np.hypot(p[:, 0] - M[0], p[:, 1] - M[1]) - 61, boite(p, (-182, 108, -140), (-118, 172, 20), 6),
         boite(p, (-3, 109, -140), (3, 339, 20)), boite(p, (-130, 212, -140), (0, 218, 20))]
    t += [cyl(p, 2, c, 11, -140, -70) for c in ((0, 130), (0, 318), (-110, 215))]
    return oter(0, d, *t)

def canister(p):
    x, y, z = p.T
    k = 1 - .035 * np.clip((-z - 10) / 85, 0, 1); q = np.stack([(x - 125) / k, (y + 434) / k, z], 1)
    d = boite(q, (-90, -48, -96), (90, 48, 50), 15)
    g = [barre(p, (125 + a, -484.5, -66), (125 + a, -484.5, 26), 5, 5) for a in (-66, -44, -22, 0, 22, 44, 66)]
    g += [barre(p, (33 if s < 0 else 217, y0, -66), (33 if s < 0 else 217, y0, 26), 5, 5) for s in (-1, 1) for y0 in (-456, -434, -412)]
    d = oter(5, d, *g)
    d = uni(4, d, boite(p, (30, -487, 42), (220, -381, 48), 2))
    d = uni(5, d, *[boite(p, (125 + a - 10, -396, -54), (125 + a + 10, -380, 42), 2) for a in (-72, 72)])
    d = oter(0, d, *[boite(p, (125 + a - 5.4, -385.4, -60), (125 + a + 5.4, -370, 36)) for a in (-72, 72)])
    return np.maximum(d, z - 47.6)

def couvercle(p):
    d = uni(8, boite(p, (30, -487, 47.7), (220, -381, 53), 2), boite(p, (42, -476, 40), (208, -392, 62), 9))
    d = uni(9, d, *[cyl(p, 2, (a, -434), 10, 50, 67, 1) for a in (62, 120, 186)], cyl(p, 0, (-434, 52), 13, 48, 202, 4))
    return oter(0, np.maximum(d, 47.7 - p[:, 2]), *[cyl(p, 2, (a, -434), 2.7, 55, 90) for a in (62, 120, 186)])

B = lambda f, lo, hi, pas, err, l: (lambda: fondre(f, lo, hi, pas, err, l))
PIECES = {
    "reservoir": (B(reservoir, (-286, -380, -112), (252, 380, 114), 3.05, .15, 70), "réservoir soufflé à selle"),
    "carburant": (B(carburant, (-240, -372, -106), (240, 372, NIV + 1), 5, .05, 90), "carburant, environ un quart du volume"),
    "canister": (B(canister, (28, -490, -98), (222, -376, 49), 2.2, .04, 40), "corps du filtre à charbon actif"),
    "couvercle": (B(couvercle, (28, -490, 46), (222, -379, 69), 2, .03, 40), "couvercle du filtre à charbon actif"),
}
if __name__ == "__main__":
    M_ = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for k, (f, _) in PIECES.items():
        if k not in M_ or not sys.argv[1:] or k in sys.argv[1:]: print(k, flush=True); M_[k] = f(); print("  ", len(M_[k][1]), "triangles", flush=True)
    pickle.dump(M_, open(CACHE, "wb"))
    with open(SORTIE, "w") as s:
        s.write("// Écrit par outils/circuit_carburant_formes.py : ne pas modifier à la main.\n")
        for k, (_, c) in PIECES.items(): s.write(scad_module("cc_m_" + k, M_[k], c))
