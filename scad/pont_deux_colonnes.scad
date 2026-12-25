// Thème OUTILLAGE : PONT ÉLÉVATEUR à deux colonnes, électromécanique (vis et écrou), 3,2 t.
// Formes communes avec la voiture de l'accueil : scad/pont2c.scad. Colonne maîtresse (Y négatif) assemblée, colonne opposée démontée.
// Tout est décrit en position montée ; les écartements sont dans le manifeste.
include <common.scad>
include <pont2c.scad>
PD_H = 800;                                    // hauteur représentée du dessus des tampons
PD_Z = PD_H - P2_T;                            // milieu des bras
PD_AV = [470, 640];                            // bras court, côté moteur du véhicule
PD_AR = [900, 850];                            // bras long
PD_ECROU = PD_Z + 300;                         // dessous de la platine du chariot, posée sur l'écrou porteur
module pd_m() p2_cotes([-1]) children();
module pd_ar() mirror([1, 0, 0]) children();

// ---------------------------------------------------------------- colonne maîtresse assemblée
module pd_m_colonne() pd_m() { p2_colonne(); p2_embase(); }
module pd_m_carter() pd_m() { p2_capot(); p2_bandeau(); }
module pd_m_vis() pd_m() { p2_vis(90, 2435); p2_axes(PD_H); p2_tampon_vis(PD_H, PD_AV); pd_ar() p2_tampon_vis(PD_H, PD_AR); p2_chevilles(); }
module pd_m_bras() pd_m() { pd_chariot(); pd_bras(0); pd_bras(1); }
module pd_m_noir() pd_m() { p2_tampon(PD_H, PD_AV); pd_ar() p2_tampon(PD_H, PD_AR); pd_butoir(); pd_patins(); }
module pd_m_secteurs() pd_m() { pd_secteurs(); pd_doigts(); }

// ---------------------------------------------------------------- colonne opposée
module pd_platine() difference() {             // platine de tête : porte la butée de la vis et le moteur
    translate([-150, P2_YI + 1, 2460]) cube([300, 206, 12]);
    translate([0, 1500, 2450]) cylinder(r=30, h=40, $fn=48);
}
module pd_colonne() { p2_colonne(); pd_platine(); }

PD_PAS = 12;                                   // filet trapézoïdal, figuré par des gorges
module pd_filet(z0, z1) let(n = floor((z1 - z0)/PD_PAS)) translate([0, 1500, z0]) rotate_extrude($fn=24)
    polygon(concat([[0, 0]], [for (i=[0:n-1], q=[[16.5, 0], [16.5, 3], [20, 5], [20, 10]]) [q[0], i*PD_PAS + q[1]]], [[16.5, n*PD_PAS], [0, n*PD_PAS]]));
module pd_vis() { pd_filet(130, 2430); translate([0, 1500, 104]) cylinder(r=16.5, h=30, $fn=40); translate([0, 1500, 2426]) cylinder(r=20, h=48, $fn=40); translate([0, 1500, 2473]) cylinder(r=16.5, h=72, $fn=40); }
module pd_palier_bas() difference() { union() { translate([-60, 1450, 76]) cube([120, 100, 10]); translate([0, 1500, 86]) cylinder(r=36, h=34, $fn=48); } translate([0, 1500, 100]) cylinder(r=17, h=40, $fn=40); }
module pd_butee() translate([0, 1500, 2472.5]) difference() { union() { cylinder(r=42, h=6, $fn=56); cylinder(r=38, h=18, $fn=56); translate([0, 0, 12]) cylinder(r=42, h=6, $fn=56); } translate([0, 0, -1]) cylinder(r=17, h=22, $fn=40); }

