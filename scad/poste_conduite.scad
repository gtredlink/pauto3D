// Vue « Poste de conduite » : volant, airbag, contacteur tournant, commodos, combiné, écran, climatisation, démarrage, pédalier.
// Repère : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au plancher, dans l'axe du véhicule. mm.
// Formes galbées et repères des façades (pf_R_*) : scad/poste_conduite_formes.scad, produit par outils/poste_conduite_formes.py.
// Ici : marquages (textes, graduations, symboles), extrudés à partir de dessins plans dans le repère de chaque façade.
include <common.scad>
include <poste_conduite_formes.scad>

// Une façade regarde le conducteur (X négatif), droit devant ou légèrement vers le plafond, jamais vers le sol.
module face(R) {
  assert(R[2][2] >= 0, "façade tournée vers le sol"); assert(R[0][2] < 0, "façade tournée vers l'avant du véhicule");
  multmatrix(R) children();
}
module trace(R, w0, w1) face(R) translate([0, 0, w0]) linear_extrude(w1 - w0) children();
module mot(t, h, x = 0, y = 0, a = "center", gras = true) translate([x, y]) text(t, size = h, halign = a, valign = "center", font = gras ? "Liberation Sans:style=Bold" : "Liberation Sans", $fn = 16);
module rond(r, e) difference() { circle(r, $fn = 40); circle(r - e, $fn = 40); }
module fleche(s = 1) scale(s) polygon([[-5, 0], [0, 4.5], [0, 2], [5, 2], [5, -2], [0, -2], [0, -4.5]]);
module pastille(l, h, r) offset(r, $fn = 24) square([l - 2*r, h - 2*r], center = true);
module phare(s = 1) scale(s) { difference() { intersection() { scale([1.2, 1]) circle(4, $fn = 28); translate([-1, -5]) square([8, 10]); } intersection() { scale([1.2, 1]) circle(3, $fn = 28); translate([-.1, -5]) square([8, 10]); } } for (y = [-3, 0, 3]) translate([-6.4, y - .45]) square([4.4, .9]); }
module balai(s = 1) scale(s) { difference() { circle(7, $fn = 40); circle(6.1, $fn = 40); translate([-8, -10.5]) square([16, 12]); } rotate(28) translate([-.5, -2]) square([1, 8]); }
module goutte(s = 1) scale(s) { circle(2, $fn = 20); polygon([[-1.8, .8], [0, 4.6], [1.8, .8]]); }

