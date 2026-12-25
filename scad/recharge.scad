// Thème RECHARGE — véhicule électrique : prise combinée Type 2 + CCS Combo 2 (trappe, verrouillage, capteurs),
// faisceau de prise, chargeur embarqué (OBC), câble haute tension vers la batterie, câble de recharge mode 3.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au sol, à l'aplomb de
// l'essieu avant. Unités : mm.
// Implantation : prise sur l'aile arrière gauche (comme la scène vehicule_ev ; selon les constructeurs : aile avant,
// aile arrière gauche ou droite, ou face avant), chargeur embarqué à l'arrière droit sous le plancher de coffre
// (à l'avant au-dessus du moteur chez d'autres constructeurs), câble de recharge rangé dans le coffre. Les broches
// DC rejoignent directement la batterie (connecteur arrière du pack), sans passer par le chargeur.
// Repère local de la prise (module rch_lp) : x local -> monde -X, y local -> monde +Z, z local -> monde +Y (vers
// l'extérieur) ; z = 0 : face extérieure de la bride de la prise ; z = 40 : peau de l'aile.
// Toutes les pièces sont modélisées en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

// ---------- balayage d'un tube en polyèdre (repris d'injection_diesel, préfixé)
function rch_u(v) = v / norm(v);
function rch_tan(P) = [for (i=[0:len(P)-1]) rch_u(P[min(i+1, len(P)-1)] - P[max(i-1, 0)])];
function rch_n0(t) = let(up = abs(t[2]) > 0.9 ? [1,0,0] : [0,0,1]) rch_u(up - (up*t)*t);
function rch_pt(T, i, acc) = i >= len(T) ? acc : rch_pt(T, i+1, concat(acc, [rch_u(acc[i-1] - (acc[i-1]*T[i])*T[i])]));
function rch_bez(p0, p1, p2, p3, n=16) = [for (i=[0:n]) let(t=i/n) pow(1-t,3)*p0 + 3*pow(1-t,2)*t*p1 + 3*(1-t)*t*t*p2 + pow(t,3)*p3];
function rch_line(a, b, n=1) = [for (i=[0:n]) a + (b-a)*i/n];
function rch_join(L) = [for (k=[0:len(L)-1]) for (i=[(k==0 ? 0 : 1):len(L[k])-1]) L[k][i]];
function rch_ring(P, T, N, r, i, sides) = let(B = cross(N[i], T[i])) [for (j=[0:sides-1]) let(a=360*j/sides) P[i] + r*cos(a)*N[i] + r*sin(a)*B];
function rch_mesh(P, r, sides=20) = let(n = len(P), T = rch_tan(P), N = rch_pt(T, 1, [rch_n0(T[0])]), e = (n-1)*sides)
    [[for (i=[0:n-1]) each rch_ring(P, T, N, r, i, sides)],
     concat([for (i=[0:n-2], j=[0:sides-1]) [i*sides+j, i*sides+(j+1)%sides, (i+1)*sides+(j+1)%sides, (i+1)*sides+j]],
            [[for (j=[sides-1:-1:0]) j]], [[for (j=[0:sides-1]) e+j]])];
module rch_poly(M) let(offs = [for (i=0, a=0; i<len(M); a=a+len(M[i][0]), i=i+1) a])
    polyhedron(points=[for (m=M) each m[0]], faces=[for (k=[0:len(M)-1]) for (f=M[k][1]) [for (v=f) v+offs[k]]], convexity=10);
module rch_orient(p, d) let(u=rch_u(d)) translate(p) rotate([0, acos(u[2]), atan2(u[1], u[0])]) children();

