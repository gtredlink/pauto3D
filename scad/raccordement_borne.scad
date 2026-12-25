// Thème RACCORDEMENT D'UNE BORNE (tableau, protections, liaison, terre) — familles génériques, aucune marque.
// Repère propre au thème (et non le repère véhicule de common.scad) :
//   X le long du trajet, du tableau (X = 0) vers la borne (X > 0) ; Y vers le mur (le mur est en Y >= 0) ;
//   Z vers le haut. Origine : au pied du mur, à l'aplomb du centre du coffret de protection. Unités : mm.
// Scène en coupe, comprimée pour rester lisible : compteur et disjoncteur de branchement (à gauche, contexte),
// coffret de protection IRVE (disjoncteur courbe C, différentiel 30 mA, parafoudre, déclencheur à émission de
// tension, module de délestage), câble d'alimentation qui descend le long du mur puis court dans un fourreau TPC
// enterré sous un grillage avertisseur, fourreau séparé pour la communication, borne murale en bloc (à droite,
// contexte), mise à la terre par conducteur, barrette, câblette et piquet. Le sol est représenté en coupe translucide.
// Profondeur de tranchée et longueur de piquet : valeurs usuelles, non tirées des sources lues.
// Toutes les pièces sont dessinées en position montée ; l'éclaté est fait par le visualiseur.
include <borne_murale.scad>

// ---------- cotes générales
RB_CW = 300; RB_CH = 450; RB_CD = 90;   // coffret : largeur, hauteur, profondeur
RB_CZ0 = 700;                            // bas du coffret
RB_RAIL_Z = 950;                         // axe du rail DIN
RB_DIN_DY = -15;                         // décalage du dos des modules (dos en Y = -25,5 : nez au ras du plastron)
RB_X_DEL = -81; RB_X_PAR = -45; RB_X_MX = -18; RB_X_DIFF = 27; RB_X_DISJ = 81;
RB_GL = [[-80, 9], [50, 12], [110, 9], [-120, 3]];   // presse-étoupes du dessous : x, alésage (branchement, alim, comm, tore)
RB_BORNE = [1150, 0, 600];              // position de la borne murale (origine du thème borne_murale)
RB_X_ALIM = RB_BORNE[0] + BM_ENT_AC;     // remontée du câble d'alimentation sous la borne
RB_X_COM  = RB_BORNE[0] + BM_ENT_M[1];   // remontée de la communication
RB_Y = -50;                              // plan des câbles (devant le mur)
RB_Z_ALIM = -420; RB_Z_COM = -330;       // profondeur des fourreaux (usuelle)
RB_Z_GRILLAGE = -190;
RB_CPT_X = -450;                         // compteur et disjoncteur de branchement
RB_PE_ENT = [105, -70];                  // entrée du conducteur de terre sous la borne (X, Y locaux)
RB_BARR = [1330, 0, 380];                // barrette de terre
RB_PIQ = [1380, -60, -100];              // tête du piquet de terre
RB_PIQ_L = 1000;

// ---------- trajets
// ytop : haut de la montée de départ ; y1top : haut de la montée d'arrivée
function rb_trajet(x0, x1, zf, ytop, yb=RB_Y, y1top=undef) = bm_join([
    [[x0, yb, ytop], [x0, yb, zf + 120]],
    bm_bez([x0, yb, zf + 120], [x0, yb, zf + 20], [x0 + 20, yb, zf], [x0 + 120, yb, zf], 10),
    [[x0 + 120, yb, zf], [x1 - 120, yb, zf]],
    bm_bez([x1 - 120, yb, zf], [x1 - 20, yb, zf], [x1, yb, zf + 20], [x1, yb, zf + 120], 10),
    [[x1, yb, zf + 120], [x1, yb, y1top == undef ? ytop : y1top]]]);
module rb_tube(P, r, ri, sides=28) difference() {      // tube creux suivant un trajet, prolongé pour couper net
    bm_poly([bm_mesh(P, r, sides)]);
    bm_poly([bm_mesh(concat([P[0] + [0, 0, 10]], P, [P[len(P)-1] + [0, 0, 10]]), ri, sides)]);
}

