#!/usr/bin/env python3
"""Vêtements de travail et protection (vue « vetements_protection ») : écrit scad/vetements_protection_formes.scad et la géométrie (« geo ») du manifeste.

    COEURS=6,7 python3 outils/vetements_protection_formes.py            # pièces du cache comprises
    COEURS=6,7 python3 outils/vetements_protection_formes.py casque     # refait seulement les ensembles dont le nom commence ainsi

Équipements posés sur un plan de travail (z = 0), à l'échelle 1, sauf veste, pantalon et gilet, à l'échelle 1/2.
À l'éclaté seulement (variantes) : deux panneaux, le choix du gant et le choix du filtre.
Repère d'un ensemble : a vers la droite, b vers le fond, c vers le haut (mm)."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module
from outillage_outils import *
from outillage_haute_tension_formes import DOIGTS, miroir_a, courbe_plate, ecran_ as ecran_modele, plat
ICI = os.path.dirname(os.path.abspath(__file__)); TH = "vetements_protection"; RC = os.path.expanduser("~/.cache/" + TH); os.makedirs(RC, exist_ok=True)
# place de chaque ensemble sur le plan : (monté, éclaté)
LIEU = {"veste": ((-485, 245), (-485, 325)), "pantalon": ((-170, 118), (-170, 185)), "gilet": ((85, 285), (85, 365)), "ecran_": ((320, 445), (320, 535)), "masque": ((605, 465), (640, 505)),
        "chaussures": ((-490, 55), (-490, 55)), "manutention": ((-195, -10), (-195, -10)), "casque": ((105, 85), (105, 85)), "chimiques": ((400, 88), (400, 100)),
        "nitrile": ((-530, -260), (-530, -260)), "lunettes": ((-165, -270), (-165, -270)), "genou": ((168, -265), (168, -265)), "casquette": ((420, -240), (420, -240))}
O = (0, 0, 0)
def ellips(p, r):
    """distance approchée à un ellipsoïde centré"""
    r = np.array(r, float); k0 = np.linalg.norm(p / r, axis=1); return k0 * (k0 - 1) / np.maximum(np.linalg.norm(p / r / r, axis=1), 1e-6)

# ================================================================ étoffe posée à plat
def polyd(p, V, r): return polygone(p[:, 0], p[:, 1], V) - r
def etoffe(ds, e, plis=.9, k=5.):
    """vêtement à plat : (corps, hauteur du dessus en (a, b)) ; ds : distances planes des panneaux, cousus entre eux"""
    def d2(a, b): p = np.c_[a, b]; return uni(k, *[f(p) for f in ds]) if len(ds) > 1 else ds[0](p)
    def H(a, b): d = np.minimum(d2(a, b), 0); return e * (1 - np.exp(d / 9)) ** .55 + plis * np.sin(a / 15 + b / 34 + 2 * np.sin(b / 47)) * (1 - np.exp(d / 14))
    def f(p): d = d2(p[:, 0], p[:, 1]); return np.maximum(np.maximum(d, (p[:, 2] - H(p[:, 0], p[:, 1])) * .7), -p[:, 2])
    return f, H
def piece(H, q, e=1.2, n=(10, 10), jeu=.18):
    """pièce rapportée (poche, bande, galon) qui épouse l'étoffe : q = quatre coins a, b dans l'ordre direct"""
    q = np.array(q, float); u, v = np.meshgrid(np.linspace(0, 1, n[0] + 1), np.linspace(0, 1, n[1] + 1), indexing="ij"); u, v = u.ravel()[:, None], v.ravel()[:, None]
    X = (1 - u) * (1 - v) * q[0] + u * (1 - v) * q[1] + u * v * q[2] + (1 - u) * v * q[3]; h = np.maximum(H(X[:, 0], X[:, 1]), .3) + jeu; m = len(X); P = np.vstack([np.c_[X, h], np.c_[X, h + e]]); I = np.arange(m).reshape(n[0] + 1, n[1] + 1); T = []
    for i in range(n[0]):
        for j in range(n[1]): a, b, c, d = I[i, j], I[i + 1, j], I[i + 1, j + 1], I[i, j + 1]; T += [[a, c, b], [a, d, c], [m + a, m + b, m + c], [m + a, m + c, m + d]]
    B = list(I[:, 0]) + list(I[-1, 1:]) + list(I[-2::-1, -1]) + list(I[0, -2:0:-1])
    for s, t in zip(B, B[1:] + B[:1]): T += [[s, t, m + t], [s, m + t, m + s]]
    return sens((P, np.array(T)))
def bande(H, P, l, e=1.2, pas=9.):
    """galon de largeur l le long d'une ligne brisée"""
    R = []
    for s, t in zip(P[:-1], P[1:]): s, t = np.array(s, float), np.array(t, float); d = t - s; L = np.linalg.norm(d); n = np.array([-d[1], d[0]]) / L * l / 2; R.append(piece(H, [s - n, t - n, t + n, s + n], e, (max(2, int(L / pas)), max(1, int(l / 7)))))
    return reunir(*R)
def rectp(a0, a1, b0, b1): return [(a0, b0), (a1, b0), (a1, b1), (a0, b1)]
def sym(q): return [(-a, b) for a, b in q][::-1]

