#!/usr/bin/env python3
"""Pièces de la vue « suspension_arriere » : essieu à traverse déformable, paliers, ressorts, amortisseurs, moyeux.

    python3 outils/suspension_ar_formes.py            # écrit scad/suspension_arriere_formes.scad
    python3 outils/suspension_ar_formes.py bras palier   # refait seulement ces groupes (les autres viennent du cache)

Repère : centre de la roue arrière gauche ramené au plan médian : X vers l'avant, Y vers la gauche, Z vers le haut ;
origine sur l'axe de roue, au milieu de la voiture. Tout est modélisé côté gauche, monté ; le .scad fait la symétrie.
Cotes de fusée et de fixation de plateau : celles de scad/freinage_arriere.scad (z roue = Y - YR).
"""
import os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import revolution, scad_module, reunir, tube, compact, bord
from freinage_formes import arrondi2, cyl, boite, fuseau, plaque, uni, oter, contourer, droit, polygone
from portiere_formes import ss
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, "..", "scad", "suspension_arriere_formes.scad")
CACHE = os.environ.get("SUSP_CACHE", os.path.expanduser("~/.cache/suspension_ar_formes.pkl"))

YR = 738.0                                    # plan z = 0 du repère roue de freinage_arriere ; bride de moyeu à Y = 750
C = np.array([470., 560., 14.]); OBL = np.radians(20)      # silent-bloc : centre, obliquité en plan (bout extérieur vers l'arrière)
AX = np.array([-np.sin(OBL), np.cos(OBL), 0]); AV = np.array([np.cos(OBL), np.sin(OBL), 0])
R = (58., 478.); ZC = -36.0                   # axe du ressort, fond de la coupelle du bras
ZR0, HR = -30.0, 262.0                        # bas et hauteur montée du ressort
E = np.array([-98., 602., -58.]); INC = np.radians(12)     # œil d'amortisseur, inclinaison vers l'avant
XT = 250.0                                    # traverse

# ================================================================ outils
def alleger(P, T, err, lmax=70):
    """supprime les sommets intérieurs inutiles (quadriques d'erreur, fusion vers un voisin existant) sans toucher au bord ;
    comme portiere_formes.alleger, mais pour un volume fermé : les faces tournées vers -Y sont allégées aussi"""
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
def fondre(f, lo, hi, pas, err=.02, lmax=20):
    P, T = droit(contourer(f, lo, hi, pas)); n = len(T); P, T = alleger(P, T, err, lmax); print(f"   {n} -> {len(T)} triangles"); return P, T
def sens(M):
    return droit(M)
LEGER = False                                 # exemplaire droit, jamais éclaté : mêmes formes, moins de facettes
def rev(P, n=72): return sens(revolution(P, max(9, round(n * .42)) if LEGER else max(14, round(n * .75))))
def base(M, o, u, v, w):
    """place un maillage : x, y, z locaux suivant u, v, w (trièdre direct)"""
    P, T = M; return P @ np.array([u, v, w], float) + np.asarray(o, float), T
def amo(M): return base(M, E, (np.cos(INC), 0, -np.sin(INC)), (0, 1, 0), (np.sin(INC), 0, np.cos(INC)))      # z = axe d'amortisseur
def roue(M, y=YR): return base(M, (0, y, 0), (1, 0, 0), (0, 0, -1), (0, 1, 0))                              # z = vers la roue
def axe_y(M, x, y, z): return base(M, (x, y, z), (1, 0, 0), (0, 0, -1), (0, 1, 0))
def bague(M): return base(M, C, AV, (0, 0, -1), AX)                                                         # z = axe du silent-bloc
def bouge(M, d): return M[0] + np.asarray(d, float), M[1]
def tourne(M, a): c, s = np.cos(a), np.sin(a); return M[0] @ np.array([[c, s, 0], [-s, c, 0], [0, 0, 1]]), M[1]
def lisser(P, r, n=5):
    """profil fermé : coins arrondis (point avec rayon : (x, y, r))"""
    S = []
    for i in range(len(P)):
        p = np.array(P[i][:2], float); q = P[i][2] if len(P[i]) > 2 else r
        a, b = np.array(P[i - 1][:2], float) - p, np.array(P[(i + 1) % len(P)][:2], float) - p; la, lb = np.linalg.norm(a), np.linalg.norm(b)
        if q <= 0: S.append(p); continue
        n = min(n, 3) if LEGER else n; d = min(q, la * .48, lb * .48); a, b = p + a / la * d, p + b / lb * d
        for t in np.linspace(0, 1, n): S.append((1 - t) ** 2 * a + 2 * t * (1 - t) * p + t * t * b)
    return S
def prof(P, r=.6, n=72, k=3): return rev(lisser(P, r, k), n)
def filet(r, z0, z1, pas=1.5, n=20, ch=.8):
    n = 16
    if LEGER: n, pas = 10, pas * 1.7
    q = [(0, z0), (r - .75 * pas * .8, z0)]; z = z0 + ch
    while z < z1 - pas * .6: q += [(r, z + pas * .25), (r - pas * .5, z + pas * .75)]; z += pas
    return rev(q + [(r - ch, z1), (0, z1)], n)
