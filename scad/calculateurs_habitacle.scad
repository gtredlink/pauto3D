// Thème CALCULATEURS D'HABITACLE — planche de bord déposée, vue depuis le siège conducteur : boîtier de servitude ouvert,
// passerelle réseau, module de confort, récepteur de télécommande, antenne d'antidémarrage et clé, prise de diagnostic,
// module de porte conducteur et son passage de faisceau.
// Repère local : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au bas du tablier, au droit de la colonne,
// x = 0 sur la face habitacle du tablier (l'habitacle est en x < 0). Conduite à gauche, porte conducteur en y > 430.
// Les boîtiers du tablier se déposent vers l'arrière (-X), le module de porte vers l'habitacle (-Y).
// Unités : mm. Géométrie représentative des familles, sans référence de produit.
include <electronique_commun.scad>

HB_D   = 12;                                   // hauteur des plots du tablier
HB_BSI = [200, 255];  HB_PAS = [200, -170];  HB_CONF = [200, -330];      // centres [z, y] sur le tablier
HB_TR  = [-70, 330];                           // traverse de planche [x, z], rayon 22
HB_GX  = -70;  HB_GZ = 360.5;                  // gaine principale, posée sur la traverse
module hb_mur(c, d=HB_D) translate([-d, c[1], c[0]]) rotate([0, -90, 0]) children();          // local : +Z -> arrière, +X -> haut, +Y -> gauche
function hb_monde(c, p, d=HB_D) = [-d - p[2], c[1] + p[1], c[0] + p[0]];

// connecteurs en repère local du boîtier : [point de la face, largeur, hauteur, voies, rangs, broche]
HB_C_BSI = [[[36, 46, 33], 70, 20, 14, 2, 0.9], [[36, -44, 33], 60, 20, 12, 2, 0.9], [[-34, 46, 33], 60, 24, 8, 2, 1.5], [[-34, -44, 33], 44, 20, 8, 2, 0.9]];
HB_C_PAS = [[[0, 0, 26], 64, 22, 12, 2, 0.9]];
HB_C_CONF = [[[0, 31, 28], 50, 22, 10, 2, 0.9], [[0, -33, 28], 44, 22, 8, 2, 0.9]];
HB_C_REC = [[[0, 0, 16], 24, 14, 4, 1, 0.9]];
module hb_embases(C, fond) for (c=C) translate(c[0]) el_debout() el_embase(c[1], c[2], c[3], c[4], fond=fond, broche=c[5]);
module hb_fiches(C) for (c=C) translate(c[0]) el_debout() el_fiche(c[1], c[2], c[3], c[4], broche=c[5]);

