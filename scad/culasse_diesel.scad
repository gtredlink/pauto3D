// Thème CULASSE DIESEL — 4 cylindres, injection directe à rampe commune, 16 soupapes parallèles et verticales, face de chambre plate.
// Injecteur vertical au centre du cylindre, bougie de préchauffage inclinée côté admission, linguets à rouleau et butées hydrauliques.
// Repère : X = axe moteur (distribution vers -X, cylindre 1 côté -X), Z vers le haut, admission +Y, échappement -Y.
// Origine : plan de joint de culasse, au milieu du moteur. Entraxe et alésage communs avec culasse.scad.
include <common.scad>

PITCH = 85;  BORE_R = 39;  X0 = -203;  X1 = 186;
VX = 18;  VY = 18;                   // soupapes : demi-écarts en X et en Y
CY = 36;  CZ = 131.5;                // axes d'arbres à cames
HY = 54;  HZ = 106;                  // rotule de butée hydraulique (pivot du linguet)
TIP = 103;                           // bout de queue, soupape fermée
FL = 64;                             // fond du bac à huile = appui des ressorts et des vis de culasse
HT = 100;                            // dessus de culasse, sous le cadre de paliers
HW = 78;                             // demi-largeur
BY = 46;                             // vis de culasse : sous les arbres, à déposer après eux
PZ = 31;                             // centre des conduits aux faces
V0 = 0.9;                            // retrait des soupapes sous la face plate
JR = 12.5; SR = 11; CB = 16.5;       // tourillons, fût, demi-entraxe des vis de chapeaux
RB = 15; RN = 8; CD = 11.5; RR = 8.5;   // came : base, nez, excentration ; rayon du rouleau
GA = 48;                             // inclinaison de la bougie de préchauffage
CC = CZ + 1.6;                       // dessous du couvre-culasse
JE = 1.5;                            // épaisseur du joint de culasse

function px(i) = -1.5*PITCH + PITCH*i;
function mx(k) = -2*PITCH + PITCH*k;
function bolt_xy() = [for (k=[0:4], y=[-BY, BY]) [mx(k), y]];
function hr(s) = s > 0 ? 13 : 12;
PHASE = [0, 180, 540, 360];          // cylindre 1 en fin de compression, ordre 1-3-4-2
function delta(i, s) = (PHASE[i] - (s > 0 ? 476 : 244))/2;      // angle bec de came / rouleau
function dray(t) = let(a=acos((RB-RN)/CD), q=abs(t), n=RN+RR, tn=atan2(n*sin(a), CD+n*cos(a)))
    q >= a ? RB+RR : q >= tn ? (RB+RR)/cos(a-q) : CD*cos(q) + sqrt(n*n - pow(CD*sin(q),2));
function creux(i, s) = dray(delta(i, s)) - RB - RR;             // descente du rouleau
function phi(i, s) = asin(creux(i, s)/(HY-CY));
function lift(i, s) = (HY-VY)*sin(phi(i, s));
echo(levees=[for (i=[0:3], s=[1,-1]) lift(i,s)]);

module cyls() for (i=[0:3]) translate([px(i),0,0]) children();
module to_yz() multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();
module xcyl(x0, x1, r, fn=fn_mid) translate([x0,0,0]) rotate([0,90,0]) cylinder(r=r, h=x1-x0, $fn=fn);
// g = 1 : soupape d'admission avant du cylindre 1 (montrée à part) ; 0 : les quinze autres
module groupe(g, mobile=true) for (i=[0:3], s=[1,-1], d=[-1,1]) if ((i==0 && s==1 && d==-1) == (g==1))
    let($s=s, $i=i) translate([px(i)+d*VX, s*VY, mobile ? -lift(i,s) : 0]) children();
module toutes() for (i=[0:3], s=[-1,1], d=[-1,1]) let($s=s, $i=i) translate([px(i)+d*VX, s*VY, 0]) children();
module rev(P, fn=32) rotate_extrude($fn=fn) polygon(P);

function u_(v) = v/norm(v);
function bez(a, b, c, d, n=14) = [for (i=[0:n]) let(t=i/n) pow(1-t,3)*a + 3*pow(1-t,2)*t*b + 3*(1-t)*t*t*c + pow(t,3)*d];
module balaye(P, A, B, R=[0,1,-1], m=28, e=1) {
    n = len(P);
    pts = [for (i=[0:n-1]) let(T=u_(P[min(i+1,n-1)]-P[max(i-1,0)]), V=u_(R-(R*T)*T), U=cross(T,V), t=i/(n-1), a=A[0]+(A[1]-A[0])*t, b=B[0]+(B[1]-B[0])*t)
        for (j=[0:m-1]) let(g=360*j/m, c=cos(g), k=sin(g)) P[i] + a*sign(c)*pow(abs(c),e)*U + b*sign(k)*pow(abs(k),e)*V];
    polyhedron(points=pts, convexity=8, faces=concat(
        [for (i=[0:n-2], j=[0:m-1]) let(k=(j+1)%m) each [[i*m+j, i*m+k, (i+1)*m+j], [i*m+k, (i+1)*m+k, (i+1)*m+j]]],
        [[for (j=[m-1:-1:0]) j]], [[for (j=[0:m-1]) (n-1)*m+j]]));
}
module vis(r, l, rf, hh, torx=false) {                          // portée à z = 0, tige vers -z
    translate([0,0,-l]) cylinder(r=r, h=l+eps, $fn=14);
    cylinder(r=rf, h=1.6, $fn=20);
    difference() { cylinder(r=rf*0.8, h=hh, $fn=torx ? 18 : 6);
        if (torx) translate([0,0,hh-4]) for (a=[0,60]) rotate(a) cylinder(r=rf*0.5, h=5, $fn=3); }
}

