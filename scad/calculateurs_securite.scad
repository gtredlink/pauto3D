// Thème CALCULATEURS ET ORGANES DE SÉCURITÉ PASSIVE — vue d'implantation : calculateur d'airbag sur le tunnel, capteurs de
// choc avant et latéraux, airbags conducteur, passager, latéraux (siège) et rideaux (toit), ceintures à enrouleur
// prétensionneur, boucles à prétensionneur, faisceau jaune. L'ABS/ESP est dans « Commande de frein », la direction
// assistée électrique dans « Direction ».
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut, origine au sol à l'aplomb de
// l'essieu avant. Conduite à gauche. Les organes pairs sont dessinés à gauche (y > 0) ; sc_cote(-1) les reporte à droite.
// Unités : mm. Géométrie représentative des familles, sans référence de produit.
include <electronique_commun.scad>

module sc_cote(s) { if (s > 0) children(); else mirror([0, 1, 0]) children(); }
SC_SOL = 160;                                  // dessus du plancher
SC_TUN = 262;                                  // dessus du tunnel
module sc_fil(pts, r=3.5, coude=25) el_cable(pts, r, coude, 10);

// ============================================================ 1. CALCULATEUR D'AIRBAG (sur le tunnel, flèche vers l'avant)
SC_A = [-900, 0, SC_TUN];
SC_A_F = [for (x=[-40, 40], y=[-62, 62]) [x, y]];   // oreilles
SC_A_V = [for (x=[-52, 52], y=[-42, 42]) [x, y]];
SC_C_A = [for (s=[-1, 1]) [SC_A + [-62, s*25, 17], 44, 20, 10, 2, 0.9]];          // connecteurs vers l'arrière
module sc_ar(p) translate(p) rotate([0, 0, 180]) children();                       // connecteur ouvert vers -X
module sc_calc_boitier() translate(SC_A) {
    difference() {
        linear_extrude(height=30) rrect(120, 100, 6);
        translate([0, 0, 3]) linear_extrude(height=40) rrect(114, 94, 4);
        translate([-70, -47.2, 6.8]) cube([13.5, 94.4, 40]);
    }
    for (p=SC_A_V) translate([p[0], p[1], 2]) difference() { cylinder(r=4.5, h=28, $fn=24); translate([0, 0, 12]) cylinder(r=1.55, h=20, $fn=16); }
    for (p=[[40, 20], [40, -20], [-20, 38], [-20, -38]]) translate([p[0], p[1], 2]) cylinder(r=3, h=6, $fn=20);
    for (p=SC_A_F) linear_extrude(height=5) difference() {
        hull() { translate(p) circle(9.5, $fn=28); translate([p[0], p[1]*0.72]) square([24, 8], center=true); }
        translate(p) circle(d=6.6, $fn=20);
    }
}
module sc_calc_carte() translate(SC_A + [0, 0, 8]) difference() { translate([1, 0, 0]) el_carte(108, 90); for (p=SC_A_V) translate([p[0], p[1], -1]) cylinder(r=6.5, h=5, $fn=24); }
module sc_calc_embases() {
    for (c=SC_C_A) sc_ar(c[0]) el_embase(c[1], c[2], c[3], c[4], fond=4, broche=c[5]);
    translate(SC_A) { translate([-60, -3.2, 7]) cube([3, 6.4, 20]); translate([-58.1, -36, 9.6]) cube([12, 72, 15]); }
}
module sc_calc_composants() translate(SC_A + [0, 0, 8]) {
    el_circuit([6, 6], 22, 22);  el_circuit([34, -14], 14, 14, 2.6);  el_circuit([8, -24], 10, 12);
    for (y=[-24:12:24]) el_circuit([-34, y], 8, 8);
}
module sc_calc_argent() translate(SC_A + [0, 0, 8]) for (y=[24, 37]) translate([24, y, 7.5]) rotate([0, 90, 0]) translate([0, 0, -12]) rcyl(5.8, 24, 1, 24);   // condensateurs de réserve d'énergie
module sc_calc_couvercle() translate(SC_A) difference() {
    union() {
        translate([0, 0, 30]) linear_extrude(height=2.5) rrect(120, 100, 6);
        translate([-60, -47, 27.3]) cube([3, 94, 3]);
        translate([0, 0, 32.5 - eps]) linear_extrude(height=1) polygon([[-28, -5], [10, -5], [10, -13], [34, 0], [10, 13], [10, 5], [-28, 5]]);   // flèche de sens de montage
    }
    for (p=SC_A_V) translate([p[0], p[1], 20]) cylinder(d=3.5, h=20, $fn=16);
}
module sc_calc_vis_couvercle() translate(SC_A) for (p=SC_A_V) translate([p[0], p[1], 32.5]) el_vis_tete(3, 14);
module sc_calc_vis() translate(SC_A) for (p=SC_A_F) translate([p[0], p[1], 5]) el_vis(6, 18, 10);
module sc_calc_fiches() for (c=SC_C_A) sc_ar(c[0]) el_fiche(c[1], c[2], c[3], c[4], broche=c[5]);

