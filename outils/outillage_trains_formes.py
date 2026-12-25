#!/usr/bin/env python3
"""Outils de freinage, de suspension et de roulement (vue « outillage_trains ») : écrit scad/outillage_trains_formes.scad et la géométrie du manifeste.

    COEURS=0,1 python3 outils/outillage_trains_formes.py            # postes du cache compris
    COEURS=0,1 python3 outils/outillage_trains_formes.py ressort    # refait les postes dont le nom commence ainsi

Chaque poste montre un outil en place sur la pièce du véhicule, translucide et à l'échelle 1. Code de couleur : orange = ce qui pousse ou tire,
bleu = ce qui prend appui. Pièces du véhicule : modules des vues freinage_avant, train_avant, jambe_avant, cardan et commande_frein, allégés.
Repère d'un poste : a à droite, b vers le fond, c vers le haut (mm), dessus de l'établi à c = 0."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module, compact
from outillage_outils import *
from outillage_levage_formes import ax, plein, anneau, bille, cx, cy, cz, pav, dif, rp, rr, xz, rond2
from suspension_ar_formes import vis as boulon, ecrou, filet
from filtres_outils import ressort as helicoidal
from freinage_formes import fuseau, plaque as tranche
ICI = os.path.dirname(os.path.abspath(__file__)); RC = os.path.expanduser("~/.cache/outillage_trains"); TH = "outillage_trains"; os.makedirs(RC, exist_ok=True)
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
def vehicule(vue, appel, err=.03, fn=24):
    """pièce d'une vue du véhicule, allégée (elle est montrée translucide)"""
    m = cad(f"include <{os.path.abspath(os.path.join(ICI, '..', 'scad', vue + '.scad'))}>\n{appel}", fn); n = len(m[1])
    m = compact(*alleger(*m, err, 40)); print(f"   {appel[-40:]} {n} -> {len(m[1])}", flush=True); return m
def long(P, a, b, c, r=.6, n=36, k=2): return ax(P, (a, b, c), X, r, n, k)                         # révolution d'axe a ; z du profil = a
def haut(P, a, b, c, r=.6, n=36, k=2): return ax(P, (a, b, c), Z, r, n, k)
def tige(r, z0, z1, pas=2.5): return filet(r, z0, z1, pas * 1.3, 18)
def cadran(r, grads, textes, angle, chiffre, zone=None, a0=0.):
    """cadran rond à plat : (fond, traits et chiffres, aiguille, zone colorée) ; angles en degrés, 0 en haut, sens horaire"""
    p = lambda d, q: (q * np.sin(np.radians(d)), q * np.cos(np.radians(d)))
    f = bague([(0, 0), (r, 0), (r, .6), (0, .6)], r=.1, n=48, k=1); T = [trait([p(d, r * (.80 if g else .87)), p(d, r * .95)], .55 if g else .3, .62) for d, g in grads]
    for d, s in textes: x, y = p(d, r * .62); T.append(ecrit(s, r * .2, x, y - r * .1, .62))
    T.append(ecrit(chiffre, r * .15, 0, -r * .46, .62)); i = reunir(feuille(np.array([p(angle + 180, r * .22), p(angle, r * .84)]), -.5, .5, 1.1, 1.5), bague([(0, .61), (r * .09, .61), (r * .09, 1.8), (0, 1.8)], r=.2, n=16, k=1))
    z = trait([p(d, r * .73) for d in np.linspace(*zone, 14)], r * .09, .62) if zone else None
    return f, reunir(*T), i, z
def face(M, o, pente=12.):
    """dresse un cadran posé à plat : il regarde le lecteur et un peu vers le plafond"""
    s, c = np.sin(np.radians(pente)), np.cos(np.radians(pente)); return base(M, o, (1, 0, 0), (0, s, c), (0, -c, s))
fa = lambda M, dy=0: base(M, (dy, 0, 174), (0, 0, -1), (1, 0, 0), (0, -1, 0))                        # frein avant : pont de l'étrier vers l'établi
def rl(M, y0, c0): return base(bouge(M, (0, -y0, 0)), (0, 0, c0), (0, -1, 0), (1, 0, 0), (0, 0, 1))      # axe de roue suivant a
def st(M, a0, c0): return base(bouge(M, (0, 0, -a0)), (0, 0, c0), (0, 1, 0), (0, 0, 1), (1, 0, 0))      # axe de jambe suivant a
O, B, AC, CH, NO, RG, CT, PV = "effort", "appui", "acier", "chrome", "noir", "etrier", "vehicule", "vehicule_acier"

# ================================================================ repousse-piston à vis sur l'étrier avant (axe du piston : c = 52)
def etrier():
    k = "repousse_piston_vis"; v = "vehicule"; S = 10.; R = []; e = "Étrier de frein"
    R.append((v, "corps", fa(vehicule("freinage_avant", "fa_etrier();", .6)), RG, (0, 0, 0), e))
    R.append((v, "piston", fa(vehicule("freinage_avant", "fa_piston();", .02), S), PV, (0, 0, 0), "Piston d'étrier / kit de réparation"))
    R.append((v, "soufflet", ax([(32.2, -41.8), (32.2, -37), (31, -31), (30, -34), (29, -26), (28, -30), (27.2, -23.4), (25.8, -24.2), (25.8, -25.8), (26.8, -25.4), (27.8, -33), (28.8, -29), (29.9, -37), (30.8, -34.4), (30.9, -41.8)], (0, 0, 52), X, .2, 56, 1), "caoutchouc", (0, 0, 0), "Piston d'étrier / kit de réparation"))
    R.append((v, "purge", fa(vehicule("freinage_avant", "fa_vis_purge();", .01)), AC, (0, 0, 0), "Vis de purge"))
    R.append((v, "plaquette", fa(vehicule("freinage_avant", "fa_plaquettes_support(-1);", .03), 9.25), PV, (0, 0, 80), "Ancienne plaquette, glissée entre l'outil et le piston"))
    pl = lambda z0, z1, w: base(cad(f"difference(){{linear_extrude({z1 - z0}){rr(40, w, 5)}translate([0,0,-1])for(s=[-1,1])translate([0,s*{w / 2 - 9},0])cylinder(r=3,h=20);}}"), (z0, 0, 52), (0, 0, 1), (0, -1, 0), X)
    R.append((k, "poussee", reunir(pl(-15.8, -9.8, 64), long([(8.1, -9.9), (13, -9.9), (13, 7), (8.1, 7)], 0, 0, 52, .8)), O, (-46, 0, 110), "Plateau de poussée, côté piston"))
    R.append((k, "vis", reunir(base(tige(8, -7, 11, 2.2), (0, 0, 52), Y, Z, X), long([(0, 21), (6, 21), (6, 23.4), (4, 25), (0, 25)], 0, 0, 52)), CH, (0, 0, 110), "Vis de poussée"))
    R.append((k, "moyeu", base(cad(f"difference(){{translate([0,0,10])cylinder(r=14.5,h=11);translate([0,0,15.5])rotate([90,0,0])cylinder(r=4.1,h=60,center=true);}}", 48), (0, 0, 52), (0, -1, 0), (0, 0, -1), X), NO, (0, 0, 110), "Vis de poussée"))
    R.append((k, "contre", reunir(pl(25.4, 31.4, 88), long([(6.1, 21.2), (11, 21.2), (11, 25.5), (6.1, 25.5)], 0, 0, 52, .5)), B, (46, 0, 110), "Plateau d'appui, sur les doigts de l'étrier"))
    R.append((k, "broche", haut([(0, 37.2), (3.4, 37.2), (4, 38), (4, 178), (6.5, 179), (6.5, 188), (0, 188)], 15.5, 0, 0, .8), AC, (0, 0, 165), "Broche de manœuvre"))
    return R
