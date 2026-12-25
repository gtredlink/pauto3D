// Thème CALCULATEURS DU GROUPE MOTOPROPULSEUR — coin arrière gauche du compartiment moteur, vue d'implantation :
// calculateur moteur ouvert (support, boîtier, carte, couvercle, vis), calculateur de boîte automatique, boîtier de
// préchauffage (diesel seulement), boîte à fusibles et relais, câble d'alimentation, faisceau et ses connecteurs.
// Variante : calculateur de gestion du véhicule électrique, à la place du calculateur moteur.
// Repère local : origine sur la tôle de support (dessus à z = 0), X vers l'avant, Y vers la gauche, Z vers le haut.
// Tous les connecteurs s'enfichent selon +X ; le faisceau court le long de la face avant des calculateurs.
// Unités : mm. Géométrie représentative des familles, sans référence de produit.
include <electronique_commun.scad>

CG_E  = [-20, -170, 40];      // calculateur moteur (dessous du boîtier)
CG_T  = [-20, 40, 12];        // calculateur de boîte
CG_G  = [-20, 165, 12];       // boîtier de préchauffage
CG_F  = [-10, 325, 0];        // boîte à fusibles
CG_FX = 190;  CG_FZ = 45;     // axe de la gaine principale (parallèle à Y)
CG_YP = -330;                 // face arrière de la cloison

// connecteurs : [origine (face de l'embase), largeur, hauteur, voies Y, voies Z, broche]
CG_C_E = [for (s=[-1, 1]) [CG_E + [76, s*44, 19], 84, 24, 18, 3, 0.9]];
CG_C_T = [CG_T + [50, 0, 16], 64, 22, 12, 3, 0.9];
CG_C_G = [CG_G + [35, 0, 17], 44, 22, 5, 2, 1.8];
CG_C_F = [for (s=[-1, 1]) [CG_F + [100, s*32, 26], 54, 22, 10, 2, 1.2]];
CG_C_P = [[CG_FX, CG_YP + 3, CG_FZ], 60, 30, 12, 4, 0.9];       // prise de cloison (ouverte vers +Y)
module cg_emb(c, fond=3) translate(c[0]) el_embase(c[1], c[2], c[3], c[4], fond=fond, broche=c[5]);
module cg_fic(c, lev=false) translate(c[0]) el_fiche(c[1], c[2], c[3], c[4], broche=c[5], levier=lev);
module cg_poche(c, fond=3) translate(c[0] - [fond + 0.05, 0, 0]) el_x(fond + 2) rrect(c[1] + 0.1, c[2] + 0.1, 2.5);

// points de fixation sur la tôle : [x, y, hauteur du plot]
CG_E_O = [for (x=[-50, 50], y=[-108, 108]) [x, y]];             // oreilles du calculateur moteur
CG_E_P = [for (x=[-50, 50], y=[-130, 130]) [x, y]];             // pieds du support
CG_T_O = [for (x=[-32, 32], y=[-58, 58]) [x, y]];
CG_G_O = [for (y=[-46, 46]) [0, y]];
CG_F_O = [for (x=[-60, 60], y=[-89, 89]) [x, y]];
CG_AGR = [-60, 95, 222];                                       // agrafes du faisceau (y)
CG_FIX = concat([for (p=CG_E_P) [CG_E[0]+p[0], CG_E[1]+p[1], 0]], [for (p=CG_T_O) [CG_T[0]+p[0], CG_T[1]+p[1], 12]],
                [for (p=CG_G_O) [CG_G[0]+p[0], CG_G[1]+p[1], 12]], [for (p=CG_F_O) [CG_F[0]+p[0], CG_F[1]+p[1], 0]]);
module cg_oreilles(pts, r=9, h=5, d=6.6, lg=14) for (p=pts) linear_extrude(height=h) difference() {
    hull() { translate(p) circle(r, $fn=28); translate([p[0], p[1] - sign(p[1])*lg]) square([2*r + 6, 2], center=true); }
    translate(p) circle(d=d, $fn=20);
}

