// Pont élévateur à double ciseaux, 3,5 t : formes communes à la fiche « Pont élévateur » et à la voiture de l'accueil.
// Repère du pont : X le long du véhicule, Y en travers, Z vers le haut, sol à z = 0, milieu du pont à l'origine. Unités : mm.
// Cotes recoupées sur deux notices : plateau 1 420 + 2 rallonges de 265 = 1 950 × 610, écart 800, replié 100 à 105, levée 1 900 à 1 950,
// pupitre 280 × 254 × 1 328. Cinématique calculée : à chaque hauteur H, les quatre bras gardent leur longueur.
PT_A = 1340;                                   // entraxe des bras
PT_L = 1420;  PT_W = 610;  PT_E = 800;  PT_R = 265;   // plateau, largeur, écart entre plateaux, rallonge
PT_YC = (PT_E + PT_W)/2;                       // axe de chaque chemin
PT_XL = -670; PT_ZB = 40; PT_DZ = 52;          // pivot fixe ; axe du bas ; axe du haut sous le plateau
PT_VC = 820;  PT_VR = 860;                     // corps de vérin ; bras de cliquet
function pt_hs(H) = (H - PT_DZ - PT_ZB)/2;                                     // hauteur d'un étage
function pt_sp(H) = sqrt(PT_A*PT_A - pt_hs(H)*pt_hs(H));                       // longueur au sol des ciseaux
function pt_xr(H) = PT_XL + pt_sp(H);
function pt_p1(H) = [PT_XL + 0.10*pt_sp(H), 0, PT_ZB + 0.10*pt_hs(H)];         // pied des vérins, sur le bras A du bas
function pt_p2(H) = [PT_XL + 0.80*pt_sp(H), 0, PT_ZB + 1.80*pt_hs(H)];         // tête des vérins, sur le bras A du haut
function pt_d(H) = norm(pt_p2(H) - pt_p1(H));
assert(pt_d(105) > PT_VC + 60, "vérin trop long pont replié");
assert(pt_d(1950) - pt_d(105) < PT_VC, "course plus longue que le corps du vérin");

function pf(n) = is_undef($leger) ? n : max(6, 2*floor(n*0.22));                // facettes : version légère pour l'accueil, où le pont est petit à l'écran
module pt_cotes(c=[-1, 1]) for (s=c) translate([0, s*PT_YC, 0]) children();    // -1 : chemin droit, 1 : chemin gauche
module pt_y(y, e) translate([0, y + e/2, 0]) rotate([90, 0, 0]) linear_extrude(e) children();   // profil dans le plan XZ, centré en y
module pt_axe(x, z, r, y0, y1, n=28) translate([x, y0, z]) rotate([-90, 0, 0]) cylinder(r=r, h=y1 - y0, $fn=n);
module pt_dalle(x, y, z, l, w, h, r=6) translate([x, y, z]) linear_extrude(h) offset(r, $fn=pf(12)) square([l - 2*r, w - 2*r], center=true);

