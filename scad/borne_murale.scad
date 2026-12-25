// Thème BORNE MURALE AC (wallbox) — famille générique, aucune marque ni référence.
// Repère propre au thème (et non le repère véhicule de common.scad) :
//   X vers la droite quand on regarde la borne, Y vers l'arrière (vers le mur), Z vers le haut.
//   Origine : au bas de l'enveloppe, au milieu de sa largeur, sur la face du mur (Y = 0).
//   La face avant de la borne regarde donc vers -Y. Unités : mm.
//   En service, le bas de la borne est posé vers 0,9 à 1,2 m du sol (non représenté).
// Architecture représentée : borne « en coffret » à protections intégrées sur rail DIN (différentiel,
// contacteur, compteur, détection du courant continu 6 mA), carte de contrôle en haut, socle Type 2 à
// obturateurs en bas. Les variantes exclusives sont dessinées « à côté », sur le mur :
//   câble attaché (à gauche, X < 0), platine murale et différentiel au tableau (à droite, X > 0).
// Les membranes à percer et le presse-étoupe vissé sont montrés sur des entrées différentes du fond.
// Toutes les pièces sont dessinées en position montée ; l'éclaté est fait par le visualiseur.
// Ce fichier est aussi inclus par raccordement_borne.scad et accessoires_recharge.scad (module bm_borne_bloc).
include <common.scad>

// ---------- cotes générales
BM_W  = 260;     // largeur de l'enveloppe (X)
BM_H  = 400;     // hauteur de l'enveloppe (Z)
BM_DF = 100;     // profondeur du fond (Y, depuis le mur)
BM_DC = 35;      // profondeur du capot avant
BM_R  = 26;      // rayon des angles (vue de face)
BM_T  = 3;       // épaisseur des parois
BM_SOC = [0, 70];          // centre du socle Type 2 (X, Z)
BM_RAIL_Z = 220;           // axe du rail DIN des protections
BM_RAIL_Y = -3;            // face d'appui du rail (sur le fond)
BM_DIN_Y0 = -10.5;         // face avant du rail = dos des modules
BM_ENT_Y = -50;            // plan des entrées de câble (milieu de la profondeur du fond)
BM_ENT_AC = 72;            // X de l'entrée d'alimentation (presse-étoupe)
BM_ENT_M  = [-88, -56];    // X des entrées à membrane (Ethernet, compteur externe / contacts secs)
BM_VIS_HAUT = [[-70, 370], [70, 370]];    // vis d'accrochage supérieures (X, Z)
BM_VIS_BAS  = [[-106, 30], [106, 30]];    // vis inférieures
BM_VC_Z = 5.9;              // portée de la tête des 2 vis du capot (par le dessous)
BM_SOC_VIS = [[-25, -53.5], [25, -53.5], [-25, 53.5], [25, 53.5]];   // vis de la bride du socle (autour de BM_SOC)
BM_SOC_BRIDE_Y = -BM_DF - BM_DC + 10;   // appui de la bride du socle sur les colonnes du fond (derrière le capot)
BM_VIS_CACHE = [[-108, 150], [108, 150], [-108, 268], [108, 268], [-108, 378], [108, 378]];
BM_XB = -370;              // variante B câble attaché, représentée à gauche
BM_XP = 370;               // variante B platine murale et différentiel au tableau, représentés à droite

// ---------- utilitaires du thème
// profil 2D (x, z) extrudé selon -Y : solide de Y = y0 - h à Y = y0
module bm_xz(y0, h) translate([0, y0, 0]) rotate([90, 0, 0]) linear_extrude(height=h) children();
// profil 2D (y, z) extrudé selon +X, centré en x0 sur une largeur w
module bm_yz(x0, w) translate([x0 - w/2, 0, 0]) rotate([90, 0, 90]) linear_extrude(height=w) children();
// contour de l'enveloppe vu de face
module bm_contour(dw=0, r=BM_R) translate([0, BM_H/2]) rrect(BM_W - 2*dw, BM_H - 2*dw, r);

// profil Type 2 (cercle à méplat supérieur) et broches [x, y, rayon] : CP, PP en haut ; N, PE, L1 ; L3, L2
module bm_t2_2d(r) intersection() { circle(r, $fn=72); translate([0, -0.18*r]) square([2*r + 2, 2*r], center=true); }
BM_T2_PINS = [[-8, 15, 1.6], [8, 15, 1.6], [-16, 1, 3], [0, 1, 3.2], [16, 1, 3], [-9.5, -13, 3], [9.5, -13, 3]];

