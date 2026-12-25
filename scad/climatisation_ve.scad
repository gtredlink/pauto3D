// Thème CLIMATISATION ET POMPE À CHALEUR (VÉHICULE ÉLECTRIQUE) — circuit de fluide frigorigène.
// Compresseur électrique haute tension (spirales, onduleur intégré, sans poulie ni embrayage) -> condenseur en
// façade (bouteille déshydratante intégrée) -> détendeurs électroniques -> évaporateur (habitacle) et
// refroidisseur de batterie (chiller, partagé avec la gestion thermique) -> retour au compresseur.
// En mode pompe à chaleur, des électrovannes inversent le rôle des échangeurs (l'échangeur de façade capte la chaleur
// de l'air extérieur). Architecture représentative : nombre de vannes et d'échangeurs, condenseur à eau, fluide
// (R1234yf, R744 ou R290) varient selon les constructeurs.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au sol, à l'aplomb de
// l'essieu avant. Unités : mm. Condenseur devant le radiateur basse température (x = 735) ; compresseur en bas à
// l'avant gauche du compartiment ; évaporateur derrière le tablier (x < -500) ; chiller bas près du tablier, à droite.
// Toutes les pièces sont modélisées en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

CLV_COND = [735, 0, 425];               // centre du condenseur
CLV_COND_S = [16, 640, 370];
CLV_REC  = [735, 385, 270];             // bouteille déshydratante (axe vertical, bas)
CLV_CMP  = [520, 100, 330];             // compresseur : centre de la face arrière (axe +Y)
CLV_TAB  = -500;                        // tablier
CLV_EVAP = [-700, -60, 720];
CLV_CH   = [-330, -430, 380];           // refroidisseur de batterie (comme le thème gestion thermique)

module clv_yz() multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();     // dessin YZ, extrusion +X
module clv_py(p) translate(p) rotate([-90, 0, 0]) children();                          // +Z local -> +Y monde
module clv_conn(w=22, d=16, h=18) difference() { rbox_v([w, d, h], 3); translate([0, 0, 4]) rbox_v([w - 5, d - 5, h], 2); }

// ============================================================ COMPRESSEUR ÉLECTRIQUE HAUTE TENSION (spirales)
module clv_compresseur() {
    clv_py(CLV_CMP) {
        rcyl(64, 210, 8, fn_mid);
        for (k=[0:5]) translate([0, 0, 30 + k*28]) cylinder(r=67, h=6, $fn=fn_mid);                    // nervures
        translate([0, 0, 210 - eps]) cylinder(r=40, h=10, $fn=48);
    }
    translate(CLV_CMP + [0, 250, 10]) rbox([150, 70, 150], 10);                                         // onduleur intégré
    // bride des orifices aspiration / refoulement (dessus)
    translate(CLV_CMP + [0, 50, 62]) rbox([70, 90, 24], 6);
    for (y=[25, 75]) translate(CLV_CMP + [0, y, 70]) cylinder(r=y == 25 ? 13 : 10, h=24, $fn=28);
    // pattes de fixation
    for (p=[[60, 20, -60], [60, 190, -60], [-60, 100, -60]]) translate(CLV_CMP + p) difference() { rbox([30, 30, 28], 4); rotate([0, 90, 0]) cylinder(r=11, h=40, center=true, $fn=24); }
}
module clv_compresseur_connecteurs() {
    translate(CLV_CMP + [40, 292.9, 30]) rotate([-90, 0, 0]) rbox_v([50, 34, 16], 5);                    // embase haute tension
    translate(CLV_CMP + [-40, 292.9, 40]) rotate([-90, 0, 0]) clv_conn(24, 18, 16);                       // basse tension (commande)
}
module clv_compresseur_ht() pipe([CLV_CMP + [40, 309.5, 30], CLV_CMP + [40, 360, 30], CLV_CMP + [-120, 420, -40], [250, 520, 260]], 9, 16);
module clv_silentblocs() for (p=[[60, 20, -60], [60, 190, -60], [-60, 100, -60]]) translate(CLV_CMP + p) rotate([0, 90, 0]) difference() {
    cylinder(r=11, h=34, center=true, $fn=24); cylinder(r=5, h=36, center=true, $fn=12); }

