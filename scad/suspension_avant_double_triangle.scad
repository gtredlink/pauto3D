// Thème SUSPENSION AVANT À DOUBLE TRIANGLE — berline traction, côté GAUCHE, moitié gauche du berceau et de la barre.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au sol, à l'aplomb de l'essieu avant.
// Repère du combiné (dt_axe) : origine DT_F sur la vis basse de fourche, z local le long de l'amortisseur, penché de DT_T vers l'intérieur.
// Moyeu, roulement, berceau, barre, silentblocs bas : train_avant.scad (ta_). Rotule de direction : direction_formes.scad (dir_).
// Pivot, triangles et fourche : outils/suspension_avant_double_triangle_formes.py (mêmes cotes que ci-dessous). Préfixe dt_ partout.
include <train_avant.scad>
include <direction_formes.scad>
include <suspension_avant_double_triangle_formes.scad>

DT_F   = [0, 540, 208];      // vis basse de fourche, axe X
DT_T   = 6.5;                // inclinaison du combiné (°)
DT_RI  = [5, 682, 202];      // centre de la rotule inférieure (dans le pivot, queue vers le bas)
DT_RS  = [-25, 630, 688];    // centre de la rotule supérieure (dans le triangle supérieur, queue vers le bas)
DT_SUP = [425, 650];         // axe des silentblocs supérieurs (Y, Z)
DT_BS  = [110, -130];        // leur milieu (X)
DT_BIE = [-88, 550, 212];    // rotule basse de biellette, vissée sur le triangle inférieur
DT_COUPE = 0;                // berceau et barre montrés jusqu'à ce plan Y
DT_ANGLE_PIVOT = atan((DT_RI[1]-DT_RS[1])/(DT_RS[2]-DT_RI[2]));
assert(DT_ANGLE_PIVOT > 5 && DT_ANGLE_PIVOT < 7, "inclinaison de l'axe de pivot");

module dt_axe() translate(DT_F) rotate([DT_T,0,0]) children();
module dt_y() ta_roue() children();                 // z local = Y véhicule, axe de roue
module dt_z(c) translate([c[0],c[1],0]) children();

// ============================================================ PIVOT ET TRIANGLES
module dt_pivot() dt_m_pivot();
module dt_pivot_usine() {
    ja_suivant_y(0, 679.8, WR) ta_anneau(42, 42.25, 41); ja_suivant_y(0, 724.4, WR) ta_anneau(39.1, 48.4, 0.2);
    for (s=[-1,1]) ja_suivant_y(JA_ETRIER[0], 662.9, WR+s*JA_ETRIER[2]) ta_anneau(6.7, 12.6, 0.25);
}
module dt_inferieur() dt_m_inferieur();
module dt_superieur() dt_m_superieur();

