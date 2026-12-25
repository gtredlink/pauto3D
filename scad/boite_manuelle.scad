// Thème BOÎTE DE VITESSES MANUELLE : transversale, traction, deux arbres, 5 rapports synchronisés et marche arrière par pignon baladeur.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut. Tous les arbres sont parallèles à Y, moteur vers -Y.
// Face du moteur à y = -96 ; la vue embrayage se raccorde par bma_embrayage() (son axe X devient +Y, décalage 90).
// Du moteur vers le bout de boîte : couple 4, synchroniseur 3/4, couple 3, couple 2, synchroniseur 1/2 et marche arrière, couple 1, roulements, couple 5, synchroniseur 5.
// Pignons fous : 3, 4 et 5 sur l'arbre primaire ; 1 et 2 sur l'arbre secondaire. Marche arrière : denture droite sur le baladeur 1/2.
// Teintes : orange = tourne avec l'arbre primaire, vert = lié aux roues, gris acier = pignon fou, bleu = baladeur, bronze = bague.
// Pièces en position montée, boîte au point mort ; l'éclaté est fait par le visualiseur.
include <hybride_commun.scad>
use <hybride_boite_integree.scad>
use <embrayage.scad>
use <huiles_fluides_formes.scad>

// ---------------------------------------------------------------- dents [primaire, secondaire], module apparent, y de départ, largeur
BMA_A = 72;                                                                  // entraxe primaire / secondaire
BMA_G = [[14, 46, 2.4, 263, 16], [22, 42, 2.25, 204, 15], [31, 41, 2, 185, 15], [37, 35, 2, 126, 15], [41, 31, 2, 306, 14]];
BMA_R = [14, 21, 41, 2.4];                                                   // marche arrière : primaire, inverseur, couronne du baladeur, module
BMA_P = [17, 65, 3];                                                         // attaque, couronne de différentiel, module
function bma_rap(i) = BMA_G[i][1]/BMA_G[i][0];
for (i=[0:4]) assert(abs(BMA_G[i][2]*(BMA_G[i][0] + BMA_G[i][1])/2 - BMA_A) < 1e-9, "entraxe différent");
for (i=[0:3]) assert(bma_rap(i) > bma_rap(i + 1), "rapports non décroissants");
BMA_ETAT = [0, 0, 0, 0];                                                     // baladeurs 1/2, 3/4, 5 (-1, 0, 1) et inverseur (0, 1)
assert([for (e=BMA_ETAT) abs(e)]*[1, 1, 1, 1] <= 1, "un seul rapport engagé à la fois");
BMA_C = 8.5;                                                                 // course d'un baladeur
BMA_YS = [241, 163, 342];                                                    // plans médians des synchroniseurs 1/2, 3/4, 5
// ---------------------------------------------------------------- axes [x, z]
BMA_1 = [0, 300];
BMA_2 = BMA_1 + BMA_A*[cos(225), sin(225)];
BMA_AD = BMA_P[2]*(BMA_P[0] + BMA_P[1])/2;
BMA_4 = BMA_2 + BMA_AD*[cos(235), sin(235)];
BMA_D1 = BMA_R[3]*(BMA_R[0] + BMA_R[1])/2; BMA_D2 = BMA_R[3]*(BMA_R[1] + BMA_R[2])/2;
BMA_TI = 225 - acos((BMA_D1*BMA_D1 + BMA_A*BMA_A - BMA_D2*BMA_D2)/(2*BMA_D1*BMA_A));
BMA_I = BMA_1 + BMA_D1*[cos(BMA_TI), sin(BMA_TI)];                           // inverseur
assert(abs(norm(BMA_I - BMA_2) - BMA_D2) < 1e-6, "l'inverseur n'engrène pas avec les deux arbres");
assert(BMA_R[3]*(BMA_R[0] + BMA_R[2])/2 + 1.9*BMA_R[3] < BMA_A, "les deux dentures de marche arrière se touchent sans l'inverseur");
assert(pow(-1, 2) == -pow(-1, 3), "sens");                                   // deux engrènements en marche avant, trois en marche arrière
BMA_LX = 62; BMA_LZ = [262, 290, 318, 346];                                  // axes de fourchettes 1/2, 3/4, 5, marche arrière
echo(axes=[BMA_2, BMA_4, BMA_I], rapports=[for (i=[0:4]) bma_rap(i)], arriere=BMA_R[2]/BMA_R[0], pont=BMA_P[1]/BMA_P[0]);
BMA_PH = [for (g=BMA_G) hyc_phase(g[0], 0, hyc_dir(BMA_1, BMA_2), g[1])];
BMA_PI = hyc_phase(BMA_R[0], 0, hyc_dir(BMA_1, BMA_I), BMA_R[1]);
BMA_PR = hyc_phase(BMA_R[1], BMA_PI, hyc_dir(BMA_I, BMA_2), BMA_R[2]);
BMA_PD = hyc_phase(BMA_P[0], 0, hyc_dir(BMA_2, BMA_4), BMA_P[1]);
module bma_1(y=0) hyc_y(BMA_1, y) children();  module bma_2(y=0) hyc_y(BMA_2, y) children();
module bma_4(y=0) hyc_y(BMA_4, y) children();  module bma_i(y=0) hyc_y(BMA_I, y) children();
module bma_roue(z, m, w, bore, ph, s) hyc_roue(z, m, w, bore, ph, hyc_torsion(z, m, w, s));
module bma_prim(i, bore) translate([0, 0, BMA_G[i][3]]) bma_roue(BMA_G[i][0], BMA_G[i][2], BMA_G[i][4], bore, 0, 1);
module bma_sec(i, bore) translate([0, 0, BMA_G[i][3]]) bma_roue(BMA_G[i][1], BMA_G[i][2], BMA_G[i][4], bore, BMA_PH[i], -1);

