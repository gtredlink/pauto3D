// Thème SUSPENSION ARRIÈRE MULTIBRAS — berline compacte traction, roues indépendantes, cinq barres par roue :
// bras supérieur, bras inférieur avant, bras porte-ressort, bras de pincement (transversaux) et bras longitudinal.
// Côté gauche éclaté, côté droit laissé monté.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au sol, à l'aplomb
// du centre de l'essieu AVANT. Essieu arrière à X = REAR_X, axe de roue à Z = WR, bride de moyeu à Y = HUB_Y.
// Les formes (mb_m_…) sont écrites par outils/suspension_mb_formes.py, côté gauche, axe de roue à l'origine en X et Z.
include <common.scad>
include <suspension_arriere_multibras_formes.scad>

module mb_g() translate([REAR_X, 0, WR]) children();                       // côté gauche (et pièces d'un seul tenant), posé dans la voiture
module mb_d() translate([REAR_X, 0, WR]) mirror([0,1,0]) children();        // côté droit