// ============================================================ ROTULES : boîtier, queue conique, soufflet, écrou
// inférieure : boîtier emmanché dans le pivot, queue vers le bas dans le triangle, écrou à créneaux et goupille
module dt_ri_boitier() dt_z(DT_RI) ta_tour([[0,213.6],[17,213.6],[18.9,212],[18.9,190.1],[21.5,189.9],[21.5,187.6],[18.5,186.6],[13,186.6],[13,192],[0,192]], 64);
module dt_ri_queue() dt_z(DT_RI) { ta_tour(concat([[0,192.1],[11.5,192.1],[9,186],[8.2,180],[8.3,170],[6.9,146.2],[6.2,145.5]], [for (z=[144:-1.5:130]) each [[6.2,z],[5.5,z-0.75]]], [[5,127.6],[0,127.6]]), 48); }
module dt_ri_soufflet() dt_z(DT_RI) ta_tour([[18.6,186.5],[20.8,186.4],[22.8,183],[21.6,179.8],[17.6,178.4],[17.8,176.2],[13.4,172.4],[12,170.4],[8.4,170.4],[8.3,172.6],[11.6,174],[15.4,177.4],[15.2,179.6],[19.4,181.4],[20.4,183],[18.6,185]], 64);
module dt_ri_ecrou() dt_z(DT_RI) {
    difference() { union() { translate([0,0,136]) hex(21, 10); translate([0,0,130.5]) cylinder(r=9.6, h=6, $fn=48); ta_tour([[0,144],[13.6,144],[13.6,145.9],[0,145.9]], 48); }
        translate([0,0,120]) cylinder(r=6.25, h=40, $fn=36);
        for (a=[0:60:120]) rotate(a) translate([-15,-1.6,129]) cube([30,3.2,5]); }
    rotate(60) { translate([-13,0,132]) rotate([0,90,0]) cylinder(r=1.4, h=26, $fn=16); translate([-13,0,132]) sphere(2.6, $fn=16); for (s=[-1,1]) hull() { translate([12.6,s*0.7,132]) sphere(0.9, $fn=10); translate([14,s*5,136]) sphere(0.9, $fn=10); } }      // goupille
}
// supérieure : boîtier dans le triangle, queue vers le bas dans l'œil du col de cygne
module dt_rs_boitier() dt_z(DT_RS) { ta_tour([[0,703.4],[13,703.4],[16,701.6],[17.4,698.4],[17.4,675],[20.5,674.8],[20.5,672.6],[12,672.6],[12,679],[0,679]], 64); }
module dt_rs_queue() dt_z(DT_RS) ta_tour(concat([[0,679.1],[10.5,679.1],[8.4,673],[7.6,667],[7.75,660],[6.35,634],[5.9,633.4]], [for (z=[632:-1.5:617]) each [[5.9,z],[5.2,z-0.75]]], [[4.8,614.4],[0,614.4]]), 48);
module dt_rs_soufflet() dt_z(DT_RS) ta_tour([[17.6,672.5],[20,672.4],[21.6,669.4],[20,667],[16.6,666],[16.4,664.4],[12.4,661.6],[11,660.3],[7.8,660.3],[7.7,662],[10.8,663],[14.2,665.4],[14.4,667.4],[18.2,668.6],[19.2,669.6],[17.6,671]], 64);
module dt_rs_ecrou() dt_z(DT_RS) translate([0,0,633.9]) mirror([0,0,1]) ta_ecrou(12, 18, 12, 12);

// ============================================================ SILENTBLOCS DU TRIANGLE SUPÉRIEUR (axe X) ET DE LA FOURCHE
module dt_sb_metal() for (x=DT_BS) ja_suivant_x(x, DT_SUP[0], DT_SUP[1]) {
    ta_tour([[5.2,-18.4],[9,-18.4],[9,18.4],[5.2,18.4]], 48); ta_tour([[15.6,-15],[16.95,-15],[16.95,15],[15.6,15]], 60); }
module dt_sb_caoutchouc() for (x=DT_BS) ja_suivant_x(x, DT_SUP[0], DT_SUP[1])
    ta_tour([[9,-17],[12,-17.6],[18,-16.6],[19,-15.2],[15.6,-15],[15.6,15],[19,15.2],[18,16.6],[12,17.6],[9,17]], 60);
module dt_sb_fourche_metal() ja_suivant_x(0, DT_F[1], DT_F[2]) { ta_tour([[6.2,-22],[9.5,-22],[9.5,22],[6.2,22]], 48); ta_tour([[14.6,-19.5],[15.95,-19.5],[15.95,19.5],[14.6,19.5]], 60); }
module dt_sb_fourche_caoutchouc() ja_suivant_x(0, DT_F[1], DT_F[2]) ta_tour([[9.5,-19],[12,-18],[14.6,-19],[14.6,19],[12,18],[9.5,19]], 60);
// vis du triangle supérieur dans les chapes de caisse
module dt_vis_sup() for (x=DT_BS) { ja_suivant_x(x+21.7, DT_SUP[0], DT_SUP[1]) mirror([0,0,1]) ta_vis(10, 56, 15, 8, 11);
    ja_suivant_x(x-21.7, DT_SUP[0], DT_SUP[1]) mirror([0,0,1]) ta_ecrou(10, 15, 10, 10.5); }

