// Thème RÉSERVOIR ET CIRCUIT DE CARBURANT — berline compacte, moteur avant.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut, en mm. Origine : centre du réservoir.
// Réservoir à selle posé entre deux traverses, tenu par deux sangles (crochet à l'arrière, vis à l'avant).
// Deux montages sur le même réservoir : essence et hybride (filtre à charbon actif sur le côté, circuit de vapeurs) ;
// diesel (filtre à gazole à la même place, conduite de retour et refroidisseur). Conduites raccourcies vers l'avant.
// Première partie (crb_*) : balayage de tubes et formes simplifiées reprises par additif_fap.scad ; seconde partie (cc_*) : la vue.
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
// tige de suspente Ø 12 soudée : montant depuis le tube, coude, doigt horizontal vers +Y
// repère local (lx, ly, lz) -> monde (lz, lx, ly) : dessin 2D dans le plan YZ, extrusion selon +X
module crb_yz() multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();


// ---------- cotes générales
CRB_M   = [0, -190, 113];       // module de jauge : centre de la platine (sommet du lobe droit)
CRB_RV  = [120, 190, 112];      // soupape de ventilation (sommet du lobe gauche)
CRB_ZN  = 48;                   // hauteur de l'embout de remplissage (au-dessus du plan de joint)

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

// ============================================================ MODULE DE JAUGE (pompe, bol, jauge, crépine) + BAGUE + JOINT
module crb_module_platine() translate(CRB_M) {
    rotate_extrude($fn=fn_mid) polygon([[0,-8],[55.5,-8],[55.5,0],[64,0],[64,6],[46,8],[44,16],[34,22],[0,24]]);
    for (p=[[26, 10], [-24, 14]]) translate([p[0], p[1], 18]) { cylinder(r=4.2, h=24, $fn=20); translate([0,0,14]) cylinder(r1=5.6, r2=4.2, h=6, $fn=20); }
    translate([0, -36, 12]) difference() { rbox_v([30, 18, 22], 3); translate([0,0,4]) rbox_v([25, 13, 22], 2); }
}
module crb_bague() translate(CRB_M + [0, 0, 6]) difference() {
    translate([0, 0, -8]) cylinder(r=78, h=15, $fn=fn_mid); translate([0,0,-10]) cylinder(r=62, h=20, $fn=fn_mid);
    for (a=[0:45:315]) rotate(a) translate([78, 0, 3.5]) cube([6, 8, 9], center=true);
    translate([0, 0, -9]) cylinder(r=74.2, h=9, $fn=fn_mid);                                  // filetage sur le col
}

// ============================================================ SOUPAPE DE VENTILATION (anti-retournement)
module crb_soupape_ventilation() translate(CRB_RV + [0, 0, 1]) {
    cylinder(r=24, h=6, $fn=40); translate([0,0,6-eps]) cylinder(r=16, h=18, $fn=36);
    translate([0, 0, 16]) rotate([0, 90, 0]) { cylinder(r=4.4, h=34, $fn=16); }
}

// ============================================================ TUYAU DE REMPLISSAGE + MANCHON + BOUCHON
module crb_manchon() translate([-277, -300, CRB_ZN]) rotate([0, 90, 0]) {
    difference() { cylinder(r=37, h=50, $fn=48); translate([0,0,-1]) cylinder(r=33, h=52, $fn=48); }
    for (z=[8, 42]) translate([0, 0, z]) difference() { cylinder(r=39.5, h=8, center=true, $fn=48); cylinder(r=37, h=9, center=true, $fn=48); }
}

// ####################################################################### LA VUE (cc_*)
// Réservoir, carburant et filtre à charbon actif : outils/circuit_carburant_formes.py (mêmes cotes).
include <circuit_carburant_formes.scad>
CC_M  = [0, -215];                  // axe du module
CC_RV = [120, 215];                 // soupape de ventilation
CC_CX = 125;                        // milieu de la console latérale
CC_FD = [0, -0.62, 0.785];          // axe de la tête de remplissage
CC_FP = [-470, -520, 330];          // base de la tête de remplissage
CC_ZL = 118;                        // hauteur des conduites
CC_YA = -195; CC_YB = -275;         // les deux conduites

