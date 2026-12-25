// Thème ÉCLAIRAGE ET SIGNALISATION — côté droit d'une berline compacte générique (formes non rattachées à un modèle).
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut. Unités : mm.
// Planche de catalogue : chaque pièce garde son orientation réelle, mais les groupes sont rapprochés
// (les distances entre groupes ne sont pas celles du véhicule).
//   Origine : centre du projecteur avant droit (fond du boîtier à X = -150, glace vers +X, extérieur vers -Y).
//   Groupe avant : projecteur, ampoules H7 / H1 / W5W / PY21W, correcteur de portée, antibrouillard (ECL_AB),
//                  répétiteur latéral sur l'aile (ECL_REP).
//   Groupe arrière (ECL_AR, posé à gauche du groupe avant) : feu arrière droit (glace vers -X ; cellules stop/position,
//   clignotant et recul), porte-lampe,
//   feu de plaque (dessous), troisième feu stop (dessus).
// Toutes les pièces sont dessinées en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

// ------------------------------------------------------------ implantation de la planche
ECL_AB  = [55, -70, -215];    // centre de la glace du projecteur antibrouillard
ECL_REP = [-330, -228, -5];   // centre du répétiteur latéral (face extérieure de l'aile)
ECL_AR  = [-430, 470, 0];     // centre du feu arrière droit (posé à côté du groupe avant)
ECL_PL  = ECL_AR + [10, 90, -140];    // feu de plaque (sous le feu arrière sur la planche)
ECL_3S  = ECL_AR + [-20, 40, 190];    // troisième feu stop (au-dessus du feu arrière sur la planche)

// ------------------------------------------------------------ projecteur : cotes
ECL_R   = 1400;   // rayon en plan de la glace (balayage vers l'arrière côté aile)
ECL_YH  = 220;    // demi-largeur du projecteur
ECL_XB  = -150;   // fond du boîtier
ECL_MASK = -50;   // plan des bouches de réflecteurs et du masque
function ecl_xf(y) = 30 - ECL_R + sqrt(ECL_R*ECL_R - (y-ECL_YH)*(y-ECL_YH));   // face avant de la glace

// fonctions d'implantation : réflecteurs [y, z, rayon de bouche, focale] et ampoules
ECL_CR = [-100, 5, 62, 18];    // croisement (H7)
ECL_RT = [60, 5, 50, 15];      // route (H1)
ECL_CL = [170, 0, 35, 8];      // clignotant (PY21W)
ECL_VE = [-100, -37];          // veilleuse W5W, dans le réflecteur de croisement
function ecl_apex(c) = ECL_MASK - c[2]*c[2]/(4*c[3]);
ECL_CAP_CR = [-100, -12, 48];  // capot arrière croisement + veilleuse [y, z, r]
ECL_CAP_RT = [60, 5, 38];      // capot arrière route
ECL_COR = [-15, -42];          // correcteur de portée [y, z]

// ------------------------------------------------------------ outils
module ecl_ax(p)  translate(p) rotate([0, 90, 0]) children();    // local +Z -> +X
module ecl_axn(p) translate(p) rotate([0,-90, 0]) children();    // local +Z -> -X
module ecl_axy(p) translate(p) rotate([90, 0, 0]) children();    // local +Z -> -Y, local Y -> +Z
module ecl_xext(x0, x1) translate([x0,0,0]) rotate([90,0,90]) linear_extrude(height=x1-x0) children();  // 2D (y,z), extrusion +X
// cuvette parabolique de réflecteur, ouverture vers +Z local, sommet à z=0
module ecl_bol(r0, r1, f, t=1.6, n=18) rotate_extrude($fn=fn_mid) polygon(concat(
    [for (i=[0:n]) let(r=r0+(r1-r0)*i/n) [r, r*r/(4*f)]],
    [for (i=[n:-1:0]) let(r=r0+(r1-r0)*i/n) [r+0.01, r*r/(4*f)-t]]));
// capsule halogène (verre) : cylindre à bout arrondi
module ecl_capsule(r, z0, z1) rotate_extrude($fn=32)
    polygon([[0,z0],[r,z0],[r,z1-r*0.9],[r*0.8,z1-r*0.35],[r*0.45,z1-r*0.08],[0,z1]]);

