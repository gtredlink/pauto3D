#!/usr/bin/env python3
"""Pièces de forme de la vue « suspension_avant_double_triangle » : pivot à col de cygne, triangles, fourche.

    python3 outils/suspension_avant_double_triangle_formes.py [pivot|inferieur|superieur|fourche|berceau]

Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut, origine au sol. Côté gauche.
La fourche est écrite dans le repère du combiné : origine sur l'axe de sa vis basse, z le long de l'amortisseur.
Cotes communes répétées dans scad/suspension_avant_double_triangle.scad. Les pièces non demandées viennent du cache.
"""
import os, pickle, sys, tempfile
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from freinage_formes import arrondi2, barre, boite, cyl, fuseau, oter, plaque, polygone, uni
from maillage import scad_module
from train_avant_formes import berceau, fondre, rampe
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, "..", "scad", "suspension_avant_double_triangle_formes.scad")
CACHE = os.environ.get("DT_CACHE", os.path.join(tempfile.gettempdir(), "dt_formes.pkl"))

WR = 316
RIX, RIY = 5, 682                    # rotule inférieure (axe vertical), dans le pivot
RSX, RSY = -25, 630                  # rotule supérieure, dans le triangle supérieur
AVY, AVZ, ARX, ARY = 390, 195, -285, 372      # silentblocs du triangle inférieur (ceux de train_avant)
SY, SZ, SAV, SAR = 425, 650, (92, 128), (-148, -112)      # silentblocs du triangle supérieur (axe X)
FY, FZ = 540, 208                    # axe de la vis basse de fourche
LX, LZ = 78, 62                      # vis d'étrier
COS, SIN = np.cos(np.radians(125)), np.sin(np.radians(125))

# ================================================================ pivot en fonte à col de cygne
def pivot(p):
    w = p; p = p - [0, 0, WR]; x, y, z = p.T; az = np.abs(z); q = np.stack([x, y, az], 1)
    d = uni(6, cyl(p, 1, (0, 0), 51, 664, 724.5, 2.5), cyl(p, 1, (0, 0), 55, 664, 684, 4))
    col = [((0, 688, 362), 20), ((0, 652, 405), 18), ((-5, 616, 470), 15.5), ((-12, 595, 545), 14), ((-20, 590, 610), 13), ((-25, 603, 640), 12), ((-25, 622, 647), 12)]
    for (a, ra), (b, rb) in zip(col, col[1:]): d = uni(12, d, barre(w, a, b, ra, rb))
    d = uni(8, d, cyl(w, 2, (RSX, RSY), 16, 634, 660, 2.5))
    d = uni(16, d, barre(p, (0, 688, -42), (RIX, RIY, -104), 21, 19)); d = uni(6, d, cyl(w, 2, (RIX, RIY), 25, 190, 222, 3))
    d = uni(16, d, np.minimum(barre(p, (-40, 686, 12), (-96, 668, 27), 15, 11.5), barre(p, (-96, 668, 27), (-136, 642, 32), 11.5, 11)))
    d = uni(6, d, cyl(p, 2, (-140, 640), 15.5, 18, 46, 2.5))
    d = uni(12, d, plaque(fuseau(x, az, (30, 28), (LX, LZ), 15, 13), y, 649, 664.5, 3), barre(q, (34, 676, 32), (62, 658, 51), 12, 7))
    r = x * COS + z * SIN; t = -x * SIN + z * COS; e = np.stack([r, y, t], 1); d = uni(7, d, boite(e, (47, 655, -19), (71.4, 682, 11), 4))
    trous = [cyl(p, 1, (0, 0), 42.1, 675, 721), cyl(p, 1, (0, 0), 39, 700, 740), cyl(p, 1, (0, 0), 43.9, 640, 679.6), cyl(p, 1, (0, 0), 45, 590, 676.4),
             cyl(q, 1, (LX, LZ), 15.6, 663, 705), cyl(q, 1, (LX, LZ), 14, 630, 649.2), cyl(q, 1, (LX, LZ), 6.6, 630, 700),
             np.maximum(np.hypot(x + 140, y - 640) - (7.4 + (z - 18) * .062), np.abs(z - 32) - 20),
             cyl(e, 0, (668, 0), 7.2, 44, 90), cyl(e, 0, (668, -13.5), 2.6, 55, 90),
             cyl(w, 2, (RIX, RIY), 19, 170, 214), cyl(w, 2, (RSX, RSY), 30, 660, 700), cyl(w, 2, (RSX, RSY), 13.5, 600, 634),
             np.maximum(np.hypot(w[:, 0] - RSX, w[:, 1] - RSY) - (6.3 + (w[:, 2] - 634) * .06), np.abs(w[:, 2] - 647) - 20)]
    return oter(0, d, *trous)

