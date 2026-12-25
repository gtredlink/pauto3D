// Thème MOTEUR ÉLECTRIQUE ET RÉDUCTEUR — groupe moto-réducteur d'un essieu électrique avant, moteur transversal.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au sol, à l'aplomb de
// l'essieu avant. Unités : mm. Tous les arbres sont parallèles à Y.
// Moteur (comme les scènes vehicule_ev, electronique_puissance et gestion_thermique_ve) : axe à x = 250, z = 330,
// carter de y = -380 à -70, côté droit ; plots de l'onduleur à z = 490 ; embouts de liquide sur le flasque arrière
// (x = 180 et 320, z = 330, vers -Y) ; boîte à bornes de phase en haut à l'avant.
// Circuit de liquide : embout -> canal du flasque -> perçage du carter -> gorge hélicoïdale de la chemise -> retour.
// Montage par l'arrière (-Y) : chemise dans le carter, stator dans la chemise, rotor dans le stator, flasque.
// Bobinage en épingles : 48 encoches, 4 couches, 8 pôles, pas de 6 encoches. Côté réducteur : têtes pliées ;
// côté flasque : extrémités vrillées de 3 encoches puis soudées deux à deux, départs des 3 phases.
// Réducteur : arbre primaire cannelé dans l'arbre du rotor ; deux trains hélicoïdaux 21/76 puis 22/57 (9,4:1).
// Le module apparent est déduit de l'entraxe : les cercles primitifs sont donc tangents par construction. Les deux
// roues de l'arbre intermédiaire ont la même hélice : leurs poussées axiales se retranchent.
// Pièces en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

// ---------- cotes générales
MEL_M = [250, 330];                        // axe moteur (x, z)
MEL_I = [150, 430];                        // arbre intermédiaire
MEL_D = [60, 300];                         // différentiel
MEL_Y0 = -380; MEL_Y1 = -70;               // carter moteur
MEL_STK = [-330, -130];                    // paquet de tôles (y)
MEL_RG = [-70, 40, 150];                   // carter de réducteur : face moteur, plan de joint, face gauche
MEL_RB = 130;                              // alésage du carter (chemise)
MEL_RS = 118; MEL_RA = 78; MEL_RR = 77.2;  // stator : extérieur, alésage ; rotor (entrefer 0,8)
MEL_CL = [86.2, 92.1, 98, 103.9];          // rayon moyen des 4 couches de conducteurs
MEL_VF = [for (k=[0:7]) 22.5 + 45*k];      // vis des flasques (rayon 144)

// cylindre / révolution d'axe Y : +Z local -> +Y monde (angle local = - angle monde)
module mel_y(p, y0) translate([p[0], y0, p[1]]) rotate([-90, 0, 0]) children();
// profil XZ (x, y local -> x, z monde) extrudé de y0 à y0 + h (rotation propre, sans miroir)
module mel_xze(y0, h) translate([0, y0 + h, 0]) rotate([90, 0, 0]) linear_extrude(height=h) children();
module mel_bague(r0, r1, w) rotate_extrude($fn=48) translate([r0, 0]) square([r1 - r0, w]);
module mel_tore(R, r) rotate_extrude($fn=fn_mid) translate([R, 0]) circle(r, $fn=10);
module mel_vis(r, L, s, h) { translate([0, 0, -L]) cylinder(r=r, h=L + eps, $fn=16); cylinder(r=s*0.66, h=1.5, $fn=24); hex(s, h); }   // tête vers +Z
// contour du carter de réducteur (plan XZ)
module mel_rg2d(d=0) offset(r=d) hull() { translate(MEL_M) circle(72, $fn=48); translate(MEL_I) circle(138, $fn=64); translate(MEL_D) circle(142, $fn=64); }

// ---------- barres balayées en coordonnées cylindriques : stations [angle, z, rayon], section hr (radiale) x w
function mel_sec(P, hr, w) = [for (i=[0:len(P)-1]) let(a=P[max(i-1, 0)], b=P[min(i+1, len(P)-1)], r=P[i][2],
    ds=(b[0]-a[0])*PI/180*r, dz=b[1]-a[1], L=norm([ds, dz]), ns=-dz/L, nz=ds/L)
    each [for (c=[[-1,-1], [1,-1], [1,1], [-1,1]]) let(t=P[i][0] + ns*c[1]*w/2/r*180/PI, q=r + c[0]*hr/2)
          [q*cos(t), q*sin(t), P[i][1] + nz*c[1]*w/2]]];
function mel_fac(n, o) = concat([[o+2, o+1, o], [o+3, o+2, o]], [for (i=[0:n-2], j=[0:3]) let(a=o+4*i+j, b=o+4*i+(j+1)%4) each [[a, b, b+4], [a, b+4, a+4]]],
    [[o+4*n-4, o+4*n-3, o+4*n-2], [o+4*n-4, o+4*n-2, o+4*n-1]]);
module mel_barres(L, hr, w) { n = len(L[0]);
    polyhedron(points=[for (P=L) each mel_sec(P, hr, w)], faces=[for (k=[0:len(L)-1]) each mel_fac(n, k*4*n)], convexity=10); }

