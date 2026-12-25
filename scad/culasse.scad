// Thème CULASSE — 4 cylindres, 16 soupapes en V, double arbre à cames en tête, poussoirs hydrauliques à godet.
// Repère : X = axe moteur (distribution vers -X, cylindre 1 côté -X), Z vers le haut, admission +Y, échappement -Y.
// Origine : plan de joint de culasse, au milieu du moteur. Entraxe et alésage repris de embiellage.scad (plan z = 210,3 là-bas).
// Position montée : même instant que l'embiellage (pistons 1 et 4 au point mort haut), cylindre 1 en fin de compression,
// ordre 1-3-4-2. Donc : 1 tout fermé ; 2 échappement ouvert ; 3 admission encore ouverte ; 4 en croisement.
include <common.scad>

PITCH = 85;  BORE_R = 39;            // identiques à embiellage.scad
X0 = -203;   X1 = 186;               // faces avant (distribution) et arrière de la culasse
VALVE_A  = 18;                       // inclinaison des soupapes
VALVE_DX = 17.5;                     // demi-écart des deux soupapes d'un même côté
VALVE_Y  = 16.5;                     // axe de soupape au plan de joint
VALVE_L  = 130;                      // plan de joint -> axe d'arbre à cames, le long de la soupape
CAM_Y = VALVE_Y + VALVE_L*sin(VALVE_A);   // 56,7 : demi-entraxe des arbres
CAM_Z = VALVE_L*cos(VALVE_A);             // 123,6 : hauteur d'axe = plan du couvre-culasse
FLOOR = 86;                          // fond du bac à huile de la culasse
BOLT_Y = 35;                         // vis de culasse, entre les deux arbres
HW = 98;                             // demi-largeur au plan du couvre-culasse
IN_Y = 92; IN_Z = 46;  EX_Y = -90; EX_Z = 42;   // faces et centres des conduits
CAP_B = 20.5;                        // vis de chapeaux : demi-entraxe
JR = 12.5; JF = 14; SR = 11;         // tourillons, tourillon avant, fût d'arbre
CAM_RB = 16; CAM_D = 16.5; CAM_RN = 7;   // came : cercle de base, excentration et rayon du nez (levée 7,5 mm)
TOP_R = 14;                          // poussoir Ø 28
V0 = 6;                              // face de soupape (cote le long de la soupape)
TIP = 103;                           // bout de queue

function px(i) = -1.5*PITCH + PITCH*i;
function mx(k) = -2*PITCH + PITCH*k;
function bolt_xy() = [for (k=[0:4], y=[-BOLT_Y, BOLT_Y]) [mx(k), y]];
function hr(s) = s > 0 ? 13.5 : 11.5;

// ---------- calage : angle vilebrequin depuis le point mort haut d'explosion de chaque cylindre
PHASE = [0, 180, 540, 360];          // cylindres 1, 2, 3, 4 (ordre d'allumage 1-3-4-2)
function centre(s) = s > 0 ? 470 : 250;                        // pleine levée : 110° après / avant le point mort haut de croisement
function delta(i, s) = (PHASE[i] - centre(s))/2;               // angle bec de came / axe de soupape
function lift(i, s) = max(0, CAM_D*cos(delta(i, s)) + CAM_RN - CAM_RB);   // poussoir à face plane
assert(lift(0,1) == 0 && lift(0,-1) == 0, "cylindre 1 : tout fermé");
assert(lift(1,-1) > 3 && lift(1,1) == 0, "cylindre 2 : échappement ouvert");
assert(lift(2,1) > 3 && lift(2,-1) == 0, "cylindre 3 : admission ouverte");
assert(lift(3,1) > 0 && lift(3,1) < 1 && lift(3,-1) > 0 && lift(3,-1) < 1, "cylindre 4 : croisement");
assert(BOLT_Y + 9.2 < CAM_Y - SR, "vis de culasse entre les arbres");

// repère d'une soupape : z le long de la queue ; g = groupe : 1 admission cyl. 1, -1 échappement cyl. 1, 0 les douze autres
module sur_axe(i, d, s) translate([px(i) + d*VALVE_DX, s*VALVE_Y, 0]) rotate([-s*VALVE_A, 0, 0]) children();
module groupe(g, mobile=true) for (i = g == 0 ? [1:3] : [0], s = g == 0 ? [-1,1] : [g], d=[-1,1])
    let($s = s, $l = mobile ? lift(i, s) : 0) sur_axe(i, d, s) translate([0,0,-$l]) children();
