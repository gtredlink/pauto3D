// Thème EMBIELLAGE — 4 cylindres en ligne essence, distribution par chaîne.
// Alésage 78, course 83,6, entraxe des cylindres 85, bielles de 138,5 à chapeau fracturé et pied trapézoïdal.
// Repère : axe du vilebrequin = X (distribution vers -X, volant vers +X), cylindres vers +Z.
// Origine : centre du vilebrequin, au milieu du palier n°3. Pièces dessinées en position montée : pistons 1 et 4 au point
// mort haut, 2 et 3 au point mort bas. Plan de joint de culasse à z = 210,3 (repris par culasse.scad).
// Le bloc est un contexte en demi-coupe (côté y > 0) : tout l'attelage reste visible depuis l'avant (-Y).
include <common.scad>

STROKE_R = 41.8;   // rayon de manivelle (course 83,6)
ROD      = 138.5;  // entraxe de bielle
PITCH    = 85;     // entraxe des cylindres
MAIN_R   = 24;     // tourillons Ø 48
PIN_R    = 21.5;   // manetons Ø 43
MAIN_W   = 20;
PIN_W    = 22;
SHELL_T  = 1.8;    // épaisseur des demi-coussinets
BORE_R   = 39;     // alésage Ø 78
COMP_H   = 30;     // hauteur de compression (axe -> calotte)
PISTON_PIN_R = 10; // axe de piston Ø 20
ROD_W    = 21.4;   // largeur de tête de bielle
ROD_BOLT = 29;     // vis de bielle : demi-entraxe
CAP_BOLT = 37;     // vis de palier : demi-entraxe
NOSE_R   = 19;     // nez de vilebrequin
DECK     = STROKE_R + ROD + COMP_H;

function px(i) = -1.5*PITCH + PITCH*i;           // manetons
function mx(k) = -2*PITCH + PITCH*k;             // tourillons
function th(i) = [0,180,180,0][i];               // calage 1-4 / 2-3
function pin_z(i) = STROKE_R*cos(th(i));
function piston_z(i) = pin_z(i) + ROD;

module to_yz() multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();   // dessin 2D (Y,Z), extrusion selon X
module xcyl(x0, x1, r, fn=fn_mid) translate([x0,0,0]) rotate([0,90,0]) cylinder(r=r, h=x1-x0, $fn=fn);
module xtube(x0, x1, ri, ro, fn=fn_hi) difference() { xcyl(x0, x1, ro, fn); xcyl(x0-1, x1+1, ri, fn); }
module on_x(x0)  translate([x0,0,0]) rotate([0, 90,0]) children();   // repère local z -> +X
module on_xn(x0) translate([x0,0,0]) rotate([0,-90,0]) children();   // repère local z -> -X
module xrev(fn=fn_hi) rotate([0,90,0]) rotate_extrude($fn=fn) children();   // profil 2D [rayon, x]
// vis à embase : tête sous z=0, tige vers +z ; filetage suggéré par des gorges
module vis_embase(r, l, s, hh, rf, filet) {
    translate([0,0,-1.8]) cylinder(r=rf, h=1.8, $fn=32);
    translate([0,0,-hh]) intersection() { hex(s, hh-1.8+eps); cylinder(r1=s/2, r2=s/2+hh, h=hh, $fn=32); }
    rotate_extrude($fn=20) polygon(concat([[0,-eps],[r-0.35,-eps],[r-0.35,l-filet]],
        [for (z=[l-filet:2:l-2.5]) each [[r,z+0.6],[r-0.5,z+1.6]]], [[r-1,l],[0,l]]));
}

