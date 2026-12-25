// Véhicule factice de la page d'accueil : berline familiale générique (aucun modèle réel),
// traction, moteur 4 cylindres transversal, conduite à gauche.
// Repère véhicule de common.scad : X vers l'avant, Y vers la gauche, Z vers le haut,
// origine au sol à l'aplomb de l'essieu avant. Chaque module « zone_<rubrique> » regroupe
// les organes d'une rubrique du catalogue (pièce cliquable) ; carrosserie, vitrage et habitacle = contexte.
// Carrosserie (caisse_*), roues (roues_*), sièges et habitacle (hab_*, volant_*) sont des maillages calculés :
//   python3 outils/carrosserie.py   ->  vehicule_carrosserie.scad   (cage de points lissée)
//   python3 outils/equipement.py    ->  vehicule_equipement.scad
// Une zone est coupée en plusieurs modules quand elle réunit plusieurs matières (fonte, plastique, acier…).
include <common.scad>
include <vehicule_carrosserie.scad>
include <vehicule_equipement.scad>
include <vehicule_atelier.scad>

// ---------------------------------------------------------------- outils
module repete(n, pas) for (k=[0:n-1]) translate([for (c=pas) c*(k-(n-1)/2)]) children();    // n copies centrées, au pas donné
module selon_y(p) translate(p) rotate([90, 0, 0]) children();                                 // axe Z local vers la droite (-Y)
module poulie(r, l, gorges=4) rotate_extrude($fn=48) polygon(concat([[0, 0]], [for (i=[0:gorges*2]) [r - (i%2)*4, l*i/(gorges*2)]], [[0, l]]));
module ailettes(size, n, e=3) repete(n, [0, size[1]/n, 0]) cube([size[0], e, size[2]], center=true);
// tuyau souple à soufflets entre deux points
module durite_annelee(a, b, r) { L = vlen(b-a); n = max(3, round(L/14)); between(a, b) rotate_extrude($fn=28) polygon(concat([[0, 0]], [for (i=[0:2*n]) [r - (i%2)*r*0.14, L*i/(2*n)]], [[0, L]])); }
// volute d'escargot (turbo, ventilateur) : section qui grossit, sortie tangente
module volute(R, r0, r1, sortie) {
    for (k=[0:23]) hull() for (j=[k, k+1]) let(a=j*15, r=r0+(r1-r0)*j/24) rotate(a) translate([R, 0, 0]) sphere(r, $fn=14);
    translate([R, 0, 0]) rotate([-90, 0, 0]) cylinder(r=r1, h=sortie, $fn=24);
}

