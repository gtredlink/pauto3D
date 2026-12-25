#!/usr/bin/env python3
"""Serrage : clés dynamométriques, clés à chocs, douilles (vue « outillage_serrage ») : écrit scad/outillage_serrage_formes.scad
et la géométrie (« geo ») du manifeste.

    COEURS=4,5 python3 outils/outillage_serrage_formes.py            # pièces du cache comprises
    COEURS=4,5 python3 outils/outillage_serrage_formes.py choc       # refait seulement les ensembles dont le nom commence ainsi

Outils à l'échelle 1 posés sur l'établi (z = 0). À l'éclaté seulement (variantes) : quatre écorchés agrandis, deux pour le déclic
(3,4 fois), deux pour le choc (2,6 fois). Repère d'un outil couché : x le long de son axe (à droite), y vers le fond, z vers le haut (mm).
Clé à déclenchement : bras, basculeur à section carrée, poussoir et ressort. Clé à chocs : broche et masse à gorges en V, deux billes."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module, compact
from outillage_outils import *
from outillage_main_formes import mecanisme, douille, male, pc
ICI = os.path.dirname(os.path.abspath(__file__)); TH = "outillage_serrage"; RC = os.path.expanduser("~/.cache/" + TH); os.makedirs(RC, exist_ok=True)
# place de chaque outil sur l'établi : (monté, éclaté)
LIEU = {"cle": ((-245, -250), (-520, -462)), "choc": ((190, 120), (372, 172)), "pneu": ((-470, 125), (-512, 462)), "elec": ((-490, 245), (-70, 478)),
        "angle": ((-140, 75), (25, 352)), "torsion": ((20, 215), (-335, 290)), "multi": ((70, 60), (490, -395)), "douilles": ((395, 40), (345, 285))}
AX = lambda M, x=0.: (M[0][:, [2, 0, 1]] + [x, 0, 0], M[1])                       # axe z du tour -> axe x de l'outil ; l'angle se lit de y vers z
def grand(M, k): return M[0] * k, M[1]
def virer(M, deg, o=(0, 0, 0)):
    """tourne autour de l'axe x"""
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg)); P = M[0] - o; return np.c_[P[:, 0], c * P[:, 1] - s * P[:, 2], s * P[:, 1] + c * P[:, 2]] + o, M[1]
def pivoter(M, deg, o):
    P, T = tourner((M[0] - o, M[1]), deg); return P + o, T
def filetage(r, z0, z1, pas, n=18, h=.55): return reunir(secteur([(.05, z0), (r - h, z0), (r - h, z1), (.05, z1)], n=24), sens(tube(np.c_[(r - h * .62) * np.cos(t := np.linspace(0, 2 * np.pi * (z1 - z0 - pas) / pas, int((z1 - z0 - pas) / pas * n))), (r - h * .62) * np.sin(t), z0 + pas / 2 + t * pas / 2 / np.pi], h * .62, 4)))
def ressort_(r, f, z0, z1, tours, n=22, m=7):
    """ressort de compression à bouts meulés : spires extrêmes jointives"""
    t = np.linspace(0, tours, int(tours * n)); u = np.interp(t, [0, 1, tours - 1, tours], [z0 + f * .96, z0 + 2.5 * f, z1 - 2.5 * f, z1 - f * .96]); return sens(tube(np.c_[r * np.cos(2 * np.pi * t), r * np.sin(2 * np.pi * t), u], f, m))
def ressort_ecorche(r, f, z0, z1, tours, a, da, n=36, m=8):
    """ressort dont les spires sont coupées dans le secteur a ± da (degrés)"""
    t = np.linspace(0, tours, int(tours * n) + 1); u = np.interp(t, [0, 1, tours - 1, tours], [z0 + f * .96, z0 + 2.5 * f, z1 - 2.5 * f, z1 - f * .96]); P = np.c_[r * np.cos(2 * np.pi * t), r * np.sin(2 * np.pi * t), u]
    g = np.abs((t * 360 - a + 180) % 360 - 180) > da; L = np.split(np.arange(len(t)), np.flatnonzero(np.diff(g.astype(int))) + 1); return reunir(*[sens(tube(P[i], f, m)) for i in L if g[i[0]] and len(i) > 2])
def bille(o, r, n=16): return bouge(secteur([(r * np.sin(a), -r * np.cos(a)) for a in np.linspace(0, np.pi, 11)], n=n), o)

# ================================================================ clé dynamométrique à déclenchement, carré 1/2 pouce, 40 à 200 N·m
XP, XB, YL, Zc = 70., 121., 3.17, 9.75                       # axe de pivot, face d'appui du basculeur, course latérale du bras, hauteur de l'axe
C5 = 2.5                                                     # demi-côté du basculeur
def bras(p):
    """bras pivotant : bossage de pivot, bout plat creusé d'un siège à flancs inclinés"""
    x, y, z = p.T; w = np.interp(x, [44, 78, 112], [6.5, 6.2, 4.4]); h = np.interp(x, [44, 78, 112], [6.4, 6.4, 6.5]); d = arrondi2(arrondi2(np.abs(y) - w, np.abs(z) - h, 1.6), np.abs(x - (44 + XB + 1) / 2) - (XB + 1 - 44) / 2, .5)
    d = uni(1.5, d, np.maximum(np.hypot(x - XP, y) - 5.6, np.abs(z) - 7.4)); d = np.maximum(d, 2.55 - np.hypot(x - XP, y)); return np.maximum(d, -siege(XB + 1 - x, y))
def siege(e, y): return np.maximum(e - 1, (np.abs(y) - C5 - .12 - np.maximum(1 - e, 0) * .9) * .75)         # e : profondeur sous la face
def poussoir(p):
    x, y, z = p.T; r = np.hypot(y, z); a, b = XB + 2 * C5 - 1, XB + 26; d = arrondi2(r - 9.3, np.abs(x - (a + b) / 2) - (b - a) / 2, .6)
    d = np.minimum(d, arrondi2(r - 5.2, np.abs(x - b - 2) - 4, .8)); d = np.maximum(d, -siege(x - a, y)); return np.maximum(d, -np.maximum(r - 2, a + 9 - x))
def declic():
    """pièces du mécanisme au repos, axe à y = z = 0"""
    D = {"bras": mouler(bras, (43, -8, -9), (XB + 2, 8, 9), .6, .012, 40), "poussoir": mouler(poussoir, (XB + 3, -10, -10), (XB + 34, 10, 10), .6, .025, 40)}
    D["bascule"] = mouler(lambda p: arrondi2(arrondi2(np.abs(p[:, 0] - XB - C5) - C5, np.abs(p[:, 1]) - C5, .35), np.abs(p[:, 2]) - 6., 1.6), (XB, -C5, -6), (XB + 5, C5, 6), .4, .006, 20)
    D["axe"] = secteur([(.05, -11.8), (2.1, -11.8), (2.5, -11.4), (2.5, 11.4), (2.1, 11.8), (.05, 11.8)], n=24); D["axe"] = bouge(D["axe"], (XP, 0, 0)); return D
XR0, XR1 = XB + 26, 242.                                     # ressort
def tube_cle(coupe=None, x1=392.):
    c = f"rotate([0,90,0])difference(){{translate([0,0,50])cylinder(r=12,h={x1 - 50});translate([0,0,49])cylinder(r=9.5,h={x1});translate([0,0,49.9])cylinder(r1=10.3,r2=9.5,h=.8);}}"
    return cad(f"difference(){{{c}translate([{XP},0,-20])cylinder(r=2.5,h=40);translate([355,0,-20])cylinder(r=2,h=40);{coupe or ''}}}", 56)
def tete_cliquet():
    m = mecanisme(); z = lambda M: bouge((np.c_[-M[0][:, 1], M[0][:, 0], M[0][:, 2]], M[1]), (0, 0, -Zc)); return z(reunir(alleger(*compact(*m["corps"]), .05, 40), m["roue"])), z(reunir(m["plaque"], m["inverseur"], m["anneau"]))
