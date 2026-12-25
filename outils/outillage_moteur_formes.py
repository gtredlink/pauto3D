#!/usr/bin/env python3
"""Contrôle et calage moteur (vue « outillage_moteur ») : écrit scad/outillage_moteur_formes.scad et la géométrie (« geo ») du manifeste.

    COEURS=4,5 python3 outils/outillage_moteur_formes.py            # pièces du cache comprises
    COEURS=4,5 python3 outils/outillage_moteur_formes.py leve       # refait seulement les ensembles dont le nom commence ainsi

Outils à l'échelle 1 posés sur l'établi (z = 0). À l'éclaté seulement (variantes) : trois panneaux, clapet de retenue du compressiomètre (3,5 fois),
principe du test de fuites (schéma), extraction des demi-lunes (2,3 fois).
Repère d'un outil : a vers la droite, b vers le fond de l'établi, c vers le haut (mm)."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module
from outillage_outils import *
from outillage_serrage_formes import filetage, ressort_, fleche, ligne, engr, etabli
ICI = os.path.dirname(os.path.abspath(__file__)); TH = "outillage_moteur"; RC = os.path.expanduser("~/.cache/" + TH); os.makedirs(RC, exist_ok=True)
# place de chaque outil sur l'établi : (monté, éclaté)
LIEU = {"calage": ((-400, 335), (-425, 395)), "collier": ((-165, 335), (-165, 395)), "cloches": ((70, 335), (105, 385)), "comparateur": ((370, 335), (415, 405)),
        "essence": ((-430, 45), (-470, 120)), "fuites": ((-90, 35), (-60, 140)), "diesel": ((330, 45), (395, 140)),
        "pince": ((-450, -300), (-505, -95)), "lames": ((-255, -310), (-305, -145)), "leve": ((-30, -320), (-45, -150)), "tension": ((300, -300), (310, -120)), "endoscope": ((490, -290), (490, -98))}
AX = lambda M, a=0., c=0.: (M[0][:, [2, 0, 1]] + [a, 0, c], M[1])                 # axe z du tour -> axe a de l'outil
def agr(M, k): return M[0] * k, M[1]
def cyl_(r, h, o=(0, 0, 0), d=(0, 0, 1), n=32, ch=.5): return suivant(secteur([(.05, 0), (r - ch, 0), (r, ch), (r, h - ch), (r - ch, h), (.05, h)], n=n), o, d)
def ann(r0, r1, z0, z1, n=48, r=.4): return bague([(r0, z0), (r1, z0), (r1, z1), (r0, z1)], r=r, n=n, k=2)
def molette(r, h, n=24, e=.6): return secteur([(.05, 0), (r - .6, 0), (r, .6), (r, h - .6), (r - .6, h), (.05, h)], n=n * 4, mod=lambda R, z, t: np.where(R > r - .1, R - e * .5 * (1 - np.cos(n * t)), R))

# ================================================================ manomètre à tube de Bourdon, cadran vers +c, raccord vers -b
def mano(r, vmax, maj, unite, valeur, mineur=5, gaine=True, vert=None, rs=5.5):
    """pièces d'un manomètre : boîtier, tube de Bourdon et raccord, cadran, inscriptions, aiguille, lunette, gaine ; hauteur totale 32 mm"""
    z0 = 3.2 if gaine else 0.; H = 27.; zc = z0 + 11; D = {}
    D["boitier"] = bouge(cad(f"difference(){{cylinder(r={r},h={H});translate([0,0,2.5])cylinder(r={r - 1.6},h=60);translate([0,{-r + 6},11])rotate([90,0,0])cylinder(r={rs + .15},h=30);}}", 72), (0, 0, z0))
    q = .6 * r; t = np.radians(np.linspace(-90, 165, 46)); T = sens(tube(np.c_[q * np.cos(t), q * np.sin(t), np.full(46, zc)], 2.6, 10)); e = np.array([q * np.cos(t[-1]), q * np.sin(t[-1]), zc])
    D["bourdon"] = reunir(T, pave((0, -q - 2, zc), (13, 12, 13), .8), cyl_(rs, r - q + 10, (0, -q - 7.5, zc), (0, -1, 0), 28), cyl_(3.2, 5, e + [0, 0, -2.5]), pave((e[0] / 2 - 1, e[1] / 2 - 2, zc + 3.4), (abs(e[0]) * .95, 2.4, 1.2), .2), cyl_(1.3, H - 5.2 - 11, (0, 0, zc + 2)))
    zd = z0 + H - 8; D["cadran"] = secteur([(1.6, zd), (r - 1.8, zd), (r - 1.8, zd + 1), (1.6, zd + 1)], n=72); c = zd + 1.02; ang = lambda v: np.radians(225 - 270 * v / vmax); N = []; R1 = r - 6
    for i in range(int(round(vmax / maj)) * mineur + 1):
        v = i * maj / mineur; g = i % mineur == 0; u = np.array([np.cos(ang(v)), np.sin(ang(v))]); N.append(trait([tuple(u * (R1 - (r * .13 if g else r * .07))), tuple(u * R1)], r * (.028 if g else .014), c))
        if g: N.append(ecrit(f"{v:g}", r * .17, *(u * R1 * .7 - [0, r * .085]), c))
    N.append(ecrit(unite, r * .17, 0, -r * .72, c)); D["encre"] = reunir(*N)
    if vert: a = ang(np.linspace(*vert, 24)); D["zone"] = trait([(np.cos(x) * (R1 + 2.1), np.sin(x) * (R1 + 2.1)) for x in a], r * .07, c)
    u = np.array([np.cos(ang(valeur)), np.sin(ang(valeur))]); n = np.array([-u[1], u[0]]); w = r * .035; V = [tuple(-u * r * .2 + n * w), tuple(-u * r * .2 - n * w), tuple(u * r * .74 - n * .4), tuple(u * r * .74 + n * .4)]
    D["aiguille"] = reunir(cad(f"translate([0,0,{c + 1.4}])linear_extrude(.7)polygon({[[round(float(x), 3) for x in p] for p in V]});", 12), cyl_(r * .09, 3.15, (0, 0, c + .05), n=24))
    z = z0 + H; D["lunette"] = secteur([(r + .1, z - 5), (r + 2, z - 5), (r + 2, z + 1), (r + 1, z + 2), (r - 1.5, z + 2), (r - 3.4, z + .1), (r + .1, z + .1)], n=72)
    if gaine: D["gaine"] = cad(f"difference(){{union(){{cylinder(r1={r + 4.5},r2={r + 6},h=4);translate([0,0,3.9])cylinder(r={r + 6},h={H - 8});for(a=[0:20:359])rotate(a)translate([{r + 5.4},0,3])cylinder(r=2.2,h={H - 10});}}translate([0,0,3.1])cylinder(r={r + .1},h=60);translate([0,{-r + 2},{zc}])rotate([90,0,0])cylinder(r={rs + 2},h=40);translate([{-rs - 2},{-r - 30},{zc}])cube([{2 * rs + 4},32,40]);}}", 72)
    D["zc"] = zc; return D
MAT = {"boitier": "acier_noir", "bourdon": "laiton", "cadran": "cadran", "encre": "encre", "zone": "vert", "aiguille": "rouge", "lunette": "chrome", "gaine": "caoutchouc"}
NOM = {"boitier": "Boîtier du manomètre", "bourdon": "Tube de Bourdon", "cadran": "Cadran et aiguille", "encre": "Cadran et aiguille", "zone": "Cadran et aiguille", "aiguille": "Cadran et aiguille", "lunette": "Lunette", "gaine": "Gaine de protection"}
def monter(f, D, pre, o, E):
    """lignes de pièces d'un manomètre posé en o ; E : levée de chaque pièce à l'éclaté"""
    return [(f, pre + k, bouge(D[k], o), MAT[k], E[k], NOM[k]) for k in MAT if k in D]
def leve_(b, t, c, l): return {"gaine": (0, 0, 0), "boitier": (0, 0, b), "bourdon": (0, 0, t), "cadran": (0, 0, c), "encre": (0, 0, c), "zone": (0, 0, c), "aiguille": (0, 0, c), "lunette": (0, 0, l)}
def raccord_rapide(r=8., L=30.):
    """raccord rapide femelle, axe z, entrée du flexible à z = 0"""
    return reunir(secteur([(.05, 0), (r * .8, 0), (r * .8, 8), (.05, 8)], n=6), secteur([(.05, 8), (r, 8), (r, 9), (r * .92, 10), (r * .92, L - 8), (r, L - 7), (r, L), (r * .6, L), (r * .6, L - 9), (.05, L - 9)], n=40))
