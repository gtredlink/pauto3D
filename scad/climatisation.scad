// Thème CLIMATISATION — circuit de climatisation (R1234yf) d'une berline compacte, moteur essence 4 cylindres transversal.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut, en mm. Origine : au sol, à l'aplomb de l'essieu avant.
// Trajet du fluide :
//   compresseur -> (HP, gaz) refoulement -> condenseur, entrée en haut à droite ; sortie en bas à gauche
//   -> liaison -> filtre déshydrateur -> (HP, liquide) conduite liquide, valve HP -> détendeur, orifice du bas
//   -> évaporateur -> détendeur, orifice du haut -> (BP, gaz) aspiration, gros tube, valve BP -> compresseur.
// Moteur et radiateur du contexte : positions de refroidissement.scad. La durite inférieure et le motoventilateur, non montrés, sont évités.
// Tout est fait de maillages rfm_* (refroidissement.scad), réunis sans calcul booléen, sauf mention contraire.
// Modules préfixés cl_, variables préfixées CL_.
include <refroidissement.scad>

// ============================================================ IMPLANTATION
CL_CP  = [466, -131, 214];                                // compresseur : fond de culasse, axe −Y ; gorges au plan de la poulie de pompe (Y −341)
CL_MC  = rfm_o(CL_CP, [0,-1,0], [1,0,0]);                 // repère compresseur : x = +X, y = +Z, z = −Y
CL_CX  = 676;  CL_CZ = 460;  CL_CW = 600;  CL_CH = 350;  CL_CD = 16;  CL_HY = 313;   // condenseur : milieu, faisceau, axe des collecteurs
CL_BT  = [676, 380];                                      // filtre déshydrateur : axe vertical, Z 320..600
CL_DV  = [-135, -90, 560];                                // détendeur : centre du bloc (X −149..−121)
CL_EV  = [-273, 28, 472];                                 // évaporateur : centre
CL_BL  = [-400, -330];                                    // pulseur : axe vertical
CL_RS  = [-312, -215, 452];                               // résistance : dessous du conduit d'air
CL_RD = 6;  CL_RL = 4.5;  CL_RI = 5;  CL_RA = 9;          // rayons extérieurs des tubes : refoulement, liquide, liaison, aspiration
CL_FD = 10; CL_FA = 13.5;                                 // rayons des flexibles

// raccords à bride : [centre de la face d'appui, sens vers la conduite, côté de la vis, rayon du tube]
CL_S_CHP = [[530,-149,207], [1,0,0], [0,0,1], CL_RD];     CL_S_CBP = [[530,-185,207], [1,0,0], [0,0,1], CL_RA];
CL_S_KE  = [[CL_CX,-338,610], [0,-1,0], [0,0,-1], CL_RD]; CL_S_KS  = [[CL_CX,338,298], [0,1,0], [0,0,-1], CL_RI];
CL_S_BE  = [[CL_BT[0],411,586], [0,1,0], [0,0,-1], CL_RI]; CL_S_BS  = [[645,CL_BT[1],586], [-1,0,0], [0,0,-1], CL_RL];
CL_S_DHP = [[-121,-90,542], [1,0,0], [0,0,1], CL_RL];     CL_S_DBP = [[-121,-90,582], [1,0,0], [0,0,-1], CL_RA];
function cl_p(S, d) = S[0] + d*S[1];
function cl_u(a, b) = rf_unit(b-a);

// ============================================================ OUTILS
function cl_rz(a) = [[cos(a),-sin(a),0,0],[sin(a),cos(a),0,0],[0,0,1,0],[0,0,0,1]];
function cl_tr(p) = [[1,0,0,p[0]],[0,1,0,p[1]],[0,0,1,p[2]],[0,0,0,1]];
// anneau de révolution, arêtes adoucies
function cl_bague(ri, ro, z0, z1, n=36, b=0.5) = rfm_rev([[ri,z0],[ro-b,z0],[ro,z0+b],[ro,z1-b],[ro-b,z1],[ri,z1]], n);
// nervure : profil (r, z) d'épaisseur 2e, dans le demi-plan d'angle a
function cl_nerv(P, e, a) = let(Q=rfm_inv(rfm_ccw(P))) rfm_t(rfm_loft([for (y=[-e,e]) [for (p=Q) [p[0],y,p[1]]]]), cl_rz(a));
// orifice à bride côté pièce : portée du nez et bossage taraudé, tous deux percés ; h = hauteur au-dessus de la pièce
function cl_oeil(S, h=9) = let(r=S[3], O=rfm_o(S[0],S[1],S[2])) rfm_t(rfm_j([
    rfm_rev([[r+2,-h],[r+6,-h],[r+6,-0.8],[r+5.2,0],[r+2.8,0],[r+2,-0.8]], 40),
    rfm_t(rfm_rev([[3.1,-h],[7.4,-h],[7.4,-0.8],[6.6,0],[3.7,0],[3.1,-0.6]], 28), cl_tr([r+13,0,0])),
    rfm_rev([[0,-h],[r+2.4,-h],[r+2.4,-h+1],[0,-h+1]], 32)]), O);
// bride de conduite : plaque en goutte, collerette brasée sur le tube
function cl_bride(S, h=9) = let(r=S[3], O=rfm_o(S[0],S[1],S[2])) rfm_t(rfm_j([
    rfm_ext(rfm_lobe(r+6, r+20, [0], 25, 72), 0.02, h, 1.2),
    rfm_rev([[r-0.4,h-1],[r+3.4,h-1],[r+3.2,h+1],[r+1.4,h+3],[r-0.4,h+3.6]], 32)]), O);
