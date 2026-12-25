// Thème BORNE SUR PIED À DEUX POINTS DE CHARGE (AC) — famille générique, aucune marque ni référence.
// Repère propre au thème (et non le repère véhicule de common.scad) :
//   X vers la droite quand on regarde la borne de face, Y vers l'arrière, Z vers le haut.
//   Origine : au niveau du sol fini (dessus du massif béton), à l'aplomb du centre du pied.
//   La façade de la borne regarde vers -Y. Unités : mm.
// Architecture représentée : tête de borne en coffret acier « version complète » (protections intégrées sur
// platine à rails DIN : interrupteur-sectionneur de tête, deux disjoncteurs différentiels, deux déclencheurs à
// émission de tension, deux contacteurs, deux compteurs MID, carte de contrôle et modem), posée sur un pied acier
// boulonné sur un massif béton par un kit de scellement. Un socle Type 2 à obturateurs par face latérale (position
// déduite d'un schéma, non confirmée ; d'autres bornes ont leurs deux socles en façade).
// Contexte : câble d'alimentation, massif béton et fourreaux, sol et potelets anti-collision.
// Toutes les pièces sont dessinées en position montée ; l'éclaté est fait par le visualiseur.
include <borne_murale.scad>

// ---------- cotes générales
BSP_HW = 400;  BSP_HD = 240;            // tête : largeur (X), profondeur (Y)
BSP_HZ0 = 600; BSP_HZ1 = 1350;          // tête : bas et haut
BSP_PW = 320;  BSP_PD = 200;            // pied : largeur, profondeur
BSP_T = 2;                              // tôle
BSP_BASE = [420, 300, 10];              // platine de pied
BSP_ANC = [185, 110];                   // demi-entraxes des tiges de scellement (X, Y)
BSP_SOC_Y = -30; BSP_SOC_Z = 1000;      // centre des socles latéraux
BSP_PL_Y = 113;                         // dos de la platine (contre les entretoises) ; face avant en Y = 110, rails de 110 à 102,5
BSP_R_CPT = 1100; BSP_R_PROT = 970; BSP_R_CONT = 840; BSP_R_BORN = 720;   // axes des rails
BSP_PE = [[0, 20, 20.4, 26], [90, 20, 8.4, 13]];  // presse-étoupes du fond de tête : x, y, alésage, rayon du corps
BSP_MASSIF = [700, 500, 600];

// ---------- utilitaires
module bsp_box_shell(w, d, z0, z1, r, t=BSP_T) difference() {
    translate([0, 0, z0]) linear_extrude(height=z1 - z0) rrect(w, d, r);
    translate([0, 0, z0 + t]) linear_extrude(height=z1 - z0 - 2*t) rrect(w - 2*t, d - 2*t, r - t);
}
// module DIN placé sur la platine de la tête (dos du module sur le rail)
module bsp_din(n, x, z) translate([0, BSP_PL_Y, 0]) bm_din(n, x, z);
module bsp_manette(x, z, w=10) translate([0, BSP_PL_Y, 0]) bm_din_manette(x, z, w);
module bsp_bouton(x, z) translate([0, BSP_PL_Y, 0]) bm_din_bouton(x, z);
module bsp_fenetre(x, z, w=26, h=16) translate([0, BSP_PL_Y, 0]) bm_din_fenetre(x, z, w, h);