// ---------- balayage d'un tube en polyèdre (repris de recharge.scad, préfixé)
function bm_u(v) = v / norm(v);
function bm_tan(P) = [for (i=[0:len(P)-1]) bm_u(P[min(i+1, len(P)-1)] - P[max(i-1, 0)])];
function bm_n0(t) = let(up = abs(t[2]) > 0.9 ? [1,0,0] : [0,0,1]) bm_u(up - (up*t)*t);
function bm_pt(T, i, acc) = i >= len(T) ? acc : bm_pt(T, i+1, concat(acc, [bm_u(acc[i-1] - (acc[i-1]*T[i])*T[i])]));
function bm_bez(p0, p1, p2, p3, n=16) = [for (i=[0:n]) let(t=i/n) pow(1-t,3)*p0 + 3*pow(1-t,2)*t*p1 + 3*(1-t)*t*t*p2 + pow(t,3)*p3];
function bm_join(L) = [for (k=[0:len(L)-1]) for (i=[(k==0 ? 0 : 1):1:len(L[k])-1]) L[k][i]];   // pas explicite : une liste d'un point est sautée
function bm_ring(P, T, N, r, i, sides) = let(B = cross(N[i], T[i])) [for (j=[0:sides-1]) let(a=360*j/sides) P[i] + r*cos(a)*N[i] + r*sin(a)*B];
function bm_mesh(P, r, sides=16) = let(n = len(P), T = bm_tan(P), N = bm_pt(T, 1, [bm_n0(T[0])]), e = (n-1)*sides)
    [[for (i=[0:n-1]) each bm_ring(P, T, N, r, i, sides)],
     concat([for (i=[0:n-2], j=[0:sides-1]) [i*sides+j, i*sides+(j+1)%sides, (i+1)*sides+(j+1)%sides, (i+1)*sides+j]],
            [[for (j=[sides-1:-1:0]) j]], [[for (j=[0:sides-1]) e+j]])];
module bm_poly(M) let(offs = [for (i=0, a=0; i<len(M); a=a+len(M[i][0]), i=i+1) a])
    polyhedron(points=[for (m=M) each m[0]], faces=[for (k=[0:len(M)-1]) for (f=M[k][1]) [for (v=f) v+offs[k]]], convexity=10);

// vis à tête cylindrique, axe +Z, tête en z = 0 (sous la tête : z < 0)
module bm_vis(d=6, L=20, tete=true) {
    translate([0, 0, -L]) cylinder(d=d, h=L + eps, $fn=16);
    if (tete) difference() { cylinder(d=d*1.8, h=d*0.6, $fn=24); translate([0, 0, d*0.35]) cube([d*1.2, d*0.25, d], center=true); }
}

// ============================================================ 1. CAPOT AVANT (façade), fenêtre RFID, voyant, 2 vis par le dessous
module bm_capot_brut(dw=0, ext=0) hull() {
    bm_xz(-BM_DF + ext, eps + ext) bm_contour(dw, BM_R - dw);
    bm_xz(-BM_DF - BM_DC + 5 + dw, 5) bm_contour(8 + dw, BM_R - 4 - dw);
}
module bm_capot() {
    difference() {
        bm_capot_brut();
        bm_capot_brut(BM_T, 2);                                                          // coque de 3 mm, ouverte côté mur
        bm_xz(-BM_DF + 1, 50) translate(BM_SOC) rrect(92, 102, 14);                     // passage du socle Type 2
        bm_xz(-BM_DF - 20, 30) translate([0, 330]) rrect(100, 50, 8);                    // fenêtre du lecteur RFID
        bm_xz(-BM_DF - 20, 30) translate([0, 284]) rrect(120, 6, 2.5);                     // fente du voyant d'état
        for (x=[-90, 90]) translate([x, -BM_DF - 17, -1]) cylinder(r=5.2, h=BM_VC_Z + 1, $fn=24);   // lamage des vis du dessous
        for (x=[-90, 90]) translate([x, -BM_DF - 17, -1]) cylinder(r=2.8, h=30, $fn=16);           // trous de passage
    }
    // portée plane des vis, à l'intérieur de la coque (les vis se prennent dans les pattes du fond)
    for (x=[-90, 90]) translate([x, -BM_DF - 17, BM_VC_Z]) difference() { cylinder(r=6.5, h=3.2, $fn=24); translate([0, 0, -1]) cylinder(r=2.8, h=6, $fn=16); }
}
module bm_capot_fenetre() bm_xz(-BM_DF - BM_DC + BM_T, 2.5) translate([0, 330]) rrect(99.6, 49.6, 7.8);
module bm_capot_voyant() bm_xz(-BM_DF - BM_DC + BM_T, 2.5) translate([0, 284]) rrect(119.6, 5.6, 2.3);
module bm_capot_vis() for (x=[-90, 90]) translate([x, -BM_DF - 17, BM_VC_Z]) rotate([180, 0, 0]) bm_vis(5, 18);

