// Thème HYBRIDE SÉRIE À PRISE DIRECTE : deux machines électriques, un embrayage piloté, un seul rapport fixe ; détail d'une boîte à crabots.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut. Tous les arbres sont parallèles à Y, moteur thermique vers -Y.
// Liaisons (roues dentées, dents) :
//   arbre d'entrée 64 -> 32 arbre plein -> GÉNÉRATRICE : toujours lié au moteur thermique (orange) ;
//   arbre creux de la MACHINE DE TRACTION 22 -> 54 arbre intermédiaire : toujours lié aux roues (vert) ;
//   embrayage de prise directe sur l'arbre d'entrée : fermé, il lie l'arbre d'entrée à la roue 51 -> 41 arbre intermédiaire ;
//   pignon d'attaque 19 -> 65 différentiel.
// Rapports : traction 2,455 ; prise directe 0,804 ; pont 3,421 (valeurs publiées sur une berline) ; 64/32 est un choix de modélisation.
// Teintes : orange = lié au moteur thermique, bleu = machine électrique, vert = lié aux roues.
// Pièces en position montée, embrayage serré ; l'éclaté est fait par le visualiseur.
include <hybride_commun.scad>
use <hybride_boite_integree.scad>
use <hybride_epicycloidal.scad>

// ---------------------------------------------------------------- dents, modules, axes [x, z]
HMM_ZG = 64; HMM_ZH = 32; HMM_MG = 2.2;                                     // moteur thermique -> génératrice
HMM_ZM = 22; HMM_ZN = 54; HMM_MM = 2.4;                                     // machine de traction -> intermédiaire
HMM_ZE = 51; HMM_ZF = 41; HMM_ME = 2.6;                                     // prise directe -> intermédiaire
HMM_ZA = 19; HMM_ZD = 65; HMM_MD = 3.1;                                     // attaque, différentiel
HMM_ZP = 28;                                                                // pignon de pompe, mené par la roue de 64
HMM_12 = HMM_MG*(HMM_ZG + HMM_ZH)/2; HMM_13 = HMM_ME*(HMM_ZE + HMM_ZF)/2; HMM_23 = HMM_MM*(HMM_ZM + HMM_ZN)/2; HMM_34 = HMM_MD*(HMM_ZA + HMM_ZD)/2;
HMM_1 = [0, 300];                                                           // vilebrequin, arbre d'entrée, embrayage
HMM_2 = HMM_1 + HMM_12*[cos(118), sin(118)];                                // les deux machines
HMM_T3 = 118 + acos((HMM_12*HMM_12 + HMM_13*HMM_13 - HMM_23*HMM_23)/(2*HMM_12*HMM_13));
HMM_3 = HMM_1 + HMM_13*[cos(HMM_T3), sin(HMM_T3)];                          // arbre intermédiaire
HMM_4 = HMM_3 + HMM_34*[cos(250), sin(250)];                                // différentiel
HMM_5 = HMM_1 + HMM_MG*(HMM_ZG + HMM_ZP)/2*[cos(10), sin(10)];              // pompe
assert(abs(norm(HMM_3 - HMM_2) - HMM_23) < 1e-6, "les trois axes ne ferment pas");
echo(axes=[HMM_2, HMM_3, HMM_4, HMM_5], traction=HMM_ZN/HMM_ZM, prise=HMM_ZF/HMM_ZE, pont=HMM_ZD/HMM_ZA);
HMM_P2 = hyc_phase(HMM_ZG, 0, hyc_dir(HMM_1, HMM_2), HMM_ZH);
HMM_P5 = hyc_phase(HMM_ZG, 0, hyc_dir(HMM_1, HMM_5), HMM_ZP);
HMM_PF = hyc_phase(HMM_ZE, 0, hyc_dir(HMM_1, HMM_3), HMM_ZF);
HMM_PN = hyc_phase(HMM_ZM, 0, hyc_dir(HMM_2, HMM_3), HMM_ZN);
HMM_PD = hyc_phase(HMM_ZA, 0, hyc_dir(HMM_3, HMM_4), HMM_ZD);
module hmm_1(y=0) hyc_y(HMM_1, y) children();  module hmm_2(y=0) hyc_y(HMM_2, y) children();
module hmm_3(y=0) hyc_y(HMM_3, y) children();  module hmm_4(y=0) hyc_y(HMM_4, y) children();  module hmm_5(y=0) hyc_y(HMM_5, y) children();
module hmm_roue(z, m, w, bore, ph, s) hyc_roue(z, m, w, bore, ph, hyc_torsion(z, m, w, s));
module hmm_voile(r0, r1, w, n, rt) linear_extrude(height=w, convexity=6) difference() { circle(r1, $fn=fn_mid); circle(r0, $fn=40); for (k=[0:n-1]) rotate(k*360/n) translate([(r0 + r1)/2, 0]) circle(rt, $fn=24); }

