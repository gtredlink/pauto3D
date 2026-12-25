#!/usr/bin/env python3
"""Pièces de la vue « pneus » : pneu tourisme 205/55 R16 radial sans chambre, écorché en escalier, et étiquette européenne.

    python3 outils/pneus_formes.py                 # écrit scad/pneus_formes.scad
    python3 outils/pneus_formes.py --section X.png # dessine en plus la section méridienne (contrôle)

Repère : origine au centre de la roue, Y = axe de roue (+Y vers l'extérieur du véhicule), X vers l'avant, Z vers le haut (mm).
Section dans le plan (r, y) ; angle a (degrés) compté de +X vers +Z. Assise de jante à r = 203,2.
Corps complet de 100° à 360° ; secteur ouvert de 0° à 100°, où chaque couche s'arrête plus loin que celle qui la recouvre.
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module, reunir, tube, compact, bord
ICI = os.path.dirname(os.path.abspath(__file__)); SCAD = os.path.join(ICI, "..", "scad")
RJ, RE, A0, A1 = 203.2, 316., 0., 100.
rad = np.deg2rad

# ================================================================ courbes et sections
def chaikin(P, n=3):
    P = np.asarray(P, float)
    for _ in range(n):
        Q = np.empty((2 * len(P) - 2, 2)); Q[0::2] = .75 * P[:-1] + .25 * P[1:]; Q[1::2] = .25 * P[:-1] + .75 * P[1:]
        P = np.vstack([P[:1], Q, P[-1:]])
    return P
def alleger(P, err=.03):
    """Douglas-Peucker sur une ligne ouverte"""
    P = np.asarray(P, float); k = np.zeros(len(P), bool); k[[0, -1]] = 1; pile = [(0, len(P) - 1)]
    while pile:
        i, j = pile.pop()
        if j - i < 2: continue
        d = P[j] - P[i]; L = np.hypot(*d); v = P[i + 1:j] - P[i]
        e = np.abs(v[:, 0] * d[1] - v[:, 1] * d[0]) / L if L > 1e-9 else np.hypot(*v.T)
        m = int(e.argmax())
        if e[m] > err: m += i + 1; k[m] = 1; pile += [(i, m), (m, j)]
    return P[k]
def absc(P): return np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
class Courbe:
    """ligne (r, y) paramétrée par sa longueur, avec sa normale n = (ty, -tr)"""
    def __init__(s, P): s.P = np.asarray(P, float); s.s = absc(s.P); s.L = s.s[-1]
    def p(s, x): return np.stack([np.interp(x, s.s, s.P[:, i]) for i in (0, 1)], -1)
    def n(s, x):
        x = np.asarray(x, float); t = s.p(np.minimum(x + .4, s.L)) - s.p(np.maximum(x - .4, 0)); t /= np.linalg.norm(t, axis=-1, keepdims=True)
        return np.stack([t[..., 1], -t[..., 0]], -1)
    def dec(s, x, d): return s.p(x) + s.n(x) * np.asarray(d, float)[..., None]
    def en(s, cond): return s.s[np.nonzero(cond(s.P))[0][0]]                      # première abscisse où la condition est vraie
# peau extérieure, du sommet au talon : galbe du sommet, épaule arrondie, flanc bombé, cordon de protection de jante, talon
PEAU = Courbe(chaikin([(316, 0), (315.8, 22), (315, 46), (313.7, 66), (311.3, 80), (306, 91.5), (296, 98.3), (284, 101.2), (270, 102.6), (256, 102.4), (243, 99.8), (233, 96.2),
                       (227, 93.4), (223.6, 93), (221.4, 91.2), (219.2, 86), (215, 82.6), (210, 82.3), (206.5, 82.3), (203.6, 81.4), (203.2, 78), (203.2, 72), (203.2, 65),
                       (203.6, 62.6), (206, 63.2), (213, 65.2)], 4))
# fibre neutre de la nappe carcasse, du sommet au talon, sous la tringle, puis retournement contre le bourrage
K = Courbe(chaikin([(301, 0), (300.8, 22), (300, 46), (298.8, 62), (296.8, 75), (293, 84.5), (286, 91.5), (275, 95.8), (262, 97.2), (250, 95), (239, 88.6), (228, 79.6), (219, 72), (213, 68.7),
                    (207.6, 68.2), (206.3, 71), (206.3, 75.6), (207.6, 78), (213, 78.2), (220, 80.4), (230, 86.2), (239, 91.6), (247, 95.8), (253, 98)], 4))
S_BAS = K.en(lambda P: (P[:, 0] < 208) & (P[:, 1] > 60)); S_SOUS = K.en(lambda P: (P[:, 1] > 73) & (P[:, 0] < 208))
S_INT = K.en(lambda P: (P[:, 0] < 212.5) & (P[:, 1] < 72) & (P[:, 1] > 60))        # fin de la gomme intérieure
TRI = np.array([211.0, 73.4]); PAS_T, R_T = 1.42, .65                               # tringle : 5 x 5 fils
W_C1, W_C2, W_N, W_SC = 79., 74., 82., 84.                                        # demi-largeurs : ceintures 1 et 2, nappe, sous-couche
def s_y(w): return K.en(lambda P: P[:, 1] >= w)
def lig(c, a, b, d, err=.05):
    x = np.linspace(a, b, max(3, int(abs(b - a) / .7))); return alleger(c.dec(x, np.full(len(x), float(d)) if np.isscalar(d) else d(x)), err)
def sym(H): H = np.asarray(H); return np.vstack([H[::-1] * [1, -1], H[1:] if abs(H[0, 1]) < 1e-6 else H])        # de -y à +y, H part du sommet
def bande(a, b, d0, d1, err=.09): return np.vstack([sym(lig(K, a, b, d1, err)), sym(lig(K, a, b, d0, err))[::-1]])
# profondeur du fond de gomme sous la peau, le long de l'abscisse de la peau
S_R = PEAU.en(lambda P: P[:, 1] >= 59.5); S_EP = PEAU.en(lambda P: P[:, 1] >= 74); S_FIN = PEAU.en(lambda P: P[:, 0] <= 292)
def fond(x): return np.interp(x, [0, S_R, S_EP, S_FIN], [8, 8, 7.6, .5])
L_SOMMET = sym(lig(PEAU, 0, S_FIN, lambda x: -fond(x)))
P_LINER = bande(0, S_INT, -2.4, -.6)
P_CARC = bande(0, K.L, -.5, .5)
P_C1, P_C2 = bande(0, s_y(W_C1), .65, 1.85), bande(0, s_y(W_C2), 1.95, 3.15)
P_NAP, P_SC = bande(0, s_y(W_N), 3.25, 4.35), bande(0, s_y(W_SC), 4.45, 5.9)
def e_int(x): return np.interp(x, [0, s_y(W_SC) + .4, s_y(W_SC) + 2.5, K.L], [6.0, 6.0, .6, .6])
S_KH = K.en(lambda P: (P[:, 0] <= 285) & (P[:, 1] > 80))
P_ROUL = np.vstack([L_SOMMET, sym(lig(K, 0, S_KH, e_int))[::-1]])                   # gomme de roulement sans les pains
S_FB = PEAU.en(lambda P: P[:, 0] <= 221); S_TB = K.L - 0; 
S_T22 = K.en(lambda P: (P[:, 0] >= 221) & (P[:, 1] > 79.5) & (np.arange(len(P)) > np.nonzero(P[:, 0] < 207)[0][-1]))
S_TOP = K.en(lambda P: (P[:, 0] <= 252) & (P[:, 1] > 80))
_n = K.n(np.array([K.L])); _bout = K.p(np.array([K.L])) + [[.25, .1]]                  # au-delà du bord retourné de la carcasse
H_FLANC = np.vstack([lig(PEAU, S_FIN, S_FB, 0.), lig(K, S_T22, K.L, -.6), _bout - .7 * _n, _bout + .7 * _n, lig(K, S_TOP - .8, S_KH, .6)])
H_TALON = np.vstack([lig(PEAU, S_FB, PEAU.L, 0.), lig(K, S_INT + .2, S_T22, -.6)])
S_AP0 = K.en(lambda P: (P[:, 0] <= 215.6) & (P[:, 1] < 80) & (P[:, 1] > 60)); S_AP1 = K.en(lambda P: (P[:, 0] <= 246) & (P[:, 1] > 80))
S_AT0 = K.en(lambda P: (P[:, 0] >= 215.6) & (np.arange(len(P)) > np.nonzero(P[:, 0] < 207)[0][-1])); S_AT1 = K.en(lambda P: (P[:, 0] >= 245.6) & (np.arange(len(P)) > np.nonzero(P[:, 0] < 207)[0][-1]))
H_BOUR = np.vstack([lig(K, S_AP0, S_AP1, .6), lig(K, S_AT1, S_AT0, .6)])
P_CORPS = np.vstack([L_SOMMET, lig(PEAU, S_FIN, PEAU.L, 0.), lig(K, S_INT + .4, 0, -2.4, .1), (lig(K, S_INT + .4, 0, -2.4, .1)[:-1] * [1, -1])[::-1], (lig(PEAU, S_FIN, PEAU.L, 0.) * [1, -1])[::-1]])

# ================================================================ triangulation d'un polygone (avec trous)
def aire(P): x, y = np.asarray(P).T; return .5 * np.sum(x * np.roll(y, -1) - y * np.roll(x, -1))
def oreilles(P):
    P = np.asarray(P, float); I = list(range(len(P)))
    if aire(P) < 0: I.reverse()
    T = []; cr = lambda a, b, c: (b[..., 0] - a[..., 0]) * (c[..., 1] - a[..., 1]) - (b[..., 1] - a[..., 1]) * (c[..., 0] - a[..., 0])
    while len(I) > 3:
        Q = P[I]; A, C = np.roll(Q, 1, 0), np.roll(Q, -1, 0); ar = cr(A, Q, C); ok = None
        # d'abord les oreilles bien formées
        q = ar / np.maximum(((A - C) ** 2).sum(1) + ((A - Q) ** 2).sum(1) + ((C - Q) ** 2).sum(1), 1e-12)
        for i in np.argsort(-q):
            if ar[i] <= 1e-12: break
            a, b, c = A[i], Q[i], C[i]
            d = (cr(a, b, Q) >= -1e-10) & (cr(b, c, Q) >= -1e-10) & (cr(c, a, Q) >= -1e-10)
            d &= (np.abs(Q - a).sum(1) > 1e-9) & (np.abs(Q - b).sum(1) > 1e-9) & (np.abs(Q - c).sum(1) > 1e-9)
            if not d.any(): ok = i; break
        if ok is None: ok = int(np.argmin(np.abs(ar)))                              # points alignés
        n = len(I)
        if ar[ok] > 1e-12: T.append([I[ok - 1], I[ok], I[(ok + 1) % n]])
        I.pop(ok)
    T.append(I); return np.array(T)
def percer(C, trous):
    """relie chaque trou au contour par un pont -> un seul polygone simple"""
    C = [tuple(p) for p in (C if aire(C) > 0 else C[::-1])]
    for H in sorted(trous, key=lambda h: -max(p[0] for p in h)):
        H = [tuple(p) for p in (H if aire(H) < 0 else H[::-1])]; k = max(range(len(H)), key=lambda i: H[i][0]); h = np.array(H[k]); D = np.array(C)
        for j in np.argsort(((D - h) ** 2).sum(1)):
            if (np.abs(D - D[j]).sum(1) < 1e-9).sum() > 1: continue                 # sommet déjà pris par un pont
            u, L = D[j] - h, None; ok = True
            for R in (D, np.array(H)):
                a, b = R, np.roll(R, -1, 0); d = b - a; den = u[0] * d[:, 1] - u[1] * d[:, 0]
                with np.errstate(all="ignore"):
                    t = ((a[:, 0] - h[0]) * d[:, 1] - (a[:, 1] - h[1]) * d[:, 0]) / den; s = ((a[:, 0] - h[0]) * u[1] - (a[:, 1] - h[1]) * u[0]) / den
                if np.any((t > 1e-6) & (t < 1 - 1e-6) & (s > -1e-6) & (s < 1 + 1e-6)): ok = False; break
            if ok: break
        C = C[:j + 1] + H[k:] + H[:k + 1] + C[j:]
    return np.array(C)

# ================================================================ maillages de révolution
def pol(r, y, a): a = rad(a); return np.stack([r * np.cos(a), y * np.ones_like(a), r * np.sin(a)], -1)
def oriente(M):
    P, T = M; v = P[T]; return M if np.einsum("ij,ij->", v[:, 0], np.cross(v[:, 1], v[:, 2])) > 0 else (P, T[:, ::-1])
def anneaux(G, capuchon):
    """G : (colonnes, points de l'anneau fermé, 3) ; capuchon : triangles du bouchon, pour chaque bout"""
    n, m = G.shape[:2]; i, j = np.meshgrid(np.arange(n - 1), np.arange(m), indexing="ij"); i, j = i.ravel(), j.ravel(); k = (j + 1) % m
    a, b, c, d = i * m + j, i * m + k, (i + 1) * m + k, (i + 1) * m + j; P = G.reshape(-1, 3)
    court = np.linalg.norm(P[a] - P[c], axis=1) <= np.linalg.norm(P[b] - P[d], axis=1)
    T = np.where(court[:, None, None], np.stack([np.stack([a, b, c], 1), np.stack([a, c, d], 1)], 1), np.stack([np.stack([a, b, d], 1), np.stack([b, c, d], 1)], 1)).reshape(-1, 3)
    c0, c1 = capuchon; M = np.vstack([T, c0[:, ::-1], c1 + (n - 1) * m]); v = P[M]
    return P, M[np.linalg.norm(np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]), axis=1) > 1e-7]