function cl_bride_vis(S, h=9) = let(O=rf_unit(S[2])) rfm_vis(S[0]+O*(S[3]+13)+S[1]*h, -S[1], 2.95, h+8, 10, 7.5);
// tube creux d'une conduite, bout engagé dans le raccord
function cl_tube(P, r, R) = rfm_tube(rf_chemin(P, R, 9), r, r-1.3, 22, 0.6);
// manchon serti, d vers le flexible : col côté tube, quatre gorges de sertissage
function cl_manchon(p, d, rt, rf) = let(R=rf+1.7) rfm_t(rfm_rev(concat([[rt-0.3,-19],[rt+1.8,-19],[rt+2.4,-18.3],[rt+2.4,-15.5],[R-1,-13.6],[R,-12.6]],
    [for (z=[-9.5,-3.5,2.5,8.5]) each [[R,z-1.2],[R-0.9,z-0.7],[R-1.1,z+1.2],[R-0.9,z+3.1],[R,z+3.6]]], [[R,13.4],[R-0.5,14],[rt-0.3,14]]), 36), rfm_o(p, d));
function cl_tore(p, d, r, w=0.95) = rfm_t(rfm_rev([for (i=[0:9]) [r+w*cos(36*i), w*sin(36*i)]], 36), rfm_o(p, d));
function cl_joint(S) = cl_tore(cl_p(S,-3.6), S[1], S[3]+0.9);
// connecteur : coque creuse à 2 parois, base en z=0 ; broches à part
function cl_prise(w, h, L, r=2.5, e=1.6) = let(A=function(d,z) [for (p=rfm_rr(w-2*d,h-2*d,max(r-d,0.4),4)) [p[0],p[1],z]])
    rfm_loft([A(1.2,0), A(0,1.2), A(0,L-0.5), A(0.5,L), A(e,L), A(e,3)]);
function cl_broches(n, pas, L) = rfm_j([for (i=[0:n-1]) rfm_box(2, 0.7, 2.5, L, 0.3, 0.1, 0.3, 1, 1, [(i-(n-1)/2)*pas, 0])]);

// ============================================================ CONTEXTE : MOTEUR, RADIATEUR
// bloc nu, contour de embiellage.scad (carter à 104, chemises à 70, plan de culasse à 210)
module cl_ctx_bloc() rf_mot() rfm(rfm_j(concat([let(P=[[104,0],[104,12],[97,16],[97,76],[93,84],[74,92],[70,98],[70,210]], Q=concat(P, [for (i=[7:-1:0]) [-P[i][0],P[i][1]]]))
    rfm_loft([for (l=[[-179,3],[-176,0],[176,0],[179,3]]) [for (p=Q) [l[0], p[0]-sign(p[0])*l[1], p[1]]]])],
    [for (x=[-150:60:150], s=[-1,1]) rfm_t(rfm_box(7, 100, 60, 74, 2, 0.5, 2), rfm_o([x,0,150],[0,s,0],[1,0,0]))])));
// support coulé du compresseur, boulonné sur le bas du bloc
module cl_ctx_support() rfm(rfm_j(concat([rfm_t(rfm_box(118, 268, 397.2, 409.6, 14, 0.5, 2.5, 6), rfm_o([0,-226,283],[1,0,0],[0,1,0]))],
    [for (y=[-272,-226,-180]) rfm_t(rfm_box(5, 90, 400, 418, 2, 0.5, 2), rfm_o([0,y,350],[1,0,0],[0,1,0]))])));
module cl_ctx_radiateur() rfm(rfm_t(rfm_box(604, 408, -13, 13, 3, 0.8, 0.8), rfm_o([RF_RXC,0,RF_RZC],[1,0,0],[0,1,0])));

// ============================================================ COMPRESSEUR
CL_AT = [for (i=[0:6]) 90+360/7*(i+0.5)];                  // tirants
CL_PAT = [[60,1,466],[134,1,466],[60,-1,500],[134,-1,500]];  // pattes : z local, dessus ou dessous, X de la face de vis
function cl_corps(L) = rfm_loft([for (l=L) [for (p=rfm_lobe(l[1], l[2], CL_AT, 9.5, 126)) [p[0],p[1],l[0]]]]);
module cl_compresseur_corps() rfm(rfm_t(rfm_j(concat([
    cl_corps([[0,38,38],[0.4,43,43.5],[1.6,46.5,49],[4,49.4,53.6],[8,50.6,56],[12,51,56.5],[34.4,51,56.5],[35,50.2,55.4],[35.8,50.2,55.4],[36.4,51.4,56.5],
        [112,51.4,56.5],[112.6,50.4,55.4],[113.4,50.4,55.4],[114,52,56.5],[140,53,56.5],[141.4,53,56.1],[142.2,53,54.8],[142.6,53,53],[151,53.4,53.4],[157,52.4,52.4],[162,49.6,49.6],[167,45,45],[172,39,39],[176,33,33],[179,30.5,30.5],[181,30,30]]),
    rfm_rev([[0,170],[29.8,170],[29.8,183],[29,184],[20.4,184.5],[19.6,186],[19.6,219],[18.8,220],[12,220],[11,218.6],[0,218.6]], 48),      // nez porte-roulement
    rfm_rev([[0,-2.6],[13,-2.6],[14.4,-1.4],[15,2],[0,2]], 40),                                                                     // bossage central du fond
    rfm_t(rfm_box(74, 50, 30, 55.2, 9, 0.5, 3, 6), rfm_o([0,0,36],[1,0,0],[0,0,1])),                                                  // embase des raccords
    rfm_t(rfm_box(26, 26, 40, 57, 8, 0.5, 3, 6), rfm_o([0,0,92],[-0.35,1,0],[0,0,1]))],                                                // bossage de vanne
    [for (i=[0:6]) cl_nerv([[24,1],[45,1],[45,0.6],[40,-1.6],[24,-1.6],[14,-1.6],[14,1]], 1.3, CL_AT[i]+25.7)],
    [for (i=[0:6]) cl_nerv([[30,143],[54,143],[56,146],[56,152],[52.8,162.5],[47,170.5],[41,176],[33,181],[30,181]], 1.3, CL_AT[i]+25.7)],     // nervures du carter avant
    [for (i=[0:6], k=[-1,1]) cl_nerv([[48,40],[53.2,40],[54,41],[54,109],[53.2,110],[48,110]], 1, CL_AT[i]+25.7+k*6)],                   // nervures du bloc-cylindres
    [for (z=[118,124,130]) rfm_rev([[50,z-1.2],[54.2,z-1.2],[54.8,z-0.6],[54.8,z+0.6],[54.2,z+1.2],[50,z+1.2]], 90)],
    [for (p=CL_PAT) let(L=p[2]-410.2) rfm_t(rfm_j([
        rfm_rev([[4.3,0],[10.2,0],[11,0.8],[11,L-0.8],[10.2,L],[4.3,L]], 32),                                                        // fût de fixation, percé
        rfm_t(rfm_box(9, 40, 4, L-4, 2, 0.5, 0.5), cl_tr([0,p[1]*26,0]))]), rfm_o([410.2-CL_CP[0], p[1]*63, p[0]], [1,0,0], [0,0,1]))]
    )), CL_MC));