// ============================================================ PROJECTEUR PRINCIPAL
module ecl_plan2d(d=0, fx=0) offset(r=8, $fn=24) offset(delta=-8-d) polygon(concat(
    [for (i=[0:32]) let(y=-ECL_YH + i*2*ECL_YH/32) [ecl_xf(y)+fx, y]],
    [[ECL_XB, ECL_YH], [ECL_XB, -ECL_YH+60], [-100, -ECL_YH]]));
module ecl_face2d(d=0) offset(r=26, $fn=48) offset(delta=-26-d)
    polygon([[-ECL_YH,-75],[-60,-88],[ECL_YH,-45],[ECL_YH,60],[-ECL_YH,92]]);
module ecl_vol(d=0, fx=-3) intersection() {
    translate([0,0,-130]) linear_extrude(height=260) ecl_plan2d(d, fx);
    hull() { ecl_xext(ECL_XB+d, ECL_XB+d+1) ecl_face2d(d+22); ecl_xext(ECL_XB+d+35, 120) ecl_face2d(d); }
}
module ecl_patte(y, z0, z1, w=30) ecl_xext(-126, -120) difference() {   // patte de fixation, perçage selon X
    translate([y, (z0+z1)/2]) rrect(w, abs(z1-z0), 5);
    translate([y, z1 - sign(z1-z0)*10]) circle(4.3, $fn=24);
}
module ecl_boitier() difference() {
    union() {
        ecl_vol(0);
        // collerette d'appui de la glace
        intersection() {
            translate([30-ECL_R, ECL_YH, -130]) linear_extrude(height=260) arc2d(ECL_R-14, ECL_R-3, -19.5, 1, 64);
            ecl_xext(-200, 100) difference() { ecl_face2d(-4); ecl_face2d(1); }
        }
        // collerettes des capots arrière et bossages
        for (c=[ECL_CAP_CR, ECL_CAP_RT]) ecl_axn([ECL_XB+2, c[0], c[1]]) cylinder(r=c[2], h=17, $fn=fn_mid);
        ecl_axn([ECL_XB+2, ECL_CL[0], ECL_CL[1]]) cylinder(r=21, h=4, $fn=48);
        ecl_axn([ECL_XB+2, ECL_COR[0], ECL_COR[1]]) cylinder(r=26, h=5, $fn=48);
        // pattes de fixation
        ecl_patte(-150, 70, 120); ecl_patte(140, 55, 106);
        ecl_xext(-126, -120) difference() { translate([228, -35]) rrect(44, 30, 5); translate([238, -35]) circle(4.3, $fn=24); }
        ecl_patte(-185, -60, -116);
        for (p=[[-150,84],[140,62]]) translate([-123, p[0], p[1]]) rotate([0,90,0]) linear_extrude(height=24, center=true)
            polygon([[0,-3],[-22,-3],[0,3]]);       // nervures de pattes
        // prise de raccordement
        ecl_axn([ECL_XB+2, 130, -28]) translate([0,0,12]) rbox([30, 22, 24], 3);
        // évents
        for (y=[-170, 110]) ecl_axn([ECL_XB+42, y, 58]) cylinder(r=5, h=52, $fn=24);
    }
    ecl_vol_int();
    for (c=[ECL_CAP_CR, ECL_CAP_RT]) ecl_axn([ECL_XB+10, c[0], c[1]]) cylinder(r=c[2]-4, h=30, $fn=fn_mid);
    ecl_axn([ECL_XB+10, ECL_CL[0], ECL_CL[1]]) cylinder(r=14, h=20, $fn=48);
    ecl_axn([ECL_XB+10, ECL_COR[0], ECL_COR[1]]) cylinder(r=10.5, h=20, $fn=32);
    ecl_axn([ECL_XB-5, 130, -28]) translate([0,0,10]) cube([24, 16, 30], center=true);
    for (y=[-170, 110]) ecl_axn([ECL_XB+50, y, 58]) cylinder(r=2.5, h=70, $fn=16);
}
module ecl_vol_int() intersection() {
    translate([0,0,-130]) linear_extrude(height=260) ecl_plan2d(3, 80);
    hull() { ecl_xext(ECL_XB+3, ECL_XB+4) ecl_face2d(25); ecl_xext(ECL_XB+38, 200) ecl_face2d(3); }
}
// réflecteurs et masque chromés (bloc optique)
module ecl_reflecteurs() difference() {
    union() {
        for (c=[ECL_CR, ECL_RT, ECL_CL]) ecl_ax([ecl_apex(c), c[0], c[1]]) ecl_bol(c==ECL_CL ? 15 : 13, c[2], c[3]);
        // masque : plaque chromée percée des bouches
        intersection() {
            ecl_xext(ECL_MASK-2, ECL_MASK) difference() {
                ecl_face2d(5);
                for (c=[ECL_CR, ECL_RT, ECL_CL]) translate([c[0], c[1]]) circle(c[2]-0.5, $fn=fn_mid);
            }
            translate([0,0,-130]) linear_extrude(height=260) ecl_plan2d(4, 0);
        }
        // portées des ampoules H7 et H1, au dos des réflecteurs
        for (c=[ECL_CR, ECL_RT]) ecl_ax([ecl_apex(c) - 2, c[0], c[1]]) difference() { cylinder(r=19, h=4, $fn=48); translate([0,0,-1]) cylinder(r=10, h=6, $fn=40); }
        // jonc décoratif sous le croisement
        translate([ECL_MASK-1, 0, -68]) rotate([90,0,0]) linear_extrude(height=300, center=true) rrect(4, 5, 1.5);
    }
    ecl_ax([ECL_MASK-80, ECL_VE[0], ECL_VE[1]]) cylinder(r=6, h=60, $fn=24);   // passage de veilleuse
}
// glace en polycarbonate : coque cintrée + lèvre d'emboîtement
module ecl_glace() intersection() {
    translate([30-ECL_R, ECL_YH, -130]) linear_extrude(height=260) union() {
        arc2d(ECL_R-3, ECL_R, -19.5, 1, 64);
    }
    ecl_xext(-200, 100) ecl_face2d(0);
}
module ecl_glace_levre() intersection() {
    translate([30-ECL_R, ECL_YH, -130]) linear_extrude(height=260) arc2d(ECL_R-14, ECL_R-3+eps, -19.5, 1, 64);
    ecl_xext(-200, 100) difference() { ecl_face2d(5); ecl_face2d(8); }
}
module ecl_glace_complete() { ecl_glace(); ecl_glace_levre(); }
// capots arrière (caoutchouc) et douilles
module ecl_capot(r) rotate_extrude($fn=fn_mid) polygon([
    [r-1,0],[r+3,0],[r+3,16],[r-2,25],[r*0.6,32],[0,34],[0,31],[r*0.6-1,29],[r-4.5,22.5],[r-0.5,15]]);
