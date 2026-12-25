// Thème CARDAN — transmission avant droite d'une berline compacte, traction, moteur transversal.
// La tulipe du joint tripode se prolonge par l'arbre intermédiaire, qui traverse le palier relais fixé au bloc
// et entre dans la boîte par le joint spi de sortie. L'arbre entre les deux joints a la longueur de celui du côté gauche.
// Repère : axe de l'arbre = Y, de la boîte (y = 0) vers la roue (+Y) ; Z vers le haut, X vers l'avant.
// Origine : sur l'axe, au plan de la face de sortie de boîte.
// Toutes les pièces sont en position montée ; l'éclaté est fait par le visualiseur.
// Maillages directs (outils rfm_* de refroidissement.scad) : révolutions dont le profil varie avec l'angle.
include <refroidissement.scad>

CAR_T  = 255;     // plan des galets du tripode
CAR_H  = 640;     // centre du joint à billes côté roue
CAR_NB = 6;       // billes
CAR_RB = 8.7;     // rayon de bille
CAR_RG = 8.85;    // rayon de gorge
CAR_RP = 29.6;    // rayon de la trajectoire des billes
CAR_DZ = 2.5;     // décalage des centres de gorges (bol vers l'ouverture, noix vers le fond)
CAR_NC = 28;      // cannelures de l'arbre
CAR_PAS = 1.5;    // pas du filetage de fusée (M22 × 1,5)

module car_y(y0=0) translate([0,y0,0]) rotate([-90,0,0]) children();     // z local -> +Y ; x -> X ; y -> -Z
module car_m(y0, m) car_y(y0) rfm(m);

// ---------- profils : liste de [vecteur, congé]
function car_cong(a, p, b, R, n) = let(d1=rf_unit(p-a), d2=rf_unit(b-p), th=acos(max(-1,min(1,d1*d2))), t=min(R*tan(th/2), 0.49*norm(p-a), 0.49*norm(b-p)))
    t < 0.01 ? [p] : [for (k=[0:n]) let(s=k/n) (1-s)*(1-s)*(p-d1*t) + 2*s*(1-s)*p + s*s*(p+d2*t)];
function car_v(p) = [p[0], p[1]];
function car_c(p) = len(p) > 2 ? p[2] : 0;
// ligne ouverte [r, z, congé] ; profil fermé [r, z, congé]
function car_lig(P, n=4) = let(m=len(P)) [for (i=[0:m-1]) each (i==0||i==m-1||car_c(P[i])<=0) ? [car_v(P[i])] : car_cong(car_v(P[i-1]), car_v(P[i]), car_v(P[i+1]), car_c(P[i]), n)];
function car_fer(P, n=3) = let(m=len(P)) [for (i=[0:m-1]) each car_c(P[i])<=0 ? [car_v(P[i])] : car_cong(car_v(P[(i+m-1)%m]), car_v(P[i]), car_v(P[(i+1)%m]), car_c(P[i]), n)];
function car_rev(P, n=72, k=3) = rfm_rev(car_fer(P, k), n);
// peau d'épaisseur t autour d'une ligne moyenne
function car_peau(P, t, n=4) = let(L=car_lig(P,n), q=len(L), N=[for (i=[0:q-1]) let(d=rf_unit(L[min(i+1,q-1)]-L[max(i-1,0)])) [-d[1], d[0]]])
    concat([for (i=[0:q-1]) L[i]+N[i]*t/2], [for (i=[q-1:-1:0]) L[i]-N[i]*t/2]);
function car_pol(r, a, z) = [r*cos(a), r*sin(a), z];
function car_rond(n, r, z) = [for (i=[0:n-1]) car_pol(r, 360*i/n, z)];
function car_tr(m, v, a=0) = rfm_t(m, [[cos(a),-sin(a),0,v[0]],[sin(a),cos(a),0,v[1]],[0,0,1,v[2]],[0,0,0,1]]);
function car_sph(r, n=36) = rfm_rev([for (k=[0:n/2]) let(a=-90+360*k/n) [k==0||k==n/2 ? 0.001 : r*cos(a), r*sin(a)]], n);

