// Thème ATTELAGE DE REMORQUE — traverse à platines, ferrures glissées dans les longerons arrière, rotule démontable sans outil,
// prise 13 broches sur son support, faisceau, module, passe-fil ; rotule fixe, rotule escamotable, prise 7 broches, adaptateur
// et brochage en variantes ; arrière de voiture en contexte translucide.
// Repère : X vers l'avant, Y vers la gauche, Z vers le haut, sol à Z = 0, X = 0 sur la peau du pare-chocs, au milieu.
// Boule Ø 50 à 400 mm du sol (véhicule vide). Cotes représentatives, sans référence de produit.
include <common.scad>

AT_XR = 70;                         // axe du tube de logement
AT_ZB = 415;                        // axe de la traverse
AT_YL = 480;  AT_ZL = 430;          // axe des longerons
AT_BX = -95;  AT_BZ = 400;          // centre de la boule
AT_YP = 165;  AT_ZP = 203;          // axe de la prise
AT_PF = [131.2, 250, 545];          // passe-fil dans le panneau arrière
AT_XV = 230;                        // première vis sous longeron, pas de 100
AT_MOD = [300, 380, 519];           // module

// ---------- utilitaires
function at_u(v) = v / norm(v);
function at_cr(a,b,c,d,t) = 0.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t*t*t);
function at_spl(P, s=7) = let(n=len(P), Q=concat([2*P[0]-P[1]], P, [2*P[n-1]-P[n-2]]))
    concat([for (i=[0:n-2], j=[0:s-1]) at_cr(Q[i],Q[i+1],Q[i+2],Q[i+3],j/s)], [P[n-1]]);
function at_tr(T, i, n) = i >= len(T) ? [] : let(m=at_u(n-(n*T[i])*T[i])) concat([m], at_tr(T,i+1,m));
module at_tube(P, r, r2=-1, k=16) {      // tube plein le long d'une courbe, rayon constant ou progressif
    L=len(P); re = r2 < 0 ? r : r2; T=[for (i=[0:L-1]) at_u(P[min(i+1,L-1)]-P[max(i-1,0)])];
    N=at_tr(T,0,at_u(cross(T[0], abs(T[0][2])<0.9 ? [0,0,1] : [1,0,0])));
    pts=[for (i=[0:L-1]) let(b=cross(N[i],T[i]), q=r+(re-r)*i/(L-1)) for (j=[0:k-1]) let(a=360*j/k) P[i]+q*cos(a)*N[i]+q*sin(a)*b];
    polyhedron(points=pts, faces=concat([for (i=[0:L-2], j=[0:k-1]) [i*k+j, i*k+(j+1)%k, (i+1)*k+(j+1)%k, (i+1)*k+j]],
        [[for (j=[k-1:-1:0]) j]], [[for (j=[0:k-1]) (L-1)*k+j]]), convexity=8);
}
module at_tour(P, fn=48) rotate_extrude($fn=fn) polygon(P);
module at_x() rotate([0,90,0]) children();                          // z local -> +X
module at_yz() multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();   // plan (x, y) -> (Y, Z), hauteur -> X
module at_xz() rotate([90,0,0]) children();                         // plan (x, y) -> (X, Z), hauteur -> -Y
module at_six(s, h) intersection() { hex(s, h); at_tour([[0,0],[s*0.62,0],[s*0.62,h-1.2],[s*0.475,h],[0,h]], 36); }
module at_deux() { children(); mirror([0,1,0]) children(); }

