// Thème HYBRIDE RECHARGEABLE : ce qui s'ajoute à un hybride simple, soit une batterie de traction plus grosse (ouverte), un chargeur
// embarqué, une prise Type 2, des câbles haute tension et un convertisseur 12 V. Ni machine électrique ni transmission : voir les autres vues.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au centre du pack, dessous. Vue du côté droit de la voiture.
// Distances entre organes réduites. Le courant se lit de gauche à droite : câble, prise, chargeur, batterie, convertisseur.
// Batterie : 6 modules de 16 cellules en série (96 cellules, environ 350 V), 18 kWh environ.
// Teintes des schémas : orange = haute tension et moteur thermique, bleu = machine électrique, vert = vers les roues, gris = ne transmet rien.
// Pièces en position montée (en charge, câble branché) ; l'éclaté est fait par le visualiseur.
include <recharge.scad>
use <hybride_boite_integree.scad>

// ---------------------------------------------------------------- cotes de la batterie
HRC_L = 760; HRC_W = 1010; HRC_H = 128;                                     // bac : X, Y, hauteur du plan de joint
HRC_MX = [-285, -120, 45];                                                  // centres des modules en X
HRC_MY = 232; HRC_MZ = 20.5;                                                // centre des modules en Y, dessous
HRC_CP = 26.5; HRC_N = 16; HRC_CZ = 91;                                     // pas des cellules, nombre, hauteur
HRC_ML = HRC_N*HRC_CP + 22;                                                 // longueur du module, plaques d'extrémité comprises
HRC_BT = HRC_MZ + 1 + HRC_CZ;                                               // dessus des cellules
HRC_BB = HRC_BT + 7;                                                        // dessous des barres
HRC_TX = 50; HRC_TY = (HRC_N - 1)/2*HRC_CP;                                 // bornes : écart en X, première et dernière cellule en Y
HRC_J = [250, -230];                                                        // boîte de jonction (centre)
HRC_B = [250, 225];                                                         // calculateur de batterie (centre)
HRC_ZC = 75;                                                                // axe des connecteurs du pack
module hrc_e(h) linear_extrude(height=h, convexity=8) children();

// ================================================================ BAC, COUVERCLE, PLAQUE DE REFROIDISSEMENT
module hrc_bride_2d() difference() { rrect(HRC_L + 44, HRC_W + 44, 46); rrect(HRC_L - 12, HRC_W - 12, 24); }
function hrc_vis() = concat([for (s=[-1, 1], k=[0:5]) [-335 + 134*k, s*(HRC_W/2 + 10)]], [for (s=[-1, 1], k=[0:6]) [s*(HRC_L/2 + 10), -420 + 140*k]]);
module hrc_bac() difference() { union() { hrc_e(HRC_H) rrect(HRC_L, HRC_W, 30); translate([0, 0, HRC_H - 8]) hrc_e(8) hrc_bride_2d();
        for (k=[-3:3]) translate([k*105, 0, -8]) hrc_e(8.1) rrect(34, HRC_W - 110, 12);                                                      // raidisseurs du fond
        for (s=[-1, 1], x=[-300, -60, 140]) translate([x, s*(HRC_W/2 + 28), 30]) { hrc_e(10) rrect(86, 60, 10); for (d=[-30, 30]) translate([d, -s*22, 9.9]) cube([8, 26, 160], center=true); } }   // pattes de fixation
    translate([0, 0, 6]) hrc_e(200) rrect(HRC_L - 12, HRC_W - 12, 24);
    translate([0, 0, HRC_H + 50]) cube([1000, 1200, 100], center=true); translate([0, 0, -58]) cube([1000, 1300, 100], center=true);
    for (s=[-1, 1], x=[-300, -60, 140]) translate([x, s*(HRC_W/2 + 40), 20]) cylinder(r=7, h=30, $fn=24);
    for (p=hrc_vis()) translate([p[0], p[1], HRC_H - 20]) cylinder(r=3.2, h=30, $fn=16);
    for (y=[-440, -400]) translate([340, y, 17]) rotate([0, 90, 0]) cylinder(r=9.4, h=60, $fn=28);
    for (y=[-300, -80]) translate([340, y, HRC_ZC]) rotate([0, 90, 0]) hrc_e(60) rrect(y < -200 ? 34 : 26, y < -200 ? 76 : 50, 6);
    translate([340, 225, HRC_ZC]) rotate([0, 90, 0]) cylinder(r=13.2, h=60, $fn=32);
    translate([250, -470, HRC_ZC]) rotate([90, 0, 0]) hrc_e(60) rrect(62, 30, 6); }
