// Thème JAMBE DE FORCE AVANT — MacPherson, berline compacte traction, côté GAUCHE.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au sol, à l'aplomb de l'essieu avant.
// Repère local de jambe (module ja_axe) : origine JA_S0 sur l'axe de tige, au-dessus de la bride ; z local le long de la tige.
// La bride porte le pivot 46 mm à l'extérieur de l'axe de tige : la jambe reste dégagée du pneu et du disque.
// Axe de pivotement : de la rotule inférieure JA_ROTULE au centre de la coupelle ja_pt([0,0,520]), soit 10,7° environ.
// Pièces en position montée. Fichier inclus par train_avant.scad : préfixe ja_ partout.
// Pivot en fonte : outils/jambe_formes.py (mêmes cotes que ci-dessous).
include <common.scad>
include <jambe_avant_formes.scad>

JA_KPI  = 6;                                     // inclinaison de l'axe de tige (°), le haut part vers -Y
JA_S0   = [0, 578, 520];                         // origine du repère local de jambe
JA_U    = [0, -sin(JA_KPI), cos(JA_KPI)];        // axe de jambe (unitaire), repère véhicule
JA_TUBE_R  = 25;     // tube d'amortisseur Ø50
JA_TUBE_H  = 300;    // haut du tube (z local)
JA_TIGE_R  = 11;     // tige Ø22
JA_SEAT_Z  = 154;    // dessus de la coupelle inférieure soudée
JA_SPR_Z0  = 158;    // bas du fil du ressort
JA_SPR_Z1  = 471;    // haut du fil du ressort
JA_SPR_R   = 70;     // rayon moyen du ressort
JA_SPR_W   = 6;      // rayon du fil (Ø12)
JA_SPR_N   = 6;      // spires totales
JA_TOP_Z   = 562;    // bout de tige
JA_VIS_Y   = 46;     // axe des vis de bride, à l'extérieur de l'axe de tige
JA_VIS_Z   = [-38, -90];                         // vis haute (excentrique), vis basse
JA_BIEL    = [-60, -18, 95];                     // centre de rotule haute de biellette (repère local)
JA_BIEL_ZP = JA_BIEL[2] + JA_BIEL[1]*tan(JA_KPI);  // hauteur du trou de la patte, dans l'axe (Y véhicule) du goujon de biellette
JA_ROUE    = [0, 700, WR];                       // centre du logement de roulement (pivot)
JA_ROTULE  = [5, 682];                           // axe vertical du logement de rotule inférieure (z 182 à 228)
JA_PINCE   = [668.5, 205];                       // vis de serrage de rotule, axe X (Y, Z)
JA_DIR     = [-140, 640, 362];                   // œil de direction, face haute (axe vertical, cône)
JA_ETRIER  = [78, 663, 62];                      // vis d'étrier : X, face d'appui Y, écart Z au centre de roue

module ja_axe() translate(JA_S0) rotate([JA_KPI,0,0]) children();
function ja_pt(p) = JA_S0 + [p[0], p[1]*cos(JA_KPI) - p[2]*sin(JA_KPI), p[1]*sin(JA_KPI) + p[2]*cos(JA_KPI)];
// profil 2D (a, b) dessiné dans le plan local (y, z), extrudé selon +x local
module ja_yz(x0, h) translate([x0,0,0]) multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) linear_extrude(height=h) children();
// objet modélisé selon +Z placé selon +Y véhicule à partir de y0, au point (x, z)
module ja_suivant_y(x, y0, z) translate([x, y0, z]) rotate([-90,0,0]) children();
module ja_suivant_x(x0, y, z) translate([x0, y, z]) rotate([0,90,0]) children();
// filetage simulé (profil en dents de scie pour rotate_extrude)
function ja_filet(r, z0, z1, pas=1.5) = let(n=floor((z1-z0)/pas))
    [for (i=[0:n-1]) each [[r, z0+i*pas+pas*0.25], [r-0.7, z0+i*pas+pas*0.75]]];