module pd_trou_vis() translate([0, 1500, -50]) cylinder(r=20.8, h=400, $fn=40);
module pd_ecrou_porteur() translate([0, 0, PD_ECROU]) difference() {     // bronze, la platine du chariot repose sur sa collerette
    union() { translate([0, 1500, -18]) cylinder(r=58, h=17.8, $fn=64); translate([0, 1500, -96]) cylinder(r=39, h=80, $fn=64); }
    pd_trou_vis_n(); for (a=[0:90:270]) translate([0, 1500, -30]) rotate(a) translate([48, 0, 0]) cylinder(r=5.4, h=40, $fn=20); }
module pd_trou_vis_n() translate([0, 1500, -200]) cylinder(r=20.8, h=260, $fn=40);
module pd_ecrou_securite() translate([0, 0, PD_ECROU]) { difference() {  // acier, sans charge, juste sous l'écrou porteur
    translate([0, 1500, -148]) cylinder(r=48, h=48, $fn=64); pd_trou_vis_n(); }
    for (s=[-1, 1]) translate([s*44, 1500, -101]) cylinder(r=4, h=80, $fn=20); }            // guides : mêmes tours que l'écrou porteur
module pd_vis_controle() translate([0, 1456, PD_ECROU - 99]) { cylinder(r=3, h=76, $fn=16); translate([0, 0, 4]) hex(10, 6); }

// ---------------------------------------------------------------- entraînement
PD_M = [-88, 1426];                            // axe du moteur
module pd_gorges(r, h) for (z=[6:5:h-6]) translate([0, 0, z]) rotate_extrude($fn=64) translate([r, 0]) circle(1.2, $fn=6);
module pd_poulie_vis() translate([0, 1500, 2492]) { difference() { union() { cylinder(r=80, h=40, $fn=80); translate([0, 0, -1.4]) cylinder(r=34, h=48, $fn=48); }
    translate([0, 0, -5]) cylinder(r=17, h=70, $fn=40); pd_gorges(80, 40); for (a=[0:60:300]) rotate(a) translate([54, 0, -1]) cylinder(r=14, h=50, $fn=32); } }
module pd_poulie_moteur() translate([PD_M[0], PD_M[1], 2492]) difference() { cylinder(r=25, h=40, $fn=48); pd_gorges(25, 40); translate([0, 0, -1]) cylinder(r=11, h=50, $fn=32); }
module pd_courroie() translate([0, 0, 2496]) linear_extrude(32) difference() {
    hull() { translate([0, 1500]) circle(85, $fn=80); translate(PD_M) circle(30, $fn=48); }
    hull() { translate([0, 1500]) circle(80.4, $fn=80); translate(PD_M) circle(25.4, $fn=48); } }
module pd_support() { difference() { translate([-150, 1360, 2556]) cube([300, 222, 8]); translate([PD_M[0], PD_M[1], 2550]) cylinder(r=30, h=20, $fn=40); }
    for (p=[[128, 1400], [128, 1562], [-134, 1562]]) translate([p[0], p[1], 2472.5]) hex(20, 83.4); }
module pd_moteur() translate([PD_M[0], PD_M[1], 2564.3]) { cylinder(r=72, h=12, $fn=64); translate([0, 0, 12]) cylinder(r=60, h=176, $fn=64);
    for (a=[0:15:345]) rotate(a) translate([58, -1.6, 20]) cube([11, 3.2, 156]); translate([0, 0, 186]) cylinder(r=70, h=38, $fn=64); translate([50, -34, 60]) cube([40, 68, 84]); }
module pd_arbre() translate([PD_M[0], PD_M[1], 2489]) cylinder(r=10.8, h=76, $fn=32);

