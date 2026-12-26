// Thème BOÎTE AUTOMATIQUE À CONVERTISSEUR DE COUPLE : 6 rapports, un train simple et un train double (disposition Lepelletier), montage transversal.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut. Arbres parallèles à Y, moteur thermique à droite (y < 0).
// Chaque axe se dessine le long de +Z local, avec z local = y véhicule. Convertisseur, pompe, bloc hydraulique, crépine, carter d'huile et différentiel : boite_cvt.scad.
// Teintes : orange = relié au moteur, bleu = porte-satellites, vert = vers les roues, brun = disques garnis.
// Pièces en position montée ; l'éclaté est fait par le visualiseur.
include <boite_cvt.scad>
use <hybride_boite_integree.scad>
use <hybride_epicycloidal.scad>
fn_hi = 90; fn_mid = 56;                                                      // allège les modules repris, dans cette vue seulement

// ================================================================ CINÉMATIQUE
BAU_Z1 = [50, 20, 90, 5];                                                    // train simple : soleil fixe, satellite, couronne menée par le moteur, nombre
BAU_Z2 = [36, 44, 96, 26, 20, 4];                                            // train double : petit soleil, grand soleil, couronne, satellite long, satellite court, nombre de paires
assert(BAU_Z1[2] == BAU_Z1[0] + 2*BAU_Z1[1] && BAU_Z2[2] == BAU_Z2[1] + 2*BAU_Z2[3], "couronne = soleil + 2 satellites");
assert(hyc_epi_ok(BAU_Z1) && (BAU_Z2[1] + BAU_Z2[2]) % BAU_Z2[5] == 0 && (BAU_Z2[2] - BAU_Z2[0]) % BAU_Z2[5] == 0, "satellites équidistants impossibles");
// organes serrés, dans l'ordre E1 E2 E3 F1 F2 RL. E1 : porte-satellites 1 -> petit soleil ; E2 : entrée -> porte-satellites 2 ; E3 : porte-satellites 1 -> grand soleil ; F1 bloque le grand soleil ; F2 et RL bloquent le porte-satellites 2
BAU_TAB = [["AR", [0, 0, 1, 0, 1, 0], -3.394], ["1", [1, 0, 0, 0, 0, 1], 4.148], ["2", [1, 0, 0, 1, 0, 0], 2.370], ["3", [1, 0, 1, 0, 0, 0], 1.556], ["4", [1, 1, 0, 0, 0, 0], 1.155], ["5", [0, 1, 1, 0, 0, 0], 0.859], ["6", [0, 1, 0, 1, 0, 0], 0.686]];
BAU_X = BAU_Z1[2]/(BAU_Z1[0] + BAU_Z1[2]);                                   // vitesse du porte-satellites 1 pour 1 tour d'entrée
// vitesse de la couronne 2 pour 1 tour d'entrée : a wa = (a + r) c - r w (grand soleil), p wp = r w - (r - p) c (petit soleil)
function bau_w(e) = let(p = BAU_Z2[0], a = BAU_Z2[1], r = BAU_Z2[2], C = e[1] ? 1 : e[4] || e[5] ? 0 : undef, S = e[2] ? BAU_X : e[3] ? 0 : undef, s = e[0] ? BAU_X : undef)
    !is_undef(C) && !is_undef(S) ? ((a + r)*C - a*S)/r : !is_undef(C) ? (p*s + (r - p)*C)/r : let(c = (p*s + a*S)/(a + p)) ((a + r)*c - a*S)/r;
for (t=BAU_TAB) assert(abs(1/bau_w(t[1]) - t[2]) < 0.001, str("rapport faux : ", t[0]));
echo(rapports=[for (t=BAU_TAB) 1/bau_w(t[1])], ouverture=bau_w(BAU_TAB[6][1])/bau_w(BAU_TAB[1][1]));

// ---------------------------------------------------------------- axes : P boîte et D différentiel repris de la CVT, C arbre intermédiaire
BAU_ZA = 44; BAU_ZB = 56; BAU_MA = 2.6;                                       // pignon de sortie, roue de l'arbre intermédiaire
BAU_PC = BAU_MA*(BAU_ZA + BAU_ZB)/2;
BAU_C = let(v = BCV_P - BCV_D, d = norm(v), t = atan2(v[1], v[0]) + acos((d*d + BCV_23*BCV_23 - BAU_PC*BAU_PC)/(2*d*BCV_23))) BCV_D + BCV_23*[cos(t), sin(t)];
assert(abs(norm(BAU_C - BCV_P) - BAU_PC) < 1e-6 && abs(norm(BAU_C - BCV_D) - BCV_23) < 1e-6, "les axes ne ferment pas");
echo(axe_C=BAU_C, descente=BAU_ZB/BAU_ZA*BCV_ZD/BCV_ZC);
module bau_p(y=0) hyc_y(BCV_P, y) children();
module bau_c(y=0) hyc_y(BAU_C, y) children();

