#!/usr/bin/env python3
"""Pièces de fonderie et tôle de la vue « freinage_arriere_disque ».

    python3 outils/freinage_arriere_disque_formes.py          # écrit scad/freinage_arriere_disque_formes.scad
    python3 outils/freinage_arriere_disque_formes.py etrier   # refait une seule pièce (les autres viennent du cache)

Même repère et mêmes outils que outils/freinage_formes.py : axe de roue = Y, plan médian du disque à Y = 0, étrier côté +X.
"""
import os, pickle, sys, tempfile
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from freinage_formes import arrondi2, cyl, boite, fuseau, plaque, barre, uni, oter, fondre, roue, tole
from maillage import scad_module
from portiere_formes import alleger
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, "..", "scad", "freinage_arriere_disque_formes.scad")
CACHE = os.environ.get("FREIN_AR_CACHE", os.path.join(tempfile.gettempdir(), "freinage_arriere_disque_formes.pkl"))

PX, PR = 110, 19                       # axe et rayon du piston
GX, GZ = 126, 75                       # colonnettes
LX, LZ = 70, 52                        # vis du support
DOS = 21.4                             # dos des plaquettes, cale comprise
ARR = -86                              # face d'appui du motoréducteur
VM = [(138.1, -10.5), (81.9, 10.5)]    # vis du motoréducteur
PUX, PUY = 95, -57                     # vis de purge (verticale)
INY, INZ, INX = -60, 3, 146            # arrivée du flexible (axe X)

def etrier(p, moteur=True):
    x, y, z = p.T; az = np.abs(z); q = np.stack([x, y, az], 1); R = roue(p)
    corps = cyl(p, 1, (PX, 0), 28.5, ARR, -29, 3)
    joue = plaque(arrondi2(arrondi2(az - 41 + (153 - x) * .16, x - 156, 6), 105 - x, 6), y, -56, -29.5, 5)
    pont = arrondi2(arrondi2(np.abs(R - 146.5) - 6, az - 43 + 3 * np.cos((y - 2) / 15), 5), np.abs(y + 2.5) - 37, 5)
    doigts = plaque(np.maximum(arrondi2(az - 43 + (150 - x) * .12, 85 - x, 8), -(np.where(x < 101, az, np.hypot(x - 101, z)) - 13)), y, DOS + .1, 34.5, 4)
    doigts = arrondi2(doigts, R - 152.5, 4)
    oreille = plaque(fuseau(x, az, (PX + 3, 20), (GX, GZ), 14, 11), y, -62, -52, 3)
    d = uni(10, corps, joue); d = uni(8, d, pont); d = uni(7, d, doigts); d = uni(8, d, oreille)
    d = uni(5, d, barre(q, (152, -32, 27), (152, 24, 27), 3.8, 3.2))
    d = uni(6, d, barre(q, (PX + 4, -74, 18), (GX - 4, -61, 58), 4.5, 3.2))
    d = uni(4, d, cyl(p, 2, (PUX, PUY), 7, 14, 35, 1.5), cyl(p, 0, (INY, INZ), 9.5, 125, INX, 1.5))
    if moteur: d = uni(5, d, *[cyl(p, 1, c, 7.2, ARR, -68, 1) for c in VM])
    else: d = uni(6, d, cyl(p, 1, (PX, 0), 17, -96, -80, 3))
    d = oter(3, d, plaque(arrondi2(az - 15, np.abs(y - 1) - 11, 5), x, 128, 170))                  # fenêtre
    d = arrondi2(d, DOS + .1 - np.where((x < 139.5) & (y > 0), y, 1e3), .01)
    d = oter(0, d, cyl(p, 1, (PX, 0), PR + .1, -66, 10), cyl(p, 1, (PX, 0), 22.3, -38, -34), cyl(p, 1, (PX, 0), 24.3, -31, 10),
             cyl(p, 1, (PX, 0), 6.1, -120, -60), cyl(p, 2, (PUX, PUY), 3.6, 8, 60), cyl(p, 0, (INY, INZ), 5.1, 120, 170), cyl(q, 1, (GX, GZ), 4.4, -80, -40))
    if moteur: d = oter(0, np.maximum(d, ARR - y), cyl(p, 1, (PX, 0), 15.6, -100, -80), *[cyl(p, 1, c, 2.6, -100, -70) for c in VM])
    return oter(0, d, cyl(q, 1, (GX, GZ), 9.6, -80, -62), cyl(p, 0, (INY, INZ), 10, INX, 170), cyl(p, 2, (152.5, INY), 8.6, 10, 62))
