// Thème BATTERIE DE TRACTION — pack haute tension sous le plancher d'une compacte électrique.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au sol, à l'aplomb de
// l'essieu avant. Unités : mm.
// Pack (comme la scène vehicule_ev) : de x = -2530 (essieu arrière) à x = -430 (derrière les roues avant),
// 2100 × 1360 × 122 mm, fond à z = 140. 12 modules en 2 rangées sur une plaque de refroidissement intégrée au bac ;
// à l'avant du pack : boîte de jonction (contacteurs, précharge, fusible, capteur de courant), pyrofusible,
// calculateur BMS, connecteurs haute tension, basse tension et de refroidissement ; à l'arrière, sous la banquette :
// sectionneur de service (son emplacement varie fortement selon les constructeurs : sous la banquette, sous le
// capot, dans la boîte à fusibles). Architecture « modules » : les packs « cell-to-pack » n'ont pas de modules.
// Toutes les pièces sont modélisées en position montée ; l'éclaté est fait par le visualiseur (sortie du pack -Z).
include <common.scad>

// ---------- cotes générales
BTR_X0 = -2530; BTR_X1 = -430;              // arrière / avant du bac
BTR_XC = (BTR_X0 + BTR_X1) / 2;
BTR_W  = 1360;                               // largeur hors tout
BTR_Z0 = 140;                                // dessous du bac
BTR_ZT = 252;                                // plan de joint (haut des parois)
BTR_PLATE_Z = 146;                           // dessus du fond / dessous de la plaque froide
BTR_MOD_Z = 166;                             // dessous des modules
BTR_MOD = [260, 580, 82];                    // module : X, Y, Z
function btr_mx(i) = -2350 + 290*i;          // centres des modules le long de X (i = 0 à 5)
BTR_ROWS = [315, -315];                      // centres des rangées (Y)
BTR_BDU = [-620, -30, 166];                  // boîte de jonction (centre du socle, dessous)
BTR_SP  = [-2388, 0];                        // sectionneur de service (x, y)
BTR_FLANGE_Y = 715;                          // axe des fixations latérales
function btr_fx(k) = -2420 + 315*k;          // fixations latérales (k = 0 à 6)
BTR_TRAV = [-2360, -765];                    // traverse centrale (début et fin en x)
BTR_CENTRAL = [-2060, -1490, -920];          // fixations centrales (x), y = 0

// ============================================================ BAC INFÉRIEUR (structure, bas de caisse)
module btr_bac() {
    difference() {
        translate([BTR_XC, 0, BTR_Z0]) linear_extrude(height=BTR_ZT - BTR_Z0) rrect(BTR_X1 - BTR_X0, BTR_W, 40);
        translate([BTR_XC, 0, BTR_PLATE_Z]) linear_extrude(height=200) rrect(BTR_X1 - BTR_X0 - 50, BTR_W - 50, 20);
        for (y=[-200, -110, 150, 300]) translate([BTR_X1 - 30, y, 205]) rotate([0, 90, 0]) cylinder(r=17.05, h=60, $fn=28);   // traversées avant
        for (x=BTR_CENTRAL) translate([x, 0, BTR_Z0 - 10]) cylinder(r=7, h=30, $fn=20);                                    // fixations centrales
        translate([BTR_X1 - 30, -400, 225]) rotate([0, 90, 0]) cylinder(r=14, h=60, $fn=24);                              // évent
    }
    // brides latérales de fixation au bas de caisse
    for (s=[-1, 1]) translate([BTR_XC, s*(BTR_W/2 + 28), 196]) linear_extrude(height=14) difference() {
        square([BTR_X1 - BTR_X0 - 120, 60], center=true);
        for (k=[0:6]) translate([btr_fx(k) - BTR_XC, s*(BTR_FLANGE_Y - BTR_W/2 - 28)]) circle(6.5, $fn=20);
    }
    for (s=[-1, 1]) for (k=[0:6]) translate([btr_fx(k), s*(BTR_W/2 + 10), 160]) linear_extrude(height=36) polygon([[34, -s*0], [54, 0], [54, s*48], [34, s*48]]);  // goussets
    // traverse centrale et douilles des fixations centrales
    difference() {
        union() {
            translate([BTR_TRAV[0], -15, BTR_PLATE_Z - eps]) cube([BTR_TRAV[1] - BTR_TRAV[0], 30, 81]);       // s'arrête avant la boîte de jonction ; les pattes des modules s'y posent
            for (x=BTR_CENTRAL) translate([x, 0, BTR_PLATE_Z]) cylinder(r=22, h=81, $fn=32);
        }
        for (x=BTR_CENTRAL) translate([x, 0, BTR_Z0 - 10]) cylinder(r=7, h=120, $fn=20);
        for (x=[-790, -822]) translate([x, 0, BTR_PLATE_Z + 11]) rotate([90, 0, 0]) cylinder(r=9, h=60, center=true, $fn=24);   // passage des collecteurs
    }
    // raidisseurs sous le fond
    for (k=[0:5]) translate([btr_mx(k) + 145, 0, BTR_Z0 - 6]) linear_extrude(height=6.01) square([30, BTR_W - 120], center=true);
}

