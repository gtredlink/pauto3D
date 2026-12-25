// Établi d'atelier derrière la voiture de l'accueil : zone cliquable de la rubrique « Outillage d'atelier ».
// Même repère que vehicule.scad (X vers l'avant, Y vers la gauche, Z vers le haut, mm). Le poste regarde la voiture (+Y).
// Profils dessinés à plat vus de face (x vers la droite de l'écran, y vers le haut), puis épaissis vers la voiture.
include <pont2c.scad>                  // la berline est levée sur un pont à deux colonnes : le sol de l'atelier est à z = -PONT_LEVE
AT_X = -4560;  AT_Y = -3200;          // milieu du poste, centré derrière la voiture à l'écran ; plan du panneau mural
AT_L = 2600;   AT_P = 640;  AT_H = 900;   // plateau : longueur, profondeur, hauteur de travail
AT_ECRAN = 14;                        // inclinaison de la tablette : positif = vers le plafond, jamais vers le sol
assert(AT_ECRAN >= 0);
module at() translate([AT_X, AT_Y, -PONT_LEVE]) children();
module at_f(x, z, y, e) translate([-x, y, z]) rotate([90, 0, 180]) linear_extrude(e) children();       // profil de face, épaisseur e
module at_b(x, y, z, l, p, h, r=8) translate([-x, y, z]) linear_extrude(h) offset(r, $fn=12) square([l - 2*r, p - 2*r], center=true);   // bloc aux angles arrondis, posé en z
module at_carre(l, h, r) offset(r, $fn=12) square([l - 2*r, h - 2*r], center=true);
module at_cyl(x, y, z, r, h, n=40) translate([-x, y, z]) cylinder(r=r, h=h, $fn=n);

// ---------------------------------------------------------------- meuble
module atelier_tole() at() {
    for (s=[-1, 1]) at_b(s*(AT_L/2 - 330), AT_P/2 + 10, 70, 620, AT_P - 60, AT_H - 112, 10);                    // deux caissons
    at_b(0, 60, 130, AT_L - 1200, 24, 640, 4);                                                                  // fond entre les caissons
    at_b(0, AT_P/2, 210, AT_L - 1250, AT_P - 120, 22, 4);                                                       // tablette basse
    for (s=[-1, 1]) at_b(s*(AT_L/2 - 25), 6, 0, 50, 44, 2080, 6);                                               // montants du panneau
}
module atelier_socle() at() for (s=[-1, 1]) at_b(s*(AT_L/2 - 330), AT_P/2, 0, 580, AT_P - 120, 72, 8);
module atelier_tiroirs() at() {
    for (s=[-1, 1], q=[[100, 250], [360, 180], [550, 130], [690, 130]])
        at_f(s*(AT_L/2 - 330), q[0] + q[1]/2 - 5, AT_P - 18, 16) at_carre(596, q[1] - 10, 7);
}
module atelier_poignees() at() for (s=[-1, 1], q=[[100, 250], [360, 180], [550, 130], [690, 130]])
    at_f(s*(AT_L/2 - 330), q[0] + q[1] - 34, AT_P - 4, 14) at_carre(520, 14, 6);
module atelier_plateau() at() difference() {
    at_b(0, AT_P/2 + 12, AT_H - 42, AT_L + 40, AT_P + 50, 42, 10);
    for (y=[90:92:560]) translate([-AT_L, y, AT_H - 1.5]) cube([2*AT_L, 2.5, 4]);                               // lames du bois
}
module atelier_panneau() at() at_f(0, 1490, 0, 8) difference() {
    at_carre(AT_L - 90, 1000, 6);
    for (i=[-11:11], j=[-4:4]) translate([i*108, j*108]) rotate(45) square(11, center=true);                      // perforations carrées
}

