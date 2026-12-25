// Thème VITRES LATÉRALES ET LUNETTE — vitre de porte arrière gauche et sa coulisse, lécheurs, pinces du lève-vitre, custode encapsulée
// et collée, lunette chauffante avec son antenne, produits de pose, kit de réparation de filament, verre trempé contre feuilleté.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut, essieu avant à x = 0. Unités : mm.
// Épaisseurs représentées : 4 mm pour les verres trempés, 2,1 + 0,8 + 2,1 mm pour le feuilleté. Filaments élargis à 2,4 mm pour rester visibles.
// Les formes galbées viennent de outils/vitres_laterales_formes.py. Les démonstrations agrandies sont dessinées autour de l'origine,
// face à la caméra de la vue (vl_face), et placées par leur vecteur d'éclaté.
include <common.scad>
include <vitres_laterales_formes.scad>

// x vers la droite de l'écran, y vers le haut, z vers le spectateur ; caméra [-1, 1, 0.6]
module vl_face(k=1) multmatrix([[-.7071,.2762,-.6509,0],[-.7071,-.2762,.6509,0],[0,.9206,.3906,0],[0,0,0,1]]) scale(k) children();
module vl_plat(p, z0, z1) translate([0,0,z0]) linear_extrude(height=z1-z0) polygon(p);
module vl_t(t, s, gras=true) text(t, size=s, font=gras ? "DejaVu Sans:style=Bold" : "DejaVu Sans", halign="center", valign="center");

// ---------- pince de vitre ; x le long du bord bas, y vers le haut du verre, z vers l'extérieur, origine au milieu de l'épaisseur
module vl_p_patin() difference() { translate([-22,-3.6,-4.2]) cube([44,28.4,8.4]); translate([-30,-1.4,-2.9]) cube([60,40,5.8]); for (y=[6:5:21], s=[-1,1]) translate([-30,y,s*4.6-.5]) cube([60,1.6,1]); }
module vl_p_mors(s) scale([1,1,s]) difference() {
    union() {
        translate([0,0,4.3]) linear_extrude(height=3) offset(r=4) offset(delta=-4) polygon([[-24,-3],[-12,-20],[12,-20],[24,-3],[24,25],[-24,25]]);
        for (x=[-16,-5.5,5.5,16]) translate([x-1,-1,7.2]) cube([2,24,1.8]);
        translate([0,-10,2.2]) cylinder(r=8, h=5.4, $fn=40);
    }
    translate([0,-10,0]) cylinder(r=3.3, h=20, $fn=28);
}
module vl_p_vis() translate([0,-10,0]) { cylinder(r=3, h=8, $fn=28); translate([0,0,-21]) cylinder(r=3, h=22, $fn=28); translate([0,0,7.6]) { rcyl(8, 1.4, .5, 36); translate([0,0,1.4]) difference() { hex(10, 5); translate([0,0,3]) cylinder(r1=2, r2=3.4, h=2.1, $fn=20); } } }
module vl_p_ecrou() translate([0,-10,-17]) difference() { union() { hex(10, 5); translate([0,0,4]) cylinder(r=7.6, h=1.4, $fn=32); } translate([0,0,-1]) cylinder(r=3.05, h=9, $fn=24); }
module vl_poser() for (m=VLF_PINCES) multmatrix(m) children();
module vl_pinces_patins() vl_poser() vl_p_patin();
module vl_pinces_mors() vl_poser() { vl_p_mors(1); vl_p_mors(-1); }
module vl_pinces_vis() vl_poser() { vl_p_vis(); vl_p_ecrou(); }
function vl_pt(m, p) = [for (i=[0:2]) m[i][0]*p[0] + m[i][1]*p[1] + m[i][2]*p[2] + m[i][3]];
module vl_chariot() {                                   // traverse du chariot, entre les deux pinces, et haut du rail
    difference() {
        for (k=[0:7]) hull() for (j=[k,k+1]) let(t=j/8) translate(vl_pt(VLF_PINCES[0], [0,-10,-9.3])*(1-t) + vl_pt(VLF_PINCES[1], [0,-10,-9.3])*t) multmatrix([for (i=[0:2]) [for (c=[0:3]) c<3 ? VLF_PINCES[0][i][c] : 0]]) translate([(j==0?14:j==8?-14:0)-.5, -9, -1.4]) cube([1, j==0||j==8 ? 18 : 24, 1.9]);
        vl_poser() translate([0,-10,-20]) cylinder(r=3.3, h=20, $fn=24);
    }
    for (m=[VLF_PINCES[0]]) let(c=(vl_pt(VLF_PINCES[0],[0,-10,-13])+vl_pt(VLF_PINCES[1],[0,-10,-13]))/2) translate([c[0], c[1]-5.6, 832]) linear_extrude(height=84) difference() { square([30,10], center=true); translate([0,2.5]) square([26,8], center=true); }
}

