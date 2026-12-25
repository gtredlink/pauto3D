// Thème COMMANDE DE FREINAGE (VÉHICULE ÉLECTRIQUE) — servofrein électromécanique, maître-cylindre tandem, bocal, groupe ABS/ESP.
// Même repère que commande_frein.scad : X vers l'avant, Y vers la gauche, Z vers le haut ; origine sur l'axe de la tige de poussée,
// au plan du tablier (x = 0). Pièces de révolution : em() et em_ax() (x local = Y, y local = Z, z local = X).
// Chaîne d'effort (brevets US 10,604,133 fig. 1 et US 11,814,021 fig. 1a) : moteur -> pignon -> roue intermédiaire double -> roue
// de l'écrou -> écrou tournant -> vis creuse, qui avance avec son plateau guidé par deux colonnes -> disque de réaction ->
// poussoir -> maître-cylindre. La tige de pédale traverse la vis creuse et appuie sur le même disque de réaction.
// Maître-cylindre, bocal, bouchon, conduites, groupe ABS/ESP et pédale : modules de commande_frein.scad, avancés de CFV_D.
// Variantes montrées à côté : module de freinage intégré (cfv_mi_*), pompe à vide électrique (cfv_pv_*).
include <embrayage.scad>
use <commande_frein.scad>

CFV_D  = 45;                         // avance du maître-cylindre par rapport à la vue thermique (bride en x = 167)
CFV_M  = [0,-106];                   // axe du moteur (y, z)
CFV_I  = [0,-64];                    // axe de la roue intermédiaire
CFV_C  = [0,-48];                    // centre des contours polaires du carter
CFV_VIS = [-68,-12,38,90,142,218,262,322];   // vis d'assemblage du carter (angles autour de CFV_C)
module cfv_av() translate([CFV_D,0,0]) children();

// ---------------------------------------------------------------- versions allégées de modules de la vue thermique, mêmes cotes
module cfv_goujons_ar() em(rfm_j([for (s=[-1,1], t=[-1,1]) rfm_t(rfm_rev(concat([[0,-2.6],[8.4,-2.6],[9,-2],[9,0],[4,0],[4,11]], [for (i=[0:6]) each [[3.45,11.6+i*2.5],[4,12.8+i*2.5]]], [[3.2,30],[0,30]]), 16), [[1,0,0,s*40],[0,-1,0,t*40],[0,0,-1,4],[0,0,0,1]])]));
module cfv_soufflet() let(n=36, f=function(t) 29.4-3.9*t+1.8*cos(360*6*t)) em(rfm_rev(concat([for (i=[0:n]) [f(i/n)+0.8,-7-52*i/n]], [[24.5,-61.5],[20,-63.5],[9,-63.5],[7,-66],[5.4,-66],[4.7,-64.5],[4.7,-61.5],[19,-61.3],[22.4,-59.5]],
    [for (i=[0:4]) [[21,-58],[22,-46],[23,-34],[25.65,-22.5],[25.65,-7]][i]]), 44));                        // paroi intérieure lissée, invisible
CFV_EV = [for (i=[0:3], j=[0:2]) [CFV_D+300,-190-36+i*24,-63-j*22]];                // électrovannes du groupe ABS / ESP
module cfv_abs_vannes() rfm(rfm_j([for (e=CFV_EV) rfm_t(rfm_rev([[0,-46],[3,-46],[4.2,-44.6],[4.2,-24.6],[6.2,-24],[6.2,-18.2],[0,-18.2]], 16), rfm_o(e,[1,0,0]))]));
module cfv_abs_bobines() rfm(rfm_j([for (e=CFV_EV) rfm_t(rfm_rev([[4.4,-44],[8.8,-44],[8.8,-42.4],[8.2,-42],[8.2,-27.4],[8.8,-27],[8.8,-25.4],[4.4,-25.4]], 20), rfm_o(e,[1,0,0]))]));

// écrou à embase : alésage r, sur plats p, hauteur h, appui en z = 0
function cfv_ecrou_m(r, p, h) = let(n=24, H=function(q,z) [for (i=[0:n-1]) let(a=i*15) q*cos(30)/cos((a%60)-30)*[cos(a),sin(a),0]+[0,0,z]], C=function(q,z) [for (i=[0:n-1]) q*[cos(i*15),sin(i*15),0]+[0,0,z]], c=p/sqrt(3))
    rfm_loft([C(r,0), C(p*0.72,0), C(p*0.74,1), C(p*0.62,2), H(c,2), H(c,h-0.8), C(p*0.46,h), C(r+0.5,h), C(r,h-0.6)], true);
module cfv_ecrous_ar() em(rfm_j([for (s=[-1,1], t=[-1,1]) rfm_t(cfv_ecrou_m(4.02, 13, 8), [[1,0,0,s*40],[0,-1,0,t*40],[0,0,-1,-4.6],[0,0,0,1]])]));
// raccord de conduite M10 x 1 : [face d'orifice, sens du tube]
function cfv_raccord(q) = rfm_t(rfm_j([rfm_rev([[2.5,-7],[4.2,-7],[4.85,-6.2],[4.3,-5.2],[4.85,-4.2],[4.3,-3.2],[4.85,-2.2],[4.3,-0.6],[4.6,0.6],[2.5,0.6]], 14),
    rfm_loft([for (l=[[4.9,0.4],[6.05,0.4],[6.35,1],[6.35,7.2],[5.7,8],[4.2,8.1],[4.2,9.6],[2.5,9.6],[2.5,0.4]]) [for (i=[0:11]) let(a=i*30, k=l[0]>5 ? cos(30)/cos((a%60)-30) : 1) [l[0]*k*cos(a),l[0]*k*sin(a),l[1]]]], true)]), rfm_o(q[0], q[1]));
CFV_RAC = concat([[[197,-29,0],[0,-1,0]], [[247,-29,0],[0,-1,0]]], [for (p=[[290,-202],[290,-178]]) [[p[0],p[1],-48],[0,0,1]]],
    [for (p=[[311,-223],[311,-157],[311,-201],[311,-179]]) [[p[0],p[1],-48],[0,0,1]]], [for (y=[-268,-112]) [[311,y,-128],[0,0,1]]], [for (y=[-292,-88]) [[374,y,-62],[-1,0,0]]]);
module cfv_raccords(sel) cfv_av() rfm(rfm_j([for (i=sel) cfv_raccord(CFV_RAC[i])]));
module cfv_abs_moteur_vis() cfv_av() rfm(rfm_j([for (a=[35,145,215,325]) rfm_vis([325,-190+34*cos(a),-90+34*sin(a)], [-1,0,0], 2.4, 6, 7, 3.4)]));

