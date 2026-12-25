// Thème ESSIEU ARRIÈRE ÉLECTRIQUE (position P4) : machine, réducteur à deux étages et différentiel sur trois axes, sans arbre venant de l'avant.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut. Tous les arbres sont parallèles à Y, machine à droite, pignons à gauche.
// Liaisons (dents) : arbre primaire 15 -> 41 arbre intermédiaire ; pignon d'attaque 18 -> 71 couronne de différentiel. Rapport total 10,78.
// Teintes : orange = lié au moteur thermique (schémas), bleu = machine électrique, vert = vers les roues.
// Pièces en position montée ; l'éclaté est fait par le visualiseur.
include <hybride_commun.scad>
use <hybride_boite_integree.scad>
use <hybride_epicycloidal.scad>

// ---------------------------------------------------------------- dents, modules, axes [x, z]
HEA_ZA = 15; HEA_ZB = 41; HEA_M1 = 2.6;                                     // premier étage
HEA_ZC = 18; HEA_ZD = 71; HEA_M2 = 2.9;                                     // second étage
HEA_12 = HEA_M1*(HEA_ZA + HEA_ZB)/2; HEA_23 = HEA_M2*(HEA_ZC + HEA_ZD)/2; HEA_13 = 185;
HEA_D = [0, 150];                                                           // différentiel, axe des roues
HEA_M = HEA_D + HEA_13*[cos(75), sin(75)];                                  // machine et arbre primaire
HEA_I = HEA_D + HEA_23*[cos(75 - acos((HEA_23*HEA_23 + HEA_13*HEA_13 - HEA_12*HEA_12)/(2*HEA_23*HEA_13))), sin(75 - acos((HEA_23*HEA_23 + HEA_13*HEA_13 - HEA_12*HEA_12)/(2*HEA_23*HEA_13)))];
assert(abs(norm(HEA_M - HEA_I) - HEA_12) < 1e-6, "les trois axes ne ferment pas");
echo(axes=[HEA_M, HEA_I, HEA_D], etage1=HEA_ZB/HEA_ZA, etage2=HEA_ZD/HEA_ZC, total=HEA_ZB/HEA_ZA*HEA_ZD/HEA_ZC);
HEA_PB = hyc_phase(HEA_ZA, 0, hyc_dir(HEA_M, HEA_I), HEA_ZB);
HEA_PD = hyc_phase(HEA_ZC, 0, hyc_dir(HEA_I, HEA_D), HEA_ZD);
module hea_m(y=0) hyc_y(HEA_M, y) children();  module hea_i(y=0) hyc_y(HEA_I, y) children();  module hea_d(y=0) hyc_y(HEA_D, y) children();
module hea_roue(z, m, w, bore, ph, s) hyc_roue(z, m, w, bore, ph, hyc_torsion(z, m, w, s));
module hea_voile(r0, r1, w, n, rt) linear_extrude(height=w, convexity=6) difference() { circle(r1, $fn=fn_mid); circle(r0, $fn=40); for (k=[0:n-1]) rotate(k*360/n) translate([(r0 + r1)/2, 0]) circle(rt, $fn=24); }

// ================================================================ MACHINE ÉLECTRIQUE : empilage y -156..-96
HEA_YS = -156; HEA_L = 60;
module hea_stator_toles() hea_m(HEA_YS) hyc_stator48_toles(107.5, 70.9, HEA_L);
module hea_stator_bobinage() hea_m(HEA_YS) hyc_stator48_bobinage(70.9, HEA_L);
module hea_rotor_toles() hea_m(HEA_YS) hyc_rotor_toles(70.2, 30, HEA_L);
module hea_rotor_aimants() hea_m(HEA_YS) hyc_rotor_aimants(70.2, HEA_L);
module hea_rotor_arbre() hea_m() difference() {                             // arbre creux, cannelé dedans côté réducteur
    hyc_revolution([[0, -198], [20, -198], [20, -186], [19.7, -186], [19.7, -166], [30, -160], [30, -92], [20, -86], [20, -56.5], [0, -56.5]]);
    translate([0, 0, -114]) hyc_cannelures(11, 60, 20, 0.12); translate([0, 0, -190]) cylinder(r=10.5, h=80, $fn=32); }
