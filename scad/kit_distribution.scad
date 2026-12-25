// Thème KIT DE DISTRIBUTION — courroie crantée au pas de 8 mm, double arbre à cames en tête, pompe à eau entraînée.
// Repère : axe du vilebrequin = X (distribution vers -X, volant vers +X), cylindres vers +Z, admission +Y, échappement -Y.
// Origine : centre du vilebrequin, au milieu du palier n°3. Plan de joint du bloc à z = 210,3 (embiellage.scad), joint 1,5.
// Arbres à cames : cotes de culasse.scad (y = ±56,67 ; 123,64 au-dessus du plan de joint ; portée Ø 24, x -222 … -199).
// Sens de marche : horaire vu de la distribution (depuis -X), donc sens direct dans le plan (u, v) = (y, z).
// Le vilebrequin tire le brin côté échappement (tendu, galet enrouleur) ; le brin mou (pompe, tendeur) est côté admission.
// La courroie est tracée sur sa LIGNE PRIMITIVE : dents au pas exact, dans l'axe des creux de chaque pignon.
// Préfixe kt_ / KT_ : cette vue. Préfixes crr_ / kd_ / KD_ : outils partagés avec courroie_accessoires.scad et
// kit_chaine_distribution.scad, qui incluent ce fichier : ne pas les modifier.
// Toutes les pièces sont modélisées en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

// ############################################################ OUTILS PARTAGÉS AVEC D'AUTRES VUES
module kd_to_yz() multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();
module kd_xcyl(x0, x1, r, fn=fn_mid) translate([x0,0,0]) rotate([0,90,0]) cylinder(r=r, h=x1-x0, $fn=fn);
module kd_place_xn(x0) translate([x0,0,0]) rotate([0,-90,0]) children();   // local z -> -X
module kd_bague_spi(ri, ro, w) rotate_extrude($fn=fn_hi)
    polygon([[ri,0],[ro,0],[ro,w],[ri+2.5,w],[ri+2.5,w-1.5],[ri+0.6,w-2.5],[ri,1.5]]);
// ============================================================ OUTILS DE TRACÉ DE COURROIE (préfixe crr_)
// Une poulie du tracé : [u, v, r, s]. r = rayon du tracé de référence (face interne de la courroie),
// s = +1 : poulie dans la boucle (côté denté / nervuré), s = -1 : poulie hors boucle (dos de courroie).
// La boucle est parcourue dans le sens trigonométrique (vue depuis -X… soit 2D direct).
function crr_rho(p) = p[2]*p[3];
function crr_theta(p1, p2) = let(D = [p2[0]-p1[0], p2[1]-p1[1]])
    atan2(D[1], D[0]) - asin((crr_rho(p2)-crr_rho(p1))/norm(D));
function crr_ang(p, th) = p[3] > 0 ? th - 90 : th + 90;             // angle du point de contact sur la poulie
function crr_mod(a) = a - 360*floor(a/360);
// angles d'entrée et de sortie, arc (signé : + sens direct)
function crr_arc(P, i) = let(n = len(P), pa = P[(i+n-1)%n], p = P[i], pb = P[(i+1)%n],
    a0 = crr_ang(p, crr_theta(pa, p)), a1 = crr_ang(p, crr_theta(p, pb)))
    [a0, p[3] > 0 ? crr_mod(a1-a0) : -crr_mod(a0-a1)];
function crr_pt(p, a) = [p[0] + p[2]*cos(a), p[1] + p[2]*sin(a)];
// polyligne fermée du tracé de référence
function crr_path(P, step=3) = [for (i=[0:len(P)-1]) let(A = crr_arc(P, i), n = max(1, ceil(abs(A[1])/step)))
    for (k=[0:n]) crr_pt(P[i], A[0] + A[1]*k/n)];
function crr_seglen(L) = [for (i=[0:len(L)-1]) norm(L[(i+1)%len(L)] - L[i])];
function crr_cum(S) = [for (i=0, c=0; i<=len(S); c=c+(i<len(S)?S[i]:0), i=i+1) c];
// longueur d'arc au début de l'arc de la poulie i (le tracé commence à l'entrée de la poulie 0)
function crr_start(P, i, step=3) = i == 0 ? 0 : let(L = crr_path(P, step), C = crr_cum(crr_seglen(L)),
    idx = [for (j=[0:i-1]) max(1, ceil(abs(crr_arc(P, j)[1])/step)) + 1]) C[crr_sum(idx)];
function crr_sum(v) = len(v) == 0 ? 0 : crr_cum(v)[len(v)];
// point et tangente à l'abscisse curviligne s
function crr_at(L, C, s) = let(n = len(L), T = C[n], s2 = s - T*floor(s/T),
    i = [for (j=[0:n-1]) if (C[j] <= s2 && s2 < C[j+1]) j][0], t = (s2 - C[i])/(C[i+1]-C[i]),
    a = L[i], b = L[(i+1)%n]) [a + t*(b-a), (b-a)/norm(b-a)];
// enroulement en degrés de chaque poulie, pour contrôle
function crr_wraps(P) = [for (i=[0:len(P)-1]) abs(crr_arc(P, i)[1])];

