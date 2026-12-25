// Thème EMBRAYAGE — berline compacte, traction, moteur transversal, boîte manuelle.
// Volant moteur bimasse, kit d'embrayage Ø 215 mm, butée hydraulique concentrique, commande hydraulique.
// Repère : axe du vilebrequin = X (moteur vers -X, boîte de vitesses vers +X), Z vers le haut, +Y vers l'arrière du véhicule
// (tablier et pédalier). Origine : face d'appui du volant sur la bride du vilebrequin (x = 0).
// Toutes les pièces sont en position montée, embrayage serré ; l'éclaté est fait par le visualiseur.
// Pièces de révolution : repère local z = +X, x = +Y, y = +Z (module em_ax) ; l'angle 90 est donc vers le haut.
// Maillages rfm_* de refroidissement.scad (réunis sans calcul booléen) ; booléens seulement là où une tôle est percée.
include <refroidissement.scad>

EMBR_M    = [[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]];
EMBR_VR   = 31;      // vis de volant : 8 sur le rayon 31, comme la bride de embiellage.scad
EMBR_MR   = 127;     // vis de mécanisme : 6 sur le rayon 127
EMBR_AR   = 120;     // ressorts en arc : rayon moyen, plan médian, rayon du canal
EMBR_AX   = 19;
EMBR_AC   = 12.4;
EMBR_DM   = 56.4;    // plan médian du disque (52,4 à 60,4)
EMBR_NC   = 22;      // cannelures du moyeu
EMBR_A    = [186, 0, 172];     // raccord de la butée : bout, sens +X
EMBR_E    = [262, 66, 236];    // sortie de l'émetteur : bout, sens -Y

module em_ax() multmatrix(EMBR_M) children();
module em(m) em_ax() rfm(m);
function em_tr(v) = [[1,0,0,v[0]],[0,1,0,v[1]],[0,0,1,v[2]],[0,0,0,1]];
function em_rz(a) = [[cos(a),-sin(a),0,0],[sin(a),cos(a),0,0],[0,0,1,0],[0,0,0,1]];
function em_pol(m, r, a, z=0) = rfm_t(m, em_rz(a)*em_tr([r,0,z]));             // maillage posé au rayon r, angle a
function em_cong(a, p, b, R, n) = let(d1=rf_unit(p-a), d2=rf_unit(b-p), th=acos(max(-1,min(1,d1*d2))), t=min(R*tan(th/2), 0.49*norm(p-a), 0.49*norm(b-p)))
    [for (k=[0:n]) let(s=k/n) (1-s)*(1-s)*(p-d1*t) + 2*s*(1-s)*p + s*s*(p+d2*t)];
function em_xy(p) = [p[0], p[1]];
// profil fermé [r, z, congé]
function em_prof(P, n=4) = let(m=len(P)) [for (i=[0:m-1]) let(p=P[i]) each (len(p)<3 || p[2]<=0) ? [em_xy(p)] : em_cong(em_xy(P[(i+m-1)%m]), em_xy(p), em_xy(P[(i+1)%m]), p[2], n)];
function em_rev(P, n=144, k=4, a0=0, a1=360) = rfm_rev(em_prof(P, k), n, a0, a1);
// tôle d'épaisseur t suivant une ligne moyenne [r, z, congé]
function em_tole(P, t, n=3) = let(m=len(P), L=[for (i=[0:m-1]) let(p=P[i]) each (i==0||i==m-1||len(p)<3||p[2]<=0) ? [em_xy(p)] : em_cong(em_xy(P[i-1]), em_xy(p), em_xy(P[i+1]), p[2], n)], q=len(L),
    N=[for (i=[0:q-1]) let(d=rf_unit(L[min(i+1,q-1)]-L[max(i-1,0)])) [-d[1], d[0]]])
    concat([for (i=[0:q-1]) L[i]+N[i]*t/2], [for (i=[q-1:-1:0]) L[i]-N[i]*t/2]);