// ============================================================ 2. CAPTEURS DE CHOC
SC_CF = [545, 420, 482];                       // capteur frontal : dessus du longeron, connecteur vers l'arrière
SC_CL = [-1695, 660, 235];                     // capteur latéral : face intérieure du pied milieu, connecteur vers l'avant
module sc_capteur_corps() {                    // semelle à z = 0, connecteur vers +X
    difference() {
        union() { hull() { translate([-2, 0, 0]) linear_extrude(height=20) rrect(36, 34, 5); translate([-2, 0, 0]) linear_extrude(height=24) rrect(28, 26, 5); }
                  linear_extrude(height=6) hull() { translate([-32, 0]) circle(11, $fn=32); square([20, 30], center=true); } }
        translate([-32, 0, -1]) cylinder(d=6.6, h=20, $fn=20);
        translate([12, 0, 12]) el_x(8) rrect(22.1, 16.1, 2.5);
        translate([-32, 0, 6]) cylinder(r=9, h=30, $fn=28);
    }
}
module sc_capteur_embase() translate([16, 0, 12]) el_embase(22, 16, 2, 1, fond=3.9, broche=1.2);
module sc_capteur_fiche()  translate([16, 0, 12]) el_fiche(22, 16, 2, 1, broche=1.2);
module sc_capteur_vis()    translate([-32, 0, 6]) el_vis(6, 18, 10);
module sc_pose_frontal() translate(SC_CF) rotate([0, 0, 180]) children();
module sc_pose_lateral() translate(SC_CL) rotate([90, 0, 0]) children();          // +Z local -> -Y (vers l'habitacle)

// ============================================================ 3. AIRBAG CONDUCTEUR (dans le moyeu du volant)
SC_VOL = [-1250, 370, 950];  SC_VA = 25;
SC_VD = [cos(SC_VA), 0, -sin(SC_VA)];
module sc_vol() translate(SC_VOL) rotate([0, 90 + SC_VA, 0]) children();          // +Z local vers l'avant le long de la colonne
SC_AC_G = [for (a=[45:90:315]) a];
module sc_ac_couvercle() sc_vol() difference() {
    union() { translate([0, 0, -44]) rcyl(94, 42, 14, 72); }
    translate([0, 0, -40]) rcyl(90, 60, 11, 72);
    translate([0, 0, -41.2]) for (r=[0, 90]) rotate(r) cube([110, 1.2, 1.6], center=true);   // lignes de déchirure, côté intérieur
}
module sc_ac_coussin() sc_vol() difference() {
    translate([0, 0, -37]) rcyl(84, 30, 9, 56);
    translate([0, 0, -17]) cylinder(r=37, h=20, $fn=48);
    for (k=[0:3]) translate([0, 0, -37]) rotate_extrude($fn=56) translate([24 + k*15, 0]) circle(1.6, $fn=8);   // plis
}
module sc_ac_platine() sc_vol() {
    difference() { translate([0, 0, -6.5]) cylinder(r=88, h=3, $fn=72); translate([0, 0, -10]) cylinder(r=36, h=10, $fn=48);
                   for (a=[0:90:270]) rotate(a) translate([43, 0, -10]) cylinder(d=5.2, h=10, $fn=16); }
    for (a=SC_AC_G) rotate(a) translate([78, 0, -4 + 0.4]) { cylinder(r=3.4, h=16, $fn=20); translate([0, 0, 15.9]) cylinder(r1=5.4, r2=3, h=4, $fn=20); }   // pions d'encliquetage dans le moyeu
}
module sc_ac_generateur() sc_vol() {
    translate([0, 0, -16]) rcyl(35, 34, 4, 56);
    difference() { translate([0, 0, -3.4]) cylinder(r=49, h=2.5, $fn=56); for (a=[0:90:270]) rotate(a) translate([43, 0, -10]) cylinder(d=5.2, h=20, $fn=16); }
    for (a=[0:20:340]) rotate(a) translate([34.6, 0, -11]) rotate([0, 90, 0]) cylinder(r=2, h=1, $fn=10);                 // orifices repérés
}
module sc_ac_vis() sc_vol() for (a=[0:90:270]) rotate(a) translate([43, 0, -0.9]) el_vis_tete(5, 5.8);      // écrous de bride
SC_C_AC = [[0, 0, 22], 20, 14];
module sc_ac_embase() sc_vol() translate(SC_C_AC[0]) el_debout() el_embase(20, 14, 2, 1, fond=4, broche=1.2);
module sc_ac_fiche()  sc_vol() { translate(SC_C_AC[0]) el_debout() el_fiche(20, 14, 2, 1, broche=1.2, corps=12);
                                 translate([0, 0, SC_C_AC[0][2] + el_fiche_bout(12) - eps]) cylinder(r=3.2, h=11.1, $fn=16); }   // cordon jusqu'au contacteur tournant