// ============================================================ 2. CACHE DE MAINTENANCE (protège les parties sous tension, 6 vis)
module bm_cache() {
    difference() {
        bm_xz(-92, 3) translate([0, 263]) rrect(236, 252, 10);
        for (p=BM_VIS_CACHE) translate([p[0], -80, p[1]]) rotate([90, 0, 0]) cylinder(r=2.8, h=20, $fn=14);
        for (k=[0:5]) bm_xz(-94, 2) translate([-60 + 24*k, 345]) rrect(6, 40, 3);    // ouïes d'aération
    }
    for (p=BM_VIS_CACHE) translate([p[0], -95 + eps, p[1]]) rotate([90, 0, 0]) bm_vis(4, 8);
}

// ============================================================ 3. SOCLE TYPE 2 À OBTURATEURS (variante A) ou CÂBLE ATTACHÉ (variante B)
BM_SOC_YF = -BM_DF - BM_DC - 33;   // face avant du boîtier de socle (33 mm devant le capot)
// bride = true : bride vissée sur les colonnes du fond ; le capot coulisse autour du socle et la cache
module bm_socle(bride=true) {
    if (bride) bm_socle_bride();
    difference() {
        union() {
            hull() { bm_xz(-BM_DF - BM_DC + 6, 6) translate(BM_SOC) rrect(86, 96, 14);
                     bm_xz(BM_SOC_YF + 4, 4) translate(BM_SOC + [0, -2]) rrect(80, 86, 12); }
            bm_xz(-82, 47 + eps) translate(BM_SOC) circle(31, $fn=48);                   // corps arrière, dans la borne
        }
        bm_xz(-140, 29) translate(BM_SOC) offset(r=2) bm_t2_2d(28.5);                    // alvéole de la fiche
    }
    // face isolante avec alvéoles femelles
    difference() {
        bm_xz(-140 + eps, 10) translate(BM_SOC) bm_t2_2d(25);
        for (p=BM_T2_PINS) bm_xz(-142, 9) translate(BM_SOC + [p[0], p[1]]) circle(p[2] + 0.9, $fn=16);
    }
    // charnière du couvercle
    translate([0, BM_SOC_YF + 4, BM_SOC[1] + 44]) rotate([0, 90, 0]) cylinder(r=4, h=60, center=true, $fn=16);
}
// y0 : plan d'appui de la bride (épaisseur 4 mm vers -Y), 4 vis
module bm_socle_bride(y0=BM_SOC_BRIDE_Y, L=16) {
    difference() {
        bm_xz(y0, 4) translate(BM_SOC) rrect(104, 115, 14);
        bm_xz(y0 + 1, 6) translate(BM_SOC) circle(30, $fn=48);
        for (p=BM_SOC_VIS) bm_xz(y0 + 1, 6) translate(BM_SOC + p) circle(2.3, $fn=14);
    }
    for (p=BM_SOC_VIS) translate([BM_SOC[0] + p[0], y0 - 4 + eps, BM_SOC[1] + p[1]]) rotate([90, 0, 0]) bm_vis(4, L);
}
// obturateurs : volets qui masquent les alvéoles de puissance tant que la fiche n'est pas engagée
module bm_socle_obturateurs() difference() {
    bm_xz(-150, 2) translate(BM_SOC) intersection() { bm_t2_2d(25); translate([0, -12]) square([60, 30], center=true); }
    bm_xz(-149, 4) translate(BM_SOC + [0, -12]) square([2, 30], center=true);
}
// couvercle à ressort, ouvert à 95° vers le haut
module bm_socle_couvercle() translate([0, BM_SOC_YF + 4, BM_SOC[1] + 44]) rotate([-95, 0, 0]) translate([0, -4, -44]) {
    bm_xz(0, 5) rrect(78, 86, 12);
    bm_xz(6, 6 + eps) bm_t2_2d(27);                                       // téton d'étanchéité
    translate([0, -2, 44]) rotate([0, 90, 0]) cylinder(r=4.5, h=40, center=true, $fn=16);
}

