// Thème BOÎTE À VARIATION CONTINUE (CVT) : convertisseur, inverseur, variateur à courroie métallique poussée, réducteur et différentiel.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut. Tous les arbres sont parallèles à Y, moteur thermique à droite (y < 0).
// Chaque axe se dessine le long de +Z local, avec z local = y véhicule. Position montée : rapport le plus court (départ).
// Teintes : bleu = flasques mobiles, acier = flasques fixes, doré = courroie, orange = côté moteur, vert = vers les roues.
// Pièces en position montée ; l'éclaté est fait par le visualiseur.
include <hybride_commun.scad>
use <hybride_boite_integree.scad>
use <hybride_epicycloidal.scad>

// ---------------------------------------------------------------- VARIATEUR : entraxe constant, longueur de courroie constante
BCV_C = 170;                                                                // entraxe des poulies
BCV_A = 11;                                                                 // demi-angle de flasque (degrés)
BCV_RP = 30.5; BCV_RG = 74;                                                 // petit et grand rayons d'enroulement
BCV_W = 15;                                                                 // demi-largeur de l'élément au rayon d'enroulement + 1
BCV_J = 0.04;                                                               // jeu de dessin entre élément et flasque
function bcv_phi(r1, r2) = asin((r2 - r1)/BCV_C);
function bcv_long(r1, r2) = let(f = bcv_phi(r1, r2)) 2*BCV_C*cos(f) + (r1*(180 - 2*f) + r2*(180 + 2*f))*PI/180;
BCV_R1 = [BCV_RP, BCV_RG]; BCV_L = bcv_long(BCV_RP, BCV_RG);
function bcv_r2(r1, a=20, b=80, n=0) = n > 50 ? (a + b)/2 : let(m = (a + b)/2) bcv_long(r1, m) > BCV_L ? bcv_r2(r1, a, m, n + 1) : bcv_r2(r1, m, b, n + 1);   // rayon mené imposé par la longueur
BCV_R2 = [for (r=BCV_R1) bcv_r2(r)];                                        // e = 0 rapport court, e = 1 rapport long
function bcv_h(q, r) = BCV_W + BCV_J + (q - r - 1)*tan(BCV_A);                // demi-ouverture de la gorge au rayon q quand la courroie est au rayon r
BCV_YC = [for (e=[0, 1]) bcv_h(0, BCV_R1[e]) - bcv_h(0, BCV_R1[0])];          // milieu de la courroie, vu du flasque fixe menant
BCV_YS = [for (e=[0, 1]) bcv_h(0, BCV_R2[0]) - bcv_h(0, BCV_R2[e])];          // milieu de la courroie, vu du flasque fixe mené
assert(abs(bcv_long(BCV_R1[1], BCV_R2[1]) - BCV_L) < 1e-6 && abs(bcv_long(BCV_R1[0], BCV_R2[0]) - BCV_L) < 1e-6, "la courroie change de longueur");
assert(abs(BCV_YC[1] - BCV_YS[1]) < 0.01, "courroie désalignée");
BCV_DP = 2*BCV_YC[1]; BCV_DS = 2*BCV_YS[1];                                  // course des flasques mobiles entre les deux états (vers le moteur)
echo(longueur=BCV_L, menant=BCV_R1, mene=BCV_R2, rapports=[BCV_R2[0]/BCV_R1[0], BCV_R2[1]/BCV_R1[1]], ouverture=BCV_R2[0]/BCV_R1[0]*BCV_R1[1]/BCV_R2[1], course=[BCV_DP, BCV_DS], milieu=BCV_YC);

// ---------------------------------------------------------------- dents, axes [x, z]
BCV_ZA = 32; BCV_ZB = 49; BCV_M1 = 2.5;  BCV_ZC = 19; BCV_ZD = 62; BCV_M2 = 2.9;       // réducteur, puis couronne de différentiel
BCV_12 = BCV_M1*(BCV_ZA + BCV_ZB)/2; BCV_23 = BCV_M2*(BCV_ZC + BCV_ZD)/2;
BCV_D = [0, 150]; BCV_P = [178.7, 198]; BCV_S = BCV_P + BCV_C*[cos(130), sin(130)];
BCV_I = let(v = BCV_S - BCV_D, d = norm(v), t = atan2(v[1], v[0]) + acos((d*d + BCV_23*BCV_23 - BCV_12*BCV_12)/(2*d*BCV_23))) BCV_D + BCV_23*[cos(t), sin(t)];
assert(abs(norm(BCV_S - BCV_I) - BCV_12) < 1e-6 && abs(norm(BCV_S - BCV_P) - BCV_C) < 1e-6, "les axes ne ferment pas");
BCV_Z = [32, 14, 60, 4]; BCV_E = hyc_epi(BCV_Z, 2); BCV_TE = 700;              // inverseur : soleil, satellite, couronne, nombre
assert(hyc_epi_ok(BCV_Z), "satellites équidistants impossibles");
echo(axes=[BCV_P, BCV_S, BCV_I, BCV_D], reducteur=BCV_ZB/BCV_ZA*BCV_ZD/BCV_ZC, marche_arriere=BCV_Z[2]/BCV_Z[0]);
module bcv_p(y=0) hyc_y(BCV_P, y) children();  module bcv_s(y=0) hyc_y(BCV_S, y) children();
module bcv_i(y=0) hyc_y(BCV_I, y) children();  module bcv_d(y=0) hyc_y(BCV_D, y) children();
module bcv_rev(P, fn=fn_mid) rotate_extrude($fn=fn) polygon(P);

