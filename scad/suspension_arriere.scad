// Thème SUSPENSION ARRIÈRE — berline compacte traction, essieu à traverse déformable (tôle ouverte vers le bas),
// ressorts et amortisseurs séparés. Côté gauche éclaté, côté droit laissé monté.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au sol, à l'aplomb
// du centre de l'essieu AVANT. Essieu arrière à X = REAR_X, axe de roue à Z = WR, bride de moyeu à Y = HUB_Y.
// Les formes (sa_m_…) sont écrites par outils/suspension_ar_formes.py, côté gauche, axe de roue à l'origine en X et Z.
// Fusée Ø 25 à bride 4 trous sur Ø 80, écrou M20, goujons 4 × 108 : mêmes cotes que freinage_arriere.scad.
include <common.scad>
include <suspension_arriere_formes.scad>

module sa_g() translate([REAR_X, 0, WR]) children();                       // côté gauche, posé dans la voiture
module sa_d() translate([REAR_X, 0, WR]) mirror([0,1,0]) children();        // côté droit