// ================================================================ SYNCHRONISEUR : axe +Z local, plan médian à z = 0, un pignon fou de chaque côté (face à 22 mm)
BMA_ND = 42;                                                                 // dents de crabotage
function bma_cone(z) = 27.6 + (z - 10.6)*tan(7);                             // cône du pignon, 7 degrés
module bma_cr(ri, ro, l, d=0) { circle(ri, $fn=84); for (k=[0:BMA_ND-1]) rotate(k*360/BMA_ND + d) translate([(ri - 1 + ro)/2, 0]) square([ro - ri + 1, l], center=true); }
module bma_moyeu(rb) difference() {
    union() { translate([0, 0, -10]) linear_extrude(height=20, convexity=8) difference() { bma_cr(31.3, 33.1, 2.2); circle(27.4, $fn=72); }
        translate([0, 0, -4]) mel_bague(rb, 27.8, 8); translate([0, 0, -10.3]) mel_bague(rb, rb + 5, 20.6); }
    for (k=[0:2]) rotate(k*120 - 90) translate([31, 0, 0]) cube([12, 10, 30], center=true); }
module bma_clavettes() { for (k=[0:2]) rotate(k*120 - 90) { translate([26.7, -4.5, -8]) cube([4.4, 9, 16]); translate([31, -4.5, 0]) rotate([-90, 0, 0]) linear_extrude(height=9) polygon([[0, -2.2], [1.3, -1], [1.3, 1], [0, 2.2]]); }
    for (s=[-1, 1]) translate([0, 0, s*6.2]) mel_tore(26, 0.75); }           // trois clavettes et deux ressorts circulaires
module bma_alesage() { translate([0, 0, -20]) linear_extrude(height=40, convexity=8) bma_cr(31.5, 33.3, 2.6); hyc_revolution([[0, -2.6], [31.4, -2.6], [32.6, -1.3], [32.6, 1.3], [31.4, 2.6], [0, 2.6]], 72); }
module bma_baladeur() difference() { hyc_revolution([[30, -12], [42.4, -12], [43, -11.4], [43, -4], [38, -4], [38, 4], [43, 4], [43, 11.4], [42.4, 12], [30, 12]], 72); bma_alesage(); }
module bma_baladeur_ar() difference() { union() { hyc_revolution([[30, -12], [44, -12], [44, -2], [46, -2], [46, 3], [40, 3], [40, 8.6], [46, 8.6], [46, 12], [30, 12]], 72);
        translate([0, 0, -12]) hyc_roue(BMA_R[2], BMA_R[3], 10, 43, BMA_PR, 0); } bma_alesage(); }
module bma_bague(s, d=0) mirror([0, 0, s < 0 ? 1 : 0]) difference() { union() { translate([0, 0, 10.4]) cylinder(r=30.2, h=5.8, $fn=72); translate([0, 0, 13.4]) linear_extrude(height=2.8, convexity=8) bma_cr(30, 33.1, 2.2, d);
        for (k=[0:2]) rotate(k*120 - 90 + d) translate([27.9, -4, 8.4]) cube([2.2, 8, 2.2]); }
    hyc_revolution([[0, 10.3], [bma_cone(10.3) + 0.08, 10.3], [bma_cone(16.3) + 0.08, 16.3], [0, 16.3]], 72); }
module bma_crabots(rb) difference() { union() { hyc_revolution([[rb, 10.6], [bma_cone(10.6), 10.6], [bma_cone(17.2), 17.2], [28.2, 17.2], [28.2, 22.05], [rb, 22.05]], 72); translate([0, 0, 17.2]) linear_extrude(height=3.6, convexity=8) bma_cr(30, 33.1, 2.2); }
    translate([0, 0, 9]) cylinder(r=rb, h=20, $fn=48); }
module bma_aiguilles(r0, r1, w) { rm = (r0 + r1)/2; d = (r1 - r0)/2; n = floor(PI*rm/d/1.5); for (z=[0, w - 1.6]) translate([0, 0, z]) mel_bague(r0 + 0.5, r1 - 0.5, 1.6);
    for (k=[0:n-1]) rotate(360*k/n) translate([rm, 0, 1.5]) cylinder(r=d - 0.06, h=w - 3, $fn=6); }
module bma_circlip(r, e=1.6) linear_extrude(height=e) difference() { circle(r + 4, $fn=48); circle(r, $fn=48); translate([0, r + 2]) square([r*0.8, 8], center=true); }

// ================================================================ ARBRE PRIMAIRE (orange) : pignons 1, 2 et marche arrière taillés dans l'arbre
module bma_primaire() bma_1() {
    hyc_revolution([[0, -96], [7.4, -96], [8.4, -95], [8.4, -66], [10.6, -62], [10.6, -46], [0, -46]], 40);
    translate([0, 0, -46.1]) hyc_cannelures(13.2, 44, 22);
    hyc_revolution([[0, -2.2], [11, -2.2], [11, 30], [13.5, 34], [13.5, 283], [12.5, 283.5], [12.5, 303], [12, 303.5], [12, 355], [11, 356], [0, 356]], 48);
    bma_prim(0, 12); bma_prim(1, 12); translate([0, 0, 227]) hyc_roue(BMA_R[0], BMA_R[3], 13, 12, 0, 0); }
