// Thème SURALIMENTATION DIESEL — turbo à géométrie variable et circuit d'air suralimenté (échangeur air/air).
// Même moteur, même repère et même niveau de détail que suralimentation.scad (essence), préfixe sud_.
// Repère véhicule : X vers l'avant, Y vers la gauche (boîte de vitesses), Z vers le haut. Unités : mm.
// Origine : face échappement de la culasse (X = 0), milieu du moteur (Y = 0), plan de joint de culasse (Z = 0).
// Axe du turbo parallèle au vilebrequin (Y) : turbine côté distribution (-Y), compresseur côté boîte (+Y).
// Sens de rotation commun aux deux roues et des gaz dans la volute : angle croissant dans le plan (X, Z).
// Commande des ailettes (disposition vérifiée sur figure, SSP 190 p. 11 et 12) :
//   capsule -> tige -> levier extérieur -> axe parallèle à l'arbre du turbo, qui traverse le flasque de la cartouche
//   -> manivelle à doigt -> anneau de synchronisation (encoches) -> biellettes -> axes des ailettes.
//   La tige travaille donc dans un plan perpendiculaire à l'arbre du turbo.
// Position dessinée = repos : pas de dépression, le ressort sort la tige, ailettes OUVERTES (position de secours).
// La dépression rentre la tige de 15 mm environ : levier -30°, anneau -7°, ailettes -28° : passage resserré.
// Géométrie représentative de la famille, sans référence de produit. L'éclaté est fait par le visualiseur.
include <common.scad>

// ============================================================ OUTILS
function sud_u(v) = v / norm(v);
function sud_tan(P) = [for (i=[0:len(P)-1]) sud_u(P[min(i+1, len(P)-1)] - P[max(i-1, 0)])];
function sud_n0(t) = let(a = abs(t[2]) > 0.9 ? [1,0,0] : [0,0,1]) sud_u(a - (a*t)*t);
function sud_pt(T, i, acc) = i >= len(T) ? acc : sud_pt(T, i+1, concat(acc, [sud_u(acc[i-1] - (acc[i-1]*T[i])*T[i])]));
function sud_bez(a, b, c, d, n=16) = [for (i=[0:n]) let(t=i/n) pow(1-t,3)*a + 3*pow(1-t,2)*t*b + 3*(1-t)*t*t*c + pow(t,3)*d];
function sud_line(a, b, n=1) = [for (i=[0:n]) a + (b-a)*i/n];
function sud_join(L) = [for (k=[0:len(L)-1]) for (i=[(k==0 ? 0 : 1):len(L[k])-1]) L[k][i]];
function sud_quad(a, b, c, d) = [[a,b,c],[a,c,d]];
// tube balayé, tout en triangles : R rayon extérieur (scalaire ou liste), wall épaisseur (0 = plein)
function sud_mesh(P, R, wall=0, sides=32) = let(
    n = len(P), T = sud_tan(P), N = sud_pt(T, 1, [sud_n0(T[0])]), K = n*sides, e = (n-1)*sides,
    ring = function(d) [for (i=[0:n-1]) let(B = cross(N[i], T[i]), r = (is_list(R) ? R[i] : R) - d)
             for (j=[0:sides-1]) let(a=360*j/sides) P[i] + r*cos(a)*N[i] + r*sin(a)*B],
    side = [for (i=[0:n-2], j=[0:sides-1]) let(k=(j+1)%sides) each sud_quad(i*sides+j, i*sides+k, (i+1)*sides+k, (i+1)*sides+j)])
    wall <= 0 ? [ring(0), concat(side, [for (j=[1:sides-2]) [0, j+1, j]], [for (j=[1:sides-2]) [e, e+j, e+j+1]])]
    : [concat(ring(0), ring(wall)), concat(side,
         [for (i=[0:n-2], j=[0:sides-1]) let(k=(j+1)%sides) each sud_quad(K+i*sides+j, K+(i+1)*sides+j, K+(i+1)*sides+k, K+i*sides+k)],
         [for (j=[0:sides-1]) let(k=(j+1)%sides) each sud_quad(k, j, K+j, K+k)],
         [for (j=[0:sides-1]) let(k=(j+1)%sides) each sud_quad(e+j, e+k, K+e+k, K+e+j)])];
