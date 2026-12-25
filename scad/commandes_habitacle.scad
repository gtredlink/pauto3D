// Thème COMMANDES D'HABITACLE — commodos, contacteur tournant d'airbag, bouton de démarrage (ou contacteur à clé en
// variante), interrupteurs de feux de détresse, de lève-vitre et de rétroviseurs, boîte à fusibles et relais, avertisseur.
// Toutes motorisations. Volant, colonne, planche de bord, garniture de porte conducteur et traverse avant en contexte.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut, origine au sol à l'aplomb de
// l'essieu avant. Conduite à gauche : le conducteur est du côté +Y. Unités : mm.
// L'avertisseur est à sa vraie place, derrière le bouclier avant : la scène est donc longue.
// Géométrie représentative des familles, sans référence de produit. L'éclaté est fait par le visualiseur.
include <common.scad>

CH_VOL   = [-1250, 370, 950];                  // centre du volant
CH_COL_A = 25;                                 // inclinaison de la colonne
CH_D     = [cos(CH_COL_A), 0, -sin(CH_COL_A)]; // axe de colonne, vers l'avant
CH_PB_X  = -1110;                              // face de la planche de bord (côté conducteur)
CH_PB_YE = 700;                                // bout gauche de la planche (côté porte)
CH_PORTE_Y = 735;                              // face intérieure de la garniture de porte

module ch_col(d) translate(CH_VOL + CH_D * d) rotate([0, 90 + CH_COL_A, 0]) children();   // +Z local = axe colonne vers l'avant ; +X local = vers le haut/arrière
module ch_embase(w=16, h=20, L=16) rotate([0, 90, 0]) {                                   // connecteur creux ouvert vers +X local
    linear_extrude(height=L) difference() { rrect(h, w, 2.5); rrect(h - 4, w - 4, 1.5); }
    linear_extrude(height=3) rrect(h, w, 2.5);
}

// ============================================================ CONTACTEUR TOURNANT D'AIRBAG (ressort spiral)
module ch_contacteur_tournant() ch_col(34) {
    difference() { cylinder(r=72, h=22, $fn=72); translate([0, 0, -1]) cylinder(r=24, h=24, $fn=40); }
    translate([0, 0, -5]) difference() { cylinder(r=40, h=5 + eps, $fn=48); translate([0, 0, -1]) cylinder(r=24, h=8, $fn=40); }   // rotor côté volant
    translate([30, 0, -9]) cube([14, 22, 8], center=true);                                    // fiche vers le coussin d'airbag
    translate([-62, 0, 26]) rotate([0, 0, 180]) ch_embase(18, 14, 14);                        // connecteur vers le faisceau
    translate([62, 26, 11]) rotate([0, 0, 30]) cube([10, 4, 18], center=true);                // index de centrage
}

// ============================================================ COMMODOS (sur le support, derrière le contacteur tournant)
module ch_commodo(g) ch_col(62) {                                // g = 1 : gauche (éclairage, clignotants), -1 : droite (essuie-glace)
    translate([0, g*62, 18]) rbox([60, 44, 36], 6, 8);                                        // boîtier
    hull() { translate([0, g*84, 18]) rotate([90, 0, 0]) cylinder(r=9, h=4, center=true, $fn=24);
             translate([-20, g*230, 30]) rotate([90, 0, 0]) cylinder(r=7, h=4, center=true, $fn=24); }   // manette
    translate([-20, g*231.9, 30]) rotate([g > 0 ? -90 : 90, 0, 0]) rcyl(13, 48, 4);            // bague rotative et embout
    translate([26, g*62, 18]) rotate([0, 0, 0]) ch_embase(14, 12, 12);                       // connecteur
}
module ch_commodo_support() ch_col(56) difference() {
    union() { cylinder(r=39.9, h=40, $fn=56); translate([0, 0, 20]) cube([40, 80, 40], center=true); }
    translate([0, 0, -1]) cylinder(r=24, h=42, $fn=40);
}

// ============================================================ BOUTON DE DÉMARRAGE (monté) / CONTACTEUR À CLÉ (variante)
CH_START = [CH_PB_X, 160, 860];
module ch_bouton_demarrage() translate(CH_START) {
    rotate([0, -90, 0]) { cylinder(r=22, h=4, $fn=48); translate([0, 0, 4 - eps]) cylinder(r=17, h=8, $fn=48); }   // enjoliveur et bouton
    translate([30, 0, 0]) rotate([0, 90, 0]) cylinder(r=19, h=30, $fn=40);                    // corps dans la planche
    translate([60, 0, 0]) ch_embase(14, 16, 14);
    translate([0, 0, 0]) rotate([0, 90, 0]) cylinder(r=19, h=30 + eps, $fn=40);
}
module ch_contacteur_cle() ch_col(150) {
    translate([30, -60, 0]) rotate([90, 0, 0]) {
        cylinder(r=17, h=55, $fn=40);                                                          // barillet et antivol
        translate([0, 0, 55 - eps]) cylinder(r=21, h=6, $fn=40);                               // collerette
        translate([0, 0, 61 - eps]) linear_extrude(height=20) rrect(8, 24, 3);                 // clé
        translate([0, 0, 79]) rotate([0, 90, 0]) linear_extrude(height=6, center=true) rrect(34, 40, 10);
    }
    translate([30, -10, 0]) rotate([90, 0, 0]) cylinder(r=14, h=55, center=true, $fn=32);    // contacteur électrique arrière
    translate([30, 25, 0]) rotate([0, 0, 90]) ch_embase(16, 14, 12);
}

