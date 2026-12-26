// Thème FREINAGE ARRIÈRE À DISQUE — disque plein Ø272 × 10, étrier flottant 1 piston Ø38 à frein de stationnement électrique,
// motoréducteur à deux axes parallèles, vis et écrou dans le piston, support, colonnettes, plaquettes, flexible, moyeu-roulement,
// capteur de vitesse, tôle de protection ; porte-fusée en contexte ; panneau en coupe, étrier à câble et interrupteur en variantes.
// Repère centré sur le disque : X vers l'avant, Y vers la roue (extérieur), Z vers le haut. Axe de roue = Y, plan médian du disque à Y = 0.
// Fonderies et tôle : outils/freinage_arriere_disque_formes.py (mêmes cotes). Pièces tournées, fils et tôles pliées : ici.
include <common.scad>
include <freinage_arriere_disque_formes.scad>

FD_PX = 110;                       // axe du piston
FD_GX = 126;  FD_GZ = 75;          // colonnettes
FD_LX = 70;   FD_LZ = 52;          // vis du support
FD_ARR = -86;                      // face d'appui du motoréducteur
FD_DM = 110.5;                     // direction de l'axe du moteur autour de l'axe du piston (plan X, Z)
FD_EM = 48;                        // entraxe moteur - vis de poussée
FD_PCD_R = 54;                     // 5 × 108
FD_SCREW_A = [126, 270];           // vis de disque
FD_IY = -60; FD_IZ = 3; FD_IX = 146;   // portée du raccord banjo (axe X)
FD_ABS_A = 125; FD_ABS_Y = -57;    // capteur de vitesse

// ---------- utilitaires
module fd_axe(x=0, z=0) translate([x,0,z]) rotate([-90,0,0]) children();   // z local = Y véhicule
module fd_tour(P, fn=72) rotate_extrude($fn=fn) polygon(P);
module fd_deux() { children(); mirror([0,0,1]) children(); }
function fd_unit(v) = v / norm(v);
function fd_cr(p0, p1, p2, p3, t) = 0.5 * ((2*p1) + (p2-p0)*t + (2*p0-5*p1+4*p2-p3)*t*t + (3*p1-p0-3*p2+p3)*t*t*t);
function fd_spline(P, seg=8) = let(n=len(P), Q=concat([2*P[0]-P[1]], P, [2*P[n-1]-P[n-2]]))
    concat([for (i=[0:n-2], j=[0:seg-1]) fd_cr(Q[i], Q[i+1], Q[i+2], Q[i+3], j/seg)], [P[n-1]]);
function _fd_tan(P) = [for (i=[0:len(P)-1]) fd_unit(P[min(i+1, len(P)-1)] - P[max(i-1, 0)])];
function _fd_tr(T, i, n) = i >= len(T) ? [] : let(m = fd_unit(n - (n*T[i])*T[i])) concat([m], _fd_tr(T, i+1, m));
module fd_tube(P, r, sides=16) {   // tube plein le long d'une courbe
    T = _fd_tan(P); n0 = fd_unit(cross(T[0], abs(T[0][2]) < 0.9 ? [0,0,1] : [1,0,0])); N = _fd_tr(T, 0, n0); L = len(P);
    pts = [for (i=[0:L-1]) let(b = cross(N[i], T[i])) for (j=[0:sides-1]) let(a=360*j/sides) P[i] + r*cos(a)*N[i] + r*sin(a)*b];
    polyhedron(points=pts, faces=concat([for (i=[0:L-2], j=[0:sides-1]) [i*sides+j, i*sides+(j+1)%sides, (i+1)*sides+(j+1)%sides, (i+1)*sides+j]],
        [[for (j=[sides-1:-1:0]) j]], [[for (j=[0:sides-1]) (L-1)*sides+j]]), convexity=6);
}
module fd_six(s, h, c=0.8) intersection() {   // tête six pans aux angles abattus (dessus à z = h)
    hex(s, h); fd_tour([[0,0],[s*0.62,0],[s*0.62,h-c*1.6],[s*0.475,h],[0,h]], 36);
}
module fd_ruban2d(P, e=0.5) for (i=[0:len(P)-2]) hull() { translate(P[i]) circle(e/2, $fn=8); translate(P[i+1]) circle(e/2, $fn=8); }