def cle():
    D = declic(); h, n = tete_cliquet(); K, W = "cle_declenchement", "mecanisme_declenchement"; o = lambda M: bouge(M, (0, 0, 14.2))
    R = [[K, "tete", reunir(h, D["bras"]), "chrome", "Tête à cliquet et bras pivotant"], [K, "tete_n", n, "acier_noir", "Tête à cliquet et bras pivotant"], [W, "bascule", D["bascule"], "rouge", "Basculeur : il tient le bras droit"], [W, "poussoir", D["poussoir"], "laiton", "Poussoir à siège"],
         [W, "ressort", AX(ressort_(7.3, 1.75, XR0, XR1, 15, 17, 6)), "ressort", "Ressort taré"]]
    R.append([W, "coupelle", AX(bague([(0, XR1), (9.2, XR1), (9.2, XR1 + 7), (4, XR1 + 7), (0, XR1 + 5)], r=.4, n=40, k=2)), "laiton", "Coupelle d'appui du ressort"])
    R.append([W, "vis", AX(reunir(secteur([(.05, XR1 + 5.2), (2, XR1 + 5.6), (4, XR1 + 8), (4, XR1 + 24), (.05, XR1 + 24)], n=24), bouge(filetage(6, 0, 124, 2.35, 9), (0, 0, XR1 + 23.9)), secteur([(.05, 389.5), (5, 389.5), (5, 452), (.05, 452)], n=24))), "acier", "Vis de réglage"])
    R.append([W, "ecrou", AX(cad("difference(){cylinder(r=9.35,h=18);translate([0,0,-1])cylinder(r=6.05,h=20);translate([0,0,9])rotate([90,0,0])cylinder(r=2,h=30,center=true);}", 40), 346), "laiton", "Écrou fixe goupillé dans le tube"])
    u = [(x, k) for x, k in zip(np.linspace(299, 252, 9), range(40, 201, 20))]; T = tube_cle(); e = []
    for x, k in u: e += [secteur([(12.02, x - .22), (12.14, x - .22), (12.14, x + .22), (12.02, x + .22)], 50, 130, 40)]
    e = [AX(m) for m in e]; g = [plie(ecrit(str(k), 2.9, 0, 0, 0), x, 12.05) for x, k in u] + [plie(ecrit("N·m", 4.2, 0, 0, 0), 238, 12.05), plie(ecrit("1/2”   40 - 200 N·m   ± 4 %", 6., 0, 0, 0), 160, 12.05)]
    R += [[K, "tube", T, "chrome", "Tube"], [K, "echelle", reunir(*e, *g), "encre", "Tube"], [K, "goupilles", reunir(D["axe"], bouge(secteur([(.05, -11.6), (2, -11.6), (2, -6.6), (.05, -6.6)], n=16), (355, 0, 0)), bouge(secteur([(.05, 6.6), (2, 6.6), (2, 11.6), (.05, 11.6)], n=16), (355, 0, 0))), "acier_noir", "Axe de pivot du bras"]]
    st = lambda Rr, Z, t: np.where((Rr > 13.3) & (Z > 326) & (Z < 440), Rr - .4 + .4 * np.cos(14 * t), Rr); gx = [(13.5, 318), (13.9, 324), (14.1, 340), (13.6, 372), (14.1, 408), (13.9, 440), (13.2, 450)]
    R.append([K, "poignee", AX(secteur(gx + [(5.1, 450), (5.1, 440), (12.1, 440), (12.1, 318)], n=84, mod=st)), "grip", "Poignée tournante"])
    v = AX(bague([(12.1, 300.4), (12.7, 300.2), (13.6, 304), (13.6, 317.9), (12.1, 317.9)], r=.2, n=60, k=2)); m = [AX(secteur([(13.62, 304.5), (13.72, 304.5), (13.72, 307.5 if i % 2 else 310), (13.62, 307.5 if i % 2 else 310)], 22.5 * i - 1, 22.5 * i + 1, 360)) for i in range(16)]
    R += [[K, "vernier", v, "alu", "Bague graduée"], [K, "traits", reunir(*m, *[plie(ecrit(str(i), 3., 0, 0, 0), 313.7, 13.55, 45 * i) for i in range(8)]), "encre", "Bague graduée"]]
    R.append([K, "verrou", AX(reunir(bague([(5.1, 452), (12, 452), (12.7, 453), (12.7, 470), (11.4, 473), (0, 473), (0, 465), (5.1, 465)], r=.7, n=44, k=2), *[suivant(pave((0, 0, 0), (1.5, 1.3, 13)), (12.9 * np.cos(a), 12.9 * np.sin(a), 461.5), (0, 0, 1)) for a in np.arange(18) * np.pi / 9])), "rouge", "Bouton de verrouillage"])
    d = ligne([("tete", 1), ("bascule",), ("poussoir",), ("ressort",), ("coupelle",), ("vis",), ("ecrou",)], {r[1]: r[2] for r in R}, 26, x0=-20.); d["tete_n"] = d["tete"]
    for k in ("tube", "echelle"): d[k] = (30, 68, 0)
    d["goupilles"] = (30, 68, 44); d["vernier"] = d["traits"] = (120, 68, 0); d["poignee"] = (150, 68, 0); d["verrou"] = (185, 68, 0)
    return [(p, n, o(M), m, d[n], l) for p, n, M, m, l in R]
def ligne(L, M, jeu, x0=None, x1=None):
    """éclaté sur un seul axe : range les pièces de gauche à droite avec un jeu constant ; x0 ou x1 : départ à gauche ou arrivée à droite"""
    X = [(l[0], M[l[0]][0][:, 0].min(), M[l[0]][0][:, 0].max(), l[1] if len(l) > 1 and l[1] > 1 else jeu) for l in L]; t = sum(b - a for _, a, b, _ in X) + sum(x[3] for x in X[:-1]); q = x0 if x0 is not None else x1 - t; D = {}
    for n, a, b, j in X: D[n] = (q - a, 0, 0); q += b - a + j
    print("   ligne éclatée", round(t), "mm"); return D
def plie(M, x, r, a0=90.):
    """texte plat enroulé sur un cylindre d'axe x et de rayon r, écrit le long de l'axe"""
    P, T = M; P = P.copy(); P[:, 1] -= (P[:, 1].max() + P[:, 1].min()) / 2
    u, v = P[:, 0], P[:, 1]; X, t = x + u, np.radians(a0) - v / r
    return np.c_[X, (r + P[:, 2]) * np.cos(t), (r + P[:, 2]) * np.sin(t)], T

# ================================================================ clé à chocs à batterie, 18 V, carré 1/2 pouce ; axe = x, nez vers -x
Rb, rb = 9.2, 3.5; PEN, XA, DEG = .8, 51., 36.                  # billes : rayon de roulement, rayon ; pente des gorges, sommet du V, demi-course en degrés
RET = 2 * PEN * Rb * np.radians(DEG)                           # recul de la masse
def gorge(p, a0, s):
    """gorge en V : balayage de la bille ; s = 1 : branches vers l'arrière (broche), -1 : vers l'avant (masse)"""
    d = np.full(len(p), 1e9); t = np.radians(np.r_[np.linspace(-46, 0, 7), np.linspace(0, 46, 7)[1:]])
    for q in (a0, a0 + 180):
        P = np.c_[XA + s * PEN * Rb * np.abs(t), Rb * np.cos(np.radians(q) + t), Rb * np.sin(np.radians(q) + t)]
        for a, b in zip(P[:-1], P[1:]): d = np.minimum(d, barre(p, a, b, rb + .12, rb + .12))
    if s < 0:                                                  # la gorge de la masse débouche à l'avant : c'est par là qu'on loge les billes
        for q in (a0, a0 + 180):
            for e in (-1, 1): u = np.radians(q + 40 * e); d = np.minimum(d, barre(p, (XA - PEN * Rb * .7, Rb * np.cos(u), Rb * np.sin(u)), (20, Rb * np.cos(u), Rb * np.sin(u)), rb + .12, rb + .12))
    return d