module cc_tour(P, fn=56) rotate_extrude($fn=fn) polygon(P);
module cc_anneau(R, r, h, fn=64) difference() { cylinder(r=R, h=h, $fn=fn); translate([0,0,-1]) cylinder(r=r, h=h+2, $fn=fn); }
module cc_sur_goulotte(z=0) translate(CC_FP) rotate([38.3, 0, 0]) translate([0,0,z]) children();
module cc_vis(l, r=4, s=13, h=7) {   // tête à embase sous z = 0, tige vers le haut
    translate([0,0,-2]) cc_tour([[0,0],[s*0.8,0],[s*0.8,1.2],[s*0.7,2],[0,2]], 40);
    translate([0,0,-2-h]) intersection() { hex(s, h+0.01); cc_tour([[0,0],[s*0.47,0],[s*0.62,1.6],[s*0.62,h+0.01],[0,h+0.01]], 36); }
    translate([0,0,-0.01]) cc_tour([[0,0],[r,0],[r,l-1.2],[r-1.1,l],[0,l]], 24);
}
// embout mâle à bourrelet, axe z, base en z = 0
module cc_embout(l=26, r=3.95) cc_tour([[r-1.3,0],[r+1.6,0],[r+0.6,1.2],[r,1.8],[r,l-12],[r+0.9,l-11],[r+0.9,l-9.4],[r,l-8.6],[r,l-1.4],[r-0.9,l],[r-1.3,l]], 32);
// raccord rapide droit : ouverture en z = 0, tube en z = 38
module cc_rac(r=4) difference() {
    union() {
        cc_tour([[0,0],[8.2,0],[9,0.8],[9,4.6],[7.9,5.6],[7.9,20],[7,22],[7,26],[r+1.5,28],[r+1.5,30.6],[r+0.5,31.2],[r+1.5,33.4],[r+0.5,34],[r+1.3,37.4],[r+0.3,38],[0,38]], 36);
        for (a=[0,180]) rotate(a) translate([0,8,20]) rbox([7,2.4,7], 1, 8);
    }
    translate([0,0,-1]) cylinder(r=r+1.05, h=24, $fn=32);
    translate([0,0,22]) cylinder(r=r-1, h=20, $fn=24);
    translate([0,0,10]) cube([30,9.4,9], center=true);             // passage du verrou
}
module cc_ver(r=4) translate([0,0,10]) {                          // verrou à deux touches
    for (a=[0,180]) rotate(a) { translate([10.4,0,0]) rbox([4,11,10], 1.3, 10); translate([7.4,0,0]) difference() { cube([4,8.6,7.6], center=true); translate([-7.4,0,0]) cylinder(r=r+1.6, h=12, center=true, $fn=32); } 
        for (z=[-2.4,0,2.4]) translate([12.4,0,z]) cube([0.7,8,1.1], center=true); }
}
// raccord rapide coudé : ouverture en z = 0, tube vers +X en z = 26
module cc_racc(r=4) {
    difference() {
        union() {
            cc_tour([[0,0],[8.2,0],[9,0.8],[9,4.6],[7.9,5.6],[7.9,20],[7.4,31],[6,33.4],[0,34]], 36);
            translate([0,0,26]) rotate([0,90,0]) cc_tour([[0,0],[6.6,0],[6.6,10],[r+1.5,12],[r+1.5,15],[r+0.5,15.6],[r+1.5,18],[r+0.5,18.6],[r+1.3,22],[r+0.3,22.6],[0,22.6]], 32);
        }
        translate([0,0,-1]) cylinder(r=r+1.05, h=24, $fn=32);
        translate([0,0,10]) cube([30,9.4,9], center=true);
    }
}
// connecteur électrique : socle ouvert vers +z
module cc_prise(w=22, d=13, h=17, n=2) {
    difference() { rbox_v([w,d,2*h], 2.6); translate([0,0,-h]) cube([2*w,2*d,2*h], center=true); translate([0,0,h/2+3]) rbox_v([w-3.4,d-3.4,h], 1.6); }
    for (k=[0:n-1]) translate([(k-(n-1)/2)*(w-8)/max(n-1,1), 0, 6]) cube([1.8,0.8,9], center=true);
    translate([0,d/2+0.8,h-6]) cube([5,2.4,3], center=true);
}

// ======================================================= RÉSERVOIR
module cc_reservoir() cc_m_reservoir();
module cc_reservoir_col() translate([CC_M[0],CC_M[1],0]) {          // cercle d'acier surmoulé à huit crochets
    translate([0,0,112]) cc_anneau(86, 64.5, 1.4, 96);
    for (k=[0:7]) rotate(k*45+10) { translate([82.4,0,112]) translate([0,0,8]) cube([2.4,20,15], center=true);
        translate([79,0,126.6]) cube([9.2,20,2.2], center=true); }
}
module cc_plaque() difference() {                                    // chicane ajourée, plan YZ
    rotate([90,0,90]) linear_extrude(height=3, center=true) difference() {
        offset(r=16) offset(delta=-16) translate([112,-84]) square([222,150]);
        for (y=[145,190,235,280], z=[-50,-8,34]) translate([y+((z==-8)?12:0), z]) circle(z==-8 ? 12 : 15, $fn=28);
    }
}
module cc_chicanes() {
    cc_plaque();
    translate([-64,215,-9]) rotate([90,0,0]) linear_extrude(height=3, center=true) difference() { offset(r=14) offset(delta=-14) square([125,150], center=true); for (x=[-34,4,40], z=[-46,0,46]) translate([x,z]) circle(13, $fn=28); }
    for (p=[[0,130],[0,318],[-110,215]]) translate([p[0],p[1],-94.6]) { cylinder(r1=9, r2=6, h=11.4, $fn=28); }
}
module cc_carburant() cc_m_carburant();

