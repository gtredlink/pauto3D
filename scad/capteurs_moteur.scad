// Thème CAPTEURS DE GESTION MOTEUR (implantation) — vue d'ensemble pédagogique, essence et diesel.
// Un moteur 4 cylindres transversal suralimenté à injection directe, simplifié et semi-transparent, porte chaque
// capteur à sa place. Un même moteur n'est jamais à la fois essence et diesel : les capteurs propres à une
// motorisation (cliquetis : essence ; température des gaz et pression différentielle : surtout diesel / FAP) le disent
// dans leur fiche. Implantation des thèmes du site : admission à l'avant (+X), échappement côté tablier (-X),
// distribution à droite (-Y), volant moteur et boîte à gauche (+Y).
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut. Unités : mm.
// Origine : plan de joint de culasse (z = 0), au milieu de la rangée de cylindres, sur l'axe des cylindres (x = 0).
// Échangeur d'air de suralimentation non représenté (la durite va directement du turbo au papillon).
// Géométrie représentative des familles, sans référence de produit. L'éclaté est fait par le visualiseur.
include <common.scad>

CPM_PAS   = 88;                           // entraxe des cylindres
function cpm_y(i) = -1.5*CPM_PAS + CPM_PAS*i;
CPM_LY    = 215;                          // demi-longueur bloc / culasse selon Y
CPM_HC    = 105;                          // dessus de culasse
CPM_HCC   = 140;                          // dessus du couvre-culasse
CPM_VIL_Z = -200;                         // axe du vilebrequin
CPM_CAM   = [30, 88];                     // axe de l'arbre à cames d'admission (x, z)
CPM_VOL_Y = 224;                          // face avant du volant moteur
CPM_VOL_R = 140;                          // rayon extérieur des dents de la couronne cible du volant
CPM_TB    = [165, 222, 20];               // centre du boîtier papillon (alésage selon Y)
CPM_RAIL  = [112, 0];                     // axe de la rampe (x, z)
CPM_TURBO = [-185, 50];                   // axe du turbo (x, z), arbre selon Y
CPM_CAT   = [-190, 120];                  // axe du pot catalyseur + filtre à particules (x, y), vertical
CPM_CAT_R = 62;
CPM_SUR   = [276, 130];                   // durite de suralimentation (y, z) le long de X
CPM_AIR   = [360, 200];                   // conduit d'air filtré (y, z) le long de X
CPM_TAB_X = -300;                         // face moteur du tablier

// orientation : +Z local vers une direction du repère
module cpm_dir(d) {
    if (d == "+X") rotate([0, 90, 0]) children();
    else if (d == "-X") rotate([0, -90, 0]) children();
    else if (d == "+Y") rotate([-90, 0, 0]) children();
    else if (d == "-Y") rotate([90, 0, 0]) children();
    else if (d == "-Z") rotate([180, 0, 0]) children();
    else children();
}
module cpm_at(p, d) translate(p) cpm_dir(d) children();

// ============================================================ BRIQUES DE CAPTEURS (repère local : siège en z = 0, sortie +Z)
// embase de connecteur : boîtier creux, ouverture vers +X local
module cpm_embase(w=16, h=20, L=16) rotate([0, 90, 0]) {
    linear_extrude(height=L) difference() { rrect(h, w, 2.5); rrect(h - 4, w - 4, 1.5); }
    linear_extrude(height=3) rrect(h, w, 2.5);
}
// oreille de fixation à 1 trou (trou en x = e)
module cpm_oreille(r, e=20, ep=4) linear_extrude(height=ep) difference() {
    hull() { circle(r, $fn=40); translate([e, 0]) circle(6.5, $fn=32); }
    translate([e, 0]) circle(3.3, $fn=16);
}
module cpm_vis_bride(e=20, z=4) translate([e, 0, z]) { cylinder(r=6, h=1, $fn=24); translate([0, 0, 1 - eps]) hex(10, 5); translate([0, 0, -14]) cylinder(r=3, h=14 + eps, $fn=16); }
// joint torique autour d'un plongeur de rayon r
module cpm_joint_torique(r, z) translate([0, 0, z]) rotate_extrude($fn=32) translate([r + 1.15, 0]) circle(1.2, $fn=10);
// outil de perçage du siège d'un capteur : alésage du plongeur (rayon r, profondeur L), gorge du joint (zj), trou de vis (e)
module cpm_alesage(r, L, zj=undef, e=undef) {
    translate([0, 0, -L - 0.5]) cylinder(r=r + 0.12, h=L + 2, $fn=40);
    if (zj != undef) translate([0, 0, zj - 1.25]) cylinder(r=r + 2.45, h=2.5, $fn=40);
    if (e != undef) translate([e, 0, -11]) cylinder(r=3.1, h=13, $fn=16);
}
// bossage de bride à une oreille, de hauteur h sous le siège
module cpm_bossage(r, e, h) translate([0, 0, -h]) linear_extrude(height=h) hull() { circle(r, $fn=40); translate([e, 0]) circle(7.5, $fn=32); }
// outil de perçage d'une sonde d'échappement : filet (r1, L1) et gaine (r2, L2)
module cpm_alesage_sonde(r1, L1, r2, L2) { translate([0, 0, -L1 - 0.2]) cylinder(r=r1 + 0.1, h=L1 + 2, $fn=32); translate([0, 0, -L2 - 1]) cylinder(r=r2 + 0.5, h=L2, $fn=24); }

