// Thème FREINAGE ARRIÈRE — frein à tambour simplex Ø 203 × 38, rattrapage automatique à molette,
// cylindre de roue Ø 20,6, frein à main par câble ; tambour à roulement intégré sur fusée.
// Repère de modélisation « roue » (celui de coin() dans common.scad) :
//   axe de roue = Z, côté jante vers +Z ; X vers l'avant du véhicule ; Y vers le BAS.
// Chaque appel du manifeste passe par fr_v(), qui remet l'axe de roue à l'horizontale (+Y) et le haut du véhicule en +Z.
//   éclaté du manifeste : [x, z, -y] du repère roue.
// Mâchoire comprimée (primaire) en +X, mâchoire tendue (secondaire, avec levier de frein à main) en -X.
// Toutes les pièces sont modélisées en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

FR_DR    = 101.5;   // rayon de friction du tambour (Ø 203)
FR_PZ    = -26;     // face extérieure du plateau, dans la zone des mâchoires
FR_PT    = 2;       // épaisseur de tôle du plateau
FR_ZS    = -2;      // plan médian des âmes de mâchoires
FR_WEB   = 3.2;     // épaisseur d'âme
FR_ZA    = FR_ZS + FR_WEB/2;    // face extérieure de l'âme
FR_ZB    = FR_ZS - FR_WEB/2;    // face côté plateau
FR_Z0    = -21;     // largeur des mâchoires : 38 mm
FR_Z1    = 17;
FR_RS    = 93.5;    // rayon intérieur de semelle (épaisseur 2,2)
FR_WC_Y  = -81;     // axe du cylindre de roue
FR_WC_R  = 10.3;    // alésage Ø 20,6
FR_ST_Y  = -57;     // axe de la biellette de rattrapage
FR_ST_X  = 50.5;    // fond des encoches de biellette dans les âmes
FR_PIV   = [-52, -69];   // axe du levier de frein à main sur la mâchoire tendue
FR_HD    = 78;      // rayon des maintiens latéraux
FR_HR    = [66, -56];    // accrochage du ressort de rappel supérieur
FR_BR    = [43, 67];     // accrochage du ressort de rappel inférieur
FR_CLIQ  = [-58, -46];   // ressort du levier de rattrapage : côté levier, puis côté âme
FR_CLIQ2 = [-77, -35];
FR_CB_Y  = 61;      // câble dans le frein
FR_CB_Z  = -9.5;

module fr_v() rotate([-90,0,0]) children();

// ======================================================= utilitaires du thème
function fr_unit(v) = v / norm(v);
function fr_cr(p0, p1, p2, p3, t) = 0.5 * ((2*p1) + (p2-p0)*t + (2*p0-5*p1+4*p2-p3)*t*t + (3*p1-p0-3*p2+p3)*t*t*t);
function fr_spline(P, seg=6) = let(n=len(P), Q=concat([2*P[0]-P[1]], P, [2*P[n-1]-P[n-2]]))
    concat([for (i=[0:n-2], j=[0:seg-1]) fr_cr(Q[i], Q[i+1], Q[i+2], Q[i+3], j/seg)], [P[n-1]]);
function _fr_tan(P) = [for (i=[0:len(P)-1]) fr_unit(P[min(i+1, len(P)-1)] - P[max(i-1, 0)])];
function _fr_tr(T, i, n) = i >= len(T) ? [] : let(m = fr_unit(n - (n*T[i])*T[i])) concat([m], _fr_tr(T, i+1, m));
// tube plein le long d'une polyligne (polyèdre balayé)
module fr_tube(P, r, sides=12) {
    T = _fr_tan(P);
    n0 = fr_unit(cross(T[0], abs(T[0][2]) < 0.9 ? [0,0,1] : [1,0,0]));
    N = _fr_tr(T, 0, n0);
    L = len(P);
    pts = [for (i=[0:L-1]) let(b = cross(N[i], T[i])) for (j=[0:sides-1]) let(a=360*j/sides)
           P[i] + r*cos(a)*N[i] + r*sin(a)*b];
    faces = concat(
        [for (i=[0:L-2], j=[0:sides-1]) [i*sides+j, i*sides+(j+1)%sides, (i+1)*sides+(j+1)%sides, (i+1)*sides+j]],
        [[for (j=[sides-1:-1:0]) j]],
        [[for (j=[0:sides-1]) (L-1)*sides+j]]);
    polyhedron(points=pts, faces=faces, convexity=6);
}
// balayage d'un tube : points et faces (pour réunir plusieurs tubes dans un seul polyèdre, sans union CGAL)
function fr_sweep_pts(P, r, sides) = let(T = _fr_tan(P),
        n0 = fr_unit(cross(T[0], abs(T[0][2]) < 0.9 ? [0,0,1] : [1,0,0])), N = _fr_tr(T, 0, n0))
    [for (i=[0:len(P)-1]) let(b = cross(N[i], T[i])) for (j=[0:sides-1]) let(a=360*j/sides) P[i] + r*cos(a)*N[i] + r*sin(a)*b];