// ======================================================= MODULE : platine, puits, pompe, jauge
module cc_au_module(z=0) translate([CC_M[0],CC_M[1],z]) children();
module cc_platine_base() difference() {
    union() {
        translate([0,0,116]) cc_tour([[0,0],[67,0],[67,4],[51,4.4],[50,9],[47,11],[0,11]], 96);
        translate([0,0,101]) cc_anneau(55.6, 52.6, 15.1, 96);
        for (a=[0:30:330]) rotate(a) translate([33,-0.9,126.5]) cube([13,1.8,3]);
        translate([-22,0,126]) rbox_v([30,38,10], 4);
        for (a=[90,270]) rotate(a) translate([34,0,96]) cylinder(r=6.4, h=21, $fn=32);
    }
    for (k=[0:2]) rotate(120*k+60) translate([67.5,0,118]) cylinder(r=1.8, h=10, center=true, $fn=16);
}
module cc_platine_essence() cc_au_module() {
    cc_platine_base();
    translate([-22,0,130.6]) rotate(90) cc_prise(30, 18, 17, 4);
    translate([22,20,126.9]) cc_embout(26);
    translate([22,20,98]) cc_tour([[2.6,0],[4,0],[4.8,3],[4,3.4],[4.8,7],[4,7.4],[5,18.2],[2.6,18.2]], 28);
}
module cc_platine_diesel() cc_au_module() {
    cc_platine_base();
    translate([-22,0,130.6]) rotate(90) cc_prise(30, 18, 17, 4);
    for (y=[-20,20]) { translate([22,y,126.9]) cc_embout(26); translate([22,y,98]) cc_tour([[2.6,0],[4,0],[4.8,3],[4,3.4],[4.8,7],[4,7.4],[5,18.2],[2.6,18.2]], 28); }
}
module cc_colonnes() cc_au_module() for (s=[-1,1]) translate([0,s*34,0]) { translate([0,0,30]) cylinder(r=3, h=72, $fn=24); }
module cc_col_ressorts() cc_au_module() for (s=[-1,1]) translate([0,s*34,70.6]) ressort(5, 0.7, 6, 25, 16, 6);
// puits : le fond porte la crépine, deux guides reçoivent les colonnes
module cc_puits() cc_au_module() difference() {
    union() {
        translate([0,0,-91]) cc_tour([[0,0],[46,0],[49,3],[49,155],[50.4,156],[50.4,159],[49,160],[46.6,160],[46.6,3],[0,2.4]], 88);
        for (s=[-1,1]) translate([0,s*34,-86]) { cylinder(r=5.4, h=156, $fn=28); translate([0,s*8,78]) cube([5,10,150], center=true); }
        translate([-52,0,-10]) cube([8,26,62], center=true);                 // glissière de la jauge
    }
    for (s=[-1,1]) translate([0,s*34,-84]) cylinder(r=3.15, h=170, $fn=24);
    for (y=[-14.6,14.6]) translate([-54.6,y,-10]) cube([3,4,64], center=true);
    for (a=[45,135,225,315]) rotate(a) translate([47,0,52]) rotate([0,90,0]) cylinder(r=6, h=12, center=true, $fn=28);   // trop-plein
}
module cc_crepine() cc_au_module() {
    difference() { translate([0,0,-99.3]) linear_extrude(height=6.7) offset(r=12) offset(delta=-12) square([88,62], center=true);
        for (x=[-34:8.5:34]) translate([x,0,-99.6]) cube([1.4,52,2], center=true); }
    translate([0,0,-93]) cylinder(r=9, h=2.2, $fn=32);
}
module cc_pompe() cc_au_module() translate([10,0,0]) {        // corps serti, connecteur en tête
    translate([0,0,-86]) cc_tour([[0,0],[9,0],[9,5],[18.5,6],[19.4,8],[19.4,86],[18.4,88],[18.4,90],[16,92],[0,92]], 64);
}
module cc_pompe_plastique() cc_au_module() translate([10,0,0]) {
    translate([0,0,5.9]) cc_tour([[0,0],[16,0],[16,5],[12,8],[0,8]], 48);
    translate([-6,8,12]) cube([14,7,9], center=true);
    translate([6,0,13]) cc_embout(16, 4);
    translate([0,0,-60]) cc_anneau(24, 19.5, 26, 56);
    for (a=[30:60:330]) rotate(a) translate([26.5,0,-47]) cube([7,3,24], center=true);
}
module cc_filtre_puits() cc_au_module() translate([-26,0,-40]) {      // filtre fin et régulateur du circuit sans retour
    difference() { linear_extrude(height=70, center=true) offset(r=5) offset(delta=-5) square([17,46], center=true); for (z=[-26:6.5:26]) translate([-9,0,z]) cube([1.6,40,2.6], center=true); }
    translate([0,0,34.9]) cc_tour([[0,0],[9.6,0],[9.6,8],[8.4,9],[8.4,17],[6,18.4],[0,18.4]], 40);
}
module cc_ejecteur() cc_au_module() translate([-24,0,-80]) { rotate([0,90,90]) cc_tour([[0,-24],[5,-24],[5,-10],[3.4,-6],[3.4,8],[5.4,22],[0,22]], 28); translate([0,-18,0]) cylinder(r=4, h=50, $fn=24); }
function cc_annele(P, r, d) = [for (i=[0:len(P)-1]) i%2==0 ? r : r-d];
CC_TI1 = crb_bez([16,-215,29],[16,-215,75],[22,-195,60],[22,-195,99],34);
module cc_tube_essence() crb_poly([crb_mesh(CC_TI1, cc_annele(CC_TI1,5.6,0.9), 0, 14)]);
CC_TI2 = crb_bez([16,-215,29],[16,-215,75],[22,-235,60],[22,-235,99],34);
CC_TI3 = crb_join([crb_bez([22,-195,99],[22,-195,60],[-4,-192,70],[-24,-200,30],24), crb_line([-24,-200,30],[-24,-203,-30],10)]);
module cc_tube_diesel() crb_poly([crb_mesh(CC_TI2, cc_annele(CC_TI2,5.6,0.9), 0, 14), crb_mesh(CC_TI3, cc_annele(CC_TI3,5.4,0.9), 0, 14)]);
module cc_fils() crb_poly([for (k=[-1,1]) crb_mesh(crb_bez([4,-207+2.6*k,18],[4,-200+3*k,60],[-22,-215+5*k,60],[-22,-215+5*k,115.6],16), 1.1, 0, 8)]);
module cc_jauge() cc_au_module() {
    difference() { translate([-58.6,0,-10]) rbox([5,24,52], 1.4, 10); translate([-61.4,0,-4]) rbox([2,18,30], 0.6, 8); }
    translate([-61.8,0,-24]) rotate([0,-90,0]) cylinder(r=5, h=3.4, $fn=28);
}
module cc_jauge_piste() cc_au_module() translate([-60.8,0,-4]) for (k=[-3:3]) translate([0,0,k*3.6]) cube([0.8,15,1.6], center=true);
CC_LEV = [[-63.6,-215,-24],[-66,-214,-24],[-70,-210,-26],[-100,-180,-36],[-140,-150,-43.5],[-158,-140,-44],[-176,-140,-44]];
module cc_jauge_levier() pipe(CC_LEV, 1.3, 10);
module cc_flotteur() translate([-166,-140,-41]) difference() { rbox([28,46,17], 4, 12); translate([0,0,-3]) rotate([0,90,0]) cylinder(r=1.4, h=40, center=true, $fn=14); }
CC_TT = crb_join([crb_bez([-20,-163.5,44],[-20,-120,50],[-40,-60,72],[-52,0,72],26), crb_bez([-52,0,72],[-68,70,72],[-150,110,60],[-150,140,-20],34), crb_line([-150,140,-20],[-150,140,-82],20)]);
module cc_transfert() crb_poly([crb_mesh(CC_TT, cc_annele(CC_TT,5.4,1), 0, 14)]);
module cc_transfert_crepine() translate([-150,140,0]) { translate([0,0,-94.3]) linear_extrude(height=8) offset(r=7) offset(delta=-7) square([40,48], center=true); translate([0,0,-87]) cylinder(r=7.6, h=9, $fn=28); }
module cc_joint() cc_au_module(114.7) rotate_extrude($fn=96) translate([60.6,0]) scale([1.5,1]) circle(1.35, $fn=16);
module cc_bague() cc_au_module() difference() {
    union() {
        translate([0,0,120.4]) cc_tour([[53,0],[79.6,0],[79.6,4.6],[78,4.6],[77.4,2],[60,2],[55,5.6],[53.4,5.2]], 120);
        for (k=[0:15]) rotate(k*22.5) translate([68.4,0,122.4]) rbox([13,5,4], 1.4, 8);
    }
    for (k=[0:7]) rotate(k*45+33) translate([79,0,122]) cube([9,21,14], center=true);         // passages des crochets
    for (k=[0:7]) rotate(k*45+10) translate([78.8,0,124.6]) cube([8.4,22,4.6], center=true);
}

