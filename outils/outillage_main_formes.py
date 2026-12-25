#!/usr/bin/env python3
"""Outils à main et servante (vue « outillage_main ») : écrit scad/outillage_main_formes.scad et la géométrie (« geo ») du manifeste.

    COEURS=0,1 python3 outils/outillage_main_formes.py            # pièces du cache comprises
    COEURS=0,1 python3 outils/outillage_main_formes.py pinces     # refait seulement les ensembles dont le nom commence ainsi
    ... --calcul                                                  # remplit le cache sans écrire la vue

Cinq modules de mousse à l'échelle 1 posés sur l'établi (z = 0), servante à l'échelle 1/3 derrière eux ; à l'éclaté seulement,
la tête du cliquet agrandie 3 fois et les empreintes agrandies 5 fois. Repère : a à droite, b vers le fond, c vers le haut (mm)."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module, compact
from outillage_outils import *
ICI = os.path.dirname(os.path.abspath(__file__)); RC = os.path.expanduser("~/.cache/outillage_main"); TH = "outillage_main"; os.makedirs(RC, exist_ok=True)
LM = 390.; LIEU = {"cles": (-443, -75), "cliquets": (-259, -75), "tournevis": (-66, -75), "pinces": (154, -75), "frappe": (404, -75), "servante": (0, 235)}
CB = 10.1                                                                                                       # dessus du fond coloré de la mousse
pc = lambda t: "[" + ",".join("[%.3f,%.3f]" % tuple(x) for x in t) + "]"
hexa = lambda x, y, s, a0=0.: np.max([np.abs(x * np.cos(a) + y * np.sin(a)) for a in np.radians([a0, a0 + 60, a0 + 120])], axis=0) - s / 2
def module(nom, W, T, prises=(), marques=()):
    """T : (fiche, morceau, maillage posé, matériau, montée, étiquette) ; ajoute la mousse et les cotes imprimées"""
    f, h = mousse(W, LM, [t[2] for t in T], prises=prises); la = "Module de mousse : " + nom; R = [("mousses", "fond", f, "mousse_rouge", (0, 0, 0), la), ("mousses", "dessus", h, "mousse_noire", (0, 0, 38), la)]
    if marques: R.append(("mousses", "cotes", reunir(*[ecrit(x, k, a, b, 30.02, e=.2) for x, k, a, b in marques]), "encre_claire", (0, 0, 38), la))
    return R + [(p, n, m, k, (0, 0, e) if np.isscalar(e) else e, l) for p, n, m, k, e, l in T]

# ================================================================ clés mixtes
def cle(s, L):
    """clé mixte à œil 12 pans incliné de 15° ; fourche inclinée de 15° vers +b ; centre au milieu, dessous à c = 0"""
    Ro, Rr = 1.04 * s + 1, .76 * s + .9; eo, er = .3 * s + 2, .44 * s + 3; l = L - Ro * .72 - Rr; y0 = -L / 2 + Rr; y1 = y0 + l; w = .3 * s + .8; c, d = np.cos(np.radians(15)), np.sin(np.radians(15)); zr = .5 * Rr * d
    def f(p):
        a, b, z = p.T; u, v = a * c + (b - y1) * d, -a * d + (b - y1) * c
        te = arrondi2(np.maximum(np.hypot(u, v) - Ro, v - .68 * s), np.abs(z) - eo / 2, 1); t = np.clip((b - y0) / l, 0, 1)
        co = np.maximum(arrondi2(np.abs(a) - w * (.92 + .16 * t), np.abs(z) - eo * .42, 1.4), np.abs(b - (y0 + y1) / 2) - l / 2)
        ra = -np.minimum(np.minimum(w * .55 - np.abs(a), np.abs(z) - eo * .42 + .55), l * .3 - np.abs(b - (y0 + y1) / 2)); co = np.maximum(co, -ra)
        bb, zz = (b - y0) * c + (z - zr) * d, -(b - y0) * d + (z - zr) * c; an = arrondi2(np.hypot(a, bb) - Rr, np.abs(zz) - er / 2, 1.2)
        d_ = uni(3, te, co, an); return np.maximum(np.maximum(d_, -np.maximum(np.abs(u) - s / 2 - .1, -v - .5 * s)), -np.minimum(hexa(a, bb, s + .2), hexa(a, bb, s + .2, 30)))
    P, T = mouler(f, (-Ro - 1, -L / 2 - 1, -er - 3), (Ro + 1, L / 2 + Ro * .4, er + 4), max(.7, s * .058), .03, 50); return P - [0, 0, P[:, 2].min()], T
CLES = [(8, 120), (10, 140), (13, 170), (15, 190), (17, 210), (19, 232)]
def cles():
    T, Q, a, pr = [], [], -80.5, []
    for i, (s, L) in enumerate(CLES):
        r = 1.04 * s + 1; a += r + (1.2 if i else 0); b = -(LM - L) / 2 + 26; T.append(("cles_mixtes", f"cle{s}", bouge(cle(s, L), (a, b, CB)), "chrome", 74 + 9 * i, f"Clé mixte de {s} mm"))
        Q.append((str(s), 8, a, b - L / 2 - 14)); pr.append((a, b, 8.5)); a += r - .33 * s
    return module("clés mixtes", 172, T, pr, Q)

# ================================================================ cliquets, douilles, rallonge, cardan
Rg, ZT = 12.5, 19.5
def mecanisme(k=1., sq=12.5, manche=None, dents=72):
    """cliquet, carré vers +c, centre du carré à l'origine, manche vers -b. Pièces : corps, roue, plaque, anneau, rochet, ressort, inverseur"""
    q = sq / k; z = ZT; tete = lambda x, y, r, r2, y2: uni(4, np.hypot(x, y) - r, barre(np.c_[x, y, 0 * x], (0, 0, 0), (0, y2, 0), r * .8, r2)); L = manche / k if manche else 46.
    def corps(p):
        x, y, c = p.T; t = arrondi2(tete(x, y, 20, 12.5, -25), np.abs(c - z / 2) - z / 2, 1.8); m = barre(p, (0, -24, z / 2), (0, -60, z / 2), 9.6, 6.6)
        t = uni(5, t, m) if not manche else uni(5, t, m, barre(p, (0, -50, z / 2), (0, -L + 34, z / 2), 6.6, 6.6))
        if not manche: t = np.maximum(t, -L - y)
        cav = np.minimum(np.hypot(x, y) - Rg - .35, np.maximum(np.abs(x) - 9, np.maximum(-y - 17.2, y))); cav = np.maximum(cav, 3.5 - c)
        cou = np.maximum(tete(x, y, 14.8, 8.2, -15), 15.2 - c); inv = np.hypot(x, y + 18.6) - 4.2
        return np.maximum(np.maximum(np.maximum(t, -cav), -cou), -np.maximum(inv, c - 15.2))
    C = mouler(corps, (-21, -L - 1 if not manche else -L + 27, -1), (21, 21, z + 1), 1. if manche else .75, .02 if manche else .008, 60)
    A = np.arange(2 * dents) * np.pi / dents; ro = [((Rg if i % 2 == 0 else Rg - .75) * np.cos(a), (Rg if i % 2 == 0 else Rg - .75) * np.sin(a)) for i, a in enumerate(A)]
    D = {"corps": C, "roue": cad(f"translate([0,0,3.8])linear_extrude(11.2)polygon({pc(ro)});translate([0,0,14.9])cylinder(r=10,h=6);intersection(){{translate([0,0,20.8+7.7])cube([{q},{q},15.6],center=true);translate([0,0,20])cylinder(r1={q}*.67+8,r2={q}*.67,h=16.3);}}translate([{q}/2-1.1,0,29.5])sphere(r=2);", 28)}
    dent = "rotate([0,0,180])"; D["plaque"] = cad("translate([0,0,15.4])linear_extrude(1.9)difference(){hull(){circle(14.5);translate([0,-15])circle(7.9);}circle(10.3);}", 56)
    D["anneau"] = cad("translate([0,0,17.5])linear_extrude(1.2)difference(){circle(14.6);circle(12.4);translate([0,-14])square([9,8],center=true);}translate([0,0,17.5])for(s=[-1,1])translate([s*6,-12.2,0])difference(){cylinder(r=1.9,h=1.2);translate([0,0,-1])cylinder(r=.8,h=4);}", 56)
    if not manche:
        ro2 = [(x * 1.012, y * 1.012) for x, y in ro]
        D["rochet"] = cad(f"translate([0,0,4])linear_extrude(10.8)difference(){{intersection(){{translate([-8.4,-15.4])square([16.8,6]);translate([0,-8.2])circle(10.4);}}polygon({pc(ro2)});translate([0,-15.6])circle(1.9);}}", 40)
        D["ressort"] = base(helice(1.35, .28, 0, .62, 5), (0, -14.0, 9.4), (1, 0, 0), (0, 0, 1), (0, -1, 0))
    D["inverseur"] = cad("difference(){translate([0,-18.6,-.4])cylinder(r=3.9,h=15);translate([0,-14,9.4])rotate([90,0,0])cylinder(r=1.8,h=5);}translate([0,-18.6,-4.4])linear_extrude(4)hull(){circle(5.2);translate([0,15])circle(3);}", 32)
    if manche: D["poignee"] = suivant(secteur([(6.7, 0), (10.5, 0), (13, 5), (12.6, 20), (11.4, 45), (12.6, 72), (11.6, 84), (6.7, 86)], n=36, mod=lambda R, Z, t: np.where((R > 9) & (Z > 8) & (Z < 78), R - .5 - .5 * np.cos(9 * t), R)), (0, -L, z / 2), (0, 1, 0))
    return {n: (m[0] * k, m[1]) for n, m in D.items()}