// variante B : câble Type 2 attaché, représenté à gauche de la borne (lové), avec son embout de sortie
BM_CB_C = [BM_XB, -40, 270];   // centre de la boucle
BM_CB_R = 80;                  // rayon de la boucle
BM_CB_TURNS = 2.5;
function bm_cb_helix() = [for (i=[0:round(BM_CB_TURNS*28)]) let(t=i/28, a=90 + 360*t)
    BM_CB_C + [BM_CB_R*cos(a), -20*t, BM_CB_R*sin(a)]];
function bm_cb_path() = let(H = bm_cb_helix(), e = H[len(H)-1]) bm_join([
    bm_bez([BM_XB - 30, -40, 440], [BM_XB - 30, -40, 400], H[0] + [50, 0, 0], H[0], 10),
    H,
    bm_bez(e, e + [45, 0, 0], [BM_XB, -64, 165], [BM_XB, -64, 122], 10),
    [[BM_XB, -64, 122], [BM_XB, -64, 114]]]);     // l'axe de la poignée est décalé de 4 mm par rapport à celui de la tête
module bm_cable_attache() bm_poly([bm_mesh(bm_cb_path(), 7, 14)]);
// embout de sortie : passe-câble et bride anti-traction du câble attaché, conducteurs embouts
module bm_cable_attache_embout() {
    translate([BM_XB - 30, -40, 440]) { cylinder(r=13, h=24, $fn=6); translate([0, 0, 24 - eps]) cylinder(r=11, h=12, $fn=28);
        for (k=[0:5]) let(a = 360*k/6) translate([6*cos(a), 6*sin(a), 36]) cylinder(r=1.8, h=26, $fn=8); }
}
module bm_cable_attache_cosses() translate([BM_XB - 30, -40, 440]) for (k=[0:5]) let(a = 360*k/6) translate([6*cos(a), 6*sin(a), 62 - eps]) cylinder(r=1.3, h=9, $fn=8);

// fiche Type 2 : face de la tête en z = 0, corps vers +z, sortie de câble en z = 210
// axe de la sortie de câble : y = BM_FICHE_DY (la poignée est décalée sous la tête)
BM_FICHE_DY = -4;
// male = true : fiche côté borne (broches dans une jupe) ; false : connecteur côté véhicule (alvéoles)
module bm_fiche_t2(male=false) {
    difference() {
        linear_extrude(height=40) offset(r=male ? 4.5 : 1.5) bm_t2_2d(26);
        if (male) translate([0, 0, -1]) linear_extrude(height=27) bm_t2_2d(26.5);
        else for (p=BM_T2_PINS) translate([p[0], p[1], -1]) cylinder(r=p[2] + 0.9, h=24, $fn=16);
    }
    if (male) for (p=BM_T2_PINS) translate([p[0], p[1], 4]) cylinder(r=p[2]*0.85, h=22.5, $fn=14);
    hull() { translate([0, 0, 38]) linear_extrude(height=4) offset(r=5) bm_t2_2d(26); translate([0, -4, 112]) cylinder(r=19, h=6, $fn=40); }
    translate([0, -4, 117]) cylinder(r1=19, r2=15, h=55, $fn=40);                        // poignée
    for (k=[0:3]) translate([0, -4, 125 + 11*k]) rotate_extrude($fn=40) translate([17.6 - k*0.8, 0]) circle(2.2, $fn=10);  // stries
    translate([0, -4, 171]) cylinder(r1=12, r2=9, h=40, $fn=28);                         // manchon anti-coude
    translate([0, 24, 70]) rotate([8, 0, 0]) rbox([14, 10, 40], 3);                        // gâchette / verrou
}
module bm_cable_attache_fiche() translate([BM_XB, -60, 120 - 210]) bm_fiche_t2(false);