def six(s, z0, z1, ch=.9, rb=0, bas=False):
    """six-pans chanfreiné, percé de rb"""
    a = np.arange(36) * np.pi / 18; rh = s / 2 / np.cos((a + np.pi / 6) % (np.pi / 3) - np.pi / 6); rc = s / np.sqrt(3); rh = np.minimum(rh, rc)
    Z = [(z1 - 1.5, 0), (z1 - ch, .5), (z1 - ch * .5, .75), (z1, 1)]; Z = ([(z0, 1), (z0 + ch, .5), (z0 + 1.5, 0)] if bas else [(z0, 0)]) + Z
    A = []
    for z, k in Z: A.append(np.c_[np.minimum(rh, rc - k * (rc - s / 2 * .95)) * np.cos(a), np.minimum(rh, rc - k * (rc - s / 2 * .95)) * np.sin(a), np.full(36, z)])
    if rb: A = [np.c_[rb * np.cos(a), rb * np.sin(a), np.full(36, z0)]] + A + [np.c_[rb * np.cos(a), rb * np.sin(a), np.full(36, z1)]]
    P = np.vstack(A); m = len(A); T = []
    for i in range(m if rb else m - 1):
        for j in range(36): k = (j + 1) % 36; i2 = (i + 1) % m; T += [[i * 36 + j, i * 36 + k, i2 * 36 + k], [i * 36 + j, i2 * 36 + k, i2 * 36 + j]]
    if not rb:
        n = len(P); P = np.vstack([P, [[0, 0, z0], [0, 0, z1]]])
        for j in range(36): k = (j + 1) % 36; T += [[n, k, j], [n + 1, (m - 1) * 36 + j, (m - 1) * 36 + k]]
    return sens((P, np.array(T)))
def vis(d, L, s, ht, pas=1.5, emb=None, lf=None):
    """vis à embase : sous-tête à z = 0, tige vers -z, tête vers +z"""
    emb = emb or s * .66; lf = lf or L
    M = [prof([(0, 0), (emb, 0), (emb, 1.2), (s * .5, 2.8), (0, 2.8)], .5, 48, 3), six(s, 2.4, ht)]
    if lf < L: M.append(prof([(0, .5), (d / 2, .5), (d / 2, -(L - lf)), (0, -(L - lf))], 0, 32))
    M.append(bouge(filet(d / 2, 0, lf + .3, pas), (0, 0, -L))); return reunir(*M)
def ecrou(d, s, h, emb=None):
    emb = emb or s * .66
    return reunir(prof([(d / 2 - .05, 0), (emb, 0), (emb, 1.2), (s * .5, 2.8), (d / 2 - .05, 2.8)], .4, 48, 3), six(s, 2.4, h, rb=d / 2 - .05), prof([(d / 2 - .05, h - .1), (d / 2 + 1.6, h - .1), (d / 2 + 1.3, h + 1.6), (d / 2 - .05, h + 1.6)], .3, 40, 3))
rr2 = lambda x, z, a, b, r: arrondi2(np.abs(x) - a, np.abs(z) - b, r)

# ================================================================ essieu : bras, platine, coupelle, chape
_x = np.arange(-120, 520, 2.); _k = np.exp(-(np.arange(-40, 41) * 2.) ** 2 / (2 * 20 ** 2)); _k /= _k.sum()
def _li(X, V): v = np.interp(np.r_[_x[0] + np.arange(-40, 0) * 2., _x, _x[-1] + np.arange(1, 41) * 2.], X, V); return np.convolve(v, _k, "valid")
_yc = _li([-20, 60, 250, 330, 480], [650.5, 641, 572, 559, 556]); _zc = _li([0, 230, 330, 450], [-3, 0, 10, 13]); _dy = np.gradient(_yc, 2.); _dz = np.gradient(_zc, 2.)
yc = lambda x: np.interp(x, _x, _yc); zc = lambda x: np.interp(x, _x, _zc)
def section(p, e=0):
    x, y, z = p.T; c = 1 / np.hypot(1, np.interp(x, _x, _dy)); cz = 1 / np.hypot(1, np.interp(x, _x, _dz))
    k = ss(20, 380, x); hw, hh = 25 + 1.5 * k, 27 + 4 * k
    return arrondi2(np.abs((y - yc(x)) * c) - hw, np.abs((z - zc(x)) * cz) - hh, 20) + e
def repere_bague(p):
    q = p - C; return np.stack([q @ AV, q[:, 2], q @ AX], 1)                     # avant, haut, axe
