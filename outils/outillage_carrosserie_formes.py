#!/usr/bin/env python3
"""Carrosserie et vitrage (vue « outillage_carrosserie ») : écrit scad/outillage_carrosserie_formes.scad et la géométrie (« geo ») du manifeste.

    COEURS=4,5 python3 outils/outillage_carrosserie_formes.py            # ensembles du cache compris
    COEURS=4,5 python3 outils/outillage_carrosserie_formes.py ponceuse   # refait seulement les ensembles dont le nom commence ainsi

Outils posés sur l'établi (z = 0), réduits de 0,6 à 0,8 fois ; agrafes, rivets et lames agrandis.
À l'éclaté seulement (variantes) : deux panneaux de principe, couches d'une réparation et cordon de colle.
Repère d'un ensemble : a vers la droite, b vers le fond de l'établi, c vers le haut (mm)."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module
from outillage_outils import *
from outillage_serrage_formes import filetage, ressort_, fleche, etabli
from outillage_moteur_formes import cyl_, ann, molette, agr, plat
ICI = os.path.dirname(os.path.abspath(__file__)); TH = "outillage_carrosserie"; RC = os.path.expanduser("~/.cache/" + TH); os.makedirs(RC, exist_ok=True)
# place de chaque ensemble sur l'établi : (monté, éclaté)
LIEU = {"marteaux": ((-435, 335), (-435, 392)), "debosselage": ((-130, 335), (-130, 392)), "ponceuse": ((165, 335), (165, 392)), "peinture": ((415, 335), (410, 392)),
        "mastic": ((-435, 0), (-435, 157)), "jauge": ((-225, 0), (-225, 157)), "garnitures": ((50, 0), (50, 166)), "consommables": ((400, 0), (400, 157)),
        "depose": ((-375, -335), (-375, -80)), "cartouche": ((0, -335), (0, -80)), "colle": ((240, -335), (240, -80)), "kit": ((440, -335), (440, -80))}
H = (0, 0, 1); A_ = (1, 0, 0); B_ = (0, 1, 0); BM = (0, -1, 0); AM = (-1, 0, 0)
def serie(F):
    R = []
    def add(n, m, k, e=(0, 0, 0), l=None, f=F): R.append((f, n, m, k, e, l))
    return R, add
def tour(P, o=(0, 0, 0), d=H, n=48): return suivant(secteur(P, n=n), o, d)
def rond_(P, o=(0, 0, 0), d=H, r=1., n=40): return suivant(bague(P, r=r, n=n, k=3), o, d)

# ================================================================ marteaux et tas
def marteaux():
    R, add = serie("marteaux_tas"); M_, T = "Marteaux de carrossier", "Tas à main"
    for i, x in enumerate((-86, 2)):
        o = (x, 78, 16.2); add(f"manche{i}", rond_([(.05, -15), (5.4, -15), (5.6, 12), (4.8, 45), (7, 95), (9, 130), (8.6, 160), (5, 166), (.05, 166)], o, BM, 2, 32), "bois", l=M_)
        t = [tour([(.05, -38), (14, -38), (15.6, -36.5), (15.6, -32), (8.5, -26), (7.5, -13), (10.5, -11), (10.5, 11), (7.5, 13)] + ([(6.5, 24), (1.6, 45), (.05, 46)] if not i else [(7, 26), (.05, 26)]), o, A_)]
        if i: t.append(cad(f"translate([{x + 25},78,16.2])rotate([0,90,0])hull(){{linear_extrude(4)offset(3)square(16,center=true);translate([0,0,8])linear_extrude(4)offset(3)square(24,center=true);}}", 24))
        add(f"tete{i}", reunir(*t), "acier", l=M_)
    add("tas_rail", cad("translate([92,98,0])rotate([90,0,0])linear_extrude(58)offset(2)offset(-2)union(){translate([-19,0])square([38,9]);translate([-7,5])square([14,22]);intersection(){translate([0,2])circle(33);translate([-23,24])square([46,14]);}}", 64), "acier", l=T)
    add("tas_talon", cad("translate([92,-2,0])hull(){for(x=[-22,22])for(y=[-20,16])translate([x,y,3.5])sphere(3.5);translate([-20,-18,24])sphere(5);translate([20,-18,24])sphere(5);translate([0,-14,27])sphere(6);}", 28), "acier_noir", l=T)
    V = [(72, -62, 15), (90, -57, 13.5), (106, -64, 11), (116, -78, 8), (119, -94, 4.5)]
    add("tas_virgule", cad("".join(f"hull(){{translate([{p[0]},{p[1]},{p[2]}])sphere({p[2]});translate([{q[0]},{q[1]},{q[2]}])sphere({q[2]});}}" for p, q in zip(V, V[1:])), 28), "acier", l=T); return R

# ================================================================ marteau à inertie, tiges, plots à coller, ventouse
def debosselage():
    R, add = serie("debosselage"); I, T, P = "Marteau à inertie", "Tiges de débosselage", "Plots à coller et ventouse"; W = "Rondelles et crochet de tire-clou"; o = (0, 84, 20.2)
    s = lambda Q, n=40: tour(Q, o, A_, n); add("tige", s([(.05, -150), (5, -150), (5, 118), (.05, 118)]), "chrome", l=I); add("butee", s([(5.1, 92), (13, 92), (13, 100), (5.1, 100)]), "acier_noir", l=I)
    add("poignee", rond_([(5.1, -156), (12, -156), (13.5, -150), (11, -138), (13, -126), (11, -114), (13, -102), (11, -90), (15, -80), (15, -76), (5.1, -76)], o, A_, 1.5), "rouge", l=I)
    add("masse", s([(5.3, -20), (18, -20), (20, -18), (20, 14), (17, 17), (17, 24), (20, 27), (20, 46), (18, 48), (5.3, 48)]), "acier", (0, 0, 0), I)
    c = cad("translate([118.2,84,20.2])rotate([0,90,0])cylinder(r=8,h=12);translate([129,84,20.2])rotate([90,0,0])linear_extrude(6,center=true)difference(){union(){translate([0,-4])square([12,8]);translate([18,0])circle(11);}translate([18,0])circle(5.6);translate([13,-20])square([9,18]);}", 40); add("crochet", c, "acier_noir", (16, 0, 0), W)
    add("rondelles", reunir(*[bouge(cad("difference(){cylinder(r=9,h=1.6);translate([0,0,-1])cylinder(r=4.6,h=4);}translate([-3.5,8,0])cube([7,9,1.6]);", 40), (x, y, .1)) for x in (108, 130, 152) for y in (43,)]), "laiton", (8, 0, 0), W)
    for i, (y, f) in enumerate(((44, [(-126, 6), (60, 6), (78, 6), (88, 13)]), (24, [(-126, 6), (45, 6), (72, 6.2), (84, 20)]), (4, [(-126, 6), (86, 6), (112, 6), (140, 6)]))):
        add(f"dsp{i}", cable([(x, y, z + 1.6) for x, z in f], 2.6, 14, 50), "chrome", l=T); add(f"dsp_p{i}", reunir(rond_([(2.7, -138), (6, -138), (7, -134), (6, -110), (7, -92), (5, -84), (2.7, -84)], (0, y, 7.6), A_, 1), pave((-142, y, 7.6), (7.6, 17, 12), 2)), ("bleu", "vert", "orange")[i], l=T)
    # plots : disque de collage dessous, tige et tête d'accroche ; bâtons de colle ; ventouse à levier
    for i, (x, r, c) in enumerate(((-138, 13, "bleu"), (-106, 10, "rouge"), (-79, 8, "orange"), (-55, 6.5, "vert"))): add(f"plot{i}", rond_([(.05, 0), (r, 0), (r, 2), (r * .5, 4), (3.4, 9), (3.4, 18), (7, 20), (7, 24), (.05, 25)], (x, -38, .1), H, .7), c, l=P)
    add("batons", reunir(*[cyl_(5.5, 88, (-142, y, 5.7), A_, 28) for y in (-68, -81, -94)]), "resine", l=P)
    add("vent_cloche", tour([(.05, 6), (12, 10), (30, 5), (42, 0), (45, .4), (34, 11), (20, 20), (.05, 22)], (62, -62, 0), H, 72), "caoutchouc", l=P)
    add("vent_corps", cad("translate([62,-62,0]){translate([0,0,22.1])cylinder(r1=17,r2=13,h=8);translate([-7,-9,28])cube([14,4,26]);translate([-7,5,28])cube([14,4,26]);translate([0,0,58])rotate([90,0,0])rotate([0,90,0])cylinder(r=9,h=74,center=true);}", 40), "rouge", l=P); return R

# ================================================================ ponceuse orbitale aspirante, cale à main aspirante
def ponceuse():
    R, add = serie("ponceuse_cales"); P, C = "Ponceuse orbitale à plateau perforé", "Cale à poncer aspirante"; o = (-42, -28, 0); D = "Disque abrasif à trous"
    tr = "for(i=[0:7])rotate(45*i)translate([33,0,-1])cylinder(r=4,h=30);translate([0,0,-1])cylinder(r=5,h=30);"
    add("disque", bouge(cad(f"difference(){{cylinder(r=56,h=1.4);{tr}}}", 72), o), "abrasif", (0, 0, 0), D)
    add("plateau", bouge(cad(f"difference(){{union(){{translate([0,0,1.5])cylinder(r=56,h=9);translate([0,0,10.4])cylinder(r1=54,r2=40,h=4);}}{tr}}}", 72), o), "caoutchouc", (0, 0, 24), P)
    e = (0, 0, 52); add("jupe", rond_([(20, 14.6), (49, 14.6), (51, 17), (48, 27), (20, 27)], o, H, 1, 64), "grip", e, P)
    add("carter", rond_([(.05, 27.1), (46, 27.1), (47, 34), (40, 48), (30, 56), (30, 62), (36, 72), (35, 82), (22, 90), (.05, 92)], o, H, 5, 64), "bleu", e, P)
    add("sangle", rond_([(30.6, 57), (37.6, 71), (36.4, 82.8), (40, 80), (41, 70), (33, 55)], o, H, .8, 64), "grip", e, P)
    add("levier", cad(f"translate([{o[0]},{o[1]},0])translate([-9,-46,93])rotate([-6,0,0])linear_extrude(3)offset(4)offset(-4)square([18,62]);translate([{o[0] - 5},{o[1] + 4},90])cube([10,6,6]);", 24), "acier", e, P)
    add("sortie", suivant(bague([(9, 0), (13, 0), (13, 34), (15, 36), (15, 44), (11, 44), (11, 36), (9, 34)], r=.6, n=36, k=2), (o[0] + 12, o[1] + 40, 34), B_), "acier_noir", e, P)
    q = [(o[0] + 12, o[1] + 72 + y, z) for y, z in ((0, 34), (14, 34), (34, 30))]; K = np.linspace(0, 1, 30); add("tuyau", reunir(cable(q, 10.5, 24, 24), *[suivant(tore(10.6, 1.5, 0, n=24, m=6), (o[0] + 12, o[1] + 74 + 3.8 * i, 34 - (.12 * max(0, i - 2) ** 1.7)), (0, 1, -.1)) for i in range(8)]), "gris", e, P)
    # cale : semelle, corps creux et poignée galbée, abrasif auto-agrippant
    x = 72; add("cale_abr", plaque(x - 24, x + 24, -92, 72, 0, 1.4, 3, .2), "abrasif", (0, 0, 0), C); add("cale_sem", plaque(x - 24, x + 24, -92, 72, 1.5, 9, 3, .8), "caoutchouc", (0, 0, 14), C)
    f = lambda p: uni(6, arrondi2(rr2(p[:, 0] - x, p[:, 1] + 10, 23, 80, 6), np.abs(p[:, 2] - 14) - 4.8, 2), barre(p, (x, -66, 26), (x, 42, 28), 15, 12)); add("cale", mouler(f, (x - 26, -94, 9), (x + 26, 74, 48), 2.4, .05, 40), "vert", (0, 0, 28), C)
    add("cale_sortie", suivant(bague([(7, 0), (11, 0), (11, 26), (7, 26)], r=.6, n=32, k=2), (x, 50, 27), B_), "acier_noir", (0, 0, 28), C); return R

# ================================================================ mastic, durcisseur, spatules, disques abrasifs
def mastic():
    R, add = serie("mastic_abrasifs"); M_, S, D = "Mastic polyester et durcisseur", "Spatules", "Disques abrasifs"; o = (-82, 52, 0)
    add("pot", rond_([(.05, 0), (44, 0), (46, 2), (44, 4), (44, 66), (46, 68), (46, 70), (38, 70), (38, 60), (.05, 60)], o, H, .6, 72), "gris_clair", l=M_); add("etiq", bouge(ann(44.05, 44.5, 10, 58, 72, .1), o), "rouge", l=M_)
    add("pate", rond_([(.05, 60.1), (37.8, 60.1), (37.8, 64), (20, 67), (.05, 66)], o, H, 1, 48), "mastic", l=M_)
    add("couv", rond_([(.05, 70.2), (47, 70.2), (47, 74), (43, 76), (40, 74), (.05, 74)], o, H, .6, 72), "acier", (0, 0, 34), M_); add("couv_t", reunir(ecrit("MASTIC", 17, o[0], o[1] - 2, 74.05, large=62), ecrit("polyester", 11, o[0], o[1] - 20, 74.05, large=50)), "encre", (0, 0, 34), M_)
    add("tube", suivant(cad("hull(){scale([1.4,.12,1])cylinder(r=11,h=1);translate([0,0,62])cylinder(r=10.4,h=2);}translate([0,0,63.9])cylinder(r1=10.4,r2=5,h=5);", 36), (-122, -32, 10.8), A_), "rouge", l=M_); add("tube_b", suivant(molette(6, 12, 14), (-52.8, -32, 10.8), A_), "blanc", l=M_)
    # spatules en acier à ressort, dos gainé
    for i, (x, w, k) in enumerate(((3, 40, "bleu"), (3, 28, "bleu"))):
        y = (18, -92)[i]; L = (84, 66)[i]; add(f"spat{i}", cad(f"translate([{x},{y},1])linear_extrude(1)polygon([[{-w * .32},{L * .3}],[{w * .32},{L * .3}],[{w / 2},{L}],[{-w / 2},{L}]]);", 12), "acier", l=S)
        add(f"spat_p{i}", cad(f"translate([{x},{y},0])difference(){{linear_extrude(7)offset(4)offset(-4)polygon([[{-w * .3},0],[{w * .3},0],[{w * .4},{L * .42}],[{-w * .4},{L * .42}]]);translate([-50,{L * .29},.9])cube([100,90,1.2]);}}", 24), k, l=S)
    add("spat_plast", cad("translate([-86,-94,0])rotate([0,0,90])linear_extrude(2.4)offset(3)offset(-3)polygon([[0,-34],[0,34],[34,24],[34,-24]]);", 24), "orange", l=S)
    for i, (y, t, k) in enumerate(((70, "P80", "abrasif_gros"), (-2, "P240", "abrasif"), (-74, "P500", "abrasif_fin"))):
        q = (80, y, 0); add(f"disq{i}", bouge(cad("difference(){cylinder(r=34,h=1.4);for(i=[0:7])rotate(45*i+22.5)translate([24,0,-1])cylinder(r=2.8,h=9);}", 56), q), k, l=D); add(f"disq_t{i}", ecrit(t, 14, q[0], y - 6, 1.42, large=33), "encre_claire" if i != 1 else "encre", l=D)
    return R

# ================================================================ pistolet à gravité, couché sur le côté : tout ce qui se nettoie sort dans l'axe
def peinture():
    R, add = serie("pistolet_peinture"); B, G, N, J = "Corps, gâchette et raccord d'air", "Godet à gravité", "Bague, chapeau d'air et buse", "Pointeau, ressort et vis de réglage"; y, z = -4., 36.4
    def f(p):
        d = uni(7, barre(p, (-34, y, z), (26, y, z), 12.5, 11.5), barre(p, (-12, y, z), (-12, y + 27, z), 9, 8.5), barre(p, (24, y - 4, z), (46, y - 88, z), 11.5, 10.5), barre(p, (14, y + 8, z), (34, y + 17, z), 6, 4.5))
        d = np.maximum(d, -43 - p[:, 0]); d = np.maximum(d, p[:, 1] - y - 32); return oter(.8, d, np.maximum(np.hypot(p[:, 1] - y, p[:, 2] - z) - 6.6, 26 - p[:, 0]))
    add("corps", mouler(f, (-46, y - 102, z - 14), (60, y + 34, z + 14), 2., .03, 30), "alu", l=B)
    add("gachette", cad(f"translate([0,0,{z - 5}])linear_extrude(10)offset(2)offset(-2)polygon([[-14,{y - 13.4}],[4,{y - 13.4}],[6,{y - 28}],[16,{y - 52}],[22,{y - 74}],[14,{y - 76}],[5,{y - 54}],[-6,{y - 30}]]);", 24), "chrome", l=B)
    u = np.array([22., -84, 0]) / np.hypot(22, 84); q = np.array([46., y - 88, z]) + 10.2 * u; add("entree", reunir(tour([(.05, 0), (8, 0), (8, 9), (.05, 9)], tuple(q), tuple(u), 6), rond_([(.05, 9.1), (4.4, 9.1), (4.4, 13), (5.6, 14.5), (5.6, 17), (4, 19), (.05, 19)], tuple(q), tuple(u), .3, 24)), "laiton", l=B)
    g = (-12, y, z); add("godet_col", tour([(5, 32.1), (9.5, 32.1), (9.5, 39), (5, 39)], g, B_, 6), "acier_noir", (0, 14, 0), G)
    add("godet", rond_([(5, 39.1), (9, 39.1), (12, 45), (36, 60), (36, 104), (34, 104), (34, 61.5), (11, 47), (5, 45)], g, B_, .8, 64), "translucide", (0, 14, 0), G); add("peint", tour([(.05, 47.5), (10, 47.5), (33.8, 62.2), (33.8, 88), (.05, 88)], g, B_, 48), "teinte", (0, 14, 0), G)
    add("godet_c", rond_([(.05, 104.1), (36.3, 104.1), (36.3, 109), (30, 111), (.05, 111)], g, B_, .8, 64), "acier_noir", (0, 24, 0), G)
    n = (-43.2, y, z); add("buse", tour([(2, 0), (6, 0), (6, 4), (3.2, 10), (2, 10)], n, AM, 32), "laiton", (-14, 0, 0), N)
    add("chapeau", cad(f"translate([{n[0]},{y},{z}])rotate([0,-90,0])difference(){{union(){{cylinder(r=13,h=9);for(s=[-1,1])translate([0,s*9.6,8.8])hull(){{translate([-3.4,-2.6,0])cube([6.8,5.2,.1]);translate([-2.4,-1+s*.8,7])cube([4.8,2.4,.1]);}}}}translate([0,0,-1])cylinder(r=6.4,h=8);cylinder(r=3.6,h=40);}}", 48), "laiton_clair", (-32, 0, 0), N)
    add("bague", suivant(cad("difference(){cylinder(r=17,h=7,$fn=64);translate([0,0,-1])cylinder(r=13.2,h=20);for(i=[0:17])rotate(20*i)translate([17.6,0,-1])cylinder(r=1.3,h=20,$fn=10);}", 48), n, AM), "chrome", (-54, 0, 0), N)
    add("pointeau", tour([(.05, -30), (1.6, -24), (1.6, 22), (3.4, 22), (3.4, 27), (1.6, 27), (1.6, 34), (.05, 34)], (0, y, z), A_, 24), "chrome", (68, 0, 0), J); add("ressort", suivant(ressort_(4.2, .7, 27.2, 40, 6, 18, 6), (0, y, z), A_), "ressort", (78, 0, 0), J)
    add("vis_prod", suivant(reunir(cyl_(6.2, 12, (0, 0, 28)), bouge(molette(9, 13, 18), (0, 0, 40.1))), (0, y, z), A_), "acier_noir", (92, 0, 0), J); add("vis_jet", suivant(molette(6, 10, 14), (38, y + 18.8, z), (.92, .4, 0)), "acier_noir", l=J); return R

# ================================================================ jauge d'épaisseur et cales étalons
def jauge():
    R, add = serie("jauge_peinture"); J, E = "Jauge à affichage", "Plaque et feuilles étalons"
    add("coque", plaque(-30, 30, -52, 74, 0, 21, 11, 4, 8), "grip", l=J); add("face", plaque(-25, 25, -46, 68, 20.9, 22.4, 8, .6, 6), "bleu", l=J); add("ecran", plaque(-21, 21, 18, 62, 22.42, 23, 3, .15), "ecran", l=J)
    add("affichage", reunir(ecrit("118", 21, 0, 36, 23.05, large=36), ecrit("µm", 9, 0, 23, 23.05)), "affiche", l=J); add("touches", reunir(*[bouge(cyl_(6.5, 1.8, ch=.5), (x, y, 22.42)) for x, y in ((-12, 2), (12, 2), (0, -18))]), "gris_clair", l=J)
    add("sonde", rond_([(.05, 0), (9, 0), (9, 14), (6, 17), (6, 24), (4, 25.5), (.05, 26)], (0, 73.6, 10.5), B_, .6), "chrome", l=J)
    add("etalon", plaque(-30, 30, -106, -62, 0, 3, 3, .3), "acier", l=E); add("feuille1", plaque(-27, -2, -102, -66, 3.05, 3.6, 2, .1), "orange", (0, 0, 8), E); add("feuille2", plaque(2, 27, -102, -66, 3.05, 3.6, 2, .1), "translucide", (0, 0, 8), E)
    add("feuilles_t", reunir(ecrit("100", 10, -14.5, -88, 3.65, large=20), ecrit("500", 10, 14.5, -88, 3.65, large=20)), "encre", (0, 0, 8), E); return R

# ================================================================ leviers à garniture, pince à agrafes, pince à riveter
def garnitures():
    R, add = serie("garnitures_rivetage"); L, P, V = "Démonte-garnitures en plastique", "Pince à agrafes", "Pince à riveter"
    F = {"orange": (-172, "[[-11,-98],[11,-98],[9,-40],[8,40],[14,76],[14,100],[4.5,100],[2.5,78],[-2.5,78],[-4.5,100],[-14,100],[-14,76],[-8,40],[-9,-40]]"), "bleu": (-134, "[[-13,-98],[13,-98],[9,-50],[8,50],[16,82],[16,100],[-16,100],[-16,82],[-8,50],[-9,-50]]"), "vert": (-98, "[[-8,-98],[8,-98],[11,-30],[9,50],[6,98],[-6,98],[-9,50],[-11,-30]]")}
    for i, (k, (x, C)) in enumerate(F.items()): add(f"levier{i}", cad(f"translate([{x},0,0])difference(){{linear_extrude(9)offset(1.8)offset(-1.8)polygon({C});translate([-40,62,9])rotate([-12,0,0])cube([80,60,20]);translate([-40,-62,9])rotate([12,0,0])translate([0,-60,0])cube([80,60,20]);}}", 24), k, l=L)
    # pince : deux branches croisées, bec en fourche plate
    A = "[[-6,10],[10,12],[40,8],[56,4],[56,0.8],[22,0.8],[10,-7],[-14,-13],[-104,-31],[-106,-23],[-34,-5]]"; B = json.dumps([[p[0], -p[1]] for p in json.loads(A)]); x = -30
    br = lambda C, z: f"translate([{x},8,{z}])rotate(90)difference(){{linear_extrude(6)offset(1)offset(-1)polygon({C});translate([0,0,-1])cylinder(r=4,h=30);}}"
    fo = lambda s, z: f"translate([{x},8,{z}])rotate(90)translate([52,{s}*2.2,0])rotate([0,0,0])linear_extrude(3)polygon([[0,0],[0,{s}*9],[34,{s}*11],[40,{s}*8],[40,{s}*3.4],[14,{s}*2.6],[10,0]]);"
    add("branche1", cad(br(A, 3) + fo(1, 6)), "acier", l=P); add("branche2", cad(br(B, 9.1) + fo(-1, 9.1)), "acier_noir", l=P); add("axe", reunir(cyl_(3.8, 15, (x, 8, 1.5)), cyl_(7, 2.2, (x, 8, 15.2)), cyl_(7, 2.2, (x, 8, .7))), "chrome", (0, 0, 16), P)
    for s, z, C in ((1, 1.2, A), (-1, 7.3, B)): add(f"gaine{'a' if s > 0 else 'b'}", cad(f"translate([{x},8,{z}])rotate(90)difference(){{linear_extrude(9.8)offset(4)polygon([[-104,{-s * 26}],[-104,{-s * 28}],[-40,{-s * 14.5}],[-40,{-s * 12.5}]]);translate([0,0,1.8])linear_extrude(6.2)offset(1.05)offset(-1)polygon({C});}}", 20), "rouge", l=P)
    # pince à riveter : tête, bras fixe, levier, embout et rivet dans l'axe
    x = 92; z = 13; add("riv_fixe", cad(f"translate([{x},0,{z - 9}])linear_extrude(18)offset(3)offset(-3)polygon([[-14,78],[14,78],[16,30],[2,10],[-20,-20],[-34,-98],[-48,-96],[-36,-12],[-14,28]]);", 28), "rouge", l=V)
    add("riv_levier", cad(f"translate([{x},0,{z - 6}])linear_extrude(12)offset(3)offset(-3)polygon([[17.4,58],[30,54],[36,20],[58,-40],[66,-96],[53,-98],[44,-44],[20,8],[17.4,28]]);", 28), "acier", (10, 0, 0), V)
    add("riv_gaine", cad(f"translate([{x},0,{z - 9}])difference(){{linear_extrude(18)offset(3)polygon([[48,-46],[56,-44],[64,-100],[55,-102]]);translate([0,0,2.9])linear_extrude(12.2)offset(3.1)offset(-3)polygon([[17.4,58],[30,54],[36,20],[58,-40],[66,-96],[53,-98],[44,-44],[20,8],[17.4,28]]);}}", 24), "grip", (10, 0, 0), V)
    add("riv_nez", tour([(2, 78.1), (9, 78.1), (9, 84), (6, 90), (2, 90)], (x, 0, z), B_, 6), "acier_noir", l=V); add("rivet", reunir(tour([(.05, 80), (1.5, 80), (1.5, 90.2), (6, 90.2), (6, 92), (3.2, 93), (3.2, 104), (.05, 104)], (x, 0, z), B_, 24)), "alu", (0, 12, 0), V)
    add("riv_embouts", reunir(*[tour([(1.4 + .4 * i, 0), (7, 0), (7, 5), (5, 10), (1.4 + .4 * i, 10)], (x + 42 + 17 * i, 88, .1), H, 6) for i in range(3)]), "chrome", l=V); return R

# ================================================================ consommables : agrafes, rivets, lames (agrandis)
def consommables():
    R, add = serie("agrafes_rivets_lames"); A, V, L = "Agrafes de garniture", "Rivets aveugles", "Lames de couteau de découpe"
    sap = [(.05, 0), (11, 0), (12, 1.5), (11, 3.4), (4, 4), (4, 7), (9, 8), (9, 9.4), (4, 10)] + [p for i in range(6) for p in ((3, 11 + 5 * i), (7 - .5 * i, 13.4 + 5 * i), (6.6 - .5 * i, 14.4 + 5 * i), (3, 14 + 5 * i))] + [(1, 44), (.05, 44)]
    for i, (x, y, k) in enumerate(((-84, 84, "blanc"), (-52, 84, "blanc"), (-84, 50, "bleu"), (-52, 50, "bleu"), (-84, 16, "caoutchouc"), (-52, 16, "caoutchouc"))): add(f"agrafe{i}", tour(sap, (x, y, .1), H, 32), k, l=A)
    for i, (x, y, r, h) in enumerate(((2, 84, 4, 15), (32, 84, 4, 15), (62, 84, 4, 15), (2, 44, 5, 20), (32, 44, 5, 20), (62, 44, 5, 20))):
        add(f"rivet{i}", tour([(1.9, 0), (r, 0), (r, h), (r * 2, h), (r * 1.9, h + 1.4), (r, h + 3), (1.9, h + 3)], (x, y, 2.2), H, 32), "alu", l=V); add(f"clou{i}", tour([(.05, 0), (r * .85, 0), (r * .7, 2.1), (1.8, 2.1), (1.8, h + 40), (.6, h + 46), (.05, h + 46)], (x, y, 0), H, 20), "acier", l=V)
    for i, (x, w) in enumerate(((-66, 26), (-20, 36), (34, 48))): add(f"lame{i}", cad(f"translate([{x},-92,0]){{linear_extrude(1.8)difference(){{offset(2)offset(-2)square([15,78]);translate([7.5,64])circle(3.4);translate([7.5,48])circle(3.4);}}translate([0,0,0])cube([{w},13,1.8]);translate([0,-3,0])hull(){{cube([{w},3.2,.5]);translate([0,3,0])cube([{w},.2,1.8]);}}}}", 28), "acier", l=L)
    return R

# ================================================================ ventouses, couteau à tirer, fil de découpe
def depose():
    R, add = serie("depose_vitrage"); V, C, F = "Ventouses de pose", "Couteau de découpe à tirer", "Fil de découpe et poignées"
    for i, x in enumerate((-128, -8)):
        o = (x, 50, 0); add(f"cloche{i}", tour([(.05, 5), (20, 8), (38, 4), (48, 0), (51, .4), (44, 9), (30, 16), (.05, 18)], o, H, 80), "caoutchouc", l=V); add(f"coupelle{i}", rond_([(.05, 18.1), (34, 15.6), (36, 18), (30, 26), (14, 30), (.05, 30)], o, H, 1.2, 64), "alu", l=V)
        add(f"came{i}", cad(f"translate([{x},50,0]){{translate([-6,-14,29.8])cube([12,28,14]);translate([-9,-46,37])rotate([10,0,0])linear_extrude(5)offset(4)offset(-4)square([18,40]);}}", 20), "rouge", (0, 0, 0), V)
    add("barre", reunir(cad("for(x=[-128,-8])translate([x-6,56,43.9])cube([12,10,22]);", 12), cable([(-150, 61, 66), (-110, 61, 66), (-26, 61, 66), (14, 61, 66)], 8, 24, 30)), "acier_noir", l=V); add("barre_g", suivant(bague([(8.1, 0), (11, 0), (11, 82), (8.1, 82)], r=1, n=32, k=2), (-109, 61, 66), A_), "grip", l=V)
    # couteau : manche, tige, lame en L ; câble et poignée de traction
    y = -58; add("c_manche", rond_([(4.2, 0), (10, 0), (12, 6), (10, 30), (12, 60), (11, 88), (4.2, 90)], (-168, y, 12.2), A_, 2), "orange", l=C); add("c_tige", reunir(cyl_(4, 128, (-164, y, 12.2), A_, 24), pave((-36, y, 10), (24, 16, 15), 1.5)), "acier", l=C)
    add("c_lame", cad(f"translate([-44,{y - 34},.3])linear_extrude(2)offset(1)offset(-1)polygon([[0,26],[16,26],[16,10],[44,10],[44,0],[0,0]]);translate([-40,{y - 9},.3])cube([8,9,4]);", 16), "acier_noir", (0, -12, 0), C)
    add("c_cable", cable([(-24.4, y, 12), (-6, y, 12), (10, y - 4, 7), (26, y - 10, 6), (40, y - 14, 7.2)], 1.6, 10, 50), "acier", l=C); add("c_tire", rond_([(.05, -34), (6, -34), (7, -30), (6, 0), (7, 30), (6, 34), (.05, 34)], (46.4, y - 14, 7.2), B_, 1.5), "orange", l=C)
    o = (112, 52, 0); add("bobine", bouge(cad("difference(){union(){cylinder(r=34,h=3);cylinder(r=14,h=28);translate([0,0,25])cylinder(r=34,h=3);}translate([0,0,-1])cylinder(r=8,h=60);}", 56), o), "acier_noir", l=F)
    add("fil", bouge(reunir(*[tore(27, 1.6, 4.8 + 3.1 * i, n=56, m=8) for i in range(7)], ann(14.1, 26, 3.2, 24.8, 40)), o), "laiton", l=F); add("fil_b", cable([(112 + 28.6, 52, 14), (140, 20, 11), (128, -8, 8), (120, -40, 7.4)], .9, 8, 50), "laiton", l=F)
    for i, yy in enumerate((-46, -88)): add(f"poignee{i}", rond_([(.05, -32), (6, -32), (7.2, -28), (6, -4), (4, 0), (6, 4), (7.2, 28), (6, 32), (.05, 32)], (120, yy, 7.4), A_, 1.2), "rouge", l=F)
    return R

# ================================================================ pistolet à cartouche sur batterie, couché sur le côté
def cartouche():
    R, add = serie("pistolet_cartouche"); P, C = "Pistolet, berceau et crémaillère", "Cartouche et canule entaillée en V"; y, z = 38., 25.
    add("berceau", cad(f"translate([-112,{y},{z}])rotate([0,90,0])difference(){{cylinder(r=24.6,h=166);translate([0,0,-1])cylinder(r=22.4,h=180);translate([-60,-40,8])cube([60,80,152]);translate([-60,-10,-1])cube([60,20,20]);}}translate([-112,{y},{z}])rotate([0,90,0])difference(){{cylinder(r=24.6,h=3);translate([0,0,-1])cylinder(r=10,h=8);translate([-60,-10,-1])cube([60,20,20]);}}", 64), "acier_noir", l=P)
    def f(p):
        d = uni(8, barre(p, (76, y, z), (112, y, z), 24, 21), barre(p, (96, y - 14, z), (112, y - 104, z), 15, 13)); d = np.maximum(d, 54.2 - p[:, 0]); return oter(1, d, np.maximum(np.hypot(p[:, 1] - y, p[:, 2] - z) - 5, -p[:, 0]))
    add("corps", mouler(f, (52, y - 120, 0), (136, y + 26, 50), 2.6, .05, 40), "vert", l=P); add("gachette", cad(f"translate([0,0,{z - 6}])linear_extrude(12)offset(2)offset(-2)polygon([[70,{y - 24.4}],[82,{y - 27}],[85,{y - 58}],[76,{y - 58}]]);", 20), "acier_noir", l=P)
    add("batterie", plaque(82, 142, y - 143, y - 118.6, 2, 48, 6, 2, 5), "acier_noir", l=P); add("cremaillere", reunir(pave((112, y, z), (118, 7, 7), .4), pave((174, y, z), (8, 18, 18), 2), tour([(.05, 0), (20, 0), (20, 4), (.05, 4)], (48.4, y, z), A_, 40)), "chrome", l=P)
    e = (0, 0, 34); add("cart", rond_([(.05, 0), (21.6, 0), (21.6, 148), (.05, 148)], (-101, y, z), A_, .6, 56), "blanc", e, C); add("cart_bande", suivant(ann(21.65, 21.95, 40, 116, 56, .1), (-101, y, z), A_), "bleu", e, C)
    add("cart_col", rond_([(.05, 0), (8.6, 0), (8.6, 14), (.05, 14)], (-101.2, y, z), AM, .5), "blanc", e, C); add("canule", cad(f"translate([-115.4,{y},{z}])rotate([0,-90,0])difference(){{union(){{cylinder(r=9.4,h=8);translate([0,0,7.9])cylinder(r1=8,r2=5,h=46);}}translate([0,0,2])cylinder(r=3.2,h=60);translate([0,0,55])rotate([90,0,0])rotate([0,0,0])linear_extrude(8)polygon([[-4,1],[4,1],[0,-14]]);}}", 40), "jaune", e, C); return R

# ================================================================ colle, primaire et nettoyant
def colle():
    R, add = serie("colle"); C, P = "Cartouche de colle", "Nettoyant, primaire noir et applicateurs"; o = (-34, 40, 0)
    add("cart", rond_([(.05, 0), (22, 0), (22, 98), (9, 101), (9, 112), (.05, 112)], o, H, .7, 56), "blanc", l=C); add("bande", bouge(ann(22.05, 22.5, 12, 84, 56, .1), o), "bleu", l=C); add("canule", suivant(cad("difference(){union(){cylinder(r=10,h=9);translate([0,0,8.9])cylinder(r1=8.6,r2=4.6,h=48);}translate([0,0,-1])cylinder(r=3,h=99);translate([0,0,57])rotate([90,0,0])linear_extrude(12)polygon([[-4,1],[4,1],[0,-15]]);}", 40), (8, 2, 10.1), AM), "jaune", (0, 0, 0), C)
    for i, (x, h, k, kb) in enumerate(((14, 58, "translucide", "blanc"), (50, 50, "caoutchouc", "acier_noir"))): add(f"flacon{i}", rond_([(.05, 0), (15, 0), (16, 2), (16, h), (9, h + 9), (9, h + 13), (.05, h + 13)], (x, 48, .1), H, 1.4, 48), k, l=P); add(f"bouchon{i}", bouge(molette(11, 14, 22), (x, 48, h + 13.2)), kb, (0, 0, 14), P)
    for i, x in enumerate((-36, 0, 36)): add(f"tampon{i}", rond_([(.05, 0), (3, 0), (3, 62), (.05, 62)], (x, -98, 6.2), B_, .4, 20), "bois", l=P); add(f"tampon_l{i}", rond_([(3.1, 48), (8, 50), (8, 74), (.05, 76), (.05, 62.2), (3.1, 62.2)], (x, -98, 8.2), B_, 1, 28), "laine", l=P)
    return R

# ================================================================ réparation d'impact : pont, injecteur, lampe, résine
def kit():
    R, add = serie("kit_reparation"); P, L, S = "Pont et injecteur sur le vitrage", "Lampe à ultraviolets", "Résine, films et lame"; o = (-28, 34)
    add("verre", plaque(-104, 48, -36, 104, 0, 5, 8, .6), "verre", l="Vitrage avec un impact"); t = np.radians([10, 75, 130, 200, 265, 320]); add("impact", reunir(*[trait([(o[0], o[1]), (o[0] + r * np.cos(a), o[1] + r * np.sin(a)), (o[0] + r * 1.5 * np.cos(a + .25), o[1] + r * 1.5 * np.sin(a + .25))], 1.1, 5.05) for a, r in zip(t, (13, 10, 14, 11, 13, 10))]), "encre", l="Vitrage avec un impact")
    add("pieds", reunir(*[tour([(.05, 0), (17, 0), (17, 1.2), (10, 8), (5, 11), (5, 26), (.05, 26)], (o[0] + x, o[1] + 34, 5.1), H, 40) for x in (-44, 44)]), "caoutchouc", (0, 0, 24), P)
    add("pont", cad(f"translate([{o[0]},{o[1]},31.2])difference(){{linear_extrude(8)offset(5)offset(-5)union(){{translate([-54,24])square([108,20]);circle(17);translate([-9,0])square([18,30]);}}translate([0,0,-1])cylinder(r=7.6,h=20);}}translate([{o[0]},{o[1] - 13},5.1])cylinder(r=2.4,h=26);", 40), "bleu", (0, 0, 24), P)
    add("injecteur", tour([(1.4, 0), (4, 0), (4, 5), (7.4, 9), (7.4, 44), (1.4, 44)], (*o, 5.4), H, 32), "acier", (0, 0, 52), P); add("piston", reunir(tour([(.05, 20), (1.3, 20), (1.3, 50), (.05, 50)], (*o, 5.4), H, 20), bouge(molette(10, 14, 18), (*o, 49.6))), "rouge", (0, 0, 78), P)
    add("lampe", cad("translate([82,34,0])difference(){linear_extrude(20)offset(8)offset(-8)translate([-19,-68])square([38,136]);translate([-14,-20,-1])cube([28,80,4]);}", 32), "grip", (0, 0, 0), L); add("lampe_b", reunir(plaque(68, 96, 12, 90, 20.05, 21.4, 4, .3), bouge(cyl_(5, 2, ch=.5), (82, -10, 20.05))), "violet", (0, 0, 0), L)
    for i, x in enumerate((-90, -62)): add(f"resine{i}", rond_([(.05, 0), (9, 0), (9, 26), (4, 31), (4, 34), (.05, 34)], (x, -68, .1), H, .8, 32), "resine", l=S); add(f"resine_b{i}", bouge(tour([(.05, 0), (5.4, 0), (5, 9), (1.4, 18), (.05, 18)], (0, 0, 0), H, 24), (x, -68, 34.2)), "acier_noir", l=S)
    add("films", reunir(*[plaque(-38 + 3 * i, -8 + 3 * i, -88 + 3 * i, -58 + 3 * i, .05 + .6 * i, .55 + .6 * i, 1, .05) for i in range(3)]), "translucide", l=S); add("lame", cad("translate([28,-72,0])difference(){linear_extrude(.9)square([40,22],center=true);translate([-9,-1.5,-1])cube([18,3,4]);}translate([8,-64,0])cube([40,5,3]);", 12), "acier", l=S); return R

# ================================================================ panneaux de principe
def fond(add, X, Y, W, Hh): add("fond", plaque(X, X + W, Y, Y + Hh, .05, 5, 7, .8), "panneau")
def panneau_couches():
    """coupe d'une bosse réparée ; épaisseurs grossies, sans échelle commune"""
    R = []; X, Y, W, Hh = -575., -505., 565., 300.; add = lambda n, m, k: R.append(("jauge_peinture", "g_c_" + n, m, k, (0, 0, 0), "Principe : couches d'une réparation")); fond(add, X, Y, W, Hh); z = 5.05; x0, x1 = X + 18, X + 262; u = np.linspace(0, 1, 41); xs = x0 + (x1 - x0) * u
    cr = np.exp(-((u - .5) / .17) ** 2)                                                   # creux de la tôle
    b = Y + 124; hh = [("tole", "acier", b - 34 * cr - 54, b - 34 * cr - 20), ("epoxy", "epoxy", b - 34 * cr - 19.4, b - 34 * cr - 5), ("mastic", "mastic", b - 34 * cr - 4.4, np.where(cr > .02, b - 4.4 + 5 * np.sqrt(np.clip(cr, 0, 1)), b - 4.4)), ("garn", "gris", None, b + 24), ("base", "teinte", b + 24.6, b + 42), ("vernis", "vernis", b + 42.6, b + 64)]
    haut_m = np.maximum(b - 34 * cr - 4.4, hh[2][3]); T = []
    for n, k, lo, hi in hh:
        lo = haut_m + .6 if lo is None else lo; lo, hi = (np.broadcast_to(np.asarray(v, float), xs.shape) for v in (lo, hi)); g = hi > lo + .4 if n == "mastic" else np.ones(41, bool); i = np.flatnonzero(g)
        P = [[round(float(xs[j]), 2), round(float(lo[j]), 2)] for j in i] + [[round(float(xs[j]), 2), round(float(hi[j]), 2)] for j in i[::-1]]; add(n, plat(f"polygon({P});", z, {"vernis": 9, "base": 9}.get(n, 8), 12), k)
    # étiquettes alignées à droite, reliées à leur couche
    tr = []; ym = {"vernis": b + 53, "base": b + 33, "garn": b + 14, "epoxy": b - 12.5, "tole": b - 38}
    for i, (n, t, v) in enumerate((("vernis", "VERNIS", "50 µm env."), ("base", "BASE (TEINTE)", "15 à 25 µm"), ("garn", "APPRÊT GARNISSANT", "50 à 100 µm"), ("mastic", "MASTIC", "2 à 3 mm / passe"), ("epoxy", "APPRÊT ÉPOXY", "sur tôle nue"), ("tole", "TÔLE", "0,7 mm env."))):
        y = Y + 213 - 31 * i; T += [ecrit(t, 14, X + 290, y - 5, 5.02, "g", 150), ecrit(v, 13, X + 448, y - 5, 5.02, "g", 110)]
        tr.append(trait([(x1 - 6, ym[n]), (X + 272, y), (X + 286, y)] if n != "mastic" else [((x0 + x1) / 2 + 6, b - 14), (x1 - 34, b - 14 + 6), (X + 272, y), (X + 286, y)], 1.6, z + 9.1 if n in ("vernis", "base", "garn", "mastic") else z + 9.1, .6))
    add("traits", reunir(*tr), "rouge"); T += [ecrit("COUCHES D'UNE RÉPARATION", 20, X + W / 2, Y + 262, 5.02, "c", 500), ecrit("Épaisseurs grossies, sans échelle commune", 12.5, X + W / 2, Y + 13, 5.02, "c", 500)]; add("texte", reunir(*T), "encre"); return R