// ============================================================ PLAQUE DE REFROIDISSEMENT (canaux, collecteurs, raccords avant)
module btr_plaque() {
    translate([0, 0, BTR_PLATE_Z]) linear_extrude(height=6) difference() {                             // fendue au droit de la traverse centrale
        translate([BTR_XC - 90, 0]) rrect(1860, BTR_W - 70, 16);
        translate([BTR_TRAV[0] - 2, -16.5]) square([BTR_TRAV[1] - BTR_TRAV[0] + 4, 33]);
        for (x=BTR_CENTRAL) translate([x, 0]) circle(23.5, $fn=32);
    }
    translate([BTR_XC - 90, 0, BTR_PLATE_Z + 6 - eps]) linear_extrude(height=14.02) for (s=[-1, 1]) for (k=[0:9])            // canaux
        translate([0, s*(60 + k*56)]) square([1800, 30], center=true);
    for (x=[-790, -822]) translate([x, 0, BTR_PLATE_Z + 11]) rotate([90, 0, 0]) cylinder(r=8.5, h=1180, center=true, $fn=24);   // collecteurs aller / retour
    // raccords rapides de liquide à travers la paroi avant
    for (k=[0, 1]) let(y=[-200, -110][k], x0=[-790, -822][k]) {
        translate([x0, y, BTR_PLATE_Z + 11]) rotate([0, 90, 0]) cylinder(r=8, h=-470 - x0, $fn=24);
        translate([-470, y, BTR_PLATE_Z + 3]) cylinder(r=8, h=205 - BTR_PLATE_Z - 3, $fn=24);
        translate([-470, y, 205]) sphere(10, $fn=24);
        translate([-470, y, 205]) rotate([0, 90, 0]) cylinder(r=10, h=40, $fn=24);
        translate([BTR_X1 - 20, y, 205]) rotate([0, 90, 0]) { cylinder(r=17, h=20, $fn=28); translate([0,0,20-eps]) cylinder(r=11, h=26, $fn=24); }
    }
}

// ============================================================ MODULES (×12), l'un représenté ouvert (cellules visibles)
module btr_module_boitier(cover=true) {
    // plaques d'extrémité, sangles latérales, couvercle, bornes
    for (s=[-1, 1]) translate([0, s*(BTR_MOD[1]/2 - 9), BTR_MOD[2]/2]) rbox([BTR_MOD[0], 18, BTR_MOD[2]], 3, 8);
    for (s=[-1, 1], z=[18, 64]) translate([s*(BTR_MOD[0]/2 + 1), 0, z]) cube([3, BTR_MOD[1] - 4, 12], center=true);
    translate([0, 0, 2]) cube([BTR_MOD[0] - 4, BTR_MOD[1] - 30, 4], center=true);
    if (cover) translate([0, 0, BTR_MOD[2] - 4]) linear_extrude(height=6) difference() {
        rrect(BTR_MOD[0] - 6, BTR_MOD[1] - 30, 8);
        for (k=[-4:4]) translate([0, k*58]) square([BTR_MOD[0] - 60, 4], center=true);
    }
    for (s=[-1, 1]) translate([s*90, s*(BTR_MOD[1]/2 - 30), BTR_MOD[2]]) { cylinder(r=11, h=10, $fn=24); translate([0,0,10-eps]) cylinder(r=5, h=7, $fn=16); }
    for (s=[-1, 1]) translate([0, s*(BTR_MOD[1]/2 + 6), BTR_MOD[2] - 14]) difference() { cube([60, 14, 10], center=true); cylinder(r=4, h=12, center=true, $fn=12); }
}
module btr_cellules() for (k=[0:11]) translate([0, -BTR_MOD[1]/2 + 40.8 + k*45.3, 3.95]) {
    translate([0, 0, 0]) linear_extrude(height=70) rrect(BTR_MOD[0] - 22, 42, 3);
    for (s=[-1, 1]) translate([s*70, 0, 70]) rbox_v([24, 16, 6], 2);
    translate([0, 0, 70]) linear_extrude(height=1.5) rrect(16, 8, 3);
}
module btr_at_module(i, r) translate([btr_mx(i), BTR_ROWS[r], BTR_MOD_Z]) children();
// un module sur deux est retourné : les bornes voisines se font face et les barres les relient en série
module btr_sens(i, r) mirror([0, (i + r) % 2, 0]) children();
module btr_modules() for (i=[0:5], r=[0, 1]) if (!(i == 0 && r == 0)) btr_at_module(i, r) btr_sens(i, r) btr_module_boitier();
module btr_module_ouvert() btr_at_module(0, 0) btr_module_boitier(false);
module btr_module_cellules() btr_at_module(0, 0) btr_cellules();

