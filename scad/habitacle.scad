// Vue « Habitacle » : siège avant éclaté, console, commandes au plancher, garnitures de pavillon et de planche de bord.
// Repère : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au plancher, dans l'axe du véhicule. mm.
// Formes galbées : scad/habitacle_formes.scad, produit par outils/habitacle_formes.py.
include <common.scad>
include <habitacle_formes.scad>

YS   = 370;              // axe du siège conducteur
PIV  = [-250, 0, 172];   // axe d'inclinaison du dossier (repère du siège)
INCL = 20;               // inclinaison du dossier, degrés
YF   = 205;              // flasques d'assise : demi-écartement
XL = 330; XF = -8; YFR = -34;   // levier de vitesses, pivot et axe du frein à main
ZC = 236;                // dessus de console

module siege()   { translate([0, YS, 0]) children(); }
// repère du dossier : x = normale vers l'avant, y = largeur, z = hauteur le long du dossier
module dossier() { siege() translate(PIV) rotate([0, -INCL, 0]) children(); }
module dos_xy()  { dossier() multmatrix([[0,0,1,0],[0,1,0,0],[1,0,0,0],[0,0,0,1]]) children(); }   // coussins (longueur, largeur, épaisseur)
module tete()    { dossier() translate([0, 0, 812]) multmatrix([[0,0,1,2],[0,1,0,0],[1,0,0,0],[0,0,0,1]]) children(); }

// ---------------------------------------------------------------- siège : housses, mousses, nappes
module hab_ass(n) { siege() { if (n==0) hf_ass_tissu(); if (n==1) hf_ass_cuir(); if (n==2) hf_ass_fil(); if (n==3) hf_ass_nappe(); if (n==4) hf_ass_cordon(); if (n==5) hf_ass_mousse(); if (n==6) hf_ass_ressorts(); } }
module hab_dos(n) { if (n==7) dossier() hf_dos_ressorts(); else dos_xy() { if (n==0) hf_dos_tissu(); if (n==1) hf_dos_cuir(); if (n==2) hf_dos_fil(); if (n==3) hf_dos_nappe(); if (n==4) hf_dos_cordon(); if (n==5) hf_dos_mousse(); } }
module hab_tete(n) { tete() { if (n==0) hf_tete_tissu(); if (n==1) hf_tete_cuir(); if (n==2) hf_tete_fil(); } }
NT = -27;   // plan des tiges d'appui-tête
module hab_tiges() dossier() for (s=[-1,1]) difference() {
    translate([NT, s*62, 590]) { cylinder(r=5.5, h=184, $fn=28); translate([0,0,-3]) cylinder(r1=3.5, r2=5.5, h=3.01, $fn=28); }
    for (i=[0:4]) translate([NT-6.5, s*62-8, 640+i*16]) cube([3, 16, 3]);        // crans
}
module hab_douilles() dossier() for (s=[-1,1]) translate([NT, s*62, 0]) rotate_extrude($fn=36)
    polygon([[5.7,626],[7.2,626],[7.2,693],[12,693],[13.5,694.5],[13.5,698],[12,700],[7,700.5],[5.7,699]]);