module toutes() for (i=[0:3], s=[-1,1], d=[-1,1]) let($s=s) sur_axe(i, d, s) children();
module xcyl(x0, x1, r, fn=fn_mid) translate([x0,0,0]) rotate([0,90,0]) cylinder(r=r, h=x1-x0, $fn=fn);
module to_yz() multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();   // dessin (Y,Z), extrusion selon X
module sur_arbre(s) translate([0, s*CAM_Y, CAM_Z]) children();

// balayage d'une section arrondie w x h (demi-axes) le long d'une courbe contenue surtout dans le plan Y-Z
function u_(v) = v/norm(v);
function bez(a, b, c, d, n=14) = [for (i=[0:n]) let(t=i/n) pow(1-t,3)*a + 3*pow(1-t,2)*t*b + 3*(1-t)*t*t*c + pow(t,3)*d];
module balaye(P, A, B, R=[0,1,-1], m=28, e=1) {
    n = len(P);
    pts = [for (i=[0:n-1]) let(T=u_(P[min(i+1,n-1)]-P[max(i-1,0)]), V=u_(R-(R*T)*T), U=cross(T,V), t=i/(n-1), a=A[0]+(A[1]-A[0])*t, b=B[0]+(B[1]-B[0])*t, q=e+(1-e)*t)
        for (j=[0:m-1]) let(g=360*j/m, c=cos(g), k=sin(g)) P[i] + a*sign(c)*pow(abs(c),q)*U + b*sign(k)*pow(abs(k),q)*V];
    polyhedron(points=pts, convexity=8, faces=concat(
        [for (i=[0:n-2], j=[0:m-1]) let(k=(j+1)%m) each [[i*m+j, i*m+k, (i+1)*m+j], [i*m+k, (i+1)*m+k, (i+1)*m+j]]],
        [[for (j=[m-1:-1:0]) j]], [[for (j=[0:m-1]) (n-1)*m+j]]));
}
// vis à embase : portée à z = 0, tige vers -z
module vis(r, l, rf, hh, torx=false) {
    translate([0,0,-l]) cylinder(r=r, h=l+eps, $fn=20);
    cylinder(r=rf, h=1.6, $fn=28);
    difference() { if (torx) cylinder(r=rf*0.78, h=hh, $fn=28); else cylinder(r=rf*0.8, h=hh, $fn=6);
        if (torx) translate([0,0,hh-4]) for (a=[0,60]) rotate(a) cylinder(r=rf*0.5, h=5, $fn=3); }
}

