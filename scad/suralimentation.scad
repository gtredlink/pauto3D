// Thème SURALIMENTATION — turbo essence à wastegate pneumatique et circuit d'air suralimenté (échangeur air/air).
// Repère véhicule : X vers l'avant, Y vers la gauche (boîte de vitesses), Z vers le haut. Unités : mm.
// Origine : face échappement de la culasse (X = 0), milieu du moteur (Y = 0), plan de joint de culasse (Z = 0).
// Moteur transversal : échappement et turbo à l'arrière (X < 0, côté tablier), admission à l'avant (X > 190),
// échangeur en façade (X = 465). Axe du turbo parallèle au vilebrequin : turbine côté distribution (-Y),
// compresseur côté boîte (+Y), entrée d'air axiale par +Y.
// Sens de rotation commun aux deux roues (vu de +Y) : haut -> arrière -> bas -> avant. La volute de turbine se
// referme dans ce sens depuis l'entrée (en haut) ; celle du compresseur s'ouvre dans ce sens jusqu'à la sortie
// (à l'avant, vers le haut).
// Wastegate : la capsule sous pression POUSSE la tige vers -Y ; levier et clapet sont du même côté de l'axe,
// donc le clapet s'écarte de son siège vers la sortie (-Y) et les gaz contournent la roue.
// Géométrie représentative de la famille, sans référence de produit. L'éclaté est fait par le visualiseur.
include <common.scad>

// ============================================================ OUTILS
function sur_u(v) = v / norm(v);
function sur_tan(P) = [for (i=[0:len(P)-1]) sur_u(P[min(i+1, len(P)-1)] - P[max(i-1, 0)])];
function sur_n0(t) = let(a = abs(t[2]) > 0.9 ? [1,0,0] : [0,0,1]) sur_u(a - (a*t)*t);
function sur_pt(T, i, acc) = i >= len(T) ? acc : sur_pt(T, i+1, concat(acc, [sur_u(acc[i-1] - (acc[i-1]*T[i])*T[i])]));
function sur_bez(a, b, c, d, n=16) = [for (i=[0:n]) let(t=i/n) pow(1-t,3)*a + 3*pow(1-t,2)*t*b + 3*(1-t)*t*t*c + pow(t,3)*d];
function sur_line(a, b, n=1) = [for (i=[0:n]) a + (b-a)*i/n];
function sur_join(L) = [for (k=[0:len(L)-1]) for (i=[(k==0 ? 0 : 1):len(L[k])-1]) L[k][i]];
function sur_quad(a, b, c, d) = [[a,b,c],[a,c,d]];
// tube balayé, tout en triangles : R rayon extérieur (scalaire ou liste), wall épaisseur (0 = plein)
function sur_mesh(P, R, wall=0, sides=32) = let(
    n = len(P), T = sur_tan(P), N = sur_pt(T, 1, [sur_n0(T[0])]), K = n*sides, e = (n-1)*sides,
    ring = function(d) [for (i=[0:n-1]) let(B = cross(N[i], T[i]), r = (is_list(R) ? R[i] : R) - d)
             for (j=[0:sides-1]) let(a=360*j/sides) P[i] + r*cos(a)*N[i] + r*sin(a)*B],
    side = [for (i=[0:n-2], j=[0:sides-1]) let(k=(j+1)%sides) each sur_quad(i*sides+j, i*sides+k, (i+1)*sides+k, (i+1)*sides+j)])
    wall <= 0 ? [ring(0), concat(side, [for (j=[1:sides-2]) [0, j+1, j]], [for (j=[1:sides-2]) [e, e+j, e+j+1]])]
    : [concat(ring(0), ring(wall)), concat(side,
         [for (i=[0:n-2], j=[0:sides-1]) let(k=(j+1)%sides) each sur_quad(K+i*sides+j, K+(i+1)*sides+j, K+(i+1)*sides+k, K+i*sides+k)],
         [for (j=[0:sides-1]) let(k=(j+1)%sides) each sur_quad(k, j, K+j, K+k)],
         [for (j=[0:sides-1]) let(k=(j+1)%sides) each sur_quad(e+j, e+k, K+e+k, K+e+j)])];
