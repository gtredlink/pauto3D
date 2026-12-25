// Thème ONDULEUR ET CONVERTISSEUR DC/DC — électronique de puissance du véhicule électrique.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au sol, à l'aplomb de
// l'essieu avant. Unités : mm.
// Implantation (comme la scène vehicule_ev) : onduleur de traction vissé sur le groupe moto-réducteur, entre les
// roues avant (boîtier 420 × 560 × 140, x de 40 à 460, z de 490 à 630) ; convertisseur DC/DC 12 V à côté, à gauche.
// Selon les constructeurs, l'onduleur est intégré au carter du moteur (« tout-en-un ») ou séparé, et le DC/DC est
// séparé, réuni au chargeur embarqué, ou intégré à l'onduleur.
// Intérieur de l'onduleur : plaque froide (fond du carter) -> modules de puissance (3 demi-ponts IGBT ou SiC) ->
// barre continue feuilletée et condensateur de bus -> barres de phase (avec capteurs de courant) qui descendent vers
// les bornes du moteur -> carte de commande et de pilotage -> couvercle.
// Toutes les pièces sont modélisées en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

// ---------- cotes générales
ELP_C   = [250, -40];                      // centre de l'onduleur (x, y)
ELP_S   = [420, 560];                      // encombrement en plan
ELP_Z0  = 490; ELP_ZT = 630;               // dessous / plan de joint du couvercle
ELP_FLOOR = 512;                           // dessus de la plaque froide
ELP_MODY = [-250, -110, 30];               // modules de puissance (un par phase), y
ELP_MODX = 330;
ELP_CAP = [150, -75];                      // condensateur de bus (x, y)
ELP_DCDC = [480, 380, 580];                // convertisseur DC/DC (centre)
ELP_DCDC_S = [220, 260, 110];

// vis de couvercle (périphérie)
function elp_vis() = concat([for (s=[-1, 1], k=[0:5]) [ELP_C[0] - 180 + k*72, ELP_C[1] + s*(ELP_S[1]/2 - 12)]],
                            [for (s=[-1, 1], k=[0:4]) [ELP_C[0] + s*(ELP_S[0]/2 - 12), ELP_C[1] - 200 + k*100]]);

// ============================================================ CARTER D'ONDULEUR (plaque froide, embases, pattes)
module elp_carter() {
    difference() {
        translate([ELP_C[0], ELP_C[1], ELP_Z0]) linear_extrude(height=ELP_ZT - ELP_Z0) rrect(ELP_S[0], ELP_S[1], 24);
        translate([ELP_C[0], ELP_C[1], ELP_FLOOR]) linear_extrude(height=200) rrect(ELP_S[0] - 16, ELP_S[1] - 16, 18);
        for (y=ELP_MODY) translate([400, y, ELP_Z0 - 1]) linear_extrude(height=40) rrect(30, 40, 6);           // passages des barres de phase
        for (p=elp_vis()) translate([p[0], p[1], ELP_ZT - 20]) cylinder(r=2.6, h=30, $fn=12);
    }
    // nervures extérieures et pattes de fixation sur le carter moteur
    for (k=[-3:3]) translate([ELP_C[0] + k*55, ELP_C[1] - ELP_S[1]/2 - 3, ELP_Z0 + 10]) cube([8, 6, 100]);
    for (x=[-1, 1], y=[-1, 1]) translate([ELP_C[0] + x*(ELP_S[0]/2 + 6), ELP_C[1] + y*(ELP_S[1]/2 - 50), ELP_Z0]) difference() {
        cylinder(r=16, h=18, $fn=28); translate([0, 0, -1]) cylinder(r=6.5, h=20, $fn=16); }
    // embouts de liquide (face avant)
    for (y=[-250, -150]) translate([ELP_C[0] + ELP_S[0]/2 - eps, y, 520]) rotate([0, 90, 0]) {
        cylinder(r=16, h=8, $fn=28); translate([0, 0, 8 - eps]) cylinder(r=12, h=30, $fn=28); translate([0, 0, 28]) cylinder(r1=14.2, r2=12, h=7, $fn=28); }
    // embase haute tension d'entrée (face arrière) et embase basse tension
    translate([ELP_C[0] - ELP_S[0]/2 + eps, 100, 570]) rotate([0, -90, 0]) {
        linear_extrude(height=6) rrect(80, 120, 8); translate([0, 0, 6 - eps]) difference() { linear_extrude(height=28) rrect(56, 96, 8); translate([0, 0, 6]) linear_extrude(height=30) rrect(46, 86, 6); } }
    translate([ELP_C[0] - ELP_S[0]/2 + eps, -180, 575]) rotate([0, -90, 0]) { cylinder(r=20, h=10, $fn=32); translate([0, 0, 10]) difference() { cylinder(r=17, h=18, $fn=32); translate([0,0,4]) cylinder(r=13, h=18, $fn=32); } }
    // embase de sortie haute tension vers le DC/DC (face gauche)
    translate([140, ELP_C[1] + ELP_S[1]/2 - eps, 590]) rotate([-90, 0, 0]) { linear_extrude(height=6) rrect(70, 50, 6); translate([0, 0, 6 - eps]) linear_extrude(height=18) rrect(50, 34, 6); }
    // picots de la plaque froide (visibles par les lumières)
    for (i=[0:5], j=[0:9]) translate([300 + i*14, -320 + j*40, ELP_FLOOR - 4]) cylinder(r=3, h=4 + eps, $fn=8);
}

