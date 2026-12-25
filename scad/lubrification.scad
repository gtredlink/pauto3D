// Thème LUBRIFICATION ET CARTER D'HUILE — même moteur que embiellage.scad et culasse.scad (entraxe 85, alésage 78).
// Repère : axe du vilebrequin = X (distribution vers -X, volant vers +X), cylindres vers +Z, admission +Y (filtre, reniflard),
// échappement -Y (jauge). Origine : centre du vilebrequin, palier n°3. Semelle du bloc à z = 0, plan de culasse à z = 210,3.
// Trajet de l'huile : crépine -> pompe trochoïdale (aspiration côté -Y, refoulement côté +Y, limiteur de pression sur le refoulement)
// -> canal coulé du carter supérieur -> support de filtre -> échangeur -> filtre -> retour par la vis creuse -> bloc -> rampe -> paliers.
// Pompe sous le vilebrequin, entraînée par la chaîne de kit_chaine_distribution.scad (pas 8, pignons 20 / 24 dents).
// Carter en deux parties : supérieur en aluminium nervuré (z 0 … -78), inférieur en tôle emboutie de 2 mm, puits profond à l'avant.
include <common.scad>
use <embiellage.scad>
use <kit_chaine_distribution.scad>

LUB_ZB = -78;                      // plan de joint du carter inférieur
LUB_ZT = LUB_ZB - 1.5;             // dessus de la bride en tôle (sous le joint)
LUB_ZF = -207;                     // dessous du fond
LUB_P  = [-12, -112];              // axe de la pompe (y, z) : pignon de pompe de kit_chaine_distribution
LUB_MAXI = -122;  LUB_MINI = -146; // niveaux d'huile (environ un litre entre les deux)
LUB_CREP = [-75, -20, -196];       // bouche de la crépine
LUB_BIELLE = 80;                   // rayon balayé par les têtes de bielle
assert(LUB_MAXI < -LUB_BIELLE - 10, "le niveau maxi reste sous les bielles");
assert(LUB_CREP[2] < LUB_MINI - 30, "crépine immergée au niveau mini");
assert(LUB_CREP[2] - (LUB_ZF + 2) >= 6 && LUB_CREP[2] - (LUB_ZF + 2) <= 12, "crépine à 6-12 mm du fond");

// ---------- outils
module lub_yz() multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();
module lub_ex(x0, x1) translate([x0,0,0]) lub_yz() linear_extrude(height=x1-x0, convexity=8) children();          // 2D = (y, z)
module lub_ey(y0, y1) translate([0,y1,0]) rotate([90,0,0]) linear_extrude(height=y1-y0, convexity=8) children();  // 2D = (x, z)
module lub_ez(z0, z1) translate([0,0,z0]) linear_extrude(height=z1-z0, convexity=8) children();                    // 2D = (x, y)
module lub_exd(x0, x1, c=1.2) { lub_ex(x0+c, x1-c) children(); lub_ex(x0+c*0.35, x1-c*0.35) offset(delta=-c*0.3) children(); lub_ex(x0, x1) offset(delta=-c) children(); }
module lub_ezd(z0, z1, c=1.2) { lub_ez(z0+c, z1-c) children(); lub_ez(z0+c*0.35, z1-c*0.35) offset(delta=-c*0.3) children(); lub_ez(z0, z1) offset(delta=-c) children(); }
module lub_eyd(y0, y1, c=1.2) { lub_ey(y0+c, y1-c) children(); lub_ey(y0+c*0.35, y1-c*0.35) offset(delta=-c*0.3) children(); lub_ey(y0, y1) offset(delta=-c) children(); }
module lub_doux(r1, r2) offset(r=-r1) offset(delta=r1) offset(r=r2) offset(delta=-r2) children();                  // congés rentrants r1, sortants r2
function lub_u(v) = v / norm(v);
module lub_o(p, d) let(u=lub_u(d)) translate(p) rotate([0, acos(u[2]), atan2(u[1], u[0])]) children();             // +Z local -> d
module lub_cyl(p, d, r, h, fn=32) lub_o(p, d) cylinder(r=r, h=h, $fn=fn);
// tube balayé (polyèdre) ; wall = 0 : plein
function lub_bez(a, b, c, d, n=16) = [for (i=[0:n]) let(t=i/n) pow(1-t,3)*a + 3*pow(1-t,2)*t*b + 3*(1-t)*t*t*c + pow(t,3)*d];
function lub_pt(T, i, acc) = i >= len(T) ? acc : lub_pt(T, i+1, concat(acc, [lub_u(acc[i-1] - (acc[i-1]*T[i])*T[i])]));
function lub_q(a, b, c, d) = [[a,b,c],[a,c,d]];
module lub_tube(P, ro, wall=0, s=24) {
    n = len(P); T = [for (i=[0:n-1]) lub_u(P[min(i+1,n-1)] - P[max(i-1,0)])];
    N = lub_pt(T, 1, [let(a = abs(T[0][2]) > 0.9 ? [1,0,0] : [0,0,1]) lub_u(a - (a*T[0])*T[0])]); K = n*s; e = K - s;
    ring = function(r) [for (i=[0:n-1]) let(B = cross(N[i], T[i])) for (j=[0:s-1]) let(a=360*j/s) P[i] + r*cos(a)*N[i] + r*sin(a)*B];
    side = [for (i=[0:n-2], j=[0:s-1]) let(k=(j+1)%s) each lub_q(i*s+j, i*s+k, (i+1)*s+k, (i+1)*s+j)];
    if (wall <= 0) polyhedron(ring(ro), concat(side, [for (j=[1:s-2]) [0,j+1,j]], [for (j=[1:s-2]) [e,e+j,e+j+1]]), convexity=8);
    else polyhedron(concat(ring(ro), ring(ro-wall)), concat(side,
        [for (i=[0:n-2], j=[0:s-1]) let(k=(j+1)%s) each lub_q(K+i*s+j, K+(i+1)*s+j, K+(i+1)*s+k, K+i*s+k)],
        [for (j=[0:s-1]) let(k=(j+1)%s) each lub_q(k, j, K+j, K+k)], [for (j=[0:s-1]) let(k=(j+1)%s) each lub_q(e+j, e+k, K+e+k, K+e+j)]), convexity=8);
}
// vis à embase : sous-tête en p, tige vers d (longueur l), tête de l'autre côté
module lub_vis(p, d, r, l, s, h) lub_o(p, d) {
    rotate_extrude($fn=14) polygon(concat([[0,-eps],[r,-eps]], [for (i=[0:floor(l/2)-2]) each [[r, i*2+0.4],[r-0.5, i*2+1.4]]], [[r-0.6,l],[0,l]]));
    rotate([180,0,0]) { cylinder(r1=s*0.72, r2=s*0.64, h=1.6, $fn=24); translate([0,0,1.5]) intersection() { hex(s, h); cylinder(r1=s*0.5+h, r2=s*0.5, h=h, $fn=18); } }
}

