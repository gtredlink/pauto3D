// Thème TRAIN AVANT — berline compacte traction : McPherson, triangles inférieurs, barre stabilisatrice, berceau.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au sol, à l'aplomb de l'essieu avant.
// Modules écrits côté gauche ; ta_d() donne le côté droit. Jambe et pivot : géométrie de jambe_avant.scad (préfixe ja_).
// Triangle, berceau, barre et pivot allégé : outils/train_avant_formes.py (mêmes cotes que ci-dessous). Préfixe ta_ partout.
include <jambe_avant.scad>
include <train_avant_formes.scad>

TA_AV      = [45, 390, 195];     // silent-bloc avant du triangle, axe X
TA_AR      = [-285, 372, 188];   // silent-bloc arrière du triangle, axe vertical, vissé par le dessous
TA_ROT     = JA_ROTULE;          // axe de la rotule inférieure (X, Y)
TA_CAISSE  = [[150,392,282], [-405,392,264]];   // fixations du berceau : X, Y, dessus du fourreau
TA_BARRE   = [-322, 290];        // axe de la partie droite de la barre (X, Z), Ø 22
TA_PAL     = [300, 269];         // paliers de barre : Y, assise sur le berceau
TA_BIEL_H  = [JA_BIEL[0], JA_BIEL[1], JA_BIEL_ZP];   // rotule haute de biellette, repère de jambe
TA_BIEL_B  = [-88, 550, 300];    // rotule basse de biellette
// repères pour la vue « direction »
TA_CREM    = [-162, 345];        // axe de crémaillère conseillé (X, Z), parallèle à Y
TA_CREM_FIX = [-190, 170, 292];  // bossages du berceau, taraudés M12 (symétriques en Y)
TA_TRANS_R = 50;                 // rayon laissé libre autour de la transmission (axe X 0, Z 316)
assert(WR - TA_TRANS_R > 258, "berceau trop haut sous la transmission");
assert(-TA_BIEL_B[0] - 13 > TA_TRANS_R, "biellette dans la transmission");

module ta_d() { $leger = true; mirror([0,1,0]) children(); }     // côté droit, resté monté : filets et facettes réduits
$leger = false;
module ta_tour(P, fn=64) ja_tour(P, $leger ? max(20, 4*round(fn*0.14)) : fn);
function ta_filet(r, z0, z1, pas=3) = $leger ? [[r,z0],[r,z1]] : ja_filet(r, z0, z1, pas);
module ta_roue(y=0) translate([0,y,WR]) rotate([-90,0,0]) children();      // z local = Y véhicule
function ta_arc(r0, z0, r, a0, a1, n=8) = [for (i=[0:n]) let(a=a0+(a1-a0)*i/n) [r0+r*cos(a), z0+r*sin(a)]];
// vis à embase : tige vers +Z depuis z=0, tête du côté -Z
module ta_vis(d, l, s, h, re) {
    ta_tour(concat([[0,l],[d/2-0.9,l],[d/2,l-1]], ($leger ? [] : [for (z=[l-1:-3:l*0.74]) each [[d/2,z],[d/2-0.6,z-1]]]), [[d/2,l*0.5],[d/2,0.01],[re,0],[re,-1],[re-1.5,-2.2],[0,-2.4]]), 22);
    difference() { translate([0,0,-1.5]) mirror([0,0,1]) ta_six(s, h-1.5); if (!$leger) translate([0,0,-h-1]) ta_tour([[0,0],[s*0.33,0],[s*0.28,1.8],[0,1.8]], 32); }
}
module ta_six(s, h) intersection() { hex(s, h); ta_tour([[0,0],[s*0.62,0],[s*0.62,h-1.3],[s*0.475,h],[0,h]], 30); }
module ta_ecrou(d, s, h, re) difference() {
    union() { ta_tour([[0,0],[re,0],[re,1],[re-1.5,2.2],[0,2.6]], 48); translate([0,0,1.5]) ta_six(s, h-3); ta_tour([[0,h-3],[s*0.43,h-3],[s*0.43,h-0.8],[s*0.38,h],[0,h]], 40); }
    translate([0,0,-1]) cylinder(d=d+0.1, h=h+2, $fn=32);
}