// révolution d'un profil qui varie avec l'angle : f(a) garde le même nombre de points
function em_tour(f, n) = let(s=rfm_aire(f(0))<0) rfm_loft([for (i=[0:n-1]) let(a=360*i/n, P=f(a), Q = s ? P : rfm_inv(P)) [for (p=Q) [p[0]*cos(a), p[0]*sin(a), p[1]]]], true);
function em_tore(R, w, z, n=120, s=10) = rfm_rev([for (i=[0:s-1]) [R+w*cos(360*i/s), z+w*sin(360*i/s)]], n);
function em_secteur(r0, r1, a0, a1, z0, z1, n=8) = rfm_loft([for (z=[z0,z1]) concat([for (i=[0:n]) let(a=a0+(a1-a0)*i/n) [r1*cos(a),r1*sin(a),z]], [for (i=[n:-1:0]) let(a=a0+(a1-a0)*i/n) [r0*cos(a),r0*sin(a),z]])]);
function em_an(n, f, z) = [for (i=[0:n-1]) let(a=360*i/n, r=f(a)) [r*cos(a), r*sin(a), z]];
// rivet à deux têtes bombées, de z0 à z1 hors tout
function em_rivet(r, rt, z0, z1, h=1.6, n=12) = rfm_rev([[0,z0],[rt*0.65,z0+h*0.15],[rt,z0+h*0.75],[rt,z0+h],[r,z0+h],[r,z1-h],[rt,z1-h],[rt,z1-h*0.75],[rt*0.65,z1-h*0.15],[0,z1]], n);
// vis à embase et empreinte six lobes, sous-tête en z = 0, tige vers -z
function em_vis(r, L, re, rt, h, pas=1.8) = let(C=function(q,z) em_an(24, function(a) q, z), S=function(z,k) em_an(24, function(a) rt*0.60*(1+0.13*cos(6*a))*k, z), nf=floor((L*0.52)/pas))
    rfm_loft(concat([C(r*0.72,-L), C(r*0.9,-L+1)], [for (i=[0:nf-1]) each [C(r,-L+1.2+i*pas), C(r*0.9,-L+1.2+(i+0.5)*pas)]],
        [C(r*0.96,-L+1.4+nf*pas), C(r*0.96,0), C(re,0), C(re,1.1), C(re-0.6,1.7), C(rt,1.9), C(rt,h-0.7), C(rt-0.7,h), S(h,1.05), S(h-0.5,1), S(h*0.42,1)]));

// ============================================================ VOLANT MOTEUR BIMASSE
// masse primaire : tôle emboutie, moyeu de roulement, canal des ressorts en arc
module embr_volant_primaire() em_ax() {
    difference() {
        rfm(em_rev(concat([[20.03,0,0.6],[47,0,1],[50,2.5,1.5],[126,2.5,8],[135.2,10,4],[135.2,31.4],[132.4,31.4],[132.4,EMBR_AX]],
            [for (a=[-15:-15:-150]) [EMBR_AR+EMBR_AC*cos(a), EMBR_AX+EMBR_AC*sin(a)]],
            [[107,12.6,1.2],[104,8,3],[54,8,2],[50,10,2],[44.5,10,1],[44.5,30,0.8],[40.5,30,0.8],[40.5,10,1],[20.03,10,0.6]]), 128, 2));
        for (k=[0:7]) at_polar(EMBR_VR, k*45+22.5, -1) cylinder(r=5.4, h=14, $fn=24);
        for (k=[0:5]) at_polar(78, k*60, -1) cylinder(r=7.5, h=14, $fn=28);
        for (k=[0:5]) at_polar(94, k*60+30, -1) cylinder(r=4, h=14, $fn=20);
    }
}
module embr_volant_butees() em(rfm_j([for (a=[90,270]) em_secteur(110, 130, a-4.6, a+4.6, 7.6, 16)]));          // butées embouties des ressorts
// couronne de démarreur : 130 dents, chanfreins d'engrènement
module embr_couronne() let(N=130, p=360/N) let(C=function(z,h) [for (i=[0:N-1], q=[[-0.30,139.5],[-0.19,139.5+(h-139.5)*0.5],[-0.11,h],[0.11,h],[0.19,139.5+(h-139.5)*0.5],[0.30,139.5]]) let(a=(i+q[0])*p) [q[1]*cos(a),q[1]*sin(a),z]], A=function(z) [for (v=C(z,144.4)) let(n=norm([v[0],v[1]])) [v[0]*135.22/n, v[1]*135.22/n, z]])
    em(rfm_loft([C(6,142.8), C(7.6,144.4), C(16.6,144.4), C(17.5,143.4), A(17.5), A(6)], true));