module ja_tour(P, fn=96) rotate_extrude($fn=fn) polygon(P);
module ja_six(s, h, c=0.8) intersection() { hex(s, h); ja_tour([[0,0],[s*0.62,0],[s*0.62,h-c*1.6],[s*0.475,h],[0,h]], 48); }
module ja_cordon(r, z, e=1.7) ja_tour([for (a=[0:30:330]) [r+e*cos(a), z+e*sin(a)]], 96);     // cordon de soudure
module ja_trait2d(P, e) for (i=[0:len(P)-2]) hull() { translate(P[i]) circle(e/2, $fn=16); translate(P[i+1]) circle(e/2, $fn=16); }
module ja_xz(y0, h) translate([0,y0+h,0]) rotate([90,0,0]) linear_extrude(height=h) children();   // profil (x, z) extrudé selon y

// ============================================================ HÉLICE : hauteur du fil en fonction du nombre de tours u
// spires d'extrémité rapprochées (11 mm/tour sur 0,7 tour), puis pas courant ; les assises caoutchouc suivent la même loi
JA_E = 0.7; JA_B = 0.5; JA_P1 = 11;
JA_P = (JA_SPR_Z1-JA_SPR_Z0-2*JA_SPR_W - 2*JA_P1*JA_E - JA_P1*JA_B) / (JA_SPR_N - 2*JA_E - JA_B);
function ja_monte(u) = u <= JA_E ? JA_P1*u : u <= JA_E+JA_B ? JA_P1*u + (JA_P-JA_P1)*pow(u-JA_E,2)/(2*JA_B)
    : JA_P1*(JA_E+JA_B) + (JA_P-JA_P1)*JA_B/2 + JA_P*(u-JA_E-JA_B);
function ja_zfil(u) = u <= JA_SPR_N/2 ? JA_SPR_Z0+JA_SPR_W+ja_monte(u) : JA_SPR_Z1-JA_SPR_W-ja_monte(JA_SPR_N-u);
module ja_balaye(S) {   // S : liste de sections (points 3D, même nombre de points)
    n = len(S); m = len(S[0]);
    polyhedron(points=[for (s=S) each s], faces=concat([for (i=[0:n-2], j=[0:m-1]) each [[i*m+j, i*m+(j+1)%m, (i+1)*m+(j+1)%m], [i*m+j, (i+1)*m+(j+1)%m, (i+1)*m+j]]],
        [[for (j=[m-1:-1:0]) j]], [[for (j=[0:m-1]) (n-1)*m+j]]), convexity=10);
}
function ja_rz(a, P) = [for (p=P) [p[0]*cos(a), p[0]*sin(a), p[1]]];

// ============================================================ RESSORT
module ja_ressort() ja_axe() let(N=JA_SPR_N*64, c=0.8, w=JA_SPR_W) ja_balaye([for (i=[-1:N+1])
    let(k=max(0,min(N,i)), u=JA_SPR_N*k/N, bout=(i<0||i>N), a=360*u + (i==0 ? c/JA_SPR_R*57 : i==N ? -c/JA_SPR_R*57 : 0), r=bout ? w-c : w)
    ja_rz(a, [for (j=[0:19]) [JA_SPR_R+r*cos(18*j), ja_zfil(u)+r*sin(18*j)]])]);

// ============================================================ ASSISES CAOUTCHOUC (basse et haute, même moule)
module ja_assise_forme() difference() {
    union() {
        ja_tour([[57,JA_SEAT_Z],[80.5,JA_SEAT_Z],[80.5,156.4],[79.9,157],[60,157],[60,159.5],[59,160.5],[57.8,160.5],[57,159.7]]);
        ja_balaye([for (i=[0:58]) let(u=i*0.0135, z=JA_SPR_Z0+JA_SPR_W+ja_monte(u), w=JA_SPR_W+0.03)     // gorge qui suit la fin de spire
            ja_rz(360*u, concat([[60.5,JA_SEAT_Z+0.4],[79.5,JA_SEAT_Z+0.4],[79.5,z-2.6],[78.9,z-1.9]],
                [for (a=[-20:-14:-160]) [JA_SPR_R+w*cos(a), z+w*sin(a)]], [[61.1,z-1.9],[60.5,z-2.6]]))]);
        rotate(-9.5) rotate_extrude(angle=8, $fn=180) translate([60.5,JA_SEAT_Z+0.4]) offset(r=1.5, $fn=16) offset(delta=-1.5) square([19, 14]);   // butée de fin de spire
    }
    for (k=[0:2]) rotate(k*120+55) translate([70,0,JA_SEAT_Z-1]) cylinder(r=2.6, h=20, $fn=24);       // écoulement
}
module ja_assise_ressort() ja_axe() ja_assise_forme();
module ja_assise_haute() ja_axe() translate([0,0,JA_SEAT_Z+475]) rotate([180,0,0]) ja_assise_forme();