def douille(s, D1, D2, H, sq, pans=6):
    """douille debout, ouverture de vissage vers le haut"""
    he = f"circle(d={s + .15}/cos(30),$fn=6);" + (f"rotate(30)circle(d={s + .15}/cos(30),$fn=6);" if pans == 12 else ""); p = min(H * .45, s * .75 + 3); m = H * .52
    return cad(f"difference(){{rotate_extrude()polygon([[0,0],[{D2 / 2 - .6},0],[{D2 / 2},.6],[{D2 / 2},{H * .2}],[{D2 / 2 - .5},{H * .22}],[{D2 / 2 - .5},{H * .28}],[{D2 / 2},{H * .3}],[{D2 / 2},{m - 2}],[{D1 / 2},{m + 1}],[{D1 / 2},{H - .8}],[{D1 / 2 - .8},{H}],[0,{H}]]);translate([0,0,{H - p}])linear_extrude({p + 1}){he}translate([0,0,{H - 1}])cylinder(d1={s},d2={s * 1.17 + 1},h=1.01);translate([0,0,-1])linear_extrude({H * .42})square({sq + .2},center=true);translate([0,0,-1])cylinder(d={sq * .8},h={H});}}", 32)
def male(q, z, h): return f"translate([0,0,{z}])intersection(){{translate([-{q / 2},-{q / 2},0])cube([{q},{q},{h}]);cylinder(r1={q * .67 + h * .8},r2={q * .67},h={h});}}translate([{q / 2} -{q * .09},0,{z + h * .55}])sphere(r={q * .16},$fn=14);"
DOUILLES = [("1/2", 12.7, 38, -172, 11, [(13, 19, 22), (17, 24, 23), (19, 26.6, 24), (21, 28.5, 25), (24, 32, 26)]), ("3/8", 9.7, 30, -134, 9, [(10, 14.6, 17), (12, 17.3, 17), (13, 18.4, 17.6), (14, 19.6, 17.6), (16, 21.8, 18), (17, 23.4, 18)]), ("1/4", 6.5, 25, -104, 7, [(5, 7.8, 12), (5.5, 8.4, 12), (6, 9.2, 12), (7, 10.6, 12), (8, 11.8, 12), (10, 14.4, 13), (12, 16.8, 14)])]
def cliquets():
    T, Q, pr = [], [], []
    for n, k, sq, L, a, e in (("1/2", 1., 12.5, 250, -72, 120), ("3/8", .8, 9.5, 200, -30, 106), ("1/4", .58, 6.3, 145, 5, 92)):
        m = mecanisme(k, sq, L); o = (a, 184 - 20 * k, CB + 4.45 * k); la = f"Cliquet carré {n} pouce (72 dents)"; i = n[-1]
        T += [("cliquet", f"c{i}_acier", bouge(reunir(m["corps"], m["roue"]), o), "chrome", e, la), ("cliquet", f"c{i}_plaque", bouge(reunir(m["plaque"], m["inverseur"], m["anneau"]), o), "acier_noir", e, la), ("cliquet", f"c{i}_manche", bouge(m["poignee"], o), "grip", e, la)]; pr.append((a, 184 - 20 * k - L * .42, 10 * k + 6))
    Z = suivant(cad("difference(){cylinder(r=11,h=20);translate([-6.35,-6.35,-1])cube([12.7,12.7,16]);}translate([0,0,19.9])cylinder(r1=9,r2=6.6,h=6);translate([0,0,25])cylinder(r=6.6,h=74);translate([0,0,98.9])cylinder(r1=6.6,r2=8.6,h=5);translate([0,0,103.8])cylinder(r=8.6,h=5);" + male(12.5, 108.7, 16.2), 40), (43, 58, CB + 11), (0, 1, 0)); T.append(("rallonges", "rallonge", Z, "chrome", 84, "Rallonge 1/2 pouce de 125 mm"))
    fo = lambda t: f"difference(){{union(){{{t}translate([0,0,14])intersection(){{cylinder(r=11,h=20);translate([-11,-5.2,0])cube([22,10.4,20]);translate([-30,0,8])rotate([0,90,0])cylinder(r=6.8,h=60);}}}}translate([-5.4,-20,17])cube([10.8,40,30]);translate([-20,0,24])rotate([0,90,0])cylinder(r=2.4,h=40);}}"
    ax = suivant(cad(f"{fo('difference(){cylinder(r=11,h=17);translate([-6.35,-6.35,-1])cube([12.7,12.7,14]);}')}", 36), (74, 74, CB + 11), (0, 1, 0)); bx = suivant(cad(f"translate([0,0,48])rotate([180,0,90]){fo('cylinder(r=11,h=17);mirror([0,0,1])' + '{' + male(12.5, 0, 16.2) + '}')}", 36), (74, 74, CB + 11), (0, 1, 0)); cx = suivant(cad("translate([0,0,24]){cube(10.2,center=true);for(a=[0,90])rotate([0,90,a])cylinder(r=2.3,h=21.4,center=true);}", 20), (74, 74, CB + 11), (0, 1, 0))
    T += [("rallonges", "cardan", reunir(ax, bx), "chrome", 84, "Cardan 1/2 pouce"), ("rallonges", "croix", cx, "acier_noir", 84, "Cardan 1/2 pouce")]
    for n, sq, H, b, h, D in DOUILLES:
        W = [max(x[1:]) for x in D]; j = (166 - sum(W)) / (len(D) - 1) if len(D) < 7 else (150 - sum(W)) / 6; a = -83. if len(D) < 7 else -75.; S = []
        for (s, d1, d2), w in zip(D, W): a += w / 2; S.append(bouge(douille(s, d1, d2, H, sq), (a, b, CB))); Q.append((f"{s:g}".replace(".", ","), 5 if n != "1/4" else 4.4, a, b - w / 2 - (6.9 if n != "1/4" else 6.2))); a += w / 2 + j
        T.append(("douilles", "d" + n[-1], reunir(*S), "chrome", {"1/2": 58, "3/8": 66, "1/4": 74}[n], f"Douilles 6 pans, carré {n} pouce"))
    return module("cliquets et douilles", 186, T, pr, [q for q in Q if q])