// ---------------------------------------------------------------- bras : fer plat à bouts ronds, œil renforcé, allègements
module pt_bras1(p, q, y) {
    L = norm(q - p); a = atan2(q[1] - p[1], q[0] - p[0]);
    pt_y(y, 20) translate(p) rotate(a) difference() {
        union() { hull() { circle(34, $fn=pf(36)); translate([L, 0]) circle(34, $fn=pf(36)); } translate([L/2, 0]) circle(46, $fn=pf(40)); }
        for (x=[0, L/2, L]) translate([x, 0]) circle(19, $fn=pf(28));
        for (x=[0.26, 0.74]) hull() for (k=[-1, 1]) translate([L*x + k*70, 0]) circle(13, $fn=pf(20));
    }
}
module pt_bras(H, etage) {                                                     // étage 0 : bas, 1 : haut
    hs = pt_hs(H); xr = pt_xr(H); z0 = PT_ZB + etage*hs;
    for (s=[-1, 1]) { pt_bras1([PT_XL, z0], [xr, z0 + hs], s*(etage ? 205 : 255)); pt_bras1([xr, z0], [PT_XL, z0 + hs], s*(etage ? 180 : 230)); }
}
module pt_hachures(H) {                                                        // bandes jaunes de sécurité sur les bras extérieurs
    hs = pt_hs(H); xr = pt_xr(H); a = atan2(hs, xr - PT_XL);
    for (s=[-1, 1]) pt_y(s*265.6, 1.4) translate([PT_XL, PT_ZB]) rotate(a) intersection() {
        for (x=[0:9]) translate([PT_A*0.5 + 130 + x*42, 0]) polygon([[0, -40], [20, -40], [44, 40], [24, 40]]);
        difference() { translate([PT_A*0.5 + 120, -27]) square([420, 54]); hull() for (k=[-1, 1]) translate([PT_A*0.74 + k*70, 0]) circle(16, $fn=pf(20)); } }
}
// ---------------------------------------------------------------- axes, bagues, patins
module pt_axes(H) {
    hs = pt_hs(H); xr = pt_xr(H); xm = (PT_XL + xr)/2;
    pt_axe(PT_XL, PT_ZB, 18.4, -289, 289); pt_axe(xr, PT_ZB, 18.4, -256, 256);
    pt_axe(PT_XL, PT_ZB + hs, 18.4, -246, 246); pt_axe(xr, PT_ZB + hs, 18.4, -271, 271);
    pt_axe(PT_XL, PT_ZB + 2*hs, 18.4, -289, 289); pt_axe(xr, PT_ZB + 2*hs, 18.4, -256, 256);
    for (s=[-1, 1]) { pt_axe(xm, PT_ZB + hs/2, 18.4, min(s*214, s*274), max(s*214, s*274)); pt_axe(xm, PT_ZB + 1.5*hs, 18.4, min(s*164, s*224), max(s*164, s*224)); }
}
module pt_bagues(H) {                                                          // bagues autolubrifiantes à collerette, une par œil des pivots centraux et du milieu
    hs = pt_hs(H); xr = pt_xr(H); xm = (PT_XL + xr)/2;
    module b(x, z, y) for (k=[y - 12.4, y + 10.1]) translate([x, k, z]) rotate([-90, 0, 0]) difference() { cylinder(r=27, h=2.3, $fn=pf(32)); translate([0, 0, -1]) cylinder(r=18.5, h=5, $fn=pf(28)); }
    for (s=[-1, 1]) { for (y=[255, 230]) b(xm, PT_ZB + hs/2, s*y); for (y=[205, 180]) b(xm, PT_ZB + 1.5*hs, s*y); }
}
module pt_patins(H, haut) { xr = pt_xr(H); z = haut ? H - PT_DZ : PT_ZB;       // blocs coulissants, sur les rails du châssis et du plateau
    for (s=[-1, 1]) difference() { translate([xr, s*(haut ? 235 : 200), z]) rbox_v([74, 26, 55.6], 6); pt_axe(xr, z, 18.5, -300, 300); } }

// ---------------------------------------------------------------- châssis au sol et plateau
module pt_chape(z0, z1, zc) for (s=[-1, 1]) for (y=[280]) pt_y(s*y, 12) translate([PT_XL, 0]) difference() { hull() { translate([-36, min(z0, z1)]) square([72, 1]); translate([-36, max(z0, z1) - 1]) square([72, 1]); } translate([0, zc]) circle(18.5, $fn=pf(28)); }
module pt_chassis() {
    for (x=[-1, 1]) difference() { pt_dalle(x*(PT_L/2 - 62), 0, 0, 124, PT_W, 10, 8); for (s=[-1, 1], k=[-1, 1]) translate([x*(PT_L/2 - 62) + k*38, s*285, -1]) cylinder(r=9, h=12, $fn=pf(24)); }
    for (s=[-1, 1]) { pt_dalle(0, s*200, 0, PT_L - 200, 60, 12, 3); translate([0, s*297, 0]) translate([-PT_L/2 + 20, -4, 0]) cube([PT_L - 40, 8, 42]); }
    intersection() { pt_chape(0, 74, PT_ZB); translate([-PT_L, -290, 0]) cube([PT_L, 580, 80]); }
}
module pt_chevilles() for (x=[-1, 1], s=[-1, 1], k=[-1, 1]) translate([x*(PT_L/2 - 62) + k*38, s*285, 0]) {   // chevilles mécaniques M16
    translate([0, 0, -110]) cylinder(r=8, h=132, $fn=pf(20)); translate([0, 0, -104]) cylinder(r1=8.8, r2=8.8, h=40, $fn=pf(20)); translate([0, 0, 10]) cylinder(r=16, h=3, $fn=pf(28)); translate([0, 0, 13]) hex(24, 9); }