// ======================================================= TRAVERSE
AT_VB = [[-50,369],[50,369],[-50,471],[50,471]];                    // vis des platines, y autour de l'axe du longeron
module at_platine2d() difference() {
    translate([AT_YL,420]) rrect(136,136,14);
    for (v=AT_VB) translate([AT_YL+v[0], v[1]]) circle(6.6, $fn=28);
}
module at_traverse() {
    translate([84,-546,AT_ZB]) rotate([-90,0,0]) linear_extrude(height=1092) difference() { rrect(60,60,9); rrect(50,50,5); }
    at_deux() {
        translate([114,0,0]) at_yz() linear_extrude(height=7.8) at_platine2d();
        for (z=[388,442]) translate([113.9,418,z]) at_x() cylinder(r=2.6, h=0.4, $fn=12);
        for (s=[-1,1]) translate([106,AT_YL,AT_ZB+s*30.5]) rotate([90,0,0]) cylinder(r=4, h=120, center=true, $fn=14);      // cordons de soudure
    }
    difference() {                                                   // tube de logement et goussets
        union() {
            translate([AT_XR,0,266]) cylinder(r=29, h=121, $fn=72);
            translate([AT_XR,0,266]) at_tour([[25,0],[32,0],[33,1],[33,9],[32,10],[25,10]], 72);
            for (s=[-1,1]) translate([0,s*24,0]) at_xz() linear_extrude(height=8, center=true) polygon([[58,300],[78,290],[112,372],[112,387],[58,387]]);
        }
        translate([AT_XR,0,265]) cylinder(r=21, h=108, $fn=72);
        translate([AT_XR,0,265.9]) cylinder(r1=23, r2=21, h=3, $fn=72);
    }
}
module at_oeillet() translate([AT_XR+4,0,0]) rotate([0,-90,0]) linear_extrude(height=8) difference() {      // plan (z, y)
    hull() { translate([287,-33.2]) square([20.6,8.2], center=true); translate([284,-50]) circle(15, $fn=48); }
    translate([284,-51]) circle(8.5, $fn=40);
}
module at_plaque() translate([53.9,-250,AT_ZB]) at_yz() mirror([0,0,1]) linear_extrude(height=0.9) difference() { rrect(150,46,5); for (s=[-1,1]) translate([s*69,0]) circle(2, $fn=16); }
module at_plaque_texte() translate([53,-250,AT_ZB]) at_yz() mirror([0,0,1]) linear_extrude(height=0.5) mirror([1,0,0]) {
    translate([0,8]) text("55R   Classe A50-X", size=9, halign="center", valign="center", font="DejaVu Sans:style=Bold");
    translate([0,-9]) text("D 10,5 kN   S 80 kg", size=9, halign="center", valign="center", font="DejaVu Sans:style=Bold");
}

// ======================================================= FERRURES DANS LES LONGERONS
module at_ferrures() at_deux() difference() {
    union() {
        translate([122,0,0]) at_yz() linear_extrude(height=8) at_platine2d();
        translate([129.9,AT_YL,0]) at_yz() linear_extrude(height=340) difference() {
            translate([-28,388.4]) square([56,62]);
            translate([-23,393.4]) square([46,60]);
        }
        for (x=[AT_XV,AT_XV+100]) translate([x,AT_YL,393]) at_six(17, 10);          // écrous soudés
    }
    for (x=[AT_XV,AT_XV+100]) translate([x,AT_YL,380]) cylinder(r=5.1, h=30, $fn=28);
    for (x=[185,280,380]) translate([x,AT_YL,424]) rotate([90,0,0]) hull() for (q=[-1,1]) translate([q*14,0,0]) cylinder(r=10, h=80, center=true, $fn=32);
    translate([400,AT_YL-40,452]) rotate([0,28,0]) cube([140,80,60]);                // bout aminci pour entrer dans le longeron
}

// ======================================================= BOULONNERIE
module at_vis(d, l, s, h) {     // tête vers -Z, portée à z = 0
    translate([0,0,-h]) mirror([0,0,0]) at_six(s, h);
    at_tour([[0,-0.1],[d/2,-0.1],[d/2,l-1.5],[d/2-1.4,l],[0,l]], 32);
}
module at_vis_platines() at_deux() for (v=AT_VB) translate([111.4,AT_YL+v[0],v[1]]) at_x() at_vis(12, 40, 19, 7.5);
module at_rond_platines() at_deux() for (v=AT_VB) translate([111.5,AT_YL+v[0],v[1]]) at_x() at_tour([[6.2,0],[11.6,0],[12,0.4],[12,2.1],[11.6,2.5],[6.2,2.5]], 40);
module at_ecrous() at_deux() for (v=AT_VB) translate([132.6,AT_YL+v[0],v[1]]) at_x() difference() {
    union() { at_tour([[5,0],[12,0],[12.2,0.6],[12,2],[5,2]], 40); translate([0,0,1.9]) at_six(18, 10); }
    translate([0,0,-1]) cylinder(r=6.05, h=20, $fn=32);
}
module at_vis_longerons() at_deux() for (x=[AT_XV,AT_XV+100]) translate([x,AT_YL,382.4]) at_vis(10, 24, 16, 6.4);
module at_rond_longerons() at_deux() for (x=[AT_XV,AT_XV+100]) translate([x,AT_YL,382.45]) at_tour([[5.2,0],[14,0],[14.4,0.4],[14.4,2.1],[14,2.5],[5.2,2.5]], 40);