// ---------------------------------------------------------------- outils
function cfv_tr(p, z=0) = em_tr([p[0],p[1],z]);
// distance du centre CFV_C au contour enveloppant un cercle r1 sur l'axe et un cercle r2 sur le moteur
function cfv_hd(a, r1, r2) = let(u=[cos(a),sin(a)]) max([for (i=[0:20]) let(t=i/20, c=CFV_M*t-CFV_C, r=r1+(r2-r1)*t, b=c*u, d=r*r-(c*c-b*b)) d<0 ? 0 : b+sqrt(d)]);
function cfv_oreille(a, h) = h*max([for (v=CFV_VIS) let(d=abs((a-v+540)%360-180)) exp(-pow(d/6,4))]);
function cfv_contour(z, r1, r2, h=0, n=96) = [for (i=[0:n-1]) let(a=360*i/n, r=cfv_hd(a,r1,r2)+cfv_oreille(a,h)) [CFV_C[0]+r*cos(a), CFV_C[1]+r*sin(a), z]];
function cfv_vis_p(k) = let(a=CFV_VIS[k], r=cfv_hd(a,66,46)+4) CFV_C + r*[cos(a),sin(a)];
// denture hélicoïdale : couronne de z dents, module m, de z0 à z1, alésage ri, hélice de tw degrés sur la largeur, dent à l'angle ph
function cfv_dents(z, m, z0, z1, ri, tw=0, ph=0, nz=4) = let(p=360/z, rp=z*m/2, zm=[z0, z0+0.6, for (i=[1:nz-1]) z0+(z1-z0)*i/nz, z1-0.6, z1],
    D=[[-0.37,-1.2],[-0.235,0],[-0.10,0.95],[0.10,0.95],[0.235,0],[0.37,-1.2]])
    rfm_loft(concat([for (h=zm) let(e=(h==z0||h==z1) ? 0.5 : 0, w=ph+tw*((h-z0)/(z1-z0)-0.5)) [for (k=[0:z-1], d=D) let(a=w+(k+d[0])*p, r=rp+d[1]*m-(d[1]>0.5?e:0)) [r*cos(a),r*sin(a),h]]],
        [for (h=[z1,z0]) [for (k=[0:z-1], d=D) let(a=ph+(k+d[0])*p) [ri*cos(a),ri*sin(a),h]]]), true);
// vis à filet arrondi à k entrées, creuse
function cfv_filet(r, h, k, pas, z0, z1, ri, n=30) = let(m=ceil((z1-z0)/1.35)) rfm_loft(concat(
    [for (i=[0:m]) let(z=z0+(z1-z0)*i/m, e=(i==0||i==m)?h:0) [for (j=[0:n-1]) let(a=360*j/n, c=cos(k*a-360*z/pas)) let(q=r-h/2+min(1,max(-1,1.8*c))*h/2-e) [q*cos(a),q*sin(a),z]]],
    [for (z=[z1,z0]) [for (j=[0:n-1]) ri*[cos(360*j/n),sin(360*j/n),0]+[0,0,z]]]), true);
// roulement à billes : bague intérieure, extérieure, billes
function cfv_roulement(ri, re, z0, z1, n=9) = let(m=(ri+re)/2, e=(re-ri)*0.28, b=(re-ri)*0.27, zc=(z0+z1)/2) rfm_j(concat(
    [em_rev([[ri,z0,0.4],[ri+e,z0,0.3],[ri+e,z1,0.3],[ri,z1,0.4]], 28, 1), em_rev([[re-e,z0,0.3],[re,z0,0.4],[re,z1,0.4],[re-e,z1,0.3]], 32, 1)],
    [for (i=[0:n-1]) rfm_t(rfm_rev([for (j=[0:4]) let(a=-90+45*j) [(j==0||j==4)?0:b*cos(a), b*sin(a)]], 8), em_rz(i*360/n)*em_tr([m,0,zc]))]));
function cfv_ny(p) = rfm_o(p, [0,-1,0], [1,0,0]);                  // plan vu de face depuis -Y : x local = X, y local = Z
module cfv_pny(p) multmatrix(cfv_ny(p)) children();

// ================================================================ SERVOFREIN : carter arrière (platine), carter avant
module cfv_carter_ar() em_ax() difference() {
    union() {
        rfm(rfm_loft([cfv_contour(3.5,69,49,5.2), cfv_contour(4.3,70,50,5.2), cfv_contour(7.8,70,50,5.2), cfv_contour(8.5,69.3,49.3,5.2)]));
        rfm(em_rev([[0,-22],[24,-22,1],[25,-20],[25,4],[0,4]], 44, 2));                          // manchon du soufflet
        rfm(em_rev([[0,8],[29.2,8],[29.2,14.5,1],[0,14.5]], 44, 2));                              // logement du roulement de l'écrou
        translate(CFV_I) rfm(em_rev([[0,8],[8.5,8],[7.5,11.5,0.8],[0,11.5]], 24, 2));
        translate(CFV_M) rfm(em_rev([[0,8],[15.5,8],[14.5,12.5,1],[0,12.5]], 28, 2));
        for (a=[30,150,205,-25]) rotate(a) translate([46,0,9.3]) cube([32,3,3.4], center=true);     // nervures
        for (s=[-1,1]) translate([s*24,-74,9.3]) rotate(s*12) cube([3,56,3.4], center=true);
    }
    translate([0,0,-30]) cylinder(r=20, h=60, $fn=56);
    translate([0,0,8.6]) cylinder(r=27.05, h=10, $fn=64);
    translate([CFV_I[0],CFV_I[1],5.5]) cylinder(r=4.05, h=10, $fn=24);
    translate([CFV_M[0],CFV_M[1],6.4]) cylinder(r=10.05, h=10, $fn=40);
    for (k=[0:7]) translate(cfv_vis_p(k)) cylinder(r=2.1, h=30, center=true, $fn=16);
}
module cfv_carter_av() difference() {
    union() {
        em_ax() {
            rfm(rfm_loft([cfv_contour(8.6,69.3,49.3,5.2), cfv_contour(9.3,70,50,5.2), cfv_contour(13,70,50,5.2), cfv_contour(14,69,49,4.6),
                          cfv_contour(16.4,66.4,46.4), cfv_contour(19,66,46), cfv_contour(38,65,45.6), cfv_contour(43.5,63.6,44.8), cfv_contour(47.4,59.5,41.5)]));
            rfm(em_rev([[0,30],[60,30],[62,46,6],[61.4,60],[60,150],[59.4,162,3],[57,167,1.5],[0,167]], 68, 2));                 // cloche
            translate(CFV_M) rfm(em_rev([[0,30],[45.4,30],[45,112],[45,117.5,4],[38,120.5,3],[16,121.5,1],[15,125,1.4],[0,125]], 56, 2));   // logement du moteur
            for (a=[-15:26.25:195]) rotate(a) translate([60.6,0,0]) rotate([90,0,0]) translate([0,0,-2.4])
                linear_extrude(height=4.8) polygon([[-3,40],[5,40],[5.4,60],[4.4,140],[0.4,160],[-3,160]]);        // nervures de la cloche
            for (a=[-60,-30,-100,-140,240-60]) translate(CFV_M) rotate(a) translate([45,0,0]) rotate([90,0,0]) translate([0,0,-1.3])
                linear_extrude(height=2.6) polygon([[-3,40],[3.4,40],[2.4,60],[1.6,108],[-1,116],[-3,116]]);
            translate([CFV_I[0],CFV_I[1],40]) rfm(em_rev([[0,0],[9,0],[8,14,2],[0,14]], 24, 2));
        }
        rfm(rfm_t(rfm_box(92, 74, 25, 54.8, 6, 0.5, 1, 4, 2), cfv_ny([78,0,-108]))); rfm(rfm_t(rfm_box(116, 106, 49.6, 54.75, 8, 0.5, 0.8, 5, 2), cfv_ny([86,0,-108])));                                        // semelle du calculateur
        translate([77,0,0]) rfm(rfm_box(54, 27, 50, 68, 5, 0.5, 1, 5, 2));                                                 // semelle du capteur de course
    }
    em_ax() {
        rfm(rfm_loft([for (q=[[8,62,42],[40,61,41.6],[43.4,59,40]]) cfv_contour(q[0],q[1],q[2])]));
        rfm(em_rev([[0,38],[57.4,38],[57.4,150],[55.6,162,5],[0,162]], 56, 2));
        translate(CFV_M) rfm(em_rev([[0,38],[40.4,38],[40.4,114,3],[12,114.5],[11.05,115],[11.05,121.5],[0,121.5]], 52, 2));
        translate([0,0,150]) cylinder(r=19.2, h=30, $fn=64);
        translate([CFV_I[0],CFV_I[1],30]) cylinder(r=4.05, h=19.5, $fn=24);
        for (s=[-1,1]) translate([s*45,0,150]) cylinder(r=5.05, h=30, $fn=24);
        for (k=[0:7]) translate(cfv_vis_p(k)) { cylinder(r=2.7, h=60, center=true, $fn=20); translate([0,0,14.02]) cylinder(r=5.2, h=6, $fn=28); }
    }
    for (x=[53.5,100.5]) translate([x,7*(x>77?1:-1),55]) cylinder(r=2.05, h=30, $fn=16);
    for (x=[36,136], z=[-153,-63]) translate([x,-62,z]) cf_py() cylinder(r=2.55, h=22, $fn=16);
    for (x=[-26,34], z=[-24,24]) cfv_pny([90+x-4,-52.2,-108+z]) rfm(rfm_box(x<0?46:50, 38, 0, 6, 5, 0.8, 0.1, 4, 1));                          // allègements de la semelle
    translate([77,0,40]) linear_extrude(height=40) rrect(32, 13, 3, $fn=24);                                               // fenêtre du capteur
    translate([90,-30,-108]) rotate([90,0,0]) cylinder(r=9, h=40, $fn=32);                                                  // passage des trois phases
}
module cfv_carter_vis() rfm(rfm_j([for (k=[0:7]) let(p=cfv_vis_p(k)) rfm_vis([14.05,p[0],p[1]], [-1,0,0], 2.5, 12, 8, 4)]));
module cfv_goujons_av() em(rfm_j([for (s=[-1,1]) rfm_t(em_rev(concat([[0,52],[4.2,52,0.8],[5,53.5],[5,160],[4,161],[4,178]], [for (i=[0:6]) each [[3.45,178.6+i*2],[4,179.6+i*2]]], [[3.2,194],[0,194]]), 20, 1), em_tr([s*45,0,0]))]));

