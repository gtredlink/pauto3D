// Thème BOÎTE MANUELLE ROBOTISÉE : la boîte manuelle de boite_manuelle.scad et l'embrayage de embrayage.scad, commandés par des actionneurs.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut ; arbres parallèles à Y, moteur vers -Y.
// Montée : commande électromécanique (moteurs électriques). L'autre conception, électro-hydraulique, est une variante rangée à part.
// Toutes les prises s'ouvrent vers le haut : le faisceau se débranche et se soulève d'un bloc.
include <boite_manuelle.scad>

// ---------------------------------------------------------------- outils
module brb_e() translate([0, -90, 300]) rotate(90) children();                // repère de la vue embrayage : son axe X devient +Y
module brb_ay(p) translate(p) rotate([-90, 0, 0]) children();                 // +Z local vers +Y
module brb_ma(p) translate(p) rotate([90, 0, 0]) children();                  // +Z local vers -Y
module brb_ax(p) translate(p) rotate([0, 90, 0]) children();                  // +Z local vers +X
module brb_courbe(P, r, n=9, fn=12) pipe([for (i=[0:n]) bma_bz(P, i/n)], r, fn);
// moteur électrique à balais, axe +Z, bride à z = 0 : cuve sertie, bossages, palier de fond
module brb_cuve(r, L) { hyc_revolution([[0, 0], [r + 2.4, 0], [r + 2.4, 3], [r, 4], [r, L - 6], [r - 1.2, L - 2.6], [r - 4, L], [r*0.45, L], [r*0.42, L + 5], [r*0.3, L + 6.5], [0, L + 6.5]], 56);
    for (a=[25, 155, 270]) rotate(a) translate([r - 0.8, -5, 5]) cube([2, 10, 3]); }
module brb_prise(w=20, d=13) { difference() { linear_extrude(height=14) rrect(w, d, 3); translate([0, 0, 3]) linear_extrude(height=14) rrect(w - 3, d - 3, 2); }
    translate([-w*0.2, d/2 - 0.4, 7]) cube([w*0.4, 1.4, 2]); for (i=[-1.5:1.5]) translate([i*w*0.19 - 0.5, -0.5, 2.9]) cube([1, 1, 8]); }
module brb_fiche(w=20, d=13) { difference() { translate([0, 0, 4]) linear_extrude(height=20) rrect(w + 4.6, d + 6, 3.6); translate([0, 0, 3]) linear_extrude(height=11.4) rrect(w + 0.7, d + 3.6, 3.2); }
    translate([-w*0.22, d/2 + 2.6, 9]) cube([w*0.44, 2.4, 13]); translate([0, 0, 23.9]) linear_extrude(height=5, scale=0.62) rrect(w, d, 4); }

// ================================================================ BOÎTE : carter percé pour le capteur de régime
BRB_CR = [-20, 133];                                                          // capteur de régime [x, y]
module brb_carter() difference() { union() { bma_carter(); translate([BRB_CR[0], BRB_CR[1], 340]) linear_extrude(height=24) hull() { circle(12, $fn=36); translate([-20, 0]) circle(7, $fn=28); } }
    translate([BRB_CR[0], BRB_CR[1], 300]) { cylinder(r=8.1, h=90, $fn=36); translate([0, 0, 60.4]) cylinder(r=9.4, h=30, $fn=36); } translate([BRB_CR[0] - 20, BRB_CR[1], 352]) cylinder(r=3.05, h=20, $fn=18);
    bma_p(100, 60) bma_2d(0); }
// denture allégée à flancs droits, même pas, même hélice et même phase que hyc_roue
module brb_roue(z, m, w, bore, ph, s) let(r = z*m/2, f = function(rr, e) [for (t=[-1, 1]) [rr, t*(e*m/rr*180/PI)]], P = [f(r - 1.2*m, 1.1)[0], f(r + 0.95*m, 0.4)[0], f(r + 0.95*m, 0.4)[1], f(r - 1.2*m, 1.1)[1]])
    linear_extrude(height=w, twist=hyc_torsion(z, m, w, s), slices=2, convexity=8) difference() { polygon([for (k=[0:z-1], q=P) let(a = ph + k*360/z + q[1]) q[0]*[cos(a), sin(a)]]); circle(bore, $fn=40); }
module brb_prim(i) translate([0, 0, BMA_G[i][3]]) brb_roue(BMA_G[i][0], BMA_G[i][2], BMA_G[i][4], 17, 0, 1);
module brb_sec(i, bore) translate([0, 0, BMA_G[i][3]]) brb_roue(BMA_G[i][1], BMA_G[i][2], BMA_G[i][4], bore, BMA_PH[i], -1);
module brb_pignons_verts() { bma_2() { hyc_revolution([[0, 70], [13, 70], [14, 71], [14, 94], [17, 94], [17, 283], [15, 283.5], [15, 303], [14, 303.5], [14, 320], [12, 320], [12, 332], [0, 332]], 40); translate([0, 0, 94]) brb_roue(BMA_P[0], BMA_P[2], 28, 16, 0, -1); for (i=[2, 3, 4]) brb_sec(i, i == 4 ? 14.05 : 16.9); } }
module brb_pignons_fous() { bma_1() for (i=[2, 3, 4]) brb_prim(i); bma_2() for (i=[0, 1]) brb_sec(i, 21);
    bma_1() for (q=[[168.7, 16.4], [141, 11.2], [320, 11.2]]) translate([0, 0, q[0]]) mel_bague(17, 27.5, q[1]); bma_2() for (q=[[219, 11.4], [251.6, 11.5]]) translate([0, 0, q[0]]) mel_bague(21, 27.5, q[1]); }      // pignons fous et leurs cônes, simplifiés