// ============================================================ VILEBREQUIN
// bras : joue de maneton, bossage de tourillon et contrepoids en éventail
module bras2d() offset(r=-7) offset(delta=7) offset(r=5) offset(delta=-5) union() {
    hull() { circle(33, $fn=64); translate([0, STROKE_R]) circle(28, $fn=64); }
    intersection() { circle(66, $fn=128); polygon([[24,8], [62,-24], [66,-90], [-66,-90], [-62,-24], [-24,8]]); }
}
BRAS_T = (PITCH - MAIN_W - PIN_W)/2 - 2;
// s = +1 : le tourillon est du côté des x décroissants. Joue taillée en biais côté tourillon (allègement de forge).
module bras(xm, s, a) translate([xm,0,0]) scale([s,1,1]) difference() {
    to_yz() rotate(a) {
        translate([0,0,2.5]) linear_extrude(height=BRAS_T-5) bras2d();
        translate([0,0,1]) linear_extrude(height=BRAS_T-2) offset(delta=-1) bras2d();
        linear_extrude(height=BRAS_T) offset(delta=-2.5) bras2d();
    }
    rotate([a,0,0]) translate([0,0,36]) rotate([0,22,0]) translate([-60,-50,0]) cube([60,100,60]);
}
module percages_huile() {
    for (i=[0:3]) let(s=cos(th(i)), a=[px(i)-3, 0, pin_z(i)+s*23], b=[mx(i)+3, 0, -s*22]) rod(a+(a-b)*0.05, b-(a-b)*0.05, 2.6, 16);
    for (k=[0:4]) translate([mx(k),0,0]) rotate([35,0,0]) cylinder(r=2.6, h=60, center=true, $fn=16);
}
module vilebrequin_corps() difference() {
    union() {
        for (i=[0:3]) {
            bras(mx(i)+MAIN_W/2+1-eps, 1, th(i));
            bras(mx(i+1)-MAIN_W/2-1+eps, -1, th(i));
        }
        xrev() polygon([[0,-257],[NOSE_R-1.5,-257],[NOSE_R,-255.5],[NOSE_R,-185],[25,-185],[26,-184],[26,-180.9],[0,-180.9]]);   // nez : pignon et poulie contre l'épaulement
        xrev() polygon([[0,180.9],[54,180.9],[54,184],[44,184],[44,199],[43,200],[20,200],[20,204],[19,205],[0,205]]);             // appui de cible, portée de joint, centrage du volant
    }
    percages_huile();
    translate([-258, -2.5, 15.5]) cube([70, 5, 6]);                                                                    // rainure de clavette
    for (k=[0:7]) rotate([k*45+22.5,0,0]) translate([184.5, 0, 31]) rotate([0,90,0]) cylinder(r=5.05, h=20, $fn=24);   // 8 taraudages de volant
    for (k=[0:2]) rotate([k*120,0,0]) translate([179, 0, 49]) rotate([0,90,0]) cylinder(r=2.1, h=8, $fn=16);           // fixation de la cible
    xcyl(190, 206, 13);
    xcyl(-258, -216, 7.05, 32);                                                                                       // taraudage de la vis de poulie
    for (w=[[-138,0],[-117+3,0],[138,0],[114,0]]) translate([w[0]*1.0, 0, -67]) cylinder(r=4.5, h=11, $fn=24);          // perçages d'équilibrage dans les contrepoids
}
// portée rectifiée : congés de raccordement et faces d'appui latérales
module portee(xc, w, r, rj) translate([xc,0,0]) xrev() let(f=1.5) polygon(concat(
    [[0,-w/2-1],[rj,-w/2-1],[rj,-w/2]],
    [for (i=[0:2]) let(a=i*45) [r+f-f*sin(a), -w/2+f-f*cos(a)]],
    [for (i=[2:-1:0]) let(a=i*45) [r+f-f*sin(a), w/2-f+f*cos(a)]],
    [[rj,w/2],[rj,w/2+1],[0,w/2+1]]));
module vilebrequin_portees() difference() {
    union() {
        for (k=[0:4]) portee(mx(k), MAIN_W, MAIN_R, k==2 ? 37 : 32);
        for (i=[0:3]) translate([0,0,pin_z(i)]) portee(px(i), PIN_W, PIN_R, 26);
    }
    percages_huile();
}
module clavette() hull() { translate([-248,-2.45,15.55]) cube([58,4.9,4.6]); translate([-247.5,-2,15.55]) cube([57,4,5.4]); }

