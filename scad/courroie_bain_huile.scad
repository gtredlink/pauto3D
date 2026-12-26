// Thème COURROIE DE DISTRIBUTION DANS L'HUILE — courroie crantée au pas de 8 mm sous couvercle étanche, deux déphaseurs,
// pompe à huile dans le carter. Trois cylindres essence, double arbre à cames en tête.
// Repère : axe du vilebrequin = X (distribution vers -X), cylindres vers +Z, admission +Y, échappement -Y.
// Tout est modélisé monté ; l'éclaté suit l'axe -X (poulie, couvercle, tendeur, courroie, déphaseurs, pignon), le carter d'huile descend.
// Tracé et dentures : outils kt_ (kit_distribution.scad) ; déphaseurs, bague et bride : kcd_ ; pompe et crépine : lub_.
include <kit_chaine_distribution.scad>
include <lubrification.scad>

CB_X0 = -198;  CB_X1 = -216;            // bords de la courroie (largeur 18)
CB_J0 = -196;  CB_J1 = -218;            // bords des dentures
CB_ZV = 22;    CB_ZC = 44;              // rapport 2:1
CB_N  = 135;                            // dents de la courroie
CB_CAM = KCD_CAM;                       // [56,7 ; 335,4]
CB_DX = 13.5;                           // recul du galet tendeur par rapport à kit_distribution
CB_TZ = 172;                            // hauteur du galet tendeur
CB_NIV = -122;                          // niveau d'huile

// ---------- tracé : crantée côté intérieur, galet tendeur sur le dos (brin mou, admission)
function cb_p(y) = [[0,0,kt_rp(CB_ZV),1], [y,CB_TZ,KT_RG+KT_DOS,-1], [CB_CAM[0],CB_CAM[1],kt_rp(CB_ZC),1], [-CB_CAM[0],CB_CAM[1],kt_rp(CB_ZC),1]];
function cb_l(P) = let(G=kt_segs(P)) kt_som([for (g=G) g[0]], len(G));
function cb_dicho(a, b, n) = n == 0 ? (a+b)/2 : let(m=(a+b)/2) cb_l(cb_p(m)) > CB_N*KT_P ? cb_dicho(m, b, n-1) : cb_dicho(a, m, n-1);
CB_TY = cb_dicho(60, 89, 24);           // position du galet qui donne exactement CB_N pas
CB_B = cb_p(CB_TY);  CB_G = kt_segs(CB_B);  CB_C = kt_cum(CB_G);
echo(tendeur=CB_TY, longueur=cb_l(CB_B)/KT_P, bornes=[cb_l(cb_p(60))/KT_P, cb_l(cb_p(89))/KT_P], enroulements=crr_wraps(CB_B));
assert(abs(cb_l(CB_B) - CB_N*KT_P) < 0.05, "longueur primitive = nombre de dents x pas");
function cb_s0(G, z) = (270 - G[0][3] + 180/z)*PI/180*kt_rp(z);
CB_S0 = cb_s0(CB_G, CB_ZV);
function cb_ang(G, C, s0, i, z) = G[2*i][3] + (s0 + KT_P*ceil((C[2*i]-s0)/KT_P) - C[2*i])/kt_rp(z)*180/PI;

module cb_belt(G, C, n, s0, x0, x1) { D = kt_dent(0);
    I = [for (k=[0:n-1], d=D) kt_at(G, C, s0 + k*KT_P + d[0], d[1])];
    O = [for (g=G) each let(m = g[1] == 0 ? 1 : ceil(g[0]/abs(g[1])*180/PI/4)) [for (k=[0:m-1]) kt_q(g, g[0]*k/m, KT_DOS)]];
    kt_ext(x1, x0) polygon(points=concat(O, I), paths=[[for (i=[0:len(O)-1]) i], [for (i=[0:len(I)-1]) len(O)+i]]);
}
module cb_jante(c, a0, z, ri, x0, x1) { D = kt_dent(0.1); rp = kt_rp(z); R = rp - KT_LP;
    prof = [[ri+0.5,x0],[R-0.9,x0],[R+1,x0-0.9],[R+1,x1+0.9],[R-0.9,x1],[ri+0.5,x1],[ri,x1+0.5],[ri,x0-0.5]];
    T = [for (k=[0:z-1], d=D) [a0 + k*360/z + d[0]/rp*180/PI, rp + d[1]]];
    kt_anneaux([for (q=prof) [for (t=T) let(r=min(t[1], q[0])) [q[1], c[0]+r*cos(t[0]), c[1]+r*sin(t[0])]]], true); }

