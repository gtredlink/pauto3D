// Thème CAPTEURS DU VÉHICULE (châssis, habitacle, aide à la conduite) — vue d'implantation, toutes motorisations.
// Caisse simplifiée en contexte (plancher, roues, pare-brise, pare-chocs, tablier, passages de roue) et les organes
// qui portent les capteurs (moyeu et frein avant gauche, colonne de direction, pédale de frein, boîte de vitesses,
// vase d'expansion, bocal de liquide de frein, essieu arrière, rétroviseur intérieur).
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut, origine au sol à l'aplomb de
// l'essieu avant. Conduite à gauche : le conducteur est du côté +Y. Unités : mm.
// Les capteurs sont à l'échelle réelle, donc petits devant la caisse : l'éclaté les écarte de 120 à 300 mm.
// Sur un véhicule électrique, la boîte et son contacteur de recul n'existent pas (réducteur) : dit dans la fiche.
// Géométrie représentative des familles, sans référence de produit. L'éclaté est fait par le visualiseur.
include <common.scad>

// ---------- gabarit de caisse
CPV_AV_X   = 860;                 // nez du pare-chocs avant (au centre)
CPV_AR_X   = -3400;               // arrière du pare-chocs arrière (au centre)
CPV_CAISSE_Y = 850;               // demi-largeur des pare-chocs
CPV_BOMB   = 60;                  // retrait des extrémités du pare-chocs (bombé en plan)
CPV_TAB_X  = -505;                // face moteur du tablier
CPV_PB0    = [-600, 0, 1000];     // bas du pare-brise (face intérieure)
CPV_PB1    = [-1400, 0, 1400];    // haut du pare-brise
CPV_PB_U   = (CPV_PB1 - CPV_PB0) / norm(CPV_PB1 - CPV_PB0);     // direction montante dans le plan du vitrage
CPV_PB_N   = [-CPV_PB_U[2], 0, CPV_PB_U[0]];                     // normale vers l'habitacle
CPV_PB_L   = norm(CPV_PB1 - CPV_PB0);

function cpv_xav(y) = CPV_AV_X - CPV_BOMB * pow(y / CPV_CAISSE_Y, 2);   // face avant du pare-chocs avant
function cpv_xar(y) = CPV_AR_X + CPV_BOMB * pow(y / CPV_CAISSE_Y, 2);   // face arrière du pare-chocs arrière
function cpv_nav(y) = let(d = 2*CPV_BOMB*y/pow(CPV_CAISSE_Y, 2)) atan2(d, 1);   // angle de la normale extérieure avant dans le plan XY
function cpv_nar(y) = let(d = 2*CPV_BOMB*y/pow(CPV_CAISSE_Y, 2)) atan2(d, -1);

// repère « vitrage » : X le long du pare-brise vers le haut, Y = Y véhicule, Z vers l'habitacle ; s = abscisse
module cpv_vitrage(s, y) {
    o = CPV_PB0 + CPV_PB_U * s + [0, y, 0];
    multmatrix([[CPV_PB_U[0], 0, CPV_PB_N[0], o[0]], [CPV_PB_U[1], 1, CPV_PB_N[1], o[1]], [CPV_PB_U[2], 0, CPV_PB_N[2], o[2]], [0, 0, 0, 1]]) children();
}
module cpv_embase(w=16, h=20, L=16) rotate([0, 90, 0]) {          // connecteur creux ouvert vers +X local
    linear_extrude(height=L) difference() { rrect(h, w, 2.5); rrect(h - 4, w - 4, 1.5); }
    linear_extrude(height=3) rrect(h, w, 2.5);
}

