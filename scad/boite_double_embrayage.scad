// Thème BOÎTE À DOUBLE EMBRAYAGE à bain d'huile : transversale, traction, six rapports, deux arbres primaires concentriques et deux arbres secondaires.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut. Tous les arbres sont parallèles à Y ; y = 0 : face du moteur, bout de boîte vers +Y.
// Embrayage K1 (dehors) -> arbre primaire 1, plein : 1re, 3e, 5e et marche arrière. Embrayage K2 (dedans) -> arbre primaire 2, creux : 2e, 4e et 6e.
// Secondaire 1 : 1re, 2e, 3e, 4e. Secondaire 2 : 5e, 6e, marche arrière. Les deux secondaires entraînent la même couronne de différentiel.
// Du moteur vers le bout : volant, cloison, tambour K1/K2, distributeur, attaques, 2e et arrière, 4e/6e, 3e, 1re, roulements, 5e, pompe à huile.
// Teintes : orange = primaire 1 (impairs), carmin = primaire 2 (pairs), vert = lié aux roues, gris = pignon fou, bleu = baladeur, violet = inverseur.
// Pièces en position montée, boîte au point mort ; l'éclaté est fait par le visualiseur.
include <hybride_commun.scad>
use <hybride_boite_integree.scad>
use <embrayage.scad>
use <boite_manuelle.scad>
use <hybride_epicycloidal.scad>

// ---------------------------------------------------------------- dents [primaire, secondaire], y de départ, largeur, secondaire (1 ou 2)
DCE_A1 = 78;                                                                 // entraxe primaire / secondaire 1
DCE_G = [[14, 48, 367, 15, 1], [24, 50, 231, 15, 1], [30, 44, 308, 15, 1], [36, 38, 290, 15, 1], [31, 34, 406, 14, 2], [36, 33, 290, 15, 2]];
DCE_M4 = 2*DCE_A1/(36 + 38);                                                 // le pignon de 4e sert aussi à la 6e : même module
DCE_A2 = DCE_M4*(36 + 33)/2;                                                 // entraxe primaire / secondaire 2
function dce_a(i) = DCE_G[i][4] == 1 ? DCE_A1 : DCE_A2;
function dce_m(i) = 2*dce_a(i)/(DCE_G[i][0] + DCE_G[i][1]);                  // module apparent
DCE_P = [18, 24, 76, 3.2];                                                   // attaques 1 et 2, couronne, module
DCE_R = [14, 33, 18, 32, 2.6];                                               // arrière : primaire, inverseur (deux dentures), roue du secondaire 2, module de la seconde prise
function dce_rap(i) = DCE_G[i][1]/DCE_G[i][0]*DCE_P[2]/DCE_P[DCE_G[i][4] - 1];   // rapport total, pont compris
assert(abs(dce_m(3) - dce_m(5)) < 1e-9, "4e et 6e : le pignon commun impose le même module");
for (i=[0:4]) assert(dce_rap(i) > dce_rap(i + 1)*1.1, "rapports totaux mal étagés");
assert(dce_m(1)*24/2 - 1.2*dce_m(1) > 20.6, "2e : pied de dent sous l'arbre creux");
assert(14.6 > 13.6 && 20.6 > 14.6, "l'arbre plein doit tourner dans l'arbre creux");
// ---------------------------------------------------------------- axes [x, z]
DCE_0 = [0, 300];
DCE_1 = DCE_0 + DCE_A1*[cos(155), sin(155)];
DCE_2 = DCE_0 + DCE_A2*[cos(255), sin(255)];
function dce_tri(p, q, a, b, s) = let(d = norm(q - p), t = atan2(q[1] - p[1], q[0] - p[0]) + s*acos((a*a + d*d - b*b)/(2*a*d))) p + a*[cos(t), sin(t)];   // point à a de p et b de q
DCE_4 = dce_tri(DCE_1, DCE_2, DCE_P[3]*(DCE_P[0] + DCE_P[2])/2, DCE_P[3]*(DCE_P[1] + DCE_P[2])/2, -1);
DCE_DA = dce_m(0)*(DCE_R[0] + DCE_R[1])/2; DCE_DB = DCE_R[4]*(DCE_R[2] + DCE_R[3])/2;
DCE_I = dce_tri(DCE_0, DCE_2, DCE_DA, DCE_DB, 1);
assert(abs(norm(DCE_4 - DCE_1) - 150.4) < 1e-6 && abs(norm(DCE_4 - DCE_2) - 160) < 1e-6, "la couronne n'est pas en prise avec les deux attaques");
assert(abs(norm(DCE_I - DCE_0) - DCE_DA) < 1e-6 && abs(norm(DCE_I - DCE_2) - DCE_DB) < 1e-6, "inverseur hors de prise");
assert(norm(DCE_1 - DCE_2) > 48*dce_m(0)/2 + 50, "les deux secondaires se touchent");
assert(DCE_R[4]*(DCE_R[3]/2 + 1) + dce_m(1)*(24/2 + 1) < DCE_A2, "la roue de marche arrière touche le pignon de 2e");
echo(axes=[DCE_1, DCE_2, DCE_4, DCE_I], totaux=[for (i=[0:5]) dce_rap(i)], boite=[for (g=DCE_G) g[1]/g[0]], ponts=[DCE_P[2]/DCE_P[0], DCE_P[2]/DCE_P[1]], arriere=33/14*32/18*76/24);
DCE_S = [268, 345, 268, 442];                                                // plans médians des synchroniseurs 2/4, 1/3, 6/arrière, 5
function dce_ax(j) = j < 2 ? DCE_1 : DCE_2;
DCE_L = [DCE_1 + 74*[cos(70), sin(70)], DCE_2 + [0, -58]];                   // axes de fourchettes
function dce_ph(i) = hyc_phase(DCE_G[i][0], 0, hyc_dir(DCE_0, DCE_G[i][4] == 1 ? DCE_1 : DCE_2), DCE_G[i][1]);
DCE_PC = hyc_phase(DCE_P[0], 0, hyc_dir(DCE_1, DCE_4), DCE_P[2]);            // couronne, puis attaque 2 calée sur elle
DCE_P2 = hyc_phase(DCE_P[2], DCE_PC, hyc_dir(DCE_4, DCE_2), DCE_P[1]);
DCE_PI = hyc_phase(DCE_R[0], 0, hyc_dir(DCE_0, DCE_I), DCE_R[1]);
DCE_PR = hyc_phase(DCE_R[2], 0, hyc_dir(DCE_I, DCE_2), DCE_R[3]);
module dce_0(y=0) hyc_y(DCE_0, y) children();  module dce_1(y=0) hyc_y(DCE_1, y) children();  module dce_2(y=0) hyc_y(DCE_2, y) children();
module dce_4(y=0) hyc_y(DCE_4, y) children();  module dce_i(y=0) hyc_y(DCE_I, y) children();
module dce_s(i, y=0) hyc_y(DCE_G[i][4] == 1 ? DCE_1 : DCE_2, y) children();
module dce_roue(z, m, w, bore, ph, s) linear_extrude(height=w, twist=hyc_torsion(z, m, w, s), slices=1, convexity=8) difference() { let(r = z*m/2, rb = r*cos(HYC_AT)) polygon(hyc_contour(z, rb, 90/z - HYC_JEU/r*180/PI + mel_inv(HYC_AT), r + 0.95*m, r - 1.2*m, ph)); circle(bore, $fn=48); }   // hyc_roue allégée
module dce_prim(i, bore) translate([0, 0, DCE_G[i][2]]) dce_roue(DCE_G[i][0], dce_m(i), DCE_G[i][3], bore, 0, 1);
module dce_p(y0, h) mel_xze(y0, h) children();