// ======================================================= ROTULES
module at_boule() translate([AT_BX,0,0]) at_tour(concat([[0,364],[14.4,364],[14.5,376]],
    [for (a=[-54:6:66]) [25*cos(a), AT_BZ+25*sin(a)]], [[9.5,423.3],[0,423.3]]), 72);
module at_cou_bras(x0=AT_XR, z0=240) {       // bras coudé qui passe sous le pare-chocs
    at_tube(at_spl([[x0,0,z0],[x0-32,0,z0-25],[x0-72,0,196],[-46,0,197],[-80,0,222],[AT_BX,0,272],[AT_BX,0,330],[AT_BX,0,350]], 8), 20.5, 16.5, 28);
    translate([AT_BX,0,349]) at_tour([[0,0],[16.5,0],[16.9,1.2],[16.9,8],[14.4,15.2],[0,15.2]], 56);
}
module at_demontable_cou() {
    at_cou_bras();
    translate([AT_XR,0,214]) at_tour([[0,0],[25,0],[28,3],[28,46],[26,51.4],[20.3,51.6],[20.6,52],[20.6,140],[14,154],[0,154]], 72);
    translate([AT_XR,24,240]) rotate([-90,0,0]) cylinder(r=17, h=8, $fn=48);
    for (a=[30,150,270]) at_deplace(AT_XR, 342) rotate([0,0,a]) translate([16.2,0,0]) sphere(4.7, $fn=24);
}
module at_deplace(x, z) translate([x,0,z]) children();
module at_molette_pos() translate([AT_XR,32,240]) rotate([-90,0,0]) children();
module at_molette() at_molette_pos() difference() {
    union() {
        at_tour([[0,0.1],[20,0.1],[22,1.5],[22,18],[20,21],[0,21]], 72);
        for (k=[0:11]) rotate(k*30) translate([21.2,0,2]) cylinder(r=2.6, h=16, $fn=14);
    }
    translate([0,0,19]) cylinder(r=9, h=4, $fn=40);
}
module at_reperes(vert=true) at_molette_pos() translate([0,0,20.9]) rotate(vert ? 90 : -30) translate([15,0,0]) cylinder(r=3.2, h=0.8, $fn=24);
module at_cle() at_molette_pos() {
    difference() { translate([0,0,19.1]) cylinder(r=8.7, h=3.4, $fn=40); translate([0,0,22]) cube([1.8,9,3], center=true); }
}
module at_cle2() at_molette_pos() {
    translate([0,0,28.5]) cube([1.6,7.6,14.4], center=true);
    translate([0,0,46]) rotate([0,90,0]) linear_extrude(height=6, center=true) difference() { hull() { circle(12, $fn=40); translate([9,0]) square([4,12], center=true); } translate([-4,0]) circle(4, $fn=24); }
}
module at_obturateur() translate([AT_XR,0,262]) { at_tour([[0,-6],[8,-6],[10,-4],[10,0],[31,0],[32,1],[32,3.8],[20.4,3.9],[20.4,26],[19,28],[0,28]], 56); }
module at_cache_boule() translate([AT_BX,0,AT_BZ]) at_tour(concat([[25.2,-20],[26.3,-24.5],[28.6,-24.5],[28.8,-20]], [for (a=[-30:8:84]) 28.4*[cos(a),sin(a)]], [[0,28.6],[0,25.3]], [for (a=[88:-8:-32]) 25.25*[cos(a),sin(a)]]), 64);

