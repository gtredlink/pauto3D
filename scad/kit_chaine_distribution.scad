// Thème KIT DE CHAÎNE DE DISTRIBUTION — chaîne simple à rouleaux, double arbre à cames en tête, déphaseur sur l'admission,
// tendeur hydraulique à cliquet vissé sur le bloc, chaîne de pompe à huile.
// Repère : axe du vilebrequin = X (distribution vers -X, volant vers +X), cylindres vers +Z, admission +Y, échappement -Y.
// Origine : centre du vilebrequin (palier n°3). Mêmes cotes que embiellage.scad et culasse.scad : plan de culasse à z = 210,3,
// arbres à cames à y = ±56,7 et z = 335,4 (KT_CAM). Plan de la chaîne : x = -200 ; chaîne de pompe : x = -191.
// Face avant à x = -187 : un moteur à chaîne a un puits de chaîne, la culasse y est plus courte que celle du moteur à courroie.
// Disposition relevée sur un bulletin d'atelier constructeur (4 cylindres, chaîne de distribution et chaîne de pompe) :
// moteur vu de l'avant tournant dans le sens horaire, le brin tendu est côté échappement (guide fixe à deux vis) ; le brin mou
// porte le patin articulé en haut, poussé en bas par le tendeur ; un maillon coloré en bas du pignon de vilebrequin et un sur
// chaque pignon d'arbre à cames, face aux repères.
// Modules repris par lubrification.scad (mêmes noms, mêmes repères) : kcd_chaine_pompe_couche, kcd_lame_pompe,
// kcd_pignon_pompe, kcd_pignon_vilebrequin.
include <kit_distribution.scad>

// ============================================================ COTES
KCD_P    = 8;                 // pas de chaîne
KCD_XC   = -200;              // plan médian de la chaîne de distribution
KCD_XO   = -191;              // plan médian de la chaîne de pompe à huile
KCD_ZV   = 20;                // dents du pignon de vilebrequin
KCD_ZC   = 2*KCD_ZV;          // dents des pignons d'arbres à cames : rapport exact 2:1
KCD_ZP   = 24;                // dents du pignon de pompe à huile
KCD_ZVP  = 20;                // dents du pignon d'entraînement de pompe sur le vilebrequin
KCD_N    = 132;               // maillons de la chaîne de distribution (nombre pair)
function kcd_rp(z) = KCD_P/(2*sin(180/z));    // rayon primitif
KCD_RV   = kcd_rp(KCD_ZV);    // 25,6
KCD_RC   = kcd_rp(KCD_ZC);    // 51,0
KCD_RP   = kcd_rp(KCD_ZP);    // 30,6
KCD_HP   = 3.6;               // demi-hauteur des plaques de chaîne
KCD_CAM  = KT_CAM;            // [56,7 ; 335,4]
KCD_POMPE = [-12, -112];      // axe du pignon de pompe à huile
KCD_CF   = -234;              // face avant du carter de chaîne
KCD_CR   = -188.5;            // plan de bride du carter (sur le joint)
KCD_VIS_LAME = [41.99, -15.31];   // pivot de la lame de pompe : repris en dur par lubrification.scad

// ============================================================ TRACÉ DE LA CHAÎNE DE DISTRIBUTION
KCD_BASE = [[0, 0, KCD_RV, 1], [KCD_CAM[0], KCD_CAM[1], KCD_RC, 1], [-KCD_CAM[0], KCD_CAM[1], KCD_RC, 1]];
// patin posé sur le brin i -> j du tracé de base : cercle de rayon R (ligne primitive), enfoncé de d
function kcd_patin(B, i, j, R, d, f) = let(th = crr_theta(B[i], B[j]), n = [sin(th), -cos(th)],
    T1 = [B[i][0], B[i][1]] + crr_rho(B[i])*n, T2 = [B[j][0], B[j][1]] + crr_rho(B[j])*n,
    M = T1 + f*(T2 - T1), C = M + (R - d)*n) [C[0], C[1], R, -1];
KCD_RT = 400;  KCD_RG = 470;                                 // rayons des patins (tendeur, guide)
KCD_DGU = 25;                                                // flèche du guide fixe
function kcd_trace(d) = [KCD_BASE[0], kcd_patin(KCD_BASE, 0, 1, KCD_RT, d, 0.5), KCD_BASE[1], KCD_BASE[2], kcd_patin(KCD_BASE, 2, 0, KCD_RG, KCD_DGU, 0.5)];
KCD_Z = [KCD_ZV, 0, KCD_ZC, KCD_ZC, 0];
// longueurs développées : sur un pignon, un pas par dent (corde), ailleurs la longueur vraie
function kcd_eff(P) = let(G = kt_segs(P)) [for (i=[0:len(P)-1]) each [KCD_Z[i] > 0 ? abs(crr_arc(P, i)[1])/360*KCD_Z[i]*KCD_P : G[2*i][0], G[2*i+1][0]]];
// flèche du patin tendeur qui donne exactement KCD_N maillons (dichotomie)
function kcd_fleche_ok(d) = let(s = kt_som(kcd_eff(kcd_trace(d)), 10)) s == s && s < KCD_N*KCD_P;
function kcd_dicho(a, b, n) = n == 0 ? (a+b)/2 : let(m = (a+b)/2) kcd_fleche_ok(m) ? kcd_dicho(m, b, n-1) : kcd_dicho(a, m, n-1);
KCD_DTE = kcd_dicho(5, 45, 26);
KCD_CH = kcd_trace(KCD_DTE);
KCD_PT = KCD_CH[1];  KCD_PG = KCD_CH[4];
KCD_G = kt_segs(KCD_CH);  KCD_E = kcd_eff(KCD_CH);  KCD_EC = [for (i=[0:10]) kt_som(KCD_E, i)];
assert(abs(KCD_EC[10] - KCD_N*KCD_P) < 0.01, "la chaîne ne ferme pas sur un nombre entier de maillons");
// calage : le maillon extérieur 1-2 est centré en bas du pignon de vilebrequin (270°)
KCD_S0 = crr_mod(270 - KCD_G[0][3])/360*KCD_ZV*KCD_P - 1.5*KCD_P;
function kcd_en(s) = let(T = KCD_EC[10], u = s - T*floor(s/T), i = [for (j=[0:9]) if (KCD_EC[j] <= u && u < KCD_EC[j+1]) j][0])
    kt_q(KCD_G[i], (u - KCD_EC[i])*KCD_G[i][0]/KCD_E[i], 0);
