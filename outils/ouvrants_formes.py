#!/usr/bin/env python3
"""Capot et couvercle de coffre ouverts, avec leurs mécanismes (vue « carrosserie_ouvrants »).

    python3 outils/ouvrants_formes.py            # écrit scad/ouvrants_formes.scad
    python3 outils/ouvrants_formes.py --stl DIR  # écrit aussi des STL de contrôle
Avant : repère véhicule. Arrière : repère local (u vers l'arrière, v vers la droite, w vers le haut) centré sur l'axe de
charnière, posé à côté de l'avant et tourné vers le même observateur. Chaque ouvrant est coupé près du plan médian.
Un seul axe et un seul angle par ouvrant : tout ce qu'il porte passe par ouvre_capot() ou ouvre_coffre(). mm."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tolerie import *
from maillage import sortie
from habitacle_formes import arrondie

ICI = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); PAN = os.path.join(ICI, "scad", "carrosserie_panneaux.scad")
AXE_C, ANG_C = np.array([-600.0, 897.0]), 40.0                          # charnière de capot (x, z), ouverture
AXE_K, ANG_K = np.array([-3130.0, 1030.0]), 68.0                        # charnière de coffre dans la voiture (x, z), ouverture
POSE_K = np.array([50.0, -300.0, 1030.0])                               # où l'ensemble arrière est posé
COUPE = -95.0                                                           # plan de coupe des panneaux
X, Y, Z = np.eye(3)
M = {}


def pivote(p, c, a):
    """rotation dans le plan (x, z) : l'avant du panneau monte"""
    p = np.asarray(p, float); q = p.copy(); d = p[..., [0, 2]] - c; k, s = np.cos(rad(a)), np.sin(rad(a)); q[..., 0] = c[0] + d[..., 0] * k - d[..., 1] * s; q[..., 2] = c[1] + d[..., 0] * s + d[..., 1] * k; return q
ouvre_capot = lambda m: (pivote(m[0], AXE_C, ANG_C), m[1])
arriere = lambda m: (m[0] + POSE_K, m[1])
ferme_capot = lambda m: (pivote(m[0], AXE_C, -ANG_C), m[1])
ferme_coffre = lambda m: (pivote(m[0] - POSE_K, np.zeros(2), -ANG_K), m[1])
ouvre_coffre = lambda m: arriere((pivote(m[0], np.zeros(2), ANG_K), m[1]))


