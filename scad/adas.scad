// Thème AIDES À LA CONDUITE — architecture et calibrage : radar avant, caméra de pare-brise et pare-brise, radars d'angle,
// capteurs à ultrasons, caméras de vision périphérique, calculateur central, faisceau en étoile, matériel de calibrage.
// La caisse, les pare-chocs, le vitrage, les roues et les capteurs à ultrasons viennent de capteurs_vehicule.scad
// (« cpv_ ») ; le radar et la caméra sont redessinés ici avec leurs connecteurs, vis de réglage et fiches.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut, origine au sol à l'aplomb de
// l'essieu avant. Unités : mm. Géométrie représentative des familles, sans référence de produit.
include <capteurs_vehicule.scad>
include <electronique_commun.scad>

AD_FX = el_fiche_bout();
AD_FC = el_fiche_bout(14, 14);                                                       // fiche courte (jupe 14, corps 14)
module ad_cote(s) { if (s > 0) children(); else mirror([0, 1, 0]) children(); }
module ad_bas(p) translate(p) rotate([0, 90, 0]) children();                          // connecteur ouvert vers -Z
module ad_ar(p)  translate(p) rotate([0, 0, 180]) children();                         // connecteur ouvert vers -X
module ad_fil(pts, r=2.6, coude=24) el_cable(pts, r, coude, 10);

// ============================================================ 1. RADAR AVANT (devant la poutre, derrière le pare-chocs)
AD_R  = [786, 0, 430];                         // centre de la face avant
AD_RV = [[-61, 27], [-61, -27], [61, 0]];      // vis de réglage (y, z)
module ad_radar_corps() translate(AD_R) {
    difference() {
        union() {
            translate([-28, 0, 0]) el_x(26) rrect(98, 78, 8);
            translate([-26, 0, 0]) el_x(4) difference() { hull() for (p=AD_RV) translate(p) circle(8, $fn=24); for (p=AD_RV) translate(p) circle(d=5.4, $fn=18); }
        }
        translate([-15, 0, -45]) linear_extrude(height=10.05) rrect(18.1, 30.1, 2.5);
    }
    for (k=[-3:3]) translate([-31, k*12 - 1.2, -26]) cube([3.1, 2.4, 52]);             // ailettes arrière
}
module ad_radar_radome() translate(AD_R) hull() { translate([-2, 0, 0]) el_x(1) rrect(94, 74, 8); el_x(3) rrect(84, 64, 8); }
AD_C_R = AD_R + [-15, 0, -39];
module ad_radar_embase() ad_bas(AD_C_R) el_embase(30, 18, 6, 2, fond=3.9);
module ad_radar_fiche()  ad_bas(AD_C_R) el_fiche(30, 18, 6, 2);
module ad_radar_support() {                                                           // platine vissée sur la poutre, pattes de réglage
    difference() {
        union() {
            translate([724, 0, AD_R[2]]) el_x(3) rrect(146, 76, 6);
            for (s=[-1, 1]) translate([724, s*71.5 - 1.5, AD_R[2] - 36]) cube([31, 3, 72]);
            for (s=[-1, 1]) translate([752, s*62 - 11, AD_R[2] - 36]) cube([3, 22, 72]);
            for (p=AD_RV) translate([747, p[0], AD_R[2] + p[1]]) rotate([0, 90, 0]) hex(8, 5.1);          // écrous de réglage
        }
        for (p=AD_RV) translate([740, p[0], AD_R[2] + p[1]]) rotate([0, 90, 0]) cylinder(d=5.1, h=30, $fn=18);
        for (s=[-1, 1]) translate([710, s*38, AD_R[2]]) rotate([0, 90, 0]) cylinder(d=6.6, h=30, $fn=20);
        translate([720, 0, AD_R[2] - 45]) cube([10, 40, 30], center=false);
    }
}
module ad_radar_vis_reglage() for (p=AD_RV) translate([AD_R[0] - 22, p[0], AD_R[2] + p[1]]) rotate([0, 90, 0]) { el_vis(5, 20, 8); translate([0, 0, -7]) difference() { cylinder(r=5, h=2.9, $fn=20); translate([0, 0, -1]) cylinder(r=2.4, h=6, $fn=16); } }
module ad_radar_support_vis() for (s=[-1, 1]) translate([727, s*38, AD_R[2]]) rotate([0, 90, 0]) el_vis(6, 22, 10);