// ================================================================ VOLANT ET AMORTISSEUR (mêmes pièces que hybride_epicycloidal)
HMM_RV = 112;
module hmm_volant() hmm_1() { translate([0, 0, 150]) linear_extrude(height=9, convexity=6) difference() { circle(118, $fn=fn_mid); circle(17, $fn=36); for (k=[0:7]) rotate(k*45) translate([34, 0]) circle(5, $fn=16); }
    translate([0, 0, 140]) difference() { cylinder(r=44, h=10.1, $fn=48); translate([0, 0, -1]) cylinder(r=17, h=13, $fn=36); }
    for (k=[0:7]) rotate(k*45) translate([34, 0, 158.9]) hex(13, 2); }
module hmm_limiteur() hmm_1(159) hyc_limiteur(HMM_RV);
module hmm_garniture() hmm_1(159) hyc_amortisseur_garniture(HMM_RV);
module hmm_amortisseur() hmm_1(159) hyc_amortisseur_toles(HMM_RV);
module hmm_amortisseur_moyeu() hmm_1(159) hyc_amortisseur_moyeu(HMM_RV, 11);
module hmm_amortisseur_ressorts() hmm_1(159) hyc_amortisseur_ressorts(HMM_RV);
module hmm_limiteur_vis() hmm_1(161.5) for (k=[0:5]) rotate(k*60) translate([HMM_RV - 2.7, 0, 0]) cylinder(r=2.6, h=3, $fn=6);

// ================================================================ ARBRE D'ENTRÉE, LIGNE DE GÉNÉRATRICE (orange)
module hmm_entree() hmm_1() { translate([0, 0, 168]) hyc_cannelures(11, 24, 20); translate([0, 0, 191.9]) cylinder(r=12, h=110, $fn=40);
    translate([0, 0, 208]) { hmm_roue(HMM_ZG, HMM_MG, 20, 58, 0, 1); translate([0, 0, 5]) hmm_voile(16, 58.2, 9, 8, 13); mel_bague(11.9, 18, 21); } }
module hmm_gen_arbre() hmm_2() { translate([0, 0, 196]) cylinder(r=12, h=332, $fn=40);
    translate([0, 0, 208]) hmm_roue(HMM_ZH, HMM_MG, 20, 11.9, HMM_P2, -1);
    hyc_revolution([[11.9, 446], [22, 446], [30, 452], [30, 492], [22, 498], [20, 498], [20, 533], [11.9, 533]]); }
module hmm_gen_rotor() hmm_2(452) hyc_rotor_toles(71.2, 30, 40);
module hmm_gen_aimants() hmm_2(452) hyc_rotor_aimants(71.2, 40);
module hmm_gen_toles() hmm_2(452) hyc_stator_dents_toles(107.5, 72, 40, 12, 17);
module hmm_gen_bobines() hmm_2(452) hyc_stator_dents_bobines(107.5, 72, 40, 12, 17);
module hmm_gen_roulements() hmm_2() { translate([0, 0, 196]) hyc_billes(12, 24, 11); translate([0, 0, 510]) hyc_billes(20, 36, 12); }
module hmm_resolveur(y) hmm_2(y) { hyc_resolveur_rotor(20); hyc_resolveur_stator(20); }
module hmm_resolveur_bobines(y) hmm_2(y) hyc_resolveur_dents(20);

