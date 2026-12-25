// Thème INJECTION ESSENCE INDIRECTE (MULTIPOINT) — 4 cylindres transversal, circuit SANS RETOUR.
// Circuit : module immergé (pompe, régulateur à pression constante) -> filtre en ligne -> rampe borgne -> 4 injecteurs.
// Air : débitmètre -> durite à soufflet -> boîtier papillon -> collecteur (capteur de pression) ; la purge du
// canister arrive au collecteur, juste après le papillon.
// Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut. Unités : mm.
// Origine : face d'admission de la culasse (x = 0), axe des conduits (z = 0), milieu du moteur (y = 0). Entraxe 85.
// Chaque raccord est défini une fois (point, direction) : l'embout, le raccord et le tube en sont tirés.
// Les morceaux sont des maillages réunis en un seul polyèdre : fabrication rapide, sans opération booléenne.
// Module et filtre sont ramenés près du moteur. Tout est en position montée ; l'éclaté est fait par le visualiseur.
// Modules réutilisables pour une autre injection essence : ali_papillon_*(), ali_maf_*(), ali_capteur_map*(), ali_purge_*(),
// ali_filtre_*(), ali_pompe_*(), ali_x4(liste de maillages placés sur l'axe des injecteurs).
include <common.scad>

// ============================================================ OUTILS : MAILLAGES [points, triangles]
function ali_u(v) = v / norm(v);
function ali_line(a, b, n=1) = [for (i=[0:n]) a + (b-a)*i/n];
// polyligne aux angles arrondis au rayon R (réduit si le segment est trop court), 2D ou 3D
function ali_coin(p0, p, p1, R, n) = let(a=ali_u(p0-p), b=ali_u(p1-p), c=a*b)
    c < -0.9995 ? [p] : let(f=acos(max(-1, min(1, c)))/2, d=min(R/tan(f), 0.49*norm(p0-p), 0.49*norm(p1-p)), r=d*tan(f),
        C=p+ali_u(a+b)*r/sin(f), e1=(p+a*d-C)/r, q=(p+b*d-C)/r, e2=ali_u(q-(q*e1)*e1), t=180-2*f)
        [for (i=[0:n]) C + r*(cos(t*i/n)*e1 + sin(t*i/n)*e2)];
function ali_fil(P, R, n=8) = R <= 0 ? P : [P[0], for (i=[1:len(P)-2]) each ali_coin(P[i-1], P[i], P[i+1], R, n), P[len(P)-1]];
// rayon de cintrage réellement obtenu à chaque angle (contrôle)
function ali_rcint(P, R) = min([for (i=[1:len(P)-2]) let(a=ali_u(P[i-1]-P[i]), b=ali_u(P[i+1]-P[i]), c=a*b)
    c < -0.9995 ? R : tan(acos(c)/2)*min(R/tan(acos(c)/2), 0.49*norm(P[i-1]-P[i]), 0.49*norm(P[i+1]-P[i]))]);
function ali_long(P) = len(P) < 2 ? 0 : [for (i=1, s=0; i<=len(P); s = i<len(P) ? s+norm(P[i]-P[i-1]) : s, i=i+1) s][len(P)-1];
function ali_centre(L) = let(n=len(L)) [for (k=[0:2]) [for (i=0, s=0; i<=n; s = i<n ? s+L[i][k] : s, i=i+1) s][n]/n];
// enveloppe d'une suite d'anneaux de même nombre de points ; ferme=true : le dernier rejoint le premier (corps creux)
function ali_loft(A, ferme=false) = let(n=len(A), m=len(A[0]), last=ferme ? n-1 : n-2)
    [concat([for (a=A) each a], ferme ? [] : [ali_centre(A[0]), ali_centre(A[n-1])]),
     concat([for (i=[0:last], j=[0:m-1]) let(k=(j+1)%m, u=i*m, v=((i+1)%n)*m) each [[u+j, v+k, u+k], [u+j, v+j, v+k]]],
            ferme ? [] : [for (j=[0:m-1]) let(k=(j+1)%m) each [[n*m, j, k], [n*m+1, (n-1)*m+k, (n-1)*m+j]]])];
// révolution autour de +Z local, profil [r, z] parcouru z croissant côté extérieur ; R = congés
function ali_rev(P, R=0.6, s=40, n0=undef) = let(n = is_undef(n0) ? (R <= 0.8 ? 2 : 3) : n0) ali_loft([for (q=ali_fil(P, R, n)) let(r=max(q[0], 0.02)) [for (j=[0:s-1]) [r*cos(360*j/s), r*sin(360*j/s), q[1]]]]);
function ali_revc(P, R=0.6, s=48, n=2) = let(m=len(P), Q=[for (i=[0:m-1]) each ali_coin(P[(i+m-1)%m], P[i], P[(i+1)%m], R, n)])
    ali_loft([for (q=Q) [for (j=[0:s-1]) [q[0]*cos(360*j/s), q[0]*sin(360*j/s), q[1]]]], true);
function ali_rcyl(r, h, R=0.6, s=28, z=0) = ali_rev([[0,z],[r,z],[r,z+h],[0,z+h]], R, s);
// six-pans chanfreiné (cote sur plats) et corps à section rectangulaire arrondie : liste de [z, demi-x, demi-y, rayon]
function ali_hexa(s, h, z=0) = let(r=s/sqrt(3)) ali_loft([for (q=[[z,r-0.9],[z+0.6,r],[z+h-0.8,r],[z+h,r-1.1]]) [for (j=[0:5]) [q[1]*cos(60*j), q[1]*sin(60*j), q[0]]]]);
function ali_rr(z, a, b, r, n=4) = [for (k=[0:3]) let(sx=[1,-1,-1,1][k], sy=[1,1,-1,-1][k]) for (i=[0:n]) let(t=90*k+90*i/n) [sx*(a-r)+r*cos(t), sy*(b-r)+r*sin(t), z]];
function ali_bloc_r(a, b, h, r=3, c=1.2, z=0) = let(cc=min(c, r*0.95), m = c <= 1 ? 2 : 3) ali_loft(concat(      // pavé 2a × 2b × h, toutes arêtes arrondies
    [for (i=[0:m]) let(t=90*i/m, d=cc*(1-sin(t))) ali_rr(z+cc*(1-cos(t)), a-d, b-d, r-d)],
    [for (i=[0:m]) let(t=90*i/m, d=cc*(1-cos(t))) ali_rr(z+h-cc*(1-sin(t)), a-d, b-d, r-d)]));
