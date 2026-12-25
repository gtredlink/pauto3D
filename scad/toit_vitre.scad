// Thème TOIT VITRÉ — panneau mobile et panneau fixe collé, joint, chariots et biellettes, câbles crantés, moteur, cadre et
// gouttière, évacuations d'eau, déflecteur, store ; trois maquettes de position et une coupe du bord pour lire le chemin de l'eau.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut, essieu avant à x = 0. Unités : mm.
// Pièces galbées et mécanisme : outils/toit_vitre_formes.py (la cinématique y est calculée, les trois positions viennent du même calcul).
// Les maquettes sont dessinées autour de l'origine et placées par leur vecteur d'éclaté.
include <common.scad>
include <toit_vitre_formes.scad>

module tv_face() multmatrix([[-.6,0,.8,0],[.8,0,.6,0],[0,1,0,0],[0,0,0,1]]) children();      // plan (x, y) tourné vers la caméra de la vue
module tv_lr() { children(); mirror([0,1,0]) children(); }
module tv_mot() multmatrix(TVF_MOTEUR) children();

// ---------- vis de réglage du panneau : trois par côté, têtes vers l'intérieur
module tv_vis() tv_lr() for (m=TVF_VIS) multmatrix(m) rotate([90,0,0]) translate([0,0,.1]) difference() {
    rcyl(4.6, 3.4, .8, 28); translate([0,0,1.6]) for (a=[0,60,120]) rotate([0,0,a]) cube([5,1.5,4], center=true);
}
// ---------- moteur : carter de réducteur sous la traverse, moteur couché le long de y, boîtier électronique et prise
module tv_mot_carter() tv_mot() {
    difference() {
        union() {
            translate([0,0,-27.6]) rcyl(23, 19.2, 2.5, 72); translate([0,0,-9]) rcyl(11.4, 8.8, .6, 48);
            translate([21,4,-15]) rbox([30,64,26], 5);
            for (p=[[-3,-34],[-3,34],[36,-33]]) hull() { translate([p[0],p[1],-6]) rcyl(6, 5.8, 1, 32); translate([p[0]*.4+8,p[1]*.4,-6]) rcyl(8, 5.8, 1, 32); }
        }
        translate([0,0,-3]) cylinder(r=9, h=5, $fn=48);
        for (a=[0:45:315]) rotate([0,0,a]) translate([16.4,0,-28.4]) cylinder(r=3.2, h=3, $fn=20);
    }
}
module tv_mot_corps() tv_mot() translate([22,36.2,-15]) rotate([-90,0,0]) {
    intersection() { rcyl(15.4, 62, 2.5, 72); translate([-20,-12.5,-1]) cube([40,25,70]); }
    translate([0,0,61.9]) rcyl(6, 5, 1.2, 40);
}
module tv_mot_boitier() tv_mot() translate([18,-56,-14]) difference() {
    union() { rbox([46,52,20], 2.5); translate([0,-33,-1]) rbox([28,18,14], 1.5); for (x=[-15:6:15]) translate([x,3,-10.2]) rbox([2,38,2], .6); }
    translate([0,-40,-1]) cube([24,16,10], center=true);
}
module tv_mot_broches() tv_mot() translate([18,-56,-14]) for (x=[-8:4:8], z=[-3,1]) translate([x,-38.5,z]) cube([1.2,14,1.2], center=true);
module tv_mot_pignon() tv_mot() {
    translate([0,0,-3.2]) cylinder(r=3.6, h=7, $fn=28);
    translate([0,0,3]) linear_extrude(height=8) { circle(r=6.1, $fn=48); for (a=[0:30:330]) rotate([0,0,a+11]) translate([5,0]) polygon([[0,-1.3],[2.1,-.6],[2.1,.6],[0,1.3]]); }
    translate([0,0,10.9]) cylinder(r=3, h=1.4, $fn=24);
}
module tv_mot_vis() tv_mot() for (p=[[-3,-34],[-3,34],[36,-33]]) translate([p[0],p[1],-9.4]) difference() { rcyl(4, 3.3, .6, 28); translate([0,0,-.1]) hex(4, 1.8); }