// ============================================================ 1. CAPTEUR ABS (roue avant gauche, lecture axiale de la bague magnétique du roulement)
CPV_AXE_AV = [0, 0, WR];
CPV_ABS_R  = 44;                  // rayon de lecture sur la bague
CPV_ABS_Y  = 633;                 // pointe du capteur (bague magnétique en y 634..640)
module cpv_abs() translate([0, CPV_ABS_Y, WR + CPV_ABS_R]) rotate([90, 0, 0]) {
    cylinder(r=8, h=40, $fn=32);
    translate([0, 0, 40 - eps]) linear_extrude(height=5) difference() { hull() { circle(11, $fn=32); translate([0, 20]) circle(6.5, $fn=24); } translate([0, 20]) circle(3.3, $fn=16); }
    translate([0, 0, 45 - eps]) cylinder(r1=9, r2=6, h=12, $fn=32);
}
module cpv_abs_cable() pipe([[0, CPV_ABS_Y - 55, WR + CPV_ABS_R], [0, 560, WR + 85], [-60, 560, 560], [-100, 588, 690]], 3.2, 12);
module cpv_abs_connecteur() translate([-100, 591, 690]) { rbox([30, 14, 22], 3, 8); translate([0, 7, 0]) cube([10, 4, 8], center=true); }   // clipsé au passage de roue
module cpv_abs_vis() translate([0, CPV_ABS_Y - 45, WR + CPV_ABS_R + 20]) rotate([90, 0, 0]) { cylinder(r=6, h=1, $fn=24); translate([0, 0, 1 - eps]) hex(10, 5); translate([0, 0, -22]) cylinder(r=3, h=22 + eps, $fn=16); }

// ============================================================ 2. TÉMOIN D'USURE DE PLAQUETTES (plaquette intérieure, étrier avant gauche)
CPV_WEAR = [142*cos(45) - 57*sin(45), 693, WR + 142*sin(45) + 57*cos(45)];   // bout de la plaquette intérieure
module cpv_temoin() translate(CPV_WEAR) { rbox([14, 10, 14], 2, 8); translate([0, 0, -7]) rotate([90, 0, 0]) cylinder(r=3, h=12, center=true, $fn=16); }
module cpv_temoin_fil() pipe([CPV_WEAR + [0, 0, 6], [60, 676, 476], [50, 646, 500], [20, 628, 560], [-20, 622, 620], [-55, 612, 680], [-60, 609, 706]], 1.7, 10);   // contourne le bord intérieur de la jante, côté roue de la doublure
module cpv_temoin_connecteur() translate([-60, 608, 712]) rbox([22, 12, 16], 2.5, 8);   // clipsé dans le passage de roue

// ============================================================ 3. CAPTEUR D'ANGLE DE BRAQUAGE (sous le volant, avec le contacteur tournant)
CPV_VOL   = [-1250, 370, 950];   // centre du volant
CPV_COL_A = 25;                  // inclinaison de la colonne
CPV_COL_D = [cos(CPV_COL_A), 0, -sin(CPV_COL_A)];   // vers l'avant et le bas
module cpv_le_long_colonne(d) translate(CPV_VOL + CPV_COL_D * d) rotate([0, 90 + CPV_COL_A, 0]) children();   // +Z local = axe colonne vers l'avant
module cpv_angle_volant() cpv_le_long_colonne(70) {
    difference() { cylinder(r=48, h=22, $fn=56); translate([0, 0, -1]) cylinder(r=22.3, h=24, $fn=40); }
    for (a=[30, 150, 270]) rotate(a) translate([52, 0, 0]) difference() { cylinder(r=7, h=4, $fn=20); translate([0, 0, -1]) cylinder(r=2.5, h=6, $fn=12); }   // pattes
    translate([-44, 0, 11]) rotate([0, 0, 180]) cpv_embase(14, 12, 14);
}

