// Thème COURROIE D'ACCESSOIRES — courroie à six nervures, alternateur et compresseur de climatisation.
// Repère moteur : axe du vilebrequin = X (distribution vers -X), cylindres vers +Z, accessoires côté -Y (avant du véhicule).
// Origine : centre du vilebrequin, au milieu du palier n°3.
// Tout est dessiné dans le repère de la FAÇADE, vue de face depuis -X : u vers la droite (-Y), v vers le haut (+Z),
// w vers l'observateur (-X) ; w = 0 est le plan médian des six gorges (X = CA_XC). Passage en repère moteur : matrice CA_M.
// Sens de marche horaire vu de face : vilebrequin -> tendeur (brin mou, dos) -> alternateur -> enrouleur (dos) -> compresseur -> vilebrequin.
// Compresseur et embrayage : modules cl_* de climatisation.scad, simplement déplacés ; le plan et le pas des gorges en découlent.
// Maillages rfm_* de refroidissement.scad, réunis sans calcul booléen : un seul polyèdre par appel.
// Alternateur : listes de maillages CAF_* en repère propre (axe w, poulie devant, w = 0 au milieu des gorges), réutilisables ; ca_al_* les placent en CA_AL.
include <kit_distribution.scad>
include <climatisation.scad>

// ============================================================ IMPLANTATION
CA_XC   = -265.98;              // plan de courroie, imposé par la poulie du compresseur
CA_M    = [[0,0,-1,CA_XC],[-1,0,0,0],[0,1,0,0],[0,0,0,1]];
CA_PAS  = 3.56;                 // pas du profil PK
CA_DOS  = 2.2;  CA_NH = 2.2;    // dos et nervures de la courroie : 4,4 mm en tout
CA_GP   = 2.7;                  // profondeur des gorges
CA_JEU  = 0.12;                 // courroie au-dessus de la crête des gorges
CA_RCK  = 72;                   // damper Ø 144
CA_RAL  = 27.5;                 // poulie d'alternateur Ø 55
CA_RAC  = 56.4;                 // poulie de compresseur Ø 113
CA_RG   = 35;                   // galets Ø 70
CA_AC   = [166, -80];           // compresseur (u imposé par ses pattes)
CA_ID   = [216, 56];            // galet enrouleur
CA_AL   = [192, 186];           // alternateur
CA_TN   = [104, 136];           // galet tendeur
CA_PIV  = [92, 72];             // pivot du bras
CA_LEV  = [84, 24];             // œil de l'amortisseur sur le bras
CA_AMF  = [176, 12];            // œil de l'amortisseur sur le support
CA_WA   = -11;                  // plan de l'amortisseur
function ca_pol(c, r, a) = c + r*[cos(a), sin(a)];
CA_L1   = ca_pol(CA_AL, 78, 250);  CA_L2 = ca_pol(CA_AL, 78, 155);      // pattes de l'alternateur
CA_BELT = [[0, 0, CA_RCK+CA_JEU, 1], [CA_AC[0], CA_AC[1], CA_RAC+CA_JEU, 1], [CA_ID[0], CA_ID[1], CA_RG+CA_DOS+CA_JEU, -1],
           [CA_AL[0], CA_AL[1], CA_RAL+CA_JEU, 1], [CA_TN[0], CA_TN[1], CA_RG+CA_DOS+CA_JEU, -1]];