module hea_rotor_roulements() hea_m() { translate([0, 0, -198]) hyc_billes(20, 36, 11); translate([0, 0, -68]) hyc_billes(20, 36, 11); }
module hea_resolveur_rotor() hea_m(-176) hyc_resolveur_rotor(20);
module hea_resolveur_stator() hea_m(-176) hyc_resolveur_stator(20);
module hea_resolveur_bobines() hea_m(-176) hyc_resolveur_dents(20);

// ================================================================ RÉDUCTEUR : premier étage y -4..18, second étage y -42..-14
module hea_primaire() hea_m() { translate([0, 0, -112]) hyc_cannelures(11, 53.5, 20); translate([0, 0, -59.1]) cylinder(r=9.4, h=10, $fn=40); translate([0, 0, -56.3]) cylinder(r=12, h=91.2, $fn=40);
    translate([0, 0, -36]) cylinder(r=15, h=32.1, $fn=40); translate([0, 0, 17.9]) cylinder(r=15, h=5.6, $fn=40); translate([0, 0, -4]) hea_roue(HEA_ZA, HEA_M1, 22, 11.9, 0, 1); }
module hea_primaire_roulements() hea_m() { translate([0, 0, -48]) hyc_billes(12, 24, 11); translate([0, 0, 24]) hyc_billes(12, 24, 11); }
module hea_inter() hea_i() { translate([0, 0, -66]) cylinder(r=14, h=102, $fn=40); translate([0, 0, -53.5]) cylinder(r=18, h=77, $fn=40);
    translate([0, 0, -42]) hea_roue(HEA_ZC, HEA_M2, 28, 17.9, 0, 1);
    translate([0, 0, -4]) hea_roue(HEA_ZB, HEA_M1, 22, 43, HEA_PB, -1); translate([0, 0, 2]) hea_voile(17.9, 43.2, 10, 6, 8.5); }
module hea_inter_roulements() hea_i() { translate([0, 0, -66]) hyc_billes(14, 30, 12); translate([0, 0, 24]) hyc_billes(14, 30, 12); }
module hea_diff_couronne() hea_d(-42) hea_roue(HEA_ZD, HEA_M2, 28, 82, HEA_PD, -1);
module hea_diff_boitier() hea_d() hyc_diff_boitier(-70, -26, 35, -49, 94);
module hea_diff_vis() hea_d(-49) for (k=[0:9]) rotate(k*36) translate([88.5, 0, 0]) rotate([180, 0, 0]) mel_vis(3.6, 20, 9, 3.3);
module hea_diff_pignons() hea_d() hyc_diff_pignons(-26);
module hea_diff_roulements() { hea_d(-70) hyc_billes(27, 42, 14); hea_d(21) hyc_billes(27, 42, 14); }