// ============================================================ CULASSE
EARS = [for (x=[-170,-85,0,85,170], s=[-1,1]) [x, s*(HW-1)]];       // oreilles des vis de couvre-culasse
module rail2d(e=0) offset(delta=e) { translate([(X0+X1)/2,0]) rrect(X1-X0, 2*HW, 12); for (p=EARS) translate(p) circle(8, $fn=28); }
module bac2d() translate([(X0+6+X1-7)/2, 0]) rrect(X1-X0-13, 2*HW-14, 8);
module corps_ext() {
    intersection() {
        to_yz() translate([0,0,X0]) linear_extrude(height=X1-X0) offset(r=-3) offset(delta=3) offset(r=2.5) offset(delta=-2.5)
            polygon([[-72,0],[72,0],[72,14],[IN_Y,24],[IN_Y,70],[HW,82],[HW,CAM_Z],[-HW,CAM_Z],[-HW,80],[EX_Y,68],[EX_Y,20],[-72,12]]);
        linear_extrude(height=CAM_Z) union() { rail2d(); }
    }
    translate([0,0,CAM_Z-9]) linear_extrude(height=9) rail2d();
    for (p=EARS) translate([p[0], p[1], CAM_Z-26]) cylinder(r1=5, r2=8, h=17+eps, $fn=28);
    linear_extrude(height=3) translate([(X0+X1)/2,0]) rrect(X1-X0, 144, 10);                       // plan de joint net
    for (k=[0:4], z=[0]) translate([mx(k)-3, EX_Y-5, 26]) cube([6, 8, 58]);                         // nervures de fonderie, côté échappement
    translate([X1-1, 34, 60]) rotate([0,90,0]) rcyl(24, 9, 2);                                      // bride de sortie d'eau
}
module conduit(i, s) let(y1 = s > 0 ? IN_Y : -EX_Y, z1 = s > 0 ? IN_Z : EX_Z, a = s > 0 ? 24 : 18, b = s > 0 ? 12.5 : 13) {
    for (d=[-1,1]) {
        P = concat([for (t=[12.2, 18]) [px(i)+d*VALVE_DX, s*(VALVE_Y+t*sin(VALVE_A)), t*cos(VALVE_A)]],
                   bez([px(i)+d*VALVE_DX, s*(VALVE_Y+23*sin(VALVE_A)), 23*cos(VALVE_A)], [px(i)+d*VALVE_DX, s*30, 38], [px(i)+d*(a-b+1), s*50, z1], [px(i)+d*(a-b+1), s*66, z1], 8));
        balaye(P, [hr(s)-2.4, b-1], [hr(s)-2.4, b-0.5], R=[0,s,-1], m=24);
    }
    balaye([for (y=[60,70,80,y1+3]) [px(i), s*y, z1]], [a-0.5, a], [b, b], R=[0,0,-1], m=32, e=0.45);
}
STUDS_EX = [for (i=[0:3], d=[-1,1]) [px(i)+d*28, EX_Z+d*14]];
BOLTS_IN = [for (k=[0:4]) [mx(k)*0.985, IN_Z+(k%2==0 ? 13 : -13)]];
module culasse() difference() {
    union() {
        difference() { corps_ext(); translate([0,0,FLOOR]) linear_extrude(height=60) bac2d(); }
        for (s=[-1,1]) {
            for (i=[0:3]) translate([px(i)-8, s*CAM_Y-27, FLOOR-1]) cube([16, 54, CAM_Z-FLOOR+1]);  // demi-paliers inférieurs, entre les deux cames
            translate([-196, s*CAM_Y-27, FLOOR-1]) cube([15, 54, CAM_Z-FLOOR+1]);                   // palier avant (butée axiale)
        }
        toutes() translate([0,0,75]) cylinder(r=17.4, h=25, $fn=40);                               // bossages de poussoirs
        for (i=[0:3]) translate([px(i),0,FLOOR-1]) cylinder(r=15.4, h=CAM_Z-FLOOR+1, $fn=40);       // puits de bougies
    }
    for (s=[-1,1]) sur_arbre(s) { xcyl(-180, 172, JR+0.03); xcyl(-197.5, -179, JF+0.03); xcyl(X0-1, -196, 17.6); }
    toutes() {
        translate([0,0,80]) cylinder(r=TOP_R+0.04, h=80, $fn=48);                                   // alésage de poussoir
        translate([0,0,64]) cylinder(r=13.2, h=17, $fn=40);                                         // logement de ressort
        translate([0,0,30]) cylinder(r=5.53, h=40, $fn=24);                                         // logement de guide
        translate([0,0,V0+0.3]) cylinder(r=hr($s)+2.03, h=6.5, $fn=48);                             // logement de siège
    }
    for (i=[0:3]) {
        conduit(i, 1); conduit(i, -1);
        translate([px(i),0,0]) {
            intersection() {                                                                        // chambre en toit
                translate([0,0,-1]) cylinder(r=BORE_R, h=30, $fn=fn_mid);
                union() {
                    rotate([90,0,90]) linear_extrude(height=100, center=true) polygon([[-37,0],[-39,-2],[39,-2],[37,0],[0,37*tan(VALVE_A)]]);
                    for (s=[-1,1], d=[-1,1]) translate([d*VALVE_DX, s*VALVE_Y, 0]) rotate([-s*VALVE_A,0,0]) translate([0,0,-9]) cylinder(r=hr(s)+1.15, h=9+V0+0.35, $fn=48);
                }
            }
            cylinder(r=7.05, h=40, $fn=28);  translate([0,0,31.5]) cylinder(r=11.5, h=120, $fn=36);  // bougie M14 et son puits
        }
        for (dx=[-15,15], s=[-1,1]) translate([px(i)+dx, s*49, -1]) cylinder(r=4, h=9, $fn=20);      // passages d'eau
    }
    for (b=bolt_xy()) translate([b[0], b[1], -1]) { cylinder(r=5.7, h=100, $fn=24); translate([0,0,FLOOR-1]) cylinder(r=10.3, h=60, $fn=32); }
    for (k=[0:3], s=[-1,1]) translate([mx(k)+42.5+42.5, s*63, -1]) cylinder(r=4.5, h=100, $fn=20);     // retours d'huile
    for (s=[-1,1]) for (x=concat([for (i=[0:3]) px(i)], [-188.5]), d=[-1,1]) translate([x, s*CAM_Y+d*CAP_B, CAM_Z-24]) cylinder(r=3.03, h=30, $fn=16);
    for (p=EARS) translate([p[0], p[1], CAM_Z-15]) cylinder(r=3.03, h=20, $fn=16);
    for (p=STUDS_EX) translate([p[0], EX_Y+15, p[1]]) rotate([90,0,0]) cylinder(r=4.03, h=20, $fn=16);
    for (p=BOLTS_IN) translate([p[0], IN_Y-15, p[1]]) rotate([-90,0,0]) cylinder(r=3.53, h=20, $fn=16);
    translate([X1-7, 34, 60]) rotate([0,90,0]) cylinder(r=14, h=30, $fn=36);
    for (a=[45,225]) translate([X1-6, 34+19*cos(a), 60+19*sin(a)]) rotate([0,90,0]) cylinder(r=2.6, h=20, $fn=14);
    for (y=[-86,-20,20,86], z=[14,104]) if (abs(y) < 60 || z > 60) translate([X0-1, y, z]) rotate([0,90,0]) cylinder(r=3.2, h=5.5, $fn=16);   // fixation du carter de distribution
    translate([X0-1,0,0]) to_yz() linear_extrude(height=3.5) difference() {                         // face avant allégée, portées de vis conservées
        offset(r=5) offset(delta=-5) polygon([[-64,9],[64,9],[84,28],[84,66],[88,78],[-88,78],[-84,66],[-82,26]]);
        for (y=[-20,20]) translate([y,14]) circle(9, $fn=28); translate([0,48]) circle(24, $fn=48); for (a=[35,145,215,325]) rotate(0) translate([0,48]) rotate(a) translate([0,-2.5]) square([95,5]);
    }
    translate([X0-1,0,48]) rotate([0,90,0]) cylinder(r=17, h=4, $fn=48);                              // pastille de dessablage
    translate([X0+2,0,48]) rotate([0,90,0]) cylinder(r=14.5, h=5, $fn=48);
}