// ============================================================ BERCEAU
module ta_berceau() ta_m_berceau();
module ta_vis_av() {
    ja_suivant_x(77.8, TA_AV[1], TA_AV[2]) mirror([0,0,1]) ta_vis(12, 84, 16, 9, 13);          // vis avant : tête devant
    ja_suivant_x(12.2, TA_AV[1], TA_AV[2]) mirror([0,0,1]) ta_ecrou(12, 18, 12, 12.5);
}
module ta_vis_ar()
    translate([TA_AR[0],TA_AR[1],160]) { ta_vis(12, 81, 16, 9, 14); ta_tour([[6.4,0.05],[19,0.05],[19.5,0.6],[19.5,2.4],[19,2.9],[6.4,2.9]], 48); }
module ta_vis_caisse() for (m=TA_CAISSE) translate([m[0],m[1],m[2]-53]) {
    ta_vis(12, 108, 18, 10, 15); ta_tour([[6.4,0.05],[24,0.05],[25,1],[25,2.6],[24.4,3.2],[6.4,3.2]], 56);
}

// ============================================================ SILENT-BLOCS DE BERCEAU (axe vertical)
module ta_sbb_metal() for (m=TA_CAISSE) translate(m) {
    ta_tour([[28.6,-44],[30,-44],[30,2.4],[28.6,2.4]], 72);
    ta_tour([[6.6,-49.6],[13,-49.6],[13,14],[24,14],[24.6,14.6],[24.6,16],[24,16.6],[6.6,16.6]], 56);
}
module ta_sbb_caoutchouc() for (m=TA_CAISSE) translate(m) difference() {
    ta_tour([[13,-47],[17,-47],[21,-43],[28.5,-43],[28.5,2.5],[30,2.5],[30,0.2],[34,0.2],[35,1.2],[35,5.5],[33.5,8],[27,10],[24.5,13.8],[13,13.8]], 60);
    for (s=[0,180]) rotate(s) translate([0,0,-60]) linear_extrude(height=62) offset(r=2, $fn=12) arc2d(18.6, 24, -52, 52, $leger ? 6 : 9);
}

// ============================================================ TRIANGLE
module ta_triangle() ta_m_triangle();

// ============================================================ SILENT-BLOCS DE TRIANGLE
module ta_sb_av_metal() ja_suivant_x(TA_AV[0]-28, TA_AV[1], TA_AV[2]) {
    ta_tour([[6.4,0],[11.2,0],[12,0.8],[12,55.2],[11.2,56],[6.4,56]], 56); ta_tour([[23.4,7],[24.3,6.2],[25,7],[25,49],[24.3,49.8],[23.4,49]], 72);
}
module ta_sb_av_caoutchouc() ja_suivant_x(TA_AV[0]-28, TA_AV[1], TA_AV[2])
    ta_tour([[12,2.6],[15,1.6],[26,1.6],[28,3],[28,5],[27,5.9],[24,5.9],[23.3,7],[23.3,47],[20.5,48.6],[17,49.6],[14.5,53],[12,54]], 72);
module ta_sb_ar_metal() translate([TA_AR[0],TA_AR[1],0]) {
    ta_tour([[6.6,163],[12.2,163],[13,163.8],[13,212.7],[12.2,213.5],[6.6,213.5]], 56); ta_tour([[33.4,169.6],[34.2,168.8],[35,169.6],[35,206.6],[34.2,207.4],[33.4,206.6]], 84);
}
module ta_sb_ar_caoutchouc() translate([TA_AR[0],TA_AR[1],0]) difference() {
    ta_tour([[13,166],[17,166],[19.5,169.5],[23,171.5],[28,170],[33.3,170],[33.3,206],[28,206],[23,204.5],[19.5,207],[17,210],[13,210]], 84);
    for (s=[90,270]) rotate(s) translate([0,0,150]) linear_extrude(height=80) offset(r=2.2, $fn=20) arc2d(20.5, 26.5, -46, 46, $leger ? 6 : 11);      // évidements, côté roue et côté berceau
}