// ============================================================ OUTILS
module ca_p(L, c=[0,0]) rfm(rfm_t(rfm_j(L), CA_M*cl_tr([c[0],c[1],0])));           // liste de maillages -> pièce placée
module ca_e(w0, w1, c=[0,0]) multmatrix(CA_M) translate([c[0],c[1],w0]) linear_extrude(height=w1-w0, convexity=8) children();
function ca_d(L, p) = [for (m=L) rfm_t(m, cl_tr([p[0],p[1],len(p)>2?p[2]:0]))];    // déplacement
function ca_r(L, a) = [for (m=L) rfm_t(m, cl_rz(a))];                              // rotation autour de w
// contour convexe tendu autour de deux cercles
function ca_cap(p, r, q, s, st=12) = crr_path([[p[0],p[1],r,1],[q[0],q[1],s,1]], st);
// patte de fonderie : trou ri au point p, tendue vers q, arêtes adoucies
function ca_patte(p, r, q, s, ri, w0, w1, b=1) = rfm_t(rfm_anneau(ca_cap([0,0], r, q-p, s), ri, w0, w1, b), cl_tr([p[0],p[1],0]));
// bras entre deux trous : deux pattes qui se rejoignent au milieu
function ca_bras(p, r, hp, q, s, hq, w0, w1, b=1.2, e=0) = let(m=(p+q)/2, t=(e>0 ? e : (r+s)/2.4)) [ca_patte(p, r, m, t, hp, w0, w1, b), ca_patte(q, s, m, t, hq, w0, w1, b)];
// nervure droite de fonderie entre deux points
function ca_nerv(p, q, e, w0, w1) = let(L=ca_cap([0,0], e, q-p, e, 30)) rfm_t(rfm_loft([for (l=[[w0,0],[w1-0.8,0],[w1,0.5]]) [for (x=ca_cap([0,0], e-l[1], q-p, e-l[1], 30)) [x[0],x[1],l[0]]]]), cl_tr([p[0],p[1],0]));
// profil des gorges PK, de l'arrière vers l'avant (sept crêtes, six fonds)
function ca_gorges(R) = [for (i=[0:6]) let(w=(i-3)*CA_PAS) each concat(i>0 ? [[R-CA_GP, w-CA_PAS/2+0.35]] : [], [[R, w-0.25], [R, w+0.25]], i<6 ? [[R-CA_GP, w+CA_PAS/2-0.35]] : [])];
// révolution dont l'alésage est cannelé : N cannelures de hauteur h sur les points [r, w, 1]
function ca_canne(prof, N, h, n=4) = rfm_loft([for (i=[0:N*n-1]) let(a=360*i/(N*n), d=(i%n<n/2) ? h : 0) [for (p=rfm_inv(rfm_ccw(prof))) let(r=p[0]+(p[2]==1 ? d : 0)) [r*cos(a), r*sin(a), p[1]]]], true);
function ca_vis(p, w, r, l, s, h) = rfm_vis([p[0],p[1],w], [0,0,-1], r, l, s, h);

// ============================================================ 1. COURROIE : section exacte balayée sur le tracé
CA_SEC = concat([[CA_DOS-0.3,-10.75],[CA_DOS,-10.45],[CA_DOS,10.45],[CA_DOS-0.3,10.75],[0.2,10.75]],
    [for (k=[5:-1:0]) let(w=(k-2.5)*CA_PAS) each [[0, w+1.45], [-CA_NH, w+0.42], [-CA_NH, w-0.42], [0, w-1.45]]], [[0.2,-10.75]]);
CA_SG = kt_segs(CA_BELT);
CA_ST = [for (i=[0:len(CA_SG)-1]) let(g=CA_SG[i]) if (g[1] != 0) let(n=ceil(g[0]/abs(g[1])*180/PI/3)) each [for (k=[0:n]) [g, g[0]*k/n]]];
echo(longueur=[for (i=0, s=0; i<=len(CA_SG); s=s+(i<len(CA_SG)?CA_SG[i][0]:0), i=i+1) if (i==len(CA_SG)) s], enroulements=crr_wraps(CA_BELT));
module ca_courroie() ca_p([rfm_flip(rfm_loft([for (s=CA_ST) [for (q=CA_SEC) let(p=kt_q(s[0], s[1], q[0])) [p[0], p[1], q[1]]]], true))]);