KCD_Q = [for (k=[0:KCD_N-1]) kcd_en(KCD_S0 + k*KCD_P)];
// angle d'un creux du pignon i ; maillon extérieur (impair) le plus proche de l'angle a sur ce pignon ; angle de son milieu
function kcd_creux(i) = KCD_G[2*i][3] + (KCD_S0 + KCD_P*ceil((KCD_EC[2*i]-KCD_S0)/KCD_P) - KCD_EC[2*i])/KCD_P*360/KCD_Z[i];
function kcd_maillon(i, a) = let(k = ((a - KCD_G[2*i][3])*KCD_Z[i]/360*KCD_P + KCD_EC[2*i] - KCD_S0)/KCD_P - 0.5) 2*round((k-1)/2) + 1;
function kcd_milieu(i, k) = KCD_G[2*i][3] + (KCD_S0 + (k+0.5)*KCD_P - KCD_EC[2*i])/KCD_P*360/KCD_Z[i];
KCD_KA = kcd_maillon(2, 75);  KCD_KE = kcd_maillon(3, 105);
KCD_AA = kcd_milieu(2, KCD_KA);  KCD_AE = kcd_milieu(3, KCD_KE);     // angles des repères

// ---------- chaîne de pompe à huile : pignon de vilebrequin -> pignon de pompe, tendeur à lame sur le brin gauche
KCD_OBASE = [[0, 0, kcd_rp(KCD_ZVP), 1], [KCD_POMPE[0], KCD_POMPE[1], KCD_RP, 1]];
KCD_PL = kcd_patin([KCD_OBASE[1], KCD_OBASE[0]], 0, 1, 140, 3, 0.5);   // lame (brin pompe -> vilebrequin)
KCD_OCH = [KCD_OBASE[0], KCD_OBASE[1], KCD_PL];
function kcd_long(P) = let(L = crr_path(P, 2)) crr_cum(crr_seglen(L))[len(L)];
function kcd_N(P) = 2*round(kcd_long(P)/(2*KCD_P));
function kcd_axes(P) = let(L = crr_path(P, 2), C = crr_cum(crr_seglen(L)), T = C[len(L)], N = kcd_N(P))
    [for (k=[0:N-1]) crr_at(L, C, k*T/N)[0]];
function kcd_phase(P, i) = let(L = crr_path(P, 2), C = crr_cum(crr_seglen(L)), T = C[len(L)], N = kcd_N(P), pp = T/N,
    A = crr_arc(P, i), si = crr_start(P, i, 2), k = ceil(si/pp), sk = k*pp) A[0] + sign(A[1])*(sk - si)/P[i][2]*180/PI;

// ============================================================ OUTILS
module kcd_ex(x0, x1, c=0.5) { kd_ext(x0+c, x1-c) children(); kd_ext(x0, x1) offset(delta=-c) children(); }      // extrusion à arêtes cassées
module kcd_doux(r1, r2) offset(r=-r1) offset(delta=r1) offset(r=r2) offset(delta=-r2) children();                 // congés rentrants r1, sortants r2
function kcd_tour(c, r, a) = c + r*[cos(a), sin(a)];
// denture pour chaîne à rouleaux : demi-dent [retrait depuis le rayon primitif, écart latéral], du fond du creux au sommet
KCD_DENT = [[-2.6,0],[-2.45,0.88],[-1.98,1.68],[-1.24,2.29],[-0.2,2.62],[0.7,2.8],[1.5,3.08],[2.1,3.42],[2.45,3.75]];
module kcd_jante(c, a0, z, prof, fin=true) { rp = kcd_rp(z);
    B = fin ? KCD_DENT : [for (i=[0,2,4,6,8]) KCD_DENT[i]];  n = len(B);                                     // denture allégée pour les pignons repris par lubrification
    D = concat(B, [for (i=[n-1:-1:1]) [B[i][0], -B[i][1]]]);
    T = [for (k=[0:z-1], i=[0:len(D)-1]) let(d=D[i], r=norm([rp+d[0], d[1]])) [a0 + (k + (i >= n ? 1 : 0))*360/z + atan(d[1]/(rp+d[0])), r]];
    kt_anneaux([for (q=prof) [for (t=T) let(r=min(t[1], q[0])) [q[1], c[0]+r*cos(t[0]), c[1]+r*sin(t[0])]]], true); }
function kcd_profjante(ri, z, xc) = let(ra = kcd_rp(z)+2.7) [[ri,xc+1.3],[ra-1.7,xc+1.3],[ra,xc+0.7],[ra,xc-0.7],[ra-1.7,xc-1.3],[ri,xc-1.3]];

// vis à embase allégée : tête vers -X, portée en x ; r tige, l longueur, a cote sur plats, h hauteur de tête, e rayon d'embase
module kcd_vis(c, x, r, l, a, h, e) translate([x, c[0], c[1]]) rotate([0,90,0]) {
    rotate_extrude($fn=20) polygon(concat([[0,-1.6],[a*0.52,-1.6],[e,-0.9],[e,-0.2],[e-0.3,0],[r-0.15,0],[r-0.15,l*0.4]], [for (z=[l*0.4:1.6:l-2.4]) each [[r,z+0.5],[r-0.55,z+1.3]]], [[r-0.8,l],[0,l]]));
    translate([0,0,-h]) intersection() { rotate(15) hex(a, h-1); rotate_extrude($fn=24) polygon([[0,0.6],[a*0.32,0.6],[a*0.38,0],[a*0.47,0],[a*0.6,a*0.08],[a*0.6,h],[0,h]]); }
}
// peau refermée sur elle-même (tore) le long d'un contour : cordon de joint
module kcd_cordon(P, prof, pas=5) { G = kt_segs(P);
    L = [for (g=G) if (g[1] != 0) each let(n = ceil(g[0]/abs(g[1])*180/PI/pas)) [for (k=[0:n]) [g, g[0]*k/n]]];
    kt_anneaux([for (q=prof) [for (l=L) let(p=kt_q(l[0], l[1], q[0])) [q[1], p[0], p[1]]]], true); }