module hrc_joint() translate([0, 0, HRC_H]) hrc_e(2) difference() { hrc_bride_2d(); for (p=hrc_vis()) translate(p) circle(3.6, $fn=16); }
HRC_S = [HRC_MX[0] + HRC_TX, 0];                                            // coupe-circuit de service (centre)
module hrc_couvercle() translate([0, 0, HRC_H + 2]) difference() { union() { hrc_e(3) rrect(HRC_L + 44, HRC_W + 44, 46);
        hull() { hrc_e(1) rrect(HRC_L - 24, HRC_W - 24, 26); translate([0, 0, 17]) hrc_e(3) rrect(HRC_L - 60, HRC_W - 60, 24); }
        for (s=[-1, 1], x=[-150, -20, 110, 240]) translate([x, s*235, 19.9]) hrc_e(4) rrect(40, 380, 14); }
    translate([0, 0, -0.1]) hull() { hrc_e(0.1) rrect(HRC_L - 30, HRC_W - 30, 24); translate([0, 0, 16]) hrc_e(1) rrect(HRC_L - 66, HRC_W - 66, 22); }
    translate([HRC_S[0], HRC_S[1], -1]) hrc_e(40) rrect(82, 100, 10); for (p=hrc_vis()) translate([p[0], p[1], -1]) cylinder(r=3.6, h=10, $fn=16); }
module hrc_vis_couvercle() for (p=hrc_vis()) translate([p[0], p[1], HRC_H + 5]) { translate([0, 0, -13]) cylinder(r=3, h=13.1, $fn=12); cylinder(r=8, h=1.5, $fn=20); translate([0, 0, 1.4]) hex(10, 5); }
module hrc_danger(s) hrc_e(1) difference() { offset(r=s*0.1) polygon([[0, s*0.62], [-s*0.62, -s*0.42], [s*0.62, -s*0.42]]);
    polygon([for (p=[[4, 42], [-16, 2], [-2, 4], [-8, -28], [16, 14], [2, 12], [14, 42]]) p*s/100]); }
module hrc_etiquette() translate([150, -235, HRC_H + 26]) translate([22, 0, 0]) hrc_danger(110);
module hrc_plaque() { translate([-120, 0, 6.1]) hrc_e(8) rrect(500, 930, 14);
    for (k=[0:8]) let(x=-340 + 55*k) translate([x, 0, 14]) hrc_e(6) rrect(34, 890, 10);                                                     // canaux du liquide
    for (y=[-440, -400]) { translate([123, y, 17]) rotate([0, 90, 0]) cylinder(r=9, h=302, $fn=28); translate([412, y, 17]) rotate([0, 90, 0]) cylinder(r=11, h=5, $fn=28); } }

// ================================================================ MODULES : 16 cellules prismatiques en série
module hrc_m(i, s) translate([HRC_MX[i], s*HRC_MY, HRC_MZ]) children();
module hrc_mod_cadre() { for (s=[-1, 1]) translate([0, s*(HRC_ML/2 - 5), 47]) difference() { rbox_v([152, 10, 94], 2); for (x=[-45, 0, 45]) translate([x, s*5, 0]) cube([30, 5, 70], center=true); }     // plaques d'extrémité
    for (s=[-1, 1], z=[20, 70]) translate([s*75.6, 0, z]) cube([2, HRC_ML - 1, 14], center=true); }                                     // sangles
module hrc_mod_cellules() for (k=[0:HRC_N-1]) translate([0, (k - (HRC_N - 1)/2)*HRC_CP, 1]) { translate([0, 0, HRC_CZ/2]) rbox_v([148, HRC_CP - 0.9, HRC_CZ], 2); }
module hrc_mod_bornes() for (k=[0:HRC_N-1], x=[-1, 1]) if (!(x > 0 && (k == 0 || k == HRC_N - 1))) translate([x*HRC_TX, (k - (HRC_N - 1)/2)*HRC_CP, HRC_CZ + 0.9]) hrc_e(2) rrect(26, 15, 2);
module hrc_mod_barrettes() for (k=[0:HRC_N-2]) let(x = k % 2 == 0 ? -1 : 1) translate([x*HRC_TX, (k + 0.5 - (HRC_N - 1)/2)*HRC_CP, HRC_CZ + 2.95]) hrc_e(1.2) rrect(18, HRC_CP + 13, 3);
module hrc_mod_poles() for (s=[-1, 1]) translate([HRC_TX, s*HRC_TY, HRC_CZ + 0.95]) { hrc_e(3) rrect(26, 18, 3); cylinder(r=7, h=7, $fn=24); }
module hrc_mod_capot() difference() { translate([0, 0, HRC_CZ + 1]) hrc_e(6) rrect(146, HRC_ML - 23, 6); translate([0, 0, HRC_CZ]) hrc_e(5.2) rrect(138, HRC_ML - 31, 4);
    for (s=[-1, 1]) translate([HRC_TX, s*HRC_TY, HRC_CZ]) hrc_e(9) rrect(36, 26, 4); for (k=[-5:5]) translate([0, k*30, HRC_CZ + 7]) cube([80, 3, 2], center=true); }