# ================================================================ tournevis, embouts
def pointe(t, L, r0, k=1., pas=.5, err=.006):
    """extrémité de tournevis, axe z, bout à z = L, tige de rayon r0 au départ ; formes PH, PZ, T, fente, six pans ; k : agrandissement"""
    g, v = t[0], t[1]
    def f(p):
        x, y, z = (p / k).T; h = L - z; r = np.hypot(x, y); th = np.arctan2(y, x)
        if g in "PZ":
            rm, bo, ai = v; co = np.maximum(r - bo - h * .5, r - rm); u = np.minimum(np.abs(x), np.abs(y)); w = ai + (h * (.115 if g == "P" else .03)); ail = u - w
            if g == "Z": q = np.minimum(np.abs(x + y), np.abs(x - y)) / 2 ** .5; ail = np.minimum(ail, np.maximum(q - .28, r - bo * .92 - h * .3))
            d = np.maximum(co, np.maximum(ail, -(h - rm * 2.3) * .8)); d = np.where(h > rm * 2.3, np.maximum(co, np.minimum(ail, (rm * 2.3 - h) * .6)), np.maximum(co, ail))
        elif g == "T": A, B = v; q = (A + B) / 4 + (A - B) / 4 * np.cos(6 * th) - .03 * (1 - np.cos(12 * th)); d = np.minimum(r - q, np.maximum(r - r0, (A * 1.5 - h) * .7)); d = np.maximum(d, r - A / 2 - h * 1.2 + .35)
        elif g == "F": e, l = v; d = np.maximum(np.maximum(r - r0, np.abs(x) - l / 2), np.abs(y) - e / 2 - np.maximum(h - 1.5, 0) * .19)
        else: d = np.minimum(hexa(x, y, v[0]), np.maximum(r - r0, (v[0] * 1.8 - h) * .7)); d = np.maximum(d, r - v[0] * .5 - h * 1.2)
        return np.maximum(np.maximum(np.maximum(d, r - r0) if g != "F" else d, z - L), -z) * k
    R = (r0 + .4) * k; return mouler(f, (-R, -R, -.4 * k), (R, R, (L + .4) * k), pas * k, err * k, 30)