// ---------- dentures hélicoïdales en développante
function mel_inv(a) = tan(a)*180/PI - a;
function mel_ang(p, q) = atan2(-(q[1]-p[1]), q[0]-p[0]);                    // direction p -> q, angle local
MEL_A1 = norm(MEL_I - MEL_M); MEL_Z1 = [21, 76]; MEL_N1 = 2.75;             // entraxe, dents, module réel
MEL_A2 = norm(MEL_D - MEL_I); MEL_Z2 = [22, 57]; MEL_N2 = 3.75;
MEL_T1 = 2*MEL_A1/(MEL_Z1[0]+MEL_Z1[1]); MEL_T2 = 2*MEL_A2/(MEL_Z2[0]+MEL_Z2[1]);   // modules apparents
MEL_B1 = acos(MEL_N1/MEL_T1); MEL_B2 = acos(MEL_N2/MEL_T2);                 // angles d'hélice : 19,4 et 20,5 degrés
echo(entraxes=[MEL_A1, MEL_A2], helices=[MEL_B1, MEL_B2], rapport=MEL_Z1[1]/MEL_Z1[0]*MEL_Z2[1]/MEL_Z2[0]);
// denture seule (couronne d'alésage bore), dent centrée sur l'angle ph à la base ; s = sens d'hélice
module mel_dent(z, mt, mn, w, bore, s, ph) {
    be = acos(mn/mt); at = atan(tan(20)/cos(be)); r = z*mt/2; rb = r*cos(at); ra = r + 0.95*mn; rf = r - 1.2*mn; r0 = max(rb, rf + 0.1);
    th = 90/z - 0.07/r*180/PI + mel_inv(at);                                // demi-dent, jeu de 0,14 mm par dent
    fl = [for (i=[0:4]) let(q = r0 + (ra - r0)*i/4) [q, th - mel_inv(acos(min(1, rb/q)))]];
    linear_extrude(height=w, twist=s*w*tan(be)/r*180/PI, slices=5, convexity=10) rotate(ph) difference() {
        polygon([for (k=[0:z-1]) let(c = 360*k/z) each concat([[rf*cos(c - fl[0][1] - 0.6*mt/r*20), rf*sin(c - fl[0][1] - 0.6*mt/r*20)]],
            [for (i=[0:4]) fl[i][0]*[cos(c - fl[i][1]), sin(c - fl[i][1])]], [for (i=[4:-1:0]) fl[i][0]*[cos(c + fl[i][1]), sin(c + fl[i][1])]],
            [[rf*cos(c + fl[0][1] + 0.6*mt/r*20), rf*sin(c + fl[0][1] + 0.6*mt/r*20)]])]);
        circle(bore, $fn=fn_mid); }
}
// roulement à billes ouvert (réducteur) : r0 alésage, r1 extérieur, w largeur
module mel_billes(r0, r1, w) { rm = (r0+r1)/2; e = (r1-r0)*0.3; rb = (r1-r0)*0.27; n = floor(PI*rm/rb/1.35);
    mel_bague(r0, r0+e, w); mel_bague(r1-e, r1, w); for (k=[0:n-1]) rotate(360*k/n) translate([rm, 0, w/2]) sphere(rb, $fn=14); }

// ============================================================ CARTER MOTEUR
// repère de la boîte à bornes : +Z local radial, à 40 degrés au-dessus de l'horizontale, vers l'avant
module mel_bx(y=0, k=0) translate([MEL_M[0], y, MEL_M[1]]) rotate([0, 50, 0]) translate([0, 0, k]) children();
MEL_PX = [-26, 0, 26];                     // position des trois phases dans la boîte
module mel_carter() difference() {
    union() {
        mel_y(MEL_M, MEL_Y0) rotate_extrude($fn=96) polygon(concat([[MEL_RB, 0], [150, 0], [150, 12], [139, 15]],
            [for (k=[0:7]) each [[137, 26 + k*32], [137, 40 + k*32], [140, 42 + k*32], [140, 45 + k*32]]],
            [[137, 292], [137.2, 298], [150, 298], [150, 310], [0, 310], [0, 296], [46, 296], [46, 282], [58, 282], [70, 296], [MEL_RB, 296]]));
        for (a=[0, 180]) mel_y(MEL_M, MEL_Y0) rotate(a) translate([138.5, 0, 0]) cylinder(r=10, h=a == 0 ? 256 : 72, $fn=32);   // conduits de liquide
        for (x=[170, 320], y=[-310, -110]) translate([x, y, 420]) { cylinder(r=11, h=70, $fn=32); }                   // plots de l'onduleur
        mel_bx() translate([-44, -376, 118]) linear_extrude(height=57) translate([44, 70]) rrect(88, 140, 8);             // boîte à bornes
        for (y=[-330, -120]) translate([MEL_M[0], y, MEL_M[1] - 146]) rbox([84, 34, 34], 5);                              // pattes inférieures
        for (a=[60:20:120]) mel_y(MEL_M, MEL_Y0 + 6) rotate(a) translate([137, -2.5, 0]) cube([7, 5, 298]);                 // nervures basses
    }
    mel_y(MEL_M, MEL_Y0 - 1) cylinder(r=MEL_RB, h=297, $fn=96);                                                           // alésage
    mel_y(MEL_M, -120) cylinder(r=26, h=60, $fn=48);  mel_y(MEL_M, -94) cylinder(r=36, h=30, $fn=48);                   // logement du roulement avant
    difference() { mel_bx() translate([-39, -371, 118]) cube([78, 130, 70]); mel_y(MEL_M, MEL_Y0) cylinder(r=137, h=300, $fn=96); }   // intérieur de la boîte
    mel_bx() translate([-37, -371, 100]) cube([74, 20, 60]);                                                                // passage des phases
    for (x=MEL_PX) mel_bx() translate([x, -245, 151]) rotate([-90, 0, 0]) cylinder(r=10, h=20, $fn=24);
    for (sx=[-1, 1], y=[-370, -306, -242]) mel_bx() translate([sx*40.5, y, 160]) cylinder(r=1.6, h=20, $fn=10);
    for (a=MEL_VF) for (y=[MEL_Y0 - 1, MEL_Y1 - 14]) mel_y(MEL_M, y) rotate(a) translate([144, 0, 0]) cylinder(r=4.1, h=15.5, $fn=16);
    for (a=[0, 180]) mel_y(MEL_M, MEL_Y0 - 1) rotate(a) { translate([138.5, 0, 0]) cylinder(r=5, h=a == 0 ? 248 : 62, $fn=20);
        translate([125, 0, a == 0 ? 242 : 56]) rotate([0, 90, 0]) cylinder(r=5, h=13.5, $fn=20); }
    for (x=[170, 320], y=[-310, -110]) translate([x, y, 465]) cylinder(r=4.2, h=30, $fn=16);
    for (y=[-330, -120]) translate([MEL_M[0], y, MEL_M[1] - 152]) rotate([90, 0, 0]) cylinder(r=6, h=50, center=true, $fn=20);
}
module mel_boite_couvercle() mel_bx() { translate([0, -306, 175]) { linear_extrude(height=4) rrect(88, 140, 8); translate([0, 0, 4 - eps]) linear_extrude(height=2.5) rrect(62, 112, 6); }
    for (sx=[-1, 1], y=[-370, -306, -242]) translate([sx*40.5, y, 179]) mel_vis(1.6, 13, 5.5, 3); }