// ================================================================ COURROIE : axe local X = poulie menante -> menée, Z local = axe des poulies
BCV_N = 226;                                                                // éléments dessinés (deux fois moins nombreux et plus épais que les vrais)
function bcv_pt(s, r1, r2) = let(f = bcv_phi(r1, r2), a1 = r1*(180 - 2*f)*PI/180, d = BCV_C*cos(f), a2 = r2*(180 + 2*f)*PI/180)
    s < a1 ? [0, r1, 90 + f + s/r1*180/PI, 0] : s < a1 + d ? [0, r1, 270 - f, s - a1] :
    s < a1 + d + a2 ? [BCV_C, r2, 270 - f + (s - a1 - d)/r2*180/PI, 0] : [BCV_C, r2, 90 + f, s - a1 - d - a2];      // [centre x, rayon, angle de la normale, avance]
function bcv_xyz(q, h, z, t=0) = [q[0] + (q[1] + h)*cos(q[2]) - (q[3] + t)*sin(q[2]), (q[1] + h)*sin(q[2]) + (q[3] + t)*cos(q[2]), z];
BCV_SEC = let(b = BCV_W - 9*tan(BCV_A), w = BCV_W) [[-b, -8], [b, -8], [w, 1], [2.6, 1], [2.6, 4.2], [12.6, 4.2], [12.6, 5.6], [3.4, 10], [-3.4, 10], [-12.6, 5.6], [-12.6, 4.2], [-2.6, 4.2], [-2.6, 1], [-w, 1]];   // [axe, rayon]
module bcv_elements(r1, r2, N=BCV_N) { n = len(BCV_SEC);
    P = [for (i=[0:N - 1]) let(q = bcv_pt((i + 0.5)*BCV_L/N, r1, r2)) each [for (k=[-1, 1], p=BCV_SEC) bcv_xyz(q, p[1], p[0], k*(p[1] < 0 ? 0.68 : 0.945)*BCV_L/N/2)]];
    B = [[13, 12, 3, 2, 1, 0], [12, 11, 4, 3], [11, 10, 9, 8, 7, 6, 5, 4]];      // corps aminci vers le centre, col, tête
    F = [for (i=[0:N - 1]) let(o = 2*n*i) each concat([for (f=B) [for (j=[len(f)-1:-1:0]) o + f[j]]], [for (f=B) [for (j=f) o + n + j]], [for (j=[0:n - 1]) let(k = (j + 1)%n) [o + j, o + k, o + n + k, o + n + j]])];
    polyhedron(points=P, faces=[for (f=F) [for (j=[len(f)-1:-1:0]) f[j]]], convexity=12); }
module bcv_anneaux(r1, r2) { m = 180;
    for (s=[-1, 1]) let(R = s > 0 ? [[3, 1.1], [12.2, 1.1], [12.2, 3.3], [3, 3.3]] : [[-12.2, 1.1], [-3, 1.1], [-3, 3.3], [-12.2, 3.3]],
        P = [for (i=[0:m - 1]) let(q = bcv_pt(i*BCV_L/m, r1, r2)) each [for (p=R) bcv_xyz(q, p[1], p[0])]])
        polyhedron(points=P, faces=[for (i=[0:m - 1], j=[0:3]) let(a = 4*i, b = 4*((i + 1)%m), k = (j + 1)%4) [a + j, a + k, b + k, b + j]], convexity=12); }
module bcv_courroie_pose() bcv_p() rotate(hyc_dir(BCV_P, BCV_S)) children();
module bcv_courroie_elements() bcv_courroie_pose() bcv_elements(BCV_R1[0], BCV_R2[0]);
module bcv_courroie_anneaux() bcv_courroie_pose() bcv_anneaux(BCV_R1[0], BCV_R2[0]);

// ================================================================ POULIES (cotes dans l'état e = 0)
function bcv_f1(q) = bcv_h(q, BCV_R1[0]);  function bcv_f2(q) = bcv_h(q, BCV_R2[0]);
module bcv_pp_fixe() bcv_p() difference() {
    union() { bcv_rev([[0, -64], [18, -64], [18, -52], [22, -52], [22, -35], [30, -35], [34, -31], [74, -31], [80, -29], [80, -bcv_f1(80)], [21, -bcv_f1(21)], [21, 70], [17, 70], [17, 85.9], [0, 85.9]], fn_hi); translate([0, 0, -64]) hyc_cannelures(19, 10, 24); }
    translate([0, 0, -65]) cylinder(r=10.1, h=14, $fn=32); translate([0, 0, -50]) cylinder(r=5, h=110, $fn=20); translate([0, 0, 37]) rotate([90, 0, 0]) cylinder(r=3, h=60, center=true, $fn=14); }