// ================================================================ MACHINE DE TRACTION SUR ARBRE CREUX (vert), la ligne de génératrice passe dedans
module hmm_tra_arbre() hmm_2() { hyc_revolution([[13.4, 278], [20, 278], [20, 329], [30, 335], [30, 408], [20, 414], [20, 444], [13.4, 444]]); translate([0, 0, 279]) hmm_roue(HMM_ZM, HMM_MM, 24, 19.9, 0, 1); }
module hmm_tra_rotor() hmm_2(344) hyc_rotor_toles(70.2, 30, 60);
module hmm_tra_aimants() hmm_2(344) hyc_rotor_aimants(70.2, 60);
module hmm_tra_toles() hmm_2(344) hyc_stator48_toles(107.5, 70.9, 60);
module hmm_tra_bobines() hmm_2(344) hyc_stator48_bobinage(70.9, 60);
module hmm_tra_roulements() hmm_2() { translate([0, 0, 306]) hyc_billes(20, 36, 11); translate([0, 0, 432]) hyc_billes(20, 36, 11); }

// ================================================================ EMBRAYAGE DE PRISE DIRECTE : 4 disques garnis (orange), 4 lisses (vert), bain d'huile
module hmm_emb_cylindre() hmm_1() hyc_revolution([[12, 230], [56, 230], [56, 243], [53.3, 243], [53.3, 234.6], [18, 234.6], [18, 271], [12, 271]], 72);
module hmm_emb_moyeu() hmm_1() { translate([0, 0, 246]) hbi_jante(32.6, 35, 26); translate([0, 0, 256]) mel_bague(18, 33, 3); translate([0, 0, 256]) mel_bague(18, 22, 12); }
module hmm_emb_piston() hmm_1() hyc_revolution([[18.6, 235], [52.7, 235], [52.7, 239.6], [49, 239.6], [49, 245.95], [40, 245.95], [40, 239.6], [18.6, 239.6]], 72);
module hmm_emb_ressorts() hmm_1() for (k=[0:11]) rotate(k*30) translate([25.6, 0, 239.7]) ressort(4, 0.9, 4, 16.2, 10, 5);
module hmm_emb_ame(i) hmm_1() translate([0, 0, 248.9 + 5*i]) hbi_int(37.4, 50.2, 1.2);
module hmm_emb_garniture(i) hmm_1() hbi_garnit(39.4, 49.8, 248.05 + 5*i, 2.9);
module hmm_emb_lisse(i) hmm_1() translate([0, 0, 246.05 + 5*i]) hbi_ext(38.6, 50.7, 1.9);
module hmm_emb_butee() hmm_1() { translate([0, 0, 266.05]) hbi_int(37.4, 50.2, 3); translate([0, 0, 269.2]) linear_extrude(height=1.6) difference() { circle(40, $fn=60); circle(35.1, $fn=60); translate([38, 0]) square([20, 10], center=true); } }
module hmm_emb_cloche() hmm_1() {                                            // cloche solidaire de la roue de prise directe
    hyc_revolution([[53, 246], [57, 246], [57, 276], [27, 276], [27, 311], [23, 311], [23, 273], [53, 273]], 72);
    translate([0, 0, 246.5]) linear_extrude(height=27, convexity=8) hbi_dents(51.2, 53.3, 2, 5);
    translate([0, 0, 248]) hmm_roue(HMM_ZE, HMM_ME, 22, 56.9, 0, 1); }
module hmm_emb_roulements() hmm_1() { translate([0, 0, 290]) hyc_billes(12, 23, 10); translate([0, 0, 300]) hyc_billes(27, 42, 11); }

// ================================================================ ARBRE INTERMÉDIAIRE ET DIFFÉRENTIEL (vert)
module hmm_inter() hmm_3() { translate([0, 0, 196]) cylinder(r=14, h=114.6, $fn=40); translate([0, 0, 209]) cylinder(r=18, h=94, $fn=40);
    translate([0, 0, 209]) hmm_roue(HMM_ZA, HMM_MD, 28, 17.9, 0, -1);
    translate([0, 0, 248]) hmm_roue(HMM_ZF, HMM_ME, 22, 42, HMM_PF, -1); translate([0, 0, 254]) hmm_voile(17.9, 42.2, 10, 6, 8);
    translate([0, 0, 279]) hmm_roue(HMM_ZN, HMM_MM, 24, 54, HMM_PN, -1); translate([0, 0, 286]) hmm_voile(17.9, 54.2, 10, 6, 12); }