// ============================================================ CULASSE NUE
module plan2d(e=0) translate([(X0+X1)/2,0]) rrect(X1-X0-2*e, 2*HW-2*e, max(1, 11-e));
module bac2d() translate([(X0+X1)/2,0]) rrect(X1-X0-13, 2*HW-12, 8);
module conduit(i, s, d) let(x=px(i)+d*VX, x1=px(i)+d*(s>0 ? 20 : 14), r=hr(s)-2.4)
    balaye(concat([[x, s*VY, V0+4], [x, s*VY, 11]], bez([x, s*VY, 14], [x, s*VY, 29], [x1, s*42, PZ], [x1, s*(HW+3), PZ], 12)), [r, s>0 ? 11 : 12.5], [r, 10.5], R=[0,s,-1], m=20);
STUDS_EX = [for (i=[0:3], d=[-1,1]) [px(i)+d*34, PZ+d*11]];
VIS_AD = [for (k=[0:4]) [mx(k)*0.985, PZ+(k%2==0 ? 9 : -9)]];
module bougie_axe(i) translate([px(i), 9, -3]) rotate([-GA,0,0]) children();      // z le long de la bougie, 0 au bout du crayon
module culasse_nue() difference() {
    union() {
        difference() {
            union() {
                to_yz() translate([0,0,X0]) linear_extrude(height=X1-X0) polygon([[-72,0],[72,0],[72,9],[HW,15],[HW,HT],[-HW,HT],[-HW,15],[-72,9]]);
                for (k=[0:4], s=[-1,1]) translate([mx(k)-3, s*HW-2, 50]) cube([6, 4, HT-50]);
                translate([X1-1, 40, 40]) rotate([0,90,0]) rcyl(23, 9, 2);            // sortie d'eau
            }
            translate([0,0,FL]) linear_extrude(height=60) bac2d();
        }
        for (i=[0:3], s=[-1,1], d=[-1,1]) translate([px(i)+d*VX, s*HY, FL-1]) cylinder(r=8.4, h=30, $fn=32);   // fûts de butées hydrauliques
        for (i=[0:3], s=[-1,1]) translate([px(i)-VX, s*HY-3+s*10, FL-1]) cube([2*VX, 6, 22]);
        cyls() { cylinder(r=14.2, h=FL+2.4, $fn=40); translate([27,0,FL-1]) cylinder(r=6.6, h=151-FL, $fn=28); }  // portée de puits, colonne de bride
        for (i=[0:3]) bougie_axe(i) translate([0,0,78]) cylinder(r=8, h=13, $fn=28);
    }
    toutes() {
        translate([0,0,30]) cylinder(r=5.53, h=60, $fn=24);
        translate([0,0,V0+0.3]) cylinder(r=hr($s)+2.03, h=6.5, $fn=48);
        translate([0,0,-1]) cylinder(r=hr($s)+1.2, h=V0+1.4, $fn=48);                 // face plate, soupapes à peine en retrait
    }
    for (i=[0:3], s=[-1,1], d=[-1,1]) { conduit(i, s, d); translate([px(i)+d*VX, s*HY, 66]) cylinder(r=6.03, h=60, $fn=28); }
    cyls() {
        translate([0,0,-1]) cylinder(r=3.8, h=30, $fn=28);  translate([0,0,14]) cylinder(r=10.2, h=90, $fn=36);   // siège de la rondelle, puits
        translate([0,0,FL-3]) cylinder(r=11.85, h=20, $fn=40);
        translate([27,0,100]) cylinder(r=4.03, h=60, $fn=18);
    }
    for (i=[0:3]) bougie_axe(i) { translate([0,0,-9]) cylinder(r=2.9, h=36, $fn=20); translate([0,0,24]) cylinder(r=4.45, h=80, $fn=24); translate([0,0,64]) cylinder(r=5.05, h=40, $fn=28); translate([0,0,90.5]) cylinder(r=14, h=30, $fn=28); }
    for (i=[0:3], dx=[-15,15], s=[-1,1]) translate([px(i)+dx, s*52, -1]) cylinder(r=4, h=9, $fn=20);     // passages d'eau
    for (b=bolt_xy()) translate([b[0], b[1], -1]) cylinder(r=6.2, h=100, $fn=24);
    for (k=[1:4], s=[-1,1]) translate([mx(k), s*63, -1]) cylinder(r=4.5, h=100, $fn=20);                 // retours d'huile
    for (p=STUDS_EX) translate([p[0], -HW+15, p[1]]) rotate([90,0,0]) cylinder(r=4.03, h=20, $fn=16);
    for (p=VIS_AD) translate([p[0], HW-15, p[1]]) rotate([-90,0,0]) cylinder(r=3.53, h=20, $fn=16);
    translate([X1-7, 40, 40]) rotate([0,90,0]) cylinder(r=14, h=30, $fn=36);
    translate([X0-1,0,40]) rotate([0,90,0]) cylinder(r=16, h=4, $fn=48);
    for (y=[-60,60], z=[16,84]) translate([X0-1, y, z]) rotate([0,90,0]) cylinder(r=3.2, h=10, $fn=16);
}

