// Thème COMMANDE DE FREINAGE — pédale, servo-frein à dépression 9", maître-cylindre tandem Ø 22,2, bocal et bouchon à
// capteur de niveau, clapet et flexible de dépression, pompe à vide à palette, conduites Ø 4,75, groupe ABS/ESP, contacteur.
// Repère : X vers l'avant, Y vers la gauche, Z vers le haut. Origine : sur l'axe du servo-frein, au plan du tablier (x = 0) ;
// compartiment moteur en +X, habitacle en -X. Pièces en position montée ; l'éclaté est fait par le visualiseur.
// Pièces de révolution : module em (z local = +X, angle 0 = +Y, angle 90 = +Z). Maillages rfm_* et em_* : refroidissement.scad
// et embrayage.scad ; booléens seulement là où une pièce est percée.
//
// RÉUTILISATION (commande_frein_ve) : « use <commande_frein.scad> », puis placer par translate() :
//   cf_maitre_cylindre / cf_mc_*           bride en x = CF_SF, axe y = z = 0 ; sorties côté -Y, bocal vers +Z
//   cf_bocal, cf_bocal_liquide, cf_bocal_reperes, cf_bocal_joints, cf_bouchon*   même repère que le maître-cylindre
//   cf_abs_*                               centre du bloc CF_ABS_C, orifices sur le dessus, moteur vers +X
//   cf_conduite(P), cf_ecrous(P)           un tube et ses écrous entre deux orifices : P = suite de points, faces d'orifice aux bouts
//   cf_pedale, cf_pedale_patin, cf_pedalier, cf_chape, cf_contacteur             axe de chape en CF_PEDAL_M
include <embrayage.scad>

CF_SR      = 112.5;               // rayon du servo (Ø 230 hors sertissage, 9 pouces)
CF_SF      = 122;                 // face avant du servo = bride du maître-cylindre
CF_STUD_Y  = 45;                  // goujons du maître-cylindre (entraxe 90)
CF_G       = 40;                  // goujons de tablier : 4 sur un carré de 80
CF_MC_END  = 274;                 // bout du maître-cylindre
CF_SEATS   = [176, 228];          // logements du bocal (x)
CF_SEAT_Z  = 25;                  // dessus de ces logements
CF_PORTS   = [197, 247];          // sorties vers le groupe ABS (x), côté -Y
CF_PORT_Y  = -29;                 // face de ces sorties
CF_BO      = [203, 0];            // bocal : centre (x, y) ;  goulot et flotteur :
CF_GO      = [226, 0];
CF_VALVE   = [121.7, 36, 45];     // clapet de dépression, sur la face avant
CF_PEDAL_P = [-95, 0, 120];       // axe de pédale
CF_PEDAL_M = [-123, 0, 0];        // axe de chape de la tige de poussée
CF_PEDAL_E = [-172, 0, -172];     // patin
CF_ABS_C   = [300, -190, -90];    // centre du bloc hydraulique (44 x 104 x 84)
CF_ABS_Z   = CF_ABS_C[2] + 42;
CF_VP_C    = [402, 187, 60];      // pompe à vide : axe d'arbre à cames (parallèle à Y), mi-épaisseur

function cf_unit(v) = v / norm(v);
module cf_x() rotate([0,90,0]) children();                              // z local -> +X
module cf_py() rotate([-90,0,0]) children();                            // z local -> +Y
module cf_ny() rotate([90,0,0]) children();                             // z local -> -Y
function cf_b(r, r0, r1) = (r<=r0 || r>=r1) ? 0 : pow(sin(180*(r-r0)/(r1-r0)), 2);
function cf_g(a, n, p=4) = pow(max(0, cos(n*a)), p);
// profil de tôle dont les nervures embouties (n, hauteur h) courent entre les rayons r0 et r1
function cf_embouti(T, a, n, h, r0, r1) = [for (p=T) [p[0], p[1] + h*cf_g(a, n)*cf_b(p[0], r0, r1)]];
// goujon fileté : z local de 0 (embase) à L
function cf_goujon(r, L, re=8, he=3, lf=20) = rfm_rev(concat([[0,-he],[re-0.6,-he],[re,-he+0.6],[re,-0.5],[re-0.5,0],[r,0],[r,L-lf]],
    [for (i=[0:floor((lf-1.5)/1.25)-1]) each [[r-0.55,L-lf+0.6+i*1.25],[r,L-lf+1.2+i*1.25]]], [[r-0.8,L],[0,L]]), 18);
// écrou à embase, appui en z = 0
function cf_ecrou_emb(r, s, h, e=0) = rfm_j([em_rev([[r,0],[s*0.74,0,0.4],[s*0.74,1.2,0.4],[s*0.6,2],[r,2]], 36, 2),
    rfm_loft(let(c=s/sqrt(3)) [for (q=[[r,1.5],[c,1.5],[c,h-1],[c*0.9,h],[r+0.6,h],[r,h-0.6]]) [for (i=[0:23]) let(a=i*15, f=q[0]<=r+0.7 ? 1 : cos(30)/cos((a%60)-30)) q[0]*f*[cos(a),sin(a),0]+[0,0,q[1]]]], true)]);

// ======================================================= SERVO-FREIN : deux coques serties, membrane, piston, valve, ressort
CF_COQUE_AR = em_tole([[25,-34],[25,4.8,2],[62,4.8,3],[74,10,6],[104,22,10],[111.6,34,5],[111.6,46,1.4],[117.6,46]], 1.5, 3);
CF_COQUE_AV = em_tole([[118.9,43.4],[118.9,50.2,1],[112.4,50.2,1.4],[112.4,88,12],[101,106,12],[68,121.2,9],[30,121.2,2],[27,118,1.5],[19.6,118]], 1.5, 3);
module cf_servo_coque_ar() em(em_tour(function(a) cf_embouti(CF_COQUE_AR, a, 8, -2.6, 68, 106), 112));
module cf_servo_coque_av() difference() {
    em(rfm_j([em_tour(function(a) cf_embouti(CF_COQUE_AV, a, 8, 3, 64, 111), 112)]));
    translate(CF_VALVE) cf_x() cylinder(r=9.5, h=30, center=true, $fn=48);
}
module cf_servo_sertissage() em(rfm_j([for (k=[0:11]) em_secteur(113.4, 119.5, k*30-6, k*30+6, 42.6, 44.4, 8)]));      // languettes rabattues
module cf_servo_goujons_ar() em(rfm_j([for (s=[-1,1], t=[-1,1]) rfm_t(cf_goujon(4, 30, 9, 2.6), [[1,0,0,s*CF_G],[0,-1,0,t*CF_G],[0,0,-1,4],[0,0,0,1]])]));
module cf_servo_goujons_av() em(rfm_j([for (s=[-1,1]) rfm_t(cf_goujon(4, 27, 9, 2.6, 16), em_tr([s*CF_STUD_Y,0,122]))]));
module cf_servo_ecrous() em(rfm_j([for (s=[-1,1], t=[-1,1]) rfm_t(cf_ecrou_emb(4, 13, 8), [[1,0,0,s*CF_G],[0,-1,0,t*CF_G],[0,0,-1,-4.6],[0,0,0,1]])]));   // côté habitacle
module cf_servo_joint() translate([1.8,0,0]) cf_x() linear_extrude(height=3.4, center=true) difference() {                   // joint mousse sur le tablier
    rrect(112, 112, 18); circle(r=27, $fn=72); for (s=[-1,1], t=[-1,1]) translate([s*CF_G, t*CF_G]) circle(r=4.4, $fn=24); }
