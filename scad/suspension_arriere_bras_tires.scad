// Thème SUSPENSION ARRIÈRE À BRAS TIRÉS ET BARRES DE TORSION — train à tube transversal, côté gauche éclaté, côté droit monté.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au sol, à l'aplomb du
// centre de l'essieu AVANT. Axe de roue arrière à X = REAR_X, Z = WR ; bride de moyeu à Y = HUB_Y.
// Les formes (bt_m_…) sont écrites par outils/suspension_bt_formes.py ; moyeu et fusée viennent de la vue
// Suspension arrière à traverse déformable (sa_m_…). La barre du bras gauche passe derrière le tube et s'ancre à droite ;
// celle du bras droit passe devant et s'ancre à gauche.
include <common.scad>
include <suspension_arriere_formes.scad>
include <suspension_arriere_bras_tires_formes.scad>

module bt_g() translate([REAR_X, 0, WR]) children();                       // côté gauche, posé dans la voiture
module bt_d() translate([REAR_X, 0, WR]) mirror([0,1,0]) children();        // côté droit
module bt_barre_d() bt_d() translate([132, 0, 0]) children();               // barre du bras droit : devant le tube

// ---------------------------------------------------------------- maquettes de lecture (origine : centre de la maquette)
BT_AZ = atan2(0.74, 0.66); BT_EL = atan2(0.42, norm([0.66, 0.74]));          // direction de la caméra du thème
module bt_face() rotate([0, 0, BT_AZ + 90]) rotate([90 - BT_EL, 0, 0]) children();      // X à droite de l'écran, Y en haut, Z vers la caméra
module bt_txt(t, s=36) linear_extrude(height=5) text(t, size=s, font="DejaVu Sans:style=Bold", halign="center");

// Maquette 1 : la barre et son bras, deux positions. Barre d'axe Y, ancrée en -Y, bras vers l'arrière en +Y.
BT_L = 340; BT_R = 42; BT_A = [55, -20];                                     // longueur, rayon, angle du bras sous l'horizontale
module bt_y() rotate([-90, 0, 0]) children();                                // z local = Y, y local = bas
module bt_p1_barre() translate([0, -BT_L/2, 0]) bt_y() cylinder(r=BT_R, h=BT_L, $fn=64);
module bt_p1_traits(n) translate([0, -BT_L/2 + 34, 0]) bt_y()                 // traits peints : droits au repos, en hélice une fois la barre tordue
    linear_extrude(height=BT_L-36, twist=-(BT_A[0]-BT_A[n]), slices=36) for (i=[0:4]) rotate(i*72 + 12) translate([BT_R-1, 0]) square([5, 13], center=true);
module bt_p1_ancrage() translate([0, -BT_L/2 - 20, 0]) difference() {
    bt_y() translate([0, 0, -20]) linear_extrude(height=74) rrect(170, 170, 16);
    bt_y() translate([0, 0, 20]) cylinder(r=BT_R+4.5, h=60, $fn=64);
}
module bt_p1_bras(n) translate([0, BT_L/2 - 4, 0]) bt_y() rotate(-BT_A[n]) difference() {
    linear_extrude(height=46) hull() { circle(r=72, $fn=64); translate([-290, 0]) circle(r=34, $fn=48); }
    translate([0, 0, 38]) cylinder(r=BT_R+6, h=20, $fn=64);
    translate([0, 0, 30]) linear_extrude(height=30) hull() { translate([-105, 0]) circle(r=22, $fn=32); translate([-225, 0]) circle(r=14, $fn=32); }
}
module bt_p1_roue(n) translate([0, BT_L/2 - 4, 0]) bt_y() rotate(-BT_A[n]) translate([-290, 0, 0]) {
    translate([0, 0, 45]) cylinder(r=20, h=36, $fn=40);
    translate([0, 0, 62]) rotate_extrude($fn=64) translate([74, 0]) offset(r=9, $fn=12) translate([9, 9]) square([22, 34]);
    translate([0, 0, 74]) cylinder(r=78, h=8, $fn=80);
}
module bt_fleche2d(L) polygon([[-9,0],[9,0],[9,L-34],[24,L-34],[0,L],[-24,L-34],[-9,L-34]]);
module bt_p1_fleche() translate([-272, BT_L/2 + 100, -150]) bt_face() linear_extrude(height=10) bt_fleche2d(110);     // le sol pousse la roue vers le haut
module bt_p1_titre(n) bt_face() translate([10, 285, 0]) { bt_txt(["1  BRAS LIBRE", "2  VOITURE POSÉE"][n], 40); translate([0, -50, 0]) bt_txt(["BARRE DÉTENDUE", "BARRE TORDUE"][n], 34); }

// Maquette 2 : coupe d'un côté vue de l'avant, centre de la voiture à gauche, roue à droite ; n = 0 sain, 1 usé (angle exagéré)
BT_INC = 9;
module bt_u(n) bt_face() translate([-30, 0, 0]) rotate(n * BT_INC) translate([30, 0, 0]) children();                   // partie qui bascule avec le bras
module bt_u_tube() bt_face() linear_extrude(height=30) for (s=[-1,1]) translate([-190, s*27-6]) square([120, 12]);
module bt_u_axe() bt_face() translate([0, 0, 1]) linear_extrude(height=28) translate([-150, -20]) square([222, 40]);
module bt_u_bras(n) bt_u(n) linear_extrude(height=30) { for (s=[-1,1]) translate([-58, s*47-13]) square([128, 26]); translate([84, -60]) square([22, 120]); translate([68, -60]) square([20, 26]); translate([68, 34]) square([20, 26]); }
module bt_u_rouleaux(n) bt_face() linear_extrude(height=34) for (x=[-44, -26, 40, 58], s=[-1,1]) if (n == 0) translate([x, s*27]) circle(r=6.6, $fn=32); else translate([x, s*24.5]) circle(r=[3.8, 4.4][s > 0 ? 0 : 1], $fn=20);
module bt_u_roue(n) bt_u(n) difference() {
    linear_extrude(height=30) translate([152, 0]) rrect(84, 330, 20);
    if (n == 1) translate([0, 0, -1]) linear_extrude(height=40) polygon([[100,-120],[118,-138],[150,-160],[168,-172],[100,-172]]);
}
module bt_u_usure() bt_u(1) linear_extrude(height=33) polygon([[109.6,-126],[118,-134.4],[150,-156.4],[158,-161.6],[153,-150],[121,-128],[110,-117]]);
module bt_u_fleche() bt_face() translate([92, -196, 0]) rotate(-32) linear_extrude(height=10) bt_fleche2d(66);
module bt_u_repere() bt_face() translate([0, 0, 36]) linear_extrude(height=4) for (i=[0:8]) translate([150, -190 + i*42]) square([5, 24]);     // verticale
module bt_u_titre(n) bt_face() translate([0, 272, 0]) { bt_txt(["ROULEMENT SAIN", "ROULEMENT USÉ"][n], 33); translate([0, -46, 0]) bt_txt(["ROUE DROITE", "ROUE PENCHÉE"][n], 32); }
module bt_u_texte() bt_face() translate([-60, -232, 0]) { bt_txt("PNEU USÉ", 32); translate([0, -44, 0]) bt_txt("À L'INTÉRIEUR", 32); }