module ecl_capots() {
    for (c=[ECL_CAP_CR, ECL_CAP_RT]) ecl_axn([ECL_XB+2, c[0], c[1]]) {
        ecl_capot(c[2]);
        translate([0,0,30]) cylinder(r=7, h=10, $fn=24);                     // passe-fil
        translate([c[2]-6, 0, 22]) rotate([0,0,0]) rbox([12, 16, 6], 2);       // languette de préhension
    }
}
module ecl_douilles() {
    // douille de clignotant (verrouillage quart de tour)
    ecl_axn([-109, ECL_CL[0], ECL_CL[1]]) difference() {
        union() {
            cylinder(r=13, h=41, $fn=48);
            translate([0,0,41]) cylinder(r=20, h=4, $fn=48);
            translate([0,0,45-eps]) cylinder(r=9, h=14, $fn=32);
            translate([0,0,52]) cube([34, 5, 14], center=true);                  // ailettes de préhension
            for (a=[0,120,240]) rotate(a) translate([13,0,36]) cube([5,6,4], center=true);   // ergots
        }
        translate([0,0,-1]) cylinder(r=7.7, h=20, $fn=32);
    }
    // douille de veilleuse W5W (traverse le réflecteur)
    ecl_axn([-100, ECL_VE[0], ECL_VE[1]]) difference() {
        union() { cylinder(r=6.5, h=46, $fn=32); translate([0,0,30]) cylinder(r=9, h=3, $fn=32); }
        translate([0,0,-1]) cube([11, 4, 12], center=true);
    }
}
module ecl_capots_douilles() { ecl_capots(); ecl_douilles(); }

