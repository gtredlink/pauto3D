// Thème PARE-BRISE — feuilleté éclaté en couches, sérigraphie, collage, enjoliveur, cales, rétroviseur, capteur de pluie,
// caméra, cache, impact et kit de réparation. Baie de carrosserie en contexte.
// Repère : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au milieu du pare-brise, sur sa face extérieure. Unités : mm.
// Vitrage : 1370 mm en bas, 1090 en haut, hauteur 780, incliné de 31 degrés sur l'horizontale. Épaisseurs réelles 2,1 + 0,76 + 1,6 mm.
// Collage : cordon triangulaire frais 8 x 13 mm, écrasé à 6,5 mm. Les formes galbées viennent de outils/pare_brise_formes.py.
// Les pièces de démonstration (coupes, kit, flacons) sont dessinées autour de l'origine et placées par leur vecteur d'éclaté.
include <common.scad>
include <pare_brise_formes.scad>

PB_ZF = -4.71;                    // dessous du verre, sérigraphie comprise
PB_ZT = -11.21;                   // dessus de la feuillure
PB_CAM_DX = -30;                  // axe des tourillons, en arrière de l'objectif
PB_ROT = [for (i=[0:2]) (PBF_RETRO * [0, 0, -60, 1])[i]];        // centre de la rotule du rétroviseur
module pb_vis_a_vis() { multmatrix([[-.6,0,.8,0],[.8,0,.6,0],[0,1,0,0],[0,0,0,1]]) children(); }      // plan (x, y) tourné vers la caméra de la vue
module pb_dalle(p, z0, z1) translate([0,0,z0]) linear_extrude(height=z1-z0) polygon(p);

