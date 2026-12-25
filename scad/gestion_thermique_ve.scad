// Thème GESTION THERMIQUE DU VÉHICULE ÉLECTRIQUE — boucles de liquide (eau glycolée) du compartiment avant.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au sol, à l'aplomb de
// l'essieu avant. Unités : mm.
// Boucle « électronique et moteur » : radiateur basse température (façade) -> pompe 1 -> onduleur -> moteur ->
// vanne multivoies -> radiateur. Boucle « batterie » : vanne -> pompe 2 -> chauffage PTC -> refroidisseur de
// batterie (chiller, côté fluide frigorigène relié à la climatisation) -> plaque froide du pack -> vanne.
// La vanne multivoies relie ou sépare les deux boucles (récupération de chaleur, préchauffage de la batterie).
// Architecture représentative : nombre de pompes (2 à 3), type de vanne, présence et type du chauffage PTC (sur
// l'eau, sur l'air, ou absent avec pompe à chaleur) varient selon les constructeurs. Implantation alignée sur la
// scène vehicule_ev (radiateur en façade à x = 705, pompe et vase à droite, chiller bas près du tablier).
// Toutes les pièces sont modélisées en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

// ---------- balayage d'un tube en polyèdre (repris d'injection_diesel, préfixé)
function gtv_u(v) = v / norm(v);
function gtv_tan(P) = [for (i=[0:len(P)-1]) gtv_u(P[min(i+1, len(P)-1)] - P[max(i-1, 0)])];
function gtv_n0(t) = let(up = abs(t[2]) > 0.9 ? [1,0,0] : [0,0,1]) gtv_u(up - (up*t)*t);
function gtv_pt(T, i, acc) = i >= len(T) ? acc : gtv_pt(T, i+1, concat(acc, [gtv_u(acc[i-1] - (acc[i-1]*T[i])*T[i])]));
function gtv_bez(p0, p1, p2, p3, n=16) = [for (i=[0:n]) let(t=i/n) pow(1-t,3)*p0 + 3*pow(1-t,2)*t*p1 + 3*(1-t)*t*t*p2 + pow(t,3)*p3];
function gtv_ring(P, T, N, r, i, sides) = let(B = cross(N[i], T[i])) [for (j=[0:sides-1]) let(a=360*j/sides) P[i] + r*cos(a)*N[i] + r*sin(a)*B];
function gtv_mesh(P, r, sides=20) = let(n = len(P), T = gtv_tan(P), N = gtv_pt(T, 1, [gtv_n0(T[0])]), e = (n-1)*sides)
    [[for (i=[0:n-1]) each gtv_ring(P, T, N, r, i, sides)],
     concat([for (i=[0:n-2], j=[0:sides-1]) [i*sides+j, i*sides+(j+1)%sides, (i+1)*sides+(j+1)%sides, (i+1)*sides+j]],
            [[for (j=[sides-1:-1:0]) j]], [[for (j=[0:sides-1]) e+j]])];
module gtv_poly(M) let(offs = [for (i=0, a=0; i<len(M); a=a+len(M[i][0]), i=i+1) a])
    polyhedron(points=[for (m=M) each m[0]], faces=[for (k=[0:len(M)-1]) for (f=M[k][1]) [for (v=f) v+offs[k]]], convexity=10);
module gtv_orient(p, d) let(u=gtv_u(d)) translate(p) rotate([0, acos(u[2]), atan2(u[1], u[0])]) children();
// durite entre deux orifices : [point, direction de sortie] ; k : tension des tangentes
function gtv_hose(a, b, k=0.4, n=24) = let(L = norm(b[0] - a[0]) * k) gtv_bez(a[0], a[0] + gtv_u(a[1])*L, b[0] + gtv_u(b[1])*L, b[0], n);
// embout à olive le long de +Z (longueur l, rayon r)
module gtv_embout(r, l) { cylinder(r=r, h=l, $fn=28); translate([0, 0, l-10]) cylinder(r1=r+2.2, r2=r, h=7, $fn=28); translate([0,0,-2]) cylinder(r=r+4, h=4, $fn=28); }

// ---------- cotes générales
GTV_RAD   = [705, 0, 425];                 // centre du faisceau du radiateur basse température
GTV_RAD_S = [28, 640, 380];                // épaisseur, largeur, hauteur du faisceau
GTV_P1    = [470, -430, 290];              // pompe 1 (boucle électronique et moteur), axe X
GTV_P2    = [0, -560, 330];               // pompe 2 (boucle batterie), axe X
GTV_V     = [300, -600, 500];              // vanne multivoies (axe Z)
GTV_CH    = [-330, -430, 380];             // refroidisseur de batterie (chiller)
GTV_PTC   = [-200, 125, 420];              // chauffage PTC sur l'eau
GTV_VASE  = [430, -640, 720];              // vase d'expansion

