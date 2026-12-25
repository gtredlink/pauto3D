// Thème CÂBLES ET ACCESSOIRES DE RECHARGE — familles génériques, aucune marque ni référence.
// Repère propre au thème (et non le repère véhicule de common.scad) :
//   X vers la droite face au mur, Y vers le mur (le mur est en Y >= 0), Z vers le haut.
//   Origine : au pied du mur, à l'aplomb du centre de la borne murale. Unités : mm.
// Scène : borne murale en contexte (bas à 1 m du sol) ; à sa droite, support de câble mural (range-fiche et
// crochet) avec un câble mode 3 Type 2 lové ; à sa gauche, enrouleur mural ; au sol, câble mode 2 avec son
// boîtier de contrôle et de protection et sa fiche domestique, sac de rangement, adaptateurs, capteur de délestage ;
// devant le lecteur de la borne, un badge et un porte-clés RFID.
// Toutes les pièces sont dessinées en position montée ; l'éclaté est fait par le visualiseur.
include <borne_murale.scad>

ACR_BORNE_Z = 1000;                       // bas de la borne
ACR_SUP = [430, 0, 0];                    // support de câble (axe vertical X)
ACR_HOL_Z = 1250;                         // range-fiche
ACR_HOOK_Z = 1100;                        // crochet
ACR_COIL = [430, -40, 946];               // câble mode 3 : centre de la boucle (axe Y)
ACR_COIL_R = 170;
ACR_ENR = [-480, 0, 1200];                // enrouleur : centre du tambour sur le mur
ACR_M2 = [-450, -450];                    // câble mode 2 : centre du rouleau au sol
ACR_M2_R = 170;

// ============================================================ CONTEXTE : BORNE MURALE, MUR, SOL
module acr_borne(k) translate([0, 0, ACR_BORNE_Z]) {
    if (k == 0) bm_fond();
    if (k == 1) bm_capot();
    if (k == 2) { bm_socle(); bm_socle_couvercle(); }
    if (k == 3) { bm_capot_fenetre(); bm_capot_voyant(); }
}
module acr_mur() difference() {
    translate([-1000, 0, 0]) cube([2000, 80, 1700]);
    for (z=[1080, 1370]) translate([ACR_SUP[0], -1, z]) rotate([-90, 0, 0]) cylinder(r=2.6, h=40, $fn=16);                  // vis du support
    for (z=[-120, 120]) translate([ACR_ENR[0], -1, ACR_ENR[2] + z]) rotate([-90, 0, 0]) cylinder(r=3.1, h=46, $fn=16);      // vis de l'enrouleur
}
module acr_sol() translate([-1000, -1150, -30]) cube([2000, 1230, 30]);

// ============================================================ 1. BADGES RFID
// badge présenté : à plat contre la fenêtre du lecteur
module acr_badge_pose() translate([0, -BM_DF - BM_DC - 0.4, ACR_BORNE_Z + 330]) rotate([90, 6, 0]) children();
module acr_badge() acr_badge_pose() difference() {
    linear_extrude(height=0.8, center=true) rrect(86, 54, 3);
    translate([30, 18, 0]) cylinder(r=3, h=2, center=true, $fn=16);
}
module acr_badge_impression() acr_badge_pose() translate([-12, -4, 0.4 - eps]) linear_extrude(height=0.3) square([50, 22], center=true);
// porte-clés : son anneau est passé sur le crochet du support de câble, devant le câble lové
ACR_PC = [ACR_SUP[0], -138, ACR_HOOK_Z + 8 - 11.8];      // centre de l'anneau
module acr_porte_cles() translate(ACR_PC + [0, 0, -13 - 2.7]) rotate([90, 0, 90]) translate([0, -27, 0]) difference() {
    hull() { cylinder(r=17, h=6, center=true, $fn=32); translate([0, 26, 0]) cylinder(r=8, h=6, center=true, $fn=20); }
    translate([0, 27, 0]) cylinder(r=4, h=8, center=true, $fn=24);
}
module acr_anneau() translate(ACR_PC) rotate([90, 0, 0]) rotate_extrude($fn=40) translate([13, 0]) circle(1.2, $fn=10);