def poly(x, y, V, r): return polygone(x, y, V) - r
def bras(p):
    x, y, z = p.T; b = repere_bague(p); f = np.hypot(b[:, 0], b[:, 1])
    tub = arrondi2(section(p), np.maximum(-60 - x, x - 462), .5)
    d = uni(7, tub, arrondi2(f - 38.6, np.abs(b[:, 2]) - 32, 1.2))
    d = uni(7, d, plaque(rr2(x + 2, z, 60, 57, 24), y, YR - 62, YR - 52, 1.2))                              # platine de fusée
    # berceau embouti : coupelle de ressort et gousset entre traverse et bras
    r = np.hypot(x - R[0], y - R[1])
    reg = uni(22, r - 86, poly(x, y, [(196, 442), (196, 560), (70, 640), (-46, 640), (-52, 590), (-10, 560), (30, 470)], 8))
    h = -31 - 7 * (1 - ss(70, 83, r)) + 5 * (1 - ss(20, 26, r))
    tole = arrondi2(reg, (np.abs(z - h) - 2 - .9 * ss(69, 74, r) * (1 - ss(80, 86, r))) * .85, 1)
    bordr = arrondi2(np.abs(reg + 2) - 2, np.abs(z + 26.5) - 6.5, 1)
    d = uni(5, d, uni(3, tole, bordr))
    # gousset avant, traverse / bras
    g = arrondi2(poly(x, y, [(272, 425), (276, 548), (400, 548), (390, 533), (348, 514), (312, 478)], 3), np.abs(z - 6) - 2, .8)
    d = uni(6, d, g)
    # chape d'amortisseur : deux flasques et un voile
    j = fuseau(x, z, (E[0], E[2]), (-12, -8), 19.5, 26)
    d = uni(4, d, plaque(np.maximum(j, x - 14), y, 578.4, 583.0, 1), plaque(np.maximum(j, x + 10), y, 621.0, 625.8, 1))
    u = (x - E[0]) * .865 + (z - E[2]) * .502; v = -(x - E[0]) * .502 + (z - E[2]) * .865
    d = uni(4, d, arrondi2(np.maximum(np.abs(u - 48) - 2.2, np.abs(v) - 21), np.maximum(580 - y, y - 624), .8))
    # creux du bras, perçages
    creux = arrondi2(section(p, 4.7), x - 424, 6); d = oter(0, d, np.maximum(creux, -200 - x))
    d = oter(0, d, np.where(np.abs(b[:, 2]) < 60, f - 34.05, 9.), cyl(p, 1, (E[0], E[2]), 6.3, 560, 640), cyl(p, 1, (0, 0), 15.2, YR - 80, YR - 40),
             cyl(p, 2, R, 11, -60, 0), plaque(fuseau(x, y, (126, 560), (90, 580), 12, 12), z, -60, -20))
    for s in (-1, 1):
        for t in (-1, 1): d = oter(0, d, cyl(p, 1, (28.28 * s, 28.28 * t), 5.05, YR - 66, YR - 40))
    return d

# ---------------------------------------------------------------- traverse : tôle ouverte vers le bas, section évolutive
EP = 5.4
def demi(y):
    """demi-section extérieure (du sommet à la lèvre) : V serré au milieu, U large contre les bras"""
    k = ss(230, 520, abs(y)); zt = 33 - 7 * (1 - ss(60, 430, abs(y))) * 1.0; f = 7 + 27 * k; w = 43 + 19 * k; zb = -46 + 19 * k
    P = [(0, zt), (f, zt), (w, zb), (w + 7 - 3 * k, zb - 3)]; S = [np.array([[0, zt]]), np.array([[f * .35, zt]])]
    for i, r in ((1, 17), (2, 6)):
        p, a, b = np.array(P[i], float), np.array(P[i - 1], float), np.array(P[i + 1], float); da, db = (a - p) / np.linalg.norm(a - p), (b - p) / np.linalg.norm(b - p)
        q = min(r, np.linalg.norm(b - p) * .55, np.linalg.norm(a - p) * .8 if i == 1 else 99); a, b = p + da * q, p + db * q; t = np.linspace(0, 1, 9 if i == 1 else 6)[:, None]
        if i == 2: S.append(np.array([S[-1][-1] * .5 + a * .5]))
        S.append((1 - t) ** 2 * a + 2 * t * (1 - t) * p + t * t * b)
    S.append(np.array([P[3]])); return np.vstack(S)
