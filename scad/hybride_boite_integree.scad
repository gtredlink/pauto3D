// Thème HYBRIDE À MACHINE ÉLECTRIQUE DANS LA CLOCHE : embrayage de coupure (K0), machine et double embrayage à bain d'huile (K1, K2) sur un seul axe.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut. Axe parallèle à Y : moteur thermique vers -Y, boîte vers +Y.
// Cotes données sur l'axe local z (z = 0 : face de la bride du vilebrequin) ; le module hbi() pose tout dans le repère véhicule.
// Liaisons : vilebrequin -> volant bimasse -> arbre d'entrée = moyeu intérieur de K0 ; K0 fermé -> cage = ROTOR = cages extérieures de K1 et K2 ;
// moyeu intérieur de K1 -> arbre primaire 1 (plein), moyeu intérieur de K2 -> arbre primaire 2 (creux). K1 entoure K2.
// Teintes : orange = lié au moteur thermique, bleu = lié au rotor, vert = lié à la boîte.
// Carter, chemise, stator, rotor et cage sont ouverts d'un quart (local -82,5 à 7,5 degrés) pour laisser voir les disques.
// Pièces en position montée, embrayages serrés ; l'éclaté est fait par le visualiseur.
include <hybride_commun.scad>
use <embrayage.scad>

HBI = [0, 300];                                     // axe [x, z]
HBI_C = 7.5;                                        // début de la matière ; elle couvre 270 degrés
HBI_ND = 36;                                        // dents d'entraînement des disques
module hbi(z=0) hyc_y(HBI, z) children();
module hbi_em() hbi() multmatrix([[0,1,0,0],[0,0,1,0],[1,0,0,0],[0,0,0,1]]) children();   // modules embr_* : axe X -> axe local
module hbi_rc(P, fn=96) rotate(HBI_C) rotate_extrude(angle=270, $fn=fn) polygon(P);        // révolution ouverte d'un quart
module hbi_quart(r) polygon([[0, 0], for (a=[-82.5:15:7.5]) r*1.2*[cos(a), sin(a)]]);       // quart ôté
module hbi_dents(r0, r1, da, ph=0) for (k=[0:HBI_ND-1]) let(c = ph + k*360/HBI_ND) polygon([for (q=[[r0, -da], [r1, -da*0.8], [r1, da*0.8], [r0, da]]) q[0]*[cos(c + q[1]), sin(c + q[1])]]);
module hbi_anneau(r0, r1) difference() { circle(r1, $fn=72); circle(r0, $fn=72); }
module hbi_ext(r0, r1, w) linear_extrude(height=w, convexity=6) { hbi_anneau(r0, r1); hbi_dents(r1 - 0.4, r1 + 1.9, 2.6); }          // disque denté dehors
module hbi_int(r0, r1, w) linear_extrude(height=w, convexity=6) { hbi_anneau(r0, r1); hbi_dents(r0 - 1.9, r0 + 0.4, 2.3); }          // disque denté dedans
module hbi_jante(r0, r1, w) linear_extrude(height=w, convexity=6) { hbi_anneau(r0, r1); hbi_dents(r1 - 0.4, r1 + 1.9, 2.4, 5); }     // moyeu cannelé dehors
module hbi_garnit(r0, r1, z, w) for (s=[0, w - 0.85]) translate([0, 0, z + s]) linear_extrude(height=0.85, convexity=6) difference() { hbi_anneau(r0, r1);
    for (k=[0:17]) rotate(k*20) translate([(r0 + r1)/2, 0]) rotate(24) square([40, 1.3], center=true); }

// ================================================================ VOLANT BIMASSE (outils de embrayage.scad), sans couronne de démarreur
module hbi_volant_primaire() hbi_em() { embr_volant_primaire(); embr_volant_butees(); }
module hbi_volant_ressorts() hbi_em() embr_volant_ressorts();
module hbi_volant_flasque() hbi_em() embr_volant_flasque();
module hbi_volant_couvercle() hbi_em() embr_volant_couvercle();
module hbi_volant_moyeu() hbi() { difference() { hyc_revolution([[14.4, 28], [22, 28], [22, 31.5], [56, 31.5], [61, 26], [63, 21.05], [73, 21.05], [73, 25], [65.5, 25], [59, 35.5], [22, 35.5], [22, 44], [14.4, 44]], 72);
        for (k=[0:7]) rotate(k*45 + 22.5) translate([31, 0, 24]) cylinder(r=7.6, h=20, $fn=20); }
    for (k=[0:7]) rotate(k*45 + 22.5) translate([67.5, 0, 24.9]) cylinder(r=3.6, h=2, $fn=14); }