// ============================================================ 2 et 4. GALETS : piste, roulement à billes à deux joints, cache
CA_RLT = [cl_bague(16.6, 20, -7, 7, 60, 0.5), cl_bague(4.3, 11, -7, 7, 48, 0.5)];                 // bagues
CA_JNT = [for (z=[[-6.4,-5.6],[5.6,6.4]]) cl_bague(10.8, 16.8, z[0], z[1], 48, 0.15)];
CA_CAC = rfm_rev([[0,9.6],[16,9.6],[17.4,8.6],[18.2,8.6],[18.2,10],[17.4,12.4],[15,15.6],[11,17.2],[0,17.4]], 60);
CA_CAG = [rfm_rev([[16.2,7.2],[17.6,7.2],[17.6,10.2],[16.2,10.2]], 60)];                           // jupe clipsée du cache
module ca_tendeur_piste() ca_p([rfm_rev([[CA_RG-0.5,-13.5],[CA_RG,-13],[CA_RG,13],[CA_RG-0.5,13.5],[CA_RG-2.6,13.5],[CA_RG-3,12.6],[CA_RG-3,3],[CA_RG-4.4,1.6],[24.4,1.6],[23,3],[23,7.4],[22.4,8],[20,8],[20,-8],[22.4,-8],[23,-7.4],[23,-3],[24.4,-1.6],[CA_RG-4.4,-1.6],[CA_RG-3,-3],[CA_RG-3,-12.6],[CA_RG-2.6,-13.5]], 120)], CA_TN);
module ca_tendeur_roulement() ca_p(CA_RLT, CA_TN);
module ca_tendeur_joints() ca_p(CA_JNT, CA_TN);
module ca_tendeur_cache() ca_p(concat([CA_CAC], CA_CAG), CA_TN);
module ca_enrouleur_piste() ca_p(concat([rfm_rev([[CA_RG-0.6,-13.5],[CA_RG,-12.9],[CA_RG,12.9],[CA_RG-0.6,13.5],[CA_RG-2.4,13.5],[CA_RG-3,12.9],[CA_RG-3.6,1.4],[24,1.4],[23.6,9],[23,9.6],[20,9.6],[20,-9.6],[23,-9.6],[23.6,-9],[24,-1.4],[CA_RG-3.6,-1.4],[CA_RG-3,-12.9],[CA_RG-2.4,-13.5]], 120)],
    [for (k=[0:11]) cl_nerv([[23,-8.6],[33,-11.4],[33,11.4],[23,8.6]], 0.8, 30*k)]), CA_ID);
module ca_enrouleur_roulement() ca_p(CA_RLT, CA_ID);
module ca_enrouleur_joints() ca_p(CA_JNT, CA_ID);
module ca_enrouleur_cache() ca_p(concat([CA_CAC], CA_CAG), CA_ID);
module ca_enrouleur_vis() ca_p([ca_vis([0,0], 7.02, 3.95, 36, 13, 8, 8)], CA_ID);

// ---------- tendeur : socle, ressort de torsion, bras coulé
module ca_tendeur_socle() ca_p([
    rfm_rev([[4.2,-48],[27,-48],[28.5,-46.8],[28.5,-39],[27.8,-38.4],[26.4,-38.4],[25.8,-39],[25.8,-44.6],[9,-45.2],[9,-17.6],[8.6,-17],[4.2,-17]], 84),
    cl_bague(8.9, 12.4, -45.3, -33.4, 48, 0.4),
    rfm_t(rfm_box(9, 6, -47.6, -40, 1.6, 0.4, 0.6), cl_tr([-29.6,0,0])),                                  // ergot d'arrêt en rotation
    rfm_t(rfm_box(6, 3, -47.6, -31.4, 0.8, 0.4, 0.6), cl_rz(62)*cl_tr([29.6,0,0]))], CA_PIV);                   // repère fixe
module ca_tendeur_ressort() ca_p([rfm_t(rfm_helice(19.4, 19.4, 2.1, 3.1, 13.4, 34, 10), cl_tr([0,0,-44.6]))], CA_PIV);
module ca_tendeur_bras() ca_p(concat(ca_d([
    rfm_rev([[9.3,-31],[24.6,-31],[24.6,-36],[25.2,-36.8],[27.6,-36.8],[28.4,-36],[28.4,-29.6],[26.6,-24],[19,-20.4],[17,-18.4],[9.3,-18.4]], 84),     // cloche du ressort
    rfm_t(rfm_box(5, 2.4, -36.6, -30, 0.6, 0.4, 0.5), cl_rz(46)*cl_tr([29.4,0,0])), rfm_t(rfm_box(5, 2.4, -36.6, -30, 0.6, 0.4, 0.5), cl_rz(78)*cl_tr([29.4,0,0]))], CA_PIV), let(   // plage de tension
    d=rf_unit(CA_TN-CA_PIV), l=rf_unit(CA_LEV-CA_PIV), n=[-d[1],d[0]]) [
    ca_patte(CA_TN, 14, CA_PIV+26*d, 15, 4.3, -29, -20, 1.6),
    rfm_t(rfm_rev([[4.3,-22],[14,-22],[12.6,-14.6],[11.4,-7.6],[11,-7.05],[4.3,-7.05]], 48), cl_tr([CA_TN[0],CA_TN[1],0])),
    ca_nerv(CA_PIV+20*d+9*n, CA_TN-15*d+7*n, 1.7, -24, -16.4), ca_nerv(CA_PIV+20*d-9*n, CA_TN-15*d-7*n, 1.7, -24, -16.4),        // nervures du bras
    ca_patte(CA_LEV, 9.4, CA_PIV+24*l, 11, 3.2, -29, -18.4, 1.4),
    rfm_t(cl_bague(3.2, 7, -19, -17.05, 32, 0.3), cl_tr([CA_LEV[0],CA_LEV[1],0])),
    rfm_t(rfm_box(13, 13, -24, -12, 1.5, 0.3, 1), cl_tr([CA_PIV[0]-21,CA_PIV[1]+4,0])*cl_rz(15))]));               // carré de manœuvre