def profile(C, boucles, haut):
    """section à trous (2D : côté, haut) promenée le long de C ; haut : un vecteur ou un par point"""
    C = np.asarray(C, float); m = len(C); h = np.broadcast_to(np.asarray(haut, float), (m, 3)); t = np.gradient(C, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
    c = np.cross(h, t); c /= np.linalg.norm(c, axis=1, keepdims=True); b = np.cross(t, c); B = [np.asarray(q, float) for q in boucles]; B = [q if (aire(q) > 0) == (i == 0) else q[::-1] for i, q in enumerate(B)]
    S = np.vstack(B); n = len(S); P = (C[:, None] + S[None, :, :1] * c[:, None] + S[None, :, 1:] * b[:, None]).reshape(-1, 3); d = np.cumsum([0] + [len(q) for q in B]); bc = [list(range(d[i], d[i + 1])) for i in range(len(B))]
    F = oreilles(S, bc); T = [F[:, ::-1], F + (m - 1) * n]
    for l in range(m - 1):
        for q in bc: i = np.array(q); j = np.roll(i, -1); T += [np.c_[i, j, j + n] + n * l, np.c_[i, j + n, i + n] + n * l]
    return bien((P, np.vstack(T)))


# ================================================================ organes communs
def mecanisme(e=1.0, ouvert=50):
    """pêne fourche, cliquet, axes et ressorts ; repère (a, b) du plan de platine, gâche au repos en (0, 0), entrée par b > 0"""
    F, G = np.array([-30, -4]) * e, np.array([24, -42]) * e
    f = arrondi([(47, -6.5, 2), (18, -6.5, 6), (18, 6.5, 6), (42, 6.5, 2), (37, 20, 8), (12, 26, 14), (-16, 16, 12), (-16, -14, 12), (3, -33, 10), (19, -34, 2), (19.8, -25, 1), (34, -26, 6), (46, -16, 3)], pas=10) * e
    k, s = np.cos(rad(ouvert)), np.sin(rad(ouvert)); f = f @ np.array([[k, s], [-s, k]]) + F
    c = arrondi([(-31, 13, 2), (-34, 3, 2), (-18, -7, 8), (-8, -12, 8), (-7, -38, 6), (7, -38, 6), (11, 2, 10), (4, 13, 9), (-14, 11, 12)], pas=10) * e + G
    pene = plaque(f, [cercle(*F, 6 * e)], 4.5, .5, z0=1); cliquet = plaque(c, [cercle(*G, 6 * e), cercle(*(G + [0, -31 * e]), 2.6)], 4.5, .5, z0=1)
    axes = [tour([(0, -6), (9 * e, -6), (8 * e, -4), (6 * e, -3.6), (6 * e, 5.5), (8.5 * e, 5.6), (8.5 * e, 6), (6.2 * e, 6), (6.2 * e, 15), (9.5 * e, 15), (9.5 * e, 16.5), (7 * e, 18), (0, 18)], (*p, 0), Z, 32) for p in (F, G)]
    res = [sur(ressort((0, 0, 0), Z, 9.5 * e, 1.1, 4.5, 6.5, [[34 * e, -6, -.4], [12 * e, -1, 0]], [[6 * e, -24 * e, 6.6]]), (*F, 7.3), Z),
           sur(ressort((0, 0, 0), Z, 9.5 * e, 1.0, 4.5, 6.5, [[-22 * e, 4, -.4], [2, 9.5 * e, 0]], [[20 * e, -10 * e, 6.6]]), (*G, 7.3), Z)]
    return pene, cliquet, reunir(*axes), reunir(*res), G + [0, -31 * e]


def connecteur(l=20, h=13, p=20, voies=4):
    """embase de prise ouverte vers +z, base en z = 0"""
    o = [plaque(rect(0, 0, l, h, 2.5), [rect(0, 0, l - 3.4, h - 3.4, 1.5)], p, .4), plaque(rect(0, 0, l - 2, h - 2, 1.5), ep=4, b=.2), plaque(rect(0, h / 2 + .8, 7, 2.4, .6), ep=5, b=.4, z0=p - 9)]
    b = [plaque(rect((i - (voies - 1) / 2) * 3.6, 0, 1.6, .8, .2), ep=p - 8, b=.15, z0=3.5) for i in range(voies)]; return reunir(*o), reunir(*b)


def verin(K, C, y, course):
    """vérin à gaz : rotule côté ouvrant K et côté caisse C (points 3D), axes de rotule selon y ; tige côté caisse"""
    d = C - K; L = np.linalg.norm(d); d = d / L; ferme = L - course; lc = ferme - 24 - 34; s = np.sign(y) * Y
    corps = tour([(0, 0), (5, 0), (8, 1), (9, 3), (9, lc - 12), (8.7, lc - 10.5), (8.2, lc - 9.5), (8.7, lc - 8.5), (9, lc - 7), (9, lc - 3), (7.6, lc - .6), (5, lc), (0, lc)], K + d * 22, d, 40)
    tige = tour([(0, 0), (4, 0), (4, L - lc - 22 - 24), (0, L - lc - 22 - 24)], K + d * (22 + lc - 1), d, 28)
    emb, agr = [], []
    for o, a, r in ((K, d, 6.6), (C, -d, 5.6)):
        emb += [tour([(0, 5), (4.4, 5), (4.8, 12), (r, 14), (r, 25), (r - .8, 26), (0, 26)], o, a, 28), tour([(0, 7.5), (6, 7.5), (8.6, 6), (9, 4), (9, -5.5), (8, -7), (5.8, -7), (5.8, -4), (0, -4)], o, s, 36)]
        g = np.cross(a, s); t = np.linspace(rad(35), rad(325), 26); arc = [o + s * 2.2 + 9.5 * (np.cos(q) * a + np.sin(q) * g) for q in t]; agr.append(bien(tube(np.vstack([arc, [arc[-1] + a * 5 - g * 2.5]]), .8, 10)))
    return corps, tige, reunir(*emb), reunir(*agr)


def rotule(o, s, appui, dist):
    """goujon à rotule Ø 10 en o, tige vers -s jusqu'à une équerre posée sur un appui (direction, distance)"""
    a = np.asarray(appui, float); g = np.cross(s, a); h = dist
    q = plier(plaque(arrondi([(-9, -10, 9), (h - 7, -20, 6), (h + 26, -20, 6), (h + 26, 20, 6), (h - 7, 20, 6), (-9, 10, 9)]), [oblong(h + 13, -11, 8, 8.6), oblong(h + 13, 11, 8, 8.6)], 2.5), [(h - 5.5, -90, 3)], -9)
    e = poser((q[0] - [0, 0, 2.5], q[1]), np.asarray(o) - s * 15, a, np.cross(s, a)); b = np.asarray(o) - s * 15
    boule = tour([(0, -20), (3, -20), (3, -17.5), (6.5, -17.5), (6.5, -15), (6.5, -11.5), (3.2, -11), (3.2, -4.5)] + [(5 * np.sin(rad(t)), -5 * np.cos(rad(t))) for t in range(45, 181, 15)], o, s, 32)
    vs = [vis(b + a * (h - 2.5) - s * (12.5) + g * k, -a, 6) for k in (-11, 11)]
    return e, reunir(boule, *vs)


def fixe_gaine(o, axe, r=4.6, L=20):
    """arrêt de gaine serti"""
    return tour([(0, 0), (r * .55, 0), (r * .8, 1.2), (r * .8, 5), (r * 1.5, 5.3), (r * 1.5, 7), (r, 7.4), (r, 9.5), (r * 1.5, 9.8), (r * 1.5, 11.4), (r, 11.8), (r, L - 2), (r * .85, L), (0, L)], o, axe, 28)


VUE = np.arctan2(.68, 1)                                                 # azimut de la caméra de la vue


def agrandi(nom, noms, etat, centre, dest, k):
    """détail agrandi k fois, tourné face à la caméra et posé en dest"""
    P, T = reunir(*[etat(M[n]) if isinstance(n, str) else n for n in noms]); c, s = np.cos(VUE), np.sin(VUE); M[nom] = (np.asarray(dest) + k * (P - centre) @ np.array([[c, s, 0], [-s, c, 0], [0, 0, 1]]), T)


# ================================================================ avant : capot
def avant():
    pan, dbl = lire("pan_capot", PAN), lire("pan_capot_doublure", PAN); P = pan[0]
    q = [(i, j) for i in range(6) for j in range(0, 7, 2) if i + j < 8]; b = lambda x, y: np.stack([(np.asarray(x) / 700.) ** i * (np.asarray(y) / 700.) ** j for i, j in q], -1); s = np.ones(len(P), bool)
    for _ in range(6): k = np.linalg.lstsq(b(P[s, 0], P[s, 1]), P[s, 2], rcond=None)[0]; s = P[:, 2] > b(P[:, 0], P[:, 1]) @ k - 1.2
    toit = lambda x, y: b(x, y) @ k                                              # dessus du capot fermé
    sous = lambda x, y: toit(x, y) - 17.5
    for nom, m in (("ouv_capot", pan), ("ouv_capot_doublure", dbl)):                      # trois tronçons : la caméra cadre au plus près
        tc = trancher(garder(m, 1, COUPE), [-60, 400]); c = tc[0][tc[1]].mean(1)[:, 0]
        for i, (a, z) in enumerate(((-999, -60), (-60, 400), (400, 999))): M[f"{nom}_{i}"] = ouvre_capot(compact(tc[0], tc[1][(c > a) & (c < z)]))
    # insonorisant matelassé, 21 mm sous la peau
    xs = np.linspace(-395, 430, 64); n = 52; ymax = 592 - 95 * np.clip((xs - 60) / 370, 0, 1) ** 1.6; e = np.minimum(xs - xs[0], xs[-1] - xs); R = 45; ymax = ymax - (R - np.sqrt(np.maximum(R * R - np.clip(R - e, 0, R) ** 2, 0)))
    v = np.linspace(0, 1, n) ** .97; XX = np.repeat(xs[:, None], n, 1); YY = COUPE + (ymax[:, None] - COUPE) * v; bord_ = np.minimum(np.minimum(e[:, None], ymax[:, None] - YY), 400); m = np.clip(bord_ / 26, 0, 1); m = m * m * (3 - 2 * m)
    a, c = (XX + YY) * np.pi / 105, (XX - YY) * np.pi / 105; gonfle = np.sqrt(np.abs(np.sin(a) * np.sin(c)) + .004); haut = toit(XX, YY) - 21; bas = haut - 2.6 - m * (3.4 + 8.5 * gonfle)
    H, B = np.stack([XX, YY, haut], -1).reshape(-1, 3), np.stack([XX, YY, bas], -1).reshape(-1, 3); T = []
    for i in range(len(xs) - 1):
        for j in range(n - 1): o = i * n + j; T += [[o, o + n, o + n + 1], [o, o + n + 1, o + 1]]
    T = np.array(T); N = len(H); w = []
    for x, y in bord(T): w += [[y, x, N + x], [y, N + x, N + y]]
    M["ouv_insonorisant"] = ouvre_capot(bien((np.vstack([H, B]), np.vstack([T, T[:, ::-1] + N, w]))))
    ag = []
    for x, y in ((-367, 40), (-367, 460), (-315 + 105 * 3, 105 * 5), (-52, 52), (-52 + 105 * 2, 52 + 210), (368, 0), (368, 420)):
        i, j = np.argmin(abs(xs - x)), 0; j = int(np.argmin(abs(YY[i] - y))); ag.append(tour([(0, 14), (3, 14), (3, 0), (13, 0), (13, -1), (9, -3), (5, -3.4), (4.6, -2.4), (0, -2.4)], (xs[i], YY[i, j], bas[i, j]), Z, 26))
    M["ouv_insonorisant_agrafes"] = ouvre_capot(reunir(*ag))
    # traverse supérieure et serrure
    tr = arrondi([(-95, 713), (610, 713, 12), (640, 735, 12), (640, 771, 10), (17, 771, 5), (17, 742, 6), (-17, 742, 6), (-17, 771, 5), (-95, 771)])
    trous = [oblong(y, 742, 58, 20) for y in (170, 270, 370, 530)] + [cercle(450, 742, 6), cercle(-64.6, 740, 4.4), cercle(64.6, 740, 4.4)]; tv = [plaque(tr, trous, 2.5, .3)]
    tv += [plaque(rect(328, 0, 616, 30, 2), [cercle(450, 0, 5)], 2.5, .3), plaque(rect(-56, 0, 76, 30, 2), [], 2.5, .3)]
    M["ouv_traverse"] = reunir(poser(tv[0], (625.5, 0, 0), Y, Z), *[(m_[0] @ np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1]]) + [611, 0, 768.4], m_[1]) for m_ in tv[1:]])
    O = np.array([628.2, 0, 738.0])
    c = arrondi([(-80, 26, 7), (-80, -22, 7), (-50, -30, 10), (-45, -82, 9), (46, -86, 7), (48, -30, 8), (80, -22, 7), (80, 26, 7), (50, 34, 8), (44, 50, 7), (15, 50, 6), (8, 38, 8), (8, -14, 7.9), (-8, -14, 7.9), (-8, 38, 8), (-15, 50, 6), (-44, 50, 7), (-50, 34, 8)])
    pl = plier(plaque(c, [oblong(-68, 2, 9, 18), oblong(68, 2, 9, 18), cercle(-33, 38, 4), cercle(33, 38, 4), oblong(-28, -66, 22, 9)], 2.5, .4), [(-58, 55, 3), (-52, -55, 3), (49.2, -55, 3), (55.2, 55, 3)], -80)
    pl[0][:, 0] -= (pl[0][:, 0].min() + pl[0][:, 0].max()) / 2; ep = pl[0][:, 2].max(); pene, cliquet, axes, res, tirant = mecanisme()
    au = lambda m_, z=0: poser(m_, O + X * (ep + z), Y, Z)
    arret = plaque(arrondi([(0, -11), (24, -11, 5), (24, 11, 5), (0, 11)]), [cercle(6.3, 0, 4)], 2.5, .3); xc = O[0] + ep + 3.25; ztir = O[2] + tirant[1]
    levre = plier(plaque(arrondi([(0, -13, 2), (34, -13, 5), (34, 13, 5), (0, 13, 2)]), [], 2.5, .4), [(9, 90, 2)], 0)            # rebord que retient le crochet de sécurité
    M["ouv_serrure_c_platine"] = reunir(poser(pl, O, Y, Z), poser(arret, (O[0] + ep - .2, 44.5, ztir), X, Z), poser(levre, (O[0] + ep - .2, 33, O[2] + 14), Z, -Y))
    M["ouv_serrure_c_pene"] = au(pene); M["ouv_serrure_c_cliquet"] = reunir(au(cliquet), au(axes)); M["ouv_serrure_c_ressorts"] = au(res)
    M["ouv_serrure_c_vis"] = reunir(*[vis((O[0] + 2.5, y, O[2] + 2), X, 8, 16) for y in (-64.6, 64.6)])
    co, br = connecteur(18, 12, 17, 2); M["ouv_serrure_c_contact"] = reunir(au(plaque(rect(-27, -68, 32, 20, 2.5), [cercle(-37, -72, 1.6), cercle(-17, -64, 1.6)], 11, .8, 2, .2)), poser(co, O + [ep + 6, -30, -77], X, Y * -1), au(plaque(rect(-24, -56.5, 5, 5, 1), ep=5, b=.5, z0=3)))
    # gâche et crochet de sécurité, portés par le capot
    xg = O[0] + ep + 3.25; pente = (toit(xg + 30, 0) - toit(xg - 30, 0)) / 60; ex = np.array([1, 0, pente]); ex /= np.linalg.norm(ex); up = np.cross(ex, Y); zb = sous(xg, 0) + .3; base = np.array([xg, 0, zb])
    pq = plaque(arrondi([(-30, -36, 8), (30, -36, 8), (34, 0, 14), (30, 50, 8), (-30, 50, 8), (-34, 0, 14)]), [oblong(-17, -24, 12, 9), oblong(17, -24, 12, 9), oblong(-17, 36, 12, 9)], 2.5, .4, z0=-2.5)
    U = arrondie([[xg - 16, 0, zb - 1], [xg - 16, 0, O[2]], [xg + 16, 0, O[2]], [xg + 16, 0, zb - 1]], 11, 9); by, bz = 20.0, zb - 20
    chape = plier(plaque(arrondi([(-12, -9, 9), (17, -13, 4), (30, -13, 4), (30, 13, 4), (17, 13, 4), (-12, 9, 9)]), [cercle(0, 0, 4)], 2.5, .4), [(14, -90, 2.5)], -12)
    M["ouv_gache_c"] = ouvre_capot(reunir(poser(pq, base, ex, Y), bien(tube(U, 4.5, 20)), *[tour([(4.3, 0), (8.5, 0), (6.5, -2.2), (5, -4.5), (4.3, -4.5)], (x, 0, zb - 2.4), Z, 28) for x in (xg - 16, xg + 16)], poser(chape, (xg + 14, by, bz), Z, -Y)))
    M["ouv_gache_c_vis"] = ouvre_capot(reunir(*[vis(base + ex * x + Y * y - up * 2.5, -up, 6) for x, y in ((-17, -24), (17, -24), (-17, 36))]))
    cr = arrondi([(-10, 10, 10), (-10, -12, 14), (-5, -46, 8), (-6, -66, 8), (9, -70, 8), (21, -57, 3), (18, -53, 2), (8, -53, 5), (6, -40, 8), (10, -8, 14), (10, 10, 10)])
    M["ouv_crochet"] = ouvre_capot(reunir(poser(plaque(cr, [cercle(0, 0, 4)], 3, .5), (xg + 18, by, bz), Y, Z), rivet((xg + 21, by, bz), X, 7, 3), rivet((xg + 13.6, by, bz), -X, 7, 3), cyl((xg + 13, by, bz), X, 3.9, 9), sur(ressort((0, 0, 0), X, 7, .9, 3.5, 4, None, [[0, -20, 3]]), (xg + 21.2, by, bz), X),
                                        poser(plier(plaque(arrondi([(0, -7, 2), (58, -7, 5), (58, 7, 5), (0, 7, 2)]), [], 2.5, .5), [(6, -80, 3)], 0), (xg + 18.2, by, bz - 24), -Z, -Y)))
    M["ouv_crochet_doigt"] = ouvre_capot(poser(plaque(rect(0, 0, 40, 24, 9), [], 8, 3, 4), (xg + 64, by, bz - 44.5), np.array([1, 0, -.17]), Y))
    # détail agrandi : serrure verrouillée sur la gâche, crochet de sécurité en place
    fig = lambda m_: m_; ce, de, kk = O + [10, 0, -5], np.array([60., 270, 850]), 2.3; pf, cf, axf, rf, _ = mecanisme(1, 0)
    agrandi("ouv_detail_c_platine", ["ouv_serrure_c_platine", "ouv_serrure_c_vis", au(rf)], fig, ce, de, kk); agrandi("ouv_detail_c_pene", [au(pf)], fig, ce, de, kk); agrandi("ouv_detail_c_cliquet", [au(cf), au(axf)], fig, ce, de, kk)
    agrandi("ouv_detail_c_contact", ["ouv_serrure_c_contact"], fig, ce, de, kk); agrandi("ouv_detail_c_gache", ["ouv_gache_c"], ferme_capot, ce, de, kk); agrandi("ouv_detail_c_crochet", ["ouv_crochet"], ferme_capot, ce, de, kk); agrandi("ouv_detail_c_doigt", ["ouv_crochet_doigt"], ferme_capot, ce, de, kk)
    # charnière gauche : platine sur l'aile, bras sur le capot
    zr = lambda x: np.interp(x, [-720, -560, -180, 200, 610], [868, 862, 850, 826, 772]); xa, za = AXE_C; h = za - zr(xa); sp = 34.3 + h
    fx = plier(plaque(arrondi([(0, -26, 9), (40, -26, 6), (sp + 16, -15, 15), (sp + 16, 15, 15), (sp - 4, 26, 16), (46, 96, 12), (0, 100, 9)]), [oblong(15, 4, 9, 17), oblong(15, 76, 9, 17), cercle(sp, 0, 5.2), cercle(47, 48, 6)], 3.5, .5), [(32, 90, 4)], 0)
    pr = np.array([1, 0, (zr(xa + 90) - zr(xa)) / 90]); pr /= np.linalg.norm(pr); up2 = np.cross(pr, Y); base2 = np.array([xa, 730, za]) - up2 * h
    M["ouv_charn_c_platine"] = poser(fx, base2, -Y, pr); vc = [vis(base2 + pr * t_ - Y * 15 + up2 * 3.5, up2, 8, 14) for t_ in (4, 76)]
    x1, x2 = xa + 80, xa + 200; e2 = np.array([1, 0, (sous(x2, 672) - sous(x1, 672)) / 120]); e2 /= np.linalg.norm(e2); n2 = np.cross(e2, Y); hp = (np.array([x1, 672, sous(x1, 672) - 1]) - [xa, 672, za]) @ n2; hb = hp - 7.5
    br = plier(plaque(arrondi([(-15, -14, 14), (13, -14, 13), (hb - 9, 50, 26), (hb + 2, 62, 6), (hb + 42, 64, 9), (hb + 42, 226, 9), (hb - 4, 228, 8), (hb - 20, 190, 26), (-9, 96, 40), (-15, 14, 14)]), [cercle(0, 0, 5.2), oblong(hb + 25, 92, 17, 9), oblong(hb + 25, 198, 17, 9), oblong(hb + 25, 145, 12, 34)], 3.5, .5), [(hb, -90, 4)], -15)
    M["ouv_charn_c_bras"] = ouvre_capot(poser(br, (xa, 690, za), n2, e2)); t0 = np.array([xa, 690, za]) + n2 * (hp - 3.5)
    M["ouv_charn_c_axe"] = reunir(tour([(0, -3), (9.5, -3), (9.5, -1), (8, .2), (5, .2), (5, 8), (8.5, 8), (8.5, 9.5), (6, 11.5), (0, 11.5)], (xa, 689.6, za), Y, 32), *vc)
    M["ouv_charn_c_vis"] = ouvre_capot(reunir(*[vis(t0 + e2 * t_ - Y * 21.5, -n2, 8, 14) for t_ in (92, 198)]))
    # vérin
    yb = 655.0; K0 = np.array([-180, yb, sous(-180, yb) - 15]); C = np.array([200, yb, zr(200) + 21]); K = pivote(K0, AXE_C, ANG_C); course = np.linalg.norm(K - C) - np.linalg.norm(K0 - C); Lo = np.linalg.norm(K - C)
    print(f"vérin de capot : fermé {Lo - course:.0f}, déployé {Lo:.0f}, course {course:.0f}"); assert 100 < course < (Lo - course) - 90
    for n_, m_ in zip(("corps", "tige", "embouts", "agrafes"), verin(K, C, 1, course)): M["ouv_verin_c_" + n_] = m_
    k1, k2 = rotule(K0, Y, Z, 14.5); c1, c2 = rotule(C, Y, -Z, 20.5); M["ouv_rotules_c"] = reunir(ouvre_capot(k1), ouvre_capot(k2), c1, c2)
    # béquille (variante)
    q = arrondie([[602, 560, 779], [602, 560, 800], [602, 530, 806], [606, 60, 806], [606, 20, 806], [606, 4, 830]], 16, 9); M["ouv_bequille"] = reunir(bien(tube(q, 4, 20)), tour([(4, 0), (6.5, 0), (6.5, 2), (4, 3)], (602, 560, 776), Z))
    M["ouv_bequille_bagues"] = reunir(tour([(4.1, -6), (7.5, -6), (8.5, -3), (7, -1), (7, 2), (13, 2.5), (13, 4.5), (10, 6), (9, 14), (4.1, 15)], (602, 560, 771), Z, 32), bien(tube([[606, 330, 806], [606, 230, 806]], 7.5, 24)), poser(plaque(arrondi([(-10, -9, 3), (10, -9, 3), (10, 8, 3), (6.5, 8, 1), (4.2, 1, 2), (4.2, -3.8, 4), (-4.2, -3.8, 4), (-4.2, 1, 2), (-6.5, 8, 1), (-10, 8, 3)]), [], 12, 1, 2), (606, 118, 804), X, Z))
    # câble continu : cliquet -> arrêt -> aile -> tablier -> manette
    G0 = np.array([xc, 47.2, ztir]); H0 = np.array([-622.0, 566, 700]); che = [G0 + Y * 12, G0 + Y * 60, (xc, 230, 668), (xc - 2, 430, 678), (632, 545, 692), (590, 600, 716), (520, 611, 734), (380, 612, 750), (100, 612, 785), (-200, 611, 803), (-380, 608, 792), (-455, 603, 768), (-500, 600, 758), (-540, 596, 748), (H0[0] + 40, 572, 706), H0 + X * 16]
    ch = lisse(che, 12); M["ouv_cable_gaine"] = bien(tube(pas_egal(ch, 13), 3.3, 16)); M["ouv_cable_embouts"] = reunir(fixe_gaine(G0 - Y * 5.6, Y), fixe_gaine(H0 - X * 4, X))
    tg = pas_egal(ch, 5); i = int(np.argmin(abs(tg[:, 0] + 500) + (tg[:, 1] < 300) * 999)); d_ = tg[i + 1] - tg[i - 1]; pt = tg[i]
    ps = tour([(3.3, -20), (5, -20), (6.5, -12), (11, -6), (15.5, -5), (15.5, -1.8), (12.5, -1.6), (12.5, 1.6), (17, 1.8), (17, 4), (12, 7), (7, 14), (5, 22), (3.3, 22)], pt, X, 40); M["ouv_cable_passe"] = reunir(ps, *[tour([(3.4, -5), (6, -5), (6.8, -3), (6.8, 3), (6, 5), (3.4, 5)], tg[j], tg[j + 1] - tg[j - 1], 24) for j in [int(len(tg) * f) for f in (.12, .24, .40, .52, .64)]])
    ti = np.array([xc, tirant[0], ztir]); M["ouv_cable_ame"] = reunir(bien(tube([ti + Y * 1, G0 + Y * 2], 1.1, 12)), cyl(ti - X * 5.5, X, 2.5, 11, .4), bien(tube([H0 - X * 2, H0 - X * 27], 1.1, 12)), cyl(H0 - X * 27 - Y * 6, Y, 3.4, 12, .5))
    # manette
    hx, hy, hz = H0 - X * 27; ax = np.array([hx + 3, hy, hz + 22])
    su = plier(plaque(arrondi([(0, -30, 4), (12, -30, 4), (16, -17, 6), (52, -17, 6), (56, -30, 4), (92, -30, 6), (92, 30, 6), (56, 30, 4), (52, 17, 6), (16, 17, 6), (12, 30, 4), (0, 30, 4)]), [oblong(76, -18, 9, 7), oblong(76, 18, 9, 7), oblong(32, 0, 12, 9)], 3, .5), [(50, 90, 3)], 0)
    joue = [poser(plaque(arrondi([(-9, -9, 8), (-9, 10, 8), (12, 10, 8), (36, 6, 4), (36, -34, 4), (28, -34, 4), (6, -9, 8)][::-1]), [cercle(0, 0, 3.6)], 3, .5), ax + Y * y, X, Z) for y in (-13, 16.2)]
    M["ouv_manette_support"] = reunir(*joue, poser(plaque(rect(0, 0, 44, 58, 5), [cercle(0, -11, 4.8), oblong(-14, 20, 9, 6), oblong(14, 20, 9, 6)], 3, .6), (H0[0] + 5.5, hy - 1.5 + 0, hz + 11), Y, Z), cyl(ax - Y * 17, Y, 3.5, 34.5))
    pr_ = lisse([(0, 0, 14), (-3, 0, 0), (-6, 0, -30), (-13, 0, -60), (-24, 0, -88), (-30, 0, -100)], 7); la = np.interp(pr_[:, 2], [-100, -80, -40, 0, 14], [24, 27, 16, 10.5, 9]); th = np.interp(pr_[:, 2], [-100, -60, 0, 14], [4.5, 5, 7, 6])
    S = [np.c_[th[i] * np.sign(np.cos(a_)) * abs(np.cos(a_)) ** .5, la[i] * np.sign(np.sin(a_)) * abs(np.sin(a_)) ** .5] for a_ in [np.linspace(0, 2 * np.pi, 32, endpoint=False)] for i in range(len(pr_))]
    n_ = 32; Pm = np.vstack([np.c_[pr_[i, 0] + s_[:, 0], s_[:, 1], np.full(n_, pr_[i, 2])] for i, s_ in enumerate(S)] + [pr_[:1], pr_[-1:] - [[1, 0, 4]]]); T = []; mm = len(pr_)
    for i in range(mm - 1):
        for j in range(n_): j2 = (j + 1) % n_; T += [[i * n_ + j, i * n_ + n_ + j, i * n_ + n_ + j2], [i * n_ + j, i * n_ + n_ + j2, i * n_ + j2]]
    for j in range(n_): j2 = (j + 1) % n_; T += [[mm * n_, j, j2], [mm * n_ + 1, (mm - 1) * n_ + j2, (mm - 1) * n_ + j]]
    M["ouv_manette"] = bien((Pm + ax, np.array(T)))
    # butée réglable et décor
    M["ouv_butee_c"] = butee((611, 450, 771), Z); M["ouv_butee_c_vis"] = butee_vis((611, 450, 771), Z)
    xr = np.linspace(612, -700, 40); M["ouv_aile"] = profile(np.c_[xr, np.full(40, 690.), zr(xr)], [arrondi([(68, -90, .5), (68, 0, 8), (-54, 0, 8), (-54, -22, .5), (-52, -22, .5), (-52, -2, 6), (66, -2, 6), (66, -90, .5)])], Z)
    tb = plier(plaque(arrondi([(560, 230, 40), (560, 636, 14), (905, 636, 30), (905, 230, 40)][::-1]), [cercle(pt[2], pt[1], 14.2), rect(690, 380, 60, 90, 14)], 1.5, .3), [(858, 90, 14)], 560)
    M["ouv_tablier"] = (np.c_[-500 - .75 + tb[0][:, 2], tb[0][:, 1], tb[0][:, 0]], tb[1][:, ::-1])