// ---------------------------------------------------------------- dentures allégées : flancs en n segments (corde à l'intérieur du profil, donc sans interférence)
function bau_ctr(z, E, ph, n=2) = let(rb = E[0], hb = E[1], ra = E[2], rf = E[3], r0 = max(rb + 0.01, rf), fl = [for (i=[0:n]) let(q = r0 + (ra - r0)*i/n) [q, hb - hyc_inv(rb, q)]], pied = rf < r0 - 0.05)
    [for (k=[0:z-1]) let(c = ph + 360*k/z) each concat(pied ? [rf*[cos(c - fl[0][1]), sin(c - fl[0][1])]] : [], [for (p=fl) p[0]*[cos(c - p[1]), sin(c - p[1])]],
        [for (i=[n:-1:0]) fl[i][0]*[cos(c + fl[i][1]), sin(c + fl[i][1])]], pied ? [rf*[cos(c + fl[0][1]), sin(c + fl[0][1])]] : [])];
function bau_ext(z, m) = let(r = z*m/2) [r*cos(HYC_AT), 90/z - HYC_JEU/r*180/PI + mel_inv(HYC_AT), r + 0.95*m, r - 1.2*m];
module bau_dent(z, E, w, bore, ph, tw=0, n=2) linear_extrude(height=w, twist=tw, slices=tw == 0 ? 1 : 2, convexity=8) difference() { polygon(bau_ctr(z, E, ph, n)); circle(bore, $fn=bore < 10 ? 18 : 40); }
module bau_cour(z, E, w, rext, ph, tw=0, n=2) linear_extrude(height=w, twist=tw, slices=tw == 0 ? 1 : 2, convexity=8) difference() { circle(rext, $fn=72); polygon(bau_ctr(z, E, ph, n)); }
module bau_roue(z, m, w, bore, ph, s) bau_dent(z, bau_ext(z, m), w, bore, ph, hyc_torsion(z, m, w, s));
module bau_billes(r0, r1, w, n) { rm = (r0 + r1)/2; e = (r1 - r0)*0.3; mel_bague(r0, r0 + e, w); mel_bague(r1 - e, r1, w); for (k=[0:n-1]) rotate(360*k/n) translate([rm, 0, w/2]) sphere((r1 - r0)*0.27, $fn=8); }
// ---------------------------------------------------------------- outils : cannelures, disques, tambours
module bau_dents(r, h, n, l=0.5) { circle(r, $fn=56); for (k=[0:n-1]) rotate(k*360/n) translate([r - 1 + (h + 1)/2, 0]) square([h + 1, 2*PI*r/n*l], center=true); }
module bau_re(z, h) translate([0, 0, z]) linear_extrude(height=h, convexity=8) children();
module bau_garni(z, w, r0, h, n, r1) bau_re(z, w) difference() { circle(r1, $fn=56); offset(delta=0.12) bau_dents(r0, h, n); }          // cannelé sur le moyeu
module bau_lisse(z, w, r0, r1, h, n) bau_re(z, w) difference() { bau_dents(r1, h, n, 0.45); circle(r0, $fn=56); }                         // cranté dans le tambour
// paquet de n disques garnis entre n + 1 disques lisses, au pas de 5 mm à partir de z
module bau_garnis(z, n, r0, h, m, r1) for (i=[0:n-1]) bau_garni(z + 2.3 + 5*i, 2.4, r0, h, m, r1);
module bau_lisses(z, n, r0, r1, h, m) for (i=[0:n]) bau_lisse(z + 5*i, 2, r0, r1, h, m);
module bau_tambour(z, l, r0, h, n, r1) bau_re(z, l) difference() { circle(r1, $fn=56); offset(delta=0.15) bau_dents(r0, h, n, 0.45); }

