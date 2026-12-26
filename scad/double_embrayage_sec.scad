// Thème DOUBLE EMBRAYAGE À SEC : boîte à double embrayage des petits moteurs, montage à deux disques garnis de part et d'autre d'un plateau central.
// Repère : axe des arbres = X (moteur vers -X, boîte vers +X), Z vers le haut. Origine : face d'appui du volant sur la bride du vilebrequin.
// Pièces de révolution : repère local z = +X, x = +Y, y = +Z (module em_ax) ; angle 90 = vers le haut.
// Embrayage, volant et cloche ouverts d'un secteur (DS_A0 à DS_A1), tourné vers -Y : la face de coupe verticale se lit comme un dessin en coupe.
// Teintes communes avec boite_double_embrayage : orange = K1, arbre plein, rapports impairs ; carmin = K2, arbre creux, rapports pairs.
// Du moteur vers la boîte : volant, entraîneur, plateau K1, disque K1, plateau central, disque K2, plateau K2, ressort K2, couvercle, ressort K1, butées, leviers.
include <embrayage.scad>
use <hybride_commun.scad>
use <moteur_electrique.scad>

DS_A0 = 90;  DS_A1 = 175;                              // secteur ouvert
DS_T  = [78, 198, 318];                                // tirants de K1
DS_ND = 60;                                            // dents volant / embrayage
DS_RP = 88;  DS_RV = 108;                              // rayons : rotule de levier, poussoir de commande
DS_L  = [[75, 255], [105, 285]];                       // [angle rotule, angle poussoir] pour K1 et K2

module ds_rev(P, k=3, fn=120) rotate([0,0,DS_A1]) rotate_extrude(angle=360-DS_A1+DS_A0, $fn=fn) polygon(em_prof(P, k));
module ds_tole(P, t, fn=120) rotate([0,0,DS_A1]) rotate_extrude(angle=360-DS_A1+DS_A0, $fn=fn) polygon(em_tole(P, t, 3));
module ds_tour(P, k=3, fn=96) rotate_extrude($fn=fn) polygon(em_prof(P, k));       // révolution entière
module ds_coupe(z0=-20, z1=180) difference() { children(); translate([0,0,z0]) linear_extrude(height=z1-z0) arc2d(0, 220, DS_A0, DS_A1, 6); }
function ds_reste(a, d=0) = let(b=(a%360+360)%360) b < DS_A0-d || b > DS_A1+d;                      // vrai hors du secteur ouvert
module ds_pol(r, A, z=0) for (a=A) if (ds_reste(a, 3)) at_polar(r, a, z) children();
function ds_dents(n, rb, rt, hb, ht, ph=0) = [for (i=[0:n-1], q=[[-hb,rb],[-ht,rt],[ht,rt],[hb,rb]]) let(a=(i+ph+q[0])*360/n) q[1]*[cos(a),sin(a)]];
module ds_garniture(z, r0=80, r1=110) translate([0,0,z]) linear_extrude(height=2.85, convexity=8) difference() {
    circle(r1, $fn=120); circle(r0, $fn=96); arc2d(0, 130, DS_A0, DS_A1, 8);
    for (k=[0:17]) rotate(k*20+5) translate([95,0]) rotate(12) square([44, 1.5], center=true);
    for (k=[0:17]) rotate(k*20+15) { translate([87,0]) circle(2.6, $fn=12); translate([103,0]) circle(2.6, $fn=12); }
}
module ds_cale(r0, r1, h, n) linear_extrude(height=h, convexity=4) difference() { circle(r1, $fn=72); circle(r0, $fn=72); for (k=[0:n-1]) rotate(k*360/n) translate([r1,0]) rrect(4, 5, 1); }
// bague à rampes : le rattrapage d'usure la fait tourner, elle prend de la hauteur
module ds_rampe(r0, r1, z0, h) ds_coupe() union() {
    translate([0,0,z0]) linear_extrude(height=h*0.45) difference() { circle(r1, $fn=96); circle(r0, $fn=96); }
    for (k=[0:11]) hull() { rotate(k*30) translate([r0+0.6,0,z0+h*0.4]) cube([r1-r0-1.2, 0.8, 0.1]); rotate(k*30+22) translate([r0+0.6,0,z0+h*0.4]) cube([r1-r0-1.2, 1.6, h*0.6]); }
}
module ds_diaphragme(P, r0, r1, n, t=2.2) ds_coupe() difference() {
    ds_tour(em_tole(P, t, 3), 0);
    for (k=[0:n-1]) rotate(k*360/n) translate([0,0,80]) linear_extrude(height=60) { hull() { translate([r0-6,0]) circle(1.2, $fn=10); translate([r1,0]) circle(1.2, $fn=10); } translate([r1,0]) circle(3.4, $fn=16); }
}

