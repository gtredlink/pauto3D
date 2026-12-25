// Injection diesel à pompe-injecteur : UN cylindre, culasse coupée. Cotes en mm.
//
// Refait de zéro le 2026-12-16 d'après les figures du programme autodidactique Audi 209 (SSP 209) :
//   fig. 209_86 (p. 7)  : coupe transversale de la culasse -> implantation, inclinaison, culbuteur, came, canaux
//   fig. 209_87 (p. 7)  : vue de face -> étages du corps, gorges, bloc de serrage et sa vis, électrovanne
//   fig. 209_23 (p. 8)  : conception -> coupelle, ressort de piston, 3 joints toriques, joint calorifuge, canaux R et V
//   fig. 209_15 (p. 9)  : entraînement -> came d'injection entre deux cames de soupapes, axe vissé sur les paliers
//   fig. 209_49/50 (p. 20) : pompe tandem en bout d'arbre à cames, raccords, canaux dans la culasse
// Les cotes sont relevées sur les figures (échelle estimée : 0,28 mm par pixel), pas sur une pièce.
//
// Repère : X = travers moteur (arbre à cames à gauche, électrovanne à droite), Y = axe du vilebrequin (pompe tandem en +Y),
// Z vers le haut, origine au nez de l'injecteur (plan de joint de culasse z = 0).
// Non représentés : soupapes, poussoirs, bougie de préchauffage, couvre-culasse (pour ne pas mélanger les commandes).
include <common.scad>

PI_TILT = 19.1;                                  // inclinaison de l'injecteur (fig. 209_86)
PI_U    = [sin(PI_TILT), 0, cos(PI_TILT)];        // axe de l'injecteur, vers le haut
CAM  = [-13.7, 130.5];                           // axe de l'arbre à cames (x, z)
GAL  = [-10.9, 161.3];                           // axe du galet
AXE  = [17.6, 172.5];                            // axe de culbuteurs
R_GAL = 12.3;  R_AXE = 14.8;
Y_PAL = 44;                                      // paliers de part et d'autre du cylindre
Y_FIN = 52;                                      // faces d'extrémité de la tranche de culasse
CAN_V = [45.6, 51];                              // canal d'alimentation dans la culasse (V)
CAN_R = [48.2, 63.6];                            // canal de retour dans la culasse (R)

// repère local de l'injecteur : z = axe (0 au nez), x = côté électrovanne, y = axe moteur
module pi_loc() translate([0, 0, -3]) rotate([0, PI_TILT, 0]) children();
// profil du plan (x, z) extrudé selon Y, centré
module xz(h, y=0) translate([0, y + h/2, 0]) rotate([90, 0, 0]) linear_extrude(height=h) children();
module cyl_y(p, r, y0, y1, fn=48) translate([p[0], y0, p[1]]) rotate([-90, 0, 0]) cylinder(r=r, h=y1-y0, $fn=fn);