// ============================================================ PALIERS D'ARBRES À CAMES
module chapeau(w, rj) rotate([0,0,0]) difference() {
    to_yz() translate([0,0,-w/2]) linear_extrude(height=w) difference() {
        offset(r=-2.5) offset(delta=2.5) offset(r=1) offset(delta=-1) union() { circle(rj+6.5, $fn=56); translate([-27,-10]) square([54,20]); }
        circle(rj+0.03, $fn=56); translate([-60,-40]) square([120,40]);
    }
    for (d=[-1,1]) translate([0, d*CAP_B, 0]) { cylinder(r=3.2, h=30, center=true, $fn=16); translate([0,0,10]) cylinder(r=6.2, h=20, $fn=24); }
    translate([0,0,rj+5.6]) linear_extrude(height=5) polygon([[-4.5,0],[0,-3],[0,3]]);            // repère de sens de montage
}
module chapeaux() for (s=[-1,1]) sur_arbre(s) { for (i=[0:3]) translate([px(i),0,0.02]) chapeau(16, JR); translate([-188.5,0,0.02]) chapeau(15, JF); }
module vis_chapeaux() for (s=[-1,1], x=concat([for (i=[0:3]) px(i)], [-188.5]), d=[-1,1]) translate([x, s*CAM_Y+d*CAP_B, CAM_Z+10.04]) vis(3, 32, 5.8, 6.5);

// ============================================================ ARBRES À CAMES
module came2d() hull() { circle(CAM_RB, $fn=60); translate([0, CAM_D]) circle(CAM_RN, $fn=36); }
module arbre_cames(s) sur_arbre(s) difference() {
    union() {
        for (i=[0:3]) {
            xcyl(px(i)-9, px(i)+9, JR, 56);
            for (d=[-1,1]) translate([px(i)+d*VALVE_DX-6.5, 0, 0]) rotate([180 - s*VALVE_A + delta(i,s), 0, 0]) to_yz() {
                translate([0,0,0.8]) linear_extrude(height=11.4) came2d();
                linear_extrude(height=13) offset(delta=-0.8) came2d();
            }
        }
        xcyl(-196.3, -180.6, JF, 56);
    }
    xcyl(-220, 180, SR+0.03, 40);
}
module arbre_fut(s) sur_arbre(s) difference() {
    union() {
        xcyl(-196.4, 168, SR, 40);
        xcyl(-199, -196.35, 16.5, 56); xcyl(-180.55, -178, 16, 56);                               // collerettes de butée axiale
        xcyl(-222, -198.9, 12, 48);                                                               // portée du pignon
        xcyl(162, 170, 15, 56);                                                                   // plateau arrière
        translate([-91,0,0]) rotate([s*20,0,0]) rotate([0,90,0]) hex(24, 12);                     // six-pans de maintien
    }
    xcyl(-223, -190, 5.1, 24);
    translate([-223, -2, 9]) cube([14, 4, 6]);                                                    // rainure de clavetage du pignon
    translate([166, -20, 2]) cube([6, 40, 4]);                                                    // fente de calage, décalée
}