// ================================================================ VOLANT BIMASSE (vue embrayage), moyeu cannelé de hybride_boite_integree
DCE_V = 34;
module dce_v() translate([0, DCE_V, 0]) children();
DCE_VO = [120, 19, 12.4, 31];                                                   // canal des ressorts : rayon, plan, rayon du canal ; cercle des vis
module dce_volant_primaire() dce_0(DCE_V) difference() {                     // mêmes cotes que la vue embrayage, facettes réduites
    hyc_revolution(concat([[20.03, 0], [47, 0], [50, 2.5], [126, 2.5], [135.2, 10], [135.2, 31.4], [132.4, 31.4], [132.4, DCE_VO[1]]], [for (a=[-15:-27:-150]) [DCE_VO[0] + DCE_VO[2]*cos(a), DCE_VO[1] + DCE_VO[2]*sin(a)]], [[107, 12.6], [104, 8], [54, 8], [50, 10], [44.5, 10], [44.5, 30], [40.5, 30], [40.5, 10], [20.03, 10]]), 80);
    for (k=[0:7]) rotate(k*45 + 22.5) translate([DCE_VO[3], 0, -1]) cylinder(r=5.4, h=14, $fn=16); }
module dce_volant_couronne() dce_0(DCE_V + 6) linear_extrude(height=11.5) difference() { polygon([for (i=[0:129], q=[[-0.3, 139.5], [-0.11, 144.4], [0.11, 144.4], [0.3, 139.5]]) let(a = (i + q[0])*360/130) q[1]*[cos(a), sin(a)]]); circle(135.25, $fn=96); }
module dce_volant_ressorts() dce_0(DCE_V) for (a0=[97, 277]) let(n = 22*10, s = 5, C = [for (i=[0:n]) let(t = i/n, b = a0 + 166*t, p = 360*22*t, r = DCE_VO[0] + 8.9*cos(p)) [r*cos(b), r*sin(b), DCE_VO[1] + 8.9*sin(p)]])
    polyhedron(points=[for (i=[0:n]) let(b = a0 + 166*i/n, p = 360*22*i/n, u = [cos(p)*cos(b), cos(p)*sin(b), sin(p)], w = [-sin(b), cos(b), 0]) for (j=[0:s-1]) C[i] + 2.7*(cos(j*72)*u + sin(j*72)*w)],
        faces=concat([for (i=[0:n-1], j=[0:s-1]) [i*s + j, (i + 1)*s + j, (i + 1)*s + (j + 1)%s, i*s + (j + 1)%s]], [[for (j=[0:s-1]) j]], [[for (j=[s-1:-1:0]) n*s + j]]), convexity=10);     module dce_volant_flasque() dce_v() hbi_volant_flasque();