// ---------- cannelures : contour à n dents ; d agrandit le contour (alésage)
function car_dent(n, ri, ro, z, d=0, rm=1e3) = [for (i=[0:n-1], q=[[-0.38,0],[-0.23,0.5],[-0.13,1],[0.13,1],[0.23,0.5],[0.38,0]])
    car_pol(min(rm, ri+(ro-ri)*q[1]+d), (i+q[0])*360/n, z)];
function car_cannele(n, ri, ro, z0, z1, c=0.9) = rfm_loft([car_dent(n,ri,ro,z0,0,ri-0.2), car_dent(n,ri,ro,z0+c), car_dent(n,ri,ro,z1-c), car_dent(n,ri,ro,z1,0,ri-0.2)]);
// bague cannelée intérieurement
function car_moyeu(n, ri, ro, re, z0, z1, d=0.1) = let(e=function(r,z) [for (i=[0:n-1], q=[-0.38,-0.23,-0.13,0.13,0.23,0.38]) car_pol(r,(i+q)*360/n,z)])
    rfm_loft([e(re-0.5,z0), e(re,z0+0.5), e(re,z1-0.5), e(re-0.5,z1), e(ro+0.7,z1), car_dent(n,ri,ro,z1-0.8,d), car_dent(n,ri,ro,z0+0.8,d), e(ro+0.7,z0)], true);

// ---------- filetage hélicoïdal au pas fin : rayon à l'angle a et à la hauteur z
function car_f(z, a) = let(u=z/CAR_PAS-a/360, w=u-floor(u)) 10.05 + 0.9*max(0,min(1,1.25*(1-abs(2*w-1))));

// ---------- circlip ouvert avec ses deux œillets ; s = 1 extérieur (sur arbre), -1 intérieur (dans un alésage)
function car_circlip(r, w, z, t, s=1, g=15, rot=0, o=2) = car_tr(rfm_j(concat(
    [rfm_loft([for (i=[0:44]) let(a=g+(360-2*g)*i/44, l=w*(0.72-0.28*cos(a)), q = s>0 ? [r, r+l] : [r-l, r], m=0.15)
        [car_pol(q[0],a,z), car_pol(q[1]-m,a,z), car_pol(q[1],a,z+m), car_pol(q[1],a,z+t-m), car_pol(q[1]-m,a,z+t), car_pol(q[0],a,z+t)]])],
    [for (e=[-1,1]) car_tr(rfm_rev([[o*0.45,z],[o,z],[o,z+t],[o*0.45,z+t]], 20), car_pol(s>0 ? r+o*0.95 : r-o*0.95, e*g, 0))])), [0,0,0], rot);

// ---------- collier fin à oreille pincée : rayon intérieur r, largeur w
function car_collier(r, w, z, rot=0, t=0.7, h=5.5) = let(q=r+t/2, b=4.6*57.3/q, k=57.3/q,
    P=concat([for (i=[0:52]) let(a=b+(360-2*b)*i/52) car_pol(q, a, 0)],
        [for (p=[[-4.3,0.3],[-3.4,1.3],[-3.1,2.6],[-3.5,h-1.4],[-3.1,h-0.4],[-2.2,h],[-1,h-0.35],[1,h-0.35],[2.2,h],[3.1,h-0.4],[3.5,h-1.4],[3.1,2.6],[3.4,1.3],[4.3,0.75]]) car_pol(q+p[1], p[0]*k, 0)],
        [for (i=[0:8]) car_pol(q+t+0.03, b+34*i/8, 0)]))
    car_tr(rfm_ruban(P, [0,0,1], w, t), [0,0,z+w/2], rot);