// ============================================================ BARRES OMNIBUS ET CÂBLES INTERNES
BTR_BZ = BTR_MOD_Z + BTR_MOD[2] + 10;          // dessus des bornes : plan des barres
module btr_barres() {
    for (r=[0, 1], i=[0:4]) let(s = ((i + r) % 2 == 0) ? 1 : -1) translate([btr_mx(i) + 145, BTR_ROWS[r] + s*(BTR_MOD[1]/2 - 30), BTR_BZ])
        linear_extrude(height=4) difference() { rrect(150, 30, 8); for (x=[-55, 55]) translate([x, 0]) circle(5.1, $fn=16); }
}
// barres de départ : du premier module de chaque rangée au sectionneur (arrière), du dernier à la boîte de jonction (avant)
module btr_cables_internes() {
    for (s=[-1, 1]) translate([0, 0, BTR_BZ]) linear_extrude(height=4) difference() {
        translate([btr_mx(0) - 90, s*57]) square([20, 18], center=true); translate([btr_mx(0) - 90, s*55]) circle(5.1, $fn=16); }
    translate([0, 0, BTR_BZ]) linear_extrude(height=4) difference() {                                    // rangée droite -> contacteur
        union() { translate([btr_mx(5) + 80, -150]) square([20, 107]); translate([btr_mx(5) + 80, -150]) square([140, 20]); }
        translate([btr_mx(5) + 90, -55]) circle(5.1, $fn=16); }
    translate([0, 0, BTR_BZ]) linear_extrude(height=4) difference() {                                    // rangée gauche -> capteur de courant
        union() { translate([btr_mx(5) + 80, 30]) square([20, 37]); translate([btr_mx(5) + 80, 30]) square([70, 20]); }
        translate([btr_mx(5) + 90, 55]) circle(5.1, $fn=16); }
    translate([-756.9, 30, 215]) cube([7, 20, BTR_BZ + 4 - 215]);
}

// ============================================================ CALCULATEUR (BMS) ET CARTES DE SURVEILLANCE
module btr_bms() translate([-600, 470, 166]) {
    difference() { translate([0, 0, 22]) rbox([200, 150, 44], 6); }
    for (x=[-60, 0, 60]) translate([x, -76, 30]) difference() { rbox([40, 14, 20], 3); translate([0, -4, 0]) rbox([34, 10, 16], 2); }
    for (x=[-1, 1], y=[-1, 1]) translate([x*108, y*60, 0]) difference() { cylinder(r=9, h=6, $fn=20); translate([0,0,-1]) cylinder(r=4, h=8, $fn=12); }
}
module btr_cmu() for (i=[0:5], r=[0, 1]) if (!(i == 0 && r == 0)) translate([btr_mx(i), BTR_ROWS[r], BTR_MOD_Z + BTR_MOD[2] + 2])
    { translate([0, 0, 5]) rbox([110, 170, 10], 3); translate([40, -60, 12]) rbox([20, 30, 6], 2); }
module btr_faisceau_bt() pipe([for (i=[0:5]) [btr_mx(i) + 40, 0, BTR_MOD_Z + BTR_MOD[2] + 12], [-775, 0, 240], [-738, 10, 237], [-735, 64, 237], [-680, 330, 235], [-600, 392, 204]], 3, 10);

