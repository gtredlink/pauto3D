// Thème PRÉCHAUFFAGE DIESEL — 4 cylindres diesel transversal à rampe commune : bougies de préchauffage,
// boîtier de préchauffage et son faisceau, capteurs de vilebrequin et d'arbre à cames.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut. Moteur transversal : rangée de cylindres selon Y.
// Origine : plan de joint de culasse (z = 0), au milieu de la rangée, dans le plan des bougies de préchauffage (x = 0).
// Culasse de contexte en coupe : la moitié arrière (x < 0, côté échappement / tablier) est retirée ; on voit les puits
// de bougies, les conduits d'échappement ouverts sur la coupe ; injecteurs verticaux au centre (x = +20), admission
// et rampe commune côté avant (+X).
// Toutes les pièces sont modélisées en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

PRE_PAS   = 88;                        // entraxe des cylindres
function pre_y(i) = -1.5*PRE_PAS + PRE_PAS*i;
PRE_LY    = 215;                       // demi-longueur culasse / bloc selon Y
PRE_VIL_Z = -200;                      // axe du vilebrequin
PRE_CIB_Y = -224;                      // face de la roue d'impulsions
PRE_CAM   = [40, 84];                  // capteur d'arbre à cames (x, z) en bout de culasse
PRE_DZ    = 70;                        // dessus de la culasse (hors porte-cames)
PRE_PZ    = 6;                         // pointe des bougies de préchauffage
PRE_DINJ  = 20;                        // décalage X des injecteurs
PRE_LX    = 92;                        // face avant de la culasse
function pre_dents(r_fond, r_crete, z0, n, pas) =
    [for (i=[0:n-1]) each [[r_fond, z0 + i*pas + 0.05*pas], [r_crete, z0 + i*pas + 0.5*pas]]];
module pre_rangee() for (i=[0:3]) translate([0, pre_y(i), 0]) children();