// ================================================================ VIS CREUSE, ÉCROU TOURNANT, ROUES
module cfv_ecrou() em(rfm_j([
    rfm_loft(let(n=72, R=function(a) 16.4+0.6*min(1,max(-1,3*cos(24*a)))) concat([for (q=[[9,15.6],[9.8,0],[43,0]]) [for (i=[0:n-1]) let(a=360*i/n, r=q[1]>0?q[1]:R(a)) [r*cos(a),r*sin(a),q[0]]]],
        [for (q=[[43.4,23],[47,23],[47.6,22],[62,18],[64,17],[64,13.4]]) [for (i=[0:n-1]) let(a=360*i/n) [q[1]*cos(a),q[1]*sin(a),q[0]]]],
        [for (k=[0:3]) let(z=62-k*12) for (q=[[z,12.75],[z-2.4,12.75],[z-3,13.4]]) [for (i=[0:n-1]) let(a=360*i/n) [q[1]*cos(a),q[1]*sin(a),q[0]]]], [[for (i=[0:n-1]) let(a=360*i/n) [13.4*cos(a),13.4*sin(a),9]]]), true)]));
module cfv_ecrou_roulement() em(cfv_roulement(17.05, 27, 9, 17, 12));
module cfv_roue() em(rfm_j(concat([cfv_dents(50, 2, 29, 43, 43, 7, 90, 1), em_rev([[17.1,28.4,0.4],[22.5,28.4,1],[22.5,34,2],[43.4,34.4],[43.4,37.6],[22.5,38,2],[22.5,43.2,1],[17.1,43.2,0.4]], 48, 1)],
    [for (i=[0:7]) rfm_t(rfm_box(22, 2.6, 29.8, 42.2, 0.6, 0.4, 0.4, 1, 1, [33,0]), em_rz(i*45+22.5))])));
module cfv_inter_grande() em(rfm_t(rfm_j(concat([cfv_dents(44, 1.5, 13, 25, 27, -9, 270, 1), em_rev([[7.4,13.4,0.6],[11,13.4,1],[11,17,1.5],[27.4,17.4],[27.4,20.6],[7.4,21]], 32, 2)],
    [for (i=[0:5]) rfm_t(rfm_box(17, 2.2, 14, 24, 0.5, 0.3, 0.3, 1, 1, [19,0]), em_rz(i*60))])), cfv_tr(CFV_I)));
module cfv_inter_petite() em(rfm_t(rfm_j([cfv_dents(14, 2, 25.2, 43.2, 4.1, -32.1, 90+180/14+3.2, 4), em_rev([[4.1,13,0.4],[7.3,13,0.4],[7.3,25.2],[4.1,25.2]], 24, 1)]), cfv_tr(CFV_I)));
module cfv_inter_axe() em(rfm_t(em_rev([[0,5.6],[4,5.6,0.6],[4,48.2,0.6],[0,48.2]], 16, 2), cfv_tr(CFV_I)));
module cfv_vis_creuse() em(cfv_filet(12.4, 1.5, 3, 16.2, 3, 70, 8.2));

// plateau porte-disque, douilles, disque de réaction, poussoir
module cfv_plateau() em_ax() {
    difference() {
        union() {
            translate([0,0,70]) linear_extrude(height=3) offset(r=-6) offset(delta=6) difference() { union() { circle(r=25, $fn=56); hull() for (s=[-1,1]) translate([s*45,0]) circle(r=11, $fn=28); } }
            for (s=[-1,1]) translate([s*31,0,74]) cube([14,3,3], center=true);
        }
        translate([0,0,60]) cylinder(r=8.2, h=20, $fn=40);
        for (s=[-1,1]) translate([s*45,0,60]) cylinder(r=8.05, h=20, $fn=28);
        for (a=[60,120,240,300]) rotate(a) translate([18,0,60]) cylinder(r=3, h=20, $fn=14);
    }
    for (a=[45,135,225,315]) rotate(a) translate([17.5,0,72.8]) cylinder(r=3.6, h=4.6, $fn=24);
    rfm(em_rev([[5.2,77,0.3],[31.5,77,0.6],[31.5,80.5,0.6],[30,80.5,0.4],[30,78.8,0.5],[17.5,78.8,1],[15.5,85,0.6],[13.1,85,0.3],[13.1,79.5],[5.2,79.5]], 52, 2));     // coupelle du ressort et logement du disque
}
module cfv_douilles() em(rfm_j([for (s=[-1,1]) rfm_t(em_rev([[5.05,64,0.4],[8,64,0.6],[8,69.8],[10.4,69.9,0.5],[10.4,69.99],[8,70],[8,73.1],[10.4,73.1,0.5],[10.4,75,0.6],[8.4,76],[8,84,0.6],[5.05,84,0.4]], 18, 1), em_tr([s*45,0,0]))]));
module cfv_reaction() em(em_rev([[0,79.6],[13,79.6,0.8],[13,84.6,0.8],[0,84.6]], 32, 2));
module cfv_poussoir() em(em_rev([[0,84.7],[13,84.7,0.6],[13,88.5,1.5],[8,90.5,2],[6,95,2],[6,143],[5,144.5],[5,153,0.6],[4.2,154],[4.2,158],[3,159.3,0.8],[0,160.3]], 28, 2));
module cfv_ressort() translate([80.55,0,0]) cf_x() rfm(rfm_helice(27.5, 23.6, 2, 6.2, 81.3, 24, 7));