// variante fixe : col de cygne d'une pièce, boulonné à la traverse
module at_troncon() translate([84,-105,AT_ZB]) rotate([-90,0,0]) linear_extrude(height=210) difference() { rrect(60,60,9); rrect(50,50,5); }
module at_fixe_support() {
    at_troncon();
    difference() {
        for (s=[-1,1]) translate([0,s*26,0]) at_xz() linear_extrude(height=10, center=true) polygon([[42,300],[54,290],[92,290],[112,330],[112,386],[42,386]]);
        for (p=[[62,315],[86,350]]) translate([p[0],0,p[1]]) rotate([90,0,0]) cylinder(r=6.6, h=80, center=true, $fn=28);
    }
}
module at_fixe_cou() {
    at_cou_bras(AT_XR, 262);
    difference() {
        at_xz() linear_extrude(height=40, center=true) offset(r=6, $fn=24) offset(delta=-6) polygon([[44,255],[92,252],[104,335],[104,378],[68,378],[44,325]]);
        for (p=[[62,315],[86,350]]) translate([p[0],0,p[1]]) rotate([90,0,0]) cylinder(r=6.6, h=80, center=true, $fn=28);
    }
}
module at_fixe_vis() for (p=[[62,315],[86,350]]) translate([p[0],31.2,p[1]]) rotate([90,0,0]) { at_vis(12, 78, 19, 7.5); translate([0,0,62.5]) at_six(18, 10); }

// variante escamotable : logement à pivot sous la traverse, le bras tourne et se range derrière le pare-chocs
module at_esc_support() {
    at_troncon();
    difference() {
        union() {
            translate([AT_XR+4,0,330]) rbox([92,96,84], 12, 20);
            translate([AT_XR,0,272]) cylinder(r=36, h=24, $fn=64);
            for (s=[-1,1]) translate([AT_XR+8,s*52,335]) rbox([54,18,40], 5, 14);
        }
        for (s=[-1,1]) translate([AT_XR+27,s*60,325]) rotate([90,0,0]) cylinder(r=5, h=10, center=true, $fn=24);
    }
}
module at_esc_cou() { at_cou_bras(); translate([AT_XR,0,212]) at_tour([[0,0],[26,0],[30,4],[30,55],[33,58],[33,59.5],[0,59.5]], 64); }
module at_esc_range() translate([AT_XR,0,0]) rotate([0,0,-88]) translate([-AT_XR,0,0]) { at_cou_bras(); at_boule(); }
module at_esc_poignee() mirror([0,1,0]) {      // poignée de déverrouillage au bout de son câble
    at_tube(at_spl([[AT_XR+8,61,340],[AT_XR+8,90,342],[AT_XR+2,125,330],[AT_XR-6,150,300]], 8), 4, -1, 14);
    translate([AT_XR-6,150,302]) rotate([0,180,0]) at_tour([[0,0],[7,0],[8,2],[8,16],[17,20],[18,24],[17,29],[0,30]], 40);
}

// ======================================================= CÂBLE DE RUPTURE (accroché à l'œillet, refermé sur lui-même)
AT_OE = [AT_XR, -51, 284];
module at_cable_rupture() at_tube(at_spl([AT_OE+[8,-3,-46], AT_OE+[14,-1,-20], AT_OE+[0,0,-2], AT_OE+[-16,0,-14], AT_OE+[-16,-2,-46], AT_OE+[-10,-6,-78], AT_OE+[-60,-14,-108], AT_OE+[-150,-24,-112], AT_OE+[-250,-30,-84]], 9), 2.6, -1, 12);
module at_cable_mousqueton() translate(AT_OE+[1,-4.5,-68]) rotate([0,12,0]) rotate([90,0,0]) linear_extrude(height=5, center=true) difference() {
    hull() for (s=[-1,1]) translate([0,s*15]) circle(11, $fn=36);
    hull() for (s=[-1,1]) translate([0,s*15]) circle(6.4, $fn=30);
}