def enclume(p):
    x, y, z = p.T; r = np.hypot(y, z); q = arrondi2(arrondi2(np.abs(y) - 6.3, np.abs(z) - 6.3, .8), np.abs(x + 9) - 11, .8); q = np.maximum(q, -np.maximum(np.abs(x + 14.5) - 1.3, 6.4 - r)); a = arrondi2(r - 9.4, np.abs(x - 14) - 14, .5); m = arrondi2(r - 12.5, np.abs(x - 31) - 4.5, .5); o = arrondi2(arrondi2(np.abs(z) - 6, np.abs(y) - 23.5, 1.5), np.abs(x - 31) - 4.5, .7); o = np.maximum(o, r - 23.5)
    return np.maximum(uni(1, np.minimum(q, a), uni(1.5, m, o)), -np.maximum(r - 5.1, 24 - x))
def masse(coupe=None, a0=126.):
    A0 = 14.5                                                 # début du secteur des toques (46° chacune), à partir du plan des oreilles de l'enclume
    def f(p):
        x, y, z = p.T; r = np.hypot(y, z); t = np.degrees(np.arctan2(z, y)); d = arrondi2(r - 25, np.abs(x - 49.5) - 13, 1); s = (np.abs((t - A0 - 23 + 90) % 180 - 90) - 23) * np.pi / 180 * np.maximum(r, 1)
        to = np.maximum(np.maximum(np.maximum(s, 6.1 - np.abs(z)), 13.2 - r), arrondi2(r - 25, np.abs(x - 34) - 6.2, 1)); d = uni(.8, d, to)
        d = np.maximum(d, 8.9 - r); d = np.maximum(d, -np.maximum(np.maximum(12.9 - r, r - 20.5), 48 - x)); d = np.maximum(d, -gorge(p, a0, -1))
        if coupe: g = np.abs((t - coupe[0] + 180) % 360 - 180) - coupe[1]; d = np.maximum(d, -g * np.pi / 180 * np.maximum(r, 2))
        return d
    return mouler(f, (27, -25.5, -25.5), (63, 25.5, 25.5), .85, .045, 30)
def engr(z, m, creux=.0):
    """contour d'engrenage à flancs droits"""
    r = z * m / 2; P = []
    for i in range(z):
        for q, w in ((r - 1.15 * m, -.36), (r, -.23 + creux), (r + .92 * m, -.1 + creux), (r + .92 * m, .1 - creux), (r, .23 - creux), (r - 1.15 * m, .36)): a = 2 * np.pi * (i + w) / z; P.append((q * np.cos(a), q * np.sin(a)))
    return pc(P)
def phases(Zs, Zp, Zr, n=3, a0=90.):
    """angles de calage : satellites puis couronne (dent du planétaire à 0°)"""
    S = [];
    for k in range(n): q = a0 + 360 * k / n; f = (q * Zs / 360) % 1; S.append((q, q + 180 + (f - .5) * 360 / Zp))
    q, r = S[0]; f = ((q - r) * Zp / 360) % 1; return S, q - f * 360 / Zr
def broche(a0=126.):
    """porte-satellites et came d'une seule pièce"""
    def f(p):
        x, y, z = p.T; r = np.hypot(y, z); d = arrondi2(r - 8.6, np.abs(x - 56) - 20, .4); d = np.minimum(d, arrondi2(r - 4.95, np.abs(x - 32.5) - 7.5, .6)); d = np.maximum(d, -gorge(p, a0, 1)); c = arrondi2(r - 18.6, np.abs(x - 82) - 8, .5);
        t = np.degrees(np.arctan2(z, y)); s = np.abs((t - 90 + 60) % 120 - 60); u = r * np.cos(np.radians(s)); v = r * np.sin(np.radians(s)); f_ = np.maximum(np.minimum(np.maximum(v - 9.6, 2.5 - u), r - 4.6), np.abs(x - 82) - 4.7); d = np.maximum(np.maximum(np.minimum(d, c), -f_), -np.maximum(r - 4.6, 77 - x)); return np.maximum(d, 2.55 - np.hypot(u - 12, v))
    return mouler(f, (24, -19, -19), (91, 19, 19), .8, .04, 30)
def carter(p):
    x, y, z = p.T; r = np.hypot(y, z); R = np.interp(x, [2, 5, 17, 27, 32, 92], [13.5, 15, 16, 27.5, 29, 29]); d = np.maximum((r - R) * .8, np.abs(x - 46.5) - 44.5); i = np.interp(x, [2, 23.5, 24.6, 30, 92], [12.6, 12.6, 23.5, 25.8, 25.8]); d = np.maximum(d, (i - r) * .8)
    for k in range(4): a = np.radians(45 + 90 * k); d = uni(1.2, d, np.maximum(arrondi2(np.hypot(y - 29 * np.cos(a), z - 29 * np.sin(a)) - 3.4, np.abs(x - 72) - 5, .4), 26.2 - r))
    return d
def corps_ch(p):
    """enveloppe extérieure de la clé à chocs"""
    x, y, z = p.T; r = np.hypot(y, z * 1.0); xc = 113 - (y + 20) * .075; b = arrondi2(r - 33, np.abs(x - 121) - 43, 9); b = np.maximum(b, 78 - x)
    h = np.maximum(arrondi2(np.abs(x - xc) - 19 - 1.6 * np.cos(np.clip((y + 95) / 70, -1, 1) * np.pi), np.abs(z) - 17, 13), np.abs(y + 105) - 98); s = arrondi2(rr2(x - 124, z, 57, 32.9, 14), np.abs(y + 203) - 11, 6); return uni(16, uni(10, b, h), s)
def coque():
    ev = lambda x, y, z: np.maximum(np.abs((x - 133.3) % 5.4 - 2.7) - 1.05, np.maximum(np.abs(x - 144) - 12, np.abs(y) - 13))
    def f(p, s):
        x, y, z = p.T; E = corps_ch(p); d = np.maximum(E, -(E + 2.6)); d = np.maximum(d, -np.maximum(np.hypot(y, z) - 30.2, x - 100)); d = np.maximum(d, -np.maximum(ev(x, y, z), 20 - np.abs(z)))
        d = np.maximum(d, -np.maximum(np.maximum(np.abs(y + 50) - 13, np.abs(z) - 9), x - 108)); d = np.maximum(d, -np.maximum(np.maximum(np.abs(x - 124) - 40, np.abs(z) - 20), y + 204)); return np.maximum(d, .06 - s * z)
    def g(p, s):
        x, y, z = p.T; E = corps_ch(p); st = .35 * (1 - np.cos(y * 2 * np.pi / 6)) * (y < -45) * (y > -170); xc = 113 - (y + 20) * .075; q = np.maximum(np.maximum(E - 1.5 + st, -(E - .04)), .06 - s * z); return np.maximum(q, np.maximum(xc + 5 - x, np.abs(y + 92) - 92))
    lo, hi = (66, -216, 0), (182, 34, 35); R = {}
    for n, s in (("haut", 1), ("bas", -1)):
        a, b = (lo, hi) if s > 0 else ((lo[0], lo[1], -35), (hi[0], hi[1], 0)); R[n] = mouler(lambda p: f(p, s), a, b, 1.45, .11, 60); R["gaine_" + n] = mouler(lambda p: g(p, s), (*a[:2], a[2] - 2), (hi[0] + 2, 36, b[2] + 2), 1.2, .2, 60)
    return R
def stator():
    d = "difference(){circle(25);circle(22);}for(k=[0:5])rotate(60*k){translate([13.2,-2.6])square([9.8,5.2]);intersection(){difference(){circle(15.2);circle(12.9);}polygon([[0,0],[20,-9.5],[20,9.5]]);}}"
    t = cad(f"linear_extrude(28){{{d}}}", 60); W = []
    for k in range(6):
        for q in (15.9, 17.9, 19.9):
            C = [(q, y, z) for y, z in ((-3.9, 1), (-3.3, -2.2), (0, -3.2), (3.3, -2.2), (3.9, 1), (3.9, 27), (3.3, 30.2), (0, 31.2), (-3.3, 30.2), (-3.9, 27))]; W.append(tourner(sens(tube(np.array(C), .95, 6, ferme=True)), 60 * k))
    return AX(t, 104), AX(reunir(*W), 104), AX(reunir(bague([(13.4, 0), (24.4, 0), (24.4, 1.6), (13.4, 1.6)], r=.3, n=48, k=1), *[bouge(pave((0, 0, 0), (3, 4, 1.4)), (22.6 * np.cos(a), 22.6 * np.sin(a), 2.4)) for a in np.radians([30, 150, 270])]), 136)