// ============================================================ 4. CAPTEUR DE HAUTEUR DE CAISSE (essieu arrière gauche, correcteur de projecteurs)
CPV_HC = [-2430, 619, 418];      // dessus de la semelle, contre le plancher arrière
CPV_HC_BAS = [-2430 + 60, 619 - 24, 336];   // patte de biellette sur le bras tiré
module cpv_hauteur() translate(CPV_HC) {
    translate([0, 0, -14]) rbox([46, 28, 28], 4, 8);                            // boîtier, fixé sous le plancher
    translate([0, 0, -2]) linear_extrude(height=4) difference() { hull() for (x=[-34, 34]) translate([x, 0]) circle(8, $fn=20); for (x=[-34, 34]) translate([x, 0]) circle(3.3, $fn=12); }
    translate([-23, 0, -14]) rotate([0, 0, 180]) cpv_embase(14, 12, 14);
    translate([0, -16, -14]) rotate([90, 0, 0]) cylinder(r=5, h=6, $fn=20);    // axe
    hull() { translate([0, -22, -14]) rotate([90, 0, 0]) cylinder(r=6, h=4, $fn=20); translate([60, -22, -14]) rotate([90, 0, 0]) cylinder(r=5, h=4, $fn=20); }   // levier
}
module cpv_hauteur_biellette() {
    rod(CPV_HC + [60, -24, -14], CPV_HC_BAS + [0, 0, 8], 3, 12);
    for (p=[CPV_HC + [60, -24, -14], CPV_HC_BAS + [0, 0, 8]]) translate(p) sphere(6, $fn=16);   // rotules
}
module cpv_hauteur_vis() for (x=[-34, 34]) translate(CPV_HC + [x, 0, -2]) rotate([180, 0, 0]) { cylinder(r=6, h=1, $fn=20); translate([0, 0, 1 - eps]) hex(10, 4); translate([0, 0, -22]) cylinder(r=3, h=22 + eps, $fn=14); }

// ============================================================ 5. CAPTEUR DE PLUIE ET DE LUMINOSITÉ / 14. CAMÉRA (derrière le rétroviseur)
CPV_S_PLUIE = 795;   CPV_Y_PLUIE = 70;
CPV_S_CAM   = 800;   CPV_Y_CAM   = -60;
module cpv_pluie_support() cpv_vitrage(CPV_S_PLUIE, CPV_Y_PLUIE) linear_extrude(height=4) difference() { rrect(62, 52, 6); rrect(50, 40, 4); }
module cpv_pluie_gel()     cpv_vitrage(CPV_S_PLUIE, CPV_Y_PLUIE) linear_extrude(height=1.5) rrect(40, 30, 5);
module cpv_pluie() cpv_vitrage(CPV_S_PLUIE, CPV_Y_PLUIE) {
    translate([0, 0, 1.5 - eps]) linear_extrude(height=12) rrect(48, 38, 5);
    translate([-30, 0, 9]) rotate([0, 0, 180]) cpv_embase(14, 10, 12);
}
module cpv_camera_support() cpv_vitrage(CPV_S_CAM, CPV_Y_CAM) linear_extrude(height=4) difference() { rrect(110, 80, 8); translate([20, 0]) rrect(40, 34, 4); }
module cpv_camera() cpv_vitrage(CPV_S_CAM, CPV_Y_CAM) {
    translate([0, 0, 4 - eps]) hull() { linear_extrude(height=8) rrect(96, 66, 8); translate([-8, 0, 0]) linear_extrude(height=34) rrect(66, 56, 8); }
    translate([20, 0, 6]) cylinder(r=9, h=4, $fn=32);                                                   // objectif face au vitrage
    translate([-42, 0, 22]) rotate([0, 0, 180]) cpv_embase(16, 12, 14);
}

// ============================================================ 6. TEMPÉRATURE EXTÉRIEURE (derrière la grille basse du pare-chocs avant)
CPV_TE_Y = -520;  CPV_TE_Z = 330;
module cpv_temp_ext() let(x = cpv_xav(CPV_TE_Y) - 4.2) translate([x, CPV_TE_Y, CPV_TE_Z]) rotate([0, 0, cpv_nav(CPV_TE_Y)]) {
    rotate([0, -90, 0]) linear_extrude(height=6) rrect(26, 18, 3);                                    // patte clipsée sur la peau
    translate([-22, 0, 0]) rotate([0, 90, 0]) cylinder(r=6, h=18, $fn=24);                           // corps et thermistance
    translate([-22 + eps, 0, 0]) rotate([0, 0, 180]) cpv_embase(12, 12, 12);
}