// ============================================================ 1. FAÇADE MÉTAL (capot avant), 4 vis
module bsp_facade() difference() {
    union() {
        bm_xz(-BSP_HD/2, 2.5) translate([0, (BSP_HZ0 + BSP_HZ1)/2 - 1.1]) rrect(BSP_HW + 4, BSP_HZ1 - BSP_HZ0 + 2, 18);
        for (s=[-1, 1]) translate([s*(BSP_HW/2 + 1.25), -BSP_HD/2 + 6, (BSP_HZ0 + BSP_HZ1)/2]) cube([2.5, 12, BSP_HZ1 - BSP_HZ0 - 30], center=true);   // bords tombés
    }
    bm_xz(-BSP_HD/2 + 5, 10) translate([0, 1235]) rrect(140, 80, 10);                          // fenêtre du lecteur de badge
    for (s=[-1, 1]) bm_xz(-BSP_HD/2 + 5, 10) translate([s*100, 1300]) rrect(60, 8, 3.5);        // voyants (un par point)
    for (x=[-150, 150], z=[BSP_HZ0 + 6, BSP_HZ1 - 6]) translate([x, -BSP_HD/2 + 5, z]) rotate([90, 0, 0]) cylinder(r=3, h=10, $fn=14);
    bm_xz(-BSP_HD/2 + 5, 10) translate([0, 760]) for (k=[0:7]) translate([-105 + 30*k, 0]) rrect(8, 60, 3.5);   // ouïes de ventilation
}
module bsp_facade_fenetre() bm_xz(-BSP_HD/2 + 0.2, 2.9) translate([0, 1235]) rrect(139.6, 79.6, 9.8);
module bsp_facade_voyants() for (s=[-1, 1]) bm_xz(-BSP_HD/2 + 0.2, 2.9) translate([s*100, 1300]) rrect(59.6, 7.6, 3.4);
module bsp_facade_vis() for (x=[-150, 150], z=[BSP_HZ0 + 6, BSP_HZ1 - 6]) translate([x, -BSP_HD/2 - 2.5, z]) rotate([90, 0, 0]) bm_vis(5, 14);

// ============================================================ 2. SOCLES TYPE 2 À OBTURATEURS (un par face latérale)
// le socle de la borne murale (face vers -Y, centre en X = 0, Z = BM_SOC[1], plan d'appui Y = -135) est replacé sur la face +X
module bsp_socle_pose(cote) mirror([cote < 0 ? 1 : 0, 0, 0]) translate([BSP_HW/2, BSP_SOC_Y, BSP_SOC_Z]) rotate([0, 0, 90])
    translate([0, BM_DF + BM_DC, -BM_SOC[1]]) children();
module bsp_socle(cote) bsp_socle_pose(cote) {
    bm_socle(bride=false);
    bm_socle_bride(-BM_DF - BM_DC, 12);      // bride vissée par l'extérieur sur la face latérale
    bm_socle_couvercle();
}
module bsp_socle_obturateurs(cote) bsp_socle_pose(cote) bm_socle_obturateurs();

// ============================================================ 3. LECTEUR DE BADGE ET VOYANTS
module bsp_rfid() {
    translate([0, -BSP_HD/2 + 9, 1235]) cube([168, 1.6, 70], center=true);
    translate([0, -BSP_HD/2 + 10.2, 1235]) rotate([90, 0, 0]) linear_extrude(height=1, center=true) difference() { rrect(110, 54, 5); rrect(100, 44, 3); }
    for (s=[-1, 1]) translate([s*100, -BSP_HD/2 + 9, 1300]) cube([76, 1.6, 18], center=true);
}
// entretoises entre le dos de la façade et les cartes, de part et d'autre de la fenêtre et des voyants
module bsp_rfid_entretoises() for (p=[[-77, 1212], [-77, 1258], [77, 1212], [77, 1258], [-134, 1300], [-66.5, 1300], [66.5, 1300], [134, 1300]])
    translate([p[0], -BSP_HD/2, p[1]]) rotate([-90, 0, 0]) cylinder(r=3, h=8.2, $fn=6);

// ============================================================ 4. CARTE DE CONTRÔLE ET MODEM
module bsp_carte() translate([0, 85, 1255]) cube([300, 1.6, 110], center=true);
module bsp_carte_composants() translate([0, 84.2, 0]) {
    translate([-60, -5, 1270]) cube([26, 10, 26], center=true);                                // unité centrale
    translate([40, -6, 1275]) cube([60, 12, 34], center=true);                                 // modem 4G / Wi-Fi blindé
    translate([95, -2, 1290]) cube([20, 4, 16], center=true);                                  // carte SIM
    for (x=[-125, -103]) translate([x, -9, 1218]) cube([16, 18, 14], center=true);             // RJ45
    for (k=[0:1]) translate([-10 + 70*k, -5, 1218]) cube([46, 10, 10], center=true);           // connecteurs vers les deux points
    translate([-115, -6, 1280]) cube([24, 12, 24], center=true);                               // détection 6 mA (interface)
}
module bsp_carte_entretoises() for (x=[-140, 140], z=[1210, 1300]) translate([x, BSP_PL_Y - 3, z]) rotate([90, 0, 0]) cylinder(r=3.5, h=BSP_PL_Y - 3 - 85.8, $fn=6);