// ============================================================ COUVERCLE, JOINT, VIS
module elp_couvercle() difference() {
    union() {
        translate([ELP_C[0], ELP_C[1], ELP_ZT + 2]) linear_extrude(height=5) rrect(ELP_S[0], ELP_S[1], 24);
        translate([ELP_C[0], ELP_C[1], ELP_ZT + 7 - eps]) hull() { linear_extrude(height=1) rrect(ELP_S[0] - 60, ELP_S[1] - 60, 20);
                                                                  translate([0, 0, 10]) linear_extrude(height=1) rrect(ELP_S[0] - 90, ELP_S[1] - 90, 16); }
        for (k=[-2:2]) translate([ELP_C[0] + k*60, ELP_C[1], ELP_ZT + 18 - eps]) linear_extrude(height=4) difference() { square([8, ELP_S[1] - 120], center=true);
            translate([-60 - k*60, 120]) square([118, 88], center=true); }                              // nervures interrompues sous l'étiquette
    }
    for (p=elp_vis()) translate([p[0], p[1], ELP_ZT]) cylinder(r=3.2, h=12, $fn=12);
}
module elp_joint() translate([ELP_C[0], ELP_C[1], ELP_ZT]) linear_extrude(height=2) difference() { rrect(ELP_S[0] - 2, ELP_S[1] - 2, 23); rrect(ELP_S[0] - 14, ELP_S[1] - 14, 18); }
module elp_couvercle_vis() for (p=elp_vis()) translate([p[0], p[1], ELP_ZT + 7]) { cylinder(r=5.5, h=1.2, $fn=20); translate([0, 0, 1.2 - eps]) cylinder(r=4.2, h=3.5, $fn=24); }
module elp_etiquette() translate([ELP_C[0] - 60, ELP_C[1] + 120, ELP_ZT + 18]) linear_extrude(height=1) difference() {
    square([110, 80], center=true); translate([0, -7]) offset(r=3) polygon([[0, 26], [-22, -12], [22, -12]]); }