// ---------------------------------------------------------------- armature
module flasque2d() difference() {
    offset(r=9) offset(delta=-9) offset(r=-22) offset(delta=22)
        polygon([[-292,140],[-288,198],[-262,216],[-228,206],[-205,176],[-60,160],[150,166],[226,178],[240,160],[236,120],[196,92],[70,86],[-40,92],[-190,86],[-262,92]]);
    translate([PIV[0], PIV[2]]) circle(12, $fn=40);
    for (p=[[-150,126,15],[0,124,17],[95,127,17]]) hull() for (d=[-1,1]) translate([p[0]+d*16, p[1]]) circle(p[2], $fn=32);
    for (p=[[-205,130],[165,128]]) translate(p) circle(9, $fn=28);
}
module hab_arm_assise() siege() {
    for (s=[-1,1]) translate([0, s*(YF+1), 0]) rotate([90,0,0]) {
        translate([0,0,-1]) linear_extrude(2) flasque2d();
        translate([0,0, s>0 ? -1 : -9]) linear_extrude(10) difference() { offset(r=0.01) flasque2d_plein(); offset(delta=-2) flasque2d_plein(); }   // bord tombé
        for (x=[-215,185]) translate([x,0,-1]) linear_extrude(2) translate([-24,46]) rrect_o(48, 52, 10);                                  // pattes sur glissière
    }
    for (p=[[-205,130,11],[165,128,13]]) translate([p[0], -YF, p[1]]) rotate([-90,0,0]) cylinder(r=p[2], h=2*YF, $fn=36);                    // tubes d'entretoise
    // traverses porte-ressorts, tôle pliée
    for (x=[-160,209]) translate([x, YF, 0]) rotate([90,0,0]) linear_extrude(2*YF) offset(r=1) offset(delta=-1) polygon([[-11,206.5],[-11,190],[-9,190],[-9,204.5],[9,204.5],[9,190],[11,190],[11,206.5]]);
}
module flasque2d_plein() offset(r=9) offset(delta=-9) offset(r=-22) offset(delta=22)
    polygon([[-292,140],[-288,198],[-262,216],[-228,206],[-205,176],[-60,160],[150,166],[226,178],[240,160],[236,120],[196,92],[70,86],[-40,92],[-190,86],[-262,92]]);
module rrect_o(w, h, r) translate([w/2, h/2]) rrect(w, h, r, $fn=32);
module hab_arm_dossier() dossier() hf_dos_montants();
module hab_guides() dossier() for (s=[-1,1]) translate([NT, s*62, 580]) rotate_extrude($fn=36) translate([7.35,0]) square([1.6, 44]);
module hab_inclinaison() siege() for (s=[-1,1]) translate([PIV[0], s*(YF+2), PIV[2]]) rotate([s>0 ? -90 : 90,0,0]) rotate_extrude($fn=72)      // articulations à crans
    polygon([[0,0],[35,0],[36,1],[36,5],[34.5,6.5],[27,7],[25,9],[14,9.5],[12,8],[8,8],[7,12],[0,12]]);

// ---------------------------------------------------------------- glissières
module c_ext() difference() { offset(r=3) offset(delta=-3) translate([-22,8]) square([44,24]); offset(r=1.2) offset(delta=-1.2) translate([-20,10]) square([40,20]); translate([-12,25]) square([24,10]); }
module c_int() { translate([-1,13]) square([2,33]); translate([-9,12]) square([18,2]); for (s=[-1,1]) translate([s*9-1,12]) square([2,13]); translate([-14,44]) square([28,2.5]); }
module hab_glissiere(n) siege() for (s=[-1,1]) translate([0, s*(YF+1), 0]) {
    if (n==0) { translate([-285,0,0]) rotate([90,0,90]) linear_extrude(560) c_ext($fn=16);
        for (x=[-268,258]) translate([x,0,0]) { translate([0,0,4]) rbox_v([44,54,8], 9); } }                                                 // semelles de fixation
    if (n==1) translate([-262,0,0]) rotate([90,0,90]) linear_extrude(470) c_int();
    if (n==2) for (x=[-262,252]) translate([x, s*0, 8]) rotate_extrude($fn=36) polygon([[0,0],[10,0],[10,1.6],[6.8,2],[6.4,7],[5.6,7.8],[0,7.8]]);
}
module hab_palonnier() siege() { pipe_l(); }
module pipe_l() { p = [[150,-YF+8,36],[290,-YF+8,36],[322,-YF+40,40],[322,YF-40,40],[290,YF-8,36],[150,YF-8,36]]; pipe(p, 5, 18); }
module hab_palonnier_mousse() siege() translate([322,-95,40]) rotate([-90,0,0]) rcyl(10, 190, 4, 36);