module hbi_volant_vis() hbi_em() embr_vis_volant();

// ================================================================ ARBRE D'ENTRÉE ET EMBRAYAGE DE COUPURE K0
module hbi_arbre_entree() hbi() { translate([0, 0, 26]) hyc_cannelures(14.3, 20, 20); translate([0, 0, 45.9]) cylinder(r=20, h=61, $fn=56); translate([0, 0, 44.1]) cylinder(r1=13, r2=19, h=2, $fn=40);
    translate([0, 0, 102]) linear_extrude(height=4, convexity=6) difference() { circle(54.6, $fn=72); circle(19, $fn=40); for (k=[0:7]) rotate(k*45) translate([38, 0]) circle(7, $fn=20); }
    translate([0, 0, 88]) hbi_jante(54, 57, 18); }
module hbi_k0_ames() hbi() for (i=[0:3]) translate([0, 0, 88.9 + 5*i]) hbi_int(59.4, 77, 1.2);
module hbi_k0_garnitures() hbi() for (i=[0:3]) hbi_garnit(61.5, 76.6, 88.05 + 5*i, 2.9);
module hbi_k0_lamelles() hbi() for (i=[0:3]) translate([0, 0, 86.05 + 5*i]) hbi_ext(60.6, 77.7, 1.9);
module hbi_k0_butee() hbi() { translate([0, 0, 106.05]) hbi_ext(60.6, 77.7, 3.9); translate([0, 0, 110]) linear_extrude(height=1.6) difference() { hbi_anneau(74, 79.8); translate([60, 0]) square([50, 12], center=true); } }
module hbi_k0_piston() hbi() hyc_revolution([[31.5, 77.3], [79.3, 77.3], [79.3, 82.6], [76, 82.6], [76, 86], [62, 86], [62, 82.6], [55, 80.8], [36, 80.8], [36, 85], [31.5, 85]], 96);
module hbi_k0_ressorts() hbi() { for (k=[0:11]) rotate(k*30) translate([45, 0, 80.9]) ressort(4.2, 0.9, 4, 12.6, 12, 6); }
module hbi_k0_coupelle() hbi() { translate([0, 0, 93.5]) mel_bague(31.05, 52, 1.6); translate([0, 0, 95.2]) mel_bague(31.02, 34, 1.4); }

// ================================================================ CAGE D'EMBRAYAGES SOLIDAIRE DU ROTOR
module hbi_cage() hbi() { hbi_rc([[21.5, 57.2], [26.9, 57.2], [26.9, 71.6], [84, 71.6], [84, 163], [80, 163], [80, 76.4], [31, 76.4], [31, 98], [28, 98], [28, 76.4], [21.5, 76.4]]);
    for (s=[[84, 109.8], [113.9, 151], [152.8, 163]]) translate([0, 0, s[0]]) linear_extrude(height=s[1] - s[0], convexity=8) difference() { hbi_dents(78.2, 80.3, 2, 5); hbi_quart(90); } }
module hbi_couvercle_cage() hbi() { hyc_revolution([[29.6, 141], [32.4, 141], [32.4, 147], [77.6, 147], [77.6, 151], [36, 151], [32.4, 154], [32.4, 172], [29.6, 172]], 96);
    translate([0, 0, 147]) linear_extrude(height=4, convexity=6) hbi_dents(77.2, 79.6, 2.6);
    translate([0, 0, 118.5]) linear_extrude(height=28.6, convexity=8) hbi_anneau(53, 56);
    translate([0, 0, 120.05]) linear_extrude(height=27, convexity=8) hbi_dents(51.2, 53.3, 2, 5);
    translate([0, 0, 151.1]) linear_extrude(height=1.6) difference() { hbi_anneau(74, 79.8); translate([60, 0]) square([50, 12], center=true); } }

