#!/usr/bin/env python3
"""Vidange, fluides et climatisation (vue « outillage_fluides ») : écrit scad/outillage_fluides_formes.scad et la géométrie (« geo ») du manifeste.

    COEURS=4,5 python3 outils/outillage_fluides_formes.py            # pièces du cache comprises
    COEURS=4,5 python3 outils/outillage_fluides_formes.py station    # refait seulement les ensembles dont le nom commence ainsi

Petits outils à l'échelle 1 sur l'établi (z = 0). Récupérateur, bac, aspirateur, station de climatisation et bouteille de gaz à l'échelle 1/3, sur un socle marqué.
À l'éclaté seulement (variantes) : trois panneaux de principe, purge sous pression, station (récupérer, vider, charger), lecture du réfractomètre.
Le purgeur est celui de la vue « outillage_trains ». Repère d'un outil : a vers la droite, b vers le fond de l'établi, c vers le haut (mm)."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module
from outillage_outils import *
from outillage_serrage_formes import filetage, ressort_, fleche
from outillage_moteur_formes import mano, MAT, cyl_, ann, molette, plat, pastille
ICI = os.path.dirname(os.path.abspath(__file__)); TH = "outillage_fluides"; RC = os.path.expanduser("~/.cache/" + TH); os.makedirs(RC, exist_ok=True)
# place de chaque ensemble : (monté, éclaté)
LIEU = {"recup": ((-440, 340), (-440, 365)), "bac": ((-268, 325), (-262, 350)), "aspirateur": ((-110, 340), (-100, 365)), "station": ((150, 350), (155, 375)), "gaz": ((430, 340), (440, 365)), "socle": ((0, 340), (0, 365)),
        "purge": ((-440, 85), (-450, 130)), "pression": ((-55, 100), (-82, 135)), "raccords": ((195, 85), (195, 130)), "fuite": ((445, 75), (450, 110)),
        "cles": ((-480, -225), (-490, -85)), "entonnoirs": ((-225, -220), (-235, -70)), "seringue": ((50, -240), (45, -85)), "frein": ((285, -225), (278, -85)), "refracto": ((495, -235), (485, -52))}
X_, Y_ = (1, 0, 0), (0, 1, 0)
def tour(P, o=(0, 0, 0), d=(0, 0, 1), n=40): return suivant(secteur([(max(r, .05), z) for r, z in P], n=n), o, d)
def bloc_(a0, a1, b0, b1, c0, c1, r=4., k=4): return plaque(a0, a1, b0, b1, c0, c1, r, min(.8, r * .3), k)
def penche(M, o, deg):
    """pose un dessin plat (x à droite, y vers le haut du dessin) sur une face qui regarde devant et vers le plafond ; deg : inclinaison de la normale au-dessus de l'horizontale"""
    t = np.radians(deg); return base(M, o, (1, 0, 0), (0, np.sin(t), np.cos(t)), (0, -np.cos(t), np.sin(t)))
class Sac(list):
    """pièces d'un ensemble : (famille, nom, maillage, matière, levée à l'éclaté, sous-titre)"""
    def __init__(s, f): s.f = f
    def __call__(s, n, m, k, e, l, f=None): s.append((f or s.f, n, m, k, e, l))

# ================================================================ échelle 1/3, sur le socle (dessus du socle : c = 10)
Z = 10.05
def roulettes(P, r=10., w=7., haut_=8.):
    """roulettes : (galets, chapes) ; haut du galet sous la chape à Z + 2 r + 2"""
    g = [suivant(ann(2.5, r, -w / 2, w / 2, 28, 1.2), (a, b, Z + r), X_) for a, b in P]; c = [cad(f"translate([{a},{b},{Z + r}]){{rotate([0,90,0])cylinder(r=2.4,h={w + 5},center=true);for(s=[-1,1])translate([s*{w / 2 + 1.6}-1,-4,-3])cube([2,8,{r + 5}]);translate([-{w / 2 + 2.6},-6,{r + 1.9}])cube([{w + 5.2},12,2.2]);}}", 20) for a, b in P]
    return reunir(*g), reunir(*c)
def recup():
    R = Sac("recuperateur_huile"); P = [(s * 52, t * 42) for s in (-1, 1) for t in (-1, 1)]; g, c = roulettes(P); L = "Châssis à roulettes"; R("galets", g, "caoutchouc", (0, 0, 0), L); R("chapes", c, "acier", (0, 0, 0), L); z = Z + 24.2
    R("chassis", bloc_(-64, 64, -54, 54, z, z + 5, 12), "acier_noir", (0, 0, 0), L); z += 5.1; L = "Cuve et niveau"
    R("cuve", tour([(0, z), (54, z), (60, z + 5), (60, z + 128), (52, z + 138), (16, z + 144), (0, z + 144)], n=64), "rouge", (0, 0, 0), L)
    R("niveau", reunir(cyl_(3, 96, (0, -65, z + 18), n=16), *[suivant(cyl_(2.6, 8, n=14), (0, -66.5, z + k), Y_) for k in (22, 108)]), "huile_claire", (0, 0, 0), L)
    R("cercles", reunir(*[ann(59.9, 61.4, z + k, z + k + 4, 64, .5) for k in (30, 92)]), "acier", (0, 0, 0), L)
    R("pression", reunir(cyl_(4, 12, (34, 0, z + 138)), cyl_(6.5, 5, (34, 0, z + 149.9))), "laiton", (0, 0, 0), "Mise sous pression pour vidanger la cuve"); zt = z + 143.9; L = "Colonne réglable"
    R("gaine", reunir(ann(8.2, 14, zt, zt + 70, 36, .8)), "acier", (0, 0, 0), L); R("serrage", reunir(suivant(cyl_(3, 14, n=16), (13.9, 0, zt + 58), X_), suivant(molette(8, 8, 10, 1.2), (26, 0, zt + 58), X_)), "acier_noir", (18, 0, 0), L)
    R("colonne", ann(4.8, 7.9, zt + 20, zt + 118, 32, .5), "chrome", (0, 0, 42), L); zb = zt + 118.1; L = "Entonnoir à grille"
    R("vanne", reunir(cad(f"translate([0,0,{zb}])difference(){{cylinder(r=11,h=8,$fn=6);translate([0,0,-1])cylinder(r=4.8,h=20);}}", 24), suivant(cyl_(2.4, 22, n=12), (9, 0, zb + 4), X_)), "laiton", (0, 0, 42), L); z = zb + 8.1
    R("bol", secteur([(5, z), (12, z), (16, z + 6), (78, z + 26), (82, z + 30), (82, z + 40), (84, z + 41), (84, z + 43), (79.5, z + 43), (79.5, z + 31), (76, z + 28.5), (14, z + 8.6), (5, z + 5)], n=72), "acier_noir", (0, 0, 42), L)
    R("grille", cad(f"translate([0,0,{z + 34}])linear_extrude(1.6)difference(){{circle(79.2);for(x=[-7:7])for(y=[-7:7])translate([x*10+(y%2==0?0:5),y*9])if(norm([x*10+(y%2==0?0:5),y*9])<72)circle(3.7,$fn=6);}}", 60), "chrome", (0, 0, 78), "Grille : retient le bouchon et le filtre")
    C = [(-40, -52, 62), (-44, -72, 62), (-46, -84, 40), (-20, -92, Z + 4.6), (30, -90, Z + 4), (62, -86, Z + 3.8)]; R("tuyau", cable(C, 3.2, 10, 60), "caoutchouc", (0, 0, 0), "Tuyau de vidange de la cuve"); return R