module dce_volant_couvercle() dce_v() hbi_volant_couvercle();   module dce_volant_moyeu() dce_v() hbi_volant_moyeu();
module dce_volant_vis() dce_0(DCE_V + 10.05) for (k=[0:7]) rotate(k*45 + 22.5) translate([DCE_VO[3], 0, 0]) mel_vis(4.9, 22, 13, 7);

// ================================================================ DOUBLE EMBRAYAGE : tambour ouvert d'un quart ; disques et pistons de hybride_boite_integree
module dce_tambour() hbi() { hbi_rc([[19, 98], [84, 98], [84, 163], [80, 163], [80, 103], [19, 103]]);
    translate([0, 0, 60]) hyc_cannelures(14.3, 20, 20); translate([0, 0, 79.9]) cylinder(r=20, h=23.1, $fn=56);
    for (s=[[103, 109.8], [113.9, 151], [152.8, 163]]) translate([0, 0, s[0]]) linear_extrude(height=s[1] - s[0], convexity=8) difference() { hbi_dents(78.2, 80.3, 2, 5); hbi_quart(90); } }
module dce_garnit(r0, r1, z) for (d=[0, 2.05]) translate([0, 0, z + d]) linear_extrude(height=0.85, convexity=6) difference() { circle(r1, $fn=60); circle(r0, $fn=60); for (k=[0:11]) rotate(k*30) translate([(r0 + r1)/2, 0]) rotate(24) square([40, 1.6], center=true); }
module dce_k1_garnitures() hbi() for (i=[0:3]) dce_garnit(63.4, 76.6, 118.05 + 5*i);
module dce_k2_garnitures() hbi() for (i=[0:2]) dce_garnit(39.4, 49.8, 123.05 + 5*i);
module dce_cloison() dce_0() { hyc_revolution([[36.05, 84], [44, 84], [44, 93.5], [109.9, 93.5], [109.9, 97], [36.05, 97]], fn_mid); for (k=[0:11]) rotate(k*30) translate([43.9, -2, 90]) cube([50, 4, 3.6]); }
module dce_joint_entree() dce_0(84.5) hyc_joint(20.05, 36.05, 8);

// ================================================================ ARBRES PRIMAIRES : 2 creux (carmin), 1 plein (orange), arbre de pompe au centre
module dce_primaire2() dce_0() { difference() { union() { translate([0, 0, 118]) hyc_cannelures(21.9, 19.5, 24); translate([0, 0, 137.4]) cylinder(r=20.6, h=168.4, $fn=48); translate([0, 0, 198]) cylinder(r=23, h=4, $fn=48); } translate([0, 0, 110]) cylinder(r=14.6, h=210, $fn=40); }
    dce_prim(1, 20.5); dce_prim(3, 20.5); }
module dce_primaire1() dce_0() { difference() { union() { translate([0, 0, 107.5]) hyc_cannelures(14.3, 12, 20); translate([0, 0, 119.4]) cylinder(r=13.6, h=264.6, $fn=40); translate([0, 0, 383.9]) cylinder(r=12.5, h=40.1, $fn=40); }
        translate([0, 0, 100]) cylinder(r=6, h=340, $fn=24); }
    dce_prim(2, 13.5); dce_prim(0, 13.5); }
module dce_pignon5() dce_0() dce_prim(4, 12.55);
module dce_arbre_pompe() dce_0(103) { cylinder(r=5.4, h=374, $fn=24); }
module dce_aig_primaire() dce_0() for (z=[150, 270]) translate([0, 0, z]) mel_bague(13.65, 14.55, 16);

// ================================================================ ARBRES SECONDAIRES (vert), pignons fous (gris), inverseur (violet)
module dce_secondaire1() dce_1() { hyc_revolution([[0, 184], [14, 184], [14, 199], [20, 199.5], [20, 229], [17, 230], [17, 384], [15, 384.5], [15, 406], [0, 406]], 48);
    translate([0, 0, 200]) dce_roue(DCE_P[0], DCE_P[3], 28, 19, 0, -1); for (y=[259, 336]) translate([0, 0, y]) hyc_cannelures(17.2, 18, 26); }
module dce_secondaire2() dce_2() { hyc_revolution([[0, 184], [14, 184], [14, 199], [20, 199.5], [20, 229], [17, 230], [17, 384], [15, 384.5], [15, 402.5], [13.5, 403], [13.5, 456], [0, 456]], 48);
    translate([0, 0, 200]) dce_roue(DCE_P[1], DCE_P[3], 28, 19, DCE_P2, -1); translate([0, 0, 259]) hyc_cannelures(17.2, 18, 26); }
