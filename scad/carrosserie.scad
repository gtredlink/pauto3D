// Carrosserie extérieure — la voiture entière et ses éléments déposables.
// Panneaux, vitrages, chaîne de choc et rétroviseurs : découpés ou construits sur la surface de la berline par
//   python3 outils/carrosserie_panneaux.py   ->  carrosserie_panneaux.scad
// Repère : axe avant à x = 0, x négatif vers l'arrière, z vers le haut, mm. Autres vues : carrosserie_portiere, carrosserie_ouvrants, habitacle.
include <common.scad>
include <vehicule_carrosserie.scad>
include <carrosserie_panneaux.scad>
include <vehicule_equipement.scad>

// ---- face avant : cadre porteur du radiateur, des projecteurs et de la serrure de capot
fa_x = 596; fa_prof = 30; fa_ep = 2.5;                    // plan arrière, profondeur du profil en U, épaisseur du plastique
module fa_contour() {
  difference() {
    union() {
      translate([0, 742]) rrect(1250, 58, 14);              // traverse haute
      translate([0, 252]) rrect(1130, 54, 14);              // traverse basse
      for (s = [-1, 1]) {
        translate([s * 541, 495]) rrect(74, 520, 14);       // montants
        translate([s * 487, 505]) rrect(64, 84, 6);         // pattes de fixation aux longerons
        translate([s * 590, 672]) rrect(70, 26, 8);         // appui de projecteur
      }
      translate([0, 495]) rrect(38, 500, 8);                // montant de serrure
    }
    for (y = [-560, -480, 480, 560]) translate([y, 742]) circle(d = 11, $fn = 24);
    for (y = [-400 : 100 : 400]) if (y != 0) translate([y, 742]) rrect(58, 22, 9);
    for (y = [-430 : 86 : 430]) if (abs(y) > 20) translate([y, 252]) rrect(48, 18, 8);
    for (s = [-1, 1], z = [330, 400, 610]) translate([s * 541, z]) rrect(34, 44, 10);
  }
}
module fa_nervures() {
  for (y = [-450 : 100 : 450]) translate([y, 742]) square([2, 56], center = true);
  for (y = [-473 : 86 : 473]) translate([y, 252]) square([2, 52], center = true);
  for (s = [-1, 1]) for (z = [295, 365, 440, 560, 655]) translate([s * 541, z]) square([72, 2], center = true);
}
module face_avant() multmatrix([[0, 0, 1, fa_x], [1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 0, 1]]) {
  linear_extrude(fa_ep) fa_contour();
  linear_extrude(fa_prof) difference() { fa_contour(); offset(delta = -fa_ep) fa_contour(); }
  linear_extrude(fa_prof - 6) intersection() { fa_contour(); fa_nervures(); }
}
module face_avant_serrure() translate([fa_x + fa_prof, 0, 716]) {
  translate([2, 0, 0]) rotate([90, 0, 90]) linear_extrude(3, center = true) rrect(62, 74, 8);
  translate([10, 0, 4]) rotate([90, 0, 90]) linear_extrude(14, center = true) difference() { rrect(44, 52, 6); translate([0, 20]) rrect(13, 40, 5); }
  for (s = [-1, 1]) translate([3, s * 25, -28]) rotate([0, 90, 0]) hex(9, 5);
  translate([12, 0, 12]) rotate([90, 0, 0]) rcyl(4, 30, 1);
}
// ---- brancards (contexte) : la chaîne de choc s'y visse
module longerons() for (s = [-1, 1]) {
  translate([70, s * 420, 505]) rbox([1156, 70, 76], 6);
  translate([-3240, s * 420, 505]) rbox([580, 66, 72], 6);
}
