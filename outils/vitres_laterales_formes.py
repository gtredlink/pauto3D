#!/usr/bin/env python3
"""Pièces galbées de la vue « vitres_laterales » : vitre de porte arrière, coulisse, lécheurs, custode, lunette chauffante, caisse.

    python3 outils/vitres_laterales_formes.py      # écrit scad/vitres_laterales_formes.scad

Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut, essieu avant à x = 0. Unités : mm.
Deux nappes tirées de la berline (outils/carrosserie.py) : flanc y = V(x, z) et lunette z = L(x, y). Une cote n se compte sur la
normale extérieure ; un profil est une liste (d, n), d étant le retrait depuis le contour vers l'intérieur du vitrage.
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import carrosserie as ca
from maillage import scad_module, reunir, compact, bord, triangles, tube, boite
from freinage_formes import polygone
from emballages_outils import ecrire_sur
from pare_brise_formes import rond, debout, tour, souder, droit
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, "..", "scad", "vitres_laterales_formes.scad")

# ---------------------------------------------------------------- nappes
_P, _F, _t = ca.construire(3)
tris = lambda k: triangles(_P, _F[_t == k])
zb = lambda x: 960 - (np.asarray(x, float) + 1659) * .0295                      # ligne de ceinture
def base(u, v, d): return np.stack([u ** i * v ** j for i in range(d + 1) for j in range(d + 1 - i)], -1)
_v = _P[np.unique(tris("vl"))]; _v = _v[(_v[:, 1] > 0) & (_v[:, 0] < -1700)]
_cv = np.linalg.lstsq(base((_v[:, 0] + 2300) / 500, (_v[:, 2] - 1150) / 200, 3), _v[:, 1], rcond=None)[0]
def V(x, z):
    """flanc vitré ; sous la ceinture, la vitre continue dans la porte en se redressant"""
    b = zb(x) + 4; d = np.maximum(b - z, 0); return base((x + 2300) / 500, (np.maximum(z, b) - 1150) / 200, 3) @ _cv + 40 * (1 - np.exp(-d / 92))
_l = _P[np.unique(tris("lu"))]; _cl = np.linalg.lstsq(base((_l[:, 0] + 2800) / 400, (_l[:, 1] / 500) ** 2, 4), _l[:, 2], rcond=None)[0]
def L(x, y): return base((x + 2800) / 400, (y / 500) ** 2, 4) @ _cl
def _nappe(f, sortie):
    def s(a, b, n):
        a, b, n = np.broadcast_arrays(np.asarray(a, float), np.asarray(b, float), np.asarray(n, float)); e = .5
        da = (f(a + e, b) - f(a - e, b)) / (2 * e); db = (f(a, b + e) - f(a, b - e)) / (2 * e)
        N = np.stack([-da, -db, np.ones_like(da)], -1); N /= np.linalg.norm(N, axis=-1, keepdims=True)
        return (np.stack([a, b, f(a, b)], -1) + N * n[..., None])[..., sortie]
    return s
flanc = _nappe(V, [0, 2, 1]); toit = _nappe(L, [0, 1, 2])

# ---------------------------------------------------------------- outils
def arrondir(P, r):
    """polygone aux angles adoucis, un rayon par sommet (0 : point gardé)"""
    P = np.asarray(P, float); out = []
    for i, p in enumerate(P):
        if not r[i]: out.append(p); continue
        a, b = P[i - 1] - p, P[(i + 1) % len(P)] - p; la, lb = np.linalg.norm(a), np.linalg.norm(b); k = min(r[i], la * .48, lb * .48); a, b = a / la * k, b / lb * k
        for t in np.linspace(0, 1, 9): out.append(p + (1 - t) ** 2 * a + t * t * b)
    return np.array(out)
def regulier(P, pas, ferme=True, doux=1):
    P = np.asarray(P, float); Q = np.vstack([P, P[:1]]) if ferme else P; s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; n = round(s[-1] / pas)
    t = np.arange(n) * s[-1] / n if ferme else np.linspace(0, s[-1], n + 1); C = np.c_[np.interp(t, s, Q[:, 0]), np.interp(t, s, Q[:, 1])]
    for _ in range(doux):
        M = (np.roll(C, 1, 0) + 2 * C + np.roll(C, -1, 0)) / 4
        if not ferme: M[[0, -1]] = C[[0, -1]]
        C = M
    return C
def dedans(C, ferme=True):
    """normales du contour, vers l'intérieur"""
    t = np.roll(C, -1, 0) - np.roll(C, 1, 0)
    if not ferme: t[0], t[-1] = C[1] - C[0], C[-1] - C[-2]
    t /= np.linalg.norm(t, axis=1, keepdims=True); n = np.c_[-t[:, 1], t[:, 0]]; g = C.mean(0); return n if (n * (g - C)).sum() > 0 else -n