// ============================================================ BLOC (contexte translucide)
function lub_px(i) = -127.5 + 85*i;
function lub_mx(k) = -170 + 85*k;
function lub_vis_haut() = concat([for (x=[-157,-45,10,65,120,165]) [x, 98.5]], [for (x=[-157,-95,-35,62,110,165]) [x, -98.5]]);
LUB_RX = 85;   function lub_vis_renif() = [for (s=[-1,1], z=[118, 180]) [LUB_RX + s*31, z]];
module lub_bloc() difference() {
    union() { ctx_bloc(); mirror([0,1,0]) ctx_bloc(); }
    for (q=lub_vis_haut()) translate([q[0], q[1], -1]) cylinder(r=4.05, h=20, $fn=16);
    for (p=lub_pastilles()) translate([p[0], p[1]*66, 150]) rotate([90,0,0]) cylinder(r=17.45, h=12, center=true, $fn=48);
    for (q=lub_vis_renif()) translate([q[0], 60, q[1]]) rotate([-90,0,0]) cylinder(r=3.05, h=20, $fn=12);
    translate([LUB_RX, 60, 150]) rotate([-90,0,0]) cylinder(r=13, h=20, $fn=32);
    translate([LUB_JX, -110, 44]) rotate([-90,0,0]) cylinder(r=3.05, h=30, $fn=12);
    translate([-85, 93, -1]) cylinder(r=4.6, h=15, $fn=20);
}
module lub_chapeaux() difference() { ctx_chapeaux(); translate([-181,41.99,-15.31]) rotate([0,90,0]) cylinder(r=3.05, h=14, $fn=14); }
// huile sous pression dans le bloc : montée depuis le filtre, rampe principale, une descente par palier
module lub_huile_bloc() {
    pipe([[-85,93,0.1],[-85,93,14],[-85,52,95]], 4.4, 20);
    translate([-176,52,95]) rotate([0,90,0]) cylinder(r=4.8, h=352, $fn=24);
    for (k=[0:4]) rod([lub_mx(k),52,95], [lub_mx(k),12.6,23], 3, 16);
}

// ============================================================ PASTILLES DE DESSABLAGE
function lub_pastilles() = [[-127.5,-1],[-42.5,-1],[42.5,-1],[-127.5,1],[-42.5,1]];
module lub_pastille() rotate_extrude($fn=64) polygon([[0,0],[15,0],[16.4,0.4],[17.2,1.3],[17.45,2.6],[17.45,7],[16,7],[16,3],[15.2,1.9],[14,1.5],[0,1.5]]);
module lub_pastilles_cote(s) for (p=lub_pastilles()) if (p[1] == s) translate([p[0], s*62.6, 150]) rotate([s > 0 ? -90 : 90, 0, 0]) lub_pastille();
module lub_pastilles_echappement() lub_pastilles_cote(-1);
module lub_pastilles_admission() lub_pastilles_cote(1);

// ============================================================ VILEBREQUIN (contexte)
module lub_vilebrequin() {                                       // forme de embiellage.scad, sans ses détails d'usinage
    a = [0,180,180,0];
    for (i=[0:3]) {
        for (x=[lub_px(i)-31.5, lub_px(i)+12]) lub_exd(x, x+19.5, 2.5) rotate(a[i]) bras2d();
        translate([0,0,41.8*cos(a[i])]) lub_ex(lub_px(i)-13, lub_px(i)+13) circle(21.5, $fn=48);
    }
    for (k=[0:4]) lub_ex(k == 0 ? -186 : lub_mx(k)-12, k == 4 ? 184 : lub_mx(k)+12) circle(24, $fn=48);
    translate([-257,0,0]) rotate([0,90,0]) rotate_extrude($fn=64) polygon([[7,0],[17.5,0],[19,1.5],[19,72],[7,72]]);
    lub_ex(181, 200) difference() { circle(44, $fn=72); circle(20, $fn=48); }
}
module lub_pignon_vilo() kcd_pignon_vilebrequin();