// ======================================================= PRISES (z local = sortie, vers l'arrière de la voiture)
AT_C13 = [[1,0,24],[2,32,-19],[3,0,-64],[4,-32,-19],[5,-84,-36],[6,-84,18],[7,-52,61],[8,0,80],[9,52,61],[10,83,18],[11,83,-36],[12,52,-80],[13,-52,-80]];      // face avant de la prise, vue par la remorque
AT_C7 = [[1,0,85],[2,74,42],[3,74,-42],[4,0,-85],[5,-74,-42],[6,-74,42],[7,0,0]];
module at_prise_pos() translate([20,AT_YP,AT_ZP]) rotate([0,-90,0]) rotate([0,0,-90]) children();      // x local = -Y, y local = +Z
module at_prise_corps(n=13) difference() {
    union() {
        at_tour([[0,-40],[19,-40],[21,-38],[21,0.1],[31,0.1],[32,1],[32,3.4],[31,4.4],[26,4.6],[25.4,24],[24.6,25],[0,25]], 72);
        for (a=[35,145,270]) rotate(a) hull() { translate([24,0,0.1]) cylinder(r=9, h=4.2, $fn=32); translate([32.5,0,0.1]) cylinder(r=6.2, h=4.2, $fn=32); }
        translate([0,25.5,12]) cube([22,6,22], center=true);
    }
    translate([0,0,5]) cylinder(r=n==13 ? 19.5 : 20.5, h=30, $fn=72);
    for (a=[35,145,270]) rotate(a) translate([32.5,0,-1]) cylinder(r=2.8, h=8, $fn=24);
    for (k=[0:2]) rotate(90+k*120+60) translate([19.6,0,20]) cube([3,6,24], center=true);
}
module at_prise_contacts(n=13) for (c=(n==13 ? AT_C13 : AT_C7)) translate([c[1],c[2],0]*(n==13 ? 0.165 : 0.15)) translate([0,0,4.8])
    difference() { cylinder(r=n==13 ? 1.9 : 2.9, h=13, $fn=20); translate([0,0,5]) cylinder(r=n==13 ? 1.1 : 1.8, h=10, $fn=16); }
module at_prise_volet(a=0) translate([0,29,25.1]) rotate([-a,0,0]) translate([0,-29,0]) {
    at_tour([[0,0.1],[27,0.1],[28,1],[28,4],[26.5,5.6],[0,6.4]], 64);
    translate([0,27,2.6]) cube([20,7,4.6], center=true);
    rotate(-90) translate([28,0,2.8]) cube([8,18,4], center=true);
}
module at_prise_axe() translate([0,31,25.1]) rotate([0,90,0]) cylinder(r=1.9, h=27, center=true, $fn=18);
module at_prise_vis() for (a=[35,145,270]) rotate(a) translate([32.5,0,0]) { translate([0,0,4.4]) at_tour([[0,0],[4.8,0],[4.8,1.4],[3.4,3],[0,3.4]], 28); translate([0,0,-9]) cylinder(r=2.4, h=13.5, $fn=20); translate([0,0,-8]) at_six(8, 4); }

// ======================================================= SUPPORT DE PRISE
module at_support() difference() {
    union() {
        translate([20.2,0,0]) at_yz() linear_extrude(height=3.4) translate([AT_YP,AT_ZP]) offset(r=6, $fn=24) offset(delta=-6) union() { circle(42, $fn=64); translate([0,-3]) square([84,70], center=true); translate([-46,28]) square([60,22], center=true); }
        translate([0,AT_YP-57,0]) at_xz() linear_extrude(height=26, center=true) offset(r=1.65, $fn=12) polygon([[21.9,220],[21.9,240],[62,246],[66,250],[66,381],[68,383.2],[104,383.2],[104,383],[68,383],[66.4,381],[66.4,249.6],[62.3,245.7],[22.2,239.7]]);
    }
    translate([10,AT_YP,AT_ZP]) at_x() { cylinder(r=22, h=30, $fn=64); for (a=[35,145,270]) rotate(a+90) translate([32.5,0,0]) cylinder(r=2.7, h=30, $fn=20); }
    translate([88,AT_YP-57,370]) cylinder(r=4.4, h=30, $fn=24);
}
module at_support_vis() translate([88,AT_YP-57,381.2]) mirror([0,0,1]) { at_tour([[0,0],[9,0],[9,1.4],[0,1.4]], 32); translate([0,0,1.3]) at_six(13, 5.4); translate([0,0,-4]) cylinder(r=3.9, h=4.2, $fn=24); }

