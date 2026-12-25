#!/usr/bin/env python3
"""Pièces de la vue « toit_vitre » : panneaux, joint, cadre, rails, gouttière, chariots, câbles, store, pavillon, maquettes.

    python3 outils/toit_vitre_formes.py      # écrit scad/toit_vitre_formes.scad

Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut, essieu avant à x = 0. Unités : mm.
Nappe du toit z = R(x, y), tirée de la berline ; n = cote sur la normale extérieure (0 = dessus du verre).
Repère du rail gauche : u vers l'avant (0 = doigt avant du panneau fermé), q vers l'extérieur, w hauteur au-dessus du fond de rail
(dessus du verre à w = 42). Le mécanisme est calculé : une même fonction donne les trois positions.
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import carrosserie as ca
from maillage import scad_module, reunir, compact, bord, triangles, tube, miroir
from vitres_laterales_formes import _nappe, balayer, region, dans, arrondir, regulier, dedans, souder, droit, couper
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, "..", "scad", "toit_vitre_formes.scad")

# ---------------------------------------------------------------- nappe du toit
_P, _F, _t = ca.construire(3); TOLE = triangles(_P, _F[_t == "tole"])
_q = _P[np.unique(TOLE)]; _q = _q[(_q[:, 0] < -1385) & (_q[:, 0] > -2462) & (np.abs(_q[:, 1]) < 470) & (_q[:, 2] > 1300)]
def base(x, y): a, b = (np.asarray(x, float) + 1930) / 540, (np.asarray(y, float) / 460) ** 2; return np.stack([a ** i * b ** j for i in range(6) for j in range(5) if i + j < 7], -1)
_c = np.linalg.lstsq(base(_q[:, 0], _q[:, 1]), _q[:, 2], rcond=None)[0]
ECART = np.abs(base(_q[:, 0], _q[:, 1]) @ _c - _q[:, 2])
def R(x, y): return base(np.clip(x, -2470, -1378), np.clip(y, -475, 475)) @ _c
toit = _nappe(R, [0, 1, 2])

# ---------------------------------------------------------------- outils
def oreilles(P):
    """triangles d'un polygone simple (sommets doublés admis : ponts vers les trous), sens trigonométrique"""
    I = list(range(len(P))); T = []; k = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(I) > 3:
        best = None
        for q in range(len(I)):
            a, b, c = I[q - 1], I[q], I[(q + 1) % len(I)]; A, B, C = P[a], P[b], P[c]
            if k(A, B, C) <= 1e-9: continue
            if any(min(k(A, B, P[w]), k(B, C, P[w]), k(C, A, P[w])) >= -1e-9 for w in I if w not in (a, b, c) and min(np.abs(P[w] - A).max(), np.abs(P[w] - B).max(), np.abs(P[w] - C).max()) > 1e-7): continue
            best = q; T.append((a, b, c)); break
        if best is None:                                                 # sommet aligné : on le retire
            s = [abs(k(P[I[q - 1]], P[I[q]], P[I[(q + 1) % len(I)]])) for q in range(len(I))]; best = int(np.argmin(s))
            if s[best] > 1e-6: raise ValueError("polygone croisé")
        I.pop(best)
    return T + [tuple(I)]
aire = lambda C: (C[:, 0] * np.roll(C[:, 1], -1) - C[:, 1] * np.roll(C[:, 0], -1)).sum() / 2
def rentrer(C, c):
    t = np.roll(C, -1, 0) - C; t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9); n = np.c_[-t[:, 1], t[:, 0]]; m = n + np.roll(n, 1, 0); return C + m * c / np.maximum((m * n).sum(1, keepdims=True), .5)
def plaque(C, q0, q1, trous=(), ch=.5):
    """polygone (u, w) extrudé de q0 à q1, arêtes abattues ; renvoie P (u, q, w)"""
    B = [np.asarray(C, float), *[np.asarray(t, float) for t in trous]]; B = [b if (aire(b) > 0) == (i == 0) else b[::-1] for i, b in enumerate(B)]
    dec = np.r_[0, np.cumsum([len(b) for b in B])]; F = np.vstack([rentrer(b, ch) for b in B]); idx = list(range(len(B[0])))
    for i in sorted(range(1, len(B)), key=lambda i: -B[i][:, 0].max()):
        h = list(range(dec[i], dec[i + 1])); a = h[int(np.argmax(F[h, 0]))]
        def libre(j):
            """segment a-j sans croiser le contour courant"""
            p, r = F[a], F[idx[j]] - F[a]
            for A, B_ in [(idx[m], idx[(m + 1) % len(idx)]) for m in range(len(idx))] + [(m, dec[z] + (m + 1 - dec[z]) % len(B[z])) for z in range(1, len(B)) for m in range(dec[z], dec[z + 1])]:
                s, e = F[A], F[B_] - F[A]; d = r[0] * e[1] - r[1] * e[0]
                if abs(d) < 1e-9: continue
                t = ((s - p)[0] * e[1] - (s - p)[1] * e[0]) / d; v = ((s - p)[0] * r[1] - (s - p)[1] * r[0]) / d
                if 1e-6 < t < 1 - 1e-6 and -1e-6 < v < 1 + 1e-6: return False
            return True
        o = sorted(range(len(idx)), key=lambda j: np.linalg.norm(F[idx[j]] - F[a])); j = next(j for j in o if libre(j)); z = h.index(a)
        idx = idx[:j + 1] + h[z:] + h[:z] + [a] + idx[j:]
    T0 = [(idx[a], idx[b], idx[c]) for a, b, c in oreilles(F[idx])]; n = len(F); G = np.vstack(B); L = [(F, q0), (G, q0 + ch), (G, q1 - ch), (F, q1)]
    P = np.vstack([np.c_[c[:, 0], np.full(n, q), c[:, 1]] for c, q in L]); T = [(a, b, c) for a, b, c in T0] + [(3 * n + c, 3 * n + b, 3 * n + a) for a, b, c in T0]
    for i in range(len(B)):
        for k in range(dec[i], dec[i + 1]):
            j = dec[i] + (k + 1 - dec[i]) % len(B[i])
            for l in range(3): T += [(l * n + k, (l + 1) * n + k, (l + 1) * n + j), (l * n + k, (l + 1) * n + j, l * n + j)]
    return droit((P, np.array(T)))