// ---------- cotes générales
RCH_P    = [-3000, 845, 930];            // centre de la bride de prise (face extérieure), aile arrière gauche
RCH_T2   = [0, 22];                      // centre de la partie Type 2 (repère local de la prise)
RCH_DC   = [[-19.5, -30], [19.5, -30]];  // broches DC (CCS Combo 2), sous la partie Type 2
RCH_SKIN = 40;                           // peau de l'aile (z local)
RCH_OBC  = [-2880, -380, 480];           // centre du chargeur embarqué
RCH_OBC_S = [280, 420, 105];             // encombrement du chargeur (X, Y, Z)
RCH_PACK_X = -2530;                      // face arrière de la batterie de traction (scène vehicule_ev)
RCH_BAG  = [-3250, 20, 600];             // câble mode 3 enroulé dans le coffre

// repère local de la prise -> monde
module rch_lp() multmatrix([[-1,0,0,RCH_P[0]],[0,0,1,RCH_P[1]],[0,1,0,RCH_P[2]],[0,0,0,1]]) children();
function rch_w(l) = [RCH_P[0] - l[0], RCH_P[1] + l[2], RCH_P[2] + l[1]];

// contour de la partie Type 2 (cercle à méplat supérieur) et des broches DC
module rch_t2_2d(r) translate(RCH_T2) intersection() { circle(r, $fn=72); translate([0, -r*0.18]) square([2*r+2, 2*r*0.82*1.0+2*r*0.18], center=true); }
module rch_dc_2d(r) for (p=RCH_DC) translate(p) circle(r, $fn=48);
// broches Type 2 : [x, y, rayon] (CP et PP en haut, L1 PE N au milieu, L2 L3 en bas)
RCH_PINS = [[-8, 38, 1.6], [8, 38, 1.6], [-17, 24, 3], [0, 24, 3.2], [17, 24, 3], [-10, 9, 3], [10, 9, 3]];

// ============================================================ PRISE DE RECHARGE COMBINÉE
module rch_prise() rch_lp() {
    // bride de fixation (4 trous M6)
    translate([0, 2, -5]) linear_extrude(height=5) difference() {
        rrect(118, 128, 12);
        for (x=[-48, 48], y=[-56, 60]) translate([x, y]) circle(3.4, $fn=20);
    }
    // nez de prise (coquilles Type 2 et DC) et corps arrière, évidés par les logements des broches
    difference() {
        union() {
            translate([0, 0, -30]) linear_extrude(height=40) offset(r=3.5) union() { rch_t2_2d(31); hull() rch_dc_2d(13); }
            translate([0, 4, -55]) rbox([104, 112, 100], 8);
        }
        translate([0, 0, -22]) linear_extrude(height=40) rch_t2_2d(28);
        translate([0, 0, -22]) linear_extrude(height=40) rch_dc_2d(10.5);
        translate([0, 40, -10]) rotate([-90, 0, 0]) cylinder(r=4.2, h=30, $fn=20);                             // passage du pêne de verrouillage
    }
    // isolants des broches (fonds de coquille)
    for (p=RCH_PINS) translate([p[0], p[1], -22-eps]) cylinder(r=p[2]+2.2, h=8, $fn=24);
    for (p=RCH_DC) translate([p[0], p[1], -22-eps]) cylinder(r=7, h=10, $fn=32);
    // presse-étoupes : DC, AC, signaux
    for (p=RCH_DC) translate([p[0], p[1], -128]) cylinder(r=13, h=24, $fn=40);
    translate([RCH_T2[0], RCH_T2[1], -124]) cylinder(r=10.5, h=20, $fn=36);
    translate([-34, 46, -116]) rbox([20, 14, 26], 3);
}
// broches (contacts argentés)
module rch_prise_contacts() rch_lp() {
    for (p=RCH_PINS) translate([p[0], p[1], -15]) { cylinder(r=p[2], h=13, $fn=20); translate([0,0,13-eps]) cylinder(r1=p[2], r2=p[2]*0.6, h=2, $fn=20); }
    for (p=RCH_DC) translate([p[0], p[1], -13]) { cylinder(r=4, h=11, $fn=28); translate([0,0,11-eps]) cylinder(r1=4, r2=2.6, h=2.5, $fn=28); }
}
// joint de bride (côté caisse)
module rch_prise_joint() rch_lp() translate([0, 2, 0]) linear_extrude(height=2) difference() { rrect(118, 128, 12); rrect(100, 110, 8); }
// vis M6 de fixation
module rch_prise_vis() rch_lp() for (x=[-48, 48], y=[-56, 60]) translate([x, y, -10]) rotate([180, 0, 0]) {
    cylinder(r=6.5, h=1.5, $fn=24); translate([0,0,1.5-eps]) cylinder(r=5, h=5, $fn=6); translate([0,0,-14]) cylinder(r=3, h=14+eps, $fn=16); }