// ---------- support collé en usine : platine, bague du capteur, flasques de la caméra
module pb_support() multmatrix(PBF_HAUT) {
    // platine basculée sur la corde du verre, bombé
    translate([76,0,-1.4]) rotate([0,1.47,0]) translate([-76,0,-6.9]) linear_extrude(height=2) difference() {
        offset(r=8) polygon([[76,-88],[200,-74],[200,70],[150,88],[76,82]]);
        offset(r=3) polygon([[130,-48],[199,-75],[199,15],[130,-12]]);
        translate([146,62]) circle(r=17.6, $fn=64);
        translate([92,40]) rrect(18, 44, 5);
    }
    translate([146,62,-17]) difference() {
        cylinder(r=22.4, h=8.2, $fn=72); translate([0,0,-1]) cylinder(r=20.2, h=11, $fn=72);
        for (a=[0,90]) rotate([0,0,a]) cube([60,20,17], center=true);
    }
    for (s=[-1,1]) translate([0, -30 + s*42.2, 0]) rotate([90,0,0]) translate([0,0,-1.1]) linear_extrude(height=2.2) difference() {
        hull() { translate([87.62,-47.28]) circle(r=7.5, $fn=36); translate([84,-8.4]) square([40,1]); }
        translate([87.62,-47.28]) circle(r=3.6, $fn=28); translate([102,-20]) circle(r=7, $fn=32);
    }
}
// ---------- capteur de pluie et de luminosité
// en place, ou agrandi pour la démonstration quand $pb_x est donné
module pb_plu() { if (is_undef($pb_x)) multmatrix(PBF_PLUIE) children(); else rotate([0,0,37]) scale($pb_x) children(); }
module pb_gel() pb_plu() translate([0,0,-6.85]) cylinder(r=15.6, h=2.1, $fn=72);
module pb_capteur() pb_plu() {
    translate([0,0,-9.4]) rcyl(17, 2.5, .5, 72);
    difference() { translate([0,0,-23]) rcyl(19.2, 13.8, 3, 80); for (a=[0:30:150]) translate([0,0,-23.5]) rotate([0,0,a]) cube([24,1.2,2], center=true); }
    translate([22,0,-17]) difference() { rbox([18,17,9], 1.6); translate([4,0,0]) cube([14,13.6,5.6], center=true); }
}
module pb_capteur_optique() pb_plu() for (a=[0:60:300]) rotate([0,0,a]) translate([10,0,-7]) cylinder(r=2.6, h=.13, $fn=24);
module pb_capteur_clip() pb_plu() translate([0,0,-25.2]) {
    difference() { cylinder(r=16, h=1, $fn=48); translate([0,0,-1]) cylinder(r=12, h=3, $fn=48); }
    for (a=[0,180]) rotate([0,0,a+90]) translate([15,-4,0]) { cube([10,8,1]); translate([9,0,0]) cube([1,8,12]); translate([6.6,0,11]) cube([3.4,8,1]); }
}
// ---------- caméra
module pb_camera_corps() translate(PBF_CAMERA) { pbf_camera(); for (s=[-1,1]) translate([PB_CAM_DX, s*37, -4]) rotate([-90*s,0,0]) cylinder(r=3.3, h=7.4, $fn=28); }
module pb_camera_objectif() translate(PBF_CAMERA) rotate([0,-90,0]) {
    difference() { translate([0,0,1]) cylinder(r=9.2, h=6, $fn=56); cylinder(r1=7.8, r2=5.2, h=3.6, $fn=56); }
}
module pb_camera_lentille() translate(PBF_CAMERA + [-4.2,0,0]) scale([.45,1,1]) sphere(r=5.4, $fn=48);
module pb_camera_embase() translate(PBF_CAMERA + [-57.4,14,-2]) difference() { rbox([9,24,13], 1.6); translate([-3,0,0]) cube([7,20,9], center=true); }
// pare-soleil : bac noir ouvert entre l'objectif et la fenêtre du vitrage
function pb_mix(a, b, t) = a + (b - a)*t;
module pb_pare_soleil() {
    o = PBF_CAMERA; a = o + [-1,-17,-13]; b = o + [-1,17,-13]; F = PBF_FENETRE; g = [0,0,-.9]; h = [0,0,-2.4];
    P = [a, F[1]+g, F[2]+g, b]; Q = [o+[-1,-17,8], F[0]+g, F[3]+g, o+[-1,17,8]];
    module mince(p) hull() for (q=p) { translate(q) sphere(.8, $fn=8); }
    mince(P); mince([P[0], P[1], Q[1], Q[0]]); mince([P[3], P[2], Q[2], Q[3]]);
    for (k=[1:4]) let(t=k/5) mince([pb_mix(P[0],P[1],t)-[0,0,.3], pb_mix(P[3],P[2],t)-[0,0,.3], pb_mix(P[3],P[2],t)+[0,0,2.6], pb_mix(P[0],P[1],t)+[0,0,2.6]]);
}
module pb_cache() multmatrix(PBF_HAUT) pbf_cache();

// ---------- rétroviseur
module pb_embase() multmatrix(PBF_RETRO) translate([0,0,-8.6]) hull() { translate([0,0,3.6]) linear_extrude(height=.2) rrect(30,24,5); linear_extrude(height=.2) rrect(25,18,4); }
module pb_pied() multmatrix(PBF_RETRO) {
    difference() { hull() { translate([0,0,-8]) linear_extrude(height=1) rrect(40,33,9); translate([0,0,-24]) rcyl(9,4,1.8); }
        translate([0,0,-9]) linear_extrude(height=6) rrect(30.6,24.6,5); }
    translate([0,0,-60]) { sphere(r=9.8, $fn=56); cylinder(r1=6, r2=7.6, h=40, $fn=40); }
}
module pb_orienter() translate(PB_ROT) rotate([0,0,-9]) children();
module pb_retro_coque() pb_orienter() pbf_retro();
module pb_retro_glace() pb_orienter() pbf_retro_glace();
module pb_retro_levier() pb_orienter() hull() { translate([-12,0,-33]) rbox([7,26,3],1.2); translate([-16,0,-43]) rbox([5,18,3],1.2); }