// ---------------------------------------------------------------- moteur
module zone_moteur() {
    translate([250, -75, 395]) rbox([215, 440, 300], 18);                                       // bloc-cylindres
    for (s=[-1, 1]) translate([250 + s*110, -75, 400]) repete(5, [0, 98, 0]) rbox([22, 14, 250], 5);   // nervures verticales
    translate([250, -75, 300]) rbox([246, 452, 26], 8);                                         // plan de joint du carter
    translate([250, -75, 545]) rbox([240, 452, 24], 8);                                         // joint de culasse
    translate([245, -75, 612]) rbox([232, 446, 120], 16);                                       // culasse
    for (k=[0:3]) translate([366, -225 + k*100, 615]) rotate([0, 90, 0]) rcyl(30, 26, 6, 28);   // brides d'admission
}
module zone_moteur_bas() {
    hull() { translate([250, -75, 268]) rbox([228, 430, 40], 14); translate([265, -60, 190]) rbox([170, 330, 40], 18); }     // carter d'huile
    translate([265, -60, 176]) ailettes([150, 300, 16], 9, 5);
    translate([180, -60, 205]) rotate([0, -90, 0]) hex(24, 14);                                  // bouchon de vidange
}
module zone_moteur_cache() {
    translate([245, -75, 700]) rbox([222, 432, 62], 24);                                         // couvre-culasse
    for (x=[-78, 78]) translate([245 + x, -75, 731]) rbox([16, 390, 10], 4);
    for (k=[0:3]) translate([200, -225 + k*100, 731]) rbox([80, 12, 8], 3);
    translate([190, -262, 726]) { rcyl(26, 24, 6, 32); translate([0, 0, 26]) rbox([46, 12, 14], 4); }    // bouchon de remplissage
    // répartiteur d'admission en plastique, quatre conduits
    for (k=[0:3]) pipe([[380, -225 + k*100, 612], [438, -225 + k*100, 600], [452, -225 + k*100, 540]], 21, 18);
    selon_y([452, 120, 520]) rcyl(38, 400, 14, 32);
}
module zone_distribution() {                                                                     // courroies et poulies
    selon_y([250, -330, 380]) poulie(74, 26, 5);                                                 // vilebrequin
    selon_y([440, -330, 640]) poulie(30, 26, 5);
    selon_y([450, -330, 300]) poulie(56, 26, 5);
    selon_y([365, -334, 480]) rcyl(30, 20, 3, 32);                                               // galet tendeur
    for (x=[205, 295]) selon_y([x, -312, 650]) { cylinder(r=50, h=16, $fn=48); translate([0, 0, 16]) hex(20, 8); }   // pignons d'arbres à cames
}
module zone_distribution_courroie() selon_y([0, -334, 0]) linear_extrude(height=18) difference() {
    offset(r=5) hull() { translate([250, 380]) circle(75, $fn=48); translate([440, 640]) circle(31, $fn=32); translate([450, 300]) circle(57, $fn=32); }
    hull() { translate([250, 380]) circle(75, $fn=48); translate([440, 640]) circle(31, $fn=32); translate([450, 300]) circle(57, $fn=32); }
}
module zone_distribution_carter() selon_y([0, -298, 0]) {                                       // carter de distribution
    linear_extrude(height=14) offset(r=14) hull() { translate([250, 380]) circle(78, $fn=40); translate([200, 700]) circle(54, $fn=32); translate([300, 700]) circle(54, $fn=32); }   // dépasse le couvre-culasse
    translate([250, 540, 14]) for (a=[-24, 0, 24]) rotate(a) translate([-4, -110, 0]) cube([8, 180, 5]);
}

// ---------------------------------------------------------------- freins (disques et étriers visibles derrière les jantes)
module zone_freinage() roues_disque();
module zone_freinage_etrier() roues_etrier();
module zone_freinage_percage() roues_percage();
module zone_freinage_servo() {                                                                   // assistance et maître-cylindre, côté conducteur
    translate([-410, 330, 780]) rotate([0, 90, 0]) { rcyl(112, 34, 12, 48); translate([0, 0, 34]) rcyl(100, 30, 14, 48); translate([0, 0, 60]) rcyl(24, 120, 6, 28); }
    translate([-290, 330, 838]) rbox([130, 62, 56], 14);
}

