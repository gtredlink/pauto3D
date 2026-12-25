// Thème ESSUYAGE ET LAVE-GLACE — berline compacte générique, conduite à gauche, essuyage en tandem.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut. Unités : mm.
// Origine : milieu du tube de la tringlerie avant, sous la baie de pare-brise.
// Planche de catalogue : orientations réelles, groupes rapprochés :
//   - groupe avant dessiné dans le repère « baie » ess_w() : pare-brise incliné de ESS_TH sur l'horizontale,
//     z local = axe des pivots (normale au vitrage), x local vers l'avant-bas, -x local = vers le haut de la vitre.
//     Balais en position de repos, pointes vers la droite (-Y).
//   - réservoir et pompe de lave-glace : à l'avant droit (ESS_RES), sous le capot.
//   - groupe arrière (ESS_AR, posé sous le groupe avant) dans le repère « lunette » ess_wr() : lunette inclinée de 55°,
//     z local = axe du pivot, x local = vers le haut de la lunette.
//   - pare-brise de contexte (translucide) pour situer balais et bras.
// Toutes les pièces sont dessinées en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

ESS_TH  = 28;               // inclinaison du pare-brise (normale des pivots : [sin, 0, cos])
ESS_P1  = [0, 430, 0];      // pivot côté conducteur (gauche)
ESS_P2  = [0, -130, 0];     // pivot côté passager
ESS_GZ  = 20;               // plan du vitrage, z local
ESS_M   = [45, 150];        // axe de sortie du moteur avant (x, y locaux)
ESS_ZB  = -104;             // plan des rotules de la tringlerie
ESS_T1  = [-55, -50];       // bout du bras conducteur (centre du balai 650)
ESS_T2  = [-25, -560];      // bout du bras passager (centre du balai 400)
ESS_L1  = 650;  ESS_L2 = 400;
ESS_RES = [380, -430, -240];  // centre du réservoir de lave-glace
ESS_AR  = [150, 250, -450];   // pivot d'essuie-glace arrière (sortie de lunette), posé sous le groupe avant
ESS_TR  = [30, -290];         // bout du bras arrière (repère lunette)
ESS_LR  = 330;

module ess_w()  rotate([0, ESS_TH, 0]) children();
module ess_wr() translate(ESS_AR) rotate([0, -55, 0]) children();
function ess_wpt(p) = [p[0]*cos(ESS_TH) + p[2]*sin(ESS_TH), p[1], -p[0]*sin(ESS_TH) + p[2]*cos(ESS_TH)];
function ess_ang(a, b) = atan2(b[1]-a[1], b[0]-a[0]);
function ess_dist(a, b) = sqrt(pow(b[0]-a[0], 2) + pow(b[1]-a[1], 2));
module ess_y_ext(L) rotate([90, 0, 0]) linear_extrude(height=L, center=true) children();   // profil (x,z) extrudé selon Y

// ============================================================ TRINGLERIE AVANT
ESS_CRA = ESS_M + 40*[cos(200), sin(200)];     // rotule de manivelle vers le pivot passager
ESS_CRB = ESS_M + 30*[cos(20), sin(20)];       // rotule de manivelle vers le pivot conducteur
function ess_lev(p) = [p[0]+50, p[1]];          // rotule de levier de pivot
ESS_VISM = [[12,130],[84,128],[84,184]];         // vis de fixation du moteur sur la platine