module ca_tendeur_vis() ca_p([ca_vis([0,0], 7.02, 3.95, 33, 13, 8, 8)], CA_TN);
module ca_tendeur_vis_pivot() ca_p([cl_bague(4.1, 13, -16.98, -14.6, 40, 0.4), ca_vis([0,0], -14.58, 3.95, 47, 13, 8, 8)], CA_PIV);

// ============================================================ 3. AMORTISSEUR (petit amortisseur télescopique à deux œils)
CA_AD = rf_unit(CA_AMF-CA_LEV);  CA_ALG = norm(CA_AMF-CA_LEV);
CA_AMM = CA_M*rfm_o([CA_LEV[0],CA_LEV[1],CA_WA], [CA_AD[0],CA_AD[1],0], [0,0,1]);
function ca_oeil(p) = rfm_t(cl_bague(6.4, 9, CA_WA-4.6, CA_WA+4.6, 40, 0.5), cl_tr([p[0],p[1],0]));
module ca_amortisseur_corps() rfm(rfm_j([rfm_t(ca_oeil(CA_AMF), CA_M),
    rfm_t(rfm_rev([[0,38],[4.4,38],[4.6,36.8],[9.2,36.6],[10,37.4],[10,39.4],[9.4,40.4],[9.4,42],[10.4,43],[10.4,CA_ALG-15],[9.6,CA_ALG-13.6],[5,CA_ALG-12.6],[4.4,CA_ALG-8.4],[0,CA_ALG-8.4]], 48), CA_AMM)]));
module ca_amortisseur_tige() rfm(rfm_t(rfm_rev([[0,12],[3.6,12],[3.6,37.9],[0,37.9]], 28), CA_AMM));
module ca_amortisseur_oeil() rfm(rfm_j([rfm_t(ca_oeil(CA_LEV), CA_M), rfm_t(rfm_rev([[0,8.4],[4.6,8.4],[5,9.6],[7.4,10.4],[7.4,13],[6.6,13.8],[0,13.8]], 32), CA_AMM)]));
module ca_amortisseur_soufflet() rfm(rfm_t(rfm_rev(concat([[3.9,13.9]], [for (i=[0:12]) [(i%2==0) ? 6.6 : 8.8, 14+i*1.8]], [[6,36.2],[3.9,36.2]]), 36), CA_AMM));
module ca_amortisseur_bagues() ca_p([for (p=[CA_LEV, CA_AMF]) rfm_t(rfm_rev([[4.7,CA_WA-5.2],[6,CA_WA-5.2],[6.35,CA_WA-4],[6.35,CA_WA+4],[6,CA_WA+5.2],[4.7,CA_WA+5.2]], 36), cl_tr([p[0],p[1],0]))]);
module ca_amortisseur_vis() ca_p([for (q=[[CA_LEV,22],[CA_AMF,28]]) let(p=q[0]) each [rfm_t(cl_bague(3.05, 4.65, CA_WA-6, CA_WA+6, 28, 0.2), cl_tr([p[0],p[1],0])), ca_vis(p, CA_WA+6.02, 2.95, q[1], 10, 6.5)]]);

