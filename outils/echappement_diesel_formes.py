#!/usr/bin/env python3
"""Pièces de la vue « echappement_diesel » : écrit scad/echappement_diesel_formes.scad, un polyèdre par morceau.

    python3 outils/echappement_diesel_formes.py [--quoi]

Repère véhicule : x vers l'avant, y vers la gauche, z vers le haut ; origine au centre de la sortie de turbine.
Module catalyseur d'oxydation + filtre à particules vertical (axe z) contre la face arrière du moteur (x = XM), puis ligne
sous plancher vers l'arrière (-x) à z = ZL ; tubes droits raccourcis. Outils communs : echappement_outils.py ; `pot` et
`silencieux` viennent de echappement_formes.py (vue essence), sans la modifier."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import echappement_formes as E
from echappement_outils import *
from maillage import scad_module
ICI = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); M = E.M
R, EP, ZL, XM, EC = 30.0, 1.5, -500.0, 82.0, 54.0
unit = lambda v: np.asarray(v, float) / np.linalg.norm(v)
bas = lambda m: (np.c_[-m[0][:, 2], m[0][:, 1], m[0][:, 0]], m[1])           # pièce dessinée sur l'axe x -> axe z ; la fenêtre regarde l'arrière gauche
dirm = lambda g, up=0.0: unit([-np.sin(rad(g)), np.cos(rad(g)), up])         # direction radiale du module : 0 = gauche, 90 = arrière
dec = lambda m, d: (m[0] + np.asarray(d, float), m[1])
cale = lambda *p: tour(p, 40)
# sondes : (point sur l'axe, direction, rayon de l'enveloppe)
LAMBDA = (np.array([0, 0, -45.0]), dirm(22, .22), 32.0)
T = [(np.array([0, 0, -45.0]), dirm(104, .15), 32.0), (np.array([0, 0, -213.0]), dirm(62), 70.0), (np.array([0, 0, -372.0]), dirm(27), 70.0)]
NOX = [(np.array([-96.0, 0, ZL]), unit([0, .5, .87]), R), (np.array([-872.0, 0, ZL]), unit([0, .5, .87]), R)]
DP = [(-213.0, -13.5), (-372.0, -32.0)]
CAPT = np.array([35.0, 122.0, -70.0])


_s = soudure
def soudure(c, axe, a, b=None, r=1.5, n=30, e=2.0, haut=Z): return _s(c, axe, a, b, r, n, e, haut)
def bossage(s, r, e, h=14, prof=4):
    """bossage soudé : siège à prof - h au-dessus de l'enveloppe"""
    o, d, rt = s; b = o + d * (rt - prof); return reunir(selon(cale((r, 0), (r + e, 0), (r + e - .5, h * .65), (r + e - 1.9, h), (r, h)), b, d), soudure(o + d * (rt + 1.6), d, r + e + .1, r=1.4))


# ------------------------------------------------------------------ module catalyseur d'oxydation + filtre à particules
def levre(z, r, sens):
    """collerette conique tournée, prise dans le collier en V"""
    q = [(r - 1.4, 0), (r + 6.5, 0), (r + 6.5, 1.4), (r + 1.4, 4.6), (r + .1, 9), (r - 1.4, 9)]; return dec(tour([(a, sens * b) for a, b in q], 56), (0, 0, z))
def patte(z, ecart=54):
    c = contour(uni(10, capsule((-ecart, 0), (ecart, 0), 10), disque(-ecart, 0, 13), disque(ecart, 0, 13)), (-75, -20), (75, 20), 1.2)
    P = [dec(yz(plaque(c, [cercle(s * ecart, 0, 4.6, 24) for s in (1, -1)], 3.5, .6), 0), (XM - 3.6, 0, z))]
    return P + [pose(boite(16, 22, 3, 2, .5), (XM - 11, s * 32 - 1.5, z), X, Z) for s in (1, -1)]
