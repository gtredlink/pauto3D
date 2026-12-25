// Thème FREINAGE AVANT — disque ventilé Ø300 × 28, étrier flottant 1 piston Ø54, support d'étrier et colonnettes,
// plaquettes et ressorts, témoin d'usure, flexible, capteur et couronne ABS, déflecteur ; pivot et moyeu en contexte.
// Repère véhicule centré sur le disque : X vers l'avant, Y vers la roue (extérieur), Z vers le haut.
//   Axe de roue = Y, plan médian du disque à Y = 0. Étrier à l'avant du disque (+X), piston côté intérieur (-Y).
// Architecture : le support est vissé sur le pivot ; ses deux douilles borgnes reçoivent les colonnettes par l'intérieur ;
// l'étrier est vissé sur les colonnettes et coulisse avec elles ; les plaquettes glissent dans le support.
// Fonderies, disque et tôle : outils/freinage_formes.py (mêmes cotes). Pièces tournées, fils et tôles pliées : ici.
include <common.scad>
include <freinage_avant_formes.scad>

FA_PX = 122;  FA_PR = 27;          // axe et rayon du piston
FA_GX = 138;  FA_GZ = 84;          // colonnettes
FA_LX = 78;   FA_LZ = 62;          // vis de fixation du support
FA_DOS = 31.4;                     // dos des plaquettes, cale comprise
FA_PCD_R = 54;                     // 5 × 108
FA_SCREW_A = [126, 270];           // vis de disque, entre deux trous de roue
FA_IN_X = 128; FA_IN_Z = -10; FA_IN_Y = -92.6;   // portée du raccord banjo
FA_PU_X = 108; FA_PU_Y = -76;      // axe de la vis de purge (verticale)
FA_ABS_A = 235; FA_ABS_Y = -81;    // capteur ABS

// ---------- utilitaires
module fa_axe(x=0, z=0) translate([x,0,z]) rotate([-90,0,0]) children();   // z local = Y véhicule
module fa_tour(P, fn=72) rotate_extrude($fn=fn) polygon(P);
module fa_deux() { children(); mirror([0,0,1]) children(); }
function fa_unit(v) = v / norm(v);
function fa_cr(p0, p1, p2, p3, t) = 0.5 * ((2*p1) + (p2-p0)*t + (2*p0-5*p1+4*p2-p3)*t*t + (3*p1-p0-3*p2+p3)*t*t*t);
function fa_spline(P, seg=8) = let(n=len(P), Q=concat([2*P[0]-P[1]], P, [2*P[n-1]-P[n-2]]))
    concat([for (i=[0:n-2], j=[0:seg-1]) fa_cr(Q[i], Q[i+1], Q[i+2], Q[i+3], j/seg)], [P[n-1]]);
function _fa_tan(P) = [for (i=[0:len(P)-1]) fa_unit(P[min(i+1, len(P)-1)] - P[max(i-1, 0)])];
function _fa_tr(T, i, n) = i >= len(T) ? [] : let(m = fa_unit(n - (n*T[i])*T[i])) concat([m], _fa_tr(T, i+1, m));
module fa_tube(P, r, sides=16) {   // tube plein le long d'une courbe
    T = _fa_tan(P); n0 = fa_unit(cross(T[0], abs(T[0][2]) < 0.9 ? [0,0,1] : [1,0,0])); N = _fa_tr(T, 0, n0); L = len(P);
    pts = [for (i=[0:L-1]) let(b = cross(N[i], T[i])) for (j=[0:sides-1]) let(a=360*j/sides) P[i] + r*cos(a)*N[i] + r*sin(a)*b];
    polyhedron(points=pts, faces=concat([for (i=[0:L-2], j=[0:sides-1]) [i*sides+j, i*sides+(j+1)%sides, (i+1)*sides+(j+1)%sides, (i+1)*sides+j]],
        [[for (j=[sides-1:-1:0]) j]], [[for (j=[0:sides-1]) (L-1)*sides+j]]), convexity=6);
}
module fa_six(s, h, c=0.8) intersection() {   // tête six pans aux angles abattus (dessus à z = h)
    hex(s, h); fa_tour([[0,0],[s*0.62,0],[s*0.62,h-c*1.6],[s*0.475,h],[0,h]], 36);
}
module fa_ruban2d(P, e=0.5) for (i=[0:len(P)-2]) hull() { translate(P[i]) circle(e/2, $fn=8); translate(P[i+1]) circle(e/2, $fn=8); }