// ============================================================ 1. CALCULATEUR MOTEUR
CG_LX = 150;  CG_LY = 200;                                      // boîtier (X, Y)
CG_E_B = [for (x=[-50, 50], y=[-88, 88]) [x, y]];               // plots de carte
CG_E_V = [for (x=[-67, 67], y=[-92, 92]) [x, y]];               // vis du couvercle
module cg_support_ecu() translate(CG_E) {
    difference() {
        translate([0, 0, -4]) linear_extrude(height=4) difference() { rrect(170, 238, 8); rrect(96, 140, 12); for (p=CG_E_O) translate(p) circle(d=6.6, $fn=20); }
    }
    for (p=CG_E_O) translate([p[0], p[1], -9]) difference() { hex(10, 5 + eps); translate([0, 0, -1]) cylinder(d=6.1, h=8, $fn=20); }   // écrous soudés
    for (x=[-50, 50], s=[-1, 1]) {
        translate([x - 18, s*117.5 - 1.5, -40]) cube([36, 3, 38]);                              // jambes
        translate([x, s*130, -40]) linear_extrude(height=3) difference() { translate([0, -s*3]) square([36, 22], center=true); circle(d=6.6, $fn=20); }   // pieds
    }
}
module cg_support_vis() translate(CG_E) for (p=CG_E_P) translate([p[0], p[1], -37]) el_vis(6, 14, 10);
module cg_ecu_boitier() translate(CG_E) {
    difference() {
        linear_extrude(height=34) rrect(CG_LX, CG_LY, 6);
        translate([0, 0, 3]) linear_extrude(height=40) rrect(CG_LX - 6, CG_LY - 6, 4);
        translate([70, -86.3, 6.8]) cube([10, 172.6, 40]);                                      // échancrure des embases
    }
    for (p=CG_E_B) translate([p[0], p[1], 2]) difference() { cylinder(r=4.5, h=8, $fn=24); translate([0, 0, 1]) cylinder(r=1.55, h=10, $fn=16); }
    for (p=CG_E_V) translate([p[0], p[1], 2]) difference() { cylinder(r=5, h=32, $fn=24); translate([0, 0, 16]) cylinder(r=1.55, h=20, $fn=16); }
    for (k=[-3:3]) translate([-40, k*12 - 1, 2]) cube([60, 2, 3]);                              // nervures internes (pont thermique)
    cg_oreilles(CG_E_O);
}
module cg_ecu_carte() translate(CG_E + [0, 0, 10]) difference() {
    el_carte(134, 188, CG_E_B);
    for (p=CG_E_V) translate([p[0], p[1], -1]) cylinder(r=8, h=5, $fn=24);
}
module cg_ecu_embases() {
    for (c=CG_C_E) cg_emb(c, 4);
    translate(CG_E) { translate([72, -3, 7]) cube([3, 6, 24]); translate([59, -83, 11.6]) cube([13 + eps, 166, 18]); }   // corps soudé sur la carte
}
module cg_ecu_composants() translate(CG_E + [0, 0, 10]) {
    el_circuit([-8, 10], 28, 28, 2.2);  el_circuit([-12, 52], 16, 22);  el_circuit([24, -22], 18, 14);  el_circuit([26, 22], 18, 14);
    for (k=[0:6]) el_circuit([-50 + k*0, -60 + k*18], 10, 12, 2.4);                            // étages de puissance (au-dessus des nervures)
    for (k=[0:4]) el_circuit([46, -56 + k*24], 8, 9, 1.6);
    translate([-12, -62, 1.5]) linear_extrude(height=9) rrect(16, 16, 3);                      // self
}
module cg_ecu_argent() translate(CG_E + [0, 0, 10]) {
    for (y=[-38, -24]) el_condo([-18, y], 5.5, 12);
    for (y=[-74, -60]) el_condo([16, y], 5.5, 12);
    translate([12, 40, 1.5]) linear_extrude(height=4) rrect(5, 12, 2.4);                       // quartz
    for (k=[0:8]) translate([28, 46 + k*4, 2]) cube([3.2, 1.6, 1.2], center=true);
    for (p=CG_E_B) translate([p[0], p[1], 1.6]) el_vis_tete(3, 7);
}
module cg_ecu_couvercle() translate(CG_E) {
    difference() {
        union() {
            translate([0, 0, 34]) linear_extrude(height=3) rrect(CG_LX, CG_LY, 6);
            for (k=[-5:5]) translate([-50, k*14 - 1.5, 37 - eps]) cube([100, 3, 4]);            // nervures
            translate([72, -86, 31.3]) cube([3, 172, 2.7 + eps]);                              // lèvre au-dessus des embases
        }
        for (p=CG_E_V) translate([p[0], p[1], 30]) cylinder(d=3.5, h=12, $fn=16);
    }
}
module cg_ecu_vis_couvercle() translate(CG_E) for (p=CG_E_V) translate([p[0], p[1], 37]) el_vis_tete(3, 14);
module cg_ecu_vis() translate(CG_E) for (p=CG_E_O) translate([p[0], p[1], 5]) el_vis(6, 18, 10);

