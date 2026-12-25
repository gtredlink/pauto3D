// Vue « Portière et rétroviseur » : portière avant gauche ouverte en couches, rétroviseur ouvert en pièces.
// Repère véhicule : x vers l'avant, y vers la gauche (extérieur de la porte), z vers le haut, mm.
// Tôles, vitre, joints, film, garniture, rail et câbles : scad/portiere_formes.scad, produit par outils/portiere_formes.py.
include <common.scad>
include <portiere_formes.scad>

YD = 767;                       // face intérieure de la doublure (tôle de 767 à 768)
XR = -1180; XP = XR + 17;       // axe du rail, axe des poulies
TX = -1052; TZ = 610; YT = 797; // tambour de lève-vitre
ZH = 880; ZB = 346;             // poulies haute et basse
YH = 798.6; YB = 814.2;         // plan des gorges de poulies
CHZ = 828;                      // milieu du chariot (vitre fermée)

module xz(y) translate([0, y, 0]) rotate([90, 0, 0]) children();                                   // dessin (x, z), épaisseur vers l'intérieur
module yz(x) multmatrix([[0,0,1,x],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();                     // dessin (y, z), épaisseur vers l'avant
module axey(x, y, z) translate([x, y, z]) rotate([90, 0, 0]) children();                           // axe local z vers l'intérieur
module vis(r = 4.6, h = 3) difference() { union() { rcyl(r, h, 1, 28); cylinder(r = r * 1.45, h = .9, $fn = 32); } translate([0, 0, h - 1.6]) cylinder(r = r * .55, h = 2, $fn = 6); }
module capsule(a, b, r) hull() { translate(a) circle(r, $fn = 40); translate(b) circle(r, $fn = 40); }

// ---------------------------------------------------------------- lève-vitre à câble : rail, poulies, tambour, chariot
module lv_platines() {
  for (p = [[ZH, YH, 842], [ZB, YB, 386]]) let (y = p[1] - 7.7) {
    xz(y) linear_extrude(2.2) difference() {
      union() { hull() { translate([XP, p[0]]) circle(13, $fn = 48); translate([XR, p[2]]) rrect(40, 34, 8); } translate([XR, p[2]]) rrect(82, 26, 12); }
      for (s = [-1, 1]) translate([XR + s * 31, p[2]]) circle(4.3, $fn = 24);
    }
    for (s = [-1, 1]) difference() { xz(y - 2.2) translate([XR + s * 31, p[2], 0]) cylinder(r1 = 9, r2 = 7.5, h = y - 2.2 - 768.05, $fn = 36); xz(y) translate([XR + s * 31, p[2], -1]) cylinder(r = 3.2, h = 60, $fn = 20); }
  }
}
module lv_visserie() for (p = [[YH, 842], [YB, 386]], s = [-1, 1]) { xz(YD) translate([XR + s * 31, p[1], 0]) { cylinder(r = 8.5, h = 1, $fn = 32); hex(10, 4.6); }
  xz(p[0] - 6) translate([XR + s * 31, p[1], 0]) cylinder(r = 3, h = p[0] - 6 - 763, $fn = 20); }
module poulie(r = 17) rotate_extrude($fn = 72) polygon([[4.2,-5],[r+3,-5],[r+3,-3.6],[r-1.15,-1.2],[r-1.15,1.2],[r+3,3.6],[r+3,5],[r-3,5],[r-4,3],[8,3],[7,5],[4.2,5]]);
module lv_poulies() for (p = [[ZH, YH], [ZB, YB]]) axey(XP, p[1], p[0]) poulie();
module lv_axes() for (p = [[ZH, YH], [ZB, YB]]) axey(XP, p[1] + 7, p[0]) { cylinder(r = 7.5, h = 1.6, $fn = 36); cylinder(r = 4.1, h = 17, $fn = 28); }
module lv_tambour() axey(TX, YT, TZ) difference() {
  union() { rotate_extrude($fn = 96) polygon(concat([[8.2, 8], [8.2, -9], [26, -9], [26, -7.6]], [for (i = [0 : 6]) each let (z = -6.2 + i * 2.05) [[25.6, z - .55], [23.9, z], [25.6, z + .55]]], [[26, 7.6], [26, 8]])); }
  for (a = [0 : 60 : 300]) rotate(a) translate([16.5, 0, -10]) cylinder(r = 4.4, h = 5, $fn = 24);
}
module lv_boitier() {                                                                            // support de tambour vissé sur la doublure
  xz(784) linear_extrude(3) difference() { union() { translate([TX, TZ]) circle(37, $fn = 96); for (a = [90, 210, 330]) capsule([TX, TZ], [TX + 52 * cos(a), TZ + 52 * sin(a)], 11); } translate([TX, TZ]) circle(13, $fn = 48); for (a = [90, 210, 330]) translate([TX + 52 * cos(a), TZ + 52 * sin(a)]) circle(3.2, $fn = 20); }
  for (a = [90, 210, 330]) xz(782) translate([TX + 52 * cos(a), TZ + 52 * sin(a), 0]) difference() { cylinder(r = 8, h = 14 - .05 + (0), $fn = 36); translate([0, 0, -1]) cylinder(r = 3.2, h = 30, $fn = 20); }
  for (a = [60, 180, 270]) let (c = [TX + 33 * cos(a), TZ + 33 * sin(a)]) xz(812) translate([c[0], c[1], 0]) cylinder(r = 3.6, h = 29, $fn = 24);
  xz(812) linear_extrude(3) difference() { for (a = [60, 180, 270]) capsule([TX, TZ], [TX + 33 * cos(a), TZ + 33 * sin(a)], 5); translate([TX, TZ]) circle(4, $fn = 24); }
}
module lv_chariot() difference() {
  union() {
    xz(816) linear_extrude(8) translate([XR, CHZ]) rrect(58, 62, 7);
    for (s = [-1, 1]) { xz(816) linear_extrude(18) translate([XR + s * 23.2, CHZ]) rrect(8, 62, 3); }      // joues qui guident le rail
    xz(809) linear_extrude(12) translate([XR, CHZ]) rrect(11, 34, 3);                                     // tenon où s'accrochent les câbles
    xz(808.8) linear_extrude(3.2) hull() { translate([XR, CHZ + 24]) rrect(56, 10, 4); translate([XR, 908]) rrect(76, 18, 6); }
    xz(820.6) linear_extrude(4.4) translate([XR, 902]) rrect(70, 26, 6);
    xz(820.6) linear_extrude(13) translate([XR, 892]) rrect(66, 8, 3);
    for (x = [-22, 0, 22]) xz(820) linear_extrude(8) translate([XR + x, 874]) square([2, 34], center = true);
  }
  for (s = [-1, 1]) xz(830) translate([XR + s * 17, CHZ - 12, 0]) cylinder(r = 5, h = 20, $fn = 28);
}
module lv_serre() { for (s = [-1, 1]) axey(XR + s * 26, 822.8, 892) vis(3.6, 2.6); for (z = [CHZ - 10, CHZ + 10]) translate([XR, (YH + 802.6) / 2 + 1.5, z]) rotate([0, 0, 0]) cylinder(r = 2.6, h = 6, center = true, $fn = 20); }

// ---------------------------------------------------------------- moteur et réducteur à vis sans fin
module mlv_carter() {
  axey(TX, 765.5, TZ) { rcyl(37, 22, 3, 96); translate([0, 0, 21]) difference() { rcyl(29, 4, 1.4, 72); translate([0, 0, 2.6]) cylinder(r = 20, h = 3, $fn = 60); }
    for (a = [0 : 30 : 330]) rotate(a) translate([24.5, 0, 24.2]) cube([9, 1.6, 1.8], center = true);
    for (a = [30, 150, 270]) rotate(a) difference() { hull() { translate([43, 0, 0]) cylinder(r = 7, h = 9, $fn = 32); translate([28, 0, 0]) cylinder(r = 11, h = 9, $fn = 32); } translate([43, 0, -1]) cylinder(r = 3, h = 12, $fn = 20); } }
  hull() { translate([TX - 26, 746, TZ - 36]) rotate([0, 90, 0]) rcyl(12, 6, 2, 40); translate([TX + 30, 746, TZ - 36]) rotate([0, 90, 0]) cylinder(r = 15, h = 6, $fn = 48); }
  translate([TX + 33, 746, TZ - 36]) rbox([6, 37, 42], 3);
  translate([TX + 20, 742, TZ - 4]) rbox([46, 24, 32], 4);                                       // module de commande et sa prise
}
module mlv_moteur() translate([TX + 35, 746, TZ - 36]) rotate([0, 90, 0]) { intersection() { rcyl(20, 86, 3, 80); translate([0, 0, 50]) cube([60, 34, 200], center = true); } translate([0, 0, 85]) rcyl(8, 7, 2, 40); }
module mlv_axe() axey(TX, 789, TZ) { cylinder(r = 8, h = 24, $fn = 48); for (a = [0 : 30 : 330]) rotate(a) translate([8, 0, 0]) cylinder(r = 1, h = 22, $fn = 8); }
module mlv_vis() for (a = [30, 150, 270]) axey(TX + 43 * cos(a), 756.6, TZ + 43 * sin(a)) vis(3.8, 3);
module mlv_prise() { translate([TX + 47, 742, TZ - 1]) difference() { rbox([18, 18, 24], 2); translate([6, 0, 0]) cube([10, 13, 19], center = true); } for (z = [-6, -2, 2, 6]) translate([TX + 47, 742, TZ - 1 + z]) cube([12, 1.4, 1.4], center = true); }

// ---------------------------------------------------------------- serrure : fourche et cliquet derrière la têtière
XS = -1691.4; SY = 806; SZ = 690;           // plan de la têtière, branche de gâche retenue
FP = [SY + 3, SZ + 23]; CP = [SY + 2, SZ - 27];   // pivots de la fourche et du cliquet
module fente() hull() { translate([SY, SZ]) circle(8.2, $fn = 40); translate([740, SZ]) circle(9.5, $fn = 40); }
module ser_tetiere() difference() {
  yz(XS) linear_extrude(2) difference() { translate([SY - 1, SZ]) rrect(62, 98, 9); fente(); }
  for (p = [[SY + 20, SZ + 6], [SY - 18, SZ + 38], [SY - 18, SZ - 38]]) yz(XS - .01) translate([p[0], p[1], 0]) { cylinder(r1 = 6.4, r2 = 3.4, h = 2.1, $fn = 32); }
}
module ser_fourche() yz(XS + 2.1) linear_extrude(3.8) difference() {
  union() { translate(FP) circle(20.5, $fn = 90); hull() { translate(FP) circle(10, $fn = 40); translate([SY + 17, SZ - 5]) circle(4, $fn = 30); } hull() { translate([SY - 14, SZ + 14]) circle(5, $fn = 30); translate([SY - 13, SZ - 1]) circle(3.4, $fn = 30); translate(FP) circle(9, $fn = 30); } }
  hull() { translate([SY, SZ]) circle(4.5, $fn = 40); translate([SY + 1, SZ - 30]) circle(6.2, $fn = 40); }
  translate(FP) circle(4.2, $fn = 32);
  translate(FP) rotate(38) arc2d(12, 15, 0, 62);
}
module ser_cliquet() yz(XS + 2.1) linear_extrude(3.8) difference() {
  union() { hull() { translate(CP) circle(8.5, $fn = 48); translate([SY + 18, SZ - 14]) circle(3.4, $fn = 28); } hull() { translate(CP) circle(7, $fn = 40); translate([SY - 18, SZ - 33]) circle(4, $fn = 28); } }
  translate(CP) circle(3.9, $fn = 32);
}
module ser_axes() for (p = [FP, CP]) yz(XS + 2) translate([p[0], p[1], 0]) { cylinder(r = 3.8, h = 11, $fn = 32); }
module ser_ressorts() for (p = [FP, CP]) yz(XS + 10.6) translate([p[0], p[1], 0]) { ressort(6.6, .7, 2.2, 5, 24, 6); }
module ser_boitier() {
  difference() {
    yz(XS + 2) linear_extrude(26) difference() { translate([SY - 1, SZ]) rrect(60, 96, 9); }
    difference() { yz(XS + 1.9) linear_extrude(9.8) translate([SY - 1, SZ]) rrect(55, 91, 7); }
    yz(XS + 1) linear_extrude(18) fente();
  }
  translate([XS + 34, SY - 3, SZ - 74]) rbox([58, 46, 62], 7);                                    // module de verrouillage : moteur et engrenages
  translate([XS + 40, SY - 3, SZ - 42]) rbox([44, 40, 26], 5);
  yz(XS + 62.5) linear_extrude(2.4) difference() { translate([SY - 3, SZ - 74]) rrect(36, 50, 5); translate([SY - 3, SZ - 74]) rrect(28, 42, 4); }
  for (z = [-92, -80, -68, -56]) translate([XS + 34, SY - 26.4, SZ + z]) rbox([44, 1.6, 2], .6);
}
module ser_prise() translate([XS + 40, SY - 2, SZ - 112]) difference() { rbox([34, 24, 24], 3); translate([0, 0, -8]) cube([28, 18, 14], center = true); }
module ser_leviers() {
  yz(XS + 28.2) linear_extrude(2.4) difference() { union() { capsule([SY + 14, SZ + 34], [SY + 14, SZ - 6], 6); capsule([SY + 14, SZ - 6], [SY - 14, SZ - 18], 6); } translate([SY + 14, SZ - 6]) circle(3, $fn = 24); translate([SY + 14, SZ + 34]) circle(2.6, $fn = 24); }
  yz(XS + 27) translate([SY + 14, SZ - 6, 0]) cylinder(r = 5, h = 6, $fn = 6);
}
module ser_vis() for (p = [[SY + 20, SZ + 6], [SY - 18, SZ + 38], [SY - 18, SZ - 38]]) yz(XS + .2) translate([p[0], p[1], 0]) difference() { union() { cylinder(r1 = 6.2, r2 = 3, h = 1.9, $fn = 32); } translate([0, 0, -.1]) cylinder(r = 2.6, h = 1.2, $fn = 6); }
module ser_cable() pipe([[XS + 26, SY - 14, SZ - 18], [XS + 60, 789, SZ - 6], [-1590, 784, SZ + 40], [-1500, 782, SZ + 78], [-1420, 779, SZ + 98], [-1360, 768, SZ + 102], [-1310, 752, SZ + 101], [-1290, 744, SZ + 101], [-1190, 742, SZ + 107], [-1086, 742.5, SZ + 114]], 2.6, 14);
module ser_embouts() { rod([-1086, 742.5, SZ + 114], [-1064, 742.5, SZ + 116], 4.4); rod([XS + 26, SY - 14, SZ - 18], [XS + 42, 791, SZ - 13], 4.2); }

// gâche : étrier serti dans sa plaque, sur le pied milieu
XG = -1764;
module gache_plaque() yz(XG) linear_extrude(4) difference() { translate([792, SZ]) rrect(62, 66, 9); for (s = [-1, 1]) translate([792, SZ + s * 22]) circle(4.4, $fn = 30); }
module gache_etrier() { pipe([[XG + 4.2, SY, SZ], [XS + 6.4, SY, SZ], [XS + 10.4, SY - 4, SZ], [XS + 10.4, 782, SZ], [XS + 6.4, 778, SZ], [XG + 4.2, 778, SZ]], 4.1, 28); for (y = [778, SY]) yz(XG + 4) translate([y, SZ, 0]) cylinder(r1 = 7, r2 = 4.4, h = 3, $fn = 32); }
module gache_vis() for (s = [-1, 1]) yz(XG + 4) translate([792, SZ + s * 22, 0]) vis(6, 3.4);

// ---------------------------------------------------------------- charnières et tirant
function xf(z) = z < 400 ? -637 + (z - 262) * 12 / 138 : z < 560 ? -625 : -625 - (z - 560) / 10;
module charn_porte(z) let (x = xf(z)) {
  yz(x - 33.5) linear_extrude(3.6) difference() { translate([806, z]) rrect(60, 62, 8); for (s = [-1, 1]) translate([792, z + s * 18]) circle(4.4, $fn = 24); }
  translate([0, 0, z - 24]) linear_extrude(48) { hull() { translate([x - 33, 832]) circle(1.8, $fn = 16); translate([x - 14, 820]) circle(1.8, $fn = 16); } }
  for (s = [-1, 1]) translate([x - 14, 815, z + s * 16.5]) difference() { cylinder(r = 6.6, h = 15, center = true, $fn = 40); cylinder(r = 3.9, h = 20, center = true, $fn = 28); }
}
module charn_pied(z) let (x = xf(z)) {
  yz(x + 18) linear_extrude(3.6) difference() { translate([800, z]) rrect(66, 58, 8); for (s = [-1, 1]) translate([786, z + s * 16]) circle(4.4, $fn = 24); }
  translate([0, 0, z - 8]) linear_extrude(16) hull() { translate([x + 19, 806]) circle(1.8, $fn = 16); translate([x - 13, 810.4]) circle(1.8, $fn = 16); }
  translate([x - 14, 815, z]) difference() { cylinder(r = 6.6, h = 17, center = true, $fn = 40); cylinder(r = 3.9, h = 20, center = true, $fn = 28); }
}
CHZ1 = 375; CHZ2 = 712; TIZ = 560;
module charnieres() for (z = [CHZ1, CHZ2]) { charn_porte(z); charn_pied(z); }
module charn_axes() for (z = [CHZ1, CHZ2]) translate([xf(z) - 14, 815, z - 27]) { cylinder(r = 3.8, h = 54, $fn = 28); translate([0, 0, 52]) rcyl(6, 3.4, 1.4, 32); }
module charn_vis() { for (z = [CHZ1, CHZ2], s = [-1, 1]) { yz(xf(z) - 32) translate([792, z + s * 18, 0]) vis(5.4, 5); mirror([1, 0, 0]) yz(-(xf(z) + 18)) translate([786, z + s * 16, 0]) vis(5.4, 5); } }
module tirant_bras() difference() { union() {
    xz(802.4) linear_extrude(4.8) offset(r = 2.5) offset(delta = -2.5) polygon(concat([[-606, TIZ - 7], [-606, TIZ + 7]], [for (i = [0 : 30]) let (x = -625 - i * 4.8) [x, TIZ + 7.4 + 1.5 * cos(i * 48)]], [for (i = [30 : -1 : 0]) let (x = -625 - i * 4.8) [x, TIZ - 7.4 - 1.5 * cos(i * 48)]]));
    translate([-606, 800, TIZ]) rbox_v([10, 12, 15], 4); }
  translate([-606, 800, TIZ - 20]) cylinder(r = 3, h = 40, $fn = 24); }
module tirant_butee() translate([-772, 800, TIZ]) rotate([0, 90, 0]) rcyl(13, 12, 4, 44);
module tirant_boite() difference() { union() { translate([-685, 800, TIZ]) rbox([31, 36, 46], 5); yz(-670) linear_extrude(2.3) translate([800, TIZ]) rrect(44, 66, 9); } translate([-680, 800, TIZ]) cube([60, 5.6, 19], center = true); }
module tirant_patte() { yz(-607) linear_extrude(3) translate([800, TIZ]) rrect(34, 58, 7); for (s = [-1, 1]) translate([-606, 800, TIZ + s * 9.4]) rbox_v([15, 15, 2.6], 5); translate([-606, 800, TIZ - 13]) cylinder(r = 2.9, h = 26, $fn = 24); }

// ---------------------------------------------------------------- poignée extérieure et barillet
module poi_pieds() { for (p = [[-1476, 22], [-1630, 26]]) translate([p[0], 885, 822]) rbox([p[1], 34, 14.2], 4); }
module poi_support() {
  xz(873) linear_extrude(9) difference() { union() { capsule([-1666, 822], [-1462, 822], 19); translate([-1672, 822]) circle(23, $fn = 60); } translate([-1672, 822]) circle(14.4, $fn = 48); capsule([-1500, 822], [-1604, 822], 10); for (x = [-1476, -1630]) translate([x, 822]) rrect(31, 15, 3); }
  xz(873) linear_extrude(3) capsule([-1500, 822], [-1604, 822], 11);
  for (x = [-1520, -1552, -1584]) xz(873) linear_extrude(9) translate([x, 822]) square([2, 24], center = true);
  for (x = [-1455, -1500, -1604]) xz(878.6) translate([x, 822 + (x == -1455 ? 0 : 14.5), 0]) cylinder(r = 3.4, h = 6, $fn = 20);
}
module poi_levier() { translate([-1630, 862, 806]) rbox([20, 10, 26], 3); rod([-1645, 862, 800], [-1602, 862, 800], 3.2); }
module poi_ressort() translate([-1624, 862, 800]) rotate([0, 90, 0]) ressort(5.8, .8, 6, 20, 24, 6);
module poi_tringle() pipe([[-1636, 862, 798], [-1652, 862, 798], [-1660, 858, 790], [-1661, 824, 745], [XS + 30, SY + 14, SZ + 40], [XS + 30, SY + 14, SZ + 32]], 1.9, 14);
module bar_corps() axey(-1672, 893, 822) { translate([0, 0, 6]) rcyl(13.4, 30, 1.2, 60); translate([0, 12, 34]) rbox([8, 12, 10], 2); }
module bar_rotor() axey(-1672, 895.4, 822) { difference() { rcyl(11.8, 12, 1.6, 64); translate([0, 0, -.1]) linear_extrude(3) rrect(2.6, 10.5, 1); } translate([0, 0, 38]) cylinder(r = 6, h = 9, $fn = 36); }
module bar_came() { axey(-1672, 849, 822) linear_extrude(2.6) difference() { hull() { circle(8.4, $fn = 40); translate([0, -24]) circle(5, $fn = 30); } translate([0, -24]) circle(2, $fn = 20); } }

// ---------------------------------------------------------------- garniture : poignée intérieure, agrafes
module gar_cuvette() xz(735.6) translate([-1010, 806, 0]) linear_extrude(9) difference() { rrect(128, 44, 20); rrect(121, 37, 17); }
module gar_poignee() { hull() for (p = [[-1058, 727, 7], [-1036, 723.5, 9.5], [-1000, 723.5, 11], [-972, 728, 9]]) translate([p[0], p[1], 806]) rotate([90, 0, 0]) rcyl(p[2], 5, 2, 36); translate([-966, 732, 806]) cylinder(r = 5.4, h = 28, center = true, $fn = 32); }
module gar_axe() { translate([-966, 732, 806]) cylinder(r = 2, h = 39, center = true, $fn = 20); for (s = [-1, 1]) translate([-966, 734, 806 + s * 16.4]) rbox([10, 13, 4], 1.4); }
AG = [[-1662, 380], [-1662, 560], [-1662, 720], [-697, 400], [-697, 560], [-710, 700], [-1610, 333], [-1190, 333], [-760, 333]];
module gar_agrafes() for (p = AG) axey(p[0], 766.9, p[1]) { rcyl(6.4, 3, 1, 28); cylinder(r = 3.4, h = 37, $fn = 24); }

// ---------------------------------------------------------------- rétroviseur ouvert : carcasse, moteur de réglage, platine de glace
RY = 990; RZ = 1030;
module car2d() offset(r = 14) offset(delta = -14) polygon([[884, 986], [1060, 984], [1088, 1008], [1088, 1056], [1062, 1072], [900, 1074], [880, 1058]]);
module ret_carcasse() {
  yz(-797) linear_extrude(2.4) difference() { car2d(); translate([RY, RZ]) circle(25, $fn = 72); translate([906, RZ]) rrect(24, 48, 8); translate([1058, RZ]) rrect(26, 40, 9); for (s = [-1, 1]) translate([RY - s * 44, RZ + s * 14]) rrect(16, 24, 6); }
  yz(-797) linear_extrude(16) difference() { car2d(); offset(delta = -2) car2d(); }
  yz(-797) linear_extrude(15) difference() { translate([RY, RZ]) circle(36, $fn = 72); translate([RY, RZ]) circle(33.6, $fn = 72); }
  for (a = [30, 150, 270]) yz(-803) translate([RY + 30 * cos(a), RZ + 30 * sin(a), 0]) cylinder(r = 3.6, h = 7, $fn = 24);
  for (y = [930, 1000, 1036]) hull() { translate([-790, y, 1070]) rbox([5, 9, 4], 1); translate([-790, y, 1083]) sphere(2, $fn = 20); }   // pattes de clipsage de la coque
  for (y = [930, 1036]) yz(-797) linear_extrude(12) translate([y, RZ]) square([2, 76], center = true);
}
module mre_corps() {
  yz(-816) translate([RY, RZ, 0]) { rcyl(33, 12.8, 3, 80); translate([0, 0, 10]) rcyl(23.6, 24, 3, 72); }
  for (a = [30, 150, 270]) yz(-812) translate([RY + 30 * cos(a), RZ + 30 * sin(a), 0]) { cylinder(r = 6, h = 8.8, $fn = 28); }
  translate([-784, RY - 2, RZ - 12]) rbox([22, 26, 14], 2);
}
module mre_rotule() yz(-823) translate([RY, RZ, 0]) { translate([0, 0, 4.4]) sphere(6, $fn = 40); cylinder(r1 = 6, r2 = 11, h = 8, $fn = 48); }
module mre_poussoirs() for (p = [[RY, RZ + 23], [RY - 23, RZ]]) yz(-821) translate([p[0], p[1], 0]) { cylinder(r = 3.4, h = 8, $fn = 28); sphere(3.6, $fn = 28); translate([0, 0, 3]) cylinder(r = 5.6, h = 3, $fn = 32); }
module mre_vis() for (a = [30, 150, 270]) yz(-814.6) translate([RY + 30 * cos(a), RZ + 30 * sin(a), 0]) mirror([0, 0, 0]) cylinder(r = 4.2, h = 2.6, $fn = 28);
module gla2d(d = 0) offset(delta = -d) offset(r = 13) offset(delta = -13) polygon([[909, 1000], [925, 989], [1000, 992], [1058, 1001], [1078, 1018], [1078, 1048], [1060, 1065], [1000, 1073], [926, 1075], [909, 1062]]);
module gla_platine() { yz(-826) linear_extrude(1.8) gla2d(2); yz(-824.2) linear_extrude(3.4) difference() { translate([RY, RZ]) circle(36, $fn = 80); translate([RY, RZ]) circle(33.8, $fn = 80); } yz(-824.2) linear_extrude(2) { for (a = [15 : 30 : 345]) translate([RY, RZ]) rotate(a) translate([48, 0]) square([22, 1.6], center = true); } }
module gla_cosses() for (s = [-1, 1]) translate([-822, 936, RZ + s * 9]) rbox([4.6, 12, 6], .8);

// ---------------------------------------------------------------- contexte : pieds de caisse au droit de la porte
module ctx_pieds() {
  yz(-598.3) linear_extrude(2) translate([790, 545]) rrect(96, 470, 16);
  yz(XG - 2.05) linear_extrude(2) translate([788, 640]) rrect(100, 330, 16);
}
