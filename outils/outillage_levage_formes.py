#!/usr/bin/env python3
"""Levage et soutien (vue « outillage_levage ») : écrit scad/outillage_levage_formes.scad et la géométrie (« geo ») du manifeste.

    COEURS=0,1 python3 outils/outillage_levage_formes.py            # pièces du cache comprises
    COEURS=0,1 python3 outils/outillage_levage_formes.py cric       # refait les ensembles dont le nom commence ainsi

Cric rouleur, chandelles, cric bouteille, cales et tampons à l'échelle 1 ; grue, vérin de fosse, traverse et planche à l'échelle 1/3,
sur un socle marqué. À l'éclaté seulement : trois coupes de principe du groupe hydraulique (aspiration, refoulement, descente).
Repère : a à droite, b vers le fond, c vers le haut (mm). Cric : x vers l'avant (a = x + 150), y en travers, z vers le haut."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module, compact
from outillage_outils import *
from suspension_ar_formes import vis as boulon, ecrou, filet
from filtres_outils import ressort
from freinage_formes import fuseau
ICI = os.path.dirname(os.path.abspath(__file__)); RC = os.path.expanduser("~/.cache/outillage_levage"); TH = "outillage_levage"; os.makedirs(RC, exist_ok=True)

# ================================================================ écriture courte d'OpenSCAD
xz = lambda s, y0, y1: f"translate([0,{y1},0])rotate([90,0,0])linear_extrude({y1 - y0}){{{s}}}"                  # profil (x, z) épaissi en y
rond2 = lambda x, z, r: f"translate([{x},{z}])circle({r});"
tige2 = lambda x0, z0, r0, x1, z1, r1: f"hull(){{{rond2(x0, z0, r0)}{rond2(x1, z1, r1)}}}"
cy = lambda x, z, r, y0, y1: f"translate([{x},{y0},{z}])rotate([-90,0,0])cylinder(r={r},h={y1 - y0});"
cx = lambda y, z, r, x0, x1: f"translate([{x0},{y},{z}])rotate([0,90,0])cylinder(r={r},h={x1 - x0});"
cz = lambda x, y, r, z0, z1: f"translate([{x},{y},{z0}])cylinder(r={r},h={z1 - z0});"
pav = lambda x0, x1, y0, y1, z0, z1: f"translate([{x0},{y0},{z0}])cube([{x1 - x0},{y1 - y0},{z1 - z0}]);"
dif = lambda a, *b: f"difference(){{union(){{{a}}}{''.join(b)}}}"
rp = lambda V, r=3: f"offset({r})offset({-r})polygon([{','.join('[%.2f,%.2f]' % tuple(v) for v in V)}]);"
rr = lambda w, l, r: f"offset({r})square([{w - 2 * r},{l - 2 * r}],center=true);"
def ax(P, o, d, r=.8, n=36, k=2): return suivant(bague(P, r=r, n=n, k=k), o, d)                                 # pièce de révolution le long de d
def plein(r, z0, z1, ch=1.): return [(0, z0), (r - ch, z0), (r, z0 + ch), (r, z1 - ch), (r - ch, z1), (0, z1)]
def anneau(ri, ro, z0, z1): return [(ri, z0), (ro, z0), (ro, z1), (ri, z1)]
def echelle(M, k): return M[0] * k, M[1]
def bille(o, r, n=9): return bouge(bague([(0, -r)] + [(r * np.cos(t), r * np.sin(t)) for t in np.linspace(-1.35, 1.35, n)] + [(0, r)], r=.01, n=20, k=1), o)
def tube_carre(p, q, w, h, e=3., haut=(0, 0, 1)):
    """profilé rectangulaire creux de p à q, coins arrondis"""
    p, q = np.array(p, float), np.array(q, float); L = np.linalg.norm(q - p); m = cad(f"linear_extrude({L:.2f})difference(){{{rr(w, h, 4)}{rr(w - 2 * e, h - 2 * e, 2)}}}", 16); return suivant(m, p, q - p, haut)
def tube_rond(p, q, r, e=2.5, n=22):
    p, q = np.array(p, float), np.array(q, float); return ax(anneau(r - e, r, 0, np.linalg.norm(q - p)), p, q - p, .6, n, 2)
def chaine(p, q, l=16., r=2.):
    """chaîne à maillons ronds de p à q"""
    p, q = np.array(p, float), np.array(q, float); L = np.linalg.norm(q - p); n = max(2, round(L / (l - 2 * r))); d = (q - p) / L; R = []
    t = np.linspace(0, 2 * np.pi, 13)[:-1]; C = np.c_[l * .32 * np.cos(t), 0 * t, l * .5 * np.sin(t) - np.sign(np.sin(t)) * .01]
    for i in range(n): R.append(suivant(tourner(sens(tube(C, r, 5, ferme=True)), 90 * (i % 2)), p + d * L * (i + .5) / n, d))
    return reunir(*R)
def roulette(r, w, h, dep=0., frein=False):
    """roulette pivotante, platine à z = 0, sol à z = -h : (roue, chape, roulement)"""
    z = -h + r; R = [ax([(6, -w / 2), (r - 4, -w / 2), (r, -w / 2 + 4), (r, w / 2 - 4), (r - 4, w / 2), (6, w / 2)], (dep, 0, z), (0, 1, 0), 1.5, 30, 3)]
    f = lambda s: xz(f"hull(){{{rond2(dep, z, r * .36)}translate([-{r * .5},-8])square([{r},3]);}}", *sorted((s * (w / 2 + 1.5), s * (w / 2 + 4))))
    c = f(1) + f(-1) + f"translate([0,0,-9])cylinder(r={max(r * .55, w / 2 + 4)},h=4);" + cy(dep, z, 5.8, -w / 2 - 7, w / 2 + 7)
    return reunir(*R), cad(c, 28), ax(anneau(5, r * .6, -4.9, 0), (0, 0, 0), (0, 0, 1), 1, 28, 2)

# ================================================================ cric rouleur : cinématique
P = np.array([-330., 150.]); LB = 330.; TETA = 30.; Zc = 70.; H = np.array([-560., 165.]); D = np.array([10., -45.])
rot = lambda v, d: np.array([v[0] * np.cos(np.radians(d)) - v[1] * np.sin(np.radians(d)), v[0] * np.sin(np.radians(d)) + v[1] * np.cos(np.radians(d))])
S = P + rot((LB, 0), TETA); Q = P + rot((80, 0), TETA - 117.5); F = P + D; S2 = S + D; UM = np.array([-np.cos(np.radians(55)), 0, np.sin(np.radians(55))])
Bv = [(-555, 42), (-555, 102)]                                                                                # vis de fixation du bloc
XT = -602.                                                                                                      # axe du piston de pompe
def cric_chassis():
    R = []; la = "Châssis"; cont = f"hull(){{{rond2(-60, 40, 26)}{rond2(-330, 150, 34)}{rond2(-300, 60, 30)}}}hull(){{{rond2(-330, 150, 34)}{rond2(-300, 60, 30)}{rond2(-615, 45, 24)}{rond2(-618, 118, 20)}{rond2(-560, 165, 30)}}}"
    tr = rond2(-60, 40, 8.2) + rond2(*P, 15.2) + rond2(*F, 7.2) + rond2(*H, 8.2) + "".join(rond2(*b, 7.2) for b in Bv) + tige2(-240, 82, 13, -185, 72, 11) + tige2(-470, 70, 17, -420, 70, 17)
    pl = cad(xz(f"difference(){{offset(-6)offset(6){{{cont}}}{tr}}}", 70, 76), 44); R.append(pl); R.append(bouge(pl, (0, -146, 0)))
    R += [ax(plein(8, -160, 160), (-60, 0, 40), (0, 1, 0), 1, 28), ax(plein(9, -70.5, 70.5, .1), (-150, 0, 38), (0, 1, 0), .1, 24)]
    for s in (-1, 1):                                                                                            # semelles des roulettes et goussets
        R.append(cad(dif(f"translate([-540,{s * 111},122])linear_extrude(7){rr(84, 72, 16)}", cz(-540, s * 114, 8.3, 100, 140)) , 32)); R.append(cad(xz(rp([(-582, 129), (-498, 129), (-540, 158)], 2), *sorted((s * 76, s * 80))) + "".join(f"translate([{x},{s * 76},129])rotate([90,0,{90 if s > 0 else -90}])translate([0,0,-2.5])linear_extrude(5)polygon([[-.1,0],[{54},0],[-.1,26]]);" for x in (-578, -502)), 16))
        R.append(ax(anneau(8.4, 16, 0, 7), (-60, s * 76.2, 40), (0, s, 0), 1, 30))
    return [("cric_rouleur", "chassis", reunir(*R), "rouge", (0, 0, 110), la)]
def cric_bras():
    A = []; loc = lambda M: base(M, (P[0], 0, P[1]), (np.cos(np.radians(TETA)), 0, np.sin(np.radians(TETA))), (0, 1, 0), (-np.sin(np.radians(TETA)), 0, np.cos(np.radians(TETA)))); q = rot((80, 0), -117.5); la = "Bras de levage"
    fl = f"difference(){{offset(-8)offset(8){{{tige2(0, 0, 33, LB, 0, 21)}{tige2(0, 0, 33, *q, 23)}}}{rond2(0, 0, 15.2)}{rond2(LB, 0, 10.2)}{rond2(*q, 14.2)}{tige2(110, 0, 13, 200, 0, 10)}}}"
    for s in (-1, 1): A.append(cad(xz(fl, *sorted((s * 52, s * 58))), 40))
    A.append(cad(xz(rp([(12, 25.5), (12, 30.5), (268, 22.4), (268, 17.4)], .1), -52.5, 52.5), 16)); A.append(cad(cy(60, -14, 7, -52.5, 52.5) + cy(240, -8, 7, -52.5, 52.5), 24))
    A.append(cad("".join(xz(rp([(60, 28.5), (250, 22.6), (250, 25.2), (155, 31), (60, 31.2)], .1), y - 5, y + 5) for y in (-28, 0, 28)), 12))          # nervures embouties
    arm = loc(reunir(*A)); R = [("cric_rouleur", "bras", arm, "rouge", (0, 0, 335), la)]
    R.append(("cric_rouleur", "axe_bras", reunir(ax(plein(15, -84, 84, 2), (P[0], 0, P[1]), (0, 1, 0), .8, 36), *[ax(anneau(13.4, 19, 0, 1.6), (P[0], s * 78, P[1]), (0, s, 0), .3, 30) for s in (-1, 1)]), "acier", (0, -150, 335), "Axe d'articulation du bras"))
    ta = lambda s: cad(xz(f"difference(){{{tige2(*F, 13, *S2, 13)}{rond2(*F, 7.2)}{rond2(*S2, 7.2)}}}", *sorted((s * 61, s * 67))), 32)
    for s, n in ((-1, "av"), (1, "ar")):
        R.append(("cric_rouleur", "biellette_" + n, ta(s), "acier_noir", (0, s * 72, 270), "Biellette de parallélisme"))
        R.append(("cric_rouleur", "vis_biellette_" + n, reunir(suivant(boulon(14, 17, 21, 10), (F[0], s * 76.3, F[1]), (0, s, 0)), suivant(boulon(14, 27, 21, 10), (S2[0], s * 67.3, S2[1]), (0, s, 0))), "acier", (0, s * 112, 270), "Biellette de parallélisme"))
    x, z = S; pf = f"difference(){{hull(){{{rond2(x, z, 20)}{rond2(*S2, 17)}translate([{x - 26},{z + 20}])square([52,8]);}}{rond2(x, z, 10.2)}{rond2(*S2, 7.2)}}}"
    ps = cad(xz(pf, 40, 50) + xz(pf, -50, -40) + dif(pav(x - 26, x + 26, -49, 49, z + 20, z + 28) + cz(x, 0, 24, z + 10.3, z + 21), cz(x, 0, 14.3, z - 10, z + 40)) + pav(x - 6, x + 22, -41, 41, S2[1] - 15, S2[1] - 9), 36)
    R += [("cric_rouleur", "porte_sellette", ps, "acier_noir", (70, 0, 430), "Porte-sellette"), ("cric_rouleur", "axe_sellette", reunir(ax(plein(10, -60.5, 60.5), (x, 0, z), (0, 1, 0), .8, 28), *[ax(anneau(8.8, 13, 0, 1.4), (x, s * 58.4, z), (0, s, 0), .2, 24) for s in (-1, 1)]), "acier", (70, -110, 430), "Porte-sellette")]
    z += 28.05; c = dif(f"translate([{x},0,{z}])rotate_extrude()offset(1.2)offset(-1.2)polygon([[0,0],[40,0],[56,9],[58,26],[52,26],[50,10],[0,10]]);", *[f"translate([{x},0,{z + 27}])rotate([0,0,{a}])rotate([90,0,0])cylinder(r=15,h=140,center=true);" for a in (45, 135)]) + cz(x, 0, 14, z - 17, z + 1)
    R.append(("cric_rouleur", "sellette", cad(c, 60), "acier", (70, 0, 485), "Sellette pivotante")); return R
def cric_roues():
    R = []; la = "Roue avant en acier"
    for s, n in ((-1, "d"), (1, "g")):
        ro = [(8.4, 0), (22, 0), (24, 7), (32, 7), (34, 0), (38, 0), (40, 3), (40, 41), (38, 44), (34, 44), (32, 37), (24, 37), (22, 44), (8.4, 44)]
        R.append(("roulettes_manche", "roue_" + n, ax(ro, (-60, s * 90, 40), (0, s, 0), 1.2, 44, 2), "acier_noir", (0, s * 45, 110), la))
        R.append(("roulettes_manche", "clip_" + n, reunir(ax(anneau(8.3, 14, 0, 2), (-60, s * 135, 40), (0, s, 0), .3, 28), ax([(8.05, 0), (13, 0), (13, 1.5), (8.05, 1.5)], (-60, s * 139, 40), (0, s, 0), .2, 24)), "acier", (0, s * 72, 110), la))
        ro, ch, rl = roulette(29, 26, 121.7, -24); o = (-540, s * 114, 121.7); e = (0, 0, 0)
        R.append(("roulettes_manche", "pivotante_roue_" + n, bouge(ro, o), "acier_noir", e, "Roulette arrière pivotante")); R.append(("roulettes_manche", "pivotante_chape_" + n, reunir(bouge(ch, o), ax(plein(8, 113, 142), (-540, s * 114, 0), (0, 0, 1), .8, 24)), "acier", e, "Roulette arrière pivotante"))
        R.append(("roulettes_manche", "pivotante_billes_" + n, bouge(rl, o), "chrome", (0, 0, 20), "Butée à billes")); R.append(("roulettes_manche", "pivotante_ecrou_" + n, ax([(8.1, 0), (13, 0), (13, 9), (8.1, 9)], (-540, s * 114, 129.2), (0, 0, 1), .8, 6, 1), "acier", (0, 0, 150), "Roulette arrière pivotante"))
    return R
def engrenage(r, h, n=10):
    A = np.arange(4 * n) * np.pi / 2 / n; return f"linear_extrude({h})difference(){{polygon([{','.join('[%.2f,%.2f]' % ((r if i % 4 < 2 else r * .74) * np.cos(a), (r if i % 4 < 2 else r * .74) * np.sin(a)) for i, a in enumerate(A))}]);circle(6.05);}}"
def cric_manche():
    o = np.array([H[0], 0, H[1]]); la = "Chape du manche et galet de pompe"; ha = (0, 1, 0)
    def f(p):
        t = (p - o) @ UM; w = np.linalg.norm(p - o - t[:, None] * UM, axis=1); d = arrondi2(w - 25, np.abs(t - 49) - 61, 2.5); d = uni(8, d, cyl(p, 1, (H[0], H[1]), 18, -64, 64, 2))
        fo = np.maximum(fuseau(p[:, 0], p[:, 2], (H[0], H[1]), (XT, 150), 17, 7.2), np.abs(np.abs(p[:, 1]) - 15) - 4); d = uni(4, d, fo)
        d = np.maximum(d, -np.maximum(w - 17.4, -t)); d = np.maximum(d, -(np.hypot(w, 0) - 6.3)); return np.maximum(np.maximum(d, -(np.maximum(np.abs(np.abs(p[:, 1]) - 62) - 14, np.hypot(p[:, 0] - H[0], p[:, 2] - H[1]) - 8.1))), -(np.hypot(p[:, 0] - XT, p[:, 2] - 150) - 5.1))
    ch = mouler(f, (-660, -66, 130), (-525, 66, 272), 2.1, .04, 50); e = np.array([-70, 0, 150.]); R = [("roulettes_manche", "chape", ch, "rouge", tuple(e), la)]
    R.append(("roulettes_manche", "galet", reunir(ax(anneau(5.1, 8, -10.5, 10.5), (XT, 0, 150), ha, .8, 24), ax(plein(5, -21, 21), (XT, 0, 150), ha, .6, 18)), "acier", tuple(e), la))
    for s, n in ((-1, "av"), (1, "ar")): R.append(("roulettes_manche", "pivot_" + n, suivant(boulon(16, 27, 24, 12), (H[0], s * 76.2, H[1]), (0, s, 0)), "acier", (e[0], s * 60, e[2]), "Vis de pivot du manche"))
    # manche en deux tubes, poignée, pignon de la commande de descente
    tb = lambda t0, t1, r, ri: ax([(ri, t0), (r - 1, t0), (r, t0 + 1), (r, t1 - 1), (r - 1, t1), (ri, t1)], o, UM, .3, 30)
    bas = reunir(ax([(0, 3), (17, 3), (17, 14), (0, 14)], o, UM, .6, 30), tb(13.5, 400, 17, 14.6)); haut = reunir(tb(352, 392, 14.4, 12), ax([(12, 391), (14.4, 391), (17, 400.3), (17, 760), (14.6, 760), (14.6, 402), (12, 396)], o, UM, .3, 30))
    e1 = e + UM * 125; R.append(("roulettes_manche", "manche_bas", bas, "chrome", tuple(e1), "Manche, partie basse")); e2 = e + UM * 60 + [-105, 0, 40.]; R.append(("roulettes_manche", "manche_haut", haut, "chrome", tuple(e2), "Manche, partie haute"))
    gr = [(17.1, 640), (20, 640)]
    for z in range(645, 748, 8): gr += [(21, z), (21, z + 4.5), (19.6, z + 5.5), (19.6, z + 7)]
    R.append(("roulettes_manche", "poignee", ax(gr + [(21, 756), (21, 764), (17, 768), (0, 768), (0, 760.2), (17.1, 760.2)], o, UM, .5, 30), "grip", tuple(e2 + UM * 60), "Manche, partie haute"))
    mo = [(17.1, 180), (24, 180), (26, 186), (26, 300), (24, 306), (17.1, 306)]; R.append(("roulettes_manche", "mousse", ax(mo, o, UM, 2, 30, 3), "grip", tuple(e1), "Fourreau de protection en mousse"))
    pi = suivant(reunir(cad(f"translate([0,0,-34]){engrenage(15, 7)}", 24), ax(plein(6, -37, 2.9), (0, 0, 0), (0, 0, 1), .5, 20)), o, UM); R.append(("roulettes_manche", "pignon", pi, "acier", tuple(e - UM * 45), "Pignon de commande de la vis de descente")); return R

# ================================================================ groupe hydraulique et clapets du cric
E0 = np.array([-10., -285., 45.]); VA = {"asp": (-30, 48), "ref": (30, 48), "lim": (30, 82)}
def cric_groupe():
    R = []; G = lambda n, m, mat, e, l: R.append(("groupe_hydraulique", n, m, mat, tuple(E0 + e), l)); K = lambda n, m, mat, e, l: R.append(("clapets_joints", n, m, mat, tuple(E0 + e), l)); X = (1, 0, 0); c0 = (0, 0, Zc)
    corps = pav(-575, -530.05, -69.5, 69.5, 24, 118) + pav(-625, -574, -69.5, 69.5, 24, 105)
    tr = [cx(0, Zc, 29.1, -545, -520), cz(XT, 0, 7.15, 40, 120), cz(XT, 0, 10.6, 95, 120), cz(-543, 31.5, 7.1, 101, 130), cz(-543, 31.5, 3, 80, 110)] + [cy(*b, 7.05, *q) for b in Bv for q in ((50, 80), (-80, -50))] + [cx(y, z, 7.05, -640, -590) + cx(y, z, 3.2, -600, -580) for y, z in VA.values()] + [cx(s * 64, Zc, 1.2, -540, -520) for s in (-1, 1)]
    G("bloc", cad(dif(f"intersection(){{union(){{{corps}}}translate([-577.5,0,0])linear_extrude(200){rr(95.2, 139, 9)}}}", *tr), 28), "fonte", (0, 0, 0), "Bloc de pompe (canaux et sièges de clapets)")
    G("cylindre", ax([(24, -542.9), (29, -542.9), (29, -531), (28, -530), (28, -404.4), (24, -404.4)], c0, X, .5, 52), "acier", (78, 0, 0), "Cylindre du vérin")
    pi = [(0, -491), (22, -491), (23.9, -489), (23.9, -484), (21, -484), (21, -477), (23.9, -477), (23.9, -468), (22, -467), (20, -467), (20, -350), (16, -345), (0, -342)]; G("tige", ax(pi, c0, X, .3, 48), "chrome", (190, 0, 0), "Piston et tige du vérin")
    K("joint_piston", ax([(21.05, -483.8), (23.95, -483.8), (23.95, -477.2), (21.05, -477.2)], c0, X, .5, 44), "joint", (150, 0, 0), "Pochette de joints : joint de piston")
    G("reservoir", reunir(ax([(42, -527.4), (45, -527.4), (45, -407.1), (42, -407.1)], c0, X, .6, 60), ax([(5.2, 41.9), (9, 41.9), (9, 48), (5.2, 48)], (-440, 0, Zc), (0, 0, 1), .4, 24)), "rouge", (410, 0, 0), "Réservoir d'huile")
    G("bouchon", ax([(0, 40), (5, 40), (5, 48.1), (8.5, 48.1), (9, 51), (6, 52), (0, 52)], (-440, 0, Zc), (0, 0, 1), .8, 24), "joint", (410, 0, 32), "Bouchon de remplissage")
    ec = cad(f"translate([-404.3,0,{Zc}])rotate([0,90,0])difference(){{union(){{cylinder(r=47,h=9);intersection(){{cylinder(r=44,h=16);linear_extrude(16)circle(r=43,$fn=6);}}}}translate([0,0,-1])cylinder(r=20.4,h=30);translate([0,0,9])cylinder(r=24,h=20);}}", 60); G("ecrou", ec, "acier", (448, 0, 0), "Écrou de fermeture")
    K("racleur", ax([(20.05, -395.2), (23.9, -395.2), (23.9, -390), (21.5, -388), (20.05, -389)], c0, X, .4, 44), "joint", (468, 0, 0), "Pochette de joints : joint racleur de tige")
    for n, x, e in (("ar", -530, 395), ("av", -407, 430)): K("joint_reservoir_" + n, ax([(42, x + .1), (45, x + .1), (45, x + 2.5), (42, x + 2.5)], c0, X, .5, 52), "joint", (e, 0, 0), "Pochette de joints : joint de réservoir")
    K("joint_cylindre", ax([(24, -544.9), (29, -544.9), (29, -543), (24, -543)], c0, X, .4, 44), "joint", (45, 0, 0), "Pochette de joints : joint de cylindre")
    # noix de poussée, ressorts de rappel
    no = cad(dif(cy(Q[0], Zc, 23, -51, 51), cx(0, Zc, 20.3, -400, -341.8)) , 44); R.append(("cric_rouleur", "noix", reunir(no, *[ax(plein(14, 50.9, 68), (Q[0], 0, Q[1]), (0, s, 0), 1, 32) for s in (-1, 1)]), "acier", (0, 0, 210), "Noix de poussée du bras"))
    for s, n in ((-1, "av"), (1, "ar")):
        re = [ressort(4.6, .9, 0, 128, 40, 9, 5), bouge(tourner(sens(tube(np.array([(4.6, 0, 126), (3, 0, 131), (0, 0, 136), (0, 0, 143)]), .9, 5)), 0), (0, 0, 0)), sens(tube(np.array([(4.6, 0, 1), (3, 0, -3), (0, 0, -7), (0, 0, -22)]), .9, 5))]
        cr = sens(tube(np.array([(Q[0] + 15 * np.cos(t), s * 64, Q[1] + 15 * np.sin(t)) for t in np.linspace(np.pi, 3.05 * np.pi, 22)]), .9, 5)); R.append(("cric_rouleur", "ressort_" + n, reunir(*[suivant(m, (-512, s * 64, Zc), X) for m in re], cr), "chrome", (0, s * 26 if s > 0 else -26, 210), "Ressort de rappel du bras"))
    for s, n in ((-1, "av"), (1, "ar")): R.append(("cric_rouleur", "vis_bloc_" + n, reunir(*[suivant(boulon(14, 24, 21, 10), (x, s * 76.2, z), (0, s, 0)) for x, z in Bv]), "acier", (0, s * 48, 110), "Vis de fixation du groupe"))
    # pompe
    Z = (0, 0, 1); pp = [(0, 62), (6, 62), (7, 63.5), (7, 130), (12, 130), (13, 131), (13, 141), (12, 142), (0, 142)]; K("piston_pompe", ax(pp, (XT, 0, 0), Z, .4, 32), "chrome", (0, 0, 78), "Piston de pompe et son ressort")
    K("ressort_pompe", bouge(ressort(10, 1.2, 105.2, 129.8, 4.5, 16, 6), (XT, 0, 0)), "acier", (0, 0, 52), "Piston de pompe et son ressort"); K("joints_pompe", ax([(7.05, 95.2), (10.5, 95.2), (10.5, 98), (7.6, 98.4), (7.6, 99), (10.5, 99.4), (10.5, 104.6), (7.05, 104.6)], (XT, 0, 0), Z, .3, 32), "joint", (0, 0, 30), "Pochette de joints : joint et bague d'appui de pompe")
    # vis de descente : bille poussée sur son siège, pignon
    vd = reunir(ax([(0, 109), (3, 107.5), (5, 109), (7, 110), (7, 113), (5.4, 113.2), (5.4, 115.2), (7, 115.4), (7, 118), (6, 119), (6, 146), (0, 146)], (-543, 31.5, 0), Z, .25, 28), bouge(cad(f"translate([0,0,136]){engrenage(16, 7)}", 24), (-543, 31.5, 0))); K("vis_descente", vd, "acier", (0, 0, 62), "Vis de descente, son pignon et sa bille"); K("bille_descente", bille((-543, 31.5, 104), 3), "chrome", (0, 0, 24), "Vis de descente, son pignon et sa bille")
    # clapets à bille : bouchon, ressort, bille
    mx = (-1, 0, 0)
    for n, l in (("asp", "Clapet d'aspiration (bille et bouchon)"), ("ref", "Clapet de refoulement (bille, ressort et bouchon)"), ("lim", "Limiteur de charge (bille, ressort taré et vis de réglage plombée)")):
        y, z = VA[n]; r = {"asp": 4, "ref": 4, "lim": 2.8}[n]; K(n + "_bille", bille((-590.4 - r, y, z), r), "chrome", (-26, 0, 0), l)
        if n != "asp": K(n + "_ressort", suivant(ressort(3.6, .8, 0, 18.6, 6, 14, 5) if n == "ref" else reunir(ax(plein(4.6, 0, 3, .4), (0, 0, 0), (0, 0, 1), .2, 18), ressort(4, 1.2, 3, 22.2, 5, 14, 5)), (-590.6 - 2 * r + (.4 if n == "ref" else 0), y, z), mx), "acier", (-46, 0, 0), l)
        x = {"asp": -608, "ref": -617, "lim": -618.5}[n]; h = 625.1 + x + 1.5                                     # face intérieure du bouchon, longueur vissée
        K(n + "_vis", suivant(cad(f"difference(){{union(){{cylinder(r=7,h={h});translate([0,0,{h}])cylinder(r=10,h=8,$fn=6);}}translate([0,0,{h + 3}])cylinder(r=4,h=9,$fn=6);}}", 26), (x, y, z), mx), "laiton" if n == "lim" else "acier", (-78, 0, 0), l)
    return R

# ================================================================ coupes de principe (éclaté seulement) : u à droite, v vers le haut, face à w = 0
def coupes():
    R = []; txt = {1: "ASPIRATION", 2: "REFOULEMENT", 3: "DESCENTE"}; lab = {1: "Coupe de principe 1 : aspiration (manche levé)", 2: "Coupe de principe 2 : refoulement (manche abaissé)", 3: "Coupe de principe 3 : descente (vis desserrée)"}
    q = lambda u0, u1, v0, v1: f"translate([{u0},{v0}])square([{u1 - u0},{v1 - v0}]);"; ti = 60.
    for i, a0 in ((1, -830.), (2, -450.), (3, -70.)):
        up = {1: 168, 2: 130, 3: 130}[i]; ub = {1: 222, 2: 246, 3: 234}[i]; do = 8 if i == 3 else 0
        def P3(M): c, s = np.cos(np.radians(ti)), np.sin(np.radians(ti)); X = M[0]; return np.c_[X[:, 0] + a0, X[:, 1] * s - X[:, 2] * c - 790, X[:, 1] * c + X[:, 2] * s + 46], M[1]
        A = lambda n, M, mat, e=(0, 0, 0): R.append(("groupe_hydraulique", f"g{i}_{n}", P3(M), mat, e, lab[i]))
        ex = lambda s, w0, w1, fn=28: cad(f"translate([0,0,{w0}])linear_extrude({w1 - w0}){{{s}}}", fn)
        dehors = f"offset(3)offset(-3){{{q(0, 190, 10, 185)}{q(180, 222, 10, 70)}{q(180, 318, 58, 204)}}}"
        pompe = q(50, 70, 95, 190); asp = q(20, 206, 28, 38) + q(55, 65, 36, 52) + q(50, 70, 58, 86) + "polygon([[55,52],[65,52],[70,58],[50,58]]);" + q(55, 65, 85, 96) + q(200, 210, 28, 68)
        ref = q(69, 92, 110, 118) + "polygon([[92,110],[98,104],[98,124],[92,118]]);" + q(98, 126, 104, 124) + q(125, 192, 110, 118); ver = q(190, 306, 102, 158); res = q(196, 306, 66, 95) + q(196, 306, 165, 196) + q(196, 206, 66, 96)
        des = q(150, 160, 88, 112) + "polygon([[150,88],[160,88],[165,82],[145,82]]);" + q(145, 165, 38, 82) + q(148, 162, 0, 40); lim = q(38, 51, 101, 107) + "polygon([[38,101],[38,107],[32,113],[32,95]]);" + q(-2, 32.1, 94, 114) + q(14, 24, 28, 96)
        vide = pompe + asp + ref + ver + res + des + lim + q(300, 320, 109, 151)
        A("corps", ex(f"difference(){{{dehors}{vide}}}", -30, 0), "coupe"); A("fond", ex(dehors, -35, -30), "fonte")
        # huile : réservoir (ambre), pression (rouge) ; l'espace balayé par les pièces mobiles reste libre
        W = -2.
        bas_ = asp + q(145, 165, 38, 80) + q(14, 24, 28, 96) + q(15, 32, 95, 113) + q(196, 306, 66, 95) + q(196, 306, 165, 186)
        if i == 1: bas_ += q(50, 70, 86, up) + q(69, 92, 110, 118) + q(38, 51, 101, 107)
        if i == 3: bas_ += q(50, 70, 86, up) + q(69, 92, 110, 118) + q(38, 51, 101, 107)
        hau = q(98, 126, 104, 124) + q(125, 192, 110, 118) + q(150, 160, 88, 112) + q(190, ub, 102, 158) + ("polygon([[150,88],[160,88],[165,82],[145,82]]);" if i == 3 else "")
        if i == 2: hau += q(50, 70, 86, up) + q(69, 93, 110, 118) + "polygon([[92,110],[98,104],[98,124],[92,118]]);" + q(38, 51, 101, 107)
        A("huile", ex(f"offset(-.15)difference(){{union(){{{bas_}}}{hau if i == 2 else ''}}}", -29.9, W), "huile"); A("pression", ex(f"offset(-.15){{{hau}}}", -29.9, W), "pression" if i != 3 else "retour")
        # pièces mobiles : demi-corps non coupés
        cyl_ = lambda P_, o, d, r=.6: ax(P_, o, d, r, 32)
        w0 = -11.
        pl = cyl_([(0, up), (8.4, up), (9.8, up + 2), (9.8, 214 + up - 130), (15, 214 + up - 130), (15, 224 + up - 130), (0, 224 + up - 130)], (60, 0, w0), (0, 1, 0)); A("piston", pl, "chrome")
        A("joint", reunir(cyl_(anneau(9.9, 14, 185.1, 191), (60, 0, w0 - 3), (0, 1, 0))), "joint")
        A("tige", cyl_([(0, ub), (25, ub), (27.8, ub + 2), (27.8, ub + 8), (25.5, ub + 8.3), (25.5, ub + 15), (27.8, ub + 15.3), (27.8, ub + 24), (20.5, ub + 24.2), (20.5, 345), (0, 345)], (0, 130, -2.), (1, 0, 0)), "chrome"); A("joint2", cyl_(anneau(25.6, 27.95, ub + 8.4, ub + 14.9), (0, 130, -2.), (1, 0, 0)), "joint")
        b1 = 69. if i == 1 else 62.; b2 = 107. if i == 2 else 101.; b3 = 80. - do; b4 = 29.
        A("billes", reunir(*[bille((u, v, -3), 7.6, 11) for u, v in ((60, b1), (b2, 114), (155, b3))] + [bille((b4 - .5, 104, -3), 5.6, 11)]), "bille")
        A("ressorts", reunir(suivant(ressort(5.5, 1, 0, 126 - b2 - 7, 3, 14, 6), (b2 + 6.6, 114, -4), (1, 0, 0)), suivant(ressort(6, 1.5, 0, 13, 3, 14, 6), (b4 - 6, 104, -4), (-1, 0, 0))), "acier")
        A("vis_descente", cyl_([(0, 72.2 - do), (4, 72.2 - do), (6.8, 69 - do), (6.8, 6 - do), (13, 5 - do), (13, -4 - do), (0, -4 - do)], (155, 0, -5.), (0, 1, 0)), "laiton"); A("vis_limiteur", cyl_([(0, -10), (9.6, -10), (9.6, 9.8), (0, 9.8)], (0, 104, -8.), (1, 0, 0)), "laiton")
        # flèches et repères
        def fl(p, q_, l=3.4): p, q_ = np.array(p, float), np.array(q_, float); d = (q_ - p) / np.linalg.norm(q_ - p); n = np.array([-d[1], d[0]]); z = q_ - d * 10; V = [p + n * l / 2, z + n * l / 2, z + n * l * 1.25, q_, z - n * l * 1.25, z - n * l / 2, p - n * l / 2]; return ex(f"polygon({[[round(float(c), 2) for c in v] for v in V]});", W + .05, W + .8)
        FL = {1: [((190, 33), (150, 33)), ((130, 33), (85, 33)), ((205, 62), (205, 42))] + [((60, 128), (60, 156))], 2: [((60, 98), (60, 122))[::-1], ((132, 114), (178, 114)), ((196, 130), (232, 130))], 3: [((226, 130), (194, 130)), ((184, 114), (163, 114)), ((168, 33), (196, 33)), ((205, 42), (205, 68))]}[i]
        A("fleches", reunir(*[fl(*x) for x in FL]), "encre_claire")
        gros = [fl((30, 225), (30, 262), 6), ] if i == 1 else [fl((30, 262), (30, 225), 6), fl((330, 172), (365, 172), 6)] if i == 2 else [fl((365, 172), (330, 172), 6)]
        A("fleches_ext", reunir(*[bouge(m, (0, 0, -6)) for m in gros]), "pression")
        T = [ecrit(t, 11, u, v, .02, e=.5) for t, u, v in (("1", 40, 66), ("2", 112, 128), ("3", 175, 62), ("4", 22, 118))]
        A("reperes", reunir(*T), "encre")
        ca = [(-10, -72), (330, -22)]; pl = bouge(plaque(ca[0][0], ca[1][0], ca[0][1], ca[1][1], -8, -2, 6, .8), (0, 0, 0)); A("cartouche", pl, "encre_claire")
        A("titre", reunir(ecrit(f"{i}. {txt[i]}", 15, 160, -40, -1.98, e=.4), ecrit("1 aspiration   2 refoulement   3 vis de descente   4 limiteur", 9, 160, -62, -1.98, large=318, e=.4)), "encre")
    return [(p, n, m, k, e, l) for p, n, m, k, e, l in R]

# ================================================================ chandelles
def cremaillere():
    R = []; A = lambda n, m, mat, e: R.append(("chandelles", "crem_" + n, m, mat, e, "Chandelle à crémaillère")); z1 = 232.; w0, w1 = 98., 33.; t = np.degrees(np.arctan2(w0 - w1, z1)); L = z1 / np.cos(np.radians(t))
    f = f"difference(){{polygon([[-{w0},0],[{w0},0],[{w1},{L:.1f}],[-{w1},{L:.1f}]]);offset(9)offset(-9)polygon([[-70,-12],[70,-12],[58,34],[-58,34]]);offset(8)offset(-8)polygon([[-54,62],[54,62],[30,{L - 70:.1f}],[-30,{L - 70:.1f}]]);}}"
    G = [cad("".join(f"rotate([0,0,{a}])translate([0,-{w0},0])rotate([{90 - t},0,0])translate([0,0,-3])linear_extrude(3){f}" for a in (0, 90, 180, 270)), 20)]
    G.append(cad("".join(f"rotate([0,0,{a}])translate([{w0 - 6},{w0 - 6},0])linear_extrude(4){rr(36, 36, 8)}" for a in (0, 90, 180, 270)), 20)); G.append(cad(f"difference(){{translate([0,0,128])linear_extrude(134)difference(){{{rr(38, 38, 4)}{rr(29.6, 29.6, 1)}}}{cy(0, 246, 4.3, -30, 30)}}}translate([0,0,230])linear_extrude(4)difference(){{{rr(70, 70, 6)}{rr(37, 37, 3)}}}", 16)); A("pied", reunir(*G), "rouge", (0, 0, 0))
    dents = "".join(f"polygon([[14.5,{z}],[7.5,{z}],[14.5,{z + 11}]]);" for z in np.arange(150, 318, 14)); col = cad(xz(f"difference(){{translate([-14.5,140])square([29,200]);{dents}}}", -14.5, 14.5), 12)
    te = cad(xz("offset(2)offset(-2)polygon([[-22,338],[22,338],[52,362],[52,376],[40,376],[26,356],[-26,356],[-40,376],[-52,376],[-52,362]]);", -26, 26), 20); col = cad(dif(xz(f"difference(){{translate([-14.5,140])square([29,200]);{dents}}}", -14.5, 14.5), cy(0, 246, 4.3, -30, 30)), 12); A("colonne", reunir(col, te), "fonte", (0, 0, 165))
    A("cliquet", reunir(cad(dif(pav(19.1, 46, -23, -17, 236, 270) + pav(19.1, 46, 17, 23, 236, 270) + pav(19.05, 22, -23, 23, 236, 242), cy(36, 254, 5.1, -30, 30)), 24)), "rouge", (0, 0, 0))
    A("levier", reunir(cad(xz("difference(){union(){hull(){translate([36,254])circle(10);translate([24,262])circle(3);}hull(){translate([36,254])circle(9);translate([50,250])circle(6);}}translate([36,254])circle(5.1);}", -16, 16), 28), ax(plein(5, -27, 27), (36, 0, 254), (0, 1, 0), .8, 20), sens(tube(courbe([(50, 0, 250), (80, 0, 244), (112, 0, 222), (122, 0, 196)], 14)[0], 5, 12)), ax(plein(7.5, 0, 44), (119, 0, 204), (.28, 0, -.96), 2, 18)), "acier", (75, 0, 30))
    A("goupille", reunir(ax(plein(4, -52, 20), (0, 0, 246), (0, 1, 0), 1, 16), sens(tube(np.array([(11 * np.cos(x), -62 + 11 * np.sin(x), 246) for x in np.linspace(0, 2 * np.pi, 25)[:-1]]), 1.6, 7, ferme=True))), "chrome", (0, -62, 0)); return R
def goupille():
    R = []; A = lambda n, m, mat, e: R.append(("chandelles", "goup_" + n, m, mat, e, "Chandelle à goupille")); G = [ax(anneau(21.2, 26, 92, 262), (0, 0, 0), (0, 0, 1), 1, 36), ax(anneau(26.1, 31, 246, 262), (0, 0, 0), (0, 0, 1), 1, 36)]
    for k in range(4):
        a = np.radians(45 + 90 * k); u = np.array([np.cos(a), np.sin(a), 0]); G.append(sens(tube(courbe([u * 24 + [0, 0, 222], u * 60 + [0, 0, 150], u * 118 + [0, 0, 16], u * 124 + [0, 0, 6]], 16)[0], 11, 16))); G.append(ax([(0, 0), (22, 0), (22, 4), (12, 8), (0, 8)], u * 124, (0, 0, 1), 1, 28)); G.append(sens(tube(np.array([u * 24 + [0, 0, 108], u * 80 + [0, 0, 108]]), 7, 12)))
        b = a + np.pi / 2; v = np.array([np.cos(b), np.sin(b), 0]); G.append(sens(tube(np.array([u * 103 + [0, 0, 52], v * 103 + [0, 0, 52]]), 6.5, 12)))
    A("pied", reunir(*G), "jaune", (0, 0, 0)); zt = np.arange(140, 330, 32)
    col = cad(dif("".join(["translate([0,0,120])linear_extrude(230)difference(){circle(21);circle(16.5);}"]), *[cy(0, z, 6.2, -40, 40) for z in zt]), 40); te = cad(xz("offset(2)offset(-2)polygon([[-24,350],[24,350],[50,372],[50,386],[40,386],[22,364],[-22,364],[-40,386],[-50,386],[-50,372]]);", -26, 26) + "translate([0,0,345])cylinder(r=26,h=7);", 32); A("colonne", reunir(col, te), "acier", (0, 0, 165))
    k = float(zt[zt > 262][0]); A("broche", reunir(ax(plein(6, -52, 40, 2), (0, 0, k), (0, 1, 0), .8, 20), sens(tube(np.array([(0, -46, k), (0, -58, k), (0, -64, k - 8), (0, -64, k - 40)]), 4, 10)), chaine((0, -60, k - 38), (0, -30, 160), 13, 1.5)), "chrome", (0, -66, 0)); return R
def bouteille():
    R = []; A = lambda n, m, mat, e, l="Corps du cric bouteille": R.append(("cric_bouteille", n, m, mat, e, l)); Z = (0, 0, 1); Y = np.array([62., 0, 0])
    so = cad(dif(f"hull(){{linear_extrude(12){rr(140, 120, 16)}translate([4,0,0])linear_extrude(24){rr(118, 96, 24)}}}translate([62,0,10])cylinder(r=19,h=26);", cz(0, 0, 37.2, 18, 40), cz(62, 0, 11.1, 18, 50), cx(-34, 13, 6.1, 45, 90)), 36); A("semelle", so, "bleu", (0, 0, 0))
    A("cylindre", ax([(17, 18.2), (23, 18.2), (23, 156), (17, 156)], (0, 0, 0), Z, .6, 40), "acier", (0, 0, 38), "Cylindre et tige"); A("reservoir", ax([(34, 18.2), (37, 18.2), (37, 156), (34, 156)], (0, 0, 0), Z, .5, 48), "bleu", (0, 0, 175))
    A("bouchon", ax([(0, 0), (4, 0), (7, 1), (7, 5), (0, 6)], (0, -36.8, 132), (0, -1, 0), .8, 18), "joint", (0, -24, 175)); A("ecrou", cad("translate([0,0,156.1])difference(){union(){cylinder(r=39,h=9);cylinder(r=36,h=20,$fn=6);}translate([0,0,-1])cylinder(r=16.3,h=30);}", 44), "acier", (0, 0, 222), "Écrou de réservoir")
    A("tige", ax([(10.2, 60), (16.8, 60), (16.8, 78), (16, 79), (16, 198), (14, 200), (10.2, 200)], (0, 0, 0), Z, .5, 40), "chrome", (0, 0, 275), "Cylindre et tige")
    A("vis", reunir(bouge(filet(9.9, 92, 212, 4, 24), (0, 0, 0)), ax([(0, 211), (17, 211), (21, 214), (21, 221), (18, 223), (14, 221.5), (0, 221.5)], (0, 0, 0), Z, 1, 36)), "acier", (0, 0, 355), "Vis de rallonge et tête")
    A("pompe", reunir(ax([(6.1, 18.2), (11, 18.2), (11, 36.2), (15, 36.2), (15, 46), (12, 48), (12, 88), (6.1, 88)], Y, Z, .6, 28), ax(plein(6, 56, 118), Y, Z, .8, 22)), "acier", (0, 0, 72), "Pompe et levier")
    A("levier", cad(xz("difference(){union(){hull(){translate([62,112])circle(9);translate([44,122])circle(9);}hull(){translate([62,112])circle(9);translate([96,124])circle(9);}}translate([62,112])circle(4.2);translate([44,122])circle(4.2);}", 7, 12) + xz("difference(){union(){hull(){translate([62,112])circle(9);translate([44,122])circle(9);}hull(){translate([62,112])circle(9);translate([96,124])circle(9);}}translate([62,112])circle(4.2);translate([44,122])circle(4.2);}", -12, -7) + cy(62, 112, 4.1, -15, 15) + cy(44, 122, 4.1, -15, 15) + "translate([88,0,122])rotate([0,68,0])difference(){cylinder(r=13,h=52);translate([0,0,6])cylinder(r=10,h=60);}", 26), "bleu", (22, 0, 118), "Pompe et levier")
    A("vis_descente", ax([(0, 58), (6, 58), (6, 74), (10, 74), (10, 86), (0, 86)], (0, -34, 13), (1, 0, 0), .6, 20), "laiton", (38, 0, 0), "Vis de descente"); return R

# ================================================================ cales, tampons
def cales():
    R = []; pr = "offset(2)offset(-2)polygon([[-95,0],[95,0],[95,8],[78,14],[60,40],[38,72],[14,96],[-8,108],[-28,108],[-95,14]]);"; de = "".join(f"translate([{x},{z}])rotate({a})square([9,5],center=true);" for x, z, a in ((69, 27, -57), (57, 45, -57), (45, 62, -53), (32, 79, -46), (18, 93, -38)))
    c = cad(dif(xz(f"difference(){{{pr}{de}offset(6)offset(-6)polygon([[-58,22],[10,22],[2,66],[-20,72]]);}}", -50, 50), "".join(xz(f"translate([{x},0])square([10,8],center=true);", -60, 60) for x in range(-75, 90, 25))), 18)
    bd = reunir(*[cad(xz(f"difference(){{offset(-5){pr.split('offset(-2)')[1]}offset(-11){pr.split('offset(-2)')[1]}offset(8)offset(-2)polygon([[-58,22],[10,22],[2,66],[-20,72]]);}}", *sorted((s * 50.02, s * 50.8))), 12) for s in (-1, 1)])
    for n, a, k in (("a", 0, 0), ("b", 250, 180)):
        for m, mat, q in ((c, "caoutchouc", "corps_"), (bd, "jaune", "bande_")): R.append(("cales", q + n, bouge(tourner(m, k), (a, 0, 0)), mat, (0, 0, 0), None))
    co = courbe([(-44, 10, 25.2), (-22, -40, 27), (6, -86, 8), (125, -110, 5), (244, -86, 8), (272, -40, 27), (294, 10, 25.2)], 44)[0]; return R + [("cales", "corde", sens(tube(co, 3, 8)), "encre_claire", (0, 0, 0), None)]
def tampons():
    R = []; A = lambda n, m, mat, e, l: R.append(("tampon_cric", n, m, mat, e, l)); x, z = S[0], S[1] + 38.15; rai = lambda r, h, w, p: dif(f"rotate_extrude()offset(1.5)offset(-1.5)polygon([[0,0],[{r - 3},0],[{r},5],[{r},{h}],[0,{h}]]);", f"translate([0,0,{h}])cube([{w},{2 * r + 9},{2 * p}],center=true);")
    A("sellette", bouge(cad(rai(47, 30, 14, 14), 52), (x + 150, 0, z)), "caoutchouc", (70, 0, 535), "Tampon rond à rainure, posé dans la sellette"); s = (450., -385.)
    A("haut", bouge(tourner(cad(rai(32, 48, 9, 20) + "".join(f"rotate([0,0,{a}])translate([32,0,24])cube([2.4,5,36],center=true);" for a in range(0, 360, 20)), 44), 62), (*s, 0)), "caoutchouc", (0, 0, 0), "Tampon haut à rainure profonde, bas de caisse à arête")
    A("ergot", bouge(reunir(ax([(0, 0), (34, 0), (36, 3), (36, 20), (33, 23), (18, 23), (18, 26), (0, 26)], (0, 0, 0), (0, 0, 1), 1.5, 44, 3)), (s[0] + 100, s[1], 0)), "caoutchouc", (0, 0, 0), "Adaptateur à ergot, point de levage de véhicule électrique"); A("ergot_noyau", bouge(ax([(0, 26.05), (13, 26.05), (13, 42), (11, 45), (0, 45)], (0, 0, 0), (0, 0, 1), 1.2, 32, 3), (s[0] + 100, s[1], 0)), "bleu", (0, 0, 0), "Adaptateur à ergot, point de levage de véhicule électrique"); return R

# ================================================================ échelle 1/3 : grue pliante, vérin de fosse, traverse, planche (cotes réelles)
def grue():
    R = []; A = lambda n, m, mat, e, l: R.append(("grue_atelier", n, m, mat, e, l)); X0 = -720.; la = "Châssis pliant"; zp = 150.; G = []; mt = np.array([X0 + 90, 0, 0])
    G.append(tube_carre((X0 + 60, -260, zp), (X0 + 60, 260, zp), 70, 70)); G.append(tube_carre(mt + [0, 0, zp + 35], mt + [0, 0, 1420], 80, 80, 4, (1, 0, 0)))
    for s in (-1, 1): G.append(tube_carre((X0 + 230, s * 250, zp - 1), (X0 + 1480, s * 390, zp - 1), 50, 70)); G.append(cad(dif(xz("offset(8)offset(-8)polygon([[%f,95],[%f,95],[%f,195],[%f,195]]);" % (X0 + 20, X0 + 290, X0 + 290, X0 + 20), s * 262 - 34, s * 262 - 28) + xz("offset(8)offset(-8)polygon([[%f,95],[%f,95],[%f,195],[%f,195]]);" % (X0 + 20, X0 + 290, X0 + 290, X0 + 20), s * 262 + 34, s * 262 + 40)), 16)); G.append(ax(plein(12, -52, 60), (X0 + 255, s * 262, zp + 22), (0, 1, 0), 2, 18)); G.append(tube_carre(mt + [20, s * 42, 900], (X0 + 100, s * 225, zp + 30), 30, 40, 3, (1, 0, 0)))
    G.append(cad(dif(xz(f"offset(10)offset(-10)polygon([[{X0 + 30},1330],[{X0 + 150},1330],[{X0 + 140},1500],[{X0 + 50},1500]]);", 42, 50) + xz(f"offset(10)offset(-10)polygon([[{X0 + 30},1330],[{X0 + 150},1330],[{X0 + 140},1500],[{X0 + 50},1500]]);", -50, -42), cy(X0 + 95, 1465, 12.5, -80, 80)), 20)); G.append(sens(tube(courbe([(X0 + 45, -120, 1000), (X0 - 40, -120, 1010), (X0 - 40, 120, 1010), (X0 + 45, 120, 1000)], 26)[0], 13, 12))); G.append(cad(pav(X0 + 38, X0 + 52, -125, 125, 985, 1015), 8))
    A("chassis", reunir(*G), "bleu", (0, 0, 0), la); RO, CH = [], []
    for x, y, z in ((X0 + 60, -235, 115), (X0 + 60, 235, 115), (X0 + 300, -258, 114), (X0 + 300, 258, 114), (X0 + 1440, -385, 114), (X0 + 1440, 385, 114)): r, c, b = roulette(45, 32, z, -18); RO.append(bouge(r, (x, y, z))); CH += [bouge(c, (x, y, z)), bouge(b, (x, y, z))]
    A("roues", reunir(*RO), "caoutchouc", (0, 0, 0), la); A("chapes", reunir(*CH), "acier", (0, 0, 0), la)
    pv = np.array([X0 + 95, 0, 1465.]); an = np.radians(12); d = np.array([np.cos(an), 0, np.sin(an)]); hu = np.array([-np.sin(an), 0, np.cos(an)]); e1 = (0, 0, 150)
    A("fleche", reunir(tube_carre(pv - d * 40, pv + d * 800, 72, 80, 4), ax(plein(12.3, -62, 62), pv, (0, 1, 0), 2, 18), *[ax(plein(15, 0, 9), pv + d * 740 + [0, s * 36, 0], (0, s, 0), 1, 6, 1) for s in (-1, 1)], ax(plein(10, -56, 56), pv + d * 380 - hu * 56, (0, 1, 0), 1, 16), *[cad(f"translate([{(pv + d * 380)[0]},{s * 40},{(pv + d * 380)[2]}])rotate([0,-12,0])translate([-30,-4,-78])cube([60,8,60]);", 8) for s in (-1, 1)]), "bleu", e1, "Flèche et rallonge à positions")
    ra = suivant(cad(dif(f"linear_extrude(600){rr(62, 52, 4)}", *[f"translate([0,0,{z}])rotate([90,0,0])cylinder(r=10,h=90,center=true);" for z in (110, 230, 350, 470)]), 16), pv + d * 480, d); A("rallonge", ra, "chrome", (110, 0, 150 + 23), "Flèche et rallonge à positions")
    bo = pv + d * 1050; cr = [bo + [0, 0, -36], bo + [0, 0, -100]]; ho = courbe([(0, 0, 0), (0, 0, -34), (24, 0, -58), (18, 0, -92), (-14, 0, -98), (-30, 0, -74)], 26)[0] + bo + [0, 0, -152]
    A("crochet", reunir(ax(plein(9, -42, -8), bo, (0, 0, 1), 1, 16), chaine(*cr, 36, 5), ax([(0, 0), (12, 0), (14, 8), (14, 40), (8, 48), (0, 48)], bo + [0, 0, -152], (0, 0, 1), 2, 20), sens(tube(ho, 9, 12)), sens(tube(np.array([bo + [2, 0, -172], bo + [-28, 0, -224]]), 3, 6))), "acier", (110, 0, 90), "Crochet à linguet")
    p, q = mt + [58, 0, 760], pv + d * 380 - hu * 56; L = np.linalg.norm(q - p); u = (q - p) / L; B = [ax(anneau(29, 40, 40, 400), p, u, 3, 30), ax([(0, 18), (34, 18), (46, 30), (46, 66), (40, 70), (0, 70)], p, u, 3, 30), ax(plein(16, -30, 30), p, (0, 1, 0), 2, 20), cad(xz(f"translate([{p[0] - 25},{p[2] - 26}])square([44,52]);", 30, 36) + xz(f"translate([{p[0] - 25},{p[2] - 26}])square([44,52]);", -36, -30), 8), ax([(0, 398), (44, 398), (44, 424), (23, 430), (0, 430)], p, u, 3, 30)]
    A("verin", reunir(*B, suivant(bouge(reunir(ax(anneau(8, 17, 60, 170), (0, 0, 0), (0, 0, 1), 2, 20), ax(plein(8, 120, 215), (0, 0, 0), (0, 0, 1), 1, 16)), (-58, 0, 0)), p, u, (0, 1, 0))), "rouge", (45, 0, 0), "Vérin à pompe incorporée"); A("verin_tige", reunir(ax(plein(22, 380, L - 14), p, u, 1, 26), ax(plein(18, -22, 22), q, (0, 1, 0), 2, 22)), "chrome", (45, 0, 60), "Vérin à pompe incorporée"); return [(p_, n, echelle(m, 1 / 3), *k) for p_, n, m, *k in R]
def fosse():
    R = []; A = lambda n, m, mat, e, l: R.append(("verin_fosse", n, m, mat, e, l)); Z = (0, 0, 1); la = "Piétement à roulettes"; G = []; RO, CH = [], []
    for k in range(4):
        a = np.radians(45 + 90 * k); u = np.array([np.cos(a), np.sin(a), 0]); G.append(tube_carre(u * 40 + [0, 0, 150], u * 330 + [0, 0, 118], 50, 40)); G.append(cad(f"rotate([0,0,{45 + 90 * k}])translate([0,3,0])rotate([90,0,0])linear_extrude(6)polygon([[50,160],[190,148],[50,300]]);", 8)); r, c, b = roulette(38, 28, 97, -16); o = u * 312 + [0, 0, 97]; RO.append(bouge(r, o)); CH += [bouge(c, o), bouge(b, o)]
    G.append(ax(anneau(46, 60, 120, 330), (0, 0, 0), Z, 3, 36)); A("pied", reunir(*G), "bleu", (0, 0, 0), la); A("roues", reunir(*RO), "caoutchouc", (0, 0, 0), la); A("chapes", reunir(*CH), "acier", (0, 0, 0), la)
    A("corps", reunir(ax([(35, 125), (45, 125), (45, 860), (50, 862), (50, 890), (48, 894), (35, 894)], (0, 0, 0), Z, 1.5, 36), sens(tube(courbe([(46, 0, 640), (92, 0, 660), (92, 0, 780), (46, 0, 800)], 24)[0], 11, 12))), "bleu", (0, 0, 70), "Vérin et pompe à pédale")
    A("tige1", ax([(24, 500), (34, 500), (34, 1120), (38, 1122), (38, 1140), (24, 1140)], (0, 0, 0), Z, 1.5, 32), "chrome", (0, 0, 130), "Tiges télescopiques (deux étages)"); A("tige2", ax(plein(23, 700, 1300, 2), (0, 0, 0), Z, 1.5, 28), "chrome", (0, 0, 190), "Tiges télescopiques (deux étages)")
    pm = np.array([0, -105., 0]); A("pompe", reunir(cad(pav(-38, 38, -150, -58, 205, 300) + pav(-20, 20, -62, -44, 220, 285), 8), ax(anneau(12, 22, 299, 340), pm, Z, 2, 22), ax(plein(11, 320, 378), pm, Z, 1, 18), sens(tube(courbe([(0, -108, 372), (0, -180, 392), (0, -330, 330), (0, -380, 291)], 20)[0], 11, 12)), cad("translate([0,-398,292])rotate([-28,0,0])cube([110,70,10],center=true);translate([-45,-150,240])rotate([0,90,0])cylinder(r=14,h=90);", 18)), "rouge", (0, -28, 0), "Vérin et pompe à pédale")
    P1 = [cad(f"translate([0,0,1322])linear_extrude(12)difference(){{{rr(200, 200, 24)}for(k=[0:3])rotate(k*90)translate([62,0]){rr(50, 14, 6)}}}translate([0,0,1300.5])cylinder(r=36,h=22);", 28)]
    for k in range(4): a = 90 * k; P1.append(cad(f"rotate([0,0,{a}]){{translate([50,-14,1334.5])cube([170,28,10]);translate([204,-14,1344])cube([16,28,52]);translate([76,0,1344])cylinder(r=13,h=14,$fn=6);}}", 12))
    A("plateau", reunir(*P1), "acier_noir", (0, 0, 245), "Plateau à griffes réglables"); A("chaine", reunir(chaine((95, 20, 1346), (95, 120, 1336), 24, 3.5), chaine((95, 120, 1336), (60, 175, 1250), 24, 3.5)), "chrome", (0, 0, 245), "Plateau à griffes réglables"); return [(p_, n, echelle(m, 1 / 3), *k) for p_, n, m, *k in R]
def traverse():
    R = []; A = lambda n, m, mat, e, l: R.append(("traverse_moteur", n, m, mat, e, l)); z = 330.; A("poutre", reunir(tube_carre((-600, 0, z), (600, 0, z), 50, 50, 4), *[ax(plein(9, 0, 22), (s * 560, -25, z), (0, -1, 0), 2, 6, 1) for s in (-1, 1)]), "noir", (0, 0, 0), "Poutre et pieds réglables")
    for s, n in ((-1, "g"), (1, "d")):
        A("pied_" + n, reunir(tube_carre((s * 420, 0, z), (s * 745, 0, z), 40, 40, 3), tube_carre((s * 725, 0, z - 20), (s * 725, 0, z - 110), 36, 36, 3, (1, 0, 0)), cad(f"translate([{s * 725},0,{z - 122}])linear_extrude(12){rr(70, 110, 8)}", 14)), "acier", (s * 14, 0, 0), "Poutre et pieds réglables"); A("patin_" + n, cad(f"translate([{s * 725},0,{z - 150}])linear_extrude(27.8){rr(80, 124, 10)}", 16), "caoutchouc", (s * 14, 0, 0), "Poutre et pieds réglables")
        x = s * 230.; ti = reunir(bouge(filet(9, z - 250, z + 150, 9, 14), (x, 0, 0)), sens(tube(courbe([(x, 0, z - 246), (x, 0, z - 262), (x + 24, 0, z - 284), (x + 16, 0, z - 312), (x - 14, 0, z - 314), (x - 26, 0, z - 296)], 22)[0], 7, 10))); et = cad(dif(f"translate([{x},0,{z - 29}])linear_extrude(58)difference(){{{rr(56, 66, 5)}{rr(80, 50.6, 1)}}}" + f"translate([{x},0,{z + 25.4}])linear_extrude(8){rr(56, 66, 5)}", cz(x, 0, 9.6, z - 40, z + 60)), 16)
        ma = cad(f"translate([{x},0,{z + 33.6}])difference(){{union(){{cylinder(r=17,h=26);translate([0,0,16])cube([124,14,12],center=true);for(k=[-1,1])translate([k*62,0,8])cylinder(r=9,h=30);}}translate([0,0,-1])cylinder(r=9.2,h=60);}}", 20); A("etrier_" + n, et, "rouge", (0, 0, 22), "Tiges filetées, crochets et poignées"); A("tige_" + n, ti, "chrome", (0, 0, 0), "Tiges filetées, crochets et poignées"); A("poignee_" + n, ma, "rouge", (0, 0, 44), "Tiges filetées, crochets et poignées")
        go = cad(xz("offset(4)offset(-4)polygon([[%f,0],[%f,0],[%f,%f],[%f,%f],[%f,%f],[%f,%f]]);" % (s * 725 - 30, s * 725 + 30, s * 725 + 52, z - 160, s * 725 + 52, z - 151, s * 725 - 52, z - 151, s * 725 - 52, z - 160), -130, 130), 14); R.append(("sol", "aile_" + n, go, "contexte", (0, 0, 0), None))
    return [(p_, n, echelle(m, 1 / 3), *k) for p_, n, m, *k in R]
def planche():
    R = []; A = lambda n, m, mat, e, l=None: R.append(("planche_visite", n, m, mat, e, l)); z = 78.; G = [tube_carre((-480, s * 185, z), (480, s * 185, z), 26, 26, 3) for s in (-1, 1)] + [tube_carre((x, -185, z), (x, 185, z), 26, 26, 3) for x in (-466, -160, 160, 466)]; A("cadre", reunir(*G), "acier", (0, 0, 0), "Cadre et roulettes"); RO, CH = [], []
    for x in (-420, 0, 420):
        for s in (-1, 1): r, c, b = roulette(24, 20, 64, -12); o = (x, s * 185, 64.5); RO.append(bouge(r, o)); CH += [bouge(c, o), bouge(b, o)]
    A("roues", reunir(*RO), "caoutchouc", (0, 0, 0), "Cadre et roulettes"); A("chapes", reunir(*CH), "acier", (0, 0, 0), "Cadre et roulettes"); H_ = lambda x0, x1, w, z0, h: bouge(cad(f"translate([{(x0 + x1) / 2},0,0])hull(){{linear_extrude({h - 9}){rr(x1 - x0, w, 26)}linear_extrude({h}){rr(x1 - x0 - 16, w - 16, 20)}}}", 28), (0, 0, z0))
    A("plateau", H_(-500, 500, 420, 91.5, 12), "noir", (0, 0, 28), "Plateau et coussins"); A("coussins", reunir(H_(-200, 100, 370, 103.7, 26), H_(115, 470, 370, 103.7, 26)), "grip", (0, 0, 52), "Plateau et coussins"); A("tete", H_(-470, -235, 330, 103.7, 44), "rouge", (0, 0, 52), "Plateau et coussins"); return [(p_, n, echelle(m, 1 / 3), *k) for p_, n, m, *k in R]
def sol():
    so = plaque(-450, 450, -230, 215, .05, 14, 14, 1.2, 5); t = ecrit("ÉCHELLE 1/3", 20, 395, -216, 14.02, "d", e=.3); return [("sol", "socle", so, "contexte", (0, 0, 0), None), ("sol", "texte", t, "encre", (0, 0, 0), None)]

ENS = [cric_chassis, cric_bras, cric_roues, cric_manche, cric_groupe, coupes, cremaillere, goupille, bouteille, cales, tampons, grue, fosse, traverse, planche, sol]
LIEU = {"cremaillere": (345, -120, 0), "goupille": (600, -120, 0), "bouteille": (845, -130, 0), "cales": (760, -390, 0), "tampons": (0, 0, 0), "coupes": (0, 0, 0), "sol": (740, 330, 0), "grue": (640, 445, 14.1), "fosse": (1060, 430, 14.1), "traverse": (572, 205, 14.1), "planche": (1016, 195, 14.1)}
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; MO, GE = {}, {}; tot = {}
    for f in ENS:
        k = f.__name__; Fi = f"{RC}/{k}.pkl"
        if not os.path.exists(Fi) or any(k.startswith(v) for v in voulu): t = time.time(); r = f(); pickle.dump(r, open(Fi, "wb")); print(f"{k}: {sum(len(x[2][1]) for x in r)} triangles, {time.time() - t:.0f} s", flush=True)
        a, b, c = LIEU.get(k, (150, 0, 0))
        for p, n, m, mat, e, l in pickle.load(open(Fi, "rb")):
            nom = f"ole_{k}_{n}"; MO[nom] = poser(m, a, b, c); g = {"call": nom + "();", "mat": f"{TH}_{mat}", "explode": vers(*e)}; tot[k] = tot.get(k, 0) + len(m[1])
            if l: g["label"] = l
            if k == "coupes": g["variante"] = True
            GE.setdefault(p, []).append(g)
    GE["tampon_cric"].append({"call": "ole_tampon_pont();", "mat": TH + "_caoutchouc", "explode": [0, 0, 0], "label": "Bloc rainuré du pont élévateur"})
    print(tot, "total", sum(tot.values()), "triangles")
    open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write("// Fichier produit par outils/outillage_levage_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in MO.items()))
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json"); d = json.load(open(J))
    for p in d["pieces"]: p["geo"] = GE.pop(p["id"]); p["explode"] = [0, 0, 0]
    assert not GE, GE.keys(); open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