// ============================================================ AMORTISSEUR
module ja_coupelle_inf2d() polygon([[24.8,131],[27.6,131],[28.4,136],[31,142],[36,147.5],[43,151],[81,151.5],[84.2,153],[86.8,157],[87.6,163.6],[86.6,164.8],
    [85.2,164],[84.4,158.2],[82.6,155],[80.6,JA_SEAT_Z],[42.4,JA_SEAT_Z-0.4],[34.5,150],[28.8,144],[26,137.5],[24.8,137]]);
// bride : tôle de 4,5 mm qui enveloppe le tube et porte deux ailes percées, côté roue
module ja_bride_plan2d() for (s=[-1,1]) ja_trait2d(concat([for (a=[270:-10:140]) [s*-1*27.2*cos(a), 27.2*sin(a)]], [[s*20,21.5],[s*19.4,26],[s*19.3,31],[s*19.3,72]]), 4.5);
module ja_bride_profil2d() offset(r=5) offset(r=-10) offset(r=5) polygon([[-40,-4],[24,-4],[36,-12],[60,-14],[68.5,-18],[68.5,-55],[62,-64],[62,-72],[64,-82],[63,-98],[56,-108],[-40,-108]]);
module ja_bride() difference() {
    union() {
        intersection() { translate([0,0,-112]) linear_extrude(height=112) ja_bride_plan2d(); ja_yz(-40, 80) ja_bride_profil2d(); }
        for (s=[-1,1], c=[-1,1]) hull() for (z=[-50,-22]) translate([s*22.6, JA_VIS_Y+c*19.1, z]) sphere(1.8, $fn=20);   // guides de l'excentrique
        for (s=[-1,1]) hull() for (z=[-92,-24]) translate([s*18.5, -21.5, z]) sphere(2.6, $fn=20);                              // nervures embouties
    }
    translate([-40,JA_VIS_Y,JA_VIS_Z[1]]) rotate([0,90,0]) cylinder(r=7.15, h=80, $fn=48);
    hull() for (d=[-3,3]) translate([-40,JA_VIS_Y+d,JA_VIS_Z[0]]) rotate([0,90,0]) cylinder(r=7.15, h=80, $fn=48);           // boutonnière de carrossage
}
module ja_patte_biellette2d() difference() {
    offset(r=6) offset(r=-6) union() { translate([-28,72]) square([5, 42]);
        hull() { translate([-29,76]) square([4, 34]); translate([-40,JA_BIEL_ZP-1]) circle(14.5, $fn=64); } hull() { translate([-40,JA_BIEL_ZP-1]) circle(14, $fn=64); translate([JA_BIEL[0],JA_BIEL_ZP]) circle(13, $fn=64); } }
    translate([JA_BIEL[0],JA_BIEL_ZP]) circle(6.2, $fn=48);
}
module ja_support_flexible() {     // équerre de 2,5 mm : pied soudé au tube, œil ouvert pour l'embout de flexible
    translate([0,0,44]) linear_extrude(height=2.5) difference() {
        offset(r=2, $fn=24) offset(delta=-2) union() { translate([22,-12]) square([14,24]); hull() { translate([34,0]) square([1,24], center=true); translate([46,0]) circle(10.5, $fn=48); } }
        translate([45,0]) circle(5.6, $fn=40); translate([45,-3.6]) square([20,7.2]); circle(JA_TUBE_R-0.4, $fn=96);
    }
    intersection() { translate([0,0,44]) difference() { cylinder(r=JA_TUBE_R+2.5, h=20, $fn=96); translate([0,0,-1]) cylinder(r=JA_TUBE_R-0.3, h=30, $fn=96); }
        ja_yz(5, 40) offset(r=4, $fn=24) translate([-8,40]) square([16,20]); }
}
module ja_amortisseur_corps() ja_axe() {
    difference() {
        ja_tour(ja_tube_pts());
        translate([0,0,292]) cylinder(r=JA_TIGE_R+0.1, h=20, $fn=64);
    }
    difference() { rotate_extrude($fn=144) ja_coupelle_inf2d();
        for (k=[0:2]) rotate(k*120+55) translate([70,0,140]) cylinder(r=4, h=20, $fn=28);
        for (k=[0:5]) rotate(k*60+30) translate([49.5,0,140]) cylinder(r=3, h=20, $fn=24); }
    ja_cordon(25.6, 131); ja_bride();
    difference() { ja_cordon(26, -4); translate([-20,20,-10]) cube([40,20,20]); }
    ja_xz(-2.5, 5) ja_patte_biellette2d();
    for (s=[-1,1]) hull() for (z=[76,110]) translate([-25.2, s*2.9, z]) sphere(1.6, $fn=16);      // soudures de la patte
    ja_support_flexible();
}
function ja_tube_pts() = [[0,-109],[17,-109],[21,-108],[24,-105.5],[JA_TUBE_R,-102],[JA_TUBE_R,285],[24.4,286],[24.4,289],[JA_TUBE_R,290],
    [JA_TUBE_R,296],[24.3,298.6],[22.6,JA_TUBE_H],[17.5,JA_TUBE_H],[16.4,299],[16.4,295],[0,295]];