// ============================================================ BOÎTE DE JONCTION (BDU)
module btr_bdu_boitier() translate(BTR_BDU) {
    translate([0, 0, 15]) rbox([240, 560, 30], 6);
    for (x=[-1, 1], y=[-1, 1]) translate([x*110, y*270, 30]) cylinder(r=8, h=6, $fn=20);
}
module btr_bdu_contacteurs() translate(BTR_BDU) for (y=[-210, -110]) translate([-50, y, 30]) {
    rcyl(30, 50, 4); translate([0, 0, 50]) for (s=[-1, 1]) translate([s*14, 0, -eps]) cylinder(r=7, h=10, $fn=6);
    translate([0, 26, 36]) rbox([16, 14, 18], 2);
}
module btr_bdu_precharge() translate(BTR_BDU + [60, -200, 30]) {
    rcyl(17, 46, 3);
    translate([0, 80, 0]) difference() { translate([0, 0, 16]) rbox([50, 70, 32], 3); for (k=[-2:2]) translate([0, k*12, 32]) cube([60, 5, 20], center=true); }
}
module btr_bdu_fusible() translate(BTR_BDU + [60, 10, 30]) { translate([0, 0, 18]) rbox([80, 34, 36], 4); for (s=[-1, 1]) translate([s*45, 0, 26]) cylinder(r=7, h=14, $fn=6); }
module btr_bdu_capteur() translate(BTR_BDU + [-50, 70, 30]) { difference() { translate([0, 0, 22]) rbox([60, 30, 44], 4); translate([0, 0, 22]) cube([26, 40, 8], center=true); }
                                                            translate([0, 20, 34]) rbox([24, 14, 14], 2); }
module btr_bdu_barres() translate(BTR_BDU + [0, 0, 30]) {
    for (y=[-210, -110]) translate([-50, y, 60]) linear_extrude(height=4) hull() { circle(10, $fn=20); translate([100, 10 - (y + 210)*0, 0]) circle(10, $fn=20); }
    translate([-50, 70, 22]) cube([160, 22, 6], center=true);
    translate([60, -140, 40]) cube([20, 160, 4], center=true);
}

// ============================================================ PYROFUSIBLE
module btr_pyrofusible() translate([-560, 215, 214.95]) {
    rotate([0, 90, 0]) { cylinder(r=19, h=56, center=true, $fn=40); for (s=[-1, 1]) translate([0, 0, s*28]) cylinder(r=14, h=6, center=true, $fn=6); }
    translate([0, 0, 20]) rbox([20, 18, 14], 2);
    for (s=[-1, 1]) translate([s*56, 0, -4]) linear_extrude(height=4) difference() { square([56, 26], center=true); translate([s*12, 0]) circle(4.5, $fn=16); }
}

// ============================================================ SECTIONNEUR DE SERVICE (embase sur le pack + poignée)
module btr_sectionneur_embase() translate([BTR_SP[0], BTR_SP[1], 257.1]) {
    translate([0, 0, 0]) linear_extrude(height=8) rrect(130, 96, 10);
    translate([0, 0, 8 - eps]) difference() { linear_extrude(height=36) rrect(96, 70, 10); translate([0, 0, 6]) linear_extrude(height=40) rrect(82, 56, 8); }
    for (x=[-1, 1], y=[-1, 1]) translate([x*54, y*38, 8]) cylinder(r=5, h=4, $fn=6);
}
module btr_sectionneur_poignee() translate([BTR_SP[0], BTR_SP[1], 271.1]) {
    linear_extrude(height=36) rrect(80, 54, 8);
    translate([0, 0, 36]) hull() for (x=[-36, 36]) translate([x, 0, 0]) rotate([90, 0, 0]) cylinder(r=10, h=40, center=true, $fn=24);   // levier de verrouillage
}

// ============================================================ JOINT, COUVERCLE ET VIS
module btr_joint() translate([BTR_XC, 0, BTR_ZT]) linear_extrude(height=2) difference() { rrect(BTR_X1 - BTR_X0 - 4, BTR_W - 4, 38); rrect(BTR_X1 - BTR_X0 - 34, BTR_W - 34, 24); }
module btr_couvercle() difference() {
    union() {
        translate([BTR_XC, 0, BTR_ZT + 2]) linear_extrude(height=3) rrect(BTR_X1 - BTR_X0, BTR_W, 40);
        translate([BTR_XC - 20, 0, BTR_ZT + 2]) hull() { linear_extrude(height=3) rrect(BTR_X1 - BTR_X0 - 120, BTR_W - 120, 30);
                                                         translate([0, 0, 10]) linear_extrude(height=3) rrect(BTR_X1 - BTR_X0 - 180, BTR_W - 180, 24); }
        for (s=[-1, 1]) translate([BTR_XC - 20, s*300, BTR_ZT + 15 - eps]) linear_extrude(height=3) square([BTR_X1 - BTR_X0 - 260, 40], center=true);   // nervures
    }
    translate([BTR_XC - 20, 0, BTR_ZT + 1]) hull() { linear_extrude(height=1.5) rrect(BTR_X1 - BTR_X0 - 126, BTR_W - 126, 27);             // creux, parallèle à l'emboutissage
                                                      translate([0, 0, 8]) linear_extrude(height=4.2) rrect(BTR_X1 - BTR_X0 - 186, BTR_W - 186, 21); }
    translate([BTR_SP[0], BTR_SP[1], BTR_ZT]) linear_extrude(height=40) rrect(100, 74, 10);                                    // passage du sectionneur
    for (p=btr_vis_pos()) translate([p[0], p[1], BTR_ZT]) cylinder(r=4.5, h=10, $fn=12);
}
function btr_vis_pos() = concat([for (s=[-1, 1], k=[0:13]) [BTR_X0 + 60 + k*152, s*(BTR_W/2 - 14)]],
                               [for (x=[BTR_X0 + 14, BTR_X1 - 14], k=[0:7]) [x, -BTR_W/2 + 110 + k*163]]);