// ---------------------------------------------------------------- chariot
module pd_chariot() translate([0, 0, PD_Z]) {
    difference() { union() { translate([-116, 1398, -70]) cube([232, 12, 760]); for (s=[-1, 1]) translate([s*111 - 5, 1398, -70]) cube([10, 168, 760]);
            translate([-82, 1372, -58]) cube([164, 28, 440]); }
        translate([-90, 1360, 58.5]) cube([180, 42, 16]); }
    difference() { translate([-106, 1409, 300]) cube([212, 151, 22]); translate([0, 1500, 290]) cylinder(r=24, h=40, $fn=48); }        // platine posée sur l'écrou porteur
    for (s=[-1, 1]) translate([s*92 - 4, 1409, 322]) cube([8, 120, 90]);
    for (e=[-58, 46]) translate([0, 0, e]) linear_extrude(12) difference() { hull() { for (k=[-1, 1]) translate([k*P2_PIV[0], P2_PIV[1]]) circle(62, $fn=48); translate([-84, 1374]) square([168, 6]); }
        for (k=[-1, 1]) translate([k*P2_PIV[0], P2_PIV[1]]) circle(24.4, $fn=40); for (k=[-1, 1]) translate([k*PD_D[0], PD_D[1]]) circle(9.4, $fn=24); }
}
module pd_patins() translate([0, 0, PD_Z]) for (s=[-1, 1], z=[-60, 560]) { translate([s*129 - 12.6, 1412, z]) cube([25.2, 60, 120]); translate([s*129 - 12.6, 1500, z]) cube([25.2, 60, 120]); }
module pd_butoir() translate([0, 37, 112]) p2_butoir(PD_H);

// ---------------------------------------------------------------- bras et verrouillage
module pd_bras(k) { if (k == 0) { p2_bras1(PD_H, PD_AV); p2_bras2(PD_H, PD_AV); } else pd_ar() { p2_bras1(PD_H, PD_AR); p2_bras2(PD_H, PD_AR); } }
module pd_axe(k) intersection() { p2_axes(PD_H); translate([k > 0 ? 0 : -400, 1000, 0]) cube([400, 600, 3000]); }
module pd_tampon_vis(k) if (k == 0) p2_tampon_vis(PD_H, PD_AV); else pd_ar() p2_tampon_vis(PD_H, PD_AR);
module pd_tampon(k) if (k == 0) p2_tampon(PD_H, PD_AV); else pd_ar() p2_tampon(PD_H, PD_AR);
PD_D = [50, 1348];                             // doigt de verrouillage : devant le chariot, à portée du secteur du bras
module pd_secteurs() { p2_secteur(PD_H, PD_AV); pd_ar() p2_secteur(PD_H, PD_AR); }
module pd_doigts() for (k=[-1, 1]) translate([k*PD_D[0], PD_D[1], PD_Z]) {
    translate([0, 0, 40]) cylinder(r=9, h=120, $fn=28); translate([0, 0, 59]) linear_extrude(12) for (a=[0:30:330]) rotate(a) hull() { circle(8, $fn=16); translate([15.5, 0]) circle(1.2, $fn=8); }
    translate([0, 0, 174]) rotate([90, 0, 0]) rotate_extrude($fn=36) translate([15, 0]) circle(2.6, $fn=10); }
module pd_ressorts() for (k=[-1, 1]) translate([k*PD_D[0], PD_D[1], PD_Z + 76]) ressort(12.5, 1.6, 7, 50, seg=20, sides=6);

// ---------------------------------------------------------------- synchronisation
module pd_disque() translate([0, 1500, 2486]) difference() { cylinder(r=74, h=3, $fn=72); translate([0, 0, -1]) cylinder(r=43, h=6, $fn=40); for (a=[0:20:340]) rotate(a) translate([66, -4, -1]) cube([20, 8, 6]); }
module pd_capteur() { translate([78, 1500, 2487.5]) rotate([0, 90, 0]) { cylinder(r=6, h=52, $fn=28); translate([0, 0, 24]) hex(17, 5); translate([0, 0, 52]) cylinder(r=4, h=14, $fn=20); }
    difference() { union() { translate([110, 1480, 2472.5]) cube([4, 40, 34]); translate([110, 1480, 2472.5]) cube([26, 40, 3]); } translate([100, 1500, 2487.5]) rotate([0, 90, 0]) cylinder(r=6.3, h=30, $fn=28); } }