// ============================================================ 4. CARTE DE CONTRÔLE ET DE COMMUNICATION, LECTEUR RFID
BM_CARTE_Y = -30;
module bm_carte() {
    translate([0, BM_CARTE_Y, 340]) cube([200, 1.6, 90], center=true);
}
module bm_carte_composants() translate([0, BM_CARTE_Y - 0.8, 0]) {
    translate([-20, -4, 350]) cube([22, 8, 22], center=true);                       // microcontrôleur
    translate([40, -5, 355]) cube([34, 10, 26], center=true);                         // module radio (Wi-Fi, Bluetooth) blindé
    translate([75, -2, 370]) cube([20, 4, 16], center=true);                          // logement nano-SIM
    translate([-60, -6, 362]) cube([24, 12, 18], center=true);                        // module 4G
    for (x=[-80, -58]) translate([x, -9, 309]) cube([16, 18, 14], center=true);       // 2 prises RJ45 (dont une en guirlande)
    translate([10, -5, 312]) cube([46, 10, 10], center=true);                         // connecteur vers la puissance
    translate([75, -4.9, 318]) cylinder(r=5, h=12, center=true, $fn=16);
    translate([-20, -3, 318]) cube([16, 6, 10], center=true);                         // pilote CP / PP
}
module bm_carte_entretoises() for (x=[-92, 92], z=[300, 380]) translate([x, -3, z]) rotate([90, 0, 0]) cylinder(r=3.5, h=-BM_CARTE_Y - 3 - 0.8 + eps, $fn=6);
// lecteur plaqué derrière la fenêtre, contre la face interne du capot ; antenne sur sa face arrière
module bm_rfid() {
    translate([0, -BM_DF - BM_DC + BM_T + 0.8, 330]) cube([112, 1.6, 60], center=true);
    bm_xz(-BM_DF - BM_DC + BM_T + 2.1, 0.6) translate([0, 330]) difference() { rrect(80, 36, 4); rrect(72, 28, 2); }
}

// ============================================================ MODULES SUR RAIL DIN (largeur 18 mm par module)
// profil standard vu de côté (y, z autour de l'axe du rail) : corps de 90 mm, nez de 45 mm
module bm_din_profil() offset(r=1.5) offset(delta=-1.5) polygon([
    [BM_DIN_Y0, -45], [BM_DIN_Y0, 45], [-50, 45], [-53, 38], [-56, 22.5], [-78, 22.5], [-78, -22.5], [-56, -22.5], [-53, -38], [-50, -45]]);
module bm_din(n, x, z=BM_RAIL_Z) difference() {
    translate([0, 0, z]) bm_yz(x, 18*n - 0.6) bm_din_profil();
    for (i=[0:n-1], s=[-1, 1]) translate([x - 9*(n-1) + 18*i, -34, z + s*45 - s*4]) cylinder(r=3, h=10, center=true, $fn=12);  // vis des bornes
    for (i=[1:n-1]) translate([x - 9*n + 18*i, -67, z]) cube([0.8, 24, 46], center=true);                                   // séparation des pôles
}
// manette, bouton test, fenêtre d'affichage
module bm_din_manette(x, z=BM_RAIL_Z, w=10) translate([x, -78 + eps, z + 4]) rotate([90, 0, 0]) linear_extrude(height=8) rrect(w, 12, 2);
module bm_din_bouton(x, z=BM_RAIL_Z) translate([x, -78 + eps, z - 12]) rotate([90, 0, 0]) cylinder(r=3, h=3, $fn=16);
module bm_din_fenetre(x, z=BM_RAIL_Z, w=26, h=16) translate([x, -78 + 0.6, z + 6]) rotate([90, 0, 0]) linear_extrude(height=1) square([w, h], center=true);

// ============================================================ 5. PROTECTION DIFFÉRENTIELLE ET DÉTECTION 6 mA DC
BM_X_DIFF = -72; BM_X_CONT = -32; BM_X_CPT = 8; BM_X_DET = 48;
module bm_diff() bm_din(2, BM_X_DIFF);
module bm_diff_manette() { bm_din_manette(BM_X_DIFF, w=26); bm_din_bouton(BM_X_DIFF + 10); }
module bm_detection() bm_din(2, BM_X_DET);
module bm_detection_tore() translate([BM_X_DET, -40, BM_RAIL_Z + 45 - eps]) difference() {
    rcyl(17, 13, 3, 40); translate([0, 0, -1]) cylinder(r=9, h=15, $fn=32);
}
module bm_detection_voyant() translate([BM_X_DET, -78 + eps, BM_RAIL_Z + 8]) rotate([90, 0, 0]) cylinder(r=2.5, h=2, $fn=12);
// variante B : différentiel 30 mA au tableau (4 modules), représenté à droite de la borne sur un tronçon de rail
BM_TAB_Z = -150;
module bm_tab_rail() translate([BM_XP, 0, BM_TAB_Z]) bm_rail(140);
module bm_tab_diff() translate([0, 3, 0]) bm_din(4, BM_XP, BM_TAB_Z);
module bm_tab_diff_manette() translate([0, 3, 0]) { bm_din_manette(BM_XP + 8, BM_TAB_Z, 30); bm_din_bouton(BM_XP - 24, BM_TAB_Z); }