module hmm_inter_roulements() hmm_3() { translate([0, 0, 196]) hyc_billes(14, 30, 12); translate([0, 0, 303.2]) hyc_billes(14, 30, 7.6); }
module hmm_diff_couronne() hmm_4(209) hmm_roue(HMM_ZD, HMM_MD, 28, 82, HMM_PD, 1);
module hmm_diff_boitier() hmm_4() hyc_diff_boitier(181, 225, 286, 202, 94);
module hmm_diff_vis() hmm_4(202) for (k=[0:9]) rotate(k*36) translate([88.5, 0, 0]) rotate([180, 0, 0]) mel_vis(3.6, 20, 9, 3.3);
module hmm_diff_pignons() hmm_4() hyc_diff_pignons(225);
module hmm_diff_roulements() { hmm_4(181) hyc_billes(27, 42, 14); hmm_4(272) hyc_billes(27, 42, 14); }
module hmm_cardans() for (c=[[95, 73, 167, 12.2], [303, 60, 291, 12.2]]) { hmm_4(c[0]) cylinder(r=20, h=c[1], $fn=36); hmm_4(c[2]) cylinder(r=25.9, h=c[3], $fn=48); }

// ================================================================ POMPE À HUILE menée par la roue du moteur thermique
module hmm_pompe_pignon() hmm_5() { translate([0, 0, 212]) rotate(hyc_torsion(HMM_ZP, HMM_MG, 4, 1)) hmm_roue(HMM_ZP, HMM_MG, 10, 5.9, HMM_P5, -1); translate([0, 0, 204]) cylinder(r=6, h=94, $fn=28); }
module hmm_pompe_corps() hmm_5() { difference() { union() { translate([0, 0, 276]) cylinder(r=31, h=27.9, $fn=48); translate([0, 0, 268]) cylinder(r=13, h=8.1, $fn=32); }
        translate([0, 0, 266]) cylinder(r=6.05, h=30, $fn=28); translate([0, 0, 290]) cylinder(r=24.1, h=20, $fn=48); }
    for (k=[0:3]) rotate(k*90 + 45) translate([26.5, 0, 276]) rotate([180, 0, 0]) mel_vis(2, 3, 7, 4); }
function hmm_tro(p) = let(N=7, E=2.72, R=27, L=8, s = atan2(sin((1-N)*p), R/(E*N) - cos((1-N)*p))) [R*cos(p) - L*cos(p+s) - E*cos(N*p), -R*sin(p) + L*sin(p+s) + E*sin(N*p)];
module hmm_pompe_int() hmm_5(290.2) linear_extrude(height=8, convexity=6) difference() { rotate(90) scale(0.735) polygon([for (i=[0:2:479]) hmm_tro(i*0.75)]); circle(6.05, $fn=28); }
module hmm_pompe_ext() hyc_y(HMM_5 + [0, 2], 290.2) linear_extrude(height=8, convexity=6) difference() { circle(21.6, $fn=fn_mid); rotate(90) scale(0.735) offset(r=1.2, $fn=20) offset(delta=-1.2) difference() { circle(25.2, $fn=fn_mid); for (k=[0:6]) rotate(k*360/7) translate([27, 0]) circle(8, $fn=48); } }

// ================================================================ BORNES ET CÂBLES DE PHASES : [plan y, rayon de paroi]
HMM_YT = 419; HMM_YG = 506.5; HMM_RW = 115;
module hmm_b(y) translate([HMM_2[0], y, HMM_2[1]]) children();
module hmm_phases(y, r0) hmm_b(y) { hyc_bornes_embase(HMM_RW); for (x=HYC_PH) translate([x - 3, -4, r0]) cube([6, 3, HMM_RW - r0 - 5]); }
module hmm_connecteur(y) hmm_b(y) hyc_bornes_connecteur(HMM_RW);
module hmm_cables(y, h) hmm_b(y) { hyc_bornes_cables(HMM_RW, h); hyc_bornes_manchons(HMM_RW); }