// placement : +Z local -> d, +X local -> le plus près de h
function ali_pose(M, p, d=[0,0,1], h=[1,0,0]) = let(w=ali_u(d), a=abs(w*ali_u(h)) > 0.99 ? [0,1,0] : h, e=ali_u(a-(a*w)*w), f=cross(w, e))
    [[for (q=M[0]) p + q[0]*e + q[1]*f + q[2]*w], M[1]];
// tube balayé le long de P, rayon R (scalaire ou liste), alésage visible b aux deux bouts
function ali_tan(P) = [for (i=[0:len(P)-1]) ali_u(P[min(i+1, len(P)-1)] - P[max(i-1, 0)])];
function ali_pt(T, i, acc) = i >= len(T) ? acc : ali_pt(T, i+1, concat(acc, [ali_u(acc[i-1] - (acc[i-1]*T[i])*T[i])]));
function ali_tube(P, R, b=1.2, s=20, prof=5) = let(n=len(P), T=ali_tan(P), u=abs(T[0][2]) > 0.9 ? [1,0,0] : [0,0,1],
    N=ali_pt(T, 1, [ali_u(u-(u*T[0])*T[0])]), an=function(i, r, dz=0) let(B=cross(T[i], N[i])) [for (j=[0:s-1]) P[i] + dz*T[i] + r*cos(360*j/s)*N[i] + r*sin(360*j/s)*B])
    ali_loft(concat([an(0, b, prof), an(0, b)], [for (i=[0:n-1]) an(i, is_list(R) ? R[i] : R)], [an(n-1, b), an(n-1, b, -prof)]));
// plusieurs maillages en un seul polyèdre
module ali_poly(M) let(offs = [for (i=0, a=0; i<len(M); a=a+len(M[i][0]), i=i+1) a])
    polyhedron(points=[for (m=M) each m[0]], faces=[for (k=[0:len(M)-1]) for (f=M[k][1]) [for (v=f) v+offs[k]]], convexity=10);

// ---------- petites pièces communes
// filet suggéré : profil en dents de scie de z0 à z1
function ali_filet(r, z0, z1, pas=1.75, s=16) = let(n=floor((z1-z0)/pas)) ali_rev(concat([[0,z0]], [for (i=[0:n-1]) each [[r-0.65, z0+i*pas], [r, z0+(i+0.5)*pas]]], [[r-0.65,z1],[0,z1]]), 0, s);
// vis à embase : appui en z = 0, tête vers +Z ; d = diamètre, L = longueur sous tête, s = cote sur plats
function ali_vis(d, L, s) = [ali_filet(d/2, -L, -L*0.35), ali_rcyl(d/2-0.2, L*0.35+0.5, 0.2, 16, -L*0.35), ali_rcyl(s*0.68, 1.8, 0.5, 24), ali_hexa(s, d*0.75, 1.5)];
// vis cylindrique à empreinte creuse
function ali_chc(d, L) = [ali_rev([[0,-L],[d/2-0.3,-L],[d/2-0.3,0],[d*0.8,0],[d*0.8,d*0.95],[d*0.45,d*0.95],[d*0.45,d*0.4],[0,d*0.4]], 0.3, 18, 1)];
function ali_poses(L, p, d=[0,0,1], h=[1,0,0]) = [for (m=L) ali_pose(m, p, d, h)];
// connecteur électrique : embase en p, ouverture vers d, verrou du côté h
function ali_conn(p, d, h, a=6.2, b=9, L=22) = ali_poses([
    ali_loft(concat([for (q=[[0,-1.2],[0.5,-0.4],[1.3,0],[L-0.8,0],[L-0.2,-0.3],[L,-0.7],[L-0.2,-1.5],[L-11,-1.6]]) ali_rr(q[0], a+q[1], b+q[1], 2.6+q[1])])),
    ali_bloc_r(a+1.1, b+1.1, 2.6, 3, 0.7, L*0.38),
    ali_bloc_r(1.6, 3.2, L*0.62, 1.2, 0.6, L*0.36),
    ali_bloc_r(a*0.35, 0.5, 8, 0.4, 0.2, L-12.5), ali_bloc_r(0.5, b*0.55, 6, 0.4, 0.2, L-12.5)], p, d, h);
// embout cannelé pour raccord encliqueté : de 0 à L
function ali_embout(p, d, L=22, r=4) = ali_pose(ali_rev([[0,-3],[r+1.8,-3],[r+1.8,1.5],[r,2.5],[r,L-9],[r+1.3,L-8],[r+1.3,L-6.5],[r,L-5],[r-0.4,L],[1.8,L],[1.8,L-6],[0,L-6]], 0.4, 20, 1), p, d);
// raccord encliqueté : p = bout d'embout, d = sens de sortie du tube ; verrou à deux touches
function ali_raccord(p, d, h=[0,0,1]) = ali_poses([
    ali_rev([[0,-3],[5.4,-3],[5.4,-15],[6.9,-15],[7.6,-14],[7.6,-9],[6.8,-8],[6.8,2],[6,3.5],[6,9],[5,10],[0,10]], 0.4, 20, 1),
    ali_bloc_r(8.9, 3.2, 8, 1.2, 0.7, -10)], p, d, h);
// écrou de conduite haute pression : z = 0 au cône, corps vers d (sens de sortie du tube)
function ali_hexp(r, z, s=24) = [for (j=[0:s-1]) let(a=360*j/s, m=a-60*floor(a/60)-30, q=r*cos(30)/cos(m)) [q*cos(a), q*sin(a), z]];
function ali_cer(r, z, s=24) = [for (j=[0:s-1]) [r*cos(360*j/s), r*sin(360*j/s), z]];
function ali_ecrou_hp(p, d) = ali_poses([ali_loft([ali_cer(3.2,-2), ali_cer(7.05,-5), ali_cer(7.05,-14), ali_cer(7.6,-14.6), ali_hexp(8.7,-14.6), ali_hexp(9.81,-13.8), ali_hexp(9.81,1.2), ali_hexp(8.7,2)]), ali_rev([[0,1],[8.2,1],[8.2,3.2],[6,4],[5.6,8],[0,8]], 0.6, 24, 2)], p, d);

// ---------- compléments
function ali_rev_l(L) = [for (i=[len(L)-1:-1:0]) L[i]];
function ali_anns(P, R, s=32) = let(T=ali_tan(P), u=abs(T[0][2]) > 0.9 ? [1,0,0] : [0,0,1], N=ali_pt(T, 1, [ali_u(u-(u*T[0])*T[0])]))
    [for (i=[0:len(P)-1]) let(B=cross(T[i], N[i]), q=is_list(R) ? R[i] : R, a=is_list(q) ? q[0] : q, b=is_list(q) ? q[1] : q)
        [for (j=[0:s-1]) P[i] + a*cos(360*j/s)*N[i] + b*sin(360*j/s)*B]];