// ================================================================ CARTERS (translucides) : fond de machine à ailettes, carter principal, couvercle de pignons
module hea_p(y0, y1) mel_xze(y0, y1 - y0) children();
module hea_tube(a, y0, y1, r0, r1) hyc_y(a, y0) mel_bague(r0, r1, y1 - y0);
module hea_c(a, r) translate(a) circle(r, $fn=fn_mid);
module hea_2d(d) offset(r=d) offset(r=-14, $fn=40) offset(delta=14) { hea_c(HEA_M, 34); hea_c(HEA_I, 62); hea_c(HEA_D, 112); }
HEA_V = concat([for (q=[[HEA_M, 44, [60, 115, 170]], [HEA_I, 72, [-8, 40]], [HEA_D, 122, [5, 125, 165, 205, 235, 305, 335]]]) for (t=q[2]) q[0] + q[1]*[cos(t), sin(t)]]);
module hea_oreilles(r) for (p=HEA_V) translate(p) circle(r, $fn=24);
module hea_boulons(r) { children(); for (k=[0:7]) translate(HEA_M) rotate(k*45 + 22.5) translate([120, 0]) circle(r, $fn=20); }
HEA_PA = [[-56, -6], [-178, -128]];                                         // bossages des deux supports avant : plage en y
HEA_PR = [-52, -8];                                                         // bossage du support arrière
HEA_RW = 115; HEA_YB = -81;                                                 // bornes : rayon de paroi, plan y
module hea_b() translate([HEA_M[0], HEA_YB, HEA_M[1]]) children();
module hea_carter() difference() { union() {
        hea_p(-59.1, 8) hea_2d(7);  hea_p(-1, 8) hea_oreilles(8.5);
        hea_p(-66, -59) { hea_2d(7); hea_c(HEA_M, 114.5); }
        hea_p(-198, -65.9) hea_c(HEA_M, 114.5);  hea_p(-198, -189) hea_boulons(9) hea_c(HEA_M, 114.5);
        translate([95, HEA_PA[0][0], 207]) cube([55, 50, 56]);  translate([100, HEA_PA[1][0], 207]) cube([50, 50, 56]);
        translate([-150, HEA_PR[0], 122]) cube([50, 44, 56]);
        hea_d(-88) cylinder(r=48, h=23, $fn=60);
        translate([0, -25, 26]) cylinder(r=14, h=16, $fn=32);  translate([108, -30, 150]) rotate([0, 90, 0]) cylinder(r=14, h=18, $fn=32);
        for (k=[0:4]) hea_m(-186 + 24*k) mel_bague(113, 117.5, 4);
        hea_b() translate([0, 0, HEA_RW - 12]) linear_extrude(height=14.95) rrect(76, 24, 6); }
    hea_p(-59, 9) hea_2d(0);  hea_p(-199, -66) hea_c(HEA_M, 107.7);
    hea_m(-67) cylinder(r=36.1, h=10.6, $fn=48); hea_i(-67) cylinder(r=30.1, h=9, $fn=48); hea_d(-89) cylinder(r=42.1, h=32, $fn=60);
    hea_p(-2, 9) hea_oreilles(4.2);  hea_p(-199, -188) hea_boulons(4.2);
    hea_b() translate([0, 0, 116]) cube([58, 16, 34], center=true);
    translate([0, -25, 20]) cylinder(r=8.1, h=30, $fn=24);  translate([100, -30, 150]) rotate([0, 90, 0]) cylinder(r=8.1, h=30, $fn=24);
    for (q=HEA_PA, s=[-1, 1]) translate([118, (q[0] + q[1])/2 + s*17, 235]) rotate([0, 90, 0]) cylinder(r=4.3, h=40, $fn=16);
    for (s=[-1, 1]) translate([-151, -30 + s*15, 150]) rotate([0, 90, 0]) cylinder(r=4.3, h=30, $fn=16); }
module hea_carter_paliers() { hea_tube(HEA_M, -80, -65.9, 36.1, 41); hea_tube(HEA_M, -53.2, -36, 24.1, 29); hea_tube(HEA_M, -59.1, -53, 36.1, 41); hea_tube(HEA_M, -56.4, -53, 24.1, 36.2); hea_tube(HEA_I, -59.1, -54, 30.1, 35); hea_tube(HEA_D, -66, -57, 42.1, 48); }
module hea_carter_complet() { hea_carter(); hea_carter_paliers(); }
module hea_couvercle() {
    hea_p(8, 37.1) difference() { hea_2d(7); hea_2d(0); }
    hea_p(8, 17) difference() { union() { hea_2d(7); hea_oreilles(8.5); } hea_2d(0); hea_oreilles(4.2); }
    hea_p(37, 43) difference() { hea_2d(7); hea_c(HEA_D, 42.1); }
    hea_tube(HEA_M, 23.6, 37.1, 24.1, 29); hea_tube(HEA_I, 23.6, 37.1, 30.1, 35); hea_tube(HEA_D, 20.5, 49, 42.1, 48);
    hea_i(42.9) cylinder(r=34, h=4, $fn=48); hea_m(42.9) cylinder(r=27, h=4, $fn=48);
    for (t=[205:25:330]) hea_d(42.9) rotate(-t) translate([47, -2, 0]) cube([66, 4, 5]); }
module hea_fond() { hea_p(-206, -199) hea_boulons_perces();
    hea_tube(HEA_M, -199.1, -186, 36.1, 41); hea_tube(HEA_M, -199.1, -169, 40.1, 45);
    hea_m(-213) cylinder(r=43, h=7.1, $fn=60);
    for (k=[0:17]) hea_m(-215) rotate(k*20) translate([42, -1.8, 0]) cube([66, 3.6, 9.1]); }                     // ailettes de refroidissement