// ============================================================ CULASSE (contexte, coupée)
module pi_culasse_2d() difference() {
    polygon([[-77,0],[51,0],[56,38],[106,67],[121,81],[131,127],[122,127],[118,90],[104,72],[62,47],[57,66],[46,81],[16,95],[2,99],[-62,99],[-62,131],[-77,131]]);
    offset(r=4) offset(delta=-4) polygon([[-65,13.5],[-8,13.5],[1,55],[-30,61],[-54,69],[-65,62]]);      // chambres d'eau
    offset(r=3) offset(delta=-3) polygon([[26,20],[40,28],[46,38],[43,43],[34,43]]);
}
// puits étagé de l'injecteur
module pi_puits() pi_loc() {
    translate([0,0,-5]) cylinder(r=3.9, h=30, $fn=32);
    translate([0,0,17.55]) cylinder(r=8.3, h=30, $fn=48);                                                   // épaulement : siège du joint calorifuge
    translate([0,0,42]) cylinder(r1=8.3, r2=11.6, h=9, $fn=48);
    translate([0,0,50.9]) cylinder(r=11.6, h=22, $fn=48);
    translate([0,0,72]) cylinder(r=15.1, h=60, $fn=64);
}
module pi_canaux(d=0) {
    cyl_y(CAN_V, 4.2+d, -Y_FIN-(d>0?1:0), Y_FIN+(d>0?1:0), 28);
    cyl_y(CAN_R, 3.6+d, -Y_FIN-(d>0?1:0), Y_FIN+(d>0?1:0), 28);
    rod([CAN_V[0], 0, CAN_V[1]], d > 0 ? [37.2, 0, 63.4] : [39.6, 0, 60.1], 2+d, 18);                                              // vers le bas du 2e joint
    rod([CAN_R[0], 0, CAN_R[1]], d > 0 ? [41.2, 0, 73.4] : [42.8, 0, 71.1], 2+d, 18);                                              // entre les deux joints du haut
}
module pi_culasse_pleine() difference() {
    xz(2*Y_FIN) pi_culasse_2d();
    pi_puits();
    pi_canaux(0.15);
    pi_loc() translate([0, -22, 60]) cylinder(r=2.9, h=45, $fn=20);                                       // taraudage de la vis du bloc de serrage
}
// quart avant droit, retiré pour montrer l'injecteur (rendu « en verre »)
module pi_coupe(e=0) pi_loc() translate([-17+e, -100, -40]) cube([200, 100-e, 260]);
module pi_paliers() for (y=[-Y_PAL, Y_PAL]) difference() {
    xz(16, y) difference() {
        union() {
            hull() { translate(CAM) circle(24, $fn=64); translate([-42, 98.9]) square([54, 4]); }
            hull() { translate(CAM) circle(18, $fn=64); translate(AXE) circle(18.5, $fn=64); translate([6, 98.9]) square([6, 4]); }
        }
        translate(CAM) circle(13.3, $fn=48);
        translate(AXE) circle(R_AXE+0.1, $fn=56);
        translate([AXE[0]-30, AXE[1]]) square([60, 40]);                                                 // l'axe est posé dans un demi-berceau
    }
    translate([AXE[0], y, 100]) cylinder(r=3.9, h=80, $fn=28);
}
module pi_face_pompe() difference() {                                                                    // face d'appui de la pompe tandem
    xz(7, Y_FIN-3.5) union() { translate(CAM) circle(35, $fn=72); for (a=[100, 180]) hull() { translate(CAM) circle(8); translate(CAM + 41*[cos(a), sin(a)]) circle(8.5, $fn=32); } translate([-42, 98.9]) square([54, 6]); }
    cyl_y(CAM, 13.3, 0, 80);
    cyl_y(AXE, R_AXE+0.6, 0, 80);
    translate([AXE[0], Y_PAL, 100]) cylinder(r=3.9, h=80, $fn=28);
}
module pi_culasse() difference() {
    union() { difference() { pi_culasse_pleine(); pi_coupe(); } pi_paliers(); pi_face_pompe(); }
    for (p=PT_LUG) cyl_y(p, 3.4, Y_FIN-14, Y_FIN+1, 24);                                                  // taraudages des vis de la pompe tandem
}
module pi_culasse_verre() intersection() { pi_culasse_pleine(); pi_coupe(0.05); }

// ============================================================ ARBRE À CAMES (contexte) : came d'injection entre deux cames de soupapes
module pi_arbre_cames() {
    cyl_y(CAM, 13, -Y_FIN-6, Y_FIN+3);
    for (s=[-1,1]) xz(13, s*21) translate(CAM) rotate(s*55-100) hull() { circle(16.5, $fn=64); translate([11, 0]) circle(10, $fn=48); }
}
// flanc rapide d'un côté, flanc doux de l'autre ; galet au repos sur le cercle de base
module pi_came_injection() xz(16) translate(CAM) hull() {
    circle(18.5, $fn=96);
    rotate(195) translate([13, 0]) circle(11.5, $fn=64);
    rotate(235) translate([8, 0]) circle(13.5, $fn=64);
}

// ============================================================ AXE DE CULBUTEURS + VIS
module pi_axe() difference() {
    cyl_y(AXE, R_AXE, -Y_FIN, Y_FIN, 64);
    for (y=[-Y_PAL, Y_PAL]) translate([AXE[0], y, AXE[1]]) { cylinder(r=4.3, h=60, center=true, $fn=24); translate([0,0,R_AXE-2.5]) cylinder(r=8, h=10, $fn=32); }
}
module pi_axe_vis() for (y=[-Y_PAL, Y_PAL]) translate([AXE[0], y, AXE[1]+R_AXE-2.5]) {
    difference() { cylinder(r=6.8, h=8, $fn=36); translate([0,0,3]) hex(6, 8); }
    translate([0,0,-52]) cylinder(r=3.6, h=52+eps, $fn=24);
}

// ============================================================ CULBUTEUR À GALET
module pi_culbuteur() difference() {
    union() {
        xz(22) {
            translate(AXE) circle(20, $fn=72);
            hull() { translate(AXE) circle(16, $fn=64); translate(GAL) circle(10, $fn=40); }
        }
        hull() {                                                                                         // bras vers la vis à rotule
            xz(22) translate(AXE+[0,1]) circle(12, $fn=48);
            pi_loc() translate([0, 0, 172.7]) cylinder(r=9, h=12.6, $fn=40);
        }
    }
    cyl_y(AXE, R_AXE+0.1, -20, 20, 64);
    cyl_y(GAL, R_GAL+1, -7.5, 7.5, 56);                                                                  // chape du galet
    pi_loc() translate([0, 0, 165]) cylinder(r=4.2, h=40, $fn=28);                                       // filetage de la vis à rotule
}
module pi_galet() { difference() { cyl_y(GAL, R_GAL, -7, 7, 64); cyl_y(GAL, 5.1, -8, 8); } cyl_y(GAL, 5, -11.2, 11.2, 36); }