def recup():
    """vis de purge : axe b, bout du téton à a = -76, b = -57,6, c = 66 dans le repère de l'étrier"""
    k = "recuperation"; q = (-196., -44.); R = []
    R.append((k, "flacon", haut([(0, 0), (34, 0, 3), (34, 104, 9), (17, 116, 3), (17, 128), (15.4, 128), (15.4, 115, 3), (32.2, 103, 8), (32.2, 1.8, 2), (0, 1.8)], *q, 0, .8, 36, 3), "flacon", (-30, 0, 0), "Bocal de récupération gradué"))
    R.append((k, "liquide", haut(plein(32, 1.9, 42), *q, 0, .8, 40), "liquide", (-30, 0, 0), "Liquide de frein usagé"))
    R.append((k, "bouchon", haut([(3.3, 121), (20, 121), (20, 134), (3.3, 134)], *q, 0, 1, 36), NO, (-30, 0, 60), "Bouchon percé"))
    R.append((k, "graduations", reunir(*[bouge(secteur([(34.02, 16 + 14 * i), (34.4, 16 + 14 * i), (34.4, 17.2 + 14 * i), (34.02, 17.2 + 14 * i)], -110, -60 if i % 2 else -45, 10), (*q, 0)) for i in range(6)]), "encre", (-30, 0, 0), "Bocal de récupération gradué"))
    C = [(-76, -53.5, 66), (-76, -72, 66), (-82, -100, 78), (-112, -112, 128), (-164, -84, 172), (*q, 168), (*q, 134), (*q, 90), (*q, 14)]
    P, _ = courbe(C, 80); t = tube(P, 3.1, 10); R.append((k, "tuyau", sens(t), "tuyau", (0, -46, 0), "Tuyau transparent : on y voit les bulles"))
    R.append((k, "manchon", ax([(2.6, 0), (5.4, 0), (5.4, 11), (3.2, 14), (2.6, 14)], (-76, -52, 66), (0, -1, 0), .5, 24), NO, (0, -46, 0), "Embout de caoutchouc sur la vis de purge"))
    s = "difference(){union(){cylinder(r=9,h=5);hull(){translate([7,-3.6,.6])cube([1,7.2,3.8]);translate([66,-4.5,.6])cube([1,9,3.8]);}translate([74,0,0])cylinder(r=10,h=5);}translate([0,0,-1])rotate(30)cylinder(d=8.2/cos(30),h=9,$fn=6);translate([74,0,-1])cylinder(d=10.2/cos(30),h=9,$fn=6);}"
    d = np.array([-np.cos(.5), 0, np.sin(.5)]); R.append((k, "cle", base(cad(s), (-76, -44, 66), d, np.cross((0, -1, 0), d), (0, -1, 0)), CH, (0, -24, 0), "Clé de purge"))
    return R

# ================================================================ purgeur sous pression et réservoir de liquide de frein
def purge():
    k = "purgeur"; v = "vehicule"; R = []; m = vehicule("commande_frein", "cf_bocal();", .3); P = m[0]; h = P[P[:, 2] > 117]; n = (h.min(0) + h.max(0)) / 2; rn = np.ptp(h[:, 0]) / 2; print("   goulot", n.round(1), round(rn, 1))
    D = np.array([150 - n[0], -n[1], 40.]); zt = 118 + D[2]; b = bouge(m, D)
    R.append((v, "bocal", b, "flacon", (0, 0, 0), "Vase d'expansion, liquide de frein")); lo, hi = b[0].min(0), b[0].max(0); cm = lo[2] - 12; print("   bocal", lo.round(1), hi.round(1))
    R.append((v, "maitre", long([(0, lo[0] - 8), (17, lo[0] - 8, 3), (17, hi[0] + 4, 3), (0, hi[0] + 4)], 0, 0, cm, 1, 40), CT, (0, 0, 0), "Maître-cylindre de frein"))
    R.append((v, "pied", cad("".join(dif(pav(x - 7, x + 7, -30, 30, 0, cm - 2), cx(0, cm, 17.05, x - 9, x + 9)) for x in (lo[0] + 6, hi[0] - 12))), "etabli", (0, 0, 0), "Cales de l'établi"))
    c = lambda P, r=.8, n=48: haut(P, 150, 0, zt, r, n)
    R.append((k, "adaptateur", reunir(c([(rn + .9, -11), (rn + 5, -11), (rn + 5, 9, 3), (8, 9), (8, 16), (4.2, 16), (4.2, 4), (rn + .9, 4)]), c([(rn + 4.9, -8), (rn + 6.4, -7), (rn + 6.4, 3), (rn + 4.9, 4)])), O, (0, 0, 70), "Bouchon adaptateur, vissé sur le bocal"))
    R.append((k, "raccord", c([(4.3, 16.1), (7, 16.1), (7, 20), (5, 21), (5, 34), (3.4, 34), (3.4, 5), (4.1, 5), (4.1, 16.1)], .3, 28), "laiton", (0, 0, 70), "Raccord rapide"))
    q = (-70., 20.); t = lambda P, r=1., n=48, k=3: haut(P, *q, 0, r, n, k)
    R.append((k, "cuve", t([(0, 0), (58, 0), (62, 5), (62, 142, 26), (30, 172, 8), (30, 184), (27.5, 184), (27.5, 171, 8), (59.5, 141, 24), (59.5, 6, 3), (0, 2.5)], 2, 44, 3), "flacon", (0, 0, 0), "Cuve de liquide neuf"))
    R.append((k, "liquide", t(plein(59.3, 2.8, 104, 2.5), 1), "liquide", (0, 0, 0), "Liquide de frein neuf"))
    R.append((k, "tete", reunir(t([(30.1, 162), (35, 162), (35, 186), (14, 194), (14, 204), (5.2, 204), (5.2, 186), (30.1, 184.2)]), ax([(0, 0), (8, 0), (8, 12), (5, 13), (5, 26), (0, 26)], (q[0] + 30, q[1], 176), X, .6, 28), ax([(0, 0), (6, 0), (6, 10), (0, 10)], (q[0], q[1] - 31, 177), (0, -1, 0), .4, 24)), B, (0, 0, 66), "Tête : pompe, manomètre et soupape"))
    R.append((k, "pompe", reunir(t([(0, 60), (5, 60), (5, 236), (0, 236)], .5, 24), ax(plein(8, -48, 48, 3), (*q, 242), X, 1, 28, 3)), CH, (0, 0, 120), "Poignée de la pompe à main"))
    o = np.array([q[0], q[1] - 47.5, 177]); s = lambda P: face(bague(P, r=.6, n=48, k=2), o)
    R.append((k, "mano", s([(0, -9), (22, -9), (27, -5), (27, 3.4), (25, 3.4), (25, 0), (0, 0)]), NO, (0, -24, 66), "Manomètre"))
    g = lambda x: -130 + 260 * x / 4; f, tx, ai, zo = cadran(24.8, [(g(x / 2), x % 2 == 0) for x in range(9)], [(g(x), str(x)) for x in range(5)], g(1.7), "bar", (g(1.4), g(2.)))
    for nn, mm, ma in (("cadran", f, "blanc"), ("chiffres", tx, "encre"), ("aiguille", ai, O), ("zone", zo, "vert")): R.append((k, "mano_" + nn, face(mm, o, 12), ma, (0, -24, 66), "Manomètre"))
    a0 = np.array([q[0] + 56, q[1], 176]); P, _ = courbe([a0 - (4, 0, 0), a0 + (14, 0, 0), a0 + (60, -4, 40), (112, 0, zt + 88), (147, 0, zt + 78), (150, 0, zt + 48), (150, 0, zt + 23)], 60); R.append((k, "flexible", sens(tube(P, 4.6, 12)), "tuyau_liquide", (0, 0, 70), "Flexible sous pression"))
    R.append((k, "manchons", reunir(ax([(4.7, 0), (7.2, 0), (7.2, 16), (4.7, 16)], a0 - (4, 0, 0), X, .6, 24), c([(5.1, 21.4), (7.4, 21.4), (7.4, 38), (5.1, 38)], .5, 24)), "laiton", (0, 0, 70), "Flexible sous pression"))
    return R