def fendu(M):                                                                      # sens des bouchons accordé à celui des parois
    return oriente(M)
def tour(Q, a0, a1, pas=2.8):
    Q = np.asarray(Q, float); Q = Q[np.r_[True, np.abs(np.diff(Q, axis=0)).sum(1) > 1e-6]]
    if np.abs(Q[0] - Q[-1]).sum() < 1e-6: Q = Q[:-1]
    if aire(Q) < 0: Q = Q[::-1]
    A = np.linspace(a0, a1, max(2, int(np.ceil((a1 - a0) / pas)) + 1)); c = oreilles(Q)
    return oriente(anneaux(np.stack([pol(Q[:, 0], Q[:, 1], np.full(len(Q), a)) for a in A]), (c, c)))
def miroir(M): return M[0] * [1, -1, 1], M[1][:, ::-1]
def deux(f, *a): M = f(*a); return M, miroir(M)

# ================================================================ sculpture : cinq nervures, quatre rainures longitudinales, lamelles
rng = np.random.default_rng(16); NP = 54
_pas = np.array([[.90, 1., 1.12][i] for i in rng.choice(3, NP)]); PAS = np.r_[0, np.cumsum(_pas)] / _pas.sum() * 360                    # pas variables (bruit)
G1, G2 = (14.6, 23.4), (50.4, 59.6)                                                # rainures longitudinales (|y| des bords)
def rainure(c, l, p, ch=.5, inc=.45): return [(c - l / 2 - ch, 0), (c - l / 2, ch), (c - l / 2 + inc, p), (c + l / 2 - inc, p), (c + l / 2, ch), (c + l / 2 + ch, 0)]
def lamelle(c, p, l=.8): return [(c - l / 2, 0), (c, p), (c + l / 2, 0)]
def nervure(s0, s1, traits, biais, a0, a1, cote=1, epaule=False, extra=()):
    """traits : (position dans le pas, 'r' ou 'l', largeur, profondeur, début, fin en |s|) ; biais(s) en mm le long de la circonférence"""
    p0 = 8.
    bords = [(s0 - 1.5, 7.9), (s0 - .55, .6), (s0, .0)] if s0 > 0 or not epaule else []
    S = [x for x, _ in bords]; D = [d for _, d in bords]
    fin = [(s1, 0.)] if epaule else [(s1, 0.), (s1 + .55, .6), (s1 + 1.5, 7.9)]
    inter = set(np.linspace(s0, s1, 3 if not epaule else 7)[1:-1]) | set(extra)
    for t in traits:
        for x, sg in ((t[4], 1), (t[5], -1)):
            if s0 + .3 < x < s1 - .3: inter |= {x, x + .25 * sg}
    inter = sorted(inter); inter = [x for i, x in enumerate(inter) if i == 0 or x - inter[i - 1] > .2]
    S = np.array(S + inter + [x for x, _ in fin]); D = np.array(D + [0.] * len(inter) + [d for _, d in fin])
    # colonnes
    U, C = [], []
    for k in range(len(PAS) - 1):
        for q in (k - NP, k, k + NP):
            pa = PAS[k] + 360 * ((q - k) // NP); L = PAS[k + 1] - PAS[k]
            if pa + L < a0 - 12 or pa > a1 + 12: continue
            for t in traits:
                for off, d in (rainure(0, t[2], t[3]) if t[1] == "r" else lamelle(0, t[3], t[2])): U.append(pa + t[0] * L + np.rad2deg(off / RE)); C.append((d, t[4], t[5]))
    o = np.argsort(U); U = np.array(U)[o]; C = np.array(C)[o]
    A = U[:, None] + np.rad2deg(np.array([biais(x) for x in S]) / RE)[None]
    g = (A.max(1) > a0) & (A.min(1) < a1); i0, i1 = np.nonzero(g)[0][[0, -1]]; i0 = max(i0 - 1, 0); i1 = min(i1 + 1, len(U) - 1)
    A = np.clip(A[i0:i1 + 1], a0, a1); C = C[i0:i1 + 1]
    m = (S[None] > C[:, 1:2] + .12) & (S[None] < C[:, 2:3] - .12)
    att = np.interp(S, [0, S_EP, S_FIN - 2, S_FIN], [1, 1, .06, 0]) if epaule else np.ones(len(S))
    dep = np.maximum(D[None], C[:, 0:1] * m * att[None]); dep = np.minimum(dep, np.maximum(fond(np.abs(S)) + .02, 0) if not epaule else 9)
    sg = np.sign(S) + (S == 0); base, nor = PEAU.p(np.abs(S)), PEAU.n(np.abs(S)); base, nor = base * np.stack([np.ones(len(S)), sg], 1), nor * np.stack([np.ones(len(S)), sg], 1)
    top = base[None] - nor[None] * dep[..., None]
    sb = np.linspace(S[-1], S[0], 5 if epaule else 2); ba = PEAU.dec(np.abs(sb), -fond(np.abs(sb)) - .7) * np.stack([np.ones(len(sb)), np.sign(sb) + (sb == 0)], 1)
    n = len(A); ring = np.concatenate([top, np.repeat(ba[None], n, 0)], 1); Ab = np.concatenate([A, np.stack([np.interp(sb, S, A[i]) for i in range(n)])], 1)
    if cote < 0: ring = ring * [1, -1]
    c = [oreilles(ring[i]) for i in (0, -1)]; G = np.stack([ring[..., 0] * np.cos(rad(Ab)), ring[..., 1], ring[..., 0] * np.sin(rad(Ab))], -1)
    a = [aire(ring[i]) for i in (0, -1)]
    return oriente(anneaux(G, (c[0] if a[0] > 0 else c[0][:, ::-1], c[1] if a[1] > 0 else c[1][:, ::-1])))
B_I = lambda x: (x - 37) * .62
B_E = lambda x: 10 + (min(x, 84) - 60) * .30 - 9 * max(0, (78 - x) / 18) ** 2
def sculpture(a0, a1):
    M = [nervure(-G1[0], G1[0], [(.12, "l", .8, 5.5, -30, -4.5), (.62, "l", .8, 5.5, 4.5, 30)], lambda x: abs(x) * .55, a0, a1)]
    for c in (1, -1):
        M.append(nervure(G1[1], G2[0], [(.0, "r", 2.8, 6.5, 0, 90), (.34, "l", .8, 5.5, 0, 41), (.67, "l", .8, 5.5, 31, 90)], B_I, a0, a1, c))
        M.append(nervure(G2[1], S_FIN, [(.0, "r", 4.2, 7., 0, 999), (.34, "l", .8, 5.5, 63, 82), (.67, "l", .8, 5.5, 63, 82)], B_E, a0, a1, c, True))
    return reunir(*M)

# ================================================================ câblés
def fil(P, r, n=5): return tube(P, r, n)
def cables_carcasse(a0, a1, pas=.42):
    L = sym(lig(K, 0, K.L, 0., .15)); return reunir(*[fil(pol(L[:, 0], L[:, 1], np.full(len(L), a)), .42, 4) for a in np.arange(a0 + .1, a1, pas)])
def cables_ceinture(k, a_nu, a_drap):
    """câblés d'acier à 24° de la circonférence, croisés d'une ceinture à l'autre ; bouts nus entre a_nu et le bord du drap"""
    w, d, sg = (W_C1, 1.25, 1) if k == 1 else (W_C2, 2.55, -1); t = np.tan(rad(24)); q = np.random.default_rng(k); M = []
    ks = np.linspace(0, s_y(w), 60); ky = K.p(ks)[:, 1]
    def pt(y, a): p = K.dec(np.interp(np.abs(y), ky, ks), np.full(len(y), d)); return pol(p[:, 0], np.sign(y) * p[:, 1], a)
    def seg(y0, a_, b_):
        A = np.linspace(a_, b_, 5); y = y0 + sg * (A - a_nu) * rad(1) * 302 * t; g = np.abs(y) <= w - .3
        if g.all(): return fil(pt(y, A), .5)
        f = np.linspace(a_, b_, 60); yy = y0 + sg * (f - a_nu) * rad(1) * 302 * t; f = f[np.abs(yy) <= w - .3]
        if len(f) < 6: return None
        A = np.linspace(f[0], f[-1], 4); return fil(pt(y0 + sg * (A - a_nu) * rad(1) * 302 * t, A), .5)
    for y0 in np.arange(-w - 25, w + 25, 2.7):
        m = seg(y0, a_nu + q.uniform(0, .5), a_drap + .6)
        if m: M.append(m)
    # bouts coupés, affleurant les bords latéraux du drap
    for c in (1, -1):
        for a in np.arange(a_drap + .8, A1 - .8, np.rad2deg(2.7 / t / 302)):
            y = c * np.array([w - 2.5, w + .35]); M.append(fil(pt(np.array([y[0], c * (w - .02)]), np.array([a, a + c * sg * np.rad2deg(2.5 / t / 302)])), .5))
    return reunir(*M)
def cables_nappe(a_nu, a_drap, pas=1.9):
    ks = np.linspace(0, s_y(W_N), 60); ky = K.p(ks)[:, 1]; A = np.linspace(a_nu, a_drap + .5, 5); q = np.random.default_rng(5); M = []
    for y in np.arange(-W_N + 1, W_N - .9, pas):
        p = K.dec(np.interp(abs(y), ky, ks), 3.8); B = A.copy(); B[0] += q.uniform(0, .5); M.append(fil(pol(np.full(5, p[0]), np.sign(y) * p[1], B), .43))
    return reunir(*M)
def grille_tringle(): return [(TRI[0] + i * PAS_T, TRI[1] + j * PAS_T) for i in range(-2, 3) for j in range(-2, 3)]
def tringle():
    """25 spires d'un fil d'acier : les fils du pourtour sont complets, ceux du coeur ne se voient qu'aux bouts ; ligatures textiles à part"""
    M = []
    for n, (r, y) in enumerate(grille_tringle()):
        i, j = n // 5, n % 5; bout = 6 + 1.1 * i + (.35 if j % 2 else 0)
        for a, b in ([(bout, A1 - .1)] if i in (0, 4) or j in (0, 4) else [(bout, 16.), (A1 - 4, A1 - .1)]):
            A = np.linspace(a, b, max(2, int((b - a) / 3) + 1)); M.append(fil(pol(np.full(len(A), r), y, A), R_T, 6))
    return reunir(*M)

# ================================================================ dessins à plat (lettres, pictogrammes) posés sur une surface
from fontTools.ttLib import TTFont
from fontTools.pens.recordingPen import DecomposingRecordingPen
_pol = {}
def police(nom):
    if nom not in _pol:
        f = TTFont(f"/usr/share/fonts/truetype/{nom}.ttf"); _pol[nom] = (f, f.getGlyphSet(), f.getBestCmap(), f["head"].unitsPerEm)
    return _pol[nom]
GRAS, ROMAIN = "dejavu/DejaVuSans-Bold", "dejavu/DejaVuSans"; ETROIT, CAL = "dejavu/DejaVuSansCondensed-Bold", "liberation/LiberationSans-Bold"
def lettre(c, nom, n):
    f, g, cm, u = police(nom); pen = DecomposingRecordingPen(g); g[cm[ord(c)]].draw(pen); K_, cur = [], []
    for op, a in pen.value:
        if op == "moveTo": cur = [a[0]]
        elif op == "lineTo": cur.append(a[0])
        elif op == "qCurveTo":
            pts = [cur[-1], *a]
            for i in range(1, len(pts) - 1):
                c1 = np.array(pts[i], float); p0 = np.array(cur[-1], float); p2 = np.array(pts[i + 1], float) if i == len(pts) - 2 else (c1 + np.array(pts[i + 1])) / 2
                for t in np.linspace(0, 1, n + 1)[1:]: cur.append(tuple((1 - t) ** 2 * p0 + 2 * t * (1 - t) * c1 + t * t * p2))
        elif op in ("closePath", "endPath"):
            q = [p for i, p in enumerate(cur) if np.abs(np.subtract(p, cur[i - 1])).sum() > 1e-6]
            if len(q) > 2: K_.append(np.array(q, float) / u)
    return K_, g[cm[ord(c)]].width / u
def texte(t, h, nom=GRAS, x=0., y=0., al="c", n=3, esp=0.):
    """h : hauteur du corps (capitales = 0,73 h) ; renvoie une liste (contour, trous)"""
    L, X = [], 0.
    for c in t:
        ks, l = lettre(c, nom, n); ks = [k * h + [X, 0] for k in ks]
        if ks:
            s = np.sign(aire(max(ks, key=lambda k: abs(aire(k))))); ext = [k for k in ks if aire(k) * s > 0]; tr = [k for k in ks if aire(k) * s < 0]
            for e in ext:
                lo, hi = e.min(0), e.max(0); L.append((e, [k for k in tr if (k[0] >= lo).all() and (k[0] <= hi).all()]))
        X += l * h + esp
    X -= esp; d = np.array([x - {"g": 0, "c": X / 2, "d": X}[al], y]); return [(e + d, [k + d for k in tr]) for e, tr in L]
def rect(x0, y0, x1, y1): return [(np.array([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], float), [])]
def poly(*P): return [(np.array(P, float), [])]
def cote_de(P, d, ferme):
    P = np.asarray(P, float); t = (np.roll(P, -1, 0) - P); t = t if ferme else np.vstack([t[:-1], t[-2]]); t /= np.linalg.norm(t, axis=1, keepdims=True); u = np.roll(t, 1, 0)
    if not ferme: u[0] = t[0]
    n0, n1 = np.stack([-u[:, 1], u[:, 0]], 1), np.stack([-t[:, 1], t[:, 0]], 1); m = n0 + n1; m /= np.linalg.norm(m, axis=1, keepdims=True); return P + m * (d / np.maximum((m * n1).sum(1), .35))[:, None]
def trait(P, e, ferme=False):
    a, b = cote_de(P, e / 2, ferme), cote_de(P, -e / 2, ferme)
    if not ferme: return [(np.vstack([a, b[::-1]]), [])]
    return [(a, [b])] if abs(aire(a)) > abs(aire(b)) else [(b, [a])]
def ell(x, y, a, b, n=28, t0=0, t1=360):
    t = rad(np.linspace(t0, t1, n + 1)); t = t[:-1] if t1 - t0 >= 360 else t; return np.stack([x + a * np.cos(t), y + b * np.sin(t)], 1)
def place(L, dx=0., dy=0., k=1., rot=0.):
    c, s = np.cos(rad(rot)) * k, np.sin(rad(rot)) * k; R = np.array([[c, s], [-s, c]]); return [(e @ R + [dx, dy], [h @ R + [dx, dy] for h in tr]) for e, tr in L]
def relief(L, pose, h0, h1, lmax=4.):
    """extrude les dessins entre les hauteurs h0 et h1 d'une surface ; pose(x, y, h) -> point"""
    M = []
    for e, tr in L:
        P = percer(e, tr); T = oreilles(P); P, inv = np.unique(np.round(P, 6), axis=0, return_inverse=True); T = inv.reshape(-1)[T]
        T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]
        while True:                                                                # coupe les arêtes trop longues : le dessin suit la courbure
            E = np.sort(np.stack([T, np.roll(T, -1, 1)], 2).reshape(-1, 2), 1); U, inv = np.unique(E, axis=0, return_inverse=True); lo = np.linalg.norm(P[U[:, 0]] - P[U[:, 1]], axis=1)
            if lo.max() <= lmax: break
            seuil = max(lmax, lo.max() * .7); mi = np.full(len(U), -1); g = lo > seuil; mi[g] = len(P) + np.arange(g.sum()); P = np.vstack([P, P[U[g]].mean(1)]); inv = inv.reshape(-1, 3); N = []
            for t, ed in zip(T, inv):
                m = mi[ed]; k = (m >= 0).sum()
                if k == 0: N.append(t); continue
                if k == 3: N += [[t[0], m[0], m[2]], [m[0], t[1], m[1]], [m[2], m[1], t[2]], [m[0], m[1], m[2]]]; continue
                i = int(np.argmax(np.where(m >= 0, lo[ed], 0))); a, b, c = t[i], t[(i + 1) % 3], t[(i + 2) % 3]; o, p_, q_ = m[i], m[(i + 1) % 3], m[(i + 2) % 3]
                N += ([[o, b, p_], [o, p_, c]] if p_ >= 0 else [[o, b, c]]) + ([[a, o, q_], [o, c, q_]] if q_ >= 0 else [[a, o, c]])
            T = np.array(N)
        n = len(P); w = [q for a, b in bord(T) for q in ((a, n + b, b), (a, n + a, n + b))]
        Q = np.vstack([pose(P[:, 0], P[:, 1], np.full(n, h1)), pose(P[:, 0], P[:, 1], np.full(n, h0))]); M.append(oriente((Q, np.vstack([T, T[:, ::-1] + n, np.array(w)]))))
    return reunir(*M)