// ============================================================ CARTE DE COMMANDE ET DE PILOTAGE
module elp_carte() translate([ELP_C[0], ELP_C[1], 612]) {
    linear_extrude(height=2) difference() { rrect(ELP_S[0] - 40, ELP_S[1] - 40, 10); for (x=[-1, 1], y=[-1, 1]) translate([x*170, y*240]) circle(3, $fn=12); }
    for (p=[[-120, 150, 40, 40, 4], [-60, 150, 18, 30, 6], [20, 180, 26, 26, 3], [100, -200, 60, 30, 8], [-150, -200, 30, 20, 10], [140, 100, 20, 40, 5]])
        translate([p[0], p[1], 2]) rbox_v([p[2], p[3], p[4]], 1);
    for (y=ELP_MODY) translate([ELP_MODX - ELP_C[0], y - ELP_C[1], 2]) rbox_v([60, 24, 6], 1);               // pilotes de grille
    translate([-ELP_S[0]/2 + 40, -140, -4]) rbox([30, 60, 22], 3);                                            // connecteur vers l'embase basse tension
}
module elp_carte_entretoises() for (x=[-1, 1], y=[-1, 1]) translate([ELP_C[0] + x*170, ELP_C[1] + y*240, ELP_FLOOR]) cylinder(r=5, h=100, $fn=6);

// ============================================================ MODULES DE PUISSANCE (3 demi-ponts)
module elp_modules() for (y=ELP_MODY) translate([ELP_MODX, y, ELP_FLOOR]) {
    linear_extrude(height=4) rrect(110, 120, 6);                                                     // semelle cuivre
    translate([0, 0, 4 - eps]) linear_extrude(height=18) rrect(96, 106, 8);                          // boîtier
    for (s=[-1, 1]) translate([-40, s*24, 22]) cylinder(r=7, h=6, $fn=6);                           // bornes DC
    translate([40, 0, 22]) cylinder(r=7, h=6, $fn=6);                                                 // borne de phase
    for (k=[-2:2]) translate([0, k*12, 22 - eps]) cylinder(r=1, h=14, $fn=6);                        // broches de commande
    for (x=[-1, 1], s=[-1, 1]) translate([x*48, s*52, 0]) cylinder(r=4.5, h=8, $fn=6);
}

// ============================================================ CONDENSATEUR DE BUS CONTINU (film)
module elp_condensateur() translate([ELP_CAP[0], ELP_CAP[1], ELP_FLOOR]) {
    translate([0, 0, 36]) rbox([150, 380, 72], 6);
    for (y=[-120, 0, 120]) for (s=[-1, 1]) translate([66, y + s*24, 72 - eps]) cylinder(r=6, h=s > 0 ? 12 : 18, $fn=6);      // + sur la plaque basse, − sur la plaque haute
    for (x=[-1, 1], y=[-1, 1]) translate([x*82, y*170, 0]) difference() { cylinder(r=9, h=8, $fn=20); translate([0,0,-1]) cylinder(r=3.5, h=10, $fn=12); }
}

// ============================================================ BARRES OMNIBUS, CAPTEURS DE COURANT
module elp_barre_dc() {
    // barre feuilletée + (k = 0) et − (k = 1), de l'embase d'entrée au condensateur et aux modules, sans contact entre elles
    for (k=[0, 1]) {
        translate([0, 0, ELP_FLOOR + 84 + k*6]) linear_extrude(height=3) difference() {
            union() { translate([250, -100]) square([150, 400], center=true); translate([48, 82]) square([132, 36]); }
            if (k == 0) {                                                                     // ajours pour les liaisons de la plaque −
                for (y=ELP_MODY) translate([ELP_MODX - 40, y - 24]) square(20, center=true);
                for (y=[-120, 0, 120]) translate([ELP_CAP[0] + 66, ELP_CAP[1] + y - 24]) circle(10, $fn=24);
                translate([47, 99]) square([10, 20]);
            }
        }
        for (y=ELP_MODY) translate([ELP_MODX - 46, y + (k == 0 ? 24 : -24) - 6, ELP_FLOOR + 28]) cube([12, 12, 56.01 + k*6]);   // pattes vers les bornes DC
        translate([48, k == 0 ? 84 : 102, 558]) cube([4, 14, 38.01 + k*6]);                     // pattes vers l'embase d'entrée
    }
}
module elp_barres_phase() for (y=ELP_MODY) {
    translate([ELP_MODX + 28, y - 12, ELP_FLOOR + 28]) cube([46, 24, 4]);
    translate([ELP_MODX + 70, y - 12, ELP_Z0 - 40]) cube([4, 24, ELP_FLOOR + 32 - ELP_Z0 + 40]);
    translate([ELP_MODX + 72, y, ELP_Z0 - 34]) rotate([0, 90, 0]) difference() { cylinder(r=12, h=4, center=true, $fn=24); cylinder(r=4.5, h=6, center=true, $fn=12); }
}
module elp_capteurs_courant() for (y=ELP_MODY) translate([ELP_MODX + 72, y, ELP_FLOOR + 13]) difference() {
    translate([0, 0, 0]) rbox([30, 46, 26], 4); cube([8, 28, 40], center=true); }