// ============================================================ GROUPE DE SOUPAPE (cotes le long de la soupape, fermée)
module poussoirs(g) groupe(g) {
    rotate_extrude($fn=g==0?32:48) polygon([[0,VALVE_L-CAM_RB-0.02],[TOP_R-0.8,VALVE_L-CAM_RB-0.02],[TOP_R,VALVE_L-CAM_RB-0.8],[TOP_R,101],[TOP_R-0.6,100.4],[TOP_R-0.6,98],[TOP_R,97.4],[TOP_R,88],
        [TOP_R-1.2,88],[TOP_R-1.2,111],[7,111],[7,TIP+2],[5.5,TIP+2],[5.5,TIP+0.03],[0,TIP+0.03]]);
}
module coupelles(g) groupe(g) rotate_extrude($fn=g==0?20:36) polygon([[4.45,93],[7.4,93],[8.7,96.5],[12,96.5],[12,98.6],[8.6,99.4],[7.6,100.6],[5.75,100.6]]);
module clavettes(g) groupe(g) difference() {                                                      // demi-clavettes coniques, trois gorges
    rotate_extrude($fn=g==0?16:28) polygon([[3.03,93.2],[4.4,93.2],[5.72,101.2],[3.03,101.2],[3.03,99.4],[2.63,99.1],[2.63,98.7],[3.03,98.4],[3.03,96.4],[2.63,96.1],[2.63,95.7],[3.03,95.4]]);
    rotate($s*90) cube([0.8,20,300], center=true);
}
function ressort_h(i, s) = 96.45 - 65.45 - lift(i, s);
module ressorts_soupape(g) for (i = g == 0 ? [1:3] : [0], s = g == 0 ? [-1,1] : [g], d=[-1,1]) sur_axe(i, d, s) translate([0,0,65.45]) ressort(10.4, 1.65, 6, ressort_h(i,s), g==0?14:22, g==0?5:8);
module joints_queue_soupape(g) groupe(g, false) rotate_extrude($fn=g==0?16:28) polygon([[5.54,67],[7,67],[7,75.5],[5.6,78],[5.2,82],[3.6,82],[3.02,80.5],[3.6,79],[3.6,76.3],[5.54,76.3]]);
module joints_queue_ressort(g) groupe(g, false) translate([0,0,79.6]) rotate_extrude($fn=g==0?16:24) translate([5.75,0]) circle(0.6, $fn=g==0?5:8);
module sieges_ressort(g) groupe(g, false) rotate_extrude($fn=g==0?20:36) polygon([[6.2,64.02],[12.9,64.02],[12.9,65.4],[8.6,65.4],[8.2,66.4],[7.2,66.4],[7.2,65.4],[6.2,65.4]]);
module guides_soupape(g) groupe(g, false) rotate_extrude($fn=g==0?16:28) polygon([[3.04,34],[4.6,34],[5.5,37],[5.5,75],[5,76],[3.04,76]]);
module sieges_soupape(g) groupe(g, false) let(h=hr($s)) translate([0,0,V0]) rotate_extrude($fn=g==0?24:48)
    polygon([[h+1.13,0.32],[h+2,0.32],[h+2,6.3],[h+1.5,6.78],[h-2.4,6.78],[h-2.17,3.6]]);
module soupapes(g) groupe(g) let(h=hr($s)) rotate_extrude($fn=g==0?28:48) translate([0,V0]) polygon(concat(
    [[0,0],[h-0.3,0],[h,0.3],[h,1.4],[h-2.4,3.8]], [for (a=[10:(g==0?40:16):90]) [3+(h-6.2)*(1-sin(a)), 4.2+13*(1-cos(a))]],
    [[3,TIP-V0-7.6],[2.6,TIP-V0-7.3],[2.6,TIP-V0-6.9],[3,TIP-V0-6.6],[3,TIP-V0-4.6],[2.6,TIP-V0-4.3],[2.6,TIP-V0-3.9],[3,TIP-V0-3.6],[3,TIP-V0-0.6],[2.4,TIP-V0],[0,TIP-V0]]));

// ============================================================ BOUGIES (M14, culot de 19 mm)
module bougies_metal() for (i=[0:3]) translate([px(i),0,0]) {
    rotate_extrude($fn=28) polygon(concat([[5.2,12.5]], [for (z=[12.5:2:29]) each [[6.5,z],[7,z+0.6],[7,z+1.2]]], [[6.5,31],[6.5,31.52],[10,31.52],[10,33.2],[9,33.6],[9,34.5],[5.2,34.5]]));
    translate([0,0,34.4]) difference() { hex(16, 10); translate([0,0,-1]) cylinder(r=5, h=20, $fn=20); }
    translate([0,0,44.3]) difference() { cylinder(r1=8, r2=7, h=3, $fn=28); translate([0,0,-1]) cylinder(r=5, h=9, $fn=20); }
    translate([0,0,75.9]) cylinder(r=3, h=8, $fn=18);
    translate([-1.3,-6.4,7.2]) cube([2.6,1.4,5.6]); translate([-1.3,-6.4,7.2]) cube([2.6,7.4,1.3]);  // électrode de masse
}
module bougies_ceramique() for (i=[0:3]) translate([px(i),0,0]) rotate_extrude($fn=28)
    polygon(concat([[0,9.6],[1.2,9.6],[1.2,11],[2.6,11],[3.6,16],[4.95,20],[4.95,48]], [for (z=[50:5:65]) each [[5.4,z],[5.4,z+2],[4.7,z+2.6],[4.7,z+3.4]]], [[4.6,76],[0,76]]));