// ---------------------------------------------------------------- filtration, embrayage, transmission
module zone_filtration() {
    translate([560, -450, 655]) rbox([220, 220, 90], 18);                                        // boîtier de filtre à air
    translate([560, -450, 706]) rbox([236, 236, 14], 5);                                          // plan d'ouverture
    hull() { translate([560, -450, 716]) rbox([216, 216, 16], 6); translate([545, -440, 752]) rbox([150, 150, 16], 6); }
    translate([555, -445, 756]) repete(4, [38, 0, 0]) rbox([8, 150, 10], 3);
    for (s=[-1, 1]) translate([560 + s*70, -334, 704]) rbox([22, 10, 34], 3);                   // agrafes
}
module zone_filtration_manchon() {
    durite_annelee([500, -350, 735], [410, -300, 775], 36); pipe([[410, -300, 775], [180, -300, 770], [105, -345, 640]], 33, 24);
    selon_y([405, -190, 330]) { rcyl(38, 92, 8); for (a=[0:30:330]) rotate(a) translate([37, 0, 60]) cylinder(r=3, h=28, $fn=8); }        // filtre à huile
}
module zone_embrayage() translate([250, 150, 395]) rotate([-90, 0, 0]) {                         // cloche et volant moteur
    cylinder(r=150, h=16, $fn=72);
    for (a=[0:6:354]) rotate(a) translate([150, 0, 8]) cube([9, 6, 14], center=true);            // couronne dentée
    translate([0, 0, 18]) cylinder(r1=166, r2=162, h=14, $fn=72);
    translate([0, 0, 32]) cylinder(r1=156, r2=112, h=66, $fn=72);
    for (a=[0:40:320]) rotate(a) { translate([156, 0, 18]) cylinder(r=13, h=16, $fn=20); hull() { translate([150, 0, 34]) cylinder(r=5, h=2, $fn=10); translate([108, 0, 92]) cylinder(r=5, h=2, $fn=10); } }
}
module zone_transmission() {
    hull() { translate([250, 300, 400]) rotate([-90, 0, 0]) rcyl(112, 150, 24, 40); translate([150, 300, 330]) rotate([-90, 0, 0]) rcyl(100, 120, 24, 40); }   // boîte de vitesses
    translate([250, 440, 400]) rotate([-90, 0, 0]) rcyl(96, 60, 18, 40);                         // carter de cinquième
    for (y=[310:32:440]) translate([205, y, 370]) scale([1.18, 1, 1]) rotate([-90, 0, 0]) difference() { cylinder(r=122, h=8, $fn=56); translate([0, 0, -1]) cylinder(r=96, h=10, $fn=40); }
    translate([200, 330, 520]) rbox([120, 90, 40], 12); translate([200, 330, 540]) cylinder(r=14, h=36, $fn=20);     // commande des vitesses
    // arbres de transmission et soufflets
    rod([110, 420, 330], [0, 700, WR], 14); rod([110, 230, 330], [0, -700, WR], 14);
}
module zone_transmission_soufflets() for (y=[1, -1]) {
    between([0, y*690, WR], [30, y*560, 322]) soufflet(44, 20, 100, 5);
    between([110, y > 0 ? 425 : -10, 330], [72, y > 0 ? 520 : -130, 325]) soufflet(42, 20, 92, 5);
}

