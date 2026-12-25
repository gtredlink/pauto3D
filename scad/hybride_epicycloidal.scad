// Thème HYBRIDE À TRAIN ÉPICYCLOÏDAL : transmission à répartition de puissance, deux machines électriques sur axes parallèles.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut. Tous les arbres sont parallèles à Y.
// Même architecture que vehicule_hybride.scad : moteur thermique à droite, train épicycloïdal et machine 1 dans l'axe du
// vilebrequin, machine 2 au-dessus et en arrière, arbre intermédiaire, différentiel en bas en arrière.
// Liaisons : moteur thermique -> amortisseur -> arbre d'entrée -> PORTE-SATELLITES ; machine 1 -> SOLEIL ;
// COURONNE = roue de sortie (65) -> roue intermédiaire (53) <- pignon de la machine 2 (17) ; pignon d'attaque (21) -> différentiel (73).
// Dents : soleil 30, satellites 23, couronne 78 (denture à déport, entraxe commun) ; montage : (30 + 78) / 4 = 27, entier.
// Vitesses : n(soleil) = 3,6 n(porte-satellites) - 2,6 n(couronne). Sources : docs/refonte/HYBRIDES.md et manifeste.
// Pièces en position montée ; l'éclaté est fait par le visualiseur.
include <hybride_commun.scad>

// ---------------------------------------------------------------- dents, modules, axes [x, z]
HEP_Z = [30, 23, 78, 4]; HEP_M = 1.75; HEP_E = hyc_epi(HEP_Z, HEP_M);       // train épicycloïdal
HEP_ZC = 65; HEP_ZI = 53; HEP_Z2 = 17; HEP_MC = 2.5;                       // sortie, intermédiaire, machine 2
HEP_ZA = 21; HEP_ZD = 73; HEP_MD = 2.9;                                    // attaque, différentiel
HEP_V = [250, 395];                                                        // vilebrequin, train épicycloïdal, machine 1
HEP_I = HEP_V + HEP_MC*(HEP_ZC + HEP_ZI)/2*[cos(160), sin(160)];           // arbre intermédiaire
HEP_2 = HEP_I + HEP_MC*(HEP_ZI + HEP_Z2)/2*[cos(115), sin(115)];           // machine 2
HEP_D = HEP_I + HEP_MD*(HEP_ZA + HEP_ZD)/2*[cos(265), sin(265)];           // différentiel
assert(hyc_epi_ok(HEP_Z), "satellites équidistants impossibles");
for (k=[1:3]) let(d = (hyc_epi_cour(HEP_Z, k) - hyc_epi_cour(HEP_Z, 0))*HEP_Z[2]/360) assert(abs(d - round(d)) < 1e-6, "la couronne n'engrène pas sur tous les satellites");
echo(entraxe=HEP_E[0], raison=HEP_Z[2]/HEP_Z[0], reduction_couronne=HEP_ZI/HEP_ZC*HEP_ZD/HEP_ZA, reduction_m2=HEP_ZI/HEP_Z2*HEP_ZD/HEP_ZA, axes=[HEP_I, HEP_2, HEP_D]);
// plans (y)
HEP_YB = 214; HEP_YA = 250; HEP_L = 28;                                    // plan du pignon d'attaque, plan du train épicycloïdal, largeur de denture
HEP_YS = 339; HEP_LS = 60;                                                 // empilage des stators
HEP_R1 = [90, 62, 61.2]; HEP_R2 = [107.5, 70.9, 70.2];                     // machines : extérieur et alésage du stator, rotor
// phases : la roue de sortie fixe toutes les autres
HEP_PI = hyc_phase(HEP_ZC, 0, hyc_dir(HEP_V, HEP_I), HEP_ZI);
HEP_P2 = hyc_phase(HEP_ZI, HEP_PI, hyc_dir(HEP_I, HEP_2), HEP_Z2);
HEP_PD = hyc_phase(HEP_ZA, 0, hyc_dir(HEP_I, HEP_D), HEP_ZD);
HEP_TE = 30*hyc_torsion(HEP_Z[0], HEP_M, 22, 1);                           // torsion x dents : identique pour les roues du train
module hep_v(y=0) hyc_y(HEP_V, y) children();  module hep_i(y=0) hyc_y(HEP_I, y) children();
module hep_2(y=0) hyc_y(HEP_2, y) children();  module hep_d(y=0) hyc_y(HEP_D, y) children();

