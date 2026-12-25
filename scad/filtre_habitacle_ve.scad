// Thème FILTRE D'HABITACLE (véhicule électrique) — filtre glissé dans la fente du bloc de climatisation, au-dessus du pulseur.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut. Unités : mm. Tout est modélisé monté.
// Implantation : derrière la boîte à gants, côté passager (Y négatif, conduite à gauche) ; filtre extrait vers l'arrière.
// Chemin de l'air : air extérieur (dessus) ou air recyclé (face arrière inclinée) choisi par le volet, filtre (de haut en bas),
// turbine du pulseur, volute, évaporateur, sortie vers le chauffage et la répartition (+Y).
// Le bas du bloc est coupé par le plan X = -18 (repère local) et le flanc du logement de filtre est ouvert.
// Formes calculées par outils/filtre_habitacle_ve_formes.py. Repris : filtre de la vue « filtration », pulseur et évaporateur de la vue « climatisation ».
include <common.scad>
include <filtre_habitacle_ve_formes.scad>
include <filtre_habitacle_ve_plaque.scad>
use <filtre_habitacle_formes.scad>
use <climatisation.scad>

FHV_O = [-700, -280, 175];      // axe du pulseur en plan ; le dessous du filtre est à z = 585 dans le repère local
FHV_ZF = 585;
FHV_AERO = [-110, -330, 354];   // pied de l'aérosol, au niveau du bas du bloc
module fhv() translate(FHV_O) children();

// ============================================================ FILTRE (coin ouvert tourné vers +Y, languette vers l'arrière)
module fhv_f() fhv() translate([0, 0, FHV_ZF]) children();
module fhv_filtre_pollen()    fhv_f() mirror([0,1,0]) fha_ec_pollen();
module fhv_filtre_charbon()   fhv_f() mirror([0,1,0]) fha_ec_charbon();
module fhv_filtre_support()   fhv_f() mirror([0,1,0]) fha_ec_support();
module fhv_filtre_cadre()     fhv_f() mirror([0,1,0]) fha_ec_cadre();
module fhv_filtre_languette() fhv_f() mirror([0,1,0]) fha_ec_languette();
module fhv_sens(e) linear_extrude(height=e) {
    translate([-19, -14.5]) polygon([[-1.7,23],[1.7,23],[1.7,13],[5.2,13],[0,6],[-5.2,13],[-1.7,13]]);
    translate([-8, 0]) text("AIR", size=9, font="Liberation Sans:style=Bold", halign="left", valign="center", $fn=16);
}
module fhv_filtre_marquage() fhv_f() {
    translate([-62, 100 - eps, 15]) rotate([90,0,180]) fhv_sens(0.35);         // sur la tranche visible par le flanc ouvert
    translate([-107.5 + eps, 62, 15]) rotate([90,0,-90]) fhv_sens(0.35);      // sur la tranche côté couvercle
}

// ============================================================ COUVERCLE
module fhv_couvercle_marquage() fhv() translate([-137.2, 45, FHV_ZF + 15]) rotate([90,0,-90]) fhv_sens(0.9);

// ============================================================ BLOC : plaque et pavillon au-dessus de la turbine, pulseur, évaporateur
module fhv_plaque(s) fhv() difference() {
    translate([0,0,536.3]) linear_extrude(height=2) difference() { polygon(FHV_PLAQUE); circle(r=71.8, $fn=120); }
    if (s > 0) translate([-218, -300, 500]) cube([200, 600, 60]); else translate([-18, -300, 500]) cube([400, 600, 60]);
}
module fhv_p() fhv() translate([400, 330, 0]) children();
module fhv_e() fhv() translate([0, 204, 38]) rotate(90) translate([273, -28, 0]) children();
module fhv_pulseur_turbine() fhv_p() cl_pulseur_turbine();
module fhv_pulseur_moteur()  fhv_p() cl_pulseur_moteur();
module fhv_pulseur_flasque() fhv_p() cl_pulseur_flasque();
module fhv_pulseur_vis()     fhv_p() cl_pulseur_vis();
module fhv_evap_ailettes()   fhv_e() cl_evaporateur_ailettes();
module fhv_evap_plaques()    fhv_e() cl_evaporateur_plaques();
module fhv_evap_mousses()    fhv_e() cl_evaporateur_mousses();

// ============================================================ AÉROSOL
module fhv_a() fhv() translate(FHV_AERO) rotate(215) children();
module fhv_aerosol_decor() fhv_a() {
    for (z=[14, 158]) translate([0,0,z]) difference() { cylinder(r=26.42, h=3, $fn=96); translate([0,0,-1]) cylinder(r=26.1, h=5, $fn=96); }
    intersection() {
        difference() { cylinder(r=26.42, h=170, $fn=96); translate([0,0,-1]) cylinder(r=26.1, h=172, $fn=96); }
        for (q=[-76]) rotate(q) translate([0,0,86]) rotate([90,0,90]) linear_extrude(height=30) {
            translate([0,42]) for (a=[0:60:300]) rotate(a) { translate([-1,0]) square([2,17]); for (s=[-1,1]) translate([0,9]) rotate(s*50) translate([-0.8,0]) square([1.6,6.5]); }
            translate([1,-20]) rotate(90) { translate([0,6]) text("NETTOYANT", size=8.4, font="Liberation Sans:style=Bold", halign="center", valign="center", $fn=12);
                translate([0,-7]) text("CLIMATISATION", size=7, font="Liberation Sans:style=Bold", halign="center", valign="center", $fn=12); }
        }
    }
}