module mel_boite_bornier() mel_bx() difference() { union() { translate([-38, -330, 128]) cube([76, 40, 26]); for (x=[-13, 13]) translate([x - 1.5, -330, 150]) cube([3, 40, 14]); }
    mel_y([0, 0], -340) cylinder(r=137.05, h=60, $fn=96); }
module mel_boite_cables() mel_bx() for (x=MEL_PX) translate([x, -290, 151]) rotate([-90, 0, 0]) cylinder(r=7.5, h=110, $fn=24);
module mel_boite_presse() mel_bx() for (x=MEL_PX) translate([x, -236, 151]) rotate([-90, 0, 0]) difference() { union() { cylinder(r=12.4, h=5, $fn=6); translate([0, 0, -5]) cylinder(r=9.9, h=6, $fn=24); translate([0, 0, 5-eps]) cylinder(r1=11.5, r2=9, h=12, $fn=24); }
    translate([0, 0, -6]) cylinder(r=7.5, h=30, $fn=24); }
module mel_vis_reducteur() for (a=MEL_VF) mel_y(MEL_M, -82) rotate(a) translate([144, 0, 0]) rotate([180, 0, 0]) mel_vis(4, 22, 10, 6);

// ============================================================ CHEMISE DE REFROIDISSEMENT (gorge hélicoïdale à 5 spires)
module mel_chemise() mel_y(MEL_M, -336) rotate_extrude($fn=96) difference() {
    polygon([[MEL_RS + 0.05, 0], [129.9, 0], [129.9, 12], [123, 12], [123, 206], [129.9, 206], [129.9, 218], [MEL_RS + 0.05, 218]]);
    for (z=[3.5, 211]) translate([127.4, z]) square([4, 3.5]); }
module mel_chemise_spires() mel_y(MEL_M, -336) mel_barres([[for (i=[0:220]) [i*360*4.6/220 - 40, 20 + 178*i/220, 126.2]]], 7.3, 5);
module mel_chemise_toriques() { for (z=[5.2, 212.8]) mel_y(MEL_M, -336 + z) mel_tore(128.4, 1.5);
    for (a=[0, 180]) mel_y(MEL_M, MEL_Y0 - 1.2) rotate(a) translate([138.5, 0, 0]) rotate_extrude($fn=28) translate([7, 0]) circle(1.2, $fn=10); }

// ============================================================ STATOR : TÔLES, ISOLANTS, ÉPINGLES
module mel_stator_toles() mel_y(MEL_M, MEL_STK[0]) linear_extrude(height=MEL_STK[1] - MEL_STK[0], convexity=10) difference() {
    circle(MEL_RS, $fn=192); circle(MEL_RA, $fn=192);
    for (k=[0:47]) rotate(k*7.5) { translate([82, -2.6]) square([26, 5.2]); translate([76, -1.2]) square([7, 2.4]); }
    for (k=[0:7]) rotate(k*45 + 3.75) translate([MEL_RS, 0]) circle(1.6, $fn=10);                                           // cordons de soudure du paquet
}
module mel_stator_isolants() mel_y(MEL_M, MEL_STK[0] - 2) linear_extrude(height=MEL_STK[1] - MEL_STK[0] + 4, convexity=10)
    for (k=[0:47]) rotate(k*7.5) difference() { translate([82.4, -2.55]) square([25.2, 5.1]); translate([82.8, -2.2]) square([24.4, 4.4]); }
// une épingle : extrémité soudée, vrille, encoche k (couche ra), tête pliée, encoche k + 6 (couche rb), vrille, extrémité
function mel_jambe(ra, L, c) = concat([[-22.5, -26, ra], [-22.5, -20, ra]], [for (i=[0:4]) [-21.3 + 19.7*i/4, -18.2 + 13.8*i/4, ra]], [[0, -2.4, ra], [0, L + 2.4, ra]],
    [for (i=[0:4]) [1.6 + 17.9*i/4, L + 4.6 + 16.4*i/4, ra]], [[21.2, L + 22.6, ra + c]]);
function mel_epingle(k, ra, rb, L=200) = let(A=mel_jambe(ra, L, 0.8), B=mel_jambe(rb, L, -0.8), n=len(B))
    concat([for (p=A) [p[0] + 7.5*k, p[1], p[2]]], [[7.5*k + 22.5, L + 23.4, (ra+rb)/2]], [for (i=[n-1:-1:0]) [7.5*k + 45 - B[i][0], B[i][1], B[i][2]]]);
module mel_stator_bobinage() mel_y(MEL_M, MEL_STK[0]) mel_barres([for (c=[0, 2], k=[0:47]) mel_epingle(k, MEL_CL[c], MEL_CL[c+1])], 5.2, 4.1);
module mel_stator_soudures() mel_y(MEL_M, MEL_STK[0]) mel_barres([for (c=[0, 2], k=[0:47]) let(r=(MEL_CL[c]+MEL_CL[c+1])/2) [[7.5*k, -28.6, r], [7.5*k, -22, r]]], 11.5, 5.2);
// départs de phase : du haut de la couche extérieure, cosse percée dans l'axe du moteur
module mel_stator_phases() for (x=MEL_PX) mel_bx() { zc = sqrt(103.9*103.9 - x*x);
    translate([x - 5, -366, zc - 3]) cube([10, 14, 5.5]);
    difference() { translate([x - 7, -366, zc - 3]) cube([14, 3, 125.5 - zc]); translate([x, -360, 117]) rotate([90, 0, 0]) cylinder(r=3.1, h=10, $fn=16); } }
// barrettes entre les cosses du stator et le bornier : retirées par la boîte et le flasque avant de sortir le stator
module mel_barrettes() for (x=MEL_PX) mel_bx() difference() {
    union() { translate([x - 7, -369, 111]) cube([14, 3, 46]); translate([x - 7, -369, 154]) cube([14, 75, 3]); }
    translate([x, -360, 117]) rotate([90, 0, 0]) cylinder(r=3.1, h=12, $fn=16); translate([x, -310, 150]) cylinder(r=3.1, h=10, $fn=16); }
module mel_barrettes_vis() for (x=MEL_PX) mel_bx() { translate([x, -369, 117]) rotate([90, 0, 0]) mel_vis(3, 7, 9, 4); translate([x, -310, 157]) mel_vis(3, 3, 9, 6); }