// capteur à tête de lecture (vilebrequin, arbre à cames) : plongeur L sous l'oreille, connecteur sur le dessus
module cpm_capteur_lecture(L=40, r=7.5) {
    translate([0, 0, -L]) { cylinder(r1=r - 1.5, r2=r, h=1.5, $fn=32); translate([0, 0, 1.5 - eps]) cylinder(r=r, h=L - 1.5 + eps, $fn=32); }
    cpm_oreille(r + 2.5);
    translate([0, 0, 4 - eps]) cylinder(r=r + 2, h=14, $fn=40);
    translate([-8, 0, 26]) cpm_embase(16, 18, 18);
}
// capteur de pression à bride (admission, suralimentation) : tétine sous la bride, boîtier et connecteur au-dessus
module cpm_capteur_bride() {
    translate([0, 0, -16]) cylinder(r=6, h=16 + eps, $fn=28);
    linear_extrude(height=4) difference() {
        hull() { rrect(30, 26, 5); translate([22, 0]) circle(7, $fn=32); }
        translate([22, 0]) circle(3.3, $fn=16);
    }
    translate([0, 0, 4 - eps]) linear_extrude(height=16) rrect(30, 26, 5);
    translate([-12, 0, 13]) rotate([0, 0, 180]) cpm_embase(16, 14, 16);
}
// sonde vissée sur ligne d'échappement : tube de protection, filet, six pans, corps, câble et fiche
module cpm_sonde_lambda(cable) {
    translate([0, 0, -36]) difference() {
        cylinder(r=6, h=24, $fn=28);
        for (k=[0:3]) rotate(k*90) translate([0, -1.2, 4]) cube([8, 2.4, 12]);
        translate([0, 0, -1]) cylinder(r=4.6, h=23, $fn=24);
    }
    translate([0, 0, -12]) cylinder(r=8.9, h=12 + eps, $fn=32);          // M18 × 1,5
    hex(22, 12);
    translate([0, 0, 12 - eps]) cylinder(r1=9.5, r2=7.5, h=26, $fn=32);
    translate([0, 0, 38 - eps]) cylinder(r=4.5, h=10, $fn=20);           // passe-câble
    pipe(cable, 3, 12);                                                   // câble (5 fils max.)
    translate(cable[len(cable) - 1]) rbox([22, 18, 26], 3, 8);           // fiche
}
module cpm_sonde_temp_gaz(cable) {
    translate([0, 0, -30]) cylinder(r=3, h=30 + eps, $fn=16);             // gaine de la sonde dans les gaz
    translate([0, 0, -10]) cylinder(r=6, h=10 + eps, $fn=24);
    hex(14, 9);
    translate([0, 0, 9 - eps]) cylinder(r=5, h=20, $fn=20);
    pipe(cable, 2.4, 10);
    translate(cable[len(cable) - 1]) rbox([18, 14, 22], 3, 8);
}

// ============================================================ 1. DÉBITMÈTRE DE MASSE D'AIR (manchette sur le conduit d'air filtré)
CPM_DM_X = [-20, 80];
module cpm_debitmetre() {
    y = CPM_AIR[0]; z = CPM_AIR[1];
    translate([CPM_DM_X[0], y, z]) rotate([0, 90, 0]) difference() {
        union() {
            cylinder(r=37, h=CPM_DM_X[1] - CPM_DM_X[0], $fn=56);
            for (s=[0, CPM_DM_X[1] - CPM_DM_X[0] - 8]) translate([0, 0, s]) cylinder(r=39.5, h=8, $fn=56);   // portées de collier
        }
        translate([0, 0, -1]) cylinder(r=33, h=CPM_DM_X[1] - CPM_DM_X[0] + 2, $fn=56);
    }
    // élément de mesure enfichable (film chaud) et son connecteur
    translate([30, y, z + 36]) {
        linear_extrude(height=10) rrect(64, 26, 4);
        translate([0, 0, 10 - eps]) linear_extrude(height=14) rrect(40, 22, 4);
        translate([-20, 0, 18]) rotate([0, 0, 180]) cpm_embase(18, 14, 18);
        translate([0, 0, -30]) linear_extrude(height=31) rrect(24, 8, 2);                         // doigt de mesure dans la veine d'air
    }
}
module cpm_debitmetre_vis() for (dx=[-26, 26]) translate([30 + dx, CPM_AIR[0], CPM_AIR[1] + 46]) { cylinder(r=4, h=1, $fn=20); translate([0, 0, 1 - eps]) cylinder(r=3.2, h=4, $fn=6); }

// ============================================================ 2. PRESSION DE SURALIMENTATION (sur la durite, avant le papillon)
CPM_PS = [20, CPM_SUR[0], CPM_SUR[1] + 30];
module cpm_capteur_suralim()     translate(CPM_PS) cpm_capteur_bride();
module cpm_capteur_suralim_vis() translate(CPM_PS) cpm_vis_bride(22, 4);
module cpm_capteur_suralim_joint() translate(CPM_PS) cpm_joint_torique(6, -6);