function ali_plein(P, R, s=32) = ali_loft(ali_anns(P, R, s));
function ali_tuyau(P, Re, Ri, s=48) = ali_loft(concat(ali_anns(P, Re, s), ali_rev_l(ali_anns(P, Ri, s))), true);
function ali_barre(a, b, r, s=8) = ali_pose(ali_rev([[0,0],[r,0],[r,norm(b-a)],[0,norm(b-a)]], 0, s), a, b-a);
// contour « poire » : cercle r1 à l'origine, cercle r2 à la distance d vers +Y local
function ali_poire(r1, r2, d, z, n=24) = let(b=acos((r1-r2)/d))
    concat([for (i=[0:n]) let(t=90+b+(360-2*b)*i/n) [r1*cos(t), r1*sin(t), z]], [for (i=[0:n]) let(t=90-b+2*b*i/n) [r2*cos(t), d+r2*sin(t), z]]);
function ali_poire_pl(r1, r2, d, z0, z1, c=0.8) = ali_loft([ali_poire(r1-c, r2-c, d, z0), ali_poire(r1, r2, d, z0+c), ali_poire(r1, r2, d, z1-c), ali_poire(r1-c, r2-c, d, z1)]);
// bride carrée arrondie (demi-côté a) percée d'un alésage ri ; cadre rectangulaire creux
function ali_carre(z, a, r, n=72) = [for (i=[0:n-1]) let(t=360*i/n, c=abs(cos(t)), s=abs(sin(t)), b=a-r, m=max(c, s), k=b*(c+s), q=a*min(c, s)/m <= b ? a/m : k+sqrt(k*k-2*b*b+r*r)) [q*cos(t), q*sin(t), z]];
function ali_bride(a, r, ri, z0, z1, c=0.8) = ali_loft([ali_carre(z0, a-c, r-c), ali_carre(z0+c, a, r), ali_carre(z1-c, a, r), ali_carre(z1, a-c, r-c), ali_cer(ri, z1, 72), ali_cer(ri, z0, 72)], true);
function ali_cadre(a, b, r, e, z0, z1, n=5) = ali_loft([ali_rr(z0, a, b, r, n), ali_rr(z1-0.6, a, b, r, n), ali_rr(z1, a-0.6, b-0.6, r-0.6, n), ali_rr(z1, a-e, b-e, max(r-e, 0.5), n), ali_rr(z0, a-e, b-e, max(r-e, 0.5), n)], true);
// roue dentée : rayon primitif r, n dents, alésage ri
function ali_roue(r, n, ri, z0, z1) = let(A=[for (i=[0:n-1]) for (k=[[0,-0.9],[0.26,-0.9],[0.42,0.9],[0.66,0.9],[0.82,-0.9]]) [360*(i+k[0])/n, k[1]]],
    an=function(z, x) [for (q=A) [(r+q[1]*x)*cos(q[0]), (r+q[1]*x)*sin(q[0]), z]], al=function(z) [for (q=A) [ri*cos(q[0]), ri*sin(q[0]), z]])
    ali_loft([an(z0, 0.7), an(z0+0.4, 1), an(z1-0.4, 1), an(z1, 0.7), al(z1), al(z0)], true);
function ali_tore(rm, rs, z=0, s=40, m=12) = ali_loft([for (i=[0:m-1]) let(t=360*i/m-90) [for (j=[0:s-1]) [(rm+rs*cos(t))*cos(360*j/s), (rm+rs*cos(t))*sin(360*j/s), z+rs*sin(t)]]], true);
// ruban de tôle : axe P, largeur w selon nw, épaisseur t
function ali_ruban(P, nw, w, t) = let(T=ali_tan(P), c=min(0.5, t*0.3)) ali_loft([for (i=[0:len(P)-1]) let(e=cross(T[i], nw))
    [for (q=[[w/2-c,t/2],[-w/2+c,t/2],[-w/2,t/2-c],[-w/2,-t/2+c],[-w/2+c,-t/2],[w/2-c,-t/2],[w/2,-t/2+c],[w/2,t/2-c]]) P[i] + q[0]*nw + q[1]*e]]);
// collier à vis sans fin : bande de rayon r, tête du côté h
function ali_collier(p, d, h, r) = ali_poses([ali_revc([[r,-4.5],[r+0.9,-4.5],[r+0.9,4.5],[r,4.5]], 0.2, 56, 1)], p, d, h);
function ali_collier_vis(p, d, h, r) = let(w=ali_u(h), t=cross(ali_u(d), w)) concat(
    [ali_pose(ali_bloc_r(6.5, 5.6, 6.4, 1.6, 0.8, 0.2), p+r*w, w, t)],
    [ali_pose(ali_rcyl(2.6, 19, 0.5, 20, -9), p+(r+3.6)*w, t), ali_pose(ali_hexa(7, 4.5, 9), p+(r+3.6)*w, t)]);
function ali_canule(p, d, L=20, r=4) = ali_pose(ali_rev([[0,-3],[r+1.6,-3],[r+1.6,1],[r,2],[r,L-7],[r+0.7,L-6],[r-0.3,L],[2.4,L],[2.4,L-8],[0,L-8]], 0.3, 24, 1), p, d);