function fr_sweep_faces(L, sides, o=0) = concat(
    [for (i=[0:L-2], j=[0:sides-1]) [o+i*sides+j, o+i*sides+(j+1)%sides, o+(i+1)*sides+(j+1)%sides, o+(i+1)*sides+j]],
    [[for (j=[sides-1:-1:0]) o+j]], [[for (j=[0:sides-1]) o+(L-1)*sides+j]]);
// plusieurs tubes disjoints dans un seul polyèdre ; T = [[polyligne, rayon], ...]
module fr_tubes(T, sides=8) {
    pts = [for (t=T) each fr_sweep_pts(t[0], t[1], sides)];
    offs = [for (k=[0:len(T)-1]) sides * (k == 0 ? 0 : len([for (m=[0:k-1]) each T[m][0]]))];
    polyhedron(points=pts, faces=[for (k=[0:len(T)-1]) each fr_sweep_faces(len(T[k][0]), sides, offs[k])], convexity=10);
}

function fr_pol(r, a) = [r*cos(a), r*sin(a)];
module fr_arrondi(r) { offset(r=-r, $fn=28) offset(r=r, $fn=28) children(); }     // congés rentrants
module fr_rev(P, fn=fn_mid) rotate_extrude($fn=fn) polygon(P);
module fr_stade(L, r, fn=28) hull() for (s=[-1,1]) translate([s*L/2, 0]) circle(r, $fn=fn);
// tronc de forme emboutie : base (offset e) vers le dessus plat
module fr_bosse(h, e, n=3) for (i=[0:n-1]) { t0=i/n; t1=(i+1)/n;
    hull() { translate([0,0,h*t0]) linear_extrude(height=eps) offset(r=e*(1-(3*t0*t0-2*t0*t0*t0))) children();
             translate([0,0,h*t1-eps]) linear_extrude(height=eps) offset(r=e*(1-(3*t1*t1-2*t1*t1*t1))) children(); } }
// ressort de traction à spires jointives, crochets passés dans les tôles : h1, h2 = trous ; z = axe du corps ;
// a1, a2 = [dessous, dessus] de la tôle à chaque trou
function fr_trac(h1, h2, z, a1, a2, R, rw, Lc, seg=16) = let(
        D = norm(h2-h1), u = (h2-h1)/D, m = (h1+h2)/2, n = round(Lc/(2.12*rw)), N = n*seg,
        bout = function(a, k) [[-D/2+k*3.2, -R*0.0, a[0]-1.25*rw], [-D/2+k*1.2, 0, a[0]-1.2*rw], [-D/2+k*0.55, 0, a[0]+0.2],
                               [-D/2+k*0.55, 0, a[1]+0.4], [-D/2+k*0.6, 0, (a[1]+z-R)/2], [-D/2+k*2.2, 0, z-R-0.9],
                               [(-D/2-Lc/2)/2, 0, z-R-0.4], [-Lc/2-2.2*rw, 0, z-R-0.05]],
        g = fr_spline([for (p=bout(a1,1)) p], 4), d = fr_spline([for (p=bout(a2,1)) p], 4),
        hel = [for (i=[0:N]) let(t=i/N, a=-90+360*n*t) [-Lc/2+Lc*t, R*cos(a), z+R*sin(a)]],
        loc = concat(g, hel, [for (i=[len(d)-1:-1:0]) [-d[i][0], 0, d[i][2]]]))
    [for (q=loc) [m[0]+q[0]*u[0]-q[1]*u[1], m[1]+q[0]*u[1]+q[1]*u[0], q[2]]];
// ressort de compression : axe +Z, de z=0 à h, rayon R0 en bas, R1 en haut, spires d'extrémité jointives
function fr_comp(R0, R1, rw, n, h, seg=20) = let(N=round(n*seg), e=0.8/n)
    [for (i=[0:N]) let(t=i/N, a=360*n*t, p=2*rw/(n*(e/0.8)*1)*0.8*0+2*rw*0.8, k=t<e ? p*t/e : t>1-e ? h-2*rw-p*(1-t)/e : p+(h-2*rw-2*p)*(t-e)/(1-2*e), R=R0+(R1-R0)*t)
        [R*cos(a), R*sin(a), rw+k]];
module fr_filet(r, L, pas=1.25, fn=32) fr_rev(concat([[0,0]], [for (i=[0:floor(L/pas)-1]) each [[r-0.6, i*pas], [r, (i+0.5)*pas]]], [[r-0.6, L],[0,L]]), fn);
// tête six pans chanfreinée, base à z=0
module fr_six(s, h, c=0.8) intersection() { hex(s, h);
    fr_rev([[0,0],[s*0.6,0],[s*0.6,h-c],[s*0.6-2.2*c,h],[0,h]], 48); }