// ================================================================ VOLANT BIMASSE à denture intérieure
module ds_volant_primaire() em_ax() ds_coupe() difference() {
    ds_tour(concat([[20.03,0,0.6],[47,0,1],[50,2.5,1.5],[126,2.5,8],[135.2,10,4],[135.2,31.4],[132.4,31.4],[132.4,EMBR_AX]],
        [for (a=[-15:-15:-150]) [EMBR_AR+EMBR_AC*cos(a), EMBR_AX+EMBR_AC*sin(a)]], [[107,12.6,1.2],[104,8,3],[54,8,2],[50,10,2],[20.03,10,0.6]]), 2, 128);
    for (k=[0:7]) at_polar(EMBR_VR, k*45+22.5, -1) cylinder(r=5.4, h=14, $fn=24);
    for (k=[0:5]) at_polar(78, k*60, -1) cylinder(r=7.5, h=14, $fn=28);
}
module ds_volant_couronne() ds_coupe2() embr_couronne();
module ds_coupe2() difference() { children(); em_ax() translate([0,0,-20]) linear_extrude(height=200) arc2d(0, 220, DS_A0, DS_A1, 6); }
module ds_volant_ressorts() em(rfm_j([for (q=[[277,166],[180,83]]) let(s=round(q[1]*31/166), n=s*11) rfm_tube([for (i=[0:n]) let(t=i/n, b=q[0]+q[1]*t, p=360*s*t, r=EMBR_AR+9.2*cos(p)) [r*cos(b), r*sin(b), EMBR_AX+9.2*sin(p)]], 2.4, 0, 8, 0.3)]));
module ds_volant_flasque() em_ax() translate([0,0,17]) linear_extrude(height=4, convexity=8) difference() {
    offset(r=3) offset(delta=-3) union() { circle(103.5, $fn=144); arc2d(90, 130, 265.5, 274.5, 6); }
    polygon(ds_dents(DS_ND, 93, 89, 0.29, 0.17, 0.5)); arc2d(0, 220, DS_A0, DS_A1, 8);
}
module ds_volant_anneau() em_ax() translate([0,0,21.2]) linear_extrude(height=2, convexity=8) difference() {
    union() { circle(98, $fn=120); for (a=[30, 240, 320]) arc2d(90, 102.5, a-7, a+7, 6); }
    polygon(ds_dents(DS_ND, 93, 89, 0.29, 0.17, 0.5)); arc2d(0, 220, DS_A0, DS_A1, 8);
    for (a=[0, 60, 215, 270, 345]) arc2d(94.6, 96.4, a-9, a+9, 8);
}
module ds_volant_anneau_ressorts() em_ax() for (a=[0, 60, 215, 270, 345]) rotate(a) translate([95.5,-8,24.6]) rotate([-90,0,0]) ressort(1.4, 0.4, 9, 16, 12, 5);
module ds_volant_couvercle() em_ax() ds_tole([[135,32.7],[109,32.7,4],[105,28,2]], 2.4);
module ds_volant_vis() em_ax() for (k=[0:7]) let(a=k*45+22.5) if (ds_reste(a, 3)) at_polar(EMBR_VR, a, 0) rfm(em_vis2());
function em_vis2() = rfm_t(em_vis(4.95, 22, 7.6, 6.6, 8.4), em_tr([0,0,10.02]));
module hyc_pil() { mel_bague(7.9, 8.65, 11); for (k=[0:11]) rotate(k*30) translate([7.75,0,1]) cylinder(r=0.32, h=9, $fn=8); }
module ds_pilote() em_ax() { translate([0,0,-7]) hyc_pil(); }