def etrier_cable(p): return etrier(p, False)
def etrier_coupe(p): return np.maximum(etrier(p), .02 - p[:, 2])

def support(p):
    x, y, z = p.T; az = np.abs(z); q = np.stack([x, y, az], 1); R = roue(p)
    patte = cyl(q, 1, (LX, LZ), 13, -44, -31, 2.5)
    bras = plaque(fuseau(x, az, (LX, LZ), (107, 64), 11, 9), y, -41, -30, 3.5)
    trav = plaque(fuseau(x, az, (69, 0), (LX - 1, LZ), 7, 9), y, -42, -33, 3.2)
    butee = arrondi2(boite(q, (91, -33, 54), (143, 25, 73), 5), R - 156, 5)
    d = uni(9, patte, bras); d = uni(8, d, trav); d = uni(8, d, butee); d = uni(5, d, cyl(q, 1, (GX, GZ), 9.6, -32, 20, 2))
    d = uni(6, d, plaque(fuseau(x, az, (96, 61), (85, 50), 7, 6), y, 12, 23.5, 3)); d = uni(6, d, plaque(fuseau(x, az, (85, 50), (83.5, 0), 6, 5.2), y, 12, 23.5, 3))
    d = oter(1.5, d, plaque(R - 138.4, y, -7, 7, 1.5), boite(p, (82.5, -31, -53.9), (156, 25.5, 53.9)))
    d = oter(0, np.maximum(d, -44 - y), cyl(q, 1, (GX, GZ), 10.6, -52, -32), boite(q, (103.1, -50, 30), (116.9, 40, 65.1)))
    return oter(0, d, cyl(q, 1, (GX, GZ), 5.7, -50, 13), cyl(q, 1, (LX, LZ), 5.9, -60, -20))

A_CAP = np.radians(235); CO, SI = np.cos(A_CAP), np.sin(A_CAP); A_VIS = [10, 100, 190, 280]
def fusee(p):
    """porte-fusée : anneau du moyeu, pattes du support d'étrier, chapes de suspension"""
    x, y, z = p.T; az = np.abs(z); q = np.stack([x, y, az], 1)
    d = cyl(p, 1, (0, 0), 60, -64, -28, 4)
    d = uni(12, d, plaque(fuseau(x, az, (28, 24), (LX, LZ), 15, 12.5), y, -59, -44.1, 3))
    d = uni(16, d, barre(p, (0, -48, 40), (-6, -62, 104), 17, 14)); d = uni(6, d, cyl(p, 0, (-62, 112), 15, -26, 14, 3))
    d = uni(16, d, barre(p, (0, -48, -40), (4, -62, -94), 17, 14)); d = uni(6, d, cyl(p, 0, (-62, -102), 15, -16, 24, 3))
    d = uni(14, d, barre(p, (-38, -48, -14), (-98, -60, -30), 14, 11)); d = uni(6, d, cyl(p, 2, (-106, -60), 14, -46, -14, 3))
    r = x * CO + z * SI; t = -x * SI + z * CO; e = np.stack([r, y, t], 1)
    d = uni(6, d, boite(e, (34, -67, -12), (58.4, -46, 21), 4))
    d = np.maximum(d, y + 28)
    trous = [cyl(p, 1, (0, 0), 42.1, -52, 0), cyl(p, 1, (0, 0), 35, -90, -40), cyl(q, 1, (LX, LZ), 5.9, -90, -30), cyl(p, 0, (-62, 112), 6.5, -40, 40), cyl(p, 0, (-62, -102), 6.5, -40, 40),
             cyl(p, 2, (-106, -60), 6.5, -60, 0), cyl(e, 0, (-57, 0), 7.2, 20, 90), cyl(e, 0, (-57, 15), 2.6, 42, 90), boite(e, (58.5, -69, -13), (90, -45, 25)),
             *[cyl(q, 1, (LX, LZ), 14, -90, -59.1)]]
    for a in np.radians(A_VIS): trous += [cyl(p, 1, (49 * np.cos(a), 49 * np.sin(a)), 6.4, -90, -20), cyl(p, 1, (49 * np.cos(a), 49 * np.sin(a)), 12, -90, -64.1)]
    return oter(0, d, *trous)