// bande de courroie : de la face de référence (0) jusqu'à t vers l'extérieur de la boucle
module crr_bande(P, t, step=3) difference() { offset(r=t) polygon(crr_path(P, step)); polygon(crr_path(P, step)); }
// bande intérieure (dents, nervures) : de la face de référence jusqu'à t vers l'intérieur
module crr_bande_int(P, t, step=3) difference() { polygon(crr_path(P, step)); offset(delta=-t) polygon(crr_path(P, step)); }
// dents (cercle de rayon rd centré à dc vers l'extérieur du tracé), au pas moyen p, phase s0
module crr_dents(P, p, s0, rd, dc, step=3) {
    L = crr_path(P, step); C = crr_cum(crr_seglen(L)); T = C[len(L)];
    N = round(T/p); pp = T/N;
    for (k=[0:N-1]) let(q = crr_at(L, C, s0 + k*pp), n = [q[1][1], -q[1][0]])
        translate(q[0] + dc*n) circle(rd, $fn=14);
}
// angle (repère 2D) d'une dent sur la poulie i : sert à caler la denture des pignons
function crr_dent_ang(P, i, p, s0, step=3) = let(L = crr_path(P, step), C = crr_cum(crr_seglen(L)), T = C[len(L)],
    N = round(T/p), pp = T/N, A = crr_arc(P, i), si = crr_start(P, i, step), k = ceil((si - s0)/pp),
    sk = s0 + k*pp) A[0] + sign(A[1]) * (sk - si)/P[i][2] * 180/PI;
KD_FACE = -187;       // face avant du bloc et de la culasse
KD_DEPTH = 110;   // profondeur montrée
module kd_ext(x0, x1) translate([x0,0,0]) kd_to_yz() linear_extrude(height=x1-x0, convexity=6) children();
module kd_rev(c, x0, fn=fn_mid) translate([x0, c[0], c[1]]) rotate([0,-90,0]) rotate_extrude($fn=fn) children();
module kd_bloc2d() offset(r=6) offset(delta=-6)
    polygon([[-104,-70],[104,-70],[104,60],[96,90],[96,218],[-96,218],[-96,90],[-104,60]]);
module kd_culasse2d() offset(r=6) offset(delta=-6) polygon([[-112,219.6],[112,219.6],[112,330],[96,402],[-96,402],[-112,330]]);

// ############################################################ VUE KIT DE DISTRIBUTION
KT_P   = 8;                         // pas de la denture (profil arrondi)
KT_H   = 3.2;                       // hauteur de dent
KT_T   = 5.4;                       // épaisseur totale, dents comprises
KT_LP  = 0.686;                     // ligne primitive au-dessus du pied de dent (et du Ø extérieur des pignons)
KT_DOS = KT_T - KT_H - KT_LP;       // ligne primitive -> dos lisse
KT_N   = 143;                       // dents de la courroie
KT_ZV  = 22;  KT_ZC = 2*KT_ZV;  KT_ZW = 20;     // vilebrequin, arbres à cames (2:1 exact), pompe à eau
KT_XB  = -209;  KT_XF = -232;       // bords de la courroie (largeur 23)
KT_X0  = -208;  KT_X1 = -233;       // bords des dentures
KT_FC  = -203;                      // face de culasse (culasse.scad) et des bossages de galets
KT_FB  = -193;                      // face du bloc
KT_RG  = 30;                        // galets Ø 60
KT_CAM = [16.5 + 130*sin(18), 210.3 + 1.5 + 130*cos(18)];
KT_WP  = [72, 97];                  // pompe à eau
KT_TN  = [67.94812, 178];           // galet tendeur : position qui donne exactement 143 pas
KT_ID  = [-45, 168];                // galet enrouleur
KT_TV  = KT_TN + [-3.5*cos(20), -3.5*sin(20)];   // vis du tendeur, excentrée
function kt_rp(z) = z*KT_P/(2*PI);
KT_B = [[0, 0, kt_rp(KT_ZV), 1], [KT_WP[0], KT_WP[1], kt_rp(KT_ZW), 1], [KT_TN[0], KT_TN[1], KT_RG+KT_DOS, -1],
        [KT_CAM[0], KT_CAM[1], kt_rp(KT_ZC), 1], [-KT_CAM[0], KT_CAM[1], kt_rp(KT_ZC), 1], [KT_ID[0], KT_ID[1], KT_RG+KT_DOS, -1]];

// ---------- tracé analytique : segments [longueur, rayon signé, centre ou départ, angle], alternance arc / brin
function kt_som(v, n) = n <= 0 ? 0 : v[n-1] + kt_som(v, n-1);
function kt_segs(P) = [for (i=[0:len(P)-1]) let(A = crr_arc(P, i), p = P[i], q = P[(i+1)%len(P)], B = crr_arc(P, (i+1)%len(P)),
    e = crr_pt(p, A[0]+A[1]), f = crr_pt(q, B[0]), d = f - e)
    each [[abs(A[1])*PI/180*p[2], p[2]*p[3], [p[0], p[1]], A[0]], [norm(d), 0, e, atan2(d[1], d[0])]]];
// point décalé de n vers l'extérieur de la boucle, à l'abscisse s
function kt_q(g, t, n) = g[1] == 0 ? g[2] + t*[cos(g[3]), sin(g[3])] + n*[sin(g[3]), -cos(g[3])]
    : let(a = g[3] + sign(g[1])*t/abs(g[1])*180/PI) g[2] + (abs(g[1]) + sign(g[1])*n)*[cos(a), sin(a)];