// ============================================================ CARTER SUPÉRIEUR (aluminium coulé, parois 3,5 mm)
LUB_JX = 20;  LUB_JD = lub_u([0, -0.42, 1]);                    // axe de la jauge
function lub_jp(z) = [LUB_JX, -111 - 0.42*z, z];                // point de cet axe à la hauteur z
LUB_FX = -103;  LUB_FY = 160;                                   // axe du filtre
LUB_FZ = -38;                                                   // face d'appui de l'échangeur sous le support
function lub_vis_bas() = concat([for (x=[-192,-142,-88,-34,20,74,128,172], s=[-1,1]) [x, s*96.5]], [for (y=[-52,0,52]) [-214, y]], [for (y=[-48,48]) [181, y]]);
module lub_rect(x0, x1, y, r) offset(r=r, $fn=48) offset(delta=-r) translate([x0, -y]) square([x1-x0, 2*y]);
module lub_bas2d(d=0) difference() {                            // bride commune : carter supérieur, joint, tôle
    offset(r=3, $fn=32) offset(delta=-3) union() { lub_rect(-221+d, 189-d, 104-d, 15); if (d == 0) for (q=lub_vis_bas()) translate(q) circle(8.5, $fn=32); }
    children();
}
LUB_VP = [[-170,-66],[-170,66],[-151,66]];                       // vis de pompe (x, y)
LUB_PO = [-165, 46];                                            // orifice de refoulement (x, y)
module lub_profil_cote() lub_doux(3.5, 0.8, $fn=24) { translate([89,-9]) square([15,9]); translate([89,LUB_ZB]) square([3.5,-LUB_ZB]); translate([85,LUB_ZB]) square([19,8]); }
module lub_carter_sup() difference() {
    union() {
        for (s=[0,1]) mirror([0,s,0]) lub_ex(-179, 179) lub_profil_cote();
        lub_ez(LUB_ZB, LUB_ZB+8) lub_bas2d() lub_rect(-204, 171, 85, 12);
        for (x=[[-179,-174.5],[174.5,179]]) lub_ex(x[0], x[1]) difference() {                 // parois d'extrémité, échancrées autour des paliers
            translate([-90,LUB_ZB]) square([180,-LUB_ZB]);
            lub_doux(0.1, 12, $fn=48) translate([-57,-50]) square([114,80]);
        }
        lub_ez(LUB_ZB, -62) difference() { lub_rect(-208,-170,92.5,12); lub_rect(-204.5,-160,89,9); translate([-179,-100]) square([20,200]); }     // avancée sous le carter de chaîne
        lub_ez(-66,-62) difference() { lub_rect(-213,-170,98,13); lub_rect(-204.5,-160,89,9); translate([-179,-100]) square([20,200]); }
        for (k=[1:3]) lub_ex(lub_mx(k)-2, lub_mx(k)+2) difference() {                          // traverses de raidissement
            translate([-90,LUB_ZB]) square([180,-LUB_ZB-3]);
            lub_doux(0.1, 14, $fn=48) translate([-72,-56]) square([144,80]);
            for (y=[-54,-18,18,54]) translate([y,-67]) scale([1.5,1]) circle(6, $fn=32);
        }
        for (q=lub_vis_haut()) intersection() { translate([q[0],q[1],-29]) cylinder(r1=9, r2=11.2, h=27, $fn=40); translate([q[0]-20, q[1] > 0 ? 80 : -92, -40]) cube([40,12,40]); }   // bossages de vis
        lub_ez(LUB_ZB, LUB_ZB+8) translate([-177,-90]) square([34,180]);                        // platine de pompe
        for (y=[-40,0]) lub_ex(-176,-143) translate([y-1.5,-72]) square([3,6]);
        lub_cyl([LUB_PO[0],LUB_PO[1],-68], [0,1,0], 7.5, 52, 40);                               // canal de refoulement
        translate([LUB_PO[0],LUB_PO[1],-68]) sphere(7.5, $fn=40);
        translate([LUB_PO[0],96.3,-68]) sphere(7.5, $fn=40);
        lub_cyl([LUB_PO[0],96.3,-68], [0,0,1], 7.5, 32, 40);
        translate([LUB_PO[0],96.3,-36]) sphere(7.5, $fn=40);
        lub_cyl([LUB_PO[0],96.3,-36], [1,0,0], 7.5, 40, 40);
        lub_ey(90, 103.5) difference() { translate([LUB_FX,-36]) rrect(84,54,9, $fn=40); translate([LUB_FX,-36]) rrect(76,46,6, $fn=40); }                                  // portée du support de filtre
        lub_ey(90, 104) for (s=[-1,1]) { translate([LUB_FX+s*18,-36]) circle(10.5, $fn=40); for (t=[-1,1]) translate([LUB_FX+s*33,-36+t*18]) circle(8, $fn=32); }
        lub_ey(90, 103) translate([LUB_FX-1.5,-60]) square([3,48]);
        lub_cyl([-85,94.5,-36], [0,0,1], 7.8, 36, 40);                                          // montée vers le bloc
        lub_o(lub_jp(-52), LUB_JD) { cylinder(r=9, h=44, $fn=48); translate([0,0,44-eps]) cylinder(r1=9, r2=8, h=1, $fn=48); }
    }
    for (q=lub_vis_haut()) { translate([q[0],q[1],-12]) cylinder(r=4.3, h=20, $fn=20); translate([q[0],q[1],-26]) cylinder(r=8.2, h=17, $fn=32); }
    for (q=lub_vis_bas()) translate([q[0],q[1],LUB_ZB-1]) cylinder(r=3.05, h=8, $fn=16);
    for (q=LUB_VP) translate([q[0],q[1],LUB_ZB-1]) cylinder(r=4.05, h=20, $fn=20);
    translate([LUB_PO[0],LUB_PO[1],LUB_ZB-1]) cylinder(r=5.5, h=11, $fn=32);
    for (y=[-20,20]) translate([-160,y,LUB_ZB-1]) scale([1,1.6,1]) cylinder(r=6, h=12, $fn=32);  // retours d'huile
    for (s=[-1,1]) { lub_cyl([LUB_FX+s*18,105,-36], [0,-1,0], 5.5, 14, 32); for (t=[-1,1]) lub_cyl([LUB_FX+s*33,105,-36+t*18], [0,-1,0], 4.05, 13, 20); }
    translate([-85,93,-12]) cylinder(r=4.6, h=14, $fn=24);
    lub_o(lub_jp(-40), LUB_JD) cylinder(r=5.55, h=60, $fn=40);
    lub_o(lub_jp(-8.6), LUB_JD) cylinder(r=9.2, h=30, $fn=40);                                     // portée du joint torique
    lub_o(lub_jp(-90), LUB_JD) cylinder(r=3.4, h=60, $fn=24);
}
module lub_carter_sup_nervures() {
    p = [[91,-8],[101,-8],[96.5,-22],[95.5,-40],[96.5,-60],[101,-71],[91,-71]];
    for (x=[-28,-8,45,85,103,145]) lub_ex(x-1.5, x+1.5) polygon(p);
    mirror([0,1,0]) for (x=[-172,-140,-118,-75,-55,-15,45,85,103,145]) lub_ex(x-1.5, x+1.5) polygon(p);
    for (s=[-1,1]) lub_ex(s > 0 ? 42 : -14, s > 0 ? 172 : -4) translate([91,-41.5]) square([4.6,3]);
    mirror([0,1,0]) for (x=[[-174,2],[38,172]]) lub_ex(x[0], x[1]) translate([91,-41.5]) square([4.6,3]);
}
module lub_carter_sup_vis() for (q=lub_vis_haut()) lub_vis([q[0],q[1],-9.02], [0,0,1], 4, 21, 11, 7);

// ============================================================ CARTER INFÉRIEUR (tôle emboutie, 2 mm)
// contour en U décrit par la fraction f de sa longueur : (xs, y) -> (x1, y) -> (x1, -y) -> (xs, -y), coins de rayon r
function lub_U(f, y, xs, x1, r) = let(s = sign(x1-xs), a = abs(x1-xs)-r, q = PI*r/2, b = 2*(y-r), L = 2*a+2*q+b, t = f*L)
    t < a ? [xs+s*t, y] : t < a+q ? let(w=(t-a)/r*180/PI) [xs+s*(a+r*sin(w)), y-r+r*cos(w)] :
    t < a+q+b ? [x1, y-r-(t-a-q)] : t < a+2*q+b ? let(w=(t-a-q-b)/r*180/PI) [xs+s*(a+r*cos(w)), -(y-r)-r*sin(w)] : [xs+s*(L-t), -y];