// ============================================================ 1. CARTER DE CHAÎNE (aluminium coulé, paroi 3,5)
KCD_ENV = [[KCD_POMPE[0], KCD_POMPE[1], 47, 1], [93, 58, 29, 1], [615, 200, 500, -1], [KCD_CAM[0], KCD_CAM[1], 73.5, 1], [-KCD_CAM[0], KCD_CAM[1], 73.5, 1], [-604, 130, 500, -1]];
KCD_CG = kt_segs(KCD_ENV);  KCD_CC = kt_cum(KCD_CG);
function kcd_bord(s, d) = kt_at(KCD_CG, KCD_CC, s, d);
KCD_NV = 15;                                                                      // vis de carter
KCD_VC = [for (k=[0:KCD_NV-1]) (k + 0.35)*KCD_CC[len(KCD_CG)]/KCD_NV];
module kcd_contour2d(d=0) polygon([for (s=[0:3:KCD_CC[len(KCD_CG)]-1]) kcd_bord(s, d)]);
module kcd_bride2d(d=0) kcd_doux(7, 0.5) { kcd_contour2d(3.5+d); for (s=KCD_VC) translate(kcd_bord(s, 7.5)) circle(7.5+d, $fn=32); }
module kcd_vis_trous(r) for (s=KCD_VC) translate(kcd_bord(s, 7.5)) circle(r, $fn=20);
function kcd_ap(r, d, x) = concat([[d, KCD_CR-2], [d, x+r]], [for (k=[1:5]) [d - r + r*cos(k*18), x + r - r*sin(k*18)]]);   // paroi puis congé de face
KCD_EA = kcd_tour([0,0], 0, 0) + KCD_CAM;                                         // axe de l'électro-aimant de déphaseur
module kcd_nervures2d() difference() {
    intersection() { kcd_contour2d(-9); union() {
        for (a=[10:20:350]) rotate(a) translate([38, -1.4]) square([a > 60 && a < 120 ? 96 : 210, 2.8]);     // rayons depuis le porte-joint
        translate([0,176]) for (a=[10:40:350]) rotate(a) translate([20, -1.4]) square([150, 2.8]);           // et depuis le support moteur
        for (s=[-1,1]) translate([s*KCD_CAM[0], KCD_CAM[1]]) { difference() { circle(47, $fn=96); circle(44.4, $fn=96); } for (a=[0:30:330]) rotate(a) translate([45,-1.2]) square([30,2.4]); }
        difference() { circle(74, $fn=96); circle(71.4, $fn=96); }
        difference() { kcd_contour2d(-13); kcd_contour2d(-15.6); }
    } }
    circle(40, $fn=72);
    for (s=[-1,1]) translate([s*KCD_CAM[0], KCD_CAM[1]]) circle(44.4, $fn=96);
    translate([0, 176]) kcd_support2d(-1);
}
KCD_SUP = [[-34, -22], [34, -22], [0, 36]];                                       // trois bossages du support moteur
module kcd_support2d(d) offset(delta=d) kcd_doux(14, 2) { for (q=KCD_SUP) translate(q) circle(12, $fn=40); circle(17, $fn=40); }
module kcd_carter() difference() {
    union() {
        kt_peau(KCD_ENV, kcd_ap(9, 0, KCD_CF), 5);
        kcd_ex(KCD_CR-8, KCD_CR, 0.8) kcd_bride2d();
        for (s=KCD_VC) hull() { kt_cyl(kcd_bord(s, 7.5), KCD_CR-7, KCD_CR-10, 7, 32); kt_cyl(kcd_bord(s, 1), KCD_CR-7, KCD_CR-26, 3.5, 20); }   // renforts de vis
        kt_ext(KCD_CF+0.4, KCD_CF-3) kcd_nervures2d();
        kt_ext(KCD_CF+0.4, KCD_CF-4.4) offset(delta=-0.6) kcd_nervures2d();
        kt_ext(KCD_CF+0.4, KCD_CF-6) kcd_support2d(0);
        for (q=KCD_SUP) kt_rev(q + [0,176], 40) polygon([[0,KCD_CF],[11.6,KCD_CF],[10.4,KCD_CF-13],[9.6,KCD_CF-14],[0,KCD_CF-14]]);
        kt_rev([0,0], 90) polygon([[0,KCD_CF+1],[41,KCD_CF+1],[38,KCD_CF-3],[36,KCD_CF-7],[35,KCD_CF-8],[0,KCD_CF-8]]);                  // porte-joint
        kt_rev(KCD_EA, 96) polygon([[0,KCD_CF+1],[45,KCD_CF+1],[42.5,KCD_CF-2],[40.5,KCD_CF-7],[37,KCD_CF-10],[0,KCD_CF-10]]);             // bossage du déphaseur
        kt_rev([-KCD_CAM[0],KCD_CAM[1]], 96) polygon([[0,KCD_CF+1],[45,KCD_CF+1],[41,KCD_CF-3],[38,KCD_CF-4],[0,KCD_CF-4]]);
        for (a=[90,210,330]) kt_cyl(kcd_tour(KCD_EA, 27, a), KCD_CF, KCD_CF-13, 6.5, 32);
    }
    kt_peau(KCD_ENV, concat([[-3.5, KCD_CR+3], [-3.5, KCD_CF+3.5+6]], [for (k=[1:5]) [-9.5+6*cos(k*18), KCD_CF+9.5-6*sin(k*18)]]), 5);      // intérieur
    kt_rev(KCD_EA, 96) polygon([[0,KCD_CF+5],[39,KCD_CF+5],[37,KCD_CF-6.5],[0,KCD_CF-6.5]]);
    kt_cyl(KCD_EA, KCD_CF+5, KCD_CF-20, 17, 72);                                  // passage de l'électro-aimant
    for (a=[90,210,330]) kt_cyl(kcd_tour(KCD_EA, 27, a), KCD_CF-3, KCD_CF-20, 2.6, 20);
    for (q=KCD_SUP) kt_cyl(q + [0,176], KCD_CF, KCD_CF-20, 4.2, 24);
    kt_cyl([0,0], KCD_CF+0.5, KCD_CF-20, 30.05, 90);  kt_cyl([0,0], KCD_CF+10, KCD_CF-20, 26.5, 72);      // logement de la bague
    kt_ext(KCD_CR+1, KCD_CR-40) kcd_vis_trous(3.3);
    kt_ext(KCD_CR-10, KCD_CR-40) kcd_vis_trous(7.2);                              // lamages
}
module kcd_carter_vis() for (s=KCD_VC) kcd_vis(kcd_bord(s, 7.5), KCD_CR-10.02, 2.9, 26, 10, 6.5, 6.6);