function kt_at(G, C, s, n) = let(T = C[len(G)], u = s - T*floor(s/T), i = [for (j=[0:len(G)-1]) if (C[j] <= u && u < C[j+1]) j][0]) kt_q(G[i], u - C[i], n);
function kt_cum(G) = [for (i=[0:len(G)]) kt_som([for (g=G) g[0]], i)];
KT_G = kt_segs(KT_B);  KT_C = kt_cum(KT_G);
assert(abs(KT_C[12] - KT_N*KT_P) < 0.02, "longueur primitive = nombre de dents x pas");
// phase : plein du pignon de vilebrequin dans l'axe de la clavette (à midi)
KT_S0 = (270 - KT_G[0][3] + 180/KT_ZV)*PI/180*kt_rp(KT_ZV);
// angle d'une dent de courroie sur la poulie i
function kt_ang(i) = KT_G[2*i][3] + (KT_S0 + KT_P*ceil((KT_C[2*i]-KT_S0)/KT_P) - KT_C[2*i])/kt_rp([KT_ZV, KT_ZW, 1, KT_ZC, KT_ZC][i])*180/PI;
// dent dont l'axe est le plus proche de l'angle voulu
function kt_cale(i, z, a) = kt_ang(i) + round((a - kt_ang(i))*z/360)*360/z;
KT_AM = [for (i=[3,4]) kt_cale(i, KT_ZC, 90)];           // repères de calage des arbres, près de la verticale
echo(enroulements=crr_wraps(KT_B), reperes=KT_AM);

// profil de dent (abscisse, hauteur depuis la ligne primitive) ; j = jeu, 0 pour la courroie
function kt_dent(j) = let(r = 2.5 + j, f = 0.7 - j, y = -KT_LP - (j > 0 ? 0.02 : 0)) concat(
    [for (a=[0:30:90]) [-3.2 + f*sin(a), y - f + f*cos(a)]],
    [for (a=[180:22.5:360]) [r*cos(a), y - 0.7 + r*sin(a)]],
    [for (a=[90:-30:0]) [3.2 - f*sin(a), y - f + f*cos(a)]]);

// ---------- solides réglés, sans opération booléenne
// anneaux successifs de m points ; ferme = tore (dernier anneau relié au premier), sinon deux faces planes
module kt_anneaux(R, ferme=false) { n = len(R); m = len(R[0]);
    polyhedron(points=[for (r=R) each r], convexity=10, faces=concat(
        [for (i=[0:n-(ferme?1:2)], j=[0:m-1]) let(k=(j+1)%m, h=(i+1)%n) each [[i*m+j, i*m+k, h*m+k], [i*m+j, h*m+k, h*m+j]]],
        ferme ? [] : [[for (j=[m-1:-1:0]) j], [for (j=[0:m-1]) (n-1)*m+j]])); }
// jante dentée : profil fermé [rayon, x] ; le rayon de chaque point est limité par la denture
module kt_jante(i, z, prof) { a0 = kt_ang(i); D = kt_dent(0.1); rp = kt_rp(z); c = [KT_B[i][0], KT_B[i][1]];
    T = [for (k=[0:z-1], d=D) [a0 + k*360/z + d[0]/rp*180/PI, rp + d[1]]];
    kt_anneaux([for (q=prof) [for (t=T) let(r=min(t[1], q[0])) [q[1], c[0]+r*cos(t[0]), c[1]+r*sin(t[0])]]], true); }
function kt_profjante(ri, z) = let(R = kt_rp(z) - KT_LP) [[ri+0.7,KT_X0],[R-0.9,KT_X0],[R+1,KT_X0-0.9],[R+1,KT_X1+0.9],[R-0.9,KT_X1],[ri+0.7,KT_X1],[ri,KT_X1+0.7],[ri,KT_X0-0.7]];
// peau à section constante le long d'un contour fermé : profil [d, x]
module kt_peau(P, prof, pas=6) { G = kt_segs(P);
    L = [for (g=G) each let(n = g[1] == 0 ? 1 : ceil(g[0]/abs(g[1])*180/PI/pas)) [for (k=[0:n-(g[1]==0?2:0)]) [g, g[0]*k/n]]];
    L2 = [for (i=[0:len(L)-1]) if (L[i][0][1] != 0) L[i]];
    kt_anneaux([for (q=prof) [for (l=L2) let(p=kt_q(l[0], l[1], q[0])) [q[1], p[0], p[1]]]]); }
// révolution d'axe X centrée en c, profil [rayon, x]
module kt_rev(c, fn=72) translate([0, c[0], c[1]]) rotate([0,90,0]) rotate([0,0,180]) rotate_extrude($fn=fn, convexity=6) children();
module kt_ext(x0, x1, c=[0,0]) translate([min(x0,x1), c[0], c[1]]) kd_to_yz() linear_extrude(height=abs(x1-x0), convexity=8) children();
module kt_cyl(c, x0, x1, r, fn=40) translate([0, c[0], c[1]]) kd_xcyl(min(x0,x1), max(x0,x1), r, fn);
// vis à embase, tête vers -X, portée en x : r tige, l longueur, s six-pans, hh hauteur de tête, rf embase
module kt_vis(c, x, r, l, s, hh, rf) translate([x, c[0], c[1]]) rotate([0,90,0]) {
    rotate_extrude($fn=36) polygon([[0,-2],[s/2,-2],[rf-0.5,-1.2],[rf,-0.8],[rf,-0.3],[rf-0.3,0],[0,0]]);
    translate([0,0,-hh]) intersection() { rotate(15) hex(s, hh-1); rotate_extrude($fn=36) polygon([[0,0.5],[s*0.3,0.5],[s*0.36,0],[s*0.47,0],[s*0.6,s*0.07],[s*0.6,hh],[0,hh]]); }
    rotate_extrude($fn=24) polygon(concat([[0,-0.5],[r-0.2,-0.5],[r-0.2,l*0.35]],
        [for (z=[l*0.35:1.25:l-2.4]) each [[r,z+0.35],[r,z+0.55],[r-0.6,z+1.1]]], [[r-0.9,l],[0,l]]));
}

