// Thème PROPULSION ET QUATRE ROUES MOTRICES : ligne arrière d'une voiture à moteur transversal, arbre raccourci pour garder des pièces lisibles.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut. Origine : croisement de l'axe des roues arrière et de l'axe du pignon d'attaque.
// Pont : couronne à gauche, couvercle latéral à gauche ; le différentiel sort vers +Y, le pignon vers l'intérieur du carter (-X).
// Pièces en position montée ; l'éclaté est fait par le visualiseur.
include <hybride_essieu_arriere.scad>

module ti_x(x0=0) translate([x0, 0, 0]) rotate([0, 90, 0]) children();           // +Z local -> +X, +Y local -> +Y
module ti_xm(x0=0) translate([x0, 0, 0]) mirror([1, 0, 0]) rotate([0, 90, 0]) children();   // +Z local -> -X
module ti_y(y0=0) hyc_y([0, 0], y0) children();                                   // +Z local -> +Y
module ti_rev(P, fn=fn_mid) rotate_extrude($fn=fn) polygon(P);
module ti_couronne(n, r, a=0) for (k=[0:n-1]) rotate(a + k*360/n) translate([r, 0, 0]) children();

// ---------------------------------------------------------------- couple conique à denture spirale : sommet des cônes à l'origine, axe +Z
// roues conjuguées : même loi de spirale rapportée au nombre de dents, sens opposés
function ti_p(R, d, h, az) = R*[sin(d + h/R*57.3)*cos(az), sin(d + h/R*57.3)*sin(az), cos(d + h/R*57.3)];
function ti_section(z, d, R, m, S, ph, ad, jeu) = let(r=R*sin(d), w0=PI*m/4 - jeu)
    [for (k=[0:z-1]) let(c=ph + 360*k/z + S*360/z) for (q=[[-1.1, -1], [0, -1], [ad, -1], [ad, 1], [0, 1], [-1.1, 1]])
        ti_p(R, d, q[0]*m, c + q[1]*(w0 - q[0]*m*0.36)/r*57.3)];
function ti_az(p) = atan2(p[1], p[0]);
module ti_denture(z, d, R0, R1, mo, S, ph, ad, zd, bore, jeu=0.32, n=6) {
    s = [for (i=[0:n]) let(R=R0 + (R1 - R0)*i/n) ti_section(z, d, R, mo*R/R1, S*(i/n - 0.5), ph, ad, jeu)];
    rb = R1*sin(d) - 1.6*mo*cos(d); a1 = s[n]; a0 = s[0]; zi = min([for (p=a0) p[2]]);
    L = concat(s, [[for (p=a1) [rb*cos(ti_az(p)), rb*sin(ti_az(p)), zd]], [for (p=a1) [bore*cos(ti_az(p)), bore*sin(ti_az(p)), zd]], [for (p=a0) [bore*cos(ti_az(p)), bore*sin(ti_az(p)), zi]]]);
    N = len(a0); M = len(L);
    polyhedron(points=[for (l=L) each l], faces=[for (i=[0:M-1], j=[0:N-1]) let(a=i*N + j, b=i*N + (j+1)%N, c=((i+1)%M)*N + (j+1)%N, e=((i+1)%M)*N + j) each [[a, c, b], [a, e, c]]], convexity=10); }
TI_ZP = 11; TI_ZG = 37; TI_DP = atan(TI_ZP/TI_ZG); TI_M = 4.86; TI_R = TI_M*TI_ZG/2/cos(TI_DP);      // pont : rapport 3,36
TR_ZP = 17; TR_ZG = 29; TR_DP = atan(TR_ZP/TR_ZG); TR_M = 3.9; TR_R = TR_M*TR_ZG/2/cos(TR_DP);       // renvoi d'angle

// ---------------------------------------------------------------- roulement à rouleaux coniques, base à z=0, petit diamètre des rouleaux en haut
module ti_conique(r0, r1, w) { e = (r1 - r0); rm = (r0 + r1)/2; n = floor(2*PI*rm/(e*0.42));
    ti_rev([[r0, 0], [r0 + e*0.36, 0], [r0 + e*0.36, 1.5], [r0 + e*0.2, w - 2], [r0 + e*0.2, w], [r0, w]], 60);
    ti_rev([[r1, 1.5], [r1 - e*0.1, 1.5], [r1 - e*0.28, w - 1], [r1 - e*0.28, w], [r1, w]], 60);
    ti_couronne(n, rm + e*0.09) rotate([0, -8, 0]) translate([0, 0, 1.8]) cylinder(r1=e*0.18, r2=e*0.15, h=w - 4.2, $fn=12); }