// tige de pédale, plongeur et aimant du capteur de course
CFV_TB = -108.5;
module cfv_tige() em(rfm_j([
    em_rev(concat([[0,CFV_TB],[3.9,CFV_TB]], [for (i=[0:7]) each [[4,CFV_TB+0.8+i*2.6],[3.4,CFV_TB+2.1+i*2.6]]], [[4,CFV_TB+22],[4.6,CFV_TB+23],[4.6,-3],[3.4,-1]], [for (i=[0:8]) let(a=-50+140*i/8) [i==8?0:5.4*cos(a),3+5.4*sin(a)]]), 28, 1),
    rfm_t(rfm_rev([[4.05,0],[7.4,0],[7.4,6],[4.05,6]], 6), em_tr([0,0,CFV_TB+7.55]))]));
module cfv_plongeur() em(em_rev([[4.8,-7,0.4],[7.9,-7,0.8],[7.9,68,1],[5,70],[5,79.4,0.6],[0,79.4],[0,9],[5.6,5],[5.6,1]], 24, 2));
module cfv_ressort_tige() translate([-32,0,0]) cf_x() rfm(rfm_j([rfm_helice(6.8, 6.8, 0.7, 5, 24, 14, 5), rfm_rev([[4.65,-1.6],[9,-1.6],[9,-0.4],[4.65,-0.4]], 24)]));
module cfv_aimant_support() rfm(rfm_j([em_t0([[5.05,73.3,0.3],[8,73.3,0.5],[8,76.7,0.5],[5.05,76.7,0.3]]), rfm_box(3, 9, 7, 47, 1, 0.4, 0.4, 2, 1, [75,0]), rfm_box(20, 11, 45.6, 48, 1.5, 0.4, 0.4, 3, 1, [75,0])]));
function em_t0(P) = rfm_t(em_rev(P, 32, 1), EMBR_M);
module cfv_aimant() rfm(rfm_box(17, 8.4, 48.05, 53, 1, 0.3, 0.5, 2, 2, [75,0]));

// capteur de course, vissé sur le carter, face à l'aimant
module cfv_capteur() {
    rfm(rfm_j([rfm_box(29, 10, 57, 68.2, 2.4, 0.8, 0.3, 4, 2, [77,0]), rfm_box(56, 25, 68.1, 72, 5, 0.5, 0.8, 5, 2, [77,0]), rfm_box(38, 19, 71, 81, 3.5, 0.5, 1.4, 5, 3, [77,0]),
        rfm_box(22, 2, 80, 82, 0.8, 0.2, 0.5, 2, 1, [77,-5]), rfm_box(22, 2, 80, 82, 0.8, 0.2, 0.5, 2, 1, [77,5]),
        rfm_t(rfm_loft([for (q=[[-3,17,11.4,2.4],[0,17.4,11.8,2.6],[19.6,17.4,11.8,2.6],[20,17,11.4,2.4],[20,14,8.4,1.6],[6,14,8.4,1.6]]) [for (p=rfm_rr(q[1],q[2],q[3],4)) [p[0],p[1],q[0]]]]), rfm_o([62,0,76.4],[-1,0,0],[0,1,0]))]));
}
module cfv_capteur_broches() rfm(rfm_j([for (i=[-1.5:1.5]) rfm_box(12, 0.7, 76, 76.7, 0.2, 0.1, 0.1, 1, 1, [52,i*3])]));
module cfv_capteur_vis() rfm(rfm_j([for (x=[53.5,100.5]) rfm_vis([x, 7*(x>77?1:-1), 72.05], [0,0,-1], 2, 14, 7, 3.4)]));

// ================================================================ MOTEUR SANS BALAIS
module cfv_stator() em(rfm_t(rfm_loft(let(D=[[0.06,21.2],[0.5,21],[0.94,21.2],[0.93,22.8],[0.68,24.2],[0.64,34.5],[1,35.2],[1.36,34.5],[1.32,24.2],[1.07,22.8]],
        R=function(e,z) [for (k=[0:11], i=[0:9]) let(a=30*(k+(e ? 0.06+i/10 : D[i][0])), r=e ? 40.2 : D[i][1]) [r*cos(a),r*sin(a),z]]) [R(true,58), R(true,102), R(false,102), R(false,58)], true), cfv_tr(CFV_M)));
module cfv_bobines() em(rfm_t(rfm_j(concat([for (k=[0:11]) let(M=[[0,0,1,0],[1,0,0,0],[0,1,0,80],[0,0,0,1]])
        rfm_t(rfm_j([for (h=[0:2]) rfm_box(10.8+h*1.2, 53+h*1.6, 24.4+h*3.25, 27.7+h*3.25, 3.6, 0.8, 0.8, 3, 1)]), em_rz(k*30+15)*M)])), cfv_tr(CFV_M)));
module cfv_stator_isolant() em(rfm_t(rfm_j([em_rev([[33.5,105.5,0.4],[39.4,105.5,0.8],[39.4,110.5,1],[33.5,110.5,1]], 40, 2), em_rev([[36,54,0.4],[39.4,54,0.6],[39.4,57.9,0.4],[36,57.9,0.4]], 40, 1)]), cfv_tr(CFV_M)));
module cfv_phases() rfm(rfm_j([for (i=[-1:1]) rfm_t(rfm_box(1.6, 7, 40, 59, 0.4, 0.2, 0.5, 1, 1), cfv_ny([90+i*4.6,0,-108]))]));      // trois languettes vers le calculateur
module cfv_flasque_moteur() em_ax() translate(CFV_M) difference() { rfm(em_rev([[9,43.8,0.4],[14,43.8,1],[15,47.6,1],[36,48.4],[40.2,48.4,0.5],[40.2,51.4,0.5],[9,51.4,0.4]], 52, 2)); for (a=[0:60:300]) rotate(a) translate([26,0,40]) cylinder(r=5, h=20, $fn=24); }
module cfv_rotor() em(rfm_t(rfm_j([em_rev([[0,7],[4,7,0.5],[4,40,0.3],[5,41],[5,56],[17,56,0.4],[17,104,0.4],[5,104],[5,115],[4,120.6,0.6],[0,120.6]], 28, 1), em_rev([[5,54],[16,54,0.5],[16,55.9],[5,55.9]], 28, 1)]), cfv_tr(CFV_M)));
module cfv_aimants_rotor() em(rfm_t(rfm_j([for (k=[0:9]) em_secteur(17.05, 20.2, k*36+1.6, k*36+34.4, 57, 103, 5)]), cfv_tr(CFV_M)));
module cfv_pignon() em(rfm_t(cfv_dents(12, 1.5, 12.6, 27, 4.05, 39.6, 90+180/12+2.2, 4), cfv_tr(CFV_M)));
module cfv_rotor_roulements() em(rfm_t(rfm_j([cfv_roulement(4.05, 10, 6.6, 11.6, 8), cfv_roulement(5.05, 11, 115, 120.4, 8)]), cfv_tr(CFV_M)));