// ---------------------------------------------------------------- suspension, direction
module zone_suspension() for (y=[1, -1]) {
    rod([-4, y*640, 400], [-20, y*606, 660], 27);                                                // corps d'amortisseur avant
    rod([-20, y*606, 660], [-30, y*584, 850], 11);
    hull() { translate([-14, y*618, 575]) cylinder(r=78, h=6, $fn=40); translate([-14, y*618, 566]) cylinder(r=60, h=4, $fn=40); }   // coupelles
    translate([-30, y*584, 845]) rcyl(72, 14, 5, 40); translate([-30, y*584, 855]) rcyl(34, 20, 6, 28);
    for (b=[[160, y*380, 205], [-240, y*400, 205]]) hull() { translate([0, y*690, 200]) rcyl(24, 22, 5, 24); translate(b) rcyl(20, 22, 5, 24); }          // triangle
    for (b=[[160, y*380, 195], [-240, y*400, 195]]) translate(b) rcyl(30, 44, 6, 28);
    translate([0, y*690, 210]) cylinder(r1=20, r2=11, h=60, $fn=20);
    hull() { translate([0, y*672, WR]) rotate([90, 0, 0]) cylinder(r=56, h=36, center=true, $fn=32); translate([-4, y*655, 420]) rcyl(26, 40, 6, 20); }       // pivot
    // arrière : bras longitudinal, amortisseur
    hull() { translate([REAR_X+470, y*600, 330]) rotate([90, 0, 0]) cylinder(r=34, h=54, center=true, $fn=28); translate([REAR_X+30, y*640, 316]) rotate([90, 0, 0]) cylinder(r=46, h=40, center=true, $fn=28); }
    hull() { translate([REAR_X+130, y*560, 318]) rcyl(62, 12, 4, 32); translate([REAR_X+100, y*620, 310]) rbox([90, 30, 30], 8); }
    rod([REAR_X-60, y*600, 330], [REAR_X-95, y*580, 520], 25); rod([REAR_X-95, y*580, 520], [REAR_X-120, y*568, 690], 10);
    translate([REAR_X-120, y*568, 690]) rcyl(32, 16, 5, 24);
}
module zone_suspension_traverse() {
    hull() for (s=[-1, 1]) translate([REAR_X+300, s*590, 330]) rotate([90, 0, 0]) cylinder(r=36, h=20, center=true, $fn=24);                    // traverse arrière
    pipe([[-60, 560, 300], [-300, 470, 250], [-300, -470, 250], [-60, -560, 300]], 11, 14);                                                      // barre stabilisatrice
}
module zone_suspension_ressorts() for (y=[1, -1]) {
    between([-14, y*618, 578], [-30, y*584, 846]) ressort(62, 8, 4.5, 262, 20, 6);
    translate([REAR_X+130, y*560, 330]) ressort(54, 8, 4.5, 220, 20, 6);
}
module zone_direction() {
    rod([-150, -360, 290], [-150, 360, 290], 27);                                                // crémaillère
    translate([-150, 260, 300]) rbox([90, 130, 80], 22); selon_y([-110, 60, 290]) rcyl(46, 150, 12, 32);        // pignon et assistance électrique
    for (y=[1, -1]) { rod([-150, y*455, 290], [-110, y*650, 300], 9); translate([-110, y*655, 300]) sphere(19, $fn=20); }
    rod([-150, 270, 320], [-420, 330, 560], 11); rod([-420, 330, 560], [-960, 366, 812], 14);    // colonne articulée
    for (p=[[-165, 273, 333], [-420, 330, 560]]) translate(p) sphere(24, $fn=20);
    volant_colonne();
}
module zone_direction_soufflets() for (y=[1, -1]) translate([-150, y*355, 290]) rotate([y*-90, 0, 0]) soufflet(34, 15, 105, 7);