def adaptateur(d, pas, L, six_, tige=0., nez=None):
    """raccord fileté debout, filet vers le haut ; tige : partie lisse avant le filet"""
    P = [secteur([(.05, 0), (5, 0), (5, 9), (.05, 9)], n=28), secteur([(.05, 8.9), (six_ / 1.732, 8.9), (six_ / 1.732, 18), (.05, 18)], n=6)]; z = 17.9
    if tige: P.append(secteur([(.05, z), (d / 2 - .8, z), (d / 2 - .8, z + tige), (.05, z + tige)], n=24)); z += tige - .1
    P.append(bouge(filetage(d / 2, 0, L, pas, 12), (0, 0, z))); z += L - .1
    if nez: P.append(secteur([(.05, z), (nez[0], z), (nez[0] * .75, z + nez[1]), (.05, z + nez[1])], n=20))
    return reunir(*P)

# ================================================================ clapet de retenue : cotes à l'échelle 1, axe z, cylindre du moteur vers +z
CLAPET = {"siege": [(1.7, 34), (4.25, 34), (4.25, 38), (2.4, 38)], "obturateur": [(.05, 26.8), (1.1, 26.8), (1.1, 31.2), (3.3, 31.2), (3.3, 32.6), (2.2, 33.95), (.05, 33.95)], "joint": [(2.25, 32.9), (3.35, 32.9), (3.35, 33.95), (2.25, 33.95)]}
def embout14():
    """profil du raccord M14 alésé : (rayon, z), hexagone et flexible côté z = 0"""
    return [(1.7, 0), (5, 0), (5, 8), (10, 8), (10, 17), (7, 17), (7, 40), (6.2, 41), (4.3, 41), (4.3, 23), (1.7, 21)]
def clapet_pieces():
    c = lambda P: secteur(P, n=32); return {"corps": reunir(secteur([(1.7, 0), (5, 0), (5, 8), (1.7, 8)], n=32), cad("translate([0,0,7.9])difference(){cylinder(r=10,h=9.2,$fn=6);translate([0,0,-1])cylinder(r=1.7,h=30);}", 32), secteur([(4.3, 23), (4.3, 41), (6.2, 41), (6.4, 40.6), (6.4, 17), (1.7, 17), (1.7, 21)], n=36), sens(tube(np.c_[6.35 * np.cos(t := np.linspace(0, 2 * np.pi * 17, 17 * 14)), 6.35 * np.sin(t), 18 + t * 1.25 / 2 / np.pi], .62, 4))),
        "ressort": ressort_(2.4, .35, 23, 31.1, 4.5, 16, 6), "obturateur": reunir(c(CLAPET["obturateur"]), c(CLAPET["joint"])), "siege": c(CLAPET["siege"])}

# ================================================================ compressiomètre essence
def essence():
    F = "compressiometre_essence"; R = []; add = lambda n, m, k, e, l: R.append((F, n, m, k, e, l)); D = mano(40, 20, 5, "bar", 12.5, 5); zc = D["zc"]; o = (-30, 45, 0)
    R += monter(F, D, "m_", o, leve_(36, 68, 100, 122)); y0 = 45 - 24 - 7.5 - 26                                   # bas du raccord du manomètre
    bl = cad("difference(){translate([-10,-24,-10])cube([20,24,20]);rotate([90,0,0])translate([0,0,-1])cylinder(r=2.5,h=40);translate([0,-12,0])rotate([0,-90,0])cylinder(r=3.6,h=20);}", 32); add("bloc", bouge(bl, (-30, y0 + 1.4, zc)), "laiton", (0, 0, 0), "Bloc et bouton de purge")
    add("purge", suivant(reunir(cyl_(3.4, 8), bouge(cyl_(5.5, 5), (0, 0, 7.9))), (-30 - 6, y0 - 10.6, zc), (-1, 0, 0)), "rouge", (-22, 0, 0), "Bloc et bouton de purge")
    y1 = y0 - 22.7; add("sertissage", reunir(suivant(ann(2, 7, 0, 18, 32), (-30, y1, zc), (0, -1, 0))), "chrome", (0, 0, 0), "Flexible")
    C = [(-30, y1 - 4, zc), (-30, y1 - 30, zc), (-10, y1 - 62, 9), (35, y1 - 55, 6), (62, y1 - 5, 6), (66, y1 + 40, 6.5), (66, y1 + 60, 9.5)]; e = np.array(C[-1]); add("flexible", cable(C, 4.6, 12, 90), "caoutchouc", (0, 0, 0), "Flexible")
    ba = (66, e[1] - 6, 10.05); add("bague", suivant(ann(4.7, 7, 0, 14, 32), (66, e[1] - 12, 9.6), (0, 1, 0)), "chrome", (0, 0, 0), "Flexible")
    P = clapet_pieces(); s = lambda M: suivant(M, (66, e[1] + 2.1, 10.05), (0, 1, 0)); L = "Raccord M14 × 1,25 et clapet de retenue"
    for n, k, d in (("corps", "acier", 0), ("ressort", "ressort", 28), ("obturateur", "rouge", 40), ("siege", "laiton", 52)): add("v_" + n, s(P[n]), k, (0, d, 0), L)
    for i, (d, p, h) in enumerate(((18, 1.5, 24), (12, 1.25, 21), (10, 1., 19))): add(f"ad{d}", bouge(adaptateur(d, p, 19, h), (-88, -50 - 27 * i, 0)), "acier", (0, 0, 0), "Adaptateurs M18, M12 et M10"); add(f"jt{d}", bouge(tore(d / 2 + .9, .9, 18.95, 0, 360, 30, 8), (-88, -50 - 27 * i, 0)), "caoutchouc", (0, 0, 0), "Adaptateurs M18, M12 et M10")
    return R
# ================================================================ compressiomètre diesel
def diesel():
    F = "compressiometre_diesel"; R = []; add = lambda n, m, k, e, l: R.append((F, n, m, k, e, l)); D = mano(40, 40, 10, "bar", 28, 5); zc = D["zc"]; o = (-40, 45, 0); y0 = 45 - 24 - 7.5 - 26
    R += [(f, n, m, "bleu" if n == "m_gaine" else k, e, l) for f, n, m, k, e, l in monter(F, D, "m_", o, leve_(36, 68, 100, 122))]
    bl = cad("difference(){translate([-10,-24,-10])cube([20,24,20]);rotate([90,0,0])translate([0,0,-1])cylinder(r=2.5,h=40);translate([0,-12,0])rotate([0,90,0])cylinder(r=3.6,h=20);}", 32); add("bloc", bouge(bl, (-40, y0 + 1.4, zc)), "laiton", (0, 0, 0), "Bloc et bouton de purge")
    add("purge", suivant(reunir(cyl_(3.4, 8), bouge(cyl_(5.5, 5), (0, 0, 7.9))), (-34, y0 - 10.6, zc), (1, 0, 0)), "rouge", (22, 0, 0), "Bloc et bouton de purge")
    y1 = y0 - 22.7; add("sertissage", suivant(ann(2.4, 8, 0, 20, 32), (-40, y1, zc), (0, -1, 0)), "chrome", (0, 0, 0), "Flexible haute pression")
    C = [(-40, y1 - 4, zc), (-40, y1 - 32, zc), (-15, y1 - 58, 9), (22, y1 - 40, 7), (34, y1 + 5, 8.2), (34, y1 + 30, 9)]; add("flexible", cable(C, 5.4, 12, 80), "caoutchouc", (0, 0, 0), "Flexible haute pression"); e = C[-1]; add("coupleur", suivant(raccord_rapide(9, 34), (34, e[1] - 1, 9.05), (0, 1, 0)), "chrome", (0, 0, 0), "Raccord rapide")
    for i, (d, p, h, t, z) in enumerate(((10, 1., 12, 34, (3, 22)), (10, 1.25, 12, 26, (3, 18)), (8, 1., 10, 40, (2.2, 26)))): add(f"b{i}", bouge(adaptateur(d, p, 14, h, t, z), (72, -46 + 30 * i, 0)), "acier", (0, 0, 0), "Fausses bougies de préchauffage M10 et M8")
    inj = reunir(cyl_(5, 9), secteur([(.05, 8.9), (12, 8.9), (12, 20), (8.5, 20), (8.5, 74), (6, 78), (3.6, 78), (3.6, 100), (.05, 100)], n=36)); add("injecteur", bouge(inj, (104, -20, 0)), "acier", (0, 0, 0), "Faux injecteur et bride")
    br = cad("difference(){linear_extrude(8)hull(){circle(13);translate([0,34])circle(9);}translate([0,0,-1])cylinder(r=8.65,h=20);translate([0,31,-1])cylinder(r=4.3,h=20);translate([-8.65,-30,-1])cube([17.3,30,20]);}", 40); add("bride", bouge(br, (104, -20, 20.05)), "acier_noir", (0, 0, 0), "Faux injecteur et bride"); add("rondelle", bouge(ann(3.7, 6.8, 78.02, 80, 32, .2), (104, -20, 0)), "cuivre", (0, 0, 0), "Faux injecteur et bride"); return R