// ================================================================ CALCULATEUR DU SERVOFREIN : boîtier, circuit, couvercle
CFV_E = [90,-54.9,-108];               // plan de pose, connecteur vers -Y
module cfv_calc_boitier() multmatrix(cfv_ny(CFV_E)) difference() {
    union() { rfm(rfm_box(124, 80, 0, 16, 7, 0.8, 0.6, 6, 2)); translate([44,0,0]) rfm(rfm_box(29, 70, 10, 38, 4, 0.5, 1, 5, 2));
        for (y=[-22:11:22]) translate([44,y,0]) rfm(rfm_box(31, 2, 15, 30, 0.6, 0.3, 0.3, 1, 1)); for (s=[-1,1], t=[-1,1]) translate([s*50-4,t*43,0]) rfm(rfm_box(12, 14, 0, 6, 5.5, 0.4, 0.6, 5, 2)); }
    translate([-16,0,4.95]) rfm(rfm_box(84, 74, 0, 30, 4, 0.5, 0.1, 5, 2));
    for (y=[-16.5,16.5]) translate([44,y,16]) rfm(rfm_box(23, y<0?31:29, 0, 30, 2.4, 0.2, 0.2, 4, 1));
    for (s=[-1,1], t=[-1,1]) translate([s*50-4,t*45,-1]) cylinder(r=2.7, h=20, $fn=20);
    translate([0,0,-1]) cylinder(r=9, h=10, $fn=32);
}
module cfv_calc_broches() multmatrix(cfv_ny(CFV_E)) rfm(rfm_j(concat([for (i=[0:7], j=[-1,0,1]) rfm_box(0.9, 0.9, 14, 27, 0.2, 0.1, 0.3, 1, 1, [44+j*6, 6+i*3]),
    for (i=[0:1], j=[-1,1]) rfm_box(1.2, 7, 14, 28, 0.3, 0.1, 0.3, 1, 1, [44+j*5, -24+i*13])])));
module cfv_calc_carte() multmatrix(cfv_ny(CFV_E)) translate([-16,0,5]) linear_extrude(height=1.6) difference() { rrect(81, 71, 3, $fn=24); for (s=[-1,1], t=[-1,1]) translate([s*36,t*31]) circle(r=1.8, $fn=16); }
module cfv_calc_puces() multmatrix(cfv_ny(CFV_E)) rfm(rfm_j(concat([rfm_box(15, 15, 6.65, 8.4, 0.5, 0.1, 0.2, 1, 1, [-26,12]), rfm_box(10, 7, 6.65, 8.2, 0.5, 0.1, 0.2, 1, 1, [-44,16]), rfm_box(7, 9, 6.65, 8.2, 0.5, 0.1, 0.2, 1, 1, [-44,2]), rfm_box(12, 12, 6.65, 13, 1.5, 0.1, 0.8, 3, 1, [14,-22])],
    [for (i=[0:2], j=[0:1]) rfm_box(8.6, 8, 6.65, 8.8, 0.4, 0.1, 0.2, 1, 1, [-42+i*13, -13-j*12])], [for (i=[0:5]) rfm_box(3, 1.8, 6.65, 7.6, 0.2, 0.1, 0.1, 1, 1, [-6+(i%2)*5, 26-floor(i/2)*4])])));
module cfv_calc_pattes() multmatrix(cfv_ny(CFV_E)) rfm(rfm_j(concat([for (i=[-3:3], s=[-1,1]) rfm_box(0.8, 2, 6.65, 7.3, 0.1, 0.1, 0.1, 1, 1, [-26+i*2, 12+s*8.4]), for (i=[-3:3], s=[-1,1]) rfm_box(2, 0.8, 6.65, 7.3, 0.1, 0.1, 0.1, 1, 1, [-26+s*8.4, 12+i*2])],
    [for (i=[0:2], j=[0:1]) rfm_box(6.4, 2, 6.65, 7.2, 0.1, 0.1, 0.1, 1, 1, [-42+i*13, -8.2-j*12])], [for (i=[0:7], j=[0:2]) rfm_t(rfm_rev([[0,6.65],[1.3,6.65],[0,7.9]], 6), em_tr([18+j*2.6, 6+i*3, 0]))])));
module cfv_calc_condos() multmatrix(cfv_ny(CFV_E)) rfm(rfm_j([for (y=[-2,10,22]) rfm_t(em_rev([[0,6.65],[4.8,6.65,0.5],[4.8,8.4],[4.4,8.8],[4.8,9.2],[4.8,14.4,0.8],[3.8,14.4],[3.6,14.1],[0,14.1]], 16, 2), em_tr([6,y,0]))]));
module cfv_calc_couvercle() multmatrix(cfv_ny(CFV_E)) rfm(rfm_j(concat([rfm_box(89, 79, 16.05, 19, 5, 0.3, 0.8, 5, 2, [-17,0])], [for (i=[0:8]) rfm_box(66, 2.2, 18.6, 24.6, 0.8, 0.2, 0.8, 2, 2, [-17,-28+i*7])],
    [for (s=[-1,1], t=[-1,1]) rfm_t(rfm_rev([[0,18.5],[3.4,18.5],[3.4,20.6],[2.8,21],[1.4,21],[1.4,19.8],[0,19.8]], 16), em_tr([-17+s*39.5,t*34.5,0]))])));
module cfv_calc_vis() rfm(rfm_j([for (s=[-1,1], t=[-1,1]) rfm_vis([CFV_E[0]+s*50-4, CFV_E[1]-6.05, CFV_E[2]+t*45], [0,1,0], 2.5, s<0?14:9, 8, 4)]));