// ---------- fixations agrandies : empilage complet sur l'axe de la vis, dans l'ordre de montage
module vl_g(k=4) vl_face(k) rotate([14,62,0]) children();
module vl_g_verre(trou=false) difference() { translate([-34,0,-2]) linear_extrude(height=4) polygon([[0,0],[68,0],[68,44],[52,50],[36,43],[17,52],[0,45]]); if (trou) translate([0,16,-9]) cylinder(r=8, h=20, $fn=40); }
module vl_ga_verre() vl_g() vl_g_verre();
module vl_ga_patin() vl_g() translate([0,-16,0]) vl_p_patin();
module vl_ga_mors() vl_g() { translate([0,0,22]) vl_p_mors(1); translate([0,0,-22]) vl_p_mors(-1); }
module vl_ga_tole() vl_g() translate([0,0,-38]) difference() { linear_extrude(height=1.9) translate([4,-10]) rrect(60,20,4); translate([0,-10,-2]) cylinder(r=3.3, h=8, $fn=24); }
module vl_ga_vis() vl_g() { translate([0,0,46]) vl_p_vis(); translate([0,0,-32]) vl_p_ecrou(); }
// verre percé : douille en deux moitiés, vis et écrou
module vl_gb_verre() vl_g(3.2) vl_g_verre(true);
module vl_gb_douille() vl_g(3.2) for (s=[-1,1]) scale([1,1,s]) translate([0,16,16]) difference() { union() { rcyl(14, 3, 1, 48); translate([0,0,-1.8]) cylinder(r=7.6, h=2.5, $fn=40); } translate([0,0,-3]) cylinder(r=3.4, h=9, $fn=24); }
module vl_gb_vis() vl_g(3.2) translate([0,26,0]) { translate([0,0,24]) vl_p_vis(); translate([0,0,-12]) vl_p_ecrou(); }
// support collé en usine sur le bord du verre
module vl_gc_verre() vl_g(3.2) vl_g_verre();
module vl_gc_support() vl_g(3.2) difference() { union() { translate([-20,-4,-6]) cube([40,24,12]); translate([-9,-26,-3]) cube([18,24,6]); translate([0,-26,-3]) cylinder(r=9, h=6, $fn=40); } translate([-30,0,-2.3]) cube([60,40,4.6]); translate([0,-26,-9]) cylinder(r=4, h=20, $fn=28); }

// ---------- custode : broches de centrage moulées
module vl_custode_broches() for (m=VLF_BROCHES) multmatrix(m) { translate([0,0,-19]) cylinder(r1=1.5, r2=2.1, h=19.4, $fn=24); translate([0,0,-3]) cylinder(r=3.4, h=3.2, $fn=24); }