CF_PLATEAU  = em_tole([[29.5,23.4],[62,23.4,5],[76,29.5,6],[98,34,4],[102,39]], 1.4, 4);
CF_MEMBRANE = em_tole([[21.5,21.2],[63,21.2,5],[77,27.4,6],[99,31.8,4],[103,40,2.5],[107.6,40,2.5],[109,47.9,1.6],[117.2,47.9]], 1.7, 3);
module cf_servo_plateau()  em(em_tour(function(a) cf_embouti(CF_PLATEAU, a, 6, 2.2, 64, 98), 96));
module cf_servo_membrane() em(rfm_j([em_tour(function(a) cf_embouti(CF_MEMBRANE, a, 6, 2.2, 64, 98), 96), em_tore(115.4, 1.3, 47.95, 96, 8)]));
// corps de valve moulé : fût guidé par la coque arrière, collerette, canaux de dépression et d'air, logement du disque de réaction
module cf_servo_valve_corps() em_ax() difference() {
    union() {
        rfm(em_rev([[17,-58,0.5],[20,-58,1],[20,14,1],[21.4,16],[21.4,22.2],[34,24.2,1.5],[34,29,2],[23,31,3],[20,40,2],[13.3,40,1],[13.3,30],[10.5,30],[10.5,8],[17,2]], 72, 2));
        for (k=[0:11]) rotate(k*30) translate([26.5,0,29]) rfm(rfm_box(12, 2, -1, 4.6, 0.8, 0.3, 0.8, 2, 2));
    }
    for (a=[45,135,225,315]) rotate(a) translate([27,0,20]) cylinder(r=3, h=20, $fn=20);
    for (a=[0,180]) rotate(a) translate([18,0,9]) cube([12,9,5], center=true);
}
module cf_servo_bague() em(em_rev([[20.05,-31,0.4],[24.2,-31,0.4],[24.2,-20,0.4],[22,-20,0.4],[21.4,-24],[21.4,-27],[20.05,-29]], 72, 2));     // joint de guidage
module cf_servo_reaction() em(em_rev([[0,30.2],[13.1,30.2,0.8],[13.1,35.2,0.8],[0,35.2]], 48, 3));                                         // disque de réaction
module cf_servo_poussoir() em(em_rev([[0,35.3],[13,35.3,0.6],[13,39,1.5],[8,41,2],[6,45,2],[6,108,0.6],[4.2,109],[4.2,113],[3,114.3,0.8],[0,115.3]], 48, 4));
module cf_servo_ressort() translate([24.3,0,0]) cf_x() rfm(rfm_helice(47, 36, 1.9, 5.6, 96, 32, 7));
// tige de commande et valve : plongeur, clapet caoutchouc, ressorts, filtre
CF_TB = CF_PEDAL_M[0] + 14.5;
module cf_servo_tige() em(rfm_j([
    em_rev(concat([[0,CF_TB],[3.9,CF_TB]], [for (i=[0:13]) each [[4,CF_TB+0.8+i*1.5],[3.4,CF_TB+1.55+i*1.5]]], [[4,CF_TB+22],[4.6,CF_TB+23],[4.6,2],[3.4,4]], [for (i=[0:8]) let(a=-55+145*i/8) [i==8?0:5.6*cos(a), 9+5.6*sin(a)]]), 32, 1),
    em_rev([[5.7,5,0.4],[9.9,5,0.8],[9.9,8,0.8],[7.4,9.5],[7.4,14,0.6],[10,15,0.6],[10,27,0.8],[7,29.8,0.8],[0,29.8],[0,16],[5.7,13]], 48, 2),
    rfm_t(cf_ecrou_emb(4, 13, 6.5), em_tr([0,0,CF_TB+7.55]))]));
module cf_servo_clapet() em(em_rev([[5.8,-1.6,0.5],[15.2,-1.6,0.7],[15.2,1.2,0.6],[13,1.8,1],[12,-4,1.5],[13,-9,1.5],[16.4,-12,0.6],[16.4,-15,0.5],[12.4,-15,0.8],[10.6,-9,1.5],[9.6,-4,1.5],[5.8,-4,0.6]], 44, 1));
module cf_servo_ressort_valve() translate([-37,0,0]) cf_x() rfm(rfm_j([rfm_helice(8.2, 12, 0.8, 5, 22, 28, 8), rfm_rev([[4.7,-1.6],[9.6,-1.6],[9.6,0],[4.7,0]], 36)]));
module cf_servo_filtre() em(em_rev([[4.8,-55,0.8],[16.8,-55,0.8],[16.8,-43,0.8],[4.8,-43,0.8]], 60, 2));
module cf_servo_soufflet() let(n=36, f=function(t) 29.4 - 3.9*t + 1.8*cos(360*6*t)) em(rfm_rev(concat(
    [for (i=[0:n]) [f(i/n)+0.8, -7-52*i/n]], [[24.5,-61.5],[20,-63.5],[9,-63.5],[7,-66],[5.4,-66],[4.7,-64.5],[4.7,-61.5],[19,-61.3],[22.4,-59.5]],
    [for (i=[n:-1:0]) [i<=3 ? 25.65 : max(20.4,f(i/n)-0.6), -7-51.4*i/n]]), 52));
// chape en U vissée sur la tige, axe et agrafe
module cf_chape() translate(CF_PEDAL_M) {
    difference() {
        rotate([90,0,0]) linear_extrude(height=22, center=true) offset(r=2) offset(delta=-2) union() { circle(r=9, $fn=48); translate([-1,-8.5]) square([23,17]); }
        translate([-3,0,0]) cube([33,9.4,30], center=true);
    }
}
module cf_chape_axe() rfm(rfm_t(rfm_j([em_rev([[0,-15],[6.4,-15,0.8],[6.4,-12.4,0.6],[4,-12.4],[4,12,0],[3.2,12.6],[3.2,14],[4,14.6],[4,16.4,0.8],[0,16.4]], 36, 3), em_rev([[3.3,12.8,0.2],[7.6,12.8,0.3],[7.6,13.8,0.3],[3.3,13.8,0.2]], 30, 1)]), rfm_o(CF_PEDAL_M, [0,1,0])));