// ============================================================ AMPOULES (repère local : axe +Z, plan de référence z=0)
// H7 — culot PX26d : collerette à ergot unique, corps plastique, deux languettes plates
module ecl_h7_metal() {
    translate([0,0,-1]) linear_extrude(height=1) difference() {
        union() { circle(13, $fn=48); translate([9, -4]) square([8.5, 8]); }
        translate([-13.5, -3]) square([2.5, 6]);
    }
    cylinder(r=6, h=9, $fn=32);
    translate([0,0,6.5]) cylinder(r=6.7, h=1.2, $fn=32);
    for (x=[-3.6, 3.6]) translate([x, 0, -19]) cube([0.8, 6.3, 10], center=true);
}
module ecl_h7_plastique() {
    translate([0,0,-15]) linear_extrude(height=14) rrect(18, 11, 3);
    translate([0,0,38]) cylinder(r=4.2, h=1.2, $fn=24);                  // pastille anti-éblouissement
}
module ecl_h7_verre() ecl_capsule(4.75, 8.5, 38.5);
// H1 — culot P14.5s : plaquette estampée, douille Ø14,5, fil unique à cosse
module ecl_h1_metal() {
    translate([0,0,-0.8]) linear_extrude(height=0.8) difference() {
        offset(r=1.5, $fn=12) offset(delta=-1.5) polygon([[-9,-6.5],[11,-6.5],[13.5,0],[11,6.5],[-9,6.5]]);
        translate([-10, -1.5]) square([3, 3]);
    }
    translate([0,0,-9]) cylinder(r=7.25, h=8.3, $fn=40);
    cylinder(r=5.8, h=5, $fn=32);
    translate([0,0,-31]) cube([6.3, 0.8, 8], center=true);                // cosse
}
module ecl_h1_plastique() {
    translate([0,0,-27]) cylinder(r=1.4, h=18.5, $fn=12);                  // fil gainé
    translate([0,0,-28]) cube([8, 3, 4], center=true);
    translate([0,0,42]) cylinder(r=4.3, h=1.2, $fn=24);
}
module ecl_h1_verre() ecl_capsule(5, 4.5, 42.5);
// W5W — culot verre W2.1x9.5d (wedge) : tout verre, fils repliés sur le culot
module ecl_w5w_verre() {
    translate([0,0,-8]) linear_extrude(height=8.2) rrect(9.5, 2.8, 0.8);
    rotate_extrude($fn=32) polygon([[0,0],[3.5,0],[4.2,2.5],[5,4.5],[5,11.5],[4,14.8],[2.2,16.4],[0,16.8]]);
}
module ecl_w5w_metal() for (s=[-1,1]) translate([s*2.6, s*1.5, -4.5]) cube([0.6, 0.3, 7], center=true);
// PY21W (BAU15s, ergots décalés à 150°, verre ambre) et P21/5W (BAY15d, ergots à hauteurs différentes, 2 plots)
module ecl_baionnette(pins, plots) {
    rotate_extrude($fn=40) polygon([[0,-18],[7.5,-18],[7.5,-3],[7.9,-2.5],[7.9,-1],[7.3,0],[0,0]]);
    for (p=pins) rotate(p[0]) translate([7.2, 0, p[1]]) rotate([0,90,0]) cylinder(r=1, h=2.6, $fn=12);
    for (x=plots) translate([x, 0, -20]) cylinder(r=1.8, h=2.1, $fn=16);
    translate([0,0,-19]) cylinder(r=5.5, h=1.1, $fn=32);
}
module ecl_ampoule_21w_verre() rotate_extrude($fn=48) polygon(concat(   // ampoule sphérique Ø 26 à col
    [[0,-1],[6.6,-1],[6.6,4]], [for (a=[-60:10:90]) [13*cos(a), 19+13*sin(a)]]));
