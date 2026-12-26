#!/usr/bin/env python3
"""Pièces de la vue « equipement_hiver » : roue chaînée, chaussette textile, chaîne frontale, tranches de pneus, accessoires, panneaux.

    python3 outils/equipement_hiver_formes.py        # écrit scad/equipement_hiver_formes.scad

Repère des vues « pneus » et « roues » : centre de la roue, Y = axe (+Y vers l'extérieur), X vers l'avant, Z vers le haut (mm).
La vue se regarde depuis +Y : la droite de l'écran est du côté -X. La section du pneu, sa sculpture et les lettres viennent de pneus_formes ;
la jante, le bidon, l'aérosol et les gants sont repris des vues où ils existent déjà.
"""
import os, re, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pneus_formes as pn
from maillage import scad_module, reunir, tube, boite
from suspension_ar_formes import alleger as _all
from pneus_formes import PEAU, pol, texte, relief, trait, ell, poly, rect, place, flocon, cime, oriente
SCAD = pn.SCAD; rad = np.deg2rad
S_FLANC = lambda r: float(PEAU.en(lambda P: P[:, 0] <= r)); S_Y = lambda y: float(np.interp(y, PEAU.P[:60, 1], PEAU.s[:60])) if y < 60 else float(PEAU.en(lambda P: P[:, 1] >= y))

# ================================================================ pièces reprises d'autres vues
_src = {}
def emprunter(vue, *noms):
    s = _src.setdefault(vue, open(os.path.join(SCAD, vue + "_formes.scad")).read()); M = []
    for n in noms:
        i = s.index(f"module {n}() polyhedron("); j = s.index("convexity", i); b = s[i:j]; a, f = b.split("faces=")
        P = np.array(re.findall(r"\[(-?[\d.e+-]+),(-?[\d.e+-]+),(-?[\d.e+-]+)\]", a), float); T = np.array(re.findall(r"\[(\d+),(\d+),(\d+)\]", f), int); M.append((P, T[:, [0, 2, 1]]))
    return reunir(*M)
def leger(M, err=.12, lmax=70): P, T = _all(np.asarray(M[0], float), np.asarray(M[1], int), err, lmax); return P, T
def poser(M, R=None, d=(0, 0, 0), k=1.): P = M[0] * k; return (P if R is None else P @ np.array(R, float).T) + np.array(d, float), M[1]
def rx(a): c, s = np.cos(rad(a)), np.sin(rad(a)); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a): c, s = np.cos(rad(a)), np.sin(rad(a)); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(a): c, s = np.cos(rad(a)), np.sin(rad(a)); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])