// vis à tête hexagonale et embase, sous-tête en z = 0, tige vers -z
function car_vis(r, L, s, h) = rfm_j([
    rfm_rev(concat([[0,-L],[r*0.8,-L],[r,-L+r*0.2]], [for (i=[0:floor(L*0.6)-1]) each [[r,-L+1.4+i],[r*0.92,-L+1.9+i]]], [[r,-L*0.35],[r,0.1],[0,0.1]]), 24),
    rfm_rev([[0,0],[s*0.66,0],[s*0.68,0.5],[s*0.66,1.3],[s*0.5,2],[0,2]], 40),
    rfm_loft([for (l=[[1.6,99],[h-1.2,99],[h-0.5,s*0.535],[h,s*0.48]]) [for (i=[0:35]) car_pol(min(l[1], s/2/cos((i*10)%60-30)), i*10, l[0])]])]);

// ============================================================ JOINT À BILLES CÔTÉ ROUE (z = 0 au centre du joint)
// rayon de la gorge à l'écart angulaire f de son axe : s = 1 dans le bol, -1 dans la noix ; droite d'un côté, courbe de l'autre
function car_gx(s, z, t) = let(h=max(0, s*z+CAR_DZ), R=CAR_RP + s*sqrt(max(0, CAR_RG*CAR_RG-t*t))) sqrt(max(0.01, R*R-h*h));
function car_gr(s, z, f, r, n=7) = n==0 ? r : car_gr(s, z, f, car_gx(s, z, r*sin(f))/cos(f), n-1);
function car_g(s, z, f) = let(r=car_gr(s, z, f, car_gx(s, z, 0))) r*sin(f) > CAR_RG ? (s>0 ? 0 : 1e3) : r;
function car_fe(s, z, rc, a=0, b=26, n=13) = n==0 ? a : let(m=(a+b)/2) (s*(car_g(s,z,m)-rc) > 0) ? car_fe(s,z,rc,m,b,n-1) : car_fe(s,z,rc,a,m,n-1);
// anneau de 6 secteurs : 12 pas dans la gorge, 6 sur le cordon ; dr décale la surface (chanfrein)
function car_gorges(s, z, rc, dr=0, zz=undef) = let(fe=max(2, car_fe(s,z,rc)), h=60-2*fe) [for (k=[0:CAR_NB-1], i=[0:17])
    let(f = i<=12 ? -fe+2*fe*i/12 : fe+h*(i-12)/6, r = i==0||i>=12 ? rc : s>0 ? max(rc, car_g(s,z,f)) : min(rc, car_g(s,z,f))) car_pol(r+dr, k*60+f, zz==undef ? z : zz)];
function car_lisse(r, z) = [for (k=[0:CAR_NB-1], i=[0:17]) let(f = i<=12 ? -16+32*i/12 : 16+28*(i-12)/6) car_pol(r, k*60+f, z)];
function car_bore(z) = z < -13 ? 30.35+(-13-z)*0.36 : sqrt(33.05*33.05-z*z);

function car_bol() = rfm_loft(concat(
    [car_lisse(0.01,27.2), car_lisse(8,27), car_lisse(14,26), car_lisse(18.5,24.4)],
    [for (z=[22.6,20,17.5,15,12.5,10,7.5,5,2.5,0,-2.5,-6,-10,-13,-16,-20]) car_gorges(1, z, car_bore(z))],
    [car_gorges(1, -20.2, car_bore(-20.2), 0.8, -21)],
    [for (p=car_lig([[42,-21],[43,-20,0.6],[43,-17.4,0.3],[42.1,-16.8,0.3],[42.1,-15.2,0.3],[43,-14.6,0.3],[43,-7,0.8],[46,-5,1.6],[46,6.4,0.8],[43.5,7,0.3],[43.5,18.6,0.8],
        [41.6,20.4,1.5],[37.5,27.5,9],[27.5,31.2,4],[25.5,32.6,0.8],[25.5,35,0.7],[14.6,35,1.2],[14.6,41.6,0.4],[12.4,42.4]], 3)) car_lisse(p[0], p[1])]));