// ============================================================ 3. PRESSION (ET TEMPÉRATURE) DU COLLECTEUR D'ADMISSION
CPM_MAP = [165, -80, 60];
module cpm_capteur_map()       translate(CPM_MAP) rotate([0, 0, 180]) cpm_capteur_bride();
module cpm_capteur_map_vis()   translate(CPM_MAP) rotate([0, 0, 180]) cpm_vis_bride(22, 4);
module cpm_capteur_map_joint() translate(CPM_MAP) cpm_joint_torique(6, -6);

// ============================================================ 4. POSITION DU PAPILLON (couvercle capteur sans contact du boîtier motorisé)
module cpm_capteur_papillon() translate([CPM_TB[0] + 42, CPM_TB[1], CPM_TB[2]]) {
    rotate([0, 90, 0]) rcyl(20, 11, 3);
    translate([5, 0, 18]) rotate([0, -90, 0]) cpm_embase(18, 14, 18);                          // connecteur 6 broches vers le haut
    for (a=[60, 180, 300]) rotate([a, 0, 0]) translate([11 - eps, 0, 15]) rotate([0, 90, 0]) cylinder(r=3, h=3, $fn=6);
}

// ============================================================ 5. PRESSION DE CARBURANT (bout de rampe, côté distribution)
CPM_RAIL_Y = [-172, 172];
module cpm_capteur_rampe() translate([CPM_RAIL[0], CPM_RAIL_Y[0], CPM_RAIL[1]]) rotate([90, 0, 0]) {
    translate([0, 0, -12]) cylinder(r=6, h=12 + eps, $fn=24);                 // filet dans l'embout de rampe
    hex(27, 12);
    translate([0, 0, 12 - eps]) cylinder(r=10.5, h=22, $fn=36);
    translate([0, 0, 34 - eps]) difference() { cylinder(r=11, h=16, $fn=36); translate([0, 0, 4]) cylinder(r=8.5, h=13, $fn=32); }   // embase ronde 3 broches
    for (a=[90, 210, 330]) rotate(a) translate([4, 0, 34]) cylinder(r=0.8, h=10, $fn=8);
}

// ============================================================ 6. CLIQUETIS (face admission du bloc, entre les cylindres 2 et 3)
CPM_KS = [96, 0, -110];
module cpm_capteur_cliquetis() translate(CPM_KS) rotate([0, 90, 0]) {
    rotate_extrude($fn=48) polygon([[4.3,0],[14.5,0],[15,1],[15,13],[13,16],[4.3,16]]);
    translate([-8, 12, 2]) cube([16, 18, 11]);                                // sortie de câble (vers +Y monde)
    rotate([-90, 0, 0]) translate([0, -7.5, 28]) cylinder(r=4, h=36, $fn=18);
    translate([0, 70, 7.5]) cube([18, 14, 12], center=true);                  // fiche
}
module cpm_capteur_cliquetis_vis() translate(CPM_KS) rotate([0, 90, 0]) translate([0, 0, 16]) {
    cylinder(r=8, h=1.5, $fn=32); translate([0, 0, 1.5 - eps]) hex(13, 6); translate([0, 0, -36]) cylinder(r=3.9, h=36, $fn=16);
}

// ============================================================ 7. PRESSION D'HUILE (vissé dans la galerie principale, face avant du bloc)
CPM_OP = [96, -120, -180];
module cpm_capteur_huile() translate(CPM_OP) rotate([0, 90, 0]) {
    translate([0, 0, -12]) cylinder(r=6.5, h=12 + eps, $fn=24);
    hex(24, 10);
    translate([0, 0, 10 - eps]) cylinder(r1=11, r2=10, h=14, $fn=36);
    translate([0, 0, 24 - eps]) difference() { cylinder(r=8.5, h=12, $fn=32); translate([0, 0, 3]) cylinder(r=6.5, h=10, $fn=28); }
}

// ============================================================ 8. NIVEAU D'HUILE (posé par dessous dans le carter, 3 vis)
CPM_OL = [30, -80, -330];
module cpm_capteur_niveau() translate(CPM_OL) {
    difference() { translate([0, 0, -4]) linear_extrude(height=4) difference() {
        hull() for (a=[90, 210, 330]) rotate(a) translate([30, 0]) circle(7, $fn=24);
        for (a=[90, 210, 330]) rotate(a) translate([30, 0]) circle(3.3, $fn=16);
    } translate([0, 0, -0.5]) rotate_extrude($fn=48) translate([23.2, 0]) circle(1.35, $fn=10); }       // gorge du joint
    cylinder(r=21, h=58, $fn=48);                                             // corps de mesure dans l'huile
    translate([0, 0, 58 - eps]) cylinder(r1=21, r2=17, h=4, $fn=48);
    translate([0, 0, -18]) cylinder(r=14, h=14 + eps, $fn=40);
    translate([-10, 0, -12]) rotate([0, 0, 180]) cpm_embase(16, 12, 14);
}
module cpm_capteur_niveau_vis() translate(CPM_OL) for (a=[90, 210, 330]) rotate(a) translate([30, 0, -4]) rotate([180, 0, 0]) {
    cylinder(r=6, h=1, $fn=24); translate([0, 0, 1 - eps]) hex(10, 5); translate([0, 0, -16]) cylinder(r=3, h=16 + eps, $fn=16);
}
module cpm_capteur_niveau_joint() translate(CPM_OL) translate([0, 0, -0.5]) rotate_extrude($fn=48) translate([23.2, 0]) circle(1.3, $fn=10);