// ============================================================ 1. CARTERS (plastique injecté, paroi 2,4)
KT_CO = [[0, -1, 47, 1], [KT_WP[0], KT_WP[1], 34, 1], [KT_CAM[0], KT_CAM[1], 71, 1], [-KT_CAM[0], KT_CAM[1], 71, 1]];
KT_XR = -207.5;  KT_XA = -241;  KT_EC = 2.4;  KT_ZJ = 212;      // bord, face avant, paroi, coupure haut / bas
KT_CG = kt_segs(KT_CO);  KT_CC = kt_cum(KT_CG);
// pattes de fixation : point du contour le plus proche d'une cible, décalé de 4,5 mm vers l'extérieur
function kt_patte(q) = let(D = [for (s=[0:2:KT_CC[8]-1]) norm(kt_at(KT_CG, KT_CC, s, 0) - q)], i = search(min(D), D)[0]) [kt_at(KT_CG, KT_CC, 2*i, 5), kt_at(KT_CG, KT_CC, 2*i, -3)];
KT_VH = [for (q=[[0,420], [-140,350], [140,350], [-110,236], [125,236]]) kt_patte(q)];
KT_VB = [for (q=[[-68,40], [-90,176], [116,178], [58,26]]) kt_patte(q)];
KT_VR = [[0, 262], [0, 371]];                                       // vis du carter arrière sur la culasse
function kt_arc(d, x, r, a0, a1) = [for (k=[0:4]) let(a=a0+(a1-a0)*k/4) [d + r*cos(a), x + r*sin(a)]];
module kt_demi(bas) translate([-300, -300, bas ? -200 : KT_ZJ]) cube([200, 600, bas ? 200 + KT_ZJ - 0.5 : 400]);
module kt_contour2d(d) polygon([for (s=[0:3:KT_CC[8]-1]) kt_at(KT_CG, KT_CC, s, d)]);
module kt_coque(bas, V) difference() {
    union() {
        intersection() {
            kt_peau(KT_CO, concat(kt_arc(-KT_EC-3.6, KT_XA+KT_EC+3.6, 3.6, 270, 360), [[-KT_EC, KT_XR], [0, KT_XR]], kt_arc(-6, KT_XA+6, 6, 360, 270)));
            kt_demi(bas);
        }
        for (v=V) hull() { kt_cyl(v[0], KT_XR, KT_XR-6, 7.5, 32); kt_cyl(v[1], KT_XR, KT_XR-6, 5.8, 24); }
        children();
    }
    for (v=V) { kt_cyl(v[0], -200, -230, 3.3, 24); kt_cyl(v[0], KT_XR-6, -230, 7, 32); }
}
module kt_relief(h) kt_ext(KT_XA + 0.3, KT_XA - h) children();
module kt_carter_sup() kt_coque(false, KT_VH) {
    kt_relief(1.4) intersection() {
        translate([-200, KT_ZJ + 5]) square([400, 300]);
        difference() {
            union() {
                difference() { kt_contour2d(-9); kt_contour2d(-11.2); }
                for (s=[-1,1]) translate([s*KT_CAM[0], KT_CAM[1]]) difference() { circle(41, $fn=96); circle(38.8, $fn=96); }
                intersection() { kt_contour2d(-10); union() {
                    for (s=[-1,1], a=[0:30:330]) translate([s*KT_CAM[0], KT_CAM[1]]) rotate(a) translate([40, -0.9]) square([50, 1.8]);
                    for (k=[-3:3]) translate([k*24-0.9, KT_ZJ+5]) square([1.8, 60]); } }
            }
            for (s=[-1,1]) translate([s*KT_CAM[0], KT_CAM[1]]) circle(38.8, $fn=96);
            translate([-60, KT_ZJ+22]) square([120, 24]);
        }
    }
    kt_relief(1.4) translate([0, KT_ZJ+34]) difference() { rrect(122, 26, 4); rrect(117.6, 21.6, 2); }      // cartouche de l'étiquette
}
module kt_carter_inf() difference() {
    kt_coque(true, KT_VB) {
        kt_ext(KT_XA + 1, KT_XA - 4) difference() { circle(37.4, $fn=96); circle(35, $fn=96); }                 // collerette autour de la poulie
        intersection() {                                                                                      // languette d'emboîtement dans le carter supérieur
            kt_peau(KT_CO, [[-9, KT_XA+4.4], [-4.6, KT_XA+6.4], [-4.6, KT_XR-1], [-2.75, KT_XR-1], [-2.75, KT_XA+4.6], [-4.9, KT_XA+2.65]]);
            translate([-300, -300, KT_ZJ-8]) cube([200, 600, 15]);
        }
        intersection() { kt_peau(KT_CO, [[-9, KT_XA+4.4], [-4.6, KT_XA+6.4], [-4.6, KT_XR-1], [-2, KT_XR-1], [-2, KT_XA+4.4], [-6, KT_XA+2]]); translate([-300, -300, KT_ZJ-8]) cube([200, 600, 5]); }
        kt_relief(1.4) intersection() {
            translate([-200, -200]) square([400, 200 + KT_ZJ - 6]);
            difference() {
                union() {
                    difference() { kt_contour2d(-9); kt_contour2d(-11.2); }
                    intersection() { kt_contour2d(-10); for (a=[-45,45], k=[-8:8]) translate([0,110]) rotate(a) translate([k*25, 0]) square([1.8, 700], center=true); }
                }
                circle(47, $fn=96);
            }
        }
        kt_relief(1.4) for (a0=[60, 200]) { arc2d(40, 43, a0, a0+52, 16); rotate(a0+52) polygon([[37.6,-0.5],[45.4,-0.5],[41.5,8]]); }   // sens de rotation
    }
    kt_cyl([0,0], KT_XA-10, KT_XA+10, 35, 96);
}
module kt_vis_sup() for (v=KT_VH) kt_vis(v[0], KT_XR-6.02, 2.9, 16, 10, 6.5, 6.4);
module kt_vis_inf() for (v=KT_VB) kt_vis(v[0], KT_XR-6.02, 2.9, 22, 10, 6.5, 6.4);
module kt_carter_ar() difference() {
    union() {
        intersection() { kt_peau(KT_CO, [[2.7,-203.6],[2.7,-211],[2.2,-211.5],[0.7,-211.5],[0.3,-211],[0.3,-206]]); kt_demi(false); }
        for (v=KT_VH) hull() { kt_cyl(v[0], -203.6, -207.4, 7.5, 32); kt_cyl(v[1], -203.6, -205.9, 7, 24); }
        for (v=KT_VH) kt_cyl(v[0], -194, -204, 5, 28);
        for (s=[-1,1]) kt_ext(-205.9, -207, [s*KT_CAM[0], KT_CAM[1]]) difference() { circle(25, $fn=72); circle(22.8, $fn=72); }
        for (i=[0,1]) kt_ext(-205.9, -208.4, [(1-2*i)*KT_CAM[0], KT_CAM[1]]) rotate(KT_AM[i]) polygon([[59.3,0],[66.5,-3.6],[66.5,3.6]]);
    }
    for (v=KT_VH) { kt_cyl(v[0], -190, -210, 2.5, 20); kt_cyl(v[0], KT_XR+0.02, -230, 8, 32); }
    for (s=[-1,1]) kt_cyl([s*KT_CAM[0], KT_CAM[1]], -190, -210, 22.8, 72);
    for (q=KT_VR) kt_cyl(q, -190, -210, 3.3, 24);
}
module kt_vis_ar() for (q=KT_VR) kt_vis(q, -206.02, 2.9, 16, 10, 5.5, 6.4);
module kt_mousse() intersection() { difference() { kt_peau(KT_CO, [[-0.4,-206.05],[-0.4,-207.45]]); kt_peau(KT_CO, [[-2,-200],[-2,-220]]); } translate([-300, -300, KT_ZJ+1]) cube([200, 600, 400]); }
module kt_rep_carter() for (i=[0,1]) kt_ext(-208.42, -208.6, [(1-2*i)*KT_CAM[0], KT_CAM[1]]) rotate(KT_AM[i]) polygon([[59.9,0],[66.2,-3.1],[66.2,3.1]]);