module brb_couronne() difference() { bma_4(94) brb_roue(BMA_P[1], BMA_P[2], 28, 80, BMA_PD, 1); bma_trous(); }
module brb_moyeux() for (j=[0:2]) bma_sy(j) hyc_revolution([[j == 0 ? 17.05 : j == 1 ? 13.55 : 12.05, -10], [31, -10], [31, 10], [j == 0 ? 17.05 : j == 1 ? 13.55 : 12.05, 10]], 48);
module brb_baladeurs() { for (j=[1, 2]) bma_sy(j) hyc_revolution([[31.1, -12], [42.4, -12], [43, -11.4], [43, -4], [38, -4], [38, 4], [43, 4], [43, 11.4], [42.4, 12], [31.1, 12]], 60);
    bma_sy(0) { hyc_revolution([[31.1, -12], [44, -12], [44, -2], [46, -2], [46, 3], [40, 3], [40, 8.6], [46, 8.6], [46, 12], [31.1, 12]], 60); translate([0, 0, -12]) hyc_roue(BMA_R[2], BMA_R[3], 10, 43, BMA_PR, 0); } }
module brb_bagues() { for (j=[0, 1], s=[-1, 1]) brb_bague(j, s); brb_bague(2, -1); }
module brb_bague(j, s) bma_sy(j) mirror([0, 0, s < 0 ? 1 : 0]) translate([0, 0, 12.6]) mel_bague(28, 33, 3);
module brb_roul(r0, r1, w) { e = (r1 - r0)*0.3; hyc_revolution([[r0, 0], [r0 + e, 0], [r0 + e, 1.5], [r1 - e, 1.5], [r1 - e, 0], [r1, 0], [r1, w], [r1 - e, w], [r1 - e, w - 1.5], [r0 + e, w - 1.5], [r0 + e, w], [r0, w]], 48); }
module brb_fourchettes() for (j=[0:3]) { bma_fourche(j); bma_crabot(j); }
module brb_axes() { for (j=[0:3]) bma_axe(j); bma_inv_axe(); bma_ecrou(); }
module brb_roulements() { bma_1(78) brb_roul(13.5, 27, 14); bma_2(72) brb_roul(14, 32, 14); bma_1(285) brb_roul(12.5, 31, 17); bma_2(285) brb_roul(15, 36, 17); bma_4(66) brb_roul(27, 42, 14); bma_4(157) brb_roul(27, 42, 14); }
module brb_cloche() difference() { bma_cloche(); for (a=[30, 150, 270]) translate([56.6*cos(a), 60, 300 + 56.6*sin(a)]) rotate([-90, 0, 0]) cylinder(r=3.1, h=30, $fn=18); }
module brb_vis_carters() { bma_vis_carter(); bma_vis_fond(); for (q=[0, 1]) bma_bouchons(q); }

// ================================================================ ACTIONNEUR DE SÉLECTION ET DE PASSAGE (électromécanique), posé à la place de la tour à câbles
BRB_PM = [56, 236, 402];                                                      // moteur de passage, axe +Y : il fait tourner l'arbre de commande
BRB_PS = [124, 186, 425];                                                     // moteur de sélection, axe -Y : il le fait monter et descendre
module brb_act_corps() difference() { union() {
        translate([BMA_XT, BMA_YT + 9, 370]) linear_extrude(height=7) rrect(56, 82, 9);
        bma_t(376.9) hyc_revolution([[0, 0], [23, 0], [20, 5], [20, 56], [22, 57], [22, 60.1], [0, 60.1]], 56);
        bma_t(386) rcyl(27, 26, 3, 56);                                                             // roue du passage
        for (a=[20:40:340]) bma_t(377) rotate(a) translate([20, -1.5, 0]) cube([6, 3, 10]);         // nervures
        brb_ay([BRB_PM[0], 178, BRB_PM[2]]) hyc_revolution([[0, 0], [9, 0], [12, 3], [12.5, 50], [19, 55], [24.6, 55], [24.6, 57.9], [0, 57.9]], 48);     // carter de la vis sans fin
        translate([62, 205, 399]) rbox([26, 40, 20], 4);
        translate([BRB_PS[0] - 9, 200, BRB_PS[2]]) rbox([40, 27.9, 23.8], 5);                          // pignon et crémaillère de sélection
        brb_ma([BRB_PS[0], 192, BRB_PS[2]]) hyc_revolution([[0, 0], [16, 0], [21.6, 3], [21.6, 5.9], [0, 5.9]], 48); }
    bma_t(360) cylinder(r=14, h=71, $fn=40);
    for (p=[[-22, -26], [22, -26], [-22, 44], [22, 44]]) translate([BMA_XT + p[0], BMA_YT + p[1], 365]) cylinder(r=3.3, h=20, $fn=18);
    brb_ax([139, 200, BRB_PS[2]]) difference() { cylinder(r=9, h=4, $fn=32); translate([0, 0, -1]) cylinder(r=6.5, h=6, $fn=32); } }
