#!/usr/bin/env python3
"""Outils de la vue « depannage_batterie » : écrit scad/depannage_batterie_formes.scad et la géométrie (« geo ») du manifeste.

    python3 outils/depannage_batterie_formes.py             # pièces du cache comprises
    python3 outils/depannage_batterie_formes.py booster_l   # refait seulement les outils dont le nom commence ainsi

Repère de chaque outil : a à droite, b vers le fond, c vers le haut ; établi à c = 0.
Le testeur et le mainteneur de tension sont ceux de la vue « outillage_diagnostic ». Batterie de contexte : modules de demarrage_charge.scad."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module
from outillage_outils import *
from suspension_ar_formes import vis as vis_h, ecrou
import outillage_diagnostic_formes as DIAG
ICI = os.path.dirname(os.path.abspath(__file__)); CACHE = os.path.expanduser("~/.cache/depannage_batterie_formes.pkl"); TH = "depannage_batterie"
LIEU = {"chargeur_e": (0, -150), "booster_l": (-272, -178), "booster_p": (-487, 190), "cables": (-480, -95), "testeur": (325, -165), "mainteneur": (490, 200), "memoire": (430, -165), "coupe": (540, -115), "cosses": (590, -228), "brosse": (665, -112)}
BZ = 6.                                                                            # fond de la batterie
MASSE, PLUS = (-232., 45.), (232., 45.)                                             # goujon de masse et borne positive déportée
Z0 = (0, 0, 0)

# ================================================================ pinces isolées et câbles
def pince_iso(s=1., ouv=0., w=27.):
    """pince de démarrage isolée couchée : pivot à l'origine, mors vers +a ; ouv : ouverture de chaque moitié (degrés).
    renvoie haut, bas (isolant), cu (mors en cuivre), axe (axe et ressort)"""
    V = np.array([(-88, 25), (-90, 30), (-84, 33.5), (-44, 27.5), (-14, 20), (12, 21), (40, 17.5), (55, 9.5), (55, 3.4), (12, 4.2), (9.5, 8.6), (-9.5, 8.6), (-16, 9.5), (-44, 17.5)])
    def demi(ext):
        c0, c1 = (w / 2 - 3.2, w / 2) if ext else (w / 2 - 6.7, w / 2 - 3.5)
        def f(p):
            a, b, c = p.T; k = np.abs(c); st = .7 * (1 - np.cos(a * 2 * np.pi / 7)) * (a < -30) * (a > -80) * (b > 0)
            d = arrondi2(polygone(a, b, V) - .6 + st, k - w / 2, 2.6); d = np.maximum(d, -arrondi2(polygone(a, b + 3.4, V), k - w / 2 + 3.2, 1.))
            o = np.maximum(np.minimum(np.hypot(a, b) - 7.7, np.maximum(np.abs(a) - 6.5, np.abs(b - 5.5) - 5.5)), np.abs(k - (c0 + c1) / 2) - (c1 - c0) / 2)
            return np.maximum(np.minimum(d, o), 2.75 - np.hypot(a, b))
        return mouler(f, (-93, -9, -w / 2 - .1), (58, 36, w / 2 + .1), 1.45, .075, 45)
    Q = [(11, 3.3), (11, 1.9)] + [q for i in range(9) for q in ((15 + 5 * i, .25), (17.5 + 5 * i, 1.9))] + [(59, .25), (61.5, .3), (62, 9.5), (59.6, 10), (59.4, 3.3)]
    m = lambda p: np.maximum(polygone(p[:, 0], p[:, 1], Q), np.abs(p[:, 2]) - w / 2 + 4.4); cu = mouler(m, (10, 0, -w / 2), (63, 11, w / 2), .62, .02, 45)
    h, b = demi(1), demi(0); mir = lambda M: (M[0] * [1, -1, 1], M[1][:, ::-1]); T = lambda M, d: bouge(tourner(M, d), (0, 0, 0))
    ax = bague([(0, -w / 2 - 1.6), (4.6, -w / 2 - 1.6), (4.6, -w / 2 - .1), (2.6, -w / 2), (2.6, w / 2), (4.6, w / 2 + .1), (4.6, w / 2 + 1.6), (0, w / 2 + 1.6)], r=.4, n=22, k=2)
    t = np.linspace(0, 1, 90); A = 2 * np.pi * 4 * t; re = sens(tube(np.c_[4.7 * np.cos(A + 2), 4.7 * np.sin(A + 2), (t - .5) * (w - 16)], 1.05, 6))
    D = {"haut": T(h, ouv), "bas": T(mir(b), -ouv), "cu_h": T(cu, ouv), "cu_b": T(mir(cu), -ouv), "axe": reunir(ax, re)}
    return {k: (np.asarray(M[0]) * s, M[1]) for k, M in D.items()}
def pose(M, an, q): return bouge(tourner(M, an), q)
def dirn(an): return np.array([np.cos(np.radians(an)), np.sin(np.radians(an))])
def bout(q, an, x): d = dirn(an); return (q[0] + d[0] * x, q[1] + d[1] * x, q[2])
def lignes_pince(F, P, nom, coul, an, q, lab, e=Z0, ecl=None):
    """morceaux d'une pince posée ; ecl : écarts (haut, bas) de la pince ouverte à l'éclaté"""
    d = dirn(an); n = np.array([-d[1], d[0], 0]); u, v = (np.zeros(3), np.zeros(3)) if not ecl else (n * ecl, -n * ecl); e = np.array(e, float); M = lambda k: pose(P[k], an, q); w = np.array([d[0], d[1], 0]) * (34 if ecl else 0)
    if not ecl: return [(F, f"p_iso_{nom}", reunir(M("haut"), M("bas")), "iso_" + coul, e, lab), (F, f"p_cu_{nom}", reunir(M("cu_h"), M("cu_b")), "cuivre", e, lab), (F, f"p_axe_{nom}", M("axe"), "acier", e, lab)]
    return [(F, f"p_haut_{nom}", M("haut"), "iso_" + coul, e + u, "Pince ouverte : demi-pinces isolées"), (F, f"p_bas_{nom}", M("bas"), "iso_" + coul, e + v, "Pince ouverte : demi-pinces isolées"), (F, f"p_cuh_{nom}", M("cu_h"), "cuivre", e + u * .5 + w, "Pince ouverte : mors en cuivre"), (F, f"p_cub_{nom}", M("cu_b"), "cuivre", e + v * .5 + w, "Pince ouverte : mors en cuivre"), (F, f"p_axe_{nom}", M("axe"), "acier", e, "Pince ouverte : axe et ressort")]
def embout(q, an, s, r):
    """cosse sertie au bout du câble, entre les poignées"""
    o = bout(q, an, -13 * s); return suivant(bague([(0, 0), (r * .8, 0), (r * 1.22, 1.5), (r * 1.22, 11 * s), (0, 11 * s)], r=.4, n=20, k=2), o, (*(-dirn(an)), 0))

# ================================================================ chargeur électronique à maintien de charge, branché sur le véhicule
def chargeur_e():
    F = "chargeur"; W, L, H = 196, 94, 46; bas_ = 5.; fen = [fenetre(-66, 14, -14, 26, 3)]
    D = boitier(contour(W, L, 20, 0), W, L, H, 21, fen, 10, 2.3, 0, None, 1.25, .02); c = H - 1.6
    t = [("vert", ecrit("14,4 V", 13, -62, 9, c + .1, "g", 46)), ("vert", ecrit("5,0 A", 8.5, 10, 10.6, c + .1, "d", 24)), ("blanc", ecrit("CHARGE AGM", 5.2, -62, -2, c + .1, "g", 44)), ("gris", ecrit("ÉTAPE 3/7", 5.2, 10, -2, c + .1, "d", 25))]
    t += [("vert" if i < 4 else "gris", rect(-62 + 14.6 * i, -50 + 14.6 * i, -9.5, -6.5, c + .1)) for i in range(5)]
    dal, tx = DIAG.ecran(t, -68, 16, -16, 28, c)
    pc, no, me, cu = carte(-84, 84, -36, 34, 15, 12, [(-68, 16, -16, 28), (30, 78, -30, 24)], 16, 2.4)
    tr = plaque(34, 62, -20, 12, 16.8, 36, 2, .5, 3); bo = reunir(plaque(32.5, 63.5, -12, 4, 17.2, 35.6, 4, 1, 4)); cd = reunir(*[bouge(bague([(0, 0), (6, 0), (6, 21), (0, 21)], r=1, n=24, k=2), (a, b, 16.8)) for a, b in ((72, -20), (72, -4), (72, 12))])
    L0, L1, L2, L3 = "Coque arrière", "Carte de puissance", "Afficheur", "Façade et touches"
    R = [("dos", D["dos"], "coque", Z0, L0), ("pieds", reunir(*[plaque(a - 14, a + 14, b - 6, b + 6, -5, -.05, 4, .6, 3) for a in (-70, 70) for b in (-30, 30)]), "iso_noir", Z0, L0)]
    R += [(n, m, k, (0, 0, 62), L1) for n, m, k in (("circuit", pc, "circuit"), ("puces", no, "puce"), ("metal", me, "etain"), ("pistes", cu, "piste"), ("transfo", tr, "noyau"), ("bobine", bo, "jaune"), ("condens", cd, "accu"))]
    R += [("dalle", dal, "ecran", (0, 0, 104), L2)] + [("t_" + k, m, "e_" + k, (0, 0, 104), L2) for k, m in tx.items()]
    md = [("12 V", 26), ("AGM", 10.5), ("LITHIUM", -5)]; ds = H + .02
    R += [("face", D["face"], "coque_claire", (0, 0, 150), L3), ("touches", boutons_(((34, -28, 26, 12), (68, -28, 26, 12)), H), "vert", (0, 0, 150), L3),
          ("marques", reunir(*[ecrit(x, 5.4, 44, b - 2.6, ds, "g", 34) for x, b in md], ecrit("MODE", 4.4, 34, -30, H + 2, "c", 18), ecrit("MARCHE", 4.4, 68, -30, H + 2, "c", 20), ecrit("CHARGEUR 12 V", 6, -26, -33, ds, "c", 74)), "encre_claire", (0, 0, 150), L3),
          ("leds", reunir(*[bouge(bague([(0, 0), (2.4, 0), (2.4, .7), (0, 1.1)], r=.3, n=16, k=2), (37, b, ds)) for _, b in md]), "e_vert", (0, 0, 150), L3)]
    R = [(n, haut_(m, bas_), k, e, l) for n, m, k, e, l in R]; zc = bas_ + 15; o = np.array(LIEU["chargeur_e"])
    # câbles de charge, de l'arrière du boîtier aux points de branchement (coordonnées de l'établi)
    P = pince_iso(.82, 7.4); s = .82; zp = 121.
    for nom, sg, pt in (("noir", -1, MASSE), ("rouge", 1, PLUS)):
        an = 90 + sg * 22; d = dirn(an); q = (pt[0] - d[0] * 40 * s - o[0], pt[1] - d[1] * 40 * s - o[1], zp); a0 = sg * 34; dep = (a0, L / 2 + .1, zc); fin = bout(q, an, -20 * s); av = bout(q, an, -92 * s); lab = "Câble et pince " + nom + "e" * (nom == "noir")
        C = [dep, (a0, L / 2 + 14, zc), (sg * 62, L / 2 + 26, 10), (sg * 120, L / 2 + 20, 5), (sg * 190, L / 2 + 24, 5), (sg * 252, L / 2 + 20, 22), (av[0] + sg * 16, av[1] - 36, 74), (av[0] + sg * 5, av[1] - 13, 114), av, bout(q, an, -60 * s), fin]
        e = (sg * 30, -70, 60)
        R += [("manchon_" + nom, passe_fil(dep, (0, 1, 0), 3.4, 22), "iso_noir", Z0, "Câbles de charge"), ("cable_" + nom, cable(C, 3.3, 12, 90), "cable_" + nom, Z0, "Câbles de charge")] + [(r[1], *r[2:]) for r in lignes_pince(F, P, nom, nom, an, q, "Pince rouge (borne +)" if sg > 0 else "Pince noire (masse)")] + [("sertie_" + nom, embout(q, an, s, 3.3), "cuivre", Z0, "Pince rouge (borne +)" if sg > 0 else "Pince noire (masse)")]
    # cordon secteur
    dep = (W / 2 + .1, -8, zc); fi = (78, -126, 21.2)
    C = [dep, (W / 2 + 16, -8, zc), (W / 2 + 40, -22, 7), (W / 2 + 46, -62, 4.2), (W / 2 + 16, -84, 4.2), (30, -80, 4.2), (4, -104, 5), (16, -124, 15), (38, -126, 21.2), (52, -126, 21.2)]
    fp = suivant(reunir(bague([(0, 0), (6.5, 0), (8, 8), (18.5, 18), (20.6, 24), (20.6, 38), (19, 40), (0, 40)], r=1.4, n=48, k=3)), (50, fi[1], fi[2]), (1, 0, 0), (0, 0, 1))
    br = reunir(*[suivant(bague([(0, 0), (2.4, 0), (2.4, 18), (0, 19)], r=.7, n=16, k=3), (90.1, fi[1] + t * 9.5, fi[2]), (1, 0, 0)) for t in (-1, 1)])
    R += [("manchon_s", passe_fil(dep, (1, 0, 0), 3.7, 22), "iso_noir", Z0, "Cordon secteur"), ("cordon", cable(C, 3.6, 12, 80), "cable_noir", Z0, "Cordon secteur"), ("fiche", fp, "coque_claire", Z0, "Cordon secteur"), ("broches", br, "nickel", Z0, "Cordon secteur")]
    return [(F, *r) for r in R]
def haut_(M, c): return M[0] + [0, 0, c], M[1]
def boutons_(L, c, h=1.8): return reunir(*[plaque(a - w / 2, a + w / 2, b - l / 2, b + l / 2, c + .03, c + h, min(w, l) * .3, .5, 4) for a, b, w, l in L])

# ================================================================ booster au lithium et module de protection des pinces
def booster_l():
    F = "booster_lithium"; W, L, H, g = 82, 168, 33, 2.4; E = lambda M: haut_(M, g)
    D = boitier(contour(W, L, 13, 2), W, L, H, 16, [fenetre(-26, 26, 22, 58, 3)], 6, 2.1, g, fenetre(-W / 2 + 7, W / 2 - 7, -L / 2 + 7, L / 2 - 7, 9), 1.15, .02); c = H - 2
    t = [("blanc", ecrit("96 %", 15, 0, 38, c + .1, "c", 40)), ("vert", rect(-22, 20, 28, 33, c + .1)), ("gris", ecrit("12 V", 5, 0, 24, c + .1, "c", 16))]; dal, tx = DIAG.ecran(t, -28, 28, 20, 60, c)
    A = (0, 0, 0); l0, l1, l2, l3, l4 = "Gaine de protection", "Coque arrière", "Éléments au lithium", "Carte de gestion", "Façade et afficheur"
    ce = [plaque(-33, 33, -72, 44, 3 + 5 * i, 7.8 + 5 * i, 3, .8, 3) for i in range(4)]; on = reunir(*[plaque(-24 + 30 * (i % 2), -6 + 30 * (i % 2), 44.05, 54, 5 + 5 * i, 5.5 + 5 * i, .5, .1, 2) for i in range(4)])
    pc, no, me, cu = carte(-34, 34, -72, 76, 24.4, 9, [(-28, 28, 20, 60)], 14, 1.6)
    R = [("gaine", D["gaine"], "jaune", A, l0), ("dos", D["dos"], "coque", (0, 0, 42), l1), ("cellules", reunir(*ce), "poche", (0, 0, 84), l2), ("onglets", on, "nickel", (0, 0, 84), l2)]
    R += [(n, m, k, (0, 0, 126), l3) for n, m, k in (("circuit", pc, "circuit"), ("puces", no, "puce"), ("metal", me, "etain"), ("pistes", cu, "piste"))]
    R += [("dalle", dal, "ecran", (0, 0, 162), "Afficheur")] + [("t_" + k, m, "e_" + k, (0, 0, 162), "Afficheur") for k, m in tx.items()]
    R += [("face", D["face"], "coque", (0, 0, 205), l4), ("touches", boutons_(((0, -8, 26, 16), (0, -42, 26, 12)), H), "bouton", (0, 0, 205), l4), ("marques", reunir(ecrit("BOOSTER", 9, 0, -66, H + .02, "c", 52), ecrit("LAMPE", 4.2, 0, -44, H + 2, "c", 18), ecrit("MARCHE", 4.6, 0, -10.3, H + 2, "c", 21)), "encre_claire", (0, 0, 205), l4)]
    R = [(n, E(m), k, e, l) for n, m, k, e, l in R]
    # prise de démarrage (côté droit), module à voyants, deux pinces
    x = W / 2 + g; z = 18.; eb = (0, 0, 0); lm = "Module de protection et pinces"
    pr = reunir(plaque(x + .15, x + 24, 26, 54, z - 8.5, z + 8.5, 3, 1, 4)); m0 = np.array([92., -14.])
    mo = haut_(plaque(m0[0] - 19, m0[0] + 19, m0[1] - 36, m0[1] + 36, 0, 21, 6, 1.6, 5), .1); mk = [("e_vert", bouge(bague([(0, 0), (2.8, 0), (2.8, .8), (0, 1.2)], r=.3, n=18, k=2), (m0[0] - 8, m0[1] + 20, 21.15))), ("e_rouge", bouge(bague([(0, 0), (2.8, 0), (2.8, .8), (0, 1.2)], r=.3, n=18, k=2), (m0[0] + 8, m0[1] + 20, 21.15))), ("encre_claire", reunir(ecrit("OK", 5, m0[0] - 8, m0[1] + 8, 21.15), ecrit("+ / -", 5, m0[0] + 8, m0[1] + 8, 21.15, "c", 12), rect(m0[0] - 14, m0[0] + 14, m0[1] + 1, m0[1] + 1.8, 21.15), ecrit("PROTECTION", 4.2, m0[0], m0[1] - 9, 21.15, "c", 30), ecrit("INVERSION", 4.2, m0[0], m0[1] - 17, 21.15, "c", 30)))]
    R += [("prise", pr, "bleu", eb, lm), ("module", mo, "coque", eb, lm)] + [("mod_" + k, m, k, eb, lm) for k, m in mk]
    for i, coul in enumerate(("noir", "rouge")):
        dy = -5 + 10 * i; R.append((f"liaison_{coul}", cable([(x + 24.1, 45 + dy, z), (x + 38, 45 + dy, z), (m0[0] - 4 + 12 * i + 8, 45 + dy * .6, z - 1), (m0[0] - 6 + 12 * i, 34, 12), (m0[0] - 6 + 12 * i, m0[1] + 36.1, 11)], 3., 12, 40), "cable_" + coul, eb, lm))
    P = pince_iso(.62, 2., 27); s = .62
    for coul, sg in (("noir", -1), ("rouge", 1)):
        an = -90 + sg * 5; q = np.array([m0[0] + sg * 23.5, m0[1] - 128, 10.2]); C = [(m0[0] + sg * 7, m0[1] - 36.1, 11), (m0[0] + sg * 7, m0[1] - 46, 11), bout(q, an, -98 * s), bout(q, an, -60 * s), bout(q, an, -20 * s)]
        R += [("cable_" + coul, cable(C, 2.7, 12, 40), "cable_" + coul, eb, lm), ("sertie_" + coul, embout(q, an, s, 2.7), "cuivre", eb, lm)] + [(r[1], *r[2:]) for r in lignes_pince(F, P, coul, coul, an, q, lm)]
    return [(F, *r) for r in R]

# ================================================================ booster d'atelier au plomb, debout (façade vers le lecteur)
def booster_p():
    F = "booster_atelier"; W, Z, B = 286, 300, 124; zc = Z / 2 + 4
    po = lambda a, b: rr2(a, b - 113, 66, 18, 15); pl = lambda a, b: oter(3, rr2(a, b, W / 2 - 10 * np.clip((b - 40) / 100, 0, 1), Z / 2, 30), po(a, b))
    D = boitier(pl, W, Z, B, 62, [fenetre(-88, 4, 20, 62, 4), rond(66, 41, 24)], 14, 3.6, 0, None, 2.05, .05)
    dv = lambda M: base(M, (0, B / 2, zc), (1, 0, 0), (0, 0, 1), (0, -1, 0)); c = B - 2.4
    t = [("vert", ecrit("12,8 V", 20, -42, 36, c + .1, "c", 78)), ("ambre", rect(-80, -4, 29, 31, c + .1)), ("gris", ecrit("CHARGE INTERNE", 4.6, -42, 23, c + .1, "c", 60))]; dal, tx = DIAG.ecran(t, -91, 7, 17, 65, c)
    l0, l1, l2 = "Coque arrière", "Batterie interne au plomb", "Façade, commutateur et voltmètre"; ef = (-318, -40, 0)
    ba = reunir(plaque(-91, 91, -141, 26, 12, 88, 4, 1, 4)); cv = plaque(-91, 91, 26.05, 32, 12, 88, 4, 1, 4); bn = reunir(*[pave((s * 72, 38, 50), (15, 11.8, 15), 1.2) for s in (-1, 1)], *[suivant(vis_h(6, 10, 10, 5), (s * 72, 38, 57.6), (0, 0, 1)) for s in (-1, 1)])
    R = [("dos", D["dos"], "bleu", Z0, l0), ("patins", reunir(*[plaque(a - 22, a + 22, -Z / 2 - 4, -Z / 2 - .1, 22, B - 22, 1.8, .4, 3) for a in (-90, 90)]), "iso_noir", Z0, l0), ("bat", ba, "coque", (0, -92, 0), l1), ("bat_c", cv, "coque_claire", (0, -92, 0), l1), ("bat_b", bn, "plomb", (0, -92, 0), l1), ("bat_t", reunir(ecrit("AGM 12 V 22 Ah", 14, 0, -60, 88.05, "c", 150)), "encre_claire", (0, -92, 0), l1),
         ("dalle", dal, "ecran", ef, l2)] + [("t_" + k, m, "e_" + k, ef, l2) for k, m in tx.items()]
    bt = bouton_rotatif(22, 13); R += [("face", D["face"], "bleu", ef, l2), ("socle", bouge(bague([(0, -4), (23.6, -4), (23.6, 0), (27, .1), (27, 2), (24, 3), (0, 3)], r=.6, n=48, k=2), (66, 41, B)), "coque", ef, l2), ("selecteur", bouge(tourner(bt, 0), (66, 41, B + 3.1)), "rouge", ef, l2),
        ("marques", reunir(ecrit("MARCHE", 6, 66, 72, B + .02, "c", 30), ecrit("ARRÊT", 6, 103, 38, B + .02, "c", 20), ecrit("DÉMARRAGE", 23, 0, -40, B + .02, "c", 190), ecrit("12 V", 32, 0, -88, B + .02, "c", 90)), "encre_claire", ef, l2)]
    R = [(n, dv(m), k, e, l) for n, m, k, e, l in R]; P = pince_iso(1., 4.2); q0 = 150.
    for coul, sg in (("noir", -1), ("rouge", 1)):
        w = sg * (W / 2 + .1); lab = "Câble et pince " + ("noire" if sg < 0 else "rouge"); x = sg * 188.; E = lambda M: base(M, (x, 0, q0), (0, 0, 1), (sg, 0, 0), (0, sg, 0))
        su = reunir(plaque(min(w, sg * 191), max(w, sg * 191), -14, 14, 236, 246, 1.5, .4, 3), pave((x, 0, 214.8), (5.6, 28, 42.3), .6), plaque(*sorted((w, sg * 147)), -20, 20, 224, 258, 1.8, .4, 3))
        ce = cable([(w, 6, 34), (sg * 158, 6, 32), (sg * 176, 3, 24), (sg * 192, 0, 22), (sg * 201, 0, 34), (sg * 195, 0, 62), (x, 0, 92), (x, 0, q0 - 20)], 5.2, 14, 70)
        R += [("support_" + coul, su, "coque", Z0, l0), ("manchon_" + coul, passe_fil((w, 6, 34), (sg, 0, 0), 5.3, 13, 2), "iso_noir", Z0, lab), ("cable_" + coul, ce, "cable_" + coul, Z0, lab), ("sertie_" + coul, suivant(bague([(0, 0), (4.4, 0), (6.4, 1.5), (6.4, 11), (0, 11)], r=.4, n=20, k=2), (x, 0, q0 - 13), (0, 0, -1)), "cuivre", Z0, lab)]
        R += [(f"p_iso_{coul}", reunir(E(P["haut"]), E(P["bas"])), "iso_" + coul, Z0, lab), (f"p_cu_{coul}", reunir(E(P["cu_h"]), E(P["cu_b"])), "cuivre", Z0, lab), (f"p_axe_{coul}", E(P["axe"]), "acier", Z0, lab)]
    return [(F, *r) for r in R]

# ================================================================ câbles de démarrage lovés, quatre pinces
def cables():
    F = "cables_demarrage"; r = 4.6; R = []; P = pince_iso(1., 0.); av = np.zeros(3); lc = "Câbles rouge et noir, cuivre souple"; zq = 15.2
    for coul, j in (("rouge", 1), ("noir", 0)):
        # couronne à plat : deux tours, rouge à l'extérieur de noir, bout intérieur passé par-dessus
        r0 = 72 + 10.5 * j; th = np.linspace(0, 2 * np.pi * 2, 70); rr = r0 + 21 * th / (2 * np.pi); ph = np.radians(-90) + th
        S = np.c_[rr * np.cos(ph), rr * np.sin(ph), np.full(len(th), r + .2)]
        # bouts : sortie extérieure tangente vers la droite puis descente ; bout intérieur au-dessus de la couronne
        ae = -90; qe = np.array([38. if j else 113., -218., zq]); qi = np.array([-38. if j else -113., -218., zq])
        sor = [(26, -122, r + .3), (qe[0] - 5, -142, 6.)] if j else [(34, -115, r + .2), (82, -122, 5.2), (108, -142, 7.)]
        sor += [bout(qe, ae, -66), bout(qe, ae, -45), bout(qe, ae, -20)]
        ent = [bout(qi, ae, -20), bout(qi, ae, -45), bout(qi, ae, -66)] + ([(-42, -132, 15.6), (-56, -108, 15.8), (-64, -84, 15.8), (-55, -62, 14.8), (-32, -70, 8.4)] if j else [(-119, -126, 15.6), (-121, -94, 15.8), (-106, -60, 15.8), (-80, -40, 15.6), (-58, -40, 13), (-30, -57, 7.6)])
        R += [("cable_" + coul, cable(np.vstack([ent, S[2:-1:2], sor]), r, 12, 190), "cable_" + coul, av, lc)]
        for bt, q in (("a", qe), ("b", qi)):
            ouvr = coul == "rouge" and bt == "a"; R += [("sertie_" + coul + bt, embout(q, ae, 1, r), "cuivre", av, lc)] + [(x[1], *x[2:]) for x in lignes_pince(F, P, coul + bt, coul, ae, q, "Pinces rouges (+)" if j else "Pinces noires (−)", (0, 0, 75) if ouvr else av, 36 if ouvr else None)]
    return [(F, *x) for x in R]

# ================================================================ testeur et mainteneur : ceux de la vue « outillage_diagnostic »
def reprise(f, piece, ecarts, sauf=()):
    return [(piece, n, m, k, ecarts[l], l) for _, n, m, k, e, l in f() if n not in sauf]
def testeur():
    e = {"Gaine surmoulée": Z0, "Coque arrière": (0, 0, 45), "Carte de mesure": (0, 0, 90), "Afficheur": (0, 0, 130), "Façade et touches": (0, 0, 175), "Câble et manchon": Z0, "Pince rouge à quatre fils": Z0, "Pince noir à quatre fils": Z0}
    return [(p, n, m, k, q, l.replace("Pince noir ", "Pince noire ")) for p, n, m, k, q, l in reprise(DIAG.batterie, "testeur_batterie", e)]
def mainteneur():
    e = {"Châssis et étage de puissance": Z0, "Ventilateur et panneau arrière": (0, 70, 0), "Capot ajouré": (0, 0, 120), "Façade et afficheur": (0, -52, 0)}
    e.update({l: (0, -52, 0) for *_, l in DIAG.chargeur() if "pince" in l}); return [(p, n, m, k, q, l.replace("noir", "noire").replace("noiree", "noire")) for p, n, m, k, q, l in reprise(DIAG.chargeur, "mainteneur_tension", e)]

# ================================================================ sauvegarde de mémoire par la prise de diagnostic
def memoire():
    F = "sauvegarde_memoire"; W, L, H = 58, 92, 25; D = boitier(contour(W, L, 9, 1.5), W, L, H, 12, [fenetre(-19, 19, 6, 30, 2.5)], 5, 1.9, 0, None, 1.0, .015); c = H - 1.7
    dal, tx = DIAG.ecran([("vert", ecrit("12,6 V", 9, 0, 16, c + .1, "c", 32)), ("gris", ecrit("PRISE DIAG", 3.6, 0, 9.5, c + .1, "c", 28))], -21, 21, 4, 32, c); pc, no, me, cu = carte(-25, 25, -42, 42, 12.4, 5, [(-21, 21, 4, 32), (-12, 12, -32, -20)], 9, 1.6)
    fu = suivant(reunir(bague([(0, -10), (3.2, -10), (3.2, 10), (0, 10)], r=.4, n=24, k=2)), (0, -26, 18.2), (1, 0, 0)); fm = suivant(reunir(*[bague([(3.3, s * 5), (3.3, s * 10.2), (0, s * 10.6), (0, s * 10.1), (3.25, s * 9.8)][::s], r=.1, n=24, k=1) for s in (1,)]), (0, -26, 18.2), (1, 0, 0))
    l0, l1, l2 = "Boîtier, dos", "Carte et fusible", "Boîtier, façade"; R = [("dos", D["dos"], "coque", Z0, l0)] + [(n, m, k, (0, 0, 42), l1) for n, m, k in (("circuit", pc, "circuit"), ("puces", no, "puce"), ("metal", me, "etain"), ("pistes", cu, "piste"), ("fusible", fu, "ceramique"))]
    R += [("dalle", dal, "ecran", (0, 0, 76), "Afficheur")] + [("t_" + k, m, "e_" + k, (0, 0, 76), "Afficheur") for k, m in tx.items()] + [("face", D["face"], "vert", (0, 0, 108), l2), ("marques", reunir(ecrit("SAUVEGARDE", 5.4, 0, -16, H + .02, "c", 42), ecrit("MÉMOIRE", 5.4, 0, -24.5, H + .02, "c", 34)), "encre_claire", (0, 0, 108), l2)]
    # fiche de diagnostic, couchée, broches vers le fond
    co, br = fiche_obd(17.); o = np.array([0, 138, 10.2]); mv = lambda M: bouge(M, o); lo = "Fiche de diagnostic (16 broches)"
    dosf = mouler(lambda p: arrondi2(rr2(p[:, 0], p[:, 2], 19.5 - .16 * np.clip(-p[:, 1] - 17, 0, 40), 9.6 - .05 * np.clip(-p[:, 1] - 17, 0, 40), 4), np.abs(p[:, 1] + 34) - 16.8, 2), (-21, -52, -10), (21, -16, 10), 1.1, .015, 40)
    R += [("obd", mv(co), "coque", Z0, lo), ("obd_dos", mv(dosf), "coque", Z0, lo), ("obd_br", mv(br), "laiton", Z0, lo), ("obd_m", passe_fil((0, 86.9, 10.2), (0, -1, 0), 3.2, 14, 3), "iso_noir", Z0, lo), ("obd_c", cable([(0, 86.8, 10.2), (0, 74, 10.4), (5, 62, 11), (0, 52, 12), (0, L / 2 + .1, 12)], 3.1, 12, 24), "cable_noir", Z0, lo)]
    P = pince_croco(62, 15); lp = "Pinces d'alimentation (source de 12 V)"
    for coul, sg in (("noir", -1), ("rouge", 1)):
        an = -90 + sg * 8; q = np.array([sg * 21, -138, 9.]); C = [(sg * 6, -L / 2 - .1, 12), (sg * 6, -L / 2 - 12, 11), bout(q, an, -38), bout(q, an, -14)]; M = lambda m: pose(m, an, q)
        R += [("c_" + coul, cable(C, 1.9, 10, 30), "cable_" + coul, Z0, lp), ("pm_" + coul, reunir(M(P["haut"]), M(P["bas"])), "nickel", Z0, lp), ("pa_" + coul, M(P["axe"]), "acier", Z0, lp), ("pi_" + coul, M(P["iso"]), "iso_" + coul, Z0, lp)]
    return [(F, *r) for r in R]

# ================================================================ coupe-batterie à visser, pour la borne négative
def collier(rb, h=17., queue=0.):
    """collier de borne fendu : alésage conique rb, oreilles vers -b ; queue : longueur de la patte vers +b"""
    def f(p):
        a, b, c = p.T; q = np.hypot(a, b); d = arrondi2(q - rb - 4.6, np.abs(c - h / 2) - h / 2, 1.3); o = arrondi2(rr2(a, b + rb + 9, 10.5, 10, 3), np.abs(c - h / 2) - h / 2 + 1, 1.3); d = uni(3, d, o)
        if queue: d = uni(3, d, arrondi2(rr2(a, b - rb - queue / 2, 11, queue / 2 + 3, 3), np.abs(c - 4.5) - 4.4, 1.2))
        d = np.maximum(d, rb + .35 * (h - c) / h * 2 - q); d = np.maximum(d, -np.maximum(np.abs(a) - 1.5, b)); d = np.maximum(d, 3.4 - np.hypot(b + rb + 11.5, c - h / 2))
        if queue: d = np.maximum(d, 4.2 - np.hypot(a, b - rb - queue + 6))
        return d
    return mouler(f, (-rb - 6, -rb - 20, 0), (rb + 6, rb + queue + 5, h), .95, .012, 40)
def serrage(rb, h=17., c0=0.):
    """boulon M6 des oreilles et son écrou"""
    o = (0, -rb - 11.5, c0 + h / 2); return reunir(suivant(vis_h(6, 31, 10, 5.4), (10.6, o[1], o[2]), (1, 0, 0)), suivant(ecrou(6, 10, 5.6), (-10.6, o[1], o[2]), (-1, 0, 0)))
def coupe():
    F = "coupe_batterie"; c0 = .5; rb = 8.95; h = 17.
    corps = haut_(collier(rb, h, 34), c0); bs = serrage(rb, h, c0); y = rb + 28
    em = bouge(bague([(9.2, 9.2), (15, 9.2), (15, 20), (13, 22), (9.2, 22)], r=.8, n=48, k=3), (0, y, 0)); iso = bouge(bague([(8.8, 22.1), (15.6, 22.1), (15.6, 25), (8.8, 25)], r=.5, n=48, k=2), (0, y, 0)); y2 = y
    # plot de sortie (côté câble) : même cône que la borne négative
    so = mouler(lambda p: uni(2, arrondi2(rr2(p[:, 0], p[:, 1] - 26, 12, 42, 10), np.abs(p[:, 2] - 2.5) - 2.5, 1), arrondi2(np.hypot(p[:, 0], p[:, 1] - 48) - 9.4 + .055 * (p[:, 2] - 5), np.abs(p[:, 2] - 13) - 10, 1)), (-13, -17, 0), (13, 69, 24), 1., .012, 40)
    so = (np.asarray(so[0]), so[1]); P = so[0]; so = bouge(so, (0, y, 25.2))
    ve = bouge(reunir(bague([(0, 30.4), (8, 30.4), (8, 34), (0, 34)], r=.4, n=36, k=2)), (0, y, 0))
    def bt(p):
        a, b, c = p.T; q = np.hypot(a, b); t_ = np.arctan2(b, a); return arrondi2(q - 21 + 1.7 * (1 + np.cos(8 * t_)), np.abs(c - 41) - 7, 2.6)
    bo = bouge(mouler(bt, (-22, -22, 33), (22, 22, 49), 1.1, .015, 40), (0, y, 0)); ma = bouge(reunir(ecrit("ARRÊT", 6, 0, 2, 48.05, "c", 24), ecrit("dévisser", 4.4, 0, -7, 48.05, "c", 20)), (0, y, 0))
    R = [("corps", corps, "laiton", Z0, "Collier de borne −"), ("boulon", bs, "acier", (0, 0, 0), "Collier de borne −"), ("embase", em, "laiton", Z0, "Collier de borne −"), ("isolant", iso, "coque", (0, 0, 28), "Rondelle isolante"), ("sortie", so, "laiton", (0, 0, 52), "Plot de sortie vers le câble de masse"), ("tige", ve, "laiton", (0, 0, 92), "Bouton à visser"), ("bouton", bo, "vert", (0, 0, 92), "Bouton à visser"), ("marque", ma, "encre_claire", (0, 0, 92), "Bouton à visser")]
    return [(F, *r) for r in R]

# ================================================================ cosses de batterie
def cosses():
    F = "cosse_batterie"; R = []
    for nom, rb, x in (("plus", 9.75, 0), ("moins", 8.95, 62)):
        M = lambda m: bouge(m, (x, 0, .5)); lab = "Cosse de borne + (Ø 19,5 mm)" if nom == "plus" else "Cosse de borne − (Ø 17,9 mm)"; co = collier(rb, 17., 30); b2 = rb + 24
        gj = reunir(suivant(vis_h(8, 24, 13, 5), (0, b2, -5.2 + 0), (0, 0, -1)), bouge(ecrou(8, 13, 6.5), (0, b2, 9)))
        R += [(nom, M(co), "plomb", Z0, lab), (nom + "_b", M(serrage(rb)), "acier", Z0, lab)]
        R += [(nom + "_g", M(bouge(ecrou(8, 13, 6.5), (0, b2, 9.))), "acier", (0, 0, 38), lab)]
    # cache rouge posé à côté de la cosse +
    def ca(p, j=0.):
        a, b, c = p.T; q = uni(8, np.hypot(a, b) - 23, rr2(a, b - 26, 15, 18, 6)); e = arrondi2(q, np.abs(c - 14) - 14, 4); return np.maximum(np.maximum(e, -np.maximum(e + 1.9, 3 - c * 1e3)), -np.maximum(np.maximum(q + 1.9, c - 26.2), -c - 1))
    ch = mouler(ca, (-24, -24, 0), (24, 46, 28.2), 1.05, .02, 40); R += [("cache", bouge(ch, (-60, 0, .1)), "iso_rouge", Z0, "Cache de borne positive"), ("cache_t", bouge(ecrit("+", 20, 0, -8, 28.02), (-60, 0, .1)), "encre_claire", Z0, "Cache de borne positive")]
    return [(F, *r) for r in R]

# ================================================================ entretien des bornes
def brosse():
    F = "entretien_bornes"; g = np.random.default_rng(3); l1, l2 = "Brosse à bornes", "Protecteur de bornes en aérosol"
    def corps(p):
        a, b, c = p.T; q = np.hypot(a, b); t_ = np.arctan2(b, a); return np.maximum(arrondi2(q - 18 + .5 * (1 + np.cos(26 * t_)) * (c > 6) * (c < 34), np.abs(c - 20) - 20, 1.6), -np.maximum(q - 14.2, 24 - c))
    co = mouler(corps, (-19, -19, 0), (19, 19, 40), 1.1, .015, 40)
    def poils(r0, r1, z0, z1, n, sens_):
        L = []
        for i in range(n):
            a = 2 * np.pi * i / n + g.uniform(-.06, .06); z = g.uniform(z0, z1); da = g.uniform(-.25, .25); A = np.array([r0 * np.cos(a), r0 * np.sin(a), z]); B = np.array([r1 * np.cos(a + da), r1 * np.sin(a + da), z + sens_ * g.uniform(1, 3)]); L.append(sens(tube(np.array([A, B]), .42, 4)))
        return reunir(*L)
    br = reunir(poils(14.1, 10.2, 27, 36, 130, -1)); ti = bague([(0, 40.1), (6.5, 40.1), (6.5, 43), (2.4, 43.4), (2.4, 66), (0, 66)], r=.4, n=24, k=2); co2 = reunir(*[poils(2.3, 7.4 - .09 * (z - 45), z, z + 2, 26, 1) for z in range(45, 64, 2)])
    cp = bague([(18.2, 41.5), (19.8, 41.5), (19.8, 62), (11, 76), (0, 76.4), (0, 74.8), (10.2, 74.4), (18.2, 61.4)], r=.8, n=48, k=3); o = np.array([-14, 10, 0]); V = lambda M: bouge(M, o)
    R = [("br_corps", V(co), "vert", Z0, l1), ("br_poils", V(br), "acier", Z0, l1), ("br_tige", V(ti), "acier", Z0, l1), ("br_cone", V(co2), "acier", Z0, l1), ("br_capot", V(cp), "fume", (0, 0, 70), l1)]
    r = 26.; o = np.array([34, 64, 0]); bt = bague([(0, 1.5), (18, 1.5), (22, 0), (25, 0), (26, 2), (26, 150), (24.5, 153), (17, 161), (13, 163), (0, 163)], r=1.2, n=56, k=3); cap = bague([(17.4, 158.8), (20.6, 157.2), (22.6, 158), (22.6, 186), (20, 189), (0, 189), (0, 187), (18, 186)], r=1.4, n=56, k=3)
    def enrouler(M, rr, z0): P = M[0]; t_ = -np.pi / 2 + P[:, 0] / rr; q = rr + P[:, 2]; return np.c_[q * np.cos(t_), q * np.sin(t_), P[:, 1] + z0], M[1]
    bd = bague([(26.05, 20), (26.3, 20), (26.3, 138), (26.05, 138)], r=.05, n=56, k=1)
    R += [("aero", bouge(bt, o), "nickel", Z0, l2), ("aero_bande", bouge(bd, o), "rouge", Z0, l2), ("aero_t", bouge(enrouler(reunir(ecrit("PROTECTION", 8, 0, 96, .02, "c", 52), ecrit("DES BORNES", 8, 0, 82, .02, "c", 52), ecrit("+  -", 16, 0, 50, .02, "c", 34)), 26.32, 0), o), "encre_claire", Z0, l2), ("aero_cap", bouge(cap, o), "coque", (0, 0, 45), l2)]
    return [(F, *x) for x in R]

# ================================================================ contexte : berceau de batterie, points de branchement (coordonnées de l'établi)
def contexte():
    F = "points_branchement"; k = "caisse"; R = []
    R += [("fond", plaque(-170, 170, 30, 268, .1, BZ - .1, 14, .8, 5), k, Z0, "Caisse du compartiment")]
    for n, sg in (("gauche", -1), ("droite", 1)): R += [("flanc_" + n, plaque(*sorted((sg * 172, sg * 264)), -8, 268, .1, 95, 16, 5, 6), k, Z0, "Caisse du compartiment")]
    lm, lp = "Point de masse prévu sur la caisse", "Borne positive déportée"; m = (*MASSE, 95.1); p = (*PLUS, 95.1)
    R += [("masse", bouge(reunir(prof_([(0, 0), (15, 0), (15, 3), (7.4, 4), (0, 4)]), six(13, 3.8, 10.5), bague([(0, 10), (5, 10), (5, 36), (4, 38), (0, 38)], r=.6, n=28, k=2)), m), "acier", Z0, lm)]
    R += [("plus_socle", bouge(plaque(-24, 24, -22, 46, 0, 4.5, 6, 1, 4), p), "coque", Z0, lp), ("plus_plot", bouge(reunir(bague([(0, 4.6), (9, 4.6), (9, 7.1), (0, 7.1)], r=.3, n=32, k=2), bague([(0, 7), (4.1, 7), (4.1, 10.4), (9, 10.4), (9, 13), (5, 13.4), (5, 36), (4, 38), (0, 38)], r=.4, n=32, k=2)), p), "laiton", Z0, lp)]
    def cap(q): d = prisme(q, rr2(q[:, 0], q[:, 1], 22, 25, 7), 0, 26, 3); return np.maximum(d, -np.maximum(prisme(q, rr2(q[:, 0], q[:, 1], 22, 25, 7), 0, 26, 3) + 1.9, .0 - q[:, 2]))
    def cap2(q): return np.maximum(prisme(q, rr2(q[:, 0], q[:, 1], 22, 25, 7), 0, 26, 3), -np.maximum(rr2(q[:, 0], q[:, 1], 20.1, 23.1, 5.2), q[:, 2] - 24.1))
    c_ = mouler(cap2, (-22, -25, 0), (22, 25, 26), 1.1, .015, 40)                      # couvercle rabattu vers l'arrière, debout sur sa charnière
    cv = base(c_, (p[0], p[1] + 19, p[2] + 32.6), (-1, 0, 0), (0, 0, 1), (0, 1, 0)); ch = suivant(bague([(0, -16), (2.6, -16), (2.6, 16), (0, 16)], r=.4, n=20, k=2), (p[0], p[1] + 18, p[2] + 7.2), (1, 0, 0))
    R += [("plus_capot", cv, "iso_rouge", Z0, lp), ("plus_charniere", ch, "iso_rouge", Z0, lp), ("plus_signe", base(ecrit("+", 26, 0, 0, 0), (p[0], p[1] + 32 - .05, p[2] + 24), (1, 0, 0), (0, 0, 1), (0, -1, 0)), "encre_claire", Z0, None)]
    # câbles de la batterie : goujon de la cosse + en (90, 69), goujon du capteur en (-90, 15), hauteur 183
    R += [("cable_plus", cable([(126, 69, 184.5), (142, 69, 184.5), (170, 62, 172), (182, 50, 140), (181, 45, 112), (189, 45, 104), (196, 45, 103.8)], 6.6, 16, 60), "cable_rouge", Z0, "Câble positif"), ("cable_masse", cable([(-126, 15, 184.5), (-146, 16, 184), (-190, 40, 168), (-222, 90, 128), (-232, 140, 106), (-232, 170, 103.8)], 6.6, 16, 60), "cable_noir", Z0, "Câble de masse")]
    return [(F, *r) for r in R if r[0] != "plus_signe"]
def prof_(P): return bague(P, r=.5, n=40, k=2)
# câble de masse et câble positif entre la batterie et les points de branchement (posés dans le .scad du thème)

# ================================================================ panneau : branchement entre deux véhicules
def panneau():
    F = "cables_demarrage"; L = "Ordre de branchement entre deux véhicules"; W, H = 1010, 372; D = {}
    def aj(k, *m): D.setdefault(k, []).extend(m)
    aj("panneau", plaque(-W / 2, W / 2, 0, H, -8, 0, 16, 1.2, 6)); z = .1
    def disque(a, b, r, c, e=.25): return bouge(bague([(0, 0), (r, 0), (r, e), (0, e)], r=.02, n=26, k=1), (a, b, c))
    for x, t, coul in ((-268, "VÉHICULE EN PANNE", "rouge"), (268, "VÉHICULE DE SECOURS", "vert")):
        # avant de voiture vu de dessus, simplifié : capot ouvert, phares
        aj("gris_clair", plaque(x - 205, x + 205, 92, 318, z, z + .3, 34, .02, 8)); aj(coul, rect(x - 150, x + 150, 325, 328, z)); aj("encre", ecrit(t, 17, x, 336, z, "c", 330))
        bx = x - 60 if x < 0 else x + 60
        aj("batterie", plaque(bx - 78, bx + 78, 160, 268, z + .4, z + .7, 8, .02, 5)); aj("encre_claire", ecrit("12 V", 24, bx, 180, z + .8, "c", 90))
    # bornes : + du véhicule en panne, + et - du véhicule de secours, masse du véhicule en panne
    pA, mA, pB, mB, ms = (-278, 236), (-378, 236), (278, 236), (378, 236), (-120, 122)
    for q, s, k in ((pA, "+", "rouge"), (mA, "-", "encre"), (pB, "+", "rouge"), (mB, "-", "encre")): aj("plomb", disque(*q, 15, z + .8)); aj(k, ecrit(s, 17, q[0], q[1] - 6.5, z + 1.2))
    aj("caisse_p", plaque(ms[0] - 46, ms[0] + 46, ms[1] - 20, ms[1] + 20, z + .4, z + .7, 8, .02, 5)); aj("encre", ecrit("MASSE", 12, ms[0] + 9, ms[1] - 35, z + .4, "c", 60))
    def fil(P, k, l=8.): C, _ = courbe([(*q, 0) for q in P], 60); aj(k, bouge(feuille(C[:, :2], -l / 2, l / 2, 0, .4), (0, 0, z + 1.4)))
    fil([(pA[0], pA[1]), (-240, 285), (-120, 300), (0, 296), (120, 300), (240, 285), (pB[0], pB[1])], "rouge"); fil([(mB[0], mB[1]), (400, 170), (340, 126), (180, 112), (40, 108), (ms[0], ms[1])], "encre")
    for i, (q, k) in enumerate(((( -278, 236), "rouge"), ((278, 236), "rouge"), ((378, 236), "encre"), (ms, "encre"))): aj(k, disque(*q, 21, z + 2)); aj("encre_claire", ecrit(str(i + 1), 24, q[0], q[1] - 11.5, z + 2.4))
    aj("encre", ecrit("BRANCHER", 17, -478, 44, z, "g", 150), ecrit("DÉBRANCHER", 17, 40, 44, z, "g", 170), ecrit("Pince 4 sur la masse prévue, loin de la batterie. Jamais sur une batterie gelée.", 13, 0, 13, z, "c", 760))
    for x0, S in ((-318, "1234"), (232, "4321")):
        for i, s in enumerate(S):
            x = x0 + 66 * i; aj("rouge" if s in "12" else "encre", disque(x, 53, 17, z)); aj("encre_claire", ecrit(s, 19, x, 43.7, z + .4))
            if i < 3: aj("encre", trait([(x + 23, 53), (x + 41, 53)], 3, z), sens((np.array([(x + 38, 46, z), (x + 47, 53, z), (x + 38, 60, z), (x + 38, 46, z + .2), (x + 47, 53, z + .2), (x + 38, 60, z + .2)], float), np.array([[0, 2, 1], [3, 4, 5], [0, 1, 4], [0, 4, 3], [1, 2, 5], [1, 5, 4], [2, 0, 3], [2, 3, 5]]))))
    dv = lambda M: base(M, (0, 330, 0), (1, 0, 0), (0, 0, 1), (0, -1, 0))
    return [(F, "g_" + k, dv(reunir(*m)), {"panneau": "panneau", "rouge": "p_rouge", "vert": "p_vert"}.get(k, k), (0, 40, 205), L) for k, m in D.items()]

def etabli():
    P, T = flacon(np.array([(-14, 1464, 694, 22, 0), (-12.5, 1470, 700, 24, 0), (-1.5, 1470, 700, 24, 0), (-.05, 1466, 696, 22, 0)], float), 10); return [("etabli", "plan", bouge((np.c_[P[:, 1], -P[:, 0], P[:, 2]], T), (0, -45, 0)), "etabli", Z0, None)]

OUTILS = [chargeur_e, booster_l, booster_p, cables, testeur, mainteneur, memoire, coupe, cosses, brosse, contexte, panneau, etabli]
def leger(n, m):
    if len(m[1]) < 700 or n.startswith(("t_", "g_", "marques", "metal", "puces", "br_poils", "br_cone", "bat_t", "aero_t")): return m
    return compact(*alleger(*compact(*m), .5 if n == "gaine" else .35 if n.startswith(("p_iso", "p_haut", "p_bas", "c_iso", "manchon", "c_manchon", "obd_m", "boulon")) or n.endswith("_b") else .05 if "cable" in n else .2, 60))
# déplacements à l'éclaté (a, b, c) qui remplacent ceux des outils
ECLATE = {("chargeur_e", "Carte de puissance"): (0, 0, 48), ("chargeur_e", "Afficheur"): (0, 0, 84), ("chargeur_e", "Façade et touches"): (0, 0, 118),
          ("booster_l", "Coque arrière"): (0, 0, 34), ("booster_l", "Éléments au lithium"): (0, 0, 64), ("booster_l", "Carte de gestion"): (0, 0, 100), ("booster_l", "Afficheur"): (0, 0, 130), ("booster_l", "Façade et afficheur"): (0, 0, 162)}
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
            e = ECLATE.get((k, l), e); S[f"dpb_{k}_{n}"] = poser(m, a, b, 0); g = {"call": f"dpb_{k}_{n}();", "mat": f"{TH}_{mat}", "explode": vers(*e)}
            if l: g["label"] = l
            if n.startswith("g_"): g["variante"] = True
            G.setdefault(p, []).append(g)
    print("total", sum(len(m[1]) for m in S.values()), "triangles")
    txt = "// Fichier produit par outils/depannage_batterie_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()); open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write(txt)
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json"); d = json.load(open(J))
    for p in d["pieces"]:
        fixe = [g for g in p.get("geo", []) if g["call"].startswith("dpc_")]; p["geo"] = G.pop(p["id"], []) + fixe; p["explode"] = [0, 0, 0]
    assert not G, G.keys(); open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