# ---------------------------------------------------------------- marquage du flanc extérieur
_fl = np.linspace(S_FIN, S_FB, 300); _fr = PEAU.p(_fl)[:, 0]
def sur_flanc(ac, rb, haut=True):
    """texte en arc ; haut : lettres dressées vers la bande de roulement ; sinon vers le centre"""
    def f(x, y, h):
        r = rb + y if haut else rb - y; a = ac + (1 if haut else -1) * np.rad2deg(x / rb); s = np.interp(-r, -_fr, _fl); p = PEAU.dec(s, h)
        return pol(p[:, 0], p[:, 1], a)
    return f
def flocon(R, e, n=6):
    L = []
    for k in range(3): L += place(rect(-R, -e / 2, R, e / 2), rot=30 + 60 * k)
    for k in range(n):
        for s in (1, -1): L += place(place(rect(0, -e / 2, R * .36, e / 2), rot=52 * s, dx=R * .52), rot=30 + 60 * k)
    return L
MONT = [(-7.5, 0), (-4.5, 5.6), (-3.4, 4.5), (0, 13), (2.0, 8.6), (2.8, 9.8), (7.5, 0)]
def cime(e, trois=False):
    P = [(-10.5, 0), (-6.4, 9.2), (-4.9, 7.2), (0, 15.5), (4.9, 7.2), (6.4, 9.2), (10.5, 0)] if trois else MONT
    return trait(P, e, True)