# ================================================================ étrier arrière à frein de stationnement mécanique, repousse-piston à rotation (axe : c = 50)
def rotation():
    k = "repousse_piston_rotation"; v = "vehicule"; C = 50.; R = []; w = 13.5
    def corps(p):
        a, b, c = p.T; r = np.hypot(b, c - C); az = np.abs(b)
        d = arrondi2(r - 27, np.abs(a + 50) - 22, 5); d = uni(8, d, boite(p, (-54, -38, .05), (-34, 38, 42), 5)); d = uni(7, d, boite(p, (-54, -38, .05), (45, 38, 15), 5)); d = uni(8, d, boite(p, (32, -36, .05), (45, 36, 66), 4.5))
        d = uni(6, d, tranche(fuseau(az, c, (22, 36), (60, 34), 12, 9.5), a, -58, -48, 2.5)); d = uni(5, d, cyl(p, 0, (0, C), 15, -88, -68, 3)); d = uni(4, d, cyl(p, 2, (-62, -20), 6.5, 60, 82, 1))
        d = np.maximum(d, 32 - np.where((a > -20) & (c > 16), a, 1e3)); d = oter(2, d, np.maximum(np.maximum(az - w, 34 - c), 20 - a), np.maximum(np.maximum(az - 13, np.abs(a - 2) - 20), c - 30))
        return oter(0, d, cyl(p, 0, (0, C), 19.1, -64, 20), cyl(p, 0, (0, C), 7, -100, -60), cyl(np.c_[a, az, c], 0, (60, 34), 4.6, -70, -40), cyl(p, 2, (-62, -20), 2.6, 60, 90))
    R.append((v, "corps", mouler(corps, (-90, -70, -.5), (46, 70, 84), 1.9, .07, 40), CT, (0, 0, 0), "Étrier de frein"))
    s = "difference(){union(){cylinder(r=19,h=40);}translate([0,0,-1])cylinder(r=12,h=31);translate([0,0,37])for(a=[45,135])rotate(a)translate([-20,-2.6,0])cube([40,5.2,9]);translate([0,0,34])cylinder(r=5,h=9);difference(){translate([0,0,34])cylinder(r=30,h=2.4);cylinder(r=17.6,h=60);}}"
    R.append((v, "piston", base(cad(s, 56), (-54, 0, C), Y, Z, X), PV, (0, 0, 0), "Piston d'étrier / kit de réparation"))
    lv = reunir(base(cad(f"linear_extrude(5)difference(){{hull(){{circle(11);translate([44,0])circle(6.5);}}translate([44,0])circle(3);}}"), (-94, 0, C), (0, .45, .893), (0, -.893, .45), X), long([(0, -96), (8.5, -96), (8.5, -94.1), (6.8, -94), (6.8, -62), (0, -62)], 0, 0, C))
    R.append((v, "levier", lv, PV, (0, 0, 0), "Levier du frein de stationnement"))
    ad = lambda r, n, rp, nom=None: cad(f"difference(){{union(){{cylinder(r={r},h=7);for(i=[0:{n - 1}])rotate(45+i*{360 / n})translate([{rp},0,-2.7])cylinder(r=2.1,h=4);}}translate([-4.9,-4.9,3])cube([9.8,9.8,9]);translate([0,0,6.3])difference(){{cylinder(r={r}-2,h=2);translate([0,0,-1])cylinder(r={r}-3,h=4);}}}}", 28)
    R.append((k, "embout", base(ad(17, 2, 11), (-13.9, 0, C), Y, Z, X), O, (28, 0, 130), "Embout à ergots, entraîne le piston"))
    R.append((k, "broche", reunir(base(cad("translate([-4.7,-4.7,-10.6])cube([9.4,9.4,7]);", 8), (0, 0, C), Y, Z, X), base(tige(8.6, -3.8, 97, 2.5), (0, 0, C), Y, Z, X), long(plein(12, 96.8, 114), 0, 0, C, .8)), CH, (92, 0, 130), "Broche filetée : pousse et tourne en même temps"))
    R.append((k, "poignee", ax([(0, -66), (4.5, -66), (6, -64), (6, -56), (4.4, -55), (4.4, 55), (6, 56), (6, 64), (4.5, 66), (0, 66)], (105, 0, C), (0, .8, .6), .8, 24), AC, (92, 0, 130), "Poignée en T"))
    f = f"difference(){{linear_extrude(6)difference(){{translate([-33,-21])offset(4)translate([4,4])square([58,39]);circle(8.7);}}}}difference(){{translate([0,0,-9])cylinder(r=14,h=9.1);translate([0,0,-10])cylinder(r=8.7,h=20);}}"
    R.append((k, "appui", base(cad(f, 44), (25.8, 0, C), Y, Z, X), B, (60, 0, 130), "Platine d'appui taraudée, sur les doigts de l'étrier"))
    J = [(18, 4, 12), (15, 2, 9), (20, 3, 14), (16.5, 2, 12.5), (21, 2, 16)]; q = [(170, -38), (170, 4), (216, -38), (216, 6), (170, 46)]
    R.append((k, "coffret", cad(f"difference(){{translate([140,-66,0])linear_extrude(12)offset(6)translate([6,6])square([108,136]);" + "".join(f"translate([{a},{b},5])cylinder(r={j[0] + .5},h=20);" for j, (a, b) in zip(J, q)) + cx(76, 14, 9.2, 144, 256) + "}", 40), NO, (0, 0, 0), "Coffret d'embouts"))
    R.append((k, "embouts", reunir(*[bouge(ad(*j), (a, b, 7.75)) for j, (a, b) in zip(J, q)]), O, (0, 0, 46), "Embouts à 2, 3 ou 4 ergots, selon le piston"))
    R.append((k, "broche_g", reunir(base(tige(8.6, 148, 236, 2.5), (0, 76, 14), Y, Z, X), base(cad("translate([-4.7,-4.7,146])cube([9.4,9.4,4]);", 8), (0, 76, 14), Y, Z, X), long(plein(8.6, 235.8, 246), 0, 76, 14)), CH, (0, 0, 46), "Broche à filet inverse"))
    R.append((k, "bague_g", long(anneau(8.7, 9.1, 238, 243), 0, 76, 14, .1), O, (0, 0, 46), "Broche à filet inverse"))
    return R