// ressorts en arc, seulement guidés par le canal
module embr_volant_ressorts() em(rfm_j([for (a=[97,277]) let(n=31*13) rfm_tube([for (i=[0:n]) let(t=i/n, b=a+166*t, ph=360*31*t, r=EMBR_AR+9.3*cos(ph)) [r*cos(b), r*sin(b), EMBR_AX+9.3*sin(ph)]], 2.5, 0, 12, 0.3)]));
// flasque : tôle rivetée à la masse secondaire, deux ailes entre les ressorts
module embr_volant_flasque() em_ax() translate([0,0,17]) linear_extrude(height=4) difference() {
    offset(r=3) offset(delta=-3) union() { circle(103, $fn=144); for (a=[90,270]) arc2d(90, 130, a-4.5, a+4.5, 6); }
    circle(61.3, $fn=96);
    for (k=[0:7]) rotate(k*45) translate([85,0]) circle(7.5, $fn=28);
}
module embr_volant_couvercle() em(rfm_j(concat([rfm_rev(em_tole([[135,32.7],[109,32.7,6],[101,25,5],[91,25]], 2.4, 3), 120)],
    [for (a=[90,270]) em_secteur(111, 130, a-4.6, a+4.6, 22.2, 31.8)])));
// masse secondaire en fonte : voile ajouré pour passer les vis de volant, portée du mécanisme
module embr_volant_secondaire() em_ax() difference() {
    rfm(em_rev([[18.5,32.6,1],[55.5,32.6,0.6],[55.5,27.2],[58,27.2],[58,15,0.5],[61.2,15,0.5],[61.2,21.02],[73,21.02,1.5],[75,35.4,3],[136,35.4,1.5],[138,37.5,1],[138,52.6,1],[136.4,54.2,0.5],
        [120.5,54.2,0.5],[119.6,52,0.4],[74,52,0.8],[72.4,42.2,1.5],[58,41,4],[54,38.6,4],[18.5,38.6,1]], 128, 2));
    for (k=[0:7]) at_polar(EMBR_VR, k*45+22.5, 30) cylinder(r=8.6, h=14, $fn=36);                                // passage des vis de volant
    for (k=[0:7]) rotate(k*45) translate([46.5,0,30]) linear_extrude(height=14) rrect(9, 21, 4.4);               // ajours
    for (k=[0:5]) at_polar(EMBR_MR, k*60, 34) cylinder(r=4.05, h=24, $fn=16);                                    // taraudages M8
    for (k=[0:2]) rotate(k*120+42) translate([137,0,34]) linear_extrude(height=24) rrect(7, 16, 3);              // encoches de ventilation
}
module embr_volant_face() em(rfm_rev([[74.9,51.99],[118.4,51.99],[118.8,52.3],[74.5,52.3]], 144));
module embr_volant_rivets() em(rfm_j(concat([for (k=[0:7]) em_pol(em_rivet(3, 4.8, 15.2, 44, 1.8), 66.9, k*45+22.5)],
    [for (k=[0:2]) em_pol(rfm_rev(em_prof([[0,40],[3.95,40],[3.95,61,1.2],[0,61]]), 24), EMBR_MR, k*120+90)])));       // rivets du flasque, pions de centrage du mécanisme
module embr_volant_roulement() em(rfm_j([em_rev([[44.55,17,0.4],[48.4,17,0.4],[48.4,27,0.4],[44.55,27,0.4]],72,1), em_rev([[54.2,17,0.4],[57.95,17,0.4],[57.95,27,0.4],[54.2,27,0.4]],72,1)]));
module embr_volant_roulement_joint() em(em_rev([[48.45,17.5],[54.15,17.5],[54.15,26.4,0.3],[52,26,0.5],[50.5,26,0.5],[48.45,26.4,0.3]], 72, 2));
module embr_vis_volant() em(rfm_j([for (k=[0:7]) em_pol(em_vis(4.95, 22, 7.6, 6.6, 8.4), EMBR_VR, k*45+22.5, 10.02)]));
module embr_vis_volant_frein() em(rfm_j([for (k=[0:7]) em_pol(rfm_rev([[4.3,-17],[5,-16.4],[5,-9.6],[4.3,-9]], 24), EMBR_VR, k*45+22.5, 10)]));