// ============================================================ CADRE DE PALIERS, CHAPEAUX, ARBRES
EARS = [for (x=[-170,-85,0,85,170], s=[-1,1]) [x, s*(HW+3)]];
module sur_arbre(s) translate([0, s*CY, CZ]) children();
PAL = concat([for (i=[0:3]) px(i)], [-186]);
module cadre2d() { plan2d(); for (p=EARS) translate(p) circle(7, $fn=28); }
module cadre() difference() {
    union() {
        difference() { translate([0,0,HT+0.05]) linear_extrude(height=CZ-HT-0.05) plan2d(); translate([0,0,HT-1]) linear_extrude(height=60) bac2d(); }
        for (p=EARS) translate([p[0], p[1], CZ-20]) { cylinder(r1=4, r2=7, h=10+eps, $fn=28); translate([0,0,10]) cylinder(r=7, h=10, $fn=28); }
        for (s=[-1,1], x=PAL) translate([x-8, s>0 ? 15 : -73, CZ-22]) cube([16, 58, 22]);
        for (i=[0:3]) translate([px(i)-8, -73, CZ-22]) difference() { cube([16, 146, 9]); translate([8,73,-1]) cylinder(r=14.5, h=20, $fn=36); }
    }
    for (s=[-1,1]) sur_arbre(s) { xcyl(X0-5, 172, JR+0.04); xcyl(X0-1, X0+8, 14, 48); for (x=PAL, d=[-1,1]) translate([x, d*CB, -18]) cylinder(r=3.04, h=30, $fn=16); }
    for (p=EARS) translate([p[0], p[1], CZ-15]) cylinder(r=3.04, h=20, $fn=16);
}
module chapeaux() for (s=[-1,1], x=PAL) sur_arbre(s) translate([x,0,0.03]) difference() {
    to_yz() translate([0,0,-8]) linear_extrude(height=16) difference() {
        union() { circle(JR+5.5, $fn=40); translate([-20.8,0]) square([41.6,8.5]); }
        circle(JR+0.04, $fn=40); translate([-40,-40]) square([80,40]); }
    for (d=[-1,1]) translate([0, d*CB, -1]) { cylinder(r=3.2, h=30, $fn=16); translate([0,0,9.5]) cylinder(r=5.3, h=20, $fn=24); }
}
module vis_chapeaux() for (s=[-1,1], x=PAL, d=[-1,1]) sur_arbre(s) translate([x, d*CB, 8.6]) vis(3, 24, 5, 6);
module came2d() hull() { circle(RB, $fn=44); translate([0, CD]) circle(RN, $fn=28); }
module arbre_cames(s) sur_arbre(s) difference() {
    union() for (i=[0:3]) { xcyl(px(i)-9, px(i)+9, JR, 40);
        for (d=[-1,1]) translate([px(i)+d*VX-5.5, 0, 0]) rotate([180 + delta(i,s), 0, 0]) to_yz() { translate([0,0,0.8]) linear_extrude(height=9.4) came2d(); linear_extrude(height=11) offset(delta=-0.8) came2d(); } }
    xcyl(-220, 180, SR+0.03, 40);
}
module arbre_fut(s) sur_arbre(s) difference() {
    union() { xcyl(-212, 168, SR, 40); xcyl(-195, -177, JR, 56); xcyl(-199, -195, 11.9, 48); xcyl(160, 170, 14.5, 56);
        translate([-85-7,0,0]) rotate([0,90,0]) hex(24, 14); }
    xcyl(-213, -185, 5.1, 24);
    translate([166, -20, 2]) cube([6, 40, 4]);
}

// ============================================================ LINGUETS À ROULEAU ET BUTÉES HYDRAULIQUES
module lev(g) for (i=[0:3], s=[1,-1], d=[-1,1]) if ((i==0 && s==1 && d==-1) == (g==1))
    let($f=phi(i,s)) translate([px(i)+d*VX, 0, 0]) scale([1, s, 1]) children();