// ======================================================= DISQUE PLEIN
module fd_disque() fd_axe() {
    fd_tour([[69.5,-4],[70.5,-5],[80,-5],[82,-4.6],[135.2,-4.6],[136,-3.8],[136,3.8],[135.2,4.6],[82,4.6],[80,5],[77.5,5.4],[76,7],[76,29],[75,30],[70.5,30],[69.5,29]], 180);
    translate([0,0,29]) difference() {
        fd_tour([[34,0],[71,0],[74.6,0.2],[75.6,1.2],[75.9,3.5],[75,5.8],[72.5,7],[34,7],[33,6],[33,1]], 144);
        for (k=[0:4]) at_polar(FD_PCD_R, 90+k*72, -1) { cylinder(r=7.2, h=9, $fn=40); translate([0,0,7.2]) cylinder(r1=7.2, r2=8.3, h=1, $fn=40); }
        for (a=FD_SCREW_A) at_polar(FD_PCD_R, a, -1) { cylinder(r=3.3, h=9, $fn=28); translate([0,0,4.4]) cylinder(r1=3.3, r2=7, h=3.7, $fn=36); }
    }
}
module fd_disque_pistes() fd_axe() for (s=[0,1]) mirror([0,0,s])      // surface usinée, fines ondes concentriques
    fd_tour(concat([[84.5,4.4]], [for (i=[0:12]) [84.5+i*50.3/12, 5+0.06*(i%2)]], [[134.8,4.4]]), 144);
module fd_vis_disque() fd_axe() for (a=FD_SCREW_A) at_polar(FD_PCD_R, a, 0) difference() {
    fd_tour([[0,20],[2.5,20],[3,20.8],[3,32.3],[6.4,35.7],[6.4,36],[0,36]], 36);
    translate([0,0,33.4]) linear_extrude(height=3) union() { circle(2, $fn=24); for (k=[0:5]) rotate(k*60) translate([2,0]) circle(0.72, $fn=12); }
}

// ======================================================= PLAQUETTES (s = 1 : extérieure, s = -1 : intérieure)
module fd_garniture(s=1) mirror([0,s<0?1:0,0]) fd_m_garniture();
module fd_plaque(s=1) mirror([0,s<0?1:0,0]) fd_m_plaque();
module fd_cale(s=1) mirror([0,s<0?1:0,0]) {      // cale antibruit collée au dos
    fd_axe() translate([0,0,20.65]) linear_extrude(height=0.7) difference() {
        offset(r=4, $fn=32) offset(delta=-4) polygon(concat([for (a=[-19:3:20]) 131.5*[cos(a), sin(a)]], [[93,43],[90,25],[88.5,0],[90,-25],[93,-43]]));
        for (q=[-1,1]) translate([99, q*20]) offset(r=1.5, $fn=16) square([1, 9], center=true);
    }
    for (q=[-1,1]) translate([86.7, 0, q*12]) { translate([-0.8,18.3,0]) cube([0.7, 6.1, 9], center=true); translate([1.1, 21, 0]) cube([4.5, 0.7, 9], center=true); }
}
module fd_agrafes() for (s=[1,-1]) mirror([0,s<0?1:0,0]) fd_deux() {
    a = 13; b = s > 0 ? 24.8 : 26;
    fd_axe() mirror([0,1,0]) translate([-14,-10,0]) {
        translate([0,0,a]) linear_extrude(height=b-a) fd_ruban2d([[137.5,63.55],[131,63.55],[130.6,64],[130.6,74.4],[130.2,74.8],[117.8,74.8],[117.4,74.4],[117.4,64],[117,63.55],[107.5,63.55]]);
        translate([0,0,b-3]) linear_extrude(height=3) fd_ruban2d([[137.5,63.55],[140.5,63.2],[141.8,62.2]]);
        translate([0,0,a]) linear_extrude(height=6) fd_ruban2d([[107.5,63.55],[105,63.3],[103.4,62.4]]);
    }
}
module fd_ressorts() fd_deux() fd_tube(fd_spline([[121,-18,47.5],[128,-18,47.5],[137,-17,48.5],[143.5,-12,48.5],[144.5,-5,48.5],[147,0,48.5],[144.5,5,48.5],[143.5,12,48.5],[137,17,48.5],[128,18,47.5],[121,18,47.5]], 6), 0.8, 12);

