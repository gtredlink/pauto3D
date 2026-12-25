// Thème COMBINÉ, ÉCRAN TACTILE ET MULTIMÉDIA — vue d'implantation dans l'habitacle : combiné d'instruments, écran tactile
// central, calculateur multimédia, boîtier télématique (appel d'urgence), antenne de toit, haut-parleurs et tweeters,
// microphone, prises USB, caméra de recul, câbles.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut, origine au sol à l'aplomb de
// l'essieu avant. Conduite à gauche. Unités : mm. Géométrie représentative des familles, sans référence de produit.
include <electronique_commun.scad>

module mm_cote(s) { if (s > 0) children(); else mirror([0, 1, 0]) children(); }
// façade inclinée de a degrés : +Z local vers le conducteur, +X local vers le haut, +Y local vers la gauche
module mm_face(p, a=0) translate(p) rotate([0, a - 90, 0]) children();
module mm_arriere() rotate([0, 90, 0]) children();                                 // connecteur ouvert vers -Z local
function mm_pt(p, a, v) = p + [v[0]*sin(a) - v[2]*cos(a), v[1], v[0]*cos(a) + v[2]*sin(a)];   // point local -> véhicule
MM_FX = el_fiche_bout();

// ============================================================ 1. COMBINÉ D'INSTRUMENTS (devant le conducteur)
MM_C = [-1085, 370, 880];  MM_CA = 18;
MM_CV = [for (y=[-100, 100]) [-74, y]];                                            // pattes basses vissées
module mm_comb_boitier() mm_face(MM_C, MM_CA) {
    difference() {
        translate([0, 0, -48]) linear_extrude(height=44) rrect(124, 294, 8);
        translate([0, 0, -45.5]) linear_extrude(height=60) rrect(119, 289, 6);
        translate([20, 60, -60]) linear_extrude(height=30) rrect(22.2, 64.2, 2.5);
    }
    for (x=[-50, 50], y=[-130, 0, 130]) translate([x, y, -46]) cylinder(r=3.5, h=8, $fn=20);
    for (p=MM_CV) translate([0, 0, -8]) linear_extrude(height=4) difference() { translate([p[0] + 2, p[1]]) square([22, 22], center=true); translate(p) circle(d=5.3, $fn=20); }
}
module mm_comb_carte() mm_face(MM_C, MM_CA) translate([0, 0, -38]) el_carte(114, 284);
MM_C_C = [20, 60, -51];
module mm_comb_embase() mm_face(MM_C, MM_CA) translate(MM_C_C) mm_arriere() el_embase(64, 22, 14, 2, fond=13);
module mm_comb_composants() mm_face(MM_C, MM_CA) translate([0, 0, -38]) { el_circuit([-20, 0], 26, 26); el_circuit([-20, 45], 14, 18); el_circuit([26, -40], 14, 18); for (k=[0:4]) el_circuit([-40, -110 + k*18], 8, 10); }
module mm_comb_dalle() mm_face(MM_C, MM_CA) translate([0, 0, -16]) linear_extrude(height=7) rrect(118.8, 288.8, 5.8);
module mm_comb_image() mm_face(MM_C, MM_CA) translate([0, 0, -9 - eps]) linear_extrude(height=0.6) {
    for (s=[-1, 1]) translate([0, s*86]) { arc2d(38, 42, -140, 140, 48); for (a=[-140:28:140]) rotate(a) translate([32, 0]) square([7, 1.8], center=true); rotate(-s*40) translate([15, 0]) square([30, 2.4], center=true); circle(5, $fn=24); }
    for (k=[-1:1]) translate([k*14, 0]) square([5, 44 - abs(k)*14], center=true);
}
// électrique et hybride : cadran de puissance (zone de récupération plus épaisse en bas), vitesse, jauge de batterie
module mm_comb_image_ve() mm_face(MM_C, MM_CA) translate([0, 0, -9 - eps]) linear_extrude(height=0.6) {
    translate([0, 86]) { arc2d(38, 42, -140, 60, 40); arc2d(33, 42, 70, 140, 20); rotate(60) translate([33, 0]) square([18, 2.4], center=true); rotate(20) translate([15, 0]) square([30, 2.4], center=true); circle(5, $fn=24); }
    translate([0, -86]) { arc2d(38, 42, -140, 140, 48); for (a=[-140:28:140]) rotate(a) translate([32, 0]) square([7, 1.8], center=true); rotate(40) translate([15, 0]) square([30, 2.4], center=true); circle(5, $fn=24); }
    difference() { square([26, 52], center=true); square([22, 48], center=true); }
    translate([0, -27.5]) square([12, 5], center=true);
    for (k=[0:3]) translate([0, 17.5 - k*11]) square([17, 8], center=true);
}
module mm_comb_cadre() mm_face(MM_C, MM_CA) difference() {
    translate([0, 0, -4]) hull() { linear_extrude(height=3) rrect(134, 304, 10); linear_extrude(height=9) rrect(128, 298, 9); }
    translate([0, 0, -10]) linear_extrude(height=30) rrect(100, 268, 6);
    translate([0, 0, 2]) linear_extrude(height=30) rrect(106.4, 274.4, 7);
}
module mm_comb_vitre() mm_face(MM_C, MM_CA) translate([0, 0, 2]) linear_extrude(height=2) rrect(106, 274, 7);
module mm_comb_vis() mm_face(MM_C, MM_CA) for (p=MM_CV) translate([p[0], p[1], -4]) el_vis(5, 16, 8);
module mm_comb_fiche() mm_face(MM_C, MM_CA) translate(MM_C_C) mm_arriere() el_fiche(64, 22, 14, 2);
// variante : combiné à aiguilles
module mm_comb_b_corps() mm_face(MM_C, MM_CA) { difference() { translate([0, 0, -48]) linear_extrude(height=50) rrect(124, 294, 22); for (s=[-1, 1]) translate([0, s*82, -12]) cylinder(r=52, h=30, $fn=56); translate([0, 0, -10]) linear_extrude(height=30) rrect(70, 44, 5); } }
module mm_comb_b_cadrans() mm_face(MM_C, MM_CA) { for (s=[-1, 1]) translate([0, s*82, -12 - eps]) linear_extrude(height=1) { difference() { circle(51, $fn=56); circle(48, $fn=56); } for (a=[-130:20:130]) rotate(a) translate([41, 0]) square([8, 2], center=true); } translate([0, 0, -10 - eps]) linear_extrude(height=1) for (k=[-2:2]) translate([k*11, 0]) square([4, 34], center=true); }
module mm_comb_b_aiguilles() mm_face(MM_C, MM_CA) for (s=[-1, 1]) translate([0, s*82, -12]) { cylinder(r=7, h=6, $fn=28); rotate(-s*50) translate([0, -1.2, 4]) cube([40, 2.4, 1.4]); }