// ================================================================ DOUBLE EMBRAYAGE : K1 dehors, K2 dedans
module hbi_disques(z, r, n) { for (i=[0:n-1]) translate([0, 0, z + 0.9 + 5*i]) hbi_int(r[0], r[1], 1.2); }
module hbi_k1_ames() hbi() hbi_disques(118, [61.5, 77], 4);
module hbi_k1_garnitures() hbi() for (i=[0:3]) hbi_garnit(63.4, 76.6, 118.05 + 5*i, 2.9);
module hbi_k1_lamelles() hbi() { translate([0, 0, 114.05]) hbi_ext(62.6, 77.7, 3.9); for (i=[0:3]) translate([0, 0, 121.05 + 5*i]) hbi_ext(62.6, 77.7, 1.9); translate([0, 0, 112.2]) linear_extrude(height=1.6) difference() { hbi_anneau(74, 79.8); translate([60, 0]) square([50, 12], center=true); } }
module hbi_k1_moyeu() hbi() { translate([0, 0, 110]) hyc_revolution([[14.4, -1.5], [20, -1.5], [20, 0], [58, 0], [58, 3], [20, 3], [20, 7], [14.4, 7]], 72); translate([0, 0, 110.1]) hbi_jante(56.8, 59.1, 27); }
module hbi_k1_piston() hbi() hyc_revolution([[56.4, 140.5], [77.4, 140.5], [77.4, 145], [56.4, 145]], 96);
module hbi_k1_nez() hbi() hyc_revolution([[64, 138.05], [76, 138.05], [76, 140.6], [64, 140.6]], 96);
module hbi_k2_ames() hbi() hbi_disques(123, [37.4, 50.2], 3);
module hbi_k2_garnitures() hbi() for (i=[0:2]) hbi_garnit(39.4, 49.8, 123.05 + 5*i, 2.9);
module hbi_k2_lamelles() hbi() { translate([0, 0, 120.05]) hbi_ext(38.6, 50.7, 2.9); for (i=[0:2]) translate([0, 0, 126.05 + 5*i]) hbi_ext(38.6, 50.7, 1.9); translate([0, 0, 118.6]) linear_extrude(height=1.4) difference() { hbi_anneau(48, 52.85); translate([40, 0]) square([40, 10], center=true); } }
module hbi_k2_moyeu() hbi() { hyc_revolution([[22, 119], [26, 119], [26, 121], [33, 121], [33, 124], [26, 124], [26, 137], [22, 137]], 60); translate([0, 0, 121]) hbi_jante(32.6, 35, 16); }
module hbi_k2_piston() hbi() hyc_revolution([[32.8, 140.5], [40, 140.5], [40, 138.05], [49, 138.05], [49, 140.5], [50.8, 140.5], [50.8, 145], [32.8, 145]], 96);
module hbi_distributeur() hbi() { difference() { hyc_revolution([[22.4, 155], [29.2, 155], [29.2, 176], [48, 176], [48, 182], [22.4, 182]], 60); for (z=[157.5, 162, 166.5, 171]) translate([0, 0, z]) mel_bague(27.8, 31, 1.8); for (k=[0:5]) rotate(k*60) translate([42, 0, 170]) cylinder(r=2.7, h=20, $fn=14); } }
module hbi_distributeur_segments() hbi() for (z=[157.6, 162.1, 166.6, 171.1]) translate([0, 0, z]) mel_bague(27.9, 29.6, 1.6);

// ================================================================ MACHINE : rotor à 16 pôles sur la cage, stator à 24 dents bobinées
module hbi_poles(d=0) for (k=[0:15]) rotate(k*22.5 + 3.75) offset(delta=d) translate([92.4, 0]) square([5, 26], center=true);
module hbi_rotor_toles() hbi(84) linear_extrude(height=62, convexity=8) difference() { circle(99.2, $fn=144); circle(84.05, $fn=96); hbi_poles(0.15); hbi_quart(100); }
module hbi_rotor_aimants() hbi(84.3) linear_extrude(height=61.4) difference() { hbi_poles(); hbi_quart(100); }
module hbi_rotor_bagues() hbi() for (z=[81.5, 146.05]) translate([0, 0, z]) hbi_rc([[84.05, 0], [97.5, 0], [97.5, 2.4], [84.05, 2.4]]);
module hbi_stator_toles() hbi(84) difference() { hyc_stator_dents_toles(135, 100, 62, 24, 12); translate([0, 0, -1]) linear_extrude(height=64) hbi_quart(140); }
module hbi_stator_bobines() hbi(115) for (k=[1:18]) rotate(k*15) for (i=[0:7]) translate([105.9 + i*2.4, 0, 0]) rotate([0, 90, 0]) linear_extrude(height=2.12, convexity=4) difference() { rrect(77.6, 25.4, 7.2, $fn=20); rrect(64.6, 12.7, 1.5, $fn=8); }