module bcv_pp_mobile() bcv_p() bcv_rev([[21.1, bcv_f1(21.1)], [80, bcv_f1(80)], [80, 66], [76, 66], [76, 35], [72, 32], [34, 32], [30, 34], [30, 40], [21.1, 40]], fn_hi);
module bcv_pp_piston() bcv_p() { difference() { bcv_rev([[21, 41.5], [34, 41.5], [38, 44], [72, 42], [74, 42], [74, 48], [40, 50], [34, 56], [21, 56]], fn_hi); }  translate([0, 0, 57]) difference() { cylinder(r=27, h=9, $fn=6); translate([0, 0, -1]) cylinder(r=21, h=12, $fn=48); } }
module bcv_pp_segment() bcv_p(43) mel_bague(74, 75.95, 4);
module bcv_pp_roulements() bcv_p() { translate([0, 0, -52]) hyc_billes(22, 40, 16); translate([0, 0, 70]) hyc_billes(17, 36, 16); }
module bcv_ps_fixe() bcv_s() difference() {
    bcv_rev([[0, -184], [17, -184], [17, -170], [20, -170], [20, -90], [21, -90], [21, bcv_f2(21)], [80, bcv_f2(80)], [80, 21], [74, 24], [34, 24], [30, 28], [21, 28], [21, 70], [17, 70], [17, 85.9], [0, 85.9]], fn_hi);
    translate([0, 0, -80]) cylinder(r=5, h=170, $fn=20); translate([0, 0, -30]) rotate([90, 0, 0]) cylinder(r=3, h=60, center=true, $fn=14); }
module bcv_ps_mobile() bcv_s() bcv_rev([[21.1, -bcv_f2(21.1)], [80, -bcv_f2(80)], [80, -70], [76, -70], [76, -27], [48, -22], [31, -22], [30, -40], [21.1, -40]], fn_hi);
module bcv_ps_ressort() bcv_s(-61.9) ressort(39, 2.4, 3.6, 39.8, 26, 8);
module bcv_ps_piston() bcv_s() { bcv_rev([[21, -68], [74, -68], [74, -62], [21, -62]], fn_hi); translate([0, 0, -78]) difference() { cylinder(r=27, h=10, $fn=6); translate([0, 0, -1]) cylinder(r=21, h=12, $fn=48); } }
module bcv_ps_segment() bcv_s(-67) mel_bague(74, 75.95, 4);
module bcv_ps_roulements() bcv_s() { translate([0, 0, -184]) hyc_billes(17, 36, 14); translate([0, 0, -106]) hyc_billes(20, 36, 16); translate([0, 0, 70]) hyc_billes(17, 36, 16); }
module bcv_ps_parking() bcv_s(44) linear_extrude(height=10, convexity=6) difference() { union() { circle(43, $fn=60); for (k=[0:11]) rotate(k*30) translate([44, 0]) square([14, 12], center=true); } circle(21, $fn=48); for (k=[0:5]) rotate(k*60) translate([32, 0]) circle(5, $fn=20); }

// ================================================================ CONVERTISSEUR DE COUPLE : tore de rayon moyen 78, moteur côté y négatif
function bcv_arc(y0, s, a, b) = [for (i=[0:18]) let(t = b*i/18) [78 + (30 + a)*cos(t), y0 + s*(16 + a)*sin(t)]];
module bcv_coque(y0, s, b) bcv_rev(concat(bcv_arc(y0, s, 2, b), [for (i=[18:-1:0]) bcv_arc(y0, s, 0, b)[i]]));
module bcv_aubes(y0, s, n) for (k=[0:n - 1]) rotate(k*360/n) translate([0, 0, y0]) rotate([90, 0, 0]) translate([0, 0, -0.6]) linear_extrude(height=1.2, convexity=4) difference() {
    polygon([for (i=[0:10]) let(t = 180*i/10) [78 + 30.3*cos(t), s*16.3*sin(t)]]); polygon([for (i=[0:10]) let(t = 180*i/10) [78 + 13*cos(t), s*(i == 0 || i == 10 ? -0.1 : 7*sin(t))]]); }
module bcv_cv_couvercle() bcv_p() { bcv_rev([[0, -258], [12, -258], [12, -250], [97, -250], [113, -240], [113, -202], [110.1, -202], [110.1, -239], [96, -246], [0, -246]], fn_hi); for (k=[0:3]) rotate(k*90 + 45) translate([88, 0, -256]) { cylinder(r=9, h=6.1, $fn=24); translate([0, 0, -8]) cylinder(r=4, h=9, $fn=16); } }
module bcv_cv_pontage() bcv_p() { bcv_rev([[20.5, -243], [97, -243], [97, -240.5], [26, -240.5], [23, -229], [20.5, -229]]); for (k=[0:5]) rotate(k*60) translate([62, -15, -234.6]) rotate([-90, 0, 0]) ressort(4.6, 1.2, 6, 30, 12, 5); }
module bcv_cv_garniture() bcv_p(-246) mel_bague(76, 95, 3);
module bcv_cv_turbine() bcv_p() { bcv_coque(-207.5, -1, 170); bcv_aubes(-207.5, -1, 19); difference() { union() { bcv_rev([[15, -227], [20, -227], [20, -225], [66, -225], [66, -222.6], [20, -222.6], [20, -214], [15, -214]]); } translate([0, 0, -230]) hyc_cannelures(13.6, 20, 20, 0.15); } }
module bcv_cv_stator() bcv_p(-211) { hyc_roue_libre(19.1, 34, 11); mel_bague(33.9, 36, 11); mel_bague(44, 46, 11); for (k=[0:12]) rotate(k*360/13) translate([40, 0, 5.5]) rotate([35, 0, 0]) cube([8.6, 1.8, 11], center=true); }
module bcv_cv_pompe() bcv_p() { bcv_coque(-203, 1, 122); bcv_aubes(-203, 1, 21); bcv_rev([[20.1, -188.2], [63, -188.2], [63, -185.6], [24, -185.6], [24, -151], [20.1, -151]]); }