// ============================================================ 9. TEMPÉRATURE DU LIQUIDE (boîtier de sortie d'eau, bout de culasse côté boîte)
CPM_ECT = [55, 232, 95];
module cpm_sonde_eau() translate(CPM_ECT) {
    translate([0, 0, -16]) cylinder(r=4.5, h=16 + eps, $fn=24);               // élément CTN (laiton)
    cylinder(r=6, h=4, $fn=24);
}
module cpm_sonde_eau_corps() translate(CPM_ECT) {
    translate([0, 0, 4 - eps]) cylinder(r=8.5, h=6, $fn=32);
    translate([0, 0, 10 - eps]) cylinder(r=7.5, h=10, $fn=32);
    translate([0, 0, 20 - eps]) difference() { rbox_v([16, 13, 14], 2.5); translate([0, 0, 3]) rbox_v([12, 9, 14], 1.5); }
}
module cpm_sonde_eau_agrafe() translate(CPM_ECT) linear_extrude(height=2) difference() {   // agrafe de maintien
    union() { circle(13, $fn=40); translate([-2, -16]) square([4, 32]); }
    circle(9, $fn=32); translate([-30, -4]) square([30, 8]);
}
module cpm_sonde_eau_joint() translate(CPM_ECT) cpm_joint_torique(4.5, -4);

// ============================================================ 10. ARBRE À CAMES (sur le couvre-culasse, côté distribution, face à la cible)
CPM_CMP_Y = -192;
module cpm_capteur_cames()       translate([CPM_CAM[0], CPM_CMP_Y, CPM_HCC]) cpm_capteur_lecture(CPM_HCC - (CPM_CAM[1] + 27), 6.5);
module cpm_capteur_cames_vis()   translate([CPM_CAM[0], CPM_CMP_Y, CPM_HCC]) cpm_vis_bride(20, 4);
module cpm_capteur_cames_joint() translate([CPM_CAM[0], CPM_CMP_Y, CPM_HCC]) cpm_joint_torique(6.5, -3);

// ============================================================ 11. VILEBREQUIN (PMH)
// variante A (montée) : radial, au-dessus de la couronne cible du volant, à travers le carter d'embrayage
CPM_PMH_A = [0, 236, CPM_VIL_Z + CPM_VOL_R + 1 + 22];       // pied de l'oreille ; pointe à 1 mm des dents
module cpm_pmh_volant()     translate(CPM_PMH_A) rotate([0, 0, 180]) cpm_capteur_lecture(22, 7.5);
module cpm_pmh_volant_vis() translate(CPM_PMH_A) rotate([0, 0, 180]) cpm_vis_bride(20, 4);
// variante B : lecture d'une cible 60-2 derrière la poulie, capteur radial horizontal sur le carter de distribution
CPM_PMH_B_Y = -242;
module cpm_pmh_poulie() translate([83 + 30, CPM_PMH_B_Y, CPM_VIL_Z]) rotate([0, 90, 0]) rotate([0, 0, 180]) cpm_capteur_lecture(30, 7);
module cpm_pmh_poulie_cible() translate([0, CPM_PMH_B_Y + 3, CPM_VIL_Z]) rotate([90, 0, 0]) linear_extrude(height=5) difference() {
    polygon([for (i=[0:59]) let(a=i*6) each (i < 58)
        ? [[76*cos(a-2.6), 76*sin(a-2.6)], [82*cos(a-1.5), 82*sin(a-1.5)], [82*cos(a+1.5), 82*sin(a+1.5)], [76*cos(a+2.6), 76*sin(a+2.6)]]
        : [[76*cos(a-2.6), 76*sin(a-2.6)], [76*cos(a+2.6), 76*sin(a+2.6)]]]);
    circle(22.1, $fn=48);
}

// ============================================================ 12. SONDES LAMBDA
CPM_LA = [CPM_TURBO[0], 188, CPM_TURBO[1] + 30];          // amont : sur le coude de sortie de turbine, avant le catalyseur
CPM_LB = [CPM_CAT[0], CPM_CAT[1] + CPM_CAT_R + 6, -86];        // aval : entre catalyseur et filtre, face +Y
module cpm_lambda_amont() translate(CPM_LA) cpm_sonde_lambda([[0, 0, 48], [0, 0, 80], [30, 0, 100], [70, 0, 100]]);
module cpm_lambda_aval()  translate(CPM_LB) rotate([-90, 0, 0]) cpm_sonde_lambda([[0, 0, 48], [0, 0, 70], [30, 0, 90], [70, 0, 90]]);

// ============================================================ 13. TEMPÉRATURE DES GAZ (avant turbine, avant filtre à particules)
CPM_TG1 = [-125, 150, CPM_TURBO[1] + 28];
CPM_TG2 = [CPM_CAT[0], CPM_CAT[1] - CPM_CAT_R - 6, -96];
module cpm_tgaz_turbine() translate(CPM_TG1) cpm_sonde_temp_gaz([[0, 0, 29], [0, 0, 60], [30, 0, 80], [60, 0, 80]]);
module cpm_tgaz_fap()     translate(CPM_TG2) rotate([90, 0, 0]) cpm_sonde_temp_gaz([[0, 0, 29], [0, 0, 50], [-30, 0, 70], [-60, 0, 70]]);