// ---------------------------------------------------------------- habillage latéral, poignée, moteur
YH = 262;
module hab_habillage() siege() { translate([0,YH,0]) hf_habillage(); for (x=[-150,20,190]) translate([x,YF+2,126]) rotate([-90,0,0]) cylinder(r=5, h=YH+14-YF-2, $fn=24); }
module hab_poignee() siege() translate([-20,YH+22,166]) { hf_poignee(); translate([74,0,0]) rotate([90,0,0]) translate([0,0,-6]) rcyl(19, 14, 4, 48); }
module hab_molette() siege() translate([PIV[0]+16,YH+13,PIV[2]+2]) rotate([-90,0,0]) { rcyl(34, 14, 4, 72); for (i=[0:23]) at_polar(33.2, i*15, 1.5) cylinder(r=2.3, h=11, $fn=12); }
module hab_moteur(n) siege() translate([60, 0, 126]) rotate([0,0,0]) {
    if (n==0) rotate([-90,0,0]) translate([0,0,28]) rcyl(19, 82, 4, 56);
    if (n==1) { rotate([-90,0,0]) rcyl(20.5, 30, 3, 56); translate([14,-14,0]) rotate([0,0,0]) rbox([62,34,44], 9, 20); translate([26,-14,0]) rotate([0,90,0]) translate([0,0,-4]) rcyl(15, 26, 3, 40); }
    if (n==2) translate([44,-14,0]) rotate([0,90,0]) { cylinder(r=6, h=96, $fn=32); for (i=[0:21]) translate([0,0,8+i*4]) rotate_extrude($fn=32) polygon([[5,0],[7.4,1.4],[7.4,2],[5,3.4]]); }
    if (n==3) translate([-4,12,24]) { rbox([26,20,14], 3, 14); translate([-14,0,0]) rbox([14,15,10], 2, 12); }
}

// ---------------------------------------------------------------- console et accoudoir
module fente(l, w, h, r) linear_extrude(h) rrect(l, w, r, $fn=48);
module hab_console() difference() {
    hf_console_ext(); hf_console_int();
    translate([XL,0,ZC-20]) fente(136,102,60,20);
    translate([XF+84,YFR,ZC-20]) fente(212,50,60,20);
    for (s=[-1,1]) translate([446,s*40,ZC-40]) cylinder(r=36, h=200, $fn=72);
    translate([XF+118,42,ZC-20]) fente(58,34,60,8);
    translate([540,0,-20]) cube([200,300,60], center=true);
}
module hab_jonc(l, w, r, e=5) difference() { union() { linear_extrude(2.2) offset(r=e, $fn=48) rrect(l, w, r, $fn=48); translate([0,0,-7]) linear_extrude(7.5) offset(r=-0.4) rrect(l, w, r, $fn=48); } translate([0,0,-8]) linear_extrude(12) offset(r=-2.2) rrect(l, w, r, $fn=48); }
module hab_console_joncs() { translate([XL,0,ZC]) hab_jonc(136,102,20); translate([XF+84,YFR,ZC]) hab_jonc(212,50,20,3.5); }
module hab_gobelets() for (s=[-1,1]) translate([446,s*40,ZC]) rotate_extrude($fn=72) polygon([[0,-62],[30,-62],[33.5,-58],[35.6,1],[37.5,3.6],[34.5,3.6],[33.2,1],[31,-55.5],[28.5,-59.6],[0,-59.6]]);
module hab_acc_pied() { translate([-190,0,266]) rbox([62,96,84], 10, 20); }
module hab_acc(n) { if (n==0) hf_accoudoir(); if (n==1) hf_accoudoir_ame(); if (n==2) hf_accoudoir_fil(); }