// ============================================================ 2. BAGUE D'ÉTANCHÉITÉ DE VILEBREQUIN (38 x 60 x 8)
module kcd_spi_vilebrequin() kt_rev([0,0], 120) polygon([[24.5,KCD_CF],[29.6,KCD_CF],[30,KCD_CF-0.6],[30,KCD_CF-7.4],[29.4,KCD_CF-8],[21.2,KCD_CF-8],[19.2,KCD_CF-7.9],[19.1,KCD_CF-7.4],[21.6,KCD_CF-6.4],
    [20.8,KCD_CF-4.2],[19.02,KCD_CF-2.6],[20.4,KCD_CF-0.9],[22.2,KCD_CF-0.7],[22.2,KCD_CF-1.6],[21.8,KCD_CF-2.6],[22.4,KCD_CF-3.4],[23,KCD_CF-3.4],[23.6,KCD_CF-6],[24.5,KCD_CF-6]]);
module kcd_spi_ressort() kt_rev([0,0], 90) translate([22.45, KCD_CF-2.55]) circle(0.8, $fn=12);

// ============================================================ 3. JOINT DE CARTER (tôle fine, cordon caoutchouc)
module kcd_joint_carter() kd_ext(KCD_CR+0.4, KD_FACE-0.3) difference() { kcd_bride2d(-0.6); kcd_contour2d(-3); kcd_vis_trous(3.4); }
module kcd_joint_cordon() kcd_cordon(KCD_ENV, [[-1.6,KCD_CR+0.7],[-1.6,KCD_CR+0.02],[-0.8,KCD_CR-0],[0.4,KCD_CR+0.02],[0.4,KCD_CR+0.7],[0.4,KD_FACE-0.02],[-0.8,KD_FACE-0.01],[-1.6,KD_FACE-0.02]], 5);