def electrique():
    """deux coupes de principe d'un étrier à frein de stationnement électrique : écrou de broche avancé, puis reculé"""
    R = []; k = "repousse_piston_rotation"; C = 38.
    for i, (pi, ec, no) in enumerate(((56, 36, "Écrou avancé : ne pas pousser"), (45, 10, "Écrou reculé au diagnostic : piston libre"))):
        a = i * 128.; h = lambda P, n=28, r=.5: bouge(suivant(secteur(lisse(P, r), -90, 90, n), (0, 0, C), X), (a, 0, 0))
        R.append((k, f"c{i}_corps", h([(6.4, 0), (27, 0), (27, 52), (19.2, 52), (19.2, 8), (6.4, 8)]), RGC, (0, 0, 0), "Coupe de principe : étrier"))
        R.append((k, f"c{i}_piston", h([(13, pi - 36), (19, pi - 36), (19, pi), (0, pi), (0, pi - 6), (13, pi - 6)]), "coupe", (0, 0, 0), "Coupe de principe : piston"))
        R.append((k, f"c{i}_ecrou", h([(5.1, ec), (12.6, ec), (12.6, ec + 13.8), (5.1, ec + 13.8)]), "interdit" if not i else "vert", (0, 0, 0), no))
        R.append((k, f"c{i}_broche", h([(0, -8)] + [p for z in np.arange(-8, 47 if not i else 38, 2.) for p in ((5, z), (4.2, z + 1))] + [(0, 47 if not i else 38)], 20, 0), CH, (0, 0, 0), "Coupe de principe : broche"))
        R.append((k, f"c{i}_moteur", bouge(cad(f"translate([-52,0.2,{C - 25}])rotate([0,0,0])cube([43.8,24,50]);"), (a, 0, 0)), NO, (0, 0, 0), "Coupe de principe : moteur et réducteur"))
        R.append((k, f"c{i}_pied", bouge(cad(pav(4, 48, .3, 26, 0, C - 26.6) + pav(4, 48, 14, 26, C - 27, C - 18)), (a, 0, 0)), "etabli", (0, 0, 0), None))
    return [(p, n, (m[0] * 1.25, m[1]), *q) for p, n, m, *q in R]
def lisse(P, r):
    from filtres_outils import lisser
    return lisser(P, r, 2) if r else P
RGC = "coupe_corps"

# ================================================================ compresseur de ressort sur une jambe de force couchée (axe : c = 104)
ZB, ZH, RS, RF, NT = 158., 444., 70., 6., 6
def cote(tau): k = np.clip((tau - .8) / (NT - 1.6), 0, 1); return ZB + RF + (ZH - ZB - 2 * RF) * (k * .94 + .06 * tau / NT)
def ressort():
    k = "compresseur_ressort"; v = "vehicule"; C = 104.; R = []; A0 = 200.; loc = "rotate([-JA_KPI,0,0])translate(-JA_S0)"; g = lambda M: st(M, A0, C); q = lambda c, e=.03: g(vehicule("jambe_avant", loc + c, e))
    R += [(v, "amortisseur", q("ja_amortisseur_corps();", 1.), CT, (0, 0, 0), "Amortisseur"), (v, "tige", q("ja_tige();"), PV, (0, 0, 0), "Amortisseur"), (v, "coupelle", q("{ja_coupelle_haute();ja_assise_haute();}", 1.2), CT, (0, 0, 0), "Coupelle de ressort"),
          (v, "platine", q("{ja_coupelle_metal();}", 1.2), CT, (0, 0, 0), "Coupelle d'amortisseur"), (v, "butee_haute", g(bague([(37.4, 494.9), (52.6, 494.9), (52.6, 506.9), (37.4, 506.9)], r=.6, n=48, k=2)), PV, (0, 0, 0), "Roulement de coupelle d'amortisseur"), (v, "caoutchouc", q("{ja_coupelle_caoutchouc();}", .1), "caoutchouc", (0, 0, 0), "Coupelle d'amortisseur"), (v, "ecrou", q("ja_ecrou_tige();", .01), AC, (0, 0, 0), "Écrou de coupelle d'amortisseur : à ne desserrer que ressort comprimé")]
    s = helicoidal(RS, RF, ZB, ZH, NT, 24, 8); s = tourner(s, -90); R.append((v, "ressort", g(s), "ressort", (0, 0, 0), "Ressort de suspension"))
    R.append((v, "cales", cad("".join(dif(pav(x - 11, x + 11, -46, 46, 0, z), cx(0, C, r, x - 12, x + 12)) for x, r, z in ((80 - A0, 25.05, 96), (507.5 - A0 + 10, 38.45, 82))), 60), "etabli", (0, 0, 0), "Cales de l'établi"))
    pente = (cote(3.5) - cote(2.5)) / (2 * np.pi * RS)
    def machoire(sg):
        """griffe : manchon sur la vis (r = 100), berceau sous le fil, lèvre intérieure ; sg = 1 : pousse le fil vers +z"""
        def f(p):
            r, t, z = p.T; zz = (z - pente * t) * sg; z = z * sg; rw = np.sqrt(RS ** 2 - np.clip(t, -50, 50) ** 2)
            d = arrondi2(np.hypot(r - 100, t) - 15.5, np.abs(z + 4) - 24, 2); e = arrondi2(arrondi2(np.abs(r - 78) - 24.5, np.abs(t) - 25, 5), np.abs(z - 0) - 15, 3); d = uni(6, d, e)
            fil = np.where(zz < 0, np.hypot(r - rw, zz), np.abs(r - rw)) - RF - .12; d = oter(0, d, fil); d = oter(2, d, np.maximum(np.abs(t) - 8, r - 84))
            d = np.maximum(d, 53.6 - r); return oter(0, d, np.hypot(r - 100, t) - 8.15, np.maximum(np.minimum(np.hypot(t - 16.5, z - 9.6 - pente * 16.5 * sg), np.hypot(t + 16.5, z - 9.6 + pente * 16.5 * sg)) - 2.1, r - 86))
        return mouler(f, (53, -26, -30), (116.5, 26, 30), 1.7, .035, 30)
    MB, MH = machoire(1), machoire(-1)
    for n, phi, t0, ex in (("av", 180., 1.75, (0, -95, 55)), ("ar", 0., 1.25, (0, 40, 150))):
        u = (np.cos(np.radians(phi)), np.sin(np.radians(phi)), 0); vv = (-u[1], u[0], 0); W = lambda M, z: g(base(M, (0, 0, z), u, vv, Z)); b, h = cote(t0), cote(t0 + 3)
        R.append((k, n + "_bas", W(MB, b), O, (ex[0] - 40, *ex[1:]), "Griffe taraudée")); R.append((k, n + "_haut", W(MH, h), O, (ex[0] + 40, *ex[1:]), "Griffe lisse"))
        gp = lambda z, s: [ax([(0, 52), (2, 52), (2, 84), (0, 84)], np.array([0, 0, z]) + np.array([0, t, s * 9.6 + pente * t]) @ np.array([u, vv, Z]), u, .3, 14, 1) for t in (-16.5, 16.5)]
        R.append((k, n + "_goupilles", g(reunir(*gp(b, 1), *gp(h, -1))), CH, tuple(np.array(ex) * 1.25), "Goupilles de sécurité, ferment la griffe sur la spire"))
        vi = reunir(filet(8, b - 62, h + 21, 4, 16), bague(plein(12.5, h + 25.2, h + 29), r=.5, n=36, k=2), bouge(six(24, 0, 17), (0, 0, h + 28.9)), bague(plein(8, h + 20.8, h + 25.3, .1), r=.1, n=24, k=1))
        R.append((k, n + "_vis", W(bouge(vi, (100, 0, 0)), 0), CH, (ex[0] + 130, *ex[1:]), "Vis de compression : clé à main, jamais de clé à chocs"))
        R.append((k, n + "_butee", W(bouge(bague(anneau(8.2, 14, h + 20.1, h + 25.1), r=.6, n=36, k=2), (100, 0, 0)), 0), B, (ex[0] + 90, *ex[1:]), "Rondelle de butée graissée"))
        R.append((k, n + "_ecrou", W(bouge(bague(anneau(8.15, 13, b - 38, b - 28.1), r=.8, n=6, k=1), (100, 0, 0)), 0), B, (ex[0] - 70, *ex[1:]), "Écrou de sûreté"))
    return R