module hrc_carte_cellules() translate([0, 0, HRC_CZ + 7]) { translate([-6, 0, 0]) hrc_e(2) rrect(56, 150, 4); for (y=[-50, -15, 20]) translate([-6, y, 1.9]) hrc_e(2.5) rrect(16, 16, 1); translate([-6, 58, 1.9]) hrc_e(7) rrect(36, 14, 2); }
HRC_FERMES = [[0, -1], [1, -1], [0, 1], [1, 1], [2, 1]];                    // le module avant droit est montré ouvert
module hrc_fermes() for (m=HRC_FERMES) hrc_m(m[0], m[1]) children();
module hrc_modules_cadres() hrc_fermes() hrc_mod_cadre();
module hrc_modules_cellules() hrc_fermes() translate([0, 0, 1 + HRC_CZ/2]) rbox_v([148, HRC_N*HRC_CP - 1, HRC_CZ], 2);
module hrc_modules_capots() hrc_fermes() hrc_mod_capot();
module hrc_modules_poles() hrc_fermes() hrc_mod_poles();
module hrc_ouvert_cadre() hrc_m(2, -1) hrc_mod_cadre();  module hrc_ouvert_cellules() hrc_m(2, -1) hrc_mod_cellules();
module hrc_ouvert_bornes() hrc_m(2, -1) { hrc_mod_bornes(); hrc_mod_poles(); }  module hrc_ouvert_barrettes() hrc_m(2, -1) hrc_mod_barrettes();
// barres entre modules : chaque rangée va de l'avant vers l'arrière ; le coupe-circuit relie les deux rangées
module hrc_barre(x0, x1, y) translate([(x0 + x1)/2, y, HRC_BB]) hrc_e(3) rrect(abs(x1 - x0) + 22, 18, 6);
module hrc_barres() for (s=[-1, 1]) { hrc_barre(HRC_MX[1] + HRC_TX, HRC_MX[2] + HRC_TX, s*(HRC_MY - HRC_TY)); hrc_barre(HRC_MX[0] + HRC_TX, HRC_MX[1] + HRC_TX, s*(HRC_MY + HRC_TY)); }

// ================================================================ CALCULATEUR DE BATTERIE, CARTES DE SURVEILLANCE, FAISCEAU
module hrc_bms() translate([HRC_B[0], HRC_B[1], 6.1]) { translate([0, 0, 46]) rbox([150, 210, 34], 6); for (x=[-1, 1], y=[-1, 1]) translate([x*62, y*92, 0]) cylinder(r=8, h=34, $fn=20);
    for (y=[-70, 0]) translate([64, y, 50]) rotate([0, 90, 0]) hrc_e(24) rrect(20, 44, 3); }
module hrc_bms_nervures() translate([HRC_B[0], HRC_B[1], 69]) for (k=[-4:4]) translate([-6, k*18, -0.2]) hrc_e(5) rrect(110, 5, 2);
module hrc_cartes() hrc_fermes() hrc_carte_cellules();
module hrc_faisceau() for (s=[-1, 1]) pipe([[HRC_MX[0] - 6, s*HRC_MY + 58, HRC_BT + 17], [HRC_MX[1] - 6, s*HRC_MY + 58, HRC_BT + 17]], 3, 10);
module hrc_faisceau_bms() { pipe([[HRC_MX[2] - 6, HRC_MY + 58, HRC_BT + 13], [165, 278, HRC_BT + 13], [186, 268, 68]], 3, 10); pipe([[343, 225, 56], [354, 225, 66], [360, 225, HRC_ZC]], 5, 12); }
module hrc_connecteur_bt() translate([361, 225, HRC_ZC]) rotate([0, 90, 0]) { cylinder(r=13, h=44, $fn=32); translate([0, 0, 19.2]) cylinder(r=19, h=5, $fn=32); }