// ---------- lunette : cosses brasées, fiches, câbles, amplificateur d'antenne
module vl_cosses() for (i=[0:2]) multmatrix(VLF_COSSES[i]) {
    translate([-7,-3,-.75]) cube([14,6,.8]); translate([-1.2,-3,-4.6]) cube([2,6,4.2]); translate([-1.2,-3,-5.4]) cube([13,6.3,.8]);
    translate([-4.4,0,-1.5]) scale([1.5,1.3,.5]) sphere(2.2, $fn=20);
}
module vl_fiches() for (i=[0:2]) multmatrix(VLF_COSSES[i]) translate([14,0,-5]) difference() { rbox([18,9.6,6], 1.2); translate([-6.5,0,0]) cube([10,6.6,1.2], center=true); }
VL_AMPLI = [-2696.2, -550.4, 1235.9]; VL_MASSE = [-2856.7, 560.7, 1162.6];
function vl_dans_ampli(p) = let(x = p[0]*cos(20) - p[2]*sin(20), z = p[0]*sin(20) + p[2]*cos(20)) VL_AMPLI + [x, p[1]*cos(31.5) - z*sin(31.5), p[1]*sin(31.5) + z*cos(31.5)];
module vl_ampli_place() translate(VL_AMPLI) rotate([31.5,0,0]) rotate([0,-20,0]) children();
module vl_fil(i, p, r) { a = vl_pt(VLF_COSSES[i], [23,0,-5]); b = vl_pt(VLF_COSSES[i], [34,0,-9]); pipe([a, b, for (q=p) q], r, 10); }
module vl_fils() { vl_fil(0, [[-2806,468,1196], [-2838,520,1166], VL_MASSE + [0,-6,-1]], 1.7); vl_fil(1, [[-2800,-462,1200], [-2775,-512,1192], vl_dans_ampli([-52,-6,-2]), vl_dans_ampli([-44,-6,0])], 1.7); }
module vl_fil_antenne() vl_fil(2, [[-2580,-420,1312], [-2622,-500,1264], vl_dans_ampli([52,8,-2]), vl_dans_ampli([44,8,0])], 1.2);
module vl_masse() translate(VL_MASSE) rotate([-32.5,0,0]) rotate([0,-18.7,0]) { difference() { rcyl(7.5, 1.4, .4, 32); translate([0,0,-1]) cylinder(r=3.2, h=5, $fn=20); } translate([0,0,1.4]) hex(10, 4); translate([0,0,-3]) cylinder(r=3, h=12, $fn=20); }
module vl_ampli() vl_ampli_place() {
    rbox([78,44,17], 2.4); for (s=[-1,1]) difference() { translate([s*46,0,7]) rbox([20,16,2.4], 1); translate([s*49,0,0]) cylinder(r=2.8, h=20, $fn=20); }
    for (x=[-24:8:24]) translate([x,0,8.6]) cube([3,32,1.6], center=true);
}
module vl_ampli_prises() vl_ampli_place() { translate([-41,-6,0]) rbox([10,16,10], 1); translate([41,8,0]) rbox([10,10,10], 1); translate([0,-22,0]) rotate([90,0,0]) cylinder(r=5, h=11, $fn=28); }

// ---------- filament : morceau de lunette vu de l'habitacle, agrandi 5 fois
module vl_f(k=5) vl_face(k) translate([-34,-24,0]) children();
module vl_f_verre() vl_f() translate([0,0,-4]) linear_extrude(height=4) offset(r=2) offset(delta=-2) polygon([[0,0],[72,0],[72,48],[0,48]]);
module vl_f_noir() vl_f() translate([44,.8,.02]) cube([27.2,46.4,.4]);
module vl_f_bus() vl_f() translate([47,2,.44]) cube([10,44,.5]);
VL_FY = [7, 18.5, 30, 41];
module vl_f_filaments() vl_f() for (i=[0:3]) for (s = i==1 ? [[.8,17],[21,47.4]] : i==2 ? [[.8,18],[20.5,47.4]] : [[.8,47.4]]) translate([s[0], VL_FY[i]-.5, .02]) cube([s[1]-s[0], 1, .5]);
module vl_f_argent() vl_f() translate([19.2, VL_FY[2], .1]) linear_extrude(height=.9) offset(r=.8, $fn=16) square([14.5,.6], center=true);
module vl_f_cache() vl_f() for (s=[-1,1]) translate([19.2, VL_FY[2]+s*4.1, .05]) linear_extrude(height=.35) square([25,5.6], center=true);
module vl_f_cosse() vl_f() { translate([48,21,.96]) cube([8,14,.9]); translate([50.4,26.6,1.2]) cube([3.2,2,6]); translate([50.4,26.6,6.4]) cube([16,6.3,.9]); translate([52,23.2,1.6]) scale([1.4,1,.5]) sphere(2.2, $fn=24); }
module vl_f_fiche() vl_f() translate([76,29.7,6.8]) { difference() { rbox([18,11,7], 1.3); translate([-6,0,0]) cube([14,7,1.6], center=true); } rod([8,0,0], [24,0,0], 1.8, 20); }