def marquage():
    h, b = .55, -.12; M = []
    def ecr(t, a, r, t_, haut=True, nom=GRAS, n=3, esp=.6): M.append(relief(texte(t, t_, nom, n=n, esp=esp), sur_flanc(a, r, haut), b, h, 5.))
    ecr("205/55 R16", 131, 246, 23); ecr("91H", 164.5, 246, 23)
    M.append(relief(place(cime(1.1, True), k=1.2) + place(flocon(4.4, .9), dy=6.4), sur_flanc(181, 245), b, h, 5.)); ecr("M+S", 193.5, 247, 15)
    ecr("RADIAL", 223, 262, 13, False); ecr("TUBELESS", 239.5, 262, 13, False)
    ecr("DOT XXXX XXXX", 286, 260, 11, False); ecr("2526", 306, 260, 11, False); M.append(relief(trait(ell(0, 4, 19, 7.6, 40), .8, True), sur_flanc(306, 260, False), b, h, 5.))
    for i, t in enumerate(["MAX LOAD 615 kg (1356 LBS)", "MAX PRESS 350 kPa (51 PSI)"]): ecr(t, 261, 257.5 + 7.5 * i, 6, False, ETROIT, 2, .3)
    for i, t in enumerate(["TREAD : 1 POLYESTER + 2 STEEL + 1 POLYAMIDE", "SIDEWALL : 1 POLYESTER"]): ecr(t, 333, 257.5 + 7.5 * i, 6, False, ETROIT, 2, .3)
    M.append(relief(trait(ell(0, 4, 8, 8, 32), .9, True) + texte("E", 12, GRAS, 0, -.4), sur_flanc(209, 258, False), b, h, 5.))
    for a in TEM: M.append(relief(poly((-2.6, 0), (2.6, 0), (0, 5)), sur_flanc(a, 283), b, h)); ecr("TWI", a + 2.1, 283.4, 5.5, True, GRAS, 2, .3)
    return reunir(*M)