# ================================================================ testeur de fuites à deux manomètres
def fuites():
    F, G = "testeur_fuites", "regulateur_etrangleur"; R = []; zc = 18.; X0, X1 = -80., 80.
    co = cad(f"""difference(){{translate([{X0},-20,0])cube([160,40,36]);
 translate([{X0 - 1},0,{zc}])rotate([0,90,0])cylinder(r=14.1,h=15);translate([{X0 + 13},0,{zc}])rotate([0,90,0])cylinder(r=6.05,h=22);translate([{X0 + 30},0,{zc}])rotate([0,90,0])cylinder(r=3,h=150);
 translate([20,0,{zc}])rotate([0,90,0])cylinder(r=6.05,h=80);
 translate([{X0 + 20},0,{zc}])rotate([-90,0,0])cylinder(r=3.5,h=40);translate([{X0 + 20},10,{zc}])rotate([-90,0,0])cylinder(r=6.6,h=40);
 for(x=[-38,38])translate([x,0,{zc}])cylinder(r=3,h=40);for(x=[-38,38])translate([x,0,28])cylinder(r=6.1,h=40);}}""", 40)
    add = lambda f, n, m, k, e, l: R.append((f, n, m, k, e, l)); add(F, "corps", co, "alu", (0, 0, 0), "Corps à deux manomètres")
    for i, (x, v, l) in enumerate(((-38, 100, "réglage"), (38, 80, "cylindre"))):
        D = mano(29, 100, 20, "%", v, 4, gaine=False, vert=None if i == 0 else (80, 100)); zz = 42.; e = (0, 0, 62); a = "Manomètre 1 : pression réglée (100 %)" if i == 0 else "Manomètre 2 : pression retenue par le cylindre"
        D["pied"] = cyl_(6, 14.3, (0, 0, -13.9)); D["boitier"] = bouge(cad("difference(){cylinder(r=29,h=27);translate([0,0,2.5])cylinder(r=27.4,h=60);}", 60), (0, 0, 0))
        for k in ("boitier", "cadran", "encre", "zone", "aiguille", "lunette", "pied"):
            if k in D: add(F, f"m{i}_{k}", bouge(D[k], (x, 0, zz)), "laiton" if k == "pied" else MAT[k], e, a)
    ax = lambda M, a: AX(M, a, zc)
    # régulateur, de l'extérieur vers l'intérieur (vers +a) ; extrait par la gauche
    q = [("bouton", ax(reunir(molette(17, 26, 20), bouge(cyl_(5, 26), (0, 0, 24))), X0 - 60), "rouge", "Bouton de réglage et vis"), ("cloche", ax(cad("difference(){union(){cylinder(r=11,h=18);translate([0,0,17.9])cylinder(r1=11,r2=17.4,h=6);translate([0,0,23.8])cylinder(r=17.4,h=6.2);}translate([0,0,-1])cylinder(r=5.1,h=20);translate([0,0,12])cylinder(r=9.2,h=30);}", 48), X0 - 30.1), "alu", "Cloche du ressort"),
         ("ressort", ax(ressort_(7, 1.1, 0, 14.5, 4, 22, 7), X0 - 9.9 + .2), "ressort", "Ressort de réglage"), ("membrane", ax(reunir(secteur([(.05, 0), (8.5, 0), (8.5, 1.4), (.05, 1.4)], n=36), secteur([(.05, 1.35), (13.9, 1.35), (13.9, 3), (.05, 3)], n=48), cyl_(1.4, 10, (0, 0, 2.9), n=16, ch=.2)), X0 + 5), "caoutchouc", "Membrane et poussoir"),
         ("siege", ax(cad("difference(){cylinder(r=6,h=4);translate([0,0,-1])cylinder(r=2.6,h=20);}", 36), X0 + 13.2), "laiton", "Siège du clapet"), ("clapet", ax(secteur([(.05, 0), (3.2, 0), (4.4, 1.6), (4.4, 4), (1.6, 4), (1.6, 7), (.05, 7)], n=28), X0 + 18.05), "rouge", "Clapet du détendeur"), ("petit", ax(ressort_(2.6, .4, 0, 7.9, 4, 16, 6), X0 + 22.1), "ressort", "Ressort de clapet")]
    d = ligne([(n,) for n, *_ in q], {n: m for n, m, *_ in q}, 11, x1=X0 - 14)
    for n, m, k, l in q: add(G, n, m, k, d[n], l)
    add(G, "etrangleur", ax(cad("difference(){cylinder(r=6,h=12);translate([0,0,-1])cylinder(r=.55,h=30);translate([0,0,-.1])cylinder(r1=3,r2=.55,h=4);translate([0,0,4])cylinder(r=2.2,h=20);translate([-.7,-7,10])cube([1.4,14,5]);}", 40), 22), "laiton", (74, 0, 0), "Étrangleur calibré (gicleur)")
    add(F, "sortie", ax(cad("difference(){union(){cylinder(r=6,h=20);translate([0,0,19.9])cylinder(r=9.5,h=8,$fn=6);translate([0,0,27.8])cylinder(r=6.8,h=12);}translate([0,0,-1])cylinder(r=2,h=60);}", 36), X1 - 20), "laiton", (72, 0, 0), "Raccord de sortie et flexible")
    y = X1 + 20; C = [(y - 3, 0, zc), (y + 20, 0, zc), (y + 52, -18, 12), (y + 50, -62, 6), (y + 10, -76, 6), (y - 40, -76, 6.5), (y - 58, -76, 9)]; add(F, "flexible", cable(C, 4.4, 12, 90), "bleu", (72, 0, 0), "Raccord de sortie et flexible"); add(F, "rapide", suivant(raccord_rapide(8.8, 32), (y - 57, -76, 9), (-1, 0, 0)), "chrome", (72, 0, 0), "Raccord de sortie et flexible")
    ad = adaptateur(14, 1.25, 19, 20); add(F, "adapt", suivant(ad, (y - 120, -76, 10.05), (-1, 0, 0), (0, 0, 1)), "acier", (0, 0, 0), "Adaptateur de puits de bougie, sans clapet")
    add(F, "entree", suivant(reunir(cyl_(6.5, 12, n=24), secteur([(.05, 11.9), (9, 11.9), (9, 20), (.05, 20)], n=6), bague([(0, 19.9), (5, 19.9), (5, 26), (3.8, 27.5), (3.8, 31), (5, 32.5), (5, 41), (4, 42), (0, 42)], r=.4, n=28, k=2)), (X0 + 20, 10.1, zc), (0, 1, 0)), "laiton", (0, 24, 0), "Entrée d'air comprimé"); return R