def bac():
    R = Sac("recuperateur_huile"); R("corps", cad(f"translate([0,0,{Z}])difference(){{union(){{hull(){{linear_extrude(1)offset(10)square([84,96],center=true);translate([0,0,33])linear_extrude(1)offset(14)square([92,104],center=true);}}translate([0,0,33])linear_extrude(3)offset(17)square([92,104],center=true);}}hull(){{translate([0,0,2])linear_extrude(1)offset(8)square([84,96],center=true);translate([0,0,36.1])linear_extrude(1)offset(12)square([92,104],center=true);}}translate([0,-60,30])rotate([90,0,0])cylinder(r=7,h=30,center=true);}}", 28), "plastique", (0, 0, 0), "Bac de vidange, pour travailler au sol")
    R("huile", cad(f"translate([0,0,{Z + 3.1}])hull(){{linear_extrude(.5)offset(7.6)square([84,96],center=true);translate([0,0,10])linear_extrude(.5)offset(8.4)square([86.5,98.5],center=true);}}", 24), "huile_usee", (0, 0, 0), "Huile usagée"); return R
def aspirateur():
    R = Sac("aspirateur_huile"); L = "Réservoir et niveau"; z = Z
    R("cuve", tour([(0, z), (44, z), (46, z + 4), (40, z + 14), (40, z + 104), (34, z + 114), (15, z + 118), (0, z + 118)], n=56), "coque_trans", (0, 0, 0), L)
    R("bande", reunir(*[ann(39.9, 41.2, z + k, z + k + 3, 56, .4) for k in (24, 94)]), "acier_noir", (0, 0, 0), L); L = "Pompe à main"
    R("tete", reunir(tour([(0, z + 118.1), (17, z + 118.1), (17, z + 130), (11, z + 134), (0, z + 134)], n=40), suivant(cyl_(4, 10, n=18), (-16, 0, z + 125), (-1, 0, 0))), "bleu", (0, 0, 46), L)
    R("poignee", reunir(cyl_(3, 40, (0, 0, z + 133.9), n=18), suivant(cyl_(5, 56, n=20, ch=1.5), (-28, 0, z + 176), X_)), "chrome", (0, 0, 66), L)
    C = [(-25, 0, z + 125), (-44, 0, z + 126), (-62, -16, z + 100), (-64, -50, z + 30), (-40, -78, Z + 4.4), (0, -84, Z + 3.6)]; R("flexible", cable(C, 2.9, 10, 60), "caoutchouc", (0, 0, 46), "Flexible d'aspiration")
    R("sondes", reunir(*[suivant(ann(.7 * k, 1.5 * k, 0, 92, 14, .15), (-46, -96 - 8 * i, Z + 1.6 * k), X_) for i, k in enumerate((1.7, 1.3, 1.))]), "laiton", (0, 0, 0), "Sondes fines, passées dans le puits de jauge"); return R
def station():
    R = Sac("station_climatisation"); g = [suivant(ann(4, 24, -6, 6, 40, 2), (s * 92, 44, Z + 24), X_) for s in (-1, 1)]; g2, c2 = roulettes([(-70, -48), (70, -48)], 9.5, 7); L = "Base, roues et poignée"
    R("roues", reunir(*g, g2), "caoutchouc", (0, 0, 0), L); R("essieu", reunir(suivant(cyl_(3.8, 214, n=20), (-107, 44, Z + 24), X_), c2), "acier", (0, 0, 0), L); z = Z + 23.3
    R("base", cad(f"translate([0,0,{z}])difference(){{linear_extrude(12)offset(8)square([184,134],center=true);for(s=[-1,1])translate([s*92-7.5,14,-1])cube([15,60,20]);translate([-120,44,.75])rotate([0,90,0])cylinder(r=4,h=240);}}", 28), "acier_noir", (0, 0, 0), L); z += 12.05
    L = "Balance et bouteille interne"; R("balance", bloc_(-66, 2, -44, 32, z, z + 9, 5), "acier", (0, 0, 0), L); R("bouteille", tour([(0, z + 9.1), (27, z + 9.1), (31, z + 13), (31, z + 104), (24, z + 116), (9, z + 121), (9, z + 130), (0, z + 130)], (-32, -6, 0), n=48), "alu", (0, 0, 0), L)
    R("robinet", suivant(molette(8, 7, 10, 1), (-32, -6, z + 130.1), (0, 0, 1)), "bleu", (0, 0, 0), L); L = "Compresseur de récupération"
    R("compresseur", reunir(tour([(0, z), (22, z), (25, z + 5), (25, z + 34), (18, z + 46), (0, z + 48)], (44, 30, 0), n=44)), "acier_noir", (0, 0, 0), L); L = "Pompe à vide"
    R("pompe", reunir(bloc_(24, 80, -52, -22, z, z + 7, 3), suivant(tour([(0, 0), (14, 0), (14, 34), (0, 34)], n=36), (26, -37, z + 21), X_), suivant(tour([(0, 0), (11, 0), (11, 20), (0, 20)], n=28), (59.9, -37, z + 21), X_)), "bleu", (0, 0, 0), L)
    R("filtre", tour([(0, z + 48.1), (12, z + 48.1), (14, z + 52), (14, z + 90), (8, z + 96), (0, z + 96)], (44, 30, 0), n=32), "laiton", (0, 0, 0), "Filtre déshydrateur et séparateur d'huile")
    # carrosserie creuse, console inclinée vers le plafond : normale à 45° au-dessus de l'horizontale
    h = z + 150; L = "Carrosserie et console"; U = (0, 0, 190)
    R("carrosserie", cad(f"difference(){{hull(){{translate([0,0,{z + .05}])linear_extrude(150)offset(7)square([182,132],center=true);}}translate([0,0,{z - 1}])linear_extrude(146)offset(4)square([182,132],center=true);for(s=[-1,1])translate([s*92-7.6,14,{z - 2}])cube([15.2,70,24]);}}", 28), "coque", U, L)
    con = cad(f"translate([-94,0,{h + .1}])rotate([90,0,90])linear_extrude(188)offset(3)offset(-3)polygon([[-73,0],[73,0],[73,100],[28,100],[-66,6],[-73,6]]);", 20); R("console", con, "console", U, L)
    o = np.array([0, -19., h + 53.1]); f = lambda M: penche(M, o, 45); m45 = .1; E_ = "Écran : récupération, vide, charge au gramme"; W = "Manomètres haute et basse pression"
    R("ecran", f(rect(-34, 34, -44, 8, m45, .8)), "ecran", U, E_)
    R("affiche", f(reunir(ecrit("VIDE", 9, 0, -7, 1., "c"), ecrit("25 min", 13, 0, -26, 1., "c"), *[rect(-28 + 14.4 * i, -16 + 14.4 * i, -38, -33, 1., .2) for i in range(3)], cadre(-28 + 43.2, -16 + 43.2, -38, -33, 1., .8))), "affiche", U, E_)
    R("touches", f(reunir(*[plaque(-60, -48, -40 + 17 * i, -28 + 17 * i, m45, 2.4, 2, .4, 2) for i in range(3)], *[plaque(48, 60, -40 + 17 * i, -28 + 17 * i, m45, 2.4, 2, .4, 2) for i in range(3)])), "gris", U, E_)
    for s, k, vm, v, t in ((-1, "bleu", 10, 0, "BP"), (1, "rouge", 30, 0, "HP")):
        c = np.array([s * 40., 34., 0]); N = [trait([(c[0] + np.cos(a) * 13, c[1] + np.sin(a) * 13), (c[0] + np.cos(a) * 16.5, c[1] + np.sin(a) * 16.5)], 1.1, 5.1) for a in np.radians(np.linspace(225, -45, 11))] + [ecrit(t, 6.5, c[0], c[1] - 14.5, 5.1)]
        R("lun" + t, f(bouge(secteur([(18.6, m45), (21.5, m45), (21.5, 6), (18.6, 6)], n=48), c)), k, U, W); R("cad" + t, f(bouge(secteur([(.05, m45), (18.5, m45), (18.5, 5), (.05, 5)], n=40), c)), "cadran", U, W); a = np.radians(214); R("aig" + t, f(reunir(*N, trait([tuple(c[:2] - 4 * np.array([np.cos(a), np.sin(a)])), tuple(c[:2] + 12 * np.array([np.cos(a), np.sin(a)]))], 1.6, 5.4))), "encre", U, W)
        # flexible : sort de la base, sur le côté, et repose sur le socle ; raccord au bout
        x = s * 100.; C = [(x, -30, z - 6), (x + s * 14, -30, z - 6), (x + s * 26, -34, z - 16), (x + s * 27, -52, Z + 4.4), (x + s * 14, -82, Z + 3.6), (s * 62, -92, Z + 3.6), (s * 44, -92, Z + 3.6)]; J = "Flexible haute pression (rouge)" if s > 0 else "Flexible basse pression (bleu)"
        R("flex" + t, cable(C, 3.3, 10, 70), k, (0, 0, 0), J); R("bout" + t, reunir(suivant(cyl_(4.4, 14, n=20), (s * 43, -92, Z + 4.5), (-s, 0, 0)), suivant(molette(7, 7, 10, .8), (s * 28.9, -92, Z + 7.1), (-s, 0, 0))), "chrome", (0, 0, 0), J)
    R("poignee", cable([(-80, 73, h + 80), (-80, 92, h + 88), (-60, 97, h + 90), (60, 97, h + 90), (80, 92, h + 88), (80, 73, h + 80)], 4, 12, 50), "chrome", U, "Carrosserie et console"); return R