// ======================================================= MAÎTRE-CYLINDRE TANDEM : corps percé, deux pistons, coupelles, ressorts
module cf_mc_bride2d() difference() {
    hull() { for (s=[-1,1]) translate([s*CF_STUD_Y,0]) circle(11.5, $fn=48); circle(24, $fn=72); }
    for (s=[-1,1]) translate([s*CF_STUD_Y,0]) circle(4.4, $fn=32); circle(12, $fn=48);
}
module cf_maitre_cylindre() difference() {
    union() {
        em_ax() { translate([0,0,CF_SF+1]) linear_extrude(height=9) cf_mc_bride2d(); translate([0,0,CF_SF]) linear_extrude(height=11) offset(delta=-1) cf_mc_bride2d(); }
        em(em_rev([[10,97,0.4],[16.4,97,1],[16.4,112,0.6],[18.6,113,0.6],[18.6,CF_SF+13],[23,CF_SF+11],[19.5,CF_SF+18,6],[18,CF_SF+34,3],[18,214],[17,218,2],[17,262,1],[15,268,3],[14.4,CF_MC_END,1.2],[10,CF_MC_END]], 72, 3));
        hull() { translate([CF_SF+10,0,-20]) cf_x() cylinder(r=3.2, h=1, $fn=24); translate([255,0,-15.5]) cf_x() cylinder(r=2.6, h=1, $fn=24); }      // nervure de fonderie
        for (s=[-1,1]) hull() { translate([CF_SF+10,s*27,0]) cf_x() cylinder(r=2.6, h=1, $fn=20); translate([CF_SF+46,s*15.5,0]) cf_x() cylinder(r=2, h=1, $fn=20); }
        for (x=CF_SEATS) translate([x,0,0]) rfm(em_rev([[0,8],[17,8],[14.5,16,3],[14.5,CF_SEAT_Z,1],[0,CF_SEAT_Z]], 44, 2));                          // logements du bocal
        for (x=CF_PORTS) translate([x,0,0]) cf_ny() rfm(em_rev([[0,6],[13,6],[10,17,4],[10,-CF_PORT_Y,0.8],[0,-CF_PORT_Y]], 40, 2));                       // bossages de sortie
        translate([202,0,18]) rbox([12,12,14], 2, 16);                                                                                         // patte du bocal
    }
    em_ax() { translate([0,0,90]) cylinder(d=22.24, h=172, $fn=72); translate([0,0,96.5]) cylinder(r=12.4, h=3, $fn=48); translate([0,0,250]) cylinder(r=6, h=40, $fn=40); }
    for (x=CF_SEATS) translate([x,0,13]) { cylinder(r=10.4, h=30, $fn=44); translate([-4,0,-8]) cylinder(r=2.6, h=12, $fn=20); }
    for (x=CF_PORTS) translate([x,CF_PORT_Y+12,0]) cf_ny() { cylinder(r=5, h=20, $fn=32); translate([0,0,-10]) cylinder(r=2.2, h=12, $fn=20); translate([0,0,11.2]) cylinder(r1=5, r2=6, h=1, $fn=32); }
}
module cf_mc_bouchon() em(rfm_j([em_rev([[0,262.2],[5.9,262.2,0.5],[5.9,CF_MC_END],[9.6,CF_MC_END+0.05],[9.6,CF_MC_END+1.2,0.4],[0,CF_MC_END+1.2]], 48, 2),
    rfm_t(rfm_ext([for (i=[0:5]) 7.6*[cos(60*i),sin(60*i)]], CF_MC_END+1, CF_MC_END+6, 0.7), em_tr([0,0,0]))]));
module cf_mc_ecrous() em(rfm_j([for (s=[-1,1]) rfm_t(cf_ecrou_emb(4, 13, 8), em_tr([s*CF_STUD_Y,0,CF_SF+11.05]))]));
module cf_mc_joint() em(em_tore(17.5, 1.05, 111, 56, 8));                                                         // joint torique servo / maître-cylindre
module cf_mc_circlip() em(rfm_j([em_rev([[9.6,96.8,0.3],[12.3,96.8,0.3],[12.3,98.2,0.3],[9.6,98.2,0.3]], 60, 2, 20, 340), for (s=[-1,1]) rfm_t(em_rev([[0.9,96.8],[2.2,96.8],[2.2,98.2],[0.9,98.2]], 20, 1), em_rz(s*22)*em_tr([10.2,0,0]))]));
// pistons : jupe, gorges des coupelles, épaulement ; zp = face arrière
function cf_piston(z, L, creux) = em_rev(concat(creux ? [[0,z+15],[5.4,z+13],[5.4,z,0.6]] : [[0,z]],
    [[11,z,0.8],[11,z+6,0.3],[8,z+6],[8,z+11],[11,z+11,0.3],[11,z+15,1],[8.4,z+17,1.5],[8.4,z+L-16,1.5],[11,z+L-14,1],[11,z+L-10,0.3],[8,z+L-10],[8,z+L-5],[9.6,z+L-5,0.3],[9.6,z+L-3,0.5],[5,z+L-3],[5,z+L,0.6],[0,z+L]]), 56, 1);
function cf_coupelle(z, s=1) = em_rev([for (p=[[8.05,0.3,0.4],[8.05,4.7,0.3],[9,4.7,0.3],[9.4,2.4,0.5],[10.4,4.6,0.2],[11.35,4.7,0.3],[11,0.3,0.6]]) [p[0], z+2.5+s*(p[1]-2.5), p[2]]], 44, 1);
CF_P1 = 101;  CF_P2 = 176;                          // piston primaire (poussé par le servo), piston secondaire (flottant)
module cf_mc_piston1() em(cf_piston(CF_P1, 46, true));
module cf_mc_piston2() em(cf_piston(CF_P2, 44, false));
module cf_mc_coupelles1() em(rfm_j([cf_coupelle(CF_P1+6), cf_coupelle(CF_P1+36)]));
module cf_mc_coupelles2() em(rfm_j([cf_coupelle(CF_P2+6,-1), cf_coupelle(CF_P2+34)]));
module cf_mc_ressort1() translate([CF_P1+43.4,0,0]) cf_x() rfm(rfm_helice(7.4, 7.4, 1.1, 5.5, 31.7, 20, 6));
module cf_mc_ressort2() translate([CF_P2+41.4,0,0]) cf_x() rfm(rfm_helice(7.4, 7.4, 1.1, 6.5, 44, 20, 6));