// ---------------------------------------------------------------- levier de vitesses, frein de stationnement
module hab_levier(n) translate([XL,0,ZC]) {
    if (n==0) hf_soufflet_levier();
    if (n==1) { translate([10,0,-60]) cylinder(r=6, h=196, $fn=32); translate([10,0,-66]) sphere(11, $fn=40); translate([10,0,88]) rotate_extrude($fn=48) polygon([[6,0],[13,0],[14.6,2],[14.6,8],[13,11],[6,11]]); }
    if (n==2) translate([10,0,100]) hf_pommeau();
    if (n==3) translate([6.1,0,167.4]) rotate([0,-3.4,0]) { cylinder(r=12.5, h=1.7, $fn=56); }
    if (n==4) translate([6.1,0,169.0]) rotate([0,-3.4,0]) grille_vitesses();
}
// sélecteur de marche rotatif (électrique, hybride) : platine dans l'ouverture du levier, molette crantée, repères P R N D
module hab_selecteur(n) translate([XL,0,ZC]) {
    if (n==0) difference() { translate([0,0,-5]) linear_extrude(6.6) rrect(131, 97, 17.5, $fn=56); translate([14,0,-6]) cylinder(r=33.2, h=9, $fn=96); }
    if (n==1) translate([14,0,-4]) rotate_extrude($fn=120) polygon([[0,0],[32,0],[32,6.4],[30.6,8],[30.6,22],[28.6,24.2],[25.4,24.2],[25.4,22.6],[0,22.6]]);
    if (n==2) translate([14,0,5.6]) difference() { cylinder(r=31.9, h=14, $fn=120); translate([0,0,-1]) cylinder(r=30.2, h=16, $fn=96); for (i=[0:47]) rotate(i*7.5) translate([32.3,0,-1]) cylinder(r=.9, h=16, $fn=10); }
    if (n==3) translate([-40,0,1.4]) linear_extrude(.6) for (i=[0:3]) translate([0, 27-i*18]) rotate(-90) text(["P","R","N","D"][i], size=8.5, halign="center", valign="center", font="Liberation Sans:style=Bold");
}
module grille_vitesses() linear_extrude(0.5) { for (y=[-6,0,6]) translate([-5.5,y-.5]) square([11,1]); translate([-.5,-6.5]) square([1,13]); }
module hab_frein(n) translate([XF,YFR,ZC-32]) {
    if (n==0) hf_frein_poignee();
    if (n==1) hf_frein_bouton();
    if (n==2) translate([84,0,34.2]) hf_soufflet_frein();
    if (n==3) { for (s=[-1,1]) translate([0,s*11,0]) rotate([90,0,0]) translate([0,0,-1]) linear_extrude(2) difference() { offset(r=5,$fn=24) offset(delta=-5) polygon([[-18,-70],[84,-70],[84,-52],[44,-30],[34,18],[12,24],[-10,16],[-16,-30]]); circle(5,$fn=28); translate([20,-34]) circle(9,$fn=28); }
        rotate([90,0,0]) translate([0,0,-13]) cylinder(r=5, h=26, $fn=28); translate([30,0,-71]) rbox_v([116,46,2.5],8);
        rotate([90,0,0]) translate([0,0,-3]) linear_extrude(5) difference() { arc2d(24, 36, 40, 150, 40); for (i=[0:12]) rotate(48+i*8) translate([37,0]) rotate(45) square(3.4, center=true); } }
    if (n==4) translate([8,0,6]) rotate([0,-30,0]) translate([0,0,-2]) hull() { cylinder(r=9,h=8,$fn=32); translate([48,0,0]) cylinder(r=7,h=8,$fn=32); }
}
module hab_epb(n) translate([XF+118,42,ZC]) {        // commande électrique : palette et voyant
    if (n==0) { translate([0,0,-12]) rbox([57,33,28],3,14); translate([0,0,1.5]) rbox([66,42,4],1.9,16); }
    if (n==1) translate([0,0,5]) rotate([0,-9,0]) rbox([44,22,7],3,18);
    if (n==2) translate([-3,0,8.1]) rotate([0,-9,0]) linear_extrude(0.7) { difference() { circle(6.2,$fn=48); circle(5.2,$fn=48); } translate([0,0]) square([5.4,1.2],center=true); for (s=[-1,1]) arc2d(7.6,8.7,s>0?-45:135,s>0?45:225,16); }
}

// ---------------------------------------------------------------- tapis
module hab_tapis(n) translate([520,YS,0]) { if (n==0) hf_tapis(); if (n==1) hf_tapis_ganse(); if (n==2) hf_talonnette(); if (n==3) for (y=[-120,120]) translate([-188,y,5.2]) rotate_extrude($fn=48) polygon([[5,0],[13,0],[13,1.4],[10.5,3],[6.4,3],[5,1.6]]); }