SAT, CAL = phases(9, 21, 51)
def choc():
    H, A, M, B = "cle_chocs_batterie", "mecanisme_chocs", "moteur_reducteur", "batterie_outil"; R = []; add = lambda f, n, m, k, l: R.append([f, n, m, k, l])
    add(A, "enclume", mouler(enclume, (-21, -24.5, -13), (36, 24.5, 13), .8, .04, 30), "acier", "Enclume et carré 1/2 pouce"); add(A, "retenue", AX(reunir(tore(7.6, 1.05, -14.5, 0, 360, 40, 8))), "caoutchouc", "Enclume et carré 1/2 pouce")
    add(A, "masse", masse(), "masse", "Masse frappante"); a = np.radians(126); bi = [bille((XA, Rb * np.cos(a + k), Rb * np.sin(a + k)), rb, 20) for k in (0, np.pi)]; add(A, "billes", reunir(*bi), "chrome", "Billes de came")
    add(A, "ressort", AX(ressort_(16.6, 1.8, 48.1, 73.9, 4.2, 32, 8)), "ressort", "Ressort de la masse"); add(M, "broche", broche(), "acier", "Broche à came et porte-satellites")
    sa = lambda q, r: bouge(cad(f"rotate({r:.3f})linear_extrude(9)difference(){{polygon({engr(21, .8)});circle(2.55);}}", 24), (12 * np.cos(np.radians(q)), 12 * np.sin(np.radians(q)), 77.5)); ax = lambda q: bouge(secteur([(.05, 73.4), (2.5, 73.4), (2.5, 90.6), (.05, 90.6)], n=16), (12 * np.cos(np.radians(q)), 12 * np.sin(np.radians(q)), 0))
    add(M, "satellites", AX(reunir(*[sa(*s) for s in SAT])), "laiton", "Satellites du réducteur"); add(M, "axes", AX(reunir(*[ax(s[0]) for s in SAT])), "chrome", "Satellites du réducteur")
    add(M, "couronne", AX(cad(f"linear_extrude(11)difference(){{circle(25.6);rotate({CAL:.3f})polygon({engr(51, .8, -.02)});}}", 60), 76.5), "acier_noir", "Couronne dentée fixe")
    s, w, c = stator(); add(M, "stator", s, "tole_mag", "Stator bobiné"); add(M, "bobines", w, "cuivre", "Stator bobiné"); add(M, "carte_mot", c, "carte", "Stator bobiné")
    ro = reunir(bague([(2.55, 105), (12.3, 105), (12.3, 131), (2.55, 131)], r=.4, n=48, k=2), secteur([(.05, 88.2), (2.5, 88.2), (2.5, 152), (.05, 152)], n=20), cad(f"translate([0,0,76.8])linear_extrude(11.5)polygon({engr(9, .8)});", 20)); ai = reunir(*[secteur([(12.33, 106), (12.7, 106), (12.7, 130), (12.33, 130)], 90 * k + 4, 90 * k + 86, 72) for k in range(4)])
    add(M, "rotor", AX(ro), "acier", "Rotor à aimants et pignon"); add(M, "aimants", AX(ai), "aimant", "Rotor à aimants et pignon")
    ve = cad("difference(){cylinder(r=6,h=8);translate([0,0,-1])cylinder(r=2.5,h=12);}difference(){cylinder(r=22.5,h=1.4);translate([0,0,-1])cylinder(r=5,h=9);}for(k=[0:12])rotate(k*360/13)translate([6,-.6,1.3])rotate(8)cube([16,1.2,6]);", 40); add(M, "ventilateur", AX(ve, 141), "grip", "Rotor à aimants et pignon")
    rl = lambda x: reunir(bague([(2.55, x), (4.2, x), (4.2, x + 5), (2.55, x + 5)], r=.3, n=32, k=2), bague([(7, x), (9.4, x), (9.4, x + 5), (7, x + 5)], r=.3, n=40, k=2), *[bille((5.6 * np.cos(t), 5.6 * np.sin(t), x + 2.5), 1.7, 7) for t in np.arange(8) * np.pi / 4]); fl = bague([(9.45, 92.3), (25.6, 92.3), (25.6, 95), (13, 95), (13, 99), (9.45, 99)], r=.4, n=56, k=2)
    add(M, "flasque", AX(fl), "alu", "Flasque et roulement avant"); add(M, "roulement", AX(rl(93)), "chrome", "Flasque et roulement avant")
    add(A, "bague", AX(bague([(9.5, 3.5), (12.55, 3.5), (12.55, 23), (9.5, 23)], r=.4, n=48, k=2)), "laiton", "Bague en bronze"); add(H, "carter", mouler(carter, (1, -33, -33), (93, 33, 33), 1.15, .09, 40), "alu", "Carter avant en aluminium")
    q = coque(); add(H, "coque_haut", q["haut"], "coque", "Demi-coque"); add(H, "gaine_haut", q["gaine_haut"], "grip", "Demi-coque"); add(H, "coque_bas", q["bas"], "coque", "Demi-coque"); add(H, "gaine_bas", q["gaine_bas"], "grip", "Demi-coque")
    ga = mouler(lambda p: np.maximum(arrondi2(rr2(p[:, 0] - 99, p[:, 1] + 50, 13, 12.3, 5), np.abs(p[:, 2]) - 8.2, 2.5), 13 - np.hypot(p[:, 0] - 74, p[:, 1] + 50)), (85, -63, -9), (113, -37, 9), .9, .015, 30); add(H, "gachette", ga, "rouge", "Gâchette et variateur"); add(H, "variateur", pave((118.8, -52, 0), (13, 26, 16), 1.), "grip", "Gâchette et variateur")
    k = carte(-54, 54, -13, 13, 0, 3); add(H, "carte", suivant(k[0], (124, -200.5, 0), (0, 1, 0)), "carte", "Carte électronique"); add(H, "puces", suivant(k[1], (124, -200.5, 0), (0, 1, 0)), "grip", "Carte électronique")
    fils = reunir(*[cable([(120 + 2.4 * i, -195, 3 * i), (123 + 2.4 * i, -150, 0), (121 + 2.4 * i, -100, 0), (119 + 2.4 * i, -64.5, 0)], 1.1, 8, 24) for i in (-1, 0, 1)], *[cable([(118 + 2.4 * i, -39.5, 0), (120 + 2.4 * i, -34, 0), (121 + 2.4 * i, -29.5, 0)], 1.1, 8, 8) for i in (-1, 0, 1)]); add(H, "fils", fils, "cuivre_gaine", "Carte électronique")
    def bat(p):
        x, y, z = p.T; d = arrondi2(rr2(x - 124, z, 56, 32.5, 9), np.abs(y + 246) - 29, 4); d = uni(1.5, d, np.maximum(np.abs(x - 126) - 38, np.maximum(np.abs(z) - 18.6, np.abs(y + 212) - 7))); d = np.maximum(d, -np.maximum(np.abs(y + 246) - 1., 55.2 - np.abs(x - 124))); return np.maximum(d, -np.maximum(np.maximum(np.abs(np.abs(z) - 8) - 1.4, np.abs(x - 100) - 13), -y - 211))
    add(B, "batterie", mouler(bat, (67, -276, -34), (181, -204, 34), 1.5, .03, 60), "grip", "Batterie 18 V"); add(B, "marque", reunir(ecrit("18 V", 17, 124, -250, 32.52), ecrit("5,0 Ah   Li-ion", 7, 124, -264, 32.52)), "encre_claire", "Batterie 18 V")
    add(B, "voyants", reunir(*[pave((98 + 9 * i, -226, 32.6), (6, 2.6, .5)) for i in range(4)]), "voyant", "Batterie 18 V")
    D = ligne([("carter",), ("bague",), ("enclume",), ("masse",), ("billes", 14), ("ressort",), ("broche",), ("couronne",), ("flasque",), ("rotor",), ("stator",)], {r[1]: r[2] for r in R}, 25, x1=74.)
    for a, b in (("retenue", "enclume"), ("satellites", "broche"), ("axes", "broche"), ("aimants", "rotor"), ("roulement", "flasque"), ("bobines", "stator"), ("carte_mot", "stator"), ("ventilateur", "rotor")): D[a] = D[b]
    for n in ("coque_haut", "gaine_haut"): D[n] = (-128, -58, 0)
    for n in ("batterie", "marque", "voyants"): D[n] = (0, -22, 0)
    for n in ("gachette", "variateur", "carte", "puces", "fils"): D[n] = (0, 0, 46)
    return [(p, n, bouge(m, (0, 0, 34.6)), k, D.get(n, (0, 0, 0)), l) for p, n, m, k, l in R]