// ============================================================ COUSSINETS ET CALES
// ergot : languette au plan de joint, côté +Y ; le jeu j sert à tailler l'encoche correspondante
module ergot(ro, haut, j=0) translate([-6-j, ro-0.5, haut ? -j : -4-j]) cube([5+2*j, 1.5+j, 4+2*j]);
module demi_coquille(x, z, ri, w, haut, rainure) translate([x,0,z]) {
    difference() {
        xrev() polygon([[ri+0.5,-w/2],[ri+SHELL_T,-w/2],[ri+SHELL_T,w/2],[ri+0.5,w/2],[ri,w/2-0.6],[ri,-w/2+0.6]]);
        translate([0, 0, haut ? -50 : 50]) cube([w+4, 100, 100], center=true);
        if (rainure) {
            xtube(-1.8, 1.8, ri-1, ri+0.8);
            for (a=[-35,35]) rotate([a,0,0]) scale([1,1,1]) cylinder(r=2.4, h=40, $fn=20);
        }
    }
    ergot(ri+SHELL_T, haut);
}
module coussinets_palier_sup() for (k=[0:4]) demi_coquille(mx(k), 0, MAIN_R+0.03, 16.6, true, true);
module coussinets_palier_inf() for (k=[0:4]) demi_coquille(mx(k), 0, MAIN_R+0.03, 16.6, false, false);
module coussinets_bielle_sup() for (i=[0:3]) demi_coquille(px(i), pin_z(i), PIN_R+0.03, 18, true, false);
module coussinets_bielle_inf() for (i=[0:3]) demi_coquille(px(i), pin_z(i), PIN_R+0.03, 18, false, false);
CALE_X0 = 7.5; CALE_X1 = 9.9;
// demi-lunes du palier 3, logées dans le bloc ; rainures de graissage sur la face tournée vers le vilebrequin
module cale(s) scale([s,1,1]) difference() {
    xtube(CALE_X0, CALE_X1, MAIN_R+2.5, MAIN_R+12.5);
    translate([0,0,-50]) cube([30, 100, 100], center=true);
    for (a=[-28, 28]) rotate([a,0,0]) translate([CALE_X1, 0, MAIN_R+8]) cube([1.6, 4, 20], center=true);
}
module cale_avant() cale(-1);
module cale_arriere() cale(1);

// ============================================================ BIELLES (forgées, chapeau fracturé, pied trapézoïdal)
module tete2d() difference() {
    offset(r=-4) offset(delta=4) union() {
        circle(30, $fn=96);
        offset(r=2) offset(delta=-2) polygon([[-37,-21],[37,-21],[37,10],[30,24],[-30,24],[-37,10]]);
        hull() { translate([-19, 26]) square([38, 1]); translate([-12, 46]) square([24, 1]); }
    }
    circle(PIN_R+SHELL_T+0.03, $fn=fn_hi);
}
module tete_volume() difference() {
    union() { linear_extrude(height=ROD_W-2, center=true) tete2d(); linear_extrude(height=ROD_W, center=true) intersection() { offset(delta=-1) tete2d(); translate([-50,-50]) square([100,80]); } }
    cylinder(r=PIN_R+SHELL_T+0.03, h=40, center=true, $fn=fn_hi);
    for (y=[-1,1]) translate([y*ROD_BOLT, -40, 0]) rotate([-90,0,0]) cylinder(r=4.15, h=57, $fn=24);
    for (y=[-1,1]) translate([y*(ROD_BOLT+2), -31, 0]) cube([18, 20, 40], center=true);                       // appui des têtes de vis
    to_yz_inv() { ergot(PIN_R+SHELL_T, true, 0.15); ergot(PIN_R+SHELL_T, false, 0.15); }
}
module to_yz_inv() multmatrix([[0,1,0,0],[0,0,1,0],[1,0,0,0],[0,0,0,1]]) children();
module fut2d(e=0) polygon([[-15+e,24+e],[15-e,24+e],[9.8-e,ROD-10-e],[-9.8+e,ROD-10-e]]);
module bielle_fut() difference() {
    union() {
        linear_extrude(height=14.5, center=true) offset(r=2) offset(delta=-2) fut2d();
        hull() { translate([-14,24,-ROD_W/2+1]) cube([28,3,ROD_W-2]); translate([-12.9,56,-7.2]) cube([25.8,1,14.4]); }      // fondu tête / fût
    }
    for (s=[-1,1]) translate([0,0,s*7.25]) hull() {                                                             // gorges : section en I
        linear_extrude(height=0.01) offset(r=2.5) offset(delta=-2.5) polygon([[-9.6,45],[9.6,45],[6.3,ROD-22],[-6.3,ROD-22]]);
        translate([0,0,-s*5]) linear_extrude(height=0.01) offset(r=2) offset(delta=-2) polygon([[-8,48],[8,48],[5,ROD-25],[-5,ROD-25]]);
        translate([0,0,s*4]) linear_extrude(height=0.01) offset(r=2.5) offset(delta=-2.5) polygon([[-10.6,43],[10.6,43],[7.2,ROD-20],[-7.2,ROD-20]]);
    }
    cylinder(r=PIN_R+SHELL_T+0.5, h=40, center=true, $fn=fn_mid);
}
module bielle_pied() intersection() {
    translate([0, ROD, 0]) linear_extrude(height=30, center=true) hull() { circle(15, $fn=64); translate([0,-15]) square([19.6, 8], center=true); }
    multmatrix([[0,0,1,-20],[0,1,0,ROD],[1,0,0,0],[0,0,0,1]]) linear_extrude(height=40) polygon([[-7.2,-20],[7.2,-20],[10.6,-13],[10.6,-9],[6,15.5],[-6,15.5],[-10.6,-9],[-10.6,-13]]);
}
module bielle_corps_seul() difference() {
    union() {
        intersection() { tete_volume(); translate([-60, 0, -20]) cube([120, 60, 40]); }
        bielle_fut();
        bielle_pied();
    }
    translate([0, ROD, 0]) cylinder(r=PISTON_PIN_R+2, h=40, center=true, $fn=64);
    translate([0, ROD+8, 0]) rotate([-90,0,0]) cylinder(r=2, h=12, $fn=16);                                      // trou de graissage du pied
}
module bague_pied_seule() difference() {
    intersection() {
        translate([0, ROD, 0]) cylinder(r=PISTON_PIN_R+2, h=30, center=true, $fn=64);
        multmatrix([[0,0,1,-20],[0,1,0,ROD],[1,0,0,0],[0,0,0,1]]) linear_extrude(height=40) polygon([[-10.6,-15],[10.6,-15],[10.6,-9],[6,15.5],[-6,15.5],[-10.6,-9]]);
    }
    translate([0, ROD, 0]) cylinder(r=PISTON_PIN_R+0.03, h=40, center=true, $fn=64);
}
module bielles_corps()    for (i=[0:3]) translate([px(i),0,pin_z(i)]) to_yz() bielle_corps_seul();
module bielles_bagues()   for (i=[0:3]) translate([px(i),0,pin_z(i)]) to_yz() bague_pied_seule();
module bielles_chapeaux() for (i=[0:3]) translate([px(i),0,pin_z(i)]) to_yz() intersection() { tete_volume(); translate([-60, -60, -20]) cube([120, 60, 40]); }
module vis_bielle() for (i=[0:3], y=[-1,1]) translate([px(i), y*ROD_BOLT, pin_z(i)-21]) vis_embase(4.1, 36, 10, 9, 7, 20);

