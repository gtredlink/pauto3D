// Thème INJECTION DIESEL À POMPE ROTATIVE (ancienne génération) — 4 cylindres diesel transversal.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut. Unités : mm.
// Origine : plan supérieur de la culasse (z = 0), au milieu du moteur (y = 0).
// Pompe distributrice rotative à l'avant du bloc, côté distribution (-Y), entraînée par la courroie ;
// tête hydraulique avec 4 sorties, électrovanne de stop, levier d'accélérateur, correcteur d'avance.
// 4 conduites haute pression rigides vers les porte-injecteurs mécaniques à ressort vissés dans la culasse,
// injecteurs (nez) à téton pour injection indirecte en préchambre, rondelles pare-flamme et cuivre.
// Retours de fuite entre porte-injecteurs ; filtre à gazole avec décanteur et pompe d'amorçage manuelle.
// Géométrie représentative des familles, sans référence de produit. L'éclaté est fait par le visualiseur.
include <common.scad>

// ---------- balayage d'un tube en polyèdre (rapide en CGAL)
function dpr_u(v) = v / norm(v);
function dpr_tan(P) = [for (i=[0:len(P)-1]) dpr_u(P[min(i+1, len(P)-1)] - P[max(i-1, 0)])];
function dpr_n0(t) = let(up = abs(t[2]) > 0.9 ? [1,0,0] : [0,0,1]) dpr_u(up - (up*t)*t);
function dpr_pt(T, i, acc) = i >= len(T) ? acc : dpr_pt(T, i+1, concat(acc, [dpr_u(acc[i-1] - (acc[i-1]*T[i])*T[i])]));
function dpr_bez(p0, p1, p2, p3, n=16) = [for (i=[0:n]) let(t=i/n) pow(1-t,3)*p0 + 3*pow(1-t,2)*t*p1 + 3*(1-t)*t*t*p2 + pow(t,3)*p3];
function dpr_line(a, b, n=1) = [for (i=[0:n]) a + (b-a)*i/n];
function dpr_join(L) = [for (k=[0:len(L)-1]) for (i=[(k==0 ? 0 : 1):len(L[k])-1]) L[k][i]];
// Maillage d'un tube balayé : [points, faces]. P : points de l'axe ; R : rayon par point, scalaire ou
// [r_normal, r_latéral] (section ovale) ; wall : épaisseur de paroi (0 = plein).
// Normale initiale vers +Z (ou +X si le départ est vertical), puis transport parallèle (pas de vrille).
function dpr_rr(R, i) = is_list(R) ? (is_list(R[i]) ? R[i] : [R[i], R[i]]) : [R, R];
function dpr_ring(P, T, N, R, i, d, sides) = let(B = cross(N[i], T[i]), r = dpr_rr(R, i) - [d, d])
    [for (j=[0:sides-1]) let(a=360*j/sides) P[i] + r[0]*cos(a)*N[i] + r[1]*sin(a)*B];
function dpr_mesh(P, R, wall=0, sides=32) = let(
    n = len(P), T = dpr_tan(P), N = dpr_pt(T, 1, [dpr_n0(T[0])]), K = n*sides, e = (n-1)*sides,
    outer = [for (i=[0:n-1]) each dpr_ring(P, T, N, R, i, 0, sides)],
    side = [for (i=[0:n-2], j=[0:sides-1]) [i*sides+j, i*sides+(j+1)%sides, (i+1)*sides+(j+1)%sides, (i+1)*sides+j]])
    wall <= 0 ? [outer, concat(side, [[for (j=[sides-1:-1:0]) j]], [[for (j=[0:sides-1]) e+j]])]
    : [concat(outer, [for (i=[0:n-1]) each dpr_ring(P, T, N, R, i, wall, sides)]),
       concat(side,
              [for (i=[0:n-2], j=[0:sides-1]) [K+i*sides+j, K+(i+1)*sides+j, K+(i+1)*sides+(j+1)%sides, K+i*sides+(j+1)%sides]],
              [for (j=[0:sides-1]) [(j+1)%sides, j, K+j, K+(j+1)%sides]],
              [for (j=[0:sides-1]) [e+j, e+(j+1)%sides, K+e+(j+1)%sides, K+e+j]])];
// plusieurs maillages en un seul polyèdre (exporté tel quel, sans opération booléenne CGAL)
module dpr_poly(M) let(offs = [for (i=0, a=0; i<len(M); a=a+len(M[i][0]), i=i+1) a])
    polyhedron(points=[for (m=M) each m[0]], faces=[for (k=[0:len(M)-1]) for (f=M[k][1]) [for (v=f) v+offs[k]]], convexity=10);
