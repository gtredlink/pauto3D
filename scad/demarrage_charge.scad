// Thème DÉMARRAGE ET CHARGE — batterie et son support, câbles, capteur de batterie (IBS),
// alternateur, démarreur. Disposition « système » resserrée autour de la batterie.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut (moteur transversal : axes
// de l'alternateur et du démarreur parallèles au vilebrequin, donc selon Y ; courroie et nez côté -Y).
// Origine : centre du fond de la batterie, posé sur le bac (z = 0).
// Toutes les pièces sont modélisées en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

// ---------- batterie 12 V 60 Ah, format L2 (242 × 175 × 190)
DC_BL = 242;  DC_BW = 175;          // longueur (X), largeur (Y)
DC_BH = 158;                        // haut du bac
DC_LH = 175;                        // haut du couvercle
DC_PZ = 168;                        // fond des logements de bornes
// polarité 0 (la plus courante en Europe pour une L2) : bornes vers soi (côté -Y), + à droite, donc vers +X
DC_POS = [ 90, -57];                // borne + (avant, côté démarreur)
DC_NEG = [-90, -57];                // borne -
// ---------- alternateur et démarreur (repère local : z = axe vers le nez, côté -Y monde ; y local = haut)
DC_ALT = [ 70, -235, 125];          // face arrière du palier arrière
DC_STR = [ 80, -190, -80];          // face arrière de la carcasse
module dc_axe_y(p) translate(p) rotate([90,0,0]) children();     // local z -> -Y monde, local y -> +Z

// ============================================================ BATTERIE
module dc_batterie_bac() {
    linear_extrude(height=DC_BH) rrect(DC_BL, DC_BW, 6);
    linear_extrude(height=10) rrect(DC_BL, DC_BW + 12, 4);                    // rebord de bridage (B13)
    for (s=[-1,1], y=[-55:22:55]) translate([s*(DC_BL/2 + 1), y, DC_BH/2]) cube([3, 6, DC_BH - 30], center=true);  // nervures
}
module dc_batterie_couvercle() difference() {
    translate([0,0,DC_BH - eps]) linear_extrude(height=DC_LH - DC_BH) rrect(DC_BL + 2, DC_BW + 2, 7);
    // logements des bornes
    for (p=[DC_POS, DC_NEG]) translate([p[0] + sign(p[0])*15, p[1] - 15, DC_PZ]) linear_extrude(height=20) rrect(70, 60, 8);
    // gorge de la poignée et des barrettes de bouchons
    translate([0, 66, DC_LH - 3]) linear_extrude(height=5) rrect(226, 22, 4);
    for (s=[-1,1]) translate([s*65, 22, DC_LH - 2]) linear_extrude(height=5) rrect(104, 34, 5);
    // signes + et -
    translate([DC_POS[0] - sign(DC_POS[0])*32, DC_POS[1] + 34, DC_LH - 1]) linear_extrude(height=2) { square([14, 3.5], center=true); square([3.5, 14], center=true); }
    translate([DC_NEG[0] - sign(DC_NEG[0])*32, DC_NEG[1] + 34, DC_LH - 1]) linear_extrude(height=2) square([14, 3.5], center=true);
}
module dc_batterie_bouchons() for (s=[-1,1]) translate([s*65, 22, DC_LH - 2]) {
    linear_extrude(height=2.5) rrect(102, 32, 4.5);                               // barrette
    for (x=[-34, 0, 34]) translate([x, 0, 2.5 - eps]) difference() {
        cylinder(r=11, h=3, $fn=40);
        translate([0,0,1.8]) cube([16, 2.4, 3], center=true);                       // fente de dévissage
    }
}
module dc_batterie_poignee() translate([0, 66, DC_LH - 2.5]) {
    linear_extrude(height=4) difference() { rrect(218, 16, 6); rrect(196, 6, 2); }   // anse rabattue
    for (s=[-1,1]) translate([s*112, 0, 0]) cylinder(r=6, h=6, $fn=24);           // pivots
}
module dc_batterie_bornes() {
    translate([DC_POS[0], DC_POS[1], DC_PZ - eps]) cylinder(r1=10.6, r2=9.75, h=22, $fn=48);   // borne + Ø 19,5
    translate([DC_NEG[0], DC_NEG[1], DC_PZ - eps]) cylinder(r1=9.8, r2=8.95, h=22, $fn=48);    // borne - Ø 17,9
    for (p=[DC_POS, DC_NEG]) translate([p[0], p[1], DC_PZ - eps]) cylinder(r=14, h=2.5, $fn=48); // embase
}
module dc_batterie_etiquette() translate([0, -DC_BW/2 + eps, 88]) rotate([90,0,0])
    linear_extrude(height=1.2) rrect(190, 112, 6);