def veste():
    F = "vetements_travail"; L = "Veste de travail"; corps = [(-98, 4), (98, 4), (100, 215), (84, 318), (34, 338), (-34, 338), (-84, 318), (-100, 215)]; m = [(82, 318), (104, 300), (176, 104), (142, 88), (92, 222)]
    f, H = etoffe([lambda p: polyd(p, corps, 6), lambda p: polyd(p, m, 5), lambda p: polyd(p, sym(m), 5)], 15, 1.1, 3.); C = mouler(f, (-190, -4, 0), (190, 346, 19), 3.6, .24, 44)
    two = lambda q, e=1.3, n=(8, 8): [piece(H, q, e, n), piece(H, sym(q), e, n)]
    emp = two([(6, 268), (94, 250), (84, 314), (6, 336)], 1.2, (12, 9)) + two([(150, 94), (174, 105), (167, 124), (143, 113)], 1.3)
    ce = [piece(H, rectp(-98, -5, 3, 19), 1.4, (14, 2)), piece(H, rectp(5, 98, 3, 19), 1.4, (14, 2))]; po = two(rectp(24, 78, 176, 236)) + two(rectp(18, 86, 32, 104)); ra = two(rectp(22, 80, 222, 240), 3., (8, 2)) + two(rectp(16, 88, 90, 107), 3., (8, 2))
    rf = two([(118, 200), (147, 214), (143, 225), (114, 211)], 1.3, (5, 2)); fe = piece(H, rectp(-3.4, 3.4, 4, 322), 1.7, (2, 40)); ti = bouge(plaque(-3, 3, 292, 310, 0, 2, 2, .4), (0, 0, float(H(np.array([0.]), np.array([300.]))[0]) + 2.2))
    def col(p):
        a, b, c = p.T; an = np.hypot(a / (47 - .35 * (c - 12)), (b - 322) / (29 - .3 * (c - 12))); return np.maximum(np.maximum(np.abs((an - 1) * 30) - 5, c - 27 + .16 * np.maximum(326 - b, 0)), np.maximum(11 - c, 0)) if False else uni(3, np.maximum(np.maximum(np.abs((an - 1) * 30) - 5, c - 25), 14.8 - c), 60 + 0 * c)
    cl = mouler(lambda p: np.maximum(np.maximum(col(p), p[:, 2] - 25 + .22 * np.maximum(325 - p[:, 1], 0)), 5 + .5 * (p[:, 2] - 14) - np.where(p[:, 1] < 322, np.abs(p[:, 0]), 99)), (-56, 288, 11), (56, 362, 27), 2.2, .1, 30)
    return [(F, "corps", C, "bleu", O, L), (F, "col", cl, "marine", O, L), (F, "empiece", reunir(*emp, *ce), "marine", O, L), (F, "poches", reunir(*po), "bleu_clair", O, "Poches à rabat"), (F, "rabats", reunir(*ra), "marine", O, "Poches à rabat"), (F, "lisere", reunir(*rf), "reflet", O, L), (F, "glissiere", fe, "noir", O, "Fermeture à glissière sous patte"), (F, "tirette", ti, "acier", O, "Fermeture à glissière sous patte")]
def pantalon():
    F = "vetements_travail"; L = "Pantalon de travail"; j = [(4, 318), (22, 6), (82, 6), (88, 330), (74, 478), (-2, 478)]
    f, H = etoffe([lambda p: polyd(p, j, 4), lambda p: polyd(p, sym(j), 4)], 13, 1.1, 2.); C = mouler(f, (-96, 0, 0), (96, 484, 17), 3.6, .24, 44); two = lambda q, e=1.3, n=(7, 9): [piece(H, q, e, n), piece(H, sym(q), e, n)]
    ge = two([(24, 150), (80, 150), (82, 262), (20, 262)]); cu = two([(40, 282), (86, 282), (86, 352), (38, 352)]); ra = two([(37, 340), (87, 340), (87, 356), (36, 356)], 2.8, (6, 2)); pi = two([(50, 408), (80, 378), (77, 462), (56, 462)]); ba = two(rectp(23, 81, 5, 16), 1.3, (8, 1))
    ce = piece(H, rectp(-75, 75, 463, 481), 2., (18, 2)); pa = [bouge(p, (0, 0, 2.3)) for x in (-60, -30, 30, 60) for p in [piece(H, rectp(x - 3, x + 3, 460, 482), 1.5, (1, 3))]]; bt = bague([(0, 0), (6, 0), (6, 2), (0, 2)], r=.6, n=24, k=2); z = float(H(np.array([0.]), np.array([472.]))[0]); fl = bande(H, [(9, 462), (9, 395), (1, 372)], 2, 1.)
    return [(F, "p_corps", C, "bleu", O, L), (F, "p_genou", reunir(*ge), "marine", O, "Poche pour plaque de genou"), (F, "p_poches", reunir(*cu), "bleu_clair", O, L), (F, "p_rabats", reunir(*ra, *pi, *ba, fl), "marine", O, L), (F, "p_ceinture", ce, "marine", O, L), (F, "p_passants", reunir(*pa), "bleu", O, L), (F, "p_bouton", bouge(bt, (0, 472, z + 2.5)), "acier", O, L)]
def gilet():
    F = "gilet_haute_visibilite"; L = "Gilet haute visibilité"; dos = [(-60, 200), (60, 200), (80, 300), (42, 310), (22, 292), (-22, 292), (-42, 310), (-80, 300)]; av = [(1.5, 4), (112, 4), (112, 172), (92, 205), (86, 306), (45, 312), (1.5, 196)]
    fd, Hd = etoffe([lambda p: polyd(p, dos, 2)], 3.4, .0); D = mouler(fd, (-86, 194, 0), (86, 316, 6), 2.8, .1, 30); fa, H = etoffe([lambda p: polyd(p, av, 3)], 9, .9)
    g = lambda p: np.maximum(fa(p), 4 - p[:, 2] - 99 * (p[:, 1] < 190)); A = mouler(g, (-4, -2, 0), (118, 318, 12), 3., .13, 36); s = lambda M: reunir(M, miroir_a(M))
    bd = s(reunir(bande(H, [(6, 58), (112, 58)], 25, 1.), bande(H, [(6, 124), (112, 124)], 25, 1.), bande(H, [(68, 137.5), (68, 302)], 25, 1.))); ga = s(reunir(bande(H, [(3, 6), (3, 194), (45, 309)], 5, 1.6), bande(H, [(112, 172), (92, 205), (86, 304)], 5, 1.6), bande(H, [(6, 5), (110, 5)], 5, 1.6)))
    sc = reunir(*[pave((0, b, 11.4), (22, 13, 1.6)) for b in (30, 91, 160)])
    return [(F, "dos", D, "fluo_ombre", O, L), (F, "devant", s(A), "fluo", O, "Tissu fluorescent"), (F, "bandes", bd, "reflet", O, "Bandes rétroréfléchissantes"), (F, "galon", ga, "gris", O, L), (F, "attaches", sc, "gris", O, "Fermeture")]

# ================================================================ gants
def champ(g=0., bas=-180., manch=1., creux=60., ep=1.):
    h = 17 * ep + g * .6; ap = 1.12 / ep
    def f(p):
        a, b, c = p.T; z = (c - h) * ap; q = np.c_[a, b, z]; d = [barre(q, (x[0], x[1], 0), (y[0], y[1], 0), r + g, s + g) for x, y, r, s in DOIGTS]
        paume = np.linalg.norm(np.maximum(np.abs(np.c_[a, b - 36, z]) - [30, 36, 3], 0), axis=1) - 13 - g; k = np.clip((-b + 5) / 180, 0, 1); w = (38 + g) + 30 * k * manch; e = 14 + g * .7 + 2 * k
        r = np.hypot(a / w, z / e); poi = np.maximum((r - 1) * np.minimum(w, e) * .85, b - 30); d = np.maximum(uni(9, *d[:4], d[4], paume, poi), bas - b)
        ri = np.hypot(a / (w - 5), z / (e - 5)); return (np.maximum(d, -np.maximum((ri - 1) * e * .85, b - bas - creux)) if creux else d) * min(1, ep * 1.3)
    return f, h