def module():
    E.ZL = 0.0; a = 70.0; r2 = 2
    st = profil([(-9, 32, 32, 2), (-62, 32, 32, 2), (-97, a, a, 2), (-103, a, a, 2), *E.bourrelet(-105, a, a, 2), *E.bourrelet(-168, a, a, 2), (-180, a, a, 2), (-187, a, a, 2)], 11)
    c, n, _ = bloc_coupe(a - 6, a - 6, 2, -105, -139, -180, 6.1, 1.0)
    M["doc_corps"] = reunir(bas(reunir(*E.pot("doc", st, (-80, -178), -4, 100, 48))), pose(bride3(32.1, 54, 10, 5.4, 32)[0], (0, 0, -12)), levre(-191.0, a, 1), soudure((0, 0, -13.4), -Z, 32.4), *patte(-142), bossage(LAMBDA, 9.1, 5.4), bossage(T[0], 7.1, 4.4, 12))
    M["doc_fenetre"] = bas(M["doc_fenetre"]); M["doc_monolithe"], M["doc_nappe"] = bas(c), bas(n)
    st = profil([(-202, a, a, 2), (-228, a, a, 2), *E.bourrelet(-230, a, a, 2), *E.bourrelet(-344, a, a, 2), (-388, a, a, 2), (-428, R, R, 2), (-432, R, R, 2)], 11)
    c, n, bo = bloc_coupe(a - 6, a - 6, 2, -230, -290, -354, 5.1, .95, True); Mt = []
    for z, g in DP:
        d = dirm(g); p = np.array([0, 0, z]) + d * (a - 2); C = chemin([p, p + d * 26, p + d * 26 + Z * 40], 14, 10)
        Mt += [tuyau(C, 4, .8, 20, 12, X, (0, 1)), selon(cale((4, 0), (9, 0), (8, 3.5), (5.2, 6), (4, 6)), p + d, d), pose(tour([(3.9, 0), (4.0, 0), (5.0, 1.6), (4.0, 3.6), (3.9, 3.6)], 24), C[-1] - Z * 8)]
    M["fap_corps"] = reunir(bas(reunir(*E.pot("fap", st, (-222, -358), -4, 100, 48))), levre(-193.0, a, -1), *patte(-300), *Mt, bossage(T[1], 7.1, 4.4, 12), bossage(T[2], 7.1, 4.4, 12), bossage(NOX[0], 10.1, 5.4),
                            tuyau(chemin([(0, 0, -430), (0, 0, ZL), (-132, 0, ZL)], 66, 8), R, EP, 44, 40, X, (0, 1)), soudure((0, 0, -430), -Z, R + .4), pose(yz(bride2(R + .1, EC, 9), 0), (-132, 0, ZL)), soudure((-121.8, 0, ZL), X, R + .4))
    M["fap_fenetre"] = bas(M["fap_fenetre"])
    for k, m in (("monolithe", c), ("nappe", n), ("bouchons", bo)): M["fap_" + k] = bas(m)
    M["joint_turbo"] = dec(reunir(bride3(33, 54, 1.8, 5.6, 32, rb=11, marge=6)[0], *[tour([(r, 1.0), (r + 1, .8), (r + 1, 2.0), (r, 2.0)], 56) for r in (35, 37)]), (0, 0, -2))
    M["ecrous_turbo"] = reunir(*[selon(ecrou(10), (*p, -12.05), -Z) for p in bride3(32.1, 54, 10, 5.4, 32)[1]])


def arc(q, a0, a1, n):
    """section fermée (r, z) balayée de a0 à a1 degrés autour de z"""
    q = np.asarray(q, float); t = rad(np.linspace(a0, a1, n + 1)); G = np.stack([np.outer(np.cos(t), q[:, 0]), np.outer(np.sin(t), q[:, 0]), np.tile(q[:, 1], (n + 1, 1))], -1); m = len(q)
    F = trianguler([q if aire(q) > 0 else q[::-1]]); F = F if aire(q) > 0 else m - 1 - F
    P = G.reshape(-1, 3); T_ = nappe(G); v = np.cross(P[T_[:, 1]] - P[T_[:, 0]], P[T_[:, 2]] - P[T_[:, 0]]); f1 = F; e = n * m
    a = {(i, j) for t_ in T_ for i, j in zip(t_, np.roll(t_, -1))}; i, j = F[0][0], F[0][1]                       # sens des bouts accordé à la nappe
    b = [(x, y) for t_ in F for x, y in zip(t_, np.roll(t_, -1)) if abs(x - y) in (1, m - 1)]; s = any((x, y) in a for x, y in b)
    return dehors((P, np.vstack([T_, F[:, ::-1] if s else F, (F if s else F[:, ::-1]) + e])))
def collier_v(r, z, g, jeu=9):
    """collier à profil en V de rayon de collerette r, vis à tête en T orientée vers l'angle g du module ; axe z"""
    q = [(r - 3.6, -6.2), (r - 2.8, -7.0), (r + 1.2, -4.6), (r + 1.2, 4.6), (r - 2.8, 7.0), (r - 3.6, 6.2), (r + .15, 3.8), (r + .15, -3.8)]; w = np.degrees(jeu / r); B = [arc(q, w + 1, 178.5, 44), arc(q, 181.5, 359 - w, 44)]
    k = r + 1.2; b = [(k, -9), (k + 1.2, -9), (k + 1.2, 9), (k, 9)]; B.append(arc(b, w * .9, 360 - w * .9, 80))                   # feuillard qui réunit les deux demi-colliers
    e = k + 9; V = []
    for s in (1, -1):                                            # boucles du feuillard autour des tourillons
        B.append(pose(reunir(bague(4.6, 5.9, 18, .2, 24)), (e - 1.5, s * (jeu + 4.4), -9))); B.append(pose(boite(9, 1.3, 18, .3, .1), (e - 6, s * (jeu + .9), -9)))
        V.append(pose(tour([(0, -10.5), (4, -10.5), (4.5, -10), (4.5, 10), (4, 10.5), (0, 10.5)], 24), (e - 1.5, s * (jeu + 4.4), 0)))
    V += [selon(tour([(0, -13), (5.5, -13), (5.5, -9.5), (2.95, -9.5)] + filets(2.95, -9, 26, 1.6) + [(2.4, 27), (0, 27)], 18), (e - 1.5, 0, 0), Y), selon(ecrou(6, 10, 7), (e - 1.5, jeu + 8.9, 0), Y)]
    d = dirm(g); f = lambda m: pose(m, (0, 0, z), d, np.cross(Z, d)); return f(reunir(*B)), f(reunir(*V))


# ------------------------------------------------------------------ sondes et capteurs
def prise(f, d, l=15, h=11): return selon(reunir(boite(l, h, 22, 2.4, .7, 0), boite(l + 3, h + 3, 4, 2.6, .6, 3), boite(l - 3, h - 3, 7, 1.6, .4, 22, trous=[cercle(q, 0, 1.1, 10) for q in (-2.8, 2.8)]), boite(6, 2.6, 14, .8, .4, 7, 0, h / 2)), f - np.asarray(d) * 2, d)
def tige_souple(pts, r, rc=22, n=12):
    C = chemin(pts, rc, 12); return C, tube(C, r, n)