// ============================================================ 2. CÂBLE MODE 3 TYPE 2 - TYPE 2, lové sur le crochet
ACR_FV = [ACR_SUP[0], -20, ACR_HOL_Z];     // tête du connecteur côté véhicule, rangé dans le range-fiche
function acr_m3_helix() = [for (i=[0:round(2.25*32)]) let(t=i/32, a=90 + 360*t)
    ACR_COIL + [ACR_COIL_R*cos(a), -26*t, ACR_COIL_R*sin(a)]];
function acr_m3_path() = let(H = acr_m3_helix(), e = H[len(H)-1]) bm_join([
    [ACR_FV + [0, -200, BM_FICHE_DY], ACR_FV + [0, -212, BM_FICHE_DY]],
    bm_bez(ACR_FV + [0, -212, BM_FICHE_DY], ACR_FV + [0, -290, BM_FICHE_DY], H[0] + [150, -10, 40], H[0], 14),
    H,
    bm_bez(e, e + [0, 0, -110], [ACR_SUP[0] - 200, -110 + BM_FICHE_DY, 640], [ACR_SUP[0] - 200, -110 + BM_FICHE_DY, 574], 10),
    [[ACR_SUP[0] - 200, -110 + BM_FICHE_DY, 574], [ACR_SUP[0] - 200, -110 + BM_FICHE_DY, 562]]]);
module acr_m3_cable() bm_poly([bm_mesh(acr_m3_path(), 8, 14)]);
// connecteur côté véhicule (alvéoles), rangé : tête vers le mur (+Y)
module acr_m3_fiche_vehicule() translate(ACR_FV) rotate([90, 0, 0]) bm_fiche_t2(false);
// fiche côté borne (broches), qui pend : tête vers le bas
module acr_m3_fiche_borne() translate([ACR_SUP[0] - 200, -110, 572 - 210]) bm_fiche_t2(true);
module acr_m3_contacts() translate([ACR_SUP[0] - 200, -110, 572 - 210]) for (p=BM_T2_PINS) translate([p[0], p[1], 4]) cylinder(r=p[2]*0.85 + 0.05, h=22.4, $fn=14);

// ============================================================ 3. CÂBLE MODE 2 avec boîtier de contrôle et fiche domestique (au sol)
ACR_FD = [-840, -730, 19];                  // fiche domestique, couchée au sol (axe X)
ACR_BOX = [-650, -720, 28];                 // boîtier de contrôle et de protection (axe X)
function acr_m2_helix() = [for (i=[0:round(2.5*32)]) let(t=i/32, a=270 + 360*t)
    [ACR_M2[0] + ACR_M2_R*cos(a), ACR_M2[1] + ACR_M2_R*sin(a), 6 + 12.2*t]];
function acr_m2_path() = let(H = acr_m2_helix(), e = H[len(H)-1]) bm_join([
    bm_bez(ACR_BOX + [110, 0, 0], ACR_BOX + [150, 0, 0], H[0] + [-80, 0, 0], H[0], 10),
    H,
    bm_bez(e, e + [-110, 0, 0], [-720, -300, 31 + BM_FICHE_DY], [-720, -418, 31 + BM_FICHE_DY], 10),
    [[-720, -418, 31 + BM_FICHE_DY], [-720, -430, 31 + BM_FICHE_DY]]]);
module acr_m2_cable() bm_poly([bm_mesh(acr_m2_path(), 6, 12)]);
module acr_m2_cordon() bm_poly([bm_mesh(bm_bez(ACR_BOX + [-110, 0, 0], ACR_BOX + [-150, 0, 0], ACR_FD + [60, 0, 0], ACR_FD + [12, 0, 0], 8), 6, 12)]);
module acr_m2_boitier() translate(ACR_BOX) {
    rotate([0, 90, 0]) linear_extrude(height=200, center=true) rrect(56, 92, 18);
    for (s=[-1, 1]) translate([s*105, 0, 0]) rotate([0, 90, 0]) cylinder(r1=s > 0 ? 14 : 10, r2=s > 0 ? 10 : 14, h=24, center=true, $fn=24);
}
module acr_m2_ecran() translate(ACR_BOX + [0, 0, 28 - eps]) {
    translate([-30, 0, 0]) linear_extrude(height=1) rrect(70, 40, 4);
    for (k=[0:2]) translate([30 + 16*k, 12, 0]) cylinder(r=3, h=1.5, $fn=12);
    translate([45, -12, 0]) cylinder(r=7, h=2, $fn=20);
}
// connecteur côté véhicule, couché au sol, tête vers -Y
module acr_m2_fiche_vehicule() translate([-720, -630, 31]) rotate([0, 180, 0]) rotate([-90, 0, 0]) bm_fiche_t2(false);
// fiche domestique 2P+T (type E), broches vers -X
module acr_fiche_domestique() translate(ACR_FD) rotate([0, -90, 0]) {
    difference() { union() { cylinder(r=19, h=46, $fn=36); translate([0, 0, -18]) cylinder(r1=9, r2=17, h=18 + eps, $fn=28); }
                   translate([0, 0, 40]) cylinder(r=14, h=8, $fn=28);
                   translate([-0, 8, 30]) cylinder(r=2.6, h=20, $fn=12); }               // alvéole de terre
}
module acr_fiche_domestique_broches() translate(ACR_FD) rotate([0, -90, 0]) for (s=[-1, 1]) translate([s*9.5, -3, 40]) cylinder(r=2.4, h=25, $fn=14);