module hea_boulons_perces() difference() { hea_boulons(9) hea_c(HEA_M, 114.5); hea_boulons(4.2); }
module hea_joint_fond() hea_p(-199, -198) difference() { hea_boulons(9) hea_c(HEA_M, 114.5); hea_c(HEA_M, 107.7); hea_boulons(4.2); }
module hea_vis_couvercle() for (p=HEA_V) hyc_y(p, 17) mel_vis(4, 17, 10, 5);
module hea_vis_fond() for (k=[0:7]) hea_m(-206) rotate(-k*45 - 22.5) translate([120, 0, 0]) rotate([180, 0, 0]) mel_vis(4, 16, 12, 6);
module hea_joint_droit() hea_d(-86) hyc_joint(25.9, 42, 9);
module hea_joint_gauche() hea_d(46.5) mirror([0, 0, 1]) hyc_joint(25.9, 42, 9);

// ================================================================ BOUCHONS, HUILE
module hea_bouchon() { cylinder(r=13, h=2, $fn=28); translate([0, 0, 1.9]) difference() { cylinder(r=11, h=7, $fn=28); translate([0, 0, 2]) hex(10, 6); } translate([0, 0, -13]) cylinder(r=8, h=13.1, $fn=24); }
module hea_pv() translate([0, -25, 24.5]) rotate([180, 0, 0]) children();
module hea_pr() translate([127.5, -30, 150]) rotate([0, 90, 0]) children();
module hea_bouchon_vidange() hea_pv() hea_bouchon();
module hea_bouchon_remplissage() hea_pr() hea_bouchon();
module hea_rondelle_vidange() hea_pv() translate([0, 0, -1.5]) mel_bague(8.1, 13, 1.5);
module hea_rondelle_remplissage() hea_pr() translate([0, 0, -1.5]) mel_bague(8.1, 13, 1.5);
HEA_SZ = -190;                                                              // hauteur des schémas
module hea_bidon() translate([60, 700, HEA_SZ - 118]) rotate(75) scale(0.9) translate([-430, -330, 0]) children();                        // bidon de hybride_epicycloidal
module hea_huile() hea_bidon() hep_huile();  module hea_huile_bouchon() hea_bidon() hep_huile_bouchon();  module hea_huile_etiquette() hea_bidon() translate([430, 298.8, 245]) rotate([90, 0, 0]) linear_extrude(height=0.8) difference() { rrect(86, 96, 5); translate([0, 14]) hea_txt("HUILE", 15); translate([0, -8]) hea_txt("ESSIEU", 11); translate([0, -25]) hea_txt("ARRIÈRE", 11); }

// ================================================================ BORNES ET CÂBLES
module hea_phases() hea_b() { hyc_bornes_embase(HEA_RW); for (x=HYC_PH) translate([x - 3, -4, 98]) cube([6, 3, HEA_RW - 98 - 5]); }
module hea_connecteur() hea_b() hyc_bornes_connecteur(HEA_RW);
module hea_cables() hea_b() for (i=[0:2]) let(x=HYC_PH[i], z=HEA_RW) {        // les trois phases s'écartent pour rester lisibles de face
    translate([x, 0, z + 5.4]) cylinder(r=5, h=24, $fn=20); pipe([[x, 0, z + 28], [x, 0, z + 46], [x, (i - 1)*8, z + 62], [x, (i - 1)*20, z + 82], [x, (i - 1)*22, z + 112]], 5, 14); }
module hea_cables_manchons() hea_b() hyc_bornes_manchons(HEA_RW);

// ================================================================ SUPPORTS ÉLASTIQUES : deux à l'avant, un à l'arrière, silentblocs à axe vertical
HEA_SA = [[205, -31, 210], [205, -153, 210]]; HEA_SR = [-205, -30, 150];
module hea_support_bras(s) { difference() { union() { cylinder(r=34, h=40, center=true, $fn=60);                                          // s = direction de la platine sur X
            hull() { translate([s*34, 0, 0]) cube([12, 40, 30], center=true); translate([s*50.5, 0, 0]) cube([9, 48, 40], center=true); }
            translate([s*50.5, 0, s < 0 ? 25 : 0]) cube([9, 48, s < 0 ? 50 : 54], center=true); }
        cylinder(r=29, h=50, center=true, $fn=60); hea_support_trous(s) cylinder(r=4.3, h=20, center=true, $fn=16); } }