// ============================================================ PISTONS
GROOVES = [[23.0, 1.2], [18.6, 1.2], [13.4, 2.0]];   // [cote depuis l'axe, hauteur]
module secteurs(a, r) for (s=[-1,1]) rotate(s*90) polygon([[0,0], [r*cos(a), -r*sin(a)], [r, 0], [r*cos(a), r*sin(a)]]);
module piston_seul() difference() {
    union() {
        difference() {
            translate([0,0,10]) rotate_extrude($fn=fn_hi) polygon([[0,0],[BORE_R-0.1,0],[BORE_R-0.1,COMP_H-10.6],[BORE_R-0.7,COMP_H-10],[0,COMP_H-10]]);     // tête et porte-segments
            translate([0,0,9]) rotate_extrude($fn=fn_mid) polygon([[0,0],[33,0],[33,6],[29,11],[0,12]]);
        }
        difference() {                                                                                    // jupes, côtés poussée et contre-poussée
            translate([0,0,-22]) linear_extrude(height=32+eps) intersection() { difference() { circle(BORE_R-0.1, $fn=fn_hi); circle(BORE_R-3.6, $fn=fn_hi); } secteurs(42, 80); }
        }
        for (s=[-1,1]) translate([s*24.3, 0, -1]) intersection() {                                         // parois reliant jupes et bossages
            translate([0,0,1]) cube([3.6, 58, 24], center=true);
            rotate([0,90,0]) cylinder(r=31, h=10, center=true, $fn=64);
        }
        difference() {                                                                                    // bossages d'axe, face intérieure trapézoïdale
            intersection() {
                union() { rotate([0,90,0]) cylinder(r=14.5, h=70, center=true, $fn=64); translate([0,0,10]) cube([56, 17, 22], center=true); }
                translate([0,0,-20]) cylinder(r=33.8, h=41.5, $fn=fn_mid);
            }
            rotate([90,0,0]) linear_extrude(height=60, center=true) polygon([[-11.5,-30],[11.5,-30],[11.5,-9],[6.8,16],[6.8,30],[-6.8,30],[-6.8,16],[-11.5,-9]]);
        }
    }
    for (g=GROOVES) translate([0,0,g[0]]) difference() { cylinder(r=BORE_R+1, h=g[1], $fn=fn_hi); translate([0,0,-1]) cylinder(r=BORE_R-3.5, h=g[1]+2, $fn=fn_hi); }
    for (k=[0:7]) rotate(k*45+22.5) translate([31, 0, GROOVES[2][0]+1]) rotate([0,90,0]) cylinder(r=0.9, h=6, $fn=12);      // retours d'huile du racleur
    translate([0,0,COMP_H-3]) cylinder(r1=17, r2=23, h=3.1, $fn=fn_mid);                                   // bol de combustion
    for (a=[-1,1], b=[-1,1]) translate([a*15, b*18, COMP_H-1.2]) cylinder(r=13, h=2, $fn=48);              // lamages de soupapes
    translate([-31,0,COMP_H-0.6]) linear_extrude(height=2) polygon([[-5,0],[0,-4],[0,-1.5],[5,-1.5],[5,1.5],[0,1.5],[0,4]]);  // flèche côté distribution
    rotate([0,90,0]) cylinder(r=PISTON_PIN_R+0.03, h=90, center=true, $fn=64);
    for (s=[-1,1]) translate([s*31.6, 0, 0]) rotate([0,90,0]) cylinder(r=PISTON_PIN_R+0.8, h=1.8, center=true, $fn=48);     // gorges de circlips
}
// revêtement anti-friction en graphite sur les deux faces de poussée de la jupe
module jupe_graphite() translate([0,0,-19]) linear_extrude(height=26) intersection() {
    difference() { circle(BORE_R, $fn=fn_hi); circle(BORE_R-0.4, $fn=fn_hi); } secteurs(32, 80); }