// ================================================================ VARIANTE : MODULE DE FREINAGE INTÉGRÉ
// repère local : tige de pédale vers -X, moteur vers -Y, calculateur vers +Y, réservoir vers +Z ; bloc 86 x 60 x 112
CFV_MI = [-10,-10];                     // axe du moteur et du piston-plongeur (x, z)
module cfv_mi_bloc() difference() {
    rfm(rfm_t(rfm_box(86, 112, -30, 30, 2.5, 0.8, 0.8, 4, 2), cfv_ny([0,0,0])));
    for (i=[0:3]) translate([35,-20,-38+i*22]) rotate([90,0,0]) { cylinder(r=5, h=20, $fn=28); translate([0,0,9.2]) cylinder(r1=5.4, r2=7, h=1.2, $fn=28); }   // départs vers les quatre roues
    translate([CFV_MI[0],-32,CFV_MI[1]]) cf_py() { cylinder(r=17.5, h=54, $fn=56); cylinder(r=24, h=6, $fn=64); }                                      // cylindre du plongeur
    translate([-50,0,20]) cf_x() { cylinder(r=11.5, h=80, $fn=40); }                                                                               // maître-cylindre de la pédale
    for (x=[-22,18]) translate([x,0,50]) cylinder(r=7.5, h=20, $fn=32);
    for (i=[0:3], j=[0:2]) translate([-33+i*22,24,34-j*26]) cf_py() cylinder(r=6.3, h=20, $fn=20);
    for (p=[[-34,44],[14,44],[20,-46],[-34,-48]]) translate([p[0],-31,p[1]]) cf_py() cylinder(r=4.2, h=3, $fn=20);     // perçages bouchés par une bille
    for (p=[[-34,-18],[-2,18],[36,14],[36,-16]]) translate([p[0],p[1],54]) cylinder(r=3.4, h=6, $fn=18);
    for (z=[-40,-14]) translate([-44,16,z]) cf_x() cylinder(r=4.2, h=4, $fn=20);
    translate([10,0,-58]) cube([26,80,16], center=true);                                                                  // dégagement du support
}
module cfv_mi_billes() rfm(rfm_j(concat([for (p=[[-34,44],[14,44],[20,-46],[-34,-48]]) rfm_t(rfm_rev([[0,0],[4.15,0],[3.4,1.2],[1.8,2],[0,2.2]], 14), rfm_o([p[0],-28,p[1]],[0,-1,0]))], [for (z=[-40,-14]) rfm_t(rfm_rev([[0,0],[4.15,0],[3.4,1.2],[1.8,2],[0,2.2]], 14), rfm_o([-40,16,z],[-1,0,0]))])));
module cfv_mi_carte() multmatrix(rfm_o([0,0,-2],[0,1,0],[1,0,0])) translate([0,0,53.5]) linear_extrude(height=1.6) rrect(89, 108, 4, $fn=24);
module cfv_mi_puces() multmatrix(rfm_o([0,0,-2],[0,1,0],[1,0,0])) rfm(rfm_j(concat([rfm_box(17,17,51.8,53.45,0.5,0.2,0.1,1,1,[24,-40]), rfm_box(12,9,51.8,53.45,0.5,0.2,0.1,1,1,[-4,-42]), rfm_box(14,14,47,53.45,1.5,0.8,0.1,3,1,[-32,-40])], [for (i=[0:5]) rfm_box(8,8,51.5,53.45,0.4,0.2,0.1,1,1,[-35+i*13,44])])));
module cfv_mi_plongeur() rfm(rfm_t(rfm_j([em_rev([[8,-20,0.5],[17.3,-20,1],[17.3,-12],[16,-12],[16,-9],[17.3,-9],[17.3,-4],[16,-4],[16,-1],[17.3,-1],[17.3,12,1.5],[0,12],[0,7],[8,7]], 40, 2)]), rfm_o([CFV_MI[0],0,CFV_MI[1]],[0,1,0],[1,0,0])));
module cfv_mi_vis() rfm(rfm_t(rfm_j([cfv_filet(7, 1.3, 1, 5, -64, 5, 0.6, 16), em_rev([[7.4,-44,0.4],[21,-44,0.6],[21,-32,0.6],[7.4,-32,0.4]], 32, 1), em_rev([[7.4,-32],[11.5,-32],[11.5,-21,0.6],[7.4,-21]], 28, 1)]), rfm_o([CFV_MI[0],0,CFV_MI[1]],[0,1,0],[1,0,0])));
module cfv_mi_moteur() rfm(rfm_t(rfm_j(concat([em_rev([[24.5,30.1],[45,30.1,0.6],[45,32,0.6],[42.5,32.6,0.8],[42.5,40],[41.8,41],[41.8,82,5],[36,88,4],[16,89,1],[14.6,85.5,1],[12,85.5],[10,87],[9.4,91,1.2],[0,91],[0,87],[24.5,85]], 56, 2)],
    [for (a=[40,160,280]) let(q=50*[cos(a),sin(a)]) rfm_t(em_rev([[2.6,30.1],[7,30.1,0.4],[7,32,0.4],[2.6,32]], 16, 1), em_tr([q[0],q[1],0])), for (a=[40,160,280]) rfm_t(rfm_box(10, 12, 30.1, 32, 1, 0.3, 0.3, 1, 1, [45,0]), em_rz(a))])), rfm_o([CFV_MI[0],0,CFV_MI[1]],[0,-1,0],[1,0,0])));
module cfv_mi_moteur_vis() rfm(rfm_j([for (a=[40,160,280]) rfm_vis([CFV_MI[0]+50*cos(a), -32.05, CFV_MI[1]+50*sin(a)], [0,1,0], 2.4, 12, 7, 3.6)]));
module cfv_mi_vannes() rfm(rfm_j([for (i=[0:3], j=[0:2]) rfm_t(rfm_rev([[0,25],[6.1,25],[6.1,31],[4.2,31.6],[4.2,51],[3,52.4],[0,52.4]], 16), rfm_o([-33+i*22,0,34-j*26],[0,1,0]))]));
module cfv_mi_bobines() rfm(rfm_j([for (i=[0:3], j=[0:2]) rfm_t(rfm_rev([[4.4,32],[9,32],[9,33.6],[8.2,34],[8.2,47],[9,47.4],[9,49],[4.4,49]], 18), rfm_o([-33+i*22,0,34-j*26],[0,1,0]))]));
module cfv_mi_calc() multmatrix(rfm_o([0,0,-2],[0,1,0],[1,0,0])) { // y local = -Z
    difference() { rfm(rfm_box(98, 118, 30.2, 60, 6, 0.8, 1, 5, 2)); translate([0,0,20]) rfm(rfm_box(92, 112, 0, 37, 4, 0.2, 1, 5, 2)); }
    translate([60,0,0]) difference() { rfm(rfm_box(26, 74, 18, 52, 4, 0.8, 0.8, 5, 2)); translate([0,0,-4]) rfm(rfm_box(20, 68, 0, 48, 2.5, 0.2, 0.4, 4, 1)); }                 // connecteur, à côté du bloc
}
module cfv_mi_couvercle() multmatrix(rfm_o([0,0,-2],[0,1,0],[1,0,0])) rfm(rfm_j(concat([rfm_box(95, 115, 60.05, 62.6, 5, 0.3, 0.8, 5, 2)], [for (i=[0:6]) rfm_box(74, 4, 62.2, 65, 1.6, 0.2, 0.8, 2, 2, [0,-42+i*14])])));
function cfv_mi_res(e) = [for (q=[[60,78,46,8],[62,84,52,10],[70,85,53,10],[70.6,90,58,12],[74,90,58,12],[74.6,86,54,11],[86,84,52,12],[93,76,44,13],[97,62,32,12]]) [for (p=rfm_rr(q[1]-2*e,q[2]-2*e,max(q[3]-e,1),7,[-2,0])) [p[0],p[1],q[0]+(q[0]==60?e:q[0]==97?-e:0)]]];
module cfv_mi_reservoir() { difference() { union() { rfm(rfm_loft(cfv_mi_res(0))); translate([-30,0,86]) multmatrix(rfm_o([0,0,0],[-0.75,0,0.6])) rfm(em_rev([[0,0],[7,0],[7,30,1],[8.4,31],[7,36,0.8],[0,36]], 24, 2)); }
        rfm(rfm_loft(cfv_mi_res(2))); translate([-30,0,86]) multmatrix(rfm_o([0,0,0],[-0.75,0,0.6])) cylinder(r=4.8, h=60, $fn=28); }
    for (x=[-22,18]) translate([x,0,0]) rfm(em_rev([[4,52,0.4],[6.4,52,0.6],[6.4,60.5],[4,60.5]], 24, 1)); }