def sondes():
    o, d, rt = LAMBDA; b = o + d * (rt + 12); c, _, n = sonde([(0, 0, 52), (0, 0, 88), (0, 34, 118), (30, 120, 122)]); M["sonde_lambda"] = selon(reunir(c, tour([(9.2, -2), (12, -2), (12.4, -1), (12, 0), (9.2, 0)], 36)), b, d); M["sonde_lambda_cable"] = selon(n, b, d)
    fin = [[(0, 26, 92), (10, 96, 108)], [(26, 18, 88), (86, 20, 92)], [(-26, 18, 88), (-80, 20, 92)]]
    for k, (o, d, rt) in enumerate(T):
        b = o + d * (rt + 9.6); L = 33 if k else 26
        corps = [tour([(0, -L), (1.6, -L), (2.3, -L + .8), (2.3, -11), (3.4, -10.6)] + filets(6.9, -10, -.5, 1.5) + [(6.9, 0), (9.8, 0), (9.8, 1.3), (0, 1.3)], 28), hexa(17, 7.5, 1.2), tour([(0, 8.4), (5.6, 8.4), (5.6, 10.5), (4.2, 12), (4.2, 27), (3.4, 28.2), (3.4, 30), (4.4, 30.8), (4.4, 40), (3.3, 41), (0, 41)], 28)]
        M[f"sonde_temp_{k + 1}"] = selon(reunir(*corps), b, d); C, t = tige_souple([(0, 0, 40.8), (0, 0, 70)] + fin[k], 2.3, 14); M[f"sonde_temp_{k + 1}_cable"] = selon(reunir(t, tour([(0, 40.9), (3.6, 40.9), (3.6, 46), (2.3, 50), (0, 50)], 20), prise(C[-1], unit(C[-1] - C[-2]))), b, d)
    # capteurs NOx : sonde M20, câble, boîtier électronique à deux oreilles et prise
    for nom, (o, d, rt), bt in (("amont", NOX[0], (-255.0, 130.0, -385.0)), ("aval", NOX[1], (-1022.0, 130.0, -392.0))):
        c, _, _ = sonde([(0, 0, 52), (0, 0, 80), (0, 30, 110), (10, 90, 112)]); b = o + d * (rt + 12.2); c = reunir(c, tour([(9.2, -2), (12, -2), (12.4, -1), (12, 0), (9.2, 0)], 36)); M[f"nox_{nom}"] = selon((c[0] * 1.1, c[1]), b, d)
        bt = np.array(bt); e = bt + X * 33; p = b + d * 46.6; C, t = tige_souple([p, p + d * 40, e + X * 26, e - X * 2], 3.2, 16, 14)
        cal = [boite(62, 42, 15, 4, 1.4, -7.5), boite(56, 36, 3, 3, 1, 7), *[boite(44, 1.6, 1.4, .6, .3, 9.7, 0, y) for y in (-12, -6, 0, 6, 12)]]
        cal += [plaque(contour(uni(5, disque(sx * 20, s * 28, 8), cadre(sx * 20, s * 18, 15, 12, 2)), (sx * 20 - 13, s * 28 - 20), (sx * 20 + 13, s * 28 + 20), 1), [cercle(sx * 20, s * 28, 3.4, 18)], 4, .6, -7.5) for sx, s in ((1, 1), (-1, -1))]
        M[f"nox_{nom}_boitier"] = reunir(t, selon(tour([(0, 0), (7.6, 0), (7.6, 4), (6, 6), (6.6, 7), (5, 9), (5.6, 10), (3.2, 14), (0, 14)], 26), p - d * .3, d), dec(reunir(*cal), bt), selon(tour([(0, 0), (6.4, 0), (6.4, 5), (4.6, 7), (4.6, 12), (0, 12)], 24), bt + X * 30, X),
                                          selon(reunir(boite(26, 12, 16, 2.4, .7, 0), boite(22, 9, 5, 1.6, .5, 16, trous=[cercle(q, 0, 1.2, 10) for q in (-7, -2.4, 2.4, 7)])), bt - X * 30, -X))


def capteur():
    """boîtier et patte repris de la vue essence, flexibles recalculés entre les prises du filtre et les embouts"""
    E.ZL = -450.0; E.capteur()
    for k in ("capteur", "capteur_patte"): M[k] = dec(M[k], CAPT - E.CAPT)
    D, col = [], []
    for i, (z, g) in enumerate(DP):
        d = dirm(g); b = np.array([0, 0, z]) + d * 94 + Z * 25; h = CAPT + [(-14, 14)[i], 0, -12.5]
        z1 = h[2] - 46; z0 = max(b[2] + 22, z1 - 60); D.append(tuyau(chemin([b, [b[0], b[1], z0], [h[0], h[1], z1], h], 24, 9), 6.4, 2.35, 24, 18, X))
        for p in (b + Z * 4, h - Z * 9): col.append(pose(reunir(bague(6.4, 7.3, 6, .3, 28), pose(boite(5, 4, 6, 1, .4), (0, 8.6, 0))), p))
    M["capteur_durites"] = reunir(*D); M["capteur_colliers"] = reunir(*col)