function dce_sy(i) = [1, 0, 1, 0, 3, 2][i];                                  // synchroniseur de chaque rapport
module dce_fou(i) dce_s(i) { b = i == 4 ? 17 : 21; translate([0, 0, DCE_G[i][2]]) dce_roue(DCE_G[i][1], dce_m(i), DCE_G[i][3], b, dce_ph(i), -1);
    translate([0, 0, DCE_S[dce_sy(i)]]) mirror([0, 0, DCE_G[i][2] > DCE_S[dce_sy(i)] ? 0 : 1]) bma_crabots(b); }
module dce_fou_ar() dce_2() { translate([0, 0, 231]) dce_roue(DCE_R[3], DCE_R[4], 15, 21, DCE_PR, -1); translate([0, 0, DCE_S[2]]) mirror([0, 0, 1]) bma_crabots(21); }
module dce_aig(j, s) hyc_y(dce_ax(j), DCE_S[j] + (s > 0 ? 13 : -35)) bma_aiguilles(j == 3 ? 13.5 : 17, j == 3 ? 17 : 21, 22);
module dce_inverseur() dce_i() { hyc_revolution([[0, 182.5], [10, 182.5], [10, 192], [13, 193], [13, 383], [10, 384], [10, 402], [0, 402]], 40);
    translate([0, 0, 367]) dce_roue(DCE_R[1], dce_m(0), 15, 12, DCE_PI, -1); translate([0, 0, 231]) dce_roue(DCE_R[2], DCE_R[4], 15, 12, 0, 1); }
module dce_arret(k) if (k == 1) dce_1(402.6) bma_circlip(15.05); else dce_2(452.5) bma_circlip(13.55);
module dce_entretoise(k) hyc_y(k == 1 ? DCE_1 : DCE_2, 305.4) mel_bague(17.05, k == 1 ? 23 : 20, k == 1 ? 2.2 : 78.2);     // séparée de l'arbre : sans elle, les pignons ne s'enfileraient pas

// ================================================================ SYNCHRONISEURS : j = 0 (2e/4e), 1 (1re/3e), 2 (6e/arrière), 3 (5e)
module dce_y(j) hyc_y(dce_ax(j), DCE_S[j]) children();
module dce_sy_moyeu(j) dce_y(j) bma_moyeu(j == 3 ? 13.55 : 17.05);
module dce_sy_clavettes(j) dce_y(j) { for (k=[0:2]) rotate(k*120 - 90) { translate([26.7, -4.5, -8]) cube([4.4, 9, 16]); translate([31, -4.5, 0]) rotate([-90, 0, 0]) linear_extrude(height=9) polygon([[0, -2.2], [1.3, -1], [1.3, 1], [0, 2.2]]); }
    for (z=[-6.8, 5.6]) translate([0, 0, z]) mel_bague(25.3, 26.75, 1.2); }     // clavettes de bma_clavettes, ressorts circulaires à section carrée
module dce_sy_baladeur(j) dce_y(j) bma_baladeur();
module dce_sy_bague(j, s) dce_y(j) bma_bague(s);

// ================================================================ FOURCHETTES : fourreaux qui coulissent sur deux axes fixes, vérins de part et d'autre
module dce_axe(k) hyc_y(DCE_L[k], k == 0 ? 186 : 230) cylinder(r=7, h=[214, 240][k], $fn=32);
module dce_fourche(j) let(p = DCE_L[j < 2 ? 0 : 1], c = dce_ax(j), t = atan2(p[1] - c[1], p[0] - c[0]), l = j == 3 ? 8 : 11) difference() {
    union() { dce_p(DCE_S[j] - 3.8, 7.6) bma_bras(c, t - 88, t + 88, 38.4, 48.5, p, 10); hyc_y(p, DCE_S[j] - l) cylinder(r=10.4, h=2*l, $fn=32); }
    hyc_y(p, 100) cylinder(r=7.05, h=400, $fn=32); }
module dce_verins(j) for (y=[[232, 288], [309, 365], [232, 288], [409, 459]][j]) hyc_y(DCE_L[j < 2 ? 0 : 1], y) { h = y == 459 ? 11 : 16; mel_bague(7.05, 10.4, h); }

// ================================================================ DIFFÉRENTIEL
DCE_YD = 216;
module dce_trous() dce_4(180) for (k=[0:9]) rotate(k*36) translate([85.5, 0, 0]) cylinder(r=3.7, h=60, $fn=16);
module dce_couronne() difference() { dce_4(200) dce_roue(DCE_P[2], DCE_P[3], 28, 80, DCE_PC, 1); dce_trous(); dce_4() for (z=[199, 225]) translate([0, 0, z]) mel_bague(94, 112, 4); }
module dce_boitier() difference() { dce_4() hyc_diff_boitier(172, DCE_YD, 277, 193, 91); dce_trous(); }
module dce_satellites() dce_4() hyc_diff_pignons(DCE_YD);
module dce_couronne_vis() dce_4(193) for (k=[0:9]) rotate(k*36) translate([85.5, 0, 0]) rotate([180, 0, 0]) mel_vis(3.6, 18, 9, 3.3);
// ================================================================ ROULEMENTS ET JOINTS DE SORTIE
module dce_roul_e() dce_0(184) hyc_billes(20.65, 40, 11);        module dce_roul_eb() dce_0(385) hyc_billes(12.55, 31, 17);
module dce_roul_s(k) hyc_y(k == 1 ? DCE_1 : DCE_2, 184) bma_rouleaux(14, 32, 14);
module dce_roul_sb(k) hyc_y(k == 1 ? DCE_1 : DCE_2, 385) hyc_billes(15, 36, 17);
module dce_roul_d(c) if (c == 0) dce_4(172) translate([0, 0, 14]) mirror([0, 0, 1]) bma_conique(27, 42, 14); else dce_4(263) bma_conique(27, 42, 14);
module dce_joint_s(c) translate([DCE_4[0], c == 0 ? 158 : 291, DCE_4[1]]) mirror([0, c == 0 ? 1 : 0, 0]) rotate([90, 0, 0]) hyc_joint(17.5, 26.5, 10);