// ============================================================ CONVERTISSEUR DC/DC 12 V
module elp_dcdc() translate(ELP_DCDC) {
    rbox(ELP_DCDC_S, 10, 10);
    for (k=[-4:4]) translate([k*22, 0, ELP_DCDC_S[2]/2 - 1]) rbox_v([8, ELP_DCDC_S[1] - 50, 8], 3);
    for (x=[-1, 1], y=[-1, 1]) translate([x*(ELP_DCDC_S[0]/2 + 10), y*(ELP_DCDC_S[1]/2 - 30), -ELP_DCDC_S[2]/2]) difference() {
        hull() { cylinder(r=12, h=8, $fn=24); translate([-x*16, 0, 0]) cylinder(r=12, h=8, $fn=24); } translate([0,0,-1]) cylinder(r=5, h=10, $fn=12); }
    for (y=[-80, 40]) translate([ELP_DCDC_S[0]/2 - eps, y, -20]) rotate([0, 90, 0]) {                  // embouts de liquide
        cylinder(r=11, h=10, $fn=24); translate([0, 0, 10 - eps]) cylinder(r=8, h=26, $fn=24); translate([0, 0, 26]) cylinder(r1=9.6, r2=8, h=5, $fn=24); }
    translate([-ELP_DCDC_S[0]/2 + eps, -50, 20]) rotate([0, -90, 0]) rbox_v([44, 60, 14], 6);            // embase haute tension
    translate([ELP_DCDC_S[0]/2 - 30, ELP_DCDC_S[1]/2 - eps, 20]) rotate([-90, 0, 0]) {                    // borne de sortie +12 V
        cylinder(r=16, h=16, $fn=32); translate([0, 0, 16]) cylinder(r=5, h=18, $fn=16); }
    translate([-30, ELP_DCDC_S[1]/2 - eps, 20]) rotate([-90, 0, 0]) rbox_v([36, 22, 16], 4);              // connecteur de commande
    translate([0, -ELP_DCDC_S[1]/2 + eps, -30]) rotate([90, 0, 0]) cylinder(r=8, h=12, $fn=6);            // goujon de masse
}
module elp_dcdc_cable12() {
    translate(ELP_DCDC + [ELP_DCDC_S[0]/2 - 30, ELP_DCDC_S[1]/2 + 26, 20]) rotate([-90, 0, 0]) { cylinder(r=13, h=24, $fn=24); }
    pipe([ELP_DCDC + [ELP_DCDC_S[0]/2 - 30, ELP_DCDC_S[1]/2 + 48, 20], ELP_DCDC + [70, 200, 40], [520, 560, 640]], 8, 16);
}