// ================================================================ TRAIN ÉPICYCLOÏDAL (z = 0 : début des dentures, côté moteur thermique)
module hep_l_soleil(h=68) { hyc_epi_dent(HEP_E, HEP_Z, 0, 22, 8, 0, HEP_TE);
    translate([0, 0, 21.9]) difference() { cylinder(r=16, h=h - 48, $fn=48); translate([0, 0, -1]) cylinder(r=8, h=h, $fn=32); }
    if (h > 50) translate([0, 0, h - 26.2]) difference() { hyc_cannelures(12.5, 26, 20); translate([0, 0, -1]) cylinder(r=8, h=h, $fn=32); } }
module hep_l_satellites() for (k=[0:3]) rotate(k*90) translate([HEP_E[0], 0, 0]) rotate(-k*90) hyc_epi_dent(HEP_E, HEP_Z, 1, 22, 9.6, hyc_epi_sat(HEP_Z, k), -HEP_TE);
module hep_l_aiguilles() for (k=[0:3]) rotate(k*90) translate([HEP_E[0], 0, 0.8]) for (i=[0:15]) rotate(i*22.5) translate([8.05, 0, 0]) cylinder(r=1.45, h=20.4, $fn=8);
module hep_l_croix(r) { circle(24, $fn=48); for (k=[0:3]) rotate(k*90) hull() { translate([HEP_E[0], 0]) circle(r, $fn=36); circle(15, $fn=36); } }
module hep_l_porte() {                                                      // moyeu et axes de satellites
    translate([0, 0, -8]) linear_extrude(height=6, convexity=6) difference() { union() { hep_l_croix(11); difference() { circle(57, $fn=fn_mid); circle(47, $fn=fn_mid); } } circle(5.2, $fn=32); }
    for (k=[0:3]) rotate(k*90) translate([HEP_E[0], 0, -2.1]) cylinder(r=6.4, h=29, $fn=28); }
module hep_l_flasque() translate([0, 0, 23.4]) linear_extrude(height=3.4, convexity=6) difference() { circle(57, $fn=fn_mid); circle(35, $fn=fn_mid); for (k=[0:3]) rotate(k*90) translate([HEP_E[0], 0]) circle(6.5, $fn=28); }
module hep_l_arbre() translate([0, 0, -82]) {                               // arbre d'entrée, cannelé dans le moyeu de l'amortisseur
    hyc_cannelures(11, 24, 20); difference() { translate([0, 0, 23.9]) cylinder(r=12, h=50.2, $fn=40); translate([0, 0, 52]) cylinder(r=5.2, h=40, $fn=24); } }
module hep_l_couronne(w=22) hyc_epi_couronne(HEP_E, HEP_Z, w, 74, hyc_epi_cour(HEP_Z, 0), -HEP_TE);
module hep_l_sortie() hyc_roue(HEP_ZC, HEP_MC, HEP_L, 74.02, 0, hyc_torsion(HEP_ZC, HEP_MC, HEP_L, 1));