// ============================================================ 2. ÉCRAN TACTILE CENTRAL
MM_E = [-1095, 0, 985];  MM_EA = 12;
module mm_ecran_coque() mm_face(MM_E, MM_EA) {
    difference() {
        translate([0, 0, -26]) hull() { translate([0, 0, 12]) linear_extrude(height=11) rrect(146, 276, 12); linear_extrude(height=5) rrect(120, 240, 12); }
        translate([0, 0, -23]) hull() { translate([0, 0, 11]) linear_extrude(height=20) rrect(141, 271, 10); linear_extrude(height=5) rrect(116, 236, 10); }
        translate([-20, 40, -40]) linear_extrude(height=30) rrect(18.2, 44.2, 2.5);
    }
    for (x=[-40, 40], y=[-90, 90]) translate([x, y, -24]) cylinder(r=3.5, h=6, $fn=20);
}
module mm_ecran_carte() mm_face(MM_E, MM_EA) translate([0, 0, -18]) { el_carte(106, 220); el_circuit([10, -10], 24, 24, 1.6); el_circuit([10, 40], 14, 18, 1.6); el_circuit([-30, -50], 12, 14, 1.6); }
MM_C_E = [-20, 40, -29];
module mm_ecran_embase() mm_face(MM_E, MM_EA) translate(MM_C_E) mm_arriere() el_embase(44, 18, 10, 2, fond=11);
module mm_ecran_dalle() mm_face(MM_E, MM_EA) translate([0, 0, -10]) linear_extrude(height=6) rrect(134, 262, 4);
module mm_ecran_image() mm_face(MM_E, MM_EA) translate([0, 0, -4 - eps]) linear_extrude(height=0.5) {
    for (i=[0:3], j=[0:1]) translate([20 - j*44, -78 + i*52]) rrect(32, 38, 7);
    translate([54, 0]) square([3, 200], center=true);
}
module mm_ecran_vitre() mm_face(MM_E, MM_EA) translate([0, 0, -2.9]) linear_extrude(height=2.6) rrect(150, 280, 13);
module mm_ecran_pied() {                                                            // support vissé sur la planche
    mm_face(MM_E, MM_EA) translate([-56, 0, -29]) linear_extrude(height=3) rrect(50, 110, 5);
    hull() { mm_face(MM_E, MM_EA) translate([-74, 0, -29]) linear_extrude(height=3) square([8, 100], center=true); translate([-1058, -50, 911]) cube([10, 100, 4]); }
    difference() { translate([-1062, -60, 911]) cube([70, 120, 4]); for (y=[-45, 45]) translate([-1008, y, 900]) cylinder(d=5.4, h=30, $fn=20); }
}
module mm_ecran_vis() for (y=[-45, 45]) translate([-1008, y, 915]) el_vis(5, 16, 8);
module mm_ecran_fiche() mm_face(MM_E, MM_EA) translate(MM_C_E) mm_arriere() el_fiche(44, 18, 10, 2);