// ======================================================= PLATEAU DE FREIN (tôle emboutie de 2 mm)
FR_PL = [[25,-39.2],[52,-39.2],[62,-27],[71,-27],[103.5,-27],[107,-29.6],[112.5,-29.6],[114.6,-27.5],[114.6,-20]];
// ligne moyenne lissée, puis épaisseur constante
FR_PLS = fr_lisse([for (p=FR_PL) p], 2.6);
function fr_lisse(P, d) = [for (i=[0:len(P)-1]) each (i==0 || i==len(P)-1) ? [P[i]] :
        let(a=P[i]+fr_unit(P[i-1]-P[i])*min(d, norm(P[i-1]-P[i])*0.45), b=P[i]+fr_unit(P[i+1]-P[i])*min(d, norm(P[i+1]-P[i])*0.45))
        [for (t=[0,0.33,0.67,1]) (1-t)*(1-t)*a+2*t*(1-t)*P[i]+t*t*b]];
module fr_bande(P, e, fn) { T=_fr_tan(P); n=len(P);
    
    rotate_extrude($fn=fn) offset(delta=0.004) polygon(concat([for (i=[0:n-1]) P[i]+e/2*[T[i][1],-T[i][0]]], [for (i=[n-1:-1:0]) P[i]-e/2*[T[i][1],-T[i][0]]])); }
FR_PADS = [-43, 0, 44, 137, 180, 223];
FR_NERV = [[-20,86,16],[22,86,16],[-160,86,16],[160,86,16],[118,86,12]];
module fr_plateau_trous2d() {
    for (k=[0:3]) rotate(45+k*90) translate([40,0]) circle(5.2, $fn=28);                        // fixation sur la fusée
    for (x=[-9,9]) translate([x, FR_WC_Y-3]) circle(6.4, $fn=32);                                // arrivée et purge
    for (x=[-19,19]) translate([x, FR_WC_Y+3]) circle(3.3, $fn=24);                              // vis du cylindre
    translate([49, FR_CB_Y]) fr_stade(11, 5);                                                    // guide du câble
    for (s=[-1,1]) translate([s*FR_HD, 0]) circle(2.6, $fn=20);                                  // maintiens latéraux
    rotate(-128) translate([82,0]) rotate(90) fr_stade(8, 4.5);                                  // regard de molette
    rotate(200) translate([84,0]) circle(6.5, $fn=36);                                           // regard d'usure
    for (x=[-14,14]) translate([x, 80]) circle(2.9, $fn=20);                                     // rivets du point fixe
}
module fr_plateau() difference() {
    union() {
        fr_bande(FR_PLS, FR_PT, 132);
        for (a=FR_PADS) at_polar(94.2, a, FR_PZ-0.3) fr_bosse(FR_Z0-FR_PZ+0.3, 2.8, 4) circle(4.4, $fn=28);
        for (n=FR_NERV) at_polar(n[1], n[0], FR_PZ-0.3) fr_bosse(2.6, 2.4) fr_stade(n[2]-6, 2.2, 20);
    }
    for (a=FR_PADS) at_polar(94.2, a, FR_PZ-FR_PT-0.02) fr_bosse(FR_Z0-FR_PZ, 2.8, 3) circle(2.9, $fn=20);
    for (n=FR_NERV) at_polar(n[1], n[0], FR_PZ-FR_PT-0.02) fr_bosse(2.6, 2.2) fr_stade(n[2]-6, 1, 16);
    translate([0,0,-60]) linear_extrude(height=50) fr_plateau_trous2d();
}
// point fixe : profilé plié en U et platine de retenue, rivés
module fr_point_fixe() {
    difference() {                                                                                // semelle
        translate([0,80,FR_PZ]) linear_extrude(height=2.5) rrect(42, 15, 5, $fn=32);
        translate([0,80,FR_PZ-1]) linear_extrude(height=8) for (x=[-14,14]) translate([x,0]) circle(2.8, $fn=20);
    }
    translate([0,80,FR_PZ+2.5-eps]) linear_extrude(height=FR_ZA+0.3-FR_PZ-2.5+2*eps) fr_u2d();  // U ouvert vers le bas
    translate([0,80,FR_ZA+0.3]) linear_extrude(height=2.4) rrect(37, 13, 4, $fn=32);             // platine
    for (x=[-14,14]) translate([x,80,FR_PZ-FR_PT-1.7]) fr_rev([[0,0],[3.4,0],[4.6,0.7],[4.8,1.7],[2.8,1.7],[2.8,4.6],[4.6,4.6],[4.2,5.6],[2.6,6.4],[0,6.6]], 28);
    for (x=[-4.6,4.6]) translate([x,80,FR_ZA+2.7-eps]) fr_rev([[0,0],[2.6,0],[2.4,0.7],[1.5,1.2],[0,1.3]], 24);
}
module fr_u2d() difference() { offset(r=2.5, $fn=28) square([13, 7], center=true); translate([0,4]) offset(r=1, $fn=20) square([9, 12], center=true); }
module fr_plateau_bouchon() {
    at_polar(84, 200, FR_PZ-FR_PT) fr_rev([[0,-1.2],[5,-1.2],[6,-2.6],[8.4,-2.4],[9.4,-1.2],[9.4,0],[6.4,0],[6.4,2],[7.1,2.5],[6.2,3.6],[5,3.6],[4.6,0.6],[0,0.6]], 40);
    rotate(-128) translate([82,0,0]) rotate(90) {
        translate([0,0,FR_PZ-FR_PT-1.6]) linear_extrude(height=1.6) fr_stade(8, 7);
        translate([0,0,FR_PZ-FR_PT-2.6]) linear_extrude(height=1.1) fr_stade(8, 5.6);
        translate([0,0,FR_PZ-FR_PT-0.1]) linear_extrude(height=3.4) fr_stade(8, 4.4);
    }
}