// ============================================================ COTES GÉNÉRALES
function ali_py(i) = -127.5 + 85*i;             // axes des conduits (entraxe de culasse.scad)
// axe des injecteurs : du bout du nez vers le dos de la tête de soupape d'admission
ALI_TIP = [24, 0, 16];                          // bout de l'injecteur (s = 0)
ALI_CIBLE = [-64, 0, -58];                      // dos des soupapes d'admission
ALI_D = ali_u(ALI_TIP - ALI_CIBLE);             // axe, vers la rampe
ALI_E = [-ALI_D[2], 0, ALI_D[0]];               // côté connecteur (vers le haut et l'arrière)
function ali_s(s, e=0, y=0) = ALI_TIP + s*ALI_D + e*ALI_E + [0, y, 0];
echo(axe_injecteur=ALI_D, angle_verticale=acos(ALI_D[2]));
ALI_R = ali_s(75);                              // axe de la rampe
ALI_RY0 = -174;  ALI_RY1 = 158;
ALI_LUG = [-85, 85];                            // pattes de la rampe, entre les injecteurs
ALI_PX = 105;  ALI_PZ = -95;                    // axe du plénum et du boîtier papillon (parallèle à Y)
ALI_TB = 236;                                   // face d'appui du boîtier papillon
ALI_ALE = 28;                                   // rayon de passage du papillon
ALI_DU0 = ALI_TB + 64;                          // début de la durite (emmanchée de 18 mm)
ALI_DUR = 62;                                   // rayon de courbure de la durite
ALI_MY = ALI_DU0 + 24 + ALI_DUR;                // axe du débitmètre (parallèle à X)
ALI_MX = ALI_PX - ALI_DUR - 6;                  // bout du débitmètre dans la durite
ALI_MAPY = 166;  ALI_PIQY = 213;                // capteur de pression ; piquage de purge, juste après le papillon
ALI_V = [36, ALI_PIQY, 24];                     // électrovanne de purge, axe X
ALI_RIN = [ALI_R[0], -165, ALI_R[2]-34];        // bout d'embout d'entrée de rampe, vers le bas
ALI_FZ = -70;                                   // axe du filtre (parallèle à Y)
ALI_FOU = [ALI_R[0], -226, ALI_FZ];             // sortie du filtre
ALI_FIN = [ALI_R[0], -346, ALI_FZ];             // entrée du filtre
ALI_M = [200, -275, ALI_FZ-26];                 // module : dessus du réservoir
ALI_MA = ALI_M + [0, -50, 26];                  // départ du module, vers -Y

// ============================================================ CONTEXTE TRANSLUCIDE
ALI_PLS = [[-162,6],[-161,20],[-157,31],[-150,38],[-140,41],[193,41],[201,39],[209,35.5],[216,34],[226,34]];
function ali_nerv(y) = max([for (n=[-85,0,85,148,192]) abs(y-n) < 2.6 ? 2.2 : 0]);
function ali_collecteur_corps() = let(Y=concat([for (q=ALI_PLS) if (q[0] < -120) q], [for (n=[-85,0,85,148,192]) for (d=[-3,-2.5,2.5,3]) [n+d, 41]], [for (q=ALI_PLS) if (q[0] > 194) q]))
    [ali_plein([for (q=Y) [ALI_PX, q[0], ALI_PZ]], [for (q=Y) (q[1]+ali_nerv(q[0]))*[1, q[0] > 194 ? 1 : 1+0.06*min(1, (194-q[0])/20)]], 56)];
module ali_collecteur_admission_corps() ali_poly(concat(ali_collecteur_corps(),
    [for (i=[0:3]) let(P=ali_fil([[5,0,0],[46,0,3.5],[166,0,3.5],[170,0,-132],[104,0,-128]], 58, 14)) ali_plein([for (p=P) p+[0,ali_py(i),0]], [for (k=[0:len(P)-1]) let(t=k/(len(P)-1)) [17+2*t, 25-4*t]], 36)],
    [ali_pose(ali_bride(41, 13, 33, 0, 11), [ALI_PX, ALI_TB-11.2, ALI_PZ], [0,1,0])]));
module ali_collecteur_admission() ali_poly(concat(
    // semelle galbée : plus haute au droit des conduits et des bossages de rampe
    [ali_loft([for (k=[0:74]) let(y=-185+5*k, h=k==0 || k==74 ? 15 : 22+8*pow(cos(180*(y-42.5)/42.5), 2)) [for (q=[[0.2,1],[9,1],[10.2,0.95],[10.2,-0.95],[9,-1],[0.2,-1]]) [q[0], y, q[1]*h]]])],
    // puits d'injecteur
    [for (i=[0:3]) ali_pose(ali_revc([[7.05,-6],[10.6,-6],[10.6,14.6],[7.05,14.6]], 0.6, 40), ali_s(0, 0, ali_py(i)), ALI_D)],
    // colonnes de fixation de la rampe
    [for (y=ALI_LUG) ali_pose(ali_rev([[0,-6.5],[9,-6.5],[7,54],[7,57.6],[0,57.6]], 0.6, 32), ali_s(0, 21, y), ALI_D)],
    // embase du capteur de pression et piquage de purge
    [ali_pose(ali_revc([[7.2,-10],[12,-10],[12,3],[7.2,3]], 0.5, 40), [ALI_PX, ALI_MAPY, ALI_PZ+43.5]), ali_pose(ali_rcyl(5, 15, 0.5, 28, -12), [ALI_PX, ALI_MAPY+18, ALI_PZ+43.5])],
    [ali_canule([ALI_PX, ALI_PIQY, ALI_PZ+34], [0,0,1], 22)]));
// culasse : tronçon côté admission, conduits et soupapes d'admission
module ali_culasse() ali_poly(concat(
    [ali_pose(ali_bloc_r(49, 186, 118, 8, 2.5, -75), [-49.3, 0, 0])],
    [for (i=[0:3]) let(P=ali_fil([[-0.6,0,0],[-8,0,0],[-36,0,-14],[-68,0,-62]], 40, 10)) ali_plein([for (p=P) p+[0,ali_py(i),0]], [for (k=[0:len(P)-1]) [15, 24+6*k/(len(P)-1)]], 36)]));
module ali_soupapes() ali_poly([for (i=[0:3], d=[-1,1]) ali_pose(ali_rev([[0,0],[14,0],[14,1.6],[5,7],[2.9,13],[2.9,118],[0,118]], 1, 36), [-73, ali_py(i)+d*16.5, -72], [0.309, 0, 0.951])]);
module ali_reservoir() ali_poly([ali_pose(ali_loft([ali_carre(-26, 80, 30), ali_carre(-8, 80, 30), ali_carre(-2.5, 78, 28), ali_carre(0, 73, 24),
    ali_cer(52.5, 0, 72), ali_cer(52.5, -4, 72), ali_carre(-4, 71, 23), ali_carre(-9, 76, 26), ali_carre(-26, 76, 26)], true), ALI_M)]);

// ============================================================ INJECTEURS (repère : bout à s = 0, +X local du côté du connecteur)
module ali_x4(M) ali_poly([for (i=[0:3]) each ali_poses(M, ali_s(0, 0, ali_py(i)), ALI_D, ALI_E)]);
function ali_inj_acier() = [
    ali_rev([[0,0.5],[2.6,0.5],[2.6,0],[4.1,0],[4.1,12],[5.2,12.6],[5.2,17.5],[0,17.5]], 0.3, 32, 2),
    ali_rev([[0,17],[7.4,17],[8,18],[8,33],[7.6,34.2],[0,34.2]], 0.5, 40, 2),
    ali_revc([[3,50],[4.3,50],[4.3,63.4],[4.9,64.2],[4.9,65],[3,65]], 0.25, 32, 2)];