// ============================================================ 3. CALCULATEUR MULTIMÉDIA (dans la planche, sous l'écran)
MM_M = [-1080, 0, 770];                                                             // centre de la façade
MM_C_M = [for (c=[[-22, 48, 60, 14], [-22, -34, 60, 14], [14, 48, 44, 10], [14, -20, 40, 8]]) [[c[0], c[1], -130], c[2], 20, c[3]]];
module mm_m() mm_face(MM_M, 0) children();
MM_M_V = [for (z=[-12, -114], y=[-84, 84]) [y, z]];
module mm_mm_bac() mm_m() {
    difference() { translate([-44, -90, -126]) cube([84, 180, 126]); translate([-42, -88, -124]) cube([100, 176, 122]);
                   for (c=MM_C_M) translate([c[0][0], c[0][1], -130]) linear_extrude(height=20) rrect(20.2, c[1] + 0.2, 2.5); }
    for (p=MM_M_V) translate([0, p[0], p[1]]) rotate([0, 90, 0]) translate([0, 0, 26]) difference() { cylinder(r=3.9, h=14, $fn=20); cylinder(r=1.55, h=20, $fn=16); }
    for (y=[-94, 94]) translate([-10, y - 10, 0]) linear_extrude(height=2) difference() { translate([0, y > 0 ? 8 : 12]) square([34, 24], center=true); translate([0, y > 0 ? 12 : 8]) circle(d=5.4, $fn=20); }
}
module mm_mm_carte() mm_m() translate([-34, 0, -62]) rotate([0, 90, 0]) el_carte(116, 166);
module mm_mm_embases() mm_m() { for (c=MM_C_M) translate(c[0]) mm_arriere() el_embase(c[1], c[2], c[3], 2, fond=8); translate([-32.3, -72, -122]) cube([56, 154, 4]); }
module mm_mm_composants() mm_m() translate([-34, 0, -62]) rotate([0, 90, 0]) { el_circuit([10, -30], 30, 30, 2.4); el_circuit([10, 22], 16, 22); el_circuit([-30, 10], 14, 16); for (k=[0:3]) el_circuit([40, -50 + k*24], 12, 14, 3); }
module mm_mm_dissipateur() mm_m() translate([-29.95, -30, -72]) rotate([0, 90, 0]) { translate([0, 0, 0.1]) linear_extrude(height=3) square([46, 46], center=true); for (k=[-4:4]) translate([0, k*5, 3]) linear_extrude(height=14) square([46, 1.6], center=true); }
module mm_mm_capot() mm_m() difference() { union() { translate([40, -90, -126]) cube([2, 180, 126]); } for (p=MM_M_V) translate([30, p[0], p[1]]) rotate([0, 90, 0]) cylinder(d=3.5, h=20, $fn=16); for (k=[-5:5]) translate([38, -30 + k*8 - 2, -98]) cube([8, 4, 56]); }
module mm_mm_vis_capot() mm_m() for (p=MM_M_V) translate([42, p[0], p[1]]) rotate([0, 90, 0]) el_vis_tete(3, 10);
module mm_mm_vis() mm_m() for (y=[-92, 92]) translate([-10, y + (y > 0 ? 4 : -4), 2]) el_vis(5, 14, 8);
module mm_mm_fiches() mm_m() for (c=MM_C_M) translate(c[0]) mm_arriere() el_fiche(c[1], c[2], c[3], 2);

// ============================================================ 4. BOÎTIER TÉLÉMATIQUE ET APPEL D'URGENCE (sous la traverse)
MM_T = [-884, -330, 690];
MM_T_O = [for (x=[-34, 34], y=[-66, 66]) [x, y]];
module mm_t() mm_face(MM_T, 0) children();
module mm_tel_boitier() mm_t() difference() {
    union() { linear_extrude(height=30) rrect(96, 116, 6); el_oreilles(MM_T_O, lg=12, h=4, d=5.4, r=7, axe=1); }
    el_poche_debout([22, 20, 30], 50, 20, 4);  el_poche_debout([22, -36, 30], 24, 14, 4);
    translate([-24, 0, 9]) linear_extrude(height=40) rrect(28, 74, 4);                        // logement de la batterie de secours
}
MM_C_T = [[[22, 20, 30], 50, 20, 10, 2], [[22, -36, 30], 24, 14, 3, 1]];
module mm_tel_embases() mm_t() for (c=MM_C_T) translate(c[0]) el_debout() el_embase(c[1], c[2], c[3], c[4], fond=4);
module mm_tel_batterie() mm_t() translate([-24, 0, 18.4]) rotate([90, 0, 0]) { translate([0, 0, -34]) rcyl(9, 64, 1, 32); translate([0, 0, 30 - eps]) cylinder(r=3, h=3, $fn=20); }
module mm_tel_trappe() mm_t() translate([-24, 0, 28]) { linear_extrude(height=3) rrect(27.6, 73.6, 4); translate([0, 0, 3 - eps]) linear_extrude(height=1) rrect(4, 40, 2); }
module mm_tel_vis() mm_t() for (p=MM_T_O) translate([p[0], p[1], 4]) el_vis(5, 14, 8);
module mm_tel_fiches() mm_t() for (c=MM_C_T) translate(c[0]) el_debout() el_fiche(c[1], c[2], c[3], c[4]);