module dpr_sweep(P, R, wall=0, sides=32) dpr_poly([dpr_mesh(P, R, wall, sides)]);
// profil d'enveloppe le long de -X : stations [x, rn, rb] interpolées en cosinus (épaulements doux)
function dpr_cos(a, b, n) = [for (i=[0:n]) let(t=(1-cos(180*i/n))/2) a + (b-a)*t];
function dpr_stations(S, n=8) = dpr_join([for (k=[0:len(S)-2]) dpr_cos(S[k], S[k+1], (S[k][1]==S[k+1][1] && S[k][2]==S[k+1][2]) ? 1 : n)]);
function dpr_can_mesh(S, z, wall=1.6, sides=56, y=0) = let(Q = dpr_stations(S))
    dpr_mesh([for (q=Q) [q[0], y, z]], [for (q=Q) [q[1], q[2]]], wall, sides);
module dpr_can(S, z, wall=1.6, sides=56, y=0) dpr_poly([dpr_can_mesh(S, z, wall, sides, y)]);
// tige de suspente Ø 12 soudée : montant depuis le tube, coude, doigt horizontal vers +Y
// repère local (lx, ly, lz) -> monde (lz, lx, ly) : dessin 2D dans le plan YZ, extrusion selon +X
module dpr_yz() multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();
// orienter +Z local selon le vecteur d au point p
module dpr_orient(p, d) let(u=dpr_u(d)) translate(p) rotate([0, acos(u[2]), atan2(u[1], u[0])]) children();

// bride 2 trous (ovale), plan YZ, épaisseur 12 vers +X depuis x0
module dpr_bride2d(r) difference() {
    offset(r=6) offset(delta=-6) hull() { circle(r+11, $fn=48); for (s=[-1,1]) translate([s*(r+24), 0]) circle(12, $fn=32); }
    for (s=[-1,1]) translate([s*(r+24), 0]) circle(5.2, $fn=24);
    circle(r-1.8, $fn=48);
}
module dpr_bride2(x0, z, r=DPR_RP) translate([x0, 0, z]) dpr_yz() linear_extrude(height=12) dpr_bride2d(r);

// ---------- cotes générales
function dpr_py(i) = -132 + 88*i;
DPR_IX = 35;                       // axe des porte-injecteurs (x)
DPR_P  = [186, -185];              // axe de la pompe (x, z), parallèle à Y
DPR_PY0 = -270; DPR_PY1 = -120;    // bride d'entraînement / face arrière de la tête hydraulique
function dpr_sortie(k) = [DPR_P[0] + 24*cos(45+90*k), DPR_PY1 + 16, DPR_P[1] + 24*sin(45+90*k)];   // bouts des raccords de sortie
DPR_FF = [300, 240, -40];          // filtre à gazole

// ============================================================ CONTEXTE : CULASSE, BLOC, POULIE DE POMPE
module dpr_moteur() {
    difference() { translate([0, -2.5, -65]) rbox_v([200, 460, 130], 8);
        for (i=[0:3]) translate([DPR_IX, dpr_py(i), 0]) {                                              // puits de porte-injecteur étagé
            translate([0, 0, -36]) cylinder(r=11.05, h=40, $fn=36); translate([0, 0, -66.4]) cylinder(r=9.6, h=31, $fn=36); translate([0, 0, -140]) cylinder(r=5.2, h=80, $fn=36); } }
    translate([0, -2.5, -330]) rbox_v([220, 460, 400], 10);
    translate([40, DPR_PY0-8, DPR_P[1]]) rotate([-90, 0, 0]) linear_extrude(height=8) difference() {     // console de pompe
        translate([105, 0]) offset(r=8) offset(delta=-8) square([222, 170], center=true);
        translate([DPR_P[0] - 40, 0]) circle(14, $fn=32); }
    translate([40, DPR_PY0-1, DPR_P[1]-60]) cube([60, -232 - DPR_PY0 + 1, 120]);                          // entretoise console / bloc
}
module dpr_poulie() translate([DPR_P[0], DPR_PY0-34, DPR_P[1]]) rotate([-90, 0, 0]) linear_extrude(height=22) difference() {
    union() { circle(58, $fn=72); for (k=[0:39]) rotate(k*9) translate([58, 0]) square([3, 3.6], center=true); } circle(10, $fn=24); }