// ============================================================ 1. BOÎTIER DE SERVITUDE
HB_B_O = [for (x=[-84, 84], y=[-70, 70]) [x, y]];                        // oreilles
HB_B_V = [for (x=[-68, 68], y=[-88, 88]) [x, y]];                        // vis du boîtier
HB_B_P = [for (x=[-58, 58], y=[-70, 0, 70]) [x, y]];                     // plots de carte
module hb_bsi_fond() hb_mur(HB_BSI) {
    difference() {
        linear_extrude(height=20) rrect(150, 190, 7);
        translate([0, 0, 2.5]) linear_extrude(height=30) rrect(145, 185, 5);
    }
    for (p=HB_B_P) translate([p[0], p[1], 2]) cylinder(r=3.5, h=10, $fn=20);
    for (p=HB_B_V) translate([p[0], p[1], 2]) difference() { cylinder(r=5.5, h=18, $fn=24); translate([0, 0, 3]) cylinder(r=1.55, h=20, $fn=16); }
    el_oreilles(HB_B_O, lg=12);
}
module hb_bsi_carte() hb_mur(HB_BSI) translate([0, 0, 12]) difference() {
    el_carte(142, 182);
    for (p=HB_B_V) translate([p[0], p[1], -1]) cylinder(r=8, h=5, $fn=24);
}
module hb_bsi_embases() hb_mur(HB_BSI) hb_embases(HB_C_BSI, 33 - 13.6);
module hb_bsi_composants() hb_mur(HB_BSI) translate([0, 0, 12]) {
    el_circuit([0, 4], 20, 20, 2);  el_circuit([2, -32], 12, 16);  el_circuit([-2, 40], 12, 16);
    for (k=[0:3]) translate([62, -54 + k*36, 1.5]) linear_extrude(height=11) rrect(12, 18, 1.5);   // relais soudés
    for (k=[0:5]) el_circuit([-56, -62 + k*25], 8, 10, 1.8);
}
module hb_bsi_argent() hb_mur(HB_BSI) translate([0, 0, 12]) { for (y=[-66, 66, 80]) el_condo([2, y], 4.5, 10); translate([10, -14, 1.5]) linear_extrude(height=3.5) rrect(11, 4.6, 2.2); }
module hb_bsi_capot() hb_mur(HB_BSI) difference() {
    translate([0, 0, 20]) linear_extrude(height=10) rrect(150, 190, 7);
    translate([0, 0, 19]) linear_extrude(height=8.5) rrect(145, 185, 5);
    for (c=HB_C_BSI) translate([c[0][0], c[0][1], 10]) linear_extrude(height=30) rrect(c[2] + 0.8, c[1] + 0.8, 2.7);
    for (p=HB_B_V) translate([p[0], p[1], 10]) cylinder(d=3.5, h=30, $fn=16);
}
module hb_bsi_vis_capot() hb_mur(HB_BSI) for (p=HB_B_V) translate([p[0], p[1], 30]) el_vis_tete(3, 22);
module hb_vis(c, O, h=4) hb_mur(c) for (p=O) translate([p[0], p[1], h]) el_vis(6, 24, 10);
module hb_bsi_vis() hb_vis(HB_BSI, HB_B_O);
module hb_bsi_fiches() hb_mur(HB_BSI) hb_fiches(HB_C_BSI);

// ============================================================ 2. PASSERELLE RÉSEAU / 3. MODULE DE CONFORT
HB_P_O = [for (x=[-49, 49]) [x, 0]];
HB_F_O = [for (x=[-59, 59], y=[-40, 40]) [x, y]];
module hb_boitier(lx, ly, h, C, O) difference() {
    union() {
        hull() { linear_extrude(height=h - 4) rrect(lx, ly, 5); linear_extrude(height=h) rrect(lx - 8, ly - 8, 5); }
        el_oreilles(O, lg=12);
    }
    for (c=C) el_poche_debout(c[0], c[1], c[2], 4);
}
module hb_passerelle() hb_mur(HB_PAS) { hb_boitier(80, 110, 26, HB_C_PAS, HB_P_O); for (s=[-1, 1], k=[0:2]) translate([s*(20 + k*5), 0, 25.5]) cube([2, 70, 1.6], center=true); }
module hb_passerelle_embase() hb_mur(HB_PAS) hb_embases(HB_C_PAS, 4);
module hb_passerelle_vis() hb_vis(HB_PAS, HB_P_O);
module hb_passerelle_fiche() hb_mur(HB_PAS) hb_fiches(HB_C_PAS);
module hb_confort() hb_mur(HB_CONF) hb_boitier(100, 130, 28, HB_C_CONF, HB_F_O);
module hb_confort_embases() hb_mur(HB_CONF) hb_embases(HB_C_CONF, 4);
module hb_confort_vis() hb_vis(HB_CONF, HB_F_O);
module hb_confort_fiches() hb_mur(HB_CONF) hb_fiches(HB_C_CONF);