// ============================================================ CONDENSEUR (échangeur de façade) ET BOUTEILLE DÉSHYDRATANTE
module clv_condenseur() translate(CLV_COND) clv_yz() {
    linear_extrude(height=CLV_COND_S[0] - 4, center=true) square([CLV_COND_S[1] - 2, CLV_COND_S[2]], center=true);
    linear_extrude(height=CLV_COND_S[0], center=true) for (k=[0:40]) translate([0, -CLV_COND_S[2]/2 + 5 + k*9]) square([CLV_COND_S[1] - 2, 2.6], center=true);
}
CLV_YB = 334;                           // y des brides du condenseur (au-delà du radiateur)
module clv_condenseur_boites() {
    for (s=[-1, 1]) translate(CLV_COND + [0, s*(CLV_COND_S[1]/2 + 12), 0]) cylinder(r=14, h=CLV_COND_S[2] + 20, center=true, $fn=28);
    difference() {                                                                                                 // bouteille creuse et ses deux liaisons
      union() { translate(CLV_REC) cylinder(r=26, h=300, $fn=40);
        for (z=[CLV_COND[2] + 140, CLV_COND[2] - 140]) hull() { translate(CLV_COND + [0, CLV_COND_S[1]/2 + 12, z - CLV_COND[2]]) sphere(12, $fn=16); translate([CLV_REC[0], CLV_REC[1], z]) sphere(12, $fn=16); } }
      translate(CLV_REC + [0, 0, 8]) cylinder(r=22.5, h=300, $fn=40);
    }
    for (z=[590, 260]) translate([CLV_COND[0] - 12, CLV_YB, z]) rotate([0, -90, 0]) rbox_v([30, 24, 24], 4);  // brides d'entrée / sortie
    for (s=[-1, 1], z=[-1, 1]) translate(CLV_COND + [0, s*(CLV_COND_S[1]/2 + 12), z*(CLV_COND_S[2]/2 + 16)]) rotate([0, 90, 0]) cylinder(r=6, h=20, center=true, $fn=16);
}
module clv_deshydrateur() translate(CLV_REC + [0, 0, 120]) { cylinder(r=18, h=150, $fn=32); translate([0, 0, 150 - eps]) cylinder(r=8, h=31, $fn=16); translate([0, 0, 180]) cylinder(r=28, h=14, $fn=6); for (z=[10, 140]) translate([0, 0, z]) cylinder(r=21, h=4, $fn=32); }

// ============================================================ ÉVAPORATEUR (derrière le tablier)
module clv_evaporateur() translate(CLV_EVAP) {
    clv_yz() linear_extrude(height=60, center=true) difference() { square([260, 220], center=true);
        for (k=[0:22]) translate([0, -105 + k*9.5]) square([250, 2], center=true); }
    translate([0, -136, 0]) cube([66, 12, 230], center=true); translate([0, 136, 0]) cube([66, 12, 230], center=true);
    for (p=[[-132, 7], [-168, 10]]) translate([123, p[0] - CLV_EVAP[1], 780 - CLV_EVAP[2]]) rotate([0, 90, 0]) cylinder(r=p[1], h=186, center=true, $fn=20);   // tubulures vers le tablier
}

// ============================================================ REFROIDISSEUR DE BATTERIE (CHILLER)
module clv_chiller() translate(CLV_CH) {
    for (k=[0:11]) translate([0, 0, -35 + k*5.8]) rbox_v([140, 92, 4.6], 6);
    rbox_v([134, 86, 72], 5);                                                                                  // plaques brasées entre elles
    translate([0, 0, -38]) rbox_v([146, 98, 6], 8); translate([0, 0, 36]) rbox_v([146, 98, 6], 8);
    translate([-30, 0, 39]) rbox([56, 70, 26], 4);
    for (y=[-30, 30]) translate([70, y, -10]) rotate([0, 90, 0]) cylinder(r=9.5, h=36, $fn=24);                  // embouts de liquide
}

// ============================================================ DÉTENDEURS ÉLECTRONIQUES (×3) ET ÉLECTROVANNES (×2)
module clv_exv(p, rz=0, ports=[-1, 1]) translate(p) rotate(rz) {       // ports : raccords de conduite représentés (selon Y local)
    rbox([44, 36, 36], 4);
    translate([0, 0, 18]) cylinder(r=17, h=40, $fn=36);                                                               // bobine du moteur pas à pas
    translate([0, 0, 58]) cylinder(r=12, h=6, $fn=28);
    translate([20, 0, 44]) rotate([0, 90, 0]) clv_conn(16, 18, 16);
    for (s=ports) translate([0, s*(18 - eps), 0]) rotate([s*-90, 0, 0]) cylinder(r=7, h=14, $fn=20);
}
CLV_EXV = [[CLV_TAB + 48, -132, 780], [CLV_CH[0] - 6, CLV_CH[1], CLV_CH[2] + 52 + 18], [650, 385, 318]];
module clv_exv_evap() clv_exv(CLV_EXV[0], 90);
module clv_exv_chiller() clv_exv(CLV_EXV[1], 0, [1]);            // posé sur la bride du refroidisseur : sortie par l'embase
module clv_exv_pac() clv_exv(CLV_EXV[2]);
module clv_electrovanne(p) translate(p) { rbox([36, 30, 30], 4); translate([0, 0, 15]) cylinder(r=14, h=34, $fn=32); translate([0, 0, 49]) clv_conn(18, 14, 14); }
CLV_EV = [[560, 300, 600], [-160, -300, 640]];
module clv_electrovannes() for (p=CLV_EV) clv_electrovanne(p);