// ================================================================ PONT ARRIÈRE
TI_VC = [for (a=[18:36:342]) a];                                                    // vis de couvercle
module ti_pont_nez(d=0) ti_x() ti_rev([[0, 50], [54, 50], [54, 132], [45, 146], [45, 180], [60, 190], [92, 190], [92, 199.95], [0, 199.95]]);
module ti_oreilles_pos() for (p=[[155, 118], [155, -118], [-150, -10]]) translate([p[0], p[1], 0]) children();
module ti_carter_pont() difference() {
    union() {
        ti_y() ti_rev([[0, -97], [48, -97], [54, -82], [55, -62], [70, -50], [109, 4], [109, 45], [118, 45], [118, 55.95], [0, 55.95]]);
        ti_pont_nez();
        for (s=[-1, 1]) hull() { translate([155, s*118, 0]) cylinder(r=30, h=30, center=true, $fn=48); translate([141, s*42, 0]) cube([32, 8, 26], center=true); }
        hull() { translate([-150, -10, 0]) cylinder(r=30, h=30, center=true, $fn=48); translate([-92, -10, 0]) cube([20, 60, 30], center=true); }
        ti_oreilles_pos() cylinder(r=33, h=44, center=true, $fn=60);
        for (a=[-60, 60]) ti_x(52) rotate(a + 90) translate([48, -3, 0]) cube([26, 6, 80]);                              // nervures
        translate([-72, 20, -88]) rotate([0, 35, 0]) cylinder(r=17, h=22, center=true, $fn=32);  translate([-112, 28, 26]) rotate([0, 90, 0]) cylinder(r=17, h=20, center=true, $fn=32); }
    ti_y() ti_rev([[0, -98], [40.05, -98], [40.05, -85], [38, -85], [38, -80], [46.05, -80], [46.05, -60], [63, -45], [102, 8], [102, 57], [0, 57]]);
    ti_x() ti_rev([[0, 40], [42.05, 40], [42.05, 120], [30, 120], [30, 160], [34.05, 160], [34.05, 201], [0, 201]], 60);
    ti_oreilles_pos() cylinder(r=28.05, h=60, center=true, $fn=60);
    ti_y(40) ti_couronne(10, 112, 18) cylinder(r=3.2, h=20, $fn=16);
    ti_x(189) ti_couronne(6, 85, 0) cylinder(r=4.3, h=20, $fn=16);
    translate([-72, 20, -88]) rotate([0, 35, 0]) cylinder(r=9.1, h=60, center=true, $fn=24);  translate([-112, 28, 26]) rotate([0, 90, 0]) cylinder(r=9.1, h=60, center=true, $fn=24); }
module ti_couvercle_pont() difference() { union() { ti_y() ti_rev([[104, 56.45], [104, 60], [56, 65], [46.05, 65], [46.05, 80], [38, 80], [38, 85], [40.05, 85], [40.05, 97], [48, 97], [54, 82], [57, 73], [108, 67], [118, 66], [118, 56.45]]);
        ti_y(69) for (k=[0:9]) rotate(k*36) translate([52, -2.5, -2]) cube([50, 5, 7]); }
    ti_y(40) ti_couronne(10, 112, 18) cylinder(r=3.6, h=40, $fn=16); }
module ti_joint_couvercle() ti_y(55.95) linear_extrude(height=0.5) difference() { circle(118, $fn=fn_mid); circle(102, $fn=fn_mid); ti_couronne(10, 112, 18) circle(3.6, $fn=16); }
module ti_vis_couvercle() ti_y(67.3) ti_couronne(10, 112, 18) mel_vis(3.1, 24, 10, 6);
module ti_bouchon_vidange() translate([-72, 20, -88]) rotate([0, 35, 0]) translate([0, 0, -11.5]) rotate([180, 0, 0]) ti_bouchon();
module ti_bouchon_niveau() translate([-122, 28, 26]) rotate([0, -90, 0]) translate([0, 0, 0.5]) ti_bouchon();
module ti_bouchon() { difference() { cylinder(r=15, h=8, $fn=32); translate([0, 0, 3]) hex(10, 8); } translate([0, 0, -13]) cylinder(r=9, h=13.1, $fn=24); translate([0, 0, -0.45]) cylinder(r=16.5, h=1.6, $fn=32); }
// couple conique
module ti_couronne_dent() ti_y() difference() { ti_denture(TI_ZG, 90 - TI_DP, 66, TI_R, TI_M, 0.9, 180/TI_ZG, 0.55, 42, 52.1); ti_couronne(8, 71, 0) translate([0, 0, 26]) cylinder(r=3.9, h=20, $fn=16); }
module ti_pignon() ti_x() { ti_denture(TI_ZP, TI_DP, 66, TI_R, TI_M, -0.9, 90, 0.7, 97, 9); translate([0, 0, 62]) cylinder(r=11, h=36, $fn=32);
    translate([0, 0, 96.9]) cylinder(r=20, h=24.1, $fn=48); translate([0, 0, 120.9]) cylinder(r=16, h=72, $fn=48); translate([0, 0, 192]) hyc_cannelures(14, 44, 20); }