def rect(u0, u1, w0, w1, r=1.5, n=4):
    r = min(r, (u1 - u0) / 2 - .01, (w1 - w0) / 2 - .01); a = np.linspace(0, np.pi / 2, n + 1); o = []
    for k, (x, y) in enumerate([(u1 - r, w1 - r), (u0 + r, w1 - r), (u0 + r, w0 + r), (u1 - r, w0 + r)]): o += [(x + r * np.cos(t + k * np.pi / 2), y + r * np.sin(t + k * np.pi / 2)) for t in a]
    return np.array(o)
def gelule(pts, r, n=8):
    """ruban de demi-largeur r autour d'une ligne brisée, bouts ronds"""
    C = np.asarray(pts, float); t = np.diff(C, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); m = np.vstack([t[:1], t[:-1] + t[1:], t[-1:]]) if len(C) > 2 else np.vstack([t, t])
    m /= np.linalg.norm(m, axis=1, keepdims=True); N = np.c_[-m[:, 1], m[:, 0]]; f = lambda p, d, s: [p + r * (np.cos(a) * d + np.sin(a) * np.array([-d[1], d[0]])) for a in s]
    return np.array([*(C + N * r), *f(C[-1], m[-1], np.linspace(np.pi / 2, -np.pi / 2, n + 1)[1:-1]), *(C - N * r)[::-1], *f(C[0], -m[0], np.linspace(np.pi / 2, -np.pi / 2, n + 1)[1:-1])])
def biel(a, b, ra, rb, n=10):
    """enveloppe de deux cercles"""
    a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; L = np.hypot(*d); g = np.arctan2(d[1], d[0]); k = np.arccos((ra - rb) / L)
    return np.array([a + ra * np.array([np.cos(t), np.sin(t)]) for t in np.linspace(g + k, g + 2 * np.pi - k, n + 4)] + [b + rb * np.array([np.cos(t), np.sin(t)]) for t in np.linspace(g - k, g + k, n)])
def barre(u0, u1, q0, q1, w0, w1, n=40):
    """barre droite découpée régulièrement dans sa longueur, pour suivre la courbure du rail"""
    u = np.linspace(u0, u1, n); S = [(q0, w0), (q1, w0), (q1, w1), (q0, w1)]; P = np.array([(x, a, b) for x in u for a, b in S]); T = [t for i in range(n - 1) for a in range(4) for b in [(a + 1) % 4] for t in ([4 * i + a, 4 * i + 4 + a, 4 * i + 4 + b], [4 * i + a, 4 * i + 4 + b, 4 * i + b])]; e = 4 * (n - 1)
    return droit((P, np.array(T + [[0, 1, 2], [0, 2, 3], [e, e + 2, e + 1], [e, e + 3, e + 2]])))
rond = lambda c, r, n=20: np.array([[c[0] + r * np.cos(a), c[1] + r * np.sin(a)] for a in np.arange(n) * 2 * np.pi / n])
axe = lambda c, r, q0, q1: plaque(rond(c, r), q0, q1, ch=.4)
def balayer_var(surf, C, prfs, D=None):
    """contour fermé, un profil (d, n) par point"""
    D = dedans(C) if D is None else D; r = np.asarray(prfs, float); n, m = r.shape[:2]; Q = C[:, None] + D[:, None] * r[..., :1]; P = surf(Q[..., 0], Q[..., 1], r[..., 1]).reshape(-1, 3); T = []
    for i in range(n):
        j = (i + 1) % n
        for u in range(m): v = (u + 1) % m; T += [[i * m + u, j * m + u, j * m + v], [i * m + u, j * m + v, i * m + v]]
    return droit((P, np.array(T)))
def lisser(C, r):
    return arrondir(C, [r] * len(C))
def cadre_(x0, x1, y, r, pas=14):
    return regulier(arrondir([(x1, -y), (x1, y), (x0, y), (x0, -y)], [r] * 4), pas, True, 0)