module cfv_mi_liquide() rfm(rfm_loft([for (k=[0:5]) let(S=cfv_mi_res(2.1)[k]) k==0 ? [for (p=S) [p[0],p[1],62.2]] : k==5 ? [for (p=S) [p[0],p[1],80]] : S]));
module cfv_mi_joints() rfm(rfm_j([for (x=[-22,18]) rfm_t(em_rev([[6.45,52.5,0.5],[7.5,52.5,0.5],[7.5,56],[10,56.1,0.5],[10,59.6,0.8],[6.45,59.6,0.5]], 18, 1), em_tr([x,0,0]))]));
CFV_MIP = [[-27,38],[27,38],[-27,-36],[27,-36]];
module cfv_mi_platine() translate([-43.1,0,0]) rotate([0,-90,0]) rotate(180) difference() {     // y local = -Y, x local = -Z
    union() { linear_extrude(height=9) offset(r=5) offset(delta=-5) difference() { hull() for (p=CFV_MIP) translate([-p[1],-p[0]]) circle(r=12, $fn=36); }
              translate([0,0,8.9]) linear_extrude(height=3) difference() { hull() for (p=CFV_MIP) translate([-p[1],-p[0]]) circle(r=12, $fn=36); offset(delta=-4) hull() for (p=CFV_MIP) translate([-p[1],-p[0]]) circle(r=12, $fn=36); } }
    translate([-20,0,-1]) cylinder(r=17, h=20, $fn=48); translate([22,0,-1]) linear_extrude(height=20) rrect(22, 30, 5, $fn=24);
    for (p=CFV_MIP) translate([-p[1],-p[0],-1]) cylinder(r=4.05, h=20, $fn=20);
}
module cfv_mi_goujons() rfm(rfm_j([for (p=CFV_MIP) rfm_t(em_rev(concat([[0,0.3],[7,0.3,0.5],[7,3],[4,3.2],[4,24]], [for (i=[0:4]) each [[3.45,24.8+i*2.5],[4,26+i*2.5]]], [[3.2,38],[0,38]]), 12, 1), rfm_o([-52.2,p[0],p[1]],[-1,0,0]))]));
module cfv_mi_soufflet() rfm(rfm_t(let(n=25, f=function(t) 15.2-4.4*t+1.5*cos(360*5*t)) rfm_rev(concat([[16.6,40],[16.6,56]], [for (i=[0:n]) [f(i/n), 58+44*i/n]], [[7,104],[5.1,104],[5.1,101]], [for (i=[n:-1:0]) [max(6,f(i/n)-1.4), 57.6+42*i/n]], [[13,40]]), 24), rfm_o([0,0,20],[-1,0,0])));
module cfv_mi_tige() rfm(rfm_t(em_rev(concat([[0,10],[10.9,10,0.8],[10.9,38,0.8],[5,40],[5,112],[7,113,0.8],[7,121,0.8],[4,124],[3.6,129]], [for (i=[0:6]) let(a=-60+150*i/6) [i==6?0:6.5*cos(a),135+6.5*sin(a)]]), 32, 2), rfm_o([0,0,20],[-1,0,0])));

// ================================================================ VARIANTE : POMPE À VIDE ÉLECTRIQUE À PALETTES (axe X, tête vers +X)
CFV_PVA = [90,210,330];                    // silent-blocs
CFV_PVV = [30,150,270];                    // vis d'assemblage
module cfv_pv_moteur() em(rfm_j([em_rev([[0,-2],[9,-2,1],[10,1],[24,1.5,1],[29,5,3],[29,60],[29.6,61],[29.6,70],[0,70]], 52, 2), em_rev([[0,69],[4,69],[4,95.6,0.6],[0,95.6]], 16, 1),
    rfm_t(rfm_box(16, 9, -3, 4, 2, 0.6, 0.6, 3, 1), em_tr([0,-19,0]))]));
module cfv_pv_platine() em_ax() difference() {
    union() { rfm(rfm_ext(rfm_lobe(33.5, 46, CFV_PVA, 13, 96), 70.1, 78, 1)); for (a=CFV_PVA) rotate(a) translate([44,0,67]) rfm(em_rev([[0,0],[11,0,0.8],[11,14,0.8],[0,14]], 24, 2));
        for (i=[0:11]) rotate(i*30+15) translate([31.5,0,73.5]) cube([5,2,6], center=true);
        rotate(250) translate([24,0,74]) rotate([0,90,0]) rfm(em_rev([[0,0],[5.6,0],[5.6,16],[4.8,17],[4.8,22],[5.7,23.4],[4.8,27],[5.7,28.4],[4.4,33,0.5],[0,33]], 24, 1)); }       // embout d'aspiration
    translate([0,0,60]) cylinder(r=4.6, h=30, $fn=24); for (a=CFV_PVA) rotate(a) translate([44,0,60]) cylinder(r=8, h=30, $fn=24);
    for (a=CFV_PVV) rotate(a) translate([29.5,0,60]) cylinder(r=2.1, h=30, $fn=16);
    rotate(250) translate([14,0,74]) rotate([0,90,0]) cylinder(r=3, h=60, $fn=24); rotate(250) translate([14,0,74]) cylinder(r=3, h=10, $fn=24);
}
module cfv_pv_silentblocs() em(rfm_j([for (a=CFV_PVA) em_pol(em_rev([[3.6,62,0.6],[11,62,1.6],[11,66.6,0.8],[7.9,67.4],[7.9,80.6],[11,81.4,0.8],[11,86,1.6],[3.6,86,0.6]], 18, 1), 44, a)]));
module cfv_pv_entretoises() em(rfm_j([for (a=CFV_PVA) em_pol(em_rev([[2.6,61.2],[3.5,61.2],[3.5,86.8],[2.6,86.8]], 16, 1), 44, a)]));
module cfv_pv_anneau() em_ax() difference() { rfm(em_rev([[0,78.05,0],[33,78.05,0.5],[33,96,0.5],[0,96]], 52, 1)); translate([0,2.8,70]) cylinder(r=23.5, h=40, $fn=80); for (a=CFV_PVV) rotate(a) translate([29.5,0,60]) cylinder(r=2.1, h=60, $fn=16); }
module cfv_pv_rotor() em_ax() translate([0,0,78.3]) linear_extrude(height=17.4) difference() { circle(r=20.4, $fn=72); circle(r=4.05, $fn=24); for (i=[0:4]) rotate(i*72+18) translate([14,3.4]) square([16,2.3], center=true); }
module cfv_pv_palettes() em(rfm_j([for (i=[0:4]) let(b=i*72+18, w=function(r) norm([r*cos(b)-3.4*sin(b), r*sin(b)+3.4*cos(b)-2.8])) let(R=[for (r=[19:0.1:28]) if (w(r)<22.4) r]) rfm_t(rfm_box(11.5, 2.1, 78.4, 95.6, 0.4, 0.2, 0.2, 1, 1, [max(R)-5.75,3.4]), em_rz(b))]));
module cfv_pv_flasque() em_ax() difference() { rfm(em_rev([[0,96.05],[33,96.05,0.4],[33,99.5,0.5],[0,99.5]], 52, 1)); for (a=CFV_PVV) rotate(a) translate([29.5,0,60]) cylinder(r=2.1, h=60, $fn=16);
    translate([0,0,90]) for (a=[60:14:120]) rotate(a) translate([16,0,0]) cylinder(r=2, h=20, $fn=16); }