module ti_vis_couronne() ti_y(50) ti_couronne(8, 71, 0) mel_vis(3.8, 20, 13, 6);
module ti_ecrou_pignon() ti_x() difference() { union() { translate([0, 0, 178]) cylinder(r=20, h=14, $fn=48); translate([0, 0, 191.9]) hex(38, 11); } translate([0, 0, 170]) cylinder(r=16.05, h=50, $fn=40); }
module ti_douille() ti_x(121) ti_rev([[16.05, 0], [21, 0], [21, 12], [25, 19], [21, 26], [21, 38.9], [16.05, 38.9]], 48);
// différentiel
module ti_diff_boitier() ti_y() difference() {
    ti_rev([[15, -82], [27, -82], [27, -61], [33, -61], [33, -46], [44, -30], [51, -12], [52, 41.9], [88, 41.9], [88, 50], [50, 50], [46, 56], [33, 61], [27, 61], [27, 82], [15, 82]]);
    sphere(43, $fn=60); rotate([90, 0, 0]) scale([1, 0.9, 1]) cylinder(r=26, h=140, center=true, $fn=48); rotate([0, 90, 0]) cylinder(r=8.05, h=140, center=true, $fn=28);
    translate([0, 0, 41]) ti_couronne(8, 71, 0) cylinder(r=4, h=12, $fn=16); }
module ti_planetaires() ti_y() for (s=[0, 1]) mirror([0, 0, s]) { rotate(11.25) mel_conique(16, 27, 17, 0.66, 14.45, 14); }
module ti_satellites() ti_y() for (s=[0, 180]) rotate([0, 90, s]) mel_conique(10, 16.9, 27, 0.66, 7.95, 8);
module ti_axe_satellites() ti_y() rotate([0, 90, 0]) cylinder(r=7.9, h=99, center=true, $fn=28);
// roulements et joints
module ti_roul_diff(g) if (g == 1) ti_y(62) ti_conique(27, 46, 18); else ti_y(-62) mirror([0, 0, 1]) ti_conique(27, 46, 18);
module ti_roul_pignon(k) if (k == 0) ti_x(98) ti_conique(20, 42, 22); else ti_x(178) mirror([0, 0, 1]) ti_conique(16, 34, 18);
module ti_spi_pignon() ti_x(191) mirror([0, 0, 1]) hyc_joint(20, 34, 8);
module ti_spi_sortie(g) if (g == 1) ti_y(95) mirror([0, 0, 1]) hyc_joint(25.85, 40, 9); else ti_y(-95) hyc_joint(25.85, 40, 9);
// silentblocs à axe vertical
module ti_silent_caout() ti_oreilles_pos() difference() { cylinder(r=26, h=44, center=true, $fn=60); cylinder(r=12, h=50, center=true, $fn=40); for (a=[0, 180]) rotate(a) translate([19, 0, 0]) scale([0.4, 1, 1]) cylinder(r=10, h=60, center=true, $fn=24); }
module ti_silent_acier() ti_oreilles_pos() { mel_bagc(26, 28, 46); mel_bagc(6.5, 12, 56); }
module mel_bagc(r0, r1, w) translate([0, 0, -w/2]) mel_bague(r0, r1, w);
module ti_silent_vis() ti_oreilles_pos() translate([0, 0, -28.05]) rotate([180, 0, 0]) { mel_vis(6.2, 84, 18, 11); mel_bague(6.3, 17, 2.4); }

// ================================================================ COUPLEUR PILOTÉ : x 200 -> 358
module ti_coup_carter() difference() { union() {
        ti_x() ti_rev([[0, 200.05], [92, 200.05], [92, 210], [78, 210], [78, 312], [70, 324], [46, 326], [44, 348], [0, 348]]);
        for (a=[0:30:330]) ti_x() rotate(a + 15) translate([76, -2, 209]) cube([7, 4, 100]);
        hull() { translate([232, 34, -92]) cylinder(r=21, h=16, center=true, $fn=40); translate([232, 28, -60]) cylinder(r=21, h=10, center=true, $fn=40); }                       // logement de filtre
        hull() { translate([216, -52, -92]) rotate([0, 90, 0]) cylinder(r=25, h=26, $fn=40); translate([216, -30, -50]) rotate([0, 90, 0]) cylinder(r=25, h=26, $fn=40); }           // logement de pompe
        translate([226, 64, 0]) cube([72, 18.95, 56]); }
    ti_x() ti_rev([[0, 199], [71, 199], [71, 318], [38.05, 318], [38.05, 342], [40, 342], [40, 349], [0, 349]]);
    ti_x(195) ti_couronne(6, 85, 0) cylinder(r=4.3, h=30, $fn=16);
    translate([232, 34, -101]) cylinder(r=15.6, h=30, $fn=40);  translate([220, -52, -92]) rotate([0, 90, 0]) cylinder(r=20.05, h=30, $fn=40); }