// ======================================================= SANGLES : crochet arrière, vis avant
function cc_arc(c, r, a0, a1, n=10) = [for (i=[0:n]) let(a=a0+(a1-a0)*i/n) c+r*[cos(a),sin(a)]];
function cc_sangle_xz(b, z0) = concat([[-296,87],[-296,97],[-289,99],[-283,95],[-283,86]], cc_arc([-b-19,78],16,0,-1,1), [[-b-3,70],[-b-3,16],[-b-9,6],[-b-9,-12],[-b-3,-22],[-b-3,z0+38]],
    cc_arc([-b+38,z0+38],41,180,270), cc_arc([b-38,z0+38],41,270,360), [[b+3,z0+38],[b+3,-22],[b+9,-12],[b+9,6],[b+3,16],[b+3,46]], cc_arc([b+13,46],10,180,90,8), [[b+66,56]]);
module cc_ruban(P, e) { for (i=[0:len(P)-2]) hull() { translate(P[i]) circle(e, $fn=12); translate(P[i+1]) circle(e, $fn=12); } }
module cc_sangle(y, b, z0) translate([0,y,0]) rotate([90,0,0]) difference() {
    union() {
        linear_extrude(height=36, center=true) cc_ruban(cc_sangle_xz(b,z0), 0.9);
        linear_extrude(height=13, center=true) translate([0,-1.5]) cc_ruban([for (p=cc_sangle_xz(b,z0)) if (p[1]<=z0+1 ) p], 0.9);
    }
    translate([b+45,56,0]) rotate([90,0,0]) cylinder(r=5, h=20, center=true, $fn=28);
}
module cc_sangles() { cc_sangle(-225, 240, -105); cc_sangle(225, 240, -100); }
module cc_patins() for (s=[[-225,-105],[225,-100]], x=[-140,0,140]) translate([x,s[0],s[1]-1.05]) rbox([56,34,2], 0.9, 8);
module cc_sangles_vis() for (y=[-225,225]) translate([285,y,55]) cc_vis(26, 4.2, 13, 8);

// ======================================================= SOUPAPE DE VENTILATION
module cc_soupape() translate([CC_RV[0],CC_RV[1],0]) {
    translate([0,0,111.2]) cc_tour([[0,0],[25,0],[25,3],[23.6,4.4],[17,4.6],[16,18],[13,21],[0,21.6]], 64);
    for (a=[0:45:315]) rotate(a) translate([16,-1,114]) cube([7,2,6]);
    translate([0,0,74]) difference() { cylinder(r=16.8, h=37.1, $fn=56); translate([0,0,-1]) cylinder(r=14.6, h=34, $fn=48); for (a=[0:45:135]) rotate(a) translate([0,0,14]) cube([50,6,18], center=true); }
    translate([0,-12,124]) rotate([90,0,0]) cc_embout(30);
}
module cc_soupape_flotteur() translate([CC_RV[0],CC_RV[1],76]) cc_tour([[0,0],[13.6,0],[14,1],[14,20],[9,24],[3,27],[0,28]], 48);

