// Véhicule électrique factice de la page d'accueil (option de motorisation) : même berline générique que
// vehicule.scad (caisse, vitrage, roues, habitacle repris), groupe motopropulseur électrique :
// pack de batterie sous le plancher, essieu électrique avant (moteur, réducteur, onduleur), chargeur embarqué
// et prise de recharge, câbles haute tension orange. Pas d'échappement, de réservoir ni de distribution.
// Repère de common.scad : X vers l'avant, Y vers la gauche, Z vers le haut, origine au sol sous l'essieu avant.
include <vehicule.scad>


// ---------------------------------------------------------------- batterie haute tension
module ev_batterie_pack() {                                                                         // bac en aluminium et longerons
    translate([-1430, 0, 178]) rbox([1700, 1330, 34], 12);
    for (s=[-1, 1]) translate([-1430, s*655, 205]) rbox([1700, 46, 84], 12);
    for (x=[-2270, -590]) translate([x, 0, 205]) rbox([46, 1330, 84], 12);
    for (x=[-2150:240:-700], s=[-1, 1]) translate([x, s*690, 190]) rcyl(20, 24, 5, 20);           // fixations au plancher
    translate([-1430, 0, 200]) cube([1650, 14, 60], center=true);
}
module ev_batterie_modules() {
    for (i=[0:6], s=[-1, 1]) translate([-2142 + i*237, s*322, 214]) { rbox([214, 590, 50], 8); repete(11, [0, 52, 0]) translate([0, 0, 24]) rbox([196, 7, 7], 2); }   // modules de cellules
}
module ev_batterie_boitier() { translate([-640, 0, 262]) rbox([190, 420, 60], 14); translate([-2190, 0, 262]) rbox([110, 90, 44], 10); }   // contacteurs et fusibles, sectionneur
module ev_cables_ht() {                                                                             // câbles orange pack -> onduleur, pack -> chargeur
    for (s=[-1, 1]) pipe([[-560, s*50, 262], [-330, s*50, 262], [-60, s*50, 330], [30, s*50, 520], [70, s*50, 560]], 12, 14);
    for (k=[0:2]) pipe([[330, -170 + k*60, 520], [380, -170 + k*60, 470], [340, -170 + k*60, 420]], 11, 14);      // trois phases onduleur -> moteur
    pipe([[-2210, -120, 262], [-2330, -260, 330], [-2560, -330, 420], [-2760, -330, 505]], 11, 14);
}

// ---------------------------------------------------------------- traction électrique (essieu avant)
module ev_moteur() {
    selon_y([250, 90, 330]) { rcyl(122, 310, 14, fn_mid); for (z=[40:30:270]) translate([0, 0, z]) cylinder(r=130, h=12, $fn=56); translate([0, 0, 300]) rcyl(80, 26, 8, 40); }    // moteur synchrone à ailettes
    hull() { translate([250, 200, 330]) rotate([90, 0, 0]) rcyl(128, 90, 20, 40); translate([110, 200, 316]) rotate([90, 0, 0]) rcyl(108, 90, 20, 40); }     // réducteur et différentiel
    for (a=[0:45:315]) translate([250, 206, 330]) rotate([90, 0, 0]) rotate(a) translate([112, 0, 0]) cylinder(r=9, h=100, $fn=14);
}
module ev_transmission() {                                                                         // arbres de transmission (sans boîte de vitesses)
    rod([110, 190, 316], [0, 700, WR], 15); rod([110, 110, 316], [0, -700, WR], 15);
}
module ev_transmission_soufflets() for (y=[1, -1]) {
    between([0, y*690, WR], [26, y*560, WR]) soufflet(44, 20, 100, 5);
    between([110, y > 0 ? 200 : 100, WR], [90, y > 0 ? 300 : 0, WR]) soufflet(42, 20, 92, 5);
}
module ev_filtre_habitacle() {                                                                     // filtre d'habitacle plissé, côté passager, à l'entrée d'air du tablier
    translate([-590, -330, 790]) { difference() { rbox([44, 250, 210], 6); rbox([60, 222, 182], 4); } repete(17, [0, 13, 0]) rotate(22) cube([34, 3, 184], center=true); }
}
module ev_onduleur() {
    translate([230, -60, 590]) { rbox([330, 420, 110], 22); translate([0, 0, 58]) rbox([300, 390, 14], 6); translate([0, 0, 66]) ailettes([250, 330, 12], 12, 8);
        for (x=[-150, 150], y=[-195, 0, 195]) translate([x, y, 40]) cylinder(r=10, h=26, $fn=16); }                              // onduleur de traction
    translate([300, 330, 600]) { rbox([230, 220, 90], 16); translate([0, 0, 46]) ailettes([190, 190, 14], 9, 7); }          // convertisseur DC/DC 12 V
    for (y=[-250, 120]) hull() { translate([230, y-10, 530]) rbox([60, 20, 20], 6); translate([240, y-10, 440]) rbox([80, 20, 20], 6); }        // supports
}
module ev_gestion_thermique() zone_refroidissement();
module ev_gestion_thermique_plastique() {
    zone_refroidissement_plastique_ev();
    translate([500, -500, 480]) rotate([0, 90, 0]) { rcyl(46, 90, 10); translate([0, 0, 88]) rcyl(30, 40, 6, 28); }          // pompe à eau électrique
    translate([-470, -400, 380]) repete(8, [16, 0, 0]) rbox([12, 130, 150], 3);                 // refroidisseur de batterie (plaques)
    pipe([[690, -338, 270], [600, -440, 380], [510, -500, 440]], 13, 16); pipe([[500, -500, 500], [200, -540, 420], [-400, -430, 400]], 13, 16);
}
module zone_refroidissement_plastique_ev() intersection() { zone_refroidissement_plastique(); union() { translate([560, -370, 200]) cube([300, 740, 460]); translate([180, -720, 600]) cube([240, 240, 300]); } }

// ---------------------------------------------------------------- recharge
module ev_recharge() {                                                                              // prise combinée CCS derrière la trappe (aile arrière gauche), chargeur embarqué
    translate([-3033, 838, 805]) rotate([-90, 0, 0]) {
        linear_extrude(height=20) difference() { offset(r=10) union() { translate([0, -22]) circle(38, $fn=40); translate([-34, 26]) square([68, 34]); }
            for (p=[[0, -22], [-16, -12], [16, -12], [-9, -36], [9, -36]]) translate(p) circle(6.5, $fn=16); for (s=[-1, 1]) translate([s*18, 44]) circle(12, $fn=20); }
        translate([0, 0, -50]) hull() { translate([0, -22, 0]) cylinder(r=40, h=50, $fn=32); translate([-34, 26, 0]) cube([68, 34, 50]); }
    }
    translate([-2900, -300, 520]) { rbox([330, 300, 90], 18); translate([0, 0, 48]) ailettes([280, 260, 16], 12, 8); }
}
module ev_recharge_cables() pipe([[-3033, 790, 800], [-2990, 700, 690], [-2960, 300, 540], [-2920, -150, 525]], 13, 14);                  // faisceau de la prise

// ---------------------------------------------------------------- batterie 12 V (rubrique démarrage et charge)
module ev_batterie_12v() batterie_12v([540, 455, 690]);
module ev_batterie_12v_cosses() cosses_12v([540, 455, 690]);