module ti_coup_vis() ti_x(189.95) ti_couronne(6, 85, 0) rotate([180, 0, 0]) mel_vis(4.2, 26, 13, 7);
module ti_coup_moyeu() ti_x() difference() { union() { translate([0, 0, 207]) cylinder(r=25, h=32, $fn=48); translate([0, 0, 238.9]) hyc_cannelures(33, 57, 36); } translate([0, 0, 190]) hyc_cannelures(14, 60, 20, 0.12); translate([0, 0, 202]) cylinder(r=22.5, h=4, $fn=40); translate([0, 0, 236]) cylinder(r=14.2, h=80, $fn=40); }
module ti_coup_cloche() ti_x() difference() { union() { translate([0, 0, 238]) difference() { cylinder(r=67, h=74, $fn=fn_mid); translate([0, 0, -1]) cylinder(r=61, h=66, $fn=fn_mid); ti_couronne(18, 64) translate([-5, -2.6, -1]) cube([10, 5.2, 66]); }
        translate([0, 0, 303]) cylinder(r=30, h=16, $fn=48); translate([0, 0, 318]) cylinder(r=24, h=34, $fn=48); translate([0, 0, 350]) cylinder(r=58, h=8, $fn=60); }
    translate([0, 0, 340]) ti_couronne(6, 50) cylinder(r=4.2, h=30, $fn=16); translate([0, 0, 344]) cylinder(r=14, h=20, $fn=40); }
TI_DX = 246;                                                                          // empilage des disques, 7 paires
module ti_coup_lisse(k) ti_x(TI_DX + k*7.6) linear_extrude(height=3) difference() { union() { circle(60.4, $fn=fn_mid); ti_couronne(18, 61) square([4.6, 4.6], center=true); } circle(37, $fn=48); }
module ti_coup_garni(k) ti_x(TI_DX + 3.6 + k*7.6) linear_extrude(height=3.4) difference() { circle(57.5, $fn=fn_mid); offset(delta=0.2) hull() hyc_cannelures_2d(33.2, 36); ti_couronne(12, 47) square([26, 1.6], center=true); }
module hyc_cannelures_2d(r, n) circle(r, $fn=n);
module ti_coup_piston() ti_x() { ti_rev([[35, 212], [58, 212], [58, 226], [54, 226], [54, 236], [38, 236], [38, 226], [35, 226]], 60); translate([0, 0, 236.4]) hyc_butee(); }
module hyc_butee() { mel_bague(38, 55, 1.6); ti_couronne(24, 46.5) translate([-7, 0, 4]) rotate([0, 90, 0]) cylinder(r=2.4, h=14, $fn=12); mel_bague(39, 41, 5); mel_bague(38, 55, 1); translate([0, 0, 6.5]) mel_bague(38, 55, 1.8); }
module ti_coup_roul() ti_x(320) hyc_billes(24, 38, 14);
module ti_coup_spi() ti_x(347.5) mirror([0, 0, 1]) hyc_joint(24, 40, 5);
module ti_coup_pompe() translate([221, -52, -92]) rotate([0, 90, 0]) { cylinder(r=20, h=20.9, $fn=40); translate([0, 0, 21]) cylinder(r=24, h=5, $fn=40); translate([0, 0, 25.9]) rcyl(19, 52, 4); translate([0, 0, 40]) rotate(0) translate([18, 0, 0]) rbox([22, 18, 18], 3); }
module ti_coup_filtre() translate([232, 34, -99.5]) { difference() { cylinder(r=14.5, h=28, $fn=40); translate([0, 0, -1]) cylinder(r=7, h=30, $fn=28); } for (z=[0, 25.5]) translate([0, 0, z]) mel_bague(7, 15.2, 2.5); }
module ti_coup_filtre_bouchon() translate([232, 34, -101.1]) rotate([180, 0, 0]) { cylinder(r=20, h=6, $fn=40); hex(17, 13); translate([0, 0, -0.9]) mel_bague(15.8, 18.5, 0.9); }
module ti_coup_calc() translate([262, 83, 28]) { translate([0, 9, 0]) rbox([70, 18, 54], 4); for (k=[-2:2]) translate([k*11 - 2, 17, -20]) cube([4, 5, 40]); translate([46, 9, 0]) rbox([24, 14, 28], 3); }

// ================================================================ ARBRE LONGITUDINAL : x 358 -> 890
module ti_homo_bol() ti_x(358.05) difference() { union() { cylinder(r=58, h=8, $fn=60); cylinder(r=43, h=50, $fn=60); translate([0, 0, 43]) mel_bague(42, 45, 7); }
    translate([0, 0, 6]) cylinder(r=33, h=60, $fn=60); ti_couronne(6, 27.5, 30) translate([0, 0, 6]) cylinder(r=8.2, h=60, $fn=24); translate([0, 0, -1]) ti_couronne(6, 50) cylinder(r=4.3, h=20, $fn=16); }