// ============================================================ COURROIE
module cb_courroie() cb_belt(CB_G, CB_C, CB_N, CB_S0, CB_X0, CB_X1);
module cb_courroie_fleches() for (y=[-1]) { a = CB_G[7]; for (k=[0.3,0.45,0.6]) let(p = kt_q(a, a[0]*k, KT_DOS+0.02), q = kt_q(a, a[0]*k+14, KT_DOS+0.02), n = [sin(a[3]),-cos(a[3])]*0.12)
    hull() { for (s=[-4,4]) translate([-207+s, p[0], p[1]]) kd_ext(0,0.1) polygon([[0,0],n,n+[0.1,0.1]]); translate([-207, q[0], q[1]]) kd_ext(0,0.1) polygon([[0,0],n,n+[0.1,0.1]]); } }
module cb_film() difference() {          // film d'huile sur le dos
    kt_ext(CB_X1+0.6, CB_X0-0.6) difference() { cb_bord2d(KT_DOS+1); cb_bord2d(KT_DOS+0.1); }
    kt_cyl([CB_TY,CB_TZ], -190, -225, KT_RG+4.2, 72);
}
module cb_bord2d(d) polygon([for (g=CB_G) each let(m = g[1] == 0 ? 1 : ceil(g[0]/abs(g[1])*180/PI/5)) [for (k=[0:m-1]) kt_q(g, g[0]*k/m, d)]]);
// ============================================================ GALET TENDEUR (pièces de kit_distribution, déplacées)
module cb_tend() translate([CB_DX, CB_TY-KT_TN[0], CB_TZ-KT_TN[1]]) children();
// ============================================================ DÉPHASEURS
module cb_deph(s) translate([0, s > 0 ? 0 : -2*CB_CAM[0], 0]) children();
module cb_deph_jante(s) { i = s > 0 ? 2 : 3; difference() {
    cb_jante([s*CB_CAM[0],CB_CAM[1]], cb_ang(CB_G, CB_C, CB_S0, i, CB_ZC), CB_ZC, 43.45, CB_J0, CB_J1);
    cb_deph(s) for (k=[0:4]) kt_ext(-190, -225, KCD_CA) rotate(KCD_AA + k*72 + 36) translate([46.6,0]) circle(6, $fn=40); } }