// ============================================================ 5 et 6. DAMPER : couronne, anneau de caoutchouc, moyeu ; vis centrale
module ca_damper_couronne() ca_p([rfm_rev(concat([[60,-16.4],[70.6,-16.4],[CA_RCK+0.6,-15.4],[CA_RCK+0.6,-12.6]], ca_gorges(CA_RCK), [[CA_RCK+0.6,12.6],[CA_RCK+0.6,15.4],[70.6,16.4],[61,16.4],[60,15.4]]), 144)]);
module ca_damper_caoutchouc() ca_p([rfm_rev([[56.02,-14.4],[56.8,-15],[59.2,-15],[59.98,-14.4],[59.98,14.2],[59.2,13],[56.8,13],[56.02,14.2]], 120)]);
module ca_damper_moyeu() ca_p(concat([rfm_rev([[56,-15.6],[56,15.6],[55.2,16.2],[53,16.2],[52.2,15.4],[51,-4.6],[46,-9.4],[46,-13.4],[52,-13.6],[54.4,-15.6]], 120),
    rfm_rev([[19.1,-26],[27,-26],[28,-25],[28,-14],[33,-13],[33,-9],[28,-7.6],[27,6],[26,7],[19.1,7]], 84)],
    [for (k=[0:4]) rfm_t(rfm_loft([for (l=[[-13.4,0.6],[-12.6,0],[-9.8,0],[-9,0.6]]) [for (p=rfm_ccw(concat([for (j=[-4:4]) 30*[cos(j*5.4),sin(j*5.4)]], [for (j=[4:-1:-4]) 48.5*[cos(j*4.4),sin(j*4.4)]]))) [p[0], p[1]*(1-l[1]/20), l[0]]]]), cl_rz(72*k+90))]));     // cinq bras
module ca_boulon_poulie() ca_p([rfm_rev([[7.1,7.02],[23.6,7.02],[24.4,7.8],[24.4,10.4],[23.6,11.2],[7.1,11.2]], 72), ca_vis([0,0], 11.22, 6.9, 58, 24, 14)]);
module ca_nez_vilebrequin() ca_p([rfm_rev([[7,5],[8,6],[18,6],[19,5],[19,-26],[19.2,-27],[26,-27],[26,-58],[0,-58],[0,-48],[7,-48]], 72)]);
module ca_clavette() ca_p([rfm_t(rfm_box(5, 4, -22, 0, 1.2, 0.3, 0.3), cl_tr([0,17.05,0]))]);

// ============================================================ 7. POULIE ROUE LIBRE D'ALTERNATEUR
module ca_roue_libre_jante() ca_p([rfm_rev(concat([[19.4,-15],[26.6,-15],[CA_RAL+0.6,-14.2],[CA_RAL+0.6,-12.6]], ca_gorges(CA_RAL), [[CA_RAL+0.6,12.6],[CA_RAL+0.6,15.6],[26.8,16.6],[24,17],[22.4,17],[22.4,12.6],[21.4,11.6],[19.4,11.6]]), 108)], CA_AL);
module ca_roue_libre_galets() ca_p(concat([for (k=[0:15]) rfm_t(rfm_rev([[0,-7],[1.9,-7],[2.25,-6.4],[2.25,4.4],[1.9,5],[0,5]], 14), cl_tr([17.05*cos(22.5*k), 17.05*sin(22.5*k), 0]))],
    [for (w=[-12.4,8.6], k=[0:17]) rfm_t(rfm_rev([for (j=[-4:4]) 2.36*[cos(22.5*j), sin(22.5*j)]], 12), cl_tr([17.05*cos(20*k), 17.05*sin(20*k), w]))]), CA_AL);
module ca_roue_libre_cage() ca_p(concat([for (w=[[-10,-7.2],[5.2,6.4]]) cl_bague(15.1, 18.9, w[0], w[1], 60, 0.3)],
    [for (k=[0:15]) rfm_t(rfm_box(2.2, 1.5, -7.6, 5.6, 0.4, 0.1, 0.1, 2, 1), cl_rz(22.5*k+11.25)*cl_tr([17.05,0,0]))]), CA_AL);
module ca_roue_libre_moyeu() ca_p([ca_canne([[8.7,-15,0],[8.7,2,0],[9.3,2.2,1],[9.3,12.8,1],[9.9,13.6,1],[14.2,13.6,0],[14.7,13,0],[14.7,-14.4,0],[14.2,-15,0]], 33, 0.8)], CA_AL);
module ca_alternateur_cache() ca_p([rfm_rev([[0,18.4],[19,18.4],[21,17.2],[21,13.2],[22.2,13],[22.35,14],[22.35,16.9],[24.4,17.1],[24.6,17.8],[23.6,19.4],[20.4,20.6],[0,20.8]], 72)], CA_AL);