def coupe(y):
    d = demi(y); c = np.vstack([d[::-1] * [-1, 1], d[1:]]); t = np.gradient(c, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
    return c, c - np.stack([-t[:, 1], t[:, 0]], 1) * EP                            # peau extérieure, peau intérieure (vers le bas)
def racine(q0):
    """abscisse y où une génératrice de la traverse rencontre la peau du bras"""
    y = np.linspace(470, 575, 211); out = []
    for i in range(len(q0(500.))):
        pt = np.array([q0(v)[i] for v in y]); d = section(np.c_[XT + pt[:, 0], y, pt[:, 1]]); n = np.nonzero(d < 0)[0]; out.append(y[n[0]] if len(n) else 552.)
    return np.array(out)
def traverse():
    ye, yi = racine(lambda y: coupe(y)[0]), racine(lambda y: coupe(y)[1])
    for v in (ye, yi): n = len(v); w = np.maximum(v, np.r_[v[1:], v[-1]]); v[:] = np.where(v >= 552, np.minimum(552, np.interp(np.arange(n), np.nonzero(v < 552)[0], v[v < 552]) + 4), v)
    s = np.r_[0, 60, 120, 170, 210, 240, 265, 290, 315, 340, 365, 390, 415, 440, 465]; n = len(ye); peaux = []
    for q, lim in ((0, ye), (1, yi)):
        L = [np.c_[XT + coupe(y)[q][:, 0], np.full(n, y), coupe(y)[q][:, 1]] for y in s]
        for t in (.33, .66, 1.0):
            Y = 465 + (lim + (1.6 if t == 1 else 0) - 465) * t; c = np.array([coupe(v)[q][i] for i, v in enumerate(Y)]); L.append(np.c_[XT + c[:, 0], Y, c[:, 1]])
        L = [l * [1, -1, 1] for l in L[:0:-1]] + L; peaux.append(np.array(L))
    A, B = peaux; m = len(A); P = np.vstack([A.reshape(-1, 3), B.reshape(-1, 3)]); o = m * n; T = []
    for i in range(m - 1):
        for j in range(n - 1):
            a, b, c, d = i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1; T += [[a, b, c], [a, c, d], [o + a, o + c, o + b], [o + a, o + d, o + c]]
        for j in (0, n - 1): a, b = i * n + j, (i + 1) * n + j; q = [[a, o + b, b], [a, o + a, o + b]]; T += q if j == 0 else [x[::-1] for x in q]
    for i in (0, m - 1):
        for j in range(n - 1): a, b = i * n + j, i * n + j + 1; q = [[a, b, o + b], [a, o + b, o + a]]; T += q if i == 0 else [x[::-1] for x in q]
    # cordons de soudure, à la rencontre des deux peaux
    c = np.array([coupe(v)[0][i] for i, v in enumerate(ye)]); L = np.c_[XT + c[:, 0], ye - .5, c[:, 1]]
    l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]; t = np.arange(0, l[-1], 2.2); L = np.stack([np.interp(t, l, L[:, i]) for i in range(3)], 1)
    cor = sens(tube(L, 2.7 + .35 * np.sin(np.arange(len(t)) * 1.9), 8)); M = sens((P, np.array(T)))
    return reunir(M, cor, sens((cor[0] * [1, -1, 1], cor[1][:, ::-1])))
def cordons():
    """cordon du fourreau de silent-bloc sur le bras et de la platine de fusée"""
    a = np.arange(0, 2 * np.pi, .06); n = len(a); out = []
    for i, t in enumerate(a):
        dy, dz = np.cos(t), np.sin(t); x0 = 452.
        for _ in range(12):                                                         # point commun à la peau du bras et au fourreau
            s = np.linspace(0, 45, 181); q = np.c_[np.full(181, x0), yc(x0) + s * dy, zc(x0) + s * dz]; r = s[np.argmin(np.abs(section(q)))]
            y, z = yc(x0) + r * dy, zc(x0) + r * dz; b2 = 39.4 ** 2 - (z - C[2]) ** 2; x0 = C[0] + (-np.sqrt(max(b2, 0)) - (y - C[1]) * np.sin(OBL)) / np.cos(OBL)
        out.append([x0, y, z])
    return sens(tube(np.array(out), 2.6 + .3 * np.sin(np.arange(n) * 2.1), 8, ferme=True))

# ================================================================ palier embouti (repère du silent-bloc : avant, axe, haut)
def palier(q):
    v, u, w = q.T; au = np.abs(u); a = np.abs(v)
    joue = plaque(np.maximum(uni(12, fuseau(v, w, (0, 0), (4, 40), 21, 34), fuseau(v, w, (-20, 58), (30, 58), 9, 9)), w - 64), au, 45.4, 49.4, .8)
    dessus = plaque(rr2(v - 5, u, 43, 49.4, 9), w, 60, 64, 1)
    d = uni(9, joue, dessus)
    pat = np.minimum(fuseau(v, u, (30, 34), (76, 44), 24, 15), fuseau(v, u, (30, -34), (76, -44), 24, 15)); pat = uni(12, pat, fuseau(v, u, (-20, 40), (-44, 72), 20, 15))
    pat = uni(12, pat, fuseau(v, u, (-10, -44), (-22, -76), 20, 15)); d = uni(7, d, plaque(pat, w, 60, 64, 1))
    d = uni(4, d, plaque(np.abs(rr2(v - 5, u, 29, 30, 12)) - 2.2, w, 63, 67, 1.2))                          # nervure emboutie
    for c in ((76, 44), (76, -44), (-44, 72), (-22, -76)): d = oter(0, d, cyl(np.stack([v, u, w], 1), 2, c, 6.2, 50, 80))
    return oter(0, d, cyl(np.stack([v, u, w], 1), 1, (0, 0), 6.4, -80, 80))