// ============================================================ 14. PRESSION DIFFÉRENTIELLE (sur le tablier, deux flexibles vers les prises du filtre)
CPM_DP = [-275, CPM_CAT[1], 62];                // centre du boîtier ; embouts vers le bas en y = 110 et 130
CPM_DP_YS = [CPM_CAT[1] - 10, CPM_CAT[1] + 10];
CPM_DP_ZS = [-90, -212];                         // altitudes des prises amont / aval
CPM_DP_EMB_Z = 30;                               // bas des embouts
module cpm_capteur_dp() translate(CPM_DP) {
    rbox([30, 46, 34], 4, 10);
    for (y=[-10, 10]) translate([0, y, -17 - (CPM_DP[2] - 17 - CPM_DP_EMB_Z) + 1]) cylinder(r=4, h=CPM_DP[2] - 17 - CPM_DP_EMB_Z, $fn=20);  // embouts
    translate([0, 0, 16]) rotate([0, 0, 90]) cpm_embase(16, 12, 14);
    translate([CPM_TAB_X - CPM_DP[0], 0, 0]) {                                                       // patte plaquée sur le tablier
        rotate([0, 90, 0]) linear_extrude(height=3) difference() { rrect(22, 80, 5); for (y=[-CPM_DP_VIS, CPM_DP_VIS]) translate([0, y]) circle(3.3, $fn=16); }
        translate([3 - eps, -18, -8]) cube([CPM_DP[0] - CPM_TAB_X - 15 - 3 + 1, 36, 16]);
    }
}
CPM_DP_VIS = 32;                                 // vis de part et d'autre du boîtier
module cpm_capteur_dp_vis() for (y=[-CPM_DP_VIS, CPM_DP_VIS]) translate([CPM_TAB_X + 3, CPM_DP[1] + y, CPM_DP[2]]) rotate([0, 90, 0]) {
    cylinder(r=6, h=1, $fn=24); translate([0, 0, 1 - eps]) hex(10, 5); translate([0, 0, -16]) cylinder(r=3, h=16 + eps, $fn=16); }
module cpm_capteur_dp_flexibles() for (k=[0, 1]) {
    x = CPM_DP[0]; y = CPM_DP_YS[k];
    translate([x, y, CPM_DP_ZS[k] + 6]) difference() {                       // emmanchés sur les tubes rigides et sur les embouts
        cylinder(r=6.2, h=CPM_DP_EMB_Z + 12 - CPM_DP_ZS[k] - 6, $fn=24);
        translate([0, 0, -1]) cylinder(r=4.1, h=300, $fn=24);
    }
}

// ============================================================ 15. PÉDALE D'ACCÉLÉRATEUR (module suspendu au tablier, côté habitacle conducteur)
CPM_PED_Y = 360;
CPM_PIV = [CPM_TAB_X - 10 - 32, CPM_PED_Y, -70];
module cpm_pedale() {
    translate([CPM_TAB_X - 10 - 4, CPM_PED_Y, -60]) rotate([0, 90, 0]) linear_extrude(height=8 + eps, center=true) difference() { rrect(120, 70, 6); for (z=[-15, -108]) translate([z == -15 ? -45 : 48, 0]) circle(4.2, $fn=20); }  // platine
    hull() {                                                                                // carter du capteur
        translate([CPM_TAB_X - 10 - 8, CPM_PED_Y, -70]) rotate([0, 90, 0]) cylinder(r=26, h=2, $fn=40);
        translate(CPM_PIV + [0, -22, 0]) rotate([-90, 0, 0]) cylinder(r=24, h=44, $fn=48);
    }
    translate(CPM_PIV + [0, 22, 0]) rotate([-90, 0, 0]) cylinder(r=16, h=8, $fn=40);      // capteur à effet Hall, couvercle
    translate(CPM_PIV + [0, 30, 4]) rotate([0, 0, 90]) rotate([0, 0, 0]) cpm_embase(16, 18, 18);
    hull() {                                                                                // bras
        translate(CPM_PIV) rotate([-90, 0, 0]) cylinder(r=12, h=16, center=true, $fn=32);
        translate([CPM_PIV[0] - 70, CPM_PED_Y, -235]) rotate([-90, 0, 0]) cylinder(r=7, h=12, center=true, $fn=24);
    }
    translate([CPM_PIV[0] - 76, CPM_PED_Y, -250]) rotate([0, -18, 0]) {                     // patin
        rotate([0, 90, 0]) linear_extrude(height=10, center=true) rrect(95, 55, 10);
    }
}
module cpm_pedale_vis() for (z=[-15, -108]) translate([CPM_TAB_X - 10 - 8, CPM_PED_Y, z]) rotate([0, -90, 0]) { cylinder(r=8, h=1.5, $fn=24); translate([0, 0, 1.5 - eps]) hex(13, 7); translate([0, 0, -22]) cylinder(r=4, h=22 + eps, $fn=20); }