// ============================================================ ROTULE INFÉRIEURE : platine à trois vis posée sur le triangle, queue pincée dans le pivot
module ta_rot3() for (a=[90,210,330]) rotate(a) translate([28,0,0]) children();
module ta_rotule_boitier() translate([TA_ROT[0],TA_ROT[1],0]) difference() {
    union() {
        ta_tour(concat([[0,121],[13,121],[13.6,122.4]], ta_arc(17,126.5,4,-75,0,6), [[21,150.1],[21,159],[20.2,160.4],[18.6,160.4],[18.6,163.4],[14,163.4],[14,158],[0,158]]), 72);
        translate([0,0,150.05]) linear_extrude(height=4) offset(r=-9, $fn=48) offset(r=9, $fn=48) { circle(24.5, $fn=72); ta_rot3() circle(9.6, $fn=48); }
    }
    ta_rot3() translate([0,0,140]) cylinder(r=5.15, h=20, $fn=28);
}
module ta_rotule_queue() translate([TA_ROT[0],TA_ROT[1],0])      // col conique, partie pincée Ø 16 à gorge
    ta_tour(concat([[0,157.9],[12,157.9]], [[10,161],[8.6,164],[9.6,177],[10.4,180.6],[10.4,181.6],[8.05,181.8],[8.05,198.2]], [for (a=[-75:15:75]) [9.9-4.6*cos(a), 204.9+6*sin(a)]], [[8.05,212],[8.05,226],[7,227.6],[0,227.6]]), 48);
module ta_rotule_soufflet() translate([TA_ROT[0],TA_ROT[1],0])
    ta_tour([[18.8,160.5],[20.4,160.5],[21,162.2],[23.4,164.4],[23.8,167],[22,169.4],[18.2,171.2],[17.6,172.6],[18.4,174.4],[16.6,176.8],[12.6,178.4],[12,180.6],[10.45,180.6],[9.62,177],[12,176.2],[15.4,174.2],[15.8,172.4],[16.6,170],[20.4,168],[21.8,166],[20.4,164.6],[18.8,163.2]], 72);
module ta_rotule_joncs() translate([TA_ROT[0],TA_ROT[1],0]) for (c=[[20.9,161.4],[12.6,179.6]]) ta_tour([for (a=[0:60:300]) [c[0]+0.75*cos(a), c[1]+0.75*sin(a)]], 48);     // joncs de maintien du soufflet
module ta_rotule_vis() {
    translate([TA_ROT[0],TA_ROT[1],0]) ta_rot3() { translate([0,0,154.1]) mirror([0,0,1]) ta_vis(10, 25, 13, 7, 8.4); translate([0,0,140.95]) mirror([0,0,1]) ta_ecrou(10, 14, 9, 8.4); }
}
module ta_pince()
    ja_suivant_x(TA_ROT[0]-21.9, JA_PINCE[0], JA_PINCE[1]) { ta_vis(10, 55, 14, 8, 10); translate([0,0,43.8]) ta_ecrou(10, 15, 9.5, 9.8); }     // vis de pincement

// ============================================================ PIVOT
module ta_pivot() { if ($leger) ta_m_pivot_droit(); else ta_m_pivot_leger(); }
module ta_anneau(r0, r1, h) ta_tour([[r0,0],[r1,0],[r1,h],[r0,h]], 72);
module ta_pivot_usine() {
    ja_suivant_y(0, 679.8, WR) ta_anneau(42, 42.25, 41); ja_suivant_y(0, 724.4, WR) ta_anneau(39.1, 48.4, 0.2);
    for (s=[-1,1]) ja_suivant_y(JA_ETRIER[0], 662.9, WR+s*JA_ETRIER[2]) ta_anneau(6.7, 12.6, 0.25);
    for (z=[333.9, 361.85]) translate([JA_DIR[0],JA_DIR[1],z]) ta_anneau(9.4, 13, 0.25);
}

// ============================================================ ROULEMENT DE ROUE (45 x 84 x 41, deux rangées), CIRCLIP
module ta_roulement_bagues() ta_roue() {
    ta_tour([[38.6,680.2],[41.2,680.2],[42,681],[42,719.9],[41.2,720.7],[38.6,720.7]], 108);
    ta_tour([[22.55,681],[23.2,680.2],[28.2,680.2],[28.2,720.7],[23.2,720.7],[22.55,719.9]], 84);
}
module ta_roulement_joints() ta_roue() for (s=[0,1]) translate([0,0,s*1400.9]) mirror([0,0,s])
    ta_tour([[28.25,681],[30,680.6],[31,681.6],[35.4,681.6],[36.4,680.7],[38.55,680.7],[38.55,684],[28.25,684]], 84);
module ta_circlip() ta_roue(677.7) linear_extrude(height=1.7) difference() {
    union() { difference() { circle(43.7, $fn=108); translate([0,-0.7]) circle(39.9, $fn=96); } for (s=[-1,1]) rotate(90+s*13) translate([39,0]) circle(3.9, $fn=28); }
    polygon([[0,0],[60*cos(98),60*sin(98)],[60*cos(82),60*sin(82)]]);
    for (s=[-1,1]) rotate(90+s*13) translate([38.6,0]) circle(1.3, $fn=20);
}