// ============================================================ 4. RÉCEPTEUR DE TÉLÉCOMMANDE (patte au-dessus de la traverse)
HB_REC = [410, -230];  HB_REC_D = 44;
module hb_recepteur() hb_mur(HB_REC, HB_REC_D) difference() {
    union() { hb_boitier(50, 66, 16, HB_C_REC, []); for (s=[-1, 1]) translate([0, s*39, 0]) linear_extrude(height=3) difference() { translate([0, -s*3]) square([16, 16], center=true); circle(d=4.4, $fn=16); } }
}
module hb_recepteur_embase() hb_mur(HB_REC, HB_REC_D) hb_embases(HB_C_REC, 4);
module hb_recepteur_vis() hb_mur(HB_REC, HB_REC_D) for (s=[-1, 1]) translate([0, s*39, 3]) el_vis_tete(4, 10);
module hb_recepteur_fiche() hb_mur(HB_REC, HB_REC_D) hb_fiches(HB_C_REC);

// ============================================================ 5-6. ANTIDÉMARRAGE : ANTENNE AUTOUR DU BARILLET, CLÉ
HB_COL = 25;  HB_COL0 = [0, 0, 180];  HB_CD = [-cos(HB_COL), 0, sin(HB_COL)];                 // colonne : départ et direction
module hb_col(s) translate(HB_COL0 + HB_CD*s) rotate([0, HB_COL - 90, 0]) children();          // +Z local le long de la colonne vers le volant, +X vers le haut
HB_BAR = 300;                                                                               // abscisse du barillet (axe dirigé vers -Y)
HB_ANT_Y = -62;
module hb_antenne() hb_col(HB_BAR) {
    translate([0, HB_ANT_Y + 6, 0]) rotate([90, 0, 0]) difference() { rcyl(23, 12, 2, 48); translate([0, 0, -1]) cylinder(r=15.3, h=14, $fn=40); }
    translate([21.2, HB_ANT_Y, 0]) cube([9.6, 11, 22], center=true);
}
module hb_antenne_embase() hb_col(HB_BAR) translate([29, HB_ANT_Y, 0]) rotate([90, 0, 0]) el_embase(22, 12, 4, 1, fond=3);
module hb_antenne_fiche()  hb_col(HB_BAR) translate([29, HB_ANT_Y, 0]) rotate([90, 0, 0]) el_fiche(22, 12, 4, 1);
HB_CL_Y = -77;                                                                              // épaulement de la clé contre le barillet
module hb_cle_profil() hull() { translate([0, -12]) square([20, 2], center=true); translate([0, -22]) circle(17, $fn=40); translate([0, -50]) circle(15, $fn=40); }
module hb_cle_poser() hb_col(HB_BAR) translate([0, HB_CL_Y, 0]) rotate([0, 90, 0]) translate([0, 0, -7]) children();   // plan de la clé : X (travers) / Y (long), épaisseur selon Z local
module hb_cle_lame() hb_cle_poser() {
    translate([-4.5, -12, 5.8]) cube([9, 46, 2.4]);                                          // lame, dans le canal du barillet
    translate([0, -11.5, 2]) linear_extrude(height=10) square([18, 7], center=true);
}
module hb_cle_coque() hb_cle_poser() difference() {
    linear_extrude(height=8) hb_cle_profil();
    translate([0, 0, 2]) linear_extrude(height=10) offset(delta=-2) hb_cle_profil();
    translate([-9.2, -15.2, 1.9]) cube([18.4, 16, 12]);
}
module hb_cle_carte() hb_cle_poser() translate([0, 0, 3]) {
    linear_extrude(height=1.2) offset(delta=-3) difference() { hb_cle_profil(); translate([0, -11]) square([40, 14], center=true); }
    for (y=[-28, -38]) translate([0, y, 1]) linear_extrude(height=4.6) circle(3, $fn=20);     // contacts des touches
}
module hb_cle_transpondeur() hb_cle_poser() translate([-11.5, -31, 4.2]) cube([3.2, 12, 3]);       // puce d'antidémarrage
module hb_cle_pile() hb_cle_poser() translate([0, -51, 4.4]) cylinder(r=9, h=2.8, $fn=40);
module hb_cle_dessus() hb_cle_poser() {
    difference() { translate([0, 0, 8]) linear_extrude(height=5) hb_cle_profil(); translate([0, 0, 7]) linear_extrude(height=4) offset(delta=-2) hb_cle_profil(); translate([-9.2, -15.2, 7]) cube([18.4, 16, 5.2]); }
    for (y=[-28, -38]) translate([0, y, 13 - eps]) linear_extrude(height=1) rrect(13, 7.5, 2);   // touches
    translate([0, -51, 13 - eps]) cylinder(r=3, h=0.8, $fn=24);
}
module hb_badge() hb_cle_poser() {                                                          // variante : badge mains libres
    hull() { translate([0, -38, 1.5]) linear_extrude(height=9) rrect(38, 64, 9); translate([0, -38, 0]) linear_extrude(height=12) rrect(34, 60, 8); }
    for (y=[-22, -36, -50]) translate([0, y, 12 - eps]) linear_extrude(height=1) rrect(16, 8, 3);
    translate([0, -70, 6]) rotate([90, 0, 0]) rotate([0, 0, 0]) translate([0, 3, 0]) rotate([0, 90, 0]) rotate_extrude($fn=32) translate([6, 0]) circle(1.5, $fn=12);
}
module hb_bouton() hb_col(HB_BAR) translate([0, HB_CL_Y + 6, 0]) rotate([90, 0, 0]) { translate([0, 0, -22]) rcyl(14, 24, 1.5, 40); rcyl(19, 3, 1, 48); translate([0, 0, 3 - eps]) rcyl(15.5, 5, 1.5, 48); }   // variante : bouton avec antenne intégrée