// ============================================================ DISQUE D'EMBRAYAGE
module embr_garniture2d(rain, tete) difference() {
    circle(107.5, $fn=144); circle(75, $fn=144);
    if (rain) for (k=[0:23]) rotate(k*15) translate([91,0]) square([40, 1.3], center=true);
    for (k=[0:11], s=[-1,1]) let(g=(s==tete)) { rotate(k*30+7.5*s) translate([83.5,0]) circle(g ? 4 : 2.9, $fn=14); rotate(k*30-7.5*s) translate([99,0]) circle(g ? 4 : 2.9, $fn=14); }
}
module embr_disque_garnitures() em_ax() {
    translate([0,0,53.4]) linear_extrude(height=2.2) embr_garniture2d(false, 1);     translate([0,0,52.4]) linear_extrude(height=1) embr_garniture2d(true, 1);
    translate([0,0,57.2]) linear_extrude(height=2.2) embr_garniture2d(false, -1);    translate([0,0,59.4]) linear_extrude(height=1) embr_garniture2d(true, -1);
}
module embr_disque_rivets() em(rfm_j([for (k=[0:11], s=[-1,1], q=[[83.5,7.5*s],[99,-7.5*s]]) let(h = s>0 ? [54, 57.6] : [55.2, 58.8], t=[[0,h[0]+0.4],[s>0?3.7:2.7,h[0]],[s>0?3.7:2.7,h[0]+0.7],[2,h[0]+0.9],[s>0?2.7:3.7,h[1]-0.7],[s>0?2.7:3.7,h[1]],[0,h[1]-0.4]])
    em_pol(rfm_rev(t, 10), q[0], k*30+q[1])]));
// tôle progressive : 12 palettes ondulées prises entre les garnitures
function em_palette(c) = rfm_loft([for (l=[[56.5,8.2,0],[66,8.2,0],[71,9.6,0.2],[76,13.4,1],[92,14,1],[107.2,14,1]]) let(n=14, f=function(i,s) let(u=2*i/n-1, a=c+u*l[1]) [l[0]*cos(a), l[0]*sin(a), EMBR_DM+0.46*l[2]*sin(u*540)+s*0.3])
    concat([for (i=[0:n]) f(i,-1)], [for (i=[n:-1:0]) f(i,1)])]);
module embr_disque_progressive() em(rfm_j([for (k=[0:11]) em_palette(k*30)]));
// tôles de guidage embouties, fenêtres à lèvres autour des ressorts, rivets sur les palettes
module embr_disque_toles() em_ax() {
    for (s=[-1,1]) difference() {
        rfm(rfm_rev(em_tole([[70,EMBR_DM+s*1.02],[57,EMBR_DM+s*1.02,3],[52,EMBR_DM+s*6,3],[27,EMBR_DM+s*6,2],[25,EMBR_DM+s*7.6]], 1.4, 2), 90));
        for (k=[0:5]) rotate(k*60+30) translate([40,0,EMBR_DM+s*6-5]) linear_extrude(height=10) rrect(12.8, 28.6, 1.6);
        for (k=[0:5]) rotate(k*60) translate([41,0,EMBR_DM+s*6-5]) cylinder(r=3.4, h=10, $fn=24);
    }
    rfm(rfm_j(concat([for (k=[0:5], s=[-1,1], t=[-1,1]) let(L=[for (b=[42:6.6:62]) b], A=[for (b=L) [40+t*9.9*cos(b), EMBR_DM+s*9.9*sin(b)]], B=[for (b=L) [40+t*8.7*cos(b), EMBR_DM+s*8.7*sin(b)]], P=rfm_ccw(concat(A, rfm_inv(B))))
            rfm_t(rfm_loft([for (y=[13,-13]) [for (p=P) [p[0], y*(1), p[1]]]]), em_rz(k*60+30))],
        [for (k=[0:11]) em_pol(em_rivet(2.6, 4.4, EMBR_DM-3.1, EMBR_DM+3.1, 1.4), 62.6, k*30)])));
}
// moyeu : le long bout cannelé est côté boîte
function em_cann(k, z, d=0) = em_an(EMBR_NC*6, function(a) let(u=(a*EMBR_NC/360)%1) d + 11.9 + 0.75*max(-1,min(1,1.9*cos(360*u))), z);
module embr_disque_moyeu() em_ax() {
    rfm(let(C=function(r,z) em_an(EMBR_NC*6, function(a) r, z)) rfm_loft([C(15.6,47), C(16.6,48), C(16.6,53), C(18.5,54.9), C(18.5,58), C(16.6,60), C(16.6,75), C(15.6,76), C(13.6,76), em_cann(1,75), em_cann(1,48), C(13.6,47)], true));
    translate([0,0,EMBR_DM-1.6]) linear_extrude(height=3.2) difference() {
        circle(48.6, $fn=96); circle(17.4, $fn=48);
        for (k=[0:5]) rotate(k*60+30) translate([43,0]) offset(r=1.5) square([17.4, 25.8], center=true);
    }
}
module embr_disque_bague() em(rfm_j([em_rev([[16.8,63.3,0.4],[26,63.3,0.4],[24,66,0.8],[16.8,66,0.4]],48,1), em_rev([[16.8,46.9,0.4],[24,46.9,0.8],[26,49.5,0.4],[16.8,49.5,0.4]],48,1)]));
module embr_disque_ressorts() em(rfm_j([for (k=[0:5]) rfm_t(rfm_helice(6.5,6.5,1.75,5.5,28,13,12), em_rz(k*60+30)*rfm_o([40,-14,EMBR_DM],[0,1,0],[1,0,0]))]));