// ================================================================ POMPE À HUILE : engrenage intérieur à croissant, menée par le tambour à travers l'arbre primaire 1
DCE_PO = [13, 18, 2.4]; DCE_PE = DCE_PO[2]*(DCE_PO[1] - DCE_PO[0])/2;
module dce_pompe_corps() dce_0(457) difference() { union() { cylinder(r=37, h=20.9, $fn=fn_mid); }
    translate([DCE_PE, 0, 5]) cylinder(r=28.1, h=20, $fn=fn_mid); translate([0, 0, -1]) cylinder(r=5.6, h=30, $fn=24); }
module dce_pompe_croissant() dce_0(462) linear_extrude(height=12) difference() { translate([DCE_PE, 0]) circle(DCE_PO[2]*(DCE_PO[1]/2 - 1.15), $fn=60); circle(DCE_PO[2]*(DCE_PO[0]/2 + 1.1), $fn=60); translate([-54, -30]) square([62, 60]); }
module dce_pompe_rotor() dce_0(462.1) hyc_roue(DCE_PO[0], DCE_PO[2], 12, 5.45, 180/DCE_PO[0], 0);
module dce_pompe_anneau() dce_0(462.1) translate([DCE_PE, 0, 0]) linear_extrude(height=12, convexity=6) difference() { circle(28, $fn=fn_mid); let(z = DCE_PO[1], m = DCE_PO[2]) for (k=[0:z-1]) rotate(k*360/z) polygon([for (q=[[-1.15, 0.265], [0, 0.315], [1.3, 0.225]], s=[1]) let(r = m*(z/2 + q[0])) r*[cos(q[1]*360/z), sin(q[1]*360/z)], for (q=[[1.3, 0.225], [0, 0.315], [-1.15, 0.265]]) let(r = m*(z/2 + q[0])) r*[cos(q[1]*360/z), -sin(q[1]*360/z)]]); circle(DCE_PO[2]*(DCE_PO[1]/2 - 1.1), $fn=60); }

// ================================================================ CARTERS (translucides)
module dce_c(a, r) translate(a) circle(r, $fn=fn_mid);
DCE_ZM = 290; DCE_YM = 295; DCE_XM = 107;                                    // centre et plan d'appui de la mécatronique
module dce_2d(d, dif=true) offset(r=d) offset(r=-14, $fn=40) offset(delta=14) { hull() { dce_c(DCE_1, 70); dce_c([88, 356], 12); dce_c([88, 222], 12); dce_c(DCE_I, 50); dce_c(DCE_2, 53); dce_c(DCE_L[0], 17); dce_c(DCE_L[1], 17); } if (dif) dce_c(DCE_4, 131); }
module dce_2f(d) offset(r=d) hull() { dce_c(DCE_0, 48); dce_c(DCE_1, 40); dce_c(DCE_2, 54); dce_c(DCE_L[1], 17); }
function dce_v2(L) = [for (q=L, t=q[2]) q[0] + q[1]*[cos(t), sin(t)]];
DCE_VB = dce_v2([[DCE_1, 84, [130]], [DCE_L[0], 31, [100]], [[88, 356], 26, [40, 80]], [[88, 222], 26, [-40]], [DCE_L[1], 31, [-50]], [DCE_4, 145, [115, 150, 190, 225, 262, 300]]]);
DCE_VF = dce_v2([[DCE_1, 53, [95, 145, 195]], [DCE_0, 61, [20, 75]], [DCE_2, 67, [-20, 190]], [DCE_L[1], 30, [250, -50]]]);
module dce_or(V, r) for (p=V) translate(p) circle(r, $fn=24);
module dce_tube(a, y0, y1, r0, r1) hyc_y(a, y0) mel_bague(r0, r1, y1 - y0);
module dce_cloche() difference() { union() {
        dce_0() hyc_revolution([[153, 0], [176, 0], [176, 10], [163, 14], [160, 80], [126, 112], [118, 183], [110, 183], [110, 92], [150, 76], [153, 60]], 72);
        dce_p(182.1, 9) difference() { union() { dce_2d(7); dce_c(DCE_0, 118); dce_or(DCE_VB, 9); } dce_or(DCE_VB, 4.2); dce_c(DCE_0, 40.05); dce_c(DCE_1, 32.05); dce_c(DCE_2, 32.05); dce_c(DCE_4, 42.1); dce_c(DCE_I, 10.05); dce_c(DCE_L[0], 7.05); }
        dce_tube(DCE_0, 191, 196, 40.05, 44); dce_tube(DCE_1, 191, 198, 32.05, 35.5); dce_tube(DCE_2, 191, 198, 32.05, 35.5);
        dce_tube(DCE_4, 172, 186, 42.1, 48); dce_tube(DCE_4, 157, 172.1, 26.6, 48);
        for (a=[20:40:340]) dce_0() rotate(a) translate([158, -3, 10]) cube([14, 6, 66]); }
    dce_0(190) cylinder(r=40.05, h=20, $fn=fn_mid); dce_1(190) cylinder(r=32.05, h=20, $fn=fn_mid); dce_2(190) cylinder(r=32.05, h=20, $fn=fn_mid); dce_4(188.8) mel_bague(74, 98, 10);     // têtes des vis de couronne
    for (k=[0:8]) dce_0(-5) rotate(k*40 + 0) translate([168, 0, 0]) cylinder(r=5.2, h=30, $fn=14); }