module ja_joint_tige() ja_axe() ja_tour([[11.05,294.8],[16.3,294.8],[16.3,298.4],[14.6,299],[13.4,298],[12.4,300.6],[11.5,301.4],[11.05,300.8]]);
module ja_tige() ja_axe() difference() {
    ja_tour(concat([[0,294.5],[JA_TIGE_R,294.5],[JA_TIGE_R,504.3],[10.4,505],[7.6,505],[7.4,508],[7,509]], ja_filet(7, 541, 559.5), [[6.6,560.5],[5.8,JA_TOP_Z],[0,JA_TOP_Z]]), 64);
    translate([0,0,JA_TOP_Z-8]) cylinder(r=3.46, h=9, $fn=6);                                      // six pans creux (maintien de tige)
}

// ============================================================ KIT DE PROTECTION
module ja_butee() ja_axe() ja_tour(concat([[11.3,414],[13,411.5],[15,411]],                          // mousse étagée : trois lobes de plus en plus larges
    [for (L=[[418,17.2,7],[434.5,19.8,7.8],[453,22,8.6]], a=[-75:15:75]) [L[1]-4+4*cos(a), L[0]+L[2]*sin(a)]],
    [[19.4,464],[22,467],[22,501],[21,503],[19,504],[11.3,504]]), 96);
module ja_soufflet() ja_axe() let(n=18, z0=299, z1=486, p=(z1-z0)/n) ja_tour(concat(
    [[25.1,282],[27.2,282],[27.6,283],[27.6,287],[27,288],[27,293],[29,z0-2]],
    [for (i=[0:n-1], q=[[0,29],[.2,29.4],[.42,33.4],[.58,33.4],[.8,29.4]]) [q[1], z0+p*(i+q[0])]],
    [[29,z1],[29.6,489.3],[35,489.3],[35,492.3],[26.5,492.3],[26.5,488],[27.9,z1]],
    [for (i=[n-1:-1:0], q=[[.8,28.3],[.58,32.3],[.42,32.3],[.2,28.3],[0,27.9]]) [q[1], z0+p*(i+q[0])]],
    [[25.6,z0-2],[25.1,z0-4]]), 80);