// ================================================================ TRAIN SIMPLE (module 1,3)
BAU_M1 = 1.3; BAU_E1 = hyc_epi(BAU_Z1, BAU_M1); BAU_T1 = 480;
module bau_t1_soleil() bau_p() { translate([0, 0, -142.9]) mel_bague(14.9, 30, 4); translate([0, 0, -139]) mel_bague(14.9, 19, 10.1); translate([0, 0, -129]) bau_dent(BAU_Z1[0], BAU_E1[1], 20, 14.9, 0, BAU_T1/BAU_Z1[0]); }
module bau_t1_satellites() bau_p(-129) for (k=[0:4]) rotate(k*72) translate([BAU_E1[0], 0, 0]) rotate(-k*72) bau_dent(BAU_Z1[1], BAU_E1[2], 20, 4.6, hyc_epi_sat(BAU_Z1, k), -BAU_T1/BAU_Z1[1], 1);
module bau_t1_porte() bau_p() {
    bau_re(-133, 3) difference() { circle(69, $fn=72); circle(20, $fn=48); for (k=[0:4]) rotate(k*72 + 36) translate([46, 0]) circle(8, $fn=28); }
    bau_re(-107.5, 2.5) difference() { circle(54, $fn=72); circle(36, $fn=72); }
    for (k=[0:4]) rotate(k*72) { translate([BAU_E1[0], 0, -132]) cylinder(r=4.5, h=27.6, $fn=24); bau_re(-131, 24) rotate(36) translate([45.5, 0]) rrect(12, 16, 3); }
    translate([0, 0, -131]) mel_bague(66, 69, 33); bau_re(-108, 28) difference() { bau_dents(69, 2, 26); circle(66.5, $fn=72); }
    bau_tambour(-98.5, 33, 64, 1.8, 22, 69);
    translate([0, 0, -98.5]) mel_bague(44, 65, 2); translate([0, 0, -97]) mel_bague(44, 46, 7); }
module bau_t1_entree() bau_p() difference() { union() {
        translate([0, 0, -227]) hyc_cannelures(13.6, 13, 20); translate([0, 0, -215]) cylinder(r=13, h=135, $fn=48);
        translate([0, 0, -129]) bau_cour(BAU_Z1[2], BAU_E1[3], 20, 64, hyc_epi_cour(BAU_Z1, 0), -BAU_T1/BAU_Z1[2], 1); translate([0, 0, -109.1]) mel_bague(61, 64, 7);
        bau_re(-103, 2.5) difference() { circle(64, $fn=72); circle(12.9, $fn=48); for (k=[0:7]) rotate(k*45) translate([40, 0]) circle(8, $fn=24); } }
    translate([0, 0, -101]) cylinder(r=9.2, h=22, $fn=36); translate([0, 0, -228]) cylinder(r=4, h=130, $fn=20); }

// ================================================================ TRAIN DOUBLE (module 1,25) : hélice commune, plan de phase z = -14
BAU_M2 = 1.25; BAU_A2 = BAU_M2*(BAU_Z2[1] + BAU_Z2[3])/2; BAU_A3 = BAU_M2*(BAU_Z2[0] + BAU_Z2[4])/2; BAU_D23 = BAU_M2*(BAU_Z2[3] + BAU_Z2[4])/2;
BAU_AN = acos((BAU_A2*BAU_A2 + BAU_A3*BAU_A3 - BAU_D23*BAU_D23)/(2*BAU_A2*BAU_A3));      // écart angulaire satellite long -> satellite court
assert(sqrt(BAU_A2*BAU_A2 + BAU_A3*BAU_A3 - 2*BAU_A2*BAU_A3*cos(360/BAU_Z2[5] - BAU_AN)) > BAU_D23 + 2*BAU_M2, "satellites de deux paires voisines en contact");
function bau_pl(k) = BAU_A2*[cos(90*k), sin(90*k)];  function bau_pc(k) = BAU_A3*[cos(90*k + BAU_AN), sin(90*k + BAU_AN)];
function bau_dir(p, q) = atan2(q[1] - p[1], q[0] - p[0]);
function bau_fl(k) = hyc_phase(BAU_Z2[1], 0, 90*k, BAU_Z2[3]);
function bau_fc(k) = hyc_phase(BAU_Z2[3], bau_fl(k), bau_dir(bau_pl(k), bau_pc(k)), BAU_Z2[4]);
BAU_FS = hyc_phase(BAU_Z2[4], bau_fc(0), 180 + BAU_AN, BAU_Z2[0]);
BAU_FR = let(d = bau_fl(0)*BAU_Z2[3]/360) (d - floor(d))*360/BAU_Z2[2];          // creux de couronne face à une dent du satellite long
for (k=[1:3]) let(q = (hyc_phase(BAU_Z2[4], bau_fc(k), 180 + 90*k + BAU_AN, BAU_Z2[0]) - BAU_FS)*BAU_Z2[0]/360) assert(abs(q - round(q)) < 1e-6, "le petit soleil n'engrène pas avec les quatre satellites courts");
module bau_g(z, z0, w, bore, ph, s) let(t = hyc_torsion(z, BAU_M2, 1, s)) translate([0, 0, z0]) bau_dent(z, bau_ext(z, BAU_M2), w, bore, ph - t*(z0 + 14), t*w, 1);
module bau_t2_grand_soleil() bau_p() { bau_g(BAU_Z2[1], -14, 20, 19.5, 0, 1); translate([0, 0, -62]) mel_bague(19.5, 23, 48.1);
    bau_re(-62.5, 3) difference() { circle(85, $fn=72); circle(19.5, $fn=48); for (k=[0:7]) rotate(k*45) translate([50, 0]) circle(9, $fn=24); }
    bau_tambour(-108, 28, 80.2, 1.8, 26, 85); translate([0, 0, -80.1]) mel_bague(80.4, 85, 18); translate([0, 0, -80]) mel_bague(71, 73, 18);
    bau_re(-104, 27) difference() { bau_dents(85, 2, 30); circle(83, $fn=72); } }