module brb_act_palier() bma_t(377) { difference() { mel_bague(7.1, 13.9, 8); translate([8, -1, 5]) cube([8, 2, 4]); } translate([0, 0, 48]) mel_bague(7.1, 13.9, 5.5); }
module brb_act_moteurs() { brb_ay(BRB_PM) brb_cuve(21, 66); brb_ma(BRB_PS) brb_cuve(18, 62); }
module brb_act_prises() { for (q=[[BRB_PM[0], 290, 420], [BRB_PS[0], 132, 440.5]]) translate(q) { brb_prise(); translate([0, 0, -1.4]) rbox([24, 17, 4], 1.5); } }
module brb_act_visserie() { for (a=[60, 180, 300]) { brb_ay(BRB_PM - [0, 3, 0]) rotate(a) translate([0, 0, 0]) translate([22, 0, 6.1]) cylinder(r=2.6, h=2.6, $fn=16); } }
// capteur de position de passage et de sélection : coiffe l'arbre de commande
module brb_cap_passage() bma_t(437.1) { difference() { hyc_revolution([[0, 0], [20, 0], [20, 4], [16, 7], [15, 14], [12, 16], [0, 16]], 48); translate([0, 0, -1]) cylinder(r=9, h=8, $fn=32); } translate([0, 0, 15.9]) brb_prise(); 
    for (s=[-1, 1]) difference() { hull() { translate([s*14, 0, 0]) cylinder(r=5, h=4, $fn=20); translate([s*25, 0, 0]) cylinder(r=5, h=4, $fn=20); } translate([s*25, 0, -1]) cylinder(r=2.4, h=9, $fn=16); } }
module brb_cap_passage_oreilles() bma_t(429) for (s=[-1, 1]) hull() { translate([s*25, 0, 0]) cylinder(r=5, h=8.1, $fn=20); translate([s*19, 0, -5]) cylinder(r=3, h=13, $fn=16); }
module brb_cap_passage_vis() bma_t(441.2) for (s=[-1, 1]) translate([s*25, 0, 0]) mel_vis(2.3, 3.8, 5.5, 3.2);

// ================================================================ ACTIONNEUR D'EMBRAYAGE (électromécanique) : moteur, vis sans fin, roue à manivelle, tige, émetteur hydraulique
BRB_W = [-12, 262, 394];                                                      // roue
BRB_EM = [-48, 230, 407];                                                     // moteur, axe -Y
BRB_CY = [12, 232, 409];                                                      // émetteur, axe -Y
module brb_emb_corps() difference() { union() {
        translate(BRB_W) { rcyl(35, 26, 4, 64); translate([0, 0, 25.9]) rcyl(31, 4, 1.5, 64); translate([0, 0, 29.8]) mel_bague(8, 13, 2); for (a=[0:45:315]) rotate(a) translate([12, -1.3, 29.5]) cube([17, 2.6, 1.8]); }
        brb_ay([BRB_EM[0], BRB_EM[1], BRB_EM[2]]) hyc_revolution([[0, 0], [24.4, 0], [24.4, 4], [15, 10], [13, 48], [10, 54], [0, 54]], 48);
        hull() { translate([-46, 262, 407]) rbox([14, 40, 22], 4); translate([-34, 262, 407]) rbox([10, 50, 22], 4); }
        hull() { brb_ay(BRB_CY) cylinder(r=16.5, h=8, $fn=40); translate([4, 256, 407]) rbox([22, 14, 24], 4); }
        for (q=[[-52, 292], [22, 286], [-14, 215]]) hull() { translate([q[0], q[1], 392]) cylinder(r=8, h=9, $fn=28); translate([q[0]*0.6 - 5, 262 + (q[1] - 262)*0.62, 394]) cylinder(r=9, h=9, $fn=24); } }
    for (q=[[-52, 292], [22, 286], [-14, 215]]) translate([q[0], q[1], 380]) cylinder(r=3.4, h=40, $fn=18);
    brb_ma([BRB_CY[0], 262, BRB_CY[2]]) cylinder(r=5, h=40, $fn=28); }
module brb_emb_moteur() brb_ma(BRB_EM) brb_cuve(22, 72);
module brb_emb_prise() translate([BRB_EM[0], 176, 427.6]) { brb_prise(); translate([0, 0, -1.6]) rbox([24, 17, 5], 1.5); }
module brb_emb_tige() brb_ma([BRB_CY[0], 261, BRB_CY[2]]) cylinder(r=3.6, h=43, $fn=20);
module brb_emb_cyl() brb_ma(BRB_CY) difference() { union() { hyc_revolution([[0, 0.05], [16.5, 0.05], [16.5, 5], [13, 6], [13, 62], [11, 65], [6.5, 66], [6.5, 76], [0, 76]], 48); for (z=[14, 26, 38, 50]) translate([0, 0, z]) mel_bague(12.9, 14, 2);
        translate([-6.5, 0, 58]) rotate([0, -90, 0]) cylinder(r=5, h=16, $fn=24); }
    translate([0, 0, -1]) cylinder(r=10.5, h=20, $fn=32); translate([0, 0, 68]) cylinder(r=4.6, h=10, $fn=24); }