// ---------- bouches de la gouttière et tuyaux
module tv_bouches() tv_lr() for (p=TVF_BOUCHES) translate(p) difference() {
    union() { translate([0,0,-3.4]) rcyl(9.5, 5, 1, 40); translate([0,0,-20]) cylinder(r=4.2, h=19, $fn=36); }
    translate([0,0,-21]) cylinder(r=2.9, h=24, $fn=28);
}
module tv_clapets() tv_lr() for (s=TVF_SORTIES) between(s[0], s[1]) {      // passe-fil de caisse et bec souple
    difference() { union() { translate([0,0,-15]) rcyl(8.6, 14, 1, 40); translate([0,0,-9]) rcyl(13, 3, 1, 48); translate([0,0,-4]) rcyl(13, 3, 1, 48); } translate([0,0,-16]) cylinder(r=6.05, h=15.5, $fn=36); }
    difference() { hull() { translate([0,0,-1.6]) cylinder(r=8.4, h=1, $fn=40); translate([0,0,17]) cube([15,2.4,1], center=true); } hull() { translate([0,0,-3]) cylinder(r=6, h=1, $fn=40); translate([0,0,17]) cube([12,.5,3], center=true); } }
}
// ---------- déflecteur : axes et ressorts de relevage
module tv_defl_axes() tv_lr() multmatrix(TVF_PIVOT) {
    translate([0,2.6,0]) rotate([90,0,0]) rcyl(3.1, 12, .5, 28);
    translate([0,6.4,0]) rotate([90,0,0]) linear_extrude(height=3.6) hull() { circle(r=6, $fn=32); translate([0,-6]) square([18,3.4], center=true); }
}
module tv_defl_ressorts() tv_lr() multmatrix(TVF_PIVOT) tv_ressort();
// ---------- store : rouleau et supports
module tv_rouleau() translate(TVF_ROULEAU) rotate([90,0,0]) translate([0,0,-344]) { cylinder(r=11.3, h=688, $fn=56); }
module tv_rouleau_bouts() tv_lr() { translate(TVF_ROULEAU + [0,344.1,0]) rotate([-90,0,0]) rcyl(13.6, 4, 1, 48);
    hull() { translate(TVF_ROULEAU + [0,346,0]) rotate([-90,0,0]) cylinder(r=9, h=2, $fn=36); translate(TVF_RAIL + [12,-4,-3.6]) cube([16,2,5], center=true); }
    translate(TVF_RAIL + [12,2,-1.7]) rotate([0,-7,0]) cube([20,14,2], center=true);
}

// ---------- maquettes des trois positions (agrandies 2,2 fois, course raccourcie, angles exagérés)
module tv_maq() tv_face() scale(2.2) translate([-122,0,0]) children();
module tv_titre(n) tv_face() translate([0,255,0]) linear_extrude(height=6) text(["1  FERMÉ","2  ENTREBÂILLÉ","3  OUVERT"][n], size=40, font="DejaVu Sans:style=Bold", halign="center");
module tv_fl2(p, a, L) translate([p[0],p[1],34]) rotate([0,0,a]) linear_extrude(height=4) polygon([[0,-3],[L-14,-3],[L-14,-8],[L,0],[L-14,8],[L-14,3],[0,3]]);
// avant de la voiture à gauche : le chariot avance (vers la gauche), puis recule (vers la droite)
module tv_fl_chariot(n) tv_maq() { if (n==1) tv_fl2([232,-12], 180, 62); if (n==2) tv_fl2([170,-12], 0, 150); }
module tv_fl_panneau(n) tv_maq() { if (n==1) tv_fl2([212,64], 90, 34); if (n==2) tv_fl2([190,92], 0, 90); }

// ---------- coupe du bord gauche, agrandie 5 fois
module tv_coupe() tv_face() scale(5) translate([-12,-10,0]) children();
module tv_c_lettres() tv_face() { translate([0,262,0]) linear_extrude(height=6) text("CHEMIN DE L'EAU", size=36, font="DejaVu Sans:style=Bold", halign="center"); }

// ---------- pièces du mécanisme, séparées et agrandies 2,3 fois
module tv_piece(u, w) tv_face() scale(2.3) translate([u-140,w,0]) children();
module tv_c_mecanisme() tv_face() translate([0,365,0]) linear_extrude(height=6) text("PIÈCES DU MÉCANISME", size=34, font="DejaVu Sans:style=Bold", halign="center");