def gant_(g, bas, manch, creux, ep=1., pas=2.6, err=.1): f, h = champ(g, bas, manch, creux, ep); return mouler(f, (-112 - g, bas, -1), (78 + g, 186 + g, 2 * h + 3), pas, err, 40)
def nitrile():
    F = "gants_jetables"; L = "Gants fins à usage unique"; W, D_, H = 122, 236, 72; bo = (-62, 20, 0); B = lambda M: bouge(M, bo)
    b = mouler(lambda p: oter(0, boite(p, (-W / 2, -D_ / 2, 0), (W / 2, D_ / 2, H), 2), np.maximum(np.hypot(p[:, 0] / 27, p[:, 1] / 62) - 1, 0) * 27 + np.maximum(H - 14 - p[:, 2], 0) - .01), (-W / 2, -D_ / 2, 0), (W / 2, D_ / 2, H), 2.2, .05, 60); b = B(b)
    et = B(reunir(plaque(-52, 52, -110, -70, H + .1, H + .5, 3, .1))); tx = B(reunir(ecrit("NITRILE", 15, 0, -88, H + .6), ecrit("100 GANTS  TAILLE L", 6.4, 0, -103, H + .6))); no = B(reunir(rect(-52, 52, 72, 108, H + .1, .3)))
    def touffe(p): a, b, c = p.T; r = 1 + .16 * np.sin(3 * np.arctan2(b / 2, a) + c / 6) + .07 * np.sin(7 * np.arctan2(b, a) - c / 5); return (np.sqrt((a / 23) ** 2 + (b / 50) ** 2 + ((c - 66) / 38) ** 2) - r) * 20
    t = B(mouler(lambda p: np.maximum(touffe(p), 60 - p[:, 2]), (-30, -62, 60), (30, 62, 112), 2.4, .2, 30)); G = gant_(-2.6, -78, .15, 0, .3, 1.9, .14); G2 = tourner(G, -9)
    return [(F, "boite", b, "boite", O, "Boîte distributrice"), (F, "etiquette", et, "blanc", O, "Boîte distributrice"), (F, "encre", tx, "encre", O, "Boîte distributrice"), (F, "bandeau", no, "violet", O, "Boîte distributrice"), (F, "touffe", t, "violet", O, L), (F, "gant", bouge(G2, (100, -30, .7)), "violet", O, L)]
def manutention():
    F = "gants_manutention"; f, h = champ(1.5, -72, .2, 45); fe, _ = champ(2.9, -72, .2, 0); dh = .6 * 1.4; L = "Tricot anticoupure"; R = []
    zone = lambda lim: lambda p: np.maximum(h + 4 - p[:, 2], lim(p)); za, zb = zone(lambda p: 2 - p[:, 1] + 4 * np.sin(p[:, 0] / 9)), zone(lambda p: 118 - p[:, 1] - 62 * (p[:, 0] < -46))
    lo, hi = (-114, -73, -1), (82, 190, 2 * h + 6); tri = lambda z: mouler(lambda p: np.maximum(f(p), .3 - z(p)), lo, hi, 2.6, .2, 40); en = lambda z: mouler(lambda p: np.maximum(fe(p + [0, 0, dh]), z(p)), lo, hi, 2.6, .2, 40); G, Gb, pa, do = tri(za), tri(zb), en(za), en(zb)
    t = np.linspace(0, 2 * np.pi, 60, endpoint=False); ou = lambda b, r: sens(tube(np.c_[45 * np.cos(t), np.full(60, b), h + 13.6 * np.sin(t)], r, 6, ferme=True)); bo = ou(-72, 2.6); m = miroir_a; x0 = 97
    R += [(F, "tricot_d", bouge(G, (x0, -40, 0)), "gris_chine", O, L), (F, "paume", bouge(pa, (x0, -40, 0)), "noir", O, "Enduction de la paume"), (F, "bord_d", bouge(bo, (x0, -40, 0)), "jaune", O, L)]
    fr = bouge(plaque(-22, 22, 8, 56, 0, .8, 3, .2), (-x0, -40, 2 * h + .2)); ec = [ecrit("EN 388", 7.5, 0, 44, 2 * h + 1.1), ecrit("4X43D", 9, 0, 13, 2 * h + 1.1)]; mar = plat("difference(){polygon([[-9,18],[9,18],[9,8],[0,0],[-9,8]]);translate([-4.5,8.5])square([9,2.4]);translate([-1.5,4.8])square([3,9]);}", 2 * h + 1.1, .3); ec = bouge(reunir(*ec, bouge(mar, (0, 24, 0))), (-x0, -40, 0))
    return R + [(F, "tricot_g", bouge(m(Gb), (-x0 + 0, -40, 0)), "gris_chine", O, L), (F, "bouts", bouge(m(do), (-x0, -40, 0)), "noir", O, "Enduction de la paume"), (F, "bord_g", bouge(bo, (-x0, -40, 0)), "jaune", O, L), (F, "marque", fr, "blanc", O, "Marquage : norme et niveaux"), (F, "marque_encre", ec, "encre", O, "Marquage : norme et niveaux")]
def chimiques():
    F = "gants_chimiques"; L = "Gant long à manchette"; G = gant_(0, -190, 1, 60, 1, 2.8, .28); h = 17; t = np.linspace(0, 2 * np.pi, 60, endpoint=False); bo = sens(tube(np.c_[68 * np.cos(t), np.full(60, -190), h + 13.6 * np.sin(t)], 2.3, 6, ferme=True)); R = []
    for s, n in ((1, "d"), (-1, "g")):
        m = (lambda M: M) if s == 1 else miroir_a; o = (s * 95, 0, 0); z = 33.4
        R += [(F, "gant_" + n, bouge(m(G), o), "vert", O, L), (F, "bord_" + n, bouge(bo, o), "vert", O, L)]
        q = reunir(ecrit("EN ISO 374-1", 6.4, 0, -106, z + .6), ecrit("TYPE A", 9, 0, -121, z + .6), ecrit("J K L M N O", 6.4, 0, -134, z + .6)); fi = plat("difference(){translate([-11,0])square([22,24]);translate([-9.5,1.5])square([19,21]);}translate([-4,4])square([8,1.6]);polygon([[-3,18],[3,18],[3,13],[6,5.6],[-6,5.6],[-3,13]]);", z + .6, .25)
        R += [(F, "etiq_" + n, bouge(plaque(-30, 30, -140, -64, z, z + .5, 4, .15), o), "blanc", O, "Marquage : type et lettres"), (F, "encre_" + n, bouge(reunir(q, bouge(fi, (0, -93, 0))), o), "encre", O, "Marquage : type et lettres")]
    return R

