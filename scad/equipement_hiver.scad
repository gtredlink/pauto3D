// Thème CHAÎNES ET ÉQUIPEMENTS D'HIVER — roue 205/55 R16 équipée d'une chaîne à neige métallique à câble intérieur.
// Repère des vues « pneus » et « roues » : origine au centre de la roue ; Y = axe de roue, +Y vers l'extérieur ; X vers l'avant, Z vers le haut (mm).
// La vue se regarde depuis +Y. Montée : la roue chaînée seule. Éclatée : la chaîne se défait dans l'ordre de la dépose (tendeur, chaîne de
// tension, crochet extérieur, fermeture du câble au sommet, puis le filet rabattu devant et derrière la roue) ; à côté, les autres équipements.
// Maillages calculés par outils/equipement_hiver_formes.py ; le grattoir et la raclette sont dessinés ici.
include <common.scad>
include <equipement_hiver_formes.scad>

EH_SOL = -720;          // pied des accessoires

// ---------- grattoir à givre : manche creux, collerette, lame biseautée et dents brise-glace
module eh_grattoir_pos() translate([130, 0, EH_SOL]) children();
module eh_grattoir_manche() eh_grattoir_pos() difference() {
    union() {
        rotate_extrude($fn=48) polygon([[0,0],[11,0],[13.5,2.5],[14,14],[13,40],[12.4,75],[13,110],[14.5,128],[13,140],[9,150],[0,150]]);
        hull() { translate([0,0,132]) rbox([26,18,14], 4); translate([0,0,186]) rbox([70,9,12], 3.5); }
    }
    for (z=[24:12:114]) translate([0,0,z]) rotate_extrude($fn=32) translate([15.2,0]) circle(2.6, $fn=8);
    translate([0,-20,12]) rotate([-90,0,0]) cylinder(r=4.2, h=40, $fn=28);
}
module eh_grattoir_lame() eh_grattoir_pos() difference() {
    hull() { translate([0,0,188]) rbox([84,7,10], 2.5); translate([0,1.6,250]) cube([100,1.2,.8], center=true); }
    for (x=[-32:8:32]) translate([x,-8,199]) rotate([-90,0,0]) hull() { translate([0,-3,0]) cylinder(r=1.3, h=20, $fn=14); translate([0,-18,0]) cylinder(r=1.3, h=20, $fn=14); }
}
// ---------- raclette à vitre : manche, monture et lame de caoutchouc
module eh_raclette_pos() translate([318, 0, EH_SOL]) children();
module eh_raclette_manche() eh_raclette_pos() {
    rotate_extrude($fn=48) polygon([[0,0],[10,0],[12.5,2.5],[13,20],[11,60],[11.5,105],[13,120],[9,132],[0,132]]);
    hull() { translate([0,0,126]) rbox([22,17,14], 4); translate([0,0,188]) rbox([128,12,12], 4); }
}
module eh_raclette_bagues() eh_raclette_pos() for (z=[34:10:94]) translate([0,0,z]) rotate_extrude($fn=32) translate([11.6,0]) circle(2, $fn=8);
module eh_raclette_monture() eh_raclette_pos() translate([0,0,199]) rbox([152,9,12], 2.5);
module eh_raclette_lame() eh_raclette_pos() hull() { translate([0,0,206]) cube([150,5,3], center=true); translate([0,0,228]) cube([150,1.4,1], center=true); }