# ================================================================ clé à chocs pneumatique
def pneu():
    F = "cle_chocs_pneumatique"; R = []; o = lambda M: bouge(M, (0, 0, 31.05))
    def ext(p):
        x, y, z = p.T; r = np.hypot(y, z); R_ = np.interp(x, [0, 3, 16, 30, 62, 68, 150], [13, 15, 17, 29, 29, 31, 31.]); b = np.maximum((r - R_) * .85, np.abs(x - 73) - 73); xc = 106 - (y + 20) * .1; h = np.maximum(arrondi2(np.abs(x - xc) - 17.5, np.abs(z) - 15, 12), np.abs(y + 95) - 88); e = arrondi2(rr2(x - xc, z, 21, 17.5, 11), np.abs(y + 177) - 8, 3); return uni(14, b, uni(6, h, e))
    def corps(p):
        x, y, z = p.T; r = np.hypot(y, z); d = ext(p); d = np.maximum(d, -np.maximum(r - 27, 74 - x)); d = np.maximum(d, -np.maximum(r - 9.7, x - 30)); d = np.maximum(d, -np.maximum(r - 7, np.abs(x - 68) - 9)); d = np.maximum(d, -np.maximum(np.abs(x - 66) - .8, 27.6 - r)); return np.maximum(d, -np.maximum(np.maximum(np.abs(y + 45) - 9, np.abs(z) - 5.4), x - 99.5))
    R.append(["corps", mouler(corps, (-1, -186, -32), (147, 32, 32), 1.45, .09, 60), "alu", "Corps en aluminium"])
    def ga(p): x, y, z = p.T; xc = 106 - (y + 20) * .1; E = ext(p); st = .4 * (1 - np.cos(y * 2 * np.pi / 7)); return np.maximum(np.maximum(np.maximum(E - 2 + st, .05 - E), np.abs(y + 112) - 48), xc - 6 - x)
    R.append(["gaine", mouler(ga, (90, -163, -20), (142, -60, 20), 1.2, .2, 60), "grip", "Corps en aluminium"])
    R.append(["carre", mouler(lambda p: np.maximum(enclume(p), p[:, 0] - 25.9), (-21, -13, -13), (30, 13, 13), .8, .04, 30), "acier", "Carré 1/2 pouce"]); R.append(["retenue", AX(tore(7.6, 1.05, -14.5, 0, 360, 40, 8)), "caoutchouc", "Carré 1/2 pouce"])
    R.append(["gachette", mouler(lambda p: arrondi2(rr2(p[:, 0] - 90, p[:, 1] + 45, 8.6, 8.2, 4), np.abs(p[:, 2]) - 5, 2), (81, -54, -6), (99, -36, 6), .8, .015, 30), "rouge", "Gâchette"])
    ra = suivant(reunir(secteur([(.05, 0), (12, 0), (12, 7), (9, 8), (9, 11), (.05, 11)], n=6), bague([(0, 10.8), (6.2, 10.8), (6.2, 16), (4.8, 17.5), (4.8, 21), (6.2, 22.5), (6.2, 32), (5, 33), (2.6, 33), (2.6, 20), (0, 20)], r=.4, n=32, k=2)), (122.3, -185.4, 0), (0, -1, 0)); R.append(["raccord", ra, "laiton", "Raccord rapide d'air"])
    ex = 2.6; CY = cad(f"difference(){{cylinder(r=26.8,h=46);translate([0,{ex},-1])cylinder(r=21.2,h=50);for(k=[-3:3])rotate(-90+k*13)translate([0,0,23+((k%2)==0?8:-8)])rotate([0,90,0])cylinder(r=2.2,h=40);for(s=[-1,1])translate([s*24.3,3,-1])cylinder(r=1.4,h=60);}}", 40); R.append(["cylindre", AX(CY, 82), "acier", "Cylindre excentré"])
    n = 6; ROT = cad(f"difference(){{translate([0,0,.4])cylinder(r=18.4,h=45.2);for(k=[0:{n - 1}])rotate(k*{360 / n}+90)translate([8,-1.35,-1])cube([20,2.7,60]);}}translate([0,0,-9])cylinder(r=6,h=62);translate([0,0,-20])cylinder(r=5.5,h=12,$fn=6);", 60); R.append(["rotor", AX(ROT, 82), "acier_noir", "Rotor à palettes"])
    V = []
    for k in range(n):
        t = np.radians(k * 360 / n + 90); y0 = ex; r = y0 * np.sin(t) + np.sqrt(21.1 ** 2 - (y0 * np.cos(t)) ** 2) - .15; V.append(tourner(pave((r - 5.4, 0, 23), (10.6, 2.4, 45), .3), np.degrees(t)))
    R.append(["palettes", AX(reunir(*V), 82), "palette", "Rotor à palettes"])
    fl = lambda e: cad(f"difference(){{cylinder(r=26.8,h={e});translate([0,0,-1])cylinder(r=6.2,h=20);}}", 56); R += [["flasque_av", AX(fl(6.5), 75.3), "alu", "Flasque avant"], ["flasque_ar", AX(fl(6.5), 128.2), "alu", "Flasque arrière"]]
    cv = reunir(AX(cad("difference(){union(){cylinder(r1=31,r2=27,h=12);cylinder(r=31,h=5);}translate([0,0,-1])cylinder(r=8,h=7);for(a=[45:90:359])rotate(a)translate([25,0,7])cylinder(r=3.6,h=10);}", 56), 146.1)); R.append(["couvercle", cv, "alu", "Couvercle arrière"]); R.append(["vis", AX(reunir(*[bouge(cad("difference(){cylinder(r=3.3,h=4);translate([0,0,1.5])cylinder(d=4.6,h=5,$fn=6);}", 24), (25 * np.cos(a), 25 * np.sin(a), 153.2)) for a in np.radians([45, 135, 225, 315])])), "acier_noir", "Couvercle arrière"])
    D = ligne([("corps",), ("flasque_av",), ("rotor",), ("cylindre",), ("flasque_ar",), ("couvercle",)], {r[0]: r[1] for r in R}, 21, x0=0.); D["palettes"] = D["rotor"]; D["vis"] = D["couvercle"]
    return [(F, n, o(m), k, D.get(n, (0, 0, 0)), l) for n, m, k, l in R]