module sud_sweep(P, R, wall=0, sides=32) let(m = sud_mesh(P, R, wall, sides)) polyhedron(points=m[0], faces=m[1], convexity=10);
module sud_o(p, d) let(u=sud_u(d)) translate(p) rotate([0, acos(u[2]), atan2(u[1], u[0])]) children();   // +Z local -> d
module sud_cyl(p, d, r, h, r2=undef, fn=32) sud_o(p, d) cylinder(r1=r, r2=is_undef(r2) ? r : r2, h=h, $fn=fn);
module sud_tube(p, d, ro, ri, h, fn=32) sud_o(p, d) difference() { cylinder(r=ro, h=h, $fn=fn); translate([0,0,-1]) cylinder(r=ri, h=h+2, $fn=fn); }
module sud_xz(y0, h) translate([0, y0+h, 0]) rotate([90, 0, 0]) linear_extrude(height=h, convexity=8) children();      // 2D = (X, Z)
module sud_yz(x0, h) multmatrix([[0,0,1,x0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) linear_extrude(height=h, convexity=8) children();   // 2D = (Y, Z)
// écrou, vis, goujon (filet suggéré)
module sud_ecrou(p, d, s=13, h=8, ri=4) sud_o(p, d) difference() {
    union() { intersection() { hex(s, h); cylinder(r1=s*0.5+0.4, r2=s*0.5+0.4+h, h=h, $fn=32); translate([0,0,-0]) cylinder(r2=s*0.5+0.4, r1=s*0.5+0.4+h, h=h, $fn=32); }
              cylinder(r=s*0.66, h=1.6, $fn=32); }
    translate([0,0,-1]) cylinder(r=ri+0.15, h=h+2, $fn=24); }
module sud_filet(r, L, pas=1.5) { n = floor(L/pas); rotate_extrude($fn=24) polygon(concat([[0,0]], [for (i=[0:n-1]) each [[r-0.55, i*pas], [r, (i+0.5)*pas]]], [[r-0.55, n*pas], [r-0.55, L], [0, L]])); }
module sud_goujon(p, d, r, L, f1, f2) sud_o(p, d) { sud_filet(r, f1); translate([0,0,f1-eps]) cylinder(r=r-0.2, h=L-f1-f2+2*eps, $fn=24); translate([0,0,L-f2]) sud_filet(r, f2); }
module sud_vis(p, d, r, L, s, h) sud_o(p, d) { translate([0,0,-L]) sud_filet(r, L); translate([0,0,-eps]) { cylinder(r=s*0.68, h=1.4, $fn=32); hex(s, h); } }

// ============================================================ COTES DU TURBO
SUD_XT = -200; SUD_ZT = -30;            // axe du turbo
SUD_YT = -74;                           // axe de l'entrée des gaz (début de volute)
SUD_YB = 34;                            // face du flasque compresseur
SUD_CO = [SUD_XT+53, 53, SUD_ZT];       // axe de la sortie du compresseur (vers +Z)
SUD_YP = 5;                             // plan des orifices d'huile et d'eau de la cartouche
function sud_T(a, y, b) = [SUD_XT+a, y, SUD_ZT+b];          // point relatif à l'axe du turbo
module sud_axe() translate([SUD_XT, 0, SUD_ZT]) rotate([-90, 0, 0]) children();                         // z local = Y
module sud_rev(pts, fn=72) sud_axe() rotate_extrude($fn=fn, convexity=8) polygon(pts);                  // profil (r, y)
// --- volutes : la section reste tangente au cylindre intérieur Rin, son rayon varie avec l'angle
function sud_rt(t) = 19 - 12*t;                             // turbine : 19 -> 7
function sud_rc(t) = 6 + 11*t;                              // compresseur : 6 -> 17
SUD_NV = 66;
SUD_VT = [for (i=[0:SUD_NV]) let(t=i/SUD_NV, th=90+330*t, r=sud_rt(t), R=40+r) sud_T(R*cos(th), -55-r, R*sin(th))];   // autour de la couronne d'ailettes
SUD_VC = [for (i=[0:SUD_NV]) let(t=i/SUD_NV, th=30+330*t, r=sud_rc(t), R=36+r) sud_T(R*cos(th), 36+r, R*sin(th))];
SUD_RT = [for (i=[0:SUD_NV]) sud_rt(i/SUD_NV)];
SUD_RC = [for (i=[0:SUD_NV]) sud_rc(i/SUD_NV)];
function sud_plus(L, d) = [for (x=L) x+d];
// contours des roues : a = 0 à l'extrémité axiale, 90 à la périphérie
function sud_hubT(a) = [23-16.5*cos(a), -82+29*sin(a)];
function sud_shrT(a) = [23-4*cos(a), -82+19*sin(a)];
function sud_hubC(a) = [26-20*cos(a), 72-35*sin(a)];
function sud_shrC(a) = [26-7*cos(a), 72-31*sin(a)];

// ============================================================ CARTER DE TURBINE
SUD_ZI = SUD_ZT + 59;                   // axe de la bride d'entrée
SUD_XF = -100;                          // face de la bride du collecteur
SUD_GOE = [for (s=[-1,1], t=[-1,1]) [SUD_YT+s*34, SUD_ZI+t*32]];                 // goujons d'entrée (Y, Z)
SUD_GOS = [for (a=[45:90:315]) 48*[cos(a), sin(a)]];                              // goujons de sortie (rel. X, Z)
module sud_bride_sortie(d, jeu=0) translate([SUD_XT, SUD_ZT]) difference() {
    union() { circle(41, $fn=72); for (p=SUD_GOS) hull() { translate(p) circle(10, $fn=32); translate(p*0.6) circle(14, $fn=32); } }
    circle(31+d, $fn=72); for (p=SUD_GOS) translate(p) circle(4.4+jeu, $fn=24); }
module sud_bride_entree(ri) difference() {
    hull() for (p=SUD_GOE) translate(p) circle(10.5, $fn=32);
    translate([SUD_YT, SUD_ZI]) circle(ri, $fn=48); for (p=SUD_GOE) translate(p) circle(4.5, $fn=24); }
// carter sans orifice de décharge : tous les gaz traversent la roue
module sud_carter_turbine() difference() {
    union() {
        sud_sweep(SUD_VT, sud_plus(SUD_RT, 4.5), 0, 36);
        sud_cyl([SUD_XF-1.5-12, SUD_YT, SUD_ZI], [-1,0,0], 26, 98, 23.5, 48);
        sud_yz(SUD_XF-1.5-12, 12) sud_bride_entree(20.9);
        sud_rev([[0,-121.9],[36,-121.9],[36,-97],[39,-92],[45,-87],[49,-79],[52,-68],[52.5,-62],[52.5,-41],[55,-40],[58,-39],[58,-36],[0,-36]]);
        sud_xz(-122, 9) sud_bride_sortie(-3);
        for (a=[215, 262, 310, 350]) translate([SUD_XT,0,SUD_ZT]) rotate([0,-a,0]) translate([43, -98, 0]) cube([18, 22, 5], center=true);    // nervures
    }
    sud_sweep(SUD_VT, SUD_RT, 0, 28);
    sud_cyl([SUD_XF, SUD_YT, SUD_ZI], [-1,0,0], 21, 101.5, 19, 48);
    sud_rev(concat([[0,-35],[48.5,-35],[48.5,-53],[44.5,-53],[44.5,-63]], [for (a=[90:-10:0]) sud_shrT(a)+[0.8,0]], [[22,-87],[31,-97],[31,-123],[0,-123]]), 96);
    for (p=SUD_GOS) sud_cyl(sud_T(p[0], -123, p[1]), [0,1,0], 4.1, 20, fn=24);
}

// ============================================================ GÉOMÉTRIE VARIABLE : COURONNE, ANNEAU, COMMANDE
SUD_NA = 11; SUD_RA = 31.5;             // ailettes : nombre, rayon des axes
SUD_BETA = 38;                          // calage au repos (ouvert) par rapport à la tangente ; environ 10 une fois fermé
SUD_LB = 10.5; SUD_GB = 14;             // biellette : longueur, angle au repos (0 = radiale)
SUD_GR = 3.49;                          // rotation de l'anneau au repos = atan(LB sin GB / (RA + LB cos GB))
SUD_PHI = 210;                          // position de l'axe de commande
SUD_RS = 33;                            // rayon de l'axe de commande
SUD_LL = 29;                            // longueur du levier extérieur
SUD_DO = 43;                            // rayon du doigt d'entraînement
function sud_fa(k) = SUD_PHI + (k+0.5)*360/SUD_NA;          // une ailette de chaque côté de la manivelle
module sud_p(a, r=0) translate([SUD_XT, SUD_ZT]) rotate(a) translate([r, 0]) children();                // polaire, plan (X, Z)
module sud_disque_ailettes() {
    sud_xz(-53, 5) difference() { sud_p(0) circle(48.3, $fn=96); sud_p(0) circle(24, $fn=72); for (k=[0:SUD_NA-1]) sud_p(sud_fa(k), SUD_RA) circle(2.1, $fn=20); }
    for (j=[2, 6, 9]) { sud_xz(-62.9, 10) sud_p(SUD_PHI+j*360/SUD_NA, 42) circle(2, $fn=20);              // entretoises : hauteur de passage des gaz
                        sud_xz(-48.05, 4.55) sud_p(SUD_PHI+j*360/SUD_NA, 36.5) circle(2.6, $fn=24); }     // galets de centrage de l'anneau
}
module sud_ailettes() for (k=[0:SUD_NA-1]) let(d=[-sin(SUD_BETA), cos(SUD_BETA)], c=[cos(SUD_BETA), sin(SUD_BETA)]) {
    sud_xz(-62.8, 9.75) sud_p(sud_fa(k), SUD_RA) { hull() { translate(-7.5*d) circle(1.9, $fn=20); translate(0.5*c) circle(2.3, $fn=24); }
                                                 hull() { translate(0.5*c) circle(2.3, $fn=24); translate(5*d) circle(1.2, $fn=16); } hull() { translate(5*d) circle(1.2, $fn=16); translate(9*d-0.6*c) circle(0.45, $fn=12); } }
    sud_xz(-53.1, 9.7) sud_p(sud_fa(k), SUD_RA) circle(2, $fn=20);
}
module sud_biellettes() for (k=[0:SUD_NA-1]) sud_xz(-46.5, 3) sud_p(sud_fa(k), SUD_RA) difference() {
    union() { circle(3.8, $fn=28); rotate(SUD_GB) { translate([SUD_LB/2, 0]) square([SUD_LB, 3.6], center=true); translate([SUD_LB, 0]) circle(2.5, $fn=24); } }
    circle(2.02, $fn=20); }
module sud_encoche(prof, l) translate([(37+prof)/2, 0]) rrect(prof-37, l, 1.2, $fn=16);
module sud_anneau() sud_xz(-46.5, 3) difference() {
    sud_p(0) circle(47.8, $fn=120); sud_p(0) circle(39.2, $fn=96);
    for (k=[0:SUD_NA-1]) sud_p(sud_fa(k)+SUD_GR) sud_encoche(44.7, 5.6);
    sud_p(SUD_PHI+SUD_GR) sud_encoche(45.6, 5.1); }
SUD_S0 = SUD_RS*[cos(SUD_PHI), sin(SUD_PHI)];               // axe de commande (rel. X, Z)
SUD_P0 = SUD_S0 + SUD_LL*[cos(210), sin(210)];              // tourillon de tige, au repos (levier à 210, fermé à 180)
SUD_UR = [cos(105), sin(105)];                              // direction de la tige, perpendiculaire au levier à mi-course
SUD_YR = -18.5;                                             // plan de la tige
module sud_manivelle() {
    dd = let(q = SUD_DO*[cos(SUD_PHI+SUD_GR), sin(SUD_PHI+SUD_GR)]) q;
    sud_xz(-42.6, 3.2) translate([SUD_XT, SUD_ZT]) hull() { translate(SUD_S0) circle(5.8, $fn=32); translate(dd) circle(3.4, $fn=28); }
    sud_xz(-46.4, 4) translate([SUD_XT, SUD_ZT]) translate(dd) circle(2.4, $fn=24);                      // doigt, dans l'encoche de l'anneau
    sud_cyl(sud_T(SUD_S0[0], -42, SUD_S0[1]), [0,1,0], 3.5, 22.6, fn=32);                                 // axe traversant
}
module sud_levier() {
    sud_xz(-26, 4.8) translate([SUD_XT, SUD_ZT]) difference() {
        hull() { translate(SUD_S0) circle(6.8, $fn=36); translate(SUD_P0) circle(6.2, $fn=36); } translate(SUD_S0) circle(3.55, $fn=32); }
    sud_cyl(sud_T(SUD_P0[0], -26.6, SUD_P0[1]), [0,1,0], 3, 12.2, fn=24);
    sud_cyl(sud_T(SUD_P0[0], -16.1, SUD_P0[1]), [0,1,0], 5, 1.3, fn=28);                                  // arrêt d'axe
}

// ============================================================ CARTOUCHE CENTRALE (CHRA) : corps, arbre + roue de turbine, roue de compresseur
module sud_chra_corps() difference() {
    union() {
        sud_rev([[0,-50],[23.6,-50],[23.6,-38],[48.3,-38],[48.3,-36],[58,-36],[58,-33],[55,-32],[49,-31],[27,-29.5],[24,-27],[24,-12],[29,-9],[29,18],[34,24],[44,27.9],[57.5,27.9],[57.5,34],[14,34],[12,35.4],[0,35.4]]);   // flasque qui ferme le logement de l'anneau
        sud_cyl(sud_T(SUD_S0[0], -34, SUD_S0[1]), [0,1,0], 6.8, 7.8, fn=36);                              // palier de l'axe de commande
        sud_cyl(sud_T(0, SUD_YP, 20), [0,0,1], 11, 16);                                                   // bossage arrivée d'huile
        for (s=[-1,1]) sud_cyl(sud_T(s*20, SUD_YP, 0), [s,0,0], 12, 16);                                  // bossages d'eau
        translate([0, 0, SUD_ZT-36]) linear_extrude(height=20) hull() { translate([SUD_XT, SUD_YP]) circle(13, $fn=36); for (s=[-1,1]) translate([SUD_XT+s*19, SUD_YP]) circle(7, $fn=24); }   // bride de retour d'huile
    }
    sud_rev([[0,-51],[8.5,-51],[8.5,-44],[4.5,-44],[4.5,28],[7.5,28],[7.5,36.5],[0,36.5]], 48);
    sud_rev([[13,-51],[20,-51],[20,-49],[13,-49]], 60);                                                   // embouti de l'écran thermique
    sud_cyl(sud_T(0, SUD_YP, 22), [0,0,1], 6.2, 20);
    for (s=[-1,1]) sud_cyl(sud_T(s*22, SUD_YP, 0), [s,0,0], 6.2, 20);
    sud_cyl(sud_T(0, SUD_YP, 0), [0,0,1], 2, 30, fn=20);                                                  // canal d'huile vers les paliers
    sud_cyl(sud_T(0, SUD_YP, 0), [0,0,-1], 8, 42);                                                        // puits de retour d'huile
    sud_rev([[15,-40],[21,-40],[21,-5],[15,-5]], 60);                                                     // chambre d'eau, côté turbine
    for (s=[-1,1]) sud_cyl(sud_T(s*18, SUD_YP, 0), [0,-1,0], 2.8, 12, fn=20);                             // liaison orifices / chambre
    for (s=[-1,1]) sud_cyl(sud_T(s*15.2, SUD_YP, 0), [s,0,0], 5, 10);
    sud_cyl(sud_T(SUD_S0[0], -40, SUD_S0[1]), [0,1,0], 3.55, 20, fn=32);
    for (s=[-1,1]) sud_cyl(sud_T(s*19, SUD_YP, -24), [0,0,-1], 3.1, 20, fn=20);
}
// pale : surface entre moyeu et contour extérieur, angle phi(a), demi-épaisseur e
module sud_pale(k, comp, a0=0) {
    n = 10; m = 3;
    phi = function(a) comp ? -55*pow(cos(a), 1.5) + 28*pow(sin(a), 3) : 48*pow(cos(a), 1.6);   // rotation vers -a : bord d'attaque en avance et sortie en arrière (compresseur), échappement en arrière (turbine)
    pt = function(i, j, s) let(a = a0+(90-a0)*i/n, h = comp ? sud_hubC(a) : sud_hubT(a), t = comp ? sud_shrC(a) : sud_shrT(a),
        q = (h-[0.8, comp ? 0 : 0]) + (t-h+[0.8,0])*j/m, e = (comp ? 0.55 : 0.8)*(1.5-0.8*j/m), f = phi(a) + s*e/max(q[0],1)*57.3) [q[0]*cos(f), q[0]*sin(f), q[1]];
    W = m+1; Q = (n+1)*W;
    P = [for (s=[-1,1], i=[0:n], j=[0:m]) pt(i, j, s)];
    F = concat(
        [for (i=[0:n-1], j=[0:m-1]) let(a=i*W+j) each sud_quad(a, a+1, a+W+1, a+W)],
        [for (i=[0:n-1], j=[0:m-1]) let(a=Q+i*W+j) each sud_quad(a, a+W, a+W+1, a+1)],
        [for (i=[0:n-1]) each sud_quad(i*W, (i+1)*W, Q+(i+1)*W, Q+i*W)],
        [for (i=[0:n-1]) each sud_quad(i*W+m, Q+i*W+m, Q+(i+1)*W+m, (i+1)*W+m)],
        [for (j=[0:m-1]) each sud_quad(j, Q+j, Q+j+1, j+1)],
        [for (j=[0:m-1]) each sud_quad(n*W+j, n*W+j+1, Q+n*W+j+1, Q+n*W+j)]);
    rotate(k) polyhedron(points=P, faces=F, convexity=6);
}
module sud_roue_turbine() {
    sud_rev(concat([[0,-88]], [for (i=[0:4]) [4.5*sin(i*22.5), -84-4*cos(i*22.5)]], [for (a=[0:10:90]) sud_hubT(a)-[0.05,0]], [[23,-51.6],[8,-51.2],[8,-44.5],[4,-44],[0,-44]]), 60);
    sud_axe() for (i=[0:10]) sud_pale(i*360/11, false);
}
module sud_arbre() sud_rev([[0,-43.98],[4,-43.98],[4,34.8],[3,35.6],[3,80],[2.4,80.6],[0,80.6]], 32);
module sud_roue_compresseur() difference() {
    union() {
        sud_rev(concat([[0,75]], [[5.4,75],[6,74]], [for (a=[0:10:90]) sud_hubC(a)-[0.05,0]], [[26,36],[8,35.8],[0,35.8]]), 60);
        sud_axe() for (i=[0:5]) { sud_pale(i*60, true); sud_pale(i*60+30, true, 32); }                     // 6 pales et 6 intercalaires
    }
    sud_rev([[0,30],[3.15,30],[3.15,90],[0,90]], 32);
}
module sud_ecrou_arbre() sud_ecrou(sud_T(0, 75, 0), [0,1,0], 8, 5, 3);

// ============================================================ CARTER DE COMPRESSEUR
SUD_YE = 125;                           // face d'entrée d'air
SUD_LUG = [for (a=[130, 162]) 75*[cos(a), sin(a)]];                                // pattes du support de capsule
SUD_LN = 63*[cos(112), sin(112)];       // patte du support d'électrovanne
module sud_embout(p, d, L=16) { sud_cyl(p, d, 3.1, L, fn=20); sud_cyl(p-2*sud_u(d), d, 5, 4, fn=24); }
module sud_carter_compresseur() difference() {
    union() {
        sud_sweep(SUD_VC, sud_plus(SUD_RC, 3.5), 0, 36);
        sud_cyl(SUD_CO, [0,0,1], 20.5, 64, 27, 48); sud_cyl(SUD_CO+[0,0,64-eps], [0,0,1], 27, 33, fn=48); sud_cyl(SUD_CO+[0,0,97-2*eps], [0,0,1], 27, 1.5, 25.8, 48);
        sud_rev([[0,34],[58,34],[58,24],[64,24],[64,39],[50,44],[40,56],[34,64],[27.5,70],[27.5,118],[29,119],[29,122],[27.5,124],[27.5,125],[0,125]]);
        for (p=SUD_LUG) sud_xz(34, 9) hull() { translate([SUD_XT+p[0], SUD_ZT+p[1]]) circle(7.5, $fn=32); translate([SUD_XT+p[0]*0.75, SUD_ZT+p[1]*0.75]) circle(10, $fn=32); }
        sud_xz(40, 20) hull() { translate([SUD_XT+SUD_LN[0], SUD_ZT+SUD_LN[1]]) circle(7, $fn=32); translate([SUD_XT+SUD_LN[0]*0.7, SUD_ZT+SUD_LN[1]*0.7]) circle(8, $fn=32); }
    }
    sud_sweep(SUD_VC, SUD_RC, 0, 28);
    sud_cyl(SUD_CO-[0,0,eps], [0,0,1], 17, 64, 23.5, 48); sud_cyl(SUD_CO+[0,0,64-3*eps], [0,0,1], 23.5, 40, fn=48);
    sud_rev(concat([[0,33],[46,33],[46,38],[30,39.5],[26.8,41]], [for (a=[80:-10:0]) sud_shrC(a)+[0.8,0]], [[20,80],[24,92],[24.5,126],[0,126]]));
    sud_rev([[0,23],[58,23],[58,34],[0,34]]);
    for (p=SUD_LUG) sud_cyl(sud_T(p[0], 33, p[1]), [0,1,0], 3.1, 9, fn=20);
    sud_cyl(sud_T(SUD_LN[0], 50, SUD_LN[1]), [0,1,0], 3.1, 12, fn=20);
}
module sud_circlip() sud_axe() translate([0,0,25.4]) linear_extrude(height=2.4) difference() { circle(57.9, $fn=96); circle(53, $fn=96); rotate(-60) translate([55,0]) square([14, 10], center=true); }
// collier en V turbine / cartouche
module sud_collier_v() difference() {
    union() {
        sud_rev([[55.4,-42.5],[60,-41],[63.5,-41],[63.5,-31],[60,-31],[55.4,-29.5],[55.4,-31.6],[58.3,-32.8],[58.3,-39.2],[55.4,-40.4]], 96);
        for (s=[-1,1]) translate(sud_T(-19.5, -36, -64)) rotate([0, 17, 0]) translate([s*6, 0, -2]) cube([3, 11, 13], center=true);
        translate(sud_T(-19.5, -36, -64)) rotate([0, 17, 0]) translate([0, 0, -4]) rotate([0, 90, 0]) { cylinder(r=2.8, h=34, center=true, $fn=20); translate([0,0,-13]) hex(9, 5); translate([0,0,8]) hex(9, 5); }
    }
    translate(sud_T(-16.5, -36, -57)) rotate([0, 17, 0]) cube([4, 16, 20], center=true);
}

// ============================================================ ACTIONNEUR : CAPSULE À DÉPRESSION, CAPTEUR DE POSITION, SUPPORT, TIGE
function sud_R(t, dy=0) = sud_T(SUD_P0[0]+t*SUD_UR[0], SUD_YR+dy, SUD_P0[1]+t*SUD_UR[1]);                 // point sur l'axe de la tige
SUD_DR = [SUD_UR[0], 0, SUD_UR[1]];
SUD_TC = 82;                            // base de la capsule
module sud_ar(t) sud_o(sud_R(t), SUD_DR) children();         // z local = tige ; x local = vers l'arrière ; y local = -Y
SUD_NCA = sud_R(SUD_TC+25.5, 25);       // embout de dépression, vers +Y : chambre côté opposé à la tige
module sud_capsule() {
    difference() {
        sud_ar(SUD_TC) { rotate_extrude($fn=64) polygon([[0,0],[21,0],[25,3],[26,7],[26,14],[29,15],[29,19],[25.5,20],[25.5,30],[22,35],[13,37],[13,39],[0,39]]);
                         for (s=[-1,1]) translate([s*13, 0, -10]) sud_filet(3, 11); }                       // goujons de fixation
        sud_ar(SUD_TC-1) cylinder(r=2.8, h=14, $fn=24); }
    sud_embout(SUD_NCA, [0,1,0]);
}
module sud_capteur_position() sud_ar(SUD_TC+39.02) {
    difference() { union() { rcyl(14.5, 20, 2.5, 48); translate([16, 0, 10]) rbox([26, 19, 14], 3); } translate([24, 0, 10]) rbox([20, 15, 10], 2); }
    for (s=[-1,0,1]) translate([19, s*4, 10]) cube([14, 1, 3], center=true);
    for (a=[45, 135, 225, 315]) rotate(a) translate([10.5, 0, 19.9]) cylinder(r=2, h=1.6, $fn=20);
}
module sud_support_capsule() {
    sud_ar(SUD_TC-3) linear_extrude(height=3) difference() {
        hull() { circle(20, $fn=48); translate([-20, -(34-SUD_YR)]) square([40, 5]); }
        circle(5, $fn=24); for (s=[-1,1]) translate([s*13, 0]) circle(3.2, $fn=20); }
    difference() {
        sud_xz(30.8, 3.2) translate([SUD_XT, SUD_ZT]) difference() {
            hull() { translate(SUD_P0+(SUD_TC-1.5)*SUD_UR) rotate(15) square([40, 3], center=true); for (p=SUD_LUG) translate(p) circle(7.5, $fn=32); }
            for (p=SUD_LUG) translate(p) circle(3.2, $fn=20); }
        sud_cyl(sud_T(0, 20, 0), [0,1,0], 64.6, 20, fn=96);
    }
    for (p=SUD_LUG) sud_vis(sud_T(p[0], 30.8, p[1]), [0,-1,0], 3, 10, 10, 5);
    for (s=[-1,1]) sud_ar(SUD_TC-3) translate([s*13, 0, 0]) rotate([180,0,0]) sud_ecrou([0,0,0], [0,0,1], 10, 6, 3);
}
module sud_tige() {
    difference() { union() { sud_cyl(sud_R(0, -2.2), [0,1,0], 8, 4.4); sud_ar(0) cylinder(r=2.6, h=SUD_TC+12, $fn=24); sud_ar(7.3) cylinder(r=3.6, h=14.7, $fn=24); }
                   sud_cyl(sud_R(0, -5), [0,1,0], 3.15, 10, fn=24); }
    sud_ar(22) hex(8, 5);                                                                                  // contre-écrou de réglage
    sud_ar(26.99) sud_filet(3, 24, 1.2);
}
// variante : actionneur électrique rotatif, sortie parallèle à l'axe du levier, biellette de liaison
SUD_AE = [-80, 45];                     // axe de sortie (rel. X, Z)
module sud_ae2d(d=0) offset(r=4+d) offset(delta=-4) { hull() { translate(SUD_AE) circle(24, $fn=48); translate(SUD_AE+[-46,22]) circle(24, $fn=48); translate(SUD_AE+[-20,44]) circle(20, $fn=48); }
    for (p=[[24,-16],[-64,-6],[8,56]]) hull() { translate(SUD_AE+p) circle(7.5, $fn=28); translate(SUD_AE+p*0.6) circle(12, $fn=28); } }
module sud_act_elec_corps() {
    difference() { sud_xz(-8, 22) translate([SUD_XT, SUD_ZT]) sud_ae2d(); for (p=[[24,-16],[-64,-6],[8,56]]) sud_cyl(sud_T(SUD_AE[0]+p[0], -10, SUD_AE[1]+p[1]), [0,1,0], 3.2, 30, fn=20); }
    sud_cyl(sud_T(SUD_AE[0]-46, -7, SUD_AE[1]+22), [0,-1,0], 19, 30, 17.5, 48);                             // moteur
    sud_cyl(sud_T(SUD_AE[0], -7, SUD_AE[1]), [0,-1,0], 11, 6, 10, 36);                                    // palier de sortie
}
module sud_act_elec_couvercle() {
    sud_xz(14.02, 9) translate([SUD_XT, SUD_ZT]) offset(delta=-3) hull() { translate(SUD_AE) circle(24, $fn=48); translate(SUD_AE+[-46,22]) circle(24, $fn=48); translate(SUD_AE+[-20,44]) circle(20, $fn=48); }
    for (a=[0:3]) sud_xz(23, 1.2) translate([SUD_XT, SUD_ZT]) translate(SUD_AE+[-24+a*7-10, 20]) rotate(-26) square([2, 34], center=true);
    difference() { translate(sud_T(SUD_AE[0]-20, 30, SUD_AE[1]+42)) rbox([26, 18, 16], 3); translate(sud_T(SUD_AE[0]-20, 36, SUD_AE[1]+42)) rbox([22, 14, 12], 2); }
}
module sud_act_elec_biellette() {
    q = SUD_AE + 24*[cos(-12), sin(-12)]; e = sud_u(q-SUD_P0);
    sud_cyl(sud_T(SUD_AE[0], -13.1, SUD_AE[1]), [0,-1,0], 5, 13, fn=32);
    sud_xz(-26, 4.8) translate([SUD_XT, SUD_ZT]) hull() { translate(SUD_AE) circle(8, $fn=32); translate(q) circle(6, $fn=32); }
    sud_cyl(sud_T(q[0], -26.6, q[1]), [0,1,0], 3, 12.2, fn=24);
    sud_xz(-20.7, 4.4) translate([SUD_XT, SUD_ZT]) difference() { union() { translate(q) circle(8, $fn=32); translate(SUD_P0) circle(8, $fn=32); hull() { translate(q-6*e) circle(3.5, $fn=20); translate(SUD_P0+6*e) circle(3.5, $fn=20); } } translate(SUD_P0) circle(3.15, $fn=24); }
}

// ============================================================ ÉLECTROVANNE DE DÉPRESSION (3 voies) + FLEXIBLES
SUD_EV = [-248, 80, 74];
SUD_EN = [[SUD_EV+[-15,0,-10], [-1,0,0]], [SUD_EV+[0,15,-10], [0,1,0]], [SUD_EV+[0,0,-29], [0,0,-1]]];     // capsule, pompe à vide, mise à l'air
SUD_PV = [62, 215, 84];                 // axe de la pompe à vide, en bout de culasse
SUD_NPV = SUD_PV + [-37, 26, 8];        // embout de commande de la pompe à vide, vers -X
module sud_electrovanne() {
    translate(SUD_EV) {
        translate([0,0,-29]) rcyl(15, 46, 2.5, 48);
        translate([0,0,16]) cylinder(r=12.5, h=8, $fn=40);
        for (z=[-22, 6]) translate([0,0,z]) cylinder(r=15.6, h=2.5, $fn=48);
        translate([0, 6, 28]) difference() { rbox_v([20, 26, 18], 4); translate([0, 6, 2]) rbox([14, 22, 12], 2); }          // connecteur, ouvert vers +Y
        for (s=[-1,1]) translate([s*4, 8, 30]) cube([1, 16, 3], center=true);
    }
    for (i=[0,1]) sud_embout(SUD_EN[i][0], SUD_EN[i][1]);
}
module sud_filtre_air() translate(SUD_EV+[0,0,-41.05]) { rcyl(9.5, 12, 2, 40); for (a=[0:30:330]) rotate(a) translate([9.3,0,6]) cube([1.4, 2, 8], center=true); }     // filtre de mise à l'air
module sud_support_ev() {
    L = sud_T(SUD_LN[0], 0, SUD_LN[1]);
    sud_xz(60, 3) difference() { hull() { translate([L[0], L[2]]) circle(7, $fn=32); translate([SUD_EV[0]+8, SUD_EV[2]-14]) circle(8, $fn=32); translate([SUD_EV[0]-6, SUD_EV[2]+8]) circle(7, $fn=32); }
                                 translate([L[0], L[2]]) circle(3.2, $fn=20); }
    translate([SUD_EV[0], 63.6, SUD_EV[2]-2]) cube([14, 1.5, 18], center=true);                              // semelle contre le corps
    sud_vis([L[0], 63, L[2]], [0,1,0], 3, 12, 10, 5);
}
function sud_flex(a, da, b, db, k, k2) = let(a0=a+4*da, a1=a+13*da, b0=b+4*db, b1=b+13*db)
    sud_join([sud_line(a0, a1), sud_bez(a1, a1+k*da, b1+k2*db, b1, 26), sud_line(b1, b0)]);
module sud_flexible(i) {
    if (i==0) sud_sweep(sud_flex(SUD_EN[0][0], SUD_EN[0][1], SUD_NCA, [0,1,0], 34, 34), 6, 2.6, 18);
    if (i==1) sud_sweep(sud_flex(SUD_EN[1][0], SUD_EN[1][1], SUD_NPV, [-1,0,0], 110, 150), 6, 2.6, 18);
}
// pompe à vide entraînée par l'arbre à cames (détail dans la vue commande de frein)
module sud_ctx_pompe_vide() {
    difference() { sud_xz(215.05, 8) translate([SUD_PV[0], SUD_PV[2]]) hull() { circle(37, $fn=56); for (s=[-1,1]) translate([s*42, s*12]) circle(8, $fn=28); }
                   for (s=[-1,1]) sud_cyl([SUD_PV[0]+s*42, 210, SUD_PV[2]+s*12], [0,1,0], 3.6, 20, fn=20); }
    translate([SUD_PV[0], 223, SUD_PV[2]]) rotate([-90,0,0]) { rcyl(35, 32, 4, 64); translate([0,0,31.9]) rcyl(24, 5, 2, 48); for (a=[20:60:320]) rotate(a) translate([30, 0, 31.9]) cylinder(r=2.6, h=2, $fn=20); }
    sud_cyl(SUD_NPV+[12,0,0], [-1,0,0], 6.5, 12.5, fn=28); sud_embout(SUD_NPV, [-1,0,0]);
    sud_cyl(SUD_PV+[28,24,-6], [1,0,0], 9, 16, fn=28); sud_cyl(SUD_PV+[43,24,-6], [1,0,0], 5.5, 18, fn=28); sud_cyl(SUD_PV+[56,24,-6], [1,0,0], 6.5, 3, fn=28);   // vers le servofrein
}
module sud_ctx_pompe_vide_vis() for (s=[-1,1]) sud_vis([SUD_PV[0]+s*42, 223.05, SUD_PV[2]+s*12], [0,1,0], 3.5, 8, 11, 6);

// ============================================================ CONDUITES D'HUILE ET D'EAU
SUD_BA = 37.5;                          // base du raccord banjo (bossage 36 + rondelle 1,5)
module sud_banjo(p, d) sud_tube(p, d, 10.5, 6.3, 10, 40);
module sud_vis_banjo(p, d) difference() { union() { sud_cyl(p-13.5*d, d, 5.8, 25.5, fn=32); sud_o(p+11.5*d, d) { cylinder(r=10.5, h=1.6, $fn=36); hex(17, 8); } } sud_cyl(p-15*d, d, 2.8, 22, fn=20); sud_o(p+5*d, d) for (a=[0,90]) rotate(a) rotate([90,0,0]) cylinder(r=1.8, h=20, center=true, $fn=16); }   // creuse ; tête posée sur la 2e rondelle
SUD_HA = sud_T(0, SUD_YP, SUD_BA);
SUD_PHA = sud_join([sud_line(SUD_HA+[8,0,5], SUD_HA+[14,0,5]), sud_bez(SUD_HA+[14,0,5], SUD_HA+[34,0,5], [-135,5,32], [-135,5,62], 12), sud_line([-135,5,62],[-135,5,72]),
    sud_bez([-135,5,72], [-135,5,98], [-118,5,108], [-90,5,108], 12), sud_line([-90,5,108], [-6,5,108], 3)]);
module sud_raccord_moteur(p, r) sud_o(p, [-1,0,0]) difference() { union() { cylinder(r=r+6, h=3, $fn=32); hex((r+3.6)*2, 14); translate([0,0,13.9]) cylinder(r1=r+2.6, r2=r+1.2, h=5, $fn=24); } translate([0,0,5]) cylinder(r=r+0.05, h=20, $fn=24); }
module sud_huile_alim() { sud_sweep(SUD_PHA, 3.5, 0, 20); sud_banjo(SUD_HA, [0,0,1]); sud_raccord_moteur([-0.05,5,108], 3.5); }
module sud_huile_alim_vis() sud_vis_banjo(SUD_HA, [0,0,1]);
SUD_ZR = SUD_ZT-37.5;                   // dessous du joint de retour d'huile
SUD_PHR = sud_join([sud_line([SUD_XT,SUD_YP,SUD_ZR-2], [SUD_XT,SUD_YP,SUD_ZR-40], 2), sud_bez([SUD_XT,SUD_YP,SUD_ZR-40], [SUD_XT,SUD_YP,SUD_ZR-95], [-140,SUD_YP,-190], [-90,SUD_YP,-190], 14), sud_line([-90,SUD_YP,-190], [-9,SUD_YP,-190], 3)]);
module sud_bride2(r, e, rt) linear_extrude(height=e) difference() { hull() { circle(13, $fn=36); for (s=[-1,1]) translate([s*19, 0]) circle(7, $fn=24); } circle(rt, $fn=32); for (s=[-1,1]) translate([s*19,0]) circle(3.3, $fn=20); }
module sud_huile_retour() {
    sud_sweep(SUD_PHR, 9, 1.4, 28);
    translate([SUD_XT, SUD_YP, SUD_ZR-7]) sud_bride2(0, 7, 8.9);
    sud_o([-1.55, SUD_YP, -190], [-1,0,0]) rotate(90) sud_bride2(0, 7.5, 8.9);
    difference() { sud_cyl([-60, SUD_YP, -190], [-1,0,0], 10.6, 26); sud_cyl([-50, SUD_YP, -190], [-1,0,0], 8.8, 46); }         // manchon souple serti
}
module sud_huile_retour_vis() for (s=[-1,1]) sud_vis([SUD_XT+s*19, SUD_YP, SUD_ZR-7], [0,0,-1], 3, 17, 10, 6);
module sud_huile_retour_vis_bloc() for (s=[-1,1]) sud_vis([-9.05, SUD_YP+s*19, -190], [-1,0,0], 3, 9, 10, 6);
SUD_EA = sud_T(SUD_BA, SUD_YP, 0); SUD_ER = sud_T(-SUD_BA, SUD_YP, 0);
SUD_PEA = sud_join([sud_line(SUD_EA+[5,0,-8], SUD_EA+[5,0,-30]), sud_bez(SUD_EA+[5,0,-30], SUD_EA+[5,0,-62], [-115,5,-112], [-80,5,-112], 14), sud_line([-80,5,-112], [-6,5,-112], 3)]);
SUD_PER = sud_join([sud_line(SUD_ER+[-5,0,8], SUD_ER+[-5,0,60], 2), sud_bez(SUD_ER+[-5,0,60], SUD_ER+[-5,0,125], [-195,-32,116], [-130,-32,116], 16), sud_line([-130,-32,116], [-6,-32,116], 3)]);
module sud_eau_arrivee() { sud_sweep(SUD_PEA, 5, 0, 22); sud_banjo(SUD_EA, [1,0,0]); sud_raccord_moteur([-0.05,5,-112], 5); }
module sud_eau_sortie() { sud_sweep(SUD_PER, 5, 0, 22); sud_banjo(SUD_ER, [-1,0,0]); sud_raccord_moteur([-0.05,-32,116], 5); }
module sud_eau_arrivee_vis() sud_vis_banjo(SUD_EA, [1,0,0]);
module sud_eau_sortie_vis() sud_vis_banjo(SUD_ER, [-1,0,0]);

// ============================================================ KIT DE MONTAGE
module sud_joint_entree() sud_yz(SUD_XF-1.5, 1.5) sud_bride_entree(21);
module sud_joint_sortie() sud_xz(-123.5, 1.5) sud_bride_sortie(1);
module sud_goujons_entree() for (p=SUD_GOE) sud_goujon([SUD_XF+11, p[0], p[1]], [-1,0,0], 4, 36, 11, 14);
module sud_ecrous_entree() for (p=SUD_GOE) sud_ecrou([SUD_XF-13.55, p[0], p[1]], [-1,0,0]);
module sud_goujons_sortie() for (p=SUD_GOS) sud_goujon(sud_T(p[0], -114, p[1]), [0,-1,0], 4, 32, 8, 14);
module sud_ecrous_sortie() for (p=SUD_GOS) sud_ecrou(sud_T(p[0], -133.55, p[1]), [0,-1,0]);
module sud_rondelles(p, d) for (z=[-1.5, 10]) sud_tube(p+z*d, d, 9.5, 6.3, 1.5, 36);
module sud_joint_retour() translate([SUD_XT, SUD_YP, SUD_ZR]) sud_bride2(0, 1.5, 8.6);
module sud_joint_retour_bloc() sud_o([-0.02, SUD_YP, -190], [-1,0,0]) rotate(90) sud_bride2(0, 1.5, 8.6);

// ============================================================ CIRCUIT D'AIR : TUBES, DURITES, COLLIERS
SUD_RH = 27;                            // rayon extérieur des embouts et tubes rigides
SUD_ZA = 148;                           // hauteur du passage au-dessus de la boîte
SUD_YA = 300;                           // passage à gauche du moteur
SUD_ICE = [440, SUD_YA, -120];          // embout d'entrée de l'échangeur (sort vers -X, longueur 42)
SUD_ICS = [440, -300, -262];            // embout de sortie
SUD_PA1 = sud_join([sud_line([SUD_CO[0], SUD_CO[1], 36], [SUD_CO[0], SUD_CO[1], 74], 2),
    sud_bez([SUD_CO[0],SUD_CO[1],74], [SUD_CO[0],SUD_CO[1],116], [SUD_CO[0],SUD_CO[1]+32,SUD_ZA], [SUD_CO[0],SUD_CO[1]+76,SUD_ZA], 18), sud_line([SUD_CO[0],SUD_CO[1]+76,SUD_ZA], [SUD_CO[0],SUD_CO[1]+112,SUD_ZA], 2)]);
SUD_PA2 = sud_join([sud_line([SUD_CO[0],SUD_CO[1]+82,SUD_ZA], [SUD_CO[0],SUD_CO[1]+130,SUD_ZA], 2),
    sud_bez([SUD_CO[0],SUD_CO[1]+130,SUD_ZA], [SUD_CO[0],SUD_CO[1]+200,SUD_ZA], [-70,SUD_YA,SUD_ZA], [0,SUD_YA,SUD_ZA], 20), sud_line([0,SUD_YA,SUD_ZA], [190,SUD_YA,SUD_ZA], 4)]);
SUD_PA3 = sud_join([sud_line([158,SUD_YA,SUD_ZA], [198,SUD_YA,SUD_ZA], 2), sud_bez([198,SUD_YA,SUD_ZA], [330,SUD_YA,SUD_ZA], [268,SUD_YA,-120], [394,SUD_YA,-120], 34), sud_line([394,SUD_YA,-120], [432,SUD_YA,-120], 2)]);
SUD_TH = [300, 60];                     // axe du papillon (X, Z), parallèle à Y
SUD_YTH = -262;                         // extrémité de l'embout du papillon
SUD_PB2 = sud_line([318,-306,-178], [310,-322,-20], 12);          // tube rigide
SUD_DB = sud_u(SUD_PB2[12]-SUD_PB2[0]);
SUD_PB1 = sud_join([sud_line([432,-300,-262], [394,-300,-262], 2), sud_bez([394,-300,-262], [350,-300,-262], SUD_PB2[0]-54*SUD_DB, SUD_PB2[0]-6*SUD_DB, 18), sud_line(SUD_PB2[0]-6*SUD_DB, SUD_PB2[0]+30*SUD_DB, 2)]);
SUD_PB3 = sud_join([sud_line(SUD_PB2[12]-28*SUD_DB, SUD_PB2[12]+3*SUD_DB, 2), sud_bez(SUD_PB2[12]+3*SUD_DB, SUD_PB2[12]+44*SUD_DB, [300,-312,60], [300,-268,60], 18), sud_line([300,-268,60], [300,-234,60], 2)]);
module sud_durite(P) sud_sweep(P, SUD_RH+4.6, 4.3, 48);
module sud_tube_a() sud_sweep(SUD_PA2, SUD_RH, 2.2, 48);
SUD_CAP = (SUD_PB2[0]+SUD_PB2[12])/2;         // axe du bossage du capteur sur le tube rigide
module sud_tube_b() difference() {
    union() { sud_sweep(SUD_PB2, SUD_RH, 0, 48); sud_cyl(SUD_CAP, [0,-1,0], 13, 36, fn=36);
              translate(SUD_CAP+[0,-33.5,0]) rotate([90,0,0]) linear_extrude(height=5, center=true) hull() { circle(12, $fn=32); translate([0, 19]) circle(6.5, $fn=24); } }
    sud_sweep(sud_line(SUD_PB2[0]-(SUD_PB2[12]-SUD_PB2[0])*0.01, SUD_PB2[12]+(SUD_PB2[12]-SUD_PB2[0])*0.01, 2), SUD_RH-2.4, 0, 48);
    sud_cyl(SUD_CAP, [0,-1,0], 7.2, 50, fn=28);
    sud_cyl(SUD_CAP+[0,-26,19], [0,-1,0], 2.2, 20, fn=16);
}
module sud_capteur() translate(SUD_CAP+[0,-36.05,0]) rotate([90,0,0]) {
    translate([0,0,-24]) cylinder(r=5, h=24.1, $fn=28);
    translate([0,0,-12]) rotate_extrude($fn=36) translate([5.4,0]) circle(1.7, $fn=12);
    linear_extrude(height=5) difference() { hull() { circle(12, $fn=32); translate([0,19]) circle(6.5, $fn=24); } translate([0,19]) circle(2.8, $fn=20); }
    translate([0,-1,12]) rbox([22, 26, 16], 3);
    translate([0,-18,12]) difference() { rbox([18, 22, 13], 2.5); translate([0,-6,0]) rbox([14, 18, 9], 1.5); }
}
module sud_capteur_vis() sud_vis(SUD_CAP+[0,-41.1,19], [0,-1,0], 2.1, 13, 7, 4);
// collier à vis tangente, axe d, posé sur la durite
module sud_collier(p, d, a=0) { r = SUD_RH+4.75; sud_o(p, d) rotate(a) {
    difference() { cylinder(r=r+1, h=11, center=true, $fn=64); cylinder(r=r, h=12, center=true, $fn=64); }
    translate([r+3.8, 0, 0]) rotate([90,0,0]) { rbox([7, 13, 17], 1.6); cylinder(r=3, h=26, center=true, $fn=20); translate([0,0,12]) difference() { hex(7, 5); translate([0,0,3]) cube([8, 1.2, 5], center=true); } } } }
SUD_COL = [ [[SUD_CO[0],SUD_CO[1],50], [0,0,1], 180], [[SUD_CO[0],SUD_CO[1]+98,SUD_ZA], [0,1,0], 180], [[174,SUD_YA,SUD_ZA], [1,0,0], 180], [[414,SUD_YA,-120], [1,0,0], 180],
            [[414,-300,-262], [1,0,0], 180], [SUD_PB2[0]+15*SUD_DB, SUD_DB, 180], [SUD_PB2[12]-14*SUD_DB, SUD_DB, 180], [[300,-249,60], [0,1,0], 180] ];
module sud_collier_n(i) sud_collier(SUD_COL[i][0], SUD_COL[i][1], SUD_COL[i][2]);

// ============================================================ ÉCHANGEUR AIR/AIR
SUD_IZ = [-330, -70];
module sud_ech_faisceau() {
    H = SUD_IZ[1]-SUD_IZ[0]; n = 17; pz = H/n; m = 74; py = 536/m;
    sud_yz(442, 46) {
        for (k=[0:n]) translate([-268.2, SUD_IZ[0]+k*pz-2.2]) square([536.4, 4.4]);
        for (k=[0:n-1]) let(z0=SUD_IZ[0]+k*pz+2, z1=z0+pz-4) polygon(concat(
            [for (i=[0:m]) [-268+i*py, (i%2==0) ? z0 : z1-1.1]], [for (i=[m:-1:0]) [-268+i*py, (i%2==0) ? z0+1.1 : z1]]));       // ailettes ondulées
    }
    for (z=[SUD_IZ[0]-5, SUD_IZ[1]+5]) translate([465, 0, z]) cube([50, 536.4, 6], center=true);
}
module sud_ech_boite(s) {
    H = SUD_IZ[1]-SUD_IZ[0]+16; zc = (SUD_IZ[0]+SUD_IZ[1])/2; e = s > 0 ? SUD_ICE : SUD_ICS;
    difference() {
        union() {
            translate([465, s*300, zc]) rbox([58, 62, H], 14, 24);
            translate([465, s*274.3, zc]) rbox_v([62, 12, H], 2);                                             // collet serti sur le faisceau
            for (z=[zc-90, zc-45, zc, zc+45, zc+90]) translate([465, s*302, z]) rbox([61, 64, 4], 1.8, 10);
            sud_cyl(e+[4,0,0], [-1,0,0], 33, 8, 29, 48); sud_cyl(e, [-1,0,0], SUD_RH, 42, fn=48);
            for (z=[-1,1]) translate([465, s*300, zc+z*(H/2+6)]) { cylinder(r=8, h=18, center=true, $fn=28); }             // pions de fixation
        }
        translate([465, s*298, zc]) rbox([50, 52, H-8], 11, 16);
        sud_cyl(e+[20,0,0], [-1,0,0], SUD_RH-3, 80, fn=48);
    }
}

// ============================================================ CONTEXTE
SUD_CY = [-132, -44, 44, 132];
module sud_ctx_moteur() {
    translate([95, 0, -130]) rbox([190, 430, 259.9], 10, 16);                                               // bloc
    translate([95, 0, 65]) rbox([190, 430, 130], 6, 16);                                                    // culasse
    translate([95, 0, 156]) rbox([170, 410, 60], 18, 20);                                                   // couvre-culasse
    translate([100, 0, -292]) rbox([170, 380, 70], 16, 16);                                                 // carter d'huile
    sud_cyl([95, -215, -190], [0,-1,0], 62, 28, fn=64);                                                     // poulie de vilebrequin
}
module sud_ctx_collecteur_ech() difference() {
    union() {
        sud_yz(-10, 9.95) { for (y=SUD_CY) translate([y, 48]) hull() { circle(24, $fn=36); for (s=[-1,1]) translate([s*26, s*14]) circle(8, $fn=24); } translate([0, 48]) square([300, 16], center=true); }
        for (y=SUD_CY) sud_sweep(sud_bez([-6,y,48], [-30,y,48], [-46,y*0.96,46], [-48,y*0.88,42], 10), 20, 0, 28);
        sud_sweep(sud_line([-48,-128,42], [-48,128,42], 2), 21, 0, 36); for (s=[-1,1]) translate([-48, s*128, 42]) sphere(21, $fn=36);
        sud_sweep(sud_join([sud_bez([-44,SUD_YT,40], [-62,SUD_YT,34], [-70,SUD_YT,SUD_ZI], [-84,SUD_YT,SUD_ZI], 8), sud_line([-84,SUD_YT,SUD_ZI], [-90,SUD_YT,SUD_ZI])]), 26, 0, 36);
        sud_yz(SUD_XF, 14) hull() for (p=SUD_GOE) translate(p) circle(10.5, $fn=32);
    }
    sud_sweep(sud_join([sud_bez([-48,SUD_YT,40], [-62,SUD_YT,34], [-70,SUD_YT,SUD_ZI], [-84,SUD_YT,SUD_ZI], 8), sud_line([-84,SUD_YT,SUD_ZI], [-101,SUD_YT,SUD_ZI])]), 21, 0, 36);
    for (p=SUD_GOE) sud_cyl([SUD_XF-1, p[0], p[1]], [1,0,0], 4.1, 13, fn=24);
}
module sud_ctx_collecteur_ech_ecrous() for (y=SUD_CY, s=[-1,1]) sud_ecrou([-10, y+s*26, 48+s*14], [-1,0,0], 13, 8, 0.01);
SUD_YK = -196;                          // axe vertical du catalyseur et du filtre à particules
SUD_PK = sud_join([sud_line([SUD_XT,-123.6,SUD_ZT], [SUD_XT,-142,SUD_ZT], 2), sud_bez([SUD_XT,-142,SUD_ZT], [SUD_XT,-176,SUD_ZT], [SUD_XT,SUD_YK,SUD_ZT-20], [SUD_XT,SUD_YK,SUD_ZT-58], 16), sud_line([SUD_XT,SUD_YK,SUD_ZT-58], [SUD_XT,SUD_YK,SUD_ZT-66], 1)]);
module sud_ctx_catalyseur() {
    difference() { union() { sud_xz(-133.5, 9.95) sud_bride_sortie(1); sud_sweep(SUD_PK, 34.5, 0, 40); }
                   sud_sweep(concat([[SUD_XT,-120,SUD_ZT]], SUD_PK, [[SUD_XT,SUD_YK,SUD_ZT-70]]), 32, 0, 40); }
    translate([SUD_XT, SUD_YK, 0]) rotate_extrude($fn=80) polygon([[32,-95],[34.5,-95],[36,-100],[58,-124],[60,-130],[60,-222],[66,-224],[66,-232],[60,-234],[60,-346],[58,-352],[30,-376],[28,-382],[28,-404],[25.5,-404],[25.5,-381],[28,-374],[56,-350],[57.5,-345],[57.5,-130],[56,-126],[34,-101],[32,-97]]);
    for (z=[-240, -349]) sud_cyl([SUD_XT-57, SUD_YK, z], [-1,0,0.3], 4, 20, fn=20);                        // prises de pression différentielle
}
module sud_ctx_monolithe(z, h) translate([SUD_XT, SUD_YK, z]) cylinder(r=57, h=h, $fn=72);
module sud_ctx_collecteur_adm() difference() {
    union() {
        translate([300, 0, 60]) rotate([90,0,0]) translate([0,0,-172]) rcyl(40, 342, 12, 56);
        for (y=SUD_CY) sud_sweep(sud_bez([193,y,70], [240,y,70], [262,y,86], [292,y,74], 12), 22, 0, 28);
        sud_yz(190.05, 9) { for (y=SUD_CY) translate([y,70]) circle(27, $fn=36); translate([0,70]) square([320, 22], center=true); }
        for (y=[-120:40:120]) translate([300, y, 60]) rotate([90,0,0]) cylinder(r=42, h=4, center=true, $fn=56);
        sud_xz(-176, 10) translate([300, 60]) rrect(74, 74, 10);
    }
    sud_cyl([300, -180, 60], [0,1,0], 25, 60, fn=48);
}
// boîtier papillon : corps, embout, moteur, volet
module sud_papillon() {
    difference() {
        union() {
            sud_xz(-186, 9.95) translate([300,60]) rrect(74, 74, 10);
            sud_cyl([300,-180,60], [0,-1,0], 33, 52, fn=56);
            sud_cyl([300,-230,60], [0,-1,0], SUD_RH, -SUD_YTH-230, fn=48);
            translate([300, -206, 100]) rbox([74, 40, 34], 8, 20);                                          // moteur et engrenage
            translate([344, -206, 60]) rbox([22, 40, 60], 7, 20);
        }
        sud_cyl([300,-170,60], [0,-1,0], 24, 120, fn=48);
        sud_cyl([272.5, -206, 60], [1,0,0], 4.1, 55, fn=24);
        for (s=[-1,1], t=[-1,1]) sud_cyl([300+s*30, -170, 60+t*30], [0,-1,0], 3, 17, fn=20);
    }
}
module sud_papillon_volet() translate([300, -206, 60]) {
    rotate([12,0,0]) rotate([90,0,0]) cylinder(r=23.6, h=2, center=true, $fn=48); rotate([0,90,0]) cylinder(r=4, h=54, center=true, $fn=24); }