module btr_vis_couvercle() for (p=btr_vis_pos()) translate([p[0], p[1], BTR_ZT + 5]) { cylinder(r=8, h=1.5, $fn=20); translate([0,0,1.5-eps]) cylinder(r=6.4, h=4, $fn=6); }

// ============================================================ CONNECTEURS ET CÂBLES HAUTE TENSION (vers l'avant), CONNECTEUR BMS
module btr_embase_ht() translate([BTR_X1, 150, 205]) rotate([0, 90, 0]) {
    linear_extrude(height=8) rrect(80, 120, 8);
    translate([0, 0, 8 - eps]) difference() { linear_extrude(height=34) rrect(56, 96, 8); translate([0, 0, 6]) linear_extrude(height=40) rrect(46, 86, 6); }
}
module btr_fiche_ht() translate([BTR_X1 + 36, 150, 205]) rotate([0, 90, 0]) { linear_extrude(height=46) rrect(64, 104, 10); translate([0, 0, 22]) rbox([70, 30, 26], 4); }
module btr_cables_ht() for (s=[-1, 1]) pipe([[BTR_X1 + 80, 150 + s*26, 205], [-300, 150 + s*26, 205], [-160, 90 + s*26, 260], [-60, 40 + s*26, 330]], 11, 20);
module btr_connecteur_bt() translate([BTR_X1, 300, 205]) rotate([0, 90, 0]) { cylinder(r=17, h=24, $fn=32); translate([0, 0, 24]) cylinder(r=19, h=30, $fn=32);
                                                                               translate([0, 0, 54]) cylinder(r=8, h=40, $fn=16); }

// ============================================================ VALVE D'ÉQUILIBRAGE DE PRESSION (évent à membrane)
module btr_valve() translate([BTR_X1, -400, 225]) rotate([0, 90, 0]) {
    cylinder(r=21, h=4, $fn=40); translate([0, 0, 4 - eps]) cylinder(r=16, h=10, $fn=36);
    translate([0, 0, 14 - eps]) difference() { cylinder(r=19, h=10, $fn=36); for (a=[0:60:300]) rotate(a) translate([14, 0, 4]) cube([10, 5, 8], center=true); }
    translate([0, 0, -14]) cylinder(r=12, h=14 + eps, $fn=24);
}

// ============================================================ FIXATIONS AU BAS DE CAISSE
module btr_vis_fixation() {
    for (s=[-1, 1], k=[0:6]) translate([btr_fx(k), s*BTR_FLANGE_Y, 196]) rotate([180, 0, 0]) {
        cylinder(r=11, h=2, $fn=24); translate([0, 0, 2 - eps]) cylinder(r=9.2, h=8, $fn=6); translate([0, 0, -50]) cylinder(r=5.5, h=50 + eps, $fn=16); }
    for (x=BTR_CENTRAL) translate([x, 0, BTR_Z0]) rotate([180, 0, 0]) {
        cylinder(r=13, h=3, $fn=24); translate([0, 0, 3 - eps]) cylinder(r=10.5, h=9, $fn=6); translate([0, 0, -84]) cylinder(r=6, h=84 + eps, $fn=16); }
}

// ============================================================ LIQUIDE DE REFROIDISSEMENT DE BATTERIE (bidon 5 L, hors véhicule)
module btr_bidon() translate([-250, 620, 140]) {
    difference() { linear_extrude(height=250) rrect(190, 120, 18); translate([40, 0, 200]) cube([60, 40, 80], center=true); }
    translate([40, 0, 180]) rotate([90, 0, 0]) rotate_extrude($fn=32) translate([42, 0]) circle(9, $fn=12);  // poignée
    translate([-55, 0, 250 - eps]) cylinder(r=20, h=22, $fn=32);
}
module btr_bidon_bouchon() translate([-305, 620, 140 + 268]) { cylinder(r=24, h=20, $fn=36); }