// ============================================================ 2. CAMÉRA DE PARE-BRISE (repère vitrage : X vers le haut, Z vers l'habitacle)
AD_KS = 790;                                   // abscisse sur le vitrage
module ad_v() cpv_vitrage(AD_KS, 0) children();
function ad_vp(s, y, z) = CPV_PB0 + CPV_PB_U*s + CPV_PB_N*z + [0, y, 0];
AD_LD = [CPV_PB_U[0], 0, CPV_PB_N[0]];         // direction « vers l'avant du véhicule » dans ce repère (composantes U et N de +X)
module ad_cam_support() ad_v() {
    difference() { linear_extrude(height=3) rrect(150, 104, 10); translate([-34, 0, -1]) linear_extrude(height=6) polygon([[-30, -34], [-30, 34], [40, 14], [40, -14]]); translate([44, 0, -1]) linear_extrude(height=6) rrect(40, 60, 6); }
    for (s=[-1, 1]) difference() { translate([-6, s*44 - 2, 3 - eps]) cube([70, 4, 26]); translate([22, s*44, 22]) rotate([90, 0, 0]) cylinder(d=6.4, h=10, center=true, $fn=20); }   // flasques
}
module ad_cam_corps() ad_v() {
    difference() {
        union() {
            hull() { translate([2, -41, 7]) cube([58, 82, 24]); translate([10, -34, 31]) cube([44, 68, 5]); }
            for (s=[-1, 1]) translate([22, s*41, 22]) rotate([-s*90, 0, 0]) translate([0, 0, -0.5]) cylinder(d=6, h=6.4, $fn=20);                                // tourillons dans les flasques
        }
        translate([50, 0, 18]) el_x(12) rrect(30.1, 14.1, 2.5);
        translate([2, 0, 20]) rotate([0, atan2(AD_LD[0], AD_LD[2]), 0]) cylinder(r=11.2, h=30, center=true, $fn=32);
    }
    for (k=[-3:3]) translate([14, k*9 - 1, 36 - eps]) cube([36, 2, 3]);
}
module ad_cam_objectif() ad_v() translate([2, 0, 20]) rotate([0, atan2(AD_LD[0], AD_LD[2]), 0]) { translate([0, 0, -14]) cylinder(r=11, h=20, $fn=36); difference() { translate([0, 0, 6 - eps]) cylinder(r=9, h=5, $fn=36); translate([0, 0, 8]) cylinder(r=7, h=8, $fn=32); } translate([0, 0, 4]) intersection() { translate([0, 0, -6]) sphere(10.5, $fn=36); cylinder(r=6.9, h=10, $fn=30); } }
module ad_cam_pare_soleil() ad_v() difference() {                                       // entonnoir anti-reflet, entre l'objectif et le vitrage
    hull() { translate([-64, -33, 3.1]) cube([1, 66, 1]); translate([-10, -15, 3.1]) cube([1, 30, 8]); }
    hull() { translate([-65, -31, 4.4]) cube([1, 62, 10]); translate([-8, -13, 4.4]) cube([1, 26, 10]); }
}
AD_C_K = [60, 0, 18];
module ad_cam_embase() ad_v() translate(AD_C_K) el_embase(30, 14, 8, 1, fond=9.9, prof=14);
module ad_cam_fiche()  ad_v() translate(AD_C_K) el_fiche(30, 14, 8, 1, prof=14, corps=14);