// ============================================================ 8 et 10. COMPRESSEUR ET EMBRAYAGE : modules cl_* amenés dans ce repère
module ca_bobine_fil() ca_p([cl_bague(35.2, 42.2, -10.4, -9.3, 72, 0.3)], CA_AC);          // face du bobinage, au fond de sa cuve
module ca_clim() translate([0, 166-CA_AC[0], CA_AC[1]+138]) rotate(-90) translate([-300,75,-352]) children();

// ============================================================ 9. ALTERNATEUR (repère propre : axe w, poulie devant)
CA_TI = [45,135,225,315];                      // tirants
// palier avant : moyeu de roulement, 24 barreaux recourbés, couronne et oreilles de tirants
CAF_AV = concat([rfm_rev([[17.6,-29],[17.6,-19.4],[18.4,-18.4],[21.6,-18.4],[23.4,-20],[25,-27],[25,-33],[17.6,-33]], 60),       // moyeu de roulement
    cl_bague(38, 41.4, -31.6, -26.6, 84, 0.8),
    rfm_rev([[58,-61.9],[62.6,-61.9],[63,-61.4],[63,-54.6],[62,-53.6],[58,-53.6]], 108)],
    [for (k=[0:23]) cl_nerv([[23,-25],[40,-27],[52,-31],[58,-36.4],[61.6,-44],[62.4,-55],[58.4,-55],[57.6,-45.6],[54.6,-39.6],[50,-35.4],[39,-31.4],[23,-30]], k%2==0 ? 1.8 : 1.3, 15*k)],
    [for (a=CA_TI) rfm_t(rfm_anneau(ca_cap([0,0],6.2,[-9,0],9), 2.7, -61.9, -48, 0.8), cl_rz(a)*cl_tr([67.6,0,0]))]);
CAF_STA = [rfm_rev(concat([[45,-90],[45,-62]], [for (i=[0:13]) each [[62.6,-62-2*i],[62.6,-63.3-2*i],[61.9,-63.4-2*i],[61.9,-63.9-2*i]]]), 96)];   // tôles empilées
CAF_BOB = [for (s=[-1,1], k=[0:35]) let(w=s>0?-62.4:-89.6, h=s*12, a=10*k, P=function(r,b,z) [r*cos(a+b),r*sin(a+b),z])
    rfm_tube([P(48,0,w), P(48.5,1,w+0.45*h), P(50.6,6,w+h), P(54,12,w+0.8*h), P(54.6,14,w+0.3*h), P(54.6,14.5,w)], 1.55, 0, 7, 0.1)];                     // têtes de bobines
CAF_ROT = concat([rfm_rev([[0,-90],[40,-90],[43.6,-88],[43.6,-64],[40,-62],[0,-62]], 72)], 
    [for (s=[[-62.1,-60],[-92,-89.9]]) rfm_rev([[8,s[0]],[42,s[0]],[42,s[1]],[8,s[1]]], 60)],
    [for (k=[0:12]) let(a=360/13*k) rfm_ruban([for (t=[0:4]) let(r=24+4.4*t, b=a+3.2*t) [r*cos(b), r*sin(b), -54.4]], [0,0,1], 13, 1.1)]);                  // ventilateur interne
CAF_AR = concat([rfm_rev([[58,-90.1],[62.6,-90.1],[63,-90.6],[63,-98],[62,-99],[58,-99]], 108), cl_bague(20, 56, -121, -118, 84, 0.6)],
    [for (k=[0:23]) cl_nerv([[58.4,-97],[62.4,-97],[61.8,-110],[58,-118],[52,-121],[24,-121],[24,-116],[50,-116],[54.6,-113],[57.6,-107.6]], k%2==0 ? 1.8 : 1.3, 15*k)],
    [for (a=CA_TI) rfm_t(rfm_anneau(ca_cap([0,0],6.2,[-9,0],9), 2.3, -102, -90.1, 0.8), cl_rz(a)*cl_tr([67.6,0,0]))]);