function ali_inj_plast() = [
    ali_rev([[0,33],[7,33],[7.4,34],[7.4,43],[6.2,46.5],[5.3,48],[5.3,51.5],[0,51.5]], 0.6, 36, 2),
    ali_revc([[4.15,9.2],[6.7,9.2],[6.7,11],[4.15,11]], 0.3, 32, 1), ali_revc([[4.15,0.9],[6.5,0.9],[6.5,2.8],[4.15,2.8]], 0.3, 32, 1),
    ali_revc([[4.35,52.6],[6.7,52.6],[6.7,54.4],[4.35,54.4]], 0.3, 32, 1)];
function ali_inj_conn() = let(d=[0.94,0,0.34], h=[-0.34,0,0.94]) concat([ali_pose(ali_bloc_r(4.6, 5.6, 8, 1.6, 0.6, 0), [4,0,39.5], d, h)], ali_conn([10.6,0,41.9], d, h, 4.2, 6.4, 15));
function ali_inj_filtre() = [ali_revc([[1.2,60],[2.95,60],[2.95,66.1],[1.2,66.1]], 0.3, 28, 1)];
function ali_inj_agrafe() = concat(
    [for (s=[-1,1]) ali_tube(ali_fil([[9,s*5.7,50.4],[-6.4,s*5.7,50.4]], 0), 0.6, 0.1, 10)],
    [ali_tube(ali_fil([[9,5.7,50.4],[10.6,5.7,50.4],[10.6,5.7,57],[10.6,-5.7,57],[10.6,-5.7,50.4],[9,-5.7,50.4]], 1.6, 5), 0.6, 0.1, 10)],
    [for (s=[-1,1]) ali_tube(ali_fil([[-6.4,s*5.7,50.4],[-7.6,s*7.4,50.4],[-7.6,s*10.6,51.5],[-7.6,s*10.9,55.6],[-1,s*10.9,55.6]], 1.2, 4), 0.6, 0.1, 10)]);
module ali_injecteurs()           ali_x4(ali_inj_acier());
module ali_injecteurs_plastique() ali_x4(concat(ali_inj_plast(), ali_inj_conn()));
module ali_injecteurs_filtre()    ali_x4(ali_inj_filtre());
module ali_injecteurs_agrafes()   ali_x4(ali_inj_agrafe());
module ali_joints_injecteur_haut() ali_x4([ali_tore(5.65, 1.32, 57.6)]);
module ali_joints_injecteur_bas()  ali_x4([ali_tore(5.55, 1.45, 5.9)]);

// ============================================================ RAMPE D'INJECTION (tube inox brasé, extrémité borgne)
module ali_rampe() ali_poly(concat(
    [ali_pose(ali_rev([[0,0],[5,0],[8.6,3.4],[8.6,ALI_RY1-ALI_RY0-3.4],[5,ALI_RY1-ALI_RY0],[0,ALI_RY1-ALI_RY0]], 2.5, 44, 4), [ALI_R[0], ALI_RY0, ALI_R[2]], [0,1,0])],
    [for (i=[0:3]) ali_pose(ali_revc([[7,55.2],[9.8,55.2],[9.8,56.4],[8.1,56.9],[8.1,69],[7,69]], 0.3, 40, 2), ali_s(0, 0, ali_py(i)), ALI_D)],
    [for (y=ALI_LUG) ali_ruban(ali_fil([ali_s(59,28.5,y), ali_s(59,12.5,y), ali_s(64,9.9,y), ali_s(79,9.9,y)], 4, 6), [0,1,0], 17, 2.6)],
    [ali_pose(ali_rev([[0,6],[6.2,6],[6.2,12],[0,12]], 0.6, 28), [ALI_R[0], ALI_RIN[1], ALI_R[2]], [0,0,-1]), ali_embout(ALI_RIN+[0,0,22], [0,0,-1], 22)],
    // prise de pression
    [ali_pose(ali_rev([[0,7],[4,7],[4,15],[0,15]], 0.4, 24), [ALI_R[0], ALI_RY1-14, ALI_R[2]], ALI_E)]));
module ali_rampe_vis() ali_poly(concat([for (y=ALI_LUG) each ali_poses(ali_vis(6, 26, 10), ali_s(60.4, 21, y), ALI_D, [0,1,0])],
    [ali_pose(ali_rev([[0,13.5],[5.2,13.5],[5.2,21],[4.4,22],[0,22]], 0.6, 24), [ALI_R[0], ALI_RY1-14, ALI_R[2]], ALI_E)]));

// ============================================================ BOÎTIER PAPILLON MOTORISÉ (repère : z vers la durite, x vers le carter d'engrenages, y vers le haut)
ALI_AZ = 31;  ALI_MOT = 52;                     // axe du volet ; axe du moteur électrique
ALI_INT = [31.6, 5];                            // roue intermédiaire (y, z depuis l'axe du volet)
module ali_tb(M) ali_poly(ali_poses(M, [ALI_PX, ALI_TB, ALI_PZ], [0,1,0], [-1,0,0]));
function ali_tbx(M, y=0, dz=0) = ali_poses(M, [0, y, ALI_AZ+dz], [1,0,0], [0,0,-1]);      // z local -> x du boîtier, y local -> y
module ali_papillon_corps() ali_tb(concat(
    [ali_bride(40, 12, ALI_ALE, 0, 9.5, 1), ali_revc([[ALI_ALE,5],[33,5],[33,14],[32,18],[32,76],[32.5,78],[32.5,81],[31,83],[ALI_ALE,83]], 0.8, 64, 3)],
    ali_tbx([ali_rcyl(10, 74, 1.5, 32, -42), ali_rcyl(7, 4, 1, 28, -45)]),
    ali_tbx([ali_rev([[0,-30],[11,-30],[16.6,-26],[16.6,34],[0,34]], 3, 40, 4)], ALI_MOT),
    [for (x=[-22,-4,14]) ali_pose(ali_bloc_r(1.6, 11, 24, 1.2, 0.8, 0), [x, 24, ALI_AZ], [0,1,0], [1,0,0])],
    [for (s=[-1,1]) ali_pose(ali_bloc_r(1.5, 9, 26, 1.1, 0.7, 0), [s*25, 0, 5], [0,0,1], [1,0,0])],
    // carter d'engrenages ouvert
    ali_tbx([ali_poire_pl(30, 24, ALI_MOT, 32, 35.2), ali_loft([ali_poire(30,24,ALI_MOT,33.5), ali_poire(30,24,ALI_MOT,44), ali_poire(27.2,21.2,ALI_MOT,44), ali_poire(27.2,21.2,ALI_MOT,33.5)], true)]),
    [for (q=ALI_TBV) ali_pose(ali_rcyl(4, 12, 0.6, 20, 32), [0, q[0], ALI_AZ+q[1]], [1,0,0])]));