def butee(o, a):
    return tour([(4.1, 1), (10, 1), (12.5, 3), (12.5, 8), (11, 9.5), (12, 11), (12.5, 13), (12, 21), (9.5, 25), (5, 26.5), (0, 27)], o, a, 40)


def butee_vis(o, a):
    f = [(4.1 - .55 * (i % 2), -26 + i * .7) for i in range(30)]; H = [[7.5 * np.cos(rad(60 * i)), 7.5 * np.sin(rad(60 * i))] for i in range(6)]
    return reunir(tour([(0, -27), (3.2, -27)] + f + [(3.9, -4), (3.9, 2), (0, 2)], o, a, 24), sur(plaque(arrondi(H, .6), ep=5, b=.6, z0=-9), o, a), tour([(3.8, -3.8), (11, -3.8), (11, -2.6), (3.8, -2.6)], o, a, 32))


# ================================================================ arrière : couvercle de coffre
def loc(m): return (m[0] * [-1, -1, 1] + [AXE_K[0], 0, -AXE_K[1]], m[1])        # voiture -> (u, v, w) : demi-tour autour de z


def coffre():
    P, T = garder(loc(lire("pan_coffre", PAN)), 1, -COUPE, -1); fen = ((1, -62, 62), (2, -275.5, -239.5))                    # fenêtre de la commande d'ouverture
    for a, x0, x1 in fen: P, T = trancher((P, T), [x0, x1], a)
    c = P[T].mean(1); T = T[~((c[:, 0] > 560) & np.all([(c[:, a] > x0) & (c[:, a] < x1) for a, x0, x1 in fen], 0))]; M["ouv_coffre"] = ouvre_coffre(compact(P, T))
    J = lisse([(165, 95, 16), (161, -100, 16), (152, -220, 15), (131, -400, 11), (108, -510, 9), (103, -560, 7), (122, -602, 4), (200, -614, 2), (350, -610, 0), (450, -590, -6), (497, -562, -26), (512, -540, -70), (519, -520, -150), (528, -505, -260), (536, -482, -345), (545, -440, -391), (554, -380, -404), (564, -200, -410), (566, 95, -410)], 10)
    J = pas_egal(J, 16); f = np.clip((-J[:, 2] - 4) / 46, 0, 1); f = f * f * (3 - 2 * f); g = np.clip((-J[:, 2] - 340) / 60, 0, 1); h = np.stack([f * (1 - .45 * g), 0 * f, 1 - f + .8 * g], 1); h /= np.linalg.norm(h, axis=1, keepdims=True)
    u = [(np.cos(a) * 7.2, 9.6 + np.sin(a) * 7.2) for a in rad(np.arange(-48, 229, 14))]; pied = [(-5.2, 3), (-5.6, -9), (-4.2, -10), (-2.6, -9), (-2.6, -6), (-.9, -4.6), (-2.6, -4), (-2.6, .2), (2.6, .2), (2.6, -4), (.9, -4.6), (2.6, -6), (2.6, -9), (4.2, -10), (5.6, -9), (5.2, 3)]
    M["ouv_joint"] = arriere(profile(J, [np.array(u + pied), cercle(0, 9.6, 4.9, 20)], h))
    cad = arrondi([(.8, -3, .3), (.8, -16, 2), (-47, -16, 4), (-47, -4, .3), (-45.4, -4, .3), (-45.4, -14.4, 2), (-.8, -14.4, 1), (-.8, -3, .3)], pas=40)
    c2 = np.cross(h, np.gradient(J, axis=0)); dehors = 1 if (c2[len(J) // 3] @ np.array([0, -1, 0])) > 0 else -1; cad = cad * [-dehors, 1];
    M["ouv_baie"] = arriere(profile(J[::2], [cad if aire(cad) > 0 else cad[::-1]], h[::2]))
    # charnière col de cygne
    vb = -500.0; A = lisse([(0, vb, 13), (-4, vb, -50), (-3, vb, -100), (34, vb, -138), (88, vb, -141), (124, vb, -110), (138, vb, -60), (143, vb, -15), (158, vb, 10), (193, vb, 20), (240, vb, 20), (372, vb, 20)], 9); A = pas_egal(A, 7)
    sec = arrondi([(-15, 0, 4.5), (15, 0, 4.5), (15, 15, .8), (12, 15, .8), (12, 3, 1.6), (-12, 3, 1.6), (-12, 15, .8), (-15, 15, .8)]); bras = profile(A, [sec], Y); bande = J[(abs(J[:, 1] - vb) < 35) & (J[:, 0] < 300)]
    for a in np.linspace(0, ANG_K, 25): d_ = min(np.linalg.norm(pivote(A, np.zeros(2), a)[:, None, [0, 2]] - (bande + [0, 0, 6])[None][:, :, [0, 2]], axis=2).min(1)); assert d_ > 22, (a, d_)
    gou = np.vstack([bande[:, [0, 2]] + [-g, -15.5] for g in (0, 12, 24, 36, 47)]); ao = pivote(A, np.zeros(2), ANG_K)[:, [0, 2]]; d_ = np.linalg.norm(ao[:, None] - gou[None], axis=2).min(); print(f'bras de charnière à {d_ - 15:.1f} mm de la gouttière'); assert d_ > 16
    pat = plaque(arrondi([(205, -14, 8), (385, -14, 8), (385, 34, 8), (205, 34, 8)]), [oblong(232, 22, 16, 9), oblong(358, 22, 16, 9)], 3, .5, z0=35)
    M["ouv_charn_k_bras"] = ouvre_coffre(reunir(bras, (pat[0] + [0, vb, 0], pat[1])))
    M["ouv_charn_k_vis"] = ouvre_coffre(reunir(*[vis((x, vb + 22, 35), -Z, 8, 5) for x in (232, 358)]))
    et = plier(plaque(arrondi([(-16, -14, 14), (14, -16, 8), (23, -46, 8), (68, -46, 8), (75, -16, 8), (108, -14, 14), (108, 14, 14), (75, 16, 8), (68, 46, 8), (23, 46, 8), (14, 16, 8), (-16, 14, 14)]), [cercle(0, 0, 5.2), cercle(91.4, 0, 5.2), oblong(45, -34, 14, 9), oblong(45, 34, 14, 9)], 3, .5), [(20, 90, 4), (65.1, 90, 4)], -16)
    M["ouv_charn_k_platine"] = arriere(poser(et, (0, vb - 11, 0), Z, X)); 
    M["ouv_charn_k_axe"] = arriere(reunir(tour([(0, -4), (9, -4), (9, -2), (7.5, -.2), (5, -.2), (5, 9.7), (8.5, 9.8), (8.5, 25), (5, 25.2), (5, 47.6), (8, 47.7), (8, 49), (6, 51), (0, 51)], (0, vb - 11, 0), Y, 32), *[vis((x, vb + 14, 21), -Z, 8, 14) for x in (-34, 34)]))
    # vérin
    vv = -648.0; K0 = np.array([128, vv, 12.0]); C = np.array([440, vv, -1.4]); K = pivote(K0, np.zeros(2), ANG_K); Lo, Lf = np.linalg.norm(K - C), np.linalg.norm(K0 - C); print(f"vérin de coffre : fermé {Lf:.0f}, déployé {Lo:.0f}, course {Lo - Lf:.0f}"); assert 100 < Lo - Lf < Lf - 90
    for n_, m_ in zip(("corps", "tige", "embouts", "agrafes"), verin(K, C, -1, Lo - Lf)): M["ouv_verin_k_" + n_] = arriere(m_)
    k1, k2 = rotule(K0, -Y, Z, 13); c1, c2_ = rotule(C, -Y, -Z, 15); M["ouv_rotules_k"] = reunir(ouvre_coffre(k1), ouvre_coffre(k2), arriere(c1), arriere(c2_))
    # serrure (gueule vers le bas, coffre fermé) et gâche
    O = np.array([527.0, 0, -372.0]); e = .86; ex, ey = -Y, -Z; pene, cliquet, axes, res, tirant = mecanisme(e); au = lambda m_, z=0: poser(m_, O + X * z, ex, ey)
    c = arrondi([(-66, 16, 7), (-66, -22, 7), (-47, -34, 8), (-42, -72, 8), (42, -72, 8), (47, -34, 8), (66, -22, 7), (66, 16, 7), (46, 30, 8), (40, 40, 6), (13, 40, 5), (7, 32, 7), (7, -12, 6.9), (-7, -12, 6.9), (-7, 32, 7), (-13, 40, 5), (-40, 40, 6), (-46, 30, 8)])
    M["ouv_serrure_k_platine"] = ouvre_coffre(au(plaque(c, [cercle(-55, -3, 4.5), cercle(55, -3, 4.5), cercle(0, -62, 4)], 2.5, .4, z0=-2.5))); M["ouv_serrure_k_pene"] = ouvre_coffre(au(pene)); M["ouv_serrure_k_cliquet"] = ouvre_coffre(reunir(au(cliquet), au(axes))); M["ouv_serrure_k_ressorts"] = ouvre_coffre(au(res))
    co, br = connecteur(24, 13, 20, 4); bt = [plaque(arrondi([(-45, 34, 9), (-45, -34, 9), (-38, -92, 10), (38, -92, 10), (45, -34, 9), (45, 34, 9), (12, 34, 5), (10, -16, 9), (-10, -16, 9), (-12, 34, 5)]), [], 20, 3, 4, z0=-23), plaque(arrondi([(-36, -28, 7), (-31, -84, 8), (31, -84, 8), (36, -28, 7)]), [], 12, 3, 4, z0=-32)]
    bt += [tour([(0, 0), (12, 0), (14, 2), (14, 44), (12, 46), (0, 46)], (-23, -70, -30), X, 36), poser(co, (0, -88, -13), -X, Z)] + [plaque(rect(x, -44, 2, 26, .9), ep=3, b=.4, z0=-34.5) for x in (-20, -10, 0, 10, 20)] + [plaque(rect(s_ * 41, y, 7, 9, 2), ep=9, b=.8, z0=-9) for s_ in (-1, 1) for y in (22, -58)]
    M["ouv_serrure_k_boitier"] = ouvre_coffre(au(reunir(*bt))); M["ouv_serrure_k_broches"] = ouvre_coffre(au(poser(br, (0, -88, -13), -X, Z)))
    M["ouv_serrure_k_vis"] = ouvre_coffre(reunir(*[vis(O - ex * s_ * 55 + ey * -3 , X, 6, 14) for s_ in (-1, 1)]))
    xg = O[0] + 3.2; zs = -404.0; U = arrondie([[xg - 14, 0, zs + 2], [xg - 14, 0, O[2]], [xg + 14, 0, O[2]], [xg + 14, 0, zs + 2]], 9, 9)
    M["ouv_gache_k"] = arriere(reunir(bien(tube(U, 4.2, 20)), (plaque(arrondi([(-19, -48, 9), (19, -48, 9), (23, 0, 12), (19, 48, 9), (-19, 48, 9), (-23, 0, 12)]), [oblong(0, -32, 14, 9), oblong(0, 32, 14, 9)], 3, .5)[0] + [xg, 0, zs], plaque(arrondi([(-19, -48, 9), (19, -48, 9), (23, 0, 12), (19, 48, 9), (-19, 48, 9), (-23, 0, 12)]), [oblong(0, -32, 14, 9), oblong(0, 32, 14, 9)], 3, .5)[1]), *[tour([(4, 0), (8, 0), (6, 2.2), (4.6, 4.5), (4, 4.5)], (x, 0, zs + 2.9), Z, 28) for x in (xg - 14, xg + 14)]))
    M["ouv_gache_k_vis"] = arriere(reunir(*[vis((xg, v, zs + 3), Z, 8, 14) for v in (-32, 32)]))
    fig = lambda m_: m_; pf, cf, axf, rf, _ = mecanisme(e, 0); ce, de, kk = O + [0, 0, 12], np.array([330., -600, 770]), 2.1; rec = lambda m_: (m_[0] - POSE_K, m_[1])
    agrandi("ouv_detail_k_platine", ["ouv_serrure_k_platine", "ouv_serrure_k_vis"], ferme_coffre, ce, de, kk)
    agrandi("ouv_detail_k_pene", [au(pf)], fig, ce, de, kk); agrandi("ouv_detail_k_cliquet", [au(cf), au(axf)], fig, ce, de, kk); agrandi("ouv_detail_k_ressorts", [au(rf)], fig, ce, de, kk); agrandi("ouv_detail_k_gache", ["ouv_gache_k", "ouv_gache_k_vis"], rec, ce, de, kk)
    seuil = plaque(arrondi([(490, 95), (490, -400, 20), (540, -400, 14), (551, -150, 60), (551, 95)][::-1]), [oblong(xg, -32, 16, 10), oblong(xg, 32, 16, 10), cercle(515, -330, 5)], 1.5, .3, z0=zs - 1.6)
    fac = plaque(arrondi([(95, -404.5), (-400, -404.5, 14), (-420, -500, 14), (95, -520)][::-1]), [oblong(v, -466, 70, 26) for v in (30, -90, -210, -320)], 1.5, .3); M["ouv_seuil"] = arriere(reunir(seuil, poser(fac, (489, 0, 0), Y, Z)))
    int_ = plaque(arrondi([(95, -190), (95, -432), (-300, -425, 25), (-330, -210, 40), (-270, -190, 25)][::-1]), [arrondi([(-50, -425.0 + 4), (50, -421), (50, -270, 10), (-50, -270, 10)], 4), rect(-180, -300, 120, 120, 24), rect(0, -238, 90, 40, 14)], 1.2, .3)
    M["ouv_coffre_int"] = ouvre_coffre(reunir(poser(int_, (O[0] - 3.8, 0, 0), Y, Z), plaque(arrondi([(O[0] - 3.8, 95), (O[0] - 3.8, -290, 12), (569, -290, 12), (583, -120, 60), (584, 95)][::-1]), [rect(554, -190, 34, 90, 12)], 1.2, .3, z0=-432)))
    # commande d'ouverture (contacteur) au-dessus de la plaque
    Q = np.array([588.5, 0, -258.0]); n_ = np.array([1, 0, -.05]); pc = lambda m_: ouvre_coffre(poser(m_, Q, Y, np.cross(n_, Y)))
    M["ouv_commande"] = pc(reunir(plaque(rect(0, 0, 148, 44, 13), [rect(0, 2, 104, 22, 9)], 9, 3, 4), plaque(rect(0, 1, 118, 32, 10), ep=16, b=1, z0=-14), *[plaque(arrondi([(s_ * 58, -7, 1), (s_ * 67, -7, 1), (s_ * 67, 7, 1), (s_ * 58, 7, 1)][::s_]), ep=5, b=1.2, z0=-9) for s_ in (-1, 1)], poser(connecteur(20, 13, 18, 2)[0], (20, 0, -12), X, -Y)))
    M["ouv_commande_touche"] = pc(plaque(rect(0, 2, 101, 19, 8), [], 5, 2.4, 4, z0=1.5)); M["ouv_butee_k"] = arriere(butee((515, -330, zs), Z)); M["ouv_butee_k_vis"] = arriere(butee_vis((515, -330, zs), Z))


if __name__ == "__main__":
    avant(); coffre()
    COUL = {}; sortie(M, "ouvrants_formes.scad", "ouvrants_formes.py", COUL); print({k: len(v[1]) for k, v in M.items()}, sum(len(v[1]) for v in M.values()))