PTS = ((76, 44), (76, -44), (-44, 72), (-22, -76))
def dans_palier(M): return base(M, C, AV, AX, (0, 0, 1))
def g_palier(): P, T = fondre(palier, (-64, -96, -26), (96, 92, 70), 1.9, .15, 40); return dans_palier((P, T))
def palier_vis(): return reunir(*[dans_palier(bouge(base(vis(12, 22, 17, 9.5, 1.5), (0, 0, 0), (1, 0, 0), (0, -1, 0), (0, 0, -1)), (c[0], c[1], 60))) for c in PTS])

# ================================================================ silent-bloc
def silent_metal():
    return bague(reunir(prof([(31.6, -31), (34, -31), (34, 31.8), (37.5, 32.4), (37.5, 34.4), (31.6, 34.4)], .7, 96), prof([(6.3, -45.3), (12.5, -45.3), (12.5, 45.3), (6.3, 45.3)], .7, 48)))
def silent_gomme():
    def f(p):
        x, y, z = p.T; r = np.hypot(x, y); a = np.degrees(np.arctan2(y, np.abs(x)))
        b = 40 - 7 * ss(15, 31, r); d = arrondi2(np.maximum(r - 31.9, 12.2 - r), np.abs(z) - np.minimum(b, 44) + 5 * ss(27, 31, r), 1.2)
        ev = arrondi2(np.abs(r - 23.6) - 3.6, (np.abs(a) - 48) * r * np.pi / 180, 3.4); return oter(1.2, d, np.maximum(ev, np.abs(z) - 60))      # évidements devant et derrière
    return bague(fondre(f, (-33, -33, -42), (33, 33, 42), 1.4, .2, 24))
def silent_vis(): return bague(bouge(vis(12, 116, 18, 12, 1.5, 14, 34), (0, 0, 49.5)))
def silent_ecrou(): return bague(bouge(base(ecrou(12, 18, 11, 13), (0, 0, 0), (1, 0, 0), (0, -1, 0), (0, 0, -1)), (0, 0, -49.5)))

# ================================================================ fusée, moyeu-roulement (z = repère roue de freinage_arriere)
def fusee():
    def f(p):
        x, y, z = p.T; r = np.hypot(x, y); d = arrondi2(r - 56, np.abs(z + 46.1) - 5.85, 1.6)
        d = uni(5, d, arrondi2(r - (16.4 + 8 * (1 - ss(-39, -21, z))), np.maximum(-50 - z, z + 14.05), .8)); d = np.minimum(d, arrondi2(r - 15, np.maximum(-58 - z, z + 45), 1.2))
        for s in (-1, 1):
            for t in (-1, 1): d = oter(0, d, cyl(p, 2, (28.28 * s, 28.28 * t), 5.3, -60, -30), cyl(p, 2, (28.28 * s, 28.28 * t), 9.4, -40.25, -30))
        return d
    return roue(reunir(fondre(f, (-57, -57, -59), (57, 57, -13), 1.6, .1, 30), prof([(0, -16), (12.5, -16), (12.5, 22.6), (11, 23.4), (0, 23.4)], .3, 72), bouge(filet(9.95, 0, 17, 1.5, 36, 1.2), (0, 0, 23))))
def fusee_vis(): return reunir(*[roue(bouge(vis(10, 24, 13, 9, 1.25, 9), (28.28 * s, 28.28 * t, -40.25))) for s in (-1, 1) for t in (-1, 1)])
def moyeu():
    def f(p):
        x, y, z = p.T; r = np.hypot(x, y); q = np.stack([np.abs(x), np.abs(y)], 1); l = fuseau(q[:, 0], q[:, 1], (20, 20), (38.2, 38.2), 22, 15.5)
        d = uni(6, arrondi2(r - 33.5, np.maximum(-14 - z, z - 11), 1), plaque(uni(16, r - 41, l), z, 3, 12, 1.2)); d = uni(2, d, arrondi2(r - 30, np.maximum(4 - z, z - 34), 1.4))
        return oter(0, d, cyl(p, 2, (0, 0), 22.6, -20, 23), cyl(p, 2, (0, 0), 24.12, 22.5, 40), cyl(p, 2, (0, 46), 3.4, 0, 20))
    return roue(fondre(f, (-55, -55, -15), (55, 55, 35), 1.4, .13, 28))
def moyeu_bagues():
    return roue(reunir(*[prof([(12.55, a), (16.8, a), (16.8, b), (12.55, b)], .6, 72) for a, b in ((-14, 4.48), (4.52, 23))], prof([(33.4, -15.2), (36.4, -15.2), (36.4, -14.4), (34.4, -14.2), (34.4, -4), (33.4, -4)], .3, 96)))