// ============================================================ 1. BORNE EN BLOC (contexte)
module rb_borne(k) translate(RB_BORNE) {
    if (k == 0) difference() { bm_fond(); translate([RB_PE_ENT[0], RB_PE_ENT[1], -1]) cylinder(r=6.2, h=6, $fn=24); }
    if (k == 1) bm_capot();
    if (k == 2) { bm_socle(); bm_socle_couvercle(); }
    if (k == 3) { bm_capot_fenetre(); bm_capot_voyant(); }
    if (k == 4) {
        bm_presse_etoupe(); bm_membranes(3.7);
        translate([RB_PE_ENT[0], RB_PE_ENT[1], 0]) difference() {                      // petit presse-étoupe du conducteur de terre
            union() { translate([0, 0, -6]) cylinder(r=8.5, h=6, $fn=6); translate([0, 0, -15]) cylinder(r=7, h=10, $fn=24); translate([0, 0, -eps]) cylinder(r=6.1, h=BM_T + 1, $fn=24);
                      translate([0, 0, BM_T]) cylinder(r=8, h=4, $fn=6); }
            translate([0, 0, -20]) cylinder(r=4.2, h=40, $fn=20);
        }
    }
}

// ============================================================ 2. CÂBLE D'ALIMENTATION (3G ou 5G) ET COLLIERS
RB_ALIM_PATH = bm_join([[[RB_GL[1][0], RB_Y, RB_CZ0 + 20]], rb_trajet(RB_GL[1][0], RB_X_ALIM, RB_Z_ALIM, RB_BORNE[2] + 30)]);
module rb_alim() bm_poly([bm_mesh(RB_ALIM_PATH, 10, 24)]);
module rb_colliers() for (p=[[RB_GL[1][0], 250], [RB_GL[1][0], 500], [RB_X_ALIM, 380]]) translate([p[0], RB_Y, p[1]]) {
    difference() { cylinder(r=13, h=14, center=true, $fn=28); cylinder(r=10.2, h=16, center=true, $fn=28); translate([0, 10, 0]) cube([30, 20, 16], center=true); }
    for (s=[-1, 1]) translate([s*18 - 5, 0, -7]) cube([10, -RB_Y, 14]);                    // pattes vissées au mur
}

// ============================================================ 3. FOURREAUX ET GRILLAGE AVERTISSEUR
module rb_fourreau_alim() rb_tube(rb_trajet(RB_GL[1][0], RB_X_ALIM, RB_Z_ALIM, 120), 31.5, 27);
module rb_fourreau_com() rb_tube(rb_trajet(RB_GL[2][0], RB_X_COM, RB_Z_COM, 120), 20, 16.5);
module rb_grillage() translate([230, RB_Y - 100, RB_Z_GRILLAGE]) linear_extrude(height=1.5) difference() {
    square([750, 200]);
    for (i=[0:24], j=[0:5]) translate([8 + 30*i, 12 + 30*j]) square([22, 22]);
}

// ============================================================ 4-8. COFFRET : MODULES SUR RAIL DIN
module rb_din(n, x) translate([0, RB_DIN_DY, 0]) bm_din(n, x, RB_RAIL_Z);
module rb_manette(x, w=10) translate([0, RB_DIN_DY, 0]) bm_din_manette(x, RB_RAIL_Z, w);
module rb_bouton(x) translate([0, RB_DIN_DY, 0]) bm_din_bouton(x, RB_RAIL_Z);
module rb_fenetre(x, w=26, h=16) translate([0, RB_DIN_DY, 0]) bm_din_fenetre(x, RB_RAIL_Z, w, h);
module rb_disj() rb_din(2, RB_X_DISJ);
module rb_disj_manette() rb_manette(RB_X_DISJ, 26);
module rb_diff() rb_din(4, RB_X_DIFF);
module rb_diff_manette() { rb_manette(RB_X_DIFF + 10, 40); rb_bouton(RB_X_DIFF - 24); }
module rb_mx() rb_din(1, RB_X_MX);
module rb_mx_manette() rb_manette(RB_X_MX, 8);
module rb_parafoudre() rb_din(2, RB_X_PAR);
// cartouches débrochables et voyant d'état
module rb_parafoudre_cartouches() for (s=[-1, 1]) translate([RB_X_PAR + s*9, RB_DIN_DY - 78 + 2, RB_RAIL_Z]) difference() {
    translate([0, -3, 0]) cube([16, 8, 40], center=true); translate([0, -7, 10]) cube([8, 2, 6], center=true); }