module brb_emb_vis() for (q=[[-52, 292], [22, 286], [-14, 215]]) translate([q[0], q[1], 401.1]) mel_vis(3.3, 20, 10, 5);
module brb_colonne(q, z0, z1) translate([q[0], q[1], z0]) cylinder(r=8, h=z1 - z0, $fn=28);
// support : tôle posée sur le carter, trois plots
module brb_emb_support() difference() { union() { difference() { union() { translate([0, 0, 386]) linear_extrude(height=4) offset(r=5) offset(delta=-5) difference() { hull() for (q=[[-52, 292], [22, 286], [-14, 212]]) translate(q) circle(11, $fn=28); translate([-14, 262]) circle(17, $fn=36); }
            for (q=[[-52, 292], [22, 286], [-14, 215]]) brb_colonne(q, 386, 391.9); for (q=[[-36, 236], [6, 236], [-28, 272], [12, 272]]) hull() { translate([q[0], q[1], 340]) cylinder(r=6, h=1, $fn=24); translate([q[0], q[1], 386]) cylinder(r=8, h=1, $fn=24); } }
        bma_p(80, 214) offset(delta=0.05) bma_2d(7, false); } }
    for (q=[[-52, 292], [22, 286], [-14, 215]]) translate([q[0], q[1], 370]) cylinder(r=3.35, h=40, $fn=18); }
// capteur de position d'embrayage, clipsé sur l'émetteur : il lit l'aimant du piston
module brb_cap_emb() { difference() { union() { translate([BRB_CY[0], 199, 424]) rbox([22, 44, 9], 3); brb_ay([BRB_CY[0], 200, BRB_CY[2]]) for (z=[-16, 6]) translate([0, 0, z]) linear_extrude(height=8) arc2d(14.2, 17, 55 - 90 - 110, 250 - 90 - 125, 32); }
        brb_ay([BRB_CY[0], 150, BRB_CY[2]]) cylinder(r=14.15, h=100, $fn=48); } translate([BRB_CY[0], 199, 428.2]) brb_prise(18, 12); }
// tube d'embrayage : de l'émetteur au raccord de la butée hydraulique
module brb_tube() { P = [[12, 152, 409], [12, 122, 409], [0, 142, 472], [0, 101, 472]]; brb_courbe(P, 3.2, 16, 14); brb_ma([12, 163, 409]) cylinder(r=4.5, h=8, $fn=24); }
module brb_tube_ecrous() { brb_ma([12, 155.9, 409]) { mel_bague(3.2, 7.6, 3); translate([0, 0, 2]) difference() { hex(12, 10); translate([0, 0, -1]) cylinder(r=3.2, h=14, $fn=20); } } brb_ay([0, 96.4, 472]) difference() { hyc_revolution([[0, 0], [7.6, 0], [7.6, 4], [5.4, 6], [5.4, 14], [0, 14]], 32); translate([0, 0, 4]) cylinder(r=3.2, h=14, $fn=20); } }

// ================================================================ CAPTEUR DE RÉGIME D'ARBRE PRIMAIRE : devant la denture du pignon de 4e
module brb_cap_regime() translate([BRB_CR[0], BRB_CR[1], 0]) { translate([0, 0, 339]) hyc_revolution([[0, 0], [7, 0], [8, 1], [8, 25.05], [10.5, 25.05], [10.5, 34], [9, 36], [0, 36]], 40);
    translate([0, 0, 364.05]) linear_extrude(height=5) difference() { hull() { circle(10.5, $fn=36); translate([-20, 0]) circle(7, $fn=28); } translate([-20, 0]) circle(3.2, $fn=18); } translate([0, 0, 374.9]) brb_prise(16, 11); }
module brb_cap_regime_joint() translate([BRB_CR[0], BRB_CR[1], 362]) mel_tore(8.1, 1.1);
module brb_cap_regime_vis() translate([BRB_CR[0] - 20, BRB_CR[1], 369.1]) mel_vis(3, 14, 10, 5);

// ================================================================ CALCULATEUR DE BOÎTE, sur sa patte au-dessus du bout de boîte
BRB_C = [-4, 372, 392];
module brb_calc_boitier() translate(BRB_C) { difference() { union() { translate([0, 0, 9]) rbox([128, 98, 18], 5, 16); for (i=[-6:6]) translate([i*8.6 - 1.2, -20, 17]) cube([2.4, 62, 6]); for (s=[-1, 1]) hull() { translate([s*60, 30, 0]) cylinder(r=6, h=5, $fn=24); translate([s*72, 30, 0]) cylinder(r=6, h=5, $fn=24); }
        for (s=[-1, 1]) hull() { translate([s*60, -30, 0]) cylinder(r=6, h=5, $fn=24); translate([s*72, -30, 0]) cylinder(r=6, h=5, $fn=24); } }
    for (s=[-1, 1], t=[-1, 1]) translate([s*72, t*30, -1]) cylinder(r=3.3, h=9, $fn=18); } }