CAF_CAP = concat([rfm_rev([[0,-141],[38,-141],[46,-139.6],[51,-136],[53,-130],[53,-121.1],[51,-121.1],[50.6,-130],[48,-135],[0,-137]], 84)],
    [for (k=[0:17]) cl_nerv([[51,-122],[54.6,-122],[54.6,-130],[52,-137],[46,-141.4],[34,-142.4],[34,-140],[48,-138]], 0.9, 20*k)],
    [rfm_t(rfm_box(26, 18, 40, 57, 3, 0.6, 1), rfm_o([0,0,-131],[cos(100),sin(100),0],[0,0,1])),
     rfm_t(cl_prise(22, 13, 16), rfm_o([56.6*cos(100),56.6*sin(100),-131],[cos(100),sin(100),0],[sin(100),-cos(100),0]))]);
CAF_BOR = [rfm_t(rfm_j([rfm_rev([[0,0],[7.5,0],[7.5,1.6],[0,1.6]],28), rfm_rev([[0,1.5],[7.2,1.5],[7.2,7.6],[6.6,8.2],[0,8.2]],6), rfm_rev([[0,8],[3.9,8],[3.9,20],[3.2,21],[0,21]],20)]), rfm_o([30,24,-141],[0,0,-1]))];
CAF_ARB = [rfm_rev([[0,-62],[9.5,-62],[9.5,-19],[8.6,-18],[8.6,-15.2],[8.5,1.2],[7.6,2],[7.6,12],[7,12.8],[0,12.8]], 40), cl_bague(9.4, 13.4, -27, -15.1, 44, 0.4)];
CAF_RLT = [cl_bague(15.6, 17.55, -28.6, -19.6, 48, 0.3), cl_bague(9.4, 15.8, -27.6, -20.6, 48, 0.2)];
CAF_TIR = [for (a=CA_TI) rfm_vis([67.6*cos(a),67.6*sin(a),-47.98], [0,0,-1], 2.25, 52, 8, 5)];
function caf_patte(p) = [for (l=[[-47.9,-35,4.6]]) ca_patte(p, 11, 0.62*p, 14, l[2], l[0], l[1], 1.2)];
module ca_al_palier_avant() ca_p(concat(CAF_AV, caf_patte(CA_L1-CA_AL), caf_patte(CA_L2-CA_AL)), CA_AL);
module ca_al_stator() ca_p(CAF_STA, CA_AL);
module ca_al_bobinage() ca_p(CAF_BOB, CA_AL);
module ca_al_rotor() ca_p(CAF_ROT, CA_AL);
module ca_al_palier_arriere() ca_p(CAF_AR, CA_AL);
module ca_al_capot() ca_p(CAF_CAP, CA_AL);
module ca_al_borne() ca_p(CAF_BOR, CA_AL);
module ca_al_arbre() ca_p(CAF_ARB, CA_AL);
module ca_al_roulement() ca_p(CAF_RLT, CA_AL);
module ca_al_tirants() ca_p(CAF_TIR, CA_AL);

// ============================================================ 11. SUPPORT COULÉ, VISSERIE, MOTEUR EN CONTEXTE
CA_J1 = [113, 22];  CA_J2 = [113, -12];                               // naissance des bras sur la semelle
function ca_boss(p, r, ri, w0, w1) = rfm_t(rfm_rev([[ri,w0],[r+1.6,w0],[r,w1-0.8],[r-0.8,w1],[ri,w1]], 40), cl_tr([p[0],p[1],0]));
CA_SW = [-60, -50];
module ca_support_bras() ca_p(concat(
    ca_bras(CA_PIV, 20, 4.2, CA_J1, 13, 1, CA_SW[0], CA_SW[1]), ca_bras(CA_J1, 13, 1, CA_AMF, 12, 3.2, CA_SW[0], CA_SW[1]),
    ca_bras(CA_AMF, 12, 3.2, CA_ID, 15, 4.2, CA_SW[0], CA_SW[1]), ca_bras(CA_PIV, 20, 4.2, CA_L1, 12, 4.1, CA_SW[0], CA_SW[1]),
    ca_bras(CA_L1, 12, 4.1, CA_ID, 15, 4.2, CA_SW[0], CA_SW[1]), ca_bras(CA_PIV, 20, 4.2, CA_L2, 11, 4.1, CA_SW[0], CA_SW[1]),
    [ca_boss(CA_PIV, 17, 4.2, -66, -48.02), ca_boss(CA_AMF, 8, 3.2, -62, -17.05), ca_boss(CA_ID, 11.6, 4.2, -62, -7.05),
     ca_boss(CA_L1, 11, 4.1, -70, -48), ca_boss(CA_L2, 11, 4.1, -70, -48)],
    [for (a=[20:72:360]) rfm_t(cl_nerv([[9,-52],[17,-52],[11.6,-22],[9,-22]], 1.5, a), cl_tr([CA_ID[0],CA_ID[1],0]))],               // goussets de l'enrouleur
    let(N=function(p,q,a,b) let(d=rf_unit(q-p)) ca_nerv(p+a*d, q-b*d, 1.8, -56, -45)) [N(CA_PIV,CA_J1,31,4), N(CA_J1,CA_AMF,2,10), N(CA_AMF,CA_ID,10,13), N(CA_PIV,CA_L1,31,13), N(CA_L1,CA_ID,13,13), N(CA_PIV,CA_L2,31,13)]));