def stries():
    """fines stries de moulage du flanc, entre l'épaule et la zone marquée, et filet de centrage au-dessus de la jante"""
    M = []
    for a in np.arange(A1 + 1.2, 358.6, 2.):
        if any(-2 < (a - t) < 5.2 for t in TEM): continue
        s = np.interp([-289, -283, -277.5], -_fr, _fl); p, q = PEAU.dec(s, np.array([.02, .5, .02])), PEAU.dec(s, np.full(3, -.4)); G = []
        for da in (-.22, 0, .22):
            t = p if da == 0 else PEAU.dec(s, np.full(3, -.05)); G.append(np.stack([pol(*x, np.array(a + da)) for x in np.vstack([t, q[::-1]])]))
        c = oreilles(np.vstack([p + [0, 1], q[::-1]])); M.append(oriente(anneaux(np.array(G), (c, c))))
    for r in (274.8, 236.4):
        s = np.interp(-r, -_fr, _fl); c = np.array([s - .7, s, s + .7]); Q = np.vstack([PEAU.dec(c, np.array([-.1, .45, -.1])), PEAU.dec(c[::-1], np.full(3, -.5))]); M.append(tour(Q, A1 + .3, 359.7, 2.5))
    return reunir(*M)
TEM = [152., 212., 272., 332.]                                                      # angles des témoins d'usure
def temoins():
    M = []
    for a in TEM:
        for g in (G1, G2):
            for c in (1, -1):
                x = np.linspace(g[0] + 1.75, g[1] - 1.75, 3); Q = np.vstack([PEAU.dec(x, np.full(3, -8 + 1.6)), PEAU.dec(x[::-1], np.full(3, -8.02))]) * [1, c]; M.append(tour(Q, a - .9, a + .9, .9))
    return reunir(*M)