def gaz():
    R = Sac("detecteur_fuite"); L = "Bouteille d'azote hydrogéné et détendeur"; z = Z; R("bouteille", tour([(0, z), (23, z), (25, z + 3), (25, z + 108), (20, z + 124), (9, z + 132), (9, z + 137), (0, z + 137)], n=48), "gris", (0, 0, 0), L)
    R("robinet", reunir(cyl_(5, 16, (0, 0, z + 137.1), n=24), bouge(molette(9, 6, 10, 1), (0, 0, z + 153)), suivant(cyl_(4, 14, n=20), (0, -4.8, z + 145), (0, -1, 0))), "laiton", (0, 0, 0), L); e = (0, -30, 0)
    R("detendeur", reunir(suivant(tour([(0, 0), (11, 0), (12, 2), (12, 12), (8, 16), (8, 24), (0, 24)], n=36), (0, -18.9, z + 145), (0, -1, 0)), *[suivant(cyl_(2, 8, n=12), (s * 7, -26, z + 153), (s * .5, 0, .87)) for s in (-1, 1)]), "chrome", e, L)
    for s in (-1, 1):
        o = (s * 16, -26, z + 168.5); R(f"boite{s + 1}", penche(secteur([(.05, -4), (11.5, -4), (11.5, 3), (10, 3), (10, 2), (.05, 2)], n=36), o, 35), "acier_noir", e, L); a = np.radians(120 if s > 0 else 170); R(f"cadran{s + 1}", penche(secteur([(.05, 2.05), (9.9, 2.05), (9.9, 2.4), (.05, 2.4)], n=30), o, 35), "cadran", e, L); R(f"aig{s + 1}", penche(trait([(0, 0), (7 * np.cos(a), 7 * np.sin(a))], 1.2, 2.45), o, 35), "rouge", e, L)
    R("tuyau", cable([(0, -27, z + 134), (0, -28, z + 118), (4, -40, z + 60), (20, -56, Z + 7), (60, -50, Z + 3.4), (78, -20, Z + 3)], 2.5, 10, 60), "jaune", e, L); return R
def socle():
    R = Sac("etabli"); R("socle", bloc_(-545, 545, -122, 112, .05, 10, 14), "etabli", (0, 0, 0), None); R("texte", ecrit("ÉCHELLE 1/3", 17, 535, -116, 10.02, "d", e=.3), "encre", (0, 0, 0), None); return R

# ================================================================ échelle 1
def purge():
    from outillage_trains_formes import purge as pg, RC as rt
    f = f"{rt}/purge.pkl"; Q = pickle.load(open(f, "rb")) if os.path.exists(f) else pg(); return [("etabli" if p == "vehicule" else "purgeur", n, m, f"@outillage_trains_{k}", (e[0], e[1], e[2]), l) for p, n, m, k, e, l in Q]