LUB_XS = 38;  LUB_M1 = 134;  LUB_M2 = 90;                       // raccord avant / arrière, points par moitié
// points de contrôle de la coupe de tôle : [y, x avant, x arrière, rayon, z] ; d = 2 pour la peau intérieure
function lub_ctl(d) = [[88-d,-208+d,175-d,15,LUB_ZT-2+d],[84-d,-204+d,171-d,13,LUB_ZT-2+d],[82-d,-203.5+d,168-d,15,-118+d],[79-d,-202.5+d,78-d,24,-132+d],[72-d,-196+d,54-d,20,LUB_ZF+d],[54,-178,34,14,LUB_ZF+d]];
LUB_RF = [0, 4, 15, 12, 15, 0];                                 // rayons des congés
function lub_nerf(x, k) = k < 0.02 || k > 0.98 ? 0 : 3.2*sin(180*k)*max([for (c=[-165,-125,-85,-45,-5]) let(u=abs(x-c)/13) u < 1 ? 0.5+0.5*cos(180*u) : 0]);   // bossages verticaux d'emboutissage
function lub_coupe(f, av, d) = let(C = lub_ctl(d), P = [for (c=C) let(q=lub_U(f, c[0], LUB_XS, av ? c[1] : c[2], c[3])) [q[0],q[1],c[4]]])
    concat([P[0]], [for (i=[1:4]) let(a=P[i-1]-P[i], b=P[i+1]-P[i], la=norm(a), lb=norm(b), r=LUB_RF[i] + (d > 0 ? (i==1||i==3 ? 1.5 : -1.5) : 0),
        A=P[i]+a/la*min(r,la*0.45), B=P[i]+b/lb*min(r,lb*0.45)) for (t=[0:4]) let(u=t/4) (1-u)*(1-u)*A + 2*u*(1-u)*P[i] + u*u*B], [P[5]]);
// raffine le grand panneau du puits (entre les congés 3 et 4) pour porter les bossages
function lub_ligne(f, av, d) = let(c = lub_coupe(f, av, d)) concat([for (i=[0:15]) c[i]],
    [for (i=[1:6]) let(k=i/7, p=c[15]+(c[16]-c[15])*k) [p[0], p[1] - (abs(p[1]) > 60 ? sign(p[1])*lub_nerf(p[0], k) : 0), p[2]]], [for (i=[16:21]) c[i]]);
module lub_tole_cuve() {
    U = concat([for (i=[0:LUB_M1-1]) [i/LUB_M1, true]], [for (i=[0:LUB_M2-1]) [1-i/LUB_M2, false]]); M = len(U); K = 28; S = M*K;
    pts = [for (d=[0,2]) for (u=U) each lub_ligne(u[0], u[1], d)];
    polyhedron(pts, concat(
        [for (i=[0:M-1], k=[0:K-2]) let(j=(i+1)%M) each lub_q(i*K+k, i*K+k+1, j*K+k+1, j*K+k)],
        [for (i=[0:M-1], k=[0:K-2]) let(j=(i+1)%M) each lub_q(S+i*K+k, S+j*K+k, S+j*K+k+1, S+i*K+k+1)],
        [for (i=[0:M-1]) let(j=(i+1)%M) each lub_q(i*K, j*K, S+j*K, S+i*K)],
        [for (i=[0:M-1]) let(j=(i+1)%M) each lub_q(i*K+K-1, S+i*K+K-1, S+j*K+K-1, j*K+K-1)]), convexity=10);
}
LUB_DR = [8, 28];  LUB_NIV = [-140, 28];                         // vidange et capteur de niveau (x, y)
function lub_vis_niv() = [for (k=[0:2]) LUB_NIV + 19*[cos(k*120+90), sin(k*120+90)]];
module lub_tole_fond() {                                         // fond percé, bride et bord tombé
    lub_ez(LUB_ZF, LUB_ZF+2) difference() { polygon([for (p=[-1:0]) for (i=[0:60]) let(f = p < 0 ? i/60 : 1-i/60) lub_U(f, 54.5, LUB_XS, p < 0 ? -178.5 : 34.5, 14)]);
        translate(LUB_DR) circle(7.2, $fn=40); translate(LUB_NIV) circle(12.3, $fn=48); for (q=lub_vis_niv()) translate(q) circle(2.7, $fn=16); }
    lub_ez(LUB_ZF+2-eps, LUB_ZF+11) translate(LUB_DR) difference() { circle(12.5, $fn=48); circle(7.05, $fn=40); }   // bossage taraudé soudé
    lub_ez(LUB_ZT-2, LUB_ZT) lub_bas2d() { lub_rect(-207.5,174.5,87.5,14.5); for (q=lub_vis_bas()) translate(q) circle(3.5, $fn=20); }
    lub_ez(LUB_ZT-6, LUB_ZT-0.6) difference() { offset(delta=0.6) lub_bas2d(); offset(delta=-1.4) lub_bas2d(); }
}
module lub_carter_vis() for (q=lub_vis_bas()) lub_vis([q[0],q[1],LUB_ZT-2.02], [0,0,1], 3, 11, 10, 5.5);

// ============================================================ JOINT DU CARTER INFÉRIEUR
module lub_joint_carter() difference() {
    union() { lub_ez(LUB_ZT, LUB_ZB) lub_bas2d(0) lub_rect(-206,173,86,13); }
    for (q=lub_vis_bas()) translate([q[0],q[1],LUB_ZT-1]) cylinder(r=3.6, h=4, $fn=24);
}

// ============================================================ BOUCHON DE VIDANGE, JOINT, CAPTEUR DE NIVEAU
module lub_bouchon_vidange() lub_vis([LUB_DR[0],LUB_DR[1],LUB_ZF-1.6], [0,0,1], 7, 13.5, 17, 9);
module lub_joint_vidange() translate([LUB_DR[0],LUB_DR[1],LUB_ZF-1.6]) rotate_extrude($fn=64) polygon([[7.2,0.2],[7.4,0],[10.6,0],[10.8,0.2],[10.8,1.4],[10.6,1.6],[7.4,1.6],[7.2,1.4]]);
module lub_capteur_niveau() translate([LUB_NIV[0],LUB_NIV[1],LUB_ZF]) {
    translate([0,0,-4]) lub_ezd(0, 4, 0.8) lub_doux(3, 1, $fn=32) { circle(16, $fn=64); for (k=[0:2]) rotate(k*120+90) translate([19,0]) circle(5.5, $fn=32); }
    rcyl(12, 6, 0.8, 48);
    difference() { rcyl(8.5, 58, 1.5, 48); for (a=[0,90]) rotate(a) translate([0,0,33]) cube([4,30,34], center=true); }                // cage de la sonde
    translate([0,0,5]) cylinder(r=3, h=48, $fn=24);
    translate([0,0,-16]) rcyl(11, 13, 1.5, 48);
    translate([10,0,-10]) rotate([0,90,0]) linear_extrude(height=16) difference() { rrect(11,19,2.5); rrect(8,16,1.8); }                          // connecteur
    for (y=[-4,0,4]) translate([9,y,-10]) rotate([0,90,0]) cylinder(r=0.8, h=12, $fn=10);
}
module lub_capteur_niveau_vis() for (q=lub_vis_niv()) lub_vis([q[0],q[1],LUB_ZF-4.02], [0,0,1], 2.5, 11, 8, 4);