module bma_fou_p(i) bma_1() { bma_prim(i, 17); translate([0, 0, i == 4 ? BMA_YS[2] : BMA_YS[1]]) mirror([0, 0, i == 2 ? 0 : 1]) bma_crabots(17); }
module bma_aig_p(i) bma_1(i == 2 ? 175 : i == 3 ? 128 : 308) bma_aiguilles(i == 4 ? 12 : 13.5, 17, 22);
module bma_circlip_5() bma_1(352.6) bma_circlip(12.05);

// ================================================================ ARBRE SECONDAIRE (vert) : pignon d'attaque taillé dans l'arbre
module bma_secondaire() bma_2() { hyc_revolution([[0, 70], [13, 70], [14, 71], [14, 94], [17, 94], [17, 124], [15.4, 124], [15.4, 142], [17, 142], [17, 183], [15.4, 183], [15.4, 201], [17, 201], [17, 283], [15, 283.5], [15, 303], [14, 303.5], [14, 320], [12, 320], [12, 332], [0, 332]], 48);
    translate([0, 0, 94]) bma_roue(BMA_P[0], BMA_P[2], 28, 16, 0, -1); for (y=[124, 183]) translate([0, 0, y]) hyc_cannelures(17.2, 18, 26); }
module bma_fixe_s(i) bma_2() difference() { union() { bma_sec(i, i == 4 ? 14.05 : 17.05); }
    for (z=[-1, BMA_G[i][4] - 3]) translate([0, 0, BMA_G[i][3] + z]) mel_bague(22, BMA_G[i][1]*BMA_G[i][2]/2 - 6, 4); }      // voile allégé
module bma_fou_s(i) bma_2() { difference() { bma_sec(i, 21); translate([0, 0, i == 0 ? 276 : 203]) mel_bague(26, i == 0 ? 47 : 38, 4); } translate([0, 0, BMA_YS[0]]) mirror([0, 0, i == 0 ? 0 : 1]) bma_crabots(21); }
module bma_aig_s(i) bma_2(i == 0 ? 254 : 206) bma_aiguilles(17, 21, 22);
module bma_ecrou() bma_2(320.2) difference() { union() { cylinder(r=21, h=3, $fn=48); hex(32, 11); } translate([0, 0, -1]) cylinder(r=12.05, h=20, $fn=36); }

// ================================================================ SYNCHRONISEURS : j = 0 (1/2, secondaire), 1 (3/4, primaire), 2 (5, primaire)
module bma_sy(j, d=0) hyc_y(j == 0 ? BMA_2 : BMA_1, BMA_YS[j] + d) children();
module bma_sy_moyeu(j) bma_sy(j) bma_moyeu(j == 0 ? 17.05 : j == 1 ? 13.55 : 12.05);
module bma_sy_clavettes(j) bma_sy(j) bma_clavettes();
module bma_sy_baladeur(j) bma_sy(j, BMA_ETAT[j]*BMA_C) { if (j == 0) bma_baladeur_ar(); else bma_baladeur(); }
module bma_sy_bague(j, s) bma_sy(j) bma_bague(s);

// ================================================================ MARCHE ARRIÈRE : pignon baladeur sur son axe, rangé entre les couples 1 et 2 (engagé : 20,5 mm vers le moteur)
BMA_YI = 249.5 - 20.5*BMA_ETAT[3];
module bma_inverseur() bma_i(BMA_YI) { hyc_roue(BMA_R[1], BMA_R[3], 10, 8.05, BMA_PI, 0); translate([0, 0, 9.95]) hyc_revolution([[8.05, 0], [14, 0], [14, 3], [11, 3], [11, 8], [14, 8], [14, 11], [8.05, 11]], 48); }
module bma_inv_axe() bma_i(222) { cylinder(r=8, h=68, $fn=36); }

// ================================================================ FOURCHETTES ET AXES
module bma_p(y0, h) mel_xze(y0, h) children();
module bma_secteur(c, r0, r1, a0, a1) translate(c) arc2d(r0, r1, a0, a1, 32);
BMA_L = [for (z=BMA_LZ) [BMA_LX, z]];
BMA_LY = [[150, 292], [140, 292], [180, 352], [185, 292]];                    // étendue de chaque axe
module bma_axe(j) hyc_y(BMA_L[j], BMA_LY[j][0]) difference() { cylinder(r=7, h=BMA_LY[j][1] - BMA_LY[j][0], $fn=32); for (d=[-8.5, 0, 8.5]) translate([0, 0, 12 + d]) mel_bague(6, 9, 2.4); }     // crans de verrouillage
module bma_bras(c, a0, a1, r0, r1, p, l) { bma_secteur(c, r0, r1, a0, a1); difference() { hull() { translate(p) circle(l, $fn=30); for (a=[-26, 26]) translate(c + (r1 - 3.2)*[cos(atan2(p[1]-c[1], p[0]-c[0]) + a), sin(atan2(p[1]-c[1], p[0]-c[0]) + a)]) circle(3, $fn=16); } translate(c) circle(r0, $fn=72); } }
module bma_fourche(j) difference() { union() {
        if (j == 0) bma_p(BMA_YS[0] + 3.2, 5.2) bma_bras(BMA_2, -110, 35, 40.4, 50, BMA_L[0], 10);
        if (j == 1) bma_p(BMA_YS[1] - 3.8, 7.6) bma_bras(BMA_1, -100, 82, 38.4, 48.5, BMA_L[1], 10);
        if (j == 2) bma_p(BMA_YS[2] - 3.8, 7.6) bma_bras(BMA_1, -76, 106, 38.4, 48.5, BMA_L[2], 10);
        if (j == 3) bma_p(BMA_YI + 13.3, 4.4) difference() { union() { bma_secteur(BMA_I, 11.4, 15.5, -62, 100); hull() { translate(BMA_L[3]) circle(8, $fn=24); translate(BMA_I + [13.4, 5]) circle(5, $fn=20); } } translate(BMA_I) circle(11.4, $fn=40); }
        hyc_y(BMA_L[j], [236, 151, 332, BMA_YI + 5][j]) cylinder(r=11, h=[22, 24, 20, 22][j], $fn=32); }
    hyc_y(BMA_L[j], 0) cylinder(r=7.05, h=400, $fn=32); }