function car_fusee() = rfm_j([car_cannele(26, 13, 14.1, 41.4, 96),
    rfm_rev([[0,90],[11.9,90],[11.9,96.4],[9.95,97.6],[9.95,99],[0,99]], 48),
    // filetage M22 × 1,5, deux rainures de sertissage, centre de tournage
    rfm_loft(concat([for (i=[0:77]) let(z=98.4+i*0.375, c=min(99, 9.6+(127.4-z)*0.9)) [for (k=[0:47]) let(a=k*7.5, e=(k%24)<=1 && z>111 ? 8.9 : 99) car_pol(min(car_f(z,a), c, e), a, z)]],
        [car_rond(48,3.6,127.4), car_rond(48,3,126.2), car_rond(48,1.2,122.5)]))]);
module car_bol_roue() car_m(CAR_H, car_bol());
module car_bol_fusee() car_m(CAR_H, car_fusee());
module car_homo_noix() car_m(CAR_H, rfm_j([let(S=function(z) sqrt(28.5*28.5-z*z)) rfm_loft(concat(
        [car_gorges(-1,-10.6,S(-10.6),-0.6,-11.2)], [for (z=[-10.6,-8,-5,-2,1,4,7,9.5,11.4]) car_gorges(-1,z,S(z))], [car_gorges(-1,11.4,S(11.4),-0.6,12), car_lisse(14,12), car_lisse(14,-11.2)]), true),
    car_moyeu(CAR_NC, 11.5, 12.6, 14.6, -11.5, 12.25)]));
module car_homo_cage() car_y(CAR_H) difference() {
    rfm(car_rev(concat([for (k=[-8:8]) let(z=13.4*k/8) [sqrt(32.9*32.9-z*z), z, abs(k)==8 ? 0.5 : 0]], [for (k=[8:-1:-8]) let(z=13.4*k/8) [sqrt(28.65*28.65-z*z), z, abs(k)==8 ? 0.5 : 0]]), 120, 2));
    for (k=[0:5]) rotate(k*60) translate([24,0,0]) rotate([90,0,90]) linear_extrude(height=14) rrect(20.6, 17.6, 3.4, $fn=32);
}
module car_homo_billes() car_m(CAR_H, rfm_j([for (k=[0:5]) car_tr(car_sph(CAR_RB), car_pol(CAR_RP, k*60, 0))]));
module car_circlip_roue() car_m(CAR_H, car_circlip(10.9, 3.6, 12.35, 1.5, 1, 15, 30, 1.9));
// couronne ABS à 48 dents, emmanchée sur la portée du bol
module car_couronne_abs() car_m(CAR_H, let(N=48, A=[-0.5,-0.3,-0.2,0.2,0.3], F=[0,0,1,1,0], e=function(r,z) [for (i=[0:N-1], k=[0:4]) car_pol(r,(i+A[k])*360/N,z)], d=function(o,z) [for (i=[0:N-1], k=[0:4]) car_pol((F[k]>0 ? 50 : 46.9)-o,(i+A[k])*360/N,z)])
    rfm_loft([e(44,7.2), d(0.5,7.2), d(0,7.7), d(0,17), d(0.5,17.5), e(44,17.5), e(43.55,17), e(43.55,7.7)], true));