// ============================================================ PIGNON DE VILEBREQUIN (distribution devant, chaîne de pompe derrière)
module cb_pignon_vilo() difference() {
    union() {
        cb_jante([0,0], cb_ang(CB_G, CB_C, CB_S0, 0, CB_ZV), CB_ZV, 20.5, CB_J0, CB_J1);
        kcd_jante([0,0], kcd_phase(KCD_OCH, 0), KCD_ZVP, kcd_profjante(19.05, KCD_ZVP, KCD_XO), false);
        kt_rev([0,0], 60) polygon([[19.05,-187.5],[21.5,-187.5],[21.9,-188],[21.9,-218.6],[21.4,-219.2],[19.05,-219.2]]);
    }
    kd_ext(-216, -180) translate([-2.5, 17]) square([5, 3.9]);
}
module cb_pignon_vilo_repere() kt_ext(-219.22, -219.36) rotate(90) translate([19.4,-0.9]) square([2, 1.8]);
// ============================================================ COUVERCLE ÉTANCHE (fonte d'aluminium, paroi 3,5) ET PUITS DE REMPLISSAGE
CB_PU = [-209, CB_CAM[0]+2];             // axe du puits (x, y), au-dessus du sommet de la courroie
module cb_couvercle_nerv() difference() {
    intersection() { kcd_contour2d(-9); union() {
        for (a=[10:20:350]) rotate(a) translate([38,-1.4]) square([a > 60 && a < 120 ? 230 : 210, 2.8]);
        for (s=[-1,1]) translate([s*CB_CAM[0],CB_CAM[1]]) for (a=[0:30:330]) rotate(a) translate([40,-1.2]) square([34,2.4]);
        difference() { kcd_contour2d(-13); kcd_contour2d(-15.6); } } }
    circle(40, $fn=72);
    for (s=[-1,1]) translate([s*CB_CAM[0],CB_CAM[1]]) circle(42, $fn=72);
}
module cb_couvercle() difference() {
    union() {
        kt_peau(KCD_ENV, kcd_ap(9, 0, KCD_CF), 5);
        kcd_ex(KCD_CR-8, KCD_CR, 0.8) kcd_bride2d();
        for (s=KCD_VC) hull() { kt_cyl(kcd_bord(s,7.5), KCD_CR-7, KCD_CR-10, 7, 32); kt_cyl(kcd_bord(s,1), KCD_CR-7, KCD_CR-26, 3.5, 20); }
        kt_ext(KCD_CF+0.4, KCD_CF-3) cb_couvercle_nerv();
        kt_rev([0,0], 90) polygon([[0,KCD_CF+1],[41,KCD_CF+1],[38,KCD_CF-3],[36,KCD_CF-7],[35,KCD_CF-8],[0,KCD_CF-8]]);
        for (s=[-1,1]) kt_rev([s*CB_CAM[0],CB_CAM[1]], 96) polygon([[0,KCD_CF+1],[45,KCD_CF+1],[42.5,KCD_CF-2],[40.5,KCD_CF-7],[37,KCD_CF-10],[0,KCD_CF-10]]);
        translate([CB_PU[0],CB_PU[1],398]) { cylinder(r=19.5, h=38, $fn=64); translate([0,0,34]) rcyl(22.5, 6, 1, 64); }
    }
    kt_peau(KCD_ENV, concat([[-3.5,KCD_CR+3],[-3.5,KCD_CF+9.5]], [for (k=[1:5]) [-9.5+6*cos(k*18), KCD_CF+9.5-6*sin(k*18)]]), 5);
    for (s=[-1,1]) kt_rev([s*CB_CAM[0],CB_CAM[1]], 96) polygon([[0,KCD_CF+5],[39,KCD_CF+5],[37,KCD_CF-6.5],[0,KCD_CF-6.5]]);
    kt_cyl([0,0], KCD_CF+0.5, KCD_CF-20, 30.05, 90);  kt_cyl([0,0], KCD_CF+10, KCD_CF-20, 26.5, 72);
    kt_ext(KCD_CR+1, KCD_CR-40) kcd_vis_trous(3.3);
    kt_ext(KCD_CR-10, KCD_CR-40) kcd_vis_trous(7.2);
    translate([CB_PU[0],CB_PU[1],380]) cylinder(r=15.5, h=80, $fn=64);
}
// ============================================================ BOUCHON DE REMPLISSAGE
module cb_bouchon() translate([CB_PU[0],CB_PU[1],438.2]) difference() {
    union() {
        translate([0,0,2.2]) intersection() { rcyl(26, 13, 2.5, 72); linear_extrude(height=20) difference() { circle(26, $fn=72); for (a=[0:15:345]) rotate(a) translate([27,0]) circle(2.2, $fn=16); } }
        translate([0,0,15]) rcyl(17, 2.2, 0.8, 64);
        translate([-17,-4,14]) cube([34,8,8]);
        translate([0,0,-16]) cylinder(r=14.6, h=19, $fn=64);
    }
    translate([0,0,-17]) cylinder(r=12, h=16, $fn=48);
}
module cb_bouchon_joint() translate([CB_PU[0],CB_PU[1],438.02]) difference() { rcyl(20.5, 2.3, 0.8, 64); translate([0,0,-1]) cylinder(r=15.2, h=5, $fn=64); }
// ============================================================ POULIE (amortisseur) ET VIS CENTRALE
module cb_poulie_moyeu() difference() {
    kt_rev([0,0], 100) polygon([[14.05,-219.75],[18.6,-219.75],[19,-220.2],[19,-248],[24,-249],[50,-249],[58,-245.5],[63,-245.5],[63,-271],[58,-271],[56,-257],[26,-257],[24,-259],[14.05,-259]]);
    for (a=[0:60:300]) kt_ext(-240, -262) rotate(a+30) translate([39,0]) circle(8.5, $fn=40);
}
module cb_poulie_caout() kt_rev([0,0], 100) polygon([[63.02,-246.5],[66.98,-246.5],[66.98,-270],[63.02,-270]]);
module cb_poulie_jante() kt_rev([0,0], 100) polygon(concat([[67,-245.5],[75.5,-245.5],[76,-246],[76,-248.4]],
    [for (k=[0:5]) each [[73,-250.18-k*3.56],[76,-251.96-k*3.56]]], [[76,-271],[75.5,-271.5],[67,-271.5]]));