// ---------- kit de réparation de filament, agrandi 3 fois
module vl_debout() rotate([0,0,135]) children();                                         // étiquettes tournées vers la caméra
module vl_k_flacon() vl_debout() scale(3) rotate_extrude($fn=72) polygon([[0,0],[13,0],[14,1],[14,36],[12.6,39],[7.6,41],[7.6,45],[0,45]]);
module vl_k_bouchon() vl_debout() scale(3) translate([0,0,43]) { rcyl(9,15,1.2,48); for (a=[0:20:340]) rotate([0,0,a]) translate([9,0,1.5]) cylinder(r=.6,h=12,$fn=8); }
module vl_k_etiquette(n) vl_debout() scale(3) { if (n==0) vl_arg_et(); else vl_arg_txt(); }
module vl_k_pinceau() vl_face(3) rotate([0,0,-24]) { translate([0,18,0]) rotate([-90,0,0]) cylinder(r1=2.6,r2=1.5,h=62,$fn=24); translate([0,8,0]) rotate([-90,0,0]) cylinder(r1=2,r2=2.8,h=11,$fn=24); }
module vl_k_poils() vl_face(3) rotate([0,0,-24]) translate([0,-3,0]) rotate([-90,0,0]) cylinder(r1=.3,r2=1.9,h=11.5,$fn=20);
module vl_k_pochoir() vl_face(3) linear_extrude(height=.7) difference() { rrect(52,30,3); for (y=[-8,0,8]) translate([0,y]) square([36,1.4], center=true); }

// ---------- produits de collage, taille réelle : mêmes formes que la vue du pare-brise
module vl_c_colle() vl_debout() rotate_extrude($fn=96) polygon([[0,4],[21,4],[21,0],[24.6,0],[25,.6],[25,208],[24.2,212],[21,214],[9,216],[8.5,226],[0,226]]);
module vl_c_canule() vl_debout() translate([0,0,218]) difference() { union() { rcyl(12,14,1.5); translate([0,0,13]) cylinder(r1=9.5,r2=5.2,h=72,$fn=56); }
    translate([0,0,76]) rotate([90,0,90]) linear_extrude(height=40) polygon([[-2.2,10],[2.2,10],[.4,-3],[-.4,-3]]); }
module vl_c_nettoyant() vl_debout() rotate_extrude($fn=96) polygon([[0,0],[27,0],[29,2],[29,98],[26,108],[17,116],[12,119],[12,124],[0,124]]);
module vl_c_nettoyant_b() vl_debout() translate([0,0,122]) { rcyl(14,18,1.6); for (a=[0:15:345]) rotate([0,0,a]) translate([14,0,1.5]) cylinder(r=.7,h=14,$fn=8); }
module vl_c_primaire() vl_debout() rotate_extrude($fn=80) polygon([[0,0],[17.6,0],[19,1.4],[19,58],[16,64],[10,67],[10,72],[0,72]]);
module vl_c_primaire_b() vl_debout() translate([0,0,70]) rcyl(12,15,1.4);
module vl_c_tampon() vl_debout() translate([0,40,16]) cylinder(r=2.4,h=78,$fn=24);
module vl_c_laine() vl_debout() translate([0,40,0]) { cylinder(r1=6,r2=8,h=3,$fn=40); translate([0,0,2.99]) cylinder(r=8,h=14,$fn=40); translate([0,0,16.98]) cylinder(r1=8,r2=5,h=3,$fn=40); }
module vl_c_etiquette(n) vl_debout() { if (n==0) vl_colle_et(); if (n==1) vl_colle_txt(); if (n==2) vl_net_et(); if (n==3) vl_net_txt(); if (n==4) vl_prim_et(); if (n==5) vl_prim_txt(); }