// ============================================================ POMPE À HUILE TROCHOÏDALE (rotors 6 / 7 lobes)
LUB_N = 7;  LUB_E = 3.2;  LUB_RC = 27;  LUB_RL = 8;              // lobes du rotor extérieur, excentration, rayon des centres, rayon de lobe
LUB_X = [-183, -178.5, -175, -161, -154];                        // nez, face avant, fond de chambre, plan du couvercle, face du couvercle
LUB_O = LUB_P - [0, LUB_E];                                      // centre du rotor extérieur : cavité maxi en bas, donc aspiration -Y, refoulement +Y
LUB_CL = [37, -128];                                             // axe du limiteur de pression (y, z)
LUB_AS = [-38, -113];                                            // orifice d'aspiration du couvercle (y, z)
LUB_VC = [for (a=[35,145,215,270,322]) LUB_O + 39*[cos(a), sin(a)]];
// profil intérieur = enveloppe des lobes circulaires : les 7 lobes extérieurs touchent le rotor intérieur (jeu calculé nul)
function lub_troch(p) = let(s = atan2(sin((1-LUB_N)*p), LUB_RC/(LUB_E*LUB_N) - cos((1-LUB_N)*p)))
    [LUB_RC*cos(p) - LUB_RL*cos(p+s) - LUB_E*cos(LUB_N*p), -LUB_RC*sin(p) + LUB_RL*sin(p+s) + LUB_E*sin(LUB_N*p)];
module lub_arbre2d(j=0) intersection() { circle(7+j, $fn=48); square([14+2*j, 11+2*j], center=true); }
module lub_rotor_int() lub_ex(LUB_X[2]+0.05, LUB_X[3]-0.03) translate(LUB_P) rotate(90) difference() { offset(delta=-0.05) polygon([for (i=[0:479]) lub_troch(i*0.75)]); lub_arbre2d(0.03); }
module lub_rotor_ext() lub_ex(LUB_X[2]+0.05, LUB_X[3]-0.03) translate(LUB_O) rotate(90) difference() {
    circle(31, $fn=fn_hi);
    offset(r=1.2, $fn=24) offset(delta=-1.2) difference() { circle(25.7, $fn=fn_hi); for (k=[0:LUB_N-1]) rotate(k*360/LUB_N) translate([LUB_RC,0]) circle(LUB_RL, $fn=96); }
}
module lub_arbre() {
    lub_ex(-195.95, -188) translate(LUB_P) circle(5.95, $fn=6);
    lub_ex(-188.01, LUB_X[2]) translate(LUB_P) circle(7, $fn=48);
    lub_ex(LUB_X[2]-eps, LUB_X[3]) translate(LUB_P) rotate(90) lub_arbre2d();
    lub_ex(LUB_X[3]-eps, LUB_X[4]-2.5) translate(LUB_P) circle(5.4, $fn=48);
}
module lub_pompe_contour2d() lub_doux(4, 1.5, $fn=24) {
    translate(LUB_O) circle(34.8, $fn=96);
    for (q=LUB_VC) translate(q) circle(6, $fn=24);
    translate(LUB_AS) circle(12.5, $fn=24);
}
module lub_pompe_corps() difference() {
    union() {
        lub_exd(LUB_X[1], LUB_X[3], 1.2) lub_pompe_contour2d();
        translate([LUB_X[0]-3,LUB_P[0],LUB_P[1]]) rotate([0,90,0]) rotate_extrude($fn=64) polygon([[0,0],[10.5,0],[11.5,1],[12,5],[15,8.5],[0,8.5]]);
        for (k=[0:5]) translate([0,LUB_P[0],LUB_P[1]]) rotate([k*60+15,0,0]) lub_ey(-1.3, 1.3) polygon([[LUB_X[1]+1,8],[LUB_X[0]-0.5,10],[LUB_X[1]-1.2,30],[LUB_X[1]+1,32]]);
        lub_ezd(LUB_ZB-9, LUB_ZB, 0.9) lub_doux(5, 1.5, $fn=28) { translate([-181,-64]) square([20,130]); for (q=LUB_VP) translate(q) circle(10, $fn=28); translate([-172,40]) square([20,24]); translate(LUB_PO) circle(11, $fn=28); }
        hull() { translate([LUB_PO[0],LUB_PO[1],LUB_ZB-8]) cylinder(r=9.5, h=2, $fn=28); translate([LUB_PO[0]-4,LUB_CL[0]-3,-120]) sphere(9.5, $fn=28); }                   // colonne de refoulement
        hull() { translate([-169,LUB_CL[0]-3,-120]) sphere(8.5, $fn=28); translate([-169,8,-114]) sphere(8.5, $fn=28); }
        for (y=[-52,-30]) lub_ex(-179, -163) translate([y-1.4,-106]) square([2.8,20]);                                                    // nervures sous platine
        lub_exd(-185, -144, 1) translate(LUB_CL) circle(10.5, $fn=56);                                                                     // logement du limiteur
        lub_ex(-181, -150) hull() { translate(LUB_CL) circle(4, $fn=24); translate([20,-122]) circle(4, $fn=24); }
    }
    lub_ex(LUB_X[2], LUB_X[3]+1) translate(LUB_O) circle(31.08, $fn=fn_hi);                                                              // chambre
    lub_ex(LUB_X[3], LUB_X[3]+20) translate(LUB_O) circle(43, $fn=48);
    lub_ex(LUB_X[2]-2.2, LUB_X[2]+eps) { translate(LUB_P) arc2d(14.5, 23, 115, 238, 24); translate(LUB_P) arc2d(14.5, 23, -58, 65, 24); }          // lumières : aspiration (-Y), refoulement (+Y)
    lub_ex(LUB_X[0]-10, LUB_X[2]+1) translate(LUB_P) circle(7.05, $fn=48);
    translate([LUB_PO[0],LUB_PO[1],-104]) cylinder(r=5.5, h=40, $fn=32);
    lub_ex(-177, -143) translate(LUB_CL) circle(7.1, $fn=48);
    for (q=LUB_VC) lub_ex(LUB_X[1]+3, LUB_X[3]+1) translate(q) circle(3.05, $fn=20);
    for (q=LUB_VP) { translate([q[0],q[1],LUB_ZB-20]) cylinder(r=4.3, h=30, $fn=20); translate([q[0],q[1],LUB_ZB-40]) cylinder(r=9.8, h=31.2, $fn=28); }
}
module lub_pompe_couvercle() difference() {
    union() {
        lub_exd(LUB_X[3], LUB_X[4]-1, 1) lub_pompe_contour2d();
        lub_exd(LUB_X[4]-3, LUB_X[4]+2, 0.7) lub_bride_asp2d();
        lub_exd(LUB_X[4]-3, LUB_X[4]+1.5, 0.8) translate(LUB_P) circle(11, $fn=48);
        lub_ex(LUB_X[4]-2, LUB_X[4]+0.6) for (a=[-20,20,60,100,250,290]) translate(LUB_P) rotate(a) translate([9,-1.3]) square([24,2.6]);
    }
    lub_ex(LUB_X[3]-1, LUB_X[4]+3) translate(LUB_AS) circle(8, $fn=28);
    lub_ex(LUB_X[3]-1, LUB_X[3]+2.2) { translate(LUB_P) arc2d(14.5, 23, 115, 238, 24); translate(LUB_P) arc2d(14.5, 23, -58, 65, 24); hull() { translate(LUB_AS) circle(7, $fn=32); translate([-30,-113]) circle(7, $fn=32); } }
    lub_ex(LUB_X[4]+1.15, LUB_X[4]+3) translate(LUB_AS) difference() { circle(10.05, $fn=48); circle(8.35, $fn=48); }                        // gorge du joint torique
    lub_ex(LUB_X[3]-1, LUB_X[4]-2) translate(LUB_P) circle(5.45, $fn=48);
    for (q=LUB_VC) lub_ex(LUB_X[3]-1, LUB_X[4]+4) translate(q) circle(3.3, $fn=20);
    for (q=lub_vis_asp()) lub_ex(LUB_X[4]-5.5, LUB_X[4]+4) translate(q) circle(2.55, $fn=16);
}
module lub_pompe_vis_couvercle() for (q=LUB_VC) lub_vis([LUB_X[4]-0.98,q[0],q[1]], [-1,0,0], 3, 17, 10, 5);
module lub_pompe_vis() for (q=LUB_VP) lub_vis([q[0],q[1],LUB_ZB-8.82], [0,0,1], 4, 16.5, 13, 7);
// limiteur de pression : piston, ressort, bouchon, sur l'axe du logement
module lub_clapet_piston() translate([-174,LUB_CL[0],LUB_CL[1]]) rotate([0,90,0]) difference() { rcyl(7.05, 13, 0.6, 48); translate([0,0,3]) cylinder(r=5.4, h=20, $fn=40); translate([0,0,8]) difference() { cylinder(r=8, h=1, $fn=40); cylinder(r=6.5, h=1, $fn=40); } }
module lub_clapet_ressort() translate([-171,LUB_CL[0],LUB_CL[1]]) rotate([0,90,0]) ressort(4.5, 0.75, 7.5, 21.5, 24, 10);
module lub_clapet_bouchon() translate([-144,LUB_CL[0],LUB_CL[1]]) rotate([0,-90,0]) {
    rotate_extrude($fn=40) polygon(concat([[0,-eps],[7.05,-eps],[7.05,0.4]], [for (i=[0:2]) each [[7.05,i*1.5+0.6],[6.5,i*1.5+1.3]]], [[6.4,5.5],[0,5.5]]));
    rotate([180,0,0]) { cylinder(r=10.4, h=2, $fn=48); translate([0,0,1.9]) intersection() { hex(17, 7); cylinder(r1=15, r2=8.8, h=7, $fn=48); } }
}
// entraînement
module lub_chaine(c) kcd_chaine_pompe_couche(c);
module lub_pignon_pompe() kcd_pignon_pompe();
module lub_lame() kcd_lame_pompe();
module lub_lame_vis() translate([0,41.99,-15.31]) { rotate([0,90,0]) { translate([0,0,-187]) difference() { cylinder(r=6.5, h=8, $fn=40); translate([0,0,-1]) cylinder(r=3.1, h=10, $fn=20); } } lub_vis([-196.05,0,0], [1,0,0], 3, 27, 10, 5); }