module cl_compresseur_raccords() rfm(rfm_j([cl_oeil(CL_S_CHP), cl_oeil(CL_S_CBP),
    rfm_t(rfm_j([rfm_rev([[0,55],[10,55],[10,58.4],[9.2,59.2],[4,59.2],[3.6,58],[0,58]], 32)]), CL_MC*rfm_o([0,0,92],[-0.35,1,0],[0,0,1])),   // bouchon de la vanne de cylindrée
    rfm_t(rfm_rev([[6,184.4],[7.4,184.4],[7.4,234],[6.6,234.8],[0,234.8],[0,184.4]], 28), CL_MC)]));                                       // arbre
module cl_compresseur_vis() rfm(rfm_t(rfm_j(concat(
    [for (a=CL_AT) rfm_vis([51.6*cos(a),51.6*sin(a),142], [0,0,-1], 2.9, 20, 8, 7)],
    [for (p=CL_PAT) rfm_vis([p[2]-CL_CP[0], p[1]*63, p[0]], [-1,0,0], 3.95, p[2]-398, 13, 9)],
    [rfm_t(rfm_j([rfm_rev([[0,0],[6,0],[6,4],[0,4]], 24), rfm_rev([[0,3.6],[6.9,3.6],[6.9,8.6],[6.2,9.4],[0,9.4]], 6), rfm_rev([[0,9],[4.4,9],[4.4,13],[3.6,14],[0,14]], 20)]), rfm_o([-10,-26,1.4],[0,0,-1]))])), CL_MC));   // soupape de surpression

// ============================================================ EMBRAYAGE (repère compresseur)
module cl_embrayage_bobine() rfm(rfm_t(rfm_j([
    rfm_rev([[30,183.2],[33,183.2],[33,185],[44.8,185],[45.6,186],[45.6,200.2],[45,201],[43,201],[43,199.8],[34.4,199.8],[34.4,201],[33,201],[32.6,200],[32.6,186.6],[30,186.6]], 72),
    rfm_rev([[34.6,199.6],[42.8,199.6],[42.8,200.4],[34.6,200.4]], 60)]), CL_MC));
module cl_embrayage_connecteur() rfm(rfm_t(rfm_j([
    rfm_t(rfm_box(17, 13, 40, 52.4, 3, 0.5, 2), rfm_o([0,0,188],[0.6,0.8,0],[0,0,1])),
    rfm_tube(rf_chemin([[28,37.4,184],[34.5,46,178],[38,52,160],[38,56,140]], 12), 3, 0, 14),
    rfm_t(cl_prise(20, 14, 24), rfm_o([38,55.2,144],[0,0.12,-1],[1,0,0])),
    rfm_t(rfm_box(8,4,8,20,1,0.4,0.8,2,2), rfm_o([38,63.6,144],[0,0.12,-1],[1,0,0]))]), CL_MC));
module cl_embrayage_poulie() rfm(rfm_t(rfm_j([rfm_rev(concat([[29.4,204],[29.4,226],[30.4,227],[52,227],[54,226.4],[56.6,224.6],[57.6,223.4],[57.6,222.4]],
    [for (i=[12:-1:0]) [(i%2==0) ? 56.4 : 53.4, 199.3+i*1.78]], [[57.6,197.8],[57.6,196.8],[56.6,196],[49.2,196],[48.4,196.8],[48.4,219],[47.4,220.2],[33.4,220.2],[32.4,219],[32.4,204.6],[31.8,204]]), 108)]), CL_MC));
// piste de friction : couronne fendue en deux rangées (une seule extrusion)
module cl_embrayage_piste() multmatrix(CL_MC) translate([0,0,226.95]) linear_extrude(height=1) difference() {
    circle(51, $fn=108); circle(30.6, $fn=72);
    for (k=[0:5]) rotate(k*60) { arc2d(44.4, 46.6, 6, 54, 12); arc2d(36.4, 38.6, 36, 84, 12); }
}
module cl_embrayage_roulement() rfm(rfm_t(rfm_j([cl_bague(26, 29.5, 206, 224, 60, 0.6), cl_bague(19.7, 22.6, 206, 224, 60, 0.6), cl_bague(19.6, 21.6, 224.2, 225.6, 40, 0.3)]), CL_MC));
module cl_embrayage_flasques() rfm(rfm_t(rfm_j([for (z=[[206.8,207.8],[222.2,223.2]]) cl_bague(22.4, 26.2, z[0], z[1], 60, 0.2)]), CL_MC));
module cl_embrayage_plateau() multmatrix(CL_MC) translate([0,0,228.5]) linear_extrude(height=3.6) difference() {
    circle(50.6, $fn=108); circle(28.6, $fn=72);
    for (k=[0:3]) rotate(k*90+8) arc2d(40.2, 42.4, 6, 74, 14);
}
// moyeu à trois branches, tampons de caoutchouc et rivets
module cl_embrayage_moyeu() rfm(rfm_t(rfm_j(concat([
    rfm_t(rfm_anneau(rfm_lobe(19, 45, [30,150,270], 19, 120), 7.6, 0, 2.6, 0.8), cl_tr([0,0,233.4])),
    rfm_rev([[7.5,222],[13,222],[13,233.6],[16.4,235.8],[16.4,240],[15.4,241],[7.5,241]], 40)],
    [for (a=[30,150,270]) rfm_t(rfm_rev([[0,-4],[2.6,-4],[2.6,2.4],[4.6,2.6],[4.4,3.8],[3,4.8],[0,5]], 20), cl_tr([35.4*cos(a),35.4*sin(a),233.4]))])), CL_MC));