module brb_calc_prise() translate(BRB_C + [0, -36, 16]) { brb_prise(66, 18); translate([0, 0, 0.5]) rbox([72, 22, 5], 2); }
module brb_calc_support() difference() { union() { translate(BRB_C - [0, 0, 4]) linear_extrude(height=3.95) offset(r=-6) offset(delta=6) union() { for (t=[-1, 1]) translate([0, t*30]) rrect(160, 16, 7); translate([0, -8]) rrect(60, 74, 6); }
        for (x=[-22, 14]) hull() { translate([x - 7, 328, 330]) cube([14, 26, 1]); translate([x - 7, 332, 388]) cube([14, 26, 1]); } }
    bma_p(290, 75.1) offset(delta=0.05) bma_2f(6); translate(BRB_C - [0, 8, 10]) cylinder(r=14, h=12, $fn=36);
    for (s=[-1, 1], t=[-1, 1]) translate(BRB_C + [s*72, t*30, -8]) cylinder(r=3.05, h=12, $fn=18); }
module brb_calc_vis() for (s=[-1, 1], t=[-1, 1]) translate(BRB_C + [s*72, t*30, 5.1]) mel_vis(3, 12, 10, 5);

// ================================================================ FAISCEAU
BRB_F = [[56, 290, 420], [124, 132, 440.5], [91, 205, 453], [-48, 176, 427.6], [-20, 133, 374.9]];      // prises : passage, sélection, capteur de passage, embrayage, régime
BRB_FT = [[-4, 336, 445], [-4, 318, 520], [30, 290, 508], [26, 212, 508]];
module brb_faisceau_fiches() { translate(BRB_F[0]) brb_fiche(); translate(BRB_F[1]) brb_fiche(); translate(BRB_F[2]) brb_fiche(); translate(BRB_F[3]) brb_fiche(); translate(BRB_F[4]) brb_fiche(16, 11); translate([BRB_CY[0], 199, 428.2]) brb_fiche(18, 12); }
module brb_faisceau_calc() translate(BRB_C + [0, -36, 16]) { brb_fiche(66, 18); }
module brb_faisceau_levier() translate(BRB_C + [0, -36, 16]) { for (s=[-1, 1]) translate([s*37 - 2, -9, 6]) cube([4, 18, 12]); for (s=[-1, 1]) translate([s*37, 0, 12]) rotate([0, s*90, 0]) cylinder(r=4, h=3.4, $fn=20); translate([-39, -14, 14]) cube([78, 5.2, 4]); }
module brb_faisceau_gaine() { brb_courbe(BRB_FT, 6.5, 14, 14); c = [26, 212, 508];
    brb_courbe([[56, 290, 447], [56, 290, 475], [46, 268, 506], [27, 262, 508]], 4, 10, 10);
    brb_courbe([c, [40, 190, 508], [124, 150, 510], [124, 132, 467]], 4.2, 12, 10);
    brb_courbe([c, [40, 206, 508], [91, 205, 510], [91, 205, 480]], 3.6, 10, 10);
    brb_courbe([c, [14, 202, 508], [12, 199, 490], [12, 199, 456]], 3.6, 10, 10);
    brb_courbe([c, [10, 186, 510], [-48, 176, 510], [-48, 176, 454]], 4.2, 12, 10);
    brb_courbe([[-30, 180, 497], [-44, 150, 490], [-20, 133, 450], [-20, 133, 402]], 3.4, 12, 10); }
module brb_faisceau_rubans() { translate([26, 212, 508]) sphere(8.4, $fn=24); translate([27, 262, 508.2]) sphere(8, $fn=24); }

// ================================================================ AUTRE CONCEPTION : FOURCHETTE et butée à roulement (variante). Axe de la butée = Y local
module brb_vf() translate([40, 520, 280]) rotate(58) children();
module brb_fourche_emb() brb_vf() difference() { union() {
        rotate([90, 0, 0]) translate([0, 0, -3]) linear_extrude(height=6) difference() { offset(r=4) offset(delta=-4) union() { circle(47, $fn=64); translate([-20, 10]) square([40, 62]); translate([0, 110]) rrect(26, 110, 8); } hull() { circle(31, $fn=64); translate([0, -60]) circle(33, $fn=64); } translate([0, 118]) rrect(9, 44, 4); }
        for (s=[-1, 1]) translate([s*14 - 2, -9, 38]) cube([4, 9, 116]); 
        for (s=[-1, 1]) translate([s*36, 0, -12]) rotate([90, 0, 0]) cylinder(r=8, h=9, $fn=28); 
        translate([0, 0, 66]) rotate([90, 0, 0]) cylinder(r=12, h=8, $fn=36); }
    translate([0, 3, 66]) sphere(8, $fn=32); }