// ---------- variante : calculateur de gestion du véhicule électrique (même emplacement)
module cg_vcu_boitier() translate(CG_E) {
    difference() {
        union() { linear_extrude(height=26) rrect(130, 190, 14); translate([40, -88, 0]) cube([32, 176, 36]); }
        for (c=CG_C_E) translate(-CG_E) cg_poche(c, 9);
    }
    cg_oreilles(CG_E_O, lg=18);
}
module cg_vcu_embases() for (c=CG_C_E) cg_emb(c, 9);
module cg_vcu_dissipateur() translate(CG_E + [-14, 0, 26]) {
    linear_extrude(height=3) rrect(96, 176, 10);
    for (k=[-9:9]) translate([0, k*9, 2]) linear_extrude(height=9, scale=[0.96, 0.6]) square([84, 2.6], center=true);
}

// ============================================================ 2. CALCULATEUR DE BOÎTE AUTOMATIQUE
module cg_bva_boitier() translate(CG_T) {
    difference() {
        union() { linear_extrude(height=30) rrect(100, 100, 8); for (k=[-4:4]) translate([-5, k*10.5, 30 - eps]) linear_extrude(height=6, scale=[0.98, 0.6]) square([80, 3], center=true); }
        translate(-CG_T) cg_poche(CG_C_T);
    }
    cg_oreilles(CG_T_O);
}
module cg_bva_embase() cg_emb(CG_C_T);
module cg_bva_vis() translate(CG_T) for (p=CG_T_O) translate([p[0], p[1], 5]) el_vis(6, 20, 10);

// ============================================================ 3. BOÎTIER DE PRÉCHAUFFAGE (diesel)
module cg_pre_semelle() translate(CG_G) { linear_extrude(height=5) rrect(70, 72, 4); cg_oreilles(CG_G_O, r=8.5); }   // semelle aluminium, dissipateur
module cg_pre_boitier() translate(CG_G) difference() {
    hull() { translate([0, 0, 5]) linear_extrude(height=24) rrect(70, 72, 5); translate([-2, 0, 5]) linear_extrude(height=30) rrect(62, 64, 5); }
    translate(-CG_G) cg_poche(CG_C_G);
}
module cg_pre_embase() cg_emb(CG_C_G);
module cg_pre_vis() translate(CG_G) for (p=CG_G_O) translate([p[0], p[1], 5]) el_vis(6, 20, 10);