// ======================================================= MÂCHOIRES (tôle de 3,2 mm, semelle de 2,2 mm)
function fr_rin(a) = 66 + 10*pow(abs((a-2)/62), 2.4);
module fr_ame2d(m=0) difference() {
    intersection() {
        circle(FR_RS+0.2, $fn=180);
        fr_arrondi(5) union() {
            polygon(concat([for (i=[0:32]) fr_pol(FR_RS+2, -61+i*130/32)], [for (i=[32:-1:0]) let(a=-61+i*130/32) fr_pol(fr_rin(a), a)]));
            hull() { translate([35.2,FR_WC_Y]) circle(4.2, $fn=32); translate([54,-68]) circle(8, $fn=32); }      // bec d'appui sur le piston
            hull() { translate([14.8,80.5]) circle(5.6, $fn=32); translate([38,76]) circle(8, $fn=32); }          // bec d'appui sur le point fixe
        }
    }
    translate([FR_ST_X-10, FR_ST_Y]) offset(r=1, $fn=16) square([18, 7.4], center=true);         // encoche de la biellette
    translate(FR_HR) circle(1.8, $fn=20); translate(FR_BR) circle(1.7, $fn=20);
    translate([FR_HD,0]) circle(2.6, $fn=24);
    for (b=[[14,38],[-33,-14]]) hull() for (a=b) rotate(a) translate([79,0]) circle(4.6, $fn=28);  // ajours
    rotate(55) translate([83,0]) circle(3.6, $fn=28);
    if (m==1) { translate([-FR_PIV[0], FR_PIV[1]]) circle(3.05, $fn=24); translate([-FR_CLIQ2[0], FR_CLIQ2[1]]) circle(1.1, $fn=16); }
}
module fr_machoire_acier(m=0) mirror([m,0,0]) {
    translate([0,0,FR_ZB]) linear_extrude(height=FR_WEB) fr_ame2d(m);
    difference() {
        translate([0,0,FR_Z0]) linear_extrude(height=FR_Z1-FR_Z0) arc2d(FR_RS, FR_RS+2.2, -61, 66, 72);
        for (a=[-61,66], z=[FR_Z0,FR_Z1]) rotate(a) translate([90,0,z]) rotate([0,90,0]) rotate(45) cube([9,9,20], center=true);   // coins abattus
        for (a=[-52,57], z=[-12,8]) rotate(a) translate([90,0,z]) rotate([0,90,0]) cylinder(r=2.2, h=10, $fn=20);                    // trous de pilotage
    }
}
FR_GI = FR_RS+2.2; FR_GE = FR_DR-0.4;
module fr_machoire_garniture(m=0) mirror([m,0,0]) translate([0,0,FR_Z0+0.4]) linear_extrude(height=FR_Z1-FR_Z0-0.8)
    polygon(concat([for (i=[0:60]) fr_pol(FR_GI-eps, -47+i*101/60)], [fr_pol(FR_GI+1.4, 54)],
                   [for (i=[0:54]) fr_pol(FR_GE, 49-i*91/54)], [fr_pol(FR_GI+1.4, -47)]));       // extrémités chanfreinées
// levier de frein à main, contre l'âme de la mâchoire tendue, côté plateau
FR_LZ = FR_ZB - 0.15 - 3;
module fr_levier2d() difference() {
    fr_arrondi(4) union() {
        P = [[FR_PIV[0],FR_PIV[1],7],[-53.5,-52,6.6],[-57,-28,5.4],[-58,0,5],[-55,30,5],[-46,52,5.4],[-43.5,58,6]];
        for (i=[0:len(P)-2]) hull() for (k=[i,i+1]) translate([P[k][0],P[k][1]]) circle(P[k][2], $fn=36);
    }
    translate([-FR_ST_X+0.2+10, FR_ST_Y]) offset(r=0.8, $fn=16) square([18.4, 7.8], center=true); // appui de la biellette
    translate(FR_PIV) circle(3.05, $fn=24);
    hull() { translate([-57.6,-12]) circle(1.7,$fn=20); translate([-57.4,14]) circle(1.7,$fn=20); }
}
module fr_levier() {
    translate([0,0,FR_LZ]) linear_extrude(height=3) fr_levier2d();
    // chape pliée qui retient l'olive du câble
    translate([-40.2, FR_CB_Y, 0]) rotate([0,-90,0]) linear_extrude(height=3) difference() {
        translate([(FR_LZ+3+FR_CB_Z-5.5)/2, 0]) rrect(FR_LZ+3-FR_CB_Z+5.5, 12, 1.6, $fn=24);
        translate([FR_CB_Z-4, 0]) square([8, 3.4], center=true); translate([FR_CB_Z,0]) circle(1.7, $fn=20);
    }
}
module fr_levier_axe() translate([FR_PIV[0], FR_PIV[1], 0]) {                                    // axe riveté, entretoise du levier de rattrapage
    translate([0,0,FR_LZ-1.8]) fr_rev([[0,0],[4,0],[5.2,0.8],[5.2,1.8],[3,1.8],[3,FR_ZA-FR_LZ+1.85],[5,FR_ZA-FR_LZ+1.85],[5,FR_ZR-FR_LZ+1.75],[2.6,FR_ZR-FR_LZ+1.75],
        [2.6,FR_ZR+1.5-FR_LZ+1.85],[4.4,FR_ZR+1.5-FR_LZ+1.85],[4,FR_ZR+3-FR_LZ+1.8],[0,FR_ZR+3.2-FR_LZ+1.8]], 32);
}