module ecl_py21w_metal() ecl_baionnette([[0,-12.5],[150,-12.5]], [0]);
module ecl_p21_5w_metal() ecl_baionnette([[0,-12.5],[180,-14.5]], [-2.8, 2.8]);
module ecl_p21w_metal() ecl_baionnette([[0,-12.5],[180,-12.5]], [0]);          // P21W : BA15s, ergots alignés, 1 plot
// H11 — culot plastique PGJ19-2 coudé
module ecl_h11_plastique() {
    translate([0,0,-2]) linear_extrude(height=2) union() {
        circle(12.5, $fn=48);
        for (a=[0,115,235]) rotate(a) translate([10,-3.5]) square([7.5, a==0 ? 7 : 5]);
    }
    translate([0,0,-14]) cylinder(r=9, h=12.1, $fn=40);
    hull() { translate([0,0,-14]) cylinder(r=8, h=1, $fn=32); translate([0,-26,-15]) cube([16, 4, 18], center=true); }
    difference() {
        translate([0,-30,-15]) cube([16, 10, 18], center=true);
        translate([0,-33,-15]) cube([12, 10, 12], center=true);
    }
    translate([0,0,31.2]) cylinder(r=4.3, h=1.2, $fn=24);
}
module ecl_h11_metal() { cylinder(r=6.5, h=6, $fn=32); translate([0,0,4]) cylinder(r=7, h=1, $fn=32); }
module ecl_h11_verre() ecl_capsule(4.8, 5.5, 31.5);
// C5W — navette SV8.5-8, longueur 36
module ecl_c5w_verre() translate([0,0,-13]) rotate_extrude($fn=32)
    polygon([[0,0],[3.6,0],[5,2],[5,24],[3.6,26],[0,26]]);
module ecl_c5w_metal() for (s=[-1,1]) mirror([0,0,s<0?1:0]) translate([0,0,12])
    rotate_extrude($fn=32) polygon([[0,0],[4.4,0],[4.4,3],[1.5,5.5],[0.9,6],[0,6]]);

// implantation des ampoules
module ecl_place_h7()  ecl_ax([ecl_apex(ECL_CR)-2, ECL_CR[0], ECL_CR[1]]) children();
module ecl_place_h1()  ecl_ax([ecl_apex(ECL_RT)-2, ECL_RT[0], ECL_RT[1]]) children();
module ecl_place_w5w() ecl_ax([-95, ECL_VE[0], ECL_VE[1]]) children();
module ecl_place_py21w_av() ecl_ax([-107, ECL_CL[0], ECL_CL[1]]) children();
module ecl_place_py21w_ar() translate(ECL_AR) ecl_axn([ECL_ARCL[4], ECL_ARCL[0], ECL_ARCL[1]]) children();
module ecl_place_p21_5w()   translate(ECL_AR) ecl_axn([ECL_ARST[4], ECL_ARST[0], ECL_ARST[1]]) children();
module ecl_place_p21w()     translate(ECL_AR) ecl_axn([ECL_ARRE[4], ECL_ARRE[0], ECL_ARRE[1]]) children();
module ecl_place_h11() translate(ECL_AB) ecl_ax([-50, 0, 0]) children();
module ecl_place_c5w() translate(ECL_PL + [0,0,7.6]) rotate([90,0,0]) children();

module ampoule_h7_metal()     ecl_place_h7() ecl_h7_metal();
module ampoule_h7_plastique() ecl_place_h7() ecl_h7_plastique();
module ampoule_h7_verre()     ecl_place_h7() ecl_h7_verre();
module ampoule_h1_metal()     ecl_place_h1() ecl_h1_metal();
module ampoule_h1_plastique() ecl_place_h1() ecl_h1_plastique();
module ampoule_h1_verre()     ecl_place_h1() ecl_h1_verre();
module ampoule_w5w_verre()    ecl_place_w5w() ecl_w5w_verre();
module ampoule_w5w_metal()    ecl_place_w5w() ecl_w5w_metal();
module ampoule_py21w_av_metal() ecl_place_py21w_av() ecl_py21w_metal();
module ampoule_py21w_av_verre() ecl_place_py21w_av() ecl_ampoule_21w_verre();
module ampoule_py21w_ar_metal() ecl_place_py21w_ar() ecl_py21w_metal();
module ampoule_py21w_ar_verre() ecl_place_py21w_ar() ecl_ampoule_21w_verre();
module ampoule_p21_5w_metal() ecl_place_p21_5w() ecl_p21_5w_metal();
module ampoule_p21_5w_verre() ecl_place_p21_5w() ecl_ampoule_21w_verre();
module ampoule_p21w_metal()   ecl_place_p21w() ecl_p21w_metal();
module ampoule_p21w_verre()   ecl_place_p21w() ecl_ampoule_21w_verre();
module ampoule_h11_plastique() ecl_place_h11() ecl_h11_plastique();
module ampoule_h11_metal()    ecl_place_h11() ecl_h11_metal();
module ampoule_h11_verre()    ecl_place_h11() ecl_h11_verre();
module ampoule_c5w_verre()    ecl_place_c5w() ecl_c5w_verre();
module ampoule_c5w_metal()    ecl_place_c5w() ecl_c5w_metal();