# ------------------------------------------------------------------ flexible, tube de mélange, SCR
droit = lambda x0, x1: [(x0, 0, ZL), (x1, 0, ZL)]
def joint_plat(x): return pose(yz(reunir(bride2(R + .8, EC, 1.8, 5.6, 10.5, 6), tour([(32.5, .8), (33.5, .6), (33.5, 2.0), (32.5, 2.0)], 56)), 0), (x, 0, ZL))
def flexible():
    a, b = -134.0, -324.0
    L = [pose(yz(bride2(R + .1, EC, 9), 0), (x, 0, ZL)) for x in (a - 9, b)] + [tuyau(droit(a - .5, -174), R, EP, 48, 30, bouts=(1, 0)), tuyau(droit(-284, b + .5), R, EP, 48, 30, bouts=(0, 1)), soudure((a - 10.3, 0, ZL), X, R + .4), soudure((b + 10.3, 0, ZL), X, R + .4)]
    L += [selon(bague(R + .3, 40, 20, 1.6, 60), (x, 0, ZL), -X) for x in (-162, -276)] + [selon(tour([(R + .2, 0), (39, 0), (40.8, 1.2), (39, 2.6), (R + .2, 2.6)], 60), (x, 0, ZL), -X) for x in (-165, -176, -279, -290)]
    M["flexible_corps"] = reunir(*L); n = 13; x = np.linspace(0, 100, 2 * n + 1)
    M["flexible_soufflet"] = selon(tour([(28.5, 0)] + [(33.0 + 1.6 * np.cos(np.pi * k), q) for k, q in enumerate(x)] + [(28.5, 100)], 20), (-179, 0, ZL), -X)
    M["flexible_tresse"] = tresse(-178, -280, 36.4, ZL, 22, 6.6, 200, lambda t: 36.2 + 1.6 * np.sin(np.pi * np.clip(t, 0, 1)) ** .6)


INJ, IND = np.array([-394.0, 0, ZL]), unit([.5, .45, .74]); SF = 62.0; INU = unit(np.cross(Z, IND))           # point visé, axe de l'injecteur, face d'appui
def pale(r0, r1, a, l, inc, ep=1.1):
    """ailette plate, bord d'attaque radial, inclinée de inc degrés sur l'axe x"""
    d, t = np.array([0, np.cos(a), np.sin(a)]), np.array([0, -np.sin(a), np.cos(a)]); v = X * np.cos(rad(inc)) + t * np.sin(rad(inc)); n = np.cross(d, v); Q = np.array([[r0, -l / 2], [r1, -l / 2], [r1, l / 2], [r0, l / 2]])
    return pose(plaque(Q, ep=ep, b=0, z0=-ep / 2), (0, 0, 0), d, v)
def melange():
    E.ZL = ZL; a = 50; st = profil([(-326, R, R, 2), (-398, R, R, 2), (-430, a, a, 2), (-434, a, a, 2), *E.bourrelet(-436, a, a, 2), *E.bourrelet(-486, a, a, 2), (-498, a, a, 2), (-530, R, R, 2), (-572, R, R, 2)], 11)
    d = IND; o = lambda s: INJ + d * s
    M["melange_corps"] = reunir(*E.pot("melange", st, (-428, -508), -34, 102, 46), pose(yz(bride2(R + .1, EC, 9), 0), (-335, 0, ZL)), soudure((-336.4, 0, ZL), X, R + .4), soudure((-532, 0, ZL), X, R + .4),
                                selon(cale((8.2, 0), (12.5, 0), (12.5, 24), (8.2, 24)), o(33), d), soudure(INJ + d * 37.5, unit([.2, .47, .8]), 14.5, 13.2, r=1.7), selon(bride2(8.3, 22, 5, 3.1, 7, 7), o(SF - 5), d))
    P = [selon(cale((r0, 0), (r0 + 1.2, 0), (r0 + 1.2, l), (r0, l)), (x, 0, 0), -X) for r0, x, l in ((46.6, 17, 34), (25, 11, 22))] + [selon(tour([(0, 0), (3, 1), (4.5, 5), (4.5, 17), (3, 21), (0, 22)], 20), (11, 0, 0), -X)]
    P += [pale(4, 25.4, 2 * np.pi * k / 10, 18, 38) for k in range(10)] + [pale(25.8, 47, 2 * np.pi * k / 18, 22, -40) for k in range(18)]
    M["melangeur"] = dec(reunir(*P), (-466, 0, ZL))
def injecteur():
    o, d = INJ + IND * SF, IND; f = lambda m: selon(m, o, d); L = lambda *q: tour(q, 36)
    fins = [q for z in (9.5, 13.5, 17.5, 21.5, 25.5) for q in ((9.0, z), (14.0, z + .15), (14.0, z + 1.35), (9.0, z + 1.5))]
    M["injecteur"] = f(L((0, -22.6), (2.6, -22.6), (4.6, -21.6), (5.2, -20), (6.8, -18), (6.8, 1.6), (15, 1.6), (15, 4), (9.0, 5.2), *fins, (9.0, 30), (10.6, 30.6), (10.6, 33), (0, 33)))
    b = np.array([0, 11, 40.0]); w = unit([0, .8, .6])
    M["injecteur_tete"] = f(reunir(L((0, 33), (11.4, 33), (11.4, 46), (10, 49), (0, 49.6)), tour([(0, 49), (4, 49), (4, 52), (3, 53), (0, 53)], 20), selon(reunir(boite(17, 12, 17, 2.4, .7, -5), boite(13, 8.4, 3, 1.6, .4, 12, trous=[cercle(q, 0, 1.1, 10) for q in (-3, 3)]), boite(6, 2.4, 10, .8, .4, 0, 0, 6.6)), b, w),
                                 selon(tour([(0, -2), (5.6, -2), (5.6, 4), (4, 5.5), (4, 12), (4.9, 12.8), (4, 14.4), (4, 22), (3.2, 23), (0, 23)], 26), (10, 0, 41), X)))
    M["injecteur_bride"] = f(reunir(bride2(9.6, 22, 3, 3.2, 7, 6.5))); M["injecteur_bride"] = dec(M["injecteur_bride"], d * 5.3)
    M["injecteur_vis"] = f(reunir(*[dec(vis(6, 13.2, filet=9), (s * 22, 0, 8.35)) for s in (1, -1)])); M["injecteur_joint"] = f(tour([(7.2, .05), (14.4, .05), (14.4, 1.5), (7.2, 1.5)], 40))