// ============================================================ ARBRE
module car_arbre() car_m(0, let(T=CAR_T, H=CAR_H) rfm_j([
    rfm_rev(car_lig([[0,T-16.6],[10,T-16.6],[11.3,T-15.4],[11.3,T-13.7],[10.8,T-13.7],[10.8,T-12.1],[11.3,T-12.1],[11.3,T+13],[13.5,T+13.4,0.4],[13.5,T+17,0.6],[12.2,T+21,3],
        [12.2,T+93,1],[13.1,T+94.5,0.5],[13.1,T+97,0.4],[12.4,T+98,0.4],[12.4,T+106,0.4],[13.1,T+107,0.4],[13.1,T+109,0.5],[12.2,T+111,1],
        [12.2,H-124,1],[13.1,H-122.5,0.5],[13.1,H-120,0.4],[12.4,H-119,0.4],[12.4,H-111,0.4],[13.1,H-110,0.4],[13.1,H-107.5,0.5],[12.2,H-106,1],
        [12.2,H-20,3],[13.4,H-16,0.6],[13.4,H-11.8,0.4],[11.3,H-11.5],[11.3,H+12.3],[10.8,H+12.3],[10.8,H+13.9],[11.3,H+13.9],[11.3,H+15.6],[10.2,H+16.8],[0,H+16.8]], 3), 72),
    car_cannele(CAR_NC, 11.5, 12.6, T-12.1, T+13.3, 0.4), car_cannele(CAR_NC, 11.5, 12.6, T-16, T-13.7, 0.5),
    car_cannele(CAR_NC, 11.5, 12.6, H-11.7, H+12.3, 0.4), car_cannele(CAR_NC, 11.5, 12.6, H+13.9, H+16.2, 0.5)]));
// amortisseur de vibrations : masse en acier collée sur une bague de caoutchouc
module car_arbre_batteur() car_m(442, car_rev([[15.6,-19],[24.5,-19,1.6],[25.5,-13,2],[25.5,13,2],[24.5,19,1.6],[15.6,19]], 72, 4));
module car_batteur_gomme() car_m(442, car_rev([[12.25,-30],[14.6,-30,0.6],[14.6,-23,1.5],[17.6,-20.5,1],[17.6,-19.05],[15.55,-19.05],[15.55,19.05],[17.6,19.05],[17.6,20.5,1],[14.6,23,1.5],[14.6,30,0.6],[12.25,30]], 72, 3));

// ============================================================ JOINT TRIPODE CÔTÉ BOÎTE (galets : axe à 25,5 mm, Ø 33 × 11)
// demi-contour d'un chemin de roulement [distance radiale, demi-largeur], galet centré en 25,5
CAR_CH = [[16.4,15.4],[18,15.55],[20,16.2],[22.5,16.62],[25.5,16.72],[28.5,16.62],[31,16.2],[32.8,15.3],[33.9,13.6],[34.7,11],[35.4,7],[35.7,3]];
function car_chemin(d, z) = [for (k=[0:2]) each let(H=CAR_CH, n=len(H), a0=atan2(H[0][1],H[0][0]))
    concat([for (i=[0:n-1]) let(p=H[i]) car_pol(norm(p)+d, k*120-atan2(p[1],p[0]), z)], [for (i=[n-1:-1:0]) let(p=H[i]) car_pol(norm(p)+d, k*120+atan2(p[1],p[0]), z)],
        [for (i=[1:5]) car_pol(norm(H[0])+d, k*120+a0+(120-2*a0)*i/6, z)])];