module pistons()          for (i=[0:3]) translate([px(i),0,piston_z(i)]) piston_seul();
module pistons_graphite() for (i=[0:3]) translate([px(i),0,piston_z(i)]) jupe_graphite();
// axe creux chanfreiné ; côté = -1 : cylindres 1 et 2, sortis vers -X ; +1 : cylindres 3 et 4, sortis vers +X
module axe_piston(cote) for (i = cote<0 ? [0,1] : [2,3]) translate([px(i),0,piston_z(i)]) xrev(64)
    polygon([[5.5,-29],[7,-30.5],[PISTON_PIN_R-0.7,-30.5],[PISTON_PIN_R-0.02,-29.8],[PISTON_PIN_R-0.02,29.8],[PISTON_PIN_R-0.7,30.5],[7,30.5],[5.5,29]]);
// circlips en fil rond, ouverts ; ext = true : ceux que l'on ôte pour sortir l'axe
module circlips(cote, ext) for (i = cote<0 ? [0,1] : [2,3]) translate([px(i) + cote*(ext?1:-1)*31.6, 0, piston_z(i)])
    rotate([0,90,0]) rotate([0,0,25]) rotate_extrude(angle=310, $fn=64) translate([PISTON_PIN_R-0.1, 0]) circle(0.8, $fn=12);
// segment ouvert ; coupe élargie pour être visible, tiers décalés de 120°
module segment(k) let(g=GROOVES[k], h=g[1]-0.1, r0=BORE_R-3.2, r1=BORE_R+0.05, e=1.6) for (i=[0:3])
    translate([px(i),0,piston_z(i)+g[0]+0.05]) rotate(k*120-150) rotate_extrude(angle=360-e, $fn=fn_hi)
        polygon(k<2 ? [[r0,0],[r1-0.15,0],[r1,h/2],[r1-0.15,h],[r0,h]]
                    : [[r0+0.8,0],[r1,0],[r1,0.5],[r1-1.2,0.6],[r1-1.2,h-0.6],[r1,h-0.5],[r1,h],[r0+0.8,h],[r0+0.8,h-0.5],[r0,h-0.5],[r0,0.5],[r0+0.8,0.5]]);