module hea_support_trous(s) for (k=[-1, 1]) translate([s*50.5, k*(s < 0 ? 17 : 15), s < 0 ? 25 : 0]) rotate([0, 90, 0]) children();
module hea_support_caout() { difference() { cylinder(r=29, h=38, center=true, $fn=60); cylinder(r=13, h=40, center=true, $fn=40);
    for (a=[90, 270]) rotate(a) translate([21, 0, 0]) scale([0.45, 1, 1]) cylinder(r=11, h=60, center=true, $fn=28); } }
module hea_support_axe() { difference() { cylinder(r=13, h=48, center=true, $fn=40); cylinder(r=6.6, h=50, center=true, $fn=24); } translate([0, 0, 24]) mel_vis(6.4, 78, 18, 10); }
module hea_support_vis(s) hea_support_trous(s) rotate([0, s < 0 ? 0 : 180, 0]) translate([0, 0, 4.5]) mel_vis(4, 26, 13, 6);
module hea_sup(i) translate(i < 2 ? HEA_SA[i] : HEA_SR) children();
function hea_ss(i) = i < 2 ? -1 : 1;
module hea_sup_bras(i) hea_sup(i) hea_support_bras(hea_ss(i));  module hea_sup_caout(i) hea_sup(i) hea_support_caout();
module hea_sup_axe(i) hea_sup(i) hea_support_axe();  module hea_sup_vis(i) hea_sup(i) hea_support_vis(hea_ss(i));
module hea_traverses() for (q=[[205, 186, -230, 40], [-205, 126, -130, 60]]) difference() { translate([q[0] - 25, q[2], q[1] - 40]) cube([50, q[3] - q[2], 39.95]);     // traverses du berceau
    translate([q[0] - 21, q[2] - 1, q[1] - 36]) cube([42, q[3] - q[2] + 2, 32]); for (p=concat(HEA_SA, [HEA_SR])) translate([p[0], p[1], q[1] - 30]) cylinder(r=6.6, h=40, $fn=20); }

// ================================================================ ARBRES DE ROUE : base au joint côté différentiel, +Z local vers la roue
module hea_a(g) if (g == 1) hea_d(51) children(); else hea_d(-90) mirror([0, 0, 1]) children();
module hea_arbre_acier(g) hea_a(g) { translate([0, 0, g == 1 ? -51 : -40]) cylinder(r=14.4, h=g == 1 ? 37 : 26, $fn=36); translate([0, 0, -15]) cylinder(r=25.8, h=15.1, $fn=48);
    cylinder(r=36, h=48, $fn=fn_mid); translate([0, 0, 44]) cylinder(r=12.5, h=190, $fn=36);
    translate([0, 0, 232]) cylinder(r1=30, r2=42, h=10, $fn=fn_mid); translate([0, 0, 241.9]) cylinder(r=42, h=34, $fn=fn_mid); translate([0, 0, 275.8]) cylinder(r1=36, r2=22, h=8, $fn=fn_mid);
    translate([0, 0, 283]) hyc_cannelures(14, 34, 26); translate([0, 0, 316]) cylinder(r=10.5, h=22, $fn=28); }
module hea_arbre_soufflets(g) hea_a(g) { translate([0, 0, 48.1]) hea_soufflet(34, 15, 66); translate([0, 0, 231.9]) mirror([0, 0, 1]) hea_soufflet(36, 15, 62); }
module hea_soufflet(r0, r1, h) let(n=5, p=h/n) difference() { rotate_extrude($fn=fn_mid) polygon(concat([[12.55, 0], [r0, 0]], [for (i=[0:n-1]) let(a=r0 + (r1 - r0)*i/n) each [[a + 2, (i + 0.35)*p], [max(a - 6, 14.5), (i + 0.85)*p]]], [[r1, h], [12.55, h]])); }
module hea_arbre_colliers(g) hea_a(g) { translate([0, 0, 41]) mel_bague(36.05, 37.4, 7); translate([0, 0, 114.2]) mel_bague(12.55, 16.4, 6); translate([0, 0, 163.8]) mel_bague(12.55, 16.4, 6); translate([0, 0, 243]) mel_bague(42.05, 43.4, 7); }