// ============================================================ 5-9. MODULES SUR RAILS DIN
BSP_CPT_X = [-95, 95];
module bsp_compteur(c) bsp_din(4, BSP_CPT_X[c], BSP_R_CPT);
module bsp_compteur_ecran(c) bsp_fenetre(BSP_CPT_X[c], BSP_R_CPT, 40, 16);
BSP_DIFF_X = [-90, 90]; BSP_MX_X = [-45, 45];
module bsp_diff(c) bsp_din(4, BSP_DIFF_X[c], BSP_R_PROT);
module bsp_diff_manette(c) { bsp_manette(BSP_DIFF_X[c], BSP_R_PROT, 40); bsp_bouton(BSP_DIFF_X[c] + 26, BSP_R_PROT); }
module bsp_mx(c) bsp_din(1, BSP_MX_X[c], BSP_R_PROT);
module bsp_mx_manette(c) bsp_manette(BSP_MX_X[c], BSP_R_PROT, 8);
module bsp_sectionneur() bsp_din(4, 0, BSP_R_PROT);
module bsp_sectionneur_poignee() translate([0, BSP_PL_Y - 78 + eps, BSP_R_PROT]) rotate([90, 0, 0]) {
    cylinder(r=14, h=6, $fn=32); translate([0, 0, 6 - eps]) linear_extrude(height=12) rrect(14, 34, 5); }
BSP_CONT_X = [-60, 60];
module bsp_contacteur(c) bsp_din(4, BSP_CONT_X[c], BSP_R_CONT);
module bsp_contacteur_voyant(c) bsp_fenetre(BSP_CONT_X[c], BSP_R_CONT, 12, 6);

// ============================================================ 10. PLATINE À RAILS DIN
module bsp_platine() {
    difference() {
        bm_xz(BSP_PL_Y, 3) translate([0, 1000]) rrect(380, 680, 8);
        for (x=[-175, 175], z=[665, 1335]) translate([x, BSP_PL_Y + 1, z]) rotate([90, 0, 0]) cylinder(r=3.2, h=6, $fn=12);
    }
    for (x=[-175, 175], z=[665, 1335]) translate([x, BSP_HD/2 - BSP_T, z]) rotate([90, 0, 0]) difference() { cylinder(r=5, h=BSP_HD/2 - BSP_T - BSP_PL_Y + eps, $fn=6); translate([0, 0, -1]) cylinder(r=3.2, h=9, $fn=12); }  // entretoises
}
module bsp_rails() {
    for (z=[BSP_R_CPT, BSP_R_PROT, BSP_R_CONT]) translate([0, BSP_PL_Y - 3, z]) bm_rail(340);
    translate([0, BSP_PL_Y - 3, BSP_R_BORN]) bm_rail(200);
    bsp_carte_entretoises();
    for (x=[-175, 175], z=[665, 1335]) translate([x, BSP_PL_Y - 3, z]) rotate([90, 0, 0]) bm_vis(6, 10);   // vis de la platine
}

// ============================================================ 11. BORNIER D'ARRIVÉE (5 blocs, 10 à 50 mm²)
BSP_BORN_X = [-48, -24, 0, 24, 48];      // L1, L2, L3, N, PE
module bsp_born_profil() offset(r=1.5) offset(delta=-1.5) polygon([[BSP_PL_Y - 10.5, -34], [BSP_PL_Y - 10.5, 34], [BSP_PL_Y - 36, 34], [BSP_PL_Y - 42, 24],
    [BSP_PL_Y - 62, 24], [BSP_PL_Y - 68, 10], [BSP_PL_Y - 68, -10], [BSP_PL_Y - 62, -24], [BSP_PL_Y - 42, -24], [BSP_PL_Y - 36, -34]]);