// ======================================================= DISQUE
module fa_disque() { fa_m_disque(); fa_axe() fa_disque_voile(); }
module fa_disque_voile() translate([0,0,29]) difference() {     // face d'appui du bol : centrage, 5 trous de roue, 2 vis
    fa_tour([[34,0],[71,0],[74.6,0.2],[75.6,1.2],[75.9,3.5],[75,5.8],[72.5,7],[34,7],[33,6],[33,1]], 144);
    for (k=[0:4]) at_polar(FA_PCD_R, 90+k*72, -1) { cylinder(r=7.2, h=9, $fn=40); translate([0,0,7.2]) cylinder(r1=7.2, r2=8.3, h=1, $fn=40); }
    for (a=FA_SCREW_A) at_polar(FA_PCD_R, a, -1) { cylinder(r=3.3, h=9, $fn=28); translate([0,0,4.4]) cylinder(r1=3.3, r2=7, h=3.7, $fn=36); }
}
module fa_disque_pistes() fa_m_pistes();
module fa_vis_disque() fa_axe() for (a=FA_SCREW_A) at_polar(FA_PCD_R, a, 0) difference() {
    fa_tour([[0,20],[2.5,20],[3,20.8],[3,32.3],[6.4,35.7],[6.4,36],[0,36]], 36);
    translate([0,0,33.4]) linear_extrude(height=3) union() { circle(2, $fn=24); for (k=[0:5]) rotate(k*60) translate([2,0]) circle(0.72, $fn=12); }
}

// ======================================================= PLAQUETTES (s = 1 : extérieure, s = -1 : intérieure)
module fa_plaquettes_garniture(s=1) mirror([0,s<0?1:0,0]) fa_m_garniture();
module fa_plaquettes_support(s=1) mirror([0,s<0?1:0,0]) fa_m_plaque();
// cale antibruit : tôle de 0,7 mm agrafée au dos, quatre pattes repliées sur les chants
module fa_plaquettes_cale(s=1) mirror([0,s<0?1:0,0]) {
    fa_axe() translate([0,0,30.65]) linear_extrude(height=0.7) difference() {
        offset(r=4, $fn=32) offset(delta=-4) polygon(concat([for (a=[-21:3:21]) 146*[cos(a), sin(a)]], [[106,53],[102.5,30],[101.5,0],[102.5,-30],[106,-53]]));
        for (q=[-1,1]) translate([124, q*26]) circle(5.2, $fn=32);
        for (q=[-1,1]) translate([113, q*8]) offset(r=1.5, $fn=16) square([1, 9], center=true);
    }
    for (q=[-1,1]) { translate([99.55, 28.8, q*17]) cube([0.7, 5.1, 9], center=true); translate([101, 31, q*17]) cube([3.6, 0.7, 9], center=true); }
    for (a=[-11,11]) rotate([0,-a,0]) { translate([149.45, 28.8, 0]) cube([0.7, 5.1, 9], center=true); translate([147, 31, 0]) cube([5.6, 0.7, 9], center=true); }
}

// ======================================================= TÉMOIN D'USURE (clipsé sous la plaquette intérieure)
module fa_temoin_corps() {
    translate([95.2, -28, -34]) { rbox([8, 9, 9], 1.6, 16); translate([-1,-4,0]) rotate([90,0,0]) cylinder(r=2.6, h=5, $fn=24); for (q=[-1,1]) translate([3.5, 3.6*q-0, 0]) rbox([5.4, 1, 6], 0.45); }
    translate([66, -112, -112]) rotate([0,38,0]) { rbox([22, 11, 13], 2, 16); translate([10,0,0]) rbox([14, 8, 9.5], 1.5, 16); translate([-3,0,7]) rbox([12, 5, 2.4], 0.8); for (k=[0:2]) translate([-9-1.8*k,0,0]) rotate([0,90,0]) cylinder(r=3.4-0.3*k, h=1.1, center=true, $fn=24); }
}
module fa_temoin_fil() fa_tube(fa_spline([[94.2,-34,-34],[94.5,-41,-36],[96,-54,-46],[95,-74,-58],[84,-94,-76],[63,-107,-89],[50,-111.5,-94],[52,-112,-101],[58,-112,-106]], 7), 1.3, 12);

// ======================================================= ÉTRIER, PISTON, JOINTS
module fa_etrier() fa_m_etrier();
module fa_piston() fa_axe(FA_PX) fa_tour([[0,-73],[24.6,-73],[25,-74],[26.2,-74],[27,-72.8],[27,-36.4],[25.7,-36],[25.7,-34.2],[27,-33.8],[27,-32],[26.4,-31.4],
    [22.4,-31.4],[21.8,-32],[21.4,-35],[21,-62],[19,-65.5],[15,-67],[0,-67]], 120);
