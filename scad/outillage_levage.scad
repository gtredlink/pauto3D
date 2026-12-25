// Thème OUTILLAGE : LEVAGE ET SOUTIEN — cric rouleur démontable, chandelles, cric bouteille, grue, vérin de fosse, traverse, planche, cales, tampons.
// Repère : X vers le lecteur, Y vers la droite, Z vers le haut. Unités : mm. Sol à z = 0. Appareils génériques, sans marque.
// Crics, chandelles, cales et tampons à l'échelle 1 ; grue, vérin de fosse, traverse et planche à l'échelle 1/3 sur leur socle.
// À l'éclaté seulement (variantes) : trois coupes de principe du groupe hydraulique, hors échelle.
// Formes calculées par outils/outillage_levage_formes.py : modules ole_<ensemble>_<morceau>(). Bloc rainuré : scad/pont.scad.
include <common.scad>
include <pont.scad>
include <outillage_levage_formes.scad>
module ole_tampon_pont() translate([385, 330, 1.05]) rotate(90) pt_tampons(0, 60, [0]);