// ============================================================ CRÉPINE
function lub_vis_asp() = [LUB_AS - [16.5,0], LUB_AS + [16.5,0]];
module lub_bride_asp2d() lub_doux(3, 1, $fn=24) { translate(LUB_AS) circle(12, $fn=36); for (q=lub_vis_asp()) translate(q) circle(6.5, $fn=24); }
LUB_XA = LUB_X[4] + 2;
module lub_crepine() {
    difference() { lub_exd(LUB_XA, LUB_XA+4, 0.6) lub_bride_asp2d(); lub_ex(LUB_XA-1, LUB_XA+9) { translate(LUB_AS) circle(7.4, $fn=40); for (q=lub_vis_asp()) translate(q) circle(2.8, $fn=16); } }
    A = [LUB_XA,LUB_AS[0],LUB_AS[1]]; B = [LUB_CREP[0],LUB_CREP[1],-178];
    lub_tube(concat([A], lub_bez(A+[10,0,0], A+[62,0,2], B+[0,0,52], B+[0,0,8], 18), [B]), 9, 1.6, 28);
    translate([LUB_CREP[0],LUB_CREP[1],LUB_CREP[2]]) scale([1,0.8,1]) {
        rotate_extrude($fn=80) polygon([[7.6,19.5],[9.2,19.5],[9.6,16.5],[12,14.6],[31,10.5],[35.5,8.2],[37,5],[37,1.2],[40,1.2],[40,0],[35.6,0],[35.6,4.6],[34.6,7],[30.6,9.1],[11.4,13.2],[8.2,15.6],[7.6,18]]);
        for (a=[0:45:315]) rotate(a) translate([13,-1.2,0]) rotate([90,0,0]) translate([0,0,-2.4]) linear_extrude(height=2.4) polygon([[0,13],[18,9.3],[18,10.8],[9,13.4],[0,15.4]]);   // nervures embouties
        translate([0,0,0.4]) linear_extrude(height=0.9) intersection() { circle(35.8, $fn=80); union() { for (i=[-6:6]) translate([i*5.8-0.6,-40]) square([1.2,80]); for (i=[-6:6]) translate([-40,i*5.8-0.6]) square([80,1.2]); } }   // tamis
    }
}
module lub_crepine_vis() for (q=lub_vis_asp()) lub_vis([LUB_XA+4.02,q[0],q[1]], [-1,0,0], 2.5, 10, 8, 4.5);
module lub_crepine_joint() translate([LUB_XA-0.8,LUB_AS[0],LUB_AS[1]]) rotate([0,90,0]) rotate_extrude($fn=48) translate([9.2,0.8]) circle(0.8, $fn=16);