// ================================================================ BOÎTE DE JONCTION : relais, précharge, fusible, capteur de courant
module hrc_j(z=0) translate([HRC_J[0], HRC_J[1], 30 + z]) children();
HRC_RX = [-42, 42];                                                         // les deux relais principaux : + et -
module hrc_boite_socle() { hrc_j() difference() { hrc_e(14) rrect(172, 320, 8); translate([0, 0, 5]) hrc_e(10) rrect(162, 310, 6); } for (x=[-70, 70], y=[-60, 146]) hrc_j(-23.9) translate([x, y, 0]) cylinder(r=7, h=24, $fn=20); }
module hrc_boite_relais() hrc_j(5) for (x=HRC_RX) translate([x, -112, 0]) { rcyl(30, 50, 4); translate([0, 0, 49.9]) hrc_e(5) rrect(8, 42, 2); }
module hrc_boite_bornes() hrc_j(54.9) for (x=HRC_RX, d=[-1, 1]) translate([x + d*15, -112, 0]) { cylinder(r=6, h=8, $fn=20); }
module hrc_boite_precharge() hrc_j(5) translate([-42, -28, 0]) rbox_v2([44, 36, 32], 4);
module rbox_v2(s, r) hrc_e(s[2]) rrect(s[0], s[1], r);
module hrc_boite_resistance() hrc_j(5) translate([-42, 40, 0]) difference() { rbox_v2([44, 72, 26], 3); for (k=[-3:3]) translate([0, k*9, 24]) cube([50, 4, 16], center=true); }
module hrc_boite_fusible() hrc_j(5) translate([42, -10, 0]) { rbox_v2([36, 30, 12], 3); translate([0, 34, 30]) rotate([90, 0, 0]) cylinder(r=17, h=68, $fn=32); }
module hrc_boite_fusible_bouts() hrc_j(5) translate([42, -10, 30]) for (s=[-1, 1]) translate([0, s*36, 0]) { cube([26, 4.1, 30], center=true); translate([0, s*9, 0]) cube([24, 16, 4], center=true); }
module hrc_boite_capteur() hrc_j(5) translate([42, 96, 0]) difference() { rbox_v2([52, 34, 52], 4); translate([0, 0, 30]) cube([28, 60, 12], center=true); }
module hrc_boite_barres() hrc_j(5) { translate([42, 90, 30]) cube([20, 104, 5], center=true); translate([42, -54.1, 30]) cube([20, 14, 4], center=true); translate([27, -80, 57.9]) hrc_e(3) rrect(16, 76, 4); translate([27, -48, 45]) cube([16, 4, 32], center=true); translate([-27, -128, 57.9]) hrc_e(3) rrect(16, 46, 4); }
module hrc_cables_internes() {                                                // des modules avant vers la boîte de jonction
    pipe([[HRC_MX[2] + HRC_TX, HRC_MY + HRC_TY, HRC_BB + 6], [143, 425, HRC_BB + 4], [146, 380, 108], [146, 60, 108], [180, -92, 108], [230, -92, 101]], 6, 14);
    pipe([[HRC_MX[2] + HRC_TX, -HRC_MY - HRC_TY, HRC_BB + 6], [140, -436, HRC_BB + 4], [200, -420, 106], [224, -368, 103]], 6, 14); }

// ================================================================ COUPE-CIRCUIT DE SERVICE : embase sur le pack, poignée à retirer
module hrc_s(z=0) translate([HRC_S[0], HRC_S[1], z]) children();
module hrc_coupe_embase() hrc_s(HRC_BB + 0.01) difference() { union() { translate([0, 0, 3.02]) hrc_e(34) rrect(74, 92, 8); } translate([0, 0, 11]) hrc_e(40) rrect(58, 76, 6); }
module hrc_coupe_lames() hrc_s(HRC_BB) for (s=[-1, 1]) translate([0, s*27, 0]) { hrc_e(3) rrect(20, 32, 4); translate([-7, -3, 2.9]) cube([14, 6, 26]); }
module hrc_coupe_poignee() hrc_s(HRC_BB + 14.2) { difference() { hrc_e(36) rrect(56, 74, 6); for (s=[-1, 1]) translate([0, s*27, 0]) cube([16, 8, 32], center=true); }
    translate([0, 0, 35.9]) difference() { hrc_e(26) rrect(30, 84, 8); translate([0, 0, 11]) rotate([0, 90, 0]) hrc_e(60) translate([0, 0]) rrect(13, 54, 6); translate([-30, 0, 11]) rotate([0, 90, 0]) hrc_e(60) rrect(13, 54, 6); } }

// ================================================================ CÂBLES HAUTE TENSION ET CONNECTEURS DU PACK
module hrc_x(y, x=HRC_L/2) translate([x, y, HRC_ZC]) rotate([0, 90, 0]) children();
module hrc_embases() { for (q=[[-300, 58, 100, 34, 76], [-80, 46, 74, 26, 50]]) hrc_x(q[0]) { translate([0, 0, 0.1]) hrc_e(6) rrect(q[1], q[2], 6); translate([0, 0, -20]) hrc_e(46) rrect(q[3] - 1, q[4] - 1, 6); }
    translate([250, -HRC_W/2 - 0.1, HRC_ZC]) rotate([90, 0, 0]) { hrc_e(6) rrect(86, 50, 6); translate([0, 0, -20]) hrc_e(46) rrect(61, 29, 6); } }
module hrc_fiche(w, h, d) difference() { hrc_e(d) rrect(w, h, 7); translate([0, 0, -1]) hrc_e(21.2) rrect(w - 9.4, h - 9.4, 5); }          // fiche femelle : creux côté embase
module hrc_fiche_ond() hrc_x(-300, HRC_L/2 + 6.4) { hrc_fiche(43, 85, 48); translate([-23, 0, 26]) rbox([10, 40, 30], 3); }
module hrc_cables_ond() for (s=[-1, 1]) pipe([[HRC_L/2 + 54, -300 + s*22, HRC_ZC], [HRC_L/2 + 90, -300 + s*22, HRC_ZC], [560, -312 + s*20, 26], [640, -316 + s*18, 6], [880, -316 + s*18, 6]], 9, 18);
module hrc_fiche_dcdc() { hrc_x(-80, HRC_L/2 + 6.4) hrc_fiche(35, 59, 40); hrc_x(-80, 536) mirror([0, 0, 1]) hrc_fiche(35, 59, 40); }
module hrc_cable_dcdc() for (s=[-1, 1]) rod([HRC_L/2 + 46, -80 + s*13, HRC_ZC], [496.5, -80 + s*13, HRC_ZC], 6, 18);

