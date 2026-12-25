#!/usr/bin/env python3
"""Pneumatiques et géométrie (vue « outillage_pneu ») : écrit scad/outillage_pneu_formes.scad et la géométrie (« geo ») du manifeste.

    COEURS=0,1 python3 outils/outillage_pneu_formes.py            # ensembles du cache compris
    COEURS=0,1 python3 outils/outillage_pneu_formes.py pistolet   # refait seulement les ensembles dont le nom commence ainsi

Machines réduites au quart (cotes réelles dans le code, facteur Q), outils à main de 0,6 à 2 fois leur taille, posés sur l'établi (z = 0).
À l'éclaté seulement (variantes) : deux panneaux de principe, balourd et angles de géométrie.
Repère d'un ensemble : a vers la droite, b vers le fond de l'établi, c vers le haut (mm)."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module
from outillage_outils import *
from outillage_serrage_formes import filetage, ressort_, fleche, etabli
from outillage_moteur_formes import mano, monter, leve_, cyl_, ann, molette, agr, plat, pastille
ICI = os.path.dirname(os.path.abspath(__file__)); TH = "outillage_pneu"; RC = os.path.expanduser("~/.cache/" + TH); os.makedirs(RC, exist_ok=True)
Q = .25                                                       # échelle des machines
# place de chaque ensemble sur l'établi : (monté, éclaté)
LIEU = {"demonte_pneu": ((-400, 300), (-415, 340)), "equilibreuse": ((-20, 300), (-85, 345)), "geometrie": ((350, 300), (385, 350)),
        "pistolet": ((-430, 0), (-430, 95)), "valve": ((-140, 0), (-150, 95)), "tpms": ((90, 0), (75, 95)), "leviers": ((375, 5), (375, 95)),
        "pince": ((-425, -290), (-425, -90)), "masses": ((-190, -290), (-200, -92)), "reparation": ((105, -290), (100, -80)), "jauge": ((425, -290), (435, -95))}

def PQ(a0, a1, b0, b1, c0, c1, r=20, cg=5, k=5): return plaque(*(x * Q for x in (a0, a1, b0, b1, c0, c1)), r * Q, cg * Q, k)
def K(txt, fn=48): return cad(f"scale({Q}){{{txt}}}", fn)
def CQ(r, h, o, d=(0, 0, 1), n=32, ch=2): return cyl_(r * Q, h * Q, tuple(x * Q for x in o), d, n, ch * Q)
def TQ(C, r, n=12, m=40): return cable([tuple(x * Q for x in p) for p in C], r * Q, n, m)
def axe_a(P, o, n=64): return suivant(secteur([(r * Q, z * Q) for r, z in P], n=n), tuple(x * Q for x in o), (1, 0, 0))
def serie(F):
    R = []
    def add(n, m, k, e=(0, 0, 0), l=None, f=F): R.append((f, n, m, k, e, l))
    return R, add

# ================================================================ roue 205/55 R16, axe z, face extérieure vers +z, z = 0 au milieu (cotes réelles)
def roue():
    pn = secteur([(r * Q, z * Q) for r, z in [(204, -84), (222, -96), (262, -108), (292, -100), (309, -84), (316, -60)] + [p for x in (-42, -14, 14, 42) for p in ((316, x - 5), (308, x - 4), (308, x + 4), (316, x + 5))] + [(316, 60), (309, 84), (292, 100), (262, 108), (222, 96), (204, 84), (204, 74), (232, 70), (262, 92), (292, 80), (299, 0), (292, -80), (262, -92), (232, -70), (204, -74)]], n=96)
    ja = secteur([(r * Q, z * Q) for r, z in [(203, -70), (203, -83), (219, -84), (219, -90), (198, -89), (196, -68), (170, -40), (168, 30), (196, 62), (198, 89), (219, 90), (219, 84), (203, 83), (203, 66), (176, 32), (178, -38)]], n=96)
    vo = K("translate([0,0,40])difference(){linear_extrude(40)difference(){union(){circle(78);for(i=[0:4])rotate(72*i)for(s=[-1,1])hull(){rotate(s*9)translate([60,0])circle(15);rotate(s*15)translate([168,0])circle(13);}}circle(38.5);for(i=[0:4])rotate(72*i+36)translate([54,0])circle(8);}}", 48)
    return pn, reunir(ja, vo)

# ================================================================ démonte-pneu à plateau
def demonte_pneu():
    R, add = serie("demonte_pneu"); T = (-60, -40); B, P_, D_, C_, S_ = "Bâti et plateau tournant", "Pédales de commande", "Détalonneur (palette et appui)", "Colonne et bras", "Tête de montage"
    add("bati", reunir(PQ(-350, 350, -330, 330, 48, 620, 60, 14, 8), PQ(20, 160, 300, 482, 48, 700, 20)), "rouge", l=B); add("pieds", reunir(*[CQ(36, 47, (x, y, 0)) for x in (-280, 280) for y in (-260, 260)]), "caoutchouc", l=B)
    add("plinthe", PQ(-300, 300, -339, -330.2, 70, 230, 10, 2), "acier_noir", l=B)
    add("pedales", reunir(*[reunir(PQ(x - 14, x + 14, -440, -339.4, 122, 138, 4, 2), K(f"translate([{x - 42},-505,138])difference(){{translate([0,0,-4])cube([84,84,16]);for(i=[1:5])translate([-1,i*14-3,8])cube([86,5,10]);}}", 16)) for x in (-200, -60, 80)]), "acier", (0, -26, 0), P_)
    add("pivot", CQ(105, 61, (*T, 620.2), n=48), "acier_noir", (0, 0, 6), B)
    add("plateau", K(f"translate([{T[0]},{T[1]},681.5])difference(){{linear_extrude(24)offset(-25)offset(25)union(){{circle(130);for(i=[0:3])rotate(90*i)translate([0,-55])square([290,110]);}}translate([0,0,-1])cylinder(r=45,h=60);for(i=[0:3])rotate(90*i)translate([140,-9,-1])cube([130,18,60]);}}", 48), "acier", (0, 0, 14), B)
    add("mors", K(f"translate([{T[0]},{T[1]},705.8])for(i=[0:3])rotate(90*i){{translate([150,-36,0])cube([135,72,20]);translate([0,30,0])rotate([90,0,0])linear_extrude(60)polygon([[222,19],[285,19],[285,44],[262,84],[240,84],[228,66],[234,60],[224,50],[230,44],[222,36]]);}}", 24), "acier_noir", (0, 0, 32), "Mors de serrage")
    add("mors_plast", K(f"translate([{T[0]},{T[1]},705.8])for(i=[0:3])rotate(90*i)translate([238,-32,84.3])cube([26,64,9]);", 24), "orange", (0, 0, 40), "Mors de serrage")
    add("colonne", PQ(20, 160, 332, 480, 700.4, 1560, 18, 5), "acier_noir", (0, 34, 0), C_)
    add("bras", K("translate([90,0,1560.5])difference(){linear_extrude(90)offset(12)offset(-12)translate([-50,-245])square([100,730]);translate([-23.5,-209.5,-1])cube([47,47,100]);}", 32), "gris", (0, 34, 0), C_)
    add("tige", reunir(PQ(68, 112, -208, -164, 905.3, 1950, 3, 2), PQ(58, 122, -218, -154, 1950, 1968, 8, 3)), "chrome", (0, 34, 22), C_)
    add("levier", reunir(CQ(11, 90, (140.3, -186, 1605), (1, 0, 0)), CQ(24, 60, (225, -186, 1605), (1, 0, 0), ch=8)), "acier_noir", (16, 34, 0), C_)
    # tête : pied cintré au rayon du bord de jante, bec relevé, galet
    te = K(f"""translate([{T[0]},{T[1]},0])rotate(-45){{
 difference(){{rotate(-21)rotate_extrude(angle=42)polygon([[196,800],[248,800],[254,812],[244,836],[214,840],[196,818]]);rotate(-24)translate([190,-30,770])rotate([16,0,0])cube([80,50,42]);}}
 hull(){{translate([205,-34,828])cube([38,68,4]);translate([178,-31,890])cube([62,62,15]);}}}}""", 96)
    add("tete", te, "chrome", (0, 34, 22), S_); u = np.array([np.cos(-np.pi / 4), np.sin(-np.pi / 4)]); add("galet", CQ(17, 44, (T[0] + 259 * u[0], T[1] + 259 * u[1], 812), n=28, ch=4), "orange", (0, 34, 22), S_)
    # détalonneur : bras coudé, palette cintrée, vérin
    br = K("translate([0,0,325])linear_extrude(60)for(p=[[[385,290],[540,260]],[[540,260],[590,-40]]])hull(){translate(p[0])circle(24);translate(p[1])circle(24);}translate([385,290,300])cylinder(r=34,h=110);translate([351,262,308])cube([40,56,94]);translate([351,150,355])rotate([0,90,0])cylinder(r=16,h=210);", 40)
    add("det_bras", reunir(br, TQ([(590, -50, 370), (592, -80, 470), (592, -130, 600), (592, -200, 640)], 13)), "acier_noir", (44, 0, 0), D_); add("det_poignee", TQ([(592, -201.5, 640.5), (592, -290, 650)], 19, 16, 6), "caoutchouc", (44, 0, 0), D_)
    add("det_palette", K("translate([565,-40,355])difference(){intersection(){translate([-330,0,-140])difference(){cylinder(r=331,h=280);translate([0,0,-1])cylinder(r=319,h=300);}translate([-60,0,0])rotate([0,90,0])linear_extrude(80)offset(40)offset(-40)translate([-130,-170])square([260,340]);}}", 120), "acier", (44, 0, 0), D_)
    add("det_appui", K("translate([350.3,-190,220])difference(){cube([24,300,300]);for(i=[0:6])translate([16,-1,18+i*40])cube([20,302,18]);}", 16), "caoutchouc", (16, 0, 0), D_); return R

# ================================================================ équilibreuse, arbre d'axe a à c = 740
def incline(M, o, deg):
    """plan de travail (x à droite, y vers le haut) posé en o, face vers le lecteur et relevée de deg vers le plafond"""
    s, c = np.sin(np.radians(deg)), np.cos(np.radians(deg)); assert s >= 0; return base(M, np.array(o, float), np.array([1., 0, 0]), np.array([0, s, c]), np.array([0, -c, s]))
def equilibreuse():
    R, add = serie("equilibreuse"); B, E, M_, G = "Bâti et arbre", "Écran et clavier", "Bras de mesure", "Carter de protection"; H = "cones_ecrou"; A0 = 740
    add("bati", PQ(-440, 100, -250, 250, 30, 880, 50, 14, 8), "bleu", l=B); add("pieds", reunir(*[CQ(36, 29.5, (x, y, 0)) for x in (-380, 40) for y in (-190, 190)]), "caoutchouc", l=B)
    add("bac", K("translate([-440,-250,880.4])difference(){linear_extrude(45)offset(40)offset(-40)square([540,370]);for(i=[0:4])for(j=[0:1])translate([26+i*99,26+j*165,8])linear_extrude(60)offset(14)offset(-14)square([90,153]);}", 24), "acier_noir", l=B)
    s = lambda P, n=64: axe_a(P, (0, 0, A0), n); add("palier", s([(24, 100.4), (82, 100.4), (82, 150), (60, 178), (24, 178)]), "acier_noir", l=B)
    add("arbre", s([(.2, 100.4), (19.5, 100.4), (19.5, 178.4), (112, 178.4), (115, 182), (115, 289.6), (80, 289.6), (80, 200), (19, 200), (19, 470), (15, 476), (.2, 476)]), "chrome", l=B)
    add("filet", suivant(sens(tube(np.c_[19 * Q * np.cos(t := np.linspace(0, 2 * np.pi * 17, 17 * 16)), 19 * Q * np.sin(t), (330 + t * 8 / 2 / np.pi) * Q], .45, 4)), (0, 0, A0 * Q), (1, 0, 0)), "chrome", l=B)
    # écran relevé de 8 degrés vers le plafond ; mêmes grandeurs affichées que sur les machines courantes : une valeur par plan
    o = (-170 * Q, 175 * Q, 1190 * Q); I = lambda m: incline(m, o, 8); add("ecran_boitier", reunir(I(plaque(-66, 66, -42, 42, -12, 0, 6, 1)), PQ(-210, -130, 200, 245, 870 + 11, 1190, 8)), "acier_noir", l=E); add("ecran", I(plaque(-59, 59, -29, 36, .05, .8, 2, .2)), "ecran", l=E)
    an = lambda x, r0, r1, a0, a1: secteur([(r0, .85), (r1, .85), (r1, 1.05), (r0, 1.05)], a0, a1, 48)
    add("affichage", I(reunir(*[ecrit(t, 13, x, -4, .85, e=.15) for t, x in (("15", -40), ("5", 40))], bouge(an(0, 14, 16, 0, 360), (0, 4, 0)), bouge(an(0, 5, 6, 0, 360), (0, 4, 0)), *[ecrit(t, 5, x, -20, .85, e=.15) for t, x in (("g intérieur", -37), ("g extérieur", 37))], *[ecrit(t, 5, x, 26, .85, e=.15) for t, x in (("PLAN 1", -38), ("PLAN 2", 38))])), "affiche", l=E)
    add("touches", I(reunir(*[plaque(x - 4.5, x + 4.5, -38.5, -32.5, .05, 1.4, 1.5, .3) for x in (-45, -30, -15, 0, 15, 30)])), "gris", l=E); add("touche_depart", I(plaque(43, 57, -38.5, -32.5, .05, 1.6, 1.5, .3)), "vert", l=E)
    add("mesure", reunir(CQ(10, 46, (100.5, -188, 838), (1, 0, 0)), CQ(17, 8, (139, -188, 838), (1, 0, 0)), CQ(9, 60, (122, -188, 838), (0, -1, 0)), CQ(17, 40, (122, -240, 838), (0, -1, 0), ch=6)), "orange", (14, 0, 0), M_)
    g = K(f"translate([118,0,{A0}])rotate([90,0,90]){{rotate(-8)rotate_extrude(angle=92)translate([362,0])square([10,300]);translate([0,0,290])rotate(-8)rotate_extrude(angle=92)translate([300,0])square([66,9]);}}", 120)
    add("carter", reunir(g, TQ([(99, 200, 850), (112, 262, 900), (124, 285, 966)], 16)), "coque", l=G)
    # serrage de la roue : tout s'enfile sur l'arbre, dans l'ordre de montage
    add("ressort", suivant(ressort_(27 * Q, 2.6 * Q, 200.5 * Q, 261.6 * Q, 5, 22, 6), (0, 0, A0 * Q), (1, 0, 0)), "ressort", (34, 0, 0), "Ressort", H); add("cone", s([(19.4, 262), (50, 262), (50, 268), (26, 324), (19.4, 324)], 72), "acier", (62, 0, 0), "Cônes de centrage", H)
    add("cloche", s([(42, 330.4), (66, 330.4), (70, 336), (66, 372), (24, 372), (24, 362), (54, 360), (54, 344), (42, 344)], 72), "caoutchouc", (155, 0, 0), "Écrou rapide et cloche", H)
    ec = K(f"translate([372.4,0,{A0}])rotate([0,90,0])difference(){{union(){{cylinder(r=44,h=60);for(i=[0:1])rotate(180*i+20)hull(){{translate([30,0,18])cylinder(r=14,h=28);translate([96,0,24])cylinder(r=11,h=22);}}cylinder(r1=52,r2=44,h=14);}}translate([0,0,-1])cylinder(r=21.4,h=90);}}", 48); add("ecrou", ec, "rouge", (172, 0, 0), "Écrou rapide et cloche", H)
    for i, (r0, r1, h, x) in enumerate(((44, 27, 50, 8), (66, 42, 56, 46), (92, 62, 62, 96))): add(f"cone{i}", bouge(secteur([(5, 0), (r0 * .25, 0), (r0 * .25, 2), (r1 * .25, h * .25), (5, h * .25)], n=56), (x, -86, 0)), "acier", (6, -6, 0), "Cônes de centrage", H)
    pn, ja = roue(); w = lambda m: suivant(m, (250 * Q, 0, A0 * Q), (1, 0, 0)); add("pneu", w(pn), "pneu_ctx", (100, 0, 0), "Roue sur l'équilibreuse", "roue"); add("jante", w(ja), "jante_ctx", (100, 0, 0), "Roue sur l'équilibreuse", "roue"); return R

# ================================================================ géométrie : roue sur plateau tournant, griffe et cible, poste à caméras
def geometrie():
    R, add = serie("banc_geometrie"); pn, ja = roue(); C1, C2, C3, C4 = "Cible et griffe de roue", "Plateau tournant", "Caméras", "Poste et écran"; W = np.array([-85., 50., 0]); rot = -28.; h0 = 50.                 # dessus du plateau : 50 mm réels
    P = lambda m: bouge(tourner(m, rot), W); z = (h0 + 316) * Q; f = lambda m: P(suivant(m, (0, 0, z), (0, -1, 0)))                       # axe de roue vers le lecteur
    add("pneu", f(pn), "pneu_ctx", (0, 0, 26), "Roue sur le plateau tournant", "roue"); add("jante", f(ja), "jante_ctx", (0, 0, 26), "Roue sur le plateau tournant", "roue")
    add("pl_base", P(K("difference(){linear_extrude(18)offset(15)offset(-15)square([440,440],center=true);translate([0,0,8])cylinder(r=178,h=30);}", 64)), "acier_noir", l=C2)
    add("pl_billes", P(reunir(*[bouge(secteur([(12 * Q * np.sin(a), -12 * Q * np.cos(a)) for a in np.linspace(0, np.pi, 7)], n=12), (r * Q * np.cos(t), r * Q * np.sin(t), 20.2 * Q)) for r, k in ((70, 8), (135, 14)) for t in np.arange(k) * 2 * np.pi / k])), "laiton", l=C2)
    add("pl_disque", P(reunir(K("translate([0,0,32.4])difference(){cylinder(r=172,h=17.4);for(i=[-6:6])translate([-200,i*26-3,14])cube([400,6,10]);}", 72))), "acier", (0, 0, 13), C2)
    add("pl_echelle", P(reunir(*[trait([((183 + (0 if i % 5 else -2)) * Q * np.cos(t), (183) * Q * np.sin(t)), ((197 if i % 5 else 206) * Q * np.cos(t), (197 if i % 5 else 206) * Q * np.sin(t))], .5, 18 * Q + .02) for i in range(-15, 16) for t in [np.radians(-90 + 2 * i)]])), "encre_claire", l=C2)
    # griffe : 4 bras sur le rebord de la jante, moyeu, cible perpendiculaire à la roue, tournée vers les caméras
    yv = -(108 * Q); g = K("for(i=[0:3])rotate(45+90*i){translate([0,-9,0])cube([213,18,14]);translate([199,-15,-17])cube([14,30,32]);}cylinder(r=46,h=30);translate([0,0,28])cylinder(r=15,h=80);", 40)
    e = -30 * np.array([np.sin(np.radians(-rot)) * 1., np.cos(np.radians(rot))]); ex = (float(e[0]), float(e[1]), 26); add("griffe", P(suivant(g, (0, yv - .3, z), (0, -1, 0))), "alu", ex, C1)
    add("griffe_poignee", P(suivant(molette(26 * Q, 20 * Q, 12), (0, yv - .3 - 108.4 * Q, z), (0, -1, 0))), "rouge", ex, C1)
    # panneau de la cible : normale vers l'avant du véhicule (+a avant rotation), légèrement relevée
    yc = yv - 60 * Q - 21; ci = lambda m: P(base(m, np.array([4.6, yc, z + 9]), np.array([0, 1., 0]), np.array([0, 0, 1.]), np.array([1., 0, 0]))); add("cible", ci(reunir(plaque(-20, 20, -25, 25, 0, 2.4, 2, .3), plaque(16, 22, -13, -5, -5.5, -.0, 1, .2))), "acier_noir", ex, C1)
    add("cible_pts", ci(reunir(*[bouge(secteur([(.05, 0), (r, 0), (r, .25), (.05, .25)], n=20), (x, y, 2.42)) for i, x in enumerate((-14, -7, 0, 7, 14)) for j, y in enumerate((-19, -11.4, -3.8, 3.8, 11.4, 19)) for r in [2.9 if (i, j) in ((1, 1), (3, 4), (3, 1), (1, 4)) else 1.9]])), "encre_claire", ex, C1)
    # poste : chariot, mât, poutre à deux caméras perpendiculaire à la marche du véhicule (raccourcie), écran droit
    m = np.array([95., 5., 0]); mv = lambda M: bouge(M, m); add("poste", mv(reunir(PQ(-170, 170, -130, 130, 60, 620, 30, 10), PQ(-190, 190, -150, 150, 620, 650, 30, 6), PQ(-35, 35, 60, 125, 650, 1500, 10))), "gris", l=C4); add("roulettes", mv(reunir(*[CQ(30, 28, (x - 14, y, 30.2), (1, 0, 0)) for x in (-140, 140) for y in (-100, 100)], *[CQ(12, 40, (x, y, 24)) for x in (-140, 140) for y in (-100, 100)])), "caoutchouc", l=C4)
    add("tiroirs", mv(reunir(*[PQ(-145, 145, -136, -130.2, c, c + 150, 8, 2) for c in (90, 260, 430)])), "acier_noir", l=C4)
    o = np.array([0, 40 * Q, 960 * Q]) + m; J = lambda M: incline(M, o, 6); add("ecran_boitier", reunir(J(plaque(-62, 62, -38, 38, -8, 0, 4, .8)), mv(PQ(-30, 30, 20 + 44, 64 + 20, 900, 1000, 4))), "acier_noir", l=C4); add("ecran", J(plaque(-58, 58, -34, 34, .05, .7, 2, .2)), "ecran", l=C4)
    L = [("Carrossage", "-0°50'", 14), ("Chasse", "+4°10'", -3), ("Parallélisme", "0°06'", -20)]; add("affichage", J(reunir(*[ecrit(t, 7, -53, y, .75, "g", 52, e=.15) for t, _, y in L], *[ecrit(v, 9, 33, y - 1, .75, "d", 36, e=.15) for _, v, y in L])), "affiche", l=C4); add("voyants", J(reunir(*[plaque(38, 52, y - 1, y + 7, .75, .95, 1, .05) for _, _, y in L])), "voyant", l=C4)
    cz = 1520; t2 = lambda M: bouge(tourner(M, rot), m + [0, 0, 0]); add("poutre", t2(reunir(PQ(-32, 32, -440, 440, cz - 19.6, cz + 60, 12, 4))), "orange", (0, 0, 16), C3)
    add("cameras", t2(reunir(*[reunir(PQ(-125, -32.4, y - 55, y + 55, cz - 35, cz + 75, 12, 5), suivant(ann(5, 9, 0, 4, 32), (-125 * Q + .1, y * Q, (cz + 20) * Q), (-1, 0, 0))) for y in (-370, 370)])), "acier_noir", (0, 0, 16), C3); add("optiques", t2(reunir(*[suivant(secteur([(.05, 0), (4.9, 0), (4.4, 1.6), (.05, 2.6)], n=28), (-125 * Q - .1, y * Q, (cz + 20) * Q), (-1, 0, 0)) for y in (-370, 370)])), "verre", (0, 0, 16), C3); return R

# ================================================================ pistolet de gonflage à manomètre, couché sur l'établi (échelle 0,8)
def pistolet():
    R, add = serie("pistolet_gonflage"); k = .8; D = mano(34, 12, 2, "bar", 2.4, 4, vert=(1.8, 3.)); zc = D["zc"]; o = np.array([-30., 75, 0]); y0 = 75 - 34 - 17.5; P, F_, M_ = "Corps, gâchette et entrée d'air", "Flexible et embout à agrafe", "Manomètre"
    L = [(f, n, m, c, e, M_) for f, n, m, c, e, l in monter("pistolet_gonflage", D, "m_", o, leve_(26, 48, 70, 88))]; yc = y0 - 10; y1 = yc
    co = cad(f"""difference(){{union(){{translate([-62,{yc},{zc}])rotate([0,90,0])cylinder(r=13,h=122);translate([-30,{yc},{zc}])rotate([-90,0,0])cylinder(r=9,h=15);
 hull(){{translate([44,{yc},{zc}])sphere(13);translate([62,{yc - 40},{zc}])sphere(12.5);}}hull(){{translate([62,{yc - 40},{zc}])sphere(12.5);translate([66,{yc - 98},{zc}])sphere(12);}}}}
 translate([-30,{yc + 5.5},{zc}])rotate([-90,0,0])cylinder(r=5.7,h=30);translate([-63,{yc},{zc}])rotate([0,90,0])cylinder(r=6,h=14);}}""", 40); add("corps", co, "alu", l=P)
    add("gachette", cad(f"translate([0,0,{zc - 6}])linear_extrude(12)offset(1.5)offset(-1.5)polygon([[-6,{yc - 13.4}],[22,{yc - 13.4}],[30,{yc - 40}],[40,{yc - 92}],[31,{yc - 96}],[18,{yc - 44}],[8,{yc - 24}],[-6,{yc - 22}]]);", 24), "rouge", (-14, -8, 0), P)
    add("entree", suivant(reunir(secteur([(.05, 0), (9, 0), (9, 9), (.05, 9)], n=6), bague([(.05, 8.9), (4.5, 8.9), (4.5, 16), (6, 18), (6, 21), (4, 24), (4, 31), (.05, 31)], n=28, r=.3)), (66.5, yc - 109.6, zc), (0, -1, 0)), "laiton", l=P)
    add("raccord", suivant(secteur([(3.5, 0), (9, 0), (9, 12), (3.5, 12)], n=6), (-62.3, yc, zc), (-1, 0, 0)), "laiton", l=F_)
    C = [(-70, yc, zc), (-100, yc, zc), (-134, yc - 20, 10), (-140, yc - 62, 6), (-105, yc - 92, 6), (-62, yc - 76, 6), (-64, yc - 44, 6), (-28, yc - 44, 6.2), (-8, yc - 72, 7), (-8, yc - 104, 9.2)]
    C = [(-70, yc, zc), (-98, yc, zc), (-128, yc - 16, 10), (-140, yc - 52, 6), (-122, yc - 90, 6), (-80, yc - 98, 8), (-50, yc - 98, 9.2)]; add("flexible", cable(C, 4.8, 12, 90), "caoutchouc", l=F_)
    add("embout", suivant(bague([(4.9, -2), (7, -2), (7, 12), (9, 14), (9, 40), (5, 40), (5, 20), (4.9, 18)], n=36, r=.6), (-52, yc - 98, 9.3), (1, 0, 0)), "chrome", l=F_)
    add("agrafe", cad(f"translate([-32,{yc - 98},0]){{translate([0,9.2,4.3])cube([12,4,10]);translate([0,13,5.3])linear_extrude(8)polygon([[-16,8],[-14,11],[8,4],[21,-2],[21,-9.6],[18,-9.6],[18,-3.6],[6,0],[0,0]]);}}", 16), "acier", (0, 8, 0), F_)
    R += L; return [(f, n, agr(m, k), {"boitier": "acier_noir"}.get(c, c), tuple(x * k for x in e), l) for f, n, m, c, e, l in R]

# ================================================================ démonte-obus, outil à quatre branches, tire-valve
def valve():
    R, add = serie("outil_valve"); O, C, T = "Démonte-obus à manche", "Outil à quatre fonctions", "Tire-valve"; k = 1.5; h = 12.9
    s = lambda P, o, d, n=32: suivant(secteur([(r * k, z * k) for r, z in P], n=n), o, d)
    o = (-78, 62, h); add("manche", suivant(agr(molette(9, 48, 10, 1.6), k), o, (1, 0, 0)), "rouge", l=O); add("tige_o", s([(.05, 48.1), (3.2, 48.1), (3.2, 92), (2.6, 96), (1.5, 96), (1.5, 84), (.05, 84)], o, (1, 0, 0)), "acier", l=O)
    ob = [(.05, 0), (1, 0), (1, 6), (2.6, 6.4), (2.6, 11), (1.6, 12), (1.6, 18), (2.2, 19), (2.2, 21), (1, 21.4), (1, 26), (.05, 26)]; add("obus", s(ob, (66.2, 62, h), (1, 0, 0)), "laiton", (18, 0, 0), "Obus de valve")
    x, y, z = -48, -2, 8.1
    cr = cad(f"translate([{x},{y},{z}])rotate([0,90,0])difference(){{union(){{for(a=[0,90,180,270])rotate([a,0,0])cylinder(r=8,h=32);sphere(9);}}}}", 6); add("croix", reunir(*[suivant(secteur([(.05, 0), (8, 0), (8, 24), (6.6, 27), (.05, 27)], n=6), (x, y, z), d) for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0))]), "chrome", l=C)
    add("croix_filets", reunir(suivant(filetage(5.6, 26.8, 42, 1.4, 14), (x, y, z), (1, 0, 0)), suivant(filetage(4.4, 26.8, 42, 1.4, 14), (x, y, z), (-1, 0, 0)), suivant(cad("translate([0,0,26.8])difference(){cylinder(r=3.6,h=14);translate([-.9,-5,9])cube([1.8,10,9]);}", 28), (x, y, z), (0, 1, 0)), suivant(secteur([(.05, 26.8), (4.6, 26.8), (1.6, 40), (.05, 40)], n=20), (x, y, z), (0, -1, 0))), "acier", l=C)
    # tire-valve : levier et tête taraudée qui se visse sur la valve
    add("levier_v", reunir(cable([(-92, -62, 8), (-40, -62, 8), (20, -60, 8), (62, -48, 8)], 5.5, 16, 50), suivant(bague([(.05, 0), (9, 0), (9, 5), (7, 8), (7, 22), (.05, 22)], n=6, r=.3), (60, -48.6, 9), (.95, .3, 0))), "chrome", l=T); add("poignee_v", cable([(-101, -62, 8), (-99, -62, 8), (-50, -62, 8), (-48, -62, 8)], 7.8, 20, 20), "bleu", l=T)
    d = np.array([.95, .3, 0]); q = np.array([60, -48.6, 9]) + 22.4 * d / np.linalg.norm(d); va = secteur([(.05, 0), (3.9, 0), (3.9, 12), (5.6, 13), (6.6, 30), (8.4, 32), (8.4, 34), (6.4, 36), (6.4, 39), (9, 41), (9, 45), (.05, 45)], n=36); add("valve_c", suivant(va, tuple(q), tuple(d)), "caoutchouc", (12, 4, 0), "Valve de roue en caoutchouc"); return R

# ================================================================ outil de capteur de pression, et capteur
def tpms():
    R, add = serie("outil_tpms"); O, C = "Outil de lecture et de programmation", "Capteur de roue"; add("coque", plaque(-44, 44, -72, 72, 0, 26, 16, 5, 9), "grip", l=O); add("face", plaque(-38, 38, -66, 66, 25.98, 27.4, 11, .6, 7), "coque", l=O)
    add("antenne", suivant(bague([(.05, 0), (10, 0), (9, 24), (6, 28), (.05, 28)], n=36, r=2), (0, 71.6, 13), (0, 1, 0)), "acier_noir", l=O)
    add("ecran", plaque(-32, 32, -2, 58, 27.42, 27.9, 3, .15), "ecran", l=O); add("affichage", reunir(ecrit("CAPTEUR AVG", 6, -28, 47, 27.95, "g"), ecrit("2,4 bar", 13, 0, 27, 27.95), ecrit("21 °C", 6, -28, 15, 27.95, "g", 20), ecrit("pile OK", 6, 28, 15, 27.95, "d", 29), ecrit("433 MHz", 6, -28, 3, 27.95, "g")), "affiche", l=O)
    add("touches", reunir(*[bouge(cyl_(6.5, 2, ch=.6), (x, y, 27.42)) for x in (-23, 23) for y in (-20, -46)], bouge(ann(9.5, 15, 0, 1.8, 40, .6), (0, -33, 27.42))), "gris", l=O); add("touche_ok", bouge(cyl_(7.5, 2.4, ch=.7), (0, -33, 27.42)), "vert", l=O)
    ca = reunir(plaque(64, 108, -20, 16, 0, 17, 7, 3, 6), suivant(secteur([(.05, 0), (6, 0), (6, 6), (.05, 6)], n=6), (86, 15.6, 9), (0, 1, 0))); add("capteur", ca, "acier_noir", (8, 0, 0), C)
    add("cap_joint", suivant(bague([(4, 0), (8.6, 0), (8.6, 3), (6.6, 5), (6.6, 9), (4, 9)], n=36), (86, 21.8, 9), (0, 1, 0)), "caoutchouc", (8, 6, 0), C); add("cap_tige", suivant(reunir(secteur([(.05, 0), (3.9, 0), (3.9, 9.2), (.05, 9.2)], n=24), filetage(3.9, 9.1, 40, 1.1, 14)), (86, 21.7, 9), (0, 1, 0)), "alu", (8, 0, 0), C)
    add("cap_ecrou", suivant(bague([(4.1, 0), (9, 0), (9, 2), (7.6, 2.2), (7.6, 9), (4.1, 9)], n=6, r=.1), (86, 31.4, 9), (0, 1, 0)), "chrome", (8, 14, 0), C); return R

# ================================================================ leviers et protections de jante (échelle 0,6)
def leviers():
    R, add = serie("leviers_protections"); L, P, T = "Leviers démonte-pneu", "Protège-jante", "Protections de tête et de mors"
    for i, (y, c) in enumerate(((58, "bleu"), (28, "rouge"))):
        pr = [(-150, 6, 7, 7), (-60, 6, 7, 7), (60, 6, 8, 6), (115, 7, 12, 3.6), (140, 12, 13, 2.6), (156, 15, 10, 2.2), (162, 17, 5, 1.8)]; X = np.array(pr, float); s = np.linspace(-150, 162, 60); v = [np.interp(s, X[:, 0], X[:, j]) for j in (1, 2, 3)]; n = 20; t = np.arange(n) * 2 * np.pi / n; V = []; F = []
        for x, z, w, h in zip(s, *v): V.append(np.c_[np.full(n, x), y + w * np.cos(t), z + 2.2 + h * np.sin(t)])
        for a in range(59): F += [[a * n + j, a * n + (j + 1) % n, (a + 1) * n + (j + 1) % n] for j in range(n)] + [[a * n + j, (a + 1) * n + (j + 1) % n, (a + 1) * n + j] for j in range(n)]
        V = np.vstack(V + [[[s[0], y, v[0][0] + 2.2], [s[-1], y, v[0][-1] + 2.2]]]); F += [[1200, (j + 1) % n, j] for j in range(n)] + [[1201, 1180 + j, 1180 + (j + 1) % n] for j in range(n)]; add(f"levier{i}", sens((V, np.array(F))), "chrome", l=L)
        add(f"gaine{i}", suivant(bague([(7.15, 0), (9.2, 0), (9.2, 86), (7.15, 86)], n=28, r=.8), (-148, y, 9.2), (1, 0, 0)), c, l=L)
    # protège-jante : profilé en U cintré au rayon du rebord
    U = [(120, 0), (131, 0), (131, 18), (127.5, 18), (127.5, 4), (123.5, 4), (123.5, 14), (120, 14)]
    for i, x in enumerate((-95, 5)): add(f"protege{i}", bouge(secteur(U, 68, 112, 120), (x, -148, 0)), "orange", l=P)
    # semelles de tête (pied cintré) et coiffes de mors
    for i, x in enumerate((92, 140)): add(f"semelle{i}", cad(f"translate([{x},-40,0])difference(){{linear_extrude(12)offset(3)offset(-3)polygon([[-18,-16],[18,-16],[21,0],[14,16],[-14,16],[-21,0]]);translate([-11,-20,4])cube([22,28,20]);}}", 32), "gris_clair", l=T)
    for i, x in enumerate((92, 140)): add(f"coiffe{i}", cad(f"translate([{x},-4,0])difference(){{linear_extrude(20)offset(2.5)square([25,15],center=true);translate([-11,-6,3])cube([22,30,20]);}}", 24), "vert", l=T)
    return R

# ================================================================ pince à masses
def pince():
    R, add = serie("pince_masses"); l1, l2 = "Branches et tête marteau", "Poignées gainées"
    A = "[[-6,10],[8,12],[34,15],[60,14],[74,6],[78,-2],[70,-3],[60,3],[38,4],[12,-6],[-20,-14],[-118,-34],[-120,-26],[-40,-6]]"; B = "[[-6,-10],[8,-12],[30,-15],[56,-14],[72,-8],[78,-5],[70,-3.6],[56,-4],[36,-5],[12,6],[-20,14],[-118,34],[-120,26],[-40,6]]"
    add("branche1", cad(f"difference(){{translate([0,0,4])linear_extrude(7.9)offset(1.5)offset(-1.5)polygon({A});translate([0,0,-1])cylinder(r=4.6,h=40);}}translate([40,8,4])hull(){{translate([0,4,0])cube([18,3,7.9]);translate([2,14,-2])cube([14,6,12]);}}", 32), "acier", l=l1)
    add("branche2", cad(f"difference(){{translate([0,0,12.1])linear_extrude(7.9)offset(1.5)offset(-1.5)polygon({B});translate([0,0,-1])cylinder(r=4.6,h=40);}}", 32), "acier_noir", l=l1); add("axe", reunir(cyl_(4.4, 20, (0, 0, 2)), cyl_(8, 2.6, (0, 0, 20.1)), cyl_(8, 2.6, (0, 0, 1.3))), "chrome", (0, 0, 22), l1)
    gp = lambda s, z, y0: cad(f"translate([0,0,{z}])difference(){{linear_extrude(12.6)offset(5)polygon([[-116,{s * 30}],[-116,{s * 31}],[-46,{s * 14.6}],[-46,{s * 13.6}]]);translate([0,0,2.2])linear_extrude(8.1)offset(1.6)offset(-1.5)polygon({A if s < 0 else B});}}", 24)
    add("poignee1", gp(-1, 1.8, 0), "bleu", l=l2); add("poignee2", gp(1, 9.9, 0), "bleu", l=l2); return [(f, n, agr(bouge(m, (0, 0, -1.25)), 1.15), c, tuple(x * 1.15 for x in e), l) for f, n, m, c, e, l in R]

def masses():
    """masses adhésives en barrette et masses à agrafe (échelle 1,5)"""
    R, add = serie("masses"); k = 1.5; A, G = "Masses adhésives", "Masses à agrafe"
    for i, (y, t) in enumerate(((40, "5"), (14, "10"))):
        n = 6 if t == "5" else 4; w = 15 if t == "5" else 23; add(f"bande{i}", plaque(-60, 60 if i else 60, y - 11, y + 11, 0, 1, 2, .2), "ruban", l=A)
        X = [-60 + (120 - n * w) / (n + 1) * (j + 1) + w * j + w / 2 for j in range(n)]; add(f"adh{i}", reunir(*[plaque(x - w / 2, x + w / 2, y - 9.5, y + 9.5, 1.02, 6.4, 1.5, .8, 4) for x in X]), "zinc", l=A); add(f"adh_t{i}", reunir(*[ecrit(t, 8, x, y - 4, 6.42) for x in X]), "encre", l=A)
    for i, (x, L, t) in enumerate(((-38, 34, "20"), (6, 42, "30"), (52, 28, "15"))):                       # corps cintré au rayon du rebord, agrafe en acier à ressort
        a = np.degrees(L / 2 / 200); add(f"agr{i}", bouge(secteur([(196, 0), (208, 0), (209, 4), (207, 9), (200, 10), (196, 7)], 90 - a, 90 + a, 360), (x, -234, 0)), "zinc", l=G); add(f"agr_t{i}", ecrit(t, 7, x, -36, 9.9, e=1.), "encre", l=G)
        add(f"clip{i}", cad(f"translate([{x},-234,0])rotate(90)rotate([0,0,-2])rotate_extrude(angle=4)polygon([[208.6,1.5],[210.4,1.5],[211,11.2],[205,14],[199,13],[193,8],[191,3],[192.4,2.4],[194.6,7.2],[199.6,11.4],[205,12.3],[208.8,10.2]]);", 360), "acier", l=G)
    return [(f, n, agr(m, k), c, tuple(x * k for x in e), l) for f, n, m, c, e, l in R]

# ================================================================ réparation : mèches, champignon, râpe, aiguille, roulette, dissolution
def reparation():
    R, add = serie("reparation_pneu"); M_, C, P = "Râpe, aiguille et mèches (dépannage)", "Champignon", "Fraise, dissolution et roulette"
    def manche(x, c): return suivant(bague([(.05, -36), (6, -36), (9.5, -30), (8.5, -8), (10, 0), (8.5, 8), (9.5, 30), (6, 36), (.05, 36)], n=28, r=2), (x, 52, 10.2), (1, 0, 0)), c
    for n, x, c in (("rape", -120, "rouge"), ("aiguille", -38, "bleu")): m, c = manche(x, c); add(n + "_manche", m, c, l=M_)
    t = np.linspace(0, 1, 150); a = 2 * np.pi * 9 * t; add("rape_tige", reunir(suivant(secteur([(.05, 0), (3, 0), (3, 34), (2.4, 36), (2.4, 84), (.3, 92), (.05, 92)], n=20), (-120, 42, 10.2), (0, -1, 0)), *[suivant(sens(tube(np.c_[2.5 * np.cos(a + p), 2.5 * np.sin(a + p), 36 + 46 * t], .75, 5)), (-120, 42, 10.2), (0, -1, 0)) for p in (0, np.pi)]), "acier", l=M_)
    add("aiguille_tige", suivant(cad("difference(){union(){cylinder(r=3,h=66);translate([0,0,66])cylinder(r1=3,r2=1.2,h=26);}translate([-1.1,-9,68])cube([2.2,18,15]);translate([-.6,-9,80])cube([1.2,18,20]);}", 24), (-38, 42, 10.2), (0, -1, 0)), "acier", l=M_)
    add("meches", reunir(*[cable([(x, y + 1.5 * np.sin(x / 9 + i), 3.1) for x in np.linspace(-138, -28, 9)], 3.1, 10, 50) for i, y in enumerate((-60, -69, -78))]), "meche", l=M_)
    # champignon agrandi 1,6 fois : coupelle souple, tige, conducteur métallique
    k = 1.6; o = np.array([52., 34, 0]); add("champ_disque", bouge(secteur([(.05, 0), (22 * k, 0), (22 * k, .5), (14 * k, 1.9 * k), (4 * k, 2.3 * k), (.05, 2.3 * k)], n=72), o), "caoutchouc", l=C); add("champ_anneau", bouge(tore(15 * k, .8, 2.9, n=60, m=8), o), "bleu", l=C)
    add("champ_tige", bouge(secteur([(.05, 0), (3 * k, 0), (3 * k, 28 * k), (2 * k, 33 * k), (.05, 33 * k)], n=30), o + [0, 0, 2.3 * k + .02]), "caoutchouc", l=C); add("champ_fil", bouge(secteur([(.05, 0), (1.9 * k, 0), (1.1 * k, 14 * k), (.05, 15 * k)], n=20), o + [0, 0, 35.35 * k]), "acier", l=C)
    add("tube_colle", reunir(suivant(cad("hull(){translate([0,0,0])scale([1.4,.12,1])cylinder(r=12,h=1);translate([0,0,56])cylinder(r=11,h=2);}cylinder(r=1,h=1);translate([0,0,57])cylinder(r1=11,r2=5,h=5);", 40), (112, 54, 11.2), (0, -1, 0))), "gris_clair", l=P); add("tube_bouchon", suivant(molette(6.5, 13, 14), (112, -8.4, 11.2), (0, -1, 0)), "bleu", l=P)
    add("fraise", reunir(suivant(cad("cylinder(r=3,h=34);translate([0,0,33.9])difference(){cylinder(r1=9,r2=5,h=26);for(i=[0:9])rotate(36*i)translate([10.4,0,-1])rotate([0,-8.8,0])cylinder(r=1.8,h=40);}", 40), (34, -48, 9.3), (1, 0, 0))), "acier", l=P)
    add("roulette", reunir(cad("translate([128,-66,12])rotate([0,90,0])difference(){cylinder(r=12,h=5);for(i=[0:23])rotate(15*i)translate([12.4,0,-1])cylinder(r=.8,h=9);}translate([124,-68,10])cube([12.5,4,4]);translate([122.2,-68.5,5])cube([2,34,14]);translate([136.8,-68.5,5])cube([2,34,14]);translate([122.2,-36,5])cube([16.6,2,14]);", 48)), "acier", l=P)
    add("roulette_manche", suivant(bague([(.05, 0), (5, 0), (7.5, 10), (6.4, 20), (7.6, 30), (.05, 32)], n=26, r=1), (130.5, -33.8, 12), (0, 1, 0)), "bois", l=P); return [(f, n, agr(m, 1.15), c, tuple(x * 1.15 for x in e), l) for f, n, m, c, e, l in R]

# ================================================================ jauge de profondeur (échelle 1,6), posée sur un morceau de bande de roulement
def jauge():
    R, add = serie("jauge_profondeur"); J, S = "Jauge à affichage", "Bande de roulement (exemple)"; k = 1.6
    # bloc de gomme : rainure principale au centre, témoin d'usure au fond
    g = cad("rotate([90,0,90])translate([0,0,-62])linear_extrude(124)polygon([[-34,0],[34,0],[34,28],[26,28],[25,15.5],[19,15.5],[18,28],[5,28],[4,15.2],[-4,15.2],[-5,28],[-18,28],[-19,15.5],[-25,15.5],[-26,28],[-34,28]]);translate([-48,-4.1,15.1])cube([12,8.2,2.6]);", 24); add("gomme", bouge(g, (0, -10, 0)), "caoutchouc", l=S)
    # jauge debout, semelle posée sur la gomme, tige au fond de la rainure ; face droite vers le lecteur
    e = (0, 0, 30); f = lambda m: incline(m, (12, -14.5, 28.1), 0); add("j_corps", f(reunir(plaque(-34, 34, 0, 9, -9, 0, 2, .8), plaque(-23, 23, 8, 74, -9, 0, 5, 1.2))), "coque", e, J); add("j_ecran", f(plaque(-18, 18, 42, 64, .05, .5, 2, .1)), "ecran", e, J); add("j_affichage", f(reunir(ecrit("8,0", 11, -4, 47, .5, e=.2), ecrit("mm", 5, 12, 47, .5, e=.2))), "affiche", e, J)
    add("j_touches", f(reunir(*[bouge(cyl_(4.6, 1.4, ch=.4), (x, 27, .05)) for x in (-10, 10)])), "rouge", e, J); add("j_tige", cyl_(1.7, 12.8, (12, -10, 15.25), n=20), "chrome", (0, 0, 30), J)
    return R

# ================================================================ panneaux de principe
def fond(add, n, X, Y, W, H): add(n + "fond", plaque(X, X + W, Y, Y + H, .05, 5, 7, .8), "panneau")
def panneau_balourd():
    F = "equilibreuse"; l = "Principe : balourd statique et dynamique"; R = []; X, Y, W, H = -575., -505., 540., 300.; add = lambda n, m, k: R.append((F, "g_b_" + n, m, k, (0, 0, 0), l)); fond(add, "", X, Y, W, H); z = 5.05; T = []
    cx, cy = X + 132, Y + 172; r = 74
    rl = f"translate([{cx},{cy}])"; add("pneu1", plat(f"{rl}difference(){{circle({r});circle({r - 24});}}", z, 9, 80), "caoutchouc"); add("jante1", plat(f"{rl}difference(){{union(){{difference(){{circle({r - 24.2});circle({r - 32});}}for(i=[0:4])rotate(72*i+18)translate([0,-5])square([{r - 30},10]);circle(14);}}circle(6);}}", z, 7, 64), "alu")
    ro = [plat(f"{rl}translate([0,{-(r - 12)}])circle(10);", z + 9.02, 3, 32)]; ma = [plat(f"{rl}translate([-13,{r - 32}])square([26,9]);", z + 7.02, 5)]
    fl = [fleche([(cx + r + 20, cy - 8), (cx + r + 20, cy + 46)], 9, z), fleche([(cx + r + 20, cy + 8), (cx + r + 20, cy - 46)], 9, z)]
    # vue de face d'une roue coupée par les deux plans de correction
    dx, w, h = X + 390, 44, 74; q = f"translate([{dx},{cy}])"; add("pneu2", plat("".join(f"{q}translate([0,{s * (h - 12)}])offset(7)offset(-7)square([{2 * w},24],center=true);" for s in (-1, 1)), z, 9), "caoutchouc")
    add("jante2", plat(f"{q}for(s=[-1,1]){{translate([{-w + 5},s*{h - 28}-3.5])square([{2 * w - 10},7]);}}{q}translate([14,{-(h - 28)}])square([9,{2 * (h - 28)}]);", z, 7), "alu"); add("axe2", reunir(plat(f"{q}translate([-88,-5])square([102,10]);", z, 6), plat(f"translate([{cx - 5.8},{cy - 5.8}])square(11.6);", z, 5)), "acier")
    ro += [plat(f"{q}translate([{x},{y}])circle(9);", z + 9.02, 3, 32) for x, y in ((30, h - 12), (-30, -(h - 12)))]; ma += [plat(f"{q}translate([{x - 11},{y - 4}])square([22,8]);", z + 7.02, 5) for x, y in ((30, -(h - 34)), (-30, h - 34))]
    fl += [fleche([(dx + 64, cy + h - 12), (dx + 100, cy + h - 12)], 9, z), fleche([(dx - 64, cy - h + 12), (dx - 100, cy - h + 12)], 9, z)]
    add("lourd", reunir(*ro), "rouge"); add("masse", reunir(*ma), "vert"); add("fleches", reunir(*fl), "air")
    T += [ecrit("1  BALOURD STATIQUE", 14, cx + 10, Y + 273, 5.02, "c", 240), ecrit("2  BALOURD DYNAMIQUE", 14, dx, Y + 273, 5.02, "c", 260), ecrit("La roue saute : une masse,", 11, cx + 6, Y + 78, 5.02, "c", 220), ecrit("à l'opposé du point lourd", 11, cx + 6, Y + 62, 5.02, "c", 220), ecrit("La roue se dandine : une masse", 11, dx, Y + 78, 5.02, "c", 245), ecrit("sur chaque bord de la jante", 11, dx, Y + 62, 5.02, "c", 245)]
    add("leg1", plat(f"translate([{X + 120},{Y + 28}])circle(9);", z, 4, 32), "rouge"); add("leg2", plat(f"translate([{X + 290},{Y + 23}])square([24,10]);", z, 4), "vert"); T += [ecrit("point lourd", 12, X + 137, Y + 22, 5.02, "g"), ecrit("masse ajoutée", 12, X + 322, Y + 22, 5.02, "g")]; add("texte", reunir(*T), "encre"); return R
def panneau_angles():
    F = "banc_geometrie"; l = "Principe : parallélisme, carrossage, chasse"; R = []; X, Y, W, H = -20., -505., 595., 300.; add = lambda n, m, k: R.append((F, "g_a_" + n, m, k, (0, 0, 0), l)); fond(add, "", X, Y, W, H); z = 5.05; cy = Y + 170; x1, x2, x3 = X + 102, X + 298, X + 494
    ro = lambda x, y, w, h, a: f"translate([{x},{y}])rotate({a})offset(6)offset(-6)square([{w},{h}],center=true);"
    pn = ro(x1 - 58, cy, 24, 84, -7) + ro(x1 + 58, cy, 24, 84, 7) + ro(x2 - 58, cy, 28, 92, -8) + ro(x2 + 58, cy, 28, 92, 8)
    add("pneus", plat(pn + f"translate([{x3},{cy}])difference(){{circle(56);circle(37);}}", z, 9, 64), "caoutchouc"); add("jante", plat(f"translate([{x3},{cy}])difference(){{circle(36.8);circle(30);}}translate([{x3},{cy}])for(i=[0:4])rotate(72*i+18)translate([0,-4])square([32,8]);translate([{x3},{cy}])circle(9);", z, 6, 48), "alu")
    add("essieu", plat(f"translate([{x1 - 45.6},{cy - 4}])square([91.2,8]);translate([{x2 - 43.6},{cy - 4}])square([87.2,8]);", z, 5), "acier"); add("sol", plat(f"translate([{x2 - 90},{cy - 53}])square([180,4]);translate([{x3 - 78},{cy - 60.4}])square([156,4]);", z, 4), "gris")
    # axes : tirets noirs = référence, trait rouge = plan ou axe incliné
    def tir(x, y0, y1): return "".join(f"translate([{x - 1.1},{y}])square([2.2,7]);" for y in np.arange(y0, y1 - 6, 12))
    add("ref", plat(tir(x1 - 58, cy - 72, cy + 74) + tir(x1 + 58, cy - 72, cy + 74) + tir(x2 - 58, cy - 48, cy + 74) + tir(x2 + 58, cy - 48, cy + 74) + tir(x3, cy - 56, cy + 78), z + 9.05, .6), "orange")
    tr = lambda x, a, L: f"translate([{x},{cy}])rotate({a})translate([-1.6,{-L * .62}])square([3.2,{L * 1.6}]);"; add("incl", plat(tr(x1 - 58, -7, 74) + tr(x1 + 58, 7, 74) + tr(x2 - 58, -8, 74) + tr(x2 + 58, 8, 74) + f"translate([{x3},{cy}])rotate(-14)translate([-1.8,-57])square([3.6,138]);", z + 9.7, 1), "rouge")
    add("fleches", reunir(fleche([(x1, cy + 22), (x1, cy + 66)], 9, z), fleche([(x3 - 60, cy + 70), (x3 - 88, cy + 70)], 9, z)), "air")
    T = [ecrit(t, 14, x, Y + 273, 5.02, "c", 184) for t, x in (("PARALLÉLISME", x1), ("CARROSSAGE", x2), ("CHASSE", x3))]
    T += [ecrit(t, 11, x, y, 5.02, "c", 184) for t, x, y in (("vue de dessus :", x1, Y + 78), ("pincement à l'avant", x1, Y + 62), ("vue de face : négatif,", x2, Y + 78), ("le haut penche vers l'intérieur", x2, Y + 62), ("vue de côté : positive,", x3, Y + 78), ("pivot incliné vers l'arrière", x3, Y + 62))]
    T += [ecrit("avant", 9, x1, cy - 14, 5.02), ecrit("avant", 9, x3 - 72, cy + 82, 5.02), ecrit("Angles exagérés ; tirets : verticale ou axe du véhicule", 11, X + W / 2, Y + 22, 5.02, "c", 420)]; add("texte", reunir(*T), "encre"); return R

ENS = [demonte_pneu, equilibreuse, geometrie, pistolet, valve, tpms, leviers, pince, masses, reparation, jauge, panneau_balourd, panneau_angles, etabli]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; S, G = {}, {}
    for f in ENS:
        k = f.__name__; F = f"{RC}/{k}.pkl"
        if not os.path.exists(F) or any(k.startswith(v) for v in voulu): t = time.time(); r = f(); pickle.dump(r, open(F, "wb")); print(f"{k}: {sum(len(x[2][1]) for x in r)} triangles, {time.time() - t:.0f} s", flush=True)
        (a, b), (a1, b1) = LIEU.get(k, ((0, 0), (0, 0)))
        for p, n, m, mat, e, l in pickle.load(open(F, "rb")):
            S[f"op_{k}_{n}"] = poser(m, a, b, 0); g = {"call": f"op_{k}_{n}();", "mat": f"{TH}_{mat}", "explode": vers(e[0] + a1 - a, e[1] + b1 - b, e[2])}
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
