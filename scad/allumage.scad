// Thème ALLUMAGE (moteur essence) — 4 cylindres transversal : bougies d'allumage, bobines crayon, faisceau
// de bobines, capteurs de vilebrequin, d'arbre à cames et de cliquetis.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut. Moteur transversal : rangée de cylindres selon Y.
// Origine : plan de joint de culasse (z = 0), au milieu de la rangée de cylindres, sur l'axe des cylindres (x = 0).
// Culasse de contexte en coupe : la moitié arrière (x < 0) est retirée pour montrer les puits de bougies.
// Toutes les pièces sont modélisées en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

ALU_PAS   = 88;                         // entraxe des cylindres
function alu_y(i) = -1.5*ALU_PAS + ALU_PAS*i;
ALU_LY    = 215;                        // demi-longueur culasse / bloc selon Y
ALU_HC    = 105;                        // hauteur de la culasse
ALU_HCC   = 140;                        // dessus du couvre-culasse
ALU_BZ    = 1;                          // pointe de la bougie (électrode de masse)
ALU_SIEGE = ALU_BZ + 23;                 // portée du joint de bougie
ALU_VIL_Z = -200;                       // axe du vilebrequin
ALU_CIB_Y = -224;                       // face de la roue d'impulsions
ALU_CAM_Z = 88;                         // axe du capteur d'arbre à cames

module alu_rangee() for (i=[0:3]) translate([0, alu_y(i), 0]) children();

// ============================================================ BOUGIE D'ALLUMAGE (repère local : pointe en z = 0, vers le haut)
// culot : un seul profil de révolution (filet, gorge, épaulement, sertissage), creux au bec
function alu_dents(r_fond, r_crete, z0, n, pas) =
    [for (i=[0:n-1]) each [[r_fond, z0 + i*pas + 0.05*pas], [r_crete, z0 + i*pas + 0.5*pas]]];
module alu_bougie_culot1() rotate_extrude($fn=30) polygon(concat(
    [[4.4, 4], [6.3, 4]], alu_dents(6.3, 7.0, 4, 15, 1.25),                            // M14 × 1,25, culot 19 mm
    [[6.3, 22.75], [6.3, 25], [9, 25], [9, 30.2], [7.8, 30.2], [7.8, 44], [6.4, 48], [4.4, 48]]));
module alu_bougie_sixpans1() intersection() {                                          // six pans de 16
    translate([0,0,30]) hex(16, 14);
    translate([0,0,30]) union() { cylinder(r=8.95, h=12, $fn=36); translate([0,0,12-eps]) cylinder(r1=8.95, r2=7.6, h=2, $fn=36); }
}
module alu_bougie_isolant1() rotate_extrude($fn=30) polygon(concat(
    [[0,2.3],[1.6,2.3],[4.2,10],[4.2,44],[6.6,46],[6.6,50],[5.5,52]],
    [for (k=[0:8]) each [[5.9, 53.2 + k*2.6], [5.9, 54.2 + k*2.6], [5.4, 55.1 + k*2.6]]],
    [[5.4,77.5],[4.6,80],[0,80]]));
module alu_bougie_electrodes1() {
    translate([0,0,1.9]) cylinder(r=1.25, h=2, $fn=16);                              // électrode centrale
    translate([4.8, -1.3, 0.6]) cube([1.4, 2.6, 3.6]);                               // électrode de masse en L
    translate([-1.6, -1.3, 0]) cube([7.8, 2.6, 1.0]);
    translate([0,0,79.5]) cylinder(r=2, h=3, $fn=20);
    translate([0,0,82]) rotate_extrude($fn=32) polygon([[0,0],[3.8,0],[3.8,1.8],[2.8,2.6],[2.8,3.6],[3.8,4.2],[3.8,5.4],[3,6.2],[0,6.2]]);  // écrou SAE
}
module alu_bougie_joint1() translate([0,0,ALU_SIEGE - ALU_BZ - 1.8]) difference() {
    cylinder(r=9.6, h=1.8, $fn=40); translate([0,0,-1]) cylinder(r=7.05, h=4, $fn=40);
}
module alu_bougies_culots()     alu_rangee() translate([0,0,ALU_BZ]) alu_bougie_culot1();
module alu_bougies_sixpans()    alu_rangee() translate([0,0,ALU_BZ]) alu_bougie_sixpans1();
module alu_bougies_isolants()   alu_rangee() translate([0,0,ALU_BZ]) alu_bougie_isolant1();
module alu_bougies_electrodes() alu_rangee() translate([0,0,ALU_BZ]) alu_bougie_electrodes1();
module alu_bougies_joints()     alu_rangee() translate([0,0,ALU_BZ]) alu_bougie_joint1();

