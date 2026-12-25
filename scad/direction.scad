// Vue DIRECTION : berline compacte à traction, conduite à gauche, crémaillère mécanique, assistance électrique sur la colonne.
// Repère véhicule de train_avant.scad : x vers l'avant, y vers la gauche, z vers le haut ; origine au sol, à l'aplomb de l'essieu avant ; mm.
// Raccords avec les vues voisines : axe de crémaillère TA_CREM (-162, 345) ; vis M12 verticales dans les bossages du berceau TA_CREM_FIX
// (-190, ±170, 292) ; queue conique de rotule dans l'œil du pivot JA_DIR (-140, ±640, 362), boîtier au-dessus, écrou dessous.
// Chaîne montée : volant, arbre et ses deux roulements, tubes et support en tôle, capteur de couple, réducteur à vis sans fin avec
// moteur et calculateur, arbre télescopique à deux croisillons, pignon hélicoïdal, barre taillée, rotules axiales, rotules de direction.
// Poussoir : appuyé au dos de la barre, face au pignon ; ressort, bouchon de réglage et contre-écrou derrière lui.
// Variante (cachée en position montée) : assistance hydraulique, avec distributeur, pompe, réservoir et flexibles.
// Les pièces sont des polyèdres fermés écrits par outils/direction_formes.py (cotes à modifier là-bas) ; suffixes _g gauche, _d droite.
include <common.scad>
include <direction_formes.scad>