def plaque_acier(p):
    x, y, z = p.T; az = np.abs(z); R = roue(p)
    c = arrondi2(arrondi2(az - 52, R - 134.5, 5), 85.5 + .0014 * z * z - x, 3)
    return plaque(uni(3, c, arrondi2(az - 63, np.abs(x - 110) - 6, 1.2)), y, 15.4, 20.6, .5)
def garniture(p):
    x, y, z = p.T; az = np.abs(z); R = roue(p)
    d = plaque(arrondi2(arrondi2(az - 47.5, R - 133, 4), 89 + .0012 * z * z - x, 3), y, 5.15, 15.5)
    d = np.maximum(d, (az * .94 - y * .34) - (41 * .94 - 5.15 * .34))
    return oter(0, d, boite(np.stack([x, y, z - (x - 110) * .12], 1), (70, 0, -1.4), (150, 13, 1.4), .4))
def demi(f):
    return lambda p: np.maximum(f(p), .02 - p[:, 2])
def tole_ar():
    """tôle emboutie de la vue avant, ramenée au diamètre du disque arrière"""
    P, T = tole(); P = P.copy(); r = np.hypot(P[:, 0], P[:, 2]); k = (56 + (r - 56) * .862) / r
    P[:, 0] *= k; P[:, 2] *= k; P[:, 1] += 9.45; return alleger(P, T, .03, 40)

B = lambda f, lo, hi, pas=1.9, err=.07, l=22: (lambda: fondre(f, lo, hi, pas, err, l))
PIECES = {
    "etrier": (B(etrier, (74, -88, -88), (159, 36, 88)), "corps d'étrier flottant, logement du motoréducteur"),
    "etrier_cable": (B(etrier_cable, (74, -98, -88), (159, 36, 88), 2.6, .14), "variante : étrier à levier"),
    "etrier_coupe": (B(etrier_coupe, (74, -88, -1), (159, 36, 88), 2.4, .09), "demi-étrier du panneau"),
    "support": (B(support, (54, -46, -88), (146, 28, 88)), "support d'étrier"),
    "fusee": (B(fusee, (-122, -80, -120), (86, -26, 130), 3.6, .08, 40), "porte-fusée, contexte"),
    "plaque": (B(plaque_acier, (82, 14, -65), (137, 22, 65), 1.6, .004, 40), "support acier de plaquette"),
    "garniture": (B(garniture, (85, 4, -50), (136, 17, 50), 1.6, .004, 40), "garniture de plaquette"),
    "plaque_coupe": (B(demi(plaque_acier), (82, 14, -1), (137, 22, 65), 1.8, .01, 40), "panneau"),
    "garniture_coupe": (B(demi(garniture), (85, 4, -1), (136, 17, 50), 1.8, .01, 40), "panneau"),
    "tole": (tole_ar, "tôle de protection emboutie"),
}
if __name__ == "__main__":
    M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for k, (f, _) in PIECES.items():
        if k not in M or not sys.argv[1:] or k in sys.argv[1:]: print(k, flush=True); M[k] = f(); print("  ", len(M[k][1]), "triangles")
    pickle.dump(M, open(CACHE, "wb"))
    with open(SORTIE, "w") as s:
        s.write("// Écrit par outils/freinage_arriere_disque_formes.py : ne pas modifier à la main.\n")
        for k, (_, c) in PIECES.items(): s.write(scad_module("fd_m_" + k, M[k], c))