// ============================================================ 2. COURROIE : 143 dents au pas exact, dos lisse
module kt_courroie() { D = kt_dent(0);
    I = [for (k=[0:KT_N-1], d=D) kt_at(KT_G, KT_C, KT_S0 + k*KT_P + d[0], d[1])];
    O = [for (g=KT_G) each let(n = g[1] == 0 ? 1 : ceil(g[0]/abs(g[1])*180/PI/4)) [for (k=[0:n-1]) kt_q(g, g[0]*k/n, KT_DOS)]];
    kt_ext(KT_XF, KT_XB) polygon(points=concat(O, I), paths=[[for (i=[0:len(O)-1]) i], [for (i=[0:len(I)-1]) len(O)+i]]);
}
// impressions du dos : traits de calage en face des repères, flèches de sens de marche
module kt_trait(s, l=1.6) kt_ext(KT_XF+1, KT_XB-1) polygon(concat([for (k=[-1,0,1]) kt_at(KT_G, KT_C, s+k*l/2, KT_DOS+0.01)], [for (k=[1,0,-1]) kt_at(KT_G, KT_C, s+k*l/2, KT_DOS+0.1)]));
module kt_courroie_marques() {
    kt_trait(kt_sa(3, KT_AM[0]));  kt_trait(kt_sa(4, KT_AM[1]));  kt_trait(kt_sa(0, 270));
    for (q=[[7, 0.3], [7, 0.62], [1, 0.5], [11, 0.3], [11, 0.7]]) let(g=KT_G[q[0]], p=kt_q(g, g[0]*q[1], KT_DOS+0.01))
        translate([-220.5, p[0], p[1]]) rotate([g[3],0,0]) translate([0,0,-0.09]) linear_extrude(height=0.09)
            polygon([[-1.3,-9],[1.3,-9],[1.3,2],[4.5,2],[0,9],[-4.5,2],[-1.3,2]]);
}
function kt_sa(i, a) = KT_C[2*i] + (crr_mod(a - KT_G[2*i][3] + 30) - 30)*PI/180*KT_B[i][2];      // abscisse du point à l'angle a de la poulie i