// ======================================================= ÉTRIER, PISTON, VIS DE POUSSÉE, JOINTS
module fd_etrier() fd_m_etrier();
module fd_logement(r, l) intersection() { circle(r, $fn=72); square([l, 3*r], center=true); }        // deux méplats : l'écrou ne tourne pas
module fd_piston_plein() fd_tour([[0,-62],[18.3,-62],[19,-61.2],[19,-27.4],[17.8,-27],[17.8,-25],[19,-24.6],[19,-22],[18.4,-21.4],[14,-21.4],[13.4,-22.6],[0,-22.6]], 96);
module fd_piston() fd_axe(FD_PX) difference() {
    fd_piston_plein();
    translate([0,0,-63]) linear_extrude(height=35) fd_logement(13.4, 21.4);
    translate([0,0,-62.6]) cylinder(r1=14.6, r2=13.2, h=1.6, $fn=72);
}
module fd_vis_poussee_brut() {      // collerette d'appui, filet, cannelures d'entraînement
    fd_tour(concat([[0,-92.5],[4.2,-92.5],[4.6,-92],[4.6,-86],[5.8,-85.5],[5.8,-65.95],[9.6,-65.95],[9.6,-62.4],[4.4,-62.2]], [for (i=[0:26]) [i%2==0 ? 4.4 : 5.5, -61.6+i*1.1]], [[4,-32.4],[0,-32.4]]), 40);
    for (k=[0:7]) rotate(k*45) translate([4.6,0,-89]) cylinder(r=0.9, h=5.6, center=true, $fn=12);
}
module fd_vis_poussee() fd_axe(FD_PX) fd_vis_poussee_brut();
module fd_ecrou_brut() difference() {
    union() { translate([0,0,-52]) linear_extrude(height=19) fd_logement(13, 20.8); translate([0,0,-33.1]) fd_tour([[0,0],[10.3,0],[8,4.6],[0,4.6]], 48); }
    translate([0,0,-53]) cylinder(r=5.6, h=22, $fn=36);
}
module fd_ecrou_poussee() fd_axe(FD_PX) fd_ecrou_brut();
module fd_joint_carre() fd_axe(FD_PX) fd_tour([[19.05,-37.8],[22.1,-37.8],[22.2,-37.6],[22.2,-34.4],[22.1,-34.2],[19.05,-34.2]], 96);
module fd_soufflet_piston() fd_axe(FD_PX) fd_tour([[24.2,-30.8],[24.2,-27],[23.2,-24.4],[22.2,-26.6],[21.2,-23.6],[20.2,-25.8],[19.4,-23.9],[17.9,-25.1],[17.9,-26.8],[19.3,-26],[19.6,-27.4],[20.4,-28],[21.3,-25.6],[22.1,-28.6],[22.7,-28.6],[22.9,-30.8]], 96);

// ======================================================= VIS DE PURGE
module fd_purge_pos() translate([95, -57, -6.5]) children();
module fd_vis_purge() fd_purge_pos() difference() {
    union() {
        fd_tour([[0,27],[1.2,27],[3.4,30.5],[3.4,42.5],[2.9,43],[2.9,43.6],[0,43.6]], 32);
        translate([0,0,43.4]) fd_six(8, 6, 0.6);
        fd_tour([[0,49],[2.6,49],[2.6,51],[3.4,53],[3.4,54],[2.4,57.6],[0,57.6]], 32);
    }
    translate([0,0,40]) cylinder(r=1.2, h=20, $fn=20);
}
module fd_vis_purge_capuchon() fd_purge_pos() fd_tour([[3.5,51.6],[4.9,51.6],[5.1,52.4],[4.6,53.4],[4.6,59],[3.6,61],[1.6,61.8],[0,61.9],[0,58],[3.5,57]], 36);

