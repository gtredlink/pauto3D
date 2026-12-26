#!/usr/bin/env python3
"""Établi : étau, presse, perçage et soudage (vue « outillage_etabli ») : écrit scad/outillage_etabli_formes.scad et la géométrie (« geo ») du manifeste.

    COEURS=6,7 python3 outils/outillage_etabli_formes.py            # ensembles du cache compris
    COEURS=6,7 python3 outils/outillage_etabli_formes.py presse     # refait seulement les ensembles dont le nom commence ainsi

Machines réduites (presse au quart, poste à souder à 0,3, perceuse à 0,4, étau et masque à 0,5, touret à 0,62), petit outillage de 0,55 à 2 fois sa taille.
À l'éclaté seulement (variantes) : deux panneaux de principe, réparation d'un filetage et roulement à la presse.
Repère d'un ensemble : a vers la droite, b vers le fond de l'établi, c vers le haut (mm)."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module
from outillage_outils import *
from outillage_serrage_formes import ressort_, fleche, etabli
from outillage_moteur_formes import cyl_, molette, agr, plat
from outillage_pneu_formes import incline, serie, fond
ICI = os.path.dirname(os.path.abspath(__file__)); TH = "outillage_etabli"; RC = os.path.expanduser("~/.cache/" + TH); os.makedirs(RC, exist_ok=True)
# place de chaque ensemble sur l'établi : (monté, éclaté)
LIEU = {"presse": ((-455, 330), (-455, 385)), "perceuse": ((-215, 330), (-225, 385)), "touret": ((15, 330), (15, 385)), "poste": ((355, 335), (365, 390)),
        "etau": ((-425, 20), (-420, 140)), "meuleuse": ((-205, 20), (-205, 130)), "pistolet": ((30, 20), (42, 130)), "masque": ((215, 20), (225, 130)), "limes": ((445, 10), (450, 115)),
        "forets": ((-440, -300), (-440, -95)), "tarauds": ((-160, -300), (-160, -95)), "extracteurs": ((130, -300), (130, -95)), "filets": ((420, -300), (420, -95))}

class Ech:
    """formes en cotes réelles, réduites à l'échelle s"""
    def __init__(o, s): o.s = s
    def P(o, a0, a1, b0, b1, c0, c1, r=10, cg=3, k=4): return plaque(*(x * o.s for x in (a0, a1, b0, b1, c0, c1)), r * o.s, cg * o.s, k)
    def K(o, txt, fn=40): return cad(f"scale({o.s}){{{txt}}}", fn)
    def C(o, r, h, p, d=(0, 0, 1), n=32, ch=2): return cyl_(r * o.s, h * o.s, tuple(x * o.s for x in p), d, n, ch * o.s)
    def S(o, prf, p, d=(0, 0, 1), n=48, a0=0, a1=360): return suivant(secteur([(r * o.s, z * o.s) for r, z in prf], a0, a1, n), tuple(x * o.s for x in p), d)
    def T(o, C, r, n=12, m=40, sol=False):
        """câble galbé ; sol : posé sur l'établi, jamais dessous"""
        K, _ = courbe([tuple(x * o.s for x in p) for p in C], m); K = np.array(K)
        if sol: K[:, 2] = np.maximum(K[:, 2], r * o.s + .1)
        return sens(tube(K, r * o.s, n))
    def B(o, p, r, n=20): return bouge(secteur([(max(.02, r * np.sin(a)) * o.s, -r * np.cos(a) * o.s) for a in np.linspace(0, np.pi, 11)], n=n), tuple(x * o.s for x in p))
def AX(a0, h, txt): return f"translate([{a0},0,0])rotate([90,0,90])linear_extrude({h}){{{txt}}}"          # dessin (b, c) tiré le long de a
def FA(b0, h, txt): return f"translate([0,{b0},0])rotate([90,0,0])linear_extrude({h}){{{txt}}}"            # dessin (a, c) tiré vers l'avant, de b0 à b0 - h
def cadran(r, o):
    """manomètre droit, face vers le lecteur, centre de la face en o : (boîtier, fond, graduations, aiguille)"""
    f = lambda m: incline(m, o, 0); A = np.radians(np.linspace(225, -45, 11))
    return (f(bague([(.05, -r * .55), (r, -r * .55), (r, .9), (r * .9, .9), (r * .88, 0), (.05, 0)], r=.3, n=40, k=2)), f(secteur([(.05, .05), (r * .86, .05), (r * .86, .3), (.05, .3)], n=40)),
            f(reunir(*[trait([(r * .62 * np.cos(t), r * .62 * np.sin(t)), (r * .8 * np.cos(t), r * .8 * np.sin(t))], r * .07, .32, .15) for t in A])), f(trait([(r * .18, r * .1), (-r * .6, -r * .33)], r * .09, .5, .2)))
def orienter(R, deg):
    """tourne un ensemble et ses déplacements autour de la verticale"""
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg)); return [(f, n, tourner(m, deg), k, (e[0] * c - e[1] * s, e[0] * s + e[1] * c, e[2]), l) for f, n, m, k, e, l in R]
def triangles(L): return sum(len(x[2][1]) for x in L)

# ================================================================ presse d'atelier de 20 t à cadre fixe, au quart
def presse():
    F = "presse"; R, add = serie(F); E = Ech(.25); B, V, T_, M_, P_, J = "Bâti et goupilles", "Vérin, ressorts de rappel et manomètre", "Table et cales en V", "Mandrins de poussée", "Écran de protection", "Pompe à main"
    trous = "".join(f"translate([s*300,100,{c}])rotate([90,0,0])cylinder(r=14.6,h=200);" for c in range(367, 1100, 120))
    add("montants", E.K(f"for(s=[-1,1])difference(){{translate([s*300,0,60])linear_extrude(1440)difference(){{square([90,60],center=true);translate([s*8,0])square([90,44],center=true);}}{trous}}}", 20), "bleu", l=B)
    add("pieds", E.K("for(s=[-1,1]){translate([s*300,250,0])rotate([90,0,0])linear_extrude(500)polygon([[-45,0],[45,0],[45,10],[-35,10],[-35,59.5],[-45,59.5]]);}", 12), "bleu", l=B); add("traverse", E.K("for(b=[30.6,-42.6])translate([-300,b,130])cube([600,12,60]);", 12), "bleu", l=B)
    add("tete", E.K("for(s=[-1,1])scale([1,s,1])translate([-350,0,1370])rotate([90,0,90])linear_extrude(700)polygon([[30.6,0],[75,0],[75,10],[41,10],[41,120],[75,120],[75,130],[30.6,130]]);", 12), "bleu", l=B)
    add("boulons", reunir(*[E.S([(.1, 0), (15, 0), (15, 10), (.1, 10)], (a, -41.3, c), (0, -1, 0), 6) for a in (-318, -282, 282, 318) for c in (1405, 1465)]), "zinc", l=B)
    add("goupilles", reunir(*[E.C(13.6, 230, (s * 300, 100, 607), (0, -1, 0), 20) for s in (-1, 1)], *[E.S([(.1, 0), (22, 0), (22, 12), (.1, 12)], (s * 300, -130.4, 607), (0, -1, 0), 24) for s in (-1, 1)]), "chrome", (0, -26, 0), B)
    # table : deux profils en U de part et d'autre des montants, posés sur les goupilles
    add("table", E.K("for(s=[-1,1])scale([1,s,1])translate([-380,0,621.4])rotate([90,0,90])linear_extrude(760)polygon([[31,0],[80,0],[80,10],[42,10],[42,110],[80,110],[80,120],[31,120]]);", 12), "bleu", (0, 0, 0), T_)
    add("cales", E.K("for(s=[-1,1])translate([0,0,742])difference(){translate([s*90-50,-110,0])cube([100,220,50]);translate([s*38,0,-1])rotate(45)translate([-26,-26,0])cube([52,52,70]);for(b=[-70,70])translate([s*145,b,25])rotate([0,90,0])cylinder(r=9,h=30,center=true);}", 20), "acier_noir", (0, 0, 6), T_)
    add("roulement", reunir(E.S([(33, 793), (43, 793), (43, 833), (33, 833)], (0, 0, 0), n=48), E.S([(58, 793), (68, 793), (68, 833), (58, 833)], (0, 0, 0), n=48), *[E.B((50.5 * np.cos(t), 50.5 * np.sin(t), 813), 7.2, 12) for t in np.arange(10) * np.pi / 5]), "piece", (0, 0, 14), "Roulement d'essai", "etabli")
    # vérin : corps, tige, plaque et ressorts de rappel
    add("verin", reunir(E.S([(.1, 1200), (52, 1200), (52, 1500), (44, 1508), (44, 1530), (.1, 1530)], (0, 0, 0)), E.P(-110, 110, -29.5, 29.5, 1500.5, 1512, 6, 2)), "rouge", (0, 0, 46), V)
    add("tige", E.S([(.1, 1092), (27, 1092), (30, 1096), (30, 1199.5), (.1, 1199.5)], (0, 0, 0)), "chrome", (0, 0, 34), V)
    add("rappel", reunir(E.P(-105, 105, -20, 20, 1118, 1130, 8, 2), *[bouge(ressort_(11 * .25, 2.6 * .25, 1131 * .25, 1365 * .25, 13, 12, 5), (s * 85 * .25, 0, 0)) for s in (-1, 1)]), "ressort", (0, 0, 34), V)
    m = cadran(13, (155 * .25, -34 * .25, 1575 * .25)); add("mano", reunir(m[0], E.C(9, 25, (155, -10, 1503))), "acier_noir", (0, 0, 46), V); add("mano_f", m[1], "cadran", (0, 0, 46), V); add("mano_g", m[2], "encre", (0, 0, 46), V); add("mano_a", m[3], "rouge", (0, 0, 46), V)
    add("mandrin", E.S([(.1, 834), (38, 834), (38, 900), (27, 908), (27, 1091), (.1, 1091)], (0, 0, 0)), "acier", (0, 0, 26), M_)
    # jeu de mandrins sur son support (demi-grandeur), devant la presse
    add("support", reunir(plaque(-70, 70, -122, -92, 0, 6, 4, .8)), "acier_noir", (0, -22, 0), M_); X = np.cumsum([0, 17, 19, 22, 25, 28]) - 56
    add("jeu", reunir(*[bouge(bague([(.05, 6.1), (r, 6.1), (r, 24), (r * .62, 26), (r * .62, 40), (.05, 40)], r=.6, n=36, k=2), (x, -107, 0)) for x, r in zip(X, (5, 6.5, 8, 9.5, 11, 12.5))]), "acier", (0, -22, 0), M_)
    # écran relevable en polycarbonate, devant la zone de travail
    add("ecran", E.K("translate([-285,-108,770])cube([570,5,350]);", 8), "pc", (0, -44, 0), P_); add("ecran_cadre", E.K("difference(){translate([-300,-112,755])cube([600,13,380]);translate([-284.5,-120,770.5])cube([569,30,349]);}for(s=[-1,1])translate([s*300-14,-98.9,1105])cube([28,68,24]);", 8), "jaune", (0, -44, 0), P_)
    # pompe à main sur le montant droit : corps, levier, flexible vers le vérin
    add("pompe", reunir(E.P(346, 440, -42, 42, 900, 1110, 12, 4), E.C(20, 40, (393, 0, 1110.4)), E.C(13, 30, (393, -42.3, 960), (0, -1, 0))), "rouge", (0, 0, 46), J)
    add("levier", reunir(E.C(9, 330, (393, -58, 975), (.18, -.5, .85)), E.P(380, 406, -72, -43, 950, 985, 5, 2)), "acier_noir", (0, 0, 46), J); d = np.array([.18, -.5, .85]); d /= np.linalg.norm(d); add("poignee", E.C(14, 90, tuple(np.array([393, -58, 975]) + 331 * d), tuple(d), ch=4), "caoutchouc", (0, 0, 46), J)
    add("flexible", E.T([(393, 0, 1151), (394, 0, 1240), (400, 10, 1420), (330, 10, 1590), (180, 5, 1640), (40, 0, 1600), (0, 0, 1531)], 9, 10, 50), "caoutchouc", (0, 0, 46), J); return R