def balayer(surf, C, prf, ferme=True, D=None):
    D = dedans(C, ferme) if D is None else D; m, n = len(prf), len(C); r = np.asarray(prf, float); T = []
    Q = C[:, None] + D[:, None] * r[None, :, :1]; P = surf(Q[..., 0], Q[..., 1], np.broadcast_to(r[None, :, 1], (n, m))).reshape(-1, 3)
    for i in range(n if ferme else n - 1):
        j = (i + 1) % n
        for u in range(m): v = (u + 1) % m; T += [[i * m + u, j * m + u, j * m + v], [i * m + u, j * m + v, i * m + v]]
    if not ferme:
        c = oreilles(r)
        T += [list(t) for t in c] + [[(n - 1) * m + k for k in t[::-1]] for t in c]
    return droit((P, np.array(T)))
def oreilles(p):
    """triangles d'un petit polygone simple, dans le sens du polygone"""
    I = list(range(len(p))); T = []; k = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    s = np.sign(sum(p[i - 1][0] * p[i][1] - p[i - 1][1] * p[i][0] for i in I))
    while len(I) > 3:
        for q in range(len(I)):
            a, b, c = I[q - 1], I[q], I[(q + 1) % len(I)]
            if k(p[a], p[b], p[c]) * s <= 1e-9: continue
            if any(min(k(p[a], p[b], p[w]) * s, k(p[b], p[c], p[w]) * s, k(p[c], p[a], p[w]) * s) >= 0 for w in I if w not in (a, b, c)): continue
            T.append((a, b, c)); I.pop(q); break
        else: raise ValueError("profil croisé")
    return T + [tuple(I)]
def region(surf, f, n0, n1, pas, lo, hi):
    """plaque là où f(a, b) < 0 : grille de triangles coupée sur la ligne f = 0"""
    x, y = np.arange(lo[0], hi[0] + pas, pas), np.arange(lo[1], hi[1] + pas, pas); X, Y = np.meshgrid(x, y, indexing="ij"); G = np.c_[X.ravel(), Y.ravel()]; F = f(G[:, 0], G[:, 1]); F = np.where(np.abs(F) < 1e-4, 1e-4, F)
    q = np.arange(len(G)).reshape(X.shape); a, b, c, d = q[:-1, :-1].ravel(), q[1:, :-1].ravel(), q[1:, 1:].ravel(), q[:-1, 1:].ravel(); pts, T = [], []
    T0 = np.vstack([np.c_[a, b, c], np.c_[a, c, d]])
    for t in T0[(F[T0] < 0).any(1)]:
        o = len(pts); m = 0
        for i in range(3):
            u, v = t[i], t[(i + 1) % 3]
            if F[u] < 0: pts.append(G[u]); m += 1
            if (F[u] < 0) != (F[v] < 0): w = (min(u, v), max(u, v)); k = F[w[0]] / (F[w[0]] - F[w[1]]); pts.append(G[w[0]] + k * (G[w[1]] - G[w[0]])); m += 1
        T += [[o, o + i, o + i + 1] for i in range(1, m - 1)]
    Q, T = souder(np.array(pts), np.array(T)); n = len(Q); P = np.vstack([surf(Q[:, 0], Q[:, 1], max(n0, n1)), surf(Q[:, 0], Q[:, 1], min(n0, n1))])
    w = [t for u, v in bord(T) for t in ([v, u, n + u], [v, n + u, n + v])]
    return droit((P, np.vstack([T, T[:, ::-1] + n, np.array(w)])))