// ======================================================= MOTORÉDUCTEUR (repère local : axe de la vis = axe z, moteur à l'entraxe FD_EM sur x)
module fd_moteur_pos() fd_axe(FD_PX) rotate([0,0,FD_DM]) children();
module fd_oblong2d(r1, r2) hull() { circle(r1, $fn=72); translate([FD_EM,0]) circle(r2, $fn=64); }
FD_VM_A = [90, -90];      // vis perpendiculaires à la direction du moteur
module fd_moteur_carter() difference() {
    union() {
        translate([0,0,-95]) linear_extrude(height=8.9) { fd_oblong2d(24, 19.5); hull() for (a=FD_VM_A) rotate(a) translate([30,0]) circle(8, $fn=40); }
        translate([0,0,-103]) linear_extrude(height=8.1) offset(delta=-1.6) fd_oblong2d(24, 21);
        translate([0,0,-86.2]) cylinder(r=14.6, h=5.4, $fn=64);                                     // centrage dans l'étrier
        translate([0,0,-104]) fd_tour([[0,-15],[17,-15],[19,-13.5],[20.4,-1],[20.4,1.5],[0,1.5]], 72);     // tour du réducteur
        for (k=[0:11]) rotate(k*30+15) translate([19.6,0,-110]) cube([2.4,1.8,13], center=true);
        translate([FD_EM,0,-104]) fd_tour([[0,-39],[13,-39],[15.4,-37],[16.4,-1],[16.4,1.5],[0,1.5]], 72);      // cloche du moteur
        for (k=[0:5]) rotate(0) translate([FD_EM,0,0]) rotate(k*60+30) translate([15.6,0,-120]) cube([2.2,1.8,30], center=true);
        translate([FD_EM+24,0,-94.5]) rbox([18,21,15], 2, 16);                                      // embase du connecteur
        translate([24,0,-103.8]) linear_extrude(height=1.4) square([16,12], center=true);
    }
    for (a=FD_VM_A) rotate(a) translate([30,0,-120]) cylinder(r=3.2, h=50, $fn=28);
    translate([0,0,-93.6]) cylinder(r=5.9, h=20, $fn=36);                                           // sortie cannelée
    translate([0,0,-84]) rotate_extrude($fn=64) translate([14.9,0]) circle(1.15, $fn=16);           // gorge du joint
    translate([FD_EM+32,0,-94.5]) cube([14,15,9.5], center=true);
}
module fd_moteur() fd_moteur_pos() fd_moteur_carter();
module fd_moteur_joint() fd_moteur_pos() translate([0,0,-84]) rotate_extrude($fn=72) translate([14.6,0]) circle(0.95, $fn=16);
module fd_moteur_vis() fd_moteur_pos() for (a=FD_VM_A) rotate(a) translate([30,0,0]) {
    fd_tour([[0,-101],[4.9,-101],[5.2,-100.5],[5.2,-96.2],[6.6,-96],[6.6,-95.1],[2.5,-95.1],[2.5,-71.5],[1.8,-70.6],[0,-70.6]], 36);
}
FD_CX = FD_EM + 26.5;
module fd_moteur_connecteur() fd_moteur_pos() {      // fiche du faisceau : corps, verrou, passe-fil
    translate([FD_CX+4.5,0,-94.5]) rbox([10,14.4,9], 1, 12);
    translate([FD_CX+15,0,-94.5]) rbox([13.5,20,14.4], 2, 16);
    translate([FD_CX+13,0,-102.2]) rbox([13,8,2.4], 0.8);
    translate([FD_CX+21,0,-94.5]) rotate([0,90,0]) fd_tour([[0,0],[5.6,0],[5.6,2],[4.6,3],[5,4.6],[4,5.6],[4.2,7.4],[0,7.4]], 32);
}
module fd_moteur_cable() let(P0 = [FD_PX,-94.5,0])
    fd_tube(fd_spline([P0+(FD_CX+27)*fd_dirm(), P0+(FD_CX+36)*fd_dirm(), P0+(FD_CX+46)*fd_dirm()+[-6,-8,2], P0+(FD_CX+46)*fd_dirm()+[-24,-22,14], P0+(FD_CX+38)*fd_dirm()+[-44,-30,34]], 8), 3, 14);
function fd_dirm() = [cos(FD_DM), 0, -sin(FD_DM)];   // axe local x en repère de la vue