// ============================================================ 4. BOÎTE À FUSIBLES ET RELAIS DU COMPARTIMENT MOTEUR
CG_F_V  = [for (x=[-91, 91], y=[-66, 66]) [x, y]];                       // vis de platine
CG_REL  = [for (x=[70, 36], y=[-36, 0, 36]) [x, y]];
CG_MINI = [for (c=[0, 1], k=[-6:6]) [3 - c*20, k*9, c]];
CG_MAXI = [for (k=[-2:2]) [-56, k*24]];
CG_STUD = [-116, 0];                                                      // borne d'alimentation
module cg_bf_bac() translate(CG_F) {
    difference() {
        union() { linear_extrude(height=56) rrect(200, 150, 8); translate([0, 0, 43]) linear_extrude(height=3) rrect(207, 157, 10); }
        translate([0, 0, 3]) linear_extrude(height=60) rrect(194, 144, 6);
        for (c=CG_C_F) translate(-CG_F) cg_poche(c);
        for (s=[-1, 1]) translate([0, s*79, 44]) cube([28, 7.6, 8], center=true);               // passage des languettes du couvercle
    }
    for (p=CG_F_V) translate([p[0], p[1], 2]) difference() { cylinder(r=6.5, h=41, $fn=24); translate([0, 0, 28]) cylinder(r=1.8, h=20, $fn=16); }
    cg_oreilles(CG_F_O, lg=16);
    translate([-99, -18, 5]) mirror([1, 0, 0]) cube([33, 36, 25]);                             // socle de la borne d'alimentation
    for (s=[-1, 1]) translate([0, s*75, 38]) rotate([90, 0, 90]) linear_extrude(height=12, center=true) polygon([[-s*0.1, -5], [s*2.6, 0], [-s*0.1, 0]]);   // crans des languettes
}
module cg_bf_embases() for (c=CG_C_F) cg_emb(c);
module cg_bf_borne() translate(CG_F + [CG_STUD[0], CG_STUD[1], 30 - eps]) cylinder(d=8, h=19, $fn=24);
module cg_bf_platine() translate(CG_F + [0, 0, 43]) difference() {
    linear_extrude(height=10, convexity=10) difference() {
        rrect(193, 143, 5);
        for (p=CG_F_V) translate(p) circle(d=4.2, $fn=16);
    }
    translate([0, 0, 1.5]) linear_extrude(height=10, convexity=10) {
        for (p=CG_MINI, s=[-1, 1]) translate([p[0] + s*3.6, p[1]]) square([3.2, 1.3], center=true);
        for (p=CG_MAXI, s=[-1, 1]) translate([p[0] + s*9.5, p[1]]) square([8.6, 1.3], center=true);
        for (p=CG_REL) { translate([p[0] - 8, p[1]]) square([1.4, 6.8], center=true); translate([p[0] + 8, p[1]]) square([6.8, 1.4], center=true);
                         for (s=[-1, 1]) translate([p[0], p[1] + s*8]) square([6.8, 1.4], center=true); }
    }
}
module cg_bf_platine_vis() translate(CG_F) for (p=CG_F_V) translate([p[0], p[1], 53]) el_vis_tete(3.5, 20);
module cg_bf_mini(c) translate(CG_F + [0, 0, 53]) for (p=CG_MINI) if (p[2] == c) translate([p[0], p[1], 0]) {
    linear_extrude(height=9) rrect(10.9, 3.6, 0.8);
    translate([0, 0, 9 - eps]) linear_extrude(height=2.5) rrect(10.9, 4.6, 0.8);
    for (s=[-1, 1]) translate([s*3.6 - 1.4, -0.4, -7.5]) cube([2.8, 0.8, 8]);
}
module cg_bf_maxi() translate(CG_F + [0, 0, 53]) for (p=CG_MAXI) translate([p[0], p[1], 0]) {
    linear_extrude(height=20) rrect(29, 8.5, 1.5);
    translate([0, 0, 20 - eps]) linear_extrude(height=4) rrect(23, 6, 1.5);
    for (s=[-1, 1]) translate([s*9.5 - 4, -0.4, -7.5]) cube([8, 0.8, 8]);
}
module cg_bf_relais() translate(CG_F + [0, 0, 53]) for (p=CG_REL) translate([p[0], p[1], 0]) {
    hull() { linear_extrude(height=24) rrect(28, 28, 2); linear_extrude(height=26) rrect(25, 25, 2); }
    translate([-8.4, -3.15, -7.5]) cube([0.8, 6.3, 8]); translate([8 - 3.15, -0.4, -7.5]) cube([6.3, 0.8, 8]);
    for (s=[-1, 1]) translate([-3.15, s*8 - 0.4, -7.5]) cube([6.3, 0.8, 8]);
}
module cg_bf_couvercle() translate(CG_F) {
    difference() {
        translate([0, 0, 46.2]) hull() { linear_extrude(height=36) rrect(207, 157, 10); linear_extrude(height=42) rrect(195, 145, 8); }
        translate([0, 0, 46]) hull() { linear_extrude(height=34) rrect(200.6, 150.6, 8.3); linear_extrude(height=39.5) rrect(190, 140, 7); }
    }
    for (k=[-3:3]) translate([k*22, 0, 88 - eps]) cube([3, 110, 3], center=true);
    for (s=[-1, 1]) translate([0, s*77, 0]) {                                                 // languettes à fenêtre
        translate([0, 0, 43]) rotate([90, 0, 0]) linear_extrude(height=2.4, center=true) difference() { square([24, 22], center=true); translate([0, -5]) square([13, 6.5], center=true); }
        translate([0, s*0.1, 53]) cube([24, 3, 4], center=true);
    }
}
module cg_bf_vis() translate(CG_F) for (p=CG_F_O) translate([p[0], p[1], 5]) el_vis(6, 16, 10);