def pression():
    R = Sac("testeur_refroidissement"); D = mano(30, 2.5, .5, "bar", 1.2, 5); o = (-40, 62, 0); zc = D["zc"]; E = {"gaine": 0, "boitier": 0, "bourdon": 0, "cadran": 34, "encre": 34, "aiguille": 34, "lunette": 52}
    for k in E: R("m_" + k, bouge(D[k], o), "bleu" if k == "gaine" else MAT[k], (0, 0, E[k]), "Manomètre")
    y = 62 - 18 - 7.5 - 22; L = "Pompe à main"; b = lambda P, q=0., n=40: suivant(secteur([(max(r, .05), z_) for r, z_ in P], n=n), (-40, y - q, zc), (0, -1, 0))
    R("bloc", bouge(cad("difference(){translate([-11,-24,-11])cube([22,24,22]);rotate([90,0,0])translate([0,0,-1])cylinder(r=2.5,h=40);}", 28), (-40, y + 1.2, zc)), "alu", (0, 0, 0), L); y -= 22.9
    R("corps", b([(0, 0), (13.5, 0), (13.5, 128), (14.1, 128.5), (14.1, 138), (4.2, 138), (4.2, 120), (0, 120)]), "chrome", (0, 0, 0), L); R("tige", b([(0, 120.1), (4, 120.1), (4, 158), (0, 158)], n=20), "acier", (0, -34, 0), L); R("poignee", suivant(cyl_(8, 76, n=28, ch=2.5), (-78, y - 165, zc), X_), "caoutchouc", (0, -34, 0), L)
    R("purge", suivant(reunir(cyl_(4, 6, n=20), bouge(molette(6, 6, 12, .6), (0, 0, 5.9))), (-51, y + 12, zc), (-1, 0, 0)), "laiton", (0, 0, 0), "Bouton de décharge")
    x = 95.; C = [(-29, y + 12, zc), (-10, y + 12, zc), (18, y + 4, 9), (52, 24, 16), (66, 62, 48), (86, 74, 66), (x, 74, 62), (x, 74, 52)]; L = "Bouchon adaptateur et flexible"
    R("flexible", cable(C, 4.4, 12, 80), "caoutchouc", (0, 0, 0), L); q = lambda P, n=56: tour(P, (x, 74, 0), n=n)
    R("bouchon", reunir(q([(24.5, 0), (29, 0), (29, 20), (27, 24), (6, 28), (6, 36), (0, 36), (0, 20), (24.5, 20)]), *[bloc_(x + s * 32 - 4, x + s * 32 + 4, 68, 80, 2, 22, 2, 2) for s in (-1, 1)]), "bleu", (0, 0, 0), L); R("raccord", q([(4.6, 36.1), (8, 36.1), (8, 54), (4.6, 54)], 28), "laiton", (0, 0, 0), L)
    for i, (r, k) in enumerate(((22, "rouge"), (19, "vert"), (25, "jaune"))):
        a, bb = (20, 92, 60)[i], (-68, -62, -122)[i]; R(f"ad{i}", reunir(tour([(r - 5, 0), (r, 0), (r, 5), (r - 1, 5.5), (r - 1, 17), (r - 5, 17)], (a, bb, 0), n=48), tour([(6, 17.1), (r + 3, 17.1), (r + 3, 27), (r, 29), (6, 29)], (a, bb, 0), n=10)), k, (0, 0, 0), "Adaptateurs de vase d'expansion et de radiateur")
    return R
def raccords():
    R = Sac("raccords_climatisation")
    for s, k, rp, t in ((-1, "bleu", 7., "BP"), (1, "rouge", 8.5, "HP")):
        x = s * 52.; q = lambda P, n=44: tour(P, (x, 0, 0), n=n); H = f"{'Haute' if s > 0 else 'Basse'} pression : "
        R("cale" + t, bloc_(x - 26, x + 26, -34, 26, .05, 12, 5), "contexte", (0, 0, 0), None, "etabli"); R("cote" + t, ecrit("Ø 17 mm" if s > 0 else "Ø 14 mm", 8, x, -31, 12.05), "encre", (0, 0, 0), None, "etabli")
        R("port" + t, q([(2, 12.05), (rp + 4, 12.05), (rp + 4, 18), (rp, 19), (rp, 25), (rp - 1.6, 26), (rp - 1.6, 29.5), (rp, 30.5), (rp, 39.4), (rp - .6, 40), (2, 40)]), "laiton", (0, 0, 0), "Valve de service du véhicule", "etabli")
        R("joint" + t, bouge(tore(4.7, 1.2, 41.75, 0, 360, 36, 10), (x, 0, 0)), "caoutchouc", (0, 0, 14), H + "joint d'étanchéité")
        R("corps" + t, reunir(q([(rp + .15, 21), (rp + 4, 21), (rp + 4, 42), (13.4, 44), (13.4, 62), (10, 64), (10, 72), (3, 72), (3, 52), (6.2, 52), (6.2, 40.5), (rp + .15, 40.5)]), suivant(ann(4, 7, 0, 18, 28, .6), (x, 13, 55), Y_)), "chrome", (0, 0, 74), H + "corps du raccord rapide")
        R("bague" + t, q([(rp + 4.15, 23), (rp + 7.6, 23), (rp + 8, 24), (rp + 8, 28), (rp + 7, 28.5), (rp + 7, 31.5), (rp + 8, 32), (rp + 8, 36), (rp + 7.4, 41), (rp + 4.15, 41)]), "acier", (0, 0, 38), H + "bague de verrouillage")
        R("tige" + t, q([(0, 44.5), (2.8, 44.5), (2.8, 74), (0, 74)], 20), "acier", (0, 0, 104), H + "poussoir et molette d'ouverture"); R("molette" + t, bouge(molette(16, 14, 9, 2.4), (x, 0, 73.9)), k, (0, 0, 104), H + "poussoir et molette d'ouverture")
        R("flex" + t, cable([(x, 28, 55), (x, 44, 54), (x, 64, 46), (x, 78, 32)], 6.2, 14, 30), k, (0, 0, 74), H + "corps du raccord rapide"); R("sertis" + t, suivant(ann(6.3, 8.4, 0, 9, 28, .5), (x, 31.1, 54.8), (0, 1, -.06)), "chrome", (0, 0, 74), H + "corps du raccord rapide")
    return R