// ======================================================= GOULOTTE, MANCHON, DÉTROMPEURS, BOUCHON
CC_FA = CC_FP;
CC_NECK = crb_join([crb_line([-287,-300,20],[-345,-300,20],3), crb_bez([-345,-300,20],[-450,-300,20],CC_FA-150*crb_u(CC_FD),CC_FA+2*crb_u(CC_FD),24)]);
module cc_goulotte() {
    crb_poly([crb_mesh(CC_NECK, [for (i=[0:len(CC_NECK)-1]) i==1 ? 26.6 : 25], 1.6, 48)]);
    cc_sur_goulotte() difference() {
        cc_tour([[0,0],[25,0],[27,3],[34,16],[34,46],[45,48],[46,49],[46,51.4],[45,52.4],[30.6,52.4],[0,52.4]], 80);
        translate([0,0,-1]) cylinder(r=23.4, h=60, $fn=56);
        translate([0,0,14]) cylinder(r=30.6, h=60, $fn=72);
        for (a=[45,165,285]) rotate(a) translate([40,0,45]) cylinder(r=2.8, h=12, $fn=20);
    }
}
CC_TA = crb_join([crb_line([-198,-318,152],[-206,-318,152],1), crb_bez([-206,-318,152],[-330,-318,152],[-430,-420,190],[-438,-486,288],22)]);
module cc_goulotte_air() crb_poly([crb_mesh(CC_TA, 5, 1.2, 16)]);
module cc_goulotte_embout() translate([-176,-318,112]) cc_embout(26);
module cc_goulotte_raccord() translate([-176,-318,126]) rotate(180) cc_racc();
module cc_goulotte_verrou() translate([-176,-318,126]) rotate(180) cc_ver();
module cc_manchon() translate([-237,-300,20]) rotate([0,-90,0]) cc_tour([[30.05,8],[34.4,8],[34.4,74],[25.05,74],[25.05,56],[26.7,55],[26.7,48],[30.05,46]], 64);
module cc_colliers() for (x=[-258,-302]) translate([x,-300,20]) rotate([0,-90,0]) {
    cc_anneau(35.4, 34.45, 10, 72); translate([0,-39,5]) { rbox([13,9,11], 1.4, 10); rotate([0,90,0]) translate([0,0,6]) cylinder(r=3.6, h=8, $fn=24); }
}
module cc_detr_ess() cc_sur_goulotte() difference() {          // volet et passage étroit
    translate([0,0,14.1]) cc_tour([[11,0],[30.4,0],[30.4,3],[29,3.4],[29,16],[25,16],[13,6],[11,5]], 72);
    for (a=[0:60:300]) rotate(a) translate([22,0,14]) cylinder(r=2.4, h=30, center=true, $fn=16);
}
module cc_detr_ess_volet() cc_sur_goulotte(13) { translate([0,0,0]) cylinder(r=11.6, h=1.05, $fn=48); translate([-13,0,-1]) rotate([90,0,0]) cylinder(r=1.7, h=16, center=true, $fn=16); }
module cc_detr_die() cc_sur_goulotte() difference() {          // deux languettes écartées seulement par un gros pistolet
    union() { translate([0,0,14.1]) cc_tour([[13,0],[30.4,0],[30.4,20],[27,21.6],[24,21.6],[13,12]], 72); }
    for (s=[0,180]) rotate(s) translate([20,0,30]) cube([22,13,26], center=true);
}
module cc_detr_die_languettes() cc_sur_goulotte() for (s=[0,180]) rotate(s) { translate([19.5,0,17.4]) rbox([14,11,6], 1.6, 10); translate([24.4,0,26]) rbox([3,11,17], 1.2, 10); }
module cc_detr_die_volet() cc_sur_goulotte(12.9) { cylinder(r=13.4, h=1.15, $fn=48); translate([0,-15,-0.8]) rotate([0,90,0]) cylinder(r=1.7, h=18, center=true, $fn=16); }
module cc_bouchon() cc_sur_goulotte(54.6) {
    difference() {
        union() { translate([0,0,-16]) cc_tour([[20,0],[27,0],[27,13],[30,14],[30,16],[41,16],[43,18],[43,24],[41,27],[36,28.6],[0,28.6],[0,24],[20,14]], 80);
            for (a=[0:15:345]) rotate(a) translate([42.4,0,5.4]) cylinder(r=1.4, h=6, center=true, $fn=10);
            hull() { translate([0,0,12.4]) rbox([66,15,2], 0.9, 10); translate([0,0,28]) rbox([58,9,4], 1.9, 12); } }
    }
    for (a=[0,120,240]) rotate(a) translate([27.6,0,-12]) cube([3.4,9,3], center=true);
}
module cc_bouchon_joint() cc_sur_goulotte(53.55) rotate_extrude($fn=80) translate([33,0]) circle(1.1, $fn=14);
module cc_bouchon_cordon() cc_sur_goulotte() crb_poly([crb_mesh(crb_bez([43,0,60],[66,0,66],[78,0,30],[47.4,0,40],18), 1.6, 0, 10)]);

// ======================================================= CONSOLE LATÉRALE (réservoir)
module cc_console() translate([CC_CX,-370.2,-2]) rotate([90,0,0]) {
    linear_extrude(height=4) difference() { rrect(176,128,8); for (x=[-66:22:66], y=[-44:22:44]) translate([x,y]) rrect(17,17,2.5); }
    for (x=[-72,72]) translate([x,0,6]) rbox([10,120,6], 1.4, 10);
    for (p=[[-60,40],[60,40],[0,-44]]) translate([p[0],p[1],4]) cylinder(r=5, h=3, $fn=24);
}