module rb_parafoudre_voyants() for (s=[-1, 1]) translate([RB_X_PAR + s*9, RB_DIN_DY - 78 - 1.8, RB_RAIL_Z + 10]) cube([7, 1.5, 5], center=true);
module rb_delestage() rb_din(2, RB_X_DEL);
module rb_delestage_voyants() for (k=[0:2]) translate([RB_X_DEL - 10 + 10*k, RB_DIN_DY - 78 + eps, RB_RAIL_Z + 12]) rotate([90, 0, 0]) cylinder(r=2, h=2, $fn=12);
// variante A : liaison TIC (2 fils) du compteur communicant au module
RB_TIC_PATH = bm_join([[[RB_CPT_X + 90, -45, 1200], [-140, -45, 1200]], bm_bez([-140, -45, 1200], [-90, -45, 1200], [-70, RB_Y, 1210], [-70, RB_Y, RB_CZ0 + RB_CH - 30], 10)]);
module rb_tic() bm_poly([bm_mesh(RB_TIC_PATH, 2.6, 10)]);
// variante B : capteur de courant à tore ouvrant sur le câble de branchement, et son cordon
RB_CT = [-260, RB_Y, 630];
module rb_tore() translate(RB_CT) rotate([0, 90, 0]) {
    difference() { cylinder(r=24, h=22, center=true, $fn=40); cylinder(r=12, h=24, center=true, $fn=28); translate([0, 0, 0]) cube([60, 1.2, 30], center=true); }
    translate([-27, 0, 0]) cube([10, 14, 18], center=true);                      // charnière / verrou
}
RB_CT_LEAD = bm_join([bm_bez([RB_CT[0], RB_Y, RB_CT[2] + 28], [RB_CT[0], RB_Y, 700], [RB_GL[3][0], RB_Y, 630], [RB_GL[3][0], RB_Y, RB_CZ0 - 26], 12),
    [[RB_GL[3][0], RB_Y, RB_CZ0 - 26], [RB_GL[3][0], RB_Y, RB_CZ0 + 20]]]);
module rb_tore_cordon() bm_poly([bm_mesh(RB_CT_LEAD, 2.2, 8)]);

// ============================================================ 9. CÂBLE DE COMMUNICATION ET LIAISON DU DÉCLENCHEUR
// les deux câbles passent côte à côte dans le presse-étoupe du coffret et le fourreau, puis chacun dans sa membrane
function rb_com_path(dy, k) = let(xm = RB_BORNE[0] + BM_ENT_M[k], zb = RB_BORNE[2]) bm_join([
    [[RB_GL[2][0], RB_Y + dy, RB_CZ0 + 20]], rb_trajet(RB_GL[2][0], RB_X_COM, RB_Z_COM, RB_CZ0 - 30, RB_Y + dy, 180),
    bm_bez([RB_X_COM, RB_Y + dy, 180], [RB_X_COM, RB_Y + dy, 300], [xm, RB_Y, 340], [xm, RB_Y, 460], 12),
    [[xm, RB_Y, 460], [xm, RB_Y, zb + 25]]]);
module rb_com() bm_poly([bm_mesh(rb_com_path(-4.2, 1), 3.5, 12)]);
module rb_liaison_mx() bm_poly([bm_mesh(rb_com_path(4.2, 0), 3.5, 12)]);

// ============================================================ 10. TERRE : conducteur, barrette, câblette, piquet
RB_PE_PATH = let(x = RB_BORNE[0] + RB_PE_ENT[0], y = RB_PE_ENT[1], xb = RB_BARR[0] - 40, zb = RB_BARR[2]) bm_join([
    [[x, y, RB_BORNE[2] + 32], [x, y, RB_BORNE[2] - 18]],
    bm_bez([x, y, RB_BORNE[2] - 18], [x, y, 490], [xb, -26, 480], [xb, -26, zb + 25], 12),
    [[xb, -26, zb + 25], [xb, -26, zb + 2]]]);
