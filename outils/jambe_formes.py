#!/usr/bin/env python3
"""Pivot en fonte de la vue « jambe_avant » (réutilisé par « train_avant »).

    python3 outils/jambe_formes.py            # écrit scad/jambe_avant_formes.scad

Repère véhicule : X vers l'avant, Y vers la gauche (roue), Z vers le haut, origine au sol. Même méthode et mêmes cotes
de pattes d'étrier et de capteur que le pivot de outils/freinage_formes.py : plan médian du disque à Y = 721,1.
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from freinage_formes import arrondi2, barre, boite, cyl, fondre, fuseau, oter, plaque, uni
from maillage import scad_module
SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scad", "jambe_avant_formes.scad")

# cotes répétées dans scad/jambe_avant.scad
WR, KPI, S0Y, S0Z = 316, np.radians(6), 578, 520
VY, VZ = 46, (-38, -90)                         # vis de bride, repère de jambe
RX, RY = 5, 682                                 # axe de la rotule inférieure
PY, PZ = 668.5, 205 - WR                        # vis de serrage de la rotule
LX, LZ = 78, 62                                 # vis d'étrier
COS, SIN = np.cos(np.radians(125)), np.sin(np.radians(125))      # capteur de roue

def pivot(p):
    p = p - [0, 0, WR]; x, y, z = p.T; az = np.abs(z); q = np.stack([x, y, az], 1)
    dy, dz = y - S0Y, z + WR - S0Z; j = np.stack([x, dy * np.cos(KPI) + dz * np.sin(KPI), dz * np.cos(KPI) - dy * np.sin(KPI)], 1)
    d = uni(6, cyl(p, 1, (0, 0), 51, 664, 724.5, 2.5), cyl(p, 1, (0, 0), 55, 664, 684, 4))
    # bras supérieur en I et languette de bride
    d = uni(20, d, barre(p, (0, 684, 44), (0, 641, 100), 20, 17))
    lang = boite(j, (-17, 31, -112), (17, 61.5, -20), 5)
    d = uni(14, d, lang)
    for s in (-1, 1): d = oter(5, d, barre(p, (s * 22, 676, 62), (s * 22, 650, 92), 9, 8), boite(j, (s * 17 - 4, 37, -71), (s * 17 + 4, 55, -57), 3.5))
    # bras inférieur, moyeu fendu de rotule
    d = uni(16, d, barre(p, (0, 688, -42), (RX, RY, -92), 20, 16))
    d = uni(5, d, cyl(p, 2, (RX, RY), 17.5, -134, -88, 2.5))
    d = uni(6, d, boite(p, (RX - 21.8, 655, PZ - 12), (RX + 21.8, 684, PZ + 12), 5))
    # levier de direction
    d = uni(16, d, np.minimum(barre(p, (-40, 686, 12), (-96, 668, 27), 15, 11.5), barre(p, (-96, 668, 27), (-136, 642, 32), 11.5, 11)))
    d = uni(6, d, cyl(p, 2, (-140, 640), 15.5, 18, 46, 2.5))
    # pattes d'étrier, voile de liaison, bossage du capteur
    d = uni(12, d, plaque(fuseau(x, az, (30, 28), (LX, LZ), 15, 13), y, 649, 664.5, 3), barre(q, (34, 676, 32), (62, 658, 51), 12, 7))
    r = x * COS + z * SIN; t = -x * SIN + z * COS; e = np.stack([r, y, t], 1)
    d = uni(7, d, boite(e, (47, 655, -19), (71.4, 682, 11), 4))
    # dégagement de la bride : au-dessus de son bord inférieur, seule la languette passe entre les ailes
    d = np.maximum(d, -np.maximum(17 - np.abs(x), np.maximum(-111 - j[:, 2], j[:, 1] - 75)))
    d = np.maximum(d, -np.maximum(j[:, 1] - 31, np.maximum(-111 - j[:, 2], -10 - j[:, 1])))
    # usinages
    trous = [cyl(p, 1, (0, 0), 42.1, 675, 721), cyl(p, 1, (0, 0), 39, 700, 740), cyl(p, 1, (0, 0), 43.9, 640, 679.6), cyl(p, 1, (0, 0), 45, 640, 676.4),
             cyl(q, 1, (LX, LZ), 15.6, 663, 705), cyl(q, 1, (LX, LZ), 14, 630, 649.2), cyl(q, 1, (LX, LZ), 6.6, 630, 700),
             cyl(p, 2, (RX, RY), 8.15, -150, -79), boite(p, (RX - 1.5, 640, -150), (RX + 1.5, 684, -86)), cyl(p, 0, (PY, PZ), 5.3, -60, 60),
             np.maximum(np.hypot(x + 140, y - 640) - (7.4 + (z - 18) * .062), np.abs(z - 32) - 20),
             cyl(e, 0, (668, 0), 7.2, 44, 90), cyl(e, 0, (668, -13.5), 2.6, 55, 90)]
    for vz in VZ: trous.append(cyl(j, 0, (VY, vz), 7.3, -40, 40))
    for s in (-1, 1): trous += [boite(p, (RX + s * 32 - 10.2, 640, PZ - 11), (RX + s * 32 + 10.2, 677.5, PZ + 11), 1)]
    return oter(0, d, *trous)

if __name__ == "__main__":
    pas = float(sys.argv[1]) if sys.argv[1:] else 2.3
    M = fondre(pivot, (-160, 600, 178), (96, 726, 512), pas, .08, 30)
    with open(SORTIE, "w") as s:
        s.write("// Écrit par outils/jambe_formes.py : ne pas modifier à la main.\n" + scad_module("ja_m_pivot", M, "pivot en fonte, côté gauche"))