// ---------- câble d'alimentation : batterie 12 V -> borne de la boîte à fusibles
CG_BP = [-205, 395, 190];                                                 // borne + de la batterie (pied du plot)
CG_SW = CG_F + [CG_STUD[0], CG_STUD[1], 30];
CG_BA = atan2(CG_SW[1] - CG_BP[1], -157 - CG_BP[0]);
module cg_alim_cable() el_cable([CG_SW + [-17, 0, 1.7], [-157, CG_SW[1], CG_SW[2] + 1.7], [-157, CG_SW[1], 201], CG_BP + [26*cos(CG_BA), 26*sin(CG_BA), 11]], 5.5, 13, 16);
module cg_alim_cosses() {
    translate(CG_SW) difference() { union() { cylinder(r=9, h=3, $fn=32); translate([-16, -6, 0]) cube([16, 12, 3]); translate([-12, 0, 1.7]) rotate([0, -90, 0]) cylinder(r=7, h=12, $fn=24); }
                                    translate([0, 0, -1]) cylinder(d=8.3, h=8, $fn=24); translate([-12.5, 0, 1.7]) rotate([0, -90, 0]) translate([0, 0, 4.4]) cylinder(r=5.55, h=12, $fn=24);
                                    translate([-40, -10, -8 ]) cube([80, 20, 8]); }
    translate(CG_SW + [0, 0, 3]) difference() { union() { cylinder(r=10, h=1.5, $fn=28); hex(13, 8); } translate([0, 0, -1]) cylinder(d=8.1, h=12, $fn=24); }   // écrou
    translate(CG_BP + [0, 0, 4]) rotate([0, 0, CG_BA]) difference() {                          // cosse de batterie
        union() { cylinder(r=15, h=14, $fn=36); translate([8, -9, 0]) cube([22, 18, 14]); translate([-24, -7, 2]) cube([14, 14, 10]); }
        translate([0, 0, -1]) cylinder(r=9.1, h=20, $fn=32);
        translate([-30, -1, -1]) cube([24, 2, 20]);
        translate([25.9, 0, 7]) rotate([0, 90, 0]) cylinder(r=5.6, h=10, $fn=24);
    }
    translate(CG_BP + [0, 0, 11]) rotate([0, 0, CG_BA]) translate([-19, 0, 0]) rotate([90, 0, 0]) cylinder(d=6, h=24, center=true, $fn=16);   // serrage
}