// ======================================================= FAISCEAU, MODULE, PASSE-FIL
AT_F1 = at_spl([[62,AT_YP,AT_ZP],[84,AT_YP+2,205],[108,AT_YP+6,218],[122,AT_YP+14,262],[122,AT_YP+30,350],[121,AT_YP+48,430],[100,AT_YP+62,490],[86,AT_YP+72,524],[95,249,541],[112,250,545],[131,250,545],[150,250,545],[168,251,543],[205,262,528],[245,290,515],[262,328,515],[264,341.2,515]], 7);
module at_faisceau() at_tube(AT_F1, 6, -1, 16);
module at_faisceau_prise() translate([60.2,AT_YP,AT_ZP]) at_x() at_tour([[0,0],[16,0],[16.6,1],[15.6,8],[10,14],[8,22],[6.05,22],[6.05,2],[0,2]], 40);      // capuchon d'étanchéité
module at_faisceau_vehicule() {      // dérivations vers le feu et vers la batterie, fiches et porte-fusible
    at_tube(at_spl([[AT_MOD[0]-36,416,515],[AT_MOD[0]-36,440,515],[250,478,516],[222,512,530],[200,538,560]], 8), 4.4, -1, 14);
    at_tube(at_spl([[AT_MOD[0]+20,416,515],[AT_MOD[0]+20,440,514],[350,470,509],[430,500,508],[500,515,508]], 8), 3.2, -1, 12);
}
module at_faisceau_fiches() {
    translate([264,347.6,515]) rbox([34,13,15], 2, 12);
    translate([AT_MOD[0]-36,411.7,515]) rbox([30,13,15], 2, 12);
    translate([AT_MOD[0]+20,411.7,515]) rbox([22,13,15], 2, 12);
    translate([193,549,571]) rotate([0,-34,58]) { rbox([34,22,17], 2.5, 12); translate([22,0,0]) rbox([18,26,21], 2.5, 12); translate([8,0,10]) rbox([14,8,4], 1, 8); }
    translate([522,518,512.4]) rbox([46,18,20], 3, 12);
}
module at_faisceau_fusible() translate([522,518,527]) { rbox([19,5,9], 1, 10); }
module at_module() translate(AT_MOD) {
    difference() {
        union() { rbox([118,50,31], 4, 20); for (s=[-1,1]) translate([s*64,0,-13.4]) rbox_v([30,24,4], 6); for (k=[-3:3]) translate([k*13,0,15.2]) rbox([6,38,2.6], 1, 8); }
        for (s=[-1,1]) translate([s*71,0,-20]) cylinder(r=3, h=12, $fn=24);
    }
}
module at_module_vis() for (s=[-1,1]) translate(AT_MOD+[s*71,0,-11.3]) at_tour([[0,-6],[2.6,-6],[2.6,0],[6.4,0],[6.4,1],[5,3.6],[0,4]], 28);
module at_passe_fil() translate(AT_PF) at_x() at_tour([[6.1,-15],[8.4,-15],[9.4,-9],[12,-4],[21,-3.6],[22,-2.6],[21.4,-1.4],[16.8,-1.35],[16.8,1.45],[20.4,1.5],[20,3.4],[12,7],[9,13],[6.1,14]], 48);

// ======================================================= ADAPTATEUR 13 VERS 7 (posé à plat, z local = côté voiture)
module at_adapt_corps() difference() {
    union() {
        at_tour([[0,-34],[25,-34],[27,-32],[27,2],[24,6],[21,7],[21,13],[19.3,14],[19.3,33],[18.4,34],[0,34]], 72);
        for (k=[0:15]) rotate(k*22.5) translate([26.6,0,-14]) rbox([3,5,24], 1.2, 8);
        translate([0,28,-24]) cube([22,7,18], center=true);
    }
    translate([0,0,-40]) cylinder(r=20.5, h=26, $fn=64);
    translate([0,0,20]) cylinder(r=16.4, h=20, $fn=64);
}
module at_adapt_contacts() {
    for (c=AT_C13) translate([-c[1]*0.165,c[2]*0.165,19]) cylinder(r=1.5, h=12, $fn=16);
    for (c=AT_C7) translate([c[1]*0.15,c[2]*0.15,-28]) difference() { cylinder(r=2.9, h=15, $fn=20); translate([0,0,-1]) cylinder(r=1.8, h=8, $fn=16); }
}
module at_adapt_volet() translate([0,31,-35]) rotate([105,0,0]) { translate([0,-31,0]) mirror([0,0,1]) at_tour([[0,0.1],[27,0.1],[28,1],[28,4],[26.5,5.6],[0,6.4]], 64); }