// ============================================================ ROTOR (variante A aimants ; variante B cage) ET ARBRE
MEL_SHAFT = [[-432, 17], [-392, 17.5], [-374, 24], [-344, 28], [-120, 28], [-98, 22], [-94, 17.5], [-72, 17.5]];
module mel_arbre() mel_y(MEL_M, 0) difference() {
    rotate_extrude($fn=48) polygon(concat([[0, -432]], [for (i=[0:len(MEL_SHAFT)-2]) each [[MEL_SHAFT[i][1], MEL_SHAFT[i][0]], [MEL_SHAFT[i][1], MEL_SHAFT[i+1][0]]]], [[0, -72]]));
    translate([0, 0, -116]) linear_extrude(height=60) mel_cannelures(0.1);                                                  // cannelures intérieures
    translate([0, 0, -433]) cylinder(r1=6, r2=3, h=7, $fn=20); }
module mel_cannelures(d=0) offset(delta=d) union() { circle(10, $fn=36); for (k=[0:17]) rotate(k*20) translate([10, 0]) square([2.4, 1.7], center=true); }
MEL_SEG = [-1.5, -0.5, 0.5, 1.5];          // 4 tronçons décalés d'un degré (réduit les à-coups de couple)
module mel_pole(d=0, b=0) for (k=[0:7], s=[-1, 1]) rotate(k*45) translate([63, s*12.8]) rotate(s*54) offset(delta=d) { square([22, 5], center=true); if (b > 0) hull() for (e=[-1, 1]) translate([e*12, 0]) circle(1.8, $fn=10); }
module mel_rotor_aimants() {
    for (i=[0:3]) mel_y(MEL_M, MEL_STK[0] + 50*i) linear_extrude(height=50 + (i < 3 ? eps : 0), convexity=10) rotate(MEL_SEG[i]) difference() {
        circle(MEL_RR, $fn=144); circle(27.9, $fn=48); mel_pole(0.1, 1);
        for (k=[0:7]) rotate(k*45 + 22.5) { translate([44, 0]) circle(6.5, $fn=20); translate([MEL_RR + 0.6, 0]) circle(1.6, $fn=10); } }
    for (y=[MEL_STK[0] - 7, MEL_STK[1] - eps]) mel_y(MEL_M, y) difference() { cylinder(r=37, h=7 + eps, $fn=fn_mid); translate([0, 0, -1]) cylinder(r=27.9, h=10, $fn=48); }   // bagues de maintien
    mel_arbre();
}
module mel_rotor_aimants_aimants() for (i=[0:3]) mel_y(MEL_M, MEL_STK[0] + 50*i + 0.3) linear_extrude(height=49.4) rotate(MEL_SEG[i]) mel_pole();
module mel_barre_cage(d=0) for (k=[0:37]) rotate(k*360/38) offset(delta=d) hull() { translate([MEL_RR - 3.4, 0]) circle(2.6, $fn=12); translate([MEL_RR - 15, 0]) circle(1.5, $fn=12); }
module mel_rotor_cage() {
    mel_y(MEL_M, MEL_STK[0]) linear_extrude(height=200, twist=9.5, slices=6, convexity=10) difference() { circle(MEL_RR, $fn=152); circle(27.9, $fn=48);
        mel_barre_cage(0.05); for (k=[0:37]) rotate(k*360/38) translate([MEL_RR - 1, -0.7]) square([3, 1.4]); for (k=[0:7]) rotate(k*45) translate([43, 0]) circle(6.5, $fn=20); }
    mel_arbre();
}
module mel_rotor_cage_alu() {                                                                                                // barres inclinées et anneaux de court-circuit coulés
    mel_y(MEL_M, MEL_STK[0] - 1) linear_extrude(height=202, twist=9.5*1.01, slices=6, convexity=10) rotate(0.05) mel_barre_cage(-0.05);
    for (s=[0, 1]) mel_y(MEL_M, s == 0 ? MEL_STK[0] - 0.05 : MEL_STK[1] + 0.05) mirror([0, 0, 1 - s]) { mel_bague(58, 76.8, 13); for (k=[0:11]) rotate(k*30 + 8) translate([61, -1.5, 12]) cube([13, 3, 10]); }
}

// ============================================================ ROULEMENTS DE ROTOR (étanches)
module mel_roulement(y) mel_y(MEL_M, y) { mel_bague(17.5, 23, 17); mel_bague(30.5, 36, 17); translate([0, 0, 3]) mel_bague(22.5, 31, 11); }
module mel_roulement_flasques(y) mel_y(MEL_M, y) for (z=[1, 14]) translate([0, 0, z]) mel_bague(23, 30.5, 2);
module mel_roulement_arriere() mel_roulement(-392);
module mel_roulement_avant() mel_roulement(-94);

// ============================================================ RÉSOLVEUR (capteur de position du rotor)
module mel_resolveur_stator() mel_y(MEL_M, -424) linear_extrude(height=8, convexity=8) difference() { union() { difference() { circle(50, $fn=fn_mid); circle(43.5, $fn=fn_mid); }
    for (k=[0:13]) rotate(k*360/14) { translate([32.5, -2]) square([12, 4]); translate([32.5, -4.5]) square([2, 9]); } } for (a=[90, 210, 330]) rotate(a) translate([47, 0]) circle(1.7, $fn=12); }
module mel_resolveur_bobines() mel_y(MEL_M, -426) for (k=[0:13]) rotate(k*360/14) translate([35.2, -4, 0]) difference() { cube([7.6, 8, 12]); translate([-1, 1.95, 1.95]) cube([10, 4.1, 8.1]); }
module mel_resolveur_rotor() mel_y(MEL_M, -424) linear_extrude(height=8) difference() { polygon([for (a=[0:4:356]) let(r=29 + 2.8*cos(4*a)) [r*cos(a), r*sin(a)]]); circle(17, $fn=48); }
module mel_resolveur_connecteur() { translate([MEL_M[0], -419, MEL_M[1] + 58]) difference() { rbox([22, 13, 24], 2.5); translate([0, 0, 8]) rbox([17, 8, 14], 1.5); }
    translate([MEL_M[0], -419, MEL_M[1] + 47.5]) rbox([18, 9, 6], 1); }
module mel_resolveur_vis() for (a=[90, 210, 330]) mel_y(MEL_M, -424) rotate(a) translate([47, 0, 0]) rotate([180, 0, 0]) mel_vis(1.6, 14, 5, 3);