// ============================================================ POMPE D'INJECTION ROTATIVE
module dpr_pompe() {
    translate([DPR_P[0], DPR_PY0, DPR_P[1]]) rotate([-90, 0, 0]) {
        translate([0, 0, -38]) cylinder(r=9.9, h=39, $fn=24);                                            // arbre d'entraînement
        linear_extrude(height=10) difference() { offset(r=6) offset(delta=-6) hull() { circle(60, $fn=64); for (a=[0, 120, 240]) rotate(a+90) translate([70, 0]) circle(10, $fn=24); }
            for (a=[0, 120, 240]) rotate(a+90) translate([70, 0]) hull() { circle(4.5, $fn=16); rotate(90) translate([0, 8]) circle(4.5, $fn=16); } }   // bride à boutonnières (calage)
        translate([0, 0, 10-eps]) cylinder(r=56, h=95, $fn=fn_mid);                                    // corps (pompe d'alimentation, régulateur)
        translate([0, 0, 105-eps]) cylinder(r=44, h=DPR_PY1-DPR_PY0-105, $fn=fn_mid);                  // tête hydraulique
    }
    // capot de régulateur et levier d'accélérateur (dessus)
    translate([DPR_P[0], (DPR_PY0+DPR_PY1)/2-20, DPR_P[1]+50]) rbox_v([70, 90, 30], 10);
    translate([DPR_P[0]+40, (DPR_PY0+DPR_PY1)/2-20, DPR_P[1]+60]) { translate([-6, 0, 0]) rotate([0, 90, 0]) cylinder(r=5, h=18, $fn=20);
        translate([12, 0, 0]) rotate([0, 90, 0]) linear_extrude(height=4) hull() { circle(9, $fn=24); translate([-36, 0]) circle(6, $fn=20); } }
    // correcteur d'avance (dessous, axe X)
    translate([DPR_P[0], DPR_PY0+60, DPR_P[1]-58]) rotate([0, 90, 0]) cylinder(r=20, h=110, center=true, $fn=40);
    // sorties haute pression (4 raccords de refoulement) sur la face arrière de la tête
    for (k=[0:3]) translate(dpr_sortie(k) + [0, -16, 0]) rotate([-90, 0, 0]) { hex(17, 8); translate([0,0,8-eps]) cylinder(r=6, h=8, $fn=24); }
    // raccords banjo d'arrivée et de retour (dessus de la tête)
    for (s=[-1,1]) translate([DPR_P[0]+s*22, DPR_PY1-40, DPR_P[1]+44]) { cylinder(r=7, h=10, $fn=24); translate([0,0,10]) rotate([0, 90, 0]) cylinder(r=9, h=18, center=true, $fn=28); }
}
// électrovanne de stop (sur la tête hydraulique, axe radial)
module dpr_electrovanne_stop() translate([DPR_P[0], DPR_PY1-20, DPR_P[1]+44-eps]) {
    hex(22, 8); translate([0,0,8-eps]) cylinder(r=12, h=26, $fn=36);
    translate([0, 0, 34-eps]) { cylinder(r=3, h=8, $fn=12); translate([0,0,4]) hex(8, 3); }           // borne à écrou
}

// ============================================================ CONDUITES HAUTE PRESSION (×4)
function dpr_hp(k) = let(i=k, p0=dpr_sortie(k), top=[DPR_IX, dpr_py(i), 96])
    dpr_bez(p0, p0 + [0, 80, 0], top + [90, 0, 60], top + [0, 0, 70], 24);
module dpr_conduites_hp() dpr_poly([for (k=[0:3]) dpr_mesh(dpr_join([dpr_hp(k), dpr_line([DPR_IX, dpr_py(k), 166], [DPR_IX, dpr_py(k), 96], 2)]), 3, 1.4, 14)]);
module dpr_conduites_hp_ecrous() for (k=[0:3]) {
    translate(dpr_sortie(k) + [0, -6, 0]) rotate([-90, 0, 0]) difference() { hex(17, 12); translate([0,0,-1]) cylinder(r=3.2, h=14, $fn=16); translate([0,0,-1]) cylinder(r=6.1, h=7, $fn=24); }
    translate([DPR_IX, dpr_py(k), 86]) difference() { hex(17, 12); translate([0,0,-1]) cylinder(r=3.2, h=14, $fn=16); translate([0,0,-1]) cylinder(r=6.1, h=11, $fn=24); }
}