// ================================================================ CARTERS (translucides)
module hmm_p(y0, y1) mel_xze(y0, y1 - y0) children();
module hmm_tube(a, y0, y1, r0, r1) hyc_y(a, y0) mel_bague(r0, r1, y1 - y0);
module hmm_c(a, r) translate(a) circle(r, $fn=fn_mid);
module hmm_2d(d) offset(r=d) offset(r=-14, $fn=40) offset(delta=14) { hmm_c(HMM_1, 82); hmm_c(HMM_2, 48); hmm_c(HMM_3, 72); hmm_c(HMM_4, 109); hmm_c(HMM_5, 40); }
HMM_V = concat([for (q=[[HMM_1, 96, [-80, -45]], [HMM_5, 54, [-40, 20, 75]], [HMM_2, 62, [40, 95, 145]], [HMM_3, 86, [165]], [HMM_4, 123, [150, 200, 250, 300, 345]]]) for (t=q[2]) q[0] + q[1]*[cos(t), sin(t)]]);
module hmm_oreilles(r) for (p=HMM_V) translate(p) circle(r, $fn=24);
module hmm_cloche() {
    hmm_p(150, 158) difference() { union() { hmm_c(HMM_1, 150); for (k=[0:8]) translate(HMM_1) rotate(k*40 + 30) translate([150, 0]) circle(11, $fn=24); } hmm_c(HMM_1, 132); for (k=[0:8]) translate(HMM_1) rotate(k*40 + 30) translate([150, 0]) circle(5.2, $fn=20); }
    hmm_p(157.9, 191.2) difference() { hmm_c(HMM_1, 138); hmm_c(HMM_1, 132); hmm_c(HMM_4, 42.1); }
    hmm_p(191, 197.6) difference() { union() { hmm_c(HMM_1, 136); hmm_2d(7); } hmm_c(HMM_1, 24.1); hmm_c(HMM_2, 24.1); hmm_c(HMM_3, 30.1); hmm_c(HMM_4, 42.1); hmm_c(HMM_5, 6.1); }
    hmm_p(197.5, 203) difference() { hmm_2d(7); hmm_2d(0); }
    hmm_p(202.9, 212) difference() { union() { hmm_2d(7); hmm_oreilles(8); } hmm_2d(0); hmm_oreilles(4.2); }
    hmm_tube(HMM_1, 180, 207, 24.1, 30); hmm_tube(HMM_2, 191, 207, 24.1, 29); hmm_tube(HMM_3, 191, 208, 30.1, 35); hmm_tube(HMM_4, 166, 198.5, 42.1, 48);
    for (t=[20, 60, 100, 300]) hmm_1(180) rotate(t) translate([29, -2.5, 0]) cube([104, 5, 14]); }
module hmm_carter() {
    hmm_p(212, 305) difference() { hmm_2d(7); hmm_2d(0); }
    hmm_p(212, 221) difference() { union() { hmm_2d(7); hmm_oreilles(8); } hmm_2d(0); hmm_oreilles(4.2); }
    hmm_p(304, 311) difference() { union() { hmm_2d(7); hmm_c(HMM_2, 115); } hmm_c(HMM_1, 42.1); hmm_c(HMM_2, 36.1); hmm_c(HMM_3, 30.1); hmm_c(HMM_4, 42.1); }
    hmm_p(310.9, 519) difference() { hmm_c(HMM_2, 114.5); hmm_c(HMM_2, 107.7); }
    hmm_p(510, 519) difference() { hmm_boulons(9) hmm_c(HMM_2, 114.5); hmm_c(HMM_2, 107.7); hmm_boulons(4.2); }
    hmm_p(434, 439) difference() { hmm_c(HMM_2, 108); hmm_c(HMM_2, 36.1); }                                     // cloison entre les deux machines
    hmm_tube(HMM_2, 431, 443, 36.1, 42); hmm_tube(HMM_2, 305, 318.95, 36.1, 41); hmm_tube(HMM_1, 299, 311, 42.1, 48); hmm_1(311) cylinder(r=30, h=2, $fn=48); hmm_tube(HMM_1, 310.9, 313, 28, 48); hmm_tube(HMM_3, 303.2, 311, 30.1, 35); hmm_3(310.9) cylinder(r=35, h=2, $fn=48); hmm_tube(HMM_4, 271, 304.5, 42.1, 48);
    for (y=[HMM_YT, HMM_YG]) hmm_b(y) translate([0, 0, HMM_RW - 9]) linear_extrude(height=11.95) difference() { rrect(76, 24, 6); rrect(62, 18, 5); } }