# ================================================================ chaussure de sécurité
def pied(b):
    """demi-largeur et axe du pied selon b : pointe à -145, talon à 145"""
    X = [-146, -140, -120, -85, -45, 0, 45, 90, 122, 140, 146]; return np.interp(b, X, [2, 20, 37, 47, 49, 42, 35, 35, 33, 20, 2]), np.interp(b, X, [6, 6, 5, 2, 0, -3, -2, 0, 0, 0, 0])
def semelle_(z0, z1, retrait, r=2., talon=0., dents=False):
    def d2(p): w, x = pied(p[:, 1]); b = p[:, 1]; e = np.minimum(1, 0 * b + 1); return (np.abs(p[:, 0] - x) - w + retrait) * .8 * e
    def f(p):
        a, b, c = p.T; d = np.maximum(d2(p), np.abs(b) - 146 + retrait); d = arrondi2(d, np.abs(c - (z0 + z1) / 2) - (z1 - z0) / 2, r)
        if talon: d = np.maximum(d, -np.maximum(np.maximum(20 - b, b - 58), c - z0 - talon))
        if dents: k = np.abs(((b + 4) % 19) - 9.5) - 3.2; d = np.maximum(d, -np.maximum(np.maximum(-k * -1, c - z0 - 5), 26 - np.abs(a + 1)))
        return d
    return mouler(f, (-55, -147, z0), (55, 147, z1), 2.4 if z1 - z0 > 4 else 1.9, .12, 40)
def tige_champ(j=0.):
    """distance à l'enveloppe de la tige, réduite de j"""
    def f(p):
        a, b, c = p.T; w, x = pied(b); h = np.interp(b, [-146, -138, -120, -90, -50, -20, 10, 60, 120, 146], [30, 44, 54, 60, 74, 92, 118, 124, 122, 118]) ; w = w - 3 - j; h = h - 0 - j
        u = np.abs(a - x) / np.maximum(w * (1 - .26 * np.clip((c - 45) / 75, 0, 1) * (b > -60)), 1); v = np.maximum(c - 26, 0) / np.maximum(h - 26, 1); n = np.where(b < 0, 2.3, 3.2); r = (u ** n + v ** n) ** (1 / n); return np.maximum((r - 1) * np.minimum(w, h - 26) * .8, np.abs(b) - 142 + j)
    return f
def coupe_col(p): b = p[:, 1]; return p[:, 2] - np.interp(b, [-150, -25, 5, 60, 100, 146], [200, 104, 96, 80, 84, 100])
def chaussure():
    T, I = tige_champ(), tige_champ(4.5); zp = lambda p: np.maximum(p[:, 2] - 47 - .10 * np.maximum(-p[:, 1] - 90, 0), p[:, 1] + 76 + .5 * np.abs(p[:, 0])); up = mouler(lambda p: np.maximum(np.maximum(np.maximum(np.maximum(T(p), coupe_col(p)), 28.3 - p[:, 2]), -I(p)), .3 - zp(p)), (-56, -146, 26), (56, 146, 110), 2.4, .2, 36)
    E1 = tige_champ(-1.3); pare = mouler(lambda p: np.maximum(np.maximum(E1(p), -I(p)), np.maximum(28.3 - p[:, 2], zp(p))), (-56, -148, 28), (56, -60, 62), 2.2, .18, 34)
    C1, C2 = tige_champ(5.2), tige_champ(8.6); cap = mouler(lambda p: np.maximum(np.maximum(C1(p), -C2(p)), np.maximum(35.6 - p[:, 2], p[:, 1] + 92)), (-50, -146, 35), (50, -90, 62), 1.7, .16, 30)
    col = mouler(lambda p: np.maximum(np.abs(np.maximum(T(p), -I(p)) + 0) * 0 + np.hypot(np.maximum(np.abs(T(p) + 2.4) - 1.6, 0), np.maximum(np.abs(coupe_col(p) - 4.2) - 1, 0)) - 2.6, -8 - p[:, 1]), (-52, -10, 70), (52, 150, 118), 2.2, .2, 32)
    lan = mouler(lambda p: np.maximum(np.maximum(np.abs(tige_champ(8.)(p)) - 2.2, np.abs(p[:, 0] + 2) - 24), np.maximum(-70 - p[:, 1], np.maximum(p[:, 1] - 22, 62 - p[:, 2]))), (-30, -72, 56), (30, 24, 124), 2.1, .2, 30)
    la = []
    for b in (-66, -50, -34, -18):
        P = []
        for a in np.linspace(-24, 22, 13):
            z = np.linspace(30, 125, 380); s = T(np.c_[np.full(380, a), np.full(380, b + .18 * abs(a + 1)), z]) < 0; P.append((a, b + .18 * abs(a + 1), z[s].max() + 1.9))
        la.append(sens(tube(np.array(P), 1.75, 7)))
    return dict(tige=up, bout=pare, embout=cap, col=col, langue=lan, lacets=reunir(*la), semelle=semelle_(0, 28, 0, 3, 7, True), insert=semelle_(28.4, 30, 8, .4), premiere=semelle_(30.4, 35, 8, 1.2))
def chaussures():
    F = "chaussures_securite"; S = chaussure(); R = []; N = (("semelle", "semelle", (0, 0, 0), "Semelle d'usure à crampons"), ("insert", "acier", (0, 0, 50), "Insert antiperforation"), ("premiere", "orange", (0, 0, 100), "Semelle intérieure amovible"), ("embout", "acier", (0, -80, 118), "Embout de protection"), ("tige", "cuir", (0, 0, 168), "Tige"), ("bout", "noir", (0, 0, 168), "Tige"), ("col", "orange", (0, 0, 168), "Tige"), ("langue", "noir", (0, 0, 168), "Tige"), ("lacets", "orange", (0, 0, 168), "Tige"))
    for s, n in ((-1, "g"), (1, "d")):
        for k, m, e, l in N: M = S[k] if s < 0 else miroir_a(S[k]); R.append((F, f"{k}_{n}", bouge(M, (s * 62, 0, 0)), m, e if s > 0 else O, l))
    return R