// ---------- cales, plots d'écartement et ergots de centrage
module pb_cales() for (m=PBF_CALES) multmatrix(m) {        // x > 0 : sous le bord bas du verre
    translate([1.75,0,-6.6]) rbox([2.7,46,8.4], .9); translate([-5.2,0,-8.9]) rbox([16.6,46,3.4], 1);
}
module pb_plots() for (m=PBF_PLOTS) multmatrix(m) translate([0,0,PB_ZT+.02]) rcyl(4.6, 6.46, 1);
module pb_ergots() for (m=PBF_ERGOTS) multmatrix(m) {
    translate([0,0,-6.7]) rcyl(7, 1.98, .6); translate([0,0,-24]) cylinder(r1=2.2, r2=4, h=18, $fn=28);
    for (z=[-20,-16]) translate([0,0,z]) cylinder(r1=3.2, r2=4.3, h=2.4, $fn=28);
}

// ---------- coupe du bord collé, agrandie 7 fois : x = distance au bord du verre, y = hauteur, verre juste avant l'appui
PB_K = 7; PB_HV = PB_ZT + 13 + 1.4 - PB_ZF;                            // le verre descend sur la pointe du cordon
module pb_tranche(e=9) pb_vis_a_vis() scale(PB_K) translate([-14, 0, -e/2]) linear_extrude(height=e) children();
module pb_c_ext() pb_tranche() translate([0,PB_HV]) hull() { translate([.7,-2.1]) square([41,2.1]); translate([0,-1.5]) square([1,.9]); }
module pb_c_pvb() pb_tranche() translate([0,PB_HV]) translate([.6,-2.86]) square([43.4,.76]);
module pb_c_int() pb_tranche() translate([0,PB_HV]) hull() { translate([.5,-4.46]) square([45.5,1.6]); translate([0,-4]) square([1,.7]); }
module pb_c_noir() pb_tranche() translate([0,PB_HV]) { translate([1.5,-4.76]) square([33,.3]); translate([36.5,-4.76]) square([3.4,.3]); translate([42,-4.76]) square([2,.3]); }
module pb_c_cordon() pb_tranche(13) polygon([[16,PB_ZT+.4],[24,PB_ZT+.4],[20.3,PB_ZT+13],[19.7,PB_ZT+13]]);
module pb_c_primaire() pb_tranche(11) translate([13,PB_ZT]) square([14,.4]);
module pb_c_plot() pb_tranche(6) translate([30.4,PB_ZT]) offset(r=.7) offset(delta=-.7) square([6,6.5]);
module pb_c_baie() pb_tranche() { polygon([[38,PB_ZT],[-3.5,PB_ZT],[-6.2,PB_ZT+2.2],[-8.4,-2.2],[-10.6,-.2],[-13.5,.6],[-24,.2],[-24,-1],[-13.3,-.6],[-11.2,-1.4],[-9.8,-2.8],[-7.6,PB_ZT+1.6],[-4.2,PB_ZT-1.2],[38,PB_ZT-1.2]]); }
module pb_c_joint() pb_tranche() translate([0,PB_HV]) polygon([[6.5,.1],[6.3,.7],[3,1.9],[-3,2.6],[-7,2.1],[-9.4,1.2],[-9.3,.8],[-6.6,.7],[-3.2,-.6],[-4.9,-1.4],[-5.4,-3.2],[-4.6,-3.7],[-3.2,-3.3],[-3,-6.2],[-1.8,-7.2],[6,-7],[9,-5.8],[9.3,-4.86],[-.1,-4.86],[-.1,.1]]);

// ---------- film acoustique, échantillon en escalier agrandi : verre, film dur, cœur souple, film dur, verre
module pb_marche(k, y0, y1) pb_vis_a_vis() translate([-95 + 30*k, y0, -40]) cube([190 - 30*k, y1-y0, 80]);
module pb_a_verre() { pb_marche(4, 27, 41); }
module pb_a_verre_bas() pb_marche(0, 0, 12);
module pb_a_pvb() { pb_marche(1, 12.2, 17.2); pb_marche(3, 21.8, 26.8); }
module pb_a_coeur() pb_marche(2, 17.4, 21.6);