BMA_YT = 205; BMA_XT = 91; BMA_LD = [278, 290, 302, 314];                     // tour de commande ; hauteur de chaque crabot
module bma_b(x0, x1, y0, y1, z0, z1) translate([x0, y0, z0]) cube([x1 - x0, y1 - y0, z1 - z0]);
module bma_crabot(j) difference() { union() { hyc_y(BMA_L[j], BMA_YT - 10) cylinder(r=9, h=20, $fn=32);
        bma_b(j == 1 ? 66 : j == 3 ? 72.5 : 70.4, 79.2, BMA_YT - 10, BMA_YT + 10, BMA_LD[j] - 5, BMA_LD[j] + 5);
        if (j == 0) bma_b(66, 71.5, BMA_YT - 10, BMA_YT + 10, 262, 280); if (j == 2) bma_b(66, 71.5, BMA_YT - 10, BMA_YT + 10, 300, 318);
        if (j == 3) { bma_b(66, 80, BMA_YT - 10, BMA_YT + 10, 340, 352); bma_b(72.5, 80, BMA_YT - 10, BMA_YT + 10, 316, 341); } }
    hyc_y(BMA_L[j], 0) cylinder(r=7.05, h=400, $fn=32); bma_b(74.5, 90, BMA_YT - 4.3, BMA_YT + 4.3, BMA_LD[j] - 6, BMA_LD[j] + 6); }

// ================================================================ COMMANDE : tour, arbre et doigt, levier de passage, renvoi de sélection, câbles
module bma_t(z=0) translate([BMA_XT, BMA_YT, z]) children();
module bma_tour() difference() { union() { translate([BMA_XT, BMA_YT + 9, 370]) linear_extrude(height=7) rrect(56, 82, 9); bma_t(376.9) cylinder(r1=19, r2=15, h=21, $fn=48);
        bma_t(385) rotate([0, 90, 215]) { cylinder(r=6, h=26, $fn=24); translate([0, 0, 25.9]) hex(12, 7); }                                                   // bille de verrouillage
        for (x=[-9, 6]) translate([BMA_XT + x, 233, 376.9]) { cube([3, 14, 20]); translate([0, 7, 27]) rotate([0, 90, 0]) cylinder(r=7, h=3, $fn=28); translate([0, 0, 18]) cube([3, 14, 9]); }
        translate([BMA_XT, 246, 370]) linear_extrude(height=4) translate([0, 0]) polygon([[-26, 0], [58, 30], [58, 44], [-10, 44], [-26, 6]]);
        translate([BMA_XT - 10, 286, 370]) cube([68, 4, 92]); }
    bma_t(360) cylinder(r=7.1, h=50, $fn=32); for (p=[[-22, -26], [22, -26], [-22, 44], [22, 44]]) translate([BMA_XT + p[0], BMA_YT + p[1], 365]) cylinder(r=3.3, h=20, $fn=18);
    for (c=BMA_K) translate([c[0], 280, c[1]]) rotate([-90, 0, 0]) cylinder(r=7.1, h=20, $fn=28);
    translate([BMA_XT + 6, 280, 377]) cube([14, 20, 40]); }
BMA_K = [[136, 426], [106, 446]];                                             // câbles [x, z] : passage, sélection
module bma_tour_vis() for (p=[[-22, -26], [22, -26], [-22, 44], [22, 44]]) translate([BMA_XT + p[0], BMA_YT + p[1], 377]) mel_vis(3, 14, 10, 5);
module bma_arbre_sel() { bma_t(262) cylinder(r=7, h=162, $fn=32); bma_t() hyc_revolution([[6.9, 399], [12, 399], [12, 401], [9, 401], [9, 407], [12, 407], [12, 409], [6.9, 409]], 40);
    translate([0, 0, 286]) linear_extrude(height=8) hull() { translate([BMA_XT, BMA_YT]) circle(8.8, $fn=32); translate([79, BMA_YT]) circle(3.9, $fn=20); } }