// ============================================================ 3-4. GALETS : bague lisse, roulement à deux joints, moyeu
module kt_galet_bague(c, fl=0) kt_rev(c, 120) {
    polygon([[KT_RG-0.62,-207.6],[KT_RG-0.17,-207.8],[KT_RG-0.02,-208.3],[KT_RG-0.02,-232.7],[KT_RG-0.17,-233.2],[KT_RG-0.62,-233.4],[27.2,-233.4],[26.8,-233],[26.8,-231],[26.3,-230.4],[22.6,-230.4],[22.1,-229.9],
             [22.1,-211.1],[22.6,-210.6],[26.3,-210.6],[26.8,-210],[26.8,-208],[27.2,-207.6]]);
    if (fl > 0) for (x=[-207.45, -232.75]) polygon([[27,x],[27,x-0.8],[KT_RG+2.1,x-0.8],[KT_RG+2.5,x-0.4],[KT_RG+2.1,x]]);
}
module kt_galet_joint(c) kt_rev(c, 72) for (x=[-229.7, -211.8]) let(s = x < -220 ? 1 : -1)
    polygon([[16.3,x],[17,x-0.6*s],[17.8,x+0.1*s],[20.6,x+0.1*s],[21.2,x-0.4*s],[22,x],[22,x+0.8*s],[16.3,x+0.8*s]]);
module kt_galet_interieur(c) kt_rev(c, 72) polygon([[13.45,-210.6],[15.8,-210.6],[16.2,-211],[16.2,-230],[15.8,-230.4],[13.45,-230.4]]);
module kt_tendeur_bague() kt_galet_bague(KT_TN);
module kt_tendeur_joint() kt_galet_joint(KT_TN);
module kt_tendeur_roulement() kt_galet_interieur(KT_TN);
module kt_tendeur_moyeu() difference() {                             // excentrique : perçage décentré, six pans de 6 pour le réglage
    kt_rev(KT_TN, 72) polygon([[0,-206.9],[13.4,-206.9],[13.4,-228.6],[13,-229],[0,-229]]);
    kt_cyl(KT_TV, -200, -240, 4.15, 32);
    translate([-240, KT_TN[0], KT_TN[1]]) rotate([20,0,0]) translate([0, 8.6, 0]) rotate([0,90,0]) hex(6, 18);
}
KT_TI = 38;                                                          // direction de l'index, à l'opposé de la courroie
module kt_tendeur_platine() difference() {
    union() {
        kt_ext(-203.02, -205, KT_TN) offset(r=-3) offset(delta=3) union() { circle(22, $fn=72); rotate(KT_TI) translate([0,-9]) square([41, 18]); }
        kt_ext(-196, -203.5, KT_TN) rotate(KT_TI+180) translate([20.2,-4]) square([1.8, 8]);                         // ergot anti-rotation
    }
    kt_cyl(KT_TV, -190, -240, 4.15, 32);
    kt_ext(-190, -240, KT_TN) rotate(KT_TI) translate([42,0]) circle(5, $fn=4);                                  // encoche de réglage
}
module kt_tendeur_index() difference() {
    kt_ext(-205.2, -206.7, KT_TN) offset(r=-2) offset(delta=2) union() { circle(18, $fn=60); rotate(KT_TI) polygon([[0,-7],[30,-4],[39.5,-0.7],[39.5,0.7],[30,4],[0,7]]); }
    kt_cyl(KT_TV, -190, -240, 5, 32);
}
module kt_tendeur_vis() kt_vis(KT_TV, -229.02, 3.95, 46, 13, 8.2, 8.5);
module kt_enrouleur_bague() kt_galet_bague(KT_ID, 1);
module kt_enrouleur_joint() kt_galet_joint(KT_ID);
module kt_enrouleur_roulement() kt_galet_interieur(KT_ID);
module kt_enrouleur_moyeu() kt_rev(KT_ID, 72) polygon([[4.2,-203.02],[15.2,-203.02],[15.6,-203.4],[15.6,-209.6],[15.2,-210],[13.4,-210],[13.4,-228.6],[13,-229],[4.6,-229],[4.2,-228.6]]);
module kt_enrouleur_vis() kt_vis(KT_ID, -229.02, 3.95, 46, 13, 8.2, 8.5);