FORMES = {"PH1": ("P", (2.25, .64, .36)), "PH2": ("P", (3., 1.15, .55)), "PH3": ("P", (4., 1.9, .85)), "PZ1": ("Z", (2.25, .64, .42)), "PZ2": ("Z", (3., 1.15, .6)), "T10": ("T", (2.8, 2.05)), "T15": ("T", (3.35, 2.4)), "T20": ("T", (3.95, 2.85)), "T25": ("T", (4.5, 3.25)), "T30": ("T", (5.6, 4.05)), "T40": ("T", (6.75, 4.85)), "H4": ("H", (4.,)), "H5": ("H", (5.,)), "H6": ("H", (6.,)), "3,5": ("F", (.6, 3.5)), "5,5": ("F", (1., 5.5))}
def manche(L, r):
    """manche à trois zones : (corps coloré, zone souple noire)"""
    m = lambda R, Z, t: np.where((R > r * .6) & (Z > -L * .97) & (Z < -L * .12), R - .05 * r * (1 - np.cos(6 * t)), R)
    c = secteur([(.05, -L), (r * .55, -L), (r * .85, -L * .985), (r * .98, -L * .94), (r, -L * .86), (r * .9, -L * .85), (r * .82, -L * .5), (r * .72, -L * .22), (r * .78, -L * .13), (r * .66, -L * .04), (r * .42, 0), (.05, 0)], n=36, mod=m)
    g = secteur([(r * .91, -L * .848), (r * 1.02, -L * .84), (r * 1.04, -L * .7), (r * .97, -L * .5), (r * .82, -L * .3), (r * .82, -L * .16), (r * .74, -L * .15), (r * .74, -L * .22), (r * .84, -L * .5)], n=36, mod=m); return c, g
TOURNE = [("3,5", 75, 1.75, 76, 11.5, "jaune"), ("5,5", 125, 2.75, 102, 15, "jaune"), ("PH1", 80, 2.25, 88, 13, "rouge"), ("PH2", 100, 3, 106, 16, "rouge"), ("PZ2", 100, 3, 106, 16, "bleu"), ("T25", 100, 2.5, 100, 14.5, "vert")]
NOMS = {"3,5": "Tournevis fente 0,6 x 3,5", "5,5": "Tournevis fente 1 x 5,5"}
def tournevis():
    T, Q, pr = [], [], []; a = -77.
    for i, (n, l, r, h, R, k) in enumerate(TOURNE):
        e = 28. if i else 0; a += e + (3 if i > 2 else 2 if i else 0); s = 1 if i % 2 else -1; o = lambda M: suivant(M, (a, 88 + s * ((l + h) / 2 - h), CB + R * .955), (0, s, 0)); c, g = manche(h, R); la = NOMS.get(n, f"Tournevis {n}"); z = 80 + 14 * (i % 2)
        lame = reunir(bague([(0, .1), (r, .1), (r, l - 10), (0, l - 10)], r=.05, n=24, k=1), bouge(pointe(FORMES[n], 10, r, 1, .34 if r > 2 else .27), (0, 0, l - 10.05)))
        T += [("tournevis", f"t{i}_lame", o(lame), "chrome", z, la), ("tournevis", f"t{i}_manche", o(c), "manche_" + k, z, la), ("tournevis", f"t{i}_souple", o(g), "grip", z, la)]
        Q.append((n, 6.4, a, 88 - (l + h) / 2 - 14))
    B, N = [], ["PH1", "PH2", "PH3", "PZ1", "PZ2", "T15", "T20", "T25", "T30", "T40", "H4", "H5", "H6"]; M = {}
    for i, n in enumerate(N): x = -78 + 13 * i; six_ = cad("cylinder(d=6.35/cos(30),h=15.3,$fn=6);"); M.setdefault(n[0], []).append(bouge(reunir(six_, bouge(pointe(FORMES[n], 9.7, 3.1 if n != "PH3" else 3.17, 1, .36), (0, 0, 15.25))), (x, -86, CB + 3))); Q.append((n, 4.2, x, -104))
    T.append(("embouts", "barrette", cad(f"translate([-86,-93,{CB}])difference(){{linear_extrude(12)offset(2)translate([2,2])square([168,10]);translate([8,7,3])for(i=[0:12])translate([13*i,0,-.1])cylinder(d=7.6,h=20,$fn=20);}}"), "grip", 56, "Barrette d'embouts 1/4 pouce")); T.append(("embouts", "embouts", reunir(*[x for v in M.values() for x in v]), "acier", 84, "Embouts de 25 mm (six pans 1/4 pouce)"))
    pe = lambda M: suivant(M, (-12, -146, CB + 15.8), (-1, 0, 0)); c, g = manche(104, 15); T += [("embouts", "porte_c", pe(c), "manche_bleu", 62, "Manche porte-embouts magnétique"), ("embouts", "porte_g", pe(g), "grip", 62, "Manche porte-embouts magnétique"), ("embouts", "porte_t", pe(cad("translate([0,0,.1])cylinder(r=3.2,h=62);translate([0,0,60])difference(){cylinder(r=5.4,h=18);translate([0,0,4])cylinder(d=7.5,h=20,$fn=6);}", 32)), "chrome", 62, "Manche porte-embouts magnétique")]
    return module("tournevis et embouts", 190, T, [(-60, 95, 9), (60, 95, 9), (-40, -146, 12)], Q)