module bma_levier() { translate([0, 0, 411]) linear_extrude(height=6) difference() { union() { hull() { translate([BMA_XT, BMA_YT]) circle(12, $fn=32); translate([136, BMA_YT]) circle(8, $fn=24); } hull() { translate([BMA_XT, BMA_YT]) circle(9, $fn=32); translate([58, BMA_YT - 18]) circle(12, $fn=24); } } translate([BMA_XT, BMA_YT]) circle(7.05, $fn=32); }
    translate([58, BMA_YT - 18, 404]) cylinder(r=14, h=20, $fn=36);                                                                                      // masse d'équilibrage
    translate([136, BMA_YT, 416.9]) { cylinder(r=3, h=8, $fn=18); translate([0, 0, 9.1]) sphere(5, $fn=20); } }
module bma_renvoi() { translate([BMA_XT - 5.8, 240, 403.9]) rotate([0, 90, 0]) cylinder(r=7, h=11.6, $fn=28); translate([BMA_XT - 9.5, 240, 403.9]) rotate([0, 90, 0]) cylinder(r=3, h=19, $fn=18);
    hull() { translate([BMA_XT, 240, 404]) cube([8, 6, 10], center=true); translate([BMA_XT, 221, 404]) cube([8, 6, 5], center=true); } translate([BMA_XT, 222, 404]) rotate([90, 0, 0]) cylinder(r=2.6, h=7.6, $fn=18);
    hull() { translate([BMA_XT, 240, 404]) cube([8, 11, 8], center=true); translate([BMA_XT, 240, 446]) rotate([0, 90, 0]) cylinder(r=6, h=8, center=true, $fn=24); } translate([BMA_XT + 3.9, 240, 446]) rotate([0, 90, 0]) { cylinder(r=3, h=8, $fn=18); translate([0, 0, 11.1]) sphere(5, $fn=20); } }
function bma_ky(k) = [BMA_YT, 240][k];
module bma_embout(k) translate([BMA_K[k][0], bma_ky(k), BMA_K[k][1]]) difference() { union() { rotate(k == 0 ? [0, 0, 0] : [0, 90, 0]) translate([0, 0, -5]) cylinder(r=9, h=11, $fn=28); rotate([-90, 0, 0]) cylinder(r=5.6, h=26, $fn=24); }
    sphere(5.05, $fn=24); rotate(k == 0 ? [0, 0, 0] : [0, 90, 0]) translate([0, 0, -12]) cylinder(r=4.6, h=12, $fn=20); }
module bma_tige(k) translate([BMA_K[k][0], bma_ky(k) + 25.9, BMA_K[k][1]]) rotate([-90, 0, 0]) cylinder(r=2.6, h=284 - bma_ky(k) - 25.9, $fn=16);
module bma_arret(k) translate([BMA_K[k][0], 275, BMA_K[k][1]]) rotate([-90, 0, 0]) { mel_bague(2.7, 7, 34); translate([0, 0, 3]) mel_bague(6.9, 11, 8); translate([0, 0, 15]) mel_bague(6.9, 11, 5); translate([0, 0, 33.9]) cylinder(r1=7, r2=5.6, h=10, $fn=24); }
function bma_bz(P, t) = pow(1-t, 3)*P[0] + 3*t*pow(1-t, 2)*P[1] + 3*t*t*(1-t)*P[2] + pow(t, 3)*P[3];
module bma_gaine(k) let(c=BMA_K[k], P=[[c[0], 318, c[1]], [c[0], 372, c[1]], [c[0] - 50, 385, c[1] + 25], [c[0] - 140, 385, c[1] + 45]]) pipe([for (i=[0:9]) bma_bz(P, i/9)], 5, 10);

// ================================================================ DIFFÉRENTIEL
BMA_YD = 110;
module bma_trous() bma_4(80) for (k=[0:9]) rotate(k*36) translate([85.5, 0, 0]) cylinder(r=3.7, h=50, $fn=16);
module bma_couronne() difference() { bma_4(94) bma_roue(BMA_P[1], BMA_P[2], 28, 80, BMA_PD, 1); bma_trous(); }
module bma_boitier() difference() { bma_4() hyc_diff_boitier(66, BMA_YD, 171, 87, 91); bma_trous(); }
module bma_satellites() bma_4() hyc_diff_pignons(BMA_YD);
module bma_couronne_vis() bma_4(87) for (k=[0:9]) rotate(k*36) translate([85.5, 0, 0]) rotate([180, 0, 0]) mel_vis(3.6, 18, 9, 3.3);
// ================================================================ ROULEMENTS
module bma_rouleaux(r0, r1, w) { e = (r1 - r0)*0.28; rm = (r0 + r1)/2; d = (r1 - r0)/2 - e; n = floor(PI*rm/d/1.25); mel_bague(r0, r0 + e, w); mel_bague(r1 - e, r1, w); for (k=[0:n-1]) rotate(k*360/n) translate([rm, 0, 1.4]) cylinder(r=d - 0.03, h=w - 2.8, $fn=16); }
module bma_conique(r0, r1, w) { hyc_revolution([[r0, 0], [r0 + 6, 0], [r0 + 6, 1.5], [r0 + 3, w - 1.5], [r0 + 3, w], [r0, w]], 72); hyc_revolution([[r1 - 2.4, 0.4], [r1, 0.4], [r1, w], [r1 - 5, w]], 60);
    for (k=[0:21]) rotate(k*360/22) hull() { translate([r0 + 8.6, 0, 2]) cylinder(r=2.6, h=0.1, $fn=12); translate([r0 + 6.2, 0, w - 2]) cylinder(r=2.2, h=0.1, $fn=12); } }