// ============================================================ INTERRUPTEUR DE FEUX DE DÉTRESSE (console centrale)
CH_DET = [CH_PB_X, 0, 900];
module ch_detresse() translate(CH_DET) {
    rotate([0, -90, 0]) linear_extrude(height=10) rrect(26, 40, 5);                            // touche
    rotate([0, 90, 0]) linear_extrude(height=30) rrect(22, 34, 3);                             // corps dans la planche
    translate([-10.5, 0, 0]) rotate([0, -90, 0]) linear_extrude(height=1) difference() {      // triangle en relief
        polygon([[-8, -9], [8, 0], [-8, 9]]); offset(r=-2) polygon([[-8, -9], [8, 0], [-8, 9]]);
    }
    translate([30 - eps, 0, 0]) ch_embase(14, 12, 12);
}

// ============================================================ BOÎTE À FUSIBLES ET RELAIS (bout de planche, côté porte)
CH_BF = [-1000, CH_PB_YE, 720];                   // centre de la face de la platine (vers +Y)
function ch_fus_pos(i, j) = [CH_BF[0] - 75 + i*15, CH_BF[1], CH_BF[2] + 30 - j*22];   // 11 × 3 fusibles mini
module ch_boite_fusibles() translate(CH_BF) difference() {
    union() {
        translate([0, -45, 0]) rbox([200, 90, 160], 6, 8);                                     // boîtier dans la planche
        translate([0, -2, 0]) rotate([-90, 0, 0]) linear_extrude(height=4) rrect(206, 166, 8); // platine
    }
    for (i=[0:10], j=[0:2]) translate([-75 + i*15, 0, 28 - j*22]) cube([10.2, 14, 1.2], center=true);    // alvéoles des fusibles mini
    for (k=[0:1]) translate([50 + k*34, 1, -45]) cube([20.2, 4.4, 20.2], center=true);         // socles de relais
}
module ch_boite_couvercle() translate(CH_BF + [0, 2, 0]) rotate([-90, 0, 0]) difference() {                                       // trappe à jupe
    linear_extrude(height=32) rrect(214, 174, 12); translate([0, 0, -1]) linear_extrude(height=30) rrect(206, 166, 9);
}
module ch_fusibles_mini() for (i=[0:10], j=[0:2]) translate(ch_fus_pos(i, j)) {
    translate([0, 5, 0]) cube([10.9, 6, 16], center=true);                                    // corps transparent coloré
    for (s=[-1, 1]) translate([s*3.6, -1.9, -2]) cube([2.6, 8, 0.8], center=true);              // lames engagées
}
module ch_fusibles_maxi() for (k=[0:1]) translate([CH_BF[0] - 70 + k*36, CH_BF[1] + 7, CH_BF[2] - 50]) cube([29, 10, 34], center=true);
module ch_relais() for (k=[0:1]) translate([CH_BF[0] + 50 + k*34, CH_BF[1] + 15, CH_BF[2] - 45]) {
    rbox([28, 26, 28], 2, 8);
    translate([0, -14, 0]) cube([20, 4, 20], center=true);
}

// ============================================================ INTERRUPTEURS DE PORTE (accoudoir conducteur)
CH_PAV = [-1450, CH_PORTE_Y - 45, 720];          // pavé de commandes, dessus de l'accoudoir
module ch_leve_vitre() translate(CH_PAV) {
    translate([0, 0, 0]) linear_extrude(height=6) rrect(150, 60, 10);                          // platine
    for (k=[0:3]) translate([-55 + k*32, -6, 6 - eps]) hull() { cube([22, 30, 1], center=true); translate([4, 0, 9]) cube([14, 26, 2], center=true); }   // basculeurs
    translate([0, 0, -30]) linear_extrude(height=30 + eps) rrect(130, 44, 6);                  // boîtier
    translate([-20, 0, -30 + eps]) rotate([0, 90, 0]) ch_embase(16, 12, 14);
}
module ch_retro_inter() translate(CH_PAV + [98, 0, 0]) {
    linear_extrude(height=6) rrect(44, 50, 8);
    translate([0, 0, 6 - eps]) cylinder(r=14, h=6, $fn=40);                                    // joystick
    translate([0, 0, 12 - eps]) cylinder(r1=12, r2=9, h=4, $fn=40);
    translate([0, 14, 10]) cube([12, 8, 10], center=true);                                     // sélecteur gauche / droite
    translate([0, 0, -26]) linear_extrude(height=26 + eps) rrect(36, 40, 5);
}