// ================================================================ DOUBLE EMBRAYAGE
module ds_entraineur() em_ax() {
    difference() { ds_tole([[86.7,15],[86.7,37,3],[123.8,37,6],[123.8,61.5,2.5],[137,61.5]], 2.4);
        for (k=[0:8]) rotate(k*40+18) translate([110,0,50]) rotate([0,90,0]) linear_extrude(height=20) rrect(12, 42, 4);
        for (k=[0:11]) rotate(k*30+15) translate([104,0,30]) linear_extrude(height=14) rrect(12, 24, 4); }
    translate([0,0,15]) linear_extrude(height=10, convexity=8) difference() { polygon(ds_dents(DS_ND, 87.8, 92, 0.27, 0.16)); circle(87.4, $fn=120); arc2d(0, 220, DS_A0, DS_A1, 8); }
}
module ds_plateau_k1() em_ax() { ds_rev([[77,46,2],[84,43,2],[109,43,2],[111,45,1],[111,54.5,0.8],[77,54.5,0.8]]);
    ds_coupe() for (a=DS_T) rotate(a) translate([0,0,44]) linear_extrude(height=6) arc2d(108, 117, -8, 8, 6); }
module ds_tirants() em_ax() ds_coupe() for (a=DS_T) rotate(a) { translate([0,0,43.4]) linear_extrude(height=67.2) arc2d(116.6, 119.4, -9, 9, 8); for (s=[-5,5]) rotate(s) translate([114.6,0,47]) rotate([0,90,0]) cylinder(r=2.4, h=6.2, $fn=14); }
module ds_disque(z, q) em_ax() { ds_tole(q, 1.4); ds_coupe() for (k=[0:17]) rotate(k*20+15) for (r=[87,103]) translate([r,0,z+1.2]) cylinder(r=2.5, h=4.8, $fn=12); }
module ds_disque_k1_tole() { ds_disque(55.1, [[109,58.7],[72,58.7,4],[62,53,4],[41,53]]);
    em_ax() { ds_rev([[39.5,48.6],[42,48.6],[42,51.4],[39.5,51.4]], 1); translate([0,0,51.1]) linear_extrude(height=4.3, convexity=6) difference() { circle(42, $fn=96); polygon(ds_dents(30, 39.5, 36.6, 0.29, 0.18, 0.5)); arc2d(0, 220, DS_A0, DS_A1, 8); }
        ds_rev([[33,54.3],[39.8,54.3],[39.8,55.4],[33,55.4]], 1);
        ds_coupe() for (k=[0:9]) at_polar(53, k*36, 50.9) rcyl(3, 3.6, 0.8, 16); } }
module ds_disque_k1_garnitures() em_ax() { ds_garniture(55.1); ds_garniture(59.45); }
module ds_moyeu_k1() em_ax() ds_coupe() difference() { union() { translate([0,0,40]) rcyl(18.8, 16.6, 1); translate([0,0,51.2]) linear_extrude(height=3) polygon(ds_dents(30, 36, 39, 0.27, 0.16)); }
    translate([0,0,-1]) cylinder(r=30, h=40); translate([0,0,38]) hyc_cannelures(14.3, 30, 20, 0.15); for (k=[0:5]) at_polar(27.5, k*60+30, 45) cylinder(r=4.2, h=14, $fn=20); }
