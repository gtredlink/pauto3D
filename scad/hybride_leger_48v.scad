// Thème HYBRIDE LÉGER 48 V à courroie : alterno-démarreur ouvert, courroie, tendeur double effet, batterie 48 V,
// convertisseur 48/12 V, batterie 12 V, démarreur 12 V, câblage et masses.
// Repère moteur de courroie_accessoires.scad : vilebrequin = X (distribution vers -X), cylindres vers +Z, accessoires côté -Y.
// Façade : u = -Y, v = +Z, w = -X, w = 0 au milieu des gorges (matrice CA_M) ; axe w des accessoires.
// Disposition « système » : batteries et convertisseur rapprochés du moteur sur un plancher de contexte ; sur la voiture ils sont
// souvent sous un siège ou dans le coffre. Maillages rfm_* réunis sans calcul booléen, un polyèdre par appel.
// Alterno-démarreur : rotor à griffes bobiné (8 paires de pôles), bagues et balais, onduleur à l'arrière, refroidi par air ;
// poulie FIXE : la courroie est tantôt menante, tantôt menée. Listes CAF_* de l'alternateur, agrandies (HL_S) et allongées (HL_D).
include <courroie_accessoires.scad>
include <demarrage_charge.scad>

// ============================================================ IMPLANTATION
HL_AL = [200, 190];                 // axe de l'alterno-démarreur (u, v)
HL_S  = 1.18;                       // machine plus grosse qu'un alternateur
HL_D  = 14;                         // allongement du paquet de tôles
HL_RG = 30;                         // galets Ø 60
HL_RT = 80;                         // rayon des bras du tendeur autour de l'axe de la machine
HL_A1 = 205;  HL_A2 = 292;          // direction des deux galets
HL_G1 = ca_pol(HL_AL, HL_RT, HL_A1);  HL_G2 = ca_pol(HL_AL, HL_RT, HL_A2);
HL_BELT = [[0, 0, CA_RCK+CA_JEU, 1], [CA_AC[0], CA_AC[1], CA_RAC+CA_JEU, 1], [HL_G2[0], HL_G2[1], HL_RG+CA_DOS+CA_JEU, -1],
           [HL_AL[0], HL_AL[1], CA_RAL+CA_JEU, 1], [HL_G1[0], HL_G1[1], HL_RG+CA_DOS+CA_JEU, -1]];
HL_B = [-130, -560, -150];          // batterie 48 V : centre du fond
HL_C = [-110, -900, -150];          // convertisseur : centre du fond
HL_12 = [330, -560, -110];          // batterie 12 V : centre du fond, face vers -X
HL_ST = [88, -147, -30];            // démarreur : arrière de la carcasse, nez vers +X
module hl_12() translate(HL_12) rotate(-90) children();
module hl_st() translate(HL_ST) rotate(90) translate(-DC_STR) children();

// ============================================================ OUTILS
HL_MA = CA_M*cl_tr([HL_AL[0], HL_AL[1], 0])*[[HL_S,0,0,0],[0,HL_S,0,0],[0,0,HL_S,0],[0,0,0,1]];   // repère de la machine
module hl_a(L) rfm(rfm_t(rfm_j(L), HL_MA));
function hl_ap(p) = let(q=HL_MA*[p[0],p[1],p[2],1]) [q[0],q[1],q[2]];
// cosse à œillet sertie : appui en p, goujon vers n, fût vers d ; hl_ce = départ du câble
function hl_cosse(p, n, d, r=9) = rfm_t(rfm_j([rfm_anneau(ca_cap([0,0],r,[15,0],6.4), 4.3, 0, 3, 0.4), rfm_box(9, 11, 0.4, 9, 1, 0.4, 2, 3, 2, [17.5,0]),
    rfm_t(rfm_rev([[0,16],[7,16],[7.8,17],[7.8,30.4],[7.2,31],[0,31]], 24), [[0,0,1,0],[0,1,0,0],[-1,0,0,8.2],[0,0,0,1]])]), rfm_o(p, n, d));
function hl_ce(p, n, d) = p + 31.05*d + 8.2*n;
function hl_cable(P, r=6.5, R=26) = rfm_tube(len(P)>2 ? rf_chemin(P, R, 9) : P, r, 0, 16, 0.4);
function hl_goujon(p, n, h, e=3) = rfm_t(rfm_j([rfm_rev([[0,-2],[4,-2],[4,h-1],[3.2,h],[0,h]], 18), rfm_rev([[0,e+0.05],[7.4,e+0.05],[7.4,e+6],[6.8,e+6.6],[0,e+6.6]], 6)]), rfm_o(p, n));
function hl_bx(sx, sy, z0, z1, r, c=[0,0,0], b=1) = rfm_t(rfm_box(sx, sy, z0, z1, r, b, b, 5, 3), cl_tr(c));
function hl_cuve(sx, sy, h, r, e, c) = let(A=function(d,z) [for (p=rfm_rr(sx-2*d, sy-2*d, max(r-d,0.6), 5)) [p[0],p[1],z]])     // bac ouvert
    rfm_t(rfm_loft([A(2,0), A(0,2), A(0,h-7), A(-5,h-6), A(-5,h), A(e,h), A(e,e)]), cl_tr(c));