module dce_bossages() { dce_p(196, 40) translate([40, 0]) translate([-29, 366]) square([58, 61]); dce_p(270, 100) translate([-14, 366]) square([92, 61]); }
module dce_carter() difference() { union() {
        dce_p(191.2, 86) difference() { dce_2d(7); dce_2d(0); }
        dce_p(191.2, 9) difference() { union() { dce_2d(7); dce_or(DCE_VB, 9); } dce_2d(0); }
        dce_p(277, 7) difference() { dce_2d(7); dce_2d(0, false); dce_c(DCE_4, 42.2); }
        dce_p(283.9, 101.2) difference() { dce_2d(7, false); dce_2d(0, false); }
        dce_p(385, 17) difference() { dce_2d(7, false); dce_c(DCE_0, 31.05); dce_c(DCE_1, 36.05); dce_c(DCE_2, 36.05); dce_c(DCE_I, 10.05); for (p=DCE_L) dce_c(p, 7.05); }
        dce_p(392, 10) difference() { dce_or(DCE_VF, 9); offset(delta=-1) dce_2d(7, false); }
        dce_tube(DCE_4, 263, 279, 42.1, 48); dce_tube(DCE_4, 278.9, 292, 26.6, 48);
        difference() { dce_bossages(); dce_p(180, 220) dce_2d(0, false); }
        translate([DCE_L[1][0], 340, DCE_L[1][1] - 33]) cylinder(r=14, h=10, $fn=32); }
    dce_p(180, 40) dce_or(DCE_VB, 4.2); dce_p(380, 40) dce_or(DCE_VF, 4.2);
    translate([80, DCE_YM - 48, DCE_ZM - 52]) cube([40, 96, 104]);
    translate([40, 216, 350]) cylinder(r=21.1, h=90, $fn=48);
    translate([DCE_L[1][0], 340, DCE_L[1][1] - 40]) cylinder(r=8.1, h=30, $fn=28); }
module dce_couvercle5() { dce_p(402.2, 78) difference() { dce_2f(6); dce_2f(0); } dce_p(478, 6) dce_2f(6); dce_p(402.2, 9) difference() { union() { dce_2f(6); dce_or(DCE_VF, 9); } dce_2f(0); dce_or(DCE_VF, 4.2); }
    dce_tube(DCE_0, 460, 478.1, 37.1, 41); }
module dce_vis_carter() for (p=DCE_VB) hyc_y(p, 200.3) mel_vis(4, 17, 10, 5);
module dce_vis_couvercle5() for (p=DCE_VF) hyc_y(p, 411.3) mel_vis(4, 18, 10, 5);
module dce_bouchon() translate([DCE_L[1][0], 340, DCE_L[1][1] - 33]) rotate([180, 0, 0]) translate([0, 0, 1.6]) mel_vis(8, 11, 19, 9);
module dce_rondelle() translate([DCE_L[1][0], 340, DCE_L[1][1] - 34.6]) mel_bague(8.1, 12.6, 1.5);

// ================================================================ MÉCATRONIQUE : bloc hydraulique, électrovannes, calculateur ; couvercle et joint
module dce_m() translate([DCE_XM, DCE_YM, DCE_ZM]) children();
module dce_bloc() dce_m() difference() { union() { translate([17, 0, 0]) rbox([24, 134, 142], 5); for (s=[-1, 1], t=[-1, 1]) translate([0.1, s*58, t*62]) rotate([0, 90, 0]) cylinder(r=7, h=8, $fn=20); for (y=[-34, 0, 34]) translate([-9, y, 36]) rotate([0, 90, 0]) cylinder(r=5, h=16, $fn=20); }
    for (y=[-54:12:54], z=[66]) translate([29, y, z]) rotate([0, 90, 0]) cylinder(r=3.6, h=6, center=true, $fn=16); }