# ================================================================ calage de distribution
def calage():
    F = "calage_distribution"; R = []; add = lambda n, m, k, e, l: R.append((F, n, m, k, e, l)); m, z = 3.6, 28; rp = z * m / 2; d = 2 * rp + 15; S = "Pignons d'arbres à cames (exemple)"; B = 28
    pl = cad(f"difference(){{linear_extrude(8)offset(6)square([226,92],center=true);for(s=[-1,1])translate([s*{d / 2},0,-1])for(a=[90])rotate(a)translate([32,0,0])cylinder(r=4.05,h=20);}}", 40); add("tole", bouge(pl, (0, B, 0)), "tole", (0, 0, 0), S)
    po = lambda s: cad(f"translate([{s * d / 2},0,8.1])difference(){{linear_extrude(20)polygon({engr(z, m)});rotate(90)translate([32,0,-1])cylinder(r=4.05,h=40);for(a=[162,234,306,18])rotate(a)translate([30,0,-1])cylinder(r=8,h=40);translate([0,0,16])cylinder(r=16,h=20);}}translate([{s * d / 2},0,23])cylinder(r=10,h=8,$fn=6);", 40)
    add("pignons", bouge(reunir(po(-1), po(1)), (0, B, 0)), "acier", (0, 0, 0), S)
    pi = reunir(cyl_(3.95, 52, n=28), bouge(cyl_(9, 14, n=36), (0, 0, 51.9)), bouge(cyl_(5, 7, n=6), (0, 0, 65.8))); add("piges", reunir(*[bouge(pi, (s * d / 2, B + 32, 1)) for s in (-1, 1)]), "chrome", (0, 0, 66), "Piges d'arbres à cames")
    bl = cad(f"difference(){{linear_extrude(16)difference(){{square([46,54],center=true);for(s=[-1,1])translate([s*{d / 2},0])offset(.25)polygon({engr(z, m)});}}}}translate([0,0,15.9])linear_extrude(6)offset(3)square([12,44],center=true);translate([0,0,21])cylinder(r=5,h=8);translate([0,0,28])difference(){{cylinder(r=12,h=12);for(a=[0:45:359])rotate(a)translate([14,0,-1])cylinder(r=3.6,h=20);}}", 36); add("bloqueur", bouge(bl, (0, B, 12.2)), "rouge", (0, 0, 78), "Bloqueur de pignons")
    vi = AX(reunir(cyl_(4, 34, n=28), bouge(cyl_(5.9, 28, n=28), (0, 0, 33.9)), bouge(cyl_(9, 16, n=36), (0, 0, 61.8)), bouge(cyl_(3, 30, n=20), (0, 0, 77.7))), -118, 9.05); add("pige_vil", bouge(vi, (0, -62, 0)), "chrome", (0, 0, 0), "Pige de vilebrequin ou de volant moteur")
    re = cad("difference(){linear_extrude(9)offset(3)square([100,22],center=true);for(s=[-1,1]){translate([s*30-3,-30,4])cube([6,60,9]);translate([s*30,0,-1])cylinder(r=3.2,h=20);}}", 36); add("reglette", bouge(re, (62, -44, 0)), "bleu", (0, 0, 0), "Réglette de calage en bout d'arbres à cames")
    n = 110; q = cad(f"difference(){{linear_extrude(10)difference(){{translate([-42,117])square([84,32]);polygon({[[round(float(x), 2) for x in p] for p in np.array([(r * np.sin(t), r * np.cos(t)) for i in range(-24, 25) for r, w in ((121.5, -.32), (126.4, -.13), (126.4, .13), (121.5, .32)) for t in [2 * np.pi * (i + w) / n]] + [(60, 60), (-60, 60)]).tolist()]});}}for(s=[-1,1])translate([s*28,140,-1])cylinder(r=4.2,h=20);}}", 36); add("peigne", bouge(q, (62, -214, 0)), "acier_noir", (0, 0, 0), "Peigne de blocage du volant moteur"); return R

# ================================================================ lève-soupapes
def leve():
    F = "leve_soupapes"; R = []; add = lambda n, m, k, e, l: R.append((F, n, m, k, e, l)); c = 15.
    P = [(-92, 0), (-92, 96), (-62, 128), (46, 128), (76, 96), (76, 0)]; h = "".join(f"hull(){{translate({[*P[i]]})circle(9);translate({[*P[i + 1]]})circle(9);}}" for i in range(5)); ca = cad(f"difference(){{union(){{translate([0,0,8])linear_extrude(14)difference(){{union(){{{h}}}}}translate([0,0,6.5])linear_extrude(17)difference(){{union(){{{h}}}offset(-3.4)union(){{{h}}}}}translate([61,0,{c}])rotate([0,90,0])cylinder(r=14,h=30);translate([-101,0,{c}])rotate([0,90,0])cylinder(r=12,h=18);}}translate([50,0,{c}])rotate([0,90,0])cylinder(r=8.1,h=60);translate([-84,0,{c}])rotate([0,90,0])cylinder(r=5.1,h=60);}}", 40); add("arc", ca, "rouge", (0, 0, 0), "Arc en C")
    add("touche", AX(secteur([(.05, 0), (5, 0), (5, 12), (15, 12), (15, 17), (13, 19), (.05, 19)], n=48), -83.8, c), "acier", (22, 0, 0), "Touche côté tête de soupape")
    vi = reunir(bouge(filetage(8, 0, 118, 3, 14), (0, 0, 14)), cyl_(5.4, 15, n=28), bouge(cyl_(10, 16, n=36), (0, 0, 131.8))); add("vis", AX(vi, 34, c), "acier_noir", (30, 0, 0), "Vis de commande"); add("poignee", reunir(suivant(cyl_(4, 96, n=20), (174, -48, c), (0, 1, 0)), *[suivant(cyl_(6, 10, n=24, ch=1.5), (174, y, c), (0, 1, 0)) for y in (-52, 42)]), "chrome", (30, 0, 0), "Vis de commande")
    def cloche(r, H=40.): return cad(f"difference(){{cylinder(r={r},h={H});translate([0,0,-1])cylinder(r={r - 2.6},h={H - 7});translate([0,0,-1])cylinder(r=5.5,h=60);for(s=[0,180])rotate(s)translate([0,{-r * .62},8])cube([40,{r * 1.24},{H - 20}]);}}", 48)
    add("cloche", bouge(AX(cloche(14.4), 0, c), (2, 0, 0)), "chrome", (-20, 0, 0), "Cloche à fenêtres, côté demi-lunes")
    for i, r in enumerate((9.5, 12, 17)): add(f"cl{i}", bouge(cloche(r), (-50 + 40 * i, 62, 0)), "chrome", (0, 0, 0), "Cloches interchangeables"); 
    return R

# ================================================================ collier et piston
def collier():
    F = "collier_segments"; R = []; add = lambda n, m, k, e, l: R.append((F, n, m, k, e, l)); r = 39.6; Z = [58, 50.5, 43]; S = "Piston et segments (exemple)"
    pr = [(r - 5, 0), (r, 0)];
    for z, h in ((43, 3), (50.5, 1.75), (58, 1.5)): pr += [(r, z), (r - 3.6, z), (r - 3.6, z + h), (r, z + h)]
    pr += [(r, 67), (r - .8, 68), (.05, 68), (.05, 58), (r - 9, 56), (r - 5, 40)]; P = secteur(pr, n=72); ax = suivant(cad("difference(){cylinder(r=10.5,h=60,center=true);cylinder(r=6,h=80,center=true);}", 36), (0, 0, 26), (1, 0, 0)); add("piston", reunir(P), "alu", (0, 0, 0), S); add("axe", ax, "chrome", (0, 0, 0), S)
    for i, (z, h, k) in enumerate(((58, 1.5, "acier_noir"), (50.5, 1.75, "acier"), (43, 3, "acier"))):
        a = 90 - 120 * i - 60; add(f"seg{i}", secteur([(r - 3.3, z + .06), (r + .3, z + .06), (r + .3, z + h - .06), (r - 3.3, z + h - .06)], a + 1, a + 359, 90), k, (0, 0, (64, 48, 32)[i]), "Segment coup de feu" if i == 0 else "Segment d'étanchéité" if i == 1 else "Segment racleur")
    t = np.radians(np.linspace(-70, 380, 130)); q = r + .75 + .9 * (t - t[0]) / 2 / np.pi; K = np.c_[q * np.cos(t), q * np.sin(t)]; add("bande", feuille(K, -.3, .3, 14, 88), "tole_bleue", (0, 0, 150), "Bande en acier à ressort")
    for j, z in enumerate((30, 66)): u = np.radians(np.linspace(28, 332, 70)); w = r + 3.4; add(f"sangle{j}", feuille(np.vstack([[(62, 9)], np.c_[w * np.cos(u), w * np.sin(u)], [(62, -9)]]), -.35, .35, z, z + 9), "acier", (0, 0, 150), "Sangles et tambour à cliquet")
    add("tambour", bouge(reunir(cad("difference(){linear_extrude(56)offset(3)square([10,26],center=true);translate([0,0,44])cube([6.4,6.4,40],center=true);}", 32), bouge(cad("difference(){linear_extrude(4)polygon(%s);cube([6.4,6.4,40],center=true);}" % engr(12, 2.), 24), (0, 0, 56.1))), (70.4, 0, 24)), "acier_noir", (0, 0, 150), "Sangles et tambour à cliquet")
    add("cle", bouge(reunir(cad("translate([-3,-3,0])cube([6,6,44]);translate([-3,-3,38])cube([60,6,6]);", 12)), (70.4, 0, 68)), "chrome", (0, 0, 186), "Clé de serrage à carré"); return R