// ============================================================ VIS DE RÉGLAGE À ROTULE + CONTRE-ÉCROU
module pi_vis_rotule() pi_loc() {
    translate([0,0,153.2]) sphere(r=4.2, $fn=32);
    translate([0,0,153.2]) cylinder(r=4.1, h=40, $fn=28);
    translate([0,0,193.1]) cylinder(r1=4.1, r2=3.4, h=1.2, $fn=28);
}
module pi_contre_ecrou() pi_loc() translate([0,0,185.4]) difference() { intersection() { hex(14, 7); cylinder(r1=7.4, r2=9, h=7, $fn=40); } translate([0,0,-1]) cylinder(r=4.2, h=10, $fn=28); }

// ============================================================ INJECTEUR-POMPE
// corps étagé, du nez vers le haut (fig. 209_87) : buse, écrou de buse avec gorge du joint du bas, six-pans, étage à deux gorges, bloc
module pi_corps() pi_loc() {
    rotate_extrude($fn=72) polygon([[0,0],[3.4,3.4],[3.4,19.3],[7.9,19.3],[7.9,24],[6.6,24],[6.6,26.6],[7.9,26.6],[7.9,37.5],[8.6,43.5],[8.6,50],[10.6,52],
                                    [10.6,72],[14.8,72],[14.8,78.8],[13,78.8],[13,82],[14.8,82],[14.8,88.4],[13,88.4],[13,91.6],[14.8,91.6],[14.8,97],[14.8,98.6],[0,98.6]]);
    intersection() { translate([0,0,51]) hex(19.6, 9.5); translate([0,0,51]) cylinder(r1=10.4, r2=11.2, h=9.5, $fn=48); }            // six-pans de l'écrou de buse
    difference() {                                                                                                                  // bloc de pompe, encoche du bloc de serrage
        translate([0, 0, 108]) rbox_v([31, 31, 19.2], 6);
        translate([-9, -30, 103.9]) cube([18, 18.1, 8.8]);
    }
    translate([0,0,117.5]) cylinder(r=8.6, h=13, $fn=48);                                                                           // guide du piston, dans le ressort
    translate([0, 8, 108]) rotate([0, 90, 0]) { cylinder(r=9.4, h=21, $fn=48); }                                                      // embase de l'électrovanne
}
module pi_electrovanne() pi_loc() translate([0, 8, 108]) rotate([0, 90, 0]) {
    translate([0,0,20.5]) intersection() { hex(29, 12.5); cylinder(r1=17.2, r2=15.6, h=12.5, $fn=64); }                              // écrou de l'électrovanne
    translate([0,0,32.5]) cylinder(r=15, h=11.5, $fn=56);
    translate([0,0,43.9]) difference() { cylinder(r=12, h=9.5, $fn=48); translate([0,0,6.5]) cube([19, 10, 9], center=true); }          // embout et logement du connecteur
}
// piston, coupelle et ressort de piston : solidaires de l'injecteur-pompe
module pi_piston() pi_loc() {
    translate([0,0,120]) cylinder(r=4, h=29.2, $fn=32);
    translate([0,0,145]) difference() {
        rotate_extrude($fn=64) polygon([[0,0],[7.2,0],[7.2,16.8],[15,16.8],[15,19],[13.6,21],[0,21]]);
        translate([0,0,8.2]) sphere(r=4.3, $fn=32);
        translate([0,0,8.2]) cylinder(r1=4.3, r2=5, h=14, $fn=32);
    }
}
module pi_ressort() pi_loc() translate([0,0,117.6]) ressort(11.8, 2.6, 6, 44.2);      // du dessus du bloc au dessous de la coupelle

// ============================================================ JOINTS : 2 toriques en haut, 1 en bas, joint calorifuge sous l'écrou de buse
module pi_toriques_haut() pi_loc()
    for (z=[80.4, 90]) translate([0,0,z]) rotate_extrude($fn=64) translate([14.05, 0]) circle(1.05, $fn=16);
module pi_torique_bas() pi_loc()
    translate([0,0,25.3]) rotate_extrude($fn=48) translate([7.43, 0]) circle(0.83, $fn=16);
module pi_calorifuge() pi_loc() translate([0,0,17.6]) difference() { cylinder(r=7.9, h=1.65, $fn=48); translate([0,0,-1]) cylinder(r=3.7, h=5, $fn=36); }