// ============================================================ PORTE-INJECTEURS (×4), NEZ À TÉTON, RONDELLES
// porte-injecteur : écrou de culasse six-pans 27 (z 0..20), corps, raccord d'entrée en tête, embout de fuite latéral
module dpr_porte_injecteurs() for (i=[0:3]) translate([DPR_IX, dpr_py(i), 0]) {
    translate([0, 0, -34]) cylinder(r=11, h=34+eps, $fn=36);                         // filetage dans la culasse
    hex(27, 20);
    translate([0, 0, 20-eps]) cylinder(r=11, h=52, $fn=36);
    translate([0, 0, 72-eps]) { hex(19, 10); translate([0,0,10-eps]) cylinder(r=6, h=14, $fn=24); }   // raccord d'entrée
    for (s=i > 0 ? [-1, 1] : [1]) translate([0, 0, 56]) rotate([s*-90, 0, 0]) { cylinder(r=3.2, h=22, $fn=16); translate([0,0,16]) cylinder(r1=4.2, r2=3.2, h=4, $fn=16); }  // embouts de fuite
}
module dpr_nez() for (i=[0:3]) translate([DPR_IX, dpr_py(i), -64]) rotate_extrude($fn=36) polygon([[0,-12],[2,-12],[3.2,-8],[5,-6],[5,0],[8.5,0],[8.5,30],[0,30]]);
module dpr_rondelles_pareflamme() for (i=[0:3]) translate([DPR_IX, dpr_py(i), -66.4]) rotate_extrude($fn=36) polygon([[5.2,0],[9.5,0],[9.5,1.4],[7,2.4],[5.2,1.4]]);
module dpr_rondelles_cuivre() for (i=[0:3]) translate([DPR_IX, dpr_py(i), -36]) rotate_extrude($fn=36) polygon([[8.7,0],[11,0],[11,2],[8.7,2]]);

// ============================================================ RETOURS DE FUITE
// durites enfilées sur les embouts de fuite, d'un porte-injecteur au suivant, puis retour vers le réservoir
module dpr_retour_fuite() dpr_poly(concat(
    [for (i=[0:2]) dpr_mesh(dpr_line([DPR_IX, dpr_py(i)+12, 56], [DPR_IX, dpr_py(i+1)-12, 56], 2), 5.2, 0.9, 16)],
    [dpr_mesh(dpr_join([dpr_line([DPR_IX, dpr_py(3)+12, 56], [DPR_IX, dpr_py(3)+26, 56], 1),
                        dpr_bez([DPR_IX, dpr_py(3)+26, 56], [DPR_IX, 205, 56], [DPR_IX+60, 240, 70], [DPR_IX+120, 240, 30], 12)]), 5.2, 0.9, 16)]));

// ============================================================ FILTRE À GAZOLE (boîtier, cartouche, pompe d'amorçage)
module dpr_filtre_tete() translate(DPR_FF) {
    translate([0, 0, 0]) rotate_extrude($fn=fn_mid) polygon([[0,0],[48,0],[48,14],[40,22],[0,24]]);
    translate([0, 0, 20]) { cylinder(r=20, h=18, $fn=40); translate([0,0,18-eps]) cylinder(r=16, h=10, $fn=40); }   // pompe d'amorçage
    for (s=[-1,1]) translate([0, s*45, 8]) rotate([s*-90, 0, 0]) { cylinder(r=5, h=21, $fn=20); translate([0,0,12]) cylinder(r1=6.5, r2=5, h=4, $fn=20); }
    translate([-56, 0, 6]) difference() { cube([20, 50, 12], center=true); rotate([0, 90, 0]) cylinder(r=4, h=22, center=true, $fn=16); }   // patte
}
module dpr_cartouche() translate(DPR_FF + [0, 0, -160]) {
    rotate_extrude($fn=fn_mid) polygon([[0,8],[6,0],[44,0],[47,4],[47,150],[44,160],[0,160]]);
    for (z=[30, 90]) translate([0, 0, z]) rotate_extrude($fn=fn_mid) translate([47, 0]) circle(1.5, $fn=10);
}
module dpr_decanteur() translate(DPR_FF + [0, 0, -178]) {
    cylinder(r=30, h=20, $fn=48); translate([0, 0, -10]) cylinder(r=6, h=12, $fn=6);                  // bol transparent + vis de purge
}

// ============================================================ CONDUITES BASSE PRESSION
DPR_A = dpr_bez(DPR_FF + [0, -66, 8], DPR_FF + [0, -200, 8], [DPR_P[0]+22, DPR_PY1-40, 60], [DPR_P[0]+22, DPR_PY1-40, DPR_P[1]+63], 20);
DPR_R = dpr_bez([DPR_P[0]-22, DPR_PY1-40, DPR_P[1]+63], [DPR_P[0]-22, DPR_PY1-40, 20], [150, 300, -100], [150, 400, -100], 20);
module dpr_conduites_bp() dpr_poly([dpr_mesh(DPR_A, 4.5, 1.2, 16), dpr_mesh(DPR_R, 4.5, 1.2, 16)]);