# ================================================================ yeux et visage
def verre(r, zc, h, nez, ep=2.2, ouv=74, y0=0.):
    """écran bombé d'une lunette, face vers -b ; r : rayon ; h : hauteur ; nez : largeur de l'échancrure"""
    def f(p):
        a, b, c = p.T; q = np.hypot(a, b * 1.25) ; t = np.degrees(np.arctan2(np.abs(a), -b)); hh = h / 2 * np.interp(t, [0, 30, ouv], [.93, 1, .72]); d = np.maximum(np.abs(q - r) - ep / 2, np.maximum(arrondi2(np.abs(c - zc) - hh, (t - ouv) * r / 60, 9), b))
        n = np.maximum(np.abs(a) - nez / 2 * np.clip((zc + 6 - c) / (h / 2), 0, 1.2), c - zc - 6); return np.maximum(d, -n)
    return mouler(f, (-r - 3, -r, zc - h / 2 - 1), (r + 3, 0, zc + h / 2 + 1), 1.5, .04, 22)
def lunettes():
    F = "lunettes_protection"; R = []; r = 70; o = (0, 95, 0); zc = 25; V = verre(r, zc, 44, 26); t = np.radians(np.linspace(-68, 68, 40)); q = lambda R_, z: np.c_[R_ * np.sin(t), -R_ * np.cos(t) / 1.25, np.full(40, z)]
    ba = sens(tube(q(r, 48.2) - [0, 0, 0] + np.c_[np.zeros(40), np.zeros(40), -3.4 * np.abs(np.sin(t)) ** 2], 2.4, 8)); br = []
    for s in (-1, 1): C, _ = courbe([(s * 65.5, -20, 42), (s * 70, 6, 42), (s * 70, 60, 41), (s * 68, 92, 36), (s * 65, 122, 12)], 34); br.append(sens(tube(C, np.interp(np.linspace(0, 1, 34), [0, .1, .6, 1], [2.4, 3, 2.6, 3.2]), 8, ry=None)))
    pn = reunir(*[bouge(mouler(lambda p, s=s: np.linalg.norm((p - [s * 11, -49, 20]) / [2.4, 4, 8], axis=1) * 3 - 3, (s * 11 - 4, -54, 10), (s * 11 + 4, -44, 30), 1., .05, 9), O) for s in (-1, 1)])
    R += [(F, "verre", V, "visiere", O, "Lunettes à branches"), (F, "monture", ba, "orange", O, "Lunettes à branches"), (F, "branches", reunir(*br), "noir", O, "Lunettes à branches"), (F, "nez", pn, "noir", O, "Lunettes à branches")]; R = [(a, n, bouge(M, (-88, 0, 0)), m, O, l) for a, n, M, m, _, l in R]
    # surlunettes : grand écran et coques latérales larges
    S = verre(80, 31, 58, 30, 2.4, 78); co = []
    for s in (-1, 1): co.append(mouler(lambda p, s=s: np.maximum(np.abs(p[:, 0] - s * (80 - .02 * np.maximum(p[:, 1], 0))) - 1.3, arrondi2(np.maximum(-8.5 - p[:, 1], p[:, 1] - 118), np.abs(p[:, 2] - 38 + .07 * np.maximum(p[:, 1] - 30, 0)) - np.interp(p[:, 1], [-10, 40, 60, 118], [20, 17, 7, 5]), 4)), (min(s * 76, s * 83), -10, 4), (max(s * 76, s * 83), 120, 62), 1.4, .04, 24))
    vi = reunir(*[suivant(bague([(0, 0), (3.6, 0), (3.6, 1.6), (0, 1.6)], r=.4, n=18, k=2), (s * 81.7, 2, 40), (s, 0, 0)) for s in (-1, 1)]); l = "Surlunettes, par-dessus des lunettes de vue"; e = O; d = (92, 0, 0)
    return R + [(F, "sur_verre", bouge(S, d), "visiere", e, l), (F, "sur_coques", bouge(reunir(*co), d), "visiere_bleue", e, l), (F, "sur_vis", bouge(vi, d), "noir", e, l)]
def ecran_():
    C = dict(visiere="visiere", jaune="noir", acier_noir="gris_fonce", mousse="mousse"); R = []
    for _, n, M, m, e, l in ecran_modele(): R.append(("ecran_facial", n, M, "bleu_vif" if n == "molette" else C[m], (0, -62, 0) if n in ("visiere", "bord") else (0, 0, 0) if n == "front" else (0, 14, 52), {"visiere": "Visière remplaçable", "bord": "Visière remplaçable", "front": "Porte-visière"}.get(n, "Serre-tête réglable")))
    return R

# ================================================================ casque antibruit, bouchons
def casque():
    F = "protection_auditive"; ov = lambda p, x0, x1, B, C_, r: arrondi2((np.hypot(p[:, 1] / B, (p[:, 2] - 50) / C_) - 1) * min(B, C_) * .9, np.abs(p[:, 0] - (x0 + x1) / 2) - (x1 - x0) / 2, r)
    co = mouler(lambda p: np.maximum(ov(p, 70, 106, 37, 48, 13), -ov(p, 50, 100, 32, 43, 8)), (68, -38, 0), (108, 38, 99), 2., .2, 30); mo = mouler(lambda p: ov(p, 74, 90, 30, 41, 3), (73, -31, 8), (91, 31, 92), 2.2, .14, 30)
    cu = mouler(lambda p: np.maximum(ov(p, 56, 69.6, 36, 47, 6), -ov(p, 40, 90, 20, 30, .1)), (55, -37, 2), (70, 37, 98), 1.9, .13, 26); fo = reunir(sens(tube(courbe([(108, -22, 50), (110, -16, 78), (107, 0, 104), (110, 16, 78), (108, 22, 50)], 40)[0], 2, 8)))
    arc = courbe_plate([(-104, 0, 106), (-98, 0, 160), (-62, 0, 200), (0, 0, 216), (62, 0, 200), (98, 0, 160), (104, 0, 106)], 20, 3); cs = courbe_plate([(-60, 0, 196), (0, 0, 211.5), (60, 0, 196)], 30, 5); gl = reunir(*[plaque(s * 105 - 7, s * 105 + 7, -9, 9, 104, 126, 3, .6) for s in (-1, 1)]); R = []; l = "Coquille"
    for s, n in ((1, "d"), (-1, "g")):
        m = (lambda M: M) if s == 1 else miroir_a
        R += [(F, "coquille_" + n, m(co), "rouge", (s * 34, 0, 0), l), (F, "etrier_" + n, m(fo), "acier", (s * 34, 0, 0), l), (F, "mousse_" + n, m(mo), "mousse", (s * 8, 0, 0), "Mousse intérieure"), (F, "coussinet_" + n, m(cu), "noir", (s * -18, 0, 0), "Coussinet d'étanchéité")]
    R += [(F, "arceau", arc, "noir", (0, 0, 46), "Arceau"), (F, "glissieres", gl, "noir", (0, 0, 46), "Arceau"), (F, "confort", cs, "gris", (0, 0, 46), "Arceau")]
    b = lisse_([(0, 0), (6.4, 0), (6.1, 10), (4.6, 21), (0, 24)]); P = [suivant(b, (x, y, 6.5), d) for x, y, d in ((-34, -92, (.9, .35, 0)), (18, -96, (.6, -.5, 0)))]; bt = secteur([(0, 0), (19, 0), (19, 12), (17.4, 12), (17.4, 1.6), (0, 1.6)], n=48); mb = [suivant(b, (62 + x, -86 + y, 8.2), d) for x, y, d in ((-10, -5, (1, 0, 0)), (-9, 7.3, (1, .0, 0)))]
    return R + [(F, "bouchons", reunir(*P), "orange", (0, 0, 0), "Bouchons d'oreilles en mousse"), (F, "etui", bouge(bt, (64, -86, 0)), "visiere_bleue", (0, 0, 0), "Bouchons d'oreilles en mousse"), (F, "bouchons_etui", reunir(*mb), "orange", (0, 0, 0), "Bouchons d'oreilles en mousse")]