module sc_volant() sc_vol() {
    rotate_extrude($fn=72) translate([185, 0]) circle(14, $fn=20);
    difference() {
        union() { cylinder(r=96, h=60, $fn=72); for (a=[90, 180, 270]) rotate(a) translate([0, -16, 8]) cube([180, 32, 16]); }
        translate([0, 0, -1]) cylinder(r=91, h=58, $fn=72);
        translate([0, 0, 40]) cylinder(r=30, h=40, $fn=40);
    }
    for (a=SC_AC_G) rotate(a) difference() { translate([68, -12, 8]) cube([25, 24, 3]); translate([78, 0, 0]) cylinder(r=3.9, h=30, $fn=20); }   // pattes d'encliquetage
}
module sc_contacteur_tournant() sc_vol() translate([0, 0, 65.5]) difference() { cylinder(r=52, h=20, $fn=56); translate([0, 0, 4]) cylinder(r=23, h=20, $fn=40); }
module sc_colonne() sc_vol() translate([0, 0, 70]) { cylinder(r=22, h=748, $fn=32); }

// ============================================================ 4. AIRBAG PASSAGER (dans la planche de bord, sur la traverse)
SC_P = [-860, -370, 800];                      // dessous du caisson
SC_TRZ = 768;                                  // axe de la traverse de planche (rayon 22), même x que le caisson
module sc_ap_caisson() translate(SC_P) {
    difference() {
        linear_extrude(height=100) rrect(130, 300, 8);
        translate([0, 0, 2]) linear_extrude(height=120) rrect(126, 296, 7);
        translate([0, -140, 38]) rotate([90, 0, 0]) cylinder(r=20, h=20, $fn=40);       // passage du connecteur
    }
    for (x=[-1, 1], y=[-100, 100]) translate([x*76, y, 0]) linear_extrude(height=3) difference() { translate([-x*4, 0]) square([28, 32], center=true); circle(d=6.6, $fn=20); }
    for (y=[-90, 90]) translate([0, y, 2 - eps]) difference() { translate([-34, -2, 0]) cube([68, 4, 34]); translate([0, -4, 36]) rotate([-90, 0, 0]) cylinder(r=28.2, h=10, $fn=48); }   // berceaux
}
module sc_ap_generateur() translate(SC_P + [0, 0, 38]) rotate([90, 0, 0]) {
    translate([0, 0, -120]) rcyl(28, 240, 5, 48);
    translate([0, 0, 120 - eps]) cylinder(r=16, h=26, $fn=40);
    for (k=[-4:4], a=[60, 90, 120]) rotate(a) translate([27.5, 0, k*18]) rotate([0, 90, 0]) cylinder(r=3, h=1.2, $fn=10);
}
SC_C_AP = SC_P + [0, -150, 38];
module sc_mY(p) translate(p) rotate([0, 0, -90]) children();                       // connecteur ouvert vers -Y
module sc_ap_embase() sc_mY(SC_C_AP) el_embase(22, 14, 2, 1, fond=4, broche=1.2);
module sc_ap_fiche()  sc_mY(SC_C_AP) el_fiche(22, 14, 2, 1, broche=1.2);
module sc_ap_coussin() translate(SC_P) for (k=[-2:2]) hull() for (z=[73, 92], y=[-136, 136]) translate([k*21, y, z]) sphere(6.5 + (z == 92 ? 4.5 : 0), $fn=14);   // plis
module sc_ap_volet() translate(SC_P + [0, 0, 105]) { difference() { linear_extrude(height=4) rrect(146, 316, 10); translate([0, 0, -1]) linear_extrude(height=2.6) { square([1.4, 270], center=true); for (s=[-1, 1]) translate([0, s*135]) square([110, 1.4], center=true); } }
    for (x=[-1, 1], y=[-110, 0, 110]) translate([x*67.2 - 1, y - 8, -12]) cube([2, 16, 12 + eps]); }