module ti_homo_vis() ti_x(366.1) ti_couronne(6, 50) mel_vis(4.1, 16, 10, 7);
module ti_homo_noix() ti_x(386) { difference() { intersection() { sphere(25, $fn=48); cylinder(r=30, h=26, center=true); } ti_couronne(6, 27.5, 30) cylinder(r=8.2, h=60, center=true, $fn=24); }
    difference() { intersection() { sphere(32.4, $fn=48); cylinder(r=40, h=24, center=true); } sphere(25.4, $fn=48); ti_couronne(6, 27.5, 30) cube([30, 17, 17], center=true); } }
module ti_homo_billes() ti_x(386) ti_couronne(6, 27.5, 30) sphere(7.9, $fn=24);
module ti_homo_soufflet() ti_x(402) difference() { ti_rev([[43.2, -10], [47.5, -10], [47.5, 10], [44, 16], [36, 14], [34, 22], [30, 20], [28, 28], [23, 26], [22, 36], [18, 38], [18, 52], [14.2, 52], [14.2, 36], [18, 22], [30, 14], [42, 8], [43.2, 6]]); translate([0, 0, -11]) cylinder(r=45.05, h=17.5, $fn=60); }
module ti_homo_colliers() ti_x(402) { translate([0, 0, 0]) mel_bague(47.55, 49, 7); translate([0, 0, 42]) mel_bague(18.05, 19.4, 7); }
module ti_etrier() difference() { union() { for (s=[-1, 1]) hull() { translate([s*33, 0, 0]) rotate([0, 90, 0]) cylinder(r=18, h=9, center=true, $fn=40); translate([s*24, 0, -46]) cube([18, 34, 8], center=true); } translate([0, 0, -58]) cylinder(r=33, h=14, $fn=48); }   // tourillon sur X local, base vers -Z
    rotate([0, 90, 0]) cylinder(r=12.05, h=100, center=true, $fn=36); translate([0, 0, -8]) cylinder(r=26, h=34, center=true, $fn=40); }
TI_XC = 640;                                                                          // centre du croisillon
module ti_arbre_ar() { ti_x() { translate([0, 0, 399.1]) cylinder(r=14, h=71, $fn=40); translate([0, 0, 466]) cylinder(r1=20, r2=33, h=14, $fn=60); translate([0, 0, 479.9]) cylinder(r=33, h=103, $fn=60); } ti_x(TI_XC) ti_etrier(); ti_x(430) translate([0,0,96]) translate([33, 0, 0]) cube([3, 22, 28], center=true); }
module ti_croisillon() translate([TI_XC, 0, 0]) for (a=[0, 90]) rotate([a, 0, 0]) { cylinder(r=8, h=58, center=true, $fn=28); if (a == 0) sphere(15, $fn=36); }
module ti_croisillon_coupelle(k) translate([TI_XC, 0, 0]) rotate([k*90, 0, 0]) translate([0, 0, 19]) difference() { cylinder(r=12, h=18.4, $fn=36); translate([0, 0, -1]) cylinder(r=8.05, h=12, $fn=28); }
module ti_palier_roul() ti_x(722) hyc_billes(18, 38, 17);
module ti_palier_caout() ti_x(722) difference() { ti_rev([[38.05, 0], [44, 0], [48, 12], [54, 12], [58, 0], [63, 0], [63, 17], [59, 17], [55, 17], [47, 17], [42, 17], [38.05, 17]]); }
module ti_palier_support() difference() { union() { ti_x(720) mel_bague(63.05, 67, 21); for (s=[-1, 1]) { translate([730.5, s*84, 10]) cube([38, 42, 7], center=true); translate([720, s > 0 ? 63.5 : -69.5, 6.5]) cube([21, 6, 7]); } }
    for (s=[-1, 1]) translate([730.5, s*90, 0]) cylinder(r=5.2, h=40, $fn=20); }