module dc_batterie_marquage() translate([0, -DC_BW/2 - 1.2 + eps, 22]) rotate([90,0,0]) linear_extrude(height=0.8) {
    translate([0, 70]) text("START·STOP AGM", size=11, font="Liberation Sans:style=Bold", halign="center", valign="center", $fn=8);
    translate([0, 46]) text("12V  60Ah  640A (EN)", size=12, font="Liberation Sans:style=Bold", halign="center", valign="center", $fn=8);
    translate([-60, 22]) square([120, 3]);
}

// ============================================================ BAC (SUPPORT) DE BATTERIE ET BRIDE
module dc_support_batterie() {
    difference() {
        union() {
            translate([0,0,-6]) linear_extrude(height=6) rrect(DC_BL + 16, DC_BW + 26, 10);
            translate([0,0,-eps]) linear_extrude(height=26) difference() {
                rrect(DC_BL + 16, DC_BW + 26, 10); rrect(DC_BL + 8, DC_BW + 18, 6);
                translate([DC_BRIDE[0], DC_BRIDE[1] - 8]) square([64, 20], center=true);
            }
            for (x=[-90:45:90]) translate([x, 0, -14]) cube([4, DC_BW + 10, 16], center=true);           // nervures sous le fond
            for (x=[-1,1], y=[-1,1]) translate([x*105, y*75, -40]) cylinder(r=11, h=34, $fn=32);         // pieds
            translate([DC_BRIDE[0], DC_BRIDE[1] - 7, -6]) cylinder(r=14, h=6, $fn=32);                       // bossage de la vis de bride
        }
        for (x=[-1,1], y=[-1,1]) translate([x*105, y*75, -41]) cylinder(r=4.5, h=40, $fn=20);
        for (x=[-60, 60], y=[-40, 40]) translate([x, y, -10]) cylinder(r=5, h=10, $fn=20);                 // purges
        translate([DC_BRIDE[0], DC_BRIDE[1] - 7, -20]) cylinder(r=4.05, h=30, $fn=20);                       // trou taraudé M8
    }
}
DC_BRIDE = [0, -DC_BW/2 - 6];       // bride de pied sur le rebord B13, côté -Y
module dc_bride() translate([DC_BRIDE[0], DC_BRIDE[1], 0]) difference() {     // patin de bridage en acier embouti
    union() {
        translate([0, -7, 0]) linear_extrude(height=19) rrect(56, 12.8, 4);         // talon, devant le rebord
        translate([0, -3.8, 10]) linear_extrude(height=9) rrect(56, 19.2, 3);     // bec qui appuie sur le rebord
    }
    translate([0, -7, -1]) cylinder(r=4.4, h=30, $fn=24);
    for (x=[-18, 18]) translate([x, -3, 19 + 0.6]) rotate([90,0,0]) cylinder(r=2, h=22, center=true, $fn=12);   // nervures embouties
}
module dc_bride_vis() translate([DC_BRIDE[0], DC_BRIDE[1] - 7, 0]) {            // vis M8 + rondelle
    translate([0,0,-12]) cylinder(r=4, h=32, $fn=20);
    translate([0,0,19]) cylinder(r=8, h=1.6, $fn=32);
    translate([0,0,20.6 - eps]) hex(13, 5.5);
}