// ---------------------------------------------------------------- pare-soleil, rétroviseur
XP = 452; ZP = 1273.4;
module hab_soleil(n) translate([XP-12,YS-20,ZP]) rotate([0,2,0]) {
    // x local = largeur (vers la gauche), y = hauteur vers l'arrière du véhicule
    if (n<3) translate([-84,0,-1]) multmatrix([[0,-1,0,0],[1,0,0,0],[0,0,-1,0],[0,0,0,1]]) {
        if (n==0) hf_soleil(); if (n==1) translate([-20,6,5.6]) linear_extrude(1.2) rrect(118,74,6,$fn=32); if (n==2) translate([-20,6,5.4]) linear_extrude(2.4) difference() { rrect(124,80,8,$fn=32); rrect(117,73,6,$fn=32); } }
    if (n==3) { translate([-14,-150,0]) rotate([-90,0,0]) cylinder(r=4.2, h=372, $fn=28); translate([-14,222,0]) sphere(4.2,$fn=28); translate([-14,222,0]) cylinder(r=4.2,h=14,$fn=28); }
    if (n==4) { translate([-14,222,14]) rbox([44,34,8],4,18); translate([-14,-188,14]) rbox([26,20,8],3,16); translate([-14,-188,0]) difference() { rotate([90,0,0]) translate([0,0,-7]) cylinder(r=8,h=14,$fn=32); rotate([90,0,0]) cylinder(r=4.6,h=40,center=true,$fn=28); translate([-20,-20,-20]) cube([40,40,16]); } translate([-14,-188,9.5]) cube([9,12,7],center=true); }
}
XR = 436; ZR = 1186;
module hab_retro(n) translate([XR,0,ZR]) {
    if (n<2) rotate([0,8,0]) multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) { if (n==0) hf_retro_coque(); if (n==1) mirror([0,0,1]) hf_retro_glace(); }
    if (n==2) { translate([32,0,0]) sphere(10,$fn=40); between([34,0,2],[74,0,58]) { cylinder(r1=6.2,r2=8,h=vlen([40,0,56]),$fn=32); } translate([70,0,54]) sphere(10.5,$fn=40);
        translate([79,0,63]) rotate([0,52,0]) rbox_v([44,34,7],11); }
    if (n==3) translate([2.2,0,-32.5]) rotate([0,98,0]) rcyl(4,3,1,24);
}