function hl_miroir(m, w0) = rfm_flip([[for (p=m[0]) [p[0],p[1],2*w0-p[2]]], m[1]]);

// ============================================================ 1. COURROIE
HL_SG = kt_segs(HL_BELT);
HL_STN = [for (i=[0:len(HL_SG)-1]) let(g=HL_SG[i]) if (g[1] != 0) let(n=ceil(g[0]/abs(g[1])*180/PI/3)) each [for (k=[0:n]) [g, g[0]*k/n]]];
echo(longueur=crr_sum([for (g=HL_SG) g[0]]), enroulements=crr_wraps(HL_BELT));
module hl_courroie() ca_p([rfm_flip(rfm_loft([for (s=HL_STN) [for (q=CA_SEC) let(p=kt_q(s[0], s[1], q[0])) [p[0], p[1], q[1]]]], true))]);

// ============================================================ 2. TENDEUR DOUBLE EFFET : deux bras coaxiaux à la machine, tirés l'un vers l'autre
HL_GA = [rfm_rev([[HL_RG-0.5,-13.5],[HL_RG,-13],[HL_RG,13],[HL_RG-0.5,13.5],[HL_RG-2.6,13.5],[HL_RG-3,12.6],[HL_RG-3,3],[HL_RG-4,1.6],[23.6,1.6],[23,3],[23,7.4],[22.4,8],[20,8],[20,-8],[22.4,-8],[23,-7.4],[23,-3],[23.6,-1.6],[HL_RG-4,-1.6],[HL_RG-3,-3],[HL_RG-3,-12.6],[HL_RG-2.6,-13.5]], 96)];
function hl_2(L) = concat(ca_d(L, HL_G1), ca_d(L, HL_G2));
module hl_tendeur_galets() ca_p(hl_2(HL_GA));
module hl_tendeur_roulements() ca_p(hl_2(CA_RLT));
module hl_tendeur_caches() ca_p(hl_2(concat([CA_CAC], CA_CAG)));
module hl_tendeur_vis() ca_p(hl_2([ca_vis([0,0], 7.02, 3.95, 30, 13, 8)]));
// un bras : anneau (w0, w1) autour de la poulie, oreille vers l'angle a, bossage du galet, tenon du ressort à l'angle b
function hl_bras(a, b, w0, w1) = let(g=HL_RT*[cos(a),sin(a)], t=46*[cos(b),sin(b)]) [
    rfm_rev([[35,w0],[53,w0],[54,w0+0.8],[54,w1-0.8],[53,w1],[35,w1]], 96),
    ca_patte(g, 13, 46*[cos(a),sin(a)], 15, 4.3, w0, w1, 0.8),
    rfm_t(rfm_rev([[4.3,w1-1],[13,w1-1],[12,-12.6],[11,-7.05],[4.3,-7.05]], 40), cl_tr([g[0],g[1],0])),
    rfm_t(rfm_box(5, 12, w1-1, -11.2, 1, 0.3, 0.8), cl_tr([t[0],t[1],0])*cl_rz(b+90))];
module hl_tendeur_bras_a() ca_p(hl_bras(HL_A1, 218, -22, -17.5), HL_AL);
module hl_tendeur_bras_b() ca_p(hl_bras(HL_A2, 280, -27, -22.5), HL_AL);
module hl_tendeur_ressort() ca_p([rfm_tube([for (i=[0:260]) let(t=i/260, a=221.4+(276.6-221.4)*t, b=360*13*t, r=46+4*cos(b)) [r*cos(a), r*sin(a), -12.4+4*sin(b)]], 0.95, 0, 7, 0.1)], HL_AL);
module hl_tendeur_socle() ca_p(concat([rfm_rev([[31.2,-29.9],[56,-29.9],[56,-27.5],[34.4,-27.5],[34.4,-16.2],[33.4,-15.4],[31.2,-15.4]], 96)],
    [for (a=[30,150,270]) rfm_t(rfm_anneau(ca_cap([0,0],6.4,[-14,0],9), 2.6, -31.3, -28, 0.6), cl_rz(a)*cl_tr([62,0,0]))]), HL_AL);
