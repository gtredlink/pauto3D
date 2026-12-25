#!/usr/bin/env python3
"""Pièces de forme de la vue « train_avant » : triangle en fonte, berceau en tôle, barre stabilisatrice, pivot allégé.

    python3 outils/train_avant_formes.py [triangle|berceau|barre|pivot_leger]   # écrit scad/train_avant_formes.scad

Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut, origine au sol. Côté gauche ; berceau et barre complets.
Les pièces non demandées viennent du cache. Les cotes communes sont répétées dans scad/train_avant.scad.
"""
import os, pickle, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from freinage_formes import arrondi2, barre, boite, contourer, cyl, fuseau, oter, polygone, uni
from maillage import bord, miroir, reunir, scad_module
import jambe_formes
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, "..", "scad", "train_avant_formes.scad")
CACHE = os.environ.get("TRAIN_CACHE", "/tmp/train_avant_formes.pkl")

AVY, AVZ = 390, 195                 # silent-bloc avant du triangle (axe X, X 17 à 73)
ARX, ARY = -285, 372                # silent-bloc arrière du triangle (axe vertical)
ROX, ROY = 5, 682                   # rotule inférieure
MAV, MAR = (150, 392), (-405, 392)  # fixations du berceau à la caisse
PALX, PALY, PALZ = -322, 300, 269   # assise des paliers de barre
CRX, CRY, CRZ = -190, 170, 292      # bossages de fixation de la crémaillère
BZ = 290                            # axe de la barre stabilisatrice

def alleger_ferme(P, T, err, lmax=70):
    """comme portiere_formes.alleger, sans sa réserve « normale vers +Y » (faite pour les tôles) : ici les pièces sont fermées"""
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
            if l < .06 * g and l / g < .8 * l0 / g0 or g > lmax ** 2 or m[0] * m0[0] + m[1] * m0[1] + m[2] * m0[2] < .9 * l * l0: ok = False; break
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
    P, T = contourer(f, lo, hi, pas); n = len(T); P, T = alleger_ferme(P, T, err, lmax); v = P[T]
    if np.einsum("ij,ij->i", v[:, 0], np.cross(v[:, 1], v[:, 2])).sum() < 0: T = T[:, ::-1]
    print(f"   {n} -> {len(T)} triangles"); return P, T

def rampe(t): t = np.clip(t, 0, 1); return t * t * (3 - 2 * t)

# ================================================================ triangle en fonte
def triangle(p):
    x, y, z = p.T; zm = 195 - 49.5 * rampe((y - 395) / 245); dz = np.abs(z - zm)
    d2 = uni(45, fuseau(x, y, (45, 405), (6, 664), 20, 25),
             np.minimum(np.minimum(fuseau(x, y, (0, 655), (-92, 545), 25, 18), fuseau(x, y, (-92, 545), (-190, 450), 18, 18)), fuseau(x, y, (-190, 450), (-268, 392), 18, 22)))
    d2 = uni(45, d2, fuseau(x, y, (25, 436), (-190, 446), 15, 15))
    trou = np.minimum(polygone(x, y, [(-2, 480), (-108, 482), (-38, 556)]) - 11, np.minimum(np.hypot(x + 14, y - 607) - 10, fuseau(x, y, (-45, 443), (-100, 445), 7, 7)))
    libre = 1 - rampe((y - 596) / 55)                                    # les nervures s'effacent vers la platine de rotule
    h = 4 + .5 * (1 - libre) + (8.5 * (1 - rampe((-d2 - 7) / 6)) + 4 * (1 - rampe((trou - 5) / 5)) * rampe((-d2 - 7) / 6)) * libre
    d = arrondi2(np.maximum(d2, -trou), dz - h, 2.5) * .8
    d = uni(7, d, cyl(p, 0, (AVY, AVZ), 29.5, 23, 67, 2)); d = uni(7, d, cyl(p, 2, (ARX, ARY), 40, 169, 207, 2))
    d = uni(6, d, cyl(p, 2, (ROX, ROY), 38, 141, 150, 1.5))
    d = oter(0, d, cyl(p, 0, (AVY, AVZ), 30, 5, 23), cyl(p, 0, (AVY, AVZ), 30, 67, 90), cyl(p, 2, (ROX, ROY), 39, 150, 200), cyl(p, 2, (ROX, ROY), 39, 100, 141))
    v = [cyl(p, 2, (ROX + 28 * np.cos(a), ROY + 28 * np.sin(a)), 5.2, 100, 200) for a in np.radians([90, 210, 330])]
    return oter(0, d, cyl(p, 0, (AVY, AVZ), 25, -9, 99), cyl(p, 2, (ARX, ARY), 35, 100, 260), cyl(p, 2, (ROX, ROY), 21.6, 100, 200), *v)