module dce_electrovannes() dce_m() translate([28.9, 0, 0]) for (i=[0:4], j=[0, 1]) translate([0, -50 + 25*i, 12 + 30*j]) rotate([0, 90, 0]) { cylinder(r=10.4, h=20, $fn=32); translate([0, 0, 19.9]) cylinder(r=6, h=3, $fn=28); }
module dce_calculateur() dce_m() { translate([38, 0, -34]) rbox([18, 126, 56], 4); translate([46.8, -46, -34]) rotate([0, 90, 0]) { cylinder(r=15, h=25, $fn=36); }
    for (y=[-25, 25]) translate([32, y - 6, -8]) cube([4, 12, 10]); }
module dce_calculateur_plaque() dce_m() translate([46.9, 18, -34]) rotate([0, 90, 0]) { linear_extrude(height=2) rrect(44, 78, 4); for (y=[-30:10:30]) translate([-18, y - 1.5, 1.9]) cube([36, 3, 4]); }
module dce_couvercle_m(d=0) dce_m() difference() { rotate([0, 90, 0]) translate([0, 0, 2]) union() { linear_extrude(height=58) rrect(156, 160, 14); linear_extrude(height=6) rrect(180, 180, 16); }
    rotate([0, 90, 0]) translate([0, 0, 1]) linear_extrude(height=54) rrect(148, 152, 11); translate([40, -46, -34]) rotate([0, 90, 0]) cylinder(r=16, h=40, $fn=36);
    for (y=[-83, 0, 83], z=[-84.5, 84.5]) translate([0, y, z]) rotate([0, 90, 0]) cylinder(r=3.2, h=20, $fn=16); }
module dce_joint_m() dce_m() rotate([0, 90, 0]) linear_extrude(height=1.9) difference() { rrect(180, 180, 16); rrect(149, 153, 11); for (y=[-83, 0, 83], z=[-84.5, 84.5]) translate([z, y]) circle(3.4, $fn=16); }
module dce_vis_m() dce_m() for (y=[-83, 0, 83], z=[-84.5, 84.5]) translate([8.1, y, z]) rotate([0, 90, 0]) mel_vis(3, 7, 8, 4);

// ================================================================ FILTRE (cartouche dans une cuve vissée sur la boîte) ET ÉCHANGEUR
module dce_f(z=0) translate([40, 216, 427 + z]) children();
module dce_filtre_papier() dce_f(-30) linear_extrude(height=78, convexity=8) difference() { polygon([for (k=[0:71]) let(r = k%2 == 0 ? 18.4 : 14.5) [r*cos(k*5), r*sin(k*5)]]); circle(9, $fn=32); }
module dce_filtre_embouts() dce_f() { translate([0, 0, -32]) mel_bague(6.2, 19, 2); translate([0, 0, 48]) mel_bague(8, 19, 2); }
module dce_filtre_cuve() dce_f() difference() { union() { translate([0, 0, 0.2]) cylinder(r=26, h=6, $fn=48); cylinder(r=23.6, h=54, $fn=48); translate([0, 0, 53.9]) cylinder(r1=23.6, r2=17, h=5, $fn=48); translate([0, 0, 58.8]) hex(24, 11); translate([0, 0, -9]) mel_bague(19.6, 21, 9.1); for (k=[0:11]) rotate(k*30) translate([22.8, -1.2, 6]) cube([2.4, 2.4, 46]); } translate([0, 0, -10]) cylinder(r=19.6, h=61, $fn=48); }
module dce_filtre_joint() dce_f() mel_bague(26.1, 28.4, 2);
module dce_echangeur() translate([32, 320, 427.1]) { for (k=[0:7]) translate([0, 0, k*5]) { linear_extrude(height=3.4) rrect(84, 92, 14); translate([0, 0, 3.3]) linear_extrude(height=1.8) rrect(78, 86, 12); } translate([0, 0, 40]) linear_extrude(height=3) rrect(84, 92, 14); for (y=[-30, 30]) translate([18, y, 42.9]) { cylinder(r=8, h=20, $fn=28); translate([0, 0, 15]) cylinder(r=9.4, h=3, $fn=28); } }

// ================================================================ BIDON D'HUILE
module dce_huile_place() translate([60, 640, -420]) rotate(72) translate([-430, -330, 0]) children();
module dce_t(t, s) text(t, size=s, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=4);