// ============================================================ 5-6. PIGNONS D'ARBRES À CAMES (acier fritté), VIS, BAGUES
function kt_cc(i) = [KT_B[i][0], KT_B[i][1]];
module kt_pignon_jante(i) kt_jante(i, KT_ZC, kt_profjante(47.6, KT_ZC));
module kt_pignon_voile(i) difference() {
    union() {
        kt_rev(kt_cc(i), 120) polygon([[5.3,-222.02],[12.04,-222.02],[12.04,-207.9],[12.4,-207.5],[17,-207.5],[17.6,-208],[18.6,-219],[19.5,-221],[21.5,-221.8],[43.6,-221.8],[45.8,-221],[47,-219],[47.6,-216],
            [47.6,-230],[47.1,-228.6],[45.8,-227.4],[43.6,-226.8],[21,-226.8],[19.4,-227.2],[18.6,-228],[5.3,-228]]);
        kt_ext(-221.9, -211, kt_cc(i)) translate([-1.95, 9.4]) square([3.9, 3.2]);                                 // clavette frittée
    }
    for (a=[0:72:288]) kt_ext(-200, -240, kt_cc(i)) rotate(a+54) offset(r=4.5, $fn=24) offset(delta=-4.5) arc2d(24.5, 42.5, -27, 27, 14);
}
module kt_pignon_repere(i) kt_ext(KT_X1-0.02, KT_X1-0.14, kt_cc(i)) rotate(KT_AM[i-3]) translate([48.6,-0.7]) square([3, 1.4]);
module kt_vis_aac() for (i=[3,4]) kt_vis(kt_cc(i), -228.02, 4.95, 40, 16, 8.4, 11);
module kt_bague_caoutchouc() for (i=[3,4]) kt_rev(kt_cc(i), 96)
    polygon([[17.2,-206],[17.55,-205.6],[17.55,-199.6],[17.2,-199.2],[16.2,-199.2],[16.2,-203.8],[14.6,-203.8],[14.2,-200.6],[13.2,-200.4],[12.02,-202.6],[12.6,-203.9],[12.9,-204.6],[12.02,-205.7],[12.3,-206],[13.4,-205.4],[14.4,-206]]);
module kt_bague_ressort() for (i=[3,4]) kt_rev(kt_cc(i), 72) translate([14.9,-201.3]) circle(0.65, $fn=10);

// ============================================================ 7. POMPE À EAU
KT_PA = [18, 90, 162, 234, 306];                                     // vis M6 du corps
module kt_pompe_bride2d() offset(r=-6) offset(delta=6) union() { circle(36.5, $fn=90); for (a=KT_PA) rotate(a) translate([38,0]) circle(7.5, $fn=32); }
module kt_pompe_corps() difference() {
    union() {
        kt_ext(-193.82, -198.6, KT_WP) kt_pompe_bride2d();
        for (a=KT_PA) kt_cyl(KT_WP + 38*[cos(a), sin(a)], -198, -200.4, 7, 32);
        kt_rev(KT_WP, 90) polygon([[13.05,-190],[33,-190],[33.4,-190.4],[33.4,-198.5],[30,-198.6],[25,-199.2],[21,-201],[18.4,-204],[17.2,-208],[16.6,-221.5],[16.1,-222],[13.05,-222]]);
        for (a=KT_PA) translate([0, KT_WP[0], KT_WP[1]]) rotate([a+36,0,0]) translate([0,0,0]) kd_to_yz_nervure();
    }
    for (a=KT_PA) kt_cyl(KT_WP + 38*[cos(a), sin(a)], -180, -210, 3.3, 24);
    kt_cyl(KT_WP, -180, -223, 13.05, 60);
    kt_cyl(KT_WP + 23*[cos(270), sin(270)], -196, -205, 1.6, 16);     // orifice témoin de fuite
}
module kd_to_yz_nervure() translate([0,0,1.4]) mirror([0,0,1]) linear_extrude(height=2.8) polygon([[-198,16],[-206.6,16],[-206,18.5],[-199.6,34],[-198,34.5]]);
module kt_pompe_roulement() kt_rev(KT_WP, 60) polygon([[0,-172],[5.6,-172],[6,-172.4],[6,-191],[12.4,-191],[13,-191.6],[13,-222],[12.6,-222.4],[10.6,-222.4],[10.4,-221.8],[7.2,-221.8],[7,-222.4],[6,-222.4],[6,-233.3],[5.5,-233.8],[0,-233.8]]);
module kt_pompe_jante() kt_jante(1, KT_ZW, kt_profjante(18.9, KT_ZW));
module kt_pompe_voile() difference() {
    kt_rev(KT_WP, 72) polygon([[6.02,-225],[9.6,-225],[10,-225.4],[10.4,-228.4],[11.4,-229.2],[16.6,-229.4],[18.2,-228.4],[18.9,-226.4],[18.9,-232.2],[11,-232.2],[10,-232.8],[6.02,-232.8]]);
    for (a=[45:90:315]) kt_cyl(KT_WP + 14.4*[cos(a), sin(a)], -220, -240, 2.6, 24);
}
module kt_pompe_joint() kt_ext(-193.02, -193.8, KT_WP) difference() { offset(delta=-0.6) kt_pompe_bride2d(); circle(33.7, $fn=80); for (a=KT_PA) rotate(a) translate([38,0]) circle(3.4, $fn=20); }
module kt_pompe_turbine() {                                          // flasque et sept aubes incurvées, côté bloc
    kt_rev(KT_WP, 72) polygon([[6.02,-188],[9,-188],[28.6,-186.4],[29,-186],[29,-184.4],[28.6,-184],[12,-184],[10,-182],[9.4,-174.4],[9,-174],[6.02,-174]]);
    kt_ext(-184.3, -174.5, KT_WP) for (k=[0:6]) rotate(k*360/7) polygon(concat([for (t=[0:6]) let(r=8.8+t*3.3, a=-t*8) [r*cos(a), r*sin(a)]], [for (t=[6:-1:0]) let(r=8.8+t*3.3, a=-t*8+(12.5-t*1.4)) [r*cos(a), r*sin(a)]]));
}
module kt_pompe_vis() for (a=KT_PA) kt_vis(KT_WP + 38*[cos(a), sin(a)], -200.42, 2.9, 18, 10, 6.4, 6.4);