module bau_t2_petit_soleil() bau_p() { bau_g(BAU_Z2[0], 10, 18, 14.5, BAU_FS, -1); translate([0, 0, -66]) mel_bague(14.5, 18, 76.1);
    bau_re(-66.3, 2.5) difference() { circle(49, $fn=72); circle(14.5, $fn=48); for (k=[0:5]) rotate(k*60) translate([33, 0]) circle(7, $fn=24); }
    bau_re(-89.3, 25) difference() { bau_dents(48, 2, 24); circle(45, $fn=72); } }
module bau_t2_satellites_longs() bau_p() for (k=[0:3]) translate(bau_pl(k)) bau_g(BAU_Z2[3], -14, 42, 6.1, bau_fl(k), -1);
module bau_t2_satellites_courts() bau_p() for (k=[0:3]) translate(bau_pc(k)) bau_g(BAU_Z2[4], 10, 18, 5.1, bau_fc(k), 1);
module bau_t2_porte() bau_p() {
    bau_re(-18.5, 3.5) difference() { circle(56, $fn=72); circle(24.5, $fn=48); }
    for (k=[0:3]) { translate(bau_pl(k)) translate([0, 0, -18]) cylinder(r=6, h=49, $fn=24); translate(bau_pc(k)) translate([0, 0, -18]) cylinder(r=5, h=49, $fn=24); bau_re(-16, 46) rotate(90*k + 46) translate([53.2, 0]) rrect(5, 15, 2); }
    bau_re(29, 3) difference() { circle(73, $fn=72); circle(16, $fn=48); }
    translate([0, 0, -14]) mel_bague(70, 73, 45); bau_re(1.5, 27) difference() { bau_dents(73, 2, 28); circle(71, $fn=72); }
    bau_re(31.9, 23) difference() { bau_dents(57, 2, 28); circle(54, $fn=72); } }
module bau_t2_sortie() bau_p() { translate([0, 0, -46]) bau_roue(BAU_ZA, BAU_MA, 22, 40.05, 0, 1); translate([0, 0, -24.1]) mel_bague(40.05, 50, 3.2);
    bau_re(-23.2, 2.3) difference() { circle(66.4, $fn=72); circle(46, $fn=72); } translate([0, 0, -21.1]) mel_bague(62.5, 66.4, 7.2);
    let(t = hyc_torsion(BAU_Z2[2], BAU_M2, 1, -1), r = BAU_Z2[2]*BAU_M2/2) translate([0, 0, -14]) bau_cour(BAU_Z2[2], [r*cos(HYC_AT), 90/BAU_Z2[2] + HYC_JEU/r*180/PI + mel_inv(HYC_AT), r + 1.25*BAU_M2, r - 0.85*BAU_M2], 20, 66.4, BAU_FR, t*20, 1); }
module bau_t2_roulement() bau_p(-45.5) bau_billes(29.05, 40, 20, 16);