// ============================================================ CONTEXTE : bloc, culasse diesel, injecteurs
module pre_bloc() difference() {
    union() {
        translate([0,0,-240]) linear_extrude(height=240 - eps) rrect(190, 2*PRE_LY, 15);
        translate([0,0,-240]) linear_extrude(height=10) rrect(206, 2*PRE_LY + 16, 18);          // plan de carter d'huile
        for (y=[-PRE_PAS, PRE_PAS]) translate([-95, y, -120]) cube([8, 6, 200], center=true);   // nervures
        translate([0, -PRE_LY + eps, PRE_VIL_Z]) rotate([90,0,0]) cylinder(r=20, h=30, $fn=48); // nez de vilebrequin
        translate([-16, -PRE_LY - 25, -102]) cube([46, 26 + eps, 14]);                          // patte du capteur PMH
    }
    translate([0, PRE_CIB_Y - 3, -110]) cylinder(r=7.7, h=40, $fn=32);
    translate([20, PRE_CIB_Y - 3, -110]) cylinder(r=3, h=40, $fn=16);
}
module pre_culasse_profil() offset(r=2, $fn=8) offset(delta=-2) union() {
    polygon([[-2, 0], [PRE_LX - 4, 0], [PRE_LX - 4, 8], [PRE_LX, 12], [PRE_LX, 62], [PRE_LX - 6, PRE_DZ], [-2, PRE_DZ]]);
    translate([34, PRE_DZ - 6]) square([PRE_LX - 16 - 34, 28]);                          // porte-cames
}
module pre_culasse() difference() {
    rotate([90,0,0]) linear_extrude(height=2*PRE_LY, center=true) pre_culasse_profil();
    translate([-10, -PRE_LY - 1, -1]) cube([10, 2*PRE_LY + 2, 120]);                    // plan de coupe x = 0
    for (i=[0:3]) translate([0, pre_y(i), 0]) {
        translate([0,0,-1]) cylinder(r=5.2, h=PRE_DZ + 2, $fn=24);                     // puits de bougie de préchauffage
        translate([0,0,PRE_DZ - 16]) cylinder(r=9, h=20, $fn=40);
        translate([PRE_DINJ, 0, 8]) cylinder(r=3.6, h=10, $fn=20);                     // puits d'injecteur
        translate([PRE_DINJ, 0, 14]) cylinder(r=9.6, h=PRE_DZ + 30, $fn=40);
        for (s=[-1,1]) hull() { translate([10, s*14, 16]) sphere(7, $fn=16); translate([-1, s*14, 36]) rotate([0,90,0]) cylinder(r=10, h=1, $fn=24); }   // échappement (coupe)
        hull() { translate([38, 0, 18]) sphere(8, $fn=16); translate([PRE_LX, 0, 34]) rotate([0,90,0]) cylinder(r=12, h=2, $fn=24); }                  // admission (face avant)
    }
    translate([PRE_LX - 36, 0, PRE_DZ + 9]) rotate([90,0,0]) cylinder(r=10, h=2*PRE_LY + 2, center=true, $fn=40);   // palier d'arbre à cames
    translate([PRE_CAM[0], -PRE_LY - 1, PRE_CAM[1]]) rotate([-90,0,0]) cylinder(r=6.2, h=20, $fn=24);              // logement du capteur AAC
}
// injecteurs verticaux, brides (une pour deux injecteurs), tubes haute pression et rampe commune
PRE_RAMPE = [PRE_LX + 22, PRE_DZ + 46];
module pre_injecteurs() {
    for (i=[0:3]) translate([PRE_DINJ, pre_y(i), 0]) {
        translate([0,0,9]) cylinder(r=3.4, h=8, $fn=20);                               // nez
        translate([0,0,16]) cylinder(r=8.8, h=PRE_DZ + 8, $fn=32);                    // corps
        translate([0,0,PRE_DZ + 20]) cylinder(r=10.5, h=34, $fn=32);
        translate([0,0,PRE_DZ + 30]) rotate([0,90,0]) cylinder(r=4, h=18, $fn=16);    // raccord haute pression
    }
    for (k=[0,1]) let(y0=pre_y(2*k), y1=pre_y(2*k+1)) {                               // bride double
        hull() { translate([PRE_DINJ, y0 + 14, PRE_DZ + 22]) cylinder(r=6, h=6, $fn=20); translate([PRE_DINJ, y1 - 14, PRE_DZ + 22]) cylinder(r=6, h=6, $fn=20); }
        translate([PRE_DINJ, (y0 + y1)/2, PRE_DZ + 28 - eps]) hex(13, 7);
    }
    for (i=[0:3]) pipe([[PRE_DINJ + 20.9, pre_y(i), PRE_DZ + 30], [PRE_DINJ + 44, pre_y(i), PRE_DZ + 36], [PRE_RAMPE[0], pre_y(i) * 0.9, PRE_RAMPE[1]]], 3, 12);
    translate([PRE_RAMPE[0], 0, PRE_RAMPE[1]]) rotate([90,0,0]) cylinder(r=11, h=300, center=true, $fn=32);   // rampe commune
}
module pre_injecteurs_fiches() {                                                       // connecteurs et conduite de retour (fuites)
    for (i=[0:3]) translate([PRE_DINJ, pre_y(i), PRE_DZ + 54 - eps]) { cylinder(r=7, h=6, $fn=24); translate([8, 0, 9]) rbox([20, 12, 10], 2, 8); }
    for (i=[0:3]) translate([PRE_DINJ - 8, pre_y(i), PRE_DZ + 44]) rotate([0,-90,0]) cylinder(r=2.5, h=8, $fn=12);
    pipe([for (i=[0:3]) [PRE_DINJ - 16, pre_y(i), PRE_DZ + 44]], 2.5, 12);
}