// ============================================================ 4. SUPPORT DE CÂBLE (range-fiche et crochet)
module acr_support() translate(ACR_SUP) {
    difference() {
        bm_xz(0, 6) translate([0, 1225]) rrect(120, 330, 16);
        for (z=[1080, 1370]) translate([0, -3, z]) rotate([90, 0, 0]) cylinder(r=3.2, h=10, center=true, $fn=12);
    }
    // range-fiche : prise factice qui reçoit le connecteur
    translate([0, 0, ACR_HOL_Z]) difference() {
        translate([0, -6, 0]) rotate([90, 0, 0]) linear_extrude(height=34) offset(r=5) bm_t2_2d(28);
        translate([0, -20, 0]) rotate([90, 0, 0]) linear_extrude(height=30) offset(r=0.5) bm_t2_2d(27.3);
    }
    // crochet
    translate([0, -6, ACR_HOOK_Z]) rotate([90, 0, 0]) cylinder(r=8, h=150, $fn=24);
    translate([0, -156, ACR_HOOK_Z]) hull() { sphere(8, $fn=20); translate([0, 0, 26]) sphere(8, $fn=20); }
}
module acr_support_vis() for (z=[1080, 1370]) translate([ACR_SUP[0], -6, z]) rotate([90, 0, 0]) bm_vis(5, 40);

// ============================================================ 5. ENROULEUR DE CÂBLE MURAL
module acr_enrouleur_platine() translate(ACR_ENR) {
    difference() { bm_xz(0, 8) translate([0, -42]) rrect(160, 384, 14); for (z=[-120, 120]) translate([0, -4, z]) rotate([90, 0, 0]) cylinder(r=4, h=12, center=true, $fn=14); }
    for (z=[-120, 120]) translate([0, -8, z]) rotate([90, 0, 0]) bm_vis(6, 50);
    translate([0, -8, 0]) rotate([90, 0, 0]) cylinder(r=30, h=24, $fn=36);                       // moyeu (ressort de rappel)
}
module acr_enrouleur_tambour() translate(ACR_ENR + [0, -32, 0]) rotate([90, 0, 0]) {
    for (z=[0, 136]) translate([0, 0, z]) difference() { cylinder(r=200, h=6, $fn=72); translate([0, 0, -1]) cylinder(r=40, h=8, $fn=36);
        for (k=[0:5]) rotate([0, 0, 60*k]) translate([120, 0, -1]) cylinder(r=35, h=8, $fn=28); }
    difference() { cylinder(r=110, h=142, $fn=60); translate([0, 0, -1]) cylinder(r=100, h=144, $fn=60); }
    cylinder(r=30, h=142, $fn=36);
    for (k=[0:3]) rotate([0, 0, 90*k]) translate([0, -4, 0]) cube([105, 8, 142]);
}
module acr_enrouleur_guide() translate(ACR_ENR + [0, -100, -215]) {
    rotate([0, 90, 0]) for (s=[-1, 1]) translate([0, s*16, -60]) cylinder(r=7, h=120, $fn=20);        // rouleaux guide-câble
    for (s=[-1, 1]) translate([s*64, 32.5, 0]) cube([8, 119 + eps, 30], center=true);                             // bras jusqu'à la platine
}