module cl_embrayage_tampons() rfm(rfm_t(rfm_j(concat([for (a=[90,210,330]) rfm_t(rfm_rev([[0,232],[7,232],[8,233],[8,235],[6.6,237.4],[4,238.2],[0,238.4]], 28), cl_tr([33*cos(a),33*sin(a),0]))],
    [for (a=[30,150,270]) rfm_t(cl_bague(2.7,7,231.9,233.6,24,0.3), cl_tr([35.4*cos(a),35.4*sin(a),0]))])), CL_MC));
module cl_embrayage_ecrou() rfm(rfm_t(rfm_j([cl_bague(4, 11, 241, 242.6, 30, 0.3), rfm_rev([[0,242.4],[8.4,242.4],[8.4,247.6],[7.4,248.6],[4.4,248.6],[4,248],[0,248]], 6), rfm_rev([[0,247],[3.9,247],[3.9,250.4],[3.2,251],[0,251]], 20)]), CL_MC));

// ============================================================ CONDENSEUR
module cl_condenseur_ailettes() translate([CL_CX-CL_CD/2+0.7, 0, CL_CZ]) rf_to_yz() linear_extrude(height=CL_CD-1.4) rf_ailettes2d(CL_CW, CL_CH, 8, 1.6, 4.4, 0.28);
module cl_condenseur_tubes() rfm(rfm_j(concat(
    [for (k=[1:42]) let(z=CL_CZ-CL_CH/2+8*k+0.8) rfm_loft([for (y=[CL_CW/2+5,-CL_CW/2-5]) [for (p=rfm_rr(CL_CD,1.7,0.84,3)) [CL_CX+p[0], y, z+p[1]]]])],
    [for (z=[CL_CZ-CL_CH/2+0.2, CL_CZ-CL_CH/2+8*43+1.3], s=[z<CL_CZ?-1:1]) let(P=[[-8.6,-0.8],[8.6,-0.8],[8.6,5],[7.4,5],[7.4,0.5],[-7.4,0.5],[-7.4,5],[-8.6,5]], Q = s>0 ? P : [for (i=[7:-1:0]) [P[i][0],-P[i][1]]])
        rfm_loft([for (y=[CL_CW/2+4,-CL_CW/2-4]) [for (p=Q) [CL_CX+p[0], y, z+p[1]]]])])));
module cl_condenseur_collecteurs() rfm(rfm_j(concat(
    [for (s=[-1,1]) rfm_t(rfm_rev(concat([[0,266],[7,266],[9,267],[10,269]], [for (z = s>0 ? [350] : [350,520]) each [[10,z-2],[10.5,z-1.4],[10.5,z+1.4],[10,z+2]]], [[10,651],[9,653],[7,654],[0,654]]), 36), cl_tr([CL_CX,s*CL_HY,0]))],
    [rfm_t(rfm_box(23, 42, 5, 17, 5, 0.5, 1.4), rfm_o([CL_CX,-CL_HY,601],[0,-1,0],[1,0,0])), cl_oeil(CL_S_KE),                          // bloc d'entrée
     rfm_t(rfm_box(23, 42, 5, 17, 5, 0.5, 1.4), rfm_o([CL_CX, CL_HY,289],[0, 1,0],[1,0,0])), cl_oeil(CL_S_KS)],                         // bloc de sortie
    [for (s=[-1,1], z=[330, 560]) rfm_t(rfm_box(18, 26, 0, 2.6, 4, 0.4, 0.6), rfm_o([650.3, s*309, z],[1,0,0],[0,1,0])),                  // pattes vers le radiateur
        ],
    [for (s=[-1,1], z=[330, 560], e=[-1,1]) rfm_t(rfm_box(16, 2.4, 0, 24, 1, 0.3, 0.3, 2, 2), rfm_o([651, s*308.5, z+e*9],[1,0,s*0.0],[0,1,0]))])));
module cl_condenseur_vis() rfm(rfm_j([for (s=[-1,1], z=[330, 560]) rfm_vis([653, s*305.5, z],[-1,0,0],2.4,7,8,4)]));

// ============================================================ FILTRE DÉSHYDRATEUR ET CAPTEUR DE PRESSION
module cl_bouteille() rfm(rfm_t(rfm_rev(concat([[0,322],[12,322],[15,320.4],[19,320.4]], [for (i=[0:6]) let(a=15*i) [19+9*sin(a), 329.4-9*cos(a)]],
    [[28,556],[28.8,557],[28.8,561],[28,562],[27,566],[24,569.4],[0,569.4]]), 64), cl_tr([CL_BT[0],CL_BT[1],0])));
module cl_bouteille_raccords() rfm(rfm_j([
    rfm_t(rfm_rev([[0,568],[23,568],[24,569],[24,597],[22.6,599.4],[13,600],[11,601],[11,606],[10.2,607],[0,607]], 56), cl_tr([CL_BT[0],CL_BT[1],0])),
    for (S=[CL_S_BE,CL_S_BS]) rfm_t(rfm_box(26, 34, -18, -8.2, 6, 0.5, 1), rfm_o(S[0]+[0,0,-5], S[1], cross(S[1],[0,0,1]))),
    cl_oeil(CL_S_BE), cl_oeil(CL_S_BS)]));