// ======================================================= ESSENCE ET HYBRIDE : filtre à charbon actif, vapeurs, purge
CC_CT = [120,-434]; CC_CPU = [186,-434]; CC_CAT = [62,-434];
module cc_can_corps() cc_m_canister();
module cc_can_couvercle() cc_m_couvercle();
module cc_can_embouts() for (p=[CC_CT,CC_CPU,CC_CAT]) translate([p[0],p[1],66.9]) cc_embout(26);
module cc_can_agrafes() for (x=[-70,-25,25,70], s=[-1,1]) translate([CC_CX+x,-434+s*53.7,47.5]) { rbox([12,2,15], 0.8, 8); for (z=[-6.8,6.8]) translate([0,-s*2,z]) rbox([12,6,1.6], 0.7, 8); }
CC_V0 = [120,161]; CC_ZV = 124;                   // départ du tube après le raccord de la soupape
function cc_vap(y0) = crb_join([crb_line([120,y0,CC_ZV],[120,-60,CC_ZV],2), crb_bez([120,-60,CC_ZV],[120,-150,CC_ZV],[120,-220,134],[120,-310,134],10), crb_bez([120,-310,134],[120,-390,134],[120,-434,152],[120,-434,112],16)]);
module cc_vap_ess() crb_poly([crb_mesh(cc_vap(145), 5, 1.2, 18)]);
module cc_vap_hyb() crb_poly([crb_mesh(cc_vap(-12), 5, 1.2, 18), crb_mesh(crb_line([120,145,CC_ZV],[120,120,CC_ZV],2), 5, 1.2, 18)]);
module cc_vap_r(f) { translate([120,183,CC_ZV]) rotate([90,0,0]) rotate(90) children(f); translate([CC_CT[0],CC_CT[1],74]) children(f); }
module cc_vap_rac() cc_vap_r(0) cc_rac();
module cc_vap_ver() cc_vap_r(0) cc_ver();
module cc_vap_rac_h() translate([120,26,CC_ZV]) rotate([90,0,0]) rotate(90) cc_rac();
module cc_vap_ver_h() translate([120,26,CC_ZV]) rotate([90,0,0]) rotate(90) cc_ver();
module cc_atm() translate([CC_CAT[0],CC_CAT[1],70]) {            // prise d'air filtrée (essence)
    cc_tour([[4.1,0],[8,0],[8,16],[16,20],[17,22],[17,40],[15,43],[0,44],[0,24],[4.1,20]], 48);
    for (a=[0:20:340]) rotate(a) translate([17,0,31]) cube([1.8,2,15], center=true);
}
// hybride rechargeable : module de contrôle d'étanchéité à la place de la prise d'air
module cc_fuite_corps() translate([CC_CAT[0]-8,CC_CAT[1],0]) {
    translate([8,0,70]) cc_tour([[4.1,0],[8,0],[9,20],[4.1,20]], 40);
    translate([0,0,103]) rbox([62,54,28], 5, 16);
    translate([0,8,116]) cc_tour([[0,0],[17,0],[17,12],[14,15],[0,15]], 48);
    translate([-30,-14,103]) rotate([0,-90,0]) rotate(90) cc_prise(20, 13, 14, 3);
    translate([14,-15,116]) cc_tour([[3,0],[7,0],[7,8],[9,9],[9,16],[3,16]], 36);
}
module cc_fuite_vis() translate([CC_CAT[0]-8,CC_CAT[1],0]) for (p=[[-24,20],[24,-20],[-24,-20],[24,20]]) translate([p[0],p[1],116.8]) cc_tour([[0,0],[4,0],[4,2],[3,3],[0,3]], 24);
module cc_isolement() translate([120,60,0]) {                      // électrovanne entre réservoir et filtre
    translate([0,0,CC_ZV]) rbox([34,58,24], 4, 14);
    translate([0,0,112]) rbox([64,30,4], 1.6, 10);
    translate([0,4,135]) cc_tour([[0,0],[15,0],[15,24],[13,27],[0,27]], 48);
    translate([-13,4,150]) rotate([0,-90,0]) rotate(90) cc_prise(18, 13, 15, 2);
    translate([0,-28,CC_ZV]) rotate([90,0,0]) cc_embout(26);
    translate([0,28,CC_ZV]) rotate([-90,0,0]) cc_embout(30);
}
module cc_isolement_socle() for (x=[-25,25]) translate([120+x,60,107]) cylinder(r=6, h=3.1, $fn=28);
module cc_isolement_vis() for (x=[-25,25]) translate([120+x,60,114]) { cc_tour([[0,0],[6.4,0],[6.4,1.2],[4.6,1.6],[4.4,5],[0,5.4]], 32); }
module cc_capteur_pr() translate([-20,215,2.6]) {
    translate([0,0,107.6]) cc_tour([[0,0],[13,0],[13,2],[9,3],[9,8],[0,8]], 40);
    translate([0,0,121]) rbox([32,22,13], 2.6, 12);
    translate([17,0,121]) rotate([0,90,0]) rotate(90) cc_prise(17, 12, 14, 3);
}
CC_XF = 700;
function cc_ligneB(p, x1) = crb_join([crb_bez([p[0],p[1],112],[p[0],p[1],150],[215,CC_YB,CC_ZL],[290,CC_YB,CC_ZL],20), crb_line([290,CC_YB,CC_ZL],[x1,CC_YB,CC_ZL],2)]);
CC_LA = crb_join([crb_line([44,CC_YA,153],[60,CC_YA,153],1), crb_bez([60,CC_YA,153],[170,CC_YA,153],[200,CC_YA,CC_ZL],[285,CC_YA,CC_ZL],16)]);
module cc_l_aller_ess() crb_poly([crb_mesh(concat(CC_LA,[[CC_XF-38,CC_YA,CC_ZL]]), 4, 1, 16)]);
module cc_l_purge() crb_poly([crb_mesh(cc_ligneB(CC_CPU, CC_XF-38), 5, 1.2, 18)]);
module cc_tete(x, y) translate([x,y,CC_ZL]) rotate([0,-90,0]) children();
module cc_l_rac_ess() { translate([22,CC_YA,127]) cc_racc(); translate([CC_CPU[0],CC_CPU[1],74]) cc_rac(); cc_tete(CC_XF,CC_YA) cc_rac(); cc_tete(CC_XF,CC_YB) cc_rac(); }
module cc_l_ver_ess() { translate([22,CC_YA,127]) cc_ver(); translate([CC_CPU[0],CC_CPU[1],74]) cc_ver(); cc_tete(CC_XF,CC_YA) cc_ver(); cc_tete(CC_XF,CC_YB) cc_ver(); }
module cc_l_clips() for (x=[300,575]) translate([x,0,0]) difference() {      // clips à deux tubes, vissés sur la traverse et le longeron
    union() { translate([0,-235,x==300?107.4:112]) rbox([16,104,7], 1.6, 10); for (y=[CC_YA,CC_YB]) translate([0,y,CC_ZL]) rbox([16,16,17], 3, 12); if (x>300) translate([0,-321,106]) rbox([16,26,3.8], 1.4, 8); if (x>300) translate([0,-294,109]) rbox([16,40,5], 1.4, 8); }
    for (y=[CC_YA,CC_YB]) { translate([0,y,CC_ZL]) rotate([0,90,0]) cylinder(r=y==CC_YA?4.1:5.1, h=30, center=true, $fn=28); translate([0,y,CC_ZL+9]) cube([30,6,12], center=true); }
}
module cc_purge_corps() translate([CC_XF-25,CC_YB,CC_ZL]) rotate([0,90,0]) {
    cc_embout(28);
    translate([0,0,26]) cc_tour([[0,0],[13,0],[17,4],[17,20],[19,21],[19,48],[17,50],[12,56],[0,56]], 56);
    translate([0,0,81.9]) cc_embout(26, 5);
    translate([-18,0,60]) rotate([0,-90,0]) cc_prise(20, 14, 18, 2);
    translate([0,18,50]) rbox([14,8,20], 1.6, 10);
}
module cc_purge_fleche() translate([CC_XF+25,CC_YB-18.6,CC_ZL-2]) rotate([90,0,0]) linear_extrude(height=1.2) polygon([[-12,-2.4],[4,-2.4],[4,-6],[14,0],[4,6],[4,2.4],[-12,2.4]]);
module cc_purge_durite() crb_poly([crb_mesh(crb_bez([CC_XF+66,CC_YB,CC_ZL],[CC_XF+120,CC_YB,CC_ZL],[CC_XF+120,CC_YB,CC_ZL+30],[CC_XF+126,CC_YB,CC_ZL+84],16), 8, 2.8, 20)]);
module cc_purge_collier() translate([CC_XF+72,CC_YB,CC_ZL]) rotate([0,90,0]) { cc_anneau(9, 8.05, 6, 40); translate([-11,0,3]) rbox([5,8,6], 1, 8); }

