// Thème INJECTION DIRECTE ESSENCE — 4 cylindres transversal, injecteurs latéraux sous les conduits d'admission.
// Circuit sans retour : module de réservoir -> filtre -> pompe haute pression monopiston (came de l'arbre à cames
// d'admission, poussoir à galet, électrovanne de dosage) -> conduite rigide -> rampe avec capteur -> 4 injecteurs.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut. Unités : mm.
// Origine (celle de alimentation_injection.scad) : face d'admission x = 0, axe des conduits z = 0, milieu du moteur y = 0, entraxe 85.
// Cotes de la pompe : plan coté public d'une pompe monopiston 350 bar (corps Ø 51, centrage Ø 35, M14 x 1,5, vis à 33 mm de l'axe).
// Filtre, module et régulateur viennent de alimentation_injection.scad, déplacés par ALI_M et ALI_MA.
// Tout est en position montée ; l'éclaté est fait par le visualiseur.
include <alimentation_injection.scad>

// ============================================================ COTES
IDI_A = 20;                                     // inclinaison des injecteurs sur l'horizontale
IDI_D = [cos(IDI_A), 0, sin(IDI_A)];            // axe des injecteurs, du nez vers la rampe
IDI_E = [-IDI_D[2], 0, IDI_D[0]];               // perpendiculaire, vers le haut
IDI_TIP = [-62, 0, -72];                        // bout du nez, entre et sous les deux soupapes d'admission
function idi_s(s, e=0, y=0) = IDI_TIP + s*IDI_D + e*IDI_E + [0, y, 0];
IDI_SR = 118;                                   // axe de la rampe, le long de l'injecteur
IDI_R = idi_s(IDI_SR);
IDI_RY = [-152, 152];                           // bouts du corps de rampe
IDI_LUG = [-85, 85];                            // pattes de rampe, entre les conduits
IDI_CAM = [-29, 63];                            // arbre à cames d'admission (x, z), dans l'axe des queues de soupape
IDI_CB = 17;  IDI_CL = 4.5;                     // came de pompe : cercle de base et levée
IDI_GAL = 8;                                    // rayon du galet
IDI_ZP = IDI_CAM[1] + IDI_CB + 2*IDI_GAL + 1;   // appui du piston sur le poussoir (came au point bas)
IDI_FL = IDI_ZP + 33;                           // plan d'appui de la bride de pompe
IDI_P = [IDI_CAM[0], 166, IDI_FL];
function idi_az(a) = [cos(a), sin(a), 0];
IDI_ABR = 35;                                   // vis de bride : 35° et 215°
IDI_AEV = 75;                                   // électrovanne
IDI_ABP = 145;                                  // entrée basse pression
IDI_HP0 = IDI_P + [45, 0, 24.7];                // cône de la sortie haute pression
IDI_HP1 = [IDI_R[0], IDI_RY[1]+26, IDI_R[2]];   // cône de l'entrée de rampe
IDI_BP0 = IDI_P + 28*idi_az(IDI_ABP) + [0,0,24.7];
IDI_BP = IDI_BP0 + 22*idi_az(IDI_ABP);          // bout de l'embout basse pression
IDI_COU = IDI_BP + 40*idi_az(IDI_ABP);          // coude au-dessus du filtre
IDI_FM = [IDI_COU[0], IDI_COU[1], 55];          // milieu du filtre, vertical, sortie en haut
ALI_M = [-102.7237, 338, -76];                 // module : dessus du réservoir, dans le plan du filtre (nombre : évalué avant les cotes IDI_*)
ALI_MA = ALI_M + [0, -50, 26];                  // départ du module, vers le filtre
assert(abs(ALI_M[0]-IDI_FM[0]) < 0.01);
echo(rampe=IDI_R, bride_pompe=IDI_FL, galet_bas=IDI_ZP-2*IDI_GAL-1, haut_came=IDI_CAM[1]+IDI_CB);