// ============================================================ CORRECTEUR DE PORTÉE (moteur de réglage)
module correcteur_corps() ecl_axn([ECL_XB-3, ECL_COR[0], ECL_COR[1]]) {
    difference() {   // embase à baïonnette
        union() {
            cylinder(r=24, h=5, $fn=48);
            for (a=[30,150,270]) rotate(a) translate([24,0,0]) linear_extrude(height=5) rrect(10, 9, 2);
        }
        for (a=[30,150,270]) rotate(a) translate([26,0,-1]) cylinder(r=1.8, h=7, $fn=12);
    }
    translate([0,0,5-eps]) rcyl(21, 42, 5, 48);
    translate([0,0,47-eps]) cylinder(r=12, h=4, $fn=32);
    // prise électrique 3 voies
    difference() {
        translate([0,-26,30]) rbox([18, 22, 24], 2.5);
        translate([0,-33,30]) cube([13, 14, 17], center=true);
    }
    translate([0,-19,30]) cube([14, 6, 18], center=true);
}
module correcteur_tige() ecl_ax([ECL_XB-3, ECL_COR[0], ECL_COR[1]]) {
    cylinder(r=4, h=48, $fn=24);
    translate([0,0,52]) sphere(6.2, $fn=32);
    translate([0,0,8]) cylinder(r=5.5, h=3, $fn=6);
}

// ============================================================ PROJECTEUR ANTIBROUILLARD (rond Ø 90, ampoule H11)
module antibrouillard_boitier() translate(ECL_AB) ecl_axn([-1, 0, 0]) {              // coque : l'ampoule se verrouille au dos, son connecteur reste dehors
    rotate_extrude($fn=fn_mid) polygon([[45,1],[47.5,1],[47.5,9],[34.5,33],[24,46],[18.5,49],[13,49],[13,46.5],[21,42.7],[31,30.5],[44.3,9],[44.3,4]]);
    difference() {
        union() {
            for (a=[90, 210, 330]) rotate(a) translate([0,0,14]) difference() {     // oreilles de fixation
                hull() { translate([52,0,0]) cylinder(r=7, h=6, $fn=24); translate([40,0,0]) cylinder(r=9, h=6, $fn=24); }
                translate([53,0,-1]) cylinder(r=3, h=8, $fn=16);
            }
            translate([0, 52, 26]) rotate([90,0,0]) cylinder(r=4, h=16, $fn=24);     // vis de réglage
        }
        rotate_extrude($fn=fn_mid) polygon([[0,-1],[45,-1],[45,9],[32,30.5],[22,42.7],[13,48],[0,48]]);
    }
}
module antibrouillard_reflecteur() translate(ECL_AB) ecl_ax([-50, 0, 0]) difference() {
    ecl_bol(13, 43, 11);
}
module antibrouillard_glace() translate(ECL_AB) ecl_ax([-2, 0, 0]) difference() {
    rotate_extrude($fn=fn_mid) polygon([[0,4],[44.5,0],[46,0],[46,3.5],[0,7.5]]);
    for (i=[-4:4]) translate([i*9, 0, 5.5]) cube([0.8, 90, 3], center=true);   // stries optiques
}