module hl_tendeur_vis_socle() ca_p([for (a=[30,150,270]) ca_vis([62*cos(a),62*sin(a)], -27.95, 2.5, 11, 8, 5)], HL_AL);

// ============================================================ 3. ALTERNO-DÉMARREUR (repère machine : axe w, poulie devant)
module hl_poulie() ca_p([rfm_rev(concat([[10.3,-17.2],[17,-17.2],[17.6,-16.4],[17.6,-14],[26.6,-14],[CA_RAL+0.6,-13.2],[CA_RAL+0.6,-12.6]], ca_gorges(CA_RAL),
    [[CA_RAL+0.6,12.6],[CA_RAL+0.6,13.6],[26.6,14.2],[22,14.2],[21,13.4],[20,5],[10.3,5]]), 96)], HL_AL);
module hl_poulie_ecrou() ca_p([rfm_rev([[8,5.05],[16.4,5.05],[16.4,7.4],[13.8,8],[8,8]], 40), rfm_rev([[8,7.9],[13.6,7.9],[13.6,14.4],[12.6,15.6],[8,15.6]], 6)], HL_AL);
HL_PT = [[-27,-74],[-71,33]];                                                         // pattes, repère machine
module hl_palier_avant() hl_a(concat(CAF_AV, [for (p=HL_PT) ca_patte(p, 11, 0.62*p, 14, 4.6, -47.9, -35, 1.2)]));
module hl_tirants() hl_a([for (a=CA_TI) rfm_vis([67.6*cos(a),67.6*sin(a),-47.98], [0,0,-1], 2.25, 52+HL_D, 8, 5)]);
module hl_roulements() hl_a(concat(CAF_RLT, [cl_bague(15.6, 19.9, -134.8, -125, 48, 0.3), cl_bague(9.4, 13, -134.8, -125, 48, 0.3), cl_bague(12.9, 15.7, -133.6, -126.2, 48, 0.2)]));
module hl_stator_toles() hl_a([rfm_rev(concat([[45,-90-HL_D],[45,-62]], [for (i=[0:20]) each [[62.6,-62-2*i],[62.6,-63.3-2*i],[61.9,-63.4-2*i],[61.9,-63.9-2*i]]]), 96)]);
module hl_stator_bobinage() hl_a([for (s=[-1,1], k=[0:47]) let(w=s>0?-62.4:-89.6-HL_D, h=s*12, a=7.5*k, P=function(r,b,z) [r*cos(a+b),r*sin(a+b),z])
    rfm_tube([P(48,0,w), P(48.5,1,w+0.45*h), P(50.6,6,w+h), P(54,12,w+0.8*h), P(54.6,14,w+0.3*h), P(54.6,14.5,w)], 1.5, 0, 6, 0.1)]);
// demi-roue polaire : moyeu, plateau et huit griffes effilées
HL_GR = concat([rfm_rev([[9.55,-83],[20,-83],[20,-72],[34.6,-72],[34.6,-62.4],[33.6,-62],[9.55,-62]], 60)],
    [for (k=[0:7]) rfm_flip(rfm_loft([for (s=[[-62,14.6,30,42.6],[-63,15,30,43.6],[-72,14.6,34.2,43.6],[-91.5,7.4,39,43.6],[-93,6.6,39.4,42.8]])
        concat([for (j=[-3:3]) let(a=45*k+s[1]*j/3) [s[3]*cos(a), s[3]*sin(a), s[0]]], [for (j=[3:-1:-3]) let(a=45*k+s[1]*j/3) [s[2]*cos(a), s[2]*sin(a), s[0]]])]))]);
module hl_rotor_griffes() hl_a(concat(HL_GR, [for (m=HL_GR) rfm_t(hl_miroir(m, -83), cl_rz(22.5))]));
module hl_rotor_bobine() hl_a([rfm_rev(concat([[20.2,-72.2],[20.2,-93.8]], [for (i=[0:8]) each [[33.4,-93.8+2.4*i],[34.2,-92.6+2.4*i]]]), 60)]);
module hl_rotor_ventilateurs() hl_a(concat([for (s=[[-61.95,-60],[-90.2-HL_D-1.9,-90.1-HL_D]]) cl_bague(9.6, 42, s[0], s[1], 60, 0.2)],
    [for (q=[-54.4,-111.8], k=[0:12]) let(a=360/13*k) rfm_ruban([for (t=[0:4]) let(r=24+4.4*t, b=a+3.2*t) [r*cos(b), r*sin(b), q]], [0,0,1], q>-60 ? 11.6 : 11.8, 1.1)]));