module bascule() translate([0, HY, HZ]) rotate([$f,0,0]) translate([0, -HY, -HZ]) children();
module linguets(g) lev(g) bascule() difference() {
    union() {
        for (x=[-6.2, 4.8]) translate([x,0,0]) rotate([90,0,90]) linear_extrude(height=1.4) hull() { translate([VY+1,105.7]) circle(2.6, $fn=g==0?10:20); translate([CY,108]) circle(4.6, $fn=g==0?12:24); translate([HY,108]) circle(4.4, $fn=g==0?12:24); }
        translate([-6, VY-3.4, TIP+0.06]) cube([12, 7.4, 3]);
        translate([0,HY,HZ]) intersection() { sphere(7.2, $fn=g==0?14:32); translate([-10,-10,0.4]) cube([20,20,20]); }
    }
    translate([0,HY,HZ]) sphere(4.9, $fn=g==0?14:32);
}
module rouleaux(g) lev(g) bascule() translate([0, CY, CZ-RB-RR-0.05]) { difference() { xcyl(-4.3, 4.3, RR, g==0?28:48); xcyl(-5, 5, 3.6, g==0?12:24); } xcyl(-6.6, 6.6, 3.45, g==0?12:24); }
module butees(g) lev(g) translate([0, HY, 0]) { rev([[0,66.02],[5.4,66.02],[6,66.6],[6,80],[5.4,80.5],[5.4,82.5],[6,83],[6,97],[5.5,97.6],[0,97.6]], g==0?16:32);
    translate([0,0,97.5]) cylinder(r=3.4, h=6.2, $fn=g==0?12:24); translate([0,0,HZ]) sphere(4.8, $fn=g==0?14:32); }

// ============================================================ SOUPAPES ET LEUR GROUPE (cotes le long de la queue, soupape fermée)
module coupelles(g) groupe(g) rev([[4.45,93],[7.4,93],[8.7,96.5],[12,96.5],[12,98.6],[8.6,99.4],[7.6,100.6],[5.75,100.6]], g==0?20:36);
module clavettes(g) groupe(g) difference() {
    rev([[3.03,93.2],[4.4,93.2],[5.72,101.2],[3.03,101.2],[3.03,99.4],[2.63,99.1],[2.63,98.7],[3.03,98.4],[3.03,96.4],[2.63,96.1],[2.63,95.7],[3.03,95.4]], g==0?16:28);
    cube([0.8,20,300], center=true);
}
module ressorts(g) groupe(g, false) translate([0,0,65.45]) ressort(10.4, 1.65, 6, 96.45-65.45-lift($i,$s), g==0?11:22, g==0?4:8);
module joints_queue(g) groupe(g, false) rev([[5.54,67],[7,67],[7,75.5],[5.6,78],[5.2,82],[3.6,82],[3.02,80.5],[3.6,79],[3.6,76.3],[5.54,76.3]], g==0?16:28);
module sieges_ressort(g) groupe(g, false) rev([[6.2,64.02],[12.4,64.02],[12.4,65.4],[8.6,65.4],[8.2,66.4],[7.2,66.4],[7.2,65.4],[6.2,65.4]], g==0?20:36);
module guides(g) groupe(g, false) rev([[3.04,36],[4.6,36],[5.5,39],[5.5,75],[5,76],[3.04,76]], g==0?16:28);
module sieges(g) groupe(g, false) let(h=hr($s)) translate([0,0,V0]) rev([[h+1.13,0.32],[h+2,0.32],[h+2,6.3],[h+1.5,6.78],[h-2.4,6.78],[h-2.17,3.6]], g==0?24:48);
module soupapes(g) groupe(g) let(h=hr($s)) translate([0,0,V0]) rev(concat(
    [[0,0],[h-0.3,0],[h,0.3],[h,1.4],[h-2.4,3.8]], [for (a=[10:(g==0?40:16):90]) [3+(h-6.2)*(1-sin(a)), 4.2+13*(1-cos(a))]],
    [for (p=[[3,7.6],[2.6,7.3],[2.6,6.9],[3,6.6],[3,4.6],[2.6,4.3],[2.6,3.9],[3,3.6],[3,0.6],[2.4,0],[0,0]]) [p[0], TIP-V0-p[1]]]), g==0?18:48);

// ============================================================ INJECTEURS, BRIDES, RONDELLES, PUITS
module injecteurs() cyls() {
    rev([[0,16.1],[6.9,16.1],[7.8,17],[7.8,30],[8.6,31.5],[8.6,48],[9.2,49],[9.2,96],[8.3,97],[8.3,100],[9.2,101],[9.2,150.6],[12.2,150.6],[12.2,157],[11,157.4],[11,186],[0,186]], 36);
    translate([0,8,176]) rotate([-90,0,0]) { cylinder(r=8, h=10, $fn=32); translate([0,0,9.9]) rev([[0,0],[6,0],[7,1],[7,3],[6.2,3.6],[7,4.2],[7,6],[6.2,6.6],[7,7.2],[7,9],[6.2,9.6],[7,10.2],[7,12.5],[6,13.5],[0,13.5]], 28); }
}
module injecteurs_nez() cyls() { rev([[0,-2],[1,-1.85],[1.75,-1.1],[2.1,0.2],[2.6,1.2],[3.5,3.2],[3.5,16.2],[0,16.2]], 24); translate([0,0,36]) hex(16.6, 8); translate([0,0,186]) hex(22, 6); }
module injecteurs_tete() cyls() { translate([0,0,192]) rev([[0,0],[11.6,0],[11.6,13],[10,16],[5.4,17.5],[5.4,20],[3.2,20.5],[3.2,25],[4,25.8],[3,28],[0,28]], 32);
    translate([-15,0,200]) rbox([18,13,10], 2); translate([-24.4,0,200]) difference() { rbox([10,16,12], 2); translate([-4,0,0]) cube([8,12,8], center=true); } }