// orifices : [point de raccordement, direction de sortie]
GTV_R_IN  = [[650, 335, 570], [-1, 0, 0]];
GTV_R_OUT = [[650, -335, 280], [-1, 0, 0]];
GTV_P1_IN = [GTV_P1 + [75, 0, 0], [1, 0, 0]];
GTV_P1_OUT= [GTV_P1 + [10, 0, 85], [0, 0, 1]];
GTV_P2_IN = [GTV_P2 + [75, 0, 0], [1, 0, 0]];
GTV_P2_OUT= [GTV_P2 + [10, 0, 85], [0, 0, 1]];
GTV_O_IN  = [[495, -150, 520], [1, 0, 0]];
GTV_O_OUT = [[495, -250, 520], [1, 0, 0]];
GTV_M_IN  = [[180, -425, 330], [0, -1, 0]];
GTV_M_OUT = [[320, -425, 330], [0, -1, 0]];
function gtv_vport(a) = [GTV_V + [80*cos(a), 80*sin(a), 0], [cos(a), sin(a), 0]];
GTV_VA = [0, 90, 180, 240];                // vers radiateur, retour moteur, vers pompe 2, retour batterie
GTV_CH_IN = [GTV_CH + [80, -30, -10], [1, 0, 0]];
GTV_CH_OUT= [GTV_CH + [80, 30, -10], [1, 0, 0]];
GTV_PTC_IN = [GTV_PTC + [110, -35, 0], [1, 0, 0]];
GTV_PTC_OUT= [GTV_PTC + [110, 35, 0], [1, 0, 0]];
GTV_B_IN  = [[-420, -200, 230], [1, 0, 0]];
GTV_B_OUT = [[-420, -110, 230], [1, 0, 0]];
GTV_VASE_OUT = [GTV_VASE + [0, 0, -100], [0, 0, -1]];
GTV_P1_TEE   = [GTV_P1 + [55, 0, 30], [0, 0, 1]];

// tracés des durites (GTV_W1 : passage au-dessus du motoventilateur)
GTV_W1 = [[590, 0, 690], [0, -1, 0]];
GTV_W2 = [230, -385, 492];                 // passage au-dessus du moteur (onduleur -> moteur)
GTV_W3 = [60, -640, 235];                  // passage sous la pompe 2 (retour de batterie)
GTV_D3 = gtv_u([0.91, -0.41, 0]);
function gtv_b2(a, la, b, lb, n=24) = gtv_bez(a[0], a[0] + gtv_u(a[1])*la, b[0] + gtv_u(b[1])*lb, b[0], n);   // idem gtv_hose, tensions séparées
function gtv_hjoin(a, b) = concat(a, [for (i=[1:len(b)-1]) b[i]]);
GTV_H1 = [gtv_hose(GTV_R_OUT, GTV_P1_IN), gtv_b2(GTV_P1_OUT, 300, GTV_O_IN, 190),
          gtv_hjoin(gtv_b2(GTV_O_OUT, 60, [GTV_W2, [1, 0, 0]], 230), gtv_b2([GTV_W2, [-1, 0, 0]], 70, GTV_M_IN, 90)),
          gtv_hose(GTV_M_OUT, gtv_vport(GTV_VA[1]), 0.5), gtv_hjoin(gtv_hose(gtv_vport(GTV_VA[0]), GTV_W1, 0.4, 20), gtv_hose([GTV_W1[0], -GTV_W1[1]], GTV_R_IN, 0.4, 20))];
GTV_H2 = [gtv_hose(gtv_vport(GTV_VA[2]), GTV_P2_IN, 0.4, 28), gtv_b2(GTV_P2_OUT, 150, GTV_PTC_IN, 120, 28),
          gtv_b2(GTV_PTC_OUT, 130, GTV_CH_IN, 200, 28), gtv_b2(GTV_CH_OUT, 143, GTV_B_IN, 143),
          gtv_hjoin(gtv_b2(GTV_B_OUT, 200, [GTV_W3, -GTV_D3], 200, 28), gtv_b2([GTV_W3, GTV_D3], 120, gtv_vport(GTV_VA[3]), 120))];