module hl_arbre() hl_a([rfm_rev([[0,-153],[7,-153],[7,-125],[9.35,-124.8],[9.35,-62],[9.5,-61.9],[9.5,-19],[8.6,-18],[8.6,4.2],[6.7,4.4],[6.7,13.4],[6,14.2],[0,14.2]], 40), cl_bague(9.4, 13.4, -27, -15.1, 44, 0.4)]);
module hl_bagues() hl_a([for (w=[-145,-151.6]) cl_bague(7.02, 9.6, w, w+5, 40, 0.3)]);
module hl_palier_arriere() hl_a(ca_d(CAF_AR, [0,0,-HL_D]));

// ---------- onduleur : dissipateur, modules, carte et condensateurs, porte-balais, bornes, capot
HL_W = -121-HL_D;                                                                     // arrière du palier
module hl_ond_dissipateur() hl_a(concat([cl_bague(21, 57, HL_W-4, HL_W-0.05, 84, 0.5)], [for (k=[0:35]) if (abs(k-9) > 3) cl_nerv([[56,HL_W-0.4],[60.6,HL_W-0.4],[60.6,HL_W-15],[56,HL_W-15],[56,HL_W-4]], 0.7, 10*k)],
    [rfm_rev([[53.6,HL_W-3.6],[56.4,HL_W-3.6],[56.4,HL_W-15],[53.6,HL_W-15]], 84)]));
HL_AM = [150, 210, 270];                                                              // trois modules de puissance, un par paire de phases
module hl_ond_modules() hl_a([for (a=HL_AM) rfm_t(rfm_box(22, 30, HL_W-10, HL_W-4.05, 1.5, 0.5, 0.3), cl_rz(a)*cl_tr([38.5,0,0]))]);
module hl_ond_pattes() hl_a([for (a=HL_AM, j=[-2:2]) rfm_t(rfm_box(1.6, 3, HL_W-12, HL_W-9.6, 0.4, 0.2, 0.2, 2, 1), cl_rz(a)*cl_tr([45,5.6*j,0]))]);
module hl_ond_carte() hl_a([cl_bague(21.5, 52.4, HL_W-13.6, HL_W-12, 84, 0.2)]);
module hl_ond_condensateurs() hl_a(concat([for (a=[128,152,176,200,224,248,272,296]) rfm_t(rfm_rev([[0,HL_W-13.62],[6.2,HL_W-13.62],[6.2,HL_W-26],[5.4,HL_W-27],[0,HL_W-27]], 24), cl_rz(a)*cl_tr([44,0,0]))]));
module hl_ond_puces() hl_a([for (q=[[160,29,9],[205,29,11],[250,29,8],[285,29,7]]) rfm_t(rfm_box(q[2], q[2], HL_W-16, HL_W-13.62, 0.5, 0.2, 0.2, 2, 1), cl_rz(q[0])*cl_tr([q[1],0,0]))]);
module hl_balais_support() hl_a([rfm_t(rfm_box(15, 15, HL_W-19, HL_W-13.62, 1.5, 0.6, 0.4), cl_tr([0,30,0])), rfm_t(rfm_box(9, 14, HL_W-20, HL_W-8.4, 1, 0.4, 0.4), cl_tr([0,19.4,0]))]);
module hl_balais() hl_a([for (w=[-142.5,-149.1]) rfm_t(rfm_box(4.6, 3.6, 9.65, 12.35, 0.3, 0.1, 0.1, 1, 1), rfm_o([0,0,w],[0,1,0],[1,0,0]))]);
HL_BP = [32, 21];  HL_BN = [32, -19];  HL_WC = HL_W-33;                                // bornes (u, v) et fond du capot
module hl_ond_capot() hl_a(concat([rfm_rev([[53.55,HL_W-15.2],[58.4,HL_W-15.2],[59,HL_W-16],[59,HL_W-28],[56.4,HL_WC+1],[53,HL_WC],[0,HL_WC],[0,HL_WC+2.2],[52,HL_WC+2.2],[53.55,HL_W-27]], 84)],
    [for (k=[0:23]) if (abs(k-6) > 1) cl_nerv([[58,HL_W-17],[60.6,HL_W-17],[60.6,HL_W-27],[58,HL_W-29]], 1.4, 15*k)],
    [rfm_t(rfm_box(26, 18, 40, 60, 3, 0.6, 1), rfm_o([0,0,HL_W-23],[cos(90),sin(90),0],[0,0,1])*[[0,-1,0,0],[1,0,0,0],[0,0,1,0],[0,0,0,1]]),
     rfm_t(cl_prise(24, 14, 16), rfm_o([0,59.6,HL_W-23],[0,1,0],[1,0,0]))]));