module rondelles() cyls() translate([0,0,14.03]) rev([[3.85,0.2],[4.05,0],[7.8,0],[8,0.2],[8,1.8],[7.8,2],[4.05,2],[3.85,1.8]], 40);
module brides() cyls() translate([0,0,157.45]) difference() {
    union() { linear_extrude(height=9) difference() { hull() { circle(16.5, $fn=40); translate([27,0]) circle(8.5, $fn=28); } } }
    translate([0,0,-1]) linear_extrude(height=20) { circle(11.2, $fn=40); translate([-20,0]) square([40-20,18], center=true); translate([27,0]) circle(4.4, $fn=20); }
    translate([-20,0,4]) cube([22,40,20], center=true);
}
module brides_vis() cyls() translate([27,0,166.5]) vis(4, 54, 8, 9);
module puits() cyls() translate([0,0,FL-2.95]) difference() { union() { cylinder(r=11.8, h=85, $fn=44); translate([0,0,5.5]) cylinder(r=12.6, h=2, $fn=44); } translate([0,0,-1]) cylinder(r=10.4, h=100, $fn=36); }
module joints_puits() cyls() for (z=[FL+5.9+1.6, 143.4]) translate([0,0,z]) rotate_extrude($fn=30) translate([13.05,0]) circle(1.2, $fn=6);

// ============================================================ BOUGIES DE PRÉCHAUFFAGE (M10, longues)
module bougies_corps() for (i=[0:3]) bougie_axe(i) {
    rev(concat([[0,24],[3.4,24],[4.3,27],[4.3,63],[4.5,64.5]], [for (z=[65:2.2:84]) each [[4.5,z],[5,z+0.7],[5,z+1.2],[4.5,z+1.9]]], [[4.4,88],[4.4,92],[0,92]]), 20);
    translate([0,0,91.9]) intersection() { hex(10, 9); cylinder(r=5.6, h=9, $fn=28); }
}
module bougies_crayon() for (i=[0:3]) bougie_axe(i) { rev([[0,0],[1.4,0.3],[2.3,1.4],[2.5,3],[2.5,23],[3.4,24.1],[0,24.1]], 28); translate([0,0,100.8]) rev([[0,0],[3.2,0],[3.2,2],[2,2],[2,6],[3.6,6.6],[3.6,10],[2.4,11.5],[0,11.5]], 24); }

// ============================================================ VIS ET JOINT DE CULASSE
module vis_culasse() for (b=bolt_xy()) translate([b[0], b[1], FL]) {
    difference() { translate([0,0,0.03]) cylinder(r=10, h=2.5, $fn=32); translate([0,0,-1]) cylinder(r=6.1, h=5, $fn=24); }
    translate([0,0,2.55]) { vis(5.4, 70, 9.4, 10, true);
        translate([0,0,-112]) rev(concat([[0,0],[4.6,0]], [for (z=[1:6:40]) each [[6,z],[6,z+2.2],[5.3,z+4.1]]], [[5.4,46],[0,46]]), 14); }
}
module joint2d() difference() {
    union() { translate([(X0+X1)/2,0]) rrect(X1-X0-2, 142, 9); translate([-120, 74]) rrect(64, 16, 5); }        // languette des repères, dépasse du bloc
    cyls() circle(BORE_R+0.8, $fn=fn_mid);
    for (b=bolt_xy()) translate(b) circle(6.4, $fn=24);
    for (i=[0:3], dx=[-15,15], s=[-1,1]) translate([px(i)+dx, s*52]) circle(3.4, $fn=20);
    for (k=[1:4], s=[-1,1]) translate([mx(k), s*63]) circle(4.6, $fn=20);
    for (x=[-192,178]) translate([x, 30]) circle(4, $fn=20);
    for (k=[0:1]) translate([-138+k*13, 77]) circle(2.6, $fn=20);                                                // deux trous de repère d'épaisseur
}
module nervures2d(l) intersection() { joint2d(); union() {
    difference() { cyls() circle(BORE_R+2.4+l, $fn=fn_mid); cyls() circle(BORE_R+2.4, $fn=fn_mid); }
    for (b=bolt_xy()) translate(b) difference() { circle(9+l*0.6, $fn=28); circle(9, $fn=28); }
    difference() { translate([(X0+X1)/2,0]) rrect(X1-X0-8, 136, 7); translate([(X0+X1)/2,0]) rrect(X1-X0-8-2*l, 136-2*l, 6); } } }