module bsp_bornier(i) translate([0, 0, BSP_R_BORN]) difference() {
    bm_yz(BSP_BORN_X[i], 21) bsp_born_profil();
    for (s=[-1, 1]) translate([BSP_BORN_X[i], BSP_PL_Y - 52, s*25 - 6]) cylinder(r=4, h=12, $fn=16);
    translate([BSP_BORN_X[i], BSP_PL_Y - 40, -40]) cylinder(r=4.5, h=20, $fn=16);
}

// ============================================================ 12. PRESSE-ÉTOUPES DU FOND DE TÊTE
module bsp_presse_etoupes() for (p=BSP_PE) translate([p[0], p[1], BSP_HZ0]) difference() {
    union() {
        translate([0, 0, -12]) cylinder(r=p[3] + 4, h=12, $fn=6);
        translate([0, 0, -32]) cylinder(r=p[3], h=20, $fn=40);
        translate([0, 0, -eps]) cylinder(r=p[3] - 1, h=BSP_T + 2*eps, $fn=40);
        translate([0, 0, BSP_T]) cylinder(r=p[3] + 3, h=6, $fn=6);
    }
    translate([0, 0, -40]) cylinder(r=p[2], h=60, $fn=32);
}

// ============================================================ 13. ENVELOPPE DE TÊTE ET PIED
module bsp_tete() {
    difference() {
        bsp_box_shell(BSP_HW, BSP_HD, BSP_HZ0, BSP_HZ1, 20);
        translate([0, -BSP_HD/2, (BSP_HZ0 + BSP_HZ1)/2]) cube([BSP_HW - 24, 20, BSP_HZ1 - BSP_HZ0 - 24], center=true);    // ouverture de façade
        for (s=[-1, 1]) translate([s*BSP_HW/2, BSP_SOC_Y, BSP_SOC_Z]) rotate([0, 90, 0]) linear_extrude(height=20, center=true) rrect(99, 89, 14);  // passages des socles
        for (s=[-1, 1], p=BM_SOC_VIS) translate([s*BSP_HW/2, BSP_SOC_Y + p[0], BSP_SOC_Z + p[1]]) rotate([0, 90, 0]) cylinder(r=2.2, h=10, center=true, $fn=14);   // vis des socles
        for (x=[-150, 150], z=[BSP_HZ0 + 6, BSP_HZ1 - 6]) translate([x, -BSP_HD/2, z]) rotate([90, 0, 0]) cylinder(r=2.6, h=10, center=true, $fn=16);              // vis de façade
        for (p=BSP_PE) translate([p[0], p[1], BSP_HZ0 - 1]) cylinder(r=p[3] - 1, h=BSP_T + 2, $fn=40);
        for (x=[-175, 175], z=[665, 1335]) translate([x, BSP_HD/2 + 1, z]) rotate([90, 0, 0]) cylinder(r=3.2, h=5, $fn=12);
    }
    translate([0, 0, BSP_HZ1 - eps]) hull() {                                                                          // chapeau
        linear_extrude(height=6) rrect(BSP_HW + 16, BSP_HD + 16, 22);
        translate([0, 0, 12]) linear_extrude(height=4) rrect(BSP_HW, BSP_HD, 18);
    }
}
module bsp_pied() {
    difference() {
        union() {
            bsp_box_shell(BSP_PW, BSP_PD, BSP_BASE[2] - BSP_T, BSP_HZ0, 16);
            linear_extrude(height=BSP_BASE[2]) rrect(BSP_BASE[0], BSP_BASE[1], 20);
            for (s=[-1, 1]) translate([s*BSP_PW/2, 0, BSP_BASE[2] - eps]) rotate([90, 0, 0])                         // goussets
                linear_extrude(height=8, center=true) polygon([[0, 0], [s*45, 0], [0, 70]]);
        }
        translate([0, 0, BSP_BASE[2] + 20]) linear_extrude(height=BSP_HZ0) rrect(BSP_PW - 2*BSP_T, BSP_PD - 2*BSP_T, 14);   // pied ouvert en haut
        translate([0, 0, -1]) linear_extrude(height=BSP_BASE[2] + 30) rrect(200, 120, 10);                             // passage des câbles
        for (x=[-1, 1], y=[-1, 1]) translate([x*BSP_ANC[0], y*BSP_ANC[1], -1]) cylinder(r=7, h=BSP_BASE[2] + 2, $fn=20);
        translate([0, -BSP_PD/2, 300]) cube([220, 20, 380], center=true);                                             // trappe de visite
            }
    translate([0, 0, BSP_HZ0 - 12]) difference() { linear_extrude(height=12) rrect(BSP_PW - 2*BSP_T + eps, BSP_PD - 2*BSP_T + eps, 14);   // cadre d'appui de la tête
        translate([0, 0, -1]) linear_extrude(height=14) rrect(BSP_PW - 30, BSP_PD - 30, 8); }
}
module bsp_trappe() {
    difference() {
        bm_xz(-BSP_PD/2 - eps, 2) translate([0, 300]) rrect(236, 396, 8);
        translate([0, -BSP_PD/2, 470]) rotate([90, 0, 0]) cylinder(r=7, h=10, center=true, $fn=20);
    }
}
module bsp_trappe_serrure() translate([0, -BSP_PD/2 - 2, 470]) rotate([90, 0, 0]) { cylinder(r=9, h=3, $fn=28); cylinder(r=6.8, h=14, center=true, $fn=24); }