// ============================================================ 3. RADARS D'ANGLE
AD_GA = [742, 735, 455];  AD_GR = [-3292, 705, 520];
module ad_pose_av() translate(AD_GA) rotate([0, 0, 42]) children();
module ad_pose_ar() translate(AD_GR) rotate([0, 0, 138]) children();
module ad_angle_corps() {
    difference() {
        union() { translate([-22, 0, 0]) el_x(20) rrect(72, 62, 7); translate([-22, 0, 0]) el_x(3.5) difference() { hull() for (s=[-1, 1]) translate([s*46, 0]) circle(9, $fn=24); for (s=[-1, 1]) translate([s*46, 0]) circle(d=5.4, $fn=18); } }
        translate([-11, 0, -37]) linear_extrude(height=10.05) rrect(14.1, 26.1, 2.5);
    }
}
module ad_angle_radome() hull() { translate([-2, 0, 0]) el_x(1) rrect(70, 60, 7); el_x(2.5) rrect(62, 52, 7); }
AD_C_G = [-11, 0, -31];
module ad_angle_embase() ad_bas(AD_C_G) el_embase(26, 14, 5, 2, fond=3.9);
module ad_angle_fiche()  ad_bas(AD_C_G) el_fiche(26, 14, 5, 2);
module ad_angle_vis() for (s=[-1, 1]) translate([-18.5, s*46, 0]) rotate([0, 90, 0]) el_vis(5, 14, 8);
module ad_angle_platine() difference() { union() { translate([-25, 0, 0]) el_x(3) rrect(112, 24, 6); for (s=[-1, 1]) translate([-30, s*46, 0]) rotate([0, 90, 0]) hex(8, 5.1); } for (s=[-1, 1]) translate([-40, s*46, 0]) rotate([0, 90, 0]) cylinder(d=5.1, h=30, $fn=18); }
module ad_angle_support_av() {
    ad_pose_av() ad_angle_platine();
    difference() { translate([724, 586, AD_GA[2] - 12]) cube([3, 60, 24]); translate([715, 604, AD_GA[2]]) rotate([0, 90, 0]) cylinder(d=6.6, h=20, $fn=20); }
    hull() { translate([724, 634, AD_GA[2] - 12]) cube([3, 12, 24]); ad_pose_av() translate([-25, -54, -12]) cube([3, 8 - 4, 24]); }
}
module ad_angle_support_av_vis() translate([727, 604, AD_GA[2]]) rotate([0, 90, 0]) el_vis(6, 16, 10);
module ad_angle_support_ar() {
    ad_pose_ar() ad_angle_platine();
    difference() { translate([-3290, 560, 435]) cube([44, 76, 3]); translate([-3268, 580, 430]) cylinder(d=6.6, h=12, $fn=20); }
    hull() { translate([-3290, 624, 435]) cube([44, 12, 3]); translate([-3284, 640, 470]) cube([30, 3, 3]); }
    hull() { translate([-3284, 640, 470]) cube([30, 3, 3]); ad_pose_ar() translate([-25, 34, -12]) cube([3, 6, 10]); }
    hull() { ad_pose_ar() translate([-25, 34, -12]) cube([3, 6, 10]); ad_pose_ar() translate([-25, 20, -12]) cube([3, 20, 14]); }
}
module ad_angle_support_ar_vis() translate([-3268, 580, 438]) el_vis(6, 14, 10);

// ============================================================ 4. CAPTEURS À ULTRASONS (géométrie de capteurs_vehicule, plus les fiches)
AD_PX = -68;                                   // bord de l'embase du capteur, en repère local
module ad_pdc_fiche1() {
    translate([AD_PX + 0.2 - eps, 0, 0]) mirror([1, 0, 0]) el_x(16) rrect(12, 12, 2);
    translate([-59.6, 0, 0]) mirror([1, 0, 0]) el_x(8.6) rrect(7.4, 7.4, 1);
}
module ad_pdc_fiches(av) for (y=CPV_PDC_Y) cpv_pdc_pose(av, y) translate([-0.4, 0, 0]) ad_pdc_fiche1();