// ============================================================ COSSE DE BATTERIE (+)
module dc_collier_borne(p, r) translate([p[0], p[1], 0]) difference() {
    union() {
        translate([0,0,DC_PZ + 4]) cylinder(r=r + 4, h=16, $fn=48);
        translate([-4, -r - 2, DC_PZ + 4]) cube([8, 2*r + 4, 16]);
        translate([-12, r, DC_PZ + 7.1]) cube([24, 12, 12]);                         // oreilles de serrage
        translate([-9, -r - 28, DC_PZ + 4]) cube([18, 30, 5]);                     // patte vers le câble
    }
    translate([0,0,DC_PZ]) cylinder(r1=r + 0.9, r2=r, h=30, $fn=48);
    translate([-1, 0, DC_PZ]) cube([2, r + 20, 30]);                             // fente de serrage
}
module dc_cosse_positive() {
    dc_collier_borne(DC_POS, 9.75);
    // boulon de serrage, écrou et goujon de câble
    translate([DC_POS[0], DC_POS[1] + 9.75 + 6, DC_PZ + 12]) rotate([0,90,0]) {
        translate([0,0,-16]) hex(10, 4); translate([0,0,-12]) cylinder(r=3, h=26, $fn=16); translate([0,0,12]) hex(10, 5);
    }
    translate([DC_POS[0], DC_POS[1] - 24, DC_PZ + 9 - eps]) { cylinder(r=4, h=12, $fn=20); translate([0,0,8]) hex(13, 6); }
}
module dc_capuchon_2d(g) hull() { translate([0, -24]) circle(13 + g, $fn=40); circle(17 + g, $fn=48); translate([0, 14]) circle(21 + g, $fn=48); }
module dc_cosse_capuchon() translate([DC_POS[0], DC_POS[1], DC_PZ + 7.1]) difference() {   // cache-borne rouge, posé sur le couvercle
    linear_extrude(height=18) dc_capuchon_2d(0);
    translate([0,0,-1]) linear_extrude(height=17) dc_capuchon_2d(-1.6);
    translate([6, -24, 3.4]) rotate([0,90,0]) cylinder(r=8.5, h=20, $fn=24);              // sortie du câble
}

// ============================================================ CAPTEUR DE BATTERIE (IBS) sur la borne -
module dc_ibs_collier() dc_collier_borne(DC_NEG, 8.95);
module dc_ibs_boitier() translate([DC_NEG[0], DC_NEG[1], 0]) {
    difference() {
        translate([0, -46, DC_PZ + 16]) rbox([38, 50, 26], 3);
        translate([0, -46, DC_PZ + 30]) linear_extrude(height=2) rrect(26, 36, 3);    // marquage en creux
    }
    translate([0, -36, DC_PZ + 27]) rotate([0,90,0]) linear_extrude(height=34, center=false) rrect(14, 18, 3);  // connecteur 2 voies (vers +X)
    translate([0, -78, DC_PZ + 9]) cylinder(r=4, h=16, $fn=20);                       // goujon de masse
}

// ============================================================ CÂBLES DE BATTERIE
DC_CTY = 66.2;                      // entraxe démarreur / contacteur
DC_B30 = DC_STR + [-14, -32, DC_CTY + 8];    // pied du goujon « 30 » du contacteur (goujon orienté +Y)
module dc_oeillet_debout(p) translate(p) rotate([0,-90,0]) rotate([90,0,0]) children();   // œillet sur goujon // Y, fût vers +Z
module dc_oeillet(p, a=0) translate(p) rotate([0,0,a]) difference() {          // cosse à œillet sertie, à plat
    union() { cylinder(r=9, h=3, $fn=32); translate([0, -6, 0]) cube([22, 12, 3]); translate([22, 0, 1.5]) rotate([0,90,0]) cylinder(r=7, h=14, $fn=24); }
    translate([0,0,-1]) cylinder(r=4.3, h=5, $fn=20);
}
module dc_cable_positif() pipe([[DC_POS[0] + 36, DC_POS[1] - 24, DC_PZ + 10.5], [DC_BL/2 + 19, -80, DC_PZ - 3], [DC_BL/2 + 19, -84, 60],
                                 [110, -150, 62], [DC_B30[0], DC_B30[1] + 1.5, 62], [DC_B30[0], DC_B30[1] + 1.5, DC_B30[2] + 36]], 7.5, 18);   // arrive d'aplomb dans le fût