// ======================================================= BOCAL ET BOUCHON À CAPTEUR DE NIVEAU
// sections [z, longueur, largeur, rayon, décalage x] : fond en pente, ceinture de soudure, dôme
function cf_pente(i, c) = (i<=1 || i>=len(CF_BOC0)-1 || (i>=5 && i<=8)) ? 0 : (CF_BOC0[i+1][c]-CF_BOC0[i-1][c])/(CF_BOC0[i+1][0]-CF_BOC0[i-1][0]);
CF_BOC0 = [[39,74,34,12,0],[40.2,80,40,14,0],[44,88,50,16,0],[50,94,58,18,0],[58,97,62,19,0],[75.5,99,64,19,0],[76,103,68,20,0],[78.4,103,68,20,0],[79,99,64,19,0],[90,97,62,20,0],[97,90,56,22,0],[101.5,78,46,20,2],[103.5,64,42,20,6]];
CF_BOC = [for (i=[0:len(CF_BOC0)-2], k=[0:(CF_BOC0[i+1][0]-CF_BOC0[i][0] > 3.5 ? 3 : 0)]) let(n=(CF_BOC0[i+1][0]-CF_BOC0[i][0] > 3.5 ? 4 : 1), u=k/n, G=function(j) CF_BOC0[max(0,min(len(CF_BOC0)-1,j))],
    a=G(i), b=G(i+1)) concat([a[0]+(b[0]-a[0])*u], [for (c=[1:4]) let(h=u*u*(3-2*u), d0=cf_pente(i,c)*(b[0]-a[0]), d1=cf_pente(i+1,c)*(b[0]-a[0])) (1-h)*a[c]+h*b[c] + d0*u*(1-u)*(1-u) - d1*u*u*(1-u)]), CF_BOC0[len(CF_BOC0)-1]];
function cf_boc(e, z0=-99, z1=999) = [for (s=CF_BOC) if (s[0]>=z0 && s[0]<=z1) [for (p=rfm_rr(s[1]-2*e, s[2]-2*e, s[3]-e, 7, [CF_BO[0]+s[4], 0])) [p[0],p[1],s[0]]]];
function cf_boc_z(R, z) = [for (p=R) [p[0],p[1],z]];
module cf_bocal() difference() {
    union() {
        rfm(rfm_loft(cf_boc(0)));
        translate([CF_GO[0],0,0]) rfm(em_rev(concat([[0,100],[23,100],[21,104.5,2],[19.6,106]], [for (i=[0:1]) each [[19.6,108+i*4],[20.9,109+i*4],[20.9,110+i*4],[19.6,111+i*4]]], [[19.6,118,0.6],[0,118]]), 72, 3));
        for (x=CF_SEATS) translate([x,0,0]) rfm(em_rev([[0,18],[6.6,18,0.8],[6.6,21.6],[7.4,22.6,0.4],[6.6,24],[6.6,34],[9,40,2],[9,46],[0,46]], 48, 3));   // tétines
        translate([CF_BO[0]-42,-14,54]) rotate([90,0,0]) rfm(em_rev([[0,0],[5,0],[5,24,1],[4.2,25],[4.2,33],[5.1,34.5],[4.4,38,0.6],[0,38]], 32, 2));                  // départ vers l'émetteur d'embrayage
        for (s=[-1,1]) hull() { translate([202,s*8.4,42]) cf_py() cylinder(r=6, h=3.4, center=true, $fn=32); translate([202,s*8.4,32]) cf_py() cylinder(r=5, h=3.4, center=true, $fn=32); }
    }
    difference() {
        rfm(rfm_loft(concat([cf_boc_z(cf_boc(2.4)[0], 41)], cf_boc(2.4, 41, 100), [cf_boc_z(cf_boc(2.4)[len(CF_BOC)-1], 101.5)])));
        translate([199,0,50]) cube([2,80,36], center=true);                                                               // cloison entre les deux circuits
        translate([CF_GO[0],0,30]) difference() { cylinder(r=15.6, h=44, $fn=56); translate([0,0,-1]) cylinder(r=14.2, h=46, $fn=56); translate([0,0,6]) cube([3,40,30], center=true); }     // puits du flotteur
    }
    translate([CF_GO[0],0,95]) cylinder(r=16.8, h=40, $fn=64);
    for (x=CF_SEATS) translate([x,0,10]) cylinder(r=4.6, h=33, $fn=32);
    translate([CF_BO[0]-42,-20,54]) cf_ny() cylinder(r=2.8, h=50, $fn=24);
    translate([202,0,31]) cf_py() cylinder(r=2.4, h=40, center=true, $fn=20);
}
CF_NIV = 78;                                          // niveau du liquide
module cf_bocal_liquide() difference() {
    rfm(rfm_loft(concat([cf_boc_z(cf_boc(2.55)[0], 41.2)], cf_boc(2.55, 43, 75.6), [cf_boc_z(cf_boc(2.55, 78.9, 79.1)[0], CF_NIV)])));
    translate([199,0,50]) cube([2.2,80,36.4], center=true);
    translate([CF_GO[0],0,30]) cylinder(r=15.8, h=80, $fn=56);
}
module cf_bocal_reperes() {                              // repères MIN et MAX, en relief côté accessible
    for (q=[["MAX",88.5,31.4],["MIN",63,31.5]]) translate([CF_BO[0]-22,-q[2],q[1]]) rotate([90,0,0]) {
        translate([0,0,-0.6]) linear_extrude(height=1.4) translate([-13,-0.6]) square([26,1.2]);
        translate([0,0,-0.6]) linear_extrude(height=1.4) translate([0,-7.6]) text(q[0], size=5.4, halign="center", font="Liberation Sans:style=Bold", $fn=16);
    }
}
module cf_bocal_joints() for (x=CF_SEATS) translate([x,0,0]) rfm(em_rev([[6.75,14.2,0.6],[9.6,14.2,0.8],[10.2,16.5,0.5],[9.7,18.5,0.5],[10.3,20.5,0.5],[10.3,CF_SEAT_Z+0.1],[13,CF_SEAT_Z+0.1,0.5],[13,29,1.2],[9,30.4,1],[6.75,30.4,0.5]], 40, 1));
module cf_bocal_goupille() translate([202,0,31]) cf_py() rfm(em_rev([[0,-13],[4,-13,0.8],[4,-11],[2.3,-11],[2.3,13],[1.4,14.4],[0,14.4]], 24, 2));
module cf_bouchon() translate([CF_GO[0],CF_GO[1],0]) {
    rfm(rfm_loft([for (q=[[21.4,106.4,0],[23.4,106.4,0],[24,107,1],[24,118,1],[23,121,0.6],[20.5,123,0],[14,123.6,0],[13.4,125.4,0],[0.5,125.6,0],[0.5,119.5,0],[21.4,119.5,0]])
        [for (i=[0:143]) let(a=i*360/144) (q[0]+q[2]*0.9*(cos(36*a)>0.5?1:0))*[cos(a),sin(a),0]+[0,0,q[1]]]], true));
    rotate(200) { rfm(rfm_box(19, 15, 123, 134, 2.5, 0.3, 1.4, 4, 3, [4,0]));                                             // boîtier du contact et connecteur
        translate([12,0,129]) cf_x() difference() { rfm(rfm_box(10, 13, 0, 12, 1.5, 0.3, 0.6, 3, 2)); translate([0,0,3]) rfm(rfm_box(7.4, 10.4, 0, 12, 1, 0.1, 0.1, 2, 1)); }
        translate([19,0,134.6]) rfm(rfm_box(6, 5, -1.5, 1, 0.8, 0.2, 0.5, 2, 2)); }
}
module cf_bouchon_broches() translate([CF_GO[0],0,129]) rotate(200) for (y=[-2.6,2.6]) translate([17,y,0]) cube([10,1.8,0.7], center=true);
module cf_bouchon_tige() translate([CF_GO[0],0,0]) rfm(rfm_j([em_rev([[0,58],[3.2,58,0.6],[3.2,112],[5,114],[5,119.8],[0,119.8]], 28, 2),
    em_rev([[0,55.4],[5.4,55.4,0.6],[5.4,57.6,0.6],[3.2,58.2],[0,58.2]], 28, 2), em_rev([[3.2,106],[16.6,106.2,0.4],[16.6,107.4,0.4],[3.2,108]], 48, 2)]));
