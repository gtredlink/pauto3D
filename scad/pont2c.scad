// Pont élévateur à deux colonnes, 3,2 t, électromécanique à embase en H : formes communes à la voiture de l'accueil et à sa fiche.
// Repère du pont : X le long du véhicule, Y en travers, Z vers le haut, sol à z = 0, milieu du pont à l'origine. Unités : mm.
// Cotes d'une brochure de pont 3,2 t : colonnes 2 839 de haut, 2 766 entre colonnes, 3 336 hors tout, embase 2 450, bras de 584 à 1 196, tampons de 88 à 156.
P2_H = 2839; P2_YI = 1383; P2_YE = 1590; P2_LX = 300;       // hauteur, faces intérieure et extérieure des colonnes, largeur de colonne
P2_PIV = [118, 1292];                                       // axe d'un bras sur le chariot
function qf(n) = is_undef($leger) ? n : max(8, 2*floor(n*0.3));     // facettes : version légère pour l'accueil
module p2_cotes(c=[-1, 1]) for (s=c) mirror([0, s < 0 ? 1 : 0, 0]) children();      // tout est décrit côté Y positif
module p2_quatre() for (k=[-1, 1]) mirror([k < 0 ? 1 : 0, 0, 0]) children();

// ---------------------------------------------------------------- embase et colonnes
module p2_embase() {
    difference() { translate([-1225, 1405, 0]) cube([2450, 170, 62]); translate([-1230, 1413, 8]) cube([2460, 154, 46]);
        for (k=[-1, 1], x=[330, 720, 1130]) translate([k*x, 1490, 50]) cylinder(r=17, h=30, $fn=qf(32)); }
    translate([-190, 1360, 62]) cube([380, 252, 14]);
    for (k=[-1, 1]) translate([k*170 - 5, 1400, 76]) rotate([90, 0, 90]) linear_extrude(10) polygon([[0, 0], [190, 0], [190, 150], [150, 150]]);
}
module p2_liaison() { translate([-70, -1405, 0]) cube([140, 2810, 40]); translate([-95, -1405, 40]) cube([190, 2810, 4]); }      // caniveau entre colonnes : câble de synchronisation
module p2_chevilles() for (k=[-1, 1], x=[330, 720, 1130]) translate([k*x, 1490, 8]) { cylinder(r=16, h=3, $fn=qf(28)); translate([0, 0, 3]) hex(24, 14); cylinder(r=8, h=34, $fn=qf(20)); }
module p2_profil() difference() {                           // tôle pliée en C, ouverte vers le véhicule, lèvres rentrantes
    translate([-P2_LX/2, P2_YI]) offset(10, $fn=qf(24)) offset(-10) square([P2_LX, P2_YE - P2_YI]);
    translate([-P2_LX/2 + 8, P2_YI + 8]) offset(4, $fn=qf(16)) offset(-4) square([P2_LX - 16, P2_YE - P2_YI - 16]);
    translate([-88, P2_YI - 20]) square([176, 60]);
}
module p2_colonne() translate([0, 0, 76]) linear_extrude(2384) p2_profil();
module p2_vis(z0=90, z1=2560) translate([0, 1500, z0]) { cylinder(r=19, h=z1 - z0, $fn=qf(32)); }
module p2_capot() difference() {                            // carter du moteur et de la courroie, en tête de colonne
    translate([0, 0, 2440]) linear_extrude(P2_H - 2440) offset(16, $fn=qf(32)) translate([-154, P2_YI - 24]) square([308, 292]);
    translate([0, 0, 2430]) linear_extrude(P2_H - 2440) offset(10, $fn=qf(32)) translate([-154, P2_YI - 24]) square([308, 292]);
}
module p2_bandeau() translate([-104, P2_YE - 1, 900]) cube([208, 3, 1480]);        // bandeau de couleur au dos de la colonne

// ---------------------------------------------------------------- chariot et bras. h : dessus des tampons
P2_T = 118;                                                 // du milieu des bras au dessus des tampons
module p2_chariot(h) { z = h - P2_T;
    translate([-80, 1400, z - 70]) cube([160, 70, 760]);                           // coulisseau dans la colonne
    translate([-82, 1330, z - 58]) cube([164, 90, 330]);
    for (e=[-58, 46]) translate([0, 0, z + e]) linear_extrude(12) hull() { for (k=[-1, 1]) translate([k*P2_PIV[0], P2_PIV[1]]) circle(62, $fn=qf(48)); translate([-84, 1400]) square([168, 10]); }
}
module p2_butoir(h) translate([0, 1322, h - P2_T + 170]) rbox([190, 26, 190], 10, qf(16));       // caoutchouc : protège la portière ouverte
module p2_axes(h) p2_quatre() translate([P2_PIV[0], P2_PIV[1], h - P2_T]) { translate([0, 0, -66]) cylinder(r=24, h=134, $fn=qf(40)); translate([0, 0, 58]) cylinder(r=32, h=8, $fn=qf(40)); }
module p2_oriente(t) let(d = t - P2_PIV) translate([P2_PIV[0], P2_PIV[1], 0]) rotate(atan2(d[1], d[0])) children();    // x le long du bras
function p2_long(t) = norm(t - P2_PIV);
module p2_tube(x0, x1, l, h, e, z=0) translate([(x0 + x1)/2, 0, z]) rotate([0, 90, 0]) difference() { rbox_v([h, l, x1 - x0], 7, qf(16)); rbox_v([h - 2*e, l - 2*e, x1 - x0 + 2], 4, qf(12)); }
module p2_bras1(h, t) translate([0, 0, h - P2_T]) p2_oriente(t) { difference() { cylinder(r=58, h=88, center=true, $fn=qf(56)); cylinder(r=24.4, h=90, center=true, $fn=qf(40)); translate([88, 0, 0]) cube([80, 86, 70], center=true); } p2_tube(48, 430, 104, 84, 8); }
module p2_bras2(h, t) let(L = p2_long(t)) translate([0, 0, h - P2_T]) p2_oriente(t) {
    p2_tube(200, L - 46, 86, 66, 9); difference() { cylinder_en(L, 50, 66); cylinder_en(L, 26.5, 70); } }