module hep_soleil() hep_v(HEP_YA) hep_l_soleil();
module hep_satellites() hep_v(HEP_YA) hep_l_satellites();
module hep_aiguilles() hep_v(HEP_YA) hep_l_aiguilles();
module hep_flasque() hep_v(HEP_YA) hep_l_flasque();
module hep_porte() hep_v(HEP_YA) { hep_l_porte(); hep_l_arbre(); }
module hep_couronne() hep_v(HEP_YA) hep_l_couronne();
module hep_sortie() hep_v(HEP_YA) hep_l_sortie();
module hep_sortie_moyeu() hep_v(HEP_YA) {                                   // manchon vers le roulement, roue de verrou de stationnement
    translate([0, 0, 27.9]) mel_bague(70.2, 76, 15.1);
    translate([0, 0, 22.1]) mel_bague(70.6, 75, 6);
    translate([0, 0, 31]) linear_extrude(height=9, convexity=6) difference() { union() { circle(78, $fn=fn_mid); for (k=[0:17]) rotate(k*20 + HEP_PK) polygon([[77, -7.5], [85, -5], [85, 5], [77, 7.5]]); } circle(75, $fn=fn_mid); } }
module hep_roulement_couronne() hep_v(281) hyc_billes(48, 70, 12);
module hep_butees() hep_v(0) for (y=[HEP_YA - 1.9, HEP_YA + 22.2]) translate([0, 0, y]) { linear_extrude(height=1.8, convexity=4) difference() { circle(24, $fn=48); circle(17.5, $fn=48); } }

// détail agrandi deux fois : le même train, face au lecteur, vu du côté de la machine 1
HEP_LP = [560, -70, 90];
module hep_loupe() translate(HEP_LP) rotate([0, 0, -43]) rotate([0, 66, 0]) rotate(20) scale(2) translate([0, 0, -11]) children();
module hep_loupe_soleil() hep_loupe() hep_l_soleil(50);
module hep_loupe_satellites() hep_loupe() hep_l_satellites();
module hep_loupe_porte() hep_loupe() { hep_l_porte(); translate([0, 0, -22]) cylinder(r=12, h=15, $fn=40); }
module hep_loupe_couronne() hep_loupe() hep_l_couronne();
module hep_loupe_sortie() hep_loupe() hyc_roue(HEP_ZC, HEP_MC, 22, 74.02, 0, hyc_torsion(HEP_ZC, HEP_MC, 22, 1));

// ================================================================ ARBRE INTERMÉDIAIRE, PIGNON DE LA MACHINE 2, DIFFÉRENTIEL
module hep_inter_roue() hep_i(HEP_YA) hyc_roue(HEP_ZI, HEP_MC, HEP_L, 54, HEP_PI, hyc_torsion(HEP_ZI, HEP_MC, HEP_L, -1));
module hep_inter_arbre() hep_i(0) { translate([0, 0, 196]) cylinder(r=14, h=101, $fn=40); translate([0, 0, 209]) cylinder(r=17, h=74, $fn=40);
    translate([0, 0, HEP_YA + 9]) linear_extrude(height=10, convexity=6) difference() { circle(54.2, $fn=fn_mid); for (k=[0:5]) rotate(k*60) translate([36, 0]) circle(10, $fn=28); } }
module hep_attaque() hep_i(HEP_YB) hyc_roue(HEP_ZA, HEP_MD, HEP_L, 16.9, 0, hyc_torsion(HEP_ZA, HEP_MD, HEP_L, -1));
module hep_pignon2() hep_2(HEP_YA) hyc_roue(HEP_Z2, HEP_MC, HEP_L, 11.9, HEP_P2, hyc_torsion(HEP_Z2, HEP_MC, HEP_L, 1));
module hep_pignon2_arbre() hep_2(0) { translate([0, 0, 237]) cylinder(r=12, h=55, $fn=40); translate([0, 0, 291.9]) hyc_cannelures(12.5, 26, 20); }
module hep_roulements() { hep_v(196) hyc_billes(12, 24, 12); for (y=[196, 284]) hep_i(y) hyc_billes(14, 30, 12); for (y=[238, 281]) hep_2(y) hyc_billes(12, 26, 10); }
module hep_diff_couronne() hep_d(HEP_YB) hyc_roue(HEP_ZD, HEP_MD, HEP_L, 82, HEP_PD, hyc_torsion(HEP_ZD, HEP_MD, HEP_L, 1));
module hep_diff_boitier() hep_d(0) hyc_diff_boitier(186, 230, 291, 207, 97);
module hep_diff_vis() hep_d(207) for (k=[0:9]) rotate(k*36) translate([90, 0, 0]) rotate([180, 0, 0]) mel_vis(4, 20, 11, 3.3);
module hep_diff_pignons() hep_d(0) hyc_diff_pignons(230);
module hep_diff_roulements() { hep_d(186) hyc_billes(27, 42, 14); hep_d(277) hyc_billes(27, 42, 14); }