// ---------------------------------------------------------------- boîte à gants et aérateur
YG = -375;
module hab_gants_bac() translate([640,YG,500]) difference() {
    rotate([90,0,0]) translate([0,0,-168]) linear_extrude(336) offset(r=16,$fn=32) offset(delta=-16) polygon([[2.6,-70],[150,-58],[196,40],[176,72],[2.6,72]]);
    rotate([90,0,0]) translate([0,0,-165.6]) linear_extrude(331.2) offset(r=13.6,$fn=32) offset(delta=-13.6) polygon([[-30,-67.6],[148.4,-55.6],[193.2,40],[174.4,69.6],[-30,69.6]]);
}
module gants_axe() translate([640,YG,500]) rotate([0,0,0]) multmatrix([[0,0,-1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();
module hab_gants(n) gants_axe() gants(n);
module gants(n) {
    if (n==0) hf_gants_porte();
    if (n==1) { translate([0,50,22]) difference() { rbox([112,26,14],6,20); translate([0,-5,6]) rbox([98,20,14],5,18); } }
    if (n==2) translate([0,55,26.5]) rbox([94,11,5],2.4,16);
    if (n==3) for (s=[-1,1]) translate([s*140,-78,-6]) rotate([0,90,0]) translate([0,0,-15]) rcyl(6,30,1.5,28);
}
module hab_aer(n) translate([668,0,716]) for (s=[-1,1]) translate([0,s*82,0]) rotate([0,-90,0]) rotate([0,0,90]) aer(n);
module aer(n) {    // x local = largeur, y = hauteur, z vers l'occupant
    if (n==0) { difference() { translate([0,0,-52]) linear_extrude(70) rrect(134,72,15,$fn=40); translate([0,0,-60]) linear_extrude(90) rrect(129,67,13,$fn=40); } }
    if (n==1) difference() { hull() { translate([0,0,16]) linear_extrude(2) rrect(146,84,20,$fn=48); translate([0,0,21]) linear_extrude(1) rrect(141,79,18,$fn=48); } translate([0,0,10]) linear_extrude(20) rrect(129,67,13,$fn=48); }
    if (n==3) for (i=[-2:2]) translate([0,i*12.4,6]) rotate([-14,0,0]) rotate([0,90,0]) translate([0,0,-64.4]) linear_extrude(128.8) scale([1,.17]) circle(9.5,$fn=40);
    if (n==4) for (i=[-5:5]) translate([i*11.2,0,-22]) rotate([90,0,0]) rotate([0,0,90]) translate([0,0,-33]) linear_extrude(66) scale([1,.14]) circle(10,$fn=28);
    if (n==5) translate([0,0,8]) { rbox([15,17,24],3,16); for (i=[-2:2]) translate([i*2.6,0,12]) rotate([90,0,0]) translate([0,0,-6]) cylinder(r=.8,h=12,$fn=12); }
}

// ---------------------------------------------------------------- secondes pièces tournées face au lecteur (vue éclatée seulement)
module pose(c, az=72) translate(c) rotate([0,0,az+90]) rotate([90,0,0]) children();     // plan xy local dressé, z local vers l'azimut az
module hab_f_soleil(n) pose([60,YS,1330]) { if (n==0) hf_soleil(); if (n==1) translate([-20,6,5.6]) linear_extrude(1.2) rrect(118,74,6,$fn=32); if (n==2) translate([-20,6,5.4]) linear_extrude(2.4) difference() { rrect(124,80,8,$fn=32); rrect(117,73,6,$fn=32); }
    if (n==3) { translate([-150,69,0]) rotate([0,90,0]) cylinder(r=4.2,h=372,$fn=28); translate([222,69,0]) sphere(4.2,$fn=28); translate([222,69,0]) rotate([90,0,0]) translate([0,0,-24]) cylinder(r=4.2,h=24,$fn=28); } }
module hab_f_retro(n) pose([-330,YS,1330]) mirror([0,0,1]) { if (n==0) hf_retro_coque(); if (n==1) hf_retro_glace(); if (n==2) { translate([0,0,32]) sphere(10,$fn=40); between([0,2,34],[0,46,66]) cylinder(r1=6.2,r2=8,h=54.4,$fn=32); translate([0,46,66]) sphere(10.5,$fn=40); } if (n==3) translate([0,-32.5,-5]) rcyl(4,6,1,24); }
module hab_f_gants(n) pose([100,YS,1085]) gants(n);
module hab_f_aer(n) pose([-250,YS,1085]) aer(n);

// ---------------------------------------------------------------- contexte translucide
module bande(P, e) for (i=[0:len(P)-2]) hull() { translate(P[i]) circle(e/2,$fn=12); translate(P[i+1]) circle(e/2,$fn=12); }
function arcq(a,b,c,n=10) = [for (i=[0:n]) let(t=i/n) (1-t)*(1-t)*a + 2*t*(1-t)*b + t*t*c];
module hab_plancher() translate([-330,0,0]) rotate([90,0,90]) linear_extrude(1230) bande(concat([[-690,60]], arcq([-690,30],[-690,-2],[-650,-2]), arcq([650,-2],[690,-2],[690,30]), [[690,60]]), 3.8);
module hab_planche() difference() {
    rotate([90,0,0]) translate([0,0,-690]) linear_extrude(1380) bande(concat([[890,800]], arcq([760,812],[640,806],[642,740]), arcq([642,700],[646,665],[676,652]), [[800,640]]), 4);
    for (s=[-1,1]) translate([660,s*82,716]) cube([90,138,90],center=true);
}
module hab_structure() {
    for (s=[-1,1]) pipe(concat([[890,s*690,10],[890,s*690,740]], [for (p=arcq([886,s*690,770],[800,s*680,960],[470,s*570,1296],14)) p]), 11, 16);
    translate([800,0,628]) rotate([90,0,0]) cylinder(r=20,h=1380,center=true,$fn=32);
    for (s=[-1,1]) translate([845,s*690,634]) rotate([0,90,0]) cylinder(r=11,h=96,center=true,$fn=20);
    for (y=[YG-150,YG+150]) translate([800,y,601.5]) rbox([12,16,60],3,10);
}
module hab_pavillon() translate([0,570,0]) rotate([90,0,0]) linear_extrude(1140) bande(arcq([250,1302],[400,1306],[486,1284]), 4);
module hab_parebrise() translate([0,0,0]) rotate([90,0,0]) translate([0,0,-600]) linear_extrude(1200) bande(arcq([486,1284],[660,1170],[884,812],16), 4);