// ============================================================ MÉCANISME D'EMBRAYAGE
// diaphragme : couronne élastique au rayon 82 à 107, appui du couvercle au rayon 94, cordon du plateau au rayon 106
function em_diaz(r) = r > 82 ? 76.5 + (107-r)*0.06 : r > 34 ? 78 + (82-r)*0.28 : r > 29 ? 91.44 + (34-r)*0.24 : 92.64 - (29-r)*0.05;
module embr_mecanisme_diaphragme() em_ax() difference() {
    rfm(rfm_rev(em_tole([for (r=[107.5,82,76,34,29,23.5]) [r, em_diaz(r), r==82?14:r==34?5:0]], 2.6), 144));
    for (k=[0:17]) rotate(k*20) translate([0,0,70]) linear_extrude(height=30) { hull() { translate([20,0]) circle(1.35, $fn=12); translate([86,0]) circle(0.95, $fn=12); } translate([89.5,0]) circle(4.1, $fn=16); }
}
// couvercle en tôle emboutie : pattes de fixation aux six vis, paroi galbée, dessus nervuré entre les rivets
function em_couv(a) = let(b=0.5-0.5*cos(6*a), c=0.5-0.5*cos(9*a)) em_tole([[136.6-3.4*b,55.6],[118+1.2*b,55.6,3],[115+2.6*b,78+c,7],[103,83+2*c,9],[85.4,83+2*c,3],[83.4,87.4+c]], 2.8, 3);
module embr_mecanisme_couvercle() em_ax() difference() {
    rfm(em_tour(function(a) em_couv(a), 144));
    for (k=[0:5]) at_polar(EMBR_MR, k*60, 50) cylinder(r=4.4, h=12, $fn=24);
    for (k=[0:2]) at_polar(EMBR_MR, k*120+90, 50) cylinder(r=4.05, h=12, $fn=24);
    for (k=[0:2]) rotate(k*120+30) translate([105,0,66.4]) rotate([0,90,0]) linear_extrude(height=20) rrect(15, 46, 4);     // passage des languettes et des oreilles
    for (k=[0:2]) rotate(k*120+90) translate([105,0,67.5]) rotate([0,90,0]) linear_extrude(height=20) rrect(13, 36, 4);     // ventilation
    for (k=[0:5]) at_polar(EMBR_MR-1, k*60+13, 50) cylinder(r=2.6, h=12, $fn=18);                                          // équilibrage
}
EMBR_LA = 9.2;       // demi-angle entre les deux rivets d'une languette
module embr_mecanisme_rivets() em(rfm_j(concat([for (k=[0:8]) em_pol(em_rivet(2.7, 4.9, 73.4, 86.4, 1.9, 16), 89.5, k*40)],
    [em_tore(94.2, 1.4, em_diaz(94.2)+2.72, 72, 6), em_tore(94.2, 1.4, em_diaz(94.2)-2.72, 72, 6)],
    [for (k=[0:2], q=[[-EMBR_LA,52.6+1.65,61],[EMBR_LA,59.2,70.4]]) em_pol(em_rivet(2.6, 4.3, q[1], q[2], 1.6), 126, k*120+30+q[0])])));