// capuchons de protection Type 2 et DC, reliés par une attache
module rch_capuchons() rch_lp() {
    translate([0, 0, 2]) linear_extrude(height=8) rch_t2_2d(27.6);
    translate([0, 0, 10]) linear_extrude(height=7) offset(r=1.5) rch_t2_2d(33);
    translate(concat(RCH_T2 + [0, 8], [17-eps])) rbox_v([22, 10, 10], 4);                      // languette de préhension
    translate([0, 0, 2]) linear_extrude(height=8) rch_dc_2d(10.1);
    translate([0, 0, 10]) linear_extrude(height=6) offset(r=1.5) hull() rch_dc_2d(14);
    translate([-46, -30, 14]) rotate([0, 90, 0]) cylinder(r=1.6, h=20, $fn=10);                   // attache
}

// ============================================================ ACTIONNEUR DE VERROUILLAGE (au-dessus de la partie Type 2)
module rch_actionneur() rch_lp() {
    translate([6, 73, -40]) rbox([58, 26, 50], 5);                                               // moteur-réducteur
    translate([24, 73, -74]) difference() { rbox([22, 18, 18], 3); translate([0, 0, -4]) rbox([17, 13, 16], 2); }   // connecteur 4 voies
    translate([0, 65, -22]) cube([12, 10, 26], center=true);                                      // guide du pêne
    translate([0, 43, -10]) rotate([-90, 0, 0]) cylinder(r=4, h=20, $fn=20);                      // pêne, radial, au-dessus de la partie Type 2
    for (x=[-18, 30]) translate([x, 73, -16]) cylinder(r=4.5, h=5, $fn=16);                      // vis
}
// câble de déverrouillage de secours avec poignée
module rch_actionneur_secours() {
    rch_poly([rch_mesh(rch_bez(rch_w([-21, 76, -40]), rch_w([-44, 96, -110]), rch_w([-70, 40, -170]), rch_w([-80, -10, -170]), 14), 1.8, 10)]);
    translate(rch_w([-80, -21.4, -170])) rotate([90, 0, 0]) rotate_extrude($fn=24) translate([9, 0]) circle(2.6, $fn=10);
}

// ============================================================ CAPTEURS DE TEMPÉRATURE (PT1000 sur broches DC, CTP sur broches AC)
module rch_capteurs_dc() rch_lp() for (p=RCH_DC) translate([p[0] + (p[0] < 0 ? -17.9 : 17.9), p[1], -116]) rbox([10, 14, 8], 2);
module rch_capteur_ac() rch_lp() translate([RCH_T2[0] + 16, RCH_T2[1] - 4, -112]) rbox([10, 12, 7], 2);
module rch_capteurs_fils() rch_poly([
    for (p=RCH_DC) rch_mesh(rch_bez(rch_w([p[0] + (p[0] < 0 ? -17.9 : 17.9), p[1], -120]), rch_w([p[0] + (p[0] < 0 ? -22 : 22), p[1]+10, -150]),
                                    rch_w([-30, 40, -150]), rch_w([-34, 46, -130]), 10), 1.4, 8),
    rch_mesh(rch_bez(rch_w([RCH_T2[0] + 16, RCH_T2[1] - 4, -116]), rch_w([20, 30, -140]), rch_w([-26, 46, -140]), rch_w([-34, 46, -130]), 10), 1.4, 8)]);