module hl_ond_isolant_plus() hl_a([rfm_t(rfm_rev([[0,0.05],[12,0.05],[12,4],[11,5],[0,5]], 32), rfm_o([HL_BP[0],HL_BP[1],HL_WC],[0,0,-1]))]);
module hl_ond_isolant_moins() hl_a([rfm_t(rfm_rev([[0,0.05],[12,0.05],[12,4],[11,5],[0,5]], 32), rfm_o([HL_BN[0],HL_BN[1],HL_WC],[0,0,-1]))]);
HL_PP = hl_ap([HL_BP[0],HL_BP[1],HL_WC-5]);  HL_PN = hl_ap([HL_BN[0],HL_BN[1],HL_WC-5]);        // appuis des cosses
module hl_ond_goujons() rfm(rfm_j([for (p=[HL_PP,HL_PN]) hl_goujon(p, [1,0,0], 17)]));

// ============================================================ 4. BATTERIE 48 V : bac, douze éléments, barrettes, gestion, contacteur, fusible
HL_BT = [HL_B[0], HL_B[1]+56, HL_B[2]];                                                // centre des éléments (côté moteur)
function hl_cy(k) = 14.6*(k-5.5);
module hl_b48_bac() rfm(rfm_j([hl_cuve(190, 320, 108, 12, 4, HL_B),
    hl_bx(108, 27, 52, 80, 3, HL_B+[0,173.4,0]), hl_bx(108, 27, 8, 32, 3, HL_B+[0,-173.4,0]),                                       // borniers
    for (s=[-1,1], x=[-60,60]) hl_bx(28, 26, 0, 7, 5, HL_B+[x, s*172, 0], 0.8)]));
module hl_b48_couvercle() rfm(rfm_j([hl_bx(200, 330, 108.05, 122, 14, HL_B, 2.5), for (k=[-2:2]) hl_bx(150, 6, 121, 125, 2.5, HL_B+[0,-20+k*26,0], 1.2)]));
module hl_b48_couvercle_vis() rfm(rfm_j([for (x=[-1,1], y=[-1,0,1]) rfm_vis(HL_B+[90*x,150*y,123.6], [0,0,-1], 2.4, 13, 8, 5)]));
module hl_b48_etiquette() translate(HL_B+[-95.05,0,54]) rotate([90,0,-90]) linear_extrude(height=0.9) rrect(210, 62, 5);
module hl_b48_marquage() translate(HL_B+[-95.95,0,54]) rotate([90,0,-90]) linear_extrude(height=0.7) {
    translate([0,12]) text("48 V  LITHIUM", size=20, font="Liberation Sans:style=Bold", halign="center", valign="center", $fn=8);
    translate([0,-15]) text("8 Ah   0,4 kWh   Li-ion", size=12, font="Liberation Sans:style=Bold", halign="center", valign="center", $fn=8); }
module hl_b48_elements() rfm(rfm_j([for (k=[0:11]) hl_bx(146, 13.4, 4.05, 88, 2, HL_BT+[0,hl_cy(k),0], 0.8)]));
module hl_b48_bornes() rfm(rfm_j([for (k=[0:11], s=[-1,1]) hl_bx(16, 8, 87.5, 90.4, 1, HL_BT+[52*s,hl_cy(k),0], 0.3)]));
// montage en série : la barrette relie deux éléments voisins, alternativement d'un côté puis de l'autre
module hl_b48_barrettes() rfm(rfm_j(concat([for (k=[0:10]) hl_bx(14, 21.6, 90.45, 92.4, 2, HL_BT+[52*(k%2==0?1:-1),(hl_cy(k)+hl_cy(k+1))/2,0], 0.4)],
    [hl_bx(14, 9, 90.45, 92.4, 2, HL_BT+[-52,hl_cy(0)-1,0], 0.4), hl_bx(14, 9, 90.45, 92.4, 2, HL_BT+[-52,hl_cy(11),0], 0.4)])));
HL_BE = [HL_B[0], HL_B[1]-96, HL_B[2]];                                                // compartiment électronique
module hl_b48_carte() rfm(rfm_j([hl_bx(150, 96, 74, 75.6, 3, HL_BE, 0.2)]));
module hl_b48_carte_puces() rfm(rfm_j(concat([for (x=[-66,66], y=[-40,40]) hl_bx(8, 8, 4.05, 73.95, 2, HL_BE+[x,y,0], 0.5)],
    [for (q=[[-30,10,16],[4,-14,12],[38,16,14],[40,-22,9]]) hl_bx(q[2], q[2], 75.62, 78, 0.6, HL_BE+[q[0],q[1],0], 0.3), hl_bx(44, 9, 75.62, 86, 1, HL_BE+[-34,-36,0], 0.5)])));