// ================================================================ CHARGEUR EMBARQUÉ, OUVERT : filtre, redresseur, transformateurs, sortie continue
HRC_C = [-720, 90, 120]; HRC_CS = [270, 340, 96];
module hrc_c() translate(HRC_C) children();
module hrc_chargeur_boitier() hrc_c() { difference() { rbox_v(HRC_CS, 14); translate([0, 0, 8]) rbox_v([HRC_CS[0] - 12, HRC_CS[1] - 12, HRC_CS[2]], 9);
        translate([70, -160, 6]) rotate([90, 0, 0]) hrc_e(40) rrect(60, 28, 5); for (y=[-70, 60]) translate([-150, y, 6]) rotate([0, 90, 0]) hrc_e(40) rrect(y < 0 ? 28 : 18, y < 0 ? 40 : 34, 5); }
    for (x=[-1, 1], y=[-1, 1]) translate([x*(HRC_CS[0]/2 + 12), y*120, -HRC_CS[2]/2]) difference() { hull() { cylinder(r=13, h=9, $fn=28); translate([-x*13, 0, 0]) cylinder(r=16, h=9, $fn=28); } translate([0, 0, -1]) cylinder(r=5, h=12, $fn=20); }
    for (y=[60, 110]) translate([HRC_CS[0]/2 - 0.1, y, -28]) rotate([0, 90, 0]) { cylinder(r=11, h=10, $fn=28); cylinder(r=8, h=36, $fn=24); translate([0, 0, 28]) cylinder(r1=9.5, r2=8, h=5, $fn=24); } }
module hrc_chargeur_couvercle() hrc_c() translate([0, 0, HRC_CS[2]/2 + 0.05]) { hrc_e(5) rrect(HRC_CS[0], HRC_CS[1], 14); for (k=[-5:5]) translate([k*21, 0, 4.9]) hrc_e(5) rrect(6, HRC_CS[1] - 46, 3); }
module hrc_chargeur_vis() hrc_c() for (x=[-1, 1], y=[-1, 0, 1]) translate([x*(HRC_CS[0]/2 - 12), y*(HRC_CS[1]/2 - 14), HRC_CS[2]/2 + 5.1]) hex(9, 5);
module hrc_chargeur_etiquette() hrc_c() translate([60, -80, HRC_CS[2]/2 + 9.9]) hrc_danger(76);
module hrc_ci(z) hrc_c() translate([0, 0, -HRC_CS[2]/2 + 8 + z]) children();
module hrc_chargeur_carte() hrc_ci(9) hrc_e(2.4) rrect(236, 306, 6);
module hrc_chargeur_entretoises() hrc_ci(0) for (x=[-1, 1], y=[-1, 1]) translate([x*108, y*142, 0]) cylinder(r=5, h=9, $fn=16);
module hrc_chargeur_noirs() hrc_ci(11.3) { for (k=[0:3]) translate([-84 + 0*k, 10 + 36*k, 0]) cylinder(r=14, h=46, $fn=32);                // condensateurs
    for (k=[0:5]) translate([14 + 19*k - 40, -122, 0]) hrc_e(24) rrect(14, 6, 1); translate([-84, -40, 0]) hrc_e(34) rrect(40, 30, 3); translate([84, 122, 0]) hrc_e(18) rrect(40, 26, 3); }
module hrc_chargeur_ferrites() hrc_ci(11.3) { for (y=[-46, 52]) translate([8, y, 0]) { hrc_e(10) rrect(66, 74, 4); translate([0, 0, 40]) hrc_e(10) rrect(66, 74, 4); for (s=[-1, 1]) translate([0, s*33, 9.9]) hrc_e(30.2) rrect(66, 8, 1); translate([0, 0, 9.9]) cylinder(r=13, h=30.2, $fn=32); }
    translate([84, 26, 0]) hrc_e(46) rrect(38, 60, 4); }
module hrc_chargeur_cuivre() hrc_ci(11.3) { for (y=[-46, 52]) translate([8, y, 11]) for (k=[0:4]) translate([0, 0, k*5.6]) rotate_extrude($fn=48) translate([14, 0]) square([13, 4.8]);
    translate([84, -52, 0]) rotate_extrude($fn=40) translate([19, 11.9]) circle(12, $fn=20); }
module hrc_chargeur_embases() { translate(HRC_C + [70, -HRC_CS[1]/2, 6]) rotate([90, 0, 0]) { translate([0, 0, -8]) hrc_e(34) rrect(58, 27, 5); translate([0, 0, 0.1]) hrc_e(5) rrect(78, 44, 6); }
    translate(HRC_C + [-HRC_CS[0]/2, 0, 6]) rotate([0, -90, 0]) { translate([0, -70, -8]) hrc_e(34) rrect(26, 38, 5); translate([0, -70, 0.1]) hrc_e(5) rrect(42, 56, 6); translate([0, 60, -8]) hrc_e(24) rrect(17, 33, 4); } }