module pt_plateau(H) {
    difference() { pt_dalle(0, 0, H - 8, PT_L, PT_W, 8, 5); }
    for (s=[-1, 1]) { translate([-PT_L/2 + 4, s*301 - 4, H - 92]) cube([PT_L - 8, 8, 86]); pt_dalle(0, s*235, H - 24, PT_L - 120, 60, 17, 2); }
    for (x=[-1, 1]) translate([x*(PT_L/2 - 8) - 4, -300, H - 60]) cube([8, 600, 54]);
    pt_chape(H - 90, H - 7, H - PT_DZ);
}
module pt_larmes(H, l=PT_L, w=PT_W, x0=0) translate([x0, 0, H - 0.05]) linear_extrude(1.6)               // relief de tôle larmée : une seule extrusion, fabriquée à part (rapide)
    for (i=[0:floor((l - 30)/44)], j=[0:floor((w - 30)/44)]) translate([-l/2 + 27 + i*44, -w/2 + 26 + j*44]) rotate((i + j)%2 ? 45 : -45) scale([1, 0.26]) circle(15, $fn=pf(8));
module pt_rallonge(H, x) translate([x*(PT_L/2 + 3), 0, 0]) mirror([x < 0 ? 1 : 0, 0, 0]) {   // relevée à plat : prolonge le plateau ; baissée : rampe d'accès
    translate([0, 0, H]) rotate([0, 0, 0]) { pt_dalle(PT_R/2, 0, -8, PT_R - 4, PT_W, 8, 5); for (s=[-1, 0, 1]) translate([12, s*270 - 4, -34]) cube([PT_R - 60, 8, 27]); }
    for (s=[-1, 1]) pt_axe(3, H - 16, 7, s*200 - 55, s*200 + 55, 20);
}
module pt_tampons(H, h=60, xs=[-640, 640], y=0, l=[130, 110]) for (x=xs) translate([x, y, H]) difference() {   // cales caoutchouc rainurées
    hull() { rbox_v([l[0], l[1], 2], 10); translate([0, 0, 1]) linear_extrude(h - 7) offset(8, $fn=pf(16)) square([l[0] - 16, l[1] - 16], center=true); translate([0, 0, h - 1]) linear_extrude(1) offset(5, $fn=pf(16)) square([l[0] - 24, l[1] - 24], center=true); }
    for (k=[-2:2]) translate([k*20, 0, h]) cube([6, 200, 8], center=true);
}
// ---------------------------------------------------------------- vérins et crémaillère : repère le long du vérin (z), n = vers le haut
module pt_long(H) between(pt_p1(H), pt_p2(H)) children();
module pt_traverses(H) { p = pt_p1(H); q = pt_p2(H); pt_axe(p[0], p[2], 22, -245, 245, 32); pt_axe(q[0], q[2], 22, -195, 195, 32); }
module pt_oeil(r=36, e=46) rotate([90, 0, 0]) translate([0, 0, -e/2]) difference() { cylinder(r=r, h=e, $fn=pf(40)); translate([0, 0, -1]) cylinder(r=22.2, h=e + 2, $fn=pf(32)); }
module pt_verin_corps(H, ys=[-70, 70]) for (y=ys) pt_long(H) translate([0, y, 0]) {
    pt_oeil(); difference() { translate([0, 0, 24]) cylinder(r=43, h=PT_VC - 24, $fn=pf(56)); rotate([90, 0, 0]) translate([0, 0, -30]) cylinder(r=22.2, h=60, $fn=pf(32)); }
    translate([0, 0, PT_VC - 60]) rcyl(48, 60, 3, 56); translate([0, 0, 40]) rcyl(47, 26, 3, 56);
    for (z=[70, PT_VC - 84]) translate([-40, 0, z]) rotate([0, -90, 0]) cylinder(r=13, h=18, $fn=pf(24));      // orifices
}
module pt_verin_tige(H, ys=[-70, 70]) for (y=ys) pt_long(H) translate([0, y, 0]) { d = pt_d(H); translate([0, 0, PT_VC - 40]) cylinder(r=23, h=d - PT_VC + 18, $fn=pf(44)); }
module pt_verin_tete(H, ys=[-70, 70]) for (y=ys) pt_long(H) translate([0, y, pt_d(H)]) { pt_oeil(34, 44); translate([0, 0, -62]) difference() { cylinder(r=29, h=36, $fn=pf(40)); } }
PT_PAS = 40;
module pt_cremaillere(H, y=134) { d = pt_d(H); f = (d - PT_VR) - PT_PAS*floor((d - PT_VR)/PT_PAS);
    pt_long(H) mirror([1, 0, 0]) translate([0, y, 0]) { pt_oeil(33, 30);
        for (z=[190, 640]) translate([-22, -30, z]) cube([26, 20, 60]);                                       // pattes sur le corps du vérin
        rotate([90, 0, 0]) translate([0, 0, -13]) linear_extrude(26) {                                      // x du profil = vers le haut du pont, y = le long
            translate([-26, 26]) square([18, PT_VC + 74]);
            for (k=[2:21]) translate([0, f + k*PT_PAS]) polygon([[-9, 0], [6, 0], [6, -8], [-9, -32]]); } }   // face plate vers le haut : le bras y prend appui
}
module pt_cliquet(H, y=134) { d = pt_d(H);
    pt_long(H) mirror([1, 0, 0]) translate([0, y, d]) { pt_oeil(31, 28);
        rotate([90, 0, 0]) translate([0, 0, -11]) linear_extrude(22) union() { translate([10, -PT_VR]) square([30, PT_VR - 24]); polygon([[-5.5, -PT_VR + 1], [-5.5, -PT_VR + 9], [11, -PT_VR + 26], [11, -PT_VR + 1]]); } } }