// ---------------------------------------------------------------- capteur de position (résolveur)
module hbi_resolveur_rotor() hbi(156) linear_extrude(height=6) difference() { polygon([for (a=[0:3:357]) let(r = 88.5 + 1.7*cos(8*a)) [r*cos(a), r*sin(a)]]); circle(84.05, $fn=96); }
module hbi_resolveur_stator() hbi(156) { linear_extrude(height=6, convexity=6) { hbi_anneau(103, 110); for (k=[0:2]) rotate(k*120 + 30) difference() { translate([113, 0]) rrect(16, 15, 4); translate([115, 0]) circle(2.8, $fn=16); } }
    rotate(-100) translate([114, 0, 3]) rbox([14, 22, 9], 2); }
module hbi_resolveur_bobines() hbi(156) for (k=[0:23]) rotate(k*15) translate([91.6, -4, -0.8]) cube([11.6, 8, 7.6]);
module hbi_resolveur_vis() hbi(162) for (k=[0:2]) rotate(k*120 + 30) translate([115, 0, 0]) mel_vis(2.6, 6, 8, 4);

// ================================================================ CARTER DU MODULE, CHEMISE, BORNES
module hbi_rt(a, z) hbi(z) rotate(a) children();
HBI_OR = [for (k=[0:9]) 20 + k*28];                                                    // pattes de fixation (angles)
module hbi_carter() { difference() { union() {
        hbi() hbi_rc([[145.1, 0.1], [158, 0.1], [158, 12], [151, 14], [151, 157.9], [158, 158], [158, 168], [145.1, 168], [145.1, 56], [52, 56], [52, 70.6], [46.1, 70.6], [46.1, 57], [36.1, 57], [36.1, 44], [44, 44], [48, 50], [145.1, 50]], 120);
        for (z=[0.1, 158]) hbi(z) for (a=HBI_OR) rotate(a) hull() { translate([152, -11, 0]) cube([1, 22, 10]); translate([161, 0, 0]) cylinder(r=8, h=10, $fn=24); }
        for (a=[20:20:260]) hbi() rotate(a) translate([150, -2, 13]) cube([5.4, 4, 132]);
        for (a=[20:30:260]) hbi() rotate(a) translate([46, -2, 45.5]) cube([99.5, 4, 5]);
        hbi_b() translate([0, 0, 152]) rbox([84, 30, 12], 5); }
    for (z=[0.1, 158]) hbi(z) for (a=HBI_OR) rotate(a) translate([161, 0, -1]) cylinder(r=4.3, h=12, $fn=18);
    hbi_b() for (x=HYC_PH) translate([x, 0, 135]) cylinder(r=5.15, h=30, $fn=20); }
    for (z=[92, 141]) hbi_rt(-140, z) translate([150, 0, 0]) rotate([0, 90, 0]) difference() { union() { cylinder(r=9, h=36, $fn=28); translate([0, 0, 29]) cylinder(r=10.2, h=3, $fn=28); cylinder(r=13, h=8, $fn=28); } translate([0, 0, 2]) cylinder(r=6.8, h=40, $fn=24); } }
module hbi_carter_vis() for (a=HBI_OR) hbi(158) rotate(a) translate([161, 0, 0]) rotate([180, 0, 0]) mel_vis(4.1, 18, 13, 7);
module hbi_chemise() hbi() hbi_rc(concat([[135.1, 80], [144.9, 80]], [for (i=[0:5]) let(z = 85 + i*11) each [[144.9, z], [139.6, z + 0.6], [139.6, z + 6.4], [144.9, z + 7]]], [[144.9, 152], [135.1, 152]]), 120);
module hbi_roulement() hbi(57.3) hyc_billes(27, 46, 12);
module hbi_aiguilles() hbi(60) { mel_bague(20.05, 21.4, 14); }

