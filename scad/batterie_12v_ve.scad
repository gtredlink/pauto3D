// Thème BATTERIE 12 V DU VÉHICULE ÉLECTRIQUE — batterie de servitude, capteur de batterie, boîtier de fusibles
// de puissance, câbles ; le convertisseur DC/DC qui la recharge est montré en contexte (voir le thème
// « Onduleur et convertisseur DC/DC »). Pas de démarreur ni d'alternateur sur un véhicule électrique.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au sol, à l'aplomb de
// l'essieu avant. Unités : mm.
// Implantation (comme la scène vehicule_ev) : compartiment avant, côté gauche, au-dessus du convertisseur DC/DC.
// Selon les constructeurs : compartiment avant droit ou gauche, ou coffre.
// Modèle représenté : batterie AGM ; variante lithium 12 V en sous-repère.
// Toutes les pièces sont modélisées en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

// ---------- cotes générales
B12_C = [520, 470];                         // centre de la batterie en plan
B12_Z0 = 650;                               // dessous de la batterie (dessus du bac)
B12_S = [242, 175, 190];                    // AGM : longueur (X), largeur (Y), hauteur (Z)
B12_POS = [B12_C[0] + 92, B12_C[1] - 55];   // borne + (avant)
B12_NEG = [B12_C[0] - 92, B12_C[1] - 55];   // borne − (arrière)
B12_ZT = B12_Z0 + B12_S[2];                 // dessus du couvercle
B12_DCDC = [480, 380, 580];

// ============================================================ BATTERIE AGM (variante A) ET LITHIUM 12 V (variante B)
module b12_agm() translate([B12_C[0], B12_C[1], B12_Z0]) {
    linear_extrude(height=B12_S[2] - 14) rrect(B12_S[0], B12_S[1], 6);
    for (s=[-1, 1]) translate([0, s*(B12_S[1]/2 + 4), 0]) linear_extrude(height=10) square([B12_S[0] - 10, 10], center=true);   // rebords de pied
    translate([0, 0, B12_S[2] - 14 - eps]) difference() {                                                                          // couvercle
        linear_extrude(height=14) rrect(B12_S[0] + 2, B12_S[1] + 2, 7);
        for (p=[B12_POS, B12_NEG]) translate([p[0] - B12_C[0], p[1] - B12_C[1], 4]) linear_extrude(height=12) rrect(36, 36, 6);
        translate([0, 40, 10]) linear_extrude(height=6) rrect(160, 40, 8);                                                       // poignée escamotable
    }
    translate([0, 40, B12_S[2] - 6]) rotate([0, 90, 0]) cylinder(r=3, h=150, center=true, $fn=12);
    translate([-B12_S[0]/2 + 20, 0, B12_S[2] - 10]) cylinder(r=5, h=6, $fn=16);                                                   // évent central
}
module b12_agm_bornes() for (p=[B12_POS, B12_NEG]) translate([p[0], p[1], B12_ZT - 10]) cylinder(r1=9.8, r2=8.6, h=20, $fn=32);
module b12_agm_etiquette() translate([B12_C[0] + B12_S[0]/2, B12_C[1], B12_Z0 + 90]) rotate([0, 90, 0]) linear_extrude(height=1) rrect(110, 140, 4);
module b12_lithium() translate([B12_C[0], B12_C[1], B12_Z0]) {
    linear_extrude(height=150) rrect(200, 150, 14);
    translate([0, 0, 150 - eps]) linear_extrude(height=8) rrect(190, 140, 12);
    for (x=[-70, 70]) translate([x, -40, 158 - eps]) { cylinder(r=12, h=6, $fn=6); translate([0, 0, 6]) cylinder(r=3, h=12, $fn=12); }   // goujons M6
    translate([0, 40, 158 - eps]) difference() { rbox_v([40, 22, 18], 3); translate([0, 0, 4]) rbox_v([34, 16, 18], 2); }           // connecteur de communication
    for (s=[-1, 1]) translate([0, s*79, 0]) linear_extrude(height=10) square([190, 8], center=true);
}