// ======================================================= CYLINDRE DE ROUE (aluminium moulé)
module fr_cylindre_corps() difference() {
    union() {
        translate([-23, FR_WC_Y, FR_ZS]) rotate([0,90,0]) fr_rev([[0,0],[12.6,0],[13,0.4],[13,1.6],[12.1,2.2],[12.1,4],[13,4.6],[13.6,7],[13.6,17],[14.4,18],[14.4,28],[13.6,29],[13.6,39],[13,41.4],[12.1,42],[12.1,43.8],[13,44.4],[13,45.6],[12.6,46],[0,46]], 56);
        translate([0,FR_WC_Y,FR_PZ]) linear_extrude(height=4.5) hull() { fr_stade(26, 9); translate([0,3]) fr_stade(38, 5.5); }
        translate([0,FR_WC_Y,FR_PZ+4.5-eps]) linear_extrude(height=12, scale=[0.92,1.12]) fr_stade(20, 8.5);
        for (x=[-9,9]) translate([x, FR_WC_Y-3, FR_PZ-10]) fr_rev([[0,0],[5.2,0],[6,0.8],[6,11],[0,11]], 36);
    }
    translate([-40, FR_WC_Y, FR_ZS]) rotate([0,90,0]) cylinder(r=FR_WC_R+0.03, h=80, $fn=56);
    translate([-9, FR_WC_Y-3, FR_PZ-11]) cylinder(r=4.4, h=12, $fn=28);                          // raccord de tuyau M10
    translate([-9, FR_WC_Y-3, FR_PZ]) cylinder(r=1.4, h=24, $fn=12);
    translate([9, FR_WC_Y-3, FR_PZ-11]) cylinder(r=3.45, h=12, $fn=24);                          // vis de purge M7
    for (x=[-19,19]) translate([x, FR_WC_Y+3, FR_PZ-1]) cylinder(r=2.95, h=12, $fn=20);
}
module fr_wc(m) mirror([m,0,0]) translate([0, FR_WC_Y, FR_ZS]) rotate([0,90,0]) children();
module fr_piston(m=0) fr_wc(m) difference() {
    fr_rev([[0,12],[9.7,12],[FR_WC_R,12.6],[FR_WC_R,22.4],[9.8,23],[6.4,23.6],[6.4,24.6],[7,25],[7,28],[5.4,28.4],[5.4,30],[6.4,30.6],[6.4,34.4],[5.8,35],[0,35]], 56);
    translate([-FR_WEB/2-0.2,-8,31]) cube([FR_WEB+0.4,16,6]);                                     // fente d'appui de l'âme
}
module fr_coupelle(m=0) fr_wc(m) fr_rev([[0,12],[9.2,12],[9.8,11.4],[FR_WC_R,7.2],[9.9,6.8],[8.9,7.4],[8.2,9],[4,9],[3.6,7.6],[0,7.4]], 56);
module fr_ressort_wc() translate([-9, FR_WC_Y, FR_ZS]) rotate([0,90,0]) fr_tube(fr_comp(6.6, 6.6, 0.6, 5.6, 18), 0.6, 12);
module fr_soufflet_wc(m=0) fr_wc(m) fr_rev(concat(
    [[13.4,18.2],[14,18.8],[14,22.8],[14.8,24]],[[14.6,25.2],[12.6,26]],[[13.4,27.4],[13,28.6],[11,28.6]],[[8,28.2],[7.4,30.4],[5.5,30.4]],
    [[5.5,28.5],[6.6,27.5],[7.6,27.2],[10.8,27.6]],[[11.9,27.4],[11.3,26],[12,24.9],[13.3,24.4]],[[13,23.1],[13.05,20.8],[12.2,20.4],[12.2,19.2]]), 60);
module fr_cylindre_vis() for (x=[-19,19]) translate([x, FR_WC_Y+3, FR_PZ-FR_PT]) rotate([180,0,0]) {
    fr_rev([[0,0],[6.6,0],[6.6,0.8],[5.4,1.6],[0,1.6]], 36); translate([0,0,1.5]) fr_six(10, 4.4);
    translate([0,0,-8]) fr_filet(3, 8.01, 1);
}
module fr_purge() translate([9, FR_WC_Y-3, FR_PZ-10]) rotate([180,0,0]) {
    translate([0,0,-8]) fr_filet(3.45, 8.01, 1); translate([0,0,0.4]) fr_six(8, 5); cylinder(r=3.2,h=1,$fn=24);
    translate([0,0,5.4-eps]) fr_rev([[0,0],[3,0],[2.6,1],[2.6,3],[3.3,3.6],[2.7,6.6],[2.1,7],[0,7]], 28);
}
module fr_purge_cap() translate([9, FR_WC_Y-3, FR_PZ-10]) rotate([180,0,0]) {
    fr_rev([[3.35,8.6],[4.3,8.6],[4.5,9.2],[4.2,13],[3.4,14.6],[0,14.8],[0,12.5],[2.8,12.5]], 32);
    fr_tube(fr_spline([[3.6,0,11],[8,0,12.5],[11,0,9],[9.5,0,4],[5,0,2.6]],5), 0.8, 10);
}