module ds_segment_moyeu() em_ax() translate([0,0,49.6]) linear_extrude(height=1.3) difference() { arc2d(35.2, 39.2, 180, 442, 48); }
module ds_circlip() em_ax() translate([0,0,60.3]) linear_extrude(height=1.6) difference() { union() { arc2d(18.9, 23.4, -68, 248, 48); for (a=[-68,248]) rotate(a) translate([22.4,0]) circle(2.6, $fn=20); } for (a=[-68,248]) rotate(a) translate([22.6,0]) circle(1.1, $fn=12); }
module ds_plateau_central() em_ax() ds_coupe() difference() {
    ds_tour([[40.05,62.2,0.6],[45,62.2,1],[47,66.5,2],[76,66.5,3],[78.5,62.9,0.8],[138,62.9,1.2],[138,75.1,1.2],[78.5,75.1,0.8],[76,71.5,3],[47,71.5,2],[45,76,1],[40.05,76,0.6]], 3, 128);
    for (a=DS_T) rotate(a) translate([0,0,55]) linear_extrude(height=30) arc2d(113, 122.4, -11.5, 11.5, 8);
    for (k=[0:9]) at_polar(61, k*36+12, 60) cylinder(r=6.5, h=20, $fn=24);
}
module ds_fixations() em_ax() ds_pol(131, [for (k=[0:8]) k*40+2]) rfm(em_rivet(3.4, 6, 58.2, 79.8, 2.1, 16));
module ds_roulement_central() em_ax() ds_coupe() translate([0,0,62.3]) hyc_billes(20.05, 40, 13.4);
module ds_disque_k2_tole() { ds_disque(75.7, [[109,79.3],[72,79.3,4],[62,82,4],[28,82]]);
    em_ax() ds_coupe() { difference() { translate([0,0,78]) rcyl(28.6, 17, 1); translate([0,0,77]) hyc_cannelures(21.9, 20, 24, 0.15); } for (k=[0:9]) at_polar(38, k*36, 80.2) rcyl(3, 3.6, 0.8, 16); translate([0,0,82.6]) difference() { cylinder(r=45, h=1.6, $fn=72); translate([0,0,-1]) cylinder(r=28, h=4); } } }
module ds_disque_k2_garnitures() em_ax() { ds_garniture(75.7); ds_garniture(80.05); }
module ds_plateau_k2() em_ax() ds_rev([[77,83.5,0.8],[111,83.5,0.8],[111,92,1],[109,95,2],[84,95,2],[77,92,2]]);
module ds_languettes_k2() em_ax() for (a=[20, 228, 345]) rotate(a) { translate([0,0,86]) linear_extrude(height=1.6) arc2d(109, 120.6, -11, 11, 8); translate([115,0,87.5]) rcyl(3, 2, 0.6, 14); }
module ds_rampe_k2() em_ax() ds_rampe(87, 95, 95.05, 3.5);
module ds_ressort_k2() em_ax() ds_diaphragme([[102,99.8],[80,99.8,14],[30,107.4,4],[26.6,107.4]], 26.6, 76, 18);
module ds_couvercle() em_ax() { difference() { ds_tole([[137,76.6],[124,76.6,3],[122.6,104,6],[99,104]], 2.8);
        for (a=DS_T) rotate(a) translate([0,0,90]) linear_extrude(height=30) arc2d(110, 121, -11.5, 11.5, 8);
        for (k=[0:8]) rotate(k*40+22) translate([110,0,89]) rotate([0,90,0]) linear_extrude(height=20) rrect(11, 40, 4); }
    ds_rev([for (i=[0:9]) [100.6+0.85*cos(36*i), 101.8+0.85*sin(36*i)]], 0); }
module ds_rampe_k1() em_ax() ds_rampe(100.5, 107.5, 105.45, 2.7);
module ds_ressort_k1() em_ax() ds_diaphragme([[113,109.35],[90,109.35,14],[42,118,4],[36.6,118]], 36.6, 88, 18, 2.4);
module ds_anneau_k1() em_ax() ds_coupe() difference() { ds_tour([[105,110.65,0.4],[121,110.65,0.4],[121,113.4,0.8],[105,113.4,0.8]], 2); for (k=[0:11]) rotate(k*30+18) translate([115.5,0,105]) cylinder(r=2.6, h=12, $fn=16); }