// ================================================================ DÉSACCOUPLEMENT PAR CRABOTS (autre conception) : détail agrandi, g = 0 ouvert, 1 engagé
// Roue de 41 dents folle sur l'arbre intermédiaire (bleu : liée à la machine) ; manchon cannelé sur l'arbre (vert : lié aux roues).
HEA_KY = [345, 555]; HEA_KZ = 610; HEA_KK = 1.2; HEA_KX = 40;
module hea_k(g) translate([HEA_KX, HEA_KY[g], HEA_KZ]) scale(HEA_KK) rotate([-90, 0, 0]) children();                                        // +Z local vers +Y, +Y local vers le bas
function hea_kb(g) = g == 1 ? -13.2 : 0;                                    // course du manchon
module hea_k_dents(da, ph, h) for (k=[0:5]) rotate(k*60 + ph) linear_extrude(height=h) polygon([25*[cos(da), -sin(da)], 38*[cos(da), -sin(da)], [38, 0], 38*[cos(da), sin(da)], 25*[cos(da), sin(da)], [25, 0]]);   // six crabots
module hea_k_machine(g) hea_k(g) { translate([0, -HEA_12, -66]) { cylinder(r=12, h=46, $fn=32); translate([0, 0, 10]) hea_roue(HEA_ZA, HEA_M1, 22, 11.9, 0, 1); }
    translate([0, 0, -56]) hea_roue(HEA_ZB, HEA_M1, 22, 17, hyc_phase(HEA_ZA, 0, 90, HEA_ZB), -1); translate([0, 0, -34.05]) hea_k_dents(13, 0, 10.1); }
module hea_k_arbre(g) hea_k(g) { translate([0, 0, -66]) cylinder(r=16.8, h=130, $fn=40); translate([0, 0, -23]) hyc_cannelures(22, 40, 16); translate([0, 0, 28]) hea_roue(HEA_ZC, HEA_M2, 28, 16.7, 0, 1); }
module hea_k_manchon(g) hea_k(g) translate([0, 0, hea_kb(g)]) { difference() { hyc_revolution([[19, -9], [44, -9], [44, -4], [38, -4], [38, 4], [44, 4], [44, 9], [19, 9]], 60); translate([0, 0, -20]) hyc_cannelures(22, 40, 16, 0.25); }
    mirror([0, 0, 1]) translate([0, 0, 8.9]) hea_k_dents(13, 30, 11.1); }
module hea_k_fourchette(g) hea_k(g) { translate([0, 0, hea_kb(g) - 3.8]) linear_extrude(height=7.6, convexity=6) { difference() { circle(50, $fn=60); circle(38.4, $fn=60); translate([-60, -62]) square([120, 62]); } translate([-8, 48]) square([16, 13]); }
    translate([0, 68, hea_kb(g) - 9]) mel_bague(6.1, 11, 18); }
module hea_k_axe(g) hea_k(g) translate([0, 68, hea_kb(g) - 24]) cylinder(r=6, h=60, $fn=32);
module hea_k_actionneur(g) hea_k(g) translate([0, 68, 18]) difference() { union() { cylinder(r=17, h=44, $fn=40); translate([-9, -9, 43.9]) cube([18, 18, 9]); } translate([0, 0, -1]) cylinder(r=6.1, h=38, $fn=32); }