// ================================================================ POMPE À HUILE à engrenage intérieur, menée par le moyeu du convertisseur
BCV_GE = 3; BCV_GN = 10; BCV_GR = 44; BCV_GP = 8;                             // excentration, creux de l'anneau, rayons
function bcv_lobe(a) = let(N = BCV_GN, y = atan2(sin((1 - N)*a), BCV_GR/(BCV_GE*N) - cos((1 - N)*a))) [BCV_GR*cos(a) - BCV_GP*cos(a + y) - BCV_GE*cos(N*a), -BCV_GR*sin(a) + BCV_GP*sin(a + y) + BCV_GE*sin(N*a)];
module bcv_pompe_corps() bcv_p() { difference() { translate([0, 0, -168]) cylinder(r=86, h=18, $fn=fn_mid); translate([0, 0, -169]) cylinder(r=24.2, h=30, $fn=48); translate([-BCV_GE, 0, -163]) cylinder(r=54.1, h=20, $fn=fn_mid); for (k=[0:7]) rotate(k*45 + 22.5) translate([76, 0, -169]) cylinder(r=3.6, h=30, $fn=16); } }
module bcv_pompe_rotor() bcv_p(-162.9) linear_extrude(height=12.7, convexity=6) difference() { offset(delta=-0.15) polygon([for (a=[0:2:358]) bcv_lobe(a)]); circle(24.1, $fn=48); }
module bcv_pompe_anneau() bcv_p(-162.9) translate([-BCV_GE, 0, 0]) linear_extrude(height=12.7, convexity=6) { difference() { circle(54, $fn=fn_mid); circle(42.4, $fn=fn_mid); } for (k=[0:BCV_GN - 1]) rotate(k*360/BCV_GN) translate([BCV_GR, 0]) circle(BCV_GP - 0.1, $fn=24); }
module bcv_pompe_couvercle() bcv_p() { difference() { translate([0, 0, -150]) cylinder(r=86, h=7, $fn=fn_mid); translate([0, 0, -151]) cylinder(r=18.9, h=12, $fn=48);
        for (s=[-1, 1]) translate([0, 0, -151]) linear_extrude(height=4) intersection() { difference() { circle(42, $fn=48); circle(33, $fn=48); } translate([-50, s > 0 ? 6 : -56]) square([100, 50]); }
        for (k=[0:7]) rotate(k*45 + 22.5) translate([76, 0, -151]) cylinder(r=3.6, h=12, $fn=16); }
    translate([0, 0, -212]) mel_bague(15, 19, 69); }
module bcv_pompe_vis() bcv_p(-143) for (k=[0:7]) rotate(k*45 + 22.5) translate([76, 0, 0]) mel_vis(3.5, 22, 10, 5);

// ================================================================ INVERSEUR : soleil = entrée, couronne = poulie menante, porte-satellites freiné en marche arrière
module bcv_iv_arbre() bcv_p() { translate([0, 0, -227]) hyc_cannelures(13.6, 13, 20); translate([0, 0, -215]) cylinder(r=13, h=149, $fn=40); translate([0, 0, -66.1]) cylinder(r=10, h=14, $fn=32);
    translate([0, 0, -110]) hyc_epi_dent(BCV_E, BCV_Z, 0, 18, 12.9, 0, BCV_TE); translate([0, 0, -91]) mel_bague(12.9, 42, 3); translate([0, 0, -88.1]) linear_extrude(height=19) difference() { union() { circle(41, $fn=60); for (k=[0:23]) rotate(k*15) translate([41, 0]) square([4, 5], center=true); } circle(37.5, $fn=60); } }
module bcv_iv_satellites() bcv_p(-110) for (k=[0:3]) rotate(k*90) translate([BCV_E[0], 0, 0]) rotate(-k*90) hyc_epi_dent(BCV_E, BCV_Z, 1, 18, 4.1, hyc_epi_sat(BCV_Z, k), -BCV_TE);
module bcv_iv_porte() bcv_p() { translate([0, 0, -118]) mel_bague(16, 81, 6); translate([0, 0, -112.1]) mel_bague(77.5, 81, 20.1); for (k=[0:3]) rotate(k*90) translate([BCV_E[0], 0, -112.1]) cylinder(r=4, h=20, $fn=20);
    for (k=[0:23]) rotate(k*15) translate([80.8, -2.5, -117]) cube([2.6, 5, 24]); }