module cl_bouteille_collier() rfm(rfm_j(concat(
    [for (z=[380, 520]) rfm_t(rfm_rev([[28.05,z-7],[29.6,z-7],[30,z-6.4],[29.4,z-5],[29.4,z+5],[30,z+6.4],[29.6,z+7],[28.05,z+7]], 64), cl_tr([CL_BT[0],CL_BT[1],0]))],
    [for (z=[380, 520], s=[-1,1]) rfm_t(rfm_box(1.6, 14, 0, 31, 0.6, 0.3, 0.6, 2, 2), rfm_o([CL_BT[0]+s*6.4, 353.5, z],[0,-1,0],[1,0,0]))],                 // deux ailes serrées sur la patte du collecteur
    [for (z=[380, 520]) rfm_vis([CL_BT[0]+7.2, 336, z],[-1,0,0],2.9,20,10,6)])));
// patte brasée au collecteur gauche, entre les ailes du collier
module cl_condenseur_pattes_bouteille() rfm(rfm_j([for (z=[380, 520]) rfm_t(rfm_box(10.6, 18, 8, 32, 2, 0.4, 2), rfm_o([CL_CX, CL_HY, z],[0,1,0],[1,0,0]))]));
module cl_pressostat_corps() rfm(rfm_t(rfm_j([
    rfm_rev([[0,598],[4.8,598],[4.8,606],[8,607.2],[12.4,607.2],[12.4,609],[0,609]], 32), rfm_rev([[0,608.8],[13,608.8],[13.8,609.8],[13.8,616.6],[13,617.6],[0,617.6]], 6),
    rfm_rev([[0,617],[10.6,617],[10.6,622],[10,623],[0,623]], 40)]), cl_tr([CL_BT[0],CL_BT[1],0])));
module cl_pressostat_connecteur() rfm(rfm_t(rfm_j([rfm_rev([[0,622.4],[10.2,622.4],[10.2,626],[8.6,629],[0,629]], 36), rfm_t(cl_prise(21, 15, 22, 4), cl_tr([0,0,628])),
    rfm_t(rfm_box(8, 3.4, 632, 645, 1, 0.8, 0.8, 2, 2), cl_tr([0,8.6,0])), for (s=[-1,1]) rfm_t(rfm_box(1.6, 10, 630, 649, 0.6, 0.5, 0.5, 2, 2), cl_tr([s*10.9,0,0]))]), cl_tr([CL_BT[0],CL_BT[1],0])));
module cl_pressostat_broches() rfm(rfm_t(cl_broches(3, 5, 17), cl_tr([CL_BT[0],CL_BT[1],628])));

// ============================================================ CONDUITES
// refoulement : tube, flexible (vers la droite puis l'avant et le haut), tube montant au condenseur
CL_Q1 = [592,-395,207];  CL_Q2 = [676,-395,291];  CL_DQ = cl_u(CL_Q1,CL_Q2);
CL_M1 = [592,-199,207];  CL_M2 = CL_Q1 + 86*CL_DQ;
CL_T_R1 = [cl_p(CL_S_CHP,-7), [592,-149,207], CL_M1+[0,-2,0]];
CL_T_R2 = [CL_M2-2*CL_DQ, CL_Q2, [676,-395,610], cl_p(CL_S_KE,-7)];
CL_F_R  = rf_chemin([CL_M1+[0,4,0], CL_Q1, CL_M2+4*CL_DQ], 62, 6);
// aspiration : tube du détendeur au flanc droit, valve basse pression, flexible
CL_A1 = [557,-408,207];  CL_A2 = [205,-408,520];  CL_A3 = [44,-398,590];  CL_DA = cl_u(CL_A1,CL_A2);
CL_N1 = [557,-228,207];  CL_N2 = CL_A1 + 150*CL_DA;
CL_T_A1 = [cl_p(CL_S_CBP,-7), [557,-185,207], CL_N1+[0,-2,0]];
CL_T_A2 = [CL_N2-2*CL_DA, CL_A2, CL_A3, [-62,-90,582], cl_p(CL_S_DBP,-7)];
CL_F_A  = rf_chemin([CL_N1+[0,4,0], CL_A1, CL_N2+4*CL_DA], 74, 6);
// liaison et liquide
CL_T_I  = [cl_p(CL_S_KS,-7), [676,436,298], [676,436,586], cl_p(CL_S_BE,-7)];
CL_T_L  = [cl_p(CL_S_BS,-7), [580,380,586], [470,384,640], [40,384,640], [-76,260,650], [-76,30,650], [-76,-90,542], cl_p(CL_S_DHP,-7)];
module cl_refoulement_tubes() rfm(rfm_j([cl_tube(CL_T_R1, CL_RD, 20), cl_tube(CL_T_R2, CL_RD, 24)]));
module cl_refoulement_flexible() rfm(rfm_tube(CL_F_R, CL_FD, 0, 28, 1));
module cl_refoulement_sertissages() rfm(rfm_j([cl_manchon(CL_M1,[0,-1,0],CL_RD,CL_FD), cl_manchon(CL_M2,-CL_DQ,CL_RD,CL_FD)]));
module cl_refoulement_brides() rfm(rfm_j([cl_bride(CL_S_CHP), cl_bride(CL_S_KE)]));
module cl_refoulement_vis() rfm(rfm_j([cl_bride_vis(CL_S_CHP), cl_bride_vis(CL_S_KE)]));
module cl_aspiration_tubes() rfm(rfm_j([cl_tube(CL_T_A1, CL_RA, 23), cl_tube(CL_T_A2, CL_RA, 34)]));
module cl_aspiration_flexible() rfm(rfm_tube(CL_F_A, CL_FA, 0, 32, 1));
module cl_aspiration_sertissages() rfm(rfm_j([cl_manchon(CL_N1,[0,-1,0],CL_RA,CL_FA), cl_manchon(CL_N2,-CL_DA,CL_RA,CL_FA)]));
module cl_liaison_tube() rfm(cl_tube(CL_T_I, CL_RI, 20));
module cl_liaison_brides() rfm(rfm_j([cl_bride(CL_S_KS), cl_bride(CL_S_BE)]));
module cl_liaison_vis() rfm(rfm_j([cl_bride_vis(CL_S_KS), cl_bride_vis(CL_S_BE)]));
module cl_liquide_tube() rfm(cl_tube(CL_T_L, CL_RL, 26));
// au détendeur, les deux conduites sont serrées par une vis centrale unique : demi-brides, vis avec la conduite d'aspiration
function cl_demi_bride(S, s) = let(r=S[3]) rfm_t(rfm_j([rfm_box(30, r+6+20-(r>6?6.5:2.5), 0.02, 9, 5, 0.5, 1, 5, 3),
    rfm_rev([[r-0.4,8],[r+3.4,8],[r+3.2,10],[r+1.4,12],[r-0.4,12.6]], 32)]), rfm_o(S[0], S[1], [0,1,0]));