// ============================================================ 4 ET 5. PATINS : semelle claire sur support nervuré
// point à la profondeur v derrière la chaîne, à l'angle a autour du centre du patin
function kcd_pp(P, a, v) = [P[0], P[1]] + (P[2] - KCD_HP - v)*[cos(a), sin(a)];
function kcd_am(i) = let(A = crr_arc(KCD_CH, i)) A[0] + A[1]/2;
KCD_MT = crr_mod(kcd_am(1));                                         // direction milieu du patin tendeur (vers 180° : le haut est à MT - h)
KCD_MG = crr_mod(kcd_am(4) + 180) - 180;                             // guide fixe (vers 0° : le haut est à MG + h)
KCD_HT = abs(crr_arc(KCD_CH, 1)[1])/2 + 1.2;                         // demi-angles couverts par les semelles
KCD_HG = abs(crr_arc(KCD_CH, 4)[1])/2 + 1.2;
module kcd_arc(P, a0, a1, v0, v1, n=40) polygon(concat([for (k=[0:n]) kcd_pp(P, a0+(a1-a0)*k/n, v0)], [for (k=[n:-1:0]) kcd_pp(P, a0+(a1-a0)*k/n, v1)]));
module kcd_semelle(P, a0, a1) let(da = 1.1/P[2]*180/PI) {
    kcd_ex(KCD_XC-6.5, KCD_XC+6.5, 0.4) kcd_arc(P, a0, a1, 0, 2.4);
    for (s=[-1,1]) kd_ext(KCD_XC + (s > 0 ? 4.2 : -5.8), KCD_XC + (s > 0 ? 5.8 : -4.2)) kcd_arc(P, a0+4*da, a1-4*da, -1.4, 0.6);    // rebords de guidage
    for (t=[[a0, 1], [a1, -1]]) kd_ext(KCD_XC-4, KCD_XC+4) kcd_arc(P, t[0], t[0]+t[1]*2.2*da, 1, 8, 4);                             // agrafes d'extrémité
    for (k=[1:4]) let(a = a0+(a1-a0)*k/5) for (s=[-1,1]) kd_ext(KCD_XC + (s > 0 ? 6 : -7.4), KCD_XC + (s > 0 ? 7.4 : -6)) kcd_arc(P, a-2.6*da, a+2.6*da, 0.6, 5.2, 4);  // agrafes latérales
}
// support : f(t) profondeur le long du patin (t de 0 à 1) ; bandes pleine largeur, âme mince, nervures croisées
function kcd_prof(t, v) = 9 + v*pow(sin(180*t), 0.8);
module kcd_support(P, a0, a1, v) { n = 40; na = 9;
    b = function(t) a0 + (a1-a0)*t;
    module forme(e=0) polygon(concat([for (k=[0:n]) kcd_pp(P, b(k/n), 2.42+e)], [for (k=[n:-1:0]) kcd_pp(P, b(k/n), kcd_prof(k/n, v)-e)]));
    kd_ext(KCD_XC-1.3, KCD_XC+1.3) { forme(); children(); }
    kcd_ex(KCD_XC-6.4, KCD_XC+6.4, 0.4) { difference() { forme(); forme(2); }
        intersection() { forme(1); for (k=[0:na-1]) let(p = kcd_pp(P, b(k/na), k%2==0 ? 3 : kcd_prof(k/na, v)-1), q = kcd_pp(P, b((k+1)/na), k%2==0 ? kcd_prof((k+1)/na, v)-1 : 3)) hull() { translate(p) circle(0.8, $fn=10); translate(q) circle(0.8, $fn=10); } } }
}
// ---------- patin tendeur : pivot en haut, appui du piston en bas
KCD_T0 = KCD_MT - KCD_HT;  KCD_T1 = KCD_MT + KCD_HT;
KCD_PIV = kcd_pp(KCD_PT, KCD_T0 + 0.6, 14);
KCD_TA = KCD_T0 + (KCD_T1-KCD_T0)*0.86;                              // angle de l'appui
KCD_TV = kcd_prof(0.86, 8) + 2;                                      // profondeur de l'appui
KCD_APP = kcd_pp(KCD_PT, KCD_TA, KCD_TV);
module kcd_patin_support() difference() {
    union() {
        kcd_support(KCD_PT, KCD_T0+0.25, KCD_T1-0.25, 8) hull() { translate(KCD_PIV) circle(9, $fn=40); translate(kcd_pp(KCD_PT, KCD_T0+3, 8)) circle(5, $fn=24); }
        kcd_ex(KCD_XC-7, KCD_XC+7, 0.6) translate(KCD_PIV) circle(8.6, $fn=48);
        kcd_ex(KCD_XC-6.4, KCD_XC+6.4, 0.5) kcd_arc(KCD_PT, KCD_TA-1.3, KCD_TA+1.3, KCD_TV-4, KCD_TV, 6);
    }
    kt_cyl(KCD_PIV, -180, -220, 5.05, 40);
}
module kcd_patin_semelle() kcd_semelle(KCD_PT, KCD_T0, KCD_T1);
// ---------- guide fixe : deux oreilles vissées
KCD_G0 = KCD_MG - KCD_HG;  KCD_G1 = KCD_MG + KCD_HG;
KCD_VG = [kcd_pp(KCD_PG, KCD_G0+4.2, 20), kcd_pp(KCD_PG, KCD_G1-3.2, 20)];
module kcd_guide_support() difference() {
    union() {
        kcd_support(KCD_PG, KCD_G0+0.25, KCD_G1-0.25, 3) for (k=[0,1]) hull() { translate(KCD_VG[k]) circle(8.4, $fn=40); for (d=[-2.6,2.6]) translate(kcd_pp(KCD_PG, (k == 0 ? KCD_G0+4.2 : KCD_G1-3.2)+d, 7)) circle(2, $fn=16); }
        for (q=KCD_VG) { kcd_ex(KCD_XC-6.4, KD_FACE-0.02, 0.6) translate(q) circle(8, $fn=48); }
        for (k=[0,1], d=[-1.7,1.7]) kd_ext(KCD_XC-5, KCD_XC+5) hull() { translate(KCD_VG[k]) circle(0.9, $fn=10); translate(kcd_pp(KCD_PG, (k == 0 ? KCD_G0+4.2 : KCD_G1-3.2)+d, 8)) circle(0.9, $fn=10); }
    }
    for (q=KCD_VG) kt_cyl(q, -180, -220, 4.1, 32);
}
module kcd_guide_semelle() kcd_semelle(KCD_PG, KCD_G0, KCD_G1);
// ---------- guide supérieur, entre les deux arbres
KCD_GSZ = KCD_CAM[1] + KCD_RC + KCD_HP;    // dessous de la semelle
KCD_VS = [[-46, KCD_GSZ+8.5], [46, KCD_GSZ+8.5]];
module kcd_sup_barre2d(y0, y1, l) polygon([[-l,y0+0.8],[-l+5,y0],[l-5,y0],[l,y0+0.8],[l,y1],[-l,y1]]);
module kcd_sup_semelle() {
    kcd_ex(KCD_XC-6.5, KCD_XC+6.5, 0.4) translate([0, KCD_GSZ]) kcd_sup_barre2d(0, 2.4, 36);
    for (s=[-1,1]) kd_ext(KCD_XC + (s > 0 ? 4.2 : -5.8), KCD_XC + (s > 0 ? 5.8 : -4.2)) translate([-30, KCD_GSZ-1.4]) square([60, 2.4]);
    for (s=[-1,1]) kd_ext(KCD_XC-4, KCD_XC+4) translate([s*36-1.2, KCD_GSZ+1]) square([2.4, 7]);
}
module kcd_sup_support() difference() {
    union() {
        kcd_ex(KCD_XC-6, KCD_XC+6, 0.4) translate([-34.7, KCD_GSZ+2.42]) square([69.4, 2.4]);
        for (x=[-30:10:30]) kd_ext(KCD_XC-6, KD_FACE-3) translate([x-0.8, KCD_GSZ+4.5]) square([1.6, 4.5]);
        kd_ext(KD_FACE-3.4, KD_FACE-0.02) kcd_doux(4, 1.5) { translate([-46, KCD_GSZ+2.42]) square([92, 7.5]); for (q=KCD_VS) translate(q) circle(6.6, $fn=40); }
        for (q=KCD_VS) kcd_ex(KD_FACE-6, KD_FACE-0.02, 0.5) translate(q) circle(6.4, $fn=40);
        kcd_ex(KCD_XC-6, KD_FACE-3, 0.4) translate([-31, KCD_GSZ+2.42]) square([62, 2.4]);
    }
    for (q=KCD_VS) kt_cyl(q, -180, -220, 3.3, 24);
}
// ---------- vis : axe épaulé du patin, vis du guide fixe, vis du guide supérieur
module kcd_patins_vis() {
    kcd_vis(KCD_PIV, KCD_XC-7.1, 3.9, 38, 12, 8, 9.4);
    kt_cyl(KCD_PIV, KCD_XC-7.1, KD_FACE-0.05, 5, 40);
    for (q=KCD_VG) kcd_vis(q, KCD_XC-6.45, 3.9, 36, 12, 8, 8.6);
    for (q=KCD_VS) kcd_vis(q, KD_FACE-6.05, 2.9, 20, 8, 6, 5.8);
}