def fuite():
    R = Sac("detecteur_fuite"); z = 15.; L = "Lampe à ultraviolets"; a = lambda P, n=40: tour(P, (-95, 58, z), X_, n=n)
    R("lampe", a([(0, 0), (12, 0), (13, 2), (13, 82), (14.9, 88), (14.9, 112), (13.4, 112), (13.4, 105), (0, 105)]), "acier_noir", (0, 0, 0), L); R("led", a([(0, 105.1), (13.2, 105.1), (13.2, 108), (0, 109)]), "uv", (0, 0, 0), L); R("bouton", bouge(cyl_(4, 3, n=20), (-60, 58, z + 12.2)), "violet", (0, 0, 0), L)
    L = "Lunettes de contraste"; R("verres", cad("for(s=[-1,1])translate([s*32,0,2.2])linear_extrude(2)offset(5)square([40,18],center=true);", 28), "jaune_verre", (0, 0, 0), L); R("monture", cad("translate([0,0,.05])linear_extrude(6)difference(){union(){for(s=[-1,1])translate([s*32,0])offset(8)square([42,20],center=true);translate([-10,6])square([20,6]);}for(s=[-1,1])translate([s*32,0])offset(5.1)square([40,18],center=true);}for(s=[-1,1])translate([s*59-2.5,10,.05])cube([5,14,6]);for(s=[-1,1])translate([s>0?4:-62,20,.05])cube([58,5,5]);", 28), "acier_noir", (0, 0, 0), L)
    for i in range(len(R) - 2, len(R)): R[i] = (*R[i][:2], bouge(R[i][2], (-30, 0, 0)), *R[i][3:])
    L = "Traceur fluorescent en cartouche"; t = lambda P, n=32: tour(P, (-95, -48, 10.05), X_, n=n); R("cart", t([(0, 0), (10, 0), (10, 56), (4, 62), (4, 70), (0, 70)]), "traceur", (0, 0, 0), L); R("piston", t([(0, -26), (9, -26), (9, -23), (2.6, -23), (2.6, -.1), (0, -.1)]), "acier_noir", (-14, 0, 0), L)
    L = "Détecteur électronique à col souple"; R("boitier", bloc_(44, 96, -92, 34, .05, 26, 9), "coque", (0, 0, 0), L); R("face", reunir(plaque(50, 90, -86, 28, 26.05, 27.2, 6, .3, 4)), "gris", (0, 0, 0), L); R("barre", reunir(*[rect(60, 80, -14 + 8 * i, -9 + 8 * i, 27.25, 1.) for i in range(3)]), "voyant", (0, 0, 0), L); R("barre2", reunir(*[rect(60, 80, 10 + 8 * i, 15 + 8 * i, 27.25, 1.) for i in range(2)]), "rouge", (0, 0, 0), L); R("touches", reunir(*[bouge(cyl_(6, 2.4, n=24), (70, -34 - 20 * i, 27.25)) for i in range(2)]), "caoutchouc", (0, 0, 0), L)
    C = [(70, 33, 13), (70, 60, 14), (62, 92, 22), (34, 108, 34), (6, 100, 44)]; K, _ = courbe(C, 60); R("col", sens(tube(K, 3.6 + .5 * (np.arange(60) % 2), 12)), "chrome", (0, 0, 0), L); u = K[-1] - K[-3]; R("nez", suivant(tour([(0, 0), (6, 0), (6, 16), (3, 24), (0, 24)], n=24), K[-1] - u / np.linalg.norm(u) * .5, u), "rouge", (0, 0, 0), L); return R
def cles():
    R = Sac("cles_vidange"); L = "Embouts à carré conducteur de 3/8\""; Q = [("hexagon", 8), ("hexagon", 10), ("hexagon", 12), ("hexagon", 14), ("hexagon", 17), ("square", 8), ("square", 10)]
    R("rail", bloc_(-108, 108, 52, 84, .05, 9, 5), "acier_noir", (0, 0, 0), L); S, T = [], []
    for i, (t, d) in enumerate(Q):
        x = -90 + 30 * i; f = f"cylinder(r={d / 1.7321:.3f},h=22,$fn=6);" if t == "hexagon" else f"translate([-{d / 2},-{d / 2},0])cube([{d},{d},22]);"; S.append(bouge(cad(f"cylinder(r=11,h=17);translate([0,0,16.9])cylinder(r1=11,r2=9.9,h=2);translate([0,0,18.8]){f}", 40), (x, 72, 9.05))); T.append(ecrit(str(d), 8.5, x, 53.6, 9.05))
    R("embouts", reunir(*S), "chrome", (0, 0, 30), L); R("cotes", reunir(*T), "encre_claire", (0, 0, 0), L)
    L = "Clé coudée à deux carrés, 8 et 10 mm"
    R("coudee", cad("translate([-88,20,0]){translate([0,0,5.1])rotate([0,90,0])rotate(45)translate([0,0,0])cylinder(r=7.07,h=150,$fn=4);translate([140,-5,.1])cube([10,10,34]);translate([0,-4,.1])cube([8,8,30]);}", 4), "acier", (0, 0, 0), L)
    L = "Poignée coulissante"; R("tbar", reunir(suivant(cyl_(5, 170, n=24, ch=1.2), (-88, -18, 9.05), X_), cad("translate([0,-18,9.05])difference(){translate([-9,-9,-9])cube([18,18,18]);rotate([0,90,0])cylinder(r=5.05,h=60,center=true);}translate([-4.76,-36.4,4.3])cube([9.52,9.5,9.52]);", 32)), "chrome", (0, 0, 0), L)
    # bouchon et bague du carter (contexte) : couchés tête en bas, filet vers le haut
    bo = reunir(cad("cylinder(r=17/1.7321,h=9,$fn=6);translate([0,0,8.9])cylinder(r=11,h=2.6);", 40), bouge(filetage(7, 0, 15, 1.5, 24), (0, 0, 11.4))); R("bouchon", bouge(bo, (-60, -64, .05)), "acier", (0, 0, 0), "Bouchon de vidange, carter d'huile", "etabli"); R("bague", bouge(ann(7.15, 10.5, 11.6, 13.2, 40, .3), (-60, -64, .05)), "cuivre", (0, 0, 22), "Bague d'étanchéité, vis de vidange d'huile", "etabli"); return R
def entonnoirs():
    R = Sac("entonnoirs"); L = "Entonnoir à bec souple"; o = (-52, 30, 0); R("grand", tour([(61, 0), (64, 0), (64, 10), (13, 66), (11, 72), (11, 88), (9, 88), (9, 71), (11, 65), (61, 9)], o, n=64), "orange", (0, 0, 0), L)
    P = [(11.2, 74)] + [(r, 74 + 1.8 + 3.6 * i + d) for i in range(20) for r, d in ((13.2, 0), (11.6, 1.8))] + [(12, 150), (10.4, 150), (10.4, 88.2), (11.2, 88)]; R("bec", tour(P, o, n=28), "plastique", (0, 0, 40), L)
    L = "Entonnoir étanche pour circuit de refroidissement"; o = (52, -46, 0); R("adaptateur", tour([(16, 0), (27, 0), (27, 14), (16, 18), (12.6, 18), (12.6, 30), (9, 30), (9, 12), (16, 10)], o, n=48), "bleu", (0, 0, 0), L)
    R("cuve", tour([(12.7, 20), (16, 20), (16, 36), (46, 70), (46, 128), (44.4, 128), (44.4, 71), (12.7, 37)], o, n=56), "coque_trans", (0, 0, 34), L); R("tige", reunir(tour([(0, 30.05), (12, 30.05), (12.3, 36), (3, 42), (3, 158), (0, 158)], o, n=28), bouge(molette(9, 8, 10, 1), (52, -46, 157.9))), "rouge", (0, 0, 74), "Tige d'obturation")
    for i, (r, k) in enumerate(((20, "vert"), (16, "jaune"))): R(f"ad{i}", tour([(r - 5, 0), (r + 3, 0), (r + 3, 9), (r, 10), (r, 22), (r - 5, 22)], (-20 - 48 * i, -72, 0), n=36), k, (0, 0, 0), "Adaptateurs de goulot")
    return R
