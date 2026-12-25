// Outils communs des vues hybrides (hybride_*.scad) : dentures en développante, train épicycloïdal, machines électriques,
// limiteur et amortisseur de torsion, différentiel compact, bornes de phases haute tension.
// Tout est modélisé sur l'axe +Z local, base à z = 0 ; hyc_y(axe, y) le pose dans le repère véhicule, +Z local vers la gauche (+Y).
// Réemploie les outils mel_* de moteur_electrique.scad (épingles, billes, vis, bagues, pignons coniques).
include <moteur_electrique.scad>

module hyc_y(p, y) translate([p[0], y, p[1]]) rotate([-90, 0, 0]) children();      // angle local = - angle monde
function hyc_dir(p, q) = atan2(-(q[1]-p[1]), q[0]-p[0]);                            // direction p -> q, angle local
function hyc_inv(rb, r) = mel_inv(acos(min(1, rb/r)));

// ---------------------------------------------------------------- dentures
// contour de z dents en développante : rb rayon de base, hb demi-dent à la base (degrés), ra tête, rf pied, dent 0 centrée sur ph
function hyc_contour(z, rb, hb, ra, rf, ph) = let(r0 = max(rb + 0.01, rf), n = 4, fl = [for (i=[0:n]) let(q = r0 + (ra - r0)*i/n) [q, hb - hyc_inv(rb, q)]])
    [for (k=[0:z-1]) let(c = ph + 360*k/z) each concat(rf < r0 - 0.05 ? [rf*[cos(c - fl[0][1]), sin(c - fl[0][1])]] : [],
        [for (p=fl) p[0]*[cos(c - p[1]), sin(c - p[1])]], [for (i=[n:-1:0]) fl[i][0]*[cos(c + fl[i][1]), sin(c + fl[i][1])]],
        rf < r0 - 0.05 ? [rf*[cos(c + fl[0][1]), sin(c + fl[0][1])]] : [])];
HYC_AT = 20.65;                                                                      // pression apparente : 20 degrés normal, hélice 15 degrés
HYC_JEU = 0.05;                                                                      // jeu par flanc (mm)
// roue extérieure sans déport : z dents, module apparent m, largeur w, alésage, phase, tw = torsion sur la largeur
module hyc_roue(z, m, w, bore, ph, tw) let(r = z*m/2, rb = r*cos(HYC_AT))
    linear_extrude(height=w, twist=tw, slices=3, convexity=8) difference() {
        polygon(hyc_contour(z, rb, 90/z - HYC_JEU/r*180/PI + mel_inv(HYC_AT), r + 0.95*m, r - 1.2*m, ph)); circle(bore, $fn=fn_mid); }
// phase de la roue 2 (z2) en prise avec la roue 1 (z1, phase ph1), la roue 2 étant dans la direction th : une dent face à un creux
function hyc_phase(z1, ph1, th, z2) = let(d = (ph1 - th)*z1/360) th + 180 - 360/z2*(d - floor(d) + 0.5);
// torsion (degrés) d'une roue de z dents : même hélice sur toutes les roues d'une chaîne, signe opposé pour deux roues extérieures
function hyc_torsion(z, m, w, s) = s*w*tan(15)/(z*m/2)*180/PI;

// ---------------------------------------------------------------- train épicycloïdal : [soleil, satellite, couronne, nombre de satellites]
// Dentures à déport : l'entraxe est commun aux deux engrènements même si couronne <> soleil + 2 satellites (cas 30 / 23 / 78).
function hyc_epi(Z, m) = let(a = m*(Z[0] + Z[2])/4, i0 = mel_inv(HYC_AT), t = tan(HYC_AT),
        rbs = Z[0]*m/2*cos(HYC_AT), rbp = Z[1]*m/2*cos(HYC_AT), rbr = Z[2]*m/2*cos(HYC_AT),
        w1 = a*Z[1]/(Z[0]+Z[1]), w2 = a*Z[1]/(Z[2]-Z[1]), i1 = hyc_inv(rbp, w1), i2 = hyc_inv(rbp, w2),
        xp = 0.25, hp = 90/Z[1] + 2*xp*t/Z[1]*180/PI + i0, j = HYC_JEU/w1*180/PI,
        rp = Z[1]*m/2, pa = rp + m*(1 + xp)*0.97, pf = rp - m*(1.25 - xp))
    [a, [rbs, 180/Z[0] - (hp - i1)*Z[1]/Z[0] - j + hyc_inv(rbs, a*Z[0]/(Z[0]+Z[1])), a - pf - 0.22*m, a - pa - 0.22*m],      // soleil : rb, hb, tête, pied
     [rbp, hp - j, pa, pf],                                                                                                    // satellite
     [rbr, (hp - i2)*Z[1]/Z[2] + j*0.6 + hyc_inv(rbr, a*Z[2]/(Z[2]-Z[1])), a + pa + 0.22*m, a + pf + 0.22*m]];                 // creux de couronne : rb, hb, fond, tête