// ---------- marquage d'homologation, agrandi ; numéro fictif
module pb_m_verre() pb_vis_a_vis() translate([0,0,-6]) linear_extrude(height=6) rrect(250, 118, 14);
module pb_m_texte() pb_vis_a_vis() translate([0,0,.05]) linear_extrude(height=1.2) {
    translate([-84,8]) { difference() { circle(r=29,$fn=72); circle(r=25.6,$fn=72); } translate([-4,0]) text("E", size=26, font="DejaVu Sans:style=Bold", halign="center", valign="center"); translate([15,-8]) text("2", size=13, font="DejaVu Sans:style=Bold", halign="center", valign="center"); }
    translate([-42,14]) text("43R", size=25, font="DejaVu Sans:style=Bold", valign="center");
    translate([42,14]) text("II", size=25, font="DejaVu Sans:style=Bold", valign="center");
    translate([-42,-24]) text("00 0000", size=17, font="DejaVu Sans", valign="center");
}

// ---------- impact réparable : demi-disque de verre agrandi 7 fois, coupé au milieu du choc
module pb_i(z0=0) pb_vis_a_vis() rotate([-90,0,0]) scale(7) rotate([0,0,0]) rotate_extrude(angle=180, $fn=120) children();
module pb_i_ext() pb_i() polygon([[1.1,0],[21,0],[21.4,-.4],[21.4,-1.7],[21,-2.1],[0,-2.1],[0,-1.95],[7.6,-1.8],[8,-1.66],[2.6,-.85],[1.4,-.5]]);
module pb_i_resine() pb_i() polygon([[0,-.02],[1.06,-.02],[1.34,-.5],[2.54,-.87],[7.9,-1.66],[7.55,-1.77],[0,-1.92]]);
module pb_i_pvb() pb_i() translate([0,-2.86]) square([21.2,.74]);
module pb_i_int() pb_i() polygon([[0,-2.88],[21,-2.88],[21.4,-3.2],[21.4,-4.1],[21,-4.46],[0,-4.46]]);
module pb_i_etoile() pb_vis_a_vis() rotate([-90,0,0]) scale(7) for (a=[18,52,88,121,160]) rotate([0,0,a]) translate([1.3,-.07,0]) linear_extrude(height=.06) polygon([[0,-.12],[4+2.5*abs(sin(a*7)),0],[0,.22]]);

// ---------- kit de réparation, agrandi 2 fois
module pb_k_place() rotate([0,0,37]) scale(2) children();
module pb_k_pont() pb_k_place() {                                       // ventouse, bras et guide de l'injecteur
    translate([0,-34,0]) { rotate_extrude($fn=72) polygon([[0,4],[20,.6],[26,0],[27,.8],[21,4],[9,9],[8,14],[0,14]]); }
}
module pb_k_bras() pb_k_place() {
    difference() { hull() { translate([0,-34,14]) cylinder(r=9,h=7,$fn=48); translate([0,22,14]) cylinder(r=10,h=7,$fn=48); } translate([0,22,10]) cylinder(r=6.1,h=20,$fn=40); }
    translate([0,-34,21]) rcyl(6.5, 9, 1.5);
    for (s=[-1,1]) translate([s*7,8,0]) { cylinder(r=1.8,h=14.5,$fn=20); rcyl(3, 2.5, .8); translate([0,0,20.9]) rcyl(4.6, 6, 1); }
}
module pb_k_injecteur() pb_k_place() translate([0,22,0]) { difference() { union() { cylinder(r=6,h=42,$fn=48); for (z=[5:1.6:38]) translate([0,0,z]) cylinder(r1=6,r2=6.5,h=.8,$fn=36); } translate([0,0,-1]) cylinder(r=3,h=30,$fn=24); }
    translate([0,0,42]) cylinder(r=3.4,h=8,$fn=32); translate([0,0,49]) difference() { rcyl(9,11,1.2); for (a=[0:20:340]) rotate([0,0,a]) translate([9.4,0,-1]) cylinder(r=.9,h=14,$fn=10); } }