// ---------- coupe à la ceinture, agrandie 6,5 fois : dehors à gauche, dedans à droite, vitre au milieu
module vl_s(e=8, k=6.5) vl_face(k) translate([0,0,-e/2]) linear_extrude(height=e) children();
module vl_s_verre() vl_s() translate([-2,-34]) square([4,62]);
module vl_s_ext() vl_s() translate([-2,0]) mirror([1,0]) polygon([[10,-17],[11.2,-17],[11.2,4],[9,6.5],[3,6],[.3,4.2],[.8,3.2],[4,3.4],[6,1],[4.5,-4],[.3,-6.5],[.8,-7.6],[5.8,-6],[8.2,0],[10,0]]);
module vl_s_int() vl_s() translate([2,0]) polygon([[13,-17],[11.8,-17],[11.8,0],[9,0],[5.8,-6],[.8,-7.6],[.3,-6.5],[4.5,-4],[6,2],[.8,4.6],[.3,5.6],[3,6.4],[10,5],[13,3]]);
module vl_s_toles() vl_s() { translate([-23.5,-34]) polygon([[0,0],[1.2,0],[1.8,18],[4.2,29],[10.2,33.8],[9,34.4],[3.2,30],[.7,18.4]]); translate([12.5,-34]) square([1.2,33.8]); }

// ---------- coupe du bord de custode, agrandie 9 fois : x = distance au bord du verre, y = hauteur
module vl_e(e=8) vl_face(9) translate([-14,8,-e/2]) linear_extrude(height=e) children();
module vl_e_verre() vl_e() difference() { translate([0,-4.8]) offset(r=.6) offset(delta=-.6) square([48,4]); }
module vl_e_noir() vl_e() translate([9.2,-5.1]) square([24.8,.28]);
module vl_e_cadre() vl_e() polygon([[-1.5,.1],[6.5,.1],[9,-.7],[9,-.78],[.4,-.78],[.02,-1.2],[.02,-4.4],[.4,-4.82],[9,-4.82],[9,-6.2],[3,-8.4],[-2,-6.8],[-4,-5.3],[-3.6,-1.8]]);
module vl_e_colle() vl_e(10) polygon([[15,-5.12],[14.6,-9.4],[15,-11.7],[23,-11.7],[23.4,-9.4],[23,-5.12]]);
module vl_e_primaire() vl_e(9) translate([12.5,-12.18]) square([13,.42]);
module vl_e_baie() vl_e() polygon([[40,-12.2],[-5,-12.2],[-7,-1.4],[-10,-.8],[-22,-.6],[-22,-1.8],[-10.4,-2],[-8.1,-2.6],[-6,-13.4],[40,-13.4]]);

// ---------- échantillons cassés, agrandis 1,9 fois, et épaisseurs agrandies 14 fois
module vl_b_trempe() vl_face(1.9) vl_trempe();
module vl_b_carre() vl_face(1.9) { translate([-50,25,.3]) linear_extrude(height=2.2) difference() { square(53, center=true); square(50, center=true); } translate([-50,60,.3]) linear_extrude(height=2.2) vl_t("5 x 5 cm", 9); }
module vl_b_verres() vl_face(1.9) { vl_feuil_ext(); vl_feuil_int(); }
module vl_b_film() vl_face(1.9) translate([0,0,-.38]) linear_extrude(height=.76) translate([4,-4]) square(208, center=true);
module vl_b_peaux() vl_face(1.4) for (y=[0,31.6]) translate([-120,y,0]) cube([240,8.4,40]);
module vl_b_coeur() vl_face(1.4) translate([-120,8.5,0]) cube([240,23,40]);
module vl_b_epais() vl_face(1.4) for (y=[0,28.8]) translate([-120,y,0]) cube([240,20.9,40]);
module vl_b_epais_film() vl_face(1.4) translate([-120,21,0]) cube([240,7.7,40]);

// ---------- marquage d'homologation agrandi ; numéro fictif
module vl_m_verre() vl_face() translate([0,0,-6]) linear_extrude(height=6) rrect(250,118,14);
module vl_m_texte() vl_face() translate([0,0,.05]) linear_extrude(height=1.2) {
    translate([-78,8]) { difference() { circle(r=29,$fn=72); circle(r=25.6,$fn=72); } translate([-4,0]) vl_t("E",26); translate([15,-8]) vl_t("2",13); }
    translate([28,16]) vl_t("43R",25); translate([28,-22]) vl_t("00 0000",17,false);
}