// ============================================================ TRAPPE DE RECHARGE (godet, volet ouvert, charnière, poussoir, verrou)
module rch_godet() rch_lp() {
    translate([0, 2, 8]) difference() {
        union() { linear_extrude(height=32) rrect(150, 170, 22); translate([0, 0, 28]) linear_extrude(height=4) rrect(166, 186, 28); }
        translate([0, 0, 4]) linear_extrude(height=40) rrect(142, 162, 18);
        translate([0, -2, -1]) linear_extrude(height=8) offset(r=5) union() { rch_t2_2d(31); hull() rch_dc_2d(13); }
    }
    translate([66, 2, 26]) rotate([0, -90, 0]) { cylinder(r=7, h=8, $fn=24); translate([0,0,8-eps]) cylinder(r=4, h=8, $fn=16); }   // poussoir push-push
}
// volet ouvert à 105° autour d'une charnière à l'avant (x local négatif)
RCH_HINGE = [-82, 2, RCH_SKIN + 4];
module rch_volet_pose() translate(RCH_HINGE) rotate([0, -105, 0]) translate(-RCH_HINGE) children();
module rch_volet() rch_lp() rch_volet_pose() translate([0, 2, RCH_SKIN]) {
    linear_extrude(height=3) rrect(160, 180, 26);
    translate([0, 0, -6]) linear_extrude(height=6) difference() { rrect(140, 160, 18); rrect(132, 152, 14); }      // nervure
}
module rch_charniere() rch_lp() {
    rch_volet_pose() translate([-62, 2, RCH_SKIN - 10]) rbox([30, 40, 10], 3);
    hull() { translate(RCH_HINGE) rotate([90, 0, 0]) cylinder(r=5, h=40, center=true, $fn=20); translate([-68, 2, 20]) rbox([6, 40, 8], 2); }
}
module rch_verrou_trappe() rch_lp() {
    translate([86, 2, 14]) rbox([24, 44, 28], 4);
    translate([86, 2, 26]) rotate([0, -90, 0]) cylinder(r=2.5, h=24, $fn=12);
    translate([92, 24, 6]) difference() { rbox([14, 12, 14], 2); translate([0, 0, -3]) rbox([10, 8, 12], 1.5); }
}

// ============================================================ FAISCEAU DE PRISE
function rch_dc_path(s) = rch_join([
    rch_bez(rch_w([RCH_DC[s][0], RCH_DC[s][1], -128]), rch_w([RCH_DC[s][0], RCH_DC[s][1], -220]), [-2960 + 26*s, 580, 640], [-2920 + 26*s, 540, 520], 14),
    rch_bez([-2920 + 26*s, 540, 520], [-2880 + 26*s, 500, 360], [-2740, 300 - 50*s, 235], [-2619, 300 - 50*s, 235], 16)]);
// filtre d'entrée de recharge (antiparasite / surtensions) entre la prise et le chargeur, sur l'embase AC du chargeur
RCH_FLT = [RCH_OBC[0] + 60, RCH_OBC[1] + RCH_OBC_S[1]/2 + 67, RCH_OBC[2] + 10];
RCH_AC_PATH = rch_bez(rch_w([RCH_T2[0], RCH_T2[1], -124]), rch_w([RCH_T2[0], RCH_T2[1], -260]), [-2830, 260, 640], RCH_FLT + [0, 88, 0], 24);
RCH_LV_PATH = rch_bez(rch_w([-34, 46, -129]), rch_w([-34, 46, -280]), [-2900, 160, 680], [RCH_OBC[0] - 70, RCH_OBC[1] + RCH_OBC_S[1]/2 + 27, RCH_OBC[2] + 20], 24);
module rch_cables_dc() rch_poly([rch_mesh(rch_dc_path(0), 10.3, 24), rch_mesh(rch_dc_path(1), 10.3, 24)]);
module rch_cable_ac() rch_poly([rch_mesh(RCH_AC_PATH, 7.4, 20)]);
// embouts des câbles DC au connecteur arrière de la batterie, et du câble AC au chargeur
module rch_faisceau_connecteur_dc() translate([-2600.1, 275, 235]) rotate([0, 90, 0]) rbox_v([46, 110, 40], 8);
module rch_faisceau_connecteur_ac() {
    translate(RCH_FLT + [0, 74, 0]) rotate([90, 0, 0]) rbox_v([46, 34, 30], 6);
}
module rch_faisceau_bt() {
    rch_poly([rch_mesh(RCH_LV_PATH, 3.6, 12)]);
    translate([RCH_OBC[0] - 70, RCH_OBC[1] + RCH_OBC_S[1]/2 + 16, RCH_OBC[2] + 20]) rotate([90, 0, 0]) rbox_v([30, 20, 24], 4);
    for (t=[0.3, 0.55, 0.8]) let(i=floor(t*24)) translate(RCH_LV_PATH[i]) sphere(5.5, $fn=12);   // agrafes de maintien
}