// ============================================================ AVERTISSEUR SONORE (derrière le bouclier, sur la traverse)
CH_KL = [776, -420, 430];
module ch_klaxon1(s) {                                            // escargot, membrane vers -X (axe local)
    rotate([0, 90, 0]) {
        cylinder(r=45*s, h=28, $fn=56);                                                         // caisson et membrane
        translate([0, 0, 28 - eps]) cylinder(r=20*s, h=8, $fn=40);
    }
    translate([-6, 0, 0]) rotate([0, 90, 0]) rotate_extrude(angle=270, $fn=48) translate([28*s, 0]) circle(8*s, $fn=16);   // pavillon enroulé
    translate([20, 0, (25*s + 65) / 2]) cube([6, 22, 65 - 25*s], center=true);                   // patte jusqu'au support
    translate([28 - eps, 0, -30*s]) ch_embase(12, 10, 14);
}
module ch_avertisseurs() {                                        // pavillons vers l'avant (+X)
    translate(CH_KL) rotate([0, 0, 180]) ch_klaxon1(1);
    translate(CH_KL + [0, 120, 0]) rotate([0, 0, 180]) ch_klaxon1(0.85);
}

// ============================================================ CONTEXTE
module ch_volant() {
    translate(CH_VOL) rotate([0, 90 + CH_COL_A, 0]) {
        rotate_extrude($fn=72) translate([185, 0]) circle(14, $fn=20);
        difference() { translate([0, 0, -30]) cylinder(r=80, h=59, $fn=48);                    // moyeu et coussin d'airbag
                       translate([30, 0, 26]) cube([14.2, 22.2, 10.2], center=true); }        // logement de la fiche du contacteur tournant
        for (a=[90, 180, 270]) rotate(a) translate([0, -14, -10]) cube([180, 28, 14]);
    }
    ch_col(12) cylinder(r=22, h=24, $fn=32);
    ch_col(96) cylinder(r=22, h=500, $fn=32);
    ch_col(96) difference() { translate([25, 0, 120]) rbox([110, 120, 240], 16, 8); translate([0, 0, -1]) cylinder(r=23, h=300, $fn=32); }   // carénage
}
module ch_planche() {
    difference() {
        hull() {
            translate([CH_PB_X + 250, -700, 640]) cube([300, 2*CH_PB_YE, 320]);
            translate([CH_PB_X, -700, 700]) cube([10, 2*CH_PB_YE, 220]);
        }
        translate(CH_VOL + CH_D*150) rotate([0, 90 + CH_COL_A, 0]) cylinder(r=80, h=400, $fn=40);   // passage de colonne
        translate(CH_START + [-1, 0, 0]) rotate([0, 90, 0]) cylinder(r=19.1, h=90, $fn=40);             // logement du bouton de démarrage
        translate(CH_DET + [-1, 0, 0]) rotate([0, 90, 0]) linear_extrude(height=60) rrect(22.2, 34.2, 3);   // logement de l'interrupteur de détresse
        translate([CH_BF[0], CH_BF[1], CH_BF[2]]) cube([206.4, 5, 166.4], center=true);                // feuillure de la platine
        translate([CH_BF[0], CH_BF[1] - 45, CH_BF[2]]) cube([204, 92, 164], center=true);            // logement de la boîte à fusibles
    }
    translate([CH_PB_X + 150, -150, 520]) cube([260, 300, 200]);                                    // console centrale
}
module ch_porte() {
    translate([-2000, CH_PORTE_Y, 450]) cube([880, 8, 262]);                                        // garniture, arrêtée sous les commandes pour les laisser visibles
    translate(CH_PAV + [0, 0, -40]) difference() {                                                  // accoudoir et logements des interrupteurs
        cube([300, 90, 80], center=true);
        translate([0, 0, 17.5]) cube([130.4, 44.4, 55], center=true);
        translate([98, 0, 25]) cube([36.4, 40.4, 40], center=true);
    }
}
module ch_traverse() {
    translate([700, -620, 380]) cube([24, 1240, 100]);
    translate([700, CH_KL[1] - 30, 495]) cube([80, 180, 10]);                                      // support d'avertisseurs
    translate([700, CH_KL[1] - 30, 480 - eps]) cube([24, 180, 15 + 2*eps]);
}