module bcv_iv_cloche() bcv_p() { translate([0, 0, -110]) hyc_epi_couronne(BCV_E, BCV_Z, 18, 73, hyc_epi_cour(BCV_Z, 0), -BCV_TE); translate([0, 0, -92.1]) mel_bague(69, 73, 32);
    difference() { union() { translate([0, 0, -64]) mel_bague(17, 72.9, 4); translate([0, 0, -64]) mel_bague(17, 27, 10); } translate([0, 0, -66]) hyc_cannelures(19, 14, 24, 0.12); translate([0, 0, -66]) cylinder(r=18.1, h=14, $fn=48); } }
module bcv_disque(r0, r1, w, n, dedans) linear_extrude(height=w, convexity=6) difference() { circle(r1, $fn=fn_mid); circle(r0, $fn=fn_mid); if (dedans) for (k=[0:n - 1]) rotate(k*360/n) translate([r0, 0]) square([5, r0*2.9/n + 1], center=true); }
module bcv_iv_av_garnis() bcv_p() for (z=[-84.6, -79.6, -74.6]) translate([0, 0, z]) bcv_disque(43.2, 63, 2.4, 1, false);
module bcv_iv_av_lisses() bcv_p() for (z=[-87, -82, -77, -72]) translate([0, 0, z]) bcv_disque(48, 68.9, 2, 1, false);
module bcv_iv_av_piston() bcv_p() bcv_rev([[27.2, -68], [44, -68], [50, -69.9], [66, -69.9], [66, -66], [48, -65], [27.2, -65]]);
module bcv_iv_ar_garnis() bcv_p() for (z=[-113.7, -107.7, -101.7]) translate([0, 0, z]) bcv_disque(83.6, 96, 2.6, 1, false);
module bcv_iv_ar_lisses() bcv_p() for (z=[-116.8, -110.9, -104.9, -98.9]) translate([0, 0, z]) bcv_disque(86, 100, 2.8, 1, false);
module bcv_iv_ar_piston() bcv_p() translate([0, 0, -122]) mel_bague(85, 99.8, 5);
module bcv_iv_ar_tambour() bcv_p() { translate([0, 0, -125]) mel_bague(100, 106, 35); translate([0, 0, -126]) mel_bague(84, 106, 3); }

// ================================================================ RÉDUCTEUR ET DIFFÉRENTIEL
BCV_PB = hyc_phase(BCV_ZA, 0, hyc_dir(BCV_S, BCV_I), BCV_ZB); BCV_PD = hyc_phase(BCV_ZC, 0, hyc_dir(BCV_I, BCV_D), BCV_ZD);
module bcv_roue(z, m, w, bore, ph, s) hyc_roue(z, m, w, bore, ph, hyc_torsion(z, m, w, s));
module bcv_rd_pignon() bcv_s(-134) bcv_roue(BCV_ZA, BCV_M1, 22, 20.15, 0, 1);
module bcv_rd_inter() bcv_i() { translate([0, 0, -184]) cylinder(r=14, h=92, $fn=40); translate([0, 0, -169]) cylinder(r=18, h=62, $fn=40); translate([0, 0, -166]) bcv_roue(BCV_ZC, BCV_M2, 28, 17.9, 0, 1);
    translate([0, 0, -134]) bcv_roue(BCV_ZB, BCV_M1, 22, 48, BCV_PB, -1); translate([0, 0, -128]) linear_extrude(height=10, convexity=6) difference() { circle(48.2, $fn=60); circle(17.9, $fn=40); for (k=[0:5]) rotate(k*60) translate([33, 0]) circle(9, $fn=24); } }
module bcv_rd_inter_roulements() bcv_i() { translate([0, 0, -184]) hyc_billes(14, 30, 14); translate([0, 0, -106]) hyc_billes(14, 30, 14); }
module bcv_rd_couronne() bcv_d(-166) bcv_roue(BCV_ZD, BCV_M2, 28, 76, BCV_PD, -1);
module bcv_rd_boitier() bcv_d() hyc_diff_boitier(-194, -150, -89, -173, 87);
module bcv_rd_vis() bcv_d(-173) for (k=[0:9]) rotate(k*36) translate([81, 0, 0]) rotate([180, 0, 0]) mel_vis(3.2, 18, 8, 3);
module bcv_rd_pignons() bcv_d() hyc_diff_pignons(-150);
module bcv_rd_roulements() bcv_d() { translate([0, 0, -194]) hyc_billes(27, 42, 14); translate([0, 0, -103]) hyc_billes(27, 42, 14); }