// ============================================================ FLASQUE ARRIÈRE ET COUVERCLE DU RÉSOLVEUR
module mel_flasque() mel_y(MEL_M, 0) difference() {
    union() {
        translate([0, 0, -396]) cylinder(r=150, h=16, $fn=96);
        translate([0, 0, -381]) cylinder(r1=52, r2=46, h=11, $fn=fn_mid);                                                       // moyeu du roulement, côté intérieur
        translate([0, 0, -440]) cylinder(r=56, h=46, $fn=fn_mid);
        for (a=[90, 210, 330]) rotate(a) hull() { translate([58, 0, -440]) cylinder(r=6, h=44, $fn=20); translate([50, 0, -440]) cylinder(r=6, h=44, $fn=20); }
        for (k=[0:15]) rotate(k*22.5) translate([50, -2.5, -405]) cube([k%8 == 0 ? 10 : 86, 5, 10]);                          // nervures
        for (a=[0, 180]) rotate(a) { hull() for (x=[70, 134]) translate([x, 0, -411]) cylinder(r=x == 70 ? 16 : 13, h=20, $fn=32);         // canaux de liquide
            translate([70, 0, -425]) { cylinder(r=12, h=20, $fn=32); translate([0, 0, 3]) cylinder(r1=12, r2=14.2, h=7, $fn=32); } }
        for (x=[-52, 52]) translate([x, -100, -400]) cylinder(r=10, h=6, $fn=24);
        translate([-62, -118, -400]) cube([124, 36, 6]);                                                                         // portée du support droit
    }
    difference() { translate([0, 0, -441]) cylinder(r=52, h=41, $fn=fn_mid);
        for (a=[90, 210, 330]) rotate(a) translate([47, 0, -416]) cylinder(r=4, h=20, $fn=20); }
    for (a=[90, 210, 330]) rotate(a) { translate([47, 0, -420]) cylinder(r=1.6, h=14.5, $fn=12); translate([58, 0, -441]) cylinder(r=2.1, h=16, $fn=12); }
    translate([0, 0, -392]) cylinder(r=36, h=30, $fn=48);  translate([0, 0, -402]) cylinder(r=19.5, h=20, $fn=40);
    for (a=MEL_VF) rotate(a) translate([144, 0, -410]) { cylinder(r=4.1, h=40, $fn=16); cylinder(r=8, h=14, $fn=24); }
    for (a=[0, 180]) rotate(a) { translate([70, 0, -430]) cylinder(r=8.5, h=36, $fn=24); translate([70, 0, -398]) rotate([0, 90, 0]) cylinder(r=5, h=68.5, $fn=20);
        translate([138.5, 0, -398]) cylinder(r=5, h=20, $fn=20); translate([138.5, 0, -382.4]) difference() { cylinder(r=8.3, h=3, $fn=28); translate([0, 0, -1]) cylinder(r=5.8, h=4, $fn=28); } }
    for (x=[-52, 52]) translate([x, -100, -401]) cylinder(r=4.1, h=17, $fn=16);
    translate([-63, -119, -412]) cube([126, 38, 12]);
    translate([0, -58, -419]) cube([22.6, 26, 13.6], center=true);                                                               // sortie du connecteur de résolveur
}
module mel_flasque_vis() for (a=MEL_VF) mel_y(MEL_M, -396) rotate(a) translate([144, 0, 0]) rotate([180, 0, 0]) mel_vis(4, 28, 10, 6);
module mel_couvercle_resolveur() mel_y(MEL_M, -440) rotate([180, 0, 0]) { cylinder(r=56, h=4, $fn=fn_mid); translate([0, 0, 4-eps]) cylinder(r1=46, r2=43, h=3, $fn=fn_mid);
    for (a=[90, 210, 330]) rotate(-a) { hull() for (x=[50, 58]) translate([x, 0, 0]) cylinder(r=6, h=4, $fn=20); translate([58, 0, 4]) mel_vis(2, 16, 7, 4); } }

