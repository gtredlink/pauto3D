// Véhicule hybride rechargeable essence de la page d'accueil : même berline générique que vehicule.scad.
// Architecture montrée : série-parallèle à répartition de puissance (train épicycloïdal et deux machines électriques),
// moteur atmosphérique avant transversal, batterie de traction sous le plancher, prise de recharge en courant alternatif.
// Absents parce qu'ils n'existent pas sur cette architecture : embrayage, démarreur, alternateur, courroie d'accessoires,
// turbocompresseur. Cahier des charges et sources : docs/refonte/HYBRIDES.md.
// Repère de common.scad : X vers l'avant, Y vers la gauche, Z vers le haut, origine au sol sous l'essieu avant.
include <vehicule_ev.scad>

// ---------------------------------------------------------------- axes du groupe hybride, en [X, Z]
HY_VIL  = [250, 395];     // vilebrequin, train épicycloïdal et machine 1
HY_M2   = [95, 500];      // machine 2 (traction), axe parallèle
HY_DIF  = [110, 330];     // différentiel et sorties de cardans
HY_INT  = [144.7, 442.8]; // arbre intermédiaire : engrène la couronne (r 62), la machine 2 (r 22) et le différentiel (r 92)
module sur(a, y) translate([a[0], y, a[1]]) rotate([-90, 0, 0]) children();                    // Z local vers la gauche (+Y)
module pignon(r, h, trou=0) let(n=round(2*PI*r/13)) linear_extrude(height=h) difference() {
    union() { circle(r-2, $fn=48); for (k=[0:n-1]) rotate(k*360/n) polygon([[r-3, -4], [r+2.4, -1.8], [r+2.4, 1.8], [r-3, 4]]); }
    if (trou > 0) circle(trou, $fn=40);
}

// ---------------------------------------------------------------- transaxe hybride
module hyb_volume(j) {                                                                            // j : retrait vers l'intérieur
    sur(HY_VIL, 150+j) cylinder(r=150-j, h=42-2*j, $fn=72);                                       // cloche côté moteur, sans embrayage
    hull() { sur(HY_VIL, 190+j) cylinder(r=104-j, h=82-2*j, $fn=56); sur(HY_INT, 190+j) cylinder(r=72-j, h=82-2*j, $fn=48);
             sur(HY_DIF, 190+j) cylinder(r=106-j, h=82-2*j, $fn=56); sur(HY_M2, 190+j) cylinder(r=60-j, h=82-2*j, $fn=48); }
    sur(HY_VIL, 255) cylinder(r=104-j, h=140-j, $fn=56);                                          // logement de la machine 1
    sur(HY_M2, 255) cylinder(r=94-j, h=160-j, $fn=56);                                            // logement de la machine 2
    sur(HY_DIF, 255) cylinder(r1=70-j, r2=48-j, h=46-j, $fn=48);
}
module hyb_transaxe() difference() {
    union() {
        hyb_volume(0);
        sur(HY_DIF, 146) cylinder(r=40, h=50, $fn=40);                                            // sortie droite
        for (a=[0:40:320]) sur(HY_VIL, 150) rotate(a) translate([146, 0, 0]) cylinder(r=12, h=18, $fn=18);
        for (y=[285:28:369]) { sur(HY_VIL, y) cylinder(r=109, h=6, $fn=56); sur(HY_M2, y) cylinder(r=99, h=6, $fn=56); }
        translate([HY_VIL[0]-20, 330, 290]) rcyl(14, 14, 3, 20);
    }
    hyb_volume(9);
    sur(HY_VIL, 149) cylinder(r=128, h=48, $fn=64);                                               // logement de l'amortisseur
    sur(HY_DIF, 140) cylinder(r=24, h=220, $fn=32);
    translate([HY_VIL[0], 198, HY_VIL[1]]) cube([200, 260, 200]);                                 // écorchés : quart avant haut de chaque machine
    translate([HY_M2[0], 270, HY_M2[1]]) cube([200, 200, 200]);
}
module hyb_machines() for (m=[[HY_VIL, 288, 74, 94], [HY_M2, 292, 92, 84]]) sur(m[0], m[1]) {    // stators feuilletés et rotors à aimants
    difference() { cylinder(r=m[3], h=m[2], $fn=64); translate([0, 0, -1]) cylinder(r=m[3]-30, h=m[2]+2, $fn=48); }
    translate([0, 0, 2]) cylinder(r=m[3]-32, h=m[2]-4, $fn=48);
    translate([0, 0, -24]) cylinder(r=16, h=m[2]+44, $fn=28);
}
module hyb_bobinages() for (m=[[HY_VIL, 288, 74, 94], [HY_M2, 292, 92, 84]], e=[0, 1]) sur(m[0], m[1] + (e ? m[2] : -16)) // têtes de bobines
    for (k=[0:23]) rotate(k*15) translate([m[3]-17, 0, 0]) hull() { translate([-8, -7, 0]) cube([18, 14, 9]); translate([-5, -5, 0]) cube([12, 10, 16]); }