module cf_bouchon_joint() translate([CF_GO[0],0,0]) rfm(em_rev([[17,118.05,0.3],[21.2,118.05,0.3],[21.2,119.45,0.3],[17,119.45,0.3]], 60, 2));
module cf_bouchon_flotteur() translate([CF_GO[0],0,0]) rfm(em_rev([[3.6,68,0.4],[12.6,68,1.6],[12.6,82,1.6],[3.6,82,0.4]], 56, 4));

// ======================================================= CLAPET, FLEXIBLE DE DÉPRESSION
module cf_clapet_passe_fil() em(rfm_t(em_rev([[6.1,-6,0.6],[10.8,-6,1],[9.3,-1.2,0.6],[9.3,1.2,0.4],[13,1.4,0.8],[13,4,1.4],[8,5.4,0.8],[6.1,5.4,0.4]], 44, 1), em_tr([CF_VALVE[1],CF_VALVE[2],CF_VALVE[0]])));
CF_CX = CF_VALVE[0] + 18;                           // axe de l'embout coudé
module cf_clapet() {
    em(rfm_t(rfm_j([em_rev([[4,-9,0.4],[6,-9,1.2],[6.9,-7.5,0.5],[6.05,-6.2],[6.05,5.5],[12,5.6,0.8],[12,9.6,0.5],[12.6,10,0.4],[12.6,12,0.4],[12,12.4,0.5],[12,19,1],[10.4,25,4],[0,27],[0,20],[4,18]], 44, 1)]), em_tr([CF_VALVE[1],CF_VALVE[2],CF_VALVE[0]])));
    rfm(rfm_t(em_rev([[0,2],[6.4,2],[6.4,14,0.5],[5.1,14.6],[5.1,18],[5.7,19],[5.1,23],[5.7,24],[5.1,28],[5.7,29],[5.1,33],[5.7,34],[4.8,40,0.4],[3.4,40,0.3],[3.4,8],[0,8]], 32, 1), rfm_o([CF_CX,CF_VALVE[1],CF_VALVE[2]], [0,1,0])));
}
CF_VP_X = CF_VP_C[0] - 72;                           // bout de l'embout d'aspiration de la pompe
CF_VAC = concat([[CF_CX,52,CF_VALVE[2]]], rf_chemin([[CF_CX,78,CF_VALVE[2]],[CF_CX,132,CF_VALVE[2]],[196,185,70],[CF_VP_X-4,185,70]], 46, 5), [[CF_VP_X+25,185,70]]);
module cf_flexible_depression() rfm(rfm_tube(CF_VAC, 8.6, 5.15, 32, 0.7));
module cf_flexible_colliers() rfm(rfm_j([for (q=[[[CF_CX,60,CF_VALVE[2]],[0,1,0]], [[CF_VP_X+9,185,70],[1,0,0]]]) each let(M=rfm_o(q[0],q[1],[0,0,1]))      // colliers élastiques à deux pattes
    [rfm_t(em_rev([[8.65,0,0.2],[9.7,0,0.4],[9.7,9,0.4],[8.65,9,0.2]], 56, 1, 8, 352), M), for (s=[-1,1]) rfm_t(rfm_box(5.4, 1.1, 1+(s+1)*2, 4+(s+1)*2, 0.4, 0.2, 0.2, 2, 1, [11.4, s*2.2]), M)]]));

// ======================================================= CONDUITES RIGIDES Ø 4,75 : écrou M10 x 1, collet, tube cintré
CF_AI = [[290,-178],[290,-202]];                     // arrivées du maître-cylindre sur le bloc ABS (x, y)
CF_AO = [[311,-157],[311,-179],[311,-201],[311,-223]];   // départs vers les roues
CF_PIPES = [
    [[CF_PORTS[0],CF_PORT_Y,0], [CF_PORTS[0],-202,0], [290,-202,0], [290,-202,CF_ABS_Z]],
    [[CF_PORTS[1],CF_PORT_Y,0], [CF_PORTS[1],-178,0], [290,-178,0], [290,-178,CF_ABS_Z]],
    [[311,-223,CF_ABS_Z], [311,-223,-14], [311,-268,-14], [311,-268,-128]],
    [[311,-157,CF_ABS_Z], [311,-157,-14], [311,-112,-14], [311,-112,-128]],
    [[311,-201,CF_ABS_Z], [311,-201,6], [311,-292,6], [311,-292,-62], [374,-292,-62]],
    [[311,-179,CF_ABS_Z], [311,-179,6], [311,-88,6], [311,-88,-62], [374,-88,-62]]];
function cf_bout(P, i) = let(n=len(P)) i==0 ? [P[0], cf_unit(P[1]-P[0])] : [P[n-1], cf_unit(P[n-2]-P[n-1])];         // [face d'orifice, sens du tube]
function cf_conduite_m(P, R=16) = let(a=cf_bout(P,0), b=cf_bout(P,1), n=len(P), C=rf_chemin(P, R, 11)) rfm_j(concat(
    [rfm_tube(concat([a[0]-8*a[1]], [for (i=[1:len(C)-2]) C[i]], [b[0]-8*b[1]]), 2.375, 0, 14, 0.2)],
    [for (q=[a,b]) rfm_t(em_rev([[1.7,-10,0.2],[2.6,-10,0.4],[3.7,-8.6,0.4],[3.5,-7.4,0.4],[2.3,-7],[1.7,-7]], 20, 1), rfm_o(q[0], q[1]))]));