// ============================================================ 7. CAPTEURS DE STATIONNEMENT (pare-chocs avant et arrière, avec supports)
CPV_PDC_Y = [-560, -200, 200, 560];
CPV_PDC_Z = 470;
module cpv_pdc_pose(av, y) {
    x = av ? cpv_xav(y) - 4 : cpv_xar(y) + 4;
    a = av ? cpv_nav(y) : cpv_nar(y);
    translate([x, y, CPV_PDC_Z]) rotate([0, 0, a]) children();      // +X local = normale extérieure, x = 0 sur la face intérieure de la peau
}
module cpv_pdc1() {
    translate([-1, 0, 0]) rotate([0, 90, 0]) cylinder(r=10.5, h=6, $fn=40);                        // membrane, affleurante
    translate([-30, 0, 0]) rotate([0, 90, 0]) cylinder(r=12.5, h=30, $fn=40);
    translate([-42, 0, 0]) rbox([28, 22, 26], 3, 8);                                                  // électronique
    translate([-56 + eps, 0, 0]) rotate([0, 0, 180]) cpv_embase(12, 12, 12);
}
module cpv_pdc_support1() translate([-0.2, 0, 0]) rotate([0, -90, 0]) difference() {
    union() { linear_extrude(height=3) rrect(46, 40, 6); cylinder(r=16, h=18, $fn=40); }
    translate([0, 0, -1]) cylinder(r=12.6, h=30, $fn=40);
}
module cpv_pdc(av)          for (y=CPV_PDC_Y) cpv_pdc_pose(av, y) cpv_pdc1();
module cpv_pdc_supports(av) for (y=CPV_PDC_Y) cpv_pdc_pose(av, y) cpv_pdc_support1();

// ============================================================ 8. CONTACTEUR DE FEUX STOP (support de pédalier)
CPV_PED_Y = 300;
CPV_PIV   = [-600, CPV_PED_Y, 680];
CPV_PAD   = [-720, CPV_PED_Y, 380];
CPV_STOP_Z = 640;
CPV_STOP_X = CPV_PIV[0] + (CPV_PAD[0] - CPV_PIV[0]) * (CPV_PIV[2] - CPV_STOP_Z) / (CPV_PIV[2] - CPV_PAD[2]);   // bras à cette hauteur
module cpv_stop() translate([CPV_STOP_X - 13.4, CPV_PED_Y, CPV_STOP_Z]) rotate([0, -90, 0]) {   // +Z local = vers l'arrière (-X)
    cylinder(r=3, h=10, $fn=16);                                                                // poussoir, en appui sur le bras
    translate([0, 0, 10 - eps]) cylinder(r=8, h=36, $fn=32);                                    // corps fileté à travers la patte
    translate([0, 0, 46 - eps]) rotate([0, 0, 90]) cpv_embase(14, 18, 16);
}

// ============================================================ 9. CONTACTEUR DE FEUX DE RECUL (sur le carter de boîte)
CPV_BV_TOP = 560;
CPV_RECUL = [40, 380, CPV_BV_TOP];
module cpv_recul() translate(CPV_RECUL) {
    translate([0, 0, -12]) cylinder(r=7, h=12 + eps, $fn=24);
    hex(22, 9);
    translate([0, 0, 9 - eps]) cylinder(r=9, h=10, $fn=32);
    translate([0, 0, 19 - eps]) difference() { cylinder(r=8, h=12, $fn=32); translate([0, 0, 3]) cylinder(r=6, h=10, $fn=24); }
}

// ============================================================ 10. NIVEAU DE LIQUIDE DE REFROIDISSEMENT (fond du vase d'expansion)
CPV_VASE = [350, -554, 720];     // centre du vase
CPV_VASE_T = [150, 80, 120];
CPV_NLR = [CPV_VASE[0] + 30, CPV_VASE[1], CPV_VASE[2] - CPV_VASE_T[2]/2];
module cpv_niveau_lr() translate(CPV_NLR) {
    cylinder(r=6, h=55, $fn=24);                                    // sonde à contact (lames)
    translate([0, 0, -6]) cylinder(r=11, h=6 + eps, $fn=32);
    translate([0, 0, -20]) cylinder(r=9, h=14 + eps, $fn=32);
    translate([0, 0, -16]) rotate([0, 0, 90]) cpv_embase(12, 12, 14);
}