def moyeu_joints(): return roue(reunir(prof([(16.7, 20.4), (22.7, 20.4), (22.7, 22.3), (20.6, 22.3), (19, 21.6), (17.6, 21.8), (16.7, 21)], .3, 72), prof([(16.7, -11), (22.7, -11), (22.7, -13.4), (18.5, -13.2), (16.7, -12.4)], .3, 72)))
def moyeu_abs():
    """piste magnétique du codeur, collée sur sa frette ; pôles marqués par de fins traits"""
    a = np.arange(192) * np.pi / 96; r = 36.3 - .28 * (np.arange(192) % 4 == 0); L = []
    for rr, z in ((np.full(192, 34.3), -14), (r, -14), (r, -4.6), (np.full(192, 34.3), -4.6)): L.append(np.c_[rr * np.cos(a), rr * np.sin(a), np.full(192, z)])
    P = np.vstack(L); T = []
    for i in range(4):
        for j in range(192): k = (j + 1) % 192; b = (i + 1) % 4; T += [[i * 192 + j, i * 192 + k, b * 192 + k], [i * 192 + j, b * 192 + k, b * 192 + j]]
    return roue(sens((P, np.array(T))))
def goujons():
    g = reunir(prof([(0, -1.6), (8.4, -1.6), (8.4, 3.1), (0, 3.1)], .8, 40), prof([(0, 2), (6.4, 2), (6.4, 13), (6, 13.6), (0, 13.6)], .2, 40), bouge(filet(5.95, 0, 25, 1.5, 22, 1.2), (0, 0, 13)))
    return reunir(*[roue(bouge(g, (38.18 * s, 38.18 * t, 0))) for s in (-1, 1) for t in (-1, 1)])
def moyeu_ecrou():
    return roue(bouge(reunir(prof([(10.02, 0), (17.4, 0), (17.4, 2.8), (10.02, 2.8)], .5, 72), six(30, 2.6, 12.1, 1.1, 10.02), prof([(10.02, 11.9), (12.6, 11.9), (12.1, 15.8), (10.02, 15.8)], .4, 64)), (0, 0, 23.05)))
def moyeu_capuchon():
    e = lisser([(24.1, 26.2, 0), (24.1, 33.8, .8), (26, 34.4, 1), (25.4, 43, 3), (20, 46.8, 3), (14, 46.8, 2), (11, 47.8, 2), (0, 47.8, 0)][::1], 1, 6); i = lisser([(0, 46.8, 0), (10.8, 46.8, 2), (13.8, 45.8, 2), (19.7, 45.8, 3), (24.4, 42.7, 3), (24.9, 35.3, .8), (23.1, 34.6, .8), (23.1, 26.2, 0)], 1, 6)
    return roue(rev([tuple(p) for p in e] + [tuple(p) for p in i], 72))

# ================================================================ ressort et assises
def helice():
    n, d = 6.75, 11.5; t = np.arange(0, n + 1e-6, 1 / (26 if LEGER else 32)); L = n / 2; h = np.minimum(t, n - t); k = d * 1.02; p = (HR - d - 2 * k) / (n - 2 + 1.0)
    # première spire posée, puis pas régulier ; raccord doux
    z = np.where(h < 1, k * ss(-.0, 1, h) * .55 + k * .45 * h ** 2, 0.); s = 1.55 * k
    pente = np.interp(h, [0, .55, 1.25, 9], [0.02, .55, 1, 1]); g = np.r_[0, np.cumsum((pente[1:] + pente[:-1]) / 2)]; z = g / g[-1] * (HR - d)
    a = 2 * np.pi * t + np.radians(35); r = 55.0
    return bouge(sens(tube(np.c_[r * np.cos(a), r * np.sin(a), z + d / 2], d / 2, 10 if LEGER else 12)), (R[0], R[1], ZR0))
def assise_bas():
    a = [(37, 0, 1), (70, 0, 1), (70, 4.5, 2), (66, 6, 1), (63, 6, 1), (61.5, 6, 0), (48.5, 6, 0), (47.5, 9, 1), (47.2, 17, 2.5), (43, 18.5, 2), (40, 17, 2), (38.5, 8, 2)]
    M = [prof(a, 1, 96)] + [bouge(prof([(0, 0), (4, 0), (3.4, 3), (0, 3)], .6, 20), (65.7 * np.cos(t) * .99, 65.7 * np.sin(t) * .99, 4)) for t in np.arange(6) * np.pi / 3]
    return bouge(reunir(*M), (R[0], R[1], ZC))
def assise_haut():
    a = [(24, -4, 1), (24, -38, 2), (30, -40, 3), (36, -34, 3), (38, -26, 1.5), (41, -25, 1.5), (41, -20, 1.5), (43.5, -18, 1), (47.5, -8, 1), (48.4, 0, 0), (62, 0, 0), (68, -3, 2), (71, 0, 2), (71, 7, 2), (40, 7, 2), (32, 5, 3)]
    return bouge(prof(a, 1, 96, 3), (R[0], R[1], ZR0 + HR))
def caisse():
    """fond de longeron au droit du ressort : tôle emboutie avec téton de centrage (contexte)"""
    a = [(0, -26, 0), (20, -26, 6), (23.4, 2, 6), (38, 7.2, 5), (78, 7.2, 3), (84, 14, 3), (92, 14, 0), (92, 16, 0), (82.6, 16, 4), (76.6, 9.2, 3), (37, 9.2, 5), (21.4, 4, 6), (18.4, -24, 6), (0, -24, 0)]
    return bouge(prof(a, 1, 96, 4), (R[0], R[1], ZR0 + HR))