module hbi_b() translate([HBI[0], 66, HBI[1]]) rotate([0, -8, 0]) children();             // repère des bornes, en haut du carter
module hbi_bornes() hbi_b() { hyc_bornes_embase(158); for (x=HYC_PH) translate([x - 3, -1.5, 118]) cube([6, 3, 32]); for (x=HYC_PH) translate([x - 3, 1.4, 118]) cube([6, 8.8, 3]); }
module hbi_connecteur() hbi_b() hyc_bornes_connecteur(158);
module hbi_cables() hbi_b() hyc_bornes_cables(158, 80, [-30, 0]);
module hbi_manchons() hbi_b() hyc_bornes_manchons(158);

// ================================================================ JOINTS
module hbi_joint_arbre() hbi(46.5) hyc_joint(20.05, 36.05, 8);
module hbi_joints_piston() hbi() { translate([0, 0, 78.6]) { for (q=[[79.35, 79.95], [31.05, 31.45]]) hyc_revolution([[q[0], 0], [q[1], 0], [q[1], 2.4], [q[0], 2.4]], 96); } }
module hbi_joint_plan() hbi(168) linear_extrude(height=0.8, convexity=8) difference() { union() { circle(158, $fn=120); for (a=HBI_OR) rotate(a) hull() { translate([150, -11]) square([2, 22]); translate([161, 0]) circle(8, $fn=24); } } circle(145.1, $fn=120); for (a=HBI_OR) rotate(a) translate([161, 0]) circle(4.4, $fn=16); }

// ================================================================ ARBRES PRIMAIRES DE LA BOÎTE
module hbi_arbre1() hbi() difference() { union() { translate([0, 0, 107.5]) hyc_cannelures(14.3, 12, 20); translate([0, 0, 119.4]) cylinder(r=13.6, h=205, $fn=40); translate([0, 0, 284]) hyc_roue(24, 2.6, 22, 13, 0, hyc_torsion(24, 2.6, 22, 1)); } translate([0, 0, 100]) cylinder(r=6, h=240, $fn=24); }
module hbi_arbre2() hbi() { difference() { union() { translate([0, 0, 118]) hyc_cannelures(21.9, 19.5, 24); translate([0, 0, 137.4]) cylinder(r=20.6, h=130, $fn=48); } translate([0, 0, 110]) cylinder(r=14.6, h=170, $fn=40); } translate([0, 0, 236]) hyc_roue(32, 2.6, 24, 20.5, 0, hyc_torsion(32, 2.6, 24, 1)); }

// ================================================================ BLOC HYDRAULIQUE ET POMPE ÉLECTRIQUE
module hbi_bloc() translate([139, 255, 300]) { difference() { rbox([24, 134, 142], 6); for (y=[-45:18:45], z=[-52, 52]) translate([12, y, z]) rotate([0, 90, 0]) cylinder(r=5, h=6, center=true, $fn=18); }
    for (s=[-1, 1], t=[-1, 1]) translate([-10, s*56, t*60]) rotate([0, -90, 0]) cylinder(r=7, h=8, $fn=20); }
module hbi_electrovannes() translate([151, 255, 300]) for (i=[0:3], j=[0, 1]) translate([0, -48 + 32*i, -20 + 40*j]) rotate([0, 90, 0]) { cylinder(r=11, h=26, $fn=32); translate([0, 0, 26 - eps]) cylinder(r=8, h=3, $fn=28); }
module hbi_bloc_faisceau() translate([151, 255, 300]) { translate([4, 0, 0]) rbox([9, 124, 13], 2); translate([-0.2, 40, 52]) rotate([0, 90, 0]) { cylinder(r=17, h=14, $fn=36); difference() { translate([0, 0, 13.9]) cylinder(r=14, h=14, $fn=36); translate([0, 0, 17]) cylinder(r=11.5, h=14, $fn=30); } } for (y=[-40, 0, 40]) translate([0, y, -52]) rotate([0, 90, 0]) mel_vis(3, 6, 10, 5); }
HBI_P = [104, 178];                                                                    // axe de la pompe [x, z]
module hbi_pompe_moteur() hyc_y(HBI_P, 196) { rcyl(29, 62, 4); for (k=[0:11]) rotate(k*30) translate([28, -1.5, 8]) cube([3, 3, 46]); }
module hbi_pompe_connecteur() hyc_y(HBI_P, 196) translate([0, 0, -10]) difference() { union() { cylinder(r=22, h=10.2, $fn=40); translate([0, 14, -6]) rbox([26, 14, 22], 3); } translate([0, 14, -12]) rbox([20, 8, 14], 2); }
module hbi_pompe_corps() { hyc_y(HBI_P, 258) { linear_extrude(height=26, convexity=4) hull() { circle(31, $fn=48); translate([14, 6]) circle(26, $fn=40); } translate([0, 0, 25.9]) linear_extrude(height=6) hull() { circle(27, $fn=48); translate([14, 6]) circle(22, $fn=40); } for (k=[0:4]) rotate(k*72 + 40) translate([22, 0, 31.8]) mel_vis(2.5, 4, 8, 4); }
    translate([82, 271, 203.9]) rotate([0, 139.5, 0]) rbox([18, 22, 8], 2); }