// ======================================================= DIESEL : filtre à gazole, réchauffeur, capteur d'eau, retour et refroidisseur
CC_FC = [CC_CX,-440];                                 // axe du filtre
module cc_filtre_axe(z=0) translate([CC_FC[0],CC_FC[1],z]) children();
module cc_filtre_boitier() difference() {
    union() {
        cc_filtre_axe(-94) cc_tour([[0,0],[15,0],[17,2],[34,14],[45,24],[47,28],[47,122],[50.6,124],[50.6,132],[0,132]], 96);
        translate([CC_CX,-389,-10]) rbox([110,6,100], 2, 10);
        for (x=[-34,34]) translate([CC_CX+x,-398,-10]) rbox([6,24,92], 2, 10);
        for (x=[-72,72]) translate([CC_CX+x,-383.6,-10]) difference() { rbox([20,8,86], 2, 10); translate([0,5,0]) cube([11,6,130], center=true); }
        for (x=[-60,60]) translate([CC_CX+x,-388,-10]) rbox([24,6,60], 2, 10);
    }
    cc_filtre_axe(-94) cc_tour([[0,16],[14,16],[33,18],[42.6,27],[43.4,30],[43.4,133],[0,133]], 80);
    cc_filtre_axe(-100) cylinder(r=8.2, h=30, $fn=36);
}
module cc_filtre_element() cc_filtre_axe(-62) {                     // papier plissé
    linear_extrude(height=88) difference() { polygon([for (k=[0:119]) let(r=k%2==0 ? 40 : 29) r*[cos(3*k),sin(3*k)]]); circle(17, $fn=48); }
}
module cc_filtre_flasques() cc_filtre_axe() { for (z=[-65,26]) translate([0,0,z]) cc_anneau(41, 17, 3.1, 72); translate([0,0,-62]) difference() { cylinder(r=17.4, h=88, $fn=48); translate([0,0,-1]) cylinder(r=15.6, h=90, $fn=48); for (z=[8:13:80], a=[0:45:135]) translate([0,0,z]) rotate(a) cube([50,6,6], center=true); } }
module cc_filtre_joint() cc_filtre_axe(33.6) rotate_extrude($fn=80) translate([41.6,0]) circle(1.7, $fn=14);
module cc_filtre_couvercle() cc_filtre_axe() difference() {
    union() {
        translate([0,0,31]) cc_anneau(43, 38, 8, 80);
        translate([0,0,38.2]) cc_tour([[0,0],[51,0],[52,1],[52,9],[50,11],[44,12],[42,19],[38,22],[0,22]], 96);
        for (a=[0:20:340]) rotate(a) translate([51.6,0,43]) rbox([5,8,8], 1.4, 8);
        for (s=[-1,1]) translate([s*34,6,59.5]) { cylinder(r1=9, r2=7.6, h=7.6, $fn=32); translate([0,0,7.5]) cc_embout(24); }
        translate([0,-31,59]) cc_tour([[0,0],[7,0],[7,4],[0,4]], 32);
    }
    translate([0,0,30]) cylinder(r=11.6, h=40, $fn=40);
    translate([0,0,31.8]) cc_anneau(47, 39.8, 3.6, 80);                  // gorge du joint
}
module cc_filtre_purge_air() cc_filtre_axe() translate([0,-31,62.9]) { cc_tour([[0,0],[5,0],[5,1.4],[0,1.4]], 28); translate([0,0,1.3]) hex(8, 5); }
module cc_rechauffeur() cc_filtre_axe() {
    translate([0,0,60.2]) rbox_v([30,30,0.1], 5);
    translate([0,0,60.1]) linear_extrude(height=9) rrect(32,34,6);
    translate([0,0,69]) cc_prise(24, 16, 18, 2);
    translate([0,0,40]) cylinder(r=11.4, h=20.2, $fn=40);
}
module cc_rechauffeur_barreau() cc_filtre_axe(-30) { cylinder(r=5, h=70.1, $fn=28); for (k=[0:9]) translate([0,0,3+k*6.6]) cylinder(r=8.6, h=1.6, $fn=32); }
module cc_rechauffeur_vis() cc_filtre_axe(69) for (p=[[-13,-13.6],[13,13.6]]) translate([p[0],p[1],0]) cc_tour([[0,0],[2.8,0],[2.8,2],[2,2.8],[0,2.8]], 20);
module cc_capteur_eau() cc_filtre_axe() {
    translate([0,0,-101]) cc_tour([[0,0],[13,0],[14,1],[14,6.8],[8,6.9],[8,20],[0,20]], 48);
    for (a=[0:30:330]) rotate(a) translate([14,0,-97.4]) cylinder(r=1.6, h=6, center=true, $fn=10);
    translate([0,0,-101]) mirror([0,0,1]) cc_prise(17, 12, 14, 2);
}
module cc_capteur_eau_sondes() cc_filtre_axe(-81.1) for (s=[-1,1]) translate([s*3.6,0,0]) cylinder(r=1.1, h=15, $fn=14);
module cc_capteur_eau_joint() cc_filtre_axe(-94.6) rotate_extrude($fn=48) translate([10.6,0]) circle(0.6, $fn=12);
module cc_purge_eau() cc_filtre_axe(-86) rotate(-50) translate([24,0,0]) rotate([0,115,0]) { cc_tour([[0,-2],[4,-2],[4,8],[8,8],[8,13],[4,14],[3.4,24],[0,24]], 32); for (a=[0:45:315]) rotate(a) translate([8,0,10.5]) cylinder(r=1.4, h=5, center=true, $fn=10); }
CC_FI = [CC_CX-34,-434]; CC_FO = [CC_CX+34,-434];
CC_L1 = crb_join([crb_line([22,-257,153],[22,-262,153],1), crb_bez([22,-262,153],[22,-370,153],[CC_FI[0],CC_FI[1],175],[CC_FI[0],CC_FI[1],109],20)]);
module cc_l_aller_die1() crb_poly([crb_mesh(CC_L1, 4, 1, 16)]);
module cc_l_aller_die2() crb_poly([crb_mesh(cc_ligneB(CC_FO, CC_XF-38), 5, 1.2, 18)]);
CC_RX0 = 366; CC_RX1 = 540;
module cc_l_retour() crb_poly([crb_mesh(concat(CC_LA,[[CC_RX0-20,CC_YA,CC_ZL]]), 4, 1, 16), crb_mesh([[CC_RX1+20,CC_YA,CC_ZL],[600,CC_YA,CC_ZL],[CC_XF-38,CC_YA,CC_ZL]], 4, 1, 16)]);
module cc_l_rac_die1() { translate([22,-235,127]) rotate(-90) cc_racc(); translate([CC_FI[0],CC_FI[1],71.4]) cc_rac(); }
module cc_l_rac_die2() { translate([22,CC_YA,127]) cc_racc(); translate([CC_FO[0],CC_FO[1],71.4]) cc_rac(); for (y=[CC_YA,CC_YB]) cc_tete(CC_XF,y) cc_rac();
    translate([CC_RX0+18,CC_YA,CC_ZL]) rotate([0,-90,0]) cc_rac(); translate([CC_RX1-18,CC_YA,CC_ZL]) rotate([0,90,0]) cc_rac(); }