module dc_cable_alternateur() pipe([[DC_ALT[0] - 30, DC_ALT[1] + 12, DC_ALT[2] - 46], [DC_ALT[0] - 30, DC_ALT[1] + 12, 50],
                                    [14, DC_B30[1] + 4.5, 20], [12, DC_B30[1] + 4.5, DC_B30[2]], [DC_B30[0] - 36, DC_B30[1] + 4.5, DC_B30[2]]], 5, 16);
module dc_cable_negatif() pipe([[DC_NEG[0] - 36, DC_NEG[1] - 78, DC_PZ + 10.5], [-DC_BL/2 - 21, -130, 150], [-DC_BL/2 - 21, -125, 30],
                                 [-DC_BL/2 - 19, -114, -27.5]], 7.5, 18);              // descend par la face arrière
// cosses à œillet, par câble
module dc_cosses_positif() {
    dc_oeillet([DC_POS[0], DC_POS[1] - 24, DC_PZ + 9], 0);                               // sur le goujon de la cosse +
    dc_oeillet_debout(DC_B30 + [0, 3, 0]) dc_oeillet([0,0,0], 0);                        // borne « 30 » du contacteur
}
module dc_cosses_charge() {
    translate(DC_B30 + [0, 6.02, 0]) rotate([90,0,0]) dc_oeillet([0,0,0], 180);          // borne « 30 », fût vers -X
    translate([DC_ALT[0] - 30, DC_ALT[1] + 10.5, DC_ALT[2] - 10]) rotate([-90,0,0]) dc_oeillet([0,0,0], 90);   // borne B+
}
module dc_cosses_masse() {
    dc_oeillet([DC_NEG[0], DC_NEG[1] - 78, DC_PZ + 9], 180);                             // sur le goujon de l'IBS
    translate([-DC_BL/2 - 19, -78, -29]) dc_oeillet([0,0,0], -90);                       // point de masse caisse
}

// ============================================================ ALTERNATEUR
// paliers : coquille tournée unique, ouïes taillées par 4 outils extrudés d'un seul tenant (rapide en CGAL)
module dc_alt_ouies(z0, h, n, w) translate([0,0,z0]) linear_extrude(height=h) difference() {
    union() for (k=[0:n-1]) rotate(k*360/n) translate([62, 0]) square([30, w], center=true);
    circle(49, $fn=fn_mid);
}
module dc_alt_fenetres(z0, h, n, a) translate([0,0,z0]) linear_extrude(height=h)
    for (k=[0:n-1]) rotate(k*360/n) arc2d(30, 52, -a, a, 8);