// ============================================================ JOINT DE CULASSE MULTICOUCHE
module joint2d() difference() {
    translate([(X0+X1)/2,0]) rrect(X1-X0-2, 142, 9);
    for (i=[0:3]) translate([px(i),0]) circle(BORE_R+0.8, $fn=fn_mid);
    for (b=bolt_xy()) translate(b) circle(5.9, $fn=24);
    for (i=[0:3], dx=[-15,15], s=[-1,1]) translate([px(i)+dx, s*49]) circle(3.4, $fn=20);
    for (k=[1:4], s=[-1,1]) translate([mx(k), s*63]) circle(4.6, $fn=20);
    for (x=[-192,178]) translate([x, 40]) circle(4, $fn=20);                                        // centrages
}
module nervures2d(l) intersection() {                                                              // nervures d'étanchéité embouties
    joint2d();
    union() {
        difference() { union() for (i=[0:3]) translate([px(i),0]) circle(BORE_R+2.4+l, $fn=fn_mid); for (i=[0:3]) translate([px(i),0]) circle(BORE_R+2.4, $fn=fn_mid); }
        for (b=bolt_xy()) translate(b) difference() { circle(8+l*0.6, $fn=28); circle(8, $fn=28); }
        difference() { translate([(X0+X1)/2,0]) rrect(X1-X0-8, 136, 7); translate([(X0+X1)/2,0]) rrect(X1-X0-8-2*l, 136-2*l, 6); }
    }
}
module joint_tole(n) translate([0,0,-0.5*(n+1)]) {                                                 // n = 0 dessus, 1 intermédiaire, 2 dessous
    if (n == 1) linear_extrude(height=0.48) joint2d();
    else { translate([0,0,n==0 ? 0 : 0.12]) linear_extrude(height=0.36) joint2d(); linear_extrude(height=0.48) nervures2d(2.2); }
}

// ============================================================ VIS DE CULASSE (M10, tête à embase, rondelle)
module vis_culasse() for (b=bolt_xy()) translate([b[0], b[1], FLOOR-1]) {
    difference() { translate([0,0,0.02]) cylinder(r=9.2, h=2.4, $fn=32); translate([0,0,-1]) cylinder(r=5.4, h=5, $fn=24); }
    translate([0,0,2.42]) { vis(5, 100, 8.6, 9, true);
        translate([0,0,-150]) rotate_extrude($fn=14) polygon(concat([[0,0],[4,0]], [for (z=[1:4:49]) each [[5,z],[5,z+1.4],[4.5,z+2.2]]], [[5,52],[0,52]])); }
}