def panneau_cordon():
    """bord de pare-brise : cordon triangulaire frais, puis écrasé par le verre (cotes grossies 7 fois)"""
    R = []; X, Y, W, Hh = 10., -505., 565., 300.; add = lambda n, m, k: R.append(("colle", "g_d_" + n, m, k, (0, 0, 0), "Principe : cordon de colle avant et après la pose")); fond(add, X, Y, W, Hh); z = 5.05; k = 7.; c1, c2 = X + 142, X + 423; b = Y + 72; T = []
    re = lambda x, y, w, h: f"translate([{x},{y}])square([{w},{h}]);"; y0 = b + 14 + k                       # dessus de l'ancien cordon arasé
    add("tole", plat(re(c1 - 105, b, 210, 13.4) + re(c2 - 105, b, 210, 13.4), z, 8), "acier"); add("ancien", plat(re(c1 - 28, b + 14, 56, k - .6) + re(c2 - 28, b + 14, 56, k - .6), z, 8), "gris"); w, h = 8 * k, 13 * k
    add("colle", plat(f"polygon([[{c1 - w / 2},{y0}],[{c1 + w / 2},{y0}],[{c1 + 2},{y0 + h}],[{c1 - 2},{y0 + h}]]);translate([{c2 - 41},{y0}])offset(8)offset(-8)square([82,{6.5 * k}]);", z, 9, 32), "caoutchouc"); v = 4.6 * k
    add("verre", plat(re(c1 - 105, y0 + h + 14, 210, v * .62) + re(c2 - 105, y0 + 6.5 * k + 6.6, 210, v), z, 8), "verre_p"); add("noir", plat(re(c1 - 60, y0 + h + 9, 120, 4.4) + re(c2 - 60, y0 + 6.5 * k + .6, 120, 5.4), z, 8), "encre")
    add("fleches", reunir(fleche([(c1 + 78, y0 + h + 6), (c1 + 78, y0 + h - 40)], 9, z)), "air"); q = [trait([(c1 - w / 2, b - 6), (c1 + w / 2, b - 6)], 2.2, z, .6), trait([(c1 - 52, y0), (c1 - 52, y0 + h)], 2.2, z, .6), trait([(c2 + 60, y0), (c2 + 60, y0 + 6.5 * k)], 2.2, z, .6)]
    q += [trait([(x - 6, y), (x + 6, y)], 1.6, z, .6) for x, y in ((c1 - 52, y0), (c1 - 52, y0 + h), (c2 + 60, y0), (c2 + 60, y0 + 6.5 * k))] + [trait([(x, b - 11), (x, b - 1)], 1.6, z, .6) for x in (c1 - w / 2, c1 + w / 2)]; add("cotes", reunir(*q), "rouge")
    T += [ecrit("CORDON DE COLLE DE PARE-BRISE", 20, X + W / 2, Y + 268, 5.02, "c", 520), ecrit("1  AVANT LA POSE", 15, c1, Y + 242, 5.02, "c", 220), ecrit("2  VERRE POSÉ", 15, c2, Y + 242, 5.02, "c", 220), ecrit("8 mm", 14, c1, b - 25, 5.02), ecrit("13 mm", 14, c1 - 60, y0 + h / 2 - 5, 5.02, "d"), ecrit("moitié", 14, c2 + 69, y0 + 17, 5.02, "g", 42)]
    T += [ecrit("verre", 13, c2 - 128, y0 + 6.5 * k + 16, 5.02, "c", 34), ecrit("tôle", 13, c2 - 122, b + 1, 5.02, "c", 28)]
    T += [ecrit("Ancien cordon arasé à 1 mm environ : la colle neuve s'accroche dessus", 13, X + W / 2, Y + 14, 5.02, "c", 530)]; add("texte", reunir(*T), "encre"); return R