module idi_x4(M) ali_poly([for (i=[0:3]) each ali_poses(M, idi_s(0, 0, ali_py(i)), IDI_D, IDI_E)]);
// repère local +Z -> axe injecteur, +X -> haut, +Y -> -Y véhicule
module idi_rep(y) multmatrix([[IDI_E[0],0,IDI_D[0],IDI_TIP[0]],[0,-1,0,y],[IDI_E[2],0,IDI_D[2],IDI_TIP[2]],[0,0,0,1]]) children();
// raccord mâle M14 à cône intérieur : bout à z = 0, corps vers -z
function idi_male(L=14) = [ali_revc([[2.2,-L-4],[7,-L-4],[7,-1],[6.2,0],[4.6,0],[2.2,-4.5]], 0.25, 32, 1), ali_revc(concat([[6.4,-L]], [for (k=[0:7]) each [[6.75,-L+0.2+1.5*k],[7.35,-L+0.95+1.5*k]]], [[6.4,-L+12.2]]), 0.04, 32, 1)];
// écrou de conduite haute pression pour tube Ø 8 : cône à z = 0, corps vers d
function idi_ecrou(p, d) = ali_poses([
    ali_loft([ali_cer(4.02,3.2), ali_cer(7.5,3.2), ali_cer(7.5,-9.4), ali_cer(8,-10), ali_hexp(8.8,-10), ali_hexp(9.81,-9.2), ali_hexp(9.81,4.2), ali_hexp(8.8,5), ali_cer(7.4,5), ali_cer(6.4,7), ali_cer(4.02,7)], true)], p, d);
function idi_cone(p, d) = ali_poses([ali_revc([[2.6,-2.6],[2.9,-2.6],[4.5,0.2],[5,0.7],[5,3],[2.6,3]], 0.3, 28, 1)], p, d);

// ============================================================ CONTEXTE TRANSLUCIDE
module idi_yz(x0, h) translate([x0,0,0]) multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) linear_extrude(height=h) children();
module idi_culasse() difference() {
    union() {
        translate([-49.3, 0, -16]) rbox_v([98, 372, 118], 7);
        translate([-46, 0, 65]) rbox_v([84, 366, 46], 12);                                         // couvre-arbre
        translate([IDI_P[0], IDI_P[1], 80]) linear_extrude(height=IDI_FL-80) idi_bride_2d(-0.6);   // tour de pompe
        for (i=[0:3]) idi_rep(ali_py(i)) { cylinder(r=13, h=61, $fn=48); translate([0, 24, 30]) cylinder(r=7.5, h=35, $fn=32); }
        for (y=IDI_LUG) idi_rep(y) translate([23, 0, 40]) cylinder(r=8, h=64, $fn=36);
    }
    for (i=[0:3]) {
        idi_rep(ali_py(i)) { translate([0,0,-12]) cylinder(r=4.2, h=60, $fn=36); translate([0,0,40]) cylinder(r=9.1, h=30, $fn=48); translate([0,24,38]) cylinder(r=3.1, h=40, $fn=20);
            translate([0,0,61.02]) cylinder(r=13.02, h=30, $fn=48);
            translate([0,0,64.95]) linear_extrude(height=30) hull() { circle(13, $fn=48); translate([0,24]) circle(9, $fn=32); } }   // dégagement de la bride
        translate([-98, ali_py(i), -76]) cylinder(r1=41, r2=18, h=18, $fn=64);                     // chambre
        translate([0, ali_py(i), 0]) rotate([0,-90,0]) scale([1,1.55,1]) cylinder(r=15.5, h=12, center=true, $fn=48);   // conduit
    }
    for (y=IDI_LUG) idi_rep(y) translate([23, 0, 76]) cylinder(r=3.1, h=40, $fn=20);
    translate([IDI_P[0], IDI_P[1], 60]) cylinder(r=13.05, h=80, $fn=64);                           // alésage du poussoir
    translate([IDI_P[0]+13, IDI_P[1], IDI_FL-20]) cube([3, 4.8, 80], center=true);                // rainure d'arrêt en rotation
    translate([IDI_P[0], IDI_P[1], IDI_FL-14]) cylinder(r=17.6, h=20, $fn=64);                     // centrage de la pompe
    translate([IDI_P[0], 0, IDI_CAM[1]]) rotate([90,0,0]) cylinder(r=23.8, h=364, center=true, $fn=56);
    for (a=[0,180]) translate(IDI_P + 33*idi_az(IDI_ABR+a) - [0,0,24]) cylinder(r=3.1, h=40, $fn=20);
}
module idi_soupapes() ali_poly([for (i=[0:3], d=[-1,1]) ali_pose(ali_rev([[0,0],[14,0],[14,1.6],[5,7],[2.9,13],[2.9,112],[0,112]], 1, 36), [-73, ali_py(i)+d*16.5, -72], [0.309, 0, 0.951])]);
IDI_PLS = [[-168,8],[-167,20],[-163,28],[-156,33],[-146,35],[128,35],[136,33],[143,28],[147,20],[148,8]];
module idi_collecteur() ali_poly(concat(
    [ali_loft([for (k=[0:70]) let(y=-175+5*k, h=k==0 || k==70 ? 8 : 9+12*pow(cos(90*(y-42.5)/42.5), 2)) [for (q=[[0.2,1],[8,1],[9.2,0.95],[9.2,-0.95],[8,-1],[0.2,-1]]) [q[0], y, q[1]*h+1.5]]])],
    [for (i=[0:3]) let(P=ali_fil([[5,0,1],[42,0,8],[92,0,40],[88,0,128]], 46, 12)) ali_plein([for (p=P) p+[0,ali_py(i),0]], [for (k=[0:len(P)-1]) let(t=k/(len(P)-1)) [15+3*t, 24-4*t]], 36)],
    [ali_plein([for (q=IDI_PLS) [88, q[0], 132]], [for (q=IDI_PLS) q[1]], 48)]));