// ============================================================ CONDUITES (haute pression fines, basse pression grosses)
// chaque conduite arrive dans l'axe de son raccord et s'y arrête (rayon du tube : 5 en HP, 8 en BP)
CLV_HP = [
    [CLV_CMP + [0, 75, 98.5], CLV_CMP + [0, 75, 200], [480, 300, 600], [537.5, 300, 600]],                                         // refoulement -> électrovanne
    [[582.5, 300, 600], [610, 310, 596], [640, CLV_YB, 590], [706.5, CLV_YB, 590]],                                               // électrovanne -> condenseur
    [[706.5, CLV_YB, 260], [665, CLV_YB, 260], [650, CLV_YB, 285], [650, CLV_YB, 318], [650, 348.5, 318]],                         // condenseur -> détendeur de façade
    [[650, 421.5, 318], [650, 445, 318], [600, 445, 410], [460, 420, 640], [0, 300, 700], [-160, -60, 740], [-360, -132, 780], [-415.5, -132, 780]],   // ligne liquide -> détendeur évaporateur
    [[-160, -60, 740], [-160, -240, 640], [-160, -280.5, 640]],                                                                    // dérivation -> électrovanne
    [[-160, -319.5, 640], [-160, -350, 640], [-300, -350, 470], [CLV_EXV[1][0], -350, CLV_EXV[1][2]], [CLV_EXV[1][0], CLV_EXV[1][1] + 36.5, CLV_EXV[1][2]]]];   // -> détendeur du refroidisseur
CLV_BP = [
    [[CLV_TAB + 23.5, -168, 780], [CLV_TAB + 80, -168, 780], [CLV_TAB + 120, -240, 720], [0, -260, 620], [380, -40, 560], CLV_CMP + [0, 25, 160], CLV_CMP + [0, 25, 101.5]],   // évaporateur -> aspiration
    [[CLV_CH[0] - 46, CLV_CH[1], CLV_CH[2] + 59.5], [CLV_CH[0] - 46, CLV_CH[1], 560], [-300, -440, 610], [-100, -330, 620], [0, -260, 620]]];                      // refroidisseur -> aspiration
module clv_conduites_hp() for (P=CLV_HP) pipe(P, 5, 14);
module clv_conduites_bp() for (P=CLV_BP) pipe(P, 8, 16);
module clv_conduites_passages() for (p=[[-132, 7], [-168, 10]]) translate([CLV_TAB, p[0], 780]) rotate([0, 90, 0]) difference() {   // passe-cloison serrés dans le tablier
    union() { translate([0, 0, -12]) cylinder(r=16, h=24, $fn=24); cylinder(r=17.8, h=4, $fn=24); }
    translate([0, 0, -20]) cylinder(r=p[1], h=40, $fn=20);
}

// ============================================================ CAPTEURS PRESSION-TEMPÉRATURE ET VALVES DE REMPLISSAGE
module clv_capteur(p) translate(p) { hex(22, 10); translate([0, 0, 10]) cylinder(r=10, h=14, $fn=28); translate([0, 0, 24]) clv_conn(20, 16, 16); }
CLV_PT = [[640, CLV_YB, 594], [380, -40, 567], [-100, -330, 627]];
module clv_capteurs() for (p=CLV_PT) clv_capteur(p);
module clv_valve(p, r) translate(p) { cylinder(r=r, h=16, $fn=28); translate([0, 0, 16]) cylinder(r=r - 2, h=10, $fn=28); }
module clv_valves() { clv_valve([460, 420, 644], 8); clv_valve([0, -260, 627], 10); }
module clv_bouchon_hp() translate([460, 420, 670]) cylinder(r=9, h=14, $fn=28);
module clv_bouchon_bp() translate([0, -260, 653]) cylinder(r=11, h=14, $fn=28);

// ============================================================ HUILE POE (flacon) ET CONTEXTE
module clv_huile() translate([150, 650, 300]) { linear_extrude(height=120) rrect(60, 60, 14); translate([0, 0, 120 - eps]) cylinder(r1=26, r2=12, h=20, $fn=32); }
module clv_huile_bouchon() translate([150, 650, 440]) cylinder(r=14, h=16, $fn=28);
module clv_tablier() translate([CLV_TAB - 4, -60, 760]) difference() { cube([8, 300, 220], center=true);
    for (y=[-72, -108]) translate([0, y, 20]) rotate([0, 90, 0]) cylinder(r=16, h=20, center=true, $fn=24); }
module clv_radiateur_bt() translate([705, 0, 425]) cube([28, 640, 380], center=true);