module sur_sweep(P, R, wall=0, sides=32) let(m = sur_mesh(P, R, wall, sides)) polyhedron(points=m[0], faces=m[1], convexity=10);
module sur_o(p, d) let(u=sur_u(d)) translate(p) rotate([0, acos(u[2]), atan2(u[1], u[0])]) children();   // +Z local -> d
module sur_cyl(p, d, r, h, r2=undef, fn=32) sur_o(p, d) cylinder(r1=r, r2=is_undef(r2) ? r : r2, h=h, $fn=fn);
module sur_tube(p, d, ro, ri, h, fn=32) sur_o(p, d) difference() { cylinder(r=ro, h=h, $fn=fn); translate([0,0,-1]) cylinder(r=ri, h=h+2, $fn=fn); }
module sur_xz(y0, h) translate([0, y0+h, 0]) rotate([90, 0, 0]) linear_extrude(height=h, convexity=8) children();      // 2D = (X, Z)
module sur_yz(x0, h) multmatrix([[0,0,1,x0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) linear_extrude(height=h, convexity=8) children();   // 2D = (Y, Z)
// écrou, vis, goujon (filet suggéré)
module sur_ecrou(p, d, s=13, h=8, ri=4) sur_o(p, d) difference() {
    union() { intersection() { hex(s, h); cylinder(r1=s*0.5+0.4, r2=s*0.5+0.4+h, h=h, $fn=32); translate([0,0,-0]) cylinder(r2=s*0.5+0.4, r1=s*0.5+0.4+h, h=h, $fn=32); }
              cylinder(r=s*0.66, h=1.6, $fn=32); }
    translate([0,0,-1]) cylinder(r=ri+0.15, h=h+2, $fn=24); }
module sur_filet(r, L, pas=1.5) { n = floor(L/pas); rotate_extrude($fn=24) polygon(concat([[0,0]], [for (i=[0:n-1]) each [[r-0.55, i*pas], [r, (i+0.5)*pas]]], [[r-0.55, n*pas], [r-0.55, L], [0, L]])); }
module sur_goujon(p, d, r, L, f1, f2) sur_o(p, d) { sur_filet(r, f1); translate([0,0,f1-eps]) cylinder(r=r-0.2, h=L-f1-f2+2*eps, $fn=24); translate([0,0,L-f2]) sur_filet(r, f2); }
module sur_vis(p, d, r, L, s, h) sur_o(p, d) { translate([0,0,-L]) sur_filet(r, L); translate([0,0,-eps]) { cylinder(r=s*0.68, h=1.4, $fn=32); hex(s, h); } }

// ============================================================ COTES DU TURBO
SUR_XT = -180; SUR_ZT = -30;            // axe du turbo
SUR_YT = -60;                           // plan médian de la volute de turbine
SUR_YB = 34;                            // face du flasque compresseur
SUR_CO = [SUR_XT+53, 53, SUR_ZT];       // axe de la sortie du compresseur (vers +Z)
SUR_YP = 5;                             // plan des orifices d'huile et d'eau de la cartouche
function sur_T(a, y, b) = [SUR_XT+a, y, SUR_ZT+b];          // point relatif à l'axe du turbo
module sur_axe() translate([SUR_XT, 0, SUR_ZT]) rotate([-90, 0, 0]) children();                         // z local = Y
module sur_rev(pts, fn=72) sur_axe() rotate_extrude($fn=fn, convexity=8) polygon(pts);                  // profil (r, y)
// --- volutes : la section reste tangente au cylindre intérieur Rin, son rayon varie avec l'angle
function sur_rt(t) = 21 - 14*t;                             // turbine : 21 -> 7
function sur_rc(t) = 6 + 11*t;                              // compresseur : 6 -> 17
SUR_NV = 66;
SUR_VT = [for (i=[0:SUR_NV]) let(t=i/SUR_NV, th=90+330*t, R=30+sur_rt(t)) sur_T(R*cos(th), SUR_YT, R*sin(th))];
SUR_VC = [for (i=[0:SUR_NV]) let(t=i/SUR_NV, th=30+330*t, r=sur_rc(t), R=36+r) sur_T(R*cos(th), 36+r, R*sin(th))];
SUR_RT = [for (i=[0:SUR_NV]) sur_rt(i/SUR_NV)];
SUR_RC = [for (i=[0:SUR_NV]) sur_rc(i/SUR_NV)];
function sur_plus(L, d) = [for (x=L) x+d];
// contours des roues : a = 0 à l'extrémité axiale, 90 à la périphérie
function sur_hubT(a) = [23-16.5*cos(a), -82+29*sin(a)];
function sur_shrT(a) = [23-4*cos(a), -82+19*sin(a)];
function sur_hubC(a) = [26-20*cos(a), 72-35*sin(a)];
function sur_shrC(a) = [26-7*cos(a), 72-31*sin(a)];

// ============================================================ CARTER DE TURBINE
SUR_ZI = SUR_ZT + 51;                   // axe de la bride d'entrée
SUR_XF = -100;                          // face de la bride du collecteur
SUR_GOE = [for (s=[-1,1], t=[-1,1]) [SUR_YT+s*34, SUR_ZI+t*32]];                 // goujons d'entrée (Y, Z)
SUR_GOS = [[47,12], [5,-48], [-62,-8], [8,60]];                                   // goujons de sortie (rel. X, Z)
SUR_PWG = [-35, 35];                    // orifice de décharge (rel.)
SUR_WGA = [52, -98];                    // axe du levier de wastegate (z rel., y)
SUR_ROD = [-101, 24];                   // axe de la tige et de la capsule (rel. X, Z)
module sur_oval(d) translate([SUR_XT, SUR_ZT]) hull() { circle(31+d, $fn=64); translate([-36, 38]) circle(20+d, $fn=48); }
module sur_bride_sortie(d, jeu=0) difference() {
    union() { sur_oval(9); for (p=SUR_GOS) hull() { translate([SUR_XT+p[0], SUR_ZT+p[1]]) circle(10, $fn=32); translate([SUR_XT+p[0]*0.6, SUR_ZT+p[1]*0.6]) circle(14, $fn=32); } }
    sur_oval(d); for (p=SUR_GOS) translate([SUR_XT+p[0], SUR_ZT+p[1]]) circle(4.4+jeu, $fn=24); }
module sur_bride_entree(ri) difference() {
    hull() for (p=SUR_GOE) translate(p) circle(10.5, $fn=32);
    translate([SUR_YT, SUR_ZI]) circle(ri, $fn=48); for (p=SUR_GOE) translate(p) circle(4.5, $fn=24); }
module sur_carter_turbine() difference() {
    union() {
        sur_sweep(SUR_VT, sur_plus(SUR_RT, 4.5), 0, 36);
        sur_cyl([SUR_XF-1.5-12, SUR_YT, SUR_ZI], [-1,0,0], 27, 78, 25.5, 48);
        sur_yz(SUR_XF-1.5-12, 12) sur_bride_entree(20.9);
        sur_rev([[0,-84],[37,-84],[37,-39],[33.5,-35],[33.5,-29],[37,-28],[40,-27],[40,-24],[0,-24]]);
        sur_xz(-122, 42) sur_oval(5);
        sur_xz(-122, 9) sur_bride_sortie(-3);
        sur_cyl(sur_T(-50, SUR_WGA[1], SUR_WGA[0]), [-1,0,0], 8.5, 26, 7.5);                              // palier de l'axe de wastegate
        for (a=[215, 262, 310]) sur_axe() rotate(-a) translate([34, 0, -61]) cube([26, 5, 6], center=true);     // nervures
    }
    sur_sweep(SUR_VT, SUR_RT, 0, 28);
    sur_cyl([SUR_XF, SUR_YT, SUR_ZI], [-1,0,0], 21, 81.5, fn=48);
    sur_rev(concat([[0,-23],[30,-23],[30,-50],[36,-50],[36,-66]], [for (a=[90:-10:0]) sur_shrT(a)+[0.8,0]], [[22,-87],[0,-87]]));
    sur_xz(-123, 37) sur_oval(0);
    sur_cyl(sur_T(SUR_PWG[0], -88, SUR_PWG[1]), [0,1,0], 9, 20);
    sur_cyl(sur_T(-40, SUR_WGA[1], SUR_WGA[0]), [-1,0,0], 4.2, 50);
    for (p=SUR_GOS) sur_cyl(sur_T(p[0], -123, p[1]), [0,1,0], 4.1, 20, fn=24);
}
// levier extérieur + axe + bras + clapet
module sur_levier() {
    difference() {
        translate([SUR_XT-97, 0, 0]) sur_yz(0, 6) hull() { translate([SUR_WGA[1], SUR_ZT+SUR_WGA[0]]) circle(8.5, $fn=36); translate([SUR_WGA[1], SUR_ZT+SUR_ROD[1]]) circle(7, $fn=36); }
        sur_cyl(sur_T(-100, SUR_WGA[1], SUR_ROD[1]+13), [1,0,0], 3, 12, fn=24);
    }
    sur_cyl(sur_T(-99, SUR_WGA[1], SUR_WGA[0]), [1,0,0], 4, 67);
    sur_cyl(sur_T(-107, SUR_WGA[1], SUR_ROD[1]), [1,0,0], 3, 16, fn=24);                                  // tourillon de la tige
    sur_cyl(sur_T(-107.5, SUR_WGA[1], SUR_ROD[1]), [1,0,0], 4.8, 2.4, fn=24);                             // arrêt
    hull() { sur_cyl(sur_T(-40, SUR_WGA[1], SUR_WGA[0]), [1,0,0], 5.5, 9); sur_cyl(sur_T(SUR_PWG[0], SUR_WGA[1]-2.5, SUR_PWG[1]), [0,1,0], 5, 5); }
    sur_cyl(sur_T(SUR_PWG[0], SUR_WGA[1]-4, SUR_PWG[1]), [0,1,0], 3, 12, fn=24);
    sur_cyl(sur_T(SUR_PWG[0], -91, SUR_PWG[1]), [0,1,0], 11, 5, 12);                                      // clapet, sur son siège (y = -86)
}

// ============================================================ CARTOUCHE CENTRALE (CHRA) : corps, arbre + roue de turbine, roue de compresseur
module sur_chra_corps() difference() {
    union() {
        sur_rev([[0,-50],[29.6,-50],[29.6,-24],[40,-24],[40,-21],[37,-20],[31,-19],[29,-14],[29,18],[34,24],[44,27.9],[57.5,27.9],[57.5,34],[14,34],[12,35.4],[0,35.4]]);
        sur_cyl(sur_T(0, SUR_YP, 20), [0,0,1], 11, 16);                                                   // bossage arrivée d'huile
        for (s=[-1,1]) sur_cyl(sur_T(s*20, SUR_YP, 0), [s,0,0], 12, 16);                                  // bossages d'eau
        translate([0, 0, SUR_ZT-36]) linear_extrude(height=20) hull() { translate([SUR_XT, SUR_YP]) circle(13, $fn=36); for (s=[-1,1]) translate([SUR_XT+s*19, SUR_YP]) circle(7, $fn=24); }   // bride de retour d'huile
    }
    sur_rev([[0,-51],[8.5,-51],[8.5,-44],[4.5,-44],[4.5,28],[7.5,28],[7.5,36.5],[0,36.5]], 48);
    sur_rev([[14,-51],[26,-51],[26,-49],[14,-49]], 60);                                                   // embouti de l'écran thermique
    sur_cyl(sur_T(0, SUR_YP, 22), [0,0,1], 6.2, 20);
    for (s=[-1,1]) sur_cyl(sur_T(s*22, SUR_YP, 0), [s,0,0], 6.2, 20);
    sur_cyl(sur_T(0, SUR_YP, 0), [0,0,1], 2, 30, fn=20);                                                  // canal d'huile vers les paliers
    sur_cyl(sur_T(0, SUR_YP, 0), [0,0,-1], 8, 42);                                                        // puits de retour d'huile
    sur_rev([[15,-40],[21,-40],[21,-5],[15,-5]], 60);                                                     // chambre d'eau, côté turbine
    for (s=[-1,1]) sur_cyl(sur_T(s*18, SUR_YP, 0), [0,-1,0], 2.8, 12, fn=20);                             // liaison orifices / chambre
    for (s=[-1,1]) sur_cyl(sur_T(s*15.2, SUR_YP, 0), [s,0,0], 5, 10);
    for (s=[-1,1]) sur_cyl(sur_T(s*19, SUR_YP, -24), [0,0,-1], 3.1, 20, fn=20);
}
// pale : surface entre moyeu et contour extérieur, angle phi(a), demi-épaisseur e
module sur_pale(k, comp, a0=0) {
    n = 10; m = 3;
    phi = function(a) comp ? -55*pow(cos(a), 1.5) + 28*pow(sin(a), 3) : 48*pow(cos(a), 1.6);   // rotation vers -a : bord d'attaque en avance et sortie en arrière (compresseur), échappement en arrière (turbine)
    pt = function(i, j, s) let(a = a0+(90-a0)*i/n, h = comp ? sur_hubC(a) : sur_hubT(a), t = comp ? sur_shrC(a) : sur_shrT(a),
        q = (h-[0.8, comp ? 0 : 0]) + (t-h+[0.8,0])*j/m, e = (comp ? 0.55 : 0.8)*(1.5-0.8*j/m), f = phi(a) + s*e/max(q[0],1)*57.3) [q[0]*cos(f), q[0]*sin(f), q[1]];
    W = m+1; Q = (n+1)*W;
    P = [for (s=[-1,1], i=[0:n], j=[0:m]) pt(i, j, s)];
    F = concat(
        [for (i=[0:n-1], j=[0:m-1]) let(a=i*W+j) each sur_quad(a, a+1, a+W+1, a+W)],
        [for (i=[0:n-1], j=[0:m-1]) let(a=Q+i*W+j) each sur_quad(a, a+W, a+W+1, a+1)],
        [for (i=[0:n-1]) each sur_quad(i*W, (i+1)*W, Q+(i+1)*W, Q+i*W)],
        [for (i=[0:n-1]) each sur_quad(i*W+m, Q+i*W+m, Q+(i+1)*W+m, (i+1)*W+m)],
        [for (j=[0:m-1]) each sur_quad(j, Q+j, Q+j+1, j+1)],
        [for (j=[0:m-1]) each sur_quad(n*W+j, n*W+j+1, Q+n*W+j+1, Q+n*W+j)]);
    rotate(k) polyhedron(points=P, faces=F, convexity=6);
}
module sur_roue_turbine() {
    sur_rev(concat([[0,-88]], [for (i=[0:4]) [4.5*sin(i*22.5), -84-4*cos(i*22.5)]], [for (a=[0:10:90]) sur_hubT(a)-[0.05,0]], [[23,-51.6],[8,-51.2],[8,-44.5],[4,-44],[0,-44]]), 60);
    sur_axe() for (i=[0:10]) sur_pale(i*360/11, false);
}
module sur_arbre() sur_rev([[0,-43.98],[4,-43.98],[4,34.8],[3,35.6],[3,80],[2.4,80.6],[0,80.6]], 32);
module sur_roue_compresseur() difference() {
    union() {
        sur_rev(concat([[0,75]], [[5.4,75],[6,74]], [for (a=[0:10:90]) sur_hubC(a)-[0.05,0]], [[26,36],[8,35.8],[0,35.8]]), 60);
        sur_axe() for (i=[0:5]) { sur_pale(i*60, true); sur_pale(i*60+30, true, 32); }                     // 6 pales et 6 intercalaires
    }
    sur_rev([[0,30],[3.15,30],[3.15,90],[0,90]], 32);
}
module sur_ecrou_arbre() sur_ecrou(sur_T(0, 75, 0), [0,1,0], 8, 5, 3);

// ============================================================ CARTER DE COMPRESSEUR
SUR_YE = 125;                           // face d'entrée d'air
SUR_RV = [19.2, -52.6];                 // axe du clapet de recirculation (rel.)
SUR_LUG = [for (a=[143, 190]) 75*[cos(a), sin(a)]];                                // pattes du support de capsule
SUR_LN = 63*[cos(112), sin(112)];       // patte du support d'électrovanne
SUR_NPR = [SUR_CO[0], 80, SUR_ZT+50];   // embout de pression (sortie compresseur), vers +Y
SUR_DPA = [-0.75, 0, 0.66];
SUR_NPA = [SUR_XT, 112, SUR_ZT] + 27*sur_u(SUR_DPA);   // embout d'aspiration (entrée compresseur), incliné vers l'arrière
module sur_embout(p, d, L=16) { sur_cyl(p, d, 3.1, L, fn=20); sur_cyl(p-2*sur_u(d), d, 5, 4, fn=24); }
module sur_carter_compresseur() difference() {
    union() {
        sur_sweep(SUR_VC, sur_plus(SUR_RC, 3.5), 0, 36);
        sur_cyl(SUR_CO, [0,0,1], 20.5, 64, 27, 48); sur_cyl(SUR_CO+[0,0,64-eps], [0,0,1], 27, 33, fn=48); sur_cyl(SUR_CO+[0,0,97-2*eps], [0,0,1], 27, 1.5, 25.8, 48);
        sur_rev([[0,34],[58,34],[58,24],[64,24],[64,39],[50,44],[40,56],[34,64],[27.5,70],[27.5,118],[29,119],[29,122],[27.5,124],[27.5,125],[0,125]]);
        for (p=SUR_LUG) sur_xz(34, 9) hull() { translate([SUR_XT+p[0], SUR_ZT+p[1]]) circle(7.5, $fn=32); translate([SUR_XT+p[0]*0.75, SUR_ZT+p[1]*0.75]) circle(10, $fn=32); }
        sur_xz(40, 20) hull() { translate([SUR_XT+SUR_LN[0], SUR_ZT+SUR_LN[1]]) circle(7, $fn=32); translate([SUR_XT+SUR_LN[0]*0.7, SUR_ZT+SUR_LN[1]*0.7]) circle(8, $fn=32); }
        sur_cyl(sur_T(SUR_RV[0], 50, SUR_RV[1]), [0,1,0], 19, 34, 20, 48);                                // siège du clapet de recirculation
        sur_xz(78, 6) sur_bride_rv(1);
        hull() { sur_cyl(sur_T(SUR_RV[0], 66, SUR_RV[1]), [0,1,0], 13, 16); sur_cyl(sur_T(SUR_RV[0]*0.3, 66, SUR_RV[1]*0.3), [0,1,0], 12, 16); }   // canal de retour vers l'entrée
        sur_embout(SUR_NPR, [0,1,0]); sur_embout(SUR_NPA, SUR_DPA);
        sur_cyl(SUR_NPR-[0,8,0], [0,1,0], 7, 8);
    }
    sur_sweep(SUR_VC, SUR_RC, 0, 28);
    sur_cyl(SUR_CO-[0,0,eps], [0,0,1], 17, 64, 23.5, 48); sur_cyl(SUR_CO+[0,0,64-3*eps], [0,0,1], 23.5, 40, fn=48);
    sur_rev(concat([[0,33],[46,33],[46,38],[30,39.5],[26.8,41]], [for (a=[80:-10:0]) sur_shrC(a)+[0.8,0]], [[20,80],[24,92],[24.5,126],[0,126]]));
    sur_rev([[0,23],[58,23],[58,34],[0,34]]);
    sur_cyl(sur_T(SUR_RV[0], 62, SUR_RV[1]), [0,1,0], 13.3, 30, fn=48);
    sur_cyl(sur_T(SUR_RV[0], 74, SUR_RV[1]), [-SUR_RV[0], 0, -SUR_RV[1]], 6, 42);
    for (p=SUR_LUG) sur_cyl(sur_T(p[0], 33, p[1]), [0,1,0], 3.1, 9, fn=20);
    sur_cyl(sur_T(SUR_LN[0], 50, SUR_LN[1]), [0,1,0], 3.1, 12, fn=20);
    for (p=SUR_VRV) translate([0,0,0]) sur_cyl([p[0], 70, p[1]], [0,1,0], 2.6, 20, fn=20);
    sur_cyl(SUR_NPR-[0,12,0], [0,1,0], 1.6, 40, fn=16); sur_cyl(SUR_NPA-6*sur_u(SUR_DPA), SUR_DPA, 1.6, 40, fn=16);
}
module sur_circlip() sur_axe() translate([0,0,25.4]) linear_extrude(height=2.4) difference() { circle(57.9, $fn=96); circle(53, $fn=96); rotate(-60) translate([55,0]) square([14, 10], center=true); }
// collier en V turbine / cartouche
module sur_collier_v() difference() {
    union() {
        sur_rev([[37.4,-30.5],[42,-29],[45.5,-29],[45.5,-19],[42,-19],[37.4,-17.5],[37.4,-19.6],[40.3,-20.8],[40.3,-27.2],[37.4,-28.4]]);
        for (s=[-1,1]) translate(sur_T(-14, -24, -46)) rotate([0, -15, 0]) translate([s*6, 0, -4]) cube([3, 11, 13], center=true);
        translate(sur_T(-14, -24, -46)) rotate([0, -15, 0]) translate([0, 0, -5]) rotate([0, 90, 0]) { cylinder(r=2.8, h=34, center=true, $fn=20); translate([0,0,-13]) hex(9, 5); translate([0,0,8]) hex(9, 5); }
    }
    sur_cyl(sur_T(-9.5, -40, -36), [0,1,0], 2, 30, fn=12);
}

// ============================================================ CAPSULE DE WASTEGATE, TIGE, SUPPORT
SUR_NCA = sur_T(SUR_ROD[0], 78, SUR_ROD[1]);                                        // embout de la capsule, vers +Y
module sur_capsule() {
    difference() { translate([SUR_XT+SUR_ROD[0], 0, SUR_ZT+SUR_ROD[1]]) rotate([-90,0,0]) rotate_extrude($fn=64)
        polygon([[0,34],[21,34],[25,37],[26,41],[26,51],[29,52],[29,56],[25.5,57],[25.5,66],[22,72],[12,75],[8,78],[0,78]]);
        sur_cyl(sur_T(SUR_ROD[0], 30, SUR_ROD[1]), [0,1,0], 2.8, 10, fn=24); }
    sur_embout(SUR_NCA, [0,1,0]);
}
module sur_support_capsule() {
    difference() {
        sur_xz(30.8, 3.2) difference() {
            hull() { translate([SUR_XT+SUR_ROD[0], SUR_ZT+SUR_ROD[1]]) circle(19, $fn=48); for (p=SUR_LUG) translate([SUR_XT+p[0], SUR_ZT+p[1]]) circle(7.5, $fn=32); }
            for (p=SUR_LUG) translate([SUR_XT+p[0], SUR_ZT+p[1]]) circle(3.2, $fn=20);
            translate([SUR_XT+SUR_ROD[0], SUR_ZT+SUR_ROD[1]]) circle(5, $fn=24);
        }
        sur_cyl(sur_T(0, 20, 0), [0,1,0], 64.6, 20, fn=96);
    }
    for (p=SUR_LUG) sur_vis(sur_T(p[0], 30.8, p[1]), [0,-1,0], 3, 10, 10, 5);
}
module sur_tige() {
    P = sur_T(SUR_ROD[0], 0, SUR_ROD[1]);
    sur_cyl(P+[0,-88,0], [0,1,0], 2.6, 123, fn=24);
    difference() { union() { sur_cyl(P+[-2.8,SUR_WGA[1],0], [1,0,0], 8, 5.6); sur_cyl(P+[0,-92,0], [0,1,0], 3.8, 16, fn=24); }
                   sur_cyl(P+[-5,SUR_WGA[1],0], [1,0,0], 3.2, 12, fn=24); }
    sur_o(P+[0,-76,0], [0,1,0]) hex(8, 5);                                                                 // contre-écrou de réglage
    translate(P+[0,-71.01,0]) rotate([-90,0,0]) sur_filet(3, 24, 1.2);
}

// ============================================================ ÉLECTROVANNE DE RÉGULATION (3 voies) + FLEXIBLES
SUR_EV = [-228, 80, 74];
SUR_EN = [[SUR_EV+[-15,0,-10], [-1,0,0]], [SUR_EV+[15,0,12], [1,0,0]], [SUR_EV+[0,0,-29], [0,0,-1]]];     // capsule, pression, entrée d'air
module sur_electrovanne() {
    translate(SUR_EV) {
        translate([0,0,-29]) rcyl(15, 46, 2.5, 48);
        translate([0,0,16]) cylinder(r=12.5, h=8, $fn=40);
        for (z=[-4, 2]) translate([0,0,z]) cylinder(r=15.6, h=2.5, $fn=48);
        translate([0, 6, 28]) difference() { rbox_v([20, 26, 18], 4); translate([0, 6, 2]) rbox([14, 22, 12], 2); }          // connecteur, ouvert vers +Y
        for (s=[-1,1]) translate([s*4, 8, 30]) cube([1, 16, 3], center=true);
    }
    for (e=SUR_EN) sur_embout(e[0], e[1]);
}
module sur_support_ev() {
    L = sur_T(SUR_LN[0], 0, SUR_LN[1]);
    sur_xz(60, 3) difference() { hull() { translate([L[0], L[2]]) circle(7, $fn=32); translate([SUR_EV[0]+8, SUR_EV[2]-14]) circle(8, $fn=32); translate([SUR_EV[0]-6, SUR_EV[2]+8]) circle(7, $fn=32); }
                                 translate([L[0], L[2]]) circle(3.2, $fn=20); }
    translate([SUR_EV[0], 63.6, SUR_EV[2]-2]) cube([14, 1.5, 18], center=true);                              // semelle contre le corps
    sur_vis([L[0], 63, L[2]], [0,1,0], 3, 12, 10, 5);
}
function sur_flex(a, da, b, db, k) = let(a0=a+4*da, a1=a+13*da, b0=b+4*db, b1=b+13*db)
    sur_join([sur_line(a0, a1), sur_bez(a1, a1+k*da, b1+k*db, b1, 18), sur_line(b1, b0)]);
module sur_flexible(i) {
    if (i==0) sur_sweep(sur_flex(SUR_EN[0][0], SUR_EN[0][1], SUR_NCA, [0,1,0], 42), 6, 2.6, 18);
    if (i==1) sur_sweep(sur_flex(SUR_EN[1][0], SUR_EN[1][1], SUR_NPR, [0,1,0], 42), 6, 2.6, 18);
    if (i==2) sur_sweep(sur_flex(SUR_EN[2][0], SUR_EN[2][1], SUR_NPA, sur_u(SUR_DPA), 24), 6, 2.6, 18);
}

// ============================================================ CLAPET DE RECIRCULATION (électrique, 3 vis)
SUR_VRV = [for (a=[35, 155, 275]) [SUR_XT+SUR_RV[0]+23*cos(a), SUR_ZT+SUR_RV[1]+23*sin(a)]];
module sur_bride_rv(d=0) hull() { translate([SUR_XT+SUR_RV[0], SUR_ZT+SUR_RV[1]]) circle(18, $fn=48); for (p=SUR_VRV) translate(p) circle(5.5, $fn=24); }
module sur_clapet_rv() translate([0, 0.05, 0]) {
    P = sur_T(SUR_RV[0], 84, SUR_RV[1]);
    difference() { sur_xz(84, 5) sur_bride_rv(); for (p=SUR_VRV) sur_cyl([p[0], 80, p[1]], [0,1,0], 2.7, 20, fn=20); }
    translate(P) rotate([-90,0,0]) { translate([0,0,4.9]) rcyl(17, 34, 3, 56); for (a=[0:30:330]) rotate(a) translate([16.8,0,20]) cube([1.6, 3, 24], center=true); }
    translate(P+[6, 26, -21]) difference() { rbox([20, 18, 22], 3); translate([0,0,-6]) rbox([15, 13, 20], 2); }
}
module sur_clapet_rv_piston() {
    P = sur_T(SUR_RV[0], 84, SUR_RV[1]);
    translate(P) rotate([-90,0,0]) { translate([0,0,-15]) rcyl(11, 15.1, 1.5, 48); translate([0,0,-5]) rotate_extrude($fn=48) translate([11.4,0]) circle(1.7, $fn=12); }
}
module sur_clapet_rv_vis() for (p=SUR_VRV) sur_vis([p[0], 89.1, p[1]], [0,1,0], 2.5, 15, 8, 4);

// ============================================================ CONDUITES D'HUILE ET D'EAU
SUR_BA = 37.5;                          // base du raccord banjo (bossage 36 + rondelle 1,5)
module sur_banjo(p, d) sur_tube(p, d, 10.5, 6.3, 10, 40);
module sur_vis_banjo(p, d) difference() { union() { sur_cyl(p-13.5*d, d, 5.8, 25.5, fn=32); sur_o(p+11.5*d, d) { cylinder(r=10.5, h=1.6, $fn=36); hex(17, 8); } } sur_cyl(p-15*d, d, 2.8, 22, fn=20); sur_o(p+5*d, d) for (a=[0,90]) rotate(a) rotate([90,0,0]) cylinder(r=1.8, h=20, center=true, $fn=16); }   // creuse ; tête posée sur la 2e rondelle
SUR_HA = sur_T(0, SUR_YP, SUR_BA);
SUR_PHA = sur_join([sur_line(SUR_HA+[8,0,5], SUR_HA+[14,0,5]), sur_bez(SUR_HA+[14,0,5], SUR_HA+[34,0,5], [-135,5,32], [-135,5,62], 12), sur_line([-135,5,62],[-135,5,72]),
    sur_bez([-135,5,72], [-135,5,98], [-118,5,108], [-90,5,108], 12), sur_line([-90,5,108], [-6,5,108], 3)]);
module sur_raccord_moteur(p, r) sur_o(p, [-1,0,0]) difference() { union() { cylinder(r=r+6, h=3, $fn=32); hex((r+3.6)*2, 14); translate([0,0,13.9]) cylinder(r1=r+2.6, r2=r+1.2, h=5, $fn=24); } translate([0,0,5]) cylinder(r=r+0.05, h=20, $fn=24); }
module sur_huile_alim() { sur_sweep(SUR_PHA, 3.5, 0, 20); sur_banjo(SUR_HA, [0,0,1]); sur_raccord_moteur([-0.05,5,108], 3.5); }
module sur_huile_alim_vis() sur_vis_banjo(SUR_HA, [0,0,1]);
SUR_ZR = SUR_ZT-37.5;                   // dessous du joint de retour d'huile
SUR_PHR = sur_join([sur_line([SUR_XT,SUR_YP,SUR_ZR-2], [SUR_XT,SUR_YP,SUR_ZR-40], 2), sur_bez([SUR_XT,SUR_YP,SUR_ZR-40], [SUR_XT,SUR_YP,SUR_ZR-95], [-140,SUR_YP,-190], [-90,SUR_YP,-190], 14), sur_line([-90,SUR_YP,-190], [-9,SUR_YP,-190], 3)]);
module sur_bride2(r, e, rt) linear_extrude(height=e) difference() { hull() { circle(13, $fn=36); for (s=[-1,1]) translate([s*19, 0]) circle(7, $fn=24); } circle(rt, $fn=32); for (s=[-1,1]) translate([s*19,0]) circle(3.3, $fn=20); }
module sur_huile_retour() {
    sur_sweep(SUR_PHR, 9, 1.4, 28);
    translate([SUR_XT, SUR_YP, SUR_ZR-7]) sur_bride2(0, 7, 8.9);
    sur_o([-1.55, SUR_YP, -190], [-1,0,0]) rotate(90) sur_bride2(0, 7.5, 8.9);
    difference() { sur_cyl([-60, SUR_YP, -190], [-1,0,0], 10.6, 26); sur_cyl([-50, SUR_YP, -190], [-1,0,0], 8.8, 46); }         // manchon souple serti
}
module sur_huile_retour_vis() for (s=[-1,1]) sur_vis([SUR_XT+s*19, SUR_YP, SUR_ZR-7], [0,0,-1], 3, 17, 10, 6);
module sur_huile_retour_vis_bloc() for (s=[-1,1]) sur_vis([-9.05, SUR_YP+s*19, -190], [-1,0,0], 3, 9, 10, 6);
SUR_EA = sur_T(SUR_BA, SUR_YP, 0); SUR_ER = sur_T(-SUR_BA, SUR_YP, 0);
SUR_PEA = sur_join([sur_line(SUR_EA+[5,0,-8], SUR_EA+[5,0,-30]), sur_bez(SUR_EA+[5,0,-30], SUR_EA+[5,0,-62], [-115,5,-112], [-80,5,-112], 14), sur_line([-80,5,-112], [-6,5,-112], 3)]);
SUR_PER = sur_join([sur_line(SUR_ER+[-5,0,8], SUR_ER+[-5,0,60], 2), sur_bez(SUR_ER+[-5,0,60], SUR_ER+[-5,0,125], [-195,-32,116], [-130,-32,116], 16), sur_line([-130,-32,116], [-6,-32,116], 3)]);
module sur_eau_arrivee() { sur_sweep(SUR_PEA, 5, 0, 22); sur_banjo(SUR_EA, [1,0,0]); sur_raccord_moteur([-0.05,5,-112], 5); }
module sur_eau_sortie() { sur_sweep(SUR_PER, 5, 0, 22); sur_banjo(SUR_ER, [-1,0,0]); sur_raccord_moteur([-0.05,-32,116], 5); }
module sur_eau_arrivee_vis() sur_vis_banjo(SUR_EA, [1,0,0]);
module sur_eau_sortie_vis() sur_vis_banjo(SUR_ER, [-1,0,0]);

// ============================================================ KIT DE MONTAGE
module sur_joint_entree() sur_yz(SUR_XF-1.5, 1.5) sur_bride_entree(21);
module sur_joint_sortie() sur_xz(-123.5, 1.5) sur_bride_sortie(1);
module sur_goujons_entree() for (p=SUR_GOE) sur_goujon([SUR_XF+11, p[0], p[1]], [-1,0,0], 4, 36, 11, 14);
module sur_ecrous_entree() for (p=SUR_GOE) sur_ecrou([SUR_XF-13.55, p[0], p[1]], [-1,0,0]);
module sur_goujons_sortie() for (p=SUR_GOS) sur_goujon(sur_T(p[0], -114, p[1]), [0,-1,0], 4, 32, 8, 14);
module sur_ecrous_sortie() for (p=SUR_GOS) sur_ecrou(sur_T(p[0], -133.55, p[1]), [0,-1,0]);
module sur_rondelles(p, d) for (z=[-1.5, 10]) sur_tube(p+z*d, d, 9.5, 6.3, 1.5, 36);
module sur_joint_retour() translate([SUR_XT, SUR_YP, SUR_ZR]) sur_bride2(0, 1.5, 8.6);
module sur_joint_retour_bloc() sur_o([-0.02, SUR_YP, -190], [-1,0,0]) rotate(90) sur_bride2(0, 1.5, 8.6);

// ============================================================ CIRCUIT D'AIR : TUBES, DURITES, COLLIERS
SUR_RH = 27;                            // rayon extérieur des embouts et tubes rigides
SUR_ZA = 148;                           // hauteur du passage au-dessus de la boîte
SUR_YA = 300;                           // passage à gauche du moteur
SUR_ICE = [440, SUR_YA, -120];          // embout d'entrée de l'échangeur (sort vers -X, longueur 42)
SUR_ICS = [440, -300, -262];            // embout de sortie
SUR_PA1 = sur_join([sur_line([SUR_CO[0], SUR_CO[1], 36], [SUR_CO[0], SUR_CO[1], 74], 2),
    sur_bez([SUR_CO[0],SUR_CO[1],74], [SUR_CO[0],SUR_CO[1],116], [SUR_CO[0],SUR_CO[1]+32,SUR_ZA], [SUR_CO[0],SUR_CO[1]+76,SUR_ZA], 18), sur_line([SUR_CO[0],SUR_CO[1]+76,SUR_ZA], [SUR_CO[0],SUR_CO[1]+112,SUR_ZA], 2)]);
SUR_PA2 = sur_join([sur_line([SUR_CO[0],SUR_CO[1]+82,SUR_ZA], [SUR_CO[0],SUR_CO[1]+130,SUR_ZA], 2),
    sur_bez([SUR_CO[0],SUR_CO[1]+130,SUR_ZA], [SUR_CO[0],SUR_CO[1]+200,SUR_ZA], [-70,SUR_YA,SUR_ZA], [0,SUR_YA,SUR_ZA], 20), sur_line([0,SUR_YA,SUR_ZA], [190,SUR_YA,SUR_ZA], 4)]);
SUR_PA3 = sur_join([sur_line([158,SUR_YA,SUR_ZA], [198,SUR_YA,SUR_ZA], 2), sur_bez([198,SUR_YA,SUR_ZA], [330,SUR_YA,SUR_ZA], [268,SUR_YA,-120], [394,SUR_YA,-120], 34), sur_line([394,SUR_YA,-120], [432,SUR_YA,-120], 2)]);
SUR_TH = [300, 60];                     // axe du papillon (X, Z), parallèle à Y
SUR_YTH = -262;                         // extrémité de l'embout du papillon
SUR_PB2 = sur_line([318,-306,-178], [310,-322,-20], 12);          // tube rigide
SUR_DB = sur_u(SUR_PB2[12]-SUR_PB2[0]);
SUR_PB1 = sur_join([sur_line([432,-300,-262], [394,-300,-262], 2), sur_bez([394,-300,-262], [350,-300,-262], SUR_PB2[0]-54*SUR_DB, SUR_PB2[0]-6*SUR_DB, 18), sur_line(SUR_PB2[0]-6*SUR_DB, SUR_PB2[0]+30*SUR_DB, 2)]);
SUR_PB3 = sur_join([sur_line(SUR_PB2[12]-28*SUR_DB, SUR_PB2[12]+3*SUR_DB, 2), sur_bez(SUR_PB2[12]+3*SUR_DB, SUR_PB2[12]+44*SUR_DB, [300,-312,60], [300,-268,60], 18), sur_line([300,-268,60], [300,-234,60], 2)]);
module sur_durite(P) sur_sweep(P, SUR_RH+4.6, 4.3, 48);
module sur_tube_a() sur_sweep(SUR_PA2, SUR_RH, 2.2, 48);
SUR_CAP = (SUR_PB2[0]+SUR_PB2[12])/2;         // axe du bossage du capteur sur le tube rigide
module sur_tube_b() difference() {
    union() { sur_sweep(SUR_PB2, SUR_RH, 0, 48); sur_cyl(SUR_CAP, [0,-1,0], 13, 36, fn=36);
              translate(SUR_CAP+[0,-33.5,0]) rotate([90,0,0]) linear_extrude(height=5, center=true) hull() { circle(12, $fn=32); translate([0, 19]) circle(6.5, $fn=24); } }
    sur_sweep(sur_line(SUR_PB2[0]-(SUR_PB2[12]-SUR_PB2[0])*0.01, SUR_PB2[12]+(SUR_PB2[12]-SUR_PB2[0])*0.01, 2), SUR_RH-2.4, 0, 48);
    sur_cyl(SUR_CAP, [0,-1,0], 7.2, 50, fn=28);
    sur_cyl(SUR_CAP+[0,-26,19], [0,-1,0], 2.2, 20, fn=16);
}
module sur_capteur() translate(SUR_CAP+[0,-36.05,0]) rotate([90,0,0]) {
    translate([0,0,-24]) cylinder(r=5, h=24.1, $fn=28);
    translate([0,0,-12]) rotate_extrude($fn=36) translate([5.4,0]) circle(1.7, $fn=12);
    linear_extrude(height=5) difference() { hull() { circle(12, $fn=32); translate([0,19]) circle(6.5, $fn=24); } translate([0,19]) circle(2.8, $fn=20); }
    translate([0,-1,12]) rbox([22, 26, 16], 3);
    translate([0,-18,12]) difference() { rbox([18, 22, 13], 2.5); translate([0,-6,0]) rbox([14, 18, 9], 1.5); }
}
module sur_capteur_vis() sur_vis(SUR_CAP+[0,-41.1,19], [0,-1,0], 2.1, 13, 7, 4);
// collier à vis tangente, axe d, posé sur la durite
module sur_collier(p, d, a=0) { r = SUR_RH+4.75; sur_o(p, d) rotate(a) {
    difference() { cylinder(r=r+1, h=11, center=true, $fn=64); cylinder(r=r, h=12, center=true, $fn=64); }
    translate([r+3.8, 0, 0]) rotate([90,0,0]) { rbox([7, 13, 17], 1.6); cylinder(r=3, h=26, center=true, $fn=20); translate([0,0,12]) difference() { hex(7, 5); translate([0,0,3]) cube([8, 1.2, 5], center=true); } } } }
SUR_COL = [ [[SUR_CO[0],SUR_CO[1],50], [0,0,1], 180], [[SUR_CO[0],SUR_CO[1]+98,SUR_ZA], [0,1,0], 180], [[174,SUR_YA,SUR_ZA], [1,0,0], 180], [[414,SUR_YA,-120], [1,0,0], 180],
            [[414,-300,-262], [1,0,0], 180], [SUR_PB2[0]+15*SUR_DB, SUR_DB, 180], [SUR_PB2[12]-14*SUR_DB, SUR_DB, 180], [[300,-249,60], [0,1,0], 180] ];
module sur_collier_n(i) sur_collier(SUR_COL[i][0], SUR_COL[i][1], SUR_COL[i][2]);

// ============================================================ ÉCHANGEUR AIR/AIR
SUR_IZ = [-330, -70];
module sur_ech_faisceau() {
    H = SUR_IZ[1]-SUR_IZ[0]; n = 17; pz = H/n; m = 74; py = 536/m;
    sur_yz(442, 46) {
        for (k=[0:n]) translate([-268.2, SUR_IZ[0]+k*pz-2.2]) square([536.4, 4.4]);
        for (k=[0:n-1]) let(z0=SUR_IZ[0]+k*pz+2, z1=z0+pz-4) polygon(concat(
            [for (i=[0:m]) [-268+i*py, (i%2==0) ? z0 : z1-1.1]], [for (i=[m:-1:0]) [-268+i*py, (i%2==0) ? z0+1.1 : z1]]));       // ailettes ondulées
    }
    for (z=[SUR_IZ[0]-5, SUR_IZ[1]+5]) translate([465, 0, z]) cube([50, 536.4, 6], center=true);
}
module sur_ech_boite(s) {
    H = SUR_IZ[1]-SUR_IZ[0]+16; zc = (SUR_IZ[0]+SUR_IZ[1])/2; e = s > 0 ? SUR_ICE : SUR_ICS;
    difference() {
        union() {
            translate([465, s*300, zc]) rbox([58, 62, H], 14, 24);
            translate([465, s*274.3, zc]) rbox_v([62, 12, H], 2);                                             // collet serti sur le faisceau
            for (z=[zc-90, zc-45, zc, zc+45, zc+90]) translate([465, s*302, z]) rbox([61, 64, 4], 1.8, 10);
            sur_cyl(e+[4,0,0], [-1,0,0], 33, 8, 29, 48); sur_cyl(e, [-1,0,0], SUR_RH, 42, fn=48);
            for (z=[-1,1]) translate([465, s*300, zc+z*(H/2+6)]) { cylinder(r=8, h=18, center=true, $fn=28); }             // pions de fixation
        }
        translate([465, s*298, zc]) rbox([50, 52, H-8], 11, 16);
        sur_cyl(e+[20,0,0], [-1,0,0], SUR_RH-3, 80, fn=48);
    }
}

// ============================================================ CONTEXTE
SUR_CY = [-132, -44, 44, 132];
module sur_ctx_moteur() {
    translate([95, 0, -130]) rbox([190, 430, 259.9], 10, 16);                                               // bloc
    translate([95, 0, 65]) rbox([190, 430, 130], 6, 16);                                                    // culasse
    translate([95, 0, 156]) rbox([170, 410, 60], 18, 20);                                                   // couvre-culasse
    translate([100, 0, -292]) rbox([170, 380, 70], 16, 16);                                                 // carter d'huile
    sur_cyl([95, -215, -190], [0,-1,0], 62, 28, fn=64);                                                     // poulie de vilebrequin
}
module sur_ctx_collecteur_ech() difference() {
    union() {
        sur_yz(-10, 9.95) { for (y=SUR_CY) translate([y, 48]) hull() { circle(24, $fn=36); for (s=[-1,1]) translate([s*26, s*14]) circle(8, $fn=24); } translate([0, 48]) square([300, 16], center=true); }
        for (y=SUR_CY) sur_sweep(sur_bez([-6,y,48], [-30,y,48], [-46,y*0.96,46], [-48,y*0.88,42], 10), 20, 0, 28);
        sur_sweep(sur_line([-48,-128,42], [-48,128,42], 2), 21, 0, 36); for (s=[-1,1]) translate([-48, s*128, 42]) sphere(21, $fn=36);
        sur_sweep(sur_join([sur_bez([-44,SUR_YT,40], [-62,SUR_YT,34], [-70,SUR_YT,SUR_ZI], [-84,SUR_YT,SUR_ZI], 8), sur_line([-84,SUR_YT,SUR_ZI], [-90,SUR_YT,SUR_ZI])]), 26, 0, 36);
        sur_yz(SUR_XF, 14) hull() for (p=SUR_GOE) translate(p) circle(10.5, $fn=32);
    }
    sur_sweep(sur_join([sur_bez([-48,SUR_YT,40], [-62,SUR_YT,34], [-70,SUR_YT,SUR_ZI], [-84,SUR_YT,SUR_ZI], 8), sur_line([-84,SUR_YT,SUR_ZI], [-101,SUR_YT,SUR_ZI])]), 21, 0, 36);
    for (p=SUR_GOE) sur_cyl([SUR_XF-1, p[0], p[1]], [1,0,0], 4.1, 13, fn=24);
}
module sur_ctx_collecteur_ech_ecrous() for (y=SUR_CY, s=[-1,1]) sur_ecrou([-10, y+s*26, 48+s*14], [-1,0,0], 13, 8, 0.01);
module sur_ctx_catalyseur() difference() {
    union() { sur_xz(-133.5, 10) sur_bride_sortie(1);
              hull() { sur_xz(-134, 1) sur_oval(4); sur_cyl(sur_T(-16, -190, 14), [0,1,0], 52, 2, fn=64); } }
    hull() { sur_xz(-133, 12) sur_oval(1); sur_cyl(sur_T(-16, -192, 14), [0,1,0], 49, 2, fn=64); }
    for (p=SUR_GOS) sur_cyl(sur_T(p[0], -160, p[1]), [0,1,0], 9.6, 26.5, fn=32);
}
module sur_ctx_collecteur_adm() difference() {
    union() {
        translate([300, 0, 60]) rotate([90,0,0]) translate([0,0,-172]) rcyl(40, 342, 12, 56);
        for (y=SUR_CY) sur_sweep(sur_bez([193,y,70], [240,y,70], [262,y,86], [292,y,74], 12), 22, 0, 28);
        sur_yz(190.05, 9) { for (y=SUR_CY) translate([y,70]) circle(27, $fn=36); translate([0,70]) square([320, 22], center=true); }
        for (y=[-120:40:120]) translate([300, y, 60]) rotate([90,0,0]) cylinder(r=42, h=4, center=true, $fn=56);
        sur_xz(-176, 10) translate([300, 60]) rrect(74, 74, 10);
    }
    sur_cyl([300, -180, 60], [0,1,0], 25, 60, fn=48);
}
// boîtier papillon : corps, embout, moteur, volet
module sur_papillon() {
    difference() {
        union() {
            sur_xz(-186, 9.95) translate([300,60]) rrect(74, 74, 10);
            sur_cyl([300,-180,60], [0,-1,0], 33, 52, fn=56);
            sur_cyl([300,-230,60], [0,-1,0], SUR_RH, -SUR_YTH-230, fn=48);
            translate([300, -206, 100]) rbox([74, 40, 34], 8, 20);                                          // moteur et engrenage
            translate([344, -206, 60]) rbox([22, 40, 60], 7, 20);
        }
        sur_cyl([300,-170,60], [0,-1,0], 24, 120, fn=48);
        sur_cyl([272.5, -206, 60], [1,0,0], 4.1, 55, fn=24);
        for (s=[-1,1], t=[-1,1]) sur_cyl([300+s*30, -170, 60+t*30], [0,-1,0], 3, 17, fn=20);
    }
}
module sur_papillon_volet() translate([300, -206, 60]) {
    rotate([12,0,0]) rotate([90,0,0]) cylinder(r=23.6, h=2, center=true, $fn=48); rotate([0,90,0]) cylinder(r=4, h=54, center=true, $fn=24); }