// ============================================================ 7. PRISE DE DIAGNOSTIC (16 voies, sous la planche, vers l'arrière)
HB_OBD = [-150, 100, 62];                                                                    // centre de la façade de la patte
module hb_obd_d(d=0) offset(delta=d) polygon([[-19, 7], [19, 7], [16, -7], [-16, -7]]);          // contour trapézoïdal (2D : Y, Z)
module hb_obd() translate(HB_OBD) {
    difference() {
        union() { translate([-3, 0, 0]) el_x(3) rrect(56, 24, 3); translate([-eps, 0, 0]) el_x(21) hb_obd_d(2); }
        translate([-4, 0, 0]) el_x(16) difference() { hb_obd_d(0.2); rrect(27, 2, 0.5); }        // ouverture, languette centrale
    }
    for (i=[-3.5:3.5], z=[-3.8, 3.8]) translate([10.8, i*3.4, z]) cube([19.6, 1.8, 0.9], center=true);
    for (s=[-1, 1]) translate([2.05, s*21.4, 0]) rotate([90, 0, 0]) linear_extrude(height=9, center=true) polygon([[0, 0], [5, 0], [0, 0.1]]);   // crans
}
HB_C_OBD = [HB_OBD + [24, 0, 0], 40, 16, 8, 2, 0.9];
module hb_obd_embase() translate(HB_C_OBD[0]) el_embase(40, 16, 8, 2, fond=3.1);
module hb_obd_fiche() translate(HB_C_OBD[0]) el_fiche(40, 16, 8, 2);
module hb_obd_patte() {
    difference() { translate(HB_OBD) el_x(2) rrect(76, 40, 4); translate(HB_OBD - [2, 0, 0]) el_x(8) offset(delta=2.3) hb_obd_d(); }
    for (s=[-1, 1]) translate([HB_OBD[0], HB_OBD[1] + s*36.5 - 1.5, HB_OBD[2] - 12]) cube([-HB_OBD[0] - 2, 3, 24]);
    for (s=[-1, 1]) translate([-2, HB_OBD[1] + s*46, HB_OBD[2]]) rotate([0, 90, 0]) linear_extrude(height=2) difference() { translate([0, -s*3]) square([24, 16], center=true); circle(d=6.6, $fn=20); }
}
module hb_obd_patte_vis() for (s=[-1, 1]) translate([-2, HB_OBD[1] + s*46, HB_OBD[2]]) rotate([0, -90, 0]) el_vis(6, 14, 10);