# ================================================================ pince à segments
def pince():
    F = "pince_segments"; R = []; hu = lambda Q: "".join(f"hull(){{translate([{a[0]},{a[1]}])circle({a[2]});translate([{b[0]},{b[1]}])circle({b[2]});}}" for a, b in zip(Q[:-1], Q[1:])); yc = 74.
    A = [(43.5 * np.sin(t), yc - 43.5 * np.cos(t), 2.6) for t in np.radians(np.linspace(18, 100, 13))]
    for s, n, z in ((1, "d", 0), (-1, "g", 4.1)):
        L = hu([(6, 30, 2.6), (9, 20, 4.5), (9, 0, 5), (20, -26, 6.5), (30, -60, 7), (31, -104, 6.5)]) + hu([(9, 22, 4), A[0]]) + hu(A); M = cad(f"mirror([{int(s < 0)},0,0])difference(){{union(){{difference(){{linear_extrude(8)union(){{{L}}}translate([-20,-11,{-1 if s < 0 else 4.0}])cube([31,22,{5.1 if s < 0 else 9}]);}}translate([0,0,{4.1 if s < 0 else 0}])linear_extrude(3.9)hull(){{circle(10);translate([10,0])circle(6);}}}}translate([0,0,-1])cylinder(r=3.05,h=20);}}", 28); R.append((F, "levier_" + n, M, "chrome", (0, 0, 0), "Leviers à becs et berceau"))
        G = cad(f"mirror([{int(s < 0)},0,0])translate([0,0,-.0])difference(){{linear_extrude(9.4)offset(1.6)union(){{{hu([(27, -50, 7), (30, -60, 7), (31, -104, 6.5)])}}}translate([0,0,.0])linear_extrude(8.05)offset(.05)union(){{{hu([(20, -26, 6.5), (30, -60, 7), (31, -104, 6.5)])}}}}}", 28); R.append((F, "gaine_" + n, G, "rouge", (0, 0, 0), "Poignées gainées"))
    R.append((F, "axe", reunir(cyl_(3, 8, n=24), bouge(cyl_(6, 2.4, n=28), (0, 0, 8.05))), "acier_noir", (0, 0, 24), "Axe")); t = np.linspace(np.pi * 1.0, 0, 20); R.append((F, "ressort", tube(np.vstack([[(-19, -40, 4)], np.c_[7 * np.cos(t), -26 + 7 * np.sin(t), np.full(20, 4)], [(19, -40, 4)]]), 1.1, 8), "ressort", (0, 0, 0), "Ressort de rappel"))
    R.append((F, "bec", reunir(*[pave((s * 4.9, 34.6, 7.9 - 4), (2.6, 7, 3.6), .3) for s in (-1, 1)]), "acier", (0, 0, 0), "Leviers à becs et berceau"))
    R.append((F, "segment", bouge(secteur([(37.2, 2), (40.8, 2), (40.8, 4), (37.2, 4)], -90 + 9.3, 270 - 9.3, 90), (0, yc, 0)), "acier_noir", (0, 0, 40), "Segment à monter (exemple)")); return R

# ================================================================ jauge de tension de courroie
def tension():
    F = "jauge_tension"; R = []; add = lambda n, m, k, e, l: R.append((F, n, m, k, e, l)); W, L = 66, 128
    dos = cad(f"difference(){{translate([0,0,1])linear_extrude(12.9)offset(9)square([{W - 18},{L - 18}],center=true);translate([0,0,3])linear_extrude(20)offset(7)square([{W - 18},{L - 18}],center=true);}}linear_extrude(1.1)offset(8)square([{W - 18},{L - 18}],center=true);", 28); add("dos", dos, "coque", (0, 0, 0), "Boîtier")
    fa = cad(f"translate([0,0,14])difference(){{union(){{linear_extrude(9)offset(9)square([{W - 18},{L - 18}],center=true);translate([0,0,8.9])linear_extrude(1)offset(8)square([{W - 18},{L - 18}],center=true);}}translate([0,0,-1])linear_extrude(9)offset(7)square([{W - 18},{L - 18}],center=true);translate([-26,6,5])cube([52,46,20]);for(x=[-18,0,18])for(y=[-16,-34])translate([x,y,-1])cylinder(r=6.6,h=30);}}", 28); add("face", fa, "orange", (0, 0, 64), "Façade")
    q = carte(-28, 28, -56, 56, 5, 4, n=16); add("carte", q[0], "carte", (0, 0, 30), "Carte électronique"); add("puces", reunir(q[1], q[2]), "acier_noir", (0, 0, 30), "Carte électronique")
    add("ecran", rect(-25.8, 25.8, 6.2, 51.8, 19.05, 3.4), "ecran", (0, 0, 64), "Écran"); add("valeurs", reunir(ecrit("142", 20, -4, 24, 22.5), ecrit("Hz", 7, 19.5, 24, 22.5), ecrit("310 N", 8, 0, 10, 22.5)), "affiche", (0, 0, 64), "Écran"); add("touches", reunir(*[bouge(cyl_(6.4, 6.4, n=24, ch=.8), (x, y, 19)) for x in (-18, 0, 18) for y in (-16, -34)]), "grip", (0, 0, 64), "Façade")
    C = [(0, 64.2, 12), (0, 84, 14), (-18, 112, 24), (-52, 122, 30), (-78, 108, 28)]; K, _ = courbe(C, 46); an = [suivant(ann(3.05, 4., -1, 1, 16, .2), K[i], K[i + 1] - K[i - 1]) for i in range(3, 44, 2)]; add("col", reunir(cable(C, 3.0, 10, 46), *an), "acier_noir", (0, 0, 0), "Capteur sur col flexible"); d = K[-1] - K[-3]; add("capteur", suivant(reunir(secteur([(.05, 0), (4, 0), (6, 3), (6, 18), (5, 19), (.05, 19)], n=32), tore(3.6, .6, 19.0, 0, 360, 24, 6)), K[-1], d), "chrome", (0, 0, 0), "Capteur sur col flexible")
    pr = [(-70, 0), (74, 0), (74, 3)] + [p for i in range(15) for p in ((74 - 9.6 * i - 1.8, 3), (74 - 9.6 * i - 3, 6), (74 - 9.6 * i - 6.6, 6), (74 - 9.6 * i - 7.8, 3))] + [(-70, 3)]; be = cad(f"rotate(90)linear_extrude(26)polygon({[list(p) for p in pr]});", 12); add("courroie", bouge(be, (-104, 30, 0)), "caoutchouc", (0, 0, 0), "Brin de courroie (exemple)"); return R

# ================================================================ clés et cloches à filtre à huile
def cloches():
    F = "cles_filtre_huile"; R = []; add = lambda n, m, k, e, l: R.append((F, n, m, k, e, l)); o = (-62, 0, 0); D = 74.
    fi = cad(f"difference(){{union(){{cylinder(r1=36.5,r2=38,h=3);translate([0,0,2.9])cylinder(r=38,h=64);translate([0,0,66.8])cylinder(r1=38,r2=36,h=3);translate([0,0,69.7])cylinder(d={D / np.cos(np.pi / 14):.3f},h=17,$fn=14);translate([0,0,86.6])cylinder(r1=36.5,r2=30,h=4);}}}}", 60); add("filtre", bouge(fi, o), "bleu", (0, 0, 0), "Filtre à huile (exemple)"); add("f_texte", bouge(ann(38.05, 38.35, 22, 48, 60, .05), o), "encre_claire", (0, 0, 0), "Filtre à huile (exemple)")
    cl = cad(f"difference(){{union(){{cylinder(r=41,h=24);translate([0,0,23.9])cylinder(r1=41,r2=34,h=5);translate([0,0,28.8])cylinder(r=15,h=8);}}translate([0,0,-1])cylinder(d={(D + .4) / np.cos(np.pi / 14):.3f},h=20,$fn=14);translate([0,0,-1])cylinder(r=31,h=26);translate([-4.8,-4.8,-1])cube([9.6,9.6,60]);for(a=[0:60:359])rotate(a)translate([23.5,0,20])cylinder(r=5,h=20);}}", 60); add("cloche", bouge(cl, (-62, 0, 72.0)), "alu", (0, 0, 62), "Cloche à 14 pans, carré 3/8")
    B = (52, 40); t = np.radians(np.linspace(-62, 242, 60)); K = np.vstack([[(4, -52)], np.c_[34 * np.cos(t), 34 * np.sin(t)], [(-4, -52)]]); add("sangle", bouge(feuille(K, -.8, .8, 2, 24), (*B, 0)), "caoutchouc", (0, 0, 0), "Clé à sangle"); add("manche", bouge(cad("translate([0,-60,0])linear_extrude(26)offset(2)square([16,14],center=true);translate([0,-66,13])rotate([90,0,0])cylinder(r=9,h=92);", 32), (*B, 0)), "grip", (0, 0, 0), "Clé à sangle")
    g = cad("translate([0,0,46])difference(){cylinder(r=26,h=14);translate([-4.8,-4.8,-1])cube([9.6,9.6,60]);}for(a=[90,210,330])rotate(a){translate([19,-6,52])cube([22,12,5]);translate([37,-6,.1])cube([5,12,56.8]);translate([30,-6,.1])cube([8,12,4]);}", 48); add("griffes", bouge(g, (128, 38, 0)), "acier_noir", (0, 0, 0), "Clé à trois griffes, carré 3/8"); return R