def lisse_(P, r=1.2, n=24): return bague(P, r=r, n=n, k=3)

# ================================================================ demi-masque à cartouches, masque FFP
def masque():
    F = "protection_respiratoire"; R = []; o = (0, 0, 0)
    def ext(p, j=0.): a, b, c = p.T; k = 1 - .5 * np.clip((c - 34) / 92, 0, 1); return ((np.abs(a / ((56 - j) * k)) ** 2.4 + np.abs((c - 58) / (60 - j)) ** 2.4 + np.abs(np.minimum(b, 0) / (74 - j)) ** 2.) ** (1 / 2.2) - 1) * 34
    levre = lambda p: np.maximum(np.abs(ext(p, -3)) - 4.5, np.abs(p[:, 1] + 3) - 3.4); D = np.array([.86, -.5, .1]); D /= np.linalg.norm(D); C0 = np.array([40., -34., 50.])
    def f(p):
        d = uni(4, np.maximum(ext(p), p[:, 1]), levre(p))
        for s in (-1, 1): q = p * [s, 1, 1] - C0; h = q @ D; d = uni(5, d, arrondi2(np.linalg.norm(q - h[:, None] * D, axis=1) - 23, np.abs(h - 3) - 10, 2))
        d = uni(4, d, arrondi2(np.hypot(p[:, 0], p[:, 2] - 42) - 20, np.abs(p[:, 1] + 66) - 12, 2)); return np.maximum(np.maximum(d, -np.maximum(ext(p, 6), -90 - p[:, 1])), -p[:, 2])
    M = mouler(f, (-72, -82, 0), (72, 3, 124), 2.1, .26, 34); so = suivant(secteur([(0, 0), (17, 0), (17, 3), (14, 5), (0, 5)], n=36), (0, -78.4, 42), (0, -1, 0)); gr = reunir(*[pave((x, -84.2, 42), (1.6, 1, 2 * np.sqrt(13 ** 2 - x * x))) for x in (-8, -4, 0, 4, 8)])
    R += [(F, "jupe", M, "caoutchouc", O, "Pièce faciale souple"), (F, "soupape", so, "gris", (0, -26, 0), "Soupape d'expiration"), (F, "soupape_grille", gr, "noir", (0, -26, 0), "Soupape d'expiration")]
    cart = bague([(0, 0), (20, 0), (20, 4), (41, 6), (41, 30), (0, 30)], r=1.5, n=60, k=3); ba = secteur([(41.15, 11), (41.5, 11), (41.5, 24), (41.15, 24)], n=60); pf = lisse_([(0, 30.3), (39, 30.3), (39, 37), (0, 37)], 1.5, 48); cou = secteur([(41.6, 27), (43.4, 27), (43.4, 41), (32, 41), (32, 37.4), (41.6, 37.4)], n=60)
    tr = secteur([(0, 37.4), (7, 37.4), (7, 40.6), (0, 40.6)], n=24); ra = reunir(*[base(pave((19.4, 0, 39), (25.4, 4, 2.6)), O, (np.cos(q), np.sin(q), 0), (-np.sin(q), np.cos(q), 0), (0, 0, 1)) for q in np.radians([0, 60, 120, 180, 240, 300])])
    for s, n in ((1, "d"), (-1, "g")):
        d = D * [s, 1, 1]; c = C0 * [s, 1, 1] + d * 13.4; P = lambda m: suivant(m, c, d); e = lambda k: tuple(float(x) for x in d * k * [1, 1, 1])
        R += [(F, "cartouche_" + n, P(cart), "gris_clair", e(34), "Cartouche antigaz"), (F, "couleur_" + n, P(ba), "marron", e(34), "Bague de couleur : type A, marron"), (F, "prefiltre_" + n, P(pf), "blanc", e(68), "Filtre à particules"), (F, "couvercle_" + n, P(reunir(cou, tr, ra)), "noir", e(96), "Couvercle du filtre")]
    sg = []
    for s in (-1, 1): sg += [ruban([(s * 44, 4, 66), (s * 66, 44, 50), (s * 52, 88, 14), (s * 8, 104, 5)], 11), ruban([(s * 49, 4, 34), (s * 60, 34, 14), (s * 44, 62, 4), (s * 6, 72, 3.5)], 11)]
    ha = reunir(plaque(-22, 22, 94, 116, 6.5, 9, 6, .5)); R += [(F, "sangles", reunir(*sg), "gris", O, "Sangles de tête"), (F, "calotte", ha, "noir", O, "Sangles de tête")]; R = [(a, n, bouge(m, o), k, e, l) for a, n, m, k, e, l in R]
    # masque jetable
    L = "Masque jetable à particules (FFP)"; g = lambda p, j=0.: ellips(p, (60 - j, 66 - j, 52 - j))
    q = mouler(lambda p: np.maximum(uni(2, np.maximum(g(p), -g(p, 3.4)), np.maximum(np.abs(g(p) - 1) - 4, p[:, 2] - 2.4)), -p[:, 2]), (-68, -74, 0), (68, 74, 54), 1.9, .16, 34); z = lambda a, b: 52 * np.sqrt(np.maximum(1 - (a / 60) ** 2 - (b / 66) ** 2, 0))
    ne = np.array([(a, 40 - .0045 * a * a, 0) for a in np.linspace(-36, 36, 25)]); ne[:, 2] = z(ne[:, 0], ne[:, 1]) + 1.5; ns = sens(tube(ne, 1.7, 6)); va = lisse_([(0, 0), (15, 0), (15, 6), (12, 8), (0, 8)], .8, 40); vb = suivant(va, (0, -20, 49.9), (0, -.25, 1)); tx = plaque(-20, 20, -8, 8, 0, .5, 2, .1); el = []
    for b0, b1 in ((26, 104), (-26, -96)): el.append(sens(tube(courbe([(-60, b0 * .8, 2.4), (-52, b1 * .85, 2.2), (0, b1, 2.2), (52, b1 * .85, 2.2), (60, b0 * .8, 2.4)], 50)[0], 1.9, 6)))
    f_ = (0, -185, 0); X = [("coque", q, "blanc"), ("barrette", ns, "acier"), ("valve", vb, "jaune"), ("elastiques", reunir(*el), "jaune")]; return R + [(F, "ffp_" + n, bouge(m, f_), k, (0, -30, 0), L) for n, m, k in X]