dans = lambda C: (lambda a, b: polygone(a, b, C if np.sum(C[:, 0] * np.roll(C[:, 1], -1) - C[:, 1] * np.roll(C[:, 0], -1)) > 0 else C[::-1]))
def repere(surf, a, b, n=0.):
    """matrice : x = premier axe de la nappe (vers l'arrière sur le flanc), y = second, z = normale extérieure"""
    s = -1. if surf is flanc else 1.; p, u, w = surf(a, b, n), surf(a + s, b, n) - surf(a, b, n), surf(a, b, n + 1.) - surf(a, b, n); u /= np.linalg.norm(u); w /= np.linalg.norm(w); v = np.cross(w, u)
    return [[u[i], v[i], w[i], p[i]] for i in range(3)] + [[0, 0, 0, 1]]
def couper(P, T, axe, c, sens):
    """garde le côté sens * (coordonnée - c) > 0"""
    pts, out = [tuple(p) for p in P], []
    for t in T:
        s = [sens * (pts[i][axe] - c) for i in t]
        if min(s) >= 0: out.append(list(t)); continue
        if max(s) <= 0: continue
        poly = []
        for i in range(3):
            j = (i + 1) % 3
            if s[i] > 0: poly.append(t[i])
            if (s[i] > 0) != (s[j] > 0): k = s[i] / (s[i] - s[j]); pts.append(tuple(np.array(pts[t[i]]) * (1 - k) + np.array(pts[t[j]]) * k)); poly.append(len(pts) - 1)
        out += [[poly[0], poly[i], poly[i + 1]] for i in range(1, len(poly) - 1)]
    return np.array(pts), np.array(out)

# ---------------------------------------------------------------- contours
_T = tris("vl"); _T = _T[_P[_T].mean(1)[:, 1] > 0]; _b = _P[max(ca.boucles(None, _T), key=len)][:, [0, 2]]
_h = _b[_b[:, 1] > zb(_b[:, 0]) + 14]; _h = _h[np.argsort(_h[:, 0])]
def haut(x, d):
    """bord haut du vitrage latéral, en retrait de d"""
    g = lambda x: np.interp(x, _h[:, 0], _h[:, 1]); s = (g(x + 12) - g(x - 12)) / 24; return g(x) - d * np.sqrt(1 + s * s)
XA, XR, XC = -1796., -2474., -2512.                      # bords avant et arrière de la vitre de porte, bord avant de la custode
def porte(d=0., bas=-56.):
    x = np.linspace(XR + d, XA - d, 26); H = [(u, float(haut(u, 16 + d))) for u in x]
    return arrondir([(XA - d, float(zb(XA)) + bas), *H[::-1], (XR + d, float(zb(XR)) + bas)], [12, 26] + [0] * 24 + [26, 12])
def custode(d=0.):
    x = np.linspace(XC - d, -2836, 90); z0 = zb(x) + 7 + d; z1 = haut(x, 7 + d); k = z1 > z0 + 8; x, z1 = x[k][::6], z1[k][::6]
    return arrondir([(x[0], float(zb(x[0])) + 7 + d), *zip(x, z1), (x[-1] - 7, float(zb(x[-1])) + 7 + d)], [20, 24] + [0] * (len(x) - 1) + [9])
_T = tris("lu"); LUN0 = regulier(_P[max(ca.boucles(None, _T), key=len)][:, :2], 16, True, 6)
LUN = LUN0 + dedans(LUN0) * 5; POR = regulier(porte(), 13); CUS = regulier(custode(), 8)