ALI_TBV = [[-22,-24],[-22,24],[28,-29.5],[28,29.5],[79,0]];      // vis du couvercle
module ali_papillon_volet() ali_tb(concat([ali_pose(ali_rcyl(ALI_ALE-0.4, 1.8, 0.5, 64, -0.9), [0,0,ALI_AZ], [0, sin(9), cos(9)])],
    ali_tbx([ali_rcyl(3.9, 80, 0.6, 28, -43)]), [for (s=[-1,1]) ali_pose(ali_rcyl(2.6, 3, 0.8, 20, 2.8), [s*10,0,ALI_AZ], [0, sin(9), cos(9)])]));
module ali_papillon_vis() ali_tb([for (x=[-1,1], y=[-1,1]) each ali_poses(ali_chc(6, 22), [x*31.5, y*31.5, 9.6])]);
module ali_papillon_engrenages() ali_tb(concat(
    ali_tbx([ali_roue(24, 40, 3.9, 36, 39.2), ali_revc([[3.9,36],[8,36],[8,42.5],[3.9,42.5]], 0.5, 28, 1)]),
    ali_tbx([ali_roue(8, 14, 2, 36, 40), ali_roue(15, 32, 2, 40, 43.2), ali_revc([[1.9,35.4],[4,35.4],[4,43.8],[1.9,43.8]], 0.3, 20, 1)], ALI_INT[0], -ALI_INT[1])));
module ali_papillon_pignon() ali_tb(concat(ali_tbx([ali_roue(6, 12, 1.5, 39.6, 43.6), ali_rcyl(1.6, 12, 0.3, 16, 32)], ALI_MOT), ali_tbx([ali_rcyl(1.8, 10, 0.3, 16, 34)], ALI_INT[0], -ALI_INT[1])));
module ali_papillon_couvercle() ali_tb(concat(
    ali_tbx([ali_loft([ali_poire(30.6,24.6,ALI_MOT,44.1), ali_poire(30.6,24.6,ALI_MOT,48), ali_poire(29,23,ALI_MOT,49.6), ali_poire(27,21,ALI_MOT,50.2), ali_poire(25.4,19.4,ALI_MOT,54.4), ali_poire(23.4,17.4,ALI_MOT,56)]),
        ali_rev([[0,55],[14,55],[14,58.4],[0,58.4]], 0.9, 40)]),
    ali_tbx([ali_rev([[0,55],[11,55],[11,57.6],[0,57.6]], 0.9, 36)], ALI_MOT),
    [for (k=[-1,0,1]) ali_pose(ali_bloc_r(1, 10, 2.2, 0.8, 0.6, 55.2), [0, 28, ALI_AZ+k*8], [1,0,0], [0,0,1])],
    [for (q=ALI_TBV) ali_pose(ali_rcyl(4.6, 5, 0.6, 24, 44.1), [0, q[0], ALI_AZ+q[1]], [1,0,0])],
    ali_conn([50, 25, ALI_AZ-22], [0,0,-1], [1,0,0], 5.4, 11, 20)));
module ali_papillon_couvercle_vis() ali_tb([for (q=ALI_TBV) each ali_poses(ali_chc(3.6, 10), [49.2, q[0], ALI_AZ+q[1]], [1,0,0], [0,1,0])]);
module ali_papillon_joint() ali_poly([ali_pose(ali_tore(34.6, 1.5, 0, 64), [ALI_PX, ALI_TB+1.5, ALI_PZ], [0,1,0])]);

// ============================================================ DURITE D'AIR À SOUFFLET (coude de 90°) ET COLLIERS
ALI_DUP = concat([for (i=[0:6]) [ALI_PX, ALI_DU0+4*i, ALI_PZ]], [for (i=[1:60]) let(a=1.5*i) [ALI_PX-ALI_DUR+ALI_DUR*cos(a), ALI_DU0+24+ALI_DUR*sin(a), ALI_PZ]],
                 [for (i=[1:6]) [ALI_PX-ALI_DUR-4*i, ALI_MY, ALI_PZ]]);
function ali_duo(i) = i < 12 || i > 60 ? 0 : 3.4*(1-cos(360*(i-12)/6));     // ondes du soufflet
module ali_conduit_air() ali_poly([ali_tuyau(ALI_DUP, [for (i=[0:len(ALI_DUP)-1]) 36+ali_duo(i)], [for (i=[0:len(ALI_DUP)-1]) 32.6+ali_duo(i)], 60)]);
ALI_COL = [[[ALI_PX, ALI_DU0+9, ALI_PZ], [0,1,0], [-0.5,0,0.87]], [[ALI_PX-ALI_DUR-15, ALI_MY, ALI_PZ], [-1,0,0], [0,-0.5,0.87]]];
module ali_conduit_air_colliers() ali_poly([for (c=ALI_COL) each ali_collier(c[0], c[1], c[2], 36.05)]);
module ali_conduit_air_vis() ali_poly([for (c=ALI_COL) each ali_collier_vis(c[0], c[1], c[2], 36.4)]);

// ============================================================ DÉBITMÈTRE À FILM CHAUD (repère : z vers le filtre à air, x vers le haut)
ALI_MC = 50;                                    // axe de l'élément enfichable
module ali_maf(M) ali_poly(ali_poses(M, [ALI_MX, ALI_MY, ALI_PZ], [-1,0,0], [0,0,1]));
module ali_maf_tube() ali_maf(concat(
    [ali_revc([[29.5,0],[32,0],[32.5,1.5],[32.5,4],[32,5],[32,22],[36,23],[36,26],[34,27],[34,78],[38.5,80],[38.5,86],[35,88],[35,96],[32.4,96],[32.4,89],[30,86],[29.5,30]], 0.5, 72, 2)],
    [ali_pose(ali_cadre(21, 13.5, 4, 2.6, 26, 41), [0,0,ALI_MC], [1,0,0], [0,0,1])],
    [for (s=[-1,1]) ali_pose(ali_rcyl(4.2, 13, 0.6, 24, 28), [0, 0, ALI_MC+s*24.5], [1,0,0])],
    [for (a=[70,110,250,290]) ali_pose(ali_bloc_r(1, 1, 50, 0.8, 0.5, 27), [35*cos(a), 35*sin(a), 0])]));