module joint_tole(n) translate([0,0,-0.5*(n+1)]) {
    if (n == 1) linear_extrude(height=0.48) joint2d();
    else { translate([0,0,n==0 ? 0 : 0.12]) linear_extrude(height=0.36) joint2d(); linear_extrude(height=0.48) nervures2d(2.2); }
}

// ============================================================ COUVRE-CULASSE PLASTIQUE ET DÉCANTEUR
module profil_cc(e=0) offset(r=-3) offset(delta=3) offset(r=3) offset(delta=-3) offset(delta=-e) polygon([[-HW,-10],[HW,-10],[HW,11],[62,25],[20,25],[16,17],[-16,17],[-20,25],[-62,25],[-HW,11]]);
module coque(e) intersection() { to_yz() translate([0,0,X0+e]) linear_extrude(height=X1-X0-2*e) profil_cc(e); translate([0,0,-20]) linear_extrude(height=90) plan2d(e); }
module couvre_culasse() difference() {
    union() {
        translate([0,0,CC]) coque(0);
        translate([0,0,CC]) linear_extrude(height=6) cadre2d();
        for (p=EARS) translate([p[0], p[1], CC]) cylinder(r=6.8, h=12, $fn=28);
        for (x=[-150:37.5:150]) translate([x-1.5, 24, CC+24]) cube([3, 36, 3.2]);                                 // nervures
        translate([-160, 41, CC+20]) cylinder(r=20, h=12, $fn=40);                                                // goulotte
    }
    difference() { translate([0,0,CC]) coque(3); cyls() { translate([0,0,8]) cylinder(r=15.1, h=60, $fn=36); translate([0,0,CC-3]) cylinder(r=15.1, h=40, $fn=36); translate([27,0,CC+8]) cylinder(r=9.5, h=40, $fn=28); } }
    translate([0,0,CC-20]) linear_extrude(height=20) square([500,300], center=true);
    cyls() { translate([0,0,CC-10]) cylinder(r=11.9, h=80, $fn=40); translate([0,0,CC-10]) cylinder(r=14.3, h=22, $fn=40); translate([27,0,CC-10]) cylinder(r=6.8, h=80, $fn=28); }
    translate([-160, 41, CC]) cylinder(r=15.5, h=60, $fn=36);
    for (p=EARS) translate([p[0], p[1], CC-1]) cylinder(r=3.4, h=30, $fn=16);
    for (s=[-1,1]) sur_arbre(s) xcyl(X0-1, X0+8, 14, 48);
}
module decanteur() {
    difference() { translate([20, -41, CC+37]) rbox_v([250, 40, 23.6], 8); for (x=[-90:22:130]) translate([x, -62, CC+30]) cube([3, 2.2, 20]); }
    translate([20, -41, CC+48.6]) linear_extrude(height=3) offset(delta=-5) rrect(250, 40, 8);
    for (x=[-70:35:110]) translate([x, -41, CC+51]) rcyl(8, 5, 1.5, 28);                                         // cyclones
    translate([140, -41, CC+38]) rotate([0,90,0]) difference() { union() { cylinder(r=9, h=30, $fn=32); translate([0,0,24]) cylinder(r1=10.4, r2=9.2, h=5, $fn=32); } translate([0,0,8]) cylinder(r=6.5, h=40, $fn=24); }
}
module vis_couvre() for (p=EARS) translate([p[0], p[1], CC+12.03]) vis(3, 25, 6, 6);
module joint_couvre() translate([0,0,CZ+0.04]) difference() {
    linear_extrude(height=1.52) difference() { offset(delta=-1) cadre2d(); offset(delta=1.2) bac2d(); for (p=EARS) translate(p) circle(3.5, $fn=20); }
    for (s=[-1,1]) translate([0,s*CY,0]) xcyl(X0-1, X0+8, 14, 48);
}
module joints_arbres() for (s=[-1,1]) sur_arbre(s) difference() { xcyl(X0+0.6, X0+6.4, 13.9, 48); xcyl(X0, X0+8, 12.1, 48); }
module bouchon() translate([-160, 41, CC+32.05]) { translate([0,0,-9]) cylinder(r=15.2, h=9.1, $fn=36);
    difference() { union() { rcyl(23, 8, 2, 48); translate([0,0,7]) hull() for (s=[-1,1]) translate([s*15,0,0]) rcyl(4.5, 8, 2, 20); } for (a=[0:20:359]) rotate(a) translate([24,0,-1]) cylinder(r=2, h=12, $fn=10); } }