// ============================================================ 14. KIT DE SCELLEMENT : tiges, rondelles, écrous, gabarit
module bsp_tiges() for (x=[-1, 1], y=[-1, 1]) translate([x*BSP_ANC[0], y*BSP_ANC[1], 0]) {
    translate([0, 0, -300]) cylinder(r=6, h=345, $fn=20);
    translate([0, 0, -300]) rotate([0, 90, 0]) translate([0, 0, -6]) rotate([0, 0, 0]) cylinder(r=6, h=60, $fn=16);     // crochet d'ancrage
}
module bsp_ecrous() for (x=[-1, 1], y=[-1, 1]) translate([x*BSP_ANC[0], y*BSP_ANC[1], BSP_BASE[2]]) difference() {
    union() { cylinder(r=12, h=2.5, $fn=28); translate([0, 0, 2.5]) cylinder(r=10, h=10, $fn=6); }
    translate([0, 0, -1]) cylinder(r=6.2, h=15, $fn=16);
}
// gabarit noyé, affleurant à la surface du massif
module bsp_gabarit() translate([0, 0, -4]) difference() {
    linear_extrude(height=4) rrect(2*BSP_ANC[0] + 60, 2*BSP_ANC[1] + 60, 10);
    translate([0, 0, -1]) linear_extrude(height=6) rrect(2*BSP_ANC[0] - 60, 2*BSP_ANC[1] - 60, 8);
    for (x=[-1, 1], y=[-1, 1]) translate([x*BSP_ANC[0], y*BSP_ANC[1], -1]) cylinder(r=6.5, h=6, $fn=16);
}

// ============================================================ 15. KIT DE MISE À LA TERRE DU PIED
BSP_GOUJON = [130, 0];                  // goujon de terre soudé sur la platine du pied
BSP_TERRE_PATH = bm_join([bm_bez([BSP_GOUJON[0] - 24, 0, 32], [80, 0, 32], [85, -30, 40], [85, -30, 0], 8),
                          bm_bez([85, -30, 0], [85, -30, -120], [85, 60, -260], [85, 320, -330], 12)]);
module bsp_terre_goujon() translate([BSP_GOUJON[0], BSP_GOUJON[1], BSP_BASE[2] - eps]) cylinder(r=4, h=40, $fn=14);
module bsp_terre_ecrous() translate([BSP_GOUJON[0], BSP_GOUJON[1], 0]) for (z=[22, 30.5]) translate([0, 0, z]) difference() {
    cylinder(r=7, h=6, $fn=6); translate([0, 0, -1]) cylinder(r=4.1, h=8, $fn=12); }