// ============================================================ 5. ANTENNE DE TOIT (trois fonctions) ET VARIANTE FOUET
MM_TZ = 1400;                                                                       // dessous du pavillon (tôle de 1,2)
MM_A = [-2850, 0, MM_TZ + 1.2];
module mm_ant_profil(d=0) hull() {
    translate([0, 0, 0]) linear_extrude(height=eps) offset(delta=-d) hull() { translate([62, 0]) circle(10, $fn=32); translate([-48, 0]) circle(34, $fn=48); }
    translate([0, 0, 12 - d]) linear_extrude(height=eps) offset(delta=-d) hull() { translate([52, 0]) circle(9, $fn=32); translate([-50, 0]) circle(28, $fn=48); }
    translate([-62, 0, 62 - d]) scale([2.4, 1, 1]) sphere(5 - d*0.6, $fn=20);
}
module mm_ant_joint() translate(MM_A) linear_extrude(height=2.5) difference() { offset(delta=1) hull() { translate([62, 0]) circle(10, $fn=32); translate([-48, 0]) circle(34, $fn=48); } translate([-40, 0]) circle(d=16.4, $fn=32); translate([-8, 0]) circle(d=16.4, $fn=32); }
module mm_ant_socle() translate(MM_A + [0, 0, 2.5]) difference() {
    union() { linear_extrude(height=5) offset(delta=-8.2) hull() { translate([62, 0]) circle(10, $fn=32); translate([-48, 0]) circle(34, $fn=48); } translate([-40, 0, -22]) cylinder(d=15.6, h=23, $fn=32); }
    translate([-8, 0, -1]) cylinder(d=15, h=10, $fn=28);
}
module mm_ant_ecrou() translate([MM_A[0] - 40, 0, MM_TZ]) rotate([180, 0, 0]) difference() { union() { cylinder(r=15, h=1.6, $fn=36); hex(24, 9); } translate([0, 0, -1]) cylinder(d=15.7, h=14, $fn=32); }
module mm_ant_circuits() translate(MM_A + [0, 0, 7.5]) { translate([-30, 0, 0]) linear_extrude(height=1.6) difference() { rrect(72, 28, 4); translate([22, 0]) circle(d=14, $fn=24); } translate([-65, -0.8, 1.5]) linear_extrude(height=32) square([14, 1.6]); }
module mm_ant_pastilles() translate(MM_A + [0, 0, 9.1]) { translate([-34, 0, 0]) linear_extrude(height=4.5) rrect(25, 25, 1); }   // pastille GNSS céramique
module mm_ant_dome() translate(MM_A + [0, 0, 2.5]) difference() { mm_ant_profil(); translate([0, 0, -eps]) mm_ant_profil(2.6); }
MM_C_A = [for (y=[-17, 0, 17]) [[MM_A[0] + 66, y, MM_TZ - 22], 13, 11]];
module mm_ant_cordons() for (k=[0:2]) el_cable([MM_A + [-8 + (k - 1)*3.2, (k - 1)*3, 6], MM_A + [-8 + (k - 1)*3.2, (k - 1)*3, -10], [MM_A[0] + 20, MM_C_A[k][0][1], MM_TZ - 22], MM_C_A[k][0] - [4, 0, 0]], 1.5, 8, 10);
module mm_ant_embases() for (c=MM_C_A) translate(c[0]) el_embase(c[1], c[2], 1, 1, fond=4, prof=14, broche=1.4);
module mm_ant_fiches() for (c=MM_C_A) translate(c[0]) el_fiche(c[1], c[2], 1, 1, prof=14, broche=1.4, corps=14);
module mm_ant_fouet() translate(MM_A) {                                               // variante : antenne fouet (radio)
    linear_extrude(height=2.5) rrect(80, 54, 24); hull() { translate([0, 0, 2.5 - eps]) linear_extrude(height=4) rrect(76, 50, 22); translate([-4, 0, 24]) sphere(10, $fn=24); }
    translate([0, 0, -14]) cylinder(d=15, h=16, $fn=28);
    rotate([0, -35, 0]) { translate([10, 0, 20]) { cylinder(r1=6, r2=4, h=20, $fn=24); } translate([10, 0, 38]) rotate([0, 0, 0]) el_balaye([for (i=[0:80]) [0, 0, i*2.2]], [for (i=[0:80]) i % 2 == 0 ? 3 : 2.4], 12); translate([10, 0, 212]) sphere(4.4, $fn=16); }
}