// ============================================================ 6. SAC DE RANGEMENT
module acr_sac() translate([480, -520, 0]) {
    hull() for (x=[-1, 1], y=[-1, 1]) translate([x*190, y*120, 0]) { translate([0, 0, 18]) sphere(18, $fn=20); translate([0, 0, 110]) sphere(30, $fn=20); }
}
module acr_sac_fermeture() translate([480, -520, 140 - 1]) linear_extrude(height=2) difference() { rrect(420, 260, 40); rrect(410, 250, 36); }
module acr_sac_poignees() translate([480, -520, 0]) for (y=[-60, 60]) translate([0, y, 140]) rotate([90, 0, 0]) rotate_extrude(angle=180, $fn=32) translate([70, 0]) scale([1, 0.5]) circle(7, $fn=12);

// ============================================================ 7. ADAPTATEURS
// adaptateur Type 2 (côté câble) / Type 1 (côté véhicule), couché, axe X
module acr_adaptateur_t2t1() translate([80, -680, 32]) rotate([0, 90, 0]) {
    difference() { linear_extrude(height=40) offset(r=4) bm_t2_2d(26); for (p=BM_T2_PINS) translate([p[0], p[1], -1]) cylinder(r=p[2] + 0.9, h=22, $fn=14); }  // entrée Type 2 (alvéoles)
    translate([0, -4, 40 - eps]) cylinder(r1=32, r2=28, h=60, $fn=48);
    translate([0, -4, 100 - eps]) difference() { cylinder(r=26, h=40, $fn=48); translate([0, 0, 15]) cylinder(r=22, h=30, $fn=48); }   // sortie Type 1
    translate([0, 26, 60]) rotate([10, 0, 0]) rbox([12, 10, 40], 3);                                          // verrou
}
module acr_adaptateur_t2t1_broches() translate([80, -680, 32]) rotate([0, 90, 0]) translate([0, -4, 100]) for (p=[[-9, 4, 2.5], [9, 4, 2.5], [0, -10, 2.8], [-7, 13, 1.4], [7, 13, 1.4]])
    translate([p[0], p[1], 15 - eps]) cylinder(r=p[2], h=22, $fn=14);
// adaptateur de fiche pour boîtier mode 2 : fiche industrielle (bleue) et cordon court
module acr_adaptateur_cee() translate([-400, -880, 31]) rotate([0, 90, 0]) {
    difference() { cylinder(r=31, h=60, $fn=48); translate([0, 0, -1]) cylinder(r=26, h=40, $fn=48); }
    translate([0, 0, 60 - eps]) cylinder(r1=26, r2=14, h=40, $fn=36);
    translate([3, 30, 15]) cube([8, 6, 10], center=true);                                                     // détrompeur
}
module acr_adaptateur_cee_broches() translate([-400, -880, 31]) rotate([0, 90, 0]) for (a=[90, 210, 330]) rotate([0, 0, a]) translate([16, 0, 10]) cylinder(r=a == 90 ? 3 : 2.5, h=30, $fn=14);
module acr_adaptateur_cee_cordon() bm_poly([bm_mesh(bm_bez([-308, -880, 31], [-250, -880, 31], [-220, -820, 16], [-172, -820, 16], 10), 6, 12)]);
module acr_adaptateur_cee_connecteur() translate([-180, -820, 16]) rotate([0, 90, 0]) { cylinder(r=16, h=50, $fn=32); translate([0, 0, 50 - eps]) cylinder(r=12, h=14, $fn=28); }

// ============================================================ 8. CAPTEUR DE DÉLESTAGE (tore ouvrant et module)
module acr_tore() translate([300, -830, 34]) rotate([90, 0, 0]) {
    difference() { cylinder(r=34, h=26, center=true, $fn=48); cylinder(r=17, h=28, center=true, $fn=32); translate([0, 0, 0]) cube([1.5, 80, 30], center=true); }
    translate([0, 38, 0]) cube([18, 12, 22], center=true);                       // verrou du tore ouvrant
}
module acr_tore_cordon() bm_poly([bm_mesh(bm_bez([300, -830, 76], [300, -830, 120], [430, -880, 20], [506, -880, 20], 12), 2.2, 8)]);
// module de délestage pour rail DIN, posé sur le dos (nez vers le haut)
module acr_tore_module() translate([520, -880, BM_DIN_Y0]) rotate([-90, 0, 0]) bm_yz(0, 35.4) bm_din_profil();
module acr_tore_module_voyants() translate([520, -880, 78 + BM_DIN_Y0 - eps]) for (k=[0:2]) translate([-10 + 10*k, -12, 0]) cylinder(r=2, h=1.5, $fn=12);