# ================================================================ amortisseur (repère local : axe z, origine au centre de l'œil)
def amo_corps():
    def f(p):
        x, y, z = p.T; r = np.hypot(x, y); d = arrondi2(np.hypot(x, z) - 19.2, np.abs(y) - 17, .8); d = uni(5, d, arrondi2(r - (22.5 - 4.6 * (1 - ss(40, 50, z))), np.maximum(12 - z, z - 58), 2))
        return oter(0, d, cyl(p, 1, (0, 0), 16, -30, 30))
    oeil = fondre(f, (-24, -24, -21), (24, 24, 60), 1.3, .03, 14)
    t = prof([(0, 54, 0), (22.9, 54, 1), (22.9, 243, 0), (23.3, 244.5, .5), (23.3, 247, .8), (21, 250.4, 2.4), (13, 250.8, 1), (12.4, 249.4, .3), (6.6, 249.4, 0), (0, 249.4, 0)], .5, 84)
    return amo(reunir(oeil, t))
def amo_joint(): return amo(prof([(6.25, 249), (12.3, 249), (12.3, 250.6), (9.4, 251), (7.6, 253.4), (6.25, 253)], .4, 56))
def amo_gomme(): return amo(axe_y(prof([(9.4, -15.5), (13, -15.5), (13, -13.6), (16.1, -15.8), (16.1, 15.8), (13, 13.6), (13, 15.5), (9.4, 15.5)], .6, 56), 0, 0, 0))
def amo_douille(): return amo(axe_y(prof([(6.2, -18.7), (9.5, -18.7), (9.5, 18.7), (6.2, 18.7)], .5, 48), 0, 0, 0))
def amo_tige(): return amo(prof([(0, 251), (6.2, 251), (6.2, 397.4), (5.4, 398.2), (0, 398.2)], .3, 56))
def amo_goujon(): return amo(reunir(bouge(filet(5, 0, 58, 1.5, 24, 1), (0, 0, 398)), six(6, 455, 460, .4)))
def amo_vis(): return axe_y(bouge(vis(12, 68, 18, 12, 1.5, 13, 26), (0, 0, 625.9)), E[0], 0, E[2])
def amo_ecrou(): return axe_y(base(ecrou(12, 18, 10.5, 13), (0, 0, 578.3), (1, 0, 0), (0, -1, 0), (0, 0, -1)), E[0], 0, E[2])
def soufflet():
    z = np.linspace(262, 388, 46 if LEGER else 54); w = 28.4 + 3 * np.cos((z - 262) / 126 * 2 * np.pi * 8); ex = np.c_[w, z]; t = np.gradient(ex, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); it = ex - np.c_[t[:, 1], -t[:, 0]] * 1.3
    e = [(24.6, 236), (26.6, 236), (27, 238), (26, 240.5), (26, 252), (28.5, 258)] + [tuple(q) for q in ex] + [(29.5, 391), (27, 395), (24, 397.2), (6.6, 397.2)]
    i = [(6.6, 395.6), (23.5, 395.6), (26, 393.4), (28, 390)] + [tuple(q) for q in it[::-1]] + [(27, 258.5), (24.6, 252.5)]; return amo(rev(e + i, 60))
def butee(): return amo(prof([(6.7, 344, 1), (9.5, 344, 1.5), (13, 349, 4), (13.4, 354, 3), (16, 358, 3), (16.4, 363, 3), (13, 367, 3), (13, 369, 2), (17, 373, 3), (17.4, 379, 3), (14, 383, 3), (14, 385, 2), (17.6, 389, 3), (17.6, 395.4, 1), (6.7, 395.4, 1)], 1, 60, 4))
# fixation haute
def coup_tole():
    def f(p):
        x, y, z = p.T; r = np.hypot(x, y); c = uni(26, r - 31, fuseau(np.abs(x), y, (20, 0), (46, 0), 22, 15)); h = 414 + 5 * (1 - ss(24, 31, r))
        d = arrondi2(c, (np.abs(z - h - 1.6) - 1.6) * .8, 1); d = uni(2.5, d, arrondi2(np.abs(c + 1.6) - 1.6, np.abs(z - 418) - 4, 1))
        return oter(0, d, cyl(p, 2, (0, 0), 14, 400, 430), cyl(np.stack([np.abs(x), y, z], 1), 2, (46, 0), 5.4, 400, 430))
    return amo(fondre(f, (-63, -34, 411), (63, 34, 424), 1.2, .12, 24))
def coup_rondelles():
    return amo(reunir(prof([(5.2, 398.2), (24, 398.2), (27.5, 401.5), (27.5, 403), (25.8, 403), (23, 400.4), (5.2, 400.4)], .7, 72), prof([(5.2, 438), (22.5, 438), (26, 434.5), (26, 436), (23.4, 440.2), (5.2, 440.2)], .7, 72), prof([(5.2, 400.4), (7.6, 400.4), (7.6, 438), (5.2, 438)], .2, 40)))