module pt_verin_air(H, y=134) { d = pt_d(H); pt_long(H) mirror([1, 0, 0]) translate([0, y, d]) {        // petit vérin pneumatique, porté par une équerre sur l'axe de tête : il soulève le cliquet
    rotate([90, 0, 0]) translate([0, 0, -32]) linear_extrude(8) difference() { hull() { circle(30, $fn=pf(36)); translate([110, -300]) circle(26, $fn=pf(28)); } circle(22.2, $fn=pf(32)); }
    translate([66, 6, -300]) rotate([0, 90, 0]) { rcyl(15, 84, 2, 32); translate([0, 0, -18]) cylinder(r=5, h=20, $fn=pf(16)); translate([0, 0, 82]) cylinder(r=5, h=14, $fn=pf(16)); }
    translate([40, -4, -311]) cube([10, 20, 22]); translate([100, 6, -314]) cube([14, 22, 28]); } }

// ---------------------------------------------------------------- pupitre et centrale
PT_PX = -540;  PT_PY = -(PT_YC + PT_W/2 + 1010 + 140);                               // pupitre à 1 010 mm du plateau droit
module pt_pup() translate([PT_PX - 127, PT_PY, 0]) rotate(90) children();   // façade vers -X : l'opérateur se tient hors de la zone de levage
module pt_armoire() pt_pup() difference() {
    union() { pt_dalle(0, -127, 30, 280, 254, 880, 10); pt_dalle(0, -127, 910, 264, 232, 418, 14); }
    translate([-130, -118, 60]) cube([260, 140, 800]); translate([-124, -240, 60]) cube([248, 130, 800]);
    for (k=[0:6]) translate([-150, -190, 170 + k*22]) cube([300, 90, 8]);
}
module pt_porte() pt_pup() { translate([0, 3, 460]) rotate([90, 0, 0]) translate([0, 0, 0]) linear_extrude(4) offset(6, $fn=pf(12)) square([250, 786], center=true); translate([96, 6, 470]) rotate([-90, 0, 0]) cylinder(r=10, h=8, $fn=pf(24)); }
module pt_socle() pt_pup() pt_dalle(0, -127, 0, 262, 236, 32, 8);
module pt_facade() pt_pup() translate([0, -10, 1120]) rotate([-90, 0, 0]) translate([0, 0, -2]) linear_extrude(6) offset(10, $fn=pf(16)) square([214, 350], center=true);
module pt_bouton(x, z, r=13, h=12) pt_pup() translate([x, -4, z]) rotate([-90, 0, 0]) { rcyl(r, h, 2, 32); }
module pt_boutons_noirs() { for (x=[-55, 0, 55]) pt_bouton(x, 1080, 17, 7); pt_bouton(-58, 1170, 24, 12); pt_pup() translate([0, -4, 1262]) rotate([-90, 0, 0]) linear_extrude(5) offset(5, $fn=pf(12)) square([170, 44], center=true); }
module pt_bouton_vert() for (x=[-55, 0]) pt_bouton(x, 1080, 12, 14);
module pt_bouton_jaune() { pt_bouton(58, 1170, 31, 6); pt_bouton(55, 1080, 12, 14); }
module pt_bouton_rouge() { pt_bouton(58, 1170, 20, 30); pt_pup() translate([-58, 8, 1170]) rotate([-90, 0, 0]) linear_extrude(16) square([14, 40], center=true); }
module pt_afficheur() pt_pup() translate([0, 1, 1262]) rotate([-90, 0, 0]) linear_extrude(1) for (x=[-54, -18, 18, 54]) translate([x, 0]) offset(2, $fn=pf(8)) square([20, 20], center=true);
module pt_reservoir() pt_pup() { pt_dalle(0, -128, 92, 216, 196, 240, 14); for (x=[-1, 1]) translate([x*60, -128, 64]) cylinder(r=15, h=30, $fn=pf(24)); }
module pt_moteur() pt_pup() translate([-20, -132, 372]) { cylinder(r=74, h=226, $fn=pf(56)); for (a=[0:15:345]) rotate(a) translate([72, -2, 8]) cube([12, 4, 206]); translate([0, 0, 226]) rcyl(78, 34, 6, 56); translate([66, -34, 90]) cube([34, 68, 86]); }
module pt_pompe() pt_pup() { translate([-20, -132, 331]) cylinder(r=60, h=42, $fn=pf(48)); translate([28, -76, 331]) translate([0, -18, 0]) cube([72, 54, 74]); translate([64, -58, 404]) cylinder(r=15, h=54, $fn=pf(28)); translate([-88, -56, 332]) cylinder(r=17, h=26, $fn=pf(28)); }
module pt_manometre() pt_pup() { translate([64, -36, 374]) rotate([-90, 0, 0]) { cylinder(r=7, h=14, $fn=pf(20)); translate([0, 0, 12]) rcyl(25, 16, 3, 40); } }
// ---------------------------------------------------------------- flexibles et leur protection au sol
module pt_goulotte() { xx = PT_PX; pr = [[-62, 0], [62, 0], [30, 24], [-30, 24]]; ri = [[-24, -1], [24, -1], [20, 15], [-20, 15]];
    for (q=[[PT_PY + 142, -(PT_YC + PT_W/2) - 4], [-PT_E/2 + 4, PT_E/2 - 4]]) translate([xx, q[1], 0]) rotate([90, 0, 0]) linear_extrude(q[1] - q[0]) difference() { polygon(pr); polygon(ri); } }