// ============================================================ MOYEU DE ROUE (5 x 108, centrage Ø 65, goujons emmanchés)
module ta_moyeu_corps() ta_roue() difference() {
    union() {
        ta_tour(concat([[0,682],[21.6,682],[22.5,683.5],[22.5,720.75],[28.6,720.75],[29.6,722]], [[29.8,726]], ta_arc(38,729,8.5,180,90,8), [[60,737.5],[60,740],[0,740]]), 96);
        translate([0,0,737.5]) linear_extrude(height=12.5) difference() {
            offset(r=-16, $fn=48) offset(r=16, $fn=48) { circle(47, $fn=72); for (k=[0:4]) rotate(k*72+18) translate([54,0]) circle(12.8, $fn=36); }
            rotate(54) translate([54,0]) circle(4, $fn=24); }
        ta_tour([[24,749],[34.5,749],[34.5,750],[32.6,750.4],[32.4,751],[32.4,757],[31.2,758.6],[29,759],[27,759],[24,757]], 96);
    }
    translate([0,0,730]) for (k=[0:4]) rotate(k*72+18) translate([54,0,0]) { cylinder(r=6.4, h=30, $fn=$leger ? 12 : 24); if (!$leger) translate([0,0,-10]) cylinder(r=10.6, h=17.4, $fn=32); }
    translate([0,0,740]) cylinder(r=26.5, h=30, $fn=84);
    translate([0,0,670]) linear_extrude(height=80) if ($leger) circle(14, $fn=40); else ta_cannelures2d();
}
module ta_cannelures2d(n=23) polygon([for (i=[0:n-1], q=[[-0.32,13.1],[-0.12,14.5],[0.12,14.5],[0.32,13.1]]) let(a=(i+q[0])*360/n) [q[1]*cos(a), q[1]*sin(a)]]);
module ta_moyeu_goujons() ta_roue(737.4) for (k=[0:4]) rotate(k*72+18) translate([54,0,0])
    ta_tour(concat([[0,-4],[8.6,-4],[9.4,-3.2],[9.4,0],[6.35,0],[6.35,12.4],[5.9,13]], ta_filet(6, 14, 36, 3.5), [[5,37.4],[4.2,40.5],[0,40.5]]), 24);

// ============================================================ ÉCROU DE TRANSMISSION (M24 x 1,5, six pans de 32, collerette à sertir)
module ta_ecrou_trans() ta_roue(740.05) difference() {
    union() { ta_tour([[0,0],[21.5,0],[22.3,0.8],[22.3,2.6],[20,4.4],[0,5]], 84); translate([0,0,3]) ja_six(32, 15, 1.3); ta_tour([[0,16],[14.2,16],[14.2,21.6],[13.6,22.2],[0,22.2]], 72); }
    ta_tour(concat([[0,-1],[12.9,-1],[12,1]], [for (i=[0:1:($leger ? -1 : 6)]) each [[11.2,1.4+i*3],[12,2.9+i*3]]], [[12.4,22.3],[12.4,24],[0,24]]), 60);
}

// ============================================================ BIELLETTE DE BARRE STABILISATRICE (deux rotules M12)
module ta_br(p) ja_suivant_y(p[0], p[1], p[2]) children();
module ta_biel_boitier() ta_tour([[0,-9.4],[8.5,-9.4],[10,-8.6],[11.4,-7.4],[12.6,-4],[12.6,5],[13.4,5.6],[13.4,7.2],[12.6,7.8],[0,7.8]], 56);
module ta_biel_goujon(e) {
    ta_tour(concat([[0,7],[5.4,7],[5.4,13],[9.6,13.4],[9.6,15.4],[6,15.5],[6,18]], ta_filet(6, 18, 34), [[5.2,35],[0,35]]), 36); translate([0,0,15.5+e]) ta_ecrou(12, 18, 11, 12); }
module ta_biel_soufflet() ta_tour([[12.4,7.85],[12.9,8.6],[12.6,10.2],[10,11.8],[7.4,12.9],[5.45,12.9],[5.45,7.85]], 48);
module ta_aux_rotules() { ja_axe() ta_br(TA_BIEL_H) children(0); ta_br(TA_BIEL_B) children(1); }
module ta_biellette_metal() {
    ta_aux_rotules() { ta_biel_boitier(); ta_biel_boitier(); }
    a = ja_pt(TA_BIEL_H); u = (TA_BIEL_B-a)/vlen(TA_BIEL_B-a); rod(a+u*12, TA_BIEL_B-u*12, 5.5, fn=36);
    between(a+u*11.6, TA_BIEL_B) cylinder(r1=8, r2=5.5, h=9, $fn=36); between(TA_BIEL_B-u*11.6, a) cylinder(r1=8, r2=5.5, h=9, $fn=36);
}
module ta_biellette_goujons() ta_aux_rotules() { ta_biel_goujon(5.05); ta_biel_goujon(11.05); }
module ta_biellette_soufflets() ta_aux_rotules() { ta_biel_soufflet(); ta_biel_soufflet(); }