# ================================================================ pinces
rot = lambda M: (M[0] * [1, -1, -1], M[1])                                       # demi-tour autour de l'axe long : l'autre demi-pince
def pince(mors, bras, Rj, e, em, creux=(), croise=True, pas=1., gaine=None, long_=None):
    """demi-pince forgée : mors et bras (polygones dans le plan (a, b), mors vers +a), entablure à mi-épaisseur au pivot ; gaine : a maxi du manchon"""
    s = -1 if croise else 1; bras = [(x, s * y) for x, y in bras]; X = np.array(list(mors) + bras)
    lo, hi = np.r_[X.min(0) - 3.2, -e / 2 - 3], np.r_[X.max(0) + 3.2, e / 2 + 3]; lo[1] = min(lo[1], -Rj - 1); hi[1] = max(hi[1], Rj + 1)
    def f(p):
        a, b, c = p.T; m = arrondi2(np.maximum(polygone(a, b, mors), .08 - b), np.abs(c) - em / 2, 1.2); q = polygone(a, b, bras); h = arrondi2(q, np.abs(c) - em / 2, 1.4); d0 = np.hypot(a, b)
        h = np.maximum(h, .1 - s * b); ent = arrondi2(d0 - Rj, np.abs(c) - e / 2, 1.); d = np.minimum(np.minimum(np.maximum(m, Rj + .15 - d0), np.maximum(h, Rj + .15 - d0)), np.maximum(ent, c + .06)); pont = np.minimum(arrondi2(polygone(a, b, mors), np.abs(c) - em / 2, 1.2), arrondi2(q, np.abs(c) - em / 2, 1.4)); d = np.minimum(d, np.maximum(np.maximum(pont, d0 - Rj - 1), c + .06))
        for g in creux: d = np.maximum(d, -g(a, b, c))
        return np.maximum(d, Rj * .36 - d0)
    A = mouler(f, lo, hi, pas, .025, 50); D = {"acier": [A, rot(A)]}; ax = Rj * .34
    D["axe"] = [cad(f"rotate_extrude()polygon([[0,{-e / 2 - .4}],[{ax - .6},{-e / 2 - .4}],[{ax},{-e / 2}],[{ax},{e / 2}],[{ax - .6},{e / 2 + .4}],[0,{e / 2 + .4}]]);", 28)]
    if gaine is not None:
        def g(p): a, b, c = p.T; q = polygone(a, b, bras); st = .35 * (1 - np.cos(a * 2 * np.pi / 6)); d = arrondi2(q - 2.2 + st * (np.abs(c) < 99), np.abs(c) - em / 2 - 2, 2.6); d = np.maximum(np.maximum(d, a - gaine), .5 - s * b); return np.maximum(d, -np.maximum(arrondi2(q - .1, np.abs(c) - em / 2 - .1, 1.4), -a + min(x for x, y in bras) - .05))
        G = mouler(g, lo, (gaine + 1, *hi[1:]), pas * 1.1, .03, 50); D["gaine"] = [G, rot(G)]
    return {k: reunir(*v) for k, v in D.items()}
def multiprise():
    """pince multiprise à entablure entrepassée : crémaillère de réglage dans la branche inférieure, mâchoires à 45°"""
    hautP = [(66, 3), (70, 7), (52, 30), (40, 34), (24, 26), (6, 12), (-8, 10), (-40, 21), (-165, 25), (-168, 18), (-160, 14), (-45, 9), (-14, -8), (8, -10), (20, 2), (34, 16)]; basP = [(74, -1), (71, -7), (48, -14), (26, -12), (16, -14), (4, -13), (-10, -12), (-45, -20), (-165, -25), (-168, -18), (-160, -14), (-45, -8), (-16, 8), (0, 13), (14, 11), (30, 0), (40, 11), (44, 9)]
    e = 11.; dn = lambda a, b, P: polygone(a, b, P) + 0; dents = lambda a, b: .55 * np.abs(np.mod((a * .77 - b * .64) / 3., 1) - .5) * 2
    croix = lambda a, b: np.maximum(np.maximum(np.hypot(a - 2, b) - 27, -99), -99)
    def mi(P, Q, s):
        def f(p): a, b, c = p.T; q = polygone(a, b, P); o = polygone(a, b, Q) - .35; d = arrondi2(q, np.abs(c) - e / 2, 1.2); return np.maximum(d, -np.maximum(o, s * c - .06))
        X = np.array(P); return mouler(f, (*X.min(0) - 2, -e / 2 - 1), (*X.max(0) + 2, e / 2 + 1), 1.05, .025, 50)
    fente = lambda M: M; H, B = mi(hautP, basP, 1), mi(basP, hautP, -1); D = {"acier": reunir(H, B), "axe": reunir(cad("translate([0,0,-6])cylinder(r=5,h=.45);translate([0,0,5.55])cylinder(r=5,h=.6);translate([0,0,5.55])for(i=[1:4])translate([-3.4*i-2,-1.3*i-.6,0])cylinder(r=1.4,h=.35);", 26))}
    def ga(P, s):
        def g(p): a, b, c = p.T; q = polygone(a, b, P); d = arrondi2(q - 2 + .3 * (1 - np.cos(a)), np.abs(c) - e / 2 - 1.8, 2.4); d = np.maximum(d, a + 52); return np.maximum(d, -arrondi2(q - .1, np.abs(c) - e / 2 - .1, 1.2))
        X = np.array(P); return mouler(g, (-172, min(s * 8, s * 30), -e / 2 - 3), (-50, max(s * 8, s * 30), e / 2 + 3), 1.15, .03, 50)
    D["gaine"] = reunir(ga(hautP, 1), ga(basP, -1)); return D
