#!/usr/bin/env python3
"""Intervention haute tension (vue « outillage_haute_tension ») : écrit scad/outillage_haute_tension_formes.scad et la géométrie (« geo ») du manifeste.

    COEURS=2,3 python3 outils/outillage_haute_tension_formes.py            # pièces du cache comprises
    COEURS=2,3 python3 outils/outillage_haute_tension_formes.py gants      # refait seulement les ensembles dont le nom commence ainsi

Matériel à l'échelle 1 posé sur l'établi (z = 0). À l'éclaté seulement (variantes) : deux panneaux, l'ordre de la consignation et les couches du gant.
Repère d'un outil : a vers la droite, b vers le fond de l'établi, c vers le haut (mm)."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module
from outillage_outils import *
from outillage_serrage_formes import fleche
ICI = os.path.dirname(os.path.abspath(__file__)); TH = "outillage_haute_tension"; RC = os.path.expanduser("~/.cache/" + TH); os.makedirs(RC, exist_ok=True)
# place de chaque ensemble sur l'établi : (monté, éclaté)
LIEU = {"perche": ((-85, 562), (-85, 562)), "tapis": ((-270, 478), (-270, 478)), "balisage": ((330, 425), (330, 425)),
        "ecran_": ((-485, 120), (-485, 225)), "gants": ((-165, 90), (-165, 172)), "surgants": ((210, 90), (210, 172)), "isolement": ((485, 85), (485, 160)),
        "coffret": ((-470, -320), (-475, -125)), "cadenas": ((-245, -310), (-250, -125)), "vat": ((-20, -320), (-20, -146)), "isoles": ((215, -320), (215, -120)), "capuchons": ((455, -320), (470, -132))}
def plat(txt, z, h, n=24): return cad(f"translate([0,0,{z}])linear_extrude({h}){{{txt}}}", n)
def couche(M, c): P = M[0]; return np.c_[P[:, 2], P[:, 0], P[:, 1] + c], M[1]          # axe z du tour -> axe a
def lisse(P, r=.6, n=36): return bague(P, r=r, n=n, k=2)
def incline(M, o, deg):
    """pose un décor plat (a, b, c) sur un pan incliné : deg = 90 pour un pan vertical tourné vers le lecteur"""
    t = np.radians(deg); return base(M, o, (1, 0, 0), (0, np.cos(t), np.sin(t)), (0, -np.sin(t), np.cos(t)))

# ================================================================ gants
DOIGTS = [((-33, 72), (-47, 152), 11.5, 10), ((-11, 78), (-15, 170), 12, 10), ((11, 78), (14, 164), 12, 10), ((32, 70), (41, 138), 10.5, 8.5), ((-34, 4), (-82, 74), 14, 11.5)]
def gant(g=0., bas=-180., manch=1., creux=60.):
    """gant droit à plat, doigts vers +b, dessous à c = 0 ; g : surépaisseur ; bas : bord de la manchette"""
    h = 17 + g * .6; ap = 1.12
    def f(p):
        a, b, c = p.T; z = (c - h) * ap; q = np.c_[a, b, z]; d = [barre(q, (x[0], x[1], 0), (y[0], y[1], 0), r + g, s + g) for x, y, r, s in DOIGTS]
        paume = np.linalg.norm(np.maximum(np.abs(np.c_[a, b - 36, z]) - [30, 36, 3], 0), axis=1) - 13 - g; k = np.clip((-b + 5) / 180, 0, 1); w = (38 + g) + 30 * k * manch; e = 14 + g * .7 + 2 * k
        r = np.hypot(a / w, z / e); poi = (r - 1) * np.minimum(w, e) * .85; poi = np.maximum(poi, b - 30); d = uni(9, *d[:4], d[4], paume, poi); d = np.maximum(d, bas - b)
        ri = np.hypot(a / (w - 5), z / (e - 5)); return np.maximum(d, -np.maximum((ri - 1) * e * .85, b - bas - creux)) if creux else d
    return mouler(f, (-110 - g, bas, -1), (75 + g, 184 + g, 2 * h + 2), 2.6, .09, 40)
def miroir_a(M): return M[0] * [-1, 1, 1], M[1][:, ::-1]
def ourlet(bas, g=0., r=2.2, e=0.):
    w = 68 + g; h = 17 + g * .6; t = np.linspace(0, 2 * np.pi, 60, endpoint=False); return sens(tube(np.c_[(w - 1.2) * np.cos(t), np.full(60, bas), h + (16 + .7 * g - 1.4) / 1.12 * np.sin(t)], r, 6, ferme=True))
def marque(b, c):
    """étiquette du gant : classe, tension, date"""
    return plaque(-27, 27, b - 15, b + 15, c, c + .5, 4, .15, 4), reunir(ecrit("CLASSE 0", 7, -23, b + 5, c + .5, "g", 30), ecrit("1000 V AC", 4.6, -23, b - 2.5, c + .5, "g"), ecrit("1500 V DC", 4.6, -23, b - 9.5, c + .5, "g"), double_triangle(17, b - 8, 11, c + .5))
def double_triangle(a, b, h, c):
    """symbole des équipements de travail sous tension : deux triangles entrelacés"""
    T = lambda y: cadre_tri(a, y, h * .66, c); return reunir(T(b), T(b + h * .42))
def cadre_tri(a, b, h, c, e=.25):
    w = h * .62; return plat(f"translate([{a:.2f},{b:.2f}])difference(){{polygon([[{-w},0],[{w},0],[0,{h}]]);translate([0,{h * .1}])polygon([[{-w * .68},0],[{w * .68},0],[0,{h * .72}]]);}}", c, e)
def gants():
    G = gant(); O = ourlet(-178); t, x = marque(-128, 33.6); R = []; F = "gants_isolants"
    for s, n in ((1, "d"), (-1, "g")):
        m = (lambda M: M) if s == 1 else miroir_a; o = (s * 98, 0, 0); e = (0, 0, 0)
        R += [(F, "gant_" + n, bouge(m(G), o), "latex", e, "Gant isolant de classe 0"), (F, "bord_" + n, bouge(m(O), o), "latex", e, "Gant isolant de classe 0"), (F, "etiq_" + n, bouge(t, o), "blanc", e, "Marquage : classe, tension, date"), (F, "encre_" + n, bouge(x, o), "encre", e, "Marquage : classe, tension, date")]
    return R
def surgants():
    G = gant(3.5, -72, .55, 45); R = []; F = "surgants"
    for s, n in ((1, "d"), (-1, "g")):
        m = (lambda M: M) if s == 1 else miroir_a; o = (s * 101, -50, 0); e = (0, 0, 0)
        sg = reunir(*[pave((s * -2 + u, 40, 37.2), (2, 46, .8)) for u in (-14, 0, 14)]); bd = plaque(-34, 34, -40, -24, 35.2, 38.6, 4, .4); bc = reunir(cadre(-9, 9, -42, -22, 38.7, 2.4, 1.6))
        R += [(F, "cuir_" + n, bouge(m(G), o), "cuir", e, "Surgant en cuir"), (F, "couture_" + n, bouge(sg, o), "cuir_fonce", e, "Surgant en cuir"), (F, "sangle_" + n, bouge(bd, o), "cuir_fonce", e, "Sangle de serrage du poignet"), (F, "boucle_" + n, bouge(bc, o), "acier", e, "Sangle de serrage du poignet")]
    return R

# ================================================================ écran facial
def ecran_():
    F = "ecran_facial"; r = 112; L = "Visière transparente courbe"; vis_ = secteur([(r, 1), (r + 1.8, 1), (r + 1.8, 205), (r, 205)], 190, 350, 90); haut_ = secteur([(r - 8, 196), (r - .2, 196), (r - .2, 224), (r - 26, 234), (r - 30, 231), (r - 8, 220)], 186, 354, 90)
    men = secteur([(r + 2.1, 1), (r + 5, 1), (r + 5, 9), (r + 2.1, 9)], 192, 348, 80); q = lambda M: (M[0] * [.86, 1, 1], M[1])
    serre = q(secteur([(92, 206), (94.5, 206), (94.5, 226), (92, 226)], 0, 360, 90)); mousse_ = q(secteur([(84, 205), (91.6, 205), (91.6, 227), (84, 227)], 205, 335, 60)); arc = bouge(courbe_plate([(-79, 0, 226), (-62, 6, 262), (0, 10, 284), (62, 6, 262), (79, 0, 226)], 16), (0, 0, 0))
    mol = suivant(secteur([(.05, 0), (15, 0), (17, 2), (17, 15), (15, 17), (.05, 17)], n=72, mod=lambda R, z, t: np.where(R > 14, R - .8 * (1 - np.cos(16 * t)), R)), (0, 94.2, 216), (0, 1, 0)); piv = reunir(*[suivant(lisse([(0, 0), (11, 0), (11, 30), (0, 30)]), (s * 80, -10, 215), (s, 0, 0)) for s in (-1, 1)])
    return [(F, "visiere", vis_, "visiere", (0, -45, 0), L), (F, "bord", men, "jaune", (0, -45, 0), L), (F, "front", haut_, "acier_noir", (0, -45, 0), "Protège-front"), (F, "serre", serre, "acier_noir", (0, 12, 55), "Serre-tête réglable"), (F, "mousse", mousse_, "mousse", (0, 12, 55), "Serre-tête réglable"), (F, "arceau", arc, "acier_noir", (0, 12, 55), "Serre-tête réglable"), (F, "molette", mol, "jaune", (0, 24, 55), "Molette de serrage"), (F, "pivots", piv, "jaune", (0, 12, 55), "Pivots de relevage")]
def courbe_plate(P, l, e=2.4):
    C, _ = courbe(P, 40); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.cross(T, [0, 1, 0]); V = []; Q = []
    for c, n in zip(C, N): V += [c + [0, -l / 2, 0] - n * e / 2, c + [0, l / 2, 0] - n * e / 2, c + [0, l / 2, 0] + n * e / 2, c + [0, -l / 2, 0] + n * e / 2]
    for i in range(len(C) - 1):
        for k in range(4): a, b = 4 * i + k, 4 * i + (k + 1) % 4; Q += [[a, b, b + 4], [a, b + 4, a + 4]]
    n = 4 * (len(C) - 1); Q += [[0, 2, 1], [0, 3, 2], [n, n + 1, n + 2], [n, n + 2, n + 3]]; return sens((np.array(V), np.array(Q)))

# ================================================================ tapis roulé
def tapis():
    F = "tapis_isolant"; e = 3.; t = np.linspace(0, 2 * np.pi * 5, 260); r0 = 24; p = 4.6; r = r0 + p * t / 2 / np.pi; Rm = r[-1]; A = t - np.pi / 2
    S = np.c_[r * np.cos(A), r * np.sin(A) + Rm + e / 2]; S = np.vstack([S, [(x, e / 2) for x in (12, 40, 80, 118)]]); M = feuille(S, -e / 2, e / 2, -300, 300); M = sens((np.c_[M[0][:, 2], -M[0][:, 0], M[0][:, 1]], M[1]))
    d = [ecrit("CLASSE 0   1000 V", 17, -270, -102, e + .1, "g"), double_triangle(-20, -110, 34, e + .1), ecrit("POSER SUR SOL SEC ET PROPRE", 11, 280, -100, e + .1, "d")]
    return [(F, "rouleau", M, "tapis", (0, 0, 0), "Tapis isolant de classe 0"), (F, "marque", reunir(*d), "blanc", (0, 0, 0), "Marquage : classe et tension")]

# ================================================================ perche de sauvetage
def perche():
    F = "perche_sauvetage"; A = lambda P, n=40, r=.6: bouge(couche(lisse(P, r, n), 0), (0, 0, 26)); L = "Tube isolant télescopique"
    P0 = A([(17.6, -430), (20, -430), (20, 320), (17.6, 320)]); P1 = A([(0, 250), (16, 250), (16, 440), (0, 440)]); bo = A([(0, -446), (23, -446), (23, -420), (20.2, -420), (20.2, -430.2), (0, -430.2)]); ga = [A([(20.2, x), (26, x), (26, x + 6), (20.2, x + 6)]) for x in (-60, -190)]
    vr = A([(20.2, 296), (24.5, 296), (24.5, 328), (16.2, 328), (16.2, 320.4), (20.2, 320.4)]); em = A([(16.2, 420), (19, 420), (19, 452), (6, 462), (0, 462), (0, 440.2), (16.2, 440.2)])
    t = np.radians(np.linspace(180, -55, 30)); C = np.vstack([[(461, 0), (474, 0)], np.c_[526 + 46 * np.cos(t), 2 + 24 * np.sin(t) * 1.0]]); cr = sens(tube(np.c_[C, np.full(len(C), 26.)], 6, 12))
    cl = reunir(*[plaque(x - 12, x + 12, -24, 24, 0, 5.6, 4, .5) for x in (-330, 200)]); tx = plaque(-40, 185, -11, 11, 45.4, 46.6, 3, .2); en = reunir(ecrit("45 kV, ENTIÈREMENT DÉPLOYÉE", 11, 72, -5.5, 46.6, "c", 212))
    return [(F, "manche", P0, "jaune", (0, 0, 0), L), (F, "coulisse", P1, "orange", (45, 0, 0), L), (F, "embout", reunir(bo, *ga), "caoutchouc", (0, 0, 0), "Embout et gardes de limite de prise"), (F, "verrou", vr, "acier_noir", (0, 0, 0), "Bague de verrouillage"), (F, "tete", em, "acier_noir", (45, 0, 0), "Crochet"), (F, "crochet", cr, "rouge", (45, 0, 0), "Crochet"), (F, "cales", cl, "acier_noir", (0, 0, 0), "Support"), (F, "plaque", tx, "blanc", (0, 0, 0), "Marquage : tension, longueur utile"), (F, "encre", en, "encre", (0, 0, 0), "Marquage : tension, longueur utile")]

# ================================================================ balisage
ECLAIR = "polygon([[.10,.50],[-.24,-.06],[-.02,-.06],[-.14,-.50],[.24,.10],[.03,.10],[.22,.50]]);"
def danger(a, b, h, c):
    """triangle d'avertissement : (cadre et éclair noirs)"""
    w = h * .577; return plat(f"translate([{a},{b}]){{difference(){{polygon([[{-w},0],[{w},0],[0,{h}]]);translate([0,{h * .085}])polygon([[{-w * .74},0],[{w * .74},0],[0,{h * .75}]]);}}translate([0,{h * .36}])scale({h * .48}){ECLAIR}}}", c, .3)