module ess_palier(p) translate([p[0], p[1], 0]) {
    translate([0,0,-92]) cylinder(r=15, h=100, $fn=48);                 // fourreau de pivot
    translate([0,0,0]) cylinder(r=19, h=8, $fn=48);                      // portée sous la grille d'auvent
    translate([0,0,8-eps]) cylinder(r=12, h=10, $fn=40);                  // fût fileté
    translate([0,0,-30]) linear_extrude(height=8) difference() {          // oreille de fixation (silentbloc)
        hull() { circle(15, $fn=40); translate([-38, 0]) circle(13, $fn=40); }
        translate([-38, 0]) circle(6.5, $fn=24);
    }
    hull() { translate([0,0,-55]) cylinder(r=13, h=20, $fn=32); translate([-30, 0, -40]) rotate([90,0,0]) cylinder(r=11, h=26, center=true, $fn=32); }
}
module ess_levier(p) translate([0,0,ESS_ZB+4]) {
    linear_extrude(height=5) hull() { translate([p[0], p[1]]) circle(12, $fn=32); translate(ess_lev(p)) circle(8, $fn=24); }
    translate(ess_lev(p)) translate([0,0,-4]) sphere(5.5, $fn=24);
}
module ess_biellette(a, b) translate([0,0,ESS_ZB]) {
    translate([0,0,-6]) linear_extrude(height=4) hull() { translate(a) circle(6, $fn=24); translate(b) circle(6, $fn=24); }
    for (q=[a, b]) translate([q[0], q[1], -8]) difference() {
        cylinder(r=9, h=9, $fn=32);
        translate([0,0,8]) sphere(5.6, $fn=24);
    }
}
module tringlerie_chassis() ess_w() {
    for (p=[ESS_P1, ESS_P2]) ess_palier(p);
    translate([-30, ESS_P2[1], -40]) rotate([-90,0,0]) cylinder(r=11, h=ESS_P1[1]-ESS_P2[1], $fn=40);   // tube porteur
    // platine moteur
    translate([0,0,-56]) linear_extrude(height=5) difference() {
        hull() { for (y=[122, 200]) translate([-30, y]) circle(13, $fn=32); for (y=[128, 188]) translate([84, y]) circle(13, $fn=32); }
        translate(ESS_M) circle(9, $fn=32);
        for (q=ESS_VISM) translate(q) circle(3.5, $fn=16);
    }
    for (q=ESS_VISM) translate([q[0], q[1], -51]) hex(10, 5);   // vis de fixation moteur
}
module tringlerie_mecanisme() ess_w() {
    for (p=[ESS_P1, ESS_P2]) translate([p[0], p[1], 0]) {                   // axes de pivot
        translate([0,0,ESS_ZB+1]) cylinder(r=7, h=-ESS_ZB+29, $fn=32);
        translate([0,0,30-eps]) cylinder(r1=7.2, r2=5.8, h=12, $fn=24);    // cône cannelé
        translate([0,0,42-eps]) cylinder(r=4, h=10, $fn=16);               // filetage
    }
    for (p=[ESS_P1, ESS_P2]) ess_levier(p);
    // manivelle (clavetée sur l'arbre de sortie du moteur)
    translate([0,0,-99]) linear_extrude(height=5) difference() {
        union() for (q=[ESS_CRA, ESS_CRB]) hull() { translate(ESS_M) circle(12, $fn=32); translate(q) circle(8, $fn=24); }
        translate(ESS_M) circle(6.02, $fn=24); }
    for (q=[ESS_CRA, ESS_CRB]) translate([q[0], q[1], ESS_ZB]) sphere(5.5, $fn=24);
    translate([ESS_M[0], ESS_M[1], -105]) hex(13, 6+eps);          // écrou de manivelle
    ess_biellette(ESS_CRA, ess_lev(ESS_P2));
    ess_biellette(ESS_CRB, ess_lev(ESS_P1));
}

// ============================================================ MOTEUR D'ESSUIE-GLACE AVANT
module ess_carter2d() offset(r=6, $fn=24) offset(delta=-6) hull() {
    translate(ESS_M) circle(36, $fn=64); translate([20, 116]) circle(17, $fn=40); translate([20, 196]) circle(14, $fn=32);
}
module moteur_av_carter() ess_w() {
    hull() {
        translate([0,0,-92]) linear_extrude(height=1) offset(delta=-3) ess_carter2d();
        translate([0,0,-89]) linear_extrude(height=31) ess_carter2d();
    }
    translate([ESS_M[0], ESS_M[1], -99]) cylinder(r=6, h=8, $fn=24);           // arbre de sortie cannelé
    difference() { translate([20, 113, -70]) rotate([90,0,0]) cylinder(r=34, h=6, $fn=64); translate([-30, 100, -57]) cube([100, 20, 40]); }   // bride de moteur, arasée sous la platine
    for (q=ESS_VISM) translate([q[0], q[1], -58-eps]) cylinder(r=7, h=2+eps, $fn=24);   // tampons
}
module moteur_av_corps() ess_w() translate([20, 107, -70]) rotate([90,0,0]) {
    intersection() { rcyl(31, 84, 6, fn_mid); translate([0,0,42]) cube([58, 70, 90], center=true); }
    translate([0,0,84-eps]) cylinder(r=12, h=8, $fn=32);                        // palier arrière
}
module moteur_av_prise() ess_w() difference() {
    translate([86, 150, -74]) rbox([22, 30, 22], 3);
    translate([92, 150, -74]) cube([14, 22, 14], center=true);
}