def coupe_fn(P, T, f):
    """garde f(P) > 0, triangles coupés sur la ligne"""
    v = f(P); pts, out = [tuple(p) for p in P], []; v = np.where(np.abs(v) < 1e-6, 1e-6, v)
    for t in T:
        s = v[t]
        if s.min() > 0: out.append(list(t)); continue
        if s.max() < 0: continue
        w = []
        for i in range(3):
            j = (i + 1) % 3
            if s[i] > 0: w.append(t[i])
            if (s[i] > 0) != (s[j] > 0): a, b = sorted((t[i], t[j])); k = v[a] / (v[a] - v[b]); pts.append(tuple(P[a] * (1 - k) + P[b] * k)); w.append(len(pts) - 1)
        out += [[w[0], w[i], w[i + 1]] for i in range(1, len(w) - 1)]
    return souder(np.array(pts), np.array(out))
def affiner(P, T, garde):
    """coupe en quatre les triangles choisis et répartit le reste sans fente (tout est subdivisé)"""
    a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]; n = len(T); Q = np.vstack([a, b, c, (a + b) / 2, (b + c) / 2, (c + a) / 2]); I = np.arange(n); A, B, C, D, E, F = (I + k * n for k in range(6))
    return souder(Q, np.vstack([np.c_[A, D, F], np.c_[D, B, E], np.c_[F, E, C], np.c_[D, E, F]]))

# ---------------------------------------------------------------- cotes
X0, Y0, VER = -1490., 385., 42.                                            # doigt avant ; axe du rail ; w du dessus du verre
MOB = cadre_(-1875, -1455, 408, 26); FIX = cadre_(-2397, -1883, 362, 14); OUV = cadre_(-2405, -1447, 415, 34)
GOU = cadre_(-2412, -1450, 431.6, 30)                                      # milieu de la gouttière
XM, YC = -1418., Y0 + 24                                                    # pignon du moteur ; ligne des câbles dans les rails
def rail(M, s=1):
    """pose (u, q, w) sur le rail gauche (s = 1) ou droit"""
    P, T = M; A = toit(X0 + P[:, 0], Y0 + P[:, 1], P[:, 2] - VER); return droit((A * [1, s, 1], T))
deux = lambda M: reunir(rail(M), rail(M, -1))
REEL = dict(pt=-324.5, s1=100., s2=380., bout=-362., bloc=-706.); MAQ = dict(pt=-165., s1=62., s2=150., bout=-166., bloc=-306.)
RK, RT, WP = 45., 75., 10.                                                 # biellette : galet de rampe, doigt de levage ; hauteur du pivot
def etat(c, pos):
    """pivot du chariot, angle de la biellette, recul et montée du doigt avant, coulisseau avant"""
    a0, a1 = np.arcsin(3 / RK), np.arcsin(23 / RK)
    if pos == 0: return dict(p=c["pt"] - c["s1"], a=a0, dx=0., dw=0., g=0.)
    if pos == 1: return dict(p=c["pt"], a=a1, dx=0., dw=0., g=0.)
    return dict(p=c["pt"] - c["s2"] - 15, a=a1, dx=-c["s2"], dw=20., g=-c["s2"] - 15)