ENS = [marteaux, debosselage, ponceuse, mastic, peinture, jauge, garnitures, consommables, depose, cartouche, colle, kit, panneau_couches, panneau_cordon, etabli]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; S, G = {}, {}
    for f in ENS:
        k = f.__name__; F = f"{RC}/{k}.pkl"
        if not os.path.exists(F) or any(k.startswith(v) for v in voulu): t = time.time(); r = f(); pickle.dump(r, open(F, "wb")); print(f"{k}: {sum(len(x[2][1]) for x in r)} triangles, {time.time() - t:.0f} s", flush=True)
        (a, b), (a1, b1) = LIEU.get(k, ((0, 0), (0, 0)))
        for p, n, m, mat, e, l in pickle.load(open(F, "rb")):
            S[f"oc_{k}_{n}"] = poser(m, a, b, 0); g = {"call": f"oc_{k}_{n}();", "mat": f"{TH}_{mat}", "explode": vers(e[0] + a1 - a, e[1] + b1 - b, e[2])}
            if l: g["label"] = l
            if n.startswith("g_"): g["variante"] = True
            G.setdefault(p, []).append(g)
    print("total", sum(len(m[1]) for m in S.values()), "triangles")
    open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write(f"// Fichier produit par outils/{TH}_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()))
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json"); d = json.load(open(J))
    for p in d["pieces"]: p["geo"] = G.pop(p["id"]); p["explode"] = [0, 0, 0]
    assert not G, G.keys(); used = {g["mat"] for p in d["pieces"] for g in p["geo"]}; assert used <= set(d["materiaux"]), used - set(d["materiaux"]); d["materiaux"] = {k: v for k, v in d["materiaux"].items() if k in used}
    open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