module hl_b48_contacteur() rfm(rfm_j([hl_bx(48, 44, 4.05, 52, 4, HL_BE+[-34,12,0], 1.5), hl_bx(40, 5, 51.5, 60, 1, HL_BE+[-34,12,0], 0.5)]));
module hl_b48_fusible() rfm(rfm_j([hl_bx(22, 40, 4.05, 34, 3, HL_BE+[24,12,0], 1)]));
module hl_b48_shunt() rfm(rfm_j([hl_bx(16, 62, 4.05, 9, 2, HL_BE+[52,8,0], 0.6), hl_bx(18, 22, 4.05, 20, 2, HL_BE+[52,8,0], 0.8)]));
HL_QP = HL_B+[34,174,80];  HL_QN = HL_B+[-34,174,80];                                   // goujons + et -, vers l'alterno-démarreur
HL_KP = HL_B+[34,-174,32]; HL_KN = HL_B+[-34,-174,32];                                  // goujons + et -, vers le convertisseur
module hl_b48_goujons() rfm(rfm_j([hl_goujon(HL_QP, [0,0,1], 17), hl_goujon(HL_QN, [0,0,1], 20, 6), hl_goujon(HL_KP, [0,0,1], 17), hl_goujon(HL_KN, [0,0,1], 17)]));

// ============================================================ 5. CONVERTISSEUR 48/12 V
module hl_dc_carter() rfm(rfm_j([hl_cuve(170, 150, 48, 8, 4, HL_C), for (s=[-1,1], x=[-60,60]) hl_bx(24, 24, 0, 6, 5, HL_C+[x,s*82,0], 0.8),
    hl_bx(42, 44, 14, 40, 3, HL_C+[102,0,0])]));
module hl_dc_carte() rfm(rfm_j([hl_bx(156, 136, 14, 15.6, 3, HL_C, 0.2), for (x=[-68,68], y=[-58,58]) hl_bx(9, 9, 4.05, 13.95, 2, HL_C+[x,y,0], 0.4)]));
module hl_dc_bobines() rfm(rfm_j([for (x=[-44,0,44]) each [hl_bx(36, 34, 15.65, 24, 2, HL_C+[x,-24,0], 0.6), hl_bx(36, 34, 34, 42, 2, HL_C+[x,-24,0], 0.6), hl_bx(15, 34, 23.5, 34.5, 2, HL_C+[x,-24,0], 0.4)]]));
module hl_dc_cuivre() rfm(rfm_j([for (x=[-44,0,44]) hl_bx(27, 24, 24.6, 33.6, 6, HL_C+[x,-24,0], 1)]));
module hl_dc_puces() rfm(rfm_j(concat([for (k=[0:5]) hl_bx(12, 16, 15.65, 19.6, 0.8, HL_C+[-55+22*k,14,0], 0.3)], [for (k=[0:4]) rfm_t(rfm_rev([[0,15.65],[8,15.65],[8,36],[7,37.4],[0,37.4]], 24), cl_tr(HL_C+[-48+24*k,46,0]))])));
module hl_dc_couvercle() rfm(rfm_j([hl_bx(180, 160, 48.05, 53, 10, HL_C, 1), for (k=[-8:8]) hl_bx(152, 2.6, 52, 68, 1.2, HL_C+[0,8.4*k,0], 0.8)]));
module hl_dc_couvercle_vis() rfm(rfm_j([for (x=[-1,1], y=[-1,1]) rfm_vis(HL_C+[82*x,74*y,54.6], [0,0,-1], 1.9, 8, 7, 4)]));
HL_CO = HL_C+[108,0,40];                                                                // goujon de sortie 12 V
module hl_dc_goujon() rfm(hl_goujon(HL_CO, [0,0,1], 17));
module hl_dc_prises() rfm(rfm_j([for (x=[14,-54]) let(p=[HL_B[0]+x+20, HL_C[1]+80, HL_KP[2]+8.2]) rfm_t(rfm_rev([[6.7,0.05],[13,0.05],[13,4],[11,5],[11,18],[9.6,20],[6.7,20]], 32), rfm_o(p, [0,1,0]))]));