module hyb_train() {
    sur(HY_VIL, 156) { cylinder(r=122, h=10, $fn=64); cylinder(r=20, h=60, $fn=28);              // volant et amortisseur de torsion
        for (a=[0:60:300]) rotate(a) translate([78, -26, 16]) rotate([-90, 0, 0]) cylinder(r=11, h=52, $fn=18); }
    sur(HY_VIL, 212) {                                                                            // planétaire (machine 1), satellites (moteur), couronne (roues)
        pignon(20, 24); for (a=[45:90:315]) rotate(a) translate([36, 0, 0]) { pignon(15, 22); cylinder(r=5, h=30, $fn=14); }
        pignon(62, 22, 53); translate([0, 0, -6]) difference() { cylinder(r=46, h=5, $fn=40); translate([0, 0, -1]) cylinder(r=10, h=8, $fn=20); }
        cylinder(r=10, h=72, $fn=20);
    }
    sur(HY_M2, 212) { pignon(22, 24); cylinder(r=11, h=70, $fn=20); }
    sur(HY_INT, 212) { pignon(53.5, 22); cylinder(r=12, h=52, $fn=20); translate([0, 0, 25]) pignon(26, 24); }
    sur(HY_DIF, 236) { pignon(92, 24); translate([0, 0, -26]) cylinder(r=44, h=70, $fn=40); }
}
module hyb_onduleur() {                                                                           // onduleur double, élévateur et convertisseur DC/DC
    translate([170, 320, 650]) { rbox([300, 210, 104], 18); translate([0, 0, 54]) rbox([276, 190, 12], 5); translate([0, 0, 63]) ailettes([230, 160, 10], 9, 7);
        for (x=[-138, 138], y=[-94, 0, 94]) translate([x, y, 38]) cylinder(r=8, h=24, $fn=14); }
    for (p=[[60, 235], [280, 235]]) translate([p[0], p[1], 0]) hull() { translate([0, 0, 600]) rbox([40, 20, 16], 5); translate([p[0] > 200 ? -30 : 25, 0, p[0] > 200 ? 506 : 566]) rbox([40, 20, 16], 5); }
}
module hyb_onduleur_cables() {                                                                    // trois phases vers chaque machine
    for (k=[0:2]) { pipe([[225, 300+k*26, 604], [215, 300+k*26, 550], [225, 300+k*26, 492]], 8, 12); pipe([[95, 318+k*26, 604], [95, 318+k*26, 588]], 8, 12); }
}

// ---------------------------------------------------------------- transmission : arbres seuls (le transaxe est dans « Hybridation »)
module hyb_transmission() { rod([110, 300, 330], [0, 700, WR], 14); rod([110, 225, 330], [0, -700, WR], 14); }
module hyb_transmission_soufflets() for (y=[1, -1]) {
    between([0, y*690, WR], [30, y*560, 322]) soufflet(44, 20, 100, 5);
    between([110, y > 0 ? 304 : 143, 330], [y > 0 ? 88 : 101, y > 0 ? 395 : 52, 327]) soufflet(35, 19, 90, 5);
}