module ali_maf_grille() ali_maf(concat([ali_revc([[30.4,89.4],[32.3,89.4],[32.3,92],[30.4,92]], 0.3, 56, 1)],
    [for (k=[-5:5]) let(x=5.4*k, c=sqrt(31*31-x*x)) each [ali_barre([x,-c,90.4], [x,c,90.4], 0.45, 6), ali_barre([-c,x,90.9], [c,x,90.9], 0.45, 6)]]));
module ali_maf_capteur() ali_maf(concat(
    [ali_pose(ali_bloc_r(30, 14, 4, 7, 0.8, 41.1), [0,0,ALI_MC], [1,0,0], [0,0,1]), ali_pose(ali_bloc_r(17, 11, 10, 3.5, 1.4, 44.5), [0,0,ALI_MC], [1,0,0], [0,0,1])],
    [ali_pose(ali_bloc_r(17.5, 10.2, 9, 3, 0.6, 33), [0,0,ALI_MC], [1,0,0], [0,0,1])],
    // lame : deux joues autour du canal de mesure
    [ali_pose(ali_bloc_r(13, 4.6, 14, 2.5, 0.8, 20), [0,0,ALI_MC], [1,0,0], [0,0,1]), for (s=[-1,1]) ali_pose(ali_bloc_r(4, 4.6, 24, 1.6, 0.8, -2), [0,0,ALI_MC+s*9], [1,0,0], [0,0,1]),
     ali_pose(ali_bloc_r(13, 4.6, 5, 2, 0.8, -4), [0,0,ALI_MC], [1,0,0], [0,0,1])],
    ali_conn([49.6, 0, ALI_MC+14], [0,0,1], [1,0,0], 5.6, 10, 20)));
module ali_maf_film() ali_maf(concat([ali_pose(ali_bloc_r(5.4, 0.5, 20, 0.4, 0.2, 0.5), [0,0,ALI_MC], [1,0,0], [0,0,1])],
    [for (s=[-1,1]) each ali_poses(ali_chc(4, 14), [45.1, 0, ALI_MC+s*24.5], [1,0,0], [0,1,0])]));

// ============================================================ CAPTEUR DE PRESSION DU COLLECTEUR (pression et température d'air)
module ali_map(M) ali_poly(ali_poses(M, [ALI_PX, ALI_MAPY, ALI_PZ+46.6], [0,0,1], [-1,0,0]));
module ali_capteur_map() ali_map(concat(
    [for (e=[0]) ali_pose(ali_poire_pl(11.5, 6.6, 18, 0, 4), [0,0,0], [0,0,1], [-1,0,0]), ali_rev([[0,-13],[5.6,-13],[5.6,-7.5],[4.6,-7],[4.6,-4.6],[7,-4.2],[7,0.5],[0,0.5]], 0.3, 32, 1)],
    [for (a=[0:90:270]) ali_pose(ali_bloc_r(0.9, 0.9, 13, 0.7, 0.4, -24), 4.2*[cos(a),sin(a),0]), ali_rcyl(5.2, 1.8, 0.5, 28, -25)],
    [ali_bloc_r(10.4, 9.6, 14, 3, 1.4, 3.4)], ali_conn([9, 0, 10.4], [1,0,0], [0,0,1], 5, 8.6, 18)));
module ali_capteur_map_sonde() ali_map([ali_rev([[0,-21],[1.6,-20],[2,-17],[0.6,-14],[0.6,-12],[0,-12]], 0.5, 20)]);
module ali_capteur_map_vis() ali_poly(ali_poses(ali_chc(5, 16), [ALI_PX, ALI_MAPY+18, ALI_PZ+50.7]));
module ali_capteur_map_joint() ali_map([ali_tore(5.7, 1.4, -5.9, 40)]);

// ============================================================ ÉLECTROVANNE DE PURGE DU CANISTER (repère : z vers le collecteur, x vers le haut)
module ali_electrovanne_purge() ali_poly(concat(ali_poses(concat(
    [ali_rev([[0,-23],[8,-23],[8,-20],[13.4,-18],[13.4,4],[14.4,5],[14.4,9],[12.4,10.4],[12.4,17],[8,20],[0,20]], 0.9, 44, 3)],
    [for (a=[45:90:315]) ali_pose(ali_bloc_r(1, 1, 20, 0.8, 0.5, -17), [13.2*cos(a),13.2*sin(a),0])], ali_conn([11,0,-9], [1,0,0], [0,0,1], 4.6, 7.4, 20)), ALI_V, [1,0,0], [0,0,1]),
    [ali_canule(ALI_V+[20,0,0], [1,0,0], 20), ali_canule(ALI_V-[23,0,0], [-1,0,0], 20)]));
module ali_purge_support() ali_poly([ali_revp(), ali_ruban(ali_fil([[11, 164, 24], [11, 187, 24], [22, 197.8, 24], [39, 197.8, 24]], 6, 5), [0,0,1], 10, 1.4)]);
function ali_revp() = ali_pose(ali_revc([[13.6,-7],[14.8,-7],[14.8,3],[13.6,3]], 0.3, 44, 1), ALI_V, [1,0,0], [0,0,1]);

// ============================================================ FILTRE À CARBURANT EN LIGNE (flèche vers la rampe)
ALI_FM = (ALI_FIN+ALI_FOU)/2;                   // milieu du filtre
module ali_filtre_carburant() ali_poly(ali_poses([ali_rev([[0,-37],[9,-37],[10,-35],[21,-33],[25,-28],[25,-23],[26.4,-22],[26.4,-19],[25,-18],[25,27],[21,33],[10,35],[9,37],[0,37]], 1.6, 64, 4),
    // flèche de sens
    ali_loft([for (x=[24.4, 25.7]) [for (q=[[-2.4,-15],[2.4,-15],[2.4,5],[6.5,5],[0,17],[-6.5,5],[-2.4,5]]) [x, q[0], q[1]]]])], ALI_FM, [0,1,0], [-0.6,0,0.8]));
module ali_filtre_embouts() ali_poly([ali_embout(ALI_FOU-[0,22,0], [0,1,0], 22), ali_embout(ALI_FIN+[0,22,0], [0,-1,0], 22)]);
// collier de maintien : bande, patte percée et vis
module ali_filtre_carburant_collier() ali_poly(concat([ali_pose(ali_revc([[25.1,-8],[26.3,-8],[26.3,8],[25.1,8]], 0.4, 64, 1), ALI_FM, [0,1,0])],
    [for (s=[-1,1]) ali_pose(ali_bloc_r(8, 8, 1.4, 2, 0.4, -0.7), ALI_FM+[-33,0,s*0.8], [0,0,1])], ali_poses(ali_vis(6, 14, 10), ALI_FM+[-34,0,1.6])));