// ============================================================ 8. MODULE DE PORTE (face habitacle du panneau de porte, connecteurs vers l'intérieur de la porte)
HB_PY = 445;                                   // face habitacle du panneau de porte (épaisseur 2)
HB_MP = [-330, 250];                           // centre [x, z]
module hb_porte(dy=0) translate([HB_MP[0], HB_PY + dy, HB_MP[1]]) children();
HB_C_MP = [[-30, 46, 8, 2], [28, 50, 10, 2]];                                              // [x, largeur, voies, rangs] ; face d'embase à y = +4
HB_MP_V = [for (x=[-68, 68]) [x, 0]];
module hb_mp_axe(c) translate([c[0], 4, 0]) rotate([0, 0, 90]) children();                   // +X -> +Y (vers l'intérieur de la porte)
module hb_module_porte() hb_porte() {
    difference() {
        translate([0, -3, 0]) rotate([90, 0, 0]) hull() { linear_extrude(height=18) rrect(120, 84, 6); linear_extrude(height=22) rrect(112, 76, 6); }
        for (c=HB_C_MP) translate([c[0], -3.95, 0]) rotate([-90, 0, 0]) linear_extrude(height=8) rrect(c[1] + 0.1, 20.1, 2.5);
    }
    rotate([90, 0, 0]) linear_extrude(height=3 + eps) difference() { rrect(152, 70, 10); rrect(112, 24, 3); for (p=HB_MP_V) translate(p) circle(d=5.4, $fn=20); }
    for (k=[-4:4]) translate([k*11, -25 + eps, 0]) rotate([90, 0, 0]) linear_extrude(height=3, scale=[0.6, 0.98]) square([3, 60], center=true);
}
module hb_module_porte_embases() hb_porte() for (c=HB_C_MP) hb_mp_axe(c) el_embase(c[1], 20, c[2], c[3], fond=7.9);
module hb_module_porte_vis() hb_porte() for (p=HB_MP_V) translate([p[0], -3, p[1]]) rotate([90, 0, 0]) el_vis(5, 14, 8);
module hb_module_porte_fiches() hb_porte() for (c=HB_C_MP) hb_mp_axe(c) el_fiche(c[1], 20, c[2], c[3]);