def scr():
    a, b, e = 84, 64, 2.2; E.ZL = ZL
    st = profil([(-545, R + 2.2, R + 2.2, 2), (-577, R + 2.2, R + 2.2, 2), (-583, R + .1, R + .1, 2), (-590, R, R, 2), (-632, a, b, e), *E.bourrelet(-640, a, b, e), *E.bourrelet(-782, a, b, e), (-798, a, b, e), (-842, R, R, 2), (-918, R, R, 2)], 11)
    c, n, _ = bloc_coupe(a - 6, b - 6, e, -642, -694, -752, 6.4, 1.1); c2, n2, _ = bloc_coupe(a - 6, b - 6, e, -762, -771, -792, 6.4, 1.1); h = np.array([0, 0, ZL])
    M["scr_corps"] = reunir(*E.pot("scr", st, (-622, -812), -4, 104, 50), soudure((-592, 0, ZL), X, R + .4), soudure((-843, 0, ZL), X, R + .4), bossage(NOX[1], 10.1, 5.4)); M["scr_monolithe"], M["scr_asc"], M["scr_nappe"] = dec(c, h), dec(c2, h), dec(reunir(n, n2), h)


# ------------------------------------------------------------------ silencieux arrière, colliers, suspentes, visserie
XS, YS0, YS1, DS = -1100.0, -112.0, -440.0, 45.0
SUSP = [((-966, 0), R, 1), ((XS + 12, -185), 72, 1), ((XS + 12, -385), 72, -1)]
def arriere():
    a, b, e = 105, 72, 2.5; C0 = lambda s: np.array([XS, -s, ZL]); d = DS
    tr = [cercle(-s * d, 0, R + .1, 40) for s in (1, -1)] + [cercle(x, y, 7, 18) for x in (-24, 0, 24) for y in (46, -46)] + [cercle(0, 0, 8, 18)]
    L = E.silencieux("silencieux", C0, a, b, e, -YS0, -YS1, (-YS0 + 20, -YS1 - 20), -10, 118, [(212, tr), (340, tr)])
    C = np.vstack([[(-895, 0, ZL), (-920, 0, ZL), (-928, 0, ZL)], chemin([(-930, 0, ZL), (XS + d, 0, ZL), (XS + d, -124, ZL)], 68, 8)]); rr = np.r_[R + 2.2, R + 2.2, R + .2, np.full(len(C) - 3, R)]
    ys, xs = -520.0, XS - d - 86; so = chemin([(XS - d, YS1 + 12, ZL), (XS - d, ys, ZL), (xs, ys, ZL)], 66, 6)
    M["silencieux_corps"] = reunir(*L, tuyau(C, rond(rr), 1.6, 36, 30, bouts=(1, 0)), tuyau(so, R, EP, 36, 24, bouts=(0, 1)), soudure((XS + d, YS0 + 9, ZL), Y, R + .8, r=1.8), soudure((XS - d, YS1 - 9, ZL), -Y, R + .8, r=1.8), *[E.crochet(p, ZL + h, s) for p, h, s in SUSP])
    M["silencieux_tubes"] = reunir(perfore((XS + d, -124, ZL), -Y, R - .1, 228, 1.2, 12, .31), perfore((XS - d, YS1 + 12, ZL), Y, R - .1, 228, 1.2, 12, .31))
    st = np.array([(xs + 18, 31.2, 31.2, 2), (xs + 6, 31.2, 31.2, 2), (xs - 8, 36, 34, 2.1), (xs - 22, 43, 37, 2.2), (xs - 40, 47, 39, 2.3), (xs - 88, 49, 40.5, 2.3), (xs - 93, 48.6, 40.1, 2.3), (xs - 95, 47, 38.5, 2.3)])
    inn = np.array([(xs - 95, 47, 38.5, 2.3), (xs - 93, 45, 36.5, 2.3), (xs - 82, 43.8, 35.3, 2.3), (xs - 40, 42, 34, 2.3), (xs - 22, 39, 33.5, 2.2), (xs + 1, 30.2, 30.2, 2)]); f = lambda q: np.c_[q[:, 0], 0 * q[:, 0] + ys, 0 * q[:, 0] + ZL]; t = np.arange(60) * 2 * np.pi / 60
    G = np.vstack([anneaux(f(st), st[:, 1:], t), anneaux(f(inn), inn[:, 1:], t)]); F = nappe(np.vstack([G, G[:1]])); F = np.where(F >= len(G) * 60, F - len(G) * 60, F); M["embout"] = reunir(dehors((G.reshape(-1, 3), F)), selon(vis(6, 9), (xs + 12, ys, ZL - 31.4), -Z))