def pinces():
    dent = lambda x0, x1: (lambda a, b, c: np.maximum(np.maximum(np.abs(a - (x0 + x1) / 2) - (x1 - x0) / 2, np.abs(b) - .7 + 1.4 * np.abs(np.mod(a / 1.6, 1) - .5)), -99 + 0 * a))
    tr = lambda a, b, c: np.maximum(np.maximum(np.abs(a - 17) - 6, 0 * a - 9), np.abs(b) - (.05 + np.maximum(np.abs(c) - .2, 0) * .55))
    uni_ = pince([(4, 0), (46, 0), (47, 5), (40, 9.5), (22, 12), (6, 12), (0, 8)], [(4, 2), (6, 9), (-6, 12), (-30, 24), (-70, 26), (-128, 24), (-131, 19), (-126, 15), (-70, 17), (-32, 14), (-12, 0)], 12.5, 11, 10, [dent(33, 47), lambda a, b, c: np.hypot((a - 27) / 1.35, b) - 3.4, tr], gaine=-26)
    cou = pince([(4, 0), (27, 0), (28, 1.6), (20, 9), (8, 13), (0, 10)], [(4, 2), (6, 10), (-6, 12), (-28, 23), (-65, 26), (-128, 25), (-131, 20), (-126, 16), (-65, 17), (-30, 13), (-12, 0)], 12.5, 11, 10, [lambda a, b, c: np.maximum(np.abs(a - 18) - 13, np.abs(b) - .05 - np.maximum(np.abs(c) - .15, 0) * .6)], gaine=-24)
    ci = pince([(2, 0), (20, .1), (45, .1), (46, 3), (28, 7.5), (8, 9.5), (0, 8)], [(2, 0), (6, 9), (-6, 11), (-30, 22), (-70, 25), (-128, 23), (-131, 18), (-126, 14.5), (-70, 17), (-32, 13), (-12, 5), (-9, .1)], 10.5, 9, 8, croise=False, gaine=-24)
    bec = suivant(bague([(0, -8), (1.6, -8), (1.6, 0), (.9, .6), (.9, 7), (0, 7)], r=.1, n=16, k=1), (47.6, 2, 0), (.95, .3, 0)); ci["bec"] = reunir(bec, rot(bec)); mu = multiprise(); T = []; pr = []
    for n, D, la, a, b, s, z, k in (("universelle", uni_, "Pince universelle de 180 mm", -88, 76, 1, 78, "gaine_bleue"), ("coupante", cou, "Pince coupante diagonale de 160 mm", -30, 88, 1, 92, "gaine_bleue"), ("circlips", ci, "Pince à circlips extérieurs de 180 mm", 28, 74, 1, 106, "gaine_verte"), ("multiprise", mu, "Pince multiprise de 240 mm", 86, 0, 1, 120, "gaine_bleue")):
        q = min(m[0][:, 2].min() for m in D.values()); P = lambda M: bouge(tourner(M, 90), (a, b, CB - q))
        T += [("pinces" if n != "circlips" else "pince_circlips", f"{n}_{x}", P(m), {"acier": "acier", "axe": "acier_noir", "gaine": k, "bec": "chrome"}[x], z, la) for x, m in D.items()]
    # agrafes de démonstration : circlips extérieur et intérieur
    cl = lambda r0, r1, y, s: f"translate([0,0,{CB}])linear_extrude(1.75)difference(){{union(){{difference(){{circle({r1});circle({r0});translate([0,{y}])square([9,14],center=true);}}for(s=[-1,1])translate([s*6.4,{s}])circle(3.1);}}for(s=[-1,1])translate([s*6.4,{s}])circle(1.05);}}"
    T += [("pince_circlips", "circlip_e", bouge(cad(cl(14, 16.8, 15, 17.2), 60), (-70, -130, 0)), "acier_noir", 60, "Circlips extérieur (arbre de 30 mm)"), ("pince_circlips", "circlip_i", bouge(cad(cl(13.6, 16.4, 15, 12), 60), (-14, -130, 0)), "acier_noir", 60, "Circlips intérieur (alésage)")]
    return module("pinces", 240, T, [(-88, 60, 20), (-30, 60, 20), (28, 60, 18), (86, -70, 22), (-42, -130, 9)])

# ================================================================ marteaux, chasse-goupilles
def frappe():
    def riv(p):
        x, y, z = p.T; h = np.where(x < 0, 1, 0); c = arrondi2(np.maximum(np.maximum(np.abs(y), np.abs(z)) - 13.5 + .9 * np.clip(-(x + 34), 0, 9) * (x < -34) * .12, (np.abs(y) + np.abs(z)) / 2 ** .5 - 16.8), np.abs(x + 18) - 41, 1.2)
        co = np.maximum(np.maximum(np.maximum(np.abs(y) - 13.5, np.abs(z) - np.interp(x, [18, 30, 59], [13.5, 10, 1.8])), np.abs(x - 40) - 19), (np.abs(y) + np.abs(z)) / 2 ** .5 - 16.8); return np.maximum(uni(1.5, c, co), -np.maximum((((x) / 11) ** 2 + (z / 7.5) ** 2) ** .5 * 7.5 - 7.5, -99 + 0 * x))
    def bois(L, rx, ry, o):
        M = secteur([(.05, 0), (.8, 0), (.98, 3), (1.12, 12), (1.12, 60), (1., 110), (.72, L * .62), (.68, L - 34), (.66, L - 29), (.66, L - 1), (.05, L)], n=36); P = M[0] * [rx, ry, 1]; return bouge((P, M[1]), o)
    AX = lambda M: (M[0][:, [0, 2, 1]] * [1, 1, 1], M[1][:, ::-1])                                             # axe du manche : z -> b
    z1 = CB + 14; hr = bouge(mouler(lambda p: riv(p), (-60, -15, -15), (60, 15, 15), 1.1, .02, 50), (0, 0, 0)); a1 = -60; T = [("marteaux", "rivoir_tete", bouge(hr, (a1, 152, CB + 13.5)), "forge", 82, "Marteau rivoir de 500 g")]
    ma = AX(bois(320, 14.2, 9.6, (0, 0, 0))); T.append(("marteaux", "rivoir_manche", bouge(ma, (a1, 152 + 14 - 320, CB + 13.5)), "bois", 82, "Marteau rivoir de 500 g"))
    a2 = 47; em = lambda s: suivant(bague([(0, 24), (18, 24), (20, 26), (20, 57), (17, 60), (0, 60)], r=2, n=44, k=3), (a2, -150, CB + 20.4), (s, 0, 0)); co = suivant(cad("difference(){rotate_extrude()polygon([[0,-23.9],[20.4,-23.9],[20.4,-18],[16,-14],[16,14],[20.4,18],[20.4,23.9],[0,23.9]]);}", 44), (a2, -150, CB + 20.4), (1, 0, 0))
    mm = suivant(secteur([(.05, 15.2), (10.6, 15.2), (10.6, 20), (8.4, 40), (8.4, 150), (13, 158), (14.5, 200), (13.4, 285), (14.6, 300), (10, 304), (.05, 304)], n=36), (a2, -150, CB + 20.4), (0, 1, 0))
    T += [("marteaux", "maillet_corps", co, "alu", 100, "Maillet à embouts de 40 mm"), ("marteaux", "maillet_mou", em(1), "embout_mou", 100, "Maillet à embouts de 40 mm"), ("marteaux", "maillet_dur", em(-1), "embout_dur", 100, "Maillet à embouts de 40 mm"), ("marteaux", "maillet_manche", mm, "grip", 100, "Maillet à embouts de 40 mm")]; Q = []
    for i, d in enumerate((3, 4, 5, 6, 8)):
        x = -28 + 13.5 * i; g = 4.6 if d < 8 else 5.2; o = (x, -62, CB + g); lp = 34 + 5 * i
        T.append(("chasse_goupilles", f"cg{d}", suivant(reunir(secteur([(.05, 0), (g * .72, 0), (g, 3), (g, 118 - lp + 32 - 8), (d / 2 + .8, 150 - lp - .1), (.05, 150 - lp - .1)], n=8), secteur([(.05, 150 - lp), (d / 2, 150 - lp), (d / 2, 149.6), (d / 2 - .4, 150), (.05, 150)], n=24)), o, (0, 1, 0)), "acier_noir", 60 + 7 * i, f"Chasse-goupille de {d} mm")); Q.append((str(d), 6, x, -72))
    def bu(p): x, y, z = p.T; e = np.interp(z, [0, 5, 130, 188, 200], [5.2, 6.5, 6.5, 1.9, .2]); l = np.interp(z, [0, 5, 130, 180, 200], [7, 8.4, 8.4, 11, 11.5]); return arrondi2(np.maximum(np.maximum(np.abs(x) - l, np.abs(y) - e), (np.abs(x) / 8.4 * 6.5 + np.abs(y)) / 1.42 - 6.2 - np.maximum(z - 130, 0) * .2) * .9, np.abs(z - 100) - 100, .6)
    T.append(("chasse_goupilles", "burin", suivant(mouler(bu, (-13, -8, -1), (13, 8, 201), 1., .02, 60), (102, -66, CB + 6.6), (0, 1, 0)), "forge", 72, "Burin plat de 200 mm")); T.append(("chasse_goupilles", "pointeau", suivant(secteur([(.05, 0), (3.6, 0), (5, 3), (5, 78), (2.6, 108), (1.9, 116), (.05, 120)], n=8), (80, -66 + 100, CB + 5), (0, 1, 0)), "acier_noir", 90, "Pointeau de 120 mm"))
    return module("frappe et chasse-goupilles", 250, T, [(-1, 10, 34)], Q)