def balisage():
    F = "balisage"; W, H, D_ = 340, 150, 62; an = np.degrees(np.arctan2(H, D_)); tr = np.array([(-D_, 0), (D_, 0), (0, H)]); L = "Chevalet de signalisation"; k = 1 / np.hypot(H, D_)
    V = np.array([[x, y, z] for x in (-W / 2, W / 2) for y, z in tr], float); T = np.array([[0, 2, 1], [3, 4, 5], [0, 1, 4], [0, 4, 3], [1, 2, 5], [1, 5, 4], [2, 0, 3], [2, 3, 5]]); ch = sens((V + [0, 45, 0], T)); o = (0, 45 - D_, 0)
    dec = reunir(danger(-118, 42, 84, .1), ecrit("DANGER", 34, 45, 100, .1), ecrit("HAUTE TENSION", 20, 45, 66, .1, "c", 205), ecrit("ACCÈS RÉSERVÉ AUX PERSONNES HABILITÉES", 11, 45, 38, .1, "c", 210)); ba = reunir(rect(-W / 2 + 3, W / 2 - 3, 6, 20, .05, .25))
    R = [(F, "chevalet", ch, "jaune", (0, 0, 0), L), (F, "decor", incline(dec, o, an), "encre", (0, 0, 0), L), (F, "bande", incline(ba, o, an), "rouge", (0, 0, 0), L)]
    # chaînette rouge et blanche, étalée en lacets devant le chevalet
    C, _ = courbe([(-165, -48, 0), (-60, -50, 0), (60, -48, 0), (158, -52, 0), (168, -68, 0), (150, -82, 0), (50, -80, 0), (-60, -82, 0), (-150, -80, 0), (-170, -96, 0), (-150, -110, 0), (-40, -110, 0), (70, -110, 0), (165, -110, 0)], 600); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; pas = 21.; mr, mb = [], []; t = np.linspace(0, 2 * np.pi, 20, endpoint=False)
    for i in range(int(s[-1] / pas)):
        c = np.array([np.interp((i + .5) * pas, s, C[:, k_]) for k_ in range(2)]); d = np.array([np.interp((i + .5) * pas + 1, s, C[:, k_]) for k_ in range(2)]) - c; d /= np.linalg.norm(d); n = np.array([-d[1], d[0]])
        x = 13.2 * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** .8; y = 7 * np.sin(t); up = i % 2; g = np.radians(58 if up else 0); P = np.c_[c + np.outer(x, d) + np.outer(y * np.cos(g), n), 2.4 + 7 * np.sin(g) * up + y * np.sin(g)]; (mr if (i // 4) % 2 == 0 else mb).append(sens(tube(P, 2.1, 6, ferme=True)))
    return R + [(F, "maillons_r", reunir(*mr), "rouge", (0, 0, 0), "Chaînette rouge et blanche"), (F, "maillons_b", reunir(*mb), "blanc", (0, 0, 0), "Chaînette rouge et blanche")]

# ================================================================ sectionneur, cadenas, coffret
def prise_service(ouvert=False):
    """poignée de sectionneur, posée à plat : (isolant orange, lames)"""
    def f(p):
        d = boite(p, (-34, -40, 0), (34, 16, 34), 5); an = np.maximum(boite(p, (-30, 6, 6), (30, 62, 28), 8), -boite(p, (-17, 14, -5), (17, 48, 50), 6)); return uni(4, d, an)
    return mouler(f, (-35, -41, 0), (35, 63, 35), 1.8, .05, 40), reunir(*[pave((x, -50, 17), (3, 24, 16)) for x in (-18, 18)])
def cadenas_(x=0., y=0.):
    """cadenas à plat, anse vers +b : (corps isolant, anse, serrure)"""
    c = mouler(lambda p: uni(.1, boite(p, (-19, -44, 0), (19, 0, 20), 3.5)), (-20, -45, 0), (20, 1, 20.5), 1.3, .03, 30); t = np.linspace(0, np.pi, 18); an = sens(tube(np.vstack([[(12, -6, 10)], np.c_[12 * np.cos(t), 26 + 12 * np.sin(t), np.full(18, 10.)], [(-12, -6, 10)]]), 3, 14)); se = suivant(lisse([(0, 0), (7.5, 0), (7.5, 1.4), (2, 1.4), (2, .6), (0, .6)], .2, 28), (0, -44, 10), (0, -1, 0))
    return tuple(bouge(m, (x, y, 0)) for m in (c, an, se))
def coffret():
    F = "coffret_sectionneur"; W, L, H = 230, 170, 74; E = lambda p, j=0.: boite(p, (-W / 2 + j, -L / 2 + j, j * 1.0), (W / 2 - j, L / 2 - j, H + 40), 9)
    cu = mouler(lambda p: np.maximum(np.maximum(E(p), -E(p, 3)), p[:, 2] - H), (-W / 2, -L / 2, 0), (W / 2, L / 2, H), 1.7, .05, 60)
    co = mouler(lambda p: np.maximum(np.maximum(boite(p, (-W / 2, -L / 2, H - 60), (W / 2, L / 2, H + 24), 9), -boite(p, (-W / 2 + 2.6, -L / 2 + 2.6, H - 70), (W / 2 - 2.6, L / 2 - 2.6, H + 21.4), 7)), H + .25 - p[:, 2]), (-W / 2, -L / 2, H), (W / 2, L / 2, H + 24), 1.5, .05, 60)
    pb, pl = prise_service(); pr = lambda M: bouge(tourner(M, 90), (-10, 0, 13.2)); mo = plaque(-W / 2 + 6, W / 2 - 6, -L / 2 + 6, L / 2 - 6, 3.05, 13, 8, .5); cha = reunir(*[suivant(lisse([(0, 0), (4, 0), (4, 40), (0, 40)], .4, 20), (x, L / 2 + 4.2, H), (1, 0, 0)) for x in (-80, 40)])
    mor = lambda z0, z1: plat(f"difference(){{translate([-16,-21])square([32,21]);translate([0,-13.5])circle(4.4);}}", z0, z1 - z0); m0 = bouge(mor(H - 5, H - .1), (-88, -L / 2, 0)); m1 = bouge(mor(H + .4, H + 5), (-88, -L / 2, 0))
    k = cadenas_(); ps = lambda M: base(bouge(M, (12, 0, -10)), (-88, -L / 2 - 13.5, 47), (1, 0, 0), (0, 0, 1), (0, -1, 0)); up = (0, 0, 75)
    tx = incline(reunir(ecrit("SECTIONNEUR RETIRÉ", 13, 28, 12, .22, "c", 150), ecrit("ne pas remettre en place", 10, 28, -5, .22, "c", 150)), (0, -L / 2, 34), 90); fo = incline(plaque(-52, 108, -14, 32, -.4, .25, 4, .05), (0, -L / 2, 34), 90)
    l = "Cadenas de condamnation"; e = (0, -22, 0); r = [(F, "cuve", cu, "gris", (0, 0, 0), "Cuve isolante"), (F, "calage", mo, "mousse", (0, 0, 0), "Calage en mousse"), (F, "poignee", pr(pb), "orange", (0, 0, 42), "Poignée du sectionneur déposée"), (F, "lames", pr(pl), "cuivre", (0, 0, 42), "Poignée du sectionneur déposée"), (F, "patte0", m0, "gris", (0, 0, 0), "Cuve isolante"), (F, "couvercle", co, "visiere", up, "Couvercle transparent"), (F, "patte1", m1, "gris", up, "Couvercle transparent"), (F, "charnieres", cha, "acier_noir", (0, 0, 0), "Charnières"), (F, "fond_etiq", fo, "blanc", (0, 0, 0), "Étiquette"), (F, "texte", tx, "rouge", (0, 0, 0), "Étiquette")]
    return r + [(F, "cad_" + n, ps(M), m, e, l) for n, M, m in zip(("corps", "anse", "serrure"), k, ("rouge", "acier", "laiton"))]
def cadenas():
    F = "cadenas_etiquette"; c, an, se = cadenas_(-38, 62); a0 = (-14, 0, 0); cle = plat("difference(){union(){translate([0,24])circle(11);translate([-3.2,-20])square([6.4,38]);translate([2,-18])square([4,3]);translate([2,-12])square([3,3]);}translate([0,28])circle(3.5);}", 0, 2.2); cle = bouge(cle, (18, 40, .1))
    W, H = 104, 128; et = plat(f"difference(){{offset(6)offset(-6)translate([{-W / 2},{-H}])square([{W},{H}]);translate([0,-10])circle(5);}}", .1, .9, 32); et = bouge(et, (0, 6, 0)); z = 1.02; y = 6
    rg = reunir(rect(-W / 2 + 4, W / 2 - 4, y - 47, y - 20, z)); bl = ecrit("DANGER", 16, 0, y - 41.5, z + .22); tx = [ecrit("NE PAS MANŒUVRER", 9.5, 0, y - 61, z, "c", 94), ecrit("VÉHICULE CONSIGNÉ", 8.5, 0, y - 74, z, "c", 94)] + [ecrit(t, 7, -W / 2 + 6, y - 88 - 12 * i, z, "g") for i, t in enumerate(("Par :", "Date :", "Heure :"))] + [rect(-W / 2 + 32, W / 2 - 6, y - 88 - 12 * i, y - 87.5 - 12 * i, z) for i in range(3)]
    oe = bouge(bague([(5.2, 0), (9, 0), (9, 1.8), (5.2, 1.8)], r=.3, n=28, k=1), (0, -4, .05)); mo = plat("difference(){union(){translate([0,22])circle(24);translate([-16,-32])square([32,40]);}translate([0,22])circle(14.5);for(i=[0:2])for(s=[-1,1])translate([s*8,-24+i*11.5])circle(3.6);}", .1, 5.5, 40); mo = bouge(mo, (62, 64, 0)); e = (0, -14, 0); l = "Étiquette de consignation"
    return [(F, "corps", c, "rouge", a0, "Cadenas à corps isolant"), (F, "anse", an, "acier", a0, "Cadenas à corps isolant"), (F, "serrure", se, "laiton", a0, "Cadenas à corps isolant"), (F, "cle", cle, "laiton", (-4, 0, 0), "Clé unique, gardée sur soi"), (F, "carte", et, "blanc", e, l), (F, "bandeau", rg, "rouge", e, l), (F, "danger", bl, "blanc", e, l), (F, "texte", reunir(*tx), "encre", e, l), (F, "oeillet", oe, "laiton", e, l), (F, "mousqueton", mo, "rouge_alu", (8, 6, 0), "Moraillon à plusieurs trous")]

# ================================================================ vérificateur d'absence de tension
def vat():
    F = "verificateur_tension"; W, L, H = 58, 190, 30
    def corps(L_, H_, w): return lambda p: arrondi2(rr2(p[:, 0], p[:, 1], w / 2 - 4 * np.cos(np.clip(p[:, 1] / L_, -.5, .5) * np.pi) ** 2, L_ / 2, 13), np.abs(p[:, 2] - H_ / 2) - H_ / 2, 7)
    A = mouler(corps(L, H, W), (-W / 2, -L / 2, 0), (W / 2, L / 2, H), 1.6, .04, 40); B = mouler(corps(150, 24, 34), (-17, -75, 0), (17, 75, 24), 1.4, .04, 40)
    def garde(w, h, y): return plaque(-w / 2 - 5, w / 2 + 5, y - 3, y + 3, 1, h + 4, 2.5, .8)
    P, K = pointe_de_touche(); nez = lisse([(0, 0), (9, 0), (7, 10), (3.2, 18), (3.2, 34), (0, 34)], .8, 24); po = secteur([(0, 34.1), (2, 34.1), (2, 42), (.6, 46), (0, 46)], n=18); cap = lisse([(3.5, 24), (6, 24), (6, 52), (5, 54), (0, 54), (0, 50), (3.5, 50)], .5, 24)
    oa, ob = (-45, 0, 0), (62, -5, 0); pa = lambda M: bouge(M, oa); pb = lambda M: bouge(M, ob); n = lambda M, h, y: suivant(M, (0, y, h / 2), (0, 1, 0)); V = ("12", "24", "50", "120", "230", "400", "690", "1000"); led, tx = [], []
    for i, v in enumerate(V): y = -28 + 12.2 * i; led.append(plaque(-16, -8, y - 2.5, y + 2.5, H + .12, H + .8, 1.2, .2, 3)); tx.append(ecrit(v, 6.4, 0, y - 3.2, H + .35, "g"))
    fa = plaque(-20, 20, -72, 70, H - .6, H + .1, 5, .2); te = plaque(-9, 9, -62, -44, H + .12, H + 1.6, 4, .4); tx += [ecrit("V", 6.4, 12, 62, H + .35), ecrit("TEST", 5.4, 0, -55.6, H + 1.7)]
    cab = cable([(-45, -96, 15), (-45, -112, 13), (-36, -126, 6), (-4, -128, 4), (34, -122, 4), (58, -106, 8), (62, -82, 12)], 3.4, 10, 60); g = (-8, 0, 0); d = (12, 0, 0); L1 = "Poignée principale : voyants et bouton d'autotest"; L2 = "Seconde poignée"; L3 = "Pointes de touche"
    return [(F, "corps", pa(A), "rouge", g, L1), (F, "facade", pa(fa), "acier_noir", g, L1), (F, "voyants", pa(reunir(*led)), "voyant_eteint", g, L1), (F, "bouton", pa(te), "jaune", g, L1), (F, "chiffres", pa(reunir(*tx[:-1])), "blanc", g, L1), (F, "test", pa(tx[-1]), "encre", g, L1), (F, "garde", pa(garde(W - 4, H, 78)), "acier_noir", g, "Gardes de protection"),
            (F, "nez", pa(n(nez, H, 94)), "acier_noir", g, L3), (F, "pointe", pa(n(po, H, 94)), "laiton", g, L3), (F, "corps2", pb(B), "rouge", d, L2), (F, "garde2", pb(garde(30, 24, 60)), "acier_noir", d, "Gardes de protection"), (F, "nez2", pb(n(nez, 24, 74)), "acier_noir", d, L3), (F, "pointe2", pb(n(po, 24, 74)), "laiton", d, L3), (F, "capuchon", pa(n(cap, H, 94)), "jaune", (-8, 26, 0), "Capuchon de pointe"), (F, "cable", cab, "caoutchouc", (0, -6, 0), "Câble de liaison")]

# ================================================================ contrôleur d'isolement
def isolement():
    F = "controleur_isolement"; W, L, H, g = 104, 205, 44, 3.2; ob = [fenetre(-40, 40, 34, 88, 3), rond(0, -14, 24), rond(-28, -80, 7.4), rond(28, -80, 7.4)]; D = boitier(contour(W, L, 12, 3), W, L, H, 22, ob, 5, 2.4, g, fenetre(-W / 2 + 9, W / 2 - 9, -L / 2 + 8, L / 2 - 8, 9), 1.35, .03)
    da = plaque(-41, 41, 33, 89, H - 5.6, H - 2.7, 1.5, .3); c = H - 2.65; ci, no, me, pi = carte(-42, 42, -86, 88, 22, 5, ((-42, 42, 30, 88), (-26, 26, -40, 12), (-40, 40, -90, -66)), 16)
    ec = reunir(ecrit(">500", 21, -36, 52, c, "g"), ecrit("MΩ", 11, 37, 52, c, "d"), ecrit("ISOLEMENT", 6, -37, 79, c, "g"), ecrit("ESSAI 500 V", 6, 37, 79, c, "d"), ecrit("0 V  CIRCUIT HORS TENSION", 5.4, -37, 39, c, "g", 74)); bo = bouge(bouton_rotatif(22, 12), (0, -14, H - 6)); fa = H + .05
    tx = [ecrit(t, 6, 34 * np.sin(np.radians(u)), -16.5 + 32 * np.cos(np.radians(u)), fa) for t, u in (("OFF", -78), ("V", -38), ("250", 0), ("500", 38), ("1000", 78))] + [ecrit("COM", 5, -28, -67, fa), ecrit("+", 7, 28, -68, fa)]; te = lisse([(0, 0), (8.5, 0), (8.5, 3), (7, 4), (0, 4)], .5, 32); te = bouge(te, (0, -56, H + .1)); tt = ecrit("TEST", 5, 0, -58.5, H + 4.2)
    f0, f1 = fiche_coudee(); C = []
    for s, k, m in ((-1, "noir", "acier_noir"), (1, "rouge", "rouge")):
        o = (28 * s, -80, H + .3); C += [(F, "fiche_" + k, bouge(reunir(f0), o), m, (0, 0, 60), "Cordons isolés"), (F, "cordon_" + k, cable([(28 * s, -109, H + 7), (28 * s, -122, H - 2), (32 * s, -134, 12), (52 * s, -138, 4), (76 * s, -110, 4), (78 * s, -50, 4), (76 * s, 0, 6)], 2.6, 9, 70), m, (0, 0, 60), "Cordons isolés")]
    po, ko = pointe_de_touche(); C += [(F, "pointe", suivant(po, (76, 88, 10), (0, 1, 0)), "rouge", (0, 0, 60), "Pointe et pince de masse"), (F, "contact", suivant(ko, (76, 88, 10), (0, 1, 0)), "laiton", (0, 0, 60), "Pointe et pince de masse")]
    q = pince_croco(70, 18); Q = lambda M: bouge(base(M, (0, 0, 0), (0, 1, 0), (-1, 0, 0), (0, 0, 1)), (-78, 38, 11)); C += [(F, "pince_" + n, Q(q[n]), m, (0, 0, 60), "Pointe et pince de masse") for n, m in (("haut", "acier"), ("bas", "acier"), ("iso", "acier_noir"), ("axe", "acier"))]
    h = (0, 0, 60); L_ = [(F, "dos", D["dos"], "acier_noir", (0, 0, 0), "Boîtier et gaine"), (F, "gaine", D["gaine"], "jaune", (0, 0, 0), "Boîtier et gaine"), (F, "carte", ci, "carte", (0, 0, 28), "Carte : générateur d'essai"), (F, "puces", reunir(no, pi), "acier_noir", (0, 0, 28), "Carte : générateur d'essai"), (F, "blindage", me, "acier", (0, 0, 28), "Carte : générateur d'essai"), (F, "face", D["face"], "acier_noir", h, "Façade, écran et sélecteur"), (F, "dalle", da, "ecran", h, "Façade, écran et sélecteur"), (F, "chiffres", ec, "affiche", h, "Façade, écran et sélecteur"), (F, "bouton", bo, "gris", h, "Façade, écran et sélecteur"), (F, "reperes", reunir(*tx), "blanc", h, "Façade, écran et sélecteur"), (F, "essai", te, "rouge", h, "Bouton d'essai"), (F, "essai_t", tt, "blanc", h, "Bouton d'essai")] + C; return [(p, n, bouge(m, (0, 0, g)), *x) for p, n, m, *x in L_]

# ================================================================ outils isolés
def isoles():
    F = "outils_isoles"; R = []; add = lambda n, M, m, l, e=(0, 0, 0): R.append((F, n, M, m, e, l))
    def bic(P, o, d, n, l, e): add(n + "_int", suivant(lisse(P, 1, 32), o, d), "jaune", l, e)
    # tournevis : lame gainée, bout nu court
    l = "Tournevis à lame gainée"; T = lambda M: suivant(M, (-92, -118, 15), (0, 1, 0)); e = (-10, 0, 0)
    add("tv_manche", T(secteur([(.05, 0), (9, 0), (13, 5), (14.5, 25), (14.5, 70), (10, 88), (10, 94), (13, 102), (11, 108), (.05, 108)], n=48, mod=lambda R, z, t: np.where((R > 13.9), R - .9 * (1 + np.cos(6 * t)) / 2, R))), "rouge", l, e); add("tv_gaine", T(lisse([(3.1, 108.1), (4.6, 108.1), (4.6, 210), (3.1, 210)], .4, 24)), "jaune", l, e); add("tv_lame", T(secteur([(.05, 108.1), (3, 108.1), (3, 216), (2.2, 226), (.05, 226)], n=20)), "acier", l, e)
    # clé plate gainée
    l = "Clé plate gainée"; o = (-46, 0, 0); X = "difference(){hull(){translate([-5,-95])square([10,1]);translate([-6.5,66])square([13,1]);}translate([-20,-99])square([40,1]);}"; add("cp_gaine", bouge(plat("offset(3)offset(-1)union(){translate([-7,-108])square([14,166]);translate([0,-104])circle(10);}", 0, 10), o), "rouge", l, (-5, 0, 0)); add("cp_acier", bouge(plat("difference(){union(){translate([0,82])circle(17);translate([-6,59.6])square([12,16]);}rotate(-15)translate([0,82+0])translate([21,3.5])translate([-6.6,-4])square([13.2,30]);}", 1.5, 7), o), "acier", l, (-5, 0, 0))
    # cliquet et douille gainés
    l = "Cliquet et douille gainés"; o = (8, 0, 0); K = lambda M: bouge(M, o); add("cl_corps", K(mouler(lambda p: uni(8, arrondi2(np.hypot(p[:, 0], p[:, 1] - 78) - 20, np.abs(p[:, 2] - 24) - 11, 4), np.linalg.norm(np.maximum(np.abs(np.c_[p[:, 0], p[:, 1] + 16, p[:, 2] - 24]) - [4, 90, 2], 0), axis=1) - 8 - 2.2 * np.clip((-p[:, 1] - 10) / 40, 0, 1)), (-24, -122, 8), (24, 101, 40), 1.7, .05, 40)), "rouge", l, (4, 0, 14))
    add("cl_levier", K(bouge(lisse([(0, 35.1), (12, 35.1), (12, 38), (0, 38)], .4, 32), (0, 78, 0))), "jaune", l, (4, 0, 14)); add("douille", K(bouge(lisse([(10.5, 0), (14, 0), (14, 12.8), (0, 12.8), (0, 9), (8, 9), (9, 1.5), (10.5, 1.5)], .5, 36), (0, 78, 0))), "orange", l, (4, 0, 0))
    # pince universelle
    l = "Pince universelle à manches isolés"; o = (78, -8, 0); mir = miroir_a; Bn = lambda s, z0, z1: plat(f"scale([{s},1])difference(){{polygon([[0.2,100],[7,100],[12,72],[13,52],[8,40],[-9,28],[-13,12],[-8,8],[2,26],[0.2,52]]);translate([0,40])circle(4);}}", z0, z1 - z0)
    add("pi_m1", bouge(Bn(1, 8.1, 13), o), "acier", l, (12, 0, 0)); add("pi_m2", bouge(Bn(-1, 3, 7.9), o), "acier", l, (12, 0, 0)); add("pi_axe", bouge(lisse([(0, 2.4), (3.9, 2.4), (3.9, 14), (0, 14)], .4, 20), (o[0], o[1] + 40, 0)), "acier_noir", l, (12, 0, 0))
    for s, z in ((1, 5.5), (-1, 10.6)): C, _ = courbe([(s * 11, 16, z), (s * 21, -4, 8), (s * 27, -40, 8), (s * 22, -80, 8), (s * 17, -112, 8)], 40); add(f"pi_g{s + 1}", bouge(sens(tube(C, np.r_[4.2, np.linspace(5.6, 7.4, 34), 7.6, 7.6, 7, 6, 4], 14)), o), "rouge", l, (12, 0, 0))
    add("marques", reunir(double_triangle(-46, -40, 9, 10.1), ecrit("1000 V", 4, -46, -52, 10.1, "c", 12), double_triangle(8, -30, 9, 36), ecrit("1000 V", 4.2, 8, -42, 36)), "encre", "Marquage : double triangle et 1000 V", (-5, 0, 0)); return R

# ================================================================ capuchons et obturateurs
def capuchons():
    F = "capuchons_obturateurs"; R = []; add = lambda n, M, m, l, e=(0, 0, 0): R.append((F, n, M, m, e, l))
    # prise haute tension à deux broches, bouche vers -b, et son capuchon
    def c0(p): return np.maximum(uni(3, boite(p, (-36, 0, 1), (36, 52, 41), 7), boite(p, (-22, 40, 6), (22, 84, 36), 9)), -boite(p, (-30, -5, 6), (30, 30, 36), 6))
    l = "Connecteur haute tension débranché"; o = (-20, 14, 0); add("prise", bouge(mouler(c0, (-37, -1, 0), (37, 86, 42), 1.7, .05, 40), o), "orange", l); add("broches", bouge(reunir(*[suivant(lisse([(0, 0), (4.5, 0), (4.5, 26), (0, 26)], .8, 24), (x, 30.2, 21), (0, -1, 0)) for x in (-14, 14)]), o), "cuivre", l)
    add("cables", reunir(*[cable([(o[0] + x, 98, 21), (o[0] + x, 118, 17), (o[0] + x * 1.3, 138, 9)], 7, 16, 14) for x in (-10, 10)]), "orange", l)
    def c1(p): return np.maximum(uni(2, boite(p, (-41, -16, -.0), (41, 12, 46), 8), boite(p, (-12, -30, 14), (12, -8, 32), 6)), -boite(p, (-36.4, -11, .6), (36.4, 30, 41.4), 7))
    add("capuchon", bouge(mouler(c1, (-42, -31, 0), (42, 13, 47), 1.6, .05, 40), o), "rouge", "Capuchon isolant pour connecteur", (0, -34, 0))
    # obturateurs ronds emboîtés sur l'établi
    l = "Obturateurs de bornes, plusieurs diamètres"
    for i, (r, x, y) in enumerate(((22, -56, -78), (17, -8, -80), (12.5, 30, -78), (9, 58, -78))): h = r * 1.3 + 6; add(f"obt{i}", bouge(lisse([(r - 2, 0), (r, 0), (r, h - 6), (r + 3, h - 5), (r + 3, h), (0, h), (0, h - 2.4), (r - 2, h - 2.4)], .8, 40), (x, y, 0)), ("rouge", "rouge", "rouge", "rouge")[i], l)
    # gaines isolantes de cosse
    l = "Capuchon souple de cosse"; C = lisse([(8, 0), (11, 0), (11, 40), (15, 48), (15, 74), (13, 78), (0, 78), (0, 75), (12, 75), (12, 48), (8, 40)], 1, 36); add("cosse0", suivant(C, (55, 0, 15), (0, 1, 0)), "acier_noir", l, (8, 0, 0)); add("cosse1", suivant(C, (55, -8 + 98, 15), (0, 1, 0)), "rouge", l, (8, 0, 0)); return R

# ================================================================ panneaux explicatifs (éclaté seulement)
def cadenas_plat(x, y, s, z):
    return plat(f"translate([{x},{y}])scale({s}){{translate([-19,-34])square([38,36]);}}", z, 9), plat(f"translate([{x},{y}])scale({s})difference(){{translate([0,12])union(){{circle(15);translate([-15,-12])square([30,12]);}}translate([0,12])circle(9.5);translate([-9.5,-1])square([19,13]);}}", z, 6), plat(f"translate([{x},{y - 14 * s}])scale({s}){{circle(4);translate([-1.8,-11])square([3.6,11]);}}", z + 9.05, .5)
def pastille(t, x, y, z, r=13.): return (bouge(secteur([(.05, z), (r, z), (r, z + .8), (.05, z + .8)], n=36), (x, y, 0)), ecrit(t, r * 1.15, x, y - r * .57, z + .85))
def panneau_ordre():
    F = "cadenas_etiquette"; l = "Panneau : l'ordre de la consignation"; R = []; X, Y, W, H = -608., -592., 872., 290.; z = 5.05; add = lambda n, m, k: R.append((F, "g_o_" + n, bouge(m, (X, Y, 0)), k, (0, 0, 0), l)); add("fond", plaque(0, W, 0, H, .05, 5, 8, .8), "panneau")
    T = [ecrit("CONSIGNER : TOUJOURS DANS CET ORDRE", 19, 18, H - 34, 5.02, "g")]; N = []; cx = [109 + 218 * i for i in range(4)]; tx = (("SÉPARER", "contact coupé, 12 V débranchée,", "sectionneur retiré"), ("CONDAMNER", "cadenas, étiquette,", "clé gardée sur soi"), ("ATTENDRE", "décharge des condensateurs :", "délai du constructeur"), ("VÉRIFIER", "l'absence de tension,", "appareil testé avant et après"))
    for i, (t, u, v) in enumerate(tx): x = cx[i]; N.append(pastille(str(i + 1), x - 84, 68, z)); T += [ecrit(t, 17, x - 64, 60, 5.02, "g"), ecrit(u, 10.5, x - 97, 34, 5.02, "g", 198), ecrit(v, 10.5, x - 97, 15, 5.02, "g", 198)]
    add("pastilles", reunir(*[n[0] for n in N]), "rouge"); ve = []; ro = []
    add("cases", reunir(*[plaque(x - 100, x + 100, 92, 238, 5.01, 5.6, 6, .1) for x in cx]), "blanc"); z = 5.65
    # 1 : la poignée quitte son embase
    x = cx[0]; add("s_or", plat(f"translate([{x + 28},{165}])difference(){{union(){{translate([-26,-30])square([40,60]);translate([14,-22])square([34,44]);}}translate([20,-13])square([18,26]);}}", z, 14), "orange"); add("s_cu", plat(f"for(y=[-16,10])translate([{x - 18},{165}+y])square([20,6]);", z, 9), "cuivre")
    add("s_gr", plat(f"translate([{x - 88},{122}])difference(){{square([42,86]);for(y=[25,51])translate([18,y])square([30,10]);}}", z, 14), "gris"); ro.append(fleche([(x - 30, 222), (x + 50, 222)], 11, z))
    # 2 : cadenas et étiquette
    a, b, c = cadenas_plat(cx[1] - 38, 166, 1.55, z); add("c_corps", a, "rouge"); add("c_anse", b, "acier"); add("c_trou", c, "encre"); x = cx[1] + 48; add("e_carte", plaque(x - 38, x + 38, 104, 214, z, z + 1.2, 6, .2), "jaune"); T += [ecrit("NE PAS", 11, x, 184, z + 1.3), ecrit("MANŒUVRER", 9.5, x, 168, z + 1.3, "c", 70), *[rect(x - 30, x + 30, y, y + 1, z + 1.3) for y in (150, 134, 118)]]
    # 3 : horloge et condensateur qui se vide
    x = cx[2] - 42; add("h_cercle", bouge(secteur([(40, z), (47, z), (47, z + 9), (40, z + 9)], n=60), (x, 164, 0)), "acier_noir"); add("h_fond", bouge(secteur([(.05, z), (39.8, z), (39.8, z + 1), (.05, z + 1)], n=60), (x, 164, 0)), "panneau"); T += [trait([(x + 34 * np.sin(q), 164 + 34 * np.cos(q)), (x + 38 * np.sin(q), 164 + 38 * np.cos(q))], 2.4, z + 1.05) for q in np.radians(np.arange(0, 360, 30))]; ro += [trait([(x, 164), (x, 194)], 4, z + 2), trait([(x, 164), (x + 18, 174)], 5, z + 2)]
    x = cx[2] + 52; T += [ecrit("U", 13, x - 36, 206, z), trait([(x - 36, 200), (x - 36, 118), (x + 42, 118)], 2.4, z)]; q = np.linspace(0, 1, 24); add("courbe", trait([(x - 34 + 70 * t, 121 + 76 * np.exp(-4.2 * t)) for t in q], 5, z + .3), "orange")
    # 4 : source connue, circuit, source connue
    for i, (t, u, k) in enumerate((("source connue", "OK", "voyant"), ("circuit du véhicule", "0 V", "bleu"), ("source connue", "OK", "voyant"))): y = 204 - 42 * i; x = cx[3]; add(f"v_{i}", plaque(x + 36, x + 92, y - 14, y + 18, z, z + 1.4, 6, .2), k); N.append((None, ecrit(u, 15, x + 64, y - 5.5, z + 1.5))); T.append(ecrit(t, 11, x - 90, y - 3.5, z, "g", 116))
    ro += [fleche([(cx[3] - 40, 204 - 42 * i - 12), (cx[3] - 40, 204 - 42 * i - 29)], 7, z) for i in (0, 1)]
    add("numeros", reunir(*[n[1] for n in N]), "encre_claire"); add("rouge", reunir(*ro), "rouge"); add("texte", reunir(*T), "encre"); return R
def panneau_couches():
    F = "gants_isolants"; l = "Panneau : les couches du gant"; R = []; X, Y, W, H = 278., -592., 330., 290.; add = lambda n, m, k: R.append((F, "g_c_" + n, bouge(m, (X, Y, 0)), k, (0, 0, 0), l)); add("fond", plaque(0, W, 0, H, .05, 5, 8, .8), "panneau"); T = [ecrit("LES COUCHES DU GANT", 17, 16, H - 34, 5.02, "g", 290)]; N = []; k = .5
    for i, (M, m, t, u) in enumerate(((gant(-2.2, -70, .1, 30), "coton", "SOUS-GANT", "coton, facultatif"), (gant(0, -180, 1, 40), "latex", "GANT ISOLANT", "seul à isoler"), (gant(3.5, -72, .55, 40), "cuir", "SURGANT", "contre la coupure"))):
        x = 62 + 106 * i; P = M[0] * [k, k, k * .8] + [x + 6, 138, 5.1]; add(f"g{i}", (P, M[1]), m); N.append(pastille(str(i + 1), x - 38, 228, 5.05, 10)); T += [ecrit(t, 11.5, x, 26, 5.02, "c", 98), ecrit(u, 10, x, 10, 5.02, "c", 98)]
    add("pastilles", reunir(*[n[0] for n in N]), "rouge"); add("numeros", reunir(*[n[1] for n in N]), "encre_claire"); add("texte", reunir(*T), "encre"); return R
def etabli():
    P, T = flacon(np.array([(-14, 1244, 1214, 22, 0), (-12.5, 1250, 1220, 24, 0), (-1.5, 1250, 1220, 24, 0), (-.05, 1246, 1216, 22, 0)], float), 8); return [("etabli", "plan", (np.c_[P[:, 1], -P[:, 0], P[:, 2]], T), "etabli", (0, 0, 0), None)]

ENS = [gants, surgants, ecran_, tapis, vat, isolement, cadenas, coffret, balisage, isoles, capuchons, perche, panneau_ordre, panneau_couches, etabli]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; S, G, B = {}, {}, {}
    for f in ENS:
        k = f.__name__; F = f"{RC}/{k}.pkl"
        if not os.path.exists(F) or any(k.startswith(v) for v in voulu): t = time.time(); r = f(); pickle.dump(r, open(F, "wb")); print(f"{k}: {sum(len(x[2][1]) for x in r)} triangles, {time.time() - t:.0f} s", flush=True)
        (a, b), (a1, b1) = LIEU.get(k, ((0, 0), (0, 0)))
        for p, n, m, mat, e, l in pickle.load(open(F, "rb")):
            q = k.strip("_"); S[f"ht_{q}_{n}"] = M = poser(m, a, b, 0); g = {"call": f"ht_{q}_{n}();", "mat": f"{TH}_{mat}", "explode": vers(e[0] + a1 - a, e[1] + b1 - b, e[2])}
            if l: g["label"] = l
            if n.startswith("g_"): g["variante"] = True
            else: B.setdefault(p, []).append(M[0])
            G.setdefault(p, []).append(g)
    print("total", sum(len(m[1]) for m in S.values()), "triangles")
    open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write(f"// Fichier produit par outils/{TH}_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()))
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json"); d = json.load(open(J))
    for p in d["pieces"]:
        P = np.vstack(B[p["id"]]); p["geo"] = G.pop(p["id"]); p["explode"] = [0, 0, 0]
        if not p.get("contexte"): p["ancre"] = [round(float(P[:, i].min() + P[:, i].max()) / 2) for i in (0, 1)] + [round(float(P[:, 2].max())) + 4]
    assert not G, G.keys(); open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