module bma_roul_p() bma_1(78) bma_rouleaux(13.5, 27, 14);
module bma_roul_s() bma_2(72) bma_rouleaux(14, 32, 14);
module bma_roul_pb() bma_1(285) hyc_billes(12.5, 31, 17);
module bma_roul_sb() bma_2(285) hyc_billes(15, 36, 17);
module bma_roul_dd() bma_4(66) translate([0, 0, 14]) mirror([0, 0, 1]) bma_conique(27, 42, 14);
module bma_roul_dg() bma_4(157) bma_conique(27, 42, 14);
// ================================================================ JOINTS À LÈVRE
module bma_joint_p() bma_1(70) hyc_joint(13.5, 24, 8);
module bma_spi(c) translate([BMA_4[0], c == 0 ? 52 : 185, BMA_4[1]]) mirror([0, c == 0 ? 1 : 0, 0]) children();
module bma_joint_s(c) bma_spi(c) rotate([90, 0, 0]) hyc_joint(17.5, 26.5, 10);

// ================================================================ CARTERS (translucides)
module bma_c(a, r) translate(a) circle(r, $fn=fn_mid);
module bma_2d(d, dif=true) offset(r=d) offset(r=-14, $fn=40) offset(delta=14) { bma_c(BMA_1, 52); hull() { bma_c(BMA_2, 64); bma_c([70, 285], 42); } bma_c(BMA_I, 34); bma_c([68, 312], 50); if (dif) bma_c(BMA_4, 107); }
module bma_2f(d) offset(r=d) offset(r=-14, $fn=40) offset(delta=14) { bma_c(BMA_1, 52); bma_c(BMA_2, 46); bma_c([58, 318], 20); }
function bma_v(L) = [for (q=L, t=q[2]) q[0] + q[1]*[cos(t), sin(t)]];
BMA_V = bma_v([[[70, 285], 56, [-45]], [[68, 312], 64, [10, 60, 100]], [BMA_I, 48, [90, 150]], [BMA_4, 121, [130, 180, 225, 270, 318]], [BMA_2, 78.5, [-62]]]);
BMA_VF = bma_v([[BMA_1, 65, [80, 140]], [[58, 318], 33, [15, -70]], [BMA_2, 60, [170, 250, 320]]]);
module bma_or(V, r) for (p=V) translate(p) circle(r, $fn=24);
module bma_tube(a, y0, y1, r0, r1) hyc_y(a, y0) mel_bague(r0, r1, y1 - y0);
module bma_cloche() difference() { union() {
        bma_1() hyc_revolution([[153, -96], [176, -96], [176, -86], [163, -82], [160, -28], [142, 40], [118, 78], [108, 78], [108, 71], [135, 36], [153, -28]], fn_mid);
        bma_p(70, 8) difference() { union() { bma_c(BMA_1, 112); bma_2d(7); } bma_c(BMA_1, 24.05); bma_c(BMA_2, 32.05); bma_c(BMA_4, 42.1); }
        bma_p(77.9, 8.1) difference() { union() { bma_2d(7); bma_or(BMA_V, 9); } bma_2d(0); bma_or(BMA_V, 4.2); }
        bma_tube(BMA_1, 77.9, 92, 27.05, 31); bma_tube(BMA_2, 77.9, 81.5, 32.05, 35);
        bma_tube(BMA_4, 65.9, 80, 42.1, 48); bma_tube(BMA_4, 51, 66, 26.6, 48); }
    for (k=[0:8]) bma_1(-100) rotate(k*40 + 12) translate([168, 0, 0]) cylinder(r=5.2, h=30, $fn=14);
    translate([-17, 28, 390]) cube([34, 41.9, 80]); }                                                                     // passage de la conduite d'embrayage
BMA_BT = -63.4;                                                              // normale au bas du carter
BMA_BR = [9.5, 267] + 60*[cos(BMA_BT), sin(BMA_BT)];                                     // orifice de remplissage
module bma_carter() difference() { union() {
        bma_p(86, 90) difference() { bma_2d(7); bma_2d(0); }
        bma_p(86, 9) difference() { union() { bma_2d(7); bma_or(BMA_V, 9); } bma_2d(0); bma_or(BMA_V, 4.2); }
        bma_p(171, 7) difference() { bma_2d(7); bma_2d(0, false); bma_c(BMA_4, 42.2); }
        bma_p(175.9, 108) difference() { bma_2d(7, false); bma_2d(0, false); }
        bma_p(283.5, 20.5) difference() { bma_2d(7, false); bma_c(BMA_1, 31.05); bma_c(BMA_2, 36.05); bma_c(BMA_I, 8.05); for (p=BMA_L) translate(p) circle(7.1, $fn=32); }
        bma_p(294, 10) difference() { bma_or(BMA_VF, 9); offset(delta=-1) bma_2d(7, false); bma_or(BMA_VF, 4.2); }
        bma_tube(BMA_4, 157, 173, 42.1, 48); bma_tube(BMA_4, 172.9, 186, 26.6, 48);
        difference() { bma_b(63, 117.5, 173, 255, 340, 370); bma_p(100, 170) bma_2d(0, false); }
        hyc_x(262, 346, 98) cylinder(r=13, h=22.2, $fn=36);
        translate([BMA_BR[0], 150, BMA_BR[1]]) rotate([0, 90 - BMA_BT, 0]) translate([0, 0, -5]) cylinder(r=14, h=8, $fn=32); translate([BMA_4[0], 130, BMA_4[1] - 117]) cylinder(r=14, h=8, $fn=32); }
    bma_t(330) cylinder(r=19, h=60, $fn=48); hyc_x(262, 346, 60) cylinder(r=7.1, h=80, $fn=28);
    translate([BMA_BR[0], 150, BMA_BR[1]]) rotate([0, 90 - BMA_BT, 0]) translate([0, 0, -30]) cylinder(r=8.1, h=50, $fn=28); translate([BMA_4[0], 130, 0]) cylinder(r=8.1, h=60, $fn=28);
    for (p=[[-22, -26], [22, -26], [-22, 44], [22, 44]]) translate([BMA_XT + p[0], BMA_YT + p[1], 362]) cylinder(r=3.05, h=20, $fn=18); }