// ---------------------------------------------------------------- outils au mur
module at_cle_plate(l, k) {                                                                                     // clé mixte : fourche en haut, œil en bas
    difference() { union() { translate([0, l]) circle(k*1.05, $fn=36); circle(k*0.86, $fn=36); translate([-k*0.32, 0]) square([k*0.64, l]); }
        translate([0, l + k*0.25]) rotate(15) translate([-k*0.5, -k*0.25]) square([k, k*2]);
        circle(k*0.52, $fn=12); }
}
module at_pince_bec(t) { polygon(t==0 ? [[-20,0],[20,0],[15,42],[4,86],[-4,86],[-15,42]] : t==1 ? [[-21,0],[21,0],[24,34],[12,58],[-12,58],[-24,34]] : [[-20,0],[20,0],[22,50],[17,72],[-17,72],[-22,50]]); circle(19, $fn=32); }
module at_branche() for (s=[-1, 1]) scale([s, 1]) polygon([for (i=[0:14]) let(t=i/14) [8 + 30*sin(t*110), -14 - 138*t], for (i=[14:-1:0]) let(t=i/14) [-7 + 30*sin(t*110) + 3*t, -14 - 138*t]]);
module atelier_acier() at() {
    for (i=[0:8]) let(l = 250 - i*17) at_f(-1130 + i*58, 1850 - l, 22, 6) at_cle_plate(l, 23 - i*1.35);          // jeu de clés mixtes
    for (i=[0:4]) at_f(-520 + i*56, 1560, 22, 7) translate([-3.5, -10]) square([7, 150 - i*14]);                 // tiges de tournevis, pointe en haut
    for (i=[0:2]) at_f(-140 + i*115, 1800, 22, 9) at_pince_bec(i);                                               // pinces
    at_f(330, 1836, 22, 26) { at_carre(118, 34, 7); translate([50, 0]) at_carre(26, 42, 9); }                    // tête de marteau
    at_f(-770, 1380, 22, 14) { at_carre(560, 15, 6); translate([-292, 0]) circle(24, $fn=40); }                  // clé dynamométrique
    for (i=[0:9]) translate([1100 - i*44, 24, 1250]) rotate([-90, 0, 0]) cylinder(r=18 - i*0.95, h=36, $fn=32);  // douilles sur rail
    for (i=[0:1]) translate([-(620 + i*250), 34, 1790]) rotate([-90, 0, 0]) rotate_extrude($fn=64) translate([80 - i*14, 0]) circle(5, $fn=12);   // extracteurs circulaires
}
module atelier_manches() at() {
    for (i=[0:4]) at_f(-520 + i*56, 1490, 14, 24) at_carre(27 - i, 118 - i*7, 11);                               // tournevis
    for (i=[0:2]) at_f(-140 + i*115, 1800, 19, 15) offset(3, $fn=12) at_branche();                               // gaines des pinces
    at_f(-545, 1380, 16, 26) at_carre(130, 27, 12);                                                              // poignée dynamométrique
}
module atelier_bois() at() at_f(330, 1690, 24, 20) polygon([[-11, 140], [11, 140], [13, 0], [17, -130], [12, -146], [-12, -146], [-17, -130], [-13, 0]]);
module atelier_rail() at() { translate([680, 14, 1236]) cube([440, 12, 28]); at_f(740, 1790, 14, 20) at_carre(420, 16, 6); }