// ============================================================ BARRE STABILISATRICE
module ta_barre() difference() { ta_m_barre(); deux_cotes() ta_br([TA_BIEL_B[0], 555, TA_BIEL_B[2]]) cylinder(r=6.3, h=30, $fn=40); }

// ============================================================ PALIERS DE BARRE : coussinet fendu et bride
TA_PH = TA_BARRE[1]-TA_PAL[1];          // hauteur de l'axe au-dessus de l'assise
module ta_pal(l) translate([TA_BARRE[0], TA_PAL[0]+l/2, TA_BARRE[1]]) rotate([90,0,0]) linear_extrude(height=l) children();
module ta_pal2d(e=0) hull() { intersection() { circle(18.5+e, $fn=60); translate([-40,-TA_PH+0.05]) square(80); } translate([-18.5-e,-TA_PH+0.05]) square([37+2*e, 4]); }
module ta_coussinet() {
    ta_pal(34) difference() { ta_pal2d(); circle(11.05, $fn=56); translate([-30,-3]) square([20,0.8]); }
    for (s=[-1,1]) translate([0,s*18.2,0]) ta_pal(3.6) difference() { ta_pal2d(3); circle(11.05, $fn=56); translate([-30,-3]) square([20,0.8]); }
}
module ta_bride() difference() {
    union() {
        ta_pal(32) offset(r=-3, $fn=24) offset(r=3, $fn=24) difference() { union() { ta_pal2d(2.8); translate([-46,-TA_PH+0.05]) square([92,3]); } ta_pal2d(0.03); translate([-18.5,-TA_PH-1]) square([37,8]); }
        for (y=[-9,9]) translate([0,y,0]) ta_pal(3) difference() { ta_pal2d(4.6); ta_pal2d(1); translate([-30,-TA_PH-1]) square([60,9]); }     // nervures embouties
    }
    for (s=[-1,1]) translate([TA_BARRE[0]+s*34, TA_PAL[0], TA_PAL[1]-1]) cylinder(r=4.4, h=8, $fn=28);
    for (s=[-1,1], t=[-1,1]) translate([TA_BARRE[0]+s*46, TA_PAL[0]+t*16, TA_PAL[1]-1]) rotate(45) cube([9,9,12], center=true);
}
module ta_bride_vis() for (s=[-1,1]) translate([TA_BARRE[0]+s*34, TA_PAL[0], TA_PAL[1]+3.1]) mirror([0,0,1]) ta_vis(8, 24, 13, 7.5, 8.2);

// ============================================================ JAMBE GAUCHE : pièces visibles, maillage allégé
module ta_soufflet(n, fn) ja_axe() let(z0=299, z1=486, p=(z1-z0)/n) ta_tour(concat([[25.1,282],[27.2,282],[27.6,287],[27,293],[29,z0-2]],
    [for (i=[0:n-1], q=[[.05,29],[.4,33.4],[.6,33.4],[.95,29]]) [q[1], z0+p*(i+q[0])]], [[29,z1],[35,489.3],[35,492.3],[26,492.3],[26,z1],[25.1,z0]]), fn);