// ---------------------------------------------------------------- volant : symboles des touches, mention du coussin
module pc_airbag_mot() trace(pf_R_volant, -13.5, -8.2) mot("AIRBAG", 5.6, 0, -29);
module pc_touches_signes() {
  trace(pf_R_touche_d, 1.9, 2.5) { mot("+", 8, 0, 13.2); mot("–", 8, 0, -13.6); translate([-17, 0]) fleche(.62); translate([17, 0]) rotate(180) fleche(.62); }
  trace(pf_R_touche_g, 1.9, 2.5) { mot("SET +", 4.4, 0, 13.5); mot("SET –", 4.4, 0, -13.5); translate([-17, 0]) { rond(3.4, .8); rotate(40) translate([-.4, 0]) square([.8, 3]); } mot("0", 6, 17, 0); }
  trace(pf_R_touche_d, 1.3, 2.1) mot("OK", 5, 0, 0);
  trace(pf_R_touche_g, 1.3, 2.1) mot("RES", 4.2, 0, 0);
}
// ---------------------------------------------------------------- commodos
module pc_com_signes_g() trace(pf_R_volant, -102.6, -101.5) { translate([-140, 5]) scale([-1, 1]) phare(1.05); translate([-160, 5]) scale([-1, 1]) phare(1.05); }
module pc_com_signes_d() trace(pf_R_volant, -102.6, -101.5) { translate([141, 2]) balai(.95); translate([161, 4]) goutte(1.2); }
// ---------------------------------------------------------------- combiné
VIT = [for (i = [0:11]) i*20];
module graduations(x, n, sous) translate([x, 0]) for (i = [0:n*sous]) rotate(225 - 270*i/(n*sous)) translate([i % sous == 0 ? 39 : 42, i % sous == 0 ? -.75 : -.35]) square([i % sous == 0 ? 7.6 : 4.6, i % sous == 0 ? 1.5 : .7]);
module chiffres(x, v, h) for (i = [0:len(v)-1]) let (a = 225 - 270*i/(len(v)-1)) mot(str(v[i]), h, x + 32.5*cos(a), 32.5*sin(a));
module pc_cb_blanc() {
  trace(pf_R_combine, -2.2, -1.5) { graduations(-98, 7, 5); chiffres(-98, [0:7], 6.6); graduations(98, 11, 2); chiffres(98, VIT, 5); mot("tr/min x1000", 3.2, -98, -23, gras = false); mot("km/h", 4, 98, -23, gras = false); }
  trace(pf_R_combine, -1.3, -.7) { mot("12:30", 8, 0, 27); mot("21 °C", 6, 0, 14, gras = false); mot("48 210 km", 6, 0, -34, gras = false); translate([-30, 4]) square([60, .6]); translate([-30, -25]) square([60, .6]); }
}
module pc_cb_rouge() { trace(pf_R_combine, -2.2, -1.4) translate([-98, 0]) difference() { circle(46.6, $fn = 90); circle(44, $fn = 90); rotate(-6) translate([-60, 0]) square([120, 60]); rotate(-45) translate([-60, -60]) square([120, 60]); translate([-60, -60]) square([60, 120]); }
  trace(pf_R_combine, -1.3, -.6) translate([-18, -10]) { difference() { square([14, 9], center = true); square([12, 7], center = true); } mot("- +", 5); for (x = [-4, 4]) translate([x, 5.4]) square([3, 1.8], center = true); } }
module pc_cb_vert() trace(pf_R_combine, -1.3, -.6) { translate([-30, 27]) fleche(1.1); translate([30, 27]) rotate(180) fleche(1.1); }
// combiné d'un électrique ou d'un hybride : cadran de puissance (0 à 100 %), zone de récupération sous le zéro, témoin READY
module pc_cb_centre() trace(pf_R_combine, -1.3, -.7) { mot("12:30", 8, 0, 27); mot("21 °C", 6, 0, 14, gras = false); mot("48 210 km", 6, 0, -34, gras = false); translate([-30, 4]) square([60, .6]); translate([-30, -25]) square([60, .6]); }
module pc_cb_blanc_ve() {
  trace(pf_R_combine, -2.2, -1.5) { graduations(-98, 5, 4); chiffres(-98, [0:20:100], 6); graduations(98, 11, 2); chiffres(98, VIT, 5); mot("% puissance", 3.6, -98, -23, gras = false); mot("km/h", 4, 98, -23, gras = false); }
  pc_cb_centre();
}
module pc_cb_vert_ve() { trace(pf_R_combine, -2.2, -1.4) translate([-98, 0]) for (a = [230:3:275]) rotate(a) translate([42, -1.15]) square([4.6, 2.3]);
  trace(pf_R_combine, -1.3, -.6) mot("READY", 4.6, 0, -20.4); }