def ruban(P, l, e=1.8): C = courbe_plate(P, l, e); return C

# ================================================================ tête, genoux
def casquette():
    F = "casquette_antiheurt"; ell = lambda p, j=0.: ellips(p - [0, 10, 0], (86 - j, 104 - j, 128 - j))
    def calotte(j0, j1, z0, z1, n=60, m=16):
        """bande creuse de l'ellipsoïde, retraits j0 (dehors) et j1 (dedans), entre les hauteurs z0 et z1"""
        arc = lambda j: [((86 - j) * np.sqrt(max(1 - (z / (128 - j)) ** 2, 0)) + .02, z) for z in (128 - j) * np.sin(np.linspace(np.arcsin(z0 / (128 - j)), np.arcsin(min(z1 / (128 - j), 1)), m))]
        P, Q = secteur(arc(j0) + arc(j1)[::-1], n=n); return P * [1, 104 / 86, 1] + [0, 10, 0], Q
    T = calotte(0, 3.6, 4, 999)
    def vis_(p): a, b, c = p.T; h = 9 + 13 * (1 - (a / 84) ** 2) - .05 * np.maximum(-b - 80, 0) - 5; d = np.maximum((np.hypot(a / 80, (b + 66) / 92) - 1) * 80, b + 10 - 0 * a); return np.maximum(np.maximum(d, (np.abs(c - h) - 2.2) * .9), -ell(p, -.3))
    V = mouler(vis_, (-82, -160, 1), (82, -8, 25), 2.6, .12, 40); co = []
    for q in np.radians([0, 60, 120]):
        t = np.linspace(.1, np.pi - .1, 46); n = np.c_[np.cos(q) * np.cos(t), np.sin(q) * np.cos(t), np.sin(t)]; P = n * [87, 105, 129] + [0, 10, 0]; co.append(sens(tube(P, .8, 5)))
    bt = suivant(lisse_([(0, 0), (8, 0), (6.5, 4), (0, 5)], .8), (0, 10, 128.4), (0, 0, 1)); bd = calotte(-1.3, -.15, 7, 17, 60, 4)
    def cq(p):
        d = np.maximum(np.maximum(ell(p, 4.4), -ell(p, 8.2)), 26 - p[:, 2])
        for a0 in (-44, -22, 0, 22, 44): d = np.maximum(d, -arrondi2(np.abs(p[:, 0] - a0) - 5, np.abs(p[:, 1] - 8) - 58 + .5 * abs(a0), 3))
        return np.maximum(d, -(np.hypot(np.abs(np.abs(p[:, 1] - 10) - 30) , p[:, 2] - 62) - 13) if True else d)
    Q = mouler(cq, (-86, -92, 25), (86, 112, 128), 2., .24, 40); mo = calotte(8.8, 14, 36, 52, 60, 5); u = (0, 60, 142); L = "Casquette en tissu"
    return [(F, "coque", Q, "gris_clair", (0, -115, 12), "Coque rigide intérieure"), (F, "mousse", mo, "mousse", (0, -115, -32), "Mousse de confort"), (F, "toile", T, "marine", u, L), (F, "visiere", V, "marine", u, L), (F, "coutures", reunir(*co), "bleu_clair", u, L), (F, "bouton", bt, "bleu_clair", u, L), (F, "galon", bd, "orange", u, L)]
def genou():
    F = "genouilleres"; L = "Genouillère à sangles (type 1)"; Zc = lambda a, b: 44 - .0042 * a * a - .0013 * b * b
    def corps(p, z0, z1, w, l, r): a, b, c = p.T; h = Zc(a, b); return arrondi2(rr2(a, b, w - 9 * np.cos(np.clip(b / l, -1, 1) * np.pi / 2) ** 2 * 0, l, 34), (np.abs(c - h + 44 - (z0 + z1) / 2) - (z1 - z0) / 2) * .85, r)
    K = mouler(lambda p: uni(2, *[np.maximum(corps(p, 28, 34, 54, 78, 2), -1e3)] + [corps(p * [1, 1, 1] - [0, b0, 0], 33 - 0, 38 - .0013 * 0, 40, 13, 3) if False else np.maximum(corps(p, 28, 38, 42, 66, 3), np.abs(p[:, 1] - b0) - 13) for b0 in (-46, -15, 16, 47)]), (-56, -80, 2), (56, 80, 40), 2.1, .22, 34)
    M = mouler(lambda p: np.maximum(corps(p, 10, 27.4, 62, 88, 5), .3 - p[:, 2]), (-64, -90, 0), (64, 90, 29), 2.4, .24, 34); sg = []
    for b in (-48, 48):
        for s in (-1, 1): sg.append(courbe_plate([(s * 58, b, 9), (s * 72, b, 8), (s * 80, b, 4), (s * 70, b, 1.6), (s * 40, b, 1.4)][:4], 22, 2))
    bc = reunir(*[plaque(s * 77 - 6, s * 77 + 6, b - 14, b + 14, 7.4, 11, 2.5, .6) for s in (-1, 1) for b in (-48, 48)]); o = (-72, 0, 0); R = [(F, "coque", bouge(K, o), "noir", (0, 0, 52), "Coque dure"), (F, "mousse", bouge(M, o), "gris", O, L), (F, "sangles", bouge(reunir(*sg), o), "noir", O, "Sangles élastiques"), (F, "boucles", bouge(bc, o), "orange", O, "Sangles élastiques")]
    pl = mouler(lambda p: np.maximum(arrondi2(rr2(p[:, 0], p[:, 1], 50, 84, 20), np.abs(p[:, 2] - 9 - .0 * p[:, 0]) - 9 + 2.4 * (np.minimum(np.abs((p[:, 1] % 28) - 14), 99) > 11.8), 3), -99), (-52, -86, 0), (52, 86, 18.5), 1.9, .07, 40)
    return R + [(F, "plaque", bouge(pl, (76, 0, 0)), "orange", (14, 0, 0), "Plaque pour poche de pantalon (type 2)")]