module ta_coupelle_metal(fn=96) ja_axe() {
    translate([0,0,507]) linear_extrude(height=3) difference() { offset(r=-14, $fn=40) offset(r=14, $fn=40) { circle(58, $fn=fn); for (k=[0:2]) rotate(90+k*120) translate([JA_GOUJON_R,0]) circle(14, $fn=28); } circle(40, $fn=fn); }
    ta_tour([[39.8,507],[43,507],[43,510],[42.2,511.4],[41.3,514],[40.6,526],[39,530.2],[35,532.6],[28,533],[26.6,532.3],[26.6,530.6],[34.2,529.8],[37,528],[37.8,525],[38.4,512]], fn);
    ta_tour([[7.7,505],[29,505],[30,507],[13,507.6],[13,538],[24,538],[27,537],[28,537.6],[27.6,538.9],[24.6,540.4],[7.7,540.4]], 64);
    for (k=[0:2]) rotate(90+k*120) translate([JA_GOUJON_R,0,0]) ta_tour(concat([[0,504.6],[6.6,504.6],[7,507.01],[4.6,507.01],[4.6,510.4]], ta_filet(4, 512, 533, 2.6), [[3.4,534.6],[0,534.6]]), 18);
}
module ta_rlt() ja_axe() ta_tour([[37.4,495.6],[38,495],[52,495],[52.6,495.6],[52.6,500.5],[51.6,501],[52.6,501.5],[52.6,506.4],[52,507],[38,507],[37.4,506.4]], 72);      // roulement fermé
module ta_vis_bride() for (i=[0:1]) let(e=i==0 ? 3.5 : 0) ja_vis_axe(i) {
    translate([21.7+e,0,0]) rotate([0,-90,0]) ta_vis(14, 64+2*e, 21, 11, 14); if (i==0) ta_came(23.4);
}
module ta_came(x) translate([x,3,0]) rotate([0,90,0]) cylinder(r=17, h=3.3, center=true, $fn=56);      // rondelle excentrique
module ta_ecrou_bride() for (i=[0:1]) let(e=i==0 ? 3.5 : 0) ja_vis_axe(i) {
    rotate([0,-90,0]) translate([0,0,21.7+e]) ta_ecrou(14, 21, 14, 14);
    if (i==0) difference() { ta_came(-23.4); rotate([0,90,0]) cylinder(r=7.05, h=80, center=true, $fn=32); }
}
module ta_ecrou_tige() ja_axe() translate([0,0,540.5]) ta_ecrou(14, 21, 14, 14);
module ta_coupelle_caoutchouc() ja_axe() ta_tour([[13,507.6],[29,507.6],[34,508.5],[38.3,511.5],[37.7,525],[36.9,528],[34.1,529.7],[13,529.7]], 56);
module ta_corps() ja_axe() {
    ja_tour([[0,-109],[21,-108],[25,-102],[25,285],[24.4,286],[24.4,289],[25,290],[25,296],[22.6,300],[11.1,300],[11.1,295],[0,295]], $leger ? 36 : 64);
    difference() { rotate_extrude($fn=$leger ? 40 : 72) ja_coupelle_inf2d();
        if (!$leger) for (k=[0:2]) rotate(k*120+55) translate([70,0,140]) cylinder(r=4, h=20, $fn=16);
        if (!$leger) for (k=[0:5]) rotate(k*60+30) translate([49.5,0,140]) cylinder(r=3, h=20, $fn=16); }
    if (!$leger) ja_support_flexible();
    ja_xz(-2.5, 5) offset(delta=0.001) ja_patte_biellette2d();
    difference() { intersection() { translate([0,0,-112]) linear_extrude(height=112) ja_bride_plan2d(); ja_yz(-40, 80) ja_bride_profil2d(); }
        for (z=JA_VIS_Z) translate([-40,JA_VIS_Y,z]) rotate([0,90,0]) cylinder(r=7.1, h=80, $fn=28); }
}
module ta_tige() ja_axe() ta_tour(concat([[0,295.1],[11,295.1],[11,504.3],[10.4,505],[7.6,505]], ta_filet(7, 541, 559.5), [[5.8,JA_TOP_Z],[0,JA_TOP_Z]]), 40);
module ta_ressort(k, m) ja_axe() let(N=JA_SPR_N*k, w=JA_SPR_W) ja_balaye([for (i=[0:N]) ja_rz(360*i/k, [for (j=[0:m-1]) [JA_SPR_R+w*cos(360/m*j), ja_zfil(i/k)+w*sin(360/m*j)]])]);
module ta_assise(h) ja_axe() translate([0,0,h ? JA_SEAT_Z+475 : 0]) mirror([0,0,h ? 1 : 0]) ta_tour([[57,JA_SEAT_Z],[80.5,JA_SEAT_Z],[80.5,156.4],[79,158],[60,158],[57,157]], 64);
module ta_coupelle_haute(fn=72) ja_axe() ta_tour([[28,492.5],[56,492.5],[58.4,490.5],[59.4,478],[61.6,475.2],[80.8,475],[84,474],[85.6,470.5],[86,464.5],[88.4,464.6],[88,471.5],[85.6,476.2],[81.4,477.5],[64,477.5],[62.2,479],[61,491.4],[57.6,495],[28,495]], fn);