// ============================================================ FOURCHE D'AMORTISSEUR
module dt_fourche() dt_axe() dt_m_fourche();
module dt_fourche_vis() {
    ja_suivant_x(34.1, DT_F[1], DT_F[2]) mirror([0,0,1]) ta_vis(12, 84, 17, 9, 12.5); ja_suivant_x(-34.1, DT_F[1], DT_F[2]) mirror([0,0,1]) ta_ecrou(12, 17, 11, 12);
    dt_axe() translate([18.1,40,228]) rotate([0,90,0]) mirror([0,0,1]) ta_vis(10, 40, 14, 8, 9.5);       // vis de pincement du corps d'amortisseur
}

// ============================================================ COMBINÉ RESSORT-AMORTISSEUR
module dt_corps() dt_axe() {
    ta_tour([[0,194],[20,194],[22.5,196.5],[22.5,465],[21.4,469],[7.1,469],[7.1,464],[0,464]], 84);
    difference() { ta_tour([[22.4,276],[24.4,276],[25,284],[29,290],[36,293],[63,293],[65.6,295],[66.4,301],[64.8,301],[63.4,296],[36,296],[27,292.6],[22.4,286]], 108); for (k=[0:3]) rotate(k*90+45) translate([42,0,285]) cylinder(r=4, h=20, $fn=24); }
    ja_cordon(23, 276, 1.4); translate([-2, 21.5, 250.2]) cube([4,3.6,14]);                                // ergot de calage dans la fente de fourche
}
module dt_tige() dt_axe() ta_tour(concat([[0,464.1],[7,464.1],[7,573.4],[5.95,574.4]], ta_filet(5.95, 596, 616, 1.25), [[5,618],[0,618]]), 48);
module dt_ressort() dt_axe() translate([0,0,300]) ressort(56, 6.2, 6.6, 256, seg=48, sides=14);
module dt_assises() dt_axe() { ta_tour([[48,296],[63,296],[63.4,300.02],[62,303],[60.6,302],[57,300.6],[52,301],[48,300]], 84); ta_tour([[48,560],[64,560],[64,556],[62.6,553],[60.6,554],[57,555.4],[52,555],[48,556]], 84); }
module dt_butee() dt_axe() ta_tour([[7.2,518],[10,515],[14,516],[16,521],[14.4,527],[18,533],[16.4,540],[19.4,547],[19.4,570],[7.2,570]], 60);
module dt_soufflet() dt_axe() ta_tour(concat([[25,440]], [for (i=[0:13]) each [[28.6,444+i*8],[25.6,448+i*8]]], [[26,556],[30,569],[30,570.4],[21,570.4],[21,568.6],[27,568.6]], [for (i=[13:-1:0]) each [[24.4,448+i*8],[27.4,444+i*8]]], [[24,440]]), 60);
module dt_coupelle_metal() dt_axe() {
    ta_tour([[8,570.6],[33,570.6],[45,560],[64.6,560],[66.4,558],[66.4,552],[68.4,552],[68.4,559],[65.6,562.2],[46,562.2],[34.5,573],[8,573]], 108);        // coupelle supérieure de ressort
    ta_tour([[6.1,574.5],[13,574.5],[13,596],[6.1,596]], 56); 
    difference() { translate([0,0,588]) linear_extrude(height=3.6) offset(r=-10, $fn=48) offset(r=10, $fn=48) { circle(44, $fn=96); for (k=[0:2]) rotate(k*120+90) translate([54,0]) circle(12, $fn=40); } translate([0,0,580]) cylinder(r=34, h=20, $fn=96); }
    ta_tour([[32.6,576],[34.4,576],[34.4,601],[24,604],[22.8,602.4],[32.6,599.6]], 84);
    for (k=[0:2]) rotate(k*120+90) translate([54,0,0]) ta_tour(concat([[0,584],[6.4,584],[6.4,588],[4,588]], ta_filet(4, 592, 613, 1.25), [[3.4,614],[0,614]]), 24);
}
module dt_coupelle_caoutchouc() dt_axe() ta_tour([[13,577],[20,575.5],[32.5,577],[32.5,598],[22.8,601],[13,595]], 84);
module dt_ecrous_coupelle() dt_axe() { translate([0,0,596.05]) ta_ecrou(12, 18, 12, 12.5); for (k=[0:2]) rotate(k*120+90) translate([54,0,594.65]) ta_ecrou(8, 13, 8, 9); }