// ================================================================ AMORTISSEUR DE TORSION ET VOLANT (côté moteur thermique)
HEP_RV = 112;
module hep_volant() hep_v(0) { translate([0, 0, 150]) linear_extrude(height=9, convexity=6) difference() { circle(118, $fn=fn_mid); circle(17, $fn=36); for (k=[0:7]) rotate(k*45) translate([34, 0]) circle(5, $fn=16); }
    translate([0, 0, 140]) difference() { cylinder(r=44, h=10.1, $fn=48); translate([0, 0, -1]) cylinder(r=17, h=13, $fn=36); }
    for (k=[0:7]) rotate(k*45) translate([34, 0, 158.9]) hex(13, 2); }
module hep_limiteur() hep_v(159) hyc_limiteur(HEP_RV);
module hep_garniture() hep_v(159) hyc_amortisseur_garniture(HEP_RV);
module hep_amortisseur() hep_v(159) hyc_amortisseur_toles(HEP_RV);
module hep_amortisseur_moyeu() hep_v(159) hyc_amortisseur_moyeu(HEP_RV, 11);
module hep_amortisseur_ressorts() hep_v(159) hyc_amortisseur_ressorts(HEP_RV);
module hep_limiteur_vis() hep_v(161.5) for (k=[0:5]) rotate(k*60) translate([HEP_RV - 2.7, 0, 0]) cylinder(r=2.6, h=3, $fn=6);
module hep_roue_libre() hep_v(0) { translate([0, 0, 180]) hyc_roue_libre(12.5, 34, 14); }

// ================================================================ MACHINES ÉLECTRIQUES
module hep_m_arbre() difference() { hyc_revolution([[8.5, 298], [20, 298], [20, 316], [30, 322], [30, 408], [26, 412], [20, 416], [20, 447], [8.5, 447]]); translate([0, 0, 297]) hyc_cannelures(12.5, 24, 20, 0.1); }
module hep_m1_toles() hep_v(HEP_YS) hyc_stator_dents_toles(HEP_R1[0], HEP_R1[1], HEP_LS, 12, 15);
module hep_m1_bobines() hep_v(HEP_YS) hyc_stator_dents_bobines(HEP_R1[0], HEP_R1[1], HEP_LS, 12, 15);
module hep_m1_rotor() hep_v(HEP_YS) hyc_rotor_toles(HEP_R1[2], 30, HEP_LS);
module hep_m1_aimants() hep_v(HEP_YS) hyc_rotor_aimants(HEP_R1[2], HEP_LS);
module hep_m1_arbre() hep_v() hep_m_arbre();
module hep_m2_toles() hep_2(HEP_YS) hyc_stator48_toles(HEP_R2[0], HEP_R2[1], HEP_LS);
module hep_m2_bobines() hep_2(HEP_YS) hyc_stator48_bobinage(HEP_R2[1], HEP_LS);
module hep_m2_rotor() hep_2(HEP_YS) hyc_rotor_toles(HEP_R2[2], 30, HEP_LS);
module hep_m2_aimants() hep_2(HEP_YS) hyc_rotor_aimants(HEP_R2[2], HEP_LS);
module hep_m2_arbre() hep_2() hep_m_arbre();
module hep_m_roulements(a) hyc_y(a, 0) { translate([0, 0, 302]) hyc_billes(20, 36, 12); translate([0, 0, 434]) hyc_billes(20, 36, 12); }
module hep_resolveur(a) hyc_y(a, 424) { hyc_resolveur_rotor(20); hyc_resolveur_stator(20); }
module hep_resolveur_bobines(a) hyc_y(a, 424) hyc_resolveur_dents(20);