// ---------------------------------------------------------------- posé sur l'établi
module atelier_etau() at() translate([860, AT_P - 120, AT_H]) {                                                 // étau à mors parallèles
    cylinder(r=78, h=22, $fn=56); translate([0, 0, 20]) cylinder(r1=60, r2=46, h=46, $fn=56);
    translate([0, -20, 66]) hull() for (s=[-1, 1], y=[-60, 40]) translate([s*42, y, 0]) cylinder(r=14, h=52, $fn=24);
    translate([0, -10, 112]) hull() for (s=[-1, 1], y=[-14, 14]) translate([s*62, y, 0]) cylinder(r=8, h=56, $fn=20);
    translate([0, 88, 112]) hull() for (s=[-1, 1], y=[-14, 14]) translate([s*62, y, 0]) cylinder(r=8, h=56, $fn=20);
    translate([0, 60, 88]) hull() for (s=[-1, 1], y=[-60, 40]) translate([s*28, y, 0]) cylinder(r=10, h=34, $fn=20);
}
module atelier_etau_vis() at() translate([860, AT_P - 120, AT_H]) {
    translate([0, 95, 92]) rotate([-90, 0, 0]) cylinder(r=13, h=92, $fn=32);
    translate([-105, 174, 92]) rotate([0, 90, 0]) cylinder(r=6.5, h=210, $fn=24); for (s=[-1, 1]) translate([s*105, 174, 92]) sphere(12, $fn=28);
    for (y=[6, 66]) translate([-66, y, 128]) cube([132, 7, 38]);
}
module at_tablette() translate([-120, 330, AT_H + 16]) rotate([AT_ECRAN, 0, 0]) children();
module atelier_diag() at() {                                                                                    // tablette de diagnostic sur son support, interface OBD
    at_tablette() rotate([90, 0, 180]) translate([0, 118, -18]) linear_extrude(26) at_carre(344, 232, 22);
    at_b(120, 300, AT_H, 190, 170, 16, 8);
    at_b(-140, 470, AT_H, 92, 52, 26, 9);
    at_b(-420, 300, AT_H, 250, 190, 190, 16);                                                                   // chargeur et testeur de batterie
}
module atelier_ecran() at() at_tablette() rotate([90, 0, 180]) translate([0, 118, 8.2]) linear_extrude(1) at_carre(300, 186, 6);
module atelier_trace() at() {                                                                                   // courbe de mesure et cadran allumés
    at_tablette() rotate([90, 0, 180]) translate([0, 118, 9.4]) linear_extrude(1) {
        for (i=[0:47]) hull() for (k=[i, i+1]) translate([-132 + k*5.5, 14 + 34*sin(k*30)*(0.55 + 0.45*sin(k*7.5))]) circle(2.2, $fn=8);
        for (i=[0:3]) translate([-104 + i*69, -66]) at_carre(56, 26, 5); }
    at_f(-420, AT_H + 122, 396, 2) at_carre(130, 46, 6);
}
module atelier_cable() at() {
    p = [for (i=[0:12]) let(t=i/12) [120 - 230*t*0 + 20*t + 60*sin(t*180), 345 + 60*sin(t*360) + 125*t, AT_H + 7]];
    for (i=[0:11]) hull() for (k=[i, i+1]) translate(p[k]) sphere(5, $fn=8);
}
// ---------------------------------------------------------------- éclairage et servante
module atelier_lampe() at() { at_b(0, 190, 2090, AT_L - 300, 110, 34, 10); for (s=[-1, 1]) at_b(s*900, 80, 2080, 26, 200, 22, 4); }
module atelier_lumiere() at() at_b(0, 190, 2083, AT_L - 380, 70, 8, 4);
module atelier_servante() at() translate([-1720, 330, 0]) {                                                     // servante à roulettes, côté coffre
    at_b(0, 0, 130, 700, 460, 760, 14); at_b(0, 0, 905, 720, 480, 26, 14);
}
module atelier_servante_tiroirs() at() translate([-1720, 330, 0]) for (q=[[150, 200], [360, 150], [520, 110], [640, 110], [760, 110]]) {
    at_f(0, q[0] + q[1]/2 - 4, 226, 16) at_carre(640, q[1] - 9, 7); }
module atelier_servante_noir() at() translate([-1720, 330, 0]) {
    at_b(0, 0, 886, 690, 450, 20, 10); at_b(0, 0, 930, 660, 420, 6, 8);
    for (s=[-1, 1], t=[-1, 1]) translate([s*270, t*165, 58]) { rotate([90, 0, 0]) translate([0, 0, -17]) cylinder(r=56, h=34, $fn=48); translate([0, 0, 40]) cylinder(r=26, h=34, $fn=28); }
}
module atelier_servante_alu() at() translate([-1720, 330, 0]) {
    for (q=[[150, 200], [360, 150], [520, 110], [640, 110], [760, 110]]) at_f(0, q[0] + q[1] - 26, 240, 12) at_carre(560, 12, 5);
    for (i=[0:5]) at_b(-250 + i*62, 60, 936, 22, 170 - i*12, 8, 6);
    translate([-190, 20, 948]) rotate([0, 90, 25]) cylinder(r=11, h=230, $fn=28);
}