// ============================================================ 5. CAMÉRAS DE VISION PÉRIPHÉRIQUE (avant, rétroviseurs, arrière)
module ad_vue(e=4) {                           // +X vers l'extérieur, x = 0 sur la face intérieure de la peau, épaisseur e
    difference() { translate([-27, 0, 0]) rotate([0, 90, 0]) rotate([0, 0, 90]) translate([0, 0, 0]) linear_extrude(height=26.9) rrect(27, 27, 4); translate([-28, 0, 0]) el_x(6) rrect(16.1, 12.1, 2.5); }
    translate([-2.6, 0, 0]) el_x(2.5) rrect(50, 32, 5);
    translate([-0.2, 0, 0]) rotate([0, 90, 0]) cylinder(r=9, h=e + 2, $fn=32);
}
module ad_vue_lentille(e=4) translate([e + 1.8, 0, 0]) rotate([0, 90, 0]) intersection() { translate([0, 0, -4]) sphere(8.6, $fn=32); cylinder(r=8, h=8, $fn=32); }
module ad_vue_embase() ad_ar([-27, 0, 0]) el_embase(16, 12, 4, 1, fond=4.9, prof=14);
module ad_vue_fiche()  ad_ar([-27, 0, 0]) el_fiche(16, 12, 4, 1, prof=14, corps=14);
AD_VZ = 560;
module ad_vue_av() translate([CPV_AV_X - 4, 0, AD_VZ]) children();
module ad_vue_ar() translate([CPV_AR_X + 4, 0, AD_VZ]) rotate([0, 0, 180]) children();
AD_RET = [-800, 935, 905];                     // rétroviseur gauche : dessus de la coque, côté intérieur du fond
module ad_vue_re() translate(AD_RET) rotate([0, 90, 0]) children();                     // +X -> -Z (vers le sol)
module ad_retroviseur() difference() {
    union() {
        hull() { translate([-800, 945, 902]) linear_extrude(height=10) rrect(116, 190, 30); translate([-806, 945, 1040]) linear_extrude(height=8) rrect(90, 170, 30); }
        hull() { translate([-790, 834, 925]) cube([50, 2, 40], center=false); translate([-790, 862, 930]) cube([40, 2, 34]); }
    }
    hull() { translate([-800, 945, 905]) linear_extrude(height=10) rrect(110, 184, 27); translate([-806, 945, 1036]) linear_extrude(height=6) rrect(84, 164, 27); }
    translate([AD_RET[0], AD_RET[1], 890]) cylinder(r=9.2, h=30, $fn=32);
    translate([-770, 800, 945]) rotate([-90, 0, 0]) cylinder(r=6, h=80, $fn=24);
}

