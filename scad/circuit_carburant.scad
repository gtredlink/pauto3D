// Thème RÉSERVOIR ET CIRCUIT DE CARBURANT — berline compacte, moteur thermique transversal avant.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut. Unités : mm.
// Origine : centre du réservoir (x ≈ -2150 dans le repère véhicule, sous la banquette arrière, devant l'essieu
// arrière à x = -450 de l'origine du thème). Réservoir à selle (passage du tunnel d'échappement au milieu),
// tenu par deux sangles ; module de jauge sur le lobe droit ; goulotte vers la trappe arrière droite ;
// canister (essence) à côté du réservoir ; conduites le long du plancher vers le compartiment moteur.
// LONGUEUR RACCOURCIE : le compartiment moteur (contexte, à l'avant) est ramené à ~1,3 m au lieu de ~2,3 m.
// Variantes essence / diesel en sous-familles (pas de canister en diesel, module avec retour).
// Géométrie représentative des familles, sans référence de produit. L'éclaté est fait par le visualiseur.
include <common.scad>

// ---------- balayage d'un tube en polyèdre (rapide en CGAL)
function crb_u(v) = v / norm(v);
function crb_tan(P) = [for (i=[0:len(P)-1]) crb_u(P[min(i+1, len(P)-1)] - P[max(i-1, 0)])];
function crb_n0(t) = let(up = abs(t[2]) > 0.9 ? [1,0,0] : [0,0,1]) crb_u(up - (up*t)*t);
function crb_pt(T, i, acc) = i >= len(T) ? acc : crb_pt(T, i+1, concat(acc, [crb_u(acc[i-1] - (acc[i-1]*T[i])*T[i])]));
function crb_bez(p0, p1, p2, p3, n=16) = [for (i=[0:n]) let(t=i/n) pow(1-t,3)*p0 + 3*pow(1-t,2)*t*p1 + 3*(1-t)*t*t*p2 + pow(t,3)*p3];
function crb_line(a, b, n=1) = [for (i=[0:n]) a + (b-a)*i/n];
function crb_join(L) = [for (k=[0:len(L)-1]) for (i=[(k==0 ? 0 : 1):len(L[k])-1]) L[k][i]];
// Maillage d'un tube balayé : [points, faces]. P : points de l'axe ; R : rayon par point, scalaire ou
// [r_normal, r_latéral] (section ovale) ; wall : épaisseur de paroi (0 = plein).
// Normale initiale vers +Z (ou +X si le départ est vertical), puis transport parallèle (pas de vrille).
function crb_rr(R, i) = is_list(R) ? (is_list(R[i]) ? R[i] : [R[i], R[i]]) : [R, R];
function crb_ring(P, T, N, R, i, d, sides) = let(B = cross(N[i], T[i]), r = crb_rr(R, i) - [d, d])
    [for (j=[0:sides-1]) let(a=360*j/sides) P[i] + r[0]*cos(a)*N[i] + r[1]*sin(a)*B];
function crb_mesh(P, R, wall=0, sides=32) = let(
    n = len(P), T = crb_tan(P), N = crb_pt(T, 1, [crb_n0(T[0])]), K = n*sides, e = (n-1)*sides,
    outer = [for (i=[0:n-1]) each crb_ring(P, T, N, R, i, 0, sides)],
    side = [for (i=[0:n-2], j=[0:sides-1]) [i*sides+j, i*sides+(j+1)%sides, (i+1)*sides+(j+1)%sides, (i+1)*sides+j]])
    wall <= 0 ? [outer, concat(side, [[for (j=[sides-1:-1:0]) j]], [[for (j=[0:sides-1]) e+j]])]
    : [concat(outer, [for (i=[0:n-1]) each crb_ring(P, T, N, R, i, wall, sides)]),
       concat(side,
              [for (i=[0:n-2], j=[0:sides-1]) [K+i*sides+j, K+(i+1)*sides+j, K+(i+1)*sides+(j+1)%sides, K+i*sides+(j+1)%sides]],
              [for (j=[0:sides-1]) [(j+1)%sides, j, K+j, K+(j+1)%sides]],
              [for (j=[0:sides-1]) [e+j, e+(j+1)%sides, K+e+(j+1)%sides, K+e+j]])];