// câble chargeur -> batterie : le long du côté droit du pack
HRC_CO = HRC_C + [70, -HRC_CS[1]/2 - 5.4, 6]; HRC_PY = -HRC_W/2 - 6.4;
module hrc_fiche_charge() { translate(HRC_CO) rotate([90, 0, 0]) hrc_fiche(68, 37, 42); translate([250, HRC_PY, HRC_ZC]) rotate([90, 0, 0]) hrc_fiche(70, 38, 42); }
module hrc_cable_charge() for (s=[-1, 1]) let(d = s*14) pipe(concat(rch_bez(HRC_CO + [d, -42, 0], HRC_CO + [d, -330 + d, 0], [-520, -612 + d, 55], [-300, -612 + d, 55], 14),
    rch_bez([-300, -612 + d, 55], [0, -612 + d, 55], [250 - d, -650 + d, HRC_ZC], [250 - d, HRC_PY - 42, HRC_ZC], 14)), 6.5, 12);

// ================================================================ PRISE TYPE 2 (repère local : x vers l'avant, y vers le haut, z vers l'extérieur, côté droit)
HRC_P = [-1060, -480, 330]; HRC_SK = 40;                                    // centre de la prise ; peau de l'aile en z local
module hrc_p() translate(HRC_P) rotate([90, 0, 0]) children();
function hrc_pw(l) = HRC_P + [l[0], -l[2], l[1]];
module hrc_t2(r) translate(-RCH_T2) rch_t2_2d(r);
HRC_PN = [for (p=RCH_PINS) [p[0], p[1] - RCH_T2[1], p[2]]];
module hrc_prise() hrc_p() difference() { union() { translate([0, 0, -5]) hrc_e(5) rrect(108, 104, 12); translate([0, 0, -30]) hrc_e(40) hrc_t2(35); translate([0, 0, -62]) hrc_e(58) rrect(82, 78, 10);
        translate([0, 0, -84]) cylinder(r=15, h=24, $fn=36); translate([-27, 24, -76]) hrc_e(16) rrect(20, 14, 3); }
    translate([0, 0, -24]) hrc_e(60) hrc_t2(29.6); for (x=[-46, 46], y=[-44, 44]) translate([x, y, -10]) cylinder(r=3.3, h=20, $fn=20); translate([0, 0, -100]) cylinder(r=8.6, h=36, $fn=28);
    translate([0, 20, -11]) rotate([-90, 0, 0]) cylinder(r=4.3, h=40, $fn=20); }
module hrc_prise_broches() hrc_p() for (p=HRC_PN) translate([p[0], p[1], -24]) { cylinder(r=p[2], h=22, $fn=20); translate([0, 0, 21.9]) cylinder(r1=p[2], r2=p[2]*0.6, h=2, $fn=20); }
module hrc_prise_joint() hrc_p() hrc_e(2) difference() { rrect(108, 104, 12); rrect(88, 86, 8); for (x=[-46, 46], y=[-44, 44]) translate([x, y]) circle(3.6, $fn=20); }
module hrc_prise_vis() hrc_p() for (x=[-46, 46], y=[-44, 44]) translate([x, y, -5]) rotate([180, 0, 0]) { translate([0, 0, -9]) cylinder(r=3, h=9.1, $fn=16); cylinder(r=6.5, h=1.5, $fn=24); translate([0, 0, 1.4]) hex(9, 5); }
module hrc_verrou() hrc_p() { translate([8, 60, -36]) rbox([62, 32, 48], 5); translate([28, 60, -66]) rbox([22, 18, 18], 3); translate([0, 23, -11]) rotate([-90, 0, 0]) cylinder(r=4, h=24, $fn=20); }
module hrc_verrou_secours() { pipe([for (p=rch_bez(hrc_pw([-22, 60, -46]), hrc_pw([-60, 60, -50]), hrc_pw([-76, 40, -80]), hrc_pw([-76, -6, -80]), 10)) p], 1.8, 8);
    translate(hrc_pw([-76, -17, -80])) rotate([90, 0, 0]) rotate_extrude($fn=24) translate([9, 0]) circle(2.6, $fn=10); }
module hrc_cable_prise() { pipe(rch_bez(hrc_pw([0, 0, -68]), hrc_pw([0, 0, -300]), [-1040, 20, 126], HRC_C + [-HRC_CS[0]/2 - 48, -70, 6], 22), 8.2, 16);
    translate(HRC_C + [-HRC_CS[0]/2 - 5.4, -70, 6]) rotate([0, -90, 0]) hrc_fiche(36, 48, 44); }
module hrc_faisceau_prise() { pipe(rch_bez(hrc_pw([-27, 24, -76]), hrc_pw([-27, 40, -330]), [-1080, 150, 126], HRC_C + [-HRC_CS[0]/2 - 44, 60, 6], 20), 3.6, 10);
    translate(HRC_C + [-HRC_CS[0]/2 - 1, 60, 6]) rotate([0, -90, 0]) difference() { hrc_e(44) rrect(24, 40, 4); translate([0, 0, -1]) hrc_e(18.5) rrect(18, 34, 4); } }