module cl_liquide_brides() rfm(rfm_j([cl_bride(CL_S_BS), cl_demi_bride(CL_S_DHP, 1)]));
module cl_liquide_vis() rfm(cl_bride_vis(CL_S_BS));
module cl_aspiration_brides() rfm(rfm_j([cl_bride(CL_S_CBP), cl_demi_bride(CL_S_DBP, -1)]));
module cl_aspiration_vis() rfm(rfm_j([cl_bride_vis(CL_S_CBP), rfm_vis([-111.9,-90,561.4],[-1,0,0],2.9,46,10,7.5), rfm_t(cl_bague(3, 8.4, 0.05, 1.5, 28, 0.3), rfm_o([-112,-90,561.4],[1,0,0]))]));

// ============================================================ VALVES DE REMPLISSAGE (R1234yf : raccord rapide Ø 17 en haute pression, Ø 14 en basse pression)
CL_VH = [300,384,640];  CL_VB = CL_A2 + 0.5*(CL_A3-CL_A2);
CL_DVB = cl_u(CL_A2,CL_A3);
function cl_valve(p, d, r, rt) = let(z0=rt+0.6, U=rf_unit([0,0,1]-(d[2])*d)) rfm_j([
    rfm_t(rfm_rev([[rt-0.2,-13],[rt+1.6,-13],[rt+2.6,-11.6],[rt+2.6,11.6],[rt+1.6,13],[rt-0.2,13]], 32), rfm_o(p, d)),                          // manchon brasé
    rfm_t(rfm_rev([[r-4.6,z0],[r-1,z0],[r-1.4,z0+3],[r-1.4,z0+5.6],[r+2,z0+6.6],[r+2,z0+8.6],[r,z0+9.4],[r,z0+14],[r-1.8,z0+15.2],[r-1.8,z0+18.6],[r,z0+19.8],[r,z0+25],[r-0.8,z0+26],[r-3.4,z0+26],[r-4,z0+25],[r-4,z0+10],[r-4.6,z0+9]], 40), rfm_o(p, U))]);
function cl_valve_axe(d) = rf_unit([0,0,1]-(d[2])*d);
function cl_obus(p, d, r, rt) = let(z=rt+0.6) rfm_t(rfm_j([rfm_rev([[0,z+8],[1.7,z+8],[1.7,z+13],[r-4.6,z+14.4],[r-4.4,z+16],[r-4.4,z+20],[2,z+20.6],[2,z+22],[0,z+22]], 20), rfm_rev([[0,z+21],[0.9,z+21],[0.9,z+24.4],[0,z+24.6]], 12)]), rfm_o(p, cl_valve_axe(d)));
// bouchon moleté creux
function cl_bouchon(p, d, r, rt) = let(z=rt+0.6, C=function(R,m,h) [for (i=[0:95]) let(a=3.75*i) [(R+(i%4<2?m:0))*cos(a), (R+(i%4<2?m:0))*sin(a), h]])
    rfm_t(rfm_loft([C(r+0.3,0,z+27), C(r+0.3,0,z+11), C(r+2.2,0,z+11), C(r+2.6,0.6,z+12), C(r+2.6,0.6,z+27), C(r+2.2,0,z+29), C(r+0.6,0,z+30), C(r-1,0,z+29.6)]), rfm_o(p, cl_valve_axe(d)));
module cl_valve_hp_corps() rfm(cl_valve(CL_VH, [1,0,0], 8.5, CL_RL));
module cl_valve_hp_obus() rfm(cl_obus(CL_VH, [1,0,0], 8.5, CL_RL));
module cl_valve_hp_bouchon() rfm(cl_bouchon(CL_VH, [1,0,0], 8.5, CL_RL));
module cl_valve_bp_corps() rfm(cl_valve(CL_VB, CL_DVB, 7, CL_RA));
module cl_valve_bp_obus() rfm(cl_obus(CL_VB, CL_DVB, 7, CL_RA));
module cl_valve_bp_bouchon() rfm(cl_bouchon(CL_VB, CL_DVB, 7, CL_RA));

// ============================================================ DÉTENDEUR (bloc à quatre orifices ; seul morceau en extrusions 2D percées, avec la piste et le plateau)
module cl_dv2d(d, g) difference() {
    offset(delta=-d) rrect(34, 74, 3, $fn=24);
    for (S=[[-18,CL_RL],[22,CL_RA]]) translate([0,S[0]]) circle(S[1]+2+g*0.8, $fn=32);
    translate([0,1.4]) circle(3.4, $fn=20);
    for (s=[-1,1]) translate([s*11.5,1.4]) circle(2.2, $fn=16);
}
module cl_detendeur_bloc() translate([CL_DV[0],CL_DV[1],560]) rf_to_yz() for (l=[[-14,1.02,1.2,1],[-13,26,0,0],[12.98,1.02,1.2,1]])
    translate([0,0,l[0]]) linear_extrude(height=l[1]) cl_dv2d(l[2], l[3]);