// ============================================================ CAPTEURS
module pre_capteur_cames() translate([PRE_CAM[0], -PRE_LY, PRE_CAM[1]]) rotate([90,0,0]) {
    translate([0,0,-18]) cylinder(r=6, h=18 + eps, $fn=32);                         // tête de lecture
    linear_extrude(height=4) difference() { hull() { circle(11, $fn=40); translate([20,0]) circle(7, $fn=32); } translate([20,0]) circle(3.3, $fn=16); }
    translate([0,0,4-eps]) cylinder(r=10, h=20, $fn=40);
    translate([0, 4, 30]) difference() { cube([16, 22, 14], center=true); translate([0, 3, 0]) cube([12, 22, 10], center=true); }   // embase de connecteur vers le haut
}
module pre_capteur_cames_vis() translate([PRE_CAM[0], -PRE_LY, PRE_CAM[1]]) rotate([90,0,0]) translate([20,0,4]) { cylinder(r=6, h=1, $fn=24); translate([0,0,1-eps]) hex(10, 5); }
module pre_capteur_cames_joint() translate([PRE_CAM[0], -PRE_LY, PRE_CAM[1]]) rotate([90,0,0]) translate([0,0,-3]) rotate_extrude($fn=32) translate([7, 0]) circle(1.2, $fn=10);


// capteur PMH : radial, au-dessus de la roue d'impulsions, traverse la patte du bloc
PRE_PMH = [0, PRE_CIB_Y - 3, PRE_VIL_Z + 71];   // pointe : 1 mm d'entrefer au-dessus des dents (r = 70)
module pre_capteur_pmh() translate(PRE_PMH) {
    cylinder(r=7.5, h=41, $fn=32);
    translate([0,0,41]) linear_extrude(height=4) difference() { hull() { circle(10, $fn=40); translate([20,0]) circle(6.5, $fn=32); } translate([20,0]) circle(3.3, $fn=16); }
    translate([0,0,45-eps]) cylinder(r=9.5, h=16, $fn=40);
    translate([-4, 0, 66]) difference() { cube([26, 16, 14], center=true); translate([-4,0,0]) cube([22, 12, 10], center=true); }   // connecteur vers l'arrière
}
module pre_capteur_pmh_vis() translate(PRE_PMH + [20, 0, 45]) { cylinder(r=6, h=1, $fn=24); translate([0,0,1-eps]) hex(10, 5); }

// roue d'impulsions 60-2
module pre_roue_impulsions() translate([0, PRE_CIB_Y, PRE_VIL_Z]) rotate([90,0,0]) {
    linear_extrude(height=6) difference() {
        polygon([for (i=[0:59]) let(a=i*6) each (i < 58)
            ? [[64*cos(a-2.6), 64*sin(a-2.6)], [70*cos(a-1.5), 70*sin(a-1.5)], [70*cos(a+1.5), 70*sin(a+1.5)], [64*cos(a+2.6), 64*sin(a+2.6)]]
            : [[64*cos(a-2.6), 64*sin(a-2.6)], [64*cos(a+2.6), 64*sin(a+2.6)]]]);
        circle(20.05, $fn=48);
        for (k=[0:3]) rotate(k*90 + 45) translate([42,0]) circle(9, $fn=24);
    }
    translate([0,0,-4]) linear_extrude(height=4 + eps) difference() { circle(30, $fn=48); circle(20.05, $fn=48); }
}

// ============================================================ BOUGIES DE PRÉCHAUFFAGE
module pre_prechauffage1_corps() rotate_extrude($fn=32) polygon(concat(
    [[0, 24], [4.5, 24]], pre_dents(4.5, 5.0, 24, 12, 1.0), [[4.5, 36], [4.3, 36.3], [4.3, 58], [0, 58]]));   // M10 × 1