// ============================================================ TRANSMISSION : joint côté roue, arbre, joint côté boîte
module dt_trans_acier() dt_y() {
    translate([0,0,682]) linear_extrude(height=57) offset(delta=-0.12) ta_cannelures2d();
    ta_tour(concat([[0,676],[13.8,676],[13.8,682.1],[0,682.1]]), 48);
    ta_tour(concat([[0,738.9],[11.1,738.9]], ta_filet(11.1, 740, 764, 1.5), [[10,766],[0,766]]), 48);
    ta_tour([[0,226],[12.4,226],[12.4,650],[0,650]], 48);
}
module dt_trans_joints() dt_y() {
    ta_tour([[0,679.9],[27.6,679.9],[28,679],[28,673],[33,669],[40,664],[42.5,658],[42.5,632],[41.4,630],[37,630],[37,645],[0,645]], 96);
    ta_tour([[0,232],[30,232],[30,218],[37.4,218],[38,217],[38,186],[34,180],[22,178],[20,176],[14,176],[14,150],[0,150]], 84);
}
module dt_trans_soufflets() dt_y() {
    ta_tour(concat([[42.6,646],[45,646],[45.4,634]], [for (i=[0:5]) let(r=43-i*4.3) each [[r,629-i*11.5],[r-7.4,624-i*11.5]]], [[17,563],[17,549],[12.45,549],[12.45,562]], [for (i=[5:-1:0]) let(r=41.2-i*4.3) each [[r-7.4,624-i*11.5],[r,629-i*11.5]]], [[42.6,634]]), 72);
    ta_tour(concat([[38.1,206],[40.4,206],[40.4,220]], [for (i=[0:4]) let(r=38.6-i*4.2) each [[r,226+i*11],[r-6.6,231+i*11]]], [[16.6,284],[16.6,296],[12.45,296],[12.45,283]], [for (i=[4:-1:0]) let(r=36.8-i*4.2) each [[r-6.6,231+i*11],[r,226+i*11]]], [[38.1,220]]), 72);
}
module dt_trans_colliers() dt_y() for (c=[[45,640],[17,556],[40.4,212],[16.6,290]]) ta_tour([[c[0]-0.3,c[1]-3.5],[c[0]+0.9,c[1]-3.5],[c[0]+0.9,c[1]+3.5],[c[0]-0.3,c[1]+3.5]], 72);

// ============================================================ BIELLETTE : du bout de barre au triangle inférieur
module dt_aux(e=0) { ta_br(TA_BIEL_B) children(); ta_br(DT_BIE) children(); }
module dt_biellette_metal() { dt_aux() ta_biel_boitier(); translate([DT_BIE[0],DT_BIE[1],0]) ta_tour([[0,223],[8,223],[5.5,232],[5.5,280],[8,289],[0,289]], 36); }
module dt_biellette_goujons() dt_aux() ta_biel_goujon(11.05);
module dt_biellette_soufflets() dt_aux() ta_biel_soufflet();

// ============================================================ BARRE ET BERCEAU, moitié gauche
module dt_gauche() intersection() { children(); translate([-600,DT_COUPE,0]) cube([1000,900,900]); }
module dt_barre() dt_gauche() ta_barre();
module dt_berceau() dt_m_berceau();