// languettes tangentielles : paquet de trois lames, du couvercle à l'oreille du plateau
module embr_mecanisme_languettes() em(rfm_j([for (k=[0:2], i=[0:2]) let(p0=126*[cos(EMBR_LA),-sin(EMBR_LA)], p1=126*[cos(EMBR_LA),sin(EMBR_LA)], z=i*0.62, w=[0,(p1-p0)[1]])
    rfm_t(rfm_ruban([[p0[0],p0[1]-6.5,57.35+z],[p0[0],p0[1]+4,57.35+z],[p0[0],p0[1]+9,57.7+z],[p0[0],p1[1]-9,60.55+z],[p0[0],p1[1]-4,60.9+z],[p0[0],p1[1]+6.5,60.9+z]], [1,0,0], 11, 0.56), em_rz(k*120+30))]));
module embr_mecanisme_plateau() em(rfm_j(concat([em_rev([[74,60.4,1],[111,60.4,1],[111,70.6,2],[108.6,71.4,1],[107.6,75.1,1],[104.4,75.1,1],[103,71,1.5],[80,71,2.5],[74,67.5,2]], 144, 2)],
    [for (k=[0:2]) em_pol(rfm_box(26, 15, 62.6, 68.8, 5.5, 0.8, 1.2, 4, 2), 119, k*120+30+EMBR_LA)])));
module embr_vis_mecanisme() em(rfm_j([for (k=[0:5]) em_pol(em_vis(3.98, 16, 7.4, 5.9, 7), EMBR_MR, k*60, 57.02)]));

// ============================================================ BUTÉE HYDRAULIQUE CONCENTRIQUE
EMBR_BA = [30, 150, 270];                                                        // oreilles de fixation
module embr_butee_corps() em(rfm_j(concat([
    em_rev([[20.2,111,0.6],[23.4,111,0.6],[23.4,127],[33,127],[33,121.5,0.8],[41,121.5,2],[41.6,147,3],[45,153,2],[45,160,0.6],[20.2,160,0.6]], 72, 2),
    rfm_anneau(rfm_lobe(45, 65, EMBR_BA, 13, 84), 22, 153, 160, 1.2),
    rfm_tube(rf_chemin([[0,36,141],[0,EMBR_A[2],141],[0,EMBR_A[2],EMBR_A[0]-8]], 15), 7, 0, 22, 1),                 // bras moulé et coude
    rfm_t(em_rev([[4.2,-20,0.5],[9.6,-20,1],[10.4,-16,1],[10.4,-3,1],[9.4,0,1],[4.2,0,0.5]], 40, 3), em_tr([0,EMBR_A[2],EMBR_A[0]])),
    rfm_t(rfm_loft([for (l=[[34,15,1],[60,11,0.9],[158,7.5,0.8]]) [for (p=rfm_rr(3.4, 2*l[1], 1.2, 3)) [p[0], p[1], l[0]]]]), [[1,0,0,0],[0,0,1,0],[0,-1,0,141],[0,0,0,1]]),   // nervure du bras
    rfm_t(em_rev([[0,0],[6.4,0],[6.4,11,1],[0,11]], 28, 3), rfm_o([0,EMBR_A[2]+3,146],[0,1,0]))],
    [for (k=[0:17]) if (abs((k*20+10)-90) > 14) em_pol(rfm_box(5, 2.6, 125, 154, 0.9, 1, 0.3, 1, 1), 42.2, k*20+10)])));
module embr_butee_vis() em(rfm_j([for (a=EMBR_BA) rfm_t(em_vis(2.95, 18, 6.6, 5, 5.6, 1), em_rz(a)*em_tr([57,0,153])*[[1,0,0,0],[0,-1,0,0],[0,0,-1,0],[0,0,0,1]])]));
module embr_butee_purge() em(rfm_t(rfm_j([rfm_rev([[0,10.5],[4.6,10.5],[4.6,16],[4,16.6],[0,16.6]], 6), em_rev([[0,16],[2.6,16],[2.6,18],[3.4,19.5,0.5],[2.6,23,0.5],[0,23]], 20, 2)]), rfm_o([0,EMBR_A[2]+3,146],[0,1,0])));
module embr_butee_agrafe() em(rfm_t(rfm_j([em_tore(10.7, 0.9, -9.5, 40, 8), rfm_cyl([10.4,-6,-9.5],[15,-6,-9.5],0.9,8), rfm_cyl([10.4,6,-9.5],[15,6,-9.5],0.9,8)]), em_tr([0,EMBR_A[2],EMBR_A[0]])));
// roulement : la bague avant tourne avec les doigts du diaphragme
module embr_butee_roulement() em(rfm_j([
    em_rev([[25.4,98,0.8],[27,94.05,1.6],[33,94.05,1.8],[35,98.5,1],[35,104],[25.4,104]], 72, 2),
    em_rev([[35.8,97.4,0.5],[39.6,97.4,1.8],[40.6,108,0.8],[25.6,108,0.4],[25.6,104.6,0.4],[35.8,104.6]], 72, 2)]));