module cb_poulie_vis() kt_vis([0,0], -261.02, 6.9, 62, 21, 13, 15);
module cb_rondelle_face() kt_rev([0,0], 90) polygon([[14.1,-259.03],[7.2,-259.03],[7.2,-260.98],[21,-260.98],[21,-259.03]]);
module cb_rondelle_friction() kt_rev([0,0], 90) polygon([[14.2,-219.4],[18.8,-219.4],[18.8,-219.72],[14.2,-219.72]]);
// ============================================================ PETITE COURROIE DE POMPE (autre conception), pignons compris
CB_QN = 50;
function cb_qp(z) = [[0,0,kt_rp(20),1], [KCD_POMPE[0],z,kt_rp(24),1]];
function cb_qd(a, b, n) = n == 0 ? (a+b)/2 : let(m=(a+b)/2) cb_l(cb_qp(m)) > CB_QN*KT_P ? cb_qd(m, b, n-1) : cb_qd(a, m, n-1);
CB_QZ = cb_qd(-130, -90, 24);  CB_QG = kt_segs(cb_qp(CB_QZ));  CB_QC = kt_cum(CB_QG);  CB_QS = cb_s0(CB_QG, 20);
module cb_pompe_courroie() cb_belt(CB_QG, CB_QC, CB_QN, CB_QS, -186, -196);
module cb_pompe_pignons() for (i=[0,1]) let(c = i == 0 ? [0,0] : [KCD_POMPE[0],CB_QZ], z = [20,24][i], r = [19.05,20][i]) {
    cb_jante(c, cb_ang(CB_QG, CB_QC, CB_QS, i, z), z, r, -185, -197);
    if (i == 1) difference() { kt_cyl(c, -188, -193, 20.4, 72); kt_cyl(c, -180, -200, 6, 6); for (a=[0:72:288]) kt_cyl(c+13.5*[cos(a),sin(a)], -180, -200, 3.2, 24); }
}
// ============================================================ PANNEAU : CONTRÔLE DE LA LARGEUR (jauge en U posée sur le dos)
// local : longueur = Y, largeur = X, dos vers +Z
module cb_troncon(l, w, gonfle=0) translate([0,-l/2,0]) difference() {
    union() {
        translate([-w/2,0,0]) cube([w,l,2.4+gonfle*0.7]);
        for (k=[0:l/8-1]) translate([0,k*8+4,-0.7]) rotate([0,90,0]) scale([1.05,1,1]) cylinder(r=2.5, h=w, center=true, $fn=28);
    }
    if (gonfle > 0) for (k=[0:12]) translate([(k*7%13)-6, 4+k*l/13, 3.1]) rotate(((k*37)%50)-25) cube([5+k%4*2.4, 0.9, 1.6], center=true);
}
module cb_jauge(ouv, z) translate([0,0,z]) difference() {
    union() { translate([-ouv/2-7,-3,-7]) cube([ouv+14,6,15]); translate([-7,-3,7]) cube([14,6,44]); translate([0,3,53]) rotate([90,0,0]) cylinder(r=11, h=6, $fn=48); }
    translate([-ouv/2,-5,-10]) cube([ouv,10,12.6]);
    translate([0,5,53]) rotate([90,0,0]) cylinder(r=5.5, h=10, $fn=36);
}
CB_PJ = [-209, 58, 440];                 // modélisé près du bouchon ; l'éclaté l'écarte
module cb_pan_jauge(i) translate(CB_PJ) scale(1.7) children();
module cb_pj_courroie(i) cb_pan_jauge(i) cb_troncon(88, i == 0 ? 18 : 20.4, i);
module cb_pj_jauge(i) cb_pan_jauge(i) cb_jauge(18.8, i == 0 ? 0 : 10.2);
// ============================================================ PANNEAU : CRÉPINE PROPRE / COLMATÉE (tamis tourné vers le lecteur)
CB_PC = [-75, -20, -190];
module cb_pc(i) translate(CB_PC) scale(1.1) rotate([0,0,48]) rotate([0,-62,0]) children();     // face utile vers la caméra
module cb_pc_cloche(i) cb_pc(i) mirror([0,0,1]) {
    rotate_extrude($fn=72) polygon([[7.6,30],[9.2,30],[9.6,16.5],[12,14.6],[31,10.5],[35.5,8.2],[37,5],[37,1.2],[40,1.2],[40,0],[35.6,0],[35.6,4.6],[34.6,7],[30.6,9.1],[11.4,13.2],[8.2,15.6],[7.6,18]]);
    translate([0,0,0.4]) linear_extrude(height=0.9) intersection() { circle(35.8, $fn=72); union() { for (i=[-5:5]) { translate([i*6.9-0.7,-40]) square([1.4,80]); translate([-40,i*6.9-0.7]) square([80,1.4]); } } }
}
module cb_pc_debris() cb_pc(1) intersection() { translate([0,0,-0.38]) cylinder(r=35, h=9, $fn=60); union() {
    for (k=[0:70]) let(r = 33*sqrt((k+0.5)/71), a = k*137.5) if (a % 360 < 285) translate([r*cos(a), r*sin(a), 0.9]) rotate([(k*29)%24-12, (k*17)%24-12, k*53]) cube([7+k%5*1.8, 4+k%3*1.6, 2.4], center=true);
    for (k=[0:3]) translate([[-14,8],[12,14],[2,-16],[-20,-10]][k]) rotate(k*50) { translate([-6,-4,0]) cube([12,8,2.4]); translate([0,4,2.4]) rotate([90,0,0]) cylinder(r=2.5, h=8, $fn=20); } } }  // dents arrachées