// ============================================================ RÉPÉTITEUR LATÉRAL (aile avant, face vers -Y)
module ecl_rep_ovale(a, b) scale([a, b]) circle(1, $fn=48);
module repetiteur_corps() ecl_axy(ECL_REP) {
    translate([0,0,-24]) linear_extrude(height=24) ecl_rep_ovale(30, 11);
    translate([0,0,-1]) linear_extrude(height=2) ecl_rep_ovale(36, 14);
    for (s=[-1,1]) translate([s*26, 0, -15]) rotate([0, s*14, 0]) cube([2, 8, 18], center=true);   // agrafes
    translate([0,0,-36]) cylinder(r=7, h=13, $fn=24);                                              // douille WY5W
}
module repetiteur_glace() ecl_axy(ECL_REP) translate([0,0,1-eps]) intersection() {
    scale([36, 14, 7]) sphere(1, $fn=48);
    translate([-40,-20,0]) cube([80, 40, 10]);
}

// ============================================================ FEU ARRIÈRE DROIT (glace vers -X)
ECL_R2   = 1300;               // rayon en plan de la glace arrière
ECL_ARX  = 60;                 // fond du boîtier (repère local du feu)
ECL_ARST = [-80, 5, 45, 14, 30];   // cellule stop / position (P21/5W) [y, z, r, focale, plan d'ampoule]
ECL_ARCL = [72, 8, 31, 9, 0];      // cellule clignotant (PY21W), derrière la glace blanche
ECL_ARRE = [137, 5, 27, 9, -11];   // cellule feu de recul (P21W)
ECL_ARCELLS = [ECL_ARST, ECL_ARCL, ECL_ARRE];
ECL_AR_SEP = 35;               // séparation glace rouge / glace blanche (y local)
function ecl_xr(y) = -60 + ECL_R2 - sqrt(ECL_R2*ECL_R2 - (y-170)*(y-170));
function ecl_ar_bouche(c) = ecl_xr(c[0]-c[2]) + 7;            // bouche de cellule : suit le galbe de la glace
function ecl_ar_apex(c) = ecl_ar_bouche(c) + c[2]*c[2]/(4*c[3]);
module ecl_ar_plan2d(d=0, fx=0) offset(r=8, $fn=24) offset(delta=-8-d) polygon(concat(
    [for (i=[0:28]) let(y=-190 + i*360/28) [ecl_xr(y)+fx, y]],
    [[ECL_ARX, 170], [ECL_ARX, -150], [30, -190]]));
module ecl_ar_face2d(d=0) offset(r=22, $fn=40) offset(delta=-22-d)
    polygon([[-190,-55],[170,-50],[170,40],[60,62],[-190,75]]);