# ================================================================ maillons
FIL, PAS = 3.4, 17.
def norme(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
def maillon(c, t, u, w, d=FIL, pas=PAS, n=5, m=2):
    """maillon soudé allongé : axe t, largeur portée par u, épaisseur par w ; intérieur = pas"""
    R = .5 * (1.35 * d + d); L = (pas + d) / 2 - R; A = np.r_[np.linspace(-90, 90, m + 1), np.linspace(90, 270, m + 1)]
    x = np.where(np.arange(len(A)) <= m, L, -L) + R * np.cos(rad(A)); y = R * np.sin(rad(A)); C = c + x[:, None] * t + y[:, None] * u
    nr = np.cos(rad(A))[:, None] * t + np.sin(rad(A))[:, None] * u; b = 2 * np.pi * np.arange(n) / n; k = len(A)
    P = (C[:, None] + d / 2 * (np.cos(b)[None, :, None] * nr[:, None] + np.sin(b)[None, :, None] * w)).reshape(-1, 3)
    i, j = [q.ravel() for q in np.meshgrid(np.arange(k), np.arange(n), indexing="ij")]; i2, j2 = (i + 1) % k, (j + 1) % n
    T = np.vstack([np.stack([i * n + j, i2 * n + j, i2 * n + j2], 1), np.stack([i * n + j, i2 * n + j2, i * n + j2], 1)]); return oriente_local(P, T, c)
def oriente_local(P, T, c):
    v = P[T] - c; return (P, T) if np.einsum("ij,ij->", v[:, 0], np.cross(v[:, 1], v[:, 2])) > 0 else (P, T[:, ::-1])
def chaine(P, N, d=FIL, pas=PAS, **k):
    """maillons le long d'une ligne de points P, de normales N ; un maillon sur deux est tourné d'un quart de tour"""
    P = np.asarray(P, float); N = np.asarray(N, float); N = np.broadcast_to(N, P.shape); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; n = max(1, round(s[-1] / pas)); q = s[-1] / n; M = []
    f = lambda x, A: np.stack([np.interp(x, s, A[:, i]) for i in range(3)], -1)
    for i in range(n):
        x = (i + .5) * q; c = f(x, P); t = norme(f(min(x + 3, s[-1]), P) - f(max(x - 3, 0), P)); m = f(x, N); m = norme(m - t * (m @ t)); b = np.cross(t, m); e = 1 if i % 2 else -1
        u = norme(m * .7071 * e + b * .7071); M.append(maillon(c, t, u, np.cross(t, u), d, q, **k))
    return reunir(*M)
def anneau(c, axe, R, r, n=16, m=6):
    a = np.array(axe, float); a /= np.linalg.norm(a); u = np.cross(a, [0, 0, 1.] if abs(a[2]) < .9 else [1., 0, 0]); u /= np.linalg.norm(u); v = np.cross(a, u); t = 2 * np.pi * np.arange(n) / n
    M = tube(np.asarray(c) + R * (np.outer(np.cos(t), u) + np.outer(np.sin(t), v)), r, m, True); return oriente_local(M[0], M[1], np.asarray(c, float))
def peau(s, a, h, c=1):
    """point et normale à la hauteur h au-dessus du pneu ; s : abscisse depuis le sommet, a : angle, c : côté (+1 extérieur)"""
    s, a = np.broadcast_arrays(np.asarray(s, float), np.asarray(a, float)); p, n = PEAU.dec(s, h), PEAU.n(s); return pol(p[..., 0], p[..., 1] * c, a), pol(n[..., 0], n[..., 1] * c, a)

# ================================================================ chaîne traditionnelle : 12 losanges sur le tour
H, NU = 4.7, 12; SB = S_Y(62.); R_CAB, H_CAB = 254., 8.2; RO, YO = 245., 110.5
def diagonales(k, c, a_m, y=62., h=H):
    """un brin entre le nœud central (angle a_m) et le nœud d'épaule voisin k"""
    e = np.linspace(.07, .93, 26); return peau(e * S_Y(y), a_m + (k - a_m) * e, h, c)
def filet(front, interieur=True, y=62., n=5, m=2, pas=PAS):
    """moitié du filet : front = +1 côté avant, -1 côté arrière, 0 = tour complet"""
    M = []; garde = lambda a: front == 0 or np.cos(rad(a)) * front > 0
    for q in range(NU):
        am, ab = 30. * q, 30. * q + 15
        if garde(am + (1e-3 if front >= 0 else -1e-3)) if abs(np.cos(rad(am))) > 1e-6 else front >= 0: p, w = peau(0., am, H); M.append(anneau(p, w, 7.6, 1.9))
        for a, dm in ((ab, -15), (ab, 15)):
            for c in (1, -1):
                if garde(a + dm / 2): M.append(chaine(*diagonales(a, c, a + dm, y if c < 0 else 62.), n=n, m=m, pas=pas))
        if not garde(ab): continue
        for c in (1, -1):
            yy = y if c < 0 else 62.; p, w = peau(S_Y(yy), ab, H, c); M.append(anneau(p, w, 7.6, 1.9))
            if c < 0 and not interieur: continue
            s = np.linspace(S_Y(yy) + 8, S_FLANC(R_CAB + (7 if c < 0 else 1.5)), 40); M.append(chaine(*peau(s, np.full(40, ab), H + (np.linspace(0, 1, 40) * (H_CAB - H) if c < 0 else 0), c), n=n, m=m, pas=pas))
            if c < 0: p, _ = peau(S_FLANC(R_CAB), ab, H_CAB, -1); M.append(anneau(p, (-np.sin(rad(ab)), 0, np.cos(rad(ab))), 6.4, 1.6))
            else: M.append(anneau(pol(RO + 3.4, YO - 1.8, ab), pol(.5, .85, ab), 7.4, 1.7))
    return reunir(*M)
def cable(front):
    a = np.linspace(-84.5, 90, 50) if front > 0 else np.linspace(90, 264.5, 50); a = a + (0 if front > 0 else 0); a = np.linspace(-90, 84.5, 50) if front > 0 else np.linspace(95.5, 270, 50)
    p, _ = peau(S_FLANC(R_CAB), a, H_CAB, -1); return oriente(tube(p, 3., 10))
def jonction():
    """fermeture du câble intérieur : boule d'un côté, crochet de l'autre"""
    f = lambda a: peau(S_FLANC(R_CAB), a, H_CAB, -1)[0]; A = np.linspace(84.7, 95.3, 13)
    r = np.array([3.4, 4.9, 5.1, 5.1, 4.6, 3.8, 5.6, 6.3, 6.3, 5.6, 4.8, 4.8, 3.4]); return oriente(tube([f(a) for a in A], r, 14))
def laterale(front):
    M = []
    for q in range(NU):
        a, b = 30. * q + 15, 30. * q + 45; m = (a + b) / 2 % 360
        if abs(m - 90) < 1: continue
        if front > 0 and not (np.cos(rad(m)) > 1e-6 or abs(m - 270) < 1): continue
        if front < 0 and not np.cos(rad(m)) < -1e-6: continue
        p, r = pol(RO, YO, np.array(a)), pol(RO, YO, np.array(b)); t = norme(r - p); M.append(chaine(np.linspace(p + 3 * t, r - 3 * t, 20), [0, 1., 0], n=6, m=2))
    return reunir(*M)
def verrou():
    """crochet de fermeture de la chaîne extérieure, au sommet : plat plié et doigt"""
    p, r = pol(RO, YO, np.array(75.)), pol(RO, YO, np.array(105.)); t = norme(r - p); c = (p + r) / 2; M = [chaine(np.linspace(p + 3 * t, c - 17 * t, 9), [0, 1., 0], n=6, m=2), chaine(np.linspace(c + 17 * t, r - 3 * t, 9), [0, 1., 0], n=6, m=2)]; return reunir(*M)
def verrou_corps():
    c = pol(RO * np.cos(rad(15)), YO, np.array(90.)); q = [(-17, 0), (-10, 4), (0, 5.5), (9, 4), (15, -1), (12, -6), (4, -7.5)]; return reunir(oriente(tube([c + [x, .6, z] for x, z in q], [3.2, 3.6, 3.8, 3.8, 3.6, 3.4, 2.8], 10)), poser(boite((0, 0, 0), (20, 8, 11), 2.), d=c + [-10, 0, 1]))
# chaîne de tension : trois brins en travers de la roue, puis tendeur en caoutchouc
YT = 121.; COINS = [315., 195., 45., 345.]
def pt(a, r=RO): return pol(r, YT, np.array(float(a)))
def brin(a, b, d0=11., d1=11.): t = norme(b - a); return np.linspace(a + d0 * t, b - d1 * t, 30)
FIN = lambda f: pt(45) + (pt(345) - pt(45)) * f
def tension(): return reunir(chaine(brin(pt(315), pt(195)), [0, 1., 0], n=6, m=2), chaine(brin(pt(195), pt(45)), [0, 1., 0], n=6, m=2), chaine(brin(pt(45), FIN(.45), 11, 6), [0, 1., 0], n=6, m=2))
def renvois():
    """crochets de renvoi : plaquette en nylon accrochée à la chaîne extérieure"""
    M = []
    for a in COINS[:3]:
        p = pt(a); e = pol(1., 0., np.array(a)); M += [anneau(p + [0, 0, 0], [0, 1, 0], 9.2, 3.1, 20, 8), poser(boite((0, 0, 0), (17, 5, 13), 1.6), ry(-a), p + e * 15 + [0, 1, 0]), oriente(tube([p + e * 20 + [0, 0, 0], p + e * 23 + [0, -5, 0], p + e * 20 + [0, -11, 0]], [2.6, 2.6, 2.2], 8))]
    return reunir(*M)
def tendeur():
    a, b = FIN(.45), FIN(.93); t = norme(b - a); L = np.linalg.norm(b - a); u = np.cross(t, [0, 1., 0]); G = []; X = np.linspace(0, L, 41); M = []
    for x in X:
        g = 3.2 + .9 * np.cos(x / L * 2 * np.pi * 7); w = 7.5 + 2.6 * np.cos(x / L * 2 * np.pi * 1.) ** 2; an = 2 * np.pi * np.arange(16) / 16; se = lambda v: np.sign(v) * np.abs(v) ** .6
        G.append(a + t * x + np.outer(w * se(np.cos(an)), u) + np.outer(g * se(np.sin(an)), [0, 1., 0]))
    cap = np.array([[0, i, i + 1] for i in range(1, 15)]); return oriente(pn.anneaux(np.array(G), (cap, cap)))
def tendeur_crochets():
    a, b = FIN(.45), FIN(.93); t = norme(b - a); return reunir(anneau(a - t * 1.5, [0, 1, 0], 6., 1.9), oriente(tube([b - t * 2, b + t * 8, b + t * 14 + [0, -3, 0], b + t * 15 + [0, -6, 0]], [2.3, 2.3, 2.2, 1.6], 9)))

# ================================================================ roue représentée sous la chaussette et la chaîne frontale
def silhouette():
    return pn.tour(pn.alleger(pn.P_CORPS, .9), 0, 359.99, 6.)
def disque_jante():
    M = [pn.tour([(204, 60), (221, 82), (221, 88), (214, 90), (200, 70), (186, 62), (180, -70), (184, -70), (190, 55)], 0, 359.99, 5), pn.tour([(12, 40), (12, 58), (30, 60), (70, 56), (74, 44), (40, 40)], 0, 359.99, 8)]
    for k in range(5):
        for d in (-11, 11): a = 90 + 72 * k + d; M.append(oriente(tube([pol(r, y, np.array(90 + 72 * k + d * f)) for r, y, f in ((58, 50, .9), (110, 58, .75), (160, 62, .9), (192, 60, 1.05))], [15, 12, 10.5, 12], 10)))
    return reunir(*M)

# ================================================================ chaussette textile
def tissu(s0, s1, c0, c1, e0, e1, n=180, m=None, onde=1.):
    """manchon plissé entre l'abscisse s0 du côté c0 et s1 du côté c1 (abscisses signées) ; e0, e1 : hauteurs des deux faces"""
    S = np.linspace(c0 * s0, c1 * s1, m or 44); A = np.linspace(0, 360, n, endpoint=False); sa = np.abs(S); W = np.interp(sa, [0, S_Y(70.), S_FLANC(290), S_FLANC(235), 400], [.05, .25, 1., 3.2, 4.2]) * onde; F = []
    for e in (e1, e0):
        h = e + W[None] * (1 + .6 * np.cos(rad(A * 36))[:, None] + .4 * np.cos(rad(A * 21 + 40))[:, None]); p = PEAU.dec(np.broadcast_to(sa, h.shape), h); F.append(pol(p[..., 0], p[..., 1] * np.sign(S + 1e-9), A[:, None]))
    G = np.concatenate([F[0], F[1][:, ::-1]], 1); k, l = G.shape[:2]; i, j = [q.ravel() for q in np.meshgrid(np.arange(k), np.arange(l), indexing="ij")]; i2, j2 = (i + 1) % k, (j + 1) % l
    return oriente((G.reshape(-1, 3), np.vstack([np.stack([i * l + j, i * l + j2, i2 * l + j2], 1), np.stack([i * l + j, i2 * l + j2, i2 * l + j], 1)])))
S_BORD = S_FLANC(232)
def ch_flanc(): return reunir(tissu(S_Y(80.), S_BORD, 1, 1, .7, 2.1, m=13), tissu(S_Y(80.), S_FLANC(245), -1, -1, .7, 2.1, m=8))
def ch_bande(): s = S_Y(80.) + 2; return tissu(s, s, -1, 1, .9, 3.4, n=96, m=16)
def ch_nervures():
    M = []                                                                       # tissage à côtes de la bande de roulement
    for y in np.arange(-72, 73, 12.):
        A = np.linspace(0, 360, 60, endpoint=False); p, _ = peau(np.full(60, S_Y(abs(y)) if y else 0.), A, 3.5, 1 if y >= 0 else -1); M.append(oriente(tube(p, 1.6, 4, True)))
    return reunir(*M)
def ch_elastique():
    A = np.linspace(0, 360, 144, endpoint=False); M = []
    for s, c in ((S_BORD, 1), (S_FLANC(245), -1)): h = 5.2 + 2.2 * np.cos(rad(A * 36)); p = PEAU.dec(np.full(144, s), h); M.append(oriente(tube(pol(p[:, 0], p[:, 1] * c, A), 3.4, 6, True)))
    return reunir(*M)
def ch_sangles():
    """sangles de prise, cousues en croix sur la face extérieure"""
    M = []
    for a in (45, 135):
        u = pol(1., 0., np.array(float(a))); v = np.cross(u, [0, 1., 0]); X = np.linspace(-1, 1, 25); C = [u * 236 * x + np.array([0, 112 + 3 * (1 - x * x) + (3.2 if a == 45 else 0), 0]) for x in X]; G = [[c + v * 13 + [0, .8, 0], c - v * 13 + [0, .8, 0], c - v * 13 - [0, .8, 0], c + v * 13 - [0, .8, 0]] for c in C]; M.append(oriente(pn.anneaux(np.array(G), (np.array([[0, 1, 2], [0, 2, 3]]),) * 2)))
    return reunir(*M)

# ================================================================ chaîne à montage frontal : rien derrière la roue
def fr_filet():
    return filet(0, False, 74., 4, 2, 22.)
def fr_bras():
    M = []
    for q in range(6): a = 60. * q + 15; M.append(oriente(tube([pol(r, y, np.array(a)) for r, y in ((66, 126), (120, 127), (190, 124), (236, 117), (250, 111))], [6.5, 6, 5.5, 5, 4.4], 10)))
    return reunir(*M, *[anneau(pol(251, 110, np.array(60. * q + 15)), pol(.4, .9, np.array(60. * q + 15)), 8., 2.4) for q in range(6)])
def fr_laterale():
    M = []
    for q in range(NU): p, r = pol(RO, YO, np.array(30. * q + 15)), pol(RO, YO, np.array(30. * q + 45)); t = norme(r - p); M.append(chaine(np.linspace(p + 3 * t, r - 3 * t, 20), [0, 1., 0], n=5, m=2))
    return reunir(*M)
def fr_moyeu(): return reunir(pn.tour([(20, 118), (62, 118), (72, 121), (74, 126), (72, 132), (62, 135), (20, 135)], 0, 359.99, 5), pn.tour([(0.01, 60), (13, 60), (13, 118), (.01, 118)], 0, 359.99, 15))
def fr_cliquet():
    M = [pn.tour([(.01, 135), (40, 135), (44, 138), (44, 148), (40, 151), (.01, 151)], 0, 359.99, 6)]
    for k in range(12): M.append(poser(boite((0, 0, 0), (7, 12, 7), 1.5), None, pol(44, 143, np.array(30. * k))))
    return reunir(*M, poser(boite((0, 0, 0), (62, 9, 13), 3), ry(-35), (0, 155, 0)))

# ================================================================ tranches de pneus
A0, A1 = 60., 120.
def tranche_corps(): return pn.tour(pn.alleger(pn.P_CORPS, .15), A0, A1, 4)
def sculpture_roue():
    """même dessin que la tranche hiver, avec moins de lamelles"""
    f, G1, G2 = .01, pn.G1, pn.G2; M = [pn.nervure(-G1[0], G1[0], [(.5, "r", 3., 6.5, 5, 30)], lambda x: abs(x) * 1.1, f, 360 - 2 * f)]
    for c in (1, -1):
        M.append(pn.nervure(G1[1], G2[0], [(.0, "r", 4.6, 7.6, 0, 90), (.5, "l", 1.1, 6.5, 0, 90)], lambda x: 14 + (x - 14) * .95, f, 360 - 2 * f, c)); M.append(pn.nervure(G2[1], pn.S_FIN, [(.0, "r", 6., 7.6, 0, 999), (.5, "l", 1.1, 6.5, 61, 84)], lambda x: 46 + (min(x, 90) - 50) * .5, f, 360 - 2 * f, c, True))
    return reunir(*M)
def sculpture_hiver():
    """sculpture en V à nombreuses lamelles : rainures transversales larges, quatre à cinq lamelles par pavé"""
    f = .30; G1, G2 = pn.G1, pn.G2; lam = lambda a, b, n: [(x, "l", .9, 6.5, a, b) for x in np.linspace(.12, .88, n)]; M = [pn.nervure(-G1[0], G1[0], [(.5, "r", 3., 6.5, 5, 30)] + lam(-30, 30, 4), lambda x: abs(x) * 1.1, A0 + f, A1 - f)]
    for c in (1, -1):
        M.append(pn.nervure(G1[1], G2[0], [(.0, "r", 4.6, 7.6, 0, 90)] + lam(0, 90, 5), lambda x: 14 + (x - 14) * .95, A0 + f, A1 - f, c)); M.append(pn.nervure(G2[1], pn.S_FIN, [(.0, "r", 6., 7.6, 0, 999)] + lam(61, 84, 5), lambda x: 46 + (min(x, 90) - 50) * .5, A0 + f, A1 - f, c, True))
    return reunir(*M)
def tranche_coupe(): return reunir(*[pn.tour(Q, a, a + .25, 1) for Q in (pn.P_C1, pn.P_C2, pn.P_CARC) for a in (A0 - .27, A1 + .02)])
def tranche_marque(nom):
    p = lambda a, r, haut=True: pn.sur_flanc(a, r, haut); M = [relief(place(cime(1.5, True), k=1.45) + place(flocon(5.2, 1.2), dy=7.6), p(104, 243), -.12, .7, 5.), relief(texte("M+S", 23, pn.GRAS, n=2, esp=.8), p(90, 246), -.12, .7, 5.), relief(texte("91H", 23, pn.GRAS, n=2, esp=.8), p(76, 246), -.12, .7, 5.)]
    return reunir(*M, relief(texte(nom, 10, pn.GRAS, n=2, esp=.6), p(90, 273), -.12, .6, 5.))
def en_place(M, x, z, a=20, b=-26): return poser((M[0] - [0, 0, 262], M[1]), rz(b) @ rx(-a), (x, 0, z))

# ================================================================ panneaux explicatifs : dessins à plat, lus depuis +Y
def plan(x0, z0, y0=0.): return lambda x, y, h: np.stack([x0 - x, y0 + h * np.ones_like(x), z0 + y], -1)
def dessin(L, x0, z0, h0, h1, lm=60.): return relief(L, plan(x0, z0), h0, h1, lm)
def arrondi(w, h, r, n=6): return [(np.vstack([ell(sx * (w / 2 - r), sy * (h / 2 - r), r, r, n, t, t + 90 + 90 / n)[:n + 1] for sx, sy, t in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270))]), [])]
CASE, HC = 280., 300.
TITRES = [["Étaler la chaîne à plat,", "sans maillon vrillé"], ["Glisser le câble derrière", "la roue et le remonter"], ["Fermer le câble derrière", "le haut de la roue"], ["Fermer le crochet", "extérieur"], ["Tendre la chaîne et", "accrocher le tendeur"], ["Rouler 100 m,", "s'arrêter et retendre"]]
def etapes(x0, z0):
    D = {k: [] for k in ("fond", "case", "noir", "rouge", "bleu", "clair", "gris")}; W = 6 * CASE + 40; D["fond"] = arrondi(W, HC + 40, 16)
    for i, T in enumerate(TITRES):
        c = -W / 2 + 20 + CASE * (i + .5); D["case"] += place(arrondi(CASE - 14, HC, 10), c, 0); D["bleu"].append((ell(c - 106, 116, 20, 20, 24), [])); D["clair"] += texte(str(i + 1), 30, pn.GRAS, c - 106, 105, "c", 2)
        for j, t in enumerate(T): D["noir"] += texte(t, 19.5, pn.ETROIT, c, -108 - 25 * j, "c", 1)
        o = np.array([c + 8, 28.]); roue = lambda q, R=74.: [(ell(*q, R, R, 40), [ell(*q, R * .66, R * .66, 36)])]; jante = lambda q, R=74.: trait(ell(*q, R * .58, R * .58, 32), 3, True) + [(ell(*q, R * .17, R * .17, 16), [])]
        def chn(P, e=5.): return trait(P, e)
        arc = lambda q, R, a, b: ell(*q, R, R, 24, a, b + (b - a) / 24)[:25]
        if i == 0:
            D["rouge"] += trait(ell(*(o + [0, -18]), 92, 40, 36), 5, True)
            for k in range(-3, 4): x = k * 25; y = 40 * np.sqrt(1 - (x / 92) ** 2); D["rouge"] += trait([(o[0] + x - 9, o[1] - 18 - y + 3), (o[0] + x + 9, o[1] - 18), (o[0] + x - 9, o[1] - 18 + y - 3)], 3.4)
            continue
        D["gris"] += roue(o); D["noir"] += jante(o)
        if i == 1: D["rouge"] += chn(arc(o, 82, 150, 390)) + trait(arc(o, 60, 130, 410), 3.4); D["bleu"] += trait(arc(o, 100, 215, 160), 5) + poly((o[0] - 107, o[1] + 28), (o[0] - 83, o[1] + 36), (o[0] - 90, o[1] + 60))
        else:
            D["rouge"] += trait(ell(*o, 82, 82, 40), 5, True)
            for k in range(12):
                a = rad(30 * k + 15); u = np.array([np.cos(a), np.sin(a)]); D["rouge"] += trait([o + 82 * u, o + 58 * u], 3.6)
            D["rouge"] += trait(ell(*o, 57, 57, 36) if i > 2 else arc(o, 57, 112, 428), 3.6, i > 2)
            if i in (2, 3): q = o + [0, 82 if i == 2 else 57]; D["bleu"] += trait(ell(*q, 17, 17, 24), 5, True) + poly((q[0] + 62, q[1] + 6), (q[0] + 62, q[1] - 6), (q[0] + 38, q[1] - 6), (q[0] + 38, q[1] - 13), (q[0] + 22, q[1]), (q[0] + 38, q[1] + 13), (q[0] + 38, q[1] + 6))
            if i > 3:
                V = [o + 57 * np.array([np.cos(rad(a)), np.sin(rad(a))]) for a in (225, 345, 135)]; D["rouge"] += trait(V, 5); e = o + 57 * np.array([np.cos(rad(195)), np.sin(rad(195))]); D["bleu"] += trait([V[2], e], 9)
            if i == 5: D["noir"] += trait([(c - 118, -52), (c + 112, -52)], 3) + texte("STOP", 24, pn.GRAS, c + 96, 100, "c", 2); D["bleu"] += poly((c - 116, -62), (c - 40, -62), (c - 40, -56), (c - 22, -68), (c - 40, -80), (c - 40, -74), (c - 116, -74))
    return {k: dessin(L, x0, z0, *h, 90.) for (k, L), h in zip(D.items(), ((0, 6), (6, 7), (7.05, 8), (7.05, 8.6), (8.65, 9.4), (9.45, 10), (7.02, 7.6)))}