module cc_l_ver_die1() { translate([22,-235,127]) rotate(-90) cc_ver(); translate([CC_FI[0],CC_FI[1],71.4]) cc_ver(); }
module cc_l_ver_die2() { translate([22,CC_YA,127]) cc_ver(); translate([CC_FO[0],CC_FO[1],71.4]) cc_ver(); for (y=[CC_YA,CC_YB]) cc_tete(CC_XF,y) cc_ver();
    translate([CC_RX0+18,CC_YA,CC_ZL]) rotate([0,-90,0]) cc_ver(); translate([CC_RX1-18,CC_YA,CC_ZL]) rotate([0,90,0]) cc_ver(); }
// refroidisseur : tube en serpentin dans des ailettes d'aluminium, sous le plancher
CC_SP = let(a=CC_RX0+28, b=CC_RX1-28, y=CC_YA) crb_join([[[CC_RX0+2,y,CC_ZL],[a,y,CC_ZL]], crb_line([a,y,CC_ZL],[b-22,y,CC_ZL],1),
    [for (t=[-90:22.5:90]) [b-22+15*cos(t), y+15+15*sin(t), CC_ZL]], [for (t=[90:22.5:270]) [a+20+0*t-15*abs(cos(t))*1, y+45-15*sin(t), CC_ZL]],
    [[b-6,y+60,CC_ZL]], [for (t=[90:-22.5:0]) [b-6+12*cos(t), y+48+12*sin(t), CC_ZL]], [[b+6,y+12,CC_ZL]], [for (t=[180:22.5:270]) [b+18+12*cos(t), y+12+12*sin(t), CC_ZL]], [[CC_RX1-2,y,CC_ZL]]]);
module cc_refroid_tube() crb_poly([crb_mesh(CC_SP, 3.95, 0, 16)]);
module cc_refroid_ailettes() for (k=[0:15]) translate([CC_RX0+44+k*4.9, CC_YA+30, CC_ZL]) difference() { cube([0.9,84,22], center=true); for (y=[-30,0,30]) translate([0,y,0]) rotate([0,90,0]) cylinder(r=4, h=4, center=true, $fn=20); }
module cc_refroid_cadre() for (y=[CC_YA-13,CC_YA+73]) translate([CC_RX0+81,y,CC_ZL-1]) difference() { rbox([96,1.8,24], 0.8, 6); }
module cc_refroid_pattes() { translate([CC_RX0+81,CC_YA+86.6,CC_ZL-9]) rbox([34,30,2.4], 1, 8); translate([CC_RX0+81,-93.3,CC_ZL-20]) rbox([34,2.4,26], 1, 8); }

// ======================================================= CONTEXTE : traverses, longerons, tablier
module cc_poutre(x0, x1, y0, y1, z0=64, z1=104) translate([(x0+x1)/2,(y0+y1)/2,(z0+z1)/2]) difference() {
    rbox([x1-x0,y1-y0,z1-z0], 5, 12); if (x1-x0 > y1-y0) cube([x1-x0+2,y1-y0-6,z1-z0-6], center=true); else cube([x1-x0-6,y1-y0+2,z1-z0-6], center=true); }
module cc_contexte() difference() {
    union() {
        cc_poutre(262,322,-372,440, 57.4, 104); cc_poutre(-325,-279.5,-372,440, 80, 116);
        cc_poutre(-420,326,440,486, 60, 112);
        cc_poutre(322,640,-342,-308); cc_poutre(322,640,-92,-58);
        translate([642,-217,130]) rotate([90,0,90]) linear_extrude(height=4, center=true) difference() { rrect(330,190,26); for (y=[CC_YA,CC_YB]) translate([y+217,CC_ZL-130]) circle(12, $fn=40); }
    }
    for (y=[-225,225]) { translate([285,y,40]) cylinder(r=4.3, h=50, $fn=24); translate([-290.5,y,88]) cube([24.6,40,30], center=true); }
}
module cc_passe_cloison() for (y=[CC_YA,CC_YB]) translate([635,y,CC_ZL]) rotate([0,90,0]) cc_tour([[y==CC_YA?4.1:5.1,0],[9,0],[14.5,4],[14.5,4.9],[11.9,4.9],[11.9,9.1],[14.5,9.1],[14.5,10],[9,14],[y==CC_YA?4.1:5.1,14]], 40);