# ================================================================ panneaux
def lignes(F, pre, l, X, Y, W, titre, L, ht=50):
    H = 62 + ht * len(L); R = []; add = lambda n, m, k: R.append((F, f"g_{pre}_{n}", bouge(m, (X, Y, 0)), k, O, l)); add("fond", plaque(0, W, 0, H, .05, 5, 8, .8), "panneau"); T = [ecrit(titre, 20, 16, H - 36, 5.02, "g", W - 32)]; fd = {}; alerte = []
    for i, (coul, gauche, droite, detail) in enumerate(L):
        y = H - 60 - ht * (i + 1) + 6; fd.setdefault(coul, []).append(plaque(14, 44, y + 3, y + ht - 11, 5.02, 7.5, 6, .3)); T += [ecrit(gauche, 13.5, 56, y + ht / 2 - 9, 5.02, "g", W * .42), rect(14, W - 14, y - 3, y - 2, 5.02)]
        (alerte if coul == "rouge" else T).append(ecrit(droite, 13.5, W * .54, y + ht / 2 - (-1 if detail else 9), 5.02, "g", W * .44))
        if detail: T.append(ecrit(detail, 10.5, W * .54, y + 4, 5.02, "g", W * .44))
    for k, v in fd.items(): add("c_" + k, reunir(*v), k)
    add("alerte", reunir(*alerte), "rouge"); add("texte", reunir(*T), "encre"); return R
def panneau_gants(): return lignes("gants_manutention", "gant", "Panneau : quel gant pour quel travail", -690, -802, 695, "QUEL GANT POUR QUEL TRAVAIL", [
    ("violet", "Vidange, salissures", "Nitrile fin, usage unique", "à changer dès qu'il est percé ou souillé"), ("gris_chine", "Tôle, verre, arêtes vives", "Anticoupure, EN 388", "lettre de A à F : F résiste le plus"), ("vert", "Solvants, acides, bases", "Chimique, EN ISO 374-1", "vérifier le produit dans la notice"),
    ("orange", "Haute tension", "Isolant, EN 60903", "voir la vue Intervention haute tension"), ("rouge", "Perceuse, tour, pièce qui tourne", "PAS DE GANTS", "le gant accroché entraîne la main")])
def panneau_filtres(): return lignes("protection_respiratoire", "filtre", "Panneau : quel filtre pour quel polluant", 25, -802, 695, "QUEL FILTRE POUR QUEL POLLUANT", [
    ("blanc", "Poussières, ponçage", "P : blanc", "classe 1, 2 ou 3 ; n'arrête aucune vapeur"), ("marron", "Solvants, vapeurs organiques", "A : marron", "point d'ébullition supérieur à 65 °C"), ("jaune", "Gaz acides", "E : jaune", "dioxyde de soufre, acide chlorhydrique"),
    ("vert", "Ammoniac", "K : vert", "et ses dérivés organiques"), ("rouge", "Peinture à isocyanates, au pistolet", "ARRIVÉE D'AIR, PAS DE CARTOUCHE", "appareil à adduction d'air respirable")])
def plan():
    P, T = flacon(np.array([(-14, 1036, 1430, 22, 0), (-12.5, 1042, 1436, 24, 0), (-1.5, 1042, 1436, 24, 0), (-.05, 1038, 1432, 22, 0)], float), 8); return [("etabli", "plan", (P + [20, 105, 0], T), "etabli", O, None)]

ENS = [veste, pantalon, gilet, nitrile, manutention, chimiques, chaussures, lunettes, ecran_, casque, masque, casquette, genou, panneau_gants, panneau_filtres, plan]
REPERE = {"vetements_travail": "corps", "gilet_haute_visibilite": "devant", "chaussures_securite": "tige_g", "gants_jetables": "boite", "gants_manutention": "tricot_d", "gants_chimiques": "gant_d", "protection_respiratoire": "jupe", "ecran_facial": "visiere", "protection_auditive": "coquille_d", "lunettes_protection": "verre", "casquette_antiheurt": "toile", "genouilleres": "coque"}
def ancre(P):
    """point du dessus, près du centre du morceau"""
    d = np.hypot(*(P[:, :2] - (P[:, :2].min(0) + P[:, :2].max(0)) / 2).T); Q = P[d < d.min() + 14]; x = Q[Q[:, 2].argmax()]; return [round(float(x[0])), round(float(x[1])), round(float(x[2])) + 2]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; S, G, B = {}, {}, {}
    for f in ENS:
        k = f.__name__; F = f"{RC}/{k}.pkl"
        if not os.path.exists(F) or any(k.startswith(v) for v in voulu): t = time.time(); r = f(); pickle.dump(r, open(F, "wb")); print(f"{k}: {sum(len(x[2][1]) for x in r)} triangles, {time.time() - t:.0f} s", flush=True)
        (a, b), (a1, b1) = LIEU.get(k, ((0, 0), (0, 0)))
        for p, n, m, mat, e, l in pickle.load(open(F, "rb")):
            q = k.strip("_"); S[f"vp_{q}_{n}"] = M = poser(m, a, b, 0); g = {"call": f"vp_{q}_{n}();", "mat": f"{TH}_{mat}", "explode": vers(e[0] + a1 - a, e[1] + b1 - b, e[2])}
            if l: g["label"] = l
            if n.startswith("g_"): g["variante"] = True
            elif n == REPERE.get(p): B.setdefault(p, M[0])
            G.setdefault(p, []).append(g)
    print("total", sum(len(m[1]) for m in S.values()), "triangles")
    open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write(f"// Fichier produit par outils/{TH}_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()))
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json"); d = json.load(open(J))
    for p in d["pieces"]:
        p["geo"] = G.pop(p["id"]); p["explode"] = [0, 0, 0]
        if not p.get("contexte"): p["ancre"] = ancre(B[p["id"]])
    assert not G, G.keys(); open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