module brb_fourche_rotule() brb_vf() translate([0, 3.2, 66]) { sphere(7.4, $fn=32); rotate([-90, 0, 0]) { cylinder(r=5, h=20, $fn=24); translate([0, 0, 12]) hex(14, 7); translate([0, 0, 19]) cylinder(r=4, h=14, $fn=24); } }
module brb_butee_meca() brb_vf() translate([0, -52, 0]) rotate([90, 0, 0]) { hyc_revolution([[17, -22], [21, -22], [21, 0], [30, 0], [30, 3], [17, 3]], 60); translate([0, 0, 3.1]) hyc_revolution([[20, 0], [36, 0], [36, 12], [34, 14], [31, 14], [31, 3], [20, 3]], 64); }
module brb_butee_meca_bague() brb_vf() translate([0, -52, 0]) rotate([90, 0, 0]) translate([0, 0, 6.6]) hyc_revolution([[19, 0], [30, 0], [30, 9], [27, 13], [23, 13], [19, 9]], 64);
module brb_butee_meca_oreilles() brb_vf() translate([0, -52, 0]) for (s=[-1, 1]) translate([s*25.5, 5, 0]) rbox([9, 9, 26], 2.5);

// ================================================================ AUTRE CONCEPTION : COMMANDE ÉLECTRO-HYDRAULIQUE (variante). Face avant = +X local
module brb_h() translate([60, -375, 625]) children();
BRB_EV = [[-48, 18], [-16, 18], [16, 18], [-32, -20], [2, -20]];              // cinq électrovannes [y, z]
module brb_h_bloc() brb_h() difference() { union() { rbox([64, 140, 92], 5, 14); translate([0, 0, -48]) rbox([48, 96, 16], 5, 14);
        for (v=BRB_EV) brb_ax([31, v[0], v[1]]) cylinder(r=14, h=5, $fn=36); brb_ma([0, -69, -8]) cylinder(r=31, h=7, $fn=56);
        for (y=[-82, 82]) hull() { translate([-20, y, -40]) cylinder(r=9, h=10, $fn=28); translate([-20, y*0.78, -40]) cylinder(r=12, h=16, $fn=28); }
        brb_ay([-4, 69, -14]) cylinder(r=23, h=6, $fn=48); translate([0, 38, 45]) cylinder(r=18, h=6, $fn=40); translate([0, -36, 45]) cylinder(r=13, h=5, $fn=36); }
    for (y=[-82, 82]) translate([-20, y, -50]) cylinder(r=4, h=40, $fn=20);
    for (q=[[38, -30], [56, -8], [52, 30], [-60, -34]]) brb_ax([29.5, q[0], q[1]]) cylinder(r=5, h=4, $fn=24);
    for (v=BRB_EV) brb_ax([20, v[0], v[1]]) cylinder(r=8.1, h=20, $fn=28); }
module brb_h_bouchons() brb_h() for (q=[[38, -30], [56, -8], [52, 30], [-60, -34]]) brb_ax([29.6, q[0], q[1]]) difference() { cylinder(r=4.9, h=3, $fn=24); translate([0, 0, 1]) hex(4, 4); }
module brb_h_verins() brb_h() { translate([0, 0, -56]) mirror([0, 0, 1]) { for (y=[-24, 24]) translate([0, y, 0]) hyc_revolution([[0, 0], [20, 0], [20, 22], [17, 26], [9, 26], [9, 30], [0, 30]], 44); }
    brb_ay([-4, 75.1, -14]) hyc_revolution([[0, 0], [23, 0], [23, 5], [19, 7], [19, 52], [16, 56], [8, 57], [8, 68], [0, 68]], 48); }
module brb_h_tiges() brb_h() { translate([0, -24, -120]) { cylinder(r=6.5, h=40, $fn=28); translate([-4, -4, -2]) cube([20, 8, 9]); } translate([0, 24, -112]) { cylinder(r=6.5, h=32, $fn=28); translate([-4, -4, -2]) cube([20, 8, 9]); } }
module brb_h_ev(i) let(v=BRB_EV[i]) brb_h() brb_ax([36.1, v[0], v[1]]) children();
module brb_h_ev_corps() for (i=[0:4]) brb_h_ev(i) { translate([0, 0, -14]) cylinder(r=8, h=15, $fn=28); hyc_revolution([[0, 0], [13, 0], [13, 3], [9, 4], [9, 40], [6, 43], [0, 43]], 36); }
module brb_h_ev_bobines() for (i=[0:4]) brb_h_ev(i) { difference() { rcyl(12.5, 28, 2, 36); translate([0, 0, -1]) cylinder(r=13.1, h=5, $fn=36); translate([0, 0, -1]) cylinder(r=9.05, h=40, $fn=36); } translate([-15, 0, 18]) rbox([8, 13, 12], 2); }
module brb_h_moteur() brb_h() brb_ma([0, -76.1, -8]) brb_cuve(29, 88);
module brb_h_accu() brb_h() translate([0, 38, 51.1]) { hex(26, 9); translate([0, 0, 8.9]) hyc_revolution([[0, 0], [14, 0], [27, 6], [32, 18], [32.8, 34], [33.4, 35], [33.4, 38], [32.8, 39], [31, 55], [24, 67], [12, 73], [6, 74], [6, 78], [0, 78]], 64); }
module brb_h_reservoir() brb_h() translate([0, -36, 50.1]) { cylinder(r=9, h=12, $fn=32); translate([-2, -4, 40]) rbox([62, 66, 60], 9, 18); translate([-2, -4, 69]) cylinder(r=17, h=9, $fn=44); translate([28, -26, 24]) cube([1.8, 44, 1.6]); translate([28, -26, 52]) cube([1.8, 44, 1.6]); }
module brb_h_res_bouchon() brb_h() translate([-2, -40, 128.2]) { linear_extrude(height=13) circle(20, $fn=14); translate([0, 0, 12.9]) cylinder(r1=17, r2=14, h=4, $fn=40); }
module brb_h_cap_pression() brb_h() brb_ay([14, 70.1, 26]) { hex(20, 8); translate([0, 0, 7.9]) cylinder(r=9, h=12, $fn=32); }
module brb_h_cap_prises() brb_h() { brb_ay([14, 90.1, 26]) brb_prise(15, 13); brb_ay([20.2, 88, -14]) rotate([0, 0, 0]) translate([0, 0, 0]) translate([0, 0, 17]) rbox([10, 16, 38], 3); }

