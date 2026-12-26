// Thème CHARGE ET DÉPANNAGE DE BATTERIE — chargeur, boosters, câbles de démarrage, testeur, mainteneur, sauvegarde de mémoire, coupe-batterie, cosses.
// Repère : X vers le lecteur (avant de l'établi), Y vers la droite, Z vers le haut. Unités : mm. Origine : dessus de l'établi.
// Outils à l'échelle 1, rangés autour d'une batterie montée dans un compartiment moteur simplifié (contexte). Panneau explicatif à l'éclaté seulement (variante).
// Formes calculées par outils/depannage_batterie_formes.py : modules dpb_<ensemble>_<morceau>(). Batterie : modules de demarrage_charge.scad.
include <demarrage_charge.scad>
include <depannage_batterie_formes.scad>

module dpc_pose() translate([-150, 0, 6]) rotate([0,0,90]) children();       // bornes vers le lecteur, + à droite
module dpc_bac() dpc_pose() { dc_batterie_bac(); dc_batterie_couvercle(); }
module dpc_bouchons() dpc_pose() dc_batterie_bouchons();
module dpc_poignee() dpc_pose() dc_batterie_poignee();
module dpc_bornes() dpc_pose() dc_batterie_bornes();
module dpc_etiquette() dpc_pose() dc_batterie_etiquette();
module dpc_marquage() dpc_pose() dc_batterie_marquage();
module dpc_cosse() dpc_pose() dc_cosse_positive();
module dpc_capuchon() dpc_pose() dc_cosse_capuchon();
module dpc_capteur_collier() dpc_pose() dc_ibs_collier();
module dpc_capteur() dpc_pose() dc_ibs_boitier();
module dpc_oeillets_plus() {                                                  // cosses à œillet du câble positif
    translate([-69, 90, 183]) rotate([0,0,90]) dc_oeillet([0,0,0], 0);
    translate([-45, 232, 102.3]) rotate([0,0,-90]) dc_oeillet([0,0,0], 0);
}
module dpc_oeillets_masse() {                                                 // cosses à œillet du câble de masse
    translate([-15, -90, 183]) rotate([0,0,-90]) dc_oeillet([0,0,0], 0);
    translate([-206, -232, 102.3]) dc_oeillet([0,0,0], 0);
}
module dpc_vis_masse() translate([-206, -232, 95.1]) { cylinder(r=11, h=7.1, $fn=36); cylinder(r=4, h=12, $fn=24); translate([0,0,10.4]) hex(13, 7); }