# ================================================================ perceuse d'établi à colonne, à 0,4
def perceuse():
    F = "perceuse"; R, add = serie(F); E = Ech(.4); B, H, C_, M_, V, P_ = "Socle, colonne et table", "Tête et moteur", "Poulies étagées et courroie", "Mandrin et foret", "Étau de perçage", "Carter et écran de protection"
    add("socle", E.K("difference(){linear_extrude(34)offset(18)offset(-18)translate([-120,-170])square([240,320]);for(s=[-1,1])translate([s*55-6,-150,22])cube([12,170,30]);}", 32), "gris", l=B)
    add("bride", E.S([(37.5, 34.3), (62, 34.3), (62, 44), (46, 60), (46, 100), (37.5, 100)], (0, 90, 0)), "gris", l=B); add("colonne", E.C(37, 705, (0, 90, 34.4), n=48), "chrome", l=B)
    add("table", E.K("difference(){union(){translate([0,-50,300])linear_extrude(24)offset(20)offset(-20)square([240,220],center=true);translate([0,-50,262])cylinder(r1=30,r2=60,h=38.5);translate([-24,-40,262])cube([48,100,38.5]);translate([0,90,240])cylinder(r=58,h=59.5);}translate([0,90,200])cylinder(r=37.6,h=200);translate([0,-50,200])cylinder(r=14,h=200);for(r=[45,135,225,315])translate([0,-50,290])rotate(r)translate([45,-6,0])cube([80,12,60]);}", 40), "gris", l=B)
    add("blocage", reunir(E.C(8, 60, (58.5, 90, 270), (1, 0, 0)), E.C(6, 70, (112, 90, 236)), E.B((112, 90, 312), 11)), "acier_noir", l=B)
    add("tete", E.K("difference(){translate([0,0,560])linear_extrude(178)offset(24)offset(-24)translate([-75,-125])square([150,275]);translate([0,90,500])cylinder(r=37.6,h=300);}", 40), "vert", l=H)
    add("moteur", reunir(E.S([(.1, 575), (56, 575), (60, 582), (60, 728), (.1, 728)], (0, 215, 0)), *[E.P(-3, 3, 274, 283, 590, 715, 1, .5, 2)]), "acier_noir", l=H)
    add("plaque", E.K(FA(-125.1, 2, "translate([-55,590])offset(5)offset(-5)square([110,125]);"), 16), "acier_noir", l=H)
    f = lambda m: incline(m, (0, -127.2 * .4, 655 * .4), 0); add("marche", f(cyl_(5, 2.4, (-9, 6, 0), n=24)), "marche", l=H); add("arret", f(reunir(cyl_(7, 3.6, (9, 6, 0), n=28))), "rouge", l=H); add("vitesse", f(reunir(ecrit("tr/min", 6, 0, -14, .05), ecrit("250 - 2500", 6.5, 0, -23, .05, large=40))), "encre_claire", l=H)
    # cabestan à trois bras
    add("moyeu", E.C(24, 38, (75.4, -50, 610), (1, 0, 0)), "acier_noir", (18, 0, 0), H); br = [(np.cos(t), np.sin(t)) for t in np.radians((-150, -30, 90))]
    add("bras", reunir(*[E.C(6, 115, (98, -50 + 25 * u, 610 + 25 * v), (.12, u, v), n=16) for u, v in br]), "chrome", (18, 0, 0), H); add("boules", reunir(*[E.B((98 + 13.8 + 1.4, -50 + 150 * u, 610 + 150 * v), 14.5) for u, v in br]), "acier_noir", (18, 0, 0), H)
    # transmission visible à l'éclaté, sous le carter
    pou = lambda b, L: E.S([(.1, 742)] + [p for i, r in enumerate(L) for p in ((r, 742 + 15 * i), (r - 5, 746 + 15 * i), (r - 5, 750 + 15 * i), (r, 754 + 15 * i))] + [(.1, 742 + 15 * len(L))], (0, b, 0), n=48)
    add("poulies", reunir(pou(-50, (62, 52, 42, 32)), pou(150, (30, 40, 50, 60))), "alu", (0, 0, 8), C_)
    c = 15 * 2 + 748; r1, r2 = 41.5, 49.5; al = np.arcsin((r2 - r1) / 200.); t1 = np.linspace(np.pi / 2 + np.pi / 2 - al, np.pi * 2 + al, 30); t2 = np.linspace(al, np.pi - al, 30); K_ = [(r1 * np.cos(t), -50 + r1 * np.sin(t), c) for t in np.linspace(np.pi + al, 2 * np.pi - al, 24)] + [(r2 * np.cos(t), 150 + r2 * np.sin(t), c) for t in np.linspace(-al, np.pi + al, 24)]
    add("courroie", sens(tube(np.array(K_) * .4, 3.6 * .4, 8, ferme=True)), "caoutchouc", (0, 0, 8), C_)
    add("carter", E.K("difference(){translate([0,0,740])linear_extrude(96,scale=.94)offset(60)offset(-60)translate([-84,-135])square([168,370]);translate([0,0,735])linear_extrude(95,scale=.94)offset(56)offset(-56)translate([-79,-130])square([158,360]);}", 40), "vert", (0, 0, 62), P_)
    # broche, mandrin, foret, écran
    add("fourreau", reunir(E.C(24, 58, (0, -50, 501.5)), E.C(12, 12, (0, -50, 489.8))), "chrome", l=M_); add("mandrin", reunir(E.S([(.1, 425), (12, 425), (24, 440), (27, 446), (27, 466), (25, 468), (25, 488), (.1, 489.5)], (0, -50, 0)), *[E.P(26.4, 28.2, -53, -47, 447, 465, .5, .3, 2)]), "acier", (0, 0, -8), M_)
    add("foret", bouge(foret(9 * .4, 62 * .4, 40 * .4), (0, -50 * .4, 387 * .4)), "or", (0, 0, -22), M_)
    add("ecran", E.S([(60, 392), (62.5, 392), (62.5, 500), (60, 500)], (0, -50, 0), n=48, a0=170, a1=370), "pc", (0, -30, 0), P_); add("ecran_bague", reunir(E.K("translate([0,-50,501.6])difference(){union(){cylinder(r=36,h=16);intersection(){cylinder(r=62.5,h=6);translate([-70,-70,0])cube([140,82,9]);}}translate([0,0,-1])cylinder(r=24.6,h=30);}", 48)), "jaune", (0, -30, 0), P_)
    # étau de perçage bridé sur la table, pièce serrée
    add("etau", E.K("translate([0,-50,324.4]){translate([-80,-45,0])cube([160,90,12]);translate([-70,-32,11.9])cube([22,64,40]);translate([52,-32,11.9])cube([22,64,30]);translate([-46,-32,12])cube([1,1,1]);}", 24), "bleu", (0, -56, 0), V)
    add("etau_mors", reunir(E.P(22, 42, -80, -20, 337, 376, 2, 1), E.C(6, 60, (42.4, -50, 356), (1, 0, 0)), E.C(4, 60, (108, -80, 356), (0, 1, 0), n=16)), "acier", (0, -56, 0), V); add("piece", E.P(-47.6, 21.6, -76, -24, 340, 382, 2, 1), "piece", (0, -56, 0), "Pièce serrée", "etabli")
    add("brides", reunir(*[reunir(E.P(s * 95 - 9, s * 95 + 9, -62, -38, 337, 345, 2, 1), E.C(6, 28, (s * 95, -50, 324.6))) for s in (-1, 1)]), "zinc", (0, -56, 0), V); return R