module cylinder_en(x, r, h) translate([x, 0, -h/2]) cylinder(r=r, h=h, $fn=qf(48));
module p2_secteur(h, t) translate([0, 0, h - P2_T + 59]) p2_oriente(t) linear_extrude(12) difference() {        // secteur denté : bloque l'angle du bras dès la levée
    union() { circle(66, $fn=qf(60)); if (is_undef($leger)) for (a=[-100:8:100]) rotate(a + 180) translate([66, 0]) polygon([[-3, -4], [6, -1.5], [6, 1.5], [-3, 4]]); } circle(33, $fn=qf(40)); }
module p2_tampon_vis(h, t) translate([t[0], t[1], h - P2_T]) { translate([0, 0, -40]) cylinder(r=26, h=118, $fn=qf(40)); translate([0, 0, 76]) cylinder(r=52, h=12, $fn=qf(48)); }
module p2_tampon(h, t) translate([t[0], t[1], h - 32]) difference() { cylinder(r=60, h=32, $fn=qf(64)); for (k=[-2:2]) translate([k*20, 0, 32]) cube([6, 130, 8], center=true); }

// ---------------------------------------------------------------- commande, sur le flanc de la colonne maîtresse
module p2_boitier() translate([P2_LX/2, P2_YI + 104, 1330]) { rotate([0, 90, 0]) translate([0, 0, 44]) rbox_v([330, 184, 88], 10, qf(20)); }
module p2_bouton(y, z, r, e) translate([P2_LX/2 + 87, P2_YI + 104 + y, 1330 + z]) rotate([0, 90, 0]) rcyl(r, e, 2, qf(32));
module p2_boutons_noirs() { p2_bouton(-45, 0, 21, 12); p2_bouton(45, 0, 21, 12); }
module p2_bouton_rouge() p2_bouton(0, -90, 27, 26);
module p2_bouton_jaune() p2_bouton(0, -90, 40, 5);
module p2_afficheur() translate([P2_LX/2 + 87, P2_YI + 104 - 60, 1330 + 75]) cube([3, 120, 52]);

// ================================================================ accueil : la berline est levée ; le sol de l'atelier est à z = -PONT_LEVE.
PONT_LEVE = 150;                                            // roues juste décollées : une voiture plus haute masque l'établi et l'étagère
PONT_H = PONT_LEVE + 181;                                   // dessous du bas de caisse, aux points de levage
PONT_T = [770, 812];                                        // point de levage, depuis le milieu du pont
module pont_place($leger=true) translate([-1386, 0, -PONT_LEVE]) children();
module pont_colonne(s) pont_place() p2_cotes([s]) p2_colonne();
module pont_capot(s) pont_place() p2_cotes([s]) { p2_capot(); p2_bandeau(); }
module pont_vis() pont_place() p2_cotes() { p2_vis(); p2_axes(PONT_H); p2_quatre() p2_tampon_vis(PONT_H, PONT_T); p2_chevilles(); }
module pont_embase() pont_place() { p2_cotes() p2_embase(); p2_liaison(); }
module pont_bras() pont_place() p2_cotes() { p2_chariot(PONT_H); p2_quatre() { p2_bras1(PONT_H, PONT_T); p2_bras2(PONT_H, PONT_T); p2_secteur(PONT_H, PONT_T); } }
module pont_tampons() pont_place() p2_cotes() { p2_butoir(PONT_H); p2_quatre() p2_tampon(PONT_H, PONT_T); }
module pont_boitier() pont_place() p2_cotes([-1]) { p2_boitier(); p2_boutons_noirs(); }
module pont_bouton_jaune() pont_place() p2_cotes([-1]) p2_bouton_jaune();
module pont_bouton_rouge() pont_place() p2_cotes([-1]) p2_bouton_rouge();
module pont_afficheur() pont_place() p2_cotes([-1]) p2_afficheur();