// ============================================================ CÂBLES HAUTE TENSION
module elp_cable_batterie() {
    for (s=[-1, 1]) pipe([[-70, 40 + s*26, 330], [-72, 70 + s*26, 450], [-60, 100 + s*26, 570], [-18, 100 + s*26, 570]], 11, 20);
    translate([-24, 100, 570]) rotate([0, 90, 0]) difference() { linear_extrude(height=54) rrect(64, 104, 10);          // fiche emboîtée sur l'embase
        translate([0, 0, 30]) linear_extrude(height=30) rrect(56.2, 96.2, 8); }
}
module elp_cable_dcdc() {
    pipe([[140, 280, 590], [140, 320, 590], [260, 330, 600], [ELP_DCDC[0] - ELP_DCDC_S[0]/2 - 30, ELP_DCDC[1] - 50, ELP_DCDC[2] + 20]], 7, 16);
    translate([140, 252, 590]) rotate([-90, 0, 0]) difference() { linear_extrude(height=32) rrect(58, 42, 6); translate([0, 0, -1]) linear_extrude(height=13) rrect(50.2, 34.2, 6); }
    translate([ELP_DCDC[0] - ELP_DCDC_S[0]/2 - 18.9, ELP_DCDC[1] - 50, ELP_DCDC[2] + 20]) rotate([0, 90, 0]) linear_extrude(height=24, center=true) rrect(50, 66, 6);
}

// ============================================================ DURITES DE LIAISON (DC/DC -> onduleur)
// bout de durite enfilé sur un embout d'axe +X : p = face de l'embout, l = longueur de l'embout, b = alésage, r = rayon extérieur
module elp_bout(p, l, b, r) translate(p + [l - 24, 0, 0]) rotate([0, 90, 0]) difference() { cylinder(r=r, h=30, $fn=28); translate([0, 0, -1]) cylinder(r=b, h=25, $fn=28); }
ELP_DE = [for (y=[-80, 40]) ELP_DCDC + [ELP_DCDC_S[0]/2, y, -20]];      // embouts du DC/DC (longueur 36)
ELP_OE = [ELP_C[0] + ELP_S[0]/2, -250, 520];                            // embout de l'onduleur (longueur 38)
module elp_durites() {
    pipe([ELP_DE[0] + [48, 0, 0], ELP_DE[0] + [80, 0, 0], [570, -150, 520], [560, -250, 520], ELP_OE + [50, 0, 0]], 12, 20);
    pipe([ELP_DE[1] + [48, 0, 0], ELP_DE[1] + [110, 0, 0], ELP_DE[1] + [130, 0, -100]], 12, 20);
    for (p=ELP_DE) elp_bout(p, 36, 9.8, 12);
    elp_bout(ELP_OE, 38, 14.4, 17);
}
module elp_durites_colliers() for (q=[[ELP_DE[0], 12, 18], [ELP_DE[1], 12, 18], [ELP_OE, 17, 21]])
    translate(q[0] + [q[2], 0, 0]) rotate([0, 90, 0]) difference() { cylinder(r=q[1] + 2.5, h=8, center=true, $fn=28); cylinder(r=q[1], h=10, center=true, $fn=28); }

// ============================================================ CONTEXTE : GROUPE MOTO-RÉDUCTEUR
module elp_contexte() {
    translate([250, -60, 330]) rotate([90, 0, 0]) rcyl(130, 330, 20, fn_mid);
    translate([200, 200, 320]) rbox([260, 200, 300], 40);
    for (x=[170, 320], y=[-310, -110]) translate([x, y, 380]) cylinder(r=16, h=110, $fn=32);                // plots portant l'onduleur
    translate([250, 102, 330]) rotate([90, 0, 0]) cylinder(r=105, h=170, $fn=48);              // bride moteur / réducteur
    difference() { translate([400, -115, 420]) rbox([70, 350, 80], 8);                         // boîte à bornes de phase
                   for (y=ELP_MODY) translate([ELP_MODX + 72, y, 453]) cube([16, 34, 34], center=true); }
}