def foret(r, L, lh, gauche=False, pte=118):
    """foret hélicoïdal, pointe vers le bas à z = 0 : partie taillée lh, queue lisse au-dessus"""
    h = r / np.tan(np.radians(pte / 2)); s = "" if gauche else "-"; tw = 360 * lh / (11 * r)
    return cad(f"intersection(){{linear_extrude({lh},twist={s}{tw:.0f},slices={max(12, int(tw / 14))})difference(){{circle({r});for(i=[0,180])rotate(i)translate([{r * .74},{r * .28}])circle({r * .56});}}union(){{cylinder(r1=.02,r2={r * 1.02},h={h});translate([0,0,{h - .001}])cylinder(r={r * 1.02},h={lh});}}}}translate([0,0,{lh - .02}])cylinder(r={r * .97},h={L - lh});", 28)

# ================================================================ touret à meuler, meules de 150 mm, à 0,62
def touret():
    F = "touret"; R, add = serie(F); E = Ech(.62); B, M_, P_, S_ = "Moteur et socle", "Meules et flasques", "Carter, pare-étincelles et écran", "Porte-outil réglable"; Z = 130
    add("socle", E.K("translate([0,0,8])linear_extrude(20)offset(20)offset(-20)square([230,150],center=true);translate([0,0,27.9])linear_extrude(45,scale=[.8,.75])offset(10)offset(-10)square([130,100],center=true);", 32), "vert", l=B); add("pieds", reunir(*[E.C(14, 7.8, (x, y, 0)) for x in (-90, 90) for y in (-52, 52)]), "caoutchouc", l=B)
    add("moteur", E.S([(.1, -96), (45, -96), (62, -84), (66, -78), (66, 78), (62, 84), (45, 96), (.1, 96)], (0, 0, Z), (1, 0, 0), 56), "vert", l=B); add("inter", E.C(11, 5, (0, -72.5, 48), (0, -1, 0)), "rouge", l=B)
    for s, n, mat in ((-1, "g", "meule"), (1, "d", "meule2")):
        d = (s, 0, 0); o = (0, 0, Z)
        X = lambda a0, h, txt: E.K(f"translate([0,0,{Z}])" + ("mirror([1,0,0])" if s < 0 else "") + AX(a0, h, txt), 72)
        ouv = "polygon([[0,0],[-200,115],[-200,-70]]);"                                         # ouverture de travail, vers le lecteur
        add("carter_" + n, reunir(X(104, 46, f"difference(){{circle(88);circle(84);{ouv}}}"), X(100, 4, f"difference(){{circle(88);circle(26);{ouv}}}"), X(96.2, 3.7, "difference(){circle(40);circle(26);}")), "gris", (s * 4, 0, 0), P_)
        add("flasque_" + n, X(150.3, 4, f"difference(){{circle(88);circle(15);{ouv}}}"), "gris", (s * 52, 0, 0), P_)
        add("meule_" + n, E.S([(16, 116), (74, 116), (75, 117), (75, 140), (74, 141), (16, 141)], o, d, 72), mat, (s * 26, 0, 0), M_)
        add("arbre_" + n, reunir(E.S([(.1, 96.3), (10, 96.3), (10, 160), (.1, 160)], o, d, 24)), "chrome", (0, 0, 0), M_); add("fl_" + n, reunir(E.S([(10.3, 104.5), (28, 104.5), (30, 115.7), (10.3, 115.7)], o, d, 32)), "acier", (s * 13, 0, 0), M_)
        add("ecrou_" + n, reunir(E.S([(10.3, 141.3), (30, 141.3), (28, 146), (10.3, 146)], o, d, 32), E.S([(10.3, 146.3), (17, 146.3), (17, 158), (10.3, 158)], o, d, 6)), "acier", (s * 38, 0, 0), M_)
        a0 = 107 if s > 0 else -150; w0 = 95 if s > 0 else -99.8; p0 = 95 if s > 0 else -150                                                         # porte-outil à 2 mm de la meule, pare-étincelles à 6 mm
        add("porte_" + n, E.K(f"translate([{p0},-125,{Z - 6}])cube([55,48,5]);translate([{w0},-125,{Z - 48}])cube([4.8,63,42.2]);", 12), "acier", (0, -24, 0), S_); add("vis_" + n, E.C(8, 12, (w0 + 4.8 + .1 if s < 0 else w0 - .1, -80, Z - 30), (-s, 0, 0), ch=3), "acier_noir", (0, -24, 0), S_)
        add("etinc_" + n, E.K(f"translate([{a0},-66.5,{Z + 51}])rotate([-32,0,0])cube([43,4,34]);", 8), "acier_noir", (s * 4, -14, 14), P_); add("ecran_" + n, E.K(f"translate([{a0 - 14},-100,{Z + 62}])rotate([-28,0,0])cube([71,3,74]);", 8), "pc", (s * 4, -22, 22), P_)
        add("bras_" + n, reunir(*[E.C(3, 29, (x, -61.5, Z + 67.5), (0, -26, 14), n=12) for x in (a0 + 4, a0 + 39)]), "acier_noir", (s * 4, -22, 22), P_)
    add("cordon", E.T([(0, 74, 50), (0, 100, 40), (20, 125, 8), (90, 140, 5), (150, 120, 5)], 4.5, 8, 40), "caoutchouc", l=B); return R

# ================================================================ étau d'établi, mors de 125 mm, à 0,5
def etau():
    F = "etau"; R, add = serie(F); E = Ech(.5); B, M_, V, J = "Corps fixe et base tournante", "Mors mobile", "Vis et poignée", "Mors rapportés et mordaches"
    add("base", E.K("difference(){union(){cylinder(r=72,h=16);for(i=[0:2])rotate(120*i+30)hull(){translate([88,0,0])cylinder(r=18,h=16);cylinder(r=40,h=16);}translate([0,0,15.9])cylinder(r1=66,r2=60,h=14);}for(i=[0:2])rotate(120*i+30)translate([88,0,-1])cylinder(r=8,h=40);}", 48), "bleu", l=B)
    add("boulons", reunir(*[E.S([(.1, 16.4), (13, 16.4), (13, 26), (.1, 26)], (88 * np.cos(t), 88 * np.sin(t), 0), n=6) for t in np.radians((30, 150, 270))], *[E.C(5, 34, (s * 53.2, 0, 38), (s, 0, 0), n=16) for s in (-1, 1)]), "zinc", l=B)
    # corps : fourreau creux, mors fixe et enclume à l'arrière
    add("corps", E.K("difference(){union(){translate([0,0,30.2])cylinder(r1=60,r2=48,h=18);"
        "hull(){translate([-46,-52,44])cube([92,130,4]);translate([-40,-48,120])cube([80,120,6]);}"
        "hull(){translate([-46,-14,118])cube([92,50,4]);translate([-62,-10,150])cube([124,34,38]);}"
        "hull(){translate([-34,30,120])cube([68,40,4]);translate([-32,30,150])cube([64,70,12]);}}"
        "translate([-29,-200,58])cube([58,400,52]);translate([-70,-60,172])cube([140,54,40]);}", 32), "bleu", l=B)
    e = (0, -46, 0)
    add("mobile", E.K("difference(){union(){translate([-28.5,-88,58.5])cube([57,190,51]);hull(){translate([-44,-112,50])cube([88,30,66]);translate([-40,-122,56])cube([80,40,56]);}hull(){translate([-44,-112,112])cube([88,34,6]);translate([-62,-96,150])cube([124,34,38]);}}translate([-70,-69,172])cube([140,54,40]);translate([0,300,84])rotate([90,0,0])cylinder(r=14.6,h=600);}", 32), "bleu", e, M_)
    add("mors", E.K("for(b=[-68.8,-15.6])translate([-62,b,172.3])difference(){cube([124,9.4,30]);for(i=[0:19])translate([i*6.4+1,b<-20?9.6:-.2,-1])rotate(45)cube([1.6,1.6,40],center=false);}", 12), "acier", (0, -10, 20), J)
    add("mordaches", E.K("for(s=[-1,1])translate([-64,-37.4+s*21.7,0])scale([1,s,1]){translate([0,-6,170])cube([128,4,32]);translate([0,-6,202.6])cube([128,24,3.5]);}", 12), "alu", (0, -10, 46), J)
    add("vis", reunir(E.C(13.8, 180, (0, 52, 84), (0, -1, 0)), E.S([(.1, 0), (22, 0), (22, 8), (16, 12), (18, 40), (.1, 42)], (0, -122.5, 84), (0, -1, 0), 32)), "acier", (0, -74, 0), V)
    add("poignee", reunir(E.C(7, 190, (-95, -146, 84), (1, 0, 0), n=20), *[E.B((s * 99, -146, 84), 11.5) for s in (-1, 1)]), "chrome", (0, -74, 0), V); return orienter(R, -35)