// ============================================================ 11. NIVEAU DE LIQUIDE DE FREIN (bocal du maître-cylindre)
CPV_MC_Z = 760;                                // axe servofrein / maître-cylindre
CPV_BOCAL = [-215, CPV_PED_Y, CPV_MC_Z + 58]; // centre du bocal, posé sur le maître-cylindre
CPV_NLF = [CPV_BOCAL[0], CPV_PED_Y + 30, CPV_MC_Z + 50];
module cpv_niveau_lf() translate(CPV_NLF) rotate([-90, 0, 0]) {
    translate([0, 0, -22]) cylinder(r=5, h=22 + eps, $fn=20);      // contact à lame souple dans la colonne du bocal
    cylinder(r=9, h=8, $fn=28);
    translate([0, 0, 8 - eps]) linear_extrude(height=14) rrect(22, 18, 3);
    translate([0, 0, 22 - eps]) difference() { linear_extrude(height=10) rrect(18, 14, 2.5); translate([0, 0, 2]) linear_extrude(height=10) rrect(14, 10, 1.5); }
}

// ============================================================ 12. CAPTEUR DE PRESSION DES PNEUS (roue arrière gauche, sur la valve)
CPV_TPMS_A = 0;   // en haut de la jante
CPV_TPMS = [REAR_X, 800, WR + 215];
module cpv_tpms() translate(CPV_TPMS) rbox([46, 26, 18], 4, 8);           // boîtier posé sur la gorge de la jante
CPV_TPMS_P0 = CPV_TPMS + [0, 10, -2];   CPV_TPMS_P1 = [REAR_X, 858, WR + 172];   // axe de la valve, à travers la jante
module cpv_tpms_valve() {                                                   // valve métallique, écrou et bouchon
    rod(CPV_TPMS_P0, CPV_TPMS_P1, 4.5, 20);
    translate(CPV_TPMS_P1) sphere(5.5, $fn=16);
    between(CPV_TPMS_P0, CPV_TPMS_P1) translate([0, 0, 34]) cylinder(r=7, h=5, $fn=6);   // écrou, côté extérieur de la jante
}

// ============================================================ 13. RADAR AVANT (derrière le pare-chocs, sur la poutre)
CPV_RADAR = [770, 0, 430];
module cpv_radar() translate(CPV_RADAR) {
    rotate([0, 90, 0]) linear_extrude(height=28, center=true) rrect(78, 96, 8);
    translate([14 - eps, 0, 0]) rotate([0, 90, 0]) linear_extrude(height=3) rrect(66, 84, 6);   // radôme
    translate([-14, 0, 0]) rotate([0, 0, 180]) cpv_embase(16, 14, 14);
}
module cpv_radar_support() translate(CPV_RADAR) {
    for (y=[-58, 58]) translate([-26, y, 0]) cube([40, 6, 70], center=true);          // pattes réglables
    translate([-43, 0, 0]) cube([6, 122, 70], center=true);                       // plaque, contre la face avant de la poutre (X = 724)
    for (y=[-56, 56], z=[-24, 24]) translate([-11, y, z]) rotate([90, 0, 0]) cylinder(r=4, h=16, center=true, $fn=16);   // vis de réglage
}