// ============================================================ COUPELLE SUPÉRIEURE DE RESSORT ET ROULEMENT DE BUTÉE
module ja_coupelle_haute() ja_axe() difference() {      // tôle emboutie de 2,5 mm
    ja_tour([[28,492.5],[56,492.5],[58.4,490.5],[59.4,478],[61.6,475.2],[64,475],[80.8,475],[84,474],[85.6,470.5],[86,464.5],[87.2,464],[88.4,464.6],[88,471.5],[85.6,476.2],
        [81.4,477.5],[64,477.5],[62.2,479],[61,491.4],[57.6,495],[28,495]], 144);
    for (k=[0:5]) rotate(k*60) translate([70,0,470]) cylinder(r=3.2, h=12, $fn=24);
}
JA_RLT_R = 45;
module ja_rlt_chemins(cotes=[1,-1]) ja_axe() for (s=cotes)     // 1 : piste haute, -1 : piste basse
    translate([0,0,501]) scale([1,1,s]) ja_tour(concat(
    [[37.4,2],[38,1.4]], [for (a=[150:-10:30]) [JA_RLT_R+3.05*cos(a), 3.05*sin(a)]], [[52,1.4],[52.6,2],[52.6,5.4],[52,6],[38,6],[37.4,5.4]]), 144);
module ja_rlt_billes() ja_axe() for (k=[0:29]) rotate(k*12) translate([JA_RLT_R,0,501]) sphere(3, $fn=20);
module ja_rlt_cage() ja_axe() difference() { ja_tour([[39.4,500.2],[50.6,500.2],[50.6,501.8],[39.4,501.8]], 144);
    for (k=[0:29]) rotate(k*12) translate([JA_RLT_R,0,498]) cylinder(r=3.05, h=6, $fn=24); }
module ja_roulement_boitier() { ja_coupelle_haute(); ja_assise_haute(); ja_rlt_chemins(); ja_rlt_cage(); }   // ensemble haut, pour les vues qui incluent celle-ci

// ============================================================ COUPELLE DE SUSPENSION (support supérieur)
JA_GOUJON_R = 68;
module ja_coupelle_platine2d() offset(r=-14, $fn=96) offset(r=14, $fn=96) { circle(58, $fn=144); for (k=[0:2]) rotate(90+k*120) translate([JA_GOUJON_R,0]) circle(14, $fn=64); }
module ja_coupelle_metal() ja_axe() {
    difference() { translate([0,0,507]) linear_extrude(height=3) ja_coupelle_platine2d();
        translate([0,0,500]) cylinder(r=40, h=20, $fn=96); }
    ja_tour([[39.8,507],[43,507],[43,510],[42.2,511.4],[41.3,514],[40.6,526],[39,530.2],[35,532.6],[28,533],[26.6,532.3],[26.6,530.6],[28,530],[34.2,529.8],[37,528],[37.8,525],[38.4,512]], 144);   // dôme embouti
    ja_tour([[7.7,505],[29,505],[30,506],[30,507],[29,507.6],[13,507.6],[13,538],[7.7,538]], 96);      // douille et rondelle vulcanisée
    ja_tour([[7.7,538],[24,538],[27,537],[28,537.6],[27.6,538.9],[24.6,540.4],[7.7,540.4]], 96);      // rondelle de retenue
    for (k=[0:2]) rotate(90+k*120) translate([JA_GOUJON_R,0,0])                                       // goujons M8 sertis
        ja_tour(concat([[0,504.6],[6.6,504.6],[7,505.2],[7,507.01],[4.6,507.01],[4.6,510.4],[4,511]], ja_filet(4, 512, 533, 1.25), [[3.4,534.6],[0,534.6]]), 32);
}
module ja_coupelle_caoutchouc() ja_axe() difference() {
    ja_tour([[13,507.6],[29,507.6],[34,508.5],[38.35,511.5],[37.75,525],[36.95,528],[34.15,529.75],[28,529.95],[26.55,530.6],[26.55,532.3],[28,533.05],[31.5,533.05],[31.8,534],[29,536.4],[26,537],[13,537.9]], 144);
    for (k=[0:5]) rotate(k*60) translate([23,0,500]) hull() for (e=[-5,5]) translate([0,e,0]) cylinder(r=3.2, h=22, $fn=24);     // alvéoles
}