function cf_ecrou_tube(q) = rfm_t(rfm_j([rfm_rev(concat([[2.5,-7],[4.2,-7]], [for (i=[0:4]) each [[4.85,-6.2+i],[4.3,-5.7+i]]], [[4.3,-0.6],[4.6,0.6],[2.5,0.6]]), 20),
    rfm_loft([for (l=[[4.9,0.4],[6.05,0.4],[6.35,1],[6.35,7.2],[5.7,8],[4.2,8.1],[4.2,9.6],[2.5,9.6],[2.5,0.4]]) [for (i=[0:23]) let(a=i*15, f=l[0]>5 ? cos(30)/cos((a%60)-30) : 1) [l[0]*f*cos(a),l[0]*f*sin(a),l[1]]]], true)]), rfm_o(q[0], q[1]));
module cf_conduite(P, R=16) rfm(cf_conduite_m(P, R));
module cf_ecrous(P) rfm(rfm_j([for (i=[0,1]) cf_ecrou_tube(cf_bout(P,i))]));
module cf_conduites(sel=[0:5]) rfm(rfm_j([for (i=sel) cf_conduite_m(CF_PIPES[i])]));
module cf_conduites_ecrous(sel=[0:5]) rfm(rfm_j([for (i=sel, j=[0,1]) cf_ecrou_tube(cf_bout(CF_PIPES[i],j))]));

// ======================================================= GROUPE HYDRAULIQUE ABS / ESP (moteur vers +X, calculateur vers -X)
CF_EV = [for (i=[0:3], j=[0:2]) [-36+i*24, 27-j*22]];               // électrovannes : (y, z) autour du centre
module cf_abs_bloc() translate(CF_ABS_C) difference() {
    em(rfm_box(104, 84, -22, 22, 3, 1.2, 1.2, 4, 2));
    for (p=concat(CF_AI, CF_AO)) translate([p[0]-CF_ABS_C[0], p[1]-CF_ABS_C[1], 30]) { cylinder(r=5, h=20, $fn=36); translate([0,0,-6]) cylinder(r=2, h=10, $fn=16); translate([0,0,11]) cylinder(r1=6.2, r2=7.4, h=1.3, $fn=36); }
    for (e=CF_EV) translate([-22.6,e[0],e[1]]) cf_x() cylinder(r=6.3, h=5, $fn=32);
    for (y=[-34,34]) translate([0,y,-43]) cylinder(r=3.4, h=14, $fn=24);
    for (z=[-22,22]) translate([z<0?-9:-11,-53,z]) cf_py() cylinder(r=5.4, h=2.4, $fn=32);                          // bouchons de perçage
    for (x=[-10,10]) translate([x,-53,0]) cf_py() cylinder(r=3, h=2, $fn=24);
    translate([18,0,0]) cf_x() cylinder(r=17, h=10, $fn=56);
    for (s=[-1,1], t=[-1,1]) translate([-23,s*47,t*37]) cf_x() cylinder(r=2.2, h=12, $fn=20);
}
module cf_abs_bouchons() translate(CF_ABS_C) rfm(rfm_j([for (z=[-22,22]) rfm_t(rfm_rev([for (i=[0:10]) let(a=90*i/10) [i==10?0:5.35*cos(a), 2.4*sin(a)-0.4]], 28), rfm_o([z<0?-9:-11,-51.4,z],[0,-1,0]))]));
module cf_abs_moteur() translate(CF_ABS_C) em(rfm_j([em_rev([[0,22.1],[33,22.1,0.6],[33,25,0.8],[30.5,25.6,0.8],[30.5,76,4],[24,79.5,3],[12,79.5,1],[11,84,2],[0,84]], 72, 3),
    em_rev([[0,18.4],[8,18.4,0.6],[8,22.2],[0,22.2]], 40, 2), for (a=[35,145,215,325]) rfm_t(em_rev([[0,22.1],[6,22.1,0.5],[6,25,0.5],[0,25]], 28, 1), em_tr([33*cos(a),33*sin(a),0]))]));
module cf_abs_moteur_vis() translate(CF_ABS_C) em(rfm_j([for (a=[35,145,215,325]) rfm_t(em_vis(2.4, 6, 4.6, 3.6, 5), em_tr([34*cos(a),34*sin(a),25]))]));
module cf_abs_vannes() translate(CF_ABS_C) em(rfm_j([for (e=CF_EV) rfm_t(em_rev([[0,-46],[3,-46,1],[4.2,-44.6,0.8],[4.2,-24.6,0.5],[6.2,-24,0.4],[6.2,-18.2,0.6],[0,-18.2]], 22, 1), em_tr([e[0],e[1],0]))]));
module cf_abs_bobines() translate(CF_ABS_C) em(rfm_j([for (e=CF_EV) rfm_t(rfm_j([em_rev([[4.4,-44,0.3],[8.8,-44,0.5],[8.8,-42.4,0.4],[8.2,-42],[8.2,-27.4],[8.8,-27,0.4],[8.8,-25.4,0.5],[4.4,-25.4,0.3]], 26, 1)]), em_tr([e[0],e[1],0]))]));
module cf_abs_calculateur() translate(CF_ABS_C) {
    difference() {
        union() {
            em(rfm_box(106, 88, -50, -22.3, 5, 1, 1, 6, 3));
            translate([-34,-61,-4]) rotate([90,0,0]) rfm(rfm_box(26, 66, -10, 22, 4, 0.5, 1, 5, 2));                 // connecteur 38 voies, tourné vers l'accès
            for (z=[-26:13:26]) translate([-34,-66,-4+z]) rfm(rfm_box(27.6, 12, -1, 1, 0.8, 0.3, 0.3, 2, 1));
        }
        em(rfm_box(100, 82, -47.6, -10, 3, 0.5, 0.5, 4, 1));
        translate([-34,-70,-4]) rotate([90,0,0]) rfm(rfm_box(20, 58, 0, 30, 2.4, 0.2, 0.2, 4, 1));
    }
    difference() { em(rfm_j([for (s=[-1,1]) rfm_box(15, 11, -30, -22.3, 4, 0.5, 0.5, 4, 2, [s*56, 30])])); translate([-40,-52.5,-60]) cube([30,105,120]); }        // pattes de fixation
}
module cf_abs_couvercle() translate(CF_ABS_C) em(rfm_j(concat([rfm_box(103, 85, -52.6, -49.9, 4, 0.8, 0.3, 5, 2)], [for (i=[0:8]) rfm_box(78, 3, -56, -52.2, 1.4, 0.9, 0.2, 3, 2, [0, -28+i*7])])));   // couvercle aluminium à ailettes
module cf_abs_broches() translate(CF_ABS_C) rfm(rfm_j([for (i=[0:12], j=[-1,0,1]) rfm_t(rfm_box(0.9, 0.7, 0, 10, 0.2, 0.2, 0.3, 1, 1), rfm_o([-34+j*5.4,-69.5,-4-24+i*4],[0,-1,0]))]));
module cf_abs_support() translate(CF_ABS_C) {                                      // équerre de tôle pliée sous le bloc
    translate([0,0,-55]) difference() {
        linear_extrude(height=2.4) offset(r=6) offset(delta=-6) difference() { square([74,132], center=true); circle(r=17, $fn=48); }
        for (y=[-34,34]) translate([0,y,-1]) cylinder(r=8, h=10, $fn=36);
        for (s=[-1,1]) translate([s*27,0,-1]) linear_extrude(height=10) rrect(6, 60, 3);
    }
    for (s=[-1,1]) translate([0,s*65,-65]) difference() { rotate([90,0,0]) linear_extrude(height=2.4, center=true) offset(r=4) offset(delta=-4) translate([-37,-12]) square([74,24]);
        for (x=[-24,24]) translate([x,0,-2]) cf_py() cylinder(r=4.4, h=10, center=true, $fn=28); }
}
module cf_abs_silentblocs() translate(CF_ABS_C) rfm(rfm_j([for (y=[-34,34]) rfm_t(em_rev([[3.6,-61,0.4],[11,-61,1.4],[11,-55.2,0.6],[7.9,-55,0.3],[7.9,-52.6,0.3],[11,-52.4,0.6],[11,-42.6,1.4],[3.6,-42.6,0.4]], 32, 2), em_tr([0,y,0]))]));
module cf_abs_support_vis() translate(CF_ABS_C) rfm(rfm_j([for (y=[-34,34]) rfm_vis([0,y,-61.2], [0,0,1], 3, 30, 10, 7)]));