// ============================================================ BOBINE CRAYON
ALU_TETE_Z = 156;    // centre de la tête de bobine
module alu_bobine_capuchon1() rotate_extrude($fn=48) polygon(concat(       // capuchon silicone sur la bougie
    [[6.1,66],[8.6,66],[9.4,68]],
    [for (k=[0:3]) each [[9.4, 72 + k*6], [10.2, 73.5 + k*6], [9.4, 75 + k*6]]],
    [[9.6,96],[10.4,100],[0,100],[0,91],[6.1,91]]));
module alu_bobine_corps1() {
    translate([0,0,98]) cylinder(r1=10, r2=11, h=6, $fn=48);
    translate([0,0,104-eps]) cylinder(r=11, h=40, $fn=48);
    for (a=[0,120,240]) rotate(a) translate([10.4, -1.2, 104]) cube([1.6, 2.4, 36]);   // nervures du crayon
    translate([0,0,ALU_TETE_Z]) rbox([34, 30, 28], 5);
    // oreille de fixation (vers l'avant)
    translate([0,0,ALU_TETE_Z - 14]) linear_extrude(height=6) difference() {
        hull() { translate([10,0]) square([2,22], center=true); translate([32,0]) circle(8, $fn=32); }
        translate([32,0]) circle(3.4, $fn=20);
    }
    // embase de connecteur (côté arrière -X)
    translate([-16, 0, ALU_TETE_Z + 2]) rotate([0,-90,0]) linear_extrude(height=15) difference() {
        rrect(18, 20, 2.5); rrect(14, 16, 1.5);
    }
    translate([-17, 0, ALU_TETE_Z + 2]) rotate([0,-90,0]) linear_extrude(height=4) rrect(18, 20, 2.5);
    for (y=[-4,0,4]) translate([-20.9, y, ALU_TETE_Z + 2]) rotate([0,-90,0]) cylinder(r=0.8, h=8, $fn=8);   // broches (fond de l'embase)
}
module alu_bobine_vis1() translate([32, 0, ALU_TETE_Z - 8]) {
    cylinder(r=7, h=1.2, $fn=32);
    translate([0,0,1.2-eps]) hex(10, 5);
    translate([0,0,-14]) cylinder(r=3, h=14, $fn=16);
}
module alu_bobines_corps()     alu_rangee() alu_bobine_corps1();
module alu_bobines_capuchons() alu_rangee() alu_bobine_capuchon1();
module alu_bobines_vis()       alu_rangee() alu_bobine_vis1();

// ============================================================ FAISCEAU DE BOBINES
ALU_FX = -62;   // axe de la gaine principale
module alu_faisceau_gaine() {
    translate([ALU_FX, -ALU_LY + 10, ALU_TETE_Z + 2]) rotate([-90,0,0]) soufflet(6.5, 6.5, 2*ALU_LY - 10, plis=46, fn=16);   // gaine annelée
    alu_rangee() translate([-50, 0, ALU_TETE_Z + 2]) rotate([0,-90,0]) cylinder(r=4.2, h=-50 - ALU_FX, $fn=16);   // dérivations
    translate([ALU_FX, ALU_LY - 2, ALU_TETE_Z + 2]) rotate([-90,0,0]) cylinder(r=7.5, h=15, $fn=24);                          // passe-fil
}
module alu_faisceau_connecteurs() {
    alu_rangee() translate([0, 0, ALU_TETE_Z + 2]) {
        translate([-37.5, 0, 0]) cube([15, 15.6, 13.6], center=true);                 // fiche engagée dans l'embase
        translate([-41, 0, 0]) rbox([18, 22, 20], 2, 8);                             // corps de fiche
        translate([-39, 0, 11]) cube([10, 8, 3], center=true);                       // verrou
    }
    translate([ALU_FX, ALU_LY + 26, ALU_TETE_Z + 2]) rbox([34, 30, 26], 3, 8);           // connecteur vers le calculateur
    translate([ALU_FX, ALU_LY + 26, ALU_TETE_Z + 16]) cube([20, 18, 4], center=true);
}