# ================================================================ servante (cotes réelles, puis échelle 1/3)
TIROIRS = [70, 70, 70, 70, 100, 150, 175]
def servante():
    W, D, z0, zt = 680., 450., 160., 940.; E = 1 / 3; F = "servante"; y = -D / 2; R = []; S = lambda M: (M[0] * E, M[1]); A = lambda n, m, k, e, l: R.append((F, n, S(m), k, e, l)); AR = np.array([0, 0, 0.])
    A("caisson", cad(f"difference(){{translate([{-W / 2},{y},{z0}])cube([{W},{D},{zt - z0}]);translate([{-W / 2 + 22},{y - 1},{z0 + 16}])cube([{W - 44},{D - 14},{zt - z0 - 28}]);}}"), "tole_bleue", (0, 0, 0), "Caisson en tôle d'acier")
    A("plateau", cad(f"difference(){{translate([0,0,{zt + .5}])linear_extrude(42)offset(18)square([{W - 16},{D - 6}],center=true);translate([0,0,{zt + 28}])linear_extrude(30)offset(10)square([{W - 60},{D - 60}],center=true);}}", 32), "grip", (0, 0, 52), "Plateau à rebord")
    z = zt - 6; e0 = np.array([0, -40., 0])
    for i, h in enumerate(TIROIRS):
        z -= h + 6; e = (0, -(30 + 8.5 * i), 0); la = f"Tiroir {i + 1}" + (" (petit outillage)" if i < 5 else " (gros outillage)"); f = f"translate([{-W / 2 + 6},{y - 17},{z}])cube([{W - 12},15,{h}]);"
        A(f"facade{i}", cad(f"difference(){{{f}translate([-250,{y - 18},{z + h - 20}])cube([500,9,21]);}}"), "tole_bleue", e, la); A(f"prise{i}", cad(f"translate([-249,{y - 19},{z + h - 7}])cube([498,10.5,6]);translate([-249,{y - 19},{z + h - 13}])cube([498,2,7]);"), "alu", e, la)
        A(f"bac{i}", cad(f"difference(){{translate([-292,{y - 1.9},{z + 2}])cube([584,412,{min(h - 12, 130)}]);translate([-290,{y},{z + 3.5}])cube([580,408.5,200]);}}"), "tole_grise", e, la)
        A(f"glissiere{i}", cad("".join(f"translate([{s * 311.4 - 6.5},{y + 2},{z + 12}])cube([13,400,30]);translate([{s * 292.4 - 12.6 * (s < 0)},{y + 20},{z + 18}])cube([12.6,380,18]);" for s in (-1, 1))), "alu", (0, e[1] / 2, 0), "Glissières à billes")
        if i < 3:
            fm = f"translate([-289,{y + 1},{z + 4}])cube([578,406,{{}}]);"; A(f"fond{i}", cad(fm.format(8)), "mousse_rouge", e, la); zz = z + 12.2; yy = y + 14
            tr = ["".join(f"translate([{-262 + 40 * j},{yy},0])square([18,{140 + 14 * j}]);" for j in range(14)), "".join(f"translate([{-255 + 51 * j},{yy + 36 + 50 * k}])circle(19);" for j in range(11) for k in range(4)), "".join(f"translate([{-262 + 60 * j},{yy},0])square([34,130]);translate([{-250 + 60 * j},{yy + 120}])square([10,130]);" for j in range(9))][i]
            A(f"mousse{i}", cad(f"translate([0,0,{zz}])linear_extrude(16)difference(){{translate([-289,{y + 1}])square([578,406]);{tr}}}", 14), "mousse_noire", e, la); A(f"outils{i}", cad(f"translate([0,0,{zz}])linear_extrude(13)offset(-2.5){{{tr}}}", 14), "chrome", e, la)
    A("serrure", cad(f"translate([{W / 2 - 40},{y - 3.2},{zt - 8}])rotate([-90,0,0])cylinder(r=7,h=3);", 24), "chrome", (0, 0, 0), "Caisson en tôle d'acier")
    A("poignee", sens(tube(courbe([(W / 2 + 1, -150, 860), (W / 2 + 30, -150, 860), (W / 2 + 48, -130, 860), (W / 2 + 48, 130, 860), (W / 2 + 30, 150, 860), (W / 2 + 1, 150, 860)], 40)[0], 11, 14)), "grip", (26, 0, 0), "Poignée de poussée")
    ro = bague([(0, -19), (30, -19), (50, -17), (62.5, -13), (62.5, 13), (50, 17), (30, 19), (0, 19)], r=4, n=28, k=2); G = []; P = []
    for sx in (-1, 1):
        for sy in (-1, 1): x, yy = sx * (W / 2 - 60), sy * (D / 2 - 60); G.append(base(ro, (x, yy + 14, 62.6), (0, 1, 0), (0, 0, 1), (1, 0, 0))); P.append(bouge(cad("translate([-42,-42,155])cube([84,84,4.6]);translate([0,0,146])cylinder(r=30,h=10);translate([-30,-24,138])cube([60,60,9]);for(s=[-1,1])hull(){translate([s*24-2,-22,136])cube([4,56,3]);translate([s*24-2,14,62.6])rotate([0,90,0])cylinder(r=15,h=4);}translate([-30,14,62.6])rotate([0,90,0])cylinder(r=6,h=60);" + ("translate([-20,-46,124])rotate([-16,0,0])cube([40,34,7]);" if sy < 0 else ""), 24), (x, yy, 0)))
    A("roues", reunir(*G), "roue", (0, 0, -0.), "Roulettes de 125 mm"); A("chapes", reunir(*P), "alu", (0, 0, 0), "Roulettes de 125 mm"); return R