# ================================================================ poste semi-automatique (MIG/MAG) sur chariot, à 0,3 ; tourné vers le lecteur
def poste():
    F = "poste"; R, add = serie(F); E = Ech(.3); B, D, G, T_, M_ = "Poste et chariot", "Bobine de fil et dévidoir", "Bouteille et détendeur", "Torche et câble", "Pince et câble de masse"; DEG = 32
    add("coque", E.K("difference(){translate([0,130,150])rotate([90,0,0])linear_extrude(260)offset(18)offset(-18)translate([-330,0])square([560,440]);translate([-300,-140,230])cube([500,170,330]);}", 32), "rouge", l=B); add("fond", E.P(-299, 199, 24, 29.4, 231, 559, 4, 1), "acier_noir", l=B)
    add("chassis", reunir(E.P(-330, 420, -125, 125, 128, 149.4, 12, 4), E.C(12, 330, (90, 165, 90), (0, -1, 0))), "acier_noir", l=B); add("roues", reunir(*[E.S([(12.6, -20), (80, -20), (88, -12), (88, 12), (80, 20), (12.6, 20)], (90, b, 90), (0, 1, 0), 40) for b in (143.5 + 3, -143.5 - 3)], *[E.S([(.1, -15), (40, -15), (44, -10), (44, 10), (40, 15), (.1, 15)], (-270, b, 45), (0, 1, 0), 28) for b in (-95, 95)]), "caoutchouc", l=B)
    add("roulettes", reunir(*[E.P(-290, -250, b - 28, b + 28, 92, 127.6, 5, 2) for b in (-95, 95)]), "zinc", l=B); add("poignee", E.T([(-300, 100, 591), (-320, 100, 640), (-340, 92, 670), (-340, 0, 672), (-340, -92, 670), (-320, -100, 640), (-300, -100, 591)], 11, 10, 60), "acier_noir", l=B)
    # façade (bout gauche) : normale vers -a, droite
    f = lambda m: base(m, np.array([-330.4, 0, 0]) * .3, np.array([0, -1., 0]), np.array([0, 0, 1.]), np.array([-1., 0, 0])); q = .3
    add("facade", f(plaque(-112 * q, 112 * q, 190 * q, 570 * q, 0, 1.2, 3, .3)), "acier_noir", l=B); add("ecran", f(rect(-70 * q, 70 * q, 480 * q, 545 * q, 1.25, .4)), "ecran", l=B); add("aff", f(reunir(ecrit("95 A", 8, -10.5, 150, 1.7, large=17), ecrit("18 V", 8, 10.5, 150, 1.7, large=17))), "affiche", l=B)
    add("boutons", f(reunir(*[bouge(molette(6.5, 5, 14), (x, 126, 1.3)) for x in (-15, 15)])), "gris", l=B); add("prise_t", f(bouge(cyl_(7.5, 5, (0, 0, 0)), (-14, 86, 1.3))), "laiton", l=B); add("prise_m", f(bouge(cyl_(5.5, 5, (0, 0, 0)), (17, 74, 1.3))), "laiton", l=B)
    # compartiment du fil : bobine, axe, galets, guide
    add("bobine_j", reunir(E.S([(26, 0), (100, 0), (100, 4), (52, 6), (52, 84), (100, 86), (100, 90), (26, 90)], (85, 20, 395), (0, -1, 0), 56), E.S([(.1, -3), (25, -3), (25, 98), (.1, 98)], (85, 20, 395), (0, -1, 0), 24)), "acier_noir", (6, -36, 0), D)
    add("fil", E.S([(52.4, 6.6)] + [p for i in range(11) for p in ((87, 7 + 7 * i), (89, 10 + 7 * i), (87, 13 + 7 * i))] + [(52.4, 83.4)], (85, 20, 395), (0, -1, 0), 56), "cuivre", (6, -36, 0), D)
    add("devidoir", E.P(-255, -95, -10, 23, 300, 460, 8, 3), "gris", l=D)
    add("galets", reunir(*[E.S([(.1, 0), (32, 0), (32, 9), (28, 12), (32, 15), (32, 24), (12, 24), (12, 30), (.1, 30)], (-175, -10.4, c), (0, -1, 0), 32) for c in (345, 411)]), "acier", (0, -12, 0), D)
    add("fil_libre", E.T([(85 - 60, -26, 395 + 66), (-60, -25, 392), (-130, -23, 378.4), (-298, -23, 378)], 2.2, 6, 40), "cuivre", l=D)
    add("porte", E.K("difference(){translate([0,-131,0])rotate([90,0,0])linear_extrude(5)offset(12)offset(-12)translate([-298,190])square([496,376]);for(i=[0:6])translate([40+i*20,-160,300])cube([8,60,110]);}translate([-275,-136,360])rotate([90,0,0])cylinder(r=14,h=12);", 24), "rouge", (0, -84, 0), B)
    # bouteille attachée à l'arrière, détendeur à deux manomètres
    add("bouteille", E.S([(.1, 150), (78, 150), (84, 158), (84, 780), (70, 840), (40, 868), (30, 874), (30, 900), (.1, 900)], (325, 0, 0), n=48), "gaz", l=G); add("ogive", E.S([(84.5, 781), (85.6, 781), (71.6, 841), (41, 870), (40.3, 869)], (325, 0, 0), n=48), "ogive", l=G)
    add("sangle", reunir(E.S([(84.4, 560), (87, 560), (87, 585), (84.4, 585)], (325, 0, 0), n=48), E.P(230.6, 243, -40, 40, 555, 590, 3, 1)), "acier_noir", l=G)
    add("robinet", reunir(E.C(16, 60, (325, 0, 900.4)), E.C(26, 14, (325, 0, 961), ch=4), E.C(13, 48, (325, -16.4, 930), (0, -1, 0)), E.C(20, 40, (325, -64.8, 930), (0, -1, 0))), "laiton", l=G)
    for n, a, c in (("1", 290, 975), ("2", 362, 975)): m = cadran(9, (a * .3, -92 * .3, c * .3)); add("m" + n, reunir(m[0], E.C(6, 32, (a + (8 if a < 325 else -8), -80, 940), (-.35 if a < 325 else .35, 0, 1), n=12)), "laiton", l=G); add("mf" + n, m[1], "cadran", l=G); add("mg" + n, m[2], "encre", l=G); add("ma" + n, m[3], "rouge", l=G)
    add("tuyau", E.T([(325, -105.4, 930), (325, -150, 925), (345, -175, 800), (345, -150, 500), (330, -105, 300), (260, -60, 230), (230.6, -60, 230)], 7, 8, 60), "caoutchouc", l=G)
    # torche et masse : câbles dans l'axe des prises de façade
    c0 = 86 / .3; add("cable_t", E.T([(-352, 14 / .3, c0), (-400, 14 / .3, c0), (-470, 40, 200), (-500, 30, 40), (-480, -120, 14), (-380, -260, 14), (-200, -330, 14), (-60, -345, 60), (0, -345, 72)], 13, 10, 90, True), "caoutchouc", l=T_)
    o = np.array([0, -345, 72.]); add("torche", reunir(E.S([(.1, .5), (20, .5), (26, 14), (24, 60), (27, 130), (22, 170), (.1, 172)], o, (1, 0, 0), 32), E.P(70, 100, -353, -337, 20 + 74, 106, 3, 2)), "acier_noir", l=T_)
    add("col", E.T([(172.5, -345, 72), (215, -345, 72), (255, -345, 66), (285, -345, 40)], 11, 12, 24), "laiton", l=T_); d = (30 / 41., 0, -28 / 41.); add("buse", E.S([(12, 0), (17, 0), (17, 40), (14, 52), (11, 52), (11, 12), (12, 10)], (277, -345, 47.5), d, 32), "cuivre", (8, 0, 0), T_); 
    c1 = 74 / .3; add("cable_m", E.T([(-352, -17 / .3, c1), (-400, -17 / .3, c1), (-440, -80, 160), (-430, -190, 20), (-330, -400, 14), (-190, -425, 40), (-125, -430, 48)], 9, 10, 80, True), "caoutchouc", l=M_)
    p = pince_croco(60, 16); mp = lambda m: bouge(m, (-8, -430 * .3, 12)); add("pince", mp(reunir(p["haut"], p["bas"])), "zinc", l=M_); add("pince_iso", mp(p["iso"]), "rouge", l=M_); add("pince_axe", mp(p["axe"]), "acier_noir", l=M_)
    return orienter(R, DEG)