function hyc_epi_ok(Z) = (Z[0] + Z[2]) % Z[3] == 0;                                 // condition de montage à satellites équidistants
function hyc_epi_sat(Z, k, phs=0) = hyc_phase(Z[0], phs, 360*k/Z[3], Z[1]);         // phase du satellite k
function hyc_epi_cour(Z, k, phs=0) = let(th = 360*k/Z[3], d = (hyc_epi_sat(Z, k, phs) - th)*Z[1]/360) th + (d - floor(d))*360/Z[2];   // creux de couronne face à la dent du satellite k
module hyc_epi_dent(E, Z, i, w, bore, ph, tw) linear_extrude(height=w, twist=tw/Z[i], slices=3, convexity=8) difference() {
    polygon(hyc_contour(Z[i], E[i+1][0], E[i+1][1], E[i+1][2], E[i+1][3], ph)); circle(bore, $fn=48); }
module hyc_epi_couronne(E, Z, w, rext, ph, tw) linear_extrude(height=w, twist=tw/Z[2], slices=3, convexity=8) difference() {
    circle(rext, $fn=fn_hi); polygon(hyc_contour(Z[2], E[3][0], E[3][1], E[3][2], E[3][3], ph)); }

// ---------------------------------------------------------------- stator à épingles : 48 encoches, 8 pôles, 4 couches (re extérieur, ri alésage, L empilage)
function hyc_couches(ri) = [ri + 7.4, ri + 13.2, ri + 19, ri + 24.8];
module hyc_stator48_toles(re, ri, L) linear_extrude(height=L, convexity=8) difference() { circle(re, $fn=192); circle(ri, $fn=192);
    for (k=[0:47]) rotate(k*7.5) { translate([ri + 3.4, -2.6]) square([25.6, 5.2]); translate([ri - 1, -1.2]) square([5, 2.4]); }
    for (k=[0:5]) rotate(k*60 + 3.75) translate([re, 0]) circle(1.6, $fn=10); }
// épingle de moteur_electrique.scad, avec moins de stations : extrémité soudée, encoche k, tête pliée, encoche k + 6
function hyc_jambe(ra, L, c) = [[-22.5, -26, ra], [-22, -19.5, ra], [-12, -11.5, ra], [-1.4, -4, ra], [0, 0, ra], [0, L + 2, ra], [2.4, L + 5.6, ra], [10.5, L + 13, ra], [21.2, L + 22.6, ra + c]];
function hyc_epingle(k, ra, rb, L) = let(A=hyc_jambe(ra, L, 0.8), B=hyc_jambe(rb, L, -0.8), n=len(B))
    concat([for (p=A) [p[0] + 7.5*k, p[1], p[2]]], [for (i=[n-1:-1:0]) [7.5*k + 45 - B[i][0], B[i][1], B[i][2]]]);
module hyc_stator48_bobinage(ri, L) let(R = hyc_couches(ri)) { mel_barres([for (c=[0, 2], k=[0:47]) hyc_epingle(k, R[c], R[c+1], L)], 5, 4);
    mel_barres([for (c=[0, 2], k=[0:47]) let(r = (R[c] + R[c+1])/2) [[7.5*k, -28.6, r], [7.5*k, -22, r]]], 11.2, 5); }
// stator à dents bobinées : n dents, une bobine par dent (bobinage concentré)
module hyc_stator_dents_toles(re, ri, L, n, ld) linear_extrude(height=L, convexity=8) { difference() { circle(re, $fn=fn_hi); circle(re - 9, $fn=fn_hi); }
    intersection() { difference() { circle(re - 8, $fn=fn_hi); circle(ri, $fn=fn_hi); }
        for (k=[0:n-1]) rotate(k*360/n) { translate([ri - 2, -ld/2]) square([re, ld]); polygon([[ri - 3, -ri*tan(180/n) + 1.6], [ri + 2, -ri*tan(180/n) + 1.6], [ri + 5, -ld/2], [ri + 5, ld/2], [ri + 2, ri*tan(180/n) - 1.6], [ri - 3, ri*tan(180/n) - 1.6]]); } } }