# ================================================================ triangle inférieur en fonte : œil de rotule, palier de fourche, patte de biellette
def inferieur(p):
    x, y, z = p.T; zm = 195 - 37 * rampe((y - 395) / 245); dz = np.abs(z - zm)
    d2 = uni(45, fuseau(x, y, (45, 405), (6, 664), 20, 24),
             np.minimum(np.minimum(fuseau(x, y, (0, 655), (-92, 545), 25, 18), fuseau(x, y, (-92, 545), (-190, 450), 18, 18)), fuseau(x, y, (-190, 450), (-268, 392), 18, 22)))
    d2 = uni(45, d2, fuseau(x, y, (25, 436), (-190, 446), 15, 15)); d2 = uni(30, d2, fuseau(x, y, (-40, 540), (20, 540), 24, 24))
    trou = np.minimum(polygone(x, y, [(-10, 474), (-118, 474), (-72, 508), (-30, 500)]) - 9, fuseau(x, y, (-45, 443), (-100, 445), 7, 7))
    libre = 1 - rampe((y - 605) / 45)
    h = 4 + 2.5 * (1 - libre) + (8.5 * (1 - rampe((-d2 - 7) / 6)) + 4 * (1 - rampe((trou - 5) / 5)) * rampe((-d2 - 7) / 6)) * libre
    d = arrondi2(np.maximum(d2, -trou), dz - h, 2.5) * .8
    d = uni(7, d, cyl(p, 0, (AVY, AVZ), 29.5, 23, 67, 2)); d = uni(7, d, cyl(p, 2, (ARX, ARY), 40, 169, 207, 2))
    d = uni(8, d, cyl(p, 2, (RIX, RIY), 19, 146, 170, 2))
    d = uni(8, d, cyl(p, 0, (FY, FZ), 21, -20, 20, 1.5), boite(p, (-18, 522, 170), (18, 558, 205), 4))
    d = uni(9, d, boite(p, (-102, 565.5, 170), (-74, 576.4, 213), 3)); d = uni(3, d, cyl(p, 1, (-88, 212), 14, 565.5, 576.4, 2))
    d = oter(0, d, cyl(p, 0, (AVY, AVZ), 30, 5, 23), cyl(p, 0, (AVY, AVZ), 30, 67, 90), cyl(p, 2, (RIX, RIY), 24, 170, 200), cyl(p, 2, (RIX, RIY), 15, 100, 146),
             *[boite(p, (min(s * 20.6, s * 53), 516, 189), (max(s * 20.6, s * 53), 564, 240), 3) for s in (-1, 1)], boite(p, (-104, 530, 196), (-72, 565.5, 240), 3))
    return oter(0, d, cyl(p, 0, (AVY, AVZ), 25, -9, 99), cyl(p, 2, (ARX, ARY), 35, 100, 260), cyl(p, 0, (FY, FZ), 16, -40, 40), cyl(p, 1, (-88, 212), 6.15, 550, 600),
                np.maximum(np.hypot(x - RIX, y - RIY) - (6.9 + (z - 146) * .06), np.abs(z - 158) - 20))