# ================================================================ extracteur de rotule à levier sur un levier de direction (axe de la queue : a = 0)
def rotule():
    k = "extracteur_rotule"; v = "vehicule"; R = []
    def bras(p):
        a, b, c = p.T; d = cyl(p, 2, (0, 0), 20, 58, 80, 2.5); d = uni(8, d, tranche(fuseau(a, b, (10, 0), (118, 0), 15, 12), c, 60, 78, 4)); return np.maximum(d, 8.9 - (c - 58) * .06 - np.hypot(a, b))
    R.append((v, "bras", mouler(bras, (-22, -22, 56), (134, 22, 82), 1.7, .05, 40), CT, (0, 0, 0), "Levier de direction du pivot"))
    R.append((v, "pied", cad(pav(100, 138, -26, 26, 0, 12) + pav(108, 130, -14, 14, 11, 59.9), 24), "etabli", (0, 0, 0), "Cales de l'établi"))
    t = lambda P, r=.6, n=40: haut(P, 0, 0, 0, r, n)
    R.append((v, "boitier", reunir(t([(0, 4), (15, 4), (19, 9), (19, 36), (16, 40), (0, 40)], 1.5), suivant(bague([(0, 14), (9, 14), (9, 74), (0, 74)], r=1, n=28), (0, 0, 20), (0, 1, 0))), CT, (0, 0, 0), "Rotule de direction"))
    R.append((v, "queue", reunir(t([(0, 39), (8.8, 39), (8.8, 58), (7.6, 79), (0, 79)], .3), bouge(filet(6, 78, 101, 1.5), (0, 0, 0))), PV, (0, 0, 0), "Rotule de direction : queue conique"))
    R.append((v, "soufflet", t([(16.2, 40), (18, 40), (19, 43), (16, 46), (11, 47.5), (10.2, 50), (10.2, 57.8), (8.9, 57.8), (8.9, 48), (15, 44)], .5), "caoutchouc", (0, 0, 0), "Rotule de direction : soufflet"))
    R.append((v, "ecrou", bouge(ecrou(12, 18, 9.5), (0, 0, 88.5)), AC, (0, 0, 0), "Écrou de rotule, dévissé de quelques tours et laissé en place"))
    # demi-outil inférieur : fourche entre soufflet et levier ; supérieur : bec sur la queue
    F = f"difference(){{intersection(){{{xz(rp([(27, 57.9), (27, 52.5), (4, 50.5), (-22, 46), (-48, 32), (-122, 32), (-126, 40), (-122, 50), (-60, 55), (-30, 57.9)], 1.5), -30, 30)}linear_extrude(200)union(){{offset(3)translate([-20,-20])square([45,40]);translate([-130,-13])square([115,26]);}}}}" + "translate([0,0,-1])linear_extrude(99)hull(){circle(11);translate([40,0])circle(11);}" + cy(-52, 43, 5.1, -40, 40) + "translate([-112,0,46])cylinder(r1=3,r2=7,h=4.1);}"
    U = f"difference(){{{xz(rp([(11, 110), (8, 124), (-20, 136), (-52, 138), (-112, 130), (-127, 122), (-127, 106), (-112, 100), (-56, 104), (-22, 112)], 2), -13, 13)}{cy(-52, 120, 5.1, -40, 40)}{cz(-112, 0, 8.1, 60, 200)}}}" + cz(0, 0, 6.5, 101.1, 116)
    R.append((k, "fourche", cad(F, 40), B, (-85, 0, 0), "Fourche, glissée sous le levier")); R.append((k, "bec", cad(U, 40), O, (-85, 0, 62), "Bec : pousse la queue de rotule hors du cône"))
    fl = xz(f"difference(){{hull(){{{rond2(-52, 43, 11)}{rond2(-52, 120, 11)}}}{rond2(-52, 43, 5.1)}{rond2(-52, 120, 5.1)}}}", 0, 6); R.append((k, "flasques", reunir(bouge(cad(fl, 36), (0, 13.2, 0)), bouge(cad(fl, 36), (0, -19.2, 0))), AC, (-85, -60, 30), "Biellettes : point d'appui du levier"))
    R.append((k, "axes", reunir(*[ax([(0, -23), (8, -23), (8, -19.4), (5, -19.3), (5, 19.3), (8, 19.4), (8, 23), (0, 23)], (-52, 0, c), Y, .5, 28) for c in (43, 120)]), CH, (-85, -105, 30), "Biellettes : point d'appui du levier"))
    R.append((k, "vis", haut([(0, 46.4), (2.4, 46.4), (5.6, 50), (5.6, 57)] + [p for z in np.arange(57, 166, 3.2) for p in ((8, z + .9), (6.6, z + 2.5))] + [(7, 170), (0, 170)], -112, 0, 0, .1, 18, 1), CH, (-85, 0, 122), "Vis de poussée graissée")); R.append((k, "tete", bouge(six(19, 0, 16), (-112, 0, 169.9)), CH, (-85, 0, 122), "Vis de poussée graissée"))
    return R