# ---------------------------------------------------------------- coupes : tranche de chaque couche sur les deux faces du corps
def tranche(P, e=0.): return reunir(tour(P, A1 + .02 + e, A1 + .16, 1), tour(P, 360 - .16, 360 - .02 - e, 1))
def pastilles(C, r, n=7):
    M = []
    for (rr, y) in C:
        c = ell(rr, y, r, r, n); M += [tour(c, A1 + .005, A1 + .1, 1), tour(c, 359.9, 359.995, 1)]
    return reunir(*M)
def le_long(w, d, pas):
    s = np.arange(pas / 2, s_y(w) - .3, pas); p = K.dec(s, np.full(len(s), d)); return [*p, *(p * [1, -1])]

# ================================================================ étiquette (règlement (UE) 2020/740, annexe II) : 75 x 110 mm
AE = -13.                                                                            # angle du centre, sur la bande de roulement
def sur_bande(x, y, h):                                                              # x vers la droite (0-75), y vers le bas (0-110), h au-dessus du sommet
    return pol(RE + .12 + h, x - 37.5, AE + np.rad2deg((55 - y) / RE))
def pose_h(x, y, h): return sur_bande(x, -y, h)                                      # les dessins ont l'axe y vers le haut
def bas(L, x, y, k=1.): return place(L, x, -y, k)
def picto_pneu(x, y0, h):
    """pneu de trois quarts : bande striée et flanc ; coin haut gauche en (x, y0)"""
    b = h / 2; cy = -(y0 + b); L = []; ex = h * .20
    for i, (u0, u1) in enumerate(((0, .10), (.13, .225), (.255, .355))):              # nervures de la bande
        for k in range(9):
            t0, t1 = 90 + k * 20 + 1.6, 90 + (k + 1) * 20 - 1.6
            f = lambda u, t: (x + ex + h * u + ex * np.cos(rad(t)), cy + b * np.sin(rad(t))); L += poly(*[f(u0, t) for t in np.linspace(t0, t1, 3)], *[f(u1, t) for t in np.linspace(t1, t0, 3)])
    cx = x + ex + h * .39; o = ell(cx, cy, ex, b, 32); L.append((o, [ell(cx + .1, cy, ex * .62, b * .66, 24)])); L += trait(ell(cx + .1, cy, ex * .5, b * .56, 24), .28, True); return L