def sens_v(L): return L
def picto_roue_chaine(x, y, R, coul, D, fond):
    D[coul].append((ell(x, y, R * .62, R, 36), [ell(x + R * .06, y, R * .34, R * .62, 28)]))
    for k in range(9): t = rad(100 + 20 * k); D[fond] += trait([(x + .62 * R * np.cos(t), y + R * np.sin(t)), (x + .40 * R * np.cos(t) + .03 * R, y + .70 * R * np.sin(t))], R * .07)
def signaux(x0, z0):
    D = {k: [] for k in ("fond", "bleu", "blanc", "rouge", "noir", "gris")}
    # B26 : disque bleu, roue blanche équipée d'une chaîne
    q = (-150., 32.); D["fond"].append((ell(*q, 118, 118, 60), [])); D["bleu"].append((ell(*q, 110, 110, 60), [])); D["blanc"].append((ell(*q, 78, 78, 48), [ell(*q, 46, 46, 40)])); D["blanc"].append((ell(*q, 30, 30, 28), []))
    for k in range(10): a = rad(36 * k); u, v = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)]); D["noir"] += trait([q + 80 * u - 11 * v, q + 62 * u + 2 * v, q + 46 * u - 8 * v], 5) + trait([q + 80 * u + 13 * v, q + 62 * u + 2 * v], 5)
    D["fond"] += place(arrondi(84, 42, 8), q[0], -122) + place(arrondi(84, 42, 8), 125, -122); D["noir2"] = texte("B26", 34, pn.GRAS, q[0], -134, "c", 2)
    # B58 : rectangle blanc à listel rouge, pneu hiver ou chaînes, en noir et gris
    c = (125., 32.); D["fond"] += place(arrondi(168, 246, 12), *c); D["rouge"] += [(e + c, [h + c for h in arrondi(142, 220, 6)[0][:1]]) for e, _ in arrondi(160, 238, 10)]; X, Y = c
    D["noir"] += place(trait([(-10.5, 0), (-6.4, 9.2), (-4.9, 7.2), (0, 15.5), (4.9, 7.2), (6.4, 9.2), (10.5, 0)], 1.1, True), X, Y + 36, 4.) + place(flocon(4.4, .9), X, Y + 62, 4.)
    for s in (-1, 1): p = (X + 34 * s, Y - 32.); D["gris"].append((ell(*p, 28, 28, 36), [ell(*p, 16, 16, 28)])); D["noir"] += trait(ell(*p, 28, 28, 36), 3, True) + trait(ell(*p, 16, 16, 28), 2.4, True)
    p = np.array((X + 34, Y - 32.)); 
    for k in range(8): a = rad(45 * k); u, v = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)]); D["noir"] += trait([p + 30 * u - 6 * v, p + 15 * u + 5 * v], 3.4)
    D["noir"] += texte("1 NOV. - 31 MARS", 12, pn.ETROIT, X, Y - 92, "c", 2); D["noir2"] += texte("B58", 34, pn.GRAS, X, -134, "c", 2)
    D["noir"] += D.pop("noir2"); return {k: dessin(L, x0, z0, *h) for (k, L), h in zip(D.items(), ((0, 5), (5, 5.6), (5.65, 6.3), (5, 5.7), (6.35, 7), (5.02, 5.5)))}