// ============================================================ COUVRE-CULASSE
CC = CAM_Z + 1.6;   // dessous de la bride, sur le joint
module ouv_arbres(r) for (s=[-1,1]) sur_arbre(s) xcyl(X0-1, X0+7, r, 48);
module coque(e) {                                                                                  // e = retrait
    for (h=[[0,30,0,5],[30,38,5,14]]) hull() for (k=[0,1]) translate([0,0,h[k]-(k==1 && h[1]==38 ? e : 0)-(k==0 && e>0 && h[0]==0 ? 5 : 0)])
        linear_extrude(height=0.01) translate([(X0+X1)/2,0]) rrect(X1-X0-2*e-2*h[2+k], 2*HW-2*e-2*h[2+k], 12);
}
module couvre_culasse() difference() {
    union() {
        translate([0,0,CC]) coque(0);
        translate([0,0,CC]) linear_extrude(height=6) rail2d();
        for (p=EARS) translate([p[0], p[1], CC]) cylinder(r=7.5, h=13, $fn=28);
        for (i=[0:3]) translate([px(i),0,CC+37]) rcyl(20, 6, 1.5);                                  // portées des bobines
        for (i=[0:2]) translate([mx(i+1), 0, CC+37.9]) linear_extrude(height=2.5) for (y=[-60:20:60]) translate([0,y]) rrect(44, 5, 2.4);   // nervures
        translate([-85+0, 0, CC+36]) translate([-85,55,0]) cylinder(r=21, h=11, $fn=40);           // goulotte de remplissage
        translate([140, 62, CC+20]) rotate([-90,0,0]) { cylinder(r=9, h=44, $fn=28); translate([0,0,46]) cylinder(r1=10.2, r2=9, h=4, $fn=28); cylinder(r=8, h=50, $fn=28); }   // sortie de dégazage
    }
    difference() {
        translate([0,0,CC]) coque(4);
        for (i=[0:3]) translate([px(i),0,CC-6]) cylinder(r=15.2, h=60, $fn=40);                     // fûts des puits de bougies
    }
    translate([0,0,CC-10]) linear_extrude(height=10) square([500,300], center=true);
    for (i=[0:3]) translate([px(i),0,CC-9]) { cylinder(r=12.2, h=80, $fn=36); for (d=[-1,1]) translate([d*1,d*16,40]) cylinder(r=2, h=30, $fn=12); }
    translate([-170,55,CC]) cylinder(r=16.5, h=60, $fn=36);
    translate([140, 62, CC+20]) rotate([-90,0,0]) translate([0,0,-10]) cylinder(r=5.5, h=70, $fn=24);
    for (p=EARS) translate([p[0], p[1], CC-1]) { cylinder(r=3.4, h=30, $fn=16); translate([0,0,14]) cylinder(r=6.8, h=40, $fn=24); }
    ouv_arbres(20.6);
}
module vis_couvre() for (p=EARS) translate([p[0], p[1], CC+13.02]) vis(3, 26, 6, 6);
module joint_couvre_culasse() translate([0,0,CAM_Z+0.04]) {
    difference() {
        linear_extrude(height=1.52) difference() { offset(delta=-1) rail2d(); offset(delta=1) bac2d(); for (p=EARS) translate(p) circle(3.5, $fn=20); }
        translate([0,0,-CAM_Z]) ouv_arbres(17.6);
    }
    translate([0,0,-0.04]) for (s=[-1,1]) translate([0,s*CAM_Y,0]) difference() { xcyl(X0+0.5, X0+5.5, 20.55, 48); xcyl(X0, X0+6, 17.6, 48); translate([X0-1,-30,-40.04]) cube([9,60,40.08]); }
    for (i=[0:3]) translate([px(i),0,0]) difference() { cylinder(r=15, h=1.52, $fn=36); translate([0,0,-1]) cylinder(r=12.4, h=4, $fn=36); }
}
module bouchon_remplissage() translate([-170, 55, CC+47.02]) {
    translate([0,0,-9]) cylinder(r=16.2, h=9.1, $fn=36);
    difference() { union() { rcyl(26, 9, 2, 48); translate([0,0,8]) hull() for (s=[-1,1]) translate([s*18,0,0]) rcyl(5, 9, 2, 20); } for (a=[0:20:359]) rotate(a) translate([27,0,-1]) cylinder(r=2, h=12, $fn=10); }
}

// ============================================================ COLLECTEUR D'ADMISSION (plastique)
ADM_P = [205, 108];                  // axe du répartiteur (y, z)
function adm_c(i) = bez([px(i), IN_Y+6, IN_Z], [px(i), IN_Y+62, IN_Z], [px(i)*0.96, ADM_P[0]+4, 20], [px(i)*0.92, ADM_P[0], ADM_P[1]-20], 12);
module collecteur_admission() difference() {
    union() {
        translate([0,IN_Y+9.02,0]) rotate([90,0,0]) linear_extrude(height=9) offset(r=-6) offset(delta=6) {
            for (i=[0:3]) translate([px(i),IN_Z]) rrect(62, 38, 12);
            translate([0,IN_Z]) square([330,14], center=true);
            for (p=BOLTS_IN) translate(p) circle(9, $fn=28);
        }
        for (i=[0:3]) balaye(adm_c(i), [27.5, 21], [16, 19], R=[0,1,-1], m=28, e=0.5);
        translate([0,ADM_P[0],ADM_P[1]]) { xcyl(-165, 178, 38, 40); translate([-165,0,0]) scale([0.45,1,1]) sphere(38, $fn=40);
            for (x=[-150:25:165]) xcyl(x-1.5, x+1.5, 40.5, 40);
            translate([176,0,0]) xcyl(0, 9, 34, 56); translate([184,0,0]) rotate([90,0,90]) linear_extrude(height=8) rrect(78, 78, 12); }
    }
    translate([0,IN_Y-1,0]) for (i=[0:3]) translate([px(i),0,IN_Z]) rotate([-90,0,0]) translate([0,0,0]) linear_extrude(height=3.5) offset(delta=0.05) rrect(56, 32, 9);   // gorges de joints
    for (i=[0:3]) { balaye(adm_c(i), [24, 17.5], [12.5, 15.5], R=[0,1,-1], m=20, e=0.45); balaye([[px(i),IN_Y-1,IN_Z],[px(i),IN_Y+3,IN_Z],[px(i),IN_Y+7,IN_Z]], [24,24], [12.5,12.5], R=[0,0,-1], m=28, e=0.45); }
    translate([0,ADM_P[0],ADM_P[1]]) { xcyl(-160, 174, 34.5, 48); xcyl(170, 200, 27, 48); for (a=[45:90:359]) rotate([a,0,0]) translate([180,0,44]) rotate([0,90,0]) cylinder(r=3, h=20, $fn=14); }
    for (p=BOLTS_IN) translate([p[0], IN_Y-1, p[1]]) rotate([-90,0,0]) { cylinder(r=3.7, h=20, $fn=16); translate([0,0,10]) cylinder(r=8, h=26, $fn=24); }
}
module vis_admission() for (p=BOLTS_IN) translate([p[0], IN_Y+9.04, p[1]]) rotate([-90,0,0]) vis(3.5, 22, 7.2, 7);
module joint_admission() translate([0,IN_Y+0.04,0]) for (i=[0:3]) translate([px(i),0,IN_Z]) rotate([-90,0,0]) linear_extrude(height=2.4) difference() { rrect(56, 32, 9); rrect(50, 26, 8); }