# ================================================================ clé dynamométrique électronique
def elec():
    F = "cle_electronique"; h, n = tete_cliquet(); R = []; o = lambda M: bouge(M, (0, 0, 16.45)); X = lambda P, r=.5, m=48: AX(bague(P, r=r, n=m, k=3))
    R += [["tete", h, "chrome", "Tête à cliquet", 0], ["tete_n", n, "acier_noir", "Tête à cliquet", 0], ["barreau", mouler(lambda p: arrondi2(arrondi2(np.abs(p[:, 1]) - np.interp(p[:, 0], [44, 66, 72, 98, 104], [6.4, 6.4, 4.4, 4.4, 6.4]), np.abs(p[:, 2]) - 6.4, 1), np.abs(p[:, 0] - 89) - 45, .4), (43, -7, -7), (135, 7, 7), .8, .012, 40), "acier", "Barreau de mesure à jauges", 0]]
    R.append(["jauges", reunir(*[pave((85, s * 4.55, 0), (16, .24, 7)) for s in (-1, 1)], *[pave((85 + 2.6 * i, s * 4.75, 0), (1, .2, 5)) for i in (-2, -1, 0, 1, 2) for s in (-1, 1)]), "cuivre", "Barreau de mesure à jauges", 0])
    def boi(p):
        x, y, z = p.T; w = np.interp(x, [62, 84, 190, 214], [12, 20.5, 20.5, 13.5]); d = arrondi2(np.maximum(np.abs(y) - w, np.abs(x - 138) - 76), np.abs(z) - 16, 6); d = np.maximum(d, -np.maximum(rr2(x - 124, y, 33, 14.5, 2), 13.6 - z)); d = np.maximum(d, -np.maximum(np.hypot(y, z) - 12.05, 205.8 - x)); d = np.maximum(d, -np.maximum(np.maximum(np.abs(y) - 6.6, np.abs(z) - 6.6), x - 136)); return np.maximum(d, -np.maximum(np.maximum(np.abs(y) - 13, np.abs(z + 1) - 6), np.abs(x - 164) - 24))
    R.append(["boitier", mouler(boi, (61, -21, -17), (215, 21, 17), 1.15, .025, 60), "grip", "Boîtier et afficheur", 1]); R.append(["ecran", rect(92, 156, -13.6, 13.6, 13.7, 1.2), "ecran", "Boîtier et afficheur", 1])
    R.append(["valeurs", reunir(ecrit("120,0", 13.5, 119, -7, 14.95), ecrit("N·m", 5.5, 147, 1, 14.95), ecrit("+ 90°", 5.5, 147, -9, 14.95)), "affiche", "Boîtier et afficheur", 1]); R.append(["leds", reunir(*[pave((86, y, 15.9), (3, 6, .9), .2) for y in (-9, 0, 9)]), "voyant", "Boîtier et afficheur", 1])
    R.append(["boutons", reunir(*[plaque(165 + 11 * i, 173 + 11 * i, -6, 6, 15.95, 17.1, 2.4, .4) for i in range(3)]), "alu", "Boîtier et afficheur", 1]); q = carte(142, 186, -11, 11, -6.95, 5, n=14); R += [["carte", q[0], "carte", "Carte électronique", 2], ["puces", reunir(q[1], q[2]), "acier_noir", "Carte électronique", 2]]
    R.append(["tube", X([(8.2, 206), (12, 206), (12, 330), (8.2, 330)]), "chrome", "Tube", 0]); st = lambda Rr, Z, t: np.where((Rr > 13.8) & (Z > 300) & (Z < 428), Rr - .5 + .5 * np.cos(12 * t), Rr)
    R.append(["poignee", AX(secteur([(12.1, 292), (13.6, 292), (15.6, 298), (16.2, 320), (15.2, 355), (16.4, 400), (15.8, 430), (14.6, 434), (8.6, 434), (8.6, 331), (12.1, 331)], n=72, mod=st)), "grip", "Poignée", 0])
    R += [["piles", X([(0, 336), (7.1, 336), (7.1, 385), (0, 385)], .6, 32), "coque", "Pile", 3], ["borne", X([(0, 385.1), (2.7, 385.1), (2.7, 387), (0, 387)], .2, 18), "chrome", "Pile", 3], ["bouchon", X([(0, 388), (8.4, 388), (8.4, 434.1), (14.4, 434.1), (14.4, 441), (13, 443), (0, 443)], .6), "alu", "Bouchon de pile", 4]]
    E = {0: (0, 0, 0), 1: (0, 0, 52), 2: (0, 0, 26), 3: (72, 0, 0), 4: (98, 0, 0)}; return [(F, n, o(m), k, E[e], l) for n, m, k, l, e in R]

# ================================================================ mesure d'angle, vis à allongement
def angle():
    F = "mesure_angle"; R = []; z = 14.; di = cad(f"translate([0,0,{z}])difference(){{cylinder(r=52,h=3);translate([0,0,-1])cylinder(r=16.2,h=8);}}", 90); T = []
    for d in range(0, 360, 5): l = 9 if d % 30 == 0 else 6 if d % 10 == 0 else 3.6; a = np.radians(90 - d); u = np.array([np.cos(a), np.sin(a)]); T.append(trait([tuple(u * (51 - l)), tuple(u * 51)], .9 if d % 30 == 0 else .5, z + 3.02))
    for d in range(0, 360, 30): a = np.radians(90 - d); T.append(ecrit(str(d) + ("°" if d == 90 else ""), 6.4, 35.5 * np.cos(a), 35.5 * np.sin(a) - 3.2, z + 3.02))
    R += [["disque", di, "cadran", "Disque gradué de 0 à 360°", 0], ["graduations", reunir(*T), "encre", "Disque gradué de 0 à 360°", 0]]
    ax = cad(f"difference(){{cylinder(r=16,h=19);translate([-6.35,-6.35,-1])cube([12.7,12.7,13]);}}translate([0,0,18.9])cylinder(r=12.5,h=4);{male(12.5, 22.8, 15.5)}", 48); R.append(["axe", ax, "chrome", "Axe : carré femelle et carré mâle", 1])
    ai = cad(f"translate([0,0,{z + 5.2}])linear_extrude(1.6)difference(){{union(){{circle(19);polygon([[-5,12],[5,12],[.7,49],[-.7,49]]);}}circle(12.7);}}", 48); R.append(["aiguille", tourner(ai, -90), "rouge", "Aiguille", 2])
    C = [(-49, -25, 17), (-64, -34, 24), (-86, -40, 40), (-112, -30, 38), (-128, -14, 21), (-132, -8, 12.6)]; K, _ = courbe(C, 56); f = sens(tube(K, 3.3, 10)); an = [bouge(suivant(tore(3.2, .75, 0, 0, 360, 9, 4), (0, 0, 0), K[i + 1] - K[i - 1]), K[i]) for i in range(2, 54, 2)]; R += [["bras", reunir(f, *an), "acier_noir", "Bras de blocage à aimant", 0], ["aimant", bouge(bague([(0, 0.05), (11, .05), (11, 10), (4, 11), (0, 11)], r=.8, n=36, k=2), (-132, -8, 0)), "rouge", "Bras de blocage à aimant", 0]]
    def vis_(L, col, dec):
        P = secteur([(.05, 0), (11.5, 0), (11.5, 2), (9, 2.4), (9, 11), (8.4, 11.6), (.05, 11.6)], n=36); c = cad("translate([0,0,-4.5])linear_extrude(5)difference(){circle(9);circle(4,$fn=6);}", 36); t = secteur([(.05, 11.5), (4.7, 11.5), (4.5, 16), (4.5, 60)] + ([(4.4, 66), (3.6, 74), (3.6, 80), (4.4, 88)] if col else [(4.4, 66), (4.4, 88)]) + [(4.4, L - 32), (.05, L - 32)], n=24); return reunir(bouge(c, (0, 0, 0)), P, t, bouge(filetage(5, 0, 32, 2.0, 9), (0, 0, L - 32.1)))
    for i, (L, c, m, l) in enumerate(((118, 0, "acier_noir", "Vis de culasse neuve"), (122.5, 1, "acier_use", "Vis déjà serrée à l'angle : allongée, à jeter"))): R.append([f"vis{i}", suivant(vis_(L, c, 0), (-52, -78 - 30 * i, 11.6), (1, 0, 0)), m, l, 0])
    E = {0: (0, 0, 0), 1: (0, 0, 36), 2: (0, 0, 62)}; return [(F, n, m, k, E[e], l) for n, m, k, l, e in R]

# ================================================================ rallonges de torsion, multiplicateur, douilles
def torsion():
    R = []
    for i, (N, r, k, s) in enumerate(((80, 5.1, "vert", 17), (110, 6., "jaune", 19), (140, 6.9, "rouge", 21))):
        y = 38 - 38 * i; q = s / 2 + 5.; b = cad(f"difference(){{union(){{cylinder(r=13,h=26);translate([0,0,25.9])cylinder(r1=13,r2={r},h=9);translate([0,0,34])cylinder(r={r},h=112);translate([0,0,145])cylinder(r1={r},r2={q},h=12);translate([0,0,156.9])cylinder(r={q},h=38);}}translate([-6.4,-6.4,-1])cube([12.8,12.8,18]);translate([0,0,168])cylinder(d={(s + .15) / np.cos(np.pi / 6)},h=40,$fn=6);translate([0,-30,8])rotate([-90,0,0])cylinder(r=2,h=60);}}", 40)
        R += [("rallonge_torsion", f"barre{N}", AX(b, 0), "acier_noir", (0, 0, 0), f"Rallonge de torsion {N} N·m, douille de {s} mm"), ("rallonge_torsion", f"bague{N}", AX(bague([(r + .02, 50), (r + 1.3, 50), (r + 1.3, 130), (r + .02, 130)], r=.4, n=36, k=2)), k, (0, 0, 0), f"Rallonge de torsion {N} N·m, douille de {s} mm"), ("rallonge_torsion", f"val{N}", plie(ecrit(f"{N} N·m", 6.4, 0, 0, 0), 90, r + 1.32), "encre_claire", (0, 0, 0), f"Rallonge de torsion {N} N·m, douille de {s} mm")]
        for j in range(3 * i, 3 * i + 3): R[j] = (*R[j][:2], bouge(R[j][2], (0, y, max(13.05, q + .05))), *R[j][3:])
    return R