// ======================================================= SUPPORT, COLONNETTES, VIS
module fd_support_etrier() fd_m_support();
module fd_support_vis() fd_deux() fd_axe(FD_LX, FD_LZ) {
    fd_tour([[0,-60.4],[10.6,-60.4],[11,-59.9],[11,-59.1],[5.8,-59.1],[5.8,-33],[5,-31.8],[0,-31.8]], 48);
    translate([0,0,-60.3]) mirror([0,0,1]) fd_six(16, 8);
}
module fd_colonnettes() fd_deux() fd_axe(FD_GX, FD_GZ) translate([0,0,10]) {
    translate([0,0,-61.9]) fd_six(15, 4.4, 0.5);
    fd_tour([[0,-57.6],[7,-57.6],[7,-56.6],[4.7,-56.2],[4.7,-54.4],[5.5,-54],[5.5,-16],[5,-15],[5,-6],[4.4,-5],[0,-5]], 40);
}
module fd_guidage_vis() fd_deux() fd_axe(FD_GX, FD_GZ) translate([0,0,10]) {
    fd_tour([[0,-73.6],[8.6,-73.6],[9,-73.2],[9,-72.1],[4.2,-72.1],[4.2,-62],[0,-62]], 40);
    translate([0,0,-73.5]) mirror([0,0,1]) fd_six(13, 6.4);
}
module fd_soufflets() fd_deux() fd_axe(FD_GX, FD_GZ) translate([0,0,10]) fd_tour(concat([[5.6,-42.1],[5.6,-44],[7,-45.5],[7,-53],[4.8,-54.5],[4.8,-56.1]],
    [[7.6,-56.4]], [for (i=[0:4], q=[0:5]) let(a=180*q/6) [7.7+0.25*i+1.7*sin(a), -55.6+2.1*i+2.1*q/6]], [[9.6,-45],[9.6,-42.1]]), 40);

// ======================================================= FLEXIBLE (banjo sur le flanc du cylindre, axe X)
FD_XE = FD_IX + 1.5 + 5;
FD_HP = fd_spline([[FD_XE,FD_IY,FD_IZ+16],[FD_XE,FD_IY-0.5,FD_IZ+34],[FD_XE-2,FD_IY-5,FD_IZ+66],[FD_XE-16,FD_IY-14,FD_IZ+104],[FD_XE-44,FD_IY-24,FD_IZ+130],[FD_XE-76,FD_IY-30,FD_IZ+138],[FD_XE-92,FD_IY-31,FD_IZ+138]], 9);
module fd_flexible_gaine() fd_tube(FD_HP, 5.1, 24);
module fd_flexible_raccords() {
    translate([0,FD_IY,FD_IZ]) difference() {
        union() {
            rotate([0,90,0]) translate([0,0,FD_XE-5]) rcyl(9.5, 10, 1.2, 48);
            translate([FD_XE,0,0]) fd_tour([[0,0],[4.6,0],[4.6,12],[6.6,14],[6.9,14.6],[6.9,17],[6.3,18],[6.3,20],[6.9,21],[6.9,24],[6.3,25],[6.3,27],[6.9,28],[6.9,31],[6.2,32.4],[0,32.4]], 40);
        }
        translate([FD_XE-8,0,0]) rotate([0,90,0]) cylinder(r=5.2, h=16, $fn=36);
    }
    translate([FD_XE-82, FD_IY-30.6, FD_IZ+138]) rotate([0,-90,0]) {
        fd_tour([[0,0],[6.2,0],[6.9,0.8],[6.9,4],[6.3,5],[6.3,7],[6.9,8],[6.9,11],[6.3,12],[6.3,14],[6.9,15],[6.9,19],[6,20],[0,20]], 40);
        translate([0,0,19.5]) fd_six(16, 8, 0.8);
        difference() { fd_tour([[0,27],[7,27],[7,29],[5.8,29.6],[5.8,31.6],[7,32.2],[7,37],[6.2,38],[0,38]], 40); translate([0,0,30]) cylinder(r=4.4, h=10, $fn=30); }
    }
}
module fd_flexible_vis() translate([0,FD_IY,FD_IZ]) rotate([0,-90,0]) mirror([0,0,1]) {
    fd_tour([[0,FD_IX-15.5],[4,FD_IX-15.5],[4.9,FD_IX-14],[4.9,FD_XE+6.6],[9,FD_XE+6.6],[9,FD_XE+7.4],[8.7,FD_XE+7.8],[0,FD_XE+7.8]], 40);
    translate([0,0,FD_XE+7.7]) fd_six(14, 6);
}
module fd_flexible_rondelles() for (x=[FD_IX, FD_XE+5]) translate([x, FD_IY, FD_IZ]) rotate([0,90,0])
    fd_tour([[5.1,0.1],[7.7,0.1],[7.9,0.3],[7.9,1.2],[7.7,1.4],[5.1,1.4]], 48);