// ================================================================ TRAPPE ET AILE
module hrc_godet() hrc_p() difference() { union() { translate([0, 0, 2.05]) hrc_e(HRC_SK - 2) rrect(142, 142, 22); }
    translate([0, 0, 6]) hrc_e(60) rrect(134, 134, 18); translate([0, 0, 0]) hrc_e(20) offset(r=0.4) hrc_t2(35); for (x=[-46, 46], y=[-44, 44]) translate([x, y, 0]) cylinder(r=3.3, h=20, $fn=20);
    translate([0, -58, 0]) cylinder(r=4, h=20, $fn=16); }                    // trou d'évacuation d'eau
module hrc_volet_pose() translate([-78, 0, HRC_SK + 5]) rotate([0, -112, 0]) translate([78, 0, -HRC_SK - 5]) children();
module hrc_volet() hrc_p() hrc_volet_pose() { translate([0, 0, HRC_SK]) hrc_e(3) rrect(150, 150, 24); translate([0, 0, HRC_SK - 5]) hrc_e(5.1) difference() { rrect(130, 130, 16); rrect(123, 123, 13); } }
module hrc_charniere() hrc_p() { translate([-78, 0, HRC_SK + 5]) rotate([90, 0, 0]) cylinder(r=4, h=60, center=true, $fn=20); translate([-74.5, 0, HRC_SK - 8]) rbox([7, 50, 24], 2); }
module hrc_capuchon() hrc_p() hrc_volet_pose() translate([10, 0, HRC_SK - 15]) { hrc_e(15) hrc_t2(33); translate([0, 0, -8]) hrc_e(8.1) hrc_t2(28); }                 // rangé sur le volet ouvert
module hrc_aile() hrc_p() translate([0, 0, HRC_SK - 0.6]) hrc_e(1.6) difference() { rrect(300, 270, 60); rrect(152, 152, 25); }

// ================================================================ CÂBLE DE RECHARGE : fiche branchée, câble lové, fiche côté borne
module hrc_fiche_t2() { difference() { union() { translate([0, 0, -21]) hrc_e(33) hrc_t2(28.8); translate([0, 0, 11]) hrc_e(22) offset(r=5) hrc_t2(30);
            hull() { translate([0, 0, 32]) hrc_e(4) offset(r=2) hrc_t2(29); translate([0, -6, 62]) cylinder(r=21, h=4, $fn=36); }
            hull() { translate([0, -6, 62]) cylinder(r=21, h=4, $fn=36); translate([0, -34, 142]) rotate([18, 0, 0]) cylinder(r=17, h=4, $fn=36); }
            hull() { translate([0, -34, 142]) rotate([18, 0, 0]) cylinder(r=17, h=4, $fn=36); translate([0, -49, 176]) rotate([24, 0, 0]) cylinder(r=11, h=4, $fn=30); } }
        for (p=HRC_PN) translate([p[0], p[1], -22]) cylinder(r=p[2] + 0.5, h=26, $fn=16); translate([0, 19, -11]) rotate([-90, 0, 0]) cylinder(r=5, h=20, $fn=20); } }
HRC_CB = [-1060, -800, -20];                                                // couronne de câble
HRC_FB = [-640, -930, 28];                                                  // fiche côté borne, posée à côté
module hrc_fiche_vehicule() hrc_p() translate([0, 0, 0.02]) hrc_fiche_t2();
module hrc_fiche_borne() translate(HRC_FB) rotate([0, 0, -90]) rotate([90, 0, 0]) hrc_fiche_t2();
module hrc_cable_recharge() rch_poly([rch_mesh(rch_join([                    // un seul tube : descente, trois spires, départ vers la fiche
    rch_bez(hrc_pw([0, -49, 178]), hrc_pw([0, -80, 250]), HRC_CB + [120, 130, 90], HRC_CB + [120, 0, 54.5], 18),
    [for (k=[0:90]) HRC_CB + [120*cos(-12*k), 120*sin(-12*k), 54.5 - 47*k/90]],
    rch_bez(HRC_CB + [120, 0, 7.5], HRC_CB + [120, -70, 7.5], HRC_FB + [-240, 0, -52], HRC_FB + [-178, 0, -49], 12)]), 7.5, 12)]);

// ================================================================ CONVERTISSEUR 12 V
HRC_D = [650, -80, 75];
module hrc_dcdc() translate(HRC_D) { rbox_v([200, 170, 72], 12); for (k=[-4:4]) translate([k*20, 0, 35.9]) hrc_e(7) rrect(6, 140, 3);
    for (x=[-60, 60], y=[-1, 1]) translate([x, y*92, -36]) difference() { hull() { cylinder(r=11, h=8, $fn=24); translate([0, -y*14, 0]) cylinder(r=14, h=8, $fn=24); } translate([0, 0, -1]) cylinder(r=4.5, h=10, $fn=16); }
    for (x=[-15, 25]) translate([x, -84.9, -12]) rotate([90, 0, 0]) { cylinder(r=10, h=8, $fn=24); cylinder(r=7.5, h=32, $fn=24); translate([0, 0, 25]) cylinder(r1=9, r2=7.5, h=5, $fn=24); } }