// ============================================================ ARBRE À CAMES D'ADMISSION ET CAME DE POMPE
function idi_came_r(a) = IDI_CB + IDI_CL*pow((1-cos(4*a))/2, 1.25);                                // 4 bossages, creux face au poussoir
function idi_came_a(z, d, n=144) = [for (j=[0:n-1]) let(a=360*j/n) [(idi_came_r(a)-d)*cos(a), (idi_came_r(a)-d)*sin(a), z]];
module idi_arbre_cames() ali_poly(concat(
    [ali_pose(ali_rev([[0,0],[12,0],[12,344],[0,344]], 1, 40), [IDI_CAM[0], -168, IDI_CAM[1]], [0,1,0])],
    [for (i=[0:3], d=[-1,1]) let(a=[100,190,10,-80][i]) ali_pose(ali_poire_pl(16, 7, 13, -6.5, 6.5), [IDI_CAM[0], ali_py(i)+d*16.5, IDI_CAM[1]], [0,1,0], [cos(a),0,sin(a)])]));
module idi_came_pompe() ali_poly([ali_pose(ali_loft([idi_came_a(-6.5,0.7), idi_came_a(-5.8,0), idi_came_a(5.8,0), idi_came_a(6.5,0.7)]), [IDI_CAM[0], IDI_P[1], IDI_CAM[1]], [0,1,0], [0,0,1])]);

// ============================================================ POMPE HAUTE PRESSION (repère : appui de bride à z = 0)
module idi_bride_2d(d=0) offset(delta=-d) difference() {
    offset(r=-7, $fn=48) offset(delta=7, $fn=48) { circle(28, $fn=96); hull() for (a=[0,180]) rotate(IDI_ABR+a) translate([33,0]) circle(10.5, $fn=48); }
    for (a=[0,180]) rotate(IDI_ABR+a) translate([33,0]) circle(3.4+d*2, $fn=28);
}
module idi_pompe_bride() translate(IDI_P) for (e=[0, 0.6]) translate([0,0,0.6-e]) linear_extrude(height=4.15+2*e) idi_bride_2d(0.6-e);
module idi_pompe(M) ali_poly(ali_poses(M, IDI_P));
// corps usiné, centrage, bossages et raccords
module idi_pompe_corps() idi_pompe(concat(
    [ali_rev([[0,-9.8],[16.6,-9.8],[17.5,-9],[17.5,-6.2],[15.4,-6.2],[15.4,-2.6],[17.5,-2.6],[17.5,0.4],[24,0.4],[24,6.2],[25.5,7.4],[25.5,36.4],[24.6,37.2],[24.6,38.6],[0,38.6]], 0.35, 72, 1)],
    [ali_rev([[0,-15],[8.4,-15],[8.4,-13],[10.6,-12],[10.6,-9],[0,-9]], 0.4, 40, 1)],
    ali_poses(concat([ali_rev([[0,18],[10.5,18],[10.5,28.4],[9.6,29.4],[0,29.4]], 0.6, 36, 2)]), [0,0,24.7], idi_az(0)),
    ali_poses(idi_male(), [45,0,24.7], idi_az(0)),
    ali_poses([ali_rev([[0,18],[9,18],[9,27.2],[8,28],[0,28]], 0.6, 36, 2)], [0,0,24.7], idi_az(IDI_ABP)),
    // limiteur de pression (bouchon serti)
    ali_poses([ali_rev([[0,18],[8.2,18],[8.2,28.6],[7.4,29.4],[4.6,29.4],[4.6,28.4],[0,28.4]], 0.5, 36, 1)], [0,0,22], idi_az(-62)),
    // collet de l'électrovanne
    ali_poses([ali_rev([[0,16],[13.6,16],[13.6,28],[0,28]], 0.6, 48, 2)], [0,0,24], idi_az(IDI_AEV))));