// ================================================================ EMBRAYAGES, FREINS, ROUE LIBRE
module bau_e1_garnis() bau_p() bau_garnis(-89.7, 4, 48, 2, 24, 62.5);
module bau_e1_lisses() bau_p() bau_lisses(-89.7, 4, 51.5, 63.8, 1.8, 22);
module bau_e1_piston() bau_p() bcv_rev([[46.1, -96.3], [63.7, -96.3], [63.7, -90], [55, -90], [55, -92.5], [46.1, -92.5]]);
module bau_e3_garnis() bau_p() bau_garnis(-104, 4, 69, 2, 26, 79);
module bau_e3_lisses() bau_p() { bau_lisses(-104, 4, 72.3, 80, 1.8, 26); bau_re(-106.8, 2.5) difference() { circle(80.1, $fn=56); circle(73, $fn=56); } }
module bau_e3_piston() bau_p() bcv_rev([[73.1, -73], [80.2, -73], [80.2, -81.7], [75, -81.7], [75, -79], [73.1, -79]]);
module bau_f1_garnis() bau_p() bau_garnis(-101, 4, 85, 2, 30, 96);
module bau_f1_lisses() bau_p() { bau_lisses(-101, 4, 88.3, 97, 2.4, 24); translate([0, 0, -78.7]) mel_bague(88.5, 99.6, 2.4); }
module bau_f1_piston() bau_p() bcv_rev([[89, -108.7], [97, -108.7], [97, -101.3], [92, -101.3], [92, -104], [89, -104]]);
module bau_f1_cylindre() bau_p() bcv_rev([[87.6, -112], [99.8, -112], [99.8, -102.5], [97.1, -102.5], [97.1, -109], [88.9, -109], [88.9, -105], [87.6, -105]], 64);
module bau_f2_garnis() bau_p() bau_garnis(4.5, 4, 73, 2, 28, 91);
module bau_f2_lisses() bau_p() { bau_lisses(4.5, 4, 76.5, 92, 2.2, 24); translate([0, 0, 1.7]) mel_bague(76.5, 94.2, 2.5); }
module bau_f2_piston() bau_p() bcv_rev([[76.1, 37], [92, 37], [92, 30], [90, 30], [90, 26.8], [80, 26.8], [80, 33], [76.1, 33]], 64);
module bau_e2_garnis() bau_p() bau_garnis(37, 3, 57, 2, 28, 70);
module bau_e2_lisses() bau_p() bau_lisses(37, 3, 60, 70.6, 1.8, 24);
module bau_e2_piston() bau_p() bcv_rev([[40.1, 61], [70.4, 61], [70.4, 54.3], [60, 54.3], [60, 57], [40.1, 57]]);
module bau_e2_arbre() bau_p() difference() { union() { translate([0, 0, -100]) cylinder(r=9, h=21, $fn=36); translate([0, 0, -79.7]) cylinder(r=13, h=157, $fn=48);
        difference() { bau_tambour(35.5, 27, 70.8, 1.8, 24, 74); for (k=[0:35]) rotate(k*10) translate([74, 0, 48]) cube([2, 6, 8], center=true); }
        bau_re(62, 3) difference() { circle(74, $fn=72); for (k=[0:7]) rotate(k*45) translate([30, 0]) circle(5, $fn=20); } translate([0, 0, 56]) mel_bague(38, 40, 6.1); translate([0, 0, 58]) cylinder(r=20, h=7, $fn=48); }
    translate([0, 0, -101]) cylinder(r=3.5, h=170, $fn=20); }
module bau_e2_roulement() bau_p(66) bau_billes(13.05, 26, 12, 9);
module bau_rl() bau_p(-13) { hyc_roue_libre(73.05, 92, 14); bau_re(0, 14) difference() { bau_dents(92.2, 2, 24); circle(91.9, $fn=72); } }

// ================================================================ ARBRE INTERMÉDIAIRE ET DIFFÉRENTIEL
BAU_PB = hyc_phase(BAU_ZA, 0, hyc_dir(BCV_P, BAU_C), BAU_ZB); BAU_PD = hyc_phase(BCV_ZC, 0, hyc_dir(BAU_C, BCV_D), BCV_ZD);
module bau_rd_inter() bau_c() { translate([0, 0, -184]) cylinder(r=14, h=176, $fn=40); translate([0, 0, -169]) cylinder(r=18, h=147, $fn=40); translate([0, 0, -166]) bau_roue(BCV_ZC, BCV_M2, 28, 17.9, 0, 1);
    translate([0, 0, -46]) bau_roue(BAU_ZB, BAU_MA, 22, 58, BAU_PB, -1); bau_re(-40, 10) difference() { circle(58.2, $fn=72); circle(17.9, $fn=40); for (k=[0:5]) rotate(k*60) translate([38, 0]) circle(11, $fn=28); } }
module bau_rd_roulements() bau_c() for (z=[-184, -21]) translate([0, 0, z]) bau_billes(14.02, 30, 14, 9);
module bau_rd_diff_roulements() bcv_d() for (z=[-194, -103]) translate([0, 0, z]) bau_billes(27, 42, 14, 14);
module bau_rd_couronne() bcv_d(-166) bau_roue(BCV_ZD, BCV_M2, 28, 76, BAU_PD, -1);