// ============================================================ 6. CALCULATEUR D'AIDE À LA CONDUITE (sur le plancher, sous le siège passager)
AD_U = [-1150, -330, 172];
AD_UO = [for (x=[-60, 60], y=[-112, 112]) [x, y]];
AD_UV = [for (x=[-76, 76], y=[-92, 92]) [x, y]];
AD_C_U = [for (k=[-1, 0, 1]) [AD_U + [86, k*58, 18], 50, 22, 11, 2]];
module ad_calc_boitier() translate(AD_U) {
    difference() { linear_extrude(height=32) rrect(170, 200, 6); translate([0, 0, 3]) linear_extrude(height=40) rrect(164, 194, 4); translate([80, -85.3, 6.8]) cube([10, 170.6, 40]); }
    for (p=AD_UV) translate([p[0], p[1], 2]) difference() { cylinder(r=4.6, h=30, $fn=24); translate([0, 0, 14]) cylinder(r=1.55, h=20, $fn=16); }
    for (x=[-50, 50], y=[-60, 60]) translate([x, y, 2]) cylinder(r=4, h=7, $fn=20);
    el_oreilles(AD_UO, r=9, h=5, lg=14, axe=1);
}
module ad_calc_carte() translate(AD_U + [0, 0, 9]) difference() { el_carte(156, 186); for (p=AD_UV) translate([p[0], p[1], -1]) cylinder(r=6.6, h=5, $fn=24); }
module ad_calc_embases() {
    for (c=AD_C_U) translate(c[0]) el_embase(c[1], c[2], c[3], c[4], fond=4);
    translate(AD_U) { for (s=[-1, 1]) translate([82, s*29 - 4.1, 7]) cube([3, 8.2, 22]); translate([66, -82, 10.6]) cube([16 + eps, 164, 17]); }
}
module ad_calc_composants() translate(AD_U + [0, 0, 9]) { for (y=[-36, 36]) el_circuit([4, y], 34, 34, 2.6); for (y=[-60:24:60]) el_circuit([-56, y], 12, 14, 1.8); for (y=[-60, 0, 60]) el_circuit([44, y], 12, 16, 1.8); for (y=[-12, 12]) el_circuit([-28, y], 12, 16, 1.2); }
module ad_calc_couvercle() translate(AD_U) difference() {
    union() { translate([0, 0, 32]) linear_extrude(height=3) rrect(170, 200, 6); translate([82, -85, 29.3]) cube([3, 170, 3]); for (k=[-8:8]) translate([-60, k*10 - 1.3, 35 - eps]) cube([112, 2.6, 10]); }
    for (p=AD_UV) translate([p[0], p[1], 25]) cylinder(d=3.5, h=12, $fn=16);
}
module ad_calc_vis_couvercle() translate(AD_U) for (p=AD_UV) translate([p[0], p[1], 35]) el_vis_tete(3, 14);
module ad_calc_vis() translate(AD_U) for (p=AD_UO) translate([p[0], p[1], 5]) el_vis(6, 24, 10);
module ad_calc_fiches() for (c=AD_C_U) translate(c[0]) el_fiche(c[1], c[2], c[3], c[4]);

// ============================================================ 7. FAISCEAU (étoile autour du calculateur)
AD_UX = AD_U[0] + 86 + AD_FX;                  // sortie des fiches du calculateur
AD_SZ = 166.5;                                 // axe des câbles posés sur le plancher
module ad_faisceau_av() el_gaine([[AD_UX, AD_C_U[1][0][1], AD_C_U[1][0][2]], [AD_UX + 12, -330, AD_C_U[1][0][2]], [AD_UX + 50, -330, AD_SZ + 10], [-620, -330, AD_SZ], [-560, -330, 250], [-480, -330, 250], [-420, -585, 470], [620, -585, 470], [668, -540, 487], [706, -500, 487], [706, 625, 487]], 6, 26, 10, 10);
module ad_faisceau_ar() el_gaine([[AD_UX, AD_C_U[0][0][1], AD_C_U[0][0][2]], [AD_UX + 26, AD_C_U[0][0][1], AD_C_U[0][0][2]], [AD_UX + 26, -500, AD_SZ], [-1300, -520, AD_SZ], [-2215, -520, AD_SZ],
                                   [-2215, -520, 442], [-3190, -520, 442], [-3225, -480, 442], [-3225, 520, 442]], 6, 22, 10, 10);