# ================================================================ berceau en tôle soudée (moitié gauche, puis symétrie)
def berceau_plan(x, y):
    d = fuseau(x, y, MAR, (-300, 362), 33, 36)
    for a, b, ra, rb in [((-300, 362), (-190, 320), 36, 30), ((-190, 320), (62, 318), 30, 26), ((62, 318), (118, 352), 26, 26), ((118, 352), MAV, 26, 28)]: d = uni(22, d, fuseau(x, y, a, b, ra, rb) + 1.5)
    q = np.stack([np.abs(x + 283) - 80, np.abs(y) - 330], 1); t = np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - 18
    fr = fuseau(x, y, (-195, 245), (-125, 305), 32, 26)           # gousset avant traverse-longeron
    return uni(50, d, t, fr)
TROUS = [(-60, 319, 13), (-128, 319, 13), (8, 318, 11), (-235, 262, 17), (-338, 205, 14)]
def berceau(p):
    p = p.copy(); x, y, z = p.T
    P = berceau_plan(x, y); f = rampe((x + 170) / 130) * (1 - rampe((x - 82) / 40))
    zb = 214 - 42 * f; milieu = 1 - rampe((np.abs(y) - 235) / 55)       # la traverse est plus basse au milieu
    zt = 255 - 9 * milieu - 5 * f
    cuve = arrondi2(np.abs(x + 270) - 62, np.abs(y) - 185, 30); zt = zt - 9 * (1 - rampe((cuve + 12) / 12))
    d = arrondi2(P, np.abs(z - (zt + zb) / 2) - (zt - zb) / 2, 8) * .85
    d = uni(12, d, boite(p, (PALX - 46, PALY - 26, 235), (PALX + 46, PALY + 26, PALZ), 6))
    for a, b in [((-308, 45), (-308, 145)), ((-232, 45), (-232, 145))]: d = uni(5, d, barre(p, (*a, 235), (*b, 235), 5, 5))          # nervures embouties
    for a, b in [((-150, 319), (-85, 319)), ((-38, 319), (-12, 319))]: d = uni(4, d, barre(p, (*a, 247), (*b, 247), 1, 1))
    for s in (100, 235): d = oter(6, d, barre(p, (-176, s - 28, 230), (-176, s + 28, 230), 9, 9))                                                               # empreintes de la face avant
    long = fuseau(x, y, (-270, -28), (-270, 28), 17, 17); trou = long
    for a, b, r in TROUS: trou = np.minimum(trou, np.hypot(x - a, y - b) - r)
    bord = arrondi2(np.maximum(trou - 4.5, -trou), np.abs(z - zt + .5) - 2, 1.2); d = uni(4, d, bord)                                                            # collerettes des trous
    creux = np.maximum(d + 3.6, trou - 16); d = np.maximum(d, -creux)
    zs = 228 - 20 * f; d = np.minimum(d, arrondi2(P - 7, np.abs(z - zs) - 1.7, .8))                                                                              # joint soudé des deux demi-coques
    d = uni(12, d, cyl(p, 2, (CRX, CRY), 15, 222, CRZ, 1.5)); d = uni(8, d, barre(p, (CRX - 4, CRY, 250), (CRX - 45, CRY, 222), 9, 5))
    for m, h0, h1 in ((MAV, 214, 282), (MAR, 214, 264)): d = uni(9, d, cyl(p, 2, m, 34.5, h0, h1, 1.5))
    for a in (12.3, 73.1): d = uni(5, d, arrondi2(polygone(y, z, [(330, 176), (392, 180), (392, 210), (335, 240)]) - 7, np.abs(x - a - 2.3) - 2.3, .8))         # chape du silent-bloc avant
    vis = [cyl(p, 0, (AVY, AVZ), 6.4, 5, 85), cyl(p, 2, (ARX, ARY), 6.6, 200, 245), cyl(p, 2, (CRX, CRY), 5.2, 255, 330), np.maximum(trou, 200 - z)]
    vis += [cyl(p, 2, (PALX + s * 34, PALY), 4.2, 245, 300) for s in (-1, 1)] + [cyl(p, 2, m, 30, 150, 330) for m in (MAV, MAR)]
    return np.maximum(oter(0, d, *vis), -y)