// ---------- tendeur hydraulique : repère local z = axe du piston (de l'appui vers le corps), x = X moteur
KCD_TU = -[cos(KCD_TA), sin(KCD_TA)];
module kcd_loc() multmatrix([[1,0,0,KCD_XC],[0,KCD_TU[1],KCD_TU[0],KCD_APP[0]],[0,-KCD_TU[0],KCD_TU[1],KCD_APP[1]],[0,0,0,1]]) children();
KCD_XF = KD_FACE - 0.02 - KCD_XC;                                    // plan de pose du corps (local)
KCD_VT = [[-21, 40], [21, 34]];                                      // vis (y, z locaux)
module kcd_locx(x0, x1) translate([x0,0,0]) multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) linear_extrude(height=x1-x0, convexity=6) children();
module kcd_tendeur_corps() kcd_loc() difference() {
    union() {
        translate([0,0,17]) rotate_extrude($fn=72) polygon([[0,0],[10.4,0],[11,0.6],[11,9],[12,11],[12,32],[10.6,37],[8,39.4],[5,40],[0,40]]);
        kcd_locx(5.2, KCD_XF) offset(delta=-0.6) kcd_tendeur2d();
        kcd_locx(5.8, KCD_XF-0.5) kcd_tendeur2d();
        for (q=KCD_VT) translate([4.4, q[0], q[1]]) rotate([0,90,0]) cylinder(r=7.4, h=4, $fn=40);
        for (z=[29,44]) kcd_locx(0, 6) translate([-17, z-1.2]) square([34, 2.4]);                        // nervures
    }
    translate([0,0,16]) cylinder(r=7.1, h=33, $fn=56);
    for (q=KCD_VT) translate([0, q[0], q[1]]) rotate([0,90,0]) cylinder(r=3.3, h=30, $fn=28);
    translate([-13, -3.4, 16]) cube([8, 6.8, 6.5]);                                                      // échancrure des oreilles du jonc
    translate([-13, 0, 38]) rotate([0,90,0]) cylinder(r=1.1, h=10, $fn=16);                              // trou de purge
}
module kcd_tendeur2d() kcd_doux(6, 1) { for (q=KCD_VT) translate(q) circle(8, $fn=40); translate([-11, 22]) square([22, 32]); }
// piston creux à gorges de cliquet, tête bombée
module kcd_tendeur_piston() kcd_loc() rotate_extrude($fn=64) polygon(concat(
    [[0,0.05],[2.5,0.25],[4.6,0.9],[6,2],[6.4,3.2],[6.4,6]],
    [for (i=[0:6]) each [[7,6.6+i*2.6],[7,8+i*2.6],[6.1,8.3+i*2.6],[6.1,8.6+i*2.6]]], [[7,25],[7,41.5],[6.6,42],[4.9,42],[4.9,9],[0,7]]));
module kcd_tendeur_ressort() kcd_loc() translate([0,0,10]) ressort(3.9, 0.75, 9, 38, 24, 10);
module kcd_tendeur_jonc() kcd_loc() translate([0,0,19]) {                                                 // jonc : anneau ouvert et deux oreilles
    rotate(196) rotate_extrude(angle=328, $fn=56) translate([6.95,0]) circle(0.75, $fn=12);
    for (s=[-1,1]) between([-6.7, s*1.9, 0], [-13, s*2.7, -0.6]) cylinder(r=0.75, h=6.4, $fn=12);
}
module kcd_tendeur_vis() for (q=KCD_VT) let(p = KCD_APP + q[0]*[KCD_TU[1], -KCD_TU[0]] + q[1]*KCD_TU) kcd_vis(p, KCD_XC+4.38, 2.9, 26, 10, 6.5, 6.8);

// ============================================================ 6. CHAÎNE (simple à rouleaux, plaques en huit)
// une couche = une seule extrusion : 0 rouleaux, 1-2 plaques intérieures (arrière, avant), 3-4 plaques extérieures, 5 axes rivés
KCD_XL = [[-1.5,1.5], [-2.3,-1.5], [1.5,2.3], [-3.1,-2.3], [2.3,3.1], [-3.6,3.6]];
KCD_FR = 7;   KCD_FH = sqrt(pow(KCD_HP+KCD_FR,2) - 16);              // rayon et centre de l'échancrure des plaques
function kcd_contour_plaque(m) = let(f = atan2(KCD_FH, 4), a = [for (k=[0:m]) let(t=f+(360-2*f)*k/m) KCD_HP*[cos(t), sin(t)]], e = [for (k=[-1:1]) [4 + KCD_FR*sin(k*13), -KCD_FH + KCD_FR*cos(k*13)]])
    concat(a, e, [for (k=[0:m]) [8,0] - a[k]], [for (k=[2:-1:0]) [e[k][0], -e[k][1]]]);
KCD_PLAQUE = kcd_contour_plaque(12);  KCD_PLAQUE_P = kcd_contour_plaque(6);      // distribution ; pompe (allégée : elle sert aussi dans la vue lubrification)
module kcd_plaque(a, b, d=0, fin=true) let(v = b - a) translate(a) rotate(atan2(v[1], v[0])) offset(delta=d) translate([norm(v)/2-4, 0]) polygon(fin ? KCD_PLAQUE : KCD_PLAQUE_P);
module kcd_couche_q(Q, xc, c, fin=true) let(N = len(Q), X = KCD_XL[c]) kd_ext(xc+X[0], xc+X[1]) {
    if (c == 0) for (q=Q) translate(q) circle(2.5, $fn=fin ? 18 : 8);
    if (c == 1 || c == 2) for (k=[0:2:N-1]) kcd_plaque(Q[k], Q[(k+1)%N], 0, fin);
    if (c == 3 || c == 4) for (k=[1:2:N-1]) kcd_plaque(Q[k], Q[(k+1)%N], 0, fin);
    if (c == 5) for (q=Q) translate(q) circle(1.6, $fn=fin ? 16 : 10);
}
module kcd_chaine_couche(P, xc, c) kcd_couche_q(kcd_axes(P), xc, c, false);
module kcd_chaine_distribution(c) kcd_couche_q(KCD_Q, KCD_XC, c);
module kcd_chaine_pompe_couche(c) kcd_chaine_couche(KCD_OCH, KCD_XO, c);
// maillons de calage colorés : [vilebrequin, admission, échappement]
module kcd_maillon_calage(i) let(k = [1, KCD_KA, KCD_KE][i]) for (x=[[-3.18,-2.32],[2.32,3.18]]) kd_ext(KCD_XC+x[0], KCD_XC+x[1])
    difference() { kcd_plaque(KCD_Q[k%KCD_N], KCD_Q[(k+1)%KCD_N], 0.12); for (j=[0,1]) translate(KCD_Q[(k+j)%KCD_N]) circle(1.62, $fn=20); }