// ============================================================ HUILE ET FILTRE
module cb_ov(d) offset(r=14-d, $fn=40) offset(delta=-14) translate([-181,-92]) square([156,184]);
module cb_huile() difference() {
    translate([0,0,-203.4]) linear_extrude(height=CB_NIV+203.4) offset(delta=-3.6) cb_ov(0);
    lub_ex(-200, -148) offset(delta=1.2) { lub_pompe_contour2d(); translate(LUB_CL) circle(11, $fn=40); }
    lub_ex(-160, -130) translate(LUB_CL) circle(13, $fn=40);
    lub_ex(-186, -145) hull() { translate(LUB_CL) circle(6, $fn=24); translate([20,-122]) circle(6, $fn=24); }
    lub_ex(-160, -140) offset(delta=1.5) lub_bride_asp2d();
    translate([LUB_PO[0]-4,LUB_CL[0]-3,-120]) sphere(12, $fn=28); hull() { translate([-169,LUB_CL[0]-3,-120]) sphere(10.5, $fn=24); translate([-169,8,-114]) sphere(10.5, $fn=24); }
    translate([LUB_CREP[0],LUB_CREP[1],-196]) scale([1,0.8,1]) rotate_extrude($fn=48) polygon([[0,-1],[41.5,-1],[41.5,3],[38.5,6],[37,9.5],[32.5,12],[14,16.5],[11.5,22],[0,22]]);
    let(A = [LUB_XA,LUB_AS[0],LUB_AS[1]], B = [LUB_CREP[0],LUB_CREP[1],-178]) lub_tube(concat([A], lub_bez(A+[10,0,0], A+[62,0,2], B+[0,0,52], B+[0,0,8], 18), [B]), 10, 0, 20);
}
CB_FI = [-90, -97, -20];                // filtre vissé sur le flanc du bloc, côté échappement
module cb_fi() translate(CB_FI) rotate([90,0,0]) children();
module cb_filtre() cb_fi() translate([0,0,8]) difference() {
    rotate_extrude($fn=96) polygon([[0,2],[36,2],[37.5,0.6],[38.5,1.4],[38.5,4],[37,5],[37,64],[35,70],[30,73],[0,75]]);
    for (a=[0:24:336]) rotate(a) translate([38.6,0,58]) cylinder(r=2.4, h=20, $fn=20);
}
module cb_filtre_joint() cb_fi() translate([0,0,6.02]) difference() { cylinder(r=34, h=3.96, $fn=72); translate([0,0,-1]) cylinder(r=29, h=7, $fn=72); }
// ============================================================ CONTEXTE : façade, bas moteur, carter d'huile, nez d'arbres
module cb_trous() { kcd_vis_trous(3); circle(24, $fn=72);
    for (s=[-1,1]) translate([s*CB_CAM[0],CB_CAM[1]]) circle(17.5, $fn=72);
    translate(KCD_VIS_LAME) circle(3.2, $fn=20); translate([CB_TY,CB_TZ] + KT_TV - KT_TN) circle(4.1, $fn=24);
    translate([46,159]) circle(5, $fn=24); offset(delta=2.6) lub_pompe_contour2d(); translate([-55,-109]) square([30,20]); translate(LUB_CL) circle(13, $fn=40); hull() { translate(LUB_CL) circle(6, $fn=24); translate([14,-119]) circle(9, $fn=24); } }