GTV_H3 = [gtv_hose(GTV_VASE_OUT, GTV_P1_TEE, 0.5)];
GTV_ENDS1 = [GTV_R_OUT, GTV_P1_IN, GTV_P1_OUT, GTV_O_IN, GTV_O_OUT, GTV_M_IN, GTV_M_OUT, gtv_vport(GTV_VA[1]), gtv_vport(GTV_VA[0]), GTV_R_IN];
GTV_ENDS2 = [gtv_vport(GTV_VA[2]), GTV_P2_IN, GTV_P2_OUT, GTV_PTC_IN, GTV_PTC_OUT, GTV_CH_IN, GTV_CH_OUT, GTV_B_IN, GTV_B_OUT, gtv_vport(GTV_VA[3])];

// ============================================================ RADIATEUR BASSE TEMPÉRATURE
// faisceau : dessin dans le plan YZ, extrusion selon X
module gtv_yz() multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();
module gtv_radiateur() translate([GTV_RAD[0], 0, GTV_RAD[2]]) gtv_yz() {
    linear_extrude(height=GTV_RAD_S[0] - 6, center=true) square([GTV_RAD_S[1] - 2, GTV_RAD_S[2]], center=true);          // ailettes
    linear_extrude(height=GTV_RAD_S[0], center=true) for (k=[0:36]) translate([0, -GTV_RAD_S[2]/2 + 10 + k*10]) square([GTV_RAD_S[1] - 2, 3.4], center=true);  // tubes plats
}
module gtv_radiateur_boites() {
    for (s=[-1, 1]) translate([GTV_RAD[0], s*(GTV_RAD_S[1]/2 + 14), GTV_RAD[2]]) rbox([GTV_RAD_S[0] + 16, 30, GTV_RAD_S[2] + 24], 8);
    // embouts d'entrée (haut gauche) et de sortie (bas droite), vers l'arrière
    for (p=[GTV_R_IN, GTV_R_OUT]) gtv_orient([GTV_RAD[0] - 12, p[0][1], p[0][2]], [-1, 0, 0]) gtv_embout(12, 43);
    // pattes de fixation et pions caoutchouc
    for (s=[-1, 1], z=[-1, 1]) translate([GTV_RAD[0], s*(GTV_RAD_S[1]/2 + 14), GTV_RAD[2] + z*(GTV_RAD_S[2]/2 + 20)]) cylinder(r=7, h=24, center=true, $fn=20);
    translate([GTV_RAD[0], -(GTV_RAD_S[1]/2 + 14), GTV_RAD[2] - GTV_RAD_S[2]/2 - 12]) rotate([180, 0, 0]) { cylinder(r=9, h=6, $fn=6); }  // bouchon de vidange
}

// ============================================================ MOTOVENTILATEUR (buse, hélice, moteur, module de commande)
GTV_FAN = [671, 0, 425];                   // buse appliquée contre le faisceau
module gtv_buse() translate([GTV_FAN[0] + 14, 0, 0]) gtv_yz() {
    linear_extrude(height=6) difference() { translate([0, GTV_RAD[2]]) offset(r=12) square([GTV_RAD_S[1] - 40, GTV_RAD_S[2] - 30], center=true);
                                           translate([0, GTV_FAN[2]]) circle(178, $fn=fn_mid); }
    translate([0, GTV_FAN[2], -40]) linear_extrude(height=46) difference() { circle(184, $fn=fn_mid); circle(178, $fn=fn_mid); }   // virole
    translate([0, GTV_FAN[2], -40]) for (a=[90, 210, 330]) rotate(a) translate([110, 0, 0]) linear_extrude(height=6) square([150, 10], center=true);  // bras du moteur
}
module gtv_helice() translate([GTV_FAN[0] + 8, 0, GTV_FAN[2]]) rotate([0, -90, 0]) {
    cylinder(r=52, h=34, $fn=48);
    for (k=[0:6]) rotate(k*360/7) linear_extrude(height=28, twist=-28, slices=4) translate([46, -2]) polygon([[0, -16], [118, -34], [124, 6], [0, 20]]);
    difference() { cylinder(r=172, h=10, $fn=fn_mid); translate([0,0,-1]) cylinder(r=166, h=12, $fn=fn_mid); }               // anneau
}
module gtv_moteur_ventilateur() translate([GTV_FAN[0] - 26, 0, GTV_FAN[2]]) rotate([0, -90, 0]) {
    rcyl(46, 62, 6); translate([0, 0, 62]) cylinder(r=14, h=8, $fn=20);
    translate([40, 50, 10]) rotate([0, 0, 40]) difference() { rbox([30, 22, 24], 3); translate([0, 0, 6]) rbox([24, 16, 24], 2); }
}