// ---------------------------------------------------------------- distribution par chaîne, sans courroie d'accessoires
HY_ACT = [[205, 650], [295, 650]];
module hyb_distribution() {
    selon_y([HY_VIL[0], -312, 380]) { rotate([0, 0, 0]) pignon(24, 14); cylinder(r=14, h=30, $fn=24); }
    for (a=HY_ACT) selon_y([a[0], -312, a[1]]) { pignon(41, 12); cylinder(r=26, h=24, $fn=32); translate([0, 0, 24]) hex(18, 6); }   // déphaseurs d'arbres à cames
    selon_y([0, -312, 0]) linear_extrude(height=12) difference() { hyb_chaine_2d(5); hyb_chaine_2d(-2); }
}
module hyb_chaine_2d(d) offset(r=d) hull() { translate([250, 380]) circle(24, $fn=36); for (a=HY_ACT) translate(a) circle(41, $fn=48); }
module hyb_distribution_guides() selon_y([0, -310, 0]) linear_extrude(height=16) intersection() {      // guide fixe et patin tendeur
    difference() { hyb_chaine_2d(15); hyb_chaine_2d(6); }
    translate([100, 430]) square([300, 175]);
}
module hyb_distribution_carter() selon_y([0, -298, 0]) linear_extrude(height=10) offset(r=14) hull() { translate([250, 380]) circle(66, $fn=40); for (a=HY_ACT) translate(a) circle(50, $fn=32); }

// ---------------------------------------------------------------- admission et filtre à huile
module hyb_filtration_manchon() {                                                                 // du boîtier de filtre au boîtier papillon, sans turbo
    durite_annelee([500, -342, 690], [482, -308, 640], 34); pipe([[482, -308, 640], [462, -304, 590], [452, -290, 522]], 31, 24);
    selon_y([405, -190, 330]) { rcyl(38, 92, 8); for (a=[0:30:330]) rotate(a) translate([37, 0, 60]) cylinder(r=3, h=28, $fn=8); }
}

// ---------------------------------------------------------------- échappement à droite du tunnel, batterie à gauche
module hyb_echappement() {
    for (k=[0:3]) let(y=-225+k*100) pipe([[128, y, 620], [80, y*0.8-20, 600], [78, -60, 520]], 19, 14);
    translate([78, -45, 398]) { cylinder(r=62, h=96, $fn=48); translate([0, 0, 96]) cylinder(r1=62, r2=30, h=30, $fn=48); translate([0, 0, -26]) cylinder(r1=28, r2=62, h=26, $fn=48); }    // catalyseur, au-dessus de l'arbre droit
    pipe([[78, -45, 376], [4, -45, 334], [-14, -40, 215], [-130, -110, 160], [-480, -460, 160], [-1250, -475, 160]], 23, 18);
    silencieux([-1480, -475, 170], 460, 190, 124);
    pipe([[-1690, -475, 165], [-1860, -470, 168], [-2250, -130, 172], [-2700, 0, 235], [-3100, -60, 250]], 23, 18);
    silencieux([-3320, 0, 256], 230, 480, 120);
    for (s=[-1, 1]) { pipe([[-3400, s*190, 250], [-3490, s*420, 244], [-3560, s*450, 242]], 20, 18); translate([-3560, s*450, 242]) rotate([0, -90, 0]) difference() { rcyl(34, 90, 6, 24); translate([0, 0, 20]) cylinder(r=28, h=80, $fn=24); } }
}
module hyb_ecran_thermique() translate([-1370, -353, 208]) { cube([900, 3, 96], center=true); repete(9, [100, 0, 0]) translate([0, -3, 0]) cube([14, 4, 90], center=true); }

// ---------------------------------------------------------------- alimentation : réservoir conservé, rampe d'injection
module hyb_alimentation() {
    reservoir();
    pipe([[-1908, -300, 252], [-1870, -340, 252], [-1830, -600, 250], [-1700, -615, 235], [-800, -615, 215], [-600, -340, 208], [150, -400, 260], [400, -330, 560], [410, -290, 655]], 7, 12);
    rod([412, -290, 655], [412, 100, 655], 13);
    for (k=[0:3]) rod([410, -225 + k*100, 650], [360, -225 + k*100, 590], 9);
}