def accessoires():
    for nom, x in (("collier_1", -561), ("collier_2", -907)):
        for m, k in zip(collier(R + 2.3, 32), ("bande", "vis")): i = 60; M[f"{nom}_{k}"] = pose(m, (x, 0, ZL), (0, np.cos(rad(i)), np.sin(rad(i))), (0, -np.sin(rad(i)), np.cos(rad(i))))
    for k, (p, h, s) in enumerate(SUSP): M[f"suspente_{k + 1}"] = pose(suspente(), (p[0], p[1] + s * 23.6, ZL + h + 38.6), X, Z)
    M["collier_v_fap"], M["collier_v_fap_vis"] = collier_v(76.5, -192, 28)
    M["joint_flexible"], M["joint_melange"] = joint_plat(-134), joint_plat(-326)
    M["vis_2"], M["ecrous_2"] = E.boulons(-123, -143, EC, ZL); M["vis_3"], M["ecrous_3"] = E.boulons(-315, -335, EC, ZL)
    for nom, z in (("vis_doc", -142), ("vis_fap", -300)): M[nom] = reunir(*[selon(vis(8, 24, filet=16), (XM - 3.65, s * 54, z), -X) for s in (1, -1)])


# ------------------------------------------------------------------ AdBlue : réservoir, goulotte, module, conduite
TK = np.array([-1250.0, 330.0, -470.0]); COL = np.array([-84.0, 34.0]); HC = 196.0            # centre du fond, col de remplissage, hauteur du col
def reservoir():
    n = 104
    def anneau(a, b, e):                                         # points serrés là où le contour tourne
        p = ovale(a, b, e, np.linspace(0, 2 * np.pi, 4001)); q = np.diff(p, axis=0); d = np.linalg.norm(q, axis=1); g = np.unwrap(np.arctan2(q[:, 1], q[:, 0])); w = d / d.sum() + 1.6 * np.abs(np.gradient(g)) / (2 * np.pi)
        c = np.r_[0, np.cumsum(w)]; u = np.arange(n) / n * c[-1]; return np.stack([np.interp(u, c, p[:, i]) for i in (0, 1)], 1)
    A = [(0, 0, 0, 55, 55, 2), (0, 0, 0, 72, 72, 2), (0, 0, 0, 112, 90, 2.6), (0, 0, 0, 142, 98, 3.4), (4, 0, 0, 152, 106, 3.8), (12, 0, 0, 159, 112, 4), (24, 0, 0, 162, 114, 4), (52, 0, 0, 162, 114, 4), (82, 0, 0, 160, 113, 4), (112, -1, 0, 157, 111, 4), (134, -2, 0, 153, 107, 3.9), (148, -4, 0, 146, 101, 3.7), (157, -7, 1, 134, 90, 3.4),
         (162, -14, 4, 112, 74, 3), (165, -32, 12, 82, 56, 2.6), (167, -56, 22, 52, 40, 2.2), (169, *COL, 32, 30, 2), (173, *COL, 24, 24, 2), (182, *COL, 22.5, 22.5, 2), (HC, *COL, 22.5, 22.5, 2)]
    G = np.array([np.c_[anneau(a, b, e) + [cx, cy], np.full(n, z)] for z, cx, cy, a, b, e in A]); x, y, z = G[..., 0], G[..., 1], G[..., 2]
    # gorges de sangle et cuvettes latérales : plastique soufflé, jamais plan
    k = np.clip((z - 2) / 20, 0, 1) * np.clip((152 - z) / 30, 0, 1); s = 5.0 * k * sum(np.exp(-((x - q) / 9.0) ** 4) for q in (-46, 74)); c = np.array([0, 0, 80.0]); d = c - G; d[..., 0] = 0; d /= np.maximum(np.linalg.norm(d, axis=-1, keepdims=True), 1); G = G + d * s[..., None]
    u = np.clip(1 - ((z - 74) / 46) ** 2, 0, 1) * np.exp(-((x - 14) / 34.0) ** 4) * (np.abs(y) > 90); G[..., 1] -= np.sign(y) * 9 * u
    N = np.cross(np.roll(G, -1, 1) - np.roll(G, 1, 1), np.gradient(G, axis=0)); N /= np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-9); I = G - 2.6 * N; I[0, :, 2] = 2.6; I[0, :, :2] = G[0, :, :2]; I[-1, :, 2] = HC; I[1, :, :2] = G[1, :, :2]; I[1, :, 2] = 2.6
    f0 = G[0].copy(); f0[:, 2] = 2.0; W = np.vstack([f0[None], G, I[-1:], I[-1:] - [0, 0, 6]]); m = len(W); k = m * n; j = np.arange(n); j2 = (j + 1) % n
    corps = dehors((np.vstack([W.reshape(-1, 3), f0.mean(0), W[-1].mean(0)]), np.vstack([nappe(W), np.c_[np.full(n, k), j, j2], np.c_[np.full(n, k + 1), k - n + j2, k - n + j]])))
    pat = [dec(plaque(contour(uni(8, disque(sx * 178, sy * 58, 12), cadre(sx * 163, sy * 58, 22, 34, 4)), (sx * 170 - 30, sy * 58 - 25), (sx * 170 + 30, sy * 58 + 25), 1.2), [cercle(sx * 180, sy * 58, 5, 22)], 5, 1), (0, 0, 40)) for sx in (1, -1) for sy in (1, -1)]
    M["reservoir"] = dec(reunir(corps, *pat), TK)
    # goulotte : manchon, tuyau annelé, tête et mise à l'air
    b = TK + [*COL, HC - 14]; h = b + [-30, 40, 176]; w = unit([-.25, .5, .83]); P = [b, b + Z * 52, h - w * 46, h]; C = chemin(P, 60, 5); l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; L = l[-1]; q = np.unique(np.r_[np.linspace(0, 40, 3), np.linspace(40, L - 40, 45), np.linspace(L - 40, L, 3)]); Q = np.stack([np.interp(q, l, C[:, i]) for i in range(3)], 1)
    k = np.arange(len(q)); r = np.where((q > 40) & (q < L - 40), 24.9 + .9 * np.cos(np.pi * k), 24.9); M["goulotte"] = reunir(tuyau(Q, r, 2.2, 28, 14, X), pose(bague(25.0, 26.4, 9, .4, 40), b + Z * 3),
        selon(cale((22, -6), (27, -6), (29, 0), (33, 10), (33, 24), (30.6, 24), (30.6, 12), (22, 2)), h, w), selon(plaque(contour(uni(8, disque(0, 0, 38), capsule((-46, 0), (46, 0), 9)), (-60, -44), (60, 44), 1.4), [cercle(0, 0, 32.8, 48), cercle(46, 0, 3.4, 16), cercle(-46, 0, 3.4, 16)], 3, .6), h + w * 15, w))
    lat = unit(np.cross(w, X)); ev = chemin([TK + [-20, -30, 158], TK + [-20, -30, 200], h - w * 12 - lat * 54 + [0, 0, -34], h - w * 2 - lat * 33], 22, 9); M["goulotte_event"] = reunir(tube(ev, 4.6, 14), pose(cale((4.4, 0), (9, 0), (8, 5), (6, 12), (4.4, 12)), ev[0] + [0, 0, 2]))
    cr = lambda n_, r0, dr, z: np.c_[(r0 + dr * np.cos(np.arange(4 * n_) * np.pi / 2 + .8)) * np.cos(np.arange(4 * n_) * np.pi / 2 / n_), (r0 + dr * np.cos(np.arange(4 * n_) * np.pi / 2 + .8)) * np.sin(np.arange(4 * n_) * np.pi / 2 / n_)]
    M["bouchon"] = selon(reunir(plaque(cr(24, 34, .9, 0), ep=11, b=1.4, z0=0), tour([(0, 10.5), (31, 10.5), (29, 13), (18, 14), (0, 14)], 48), plaque(contour(uni(4, capsule((-23, 0), (23, 0), 5)), (-34, -10), (34, 10), .9), ep=11, b=1.6, z0=13), tour([(0, -16), (18, -16), (19.6, -14), (19.6, 0), (0, 0)], 36)), h + w * 24.3, w)