module dc_alt_carter() dc_axe_y(DC_ALT) {
    difference() {
        union() {
            rotate_extrude($fn=fn_mid) polygon([                                  // palier arrière + palier avant (coquilles)
                [10, 0], [57, 0], [62, 5], [62, 56], [50, 56], [50, 5], [10, 5]]);
            rotate_extrude($fn=fn_mid) polygon([
                [50, 86], [62, 86], [62, 131], [57, 136], [18, 136], [18, 144], [14, 144], [14, 131], [50, 131]]);
            // pattes de fixation : axe de pivot en bas, tendeur en haut
            hull() { translate([0, -74, 0]) cylinder(r=11, h=56, $fn=32); translate([0, -50, 0]) cylinder(r=14, h=56, $fn=32); }
            hull() { translate([0, -74, 86]) cylinder(r=11, h=50, $fn=32); translate([0, -50, 86]) cylinder(r=14, h=50, $fn=32); }
            hull() { translate([0, 76, 100]) cylinder(r=10, h=26, $fn=32); translate([0, 52, 100]) cylinder(r=14, h=26, $fn=32); }
        }
        dc_alt_ouies(19, 22, 18, 7);
        dc_alt_ouies(104, 22, 16, 9);
        dc_alt_fenetres(-1, 7, 8, 14);
        dc_alt_fenetres(130, 7, 6, 20);
        for (z=[-1, 85]) translate([0, -74, z]) cylinder(r=5.2, h=60, $fn=24);              // perçages des pattes
        translate([0, 76, 99]) cylinder(r=4.2, h=30, $fn=20);
        translate([-6, 20, -1]) linear_extrude(height=7) rrect(24.4, 14.4, 2);                       // passage du porte-balais
    }
    // rotor, ventilateurs internes et bagues collectrices
    translate([0,0,17]) cylinder(r=46, h=113, $fn=fn_mid);
    translate([0,0,10.2]) cylinder(r=16.9, h=7, $fn=48);
    translate([0,0,5 - eps]) cylinder(r=12, h=6, $fn=48);
}
module dc_alt_stator() dc_axe_y(DC_ALT) translate([0,0,56 - eps]) rotate_extrude($fn=fn_hi)      // paquet de tôles
    polygon(concat([[50, 0], [65, 0]], [for (z=[5:5:25]) each [[65, z], [64.2, z + 0.4], [65, z + 0.8]]], [[65, 30 + 2*eps], [50, 30 + 2*eps]]));
module dc_alt_bplus() dc_axe_y(DC_ALT) translate([-30, -10, 0]) mirror([0,0,1]) {                 // borne B+ (M8) et capuchon
    cylinder(r=9, h=10, $fn=32); translate([0,0,10 - eps]) cylinder(r=4, h=16, $fn=20); translate([0,0,14]) hex(13, 6);
}
module dc_poulie_alternateur() dc_axe_y(DC_ALT) translate([0,0,144]) {
    rotate_extrude($fn=fn_hi) polygon(concat(                                                       // poulie Poly-V 6 gorges
        [[8.6, 0], [26, 0], [26, 2]],
        [for (i=[0:11]) [(i%2==0) ? 28.2 : 26, 3 + i*1.8]],
        [[26, 26], [26, 28], [12, 28], [12, 31], [8.6, 31]]));
}
module dc_poulie_alternateur_cache() dc_axe_y(DC_ALT) translate([0,0,144 + 28 - eps]) difference() {     // cache de roue libre
    rcyl(19, 9, 3, fn_mid); translate([0,0,7]) cylinder(r=7, h=4, $fn=6);
}
module dc_regulateur() dc_axe_y(DC_ALT) mirror([0,0,1]) translate([4, 20, -eps]) {         // boîtier plastique et connecteur
    linear_extrude(height=16) rrect(56, 44, 5);
    for (x=[-18, 18]) translate([x, -12, 16 - eps]) cylinder(r=4, h=4, $fn=20);                    // vis de fixation
    translate([0, 22 - eps, 8]) rotate([-90,0,0]) difference() {                                    // connecteur 2 voies
        linear_extrude(height=16) rrect(26, 14, 2.5);
        translate([0,0,4]) linear_extrude(height=14) rrect(22, 10, 2);
    }
    translate([-10, 0, -10]) linear_extrude(height=10 + eps) rrect(24, 14, 2);                     // porte-balais (côté bague collectrice)
}
module dc_regulateur_radiateur() dc_axe_y(DC_ALT) mirror([0,0,1]) translate([4, 20, 16 - eps]) {   // dissipateur alu
    linear_extrude(height=2) rrect(44, 34, 3);
    for (k=[0:5]) translate([-17.5 + k*7, 0, 2 - eps]) linear_extrude(height=8) square([2, 30], center=true);
}
module dc_regulateur_balais() dc_axe_y(DC_ALT) mirror([0,0,1]) translate([4, 20, 0])               // 2 balais carbone
    for (x=[-16, -4]) translate([x - 3, -3, -16]) cube([6, 6, 6 + eps]);