// amortisseur de pulsations : chapeau embouti, soudé sur le corps
module idi_pompe_amortisseur() idi_pompe([ali_rev([[0,38],[26.4,38],[26.4,49],[23.4,53.2],[14,53.8],[13,52.8],[0,52.8]], 1.6, 72, 4), ali_tore(25.9, 0.7, 38.2, 72, 8)]);
module idi_pompe_embout() ali_poly([ali_embout(IDI_BP0, idi_az(IDI_ABP), 22)]);
// piston et coupelle ; ressort de rappel
module idi_pompe_piston() idi_pompe([ali_rev([[0,-33],[2.6,-33],[3.6,-32.2],[3.6,-14],[0,-14]], 0.4, 28, 2), ali_revc([[3.5,-31.8],[8.4,-31.8],[11.2,-30.6],[11.2,-28.8],[8,-29.6],[3.5,-29.6]], 0.4, 44, 1)]);
module idi_pompe_ressort() translate(IDI_P + [0,0,-30]) ressort(9.6, 1.35, 5, 18.6, 30, 12);
module idi_pompe_hp_joint() idi_pompe([ali_tore(16.6, 1.15, -4.4, 64, 12)]);
module idi_pompe_hp_vis() ali_poly([for (a=[0,180]) each ali_poses(ali_vis(6, 26, 10), IDI_P + 33*idi_az(IDI_ABR+a) + [0,0,5.35])]);

// ============================================================ POUSSOIR À GALET (z = 0 : appui du piston)
module idi_pous(M) ali_poly(ali_poses(M, [IDI_P[0], IDI_P[1], IDI_ZP]));
module idi_poussoir() idi_pous(concat(
    [ali_revc([[11.4,-5],[12.95,-5],[12.95,9],[11.4,9]], 0.4, 64, 2), ali_rev([[0,-0.9],[11.6,-0.9],[11.6,0.9],[4,0.9],[4,0],[0,0]], 0.2, 48, 1)],
    [for (s=[-1,1]) ali_pose(ali_loft([for (z=[0, 0.4, 1.8, 2.2]) let(c=z==0 || z==2.2 ? 0.4 : 0) ali_rr(z, 6-c, 6.4-c, 4, 6)]), [0, s*7.3-1.1, -6.6], [0,1,0], [1,0,0])],
    [ali_pose(ali_bloc_r(1.2, 2.2, 8, 0.8, 0.5, -4), [13, 0, 0])]));
module idi_poussoir_galet() idi_pous([ali_pose(ali_revc([[3,-5],[IDI_GAL-0.6,-5],[IDI_GAL,-4.4],[IDI_GAL,4.4],[IDI_GAL-0.6,5],[3,5]], 0.2, 56, 1), [0,0,-IDI_GAL-1], [0,1,0]),
    ali_pose(ali_rcyl(2.9, 17.6, 0.4, 28, -8.8), [0,0,-IDI_GAL-1], [0,1,0])]);

// ============================================================ ÉLECTROVANNE DE DOSAGE
module idi_evd(M) ali_poly(ali_poses(M, IDI_P + [0,0,24], idi_az(IDI_AEV), [0,0,1]));
module idi_electrovanne_dosage() idi_evd([ali_rev([[0,28.1],[14.6,28.1],[14.6,30.6],[13,31.2],[13,45],[12,46],[0,46]], 0.7, 56, 3), ali_rev([[0,45],[6,45],[6,48.6],[0,48.6]], 0.6, 32, 2)]);
module idi_electrovanne_plastique() idi_evd(concat([ali_revc([[12.8,33],[14.9,33],[14.9,44],[12.8,44]], 0.8, 56, 2)],
    [ali_pose(ali_bloc_r(5.4, 8.6, 9, 2.2, 0.8, 11), [0,0,38.5], [1,0,0.25], [0,0,1])], ali_conn([18.4,0,40.4], [1,0,0.25], [0,0,1], 5, 8.2, 18)));