module hyc_x(y, z, x) translate([x, y, z]) rotate([0, 90, 0]) children();
module bma_fond() { bma_p(304.2, 56) difference() { bma_2f(6); bma_2f(0); } bma_p(359.9, 5) bma_2f(6); bma_p(304.2, 9) difference() { union() { bma_2f(6); bma_or(BMA_VF, 9); } bma_2f(0); bma_or(BMA_VF, 4.2); }
    bma_1(364.8) cylinder(r=36, h=3, $fn=fn_mid); }
module bma_vis_carter() for (p=BMA_V) hyc_y(p, 95) mel_vis(4, 17, 10, 5);
module bma_vis_fond() for (p=BMA_VF) hyc_y(p, 313.2) mel_vis(4, 18, 10, 5);
// bouchons : tige vers -Z, tête six pans ; rondelle neuve à chaque ouverture
module bma_bouchon(q) { if (q == 0) translate([BMA_4[0], 130, BMA_4[1] - 117]) rotate([180, 0, 0]) children(); else translate([BMA_BR[0], 150, BMA_BR[1]]) rotate([0, 90 - BMA_BT, 0]) translate([0, 0, 3]) children(); }
module bma_bouchons(q) bma_bouchon(q) { translate([0, 0, 1.6]) mel_vis(8, 15, 19, 9); }
module bma_rondelles(q) bma_bouchon(q) mel_bague(8.1, 12.6, 1.5);
// contacteur de feux de recul : son poussoir s'appuie sur le moyeu de la fourchette de marche arrière, qui s'efface quand le rapport est engagé
module bma_recul_corps() hyc_x(262, 346, 2.2) { translate([0, 0, 98]) cylinder(r=7, h=20.2, $fn=28); translate([0, 0, 118]) mel_bague(6.9, 11, 1.5); translate([0, 0, 119.4]) hex(22, 8); translate([0, 0, 127.3]) cylinder(r=10, h=5, $fn=32); }
module bma_recul_poussoir() hyc_x(262, 346, 73.1) { translate([0, 0, 3]) cylinder(r=3, h=24, $fn=20); translate([0, 0, 3]) sphere(3, $fn=20); }
module bma_recul_prise() hyc_x(262, 346, 134.4) { difference() { linear_extrude(height=20) rrect(20, 15, 4); translate([0, 0, 5]) linear_extrude(height=20) rrect(16.4, 11.4, 2.5); } for (x=[-3.6, 3.6]) translate([x - 0.4, -1.4, 4]) cube([0.8, 2.8, 11]); translate([-3, 7, 6]) cube([6, 3, 7]); }

// ================================================================ CONTEXTE : butée d'embrayage (vue embrayage) et départs des arbres de transmission
module bma_embrayage() translate([0, -90, 300]) rotate(90) { embr_butee_roulement();
    rotate([0, 90, 0]) hyc_revolution([[20.2, 111], [23.4, 111], [23.4, 127], [33, 127], [33, 121.5], [41, 121.5], [41.6, 147], [45, 153], [65, 153], [65, 160], [20.2, 160]], 60);
    pipe([[141, 0, 38], [141, 0, 158], [145, 0, 168], [155, 0, 172], [178, 0, 172]], 7, 16); translate([168, 0, 172]) rotate([0, 90, 0]) cylinder(r=10, h=18, $fn=28); rotate([0, 90, 0]) translate([0, 0, 108]) mel_bague(37, 39.5, 13); }
module bma_cardans(c) bma_4() if (c == 0) hyc_revolution([[0, -20], [16.2, -20], [16.2, 38], [17.45, 40], [17.45, 63], [14.5, 65.5], [14.5, 88], [0, 88]], 48);
    else hyc_revolution([[0, 132], [14.5, 132], [14.5, 171.5], [17.45, 174], [17.45, 197], [16.2, 199], [16.2, 257], [0, 257]], 48);
module bma_bidon() translate([60, -285, 40]) scale(0.62) translate([-160, 164, -16]) children();
module bma_bidon_corps() bma_bidon() hfl_manuelle_corps();       module bma_bidon_fond() bma_bidon() hfl_manuelle_fond();       module bma_bidon_couleur() bma_bidon() hfl_manuelle_couleur();
module bma_bidon_clair() bma_bidon() hfl_manuelle_clair();       module bma_bidon_texte() bma_bidon() hfl_manuelle_texte();     module bma_bidon_bague() bma_bidon() hfl_manuelle_bague();
module bma_bidon_bouchon() bma_bidon() hfl_manuelle_bouchon();   module bma_bidon_pointe() bma_bidon() hfl_manuelle_pointe();