# ================================================================ masque de soudage à cellule, à 0,5, face vers le lecteur
def masque():
    F = "poste"; R, add = serie(F); l = "Masque de soudage"; E = Ech(.5); s = .5
    def coque(p):
        a, b, c = (p / s).T; w = 112 - 26 * np.clip((60 - c) / 120, 0, 1) ** 2; h = np.clip((c - 150) / 130, -1.3, 1.3)
        q = lambda e: (np.sqrt((a / (w - e)) ** 2 + (np.minimum(b, 40) / (125 - e)) ** 2 + (np.abs(h) * 130 / (150 - e)) ** 2 * .0 + np.clip(np.abs(c - 150) / (150 - e), 0, 2) ** 4) - 1) * 100
        d = np.maximum(q(0), -q(3.6)); d = np.maximum(d, b - 40 + .25 * np.maximum(120 - c, 0)); fe = np.maximum(rr2(a, c - 172, 56, 46, 5), b + 60)
        return np.maximum(d, -fe) * s
    add("m_coque", mouler(coque, (-60, -66, 0), (60, 24, 152), 1.0, .06, 40), "coque", l=l)
    # cassette : cadre, verre filtrant foncé, cellules solaires ; droite face au lecteur
    f = lambda m: incline(m, (0, -119 * s, 172 * s), 0)
    add("m_cadre", f(cad("translate([0,0,-9])linear_extrude(9)difference(){offset(3)square([52,42],center=true);translate([0,1])offset(1)square([47,27],center=true);}", 20)), "acier_noir", (0, -34, 0), l); add("m_verre", f(plaque(-24.3, 24.3, -13.2, 15.2, -7, -5.5, 1, .2)), "filtre", (0, -34, 0), l); add("m_solaire", f(rect(-22, 22, -21, -16.5, .05, .3)), "ecran", (0, -34, 0), l)
    add("m_serre", reunir(*[E.C(17, 14, (x * 110.5, 5, 168), (x, 0, 0), ch=4) for x in (-1, 1)]), "acier_noir", l=l)
    t = np.linspace(-.05, np.pi + .05, 40); add("m_bandeau", sens(tube(np.c_[104 * np.cos(t), 8 + 84 * np.sin(t), 168 + 10 * np.sin(t)] * s, 2.6, 8)), "gris", l=l); return R

# ================================================================ meuleuse d'angle à batterie, disque de 125 mm, à 0,6
def meuleuse():
    F = "meuleuse"; R, add = serie(F); E = Ech(.6); B, D, P_, H = "Meuleuse et batterie", "Disques", "Carter de disque", "Poignée latérale"; Z = 62
    add("corps", E.S([(.1, -150), (30, -150), (33, -142), (29, -110), (27, -60), (29, -20), (36, 0), (36, 52), (33, 58), (.1, 58)], (0, 0, Z), (1, 0, 0), 48), "vert", l=B); add("grip", E.S([(27.6, -122), (32.4, -120)] + [p for i in range(12) for p in ((31.6, -114 + 8 * i), (30.4, -112 + 8 * i), (30.4, -110 + 8 * i), (31.6, -108 + 8 * i))] + [(30, -16), (27.6, -18)], (0, 0, Z), (1, 0, 0), 40), "caoutchouc", l=B)
    add("ouies", reunir(*[E.P(8 + 9 * i, 12 + 9 * i, -14, 14, Z + 35, Z + 37, 1.5, .4, 2) for i in range(4)], E.P(-104, -40, -9, 9, Z + 28, Z + 35, 7, 2)), "acier_noir", l=B)
    add("batterie", E.P(-230, -150.6, -40, 40, 6, 92, 10, 4), "acier_noir", (-14, 0, 0), B); add("bat_led", reunir(*[E.P(-205 + 14 * i, -196 + 14 * i, -41, -40.1, 60, 66, 1, .2, 2) for i in range(4)]), "voyant", (-14, 0, 0), B)
    add("renvoi", E.K(f"translate([58.4,0,{Z}])difference(){{hull(){{rotate([0,90,0])cylinder(r=32,h=6);translate([45,0,-28])cylinder(r=30,h=58);}}}}translate([103.4,0,26])cylinder(r=24,h=9);", 40), "alu", l=B); add("arbre", E.C(7, 13, (103.4, 0, 12.7), n=20), "acier", l=B)
    add("poignee", reunir(E.S([(.1, 0), (6, 0), (6, 16), (18, 16.2), (20, 22), (14, 30), (16, 60), (15, 90), (18, 112), (12, 122), (.1, 122)], (103.4, -30.4, Z), (0, -1, 0), 32)), "caoutchouc", (0, -22, 0), H)
    add("carter", E.K("translate([103.4,0,0])intersection(){difference(){union(){translate([0,0,22])cylinder(r=71,h=3.4);cylinder(r=71,h=25);}translate([0,0,-1])cylinder(r=68,h=23);cylinder(r=24.5,h=60);}rotate(-65)translate([-100,0,-1])cube([200,100,60]);}", 72), "acier", (0, 0, 10), P_)
    def disque(o, r, e, m, dep=5): return E.S([(11, 0), (22, 0), (r - 2, 0), (r, .6), (r, e), (22, e), (11, e)], o, (0, 0, 1), 72)
    add("disque", disque((103.4, 0, 12), 62.5, 3, 0), "disque", (0, 0, -2), D); add("ecrou", E.S([(7.3, 8.6), (21, 8.6), (21, 11.6), (7.3, 11.6)], (103.4, 0, 0), n=32), "acier", (0, 0, -4), D)
    # disques de rechange : tronçonner, ébarber (moyeu déporté), à lamelles
    add("d_tronc", disque((-160, -125, 0), 62.5, 1.6, 0), "disque", l=D); add("d_tronc_e", reunir(E.S([(11.2, 1.7), (24, 1.7), (24, 2.2), (11.2, 2.2)], (-160, -125, 0), n=40), *[bouge(tourner(ecrit("ACIER", 7, 0, 19, 1.0), g), (-96, -75, .05)) for g in (0, 180)]), "encre_claire", l=D)
    lam = [bouge(tourner((lambda M: (M[0] @ np.array([[1, 0, 0], [0, np.cos(.35), np.sin(.35)], [0, -np.sin(.35), np.cos(.35)]]), M[1]))(pave((29, 0, 0), (16, 9.5, .7))), g), (-12, -75, 3.6)) for g in range(0, 360, 12)]
    add("d_lam", reunir(*lam), "lamelle", l=D); add("d_lam_s", E.S([(11, 0), (60, 0), (60, 2), (36, 2.4), (30, 8), (11, 8)], (-20, -125, 0), n=56), "acier_noir", l=D); return R

# ================================================================ pistolet à air chaud posé sur le côté, à 0,65
def pistolet():
    F = "pistolet"; R, add = serie(F); E = Ech(.65); P_, B = "Pistolet", "Buses"; Z = 38
    def corps(p):
        a, b, c = (p / .65).T; z = c - Z; q = np.hypot(b, z); r = 36 - 9 * np.clip((-a - 35) / 45, 0, 1); d = arrondi2(q - r, np.abs(a - 5) - 85, 6)
        u = a - 30 + .16 * (b + 30); h = arrondi2(rr2(u, z, 21, 17, 15), np.abs(b + 85) - 75, 6); return uni(14, d, h) * .65
    add("corps", mouler(corps, (-56, -112, 0), (64, 26, 52), 1.5, .03, 40), "coque", l=P_)
    add("canon", E.S([(17, 0), (24, 0), (24, 6), (19.5, 10), (19.5, 82), (17, 82)], (-80.4, 0, Z), (-1, 0, 0), 48), "chrome", (-6, 0, 0), P_); add("grille", reunir(*[E.S([(6 + 7 * i, 0), (9 + 7 * i, 0), (9 + 7 * i, 1.6), (6 + 7 * i, 1.6)], (90.3, 0, Z), (1, 0, 0), 32) for i in range(4)], E.P(90.3, 91.4, -28, 28, Z - 1.5, Z + 1.5, .4, .2, 2)), "acier_noir", l=P_)
    add("gachette", E.P(4, 13, -72, -44, Z - 9, Z + 9, 3, 2), "rouge", l=P_) ; add("molette", E.S([(.1, 0), (13, 0), (12, 7), (.1, 7)], (8, 0, Z + 36.2), n=32), "rouge", l=P_); add("temp", E.P(6, 10, 2, 11, Z + 43.3, Z + 44.3, .5, .2, 2), "encre_claire", l=P_)
    add("cordon", E.T([(48, -160.3, Z), (51, -180, Z), (62, -215, 20), (110, -222, 6), (150, -180, 6), (155, -90, 6)], 5, 8, 50), "caoutchouc", l=P_)
    e = (-14, -16, 0); add("buse_plate", E.K("translate([-150,-88,0])rotate([0,0,0]){difference(){union(){translate([0,0,0])cylinder(r=22,h=26);hull(){translate([0,0,25.9])cylinder(r=22,h=1);translate([-34,-5,58])cube([68,10,14]);}}translate([0,0,-1])cylinder(r=19.6,h=26);hull(){translate([0,0,24])cylinder(r=19.6,h=1);translate([-32,-3.4,58])cube([64,6.8,20]);}}}", 48), "acier", l=B)
    add("buse_red", E.S([(19.6, 0), (22, 0), (22, 24), (10, 46), (10, 64), (8, 64), (8, 45), (19.6, 23)], (-85, -88, 0), n=48), "acier", l=B); add("buse_ref", E.K("translate([-120,-165,0]){difference(){cylinder(r=22,h=26);translate([0,0,-1])cylinder(r=19.6,h=40);}translate([0,0,25.5])difference(){cylinder(r=24,h=46);translate([0,0,-1])cylinder(r=21.8,h=60);translate([-40,-50,8])cube([80,46,60]);}}", 48), "acier", l=B); return R