// ============================================================ BRAS D'ESSUIE-GLACE
// repère du bras : origine sur l'axe du pivot, +X vers le bout du bras
module ess_bras_forme(L, zt=42) {
    difference() {
        union() {
            translate([0,0,22]) cylinder(r=14, h=22, $fn=48);                          // tête
            hull() { translate([0,0,30]) cylinder(r=13, h=16, $fn=40); translate([42,-10,32]) cube([2, 20, 14]); }
            difference() {                                                              // bras en U
                hull() { translate([40,-9,33]) cube([1, 18, 13]); translate([L-14,-6,zt]) cube([1, 12, 10]); }
                hull() { translate([40,-7,31]) cube([1, 14, 13]); translate([L-14,-4.5,zt-2]) cube([1, 9, 10]); }
            }
            translate([60, 0, 32]) rotate([90,0,0]) cylinder(r=4, h=22, center=true, $fn=20);   // axe d'articulation
        }
        translate([0,0,21]) cylinder(r1=7.4, r2=6, h=23, $fn=24);
    }
    // crochet en J pour l'adaptateur du balai
    translate([L-16, -4.5, zt+2]) cube([18, 9, 3]);
    translate([L+2, 4.5, zt-3]) rotate([90,0,0]) linear_extrude(height=9) arc2d(2, 5, -90, 90, 16);
    translate([L-10, -4.5, zt-8]) cube([12, 9, 3]);
}
module ess_bras_place(p, t) translate([p[0], p[1], 0]) rotate([0,0,ess_ang(p, t)]) children();
module bras_av_cond() ess_w() ess_bras_place(ESS_P1, ESS_T1) ess_bras_forme(ess_dist(ESS_P1, ESS_T1), 46);
module bras_av_pass() ess_w() ess_bras_place(ESS_P2, ESS_T2) ess_bras_forme(ess_dist(ESS_P2, ESS_T2), 46);
module ess_capuchon() translate([0,0,46]) difference() {
    union() { rcyl(12.5, 13, 3, 40); translate([-15, -5, 2]) cube([6, 10, 6]); }
    translate([0,0,-1]) cylinder(r=9, h=9, $fn=32);
}
module capuchons_av() ess_w() for (p=[ESS_P1, ESS_P2]) translate([p[0], p[1], 0]) rotate([0,0,ess_ang(p, p==ESS_P1 ? ESS_T1 : ESS_T2)]) ess_capuchon();

// ============================================================ BALAIS PLATS (profil x,z extrudé selon Y)
module ess_raclette2d() polygon([[-0.4,0],[0.4,0],[1.6,2.6],[3,4],[3,7.5],[-3,7.5],[-3,4],[-1.6,2.6]]);
module ess_deflecteur2d(s=1) scale([s, s]) polygon([[-9,0],[9,0],[8.4,2.4],[3,9],[-1,9.4],[-8,3.4]]);
module ess_balai_plat(L) {
    translate([0,0,7]) ess_y_ext(L-34) ess_deflecteur2d();
    for (s=[-1,1]) hull() {                                                           // embouts
        translate([0, s*(L/2-17), 7]) ess_y_ext(0.2) ess_deflecteur2d();
        translate([0, s*(L/2-1), 7]) ess_y_ext(0.2) ess_deflecteur2d(0.55);
    }
    difference() {                                                                    // adaptateur central
        translate([0,0,16]) rbox([22, 48, 18], 4);
        translate([0,0,22]) cube([12, 60, 12], center=true);
    }
    translate([-11.5, 0, 22]) rbox([4, 18, 10], 1.5);                                // verrou
}
module ess_balai_raclette(L) ess_y_ext(L) ess_raclette2d();
module ess_balai_place(t) translate([t[0], t[1], ESS_GZ]) children();
module balai_av_cond_corps()     ess_w() ess_balai_place(ESS_T1) ess_balai_plat(ESS_L1);
module balai_av_cond_raclette()  ess_w() ess_balai_place(ESS_T1) ess_balai_raclette(ESS_L1);
module balai_av_pass_corps()     ess_w() ess_balai_place(ESS_T2) ess_balai_plat(ESS_L2);
module balai_av_pass_raclette()  ess_w() ess_balai_place(ESS_T2) ess_balai_raclette(ESS_L2);