def coup_gomme():
    b = [(7.7, 400.6), (22, 400.6, 2), (26, 404, 2), (26, 411, 3), (22.5, 414, 1), (22.5, 418.7, 0), (13.8, 418.7, 0), (13.8, 422.4, 0), (22.5, 422.4, 1), (25, 425, 3), (25, 433, 3), (21, 437.8, 2), (7.7, 437.8)]
    return amo(prof(b, .5, 72, 4))
def coup_ecrou(): return amo(bouge(ecrou(10, 16, 9, 11), (0, 0, 440.3)))
def coup_vis(): return reunir(*[amo(bouge(base(vis(10, 24, 15, 8.5, 1.5, 11), (0, 0, 0), (1, 0, 0), (0, -1, 0), (0, 0, -1)), (46 * s, 0, 413.9))) for s in (-1, 1)])

PIECES = {
    "bras": (lambda: fondre(bras, (-120, 392, -80), (512, 690, 62), 2.2, .55, 90), "bras tiré creux, platine de fusée, coupelle de ressort et chape d'amortisseur"),
    "traverse": (traverse, "traverse en tôle emboutie ouverte vers le bas, cordons de soudure"), "cordons": (cordons, "cordon de soudure du fourreau de silent-bloc"),
    "fusee": (fusee, "fusée Ø 25 à bride 4 trous"), "fusee_vis": (fusee_vis, "vis M10 de fusée"),
    "palier": (g_palier, "palier embouti d'articulation"), "palier_vis": (palier_vis, "vis M12 de palier"),
    "silent_metal": (silent_metal, "bague extérieure et douille"), "silent_gomme": (silent_gomme, "caoutchouc à évidements"), "silent_vis": (silent_vis, "vis d'articulation M12"), "silent_ecrou": (silent_ecrou, "écrou d'articulation"),
    "moyeu": (moyeu, "bague extérieure à bride"), "moyeu_bagues": (moyeu_bagues, "bagues intérieures, frette du codeur"), "moyeu_joints": (moyeu_joints, "joints de roulement"), "moyeu_abs": (moyeu_abs, "codeur ABS"),
    "goujons": (goujons, "goujons M12"), "moyeu_ecrou": (moyeu_ecrou, "écrou M20"), "moyeu_capuchon": (moyeu_capuchon, "capuchon"),
    "ressort": (helice, "ressort, fil Ø 11,5"), "assise_bas": (assise_bas, "assise inférieure"), "assise_haut": (assise_haut, "assise supérieure"), "caisse": (caisse, "appui de caisse"),
    "amo_corps": (amo_corps, "tube et œil"), "amo_joint": (amo_joint, "joint de tige"), "amo_gomme": (amo_gomme, "silent-bloc d'œil"), "amo_douille": (amo_douille, "douille d'œil"), "amo_tige": (amo_tige, "tige chromée"), "amo_goujon": (amo_goujon, "filetage M10"),
    "amo_vis": (amo_vis, "vis inférieure M12"), "amo_ecrou": (amo_ecrou, "écrou inférieur M12"), "soufflet": (soufflet, "soufflet"), "butee": (butee, "butée de choc"),
    "coup_tole": (coup_tole, "platine emboutie"), "coup_rondelles": (coup_rondelles, "cuvettes et entretoise"), "coup_gomme": (coup_gomme, "tampons"), "coup_ecrou": (coup_ecrou, "écrou de tige M10"), "coup_vis": (coup_vis, "vis M10 de platine"),
}
FONDUES = ("bras", "palier", "silent_gomme", "moyeu", "coup_tole", "cordons")
DEUX = ("bras", "traverse", "cordons")            # maillage commun aux deux côtés
if __name__ == "__main__":
    M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for k, (f, _) in PIECES.items():
        if k not in M or not sys.argv[1:] or any(k.startswith(a) for a in sys.argv[1:]):
            t = time.time(); LEGER = False; M[k] = compact(*f())
            if k not in FONDUES: M[k] = alleger(*M[k], .004, 60)          # faces planes et cylindres de révolution
            if k not in DEUX: LEGER = True; M[k + "_l"] = alleger(*(M[k] if k in FONDUES else compact(*f())), .5 if k in FONDUES else .02 if k == "ressort" else .6, 60); LEGER = False
            print(k, len(M[k][1]), len(M.get(k + "_l", ((), ()))[1]), "triangles", f"{time.time() - t:.1f} s", flush=True)
    pickle.dump(M, open(CACHE, "wb")); print("total", sum(len(M[k][1]) for k in M))
    with open(SORTIE, "w") as s:
        s.write("// Écrit par outils/suspension_ar_formes.py : ne pas modifier à la main. Suffixe _l : exemplaire allégé du côté droit.\n")
        for k, (_, c) in PIECES.items():
            for q in (k, k + "_l"):
                if q in M: s.write(scad_module("sa_m_" + q, M[q], c))