// ============================================================ 6. HAUT-PARLEURS (porte avant, montant)
MM_H = [-1180, 690, 520];                                                             // centre, face habitacle du panneau de porte
module mm_porte() translate(MM_H) rotate([90, 0, 0]) children();                       // +Z local -> -Y (vers l'habitacle)
MM_H_V = [for (a=[45:90:315]) a];
module mm_hp_saladier() mm_porte() difference() {
    union() {
        rotate_extrude($fn=72) polygon([[66, 0], [82, 0], [82, 3], [68, 3], [68, 6], [64, 6], [63, 2], [36, -42], [36, -46], [40, -46], [67, -2]]);
        for (a=MM_H_V) rotate(a) translate([76, 0, 0]) cylinder(r=9.5, h=3, $fn=28);
        translate([0, 0, -46]) cylinder(r=36.5, h=3, $fn=48);
        translate([48, -12, -31.9]) cube([17, 24, 16]);                                       // socle du connecteur
    }
    for (a=MM_H_V) rotate(a) translate([76, 0, -5]) cylinder(d=4.6, h=12, $fn=16);
    translate([0, 0, -32]) cylinder(r1=41, r2=52, h=17, $fn=56);                              // dégagement derrière la membrane
}
module mm_hp_aimant() mm_porte() { translate([0, 0, -62]) rcyl(36, 16 - 0.1, 2, 48); }
module mm_hp_membrane() mm_porte() rotate_extrude($fn=72) polygon([[0, -26], [12, -28], [16, -33], [50, -5], [50, -3.5], [16, -31], [12, -26], [0, -24]]);
module mm_hp_suspension() mm_porte() rotate_extrude($fn=72) translate([57, 0]) difference() { union() { translate([0, 3]) circle(5.6, $fn=20); translate([-7, -4]) square([4, 6]); translate([4, 2]) square([1.9, 4]); } translate([0, 3]) circle(4.4, $fn=20); translate([-8, -10]) square([4, 4]); translate([-5, -8]) square([10, 10.4]); }
MM_C_H = [57, 0, -35];
module mm_hp_embase() mm_porte() translate(MM_C_H) mm_arriere() el_embase(18, 12, 2, 1, fond=3.1);
module mm_hp_fiche()  mm_porte() translate(MM_C_H) mm_arriere() el_fiche(18, 12, 2, 1);
module mm_hp_vis() mm_porte() for (a=MM_H_V) rotate(a) translate([76, 0, 3]) el_vis_tete(4, 12);
MM_W = [-830, 640, 985];                                                              // tweeter, dans le coin avant de la porte
module mm_tw() translate(MM_W) rotate([90, 0, 0]) children();
module mm_tw_corps() mm_tw() { difference() { union() { translate([0, 0, -14]) rcyl(19, 16, 1.5, 40); rcyl(23, 3, 1, 48); } translate([0, 0, 0.5]) cylinder(r=17.5, h=10, $fn=40); } translate([0, 0, -20]) cylinder(r=14, h=7, $fn=36); }
module mm_tw_dome() mm_tw() translate([0, 0, 0.51]) { intersection() { translate([0, 0, -12]) sphere(17, $fn=40); cylinder(r=12.5, h=10, $fn=40); } difference() { cylinder(r=17.3, h=1.2, $fn=40); translate([0, 0, -1]) cylinder(r=12, h=4, $fn=40); } }
module mm_tw_embase() mm_tw() translate([0, 0, -23]) mm_arriere() el_embase(16, 10, 2, 1, fond=3.1, prof=14);
module mm_tw_fiche()  mm_tw() translate([0, 0, -23]) mm_arriere() el_fiche(16, 10, 2, 1, prof=14, corps=14);

// ============================================================ 7. MICROPHONE (dans la platine de pavillon)
MM_PF = [-1500, 0, MM_TZ];                                                             // platine de pavillon, dessus contre le toit
module mm_platine() translate(MM_PF) difference() {
    translate([0, 0, -36]) { hull() { translate([0, 0, 8]) linear_extrude(height=28) rrect(200, 150, 14); linear_extrude(height=2) rrect(184, 134, 14); } }
    translate([0, 0, -33.5]) hull() { translate([0, 0, 8]) linear_extrude(height=40) rrect(195, 145, 12); linear_extrude(height=2) rrect(179, 129, 12); }
    translate([-64, 40, -40]) linear_extrude(height=20) rrect(24.4, 16.4, 4);              // grille du micro
    translate([-30, -35, -40]) cylinder(r=13.2, h=20, $fn=36);                             // bouton d'appel d'urgence
    for (x=[-60, 85]) translate([x, x > 0 ? 0 : -50, -40]) cylinder(d=4.5, h=20, $fn=16);
}
module mm_platine_vis() translate(MM_PF) for (x=[-60, 85]) translate([x, x > 0 ? 0 : -50, -36]) rotate([180, 0, 0]) el_vis_tete(4, 42);
module mm_platine_bouton() translate(MM_PF + [-30, -35, 0]) { translate([0, 0, -38]) rcyl(12.8, 12, 1.5, 36); translate([0, 0, -26.5]) cylinder(r=16, h=3, $fn=36); translate([0, 0, -23.6]) cylinder(r=5, h=23.6, $fn=20); }
module mm_micro() translate(MM_PF + [-64, 40, 0]) {
    difference() { translate([0, 0, -36.4]) linear_extrude(height=20) rrect(24, 16, 4); for (i=[-2:2], j=[-1:1]) translate([i*4, j*4, -38]) cylinder(d=1.8, h=6, $fn=10); translate([10, 0, -23]) el_x(10) rrect(14.1, 10.1, 2.5); }
    translate([0, 0, -33.4 + eps]) linear_extrude(height=2) difference() { rrect(32, 22, 3); rrect(23.9, 15.9, 4); }                 // collerette de clipsage
}
MM_C_MI = MM_PF + [-64 + 15, 40, -23];
module mm_micro_embase() translate(MM_C_MI) el_embase(14, 10, 3, 1, fond=4.9, prof=14);
module mm_micro_fiche()  translate(MM_C_MI) el_fiche(14, 10, 3, 1, prof=14, corps=14);