function car_trilobe(R, w, z) = [for (p=car_chemin(0,0)) let(a=atan2(p[1],p[0]), f=abs(((a+420)%120)-60), s=f<26 ? 0 : pow(sin((f-26)/34*90),2)) car_pol(R-10*w*s, a, z)];
// entrée de la tulipe : le métal entre deux chemins est creusé en entonnoir
function car_creuse(d, z) = [for (p=car_chemin(d,z)) [p[0],p[1],z-0.55*max(0,36-norm([p[0],p[1]]))]];
function car_ligv(P, n=4) = let(m=len(P)) [for (i=[0:m-1]) each (i==0||i==m-1||P[i][1]<=0) ? [P[i][0]] : car_cong(P[i-1][0], P[i][0], P[i+1][0], P[i][1], n)];
module car_tulipe_tige() car_m(0, let(T=CAR_T) rfm_j([
    car_cannele(26, 12, 13.1, -52, -14),
    rfm_rev([[0,-54],[11,-54],[12,-52.8],[12,-13],[0,-13]], 48),
    rfm_rev([for (k=[0:7]) [12.6+0.9*cos(k*45), -47+0.9*sin(k*45)]], 60),                                   // jonc d'arrêt dans le planétaire
    rfm_rev(car_lig([[0,-15.5],[13,-15.5],[17.45,-12.6,0.6],[17.45,13,0.6],[16.2,16,2],[16.2,137,2],[17.45,139.5,0.5],[17.45,143.3],[16.6,143.3],[16.6,144.95],[17.45,144.95],[17.45,162],[21,162,0.5],[21,167,0.8],[18.6,170,3],[18.6,196],[0,196]], 4), 90)]));
// tulipe forgée : fond évasé, trois lobes, portée ronde du soufflet, chemins des galets
module car_tulipe() car_m(0, let(T=CAR_T) 
    rfm_loft(concat([car_trilobe(18.5,0,T-66)],
        [for (p=car_ligv([[[18.6,0,T-66],0],[[21,0,T-59],8],[[37.5,0.35,T-49],12],[[42.4,1,T-41],8],[[42.4,1,T+7],2],[[43.2,0.6,T+9.5],1],[[45,0,T+11.5],1],[[45,0,T+15.6],0.4],[[44,0,T+16.3],0.3],[[44,0,T+18.1],0.3],[[45,0,T+18.8],0.4],[[45,0,T+29],0.8],[[44,0,T+30],0]], 4)) car_trilobe(p[0],p[1],p[2])],
        [car_creuse(1.3,T+30), car_creuse(0,T+28.4), car_chemin(0,T-29), car_chemin(-1.5,T-33)])));
module car_tripode() car_m(CAR_T, rfm_j(concat(
    [car_rev([[13.8,-12,0.5],[16.5,-12,0.8],[19,-8.5,2.5],[19,8.5,2.5],[16.5,12,0.8],[13.8,12,0.5]], 72, 4), car_moyeu(CAR_NC, 11.5, 12.6, 14.4, -12, 12.05)],
    [for (k=[0:2]) rfm_t(car_rev([[0,15],[9.6,15],[9.6,32.6],[9,32.6],[9,33.4],[9.6,33.4],[9.6,34,0.5],[7,34.3],[5.5,33.6],[0,33.4]], 48), rfm_o([0,0,0], [cos(k*120),sin(k*120),0], [0,0,1]))])));
// galets bombés, aiguilles et rondelles d'arrêt
function car_sur_bras(m) = rfm_j([for (k=[0:2]) rfm_t(m, rfm_o([0,0,0], [cos(k*120),sin(k*120),0], [0,0,1]))]);
module car_galets() car_m(CAR_T, car_sur_bras(car_rev(concat([[12.1,20,0.4],[14.6,20,0.6]], [for (k=[-6:6]) [16.55-0.03*k*k*0.75, 25.5+k*0.88]], [[14.6,31,0.6],[12.1,31,0.4]]), 72, 3)));
module car_aiguilles() car_m(CAR_T, car_sur_bras(rfm_j(concat([for (i=[0:25]) car_tr(rfm_cyl([0,0,20.4],[0,0,30.9],1.17,8,0.25), car_pol(10.85,i*360/26,0))],
    [rfm_rev([[9.65,31.2],[13.4,31.2],[13.4,32],[9.65,32]],48), car_arret()]))));
function car_arret() = car_circlip(9.05, 1.9, 32.65, 0.7, 1, 12, 0, 0.9);
module car_circlip_tripode() car_m(CAR_T, car_circlip(10.9, 3.6, -13.6, 1.5, 1, 15, 60, 1.9));