// ============================================================ GICLEURS DE FOND DE PISTON
GIC_X = 19.5; GIC_Y = 52; GIC_Z = 76;      // hors du balayage de la bielle (|x| > 11) et des bras (rayon 70), sous le plafond du carter
module gicleurs() for (i=[0:3]) translate([px(i)+GIC_X, GIC_Y, GIC_Z]) {
    difference() {
        union() {
            translate([0,0,-9]) rcyl(8, 9-0.02, 0.8);                                                       // corps annulaire, plaqué sous le bloc
            translate([0,0,-9]) linear_extrude(height=3.5) hull() { circle(6, $fn=32); translate([0,13]) circle(3.6, $fn=24); }      // patte d'orientation
        }
        translate([0,0,-10]) cylinder(r=3.9, h=20, $fn=24);
    }
    translate([0, 13, -6]) cylinder(r=1.9, h=9.5, $fn=20);                                                  // pion d'orientation
    translate([0,0,-9]) vis_embase(3.95, 22, 12, 8, 7.4, 12);                                               // vis creuse à clapet, serrée par dessous
    pipe([[0,-6,-4.8], [0,-24,-4.8], [0,-28.2,-3.6], [0,-29.8,-0.6]], 1.8, 14);                             // tube : passe sous la jupe au point mort bas
    translate([0,-29.8,-0.6]) cylinder(r=1.8, h=2.4, $fn=14);
}

// ============================================================ CÔTÉ DISTRIBUTION
module rainure_clavette(l) translate([15, -2.55, -1]) cube([6.2, 5.1, l]);    // en repère on_xn : rayon = +x local
module pignon_chaine() on_xn(-185) difference() {          // pignon de chaîne simple 19 dents, pas 9,525
    union() {
        translate([0,0,1]) intersection() {
            linear_extrude(height=5.3) difference() {
                circle(32.6, $fn=fn_hi);
                for (k=[0:18]) rotate(k*360/19) hull() { translate([28.94, 0]) circle(3.25, $fn=24); translate([34.5, 0]) circle(4.1, $fn=24); }
            }
            rotate_extrude($fn=fn_hi) polygon([[0,0],[31,0],[32.7,1.4],[32.7,3.9],[31,5.3],[0,5.3]]);
        }
        rcyl(24.5, 18, 0.8, fn_mid);
    }
    translate([0,0,-1]) cylinder(r=NOSE_R+0.03, h=30, $fn=fn_hi);
    rainure_clavette(30);
}
module bague_etancheite(ri, ro, w) rotate_extrude($fn=fn_hi)
    polygon([[ri,0.8],[ri+0.6,0],[ro-0.5,0],[ro,0.5],[ro,w-0.5],[ro-0.5,w],[ri+5,w],[ri+5,w-1.2],[ri+3,w-1.2],[ri+3,w-3.2],[ri+1,w-3.6],[ri,1.6]]);
module joint_avant()   on_xn(-206) bague_etancheite(24.03, 35, 7);
module joint_arriere() on_x(190) bague_etancheite(44.03, 56, 8);
module poulie_damper() on_xn(-203) difference() {
    union() {                                                                         // manchon (portée du joint), voile, moyeu et jante reliés par l'anneau caoutchouc
        rotate_extrude($fn=fn_hi) polygon([[NOSE_R+0.03,0],[23,0],[24,1],[24,17],[30,19],[30,30],[46,31],[46,22],[50,22],[50,46],[46,46],[46,39],[30,38],[30,56],[29,57],[NOSE_R+0.03,57]]);
        rotate_extrude($fn=fn_hi) polygon(concat([[54,20],[69,20],[70,21],[70,22.5]], [for (i=[0:5]) let(z=22.9+i*3.56) each [[70,z],[67.3,z+1.45],[67.3,z+2.1],[70,z+3.5]]], [[70,46.5],[69,47.5],[54,47.5]]));
    }
    for (k=[0:4]) at_polar(38, k*72+36, 20) cylinder(r=5.5, h=30, $fn=32);
    translate([0,0,0]) rainure_clavette(60);
    translate([69.6, 0, 47]) cube([4, 1.6, 8], center=true);                            // repère de point mort haut
}
module poulie_lisse() on_xn(-203) difference() {                                          // hybride sans courroie d'accessoires : jante sans gorges
    union() {
        rotate_extrude($fn=fn_hi) polygon([[NOSE_R+0.03,0],[23,0],[24,1],[24,17],[30,19],[30,30],[46,31],[46,22],[50,22],[50,46],[46,46],[46,39],[30,38],[30,56],[29,57],[NOSE_R+0.03,57]]);
        rotate_extrude($fn=fn_hi) polygon([[54,20],[69,20],[70,21],[70,46.5],[69,47.5],[54,47.5]]);
    }
    for (k=[0:4]) at_polar(38, k*72+36, 20) cylinder(r=5.5, h=30, $fn=32);
    rainure_clavette(60);
    translate([69.6, 0, 47]) cube([4, 1.6, 8], center=true);
}
module poulie_caoutchouc() on_xn(-203) difference() {
    translate([0,0,22]) cylinder(r=54, h=24, $fn=fn_hi); translate([0,0,21]) cylinder(r=50, h=26, $fn=fn_hi);
}
module vis_poulie() on_xn(-260) {
    rcyl(23, 5, 1, 48);
    translate([0,0,5-eps]) intersection() { hex(22, 12); cylinder(r1=22, r2=11, h=12, $fn=48); }
    rotate([180,0,0]) rotate_extrude($fn=32) polygon(concat([[0,-eps],[6.6,-eps],[6.6,10]], [for (z=[10:1.5:38]) each [[7,z+0.3],[7,z+0.7],[6.4,z+1.3]]], [[5.6,41],[0,41]]));
}