# ================================================================ limes et scie à métaux, à 0,6
def manche_(o, d, k=1., L=100): return suivant(agr(bague([(.05, 0), (7, 0), (9.5, 4), (9, 14), (12, 40), (11, 70), (14, 88), (10, L), (.05, L)], r=2, n=28, k=2), .6 * k), tuple(np.array(o) * .6), d)
def limes():
    F = "limes"; R, add = serie(F); E = Ech(.6); S_, L_ = "Scie à métaux", "Limes : plate, demi-ronde, ronde"
    # scie couchée : arc en tube plat, lame tendue entre deux broches, denture vers le lecteur
    add("arc", E.K("translate([0,60,14])linear_extrude(14)difference(){offset(5)offset(-5)polygon([[-160,-12],[-160,96],[168,96],[168,-12],[150,-12],[150,78],[-142,78],[-142,-12]]);}", 32), "rouge", l=S_)
    dt = ",".join(f"[{x},{47 if i % 2 else 43}]" for i, x in enumerate(np.arange(-146, 150.1, 4))); add("lame", E.K(f"translate([0,0,29])linear_extrude(1.4)difference(){{polygon([{dt},[152,60],[-148,60]]);}}", 12), "acier_noir", (0, -12, 6), S_)
    add("broches", reunir(*[E.C(4, 8, (x, 56, 28.3), n=14) for x in (-151 + 0, 159)]), "zinc", l=S_)
    add("s_manche", E.K("translate([-160.6,60,2])linear_extrude(36)offset(9)offset(-9)difference(){polygon([[0,-28],[0,44],[-40,52],[-66,10],[-86,-60],[-62,-72],[-40,-30],[-12,-34]]);}", 32), "acier_noir", l=S_); add("s_ecrou", reunir(E.C(9, 22, (168.4, 56, 21), (1, 0, 0), n=20), E.P(174, 180, 34, 78, 16, 26, 3, 1)), "zinc", l=S_)
    def taille(a0, a1, w, b, c): return reunir(*[trait([(x, b - w / 2 * .9), (x + w * .5, b + w / 2 * .9)], .45, c, .3) for x in np.arange(a0, a1 - w * .5, 2.6)])
    add("plate", E.P(-90, 150, -26, 0, 9, 15, 2, .8), "acier", l=L_); add("plate_t", taille(-88 * .6, 148 * .6, 15.4, -13 * .6, 15 * .6 + .02), "acier_noir", l=L_)
    add("demi", E.K("translate([-90,-61,8])rotate([90,0,90])linear_extrude(240,scale=.75)intersection(){translate([0,-8])circle(17);translate([-20,0])square([40,20]);}", 40), "acier", l=L_); add("ronde", E.S([(.1, 0), (6, 0), (6, 140), (3.5, 240), (.1, 240)], (-90, -100, 13), (1, 0, 0), 24), "acier", l=L_)
    add("ronde_t", suivant(helice(3.75, .35, .5, 2.6, 30, 18), (-54, -60, 7.8), (1, 0, 0)), "acier_noir", l=L_)
    add("soies", reunir(*[E.C(3.5, 8, (-98, b, c), (1, 0, 0), n=12) for b, c in ((-13, 12), (-61, 12), (-100, 13))]), "acier", l=L_); add("manches", reunir(*[manche_((-98.4, b, c + 2), (-1, 0, 0)) for b, c in ((-13, 12), (-61, 12), (-100, 13))]), "bois", l=L_); return R

# ================================================================ forets : hélicoïdaux, à centrer, étagé, support ; à 1,15
def couche(M, a, b, c): return suivant(M, (a, b, c), (0, 1, 0))
def forets():
    F = "forets"; R, add = serie(F); H, S_, E_ = "Forets hélicoïdaux en acier rapide", "Foret étagé", "Forets au cobalt"
    X = np.array([-92., -76, -58, -38, -15]); D = [3, 4.2, 6.8, 8.5, 12]; L = [58, 70, 88, 98, 116]
    add("hss", reunir(*[couche(foret(d * .62, l, l * .64), x, 62 - l, 7.6) for x, d, l in zip(X, D, L)]), "acier_noir", l=H); add("cale", cad("difference(){translate([-104,34,0])cube([112,18,9]);" + "".join(f"translate([{x},20,7.6])rotate([-90,0,0])cylinder(r={d * .62 + .12},h=60);translate([{x - d * .62 - .12},20,7.6])cube([{d * 1.24 + .24},60,20]);" for x, d in zip(X, D)) + "}", 24), "rouge", l=H)
    add("hss_t", reunir(*[ecrit(t, 7.5, x, 65, .05, e=.3) for x, t in zip(X, ("3", "4,2", "6,8", "8,5", "12"))]), "encre_claire", l=H)
    add("co", reunir(*[couche(foret(d * .62, l, l * .62), x, 62 - l, d * .62 + .1) for x, d, l in ((20, 5, 80), (36, 8, 96))]), "or", l=E_)
    P = [(.05, 0), (1.2, 0)]; z = 3.
    for r in (3, 4.5, 6, 7.5, 9, 10.5, 12): P += [(r, z), (r, z + 5)]; z += 6.2
    et = secteur(P + [(5, z), (5, z + 26), (.05, z + 26)], n=40); add("etage", couche(cad_moins(et, 12, z), 72, -30, 12.2), "or", l=S_); return R
def cad_moins(M, r, z):
    """foret étagé : deux goujures droites taillées dans le corps de révolution"""
    P = [(0, 0), (1.2, 0)]; y = 3.
    for q in (3, 4.5, 6, 7.5, 9, 10.5, 12): P += [(q, y), (q, y + 5)]; y += 6.2
    P += [(5, y), (5, y + 26), (0, y + 26)]; return cad("difference(){rotate_extrude()polygon([%s]);for(i=[0,180])rotate(i)translate([1.2,.6,-1])cube([20,20,%g]);}" % (",".join(f"[{a:.2f},{b:.2f}]" for a, b in P), y - 1), 40)

# ================================================================ tarauds, filière, tourne-à-gauche ; à 1,2
def taraud(r, L, lf, pas, cone, bagues=0, carre=1.3):
    """taraud, pointe vers le bas : filets sur lf dont une entrée conique, trois goujures, queue et carré"""
    n = int(lf / pas); P = [(0, 0), (r * (.62 if cone else .8), 0)]
    for i in range(n): z = pas * (i + .5); q = min(1, .66 + .34 * (z / cone)) if cone else 1; P += [(r * q * .86, z - pas * .42), (r * q, z)]
    P += [(r * .86, lf), (r * .74, lf + r), (r * .74, L), (0, L)]; k = r * .74
    g = "".join(f"rotate({120 * i})translate([{r * .98},0,-1])cylinder(r={r * .5},h={lf + r * .6});" for i in range(3))
    b = "".join(f"translate([0,0,{lf + r * 1.4 + 3 * i}])difference(){{cylinder(r=9,h=1.1);cylinder(r={k * .9},h=1.1);}}" for i in range(bagues))
    c = f"translate([0,0,{L - r * 2.2}])difference(){{cylinder(r=9,h=30);translate([{-k * .74},{-k * .74},-1])cube([{k * 1.48},{k * 1.48},50]);}}"
    return cad("difference(){rotate_extrude()polygon([%s]);%s%s%s}" % (",".join(f"[{a:.3f},{b_:.3f}]" for a, b_ in P), g, b, c), 28)