// ================================================================ BUTÉES, CALES, LEVIERS
module ds_butee_k2() em_ax() { ds_tour([[26,109.6,1],[31,108.7,1.2],[34.6,110.5,1],[34.6,114.2],[26,114.2]]); ds_tour([[25.6,115.2,0.4],[35,115.2,0.6],[35,120,0.8],[25.6,120,0.4]]); }
module ds_butee_k2_joint() em_ax() mel_bagz(27, 33.6, 114.15, 115.25);
module mel_bagz(a, b, z0, z1) translate([0,0,z0]) mel_bague(a, b, z1-z0);
module ds_cale_k2() em_ax() translate([0,0,120.1]) ds_cale(25.7, 34, 2.3, 8);
module ds_butee_k1() em_ax() { ds_tour([[38,121,1],[43,119.35,1.4],[54,121.4,1.4],[54,125],[38,125]]); ds_tour([[37.6,126,0.4],[55,126,0.8],[55,131,1],[37.6,131,0.4]]); }
module ds_butee_k1_joint() em_ax() mel_bagz(39.5, 53, 124.95, 126.05);
module ds_cale_k1() em_ax() translate([0,0,131.1]) ds_cale(38, 52, 2.2, 4);
module ds_pt(r, a) rotate(a) translate([r,0]) children();
module ds_levier2d(i, r) hull_chaine() { ds_pt(DS_RP, DS_L[i][0]) circle(10, $fn=32); circle(r, $fn=72); ds_pt(DS_RV, DS_L[i][1]) circle(9.5, $fn=32); }
module hull_chaine() { hull() { children(0); scale([0.72,0.72]) children(1); } hull() { scale([0.72,0.72]) children(1); children(2); } children(1); }
module ds_levier(i, r, r0, z, h) em_ax() translate([0,0,z]) difference() {
    union() { linear_extrude(height=h*0.5, convexity=6) offset(r=-4) offset(delta=4) ds_levier2d(i, r);
        translate([0,0,h*0.5-eps]) linear_extrude(height=h*0.5, convexity=6) difference() { offset(r=-4) offset(delta=4) ds_levier2d(i, r); offset(r=-3.4) offset(r=-4) offset(delta=4) ds_levier2d(i, r); }
        translate([0,0,h*0.5-eps]) for (q=[[DS_RP,0],[DS_RV,1]]) rotate(DS_L[i][q[1]]) translate([q[0],0,0]) cylinder(r=7.4, h=h*0.5, $fn=28);
        translate([0,0,h*0.5-eps]) mel_bague(r0, r0+4, h*0.5); }
    translate([0,0,-1]) cylinder(r=r0, h=h+2, $fn=72);
}
module ds_levier_k1() ds_levier(0, 57, 37, 133.4, 6.6);
module ds_levier_k2() { ds_levier(1, 40, 25.4, 142, 7); em_ax() ds_tour([[25.4,122.5,0.4],[34,122.5,0.6],[34,126,0.8],[29,127.5,1],[29,142.2],[25.4,142.2]]); }
module ds_guide() em_ax() difference() { union() { ds_tour([[23,112,0.4],[24.9,112,0.6],[24.9,156.5],[42,156.5,0.6],[42,160.3,0.6],[23,160.3,0.4]]); translate([0,0,156.5]) linear_extrude(height=3.8) for (s=[0,180]) rotate(s) hull() { translate([53,0]) circle(8, $fn=28); square([20,40], center=true); } }
    translate([0,0,100]) cylinder(r=23, h=70, $fn=72); for (s=[-53,53]) translate([s,0,150]) cylinder(r=3.6, h=20, $fn=20); }
module ds_guide_vis() em_ax() for (s=[-53,53]) translate([s,0,156.4]) mirror([0,0,1]) rfm(em_vis(3, 14, 6.6, 5, 5.4, 1));
module ds_rotule(i) em_ax() rotate(DS_L[i][0]) translate([DS_RP,0,0]) let(z = i == 0 ? 140.05 : 149.05) rfm(rfm_rev(concat([for (k=[0:10]) let(a=90-13*k) [7*cos(a)*(k==0?0:1), z+7-7*sin(a)]], [[5,158.4],[10,158.6],[10,160.35],[0,160.35]]), 32));