function pt_arc(p, q, r, n=10) = [for (i=[0:n]) let(t=i/n) (1-t)*(1-t)*p + 2*t*(1-t)*r + t*t*q];
module pt_flexibles(H, n=12) { p = pt_p1(H);
    for (s=[-1, 1], k=[-1, 1]) let(yc = s*PT_YC, y0 = yc - PT_W/2 - 6, o = [p[0], yc + k*70, p[2]] + 70*(pt_p2(H) - pt_p1(H))/pt_d(H) + 56*[-(pt_p2(H) - pt_p1(H))[2], 0, (pt_p2(H) - pt_p1(H))[0]]/pt_d(H),
        a = [PT_PX + k*9, y0, 8], b = [PT_PX + k*9, yc - 120, 26])
        pipe(concat([[PT_PX + k*9, s < 0 ? PT_PY + 60 : -PT_E/2, 8], a], [b], pt_arc([PT_PX + k*9, yc + k*70 - 60, 30], o, [PT_PX - 40, yc + k*70, o[2] + 60], 8)), 6.5, n);
}
// ---------------------------------------------------------------- réglage et sécurité
module pt_cellules(H) for (s=[-1, 1]) translate([PT_L/2 - 90, s*(PT_E/2 + 4), H - 60]) { rbox([52, 12, 34], 4); translate([0, -s*8, 0]) rotate([90, 0, 0]) translate([0, 0, -3]) cylinder(r=8, h=6, $fn=pf(24)); }   // cellule photoélectrique : compare la hauteur des deux plateaux
module pt_fin_course() translate([PT_XL + 190, -PT_YC - 268, 12]) { translate([-20, -10, 0]) cube([40, 20, 52]); translate([0, 0, 52]) { cylinder(r=5, h=12, $fn=pf(16)); translate([-4, -4, 8]) cube([52, 8, 5]); translate([46, 5, 11]) rotate([90, 0, 0]) cylinder(r=9, h=10, $fn=pf(24)); } }
// ---------------------------------------------------------------- accessoire : traverses pour châssis séparé
module pt_traverse(H, x) { translate([x, 0, H + 26]) { difference() { rbox_v([70, 1500, 50], 6); translate([0, 0, 0]) cube([60, 1600, 40], center=true); }
    for (s=[-1, 1]) translate([0, s*560, 24]) { translate([-42, -60, 0]) cube([84, 120, 8]); translate([0, 0, 8]) cylinder(r=17, h=70, $fn=pf(32)); } } }
