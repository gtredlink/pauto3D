// Thème ROUES — jante alliage et jante tôle, valves, capteur de pression à valve métallique, visserie, antivol, masses
// d'équilibrage, bague de centrage, enjoliveur, kit anti-crevaison. Pas de pneu : il est dans le thème « pneus ».
// Repère : origine au centre de la roue, dans le plan médian de la jante ; Y = axe de roue, +Y vers l'extérieur ;
// X vers l'avant, Z vers le haut. Unités : mm.
// Jante 16 × 6,5 J, assise de talon à r = 203,2, déport 40 (appui sur le moyeu à y = +40), fixation 5 × 108 comme
// freinage_avant.scad, alésage Ø 72,6 avec bague de centrage vers le moyeu Ø 65,1. Trous à 54 + 72 k degrés (comptés de +X
// vers +Z), valve et capteur à 18 degrés. Le repère de freinage_avant est décalé de 4 mm vers l'extérieur pour l'appui.
// Les formes sont calculées par outils/roues_formes.py et écrites dans roues_formes.scad.
include <common.scad>
include <roues_formes.scad>
use <freinage_avant.scad>

RD_DECAL = 4;                    // appui de roue : y = 36 dans freinage_avant, 40 ici
RD_A_VALVE = 18;

// marquage « 5 » (grammes) gravé en creux sur chaque plot de la barrette (faces tournées vers l'axe)
module rd_masses_adhesives() difference() {
    rdm_m_adhesives();
    for (k=[0:5]) rotate([0, -108 - (k-2.5)*6.5, 0]) translate([0, 17, 172]) rotate([180, 0, 0]) rotate([0, 0, 90]) linear_extrude(height=2)
        text("5", size=7, font="DejaVu Sans:style=Bold", halign="center", valign="center", $fn=12);
}
module rd_moyeu() translate([0, RD_DECAL, 0]) fa_moyeu();
module rd_disque() {
    rdm_x_disque(); rdm_x_ailettes();
    translate([0, 33, 0]) rotate([-90, 0, 0]) difference() {                 // face d'appui du bol, percée comme dans freinage_avant
        rotate_extrude($fn=100) polygon([[33,0],[71,0],[75.6,1.2],[75.9,3.5],[75,5.8],[72.5,7],[33,7]]);
        for (k=[0:4]) at_polar(54, 90+k*72, -1) cylinder(r=7.2, h=9, $fn=28);
        for (a=[126, 270]) at_polar(54, a, -1) { cylinder(r=3.3, h=9, $fn=20); translate([0,0,4.4]) cylinder(r1=3.3, r2=7, h=3.7, $fn=24); }
    }
}
// valve caoutchouc : bouchon commun avec la valve métallique
module rd_valve_bouchon() rdm_k_bouchon();
// fût de la jante tôle, percé du trou de valve (axe incliné de 36,9 degrés vers l'extérieur)
module rd_tole_fut() difference() {
    rdm_j_tole_fut();
    rotate([0, -RD_A_VALVE, 0]) translate([191, 46.5, 0]) rotate([0, 0, 36.87]) rotate([-90, 0, 0]) translate([0, 0, -8]) cylinder(r=5.7, h=16, $fn=48);
}
