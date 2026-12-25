// Thème FILTRATION — filtre à air dans son boîtier, filtre d'habitacle, filtre à huile (à visser et à élément), filtre à carburant.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut. Unités : mm. Origine : centre du boîtier de filtre à air, au sol.
// Quatre ensembles sans lien entre eux, posés sur le même sol (z = 0). Toutes les pièces sont en position montée.
// Formes calculées par outils/filtration_formes.py (cotes et implantation en tête de ce script) : modules fil_*().
// Sens de passage : air du bac vers le couvercle ; air d'habitacle de haut en bas ; huile et carburant de l'extérieur du média vers le tube central.
// Filtre d'habitacle réutilisable : fha_*() (filtre_habitacle_formes.scad), centre du dessous à l'origine, plis suivant Y ;
//   fha_ec_*() : coin ouvert et trois couches en escalier ; fha_*() : élément entier.
include <common.scad>
include <filtration_formes.scad>
include <filtre_habitacle_formes.scad>

FIL_HAB = [-205, -250, 0];      // centre du filtre d'habitacle (même valeur que HAB dans le script)
module fil_hab() translate(FIL_HAB) children();
// marquage de sens d'air sur la bande avant : du haut vers le bas
module fil_hab_marquage() fil_hab() translate([-62, -100 + eps, 0]) rotate([90,0,0]) linear_extrude(height=0.35) {
    translate([-20, 0]) polygon([[-1.8,24],[1.8,24],[1.8,13],[5.5,13],[0,5.5],[-5.5,13],[-1.8,13]]);
    translate([-9, 15]) text("AIR", size=9, font="Liberation Sans:style=Bold", halign="left", valign="center", $fn=16);
}