// ================================================================ REPÈRE 1 : un synchroniseur en trois temps, quart avant haut enlevé. f = 0 neutre, 1 synchronisation, 2 engagé
BMA_KX = 60; BMA_KY = [-420, -215, -10]; BMA_KZ = -72; BMA_KS = 1.75;
module bma_k(f) translate([BMA_KX, BMA_KY[f], BMA_KZ]) scale(BMA_KS) rotate([-90, 0, 0]) difference() { children(); translate([0, -80, -80]) cube([80, 80, 200]); }
function bma_kd(f) = [0, 3.6, BMA_C][f];                                      // course du baladeur ; la bague touche le cône au deuxième temps
module bma_k_moyeu(f) bma_k(f) bma_moyeu(14);
module bma_k_clavettes(f) bma_k(f) translate([0, 0, f == 0 ? 0 : 0.35]) bma_clavettes();
module bma_k_baladeur(f) bma_k(f) translate([0, 0, bma_kd(f)]) bma_baladeur();
module bma_k_bague(f) bma_k(f) translate([0, 0, f == 0 ? 0 : 0.5]) bma_bague(1, f == 1 ? 90/BMA_ND : 0);      // au deuxième temps, la bague tourne d'un quart de pas : ses dents arrêtent le baladeur
module bma_k_fou(f) bma_k(f) { bma_crabots(17); translate([0, 0, 22]) bma_roue(37, 2, 15, 17, 0, 1); }
module bma_k_arbre(f) bma_k(f) { translate([0, 0, -20]) cylinder(r=13.4, h=64, $fn=48); translate([0, 0, 13]) mel_bague(13.4, 16.9, 20); }
module bma_e(h) linear_extrude(height=h, convexity=6) children();
module bma_txt(t, s) text(t, size=s, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=6);
BMA_T = [["1 NEUTRE", "pignon libre"], ["2 SYNCHRO", "la bague freine"], ["3 ENGAGÉ", "pignon verrouillé"], ["3e RAPPORT", "sens normal"], ["ARRIÈRE", "sens inversé"]];
BMA_TY = [-400, -195, 10, 236, 474]; BMA_TW = [196, 196, 196, 230, 230];
module bma_pan(i, x=0) translate([BMA_KX + x, BMA_TY[i], -185]) hbi_plan() children();
module bma_plaque(i) bma_pan(i, -4) bma_e(4) rrect(BMA_TW[i], 54, 7);
module bma_texte(i) bma_pan(i, -0.05) bma_e(1.4) { translate([0, 11]) bma_txt(BMA_T[i][0], 20); translate([0, -13]) bma_txt(BMA_T[i][1], 16); }

// ================================================================ REPÈRE 2 : trajet de la force, boîte dépliée. f = 3 troisième, 4 marche arrière
module bma_s(f, x=0) translate([BMA_KX + x, BMA_TY[f] - 125, 42]) scale([1, 0.56, 0.56]) hbi_plan() translate([5, -43]) children();
module bma_r(y0, w, v, r, h=8) translate([y0, v - r]) bma_e(h) square([w, 2*r]);
module bma_arb(v, y0, y1, r) bma_r(y0, y1 - y0, v, r, 5);
BMA_VS = -72; BMA_VD = -72 - 123;
module bma_gp(i, h=8) bma_r(BMA_G[i][3], BMA_G[i][4], 0, BMA_G[i][0]*BMA_G[i][2]/2 - 0.6, h);
module bma_gs(i, h=8) bma_r(BMA_G[i][3], BMA_G[i][4], BMA_VS, BMA_G[i][1]*BMA_G[i][2]/2 - 0.6, h);
module bma_s_gris(f) bma_s(f) { for (i=[0:4]) if (!(f == 3 && i == 2)) { if (i > 1) bma_gp(i); else bma_gs(i); }                  // pignons fous
    if (f == 4) bma_r(151, 24, 0, 41); bma_r(330, 24, 0, 41); if (f == 3) bma_r(229, 24, BMA_VS, 46); }
module bma_s_orange(f) bma_s(f) { bma_arb(0, -30, 356, 12); bma_gp(0); bma_gp(1); bma_r(227, 13, 0, 16.2); if (f == 3) bma_gp(2); }
module bma_s_fleches(f) bma_s(f) { translate([-10, 0, 4.9]) bma_e(6) hbi_fleche(120, 13); for (q=[[176, 0], [60, 180]]) translate([q[0], BMA_VD, 4.9]) rotate(q[1]) bma_e(6) hbi_fleche(76, 13); }
module bma_s_bleu(f) bma_s(f) { if (f == 3) bma_r(159.5, 24, 0, 41, 10); else { bma_r(239, 14, BMA_VS, 44, 8); bma_r(229, 10, BMA_VS, 48.6, 8); } }
module bma_s_vert(f) bma_s(f) { bma_arb(BMA_VS, 74, 330, 15); for (i=[2, 3, 4]) bma_gs(i); bma_r(94, 28, BMA_VS, 25); bma_r(94, 28, BMA_VD, 97); bma_r(66, 28, BMA_VD, 44, 7); bma_r(121.9, 48, BMA_VD, 40, 7); bma_arb(BMA_VD, 0, 240, 15); }
module bma_s_inverseur() bma_s(4) translate([0, 0, 7.9]) bma_r(227.5, 12, -19.5, 25, 7);