def meca(c, pos):
    """pièces mobiles et bloc de guidage, en (u, q, w)"""
    e = etat(c, pos); p = e["p"]; d = np.array([np.cos(e["a"]), np.sin(e["a"])]); piv = np.array([p, WP]); K, H = piv + RK * d, piv + RT * d; M = {}
    f0 = etat(c, 0); T0 = np.array([f0["p"] + RT * np.cos(f0["a"]), WP + RT * np.sin(f0["a"])])
    # panneau : passe par le doigt avant et par le doigt de levage
    A = np.array([e["dx"], 13 + e["dw"]]); v = H - A; dh = T0[1] - 13; th = np.arctan2(-v[1], -v[0]) + np.arcsin(dh / np.hypot(*v)) if pos else 0.
    co, si = np.cos(th), np.sin(th)
    def pan(P): q = P[:, [0, 2]] - [0, 13]; return np.c_[A[0] + q[:, 0] * co - q[:, 1] * si, P[:, 1], A[1] + q[:, 0] * si + q[:, 1] * co]
    b = c["bout"]; g = lambda M: (pan(M[0]), M[1])
    ut = c["pt"] + RT * np.cos(np.arcsin(23 / RK)); fente = gelule([(T0[0] - 3, T0[1]), (ut + 5, T0[1])], 3.3); L0 = [(b, 10.2), (b, 37.4), (15, 37.4), (15, 10), (10, 8), (-24, 5), (-44, 5), (-54, 10.2)]
    pl = lisser(L0, 3); tr = [fente] + [rect(u, u + 34, 22, 31, 4) for u in np.arange(b + 14, -62, 48)]
    M["patte"] = g(reunir(plaque(pl, -9, -5, tr), plaque(rect(b, 15, 35.4, 37.4, .9), -29, -8.2, ch=.3)))
    M["doigts"] = g(reunir(axe((0, 13), 3, -9.6, 9.6), axe((-34, 9.5), 2.8, -9.6, 2.4)))
    M["biellette"] = reunir(plaque(biel(piv, H, 6.4, 5.2), 0, 3.2, ch=.6), axe(K, 3, 2.6, 9.7), axe(H, 3, -9.8, .6), axe(piv, 3.2, -5, 4))
    s = [plaque(rect(p - 30, p + 30, 1, 7.2, 1.6), -12.4, -.5), plaque(rect(p - 30, p + 30, 1, 7.2, 1.6), 3.7, 13.6), plaque(rect(p - 29, p - 11, 1.4, 6.8, 1.6), -2, 6), plaque(lisser([(p - 10, 4), (p + 10, 4), (p + 7, 15.5), (p - 7, 15.5)], 4), -4.6, -.4, [rond(piv, 3.25)]), plaque(rect(p - 8, p + 12, 2, 6.8, 1), 13, 21.4)]
    cy = plaque(rond((24, 5), 3.95, 16), p - 12, p + 22, ch=.5); s.append(droit((cy[0][:, [1, 0, 2]], cy[1]))); M["chariot"] = reunir(*s)
    z = e["g"]; m = lambda C: np.asarray(C, float) + [z, 0]
    cor = plaque(m(lisser([(-64, 3), (-64, 12), (-40, 33.6), (-10, 33.6), (-10, 24), (-14, 3)], 2.5)), -2.6, 2.6, [m(gelule([(-34, 9.5), (-32, 12.6), (-20, 28), (-19, 29.5)], 3.1))])
    x = np.linspace(z + c["pt"] + 30.5, z - 20, 16); ti = tube(np.c_[x, x * 0 + 9, x * 0 + 4.2], 2.5, 12)
    M["coulisseau"] = reunir(cor, plaque(m(rect(-64, -14, 1, 7.2, 1.6)), 2, 13.6), plaque(m(rect(-64, -14, 1, 7.2, 1.6)), -4.2, -2), ti)
    # bloc de guidage : rampe de la biellette et rampe du doigt avant, ouvertes sur le dessus
    u0, bas, pk = c["bloc"], 8., lambda w: None; k0 = f0["p"] + RK * np.cos(f0["a"]); k1 = c["pt"] + RK * np.cos(np.arcsin(23 / RK)); h = 3.4
    def gorge(L):
        G = gelule(L, h, 10); return G
    def encoche(L):
        """moitiés basse et haute d'une gorge débouchante, coupées à w = 30"""
        C = np.asarray(L, float); G = gelule(np.vstack([C, C[-1] + (C[-1] - C[-2]) * 3]), h, 12); n = len(G); s = [i for i in range(n) if (G[i, 1] > 30) != (G[(i + 1) % n, 1] > 30)]; i, j = s
        x = lambda i: G[i] + (G[(i + 1) % n] - G[i]) * (30 - G[i, 1]) / (G[(i + 1) % n, 1] - G[i, 1]); a, b_ = x(i), x(j); m1, m2 = G[i + 1:j + 1], np.vstack([G[j + 1:], G[:i + 1]])
        ch = np.vstack([a, m1, b_]) if m1[:, 1].max() <= 30 else np.vstack([b_, m2, a]); return ch if ch[0, 0] < ch[-1, 0] else ch[::-1]
    lk = [(k0, 13), (k0 + .08 * (k1 - k0), 13.6), (k0 + .8 * (k1 - k0), 25.6), (k0 + .92 * (k1 - k0), 29), (k1, 33)]
    lp = [(0, 13), (-2.5, 14), (-13, 25), (-18, 30)]
    top = [(u0, 30), *encoche(lk), *encoche(lp), (16, 30)]; g_ = lambda a, b, n: [(x, bas) for x in np.linspace(a, b, n)]
    long_ = [(u, 30) for u in np.arange(u0 + 20, k0 - 40, 24)]; top = [top[0], *long_, *top[1:]]
    C = np.array(g_(u0, 16, 30) + top[::-1]); M["bloc"] = reunir(plaque(C, 4, 10.6, ch=.3), barre(u0, 16, 10.2, 13.8, bas, 30))
    M["verre"] = g(reunir(plaque(rect(c["bout"] - 34 if c is MAQ else -385, 35, 38, 42, 1.4), -60, 23, ch=.4))); M["info"] = dict(p=p, K=K, H=H, th=np.degrees(th), pan=pan); return M