def multi():
    """étage épicycloïdal 5 : 1 (12, 18 et 48 dents) ; entrée en haut, sortie en bas, bras de réaction"""
    F = "multiplicateur"; m = 1.45; S, c = phases(12, 18, 48); d = 15 * m; z0 = 24.; R = []; zz = z0 + 8
    co = cad(f"difference(){{union(){{translate([0,0,{z0}])cylinder(r=44,h=33);translate([0,0,{z0 - 4}])linear_extrude(12)hull(){{circle(30);translate([-118,0])circle(13);}}}}translate([0,0,{z0 + 6}])rotate({c:.3f})linear_extrude(40)polygon({engr(48, m, -.02)});translate([0,0,-1])cylinder(r=20.2,h=60);translate([-118,0,-1])cylinder(r=6.5,h=60);}}", 80); R.append(["corps", co, "orange", "Corps à couronne dentée et bras de réaction", 24])
    pg = cad(f"translate([-118,0,.05])cylinder(r=6.4,h=40);translate([-118,0,40])cylinder(r=9,h=4);translate([-118,0,.05])cylinder(r=11,h={z0 - 4.2});", 32); R.append(["butee", pg, "acier_noir", "Pied d'appui", 24])
    po = cad(f"{male(19, 0.05, 20)}translate([0,0,19])cylinder(r=20,h={zz - 19 + .1});translate([0,0,{zz}])cylinder(r=31,h=4);" + "".join(f"rotate({s[0]})translate([{d},0,{zz + 3.9}])cylinder(r=5,h=15);" for s in S), 48); R.append(["sortie", po, "acier", "Porte-satellites et carré de sortie 3/4", 0])
    R.append(["satellites", reunir(*[cad(f"rotate({q})translate([{d},0,{zz + 4.2}])rotate({r - q:.3f})linear_extrude(13)difference(){{polygon({engr(18, m)});circle(5.1);}}", 30) for q, r in S]), "laiton", "Trois satellites", 74])
    R.append(["entree", cad(f"translate([0,0,{zz + 4.2}])linear_extrude(13)polygon({engr(12, m)});translate([0,0,{zz + 17}])difference(){{cylinder(r=12.4,h=17);translate([-6.4,-6.4,3])cube([12.8,12.8,20]);}}", 40), "chrome", "Pignon d'entrée, carré 1/2", 104]); R.append(["couvercle", cad(f"translate([0,0,{z0 + 33.05}])difference(){{union(){{cylinder(r=44,h=4);translate([0,0,3.9])cylinder(r=24,h=3);}}translate([0,0,-1])cylinder(r=12.6,h=20);for(a=[0:60:359])rotate(a)translate([38,0,-1])cylinder(r=2.2,h=20);}}", 64), "orange", "Couvercle", 128])
    R.append(["texte", reunir(ecrit("5 : 1", 9, 0, -36.5, z0 + 37.1), ecrit("MAXI 1000 N·m", 5, 0, 28, z0 + 37.1, large=44)), "encre_claire", "Couvercle", 128]); return [(F, n, k, q, (0, 0, e), l) for n, k, q, l, e in R]
def douille_ch(s, D, H, sq=12.7, coupe="", long_=0):
    h = f"d={(s + .2) / np.cos(np.pi / 6):.3f},$fn=6"; return cad(f"difference(){{rotate_extrude()polygon([[0,0],[14.2,0],[15,.8],[15,5],[14,5.6],[14,9.4],[15,10],[15,17],[{D / 2},21],[{D / 2},{H - 1}],[{D / 2 - 1},{H}],[0,{H}]]);translate([0,0,{H - s * .8 - 2}])cylinder({h},h=99);translate([0,0,17])cylinder(d={s * .82},h=99);translate([0,0,{H - 1}])cylinder(d1={s},d2={s * 1.17 + 1},h=1.01);translate([-6.45,-6.45,-1])cube([12.9,12.9,18.5]);translate([-30,0,7.5])rotate([0,90,0])cylinder(r=1.7,h=60);{coupe}}}", 44)
def douilles():
    F = "douilles_chocs"; R = []; add = lambda n, m, k, l, e=(0, 0, 0): R.append((F, n, m, k, e, l))
    for i, (s, D, H, k) in enumerate(((17, 24, 78, "bleu"), (19, 26, 78, "jaune"), (21, 28.5, 78, "rouge"))):
        x = 16 + 42 * i; l = f"Douille à chocs longue de {s} mm pour roue"; add(f"roue{s}", bouge(douille_ch(s, D, H), (x, 100, 0)), "phosphate", l); add(f"gaine{s}", bouge(bague([(D / 2 + .03, 30), (D / 2 + 1.7, 30), (D / 2 + 1.7, 77), (D / 2 + .03, 77)], r=.5, n=44, k=2), (x, 100, 0)), k, l)
    for i, (s, D, H) in enumerate(((13, 22, 38), (15, 24, 38), (24, 34, 42))): add(f"c{s}", bouge(douille_ch(s, D, H), (16 + 42 * i, 50, 0)), "phosphate", "Douilles à chocs courtes de 13, 15 et 24 mm")
    e = cad("difference(){rotate_extrude()polygon([[0,0],[14.2,0],[15,.8],[15,5],[14,5.6],[14,9.4],[15,10],[15,26],[9,31],[0,31]]);translate([-6.45,-6.45,-1])cube([12.9,12.9,18.5]);translate([-30,0,7.5])rotate([0,90,0])cylinder(r=1.7,h=60);}translate([0,0,30])cylinder(d=9.2,h=36,$fn=6);translate([0,0,65.9])cylinder(d1=9.2,d2=7.6,h=1.2,$fn=6);", 44); add("embout", bouge(e, (142, 52, 0)), "phosphate", "Douille à embout six pans de 8 mm, à chocs")
    cu = "translate([-50,-100,-50])cube([100,100,200]);"; pl = lambda a: plaque(a, a + 78, -45, 24, .05, 5, 5, .7);
    A = bouge(douille_ch(19, 30, 44, coupe=cu), (38, 0, 5.05))
    B = cad("difference(){difference(){rotate_extrude()polygon([[0,0],[11.4,0],[12,.6],[12,18],[13.3,21],[13.3,43.2],[12.5,44],[0,44]]);translate([0,0,27])cylinder(d=22.11,h=99,$fn=6);translate([0,0,17])cylinder(d=15.5,h=99);translate([-6.35,-6.35,-1])cube([12.7,12.7,18.5]);}" + cu + "}", 48); la, lb = "Écorché : douille à chocs, paroi épaisse", "Écorché : douille chromée, paroi mince"; e = (0, 0, 0)
    add("p1", pl(0), "panneau", la); add("a1", A, "phosphate", la); add("t1", reunir(ecrit("À CHOCS", 8.5, 39, -22, 5.02), ecrit("OUI", 12, 39, -39, 5.02)), "vert_encre", la); add("p2", pl(84), "panneau", lb); add("a2", bouge(B, (122, 0, 5.05)), "chrome", lb); add("t2", reunir(ecrit("CHROMÉE", 8.5, 123, -22, 5.02), ecrit("NON", 12, 123, -39, 5.02)), "rouge", lb)
    add("goupille", bouge(suivant(secteur([(.05, -12.8), (1.6, -12.8), (1.6, 12.8), (.05, 12.8)], n=14), (0, 0, 7.5), (1, 0, 0)), (58, 50, 0)), "chrome", "Goupille et anneau de retenue", (0, 0, 50)); add("anneau", bouge(bague([(14.03, 5.8), (15.9, 5.8), (15.9, 9.2), (14.03, 9.2)], r=.8, n=44, k=2), (58, 50, 0)), "caoutchouc", "Goupille et anneau de retenue", (0, 0, 66)); return R