module sc_ap_vis() translate(SC_P) for (x=[-76, 76], y=[-100, 100]) translate([x, y, 3]) el_vis(6, 16, 10);

// ============================================================ 5. AIRBAG LATÉRAL DE SIÈGE
SC_SY = 370;  SC_DA = 18;                      // axe du siège, inclinaison du dossier
module sc_dossier() translate([-1950, SC_SY, 410]) rotate([0, -SC_DA, 0]) children();   // +Z local le long du dossier
SC_AL = [0, 244, 340];                         // centre du module, face intérieure contre le flanc d'armature
module sc_al() sc_dossier() translate(SC_AL) children();
module sc_al_boitier() sc_al() {
    difference() { rotate([-90, 0, 0]) linear_extrude(height=34) rrect(64, 290, 8); translate([0, 2.5, 0]) rotate([-90, 0, 0]) linear_extrude(height=40) rrect(59, 285, 6);
                   translate([-12, 14, -150]) cylinder(r=12, h=20, $fn=32); }
    for (z=[-90, 90]) translate([14, 0, z]) rotate([90, 0, 0]) { translate([0, 0, -2]) cylinder(d=6, h=20, $fn=20); translate([0, 0, 10.1]) hex(10, 6); }   // goujons et écrous
}
module sc_al_generateur() sc_al() translate([-12, 14, 0]) { translate([0, 0, -118]) rcyl(11, 200, 2, 32); translate([0, 0, -141.9]) cylinder(r=7, h=26, $fn=24); }
SC_C_AL = SC_AL + [-12, 14, -146];
module sc_bas(p) translate(p) rotate([0, 90, 0]) children();                        // connecteur ouvert vers -Z
module sc_al_embase() sc_dossier() sc_bas(SC_C_AL) el_embase(18, 14, 2, 1, fond=4, broche=1.2);
module sc_al_fiche()  sc_dossier() sc_bas(SC_C_AL) el_fiche(18, 14, 2, 1, broche=1.2);
module sc_al_coussin() sc_al() { for (k=[0:2]) hull() for (z=[-128, 128]) translate([9 + k*8, 18, z]) scale([0.8, 2.6, 1]) sphere(5, $fn=14); }
module sc_al_couvercle() sc_al() translate([0, 34, 0]) rotate([-90, 0, 0]) { difference() { hull() { linear_extrude(height=2) rrect(70, 296, 9); linear_extrude(height=6) rrect(56, 280, 9); } translate([0, 0, -1]) linear_extrude(height=4) rrect(54, 278, 8); } }

// ============================================================ 6. AIRBAG RIDEAU (sous le brancard de toit)
SC_RX = [-1180, -2260];  SC_RY = 535;  SC_RZ = 1316;  SC_BY = 556;
SC_RT = [for (k=[0:4]) -1230 - k*240];
module sc_ri_coussin() {
    el_balaye([for (i=[0:60]) [SC_RX[0] + (SC_RX[1] - SC_RX[0])*i/60, SC_RY, SC_RZ]], [for (i=[0:60]) i % 2 == 0 ? 17 : 15.5], 16);
}
module sc_ri_pattes() for (x=SC_RT) difference() {
    union() { translate([x - 14, SC_BY - 2.2, SC_RZ]) cube([28, 2, 44]);
              translate([x - 10, 0, 0]) rotate([90, 0, 90]) linear_extrude(height=20) translate([SC_RY, SC_RZ]) difference() { circle(19, $fn=36); circle(17.1, $fn=36); } }
    translate([x, SC_BY - 10, SC_RZ + 32]) rotate([-90, 0, 0]) cylinder(d=6.6, h=20, $fn=20);
    translate([x - 20, SC_RY, SC_RZ]) rotate([0, 90, 0]) cylinder(r=17.05, h=40, $fn=36);
}
module sc_ri_vis() for (x=SC_RT) translate([x, SC_BY - 2.2, SC_RZ + 32]) rotate([90, 0, 0]) el_vis(6, 16, 10);
module sc_ri_generateur() translate([SC_RX[1], SC_RY, SC_RZ]) rotate([0, -90, 0]) {
    cylinder(r1=14.5, r2=9, h=24, $fn=32); translate([0, 0, 22]) rcyl(16, 190, 3, 36); translate([0, 0, 211]) cylinder(r=9, h=18, $fn=28);
}
SC_C_RI = [SC_RX[1] - 233, SC_RY, SC_RZ];
module sc_ri_embase() sc_ar(SC_C_RI) el_embase(18, 14, 2, 1, fond=4, broche=1.2);
module sc_ri_fiche()  sc_ar(SC_C_RI) el_fiche(18, 14, 2, 1, broche=1.2);