module fa_joint_carre() fa_axe(FA_PX) fa_tour([[27.05,-49.8],[30.2,-49.8],[30.3,-49.6],[30.3,-46.4],[30.2,-46.2],[27.05,-46.2]], 96);
module fa_soufflet_piston() fa_axe(FA_PX) fa_tour([[32.2,-41.8],[32.2,-37.4],[31.2,-34.4],[30.2,-37],[29.2,-33.6],[28.2,-36.4],[27.4,-33.9],[25.8,-34.2],[25.8,-35.9],[27.2,-35.3],[27.6,-37.6],[28.4,-38.2],[29.3,-35.6],[30.1,-38.8],[30.7,-38.8],[30.9,-41.8]], 96);

// ======================================================= VIS DE PURGE (verticale, en haut de l'étrier)
module fa_vis_purge() translate([FA_PU_X, FA_PU_Y, 0]) difference() {
    union() {
        fa_tour([[0,27],[1.2,27],[3.4,30.5],[3.4,42.5],[2.9,43],[2.9,43.6],[0,43.6]], 32);
        translate([0,0,43.4]) fa_six(8, 6, 0.6);
        fa_tour([[0,49],[2.6,49],[2.6,51],[3.4,53],[3.4,54],[2.4,57.6],[0,57.6]], 32);
    }
    translate([0,0,40]) cylinder(r=1.2, h=20, $fn=20);
}
module fa_vis_purge_capuchon() translate([FA_PU_X, FA_PU_Y, 0]) {
    fa_tour([[3.5,51.6],[4.9,51.6],[5.1,52.4],[4.6,53.4],[4.6,59],[3.6,61],[1.6,61.8],[0,61.9],[0,58],[3.5,57]], 36);
    difference() { translate([-6.5,0,54.4]) rcyl(5, 1.4, 0.6, 32); translate([0,0,50]) cylinder(r=4.5, h=8, $fn=36); translate([-9,0,50]) cylinder(r=1.4, h=8, $fn=20); }
}

// ======================================================= SUPPORT D'ÉTRIER ET SES VIS
module fa_support_etrier() fa_m_support();
module fa_support_vis() fa_deux() fa_axe(FA_LX, FA_LZ) {
    fa_tour([[0,-73.4],[11.6,-73.4],[12,-72.9],[12,-72.1],[5.8,-72.1],[5.8,-46],[5,-44.8],[0,-44.8]], 48);
    translate([0,0,-73.3]) mirror([0,0,1]) fa_six(17, 8.4);
}

// ======================================================= GUIDAGE : colonnettes, vis à embase, soufflets
module fa_colonnettes() fa_deux() fa_axe(FA_GX, FA_GZ) {
    translate([0,0,-61.9]) fa_six(15, 4.4, 0.5);
    fa_tour([[0,-57.6],[7,-57.6],[7,-56.6],[4.7,-56.2],[4.7,-54.4],[5.5,-54],[5.5,-16],[5,-15],[5,-6],[4.4,-5],[0,-5]], 40);
}
module fa_guidage_vis() fa_deux() fa_axe(FA_GX, FA_GZ) {
    fa_tour([[0,-73.6],[8.6,-73.6],[9,-73.2],[9,-72.1],[4.2,-72.1],[4.2,-62],[0,-62]], 40);
    translate([0,0,-73.5]) mirror([0,0,1]) fa_six(13, 6.4);
}
module fa_guidage_soufflets() fa_deux() fa_axe(FA_GX, FA_GZ) fa_tour(concat([[5.6,-42.1],[5.6,-44],[7,-45.5],[7,-53],[4.8,-54.5],[4.8,-56.1]],
    [[7.6,-56.4]], [for (i=[0:4], q=[0:5]) let(a=180*q/6) [7.7+0.25*i+1.7*sin(a), -55.6+2.1*i+2.1*q/6]], [[9.6,-45],[9.6,-42.1]]), 40);