// ======================================================= MOYEU-ROULEMENT, 4 VIS PAR L'INTÉRIEUR
module fd_moyeu_bride() fd_axe() difference() {
    fd_tour([[13,-48],[27,-48],[28,-47],[28,14],[33,18.5],[44,18.9],[65,18.9],[66,19.9],[66,27.9],[65,28.9],[32.6,28.9],[32.6,40],[31,42],[26,42],[24,30],[13,28]], 120);
    for (k=[0:4]) at_polar(FD_PCD_R, 90+k*72, 10) cylinder(r=6, h=30, $fn=32);
    for (a=FD_SCREW_A) at_polar(FD_PCD_R, a, 10) cylinder(r=3.1, h=30, $fn=20);
}
FD_HB = [10, 100, 190, 280];
module fd_moyeu_fixe() fd_axe() difference() {
    fd_tour([[33.5,-49],[41,-49],[42,-48],[42,-27],[56,-26.9],[57,-26],[57,-17],[56,-16],[43,-15],[41.5,-13],[41.5,11],[40.5,12],[33.5,12]], 120);
    for (a=FD_HB) at_polar(49, -a, -40) cylinder(r=5.1, h=40, $fn=32);
}
module fd_moyeu_joints() fd_axe() fd_tour([[28.05,8],[33.45,8],[33.45,11],[31,12.2],[28.05,11]], 96);
module fd_moyeu_codeur() fd_axe() difference() {      // bague magnétique : pôles alternés
    fd_tour([[28.05,-49.4],[33.4,-49.4],[33.4,-46],[28.05,-46]], 96);
    for (k=[0:47]) rotate(k*7.5) translate([31,0,-49.5]) cube([6,0.7,0.8], center=true);
}
module fd_moyeu_vis() fd_axe() for (a=FD_HB) at_polar(49, -a, 0) {
    fd_tour([[0,-65.6],[9.6,-65.6],[10,-65.1],[10,-64.1],[5,-64.1],[5,-17],[4.2,-16.2],[0,-16.2]], 36);
    translate([0,0,-65.5]) mirror([0,0,1]) fd_six(14, 8);
}

// ======================================================= CAPTEUR DE VITESSE (face à la bague magnétique)
FD_ABS_PV = -15;      // patte de fixation
module fd_abs_repere() fd_axe() rotate([0,0,FD_ABS_A]) translate([-13,0,FD_ABS_Y]) rotate([0,90,0]) children();
module fd_capteur() fd_abs_repere() {
    fd_tour([[0,43],[5.6,43],[6.4,43.8],[6.4,50],[7,50.6],[7,57],[6.2,57.4],[6.2,60],[7,60.4],[7,71.6],[0,71.6]], 48);
    translate([0,0,71.55]) linear_extrude(height=4) difference() { hull() { circle(9.5, $fn=48); translate([0,-15]) circle(7, $fn=40); } translate([0,-15]) circle(3.2, $fn=28); }
    fd_tour([[0,75.5],[8.6,75.5],[8.6,77],[7.4,78.4],[7.4,86],[6.4,88],[0,88]], 48);
    translate([0,0,87.5]) fd_tour([[0,0],[4.8,0],[4.8,1.6],[4,2.2],[4.4,3.6],[3.6,4.4],[4,5.8],[3.2,6.6],[3.4,8],[0,8]], 32);
}
module fd_capteur_joint() fd_abs_repere() translate([0,0,58.7]) rotate_extrude($fn=64) translate([6.35,0]) circle(0.85, $fn=16);
FD_AD = [cos(FD_ABS_A), 0, -sin(FD_ABS_A)];
module fd_capteur_cable() {
    fd_tube(fd_spline([79*FD_AD+[0,FD_ABS_Y,0], 93*FD_AD+[0,FD_ABS_Y-1,0], 110*FD_AD+[-4,FD_ABS_Y-8,-2], [-90,FD_ABS_Y-20,-92], [-114,FD_ABS_Y-26,-84], [-126,FD_ABS_Y-28,-62], [-128,FD_ABS_Y-28,-42]], 8), 2.2, 14);
    translate([-128.3,FD_ABS_Y-28,-40]) { rbox_v([12,10,18], 2.5); translate([0,0,14]) rbox_v([15,12,14], 3); }
}
module fd_capteur_vis() fd_abs_repere() translate([0,FD_ABS_PV,0]) fd_tour([[0,58],[2.1,58],[2.5,58.6],[2.5,75.6],[5.6,75.6],[5.8,76.2],[4.9,79.6],[4,80.4],[0,80.4]], 36);