module cfv_pv_vis() em(rfm_j([for (a=CFV_PVV) em_pol(rfm_vis([0,0,99.55],[0,0,-1], 2, 26, 7, 3.6), 29.5, a)]));
module cfv_pv_capot() em(rfm_loft(let(n=72, F=function(a) 0.9*min(1,max(-1,2.6*cos(12*a))), L=[[70.5,36.4,1],[84,36.4,1],[124,35.6,1],[128,33.4,1],[129.6,30,0.6],[130,26,0],[130,4,0],[128,4,0],[128,25,0],[126.6,30,0.4],[122,33,1],[84,33.9,1],[79,33.9,1],[78.9,34,1]])
    [for (l=[for (q=L) if (q[0]>78.5) q]) [for (i=[0:n-1]) let(a=360*i/n, r=l[1]+l[2]*F(a)) [r*cos(a),r*sin(a),l[0]]]], true));
CFV_PVC = [[-1,0,-19],[-14,0,-19],[-24,-4,-26],[-30,-10,-44],[-30,-12,-58]];
module cfv_pv_cable() rfm(rfm_tube(rf_chemin(CFV_PVC, 14, 12), 3.4, 0, 16, 0.3));
module cfv_pv_connecteur() translate([-30,-12,-56]) rotate([180,0,0]) { difference() { rfm(rfm_box(18, 14, 0, 24, 2.5, 0.8, 0.6, 4, 2)); translate([0,0,11]) rfm(rfm_box(14.4, 10.4, 0, 20, 1.6, 0.1, 0.1, 3, 1)); } translate([0,8,0]) rfm(rfm_box(8, 3, 4, 20, 0.8, 0.5, 0.5, 2, 1)); }
// flexible et clapet : l'embout (angle 250) part de [74, 24 cos, 24 sin] vers l'extérieur
CFV_PVU = [0,cos(250),sin(250)];
CFV_PVH = let(o=[74,0,0]) concat([o+42*CFV_PVU], rf_chemin([o+60*CFV_PVU, o+84*CFV_PVU, [120,-34,-84], [150,-34,-84]], 26, 15), [[160,-34,-84]]);
module cfv_pv_flexible() rfm(rfm_j([rfm_tube(CFV_PVH, 8.4, 4.9, 20, 0.7), rfm_tube([[178,-34,-84],[230,-34,-84]], 8.4, 4.9, 20, 0.7)]));
module cfv_pv_clapet() rfm(rfm_t(em_rev([[3,-14],[4.8,-14,0.4],[4.8,1.5],[11,2,1],[11,8],[11.8,8.4],[11.8,10.6],[11,11],[11,16,1],[4.8,16.5],[4.8,32,0.4],[3,32]], 18, 1), rfm_o([160,-34,-84],[1,0,0])));
module cfv_pv_colliers() rfm(rfm_j([for (q=[[o0(48),CFV_PVU],[[147,-34,-84],[1,0,0]],[[183,-34,-84],[1,0,0]]]) let(M=rfm_o(q[0],q[1],[0,0,1])) each [rfm_t(em_rev([[8.45,0,0.2],[9.4,0,0.3],[9.4,7,0.3],[8.45,7,0.2]], 18, 1, 8, 352), M),
    for (s=[-1,1]) rfm_t(rfm_box(5, 1, 1+(s+1)*1.4, 3+(s+1)*1.4, 0.4, 0.2, 0.2, 2, 1, [11, s*2]), M)]]));
function o0(d) = [74,0,0]+d*CFV_PVU;

// ================================================================ LIQUIDE DE FREIN : flacon de 1 litre
function cfv_fl(z, w, d, r) = [for (p=rfm_rr(w,d,r,7)) [p[0],p[1],z]];
module cfv_flacon() rfm(rfm_j([rfm_loft([cfv_fl(0,86,54,10), cfv_fl(1,91,59,12), cfv_fl(4,94,62,14), cfv_fl(24,94,62,14), cfv_fl(26,92.4,60.4,13), cfv_fl(138,92.4,60.4,13), cfv_fl(140,94,62,14), cfv_fl(150,94,62,14),
    cfv_fl(160,90,60,16), cfv_fl(170,78,55,18), cfv_fl(178,60,47,20), cfv_fl(183,42,40,19.5), cfv_fl(185,35,35,17.4), cfv_fl(192,34,34,16.9)])]));
module cfv_flacon_bouchon() rfm(rfm_j([rfm_loft([for (q=[[190,17.4,0],[192,17.4,0],[192.4,18.6,0],[195,18.6,0],[195.3,18,0.5],[208,17.8,0.5],[210,16.6,0],[210.5,15,0]]) [for (i=[0:59]) let(a=6*i) (q[1]+q[2]*cos(20*a))*[cos(a),sin(a),0]+[0,0,q[0]]]])]));
module cfv_flacon_etiquette() rfm(rfm_t(rfm_box(76, 104, 30.25, 30.7, 3, 0.05, 0.1, 4, 1), cfv_ny([0,0,82])));
module cfv_flacon_bande() rfm(rfm_t(rfm_box(76, 26, 30.7, 30.9, 0.4, 0.05, 0.05, 1, 1), cfv_ny([0,0,76])));
module cfv_flacon_texte() translate([0,-30.65,0]) rotate([90,0,0]) linear_extrude(height=0.5) {
    translate([0,116]) text("LIQUIDE", size=10, halign="center", font="Liberation Sans:style=Bold", $fn=12); translate([0,100]) text("DE FREIN", size=10, halign="center", font="Liberation Sans:style=Bold", $fn=12);
    translate([0,42]) text("1 litre", size=9, halign="center", font="Liberation Sans:style=Bold", $fn=12); }
module cfv_flacon_dot() translate([0,-30.85,0]) rotate([90,0,0]) linear_extrude(height=0.5) translate([0,69]) text("DOT 4", size=14, halign="center", font="Liberation Sans:style=Bold", $fn=12);

// ================================================================ PLACE DES ENSEMBLES MONTRÉS À PART (visibles à l'éclaté seulement)
CFV_PB = [-90, 0, 312];             // module de freinage intégré
CFV_PC = [620, 0, 275];              // pompe à vide électrique
CFV_PF = [985, -50, -460];           // flacon de liquide de frein