// ============================================================ 6. CÂBLES 48 V ET MASSE
HL_UX = [1,0,0];  HL_UY = [0,1,0];  HL_UZ = [0,0,1];
module hl_c48_plus() rfm(rfm_j([let(a=hl_ce(HL_PP,HL_UX,-HL_UY), b=hl_ce(HL_QP,HL_UZ,HL_UY)) hl_cable([a, [a[0],-335,a[2]], [b[0],-335,40], [b[0],-335+10,b[2]], b], 6.5, 24),
    let(a=hl_ce(HL_KP,HL_UZ,-HL_UY)) hl_cable([a, [a[0],HL_C[1]+80.1,a[2]]])]));
module hl_c48_moins() rfm(rfm_j([let(a=hl_ce(HL_PN,HL_UX,-HL_UY), b=hl_ce(HL_QN,HL_UZ,HL_UY)) hl_cable([a, [a[0],-303,a[2]], [b[0],-303,40], [b[0],-303,b[2]], b], 6.5, 24),
    let(a=hl_ce(HL_KN,HL_UZ,-HL_UY)) hl_cable([a, [a[0],HL_C[1]+80.1,a[2]]])]));
HL_M48 = [-262, -450, -150];                                                           // vis de masse du 48 V
module hl_c48_masse() rfm(let(a=hl_ce(HL_QN+[0,0,3.02],HL_UZ,-HL_UX), b=hl_ce(HL_M48,HL_UZ,HL_UY)) hl_cable([a, [b[0],a[1],a[2]], [b[0],a[1],b[2]], b], 6.5, 20));
module hl_c48_cosses() rfm(rfm_j([hl_cosse(HL_PP,HL_UX,-HL_UY), hl_cosse(HL_PN,HL_UX,-HL_UY), hl_cosse(HL_QP,HL_UZ,HL_UY), hl_cosse(HL_QN,HL_UZ,HL_UY),
    hl_cosse(HL_KP,HL_UZ,-HL_UY), hl_cosse(HL_KN,HL_UZ,-HL_UY)]));
module hl_c48_masse_cosses() rfm(rfm_j([hl_cosse(HL_QN+[0,0,3.02],HL_UZ,-HL_UX), hl_cosse(HL_M48,HL_UZ,HL_UY), rfm_vis(HL_M48+[0,0,4.62],[0,0,-1],3.9,4.5,13,8)]));

// ============================================================ 7. BATTERIE 12 V, CAPTEUR, DÉMARREUR (modules dc_*), CÂBLES 12 V
HL_VP = HL_12+[-81,-90,DC_PZ+9];  HL_VN = HL_12+[-135,90,DC_PZ+9];                      // goujons de la cosse + et du capteur
HL_M12 = [125, -400, -150];                                                            // vis de masse du 12 V
HL_D30 = HL_ST+[31.95,-14,DC_CTY+8];                                                   // borne 30 du contacteur
module hl_c12_dcdc() rfm(let(a=hl_ce(HL_CO,HL_UZ,HL_UX), b=hl_ce(HL_VP,HL_UZ,-HL_UY)) hl_cable([a, [95,a[1],a[2]], [b[0],-800,10], [b[0],-740,b[2]], b], 6, 34));
module hl_c12_demarreur() rfm(let(a=hl_ce(HL_VP+[0,0,3.02],HL_UZ,-HL_UX), b=hl_ce(HL_D30,-HL_UX,-HL_UY)) hl_cable([a, [165,a[1],a[2]], [165,-275,60], [b[0],-275,b[2]], b], 6.5, 26));
module hl_c12_masse() rfm(let(a=hl_ce(HL_VN,HL_UZ,HL_UY), b=hl_ce(HL_M12,HL_UZ,HL_UX)) hl_cable([a, [a[0],-396,a[2]], [a[0],-400,b[2]], b], 6.5, 24));
module hl_c12_cosses() rfm(rfm_j([hl_cosse(HL_CO,HL_UZ,HL_UX), hl_cosse(HL_VP,HL_UZ,-HL_UY)]));
module hl_c12_dem_cosses() rfm(rfm_j([hl_cosse(HL_VP+[0,0,3.02],HL_UZ,-HL_UX), hl_cosse(HL_D30,-HL_UX,-HL_UY)]));
module hl_c12_masse_cosses() rfm(rfm_j([hl_cosse(HL_VN,HL_UZ,HL_UY,6.6), hl_cosse(HL_M12,HL_UZ,HL_UX), rfm_vis(HL_M12+[0,0,4.62],[0,0,-1],3.9,4.5,13,8)]));

// ============================================================ 8. CONTEXTE
module hl_ctx_bloc() rfm(rfm_j([let(P=[[104,0],[104,12],[97,16],[97,76],[93,84],[74,92],[70,98],[70,210]], Q=concat(P, [for (i=[7:-1:0]) [-P[i][0],P[i][1]]]))
    rfm_loft([for (l=[[-187,3],[-184,0],[196,0],[199.95,3]]) [for (p=Q) [l[0], p[0]-sign(p[0])*l[1], p[1]]]]),
    rfm_t(rfm_box(368, 196, -70, -0.1, 14, 8, 0.5, 6), cl_tr([-0.5,0,0]))]));