PR = [(-34, -1.6), (33, -1.6), (33, 11.6), (16.6, 12.8), (16.6, 30), (14.3, 30), (14.3, 9.6), (30.6, 9.6), (30.6, .6), (-13, .6), (-13, 7.6), (-10, 7.6), (-10, 9.2), (-34, 9.2), (-34, 7.6), (-15, 7.6), (-15, .6), (-34, .6)]
n_ = lambda w: w - VER
# gouttière (d > 0 vers l'intérieur du véhicule), bord extérieur collé sous le pavillon ; abaissée à l'avant pour laisser passer les câbles
GP = [(13, n_(-9)), (13, n_(1)), (11.4, n_(1)), (11.4, n_(-7.4)), (-11.4, n_(-7.4)), (-11.4, -1.2), (-28, -1.2), (-28, -2.8), (-13, -2.8), (-13, n_(-9))]
GA = [(13, n_(-9)), (13, n_(1)), (11.4, n_(1)), (11.4, n_(-7.4)), (-11.4, n_(-7.4)), (-11.4, n_(.4)), (-13.2, n_(.4)), (-13.2, n_(-1.2)), (-13, n_(-1.4)), (-13, n_(-9))]
JOINT = [(3.4, .02), (2.6, .5), (.2, .3), (-2.2, -.6), (-5, -2.6), (-5.9, -5.4), (-5, -8.4), (-2.4, -9.8), (.8, -9.2), (2.2, -7), (9, -6.2), (9, -4.4), (-.05, -4.4), (-.05, .02)]
CREUX = [(-1.4, -3.4), (-3.4, -4), (-4.2, -5.6), (-3.4, -7.4), (-1.6, -7.8), (-.8, -6)]
COLF = [(24, -11.6), (22, -8), (21, -4.4), (12, -4.4), (11, -8), (9, -11.6)]; CAF = [(2, n_(9.3)), (2, -11.8), (32, -11.8), (32, -17), (30.4, -17), (30.4, -13.4), (3.6, -13.4), (3.6, n_(9.3))]
def ligne(a, b, pas=9.): n = max(int(np.linalg.norm(np.subtract(b, a)) / pas), 1); return [tuple(np.array(a) + (np.array(b) - a) * i / n) for i in range(n)]
def chemin_cable(xl, u1, bout):
    """ligne du câble gauche : manchon du chariot, rail, virage, traverse avant, bout libre"""
    r = 55.; x1 = xl - r; L = ligne((u1, YC), (x1, YC)) + [(x1 + r * np.sin(a), YC - r + r * np.cos(a)) for a in np.linspace(0, np.pi / 2, 14)] + ligne((xl, YC - r - 4), (xl, bout)) + [(xl, bout)]; return regulier(np.array(L), 3., False, 0)
def fleche(C, h, l=7., L=26, t=22, e=3.):
    """flèche plate en relief le long d'une ligne (points 3D), normale h"""
    C = np.asarray(C, float); d = np.linalg.norm(np.diff(C, axis=0), axis=1).cumsum(); k = np.searchsorted(d, d[-1] - L); C = np.vstack([C[:k + 1], C[-1]]); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); S = np.cross(np.asarray(h, float), T); S /= np.linalg.norm(S, axis=1, keepdims=True); H = np.cross(T, S)
    m = len(C) - 1; P = [C[:m] + S[:m] * l, C[:m] - S[:m] * l]; b = C[m - 1]; q = np.vstack([P[0], P[1], b + S[m - 1] * t, b - S[m - 1] * t, C[m]]); hh = np.vstack([H[:m], H[:m], H[m - 1:m], H[m - 1:m], H[m - 1:m]]) * e / 2; N = len(q)
    F = [t_ for i in range(m - 1) for t_ in ((i, m + i, m + i + 1), (i, m + i + 1, i + 1))] + [(2 * m, m - 1, 2 * m + 2), (m - 1, 2 * m - 1, 2 * m + 2), (2 * m - 1, 2 * m + 1, 2 * m + 2)]
    A = np.array([(a, b, c) for a, b, c in F]); w = [x for u, v in bord(A) for x in ([v, u, N + u], [v, N + u, N + v])]; return droit((np.vstack([q + hh, q - hh]), np.vstack([A, A[:, ::-1] + N, np.array(w)])))