# ================================================================ jauge d'épaisseur
def lames():
    F = "jauge_epaisseur"; R = []; V = [.05, .1, .15, .2, .25, .3, .4, .5, .6, .7, .8, .9, 1.]; B, T = [], []; n = len(V)
    for i, v in enumerate(V):
        a = 158 - 10.4 * i; z = 1.6 + .5 * i; B.append(tourner(cad(f"translate([0,0,{z}])linear_extrude(.38)difference(){{union(){{translate([0,-6.3])square([92,12.6]);translate([92,0])circle(6.3);circle(6.3);}}circle(2.6);}}", 24), a)); s = ecrit(f"{v:.2f}".replace(".", ","), 6, 76, -3, z + .4); s = s if a < 90 else (np.c_[152 - s[0][:, 0], -s[0][:, 1], s[0][:, 2]], s[1]); T.append(tourner(s, a))
    h = 1.6 + .5 * n + .05; j = lambda z: cad(f"translate([0,0,{z}])rotate(-90)linear_extrude(1.4)difference(){{hull(){{circle(8);translate([98,0])circle(8);}}circle(2.6);translate([92,0])circle(3);}}", 32); R += [(F, "lames", reunir(*B), "chrome", (0, 0, 0), "Lames graduées de 0,05 à 1,00 mm"), (F, "valeurs", reunir(*T), "encre", (0, 0, 0), "Lames graduées de 0,05 à 1,00 mm"), (F, "j1", j(.05), "acier_noir", (0, 0, 0), "Monture"), (F, "j2", j(h), "acier_noir", (0, 0, 30), "Monture")]
    R.append((F, "vis", reunir(cyl_(2.5, h + 1.4, n=20, ch=.2), bouge(molette(6, 3.4, 14, .5), (0, 0, h + 1.45))), "laiton", (0, 0, 56), "Vis de serrage")); return R

# ================================================================ comparateur sur socle magnétique
def comparateur():
    F = "comparateur"; R = []; add = lambda n, m, k, e, l: R.append((F, n, m, k, e, l)); so = cad("difference(){translate([-30,-25,0])cube([60,50,52]);translate([-4,-30,-1])cube([8,60,14]);translate([-23,-30,46])cube([5,60,10]);}", 24); add("socle", bouge(so, (-60, 0, 0)), "acier_noir", (0, 0, 0), "Socle magnétique"); add("levier", bouge(suivant(reunir(cyl_(11, 5, n=36), bouge(pave((0, 6, 7), (6, 22, 5), 1), (0, 0, 0))), (0, -25.05, 30), (0, -1, 0)), (-60, 0, 0)), "rouge", (0, -26, 0), "Levier d'aimantation")
    add("colonne", bouge(cyl_(6, 168, n=32), (-60, 0, 52.05)), "chrome", (0, 0, 0), "Colonne et bras articulé"); H = 176.; x = 52.
    no = cad(f"difference(){{translate([-12,-11,-11])cube([24,22,22]);cylinder(r=6.05,h=60,center=true);}}translate([0,-19,0])rotate([90,0,0])difference(){{cylinder(r=11,h=16,center=true);cylinder(r=5.05,h=30,center=true);rotate([0,90,0])cylinder(r=4.05,h=60,center=true);}}", 32)
    add("noix", bouge(no, (-60, 0, H)), "acier_noir", (0, 0, 0), "Colonne et bras articulé"); add("bras", suivant(cyl_(4, 112, n=24), (-68, -19, H), (1, 0, 0)), "chrome", (0, 0, 0), "Colonne et bras articulé"); add("serre", suivant(molette(10, 9, 14), (-60, -27.1, H), (0, -1, 0)), "grip", (0, 0, 0), "Colonne et bras articulé")
    # comparateur : cadran vertical, face vers le lecteur (-b), touche vers le bas
    r = 29.; zc = 108.; yb = -19.; P = lambda M: suivant(M, (x, yb - 9, zc), (0, -1, 0)); e = (0, -58, 0); L = "Comparateur à cadran, 0,01 mm"; bo = cad("difference(){cylinder(r=29,h=20);translate([0,0,2.5])cylinder(r=27.4,h=60);}translate([0,-27.5,9])rotate([90,0,0])cylinder(r=4,h=22);translate([0,27,9])rotate([-90,0,0])cylinder(r=4,h=9);", 60)
    add("boitier", P(bo), "chrome", e, L); cd = secteur([(1.2, 13), (27.2, 13), (27.2, 14), (1.2, 14)], n=64); N = []
    for i in range(100): u = np.array([np.sin(2 * np.pi * i / 100), np.cos(2 * np.pi * i / 100)]); N.append(trait([tuple(u * (25.6 - (4.6 if i % 10 == 0 else 3.4 if i % 5 == 0 else 2.2))), tuple(u * 25.6)], .5 if i % 10 == 0 else .28, 14.02))
    for i in range(10): u = np.array([np.sin(2 * np.pi * i / 10), np.cos(2 * np.pi * i / 10)]); N.append(ecrit(str(i * 10), 4.4, *(u * 17.2 - [0, 2.2]), 14.02))
    N.append(ecrit("0,01 mm", 3.2, 0, -10.5, 14.02)); add("cadran", P(cd), "cadran", e, L); add("encre", P(reunir(*N)), "encre", e, L); ai = reunir(cad("translate([0,0,15.4])rotate(-43)linear_extrude(.6)polygon([[-1,-7],[1,-7],[.35,23],[-.35,23]]);", 12), cyl_(2.4, 2.75, (0, 0, 14.05), n=20)); add("aiguille", P(ai), "rouge", e, L)
    add("lunette", P(secteur([(29.1, 14), (31, 14), (31, 21), (30, 22), (27.6, 22), (26, 20.1), (29.1, 20.1)], n=100, mod=lambda R, z, t: np.where(R > 30.5, R - .3 * (1 - np.cos(50 * t)), R))), "acier", e, "Lunette tournante de mise à zéro")
    zt = zc - 49.5; add("touche", reunir(suivant(cyl_(2.2, 20, n=20), (x, yb - 18, zt - .05), (0, 0, -1)), bille_((x, yb - 18, zt - 21.4), 2)), "acier_noir", e, "Touche"); tp = zt - 23.4; add("capuchon", suivant(molette(5, 6, 12), (x, yb - 18, zc + 36.05), (0, 0, 1)), "acier_noir", e, L)
    add("oreille", reunir(suivant(cyl_(6, 8.8, n=28), (x, yb - 8.95, zc), (0, 1, 0)), cad(f"translate([{x},{yb},{zc}])difference(){{translate([-7,-.1,-8])cube([14,9,{H - zc + 16}]);translate([0,0,{H - zc}])rotate([0,90,0])cylinder(r=4.05,h=60,center=true);}}translate([{x},{yb},{zc}])difference(){{translate([-7,-8.9,{H - zc - 9}])cube([14,9,17]);translate([0,0,{H - zc}])rotate([0,90,0])cylinder(r=4.05,h=60,center=true);}}", 28)), "acier_noir", (0, 0, 0), "Colonne et bras articulé")
    pc_ = cad(f"translate([{x},{yb - 18},0]){{cylinder(r=24,h={tp - 12});translate([0,0,{tp - 12.1}])cylinder(r=16,h=12.05);}}", 60); add("piece", pc_, "acier", (0, 0, 0), "Pièce contrôlée (exemple)"); return R
def bille_(o, r): return bouge(secteur([(r * np.sin(a), -r * np.cos(a)) for a in np.linspace(0, np.pi, 9)], n=16), o)