// ============================================================ FAISCEAU (gaine sur la traverse, dérivations, passage de porte)
HB_JP = [-26, 505, 330];                       // axe du soufflet de porte (selon X)
function hb_sortie(c, C, d=HB_D) = hb_monde(c, C[0] + [0, 0, el_fiche_bout()], d);
module hb_gaine() el_gaine([[HB_GX, -380, HB_GZ], [HB_GX, 380, HB_GZ], [-18, 402, HB_GZ - 10], [-18, 440, HB_JP[2]], [-12, HB_JP[1], HB_JP[2]], [-36, HB_JP[1], HB_JP[2]]], 8, 18, 6);
module hb_monte(p, x, dy, r) el_cable([p, [x, p[1], p[2]], [x, p[1] + dy, HB_GZ - 24], [x + 12, p[1] + dy*1.3, HB_GZ + 2], [HB_GX, p[1] + dy*2, HB_GZ]], r, 14, 12);
module hb_derivations() {
    for (i=[0, 1]) hb_monte(hb_sortie(HB_BSI, HB_C_BSI[i]), -110, 6, 5);
    for (i=[2, 3]) hb_monte(hb_sortie(HB_BSI, HB_C_BSI[i]), -128, -10, 5);
    hb_monte(hb_sortie(HB_PAS, HB_C_PAS[0]), -110, 8, 5);
    for (i=[0, 1]) hb_monte(hb_sortie(HB_CONF, HB_C_CONF[i]), -110, 8, 4.5);
    let(p = hb_sortie(HB_REC, HB_C_REC[0], HB_REC_D)) el_cable([p, p + [-14, 0, 0], p + [-14, 12, -46], [HB_GX, p[1] + 26, HB_GZ]], 2.6, 10, 10);
    let(p = HB_C_OBD[0] + [el_fiche_bout(), 0, 0]) el_cable([p, [-34, p[1], p[2]], [-34, p[1], 352], [-48, p[1] - 6, HB_GZ + 4], [HB_GX, p[1] - 20, HB_GZ]], 4, 18, 12);
    let(p = HB_COL0 + HB_CD*HB_BAR + [0, HB_ANT_Y, 0] + (29 + el_fiche_bout())*[sin(HB_COL), 0, cos(HB_COL)])
        el_cable([p, p + 14*[sin(HB_COL), 0, cos(HB_COL)], p + [60, 0, 26], [HB_GX - 24, HB_ANT_Y, HB_GZ + 14], [HB_GX, HB_ANT_Y + 14, HB_GZ]], 2.6, 14, 10);
}
module hb_colliers() for (y=[-290, -120, 45, 170, 340]) translate([HB_GX, y, 0]) rotate([90, 0, 0]) linear_extrude(height=5, center=true) difference() {
    hull() { translate([0, HB_TR[1]]) circle(23.4, $fn=56); translate([0, HB_GZ]) circle(9.4, $fn=32); }
    hull() { translate([0, HB_TR[1]]) circle(22.05, $fn=56); translate([0, HB_GZ]) circle(8.05, $fn=32); }
}
HB_SF = [-38.5, -97.5];                        // faces du pied avant et du chant de porte
module hb_soufflet_porte() translate([HB_SF[0], HB_JP[1], HB_JP[2]]) rotate([0, -90, 0]) difference() {
    union() {
        rcyl(21, 5, 1.5, 40); translate([0, 0, HB_SF[0] - HB_SF[1] - 5]) rcyl(21, 5, 1.5, 40);
        translate([0, 0, -8]) cylinder(r=14.8, h=9, $fn=40); translate([0, 0, HB_SF[0] - HB_SF[1] - 1]) cylinder(r=14.8, h=9, $fn=40);
        translate([0, 0, 4]) soufflet(17, 17, 51, 6);
    }
    translate([0, 0, -20]) cylinder(r=9.5, h=120, $fn=32);
}
module hb_faisceau_porte() {
    el_gaine([[-36, HB_JP[1], HB_JP[2]], [-140, HB_JP[1], HB_JP[2]], [-210, 505, HB_MP[1]], [HB_MP[0] + 28 + 34, 518, HB_MP[1]], [HB_MP[0] + 28, 512, HB_MP[1]], [HB_MP[0] + 28, HB_PY + 4 + el_fiche_bout(), HB_MP[1]]], 7, 16, 5, 12);
    el_cable([[HB_MP[0] + 62, 518, HB_MP[1]], [HB_MP[0] + 20, 522, HB_MP[1] + 8], [HB_MP[0] - 30, 514, HB_MP[1]], [HB_MP[0] - 30, HB_PY + 4 + el_fiche_bout(), HB_MP[1]]], 4.5, 14, 12);
}