module hmm_boulons(r) { children(); for (k=[0:7]) translate(HMM_2) rotate(k*45 + 22.5) translate([120, 0]) circle(r, $fn=20); }
module hmm_carter_ouvert() difference() { hmm_carter(); for (y=[HMM_YT, HMM_YG]) hmm_b(y) translate([0, 0, 116]) cube([58, 16, 30], center=true); }
module hmm_fond() { hmm_p(520, 526) difference() { hmm_boulons(9) hmm_c(HMM_2, 114.5); hmm_c(HMM_2, 36.1); hmm_boulons(4.2); }
    hmm_tube(HMM_2, 509.5, 526, 36.1, 42); hmm_tube(HMM_2, 525.9, 537, 42, 46); hmm_2(536.9) cylinder(r=46, h=3, $fn=fn_mid); for (k=[0:5]) hmm_2(525.9) rotate(k*60) translate([45, -2.5, 0]) cube([58, 5, 6]); }
module hmm_joint_plan() hmm_p(519, 520) difference() { hmm_boulons(9) hmm_c(HMM_2, 114.5); hmm_c(HMM_2, 107.7); hmm_boulons(4.2); }
module hmm_vis_carters() { for (p=HMM_V) hyc_y(p, 203) rotate([180, 0, 0]) mel_vis(4, 17, 10, 5); for (k=[0:7]) hmm_2(526) rotate(k*45 + 22.5) translate([120, 0, 0]) mel_vis(4, 15, 12, 6); }
module hmm_joint_entree() hmm_1(181) hyc_joint(12, 24, 8);
module hmm_joint_droit() hmm_4(168) hyc_joint(25.9, 42, 9);
module hmm_joint_gauche() hmm_4(303.4) mirror([0, 0, 1]) hyc_joint(25.9, 42, 9);

// ================================================================ LES TROIS MODES : schémas en relief, face vers +X. f = 1 électrique, 2 série, 3 prise directe
HMM_SX = 60; HMM_SK = 1.12;
HMM_SY = [-150, 215, 580]; HMM_SZ = -180;
module hmm_s(f, x=0) translate([HMM_SX + x, HMM_SY[f - 1], HMM_SZ]) scale(HMM_SK) hbi_plan() children();
module hmm_e(h) linear_extrude(height=h, convexity=6) children();
module hmm_txt(t, s) text(t, size=s, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=10);
HMM_SG = [-100, 112]; HMM_SM = [100, 112];                                  // génératrice, machine de traction ; moteur en bas à gauche, roue en bas à droite
module hmm_s_moteur() translate([-100, 0]) { hmm_e(18) difference() { union() { translate([-34, -28]) square([68, 42]); translate([-29, 14]) square([58, 14]); translate([-24, 28]) square([48, 6]); translate([-22, -36]) square([44, 9]); } for (k=[0:3]) translate([-21 + 14*k, 21]) circle(3.4, $fn=20); }
    translate([-14, -8, 17.9]) for (r=[13]) hmm_e(5) { difference() { circle(r, $fn=36); circle(6, $fn=24); } } }