// ================================================================ CARTERS (translucides) : cloche, carter principal, couvercle arrière, carter d'huile
module bcv_x(y0, y1) mel_xze(y0, y1 - y0) children();
module bcv_c(a, r) translate(a) circle(r, $fn=fn_mid);
module bcv_a4(d) offset(r=d) offset(r=-14, $fn=40) offset(delta=14) { bcv_c(BCV_P, 106.2); hull() { bcv_c(BCV_P, 90); bcv_c(BCV_S, 90); } bcv_c(BCV_I, 70); bcv_c(BCV_D, 98); }
module bcv_a2(d) offset(r=d) offset(r=-14, $fn=40) offset(delta=14) { bcv_c(BCV_P, 106.2); hull() { bcv_c(BCV_P, 90); bcv_c(BCV_S, 90); } }
module bcv_sump(d) translate([154 - 84 - d, 48]) square([168 + 2*d, 80]);
BCV_V = concat([for (t=[-60, -28, 1, 50]) BCV_P + 120*[cos(t), sin(t)]], [for (q=[[20, 107], [60, 104], [100, 104], [140, 104], [185, 104]]) BCV_S + q[1]*[cos(q[0]), sin(q[0])]], [BCV_P + 120*[cos(215), sin(215)]]);
BCV_VC = [for (t=[-70, -20, 30, 175]) BCV_P + 132*[cos(t), sin(t)]];
module bcv_oreilles(L, r) for (p=L) translate(p) circle(r, $fn=24);
BCV_FZ = [238, 0, 238];                                                      // filtre haute pression : axe X, sur le flanc avant
module bcv_filtre(x) translate([x, BCV_FZ[1], BCV_FZ[2]]) rotate([0, 90, 0]) children();
module bcv_carter() difference() { union() {
        bcv_x(-184, -90) bcv_a4(6); bcv_x(-90.1, 30) bcv_a2(6); bcv_x(20, 30) bcv_oreilles(BCV_V, 9); bcv_x(-88, 26) bcv_sump(6); translate([60, -98, 48]) cube([188, 134, 9]);
        bcv_filtre(270) cylinder(r=26, h=58, $fn=48); bcv_d(-90.1) cylinder(r=48, h=12, $fn=60); }
    bcv_x(-168, -106) bcv_a4(0); bcv_x(-90, 31) bcv_a2(0); bcv_x(-82, 20) translate([0, -2]) bcv_sump(0);
    bcv_x(-107, -89) { bcv_c(BCV_P, 106.1); bcv_c(BCV_S, 36.05); bcv_c(BCV_I, 30.05); bcv_c(BCV_D, 42.05); } bcv_d(-90) cylinder(r=42.05, h=13, $fn=60); bcv_i(-92) cylinder(r=31, h=4, $fn=40);
    bcv_x(-185, -167) { bcv_c(BCV_S, 36.05); bcv_c(BCV_I, 30.05); bcv_c(BCV_P, 38.05); } bcv_d(-179) cylinder(r=96, h=12, $fn=fn_mid); bcv_d(-185) cylinder(r=42.05, h=8, $fn=60);
    bcv_x(19, 31) bcv_oreilles(BCV_V, 4.2); bcv_filtre(288) cylinder(r=21, h=42, $fn=48); bcv_filtre(262) cylinder(r=6, h=40, $fn=24);
    for (x=[66, 154, 242], y=[-93, 31]) translate([x, y, 47]) cylinder(r=3.2, h=9, $fn=14); }
module bcv_carter_palier() { for (y=[-62, 0]) translate([68, y - 7, 60]) cube([7.02, 14, 16]); bcv_carter_cloison(); }     // bossages du bloc hydraulique, cloison de palier
module bcv_carter_cloison() bcv_p(-51) difference() { mel_bague(40.05, 106.3, 14); rotate(hyc_dir(BCV_P, BCV_S)) translate([BCV_C, 0, -1]) cylinder(r=84, h=20, $fn=60); for (k=[0:7]) rotate(k*45) translate([72, 0, -1]) cylinder(r=14, h=20, $fn=32); translate([-60, 95, -1]) cube([120, 20, 20]); }
module bcv_couvercle() { bcv_x(31, 86) difference() { bcv_a2(6); bcv_a2(0); } bcv_x(31, 41) difference() { union() { bcv_a2(6); bcv_oreilles(BCV_V, 9); } bcv_a2(0); bcv_oreilles(BCV_V, 4.2); }
    bcv_x(86, 92) bcv_a2(6); for (a=[BCV_P, BCV_S]) hyc_y(a, 70) mel_bague(36.05, 41, 16.1); for (a=[BCV_P, BCV_S], t=[0:45:315]) hyc_y(a, 91.9) rotate(t) translate([20, -2, 0]) cube([62, 4, 5]); }
module bcv_couvercle_vis() for (p=BCV_V) hyc_y(p, 41) mel_vis(4, 26, 11, 6);
module bcv_cloche() { bcv_x(-250, -184) difference() { union() { bcv_c(BCV_P, 126); } bcv_c(BCV_P, 120); } bcv_x(-250, -238) difference() { union() { bcv_c(BCV_P, 126); bcv_oreilles(BCV_VC, 13); } bcv_c(BCV_P, 120); bcv_oreilles(BCV_VC, 5.5); }
    bcv_d(-206) difference() { cylinder(r=48, h=22, $fn=60); translate([0, 0, -1]) cylinder(r=42.05, h=30, $fn=60); } }