def fleche(x, y, l, h=6.5, p=3.): return poly((x, -y), (x + l - p, -y), (x + l, -y - h / 2), (x + l - p, -y - h), (x, -y - h))
Y_CL = [45.4 + 8 * i for i in range(5)]
def etiquette():
    pt = .353; e1 = 1 * pt; D = {}
    D["fond"] = relief(rect(0, -110, 75, 0), pose_h, 0, .25, 6.)
    bleu = rect(3, -14, 19, -3) + [(e * [.80, 1] + [4.2, 0], [h * [.80, 1] + [4.2, 0] for h in tr]) for e, tr in texte("ENERG", 11.2, GRAS, 21, -12.7, "g")] + poly((57.2, -4.8), (55.2, -9.4), (57.0, -9.1), (56.0, -13), (59.0, -8.0), (57.1, -8.3), (58.6, -4.8))
    D["bleu"] = relief(bleu, pose_h, .2, .37, 6.)
    et = []
    for k in range(12):
        t = rad(90 - 30 * k); c = (11 + 3.7 * np.cos(t), -8.5 + 3.7 * np.sin(t)); et += poly(*[(c[0] + (.62 if i % 2 == 0 else .24) * np.cos(rad(90 + 36 * i)), c[1] + (.62 if i % 2 == 0 else .24) * np.sin(rad(90 + 36 * i))) for i in range(10)])
    D["jaune"] = relief(et, pose_h, .3, .49)
    N = rect(3, -21, 72, -20.65) + rect(3, -28, 72, -27.65) + rect(3, -86.4, 72, -86.05) + rect(37.35, -84.5, 37.65, -29.8)
    N += texte("FOURNISSEUR", 7 * pt, GRAS, 3, -19.4, "g") + texte("Type de pneu", 7 * pt, ROMAIN, 72, -19.4, "d") + texte("205/55 R16 91H", 10 * pt, ROMAIN, 3, -26.3, "g") + texte("C1", 7 * pt, ROMAIN, 72, -26.3, "d")
    N += trait([(61.6, -3.6), (71.4, -3.6), (71.4, -13.4), (61.6, -13.4)], .8, True)                       # carré neutre à la place du code QR
    N += picto_pneu(11, 32, 11.4) + picto_pneu(48.7, 32, 11.4)
    # pompe : corps, écran, goutte et éclair, flexible
    N += trait([(21.8, -37.6), (21.8, -30.6), (22.3, -30.1), (25.9, -30.1), (26.4, -30.6), (26.4, -37.6)], e1) + rect(21.1, -38, 27.1, -37.6) + trait([(22.6, -30.9), (25.6, -30.9), (25.6, -32.6), (22.6, -32.6)], .25, True)
    N += [(ell(23.1, -35.6, .42, .45, 12), [])] + poly((22.72, -35.45), (23.48, -35.45), (23.1, -34.4)) + rect(24.0, -36.2, 24.15, -34.2) + poly((25.3, -34.2), (24.6, -35.4), (25.05, -35.3), (24.8, -36.2), (25.55, -35.0), (25.1, -35.1))
    N += trait([(26.4, -31.2), (27.0, -31.2), (27.4, -31.8), (27.4, -36.2), (27.0, -36.6), (26.8, -36.2), (26.8, -34.4)], e1)
    # nuage, pluie et projections
    nu = np.vstack([ell(59.6, -33.1, 1.2, 1.2, 8, 270, 90)[::-1] if False else ell(59.6, -33.1, 1.25, 1.25, 8, 90, 270), ell(65.0, -32.9, 1.35, 1.35, 8, -90, 75), ell(62.7, -31.6, 1.75, 1.6, 8, 15, 150)]); N += trait(nu, e1, True)
    for i in range(4): N += trait([(60.6 + 1.2 * i, -35.0), (59.7 + 1.2 * i, -37.2 + .5 * (i % 2))], .3)
    for s, x in ((1, 47.7), (-1, 59.2)):
        for dx, dy, k in ((0, 0, 1.), (-.9, 2.4, .75)): g = np.array([(-1.5, 1.1), (-.2, 1.0), (.9, .3), (1.3, -.5), (.2, -.7), (-.9, -.2)]) * k * [s, 1] + [x + dx * s, -42.6 + dy]; N += trait(g, .3, True)
    for x, i in ((34.6, 2), (72., 1)): y = Y_CL[i] + 3.25; N += poly((x, -y + 4.75), (x - 6.3, -y + 4.75), (x - 9.3, -y), (x - 6.3, -y - 4.75), (x, -y - 4.75))        # classes : carburant C, sol mouillé B
    # bruit, neige, verglas : partie basse du 2.1.4
    y0 = 86.2; HP = [(9.3, -y0 - 6.4), (15.2, -y0 - 6.4), (20.3, -y0 - 3.2), (20.3, -y0 - 16.4), (15.2, -y0 - 13.2), (9.3, -y0 - 13.2)]; N2 = picto_pneu(4, y0 + 9, 12)      # le haut-parleur masque en partie le pneu
    N += trait(HP, e1, True)
    for k, R in enumerate((4.6, 6.6, 8.6)): N += trait(ell(18.0, -y0 - 9.8, R, R, 8, -29, 29), e1)
    N += texte("71", 12 * pt, GRAS, 9.9, -y0 - 11.2, "g", esp=-.25) + texte("dB", 8.2 * pt, ROMAIN, 15.6, -y0 - 11.2, "g", esp=-.1)
    N += texte("A", 10 * pt, ROMAIN, 14.8, -y0 - 20.6) + texte("B", 16 * pt, GRAS, 18.1, -y0 - 20.6) + texte("C", 10 * pt, ROMAIN, 21.5, -y0 - 20.6)                 # classe de bruit B
    N += bas(cime(e1), 38.5, y0 + 20.6) + bas(flocon(3.1, .55), 38.8, y0 + 16)
    T = [(-7.5, 0), (0, 12.6), (7.5, 0)]; N += bas(trait(T, e1, True), 58.5, y0 + 20.6)
    G = np.array([(-5.9, .9), (-2.6, 6.4), (-1.5, 5.2), (-.9, 6.6), (-.1, 3.6), (.9, 5.9), (1.9, 7.6), (5.9, .9)]); N += bas(trait(G, e1, True), 58.5, y0 + 20.6)
    for c in np.arange(-4.8, 5.6, .85):                                             # hachures inclinées, limitées au profil de glace
        q = [(c + t * .55, .95 + t) for t in np.linspace(0, 8, 60)]; q = [p for p in q if p[1] < np.interp(p[0], G[:, 0], G[:, 1]) - .25 and abs(p[0]) < 5.6]
        if len(q) > 4: N += bas(trait([q[0], q[-1]], .5 * pt), 58.5, y0 + 20.6)
    N += place(texte("2020/740", 6 * pt, ROMAIN), 71.6, -y0 - 15.5, rot=90)
    D["noir"] = reunir(relief(N, pose_h, .2, .44, 6.), relief(N2, pose_h, .2, .32, 6.))
    B = []
    for i, c in enumerate("ABCDE"):
        for x, nom in ((3, "c"), (39.5, "m")): D[f"{nom}{c}"] = relief(fleche(x, Y_CL[i], 11 + 2 * i), pose_h, .2, .37, 6.); B += texte(c, 19 * pt * .95, CAL, x + 4.5, -Y_CL[i] - 5.4)
    B += texte("C", 33 * pt * .8, CAL, 30.8, -Y_CL[2] - 6.6) + texte("B", 33 * pt * .8, CAL, 68.2, -Y_CL[1] - 6.6); D["blanc"] = reunir(relief(B, pose_h, .3, .53, 6.), relief(poly(*HP), pose_h, .3, .38, 6.))
    return D