// ============================================================ RÉDUCTEUR : CARTER (2 demi-carters)
module mel_carter_reducteur_a() difference() {
    union() {
        mel_xze(MEL_RG[0], MEL_RG[1] - MEL_RG[0]) mel_rg2d();
        mel_xze(MEL_RG[1] - 10, 10) mel_rg2d(16);                   // bride du plan de joint
        mel_y(MEL_M, MEL_RG[0]) cylinder(r=150, h=13, $fn=96);     // bride du moteur
        for (a=[0, 35, -35]) mel_y(MEL_M, MEL_RG[0]) rotate(a) hull() { translate([60, -4, 0]) cube([84, 8, 13]); translate([60, -4, 0]) cube([12, 8, 96]); }
        for (y=[-66, -22]) mel_xze(y, 8) hull() { translate(MEL_BL) circle(22, $fn=32); translate([MEL_BL[0] - 30, 165]) square([60, 20]); }   // chape de la biellette anti-couple
        translate([150, 20, 560]) cylinder(r=8, h=26, $fn=16);                                              // reniflard
    }
    mel_xze(MEL_RG[0] + 14, 200) difference() { mel_rg2d(-8); translate(MEL_I) circle(42, $fn=48); translate(MEL_D) circle(54, $fn=48); translate(MEL_M) circle(33, $fn=48); }
    mel_y(MEL_I, -14) cylinder(r=34.1, h=200, $fn=48);  mel_y(MEL_I, MEL_RG[0] + 14) cylinder(r=26, h=200, $fn=40);   // arbre intermédiaire
    mel_y(MEL_M, -50) cylinder(r=26.1, h=200, $fn=48);  mel_y(MEL_M, -60) cylinder(r=17, h=200, $fn=40);  mel_y(MEL_M, -34) cylinder(r=40, h=200, $fn=48);   // arbre primaire
    mel_y(MEL_M, -71) cylinder(r=24.05, h=13, $fn=48);                                          // joint d'arbre moteur
    mel_y(MEL_D, -71) cylinder(r=42.05, h=12, $fn=48);  mel_y(MEL_D, -60) cylinder(r=27, h=60, $fn=48);   // joint et passage de transmission droite
    mel_y(MEL_D, -40) cylinder(r=46.1, h=200, $fn=48);                                         // portée de roulement de différentiel
    mel_y(MEL_I, 0) cylinder(r=60, h=200, $fn=48);  mel_y(MEL_D, -26) cylinder(r=60, h=200, $fn=48);
    mel_xze(-100, 200) translate(MEL_BL) circle(7.1, $fn=20);
    for (p=MEL_CV) mel_y(p, MEL_RG[1] - 14) cylinder(r=3.1, h=40, $fn=16);
    for (a=MEL_VF) mel_y(MEL_M, MEL_RG[0] - 1) rotate(a) translate([144, 0, 0]) cylinder(r=4.1, h=11.5, $fn=16);
}
module mel_carter_reducteur_b() difference() {
    union() {
        mel_xze(MEL_RG[1], MEL_RG[2] - MEL_RG[1]) mel_rg2d();
        mel_xze(MEL_RG[1], 10) mel_rg2d(16);
        translate([MEL_D[0] + 20, 100, MEL_D[1] - 142]) cylinder(r=15, h=20, $fn=32);            // bossage de vidange
        translate([MEL_I[0] + 118, 95, MEL_I[1] - 40]) rotate([0, 90, 0]) cylinder(r=15, h=43, $fn=32);   // bossage de remplissage
        mel_y(MEL_D, MEL_RG[2] - eps) cylinder(r=52, h=12, $fn=48);                                // bossage de sortie gauche
        mel_y(MEL_I, MEL_RG[2] - eps) { cylinder(r1=46, r2=43, h=8, $fn=48); for (a=[mel_ang(MEL_I, MEL_M), mel_ang(MEL_I, MEL_D), -90, -160, -20]) rotate(a) translate([30, -3, 0]) cube([a == -90 ? 82 : 97, 6, 7]); }
        mel_y(MEL_M, MEL_RG[2] - eps) cylinder(r1=37, r2=34, h=8, $fn=48);
        mel_y(MEL_D, MEL_RG[2] - eps) for (a=[60, 90, 120, 160, 200]) rotate(a) translate([40, -3, 0]) cube([94, 6, 7]);         // nervures
        between(mel_vr(120), mel_vr(138.6)) cylinder(r=16, h=18.6, $fn=32);                       // portée de l'actionneur
    }
    difference() {
        mel_xze(MEL_RG[1] - 1, MEL_RG[2] - MEL_RG[1] - 14 + 1) mel_rg2d(-8);
        mel_y(MEL_I, 128) cylinder(r=42, h=20, $fn=48);  mel_y(MEL_D, 106) cylinder(r=54, h=40, $fn=48);  mel_y(MEL_M, 119) cylinder(r=33, h=40, $fn=48);
    }
    mel_y(MEL_I, 100) cylinder(r=34.1, h=42.1, $fn=48);  mel_y(MEL_D, 100) cylinder(r=46.1, h=20.1, $fn=48);  mel_y(MEL_M, 100) cylinder(r=26.1, h=34.1, $fn=48);   // portées de roulement
    mel_y(MEL_D, 110) cylinder(r=27, h=60, $fn=48);                                            // passage de l'arbre de transmission gauche
    for (p=MEL_CV) mel_y(p, MEL_RG[1] - 1) cylinder(r=3.1, h=40, $fn=16);
    translate([MEL_D[0] + 20, 100, MEL_D[1] - 150]) cylinder(r=7.1, h=40, $fn=24);
    translate([MEL_I[0] + 100, 95, MEL_I[1] - 40]) rotate([0, 90, 0]) cylinder(r=7.1, h=70, $fn=24);
    mel_y(MEL_D, MEL_RG[2] + 1.9) cylinder(r=42.05, h=20, $fn=48);
    between(mel_vr(90), mel_vr(145)) cylinder(r=7, h=55, $fn=24);                               // passage du poussoir de verrou
}
// vis du plan de joint, réparties sur la bride (x, z)
MEL_CV = [[326.0, 354.9], [304.7, 424.0], [281.9, 492.6], [236.3, 547.8], [169.9, 574.6], [98.7, 566.7], [39.9, 525.9], [-3.2, 467.8], [-45.8, 409.4], [-82.3, 347.4], [-88.1, 276.0], [-60.0, 210.1], [-4.6, 164.6], [65.5, 150.1], [134.4, 169.7], [196.8, 206.3], [259.3, 242.8], [316.6, 285.6]];
MEL_BL = [50, 128];                        // axe de la biellette sous le carter (x, z)
module mel_carter_vis() for (p=MEL_CV) mel_y(p, MEL_RG[1] + 10) { cylinder(r=6.5, h=1.2, $fn=16); translate([0,0,1.2-eps]) cylinder(r=5.2, h=5, $fn=6); translate([0, 0, -22]) cylinder(r=3, h=22 + eps, $fn=16); }

// ============================================================ PIGNONS, ARBRES, DIFFÉRENTIEL
MEL_HD = 1;                                // sens d'hélice du pignon d'attaque ; les roues qui engrènent sont de sens contraire
module mel_arbre_primaire() mel_y(MEL_M, 0) {
    translate([0, 0, -108]) linear_extrude(height=36) mel_cannelures();                                                       // cannelé dans l'arbre du rotor
    translate([0, 0, 75]) mel_dent(MEL_Z1[0], MEL_T1, MEL_N1, 28, 17, MEL_HD, mel_ang(MEL_M, MEL_I));                         // pignon d'attaque, 21 dents
    translate([0, 0, -72.1]) cylinder(r=14, h=22.2, $fn=40); translate([0, 0, -50]) cylinder(r=15, h=14, $fn=40);
    translate([0, 0, -36.1]) cylinder(r=18, h=156.2, $fn=40); translate([0, 0, 120]) cylinder(r=15, h=14, $fn=40);
    for (y=[-50, 120]) translate([0, 0, y]) mel_billes(15, 26, 14);
}
module mel_voile(r0, r1, w, e, n, rt) translate([0, 0, w/2 - e/2]) linear_extrude(height=e) difference() { circle(r1, $fn=fn_mid); circle(r0, $fn=40);
    for (k=[0:n-1]) rotate(k*360/n) translate([(r0 + r1)/2 + 4, 0]) circle(rt, $fn=24); }