// ============================================================ CHARGEUR EMBARQUÉ (OBC), refroidi par liquide
module rch_obc() translate(RCH_OBC) {
    rbox(RCH_OBC_S, 10, 10);
    for (k=[-4:4]) translate([k*28, 0, RCH_OBC_S[2]/2 - 1]) rbox_v([8, RCH_OBC_S[1] - 60, 8], 3);           // nervures du couvercle
    for (x=[-1, 1], y=[-1, 1]) translate([x*(RCH_OBC_S[0]/2 + 14), y*(RCH_OBC_S[1]/2 - 40), -RCH_OBC_S[2]/2]) difference() {   // pattes
        hull() { cylinder(r=14, h=8, $fn=28); translate([-x*20, 0, 0]) cylinder(r=14, h=8, $fn=28); }
        translate([0, 0, -1]) cylinder(r=5, h=10, $fn=20);
    }
    // embouts de liquide de refroidissement (face avant)
    for (y=[-120, -60]) translate([RCH_OBC_S[0]/2 - eps, y, -10]) rotate([0, 90, 0]) { cylinder(r=11, h=12, $fn=28); translate([0,0,12-eps]) cylinder(r=8, h=30, $fn=24);
        translate([0,0,30]) cylinder(r1=9.5, r2=8, h=5, $fn=24); }
    // embases : entrée AC (+Y), sortie DC vers la batterie (avant), basse tension (+Y)
    translate([60, RCH_OBC_S[1]/2 - eps, 10]) rotate([-90, 0, 0]) rbox_v([50, 38, 12], 6);
    translate([RCH_OBC_S[0]/2 - eps, 80, 10]) rotate([0, 90, 0]) rbox_v([38, 54, 12], 6);
    translate([-70, RCH_OBC_S[1]/2 - eps, 20]) rotate([-90, 0, 0]) rbox_v([32, 22, 8], 4);
}
module rch_obc_etiquette() translate(RCH_OBC + [-60, 120, RCH_OBC_S[2]/2 + 2.9]) linear_extrude(height=1) difference() { square([70, 90], center=true); translate([0, -7]) offset(r=4) polygon([[0, 28], [-24, -14], [24, -14]]); }

// ============================================================ FILTRE D'ENTRÉE DE RECHARGE
module rch_filtre() translate(RCH_FLT) {
    rbox([130, 100, 74], 8);
    for (k=[-3:3]) translate([k*16, 0, 37]) rbox_v([6, 80, 4], 2);                                           // nervures
    translate([0, 50 - eps, 0]) rotate([-90, 0, 0]) rbox_v([50, 38, 18], 6);                                  // embase d'entrée (prise)
    translate([0, -50 + eps, 0]) rotate([90, 0, 0]) rbox_v([50, 38, 22], 6);                                   // sortie vers le chargeur
    for (x=[-1, 1]) translate([x*76, 0, -37]) difference() { hull() { cylinder(r=10, h=6, $fn=20); translate([-x*14, 0, 0]) cylinder(r=10, h=6, $fn=20); }
                                                           translate([0, 0, -1]) cylinder(r=4, h=8, $fn=12); }
    translate([40, 50, 30]) rbox([16, 10, 12], 2);
}