def tarauds():
    F = "tarauds"; R, add = serie(F); T_, G, D = "Tarauds : ébaucheur, intermédiaire, finisseur", "Tourne-à-gauche", "Filière et porte-filière"; r = 5.2
    for i, (cone, b) in enumerate(((22, 1), (12, 2), (4, 0))): add(f"t{i}", couche(taraud(r, 78, 34, 2.1, cone, b), -112 + 20 * i, -40, 5.4), "acier", l=T_)
    add("t_txt", reunir(*[ecrit(t, 9, -112 + 20 * i, -56, .05, e=.3) for i, t in enumerate("123")]), "encre_claire", l=T_)
    add("tg", cad("difference(){union(){translate([-16,-9,0])linear_extrude(12)offset(4)offset(-4)square([32,18]);for(s=[-1,1])translate([s*15.8,0,6])rotate([0,s*90,0]){cylinder(r=4,h=26);translate([0,0,25.9])cylinder(r=5,h=22);}}rotate(45)translate([-3.4,-3.4,-1])cube([6.8,6.8,40]);}", 28), "acier_noir", l=G); R[-1] = (F, "tg", bouge(R[-1][2], (-2, 62, 0)), "acier_noir", (0, 0, 0), G)
    o = (58, -4, 0); add("pf", bouge(cad("difference(){union(){cylinder(r=24,h=13);for(s=[-1,1])rotate(12)translate([s*23,0,6.5])rotate([0,s*90,0]){cylinder(r=4,h=36);translate([0,0,35.9])cylinder(r=5.4,h=22);}}translate([0,0,3])cylinder(r=17.2,h=30);translate([0,0,-1])cylinder(r=13,h=30);}", 48), o), "acier_noir", l=D)
    g = cad("difference(){cylinder(r=17,h=10);translate([0,0,-1])cylinder(r=5,h=30);for(i=[0:3])rotate(90*i+45)translate([7.4,0,-1])cylinder(r=3.9,h=30);translate([16.6,0,-1])rotate(45)cube([3,3,40],center=true);}", 40)
    add("filiere", bouge(g, (o[0], o[1], 3.2)), "or", (0, 0, 22), D); add("filets", reunir(*[bouge(secteur([(4.4, z), (5.6, z - .55), (5.6, z + .55)], g_ - 16, g_ + 16, 60), (o[0], o[1], 3.2)) for z in (1.6, 3.4, 5.2, 7, 8.6) for g_ in (0, 90, 180, 270)]), "or", (0, 0, 22), D); return R

# ================================================================ extracteurs de vis cassées, à 1,2 ; vis cassée dans un bloc d'essai
def extracteur(r, L):
    """queue conique à hélice à gauche, pointe en bas, carré en haut"""
    n = 5; h = L * .55; p = [(r * (1 if j % 2 == 0 else .72) * np.cos(t), r * (1 if j % 2 == 0 else .72) * np.sin(t)) for j, t in enumerate(np.arange(2 * n) * np.pi / n)]
    return cad(f"translate([0,0,{h}])mirror([0,0,1])linear_extrude({h},scale=.5,twist=-300,slices=40)polygon([{','.join(f'[{a:.3f},{b:.3f}]' for a, b in p)}]);translate([0,0,{h - .02}])cylinder(r={r * 1.02},h={L * .25});translate([{-r * .75},{-r * .75},{h + L * .25 - .04}])cube([{r * 1.5},{r * 1.5},{L * .2}]);", 28)
def extracteurs():
    F = "extracteurs"; R, add = serie(F); X_, G, V = "Extracteurs coniques à pas à gauche", "Foret à gauche", "Vis cassée percée au centre (exemple)"
    for i, (r, L) in enumerate(((3, 52), (4.2, 62), (5.6, 72), (7.4, 84))): add(f"x{i}", couche(extracteur(r, L), -104 + [0, 15, 33, 55][i], 44 - L, r * 1.06), "acier", l=X_)
    add("fg", couche(foret(3.6, 84, 50, True), -22, -40, 3.8), "or", l=G)
    o = (48, -4, 0); add("bloc", bouge(cad("difference(){linear_extrude(30)offset(4)offset(-4)square([78,56],center=true);translate([-16,0,4])cylinder(r=9.2,h=40);translate([20,0,-1])cylinder(r=9.2,h=40);}", 40), o), "piece", l="Bloc d'essai", f="etabli")
    add("vis", bouge(cad("difference(){union(){cylinder(r=9,h=21);translate([0,0,21])intersection(){cylinder(r=9,h=6);rotate([14,8,0])translate([-20,-20,-6])cube([40,40,8]);}}translate([0,0,8])cylinder(r=4,h=40);}", 36), (o[0] - 16, o[1], 4.3)), "zinc", (0, 0, 0), V)
    add("x_pose", bouge(extracteur(5.6, 72), (o[0] - 16, o[1], 27.9 - 13.5)), "acier", (0, 0, 24), X_); return R

# ================================================================ réparation de filetage par filet rapporté, à 1,3
def ressort_filet(r, f, tours, pas, n=20): t = np.linspace(0, tours, int(tours * n)); return sens(tube(np.c_[r * np.cos(2 * np.pi * t), r * np.sin(2 * np.pi * t), f + pas * t], f, 6))
def entraineur(r, f): return sens(tube(np.array([[r, 0, f], [r * .4, 0, f], [-r * .75, 0, f]]), f, 6))
def filets():
    F = "filets"; R, add = serie(F); O, I, C_ = "Foret, taraud et outils de pose", "Filets rapportés", "Coffret"
    add("coffret", cad("difference(){translate([-120,-62,0])linear_extrude(16)offset(8)offset(-8)square([240,124]);translate([-114,-56,4])linear_extrude(30)offset(4)offset(-4)square([228,112]);}", 32), "coque", l=C_)
    c = 4.1; add("foret", suivant(foret(5.2, 96, 58), (-102, 36, c + 5.3), (1, 0, 0)), "acier_noir", l=O); add("taraud", suivant(taraud(6.2, 92, 36, 2., 14), (-102, 12, c + 6.3), (1, 0, 0)), "acier", l=O)
    # outil de pose, filet engagé au bout : fente sur l'entraîneur
    o = (-100, -14, c + 9.2); add("pose", reunir(suivant(cad("difference(){cylinder(r=4.5,h=72);translate([-.9,-10,-1])cube([1.8,20,8]);}translate([0,0,30])cylinder(r=6,h=8);translate([0,0,71.9])cylinder(r=9,h=22);", 28), o, (1, 0, 0))), "acier", l=O)
    fr = reunir(ressort_filet(5.7, .95, 8, 2.), entraineur(5.7, .95)); add("filet_pose", suivant(fr, (o[0] + .2, o[1], o[2]), (1, 0, 0)), "laiton", (-22, 0, 0), I)
    add("casse", suivant(secteur([(.05, 0), (3.2, 0), (3.2, 46), (6.5, 50), (6.5, 88), (5, 92), (.05, 92)], n=28), (-100, -40, c + 6.6), (1, 0, 0)), "acier_noir", l=O)
    for i, (r, t) in enumerate(((4, 7), (5.2, 7), (6.6, 7))):
        for j in range(3): add(f"i{i}{j}", bouge(reunir(ressort_filet(r, .8, t, 1.75, 18), entraineur(r, .8)), (18 + 27 * j, 34 - 28 * i, c)), "laiton", l=I)
    add("txt", reunir(*[ecrit(t, 8, 106, 31 - 28 * i, c + .05, "d", e=.3) for i, t in enumerate(("M6", "M8", "M10"))]), "encre_claire", l=I); return R