// ======================================================= KIT D'ACCESSOIRES
module fr_ressort_haut() fr_tube(fr_trac([-FR_HR[0],FR_HR[1]], FR_HR, 12.4, [FR_ZB,FR_ZA], [FR_ZB,FR_ZA], 4.5, 1.05, 68), 1.05, 12);
module fr_ressort_bas() fr_tube(fr_trac([-FR_BR[0],FR_BR[1]], FR_BR, 8.6, [FR_ZB,FR_ZA], [FR_ZB,FR_ZA], 4.6, 1.0, 42), 1.0, 12);
// biellette de rattrapage : deux fourchettes, tige filetée, molette
FR_ZR = FR_ZS + 4.6;     // dessous du levier de rattrapage
module fr_fourche(e0, e1, x0) {       // tube aplati en fourchette ; e0, e1 = faces du logement ; x0 = fond du logement
    difference() {
        union() {
            hull() { translate([x0-20,0,0]) rotate([0,90,0]) cylinder(r=4.3,h=1,$fn=36);
                     translate([x0-7,0,(e0+e1)/2]) rotate([0,90,0]) linear_extrude(height=1) rrect(e1-e0+3.6, 9, 1.6, $fn=20); }
            translate([x0-6.5,0,(e0+e1)/2]) rotate([0,90,0]) linear_extrude(height=13.5) rrect(e1-e0+3.6, 9, 1.6, $fn=20);
        }
        translate([x0, -8, e0]) cube([20, 16, e1-e0]);
    }
}
module fr_biellette() translate([0, FR_ST_Y, FR_ZS]) {
    fr_fourche(-1.75, 1.75, FR_ST_X-0.05);                                                         // côté mâchoire comprimée
    translate([9,0,0]) rotate([0,90,0]) fr_rev([[3.7,0],[4.5,0],[5,0.5],[5,3],[4.3,3.6],[4.3,FR_ST_X-28.5],[3.7,FR_ST_X-28.5]], 36);
    mirror([1,0,0]) fr_fourche(FR_LZ-FR_ZS-0.1, 1.75, FR_ST_X-0.25);                                // côté tendu : âme et levier
    translate([-31,0,0]) rotate([0,90,0]) cylinder(r=4.3, h=14, $fn=36);
    translate([-17.1,0,0]) rotate([0,90,0]) fr_filet(3.75, 42, 1.4);
}
module fr_molette() translate([-13, FR_ST_Y, FR_ZS]) rotate([0,90,0]) {
    linear_extrude(height=4) difference() {
        polygon([for (i=[0:23]) each [fr_pol(7.2,i*15), fr_pol(8.6,i*15+4), fr_pol(8.6,i*15+7), fr_pol(7.2,i*15+9.5)]]);
        circle(3.7, $fn=24); }
    translate([0,0,4-eps]) fr_rev([[3.7,0],[6,0],[6,2],[5.4,2.6],[3.7,2.6]], 32);
}
module fr_cliquet() translate([0,0,FR_ZR]) linear_extrude(height=1.5) difference() {
    fr_arrondi(2.5) union() {
        translate(FR_PIV) circle(5.4, $fn=32);
        hull() { translate(FR_PIV) circle(3.6, $fn=24); translate([-26,-64.9]) circle(2.2, $fn=24); }
        hull() { translate([-26,-64.9]) circle(2.2, $fn=24); translate([-13,-65.7]) circle(1.9, $fn=20); }
        hull() { translate([-13,-65.7]) circle(1.9, $fn=20); translate([-10.9,-63.9]) circle(0.7, $fn=16); }   // bec dans la denture
        hull() { translate(FR_PIV) circle(3.6, $fn=24); translate(FR_CLIQ) circle(3.4, $fn=24); }
    }
    translate(FR_PIV) circle(2.65, $fn=24); translate(FR_CLIQ) circle(1.1, $fn=16);
}
module fr_ressort_cliquet() fr_tube(fr_trac(FR_CLIQ, FR_CLIQ2, 7.4, [FR_ZR,FR_ZR+1.5], [FR_ZB,FR_ZA], 2.1, 0.45, 10.5), 0.45, 10);
// maintiens latéraux : épingle, ressort, coupelle
FR_HZ = FR_ZA + 10;      // dessus de coupelle
module fr_epingle(s) translate([s*FR_HD,0,0]) {
    fr_h = FR_HZ + 1.6;
    translate([0,0,FR_PZ-FR_PT-1.2]) fr_rev([[0,0],[4,0],[4.6,0.5],[4.6,1.2],[1.6,1.2],[1.6,fr_h-FR_PZ+FR_PT+1.2],[0,fr_h-FR_PZ+FR_PT+1.2]], 28);
    translate([0,0,fr_h]) rbox([2.2, 7.6, 2.4], 0.8, 12);
}
module fr_maintien_ressort(s) translate([s*FR_HD,0,FR_ZA]) fr_tube(fr_comp(6.3, 5.2, 0.8, 3.6, 8.8), 0.8, 12);
module fr_maintien_coupelle(s) translate([s*FR_HD,0,FR_HZ-1.2]) difference() {
    fr_rev([[0,-0.6],[3.2,-0.6],[4,0],[6.8,0],[7.2,-1.6],[8,-1.6],[7.8,0.4],[7,1.2],[3.8,1.2],[2.8,0.4],[0,0.4]], 44);
    translate([0,0,-2]) linear_extrude(height=6) { square([2.8, 8.4], center=true); circle(1.9, $fn=20); }
}