// ================================================================ COMMANDE
module ds_v(i) em_ax() rotate(DS_L[i][1]) translate([DS_RV,0,0]) children();
module ds_poussoir(i) ds_v(i) rfm(rfm_rev(let(z = i == 0 ? 140.05 : 149.05) [[0,z],[3,z+0.4],[5,z+2.4],[5,174],[0,174]], 28));
module ds_verins() for (i=[0,1]) ds_v(i) ds_tour([[5.2,163,0.4],[13,163,1],[13,205,0.4],[5.2,205,0.4]], 3, 40);
module ds_soufflets() for (i=[0,1]) ds_v(i) let(n=20, z0= i==0 ? 145 : 152.5) rfm(rfm_rev(concat([for (k=[0:n]) let(t=k/n) [6.6+4*t+1.1*cos(360*4*t), z0+(162.9-z0)*t]], [for (k=[n:-1:0]) let(t=k/n) [max(5.1, 5.6+4*t+1.1*cos(360*4*t)), z0+(162.9-z0)*t]]), 28));
module ds_bloc() em_ax() translate([0,-DS_RV,0]) { translate([0,-2,225]) rbox([122, 66, 40], 5); for (s=[-1,1], t=[-1,1]) translate([s*48, t*24, 244]) rcyl(6, 6, 1, 20); for (k=[-3:3]) translate([k*13,-36,212]) cube([3, 5, 28]); }
module ds_bloc_carte() em_ax() translate([0,-DS_RV,0]) { translate([0,-2,251]) rbox([104, 52, 13], 4); translate([0,-2,257]) { linear_extrude(height=15, convexity=6) difference() { rrect(46, 24, 5); rrect(41, 19, 3.5); } } }
// autre commande : levier tiré par une vis à billes et un moteur électrique, à l'extérieur du carter
module ds_elec_moteur() { translate([0,0,96]) rcyl(24, 56, 4, 48); translate([0,0,150]) rcyl(17, 8, 2, 40); translate([0,0,88]) linear_extrude(height=8) offset(r=6) square([62,30], center=true); translate([20,0,130]) rbox([26,20,24], 4); }
module ds_elec_vis() { translate([0,0,-40]) cylinder(r=5, h=130, $fn=28); for (k=[0:20]) translate([0,0,-36+5.4*k]) mel_bague(4.8, 6, 2.6); translate([0,0,8]) hex(17, 16); }
module ds_elec_base() rotate([90,0,90]) translate([0,0,-24]) linear_extrude(height=6, convexity=6) difference() { offset(r=5) square([46,122], center=true); offset(r=4) square([14,84], center=true); for (x=[-17,17], y=[-52,52]) translate([x,y]) circle(3.6, $fn=16); }
module ds_elec_galets() for (s=[-1,1]) { translate([0,s*17,16]) rotate([90,0,0]) translate([0,0,-5]) rcyl(8, 10, 1, 32); translate([0,s*9-4,16]) rotate([-90,0,0]) cylinder(r=3, h=8, $fn=16); }
module ds_elec_levier() translate([17,0,0]) rotate([90,0,90]) linear_extrude(height=7, convexity=6) difference() { union() { offset(r=-3) offset(delta=3) union() { translate([0,22]) square([48,112], center=true); translate([0,-46]) circle(42, $fn=60); } } translate([0,-60]) circle(27, $fn=60); translate([-27,-110]) square([54,50]); offset(r=3) translate([0,28]) square([12,62], center=true); }
module ds_elec_ressorts() for (s=[-1,1]) translate([23, s*16, 60]) rotate([0,90,0]) { ressort(6.4, 1.3, 6, 30, 16, 7); cylinder(r=3, h=36, $fn=16); translate([0,0,31]) hex(11, 5); }

