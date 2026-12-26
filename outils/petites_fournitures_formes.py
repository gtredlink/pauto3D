#!/usr/bin/env python3
"""Petites fournitures (vue « petites_fournitures ») : écrit scad/petites_fournitures_formes.scad et la géométrie (« geo ») du manifeste.

    COEURS=4,5 python3 outils/petites_fournitures_formes.py            # ensembles du cache compris
    COEURS=4,5 python3 outils/petites_fournitures_formes.py fusibles   # refait seulement les ensembles dont le nom commence ainsi

Fournitures en bacs à compartiments ou posées sur l'établi (z = 0), agrandies de 1,3 à 3,5 fois selon l'objet.
À l'éclaté seulement (variantes) : code couleur des fusibles et étapes d'un sertissage.
Repère d'un ensemble : a vers la droite, b vers le fond de l'établi, c vers le haut (mm)."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module
from outillage_outils import *
from outillage_serrage_formes import ressort_, fleche, etabli
from outillage_moteur_formes import cyl_, ann, plat
ICI = os.path.dirname(os.path.abspath(__file__)); TH = "petites_fournitures"; RC = os.path.expanduser("~/.cache/" + TH); os.makedirs(RC, exist_ok=True)
CA = (-432, -144, 144, 432); LM, LE = (335, 0, -335), (398, 158, -82)           # colonnes ; rangs montés, rangs éclatés
NOMS = ["colliers_vis", "colliers_oreille", "colliers_plastique", "fusibles", "cosses", "gaines", "rubans", "joints", "visserie", "goupilles", "ampoules", "abrasifs"]
LIEU = {n: ((CA[i % 4], LM[i // 4]), (CA[i % 4], LE[i // 4])) for i, n in enumerate(NOMS)}
H = (0, 0, 1); A_ = (1, 0, 0); B_ = (0, 1, 0); BM = (0, -1, 0); AM = (-1, 0, 0); D0 = (0, 0, 0)
def serie(F):
    R = []
    def add(n, m, k, e=D0, l=None): R.append((F, n, m, k, e, l))
    return R, add
def tour(P, o=D0, d=H, n=40): return suivant(secteur(P, n=n), o, d)
def anneau(r0, r1, z0, z1, o=D0, d=H, n=48): return tour([(r0, z0), (r1, z0), (r1, z1), (r0, z1)], o, d, n)
def filet(r, z0, z1, p=2., n=24, h=None):
    """tige filetée : gorges annulaires, axe z"""
    h = h or p * .55; P = [(.05, z0), (r - h, z0)]; z = z0
    while z + p <= z1 - .01: P += [(r, z + p * .45), (r, z + p * .55), (r - h, z + p)]; z += p
    return secteur(P + [(.05, P[-1][1])], n=n)
def hexa(s, h, o=D0, d=H, rt=0): return suivant(cad(f"difference(){{intersection(){{cylinder(r={s / 1.732:.3f},h={h},$fn=6);cylinder(r1={s * .66:.3f},r2={s * .5:.3f}+{h}*.1,h={h}*1.0+1.2);}}" + (f"translate([0,0,-1])cylinder(r={rt},h={h + 4});" if rt else "") + "}", 32), o, d)
def bac(add, W, L, ha=(), hb=(), titre=None, k="bac", h=15., c="bac_texte"):
    """bac à compartiments ; ha : cloisons (a, b0, b1), hb : cloisons (b, a0, a1)"""
    t = f"difference(){{linear_extrude({h})offset(5)square([{W - 10},{L - 10}],center=true);translate([0,0,2])linear_extrude({h})offset(3)square([{W - 10},{L - 10}],center=true);}}"
    t += "".join(f"translate([{a - .7},{b0},1])cube([1.4,{b1 - b0},{h - 4}]);" for a, b0, b1 in ha) + "".join(f"translate([{a0},{b - .7},1])cube([{a1 - a0},1.4,{h - 4}]);" for b, a0, a1 in hb)
    if titre: t += f"translate([{-W / 2 + 3},{-L / 2 - 17},0])linear_extrude(5)offset(3)offset(-3)square([{W - 6},19]);"; add("titre", ecrit(titre, 10.5, 0, -L / 2 - 14, 5.02, large=W - 30), c)
    add("bac", cad(t, 24), k)
W0, L0 = 268., 196.
def fils(o, L, r=2.3, n=7): return [(o[0], o[1] + (0 if i == 0 else 2.06 * r * np.cos(i * np.pi / 3)), o[2] + (0 if i == 0 else 2.06 * r * np.sin(i * np.pi / 3))) for i in range(n)]

# ================================================================ colliers à vis : bande perforée, boîtier, vis sans fin ; collier à tourillons
def colliers_vis():
    R, add = serie("colliers_vis"); V, T, C = "Collier à vis, bande crantée", "Collier à tourillons", "Tuyau et embout"
    def collier(i, x, y, z, r, w, e, eb):
        n = int(r * 2 * np.pi / 5.2); add(f"bande{i}", bouge(cad(f"difference(){{linear_extrude({w})difference(){{circle({r + 1.5});circle({r});}}for(i=[0:{n - 1}])rotate(360/{n}*i)rotate([0,90,0])translate([{-w * .5},0,{r - 1}])rotate(12)cube([{w * .52},1.9,5],center=true);}}", 90), (x, y, z)), "acier", e, V)
        q = r + 1.6; h = w + 3; yb = -q; add(f"boitier{i}", cad(f"translate([{x},{y},{z - 1.5}])difference(){{translate([-11,{-q - 12.5},0])cube([22,12.4,{h}]);translate([-20,{-q - 6.6},{h / 2}])rotate([0,90,0])cylinder(r=4.9,h=40);translate([-7,{-q - 14},-1])cube([14,4.5,{h + 2}]);}}", 32), "chrome", (e[0], e[1] - eb, e[2]), V)
        o = (x - 10.5, y - q - 6.6, z - 1.5 + h / 2); add(f"vis{i}", reunir(suivant(filet(4.6, 0, 21.6, 2.6), o, A_), suivant(cad("difference(){cylinder(r=6.4,h=7,$fn=6);translate([-8,-.8,4.6])cube([16,1.6,4]);}", 24), (o[0] + 23.2, o[1], o[2]), A_), tour([(.05, 0), (6.8, 0), (6.8, 1.4), (.05, 1.4)], (o[0] + 21.7, o[1], o[2]), A_, 24)), "chrome", (e[0] + 30, e[1] - eb, e[2]), V)
    o = (-68, 20, 0); add("tuyau", tour([(39, 0), (47, 0), (47, 40), (39, 40)], o, H, 64), "caoutchouc", l=C); add("embout", rond_([(35, 16), (38.8, 16), (38.8, 24), (38.8, 46), (41.5, 49), (38.8, 52), (38.8, 72), (35, 72)], o), "alu", (0, 0, 66), C)
    collier(0, *o[:2], 18, 47.1, 14, (0, 0, 36), 16); collier(1, 40, 62, 1.6, 26, 12, D0, 14); collier(2, 102, 58, 1.6, 17, 10, D0, 12)
    # collier à tourillons : bande pleine, deux boucles, vis en T, ressort et écrou
    x, y, r, z = 66, -36, 36, 1.; a = 16; P = lambda s: np.array([x + s * 13., y - r - 7, z + 10])
    add("tb_bande", reunir(bouge(secteur([(r, 0), (r + 1.4, 0), (r + 1.4, 20), (r, 20)], -90 + a, 270 - a, 72), (x, y, z)), *[cad(f"translate([{x + s * 13},{y - r - 7},{z}])difference(){{cylinder(r=6.2,h=20);translate([0,0,-1])cylinder(r=4.7,h=30);translate([0,0,10])cube([30,8,9],center=true);}}", 28) for s in (-1, 1)]), "acier", l=T)
    add("tb_tour", reunir(*[cad(f"translate([{x + s * 13},{y - r - 7},{z}])difference(){{cylinder(r=4.6,h=20);translate([-20,0,10])rotate([0,90,0])cylinder(r=2.7,h=40);}}", 28) for s in (-1, 1)]), "laiton", l=T)
    q = (x - 24, y - r - 7, z + 10); add("tb_vis", reunir(suivant(filet(2.6, 3.1, 64, 1.7, 18), q, A_), tour([(.05, 0), (5, 0), (5, 3), (.05, 3)], q, A_, 6)), "chrome", (-26, 0, 0), T); add("tb_ecrou", reunir(hexa(9, 6, (x + 28, q[1], q[2]), A_, 2.75), anneau(2.75, 6, 0, 1.2, (x + 20, q[1], q[2]), A_, 28)), "chrome", (22, 0, 0), T)
    return R
def rond_(P, o=D0, d=H, r=1., n=48): return suivant(bague(P, r=r, n=n, k=3), o, d)

# ================================================================ colliers à oreille, colliers élastiques
def colliers_oreille():
    R, add = serie("colliers_oreille"); O, S = "Colliers à oreille", "Colliers élastiques"
    def oreille(r, w, e=1.3, deux=False, serre=False):
        q = (5, 7, 11) if not serre else (2.2, 6.5, 12); f = f"translate([0,{r}])polygon([[{-q[0]},-2],[{-q[1]},{q[2]}],[{q[1]},{q[2]}],[{q[0]},-2]]);"; g = lambda d: "union(){" + f"circle({r + e - d});" + "".join(f"rotate({a})offset(delta={-d})offset(1.2)offset(-1.2){f}" for a in ((0, 180) if deux else (0,))) + "}"
        return cad(f"linear_extrude({w})difference(){{{g(0)}{g(e)}}}", 80)
    for i, (x, y, r, w, d) in enumerate(((-92, 48, 32, 10, 0), (-94, -42, 24, 8, 0), (-38, -62, 17, 8, 0), (-22, 52, 20, 8, 1))): add(f"oreille{i}", bouge(oreille(r, w, deux=d), (x, y, .1)), "acier", (0, 0, 10 * i if i < 3 else 0), O)
    # en place sur un soufflet : oreille pincée
    o = (-38, -8, 0)
    def elastique(r, w, e=1.7):
        t = lambda a, z0, z1: suivant(pave(((r + 8), 0, (z0 + z1) / 2), (17, e, z1 - z0), .3), D0, H) if 0 else (pave((r + 8, 0, (z0 + z1) / 2), (16.5, e, z1 - z0), .3))
        A = [secteur([(r, 0), (r + e, 0), (r + e, w), (r, w)], 12, 348, 72)]
        for a, z0, z1 in ((9, 0, w * .44), (-9, w * .56, w)): A.append(tourner(t(a, z0, z1), a))
        return reunir(*[tourner(m, -90) for m in A])
    for i, (x, y, r, w, k) in enumerate(((74, 50, 36, 15, "acier_noir"), (52, -44, 24, 13, "acier_noir"), (106, -44, 18, 12, "ressort"))): add(f"elast{i}", bouge(elastique(r, w), (x, y, .1)), k, (0, 0, 0), S)
    x, y = 74, 50; add("durite", tour([(27, 0), (35.8, 0), (35.8, 30), (27, 30)], (x, y, 0), H, 56), "caoutchouc", (0, 0, 0), "Durite de refroidissement")
    R[:] = [(f, n, bouge(m, (0, 0, 8)) if n == "elast0" else m, k, (0, 0, 48) if n == "elast0" else e, l) for f, n, m, k, e, l in R]; return R

# ================================================================ colliers en plastique
def colliers_plastique():
    R, add = serie("colliers_plastique"); C, F, S = "Colliers de câblage", "Faisceau maintenu", "Colliers à pied sapin"
    def lien(L, w=5.): return reunir(cad(f"difference(){{translate([{-w * .9},0,0])cube([{w * 1.8},8,6]);translate([{-w * .55},2.4,-1])cube([{w * 1.1},2.2,9]);}}linear_extrude(1.5)polygon([[{-w / 2},-.05],[{w / 2},-.05],[{w / 2},{-L + 16}],[{w * .2},{-L}],[{-w * .2},{-L}],[{-w / 2},{-L + 16}]]);", 12), *[pave((0, -14 - 2.6 * i, 1.65), (w * .6, 1.1, .35)) for i in range(int((L - 40) / 2.6))])
    for i, x in enumerate((-122, -110, -98, -86, -74)): add(f"noir{i}", bouge(lien(176), (x, 86, .1)), "noir", l=C)
    for i, x in enumerate((-58, -46, -34)): add(f"nat{i}", bouge(lien(130, 4.4), (x, 86, .1)), "naturel", l=C)
    # faisceau : sept fils le long de a, deux liens fermés
    o = (58, 40, 15.); P = fils(o, 0, 3.4); K = ("rouge", "bleu", "noir", "vert", "jaune", "brun", "blanc")
    for (x, y, z), k in zip(P, K): add("fil_" + k, tour([(.05, -72), (3.4, -72), (3.4, 72), (.05, 72)], (o[0], y, z), A_, 16), k, l=F)
    for i, x in enumerate((26, 92)):
        r = 10.6; add(f"lien{i}", reunir(tour([(r, -2.5), (r + 1.4, -2.5), (r + 1.4, 2.5), (r, 2.5)], (x, o[1], o[2]), A_, 48), pave((x, o[1] - 3, o[2] + r + 4.6), (8, 8, 6), .6), pave((x, o[1] + 4.6, o[2] + r + 5), (4.6, 7, 1.4), .2)), "noir", (0, 0, 34), F)
    for i, x in enumerate((0, 34, 68, 102)):
        y = -18; add(f"sapin{i}", reunir(bouge(lien(74, 4.6), (x, y, .1)), tour([(.05, 6.2), (8, 6.2), (8.6, 8), (4, 9.4)] + [p for j in range(4) for p in ((2.4, 10 + 4 * j), (5.4 - .4 * j, 12 + 4 * j), (2.4, 13 + 4 * j))] + [(.05, 27)], (x, y + 4, 0), H, 20)), "noir", l=S)
    return R

# ================================================================ fusibles : assortiment en bac, deux fusibles ouverts
CF = {"5": "beige", "7,5": "brun", "10": "rouge", "15": "bleu", "20": "jaune", "25": "blanc", "30": "vert", "40": "orange", "50": "rouge", "60": "bleu"}
def fus2d(w, hb, H_, s, bw): return f"translate([{-w / 2},{H_ - hb * .36}])square([{w},{hb * .36}]);translate([{-w / 2 + .7},{H_ - hb}])square([{w - 1.4},{hb * .7}]);", "".join(f"polygon([[{x - bw / 2},{H_ - hb - .03}],[{x + bw / 2},{H_ - hb - .03}],[{x + bw / 2},1],[{x + bw / 4},0],[{x - bw / 4},0],[{x - bw / 2},1]]);" for x in (-s / 2, s / 2))
TF = {"micro": (9.1, 8.6, 15.3, 5.4, 2.4, 3.8), "mini": (10.9, 8.9, 16.3, 8., 2.8, 3.8), "standard": (19.1, 12., 18.7, 14.5, 5.2, 5.1), "maxi": (29.2, 20.5, 34.3, 21., 8., 8.9)}
def fusibles():
    R, add = serie("fusibles"); G = {"standard": "Fusibles standard, 5 à 30 A", "tailles": "Tailles micro, mini et maxi", "midi": "Fusible de puissance à visser"}; O = "Fusible ouvert : bon et grillé"
    bac(add, W0, L0, [(-10, 3, 47), (-58, 3, 47), (52, 3, 47)], [(48, -132, 132), (2, -132, 132)], "FUSIBLES")
    def droit(n, typ, k, x, y, amp, l):
        *d, t = TF[typ]; c, b = fus2d(*d); f = lambda q, e: cad(f"translate([{x},{y},2.1])scale({k})rotate([90,0,0])linear_extrude({e},center=true){{{q}}}", 8); add("corps_" + n, f(c, t), CF[amp], l=l); add("lame_" + n, f(b, .7), "etain", l=l); add("cal_" + n, ecrit(amp, 6.2, x, y - 3.1, 2.12 + k * d[2], large=d[0] * k - 3), "encre" if CF[amp] in ("jaune", "blanc", "beige", "orange") else "encre_claire", l=l)
    for i, a in enumerate(("5", "7,5", "10", "15", "20", "25", "30")): droit("s" + str(i), "standard", 1.72, -111 + 37 * i, 72, a, G["standard"])
    for i, (x, t, a) in enumerate(((-118, "micro", "10"), (-96, "micro", "15"), (-74, "micro", "20"), (-44, "mini", "10"), (-24, "mini", "25"), (21, "maxi", "40"))): droit("t" + str(i), t, 1.72 if t != "maxi" else 1.5, x, 25, a, G["tailles"])
    x, y = 93, 25; add("midi_lame", cad(f"translate([{x},{y},6])linear_extrude(2)difference(){{square([74,17],center=true);for(s=[-1,1])translate([s*28,0])circle(4.6);}}", 28), "etain", l=G["midi"]); add("midi_corps", cad(f"translate([{x},{y},0])difference(){{translate([-17,-10.5,2.1])cube([34,21,12]);translate([-40,-8.7,5.9])cube([80,17.4,2.2]);}}", 12), "orange", l=G["midi"]); add("midi_t", ecrit("80", 8, x, y - 4, 14.12), "encre", l=G["midi"])
    k = 3.3; w, hb, Hh, s, bw, t = TF["standard"]; c, b = fus2d(w, hb, Hh, s, bw)
    for i, (x, col, mot) in enumerate(((-66, "bleu", "BON"), (66, "bleu", "GRILLÉ"))):
        T = f"translate([{x},-90,0])"; add(f"g_dos{i}", cad(f"{T}translate([0,0,2.1])scale([{k},{k},1])linear_extrude(5){{{c}}}", 8), col, D0, O)
        arc = lambda a0, a1: "polygon([" + ",".join(f"[{q * np.cos(a):.2f},{12.4 + q * .75 * np.sin(a):.2f}]" for q, S in ((5.6, np.linspace(a0, a1, 16)), (4.3, np.linspace(a1, a0, 16))) for a in S) + "]);"
        L = "".join(f"translate([{u - bw / 2},{Hh - hb - .05}])square([{bw},{hb * .52}]);" for u in (-s / 2, s / 2)); el = arc(-.15, np.pi + .15) if not i else arc(-.15, 1.05) + arc(2.1, np.pi + .15)
        add(f"g_lame{i}", cad(f"{T}translate([0,0,7.2])scale([{k},{k},1])linear_extrude(2.2)union(){{{b}{L}{el}}}", 8), "etain", (0, 0, 22), O)
        add(f"g_face{i}", cad(f"{T}translate([0,0,9.5])scale([{k},{k},1])linear_extrude(5){{{c}}}", 8), "bleu_clair", (0, 0, 50), O)
        if i: add("g_suie", reunir(*[tour([(.05, 0), (r, 0), (r * .8, .5), (.05, .5)], (x + u, -90 + 53.5 + v, 9.45 - .02), H, 14) for u, v, r in ((-10, -3, 2.4), (9, -4, 2.8))]), "encre", (0, 0, 22), O)
        add(f"g_mot{i}", ecrit(mot, 7, x, -66, 7.12), "encre_claire", D0, O)
    return [(f, n.replace("g_", "o_", 1) if n.startswith("g_") else n, m, k, e, l) for f, n, m, k, e, l in R]

# ================================================================ cosses et manchons ; une cosse et un manchon étanche ouverts
def cosses():
    R, add = serie("cosses"); C, S, E = "Cosses préisolées", "Cosse à œil sertie", "Manchon étanche thermorétractable"
    bac(add, W0, L0, [(-44, 0, 95), (44, 0, 95)], [(0, -132, 132)], "COSSES ET MANCHONS")
    tete = {"oeil": "difference(){union(){circle(8);translate([-2.6,-13])square([5.2,9]);}circle(4.2);}", "fourche": "difference(){union(){circle(7.4);translate([-2.6,-13])square([5.2,9]);}circle(3.6);translate([-3.6,0])square([7.2,12]);}", "plate": "translate([-5,-6])square([10,15]);translate([-2.6,-13])square([5.2,8]);", "bout": None}
    for i, (k, r) in enumerate((("rouge", 3.5), ("bleu", 4.1), ("jaune", 5.))):
        for j, (t, u, v) in enumerate((("oeil", -27, 74), ("fourche", -9.5, 74), ("plate", 9, 74), ("bout", 28, 66), ("oeil", -27, 30), ("plate", -9, 30), ("bout", 12, 24))):
            x = -88 + 88 * i + u; z = 2.1 + r
            if tete[t]: add(f"m{i}{j}", cad(f"translate([{x},{v},{z - .6}])linear_extrude(1.2){{{tete[t]}}}" + (f"translate([{x},{v},{z - .6}])for(s=[-1,1])translate([s*4.4-.6,-5,1])cube([1.2,13,1.6]);" if t == "plate" else ""), 24), "etain", l=C); add(f"i{i}{j}", tour([(r - 1.2, 0), (r, 0), (r, 16), (r - 1.2, 16)], (x, v - 13.1, z), BM, 20), k, l=C); add(f"f{i}{j}", tour([(r - 2.4, .5), (r - 1.25, .5), (r - 1.25, 9), (r - 2.4, 9)], (x, v - 13.1, z), BM, 16), "etain", l=C)
            else: add(f"i{i}{j}", tour([(r - 1.4, -15), (r, -15), (r, 15), (r - 1.4, 15)], (x, v, z), B_, 20), k, l=C)
    def cable_(n, x0, x1, y, z, r, nu, s, e, l, k="noir"): 
        add(n + "_iso", tour([(.05, 0), (r, 0), (r, abs(x1 - x0)), (.05, abs(x1 - x0))], (x0, y, z), A_ if x1 > x0 else AM, 24), k, e, l)
        add(n + "_ame", reunir(*[tour([(.05, 0), (r * .24, 0), (r * .24, nu), (.05, nu)], (x0, y + q * np.cos(t), z + q * np.sin(t)), AM if x1 > x0 else A_, 8) for q, t in [(0, 0)] + [(r * .5, i * np.pi / 3) for i in range(6)]]), "cuivre", e, l)
    # cosse à œil : câble, manchon isolant, fût, plage
    y, z = -30, 14.; add("s_plage", cad(f"translate([-84,{y},{z}])rotate([0,0,0]){{translate([0,0,-1.2])linear_extrude(2.4)difference(){{union(){{circle(17);translate([0,-6])square([27,12]);}}circle(8.6);}}translate([26,0,0])rotate([0,90,0])difference(){{cylinder(r=6.8,h=26);translate([0,0,-1])cylinder(r=5.2,h=40);}}}}", 40), "etain", (-24, 0, 12), S)
    add("s_manchon", tour([(6.9, 0), (8.6, 0), (8.6, 24), (7.8, 27), (7.8, 46), (6.6, 46), (6.6, 28), (6.9, 27)], (-57, y, z), A_), "bleu", (18, 0, 12), S); cable_("s", -30, 112, y, z, 6.4, 24, 1, (62 - 44, 0, 12), S, "noir")
    y, z = -70, 13; add("e_gaine", tour([(8.7, -44), (10, -44), (10, 44), (8.7, 44)], (0, y, z), A_), "bleu_clair", (0, 0, 40), E); add("e_colle", reunir(*[anneau(6.6, 8.6, u - 4, u + 4, (0, y, z), A_, 32) for u in (-34, 34)]), "colle", (0, 0, 40), E); add("e_fut", reunir(anneau(5.4, 7.4, -18, 18, (0, y, z), A_)), "etain", (0, 0, 14), E)
    cable_("eg", -19, -112, y, z, 6.4, 17, 1, (-4, 0, 0), E, "rouge"); cable_("ed", 19, 112, y, z, 6.4, 17, 1, (4, 0, 0), E, "rouge"); return R

# ================================================================ gaine thermorétractable et gaine annelée
def gaines():
    R, add = serie("gaines"); T, N, P = "Gaine thermorétractable", "Gaine annelée fendue", "Avant et après chauffe"
    y = 86
    for i, (r, k) in enumerate(((11, "noir"), (9, "rouge"), (7, "noir"), (6, "bleu"), (5, "jaune"), (4, "vert"))): y -= r + 1; add(f"thermo{i}", tour([(r - 1, -56), (r, -56), (r, 56), (r - 1, 56)], (-70, y, r + .1), A_, 32), k, l=T); y -= r + 1
    # couronne de gaine annelée : tore cannelé sur deux tours, fente visible au bout
    t = np.linspace(0, 2 * np.pi * 2.3, 640); C = np.c_[64 + 50 * np.cos(t), 34 + 50 * np.sin(t), 9.2 + 18.6 * t / (2 * np.pi)]; r = 7.6 + 1.1 * np.sign(np.sin(np.arange(640) * np.pi / 2.0 + .6)); add("annelee", sens(tube(C, r, 14)), "noir", l=N)
    add("faisceau", reunir(*[sens(tube(np.vstack([C[-1] + (C[-1] - C[-2]) / np.linalg.norm(C[-1] - C[-2]) * u + np.array([0, 0, w]) for u in (.3, 24)]), 1.6, 10)) for w in (-3.6, 0, 3.6)]), "rouge", l=N)
    # avant : gaine large sur le raccord ; après : gaine serrée, colle au bord
    for i, (yy, u) in enumerate(((-54, 0), (-84, 1))):
        z = 12.; add(f"cab{i}", tour([(.05, -118), (4.6, -118), (4.6, 118), (.05, 118)], (0, yy, z), A_, 24), "jaune", l=P); add(f"racc{i}", tour([(4.7, -17), (6.6, -17), (6.6, 17), (4.7, 17)], (0, yy, z), A_, 24), "etain", l=P)
        if not u: add("av", tour([(10.4, -40), (11.8, -40), (11.8, 40), (10.4, 40)], (0, yy, z), A_, 40), "noir_clair", (72, 0, 0), P)
        else: add("ap", rond_([(4.7, -34), (6, -34), (6.2, -20), (8.2, -16), (8.2, 16), (6.2, 20), (6, 34), (4.7, 34), (4.7, 18), (6.7, 17.4), (6.7, -17.4), (4.7, -18)], (0, yy, z), A_, .5, 36), "noir_clair", l=P); add("ap_colle", reunir(*[anneau(4.7, 6.2, s * 36 - 1.7, s * 36 + 1.7, (0, yy, z), A_, 28) for s in (-1, 1)]), "colle", l=P)
    return R

# ================================================================ rubans
def rubans():
    R, add = serie("rubans"); G = ["Ruban isolant", "Ruban tissu pour faisceau", "Ruban double face mousse", "Ruban de masquage"]
    for i, (x, y, r0, r1, h, k, k2) in enumerate(((-90, 48, 20, 37, 24, "noir", "gris"), (0, 48, 21, 40, 26, "tissu", "carton"), (88, 48, 22, 40, 18, "mousse", "carton"), (-86, -52, 27, 43, 30, "masquage", "carton"))):
        o = (x, y, .1); add(f"ame{i}", anneau(r0 - 2.6, r0 - .06, 0, h, o), k2, (0, 0, 34), G[i]); n = 5; P = [(r0, .3)] + [p for j in range(n) for p in ((r0 + (r1 - r0) * j / n + .3, 0), (r0 + (r1 - r0) * (j + 1) / n - .4, 0), (r0 + (r1 - r0) * (j + 1) / n, .4))]; P += [(a, h - b) for a, b in P[::-1]]
        add(f"rouleau{i}", tour(P, o, H, 72), k, l=G[i])
        L = 30 if i != 1 else 26; add(f"bout{i}", pave((x + L / 2 * (1 if i != 2 else -1), y - r1 + .55 - 1.2, h / 2 + .1), (L, 1., h - 1)), k if i != 2 else "rouge", l=G[i])
    # faisceau rubané en spirale
    q = (52, -62, 11.); 
    for (x, y, z), k in zip(fils(q, 0, 3.1), ("rouge", "bleu", "blanc", "vert", "jaune", "brun", "orange")): add("fil_" + k, tour([(.05, -70), (3.1, -70), (3.1, 70), (.05, 70)], (q[0], y, z), A_, 14), k, l="Faisceau rubané")
    Pq = [(9.7, -42)] + [p for j in range(7) for p in ((10.4, -42 + 12 * j), (11., -31 + 12 * j), (10.4, -30.4 + 12 * j))] + [(9.7, 41.6)]; add("spire", tour(Pq, q, A_, 36), "tissu", (0, 0, 30), "Faisceau rubané"); return R

# ================================================================ joints
def joints():
    R, add = serie("joints"); T, C, B = "Joints toriques", "Rondelles d'étanchéité", "Bouchon de vidange et son joint neuf"
    bac(add, W0, L0, [(-44, -95, 95), (44, 6, 95)], [(6, -44, 132), (0, -132, -44)], "JOINTS ET RONDELLES")
    for i, (x, y, r, s, k) in enumerate(((-88, 48, 36, 3.4, "caoutchouc"), (-88, 48, 25, 3, "vert"), (-88, 48, 15.5, 2.6, "caoutchouc"), (-110, -30, 18, 2.6, "brun"), (-68, -30, 16, 2.4, "brun"), (-110, -72, 16, 2.4, "caoutchouc"), (-68, -70, 18, 3, "vert"), (-88, 48, 7, 2.2, "brun"))): add(f"tor{i}", bouge(tore(r, s, 0, n=56, m=10), (x, y, 2.1 + s)), k, l=T)
    for i, (x, y, r0, r1, h, k) in enumerate(((-20, 70, 10, 16, 3, "cuivre"), (20, 70, 10, 16, 3, "cuivre"), (-20, 32, 8, 13, 2.6, "cuivre"), (18, 32, 8, 13, 2.6, "cuivre"), (72, 68, 12, 19, 3, "alu"), (110, 72, 9, 14, 3, "alu"))): add(f"rond{i}", rond_([(r0, 0), (r1, 0), (r1, h), (r0, h)], (x, y, 2.1), r=.4), k, l=C)
    for i, (x, y) in enumerate(((68, 28), (106, 32))): add(f"bi{i}", rond_([(12, 0), (17, 0), (17, 2.4), (12, 2.4)], (x, y, 2.1), r=.3), "acier", l="Rondelle à lèvre caoutchouc"); add(f"bic{i}", rond_([(8.6, -.0), (11.95, 0), (11.95, 2.4), (10, 3.6), (8.6, 3.2)], (x, y, 2.1), r=.4), "caoutchouc", l="Rondelle à lèvre caoutchouc")
    o = (44, -46, 0); add("carter", cad(f"translate([44,-46,2.1])difference(){{linear_extrude(14)offset(6)offset(-6)square([116,66],center=true);translate([0,0,-1])cylinder(r=14.3,h=40);}}", 48), "alu", l=B)
    add("joint", rond_([(14.3, 16.2), (22, 16.2), (22, 19.4), (14.3, 19.4)], o, r=.5), "cuivre", (0, 0, 36), B); add("bouchon", reunir(bouge(filet(14, 3, 19.5, 2.6, 36), o), tour([(.05, 19.5), (21.6, 19.5), (21.6, 23), (.05, 23)], o, H, 48), hexa(30, 13, (o[0], o[1], 23))), "acier", (0, 0, 62), B); return R

# ================================================================ visserie
def visserie():
    R, add = serie("visserie"); V, E, D, A = "Vis à tête hexagonale, classe marquée", "Écrous freins", "Rondelles", "Assemblage : vis, rondelles, écrou frein"
    bac(add, W0, L0, [(44, 0, 95), (-52, -95, 0)], [(0, -132, 132)], "VISSERIE")
    for i, (x, y, c, k) in enumerate(((-108, 70, "8.8", "acier"), (-64, 70, "8.8", "acier"), (-20, 70, "10.9", "acier_noir"), (22, 70, "10.9", "acier_noir"), (-108, 26, "8.8", "acier"), (-64, 26, "8.8", "acier"), (-20, 26, "10.9", "acier_noir"), (22, 26, "12.9", "acier_noir"))):
        h = 26 if y > 50 else 18
        if c != "12.9": m = reunir(bouge(filet(8, 2.1, h, 2.2), (x, y, 0)), hexa(28, 10, (x, y, h)), ecrit(c, 9.5, x, y - 4.7, h + 10.02))
        else: m = reunir(bouge(filet(8, 2.1, h, 2.2), (x, y, 0)), cad(f"translate([{x},{y},{h}])difference(){{cylinder(r=13.5,h=15);translate([0,0,6])cylinder(r=7,h=20,$fn=6);}}", 48))
        add(f"vis{i}", m if c == "12.9" else reunir(bouge(filet(8, 2.1, h, 2.2), (x, y, 0)), hexa(28, 10, (x, y, h))), k, l="Vis à six pans creux, 12.9" if c == "12.9" else V)
        if c != "12.9": add(f"cl{i}", ecrit(c, 9, x, y - 4.4, h + 10.03, large=21), "encre" if k == "acier" else "encre_claire", l=V)
    for i, (x, y) in enumerate(((68, 72), (106, 72), (68, 30))): add(f"nyl{i}", reunir(hexa(27, 13, (x, y, 2.1), H, 8.2)), "acier", l=E); add(f"nylb{i}", anneau(7.6, 11.4, 15.2, 19, (x, y, 0)), "bleu", l=E); add(f"nylc{i}", anneau(11.45, 12.6, 15.2, 18.6, (x, y, 0)), "acier", l=E)
    add("metal", reunir(hexa(27, 12, (106, 30, 2.1), H, 8.2), tour([(8.2, 14.1), (12, 14.1), (9.6, 20), (8.2, 20)], (106, 30, 0), H, 6)), "acier_noir", l="Écrou frein tout métal")
    for i, (x, y, r1, k) in enumerate(((-112, -24, 14, "acier"), (-76, -24, 14, "acier"), (-114, -70, 13, "acier_noir"), (-78, -68, 20, "acier"))): add(f"rd{i}", rond_([(8.4, 0), (r1, 0), (r1, 2.4), (8.4, 2.4)], (x, y, 2.1), r=.3) if i != 2 else bouge(secteur([(8.4, 0), (r1, 0), (r1, 3), (8.4, 3)], 6, 354, 40), (x, y, 2.1)), k, l=D)
    # assemblage couché dans l'axe a
    y, z = -48, 21.; o = (0, y, z); s = lambda m: suivant(m, o, A_); add("a_vis", reunir(s(filet(8, -8, 72, 2.2, 28)), s(hexa(28, 10, (0, 0, -18)))), "acier", (-24, 0, 14), A); add("a_r1", s(rond_([(8.4, -7.9), (16, -7.9), (16, -5.3), (8.4, -5.3)], r=.3)), "acier", (0, 0, 14), A)
    add("a_t1", cad(f"translate([-5,{y - 24},2.1])difference(){{cube([11,48,38]);translate([-1,24,{z - 2.1}])rotate([0,90,0])cylinder(r=8.5,h=30);}}", 40), "gris_clair", (12, 0, 14), A); add("a_t2", cad(f"translate([6.2,{y - 24},2.1])difference(){{cube([9,48,38]);translate([-1,24,{z - 2.1}])rotate([0,90,0])cylinder(r=8.5,h=30);}}", 40), "gris", (28, 0, 14), A)
    add("a_r2", s(rond_([(8.4, 15.4), (16, 15.4), (16, 18), (8.4, 18)], r=.3)), "acier", (46, 0, 14), A); add("a_e", s(hexa(27, 13, (0, 0, 18.2), H, 8.2)), "acier", (60, 0, 14), A); add("a_n", reunir(s(anneau(8.05, 11.4, 31.3, 35.2))), "bleu", (60, 0, 14), A); add("a_c", s(anneau(11.45, 12.6, 31.3, 34.8)), "acier", (60, 0, 14), A); return R

# ================================================================ goupilles, circlips, clips
def goupilles():
    R, add = serie("goupilles"); G, C, L, X, Y = "Goupilles fendues", "Circlips", "Goupilles bêta et élastiques", "Écrou crénelé et goupille", "Axe et circlip"
    bac(add, W0, L0, [(-44, 6, 95), (52, 6, 95), (4, -95, 6)], [(6, -132, 132)], "GOUPILLES ET CIRCLIPS")
    def fendue(L_, r):
        t = np.linspace(-.35 * np.pi, 1.35 * np.pi, 20)[::-1]; b = [(-r * .55, -L_ * u) for u in np.linspace(1, .12, 8)]; q = [(r * 2.6 * np.cos(a), r * 2.4 + r * 2.6 * np.sin(a)) for a in t]; d = [(r * .55, -L_ * .92 * u) for u in np.linspace(.12, 1, 8)]; return sens(tube([(x, y, 0) for x, y in b + q + d], r * .5, 10))
    for i, (x, L_, r) in enumerate(((-120, 62, 3.2), (-98, 62, 3.2), (-77, 54, 2.7), (-58, 44, 2.3))): add(f"fend{i}", bouge(fendue(L_, r), (x, 76, 2.2 + r * .5)), "acier", l=G)
    ext = lambda r, e=2.: f"linear_extrude({e})difference(){{union(){{difference(){{translate([0,-{r * .08}])circle({r * 1.24});circle({r});translate([-{r * .34},0])square([{r * .68},{r * 2}]);}}for(s=[-1,1])translate([s*{r * .5},{r * 1.08}])circle({r * .24});}}for(s=[-1,1])translate([s*{r * .5},{r * 1.08}])circle({r * .1});circle({r * .98});}}"
    inte = lambda r, e=2.: f"linear_extrude({e})difference(){{union(){{difference(){{circle({r});translate([0,{-r * .06}])circle({r * .8});translate([-{r * .3},0])square([{r * .6},{r * 2}]);}}for(s=[-1,1])translate([s*{r * .4},{r * .72}])circle({r * .19});}}for(s=[-1,1])translate([s*{r * .4},{r * .72}])circle({r * .085});}}"
    for i, (x, y, r, f) in enumerate(((-20, 64, 16, ext), (24, 66, 19, inte), (-22, 28, 11, ext), (6, 26, 12, inte), (33, 26, 10, ext))): add(f"circ{i}", bouge(cad(f(r), 48), (x, y, 2.1)), "acier_noir", l=C)
    for i, x in enumerate((74, 106)): u = [(x, 14, 4), (x, 46, 4), (x, 84, 4), (x + 5, 90, 4), (x + 10, 85, 4), (x + 9, 70, 4), (x + 3.8, 60, 4), (x + 8, 49, 4), (x + 3.8, 38, 4), (x + 8, 28, 4)]; add(f"beta{i}", sens(tube(courbe(u, 60)[0], 1.7, 10)), "acier", l=L)
    for i, x in enumerate((62, 95, 126)): add(f"elas{i}", suivant(secteur([(2.6, 0), (3.8, 0), (3.8, 40), (2.6, 40)], 20, 340, 24), (x, 12 if i != 1 else 14, 6), B_), "ressort", l=L)
    # écrou crénelé : axe fileté percé, écrou à créneaux, goupille en travers
    x, y = -64, -44; add("c_axe", cad(f"translate([{x},{y},2.1])difference(){{union(){{cylinder(r=30,h=6);cylinder(r=12,h=45);}}translate([-40,0,34])rotate([0,90,0])cylinder(r=2.7,h=80);}}", 48), "acier", l=X); add("c_filet", reunir(*[bouge(tore(12.1, .7, 0, n=36, m=6), (x, y, z)) for z in np.arange(12, 31, 2.4)]), "acier", l=X)
    add("c_ecrou", cad(f"translate([{x},{y},8.2])difference(){{union(){{cylinder(r=23,h=18,$fn=6);translate([0,0,17.9])cylinder(r=18.5,h=13);}}translate([0,0,-1])cylinder(r=12.95,h=60);for(i=[0:2])rotate(60*i)translate([-40,-3.4,20.5])cube([80,6.8,20]);}}", 48), "laiton", (0, 0, 32), X)
    b = np.array([[-26, 0], [18, 0], [23, 3], [24, 14]]); g = reunir(sens(tube([(x + u, y - 1.1 - (v if j else 0) * (1 if j else 0), 36.1) for j, (u, v) in enumerate([(-24, 0), (0, 0), (20, 0), (24, 3), (25, 13)])], 1.05, 8)), sens(tube([(x + u, y + 1.1 + v, 36.1) for u, v in [(-24, 0), (0, 0), (20, 0), (24, 3), (25, 13)]], 1.05, 8)), sens(tube([(x - 24 - 4 + 4.6 * np.cos(t), y + 4.6 * np.sin(t), 36.1) for t in np.linspace(.3, 2 * np.pi - .3, 20)], 1.05, 8))); add("c_goup", g, "chrome", (-62, 0, 32), X)
    x, y = 68, -46; add("x_axe", tour([(.05, 2.1), (30, 2.1), (30, 6), (18, 6), (18, 30), (15.8, 30), (15.8, 33.2), (18, 33.2), (18, 42), (16.5, 43.5), (.05, 43.5)], (x, y, 0), H, 56), "acier", l=Y); add("x_roul", rond_([(18.1, 6.1), (32, 6.1), (32, 29.8), (18.1, 29.8)], (x, y, 0), r=1.4), "chrome", D0, Y); add("x_circ", bouge(cad(ext(16.2, 2.4), 56), (x, y, 30.4)), "acier_noir", (0, 0, 36), Y); return R

# ================================================================ ampoules
def ampoules():
    R, add = serie("ampoules"); N = ["Projecteur H7", "Projecteur H4", "Feu P21W", "Feu W5W", "Navette C5W"]
    add("socle", cad("difference(){linear_extrude(16)offset(8)offset(-8)translate([-132,-62])square([264,150]);for(p=[[-92,40],[-22,40]])translate([p[0],p[1],3])cylinder(r=15.5,h=30);for(x=[38,92])translate([x,40,3])cylinder(r=12.6,h=30);for(x=[-108,-66,-24])translate([x,-24,3])cylinder(r=8.4,h=30);for(y=[-14,-42])translate([48,y,16.5])rotate([0,90,0])cylinder(r=9,h=66,center=true);}", 40), "bac"); add("titre", ecrit("AMPOULES", 10.5, 0, -58, 16.02), "bac_texte")
    def fil(x, y, z, L, d): return reunir(suivant(ressort_(1.7, .34, 0, L, 9, 10, 5), (x - (L / 2 if d == A_ else 0), y, z), d))
    for i, (x, y) in enumerate(((-92, 40), (-22, 40))):
        h4 = i == 1; o = (x, y, 0); add(f"h_culot{i}", reunir(rond_([(.05, 6), (14, 6), (14, 24), (.05, 24)], o, r=.8), cad(f"translate([{x},{y},24.1])linear_extrude(2){{circle(23);" + ("for(a=[90,210,330])rotate(a)translate([20,-6])square([9,12]);" if h4 else "translate([-14,18])square([28,9]);") + "}", 48), rond_([(.05, 26.2), (11, 26.2), (11, 36), (.05, 36)], o, r=.8)), "etain", l=N[i])
        P = [(11 - 1.4, 36.2)] ; r = 10.4 if h4 else 8.8; add(f"h_verre{i}", rond_([(.05, 36.1), (r, 36.1), (r, 84), (r * .7, 90), (.05, 93)], o, r=2), "verre", (0, 0, 44), N[i]); add(f"h_bout{i}", rond_([(r + .05, 80), (r + .5, 80), (r + .5, 83), (r + .05, 83)], o, r=.1), "bleu" if h4 else "noir", (0, 0, 44), N[i])
        add(f"h_fil{i}", reunir(*[sens(tube([(x + s * 3, y, 36.1), (x + s * 3, y, 58 if s < 0 else 72), (x, y, 58 if s < 0 else 72)], .6, 6)) for s in (-1, 1)], bouge(ressort_(1.8, .35, 58.6, 71.4, 9, 12, 5), (x, y, 0))), "filament", (0, 0, 8), N[i])
        if h4: add("h_coupelle", cad(f"translate([{x},{y},50])difference(){{cylinder(r=5.4,h=6);translate([0,0,1])cylinder(r=4.6,h=9);translate([-8,-4,-1])cube([16,14,9]);}}", 24), "etain", (0, 0, 8), N[i])
    for i, x in enumerate((38, 92)):
        o = (x, 40, 0); add(f"p_culot{i}", reunir(rond_([(.05, 4), (4, 4), (4, 6), (12, 8), (12, 34), (.05, 34)], o, r=.8), *[tour([(.05, 0), (1.7, 0), (1.7, 2.4), (.05, 2.4)], (x + s * 11.9, 40, 22), (s, 0, 0), 12) for s in ()]), "laiton", l=N[2]); add(f"p_verre{i}", rond_([(.05, 34.1), (10.6, 34.1), (12, 40), (17.5, 52), (17.8, 62), (12, 73), (.05, 77)], o, r=5), "orange_clair" if i else "verre", (0, 0, 34), N[2]); add(f"p_fil{i}", reunir(*[sens(tube([(x + s * 3, 40, 34.1), (x + s * 5, 40, 56)], .6, 6)) for s in (-1, 1)], suivant(ressort_(1.5, .3, 0, 9.6, 8, 10, 5), (x - 4.8, 40, 56), A_)), "filament", (0, 0, 12), N[2])
    for i, x in enumerate((-108, -66, -24)): add(f"w_verre{i}", reunir(cad(f"translate([{x},-24,4])linear_extrude(14)square([13,4.4],center=true);", 8), rond_([(.05, 18.1), (7.6, 18.1), (8.2, 24), (8.2, 36), (.05, 43)], (x, -24, 0), r=3.4)), "verre" if i < 2 else "orange_clair", (0, 0, 24), N[3])
    for i, y in enumerate((-14, -42)): o = (48, y, 16.7); add(f"n_verre{i}", tour([(.05, -20), (7.6, -20), (8, 0), (7.6, 20), (.05, 20)], o, A_, 28), "verre", (0, 0, 26), N[4]); add(f"n_bout{i}", reunir(*[rond_([(.05, 20.1), (8, 20.1), (8, 27), (2.6, 32), (.05, 32)], o, (s, 0, 0), .5, 28) for s in (-1, 1)]), "etain", (0, 0, 26), N[4])
    return R

# ================================================================ abrasifs à main
def abrasifs():
    R, add = serie("abrasifs"); P, L, T, C = "Papier abrasif, du gros au fin", "Laine d'acier", "Tampons non tissés", "Cale à main"
    for i, (t, k, x) in enumerate((("P80", "abrasif_gros", -98), ("P240", "abrasif", -62), ("P1000", "abrasif_fin", -26))): z = .1 + 1.5 * i; add(f"feuille{i}", plaque(x - 34, x + 34, -8 - 10 * i + 4, 92 - 10 * i, z, z + 1.2, 1.5, .1, 2), k, (0, 0, 12 * i), P); add(f"grain{i}", ecrit(t, 12, x - 31, 72 - 10 * i, z + 1.22, "g", 33), "encre_claire", (0, 0, 12 * i), P)
    g = np.random.default_rng(4); B = []
    for j in range(46):
        q = g.normal(size=(6, 3)); q /= np.linalg.norm(q, axis=1)[:, None]; q = q * [36, 25, 17] * g.uniform(.8, 1.02, (6, 1)); B.append(sens(tube(courbe(q + [82, 50, 18.6], 34)[0], .75, 4)))
    m = reunir(*B); m = (np.maximum(m[0], [-999, -999, .1]), m[1]); add("laine", m, "acier", l=L); add("laine_c", suivant(secteur([(.05, -14), (18, -10), (25, 0), (18, 10), (.05, 14)], n=30), (82, 50, 17), H), "acier_noir", l=L)
    for i, (y, k) in enumerate(((-32, "vert"), (-32, "rouge_sombre"))): add(f"tampon{i}", cad(f"translate([84,{y + 0 * i},{.1 + 11.2 * i}])linear_extrude(11)offset(5)offset(-5)square([88,52],center=true);", 20), k, (0, 0, 28 * i), T)
    # cale : bloc de mousse dure et feuille passée dessous
    x, y = -66, -66; add("cale_f", cad(f"translate([{x},{y},0])rotate([90,0,90])linear_extrude(110,center=true)difference(){{offset(2)translate([-24,2.2])square([48,40]);offset(.8)translate([-24,2.2])square([48,60]);translate([-40,30])square([80,40]);}}", 24), "abrasif", l=C); add("cale", cad(f"translate([{x},{y},1.5])rotate([90,0,90])linear_extrude(114,center=true)offset(4)offset(-4)union(){{translate([-24.6,0])square([49.2,20]);translate([-20,0])square([40,34]);}}", 24), "gris", (0, 0, 20), C); return R

# ================================================================ panneaux d'explication
def fond(add, X, Y, W, Hh): add("fond", plaque(X, X + W, Y, Y + Hh, .05, 5, 7, .8), "panneau")
def panneau_fusibles():
    R = []; X, Y, W, Hh = -575., -505., 565., 300.; add = lambda n, m, k: R.append(("fusibles", "g_c_" + n, m, k, D0, "Principe : code couleur des fusibles")); fond(add, X, Y, W, Hh); T, TC, LA = [], [], []
    def rang(n, typ, L, y, k, x0, pas):
        *d, t = TF[typ]; c, b = fus2d(*d)
        for i, a in enumerate(L):
            x = x0 + pas * i; f = lambda q, z, h: cad(f"translate([{x},{y},{z}])scale([{k},{k},1])linear_extrude({h}){{{q}}}", 8); add(f"{n}{i}", f(c, 5.05, 7), CF[a]); LA.append(f(b, 5.05, 3)); (T if CF[a] in ("jaune", "blanc", "beige", "orange") else TC).append(ecrit(a, 17, x, y + k * (d[2] - d[1] * .58) - 7, 12.07, large=d[0] * k - 10))
    rang("std", "standard", ("5", "7,5", "10", "15", "20", "25", "30"), Y + 164, 3.1, X + 137, 65); rang("max", "maxi", ("20", "30", "40", "50", "60"), Y + 44, 2.5, X + 158, 89)
    add("lames", reunir(*LA), "etain"); T += [ecrit("CODE COULEUR DES FUSIBLES", 20, X + W / 2, Y + 266, 5.02, "c", 500), ecrit("Calibre en ampères : il est aussi écrit sur le fusible", 13, X + W / 2, Y + 240, 5.02, "c", 500), ecrit("STANDARD", 13, X + 12, Y + 198, 5.02, "g", 84), ecrit("ET MINI", 13, X + 12, Y + 180, 5.02, "g", 84), ecrit("MAXI", 13, X + 12, Y + 84, 5.02, "g", 84)]
    add("texte", reunir(*T), "encre"); add("calibre", reunir(*TC), "encre_claire"); add("regle", ecrit("MÊME CALIBRE, JAMAIS PLUS FORT. S'IL GRILLE ENCORE : CHERCHER LE DÉFAUT", 13.5, X + W / 2, Y + 15, 5.02, "c", 535), "rouge"); return R
def panneau_sertir():
    R = []; X, Y, W, Hh = 10., -505., 565., 300.; add = lambda n, m, k: R.append(("cosses", "g_s_" + n, m, k, D0, "Principe : réussir un sertissage")); fond(add, X, Y, W, Hh); z = 5.05; T, IS, AM_, ME, MA, OU, RG = [], [], [], [], [], [], []
    re = lambda x, y, w, h: f"translate([{x},{y}])square([{w},{h}]);"
    def dessin(cx, cy, dx, manchon=True, cran=False):
        """cosse vue de dessus, plage à gauche ; dx : recul du câble"""
        ME.append(plat(f"translate([{cx - 84},{cy}])difference(){{union(){{circle(19);translate([10,-7])square([26,14]);}}circle(9);}}", z, 6, 36))
        if manchon: MA.append(plat(f"difference(){{{re(cx - 48, cy - 14, 66, 28)}" + (re(cx - 34, cy + 9.5, 14, 9) + re(cx - 34, cy - 18.5, 14, 9) + re(cx + 2, cy + 11.5, 9, 9) + re(cx + 2, cy - 20.5, 9, 9) if cran else "") + "}", z, 7 if not cran else 7, 12))
        x0 = cx + 18.2 + dx; IS.append(plat(re(x0, cy - 9.5, cx + 118 - x0, 19), z, 6)); 
        if dx: AM_.append(plat("".join(re(x0 - 34, cy - 7.6 + 4 * i, 33.8, 3.2) for i in range(4)), z, 5))
    q = [(X + 146, Y + 184), (X + 428, Y + 184), (X + 146, Y + 72), (X + 428, Y + 72)]
    IS.append(plat(re(q[0][0] - 40, q[0][1] - 9.5, 150, 19), z, 6)); AM_.append(plat("".join(re(q[0][0] - 78, q[0][1] - 7.6 + 4 * i, 37.8, 3.2) for i in range(4)), z, 5)); dessin(*q[1], 40); dessin(*q[2], 0, True, True); dessin(q[3][0], q[3][1], 0, True, True)
    x, y = q[2]; OU += [plat("".join(f"polygon([[{x - 42},{y + s * 40}],[{x - 12},{y + s * 40}],[{x - 20.5},{y + s * 19}],[{x - 20.5},{y + s * 10}],[{x - 33.5},{y + s * 10}],[{x - 33.5},{y + s * 19}]]);" for s in ()) or f"{re(x - 33.4, y + 10, 12.8, 22)}{re(x - 33.4, y - 32, 12.8, 22)}{re(x + 2.6, y + 12, 7.8, 20)}{re(x + 2.6, y - 32, 7.8, 20)}", z, 8)]
    x, y = q[1]; RG.append(fleche([(x + 52, y + 24), (x + 14, y + 24)], 7, z)); x, y = q[3]; RG += [fleche([(x + 62, y + 20), (x + 112, y + 20)], 6, z), fleche([(x - 62, y + 25), (x - 110, y + 25)], 6, z)]
    x, y = q[0]; RG += [trait([(x - 41, y - 17), (x - 41, y + 17)], 1.8, z, .8)]
    for n, L, k in (("iso", IS, "rouge"), ("ame", AM_, "cuivre"), ("metal", ME, "etain"), ("manchon", MA, "rouge_clair"), ("mors", OU, "acier_noir"), ("reperes", RG, "air")): add(n, reunir(*L), k)
    for (x, y), a, b in zip(q, ("1  DÉNUDER", "2  ENFILER À FOND", "3  SERTIR DEUX FOIS", "4  TIRER POUR VÉRIFIER"), ("sans couper un seul brin", "tous les brins dans le fût", "sur le fût, puis sur l'isolant", "rien ne doit bouger")): T += [ecrit(a, 14, x - 124, y + 42, 5.02, "g", 240), ecrit(b, 12, x - 124, y - 46, 5.02, "g", 250)]
    T.append(ecrit("RÉUSSIR UN SERTISSAGE", 20, X + W / 2, Y + 266, 5.02, "c", 500)); add("texte", reunir(*T), "encre"); return R

ENS = [globals()[n] for n in NOMS] + [panneau_fusibles, panneau_sertir, etabli]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; S, G = {}, {}
    for f in ENS:
        k = f.__name__; F = f"{RC}/{k}.pkl"
        if not os.path.exists(F) or any(k.startswith(v) for v in voulu): t = time.time(); r = f(); pickle.dump(r, open(F, "wb")); print(f"{k}: {sum(len(x[2][1]) for x in r)} triangles, {time.time() - t:.0f} s", flush=True)
        (a, b), (a1, b1) = LIEU.get(k, ((0, 0), (0, 0)))
        for p, n, m, mat, e, l in pickle.load(open(F, "rb")):
            c = f"pf_{k}_{n}"; assert c not in S, c; S[c] = poser(m, a, b, 0); g = {"call": c + "();", "mat": f"{TH}_{mat}", "explode": vers(e[0] + a1 - a, e[1] + b1 - b, e[2])}
            if l: g["label"] = l
            if n.startswith("g_"): g["variante"] = True
            G.setdefault(p, []).append(g)
    print("total", sum(len(m[1]) for m in S.values()), "triangles")
    open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write(f"// Fichier produit par outils/{TH}_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()))
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json"); d = json.load(open(J))
    for p in d["pieces"]: p["geo"] = G.pop(p["id"]); p["explode"] = [0, 0, 0]
    assert not G, G.keys(); used = {g["mat"] for p in d["pieces"] for g in p["geo"]}; assert used <= set(d["materiaux"]), used - set(d["materiaux"])
    open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