// ============================================================ SUPPORT DE FILTRE, MANOCONTACT
LUB_MA = [LUB_FX+14, 137];                                       // manocontact (x, y)
module lub_support_filtre() difference() {
    union() {
        lub_eyd(104, 111, 1) lub_doux(4, 1, $fn=28) { for (s=[-1,1], t=[-1,1]) translate([LUB_FX+s*33,-36+t*18]) circle(8.5, $fn=28); translate([LUB_FX,-36]) rrect(62,30,6, $fn=32); translate([LUB_FX,-36]) rrect(74,12,4, $fn=32); }
        translate([LUB_FX,LUB_FY,LUB_FZ]) rotate_extrude($fn=96) polygon([[0,0],[40.5,0],[41.5,1],[41.5,6.5],[40.5,8],[32,9.5],[24,13],[20,17],[14,19.5],[0,20]]);      // tête
        for (s=[-1,1]) hull() { translate([LUB_FX+s*18,110,-31]) sphere(9, $fn=28); translate([LUB_FX+s*9,LUB_FY-10,-29]) sphere(8.5, $fn=28); }                            // canaux aller et retour
        hull() { translate([LUB_FX-24,109,-37.5]) cube([48,1,5]); translate([LUB_FX-30,LUB_FY-22,-37.5]) cube([60,1,5]); }                                                 // semelle
        for (s=[-1,1]) hull() { translate([LUB_FX+s*32-1.5,109,-36]) cube([3,1,16]); translate([LUB_FX+s*29-1.5,LUB_FY-20,-36]) cube([3,1,5]); }
        lub_ex(LUB_FX-1.5, LUB_FX+1.5) polygon([[110,-34],[110,-17],[135,-20],[150,-20],[150,-34]]);
        translate([LUB_MA[0],LUB_MA[1],-28]) cylinder(r=9.5, h=14, $fn=48);
    }
    translate([LUB_FX-60,90,-80]) cube([120,14,80]);
    translate([LUB_FX-100,111.2,LUB_FZ-100]) cube([200,200,100]);
    translate([LUB_FX,LUB_FY,LUB_FZ-1]) cylinder(r=9.05, h=13, $fn=28);
    translate([LUB_FX,LUB_FY,LUB_FZ-1]) difference() { cylinder(r=27, h=4, $fn=96); cylinder(r=15, h=4, $fn=64); }
    for (s=[-1,1]) { lub_cyl([LUB_FX+s*18,103,-36], [0,1,0], 5.5, 12, 32); for (t=[-1,1]) { lub_cyl([LUB_FX+s*33,103,-36+t*18], [0,1,0], 4.3, 12, 20); lub_cyl([LUB_FX+s*33,111,-36+t*18], [0,1,0], 9.6, 16, 40); } }
    translate([LUB_MA[0],LUB_MA[1],-26]) cylinder(r=5.05, h=20, $fn=32);
}
module lub_support_vis() for (s=[-1,1], t=[-1,1]) lub_vis([LUB_FX+s*33,111.02,-36+t*18], [0,-1,0], 4, 19, 13, 7);
module lub_manocontact() translate([LUB_MA[0],LUB_MA[1],-14]) {
    translate([0,0,-9.5]) cylinder(r=5, h=9.6, $fn=32);
    rcyl(8.6, 1.4, 0.3, 48);
    translate([0,0,1.3]) intersection() { hex(21, 7); cylinder(r1=10.6, r2=17, h=7, $fn=48); cylinder(r1=17, r2=10.6, h=7, $fn=48); }
    translate([0,0,8]) rcyl(9.2, 6, 1.5, 48);
}
module lub_manocontact_connecteur() translate([LUB_MA[0],LUB_MA[1],0]) {
    translate([0,0,-0.2]) rotate_extrude($fn=48) polygon([[0,0],[7.6,0],[7.6,4],[6.2,6],[6.2,15],[4.8,15],[4.8,7],[0,7]]);
    translate([0,0,6]) cylinder(r=1.2, h=8, $fn=16);
    translate([6,0,9]) cube([2.4,4,3], center=true);
}

// ============================================================ ÉCHANGEUR, FILTRE
LUB_EH = 30;                                                     // hauteur de l'échangeur
module lub_echangeur() translate([LUB_FX,LUB_FY,LUB_FZ-LUB_EH]) {
    rotate_extrude($fn=80) polygon(concat([[15,0],[38,0],[39,0.8],[39,2.4]],
        [for (k=[0:7]) let(z=2.8+k*3) each [[41,z],[42.6,z+0.35],[42.6,z+1.5],[41,z+1.9],[39.6,z+2.2],[39.6,z+2.6]]], [[39,LUB_EH-2.4],[39,LUB_EH-0.8],[38,LUB_EH],[33.4,LUB_EH],[33.4,LUB_EH-1.6],[29.4,LUB_EH-1.6],[29.4,LUB_EH],[15,LUB_EH]]));
    for (a=[58,122]) rotate(a) translate([40,0,LUB_EH/2]) rotate([0,90,0]) rotate_extrude($fn=48) polygon([[6.2,-3],[9.5,-3],[9.5,1.5],[8,3],[8,20],[9,21.5],[9,22.5],[7.6,25],[6.2,25]]);
}
module lub_echangeur_joint() translate([LUB_FX,LUB_FY,LUB_FZ-1.6]) rotate_extrude($fn=80) polygon([[29.5,0],[33.3,0],[33.3,1.2],[32.6,1.6],[30.2,1.6],[29.5,1.2]]);
module lub_vis_creuse() translate([LUB_FX,LUB_FY,0]) difference() {
    union() {
        translate([0,0,LUB_FZ+1]) rotate_extrude($fn=40) polygon(concat([[0,0]], [for (i=[0:6]) each [[9,i*1.5],[8.4,i*1.5+0.8]]], [[8.6,10.6],[0,10.6]]));
        translate([0,0,LUB_FZ-LUB_EH]) cylinder(r=9, h=LUB_EH+1.1, $fn=48);
        translate([0,0,LUB_FZ-LUB_EH-1.9]) intersection() { hex(32, 1.9); cylinder(r=17.6, h=1.9, $fn=48); }
        translate([0,0,LUB_FZ-LUB_EH-14]) rotate_extrude($fn=40) polygon(concat([[0,0],[8.6,0]], [for (i=[0:7]) each [[9,i*1.5+0.2],[8.4,i*1.5+0.9]]], [[9,12.2],[0,12.2]]));
    }
    translate([0,0,-100]) cylinder(r=6.2, h=90, $fn=40);
}
LUB_FH = 84;  LUB_FT = LUB_FZ-LUB_EH-2;                           // filtre : hauteur, plan d'appui
module lub_filtre() translate([LUB_FX,LUB_FY,LUB_FT]) mirror([0,0,1]) difference() {
    rotate_extrude($fn=fn_hi) polygon([[33.8,2.2],[34.4,0.4],[36.6,0],[38,1.2],[38,3.6],[37,4.8],[37,LUB_FH-10],[36,LUB_FH-4.5],[33,LUB_FH-1.4],[28,LUB_FH],[12,LUB_FH],[10,LUB_FH-1.5],[0,LUB_FH-1.5],[0,LUB_FH-3],[33,LUB_FH-5],[35.8,LUB_FH-10],[35.8,3]]);
    for (k=[0:14]) rotate(k*24) translate([39.2,0,LUB_FH-17]) { cylinder(r=3.4, h=20, $fn=24); sphere(3.4, $fn=24); }                         // cannelures pour la cloche
}
module lub_filtre_culot() translate([LUB_FX,LUB_FY,LUB_FT]) mirror([0,0,1]) {
    translate([0,0,1.2]) linear_extrude(height=2.6) difference() { circle(35.7, $fn=fn_hi); circle(9.05, $fn=48); for (k=[0:7]) rotate(k*45) translate([19.5,0]) circle(3.6, $fn=32); }
    translate([0,0,3.7]) difference() { cylinder(r1=13, r2=11.5, h=9, $fn=48); translate([0,0,-1]) cylinder(r=9.05, h=12, $fn=48); }
}
module lub_filtre_joint() translate([LUB_FX,LUB_FY,LUB_FT-1.3]) rotate_extrude($fn=fn_hi) polygon([[27.6,0],[33.4,0],[33.4,2.7],[32.8,3.3],[28.2,3.3],[27.6,2.7]]);