// ======================================================= BROCHAGE (panneau, normale vers le lecteur)
module at_pan_pos() rotate([0,0,221.7]) rotate([90,0,0]) rotate([-21,0,0]) children();      // x local à droite, y local en haut
AT_PX = [-150, 96]; AT_PY = 104;
AT_S13 = 0.93; AT_S7 = 0.86;
AT_COUL = ["j","b","w","v","m","r","n","p","o","g","w","x","w"];      // couleur du fil, contacts 1 à 13
AT_NOIR = [1,3,8,9,10,11,13];                                          // chiffres en noir
module at_pan_fond() at_pan_pos() translate([0,-28,0]) rbox_v([566,500,7], 14);
module at_pan_prises() at_pan_pos() for (i=[0,1]) translate([[-142,142][i],AT_PY,3.4]) at_tour([[0,0],[104,0],[106,2],[106,9],[104,11],[97,11],[96,4],[0,4]], 96);
module at_pan_c(k) { for (c=AT_C13) if (AT_COUL[c[0]-1]==k) translate([142+c[1]*AT_S13, AT_PY+c[2]*AT_S13, 7.2]) children(); for (c=AT_C7) if (AT_COUL[c[0]-1]==k) translate([-142+c[1]*AT_S7, AT_PY+c[2]*AT_S7, 7.2]) scale([1.25,1.25,1]) children(); }
module at_pan_contacts(k) at_pan_pos() {
    at_pan_c(k) cylinder(r=14.5, h=5, $fn=40);
    for (i=[0:12]) if (AT_COUL[i]==k) translate(at_leg(i)+[0,0,3.4]) cylinder(r=9.6, h=2.4, $fn=28);
}
function at_leg(i) = i < 7 ? [-256, -36-i*32, 0] : [28, -36-(i-7)*32, 0];
function at_dans(n, L) = len([for (q=L) if (q==n) 1]) > 0;
module at_chiffre(n, s) linear_extrude(height=0.8) text(str(n), size=s, halign="center", valign="center", font="DejaVu Sans:style=Bold", $fn=10);
module at_pan_chiffres(noir=true) at_pan_pos() {
    for (c=AT_C13) if (at_dans(c[0],AT_NOIR)==noir) translate([142+c[1]*AT_S13, AT_PY+c[2]*AT_S13, 12.1]) at_chiffre(c[0], 12);
    for (c=AT_C7) if (at_dans(c[0],AT_NOIR)==noir) translate([-142+c[1]*AT_S7, AT_PY+c[2]*AT_S7, 12.1]) at_chiffre(c[0], 16);
    for (i=[0:12]) if (at_dans(i+1,AT_NOIR)==noir) translate(at_leg(i)+[0,0,5.7]) at_chiffre(i+1, 9);
}
AT_FON = ["Clignotant gauche","Antibrouillard arrière","Masse, contacts 1 à 8","Clignotant droit","Feu de position droit","Feux stop","Feu de position gauche","Feu de recul","+ permanent","+ après contact","Masse du contact 10","Réservé","Masse du contact 9"];
module at_pan_textes() at_pan_pos() {
    for (i=[0:12]) translate(at_leg(i)+[16,0,3.4]) linear_extrude(height=0.9) text(AT_FON[i], size=13, valign="center", font="DejaVu Sans", $fn=8);
    for (i=[0,1]) translate([[-142,142][i],-16+4,3.4]) linear_extrude(height=0.9) text(["7 broches","13 broches"][i], size=13, halign="center", valign="center", font="DejaVu Sans:style=Bold", $fn=8);
}