# ================================================================ détails agrandis (éclaté seulement)
def agrandi():
    R = []; k = 3.; o = np.array([-385., 235., 30.]); la = "Mécanisme du cliquet (agrandi 3 fois) : "; m = mecanisme()
    for n, mat, z, l in (("inverseur", "rochet", 22, "levier inverseur"), ("corps", "chrome", 90, "tête"), ("ressort", "chrome", 168, "ressort"), ("rochet", "rochet", 168, "rochet denté"), ("roue", "acier", 210, "roue de 72 dents et carré"), ("plaque", "acier_noir", 300, "plaque de fermeture"), ("anneau", "chrome", 328, "anneau d'arrêt")): R.append(("cliquet", "g_" + n, bouge(tourner((m[n][0] * k, m[n][1]), 90), o), mat, (0, 0, z), la + l))
    x0, n = 280., 5; pl = plaque(x0 - 30, x0 + 230, 200, 290, 0.05, 8, 6, .8); R.append(("embouts", "g_socle", pl, "encre_claire", (0, 40, 75), "Empreintes (agrandies 5 fois)")); t = []
    for i, (f, d, r, c) in enumerate((("5,5", "FENTE", 2.75, "chrome"), ("PH2", "PH2", 3, "chrome"), ("PZ2", "PZ2", 3, "chrome"), ("T25", "T25", 2.5, "chrome"), ("H5", "H5", 3, "chrome"))): a = x0 + 50 * i; R.append(("embouts", "g_" + d.lower(), bouge(pointe(FORMES[f], 18, r, 5., .2, .003), (a, 254, 8.05)), c, (0, 40, 75), "Empreintes (agrandies 5 fois)")); t.append(ecrit(d, 13, a, 212, 8.02, large=42))
    R.append(("embouts", "g_textes", reunir(*t), "encre", (0, 40, 75), "Empreintes (agrandies 5 fois)")); return R
def etabli():
    P, T = flacon(np.array([(-14, 1194, 694, 22, 0), (-12.5, 1200, 700, 24, 0), (-1.5, 1200, 700, 24, 0), (-.05, 1196, 696, 22, 0)], float), 8); return [("etabli", "plan", poser((np.c_[P[:, 1], -P[:, 0], P[:, 2]], T), 0, 60, 0), "etabli", (0, 0, 0), None)]

ENS = [cles, cliquets, tournevis, pinces, frappe, servante, agrandi, etabli]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; M = {}
    for f in ENS:
        k = f.__name__; F = f"{RC}/{k}.pkl"
        if "--calcul" in sys.argv and not any(k.startswith(v) for v in voulu): continue
        if not os.path.exists(F) or any(k.startswith(v) for v in voulu): t = time.time(); r = [(p, n, compact(*alleger(*compact(*m), .1, 60)) if n.endswith('_gaine') else m, *q) for p, n, m, *q in f()]; pickle.dump(r, open(F, "wb")); print(f"{k}: {sum(len(x[2][1]) for x in r)} triangles, {time.time() - t:.0f} s", flush=True)
        M[k] = pickle.load(open(F, "rb"))
    if "--calcul" in sys.argv: return
    S, G = {}, {}
    for f in ENS:
        k = f.__name__; a, b = LIEU.get(k, (0, 0))
        for p, n, m, mat, e, l in M[k]:
            if k != "etabli": m = poser(m, a, b, .05 if k == "servante" else 0)
            if k == "servante": e = np.array(e) + [0, 58, 0]
            S[f"oma_{k}_{n}"] = m; g = {"call": f"oma_{k}_{n}();", "mat": f"{TH}_{mat}", "explode": vers(*e)}
            if l: g["label"] = l
            if n.startswith("g_"): g["variante"] = True
            G.setdefault(p, []).append(g)
    print("total", sum(len(m[1]) for m in S.values()), "triangles")
    open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write("// Fichier produit par outils/outillage_main_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()))
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json"); d = json.load(open(J))
    for p in d["pieces"]: p["geo"] = G.pop(p["id"]); p["explode"] = [0, 0, 0]
    assert not G, G.keys(); open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