module ti_palier_vis() for (s=[-1, 1]) translate([730.5, s*90, 6.4]) rotate([180, 0, 0]) mel_vis(4.9, 28, 15, 8);
module ti_bride3(h) linear_extrude(height=h) difference() { union() { circle(30, $fn=48); for (k=[0:2]) rotate(k*120) hull() { circle(17, $fn=30); translate([46, 0]) circle(14, $fn=30); } } for (k=[0:2]) rotate(k*120) translate([46, 0]) circle(5.2, $fn=20); }
module ti_fourche_av() { ti_x(TI_XC) mirror([0, 0, 1]) rotate(90) ti_etrier(); ti_x() { translate([0, 0, 696]) cylinder(r=26, h=25.9, $fn=48); translate([0, 0, 720]) cylinder(r=18, h=25, $fn=48); translate([0, 0, 744]) hyc_cannelures(16, 36, 24); } }
module ti_tube_av() difference() { ti_x() { translate([0, 0, 745.5]) cylinder(r=24, h=8, $fn=48); translate([0, 0, 752]) cylinder(r1=20, r2=33, h=14, $fn=60); translate([0, 0, 765.9]) cylinder(r=33, h=96, $fn=60); translate([0, 0, 861.8]) cylinder(r1=33, r2=24, h=20, $fn=60); translate([0, 0, 881.7]) ti_bride3(9); } ti_x(740) hyc_cannelures(16, 42, 24, 0.12); }
// flector : trois trous pour chaque bride
module ti_flector() ti_x(890.8) difference() { linear_extrude(height=27) offset(r=-8) offset(r=8, $fn=40) { union() { ti_couronne(6, 46) circle(18, $fn=36); difference() { circle(50, $fn=48); circle(30, $fn=48); } } } ti_couronne(6, 46) translate([0, 0, -1]) cylinder(r=7.1, h=40, $fn=48); ti_couronne(6, 46, 30) translate([18, 0, -1]) scale([1, 0.5, 1]) cylinder(r=5, h=40, $fn=20); }
module ti_flector_bagues() ti_x(890.8) ti_couronne(6, 46) mel_bague(5.1, 7, 27.1);
module ti_flector_fleches() ti_x(890.8) for (k=[0:5]) rotate(k*60 + 30) translate([54, 0, 13.5]) rotate([0, 90, 0]) rotate(k%2*180) translate([0, 0, -1.4]) linear_extrude(height=2) translate([-8, 0]) hbi_fleche(16, 4);
module ti_flector_vis(c) if (c == 0) ti_x(881.6) ti_couronne(3, 46) rotate([180, 0, 0]) { mel_vis(4.9, 48, 15, 8); translate([0, 0, -50]) ti_ecrou_f(); } else ti_x(927.7) ti_couronne(3, 46, 60) { mel_vis(4.9, 48, 15, 8); translate([0, 0, -50]) ti_ecrou_f(); }
module ti_ecrou_f() { translate([0, 0, 4]) hex(15, 8.8); translate([0, 0, 11.4]) cylinder(r=10.5, h=1.5, $fn=28); }
// repères de peinture
module ti_repere(k) if (k == 0) ti_x(350.5) translate([-59, -4, 0]) cube([1.4, 8, 7]); else if (k == 1) ti_x(358.6) translate([-59, -4, 0]) cube([1.4, 8, 7]); else if (k == 2) ti_x(882.2) translate([-32, -4, 0]) cube([2.6, 8, 8]); else ti_x(918.7) rotate(60) translate([-32, -4, 0]) rotate(0) cube([2.6, 8, 8]);

// ================================================================ RENVOI D'ANGLE : axe transversal à x = TR_X
TR_X = 1085;
module ti_r() translate([TR_X, 0, 0]) children();
module ti_renvoi_carter() difference() { union() {
        ti_r() ti_y() ti_rev([[0, -58], [52, -58], [55, -34], [76, -16], [76, 37], [85, 37], [85, 45.95], [0, 45.95]]);
        ti_r() intersection() { ti_xm() ti_rev([[0, 40], [52, 40], [50, 100], [46, 136], [0, 136]]); translate([-200, -100, -100]) cube([200, 145.95, 200]); }
        for (a=[0, 180]) ti_r() ti_xm(0) rotate(a) translate([44, -3, 50]) cube([16, 6, 70]);
        ti_r() ti_y(-58) ti_rev([[0, 0], [74, 0], [74, 9], [0, 9]]); }
    ti_r() ti_y() ti_rev([[0, -59], [30, -59], [30, -50], [44.05, -50], [44.05, -34], [68, -14], [68, 47], [0, 47]]);
    ti_r() ti_xm() ti_rev([[0, 30], [40.05, 30], [40.05, 84], [32, 84], [32, 112], [36.05, 112], [36.05, 137], [0, 137]], 60);
    ti_r() ti_y(30) ti_couronne(8, 80, 22.5) cylinder(r=2.6, h=30, $fn=14);  ti_r() ti_y(-60) ti_couronne(6, 66, 30) cylinder(r=4.3, h=20, $fn=14); }