// ============================================================ 7. CEINTURE À ENROULEUR PRÉTENSIONNEUR
SC_E = [-1700, 630, 450];                      // axe de bobine (selon X)
function sc_pm_y(z) = z < 700 ? 660 : 660 - 100*(z - 700)/640;                       // face intérieure du pied milieu
SC_REN = [-1700, sc_pm_y(1130) - 15, 1130];    // renvoi d'angle
module sc_enrouleur() translate(SC_E) {
    translate([-34, 27, -50]) cube([68, 3, 88]);                                            // fond de cage
    for (x=[-34, 31]) difference() { hull() { translate([x, 27, -38]) cube([3, 3, 76]); translate([x, 0, 0]) rotate([0, 90, 0]) cylinder(r=27, h=3, $fn=40); } translate([x - 1, 0, 0]) rotate([0, 90, 0]) cylinder(r=9, h=5, $fn=24); }
    translate([-36, 0, 0]) rotate([0, 90, 0]) cylinder(r=8.6, h=70, $fn=24);                // axe
    translate([-48, 0, 0]) rotate([0, 90, 0]) rcyl(25, 14 - 0.2, 3, 40);                    // ressort de rappel sous capot
    difference() { translate([-14, 27, -88]) cube([28, 3, 40]); translate([0, 20, -74]) rotate([-90, 0, 0]) cylinder(d=10.6, h=20, $fn=28); }   // patte de fixation
}
module sc_enrouleur_pyro() translate(SC_E) {                                                 // prétensionneur pyrotechnique
    translate([34.2, 0, 0]) rotate([0, 90, 0]) rcyl(26, 18, 3, 40);
    el_cable([[43, 14, 0], [43, 18, 34], [43, -4, 44], [43, -30, 30], [43, -33, -6], [43, -20, -40], [43, -8, -52]], 7, 18, 16);
    translate([43, -8, -66]) cylinder(r=9, h=18, $fn=28);
}
SC_C_E = SC_E + [43, -8, -70];
module sc_enrouleur_embase() sc_bas(SC_C_E) el_embase(18, 14, 2, 1, fond=4, broche=1.2);
module sc_enrouleur_fiche()  sc_bas(SC_C_E) el_fiche(18, 14, 2, 1, broche=1.2);
module sc_enrouleur_vis() translate(SC_E + [0, 27, -74]) rotate([90, 0, 0]) el_vis(10, 22, 16);
module sc_bande(a, b, w=46, e=1.6) hull() { translate(a) cube([w, e, e], center=true); translate(b) cube([w, e, e], center=true); }
SC_ANC = [-1700, 585, SC_SOL];                 // ancrage inférieur au plancher
module sc_sangle() {
    translate(SC_E - [23, 0, 0]) rotate([0, 90, 0]) difference() { cylinder(r=21, h=46, $fn=48); translate([0, 0, -1]) cylinder(r=8.7, h=50, $fn=24); }   // sangle enroulée
    sc_bande(SC_E + [0, -20, 4], SC_REN + [0, 5.2, -14]);
    sc_bande(SC_REN + [0, 5.2, -14], SC_REN + [0, 5.2, -6]);
    sc_bande(SC_REN + [0, 5.2, -6], SC_REN + [0, -5.2, -6]);
    sc_bande(SC_REN + [0, -5.2, -6], SC_REN + [0, -5.2, -14]);
    sc_bande(SC_REN + [0, -5.2, -14], SC_ANC + [0, -2.7, 56]);
    sc_bande(SC_ANC + [0, -2.7, 56], SC_ANC + [0, -2.7, 40]);
    sc_bande(SC_ANC + [0, -2.7, 40], SC_ANC + [0, 3, 40]);
}
module sc_renvoi() {
    translate(SC_REN) difference() {
        union() { translate([0, 3.5, 2]) rotate([90, 0, 0]) linear_extrude(height=7, center=false) difference() { hull() { translate([0, 34]) circle(17, $fn=36); translate([-24, -12]) circle(9, $fn=24); translate([24, -12]) circle(9, $fn=24); } hull() for (s=[-1, 1]) translate([s*21, -6]) circle(5.2, $fn=20); } }
        translate([0, -10, 36]) rotate([-90, 0, 0]) cylinder(d=10.6, h=30, $fn=28);
    }
    translate(SC_REN + [0, -3.5, 36]) rotate([90, 0, 0]) el_vis(10, 34, 16);
}
module sc_ancrage() {
    translate(SC_ANC) { difference() { translate([-16, -46, 0]) cube([32, 47, 3]); translate([0, -30, -1]) cylinder(d=10.6, h=8, $fn=28); }
        difference() { translate([-30, -1.4, 0]) cube([60, 3, 52]); translate([-24, -5, 36]) cube([48, 10, 8]); }
        translate([0, -30, 3]) el_vis(10, 20, 16); }
}
SC_LANG_Z = 640;
module sc_languette() { y = SC_ANC[1] - 2.7 + (SC_REN[1] - 5.2 - SC_ANC[1] + 2.7)*(SC_LANG_Z - SC_ANC[2] - 56)/(SC_REN[2] - 14 - SC_ANC[2] - 56);
    translate([SC_E[0], y, SC_LANG_Z]) difference() { union() { rbox([64, 11, 30], 4, 8); translate([0, -4, -34]) difference() { cube([24, 2.6, 44], center=true); translate([0, 0, -8]) cube([11, 6, 9], center=true); } } cube([49, 4, 60], center=true); } }