// ============================================================ 6. CONTACTEUR (relais d'isolation AC)  — 7. COMPTEUR D'ÉNERGIE
module bm_contacteur() bm_din(2, BM_X_CONT);
module bm_contacteur_voyant() { bm_din_fenetre(BM_X_CONT, w=10, h=6); translate([BM_X_CONT - 9, -78 + eps, BM_RAIL_Z - 10]) rotate([90, 0, 0]) linear_extrude(height=2) square([6, 10], center=true); }
module bm_compteur() bm_din(2, BM_X_CPT);
module bm_compteur_ecran() bm_din_fenetre(BM_X_CPT, w=28, h=14);

// rail DIN symétrique 35 × 7,5 mm, longueur L selon X, appuyé en y = 0, vers -Y
module bm_rail(L) bm_yz(0, L) polygon([[0, -12.5], [0, 12.5], [-6.5, 12.5], [-6.5, 17.5], [-7.5, 17.5], [-7.5, 11.5], [-1, 11.5],
    [-1, -11.5], [-7.5, -11.5], [-7.5, -17.5], [-6.5, -17.5], [-6.5, -12.5]]);

// ============================================================ 8. BORNIERS : ARRIVÉE (L1 L2 L3 N PE) ET COMMUNICATION / CONTACTS SECS
BM_BORN_Z = 85;
BM_BORN_YE = -21;                         // plan des entrées de conducteur
BM_BORN_X = [50, 60.5, 71, 81.5, 92];      // L1, L2, L3, N, PE
module bm_born_profil() offset(r=1) offset(delta=-1) polygon([[BM_DIN_Y0, -25], [BM_DIN_Y0, 25], [-30, 25], [-34, 18], [-48, 18], [-52, 8], [-52, -8], [-48, -18], [-34, -18], [-30, -25]]);
module bm_bornier(i) translate([0, 0, BM_BORN_Z]) difference() {
    bm_yz(BM_BORN_X[i], 10) bm_born_profil();
    translate([BM_BORN_X[i], -41, 17]) cylinder(r=2.6, h=4, $fn=12);                       // vis du dessus
    translate([BM_BORN_X[i], -41, -21]) cylinder(r=2.6, h=4, $fn=12);                      // vis du dessous
    translate([BM_BORN_X[i], BM_BORN_YE, -26]) cylinder(r=2.9, h=8, $fn=16);                      // entrée du conducteur
}
module bm_bornier_rail() translate([71, BM_RAIL_Y, BM_BORN_Z]) bm_rail(62);
// bornier débrochable RS485 + contacts secs sur petite carte
module bm_bornier_com() {
    translate([-80, -12, 82]) cube([52, 1.6, 34], center=true);
    for (x=[-102, -58], z=[70, 94]) translate([x, -3, z]) rotate([90, 0, 0]) cylinder(r=3, h=8.2, $fn=6);
}
module bm_bornier_com_fiche() translate([-80, -22, 88]) difference() {
    cube([44, 18, 14], center=true);
    for (k=[0:5]) translate([-17.5 + 7*k, -6, 4]) cylinder(r=2, h=6, $fn=10);
}