// ================================================================ ARBRES, JOINTS, CLOCHE
module ds_arbre1() em_ax() { cylinderz(-8, 22, 7.4); translate([0,0,21.9]) cylinder(r1=7.4, r2=12, h=5, $fn=40); cylinderz(26.8, 38.1, 12); translate([0,0,38]) hyc_cannelures(14.3, 19, 20); cylinderz(56.9, 250, 12.6); }
module cylinderz(a, b, r) translate([0,0,a]) cylinder(r=r, h=b-a, $fn=40);
module ds_arbre2() em_ax() difference() { union() { ds_tour([[14.6,58],[20,58,0.6],[20,60.2],[18.8,60.2],[18.8,62],[20,62],[20,78],[20.2,78],[20.2,205,1],[14.6,205]], 2); translate([0,0,77.9]) hyc_cannelures(21.9, 20, 24); } translate([0,0,50]) cylinder(r=14.6, h=170, $fn=60); }
module ds_aiguilles() em_ax() for (z=[66, 180]) translate([0,0,z]) bma_ai(12.65, 14.55, 16);
module bma_ai(a, b, w) { mel_bague(a+0.3, b, 1.4); translate([0,0,w-1.4]) mel_bague(a+0.3, b, 1.4); for (k=[0:17]) rotate(k*20) translate([(a+b)/2,0,0.8]) cylinder(r=(b-a)/2-0.05, h=w-1.6, $fn=10); }
module ds_joint_carter() em_ax() translate([0,0,160.4]) hyc_joint(20.25, 34.35, 7.4);
module ds_joint_arbres() em_ax() { mel_bagz(13.1, 14.55, 58.6, 64); mel_bagz(12.65, 14, 60.4, 62); }
module ds_cloche() em_ax() difference() { ds_rev([[153,-6,1],[176,-6,2],[176,4,3],[162,8,5],[160,62,20],[150,130,16],[134,168,10],[34.4,168],[34.4,160.4],[126,160.4,10],[141,126,16],[153,62,20]], 5, 96);
    for (i=[0,1]) rotate(DS_L[i][1]) translate([DS_RV,0,150]) cylinder(r=13.6, h=30, $fn=36); for (k=[0:11]) rotate(k*30+5) translate([169.5,0,-10]) cylinder(r=4.2, h=20, $fn=16); }

// ================================================================ OUTILLAGE
module ds_outil_traverse() em_ax() { linear_extrude(height=14, convexity=6) difference() { offset(r=-10) offset(delta=10) union() { circle(24, $fn=48); for (k=[0:2]) rotate(k*120+90) hull() { circle(13, $fn=32); translate([112,0]) circle(13, $fn=32); } } circle(9, $fn=32); for (k=[0:2]) rotate(k*120+90) hull() { translate([78,0]) circle(5.4, $fn=20); translate([112,0]) circle(5.4, $fn=20); } } }
module ds_outil_vis() em_ax() { translate([0,0,-52]) cylinder(r=8.6, h=112, $fn=32); for (k=[0:16]) translate([0,0,-46+4*k]) if (k<10 || k>15) mel_bague(8.4, 9.6, 2); translate([0,0,60]) hex(22, 14); translate([0,0,-62]) rcyl(19, 11, 2, 48); }
module ds_outil_griffes() em_ax() for (k=[0:2]) rotate(k*120+90) translate([95,0,0]) { translate([0,0,-70]) cylinder(r=5, h=92, $fn=24); translate([0,0,14.1]) rcyl(11, 11, 2, 12); translate([-8,-9,-78]) cube([15, 18, 9]); translate([-20,-9,-78]) cube([13, 18, 5]); }
module ds_outil_jauge() em_ax() { ds_tour([[21,0,0.6],[34,0,0.6],[34,6,1],[27,8,1],[27,30,1],[21,30,0.6]]); translate([0,0,40]) linear_extrude(height=4) difference() { hull() { circle(34, $fn=60); translate([0,58]) square([26,10], center=true); } circle(20.4, $fn=48); translate([-20.4,-60]) square([40.8,60]); } }
module ds_outil_masse() em_ax() translate([0,0,64]) ds_tour([[21,0,1],[46,0,2],[46,44,2],[21,44,1]]);
module ds_outil_cales() em_ax() for (k=[0:4]) translate([0,0,k*11]) ds_cale(38, 52, 1.2+0.4*k, 4);
module ds_outil_comparateur() { rotate([90,0,0]) { rcyl(30, 16, 2, 60); } translate([0,-8,-62]) cylinder(r=4, h=36, $fn=24); translate([0,-8,-84]) cylinder(r=2.2, h=24, $fn=16); translate([0,-8,-86]) sphere(3.2, $fn=20); translate([0,-8,28]) cylinder(r=3, h=14, $fn=16); translate([0,-8,42]) rcyl(6, 4, 1, 24); }
module ds_outil_cadran() translate([0,-16.2,0]) rotate([90,0,0]) { cylinder(r=26, h=0.8, $fn=60); }
module ds_outil_traits() translate([0,-16.9,0]) rotate([90,0,0]) linear_extrude(height=0.8) { for (k=[0:19]) rotate(k*18) translate([21.5,0]) square([k%5==0?6:3.4, 0.9], center=true); rotate(60) translate([9,0]) square([22,1.3], center=true); circle(2.4, $fn=20); }