# ================================================================ accessoires repris et accessoires dessinés
def vers_y(vue, noms, x, z, R=rz(90), y=0., base=None, k=1.):
    """pose un lot de pièces d'une autre vue : tourné vers +Y, centré en x, pied à z"""
    M = [emprunter(vue, *(n if isinstance(n, tuple) else (n,))) for n in noms]; A = np.vstack([m[0] for m in M]) @ np.array(R).T * k; lo, hi = A.min(0), A.max(0); d = (x - (lo[0] + hi[0]) / 2, y - (lo[1] + hi[1]) / 2, z - lo[2]); return [poser(m, R, d, k) for m in M], (hi - lo)
def pieces():
    M = {}; f = lambda n, m: M.__setitem__("eh_" + n, m)
    f("pneu", reunir(pn.tour(pn.alleger(pn.P_CORPS, .5), 0, 359.99, 5), leger(sculpture_roue(), 1.2)))
    M["eh_marquage"] = reunir(relief(texte("205/55 R16  91H", 20, pn.GRAS, n=2, esp=.6), pn.sur_flanc(270, 268, False), -.12, .55, 5.), relief(place(cime(1.1, True), k=1.2) + place(flocon(4.4, .9), dy=6.4), pn.sur_flanc(30, 247), -.12, .55, 5.), relief(texte("M+S", 16, pn.GRAS, n=2, esp=.6), pn.sur_flanc(60, 248), -.12, .55, 5.))
    f("jante", leger(emprunter("roues", "rdm_j_alliage"), .9)); f("jante_polie", leger(emprunter("roues", "rdm_j_polie"), .3)); f("jante_cache", leger(emprunter("roues", "rdm_j_cache"), .2))
    for n, s in (("av", 1), ("ar", -1)): f("filet_" + n, filet(s)); f("cable_" + n, cable(s)); f("laterale_" + n, laterale(s))
    f("jonction", jonction()); f("verrou_chaine", verrou()); f("verrou", verrou_corps()); f("tension", tension()); f("renvois", renvois()); f("tendeur", tendeur()); f("tendeur_crochets", tendeur_crochets())
    X = 900.
    for n, x in (("ch", X), ("fr", -X)): f(n + "_pneu", poser(silhouette(), d=(x, 0, 0))); f(n + "_jante", poser(disque_jante(), d=(x, 0, 0)))
    for n in ("flanc", "bande", "nervures", "elastique", "sangles"): f("ch_" + n, poser(leger(globals()["ch_" + n](), .6) if n in ("flanc", "bande") else globals()["ch_" + n](), d=(X, 0, 0)))
    for n in ("filet", "bras", "laterale", "moyeu", "cliquet"): f("fr_" + n, poser(globals()["fr_" + n](), d=(-X, 0, 0)))
    ZB = -720.
    for n, x, sc, nom in (("hiver", 1010., sculpture_hiver(), "WINTER"), ("saisons", 610., pn.sculpture(A0 + .3, A1 - .3), "ALL SEASON")):
        for k, m in (("corps", tranche_corps()), ("sculpture", leger(sc, .35)), ("coupe", tranche_coupe()), ("marque", tranche_marque(nom))): f(f"{n}_{k}", en_place(m, x, -560.))
    for k, m in etapes(0., 585.).items(): f("etapes_" + k, m)
    for k, m in signaux(-925., -575.).items(): f("signaux_" + k, m)
    noms = ["corps", "liquide", "fond", "couleur", "clair", "texte", "bague", "opercule", "bouchon", "anse"]; L, _ = vers_y("huiles_fluides", ["hfl_lave_" + n for n in noms], -205., ZB)
    for n, m in zip(noms, L): f("lave_" + n, leger(m, .8) if n in ("corps", "liquide", "anse", "bouchon", "bague") else m)
    noms = ["corps", "dome", "valve", "poussoir", "gicleur"]; L, T = vers_y("produits_atelier", ["pat_frein_" + n for n in noms], -20., ZB); print("aérosol", T)
    for n, m in zip(noms, L): f("degivrant_" + n, leger(m, .1))
    R = np.hypot(*(L[0][0][:, :2] - [-20., 0]).T).max(); z = L[0][0][:, 2]; print("rayon", R, z.min(), z.max()); cy = lambda x, y, h: np.stack([-20. - (R + h) * np.sin(x / R), (R + h) * np.cos(x / R), ZB + y], -1); h0 = z.max() - ZB
    f("degivrant_fond", relief(rect(-np.pi * R * .98, h0 * .16, np.pi * R * .98, h0 * .86), cy, .05, .25, 9.)); f("degivrant_clair", relief(texte("DÉGIVRANT", 12.5, pn.ETROIT, 0, h0 * .56, "c", 2) + texte("PARE-BRISE", 9., pn.ETROIT, 0, h0 * .46, "c", 2) + place(flocon(10, 1.8), 0, h0 * .72) + rect(-26, h0 * .40, 26, h0 * .41), cy, .3, .5, 5.))
    L, T = vers_y("vetements_protection", [("vp_chimiques_gant_d", "vp_chimiques_gant_g"), ("vp_chimiques_bord_d", "vp_chimiques_bord_g")], -485., ZB, rx(90) @ np.array([[0, -1, 0], [-1, 0, 0], [0, 0, -1.]]) @ np.diag([1, 1, 1.])); print("gants", T)
    f("gants", leger(L[0], .7)); f("gants_bord", L[1])
    return M
if __name__ == "__main__":
    M = pieces(); tot = 0; G = {}
    for k, v in M.items(): print(f"  {k:24} {len(v[1]):7}  {v[0].min(0).round()} {v[0].max(0).round()}"); tot += len(v[1])
    print("total", tot)
    with open(os.path.join(SCAD, "equipement_hiver_formes.scad"), "w") as f:
        f.write("// Fichier produit par outils/equipement_hiver_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, v, f"{len(v[1])} triangles") for k, v in M.items()))