// ============================================================ CONTEXTE : CAISSE
module cpv_roue(x, y) translate([x, y, WR]) rotate([-90, 0, 0]) translate([0, 0, -102]) {
    rotate_extrude($fn=64) difference() {                                       // pneu 205/55 R16, creux
        translate([206, 0]) offset(r=18, $fn=12) offset(delta=-18) square([110, 205]);
        translate([200, 10]) offset(r=14, $fn=12) offset(delta=-14) square([103, 185]);
    }
}
module cpv_jante(x, y) {
    difference() {
        translate([x, y, WR]) rotate([-90, 0, 0]) translate([0, 0, -95]) difference() {
            cylinder(r=206, h=190, $fn=96); translate([0, 0, -1]) cylinder(r=196, h=192, $fn=96);
        }
        if (x == REAR_X && y > 0) between(CPV_TPMS_P0, CPV_TPMS_P1) translate([0, 0, -5]) cylinder(r=4.7, h=80, $fn=20);   // trou de valve
    }
    // voile : moyeu et 5 branches, au-delà de l'étrier
    translate([x, y > 0 ? 757 : -757, WR]) rotate([y > 0 ? -90 : 90, 0, 0]) {
        cylinder(r=55, h=14, $fn=48);
        for (k=[0:4]) rotate(72*k + 18) translate([40, -11, 0]) cube([160, 22, 12]);
    }
}
module cpv_pneus() for (x=[0, REAR_X], s=[-1, 1]) cpv_roue(x, s*TRACK_H);
module cpv_jantes() for (x=[0, REAR_X], s=[-1, 1]) cpv_jante(x, s*TRACK_H);
module cpv_plancher() {
    translate([-2230, -720, 145]) cube([1735, 1440, 15]);                                   // plancher avant
    translate([-2250, -580, 145]) cube([20, 1160, 290]);                                    // talon de plancher, entre les bras tirés
    for (s=[-1, 1], d=[-34, 30]) difference() {                                             // chapes d'articulation des bras tirés
        translate([REAR_X + 420, s*620 + d, 160 - eps]) cube([60, 4, 205]);
        translate([REAR_X + 450, s*620 + d - 1, 330]) rotate([-90, 0, 0]) cylinder(r=8.1, h=6, $fn=20);
    }
    difference() {
        translate([-3300, -640, 420]) cube([1070, 1280, 15]);                               // plancher arrière, au-dessus de l'essieu
        for (x=[-34, 34]) translate(CPV_HC + [x, 0, 0]) cylinder(r=3.1, h=40, center=true, $fn=14);   // vis du capteur de hauteur
    }
    difference() {
        translate([CPV_TAB_X - 10, -700, 145]) cube([10, 1400, 860]);                       // tablier, jusqu'à la baie de pare-brise
        cpv_le_long_colonne(700) cylinder(r=22.4, h=250, $fn=32);                           // passage de la colonne
    }
    translate([-602, -650, 985]) cube([602 + CPV_TAB_X, 1300, 14.6]);                       // auvent : appui du bas de pare-brise
    for (s=[-1, 1]) difference() {
        translate([CPV_TAB_X, s*600 - 2, 420]) cube([650 - CPV_TAB_X, 4, 360]);                             // doublures de passages de roue
        if (s > 0) translate([-100, 600, 690]) cube([10.2, 10, 8.2], center=true);           // agrafe du connecteur ABS
    }
    for (s=[-1, 1]) translate([638, s > 0 ? 600 : -848, 500]) cube([12, 248, 20]);          // pattes du pare-chocs avant
    for (s=[-1, 1]) translate([-3300, s > 0 ? 638 : -848, 420]) cube([110, 210, 15]);       // pattes du pare-chocs arrière
    translate([700, -620, 380]) cube([24, 1240, 100]);                                      // poutre de pare-chocs
    for (s=[-1, 1]) translate([640, s*600 - 30, 380]) cube([70, 60, 100]);                  // absorbeurs
}
module cpv_pare_brise() hull() for (s=[0, 1], k=[-1, 1]) let(w = s == 0 ? 650 : 570)
    translate(CPV_PB0 + CPV_PB_U * CPV_PB_L * s + [0, k*w, 0]) multmatrix([[CPV_PB_U[0], 0, CPV_PB_N[0], 0], [0, 1, 0, 0], [CPV_PB_U[2], 0, CPV_PB_N[2], 0], [0, 0, 0, 1]])
        translate([0, 0, -5]) cylinder(r=1, h=5, $fn=8);