// ============================================================ SOUFFLETS ET COLLIERS (g = 0 : grand collier, 1 : petit)
// plis coniques : n crêtes, rayons de crête rc et de creux rv (premier, dernier), pas p (premier, dernier), sens s
function car_plis(n, z0, s, rc, rv, p, c) = [for (i=[0:n-1]) let(t=i/(n-1), pas=p[0]+(p[1]-p[0])*t, z=z0+s*(i*p[0]+(p[1]-p[0])*i*(i-1)/2/(n-1))) each
    [[rv[0]+(rv[1]-rv[0])*t, z, c], [rc[0]+(rc[1]-rc[0])*t, z+s*pas*0.52, c]]];
module car_soufflet_roue() car_m(CAR_H, rfm_rev(car_peau(concat([[44.9,-7.3],[44.9,-8.6,0.4],[43.95,-9.2,0.3],[43.95,-17.8,0.3],[44.9,-18.4,0.4],[44.9,-22.5,1.5]],
    car_plis(6, -27.5, -1, [44.6,24.5], [34.5,17.2], [15,10.5], 1.1), [[15.6,-104.5,1.2],[14.9,-107.4,0.4],[14,-108.2,0.3],[14,-120.8,0.3],[14.9,-121.4,0.3],[14.9,-122.6]]), 1.5, 2), 90));
module car_collier_roue(g=0) car_m(CAR_H, rfm_j([g==0 ? car_collier(44.8, 7.6, -17.4, -60) : car_collier(14.85, 6.6, -118, -60)]));
module car_soufflet_boite() car_m(CAR_T, rfm_rev(car_peau(concat([[47.4,12.2],[47.4,13.4,0.8],[46.3,14.2,0.5],[46.3,24.8,0.5],[47.6,25.8,0.8],[47.6,31.5,3]],
    car_plis(4, 37, 1, [48,31.5], [37.5,22], [15.5,13], 3.2), [[17,95.5,3],[15.4,97,0.6],[14.3,98,0.5],[14.3,107.6,0.5],[15.4,108.4,0.5],[15.4,110]]), 2.2, 3), 90));
module car_collier_boite(g=0) car_m(CAR_T, rfm_j([g==0 ? car_collier(47.5, 8.6, 15.2, -60) : car_collier(15.5, 6.6, 99.5, -60)]));

// ============================================================ PALIER RELAIS (roulement 35 × 72 × 17, y = 145 à 162)
module car_palier_roulement() car_m(145, rfm_j([car_rev([[17.5,0,0.8],[22.6,0,0.4],[22.6,17,0.4],[17.5,17,0.8]], 90), car_rev([[31.4,0,0.4],[35.98,0,0.9],[35.98,17,0.9],[31.4,17,0.4]], 96)]));
module car_palier_joints() car_m(145, rfm_j([for (m=[0,1]) car_rev(let(z=function(d) m==0 ? d : 17-d) [[22.7,z(0.5)],[24,z(0.4)],[25,z(0.9)],[29,z(0.9)],[30,z(0.4)],[31.3,z(0.5)],[31.3,z(2.2)],[22.7,z(2.2)]], 90)]));
module car_palier_circlips() car_m(0, rfm_j([car_circlip(16.7, 4.2, 143.35, 1.55, 1, 11, 90, 2.1), car_circlip(37.3, 5, 143.35, 1.55, -1, 9, -90, 2.4)]));
CAR_PB = [-12, -90, -168];       // pattes de fixation (degrés locaux) : du côté du bloc-moteur, vers le haut
CAR_PR = 59;                      // rayon d'implantation des vis
module car_palier_support() car_y(0) difference() {
    union() {
        rfm(car_rev([[36.02,139.5,0.7],[41,139.5,1.2],[42.5,150,3],[42.5,167,1.6],[31.5,167,0.8],[31.5,162.2],[36.02,162.2],[36.02,144.95],[37.35,144.95],[37.35,143.3],[36.02,143.3]], 96));
        translate([0,0,151]) rfm(rfm_anneau([for (i=[0:143]) let(a=360*i/144, g=max([for (b=CAR_PB) let(d=abs((a-b+540)%360-180)) max(d<11 ? 1 : 0, exp(-pow(max(0,d-7)/14,2)))]), v=(a>192 && a<348) ? 5 : 0) (43.2+max(v,26.5*g))*[cos(a), sin(a)]], 39, 0, 9, 1.6));
        for (b=CAR_PB) rfm(car_tr(rfm_rev([[0,150],[10,150],[10.4,150.4],[10.4,162.6],[10,163],[0,163]], 48), car_pol(CAR_PR,b,0)));
        for (b=CAR_PB, e=[-12,12]) rotate(b+e) translate([41,-2,159]) rotate([0,90,0]) rotate(0) linear_extrude(height=17, scale=[0.35,1]) translate([-6.5,0]) square([7,4]);
    }
    for (b=CAR_PB) translate(car_pol(CAR_PR,b,140)) cylinder(r=5.4, h=40, $fn=36);
}
module car_palier_vis() car_m(0, rfm_j([for (b=CAR_PB) car_tr(rfm_t(car_vis(4.95, 34, 15, 8), [[1,0,0,0],[0,1,0,0],[0,0,1,163.05],[0,0,0,1]]), car_pol(CAR_PR,b,0))]));