if __name__ == "__main__":
    M = {}; print("écart nappe / berline (mm) : max %.2f, moyen %.2f" % (ECART.max(), ECART.mean()))
    mm, ff, oo = dans(MOB), dans(FIX), dans(OUV); B1, B2 = ((-1890, -425), (-1440, 425)), ((-2410, -380), (-1870, 380))
    for nom, C, g, B, noir in (("mob", MOB, mm, B1, 46.), ("fix", FIX, ff, B2, 40.)):
        M[f"tv_{nom}"] = region(toit, lambda a, b: g(a, b) + 3, 0, -4, 24., *B); M[f"tv_{nom}_chant"] = balayer(toit, C, [(.7, 0), (0, -.8), (0, -3.2), (.7, -4), (3, -4), (3, 0)])
        M[f"tv_{nom}_noir"] = region(toit, lambda a, b: np.maximum(-g(a, b) - noir, 1 + g(a, b)), -4.04, -4.28, 12., *B)
    J = balayer(toit, MOB, JOINT); c = balayer(toit, MOB, CREUX); M["tv_joint"] = reunir(J, (c[0], c[1][:, ::-1]))
    M["tv_colle"] = balayer(toit, FIX, COLF); M["tv_collage"] = balayer(toit, FIX, CAF)
    # ---- rails, gouttière, traverse avant
    xs = np.linspace(-1466, -2350, 48); P = np.array([toit(x, Y0 + np.array(PR)[:, 0], np.array(PR)[:, 1] - VER) for x in xs]); m = len(PR); Q = P.reshape(-1, 3)
    T = [t for i in range(47) for a in range(m) for b in [(a + 1) % m] for t in ([i * m + a, (i + 1) * m + a, (i + 1) * m + b], [i * m + a, (i + 1) * m + b, i * m + b])]; c = oreilles(np.array(PR, float)); T += [list(t) for t in c] + [[47 * m + k for k in t[::-1]] for t in c]
    r = droit((Q, np.array(T))); M["tv_rails"] = reunir(r, miroir(r))
    k = np.clip((GOU[:, 0] + 1462) / 6, 0, 1) * (np.abs(GOU[:, 1]) < 424); M["tv_gouttiere"] = balayer_var(toit, GOU, [np.array(GA) * v + np.array(GP) * (1 - v) for v in k])
    tr = dans(cadre_(-1436.6, -1397, 424, 12)); fl = region(toit, lambda a, b: np.maximum(tr(a, b), 9.5 - np.hypot(a - XM, b)), n_(.4), n_(-1.8), 9., (-1445, -430), (-1390, 430))
    nerf = lambda x0, y0, y1, h0, h1, e=1.8: balayer(toit, np.c_[np.full(24, x0), np.linspace(y0, y1, 24)], [(0, n_(h0)), (e, n_(h0)), (e, n_(h1)), (0, n_(h1))], False, np.tile([1., 0.], (24, 1)))
    M["tv_traverse"] = reunir(fl, *[nerf(XM + d, s * a, s * b, 0, 9) for s in (-1, 1) for d, a, b in ((13, 22, 350), (-15, 22, 350), (4.2, 26, 330), (-6, 26, 330))], nerf(-1399, -420, 420, 0, 40.8), nerf(-1399, -420, 420, 39.4, 40.8, 14))
    # ---- mécanisme, fermé
    m0 = meca(REEL, 0)
    for k in ("patte", "doigts", "biellette", "chariot", "coulisseau", "bloc"): M["tv_" + k] = deux(m0[k])
    for i in (0, 1, 2): e = meca(REEL, i)["info"]; w = e["pan"](np.array([[-385., 0, 42], [35, 0, 42]])); print("position", i, "angle %.1f°" % e["th"], "bord arrière +%.0f, bord avant %+.0f, recul %.0f" % (w[0, 2] - 42, w[1, 2] - 42, 35 - w[1, 0]))
    # ---- câbles crantés et tubes de guidage
    u1 = X0 + etat(REEL, 0)["p"] + 21
    for nom, xl, s in (("g", XM + 9.6, 1), ("d", XM - 9.6, -1)):
        C = chemin_cable(xl, u1, -318); y = C[:, 1] * s; A = toit(C[:, 0], y, n_(5)); M["tv_cable_" + nom] = tube(A, np.where(np.arange(len(C)) % 2, 2.75, 2.1), 7)
        Z = C[(C[:, 0] > -1470) & (C[:, 1] > 353)][::4]; A = toit(Z[:, 0], Z[:, 1] * s, n_(5)); a, b = tube(A, 4.3, 14, bouts=False), tube(A, 3.1, 14, bouts=False); n = len(a[0]); m = len(Z)
        T = [t for z in (0, m - 1) for j in range(14) for t in ([z * 14 + j, z * 14 + (j + 1) % 14, n + z * 14 + (j + 1) % 14], [z * 14 + j, n + z * 14 + (j + 1) % 14, n + z * 14 + j])]; T = np.array(T); T[:28] = T[:28] if s else T[:28]
        T[28:] = T[28:, ::-1]; M["tv_guide_" + nom] = droit((np.vstack([a[0], b[0]]), np.vstack([a[1], b[1][:, ::-1] + n, T])))
    # ---- store
    x = np.linspace(-1712, -2340, 34); y = np.linspace(-366, 366, 41); ST = [(v, 4.6) for v in x] + [(-2352, 3.6), (-2362, 1), (-2371, -1.2), (-2379, -2)]
    def drap(e):
        """toile bombée dans les rails, ramenée à une ligne droite sur le rouleau"""
        o = []
        for a, b in ST: q = toit(a, y, n_(b) + e); k = np.clip((-2160 - a) / 185, 0, 1); k = k * k * (3 - 2 * k); q[:, 2] = q[:, 2] * (1 - k) + q[0, 2] * k; o.append(q)
        return np.array(o).reshape(-1, 3)
    a, b = drap(0), drap(-1); n, k = len(a), len(y); T = np.array([t for i in range(len(ST) - 1) for j in range(k - 1) for q in [i * k + j] for t in ([q, q + 1, q + k + 1], [q, q + k + 1, q + k])]); M["tv_toile"] = droit((np.vstack([a, b]), np.vstack([T, T[:, ::-1] + n, [t for u, v in bord(T) for t in ([v, u, n + u], [v, n + u, n + v])]])))
    yb = np.linspace(-349, 349, 30); M["tv_barre"] = balayer(toit, np.c_[np.full(30, -1711.5), yb], [(-1, n_(1.4)), (-1, n_(6.4)), (1, n_(7.4)), (14, n_(7.4)), (18, n_(5)), (18, n_(3)), (14, n_(.6)), (1, n_(.6))], False, np.tile([1., 0.], (30, 1)))
    M["tv_patins"] = deux(plaque(rect(-219, -207, 1.2, 7, 1.4), -34.4, -17, ch=.4))
    # ---- déflecteur replié
    yb = np.linspace(-364, 364, 34); M["tv_defl"] = balayer(toit, np.c_[np.full(34, -1493.), yb], [(0, n_(15)), (12, n_(14)), (15, n_(17)), (14, n_(22)), (9, n_(28)), (2, n_(31.6)), (0, n_(31)), (3, n_(26)), (5, n_(20)), (3, n_(17.4))], False, np.tile([1., 0.], (34, 1)))
    M["tv_defl_bras"] = deux(plaque(lisser([(-176, 12.6), (-176, 22), (-158, 22), (-60, 24), (6, 28), (6, 18), (-60, 16), (-158, 12.6)], 4), -24, -20.6, [rond((-168, 17), 3.2)]))
    a = np.linspace(0, 5 * 2 * np.pi, 91); h = np.c_[4.3 * np.cos(a), np.linspace(-2.4, -9.2, 91), 4.3 * np.sin(a)]; M["tv_ressort"] = tube(np.vstack([h, [[12, -9.2, 1.4], [44, -8.6, 2.6]]]), .65, 8)      # repère de l'articulation du déflecteur
    # ---- contexte : pavillon et montants, ouverture découpée
    P, T = _P, TOLE; q = P[T].mean(1); T = T[(q[:, 2] > 960) & (q[:, 0] < -700) & (q[:, 0] > -3000)]; P, T = compact(P, T); P, T = affiner(P, T, None); P, T = coupe_fn(P, T, lambda p: np.where(p[:, 2] > 1290, oo(p[:, 0], p[:, 1]), 50.))
    for axe_, v, s in ((2, 1200, 1), (0, -900, -1), (0, -2870, 1)): P, T = couper(P, T, axe_, v, s)
    P, T = compact(P, T); P, T = souder(P, T); k = (np.abs(P[:, 1]) < 445) & (P[:, 0] < -1400) & (P[:, 0] > -2450) & (P[:, 2] > 1300); P[k, 2] = R(P[k, 0], P[k, 1]); A = np.zeros_like(P); w = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    for i in range(3): np.add.at(A, T[:, i], w)
    A /= np.maximum(np.linalg.norm(A, axis=1, keepdims=True), 1e-9); n = len(P); M["tv_pavillon"] = droit((np.vstack([P, P - A * .9]), np.vstack([T, T[:, ::-1] + n, [t for u, v in bord(T) for t in ([v, u, n + u], [v, n + u, n + v])]])))
    M["tv_retour"] = balayer(toit, OUV, [(.1, 0), (.1, -13), (-1, -13), (-1, -.95)])
    # ---- tuyaux d'évacuation, bouches sous les quatre angles de la gouttière
    BO = [(-1452., 428.), (-2408., 428.)]; vit = _P[np.unique(triangles(_P, _F[_t == "vl"]))]; bo = []
    TU = []
    for i, (x, y) in enumerate(BO):
        p = toit(x, y, n_(-9)); L = [p + [0, 0, -4], p + [0, 0, -34], p + ([12, 8, -58] if i == 0 else [-10, 4, -60])]
        L += [np.array(v, float) for v in ([(-1330, 505, 1318), (-1200, 540, 1257), (-1132, 543, 1213)] if i == 0 else [(-2470, 470, 1300), (-2570, 492, 1252), (-2621, 495, 1207)])]
        S = np.array(L); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(S, axis=0), axis=1))]; t = np.linspace(0, s[-1], 60); Q = np.c_[[np.interp(t, s, S[:, k]) for k in range(3)]].T
        for _ in range(12): Q[1:-1] = (Q[:-2] + 2 * Q[1:-1] + Q[2:]) / 4; Q[:5, :2] = p[:2]
        TU.append(Q); bo.append((p, Q[-1], Q[-1] - Q[-3]))
    def creux(Q, r1, r0, n=14):
        a, b = tube(Q, r1, n, bouts=False), tube(Q, r0, n, bouts=False); m = len(Q); N = len(a[0]); T = np.array([t for z in (0, m - 1) for j in range(n) for t in ([z * n + j, z * n + (j + 1) % n, N + z * n + (j + 1) % n], [z * n + j, N + z * n + (j + 1) % n, N + z * n + j])]); T[2 * n:] = T[2 * n:, ::-1]; return droit((np.vstack([a[0], b[0]]), np.vstack([a[1], b[1][:, ::-1] + N, T])))
    t = reunir(*[creux(Q, 6, 4.3) for Q in TU]); M["tv_tuyaux"] = reunir(t, miroir(t))
    # ---- repères de l'eau, sur le cadre
    e = []; ze = lambda x, y, w=8.: toit(np.asarray(x, float), np.asarray(y, float), n_(w))
    for s in (1, -1):
        for a, b in ((-1700, -1490), (-1960, -1750), (-2010, -2170), (-2210, -2375)): x = np.linspace(a, b, 24); e.append(fleche(ze(x, x * 0 + s * 432, 16), (0, 0, 1), 5, 40, 10.5, 5))
        y = np.linspace(40, 390, 24); e.append(fleche(ze(y * 0 - 1450, s * y, 16), (0, 0, 1), 5, 40, 10.5, 5)); y = np.linspace(60, 390, 24); e.append(fleche(ze(y * 0 - 2411, s * y, 16), (0, 0, 1), 5, 40, 10.5, 5))
    M["tv_eau"] = reunir(*e)
    # ---- maquettes des trois positions : (u, q, w) -> x à droite, y en haut, z vers le lecteur ; avant de la voiture à gauche
    face = lambda M, z=0: droit((np.c_[-M[0][:, 0], M[0][:, 2], -M[0][:, 1] + z], M[1]))
    for i in range(3):
        m = meca(MAQ, i)
        for k in ("patte", "doigts", "biellette", "chariot", "coulisseau", "bloc", "verre"): M[f"tv_m{i}_{k}"] = face(m[k])
        M[f"tv_m{i}_rail"] = face(reunir(plaque(rect(-336, 26, -3, .6, .8), -14, 33, ch=.4), plaque(rect(-336, 26, -3, 30, .8), 14.3, 18, ch=.4)))
        M[f"tv_m{i}_toit"] = face(reunir(plaque(rect(42, 92, 38.6, 41.6, 1), -60, 23, ch=.4), plaque(rect(-336, -210, 38, 42, 1), -60, -24, ch=.4)))
    # ---- coupe du bord gauche : le chemin de l'eau ; x = q, y = w
    ex = lambda C, z0, z1, tr=(): (lambda M: droit((np.c_[M[0][:, 0], M[0][:, 2], M[0][:, 1]], M[1])))(plaque(C, z0, z1, tr, .15))
    f = lambda L, y: [(y - Y0 - d, v + VER) for d, v in L]
    M["tv_c_rail"] = ex(PR, -10, 10); M["tv_c_goutt"] = ex(f(GP, 431.6), -10, 10); M["tv_c_verre"] = ex(rect(-40, 408 - Y0, 38, 42, 1), -10, 10); M["tv_c_joint"] = ex(f(JOINT, 408), -10, 10, [f(CREUX, 408)]); M["tv_c_toit"] = ex(f([(0, 0), (0, -13), (-1, -13), (-1, -1), (-62, -1), (-62, 0)], 415), -10, 10)
    M["tv_c_bloc"] = ex(rect(4, 14.2, 8, 30, .6), -10, 10)
    fc = lambda L, **k: fleche([(a, b, 0) for a, b in regulier(np.array(L, float), 1.2, False, 6)], (0, 0, 1), 1.5, 7, 4.2, 4)
    M["tv_c_eau"] = reunir(fc([(60, 47), (40, 47), (31, 46)]), fc([(27.5, 34), (27.2, 20), (29, 16), (36, 14.6), (42, 9), (43, 1)]), fc([(46.5, -14), (46.5, -46)]))
    a = np.array([[46.5, -9.2, 0], [46.5, -30, 0.]]); M["tv_c_tube"] = creux(np.linspace(a[0], a[1], 4), 6, 4.6, 24)
    mt = lambda x: "[" + ",".join("[" + ",".join("%.5f" % v for v in r) + "]" for r in x) + "]"
    def rep(x, y, n):
        p = toit(x, y, n); a = toit(x + 1, y, n) - p; w = toit(x, y, n + 1) - p; a /= np.linalg.norm(a); w /= np.linalg.norm(w); v = np.cross(w, a); return [[a[i], v[i], w[i], p[i]] for i in range(3)] + [[0, 0, 0, 1]]
    pt = lambda v: "[" + ",".join("%.3f" % c for c in v) + "]"
    t = f"""// Fichier produit par outils/toit_vitre_formes.py : ne pas modifier à la main.
TVF_MOTEUR = {mt(rep(XM, 0., n_(-1.8)))}; // axe du pignon, dessous de la traverse avant
TVF_BOUCHES = [{','.join(pt(b[0]) for b in bo)}]; // bouches gauches, avant puis arrière
TVF_SORTIES = [{','.join('[' + pt(b[1]) + ',' + pt(b[1] + b[2]) + ']' for b in bo)}]; // bout des tuyaux et direction
TVF_RAIL = {pt(toit(-2352, Y0 - 34, n_(-1.6)))}; // dessous du rail gauche, à son bout arrière
TVF_PIVOT = {mt(rep(X0 - 168, Y0 - 22.3, n_(17)))}; // articulation gauche du déflecteur
TVF_ROULEAU = {pt([M["tv_toile"][0][:, 0].min(), 0, drap(-1)[-1, 2] - 11.5])}; // axe du rouleau du store, le long de y
TVF_VIS = [{','.join(mt(rep(X0 + u, Y0 - 9, n_(w))) for u, w in ((5, 32), (-150, 33.2), (-250, 33.2)))}];
""" + "".join(scad_module(k, compact(*v), f"{len(v[1])} triangles") for k, v in M.items())
    open(SORTIE, "w").write(t); print(sum(len(v[1]) for v in M.values()), "triangles", len(t) // 1000, "ko"); print({k: len(v[1]) for k, v in M.items() if len(v[1]) > 6000})