module hbi_pompe_tubes() { pipe([[125, 272, 200], [136, 272, 214], [139, 272, 222.3]], 6.5, 18); translate([139, 272, 222]) cylinder(r=9, h=7, $fn=24); }

// ================================================================ CONTEXTE
module hbi_ctx_vilebrequin() hbi() difference() { hyc_revolution([[0, -62], [30, -62], [30, -14], [44, -12], [44, 0], [0, 0]], 64); for (k=[0:7]) rotate(k*45 + 22.5) translate([31, 0, -20]) cylinder(r=5.3, h=22, $fn=16); }
module hbi_ctx_bloc() hbi(-32) linear_extrude(height=32, convexity=6) difference() { offset(r=16) offset(delta=-16) translate([-150, -215]) square([300, 345]); circle(46, $fn=60); translate([0, -130]) circle(40, $fn=60); for (a=HBI_OR) rotate(a) translate([161, 0]) circle(4.4, $fn=14); }
module hbi_2d_boite(d) offset(r=d) hull() { circle(116, $fn=96); translate([-112, 84]) circle(74, $fn=72); }
module hbi_ctx_boite() hbi() { translate([0, 0, 168.9]) linear_extrude(height=9, convexity=8) difference() { union() { circle(158, $fn=120); for (a=HBI_OR) rotate(a) translate([161, 0]) circle(8, $fn=24); hbi_2d_boite(6); } hbi_2d_boite(0); for (a=HBI_OR) rotate(a) translate([161, 0]) circle(4.4, $fn=14); }
    translate([0, 0, 177.8]) linear_extrude(height=152, convexity=8) difference() { hbi_2d_boite(6); hbi_2d_boite(0); }
    translate([0, 0, 182.2]) linear_extrude(height=8, convexity=8) difference() { hbi_2d_boite(3); circle(40, $fn=60); }
    translate([0, 0, 326]) linear_extrude(height=6, convexity=8) difference() { hbi_2d_boite(3); circle(30, $fn=60); } }
module hbi_ctx_roulements() hbi() { translate([0, 0, 183]) hyc_billes(20.65, 40, 11); translate([0, 0, 312]) hyc_billes(13.65, 30, 12); }
HBI_S = [-(24 + 47)*1.3*cos(35), (24 + 47)*1.3*sin(35)];                               // arbre secondaire (local x, y)
module hbi_ctx_secondaire() hbi() translate([HBI_S[0], HBI_S[1], 0]) { translate([0, 0, 192]) cylinder(r=14, h=132, $fn=36);
    translate([0, 0, 284]) hyc_roue(47, 2.6, 22, 13.9, hyc_phase(24, 0, atan2(HBI_S[1], HBI_S[0]), 47), hyc_torsion(47, 2.6, 22, -1));
    translate([0, 0, 236]) hyc_roue(39, 2.6, 24, 13.9, hyc_phase(32, 0, atan2(HBI_S[1], HBI_S[0]), 39), hyc_torsion(39, 2.6, 24, -1)); }