// ---------------------------------------------------------------- échappement, suralimentation
// Orientation conforme aux vues éclatées et à docs/motorisations.md : admission sur la face avant du moteur,
// échappement sur la face arrière (côté tablier), catalyseur rapproché derrière le moteur puis ligne sous le plancher.
module silencieux(c, l, w, h) translate(c) rotate([0, 90, 0]) {                                 // caisse ovale sertie
    linear_extrude(height=l-16, center=true) scale([h/w, 1]) circle(w/2, $fn=56);
    for (s=[-1, 1]) translate([0, 0, s*(l/2-8)]) linear_extrude(height=10, center=true) scale([h/w, 1]) circle(w/2+6, $fn=56);
    for (s=[-1, 1]) translate([0, 0, s*l/6]) linear_extrude(height=8, center=true) scale([h/w, 1]) circle(w/2+3, $fn=56);
}
module zone_echappement() {
    for (k=[0:3]) let(y=-225+k*100) pipe([[128, y, 620], [80, y*0.8-20, 600], [78, -60, 520]], 19, 16);   // collecteur quatre en un
    translate([78, -45, 345]) { cylinder(r=62, h=140, $fn=48); translate([0, 0, 140]) cylinder(r1=62, r2=30, h=40, $fn=48); translate([0, 0, -36]) cylinder(r1=28, r2=62, h=36, $fn=48); }      // catalyseur
    pipe([[78, -45, 315], [66, -20, 210], [-100, 40, 160], [-1250, 80, 160]], 24);
    silencieux([-1480, 80, 170], 460, 190, 124);
    pipe([[-1690, 80, 165], [-2250, 80, 170], [-2700, 0, 235], [-3100, -60, 250]], 24);
    silencieux([-3320, 0, 256], 230, 480, 120);
    for (s=[-1, 1]) { pipe([[-3400, s*190, 250], [-3490, s*420, 244], [-3560, s*450, 242]], 20); translate([-3560, s*450, 242]) rotate([0, -90, 0]) difference() { rcyl(34, 90, 6, 32); translate([0, 0, 20]) cylinder(r=28, h=80, $fn=32); } }
}
module zone_suralimentation() {                                                                  // turbo derrière le moteur : carter de compresseur (aluminium)
    selon_y([92, -262, 590]) { volute(44, 12, 24, 70); cylinder(r=46, h=24, center=true, $fn=36); translate([0, 0, 10]) rcyl(36, 52, 8, 32); }
}
module zone_suralimentation_turbine() {                                                          // carter de turbine et corps central (fonte)
    selon_y([92, -165, 590]) { volute(40, 12, 23, 40); cylinder(r=42, h=24, center=true, $fn=36); }
    selon_y([92, -180, 590]) cylinder(r=26, h=66, $fn=28);
    translate([140, -235, 545]) rotate([90, 0, 0]) rcyl(26, 34, 6, 28); rod([140, -245, 545], [110, -170, 560], 4);     // capsule de régulation
}
module zone_suralimentation_echangeur() {
    translate([742, 0, 262]) { rbox([26, 500, 130], 3); ailettes([44, 500, 126], 32, 4); for (s=[-1, 1]) translate([0, s*280, 0]) rbox([54, 62, 140], 16); }
}
module zone_suralimentation_durites() {
    pipe([[160, -290, 560], [190, -385, 420], [430, -400, 250], [640, -360, 230], [736, -290, 245]], 23);
    pipe([[736, 290, 245], [640, 340, 260], [560, 270, 420], [480, 190, 515], [452, 125, 520]], 23);
}

// ---------------------------------------------------------------- refroidissement, climatisation
module zone_refroidissement() {
    translate([705, 0, 425]) { rbox([20, 620, 370], 3); ailettes([32, 616, 366], 28, 4); repete(7, [0, 0, 52]) cube([34, 616, 5], center=true); }          // faisceau
}
module zone_refroidissement_plastique() {
    for (s=[-1, 1]) translate([705, s*338, 425]) rbox([48, 52, 396], 14);                       // boîtes à eau
    translate([672, 0, 425]) rotate([0, 90, 0]) {                                                // buse et motoventilateur
        difference() { cylinder(r=182, h=34, center=true, $fn=72); cylinder(r=170, h=40, center=true, $fn=72); }
        rcyl(46, 22, 8, 32); translate([0, 0, -30]) rcyl(34, 40, 6, 28);
        for (a=[0:360/7:359]) rotate(a) translate([106, 0, 4]) rotate([28, 0, 0]) translate([0, 0, 0]) linear_extrude(height=4, center=true) polygon([[-68, -20], [62, -44], [62, 34], [-68, 22]]);
        for (a=[45:90:315]) rotate(a) translate([104, 0, -14]) cube([144, 10, 8], center=true);
    }
    translate([300, -610, 700]) { rbox([170, 140, 130], 34); translate([0, 0, 62]) rcyl(30, 26, 5, 28); rbox([174, 144, 10], 4); }           // vase d'expansion
    pipe([[690, 338, 590], [600, 330, 680], [480, 230, 745], [385, 150, 660]], 18);              // durite supérieure
    pipe([[690, -338, 270], [560, -370, 330], [420, -330, 420]], 18);                            // durite inférieure
}
module zone_climatisation() {
    translate([752, 0, 440]) { rbox([10, 600, 330], 2); repete(16, [0, 0, 20]) cube([16, 600, 6], center=true); for (s=[-1, 1]) translate([0, s*308, 0]) cylinder(r=12, h=330, center=true, $fn=20); }        // condenseur
    selon_y([450, -190, 300]) { rcyl(56, 136, 10, 40); for (a=[0:60:300]) rotate(a) translate([54, 0, 12]) cylinder(r=8, h=112, $fn=12); }              // compresseur
    pipe([[450, -270, 358], [560, -400, 470], [745, -320, 580]], 8, 14);
}
module zone_climatisation_bloc() {                                                                // bloc sous la planche de bord : évaporateur, pulseur, conduits
    translate([-760, -40, 655]) rbox([210, 330, 230], 34);
    translate([-760, -330, 660]) { volute(58, 26, 44, 60); rcyl(66, 60, 10, 36); translate([0, 0, -60]) rcyl(66, 60, 10, 36); }
    for (s=[-1, 1]) pipe([[-770, s*110, 745], [-820, s*330, 775], [-860, s*560, 790]], 30, 18);
}