CA_UF = CA_M*[[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]];                // x = v, y = w, z = u
CA_FV = [[40,-82],[40,-142]];                                           // vis de semelle : (v, w)
module ca_support_semelle() multmatrix(CA_UF) translate([0,0,104.05]) linear_extrude(height=6.05, convexity=8) difference() {
    offset(r=-7, $fn=40) offset(r=14, $fn=40) offset(delta=-7) union() {
        for (v=[-17,-143]) hull() for (w=[-76,-150]) translate([CA_AC[1]+80+v, w]) circle(15, $fn=40);
        for (w=[-76,-150]) hull() for (v=[-17,-143]) translate([v, w]) circle(11, $fn=40);
        hull() for (p=[[-17,-76],[-17,-150],[40,-82],[40,-142],[30,-56],[-14,-56]]) translate(p) circle(12, $fn=40);
    }
    for (v=[-17,-143], w=[-76,-150]) translate([v, w]) circle(4.15, $fn=28);
    for (p=CA_FV) translate(p) circle(5.2, $fn=28);
    offset(r=6, $fn=32) offset(delta=-6) polygon([[2,-92],[30,-104],[30,-122],[2,-134]]);
}
module ca_support_nervures() rfm(rfm_t(rfm_j(concat(
    [for (p=CA_FV) rfm_t(cl_bague(5.2, 11, 97.05, 104.1, 36, 0.4), cl_tr([p[0],p[1],0]))],
    [for (s=[[[-127,-76],[-104,-76]],[[-56,-76],[-33,-76]],[[-127,-150],[-104,-150]],[[-56,-150],[-33,-150]],[[-10,-92],[-10,-134]],[[-4,-80],[30,-84]],[[-4,-146],[30,-142]],[[-20,-58],[36,-58]]]) ca_nerv(s[0], s[1], 2, 109, s[0][0]<-50 ? 113 : 117)])), CA_UF));
module ca_support_vis() rfm(rfm_j([for (p=CA_FV) rfm_t(rfm_vis([p[0],p[1],110.12], [0,0,-1], 4.95, 32, 16, 9), CA_UF)]));
module ca_alternateur_vis() ca_p([for (p=[CA_L1,CA_L2]) ca_vis(p, -34.98, 3.95, 34, 13, 8)]);
module ca_ctx_bloc() rfm(rfm_j([let(P=[[104,0],[104,12],[97,16],[97,76],[93,84],[74,92],[70,98],[70,210]], Q=concat(P, [for (i=[7:-1:0]) [-P[i][0],P[i][1]]]))
    rfm_loft([for (l=[[-187,3],[-184,0],[-63,0],[-60,3]]) [for (p=Q) [l[0], p[0]-sign(p[0])*l[1], p[1]]]]),
    rfm_t(rfm_box(120, 196, -70, -0.1, 14, 8, 0.5, 6), rfm_o([-123,0,0],[0,0,1],[1,0,0]))]));
module ca_ctx_carter() rfm(rfm_t(rfm_j(concat([rfm_box(170, 262, -78.9, -62.4, 26, 0.5, 3, 8, 4, [0,72]), rfm_rev([[27,-63],[40,-63],[38,-60],[37,-58],[27,-58]], 60)],
    [for (p=[[-78,-50],[78,-50],[-78,190],[78,190],[-79,70],[60,196],[-60,196]]) rfm_vis([p[0],p[1],-62.3],[0,0,-1],2.9,12,10,6)])), CA_M));
module ca_ctx_joint() ca_p([rfm_rev([[26.05,-63.5],[36.8,-63.5],[36.8,-57.4],[36,-57],[28,-57],[26.05,-59]], 60)]);