module pt_traverse_tampons(H, x) for (s=[-1, 1]) translate([x, s*560, H + 128]) rcyl(46, 18, 4, 44);

// ================================================================ accueil : même pont, sous la berline. Repère véhicule ; le sol de l'atelier est à z = -PONT_LEVE.
PONT_LEVE = 950;                               // hauteur dont la voiture est levée
PONT_HT = 126;                                 // dessus du plateau dans le repère de la voiture (bas de caisse 186, tampon 60)
module pont_place($leger=true) translate([-1386, 0, -PONT_LEVE]) mirror([1, 0, 0]) children();
PONT_H = PONT_LEVE + PONT_HT;
module pont_plateaux() pont_place() pt_cotes() { pt_plateau(PONT_H); for (x=[-1, 1]) pt_rallonge(PONT_H, x); }
module pont_bras() pont_place() pt_cotes() for (e=[0, 1]) pt_bras(PONT_H, e);
module pont_hachures() pont_place() pt_cotes() pt_hachures(PONT_H);
module pont_axes() pont_place() { pt_cotes() { pt_axes(PONT_H); pt_traverses(PONT_H); pt_verin_tige(PONT_H); } }
module pont_sombre() pont_place() { pt_cotes() { pt_chassis(); pt_verin_corps(PONT_H); pt_verin_tete(PONT_H); } pt_goulotte(); pt_socle(); pt_facade(); }
module pont_tampons() pont_place() for (s=[-1, 1]) translate([0, s*812, 0]) pt_tampons(PONT_H, 60, [-655, 655]);
module pont_pupitre() pont_place() { pt_armoire(); pt_porte(); }
module pont_boutons_noirs() pont_place() pt_boutons_noirs();
module pont_boutons_jaunes() pont_place() { pt_bouton_jaune(); pt_bouton_vert(); }
module pont_bouton_rouge() pont_place() pt_bouton_rouge();
module pont_afficheur() pont_place() pt_afficheur();