// plusieurs maillages en un seul polyèdre (exporté tel quel, sans opération booléenne CGAL)
module crb_poly(M) let(offs = [for (i=0, a=0; i<len(M); a=a+len(M[i][0]), i=i+1) a])
    polyhedron(points=[for (m=M) each m[0]], faces=[for (k=[0:len(M)-1]) for (f=M[k][1]) [for (v=f) v+offs[k]]], convexity=10);
module crb_sweep(P, R, wall=0, sides=32) crb_poly([crb_mesh(P, R, wall, sides)]);
// profil d'enveloppe le long de -X : stations [x, rn, rb] interpolées en cosinus (épaulements doux)
function crb_cos(a, b, n) = [for (i=[0:n]) let(t=(1-cos(180*i/n))/2) a + (b-a)*t];
function crb_stations(S, n=8) = crb_join([for (k=[0:len(S)-2]) crb_cos(S[k], S[k+1], (S[k][1]==S[k+1][1] && S[k][2]==S[k+1][2]) ? 1 : n)]);
function crb_can_mesh(S, z, wall=1.6, sides=56, y=0) = let(Q = crb_stations(S))
    crb_mesh([for (q=Q) [q[0], y, z]], [for (q=Q) [q[1], q[2]]], wall, sides);
module crb_can(S, z, wall=1.6, sides=56, y=0) crb_poly([crb_can_mesh(S, z, wall, sides, y)]);
// tige de suspente Ø 12 soudée : montant depuis le tube, coude, doigt horizontal vers +Y
// repère local (lx, ly, lz) -> monde (lz, lx, ly) : dessin 2D dans le plan YZ, extrusion selon +X
module crb_yz() multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();
// orienter +Z local selon le vecteur d au point p
module crb_orient(p, d) let(u=crb_u(d)) translate(p) rotate([0, acos(u[2]), atan2(u[1], u[0])]) children();

// bride 2 trous (ovale), plan YZ, épaisseur 12 vers +X depuis x0
module crb_bride2d(r) difference() {
    offset(r=6) offset(delta=-6) hull() { circle(r+11, $fn=48); for (s=[-1,1]) translate([s*(r+24), 0]) circle(12, $fn=32); }
    for (s=[-1,1]) translate([s*(r+24), 0]) circle(5.2, $fn=24);
    circle(r-1.8, $fn=48);
}
module crb_bride2(x0, z, r=CRB_RP) translate([x0, 0, z]) crb_yz() linear_extrude(height=12) crb_bride2d(r);

// ---------- cotes générales
CRB_M   = [0, -190, 113];       // module de jauge : centre de la platine (sommet du lobe droit)
CRB_RV  = [120, 190, 112];      // soupape de ventilation (sommet du lobe gauche)
CRB_CAN = [-60, -560, 30];      // canister (centre)
CRB_ZN  = 48;                   // hauteur de l'embout de remplissage (au-dessus du plan de joint)
CRB_FIL = [-560, -760, 560];    // tête de remplissage (trappe arrière droite)
CRB_ENG = 1300;                 // face arrière du compartiment moteur (contexte)
CRB_PV  = [CRB_ENG+20, -260, 260];   // électrovanne de purge (côté moteur)