module embr_butee_joint() em(em_rev([[34.6,98.6],[36.2,98.6],[36.2,103],[34.6,103]], 72, 1));
module embr_butee_soufflet() let(n=25, f=function(t) 36.6+2.6*t+1.7*cos(360*5*t)) em(rfm_rev(concat([for (i=[0:n]) [f(i/n)+0.6, 108+13.4*i/n]], [for (i=[n:-1:0]) [f(i/n)-0.6, 108+13.4*i/n]]), 48));

// ============================================================ COMMANDE HYDRAULIQUE
EMBR_ME = rfm_o(EMBR_E, [0,1,0], [1,0,0]);                                       // émetteur : z local = +Y (vers la pédale), -y local = haut
module embr_emetteur() rfm(rfm_t(rfm_j(concat([
    em_rev([[4.2,0,0.5],[9,0,0.8],[9,16,1],[11,20,2],[14.6,24,2],[14.6,116.5],[17.4,117.5,1],[17.4,126,1],[12,126,0.5],[12,30],[4.2,26]], 40, 2),
    rfm_anneau(rfm_lobe(20, 35, [0,180], 26, 84), 14, 98, 104, 1),
    rfm_t(em_rev([[0,0],[6.4,0],[6.4,8,1],[4.4,10,1],[4.4,14],[5.4,15.4],[4.4,18.6],[5.4,20.4],[4.4,23.6],[5.4,25.4],[3.8,29],[0,29]], 22, 2), rfm_o([0,-11,44],[0,-0.94,-0.34]))],   // piquage vers le réservoir
    [for (z=[34,56,68,80,92]) rfm_t(em_rev([[14.2,0],[15.7,0.3,0.4],[15.7,2.1,0.4],[14.2,2.4]], 40, 1), em_tr([0,0,z]))],
    [for (k=[0:7]) em_pol(rfm_box(3, 1.8, 56, 100, 0.7, 0.4, 0.4, 1, 1), 15, k*45+22.5)])), EMBR_ME));
module embr_emetteur_inserts() rfm(rfm_t(rfm_j([for (s=[-1,1]) rfm_t(em_rev([[3.4,97.6,0.3],[5.4,97.6,0.3],[5.4,104.4,0.3],[3.4,104.4,0.3]], 28, 2), em_tr([s*27,0,0]))]), EMBR_ME));
module embr_emetteur_tige() rfm(rfm_t(rfm_j([em_rev([[0,116],[3.9,116],[3.9,170,1.5],[3,174],[0,174]], 24, 3),
    rfm_rev([for (i=[0:12]) let(a=-90+180*i/12) [6.8*cos(a)*(i==0||i==12?0:1), 178+6.8*sin(a)]], 24)]), EMBR_ME));
module embr_emetteur_cage() rfm(rfm_t(rfm_j([em_rev([[7,174,0.5],[9.4,174,1.2],[9.4,183,1.2],[7,183,0.5]], 36, 3), rfm_box(26, 12, 183.2, 186.4, 2, 0.5, 0.5, 3, 2)]), EMBR_ME));      // cage de rotule à clipser sur la pédale
module embr_emetteur_soufflet() let(n=25, f=function(t) 15.4-9.4*t+1.5*cos(360*5*t)) rfm(rfm_t(rfm_rev(concat([for (i=[0:n]) [f(i/n)+0.55, 126+26*i/n]], [for (i=[n:-1:0]) [max(4.1,f(i/n)-0.55), 126+26*i/n]]), 28), EMBR_ME));
// conduite : tubes rigides dans l'axe des deux embouts, flexible serti entre les deux
EMBR_F0 = [228, 0, EMBR_A[2]];  EMBR_F1 = [EMBR_E[0], 4, EMBR_E[2]];
module embr_conduite() rfm(rfm_j([rfm_tube([EMBR_A-[7.9,0,0], EMBR_F0+[6,0,0]], 3.1, 0, 20, 0.4), rfm_tube([EMBR_F1-[0,6,0], EMBR_E+[0,14,0]], 3.1, 0, 20, 0.4),
    rfm_t(em_rev([[3,0.2,0.3],[6.8,0.2,0.5],[6.8,5,0.6],[3,5,0.3]], 6, 2), rfm_o(EMBR_A,[1,0,0])), rfm_t(em_rev([[3,0.2,0.3],[6.8,0.2,0.5],[6.8,5,0.6],[3,5,0.3]], 6, 2), rfm_o(EMBR_E,[0,-1,0]))]));