// ============================================================ DÉMARREUR
module dc_demarreur() dc_axe_y(DC_STR) {
    // capot arrière (palier de collecteur) et tirants
    translate([0,0,-14]) rcyl(36, 16, 5, fn_mid);
    for (a=[45, 225]) rotate(a) translate([30, 0, -18]) { cylinder(r=5, h=6, $fn=6); }
    // carcasse (inducteur)
    rotate_extrude($fn=fn_hi) polygon([[0,0],[40,0],[40,6],[39.2,6.7],[40,7.5],[40,92.5],[39.2,93.3],[40,94],[40,100],[0,100]]);
}
module dc_demarreur_nez() dc_axe_y(DC_STR) difference() {
    union() {
        translate([0,0,100 - eps]) linear_extrude(height=12) hull() {                               // bride de fixation
            circle(46, $fn=fn_mid); for (s=[-1,1]) translate([s*62, -8]) circle(14, $fn=32);
        }
        translate([0,0,112 - eps]) cylinder(r1=44, r2=30, h=30, $fn=fn_mid);
        translate([0,0,142 - eps]) cylinder(r=27, h=36, $fn=fn_mid);
        hull() { translate([0, DC_CTY, 104]) cylinder(r=29, h=34, $fn=fn_mid); translate([0, 20, 104]) cylinder(r=30, h=34, $fn=fn_mid); }   // logement du contacteur
    }
    for (s=[-1,1]) translate([s*62, -8, 99]) cylinder(r=5.5, h=14, $fn=24);
    translate([0,0,120]) cylinder(r=21, h=60, $fn=fn_mid);
    translate([0,0,95]) cylinder(r=6.2, h=40, $fn=24);                                              // passage de l'arbre
    translate([-40, -60, 146]) cube([80, 50, 28]);                                                 // fenêtre du pignon (côté couronne)
    translate([0, DC_CTY, 75]) cylinder(r=26.1, h=71, $fn=fn_mid);                                      // alésage du contacteur
}
module dc_lanceur() dc_axe_y(DC_STR) {
    translate([0,0,122]) cylinder(r=19, h=24, $fn=fn_mid);                                         // roue libre
    translate([0,0,146 - eps]) linear_extrude(height=24) difference() {                             // pignon 10 dents
        polygon([for (i=[0:39]) let(a=i*9, r=(i%4==0 || i%4==1) ? 16 : 12.2) [r*cos(a + ((i%4==1 || i%4==2) ? -1.5 : 1.5)), r*sin(a + ((i%4==1 || i%4==2) ? -1.5 : 1.5))]]);
        circle(6, $fn=24);
    }
    translate([0,0,100]) cylinder(r=6, h=82, $fn=24);                                              // arbre cannelé
}
module dc_contacteur() dc_axe_y(DC_STR) translate([0, DC_CTY, 50]) {
    cylinder(r=26, h=96, $fn=fn_mid);
    translate([0,0,-12]) cylinder(r=24, h=12 + eps, $fn=fn_mid);
}
module dc_contacteur_couvercle() dc_axe_y(DC_STR) translate([0, DC_CTY, 50]) {
    translate([0,0,-18]) cylinder(r=25, h=8, $fn=fn_mid);                                          // couvercle bakélite
    // goujons « 30 » (batterie, M8) et « 45 » (moteur, M6), cosse « 50 » (commande)
    translate([-14, 8, -38]) { cylinder(r=4, h=20 + eps, $fn=20); translate([0,0,10]) hex(13, 4); }
    translate([14, 8, -28]) { cylinder(r=3, h=10 + eps, $fn=20); hex(10, 3.5); }
    translate([0, -14, -22.9]) cube([6.3, 1, 10], center=true);
}
module dc_contacteur_tresse() dc_axe_y(DC_STR) hull() {                                            // barrette cuivre « 45 » vers l'inducteur
    translate([14, DC_CTY + 8, 28.8]) sphere(r=3, $fn=12); translate([14, 38.5, 28.8]) sphere(r=3, $fn=12);
}