// ============================================================ ÉCROU DE TIGE (M14 x 1,5 autofreiné, à embase)
module ja_ecrou_corps(s, h, re) difference() {
    union() { ja_tour([[0,0],[re-0.6,0],[re,0.6],[re,1.6],[re-2.5,2.9],[0,3.4]], 72); translate([0,0,1.5]) ja_six(s, h-3.5); ja_tour([[0,h-4],[s*0.44,h-4],[s*0.44,h-1],[s*0.40,h],[0,h]], 60); }
    translate([0,0,-1]) cylinder(r=7.05, h=h+2, $fn=48); translate([0,0,-0.01]) cylinder(r1=8, r2=7, h=1, $fn=48);
}
module ja_ecrou_tige() ja_axe() translate([0,0,540.4]) ja_ecrou_corps(21, 15, 14.5);

// ============================================================ VIS DE BRIDE : M14 x 1,5, tête côté avant, écrou côté arrière ; vis haute à excentrique
module ja_came() difference() {                        // came graduée, excentrée de 3 mm
    translate([0,3,0]) ja_tour([[0,0],[16.5,0],[17,0.5],[17,3],[16.5,3.5],[0,3.5]], 96);
    for (a=[-60:15:60]) translate([0,3,0]) rotate(90+a) translate([14.9,0,3.2]) cube([a==0 ? 4 : 2.6, 0.8, 1], center=true);
}
module ja_vis_axe(i) ja_axe() translate([0,JA_VIS_Y,JA_VIS_Z[i]]) children();
module ja_vis_bride() for (i=[0:1]) let(e=i==0 ? 3.5 : 0) ja_vis_axe(i) rotate([0,90,0]) {
    ja_tour(concat([[0,-42.5-e],[5.6,-42.5-e],[6.4,-41.6-e]], ja_filet(7, -41-e, -20.5-e), [[7,-20],[7,21.7+e],[0,21.7+e]]), 48);
    if (i==0) translate([0,0,21.7]) rotate(90) ja_came();
    translate([0,0,21.6+e]) { ja_tour(i==0 ? [[0,0],[12.4,0],[12.8,0.5],[12.8,1.4],[12,2.4],[0,2.6]] : [[0,0],[14,0],[14.5,0.6],[14.5,1.6],[12,3],[0,3.4]], 72); difference() { translate([0,0,1.5]) ja_six(21, 9.5); translate([0,0,10.2]) ja_tour([[0,0],[6.5,0],[7.5,1],[0,1]], 40); } }
}
module ja_ecrous_bride() for (i=[0:1]) let(e=i==0 ? 3.5 : 0) ja_vis_axe(i) rotate([0,-90,0]) {
    if (i==0) translate([0,0,21.7]) difference() { rotate(-90) ja_came(); translate([0,0,-1]) cylinder(r=7.05, h=9, $fn=48); }
    translate([0,0,21.6+e]) ja_ecrou_corps(21, 15, i==0 ? 13 : 14.5);
}

// ============================================================ PIVOT (FUSÉE D'ESSIEU) — fonte, côté gauche
module ja_pivot() ja_m_pivot();
module ja_anneau(r0, r1, h) difference() { cylinder(r=r1, h=h, $fn=96); translate([0,0,-1]) cylinder(r=r0, h=h+2, $fn=96); }
module ja_pivot_usine() {      // portées usinées : alésage, faces d'appui d'étrier, de rotule de direction et de bride
    ja_suivant_y(0, 679.8, WR) ja_anneau(42, 42.25, 41);
    ja_suivant_y(0, 724.4, WR) ja_anneau(39.1, 48.4, 0.2);
    for (s=[-1,1]) ja_suivant_y(JA_ETRIER[0], 662.9, WR+s*JA_ETRIER[2]) ja_anneau(6.7, 12.6, 0.25);
    for (z=[333.9, 361.85]) translate([JA_DIR[0],JA_DIR[1],z]) ja_anneau(9.4, 13, 0.25);
    translate([JA_ROTULE[0],JA_ROTULE[1],0]) for (z=[181.9]) translate([0,0,z]) difference() { ja_anneau(8.2, 15, 0.25); translate([-1.5,-40,-1]) cube([3,40,3]); }
}