// ======================================================= CONTEXTE : ARRIÈRE DE LA VOITURE
function at_f(z) = lookup(z, [[245,33],[262,25],[290,13],[330,4],[370,0],[470,0],[505,3],[560,9],[600,12],[622,24],[640,30],[720,36],[800,48]]);      // retrait selon la hauteur
function at_pp(u, r) = let(W=850-r, D=330, c=cos(u), s=sin(u), n=2/3.4) [r + D*(1-pow(abs(c),n)), W*sign(s)*pow(abs(s),n)];      // superellipse, u = -90..90
function at_q(f) = [[f[0],f[1],f[2]],[f[0],f[2],f[3]]];
module at_peau(Z, U0, U1, e=3, m=44) {       // coque d'épaisseur e, hauteurs Z, angles U0..U1
    nz=len(Z); nu=m+1; id=function(k,i,j) k*nz*nu+i*nu+j;
    pts=[for (k=[0,1], i=[0:nz-1], j=[0:m]) let(q=at_pp(U0+(U1-U0)*j/m, at_f(Z[i])+k*e)) [q[0],q[1],Z[i]]];
    F=concat([for (i=[0:nz-2], j=[0:m-1]) each at_q([id(0,i,j),id(0,i+1,j),id(0,i+1,j+1),id(0,i,j+1)])], [for (i=[0:nz-2], j=[0:m-1]) each at_q([id(1,i,j),id(1,i,j+1),id(1,i+1,j+1),id(1,i+1,j)])],
        [for (j=[0:m-1]) each at_q([id(0,0,j),id(0,0,j+1),id(1,0,j+1),id(1,0,j)])], [for (j=[0:m-1]) each at_q([id(0,nz-1,j),id(1,nz-1,j),id(1,nz-1,j+1),id(0,nz-1,j+1)])],
        [for (i=[0:nz-2]) each at_q([id(0,i,0),id(1,i,0),id(1,i+1,0),id(0,i+1,0)])], [for (i=[0:nz-2]) each at_q([id(0,i,m),id(0,i+1,m),id(1,i+1,m),id(1,i,m)])]);
    polyhedron(points=pts, faces=F, convexity=10);
}
module at_c_parechocs() {
    at_peau([245,262,290,330,370,470,505,560,600,622], -84, 84);
    at_deux() translate([72,610,590]) rbox([116,26,5], 2, 8);
}
module at_c_hayon() at_peau([622.3,640,720,800], -36, 36, 3, 24);
module at_c_feux() at_deux() at_peau([622.3,640,720,800], 38, 74, 12, 18);
module at_c_plaque() translate([33.6,0,712]) rotate([0,8,0]) rotate([0,-90,0]) rotate([0,0,-90]) translate([0,0,-1.5]) rbox_v([520,110,3], 8);
module at_c_plaque_texte() translate([33.6,0,712]) rotate([0,8,0]) translate([-1.4,0,0]) rotate([0,-90,0]) rotate([0,0,-90]) linear_extrude(height=0.8) text("AB-123-CD", size=62, halign="center", valign="center", font="DejaVu Sans Mono:style=Bold", $fn=16);
module at_c_panneau() translate([130.1,0,0]) at_yz() linear_extrude(height=2.3) difference() {
    offset(r=14, $fn=24) offset(delta=-14) polygon([[-640,470],[-560,345],[560,345],[640,470],[640,628],[-640,628]]);
    for (s=[-1,1]) { translate([s*AT_YL,AT_ZL]) rrect(64,84,5); for (v=AT_VB) translate([s*AT_YL+v[0],v[1]]) circle(7, $fn=20); }
    translate([AT_PF[1],AT_PF[2]]) circle(17, $fn=40);
}
module at_c_longerons() at_deux() difference() {
    translate([132.5,AT_YL,AT_ZL]) at_yz() linear_extrude(height=660) difference() { rrect(70,90,8); rrect(64,84,5); }
    for (x=[AT_XV,AT_XV+100]) translate([x,AT_YL,380]) cylinder(r=5.6, h=12, $fn=24);
}
module at_c_plancher() {
    translate([0,0,500]) linear_extrude(height=2) difference() { translate([462.6,0]) rrect(660,1120,30); translate([400,0]) circle(262, $fn=72); }
    translate([400,0,0]) at_tour([[0,338],[225,338],[238,345],[262,498],[272,499],[272,500.2],[260,500.2],[235,347],[224,340.5],[0,340.5]], 72);
}
module at_c_pneus() at_deux() translate([690,735,315]) rotate([90,0,0]) at_tour([[205,-90],[230,-103],[285,-102],[306,-88],[314,-70],[315,0],[314,70],[306,88],[285,102],[230,103],[205,90],[212,60],[212,-60]], 80);
module at_c_jantes() at_deux() translate([690,735,315]) rotate([-90,0,0]) difference() {
    at_tour([[204,-92],[211,-60],[211,60],[204,92],[196,92],[190,70],[60,62],[56,70],[0,70],[0,50],[186,46],[198,-60],[198,-92]], 72);
    for (k=[0:4]) rotate(k*72) hull() { translate([90,0,30]) cylinder(r=14, h=60, $fn=20); translate([152,0,30]) cylinder(r=34, h=60, $fn=28); }
}
module at_c_essieu() {      // traverse d'essieu et ressorts
    translate([690,0,315]) rotate([90,0,0]) cylinder(r=27, h=1290, center=true, $fn=40);
    at_deux() translate([690,AT_YL,0]) { translate([0,0,335]) cylinder(r=48, h=6, $fn=48); for (i=[0:3]) translate([0,0,346+i*9.4]) rotate_extrude($fn=48) translate([38,0]) circle(4.7, $fn=12); }
}