// ============================================================ MODULE DE POMPE IMMERGÉ (régulateur intégré, un seul départ)
module ali_pompe_platine() let(o=ALI_M) ali_poly(concat(
    [ali_pose(ali_rev([[0,-7],[50,-7],[50,0.4],[58,0.4],[58,3.6],[45,3.6],[43,8],[38,10],[0,11]], 1.2, 72, 3), o)],
    [ali_tube(ali_fil([[ALI_MA[0], o[1]-8, o[2]+6], [ALI_MA[0], o[1]-8, ALI_MA[2]], [ALI_MA[0], ALI_MA[1]+20, ALI_MA[2]]], 9, 8), 5.6, 2, 28), ali_embout(ALI_MA+[0,22,0], [0,-1,0], 22)],
    [for (a=[0:45:315]) ali_pose(ali_bloc_r(7, 1, 4, 0.9, 0.6, 8), o+34*[cos(a),sin(a),0], [0,0,1], [cos(a),sin(a),0])],
    [ali_pose(ali_bloc_r(9, 13, 10, 3, 1.2, 8), o+[0,24,0])], ali_conn(o+[-7,24,13], [-1,0,0], [0,0,1], 5.6, 10, 18)));
module ali_pompe_bague() translate(ALI_M+[0,0,3.7]) for (e=[0, 0.6]) translate([0,0,0.6-e]) linear_extrude(height=2.6+2*e) offset(delta=-e) difference() {
    union() { circle(60, $fn=96); for (a=[0:30:330]) rotate(a) translate([60, 0]) rrect(9, 11, 2, $fn=20); } circle(47, $fn=96); }
module ali_pompe_joint() ali_poly([ali_pose(ali_revc([[50.2,-3],[51.8,-3],[51.8,0.05],[57.6,0.05],[57.6,0.5],[50.2,0.5]], 0.1, 72, 1), ALI_M)]);
module ali_pompe_reservoir() let(o=ALI_M) ali_poly(concat(
    [ali_pose(ali_revc([[2,-146],[41,-146],[44,-142],[45,-54],[43,-54],[41.6,-141],[2,-143]], 1, 72), o)],
    [for (a=[0:45:315]) ali_pose(ali_bloc_r(1.2, 2, 76, 1, 0.8, -140), o+44*[cos(a),sin(a),0], [0,0,1], [cos(a),sin(a),0])],
    [for (s=[-1,1]) ali_pose(ali_rcyl(4.6, 22, 1, 24, -76), o+[0,s*38,0])],
    [ali_pose(ali_bloc_r(4, 9, 34, 2, 1, -108), o+[-47,0,0])]));
module ali_pompe_moteur() let(o=ALI_M+[10,0,0]) ali_poly(concat([ali_pose(ali_rev([[0,-138],[19,-138],[19,-46],[0,-46]], 1.5, 48), o)], [for (s=[-1,1]) ali_pose(ali_rcyl(3.4, 66, 0.5, 20, -72), ALI_M+[0,s*38,0])]));
module ali_pompe_tete() let(o=ALI_M+[10,0,0]) ali_poly([ali_pose(ali_rev([[0,-52],[20.4,-52],[20.4,-41],[17,-37],[0,-37]], 1.2, 48), o), ali_tube(ali_fil([o+[4,-6,-38], o+[4,-6,-24], o+[-10,-8,-20], o+[-10,-8,-5]], 6, 6), 4, 2, 20)]);
module ali_pompe_jauge() let(o=ALI_M) ali_poly([ali_tube(ali_fil([o+[-48,0,-84], o+[-57,0,-84], o+[-59,-24,-92], o+[-59,-52,-104]], 8, 6), 1.4, 0.4, 12, 1)]);
module ali_pompe_flotteur() let(o=ALI_M) ali_poly([ali_pose(ali_bloc_r(8, 15, 13, 5, 3, -6), o+[-59,-52,-104])]);
module ali_pompe_crepine() let(o=ALI_M) ali_poly([ali_pose(ali_bloc_r(46, 26, 8, 12, 3.8, -153.7), o)]);
// régulateur à membrane, serti, enfiché sous la platine ; l'excédent retombe dans le bol (pas de conduite de retour)
ALI_REG = ALI_M + [-25, 5, -7];
module ali_regulateur() ali_poly(ali_poses([ali_rev([[0,-31],[3,-31],[3,-26],[10.6,-25],[11.4,-18],[14,-17.4],[14,-13.6],[11.2,-13],[10.6,-9],[5.6,-8],[5.6,0.5],[0,0.5]], 0.7, 48, 3)], ALI_REG));
module ali_regulateur_joints() ali_poly(ali_poses([ali_tore(5.7, 1.2, -4.4, 36)], ALI_REG));

// ============================================================ CONDUITES (polyamide Ø 8, raccords encliquetés) ET DURITES DE PURGE
ALI_L1 = [ALI_MA-[0,8,0], [ALI_M[0], ALI_FIN[1]-70, ALI_FZ], [ALI_FIN[0], ALI_FIN[1]-70, ALI_FZ], ALI_FIN-[0,8,0]];
ALI_L2 = [ALI_FOU+[0,8,0], [ALI_RIN[0], ALI_RIN[1], ALI_FZ], ALI_RIN-[0,0,8]];
ALI_PIQ = [ALI_PX, ALI_PIQY, ALI_PZ+34];
ALI_G1 = [ALI_V+[24.5,0,0], [ALI_PX, ALI_PIQY, ALI_V[2]], ALI_PIQ+[0,0,3]];
ALI_G2 = [ALI_V-[27.5,0,0], ALI_V-[78,0,0], ALI_V+[-78,62,0]];
echo(rayons_cintrage=[ali_rcint(ALI_L1, 40), ali_rcint(ALI_L2, 30), ali_rcint(ALI_G1, 26), ali_rcint(ALI_G2, 28)]);
module ali_conduites_carburant() ali_poly([ali_tube(ali_fil(ALI_L1, 40, 14), 4, 2.8, 24), ali_tube(ali_fil(ALI_L2, 30, 12), 4, 2.8, 24)]);
module ali_conduites_raccords() ali_poly(concat(ali_raccord(ALI_MA, [0,-1,0]), ali_raccord(ALI_FIN, [0,-1,0]), ali_raccord(ALI_FOU, [0,1,0]), ali_raccord(ALI_RIN, [0,0,-1], [-1,0,0])));
module ali_durites_purge() ali_poly([ali_tuyau(ali_fil(ALI_G1, 26, 12), 7, 4.1, 28), ali_tuyau(ali_fil(ALI_G2, 28, 12), 7, 4.1, 28)]);