# ================================================================ panneau : réparer un filetage en quatre temps
def panneau_filet():
    F = "filets"; l = "Principe : réparer un filetage en quatre temps"; R = []; X, Y, W, H = -575., -508., 590., 312.; add = lambda n, m, k: R.append((F, "g_f_" + n, m, k, (0, 0, 0), l)); fond(add, "", X, Y, W, H); z = 5.05; T = [ecrit("RÉPARER UN FILETAGE", 22, X + W / 2, Y + 280, 5.02, "c", 400)]
    C = [X + 76 + 146 * i for i in range(4)]; y0, y1 = Y + 92, Y + 192; al, ac, no, la, ro, ve = [], [], [], [], [], []; r, h, p = 19., 4.5, 10.
    def bloc(x, fil):
        """bloc coupé, trou débouchant ; fil : trou taraudé"""
        d = "" 
        for s in (-1, 1):
            pt = [(s * 58, y0), (s * 58, y1)]
            if fil:
                for i in range(int((y1 - y0) / p)): u = y1 - p * i; pt += [(s * r, u), (s * (r + h), u - p / 2)]
            pt += [(s * r, y1)] if not fil else []; pt += [(s * r, y0)]; d += "polygon([%s]);" % ",".join(f"[{x + a:.2f},{b:.2f}]" for a, b in pt)
        return d
    for i, x in enumerate(C): al.append(bloc(x, i > 0))
    # 1 : foret
    x = C[0]; b = y0 + 26; no.append(f"polygon([[{x - r + .8},{b + 10}],[{x},{b}],[{x + r - .8},{b + 10}],[{x + r - .8},{y1 + 26}],[{x - r + .8},{y1 + 26}]]);translate([{x - 11},{y1 + 25.9}])square([22,22]);")
    ac += [f"intersection(){{polygon([[{x - r + .8},{b + 10}],[{x},{b}],[{x + r - .8},{b + 10}],[{x + r - .8},{y1 + 26}],[{x - r + .8},{y1 + 26}]]);translate([{x},{u}])rotate(38)square([90,8],center=true);}}" for u in np.arange(b + 4, y1 + 30, 25)]
    # 2 : taraud
    x = C[1]; pt = []; b = y0 + 16; n = 10
    for s in (1, -1): q = [(s * (r - 1), y1 + 6)] + [w for k in range(n) for w in ((s * (r - 1), y1 - p * k), (s * (r + h - 1), y1 - p * k - p / 2)) if w[1] > b + 24] + [(s * (r - 7), b)]; pt += q if s > 0 else q[::-1]
    ac.append("polygon([%s]);translate([%g,%g])square([26,28]);translate([%g,%g])square([18,16]);" % (",".join(f"[{x + a:.2f},{v:.2f}]" for a, v in pt), x - 13, y1 + 5.9, x - 9, y1 + 33.8)); no.append(f"translate([{x - 3.5},{b + 3}])square([7,{y1 - b}]);")
    # 3 et 4 : filet rapporté en coupe, entraîneur en bas
    for i in (2, 3):
        x = C[i]; bas = y1 - p * 8.25
        for k in range(8):
            u = y1 - p * (k + .85)
            for s in (-1, 1): la.append(f"translate([{x + s * (r + .3)},{u + (0 if s < 0 else -p / 2 + p / 2)}])rotate(45)square(5.6,center=true);")
        if i == 2: ac.append(f"translate([{x - 12},{bas + 2}])square([24,{y1 + 20 - bas}]);translate([{x - 17},{y1 + 21.9}])square([34,10]);translate([{x - 12},{y1 + 31.8}])square([24,16]);"); la.append(f"translate([{x - r},{bas - 3}])square([{2 * r - 6},4.4]);")
        else: no.append(f"translate([{x - 7},{bas + 1}])square([14,{y1 + 20 - bas}]);translate([{x - 12},{y1 + 20.9}])square([24,27]);"); ro.append(f"translate([{x - 1},{y0 - 1}])rotate(-24)translate([-13,-2.4])square([26,4.8]);")
    add("bloc", plat("".join(al), z, 5), "bloc"); add("noir", plat("".join(no), z, 7), "acier_noir"); add("acier", plat("".join(ac), z + 0, 7.8), "acier"); add("filet", plat("".join(la), z + .02, 9), "laiton"); add("rupt", plat("".join(ro), z, 10), "rouge")
    # sens de rotation ou de frappe
    add("fleches", reunir(*[fleche([(x + 38, y1 + 46), (x + 38, y1 + 10)], 9, z) for x in C]), "air")
    for i, (x, t, a, b_) in enumerate(zip(C, ("1  PERCER", "2  TARAUDER", "3  VISSER", "4  CASSER"), ("foret du kit,", "taraud du kit,", "le filet, 1/4 à 1/2", "l'entraîneur,"), ("bien droit", "souffler les copeaux", "tour sous le bord", "puis le retirer"))): T += [ecrit(t, 17, x, Y + 62, 5.02, "c", 136), ecrit(a, 13, x, Y + 39, 5.02, "c", 136), ecrit(b_, 13, x, Y + 20, 5.02, "c", 136)]
    add("texte", reunir(*T), "encre"); return R

# ================================================================ panneau : appui d'un roulement à la presse
def panneau_roulement():
    F = "presse"; l = "Principe : appui d'un roulement à la presse"; R = []; X, Y, W, H = 25., -508., 550., 312.; add = lambda n, m, k: R.append((F, "g_r_" + n, m, k, (0, 0, 0), l)); fond(add, "", X, Y, W, H); z = 5.05; T = [ecrit("ROULEMENT À LA PRESSE", 22, X + W / 2, Y + 280, 5.02, "c", 420)]
    C = [X + 94 + 181 * i for i in range(3)]; yb = Y + 132; bg, bi, ar, vt, rg, lo, fl, fr = [], [], [], [], [], [], [], []; sq = lambda x0, x1, y0_, y1_: f"translate([{x0:.2f},{y0_:.2f}])square([{x1 - x0:.2f},{y1_ - y0_:.2f}]);"
    for i, x in enumerate(C):
        for s in (-1, 1):                                          # bague intérieure 20-32, bille au milieu, bague extérieure 48-60
            m = lambda a, b: (x + min(s * a, s * b), x + max(s * a, s * b))
            for a, b in ((20, 33), (47, 60)): bg.append(f"difference(){{{sq(*m(a, b), yb, yb + 34)}translate([{x + s * 40},{yb + 17}])circle(12.6);}}")
            bi.append(f"translate([{x + s * 40},{yb + 17}])circle(12.2);")
            if i in (0, 2): ar.append(sq(*m(0, 19.6), Y + 84, yb + 14 + 26)) if s > 0 else ar.append(sq(x - 19.6, x + .2, Y + 84, yb + 40)); ar.append(sq(*m(19.5, 27), Y + 84, yb - 14))
            else: lo.append(sq(*m(60.4, 80), Y + 84, yb + 18)); lo.append(sq(*m(46, 80.1), Y + 84, yb - 14))
            a, b = ((21, 32), (48, 59), (48, 59))[i]; (rg if i == 2 else vt).append(sq(*m(a, b), yb + 34.4, Y + 218))
            (fr if i == 2 else fl).append(fleche([(x + s * (a + b) / 2, Y + 262), (x + s * (a + b) / 2, Y + 232)], 9, z))
        a, b = ((32, 32), (59, 59), (59, 59))[i]; (rg if i == 2 else vt).append(sq(x - a, x + b, Y + 217.9, Y + 229))
    # effort qui traverse les billes : flèches obliques, cas à éviter
    x = C[2]; fr += [fleche([(x + s * 55, yb + 28), (x + s * 25, yb + 6)], 6, z + 9.1) for s in (-1, 1)]
    add("bagues", plat("".join(bg), z, 7), "acier"); add("billes", plat("".join(bi), z, 9, 32), "chrome"); add("arbre", plat("".join(ar), z, 6), "bloc"); add("logement", plat("".join(lo), z, 6), "bloc"); add("bon", plat("".join(vt), z, 8), "marche"); add("mauvais", plat("".join(rg), z, 8), "rouge"); add("fl", reunir(*fl), "air"); add("fr", reunir(*fr), "rouge")
    for x, t, a, b_ in zip(C, ("SUR UN ARBRE", "DANS UN LOGEMENT", "À ÉVITER"), ("appui sur la bague", "appui sur la bague", "l'effort passe"), ("intérieure", "extérieure", "par les billes")): T += [ecrit(t, 17, x, Y + 62, 5.02, "c", 168), ecrit(a, 13, x, Y + 39, 5.02, "c", 168), ecrit(b_, 13, x, Y + 20, 5.02, "c", 168)]
    add("texte", reunir(*T), "encre"); return R

FAM = {"poste": "poste_soudage", "presse": "presse_atelier", "perceuse": "perceuse_etabli", "touret": "touret_meuler", "etau": "etau_etabli", "pistolet": "pistolet_air_chaud", "limes": "limes_scie", "tarauds": "tarauds_filieres", "extracteurs": "extracteurs_vis", "filets": "kit_filetage"}
ENS = [presse, perceuse, touret, etau, poste, masque, meuleuse, pistolet, limes, forets, tarauds, extracteurs, filets, panneau_filet, panneau_roulement, etabli]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; S, G = {}, {}
    for f in ENS:
        k = f.__name__; F = f"{RC}/{k}.pkl"
        if not os.path.exists(F) or any(k.startswith(v) for v in voulu): t = time.time(); r = f(); pickle.dump(r, open(F, "wb")); print(f"{k}: {triangles(r)} triangles, {time.time() - t:.0f} s", flush=True)
        (a, b), (a1, b1) = LIEU.get(k, ((0, 0), (0, 0)))
        for p, n, m, mat, e, l in pickle.load(open(F, "rb")):
            S[f"oe_{k}_{n}"] = poser(m, a, b, 0); g = {"call": f"oe_{k}_{n}();", "mat": f"{TH}_{mat}", "explode": vers(e[0] + a1 - a, e[1] + b1 - b, e[2])}
            if l: g["label"] = l
            if n.startswith("g_"): g["variante"] = True
            G.setdefault(FAM.get(p, p), []).append(g)
    print("total", sum(len(m[1]) for m in S.values()), "triangles")
    open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write(f"// Fichier produit par outils/{TH}_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()))
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json"); d = json.load(open(J))
    for p in d["pieces"]: p["geo"] = G.pop(p["id"]); p["explode"] = [0, 0, 0]
    assert not G, G.keys(); used = {g["mat"] for p in d["pieces"] for g in p["geo"]}; assert used <= set(d["materiaux"]), used - set(d["materiaux"]); d["materiaux"] = {k: v for k, v in d["materiaux"].items() if k in used}
    open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