// ============================================================ CÔTÉ BOÎTE
module roue_cible() on_x(184) {        // 60-2 dents pour le capteur de régime, plaquée contre l'épaulement
    linear_extrude(height=2.5) difference() {
        union() {
            circle(62, $fn=fn_hi);
            for (k=[0:57]) rotate(k*6) translate([61, -1.5]) square([5, 3]);
        }
        circle(44.03, $fn=fn_hi);
        for (k=[0:2]) rotate(k*120+180) translate([49, 0]) circle(2.2, $fn=16);
        for (k=[0:5]) rotate(k*60+30) translate([53, 0]) scale([1,2]) circle(3, $fn=24);
    }
}
module vis_cible() on_x(184) for (k=[0:2]) rotate(k*120+180) translate([49, 0, 2.5]) { cylinder(r1=4, r2=3.2, h=2, $fn=24); translate([0,0,-5]) cylinder(r=2, h=5+eps, $fn=16); }
module volant() on_x(200) difference() {
    rotate_extrude($fn=fn_hi) polygon([[20.03,0],[52,0],[58,6],[112,6],[118,0],[134.5,0],[136.3,1.5],[136.3,8],[133.95,8],[133.95,28],[132,30],[82,30],[76,24],[24,24],[20.03,20]]);
    for (k=[0:7]) at_polar(31, k*45+22.5, -1) cylinder(r=5.4, h=40, $fn=24);    // passages de vis
    for (k=[0:5]) at_polar(127, k*60, 14) cylinder(r=3.8, h=20, $fn=20);        // taraudages de mécanisme
    for (k=[0:3]) at_polar(96, k*90+15, -1) cylinder(r=5, h=12, $fn=24);        // perçages d'équilibrage
}
module volant_friction() on_x(200) translate([0,0,30-eps]) difference() {
    cylinder(r=121, h=0.4, $fn=fn_hi); translate([0,0,-1]) cylinder(r=83, h=3, $fn=fn_hi);
}
module volant_pions() on_x(200) for (k=[0:2]) at_polar(127, k*120+30, 22) rcyl(4, 16, 0.8, 24);      // pions de centrage du mécanisme
module couronne() on_x(200) translate([0,0,8.02]) intersection() {
    linear_extrude(height=14) difference() {
        N = 120; p = 360/N;
        polygon([for (i=[0:N-1]) let(a=i*p) each [
            [138.6*cos(a-0.32*p), 138.6*sin(a-0.32*p)], [144.8*cos(a-0.12*p), 144.8*sin(a-0.12*p)],
            [144.8*cos(a+0.12*p), 144.8*sin(a+0.12*p)], [138.6*cos(a+0.32*p), 138.6*sin(a+0.32*p)]]]);
        circle(133.98, $fn=fn_hi);
    }
    rotate_extrude($fn=fn_hi) polygon([[130,0],[141.5,0],[145.5,3],[145.5,14],[130,14]]);                 // chanfrein d'engrènement
}
module vis_volant() on_x(224) for (k=[0:7]) at_polar(31, k*45+22.5) difference() {
    union() {
        cylinder(r=7.6, h=1.8, $fn=32);
        translate([0,0,1.8-eps]) rcyl(6.6, 6, 0.8, 24);
        rotate([180,0,0]) rotate_extrude($fn=20) polygon(concat([[0,-eps],[4.6,-eps],[4.6,20]], [for (z=[20:2:34]) each [[5,z+0.6],[4.5,z+1.6]]], [[4,37],[0,37]]));
    }
    translate([0,0,4]) cylinder(r=4.2, h=6, $fn=6);                                                        // empreinte intérieure
}