module bcv_pan() difference() { union() { translate([154, -31, 14]) linear_extrude(height=33) rrect(176, 110, 12); translate([154, -31, 43]) linear_extrude(height=4) rrect(188, 134, 10); }
    translate([154, -31, 17]) linear_extrude(height=40) rrect(168, 102, 9); translate([210, -31, 10]) cylinder(r=7.1, h=10, $fn=24); for (x=[66, 154, 242], y=[-93, 31]) translate([x, y, 40]) cylinder(r=3.2, h=9, $fn=14); }
module bcv_pan_vis() for (x=[66, 154, 242], y=[-93, 31]) translate([x, y, 43]) rotate([180, 0, 0]) mel_vis(3.1, 11, 9, 4);
module bcv_pan_aimants() for (y=[-62, 0]) translate([84, y, 17]) mel_bague(5, 11, 6);
module bcv_pan_bouchon() translate([210, -31, 12.5]) rotate([180, 0, 0]) { cylinder(r=11, h=2, $fn=28); hex(14, 8); translate([0, 0, -9]) cylinder(r=7, h=9.1, $fn=24); }
module bcv_pan_rondelle() translate([210, -31, 12.5]) mel_bague(7.1, 11, 1.5);

// ================================================================ BLOC HYDRAULIQUE, CRÉPINE, FILTRE
module bcv_bh_plaque(z, h, d) translate([139, -30, z]) linear_extrude(height=h, convexity=8) difference() { rrect(128 - d, 96 - d, 6); for (x=[-46, -16, 14, 42], y=[-32, 2, 32]) translate([x, y]) circle(4, $fn=16); if (d == 0) for (y=[-17, 17]) translate([0, y]) rrect(100, 7, 3); }
module bcv_bh_corps() { difference() { union() { bcv_bh_plaque(56, 17, 0.01); bcv_bh_plaque(74, 19, 0.01); translate([200, -76, 60]) cube([8, 92, 30]); } for (y=[-64, -47, -30, -13, 4]) translate([190, y, 80]) rotate([0, 90, 0]) cylinder(r=5, h=30, $fn=20); translate([110, -30, 55]) cylinder(r=11.1, h=12, $fn=28); }
    for (y=[-64, -42, -20, 2]) translate([75.1, y, 83]) rotate([0, -90, 0]) cylinder(r=6, h=3, $fn=20); }
module bcv_bh_tole() bcv_bh_plaque(73, 1, 0);
module bcv_bh_vannes() for (y=[-64, -47, -30, -13, 4]) translate([192, y, 80]) rotate([0, 90, 0]) { cylinder(r=4.9, h=17, $fn=20); translate([0, 0, 16]) cylinder(r=7.6, h=20, $fn=28); }
module bcv_bh_prises() { for (y=[-64, -47, -30, -13, 4]) translate([211, y - 4, 87]) cube([13, 8, 7]); translate([90, 10, 93]) cylinder(r=8, h=5, $fn=24); }
module bcv_bh_capteurs() for (x=[112, 150]) translate([x, 8, 92.9]) { cylinder(r=9, h=4, $fn=6); cylinder(r=6.5, h=7, $fn=24); }
module bcv_crepine() { translate([142, -31, 27]) linear_extrude(height=20) difference() { rrect(104, 76, 10); rrect(98, 70, 8); } translate([142, -31, 45]) linear_extrude(height=2) difference() { rrect(104, 76, 10); translate([-32, 1]) circle(7, $fn=24); }
    translate([110, -30, 46.9]) mel_bague(7, 10, 17); for (y=[-54, -8]) translate([142, y, 46.9]) cylinder(r=4, h=9.1, $fn=16); }
module bcv_crepine_toile() translate([142, -31, 29]) linear_extrude(height=1.2, convexity=8) difference() { rrect(98.2, 70.2, 8); for (x=[-44:8:44], y=[-28:8:28]) translate([x, y]) square(6, center=true); }
module bcv_crepine_joint() translate([110, -30, 59]) mel_bague(10, 11.05, 3);
module bcv_filtre_papier() bcv_filtre(289) linear_extrude(height=34, convexity=8) difference() { polygon([for (k=[0:71]) let(r = k%2 == 0 ? 19 : 15) [r*cos(k*5), r*sin(k*5)]]); circle(9, $fn=32); }
module bcv_filtre_embouts() bcv_filtre(288) { mel_bague(6.2, 19.5, 1.1); translate([0, 0, 34.9]) mel_bague(8, 19.5, 1.5); }
module bcv_filtre_couvercle() bcv_filtre(328) { translate([0, 0, 0.1]) cylinder(r=26, h=6, $fn=48); translate([0, 0, 6]) hex(22, 9); translate([0, 0, -3.7]) mel_bague(14, 19.2, 4); }
module bcv_filtre_joint() bcv_filtre(325.2) mel_bague(19.2, 21, 2.6);

// ================================================================ JOINTS
module bcv_joint_convertisseur() bcv_p(-183) hyc_joint(24, 38, 9);
module bcv_joint_droit() bcv_d(-205) hyc_joint(25.9, 42, 9);
module bcv_joint_gauche() bcv_d(-78) mirror([0, 0, 1]) hyc_joint(25.9, 42, 9);
module bcv_joint_couvercle() bcv_x(30, 31) difference() { union() { bcv_a2(6); bcv_oreilles(BCV_V, 9); } bcv_a2(0); bcv_oreilles(BCV_V, 4.2); }
module bcv_joint_pan() translate([154, -31, 47]) linear_extrude(height=1) difference() { rrect(188, 134, 10); rrect(168, 102, 9); for (x=[-88, 0, 88], y=[-62, 62]) translate([x, y]) circle(3.2, $fn=14); }