// ======================================================= CONTACTEUR DE FEUX STOP : derrière le bras, plongeur enfoncé pédale relâchée
CF_SW = [-116.4, 0, 72];                              // point d'appui sur le dos du bras (axe du contacteur = -X)
CF_MSW = rfm_o(CF_SW, [-1,0,0], [0,0,1]);
module cf_contacteur() rfm(rfm_t(rfm_j(concat([em_rev([[4.3,8,0.4],[7,8,1],[7,13],[9.4,14,0.8],[9.4,17.2,0.5],[8.4,17.6],[8.4,20.2],[13,20.4,0.8],[13,24,1],[10,25,0.6],[10,32,0.6],[0,32],[0,24],[4.3,24]], 44, 1),
    rfm_box(17, 17, 31.4, 46, 3, 0.4, 1.5, 4, 3), rfm_box(15, 20, 45.6, 56, 2.4, 0.4, 0.8, 3, 2)],
    [for (a=[0,180]) rfm_t(rfm_box(5, 7, 14.4, 17.2, 1, 0.4, 0.4, 2, 1), em_rz(a)*em_tr([10,0,0]))])), CF_MSW));
module cf_contacteur_poussoir() rfm(rfm_t(em_rev([[0,0.1],[2.6,0.1,1],[3.6,1.4,0.6],[3.6,20],[0,20]], 32, 3), CF_MSW));

// ======================================================= CONTEXTE : PÉDALE, SUPPORT, TABLIER
CF_BRAS = [for (i=[0:36]) let(t=i/36, P=[[-95,120],[-108.5,62],[-123,0],[-140,-70],[-160,-140],[-168,-166]], s=min(t*5,4.9999), k=floor(s), u=s-k, G=function(i) P[max(0,min(5,i))])
    [each 0.5*((2*G(k)) + (G(k+1)-G(k-1))*u + (2*G(k-1)-5*G(k)+4*G(k+1)-G(k+2))*u*u + (3*G(k)-G(k-1)-3*G(k+1)+G(k+2))*u*u*u), 12.5 - 4.5*t + 1.5*exp(-pow((t-0.4)/0.1,2))]];
module cf_bras2d(d=0) difference() {
    union() { for (i=[0:35]) hull() for (q=[CF_BRAS[i],CF_BRAS[i+1]]) translate([q[0],q[1]]) circle(r=q[2]-d, $fn=48); }
    translate([CF_PEDAL_M[0],0]) circle(r=4.1+d, $fn=32); translate([-95,120]) circle(r=10+d, $fn=40);
}
module cf_pedale() {
    rotate([90,0,0]) { linear_extrude(height=8, center=true) cf_bras2d(1); linear_extrude(height=6.4, center=true) cf_bras2d(0); }
    translate(CF_PEDAL_P) cf_py() rfm(em_rev([[6.2,-23,0.4],[10.6,-23,1],[10.6,23,1],[6.2,23,0.4]], 48, 2));                                    // fourreau de l'axe
    translate(CF_PEDAL_E) rotate([0,-76,0]) rfm(rfm_box(44, 58, -1.6, 2, 7, 0.8, 0.8, 5, 2));                                               // semelle
}
module cf_pedale_axe() translate(CF_PEDAL_P) cf_py() rfm(rfm_j([em_rev([[0,-34],[9.5,-34,1.5],[9.5,-28.2,0.6],[6.1,-28.2],[6.1,34,1],[0,34]], 6, 1), rfm_t(cf_ecrou_emb(6, 17, 8), em_tr([0,0,28]))]));
module cf_pedale_patin() translate(CF_PEDAL_E) rotate([0,-76,0]) rfm(rfm_j(concat([rfm_box(49, 64, 2.1, 6, 9, 0.6, 1, 6, 2), rfm_box(49, 64, -2.6, 2.4, 9, 0.8, 0.3, 6, 2)],
    [for (i=[-3:3]) rfm_box(3.2, 52-abs(i)*2.4, 5.6, 8.2, 1.4, 0.2, 0.9, 3, 2, [i*6,0])])));
module cf_pedalier() {                                 // support en tôle : platine sur le tablier, deux flasques, patte du contacteur
    difference() {
        translate([-3.2,0,34]) cf_x() linear_extrude(height=2.6, center=true) difference() { rrect(186, 116, 14); translate([34,0]) circle(r=33, $fn=72); }
        for (s=[-1,1], t=[-1,1]) translate([0,s*CF_G,t*CF_G]) cf_x() cylinder(r=4.6, h=20, center=true, $fn=28);
    }
    for (s=[-1,1]) translate([0,s*26,0]) rotate([90,0,0]) linear_extrude(height=2.4, center=true) difference() {
        offset(r=8) offset(delta=-8) polygon([[-3,122],[-3,50],[-60,58],[-128,64],[-128,84],[-112,108],[-108,136],[-60,136]]);
        translate([-95,120]) circle(r=6.4, $fn=32); offset(r=6) offset(delta=-6) polygon([[-20,112],[-20,68],[-78,76],[-76,112]]); }
    translate([CF_SW[0]-18.9,0,CF_SW[2]]) cf_x() linear_extrude(height=2.2, center=true) difference() { rrect(26, 54, 4); circle(r=8.6, $fn=40); translate([0,0]) square([24,8], center=true); }
}
module cf_tablier() translate([-0.95,0,0]) cf_x() linear_extrude(height=1.8, center=true) difference() {
    rrect(262, 262, 24); circle(r=33, $fn=96); for (s=[-1,1], t=[-1,1]) translate([s*CF_G, t*CF_G]) circle(r=4.6, $fn=28); }