// ============================================================ 8. BOUCLE À PRÉTENSIONNEUR (côté tunnel du siège)
SC_B = [-1850, 100, 320];
module sc_boucle() translate(SC_B) {
    translate([0, 0, 150]) difference() { rbox([48, 26, 78], 6, 8); translate([0, 0, 36]) cube([28, 5, 30], center=true); translate([0, -8, 37.5]) cube([34.4, 7.4, 8.4], center=true); }
    translate([0, 0, 64.5]) cube([16, 6, 101.2], center=true);                                  // tige souple gainée
}
module sc_boucle_bouton() translate(SC_B + [0, 0, 150]) translate([0, -8, 37.5]) rbox([34, 7, 8], 2, 8);
module sc_boucle_pyro() translate(SC_B) {
    translate([-30, 0, 0]) rotate([0, 90, 0]) rcyl(14, 120, 3, 32);
    translate([90 - eps, 0, 0]) rotate([0, 90, 0]) cylinder(r=9, h=8, $fn=28);
    difference() { translate([-60, 14 - 3, -14]) cube([44, 3, 28]); translate([-46, 0, 0]) rotate([-90, 0, 0]) cylinder(d=10.6, h=30, $fn=28); }
}
module sc_boucle_vis() translate(SC_B + [-46, 11, 0]) rotate([90, 0, 0]) el_vis(10, 22, 16);
SC_C_B = SC_B + [102, 0, 0];
module sc_boucle_embase() translate(SC_C_B) el_embase(18, 14, 2, 1, fond=4.1, broche=1.2);
module sc_boucle_fiche()  translate(SC_C_B) el_fiche(18, 14, 2, 1, broche=1.2);