// ============================================================ GICLEURS (sur la grille d'auvent)
ESS_GIC = [[78, 250, 6], [78, -200, 6]];
module ess_gicleur() {
    hull() { translate([0,0,2]) rbox([34, 14, 4], 1.5); translate([-4,0,8]) rbox([18, 10, 6], 3); }
    for (s=[-1,1]) translate([-10, s*3.5, 9]) sphere(2.8, $fn=20);                    // rotules de jet
    for (s=[-1,1]) translate([s*10, 0, -6]) cube([3, 9, 12], center=true);           // pattes de clip
    translate([4, 0, -16]) cylinder(r=2.4, h=16, $fn=16);                              // embout de durite
}
module gicleurs() ess_w() for (g=ESS_GIC) translate(g) ess_gicleur();

// ============================================================ RÉSERVOIR, POMPE, DURITE
module reservoir() translate(ESS_RES) {
    difference() {
        union() {
            hull() { translate([0,0,30]) rbox([230, 150, 160], 22); translate([20,0,-60]) rbox([180, 130, 80], 22); }
            translate([60, 40, 95]) cylinder(r=21, h=110, $fn=48);                    // goulotte
            translate([60, 40, 205-eps]) cylinder(r=24, h=6, $fn=48);
            for (q=[[-80, 75], [70, 75]]) translate([q[0], q[1]-4, 60]) rotate([-90,0,0]) linear_extrude(height=6)
                difference() { hull() { circle(12, $fn=32); translate([0, 25]) square([24, 2], center=true); } circle(5, $fn=20); }
            translate([105, -20, -80]) rotate([0,90,0]) cylinder(r=13, h=23, $fn=32);  // passe-cloison de pompe
        }
        translate([0,0,30]) rbox([224, 144, 154], 19);
        translate([60, 40, 90]) cylinder(r=17, h=130, $fn=40);
        translate([100, -20, -80]) rotate([0,90,0]) cylinder(r=5.05, h=40, $fn=24);                  // aspiration de la pompe
    }
    // nervures de renfort
    for (x=[-60, 0, 60]) translate([x, -75.5, 20]) rotate([90,0,0]) linear_extrude(height=2) rrect(6, 120, 3);
}
module reservoir_bouchon() translate(ESS_RES + [60, 40, 211]) {
    difference() { rcyl(26, 24, 3, fn_mid); translate([0,0,-1]) cylinder(r=22, h=20, $fn=fn_mid); }
    for (a=[0:20:340]) rotate(a) translate([26, 0, 4]) cube([2, 3, 16], center=false);
    translate([-30, -4, 0]) cube([10, 8, 3]);                                         // languette d'attache
}
ESS_PMP = ESS_RES + [150, -20, -80];   // axe de la pompe (verticale, sur la face avant du réservoir)
module pompe_corps() translate(ESS_PMP) {
    translate([0,0,-55]) rcyl(15, 100, 4, 48);
    translate([0,0,45-eps]) cylinder(r=10, h=8, $fn=32);
    translate([-12, 0, 0]) rotate([0,-90,0]) cylinder(r=5, h=16, $fn=24);            // aspiration dans le passe-cloison
    translate([0,0,52]) cylinder(r=3, h=16, $fn=16);                                   // refoulement
    translate([0,0,66]) cylinder(r=4, h=3, $fn=16);
}
module pompe_prise() translate(ESS_PMP) difference() {
    translate([14, 0, -28]) rbox([16, 22, 24], 2.5);
    translate([18, 0, -28]) cube([12, 16, 18], center=true);
}
ESS_DUR = [ESS_PMP + [0,0,68], ESS_PMP + [0,0,120], [525, -310, -150], [360, -250, -80], [215, -30, -64]];
module durite_lave_glace() {
    pipe(ESS_DUR, 3.2, 12);
    for (g=ESS_GIC) let(b=ess_wpt(g + [4,0,-16]), j=ESS_DUR[4]) pipe([j, [b[0]+25, b[1], b[2]-30], b], 3.2, 12);
    translate(ESS_DUR[4]) sphere(6, $fn=20);                                           // raccord en T
}