// ================================================================ CARTERS TRANSLUCIDES
module bau_a4(d) offset(r=d) offset(r=-14, $fn=40) offset(delta=14) { bcv_c(BCV_P, 100); bcv_c(BAU_C, 80); bcv_c(BCV_D, 98); }
module bau_a2(d) offset(r=d) offset(r=-14, $fn=40) offset(delta=14) { bcv_c(BCV_P, 100); bcv_c(BAU_C, 80); }
BAU_V = [for (t=[-22, 18, 56, 94, 132, 165, 202]) BCV_P + 107*[cos(t), sin(t)]];
module bau_rad(a, th, y) translate([a[0], y, a[1]]) rotate([0, 90 - th, 0]) children();                         // +Z local vers l'extérieur
BAU_CE = [75, 52];                                                            // capteur de vitesse d'entrée : angle, y
module bau_ech(x) translate([x, -138, 198]) rotate([90, 0, 90]) children();    // plan de pose de l'échangeur, x local = y
module bau_carter() difference() { union() {
        bcv_x(-184, -90) bau_a4(6); bcv_x(-90.1, -15) bau_a2(6); bcv_x(-15.1, 27) bcv_c(BCV_P, 100.5); bcv_x(17, 27) bcv_oreilles(BAU_V, 9);
        bcv_x(-88, 26) bcv_sump(6); translate([60, -98, 48]) cube([188, 134, 9]); bcv_d(-90.1) cylinder(r=48, h=12, $fn=60); bau_c(-15.1) cylinder(r=36, h=11, $fn=60);
        bau_ech(255) linear_extrude(height=39) rrect(56, 108, 9); translate([190, -70, 285]) cylinder(r=16, h=29, $fn=36); translate([BAU_C[0], -35, BAU_C[1] + 75]) cylinder(r=13, h=19, $fn=32); }
    bcv_x(-168, -106) bau_a4(0); bcv_x(-90, -21) bau_a2(0); bcv_x(-22, 28) bcv_c(BCV_P, 94.5); bcv_x(-82, 20) translate([0, -2]) bcv_sump(0);
    bcv_x(-107, -89) { bcv_c(BCV_P, 100); bcv_c(BAU_C, 30.05); bcv_c(BCV_D, 42.05); } bcv_d(-90) cylinder(r=42.05, h=13, $fn=60); bcv_x(-22, -7) bcv_c(BAU_C, 30.05);
    bcv_x(-185, -167) { bcv_c(BAU_C, 30.05); bcv_c(BCV_P, 38.05); } bcv_d(-179) cylinder(r=96, h=12, $fn=fn_mid); bcv_d(-185) cylinder(r=42.05, h=8, $fn=60);
    bcv_x(16, 28) bcv_oreilles(BAU_V, 4.2); for (y=[-25, 25]) bau_ech(260) translate([0, y]) cylinder(r=7, h=40, $fn=24); for (x=[-20, 20], y=[-46, 46]) bau_ech(282) translate([x, y]) cylinder(r=3.2, h=13, $fn=14);
    translate([190, -70, 270]) cylinder(r=6.1, h=50, $fn=24); translate([BAU_C[0], -35, BAU_C[1] + 60]) cylinder(r=7.6, h=40, $fn=24);
    for (x=[66, 154, 242], y=[-93, 31]) translate([x, y, 47]) cylinder(r=3.2, h=9, $fn=14); }
module bau_carter_palier() { for (y=[-62, 0]) translate([68, y - 7, 60]) cube([7.02, 14, 16]);          // bossages du bloc hydraulique, cloison qui porte le pignon de sortie
    bau_p() { bau_re(-56, 6) difference() { circle(100.3, $fn=72); circle(25, $fn=48); for (k=[0:7]) rotate(k*45) translate([68, 0]) circle(15, $fn=32); } translate([0, 0, -56]) mel_bague(25, 29, 31); } }
module bau_couvercle() { difference() { union() { bcv_x(28, 84) bcv_c(BCV_P, 100.5); bcv_x(28, 37) bcv_oreilles(BAU_V, 9); bau_rad(BCV_P, BAU_CE[0], BAU_CE[1]) translate([0, 0, 90]) cylinder(r=13, h=22, $fn=32);
            for (t=[0:45:315]) bau_p(83.9) rotate(t) translate([32, -2, 0]) cube([62, 4, 5]); }
        bcv_x(26, 78) bcv_c(BCV_P, 94.5); bcv_x(26, 38) bcv_oreilles(BAU_V, 4.2); bau_rad(BCV_P, BAU_CE[0], BAU_CE[1]) translate([0, 0, 60]) cylinder(r=7.6, h=60, $fn=24); }
    bau_p() { translate([0, 0, 66.2]) mel_bague(26.05, 32, 12); bcv_rev([[75, 29], [76, 29], [76, 37.5], [92.2, 37.5], [92.2, 28], [94.7, 28], [94.7, 40.5], [75, 40.5]], 64); } }