module hl_ctx_cloche() translate([200,0,0]) rotate([90,0,90]) linear_extrude(height=10, convexity=6) difference() {
    hull() { circle(155, $fn=96); translate([HL_ST[1],HL_ST[2]]) for (s=[-62,62]) translate([s,-8]) circle(17, $fn=32); translate([HL_ST[1],HL_ST[2]+DC_CTY]) circle(40, $fn=48); }
    circle(40, $fn=48); translate([HL_ST[1],HL_ST[2]]) { circle(45.5, $fn=48); translate([0,DC_CTY]) circle(30.5, $fn=48); translate([-30.5,0]) square([61,DC_CTY]); for (s=[-62,62]) translate([s,-8]) circle(5.6, $fn=20); } }
module hl_ctx_volant() translate([268,0,0]) rotate([90,0,90]) { linear_extrude(height=12, convexity=8) difference() { polygon([for (i=[0:479]) let(a=0.75*i, r=(i%4<2)?134.5:130) r*[cos(a),sin(a)]]); circle(20, $fn=40); }
    translate([0,0,-68]) cylinder(r=30, h=68.1, $fn=48); }
module hl_ctx_compresseur() ca_p([rfm_rev(concat([[14,-196],[50,-196],[55,-190],[55,-23],[46,-22],[46,-12.4],[CA_RAC-2,-12.4]], ca_gorges(CA_RAC), [[CA_RAC-2,12.4],[14,12.4]]), 84),
    rfm_t(rfm_box(30, 44, -170, -80, 6, 2, 2), cl_tr([-52.9,40,0]))], CA_AC);
module hl_ctx_plancher() translate([68, -683, -158]) linear_extrude(height=7.95) rrect(740, 625, 30);
module hl_ctx_poulie() { ca_damper_couronne(); ca_damper_moyeu(); }
module hl_ctx_console() let(a=hl_u(HL_PT[0]), b=hl_u(HL_PT[1])) ca_e(-41.2, -31) difference() {
    offset(r=-6, $fn=24) offset(delta=6) union() { hull() { translate(a) circle(14, $fn=32); translate([103.5,28]) square([9,46]); } hull() { translate(a) circle(13, $fn=32); translate(b) circle(13, $fn=32); } hull() { translate(b) circle(10, $fn=32); translate([106,50]) circle(8, $fn=32); } }
    for (p=[a,b]) translate(p) circle(4.2, $fn=24);
    translate(HL_AL) circle(74, $fn=96); }
function hl_u(p) = HL_AL + HL_S*p;
module hl_ctx_console_semelle() ca_e(-150, -31) translate([97.05,18]) square([8,56]);
module hl_ctx_console_vis() ca_p(concat([for (p=HL_PT) ca_vis(hl_u(p), -30.98, 4.1, 26, 13, 8)], [for (w=[-95,-130]) rfm_vis([105.1,46,w], [-1,0,0], 4, 22, 13, 8)]));

// ============================================================ 9. CHEMIN DE L'ÉNERGIE : flèches, seulement sur la vue éclatée
function hl_fleche(P, r=9, R=60) = let(n=len(P), d=rf_unit(P[n-1]-P[n-2]), e=P[n-1]-40*d) rfm_j([
    rfm_tube(n>2 ? rf_chemin(concat([for (i=[0:n-2]) P[i]], [e]), R, 7) : [P[0],e], r, 0, 14, 0.5), rfm_t(rfm_rev([[0,-0.5],[23,-0.5],[23.6,1],[1,40],[0,40]], 28), rfm_o(e, d))]);
module hl_flux_recup() rfm(rfm_j([hl_fleche([[-390,60,30],[-390,20,190],[-390,-50,330]]), hl_fleche([[-60,-300,400],[-60,-420,390],[-60,-490,190]])]));
module hl_flux_relance() rfm(rfm_j([hl_fleche([[30,-490,190],[30,-420,430],[30,-290,440]]), hl_fleche([[-390,-130,320],[-390,-65,170],[-390,-25,10]])]));
module hl_flux_12v() rfm(rfm_j([hl_fleche([[-272,-640,-125],[-272,-900,-125]]), hl_fleche([[60,-940,40],[190,-900,110],[245,-730,150]]), hl_fleche([[180,-520,180],[180,-340,180],[120,-215,105]])]));