module pre_prechauffage1_sixpans() translate([0,0,58]) intersection() { hex(10, 8); cylinder(r=5.6, h=8, $fn=32); }
module pre_prechauffage1_crayon() rotate_extrude($fn=32) polygon([[0,0],[1.4,0.3],[2.3,1.4],[2.5,3],[2.5,20],[3.4,21],[3.4,24.1],[0,24.1]]);
module pre_prechauffage1_borne() {
    translate([0,0,66-eps]) cylinder(r=3.4, h=2, $fn=24);
    translate([0,0,68-eps]) cylinder(r=2, h=12, $fn=16);
    translate([0,0,72]) cylinder(r=3.8, h=4, $fn=24);
}
module pre_prechauffage_corps()   pre_rangee() translate([0,0,PRE_PZ]) pre_prechauffage1_corps();
module pre_prechauffage_sixpans() pre_rangee() translate([0,0,PRE_PZ]) pre_prechauffage1_sixpans();
module pre_prechauffage_crayons() pre_rangee() translate([0,0,PRE_PZ]) pre_prechauffage1_crayon();
module pre_prechauffage_bornes()  pre_rangee() translate([0,0,PRE_PZ]) pre_prechauffage1_borne();

PRE_RELAIS = [-175, -100, 0];   // boîtier de préchauffage, sur le passage de roue / tablier
module pre_relais_boitier() translate(PRE_RELAIS) {
    translate([0,0,27]) rbox([60, 70, 46], 4);
    for (k=[0:5]) translate([-24 + k*9.6, 0, 50 - eps]) cube([3, 60, 4], center=true);   // ailettes
    translate([0, 0, 4]) linear_extrude(height=3) difference() {                         // patte de fixation
        hull() { square([60, 50], center=true); translate([0, 48]) circle(9, $fn=32); }
        translate([0, 48]) circle(4, $fn=16);
    }
}
module pre_relais_connecteur() translate(PRE_RELAIS + [0, -12, 50 - eps]) {       // embase de connecteur sur le dessus
    linear_extrude(height=14) difference() { rrect(30, 26, 3); rrect(25, 21, 2); }
    linear_extrude(height=4) rrect(30, 26, 3);
}
// faisceau des bougies de préchauffage : une fiche par bougie, dérivations vers une gaine annelée, fiche du boîtier
PRE_FD_X = -24;        // axe de la gaine
PRE_FD_Z = PRE_PZ + 112;
module pre_relais_faisceau() {
    // gaine annelée le long de la rangée
    translate([PRE_FD_X, pre_y(3) + 16, PRE_FD_Z]) rotate([90,0,0]) soufflet(5.5, 5.5, 3*PRE_PAS + 32, plis=26, fn=16);
    // dérivations fiche -> gaine
    for (i=[0:3]) pipe([[0, pre_y(i), PRE_PZ + 96], [-6, pre_y(i), PRE_FD_Z - 2], [PRE_FD_X, pre_y(i) + 6, PRE_FD_Z]], 2.2, 10);
    // sortie vers le boîtier de préchauffage
    pipe([[PRE_FD_X, pre_y(0) - 14, PRE_FD_Z], [PRE_FD_X - 20, pre_y(0) - 40, PRE_FD_Z - 6],
          [PRE_RELAIS[0], PRE_RELAIS[1] - 30, PRE_FD_Z - 20], [PRE_RELAIS[0], PRE_RELAIS[1] - 12, 76.4]], 4.5, 12);
}
module pre_relais_faisceau_fiches() {
    for (i=[0:3]) translate([0, pre_y(i), PRE_PZ + 72]) {              // fiche enfichée sur la borne
        difference() { cylinder(r=6.5, h=24, $fn=24); translate([0,0,-1]) cylinder(r=3.55, h=9.2, $fn=24); }
        translate([5.5, -3, 10]) cube([3, 6, 12]);                                    // languette de verrouillage
    }
    translate(PRE_RELAIS + [0, -12, 64]) rbox([24, 20, 16], 2, 8);                      // fiche du boîtier
}