module pc_cb_rouge_ve() trace(pf_R_combine, -1.3, -.6) translate([-18, -10]) { difference() { square([14, 9], center = true); square([12, 7], center = true); } mot("- +", 5); for (x = [-4, 4]) translate([x, 5.4]) square([3, 1.8], center = true); }
module pc_cb_ambre() trace(pf_R_combine, -1.3, -.6) { translate([4, -10]) { rond(6, 1); mot("!", 7); } translate([22, -10]) { rond(6, 1); mot("ABS", 3.4); } }
// ---------------------------------------------------------------- écran central
module pc_ec_carte() trace(pf_R_ecran, -.2, .3) translate([-36, 2]) pastille(154, 112, 6);
module pc_ec_tuiles() trace(pf_R_ecran, -.2, .3) { translate([84, 31]) pastille(72, 54, 6); translate([84, -27]) pastille(72, 54, 6); }
module pc_ec_routes() trace(pf_R_ecran, .1, .5) intersection() { translate([-36, 2]) pastille(150, 108, 5); union() { for (p = [[-90, -20, 14, 4], [-60, 30, -22, 4], [-20, -30, 68, 4], [10, 20, 8, 3], [-70, 0, 80, 3], [-34, 10, 38, 3]]) translate([p[0], p[1]]) rotate(p[2]) square([240, p[3]], center = true); } }
module pc_ec_trajet() { P = [[-86, -50], [-74, -14], [-46, -8], [-24, 24], [8, 30], [22, 50]]; trace(pf_R_ecran, .3, .8) for (i = [0:4]) hull() { translate(P[i]) circle(2.6, $fn = 20); translate(P[i+1]) circle(2.6, $fn = 20); } }
module pc_ec_blanc() trace(pf_R_ecran, .1, .9) { mot("12:30", 6.5, 118, 67, "right"); mot("Navigation", 6.5, -110, 67, "left"); mot("Radio", 7, 84, 44, gras = false); mot("98.4", 13, 84, 25); mot("Téléphone", 6.4, 84, -10, gras = false); translate([84, -34]) { rond(11, 1.6); rotate(45) { translate([-1.6, -5]) square([3.2, 10]); translate([-1.6, -5.6]) square([6, 3]); translate([-1.6, 2.6]) square([6, 3]); } } translate([-46, -8]) polygon([[-7, -8], [0, 9], [7, -8], [0, -4]]); }
module pc_ec_repere() trace(pf_R_ecran, .1, .9) for (i = [0:3]) translate([-94 + i*39, -66.5]) if (i == 0) circle(4, $fn = 24); else rond(4, 1);
// ---------------------------------------------------------------- façade de climatisation
module pc_cl_blanc() { trace(pf_R_clim, 7, 7.9) { mot("A/C", 5, -45, -1); mot("AUTO", 4, 45, -1); mot("OFF", 4.6, -44, -26); mot("MAX", 4.2, 44, -26); translate([-24, -1]) balai(.8); translate([24, -1]) { difference() { pastille(13, 9, 1.5); pastille(11, 7, .8); } for (x = [-3, 0, 3]) translate([x - .4, -2.4]) square([.8, 4.8]); }
    translate([-22, -26]) for (a = [0:3]) rotate(a*90) translate([2.6, 0]) scale([1, .6]) circle(2.6, $fn = 20); translate([0, -26]) { difference() { rond(4.6, 1.2); translate([0, -5]) square([5, 5]); } translate([4, -.6]) polygon([[-2.6, 0], [2.6, 0], [0, -3.6]]); } translate([22, -26]) for (a = [0:3]) rotate(a*90) translate([3, 0]) scale([1, .6]) circle(3.4, $fn = 20); }
  trace(pf_R_clim, 24, 24.9) for (x = [-88, 88]) translate([x, 16.6]) square([2, 4], center = true); }
module pc_cl_lcd() trace(pf_R_clim, 5.3, 6.1) { mot("21.0", 11, -33, 25); mot("21.0", 11, 33, 25); translate([-1.6, 18]) for (i = [0:4]) translate([-10 + i*4.6, 0]) square([3, 4 + i*2.2]); }
module arc_clim(a0, a1) for (x = [-88, 88]) translate([x, 0]) for (a = [a0:15:a1]) rotate(a) translate([29.2, 0]) circle(1.35, $fn = 14);
module pc_cl_bleu() trace(pf_R_clim, 4.5, 5.6) arc_clim(105, 225);
module pc_cl_rouge() trace(pf_R_clim, 4.5, 5.6) arc_clim(-45, 90);
module pc_triangle() trace(pf_R_clim, 8, 9) translate([0, -2.6]) rotate(90) { difference() { circle(9, $fn = 3); circle(6.6, $fn = 3); } difference() { circle(4.6, $fn = 3); circle(2.4, $fn = 3); } }
module pc_dm_mot() trace(pf_R_depart, 4.2, 5.6) { mot("START", 5, 0, 3.6); mot("STOP", 5, 0, -4.6); }
module pc_dm_voyant() trace(pf_R_depart, 4.2, 5.5) translate([0, 11.6]) pastille(7, 2, .9);