// ============================================================ CONTEXTE : bloc, culasse, couvre-culasse
module alu_bloc() {
    difference() {
        union() {
            translate([0,0,-240]) linear_extrude(height=240 - eps) rrect(190, 2*ALU_LY, 15);
            translate([0,0,-240]) linear_extrude(height=10) rrect(206, 2*ALU_LY + 16, 18);          // plan de carter d'huile
            for (y=[-ALU_PAS, ALU_PAS]) translate([-95, y, -120]) cube([8, 6, 200], center=true);   // nervures
            translate([-94, 0, -110]) rotate([0,-90,0]) cylinder(r=19, h=8, $fn=48);              // bossage du capteur de cliquetis
            translate([0, -ALU_LY + eps, ALU_VIL_Z]) rotate([90,0,0]) cylinder(r=20, h=30, $fn=48); // nez de vilebrequin
            translate([-16, -ALU_LY - 25, -102]) cube([46, 26 + eps, 14]);                          // patte du capteur PMH
        }
        translate([0, ALU_CIB_Y - 3, -110]) cylinder(r=7.7, h=40, $fn=32);
        translate([20, ALU_CIB_Y - 3, -110]) cylinder(r=3, h=40, $fn=16);
        translate([-102, 0, -110]) rotate([0,90,0]) cylinder(r=4.2, h=20, $fn=16);
    }
}
module alu_culasse() difference() {
    translate([0, -ALU_LY, 0]) cube([92, 2*ALU_LY, ALU_HC]);
    alu_rangee() {
        translate([0,0,-1]) cylinder(r=7.05, h=ALU_SIEGE + 1, $fn=40);
        translate([0,0,ALU_SIEGE]) cylinder(r=13, h=200, $fn=48);
    }
    translate([40, -ALU_LY - 1, ALU_CAM_Z]) rotate([-90,0,0]) cylinder(r=6.2, h=20, $fn=24);
    translate([40, -ALU_LY + 3, ALU_CAM_Z]) rotate([90,0,0]) rotate_extrude($fn=32) translate([7, 0]) circle(1.3, $fn=10);   // gorge du joint
}
module alu_couvre_culasse() difference() {
    union() {
        translate([0, -ALU_LY + 2, ALU_HC - eps]) cube([86, 2*ALU_LY - 4, 25]);
        translate([0, -ALU_LY + 6, ALU_HC + 25 - eps]) cube([76, 2*ALU_LY - 12, ALU_HCC - ALU_HC - 25]);
        for (y=[-170:40:170]) translate([76, y, ALU_HC + 4]) cube([8, 3, 30]);
    }
    alu_rangee() translate([0,0,ALU_HC - 1]) cylinder(r=13.5, h=60, $fn=48);
    alu_rangee() translate([32,0,ALU_TETE_Z - 24]) cylinder(r=3.1, h=30, $fn=16);             // taraudages des vis de bobine
}
// ============================================================ CAPTEURS
// capteur d'arbre à cames : axial, en bout de culasse (face -Y). Repère local : +Z = sortie (monde -Y), +Y local = haut
module alu_capteur_cames() translate([40, -ALU_LY, ALU_CAM_Z]) rotate([90,0,0]) {
    translate([0,0,-18]) cylinder(r=6, h=18 + eps, $fn=32);                         // tête de lecture
    linear_extrude(height=4) difference() { hull() { circle(11, $fn=40); translate([20,0]) circle(7, $fn=32); } translate([20,0]) circle(3.3, $fn=16); }
    translate([0,0,4-eps]) cylinder(r=10, h=20, $fn=40);
    translate([0, 4, 30]) difference() { cube([16, 22, 14], center=true); translate([0, 3, 0]) cube([12, 22, 10], center=true); }   // embase de connecteur vers le haut
}
module alu_capteur_cames_vis() translate([40, -ALU_LY, ALU_CAM_Z]) rotate([90,0,0]) translate([20,0,4]) { cylinder(r=6, h=1, $fn=24); translate([0,0,1-eps]) hex(10, 5); }
module alu_capteur_cames_joint() translate([40, -ALU_LY, ALU_CAM_Z]) rotate([90,0,0]) translate([0,0,-3]) rotate_extrude($fn=32) translate([7, 0]) circle(1.2, $fn=10);