module ad_faisceau_hab() el_gaine([[AD_UX, AD_C_U[2][0][1], AD_C_U[2][0][2]], [AD_UX + 12, AD_C_U[2][0][1], AD_C_U[2][0][2]], [AD_UX + 50, AD_C_U[2][0][1], AD_SZ + 10], [-700, -240, AD_SZ], [-570, -240, AD_SZ], [-570, 640, AD_SZ]], 6, 26, 10, 10);
module ad_derivations_av() {
    ad_fil([[AD_R[0] - 15, 0, AD_R[2] - 39 - AD_FX], [AD_R[0] - 15, 0, 330], [745, -90, 335], [736, -96, 494], [706, -110, 489]], 3, 14);
    for (y=CPV_PDC_Y) let(x = cpv_xav(y) - 4 - 84.5*cos(cpv_nav(y)), yy = y - 84.5*sin(cpv_nav(y))) ad_fil([[x, yy, CPV_PDC_Z], [x - 8, yy, CPV_PDC_Z], [min(x - 16, 742), yy - 4, 492], [706, yy - 12, 489]], 1.8, 8);
    ad_fil([[CPV_AV_X - 4 - 27 - AD_FC, 0, AD_VZ], [CPV_AV_X - 14 - 27 - AD_FC, 0, AD_VZ], [765, 4, AD_VZ - 8], [724, 20, 520], [706, 34, 487]], 2.2, 14);
}
module ad_derivation_angle_av(s) let(a = 42, p = [AD_GA[0] - 11*cos(a), AD_GA[1] - 11*sin(a), AD_GA[2] - 31 - AD_FX]) ad_cote(s) ad_fil([p, p - [0, 0, 22], [718, 656, 392], [713, 638, 486], [706, 600, 489]], 2.6, 14);
module ad_derivations_ar() {
    for (y=CPV_PDC_Y) let(x = cpv_xar(y) + 4 - 84.5*cos(cpv_nar(y)), yy = y - 84.5*sin(cpv_nar(y))) ad_fil([[x, yy, CPV_PDC_Z], [x + 10, yy, CPV_PDC_Z], [-3244, yy - sign(y)*16, 449], [-3225, yy - sign(y)*50, 443]], 1.8, 8);
    ad_fil([[CPV_AR_X + 4 + 27 + AD_FC, 0, AD_VZ], [CPV_AR_X + 14 + 27 + AD_FC, 0, AD_VZ], [-3300, 4, AD_VZ - 10], [-3262, 16, 470], [-3225, 34, 443]], 2.2, 14);
    for (s=[-1, 1]) let(a = 138, p = [AD_GR[0] - 11*cos(a), s*(AD_GR[1] - 11*sin(a)), AD_GR[2] - 31 - AD_FX]) ad_fil([p, p - [0, 0, 8], [-3246, s*668, 444], [-3234, s*560, 442], [-3225, s*470, 442]], 2.6, 10);
}
module ad_derivation_retro(s) ad_cote(s) ad_fil([AD_RET + [0, 0, 27 + AD_FC], AD_RET + [0, 0, 27 + AD_FC + 10], AD_RET + [8, -12, 27 + AD_FC + 18], [-770, 880, 945], [-770, 845, 945], [-770, 820, 940], [-680, 812, 760], [-590, 700, 300], [-570, 660, AD_SZ], [-570, 560, AD_SZ]], 2.2, 12);
module ad_derivation_camera() let(p = ad_vp(AD_KS + 60 + AD_FC, 0, 18)) ad_fil([p, ad_vp(AD_KS + 60 + AD_FC + 9, 0, 18), ad_vp(AD_KS + 60 + AD_FC + 9, -60, 10), ad_vp(850, -140, 4), ad_vp(840, -520, 4), ad_vp(90, -600, 4), [-650, -604, 985], [-632, -606, 930], [-560, -610, 830], [-560, -610, 260], [-570, -500, AD_SZ], [-570, -230, AD_SZ]], 2.6, 18);