// ============================================================ CÂBLE HAUTE TENSION CHARGEUR -> BATTERIE
RCH_OBC_OUT = [RCH_OBC[0] + RCH_OBC_S[0]/2 + 40, RCH_OBC[1] + 80, RCH_OBC[2] + 10];
RCH_HV_PATH = rch_bez(RCH_OBC_OUT, RCH_OBC_OUT + [120, 0, 0], [-2740, -240, 235], [-2618, -240, 235], 18);
module rch_cable_obc() {
    rch_poly([rch_mesh(rch_bez(RCH_OBC_OUT + [0, -11, 0], RCH_OBC_OUT + [110, -11, 0], [-2740, -251, 235], [-2618, -251, 235], 18), 7, 18),
              rch_mesh(rch_bez(RCH_OBC_OUT + [0, 11, 0], RCH_OBC_OUT + [110, 11, 0], [-2740, -229, 235], [-2618, -229, 235], 18), 7, 18)]);
}
module rch_cable_obc_connecteurs() {
    translate(RCH_OBC_OUT + [-13.9, 0, 0]) rotate([0, 90, 0]) rbox_v([40, 56, 40], 6);
    translate([-2600.1, -240, 235]) rotate([0, 90, 0]) rbox_v([42, 70, 40], 6);
}

// ============================================================ CÂBLE DE RECHARGE MODE 3 (Type 2 -> Type 2), enroulé dans le coffre
module rch_mode3_cable() translate(RCH_BAG) ressort(130, 7.5, 4.5, 64, 26, 10);
module rch_mode3_bouts() translate(RCH_BAG) {
    rch_poly([rch_mesh(rch_bez([130, 0, 8], [130, -90, 8], [80, -175, 36], [10, -175, 36], 10), 7.5, 12),
              rch_mesh(rch_bez([-130, 0, 56], [-130, 90, 56], [-80, 175, 36], [-10, 175, 36], 10), 7.5, 12)]);
}
// fiche Type 2 (femelle), couchée : tête vers -X, sortie de câble à x = +110
module rch_fiche_t2() {
    rotate([0, -90, 0]) {
        difference() { linear_extrude(height=50) offset(r=3) translate(-RCH_T2) rch_t2_2d(30);                 // tête
                       for (p=RCH_PINS) translate([p[0], p[1]-RCH_T2[1], 40]) cylinder(r=p[2]+0.6, h=12, $fn=16); }
        translate([0, 0, eps]) mirror([0,0,1]) hull() { cylinder(r=30, h=10, $fn=40); translate([0, -4, 60]) cylinder(r=16, h=10, $fn=32); }   // corps
        translate([0, -4, -110]) cylinder(r=11, h=40, $fn=24);                                                // manchon
        translate([0, 22, -66]) rotate([-14, 0, 0]) rbox([22, 14, 80], 6);                                    // poignée
    }
}
module rch_mode3_fiche_vehicule() translate(RCH_BAG) translate([10 - 110, -175, 36]) rch_fiche_t2();
module rch_mode3_fiche_borne() translate(RCH_BAG) translate([-10 + 110, 175, 36]) rotate([0, 0, 180]) rch_fiche_t2();

// ============================================================ CONTEXTE : AILE ARRIÈRE ET EXTRÉMITÉ DE LA BATTERIE
module rch_aile() rch_lp() translate([0, 2, RCH_SKIN - 1.5]) linear_extrude(height=1.5) difference() { rrect(360, 400, 60); rrect(160, 180, 26); }
module rch_batterie() {
    translate([RCH_PACK_X + 80, 20, 200]) rbox([160, 760, 120], 20);
    for (y=[275, -240]) translate([RCH_PACK_X - 23, y, 235]) rotate([0, 90, 0]) rbox_v([50, y > 0 ? 120 : 80, 54], 8);
}