// ============================================================ RÉSERVOIR (PEHD, à selle)
module crb_reservoir2d() offset(r=40) offset(delta=-40) square([450, 700], center=true);
// volume du réservoir rentré de d (d = 0 : extérieur, d = 4 : intérieur)
module crb_res_vol(d) difference() {
    hull() { translate([0, 0, -105 + d]) linear_extrude(height=10) offset(r=-14 - d) crb_reservoir2d();
             translate([0, 0, -80]) linear_extrude(height=180 - d/2) offset(r=-d) crb_reservoir2d();
             translate([10, 0, 100 - d]) linear_extrude(height=10) offset(r=-24 - d) crb_reservoir2d(); }
    translate([0, 0, -110]) rotate([0, 90, 0]) linear_extrude(height=520, center=true) offset(r=30 + d) offset(delta=-30) square([180, 200], center=true);   // tunnel
}
module crb_reservoir() difference() {
    crb_res_vol(0);
    crb_res_vol(4);
    translate([CRB_M[0], CRB_M[1], 107.9]) cylinder(r=63, h=10, $fn=72);                                    // dégagement du joint
    translate([CRB_M[0], CRB_M[1], 90]) cylinder(r=56, h=30, $fn=72);                                        // ouverture du module
}
module crb_reservoir_details() {
    translate([0, 0, -2]) linear_extrude(height=4) difference() { offset(r=8) crb_reservoir2d(); crb_reservoir2d(); }   // plan de joint soudé
    translate([CRB_M[0], CRB_M[1], 105]) difference() { cylinder(r=74, h=8, $fn=72); translate([0,0,-1]) cylinder(r=56, h=10, $fn=72);
        for (a=[0:45:315]) rotate(a) translate([70, 0, 4]) cube([5, 6, 10], center=true);
        translate([0, 0, CRB_M[2] - 2.45 - 105]) rotate_extrude($fn=fn_mid) translate([60, 0]) circle(2.55, $fn=12); }                // col du module et gorge du joint
    translate([-215, -300, CRB_ZN]) rotate([0, -90, 0]) { cylinder(r=30, h=32, $fn=40); translate([0,0,20]) cylinder(r=32.9, h=4, $fn=40); }   // embout de remplissage
    translate([CRB_RV[0], CRB_RV[1], 105]) cylinder(r=22, h=8, $fn=40);
    difference() { for (x=[-160:80:160]) translate([x, 0, 108]) cube([10, 560, 4], center=true);             // nervures, interrompues au droit du module et de la soupape
                   translate([CRB_M[0], CRB_M[1], 100]) cylinder(r=80, h=20, $fn=72); translate([CRB_RV[0], CRB_RV[1], 100]) cylinder(r=26, h=20, $fn=48); }
}

// ============================================================ SANGLES (acier, 2) + VIS
function crb_demi(x) = [[x, -362, 104], [x, -362, -40], [x, -362, -70], [x, -340, -107], [x, -98, -107], [x, -98, -50], [x, -89, -30], [x, -70, -22]];   // suit le fond et le tunnel
function crb_sangle(x) = concat(crb_demi(x), [for (i=[7:-1:0]) let(p=crb_demi(x)[i]) [p[0], -p[1], p[2]]]);
module crb_sangles() for (x=[-120, 130]) {
    crb_sweep(crb_sangle(x), [for (p=crb_sangle(x)) [18, 1.6]], 0, 12);
    for (s=[-1,1]) translate([x, s*362, 104]) difference() { rotate([0, 0, 0]) translate([0, s*8, 1]) cube([36, 22, 5], center=true); translate([0, s*12, -5]) cylinder(r=5, h=15, $fn=16); }
}
module crb_sangles_vis() for (x=[-120, 130], s=[-1,1]) translate([x, s*374, 107.5]) { cylinder(r=9, h=1.5, $fn=24); translate([0,0,1.5-eps]) hex(13, 7); translate([0,0,-24]) cylinder(r=4, h=24+eps, $fn=16); }

// ============================================================ MODULE DE JAUGE (pompe, bol, jauge, crépine) + BAGUE + JOINT
module crb_module_platine() translate(CRB_M) {
    rotate_extrude($fn=fn_mid) polygon([[0,-8],[55.5,-8],[55.5,0],[64,0],[64,6],[46,8],[44,16],[34,22],[0,24]]);
    for (p=[[26, 10], [-24, 14]]) translate([p[0], p[1], 18]) { cylinder(r=4.2, h=24, $fn=20); translate([0,0,14]) cylinder(r1=5.6, r2=4.2, h=6, $fn=20); }
    translate([0, -36, 12]) difference() { rbox_v([30, 18, 22], 3); translate([0,0,4]) rbox_v([25, 13, 22], 2); }
}
module crb_module_bol() translate(CRB_M) {
    for (s=[-1,1]) translate([s*40, 0, -43]) cylinder(r=3, h=37, $fn=16);
    translate([0, 0, -205]) rotate_extrude($fn=fn_mid) polygon([[0,0],[48,0],[52,4],[52,160],[48,164],[0,164]]);
    translate([54, 0, -120]) cube([14, 10, 20], center=true);
}
module crb_module_jauge() translate(CRB_M) {
    crb_sweep(crb_bez([60, 0, -120], [90, 0, -120], [110, 40, -150], [140, 60, -190], 12), 1.6, 0, 10);
    translate([140, 60, -196]) rbox([36, 22, 14], 5, 10);
}
module crb_module_crepine() translate(CRB_M + [0, 0, -213.9]) linear_extrude(height=9) offset(r=10) offset(delta=-10) square([110, 70], center=true);
module crb_bague() translate(CRB_M + [0, 0, 6]) difference() {
    translate([0, 0, -8]) cylinder(r=78, h=15, $fn=fn_mid); translate([0,0,-10]) cylinder(r=62, h=20, $fn=fn_mid);
    for (a=[0:45:315]) rotate(a) translate([78, 0, 3.5]) cube([6, 8, 9], center=true);
    translate([0, 0, -9]) cylinder(r=74.2, h=9, $fn=fn_mid);                                  // filetage sur le col
}
module crb_joint_module() translate(CRB_M + [0, 0, -2.45]) rotate_extrude($fn=fn_mid) translate([60, 0]) circle(2.5, $fn=12);