# ---------------------------------------------------------------- lunette chauffante
EP = 4.0; NL = -.8; SF = NL - EP; FE = -12.2                # épaisseur du verre ; dessus du verre collé ; sa face collée ; feuillure
BL = ((-3240, -540), (-2430, 540)); rl = dans(LUN)
XF = [-2618 - 33.5 * k for k in range(14)]                                       # filaments, au milieu
def bus(x): return 405 + (-2600 - x) * .055                                                    # demi-largeur du réseau
arc = lambda x, y: x + 24 * (y / 450) ** 2
def filament(x0, w=2.4, y0=None, y1=None, n=25, h=.3):
    y = np.linspace(-bus(x0) if y0 is None else y0, bus(x0) if y1 is None else y1, n); x = arc(x0, y); C = np.c_[x, y]
    return balayer(toit, C, [(-w / 2, SF - .3), (w / 2, SF - .3), (w / 2, SF - .3 - h), (-w / 2, SF - .3 - h)], False)
def noir_l(a, b): r = rl(a, b); return np.maximum(-r - np.where(np.abs(b) > 300, 66, 52) - 14 * np.clip((np.abs(b) - 250) / 150, 0, 1), 1.5 + r) * 1.
def points_l():
    """deux rangées de points au bord de la sérigraphie"""
    out = []; per = np.linalg.norm(np.roll(LUN, -1, 0) - LUN, axis=1).sum(); D = dedans(LUN); n0 = len(LUN); vus = np.zeros((0, 2))
    for e, R in ((6.5, 3.2), (15, 2.)):
        for s in np.arange(0, n0, n0 * 15. / per):
            i = int(s); t = s - i; j = (i + 1) % n0; c, d = LUN[i] * (1 - t) + LUN[j] * t, D[i] * (1 - t) + D[j] * t; r = np.linspace(30, 130, 201); q = c + d * r[:, None]; k = int(np.argmax(noir_l(q[:, 0], q[:, 1]) > 0)); p = c + d * (r[k] + e)
            if len(vus) and np.hypot(*(vus - p).T).min() < R + 4.5: continue
            vus = np.vstack([vus, p]); w = np.arange(6) * np.pi / 3; X, Y = p[0] + R * np.cos(w), p[1] + R * np.sin(w)
            T = [[0, k, k + 1] for k in range(1, 5)] + [[6, 6 + k + 1, 6 + k] for k in range(1, 5)] + [u for k in range(6) for u in ([k, 6 + k, 6 + (k + 1) % 6], [k, 6 + (k + 1) % 6, (k + 1) % 6])]
            out.append(droit((np.vstack([toit(X, Y, SF), toit(X, Y, SF - .25)]), np.array(T))))
    return reunir(*out)
FEUILLURE = [(36, FE), (-6, FE), (-8, -1.4), (-11, -1.4), (-11, -2.6), (-7, -2.6), (-4.8, FE - 1.2), (36, FE - 1.2)]
CORDON = [(14, SF - .3), (13.6, FE + 2.6), (14, FE + .3), (22, FE + .3), (22.4, FE + 2.6), (22, SF - .3)]

# ---------------------------------------------------------------- verre brisé, échantillons plats de 200 mm (x, y), épaisseur en z
rng = np.random.default_rng(43)
def prisme(q, z0, z1):
    n = len(q); P = np.vstack([np.c_[q, np.full(n, z1)], np.c_[q, np.full(n, z0)]]); T = [[0, k, k + 1] for k in range(1, n - 1)] + [[n, n + k + 1, n + k] for k in range(1, n - 1)]
    return droit((P, np.array(T + [u for k in range(n) for u in ([k, n + k, n + (k + 1) % n], [k, n + (k + 1) % n, (k + 1) % n])])))