// ============================================================ 8. PRISES USB (console centrale)
MM_U = [-1235, 0, 580];  MM_UA = 36.87;                                       // centre du pan incliné de la console
module mm_u() mm_face(MM_U, MM_UA) children();
module mm_usb_corps() mm_u() difference() {
    union() { linear_extrude(height=3) rrect(38, 72, 6); translate([0, 0, -34]) linear_extrude(height=34 + eps) rrect(29, 60, 3); for (s=[-1, 1]) translate([0, s*30, -23.5]) rotate([90, 0, 90]) linear_extrude(height=10, center=true) polygon([[0, 0], [s*2.5, 9], [0, 9]]); }
    translate([0, 15, -14]) linear_extrude(height=30) rrect(6.4, 14.4, 0.6);                  // prise de type A
    translate([0, -15, -14]) linear_extrude(height=30) rrect(3.6, 9.4, 1.7);                  // prise de type C
    translate([0, 0, -36]) linear_extrude(height=6) rrect(16.2, 36.2, 2.5);
}
module mm_usb_contacts() mm_u() { translate([1.4, 15, -14.05]) linear_extrude(height=14) square([2, 12], center=true); translate([0, -15, -14.05]) linear_extrude(height=13) square([0.9, 6.6], center=true); }
MM_C_U = [0, 0, -35];
module mm_usb_embase() mm_u() translate(MM_C_U) mm_arriere() el_embase(36, 16, 8, 2, fond=4.9);
module mm_usb_fiche()  mm_u() translate(MM_C_U) mm_arriere() el_fiche(36, 16, 8, 2);

// ============================================================ 9. CAMÉRA DE RECUL (hayon)
MM_R = [-3300, 0, 900];                                                                // hayon : face intérieure x = -3300
module mm_cam() translate(MM_R) rotate([0, 0, 0]) children();
module mm_camera_corps() mm_cam() {
    difference() { translate([4, 0, 0]) rbox([30, 30, 30], 3, 8); translate([14, 0, 0]) el_x(10) rrect(22.1, 14.1, 2.5); }
    translate([-10, 0, 0]) rotate([0, -90 - 20, 0]) difference() { cylinder(r=11, h=9, $fn=36); translate([0, 0, 7.95]) cylinder(r=8.7, h=5, $fn=36); }
    translate([8, 0, 0]) difference() { rotate([0, 90, 0]) linear_extrude(height=3) rrect(34, 64, 4); translate([-1, 0, 0]) el_x(6) square([29.6, 29.6], center=true); for (s=[-1, 1]) translate([-1, s*25, 0]) rotate([0, 90, 0]) cylinder(d=4.4, h=6, $fn=16); }
}
module mm_camera_objectif() mm_cam() translate([-10, 0, 0]) rotate([0, -110, 0]) translate([0, 0, 8]) intersection() { translate([0, 0, -6]) sphere(10.5, $fn=40); cylinder(r=8.5, h=10, $fn=36); }
module mm_camera_embase() mm_cam() translate([22, 0, 0]) el_embase(22, 14, 4, 1, fond=4);
module mm_camera_fiche()  mm_cam() translate([22, 0, 0]) el_fiche(22, 14, 4, 1);
module mm_camera_vis() mm_cam() for (s=[-1, 1]) translate([11, s*25, 0]) rotate([0, 90, 0]) el_vis_tete(4, 12);