// ============================================================ BAC ET FIXATION
module b12_bac() translate([B12_C[0], B12_C[1], B12_Z0 - 10]) {
    difference() {
        union() { linear_extrude(height=30) rrect(B12_S[0] + 30, B12_S[1] + 30, 10);
                  translate([0, B12_S[1]/2 + 13, 0]) cylinder(r=11, h=20, $fn=32); }                                                    // bossage de la vis de bride
        translate([0, 0, 10]) linear_extrude(height=30) rrect(B12_S[0] + 16, B12_S[1] + 20, 6);
        translate([0, B12_S[1]/2 + 16, 35]) cube([124, 34, 30.1], center=true);                                                         // dégagement de la bride
        translate([0, B12_S[1]/2 + 13, -10]) cylinder(r=4.05, h=50, $fn=16);
        for (x=[-1, 1]) translate([x*70, 0, -1]) linear_extrude(height=12) rrect(40, 60, 8); }
    for (x=[-1, 1], y=[-1, 1]) translate([x*(B12_S[0]/2 + 24), y*(B12_S[1]/2 - 30), 0]) difference() {
        linear_extrude(height=10) hull() { circle(12, $fn=24); translate([-x*20, 0]) circle(12, $fn=24); } translate([0, 0, -1]) cylinder(r=5, h=12, $fn=16); }
    translate([B12_S[0]/2 + 4, -30, 10 - eps]) cube([10, 60, 30]);                                                                      // butée avant
}
module b12_bride() {
    translate([B12_C[0], B12_C[1] + B12_S[1]/2 + 6, B12_Z0 + 10]) rotate([0, 0, 0]) difference() {
        hull() { translate([-60, 0, 0]) cube([120, 14, 12]); translate([-30, 6, 12]) cube([60, 8, 8]); }
        translate([0, 7, -1]) cylinder(r=5, h=30, $fn=16); }
    translate([B12_C[0], B12_C[1] + B12_S[1]/2 + 13, B12_Z0 + 22]) { cylinder(r=9, h=2, $fn=20); translate([0, 0, 2]) cylinder(r=7, h=7, $fn=6);
                                                                     translate([0, 0, -40]) cylinder(r=4, h=40, $fn=12); }
}

// ============================================================ CAPTEUR DE BATTERIE (IBS) SUR LA BORNE NÉGATIVE
module b12_ibs() translate([B12_NEG[0], B12_NEG[1], B12_ZT - 4]) {
    difference() { cylinder(r=16, h=18, $fn=32); translate([0, 0, -1]) cylinder(r1=10, r2=8.8, h=20, $fn=32); translate([-20, -1.5, -1]) cube([20, 3, 20]); }
    translate([-14, -20, 2]) cube([10, 8, 14]);                                                                   // serrage
    translate([-47, 0, 15.1]) rbox([65, 34, 20], 4);                                                                 // boîtier électronique (shunt)
    translate([-60, 22, 15.1]) difference() { rbox([24, 18, 16], 3); translate([0, 4, 0]) rbox([19, 14, 12], 2); }  // connecteur LIN
    translate([-90, 0, 6]) { cylinder(r=11.5, h=6, $fn=24); translate([0, 0, 6]) cylinder(r=4, h=14, $fn=12); }       // goujon de masse
}

// ============================================================ BOÎTIER DE FUSIBLES DE PUISSANCE SUR LA BORNE POSITIVE
B12_FB = [B12_POS[0] - 10, B12_POS[1] + 70, B12_ZT + 4];
module b12_porte_fusibles() {
    difference() {
        union() {
            translate([B12_POS[0], B12_POS[1], B12_ZT - 4]) cylinder(r=16, h=18, $fn=32);                                   // collier sur la borne +
            hull() { translate([B12_POS[0], B12_POS[1], B12_ZT + 2]) cylinder(r=14, h=12, $fn=24); translate(B12_FB + [0, -59, 0]) cube([36, 10, 12]); }
        }
        translate([B12_POS[0], B12_POS[1], B12_ZT - 10]) cylinder(r1=9.85, r2=8.65, h=20.01, $fn=32);
        translate([B12_POS[0], B12_POS[1], B12_ZT]) cylinder(r=8.65, h=40, $fn=32);
        translate(B12_FB + [0, 0, 20]) rbox([66, 110, 32], 4);
    }
    difference() { translate(B12_FB + [0, 0, 16]) rbox([74, 120, 32], 5); translate(B12_FB + [0, 0, 20]) rbox([66, 110, 32], 4);
                   for (k=[0, 2]) translate(B12_FB + [35, -36 + k*36, 26]) cube([12, 17, 18], center=true); }                       // sorties de câble
    translate(B12_FB + [-32, -45, 3]) cube([14, 90, 11]);                                                                     // barre commune, côté borne +
    for (k=[0:2]) { translate(B12_FB + [26, -36 + k*36, 3]) cylinder(r=6.9, h=11, $fn=6); translate(B12_FB + [26, -36 + k*36, 13]) cylinder(r=3, h=14, $fn=12); }   // goujons de sortie
}
module b12_porte_fusibles_couvercle() translate(B12_FB + [0, 0, 32]) difference() { linear_extrude(height=10) rrect(78, 124, 6); translate([0, 0, -1]) linear_extrude(height=8) rrect(68, 114, 4); }
module b12_fusibles() for (k=[0:2]) translate(B12_FB + [0, -36 + k*36, 15]) {
    difference() { cube([64, 18, 2], center=true); for (s=[-1, 1]) translate([s*26, 0, 0]) cylinder(r=3.4, h=4, center=true, $fn=12); }
    translate([0, 0, 4]) rbox([30, 18, 10], 2);
}