// ============================================================ CAISSE : chapes du triangle supérieur et appui du combiné
module dt_caisse() {
    dt_axe() translate([0,0,591.7]) linear_extrude(height=2.8) difference() { offset(r=14, $fn=40) offset(delta=-14) translate([-175,-88]) square([340,170]); circle(41, $fn=72); for (k=[0:2]) rotate(k*120+90) translate([54,0]) circle(4.6, $fn=24); }
    translate([0,389,0]) rotate([90,0,0]) linear_extrude(height=3) offset(r=16, $fn=40) offset(delta=-16) translate([-175,612]) square([340,180]);
    for (x=DT_BS, s=[-1,1]) translate([x+s*20-1.5,0,0]) multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) linear_extrude(height=3) difference() {
        offset(r=8, $fn=32) offset(delta=-8) polygon([[387,622],[408,622],[441,638],[441,664],[408,682],[387,682]]); translate(DT_SUP) circle(5.3, $fn=32); }
}

// ============================================================ REPÈRE : carrossage selon le débattement (calcul sur la géométrie représentée)
// tableau dans le plan (Y, Z), lu depuis l'avant ; abscisse : carrossage, ordonnée : débattement de la roue
DT_C2 = [[-80,0.98],[-60,0.82],[-40,0.61],[-20,0.33],[0,0],[20,-0.40],[40,-0.87],[60,-1.42],[80,-2.08]];
DT_CM = [[-80,2.32],[-60,1.64],[-40,1.03],[-20,0.49],[0,0],[20,-0.42],[40,-0.79],[60,-1.08],[80,-1.31]];
DT_LX = 62; DT_LZ = 1.5;                     // mm de dessin par degré, par mm de débattement
module dt_plan(h=1, x=0) translate([x,0,0]) rotate([90,0,90]) linear_extrude(height=h) scale(1.25) children();
module dt_txt(t, p, s, a="center") translate(p) text(t, size=s, font="DejaVu Sans:style=Bold", halign=a, valign="center", $fn=8);
module dt_courbe2d(C) for (i=[0:len(C)-2]) hull() for (k=[0,1]) translate([-C[i+k][1]*DT_LX, C[i+k][0]*DT_LZ]) circle(3.6, $fn=16);
module dt_abaque_fond() dt_plan(4, -4) offset(r=12, $fn=32) offset(delta=-12) translate([-190,-190]) square([380,400]);
module dt_abaque_traits() { dt_plan(1) { translate([-160,-1]) square([320,2]); translate([-1,-132]) square([2,264]);
        for (g=[-2,-1,1,2]) translate([g*DT_LX-0.8,-5]) square([1.6,10]); for (d=[-80,-40,40,80]) translate([-5,d*DT_LZ-0.8]) square([10,1.6]);
        dt_txt("CARROSSAGE DE LA ROUE", [0,192], 15); dt_txt("selon le débattement", [0,171], 12);
        dt_txt("roue levée de 80 mm", [0,148], 12); dt_txt("roue descendue de 80 mm", [0,-147], 12);
        dt_txt("négatif", [140,-32], 12); dt_txt("positif", [-140,18], 12);
        for (g=[-2,-1]) dt_txt(str(abs(g),"°"), [g*DT_LX,-15], 12); for (g=[1,2]) dt_txt(str("−",g,"°"), [g*DT_LX,-15], 12); } }
module dt_abaque_double() { dt_plan(2) dt_courbe2d(DT_C2); dt_plan(1) dt_txt("double triangle", [96,-172], 12); dt_plan(2) translate([14,-172]) circle(6, $fn=24); }
module dt_abaque_mac() { dt_plan(2.6) dt_courbe2d(DT_CM); dt_plan(1) dt_txt("MacPherson", [-84,-172], 12); dt_plan(2) translate([-152,-172]) circle(6, $fn=24); }