// ============================================================ CONTEXTE
module cpm_bloc() difference() {
    union() {
        translate([0, 0, -240]) linear_extrude(height=240 - eps) rrect(190, 2*CPM_LY, 15);
        translate([0, 0, -330]) linear_extrude(height=90 + eps) rrect(190, 2*CPM_LY - 20, 20);        // carter d'huile
        translate([CPM_KS[0] - 6, 0, CPM_KS[2]]) rotate([0, 90, 0]) cylinder(r=19, h=6, $fn=40);     // bossage du capteur de cliquetis
        translate([CPM_OP[0] - 6, CPM_OP[1], CPM_OP[2]]) rotate([0, 90, 0]) cylinder(r=15, h=6, $fn=32);
        translate([0, CPM_LY - eps, CPM_VIL_Z]) rotate([-90, 0, 0]) cylinder(r=30, h=CPM_VOL_Y - CPM_LY + 2*eps, $fn=40);  // bride de vilebrequin
        translate([0, -CPM_LY + eps, CPM_VIL_Z]) rotate([90, 0, 0]) cylinder(r=22, h=60, $fn=40);     // nez de vilebrequin
    }
    translate([CPM_KS[0] - 20, 0, CPM_KS[2]]) rotate([0, 90, 0]) cylinder(r=4, h=30, $fn=16);
    cpm_at(CPM_OP, "+X") cpm_alesage(6.5, 12);                                                        // prise de pression d'huile
    translate(CPM_OL) {                                                                              // capteur de niveau, par dessous
        translate([0, 0, -1]) cylinder(r=21.2, h=64, $fn=48);
        translate([0, 0, -0.5]) rotate_extrude($fn=48) translate([23.2, 0]) circle(1.35, $fn=10);
        for (a=[90, 210, 330]) rotate(a) translate([30, 0, -1]) cylinder(r=3.1, h=14, $fn=16);
    }
}
module cpm_culasse() difference() {
    union() {
        linear_extrude(height=CPM_HC) rrect(184, 2*CPM_LY, 10);
        translate([0, 0, CPM_HC - eps]) linear_extrude(height=CPM_HCC - CPM_HC) rrect(160, 2*CPM_LY - 8, 14);   // couvre-culasse
        // carter de distribution
        translate([0, -CPM_LY + eps, 0]) rotate([90, 0, 0]) linear_extrude(height=23) hull() {
            translate([0, CPM_VIL_Z]) circle(92, $fn=60); translate([CPM_CAM[0], CPM_CAM[1]]) circle(62, $fn=60); translate([-60, CPM_CAM[1]]) circle(50, $fn=60);
            translate([100, CPM_VIL_Z + 18]) circle(14, $fn=30);                                           // patte du capteur PMH (variante B)
        }
    }
    translate([CPM_CAM[0], -CPM_LY + 9, CPM_CAM[1]]) rotate([-90, 0, 0]) cylinder(r=12.2, h=2*CPM_LY - 18, $fn=32);     // tunnel d'arbre à cames
    translate([CPM_CAM[0], CPM_CMP_Y - 5, CPM_CAM[1]]) rotate([-90, 0, 0]) cylinder(r=27.5, h=10, $fn=60);              // logement de la cible
    translate([CPM_CAM[0], CPM_CMP_Y, CPM_HCC]) cpm_alesage(6.5, CPM_HCC - CPM_CAM[1] - 26, -3, 20);                     // capteur d'arbre à cames
    translate([0, -CPM_LY + 5, CPM_VIL_Z]) rotate([90, 0, 0]) cylinder(r=22.2, h=40, $fn=40);                           // passage du nez de vilebrequin
}
module cpm_arbre_cames() {
    translate([CPM_CAM[0], -CPM_LY + 10, CPM_CAM[1]]) rotate([-90, 0, 0]) cylinder(r=12, h=2*CPM_LY - 20, $fn=32);
    translate([CPM_CAM[0], CPM_CMP_Y + 4, CPM_CAM[1]]) rotate([90, 0, 0]) linear_extrude(height=8)       // cible à 4 segments
        union() { circle(18, $fn=40); for (a=[0, 90, 200, 290]) arc2d(17, 26, a, a + 40, 10); }
}
module cpm_volant() {
    translate([0, CPM_VOL_Y, CPM_VIL_Z]) rotate([-90, 0, 0]) {
        difference() { cylinder(r=CPM_VOL_R - 8, h=24, $fn=96); translate([0, 0, -1]) cylinder(r=26, h=30, $fn=32);
            for (k=[0:5]) rotate(k*60) translate([45, 0, -1]) cylinder(r=5, h=30, $fn=16); }
        translate([0, 0, 4]) linear_extrude(height=14) difference() {               // couronne cible 60-2 rapportée
            polygon([for (i=[0:59]) let(a=i*6) each (i < 58)
                ? [[(CPM_VOL_R-8)*cos(a-2.6), (CPM_VOL_R-8)*sin(a-2.6)], [CPM_VOL_R*cos(a-1.5), CPM_VOL_R*sin(a-1.5)], [CPM_VOL_R*cos(a+1.5), CPM_VOL_R*sin(a+1.5)], [(CPM_VOL_R-8)*cos(a+2.6), (CPM_VOL_R-8)*sin(a+2.6)]]
                : [[(CPM_VOL_R-8)*cos(a-2.6), (CPM_VOL_R-8)*sin(a-2.6)], [(CPM_VOL_R-8)*cos(a+2.6), (CPM_VOL_R-8)*sin(a+2.6)]]]);
            circle(CPM_VOL_R - 10, $fn=96);
        }
    }
}
module cpm_carter_embrayage() difference() {
    union() {
        translate([0, CPM_LY, CPM_VIL_Z]) rotate([-90, 0, 0]) rotate([0, 0, 180]) rotate_extrude(angle=180, $fn=96) translate([150, 0]) square([6, CPM_VOL_Y + 36 - CPM_LY]);
        translate(CPM_PMH_A) rotate([0, 0, 180]) cpm_bossage(12.5, 20, CPM_PMH_A[2] - CPM_VIL_Z - 151);    // bossage du capteur et de sa vis
    }
    translate(CPM_PMH_A) rotate([0, 0, 180]) cpm_alesage(7.5, 20, undef, 20);                              // le capteur débouche face à la couronne
}
module cpm_poulie() translate([0, -CPM_LY - 23 - 6, CPM_VIL_Z]) rotate([90, 0, 0]) difference() {
    rotate_extrude($fn=96) polygon(concat([[22.1, 0], [72, 0]], [for (k=[0:5]) each [[72, 3 + k*3.6], [69, 4.8 + k*3.6]]], [[72, 25], [22.1, 25]]));
    for (k=[0:3]) rotate(k*90 + 45) translate([46, 0, -1]) cylinder(r=9, h=30, $fn=24);
}
module cpm_admission() {
    for (i=[0:3]) translate([92, cpm_y(i), 45]) rotate([0, 90, 0]) cylinder(r=20, h=43, $fn=32);          // pipes
    difference() {
        union() {
            translate([165, 0, 10]) rbox([70, 380, 100], 18, 10);                                            // plénum
            translate(CPM_MAP) rotate([0, 0, 180]) cpm_bossage(16, 22, 16);                                  // bossage MAP
        }
        translate(CPM_MAP) rotate([0, 0, 180]) cpm_alesage(6, 16, -6, 22);
    }
    // boîtier papillon (alésage selon Y) et moteur de papillon
    translate(CPM_TB) rotate([-90, 0, 0]) {
        translate([0, 0, -32]) linear_extrude(height=10) rrect(96, 96, 14);
        translate([0, 0, -22]) difference() { cylinder(r=42, h=45, $fn=56); translate([0, 0, -1]) cylinder(r=32, h=47, $fn=56); }
        translate([0, 0, 23 - eps]) difference() { cylinder(r=27, h=17, $fn=48); translate([0, 0, -1]) cylinder(r=23, h=19, $fn=48); }   // embout de durite
        rotate([0, 90, 0]) translate([0, 0, -32]) cylinder(r=3, h=64, $fn=12);                          // axe et volet
        rotate([0, 0, 0]) translate([0, 0, 10]) rotate([20, 0, 0]) cylinder(r=31, h=2, center=true, $fn=48);
    }
    translate([CPM_TB[0] + 8, CPM_TB[1], CPM_TB[2] - 50]) rotate([-90, 0, 0]) cylinder(r=18, h=40, center=true, $fn=40);
}
module cpm_rampe() {
    translate([CPM_RAIL[0], CPM_RAIL_Y[0], CPM_RAIL[1]]) rotate([-90, 0, 0]) difference() {
        union() { cylinder(r=11, h=CPM_RAIL_Y[1] - CPM_RAIL_Y[0], $fn=32); cylinder(r=15, h=14, $fn=32); }     // rampe et embout du capteur
        translate([0, 0, -1]) cylinder(r=6.1, h=14, $fn=24);
    }
    for (i=[0:3]) {                                                                                       // injecteurs vers la culasse
        translate([CPM_RAIL[0], cpm_y(i), CPM_RAIL[1]]) cylinder(r=9, h=18, center=true, $fn=24);
        rod([CPM_RAIL[0], cpm_y(i), CPM_RAIL[1]], [86, cpm_y(i), 18], 7, 20);
    }
    for (k=[0, 1]) translate([CPM_RAIL[0], -60 + 120*k, CPM_RAIL[1] - 9]) rotate([0, 90, 0]) translate([0, 0, -17]) cylinder(r=6, h=17, $fn=16);   // pattes
}
module cpm_sortie_eau() difference() {
    union() {
        translate([CPM_ECT[0] - 5, CPM_LY + 17, 65]) rbox([60, 36, 60], 6, 8);
        translate([CPM_ECT[0] + 20, CPM_LY + 17, 62]) rotate([0, 90, 0]) cylinder(r=16, h=35, $fn=32);    // embout de durite
        translate([CPM_ECT[0], CPM_ECT[1], CPM_ECT[2] - 6]) cylinder(r=10, h=6, $fn=32);
    }
    translate(CPM_ECT) cpm_alesage(4.5, 16, -4);
}
module cpm_conduits_air() {
    // durite de suralimentation : sortie compresseur -> papillon (arrive dans l'axe de l'alésage du papillon)
    difference() { union() { pipe([[CPM_TURBO[0], CPM_SUR[0], CPM_TURBO[1] + 56], [CPM_TURBO[0] + 50, CPM_SUR[0], CPM_SUR[1]], [100, CPM_SUR[0], CPM_SUR[1]],
          [CPM_TB[0], CPM_SUR[0], 70], [CPM_TB[0], CPM_SUR[0], CPM_TB[2]], [CPM_TB[0], CPM_TB[1] + 40, CPM_TB[2]]], 30, 28);
    translate(CPM_PS) cpm_bossage(16, 22, 14); }                                                      // bossage du capteur
        translate(CPM_PS) cpm_alesage(6, 16, -6, 22); }
    // conduit d'air filtré : boîtier de filtre -> débitmètre -> entrée compresseur
    pipe([[CPM_DM_X[0] + 4, CPM_AIR[0], CPM_AIR[1]], [CPM_TURBO[0], CPM_AIR[0], CPM_AIR[1]], [CPM_TURBO[0], CPM_AIR[0], 70],
          [CPM_TURBO[0], 345, CPM_TURBO[1]]], 33, 28);
    rod([CPM_TURBO[0], 345, CPM_TURBO[1]], [CPM_TURBO[0], 309, CPM_TURBO[1]], 33, 40);                  // manchon sur l'entrée du compresseur
    pipe([[CPM_DM_X[1] - 4, CPM_AIR[0], CPM_AIR[1]], [260, CPM_AIR[0], CPM_AIR[1]]], 33, 28);
    translate([340, 370, 205]) rbox([180, 180, 130], 14, 10);                                           // boîtier de filtre à air
}
module cpm_echappement() difference() {
  union() {
    for (i=[0:3]) translate([-90, cpm_y(i), 50]) rotate([0, -90, 0]) cylinder(r=18, h=37, $fn=28);    // pipes
    translate([-125, -160, 50]) rotate([-90, 0, 0]) cylinder(r=26, h=370, $fn=40);                     // collecteur
    translate(CPM_TG1 - [0, 0, 10]) cylinder(r=9, h=10 + eps, $fn=24);
    // turbo : turbine, carter central, compresseur
    translate([CPM_TURBO[0], 205, CPM_TURBO[1]]) rotate([-90, 0, 0]) {
        cylinder(r=58, h=40, $fn=56);
        translate([0, 0, 40 - eps]) cylinder(r=28, h=17 + 2*eps, $fn=40);
        translate([0, 0, 57]) cylinder(r=62, h=38, $fn=56);
        translate([0, 0, 95 - eps]) cylinder(r=30, h=18, $fn=40);
    }
    // coude de sortie de turbine -> pot catalyseur + filtre
    pipe([[CPM_TURBO[0], 215, CPM_TURBO[1]], [CPM_TURBO[0], 172, CPM_TURBO[1]], [CPM_CAT[0], CPM_CAT[1], 22]], 30, 32);
    translate([CPM_LA[0], CPM_LA[1], CPM_LA[2] - 6]) cylinder(r=12, h=6 + eps, $fn=28);                // bossage lambda amont
    translate([CPM_CAT[0], CPM_CAT[1], 0]) {
        translate([0, 0, -10]) cylinder(r1=CPM_CAT_R, r2=30, h=30, $fn=56);
        translate([0, 0, -215]) cylinder(r=CPM_CAT_R, h=205, $fn=56);
        translate([0, 0, -245]) cylinder(r1=30, r2=CPM_CAT_R, h=30 + eps, $fn=56);
        translate([0, 0, -330]) cylinder(r=30, h=90, $fn=32);                                          // vers la ligne
        for (z=[-92, -100]) translate([0, 0, z]) cylinder(r=CPM_CAT_R + 2, h=2, $fn=56);               // jonction catalyseur / filtre
    }
    translate([CPM_LB[0], CPM_LB[1] - 10, CPM_LB[2]]) rotate([-90, 0, 0]) cylinder(r=12, h=10 + eps, $fn=28);   // bossages
    translate([CPM_TG2[0], CPM_TG2[1] + 10, CPM_TG2[2]]) rotate([90, 0, 0]) cylinder(r=9, h=10 + eps, $fn=24);
    // prises de pression amont / aval du filtre (tubes rigides vers les flexibles)
    for (k=[0, 1]) {
        y = CPM_DP_YS[k]; z = CPM_DP_ZS[k];
        pipe([[CPM_CAT[0] - CPM_CAT_R + 6, y, z], [CPM_DP[0], y, z], [CPM_DP[0], y, z + 10]], 4, 16);
    }
  }
    // perçages des sondes
    translate(CPM_LA) cpm_alesage_sonde(8.9, 12, 6, 36);
    translate(CPM_LB) rotate([-90, 0, 0]) cpm_alesage_sonde(8.9, 12, 6, 36);
    translate(CPM_TG1) cpm_alesage_sonde(6, 10, 3, 30);
    translate(CPM_TG2) rotate([90, 0, 0]) cpm_alesage_sonde(6, 10, 3, 30);
}
module cpm_tablier() {
    difference() {
        translate([CPM_TAB_X - 10, -60, -340]) cube([10, 520, 560]);                                 // tablier (partiel)
        for (y=[-CPM_DP_VIS, CPM_DP_VIS]) translate([CPM_TAB_X - 20, CPM_DP[1] + y, CPM_DP[2]]) rotate([0, 90, 0]) cylinder(r=3.1, h=30, $fn=16);
        for (z=[-15, -108]) translate([CPM_TAB_X - 20, CPM_PED_Y, z]) rotate([0, 90, 0]) cylinder(r=4.1, h=30, $fn=20);
    }
    translate([CPM_TAB_X - 10 - 260 + eps, 270, -340]) cube([260, 190, 10]);                           // plancher du pied conducteur
}