// ================================================================ LES DEUX ÉTATS, EN COUPE SIMPLIFIÉE (face plane vers +X) : f = 0 ouvert, 1 fermé
module hbi_e(f) translate([200, f == 1 ? HBI_EY[1] : HBI_EY[0], HBI_EZ]) scale(HBI_EK) children();
HBI_EY = [-215, 435]; HBI_EZ = -150; HBI_EK = 1.4;
module hbi_er(P) rotate([-90, 0, 0]) rotate(90) rotate_extrude(angle=180, $fn=64) polygon(P);
module hbi_ea(r0, r1, z0, z1) hbi_er([[r0, z0], [r1, z0], [r1, z1], [r0, z1]]);
function hbi_eg(f) = f == 1 ? 0 : 3;                                                    // jeu entre disques
module hbi_e_thermique(f) hbi_e(f) let(g = hbi_eg(f)) { hbi_er([[0, -40], [78, -40], [78, -28], [30, -28], [14, -24], [14, 82], [41, 82], [41, 87], [0, 87]]); hbi_ea(36, 41, 28, 82.1);
    for (i=[0:2]) translate([0, -i*(9 + 2*g) - g, 0]) hbi_ea(40.9, 66, 73, 78); }
module hbi_e_rotor(f) hbi_e(f) let(g = hbi_eg(f)) { hbi_er([[22, 0], [28, 0], [28, 14], [78, 14], [78, 150], [72, 150], [72, 20], [22, 20]]); hbi_ea(54, 72.1, 78.05, 83);
    for (i=[0:2]) translate([0, -i*(9 + 2*g) - 2*g, 0]) hbi_ea(46, 72.1, 69.05, 72.95);
    for (i=[0:2]) hbi_ea(46, 72.1, 105.05 + i*9, 108.95 + i*9); hbi_ea(54, 72.1, 131.05, 136); hbi_er([[78, 50], [92, 50], [92, 116], [78, 116]]); }
module hbi_e_piston(f) hbi_e(f) translate([0, f == 1 ? 0 : -18, 0]) hbi_er([[30, 40], [71.6, 40], [71.6, 47], [64, 47], [64, 50.95], [48, 50.95], [48, 47], [30, 47]]);
module hbi_e_sortie(f) hbi_e(f) { hbi_er([[0, 92], [41, 92], [41, 133], [36, 133], [36, 97], [14, 97], [14, 196], [0, 196]]); for (i=[0:2]) hbi_ea(40.9, 66, 100.05 + i*9, 104.95 + i*9); hbi_ea(40.9, 66, 127.05, 131); }
module hbi_e_stator(f) hbi_e(f) { hbi_ea(95, 122, 50, 116); }
module hbi_e_bobines(f) hbi_e(f) { hbi_ea(98, 117, 38, 49.9); hbi_ea(98, 117, 116.1, 128); }
module hbi_plan() rotate([90, 0, 90]) children();                                        // dessin 2D (y vers la droite, z vers le haut), relief vers +X
module hbi_fleche(L, w) polygon([[0, -w*0.45], [L - w*1.1, -w*0.45], [L - w*1.1, -w], [L, 0], [L - w*1.1, w], [L - w*1.1, w*0.45], [0, w*0.45]]);
module hbi_e_fl_therm() hbi_e(1) translate([0, -112, 0]) hbi_plan() linear_extrude(height=6) hbi_fleche(66, 17);
module hbi_e_fl_elec(f) hbi_e(f) for (s=[-1, 1]) translate([0, 83, s*172]) hbi_plan() linear_extrude(height=6) rotate(-90*s) hbi_fleche(44, 14);
module hbi_e_fl_sortie(f) hbi_e(f) translate([0, 201, 0]) hbi_plan() linear_extrude(height=6) hbi_fleche(66, 17);
module hbi_e_stop() hbi_e(0) translate([0, -80, 0]) hbi_plan() linear_extrude(height=6) for (a=[45, -45]) rotate(a) square([58, 11], center=true);
module hbi_e_plaque(f) hbi_e(f) translate([-4, 80, -205]) hbi_plan() linear_extrude(height=4) rrect(430, 62, 8);
module hbi_e_texte(f) hbi_e(f) translate([-0.05, 80, -205]) hbi_plan() linear_extrude(height=1.6) {
    translate([0, 5]) text(f == 1 ? "K0 FERMÉ" : "K0 OUVERT", size=17, halign="center", font="Liberation Sans:style=Bold", $fn=10);
    translate([0, -20]) text(f == 1 ? "les deux moteurs poussent" : "roulage électrique", size=17, halign="center", font="Liberation Sans:style=Bold", $fn=10); }