ZN = -21.0                                                       # axe de l'embout de départ, sous le fond
def module_adblue():
    o = TK; L = lambda q, n=48: tour(q, n); g = np.arange(12) * np.pi / 6
    inter = [L([(0, -2), (52, -2), (52, 10), (50, 13), (0, 13)], 64)] + [pose(plaque(cercle(0, 0, 4.6, 14), ep=h, b=1.0, z0=12), (46 * np.cos(a), 46 * np.sin(a), 0)) for k, a in enumerate(np.arange(20) * np.pi / 10) for h in ((24, 34)[k % 2],)]
    inter += [dec(L([(0, 12), (24, 12), (24, 62), (22.5, 66), (19, 67.5), (16, 70), (0, 70)]), (-10, 6, 0)), *[pose(boite(3, 9, 48, 1, .4, 12), (-10 + 25.5 * np.cos(a), 6 + 25.5 * np.sin(a), 0), (np.sin(a), -np.cos(a), 0), (np.cos(a), np.sin(a), 0)) for a in g[::2]], dec(L([(9.5, 12), (12, 12), (12, 88), (9.5, 88)], 32), (30, -14, 0)), dec(boite(20, 14, 26, 2.5, .8, 12), (24, 22, 0))]
    M["module_interieur"] = dec(reunir(*inter), o)
    # semelle vissée sous le réservoir, boîtier de pompe, prise et embout de départ
    ann = plaque(cercle(0, 0, 70, 72), [cercle(0, 0, 52.2, 60)] + [cercle(64 * np.cos(a + .26), 64 * np.sin(a + .26), 3.3, 14) for a in g[::2]], 5, 1, -7.2)
    dessous = [L([(0, -9), (56, -9), (56, -2), (0, -2)], 64), L([(0, -34), (30, -34), (33, -31), (33, -8.8), (0, -8.8)]), *[pose(boite(2.4, 20, 6, .8, .3, -14.5), (43 * np.cos(a), 43 * np.sin(a), 0), (np.sin(a), -np.cos(a), 0), (np.cos(a), np.sin(a), 0)) for a in g],
               selon(reunir(boite(30, 15, 24, 3, .8, 0), boite(26, 11, 5, 2, .5, 24, trous=[cercle(q, r, 1.3, 10) for q in (-8, -2.7, 2.7, 8) for r in (0,)])), (0, 28, ZN), Y), selon(tour([(0, 28), (7.5, 28), (7.5, 46), (6, 48), (4, 48), (4, 62), (4.9, 62.8), (4, 64.4), (4, 76), (3.2, 77), (0, 77)], 28), (0, 0, ZN), X)]
    M["module_semelle"] = dec(reunir(ann, *dessous), o); M["module_vis"] = dec(reunir(*[pose(vis(6, 9, filet=6), (64 * np.cos(a + .26), 64 * np.sin(a + .26), -7.25), X, -Y) for a in g[::2]]), o); M["module_joint"] = dec(tour([(55.8, -2.1), (61, -2.1), (61, -.05), (55.8, -.05)], 64), o)