module cb_coupe2d(z0, z1) intersection() { children(); translate([-250,z0]) square([500,z1-z0]); }
module cb_fac_haut() {
    kd_ext(KD_FACE, KD_FACE+6) difference() { cb_coupe2d(211.8, 500) kcd_bride2d(3); cb_trous(); }
    kd_ext(KD_FACE+6-eps, KD_FACE+45) difference() { cb_coupe2d(211.8, 500) kcd_bride2d(3); cb_coupe2d(215.8, 500) kcd_bride2d(-1); }
}
module cb_fac_bloc() {
    kd_ext(KD_FACE, KD_FACE+6) difference() { cb_coupe2d(-78, 210.3) { kcd_bride2d(3); kt_bloc2d(); } cb_trous(); }
    kd_ext(KD_FACE+6-eps, KD_FACE+45) difference() { cb_coupe2d(56, 210.3) kt_bloc2d(); cb_coupe2d(50, 206.3) offset(delta=-4) kt_bloc2d(); }
    kd_ext(KD_FACE+6-eps, -25) difference() { cb_coupe2d(-78, 60) translate([0,-10]) kt_bloc2d(); cb_coupe2d(-90, 56) { offset(delta=-4) translate([0,-10]) kt_bloc2d(); offset(delta=-4) translate([0,-30]) kt_bloc2d(); } }
    difference() { translate([-181.01,-72,-77.9]) cube([33,146,12]); for (q=LUB_VP) translate([q[0],q[1],-90]) cylinder(r=4.3, h=40, $fn=24); translate([LUB_PO[0],LUB_PO[1],-90]) cylinder(r=5.5, h=40, $fn=24); }   // semelle de pompe
    cb_fi() translate([0,0,-0.5]) difference() { cylinder(r=36, h=6.4, $fn=72); translate([0,0,-1]) cylinder(r=9, h=9, $fn=40); }
    cb_fi() cylinder(r=8.9, h=9.9, $fn=40);
}
module cb_fac_tendeur() difference() { kt_cyl([CB_TY,CB_TZ], KD_FACE, -189.5, 13, 48); kt_cyl([CB_TY,CB_TZ] + KT_TV - KT_TN, -180, -200, 4.1, 24); }
module cb_carter_huile() {
    kd_ext(KD_FACE, KD_FACE+5.9) difference() { cb_coupe2d(-300, -78.1) kcd_bride2d(3); cb_trous(); translate([-76,-92]) square([152,24]); }
    difference() { union() { translate([0,0,-207]) linear_extrude(height=128.8) cb_ov(0); translate([0,0,-84]) linear_extrude(height=5.8) cb_ov(-6); }
        translate([0,0,-203.5]) linear_extrude(height=140) offset(delta=-3.5) cb_ov(0);
        lub_ex(-190, -170) { cb_trous(); translate([-76,-92]) square([152,24]); } translate([-200,-150,-100]) cube([18.9,300,60]); }
}
module cb_nez_vilo() difference() {
    kt_rev([0,0], 80) polygon([[0,-145],[19,-145],[19,-219],[14,-219.35],[14,-246],[13.2,-247],[7.1,-247],[7.1,-190],[0,-186]]);
    kd_ext(-215.2, -189) translate([-2.45,16]) square([4.9,6]);
}
module cb_clavette() kd_ext(-215, -190) translate([-2.4,16.02]) square([4.8,4.8]);
module cb_nez_aac() { for (s=[-1,1]) kt_rev([s*CB_CAM[0],CB_CAM[1]], 64) polygon([[8.05,-206],[13.4,-206],[14,-205.4],[14,-187.4],[17,-187.3],[17,-150],[8.05,-150]]); }
module cb_couvercle_vis() for (s=KCD_VC) let(c = kcd_bord(s, 7.5), l = c[1] < -60 ? 12.8 : 17) translate([KCD_CR-10.02, c[0], c[1]]) rotate([0,90,0]) {
    rotate_extrude($fn=28) polygon([[0,-1.2],[5.6,-1.2],[6.6,-0.8],[6.6,0],[2.9,0],[2.9,l-0.8],[2.3,l],[0,l]]);
    translate([0,0,-6.5]) cylinder(r=5.77, h=5.4, $fn=6);
}
// vis creuse de déphaseur : tige, portée, embase, tête six pans, passage d'huile
module cb_vis_deph() difference() {
    union() {
        kt_rev(CB_CAM, 64) polygon([[0,-158],[7,-158],[7.95,-159],[7.95,-206.1],[13.9,-206.1],[13.9,-219.65],[16.8,-219.65],[16.8,-221.6],[15.6,-222.8],[0,-222.8]]);
        intersection() { kt_ext(-222.7, -231, CB_CAM) circle(12.7, $fn=6); kt_rev(CB_CAM, 48) polygon([[0,-222],[13,-222],[13,-229.4],[11,-231],[0,-231]]); }
    }
    kt_cyl(CB_CAM, -150, -226, 3.2, 24);
    for (x=[-170,-180,-212]) translate([x, CB_CAM[0], CB_CAM[1]]) cylinder(r=1.8, h=40, center=true, $fn=16);
}