// ======================================================= CÂBLE DE FREIN À MAIN
FR_CBS = [22, FR_CB_Y, -15.8];                  // arrêt de gaine, dans l'alignement du levier
FR_CBT = fr_spline([FR_CBS, [31,FR_CB_Y,-17.2], [40,FR_CB_Y,-21], [49,FR_CB_Y,-27.5], [57,FR_CB_Y+0.5,-35], [65,FR_CB_Y+1.5,-42]], 6);
module fr_cable_gaine() fr_tube(fr_spline([[61,FR_CB_Y+1,-38.5], [70,FR_CB_Y+2.5,-46], [84,FR_CB_Y+8,-57], [100,FR_CB_Y+18,-66], [115,FR_CB_Y+33,-71], [126,FR_CB_Y+51,-72]], 10), 5, 20);
module fr_cable_metal() {
    fr_tube(FR_CBT, 4, 24);                                                                        // guide coudé
    translate(FR_CBS) rotate([0,95,0]) translate([0,0,-0.6]) fr_rev([[1.4,0],[5,0],[5.4,0.5],[5.4,2],[3.8,2.4],[1.4,2.4]], 32);
    translate([49,FR_CB_Y,FR_PZ-FR_PT-2]) linear_extrude(height=2) rrect(27, 15, 5, $fn=32);         // bride d'arrêt contre le plateau
    translate([126,FR_CB_Y+51,-72]) rotate([0,0,59]) rotate([0,91,0]) { translate([0,0,-9]) fr_rev([[0,0],[5.6,0],[6,0.6],[6,11],[5,12],[0,12]], 32); translate([0,0,3]) fr_filet(3, 20, 1); }
}
module fr_cable_ame() {
    p0 = [-46.6, FR_CB_Y, FR_CB_Z]; fr_tube([p0, FR_CBS], 1.25, 12);
    translate(p0) rotate([90,0,0]) translate([0,0,-4.5]) fr_rev([[0,0],[2.6,0],[3.2,0.6],[3.2,8.4],[2.6,9],[0,9]], 28);
}
module fr_cable_ressort() let(p=[-39.6,FR_CB_Y,-10.1], q=[21.2,FR_CB_Y,-15.75]) between(p,q) fr_tube(fr_comp(3.6,3.6,0.6,12,norm(q-p)), 0.6, 12);

// ======================================================= TAMBOUR (fonte)
FR_TB = concat([[26.2,-19],[35.5,-19],[36.5,-18],[37.5,-6],[40.5,14],[43,18.4],[47,20],[97.5,20],[100,19.2],[FR_DR,17.6],[FR_DR,-21.6],[FR_DR+1.2,-23.6],[110.6,-23.6],[111.4,-22.8],[111.4,-19],[110.6,-18.2],[108.4,-17.6]],
    [for (z=[-12,-5,2]) each [[107.8,z-0.8],[111,z],[111,z+2.6],[107.6,z+3.4]]],
    [[107,12],[106.4,20],[104.6,23.8],[102.6,25.2],[99,25.8],[78,25.8],[75.4,26.4],[74,27.4],[42,27.4],[36,28.4],[34,30],[33.4,32.6],[32.6,33.4],[24.9,33.4],[24.2,32.8],[24.2,24.2],[26.2,23.05]]);
module fr_tambour() difference() {
    fr_rev(FR_TB, 144);
    translate([0,0,16]) linear_extrude(height=20) {
        for (k=[0:3]) rotate(45+k*90) translate([54,0]) circle(6.2, $fn=32);                       // vis de roue 4 × 108
        for (a=[0,180]) rotate(a) translate([54,0]) circle(4.1, $fn=28);                            // extraction, centrage
    }
    for (k=[0:3]) at_polar(54, 45+k*90, 26.4) cylinder(r1=6.2, r2=7.6, h=1.4, $fn=32);
    translate([0,0,-15.5]) cylinder(r=28.1, h=1.5, $fn=72);                                        // gorge du circlip
}
module fr_tambour_marquage() translate([0,0,25.75]) linear_extrude(height=0.3) for (i=[0:11]) rotate(-90-(i-5.5)*5.6) translate([85,0]) rotate(-90)
        text("MAX Ø 204,5 "[i], size=8, halign="center", valign="baseline", font="DejaVu Sans:style=Bold", $fn=8);      // diamètre maximal, marqué sur la toile