# ================================================================ endoscope : pièces de la vue diagnostic, sans la tête agrandie
def endoscope():
    d = pickle.load(open(os.path.expanduser("~/.cache/outillage_diagnostic_formes.pkl"), "rb"))["endoscope"]; Z = {"dos": 36, "accu": 44, "circuit": 58, "puces": 58, "metal": 58, "pistes": 58, "face": 84, "touches": 84, "molette": 84}; R = []
    for f, n, m, k, _, l in d:
        if n not in ("sonde", "tete", "tete_v", "miroir") and not n.startswith("g_"): R.append((f, n, m, "@" + (k if k == "acier_poli" else "outillage_diagnostic_" + k), (0, 0, 70 if n == "dalle" or n.startswith("t_") else Z.get(n, 0)), l))
    C = [(0, 119, 18), (0, 134, 17), (22, 152, 10), (52, 136, 4.6), (62, 90, 4.3), (62, 20, 4.3), (62, -55, 4.3)]; l = "Sonde semi-rigide et tête de caméra"
    return R + [("endoscope", "sonde", cable(C, 3.6, 10, 70), "caoutchouc", (0, 0, 0), l), ("endoscope", "tete", suivant(secteur([(3, 0), (4.25, 0), (4.25, 22), (3.4, 22), (3.4, 20.5), (.05, 20.5), (.05, 3), (3, 3)], n=32), (62, -52.5, 4.3), (0, -1, 0)), "chrome", (0, 0, 0), l), ("endoscope", "del", suivant(reunir(*[bouge(cyl_(.7, .5, n=10, ch=.1), (2.3 * np.cos(t), 2.3 * np.sin(t), 20.5)) for t in np.arange(6) * np.pi / 3], cyl_(1.1, .6, (0, 0, 20.5), n=16, ch=.1)), (62, -52.5, 4.3), (0, -1, 0)), "encre_claire", (0, 0, 0), l)]

# ================================================================ panneaux explicatifs (éclaté seulement)
def demi(P, k, o, n=48):
    """demi-pièce de révolution couchée sur le panneau, plan de coupe vers le haut ; axe vers le fond"""
    M = secteur(P, 0, 180, n); q = M[0] * k; return np.c_[q[:, 0], q[:, 2], -q[:, 1]] + o, M[1]
def demi_a(P, k, o, n=48): M = demi(P, k, (0, 0, 0), n); q = M[0]; return np.c_[q[:, 1], -q[:, 0], q[:, 2]] + o, M[1]
def spires(r, f, z0, z1, n, k, o, axe="b"):
    """ressort coupé : demi-spires sous le plan de coupe"""
    S = []
    for i in range(n):
        a = np.linspace(0, np.pi, 14); p = (z1 - z0 - 2 * f) / max(n - .5, 1); z = z0 + f + p * i + p * .5 * a / np.pi; C = np.c_[r * np.cos(a), z, -r * np.sin(a)] * k
        if axe == "a": C = np.c_[C[:, 1], -C[:, 0], C[:, 2]]
        S.append(sens(tube(C + o, f * k, 10)))
    return reunir(*S)
def plat(txt, z, h, n=24): return cad(f"translate([0,0,{z}])linear_extrude({h}){{{txt}}}", n)
def pastille(t, x, y, z, r=9.): return (bouge(secteur([(.05, z), (r, z), (r, z + .8), (.05, z + .8)], n=32), (x, y, 0)), ecrit(t, r * 1.15, x, y - r * .57, z + .85))
def panneau_clapet():
    F = "compressiometre_essence"; l = "Écorché agrandi : clapet de retenue"; R = []; add = lambda n, m, k: R.append((F, "g_c_" + n, m, k, (0, 0, 0), l)); X, Y, W, H = -575., -505., 330., 250.; k = 3.5; add("fond", plaque(X, X + W, Y, Y + H, .05, 5, 7, .8), "panneau"); T = []
    for i, (yc, dz, t) in enumerate(((Y + 187, 3.2, "1  LA PRESSION MONTE : le clapet s'ouvre"), (Y + 62, 0, "2  ELLE RETOMBE : le clapet garde le maximum"))):
        o = np.array([X + 80., yc, 5.05 + 10 * k]); s = str(i); C = demi_a(embout14(), k, o); add("corps" + s, C, "tube_coupe"); add("flex" + s, demi_a([(1.8, -14), (5.6, -14), (5.6, -.05), (1.8, -.05)], k, o), "caoutchouc"); add("siege" + s, demi_a(CLAPET["siege"], k, o), "laiton"); q = o - [dz * k, 0, 0]; add("clapet" + s, demi_a(CLAPET["obturateur"], k, q), "rouge"); add("joint" + s, demi_a(CLAPET["joint"], k, q), "caoutchouc"); add("ressort" + s, spires(2.4, .38, 23.1, 31.1 - dz, 4, k, o, "a"), "ressort")
        T.append(ecrit(t, 12.5, X + 14, yc - 53, 5.02, "g", W - 28)); z = o[2] + 1
        if i == 0: add("air", reunir(fleche([(X + W - 8, yc), (X + W - 52, yc)], 13, z), fleche([(X + 56, yc), (X + 14, yc)], 13, z)), "air")
        else: add("garde", fleche([(X + 14, yc), (X + 40, yc)], 11, z), "air")
    T += [m for y in (Y + 187, Y + 62) for m in (ecrit("vers le cadran", 9, X + 14, y - 33, 5.02, "g"), ecrit("côté cylindre", 9, X + W - 12, y - 33, 5.02, "d"))]; add("texte", reunir(*T), "encre"); return R