module hrc_dcdc_embases() translate(HRC_D + [-100, 0, 0]) rotate([0, -90, 0]) { translate([0, 0, 0.05]) hrc_e(13.6) rrect(44, 72, 6); hrc_e(33) rrect(25, 49, 6); }
module hrc_dcdc_borne() translate(HRC_D + [100, 0, 0]) { translate([0, -40, 0]) rotate([0, 90, 0]) { hrc_e(10) rrect(40, 44, 4); cylinder(r=6, h=26, $fn=20); } }
module hrc_dcdc_cable() translate(HRC_D + [100, 0, 0]) { translate([10.1, -40, 0]) rotate([0, 90, 0]) difference() { hrc_e(14) rrect(34, 38, 4); translate([0, 0, -1]) cylinder(r=6.1, h=30, $fn=20); } pipe([[19, -40, 20], [30, -40, 48], [60, -40, 66], [150, -40, 66]], 8, 16); }

// ================================================================ LE TRAJET DE L'ÉNERGIE : voiture vue de dessus, avant à droite
HRC_SX = [-800, -120, 560]; HRC_SY = -700; HRC_SZ = -370;
module hrc_f(f, x=0) translate([HRC_SX[f - 1], HRC_SY + x, HRC_SZ]) rotate([90, 0, 0]) children();                                          // dessin (x vers l'avant, y vers le haut), relief vers le lecteur
module hrc_t(t, s) text(t, size=s, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=10);
module hrc_fl(x, y, a, L, w) translate([x, y, 10]) hrc_e(10) rotate(a) translate([-L/2, 0]) hbi_fleche(L, w);
module hrc_i_roues(x) for (s=[-1, 1]) translate([x, s*88, 0]) hrc_e(18) rrect(74, 28, 7);
module hrc_i_essieu() for (s=[-1, 1]) translate([170, s*54, 3]) hrc_e(8) square([12, 42], center=true);
module hrc_i_machine() translate([170, 0]) hrc_e(18) circle(36, $fn=56);
module hrc_i_batterie() hrc_e(16) rrect(128, 92, 9);
module hrc_i_thermique() translate([243, 0]) hrc_e(16) difference() { rrect(46, 96, 7); for (k=[-1.5:1.5]) translate([0, 22*k]) circle(7, $fn=24); }
module hrc_i_chargeur() translate([-172, 0]) hrc_e(16) rrect(84, 60, 7);
module hrc_i_prise() translate([-262, 0]) hrc_e(16) circle(24, $fn=40);
module hrc_i_cable(a, b) for (s=[-1, 1]) translate([(a + b)/2, s*13, 3]) hrc_e(7) square([b - a, 6], center=true);
module hrc_s_orange(f) hrc_f(f) { hrc_i_batterie(); if (f == 1) { hrc_i_chargeur(); hrc_i_prise(); hrc_i_cable(-132, -62); hrc_i_cable(-240, -212); } if (f > 1) { hrc_i_cable(62, 138); } }
module hrc_s_bleu(f) if (f > 1) hrc_f(f) hrc_i_machine();
module hrc_s_vert(f) if (f > 1) hrc_f(f) { hrc_i_roues(170); hrc_i_essieu(); for (s=[-1, 1]) hrc_fl(118, s*82, (f == 2 ? 1 : -1)*s*90, 52, 14); }
module hrc_s_gris(f) hrc_f(f) { hrc_i_thermique(); if (f == 1) { hrc_i_machine(); hrc_i_essieu(); } else { hrc_i_chargeur(); hrc_i_prise(); } }
module hrc_s_pneu(f) hrc_f(f) { hrc_i_roues(-190); if (f == 1) hrc_i_roues(170); }
module hrc_s_lettres(f) hrc_f(f) { translate([170, 0, 17.9]) hrc_e(2) hrc_t("M", 36); translate([0, 0, 15.9]) hrc_e(2) { translate([-36, 0]) hrc_t("+", 36); translate([36, 0]) hrc_t("–", 36); } translate([-172, 0, 15.9]) hrc_e(2) hrc_t("~/=", 27);
    if (f == 1) { hrc_fl(-97, 0, 0, 60, 16); } else hrc_fl(99, 0, f == 2 ? 0 : 180, 66, 16); }                                       // sens du courant
module hrc_s_caisse(f) hrc_f(f, 6) hrc_e(5.9) { rrect(588, 236, 62); }
module hrc_s_plaque(f) hrc_f(f, 6) translate([0, -186]) hrc_e(5.95) rrect(620, 112, 14);
HRC_ST = [["RECHARGE À LA PRISE", "prise, chargeur, batterie"], ["ROULAGE ÉLECTRIQUE", "moteur thermique arrêté"], ["FREINAGE RÉCUPÉRATIF", "les roues rechargent"]];
module hrc_s_texte(f) hrc_f(f) hrc_e(2) { translate([0, -164]) hrc_t(HRC_ST[f - 1][0], 33); translate([0, -212]) hrc_t(HRC_ST[f - 1][1], 30); }