// ======================================================= ACCESSOIRES : 4 agrafes de glissière, 2 ressorts de rappel
module fa_agrafes() for (s=[1,-1]) mirror([0,s<0?1:0,0]) fa_deux() {
    a = s > 0 ? 22 : 22; b = s > 0 ? 34.6 : 36;
    fa_axe() mirror([0,1,0]) {
        translate([0,0,a]) linear_extrude(height=b-a) fa_ruban2d([[137.5,63.55],[131,63.55],[130.6,64],[130.6,74.4],[130.2,74.8],[117.8,74.8],[117.4,74.4],[117.4,64],[117,63.55],[107.5,63.55]]);
        translate([0,0,b-3]) linear_extrude(height=3) fa_ruban2d([[137.5,63.55],[140.5,63.2],[141.8,62.2]]);            // languettes
        translate([0,0,a]) linear_extrude(height=6) fa_ruban2d([[107.5,63.55],[105,63.3],[103.4,62.4]]);
    }
}
module fa_ressorts_rappel() fa_deux() fa_tube(fa_spline([[134.5,-27.8,57],[141,-27.8,57],[150,-26.5,57],[156.2,-19,57],[156.6,-7,57],[159.5,0,57],[156.6,7,57],[156.2,19,57],[150,26.5,57],[141,27.8,57],[134.5,27.8,57]], 6), 0.8, 14);

// ======================================================= FLEXIBLE (banjo au dos du cylindre, embout femelle côté caisse)
FA_YE = FA_IN_Y - 1.5 - 5;      // plan médian de l'œil
FA_HP = fa_spline([[129.5,FA_YE,6],[130.3,FA_YE-0.3,24],[131,FA_YE-1,52],[127,FA_YE-5,92],[108,FA_YE-14,128],[78,FA_YE-23,146],[48,FA_YE-27,150],[34,FA_YE-27.4,150]], 9);
echo(longueur_flexible = [for (i=0, s=0; i<len(FA_HP); s=s+(i+1<len(FA_HP) ? norm(FA_HP[i+1]-FA_HP[i]) : 0), i=i+1) s][len(FA_HP)-1]);
module fa_flexible_gaine() fa_tube(FA_HP, 5.1, 24);
module fa_flexible_raccords() {
    translate([FA_IN_X, 0, FA_IN_Z]) difference() {
        union() {
            rotate([-90,0,0]) translate([0,0,FA_YE-5]) rcyl(9.5, 10, 1.2, 48);
            translate([0,FA_YE,0]) rotate([0,4,0]) fa_tour([[0,0],[4.6,0],[4.6,12],[6.6,14],[6.9,14.6],[6.9,17],[6.3,18],[6.3,20],[6.9,21],[6.9,24],[6.3,25],[6.3,27],[6.9,28],[6.9,31],[6.3,32],[6.3,34],[6.8,35],[6.8,38.5],[6.2,39.4],[0,39.4]], 40);
        }
        translate([0,FA_YE-8,0]) rotate([-90,0,0]) cylinder(r=5.2, h=16, $fn=36);
    }
    translate([44, FA_YE-27.2, 150]) rotate([0,-90,0]) {
        fa_tour([[0,0],[6.2,0],[6.9,0.8],[6.9,4],[6.3,5],[6.3,7],[6.9,8],[6.9,11],[6.3,12],[6.3,14],[6.9,15],[6.9,19],[6,20],[0,20]], 40);
        translate([0,0,19.5]) fa_six(16, 8, 0.8);
        difference() { fa_tour([[0,27],[7,27],[7,29],[5.8,29.6],[5.8,31.6],[7,32.2],[7,37],[6.2,38],[0,38]], 40); translate([0,0,30]) cylinder(r=4.4, h=10, $fn=30); }
    }
}
module fa_flexible_vis() translate([FA_IN_X, 0, FA_IN_Z]) rotate([-90,0,0]) {   // vis banjo creuse, tête côté intérieur
    fa_tour([[0,FA_YE-7.8],[8.7,FA_YE-7.8],[9,FA_YE-7.4],[9,FA_YE-6.6],[4.9,FA_YE-6.6],[4.9,FA_IN_Y+15],[4,FA_IN_Y+16.5],[0,FA_IN_Y+16.5]], 40);
    translate([0,0,FA_YE-7.7]) mirror([0,0,1]) fa_six(14, 6);
}
module fa_flexible_rondelles() for (y=[FA_IN_Y-1.5, FA_YE-6.5]) translate([FA_IN_X, y, FA_IN_Z]) rotate([-90,0,0])
    fa_tour([[5.1,0.1],[7.7,0.1],[7.9,0.3],[7.9,1.2],[7.7,1.4],[5.1,1.4]], 48);