// ============================================================ POMPES À EAU ÉLECTRIQUES (×2) — repère local : axe +X
module gtv_pompe() {
    translate([-80, 0, 0]) rotate([0, 90, 0]) rcyl(38, 72, 8);                                         // moteur
    translate([-8, 0, 0]) rotate([0, 90, 0]) hull() { cylinder(r=48, h=38, $fn=48); translate([-18, 0, 0]) cylinder(r=34, h=38, $fn=36); }  // volute
    translate([30 - eps, 0, 0]) rotate([0, 90, 0]) gtv_embout(12, 45);                                 // aspiration axiale
    translate([10, 0, 40]) gtv_embout(12, 45);                                                           // refoulement
    translate([-66, 0, 38]) difference() { rbox([26, 20, 20], 3); translate([0, 0, 5]) rbox([21, 15, 20], 2); }   // connecteur
}
module gtv_pompe_support() { translate([-46, 0, 0]) rotate([0, 90, 0]) difference() { cylinder(r=46, h=20, $fn=48); translate([0,0,-1]) cylinder(r=39, h=22, $fn=48); }
                             translate([-36, 0, -56]) rbox([20, 60, 24], 4); }
module gtv_pompe1() translate(GTV_P1) { gtv_pompe(); translate([55, 0, 0]) cylinder(r=7, h=30, $fn=20); }   // té de remplissage (vase)
module gtv_pompe2() translate(GTV_P2) gtv_pompe();
module gtv_support1() translate(GTV_P1) gtv_pompe_support();
module gtv_support2() translate(GTV_P2) gtv_pompe_support();

// ============================================================ VANNE MULTIVOIES
module gtv_vanne() translate(GTV_V) {
    translate([0, 0, -35]) rcyl(48, 70, 6);
    for (a=GTV_VA) rotate([0, 0, a]) translate([44, 0, 0]) rotate([0, 90, 0]) gtv_embout(11, 36);
    for (a=[45, 135, 315]) rotate([0, 0, a]) translate([54, 0, -30]) difference() { cylinder(r=9, h=8, $fn=20); translate([0,0,-1]) cylinder(r=4, h=10, $fn=16); }
}
module gtv_vanne_actionneur() translate(GTV_V + [0, 0, 35]) {
    translate([0, 0, 28]) rbox([96, 74, 56], 8);
    translate([52, 0, 34]) difference() { rbox([20, 26, 22], 3); translate([5, 0, 0]) rbox([18, 21, 17], 2); }
}

// ============================================================ REFROIDISSEUR DE BATTERIE (CHILLER) ET DÉTENDEUR ÉLECTRONIQUE
module gtv_chiller() translate(GTV_CH) {
    for (k=[0:11]) translate([0, 0, -35 + k*5.8]) rbox_v([140, 92, 4.6], 6);                          // plaques
    rbox_v([134, 86, 72], 5);                                                                          // brasées entre elles
    translate([0, 0, -38]) rbox_v([146, 98, 6], 8); translate([0, 0, 36]) rbox_v([146, 98, 6], 8);
    for (p=[GTV_CH_IN, GTV_CH_OUT]) gtv_orient(p[0] - GTV_CH - [36, 0, 0], [1, 0, 0]) gtv_embout(9.5, 36);
    translate([-30, 0, 39]) rbox([56, 70, 26], 4);                                                     // bride fluide frigorigène
    for (y=[-20, 20]) translate([-44, y, 50]) cylinder(r=8, h=26, $fn=24);
}
module gtv_detendeur() translate(GTV_CH + [-6, 0, 66.9]) {                                              // posé sur la bride du refroidisseur
    translate([14, 0, 0]) rbox([40, 34, 30], 4);
    translate([33, 0, 0]) rotate([0, 90, 0]) cylinder(r=18, h=36, $fn=36);                               // moteur pas à pas
    translate([55, 0, 24]) difference() { rbox([18, 20, 16], 3); translate([0, 0, 4]) rbox([13, 15, 16], 2); }
}

// ============================================================ CHAUFFAGE PTC HAUTE TENSION (SUR L'EAU)
module gtv_ptc() translate(GTV_PTC) {
    rbox([200, 140, 90], 12);
    for (k=[-3:3]) translate([k*24, 0, 45]) rbox_v([10, 120, 6], 3);
    for (p=[GTV_PTC_IN, GTV_PTC_OUT]) gtv_orient(p[0] - GTV_PTC - [36, 0, 0], [1, 0, 0]) gtv_embout(9.5, 36);
    for (x=[-1, 1], y=[-1, 1]) translate([x*108, y*56, -40]) difference() { cylinder(r=10, h=6, $fn=24); translate([0,0,-1]) cylinder(r=4, h=8, $fn=16); }
}
module gtv_ptc_connecteur() translate(GTV_PTC + [-40, 0, 45]) { rbox([60, 44, 30], 6); translate([-20, 50, -10]) rbox([24, 24, 20], 3); }