module ti_renvoi_couvercle() ti_r() ti_y() difference() { ti_rev([[68, 46], [68, 51], [44.05, 51], [44.05, 64], [30, 64], [30, 72], [50, 72], [54, 60], [85, 55], [85, 46]]); translate([0, 0, 40]) ti_couronne(8, 80, 22.5) cylinder(r=2.9, h=30, $fn=14); }
module ti_renvoi_vis() ti_r() ti_y(56.3) ti_couronne(8, 80, 22.5) mel_vis(2.5, 18, 8, 5);
module ti_renvoi_couronne() ti_r() ti_y() { ti_denture(TR_ZG, 90 - TR_DP, 44, TR_R, TR_M, -0.8, 0, 0.6, 44, 25); difference() { translate([0, 0, -72]) cylinder(r=26, h=152, $fn=48); translate([0, 0, -80]) hyc_cannelures(21, 190, 28, 0.1); } }
module ti_renvoi_pignon() ti_r() ti_xm() { rotate(0) ti_denture(TR_ZP, TR_DP, 44, TR_R, TR_M, -0.8, 90, 0.7, 63, 9); translate([0, 0, 38]) cylinder(r=11, h=26, $fn=32); translate([0, 0, 62.9]) cylinder(r=19, h=21, $fn=48); translate([0, 0, 83]) cylinder(r=17, h=82.8, $fn=48); }
module ti_renvoi_bride() ti_r() ti_xm() { difference() { union() { translate([0, 0, 131]) cylinder(r=22, h=27, $fn=48); translate([0, 0, 157.3]) rotate(60) ti_bride3(9); } translate([0, 0, 120]) cylinder(r=17.05, h=60, $fn=48); } }
module ti_renvoi_roul() ti_r() { ti_y(51) hyc_billes(26, 44, 13); ti_y(-50) hyc_billes(26, 44, 13); ti_xm(-66) ti_conique(19, 40, 18); ti_xm(-130) mirror([0, 0, 1]) ti_conique(17, 36, 17); }
module ti_renvoi_spi() ti_r() { ti_xm(-136) mirror([0, 0, 1]) hyc_joint(22, 36, 5.5); }

// ================================================================ ARBRES DE ROUE
module ti_a(g) translate([0, g == 1 ? 48 : -9, -150]) children();
module ti_arbre_acier(g) ti_a(g) hea_arbre_acier(g);
module ti_arbre_soufflets(g) ti_a(g) hea_arbre_soufflets(g);
module ti_arbre_colliers(g) ti_a(g) hea_arbre_colliers(g);

// ================================================================ HORS MONTAGE : boîte de transfert, bride de propulsion, bidons, panneau
TI_BT = [-330, 0, 420];
module ti_t() translate(TI_BT) children();
TI_BTZ = -104;                                                                        // entraxe des deux sorties
module ti_bt_carter() ti_t() difference() { union() { hull() { ti_x(-70) cylinder(r=62, h=60, $fn=60); translate([0, 0, TI_BTZ]) ti_x(-70) cylinder(r=54, h=60, $fn=60); }
        ti_x(-110) cylinder(r=40, h=41, $fn=48); ti_x(-11) cylinder(r1=60, r2=42, h=50, $fn=48); translate([0, 0, TI_BTZ]) ti_x(-11) cylinder(r=38, h=36, $fn=48);
        for (z=[40, -20, -85, -140]) translate([-74, 0, z]) rotate([0, 90, 0]) cylinder(r=4, h=68, $fn=16); }
    hull() { ti_x(-62) cylinder(r=55, h=46, $fn=60); translate([0, 0, TI_BTZ]) ti_x(-62) cylinder(r=47, h=46, $fn=60); }
    ti_x(-120) cylinder(r=20, h=200, $fn=40); translate([0, 0, TI_BTZ]) ti_x(-20) cylinder(r=18, h=60, $fn=40); }
module ti_bt_arbres() ti_t() { ti_x(-150) cylinder(r=16, h=220, $fn=40); ti_x(-156) ti_bride3(9); ti_x(69) hyc_cannelures(16, 34, 20); translate([0, 0, TI_BTZ]) { ti_x(-58) cylinder(r=14, h=110, $fn=40); ti_x(51) ti_bride3(9); } }
module ti_bt_chaine() ti_t() { for (z=[0, TI_BTZ]) translate([0, 0, z]) ti_x(-48) linear_extrude(height=20) difference() { circle(33, $fn=48); circle(z == 0 ? 16.05 : 14.05, $fn=40); }
    ti_x(-46) linear_extrude(height=16, convexity=6) difference() { hull() { circle(39, $fn=48); translate([-TI_BTZ, 0]) circle(39, $fn=48); } hull() { circle(33.4, $fn=48); translate([-TI_BTZ, 0]) circle(33.4, $fn=48); } } }