// ============================================================ SOUPAPE DE VENTILATION (anti-retournement)
module crb_soupape_ventilation() translate(CRB_RV + [0, 0, 1]) {
    cylinder(r=24, h=6, $fn=40); translate([0,0,6-eps]) cylinder(r=16, h=18, $fn=36);
    translate([0, 0, 16]) rotate([0, 90, 0]) { cylinder(r=4.4, h=34, $fn=16); }
}

// ============================================================ TUYAU DE REMPLISSAGE + MANCHON + BOUCHON
CRB_NECK = crb_bez([-252, -300, CRB_ZN], [-420, -300, CRB_ZN], [-560, -760, 300], CRB_FIL + [0, 0, -40], 22);
module crb_goulotte() {
    crb_sweep(CRB_NECK, [for (i=[0:len(CRB_NECK)-1]) i < 3 ? 33 : 26], 2, 40);
    translate(CRB_FIL + [0, 0, -48]) difference() { union() { cylinder(r=34, h=48, $fn=56); translate([0,0,40]) cylinder(r=46, h=6, $fn=56); } translate([0,0,12]) cylinder(r=29, h=40, $fn=56); }    // tête de remplissage
    crb_sweep(crb_bez([-178, -250, 109.5], [-178, -250, 190], [-520, -700, 400], CRB_FIL + [20, 30, -40], 22), 6, 1.5, 14);  // tube de mise à l'air
}
module crb_manchon() translate([-277, -300, CRB_ZN]) rotate([0, 90, 0]) {
    difference() { cylinder(r=37, h=50, $fn=48); translate([0,0,-1]) cylinder(r=33, h=52, $fn=48); }
    for (z=[8, 42]) translate([0, 0, z]) difference() { cylinder(r=39.5, h=8, center=true, $fn=48); cylinder(r=37, h=9, center=true, $fn=48); }
}
module crb_bouchon() translate(CRB_FIL) {
    translate([0, 0, -14]) cylinder(r=28.6, h=14.1, $fn=56);                                                  // partie engagée dans la tête de remplissage
    cylinder(r=32, h=10, $fn=56);
    translate([0, 0, 10-eps]) difference() { cylinder(r=30, h=14, $fn=56); translate([0, 0, 6]) cube([46, 10, 10], center=true); }
    translate([0, 0, 10]) cube([42, 6, 14], center=true);                                                     // poignée
    translate([31, 0, 6]) rotate([0, 90, 0]) cylinder(r=2, h=33, $fn=10);                                     // cordon
}

// ============================================================ CANISTER (filtre à charbon actif, essence)
module crb_canister() translate(CRB_CAN) {
    rbox_v([230, 110, 100], 20);
    translate([0, 0, 50]) rbox_v([220, 100, 4], 18);
    for (p=[[-80, 0], [0, 0], [80, 0]]) translate([p[0], p[1], 50]) cylinder(r=4.4, h=22, $fn=20);   // réservoir / moteur / atmosphère
    for (s=[-1,1]) translate([s*125, 0, 0]) difference() { cube([24, 40, 8], center=true); cylinder(r=4, h=12, center=true, $fn=16); }
}