module hmm_s_machine(c) translate(c) { hmm_e(14) difference() { circle(35, $fn=60); circle(27, $fn=60); } hmm_e(10) for (k=[0:11]) rotate(k*30) translate([25, 0]) square([9, 6], center=true); hmm_e(18) circle(20, $fn=48); }
module hmm_s_batterie() translate([0, 112]) { hmm_e(18) rrect(60, 40, 5); for (s=[-1, 1]) translate([s*18, 22]) hmm_e(14) square([10, 7], center=true); }
module hmm_s_plateau(s, d) { translate([s*(d + 4), 0]) hmm_e(16) rrect(8, 52, 2); translate([s*(d + 7.9 + (58 - d)/2), 0, 4]) hmm_e(8) square([58 - d + 0.2, 9], center=true); }   // arbre + disque
module hmm_s_roue_jante() translate([100, 0]) { hmm_e(14) difference() { circle(24, $fn=48); for (k=[0:4]) rotate(k*72) translate([14, 0]) circle(5.6, $fn=20); } }
module hmm_s_roue_pneu() translate([100, 0]) hmm_e(18) difference() { circle(35, $fn=60); circle(24, $fn=60); }
module hmm_s_arbre(x) translate([x, 57]) translate([0, 0, 2]) hmm_e(5) square([7, 44], center=true);
function hmm_jeu(f) = f == 3 ? 0.05 : 9;
module hmm_s_orange(f) { if (f > 1) hmm_s(f) { hmm_s_moteur(); hmm_s_plateau(-1, hmm_jeu(f)); }
    if (f == 2) hmm_s(f) translate([-100, 38, 8]) hmm_e(8) rotate(90) hbi_fleche(38, 13);
    if (f == 3) hmm_s(f) { translate([-62, 0, 12.2]) hmm_e(8) hbi_fleche(48, 14); hmm_s_arbre(-100); } }
module hmm_s_gris(f) hmm_s(f) { if (f == 1) { hmm_s_moteur(); hmm_s_plateau(-1, hmm_jeu(f)); hmm_s_arbre(-100); } if (f != 2) hmm_s_machine(HMM_SG); if (f == 3) { hmm_s_machine(HMM_SM); hmm_s_batterie(); } }
module hmm_s_bleu(f) hmm_s(f) { if (f == 2) { hmm_s_machine(HMM_SG); translate([-64, 112, 5]) hmm_e(8) hbi_fleche(33, 12); } hmm_s_machine(HMM_SM); hmm_s_batterie(); translate([31, 112, 5]) hmm_e(8) hbi_fleche(33, 12); }
module hmm_s_vert(f) hmm_s(f) { hmm_s_roue_jante(); hmm_s_plateau(1, hmm_jeu(f)); if (f < 3) translate([100, 76, 8]) hmm_e(8) rotate(-90) hbi_fleche(39, 13); else { translate([13, 0, 12.2]) hmm_e(8) hbi_fleche(50, 14); hmm_s_arbre(100); } }
module hmm_s_pneu(f) hmm_s(f) hmm_s_roue_pneu();
module hmm_s_croix() hmm_s(1) translate([-100, 0, 23.2]) hmm_e(5) for (a=[45, -45]) rotate(a) square([92, 9], center=true);
module hmm_s_lettres(f) hmm_s(f) { translate([HMM_SG[0], 112, 17.9]) hmm_e(1.6) hmm_txt("G", 21); translate([HMM_SM[0], 112, 17.9]) hmm_e(1.6) hmm_txt("M", 21); translate([0, 112, 17.9]) hmm_e(1.6) { translate([-18, 4]) hmm_txt("+", 20); translate([18, 4]) hmm_txt("–", 20); } }
HMM_ST = [["ÉLECTRIQUE", "batterie seule"], ["SÉRIE", "le moteur fait du courant"], ["PRISE DIRECTE", "embrayage fermé"]];
module hmm_s_plaque(f) hmm_s(f, -4) translate([0, -80]) hmm_e(4) rrect(298, 66, 8);
module hmm_s_texte(f) hmm_s(f, -0.05) hmm_e(1.6) { translate([0, -66]) hmm_txt(HMM_ST[f - 1][0], 22); translate([0, -94]) hmm_txt(HMM_ST[f - 1][1], 17.5); }