# ================================================================ assemblage
# bords des couches dans le secteur ouvert (degrés) : (bouts de câbles nus, bord du drap)
AN = dict(roul=80., sous=71., nappe=(58., 64.), c2=(45., 51.5), c1=(32., 38.5), carc=(17., 24.), liner=0., flanc=66., talon=33., bourrage=12.)
def pieces():
    F = A1 - .02; M = {}
    M["pn_corps"] = tour(P_CORPS, A1 + .12, 359.88, 3.25); M["pn_corps_sculpture"] = sculpture(A1 + .12, 359.88); M["pn_stries"] = stries()
    M["pn_temoins"] = temoins(); M["pn_marquage"] = marquage()
    M["pn_coupe_gomme"] = tranche(P_SC, .06); M["pn_coupe_liner"] = tranche(P_LINER, .03); M["pn_coupe_carcasse"] = tranche(P_CARC, .03)
    M["pn_coupe_bourrage"] = reunir(tranche(H_BOUR, .03), tranche(H_BOUR * [1, -1], .03))
    M["pn_coupe_ceintures"] = reunir(tranche(P_C1, .06), tranche(P_C2, .06)); M["pn_coupe_nappe"] = tranche(P_NAP, .06)
    M["pn_coupe_acier"] = pastilles(le_long(W_C1, 1.25, 2.9) + le_long(W_C2, 2.55, 2.9), .52, 5)
    M["pn_coupe_nylon"] = pastilles(le_long(W_N, 3.8, 1.9), .43, 5)
    M["pn_coupe_tringle"] = pastilles([(r, y * c) for r, y in grille_tringle() for c in (1, -1)], R_T, 8)
    M["pn_bande_base"] = tour(P_ROUL, AN["roul"], F); M["pn_bande_sculpture"] = sculpture(AN["roul"], F); M["pn_sous_couche"] = tour(P_SC, AN["sous"], F)
    M["pn_nappe"] = tour(P_NAP, AN["nappe"][1], F); M["pn_nappe_cables"] = cables_nappe(*AN["nappe"])
    M["pn_ceinture_1"] = tour(P_C1, AN["c1"][1], F); M["pn_ceinture_cables_1"] = cables_ceinture(1, *AN["c1"])
    M["pn_ceinture_2"] = tour(P_C2, AN["c2"][1], F); M["pn_ceinture_cables_2"] = cables_ceinture(2, *AN["c2"])
    M["pn_carcasse"] = tour(P_CARC, AN["carc"][1], F); M["pn_carcasse_cables"] = cables_carcasse(*AN["carc"]); M["pn_gomme_interieure"] = tour(P_LINER, .02, F)
    for n, f in (("flanc", tour(H_FLANC, AN["flanc"], F)), ("talon", tour(H_TALON, AN["talon"], F)), ("bourrage", tour(H_BOUR, AN["bourrage"], F)), ("tringle", tringle())):
        M[f"pn_{n}_ext"] = f; M[f"pn_{n}_int"] = miroir(f)
    for k, v in etiquette().items(): M["pn_etiq_" + k] = v
    return M
def dessiner(f):
    from PIL import Image, ImageDraw
    k = 14; im = Image.new("RGB", (int(110 * k), int(120 * k)), "white"); d = ImageDraw.Draw(im); q = lambda P: [(float(y) * k, (318 - float(r)) * k) for r, y in P]
    d.polygon(q(P_CORPS), fill="#bbb")
    for P, c in ((P_ROUL, "#667"), (H_FLANC, "#a86"), (H_TALON, "#6a8"), (P_LINER, "#36c"), (P_CARC, "#d22"), (P_C1, "#c90"), (P_C2, "#960"), (P_NAP, "#2a2"), (P_SC, "#808"), (H_BOUR, "#f8a")): d.polygon(q(P), fill=c)
    for r, y in grille_tringle(): d.ellipse([(y - R_T) * k, (318 - r - R_T) * k, (y + R_T) * k, (318 - r + R_T) * k], fill="black")
    d.line(q(lig(PEAU, 0, PEAU.L, 0.)), fill="black", width=2); im.save(f)
if __name__ == "__main__":
    if "--section" in sys.argv: dessiner(sys.argv[sys.argv.index("--section") + 1])
    if "--sec" in sys.argv: sys.exit()
    M = pieces(); tot = 0
    for k, v in M.items(): print(f"  {k:24} {len(v[1]):7}"); tot += len(v[1])
    print("total", tot)
    with open(os.path.join(SCAD, "pneus_formes.scad"), "w") as f:
        f.write("// Fichier produit par outils/pneus_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, v, f"{len(v[1])} triangles") for k, v in M.items()))