// ================================================================ REPÈRE : le variateur en deux états (e = 0 court, 1 long), courroie agrandie
BCV_TX = 120; BCV_TZ = -485; BCV_TY = [-480, -40, 400]; BCV_TK = 1.2;                      // place des trois panneaux
module bcv_t(i) translate([BCV_TX, BCV_TY[i], BCV_TZ]) scale(BCV_TK) children();
module bcv_r(e) bcv_t(e) rotate([0, 0, 16]) hbi_plan() translate([-BCV_C/2, 0, 0]) children();
module bcv_re(h) linear_extrude(height=h, convexity=6) children();
module bcv_txt(t, s) text(t, size=s, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=10);
module bcv_r_elements(e) bcv_r(e) translate([0, 0, BCV_YC[e]]) bcv_elements(BCV_R1[e], BCV_R2[e], 120);
module bcv_r_anneaux(e) bcv_r(e) translate([0, 0, BCV_YC[e]]) bcv_anneaux(BCV_R1[e], BCV_R2[e]);
module bcv_r_disque(f, q, d) bcv_rev([[21.2, f], [80, q], [80, q + d*4], [40, q + d*4], [30, q + d*10], [21.2, q + d*10]], 96);
module bcv_r_arriere_fixe(e) bcv_r(e) { bcv_r_disque(-bcv_f1(21.2), -bcv_f1(80), -1); translate([0, 0, -40]) cylinder(r=21, h=82, $fn=60); }
module bcv_r_arriere_mobile(e) bcv_r(e) translate([BCV_C, 0, e*BCV_DS]) bcv_r_disque(-bcv_f2(21.2), -bcv_f2(80), -1);
module bcv_r_avant_mobile(e) bcv_r(e) translate([0, 0, e*BCV_DP]) bcv_r_disque(bcv_f1(21.2), bcv_f1(80), 1);
module bcv_r_avant_fixe(e) bcv_r(e) translate([BCV_C, 0, 0]) bcv_r_disque(bcv_f2(21.2), bcv_f2(80), 1);
module bcv_r_arbre_mene(e) bcv_r(e) translate([BCV_C, 0, -40]) cylinder(r=21, h=82, $fn=60);
module bcv_r_plaque(i) bcv_t(i) translate([0, 0, -158]) hbi_plan() bcv_re(5) rrect(362, 104, 10);
BCV_TT = [["RAPPORT COURT", "2,4 tours menants", "pour 1 tour mené"], ["RAPPORT LONG", "0,4 tour menant", "pour 1 tour mené"], ["COURROIE POUSSÉE", "éléments en acier", "sur deux jeux d'anneaux"]];
module bcv_r_texte(i) bcv_t(i) translate([4.9, 0, -158]) hbi_plan() bcv_re(1.6) { translate([0, 30]) bcv_txt(BCV_TT[i][0], 24); translate([0, -3]) bcv_txt(BCV_TT[i][1], 20); translate([0, -33]) bcv_txt(BCV_TT[i][2], 20); }
module bcv_r_legende(e, k) bcv_t(e) translate([0, k == 0 ? -100 : 100, 114]) hbi_plan() bcv_re(4) bcv_txt(k == 0 ? "MOTEUR" : "ROUES", 20);
// courroie agrandie cinq fois : +Z local = sens de marche
BCV_G = 5;
module bcv_g() bcv_t(2) translate([0, 0, -15]) rotate([0, 0, 22]) rotate([90, 0, 90]) scale(BCV_G) children();
module bcv_g_un(z) translate([0, 0, z]) difference() { union() { linear_extrude(height=1.42, convexity=4) polygon(BCV_SEC); translate([0, 6.8, 1.4]) cylinder(r=1.4, h=0.5, $fn=20); } translate([0, 6.8, -0.1]) cylinder(r=1.55, h=0.7, $fn=20); }
module bcv_g_elements() bcv_g() { for (k=[0:7]) bcv_g_un(-20 + 1.5*k); for (z=[-1, 8, 17]) bcv_g_un(z); }
module bcv_g_anneaux() bcv_g() for (s=[-1, 1], k=[0:8]) translate([s*7.6, 1.15 + 0.245*k, 0]) translate([-4.6, 0, -24]) cube([9.2, 0.19, 48]);

// ================================================================ HUILE
module bcv_h() translate([120, 110, -330]) rotate(72) scale(1.1) translate([-430, -330, 0]) children();
module bcv_huile() bcv_h() hep_huile();  module bcv_huile_bouchon() bcv_h() hep_huile_bouchon();
module bcv_huile_etiquette() bcv_h() translate([430, 298.8, 245]) rotate([90, 0, 0]) linear_extrude(height=0.8) difference() { rrect(86, 96, 5); translate([0, 16]) bcv_txt("HUILE", 17); translate([0, -14]) bcv_txt("CVT", 26); }