// ================================================================ LES QUATRE MODES : voiture vue de dessus, avant à gauche. f = 1 avant seul, 2 arrière seul, 3 quatre roues, 4 récupération
HEA_SX = 60; HEA_SY = [-520, -200, 120, 440];
module hea_s(f, x=0) translate([HEA_SX + x, HEA_SY[f - 1], HEA_SZ]) hbi_plan() children();
module hea_e(h) linear_extrude(height=h, convexity=6) children();
module hea_txt(t, s) text(t, size=s, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=10);
module hea_s_moteur() translate([-92, 32]) { hea_e(16) difference() { rrect(42, 62, 6); for (k=[0:3]) translate([0, -21 + 14*k]) circle(4.8, $fn=20); } }
module hea_s_essieu(x, r) for (s=[-1, 1]) translate([x, 32 + s*(r + (52 - r)/2), 2]) hea_e(6) square([8, 52 - r], center=true);
module hea_s_roues(x) for (s=[-1, 1]) translate([x, 32 + s*62, 0]) hea_e(16) rrect(44, 19, 4);
module hea_s_machine() translate([92, 32]) hea_e(16) circle(24, $fn=48);
module hea_s_batterie() translate([4, 32]) { hea_e(14) rrect(58, 44, 5); }
module hea_s_cable() for (s=[-1, 1]) translate([50.5, 32 + s*15, 3]) hea_e(5) square([36, 4], center=true);
module hea_s_fl(x, y, a, L, w) translate([x, y, 8.2]) hea_e(9) rotate(a) translate([-L/2, 0]) hbi_fleche(L, w);
module hea_s_orange(f) if (f == 1 || f == 3) hea_s(f) { hea_s_moteur(); hea_s_essieu(-92, 31); for (s=[-1, 1]) hea_s_fl(-126, 32 + s*30, s*90, 36, 9); }
module hea_s_gris(f) hea_s(f) { if (f == 2 || f == 4) { hea_s_moteur(); hea_s_essieu(-92, 31); } if (f == 1) { hea_s_machine(); hea_s_essieu(92, 24); hea_s_batterie(); hea_s_cable(); } }
module hea_s_bleu(f) if (f > 1) hea_s(f) { hea_s_machine(); hea_s_batterie(); hea_s_cable(); hea_s_fl(50.5, 32, f == 4 ? 180 : 0, 31, 9); }
module hea_s_vert(f) hea_s(f) { if (f == 1 || f == 3) hea_s_roues(-92); if (f > 1) { hea_s_roues(92); hea_s_essieu(92, 24); for (s=[-1, 1]) hea_s_fl(126, 32 + s*30, (f == 4 ? -1 : 1)*s*90, 36, 9); } }
module hea_s_pneu(f) hea_s(f) { if (f == 1) hea_s_roues(92); if (f == 2 || f == 4) hea_s_roues(-92); }
module hea_s_croix() hea_s(2) translate([-92, 32, 16.1]) hea_e(4) for (a=[45, -45]) rotate(a) square([78, 8], center=true);
module hea_s_lettres(f) hea_s(f) { translate([92, 32, 15.9]) hea_e(1.6) hea_txt("M", 22); translate([4, 32, 13.9]) hea_e(1.6) { translate([-15, 0]) hea_txt("+", 19); translate([15, 0]) hea_txt("–", 19); } }
module hea_s_caisse(f) hea_s(f, -5) translate([0, 32]) hea_e(4.9) rrect(300, 158, 34);                                                    // silhouette vue de dessus
HEA_ST = [["TRACTION AVANT", "l'arrière tourne à vide"], ["ÉLECTRIQUE ARRIÈRE", "moteur thermique arrêté"], ["QUATRE ROUES MOTRICES", "aucun arbre avant-arrière"], ["FREINAGE RÉCUPÉRATIF", "les roues rechargent"]];
module hea_s_plaque(f) hea_s(f, -5) translate([0, -84]) hea_e(4.95) rrect(306, 62, 8);
module hea_s_texte(f) hea_s(f, -0.1) hea_e(1.6) { translate([0, -71]) hea_txt(HEA_ST[f - 1][0], 15.4); translate([0, -98]) hea_txt(HEA_ST[f - 1][1], 16); }
module hea_kt(x=0) translate([HEA_KX + x, (HEA_KY[0] + HEA_KY[1])/2, 455]) hbi_plan() children();
module hea_k_plaque() hea_kt(-5) hea_e(4.95) rrect(390, 62, 8);
module hea_k_texte() hea_kt(-0.1) hea_e(1.6) { translate([0, 13]) hea_txt("DÉSACCOUPLEMENT", 17); translate([-100, -14]) hea_txt("arrière libre", 16); translate([100, -14]) hea_txt("arrière moteur", 16); }