// ================================================================ SÉLECTEUR ET PALETTES (variante)
module brb_s() translate([60, 540, 560]) children();
module brb_sel_socle() brb_s() difference() { union() { rbox([110, 78, 46], 8, 16); translate([0, 0, 21]) rbox([124, 92, 8], 4, 16); for (s=[-1, 1], t=[-1, 1]) hull() { translate([s*46, t*36, -23]) cylinder(r=7, h=5, $fn=24); translate([s*52, t*48, -23]) cylinder(r=7, h=5, $fn=24); } }
    for (s=[-1, 1], t=[-1, 1]) translate([s*52, t*48, -30]) cylinder(r=3.2, h=20, $fn=18); translate([0, -10, 20]) linear_extrude(height=20) { rrect(72, 11, 4); translate([-14, 9]) rrect(11, 27, 4); translate([-14, 19]) rrect(52, 11, 4); } }
module brb_sel_levier() brb_s() translate([0, -10, 8]) { cylinder(r=4, h=78, $fn=24); }
module brb_sel_pommeau() brb_s() translate([0, -10, 76]) { hyc_revolution([[0, 0], [9, 0], [11, 6], [15, 22], [17, 34], [15, 44], [8, 49], [0, 50]], 44); translate([0, 0, -20]) hyc_revolution([[4.1, 0], [15, 0], [11, 8], [8, 14], [8, 21], [4.1, 21]], 40); }
module brb_sel_texte() brb_s() translate([0, 0, 24.6]) linear_extrude(height=1.4) rotate(90) { for (q=[["R", -28], ["N", 0], ["A", 28]]) translate([-26, -q[1]]) bma_txt(q[0], 11); translate([27, 34]) bma_txt("+", 12); translate([27, -8]) bma_txt("M", 11); translate([27, -36]) bma_txt("-", 14); }
module brb_p() translate([60, 540, 750]) rotate([0, -14, 0]) children();       // bloc sous volant, face vers le conducteur, légèrement vers le haut
module brb_pal_module() brb_p() { brb_ax([-34, 0, 0]) difference() { rcyl(36, 34, 4, 64); translate([0, 0, -1]) cylinder(r=17, h=50, $fn=48); } }
module brb_pal(s) brb_p() translate([2.2, 0, 0]) mirror([0, s < 0 ? 1 : 0, 0]) hbi_plan() linear_extrude(height=5) difference() { offset(r=6) offset(delta=-6) union() { arc2d(66, 100, -34, 48, 40); difference() { polygon([[20, -16], [70, -22], [70, 34], [20, 16]]); circle(26, $fn=48); } } circle(26, $fn=48); translate([51, 3]) rrect(14, 16, 4); }
module brb_pal_texte() brb_p() { for (s=[-1, 1]) translate([7, s*82, 10]) hbi_plan() linear_extrude(height=1.4) { square([17, 4.4], center=true); if (s > 0) square([4.4, 17], center=true); }; }

// ================================================================ HUILE DE COMMANDE HYDRAULIQUE (variante) : flacon de 1 L
module brb_b() translate([60, 640, 70]) children();
module brb_bidon_corps() brb_b() { translate([0, 0, 82]) rbox([62, 96, 164], 12, 18); translate([0, 14, 160]) hyc_revolution([[0, 0], [24, 0], [16, 12], [14, 14], [14, 22], [0, 22]], 44); }
module brb_bidon_bouchon() brb_b() translate([0, 14, 182.1]) { linear_extrude(height=17) circle(17, $fn=16); mel_bague(12, 18, 3); }
module brb_bidon_etiquette() brb_b() translate([30.9, 0, 82]) hbi_plan() linear_extrude(height=0.9) rrect(78, 104, 5);
module brb_bidon_texte() brb_b() translate([31.7, 0, 82]) hbi_plan() linear_extrude(height=0.8) { translate([0, 28]) bma_txt("HUILE DE", 8.4); translate([0, 9]) bma_txt("COMMANDE", 8.4); translate([0, -14]) bma_txt("boîte robotisée", 6.4); translate([0, -34]) bma_txt("1 L", 13); }