// ============================================================ CÂBLES : POSITIF VERS LE DC/DC ET LA BOÎTE À FUSIBLES, TRESSE DE MASSE
module b12_cable_pos() {
    pipe([B12_FB + [62, -36, 20.5], [700, 449, B12_FB[2] + 20.5], [704, 560, 840], [690, 606, 650], [620, 612, 600], [B12_DCDC[0] + 80, 606, 600], [B12_DCDC[0] + 80, B12_DCDC[1] + 171.9, 600]], 8, 16);   // arrive dans l'axe de la borne du DC/DC
    pipe([B12_FB + [62, 36, 20.5], [690, 530, B12_FB[2] + 24], [650, 616, 900], [460, 616, 800], [345, 600, 760], [317.9, 600, 760]], 6, 16);
}
module b12_cosses() {
    for (y=[-36, 36]) translate(B12_FB + [26, y, 16.05]) {                                                                     // cosse à œillet serrée avec le fusible
        difference() { hull() { cylinder(r=7.5, h=3, $fn=20); translate([16, 0, 0]) cylinder(r=6, h=3, $fn=20); } translate([0, 0, -1]) cylinder(r=3.2, h=6, $fn=12); }
        translate([14, 0, 4.5]) rotate([0, 90, 0]) cylinder(r=6.5, h=16, $fn=20);
        translate([0, 0, 3 - eps]) difference() { hex(10, 5); translate([0, 0, -1]) cylinder(r=3.02, h=8, $fn=12); }
    }
    translate([300, 600, 760]) rotate([0, 90, 0]) cylinder(r=9, h=24, center=true, $fn=20);
}
module b12_cable_cache() translate([B12_POS[0], B12_POS[1], B12_ZT + 14]) cylinder(r=9.5, h=7, $fn=24);
module b12_tresse() {
    difference() { hull() { translate([B12_NEG[0] - 90, B12_NEG[1], B12_ZT + 8]) cylinder(r=10, h=3, $fn=20); translate([B12_NEG[0] - 120, B12_NEG[1], B12_ZT + 9.5]) cube([12, 22, 3], center=true); }
                   translate([B12_NEG[0] - 90, B12_NEG[1], B12_ZT]) cylinder(r=4.1, h=30, $fn=16); }
    hull() { translate([B12_NEG[0] - 120, B12_NEG[1], B12_ZT + 9.5]) cube([12, 22, 3], center=true); translate([B12_NEG[0] - 150, B12_NEG[1], B12_Z0 + 40]) cube([3, 22, 12], center=true); }
    hull() { translate([B12_NEG[0] - 150, B12_NEG[1], B12_Z0 + 40]) cube([3, 22, 12], center=true); translate([B12_NEG[0] - 160, B12_NEG[1], B12_Z0 - 30]) cube([12, 22, 3], center=true); }
}

// ============================================================ CONTEXTE : CONVERTISSEUR DC/DC (sous la batterie)
module b12_dcdc() translate(B12_DCDC) {
    rbox([220, 260, 110], 10, 10);
    for (k=[-4:4]) translate([k*22, 0, 54]) rbox_v([8, 210, 8], 3);
    translate([80, 130 - eps, 20]) rotate([-90, 0, 0]) { cylinder(r=16, h=16, $fn=32); translate([0, 0, 16]) cylinder(r=5, h=18, $fn=16); }
}