// ============================================================ CONDUITES (aller, purge) + DURITES DE VAPEUR
CRB_ALLER = crb_join([crb_line(CRB_M + [26, 10, 42], CRB_M + [26, 10, 70], 1),
    crb_bez(CRB_M + [26, 10, 70], CRB_M + [26, 10, 120], [262, -180, 200], [262, -175, 60], 14),
    crb_bez([262, -175, 60], [262, -175, -40], [280, -172, -90], [380, -170, -90], 10),
    crb_line([380, -170, -90], [CRB_ENG-100, -170, -90], 8),
    crb_bez([CRB_ENG-100, -170, -90], [CRB_ENG-20, -170, -90], [CRB_ENG, -170, 150], [CRB_ENG+10, -170, 240], 12)]);
CRB_PURGE = crb_join([crb_line(CRB_CAN + [0, 0, 56], CRB_CAN + [0, 0, 90], 1),
    crb_bez(CRB_CAN + [0, 0, 90], CRB_CAN + [0, 0, 260], [290, -470, -90], [420, -470, -90], 18),
    crb_line([420, -470, -90], [CRB_ENG-260, -470, -90], 6),
    crb_bez([CRB_ENG-260, -470, -90], [CRB_ENG-60, -470, -90], [CRB_PV[0], CRB_PV[1], 60], CRB_PV + [0, 0, -40], 14)]);
// contourne le module de jauge par l'avant ; départ et arrivée dans l'axe des embouts
CRB_VENT = crb_join([crb_line(CRB_RV + [20, 0, 17], CRB_RV + [42, 0, 17], 1),
    crb_bez(CRB_RV + [42, 0, 17], CRB_RV + [130, 0, 17], [220, 60, 165], [190, -80, 165], 14),
    crb_bez([190, -80, 165], [160, -220, 165], CRB_CAN + [-80, 0, 190], CRB_CAN + [-80, 0, 74], 18), crb_line(CRB_CAN + [-80, 0, 74], CRB_CAN + [-80, 0, 56], 1)]);
module crb_conduites() crb_poly([crb_mesh(CRB_ALLER, 4, 1, 16), crb_mesh(CRB_PURGE, 6, 1.5, 16)]);
module crb_durite_vapeur() crb_poly([crb_mesh(CRB_VENT, 6, 1.5, 16), crb_mesh(crb_bez(CRB_CAN + [80, 0, 56], CRB_CAN + [80, 0, 130], CRB_CAN + [160, -40, 120], CRB_CAN + [200, -60, 60], 10), 6, 1.5, 16)]);
module crb_raccords() crb_poly([
    crb_mesh(crb_line(CRB_M + [26, 10, 34], CRB_M + [26, 10, 56], 1), 7, 2.6, 24),
    crb_mesh(crb_line([CRB_ENG+10, -170, 228], [CRB_ENG+10, -170, 252], 1), 7, 2.6, 24)]);

// ============================================================ ÉLECTROVANNE DE PURGE (côté moteur)
module crb_electrovanne_purge() translate(CRB_PV) {
    rotate([0, 0, 0]) rotate_extrude($fn=fn_lo) polygon([[0,-26],[11,-26],[15,-22],[15,22],[11,26],[0,26]]);
    for (s=[-1,1]) translate([0, 0, s*26]) rotate([s > 0 ? 0 : 180, 0, 0]) { cylinder(r=4.2, h=20, $fn=20); translate([0,0,12]) cylinder(r1=5.6, r2=4.2, h=6, $fn=20); }
    translate([14, 0, 0]) rotate([0, 90, 0]) difference() { rbox_v([18, 22, 16], 3); translate([0,0,3]) rbox_v([13, 17, 16], 2); }
}

// ============================================================ CONTEXTE : COMPARTIMENT MOTEUR, ESSIEU ARRIÈRE
module crb_contexte_moteur() translate([CRB_ENG+269.5, 0, 200]) rbox_v([440, 640, 520], 20);
module crb_contexte_essieu() translate([-450, 0, -60]) rotate([90, 0, 0]) cylinder(r=40, h=1300, center=true, $fn=48);