// ============================================================ 9. ENTRÉES DE CÂBLE : MEMBRANES (A), PRESSE-ÉTOUPE (B), BRIDE ANTI-TRACTION
// rp : rayon du perçage (au diamètre du câble)
module bm_membranes(rp=3) for (x=BM_ENT_M) translate([x, BM_ENT_Y, 0]) difference() {
    union() {
        translate([0, 0, -2]) cylinder(r=14, h=2 + eps, $fn=32);
        translate([0, 0, BM_T - eps]) cylinder(r=13, h=2, $fn=32);
        cylinder(r=10.2, h=BM_T, $fn=32);
        translate([0, 0, -6]) cylinder(r1=rp + 1.2, r2=9, h=4 + eps, $fn=24);   // cône à percer
    }
    translate([0, 0, -10]) cylinder(r=rp, h=20, $fn=20);
}
module bm_presse_etoupe() translate([BM_ENT_AC, BM_ENT_Y, 0]) difference() {
    union() {
        translate([0, 0, -8]) cylinder(r=21, h=8, $fn=6);                                  // corps (6 pans)
        translate([0, 0, -26]) cylinder(r=17, h=18, $fn=40);                               // écrou-chapeau
        translate([0, 0, -30]) cylinder(r1=13, r2=17, h=4 + eps, $fn=40);
        translate([0, 0, -eps]) cylinder(r=15.6, h=BM_T + 2*eps, $fn=40);                  // filetage dans la paroi
        translate([0, 0, BM_T]) cylinder(r=20, h=5, $fn=6);                                // contre-écrou intérieur
    }
    translate([0, 0, -40]) cylinder(r=10.4, h=60, $fn=32);
}
// étrier en U devant le câble, serré par 2 vis sur l'appui moulé du fond (le câble est vertical)
module bm_bride() translate([BM_ENT_AC, BM_ENT_Y, 0]) {
    difference() {
        translate([-26, -14, 24]) cube([52, 24, 10]);
        translate([0, 0, 20]) cylinder(r=10.4, h=20, $fn=32);
        translate([-12, 0, 20]) cube([24, 12, 20]);
        for (s=[-1, 1]) translate([s*20, 0, 29]) rotate([90, 0, 0]) cylinder(r=2.6, h=40, center=true, $fn=12);
    }
    for (s=[-1, 1]) translate([s*20, -14, 29]) rotate([90, 0, 0]) bm_vis(4.5, 33);
}

// ============================================================ 10. ENVELOPPE (FOND) : bossages, entretoises, rails DIN
module bm_fond() {
    difference() {
        union() {
            difference() { bm_xz(0, BM_DF) bm_contour(); bm_xz(-BM_T, BM_DF) bm_contour(BM_T, BM_R - BM_T); }
            for (p=BM_VIS_BAS) translate([p[0], 0, p[1]]) rotate([90, 0, 0]) cylinder(r=7, h=62, $fn=24);          // colonnes des vis inférieures
            for (p=BM_VIS_CACHE) translate([p[0], 0, p[1]]) rotate([90, 0, 0]) cylinder(r=5, h=92, $fn=20);        // colonnes du cache
            for (x=[-1, 1]) bm_xz(-BM_DF + 4, 4) translate([x*(BM_W/2 - 6), BM_H/2]) square([6, BM_H - 80], center=true);  // feuillure du capot
            for (p=BM_SOC_VIS) translate([BM_SOC[0] + p[0], 0, BM_SOC[1] + p[1]]) rotate([90, 0, 0]) cylinder(r=5, h=-BM_SOC_BRIDE_Y, $fn=20);   // colonnes du socle
            for (x=[-90, 90]) bm_yz(x, 14) polygon([[-75, 2.9], [-99.9, 2.9], [-108, 9.3], [-122, 9.3], [-124.5, 10.6], [-124.5, 26], [-104, 26], [-75, 7]]);   // pattes des vis du capot
            translate([BM_ENT_AC - 30, BM_ENT_Y + 10, 22]) cube([60, -BM_ENT_Y - 10 - BM_T + eps, 14]);           // appui de la bride anti-traction
        }
        for (p=BM_VIS_BAS) translate([p[0], 1, p[1]]) rotate([90, 0, 0]) cylinder(r=3.3, h=70, $fn=16);
        for (p=BM_VIS_CACHE) translate([p[0], -60, p[1]]) rotate([90, 0, 0]) cylinder(r=2, h=40, $fn=12);
        for (p=BM_SOC_VIS) translate([BM_SOC[0] + p[0], BM_SOC_BRIDE_Y + 14, BM_SOC[1] + p[1]]) rotate([90, 0, 0]) cylinder(r=2.1, h=20, $fn=14);
        for (x=[-90, 90]) translate([x, -BM_DF - 17, 5]) cylinder(r=2.6, h=30, $fn=16);
        for (p=BM_VIS_HAUT) translate([p[0], 1, p[1]]) rotate([90, 0, 0]) linear_extrude(height=BM_T + 2) {   // trous de serrure (accrochage)
            translate([0, -16]) circle(7, $fn=24); translate([-3.3, -16]) square([6.6, 16]); circle(3.3, $fn=16); }
        for (x=BM_ENT_M) translate([x, BM_ENT_Y, -1]) cylinder(r=10.2, h=BM_T + 4, $fn=32);
        for (s=[-1, 1]) translate([BM_ENT_AC + s*20, BM_ENT_Y + 20, 29]) rotate([90, 0, 0]) cylinder(r=2.4, h=20, center=true, $fn=16);
        translate([BM_ENT_AC, BM_ENT_Y, -1]) cylinder(r=15.6, h=BM_T + 2, $fn=40);
    }
}
module bm_fond_rails() { translate([0, BM_RAIL_Y, BM_RAIL_Z]) bm_rail(200); bm_bornier_rail(); bm_carte_entretoises(); }