// ================================================================ BOÎTE À CRABOTS (autre conception) : deux pignons fous menés par la machine, baladeur, arbre lié aux roues
// g = 0 point mort, 1 rapport engagé. Arbre de la machine en haut (20 et 26 dents), arbre des pignons fous en bas (40 et 34 dents), module 2,5, entraxe 75.
HMM_KY = [890, 1112]; HMM_KZ = -100; HMM_KK = 1.45;
module hmm_k(g) translate([HMM_SX, HMM_KY[g], HMM_KZ]) scale(HMM_KK) rotate([-90, 0, 0]) children();                    // +Z local vers +Y, +Y local vers le bas
function hmm_kb(g) = g == 1 ? -13.2 : 0;                                    // course du baladeur
module hmm_k_dents(da, ph, h) for (k=[0:5]) rotate(k*60 + ph) linear_extrude(height=h) polygon([25*[cos(da), -sin(da)], 38*[cos(da), -sin(da)], [38, 0], 38*[cos(da), sin(da)], 25*[cos(da), sin(da)], [25, 0]]);   // six crabots
module hmm_k_roue(z, bore, ph, s) let(r = z*1.25, rb = r*cos(HYC_AT)) linear_extrude(height=18, twist=hyc_torsion(z, 2.5, 18, s), slices=1, convexity=8) difference() { polygon(hyc_contour(z, rb, 90/z - HYC_JEU/r*180/PI + mel_inv(HYC_AT), r + 2.375, r - 3, ph)); circle(bore, $fn=40); }
module hmm_k_fous(g) hmm_k(g) for (q=[[-52, 40, 20, -34.05], [34, 34, 26, 23.95]]) { translate([0, 0, q[0]]) hmm_k_roue(q[1], 17, hyc_phase(q[2], 0, 90, q[1]), 1); translate([0, 0, q[3]]) hmm_k_dents(13, 0, 10.1); }
module hmm_k_moteur(g) hmm_k(g) translate([0, -75, 0]) { difference() { translate([0, 0, -62]) cylinder(r=16, h=124, $fn=40); translate([0, 0, -64]) cylinder(r=10, h=130, $fn=32); } translate([0, 0, -52]) hmm_k_roue(20, 15.9, 0, -1); translate([0, 0, 34]) hmm_k_roue(26, 15.9, 0, -1); }
module hmm_k_arbre(g) hmm_k(g) { translate([0, 0, -62]) cylinder(r=16.8, h=124, $fn=40); translate([0, 0, -15.5]) hyc_cannelures(22, 31, 16); }
module hmm_k_baladeur(g) hmm_k(g) translate([0, 0, hmm_kb(g)]) { difference() { hyc_revolution([[19, -9], [44, -9], [44, -4], [38, -4], [38, 4], [44, 4], [44, 9], [19, 9]], 60); translate([0, 0, -20]) hyc_cannelures(22, 40, 16, 0.25); }
    for (s=[0, 1]) mirror([0, 0, s]) translate([0, 0, 8.9]) hmm_k_dents(13, 30, 11.1); }
module hmm_k_fourchette(g) hmm_k(g) translate([0, 0, hmm_kb(g) - 3.8]) linear_extrude(height=7.6, convexity=6) { difference() { circle(50, $fn=60); circle(38.4, $fn=60); translate([-60, -62]) square([120, 62]); } translate([-8, 48]) square([16, 19]); }
module hmm_k_axe(g) hmm_k(g) translate([0, 74, -62]) cylinder(r=7.5, h=124, $fn=32);
module hmm_kt(x=0) translate([HMM_SX + x, (HMM_KY[0] + HMM_KY[1])/2, HMM_SZ]) scale(HMM_SK) hbi_plan() children();
module hmm_k_plaque() hmm_kt(-4) translate([0, -80]) hmm_e(4) rrect(396, 66, 8);
module hmm_k_texte() hmm_kt(-0.05) hmm_e(1.6) { translate([0, -66]) hmm_txt("BOÎTE À CRABOTS", 22); translate([-99, -94]) hmm_txt("point mort", 17.5); translate([99, -94]) hmm_txt("rapport engagé", 17.5); }
module hmm_bidon() translate([60, -200, 5]) rotate(55) scale(0.85) translate([-430, -330, -150]) children();                       // bidon de hybride_epicycloidal
module hmm_huile() hmm_bidon() hep_huile();  module hmm_huile_bouchon() hmm_bidon() hep_huile_bouchon();  module hmm_huile_etiquette() hmm_bidon() hep_huile_etiquette();