// ============================================================ CONTEXTE : BLOC EN DEMI-COUPE, CHAPEAUX DE PALIER, PORTE-JOINTS
BX = 179; BORE_CTX = BORE_R + 0.2;
module logement_palier(j=0.05) { xcyl(-250, 250, MAIN_R+0.03+SHELL_T+0.02); for (k=[0:4], h=[true,false]) translate([mx(k),0,0]) ergot(MAIN_R+SHELL_T+0.03, h, 0.15); }
module ctx_bloc() difference() {
    union() {
        difference() {
            translate([-BX,0,0]) to_yz() linear_extrude(height=2*BX) difference() {
                polygon([[0,GIC_Z],[78,GIC_Z],[90,64],[90,0],[104,0],[104,12],[97,16],[97,76],[70,94],[70,DECK],[0,DECK]]);
                offset(r=3) offset(delta=-3) polygon([[-10,106],[62,106],[62,DECK-10],[-10,DECK-10]]);           // chambre d'eau
                translate([GIC_Y, 95]) circle(5, $fn=24);                                                     // rampe d'huile des gicleurs
            }
        }
        for (i=[0:3]) translate([px(i),0,GIC_Z]) intersection() { cylinder(r=43.5, h=DECK-GIC_Z, $fn=fn_mid); translate([-50,0,-1]) cube([100,50,200]); }      // fûts
        for (s=[-1,1]) translate([s*(BX-2.5), 35, (GIC_Z+DECK)/2]) cube([5, 70, DECK-GIC_Z], center=true);
        for (k=[0:4]) translate([mx(k)-9,0,0]) to_yz() linear_extrude(height=18) difference() {                 // cloisons de palier
            polygon([[-50,0],[93,0],[93,60],[78,GIC_Z+1],[0,GIC_Z+1],[0,64],[-34,48],[-50,40]]);
            translate([60,30]) circle(9, $fn=32);
        }
    }
    for (i=[0:3]) translate([px(i),0,GIC_Z-1]) cylinder(r=BORE_CTX, h=200, $fn=fn_mid);
    logement_palier();
    for (s=[-1,1]) scale([s,1,1]) xcyl(CALE_X0-0.02, 12, MAIN_R+12.7);                                           // logement des cales
    for (k=[0:4], y=[-1,1]) translate([mx(k), y*CAP_BOLT, -1]) cylinder(r=5.1, h=48, $fn=20);
    for (i=[0:3]) translate([px(i)+GIC_X, GIC_Y, GIC_Z-1]) { cylinder(r=4, h=20, $fn=20); translate([0,13,0]) cylinder(r=1.95, h=5, $fn=16); }
}
module ctx_chapeaux() difference() {
    for (k=[0:4]) translate([mx(k)-9,0,0]) to_yz() linear_extrude(height=18) offset(r=3) offset(delta=-3)
        polygon([[-50,-0.02],[50,-0.02],[50,-24],[44,-32],[20,-32],[14,-42],[-14,-42],[-20,-32],[-44,-32],[-50,-24]]);
    logement_palier();
    for (k=[0:4], y=[-1,1]) translate([mx(k), y*CAP_BOLT, -60]) cylinder(r=5.3, h=80, $fn=20);
    for (s=[-1,1]) scale([s,1,1]) xcyl(CALE_X0-0.02, 12, MAIN_R+12.7);
}
module vis_palier() for (k=[0:4], y=[-1,1]) translate([mx(k), y*CAP_BOLT, -32]) vis_embase(5, 74, 13, 11, 9, 34);
module porte_joint(w, ri, z0, z1, L) difference() {        // plaque y > 0, retour vers le bloc
    union() {
        to_yz() linear_extrude(height=w) polygon([[0,z0],[60,z0],[97,z0+37],[97,z1],[0,z1]]);
        translate([w-eps,0,0]) to_yz() linear_extrude(height=L) polygon([[91,2],[97,2],[97,z1],[91,z1]]);
        xcyl(0, w, ri+6);
    }
    xcyl(-1, w+1, ri);
}
module ctx_porte_joint_avant()   translate([-213,0,0]) porte_joint(7, 35.06, -62, 110, 27);
module ctx_porte_joint_arriere() translate([198,0,0]) mirror([1,0,0]) porte_joint(8, 56.08, -75, 74, 11);