// ============================================================ JAUGE ET TUBE (axe unique, incliné)
LUB_JL = 118;                                                    // hauteur du haut du tube
function lub_js(z) = (z + 40)/LUB_JD[2];                         // abscisse le long de l'axe depuis le fond du logement
module lub_jaxe() lub_o(lub_jp(-40), LUB_JD) children();
assert(-40 - 150*LUB_JD[2] < LUB_MINI, "la jauge trempe sous le niveau mini");
module lub_tube_jauge() {
    H = lub_js(LUB_JL);
    lub_jaxe() rotate_extrude($fn=48) polygon([[4,0.2],[5.5,0.2],[5.5,40],[7,41],[7,43],[5.5,44],[5.5,H-16],[7.6,H-10],[8.8,H-8],[8.8,H],[7.6,H],[7.6,H-7],[6.4,H-9.4],[4,H-15]]);
    y = lub_jp(44)[1];
    difference() { union() { lub_ey(-99.4, -97.02) translate([LUB_JX,44]) hull() { circle(8, $fn=40); translate([0,-3]) square([16,18], center=true); }
            lub_ex(LUB_JX+7, LUB_JX+9) hull() { translate([-98.5,40]) square([3,18], center=true); translate([y,44]) circle(7, $fn=32); }
            lub_o(lub_jp(38), LUB_JD) difference() { cylinder(r=9, h=12, $fn=48); translate([0,0,-1]) cylinder(r=5.45, h=20, $fn=40); } }
        translate([LUB_JX,-120,44]) rotate([-90,0,0]) cylinder(r=3.3, h=40, $fn=20);
        translate([LUB_JX,-119.5,44]) rotate([-90,0,0]) cylinder(r=7.6, h=20, $fn=32);
        lub_o(lub_jp(30), LUB_JD) cylinder(r=5.45, h=30, $fn=40); }
}
module lub_tube_jauge_vis() lub_vis([LUB_JX,-99.42,44], [0,1,0], 3, 9, 10, 5);
module lub_tube_jauge_joint() lub_o(lub_jp(-7), LUB_JD) rotate_extrude($fn=48) translate([7.1,1.3]) circle(1.5, $fn=16);
module lub_jauge_lame() lub_jaxe() {
    translate([0,0,-128]) lub_ez(0, lub_js(LUB_JL)+130) square([5,1.3], center=true);
}
module lub_jauge_poignee() lub_jaxe() {
    H = lub_js(LUB_JL);
    translate([0,0,-152]) rotate([90,0,0]) linear_extrude(height=2.6, center=true) difference() { hull() { translate([-3,3]) square([6,24]); translate([0,2]) circle(2, $fn=20); }   // embout repéré mini / maxi
        for (z=[7,22], s=[-1,1]) translate([s*3.4,z]) circle(1.3, $fn=20); }
    rotate_extrude($fn=48) polygon([[0,H-6],[7.2,H-6],[7.5,H-5],[7.5,H],[10,H],[10.4,H+0.6],[10.4,H+5],[9,H+7],[5,H+9],[4,H+13],[0,H+13]]);
    translate([0,0,H+27]) rotate([90,0,0]) rotate_extrude($fn=64) translate([14.5,0]) scale([0.9,1]) circle(3, $fn=24);      // anneau de tirage
}

// ============================================================ SÉPARATEUR D'HUILE (décanteur à chicanes, plastique soudé)
module lub_renif2d(d) translate([LUB_RX,149]) offset(delta=-d) lub_doux(4, 9, $fn=24) { square([48,72], center=true); translate([-8,-6]) square([60,40], center=true); }
module lub_reniflard() difference() {
    union() {
        lub_eyd(70.02, 74, 0.8) lub_doux(4, 2, $fn=24) { for (q=lub_vis_renif()) translate(q) circle(8, $fn=24); translate([LUB_RX,149]) square([60,60], center=true); }
        lub_eyd(73, 96, 2) lub_renif2d(2.5);
        lub_eyd(83, 87, 0.6) lub_renif2d(-1);                                                           // cordon de soudure
        for (z=[124:9:178]) lub_eyd(94, 98, 0.7) translate([LUB_RX-(z < 165 ? 5 : 0),z]) rrect(z < 165 && z > 124 ? 42 : 34, 2.6, 1.2, $fn=8);
        translate([LUB_RX+10,88,178]) cylinder(r=9, h=8, $fn=32);
        lub_tube(concat([[LUB_RX+10,88,180]], lub_bez([LUB_RX+10,88,188],[LUB_RX+10,88,203],[LUB_RX+14,90,206],[LUB_RX+28,97,206], 9), [[LUB_RX+44,105,206]]), 7.5, 0, 32);
        for (t=[0,9]) lub_o([LUB_RX+44,105,206] - t*lub_u([16,8,0]), -[16,8,0]) cylinder(r1=7.4, r2=8.7, h=4, $fn=24);
        translate([LUB_RX-12,84,104]) cylinder(r=6, h=14, $fn=24);
    }
    lub_o([LUB_RX+44.1,105.05,206], -[16,8,0]) cylinder(r=5.6, h=16, $fn=32);
    translate([LUB_RX-12,84,103]) cylinder(r=4.2, h=10, $fn=32);
    for (q=lub_vis_renif()) lub_ey(60, 120) translate(q) circle(3.3, $fn=20);
    for (q=lub_vis_renif()) lub_ey(74, 120) translate(q) circle(7.6, $fn=32);
}
module lub_reniflard_vis() for (q=lub_vis_renif()) lub_vis([q[0],74.02,q[1]], [0,-1,0], 3, 13, 10, 5);