module bau_couvercle_vis() for (p=BAU_V) hyc_y(p, 37) mel_vis(4, 26, 11, 6);
module bau_joint_couvercle() bcv_x(27, 28) difference() { union() { bcv_c(BCV_P, 100.4); bcv_oreilles(BAU_V, 8.8); } bcv_c(BCV_P, 94.6); bcv_oreilles(BAU_V, 4.2); }

// ================================================================ REFROIDISSEUR D'HUILE (échangeur eau / huile bridé sur le carter)
module bau_ech_plaques() { bau_ech(295.2) { linear_extrude(height=5, convexity=6) difference() { rrect(56, 108, 9); for (y=[-25, 25]) translate([0, y]) circle(7, $fn=24); for (x=[-20, 20], y=[-46, 46]) translate([x, y]) circle(3.4, $fn=14); }
    for (i=[0:8]) translate([0, 0, 4.9 + 4*i]) linear_extrude(height=3.1) rrect(54, 78, 9); translate([0, 0, 5]) linear_extrude(height=36) rrect(49, 73, 8); translate([0, 0, 40.9]) linear_extrude(height=4) rrect(54, 78, 9); } }
module bau_ech_tubulures() bau_ech(340) for (s=[-1, 1]) translate([s*11, -s*24, 0]) { mel_bague(7.5, 9.5, 26); translate([0, 0, 21]) mel_bague(9, 10.6, 2.5); mel_bague(9, 13, 3); }
module bau_ech_vis() bau_ech(300.2) for (x=[-20, 20], y=[-46, 46]) translate([x, y]) mel_vis(3.1, 17, 9, 5);
module bau_ech_joints() bau_ech(293.9) for (y=[-25, 25]) translate([0, y]) mel_bague(7.5, 10.5, 1.4);

// ================================================================ CAPTEURS
module bau_capteur() { translate([0, 0, 0]) cylinder(r=7.4, h=22, $fn=28); translate([0, 0, 17.1]) { hull() { cylinder(r=12.5, h=5, $fn=28); translate([19, 0]) cylinder(r=7, h=5, $fn=20); } cylinder(r=9, h=16, $fn=28); translate([-26, -7, 6]) cube([24, 14, 11]); } }
module bau_capteur_entree() bau_rad(BCV_P, BAU_CE[0], BAU_CE[1]) translate([0, 0, 95]) { bau_capteur(); translate([0, 0, -19.6]) cylinder(r=6.4, h=20, $fn=24); }
module bau_capteur_sortie() translate([BAU_C[0], -35, BAU_C[1] + 77]) bau_capteur();
module bau_capteur_joint() { bau_rad(BCV_P, BAU_CE[0], BAU_CE[1]) translate([0, 0, 112]) mel_bague(7.5, 9.6, 0.12); }
module bau_position_boitier() translate([190, -70, 314.1]) difference() { union() { linear_extrude(height=15) hull() { circle(24, $fn=48); translate([-34, 0]) circle(15, $fn=32); } translate([-70, -12, 2]) cube([28, 24, 12]); for (y=[-24, 24]) translate([4, y, 0]) cylinder(r=7, h=5, $fn=20); }
    translate([0, 0, -1]) cylinder(r=6.1, h=30, $fn=24); }
module bau_position_axe() translate([190, -70, 0]) { translate([0, 0, 299]) cylinder(r=6, h=45, $fn=24); translate([0, 0, 334]) linear_extrude(height=4) hull() { circle(11, $fn=28); translate([58, 0]) circle(7, $fn=24); } translate([0, 0, 338]) hex(13, 6); translate([58, 0, 337]) { cylinder(r=3, h=7, $fn=16); translate([0, 0, 9]) sphere(6, $fn=24); } }

module bau_txt(t, s) text(t, size=s, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=6);