// ======================================================= TÔLE DE PROTECTION (pied pincé entre moyeu et porte-fusée)
module fd_tole() fd_m_tole();
module fd_tole_pied() fd_axe() translate([0,0,-27.95]) linear_extrude(height=1) difference() {
    circle(57.4, $fn=144); circle(42.3, $fn=96); for (a=FD_HB) rotate(-a) translate([49,0]) circle(5.6, $fn=28);
}
module fd_fusee() fd_m_fusee();

// ======================================================= PANNEAU EN COUPE : comment le moteur serre les plaquettes
// demi-étrier (z > 0), face coupée tournée vers le lecteur ; le moteur est ramené dans le plan de coupe
module fd_pan(p=[0,0,0]) rotate([0,0,30]) rotate([0,-90,0]) translate([-FD_PX,20,0]) children();
module fd_moitie() intersection() { children(); translate([-300,-300,0.02]) cube([600,600,300]); }
module fd_pan_etrier() fd_pan() fd_m_etrier_coupe();
module fd_pan_disque() fd_pan() fd_moitie() intersection() { fd_axe() cylinder(r=136, h=10, center=true, $fn=180); translate([76,-10,-1]) cube([80,20,58]); }
module fd_pan_garnitures() fd_pan() for (s=[0,1]) mirror([0,s,0]) fd_m_garniture_coupe();
module fd_pan_plaques() fd_pan() for (s=[0,1]) mirror([0,s,0]) fd_m_plaque_coupe();
module fd_pan_piston() fd_pan() fd_moitie() fd_piston();
module fd_pan_joints() fd_pan() fd_moitie() { fd_joint_carre(); fd_soufflet_piston(); }
module fd_pan_ecrou() fd_pan() fd_moitie() fd_ecrou_poussee();
module fd_pan_vis() fd_pan() fd_vis_poussee();                       // vis entière, dans sa demi-coupe
module fd_pan_loc() fd_pan() fd_axe(FD_PX) rotate([0,0,180]) children();      // moteur ramené côté axe de roue
module fd_pan_carter() fd_pan_loc() difference() {
    intersection() { fd_moteur_carter(); translate([-60,0.02,-300]) cube([300,300,600]); }
    translate([0,0,-93.4]) mirror([0,0,1]) { cylinder(r=16.6, h=23, $fn=64); translate([FD_EM,0,0]) cylinder(r=13.4, h=47, $fn=64); linear_extrude(height=7.4) offset(delta=-4.4) fd_oblong2d(24, 21); }
}
module fd_pan_moteur() fd_pan_loc() {
    translate([FD_EM,0,-140]) fd_tour([[0,0],[11,0],[12.8,1.6],[12.8,34],[11.6,36],[0,36]], 64);
    translate([FD_EM,0,-105]) cylinder(r=1.8, h=10.5, $fn=24);
}
module fd_pan_roues() fd_pan_loc() {      // petite poulie, grande poulie, étages réducteurs, sortie cannelée
    translate([FD_EM,0,-99.6]) cylinder(r=5, h=5.6, $fn=40);
    translate([0,0,-99.6]) cylinder(r=14.2, h=5.6, $fn=72);
    translate([0,0,-107]) for (k=[0:35]) rotate(k*10) translate([13.4,0,3.4]) cube([2,1.1,6.4], center=true);
    translate([0,0,-107]) cylinder(r=13.2, h=6.6, $fn=72);
    translate([0,0,-114.6]) for (k=[0:35]) rotate(k*10) translate([14.6,0,3.4]) cube([2,1.1,6.4], center=true);
    translate([0,0,-114.6]) cylinder(r=14.4, h=6.6, $fn=72);
}
module fd_pan_courroie() fd_pan_loc() translate([0,0,-99.2]) linear_extrude(height=4.8) difference() { offset(delta=1.5) fd_poulies(); offset(delta=0.05) fd_poulies(); }
module fd_poulies() hull() { circle(14.2, $fn=72); translate([FD_EM,0]) circle(5, $fn=40); }
module fd_fleche(l=20) { cylinder(r=2.6, h=l-9, $fn=28); translate([0,0,l-9.02]) cylinder(r1=6, r2=0.4, h=9, $fn=36); }
module fd_pan_fleches() fd_pan() translate([0,0,-9]) {      // devant la face coupée : poussée du piston, réaction des doigts
    translate([FD_PX,-52,0]) rotate([-90,0,0]) fd_fleche(27);
    translate([FD_PX-14,52,0]) rotate([90,0,0]) fd_fleche(27);
}