// ============================================================ 11. FIXATION MURALE : directe (A) ou platine (B)
module bm_vis_mur() {
    for (p=BM_VIS_HAUT) translate([p[0], -BM_T, p[1]]) rotate([90, 0, 0]) bm_vis(6, 60);
    for (p=BM_VIS_BAS) translate([p[0], -62, p[1]]) rotate([90, 0, 0]) bm_vis(6, 120);
}
module bm_chevilles() for (p=concat(BM_VIS_HAUT, BM_VIS_BAS)) translate([p[0], 0, p[1]]) rotate([-90, 0, 0]) difference() {
    union() { cylinder(r=5, h=60, $fn=20); cylinder(r=6.5, h=1.5, $fn=20); for (k=[1:5]) translate([0, 0, 8*k]) cylinder(r1=5.6, r2=5, h=4, $fn=20); }
    translate([0, 0, -1]) cylinder(r=3.1, h=62, $fn=16);
}
// platine murale (variante B), tôle acier pliée, représentée à droite
module bm_platine() translate([BM_XP, 0, 60]) {
    difference() {
        bm_xz(0, 2.5) translate([0, 140]) rrect(200, 280, 14);
        for (x=[-70, 70], z=[30, 250]) bm_xz(1, 5) translate([x, z]) union() { circle(4, $fn=16); translate([0, -5]) square([8, 10], center=true); }  // lumières de fixation
        bm_xz(1, 5) translate([0, 140]) rrect(110, 150, 12);                                                        // découpe centrale (passage du câble)
    }
    for (x=[-70, 70]) translate([x, -2.5, 270]) difference() {                                                       // crochets d'accrochage
        hull() { cube([30, eps, 14], center=true); translate([0, -12, 4]) cube([30, eps, 10], center=true); }
    }
    for (x=[-1, 1]) translate([x*100, 0, 140]) bm_yz(0, 2.5) polygon([[0, -120], [-14, -112], [-14, 112], [0, 120]]);  // bords tombés
}

// ============================================================ CONTEXTE : CÂBLE D'ALIMENTATION ET MUR
BM_ALIM_TOP = 32;
module bm_alim_gaine() translate([BM_ENT_AC, BM_ENT_Y, 0]) translate([0, 0, -260]) cylinder(r=10, h=260 + BM_ALIM_TOP, $fn=32);
function bm_cond_path(i) = let(a = [162, 234, 90, 306, 18][i], x0 = BM_ENT_AC + 5.5*cos(a), y0 = BM_ENT_Y + 5.5*sin(a))
    bm_bez([x0, y0, BM_ALIM_TOP - 2], [x0, y0, 48], [BM_BORN_X[i], BM_BORN_YE, 46], [BM_BORN_X[i], BM_BORN_YE, BM_BORN_Z - 20], 8);
module bm_alim_conducteur(i) bm_poly([bm_mesh(bm_cond_path(i), 2.6, 10)]);
module bm_mur() difference() {
    translate([0, 40, 145]) cube([940, 80, 770], center=true);
    for (p=concat(BM_VIS_HAUT, BM_VIS_BAS)) translate([p[0], -1, p[1]]) rotate([-90, 0, 0]) { cylinder(r=5.7, h=64, $fn=20); cylinder(r=6.7, h=2.6, $fn=20); }   // perçages des chevilles
}

// ============================================================ BORNE EN BLOC (contexte des autres thèmes)
// borne montée, capot fermé, socle Type 2 : origine et repère identiques à ceux de ce thème
module bm_borne_bloc() { bm_fond(); bm_capot(); bm_socle(); }
module bm_borne_bloc_details() { bm_capot_fenetre(); bm_capot_voyant(); }