module mel_arbre_intermediaire() mel_y(MEL_I, 0) {
    translate([0, 0, -14]) cylinder(r=20, h=156, $fn=40);
    translate([0, 0, 75]) { mel_dent(MEL_Z1[1], MEL_T1, MEL_N1, 28, 97, -MEL_HD, mel_ang(MEL_I, MEL_M) + 180/MEL_Z1[1]); mel_voile(19, 97.5, 28, 11, 6, 17); cylinder(r=30, h=28, $fn=48); }   // roue d'entrée, 76 dents
    translate([0, 0, 10]) mel_dent(MEL_Z2[0], MEL_T2, MEL_N2, 36, 19, -MEL_HD, mel_ang(MEL_I, MEL_D));                         // pignon de sortie, 22 dents
    translate([0, 0, 45]) cylinder(r=27, h=31, $fn=40);
    translate([0, 0, 112]) linear_extrude(height=14) difference() { circle(60, $fn=60); for (k=[0:11]) rotate(k*30 + MEL_PK) translate([64, 0]) rotate(180) polygon([[0, -9], [0, 9], [12, 6], [12, -6]]); circle(19, $fn=32); }   // roue de verrou de stationnement
    for (y=[-14, 128]) translate([0, 0, y]) mel_billes(20, 34, 14);
}
MEL_YD = 18;                               // centre du différentiel (y)
module mel_differentiel() mel_y(MEL_D, 0) {
    translate([0, 0, 10]) { mel_dent(MEL_Z2[1], MEL_T2, MEL_N2, 36, 98, MEL_HD, mel_ang(MEL_D, MEL_I) + 180/MEL_Z2[1]); translate([0, 0, 26]) linear_extrude(height=10) difference() { circle(98.5, $fn=fn_mid); circle(60, $fn=48); } }   // couronne, 57 dents
    difference() {
        rotate_extrude($fn=fn_mid) polygon([[18.2, -40], [32, -40], [32, -24], [42, -20], [54, -8], [56, 36], [66, 36], [66, 46], [90, 46], [90, 53], [60, 54], [54, 62], [34, 71], [32, 73], [32, 120], [18.2, 120]]);
        translate([0, 0, MEL_YD]) sphere(42, $fn=48);
        translate([0, 0, 13]) rotate([90, 0, 0]) cylinder(r=21, h=140, center=true, $fn=40);                                        // fenêtres
        translate([0, 0, MEL_YD]) rotate([0, 90, 0]) cylinder(r=8, h=140, center=true, $fn=28); }
    for (a=[15:30:345]) translate([0, 0, 53]) rotate(a) translate([78, 0, 0]) mel_vis(5, 14, 13, 7);                                // vis de couronne
    for (y=[-40, 106]) translate([0, 0, y]) mel_billes(32, 46, 14);
}
module mel_conique(z, r, d, f, bore, h) difference() { union() {                                                                  // pignon conique droit, sommet à l'origine, vers +Z
    translate([0, 0, d]) mirror([0, 0, 1]) linear_extrude(height=d*(1 - f), scale=f) let(m=2*r/z) polygon([for (k=[0:z-1]) let(c=360*k/z, p=360/z) each
        [for (q=[[-0.36, -1.0], [-0.13, 0.75], [0.13, 0.75], [0.36, -1.0]]) (r + q[1]*m)*[cos(c + q[0]*p), sin(c + q[0]*p)]]]);
    translate([0, 0, d - eps]) cylinder(r1=r - 1.5, r2=r*0.7, h=h, $fn=40); }
    cylinder(r=bore, h=d + h + 1, $fn=32); }
module mel_diff_pignons() mel_y(MEL_D, MEL_YD) {
    for (s=[0, 1]) mirror([0, 0, s]) mel_conique(16, 27, 17, 0.66, 17.9, 14);                                                      // planétaires
    for (s=[0, 180]) rotate([0, 90, s]) mel_conique(10, 16.9, 27, 0.66, 7.9, 8);                                                   // satellites
    rotate([0, 90, 0]) cylinder(r=7.9, h=110, center=true, $fn=28);                                                               // axe de satellites
}

// ============================================================ JOINTS SPI
module mel_spi(p, y, r0, r1) mel_y(p, y) { difference() { cylinder(r=r1, h=10, $fn=48); translate([0, 0, -1]) cylinder(r=r0 + 3, h=12, $fn=40); translate([0, 0, 3]) mel_bague(r0 + 5, r1 - 3, 8); }
    rotate_extrude($fn=48) polygon([[r0, 4], [r0 + 3.2, 0], [r0 + 3.2, 9], [r0 + 1.5, 9]]); }
module mel_spi_moteur() mel_spi(MEL_M, -68.5, 14, 24);
module mel_spi_droit() mel_spi(MEL_D, MEL_RG[0] + 0.5, 25.95, 42);
module mel_spi_gauche() mel_spi(MEL_D, MEL_RG[2] + 2, 25.95, 42);