// ============================================================ 9. FAISCEAU JAUNE (une moitié ; l'autre est symétrique)
SC_FX = el_fiche_bout();
SC_SY2 = 630;  SC_FZ = SC_SOL + 6;             // gaine de plancher, le long du bas de caisse
module sc_faisceau_tronc() {
    p = SC_C_A[1][0] + [-SC_FX, 0, 0];
    el_gaine([p, p + [-30, 0, 0], [-1050, 60, SC_TUN + 8], [-1050, 94, SC_TUN + 6], [-1050, 108, SC_TUN - 30], [-1050, 150, SC_FZ], [-1050, SC_SY2, SC_FZ], [-2475, SC_SY2, SC_FZ], [-2475, 640, 400]], 6, 22, 10, 10);
}
module sc_faisceau_branches() {
    // capteur frontal : le long du tunnel, à travers le tablier, puis sur le longeron
    sc_fil([[-1050, 150, SC_FZ], [-980, 158, SC_FZ], [-560, 158, SC_FZ + 2], [-530, 170, 300], [-490, 170, 300], [-470, 250, 420], [-440, 330, 502], [-380, 420, 502], [-320, 420, 487], [460, 420, 490], SC_CF + [-16 - SC_FX, 0, 12]]);
    sc_fil([[-1560, SC_SY2, SC_FZ], [-1575, SC_SY2, SC_FZ + 20], [-1590, 648, SC_CL[2]], SC_CL + [16 + SC_FX, -12, 0]], 3.5, 14);
    sc_fil([[-1580, SC_SY2, SC_FZ], [-1605, 622, SC_FZ + 20], [-1612, 618, 290], SC_C_E - [0, 0, SC_FX + 18], SC_C_E - [0, 0, SC_FX]], 3.5, 14);
    sc_fil([[-2475, 640, 396], [-2475, 640, 690], [-2475, 562, 1200], [-2560, 542, 1250], [-2575, SC_RY, SC_RZ - 10], SC_C_RI - [SC_FX + 10, 0, 0], SC_C_RI - [SC_FX, 0, 0]], 3.5, 18);
    // boucle et airbag latéral, sous le siège
    sc_fil([[-1050, 150, SC_FZ], [-1430, 150, SC_FZ - 2], [-1460, 118.6, SC_FZ - 2], [-1650, 118.6, SC_FZ - 2], SC_C_B + [SC_FX + 30, 4, 0], SC_C_B + [SC_FX, 0, 0]], 3.5, 22);
}
module sc_faisceau_siege() {
    q = [-1950, SC_SY, 410];
    function w(p) = q + [p[0]*cos(SC_DA) - p[2]*sin(SC_DA), p[1], p[0]*sin(SC_DA) + p[2]*cos(SC_DA)];
    sc_fil([w(SC_C_AL - [0, 0, SC_FX]), w(SC_C_AL - [0, 0, SC_FX + 22]), w(SC_C_AL - [0, 0, 190]), [-1900, 634, 260], [-1880, SC_SY2, SC_FZ]], 3.5, 20);
}
module sc_faisceau_conducteur() sc_fil([[-600, 158, SC_FZ + 2], [-575, 200, 300], [-590, 330, 660], [-700, 400, 800], SC_VOL + SC_VD*90 + [0, 46, 0]], 3.5, 40);
module sc_faisceau_passager() sc_fil([[-600, -158, SC_FZ + 2], [-575, -260, 320], [-620, -560, 700], [-860, -620, 830], SC_C_AP - [0, SC_FX + 14, 0], SC_C_AP - [0, SC_FX, 0]], 3.5, 34);

// ============================================================ CONTEXTE
module sc_pilier(x, w, e=40, z1=1340) for (s=[0, 1]) let(za = s == 0 ? SC_SOL - 15 : 700, zb = s == 0 ? 700 : z1) hull() {
    translate([x - w/2, sc_pm_y(za), za]) cube([w, e, eps]); translate([x - w/2, sc_pm_y(zb), zb]) cube([w, e, eps]); }