// ================================================================ REPÈRE : boîte dépliée, f = 0 (3e, K1 fermé), 1 (passage), 2 (4e, K2 fermé)
DCE_QY = [-560, -190, 180]; DCE_QW = 330;
module dce_q(f, x=0) translate([60 + x, DCE_QY[f], -30]) hbi_plan() children();
module dce_e(h) linear_extrude(height=h, convexity=6) children();
module dce_b(y0, w, v0, v1, h=8) translate([y0 - 95, v0]) dce_e(h) square([w, v1 - v0]);
module dce_bs(y0, w, v0, v1, h=8) { dce_b(y0, w, v0, v1, h); dce_b(y0, w, -v1, -v0, h); }                                  // symétrique par rapport à l'arbre primaire
module dce_g(i, sec, h=8) let(r = dce_m(i)*DCE_G[i][sec]/2 - 0.6, v = sec == 0 ? 0 : -DCE_A1) dce_b(DCE_G[i][2], DCE_G[i][3], v - r, v + r, h);
module dce_q_tambour(f) dce_q(f) { dce_b(88, 14, -12, 12); dce_b(100, 7, -84, 84); dce_bs(106.9, 62, 79, 84); dce_bs(112, 6, 60, 79.1); dce_bs(f == 0 ? 126 : 131, 6, 60, 79.1); dce_bs(143, 6, 38, 56); dce_bs(f == 2 ? 157 : 162, 6, 38, 56); dce_bs(168, 5, 38, 84); }
module dce_q_k1(f) dce_q(f) { dce_bs(f == 0 ? 118 : 121.5, 8, 7, 78); dce_b(118, 306, -7, 7, 7); dce_g(0, 0); dce_g(2, 0); dce_g(4, 0); }
module dce_q_k2(f) dce_q(f) { dce_bs(f == 2 ? 149 : 152.5, 8, 11, 55); dce_bs(149, 157, 11, 18, 7); dce_bs(231, 15, 17.9, dce_m(1)*12); dce_bs(290, 15, 17.9, dce_m(3)*18); }
module dce_q_vert(f) dce_q(f) { dce_b(184, 222, -DCE_A1 - 9, -DCE_A1 + 9, 6); dce_b(200, 28, -DCE_A1 - 28, -DCE_A1 + 28); dce_b(200, 28, -165, -DCE_A1 - 28.8); dce_g(2, 1, 9); dce_g(3, 1, 9); }
module dce_q_gris(f) dce_q(f) { dce_g(0, 1); dce_g(1, 1); }
module dce_q_bleu(f) dce_q(f) { dce_b(265.5, 24, -DCE_A1 - 40, -DCE_A1 + 40, 11); dce_b(323.5, 24, -DCE_A1 - 40, -DCE_A1 + 40, 11); }
module dce_ligne(P, w) for (i=[0:len(P) - 2]) hull() for (p=[P[i], P[i + 1]]) translate([p[0] - 95, p[1]]) circle(w, $fn=16);
module dce_q_trajet(f) dce_q(f) translate([0, 0, 10.9]) dce_e(3) { v = -DCE_A1; h = f == 0 ? 70 : 47; y = f == 0 ? 122 : 153; g = f == 0 ? 315.5 : 297.5;
    dce_ligne(concat([[70, 0], [103.5, 0], [103.5, h], [y, h]], f == 0 ? [[y, 0], [g, 0]] : [[y, 14.5], [g, 14.5]], [[g, v], [214, v], [214, -150]]), 2.6);
    translate([214 - 95, -150]) rotate(-90) hbi_fleche(34, 10); }
module dce_q_plaque(f) dce_q(f, -4) translate([DCE_QW/2, -212]) dce_e(4) rrect(DCE_QW, 62, 7);
DCE_T = [["RAPPORT IMPAIR : 3e", "K1 fermé, 4e déjà engagée"], ["PASSAGE 3e - 4e", "K1 s'ouvre, K2 se ferme"], ["RAPPORT PAIR : 4e", "K2 fermé, K1 ouvert"]];
module dce_q_texte(f) dce_q(f) { translate([DCE_QW/2, -212, -0.05]) dce_e(1.4) { translate([0, 13]) dce_t(DCE_T[f][0], 21); translate([0, -14]) dce_t(DCE_T[f][1], 17.5); }
    if (f != 1) { for (q=[["3", 315.5, -112], ["4", 297.5, -112]]) translate([q[1] - 95, q[2], 8.9]) dce_e(2.2) dce_t(q[0], 14); } }
// passage : couple transmis par chaque embrayage, en croix
module dce_c_axes() dce_q(1) { translate([30, -150]) dce_e(6) { square([280, 5]); square([5, 235]); translate([279, 2.5]) hbi_fleche(20, 9); } translate([-50, 0]) { } }
module dce_c_k1() dce_q(1) translate([0, 0, 6]) { dce_e(5) dce_ligne([[135, 40], [215, 40], [315, -130], [395, -130]], 6); translate([72, 66]) dce_e(5) dce_t("K1", 30); }
module dce_c_k2() dce_q(1) translate([0, 0, 11.1]) { dce_e(5) dce_ligne([[135, -141], [215, -141], [315, 40], [395, 40]], 6); translate([268, 66]) dce_e(5) dce_t("K2", 30); }
module dce_c_texte() dce_q(1) dce_e(5) { translate([165, -168]) dce_t("temps", 17); translate([14, -30]) rotate(90) dce_t("couple transmis", 17); }
module dce_huile() dce_huile_place() hep_huile();  module dce_huile_bouchon() dce_huile_place() hep_huile_bouchon();
module dce_huile_etiquette() dce_huile_place() translate([430, 298.8, 245]) rotate([90, 0, 0]) linear_extrude(height=0.8) difference() { rrect(86, 96, 5); translate([0, 16]) dce_t("HUILE", 17); translate([0, -14]) dce_t("DCT", 26); }