// ---------------------------------------------------------------- variantes : cheville entière, entraînement hydraulique
module pd_cheville() translate([1130, 1490, 0]) { translate([0, 0, -150]) cylinder(r=10, h=205, $fn=32); translate([0, 0, -158]) cylinder(r1=14, r2=10, h=26, $fn=32); hex(30, 16); translate([0, 0, -4]) cylinder(r=19, h=4, $fn=36); }
module pd_cheville_bague() translate([1130, 1490, -128]) difference() { cylinder(r=14, h=48, $fn=32); translate([0, 0, -1]) cylinder(r=10.4, h=60, $fn=32); for (a=[0:90:270]) rotate(a) translate([5, -1.2, -1]) cube([20, 2.4, 36]); }
PD_V = [0, 2300];                              // ensemble hydraulique présenté à côté
module pd_h_verin() translate([PD_V[0], PD_V[1], 0]) { cylinder(r=43, h=1180, $fn=56); translate([0, 0, 1180]) cylinder(r=49, h=46, $fn=56); translate([0, 0, 0]) cylinder(r=49, h=30, $fn=56); translate([40, -14, 40]) cube([40, 28, 34]); }
module pd_h_tige() translate([PD_V[0], PD_V[1], 1226]) { cylinder(r=29, h=560, $fn=48); translate([-40, -40, 560]) cube([80, 80, 14]); for (s=[-1, 1]) translate([-24, s*30 - 5, 574]) cube([48, 10, 96]); }
module pd_h_roue() translate([PD_V[0], PD_V[1], 1840]) rotate([90, 0, 0]) { difference() { cylinder(r=62, h=44, center=true, $fn=64); cylinder(r=14, h=60, center=true, $fn=32); } cylinder(r=13.6, h=92, center=true, $fn=32); }
module pd_maillon(p, a, i) translate(p) rotate([0, a, 0]) for (s=[-1, 1]) translate([0, s*(i%2 == 0 ? 9 : 14), 0]) rotate([90, 0, 0]) linear_extrude(4, center=true) hull() { translate([0, -13]) circle(9, $fn=14); translate([0, 13]) circle(9, $fn=14); }
module pd_h_chaine() translate([PD_V[0], PD_V[1], 1840]) {                  // chaîne à mailles jointives : un brin ancré au pied, l'autre tire le chariot
    for (i=[1:28]) pd_maillon([-72, 0, -26*i + 13], 0, i); for (i=[1:52]) pd_maillon([72, 0, -26*i + 13], 0, i);
    for (i=[0:8]) let(a = 180 - i*22.5) pd_maillon([72*cos(a), 0, 72*sin(a)], 90 - a, i); }
module pd_h_cables() for (s=[-1, 1]) { translate([PD_V[0] + s*130, PD_V[1], 60]) { cylinder(r=5, h=1840, $fn=14); translate([0, 0, -60]) cylinder(r=9, h=160, $fn=24); translate([0, 0, -20]) hex(26, 14); }
    translate([PD_V[0] + s*130, PD_V[1], 1840]) cylinder(r=9, h=110, $fn=24); }
module pd_h_cliquet() translate([PD_V[0] + 250, PD_V[1], 700]) { translate([-20, -40, 0]) cube([14, 80, 130]); translate([-20, -9, 40]) rotate([0, 25, 0]) cube([90, 18, 26]); }
module pd_h_aimant() translate([PD_V[0] + 250, PD_V[1], 700]) { translate([-6, -24, 74]) cube([52, 48, 52]); }
module pd_h_cremaillere() translate([PD_V[0] + 330, PD_V[1], 260]) difference() { translate([0, -40, 0]) cube([12, 80, 1000]); for (z=[70:100:930]) translate([-5, -24, z]) cube([30, 48, 46]); }