module bsp_terre_cosse() translate([BSP_GOUJON[0], BSP_GOUJON[1], 28]) difference() {
    union() { cylinder(r=9, h=2.5, $fn=24); hull() { translate([-8, -3, 0]) cube([1, 6, 2.5]); translate([-24, 0, 0]) cylinder(r=5.5, h=8, $fn=16); } }
    translate([0, 0, -1]) cylinder(r=4.4, h=5, $fn=14);
    translate([-30, 0, 4]) rotate([0, 90, 0]) cylinder(r=4.05, h=14, $fn=12);
}
module bsp_terre_conducteur() bm_poly([bm_mesh(BSP_TERRE_PATH, 4, 10)]);

// ============================================================ CONTEXTE : CÂBLE D'ALIMENTATION
BSP_FOURREAUX = [[0, 20, 37.5], [-70, -20, 25]];     // x, y, rayon extérieur (alimentation, communication)
function bsp_fourreau_path(f, z0=30, y1=600) = bm_join([[[f[0], f[1], z0], [f[0], f[1], -330]], bm_bez([f[0], f[1], -330], [f[0], f[1], -470], [f[0], 150, -470], [f[0], y1, -470], 12)]);
BSP_ALIM_PATH = bsp_fourreau_path(BSP_FOURREAUX[0], BSP_HZ0 + 30, 640);
module bsp_alim_gaine() bm_poly([bm_mesh(BSP_ALIM_PATH, 15, 24)]);
function bsp_cond_path(i) = let(a = [162, 234, 90, 306, 18][i], x0 = 8*cos(a), y0 = 20 + 8*sin(a))
    bm_bez([x0, y0, BSP_HZ0 + 26], [x0, y0, BSP_HZ0 + 60], [BSP_BORN_X[i], BSP_PL_Y - 40, BSP_HZ0 + 50], [BSP_BORN_X[i], BSP_PL_Y - 40, BSP_R_BORN - 26], 8);
module bsp_alim_conducteur(i) bm_poly([bm_mesh(bsp_cond_path(i), 4, 10)]);

// ============================================================ CONTEXTE : MASSIF BÉTON ET FOURREAUX, SOL ET POTELETS
module bsp_massif() difference() {
    translate([0, 0, -BSP_MASSIF[2]/2]) cube(BSP_MASSIF, center=true);
    for (f=BSP_FOURREAUX) bm_poly([bm_mesh(bsp_fourreau_path(f), f[2] + 0.1, 28)]);                       // passage des fourreaux
    bm_poly([bm_mesh(BSP_TERRE_PATH, 5, 10)]);                                                             // passage du conducteur de terre
    difference() {                                                                                           // logement du gabarit
        translate([0, 0, -4.05]) linear_extrude(height=5) rrect(2*BSP_ANC[0] + 60.2, 2*BSP_ANC[1] + 60.2, 10);
        translate([0, 0, -6]) linear_extrude(height=8) rrect(2*BSP_ANC[0] - 60.2, 2*BSP_ANC[1] - 60.2, 8);
    }
    for (x=[-1, 1], y=[-1, 1]) translate([x*BSP_ANC[0], y*BSP_ANC[1], -300]) cylinder(r=6.05, h=310, $fn=20);   // tiges scellées (le crochet est noyé)
}
module bsp_fourreaux() for (f=BSP_FOURREAUX) difference() {
    bm_poly([bm_mesh(bsp_fourreau_path(f), f[2], 28)]);
    bm_poly([bm_mesh(bsp_fourreau_path(f, 40, 610), f[2] - 4, 28)]);
}
module bsp_sol() translate([0, 0, -40]) difference() {
    linear_extrude(height=40) square([1500, 1300], center=true);
    translate([0, 0, -1]) linear_extrude(height=42) square([BSP_MASSIF[0] + 0.2, BSP_MASSIF[1] + 0.2], center=true);
    for (p=BSP_POT) translate([p[0], p[1], -1]) cylinder(r=45.1, h=42, $fn=40);
}
BSP_POT = [[-470, -200], [470, -200]];
module bsp_potelets() for (p=BSP_POT) translate([p[0], p[1], -40]) {
    cylinder(r=45, h=800, $fn=40);
    translate([0, 0, 800 - eps]) scale([1, 1, 0.35]) sphere(45, $fn=32);
}
module bsp_potelets_bandes() for (p=BSP_POT, z=[560, 700]) translate([p[0], p[1], z]) cylinder(r=45.6, h=60, $fn=40);