def seringue():
    R = Sac("pompe_remplissage"); z = 31.; a = lambda P, n=48: tour(P, (-70, 24, z), X_, n=n); L = "Corps transparent gradué"
    R("corps", a([(24.6, 0), (27, 0), (27, 170), (24.6, 170)]), "coque_trans", (0, 0, 0), L); R("fonds", reunir(a([(0, -14), (6, -14), (6, -6), (30, -6), (30, 6), (27.1, 6), (27.1, -.1), (0, -.1)]), a([(4.2, 170.1), (27.1, 170.1), (27.1, 164), (30, 164), (30, 178), (4.2, 178)])), "acier_noir", (0, 0, 0), L)
    R("huile", a([(0, .1), (24.4, .1), (24.4, 86), (0, 86)]), "huile_claire", (0, 0, 0), "Huile de boîte ou de pont"); L = "Piston, tige et poignée"; e = (56, 0, 0)
    R("piston", a([(0, 86.1), (22, 86.1), (24.3, 88), (24.3, 98), (0, 98)]), "caoutchouc", (0, 0, 0), L); R("tige", a([(0, 98.1), (4, 98.1), (4, 216), (0, 216)], 20), "chrome", (0, 0, 0), L); R("poignee", suivant(cyl_(8, 72, n=28, ch=2.5), (152, -12, z), Y_), "rouge", (0, 0, 0), L)
    R("grad", reunir(*[suivant(secteur([(27.05, 0), (27.6, 0), (27.6, 1.2), (27.05, 1.2)], n=48), (-70 + 20 * i, 24, z), X_) for i in range(1, 8)]), "encre", (0, 0, 0), "Corps transparent gradué")
    R("flexible", cable([(-81, 24, z), (-104, 24, z), (-118, 4, 16), (-104, -34, 5.8), (-60, -50, 5.2), (-20, -52, 6.6)], 4.8, 12, 70), "tuyau_huile", (0, 0, 0), "Flexible et canule coudée"); R("canule", reunir(suivant(cyl_(7, 14, n=24), (-19.9, -52, 7.05), X_), cable([(-7, -52, 7.05), (50, -52, 7.05), (78, -52, 6), (92, -46, 5), (92, -30, 4), (92, -16, 3.6)], 3.5, 12, 60)), "acier", (0, 0, 0), "Flexible et canule coudée"); return R
def frein():
    R = Sac("testeur_liquide_frein"); L = "Testeur à ébullition"; R("boitier", bloc_(-62, 14, -76, 62, .05, 30, 10), "coque", (0, 0, 0), L); R("gaine", bloc_(-57, 9, -70, 56, 30.05, 31.4, 7), "acier_noir", (0, 0, 0), L)
    R("ecran", rect(-50, 2, 6, 46, 31.45, .5), "ecran", (0, 0, 0), L); R("affiche", reunir(ecrit("192 °C", 14, -24, 21, 31.98, "c", 46), ecrit("DOT 4", 8, -24, 10, 31.98)), "affiche", (0, 0, 0), L); R("touches", reunir(*[bouge(cyl_(8, 3, n=28), (x, y, 31.45)) for x, y in ((-40, -14), (-8, -14))]), "vert", (0, 0, 0), L); R("touche2", reunir(*[bouge(cyl_(8, 3, n=28), (x, y, 31.45)) for x, y in ((-40, -42), (-8, -42))]), "gris", (0, 0, 0), L)
    L = "Sonde chauffante, plongée dans le bocal"; C = [(-24, 61, 14), (-24, 78, 14), (0, 96, 9), (34, 86, 7), (46, 50, 7.5), (46, 30, 8.2)]; R("cable", cable(C, 3, 10, 70), "caoutchouc", (0, 0, 0), L); R("sonde", tour([(0, 0), (8, 0), (8, 34), (5, 38), (5, 76), (0, 78)], (46, 31, 8.2), (0, -1, 0), n=32), "chrome", (0, 0, 0), L)
    L = "Crayon testeur de teneur en eau"; q = lambda P, n=28: tour(P, (78, 66, 9.6), (0, -1, 0), n=n); R("crayon", q([(0, 0), (8, 0), (9.4, 3), (9.4, 104), (6, 112), (0, 112)]), "jaune", (0, 0, 0), L); R("pointes", reunir(*[tour([(0, 111.9), (1.1, 111.9), (1.1, 128), (0, 129)], (78 + 3 * s, 66, 9.6), (0, -1, 0), n=12) for s in (-1, 1)]), "chrome", (0, 0, 0), L)
    for i, (n, k) in enumerate((("v", "voyant"), ("j", "orange"), ("r", "rouge"))): R("led_" + n, reunir(*[bouge(cyl_(2.6, 2.6, n=16), (78, 40 - 11 * i, 18.2))]), k, (0, 0, 0), L)
    return R
def refracto():
    R = Sac("refractometre"); z = 17.05; x0 = -72.; a = lambda P, n=44: tour(P, (x0, 6, z), X_, n=n)
    R("prisme", cad(f"translate([{x0},6,{z}])difference(){{rotate([0,90,0])cylinder(r=12,h=46);translate([-6,-30,-3])rotate([0,-9,0])translate([0,0,2])cube([72,60,40]);}}", 40), "alu", (-34, 0, 0), "Corps et prisme"); t = np.radians(9); d = lambda M, h: base(M, (x0 - 6, 6, z - 3), (np.cos(t), 0, np.sin(t)), (0, 1, 0), (-np.sin(t), 0, np.cos(t)))
    R("verre", bouge(d(pave((26, 0, 3.4), (30, 15, 2.6), .3), 0), (0, 0, .0)), "verre", (-34, 0, 0), "Corps et prisme"); R("volet", d(reunir(plaque(8, 46, -10, 10, 4.8, 7, 3, .3, 3)), 0), "volet", (-34, 0, 26), "Volet transparent")
    R("tube", a([(0, 46.1), (12, 46.1), (12, 50), (10.6, 51), (10.6, 118), (0, 118)]), "acier_noir", (0, 0, 0), "Tube optique et poignée"); R("poignee", a([(10.75, 54)] + [(r, 55 + 6 * i + k) for i in range(9) for r, k in ((14.4, 0), (14.4, 3.4), (13.4, 4), (13.4, 5.4))] + [(10.75, 109)]), "caoutchouc", (0, 0, 0), "Tube optique et poignée")
    R("vis", suivant(cyl_(2, 3, n=16), (x0 + 48, -5.6, z), (0, -1, 0)), "laiton", (0, 0, 0), "Vis d'étalonnage"); R("lentille", a([(0, 119), (6, 119.4), (9.6, 121), (9.6, 123), (6, 124.6), (0, 125)]), "verre", (30, 0, 0), "Réticule gradué et lentilles")
    R("oculaire", a([(10.4, 118.1), (14.5, 118.1), (14.5, 138), (17, 142), (17, 150), (14, 150), (9.8, 140), (10.4, 126)]), "caoutchouc", (62, 0, 0), "Oculaire réglable")
    p = lambda P, n=20: tour(P, (-60, -46, 6.6), X_, n=n); R("pipette", p([(0, 40), (3, 40), (3, 108), (1.2, 112), (1.2, 130), (0, 130)]), "tuyau", (0, 0, 0), "Pipette"); R("poire", p([(0, 0), (4, 1), (6.4, 6), (6.4, 28), (3.2, 36), (3.2, 39.9), (0, 39.9)]), "bleu", (0, 0, 0), "Pipette"); return R