// ============================================================ 8. PIGNON DE VILEBREQUIN (22 dents, collerette côté bloc)
module kt_pignon_vilo() difference() {
    union() {
        kt_jante(0, KT_ZV, kt_profjante(19.03, KT_ZV));
        kt_rev([0,0], 90) polygon([[19.03,-205],[24,-205],[24.6,-205.6],[31.6,-206.8],[32,-207.2],[32,-208],[31.7,-208.3],[19.03,-208.3]]);
    }
    kt_ext(-190, -240) translate([-2.52, 17]) square([5.04, 4.2]);
    kt_ext(-190, -240) rotate(270) translate([33.4, 0]) circle(2.6, $fn=4);                                          // encoche de calage
}
module kt_vilo_repere() kt_ext(KT_X1-0.02, KT_X1-0.14) rotate(270) translate([20.4,-0.7]) square([2.6, 1.4]);

// ============================================================ 9. CONTEXTE : façade évidée, nez d'arbres
module kt_bloc2d() offset(r=6) offset(delta=-6) polygon([[-97,-70],[97,-70],[97,210.3],[-97,210.3]]);
module kt_culasse2d() offset(r=10) offset(delta=-10) polygon([[-98,205],[98,205],[98,340],[84,384],[-84,384],[-98,340]]);
module kt_facade_bloc() difference() {
    union() {
        kt_ext(KT_FB, KT_FB+7) kt_bloc2d();
        kt_ext(KT_FB, KT_FB+40) difference() { kt_bloc2d(); offset(delta=-5) kt_bloc2d(); }
        kt_ext(KT_FB, KT_FB+14, KT_WP) kt_pompe_bride2d();
        for (q=[KT_TN, KT_ID]) kt_rev(q, 48) polygon([[0,KT_FC],[17.6,KT_FC],[18,KT_FC+0.4],[19.5,KT_FB+2],[0,KT_FB+2]]);
        kt_rev([0,0], 80) polygon([[0,-203],[34,-203],[34.6,-202.4],[36,-195],[42,KT_FB],[42,KT_FB+2],[0,KT_FB+2]]);           // porte-joint
        for (v=KT_VB) hull() { kt_cyl(v[0], KT_XR+0.05, KT_FB+7, 7.5, 28); kt_cyl(v[1] + 1.2*(v[1]-v[0]), KT_FB+2, KT_FB+7, 9, 24); }
        kt_ext(-202.9, -205.4) rotate(270) polygon([[33.2,0],[39,-3],[39,3]]);
    }
    kt_cyl([0,0], -210, -150, 19.6, 60);  kt_cyl([0,0], -210, KT_FC+7.2, 27.05, 60);
    kt_cyl(KT_WP, -200, -150, 33.6, 72);
    for (a=KT_PA) kt_cyl(KT_WP + 38*[cos(a), sin(a)], -200, -150, 3, 16);
    for (q=[KT_TV, KT_ID]) kt_cyl(q, -210, -150, 4.05, 20);
    for (v=KT_VB) kt_cyl(v[0], -210, -150, 3, 16);
}
module kt_facade_culasse() difference() {
    intersection() {
        union() { kt_ext(KT_FC, KT_FC+7) kt_culasse2d(); kt_ext(KT_FC, KT_FC+50) difference() { kt_culasse2d(); offset(delta=-5) kt_culasse2d(); }
            for (q=KT_VR) kt_cyl(q, KT_FC, KT_FC+14, 7, 24); }
        translate([-300,-300,211.8]) cube([600,600,300]);
    }
    for (i=[3,4]) kt_cyl(kt_cc(i), -220, -150, 17.6, 60);
    for (q=KT_VR) kt_cyl(q, -220, -150, 3, 16);
    for (v=KT_VH) kt_cyl(v[0], -220, -150, 5.3, 20);
}
module kt_facade_joint() kt_ext(KT_FB+0.1, KT_FB+39.9) translate([-94, 210.32]) square([188, 1.46]);
module kt_bague_vilo() kt_rev([0,0], 90) polygon([[19.02,-201.6],[20,-203],[26.6,-203],[27,-202.6],[27,-196.4],[26.6,-196],[22,-196],[21.4,-199],[20.2,-199.4]]);
module kt_nez_vilo() difference() {
    kt_rev([0,0], 80) polygon([[0,-150],[19,-150],[19,-247.2],[18.2,-248],[7,-248],[7,-215],[0,-213]]);
    kt_ext(-249, -204) translate([-2.45, 15.5]) square([4.9, 6]);
}
module kt_clavette() kt_ext(-247.5, -204.5) translate([-2.4, 15.55]) square([4.8, 5.45]);
module kt_nez_aac() for (i=[3,4]) difference() {
    kt_rev(kt_cc(i), 64) polygon([[0,-150],[14,-150],[14,-196.3],[16.5,-196.4],[16.5,-198.6],[16.1,-199],[12,-199],[12,-221.4],[11.4,-222],[5.1,-222],[5.1,-186],[0,-184]]);
    kt_ext(-223, -209, kt_cc(i)) translate([-2, 9]) square([4, 6]);
}