// ============================================================ 7. PIGNONS D'ARBRES À CAMES
KCD_CA = KCD_CAM;  KCD_CE = [-KCD_CAM[0], KCD_CAM[1]];
// ---------- échappement : pignon fixe, voile ajouré
module kcd_ech_jante() kcd_jante(KCD_CE, kcd_creux(3), KCD_ZC, kcd_profjante(40.5, KCD_ZC, KCD_XC));
module kcd_ech_voile() difference() {
    union() {
        kcd_ex(KCD_XC-1.3, KCD_XC+1.3, 0.4) translate(KCD_CE) difference() { circle(40.8, $fn=120); circle(14.05, $fn=60); for (k=[0:4]) rotate(KCD_AE + k*72 + 36) kcd_doux(0, 4) intersection() { difference() { circle(37, $fn=90); circle(22.5, $fn=72); } polygon([[0,0], 60*[cos(27),-sin(27)], 60*[cos(27),sin(27)]]); } }
        kt_rev(KCD_CE, 90) polygon([[14.05,-187.6],[19.4,-187.6],[20,-188.2],[20,-198],[21,-199.2],[21,-201],[20,-202],[19.4,-208.4],[18.8,-209],[14.05,-209]]);
    }
    kt_ext(-180, -220, KCD_CE) rotate(KCD_AE) translate([13,-1.5]) square([4, 3]);                         // encoche de pion
}
module kcd_ech_repere() kt_ext(KCD_XC-1.32, KCD_XC-1.44, KCD_CE) rotate(KCD_AE) polygon([[43.6,0],[38.4,-1.9],[38.4,1.9]]);
// ---------- admission : déphaseur à palettes (stator et pignon d'un seul bloc)
module kcd_deph_jante() kcd_jante(KCD_CA, kcd_creux(2), KCD_ZC, kcd_profjante(41, KCD_ZC, KCD_XC));
module kcd_deph_stator() difference() {
    union() {
        kt_rev(KCD_CA, 144) polygon([[14.05,-187.6],[26,-187.6],[26.6,-188.2],[26.6,-194],[42.6,-194],[43.4,-194.8],[43.4,-216.4],[42.6,-217.2],[14.05,-217.2]]);
    }
    for (k=[0:4]) kt_ext(-203, -218, KCD_CA) rotate(KCD_AA + k*72 + 36) translate([46.6,0]) circle(6, $fn=40);  // allègements entre chambres
    for (k=[0:4], s=[-1,1]) kt_cyl(kcd_tour(KCD_CA, 22, KCD_AA + k*72 + s*12), -180, -191, 1.7, 16);              // orifices d'huile vers les chambres
    kt_cyl(KCD_CA, -214, -219, 19, 72);
}
module kcd_deph_couvercle() difference() {
    kt_rev(KCD_CA, 144) polygon([[17.6,-217.22],[42.8,-217.22],[43.2,-217.7],[43.2,-219.6],[42.4,-220.6],[28,-220.8],[26.6,-222.2],[25.6,-222.8],[18.4,-222.8],[17.6,-222.2]]);
    for (k=[0:4]) kt_ext(-216, -224, KCD_CA) rotate(KCD_AA + k*72 + 36) translate([46.6,0]) circle(6, $fn=40);
    for (k=[0:4]) kt_cyl(kcd_tour(KCD_CA, 31.5, KCD_AA + 36 + k*72), -216, -224, k == 0 ? 2.6 : 1.5, 20);          // évent du verrou, orifices de purge
}
module kcd_deph_rotor() difference() {
    kt_rev(KCD_CA, 72) polygon([[14.05,-214.02],[18.6,-214.02],[18.6,-219],[17.2,-219.6],[14.05,-219.6]]);
    for (a=[0:60:300]) kt_ext(-216, -221, KCD_CA) rotate(a) translate([15.4,0]) circle(0.7, $fn=12);
}
module kcd_deph_vis() for (k=[0:4]) let(q = kcd_tour(KCD_CA, 35.5, KCD_AA + k*72 + (k == 0 ? 0 : 0) + 14)) difference() {
    kt_rev(q, 32) polygon([[0,-216],[2.4,-216],[2.4,-220.4],[4.3,-220.65],[4.5,-221],[4.4,-222.6],[3.6,-223.4],[0,-223.4]]);
    kt_ext(-221.6, -224, q) for (a=[0,60]) rotate(a) circle(2.5, $fn=3);
}
module kcd_deph_repere() kt_ext(-220.5, -220.86, KCD_CA) rotate(KCD_AA) polygon([[42,0],[36.4,-2],[36.4,2]]);
// ---------- vis : à embase côté échappement, vis creuse de commande côté admission
module kcd_vis_ech() kt_vis(KCD_CE, -209.02, 5.95, 52, 18, 9.5, 13);
module kcd_vis_adm() difference() {
    union() {
        kt_rev(KCD_CA, 72) polygon(concat([[0,-219.62],[16.4,-219.62],[16.8,-220.1],[16.8,-221.8],[16,-222.6],[12.6,-223.4],[0,-223.4]]));
        intersection() { kt_ext(-223, -231.6, KCD_CA) circle(12.6, $fn=6); kt_rev(KCD_CA, 60) polygon([[0,-222],[12.6,-222],[12.6,-229.6],[11,-231.6],[0,-231.6]]); }
        kt_rev(KCD_CA, 56) polygon(concat([[0,-220],[8,-220],[8,-213],[7,-212.4],[7,-208.6],[8,-208],[8,-203.6],[7,-203],[7,-199.2],[8,-198.6],[8,-194.6],[7,-194],[7,-190.2],[8,-189.6],[8,-184]],
            [for (x=[-182:1.6:-160]) each [[7.9,x],[7.2,x+0.8]]], [[6.6,-158],[0,-158]]));
    }
    kt_cyl(KCD_CA, -190, -240, 5, 40);
    for (x=[-210.5,-201.1,-192.1], a=[0:45:135]) translate([x, KCD_CA[0], KCD_CA[1]]) rotate([a,0,0]) cylinder(r=1.25, h=30, center=true, $fn=16);
}
module kcd_vis_adm_tiroir() kt_rev(KCD_CA, 40) polygon([[0,-195],[4.9,-195],[4.9,-199],[3.8,-199.4],[3.8,-204],[4.9,-204.4],[4.9,-213],[3.8,-213.4],[3.8,-226],[3.2,-229],[1.4,-229.6],[0,-229.6]]);