// ---------------------------------------------------------------- allumage, alimentation, démarrage et charge
module zone_allumage() for (k=[0:3]) translate([250, -225 + k*100, 722]) {
    cylinder(r=17, h=44, $fn=28); translate([0, 0, 52]) rbox([64, 34, 26], 8); translate([42, 0, 52]) rbox([26, 22, 18], 4);
}
module reservoir() {
    hull() { translate([-2110, 20, 262]) rbox([380, 860, 60], 28); translate([-2120, 20, 345]) rbox([300, 800, 50], 24); }
    for (y=[-280, 300]) hull() { translate([-2110, y, 262]) rbox([392, 40, 70], 26); translate([-2120, y, 348]) rbox([310, 40, 54], 24); }                    // sangles
    translate([-2110, -150, 368]) rcyl(66, 14, 4, 40);                                            // pompe immergée
    pipe([[-2230, 420, 330], [-2420, 560, 420], [-2700, 640, 620], [-2990, 740, 780], [-3020, 800, 803]], 24, 18);     // goulotte jusqu'à la trappe
}
module zone_alimentation() {
    reservoir();
    pipe([[-1900, -320, 260], [-600, -340, 205], [150, -400, 260], [400, -330, 560], [410, -290, 655]], 7, 12);
    rod([412, -290, 655], [412, 100, 655], 13);                                                    // rampe
    for (k=[0:3]) rod([410, -225 + k*100, 650], [360, -225 + k*100, 590], 9);
}
module batterie_12v(c) translate(c) {
    rbox([260, 172, 150], 8); translate([0, 0, 82]) rbox([264, 176, 24], 6);
    repete(6, [40, 0, 0]) translate([0, 0, 94]) cylinder(r=12, h=4, $fn=20);
    for (s=[-1, 1]) translate([s*80, -50, 92]) rcyl(13, 20, 3, 20);
}
module cosses_12v(c) translate(c) for (s=[-1, 1]) translate([s*80, -50, 104]) { rbox([44, 34, 16], 5); translate([s*10, -34, 0]) rbox([18, 50, 14], 4); }
module zone_demarrage_charge() batterie_12v([465, 455, 690]);
module zone_demarrage_charge_cosses() { cosses_12v([465, 455, 690]); pipe([[385, 372, 794], [330, 330, 700], [150, 330, 580], [110, 270, 380]], 8, 12); }
module zone_demarrage_charge_machines() {
    selon_y([440, -205, 640]) { rcyl(62, 112, 12, 40); for (a=[0:20:340]) rotate(a) translate([58, 0, 56]) cube([12, 6, 84], center=true); }   // alternateur
    translate([90, 90, 330]) rotate([-90, 0, 0]) { rcyl(42, 150, 8, 36); translate([-48, 0, 20]) rcyl(24, 96, 6, 28); }        // démarreur et solénoïde
}

// ---------------------------------------------------------------- essuyage
module zone_essuyage() { caisse_essuie(); translate([690, 560, 390]) rbox([110, 130, 190], 30); pipe([[690, 560, 480], [700, 560, 560]], 20, 18); }