// ============================================================ VERROU DE STATIONNEMENT : ACTIONNEUR, POUSSOIR, CLIQUET
// à 25° au-dessus de l'horizontale, au droit de la roue de verrou (y 112 à 126) ; représenté dégagé (roue libre)
MEL_PK = 25;
function mel_vr(r, a=25) = [MEL_I[0] + r*cos(a), 119, MEL_I[1] + r*sin(a)];
module mel_verrou() translate(mel_vr(138.6)) rotate([0, 65, 0]) {
    rcyl(26, 50, 4); translate([0, 0, 50]) cylinder(r=10, h=6, $fn=24);
    translate([40, 0, 14]) rbox([60, 44, 30], 5);
    translate([66, 0, 22]) difference() { rbox([16, 22, 16], 3); translate([4, 0, 0]) rbox([12, 17, 12], 2); }
    hull() { translate([-34, 0, 0]) cylinder(r=9, h=5, $fn=24); translate([-10, 0, 0]) cylinder(r=14, h=5, $fn=24); }   // patte de fixation
    translate([-34, 0, 5 - eps]) cylinder(r=6, h=5, $fn=6);
}
module mel_verrou_poussoir() between(mel_vr(81), mel_vr(138.6)) { cylinder(r1=3, r2=5.5, h=6, $fn=24); translate([0, 0, 6-eps]) cylinder(r=5.5, h=51.6, $fn=24); }
module mel_verrou_cliquet() {
    a = mel_vr(74); p = mel_vr(98, 75);
    mel_xze(113, 12) difference() { union() { hull() { translate([a[0], a[2]]) circle(6.8, $fn=24); translate([p[0], p[2]]) circle(11, $fn=32); }
        translate([MEL_I[0], MEL_I[1]]) rotate(25) polygon([[78, -6], [78, 7], [62.5, 4.5], [62.5, -4.5]]); } translate([p[0], p[2]]) circle(5, $fn=24); }
    mel_y([p[0], p[2]], 104) { cylinder(r=5, h=32, $fn=24); cylinder(r=8, h=8, $fn=24); }
}
module mel_bouchon_vidange() translate([MEL_D[0] + 20, 100, MEL_D[1] - 143.5]) rotate([180, 0, 0]) { cylinder(r=14, h=2, $fn=24); translate([0, 0, 2]) hex(19, 9); translate([0, 0, -14]) cylinder(r=7, h=14 + eps, $fn=16); }
module mel_bouchon_remplissage() translate([MEL_I[0] + 162.5, 95, MEL_I[1] - 40]) rotate([0, 90, 0]) { cylinder(r=14, h=2, $fn=24); translate([0, 0, 2]) hex(19, 9); translate([0, 0, -14]) cylinder(r=7, h=14 + eps, $fn=16); }
module mel_rondelles(ks=[0, 1]) for (k=ks) let(p=[[MEL_D[0] + 20, 100, MEL_D[1] - 143.5, 0], [MEL_I[0] + 162.5, 95, MEL_I[1] - 40, 1]][k]) translate([p[0], p[1], p[2]]) rotate(p[3] == 1 ? [0, 90, 0] : [180, 0, 0]) translate([0, 0, -1.5]) mel_bague(7, 12, 1.5);

// ============================================================ SUPPORTS DU GROUPE ET BIELLETTE ANTI-COUPLE
module mel_support_droit() {
    difference() { translate([MEL_M[0], -406, MEL_M[1] + 100]) cube([124, 12, 34], center=true); for (x=[-52, 52]) translate([MEL_M[0] + x, -390, MEL_M[1] + 100]) rotate([90, 0, 0]) cylinder(r=4.2, h=40, $fn=16); }
    hull() { translate([MEL_M[0], -411, MEL_M[1] + 100]) cube([80, 2, 34], center=true); translate([MEL_M[0], -520, 520]) cube([70, 16, 34], center=true); }
    translate([MEL_M[0], -560, 520]) difference() { rbox([110, 90, 90], 10); rotate([0, 90, 0]) cylinder(r=26, h=120, center=true, $fn=40); }
}
module mel_support_droit_vis() for (x=[-52, 52]) translate([MEL_M[0] + x, -412, MEL_M[1] + 100]) rotate([90, 0, 0]) mel_vis(4, 26, 13, 7);
module mel_support_droit_bloc() translate([MEL_M[0], -560, 520]) rotate([0, 90, 0]) difference() { cylinder(r=25.5, h=100, center=true, $fn=40); cylinder(r=7, h=110, center=true, $fn=16); }
module mel_support_gauche() {
    difference() { hull() { translate([MEL_I[0], 130, 568]) cube([110, 38, 44], center=true); translate([MEL_I[0], 300, 610]) cube([80, 40, 20], center=true); }
                   mel_xze(0, MEL_RG[2] + 0.01) mel_rg2d(); }                                              // semelle épousant le carter
    translate([MEL_I[0], 330, 610]) difference() { rbox([100, 100, 80], 10); rotate([90, 0, 0]) cylinder(r=24, h=110, center=true, $fn=40); }
}
module mel_support_gauche_bloc() translate([MEL_I[0], 330, 610]) rotate([90, 0, 0]) difference() { cylinder(r=23.5, h=90, center=true, $fn=40); cylinder(r=7, h=100, center=true, $fn=16); }
MEL_BC = [-260, -40, 113];                 // ancrage de la biellette sur le berceau (axe vertical)
module mel_biellette() difference() {
    union() { hull() { translate([MEL_BL[0], -40, MEL_BL[1]]) rotate([90, 0, 0]) cylinder(r=26, h=35, center=true, $fn=32); translate([MEL_BL[0] - 58, -40, MEL_BL[1]]) cube([4, 35, 34], center=true); }   // œil entre les deux flasques de la chape
              hull() { translate([MEL_BL[0] - 58, -40, MEL_BL[1]]) cube([4, 35, 34], center=true); translate(MEL_BC) cylinder(r=34, h=40, center=true, $fn=32); } }
    translate([MEL_BL[0], -40, MEL_BL[1]]) rotate([90, 0, 0]) cylinder(r=20, h=60, center=true, $fn=32);
    translate(MEL_BC) cylinder(r=28, h=80, center=true, $fn=32);
}
module mel_biellette_silentblocs() {
    translate([MEL_BL[0], -40, MEL_BL[1]]) rotate([90, 0, 0]) difference() { cylinder(r=20, h=35.9, center=true, $fn=32); cylinder(r=7, h=40, center=true, $fn=16); }
    translate(MEL_BC) difference() { cylinder(r=28, h=42, center=true, $fn=32); cylinder(r=8, h=44, center=true, $fn=16); }
}

// ============================================================ HUILE DE RÉDUCTEUR (bidon 1 L) ET CONTEXTE
module mel_bidon() translate([520, 260, 0]) { linear_extrude(height=220) rrect(120, 70, 14); translate([30, 0, 220 - eps]) cylinder(r=16, h=18, $fn=28); }
module mel_bidon_bouchon() translate([550, 260, 236]) cylinder(r=19, h=18, $fn=28);
module mel_arbre_droit() {
    mel_y(MEL_D, -460) cylinder(r=15, h=380, $fn=24);  mel_y(MEL_D, -84) cylinder(r=25.9, h=43.5, $fn=48);  mel_y(MEL_D, -41) cylinder(r=17.8, h=46, $fn=48);
    mel_y(MEL_D, -480) cylinder(r=40, h=40, $fn=40);
}
module mel_arbre_gauche() {
    mel_y(MEL_D, 160) cylinder(r=15, h=300, $fn=24);  mel_y(MEL_D, 120.5) cylinder(r=25.9, h=46, $fn=48);  mel_y(MEL_D, 31) cylinder(r=17.8, h=90, $fn=48);
    mel_y(MEL_D, 440) cylinder(r=40, h=40, $fn=40);
}