module rb_pe() bm_poly([bm_mesh(RB_PE_PATH, 4, 10)]);
module rb_barrette() translate(RB_BARR) {
    translate([0, -10, 0]) cube([120, 20, 44], center=true);                    // socle isolant
}
module rb_barrette_cuivre() translate(RB_BARR) difference() {
    union() {
        for (s=[-1, 1]) translate([s*40, -26, 0]) cube([28, 12, 22], center=true);  // bornes
        translate([0, -34, 0]) cube([76, 4 + eps, 12], center=true);                // barrette de coupure (démontable pour la mesure)
    }
    translate([-40, -26, 1]) cylinder(r=4.2, h=20, $fn=20);                          // entrée du conducteur de la borne
    translate([40, -26, -20]) cylinder(r=3.7, h=19, $fn=20);                         // entrée de la câblette
    for (s=[-1, 1], d=[-9.5, 9.5]) translate([s*40 + d, -26, 2]) cylinder(r=2.1, h=12, $fn=16);
    for (s=[-1, 1]) translate([s*31, -24, 0]) rotate([90, 0, 0]) cylinder(r=2.1, h=14, $fn=16);
}
module rb_barrette_vis() translate(RB_BARR) {
    for (s=[-1, 1], d=[-9.5, 9.5]) translate([s*40 + d, -26, 11]) bm_vis(4, 8);
    for (s=[-1, 1]) translate([s*31, -36, 0]) rotate([90, 0, 0]) bm_vis(4, 10);
}
RB_CABLETTE_PATH = let(x0 = RB_BARR[0] + 40, x1 = RB_PIQ[0] - 19, y1 = RB_PIQ[1], z1 = RB_PIQ[2]) bm_join([
    [[x0, -26, RB_BARR[2] - 2], [x0, -26, 60]],
    bm_bez([x0, -26, 60], [x0, -26, 0], [x1, y1, -10], [x1, y1, z1 + 30], 12),
    [[x1, y1, z1 + 30], [x1, y1, z1 - 48]]]);                                        // traverse l'oreille du collier
module rb_cablette() bm_poly([bm_mesh(RB_CABLETTE_PATH, 3.5, 10)]);
module rb_piquet() translate(RB_PIQ) {
    translate([0, 0, -RB_PIQ_L + 40]) cylinder(r=8, h=RB_PIQ_L - 40, $fn=24);
    translate([0, 0, -RB_PIQ_L]) cylinder(r1=1, r2=8, h=40 + eps, $fn=24);    // pointe
    translate([0, 0, -eps]) cylinder(r=10, h=6, $fn=24);                        // tête de frappe
}
module rb_collier_piquet() translate(RB_PIQ + [0, 0, -35]) {
    difference() {
        union() { cylinder(r=16, h=22, $fn=28); hull() { translate([-19, 0, 0]) cylinder(r=8, h=22, $fn=24); translate([-8, 0, 0]) cylinder(r=8, h=22, $fn=24); } }
        translate([0, 0, -1]) cylinder(r=8.1, h=24, $fn=24);
        translate([-19, 0, -1]) cylinder(r=3.7, h=24, $fn=20);                        // passage de la câblette
    }
    translate([0, -14, 11]) rotate([90, 0, 0]) cylinder(r=5, h=12, $fn=6);
}

// ============================================================ 11. CONTEXTE : COMPTEUR ET DISJONCTEUR DE BRANCHEMENT, CÂBLE DE BRANCHEMENT
module rb_panneau() translate([RB_CPT_X, -9, 1080]) cube([260, 18, 520], center=true);
module rb_compteur() translate([RB_CPT_X, -18, 1180]) {
    translate([0, -38, 0]) rbox([180, 76, 240], 10);
}
module rb_compteur_ecran() translate([RB_CPT_X, -18 - 76 - eps, 1230]) rotate([90, 0, 0]) linear_extrude(height=1) square([90, 34], center=true);
module rb_disj_branchement() translate([RB_CPT_X, -18, 945]) {
    translate([0, -34, 0]) rbox([110, 68, 130], 6);
}
module rb_disj_branchement_manette() translate([RB_CPT_X - 20, -18 - 68 - 10, 955]) cube([30, 20, 24], center=true);
RB_BR_PATH = bm_join([[[RB_CPT_X, RB_Y, 880], [RB_CPT_X, RB_Y, 720]],
    bm_bez([RB_CPT_X, RB_Y, 720], [RB_CPT_X, RB_Y, 640], [RB_CPT_X + 30, RB_Y, 630], [RB_CPT_X + 100, RB_Y, 630], 10),
    [[RB_CPT_X + 100, RB_Y, 630], [-160, RB_Y, 630]],
    bm_bez([-160, RB_Y, 630], [-110, RB_Y, 630], [RB_GL[0][0], RB_Y, 635], [RB_GL[0][0], RB_Y, RB_CZ0 - 27], 10),
    [[RB_GL[0][0], RB_Y, RB_CZ0 - 27], [RB_GL[0][0], RB_Y, RB_CZ0 + 20]]]);