// ============================================================ COLLECTEUR D'ADMISSION À VOLETS
module paire2d(r) for (d=[-1,1]) translate([d*20, PZ]) circle(r, $fn=36);
module adm_canal(i, e) balaye([for (t=[0:0.1:1]) [px(i)*(1-0.05*t), HW+2.5+9+t*70-e, PZ-(t*t*(3-2*t))*58]], [34-e, 32-e], [14.5-e, 20-e], R=[0,0,-1], m=28, e=0.6);
module collecteur_admission() difference() {
    union() {
        translate([0,HW+18.05,0]) rotate([90,0,0]) linear_extrude(height=18) offset(r=-4) offset(delta=4) {
            for (i=[0:3]) translate([px(i),PZ]) rrect(74, 30, 8); translate([0,PZ]) square([330,12], center=true); for (p=VIS_AD) translate(p) circle(8.4, $fn=20); }
        for (i=[0:3]) adm_canal(i, 0);
        translate([-168, HW+90, PZ-58]) rotate([90,0,90]) linear_extrude(height=336) rrect(58, 56, 18);
        translate([166, HW+90, PZ-58]) { xcyl(0, 14, 25, 48); translate([10,0,0]) rotate([90,0,90]) linear_extrude(height=8) rrect(62, 62, 10); }
    }
    for (i=[0:3]) { translate([px(i),0,0]) translate([0,HW+20,0]) rotate([90,0,0]) linear_extrude(height=30) paire2d(11);
        translate([px(i),0,0]) translate([0,HW+2.45,0]) rotate([90,0,0]) linear_extrude(height=5) paire2d(14.2); difference() { adm_canal(i, 3); translate([-300,0,-50]) cube([600, HW+17, 200]); } }
    translate([-164, HW+90, PZ-58]) rotate([90,0,90]) linear_extrude(height=328) rrect(50, 48, 14);
    translate([160, HW+90, PZ-58]) xcyl(0, 40, 20, 48);
    translate([0, HW+11, PZ]) xcyl(-220, 160, 2.6, 16);
    for (p=VIS_AD) translate([p[0], HW-1, p[1]]) rotate([-90,0,0]) { cylinder(r=3.7, h=30, $fn=16); translate([0,0,19]) cylinder(r=8.4, h=40, $fn=24); }
}
module volets() translate([0, HW+11, PZ]) { xcyl(-210, 152, 2.4, 16);
    for (i=[0:3]) translate([px(i)-20, 0, 0]) rotate([-68,0,0]) { rotate([90,0,0]) translate([0,0,-0.9]) cylinder(r=10.4, h=1.8, $fn=36); xcyl(-9, 9, 3.4, 16); }
    translate([-210,0,0]) { xcyl(-5, 0, 7, 24); translate([-4,0,0]) rotate([-30,0,0]) translate([0,-3.5,0]) cube([4, 7, 24]); } }
module volets_moteur() translate([-212, HW+40, PZ+26]) { rotate([0,90,0]) rcyl(19, 30, 3, 40); translate([-4,0,0]) xcyl(0, 5, 6, 24); translate([24,0,14]) rbox([14,16,16], 2); translate([-4,-32,-6]) rotate([-6,0,0]) translate([0,0,0]) cube([3, 34, 6]); }
module joint_admission() for (i=[0:3], d=[-1,1]) translate([px(i)+d*20, HW+0.04, PZ]) rotate([-90,0,0]) rev([[11.4,0],[14,0],[14,2.4],[11.4,2.4]], 32);
module vis_admission() for (p=VIS_AD) translate([p[0], HW+18.1, p[1]]) rotate([-90,0,0]) vis(3.5, 30, 7.2, 7);

// ============================================================ COLLECTEUR D'ÉCHAPPEMENT (fonte, bride de turbocompresseur)
EY = -HW - 1.5;
module bride2d() difference() { hull() { translate([0,0]) rrect(56, 27, 12); for (d=[-1,1]) translate([d*34, d*11]) circle(8.4, $fn=24); } for (d=[-1,1]) translate([d*34, d*11]) circle(4.3, $fn=18); }
module face_ech(i, y) translate([px(i), y, PZ]) rotate([90,0,0]) children();
module ech_col(i, e) balaye(bez([px(i), EY-4+e, PZ], [px(i), EY-34, PZ], [px(i)*0.94, EY-52, PZ+24], [px(i)*0.86, EY-54, PZ+42], 10), [25.5-e, 20-e], [12.5-e, 17-e], R=[0,0,-1], m=24, e=0.8);
module collecteur_echappement() difference() {
    union() {
        for (i=[0:3]) { face_ech(i, EY-0.02) linear_extrude(height=10) bride2d(); ech_col(i, 0); }
        translate([0, EY-54, PZ+45]) { xcyl(-118, 118, 21, 40); for (s=[-1,1]) translate([s*118,0,0]) sphere(21, $fn=40); }
        translate([0, EY-54, PZ+45]) { translate([0,0,8]) linear_extrude(height=34) rrect(56, 44, 12); translate([0,0,36]) linear_extrude(height=10) hull() for (x=[-34,34], y=[-20,20]) translate([x,y]) circle(9, $fn=24); }
    }
    for (i=[0:3]) { ech_col(i, 4); face_ech(i, EY+1) linear_extrude(height=8) rrect(44, 20, 9); for (d=[-1,1]) translate([px(i)+d*34, EY-10, PZ+d*11]) rotate([90,0,0]) cylinder(r=8.6, h=30, $fn=24); }
    translate([0, EY-54, PZ+45]) { xcyl(-120, 120, 16.5, 36); translate([0,0,0]) linear_extrude(height=60) rrect(42, 30, 9); for (x=[-34,34], y=[-20,20]) translate([x,y,30]) cylinder(r=4.2, h=30, $fn=18); }
}
module joint_echappement() for (i=[0:3]) face_ech(i, -HW-0.03) linear_extrude(height=1.44) difference() { bride2d(); rrect(48, 22, 10); }
module goujons_echappement() for (p=STUDS_EX) translate([p[0], -HW+14, p[1]]) rotate([90,0,0]) cylinder(r=4, h=36, $fn=18);
module ecrous_echappement() for (p=STUDS_EX) translate([p[0], EY-10.05, p[1]]) rotate([90,0,0]) difference() { union() { cylinder(r=8, h=1.8, $fn=24); hex(12, 8); } translate([0,0,-1]) cylinder(r=4.03, h=20, $fn=18); }