module hyc_stator_dents_bobines(re, ri, L, n, ld, e=6.6) let(h = re - 9 - ri - 6.4, p = 2.35) for (k=[0:n-1]) rotate(k*360/n) for (i=[0:floor(h/p) - 1])
    translate([ri + 5.8 + i*p, 0, L/2]) rotate([0, 90, 0]) linear_extrude(height=p - 0.25, convexity=4) difference() { rrect(L + 2*e + 3, ld + 2*e + 0.8, e + 1); rrect(L + 3, ld + 0.8, 1.5); }

// ---------------------------------------------------------------- rotor à aimants intérieurs, 8 pôles : un aimant plat et deux en V par pôle
module hyc_poles(r, d=0) for (k=[0:7]) rotate(k*45) offset(delta=d) { translate([r*0.92, 0]) square([r*0.05, r*0.27], center=true);
    for (s=[-1, 1]) translate([r*0.80, s*r*0.21]) rotate(s*20) square([r*0.27, r*0.06], center=true); }
module hyc_rotor_toles(r, bore, L) linear_extrude(height=L, convexity=8) difference() { circle(r, $fn=fn_hi); circle(bore, $fn=48); hyc_poles(r, 0.15);
    for (k=[0:7]) rotate(k*45 + 22.5) translate([(bore + r*0.72)/2, 0]) circle(r*0.09, $fn=16); }
module hyc_rotor_aimants(r, L) translate([0, 0, 0.3]) linear_extrude(height=L - 0.6) hyc_poles(r);
// roulement à billes ouvert, allégé : r0 alésage, r1 extérieur, w largeur
module hyc_billes(r0, r1, w) { rm = (r0+r1)/2; e = (r1-r0)*0.3; rb = (r1-r0)*0.27; n = min(18, floor(PI*rm/rb/1.35));
    mel_bague(r0, r0+e, w); mel_bague(r1-e, r1, w); for (k=[0:n-1]) rotate(360*k/n) translate([rm, 0, w/2]) sphere(rb, $fn=10); }
module hyc_revolution(P, fn=48) rotate_extrude($fn=fn) polygon(P);
module hyc_cannelures(r, h, n=20, d=0) linear_extrude(height=h) offset(delta=d) { circle(r - 1.6, $fn=40); for (k=[0:n-1]) rotate(k*360/n) translate([r - 1.8, 0]) square([3.2, r*2.6/n], center=true); }
// résolveur : rotor festonné (4 lobes pour 4 paires de pôles) et couronne de bobines
module hyc_resolveur_rotor(r0) linear_extrude(height=6) difference() { polygon([for (a=[0:6:354]) let(r = r0 + 6 + 2*cos(4*a)) [r*cos(a), r*sin(a)]]); circle(r0, $fn=40); }
module hyc_resolveur_stator(r0) linear_extrude(height=6, convexity=6) difference() { circle(r0 + 20, $fn=fn_mid); circle(r0 + 15, $fn=fn_mid); }
module hyc_resolveur_dents(r0) for (k=[0:13]) rotate(k*360/14) translate([r0 + 8.8, -2.6, -1]) cube([6.4, 5.2, 8]);

// ---------------------------------------------------------------- amortisseur de torsion à limiteur de couple (base côté volant)
module hyc_limiteur(rv) difference() { hyc_revolution([[rv - 30, 6], [rv - 30, 8.5], [rv - 8, 8.5], [rv - 8, 0], [rv, 0], [rv, 2.5], [rv - 5.5, 2.5], [rv - 5.5, 11], [rv - 30, 11]], fn_mid);
    for (k=[0:5]) rotate(k*60) translate([rv - 2.7, 0, -1]) cylinder(r=1.4, h=6, $fn=12); }
module hyc_amortisseur_garniture(rv) for (z=[2.4, 4.6]) translate([0, 0, z]) mel_bague(rv - 29, rv - 9, 1.2);
module hyc_amortisseur_toles(rv) {                                                    // disque entraîné, deux flasques à fenêtres, rivets
    translate([0, 0, 3.55]) mel_bague(rv - 40, rv - 10, 1.1);
    for (z=[2, 12]) translate([0, 0, z]) linear_extrude(height=2.2, convexity=6) difference() { circle(rv - 33, $fn=fn_mid); circle(21, $fn=40);
        for (k=[0:3]) rotate(k*90 + 45) translate([rv - 56, 0]) rrect(15, 41, 3); }
    for (k=[0:7]) rotate(k*45 + 22.5) translate([rv - 37, 0, 1]) cylinder(r=3, h=14.2, $fn=14); }