# ================================================================ extracteur de roulement : cloche, mandrin et tige filetée (axe : c = 150, a = 0 au centre du roulement)
def roulement():
    k = "extracteur_roulement"; v = "vehicule"; C = 150.; Y0 = 700.4; R = []; g = lambda M: base(bouge(M, (0, -Y0, -316)), (0, 0, C), (0, -1, 0), (1, 0, 0), (0, 0, 1)); l = lambda P, r=.8, n=56: long(P, 0, 0, C, r, n)
    R.append((v, "pivot", g(vehicule("train_avant", "ta_m_pivot_leger();", .4)), CT, (0, 0, 0), "Fusée d'essieu")); dep = -6.
    R.append((v, "roulement", bouge(g(vehicule("train_avant", "{ta_roulement_bagues();ta_roulement_joints();}", .08)), (dep, 0, 0)), "roulement", (-40, 0, 0), "Kit de roulement de roue"))
    R.append((v, "pied", cad(pav(-60, 20, -34, 34, 0, C - 316 + 181.7) + pav(-46, -6, -34, -30, 10, 30) + pav(-46, -6, 30, 34, 10, 30), 24), "etabli", (0, 0, 0), "Cales de l'établi"))
    ai = 648.6 - Y0                                  # face intérieure de la fusée, autour de l'alésage
    R.append((k, "cloche", l([(45.6, ai - 58), (51.5, ai - 58), (51.5, ai - .1), (45.6, ai - .1)]), B, (-75, 0, 0), "Cloche : appui sur le pivot, autour du roulement"))
    R.append((k, "couvercle", l([(10.4, ai - 70), (20, ai - 70), (24, ai - 66), (54, ai - 66), (55, ai - 64), (55, ai - 52), (51.7, ai - 52), (51.7, ai - 58.1), (45.4, ai - 58.1), (45.4, ai - 54), (10.4, ai - 54)]), B, (-100, 0, 0), "Couvercle de cloche"))
    R.append((k, "butee", l([(10.3, ai - 82), (22, ai - 82), (22, ai - 70.1), (10.3, ai - 70.1)]), AC, (-125, 0, 0), "Butée à billes")); m1 = 20.35 + dep
    R.append((k, "mandrin", l([(10.4, m1), (28.4, m1), (30, m1 + .1), (39, m1 + .1), (39, m1 + 17), (28, m1 + 20), (28, m1 + 34), (10.4, m1 + 34)]), O, (45, 0, 0), "Mandrin : pousse le roulement dans la cloche"))
    R.append((k, "tige", reunir(base(tige(10, ai - 82.2, 84, 2.5), (0, 0, C), Y, Z, X), base(bouge(six(30, 0, 20), (0, 0, 0)), (ai - 82.1, 0, C), Y, (0, 0, -1), (-1, 0, 0))), CH, (-165, 0, 0), "Tige filetée"))
    R.append((k, "ecrou", reunir(base(bague(anneau(10.05, 21, 0, 5), r=.6, n=40, k=2), (m1 + 34.1, 0, C), Y, Z, X), base(six(30, 0, 34, rb=10.05, bas=True), (m1 + 39, 0, C), Y, Z, X)), O, (85, 0, 0), "Écrou long : on visse, le roulement sort"))
    return R

# ================================================================ moyeu : masse à inertie, puis vis de poussée ; axe : c = 78, a = 0 au bout intérieur du moyeu
def plateau(R, k, C, ex, lab, a1=118.):
    """plateau à cinq rainures tenu par les goujons du moyeu ; a1 : face intérieure"""
    pl = f"difference(){{union(){{cylinder(r=72,h=14);translate([0,0,-8])cylinder(r=22,h=32);}}translate([0,0,-20])cylinder(r=10.2,h=80);for(i=[0:4])rotate(i*72+18)translate([0,0,-1])linear_extrude(30)hull(){{translate([46,0])circle(6.4);translate([62,0])circle(6.4);}}}}"
    R.append((k, "plateau", base(cad(pl, 56), (a1, 0, C), (0, 1, 0), (0, 0, 1), X), O, (ex, 0, 0), lab)); G = []; N = []
    for i in range(5):
        t = np.radians(i * 72 + 18); o = (0, 54 * np.cos(t), C + 54 * np.sin(t)); G.append(base(reunir(six(17, 68.2, a1 - .1, rb=6.1, bas=True), filet(6, a1 - 1, a1 + 30, 4, 12)), o, Y, Z, X)); N.append(base(reunir(bague(anneau(6.05, 12, 0, 3), r=.4, n=26, k=1), six(18, 2.9, 12, rb=6.05)), (a1 + 14.1, *o[1:]), Y, Z, X))
    R.append((k, "colonnettes", reunir(*G), AC, (ex * .55, 0, 0), "Colonnettes vissées sur les goujons du moyeu")); R.append((k, "ecrous", reunir(*N), CH, (ex + 30, 0, 0), "Écrous du plateau"))
def moyeu_(R, nom, C):
    m = vehicule("train_avant", "$leger=true;ta_moyeu_corps();ta_moyeu_goujons();", .3); m = base(bouge(m, (0, -682, -316)), (0, 0, C), (0, -1, 0), (1, 0, 0), (0, 0, 1)); m = (m[0] * [1, -1, 1], m[1][:, ::-1]); R.append(("vehicule", nom, m, CT, (0, 0, 0), "Moyeu de roue")); return m
def masse():
    k = "masse_inertie"; C = 78.; R = []; moyeu_(R, "moyeu", C); L = lambda P, r=1., n=40, q=3: long(P, 0, 0, C, r, n, q)
    R.append(("vehicule", "bague", long([(22.65, -1.8), (28.2, -1.8), (28.2, 38.7), (22.65, 38.7)], 0, 0, C, .6, 60), "roulement", (0, 0, 0), "Kit de roulement de roue"))
    R.append(("vehicule", "bridage", cad(dif(pav(-1, 33, -48, 48, 0, C + 4), cx(0, C, 28.25, -9, 60)) + pav(-1, 33, 34, 48, C, C + 34) + pav(-1, 33, -48, -34, C, C + 34) + dif(pav(-1, 33, -48, 48, C + 28.3, C + 40)), 56), "etabli", (0, 0, 0), "Bridage du porte-fusée"))
    plateau(R, k, C, 45, "Plateau à rainures, 4 ou 5 fixations")
    R.append((k, "tige", L([(0, 106), (8, 106), (8, 108)] + [p for z in np.arange(108, 142, 2.4) for p in ((10, z + .7), (8.8, z + 1.9))] + [(9, 143), (9, 452), (0, 452)], .1, 26, 1), CH, (100, 0, 0), "Tige de guidage"))
    R.append((k, "masse", L([(9.3, 262), (22, 262), (27, 267), (27, 276), (23.5, 282), (23.5, 340), (27, 346), (27, 355), (22, 360), (9.3, 360)], 2), O, (100, 0, 0), "Masse coulissante : on la lance vers la butée"))
    R.append((k, "butee", L([(9.1, 420), (20, 420), (20, 436), (9.1, 436)]), B, (100, 0, 0), "Butée : reçoit le choc")); R.append((k, "poignee", L([(9.1, 436.2), (13, 436.2)] + [p for i in range(5) for p in ((16.5, 445 + 14 * i), (14.4, 452 + 14 * i))] + [(15, 512), (0, 514), (0, 452.1), (9.1, 452.1)], 1.2, 32), "poignee", (100, 0, 0), "Poignée")); return R