// ======================================================= VARIANTE : ÉTRIER À LEVIER ET CÂBLE, PISTON À VISSER
module fd_c_etrier() fd_m_etrier_cable();
module fd_c_levier() fd_axe(FD_PX) {
    translate([0,0,-101.5]) cylinder(r=9, h=5.6, $fn=48);
    translate([0,0,-108]) cylinder(r=6, h=8, $fn=40);
    translate([0,0,-107.6]) fd_six(13, 5);
    translate([0,0,-106]) linear_extrude(height=4) difference() { rotate(-65) hull() { circle(11, $fn=48); translate([44,0]) circle(6.5, $fn=36); } rotate(-65) translate([44,0]) circle(2.6, $fn=24); }
}
module fd_c_ressort() fd_axe(FD_PX) translate([0,0,-96]) for (i=[0:3]) translate([0,0,-1.15*i]) rotate_extrude($fn=64) translate([13.4,0]) circle(0.75, $fn=12);
module fd_c_cable() let(a=65, p=[FD_PX+44*cos(a),-111,44*sin(a)]) {
    translate(p+[0,3.4,0]) rotate([90,0,0]) cylinder(r=5, h=9, center=true, $fn=32);
    fd_tube([p, p+[-22,-1,-9], p+[-44,-2,-18]], 1.5, 12);
    fd_tube(fd_spline([p+[-44,-2,-18], p+[-66,-3,-27], p+[-92,-8,-36], p+[-112,-20,-38]], 7), 4.4, 16);
}
module fd_c_piston() translate([0,84,0]) fd_axe(FD_PX) difference() {      // empreintes en croix pour l'outil de vissage
    fd_tour([[0,-62],[18.3,-62],[19,-61.2],[19,-27.4],[17.8,-27],[17.8,-25],[19,-24.6],[19,-22],[18.4,-21.4],[0,-21.4]], 96);
    translate([0,0,-24.4]) { cylinder(r=5.5, h=5, $fn=40); for (k=[0,90]) rotate(k) translate([0,0,2.5]) cube([44,5.2,5], center=true); }
}

// ======================================================= VARIANTE : INTERRUPTEUR (face relevée vers le lecteur)
module fd_inter_pos() rotate([0,0,30]) rotate([0,52,0]) rotate([0,0,90]) children();      // normale vers le haut et le lecteur
module fd_inter_platine() fd_inter_pos() difference() { rbox([74,46,9], 3, 24); translate([0,2,4]) rbox([36,30,8], 2, 16); }
module fd_inter_bouton() fd_inter_pos() { translate([0,2,3.6]) rotate([7,0,0]) rbox([34.6,28.6,8], 2, 16); translate([0,0,-12]) rbox([40,28,18], 2); }
module fd_inter_symbole() fd_inter_pos() translate([0,2,7.3]) rotate([7,0,0]) linear_extrude(height=0.9) {
    difference() { circle(7.6, $fn=48); circle(6.2, $fn=48); } text("P", size=8, halign="center", valign="center", font="DejaVu Sans:style=Bold");
    for (s=[0,180]) rotate(s) difference() { intersection() { circle(10.6, $fn=48); translate([4,-7]) square([12,14]); } circle(9.2, $fn=48); }
}