// ---------------------------------------------------------------- batterie de traction : moitié de la surface d'un pack de véhicule électrique
HB = [-1370, 160];  HBL = 880;  HBW = 970;     // centre [X, Y], longueur, largeur
module hyb_batterie_pack() translate([HB[0], HB[1], 0]) {
    translate([0, 0, 178]) rbox([HBL, HBW, 34], 12);
    for (s=[-1, 1]) { translate([0, s*(HBW/2-22), 205]) rbox([HBL, 44, 84], 12); translate([s*(HBL/2-22), 0, 205]) rbox([44, HBW, 84], 12); }
    for (x=[-360:180:360]) translate([x, HBW/2+18, 190]) rcyl(20, 24, 5, 20);
    translate([0, 0, 200]) cube([HBL-50, 14, 60], center=true);
}
module hyb_batterie_modules() for (i=[0:3], s=[-1, 1]) translate([HB[0] - 291 + i*194, HB[1] + s*222, 216]) { rbox([178, 410, 50], 8); repete(8, [0, 50, 0]) translate([0, 0, 24]) cube([162, 7, 7], center=true); }
module hyb_batterie_boitier() { translate([-900, 330, 212]) rbox([60, 260, 62], 12); translate([-1838, -170, 212]) rbox([56, 110, 62], 10); }
module hyb_cables_ht() {
    for (y=[360, 400]) pipe([[-874, y, 215], [-520, y, 225], [-340, y, 390], [-190, y, 640], [30, y, 650]], 12, 14);          // batterie -> onduleur
    pipe([[-1860, -190, 220], [-1885, -330, 220], [-1905, -480, 226], [-2130, -490, 245], [-2320, -485, 255], [-2430, -475, 350], [-2540, -400, 398], [-2628, -330, 400]], 11, 14);      // chargeur -> batterie
    pipe([[322, 240, 670], [385, 235, 620], [400, 212, 470], [430, 140, 410], [452, 92, 362]], 9, 14);                        // compresseur de climatisation
    translate([-1838, -170, 249]) rbox([40, 60, 18], 5);                                          // sectionneur de service
}

// ---------------------------------------------------------------- recharge en courant alternatif, côté opposé à la trappe à carburant
module hyb_recharge() {
    mirror([0, 1, 0]) translate([-3033, 838, 805]) rotate([-90, 0, 0]) {
        linear_extrude(height=20) difference() { offset(r=8) intersection() { circle(34, $fn=48); translate([-40, -24]) square([80, 60]); }
            for (p=[[0, 4], [-17, 4], [17, 4], [-9, 19], [9, 19], [-9, -11], [9, -11]]) translate(p) circle(5, $fn=16); }
        translate([0, 0, -50]) cylinder(r=40, h=51, $fn=40);
        translate([0, 0, 0]) linear_extrude(height=6) difference() { circle(62, $fn=48); circle(47, $fn=48); }
    }
    translate([-2790, -300, 400]) { rbox([330, 300, 90], 18); translate([0, 0, 48]) ailettes([280, 260, 16], 12, 8); }          // chargeur embarqué
}
module hyb_recharge_cables() pipe([[-3033, -788, 800], [-3000, -710, 650], [-2945, -640, 440], [-2870, -450, 402]], 13, 14);

// ---------------------------------------------------------------- refroidissement : circuit moteur et circuit basse température de l'onduleur
module hyb_refroidissement_circuits() {
    translate([395, -330, 420]) rotate([0, 90, 0]) { rcyl(40, 50, 8, 36); translate([0, 0, -34]) rcyl(30, 40, 6, 28); }       // pompe à eau électrique du moteur
    pipe([[690, 342, 350], [600, 315, 400], [440, 300, 440], [400, 285, 560], [322, 280, 640]], 12, 16);
    pipe([[690, 342, 300], [600, 365, 320], [450, 365, 440], [400, 365, 560], [322, 390, 625]], 12, 16);
    translate([500, 308, 425]) rotate([0, 90, 0]) { rcyl(30, 60, 6, 32); translate([0, 0, 56]) rcyl(24, 26, 5, 28); }          // pompe du circuit basse température
}

// ---------------------------------------------------------------- climatisation : compresseur électrique haute tension, sans poulie
module hyb_climatisation() {
    translate([752, 0, 440]) { rbox([10, 600, 330], 2); repete(16, [0, 0, 20]) cube([16, 600, 6], center=true); for (s=[-1, 1]) translate([0, s*308, 0]) cylinder(r=12, h=330, center=true, $fn=20); }
    selon_y([455, 110, 290]) { rcyl(54, 150, 10, 40); for (a=[0:60:300]) rotate(a) translate([52, 0, 86]) cylinder(r=7, h=56, $fn=12); translate([0, 0, 150]) rcyl(42, 14, 4, 32); }
    translate([455, 66, 346]) rbox([92, 88, 34], 10);                                             // électronique du compresseur
    pipe([[470, -30, 330], [560, -230, 440], [620, -395, 560], [745, -395, 570], [752, -330, 580]], 8, 14);
}