def berceau_entier():
    P, T = fondre(berceau, (-442, 0, 164), (188, 430, 298), float(os.environ.get("PAS", 2.7)), 2.3, 80)
    P = P.copy(); P[np.abs(P[:, 1]) < .02, 1] = 0; T = T[~(P[T][:, :, 1] == 0).all(1)]
    P, T = reunir((P, T), miroir((P, T))); _, i, j = np.unique(np.round(P * 1e4).astype(int), axis=0, return_index=True, return_inverse=True)
    T = j.reshape(-1)[T]; return P[i], T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]

# ================================================================ barre stabilisatrice : fil cintré, bouts forgés plats
def barre_stab(n=24, r=11):
    C = np.array([(-88, 571, 300), (-222, 571, 299), (-268, 505, 297), (-296, 436, 294), (-322, 350, BZ), (-322, 0, BZ)], float); R = [0, 48, 60, 90, 60, 0]
    pts = [C[0] + [16.5, 0, 0]]
    for i in range(1, 5):
        u = C[i - 1] - C[i]; v = C[i + 1] - C[i]; u /= np.linalg.norm(u); v /= np.linalg.norm(v); a = np.arccos(u @ v); l = R[i] / np.tan(a / 2)
        o = C[i] + (u + v) / np.linalg.norm(u + v) * R[i] / np.sin(a / 2); m = max(3, int((np.pi - a) / .11)); e0, e1 = C[i] + u * l - o, C[i] + v * l - o; w = np.pi - a
        pts += [o + (np.sin(w * (1 - t)) * e0 + np.sin(w * t) * e1) / np.sin(w) for t in np.linspace(0, 1, m + 1)]
    pts.append(C[-1]); bout = pts[0]; s = [0, .8, 3, 6.5, 11, 16.5, 24, 32, 38, 44, 50, 56, 62]; D = [bout - [t, 0, 0] for t in s] + pts[1:]
    D = np.array(D); D = np.r_[D, D[-2::-1] * [1, -1, 1]]; N = len(D); S = []; t = np.gradient(D, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    for i in range(N):
        k = min(i, N - 1 - i); q = s[k] if k < len(s) else 99
        w = 1 - rampe((q - 32) / 30); rz = r + 5.5 * w; ry = r - 5.5 * w; e = 2 / (2 + 5 * w)
        if q < 16.5: rz *= max(.12, np.sqrt(1 - ((16.5 - q) / 16.5) ** 2))
        h = np.cross([0, 0, 1], t[i]); h /= np.linalg.norm(h); b = np.cross(t[i], h); ca, sa = np.cos(a), np.sin(a)
        S.append(D[i] + np.outer(ry * np.sign(ca) * np.abs(ca) ** e, h) + np.outer(rz * np.sign(sa) * np.abs(sa) ** e, b))
    P = np.vstack(S + [D[:1], D[-1:]]); T = []
    for i in range(N - 1):
        for j in range(n): A, B, c, d = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j; T += [(A, B, c), (A, c, d)]
    T += [(N * n, (j + 1) % n, j) for j in range(n)] + [(N * n + 1, (N - 1) * n + j, (N - 1) * n + (j + 1) % n) for j in range(n)]
    T = np.array(T); v = P[T]; return P, T if np.einsum("ij,ij->i", v[:, 0], np.cross(v[:, 1], v[:, 2])).sum() > 0 else T[:, ::-1]

PIECES = {"triangle": (lambda: fondre(triangle, (-328, 330, 138), (90, 724, 227), float(os.environ.get("PAS", 2.6)), 1.3, 60), "triangle en fonte, côté gauche"),
          "berceau": (berceau_entier, "berceau en tôle soudée"), "barre": (barre_stab, "barre stabilisatrice"),
          "pivot_leger": (lambda: fondre(jambe_formes.pivot, (-160, 600, 178), (96, 726, 512), 2.6, .35, 36), "pivot en fonte, maillage allégé"),
          "pivot_droit": (lambda: fondre(jambe_formes.pivot, (-160, 600, 178), (96, 726, 512), 3.4, 2, 50), "le même, encore allégé, pour le côté opposé")}
if __name__ == "__main__":
    M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for k in sys.argv[1:] or PIECES: print(k, flush=True); M[k] = PIECES[k][0]()
    for k in PIECES:
        if k not in M: print(k); M[k] = PIECES[k][0]()
    pickle.dump(M, open(CACHE, "wb"))
    with open(SORTIE, "w") as s:
        s.write("// Écrit par outils/train_avant_formes.py : ne pas modifier à la main.\n" + "".join(scad_module("ta_m_" + k, M[k], PIECES[k][1]) for k in PIECES))