// ============================================================ 10. CÂBLES
MM_GX = -860;  MM_GZ = 798;                                                            // gaine sur la traverse
module mm_c(pts, r=2.6, coude=18) el_cable(pts, r, coude, 10);
module mm_gaine() el_gaine([[MM_GX, -560, MM_GZ], [MM_GX, 600, MM_GZ], [-800, 628, 840], [-668, 632, 930], [-1170, 541, 1318], [-1290, 500, MM_TZ - 7], [-1440, 300, MM_TZ - 7], [-1640, 240, MM_TZ - 7], [-2700, 240, MM_TZ - 7], [-3160, 300, MM_TZ - 7]], 6, 24, 10, 10);
module mm_cables_planche() {
    for (c=MM_C_M) let(p = mm_pt(MM_M, 0, c[0] - [0, 0, MM_FX])) mm_c([p, [-896, p[1], p[2]], [-896, p[1] + 5, MM_GZ], [MM_GX, p[1] + 16, MM_GZ + 1]], 3, 8);
    let(p = mm_pt(MM_C, MM_CA, MM_C_C - [0, 0, MM_FX]), q = mm_pt(MM_C, MM_CA, MM_C_C - [0, 0, MM_FX + 26])) mm_c([p, q, [-890, 420, 830], [MM_GX, 400, MM_GZ]], 3.5);
    let(p = mm_pt(MM_E, MM_EA, MM_C_E - [0, 0, MM_FX]), q = mm_pt(MM_E, MM_EA, MM_C_E - [0, 0, MM_FX + 14])) mm_c([p, q, [-962, 78, 925], [-955, 110, 870], [-880, 130, 815], [MM_GX, 140, MM_GZ]], 3, 14);
    for (c=MM_C_T) let(p = mm_pt(MM_T, 0, c[0] + [0, 0, MM_FX])) mm_c([p, p - [12, 0, 0], p + [-14, -8, 90], [MM_GX - 4, p[1] - 18, MM_GZ + 2]], 3, 12);
    let(p = mm_pt(MM_U, MM_UA, MM_C_U - [0, 0, MM_FX]), q = mm_pt(MM_U, MM_UA, MM_C_U - [0, 0, MM_FX + 16])) mm_c([p, q, [-1080, 30, 590], [-955, 72, 610], [-955, 72, 660], [-900, 90, 720], [-899, 94, MM_GZ - 2], [MM_GX, 100, MM_GZ + 1]], 3, 22);
}
module mm_cables_porte() {                                                              // une porte ; l'autre est symétrique
    let(p = MM_H + [MM_C_H[0], -MM_C_H[2] + MM_FX, MM_C_H[1]]) mm_c([[MM_GX, 540, MM_GZ], [-800, 600, 760], [-745, 650, 700], [-745, 745, 640], [-900, 775, 560], [p[0], p[1] + 14, p[2]], p], 3, 24);
    let(p = MM_W + [0, 23 + 14.3 + 14, 0]) mm_c([[-745, 735, 648], [-760, 740, 760], [-800, 728, 960], [MM_W[0], 712, MM_W[2]], p], 2.4, 14);
}
module mm_cables_toit() {
    let(p = MM_C_MI + [14.3 + 14, 0, 0]) mm_c([p, p + [16, 4, 4], [-1440, 120, MM_TZ - 5], [-1500, 270, MM_TZ - 6]], 2, 10);
    for (c=MM_C_A) let(p = c[0] + [14.3 + 14, 0, 0]) mm_c([p, p + [16, 0, 0], p + [60, 60, 14], [-2650, 236, MM_TZ - 7]], 2, 12);
    let(p = MM_R + [22 + MM_FX, 0, 0]) mm_c([[-3140, 296, MM_TZ - 7], [-3215, 300, MM_TZ - 24], [-3288, 340, 1320], [-3290, 420, 1200], [-3290, 420, 940], [-3262, 120, 890], [p[0] + 14, 20, 900], p], 3, 26);
}