// ---------------------------------------------------------------- bornes et câbles de phases : [axe, angle monde de sortie, rayon de paroi]
HEP_B1 = [HEP_V, 62, 97]; HEP_B2 = [HEP_2, 72, 115]; HEP_YP = 414;
module hep_b(b) translate([b[0][0], HEP_YP, b[0][1]]) rotate([0, 90 - b[1], 0]) children();
module hep_phases(b, r0) hep_b(b) { hyc_bornes_embase(b[2]); for (x=HYC_PH) translate([x - 3, -4, r0]) cube([6, 3, b[2] - r0 - 5]); }
module hep_connecteur(b) hep_b(b) hyc_bornes_connecteur(b[2]);
module hep_cables(b, h) hep_b(b) { hyc_bornes_cables(b[2], h); hyc_bornes_manchons(b[2]); }

// ================================================================ CARTERS
module hep_2d_vis(a, r, n, d=0) for (k=[0:n-1]) translate(a) rotate(k*360/n + d) translate([r, 0]) children();
module hep_2d_train(d) offset(r=d) offset(r=-14, $fn=40) offset(delta=14) { translate(HEP_V) circle(90, $fn=fn_mid); translate(HEP_I) circle(72, $fn=fn_mid); translate(HEP_2) circle(48, $fn=48); translate(HEP_D) circle(112, $fn=fn_mid); }
module hep_2d_machines(d) { if (d > 5) intersection() { hull() { translate(HEP_V) circle(40); translate(HEP_2) circle(40); } difference() { translate((HEP_V + HEP_2)/2) circle(60); translate(HEP_V) circle(HEP_R1[0] + 2); translate(HEP_2) circle(HEP_R2[0] + 2); } } translate(HEP_V) circle(HEP_R1[0] + 0.3 + d, $fn=fn_hi); translate(HEP_2) circle(HEP_R2[0] + 0.3 + d, $fn=fn_hi); }
module hep_p(y0, y1) mel_xze(y0, y1 - y0) children();                       // profil XZ entre deux plans
module hep_tube(a, y0, y1, r0, r1) hyc_y(a, y0) mel_bague(r0, r1, y1 - y0);
HEP_VT = concat([for (t=[35, -5, -45]) HEP_V + 104*[cos(t), sin(t)]], [for (t=[60, 110, 160]) HEP_2 + 62*[cos(t), sin(t)]], [HEP_I + 87*[cos(190), sin(190)]], [for (t=[165, 215, 265, 315]) HEP_D + 126*[cos(t), sin(t)]]);
HEP_VC = concat([for (t=[20, -30, -80, -130]) HEP_V + 104*[cos(t), sin(t)]], [for (t=[40, 100, 145, 190, 235]) HEP_2 + 121*[cos(t), sin(t)]]);
module hep_cloche() {                                                       // carter côté moteur thermique : cloche, paroi, paliers
    hep_p(150, 158) difference() { union() { translate(HEP_V) circle(150, $fn=fn_mid); hep_2d_vis(HEP_V, 150, 9, 30) circle(11, $fn=24); } translate(HEP_V) circle(132, $fn=fn_mid); hep_2d_vis(HEP_V, 150, 9, 30) circle(5.2, $fn=20); }
    hep_p(157.9, 203) difference() { translate(HEP_V) circle(138, $fn=fn_mid); translate(HEP_V) circle(132, $fn=fn_mid); translate(HEP_D) circle(42.1, $fn=48); translate(HEP_I) circle(30.1, $fn=48); }
    hep_p(196, 203) difference() { union() { translate(HEP_V) circle(136, $fn=fn_mid); hep_2d_train(7); } translate(HEP_V) circle(24.1, $fn=48); translate(HEP_I) circle(30.1, $fn=48); translate(HEP_2) circle(20, $fn=40); translate(HEP_D) circle(42.1, $fn=48); }
    hep_p(202.9, 212) difference() { union() { hep_2d_train(7); for (p=HEP_VT) translate(p) circle(9, $fn=24); } hep_2d_train(0); for (p=HEP_VT) translate(p) circle(4.2, $fn=16); }
    hep_tube(HEP_V, 183, 208, 24.1, 30); hep_tube(HEP_I, 192, 208, 30.1, 36); hep_i(191) cylinder(r=36, h=3, $fn=48);
    hep_tube(HEP_2, 202, 249, 26.1, 31); hep_tube(HEP_D, 172, 201, 42.1, 48); hep_p(196, 203) translate(HEP_2) circle(30, $fn=40);
    for (t=[100, 220, 280, 340]) hep_v(183) rotate(t) translate([29, -2.5, 0]) cube([104, 5, 14]);
}
module hep_carter() {                                                       // carter principal : logement des pignons, cloison, logements des machines
    for (s=[[212, 241.5, 0], [241.4, 258.5, 1], [258.4, 279, 0], [278.9, 292, 2], [291.9, 293.5, 0]]) hep_p(s[0], s[1]) difference() { hep_2d_train(7); hep_2d_train(0);   // passages des bouchons et du poussoir
        if (s[2] == 1) for (p=HEP_BO) translate([p[0][0], p[0][2]]) rotate(p[1][0]) square(p[1][0] > 0 ? [18, 30] : [30, 18], center=true); if (s[2] == 2) translate(HEP_V) rotate(HEP_AV) translate([97, 0]) square([30, 12.4], center=true); }
    hep_p(212, 221) difference() { union() { hep_2d_train(7); for (p=HEP_VT) translate(p) circle(9, $fn=24); } hep_2d_train(0); for (p=HEP_VT) translate(p) circle(4.2, $fn=16); }
    hep_p(293.4, 299) difference() { union() { hep_2d_train(7); hep_2d_machines(6.5); } translate(HEP_V) circle(36.1, $fn=48); translate(HEP_I) circle(30.1, $fn=48); translate(HEP_2) circle(26.1, $fn=48); translate(HEP_D) circle(42.1, $fn=48); }
    hep_p(298.9, 440) difference() { hep_2d_machines(6.5); hep_2d_machines(0); for (b=[HEP_B1, HEP_B2]) translate(b[0]) rotate(b[1] - 90) translate([-29, 60]) square([58, 80]); }
    hep_p(298.9, 402) intersection() { difference() { hep_2d_machines(6.5); hep_2d_machines(0); } for (b=[HEP_B1, HEP_B2]) translate(b[0]) rotate(b[1] - 90) translate([-30, 60]) square([60, 80]); }
    hep_p(431, 440) difference() { union() { hep_2d_machines(6.5); for (p=HEP_VC) translate(p) circle(9, $fn=24); } hep_2d_machines(0); for (p=HEP_VC) translate(p) circle(4.2, $fn=16); }
    for (y=[312, 340, 368]) for (a=[[HEP_V, HEP_R1[0]], [HEP_2, HEP_R2[0]]]) hep_tube(a[0], y, y + 4, a[1] + 3, a[1] + 10);
    hep_tube(HEP_V, 282, 316, 36.1, 47.8); hep_tube(HEP_I, 284, 300, 30.1, 36); hep_i(297.2) cylinder(r=36, h=3, $fn=48);
    hep_tube(HEP_2, 281, 300, 26.1, 32); hep_tube(HEP_2, 296, 316, 36.1, 42); hep_tube(HEP_D, 277, 309, 42.1, 48);
}
module hep_fond() {                                                         // couvercle d'extrémité : paliers arrière, corps de pompe
    hep_p(441, 447) difference() { union() { hep_2d_machines(6.5); for (p=HEP_VC) translate(p) circle(9, $fn=24); } translate(HEP_V) circle(36.1, $fn=48); translate(HEP_2) circle(36.1, $fn=48); for (p=HEP_VC) translate(p) circle(4.2, $fn=16); }
    for (a=[HEP_V, HEP_2]) { hep_tube(a, 432, 447, 36.1, 42); for (k=[0:2]) hyc_y(a, 430.2) rotate(k*120 + 30) translate([38.6, 0, 0]) cylinder(r=2.4, h=12, $fn=14); }
    hep_2(447.1) cylinder(r=60, h=4, $fn=fn_mid); for (k=[0:5]) hep_2(446.9) rotate(k*60) translate([56, -2.5, 0]) cube([46, 5, 7]);
    hep_p(446.9, 451) difference() { translate(HEP_V) circle(42, $fn=48); translate(HEP_V) circle(9, $fn=32); }
    hep_p(450.9, 463) difference() { translate(HEP_V) circle(36, $fn=48); translate(HEP_V + [0, 2]) circle(24.1, $fn=fn_mid); translate(HEP_V) for (k=[0:4]) rotate(-k*72 - 20) translate([30.5, 0]) circle(2.6, $fn=14); }
}
module hep_joints_plan() { hep_p(440, 441) difference() { hep_2d_machines(6.5); hep_2d_machines(0); } }
module hep_vis_carters() { for (p=HEP_VT) hyc_y(p, 203) rotate([180, 0, 0]) mel_vis(4, 18, 12, 6); for (p=HEP_VC) hyc_y(p, 447) mel_vis(4, 15, 12, 6); }