module ti_bt_moteur() ti_t() { translate([-44, -64, -40]) rotate([90, 0, 0]) { cylinder(r=26, h=22, $fn=40); translate([0, 0, 21]) rcyl(20, 50, 4); } }
module ti_bride_propulsion() translate([330, 0, 470]) ti_x() difference() { union() { ti_bride3(10); translate([0, 0, -44]) cylinder(r=22, h=46, $fn=48); } translate([0, 0, -50]) hyc_cannelures(14, 80, 20, 0.1); }
// bidons
module ti_bidon(p, L, H) translate(p) { rbox_v([L, 62, H], 14); hull() { translate([0, 0, H/2 - 0.1]) linear_extrude(height=0.1) rrect(L, 62, 14); translate([0, 0, H/2 + 26]) cylinder(r=17, h=1, $fn=40); } translate([0, 0, H/2 + 26]) cylinder(r=15, h=10, $fn=40); }
module ti_bidon_bouchon(p, H) translate(p + [0, 0, H/2 + 36]) { cylinder(r=18, h=20, $fn=36); cylinder(r=20, h=3, $fn=36); }
module ti_face(p) translate(p) rotate([90, 0, 180]) children();                       // dessin 2D lu depuis +Y
module ti_ecrit(t, s, h=1.4) linear_extrude(height=h) hea_txt(t, s);
TI_B1 = [-280, 60, -330]; TI_B2 = [-420, 60, -350];
module ti_huile_corps() { ti_bidon(TI_B1, 116, 180); ti_bidon(TI_B2, 92, 140); }
module ti_huile_bouchons() { ti_bidon_bouchon(TI_B1, 180); ti_bidon_bouchon(TI_B2, 140); }
module ti_huile_etiquettes() { ti_face(TI_B1 + [0, 30.9, -6]) linear_extrude(height=1) rrect(100, 120, 5); ti_face(TI_B2 + [0, 30.9, -6]) linear_extrude(height=1) rrect(82, 96, 5); }
module ti_huile_textes() { ti_face(TI_B1 + [0, 31.8, 0]) { translate([0, 22]) ti_ecrit("HUILE", 17); translate([0, -6]) ti_ecrit("DE PONT", 15); translate([0, -36]) ti_ecrit("GL-5", 19); }
    ti_face(TI_B2 + [0, 31.8, 0]) { translate([0, 14]) ti_ecrit("HUILE DE", 12); translate([0, -12]) ti_ecrit("COUPLEUR", 11.5); } }

// panneau : trois voitures vues de dessus, avant à gauche du lecteur ; f = 0 propulsion, 1 quatre roues à coupleur, 2 tout-terrain
TI_PX = [1130, 735, 340]; TI_PZ = 470; TI_PY = -200;
module ti_pan(f, y=0) ti_face([TI_PX[f] - 110, TI_PY + y, TI_PZ]) children();
module ti_pan_fond() for (f=[0:2]) ti_pan(f, -8) linear_extrude(height=8) translate([0, -20]) rrect(376, 290, 16);
module ti_pan_caisse() for (f=[0:2]) ti_pan(f) linear_extrude(height=2) rrect(344, 176, 40);
module ti_barre(a, b, w=9) hull() { translate(a) circle(w/2, $fn=16); translate(b) circle(w/2, $fn=16); }
module ti_pan_roues(m) for (f=[0:2]) ti_pan(f, 2) linear_extrude(height=8) for (s=[-1, 1]) { if (!m && f == 0) translate([-105, s*70]) rrect(52, 22, 5); if (m) { if (f > 0) translate([-105, s*70]) rrect(52, 22, 5); translate([105, s*70]) rrect(52, 22, 5); } }
module ti_pan_moteur() for (f=[0:2]) ti_pan(f, 2) linear_extrude(height=10) if (f == 1) translate([-128, 14]) rrect(36, 72, 6); else translate([-112, 0]) rrect(72, 38, 6);
module ti_pan_boite() for (f=[0:2]) ti_pan(f, 2) linear_extrude(height=10) if (f == 1) translate([-128, -38]) rrect(32, 26, 5); else translate([-52, 0]) rrect(40, 28, 6);
module ti_pan_arbres() for (f=[0:2]) ti_pan(f, 2) linear_extrude(height=5) { ti_barre([105, -56], [105, 56], 7); ti_barre([f == 1 ? -92 : -30, 0], [98, 0], 8);
    if (f == 1) ti_barre([-103, -56], [-103, 56], 7); if (f == 2) { ti_barre([-105, -56], [-105, -30], 7); ti_barre([-105, 56], [-105, 30], 7); ti_barre([-105, -34], [-105, 34], 7); ti_barre([-104, -34], [-20, -34], 8); } }
module ti_pan_ponts() for (f=[0:2]) ti_pan(f, 2) linear_extrude(height=11) { translate([105, 0]) circle(17, $fn=40); if (f == 1) translate([-103, 0]) circle(14, $fn=40); if (f == 2) translate([-105, -34]) circle(14, $fn=40); }
module ti_pan_organe() { ti_pan(1, 2) linear_extrude(height=13) translate([72, 0]) rrect(24, 32, 5); ti_pan(2, 2) linear_extrude(height=13) translate([-8, -14]) rrect(28, 66, 6); }
TI_PT = [["PROPULSION", "pont arrière seul"], ["4 ROUES MOTRICES", "à coupleur piloté"], ["TOUT-TERRAIN", "à boîte de transfert"]];
module ti_pan_textes() for (f=[0:2]) ti_pan(f, 0) { translate([0, -112]) ti_ecrit(TI_PT[f][0], 24, 2); translate([0, -143]) ti_ecrit(TI_PT[f][1], 21, 2); }