// ============================================================ CONTEXTE
module mm_coque_planche(e=0) union() {
    hull() { translate([-860 + e, -645 + e, 600]) cube([330, 1290 - 2*e, 310 - e]); translate([-1080 + e, -645 + e, 680]) cube([10, 1290 - 2*e, 190 - e]); }
    hull() { translate([-1072 + e, 200 + e, 780]) cube([20, 340 - 2*e, 160 - e]); translate([-860, 230 + e, 780]) cube([20, 280 - 2*e, 136 - e]); }   // casquette du combiné
}
module mm_planche() difference() {
    union() {
        difference() { mm_coque_planche(0); translate([0, 0, -eps]) mm_coque_planche(4); }
        hull() { translate([-1044, -64, 865]) cube([56, 128, 46]); translate([-1072, -70, 862]) cube([90, 140, 6]); }   // bossage d'appui du support d'écran
    }
    translate([-900, -700, 590]) cube([400, 1400, 14]);  translate([-540, -641, 600]) cube([40, 1282, 300]);
    mm_face(MM_C, MM_CA) translate([0, 0, -60]) linear_extrude(height=200) rrect(136, 306, 10);                // ouverture du combiné
    translate([-1200, -91, 723]) cube([160, 182, 92]);                                                   // logement du calculateur multimédia
    translate([-1200, -112, 742]) cube([118.2, 224, 36]);
    for (y=[-96, 96]) translate([-1100, y, 760]) rotate([0, 90, 0]) cylinder(d=5.05, h=40, $fn=20);
    for (y=[-45, 45]) translate([-1008, y, 880]) cylinder(d=5.05, h=60, $fn=20);
    for (y=[-60, 60]) translate([-980, 78, 890]) cylinder(r=10, h=40, $fn=28);                            // passage du câble d'écran
    translate([-1012, 78, 870]) cube([60, 22, 60], center=false);
    translate([-740, 616, 880]) cube([90, 27, 40]);                                                       // passage de la gaine vers le montant
    translate([-1000, -111, 590]) cube([90, 222, 52]);                                                   // appui de la console
    for (s=[-1, 1]) translate([-755, s*643, 708]) rotate([90, 0, 0]) cylinder(r=11, h=20, center=true, $fn=28);
}
module mm_supports() {
    translate([MM_GX, -640, 768]) rotate([-90, 0, 0]) cylinder(r=22, h=1280, $fn=40);                        // traverse
    difference() { translate([MM_T[0], MM_T[1] - 78, 636]) cube([3, 156, 126]); for (p=MM_T_O) translate([MM_T[0] - 5, MM_T[1] + p[1], MM_T[2] + p[0]]) rotate([0, 90, 0]) cylinder(d=5.05, h=20, $fn=20); translate([MM_GX, -640, 768]) rotate([-90, 0, 0]) cylinder(r=21.9, h=1280, $fn=40); }
    difference() {                                                                                        // consoles du combiné
        union() {
            mm_face(MM_C, MM_CA) for (p=MM_CV) translate([p[0] - 6, p[1] - 11, -11]) cube([17, 22, 3]);
            for (p=MM_CV) let(q = mm_pt(MM_C, MM_CA, [p[0] - 4, p[1], -16])) hull() { mm_face(MM_C, MM_CA) translate([p[0] - 6, p[1] - 11, -11]) cube([5, 22, 2]); translate([-1076, q[1] - 11, 785]) cube([6, 22, 4]); }
        }
        mm_face(MM_C, MM_CA) for (p=MM_CV) translate([p[0], p[1], -40]) cylinder(d=5.05, h=60, $fn=20);
    }
}
module mm_console() difference() {
    translate([-1500, -110, 160]) { cube([580, 220, 360]); translate([220, 0, 355]) hull() { cube([360, 220, 5]); translate([90, 0, 120]) cube([270, 220, 5]); } }
    translate([-1496, -106, 150]) cube([572, 212, 366]);
    translate([-1272, -106, 510]) hull() { cube([348, 212, 5]); translate([90, 0, 112]) cube([258, 212, 5]); }
    mm_u() translate([0, 0, -60]) linear_extrude(height=61) rrect(29.6, 60.6, 3);
    translate([-955, 72, 600]) cylinder(r=9, h=60, $fn=28);
}
module mm_pavillon() {
    difference() { translate([-3200, -560, MM_TZ]) cube([1900, 1120, 1.2]); translate([-2620, -500, MM_TZ - 5]) cube([960, 670, 10]); for (x=[-40, -8]) translate([MM_A[0] + x, 0, MM_TZ - 5]) cylinder(d=16, h=10, $fn=32);
                   for (x=[-60, 85]) translate(MM_PF + [x, x > 0 ? 0 : -50, -5]) cylinder(d=4.05, h=10, $fn=16); }
    for (s=[-1, 1]) mirror([0, s > 0 ? 0 : 1, 0]) {
        translate([-3200, 556, 1354]) cube([2060, 40, 46]);
        hull() { translate([-1180, 556, 1354]) cube([40, 40, 46]); translate([-640, 645, 930]) cube([40, 40, 46]); }
        translate([-640, 645, 600]) cube([40, 40, 340]);
    }
}
module mm_panneau_porte() {
    difference() {
        union() { translate([-2000, 690, 250]) cube([1280, 2, 680]); hull() { translate([-1000, 690, 928]) cube([280, 2, 2]); translate([-860, 660, 1010]) cube([80, 2, 20]); } }
        translate(MM_H - [0, 5, 0]) rotate([-90, 0, 0]) cylinder(r=70, h=20, $fn=64);
        translate([-745, 680, 674]) rotate([-90, 0, 0]) cylinder(r=10, h=20, $fn=28);
        translate([MM_W[0], 630, MM_W[2]]) rotate([-90, 0, 0]) cylinder(r=26.9, h=80, $fn=48);
        for (a=MM_H_V) translate(MM_H + [76*cos(a), -5, 76*sin(a)]) rotate([-90, 0, 0]) cylinder(d=4.05, h=20, $fn=16);
    }
    difference() { translate([MM_W[0], 640, MM_W[2]]) rotate([-90, 0, 0]) cylinder(r=27, h=40, $fn=48); translate([MM_W[0], 630, MM_W[2]]) rotate([-90, 0, 0]) cylinder(r=19.2, h=60, $fn=40); }
    difference() { translate([-722, 660, 250]) cube([2, 110, 680]); translate([-730, 745, 640]) rotate([0, 90, 0]) cylinder(r=12, h=20, $fn=32); translate([-730, 650, 560]) cube([20, 40, 200]); }
}
module mm_hayon() difference() {
    union() { translate([-3302, -520, 500]) cube([2, 1040, 890]); for (s=[-1, 1]) translate([-3302, s*535 - 15, 500]) cube([60, 30, 890]); translate([-3302, -550, 1370]) cube([100, 1100, 20]); }
    translate([-3310, 0, 1170]) rotate([0, 90, 0]) linear_extrude(height=20) rrect(300, 780, 40);
    translate(MM_R - [20, 0, 0]) el_x(40) rrect(31, 31, 4);
    for (s=[-1, 1]) translate(MM_R + [-10, s*25, 0]) rotate([0, 90, 0]) cylinder(d=4.05, h=20, $fn=16);
    translate([-3252, 284, 1360]) cube([66, 34, 40]);
}