module rb_branchement() bm_poly([bm_mesh(RB_BR_PATH, 9, 20)]);

// ============================================================ 12. COFFRET DE PROTECTION IRVE ET PLASTRON
module rb_coffret() {
    difference() {
        translate([0, -RB_CD, RB_CZ0]) rotate([-90, 0, 0]) mirror([0, 0, 0]) translate([0, -RB_CH/2, 0]) linear_extrude(height=RB_CD) rrect(RB_CW, RB_CH, 12);
        translate([0, -RB_CD - 1, RB_CZ0]) rotate([-90, 0, 0]) translate([0, -RB_CH/2, 0]) linear_extrude(height=RB_CD - 2.5 + 1) rrect(RB_CW - 5, RB_CH - 5, 10);
        for (g=RB_GL) translate([g[0], RB_Y, RB_CZ0 - 1]) cylinder(r=g[1] + 0.6, h=5, $fn=24);
        translate([-70, RB_Y, RB_CZ0 + RB_CH - 4]) cylinder(r=3.2, h=6, $fn=16);
    }
    for (x=[-110, 110]) translate([x, -9, RB_RAIL_Z]) cube([14, 18 - eps, 30], center=true);                         // supports de rail
    translate([0, -18, RB_RAIL_Z]) bm_rail(260);
    for (x=[-RB_CW/2 + 14, RB_CW/2 - 14], z=[RB_CZ0 + 14, RB_CZ0 + RB_CH - 14]) translate([x, -RB_CD/2, z]) difference() { cube([10, RB_CD - eps, 10], center=true); translate([0, -RB_CD/2 + 14, 0]) rotate([90, 0, 0]) cylinder(r=2.35, h=20, $fn=16); }   // bossages du plastron
}
module rb_presse_etoupes() for (g=RB_GL) translate([g[0], RB_Y, RB_CZ0]) difference() {
    union() { translate([0, 0, -10]) cylinder(r=g[1] + 6, h=10, $fn=6); translate([0, 0, -24]) cylinder(r=g[1] + 3, h=14, $fn=28); translate([0, 0, 2.5]) cylinder(r=g[1] + 5, h=5, $fn=6); }
    translate([0, 0, -30]) cylinder(r=g[1] + 0.4, h=40, $fn=24);
}
module rb_plastron() difference() {
    translate([0, -RB_CD, 0]) bm_xz(0, 3) translate([0, RB_CZ0 + RB_CH/2]) rrect(RB_CW - 6, RB_CH - 6, 10);
    bm_xz(-RB_CD + 2, 6) translate([0, RB_RAIL_Z]) rrect(204, 47, 3);
    for (x=[-RB_CW/2 + 14, RB_CW/2 - 14], z=[RB_CZ0 + 14, RB_CZ0 + RB_CH - 14]) translate([x, -RB_CD, z]) rotate([90, 0, 0]) cylinder(r=2.8, h=10, center=true, $fn=14);
}
module rb_plastron_vis() for (x=[-RB_CW/2 + 14, RB_CW/2 - 14], z=[RB_CZ0 + 14, RB_CZ0 + RB_CH - 14]) translate([x, -RB_CD - 3, z]) rotate([90, 0, 0]) bm_vis(4.5, 12);
module rb_plastron_etiquette() translate([0, -RB_CD - 3 - eps, RB_RAIL_Z + 60]) rotate([90, 0, 0]) linear_extrude(height=0.8) square([200, 22], center=true);

// ============================================================ 13. CONTEXTE : MUR ET SOL (coupe)
module rb_mur() translate([-800, 0, 0]) cube([2550, 100, 1400]);
module rb_sol() translate([-100, -400, -1150]) cube([1850, 500, 1150]);