def panneau_fuites():
    F = "testeur_fuites"; l = "Schéma : où s'échappe l'air selon le défaut"; R = []; X, Y, W, H = -235., -505., 470., 290.; add = lambda n, m, k: R.append((F, "g_f_" + n, bouge(m, (X, Y, 0)), k, (0, 0, 0), l)); add("fond", plaque(0, W, 0, H, .05, 5, 7, .8), "panneau"); z = 5.05; cx = 345
    hu = lambda P, r: "".join(f"hull(){{translate([{a[0]},{a[1]}])circle({r});translate([{b[0]},{b[1]}])circle({r});}}" for a, b in zip(P[:-1], P[1:]))
    # bloc : chemises, chambres d'eau, carter
    add("bloc", plat("".join(f"translate([{cx},0])scale([{s},1])difference(){{polygon([[45,14],[45,128],[80,128],[80,14]]);translate([53,58])square([15,71]);}}" for s in (-1, 1)), z, 14), "fonte"); add("eau", plat("".join(f"translate([{cx + s * 60.5 - 7.3},58.2])square([14.6,69.8]);" for s in (-1, 1)) + "".join(f"translate([{cx + s * 60.5 - 5},131.8])square([10,26]);" for s in (-1, 1)), z, 6), "eau")
    add("joint", plat(f"translate([{cx - 80},128.2])square([34.8,3.4]);translate([{cx + 45.2},128.2])square([13,3.4]);translate([{cx + 63},128.2])square([17,3.4]);", z, 15), "orange")
    pa = lambda s: [(cx + s * 25, 150), (cx + s * 27, 164), (cx + s * 40, 176), (cx + s * 92, 182)]
    cl = f"difference(){{translate([{cx - 80},131.8])square([160,78]);polygon([[{cx - 45},131],[{cx + 45},131],[{cx + 40},139],[{cx - 40},139]]);{hu(pa(1), 10.5)}{hu(pa(-1), 10.5)}for(s=[-1,1]){{translate([{cx}+s*25-13.4,138])square([26.8,8]);translate([{cx}+s*25-2.7,150])square([5.4,90]);translate([{cx}+s*60.5-5.2,131])square([10.4,27]);}}translate([{cx - 5.2},130])square([10.4,90]);}}"; add("culasse", plat(cl, z, 14), "alu")
    so = lambda s: f"translate([{cx + s * 25},0]){{polygon([[-13,139.2],[13,139.2],[13,142],[4,149],[2.4,154],[2.4,226],[-2.4,226],[-2.4,154],[-4,149],[-13,142]]);translate([-11,222])square([22,5]);}}"; add("soupapes", plat(so(1) + so(-1), z, 12), "acier"); add("ressorts", plat("".join(f"translate([{cx + s * 25 + t * 6.6 - 2},{210.5 + 4 * i}])circle(1.6);" for s in (-1, 1) for t in (-1, 1.6) for i in range(3)), z, 10), "ressort")
    add("piston", plat(f"difference(){{translate([{cx - 44},66])square([88,60]);for(y=[117,108,98])for(s=[-1,1])translate([{cx}+s*42-3,y])square([6,4]);translate([{cx},84])circle(9);translate([{cx - 30},60])square([60,16]);}}", z, 12), "alu"); add("segments", plat("".join(f"translate([{cx + s * 42.1 - 2.7},{y + .3}])square([5.4,3.4]);" for y in (117, 108, 98) for s in (-1, 1)), z, 13), "acier_noir"); add("bielle", plat(f"translate([{cx},84])circle(8.7);translate([{cx - 7},18])square([14,60]);", z, 9), "acier")
    # circuit d'air : détendeur, manomètre 1, étrangleur, manomètre 2, flexible
    y = 206; add("air", reunir(plat(f"translate([24,{y - 5}])square([102,10]);translate([126,{y - 1.3}])square([18,2.6]);translate([144,{y - 5}])square([80,10]);{hu([(220, y), (226, 240), (240, 252), (cx - 30, 252), (cx - 8, 250), (cx, 238), (cx, 144)], 3.6)}", z, 5), plat(f"polygon([[{cx - 43},126.3],[{cx + 43},126.3],[{cx + 43.5},131.5],[{cx + 40},138.4],[{cx - 40},138.4],[{cx - 43.5},131.5]]);", z, 6)), "air")
    add("tube", plat(f"for(s=[-1,1]){{translate([50,{y}+s*7.6-2.5])square([170,5]);}}polygon([[124,{y + 5.1}],[146,{y + 5.1}],[141,{y + 1.5}],[129,{y + 1.5}]]);polygon([[124,{y - 5.1}],[146,{y - 5.1}],[141,{y - 1.5}],[129,{y - 1.5}]]);", z, 12), "laiton"); add("detendeur", reunir(plat(f"translate([34,{y - 14}])square([16,28]);", z, 14), plat(f"translate([37,{y + 14}])square([10,8]);translate([32,{y + 21}])square([20,14]);", z, 11)), "rouge")
    for i, (x, v, k) in enumerate(((88, "100 %", 100), (182, "80 %", 80))):
        add(f"m{i}", reunir(bouge(secteur([(.05, z), (25, z), (25, z + 8), (22.5, z + 8), (22.5, z + 6), (.05, z + 6)], n=48), (x, y + 38, 0)), plat(f"translate([{x - 4},{y + 10.2}])square([8,6]);", z, 7)), "acier_noir"); add(f"c{i}", bouge(secteur([(.05, z + 6.05), (22.3, z + 6.05), (22.3, z + 6.6), (.05, z + 6.6)], n=48), (x, y + 38, 0)), "cadran"); a = np.radians(225 - 2.7 * k); u = np.array([np.cos(a), np.sin(a)]); add(f"a{i}", trait([(x - u[0] * 4, y + 38 - u[1] * 4), (x + u[0] * 17, y + 38 + u[1] * 17)], 1.8, z + 7), "rouge"); add(f"v{i}", ecrit(v, 8.5, x, y + 21.5, z + 7), "encre")
    c = z + 15.2; fl = [("ech", [(cx + 25, 157), (cx + 32, 172), (cx + 46, 178), (cx + 116, 184)]), ("adm", [(cx - 25, 157), (cx - 32, 172), (cx - 46, 178), (cx - 104, 184)]), ("car", [(cx + 42, 124), (cx + 42, 40)]), ("eau", [(cx - 38, 131), (cx - 60, 131), (cx - 60, 152)])]
    add("fleches", reunir(*[fleche(P, 8, c) for _, P in fl]), "rouge"); pt = [("1", cx + 104, 200), ("2", cx - 96, 166), ("3", cx + 26, 40), ("4", cx - 92, 144)]; Q = [pastille(t, a, b, c) for t, a, b in pt]; tx = [("1", "Échappement : soupape d'échappement"), ("2", "Admission : soupape d'admission"), ("3", "Bouchon d'huile : segments, cylindre"), ("4", "Bulles dans l'eau : joint de culasse")]
    Q += [pastille(t, 22, 112 - 26 * i, 5.05) for i, (t, _) in enumerate(tx)]; add("pastilles", reunir(*[q[0] for q in Q]), "rouge"); add("numeros", reunir(*[q[1] for q in Q]), "encre_claire")
    add("texte", reunir(*[ecrit(s, 10.5, 38, 107 - 26 * i, 5.02, "g", 205) for i, (_, s) in enumerate(tx)], ecrit("OÙ L'AIR S'ÉCHAPPE :", 12, 14, 134, 5.02, "g"), ecrit("20 % DE FUITE", 12, 14, 158, 5.02, "g"), ecrit("détendeur", 8.5, 42, 180, 5.02), ecrit("étrangleur", 8.5, 135, 180, 5.02), ecrit("Piston au point mort haut, soupapes fermées", 9.5, 14, 12, 5.02, "g", 225)), "encre"); return R
def panneau_soupape():
    F = "leve_soupapes"; l = "Écorché agrandi : sortir les demi-lunes"; R = []; X, Y, W, H = 245., -505., 330., 290.; add = lambda n, m, k: R.append((F, "g_s_" + n, m, k, (0, 0, 0), l)); add("fond", plaque(X, X + W, Y, Y + H, .05, 5, 7, .8), "panneau"); k = 2.3; T = []; h = 5.05 + 20 * k
    for i, d in enumerate((0., 9.)):
        o = np.array([X + 84. + 162 * i, Y + 54, h]); s = str(i); D = lambda P, q=0.: demi(P, k, o + [0, q * k, 0])
        add("culasse" + s, D([(6.1, 0), (20, 0), (20, 12), (6.1, 12)]), "alu"); add("guide" + s, D([(3.1, 0), (6, 0), (6, 20), (3.1, 20)]), "laiton"); add("tige" + s, D([(.05, 0), (3, 0), (3, 62), (2.3, 62.8), (2.3, 64.6), (3, 65.4), (3, 69.4), (2.4, 70), (.05, 70)]), "acier"); add("ressort" + s, spires(12.4, 1.7, 12.1, 56 - d, 5, k, o), "ressort")
        add("coupelle" + s, D([(4.3, 53), (10.4, 53), (10.4, 56), (15, 56), (15, 59), (8.8, 60.5), (8.8, 67), (6.4, 67)], -d), "acier_noir")
        de = [(3.05, 56), (4.35, 56), (6.2, 66.4), (3.05, 66.4), (3.05, 65.2), (2.5, 64.5), (2.5, 63), (3.05, 62.3)]
        if i == 0: add("demi" + s, D(de), "rouge")
        else:
            add("demi1", reunir(*[bouge((lambda A: (np.c_[A[0][:, 0], A[0][:, 2], -A[0][:, 1]] * k, A[1]))(secteur(de, a0, a1, 40)), o + [t * k, 1.5 * k, 0]) for a0, a1, t in ((4, 86, 4.2), (94, 176, -4.2))]), "rouge")
            add("cloche", D([(11.5, 59.9 + 0), (14.4, 59.3), (14.4, 87), (11.5, 87)], -d + .1), "chrome"); add("poussee", reunir(*[fleche([(o[0] + t * 13 * k, o[1] + 78 * k + 24), (o[0] + t * 13 * k, o[1] + 78 * k + 4)], 10, h + 1) for t in (-1, 1)]), "rouge")
        T += [ecrit(("1  VERROUILLÉ", "2  LIBÉRÉ")[i], 13, o[0], Y + 30, 5.02), ecrit(("le cône serre les demi-lunes", "ressort comprimé, sortir à l'aimant")[i], 9, o[0], Y + 13, 5.02, "c", 152)]
    add("texte", reunir(*T), "encre"); return R

ENS = [calage, collier, cloches, comparateur, essence, fuites, diesel, pince, lames, leve, tension, endoscope, panneau_clapet, panneau_fuites, panneau_soupape, etabli]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; S, G = {}, {}
    for f in ENS:
        k = f.__name__; F = f"{RC}/{k}.pkl"
        if not os.path.exists(F) or any(k.startswith(v) for v in voulu): t = time.time(); r = f(); pickle.dump(r, open(F, "wb")); print(f"{k}: {sum(len(x[2][1]) for x in r)} triangles, {time.time() - t:.0f} s", flush=True)
        (a, b), (a1, b1) = LIEU.get(k, ((0, 0), (0, 0)))
        for p, n, m, mat, e, l in pickle.load(open(F, "rb")):
            S[f"om_{k}_{n}"] = poser(m, a, b, 0); g = {"call": f"om_{k}_{n}();", "mat": mat[1:] if mat[0] == "@" else f"{TH}_{mat}", "explode": vers(e[0] + a1 - a, e[1] + b1 - b, e[2])}
            if l: g["label"] = l
            if n.startswith("g_"): g["variante"] = True
            G.setdefault(p, []).append(g)
    print("total", sum(len(m[1]) for m in S.values()), "triangles")
    open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write(f"// Fichier produit par outils/{TH}_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()))
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json"); d = json.load(open(J))
    for p in d["pieces"]: p["geo"] = G.pop(p["id"]); p["explode"] = [0, 0, 0]
    assert not G, G.keys(); open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