// ============================================================ 8. MATÉRIEL DE CALIBRAGE (atelier, montré à l'éclaté)
AD_QX = 1400;                                  // plan de la mire de caméra
module ad_mire_cadre() {
    translate([AD_QX, 0, 1180]) el_x(12) difference() { square([1060, 660], center=true); square([1004, 604], center=true); }
    translate([AD_QX, 0, 1180]) el_x(6) square([1006, 606], center=true);
    for (s=[-1, 1]) { translate([AD_QX - 20, s*300 - 20, 60]) cube([20, 40, 1440]); translate([AD_QX - 260, s*300 - 20, 40]) cube([500, 40, 30]); for (x=[-230, 210]) translate([AD_QX + x, s*300, 0]) cylinder(r=20, h=41, $fn=28); }
    translate([AD_QX - 18, -320, 330]) cube([16, 640, 40]);
}
module ad_mire_motif() translate([AD_QX - 1, 0, 1180]) el_x(1.05) for (i=[-4:4], j=[-2:2]) if ((i + j + 20) % 2 == 0) translate([i*110, j*110]) square(109.9, center=true);
module ad_reflecteur() translate([1120, 0, 0]) {                                      // réflecteur à coin cube, centré sur l'axe du radar
    translate([0, 0, AD_R[2]]) rotate([0, 45, 180]) translate([-58, 0, 0]) rotate([45, 0, 0]) for (r=[[0, 0, 0], [0, -90, -90], [90, 0, 90]]) rotate(r) translate([0, 0, 0]) linear_extrude(height=2.5) polygon([[0, 0], [150, 0], [0, 150]]);
    translate([24, 0, 0]) { cylinder(r=12, h=AD_R[2] - 30, $fn=28); cylinder(r=110, h=12, $fn=56); }
}
module ad_tapis() translate([-1000, -1330, 0]) linear_extrude(height=3) square([2600, 560], center=true);
module ad_tapis_motif() translate([-1000, -1330, 3 - eps]) linear_extrude(height=1) { for (i=[-5:5], j=[-1, 0, 1]) if ((i + j + 20) % 2 == 0) translate([i*220, j*150]) square([150, 110], center=true); }

// ============================================================ CONTEXTE
module ad_pare_chocs(av) difference() {
    cpv_pare_chocs(av);
    for (y=CPV_PDC_Y) cpv_pdc_pose(av, y) translate([-2, 0, 0]) rotate([0, 90, 0]) cylinder(r=10.8, h=20, $fn=40);
    translate([av ? CPV_AV_X - 20 : CPV_AR_X - 20, 0, AD_VZ]) rotate([0, 90, 0]) cylinder(r=9.3, h=40, $fn=32);
}
module ad_plancher() difference() {
    union() {
        cpv_plancher();
        for (p=AD_UO) translate([AD_U[0] + p[0], AD_U[1] + p[1], 160 - eps]) cylinder(r1=13, r2=9, h=12 + eps, $fn=32);
        for (p=AD_UO) translate([AD_U[0] + p[0], AD_U[1] + p[1], 150]) hex(10, 12);
    }
    for (p=AD_UO) translate([AD_U[0] + p[0], AD_U[1] + p[1], 130]) cylinder(d=6.1, h=60, $fn=20);
    translate([-530, -330, 250]) rotate([0, 90, 0]) cylinder(r=7, h=40, $fn=28);
    for (s=[-1, 1]) { translate([700 - 10, s*38, AD_R[2]]) rotate([0, 90, 0]) cylinder(d=6.05, h=40, $fn=20); translate([690, s*604, AD_GA[2]]) rotate([0, 90, 0]) cylinder(d=6.05, h=40, $fn=20); translate([-3268, s*580, 410]) cylinder(d=6.05, h=40, $fn=20); }
}
module ad_flancs() for (s=[-1, 1]) ad_cote(s) {
    difference() { translate([-2050, 830, 250]) cube([1390, 4, 700]); translate([-770, 800, 945]) rotate([-90, 0, 0]) cylinder(r=6, h=80, $fn=24); }
    translate([-700, 826, 925]) cube([40, 6, 24]);
    translate([-672, 690, 250]) cube([12, 142, 30]);  translate([-672, 690, 145]) cube([12, 12, 135]);
}
module ad_essieux() for (x=[0, REAR_X]) {                                                // essieux schématiques, pour porter les roues
    translate([x, -757, WR]) rotate([-90, 0, 0]) cylinder(r=22, h=1514, $fn=32);
    for (s=[-1, 1]) translate([x == 0 ? 0 : x, s*(x == 0 ? 586 : 560), WR]) cylinder(r=12, h=(x == 0 ? 455 : 420) - WR, $fn=24);
}