// ============================================================ CONTEXTE
HB_FIX = concat([for (p=HB_B_O) HB_BSI + p], [for (p=HB_P_O) HB_PAS + p], [for (p=HB_F_O) HB_CONF + p]);   // [z, y]
module hb_tablier() difference() {
    union() {
        translate([0, -430, 0]) cube([3, 860, 420]);
        for (p=HB_FIX) translate([eps, p[1], p[0]]) rotate([0, -90, 0]) cylinder(r1=13, r2=8.5, h=HB_D + eps, $fn=32);
        for (p=HB_FIX) translate([-2, p[1], p[0]]) rotate([0, 90, 0]) hex(10, 9);
        for (s=[-1, 1]) translate([3 - eps, HB_OBD[1] + s*46, HB_OBD[2]]) rotate([0, 90, 0]) hex(10, 5);
    }
    for (p=HB_FIX) translate([-30, p[1], p[0]]) rotate([0, 90, 0]) cylinder(d=6.1, h=60, $fn=20);
    for (s=[-1, 1]) translate([-5, HB_OBD[1] + s*46, HB_OBD[2]]) rotate([0, 90, 0]) cylinder(d=6.1, h=30, $fn=20);
    hb_col(-40) cylinder(r=26, h=80, $fn=40);
}
module hb_traverse() {
    translate([HB_TR[0], -428, HB_TR[1]]) rotate([-90, 0, 0]) difference() { cylinder(r=22, h=856, $fn=56); translate([0, 0, -1]) cylinder(r=19, h=860, $fn=48); }
    for (y=[-415, 415]) translate([HB_TR[0] + 10, y - 2, HB_TR[1] - 34]) cube([60 - eps, 4, 30]);      // goussets vers le tablier
    for (s=[-1, 1]) translate([HB_TR[0] - 18, s*26 - 2, 190]) cube([36, 4, 122]);                        // chape de colonne
    difference() { translate([HB_TR[0] + 14, HB_REC[1] - 44, HB_TR[1]]) cube([12, 88, 14]); translate([HB_TR[0], -428, HB_TR[1]]) rotate([-90, 0, 0]) cylinder(r=21.9, h=856, $fn=56); }
    difference() { translate([-44, HB_REC[1] - 44, HB_TR[1]]) cube([2, 88, 108]);                        // patte du récepteur
                   for (s=[-1, 1]) translate([-50, HB_REC[1] + s*39, HB_REC[0]]) rotate([0, 90, 0]) cylinder(d=4.05, h=20, $fn=16); }
}
module hb_colonne() difference() {
    union() {
        hb_col(-30) cylinder(r=22, h=430, $fn=40);
        hb_col(HB_BAR) { rcyl_centre(27, 60); translate([0, -20, 0]) rotate([90, 0, 0]) cylinder(r=15, h=61, $fn=40); }   // logement et barillet
    }
    hb_col(HB_BAR) translate([0, HB_CL_Y, 0]) rotate([0, 90, 0]) translate([-4.7, -6, -1.4]) cube([9.4, 43, 2.8]);   // canal de clé
}
module rcyl_centre(r, h) translate([0, 0, -h/2]) rcyl(r, h, 2, 40);
module hb_porte_contexte() {
    difference() {
        translate([-620, HB_PY, 0]) cube([523, 2, 420]);
        translate([HB_MP[0], HB_PY - 1, HB_MP[1]]) rotate([-90, 0, 0]) linear_extrude(height=6) rrect(114, 26, 4);             // ouverture des connecteurs
        for (p=HB_MP_V) translate([HB_MP[0] + p[0], HB_PY - 1, HB_MP[1] + p[1]]) rotate([-90, 0, 0]) cylinder(d=5.05, h=10, $fn=20);
    }
    for (s=[0, 1]) let(x = s == 0 ? -38.5 : -100.5) difference() {                                  // pied avant, chant de porte
        translate([x, s == 0 ? 430 : HB_PY, 0]) cube([3, s == 0 ? 130 : 115, 420]);
        translate([x - 1, HB_JP[1], HB_JP[2]]) rotate([0, 90, 0]) cylinder(r=15, h=6, $fn=40);
    }
    translate([-38.5, 430, 0]) cube([41.5, 3, 320]);                                                  // doublure du pied avant
}