def trempe(n=32):
    """désagrégation en dés ; le coin bas droit s'est détaché"""
    s = 200 / n; g = np.stack(np.meshgrid(np.arange(n + 1) * s - 100, np.arange(n + 1) * s - 100, indexing="ij"), -1); j = rng.uniform(-.34, .34, g.shape) * s; j[[0, -1], :, 0] = 0; j[:, [0, -1], 1] = 0; g = g + j; out, chute, car = [], [], 0
    for a in range(n):
        for b in range(n):
            q = np.array([g[a, b], g[a + 1, b], g[a + 1, b + 1], g[a, b + 1]]); c = q.mean(0); q = c + (q - c) * .93
            if c[0] - c[1] > 118 + 9 * np.sin(c[0] * .3): chute.append(q - c); continue
            car += (-75 <= c[0] <= -25) and (0 <= c[1] <= 50); out.append(prisme(q, -4, 0))
    for k, q in enumerate(chute[:46]):
        w = rng.uniform(0, 6.3); R = np.array([[np.cos(w), -np.sin(w)], [np.sin(w), np.cos(w)]]); m = prisme(q @ R, -4, 0)
        out.append((m[0] + [40 + 9.4 * (k % 9) + rng.uniform(-1, 1), -112 - 8.6 * (k // 9), 0], m[1]))
    print("fragments dans le carré de 5 x 5 cm :", car); return reunir(*out)
def eclats(z0, z1, graine):
    """verre feuilleté : longues fêlures rayonnantes et en cercles, les morceaux restent en place"""
    r = np.random.default_rng(graine); A = np.sort(np.arange(15) * 2 * np.pi / 15 + r.uniform(-.13, .13, 15)); R = [0, 9, 24, 50, 92, 210]; c0 = np.array([-18., 22.]); N = np.zeros((6, 15, 2)); out = []
    for i in range(6): N[i] = c0 + (R[i] * r.uniform(.88, 1.12, 15) if i else 0)[:, None] * np.c_[np.cos(A), np.sin(A)] if i else c0
    for i in range(5):
        for k in range(15):
            q = [N[i, k], N[i + 1, k], N[i + 1, (k + 1) % 15], N[i, (k + 1) % 15]]; q = q[1:] + q[:1] if i else q[:3]
            for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)):
                w = []
                for u, v in zip(q, q[1:] + q[:1]):
                    du, dv = 100 - s * u[ax], 100 - s * v[ax]
                    if du >= 0: w.append(u)
                    if du * dv < 0: w.append(u + (v - u) * du / (du - dv))
                q = w
                if not q: break
            if len(q) < 3: continue
            q = np.array(q); c = q.mean(0); d = np.linalg.norm(q - c, axis=1, keepdims=True); q = q - (q - c) / np.maximum(d, 1e-6) * np.minimum(.9, d * .3); out.append(prisme(q, z0, z1))
    return reunir(*out)

if __name__ == "__main__":
    M = {}; J = lambda C, lo: C[int(np.argmin(np.hypot(*(C - lo).T)))]
    # ---- vitre de porte, coulisse, cadre, lécheurs
    N0 = -7.; g = dans(POR); lo, hi = (XR - 10, 890), (XA + 10, 1390)
    M["vl_vitre"] = region(flanc, lambda a, b: g(a, b) + 2.5, N0, N0 - EP, 26., lo, hi); M["vl_vitre_chant"] = balayer(flanc, POR, [(.6, N0), (0, N0 - .8), (0, N0 - EP + .8), (.6, N0 - EP), (2.5, N0 - EP), (2.5, N0)])
    K = [(XA, 812), *arrondir([(XA, 940), *[(u, float(haut(u, 16))) for u in np.linspace(XA, XR, 26)], (XR, 940)], [0, 26] + [0] * 24 + [26, 0]), (XR, 812)]; K = regulier(K, 14, False)
    c = N0 - EP / 2; g_ = [(-3.6, -5.6), (-3.6, 5.6), (-2, 6.4), (9, 6.4), (10.4, 5), (6.4, 2.3), (5.6, 3.9), (-.9, 4.1), (-.9, -4.1), (5.6, -3.9), (6.4, -2.3), (10.4, -5), (9, -6.4), (-2, -6.4)]
    M["vl_coulisse"] = balayer(flanc, K, [(d, n + c) for d, n in g_], False)
    M["vl_cadre"] = balayer(flanc, K, [(-4.2, 7.0 + c), (7, 7.0 + c), (7, 8.2 + c), (-15.6, 8.2 + c), (-15.6, 7.0 + c), (-5.4, 7.0 + c), (-5.4, -16 + c), (-4.2, -16 + c)], False)
    xs = np.linspace(XR + 10, XA - 10, 40); B = np.c_[xs, zb(xs) + 3]; D = np.tile([0., 1.], (40, 1))
    le = [(-10, 10), (-10, 11.2), (4, 11.2), (6.5, 9), (6, 3), (4.2, .3), (3.2, .8), (3.4, 4), (1, 6), (-4, 4.5), (-6.5, .3), (-7.6, .8), (-6, 5.8), (0, 8.2), (0, 10)]
    li = [(-17, -13), (-17, -11.8), (0, -11.8), (0, -9), (-6, -5.8), (-7.6, -1.2), (-6.5, -.7), (-4, -4.5), (2, -6), (4.6, -1.2), (5.6, -.7), (6.4, -3), (5, -10), (3, -13)]
    M["vl_lecheur_ext"] = balayer(flanc, B, [(d, n + N0) for d, n in le], False, D); M["vl_lecheur_int"] = balayer(flanc, B, [(d, n + N0 - EP) for d, n in li], False, D)
    # ---- custode encapsulée
    g = dans(CUS); lo, hi = (-2850, 975), (-2500, 1310); C18 = regulier(custode(4), 8)
    M["vl_custode"] = region(flanc, lambda a, b: g(a, b) + 4, NL, SF, 13., lo, hi); M["vl_custode_noir"] = region(flanc, lambda a, b: np.maximum(g(a, b) + 9.2, -g(a, b) - 34), SF - .06, SF - .27, 6.5, lo, hi)
    M["vl_custode_cadre"] = balayer(flanc, CUS, [(-1.5, NL + .9), (6.5, NL + .9), (9, NL + .1), (9, NL + .02), (4, NL + .02), (4, SF - .02), (9, SF - .02), (9, SF - 1.4), (3, SF - 3.6), (-2, SF - 2), (-4, SF - .5), (-3.6, NL - 1)])
    M["vl_custode_colle"] = balayer(flanc, C18, [(d - 3, n) for d, n in CORDON]); M["vl_custode_feuillure"] = balayer(flanc, CUS, [(d * .8 if d > 0 else d, n) for d, n in FEUILLURE])
    # ---- lunette
    M["vl_lunette"] = region(toit, lambda a, b: rl(a, b) + 3, NL, SF, 20., *BL); M["vl_lunette_chant"] = balayer(toit, LUN, [(.6, NL), (0, NL - .8), (0, SF + .8), (.6, SF), (3, SF), (3, NL)])
    M["vl_lunette_noir"] = region(toit, noir_l, SF - .06, SF - .27, 10., *BL); M["vl_lunette_points"] = points_l()
    bb = []
    for s in (-1, 1):
        x = np.linspace(XF[0] + 8, XF[-1] - 8, 24); bb.append(balayer(toit, np.c_[arc(x, bus(x)), s * bus(x)], [(-5, SF - .3), (5, SF - .3), (5, SF - .7), (-5, SF - .7)], False))
    M["vl_bus"] = reunir(*bb)
    x = np.linspace(XF[0], XF[-1], 20); M["vl_filaments"] = reunir(*[filament(x) for x in XF], *[balayer(toit, np.c_[x, 0 * x + y], [(-.8, SF - .62), (.8, SF - .62), (.8, SF - .85), (-.8, SF - .85)], False) for y in (-120, 120)])
    a0 = [-2548, -2572]; lien = [balayer(toit, np.c_[np.linspace(arc(a0[1], 368) - 1, arc(a0[0], 368) + 1, 4), np.full(4, -368.)], [(-2.5, SF - .3), (2.5, SF - .3), (2.5, SF - .7), (-2.5, SF - .7)], False)]
    M["vl_antenne"] = reunir(*[filament(x, 3., -368, 330) for x in a0], *lien)
    M["vl_lunette_colle"] = balayer(toit, LUN, CORDON); M["vl_lunette_feuillure"] = balayer(toit, LUN, FEUILLURE)
    M["vl_lunette_joint"] = balayer(toit, LUN, [(5, NL + .05), (4.6, NL + .7), (1, NL + 1.7), (-4, NL + 1.9), (-5.2, NL + 1), (-3.4, NL + .2), (-1.6, NL - 1), (-4.2, NL - 3.2), (-3.8, NL - 4), (-1.4, SF - .6), (-1, SF - 1.6), (6, SF - 1.6), (6, SF - .35), (-.25, SF - .35), (-.25, NL + .05)])
    # ---- caisse, tronçon arrière
    P, T = _P, tris("tole"); q = P[T].mean(1); T = T[(q[:, 0] < -1560) & (q[:, 2] > 700)]
    for axe, v, s in ((0, -1690, -1), (0, -3290, 1), (2, 850, 1)): P, T = couper(P, T, axe, v, s)
    P, T = compact(P, T); P, T = souder(P, T); k = (P[:, 1] > 760) & (np.abs(P[:, 2] - zb(P[:, 0])) < 6) & (P[:, 0] > XR - 20); P[k] += [0, 11, -9]; A = np.zeros_like(P); w = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    for k in range(3): np.add.at(A, T[:, k], w)
    A /= np.linalg.norm(A, axis=1, keepdims=True); n = len(P); M["vl_caisse"] = droit((np.vstack([P, P - A * 1.3]), np.vstack([T, T[:, ::-1] + n, [t for u, v in bord(T) for t in ([v, u, n + u], [v, n + u, n + v])]])))
    # ---- échantillons et étiquettes
    M["vl_trempe"] = trempe(); M["vl_feuil_ext"] = eclats(.4, 2.5, 5); M["vl_feuil_int"] = eclats(-2.5, -.4, 9)
    M["vl_colle_et"] = tour(25, 26, 196, 66); M["vl_colle_txt"] = reunir(ecrire_sur(debout(25), "COLLE PARE-BRISE", 13, -3, 111, 150), ecrire_sur(debout(25), "polyuréthane", 8, -17, 111, 150))
    M["vl_net_et"] = tour(29, 22, 92, 78); M["vl_net_txt"] = reunir(ecrire_sur(rond(29), "NETTOYANT", 11, 62, 0, 66), ecrire_sur(rond(29), "VITRAGE", 11, 42, 0, 66))
    M["vl_prim_et"] = tour(19, 12, 54, 52); M["vl_prim_txt"] = reunir(ecrire_sur(rond(19), "PRIMAIRE", 8.5, 34, 0, 44), ecrire_sur(rond(19), "NOIR", 8.5, 20, 0, 44))
    M["vl_arg_et"] = tour(14, 6, 34, 40); M["vl_arg_txt"] = reunir(ecrire_sur(rond(14), "VERNIS", 7, 23, 0, 32), ecrire_sur(rond(14), "ARGENT", 7, 11, 0, 32))
    m = lambda x: "[" + ",".join("[" + ",".join("%.5f" % v for v in r) + "]" for r in x) + "]"; X = lambda s, k: float(arc(XF[k], bus(XF[k])))
    t = f"""// Fichier produit par outils/vitres_laterales_formes.py : ne pas modifier à la main.
VLF_PINCES = [{','.join(m(repere(flanc, x, float(zb(x)) - 56, N0 - EP / 2)) for x in (-1965., -2305.))}]; // milieu de l'épaisseur, bord bas de la vitre ; y vers le haut du verre
VLF_BROCHES = [{','.join(m(repere(flanc, *p, SF - 2.6)) for p in ((-2517., 1040.), (-2517., 1225.), (-2740., 1004.)))}]; // broches de centrage de la custode, sous l'encapsulage
VLF_COSSES = [{','.join(m(repere(toit, X(1, k), s * bus(XF[k]), SF - .7)) for s, k in ((1, 7), (-1, 7)))}, {m(repere(toit, -2560 + 24 * (368 / 450) ** 2, -368., SF - .7))}]; // chauffage gauche, chauffage droit, antenne
""" + "".join(scad_module(k, compact(*v), f"{len(v[1])} triangles") for k, v in M.items())
    open(SORTIE, "w").write(t); print({k: len(v[1]) for k, v in M.items()}, sum(len(v[1]) for v in M.values()), len(t) // 1000, "ko")
    for k in ("vl_vitre", "vl_custode", "vl_lunette", "vl_caisse", "vl_coulisse"): print(k, np.round(M[k][0].min(0)), np.round(M[k][0].max(0)))