// ================================================================ PANNEAU : f = 0 K1 fermé, 1 passage, 2 K2 fermé (demi-coupe schématique, x vers la boîte, y vers le haut)
DS_PL = 200;
module ds_q(f) translate([f*(DS_PL+14), 0, 0]) rotate([90,0,0]) children();
module ds_e2(z, h) translate([0,0,z]) linear_extrude(height=h, convexity=6) children();
module ds_txt(p, t, s) translate(p) text(t, size=s, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=6);
module ds_q_fond(f) ds_q(f) ds_e2(0, 3) translate([0,0]) rrect(DS_PL, 226, 8);
function ds_g1(f) = f == 2 ? 5 : 0;   function ds_g2(f) = f == 0 ? 5 : 0;                 // jeu ouvert
module ds_q_neutre(f) ds_q(f) ds_e2(3, 5) { translate([-8,-24]) square([16,84]); translate([-90,46]) square([12,52]); translate([-90,-66]) square([26,20]); translate([-90,-66]) square([12,112]); translate([-90,64]) square([98,8]); translate([-8,60]) square([16,12]); }
module ds_q_k1(f) ds_q(f) ds_e2(3, 5) let(g=ds_g1(f)) { translate([-21-g,-4]) square([9,54]); translate([-46-2*g,-2]) square([20,50]); translate([-21-g,-54]) square([7,51]); translate([-40,-62]) square([130,12]); }
module ds_q_k2(f) ds_q(f) ds_e2(3, 5) let(g=ds_g2(f)) { translate([12+g,-4]) square([9,54]); translate([26+2*g,-2]) square([20,50]); translate([14+g,-36]) square([7,34]); translate([4,-44]) square([86,5]); translate([4,-73]) square([86,5]); translate([14,-44]) square([8,10]); }
module ds_q_garn(f) ds_q(f) ds_e2(3, 6.5) { let(g=ds_g1(f)) for (x=[-25,-12]) translate([x-g,2]) square([4,44]); let(g=ds_g2(f)) for (x=[8,21]) translate([x+g,2]) square([4,44]); }
module ds_fl(P, w) { for (i=[0:len(P)-2]) hull() { translate(P[i]) circle(w, $fn=12); translate(P[i+1]) circle(w, $fn=12); } let(n=len(P)-1, a=atan2(P[n][1]-P[n-1][1], P[n][0]-P[n-1][0])) translate(P[n]) rotate(a) polygon([[-2,-3.4*w],[4.6*w,0],[-2,3.4*w]]); }
module ds_q_force(f) ds_q(f) ds_e2(9.6, 2) { w = f == 1 ? 1.5 : 2.6; if (f != 2) ds_fl([[-84,-56],[-84,68],[0,68],[0,30],[-17,30],[-17,-56],[78,-56]], w); if (f != 0) ds_fl([[-84,-56],[-84,68],[0,68],[0,20],[16,20],[16,-41.5],[78,-41.5]], w); }
module ds_q_texte(f) ds_q(f) ds_e2(3, 1.6) { ds_txt([0,98], ["K1 FERMÉ","PASSAGE","K2 FERMÉ"][f], 13); ds_txt([0,-90], ["1 - 3 - 5 - 7","K1 lâche, K2 serre","2 - 4 - 6 - R"][f], f == 1 ? 11 : 14); ds_txt([-60,82], "moteur", 7); ds_txt([68,-28], "boîte", 7); }