// capteur PMH : radial, au-dessus de la roue d'impulsions, traverse la patte du bloc
ALU_PMH = [0, ALU_CIB_Y - 3, ALU_VIL_Z + 71];   // pointe : 1 mm d'entrefer au-dessus des dents (r = 70)
module alu_capteur_pmh() translate(ALU_PMH) {
    cylinder(r=7.5, h=41, $fn=32);
    translate([0,0,41]) linear_extrude(height=4) difference() { hull() { circle(10, $fn=40); translate([20,0]) circle(6.5, $fn=32); } translate([20,0]) circle(3.3, $fn=16); }
    translate([0,0,45-eps]) cylinder(r=9.5, h=16, $fn=40);
    translate([-4, 0, 66]) difference() { cube([26, 16, 14], center=true); translate([-4,0,0]) cube([22, 12, 10], center=true); }   // connecteur vers l'arrière
}
module alu_capteur_pmh_vis() translate(ALU_PMH + [20, 0, 45]) { cylinder(r=6, h=1, $fn=24); translate([0,0,1-eps]) hex(10, 5); }

// roue d'impulsions 60-2
module alu_roue_impulsions() translate([0, ALU_CIB_Y, ALU_VIL_Z]) rotate([90,0,0]) {
    linear_extrude(height=6) difference() {
        polygon([for (i=[0:59]) let(a=i*6) each (i < 58)
            ? [[64*cos(a-2.6), 64*sin(a-2.6)], [70*cos(a-1.5), 70*sin(a-1.5)], [70*cos(a+1.5), 70*sin(a+1.5)], [64*cos(a+2.6), 64*sin(a+2.6)]]
            : [[64*cos(a-2.6), 64*sin(a-2.6)], [64*cos(a+2.6), 64*sin(a+2.6)]]]);
        circle(20.05, $fn=48);
        for (k=[0:3]) rotate(k*90 + 45) translate([42,0]) circle(9, $fn=24);
    }
    translate([0,0,-4]) linear_extrude(height=4 + eps) difference() { circle(30, $fn=48); circle(20.05, $fn=48); }
}

// capteur de cliquetis : rondelle piézo sur le bossage arrière du bloc (repère local +Z = -X monde, +X local = haut)
ALU_KS = [-102, 0, -110];
module alu_capteur_cliquetis() translate(ALU_KS) rotate([0,-90,0]) {
    rotate_extrude($fn=48) polygon([[4.3,0],[14.5,0],[15,1],[15,13],[13,16],[4.3,16]]);
    translate([12, -8, 2]) cube([20, 16, 11]);                                       // sortie de câble
    translate([30, 0, 7.5]) rotate([0,90,0]) cylinder(r=4.5, h=34, $fn=20);          // câble
    translate([68, 0, 7.5]) cube([10, 18, 13], center=true);                         // fiche
}
module alu_capteur_cliquetis_vis() translate(ALU_KS) rotate([0,-90,0]) translate([0,0,16]) {
    cylinder(r=8, h=1.5, $fn=32); translate([0,0,1.5-eps]) hex(13, 6);
}