# ================================================================ écorchés agrandis (éclaté seulement)
def fleche(P, l, c, e=1.2):
    """flèche plate le long d'une ligne brisée"""
    P = np.array(P, float); d = P[-1] - P[-2]; d /= np.linalg.norm(d); n = np.array([-d[1], d[0]]); q = P[-1]; b = q - d * l * 1.9; C = np.vstack([P[:-1], b + d * .4]); t = trait([tuple(x) for x in C], l * .62, c, e)
    a, b1, c1 = q, b + n * l * .95, b - n * l * .95; V = np.array([[*x, z] for z in (c, c + e) for x in (a, b1, c1)]); return reunir(t, sens((V, np.array([[0, 2, 1], [3, 4, 5], [0, 1, 4], [0, 4, 3], [1, 2, 5], [1, 5, 4], [2, 0, 3], [2, 3, 5]]))))
def agrandi():
    R = []; W, D_ = "mecanisme_declenchement", "mecanisme_chocs"
    def pan(f, n, a, b, w, h, no, t1, t2, l): x = a - w / 2 + 12; y = b - h / 2; R.append((f, f"g_{n}_fond", plaque(a - w / 2, a + w / 2, y, b + h / 2, .05, 5, 7, .8), "panneau", (0, 0, 0), l)); R.append((f, f"g_{n}_texte", reunir(ecrit(no, 30, x, y + 13, 5.02, "g"), ecrit(t1, 15, x + 26, y + 28, 5.02, "g", w - 50), ecrit(t2, 11, x + 26, y + 11, 5.02, "g", w - 50)), "encre", (0, 0, 0), l))
    # déclic : le bras tourne autour de son axe, le basculeur se couche de 30°, le poussoir recule
    k, B, xm = 3.4, -252., 116.5; D = declic(); dx = 5 * (np.cos(np.pi / 6) + np.sin(np.pi / 6)) - 5; th = np.degrees(np.arcsin(YL / (XB - XP))); tb = tube_cle("translate([-10,-50,0.01])cube([900,100,50]);translate([-10,-50,-50])cube([73,100,100]);translate([170,-50,-50])cube([900,100,100]);")
    br = mouler(lambda p: np.maximum(np.maximum(bras(p), p[:, 2] - 5.2), 60 - p[:, 0]), (59, -8, -9), (XB + 2, 8, 6), .6, .012, 40)
    for s, a in ((0, -320.), (1, 130.)):
        l = "Écorché agrandi : sous le couple réglé" if s == 0 else "Écorché agrandi : au déclic"; n = f"g_d{s + 1}_"; P = lambda M: bouge(grand(M, k), (a - xm * k, B + 34, 5.1 + 12 * k)); pan(W, f"d{s + 1}", a, B, 440, 176, str(s + 1), "SOUS LE COUPLE RÉGLÉ" if s == 0 else "COUPLE ATTEINT : CLIC !", "le ressort tient le bras droit dans le tube" if s == 0 else "le basculeur se couche, le bras frappe le tube", l)
        q = bouge(pivoter(D["bascule"], 30 * s, np.array([XB + C5, 0, 0])), (dx / 2 * s - .1 * s, -YL / 2 * s, 0))
        for m, M, c in (("tube", tb, "tube_coupe"), ("bras", pivoter(br, -th * s, np.array([XP, 0, 0])), "chrome"), ("axe", D["axe"], "acier_noir"), ("bascule", q, "rouge"), ("poussoir", bouge(D["poussoir"], (dx * s, 0, 0)), "laiton"), ("ressort", AX(ressort_(7.3, 1.75, XR0 + dx * s, 170, 4.6, 24, 8)), "ressort")): R.append((W, n + m, P(M), c, (0, 0, 0), l))
        if s: R.append((W, n + "fleche", fleche([(a + (XB - 21 - xm) * k, B + 56), (a + (XB - 21 - xm) * k, B + 20)], 11, 5.1 + 12 * k + 5.4 * k), "rouge", (0, 0, 0), l))
        R.append((W, n + "pousse", fleche([(a + 205, B + 34), (a + 187, B + 34)], 11, 5.1 + 12 * k), "rouge", (0, 0, 0), l))
    # choc : la broche avance d'un angle double de celui des billes, la masse recule d'autant que ses gorges l'imposent
    k, B = 2.6, -28.; en = mouler(enclume, (-21, -24.5, -13), (36, 24.5, 13), .8, .04, 30); ma = masse((100., 52.)); br = broche(); a0 = np.radians(126)
    for s, a in ((0, -352.), (1, 35.)):
        l = "Écorché agrandi : la masse entraîne le carré" if s == 0 else "Écorché agrandi : la masse recule, puis frappe"; n = f"g_c{s + 1}_"; P = lambda M: bouge(grand(M, k), (a - 35 * k, B + 37, 5.1 + 25.2 * k)); pan(D_, f"c{s + 1}", a, B, 376, 222, str(s + 1), "LA MASSE ENTRAÎNE LE CARRÉ" if s == 0 else "ÇA RÉSISTE : RECUL PUIS CHOC", "tout tourne ensemble" if s == 0 else "les billes tirent la masse, le ressort la relance", l); e = RET * s
        t = a0 - np.radians(DEG) * s; bi = reunir(*[bille((XA + e / 2, Rb * np.cos(t + q), Rb * np.sin(t + q)), rb, 22) for q in (0, np.pi)])
        for m, M, c in (("enclume", en, "acier"), ("masse", bouge(ma, (e, 0, 0)), "masse"), ("billes", bi, "rouge"), ("ressort", AX(ressort_ecorche(16.6, 1.8, 48.1 + e, 73.9, 4.2, 100., 52.)), "ressort"), ("broche", virer(br, -2 * DEG * s), "acier")): R.append((D_, n + m, P(M), c, (0, 0, 0), l))
        if s: R.append((D_, n + "fleche", fleche([(a - 14, B - 46), (a + 48, B - 46)], 13, 5.02), "rouge", (0, 0, 0), l))
    return R
def etabli():
    P, T = flacon(np.array([(-14, 1154, 1034, 22, 0), (-12.5, 1160, 1040, 24, 0), (-1.5, 1160, 1040, 24, 0), (-.05, 1156, 1036, 22, 0)], float), 8); return [("etabli", "plan", (np.c_[P[:, 1], -P[:, 0], P[:, 2]], T), "etabli", (0, 0, 0), None)]

ENS = [cle, choc, pneu, elec, angle, torsion, multi, douilles, agrandi, etabli]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; S, G = {}, {}
    for f in ENS:
        k = f.__name__; F = f"{RC}/{k}.pkl"
        if not os.path.exists(F) or any(k.startswith(v) for v in voulu): t = time.time(); r = f(); pickle.dump(r, open(F, "wb")); print(f"{k}: {sum(len(x[2][1]) for x in r)} triangles, {time.time() - t:.0f} s", flush=True)
        (a, b), (a1, b1) = LIEU.get(k, ((0, 0), (0, 0)))
        for p, n, m, mat, e, l in pickle.load(open(F, "rb")):
            S[f"ose_{k}_{n}"] = poser(m, a, b, 0); g = {"call": f"ose_{k}_{n}();", "mat": f"{TH}_{mat}", "explode": vers(e[0] + a1 - a, e[1] + b1 - b, e[2])}
            if l: g["label"] = l
            if n.startswith("g_"): g["variante"] = True
            G.setdefault(p, []).append(g)
    print("total", sum(len(m[1]) for m in S.values()), "triangles")
    open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write(f"// Fichier produit par outils/{TH}_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()))
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json"); d = json.load(open(J))
    for p in d["pieces"]: p["geo"] = G.pop(p["id"]); p["explode"] = [0, 0, 0]
    assert not G, G.keys(); open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