module sc_structure_cote() {
    difference() {
        union() {
            sc_pilier(-1697, 116); translate([-2545, 0, 0]) sc_pilier(0, 110);
            translate([-2560, SC_BY, 1330]) cube([1420, 40, 46]);                                  // brancard de toit
            hull() { translate([-1180, SC_BY, 1330]) cube([40, 40, 46]); translate([-620, 650, 930]) cube([40, 40, 46]); }   // montant de baie
            translate([-620, 650, 145]) cube([60, 40, 800]);                                       // pied avant
            translate([-2600, 660, 145]) cube([2040, 40, 110]);                                    // bas de caisse
            translate([-505, 385, 380]) cube([1105, 70, 102]);                                     // longeron
        }
        for (x=SC_RT) translate([x, SC_BY - 5, SC_RZ + 32]) rotate([-90, 0, 0]) cylinder(d=6.05, h=30, $fn=20);
        translate(SC_CL + [-32, -5, 0]) rotate([-90, 0, 0]) cylinder(d=6.05, h=30, $fn=20);
        translate(SC_E + [0, 20, -74]) rotate([-90, 0, 0]) cylinder(d=10.05, h=40, $fn=28);
        translate(SC_REN + [0, 0, 36]) rotate([-90, 0, 0]) cylinder(d=10.05, h=60, $fn=28);
        translate(SC_CF + [32, 0, -30]) cylinder(d=6.05, h=40, $fn=20);
    }
    // entretoise du renvoi
    difference() { translate(SC_REN + [0, 3.6, 36]) rotate([-90, 0, 0]) cylinder(r=12, h=22, $fn=28); translate(SC_REN + [0, 0, 36]) rotate([-90, 0, 0]) cylinder(d=10.1, h=60, $fn=28); hull() sc_pilier(-1697, 116, 60); }
}
module sc_plancher() difference() {
    union() {
        translate([-2600, -660, 145]) cube([2095, 1320, 15]);
        translate([-2300, 0, 145]) rotate([90, 0, 90]) linear_extrude(height=1795) polygon([[-112, 14], [-80, SC_TUN - 145], [80, SC_TUN - 145], [112, 14]]);
        translate([-515, -650, 145]) cube([10, 1300, 780]);
        translate([580, -385, 380]) cube([20, 770, 102]);                                              // traverse avant
    }
    translate([-2400, 0, 145]) rotate([90, 0, 90]) linear_extrude(height=1860) polygon([[-109, -1], [-109, 12], [-77, SC_TUN - 148], [77, SC_TUN - 148], [109, 12], [109, -1]]);
    for (p=SC_A_F) translate(SC_A + [p[0], p[1], -20]) cylinder(d=6.05, h=40, $fn=20);
    for (s=[-1, 1]) { translate([-530, s*170, 300]) rotate([0, 90, 0]) cylinder(r=3.8, h=40, $fn=20); translate([SC_ANC[0], s*(SC_ANC[1] - 30), 130]) cylinder(d=10.05, h=40, $fn=28); }
    sc_vol() cylinder(r=24, h=1200, $fn=32);
}
module sc_peau(e) hull() { translate([-850 + e, -645 + e, 620 - e]) cube([330, 1290 - 2*e, 290]); translate([-1090 + e, -645 + e, 690 - e]) cube([10, 1290 - 2*e, 190]); }
module sc_planche() difference() {                                                                          // peau de 4 mm, ouverte dessous et vers le tablier
    sc_peau(0);
    difference() { sc_peau(4); translate([-1200, -700, 876]) cube([100, 1, 1]); }
    translate([-900, -641, 600]) cube([420, 1282, 40]);
    translate([SC_P[0], SC_P[1], 850]) linear_extrude(height=100) rrect(149, 319, 11);
    sc_vol() cylinder(r=100, h=420, $fn=40);
    sc_vol() cylinder(r=26, h=900, $fn=40);
}
SC_TRC = (SC_VOL[0] - SC_P[0]) / -cos(SC_VA);                                                              // croisement colonne / traverse
module sc_traverse() {
    difference() { translate([SC_P[0], -641, SC_TRZ]) rotate([-90, 0, 0]) cylinder(r=22, h=1282, $fn=40); sc_vol() cylinder(r=22.2, h=900, $fn=40); }
    sc_vol() translate([0, 0, SC_TRC - 35]) difference() { cylinder(r=36, h=70, $fn=48); translate([0, 0, -1]) cylinder(r=22.2, h=80, $fn=40); }   // bague de fixation de la colonne
    for (y=[-100, 100]) difference() {
        union() { translate([SC_P[0] - 92, SC_P[1] + y - 20, SC_P[2] - 12]) cube([184, 40, 12]); translate([SC_P[0] - 20, SC_P[1] + y - 4, SC_TRZ]) cube([40, 8, 24]); }
        for (x=[-76, 76]) translate([SC_P[0] + x, SC_P[1] + y, SC_P[2] - 30]) cylinder(d=6.05, h=60, $fn=20);
    }
}
module sc_siege() {
    translate([-1700, SC_SY, 365]) rbox([500, 400, 110], 40, 10);
    sc_dossier() { difference() { translate([0, 0, 330]) rbox([120, 470, 640], 50, 10); for (z=[-90, 90]) translate([14, 215, SC_AL[2] + z]) rotate([-90, 0, 0]) cylinder(r=12, h=40, $fn=24); }
                   difference() { translate([-30, 234, -90]) cube([60, 6, 710]); for (z=[-90, 90]) translate([14, 230, SC_AL[2] + z]) rotate([-90, 0, 0]) cylinder(d=6.3, h=20, $fn=20); }
                   difference() { translate([-30, 239.9, -90]) cube([60, 4.1, 710]); for (z=[-90, 90]) translate([14, 230, SC_AL[2] + z]) rotate([-90, 0, 0]) cylinder(d=6.3, h=20, $fn=20); }
                   translate([0, 0, 720]) rbox([90, 260, 160], 40, 10); translate([0, 0, 640]) cube([12, 120, 60], center=true); }
    difference() {
        union() {
            for (s=[-1, 1]) difference() { translate([-1940, SC_SY + s*235 - 10, SC_SOL]) cube([460, 20, 170]); translate([-1900, SC_SY + s*235 - 30, SC_SOL - 1]) cube([380, 60, 100]); }
            for (x=[-1900, -1560]) translate([x, SC_SY - 235, SC_SOL + 140]) cube([40, 470, 20]);             // traverses d'assise
            translate([SC_B[0] - 66, SC_B[1] + 14, 290]) cube([60, 20, 60]);
        }
        translate(SC_B + [-46, 0, 0]) rotate([-90, 0, 0]) cylinder(d=10.05, h=60, $fn=28);
    }
}