def conduite():
    A = INJ + IND * (SF + 41) + INU * 22; Bx = A + INU * (132 - A[1]) / INU[1]; B = TK + [66, 0, ZN]; C = chemin([A + INU * 26, Bx, (Bx[0] - 120, 132, B[2]), (-1036, 132, B[2]), (-1036, B[1], B[2]), B + X * 28], [30, 60, 44, 44], 6)
    l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; n = int(l[-1] / 3.4); q = np.linspace(0, l[-1], n); Q = np.stack([np.interp(q, l, C[:, i]) for i in range(3)], 1); M["conduite_gaine"] = tube(Q, 6.0 + .75 * np.cos(np.arange(n) * np.pi), 9)
    rac = lambda: reunir(tour([(4.1, 0), (7.6, 0), (7.6, 9), (9, 10), (9, 17), (7.4, 19), (7.4, 28), (4.1, 28)], 28), boite(20, 8, 5, 2, .6, 10.5, trous=[cercle(0, 0, 3.9, 20)]))
    p2 = lambda o, w, s: reunir(tube(chemin([o + w * 24, o + w * 27 + Z * 17 * s, o + w * 48 + Z * 28 * s], 8, 15), 1.9, 10), prise(o + w * 48 + Z * 28 * s, unit([w[0], w[1], .4 * s]), 12, 9))
    M["conduite_raccords"] = reunir(selon(rac(), A - INU, INU), selon(rac(), B - X * 1, X), p2(A, INU, 1), p2(B, X, -1))
    M["conduite_agrafes"] = reunir(*[pose(reunir(plaque(np.vstack([cercle(0, 0, 10, 24)]), [cercle(0, 0, 6.9, 20)], 12, .6, -6), pose(tour([(0, 0), (3, 0), (3, 6), (6.5, 8), (3, 13), (0, 14)], 18), (0, 8.5, 0), X, -Z)), (x, 132, B[2]), Y, Z) for x in (-600, -840)])


# ------------------------------------------------------------------ contexte
def contexte():
    q = np.linspace(0, 1, 34); a = rad(80 - 330 * q); r = 27 - 17 * q; Rv = 33 + r * .72; V = np.c_[Rv * np.cos(a), np.full(34, -88), 66 + Rv * np.sin(a)]; v0 = V[0] + np.array([np.cos(a[0] + np.pi / 2), 0, np.sin(a[0] + np.pi / 2)]) * 46
    L = [tuyau(chemin([(0, 0, 9), (0, 0, 66), (0, -70, 66)], 44, 10), 32, 2.4, 36, 30, X, (1, 0)), pose(bride3(32.1, 54, 11, 5.0, 32)[0], (0, 0, 0)), *[pose(tour([(0, -24), (4, -24)] + filets(4.9, -23, -1) + [(4.9, 12), (0, 12)], 18), (*p, 0)) for p in bride3(32.1, 54, 10, 5.4, 32)[1]], tuyau(np.vstack([[v0], V]), np.r_[r[0], r], 2.4, 22, 20, Y, (1, 0)), selon(tour([(0, 58), (32, 58), (42, 66), (44, 74), (44, 104), (36, 112), (0, 112)], 48), (0, 0, 66), -Y), selon(tour([(0, 111), (25, 111), (25, 116), (21, 120), (21, 150), (27, 156), (27, 160), (0, 160)], 40), (0, 0, 66), -Y)]
    M["turbine"] = reunir(*L)
    bl = [yz(plaque(contour(uni(18, cadre(0, -118, 300, 400, 18), cadre(0, 100, 330, 60, 14)), (-185, -340), (185, 145), 3), ep=40, b=4), XM + .1)]
    bl += [dec(yz(boite(6, 300, 7, 2, 1), 0), (XM - 6.5, y, -130)) for y in (-125, 125)] + [selon(tour([(0, -1), (13, -1), (13, 0), (11, 1.5), (0, 1.5)], 28), (XM, y, 100), -X) for y in (-140, -60, 60, 140)]
    M["bloc"] = reunir(*bl)


def main():
    capteur(); module(); sondes(); flexible(); melange(); injecteur(); scr(); arriere(); accessoires(); reservoir(); module_adblue(); conduite(); contexte()
    txt = "// Écrit par outils/echappement_diesel_formes.py : ne pas modifier à la main.\n" + "".join(scad_module("ecd_" + n, m, f"{len(m[1])} triangles") for n, m in M.items()); f = os.path.join(ICI, "scad", "echappement_diesel_formes.scad")
    if not os.path.exists(f) or open(f).read() != txt: open(f, "w").write(txt)
    if "--quoi" in sys.argv:
        for n, m in M.items():
            t = np.sort(np.vstack([m[1][:, [0, 1]], m[1][:, [1, 2]], m[1][:, [2, 0]]]), 1); _, c = np.unique(t, axis=0, return_counts=True); print(f"{n:24s}{len(m[1]):7d}  " + " ".join(f"{a:.0f}..{b:.0f}" for a, b in zip(m[0].min(0), m[0].max(0))), "" if (c % 2 == 0).all() else "OUVERT")
    print(sum(len(m[1]) for m in M.values()), "triangles,", len(M), "morceaux")


if __name__ == "__main__": main()