// ============================================================ 8. PIGNON DE VILEBREQUIN (double : distribution + pompe à huile)
module kcd_pignon_vilebrequin() difference() {
    union() {
        kcd_jante([0,0], kcd_creux(0), KCD_ZV, kcd_profjante(19.05, KCD_ZV, KCD_XC), false);
        kcd_jante([0,0], kcd_phase(KCD_OCH, 0), KCD_ZVP, kcd_profjante(19.05, KCD_ZVP, KCD_XO), false);
        kt_rev([0,0], 60) polygon([[19.05,-187.5],[21.5,-187.5],[21.9,-188],[21.9,-206.4],[21.4,-207],[19.05,-207]]);
    }
    kd_ext(-215, -180) translate([-2.5, 17]) square([5, 3.9]);
}
module kcd_vilo_repere() kt_ext(-207.02, -207.14) rotate(270) translate([19.5,-1]) square([1.9, 2]);

// ============================================================ 9. PIGNON DE POMPE, LAME
module kcd_pignon_pompe() {
    kcd_jante(KCD_POMPE, kcd_phase(KCD_OCH, 1), KCD_ZP, kcd_profjante(24.5, KCD_ZP, KCD_XO), false);
    difference() {
        union() {
            kcd_ex(KCD_XO-1.3, KCD_XO+1.3, 0.4) translate(KCD_POMPE) difference() { circle(25, $fn=80); for (k=[0:4]) rotate(k*72) translate([17.6, 0]) circle(4.4, $fn=32); }
            kt_rev(KCD_POMPE, 48) polygon([[0,KCD_XO],[11,KCD_XO],[11,KCD_XO-4.4],[10.4,KCD_XO-5],[0,KCD_XO-5]]);
        }
        kd_ext(KCD_XO-6, KCD_XO+4) translate(KCD_POMPE) circle(6, $fn=6);
    }
    intersection() { kd_ext(KCD_XO-9, KCD_XO-5+eps) translate(KCD_POMPE) circle(7.5, $fn=6); kt_rev(KCD_POMPE, 40) polygon([[0,KCD_XO],[7.6,KCD_XO],[7.6,KCD_XO-8.3],[6.4,KCD_XO-9],[0,KCD_XO-9]]); }
}
module kcd_couronne(c, r0, r1) translate(c) difference() { circle(r1, $fn=180); circle(r0, $fn=180); }
module kcd_secteur(c, a, demi, r) translate(c) polygon(concat([[0, 0]], [for (i=[0:12]) r*[cos(a - demi + i*2*demi/12), sin(a - demi + i*2*demi/12)]]));
module kcd_lame_pompe() let(P = KCD_PL, a = crr_theta(KCD_OBASE[1], KCD_OBASE[0]) + 90, c = [P[0], P[1]]) {
    kcd_ex(KCD_XO-5, KCD_XO+3.9, 0.4) intersection() { kcd_couronne(c, P[2]-KCD_HP-4, P[2]-KCD_HP); kcd_secteur(c, a, 16, P[2]+20); }
    kd_ext(KCD_XO-3, KCD_XO+3) intersection() { kcd_couronne(c, P[2]-KCD_HP-6, P[2]-KCD_HP-3.9); kcd_secteur(c, a, 20, P[2]+20); }   // lame ressort
    kd_ext(KCD_XO-5, KD_FACE-0.01) translate(c + (P[2]-KCD_HP-9)*[cos(a-20), sin(a-20)]) difference() { circle(7, $fn=40); circle(3.2, $fn=24); }
}
module kcd_lame_vis() kcd_vis(KCD_VIS_LAME, KCD_XO-5.02, 2.9, 24, 10, 6, 6.6);

// ============================================================ 10. CONTEXTE : façade évidée du moteur, nez d'arbres
module kcd_facade2d() { kcd_bride2d(3); children(); }
module kcd_facade(z0, z1, zi) let(x1 = KD_FACE + 45) {
    kd_ext(KD_FACE, KD_FACE+6) difference() { kcd_tranche(z0, z1) children(); kcd_percages(); }
    kd_ext(KD_FACE+6-eps, x1) difference() { kcd_tranche(z0, z1) children(); intersection() { offset(delta=-4) kcd_facade2d() children(); translate([-200, zi[0]]) square([400, zi[1]-zi[0]]); } }
}
module kcd_tranche(z0, z1) intersection() { kcd_facade2d() children(); translate([-200, z0]) square([400, z1-z0]); }
module kcd_percages() {
    kcd_vis_trous(3);
    circle(24, $fn=72);  translate(KCD_POMPE) circle(8, $fn=32);
    for (s=[-1,1]) translate([s*KCD_CAM[0], KCD_CAM[1]]) circle(17.5, $fn=72);
    for (q=concat([KCD_PIV], KCD_VG)) translate(q) circle(4, $fn=24);
    for (q=KCD_VS) translate(q) circle(3, $fn=20);
    translate(KCD_VIS_LAME) circle(3, $fn=20);
    for (q=KCD_VT) translate(KCD_APP + q[0]*[KCD_TU[1], -KCD_TU[0]] + q[1]*KCD_TU) circle(3, $fn=20);
}
module kcd_facade_bloc() kcd_facade(-300, 210.3, [-300, 206.3]) kt_bloc2d();
module kcd_facade_culasse() kcd_facade(211.8, KCD_CAM[1], [215.8, 500]) kt_culasse2d();
module kcd_facade_support() kcd_facade(KCD_CAM[1]+0.1, 500, [0, 500]);                       // support avant des arbres, au-dessus du plan de culasse
module kcd_facade_joint() kd_ext(KD_FACE+0.1, KD_FACE+44) translate([-96, 210.32]) square([192, 1.46]);
module kcd_nez_vilo() difference() {
    kt_rev([0,0], 80) polygon([[0,-145],[19,-145],[19,-249],[18.2,-250],[7,-250],[7,-225],[0,-223]]);
    kd_ext(-229.2, -189) translate([-2.45, 16]) square([4.9, 6]);
}
module kcd_clavette() kd_ext(-229, -190) translate([-2.4, 16.02]) square([4.8, 4.8]);
module kcd_nez_autres() {
    for (s=[-1,1]) kt_rev([s*KCD_CAM[0], KCD_CAM[1]], 64) polygon([[s > 0 ? 8.05 : 6.05,-206],[13.4,-206],[14,-205.4],[14,-187.4],[17,-187.3],[17,-150],[s > 0 ? 8.05 : 6.05,-150]]);
    kt_rev(KCD_POMPE, 40) polygon([[0,KCD_XO+1.4],[5.8,KCD_XO+1.4],[5.8,-150],[0,-150]]);
}