module embr_conduite_sertis() let(S=em_rev([[3,0,0.4],[6,0,1],[8.2,3,1],[8.2,8,0.6],[7.5,9,0.6],[7.5,10.5,0.6],[8.2,11.5,0.6],[8.2,14,0.6],[7.5,15,0.6],[7.5,16.5,0.6],[8.2,17.5,0.6],[8.2,22,0.8],[3,22]], 28, 1))
    rfm(rfm_j([rfm_t(S, rfm_o(EMBR_F0-[2,0,0],[1,0,0])), rfm_t(S, rfm_o(EMBR_F1+[0,2,0],[0,-1,0]))]));
module embr_flexible() rfm(rfm_tube(rf_chemin([EMBR_F0+[2,0,0], EMBR_F0+[36,0,0], [EMBR_E[0],-62,EMBR_A[2]+12], [EMBR_E[0],-62,EMBR_E[2]], EMBR_F1-[0,2,0]], 25, 7), 6.3, 0, 22, 0.6));

// ============================================================ OUTIL DE CENTRAGE (variante, remplace l'arbre pendant le montage)
module embr_outil_centrage() em(rfm_j([
    rfm_loft(concat([for (l=[[6.6,-9],[8.3,-7],[8.3,14],[10.4,18],[10.4,44]]) em_an(132, function(a) l[0], l[1])], [em_cann(1,47,-0.25), em_cann(1,79,-0.25)],
        [for (l=[[14,81],[14,86],[10,90],[10,96],[15.5,100]]) em_an(132, function(a) l[0], l[1])],
        [for (l=[[0,102],[1,104],[1,150],[0,153]]) em_an(132, function(a) 15.8-0.9*l[0]*(0.5+0.5*cos(10*a)), l[1])], [em_an(132, function(a) 14, 155), em_an(132, function(a) 4, 155.6)]))]));

// ============================================================ CONTEXTE
// bout de vilebrequin de embiellage.scad : bride, centrage, taraudages, bague pilote
module embr_ctx_vilebrequin() em_ax() difference() {
    rfm(em_rev([[8.7,-34,0.5],[43.8,-34,1],[43.8,-1.5,1],[42.6,0,0.6],[20,0],[20,4.6,0.8],[8.7,4.6,0.5]], 72, 2));
    for (k=[0:7]) at_polar(EMBR_VR, k*45+22.5, -15.5) cylinder(r=5.05, h=20, $fn=16);
}
// arbre primaire et tube-guide de la butée
module embr_ctx_arbre() em_ax() rfm(rfm_j([rfm_loft(concat([for (l=[[7.4,-8],[8.4,-7],[8.4,22],[10.6,26],[10.6,44]]) em_an(132, function(a) l[0], l[1])], [em_cann(1,46,-0.3), em_cann(1,86,-0.3)], [for (l=[[11,88],[11,120],[13.5,124],[13.5,196],[12.5,197]]) em_an(132, function(a) l[0], l[1])])),
    em_rev([[15.4,104,0.6],[19.9,104,0.8],[19.9,160.3],[34,160.3,0.8],[34,164,0.8],[15.4,164]], 72, 2)]));
// cloche en demi-coupe, côté arrière
module embr_ctx_cloche() em(em_rev([[153,-6,1],[176,-6,2],[176,4,3],[162,8,5],[160,62,20],[142,130,16],[112,168,12],[34.4,168],[34.4,160.4],[108,160.4,12],[135,126,16],[153,62,20]], 48, 3, -62, 82));