// ================================================================ REPÈRES (à l'éclaté) : un train simple en trois états, tableau d'enclenchement
BAU_RX = 120; BAU_RZ = -590; BAU_RY = [-560, -215, 130]; BAU_RK = 1.75;
module bau_r(i) translate([BAU_RX, BAU_RY[i], BAU_RZ]) hbi_plan() children();
module bau_t(i) bau_r(i) translate([0, 98, 0]) scale([BAU_RK, BAU_RK, BAU_RK]) children();
module bau_r_couronne(i) bau_t(i) bau_cour(BAU_Z1[2], BAU_E1[3], 12, 66, hyc_epi_cour(BAU_Z1, 0), 0, 1);
module bau_r_soleil(i) bau_t(i) bau_dent(BAU_Z1[0], BAU_E1[1], 12, 19, 0, 0, 1);
module bau_r_satellites(i) bau_t(i) for (k=[0:4]) rotate(k*72) translate([BAU_E1[0], 0, 0]) rotate(-k*72) bau_dent(BAU_Z1[1], BAU_E1[2], 12, 5.1, hyc_epi_sat(BAU_Z1, k), 0, 1);
module bau_r_porte(i) bau_t(i) { bau_re(-5, 4) difference() { circle(56, $fn=72); circle(19, $fn=48); } for (k=[0:4]) rotate(k*72) translate([BAU_E1[0], 0, -2]) { cylinder(r=5, h=17, $fn=28); translate([0, 0, 14.2]) cylinder(r=8.5, h=2.5, $fn=28); } }
module bau_fleche(r, w, a0, a1) let(s = sign(a1 - a0)) { arc2d(r - w/2, r + w/2, a0, a1, 24); polygon([(r - w*1.25)*[cos(a1), sin(a1)], (r + w*1.25)*[cos(a1), sin(a1)], (r + w*0.1)*[cos(a1 + s*w*150/r), sin(a1 + s*w*150/r)]]); }
module bau_r_fl_couronne(i, s) bau_t(i) bau_re(2, 8) bau_fleche(74, 7, 90 + s*42, 90 - s*36);
module bau_r_fl_porte(i, s) bau_t(i) bau_re(16.4, 3) bau_fleche(45.5, 6, 90 + s*70, 90 - s*56);
module bau_r_fl_soleil(i, s) bau_t(i) bau_re(4, 6) bau_fleche(11, 4.2, 90 + s*150, 90 - s*70);
module bau_r_plaque(i) bau_r(i) translate([0, -113, 0]) bcv_re(5) rrect(330, 174, 10);
BAU_RT = [["RÉDUCTION", "entre : couronne", "sort : porte-satellites", "bloqué : soleil", "1,56 tour pour 1 tour"], ["PRISE DIRECTE", "entrent : couronne, soleil", "sort : porte-satellites", "bloqué : rien", "1 tour pour 1 tour"], ["MARCHE ARRIÈRE", "entre : soleil", "sort : couronne", "bloqué : porte-satellites", "1,8 pour 1, à l'envers"]];
assert(abs(1 + BAU_Z1[0]/BAU_Z1[2] - 1.56) < 0.005 && BAU_Z1[2]/BAU_Z1[0] == 1.8, "rapports des panneaux");
module bau_r_ligne(i, l) bau_r(i) translate([0, [-50, -83, -112, -141, -173][l], 4.9]) bcv_re(1.8) bau_txt(BAU_RT[i][l], [25, 19.5, 19.5, 19.5, 20.5][l]);
// tableau : colonnes E1 E2 E3 F1 F2 RL, rapport
BAU_TY = 526; BAU_TX = [-168, -112, -68, -24, 20, 64, 108, 184];
module bau_tab() translate([BAU_RX, BAU_TY, BAU_RZ]) hbi_plan() children();
module bau_tab_plaque() bau_tab() translate([12, 14, 0]) bcv_re(5) rrect(452, 398, 10);
module bau_tab_texte() bau_tab() translate([0, 0, 4.9]) bcv_re(1.8) { translate([0, 188]) bau_txt("ORGANES SERRÉS", 25);
    let(h = ["", "E1", "E2", "E3", "F1", "F2", "RL", "TOURS"]) for (i=[1:7]) translate([BAU_TX[i], 146]) bau_txt(h[i], i == 7 ? 17 : 21);
    for (j=[0:6]) { translate([BAU_TX[0], 108 - 40*j]) bau_txt(BAU_TAB[j][0], 24); translate([BAU_TX[7], 108 - 40*j]) bau_txt(["3,39", "4,15", "2,37", "1,56", "1,15", "0,86", "0,69"][j], 20); }
    for (j=[0:7]) translate([0, 128 - 40*j]) translate([12, 0]) square([430, 1.2], center=true); }
module bau_tab_points(f) bau_tab() translate([0, 0, 4.9]) bcv_re(4) for (j=[0:6], i=[0:5]) if (BAU_TAB[j][1][i] && (i < 3 ? 0 : i < 5 ? 1 : 2) == f) translate([BAU_TX[i + 1], 108 - 40*j]) circle(12.5, $fn=32);

// ================================================================ HUILE
module bau_h() translate([120, 850, -650]) rotate(72) scale(1.25) translate([-430, -330, -110]) children();
module bau_huile() bau_h() hep_huile();  module bau_huile_bouchon() bau_h() hep_huile_bouchon();
module bau_huile_etiquette() bau_h() translate([430, 298.8, 245]) rotate([90, 0, 0]) linear_extrude(height=0.8) difference() { rrect(86, 96, 5); translate([0, 16]) bau_txt("HUILE", 17); translate([0, -14]) bau_txt("ATF", 26); }