# ================================================================ panneaux (éclaté seulement) ; un schéma = une surface de fluide, dont les parois sont déduites
def hu(P, r): return "".join(f"hull(){{translate([{a[0]},{a[1]}])circle({r});translate([{b[0]},{b[1]}])circle({r});}}" for a, b in zip(P[:-1], P[1:]))
def car(x0, x1, y0, y1, r=0): return f"translate([{x0 + r},{y0 + r}])" + (f"offset({r})" if r else "") + f"square([{x1 - x0 - 2 * r},{y1 - y0 - 2 * r}]);"
def ro(x, y, r): return f"translate([{x},{y}])circle({r});"
def dif2(a, *b): return "difference(){union(){" + a + "}" + "".join(b) + "}"
z0 = 5.05
def cadre_p(F, l, X, Y, W, H):
    R = []; add = lambda n, m, k: R.append((F, "g_" + n, bouge(m, (X, Y, 0)), k, (0, 0, 0), l)); add("fond", plaque(0, W, 0, H, .05, 5, 7, .8), "panneau"); return R, add
def panneau_purge():
    R, add = cadre_p("purgeur", "Schéma : la purge sous pression", -635., -475., 455., 300.); y1 = 146
    air = car(26, 104, y1 + .3, 206, 0) + hu([(65, 206), (65, 226)], 4); neuf = car(26, 104, 74, y1) + dif2(hu([(80, 84), (80, 232), (90, 240), (176, 240), (186, 232), (186, 200)], 4.5))
    bocal = car(150, 222, 150, 196, 5) + hu([(168, 152), (168, 122)], 4) + hu([(204, 152), (204, 122)], 4); mc = car(150, 262, 106, 128) + hu([(262, 117), (318, 117), (330, 126), (330, 150)], 4)
    cal = car(312, 352, 150, 180) + hu([(336, 178), (336, 212)], 4); F = neuf + bocal + mc + cal; use = hu([(336, 212.3), (336, 224), (346, 234), (392, 234), (402, 224), (402, 134)], 4) + car(378, 428, 82, 132)
    air_ = dif2(air, hu([(80, 84), (80, 232)], 7.4)); add("air", plat(air_, z0, 3), "air"); add("neuf", plat(dif2(F, car(26, 104, y1, y1 + .3)), z0, 4), "liquide"); add("use", plat(use, z0, 4), "huile_usee")
    add("parois", plat(f"difference(){{offset(3.2)union(){{{air}{F}}}union(){{{air}{F}}}{use}translate([332,205])square([8,20]);}}", z0, 10), "tube_coupe"); add("plongeur", plat(dif2(hu([(80, 84), (80, 206)], 7.2), hu([(80, 60), (80, 260)], 4.55), car(0, 200, 0, 84), car(0, 200, 206, 300)), z0, 9), "tube_coupe")
    add("flacon", plat(f"difference(){{offset(2.6)union(){{{use}}}union(){{{use}}}offset(3.4)union(){{{F}}}translate([330,150])square([12,63]);}}", z0, 10), "verre")
    add("pompe", reunir(plat(car(58, 72, 230.3, 246), z0, 9), plat(car(46, 84, 246.1, 254), z0, 11)), "rouge"); add("bouchon", plat(dif2(car(162, 210, 199.4, 208), hu([(186, 150), (186, 230)], 8)), z0, 12), "bleu"); add("piston", plat(car(270, 308.6, 152, 178) , z0, 11), "acier"); add("vis", plat(dif2(car(326, 346, 184, 206) , hu([(336, 150), (336, 240)], 7.4)), z0, 13), "laiton")
    add("bulles", reunir(*[bouge(secteur([(.05, z0 + 4.05), (r, z0 + 4.05), (r, z0 + 5.4), (.05, z0 + 5.4)], n=18), (x, y, 0)) for x, y, r in ((336, 190, 2.6), (336, 204, 3), (344, 232, 2.6), (360, 234, 3), (380, 234, 2.4), (402, 210, 3), (402, 186, 2.4), (396, 118, 3), (410, 106, 2.4))]), "blanc")
    h = z0 + 4.1; add("fleches", reunir(fleche([(48, 200), (48, 164)], 9, z0 + 3.1), fleche([(110, 240), (150, 240)], 6.5, h), fleche([(278, 117), (308, 117)], 6.5, h)), "rouge")
    Q = [pastille(t, x, y, c) for t, x, y, c in (("1", 14, 226, 5.05), ("2", 226, 218, 5.05), ("3", 206, 90, 5.05), ("4", 366, 208, 5.05), *[(str(i + 1), 18 + 218 * (i % 2), 42 - 24 * (i // 2), 5.05) for i in range(4)])]; add("pastilles", reunir(*[q[0] for q in Q]), "rouge"); add("numeros", reunir(*[q[1] for q in Q]), "encre_claire")
    add("texte", reunir(ecrit("PURGE SOUS PRESSION : une seule personne suffit", 18, 14, 274, 5.02, "g", 425), *[ecrit(t, 13, 32 + 218 * (i % 2), 37 - 24 * (i // 2), 5.02, "g", 186) for i, t in enumerate(("L'air pousse le liquide neuf", "Bouchon étanche sur le bocal", "Maître-cylindre, pédale libre", "Vis ouverte : l'air sort"))], ecrit("étrier", 13, 289, 132, 5.02), ecrit("liquide usé", 13, 400, 62, 5.02)), "encre"); return R
def panneau_station():
    X, Y, W, H = -160., -475., 545., 300.; R, add = cadre_p("station_climatisation", "Schéma : récupérer, faire le vide, charger", X, Y, W, H); T = []; w = W / 3
    boucle = lambda x: dif2(car(x + 40, x + 142, 196, 250, 8), car(x + 49, x + 133, 205, 241, 3))
    nom = (("1  RÉCUPÉRER", "bp"), ("2  FAIRE LE VIDE", "vide"), ("3  CHARGER", "liq")); BO = {}
    for i, (t, k) in enumerate(nom):
        x = i * w; T.append(ecrit(t, 17, x + 14, 271, 5.02, "g", w - 24)); T.append(ecrit("véhicule", 15, x + 91, 217, 5.02, "c", 76)); L = boucle(x)
        if i == 0: L += hu([(x + 62, 200), (x + 62, 52), (x + 62, 46), (x + 122, 46), (x + 122, 66)], 4)
        if i == 1: L += hu([(x + 91, 200), (x + 91, 122)], 4) + hu([(x + 116, 106), (x + 146, 106), (x + 146, 72)], 4)
        if i == 2: L += hu([(x + 91, 200), (x + 91, 136)], 4)
        BO[i] = L
    x1, x2, x3 = 0, w, 2 * w; bo = lambda x, y: f"translate([{x},{y}]){{offset(6)translate([-14,6])square([28,38]);translate([-5,48])square([10,8]);}}"
    fil = car(x1 + 46, x1 + 78, 138, 172, 4); com = ro(x1 + 62, 92, 19); pv = ro(x2 + 91, 106, 25)
    b1, b3 = bo(x1 + 122, 70), bo(x3 + 91, 72 + 8); ob = {0: fil + com + b1, 1: pv, 2: b3}
    for i, (t, k) in enumerate(nom): add("fluide_" + k, plat(dif2(BO[i], ob[i]), z0, 4), ("bleu_gaz", "air", "rouge_gaz")[i])
    tout = "".join(BO.values()); add("parois", plat(f"difference(){{offset(2.8)union(){{{tout}}}union(){{{tout}}}{''.join(ob.values())}translate([{x2 + 140},60])square([12,10]);}}", z0, 9), "tube_coupe")
    add("filtre", plat(fil, z0, 12), "laiton"); add("machines", plat(com + pv, z0, 12), "acier_noir"); add("bouteilles", plat(b1 + b3, z0, 12), "alu"); add("balance", plat(car(x3 + 52, x3 + 130, 66, 77.9, 2) + car(x3 + 60, x3 + 122, 58, 65.9), z0, 12), "jaune")
    y = z0 + 12.05; add("sigles", reunir(ecrit("C", 19, x1 + 62, 83, y), ecrit("P", 24, x2 + 91, 95, y)), "encre_claire"); add("kg", reunir(ecrit("kg", 17, x3 + 91, 94, y)), "encre")
    h = z0 + 4.1; add("fleches", reunir(fleche([(x1 + 62, 192), (x1 + 62, 178)], 6.5, h), fleche([(x1 + 78, 46), (x1 + 104, 46)], 6.5, h), fleche([(x2 + 91, 184), (x2 + 91, 152)], 6.5, h), fleche([(x2 + 146, 62), (x2 + 146, 44)], 8, 5.05), fleche([(x3 + 91, 146), (x3 + 91, 176)], 6.5, h)), "rouge")
    add("cloisons", reunir(*[rect(k * w - .8, k * w + .8, 14, 286, 5.02, .6) for k in (1, 2)]), "gris")
    T += [ecrit("filtre et", 13, x1 + 85, 172, 5.02, "g", 92), ecrit("séparateur", 13, x1 + 85, 157, 5.02, "g", 92), ecrit("bouteille", 13, x1 + 124, 133, 5.02), ecrit("C : compresseur", 13.5, x1 + 14, 16, 5.02, "g"), ecrit("P : pompe à vide", 13.5, x2 + 14, 16, 5.02, "g"), ecrit("air, eau", 13, x2 + 130, 36, 5.02, "d"), ecrit("masse de l'étiquette,", 13.5, x3 + 14, 34, 5.02, "g"), ecrit("pesée au gramme", 13.5, x3 + 14, 16, 5.02, "g")]
    add("texte", reunir(*T), "encre"); return R
def panneau_refracto():
    R, add = cadre_p("refractometre", "Schéma : ce que l'on voit dans l'oculaire", 405., -475., 230., 300.); cx, cy, r = 115., 149., 94.; yl = 152.; cer = ro(cx, cy, r)
    add("bleu", plat(f"intersection(){{{cer}{car(0, 230, yl, 300)}}}", z0, 1, 72), "bleu_champ"); add("clair", plat(f"intersection(){{{cer}{car(0, 230, 0, yl - .05)}}}", z0, 1, 72), "blanc"); add("tour", bouge(secteur([(r + .1, z0), (r + 5, z0), (r + 5, z0 + 5), (r + .1, z0 + 5)], n=72), (cx, cy, 0)), "acier_noir"); c = z0 + 1.05; N, B = [], []
    def ech(x, y0, y1, V, cote, titre):
        n = len(V) - 1; (B).append(ecrit(titre, 10, x, y1 + 9, c))
        for i, v in enumerate(V):
            y = y0 + (y1 - y0) * i / n; q = B if y > yl else N; q.append(rect(x - 6, x + 6, y - .6, y + .6, c)); q.append(ecrit(v, 11, x + (9 if cote > 0 else -9), y - 5.5, c, "g" if cote > 0 else "d"))
    ech(70, 86, 196, ("0", "-10", "-20", "-30", "-40"), -1, "gel °C"); ech(136, 86, 196, ("1,10", "1,15", "1,20", "1,25", "1,30"), 1, "batterie")
    add("grad_n", reunir(*N), "encre"); add("grad_b", reunir(*B), "encre_claire"); add("ligne", rect(cx - 21, cx - 5, yl - 1.2, yl + 1.2, c, .6), "rouge")
    add("texte", reunir(ecrit("LECTURE DANS L'OCULAIRE", 17, 14, 271, 5.02, "g", 202), ecrit("La limite bleu / clair", 13.5, cx, 26, 5.02), ecrit("donne la valeur : ici -24 °C", 13.5, cx, 9, 5.02, "c", 208)), "encre"); return R
def etabli():
    P, T = flacon(np.array([(-14, 1314, 994, 22, 0), (-12.5, 1320, 1000, 24, 0), (-1.5, 1320, 1000, 24, 0), (-.05, 1316, 996, 22, 0)], float), 8); return [("etabli", "plan", (np.c_[P[:, 1], -P[:, 0], P[:, 2]], T), "etabli", (0, 0, 0), None)]

ENS = [recup, bac, aspirateur, station, gaz, socle, purge, pression, raccords, fuite, cles, entonnoirs, seringue, frein, refracto, panneau_purge, panneau_station, panneau_refracto, etabli]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; S, G = {}, {}
    for f in ENS:
        k = f.__name__; F = f"{RC}/{k}.pkl"
        if not os.path.exists(F) or any(k.startswith(v) for v in voulu): t = time.time(); r = list(f()); pickle.dump(r, open(F, "wb")); print(f"{k}: {sum(len(x[2][1]) for x in r)} triangles, {time.time() - t:.0f} s", flush=True)
        (a, b), (a1, b1) = LIEU.get(k, ((0, 0), (0, 0)))
        for p, n, m, mat, e, l in pickle.load(open(F, "rb")):
            S[f"ofl_{k}_{n}"] = poser(m, a, b, 0); g = {"call": f"ofl_{k}_{n}();", "mat": mat[1:] if mat[0] == "@" else f"{TH}_{mat}", "explode": vers(e[0] + a1 - a, e[1] + b1 - b, e[2])}
            if l: g["label"] = l
            if n.startswith("g_"): g["variante"] = True
            if k == "cles" and p == "etabli": g["motorisations"] = ["essence", "diesel", "hybride"]        # pas de carter d'huile moteur sur un électrique
            G.setdefault(p, []).append(g)
    print("total", sum(len(m[1]) for m in S.values()), "triangles")
    open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write(f"// Fichier produit par outils/{TH}_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()))
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json"); d = json.load(open(J))
    for p in d["pieces"]: p["geo"] = G.pop(p["id"]); p["explode"] = [0, 0, 0]
    assert not G, G.keys(); open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