// ============================================================ CONDUITE HAUTE PRESSION (acier Ø 8, écrous et cônes)
IDI_LHP = [IDI_HP0, [IDI_HP1[0], IDI_HP0[1], IDI_HP0[2]], [IDI_HP1[0], IDI_HP1[1]+42, IDI_HP0[2]-52], IDI_HP1+[0,42,0], IDI_HP1];
module idi_conduite_hp() ali_poly(concat([ali_tube(ali_fil(IDI_LHP, 22, 14), 4, 2.6, 28)], idi_cone(IDI_HP0, [1,0,0]), idi_cone(IDI_HP1, [0,1,0])));
module idi_conduite_hp_ecrous() ali_poly(concat(idi_ecrou(IDI_HP0, [1,0,0]), idi_ecrou(IDI_HP1, [0,1,0])));
echo(cintrage_hp=ali_rcint(IDI_LHP, 22));

// ============================================================ RAMPE (acier forgé) ET CAPTEUR
function idi_rampe_r(y) = 9.8 + 2.2*max([for (q=[-127.5,-85,-42.5,42.5,85,127.5]) let(t=abs(y-q)) t < 15 ? pow(cos(6*t), 2) : 0]);
module idi_rampe() ali_poly(concat(
    [ali_pose(ali_loft(concat([ali_cer(8.6, -152, 48)], [for (y=[for (k=[0:150]) -151+302*k/150]) ali_cer(idi_rampe_r(y), y, 48)], [ali_cer(8.6, 152, 48)])), [IDI_R[0], 0, IDI_R[2]], [0,1,0])],
    // coupelles d'injecteur
    [for (i=[0:3]) let(p=idi_s(0, 0, ali_py(i))) each ali_poses([ali_revc([[7.35,91.6],[10,91.6],[10.8,92.6],[10.8,104],[7.35,104]], 0.35, 44, 2), ali_rev([[0,103.5],[10.8,103.5],[9.6,108],[9.6,114],[0,114]], 1, 44, 3)], p, IDI_D, IDI_E)],
    // pattes : oeil percé et voile
    [for (y=IDI_LUG) each ali_poses([ali_pose(ali_revc([[3.4,104.1],[8,104.1],[8,115],[3.4,115]], 0.7, 40, 2), [23,0,0]), ali_pose(ali_bloc_r(5, 5, 9, 2, 1.2, 105), [11.4,0,0])], idi_s(0, 0, y), IDI_D, IDI_E)],
    // entrée haute pression et bossage du capteur
    ali_poses(concat([ali_rev([[0,-30],[10.2,-30],[10.2,-19],[9,-17.6],[0,-17.6]], 0.7, 40, 2)], idi_male()), IDI_HP1, [0,1,0]),
    [ali_pose(ali_revc([[6.05,0.5],[10.6,0.5],[10.6,10],[9.6,11],[6.05,11]], 0.5, 44, 2), [IDI_R[0], IDI_RY[0]+1, IDI_R[2]], [0,-1,0])]));
module idi_rampe_vis() ali_poly([for (y=IDI_LUG) each ali_poses(ali_vis(6, 30, 10), idi_s(115, 23, y), IDI_D, [0,1,0])]);
IDI_CP = [IDI_R[0], IDI_RY[0]-10, IDI_R[2]];
module idi_capteur_pression() ali_poly(ali_poses([ali_filet(6, -9, 0.5, 1.5, 28), ali_hexa(24, 8, 0.3), ali_rev([[0,8],[10.6,8],[10.6,18],[9.8,19],[0,19]], 0.6, 44, 2)], IDI_CP, [0,-1,0], [0,0,1]));
module idi_capteur_pression_plastique() ali_poly(ali_poses(concat([ali_rev([[0,18.5],[9.2,18.5],[9.2,25],[7,27],[0,27]], 0.8, 40, 2)], ali_conn([0,0,24], [0,0,1], [1,0,0], 5.4, 8, 20)), IDI_CP, [0,-1,0], [0.5,0,0.87]));

// ============================================================ INJECTEURS (repère : bout du nez à z = 0, rampe vers +z)
module idi_injecteurs() idi_x4([
    ali_rev([[0,-0.4],[1.6,-0.2],[2.7,0.5],[3.1,1.6],[3.85,2.2],[3.85,4],[3.2,4.2],[3.2,7.8],[3.85,8],[3.85,38.5],[4.6,40.6],[8.2,42],[8.7,43],[8.7,56],[8.1,56.6],[8.1,58.4],[8.7,59],[8.7,61.4],[10.4,61.8],[10.4,65],[6.2,65],[6.2,73],[0,73]], 0.25, 44, 1),
    ali_rev([[0,83],[4.7,83],[4.7,94.6],[6.6,95.2],[6.6,96],[4.7,96.4],[4.7,101.2],[6.6,101.8],[6.6,102.6],[6,103.2],[2.4,103.2],[2.4,99],[0,99]], 0.2, 36, 1)]);