// ============================================================ BLOC DE SERRAGE + VIS DE FIXATION (côté -Y)
module pi_bloc() pi_loc() difference() {
    union() {
        translate([-7.5, -28, 104]) cube([15, 12.2, 19]);
        translate([-7.5, -16, 104]) cube([15, 4, 8.4]);                                                   // talon engagé dans l'encoche du corps
    }
    translate([0, -22, 100]) cylinder(r=3.3, h=30, $fn=28);
}
module pi_bloc_vis() pi_loc() translate([0, -22, 0]) {
    translate([0,0,123]) difference() { cylinder(r=5, h=5.6, $fn=32); translate([0,0,2]) hex(5, 5); }
    translate([0,0,68]) cylinder(r=2.8, h=55+eps, $fn=24);
}

// ============================================================ CONNECTEUR ET FAISCEAU (forme non précisée dans les sources lues)
module pi_connecteur() pi_loc() translate([0, 8, 108]) rotate([0, 90, 0]) { translate([0,0,52]) cube([18, 9.2, 11.8], center=true); translate([0,0,61]) rbox([21, 15, 12], 2.5); }
function pi_l2g(p) = [p[0]*cos(PI_TILT)+p[2]*sin(PI_TILT), p[1], -p[0]*sin(PI_TILT)+p[2]*cos(PI_TILT)-3];
module pi_fils() for (d=[-3, 3]) pipe([pi_l2g([66, 8+d, 108]), pi_l2g([71, 8+d, 110]), pi_l2g([74, 9+d, 116]), pi_l2g([74, 11+d, 124]), pi_l2g([72, 18+d, 134]), pi_l2g([70, 40+d, 138])], 1.5, 14);

// ============================================================ POMPE TANDEM (+Y) : pompe à vide côté culasse, pompe à carburant derrière
PT_BR = 180 + 50.5;                                // direction du bras vers les canaux
PT_LUG = [[CAM[0]+41*cos(100), CAM[1]+41*sin(100)], [CAM[0]-41, CAM[1]], [-28, 88], [26, 84]];
module pi_pompe_2d(r, rb) { translate(CAM) circle(r, $fn=72); hull() { translate(CAM) circle(r*0.55, $fn=48); translate([47, 57]) circle(rb, $fn=40); } }
module pi_pompe_corps() difference() {
    union() {
        xz(12, Y_FIN+6) union() { offset(r=3) offset(delta=-3) pi_pompe_2d(34, 14); for (p=PT_LUG) hull() { translate(p) circle(8, $fn=32); translate(CAM + 0.45*(p-CAM)) circle(8, $fn=32); } }
        xz(12, Y_FIN+18-eps) pi_pompe_2d(32, 13);
        xz(18, Y_FIN+33-2*eps) union() { translate(CAM) circle(25, $fn=64); hull() { translate(CAM) circle(12); translate([6, 106]) circle(11, $fn=36); } }                        // pompe à carburant
        cyl_y(CAM, 15, Y_FIN+41.9, Y_FIN+44.5);
        cyl_y([40, 66], 5.5, Y_FIN+23, Y_FIN+31, 28);                                                                         // raccord de contrôle pour manomètre
    }
    for (p=PT_LUG) { cyl_y(p, 3.5, 0, Y_FIN+60, 24); cyl_y(p, 8.4, Y_FIN+12, Y_FIN+60, 36); }               // passage et logement de tête
    cyl_y(CAN_V, 4.2, 0, Y_FIN+9, 28);  cyl_y(CAN_R, 3.6, 0, Y_FIN+9, 28);                                                     // prises des deux canaux
    cyl_y(CAM, 13.4, 0, Y_FIN+4);                                                                                           // logement du bout d'arbre à cames
}
module pi_raccord(p, d) translate(p) rotate([0, atan2(d[0], d[1]), 0]) { cylinder(r=6, h=7, $fn=32); cylinder(r=4, h=26, $fn=28); for (z=[11, 16, 21]) translate([0,0,z]) cylinder(r1=5.2, r2=4, h=4, $fn=28); }
module pi_pompe_raccords() { pi_raccord([CAM[0]+20, Y_FIN+33, CAM[1]+13], [0.87, 0.5]); pi_raccord([54, Y_FIN+14, 48], [0.63, -0.78]); }
module pi_pompe_vis() for (p=PT_LUG) translate([p[0], Y_FIN+12, p[1]]) rotate([-90, 0, 0]) { cylinder(r=6.8, h=1.2, $fn=28); translate([0,0,1.2-eps]) hex(10, 6); translate([0,0,-24]) cylinder(r=3.2, h=24+eps, $fn=20); }