// ============================================================ COLLECTEUR D'ÉCHAPPEMENT (fonte, 4 en 1)
ECH_Y0 = EX_Y - 1.5;
module bride_ech2d() difference() { hull() { circle(24, $fn=40); for (d=[-1,1]) translate([d*28, d*14]) circle(9, $fn=24); } for (d=[-1,1]) translate([d*28, d*14]) circle(4.3, $fn=18); }
module face_ech(i, y) translate([px(i), y, EX_Z]) rotate([90,0,0]) children();
function ech_c(i) = bez([px(i), ECH_Y0-6, EX_Z], [px(i), ECH_Y0-(i==0||i==3 ? 60 : 78), EX_Z+2], [px(i)*(i==0||i==3 ? 0.42 : 0.3), -178, 22], [sign(px(i))*14, i==0||i==3 ? -171 : -149, -38], 16);
module collecteur_echappement() difference() {
    union() {
        for (i=[0:3]) { face_ech(i, ECH_Y0-0.02) linear_extrude(height=10) bride_ech2d(); balaye(ech_c(i), [22.5, 19], [17.5, 18], m=24, e=0.8); }
        translate([0,-160,-52]) cylinder(r1=34, r2=39, h=22, $fn=48);
        translate([0,-160,-62]) linear_extrude(height=11) hull() { circle(36, $fn=48); for (s=[-1,1]) translate([s*46,0]) circle(11, $fn=28); }
    }
    for (i=[0:3]) { balaye(ech_c(i), [18, 14.5], [13, 13.5], m=20, e=0.8); face_ech(i, ECH_Y0+1) balaye([[0,0,0],[0,0,5],[0,0,9]], [18,18], [13,13], R=[0,1,0], m=26, e=0.8);
        for (d=[-1,1]) translate([px(i)+d*28, ECH_Y0-10, EX_Z+d*14]) rotate([90,0,0]) cylinder(r=8.6, h=30, $fn=24); }
    translate([0,-160,-63]) cylinder(r=27, h=30, $fn=40);
    for (s=[-1,1]) translate([s*46,-160,-63]) cylinder(r=5.2, h=20, $fn=18);
}
module joint_echappement() for (i=[0:3]) face_ech(i, EX_Y-0.03) linear_extrude(height=1.44) difference() { bride_ech2d(); scale([1.42,1]) circle(13.6, $fn=36); }
module goujons_echappement() for (p=STUDS_EX) translate([p[0], EX_Y+14, p[1]]) rotate([90,0,0]) cylinder(r=4, h=36, $fn=18);
module ecrous_echappement() for (p=STUDS_EX) translate([p[0], ECH_Y0-10.05, p[1]]) rotate([90,0,0]) difference() { union() { cylinder(r=8, h=1.8, $fn=24); hex(12, 8); } translate([0,0,-1]) cylinder(r=4.03, h=20, $fn=18); }

// ============================================================ CONTEXTE : HAUT DU BLOC-CYLINDRES
module ctx_bloc() translate([0,0,-1.5]) mirror([0,0,1]) linear_extrude(height=74) difference() {
    translate([(X0+X1)/2,0]) rrect(X1-X0, 140, 9);
    for (i=[0:3]) translate([px(i),0]) circle(BORE_R, $fn=fn_mid);
    for (b=bolt_xy()) translate(b) circle(5.05, $fn=20);
    for (i=[0:3], dx=[-15,15], s=[-1,1]) translate([px(i)+dx, s*49]) circle(4, $fn=16);
}