module idi_injecteurs_trous() idi_x4([for (a=[0:60:300]) ali_pose(ali_rcyl(0.36, 0.5, 0, 10), [1.75*cos(a), 1.75*sin(a), -0.15], [cos(a), sin(a), -1.6])]);
module idi_injecteurs_plastique() idi_x4(concat(
    [ali_rev([[0,72],[8.6,72],[9,73],[9,82],[6.6,86],[5.6,86.8],[0,86.8]], 0.7, 40, 2), ali_pose(ali_bloc_r(4.6, 5.8, 8, 1.8, 0.7, 5), [0,0,77.5], [0,-1,0.32], [1,0,0])],
    ali_conn([0,-12,81.4], [0,-1,0.32], [1,0,0], 4.6, 6.8, 16)));
module idi_joints_ptfe()       idi_x4([ali_revc([[3.24,4.3],[4.15,4.3],[4.15,7.7],[3.24,7.7]], 0.2, 44, 1)]);
module idi_joints_decouplage() idi_x4([ali_revc([[4.8,40.1],[8.8,40.1],[8.8,41.2],[7.4,41.6],[4.8,40.7]], 0.12, 44, 1)]);
module idi_joints_haut()       idi_x4([ali_tore(5.95, 1.35, 99.6, 44, 14)]);
module idi_joints_appui()      idi_x4([ali_revc([[4.8,96.6],[7.2,96.6],[7.2,98.1],[4.8,98.1]], 0.2, 44, 1)]);
// brides : fourche sur le collet de l'injecteur, une vis dans le bossage de la culasse
module idi_bride_inj_2d(d=0) offset(delta=-d) difference() {
    hull() { circle(12, $fn=56); translate([0,24]) circle(8, $fn=40); }
    circle(6.6, $fn=48); translate([-6.6,-20]) square([13.2,20]);
    translate([0,24]) circle(3.4, $fn=28);
}
module idi_brides() for (i=[0:3]) idi_rep(ali_py(i)) for (e=[0, 0.7]) translate([0,0,65.75-e]) linear_extrude(height=4.6+2*e) idi_bride_inj_2d(0.7-e);
module idi_brides_vis() ali_poly([for (i=[0:3]) each ali_poses(ali_vis(6, 28, 10), idi_s(71.05, 0, ali_py(i)-24), IDI_D, IDI_E)]);

// ============================================================ BASSE PRESSION : FILTRE VERTICAL ET CONDUITES
module idi_filtre_rep() translate(IDI_FM) rotate([0,0,180]) rotate([90,0,0]) translate(-ALI_FM) children();
module idi_filtre()        idi_filtre_rep() ali_filtre_carburant();
module idi_filtre_embouts() idi_filtre_rep() ali_filtre_embouts();
module idi_filtre_collier() idi_filtre_rep() ali_filtre_carburant_collier();
IDI_FO = IDI_FM + [0,0,60];  IDI_FI = IDI_FM - [0,0,60];
IDI_L1 = [ALI_MA-[0,8,0], [IDI_FM[0], IDI_FM[1], ALI_MA[2]], IDI_FI-[0,0,8]];
IDI_L2 = [IDI_FO+[0,0,8], IDI_COU, IDI_BP+8*idi_az(IDI_ABP)];
echo(cintrage_bp=[ali_rcint(IDI_L1, 30), ali_rcint(IDI_L2, 26)]);
// k = 0 : module vers filtre ; k = 1 : filtre vers pompe
module idi_conduites_bp(k) ali_poly([k == 0 ? ali_tube(ali_fil(IDI_L1, 30, 14), 4, 2.8, 24) : ali_tube(ali_fil(IDI_L2, 26, 14), 4, 2.8, 24)]);
module idi_conduites_bp_raccords(k) ali_poly(k == 0 ? concat(ali_raccord(ALI_MA, [0,-1,0]), ali_raccord(IDI_FI, [0,0,-1], [1,1,0]))
    : concat(ali_raccord(IDI_FO, [0,0,1], [1,1,0]), ali_raccord(IDI_BP, idi_az(IDI_ABP))));