module cl_detendeur_tete() rfm(rfm_t(rfm_j([
    rfm_rev([[0,596.6],[9,596.6],[9,601],[15,602.6],[16.4,603.4],[16.8,604.4],[16.4,605.4],[15,606],[13,608.6],[9,610.6],[4,611.4],[0,611.4]], 48),      // tête thermostatique à membrane
    rfm_rev([[0,611],[1.6,611],[1.6,615],[1,616],[0,616]], 14),
    rfm_rev([[0,523.4],[6.6,523.4],[6.6,520],[6,519.2],[3.4,519.2],[3,520.6],[0,520.6]], 6)]), cl_tr([CL_DV[0],CL_DV[1],0])));                               // vis de réglage du ressort

// ============================================================ ÉVAPORATEUR À PLAQUES
CL_NP = 18;                                              // plaques au pas de 10 mm, réservoirs formés par les coupelles empilées
module cl_evaporateur_ailettes() translate([CL_EV[0]-18.4, CL_EV[1], CL_EV[2]]) rf_to_yz() linear_extrude(height=36.8) rotate(90) rf_ailettes2d(196, 183, 10, 3, 2.9, 0.26);
module cl_evaporateur_plaques() rfm(rfm_j(concat(
    [for (k=[0:CL_NP]) rfm_t(rfm_box(38, 232, -1.5, 1.5, 9, 0.7, 0.7, 5, 1), rfm_o([CL_EV[0], CL_EV[1]-90+10*k, CL_EV[2]],[0,1,0],[1,0,0]))],
    [for (x=[-9.5,9.5], z=[-107,107]) rfm_t(rfm_rev(concat([[0,-93]], [for (k=[0:CL_NP]) each [[7.2,-93+10*k+(k>0?-1.6:0)],[8.6,-91+10*k],[8.6,-89+10*k],[7.2,-86.4+10*k]]], [[0,93.6]]), 28), rfm_o([CL_EV[0]+x, CL_EV[1], CL_EV[2]+z],[0,1,0]))])));
CL_XI = CL_EV[0]-9.5;  CL_XO = CL_EV[0]+9.5;
module cl_evaporateur_tubulures() rfm(rfm_j([
    cl_tube([[-140,-90,582],[CL_XO,-90,582],[CL_XO,-90+0.5,582],[CL_XO,-63,579]], CL_RA-1.4, 8),
    cl_tube([[-140,-90,542],[CL_XI,-90,542],[CL_XI,-90,579],[CL_XI,-63,579]], CL_RL+0.6, 13),
    rfm_t(rfm_box(36, 76, 0, 9, 5, 0.8, 0.8, 5), rfm_o([-158.1,-90,561],[1,0,0],[0,1,0])),
    for (S=[[582,CL_RA],[542,CL_RL]]) rfm_t(rfm_rev([[S[1]-1.6,0],[S[1],0],[S[1],6.4],[S[1]-0.6,7],[S[1]-1.6,7]], 32), rfm_o([-149.1,-90,S[0]],[1,0,0]))]));
module cl_evaporateur_mousses() rfm(rfm_j([for (z=[[346.6,356],[588,601.4]]) rfm_t(rfm_box(44, 184, z[0], z[1], 3, 1, 1), cl_tr([CL_EV[0],CL_EV[1],0]))]));

// ============================================================ BLOC DE CLIMATISATION (contexte translucide) ET TABLIER
function cl_spi(d) = concat([for (i=[0:60]) let(a=30+330*i/60, r=80+40*i/60-d) [r*cos(a), r*sin(a)]], [[120-d,150],[55+d,150],[55+d,72]]);
module cl_coque(d) {
    translate([CL_BL[0],CL_BL[1],452+d]) linear_extrude(height=88-2*d) polygon(cl_spi(d));
    hull() { translate([-345+d,-182,452+d]) cube([65-2*d, 4, 88-2*d]); translate([-303+d,-112,344+d]) cube([98-2*d, 1, 260-2*d]); }
    translate([-303+d-(d>0?5:0),-112.5+(d>0?1:0),344+d]) cube([98-2*d+(d>0?5:0), 239-(d>0?1+d:0), 260-2*d]);
    if (d == 0) translate([-206,-116,512]) cube([54, 52, 104]);                                   // manchon vers le tablier
}
module cl_ctx_boitier() difference() {
    cl_coque(0); cl_coque(2.4);
    translate([CL_BL[0],CL_BL[1],445]) cylinder(r=77.5, h=20, $fn=72);
    translate([CL_BL[0],CL_BL[1],530]) cylinder(r=63, h=20, $fn=72);
    translate([CL_RS[0],CL_RS[1],450]) cube([57, 43, 12], center=true);
    translate([-210,-113.6,514.4]) cube([70, 47.2, 99.2]);
}
module cl_ctx_tablier() translate([-152,0,0]) rf_to_yz() linear_extrude(height=1.5) difference() {
    translate([-5,560]) rrect(330, 250, 24, $fn=32); translate([-90,564]) rrect(47, 99, 5, $fn=24);
}

// ============================================================ PULSEUR D'AIR
module cl_pulseur_moteur() rfm(rfm_t(rfm_j(concat([rfm_rev([[0,391],[9,391],[10,392],[10,395],[30,395],[34,396.6],[35.8,400],[35.8,452],[33,455.4],[12,456],[11,458],[11,461],[0,461]], 60),
    rfm_rev([[0,460],[4,460],[4,527],[3.4,528],[0,528]], 20)], [for (k=[0:11]) cl_nerv([[34,402],[37,403],[37,440],[34,441]], 1, k*30)])), cl_tr([CL_BL[0],CL_BL[1],0])));