module cpv_pare_chocs(av=true) {
    pts_ext = [for (i=[0:24]) let(y = -CPV_CAISSE_Y + i*2*CPV_CAISSE_Y/24) [av ? cpv_xav(y) : cpv_xar(y), y]];
    pts_int = [for (i=[24:-1:0]) let(y = -CPV_CAISSE_Y + i*2*CPV_CAISSE_Y/24) [av ? cpv_xav(y) - 4 : cpv_xar(y) + 4, y]];
    difference() {
        translate([0, 0, 240]) linear_extrude(height=380) polygon(concat(pts_ext, pts_int));
        for (y=CPV_PDC_Y) cpv_pdc_pose(av, y) rotate([0, 90, 0]) cylinder(r=10.7, h=30, center=true, $fn=40);      // trous des capteurs de stationnement
    }
    // retours latéraux et fond
    for (s=[-1, 1]) let(y = s*CPV_CAISSE_Y) translate([av ? cpv_xav(y) - 160 : cpv_xar(y), s > 0 ? y - 4 : y, 240]) cube([160, 4, 380]);
}
module cpv_retro_int() cpv_vitrage(CPV_S_CAM + 70, 0) {
    linear_extrude(height=4) rrect(40, 30, 6);                                               // embase collée
    hull() { translate([0, 0, 4]) cylinder(r=6, h=1, $fn=16); translate([-50, 0, 70]) sphere(7, $fn=16); }
    translate([-60, 0, 80]) rotate([0, 90, 0]) linear_extrude(height=30, center=true) rrect(65, 230, 20);
}
// ============================================================ CONTEXTE : ORGANES
module cpv_moyeu() {
    translate([0, 640, WR]) rotate([-90, 0, 0]) cylinder(r=50, h=117, $fn=48);              // roulement et moyeu
    translate([0, 634, WR]) rotate([-90, 0, 0]) difference() { cylinder(r=48, h=6 + eps, $fn=48); translate([0, 0, -1]) cylinder(r=38, h=8, $fn=48); }   // bague magnétique du roulement
    translate([0, 650, WR]) rotate([-90, 0, 0]) difference() { cylinder(r=72, h=45, $fn=56); translate([0, 0, -1]) cylinder(r=49.5, h=47, $fn=48); }   // pivot
    difference() {                                                                           // bossage et voile du capteur
        union() {
            translate([0, 593, WR + CPV_ABS_R]) rotate([-90, 0, 0]) cylinder(r=14, h=32, $fn=28);
            translate([-20, 593, WR + 52]) cube([40, 57 + eps, 22]);                       // voile relié au pivot
        }
        translate([0, 580, WR + CPV_ABS_R]) rotate([-90, 0, 0]) cylinder(r=8.3, h=60, $fn=20);
        translate([0, 590, WR + CPV_ABS_R + 20]) rotate([-90, 0, 0]) cylinder(r=3.1, h=24, $fn=16);   // taraudage de la vis
    }
    translate([0, 700, WR]) rotate([-90, 0, 0]) difference() { cylinder(r=140, h=26, $fn=96); translate([0, 0, -1]) cylinder(r=48, h=30, $fn=48); }   // disque
    translate([0, 480, WR]) rotate([-90, 0, 0]) cylinder(r=22, h=160 + eps, $fn=32);        // transmission
    translate([0, -757, WR]) rotate([-90, 0, 0]) { cylinder(r=22, h=380, $fn=32); cylinder(r=50, h=110, $fn=48); }   // transmission et moyeu droits
}
module cpv_etrier() translate([0, 0, WR]) rotate([0, -45, 0]) translate([150, 0, 0]) {     // étrier à l'avant-haut du disque
    translate([0, 680, 0]) cube([46, 14, 120], center=true);                                 // corps côté piston
    translate([0, 746, 0]) cube([46, 12, 110], center=true);                                 // doigts
    translate([12, 713, 0]) cube([22, 78, 110], center=true);                                // pont
    translate([-8, 690, 0]) cube([30, 6, 96], center=true);                                  // plaquette intérieure : support
    translate([-8, 696.5, 0]) cube([28, 7 + eps, 90], center=true);                          // garniture
}
module cpv_colonne() {
    translate(CPV_VOL) rotate([0, 90 + CPV_COL_A, 0]) {
        rotate_extrude($fn=72) translate([185, 0]) circle(14, $fn=20);                       // jante du volant
        translate([0, 0, -10]) cylinder(r=55, h=40, $fn=48);                                 // moyeu
        for (a=[0, 180, 270]) rotate(a) translate([0, -12, 0]) cube([180, 24, 12]);         // branches
    }
    cpv_le_long_colonne(10) cylinder(r=22, h=(CPV_TAB_X - CPV_VOL[0]) / cos(CPV_COL_A) - 10, $fn=32);
    cpv_le_long_colonne(40) cylinder(r=26, h=30, $fn=40);                                    // contacteur tournant (ressort spiral)
}
module cpv_pedalier() {
    translate([CPV_TAB_X - 10 - 80, CPV_PED_Y, 700]) cube([160, 70, 40], center=true);      // support fixé au tablier
    difference() { translate([CPV_STOP_X - 30, CPV_PED_Y, 660]) cube([8, 50, 60], center=true);            // patte du contacteur
        translate([CPV_STOP_X - 30, CPV_PED_Y, CPV_STOP_Z]) rotate([0, 90, 0]) cylinder(r=8.2, h=20, center=true, $fn=32); }
    hull() { translate(CPV_PIV) rotate([90, 0, 0]) cylinder(r=12, h=12, center=true, $fn=24); translate(CPV_PAD + [0, 0, 20]) rotate([90, 0, 0]) cylinder(r=6, h=10, center=true, $fn=20); }
    translate(CPV_PAD) rotate([0, 20, 0]) cube([14, 75, 60], center=true);
    // servofrein, maître-cylindre, bocal (côté moteur)
    translate([CPV_TAB_X, CPV_PED_Y, CPV_MC_Z]) rotate([0, 90, 0]) cylinder(r=115, h=170, $fn=64);
    translate([CPV_TAB_X + 170 - eps, CPV_PED_Y, CPV_MC_Z]) rotate([0, 90, 0]) cylinder(r=26, h=180, $fn=32);
    difference() { translate(CPV_BOCAL) rbox([130, 50, 70], 8, 8);
        translate(CPV_NLF + [0, -24, 0]) rotate([-90, 0, 0]) cylinder(r=5.2, h=40, $fn=20); }     // puits du contacteur de niveau
    translate(CPV_BOCAL + [0, 0, 30]) cylinder(r=22, h=25, $fn=32);
    translate([CPV_BOCAL[0], CPV_PED_Y + 25 - eps, CPV_MC_Z + 50]) rotate([-90, 0, 0]) translate([0, 0, -2]) difference() { cylinder(r=12, h=7, $fn=24); translate([0, 0, -1]) cylinder(r=5.2, h=10, $fn=20); }   // logement du contacteur
}
module cpv_gmp() {
    translate([-25, -100, 500]) rbox([520, 600, 500], 30, 8);                                // moteur (ou moteur électrique)
    difference() {
        union() {
            translate([25, 340, 405]) rbox([350, 320, 310], 30, 8);                           // boîte de vitesses
            translate([CPV_RECUL[0], CPV_RECUL[1], CPV_BV_TOP - 10]) cylinder(r=14, h=10, $fn=32);
        }
        translate(CPV_RECUL + [0, 0, -14]) cylinder(r=7.1, h=20, $fn=24);                     // taraudage du contacteur de recul
    }
    translate([60, 480, 500]) cube([80, 118, 25]);                                            // support de boîte, sur la doublure gauche
    translate([60, -598, 600]) cube([80, 218, 25]);                                           // support moteur, sur la doublure droite
}
module cpv_vase() {
    difference() {
        translate(CPV_VASE) rbox(CPV_VASE_T, 12, 8);
        translate(CPV_NLR + [0, 0, -5]) cylinder(r=6.2, h=62, $fn=24);                        // puits de la sonde de niveau
    }
    translate(CPV_VASE + [-30, 0, CPV_VASE_T[2]/2 - 8]) cylinder(r=24, h=20, $fn=32);       // bouchon
    translate(CPV_VASE + [0, -CPV_VASE_T[1]/2 - 1, 0]) cube([40, 6, 30], center=true);      // patte sur la doublure
}
module cpv_essieu_ar() {
    translate([REAR_X + 40, -640, 300]) rotate([-90, 0, 0]) cylinder(r=38, h=1280, $fn=32);  // traverse
    for (s=[-1, 1]) {
        hull() {                                                                              // bras tirés
            translate([REAR_X + 40, s*620, 300]) sphere(32, $fn=20);
            translate([REAR_X + 450, s*620, 330]) sphere(28, $fn=20);
        }
        translate([REAR_X + 450, s*620, 330]) rotate([90, 0, 0]) cylinder(r=8, h=72, center=true, $fn=20);   // axe dans les chapes
        translate([REAR_X, s > 0 ? 600 : -757, WR]) rotate([-90, 0, 0]) cylinder(r=40, h=157, $fn=40);        // fusée et moyeu
    }
    difference() { translate(CPV_HC_BAS) cube([30, 20, 16], center=true); translate(CPV_HC_BAS + [0, 0, 8]) sphere(6.1, $fn=16); }                                    // patte de biellette
}