def cardan():
    k = "pousse_cardan"; C = 78.; R = []; moyeu_(R, "moyeu", C); s = -682 - 5.2; g = lambda M: rl(M, -s, C)
    R.append(("vehicule", "bol", g(reunir(vehicule("cardan", "car_bol_roue();", .6), vehicule("cardan", "car_bol_fusee();", .4))), "vehicule_sombre", (0, 0, 0), "Joint homocinétique côté roue"))
    R.append(("vehicule", "arbre", long(plein(12.2, -128, -64), 0, 0, C, .8), CT, (0, 0, 0), "Arbre de transmission"))
    R.append(("vehicule", "pieds", cad(dif(pav(-120, -98, -26, 26, 0, C), cx(0, C, 12.25, -160, -90)) + dif(pav(2, 32, -40, 40, 0, C - 4), cx(0, C, 22.55, -9, 60)), 48), "etabli", (0, 0, 0), "Cales de l'établi")); plateau(R, k, C, 45, "Plateau à rainures : appui sur les goujons du moyeu"); R[-3] = (k, "plateau", R[-3][2], B, *R[-3][4:])
    t = 767.4 + s; R.append((k, "vis", long([(0, t + .1), (4, t + .1), (7, t + 6), (7.6, t + 9)] + [p for z in np.arange(t + 9, 203, 3.4) for p in ((10, z + 1), (8.4, z + 2.7))] + [(9, 206), (0, 206)], 0, 0, C, .1, 20, 1), O, (105, 0, 0), "Vis de poussée : chasse l'embout cannelé hors du moyeu")); R.append((k, "tete", base(six(24, 0, 18), (205.5, 0, C), Y, Z, X), O, (105, 0, 0), "Vis de poussée : chasse l'embout cannelé hors du moyeu")); return R

# ================================================================ arrache-joint homocinétique (axe : c = 82, a = 0 au centre du joint)
def joint():
    k = "arrache_joint"; C = 82.; R = []; g = lambda M: rl(M, 640, C)
    R.append(("vehicule", "bol", g(reunir(vehicule("cardan", "car_bol_roue();", .6), vehicule("cardan", "car_bol_fusee();", .4))), "vehicule_sombre", (0, 0, 0), "Joint homocinétique côté roue"))
    R.append(("vehicule", "arbre", long([(0, -196), (12.2, -196), (12.2, -124), (13.1, -122.5), (13.1, -120), (12.4, -119), (12.4, -111), (13.1, -110), (13.1, -107.5), (12.2, -106), (12.2, 14), (0, 14)], 0, 0, C, .2, 40), CT, (0, 0, 0), "Arbre de transmission"))
    R.append(("vehicule", "pied", cad(dif(pav(-190, -166, -26, 26, 0, C), cx(0, C, 12.25, -230, -100)), 48), "etabli", (0, 0, 0), "Cales de l'établi"))
    q = [(99, 17), (99, 27), (78, 56), (-150, 64), (-150, 52), (72, 48.5), (84, 27), (84, 17)]
    f = f"difference(){{union(){{translate([84,0,0])rotate([0,90,0])cylinder(r=26,h=17);for(s=[0,1])mirror([0,0,s])intersection(){{{xz(rp(q, 1.2), -12, 12)}translate([-200,-12,0])cube([400,24,90]);}}}}translate([80,0,0])rotate([0,90,0])cylinder(r=14.6,h=60);for(x=[-138:23:48],s=[-1,1])translate([x,0,s*58])cylinder(r=5.2,h=40,center=true);}}"
    R.append((k, "etrier", bouge(cad(f, 28), (0, 0, C)), B, (80, 0, 0), "Étrier : tire sur l'arbre par la bride"))
    # brides : deux mors de part et d'autre de l'arbre, dans la gorge du soufflet, goujons dans les trous de l'étrier (a = -115)
    M = base(cad(f"difference(){{translate([-3.7,12.2,-47.5])cube([7.4,15,95]);rotate([0,90,0])cylinder(r=12.45,h=40,center=true);for(z=[-30,30])translate([0,0,z])rotate([-90,0,0])cylinder(r=3.1,h=60);}}difference(){{translate([-3.7,.4,-47.5])cube([7.4,12,95]);rotate([0,90,0])cylinder(r=12.45,h=40,center=true);for(z=[-30,30])translate([0,0,z])rotate([-90,0,0])cylinder(r=3.1,h=60);}}", 48), (-115.2, 0, C), X, Y, Z)
    R.append((k, "mors_ar", M, O, (-50, 60, 60), "Mors, serré dans la gorge de l'arbre")); R.append((k, "mors_av", (M[0] * [1, -1, 1], M[1][:, ::-1]), O, (-50, -60, 0), "Mors, serré dans la gorge de l'arbre"))
    R.append((k, "vis", reunir(*[ax([(0, -36), (5.5, -36), (5.5, -27.4), (3, -27.3), (3, 27.3), (5.5, 27.4), (5.5, 33), (0, 33)], (-115.2, 0, C + z), Y, .4, 24) for z in (-30, 30)]), CH, (-50, -120, 0), "Vis des mors"))
    g = [(0, 47.6), (5, 47.6), (5, 70), (8, 70.1), (8, 75), (0, 75)]
    for n, t, ex in (("haut", g, (-50, 60, 105)), ("bas", [(q, -z) for q, z in g][::-1], (-50, -60, -5))): R.append((k, "goupille_" + n, haut(t, -115, 0, C, .4, 28), CH, ex, "Broches d'arrêt des mors"))
    R.append((k, "ecrou", base(ecrou(22, 32, 16, 21), (101.1, 0, C), Y, Z, X), O, (125, 0, 0), "Écrou de transmission : on le serre, le joint sort")); return R