module cl_pulseur_flasque() rfm(rfm_t(rfm_j(concat([rfm_t(rfm_anneau(rfm_lobe(86, 103, [90,210,330], 7, 180), 36.2, 446.2, 451.8, 1), cl_tr([0,0,0])),
    rfm_rev([[36,428],[39,428],[39.6,428.8],[39.6,446.6],[36,446.6]], 60)],
    [for (k=[0:17]) cl_nerv([[39,430],[41,430],[80,443.6],[80,446.4],[39,446.4]], 1, k*20)],
    [rfm_t(cl_prise(28, 17, 24, 3), rfm_o([0,-60,436],[0,-1,0],[1,0,0])), rfm_t(rfm_box(26,16,-22,2,3,1,1), rfm_o([0,-60,436],[0,-1,0],[1,0,0]))])), cl_tr([CL_BL[0],CL_BL[1],0])));
module cl_pulseur_vis() rfm(rfm_t(rfm_j([for (a=[90,210,330]) rfm_vis([96*cos(a),96*sin(a),446.2],[0,0,1],2.4,12,8,5)]), cl_tr([CL_BL[0],CL_BL[1],0])));
// turbine à cage d'écureuil : 43 aubes recourbées vers l'avant
module cl_pulseur_turbine() rfm(rfm_t(rfm_j(concat(
    [for (k=[0:42]) let(n=6, c=function(s) [for (i=[0:n]) let(t=i/n, r=60.5+13.5*t, a=26*t*t, e=(0.45+0.5*sin(180*t))*57.3/r*s) [r*cos(a+e), r*sin(a+e)]]) let(P=concat(c(-1), rfm_inv(c(1))))
        rfm_t(rfm_loft([for (z=[465,532]) [for (p=rfm_ccw(P)) [p[0],p[1],z]]]), cl_rz(k*360/43))],
    [rfm_rev([[62,530.6],[74.6,530.6],[75.4,531.4],[75.4,534],[74.6,534.8],[63,534.8],[62,534]], 96),
     rfm_rev(concat([[4,462.4],[74.6,462.4],[75.4,463.2],[75.4,465],[74.6,465.8],[60,465.8]], [for (i=[0:8]) let(t=i/8) [60-44*t, 466+52*pow(t,1.6)]], [[14.6,523],[13.6,524],[4,524]]), 96)])), cl_tr([CL_BL[0],CL_BL[1],0])));

// ============================================================ RÉSISTANCE (sous le conduit d'air, élément chauffant dans le flux)
module cl_resistance_platine() rfm(rfm_t(rfm_j([
    rfm_box(78, 54, -4, -0.05, 6, 0.8, 0.4), rfm_box(54, 40, -1, 3, 4, 0.3, 0.8), rfm_t(cl_prise(36, 17, 22, 3), rfm_o([0,0,-3.4],[0,0,-1],[1,0,0])),
    rfm_box(4, 26, 2, 46, 1.4, 0.4, 1, 3, 3, [-24,0]), rfm_box(4, 26, 2, 46, 1.4, 0.4, 1, 3, 3, [24,0]), rfm_box(50, 3, 2, 40, 1, 0.4, 0.8)]), cl_tr(CL_RS)));
module cl_resistance_element() rfm(rfm_t(rfm_j(concat(
    [for (k=[[-9,12,15],[-9,30,11],[9,12,9],[9,30,13]]) rfm_t(rfm_helice(5.6, 5.6, 0.75, k[2]*0.8, 42, 14, 6), rfm_o([-21,k[0],k[1]],[1,0,0]))],
    [for (k=[[-9,12,15],[-9,30,11],[9,12,9],[9,30,13]]) let(a=360*floor(k[2]*0.8*14)/14) each [rfm_cyl([-20.3,k[0],k[1]],[-20.3,k[0]-5.6,k[1]],0.75,8,0.1),
        rfm_cyl([20.4,k[0],k[1]],[20.4,k[0]-5.6*cos(a),k[1]-5.6*sin(a)],0.75,8,0.1)]],                  // pattes des boudins
    [for (y=[-9,9], z=[12,30]) rfm_cyl([-25.6,y,z],[-20,y,z],2.2,14)], [for (y=[-9,9], z=[12,30]) rfm_cyl([20.6,y,z],[25.6,y,z],2.2,14)])), cl_tr(CL_RS)));
module cl_resistance_metal() rfm(rfm_t(rfm_j(concat([rfm_t(cl_broches(5, 5.6, 18), rfm_o([0,0,-3.4],[0,0,-1],[1,0,0])), rfm_cyl([-9,0,42.4],[9,0,42.4],3,18), rfm_cyl([-24,0,42.4],[24,0,42.4],0.7,8,0.1)],
    [for (s=[-1,1]) rfm_vis([s*33,0,-4],[0,0,1],2.2,12,7,4)])), cl_tr(CL_RS)));

// ============================================================ JOINTS TORIQUES (un par raccord ouvert)
module cl_joints_compresseur() rfm(rfm_j([cl_joint(CL_S_CHP), cl_joint(CL_S_CBP)]));
module cl_joint_entree() rfm(cl_joint(CL_S_KE));
module cl_joints_liaison() rfm(cl_joint(CL_S_KS));
module cl_joint_filtre_entree() rfm(cl_joint(CL_S_BE));
module cl_joint_filtre_sortie() rfm(cl_joint(CL_S_BS));
module cl_joints_detendeur() rfm(rfm_j([cl_joint(CL_S_DHP), cl_joint(CL_S_DBP)]));
module cl_joints_evaporateur() rfm(rfm_j([for (S=[[542,CL_RL],[582,CL_RA]]) cl_tore([-145.6,-90,S[0]],[1,0,0],S[1]+0.9)]));