// ================================================================ étagère des consommables, à gauche de l'établi (rubrique « Huiles, fluides et consommables »)
ET_X = -3300;  ET_L = 1140;  ET_P = 440;  ET_N = [150, 640, 1090, 1500];                                         // milieu, largeur, profondeur, dessus des quatre niveaux
module et(x=0, n=0, y=0) at() translate([-(ET_X + x), 40 + ET_P/2 + y, ET_N[n]]) children();                    // posé au niveau n, x vers la droite de l'écran
module et_tour(p, n=24) rotate_extrude($fn=n) polygon(concat([[0, 0]], p, [[0, p[len(p)-1][1]]]));
module et_f(z, y, e) translate([0, y, z]) rotate([90, 0, 180]) linear_extrude(e) children();
module conso_etagere() {
    at() for (s=[-1, 1], y=[50, 30 + ET_P]) at_b(ET_X + s*(ET_L/2 - 18), y, 0, 36, 36, 1960, 4);
    at() for (z=concat(ET_N, [1950])) { at_b(ET_X, 40 + ET_P/2, z - 26, ET_L, ET_P, 24, 5); }
    at() at_f(ET_X - 860, 1880, 60, 26) at_carre(560, 26, 10);                                                    // patère des vêtements
    at() for (s=[-1, 1]) at_b(ET_X - 860 + s*250, 60, 0, 34, 34, 1890, 4);
}
module et_bidon(l=190, p=130, h=300) {                                                                          // bidon à poignée évidée
    et_f(0, -p/2, p) difference() { offset(14, $fn=12) polygon([[-l/2+14, 14], [l/2-14, 14], [l/2-14, h*0.74], [l/2-26, h-14], [-l*0.05, h-14], [-l/2+14, h*0.8]]);
        translate([l*0.27, h*0.68]) rotate(-14) offset(9, $fn=10) square([18, h*0.24], center=true); }
}
module et_etiq(l, z, h, y) et_f(z, y, 2) at_carre(l, h, 6);
module conso_bidons() { for (i=[0:2]) et(-420 + i*215, 1, 60) et_bidon(); et(-380, 0, 30) et_bidon(300, 230, 400); et(-30, 0, 30) et_bidon(300, 230, 400); }
module conso_bouchons() { for (i=[0:2]) et(-420 + i*215 - 42, 1, 60) translate([0, 0, 298]) cylinder(r=26, h=26, $fn=24);
    for (x=[-380, -30]) et(x - 70, 0, 30) translate([0, 0, 398]) cylinder(r=34, h=32, $fn=28); }
module conso_flacons() for (i=[0:4]) et(200 + i*82, 1, 90) et_tour([[36, 0], [39, 6], [39, 150], [30, 185], [15, 208], [15, 224]]);
module conso_flacons_bouchons() for (i=[0:4]) et(200 + i*82, 1, 90) translate([0, 0, 222]) cylinder(r=18, h=24, $fn=20);
module conso_aerosols(k) for (i=[0:6]) if (i % 3 == k) et(-480 + i*78, 2, 90) et_tour([[31, 0], [33, 5], [33, 176], [27, 190], [25, 192], [25, 226], [20, 234]]);
module conso_etiquettes() { for (i=[0:2]) et(-420 + i*215 - 14, 1, 60) et_etiq(118, 110, 120, 65); for (x=[-380, -30]) et(x - 22, 0, 30) et_etiq(190, 150, 170, 115);
    for (i=[0:4]) et(200 + i*82, 1, 90) translate([0, 0, 40]) cylinder(r=39.8, h=78, $fn=24); for (i=[0:6]) et(-480 + i*78, 2, 90) translate([0, 0, 50]) cylinder(r=33.8, h=74, $fn=24);
    for (i=[0:1]) et(210 + i*240, 2, 40) for (k=[0:1]) et_etiq(120, 52 + k*92, 46, 66); }