// ============================================================ VASE D'EXPANSION ET BOUCHON
module gtv_vase() translate(GTV_VASE) {
    difference() { rbox([170, 140, 150], 26); translate([0, 0, 2.5]) rbox([160, 130, 135], 22); }
    translate([40, 30, 74]) cylinder(r=26, h=20, $fn=48);                                              // goulot
    translate([0, 0, -100]) cylinder(r=8, h=30, $fn=24);                                                 // sortie
    translate([0, 0, -86]) cylinder(r1=10, r2=8, h=6, $fn=24);
    for (k=[0:1]) translate([-86, 0, -20 + k*50]) cube([4, 30, 2], center=true);                        // repères MIN / MAX
    translate([-60, -72, 20]) rbox([20, 14, 30], 3);                                                    // patte
}
module gtv_vase_bouchon() translate(GTV_VASE + [40, 30, 94]) { cylinder(r=30, h=14, $fn=48); for (k=[0:11]) rotate(k*30) translate([30, 0, 7]) cube([3, 4, 14], center=true); }

// ============================================================ CAPTEURS DE TEMPÉRATURE (montés en té sur les durites)
// té : bague traversée par la durite (point i du tracé h, rayon r), sonde perpendiculaire à la durite
module gtv_capteur(h, i, r) let(p = h[i], t = gtv_u(h[i+1] - h[i-1]), n = gtv_n0(t)) difference() {
    gtv_orient(p, n) { sphere(r + 4, $fn=24); translate([0, 0, r - 2]) hex(19, 8); translate([0, 0, r + 6 - eps]) cylinder(r=8, h=12, $fn=24);
                       translate([0, 0, r + 25]) difference() { rbox_v([18, 16, 16], 3); translate([0, 0, 3]) rbox_v([13, 11, 16], 2); } }
    gtv_orient(p - t*30, t) cylinder(r=r, h=60, $fn=20);
}
module gtv_capteur_radiateur() gtv_capteur(GTV_H1[0], 8, 12);
module gtv_capteur_batterie() gtv_capteur(GTV_H2[3], 10, 10);
module gtv_capteur_retour() gtv_capteur(GTV_H2[4], 18, 10);

// ============================================================ DURITES ET RACCORDS RAPIDES
module gtv_durites_1() gtv_poly([for (h=GTV_H1) gtv_mesh(h, 12, 20)]);
module gtv_durites_2() gtv_poly([for (h=GTV_H2) gtv_mesh(h, 10, 20)]);
module gtv_durite_vase() gtv_poly([for (h=GTV_H3) gtv_mesh(h, 7, 16)]);
// manchon enfilé à cheval sur la durite (20 mm) et sur l'olive de l'embout (6 mm)
module gtv_raccord(e, r) gtv_orient(e[0] + gtv_u(e[1])*20, -e[1]) {
    difference() { cylinder(r=17, h=26, $fn=28); translate([0, 0, -1]) cylinder(r=r, h=28, $fn=20); translate([0, 0, 20]) cylinder(r=14.6, h=10, $fn=28); }
    translate([0, 18, 8]) cube([10, 5, 12], center=true);
}
module gtv_raccords() { for (e=GTV_ENDS1) gtv_raccord(e, 12); for (e=GTV_ENDS2) gtv_raccord(e, 10); }

// ============================================================ CONTEXTE : MOTEUR, ONDULEUR, AVANT DU PACK
module gtv_contexte_moteur() {
    translate([250, -60, 330]) rotate([90, 0, 0]) rcyl(130, 330, 20, fn_mid);
    translate([200, 200, 320]) rbox([260, 200, 300], 40);
    translate([250, -40, 560]) rbox([420, 560, 140], 30);
    for (p=[GTV_O_IN, GTV_O_OUT]) gtv_orient(p[0] - [40, 0, 0], [1, 0, 0]) gtv_embout(12, 40);
    for (p=[GTV_M_IN, GTV_M_OUT]) gtv_orient(p[0] + [0, 40, 0], [0, -1, 0]) gtv_embout(12, 40);
}
module gtv_contexte_pack() {
    translate([-560, -100, 200]) rbox([260, 900, 120], 20);
    for (p=[GTV_B_IN, GTV_B_OUT]) gtv_orient(p[0] - [32, 0, 0], [1, 0, 0]) gtv_embout(10, 32);
}