// ================================================================ POMPE À HUILE, JOINTS, BOUCHONS, VERROU, HUILE
module hep_pompe_int() hep_v(451.1) linear_extrude(height=11.8, convexity=6) difference() { rotate(90) scale(0.735) polygon([for (i=[0:2:479]) lub_t(i*0.75)]); circle(5.1, $fn=28); }
function lub_t(p) = let(N=7, E=2.72, R=27, L=8, s = atan2(sin((1-N)*p), R/(E*N) - cos((1-N)*p)))
    [R*cos(p) - L*cos(p+s) - E*cos(N*p), -R*sin(p) + L*sin(p+s) + E*sin(N*p)];
module hep_pompe_ext() hyc_y(HEP_V + [0, 2], 451.1) linear_extrude(height=11.8, convexity=6) difference() { circle(24, $fn=fn_mid);
    rotate(90) scale(0.735) offset(r=1.2, $fn=20) offset(delta=-1.2) difference() { circle(25.2, $fn=fn_mid); for (k=[0:6]) rotate(k*360/7) translate([27, 0]) circle(8, $fn=48); } }
module hep_pompe_arbre() hep_v(0) { translate([0, 0, 226]) cylinder(r=5, h=237, $fn=28); }
module hep_pompe_couvercle() { hep_v(463) linear_extrude(height=5) difference() { circle(36, $fn=48); for (k=[0:4]) rotate(k*72 + 20) translate([30.5, 0]) circle(2.6, $fn=14); } }
module hep_pompe_vis() hep_v(468) for (k=[0:4]) rotate(k*72 + 20) translate([30.5, 0, 0]) mel_vis(2.5, 14, 8, 4);
module hep_joint_entree() hep_v(184) hyc_joint(12, 24, 8);
module hep_joint_droit() hep_d(174) hyc_joint(25.9, 42, 9);
module hep_joint_gauche() hep_d(308) mirror([0, 0, 1]) hyc_joint(25.9, 42, 9);
module hep_bouchons() { for (p=HEP_BO) translate(p[0]) rotate(p[1]) { translate([0, 0, 1.5]) { cylinder(r=14, h=2, $fn=28); difference() { translate([0, 0, 1.9]) cylinder(r=10.5, h=7, $fn=28); translate([0, 0, 4]) hex(10, 8); } } translate([0, 0, -12]) cylinder(r=8.9, h=14, $fn=24); } }
module hep_bouchons_joints() for (p=HEP_BO) translate(p[0]) rotate(p[1]) mel_bague(9, 13.5, 1.5);
HEP_BO = [[[HEP_D[0], 250, HEP_D[1] - 124], [180, 0, 0]], [[HEP_D[0] - 124, 250, HEP_D[1]], [0, -90, 0]]];      // vidange dessous, remplissage à l'arrière
module hep_bossage_bornes() for (b=[HEP_B1, HEP_B2]) hep_b(b) translate([0, 0, b[2] - 9]) linear_extrude(height=11.95) difference() { rrect(76, 24, 6); rrect(62, 18, 5); }   // portée des connecteurs de phases
module hep_bossages() for (p=HEP_BO) translate(p[0]) rotate(p[1]) translate([0, 0, -11]) mel_bague(9, 15, 11);
HEP_PK = 25; HEP_AV = 25;                                                   // roue de verrou, direction du poussoir (angle monde)
function hep_vr(r, a=HEP_AV) = [HEP_V[0] + r*cos(a), 285.5, HEP_V[1] + r*sin(a)];
module hep_verrou() translate(hep_vr(105)) rotate([0, 90 - HEP_AV, 0]) { rcyl(22, 42, 4); translate([0, -26, 16]) rbox([38, 44, 28], 5); translate([0, -50, 16]) difference() { rbox([22, 14, 18], 3); translate([0, -4, 0]) rbox([17, 12, 13], 2); }
    for (s=[-1, 1]) { translate([s*26, 0, 0]) cylinder(r=8, h=5, $fn=20); translate([s*20, 0, 2.5]) cube([16, 12, 5], center=true); translate([s*26, 0, 4.9]) cylinder(r=5.5, h=4.5, $fn=6); } }