// ============================================================ JOINT SPI DE SORTIE DE BOÎTE (ressort côté huile, vers -Y)
module car_joint_spi() car_m(0, car_rev(concat([[25.3,-10,0.3],[26,-10,0.4]], [for (i=[0:3]) each [[26.5,-8.6+i*2.2],[26.2,-7.5+i*2.2]]], [[26,0,0.6],[21,0,0.6],[19.4,0.9,0.4],[17.55,1.2,0.2],[18.3,-1,0.6],[18.6,-3,0.8],
    [17.5,-5.4,0.15],[18.6,-7.6,0.3],[19.9,-7.9,0.3],[20.2,-6.6,0.4],[19.7,-5.4,0.5],[20.4,-4.2,0.4],[20.4,-2.6,0.8],[25.3,-2.6,0.6]]), 96, 3));
module car_spi_ressort() car_m(0, rfm_loft([for (i=[0:215]) let(w = i%3==0 ? 1.0 : 0.72) [for (k=[0:7]) let(a=360*i/216, q=20.75+w*cos(k*45)) [q*cos(a), q*sin(a), -5.5-w*sin(k*45)]]], true));
module car_spi_armature() car_m(0, rfm_rev([[24.5,-9.4],[25.35,-9.4],[25.35,-2.65],[20.6,-2.65],[20.6,-3.3],[24.5,-3.3]], 90));

// ============================================================ ÉCROU À COLLERETTE ET RONDELLE
module car_ecrou() car_m(CAR_H, let(E=function(z,rm,b) [for (k=[0:71]) let(a=k*5) car_pol(min(rm, b ? 99 : 15/cos((a+30)%60-30)), a, z)], I=function(z) [for (k=[0:71]) car_pol(car_f(z,k*5)+0.13, k*5, z)])
    rfm_loft(concat([E(102.7,18.6,true), E(103.2,19.3,true), E(105,19.3,true), E(105.9,18.4,true), E(106.4,17.32,false), E(116.6,17.32,false), E(117.4,16.6,false), E(118.2,15.2,false), E(118.3,13.6,true), E(122.6,13.4,true), E(123,13,true), E(123,11.9,true)],
        [for (i=[0:50]) I(122.4-i*0.375)], [E(102.7,11.8,true)]), true));
module car_ecrou_rondelle() car_m(CAR_H, car_rev([[11.3,99,0.3],[21,99,0.5],[21,102.6,0.8],[11.3,102.6,0.3]], 72));
