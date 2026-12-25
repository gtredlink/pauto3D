#!/usr/bin/env python3
"""Outils de la vue « outillage_diagnostic » : écrit scad/outillage_diagnostic_formes.scad et la géométrie (« geo ») du manifeste.

    python3 outils/outillage_diagnostic_formes.py             # pièces du cache comprises
    python3 outils/outillage_diagnostic_formes.py multimetre  # refait seulement les outils dont le nom commence ainsi

Outils posés à plat sur l'établi (z = 0), face vers le haut ; repère de chaque outil : a à droite, b vers le fond, c vers le haut.
Chaque outil renvoie des lignes (fiche, morceau, maillage, matériau, déplacement à l'éclaté (a, b, c), étiquette)."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module, compact
from outillage_outils import *
ICI = os.path.dirname(os.path.abspath(__file__)); CACHE = os.path.expanduser("~/.cache/outillage_diagnostic_formes.pkl"); TH = "outillage_diagnostic"
LIEU = {"chargeur": (-430, 165), "tablette": (-120, 165), "oscillo": (190, 165), "batterie": (-470, -110), "multimetre": (-300, -125), "pince": (-140, -125), "interface": (-5, -60), "lampe": (118, -100), "endoscope": (235, -115)}     # (droite, fond) du centre
AV, AR = np.array([0, -150, 0]), np.array([0, 170, 0])                            # à l'éclaté, le rang avant avance et le rang arrière recule

# déplacements à l'éclaté qui remplacent ceux des outils : chaque couche monte et recule, pour que l'afficheur reste visible sous la façade
ECLATE = {("tablette", "Coque arrière"): (0, 0, 50), ("tablette", "Accumulateur lithium-ion"): (0, 6, 82), ("tablette", "Carte électronique"): (0, 16, 118), ("tablette", "Écran tactile"): (0, 30, 158), ("tablette", "Façade"): (0, 92, 240),
          ("oscillo", "Carte d'acquisition et entrées BNC"): (0, 12, 100), ("oscillo", "Écran"): (0, 26, 145), ("oscillo", "Façade et commandes"): (0, 84, 225),
          ("multimetre", "Carte et contacts du sélecteur"): (0, 8, 95), ("multimetre", "Afficheur"): (0, -4, 122), ("multimetre", "Façade et douilles de sécurité"): (0, 98, 222), ("multimetre", "Sélecteur rotatif"): (0, 98, 262),
          ("pince", "Coque arrière"): (0, 0, 38), ("pince", "Piles"): (0, 0, 54), ("pince", "Carte électronique"): (0, 6, 80), ("pince", "Afficheur"): (0, 6, 108), ("pince", "Façade et sélecteur"): (0, 14, 165), ("pince", "Noyau magnétique feuilleté"): (0, 130, 110), ("pince", "Capteur à effet Hall (dans l'entrefer)"): (0, 112, 140),
          ("batterie", "Afficheur"): (0, 14, 130), ("batterie", "Façade et touches"): (0, 80, 196), ("endoscope", "Écran"): (0, 16, 140), ("endoscope", "Façade et touches"): (0, 78, 226), ("interface", "Aide-mémoire du brochage"): (0, -70, 0)}
def ecran(L, a0, a1, b0, b1, c, e=3.):
    """dalle vitrée ; L : [(couleur, maillage...)] ; renvoie (dalle, {couleur: maillage})"""
    D = {}
    for k, m in L: D.setdefault(k, []).append(m)
    return plaque(a0, a1, b0, b1, c - e, c, 1.5, .3, 4), {k: reunir(*v) for k, v in D.items()}
def haut(M, c): return M[0] + [0, 0, c], M[1]
def boutons(L, c, h=1.8): return reunir(*[plaque(a - w / 2, a + w / 2, b - l / 2, b + l / 2, c + .03, c + h, min(w, l) * .3, .5, 4) for a, b, w, l in L])
def vis_dos(P, c, L=9): V = [vis((a, b, c), (0, 0, 1), 2.7, L) for a, b in P]; return reunir(*[x[0] for x in V])

def tablette():
    W, L, H, g = 258, 174, 25, 3.; D = boitier(contour(W, L, 13), W, L, H, 12, [fenetre(-104, 104, -68, 68, 3)], 5, 2.2, g, fenetre(-W / 2 + 7, W / 2 - 7, -L / 2 + 7, L / 2 - 7, 9), 1.25, .03)
    c = H - 2.4; t = []; A = lambda k, m: t.append((k, m))
    A("bleu", rect(-104, 104, 54, 68, c)); A("blanc", ecrit("DIAGNOSTIC MOTEUR : 2 DÉFAUTS", 5.6, -99, 58.2, c + .1, "g")); A("vert", ecrit("CAN 500 kbit/s", 4.4, 99, 58.8, c + .1, "d"))
    for i, (d, x, y) in enumerate((("P0301", "Raté d'allumage détecté, cylindre 1", "ambre"), ("P0420", "Efficacité du catalyseur trop faible, rangée 1", "ambre"))):
        b = 34 - 19 * i; A("fond", rect(-100, 100, b - 1.5, b + 14.5, c)); A(y, rect(-100, -97, b - 1.5, b + 14.5, c + .05)); A(y, ecrit(d, 8, -93, b + 2.6, c + .1, "g")); A("blanc", ecrit(x, 5, -57, b + 4, c + .1, "g", 152))
    A("gris", ecrit("RATÉS PAR CYLINDRE", 4, -99, 4.5, c + .1, "g"))
    for i, n in enumerate((37, 1, 0, 2)): A("ambre" if i == 0 else "vert", rect(-94 + 24 * i, -80 + 24 * i, -50, -49 + n * 1.18, c)); A("blanc", ecrit(str(i + 1), 5, -87 + 24 * i, -59, c + .1)); A("blanc", ecrit(str(n), 4, -87 + 24 * i, -47.4 + n * 1.18, c + .1)) if n < 30 else A("blanc", ecrit(str(n), 4, -72, -10, c + .1))
    for i, (x, y) in enumerate((("Régime", "812 tr/min"), ("Batterie", "14,1 V"), ("Liquide", "89 °C"), ("Avance", "8 °"))): A("gris", ecrit(x, 4.8, 14, -7 - 14 * i, c + .1, "g")); A("blanc", ecrit(y, 6, 99, -7.5 - 14 * i, c + .1, "d")); A("fond", rect(14, 99, -11.4 - 14 * i, -10.9 - 14 * i, c))
    dal, tx = ecran(t, -106, 106, -70, 70, c - .02); pc, no, me, cu = carte(-118, 118, -77, 77, 13.6, 3, [(-60, 60, -45, 45)], 26, 1.6)
    R = [("tablette", "gaine", D["gaine"], "gaine_bleue", (0, 0, 0), "Gaine antichoc surmoulée"), ("tablette", "dos", D["dos"], "coque", (0, 0, 55), "Coque arrière"),
         ("tablette", "accu", reunir(plaque(-62, -1, -46, 46, 3, 11.6, 3, .8), plaque(1, 62, -46, 46, 3, 11.6, 3, .8)), "accu", (0, 0, 95), "Accumulateur lithium-ion"), ("tablette", "accu_b", reunir(rect(-52, -11, 30, 40, 11.62), rect(11, 52, 30, 40, 11.62), rect(-8, 8, 46.2, 51, 6, 3)), "encre_claire", (0, 0, 95), "Accumulateur lithium-ion")]
    for n, m, k in (("circuit", pc, "circuit"), ("puces", no, "puce"), ("metal", me, "etain"), ("pistes", cu, "piste")): R.append(("tablette", n, m, k, (0, 0, 135), "Carte électronique"))
    R.append(("tablette", "dalle", dal, "ecran", (0, 0, 185), "Écran tactile")); R += [("tablette", "t_" + k, m, "e_" + k, (0, 0, 185), "Écran tactile") for k, m in tx.items()]
    R.append(("tablette", "face", D["face"], "coque", (0, 0, 235), "Façade")); R.append(("tablette", "touche", boutons([(116, 0, 9, 26), (116, 24, 9, 9), (116, -24, 9, 9)], H), "bouton", (0, 0, 235), "Façade")); return [(p, n, haut(m, g), k, AR + np.array(e), l) for p, n, m, k, e, l in R]

def ondes(a0, a1, bc, bk, c):
    """capteur de régime inductif sur couronne 60 - 2 dents, et capteur de came à effet Hall"""
    x = np.linspace(0, 1, 380); th = x * 15.; lac = (th > 8.25) & (th < 10.25); y = np.sin(2 * np.pi * th) * np.where(lac, .0, 1.); am = np.where((th >= 7.25) & (th <= 8.25) | (th >= 10.25) & (th <= 11.25), 1.35, 1.); y = np.where(lac, 0, y * am)
    k = np.r_[0, np.nonzero(np.abs(np.diff(y, 2)) > 2e-4)[0] + 1, len(x) - 1]; return trait(np.c_[a0 + (a1 - a0) * x, bk + 13 * y][k], .9, c, .15), trait([(a0, bc), (a0 + .32 * (a1 - a0), bc), (a0 + .322 * (a1 - a0), bc + 22), (a0 + .83 * (a1 - a0), bc + 22), (a0 + .832 * (a1 - a0), bc), (a1, bc)], .9, c, .15)
def oscillo():
    W, L, H, g = 240, 160, 34, 3.; D = boitier(contour(W, L, 12), W, L, H, 18, [fenetre(-108, 70, -58, 62, 3)], 5, 2.2, g, fenetre(-W / 2 + 7, W / 2 - 7, -L / 2 + 7, L / 2 - 7, 9), 1.25, .03)
    c = H - 2.4; t = []; A = lambda k, m: t.append((k, m)); a0, a1, b0, b1 = -104, 66, -42, 50
    for i in range(11): A("grille", rect(a0 + 17 * i - .15, a0 + 17 * i + .15, b0, b1, c, .06))
    for i in range(9): A("grille", rect(a0, a1, b0 + 11.5 * i - .15, b0 + 11.5 * i + .15, c, .06))
    y, k = ondes(a0, a1, 18, -14, c + .1); A("ambre", y); A("cyan", k)
    A("ambre", ecrit("A  5 V/div  RÉGIME (inductif)", 4, a0, -52.5, c + .1, "g", 84)); A("cyan", ecrit("B  2 V/div  ARBRE À CAMES", 4, a1, -52.5, c + .1, "d", 78)); A("blanc", ecrit("2 ms/div", 4.4, a1, 54, c + .1, "d")); A("vert", ecrit("DÉCLENCHÉ", 4.4, a0, 54, c + .1, "g"))
    dal, tx = ecran(t, -110, 72, -60, 64, c - .02); pc, no, me, cu = carte(-112, 112, -72, 72, 20, 8, [(-95, 95, 48, 72)], 28, 2)
    R = [("oscilloscope", "gaine", D["gaine"], "gaine_ardoise", (0, 0, 0), "Gaine antichoc surmoulée"), ("oscilloscope", "dos", D["dos"], "coque", (0, 0, 50), "Coque arrière"), ("oscilloscope", "accu", plaque(-60, 60, -40, 30, 3, 17, 3, .8), "accu", (0, 0, 50), "Coque arrière")]
    for n, m, k in (("circuit", pc, "circuit"), ("puces", no, "puce"), ("metal", me, "etain"), ("pistes", cu, "piste")): R.append(("oscilloscope", n, m, k, (0, 0, 105), "Carte d'acquisition et entrées BNC"))
    B, I, C1, C2 = [], [], [], []
    for i in range(4): o = (-75 + 50 * i, L / 2 + g + .1, 20.8); m, j = bnc(); B.append(suivant(m, o, (0, 1, 0))); I.append(suivant(j, o, (0, 1, 0))); (C1, C2, C1, C2)[i].append(suivant(tore(8.4, .9, .9, n=30, m=8), o, (0, 1, 0)))
    bl = pave((0, 66, 24), (190, 12, 4.6), .6); R += [("oscilloscope", "bnc", reunir(*B, bl), "nickel", (0, 0, 105), "Carte d'acquisition et entrées BNC"), ("oscilloscope", "bnc_i", reunir(*I), "encre_claire", (0, 0, 105), "Carte d'acquisition et entrées BNC")]
    R.append(("oscilloscope", "dalle", dal, "ecran", (0, 0, 155), "Écran")); R += [("oscilloscope", "t_" + k, m, "e_" + k, (0, 0, 155), "Écran") for k, m in tx.items()]
    R.append(("oscilloscope", "face", D["face"], "coque", (0, 0, 205), "Façade et commandes")); R.append(("oscilloscope", "touches", boutons([(82 + 16 * (i % 2), 46 - 15 * (i // 2), 12, 9) for i in range(8)], H), "bouton", (0, 0, 205), "Façade et commandes")); R.append(("oscilloscope", "molette", bouge(bouton_rotatif(12, 9), (90, -38, H + .05)), "bouton", (0, 0, 205), "Façade et commandes"))
    R = [(p, n, haut(m, g), k, AR + np.array(e), l) for p, n, m, k, e, l in R]
    o = np.array([-75, L / 2 + g + .1, 23.8]); f = suivant(bague([(7.6, 3), (8.6, 3), (8.6, 17), (7, 19), (5, 21), (3.6, 36), (0, 36), (0, 16), (7.6, 16)], r=.6, n=28, k=2), o, (0, 1, 0)); q = (168, 32, 9.3)
    cb = cable([o + [0, 35, 0], o + [0, 62, -8], (-40, 158, 3), (60, 150, 3), (160, 128, 3), (178, 90, 4), q], 2.4); so = suivant(bague([(0, 0), (3, 0), (5.6, 5), (6, 30), (6, 62), (9, 63), (9, 65.5), (5, 67), (3.4, 86), (1.6, 90), (0, 90)], r=.8, n=28), q, (0, -1, 0)); po = suivant(secteur([(0, 90.1), (.9, 90.1), (.7, 98), (0, 101)], n=12), q, (0, -1, 0))
    p = pince_croco(44, 11); M = lambda m: bouge(tourner(m, -80), (196, -48, 7.4)); ma = cable([(174, -2, 7), (190, -5, 8), (195, -18, 7.4), (193, -30, 7.4)], 1.2, 8, 30); e = AR + [40, 0, 30]
    return R + [("oscilloscope", n, m, k, e, "Sonde de mesure et pince de masse") for n, m, k in (("s_bnc", f, "nickel"), ("s_cable", reunir(cb, ma), "cable_noir"), ("s_corps", so, "gaine_ardoise"), ("s_pointe", reunir(po, M(p["haut"]), M(p["bas"]), M(p["axe"])), "nickel"), ("s_iso", M(p["iso"]), "iso_noir"))]

def multimetre():
    W, L, H, g = 86, 184, 42, 2.6; J = [-30, -10, 10, 30]; bj = -73; kn = (0, -9)
    D = boitier(contour(W, L, 13, 3), W, L, H, 22, [fenetre(-34, 34, 36, 76, 3), rond(*kn, 5)] + [rond(a, bj, 6.25) for a in J], 5, 2, g, fenetre(-W / 2 + 6, W / 2 - 6, -L / 2 + 6, L / 2 - 6, 10), 1.12, .02, trous_dos=[fenetre(-20, 20, 16, 74, 3)])
    c = H - 2.2; F = "multimetre"; t = [("lcd", ecrit("12,64", 21, 8, 44, c + .1, "c", 52)), ("lcd", ecrit("V", 9, 25, 46, c + .1)), ("lcd", ecrit("CC", 4.6, 27, 60, c + .1)), ("lcd", ecrit("AUTO", 4, -29, 69, c + .1, "g")), ("lcd", ecrit("TRMS", 4, 29, 69, c + .1, "d"))]
    t[0] = ("lcd", ecrit("12,64", 21, -7, 43, c + .1, "c", 50)); t.append(("lcd", rect(-29, 29, 39.4, 40, c, .1))); t += [("lcd", rect(-29 + 1.9 * i, -28.2 + 1.9 * i, 40.6, 41.8, c, .1)) for i in range(20)]
    dal, tx = ecran(t, -36, 36, 34, 78, c - .02); z = H + .02; N = []
    for i, x in enumerate(("OFF", "V~", "V=", "mV", "Ω", "A", "mA")): q = np.radians(150 - 50 * i); N.append(ecrit(x, 4.6, kn[0] + 30.5 * np.cos(q), kn[1] + 29 * np.sin(q) - 2.3, z))
    N += [ecrit(x, 3.6, a, bj + 9.5, z) for x, a in zip(("10 A", "mA", "COM", "V Ω"), J)]; N.append(ecrit("CAT III 1000 V", 3.6, 20, -56, z, "c", 32)); N.append(ecrit("CAT IV 600 V", 3.6, -20, -56, z, "c", 32))
    pc, no, me, cu = carte(-38, 38, -86, 86, 20.4, 5, [(-26, 26, -35, 17), (-38, 38, -86, -60), (-36, 36, 34, 78)], 18, 2); V = 22.1; KR = [secteur([(r, V), (r + 2.4, V), (r + 2.4, V + .15), (r, V + .15)], a, a + 38, 60) for r in (9, 14, 19) for a in range(0, 360, 51)]
    pu = [suivant(bague([(5.72, 0), (6.15, 0), (6.15, 19.6), (7.6, 19.7), (7.6, 20.9), (5.72, 20.9)], r=.15, n=30, k=2), (a, bj, H - 19.6 + .02), (0, 0, 1)) for a in J]; po = [suivant(bague([(2.15, 0), (3.2, 0), (3.2, 15), (2.15, 15)], r=.2, n=20, k=1), (a, bj, 22.4), (0, 0, 1)) for a in J]
    fc, fm = zip(fusible((-18, -52, 14.6), (1, 0, 0), 32, 5), fusible((18, -36, 14.6), (1, 0, 0), 38, 5)); p1, p2, p3 = pile9v(0, 40, 2.6); E = 1
    R = [(F, "gaine", D["gaine"], "gaine_jaune", (0, 0, 0), "Gaine antichoc surmoulée"), (F, "dos", D["dos"], "coque", (0, 0, 45), "Coque arrière"), (F, "trappe", plaque(-19.6, 19.6, 16.4, 73.6, .1, 1.9, 3, .4), "coque_claire", (0, 0, 22), "Trappe de pile"),
         (F, "pile", p1, "puce", (-78, 0, 62), "Pile 9 V (6LR61)"), (F, "pile_b", p2, "piste", (-78, 0, 62), "Pile 9 V (6LR61)"), (F, "pile_c", p3, "nickel", (-78, 0, 62), "Pile 9 V (6LR61)"), (F, "fus", reunir(*fc), "ceramique", (72, 0, 75), "Fusibles à haut pouvoir de coupure"), (F, "fus_m", reunir(*fm), "nickel", (72, 0, 75), "Fusibles à haut pouvoir de coupure")]
    for n, m, k in (("circuit", pc, "circuit"), ("puces", no, "puce"), ("metal", reunir(me, *po), "etain"), ("pistes", reunir(cu, *KR), "piste")): R.append((F, n, m, k, (0, 0, 100), "Carte et contacts du sélecteur"))
    R.append((F, "dalle", dal, "fond_lcd", (0, 0, 150), "Afficheur")); R += [(F, "t_" + k, m, "encre", (0, 0, 150), "Afficheur") for k, m in tx.items()]
    R += [(F, "face", D["face"], "coque", (0, 0, 185), "Façade et douilles de sécurité"), (F, "marques", reunir(*N), "encre_claire", (0, 0, 185), "Façade et douilles de sécurité"), (F, "douilles", reunir(pu[0], pu[1], pu[3]), "iso_rouge", (0, 0, 185), "Façade et douilles de sécurité"), (F, "douille_n", pu[2], "iso_noir", (0, 0, 185), "Façade et douilles de sécurité"),
          (F, "touches", boutons([(-27 + 18 * i, 28.6, 13, 6) for i in range(4)], H), "bouton", (0, 0, 185), "Façade et douilles de sécurité"), (F, "bouton", bouge(bouton_rotatif(20.5, 9), (*kn, H + .05)), "bouton", (0, 0, 225), "Sélecteur rotatif"), (F, "repere", bouge(tourner(rect(-.8, .8, 9, 16.5, 9.1), -40), (*kn, H + .02)), "encre_claire", (0, 0, 225), "Sélecteur rotatif")]
    R = [(p, n, haut(m, g), k, AV + np.array(e), l) for p, n, m, k, e, l in R]; o = H + g + 1.0
    for n, a, bb, s, x0 in (("rouge", 30, -136, 1, 58), ("noir", 10, -158, -1, 40)):
        i, m = fiche_coudee(); pp, pc_ = pointe_de_touche(); q = (x0 - 126, bb, 9.7); pl = lambda M: suivant(M, (x0 - 34, bb, 9.7), (-1, 0, 0)); xb = x0 + 58
        cb = cable([(a, bj - 29, o + 6.8), (a + 2, bj - 42, o - 4), (a + 14 + 4 * s, bj - 50, 14), (xb + 12, bb + 26, 3), (xb + 16, bb + 8, 5), (xb, bb, 9.7)], 1.9)
        e = AV + [0, -30, 0]; R += [("cordons", "iso_" + n, reunir(bouge(i, (a, bj, o)), pl(pp)), "iso_" + n, e, "Cordon " + n), ("cordons", "cable_" + n, cb, "cable_" + n, e, "Cordon " + n), ("cordons", "metal_" + n, reunir(bouge(m, (a, bj, o)), pl(pc_)), "nickel", e, "Cordon " + n)]
    return R

def pince():
    W, L, H, g = 64, 140, 34, 2.4; F = "pince_amperemetrique"; bc = -34; ba = 74.
    D = boitier(contour(W, L, 12, 2), W, L, H, 18, [fenetre(-24, 24, -56, -24, 3), rond(0, 14, 4)], 5, 2, g, fenetre(-W / 2 + 6, W / 2 - 6, -L / 2 + 6, L / 2 - 6, 9), 1.12, .02)
    c = H - 2.2; t = [("lcd", ecrit("0,03", 17, -4, -48, c + .1, "c", 32)), ("lcd", ecrit("A", 7, 19, -48, c + .1)), ("lcd", ecrit("CC", 4, 19, -38, c + .1)), ("lcd", ecrit("ZÉRO", 3.4, -21, -30, c + .1, "g")), ("lcd", rect(-21, 21, -51.6, -51, c, .1))]
    dal, tx = ecran(t, -26, 26, -58, -22, c - .02); pc, no, me, cu = carte(-28, 28, -64, 64, 18.6, 11, [(-19, 19, -4, 32), (-26, 26, -58, -22)], 16, 2); z = H + .02
    N = [ecrit(x, 4.2, 25.5 * np.cos(q), 14 + 25 * np.sin(q) - 2, z) for x, q in zip(("OFF", "40", "400", "V", "Ω"), np.radians([180, 135, 90, 45, 0]))]; KR = [secteur([(r, 20.3), (r + 2.4, 20.3), (r + 2.4, 20.45), (r, 20.45)], a, a + 50, 50) for r in (7, 12) for a in range(0, 360, 72)]
    R = [(F, "gaine", D["gaine"], "gaine_rouge", (0, 0, 0), "Gaine surmoulée"), (F, "dos", D["dos"], "coque", (0, 0, 45), "Coque arrière"), (F, "accu", reunir(*[suivant(bague([(0, -25), (5.2, -25), (5.2, 24), (2.7, 24), (2.7, 25.5), (0, 25.5)], r=.5, n=26, k=2), (a, -34, 8.2), (0, 1, 0)) for a in (-13, 0, 13)]), "piste", (0, 0, 62), "Piles")]
    for n, m, k in (("circuit", pc, "circuit"), ("puces", no, "puce"), ("metal", me, "etain"), ("pistes", reunir(cu, *KR), "piste")): R.append((F, n, m, k, (0, 0, 100), "Carte électronique"))
    R.append((F, "dalle", dal, "fond_lcd", (0, 0, 145), "Afficheur")); R += [(F, "t_" + k, m, "encre", (0, 0, 145), "Afficheur") for k, m in tx.items()]
    R += [(F, "face", D["face"], "coque", (0, 0, 180), "Façade et sélecteur"), (F, "marques", reunir(*N), "encre_claire", (0, 0, 180), "Façade et sélecteur"), (F, "touches", boutons([(-16, -15.5, 12, 5.4), (0, -15.5, 12, 5.4), (16, -15.5, 12, 5.4)], H), "bouton", (0, 0, 180), "Façade et sélecteur"), (F, "bouton", bouge(bouton_rotatif(16, 8), (0, 14, H + .05)), "bouton", (0, 0, 205), "Façade et sélecteur"), (F, "repere", bouge(tourner(rect(-.7, .7, 7, 13, 8.1), 45), (0, 14, H + .02)), "encre_claire", (0, 0, 205), "Façade et sélecteur")]
    r0, r1 = 25., 38.; b0 = ba + g + .6 + r1; zc = H / 2
    def mors(p):
        a, b, cc = p.T; q = np.hypot(a, b - b0); an = arrondi2(np.abs(q - (r0 + r1) / 2) - (r1 - r0) / 2, np.abs(cc - zc) - 12, 3); return arrondi2(an, .15 - a, .6)
    m = mouler(lambda p: np.maximum(mors(p), -(mors(p) + 2.)), (0, b0 - r1, zc - 12), (r1, b0 + r1, zc + 12), 1.1, .015, 40); no_ = [bouge(secteur([(28, -7), (35, -7)] + [x for i in range(7) for x in ((35, -5.2 + 2 * i), (34.7, -5.1 + 2 * i), (34.7, -4.9 + 2 * i), (35, -4.8 + 2 * i))] + [(28, 8)], -85, 85, 74), (0, b0, zc - .5))]
    mir = lambda M: (M[0] * [-1, 1, 1], M[1][:, ::-1]); hs = pave((0, b0 + 31.5, zc), (2.6, 5, 8), .3); hp = reunir(*[pave((x, b0 + 31.5 + y, zc - 7), (.5, .5, 6)) for x in (-.6, .6) for y in (-1.2, 1.2)]); hs = reunir(hs, hp)
    R += [(F, "mors_d", m, "gaine_rouge", (38, 0, 35), "Mâchoires isolantes"), (F, "mors_g", mir(m), "gaine_rouge", (-38, 0, 35), "Mâchoires isolantes"), (F, "noyau", reunir(no_[0], mir(no_[0])), "noyau", (0, 0, 95), "Noyau magnétique feuilleté"), (F, "hall", hs, "puce", (0, 22, 125), "Capteur à effet Hall (dans l'entrefer)")]
    lev = plaque(-W / 2 - g - 7, -W / 2 - g - .4, 34, 62, 8, 26, 2.5, 1.2); R.append((F, "levier", lev, "bouton", (-26, 0, 0), "Levier d'ouverture"))
    return [(p, n, haut(bouge(m, (0, bc, 0)), g), k, AV + np.array(e), l) for p, n, m, k, e, l in R]

def interface():
    W, L, H = 54, 90, 27; F = "interface_obd"; zc = 13.5; D = boitier(contour(W, L, 8, 2), W, L, H, zc, [fenetre(-10, 10, 24, 27.5, 1.5)], 5, 2, 0, None, 1.12, .015); f, b = fiche_obd(); p = prise_obd(); pl = lambda M, d: bouge(M, (0, -L / 2 - .05 + d, zc))
    pc, no, me, cu = carte(-23, 23, -40, 40, 11, 21, [(-20, 20, -40, -28)], 18, 2); z = H + .02; e0 = np.array([0, 0, 0])
    R = [(F, "dos", D["dos"], "coque", (0, 0, 0), "Demi-coque inférieure")] + [(F, n, m, k, (0, 0, 48), "Carte et transmetteurs de bus") for n, m, k in (("circuit", pc, "circuit"), ("puces", no, "puce"), ("metal", me, "etain"), ("pistes", cu, "piste"))]
    R += [(F, "face", D["face"], "coque", (0, 0, 95), "Demi-coque supérieure et témoins"), (F, "bandeau", plaque(-19, 19, -30, 18, z, z + .5, 4, .1), "gaine_bleue", (0, 0, 95), "Demi-coque supérieure et témoins"), (F, "texte", reunir(ecrit("OBD", 11, 0, -4, z + .5), ecrit("12 V", 7, 0, -20, z + .5)), "encre_claire", (0, 0, 95), "Demi-coque supérieure et témoins"), (F, "led", reunir(*[plaque(a - 2.2, a + 2.2, 24.6, 26.9, H - 1.6, H + .3, .8, .2, 3) for a in (-6.5, 0, 6.5)]), "e_vert", (0, 0, 95), "Demi-coque supérieure et témoins"),
          (F, "fiche", pl(f, 0), "iso_noir", (0, -42, 0), "Fiche J1962 à 16 broches"), (F, "lames", pl(b, 0), "laiton", (0, -42, 0), "Fiche J1962 à 16 broches"), (F, "prise", pl(p, -1.6), "prise", (0, -88, 0), "Prise du véhicule (type A, 12 V)")]
    FI = {4: "noir", 5: "marron", 6: "jaune", 14: "vert", 7: "gris", 16: "rouge"}; T = {}
    for n, k in FI.items():
        u, v = broche(n); y = -L / 2 - 1.7 - 33; T[k] = cable([(u, y, zc + v), (u * .95, y - 14, zc + v * .8), (u * .55, y - 28, zc + v * .5 - 4), (u * .4, y - 42, 6 + v * .5)], .95, 8, 26)
    R += [(F, "fil_" + k, m, "fil_" + k, (0, -88, 0), "Prise du véhicule (type A, 12 V)") for k, m in T.items()]; R = [(p, n, haut(m, .05), k, AV + np.array(e), l) for p, n, m, k, e, l in R]
    # aide-mémoire : brochage de la prise vue de face, broche 1 en haut à gauche
    a, b, k = 0, 92, 2.5; q = lambda n: (a + ((n - 4.5) if n <= 8 else (n - 12.5)) * 4 * k, b + 10 + (4 if n <= 8 else -4) * k); c0 = 2.05; X = lambda M: M
    fo = plaque(a - 58, a + 58, b - 38, b + 40, .05, 2, 5, .3); C = np.array([(-13.7, -4.75), (13.7, -4.75), (15.8, 4.75), (-15.8, 4.75)]) * k * 1.12; C = np.vstack([C, C[:1]]) + [a, b + 10]; t = {"encre": [trait([(x, y) for x, y in C], 1.2, c0, .15), rect(a - 36, a + 36, b + 9.2, b + 10.8, c0, .15)]}
    co = {1: "gris", 4: "noir", 5: "noir", 6: "jaune", 14: "vert", 7: "bleu", 16: "rouge"}
    for n in range(1, 17): u, v = q(n); m = co.get(n, "gris"); t.setdefault("c_" + m, []).append(plaque(u - 4, u + 4, v - 4.2, v + 4.2, c0, c0 + .4, 1, .05, 3)); t.setdefault("encre" if m in ("gris", "jaune") else "clair", []).append(ecrit(str(n), 4.6, u, v - 2.3, c0 + .4))
    for i, (m, x) in enumerate((("noir", "4, 5 : masses"), ("jaune", "6 : CAN H"), ("vert", "14 : CAN L"), ("bleu", "7 : ligne K"), ("rouge", "16 : + batterie"))): u, v = a - 53 + 56 * (i % 2), b - 14 - 9 * (i // 2); t["c_" + m].append(rect(u, u + 4, v, v + 4, c0, .3)); t["encre"].append(ecrit(x, 4.4, u + 6, v, c0, "g"))
    t["encre"].append(ecrit("PRISE VUE DE FACE", 4, a + 53, b + 33.4, c0, "d")); NM = {"encre": "encre", "clair": "encre_claire", "c_gris": "etiquette_grise", "c_noir": "iso_noir", "c_jaune": "gaine_jaune", "c_vert": "etiquette_verte", "c_bleu": "gaine_bleue", "c_rouge": "iso_rouge"}
    e = AV + [0, 10, 0]; R.append((F, "carte_fond", fo, "encre_claire", e, "Aide-mémoire du brochage")); R += [(F, "carte_" + k, reunir(*v), NM[k], e, "Aide-mémoire du brochage") for k, v in t.items()]
    return [(p, n, (m[0] + [0, -238, 0] if n.startswith("carte_") else m[0] + [0, 60, 0], m[1]), k, e, l) for p, n, m, k, e, l in R]

def batterie():
    W, L, H, g = 78, 132, 27, 2.6; F = "testeur_batterie"; D = boitier(contour(W, L, 13, 3), W, L, H, 13, [fenetre(-29, 29, -4, 50, 3)], 5, 2, g, fenetre(-W / 2 + 6, W / 2 - 6, -L / 2 + 6, L / 2 - 6, 9), 1.12, .02); c = H - 2.2
    t = [("vert", rect(-29, 29, 39, 50, c)), ("noir_t", ecrit("BATTERIE BONNE", 5, 0, 42, c + .25, "c", 52))]
    for i, (x, y) in enumerate((("Tension", "12,64 V"), ("Mesuré", "612 A EN"), ("Santé", "92 %"), ("Charge", "95 %"))): b = 29.5 - 9.6 * i; t += [("gris", ecrit(x, 4.4, -26, b, c + .1, "g")), ("blanc", ecrit(y, 5.6, 26, b - .4, c + .1, "d"))]
    dal, tx = ecran(t, -31, 31, -6, 52, c - .02); pc, no, me, cu = carte(-34, 34, -60, 60, 13.4, 31, [(-31, 31, -6, 52)], 16, 2)
    R = [(F, "gaine", D["gaine"], "gaine_rouge", (0, 0, 0), "Gaine surmoulée"), (F, "dos", D["dos"], "coque", (0, 0, 45), "Coque arrière")] + [(F, n, m, k, (0, 0, 90), "Carte de mesure") for n, m, k in (("circuit", pc, "circuit"), ("puces", no, "puce"), ("metal", me, "etain"), ("pistes", cu, "piste"))] + [(F, "dalle", dal, "ecran", (0, 0, 135), "Afficheur")] + [(F, "t_" + k, m, "e_" + k if k != "noir_t" else "encre", (0, 0, 135), "Afficheur") for k, m in tx.items()]
    R += [(F, "face", D["face"], "coque", (0, 0, 175), "Façade et touches"), (F, "touches", boutons([(0, -20, 14, 9), (0, -44, 14, 9), (-21, -32, 14, 9), (21, -32, 14, 9)], H), "bouton", (0, 0, 175), "Façade et touches")]
    R = [(p, n, haut(m, g), k, AV + np.array(e), l) for p, n, m, k, e, l in R]; e = AV + [0, -30, 0]; o = (0, -L / 2 - g - .1, 15); P = pince_croco(80, 19); f = np.array(o) + [0, -26, -5]
    R += [(F, "manchon", passe_fil(o, (0, -1, 0), 3.4, 24), "iso_noir", e, "Câble et manchon"), (F, "gaine_c", cable([np.array(o) + [0, -4, 0], np.array(o) + [0, -22, 0], f + [0, -10, -3]], 3.3, 14, 16), "cable_noir", e, "Câble et manchon")]
    for n, s in (("rouge", 1), ("noir", -1)):
        q = np.array([s * 40 - 2, -168, 11.6]); an = -90 + 16 * s; d = np.array([np.cos(np.radians(an)), np.sin(np.radians(an))]); M = lambda m: bouge(tourner(m, an), q); k0 = q[:2] - d * 60; k1 = q[:2] - d * 28
        cb = [cable([f + [s * 1.6, -8, -3 + w * .5], (s * 14 + w * 2, -112, 9), (*(k1 + d * -6), 11.6 + w * 2.6), (*k1, 11.6 + w * 2.8)], 1.7, 10, 40) for w in (-1, 1)]; lab = "Pince " + n + " à quatre fils"
        R += [(F, "p_metal_" + n, reunir(M(P["haut"]), M(P["bas"])), "nickel", e, lab), (F, "p_axe_" + n, M(P["axe"]), "acier_poli", e, lab), (F, "p_iso_" + n, M(P["iso"]), "iso_" + n, e, lab), (F, "p_cable_" + n, reunir(*cb), "cable_" + n, e, lab)]
    return R

def lampe():
    F = "lampe_temoin"; z = 13.2; S = lambda M, b=0: suivant(M, (0, b, z), (0, 1, 0)); m = lambda R, Z, t: np.where((R > 9) & (Z > 8) & (Z < 62), R - .5 - .5 * np.cos(6 * t), R)
    h = secteur([(8.2, 0), (11, 0), (12, 2), (12, 6), (12, 8), (12, 20), (12, 40), (12, 62), (11, 70), (8, 78), (6, 80), (3, 80), (3, 72), (7.2, 68), (8.2, 62)], n=60, mod=m); po = bague([(0, 60.5), (5.4, 60.5), (5.4, 70), (2.9, 72.2), (2.9, 86), (1.7, 90), (1.7, 146), (.3, 160), (0, 160)], r=.5, n=24, k=2)
    am = bague([(0, 58), (1.6, 58), (1.6, 55.5), (3.6, 55), (4.4, 53), (4.4, 45), (0, 45)], r=.4, n=24, k=2); ve = bague([(0, 28), (3, 28.6), (5.4, 33), (4.6, 39), (3.9, 44.8), (0, 44.8)], r=1.8, n=28, k=4); t = np.linspace(0, 1, 100); re = sens(tube(np.c_[4.6 * np.cos(14 * np.pi * t), 4.6 * np.sin(14 * np.pi * t), 4 + 22 * t], .5, 6)); bo = secteur([(3, 0), (3, -10), (9, -10), (11.4, -8), (11.8, -.1), (8, -.1), (8, 3.6), (3, 3.6)], n=48, mod=lambda R, Z, t: np.where((R > 9) & (Z < -.2), R - .3 - .3 * np.cos(24 * t), R))
    P = pince_croco(56, 13); q = np.array([30, -92, 9.]); M = lambda x: bouge(tourner(x, -60), q); d = np.array([.5, -.866]); cb = cable([(0, -9, z), (0, -28, z - 3), (-10, -52, 4), (-16, -92, 3), (2, -122, 3), (24, -112, 3), (16, -74, 6), (*(q[:2] - d * 34), 9), (*(q[:2] - d * 20), 9)], 1.7)
    R = [("manche", S(h), "manche", (0, 0, 0), "Manche transparent"), ("pointe", S(po), "acier_poli", (0, 45, 0), "Pointe d'acier"), ("culot", S(am), "laiton", (0, 0, 42), "Ampoule 12 V (culot à vis)"), ("verre", S(ve), "e_ambre", (0, 0, 42), "Ampoule 12 V (culot à vis)"), ("ressort", S(re), "nickel", (0, 0, 80), "Ressort de contact"), ("bouchon", S(bo), "iso_noir", (0, -28, 0), "Cordon et pince de masse"), ("cordon", cb, "cable_noir", (0, -28, 0), "Cordon et pince de masse"), ("croco", reunir(M(P["haut"]), M(P["bas"]), M(P["axe"])), "nickel", (0, -28, 0), "Cordon et pince de masse"), ("croco_i", M(P["iso"]), "iso_noir", (0, -28, 0), "Cordon et pince de masse")]
    return [(F, n, m, k, AV + np.array(e), l) for n, m, k, e, l in R]

def endoscope():
    W, L, H, g = 86, 176, 30, 2.6; F = "endoscope"; D = boitier(contour(W, L, 14, 4), W, L, H, 15, [fenetre(-35, 35, 8, 72, 3)], 5, 2, g, fenetre(-W / 2 + 6, W / 2 - 6, -L / 2 + 6, L / 2 - 6, 9), 1.12, .02); c = H - 2.2; K = lambda r0, r1, a, b, h: bouge(secteur([(r0, 0), (r1, 0), (r1, .12), (r0, .12)], n=44), (a, b, c + h))
    t = [("cylindre", K(0, 29.5, 0, 40, .02)), ("piston", K(0, 25, 0, 38.5, .16)), ("suie", K(8.4, 9.6, -10.5, 45, .3)), ("suie", K(8.4, 9.6, 10.5, 45, .3)), ("suie", K(6.6, 7.8, -8.5, 25.5, .3)), ("suie", K(6.6, 7.8, 8.5, 25.5, .3)), ("blanc", ecrit("CYL. 1", 4.4, -33, 66, c + .4, "g")), ("vert", ecrit("DEL 80 %", 3.6, 33, 10, c + .4, "d"))]
    dal, tx = ecran(t, -37, 37, 6, 74, c - .02); pc, no, me, cu = carte(-36, 36, -80, 80, 15.4, 41, [(-37, 37, 6, 74)], 16, 2)
    R = [(F, "gaine", D["gaine"], "gaine_ardoise", (0, 0, 0), "Gaine surmoulée"), (F, "dos", D["dos"], "coque", (0, 0, 45), "Coque arrière"), (F, "accu", plaque(-24, 24, -70, -8, 2.6, 13.6, 3, .8), "accu", (0, 0, 62), "Accumulateur")] + [(F, n, m, k, (0, 0, 100), "Carte électronique") for n, m, k in (("circuit", pc, "circuit"), ("puces", no, "puce"), ("metal", me, "etain"), ("pistes", cu, "piste"))]
    R += [(F, "dalle", dal, "ecran", (0, 0, 150), "Écran")] + [(F, "t_" + k, m, "e_" + k, (0, 0, 150), "Écran") for k, m in tx.items()] + [(F, "face", D["face"], "coque", (0, 0, 190), "Façade et touches"), (F, "touches", boutons([(-22, -8, 14, 9), (22, -8, 14, 9), (-22, -44, 14, 9), (22, -44, 14, 9)], H), "bouton", (0, 0, 190), "Façade et touches"), (F, "molette", bouge(bouton_rotatif(12, 6), (0, -26, H + .05)), "bouton", (0, 0, 190), "Façade et touches")]
    R = [(p, n, haut(m, g), k, AV + np.array(e), l) for p, n, m, k, e, l in R]; o = np.array([0, L / 2 + g + .1, 17.6]); S = lambda M: suivant(M, o, (0, 1, 0)); e = AV + [0, 0, 0]
    ec = S(secteur([(3.6, 0), (11, 0), (11, 3), (11, 14), (8, 17), (6, 30), (3.6, 30)], n=60, mod=lambda R_, Z, t: np.where((R_ > 10) & (Z > 2) & (Z < 15), R_ - .5 - .5 * np.cos(20 * t), R_))); u = np.radians(np.linspace(200, 565, 26)); co = [(118 + 52 * np.cos(x), 8 + 52 * np.sin(x), 3.6 + 7.4 * i / 25) for i, x in enumerate(u)]
    ch = [o + [0, 20, 0], o + [2, 44, -3], (22, 146, 8), (56, 132, 4), (62, 80, 3.6), (59, 30, 3.6)] + co[1:] + [(66, -52, 7.5), (78, -90, 4.6), (100, -112, 4.4)]; g1 = cable(ch, 3.4, 12, 210); d = np.array([32., -14, 0]); d /= np.linalg.norm(d); tt = lambda M: suivant(M, (100, -112, 4.4), d)
    R += [(F, "ecrou", ec, "bouton", e, "Sonde semi-rigide"), (F, "sonde", g1, "cable_noir", e, "Sonde semi-rigide"), (F, "tete", tt(bague([(0, -1), (4.2, -1), (4.2, 32), (3.6, 33), (3.6, 32.2), (0, 32.2)], r=.3, n=30, k=2)), "acier_poli", e, "Sonde semi-rigide"), (F, "tete_v", tt(bague([(0, 32.3), (3.4, 32.3), (3.4, 32.9), (0, 32.9)], r=.1, n=24, k=1)), "ecran", e, "Sonde semi-rigide")]
    mr = [suivant(bague([(4.3, 0), (5.2, 0), (5.2, 14), (4.3, 14)], r=.2, n=28, k=2), (122, -78, 5.4), (0, 1, 0)), sens(tube([(122, -64.5, 10), (122, -56, 10), (122, -50, 7)], .7, 8)), suivant(bague([(0, 0), (6, 0), (6, 1), (0, 1)], r=.2, n=32, k=2), (122, -45, 6.6), (0, -.5, .86))]
    R.append((F, "miroir", reunir(*mr), "acier_poli", e, "Miroir d'angle")); k = 4.; Q = (150, -178, 0.05); G = lambda M: bouge((M[0] * k, M[1]), Q); la = "Tête de caméra (agrandie 4 fois)"      # Ø 8,4 mm réel
    led = [(2.75 * np.cos(x), 2.75 * np.sin(x)) for x in np.radians(np.arange(6) * 60 + 30)]; anc = secteur([(1.55, 9.2), (3.7, 9.2), (3.7, 9.6), (1.55, 9.6)], n=48)
    for n, m, q, dz in (("g_tube", bague([(3.85, 0), (4.2, 0), (4.2, 12), (3.85, 12)], r=.12, n=60, k=2), "acier_poli", 0), ("g_capteur", reunir(pave((0, 0, 7.6), (3.4, 3.4, .4), .05), secteur([(0, 5.9), (3.7, 5.9), (3.7, 7.3), (0, 7.3)], n=40)), "circuit", 62), ("g_puce", pave((0, 0, 8), (2.2, 2.2, .3)), "ecran", 62), ("g_objectif", bague([(.75, 8.3), (1.45, 8.3), (1.45, 10.7), (1, 10.7), (.75, 10.3)], r=.1, n=40, k=2), "nickel", 84), ("g_lentille", bague([(0, 9.4), (.7, 9.4), (.7, 10), (.4, 10.3), (0, 10.4)], r=.1, n=30, k=2), "ecran", 84),
                         ("g_led_c", anc, "circuit", 108), ("g_led", reunir(*[pave((x, y, 9.85), (1, 1, .45), .08) for x, y in led]), "e_blanc", 108), ("g_verre", bague([(0, 11), (3.8, 11), (3.8, 11.6), (0, 11.6)], r=.08, n=60, k=2), "verre", 138)): R.append((F, n, G(m), q, AV + [0, 0, dz], la))
    return R

def chargeur():
    W, D_, H = 228, 150, 92; F = "mainteneur_tension"; c0 = 6.; zc = c0 + H / 2; dv = lambda M, b: base(M, (0, b, zc), (1, 0, 0), (0, 0, 1), (0, -1, 0)); y0, y1 = -D_ / 2, D_ / 2
    def cap(p):
        a, b, c = p.T; q = rr2(a, c - zc, W / 2, H / 2, 9); d = np.maximum(np.abs(q + .8) - .8, np.abs(b) - D_ / 2 + 5); d = np.maximum(d, c0 + 3 - c)
        for i in range(9): d = np.maximum(d, -np.maximum(rr2(np.abs(a) - 70, b + 48 - 12 * i, 22, 2, 1.9), c0 + H - 9 - c))
        return d
    ca = mouler(cap, (-W / 2, y0, c0 + 3), (W / 2, y1, c0 + H), 1.15, .008, 60); fd = plaque(-W / 2 + 2, W / 2 - 2, y0 + 5, y1 - 5, c0 + .1, c0 + 2.6, 3, .4)
    pn = lambda b0, ep, tr: mouler(lambda p: np.maximum(arrondi2(rr2(p[:, 0], p[:, 2] - zc, W / 2 + 2.5, H / 2 + 2.5, 11), np.abs(p[:, 1] - b0) - ep / 2, 1.6), -tr(p)), (-W / 2 - 3, b0 - ep / 2, zc - H / 2 - 3), (W / 2 + 3, b0 + ep / 2, zc + H / 2 + 3), 1.5, .012, 60)
    av = pn(y0 + 1.2, 7, lambda p: np.maximum(rr2(p[:, 0] + 38, p[:, 2] - zc - 12, 58, 22, 3), p[:, 1] - y0 - 20)); fx = 55.; ar = pn(y1 - 1.2, 7, lambda p: np.maximum(np.minimum(np.hypot(p[:, 0] - fx, p[:, 2] - zc) - 33, 1e9), -np.minimum(np.abs(np.mod(np.hypot(p[:, 0] - fx, p[:, 2] - zc), 8) - 4) - 1, np.minimum(np.abs(p[:, 0] - fx), np.abs(p[:, 2] - zc)) - 1.6)))
    t = [("vert", ecrit("13,6 V", 17, -91, 9, .3, "g", 50)), ("vert", ecrit("42 A", 17, 14, 9, .3, "d", 38)), ("blanc", ecrit("MAINTIEN DE TENSION", 5, -38, -3, .3, "c", 100)), ("ambre", rect(-90, -20, -6.8, -5.4, .2, .1)), ("gris", rect(-20, 14, -6.8, -5.4, .2, .1))]; dal, tx = ecran(t, -95.6, 19.6, -9.6, 33.6, .1); fr = y0 + .3
    vf = lambda M: dv(M, fr); bt = [plaque(38 + 24 * i, 56 + 24 * i, 18, 30, 0, 5, 3, .7, 4) for i in range(3)]; mq = [ecrit("CHARGE", 4.2, 47, 11, .2, "c", 19), ecrit("MAINTIEN", 4.2, 71, 11, .2, "c", 21), ecrit("ARRÊT", 4.2, 95, 11, .2, "c", 19), ecrit("+", 12, 62, -33, .2), ecrit("-", 12, 14, -33, .2)]; fp = y0 - 2.35
    A0 = (0, 0, 0); L_ = "Façade et afficheur"; R = [("fond", fd, "tole", A0, "Châssis et étage de puissance"), ("pieds", reunir(*[bouge(bague([(0, 0), (9, 0), (10, 6), (0, 6)], r=.8, n=30, k=2), (a, b, 0)) for a in (-95, 95) for b in (-55, 55)]), "iso_noir", A0, "Châssis et étage de puissance")]
    z = c0 + 4.6; pc, no, me, cu = carte(-106, 106, -64, 52, z, 51, [(-90, -20, -40, 30), (0, 80, -50, 30)], 24, 3); to = bague([(14, 0), (31, 0), (31, 26), (14, 26)], r=8, n=60, k=4); bo = [sens(tube(np.array([(13, 0, -1), (13, 0, 27), (32.4, 0, 27), (32.4, 0, -1)]) @ np.array([[np.cos(x), np.sin(x), 0], [-np.sin(x), np.cos(x), 0], [0, 0, 1]]), 1.3, 6, ferme=True)) for x in np.radians(np.arange(0, 360, 14))]
    ra = [pave((40, -47 + 0, z + 5), (74, 4, 3.4))] + [pave((8 + 8 * i, -10, z + 24), (1.6, 70, 40), .3) for i in range(9)] + [pave((40, -10, z + 3.6), (74, 70, 4), .3)]; cd = [bouge(bague([(0, 0), (9, 0), (9, 34), (7.6, 35.4), (0, 35)], r=.8, n=30, k=2), (a, b, z + 1.7)) for a, b in ((-98 + 4, 42), (-72, 42), (-50, 42), (94, 38), (94, 14))]
    R += [("circuit", pc, "circuit", (0, 0, 0), "Châssis et étage de puissance"), ("puces", no, "puce", A0, "Châssis et étage de puissance"), ("metal", me, "etain", A0, "Châssis et étage de puissance"), ("pistes", cu, "piste", A0, "Châssis et étage de puissance"), ("tore", bouge(to, (-55, -5, z + 3.4)), "noyau", A0, "Châssis et étage de puissance"), ("bobine", bouge(reunir(*bo), (-55, -5, z + 3.4)), "cuivre", A0, "Châssis et étage de puissance"), ("radiateur", reunir(*ra), "alu", A0, "Châssis et étage de puissance"), ("condens", reunir(*cd), "accu", A0, "Châssis et étage de puissance")]
    pa = [bague([(0, 0), (11, 0), (11, 12), (0, 12)], r=1.5, n=36, k=3)]
    for i in range(7):
        x = 2 * np.pi * i / 7; s = np.linspace(0, 1, 8); P = np.vstack([np.c_[(10.5 + 19 * s) * np.cos(x + .5 * s + dx), (10.5 + 19 * s) * np.sin(x + .5 * s + dx), np.full(8, z_)] for dx, z_ in ((0, 1.5), (.45, 10.5), (.5, 10.5), (.05, 1.5))]); T = [q for j in range(7) for k in range(4) for q in ([k * 8 + j, ((k + 1) % 4) * 8 + j, ((k + 1) % 4) * 8 + j + 1], [k * 8 + j, ((k + 1) % 4) * 8 + j + 1, k * 8 + j + 1])] + [[0, 16, 8], [0, 24, 16], [7, 15, 23], [7, 23, 31]]; pa.append(sens((P, np.array(T))))
    vt = lambda M: base(M, (fx, y1 - 18.8, zc), (1, 0, 0), (0, 0, 1), (0, -1, 0)); ck = sens(fondre_cadre()); R += [("helice", vt(bouge(reunir(*pa), (0, 0, -12))), "iso_noir", (0, 70, 0), "Ventilateur et panneau arrière"), ("cadre_v", vt(bouge(ck, (0, 0, -13))), "coque_claire", (0, 70, 0), "Ventilateur et panneau arrière"), ("arriere", ar, "coque", (0, 110, 0), "Ventilateur et panneau arrière")]
    ps = arc_poignee(W, c0 + H); R += [("capot", ca, "capot", (0, 0, 130), "Capot ajouré"), ("poignee", ps, "coque", (0, 0, 130), "Capot ajouré")]; e = (0, -75, 0)
    R += [("facade", av, "coque", e, L_), ("dalle", vf(dal), "ecran", e, L_)] + [("t_" + k, vf(m), "e_" + k, e, L_) for k, m in tx.items()] + [("touches", dv(reunir(*bt), fp), "bouton", e, L_), ("marques", dv(reunir(*mq), fp), "encre_claire", e, L_)]
    P = pince_croco(112, 27)
    for n, a, s in (("noir", 14, -1), ("rouge", 62, 1)):
        x = a + (17 if s > 0 else -15); o = np.array([x, fp - .05, zc - 26.]); an = 0 if s > 0 else 180; d = np.array([s, 0.]); q = np.array([x + s * 96, -137, 15.7]); M = lambda m: bouge(tourner(m, an), q)
        cb = cable([o + [0, -3, 0], o + [0, -20, -1], (x + s * 8, -124, 17), (x + s * 30, -136, 15.7), (*(q[:2] - d * 34), 15.7)], 4.6, 16, 60); eb = (0, -75, 0)
        R += [("c_manchon_" + n, passe_fil(o, (0, -1, 0), 4.7, 22), "iso_noir", eb, "Câble et pince " + n[:5]), ("c_cable_" + n, cb, "cable_" + n, eb, "Câble et pince " + n), ("c_metal_" + n, reunir(M(P["haut"]), M(P["bas"])), "cuivre", eb, "Câble et pince " + n), ("c_axe_" + n, M(P["axe"]), "acier_poli", eb, "Câble et pince " + n), ("c_iso_" + n, M(P["iso"]), "iso_" + n, eb, "Câble et pince " + n)]
    R = [(n, m, k, e, l if not n.startswith("c_manchon") else "Câble et pince " + n[10:]) for n, m, k, e, l in R]; return [(F, n, m, k, AR + np.array(e), l) for n, m, k, e, l in R]
def fondre_cadre():
    f = lambda p: np.maximum(np.maximum(prisme(p, rr2(p[:, 0], p[:, 1], 36, 36, 6), 0, 14, .8), 32 - np.hypot(p[:, 0], p[:, 1])), 2.2 - np.hypot(np.abs(p[:, 0]) - 30.5, np.abs(p[:, 1]) - 30.5)); return mouler(f, (-36, -36, 0), (36, 36, 14), 1.3, .015, 40)
def arc_poignee(W, h):
    C, _ = courbe([(-62, 0, h + .1), (-60, 0, h + 14), (-46, 0, h + 25), (0, 0, h + 27), (46, 0, h + 25), (60, 0, h + 14), (62, 0, h + .1)], 50); return reunir(sens(tube(C, 6, 16)), *[bouge(bague([(0, 0), (11, 0), (11, 2.4), (0, 2.4)], r=.8, n=30, k=2), (a, 0, h + .05)) for a in (-62, 62)])

def etabli():
    P, T = flacon(np.array([(-14, 1004, 574, 22, 0), (-12.5, 1010, 580, 24, 0), (-1.5, 1010, 580, 24, 0), (-.05, 1006, 576, 22, 0)], float), 10); return [("etabli", "plan", poser((np.c_[P[:, 1], -P[:, 0], P[:, 2]], T), -65, -15, 0), "etabli", (0, 0, 0), None)]

OUTILS = [interface, tablette, multimetre, pince, oscillo, batterie, lampe, endoscope, chargeur, etabli]
def leger(n, m):
    """retire les sommets inutiles des grands morceaux ; textes gardés tels quels"""
    if len(m[1]) < 900 or n.startswith(("t_", "marques", "carte_", "metal", "puces")): return m
    e = .5 if n == "gaine" else .16 if n.startswith(("mors", "face", "dos", "capot", "facade", "arriere", "prise")) else .05
    return compact(*alleger(*compact(*m), e, 60))
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for f in OUTILS:
        k = f.__name__
        if k in M and not any(k.startswith(v) for v in voulu) and "--tout" not in sys.argv: continue
        t = time.time(); M[k] = [(p, n, leger(n, m), *r) for p, n, m, *r in f()]; print(f"{k}: {sum(len(r[2][1]) for r in M[k])} triangles, {time.time() - t:.0f} s", flush=True); pickle.dump(M, open(CACHE, "wb"))
    S, G = {}, {}
    for f in OUTILS:
        k = f.__name__; a, b = LIEU.get(k, (0, 0))
        for p, n, m, mat, e, l in M[k]:
            if k != "etabli": m = poser(m, a, b, 0)
            if (k, l) in ECLATE: e = (AR if k in ("tablette", "oscillo") else AV) + np.array(ECLATE[k, l])
            if k == "pince" and n.startswith("mors"): e = AV + np.array([38 if n[-1] == "d" else -38, 130, 45])
            if k == "multimetre" and n.startswith("fus"): e = AV + np.array([60, -6, 75])
            S[f"odg_{k}_{n}"] = m; g = {"call": f"odg_{k}_{n}();", "mat": mat if mat in ("acier_poli",) else f"{TH}_{mat}", "explode": vers(*e)}
            if l: g["label"] = l
            if n.startswith("g_"): g["variante"] = True
            G.setdefault(p, []).append(g)
    print("total", sum(len(m[1]) for m in S.values()), "triangles")
    txt = "// Fichier produit par outils/outillage_diagnostic_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()); open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write(txt)
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json")
    if os.path.exists(J):
        d = json.load(open(J))
        for p in d["pieces"]: p["geo"] = G.pop(p["id"]); p["explode"] = [0, 0, 0]
        assert not G, G.keys(); t = json.dumps(d, ensure_ascii=False, indent=1); open(J, "w").write(t)
if __name__ == "__main__": main()