module conso_gants_boites() for (i=[0:1], k=[0:1]) et(210 + i*240, 2, 40) translate([0, 0, k*92]) at_b(0, 0, 0, 222, 130, 88, 6);      // boîtes distributrices
module conso_gants() {                                                                                          // gant qui dépasse de chaque boîte du haut
    for (i=[0:1]) et(210 + i*240, 2, 40) translate([0, 0, 176]) rotate([14, 0, i*20 - 8]) et_f(0, -5, 10) offset(4, $fn=10) {
        translate([-24, 0]) square([48, 46]); for (d=[-21, -7, 7, 21]) translate([d - 4, 40]) square([8, 40 - abs(d)*0.5]); translate([26, 22]) rotate(-42) square([8, 30]); }
}
module conso_papier() { for (i=[0:1]) et(300 + i*220, 0, 20) difference() { cylinder(r=100, h=250, $fn=48); translate([0, 0, -1]) cylinder(r=26, h=252, $fn=24); }
    et(-350, 3, 20) translate([0, 0, 0]) at_b(0, 0, 0, 330, 250, 60, 16); }
module conso_vetements() {                                                                                      // piles pliées, puis combinaison sur la patère
    for (k=[1:3]) et(-350, 3, 20) translate([0, 0, k*62 - 1]) at_b(0, 0, 0, 330 - k*5, 250, 58, 18);
    at() at_f(ET_X - 860, 0, 74, 74) offset(16, $fn=14) offset(-8, $fn=10) polygon([[-46, 1830], [46, 1830], [150, 1790], [236, 1330], [176, 1312], [128, 1560], [122, 1080], [128, 560], [24, 560], [6, 1010], [-6, 1010], [-24, 560], [-128, 560], [-122, 1080], [-128, 1560], [-176, 1312], [-236, 1330], [-150, 1790]]);
}
module conso_vetements_bandes() at() {                                                                          // bandes réfléchissantes, fermeture, poches
    at_f(ET_X - 860, 1420, 146, 5) at_carre(252, 34, 4);
    for (s=[-1, 1]) at_f(ET_X - 860 + s*76, 740, 146, 5) at_carre(112, 34, 4);
    at_f(ET_X - 860, 1610, 146, 5) at_carre(9, 330, 3);
}
module conso_chaussures() for (i=[0:1]) et(20 + i*125, 3, 30) {                                                  // chaussures de sécurité montantes
    hull() { translate([0, 95, 22]) scale([1, 1.25, 0.8]) sphere(44, $fn=24); translate([0, -70, 20]) scale([0.9, 1, 0.7]) sphere(40, $fn=24); }
    hull() { translate([0, -60, 30]) scale([0.9, 1.1, 1]) sphere(38, $fn=24); translate([0, -70, 130]) cylinder(r=38, h=14, $fn=24); translate([0, 20, 50]) sphere(30, $fn=20); }
}
module conso_semelles() for (i=[0:1]) et(20 + i*125, 3, 30) linear_extrude(18) hull() { translate([0, 100]) circle(50, $fn=28); translate([0, -72]) circle(43, $fn=28); }
module conso_bac() et(390, 3, 20) difference() { at_b(0, 0, 0, 300, 240, 130, 14); translate([0, 0, 10]) at_b(0, 0, 0, 284, 224, 130, 10); translate([0, 125, 118]) cube([180, 60, 70], center=true); }
module conso_bac_contenu() et(390, 3, 20) for (i=[-2:2], j=[-1:1]) translate([i*52, j*66, 92 + 9*((i+j+4)%2)]) rotate([90, 0, (i*31 + j*17)]) rotate_extrude($fn=20) translate([21, 0]) circle(6, $fn=8);   // rouleaux d'adhésif et colliers

// ================================================================ boîtier de caméra et capteur de pluie collés en haut du pare-brise (zone cliquable « Vitrage » de la voiture)
module conso_vitrage_boitier() translate([-1232, 0, 1360]) rotate([0, 27.9, 0]) translate([0, 0, -26]) {
    hull() { for (s=[-1, 1]) { translate([-62, s*52, 0]) cylinder(r=12, h=16, $fn=20); translate([66, s*30, 6]) cylinder(r=9, h=10, $fn=20); translate([-62, s*46, -16]) cylinder(r=10, h=10, $fn=20); } }
    translate([87, 0, 8]) cylinder(r=17, h=9, $fn=28);
}