module pb_k_joint() pb_k_place() translate([0,22,-1.4]) difference() { rcyl(5.4,2.4,.8); translate([0,0,-1]) cylinder(r=3,h=6,$fn=24); }
module pb_k_flacon() pb_k_place() translate([0,66,0]) { rcyl(11, 38, 2); translate([0,0,37]) cylinder(r1=9,r2=5,h=4,$fn=40); }
module pb_k_bouchon() pb_k_place() translate([0,66,41]) { rcyl(6.5,8,1); cylinder(r1=5.4,r2=1.6,h=24,$fn=36); }
module pb_k_etiquette(n) pb_k_place() translate([0,66,0]) { if (n==0) pbf_res_et(); else pbf_res_txt(); }
module pb_k_lampe() pb_k_place() translate([0,112,0]) { translate([0,0,30]) rbox([22,40,58], 5); translate([0,0,58]) rcyl(5,6,1.2); }
module pb_k_del() pb_k_place() translate([0,112,0]) translate([11,0,34]) for (y=[-10,0,10], z=[-14,-4,6]) translate([0,y,z]) rotate([0,90,0]) cylinder(r1=3.6,r2=2.8,h=1.6,$fn=28);
module pb_k_films() pb_k_place() for (k=[0:2]) translate([26+k*2, 60+k*13, .4+k*.9]) rotate([0,0,k*11]) linear_extrude(height=.6) rrect(26,26,2);

// ---------- produits de collage, taille réelle (axe vertical, face tournée vers la caméra)
module pb_p_colle() rotate([0,0,37]) { rotate_extrude($fn=96) polygon([[0,4],[21,4],[21,0],[24.6,0],[25,.6],[25,208],[24.2,212],[21,214],[9,216],[8.5,226],[0,226]]); }
module pb_p_canule() rotate([0,0,37]) translate([0,0,218]) difference() { union() { rcyl(12,14,1.5); translate([0,0,13]) cylinder(r1=9.5,r2=5.2,h=72,$fn=56); }
    translate([0,0,76]) rotate([90,0,90]) linear_extrude(height=40) polygon([[-2.2,10],[2.2,10],[.4,-3],[-.4,-3]]); }
module pb_p_nettoyant() rotate([0,0,37]) rotate_extrude($fn=96) polygon([[0,0],[27,0],[29,2],[29,98],[26,108],[17,116],[12,119],[12,124],[0,124]]);
module pb_p_nettoyant_b() rotate([0,0,37]) translate([0,0,122]) { rcyl(14,18,1.6); for (a=[0:15:345]) rotate([0,0,a]) translate([14,0,1.5]) cylinder(r=.7,h=14,$fn=8); }
module pb_p_primaire() rotate([0,0,37]) rotate_extrude($fn=80) polygon([[0,0],[17.6,0],[19,1.4],[19,58],[16,64],[10,67],[10,72],[0,72]]);
module pb_p_primaire_b() rotate([0,0,37]) translate([0,0,70]) rcyl(12,15,1.4);
module pb_p_tampon() rotate([0,0,37]) translate([0,46,0]) { translate([0,0,16]) cylinder(r=2.4,h=78,$fn=24); }
module pb_p_tampon_laine() rotate([0,0,37]) translate([0,46,0]) { cylinder(r1=6,r2=8,h=3,$fn=40); translate([0,0,2.99]) cylinder(r=8,h=14,$fn=40); translate([0,0,16.98]) cylinder(r1=8,r2=5,h=3,$fn=40); };
module pb_p_etiquette(n) rotate([0,0,37]) { if (n==0) pbf_colle_et(); if (n==1) pbf_colle_txt(); if (n==2) pbf_net_et(); if (n==3) pbf_net_txt(); if (n==4) pbf_prim_et(); if (n==5) pbf_prim_txt(); }

// ---------- baie
module pb_baie() pbf_baie();
module pb_caisson() pbf_caisson();