# ================================================================ triangle supérieur en aluminium forgé, coudé pour laisser passer le ressort
def superieur(p):
    x, y, z = p.T; zm = SZ + (y - SY) * 36 / 205; dz = np.abs(z - zm)
    bras = [np.minimum(np.minimum(fuseau(x, y, (a, 428), (b, 530), 15, 13), fuseau(x, y, (b, 530), (c, 606), 13, 15)), fuseau(x, y, (c, 606), (RSX, RSY), 15, 20)) for a, b, c in ((110, 98, 0), (-130, -113, -50))]
    d2 = uni(14, *bras); h = 4 + 5 * (1 - rampe((-d2 - 4.5) / 4)) + 5 * rampe((y - 598) / 14)
    d = arrondi2(d2, dz - h, 2) * .8
    for a, b in (SAV, SAR): d = uni(6, d, cyl(p, 0, (SY, SZ), 20.5, a + 3, b - 3, 1.5))
    d = uni(5, d, cyl(p, 2, (RSX, RSY), 22, 676, 700, 2))
    return oter(0, d, *[cyl(p, 0, (SY, SZ), 22, a, b) for a, b in ((SAV[0] - 20, SAV[0] + 3), (SAV[1] - 3, SAV[1] + 20), (SAR[0] - 20, SAR[0] + 3), (SAR[1] - 3, SAR[1] + 20))],
                cyl(p, 0, (SY, SZ), 17, -160, 140), cyl(p, 2, (RSX, RSY), 17.45, 650, 720), cyl(p, 2, (RSX, RSY), 24, 660, 676))

# ================================================================ fourche d'amortisseur (repère du combiné)
def fourche(p):
    x, y, s = p.T; ax = np.abs(x); q = np.stack([ax, y, s], 1)
    P = [(28, 0), (42, 45), (47, 85), (47, 135), (37, 178), (27, 205)]
    d2 = np.minimum.reduce([fuseau(ax, s, a, b, 6, 6) for a, b in zip(P, P[1:])])
    d = plaque(d2, y, -13.5, 13.5, 3.5)
    d = np.minimum(d, 9e9); d = uni(5, d, cyl(q, 0, (0, 0), 17, 22.2, 34, 1.5))
    d = uni(10, d, cyl(p, 2, (0, 0), 30, 192, 250, 2.5)); d = uni(5, d, boite(p, (-18, 20, 214), (18, 50, 242), 5))
    return oter(0, d, cyl(q, 0, (0, 0), 6.2, 0, 60), cyl(p, 2, (0, 0), 22.6, 150, 300), boite(p, (-2, 10, 180), (2, 70, 270)), cyl(p, 0, (40, 228), 5.2, -40, 40), cyl(p, 0, (0, 0), 16, -22.1, 22.1))

PIECES = {"pivot": (lambda: fondre(pivot, (-160, 560, 185), (96, 730, 665), 2.5, .25, 36), "pivot en fonte à col de cygne"),
          "inferieur": (lambda: fondre(inferieur, (-328, 330, 138), (90, 712, 232), 2.6, .9, 60), "triangle inférieur en fonte"),
          "superieur": (lambda: fondre(superieur, (-150, 400, 625), (130, 656, 706), 2.2, .5, 50), "triangle supérieur en aluminium forgé"),
          "fourche": (lambda: fondre(fourche, (-56, -34, -20), (56, 54, 254), 2.0, .3, 50), "fourche d'amortisseur, repère du combiné"),
          "berceau": (lambda: fondre(berceau, (-442, 0, 164), (188, 430, 298), 2.7, 2.3, 80), "moitié gauche du berceau de train_avant")}
if __name__ == "__main__":
    M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for k in PIECES:
        if k in sys.argv[1:] or not sys.argv[1:] or k not in M: print(k, flush=True); M[k] = PIECES[k][0]()
    pickle.dump(M, open(CACHE, "wb"))
    with open(SORTIE, "w") as f:
        f.write("// Écrit par outils/suspension_avant_double_triangle_formes.py : ne pas modifier à la main.\n" + "".join(scad_module("dt_m_" + k, M[k], PIECES[k][1]) for k in PIECES))