// ============================================================ CONTEXTE : HAUT DU BLOC ET PISTONS (chambre creusée dans la tête)
module ctx_bloc() translate([0,0,-JE]) mirror([0,0,1]) linear_extrude(height=152) difference() {
    translate([(X0+X1)/2,0]) rrect(X1-X0, 140, 9); cyls() circle(BORE_R, $fn=fn_mid);
    for (b=bolt_xy()) translate(b) circle(6.05, $fn=20); for (i=[0:3], dx=[-15,15], s=[-1,1]) translate([px(i)+dx, s*52]) circle(4, $fn=16);
}
PIST = [[0,-7],[2,-7.2],[11,-13],[15,-15.5],[19,-15.5],[22.5,-13],[23.6,-9],[22.6,-4],[21.6,-1],[22,0],[38.4,0],[38.6,-0.4],[38.6,-9],[35.6,-9],[35.6,-12],[38.6,-12],[38.6,-17],[35.4,-17],[35.4,-19],[38.6,-19],[38.6,-24],[35.4,-24],[35.4,-27],[38.7,-27],[38.7,-60],[34,-60],[34,-32],[0,-24]];
module pistons() for (i=[0:3]) translate([px(i), 0, -JE + 0.6 - (i==1||i==2 ? 88 : 0)]) rev(PIST, 48);

// ============================================================ PANNEAU : DÉPASSEMENT DU PISTON ET CHOIX DU JOINT (repère local : X vers la droite, Z vers le haut, face à y = 0)
module pann(p) translate(p) rotate([90,0,0]) children();
module pan_fond() translate([0,3,0]) rotate([90,0,0]) translate([0,0,-3]) linear_extrude(height=3) rrect(330, 214, 8);
module txt(t, s, p, y=0) pann([p[0], 0.02-y, p[1]]) linear_extrude(height=0.9) text(t, size=s, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=5);
module pan_textes() {
    txt("Dépassement du piston et choix du joint", 11, [0, 93]);
    txt("1. Zéro sur le bloc   2. Mesure sur le piston au PMH", 8.6, [0, 74]);
    txt("piston", 9, [-52, -30], 6);  txt("bloc", 9, [-126, -34], 6); txt("bloc", 9, [22, -34], 6);
    txt("Le plus haut", 9, [104, 44]); txt("piston décide", 9, [104, 31]);
    for (k=[0:2]) txt(["joint mince", "joint moyen", "joint épais"][k], 9, [-108+k*108, -94]);
}
module pan_bloc() pann([0,0,0]) linear_extrude(height=6) { translate([-150,-24-22]) square([48.5,46]); translate([-2.5,-46]) square([48.5,46]); }
module pan_piston() pann([0,0,0]) linear_extrude(height=6) polygon([[-100,-46],[-4,-46],[-4,5],[-30,5],[-34,-8],[-46,-10],[-52,-4],[-58,-10],[-70,-8],[-74,5],[-100,5]]);
module pan_comparateur() pann([0,0,0]) { linear_extrude(height=7) { translate([-138,0.3]) square([10,24]); translate([24,0.3]) square([10,24]); translate([-138,24]) square([172,8]); translate([-21,5.3]) square([4,30]); }
    translate([-19,47,0]) cylinder(r=17, h=9, $fn=48); }
module pan_cadran() pann([-19,-9.05,47]) { cylinder(r=14, h=0.8, $fn=48); }
module pan_aiguille() pann([-19,-9.9,47]) linear_extrude(height=0.8) { rotate(-40) translate([-0.8,-3]) square([1.6,14]); for (a=[0:30:330]) rotate(a) translate([-0.4,11]) square([0.8,2.4]); }
module pan_joints() for (k=[0:2]) pann([-108+k*108, 0, -68]) linear_extrude(height=[2.5,5,7.5][k]) difference() { rrect(92, 30, 6); for (j=[0:k]) translate([(j-k/2)*16, 0]) circle(4.4, $fn=28); }