// ============================================================ GROUPE ARRIÈRE (repère lunette)
module moteur_ar_carter() ess_wr() {
    translate([0,0,-62]) cylinder(r=12, h=56, $fn=40);                                 // fourreau d'axe
    translate([0,0,-12]) cylinder(r=15, h=6, $fn=40);
    hull() { translate([0,0,-96]) cylinder(r=30, h=34, $fn=64); translate([-10, 48, -90]) cylinder(r=18, h=24, $fn=40); }
    for (a=[110, 230, 350]) rotate(a) translate([0,0,-80]) difference() {              // pattes à silentblocs
        hull() { translate([28,0,0]) cylinder(r=9, h=6, $fn=24); translate([46,0,0]) cylinder(r=10, h=6, $fn=24); }
        translate([46,0,-1]) cylinder(r=4, h=8, $fn=16);
    }
}
module moteur_ar_corps() ess_wr() translate([-10, 54, -78]) rotate([-90,0,0]) {
    rcyl(24, 66, 5, 64);
    translate([0,0,66-eps]) cylinder(r=9, h=6, $fn=24);
}
module moteur_ar_prise() ess_wr() difference() {
    translate([21, 60, -82]) rbox([18, 26, 20], 2.5);
    translate([26, 60, -82]) cube([12, 20, 14], center=true);
}
module moteur_ar_axe() ess_wr() {
    translate([0,0,-70]) cylinder(r=6, h=94, $fn=24);
    translate([0,0,24-eps]) cylinder(r1=6.2, r2=5, h=8, $fn=24);
    translate([0,0,32-eps]) cylinder(r=3.5, h=4, $fn=16);
    translate([0,0,-2]) hex(17, 5);                                                    // écrou de traversée de lunette
}
module bras_ar() ess_wr() ess_bras_place([0,0], ESS_TR) translate([0,0,-16]) ess_bras_forme(ess_dist([0,0], ESS_TR), 54);
module capuchon_ar() ess_wr() rotate([0,0,ess_ang([0,0], ESS_TR)]) translate([0,0,-16]) ess_capuchon();
// balai arrière à armature (étrier principal + 2 palonniers)
module ess_arche(a, z0, h, t, w) rotate([90,0,90]) linear_extrude(height=w, center=true) polygon(concat(
    [for (i=[0:16]) let(u=-1+i/8) [a*u, z0 + h*(1-u*u)]],
    [for (i=[16:-1:0]) let(u=-1+i/8) [a*u, z0 + h*(1-u*u) - t]]));
module ess_balai_armature(L) {
    for (s=[-1,1]) translate([0, s*L/4, 0]) {
        ess_arche(L/4-6, 13, 6, 4, 9);                                                // palonnier
        for (u=[-1,1]) translate([0, u*(L/4-8), 8]) difference() { cube([9, 6, 9], center=true); cube([4, 8, 4], center=true); }   // griffes
    }
    difference() { union() { ess_arche(L/4+4, 19, 13, 4.5, 13); translate([0,0,30]) rbox([14, 30, 12], 3); }        // étrier principal et adaptateur
                   translate([0,0,35.9]) cube([9.4, 44, 12.2], center=true); }                                   // logement du crochet du bras
    for (s=[-1,1]) translate([0, s*L/4, 19]) rotate([0,90,0]) cylinder(r=3, h=13, center=true, $fn=16);   // rivets
    translate([0,0,7.2]) ess_y_ext(L-6) square([7, 1.2], center=true);                 // vertèbre
}
module balai_ar_armature() ess_wr() translate([ESS_TR[0], ESS_TR[1], 0]) ess_balai_armature(ESS_LR);
module balai_ar_raclette()  ess_wr() translate([ESS_TR[0], ESS_TR[1], 0]) ess_balai_raclette(ESS_LR);

// ============================================================ PARE-BRISE (contexte, translucide)
module pare_brise() ess_w() translate([0,0,ESS_GZ-5]) linear_extrude(height=5)
    offset(r=30, $fn=32) offset(delta=-30) polygon([[-10,-720],[-10,720],[-330,690],[-330,-690]]);   // bande basse du pare-brise