module ecl_ar_vol(d=0, fx=3) intersection() {
    translate([0,0,-100]) linear_extrude(height=200) ecl_ar_plan2d(d, fx);
    hull() { ecl_xext(-200, ECL_ARX-d-8) ecl_ar_face2d(d); ecl_xext(ECL_ARX-d-1, ECL_ARX-d) ecl_ar_face2d(d+8); }
}
module feu_arriere_boitier() translate(ECL_AR) difference() {
    union() {
        ecl_ar_vol(0);
        for (p=[[-150,40],[40,-42],[150,-36]]) translate([ECL_ARX-1, p[0], p[1]]) rotate([0,90,0]) {   // goujons M5
            cylinder(r=7, h=6, $fn=24); cylinder(r=2.5, h=22, $fn=16);
        }
    }
    intersection() {
        translate([0,0,-100]) linear_extrude(height=200) ecl_ar_plan2d(3, -80);
        ecl_xext(-200, ECL_ARX-3) ecl_ar_face2d(3);
    }
    translate([ECL_ARX-10, 15, 0]) rotate([0,90,0]) linear_extrude(height=20) rrect(64, 284, 10);   // ouverture du porte-lampe
}
module feu_arriere_reflecteurs() translate(ECL_AR) {
    for (c=ECL_ARCELLS) ecl_axn([ecl_ar_apex(c), c[0], c[1]]) ecl_bol(16, c[2], c[3]);
    difference() {   // masque galbé, parallèle à la glace
        intersection() {
            translate([-60+ECL_R2, 170, -100]) linear_extrude(height=200) arc2d(ECL_R2-7, ECL_R2-5, 180.3, 205, 64);
            ecl_xext(-200, 100) ecl_ar_face2d(2.9);
        }
        for (c=ECL_ARCELLS) ecl_ax([-100, c[0], c[1]]) cylinder(r=c[2]-0.5, h=200, $fn=fn_mid);
    }
}
module ecl_ar_glace(rouge) translate(ECL_AR) intersection() {
    translate([-60+ECL_R2, 170, -100]) linear_extrude(height=200) arc2d(ECL_R2-3, ECL_R2, 180+0.5, 180+25, 64);
    ecl_xext(-200, 100) ecl_ar_face2d(0.6);
    if (rouge) translate([-200, -300, -100]) cube([400, 300+ECL_AR_SEP-0.6, 200]);
    else       translate([-200, ECL_AR_SEP+0.6, -100]) cube([400, 300, 200]);
}
module feu_arriere_glace_rouge()   ecl_ar_glace(true);
module feu_arriere_glace_blanche() ecl_ar_glace(false);
// porte-lampe (platine à baïonnettes, clipsée par l'intérieur du coffre)
module feu_arriere_porte_lampe() translate(ECL_AR) {
    difference() {
        union() {
            translate([ECL_ARX, 15, 0]) rotate([0,90,0]) linear_extrude(height=4) rrect(68, 288, 12);       // platine en appui sur le fond du boîtier
            for (c=ECL_ARCELLS) ecl_ax([c[4]+3, c[0], c[1]]) cylinder(r=12, h=ECL_ARX+4-c[4]-3, $fn=40);   // douilles
            translate([ECL_ARX+14, 15, -8]) rbox([20, 30, 24], 3);                                  // connecteur
            for (s=[-1,1]) translate([ECL_ARX+6, 15+s*128, 0]) rbox([6, 10, 30], 2);                // pattes de clip
        }
        for (c=ECL_ARCELLS) ecl_ax([c[4], c[0], c[1]]) cylinder(r=7.7, h=22, $fn=32);
        for (p=[[40,-42],[150,-36]]) translate([ECL_ARX-5, p[0], p[1]]) rotate([0,90,0]) cylinder(r=7.5, h=20, $fn=24);   // passages des goujons
        translate([ECL_ARX+20, 15, -8]) cube([14, 24, 16], center=true);
    }
}

// ============================================================ FEU DE PLAQUE (lentille vers le bas)
module feu_plaque_corps() translate(ECL_PL) {
    difference() {
        union() {
            translate([0,0,8]) rbox([30, 74, 18], 4);
            for (s=[-1,1]) translate([0, s*39, 8]) cube([10, 6, 12], center=true);                   // ressorts de clip
            translate([0, 0, 16.9]) cylinder(r=9, h=10, $fn=24);                                     // prise
        }
        translate([0,0,3.25]) cube([22, 60, 20.5], center=true);
    }
    for (s=[-1,1]) translate([0, s*19, 9]) cube([8, 2, 11], center=true);                            // contacts de la navette
}
module feu_plaque_glace() translate(ECL_PL) translate([0,0,-1]) linear_extrude(height=3) difference() {
    rrect(28, 72, 4);
    for (i=[-5:5]) translate([0, i*6]) square([24, 0.6], center=true);
}

// ============================================================ TROISIÈME FEU STOP (à LED, haut de lunette)
module troisieme_stop_corps() translate(ECL_3S) difference() {
    union() {
        hull() { translate([8,0,0]) rbox([30, 240, 26], 6); translate([20,0,-2]) rbox([10, 220, 16], 4); }
        for (s=[-1,1]) translate([20, s*80, 10]) cylinder(r=2.5, h=16, $fn=16);                    // goujons
        translate([24, 0, 0]) rbox([14, 20, 14], 2);                                                // prise
    }
    translate([-10,0,0]) cube([14, 226, 16], center=true);
}
module troisieme_stop_glace() translate(ECL_3S) translate([-7,0,0]) difference() {
    rbox([4, 228, 18], 1.5);
    for (i=[-9:9]) translate([-2, i*11.5, 0]) cube([1, 0.6, 20], center=true);
}