// ============================================================ 5-6. FAISCEAU ET CONNECTEURS
module cg_fiches_ecu() for (c=CG_C_E) cg_fic(c, true);
module cg_fiche_bva()  cg_fic(CG_C_T);
module cg_fiche_pre()  cg_fic(CG_C_G);
module cg_fiches_bf()  for (c=CG_C_F) cg_fic(c);
module cg_fiche_cloison() translate(CG_C_P[0]) rotate([0, 0, 90]) el_fiche(CG_C_P[1], CG_C_P[2], CG_C_P[3], CG_C_P[4], broche=CG_C_P[5]);
function cg_b(c) = c[0] + [el_fiche_bout(), 0, 0];
module cg_gaine_principale() el_gaine([cg_b(CG_C_F[1]), [CG_FX, CG_C_F[1][0][1], 26], [CG_FX, 300, CG_FZ], [CG_FX, CG_YP + 3 + el_fiche_bout(), CG_FZ]], 9.5, 28, 7);
module cg_der(c, r, dy) { b = cg_b(c); el_gaine([b, b + [22, 0, 0], [CG_FX - 14, b[1] + dy*0.7, CG_FZ], [CG_FX, b[1] + dy*1.6, CG_FZ]], r, 14, 5, 12); }
module cg_derivations() {
    cg_der(CG_C_E[0], 8, -10); cg_der(CG_C_E[1], 8, -10); cg_der(CG_C_T, 6.5, -16); cg_der(CG_C_G, 6, -16); cg_der(CG_C_F[0], 7, -16);
}
module cg_rubans() for (y=[CG_C_E[0][0][1] - 20, CG_C_E[1][0][1] - 20, CG_C_T[0][1] - 28, CG_C_G[0][1] - 28, CG_C_F[0][0][1] - 30])
    translate([CG_FX, y, CG_FZ]) rotate([90, 0, 0]) translate([0, 0, -17]) rcyl(12, 34, 2, 28);                          // rubans sur les départs
module cg_agrafes() for (y=CG_AGR) translate([CG_FX, y, 0]) {
    translate([0, 5, CG_FZ]) rotate([90, 0, 0]) difference() { cylinder(r=12.5, h=10, $fn=32); translate([0, 0, -1]) cylinder(r=9.5, h=12, $fn=32); }
    cylinder(r=4.5, h=CG_FZ - 11, $fn=20);
    cylinder(r=9, h=2.5, $fn=28);
    translate([0, 0, -12]) cylinder(r1=1.8, r2=3.2, h=12 + eps, $fn=16);                       // pied à sapin
}

// ============================================================ CONTEXTE
module cg_tole() difference() {
    union() {
        translate([0, 0, -3]) linear_extrude(height=3) translate([-52.5, 57.5]) rrect(585, 775, 14);
        for (p=CG_FIX) if (p[2] > 0) translate([p[0], p[1], -eps]) cylinder(r1=13, r2=9, h=p[2] + eps, $fn=32);      // plots emboutis
        for (p=CG_FIX) translate([p[0], p[1], p[2] > 0 ? p[2] - 8 - 12 : -8]) hex(10, p[2] > 0 ? 12 : 5 + eps);        // écrous soudés
    }
    for (p=CG_FIX) translate([p[0], p[1], -25]) cylinder(d=6.1, h=60, $fn=20);
    for (y=CG_AGR) translate([CG_FX, y, -5]) cylinder(d=6.6, h=10, $fn=20);
}
module cg_cloison() difference() {
    translate([-60, CG_YP, 0]) cube([300, 3, 137]);
    translate([CG_C_P[0][0], CG_YP - 1, CG_FZ]) rotate([0, 0, 90]) el_x(8) rrect(CG_C_P[1] + 0.1, CG_C_P[2] + 0.1, 2.5);
}
module cg_prise_cloison() translate(CG_C_P[0]) rotate([0, 0, 90]) el_embase(CG_C_P[1], CG_C_P[2], CG_C_P[3], CG_C_P[4], fond=12, broche=CG_C_P[5]);
module cg_batterie() {
    translate([-345 + 4, 196, 0]) difference() { cube([171, 244, 30]); translate([3, 3, 3]) cube([165, 238, 40]); }   // bac
    translate([-255.5, 318, 96]) rbox([163, 234, 185], 5, 12);
    translate([-255.5, 318, 182]) linear_extrude(height=8) rrect(150, 220, 6);
}
module cg_batterie_bornes() for (y=[CG_BP[1], 241]) translate([CG_BP[0], y, CG_BP[2] - eps]) cylinder(r=9, h=18, $fn=32);