module hyc_amortisseur_moyeu(rv, rc) difference() { union() { translate([0, 0, 5]) cylinder(r=18.5, h=16, $fn=48);
        translate([0, 0, 5.6]) linear_extrude(height=5) difference() { circle(rv - 43, $fn=fn_mid); for (k=[0:3]) rotate(k*90 + 45) translate([rv - 56, 0]) square([30, 40], center=true); } }
    translate([0, 0, 4]) hyc_cannelures(rc, 30, 20, 0.1); }
module hyc_amortisseur_ressorts(rv) for (k=[0:3]) rotate(k*90 + 45) translate([rv - 56, 19.6, 8.1]) rotate([90, 0, 0]) ressort(5.6, 1.35, 7, 39.2, 14, 6);

// ---------------------------------------------------------------- différentiel compact : couronne vissée de z dents, centre à zc, bride côté -Z
module hyc_diff_boitier(z0, zc, z1, zb, rb) difference() {
    hyc_revolution([[15, z0], [27, z0], [27, z0 + 16], [36, zc - 30], [46, zc - 22], [48, zb], [rb, zb], [rb, zb + 7], [50, zb + 7], [48, zc + 20], [38, zc + 34], [27, z1 - 15], [27, z1], [15, z1]], fn_mid);
    translate([0, 0, zc]) { sphere(35, $fn=48); translate([0, 0, 6]) rotate([90, 0, 0]) cylinder(r=17, h=120, center=true, $fn=40); rotate([0, 90, 0]) cylinder(r=6.6, h=140, center=true, $fn=28); }
    for (k=[0:7]) rotate(k*45 + 22.5) translate([66, 0, zb - 1]) cylinder(r=9, h=9, $fn=28); }
module hyc_diff_pignons(zc) translate([0, 0, zc]) scale(0.82) { for (s=[0, 1]) mirror([0, 0, s]) mel_conique(16, 27, 17, 0.66, 17.9, 14);
    for (s=[0, 180]) rotate([0, 90, s]) mel_conique(10, 16.9, 27, 0.66, 7.9, 8); rotate([0, 90, 0]) cylinder(r=7.9, h=112, center=true, $fn=28); }

// ---------------------------------------------------------------- roue libre à galets, joint à lèvre, bornes de phases
module hyc_roue_libre(r0, r1, w) { mel_bague(r0, r0 + 5, w); mel_bague(r1 - 5, r1, w); let(rm = (r0 + r1)/2, d = (r1 - r0)/2 - 5) for (k=[0:15]) rotate(k*22.5) translate([rm, 0, 1.5]) rotate(25) scale([1, 0.6, 1]) cylinder(r=d + 0.4, h=w - 3, $fn=16); }
module hyc_joint(r0, r1, w) { mel_bague(r0 + 3, r1, 2); mel_bague(r1 - 3, r1, w); rotate_extrude($fn=48) polygon([[r0, w*0.55], [r0 + 3.4, 1.5], [r0 + 3.4, w - 1.5], [r0 + 1.6, w - 1.5]]); }
HYC_PH = [-20, 0, 20];                                                               // écart des trois phases
// repère des bornes : +Z local radial (sortie du carter), +Y local le long de l'axe de la machine ; hauteur z0 de la paroi
module hyc_bornes_embase(z0) for (x=HYC_PH) translate([x, 0, z0 - 9]) { cylinder(r=5, h=14, $fn=20); translate([0, 0, 9]) cylinder(r=8, h=3, $fn=24); }
module hyc_bornes_connecteur(z0) difference() { union() { translate([0, 0, z0 + 15]) rbox([66, 26, 24], 5); translate([0, 0, z0 + 4.6]) linear_extrude(height=4) rrect(76, 24, 6); }
    for (x=HYC_PH) translate([x, 0, z0]) cylinder(r=5.2, h=40, $fn=20); }
module hyc_bornes_cables(z0, h, fuite=[0, 0]) for (x=HYC_PH) { translate([x, 0, z0 + 5.4]) cylinder(r=5, h=24, $fn=20); pipe([[x, 0, z0 + 28], [x, 0, z0 + 30 + h*0.3], [x + fuite[0], fuite[1], z0 + 30 + h]], 5, 14); }
module hyc_bornes_manchons(z0) for (x=HYC_PH) translate([x, 0, z0 + 27.2]) cylinder(r1=8, r2=6.4, h=12, $fn=20);