// ================================================================ VOLANT BIMASSE allégé : masses en une pièce chacune, face de friction et couronne de la vue embrayage
module brb_volant_corps() brb_e() em_x() { hyc_revolution([[15, 0], [44, 0], [48, 4], [112, 4], [118, 2], [135.15, 2], [135.15, 32], [131, 34], [82, 34], [77, 30], [75, 12.5], [21, 12.5], [21, 38], [15, 38]], 112); for (k=[0:7]) rotate(k*45) translate([31, 0, 12.4]) mel_vis(5, 4, 13, 7); }
module brb_volant_second() brb_e() em_x() difference() { hyc_revolution([[21.05, 32.6], [55.5, 32.6], [57, 31], [58, 15], [61.2, 15], [61.2, 21], [73, 21], [75, 35.4], [136, 35.4], [138, 37.5], [138, 52.6], [136.4, 54.2], [120.5, 54.2], [119.6, 52], [74, 52], [72.4, 42.2], [58, 41], [54, 38.6], [21.05, 38.6]], 112);
    for (k=[0:7]) rotate(k*45) translate([31, 0, 30]) cylinder(r=8.6, h=14, $fn=24); for (k=[0:7]) rotate(k*45 + 22.5) translate([46.5, 0, 30]) linear_extrude(height=14) rrect(9, 18, 4.2); for (k=[0:5]) rotate(k*60) translate([127, 0, 40]) cylinder(r=4.05, h=20, $fn=20); }
module em_x() multmatrix([[0, 0, 1, 0], [1, 0, 0, 0], [0, 1, 0, 0]]) children();      // +Z local vers +X, X vers Y, Y vers Z, comme la vue embrayage

// ================================================================ EMBRAYAGE allégé : mêmes cotes que la vue embrayage (Ø 215 mm)
module brb_dq_toles() brb_e() em_x() for (s=[-1, 1]) difference() { hyc_revolution([for (q=[[70, 1], [57, 1], [52, 6], [25, 6], [25, 7.4], [52.6, 7.4], [57.6, 2.4], [70, 2.4]]) [q[0], EMBR_DM + s*q[1]]], 72);
    for (k=[0:5]) rotate(k*60 + 30) translate([40, 0, EMBR_DM + s*6 - 5]) linear_extrude(height=10) rrect(12.8, 28.6, 1.6); for (k=[0:5]) rotate(k*60) translate([41, 0, EMBR_DM + s*6 - 5]) cylinder(r=3.4, h=10, $fn=16); }
module brb_dq_ressorts() brb_e() em_x() for (k=[0:5]) rotate(k*60 + 30) translate([40, 0, EMBR_DM]) rotate([90, 0, 0]) translate([0, 0, -14]) ressort(5.1, 1.35, 6.5, 28, 12, 6);
module brb_dia() brb_e() em_x() difference() { let(L=[for (r=[107.5, 82, 76, 34, 29, 23.5]) [r, em_diaz(r) - 1.3]]) hyc_revolution(concat(L, [for (i=[5:-1:0]) L[i] + [0, 2.6]]), 90);
    for (k=[0:17]) rotate(k*20) translate([0, 0, 70]) linear_extrude(height=34) { translate([20, -1.2]) square([68, 2.4]); translate([89.5, 0]) circle(4.1, $fn=12); } }
module brb_plateau() brb_e() em_x() { hyc_revolution([[74, 60.4], [111, 60.4], [111, 70.6], [107.6, 75.1], [104.4, 75.1], [103, 71], [80, 71], [74, 67.5]], 96); for (k=[0:2]) rotate(k*120 + 30 + EMBR_LA) translate([119, 0, 65.7]) cube([26, 15, 6.2], center=true); }
// cotes reprises de embrayage.scad
EMBR_DM   = 56.4;    // plan médian du disque (52,4 à 60,4)
function em_diaz(r) = r > 82 ? 76.5 + (107-r)*0.06 : r > 34 ? 78 + (82-r)*0.28 : r > 29 ? 91.44 + (34-r)*0.24 : 92.64 - (29-r)*0.05;
EMBR_LA = 9.2;       // demi-angle entre les deux rivets d'une languette
module brb_butee_vis() brb_e() em_x() for (a=[30, 150, 270]) rotate(a) translate([57, 0, 152.9]) mirror([0, 0, 1]) mel_vis(2.95, 18, 10, 5);
module brb_boitier() bma_4() difference() { hyc_revolution([[17.6, 66], [27, 66], [27, 82], [36, 80], [46, 88], [48, 87], [91, 87], [91, 94], [50, 94], [48, 130], [38, 144], [27, 156], [27, 171], [17.6, 171]], 60); for (k=[0:9]) rotate(k*36) translate([85.5, 0, 80]) cylinder(r=3.7, h=30, $fn=14); translate([0, 0, 112]) cube([110, 36, 32], center=true); }