// ======================================================= POMPE À VIDE À PALETTE (bout d'arbre à cames)
// repère local : z vers -Y (couvercle), x = +X, y = +Z ; axe du rotor en (0,0), alésage décalé de 10 mm vers le haut
CF_MVP = rfm_o(CF_VP_C, [0,-1,0], [1,0,0]);
module cf_vp() multmatrix(CF_MVP) children();
CF_VPA = [18, 90, 162, 234, 306];  CF_VPB = [70, 190, 310];
module cf_vp_contour(d=0) { translate([0,10]) circle(r=38.5+d, $fn=120); for (a=CF_VPA) hull() { translate([0,10]) rotate(a) translate([41.5,0]) circle(r=5+d, $fn=28); translate([0,10]) circle(r=16, $fn=30); } }
module cf_pompe_vide() cf_vp() {
    difference() {
        union() {
            translate([0,0,-15]) linear_extrude(height=35) offset(r=1.5) offset(delta=-1.5) cf_vp_contour();
            translate([0,0,-22]) linear_extrude(height=8) offset(r=-6) offset(delta=6) { circle(r=33, $fn=96); for (a=CF_VPB) hull() { rotate(a) translate([54,0]) circle(r=8.5, $fn=36); circle(r=22, $fn=48); } }
            translate([0,0,-29]) rfm(em_rev([[15.5,0],[24.8,0,0.8],[24.8,3],[23.2,3.4],[23.2,6],[24.8,6.4],[24.8,9],[15.5,9]], 60, 1));                 // centreur et gorge du joint
        }
        translate([0,10,-13]) cylinder(r=34, h=60, $fn=144);
        translate([0,0,-40]) cylinder(r=15.6, h=60, $fn=60);
        for (a=CF_VPA) translate([0,10,8]) rotate(a) translate([41.5,0,0]) cylinder(r=2.4, h=30, $fn=20);
        for (a=CF_VPB) rotate(a) translate([54,0,-40]) cylinder(r=4.4, h=50, $fn=28);
        translate([-70,10,2]) cf_x() cylinder(r=5.5, h=40, $fn=30);
    }
}
module cf_pompe_vide_embout() rfm(rfm_t(em_rev([[3.6,0,0.3],[4.7,0,0.4],[5.6,5],[5.05,6],[5.05,10],[5.6,11],[5.05,14],[5.05,19],[5.6,20],[5.05,24],[5.05,27],[8,28,0.6],[8,33,1],[5.4,34],[5.4,37],[3.6,37]], 40, 2), rfm_o([CF_VP_X,185,70],[1,0,0])));
module cf_pompe_vide_rotor() cf_vp() difference() {
    rfm(em_rev([[0,-31],[8,-31,0.6],[8,-28],[15,-27.4,0.8],[15,-13],[23.8,-12.6,0.6],[23.8,19.6,0.6],[0,19.6]], 72, 1));
    translate([-40,-2.55,-12.4]) cube([80,5.1,40]);
    for (s=[-1,1]) translate([0,s*13.5,4]) rfm(rfm_t(rfm_box(18, 9, 0, 20, 3.5, 0.3, 0.3, 4, 1), em_tr([0,0,0])));                                      // allègements
}
CF_PAL = sqrt(34*34-100) - 0.2;
module cf_pompe_vide_palette() cf_vp() rfm(rfm_j([rfm_box(2*CF_PAL-5, 4.9, -12, 19.5, 0.5, 0.3, 0.3, 2, 1),
    for (s=[-1,1]) rfm_t(em_rev([[0,-12],[2.45,-12,0.3],[2.45,19.5,0.3],[0,19.5]], 28, 1), em_tr([s*(CF_PAL-2.6),0,0]))]));
module cf_pompe_vide_toc() cf_vp() rfm(rfm_j([em_rev([[8.1,-34,0.5],[13,-34,0.8],[13,-28.2,0.6],[8.1,-28.2,0.4]], 60, 2), for (s=[-1,1]) rfm_box(6.5, 5.6, -40, -33, 1, 0.6, 0.2, 3, 2, [s*10,0])]));   // accouplement à deux tenons
module cf_pompe_vide_couvercle() cf_vp() {
    translate([0,0,20.5]) linear_extrude(height=2.6) cf_vp_contour(-0.4);
    translate([0,10,23]) rfm(em_rev([[0,0],[35,0],[33.4,3,2],[26,3.6,2],[23,2,2],[12,2,2],[9,4.4,2],[0,4.4]], 80, 3));
    translate([0,10,24]) for (k=[0:4]) rotate(k*72+18) rfm(rfm_box(17, 2.4, 0, 2.6, 1, 0.2, 0.8, 3, 2, [19,0]));
}
module cf_pompe_vide_couvercle_joint() cf_vp() translate([0,10,0]) rfm(em_tore(36.2, 0.8, 20.3, 80, 6));
module cf_pompe_vide_couvercle_vis() cf_vp() rfm(rfm_j([for (a=CF_VPA) rfm_t(em_vis(2.35, 13, 4.9, 3.9, 5, 3.2), em_tr([41.5*cos(a),10+41.5*sin(a),23.15]))]));
module cf_pompe_vide_vis() cf_vp() rfm(rfm_j([for (a=CF_VPB) rfm_vis([54*cos(a),54*sin(a),-13.95], [0,0,-1], 4, 26, 11, 9)]));
module cf_pompe_vide_joint() cf_vp() rfm(em_tore(24.1, 1, -24.3, 64, 8));
module cf_culasse_bout() cf_vp() {                       // bout de culasse et arbre à cames rainuré
    difference() {
        translate([0,0,-44]) linear_extrude(height=21.95) difference() { offset(r=10) offset(delta=-10) translate([-66,-62]) square([132,130]); circle(r=25, $fn=72); }
        for (a=CF_VPB) rotate(a) translate([54,0,-41]) cylinder(r=4.05, h=50, $fn=24);
    }
}
module cf_culasse_arbre() cf_vp() difference() { rfm(em_rev([[0,-78],[14,-78,1],[14,-34.4,1],[0,-34.4]], 60, 2)); translate([-20,-2.95,-41]) cube([40,5.9,10]); }