// ======================================================= COURONNE ET CAPTEUR ABS (entrefer 1 mm)
module fa_abs_repere() fa_axe() rotate([0,0,FA_ABS_A]) translate([0,0,FA_ABS_Y]) rotate([0,90,0]) children();   // z local = rayon
module fa_couronne_abs() fa_axe() translate([0,0,FA_ABS_Y-5]) {
    linear_extrude(height=10) difference() {
        circle(42, $fn=192); circle(30.05, $fn=96);
        for (k=[0:47]) rotate(k*7.5) polygon([[38.4,-1.1],[43,-1.5],[43,1.5],[38.4,1.1]]);
    }
    translate([0,0,9.9]) fa_tour([[30.05,0],[34.5,0],[34.5,1.6],[33.9,2.2],[30.05,2.2]], 96);
}
module fa_capteur_abs() fa_abs_repere() {
    fa_tour([[0,43],[5.6,43],[6.4,43.8],[6.4,50],[7,50.6],[7,57],[6.2,57.4],[6.2,60],[7,60.4],[7,71.6],[0,71.6]], 48);
    translate([0,0,71.55]) linear_extrude(height=4) difference() { hull() { circle(9.5, $fn=48); translate([0,-15]) circle(7, $fn=40); } translate([0,-15]) circle(3.2, $fn=28); }
    fa_tour([[0,75.5],[8.6,75.5],[8.6,77],[7.4,78.4],[7.4,86],[6.4,88],[0,88]], 48);
    translate([0,0,82]) rotate([0,0,90]) for (a=[0:45:315]) rotate(a) translate([7.2,0,0]) rbox([1.4,1.6,7], 0.6);
    translate([0,0,87.5]) fa_tour([[0,0],[4.8,0],[4.8,1.6],[4,2.2],[4.4,3.6],[3.6,4.4],[4,5.8],[3.2,6.6],[3.4,8],[0,8]], 32);   // passe-fil
}
module fa_capteur_abs_joint() fa_abs_repere() translate([0,0,58.7]) rotate_extrude($fn=64) translate([6.35,0]) circle(0.85, $fn=16);
FA_AD = [cos(FA_ABS_A), 0, -sin(FA_ABS_A)];
module fa_capteur_abs_cable() {
    fa_tube(fa_spline([92*FA_AD+[0,FA_ABS_Y,0], 106*FA_AD+[0,FA_ABS_Y-1,0], 124*FA_AD+[-4,FA_ABS_Y-6,-2], [-96,FA_ABS_Y-13,104], [-122,FA_ABS_Y-16,98], [-140,FA_ABS_Y-17,76], [-144,FA_ABS_Y-17,54]], 8), 2.2, 16);
    translate([-144.3,FA_ABS_Y-17,52]) mirror([0,0,1]) { rbox_v([12,10,18], 2.5); translate([0,0,14]) rbox_v([15,12,14], 3); translate([0,6.6,12]) rbox([6,2,16], 0.8); }
}
module fa_capteur_abs_vis() fa_abs_repere() translate([0,-15,0]) {
    fa_tour([[0,58],[2.1,58],[2.5,58.6],[2.5,75.6],[5.6,75.6],[5.8,76.2],[4.9,79.6],[4,80.4],[0,80.4]], 36);
}

// ======================================================= DÉFLECTEUR (tôle emboutie, 3 vis)
FA_DEF_A = [-90, -200, -300];
module fa_deflecteur() fa_m_tole();
module fa_deflecteur_pied() fa_axe() translate([0,0,-37.45]) linear_extrude(height=1) difference() {
    circle(57, $fn=144); circle(37, $fn=96); for (a=FA_DEF_A) rotate(a) translate([47,0]) circle(3.2, $fn=24);
}
module fa_deflecteur_vis() fa_axe() for (a=FA_DEF_A) at_polar(47, a, -36.4) {
    fa_tour([[0,-11],[2,-11],[2.5,-10.2],[2.5,0],[6.4,0],[6.4,0.8],[5.8,1.2],[0,1.2]], 32); translate([0,0,1.1]) fa_six(8, 3.8, 0.5);
}

// ======================================================= CONTEXTE : PIVOT ET MOYEU
module fa_pivot() fa_m_pivot();
module fa_moyeu() fa_axe() difference() {
    fa_tour([[15,-88],[29,-88],[30,-87],[30,12],[34,18],[44,18.9],[65,18.9],[66,19.9],[66,27.9],[65,28.9],[32.6,28.9],[32.6,40],[31,42],[26,42],[24,30],[15,28]], 120);
    for (k=[0:4]) at_polar(FA_PCD_R, 90+k*72, 10) cylinder(r=6, h=30, $fn=32);
    for (a=FA_SCREW_A) at_polar(FA_PCD_R, a, 10) cylinder(r=3.1, h=30, $fn=20);
}