module fr_tambour_piste() difference() {
    translate([0,0,-21.2]) cylinder(r=FR_DR+0.02, h=38, $fn=144);
    translate([0,0,-22]) cylinder(r=FR_DR-0.25, h=40, $fn=144);
}

// ======================================================= ROULEMENT, ÉCROU, CAPUCHON
module fr_roulement() {
    translate([0,0,-14]) fr_rev([[22.6,0.4],[25.2,0],[26,0.9],[26,36.1],[25.2,37],[22.6,36.6],[22.6,34],[21.4,33],[21.4,4],[22.6,3]], 96);
    for (z=[[-14,4.48],[4.52,23]]) fr_rev([[12.55,z[0]+0.6],[13.2,z[0]],[16.2,z[0]],[16.8,z[0]+0.6],[16.8,z[1]-0.6],[16.2,z[1]],[13.2,z[1]],[12.55,z[1]-0.6]], 72);
}
module fr_roulement_joints() {
    fr_rev([[16.75,20.2],[17.6,20.4],[18.4,21.6],[21,21.7],[21.6,22.3],[22.65,22.3],[22.65,20.2],[21,19.8],[17.6,19.2],[16.75,19.2]], 72);
    fr_rev([[16.75,-10.4],[22.65,-10.4],[22.65,-11.6],[16.75,-11.6]], 72);
}
module fr_roulement_codeur() fr_rev([[17,-13.2],[21.8,-13.2],[21.9,-12.6],[21.9,-11.5],[17,-11.5]], 72);
module fr_roulement_circlip() translate([0,0,-15.45]) linear_extrude(height=1.4) difference() {
    union() { difference() { circle(28, $fn=96); translate([0.8,0]) circle(24.6, $fn=96); translate([26,0]) square([12,9], center=true); }
        for (s=[-1,1]) translate([24.4, s*6.6]) circle(2.9, $fn=28); }
    for (s=[-1,1]) translate([24.2, s*6.6]) circle(1.2, $fn=20);
}
module fr_ecrou() translate([0,0,23.05]) difference() {
    union() {
        fr_rev([[10,0],[16.6,0],[17.4,0.6],[17.4,2],[16.6,2.8],[10,2.8]], 64);
        translate([0,0,2.7]) fr_six(30, 9.4, 1);
        fr_rev([[10,12],[12.6,12],[12.2,13],[12,15.8],[10,15.8]], 48);
    }
    translate([0,0,-1]) cylinder(r=10.02, h=20, $fn=48);
    translate([0,0,-0.01]) cylinder(r1=11, r2=10, h=1, $fn=48);
    translate([13.6,0,14.6]) rotate([90,0,0]) cylinder(r=2.4, h=3.4, center=true, $fn=24);     // coup de sertissage
}
FR_CAP = fr_lisse([[24.05,26.2],[24.05,33.6],[25.8,34.2],[25.3,43.5],[20,46.6],[14,46.6],[11,47.6],[0.02,47.6]], 2.2);
module fr_capuchon() { T=_fr_tan(FR_CAP); n=len(FR_CAP); fr_rev(concat([for (i=[0:n-1]) [max(0,(FR_CAP[i]+0.1*[T[i][1],-T[i][0]])[0]), (FR_CAP[i]+0.1*[T[i][1],-T[i][0]])[1]]],
    [for (i=[n-1:-1:0]) let(q=FR_CAP[i]-1.0*[T[i][1],-T[i][0]]) [i==n-1 ? 0 : q[0], q[1]]]), 96); }

// ======================================================= CONTEXTE : FUSÉE ET BRAS D'ESSIEU
module fr_fusee() {
    difference() { fr_rev([[0,-52],[50,-52],[55,-50],[56,-48],[56,-41.2],[55,-40.25],[26,-40.25],[24.6,-39.6],[24.2,-34],[20,-26],[16.4,-20],[16,-14.05],[12.5,-14.05],[12.5,22.6],[11.8,23],[9.98,23.1],[9.98,39],[9,40],[0,40]], 96);
        for (k=[0:3]) at_polar(40, 45+k*90, -50) cylinder(r=5.05, h=12, $fn=32); }
    hull() { translate([14,4,-66]) rotate([0,90,0]) rcyl(20, 6, 3, 48); translate([10,3,-53]) cylinder(r=30, h=2, $fn=64); }
    translate([19,4,-66]) rotate([0,90,0]) difference() { rcyl(20, 46, 1.5, 56); translate([0,0,6]) cylinder(r=16.5, h=70, $fn=56); }
}
module fr_fusee_vis() for (k=[0:3]) at_polar(40, 45+k*90, -38.2) {
    fr_rev([[0,0],[9,0],[9,1],[7.4,2.2],[0,2.2]], 40); translate([0,0,2.1]) fr_six(13, 6); translate([0,0,-11]) fr_filet(4.9, 11.01, 1.25);
}