module hep_verrou_bossage() between(hep_vr(92), hep_vr(105)) difference() { union() { cylinder(r=16, h=13, $fn=32); hull() for (s=[-1, 1]) rotate(0) translate([0, 0, 7]) cylinder(r=16, h=6, $fn=32); } translate([0, 0, -1]) cylinder(r=6.2, h=20, $fn=24); }
module hep_verrou_poussoir() between(hep_vr(87.2), hep_vr(107)) { cylinder(r1=3, r2=5.6, h=5, $fn=24); translate([0, 0, 4.9]) cylinder(r=5.6, h=14.9, $fn=24); }
HEP_H = [430, 330, 150];
module hep_huile() translate(HEP_H) { linear_extrude(height=190) rrect(105, 62, 13); translate([26, 0, 189.9]) cylinder(r=15, h=14, $fn=28); }
module hep_huile_bouchon() translate(HEP_H + [26, 0, 204]) cylinder(r=18, h=17, $fn=28);
module hep_huile_etiquette() translate(HEP_H + [0, -31.2, 95]) rotate([90, 0, 0]) { linear_extrude(height=0.8) difference() { rrect(86, 96, 5); translate([0, 14]) text("HUILE", size=15, halign="center", font="Liberation Sans:style=Bold"); translate([0, -6]) text("TRANSMISSION", size=7.6, halign="center", font="Liberation Sans:style=Bold"); translate([0, -20]) text("HYBRIDE", size=10, halign="center", font="Liberation Sans:style=Bold"); } }

// ---------------------------------------------------------------- contexte : départs des arbres de transmission
module hep_cardans() for (c=[[100, 73, 172, 12.2], [308, 60, 296, 12.2]]) { hep_d(c[0]) cylinder(r=20, h=c[1], $fn=36); hep_d(c[2]) cylinder(r=25.9, h=c[3], $fn=48); }