# ================================================================ comparateur : disque dressé sur son moyeu (axe : c = 165), touche à 12 mm du bord
def comparateur():
    k = "comparateur"; v = "vehicule"; C = 165.; R = []; d = lambda M: base(M, (0, 0, C), (0, -1, 0), (1, 0, 0), (0, 0, 1))
    R += [(v, "disque", d(vehicule("freinage_avant", "fa_disque();", 1.5)), CT, (0, 0, 0), "Disque de frein"), (v, "pistes", d(vehicule("freinage_avant", "fa_disque_pistes();", .8)), "piste", (0, 0, 0), "Disque de frein"), (v, "moyeu", d(vehicule("freinage_avant", "fa_moyeu();", .2)), CT, (0, 0, 0), "Moyeu de roue")]
    R.append((v, "pied", cad(dif(pav(-84, -56, -56, 56, 0, C), cx(0, C, 30.4, -99, -40)) + pav(-96, -20, -70, 70, 0, 10), 56), "etabli", (0, 0, 0), "Porte-moyeu"))
    R.append((v, "vis", reunir(*[reunir(base(reunir(bague(plein(6, -26, .2), r=.4, n=16, k=1), bague(plein(11, 0, 3), r=.5, n=26, k=2), six(17, 2.8, 14)), (41.1, 54 * np.cos(t), C + 54 * np.sin(t)), Y, Z, X), long(anneau(6.6, 13, 36.05, 41), 0, 54 * np.cos(t), C + 54 * np.sin(t), .5, 26, 1)) for t in np.radians(90 + 72 * np.arange(5))]), AC, (60, 0, 0), "Vis de roue et rondelles : disque plaqué comme avec la roue"))
    T = np.array([14.25, -128., C + 52]); o = T + (76, 0, 0); e = (60, -40, 0); s = lambda P, r=.5, n=26: ax(P, T, X, r, n)
    R.append((k, "touche", reunir(s([(0, 0), (1.2, .1), (1.9, 1.2), (1.6, 3), (2.6, 4), (2.6, 9), (2, 9.6), (2, 24), (0, 24)], .2)), CH, e, "Touche, d'équerre avec la piste"))
    R.append((k, "canon", s([(2.05, 20), (4, 20), (4, 46), (5.6, 47), (5.6, 50.5), (2.05, 50.5)]), AC, e, "Canon Ø 8 mm")); f = lambda P, n=60, r=.8: face(bague(P, r=r, n=n, k=3), o)
    R.append((k, "boitier", f([(0, -10), (24, -10), (27, -8), (27, 2), (0, 2)]), NO, e, "Boîtier")); R.append((k, "lunette", f([(24.6, 2.1), (28.6, 2.1), (29.4, 4), (28.6, 7), (25.2, 7), (24.6, 5)]), CH, e, "Lunette tournante, remise à zéro"))
    c, tx, ai, zo = cadran(24.5, [(3.6 * i, i % 10 == 0) for i in range(0, 100, 2)], [(36 * i, str(10 * i)) for i in range(10)], 3.6 * 5, "0,01 mm", (0, 25.2)); gd = lambda M: face(bouge(M, (0, 0, 2.1)), o)
    for n, m, ma in (("cadran", c, "blanc"), ("chiffres", tx, "encre"), ("aiguille", ai, O), ("zone", zo, "vert")): R.append((k, n, gd(m), ma, e, "Cadran : une division = 0,01 mm"))
    zz = o[2]
    R.append((k, "lug", ax([(0, 9.8), (6, 9.8), (6, 22), (0, 22)], o, (0, 1, 0), .5, 24), AC, e, "Patte de fixation"))
    R.append((k, "bras", ax(plein(5, 0, 66.), (o[0], o[1] + 22.1, zz), Y, .6, 24), CH, (50, 25, 55), "Bras orientable"))
    w = (o[0] - 15, o[1] + 72.); R.append((k, "noix", noix(o, zz, w), NO, (50, 25, 55), "Noix de serrage")); R.append((k, "colonne", haut(plein(6, 56.2, 262), *w, 0, .8, 26), CH, (50, 25, 55), "Colonne"))
    b = np.array([w[0], w[1]]); R.append((k, "aimant", reunir(*[bouge(cad(f"translate([{x0},-25,0])linear_extrude(56)offset(2)translate([2,2])square([{x1 - x0 - 4},46]);", 20), (*b, 0)) for x0, x1 in ((-29, -3.1), (3.1, 29))]), B, (50, 25, 0), "Pied magnétique : appui sur une partie fixe en acier"))
    R.append((k, "laiton", bouge(cad("translate([-3,-24.5,0.05])cube([6,49,55.8]);"), (*b, 0)), "laiton", (50, 25, 0), "Pied magnétique : appui sur une partie fixe en acier"))
    R.append((k, "bouton", reunir(ax([(0, 25.2), (13, 25.2), (13, 33), (0, 33)], (*b, 30), (0, -1, 0), .8, 32), bouge(cad("translate([-2.6,-41,19])cube([5.2,8.2,22]);"), (*b, 0))), O, (50, 0, 0), "Bouton : aimant en prise ou libéré"))
    return R
def noix(o, zz, w):
    return reunir(cad(dif(f"translate([{w[0] - 11},{w[1] - 11},{zz - 11}])cube([{o[0] - w[0] + 21},22,22]);", cz(*w, 6.05, zz - 30, zz + 30), f"translate([{o[0]},{w[1] - 30},{zz}])rotate([-90,0,0])cylinder(r=5.05,h=60);"), 36), ax([(0, 0), (4, 0), (4, 6), (11, 7), (11, 17), (0, 17)], (o[0] + 9.9, w[1], zz), X, .8, 24))

# ================================================================ établi : plateau, titres, légende
POSTES = {"comparateur": (-555, 285, 0, -32), "ressort": (-20, 325, 0, 0), "roulement": (610, 285, 0, 0), "masse": (-690, -5, 0, 0), "cardan": (80, 0, 0, 0), "purge": (545, -15, 0, 0),
          "etrier": (-480, -270, 0, 0), "recup": (-480, -270, 0, 0), "rotation": (-205, -270, 0, 0), "rotule": (280, -270, 0, 0), "joint": (590, -270, 0, 0), "electrique": (-150, -425, 0, 0), "sol": (0, 0, 0, 0)}
def sol():
    """plateau de l'établi et légende des couleurs"""
    R = [("vehicule", "plan", plaque(-775, 775, -475, 440, -20, -.05, 14, 1.2, 5), "plan", (0, 0, 0), None)]
    R.append(("vehicule", "titres", reunir(ecrit("POUSSE OU TIRE", 22, 285, -440, 0, "g", e=.3), ecrit("PREND APPUI", 22, 565, -440, 0, "g", e=.3)), "encre", (0, 0, 0), None))
    R.append(("vehicule", "leg_o", plaque(248, 276, -443, -415, 0, 2, 4, .3, 4), O, (0, 0, 0), "Orange : pousse ou tire")); R.append(("vehicule", "leg_b", plaque(528, 556, -443, -415, 0, 2, 4, .3, 4), B, (0, 0, 0), "Bleu : prend appui")); return R

ENS = [etrier, recup, purge, rotation, electrique, ressort, rotule, roulement, masse, cardan, joint, comparateur, sol]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; MO, GE = {}, {}; tot = {}
    for f in ENS:
        k = f.__name__; Fi = f"{RC}/{k}.pkl"
        if not os.path.exists(Fi) or any(k.startswith(v) for v in voulu): t = time.time(); r = f(); pickle.dump(r, open(Fi, "wb")); print(f"{k}: {sum(len(x[2][1]) for x in r)} triangles, {time.time() - t:.0f} s", flush=True)
        a, b, c, deg = POSTES[k]; co, si = np.cos(np.radians(deg)), np.sin(np.radians(deg))
        for p, n, m, mat, e, l in pickle.load(open(Fi, "rb")):
            nom = f"otr_{k}_{n}"; MO[nom] = poser(m, a, b, c, deg); g = {"call": nom + "();", "mat": f"{TH}_{mat}", "explode": vers(e[0] * co - e[1] * si, e[0] * si + e[1] * co, e[2])}; tot[k] = tot.get(k, 0) + len(m[1])
            if l: g["label"] = l
            if k == "electrique": g["variante"] = True
            GE.setdefault(p, []).append(g)
    print(tot, "total", sum(tot.values()), "triangles")
    open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write("// Fichier produit par outils/outillage_trains_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in MO.items()))
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json")
    if not os.path.exists(J): print("manifeste absent"); return
    d = json.load(open(J))
    for p in d["pieces"]: p["geo"] = GE.pop(p["id"]); p["explode"] = [0, 0, 0]
    assert not GE, GE.keys(); open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
