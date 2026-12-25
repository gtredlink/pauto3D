// Thème REFROIDISSEMENT — circuit de refroidissement d'une berline compacte, moteur essence 4 cylindres transversal.
// Repère véhicule (common.scad) : X vers l'avant, Y vers la gauche, Z vers le haut, en mm.
// Moteur en contexte : celui de embiellage.scad et culasse.scad (entraxe 85, plan de culasse à 210,3), posé par rf_mot() :
//   distribution à droite (−Y), échappement vers l'avant (+X), vilebrequin à X 300, Z 352.
// Trajet du liquide :
//   radiateur (bas, à droite) -> durite inférieure -> coude d'entrée -> pompe -> bloc -> culasse -> boîtier de thermostat
//   -> thermostat ouvert : couvercle, durite supérieure, radiateur (haut, à gauche) ;
//   -> thermostat fermé : clapet de dérivation ouvert, durite et tube de dérivation, retour à l'aspiration de la pompe ;
//   -> en permanence : radiateur de chauffage, dont le retour rejoint le tube de dérivation.
//   Dégazage : haut de la boîte à eau droite -> vase ; le vase est relié à l'aspiration de la pompe.
// Ce fichier est inclus par climatisation.scad : modules préfixés rf_, variables préfixées RF_.
include <common.scad>
use <embiellage.scad>
use <culasse.scad>
use <bloc_embiellage.scad>

// ============================================================ OUTILS : durites balayées, faisceaux
function rf_unit(v) = v / vlen(v);
function rf_dedup(p) = [for (i=[0:len(p)-1]) if (i==0 || vlen(p[i]-p[i-1]) > 0.05) p[i]];
// polyligne -> chemin à congés (Bézier quadratique de rayon ~R à chaque sommet intérieur)
function rf_fillet(pts, R, n=8) = rf_dedup(concat([pts[0]],
    [for (i=[1:len(pts)-2]) let(
        a=pts[i-1], p=pts[i], b=pts[i+1],
        d1=rf_unit(p-a), d2=rf_unit(b-p),
        th = acos(max(-1, min(1, d1*d2))),
        t = min(R*tan(th/2), vlen(p-a)/2, vlen(b-p)/2),
        A = p - d1*t, B = p + d2*t)
      each (th < 1) ? [p] : [for (k=[0:n]) let(s=k/n) (1-s)*(1-s)*A + 2*s*(1-s)*p + s*s*B]],
    [pts[len(pts)-1]]));
function rf_perp(t) = rf_unit(cross(t, abs(t[2]) < 0.9 ? [0,0,1] : [1,0,0]));
// repère à transport parallèle : pas de vrille le long du tube
function rf_transport(T, i, n) = (i >= len(T)) ? [] :
    let(m = rf_unit(n - (n*T[i])*T[i])) concat([m], rf_transport(T, i+1, m));
function rf_tangents(P) = let(n=len(P)) [for (i=[0:n-1]) rf_unit(P[min(i+1,n-1)] - P[max(i-1,0)])];

// tube balayé le long d'un chemin, en un seul polyèdre (plein si ri = 0, creux sinon)
module rf_tube(path, r, ri=0, sides=24) {
    P = rf_dedup(path); n = len(P);
    T = rf_tangents(P);
    N = rf_transport(T, 0, rf_perp(T[0]));
    B = [for (i=[0:n-1]) cross(T[i], N[i])];
    ring = function(rr) [for (i=[0:n-1], j=[0:sides-1]) let(a=360*j/sides) P[i] + rr*(cos(a)*N[i] + sin(a)*B[i])];
    q = function(o, i, j) o + i*sides + (j % sides);
    side = [for (i=[0:n-2], j=[0:sides-1]) [q(0,i,j), q(0,i+1,j), q(0,i+1,j+1), q(0,i,j+1)]];
    if (ri <= 0) {
        polyhedron(points=concat(ring(r), [P[0], P[n-1]]),
            faces=concat(side,
                [for (j=[0:sides-1]) [n*sides, q(0,0,j), q(0,0,j+1)]],
                [for (j=[0:sides-1]) [n*sides+1, q(0,n-1,j+1), q(0,n-1,j)]]), convexity=6);
    } else {
        M = n*sides;
        polyhedron(points=concat(ring(r), ring(ri)),
            faces=concat(side,
                [for (i=[0:n-2], j=[0:sides-1]) [q(M,i,j), q(M,i,j+1), q(M,i+1,j+1), q(M,i+1,j)]],
                [for (j=[0:sides-1]) [q(0,0,j), q(0,0,j+1), q(M,0,j+1), q(M,0,j)]],
                [for (j=[0:sides-1]) [q(0,n-1,j), q(M,n-1,j), q(M,n-1,j+1), q(0,n-1,j+1)]]), convexity=6);
    }
}
// durite : chemin à congés de rayon 2,2 × r
module rf_durite(pts, r, ri, R=0) rf_tube(rf_fillet(pts, R > 0 ? R : 2.2*r), r, ri, sides=28);

// extrémités d'une durite : [point, direction vers l'extérieur] à `d` mm de chaque bout
function rf_bouts(pts, r, d) = let(P = rf_dedup(rf_fillet(pts, 2.2*r)), n=len(P),
    t0 = rf_unit(P[1]-P[0]), t1 = rf_unit(P[n-1]-P[n-2]))
    [[P[0] + t0*d, t0], [P[n-1] - t1*d, t1]];

// embout cannelé creux (raccord de durite) de p1 vers p2, bourrelet près de l'extrémité p2
module rf_embout(p1, p2, r, ri, bead=1.8) {
    L = vlen(p2-p1);
    between(p1, p2) rotate_extrude($fn=36)
        polygon([[ri,0],[r,0],[r,L-9],[r+bead,L-6],[r,L-4],[r,L],[ri,L]]);
}

// repère local (lx, ly, lz) -> monde (lz, lx, ly) : dessin 2D dans le plan YZ, extrusion selon +X
module rf_to_yz() multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();

// ailette ondulée entre deux tubes : bande en zigzag (épaisseur t mesurée perpendiculairement)
module rf_zigzag(y0, y1, z0, z1, s, t) {
    n = floor((y1-y0)/s); h = z1-z0; dv = t*sqrt(s*s+h*h)/s/2;
    c = [for (i=[0:n]) [y0+i*s, (i%2==0) ? z0+dv-0.05 : z1-dv+0.05]];
    polygon(concat([for (p=c) p+[0,dv]], [for (i=[n:-1:0]) c[i]-[0,dv]]));
}
// faisceau vu de face (largeur W, hauteur H, centré) : ailettes entre tubes plats au pas `pitch`
module rf_ailettes2d(W, H, pitch, tube, s, t=0.35) {
    nb = floor((H-tube)/pitch);
    for (k=[0:nb-1]) rf_zigzag(-W/2, W/2, -H/2+k*pitch+tube, -H/2+(k+1)*pitch, s, t);
}
module rf_tubes2d(W, H, pitch, tube, joue=6) {
    nb = floor((H-tube)/pitch);
    for (k=[1:nb-1]) translate([-W/2, -H/2+k*pitch]) square([W, tube]);
    translate([-W/2, -H/2+tube-joue]) square([W, joue]);              // joue inférieure
    translate([-W/2, -H/2+nb*pitch]) square([W, joue]);               // joue supérieure
}

// ============================================================ MAILLAGES : [points, faces], réunis sans calcul booléen
function rfm_aire(P) = let(n=len(P)) [for (i=0, s=0; i<=n; s = i<n ? s + P[i][0]*P[(i+1)%n][1] - P[(i+1)%n][0]*P[i][1] : s, i=i+1) if (i==n) s][0];
function rfm_inv(P) = [for (i=[len(P)-1:-1:0]) P[i]];
function rfm_ccw(P) = rfm_aire(P) < 0 ? rfm_inv(P) : P;
// nappe entre anneaux de même nombre de points, dans le sens direct vus de l'avant du trajet ; cyc : refermée sur elle-même
function rfm_loft(R, cyc=false) = let(n=len(R), k=len(R[0]), q=function(i,j) (i%n)*k + j%k)
    [[for (r=R) each r], concat(
        [for (i=[0:(cyc ? n-1 : n-2)], j=[0:k-1]) each [[q(i,j), q(i+1,j), q(i+1,j+1)], [q(i,j), q(i+1,j+1), q(i,j+1)]]],
        cyc ? [] : [[for (j=[0:k-1]) j], [for (j=[k-1:-1:0]) (n-1)*k+j]])];
function rfm_j(L) = [[for (m=L) each m[0]], [for (i=0, o=0; i<len(L); o=o+len(L[i][0]), i=i+1) each [for (f=L[i][1]) [for (v=f) v+o]]]];
function rfm_t(m, M) = [[for (v=m[0]) let(w=M*[v[0],v[1],v[2],1]) [w[0],w[1],w[2]]], m[1]];
function rfm_flip(m) = [m[0], [for (f=m[1]) rfm_inv(f)]];
module rfm(m) polyhedron(m[0], m[1], convexity=12);
// repère : origine p, +Z local vers d, +X local au plus près de x
function rfm_o(p, d, x=undef) = let(w=rf_unit(d), a = x==undef ? rf_perp(w) : x, u=rf_unit(a-(a*w)*w), v=cross(w,u))
    [[u[0],v[0],w[0],p[0]],[u[1],v[1],w[1],p[1]],[u[2],v[2],w[2],p[2]],[0,0,0,1]];
// révolution d'un profil fermé [rayon, z]
function rfm_rev(prof, n=48, a0=0, a1=360) = let(P=rfm_inv(rfm_ccw(prof)), c=(a1-a0>=360), m = c ? n-1 : n)
    rfm_loft([for (i=[0:m]) let(a=a0+(a1-a0)*i/n) [for (p=P) [p[0]*cos(a), p[0]*sin(a), p[1]]]], c);
// extrusion d'un contour, arêtes adoucies de b par homothétie locale (contours en étoile autour de l'origine)
function rfm_ext(P, z0, z1, b=0) = let(Q=rfm_ccw(P), f=function(d) [for (p=Q) p*(1-d/max(norm(p),0.01))])
    rfm_loft(b<=0 ? [for (z=[z0,z1]) [for (p=Q) [p[0],p[1],z]]] :
        [for (l=[[z0,b],[z0+b*0.3,b*0.3],[z0+b,0],[z1-b,0],[z1-b*0.3,b*0.3],[z1,b]]) [for (p=f(l[1])) [p[0],p[1],l[0]]]]);
// même bride, percée d'un trou de rayon ri
function rfm_anneau(P, ri, z0, z1, b) = let(Q=rfm_ccw(P), f=function(d,z) [for (p=Q) [p[0]*(1-d/norm(p)), p[1]*(1-d/norm(p)), z]], g=function(z) [for (p=Q) [p[0]*ri/norm(p), p[1]*ri/norm(p), z]])
    rfm_loft([f(b,z0), f(0,z0+b), f(0,z1-b), f(b*0.3,z1-b*0.3), f(b,z1), g(z1), g(z0)], true);
function rfm_rr(w, h, r, n=4, c=[0,0]) = [for (q=[0:3], k=[0:n]) let(a=90*(q+k/n), s=[(q==0||q==3)?1:-1, q<2?1:-1]) c + [s[0]*(w/2-r), s[1]*(h/2-r)] + r*[cos(a), sin(a)]];
// boîte w × h entre z0 et z1 : rayon r en plan, congés b0 en bas et b1 en haut
function rfm_box(w, h, z0, z1, r, b0=0.6, b1=0.6, n=4, m=3, c=[0,0]) = let(
    lv = concat([for (k=[0:m]) let(a=90*k/m) [z0+b0*(1-sin(a)), b0*(1-cos(a))]], [for (k=[m:-1:0]) let(a=90*k/m) [z1-b1*(1-sin(a)), b1*(1-cos(a))]]),
    L = [for (k=[0:m]) let(a=90*k/m) [z0+b0*(1-cos(a)), b0*(1-sin(a))]], H = [for (k=[m:-1:0]) let(a=90*k/m) [z1-b1*(1-cos(a)), b1*(1-sin(a))]])
    rfm_loft([for (l=concat(L,H)) [for (p=rfm_rr(w-2*l[1], h-2*l[1], max(r-l[1],0.05), n, c)) [p[0],p[1],l[0]]]]);
// contour lobé (bride) : rayon r0, oreilles de rayon rl aux angles A, demi-largeur angulaire w
function rfm_lobe(r0, rl, A, w=14, n=96) = [for (i=[0:n-1]) let(a=360*i/n, g=max([for (b=A) let(d=abs((a-b+540)%360-180)) exp(-pow(d/w,2)*1.0)])) (r0+(rl-r0)*g)*[cos(a), sin(a)]];
// plaque mince quelconque le long d'une ligne : largeur w suivant W, épaisseur t
function rfm_ruban(P, W, w, t) = let(T=rf_tangents(P), V=rf_unit(W)) rfm_loft([for (i=[0:len(P)-1]) let(N=rf_unit(cross(T[i],V)), U=cross(N,T[i]))
    [P[i]-U*w/2-N*t/2, P[i]+U*w/2-N*t/2, P[i]+U*w/2+N*t/2, P[i]-U*w/2+N*t/2]]);
// tube balayé, paroi ro - ri, lèvres adoucies ; ri = 0 : plein
function rfm_tube(P0, ro, ri=0, s=24, e=0.8) = let(P=rf_dedup(P0), n=len(P), T=rf_tangents(P), N=rf_transport(T,0,rf_perp(T[0])),
    A=function(i,r,d=0) [for (j=[0:s-1]) let(a=360*j/s) P[i] + T[i]*d + r*(cos(a)*N[i] + sin(a)*cross(T[i],N[i]))],
    ext=concat([A(0,ro-e)], [A(0,ro,e)], [for (i=[1:n-2]) A(i,ro)], [A(n-1,ro,-e)], [A(n-1,ro-e)]))
    ri<=0 ? rfm_loft(ext) : rfm_loft(concat(ext, [for (i=[n-1:-1:0]) A(i,ri)]), true);
function rfm_cyl(a, b, r, s=20, e=0.4) = rfm_tube([a, b], r, 0, s, e);
function rfm_helice(R0, R1, rw, tours, h, seg=22, s=8) = let(n=floor(tours*seg), P=[for (i=[0:n]) let(t=i/n, a=360*tours*t, R=R0+(R1-R0)*t,
    u=max(0,min(1,(t*tours-0.7)/(tours-1.4)))) [R*cos(a), R*sin(a), rw+(h-2*rw)*(0.04*t+0.96*u)]]) rfm_tube(P, rw, 0, s, 0.1);
// vis à embase : sous-tête en p, tige vers d ; s = surplat, h = hauteur de tête
function rfm_vis(p, d, r, l, s, h) = rfm_t(rfm_j([
    rfm_rev([[0,-0.1],[r,-0.1],[r,l*0.35],[r*0.93,l*0.38],[r*0.93,l-1],[r*0.7,l],[0,l]], 10),
    rfm_rev([[0,0],[s*0.76,0],[s*0.78,-0.5],[s*0.70,-1.5],[0,-1.6]], 18),
    rfm_rev([[0,-1.5],[s/sqrt(3),-1.5],[s/sqrt(3),-h+0.7],[s*0.5,-h],[s*0.3,-h],[s*0.27,-h+0.5],[0,-h+0.5]], 6)]), rfm_o(p, d));
// chemin à congés circulaires de rayon R (réduit si la place manque)
function rf_chemin(P0, R, da=8.5) = let(P=rf_dedup(P0)) rf_dedup(concat([P[0]], [for (i=[1:len(P)-2]) let(d1=rf_unit(P[i]-P[i-1]), d2=rf_unit(P[i+1]-P[i]),
    th=acos(max(-1,min(1,d1*d2))), t=min(R*tan(th/2), (i==1?0.95:0.48)*vlen(P[i]-P[i-1]), (i==len(P)-2?0.95:0.48)*vlen(P[i+1]-P[i])), r=t/tan(th/2),
    nn=rf_unit(d2-d1*(d1*d2)), C=P[i]-d1*t+nn*r, m=max(3,ceil(th/da))) each [for (k=[0:m]) let(b=th*k/m) C - nn*r*cos(b) + d1*r*sin(b)]], [P[len(P)-1]]));

// ============================================================ IMPLANTATION
RF_RX0 = 614;  RF_RD = 26;  RF_RXC = 627;  RF_RW = 600;  RF_RH = 400;  RF_RZC = 460;      // faisceau du radiateur
RF_TZ0 = 234;  RF_TZ1 = 686;  RF_TY = 325;                                                // boîtes à eau : bas, haut, axe
RF_PO = [418, -288, 462];                                                                 // pompe : centre de la face d'appui, axe −Y
RF_CO = [418, -208, 462];  RF_CU = [0.5, 0, -0.8660254];                                  // coude d'entrée : centre, sens du piquage de radiateur
RF_BO = [266, 164];                                                                       // boîtier : axe vertical du thermostat (x, y)
RF_VC = [295, -500];                                                                      // vase : centre (x, y)
RF_HC = [-330, 60, 470];                                                                  // radiateur de chauffage : centre du faisceau
module rf_mot() translate([300,-75,352]) rotate(90) children();                           // repère moteur -> véhicule
RF_MP = rfm_o(RF_PO, [0,-1,0], [1,0,0]);                                                  // pompe : x local = +X, y local = +Z, z local = −Y
RF_MF = rfm_o([0,0,RF_RZC], [1,0,0], [0,1,0]);                                            // ventilateur : z local = X
RF_MB = [[1,0,0,RF_BO[0]],[0,1,0,RF_BO[1]],[0,0,1,0],[0,0,0,1]];

// piquages : [pied, sens, longueur, rayon extérieur = intérieur de durite, rayon intérieur, longueur couverte par la durite]
RF_S_COUV = [[284,164,666], [ 1,0,0], 54, 17, 14, 30];      RF_S_RADE = [[612, RF_TY,630], [-1,0,0], 52, 17, 14, 30];
RF_S_COUD = [RF_CO+12*RF_CU, RF_CU,   58, 19, 16, 30];      RF_S_RADS = [[612,-RF_TY,292], [-1,0,0], 54, 19, 16, 30];
RF_S_DERB = [[282,164,568], [ 1,0,0], 36, 10, 7.5, 22];     RF_S_DERT = [[418,164,470], [0,0,1], 36, 10, 8, 22];
RF_S_CHAB = [[236,164,606], [-1,0,0], 32, 8, 5.8, 20];      RF_S_CHAR = [[-136,155,505], [1,0,0], 34, 8, 6.4, 20];
RF_S_CHRT = [[418,188,462], [0,1,0],  32, 8, 6.4, 20];      RF_S_CHRR = [[-136,155,435], [1,0,0], 34, 8, 6.4, 20];
RF_S_DEGR = [[612,-RF_TY,668], [-1,0,0], 30, 4.2, 2.6, 17]; RF_S_DEGV = [[366,-500,728], [1,0,0], 28, 4.2, 2.6, 17];
RF_S_VASV = [[330,-478,622], [0,0,-1], 32, 5.2, 3.4, 17];   RF_S_VASC = [RF_CO+[0,0,14], [0,0,1], 30, 5.2, 3.4, 17];
function rf_s(S, d) = S[0] + S[1]*(S[2]+d);                                                // point sur l'axe, à d mm du bout du piquage
// durites : départ et arrivée dans l'axe des piquages par construction ; a, b = longueur droite après chaque bout
function rf_h(A, a, m, b, B, R) = concat([rf_s(A,-A[5])], rf_chemin(concat([rf_s(A,2), rf_s(A,a)], m, [rf_s(B,b), rf_s(B,2)]), R), [rf_s(B,-B[5])]);   // droit sur tout l'emmanchement
RF_H_SUP = rf_h(RF_S_COUV, 124, [], 46, RF_S_RADE, 62);
RF_H_INF = rf_h(RF_S_COUD, 62, [], 52, RF_S_RADS, 52);
RF_H_DER = rf_h(RF_S_DERB, 100, [], 62, RF_S_DERT, 46);                                     // les deux bouts se rejoignent au même sommet
RF_H_CHA = rf_h(RF_S_CHAB, 60, [], 70, RF_S_CHAR, 90);
RF_H_CHR = rf_h(RF_S_CHRR, 78, [[130,258,448]], 44, RF_S_CHRT, 80);
RF_H_DEG = rf_h(RF_S_DEGR, 30, [], 46, RF_S_DEGV, 40);
RF_H_VAS = rf_h(RF_S_VASV, 40, [], 38, RF_S_VASC, 34);

// piquage : bourrelet près du bout, butée de durite, pied évasé
function rf_piq(S, butee=true, n=36) = let(L=S[2], r=S[3], ri=S[4], b=L-S[5]-0.6, k=min(0.5, r*0.05)) rfm_t(rfm_j(concat([
    rfm_rev([[ri,0],[r+3,0],[r+1.2,1.1],[r+0.3,2.4],[r,4],[r,L-8],[r+k,L-6],[r+k,L-5],[r,L-3.4],[r-0.8,L],[ri+0.5,L],[ri,L-0.6]], n)],
    butee ? [rfm_rev([[r-0.5,b-2],[r+2,b-2],[r+2.4,b-1.6],[r+2.4,b-0.4],[r+2,b],[r-0.5,b]], n)] : [])), rfm_o(S[0], S[1]));

// ============================================================ RADIATEUR
module rf_radiateur_ailettes()
    translate([RF_RX0+1, 0, RF_RZC]) rf_to_yz() linear_extrude(height=RF_RD-2) rf_ailettes2d(RF_RW, RF_RH, 10, 1.8, 3.6, 0.3);
// tubes plats à bords ronds et joues en U
module rf_radiateur_tubes() rfm(rfm_j(concat(
    [for (k=[1:39]) let(z=RF_RZC-RF_RH/2+10*k+0.9) rfm_loft([for (y=[RF_RW/2+3,-RF_RW/2-3]) [for (p=rfm_rr(RF_RD,1.9,0.94,3)) [RF_RXC+p[0], y, z+p[1]]]])],
    [for (s=[-1,1]) let(z=RF_RZC+s*(RF_RH/2+1.5), P=[[-14.5,-1.5],[14.5,-1.5],[14.5,8],[13.1,8],[13.1,-0.1],[-13.1,-0.1],[-13.1,8],[-14.5,8]],
        Q = s>0 ? P : [for (i=[7:-1:0]) [P[i][0],-P[i][1]]]) rfm_loft([for (y=[RF_RW/2+1,-RF_RW/2-1]) [for (p=Q) [RF_RXC+p[0], y, z+p[1]]]])])));
// section de boîte à eau (x, distance au faisceau), rétrécie de d
function rf_sec(d) = let(w=16.5-d, h=40-d, r=max(12-d,2)) concat([[-w,2],[-w,h-r]], [for (k=[1:5]) [-w+r*(1-cos(18*k)), h-r+r*sin(18*k)]], [for (k=[4:-1:0]) [w-r*(1-cos(18*k)), h-r+r*sin(18*k)]], [[w,2]]);
function rf_yb(s, P, z) = let(Q = s>0 ? P : rfm_inv(P)) [for (p=Q) [RF_RXC+p[0], s*(305+p[1]), z]];
module rf_radiateur_boite(s) rfm(rfm_j(concat([
    rfm_loft([for (k=concat([for (i=[0:4]) [RF_TZ0+5+9*(1-cos(i*22.5)), 9*(1-sin(i*22.5))]], [for (i=[4:-1:0]) [RF_TZ1-5-9*(1-cos(i*22.5)), 9*(1-sin(i*22.5))]]))
        rf_yb(s, rfm_inv(rf_sec(k[1])), k[0])]),
    rfm_t(rfm_box(41, RF_TZ1-RF_TZ0, 0.2, 6.5, 5, 0.5, 1.2), rfm_o([RF_RXC, s*305, RF_RZC], [0,s,0], [1,0,0]))],                    // talon serti
    [for (z=[RF_TZ0+24:18:RF_TZ1-20]) rfm_loft([for (k=[[-1.1,0],[-0.8,-1.9],[0.8,-1.9],[1.1,0]]) rf_yb(s, rfm_inv(rf_sec(k[1])), z+k[0])])],   // nervures
    [for (z=[-120,120]) rfm_t(rfm_rev([[2.5,0],[4.6,0],[5,0.6],[5.6,9],[2.5,9]], 20), rfm_o([603.5, s*317, RF_RZC+z], [1,0,0]))],
    [for (x=[-8,8]) rfm_t(rfm_box(1.8, RF_TZ1-RF_TZ0-44, 38, 41.6, 0.6, 0.2, 0.6, 2), rfm_o([RF_RXC+x, s*305, RF_RZC], [0,s,0], [1,0,0]))],
    [for (z=[[RF_TZ1-7,1],[RF_TZ0+7,-1]]) rfm_t(rfm_rev([[0,0],[8,0],[7.6,3],[5.6,4.5],[5.2,6],[5.2,20],[4.4,21.5],[0,21.5]], 24), rfm_o([RF_RXC, s*RF_TY, z[0]], [0,0,z[1]]))],
    s > 0 ? [rf_piq(RF_S_RADE, true, 44), for (a=[0:45:315]) rfm_t(rfm_box(1.8, 10, 0, 9, 0.5, 0.1, 3, 2, 3, [0,17.5]), rfm_o(RF_S_RADE[0]-[0,0,0], [-1,0,0], [0,cos(a),sin(a)]))]
          : [rf_piq(RF_S_RADS, true, 44), rf_piq(RF_S_DEGR, false, 20), for (a=[0:45:315]) rfm_t(rfm_box(1.8, 10, 0, 9, 0.5, 0.1, 3, 2, 3, [0,19.5]), rfm_o(RF_S_RADS[0], [-1,0,0], [0,cos(a),sin(a)]))])));
// collecteurs en aluminium, griffes rabattues sur le talon des boîtes
module rf_radiateur_collecteurs() rfm(rfm_j(concat(
    [for (s=[-1,1]) rfm_t(rfm_box(45.4, RF_TZ1-RF_TZ0+4, -5, 0.1, 6, 1.5, 0.3), rfm_o([RF_RXC, s*305, RF_RZC], [0,s,0], [1,0,0]))],
    [for (s=[-1,1], e=[-1,1], z=[RF_TZ0+9:13:RF_TZ1-6]) let(P=[[21.4,-1],[22.6,-1],[22.6,6.6],[21.9,7.7],[17.4,7.9],[17.4,6.9],[21.1,6.5],[21.4,6]], Q=[for (p=P) [e*p[0],p[1]]])
        rfm_loft([for (d=[-4.2,4.2]) let(R=rf_yb(1, Q, z+d)) s*e>0 ? [for (p=R) [p[0],s*p[1],p[2]]] : rfm_inv([for (p=R) [p[0],s*p[1],p[2]]])])])));
module rf_radiateur_bouchon_vidange() rfm(rfm_t(rfm_j([
    rfm_rev([[0,0],[8,0],[8,5],[10.5,5.2],[11,6],[11,9],[10.2,10],[0,10]], 32), rfm_box(3.2, 19, 9, 18, 1.2, 0.2, 1.4)]), rfm_o([RF_RXC-16.4, -RF_TY, RF_TZ0+22], [-1,0,0], [0,0.7,0.7])));
module rf_radiateur_silentblocs() rfm(rfm_j([for (s=[-1,1], z=[[RF_TZ1-1.5,1],[RF_TZ0+1.5,-1]])
    rfm_t(rfm_rev([[5.3,0],[13,0],[14,1],[14,4],[13.4,5],[10,5.4],[9.4,6.4],[9.4,8.6],[10,9.6],[12.4,10],[12.8,11],[12,15],[11,16],[6,16],[5.3,15]], 28), rfm_o([RF_RXC, s*RF_TY, z[0]], [0,0,z[1]]))]));

// ============================================================ MOTOVENTILATEUR
RF_FN = 144;  RF_FR = 184;                                                                 // rayon intérieur de la virole
function rf_rect(a, w, h, r) = let(c=abs(cos(a)), s=abs(sin(a)), t=min(w/max(c,1e-6), h/max(s,1e-6)), p=[t*c, t*s], q=[w-r,h-r])   // rectangle arrondi en polaire
    (p[0]>q[0] && p[1]>q[1]) ? let(b=c*q[0]+s*q[1], d=b*b-(q*q)+r*r) b+sqrt(max(d,0)) : t;
module rf_ventilateur_buse() rfm(rfm_t(rfm_j(concat(
    // entonnoir mince : bord plaqué sur le radiateur, plateau, virole à lèvre roulée
    [rfm_loft([for (i=[0:RF_FN-1]) let(a=360*i/RF_FN, A=rf_rect(a,292,197,24), B=rf_rect(a,289.5,194.5,22), C=max(rf_rect(a,284,189.6,18),RF_FR+4.4),
        P=[[A,612.5],[A,601],[A-1.5,597],[C,594.5],[(C+RF_FR)/2+1,592.5],[RF_FR+4,590],[RF_FR+1.5,586],[RF_FR+2.4,540],[RF_FR+4.4,537],[RF_FR+4,535.6],[RF_FR+1.4,536],[RF_FR,539],
           [RF_FR,587],[RF_FR+1.6,592.2],[RF_FR+3.4,594],[(C+RF_FR)/2+1,595],[C,596.8],[B-0.8,599],[B,602],[B,612.5]])
        [for (p=P) [p[0]*cos(a), p[0]*sin(a), p[1]]]], true)],
    // nervures rayonnantes et bras profilés
    [for (a=[27,34,41,139,146,153,207,214,221,319,326,333]) let(r1=rf_rect(a,287,192.5,20)) rfm_loft([for (y=[1,-1])
        let(Q=[for (p=[[RF_FR+1,578],[RF_FR+6,577.4],[r1-3,590.5],[r1,592],[r1,598],[RF_FR+1,593]]) [p[0]*cos(a)-y*sin(a), p[0]*sin(a)+y*cos(a), p[1]]]) Q])],
    [for (z=[546,560,574]) rfm_rev([[RF_FR+1,z-0.8],[RF_FR+4.6,z-0.6],[RF_FR+4.6,z+0.6],[RF_FR+1,z+0.8]], RF_FN)],
    [for (k=[0:6]) rfm_ruban([for (i=[0:9]) let(r=52+(RF_FR-50)*i/9, a=k*360/7+90+20*pow(i/9,1.4)) [r*cos(a), r*sin(a), 545.5+2*sin(i*20)]], [0,0,1], 12, k==0 ? 7 : 2.6)],
    [rfm_rev([[49,538],[52.5,538],[53.4,539],[53.4,552],[52.5,553],[49,553]], 72)],
    // pattes de fixation sur les boîtes à eau
    [for (s=[-1,1], y=[-120,120]) rfm_box(35, 22, 600.6, 603.4, 5, 0.4, 0.4, 4, 2, [s*307,y])])), RF_MF));
module rf_ventilateur_vis() rfm(rfm_j([for (s=[-1,1], y=[-120,120]) rfm_vis([600.55, s*317, RF_RZC+y], [1,0,0], 2.4, 9, 7, 5)]));
// pale : profil d'aile vrillé (calage 40° au pied, 19° en bout), en faucille
function rf_aile(r, k) = let(t=(r-46)/(RF_FR-3-46), c=42+26*t, b=40-21*t, f=k*360/7+26*pow(t,1.5), cam=0.075*c, m=8,
    U=concat([for (i=[0:m]) [0.5-i/m, 1]], [for (i=[1:m-1]) [-0.5+i/m, -1]]))
    [for (u=U) let(x=u[0]*c, e=cam*(1-4*u[0]*u[0]) + u[1]*(0.35+1.15*sqrt(max(0,0.25-u[0]*u[0]))*2*(0.8-0.5*u[0])*0.9), s=x*cos(b)-e*sin(b), z=x*sin(b)+e*cos(b), a=f+s/r*180/PI) [r*cos(a), r*sin(a), 571+z]];
module rf_ventilateur_helice() rfm(rfm_t(rfm_j(concat(
    [for (k=[0:6]) rfm_loft([for (i=[0:11]) rf_aile(46+(RF_FR-2.6-46)*i/11, k)])],
    [rfm_rev([[RF_FR-3.4,560],[RF_FR-1.6,560],[RF_FR-1.4,583],[RF_FR-4,585],[RF_FR-4.6,584],[RF_FR-3.4,582]], RF_FN),
     rfm_rev([[0,585],[8,585],[10,583.6],[17,583.6],[20,586],[38,586],[43,584.6],[46.4,581],[47.6,576],[48,556],[45.6,556],[45,574],[42,581],[0,581]], 72)],
    [for (k=[0:20]) rfm_t(rfm_box(18, 1.6, 584, 587, 0.6, 0.1, 0.7, 2, 2, [30,0]), rfm_o([0,0,0],[0,0,1],[cos(k*360/21),sin(k*360/21),0]))])), RF_MF));
module rf_ventilateur_moteur() rfm(rfm_t(rfm_j(concat(
    [rfm_rev([[0,506],[12,506],[13,504],[17,504],[18,506.5],[34,507.5],[40,509.5],[43,513],[43.6,517],[43.6,534],[47,535],[49.2,536],[49.2,540],[44,541],[42,553],[38,555],[7,555],[6.4,557],[5,580],[0,580]], 72)],
    [for (k=[0:17]) rfm_t(rfm_box(19, 1.8, 504.6, 510, 0.6, 0.6, 0.1, 2, 2, [28,0]), rfm_o([0,0,0],[0,0,1],[cos(k*20),sin(k*20),0]))],
    [for (k=[0:11]) rfm_t(rfm_box(2.4, 1.8, 514, 535, 0.4, 0.4, 0.1, 2, 2, [44.2,0]), rfm_o([0,0,0],[0,0,1],[cos(k*30),sin(k*30),0]))],
    [for (k=[0:2]) rfm_vis([51*cos(k*120+30), 51*sin(k*120+30), 537.6], [0,0,1], 2, 8, 6, 4)])), RF_MF));
// faisceau du moteur : gaine le long du bras large, connecteur sur la virole
RF_FC = [for (i=[0:9]) let(r=40+(RF_FR+8-40)*i/9, a=90+20*pow(max(0,(r-52)/(RF_FR-50)),1.4)) [ (i==0?530:533.5), r*cos(a), RF_RZC+r*sin(a)]];
module rf_ventilateur_cable() rfm(rfm_j([rfm_tube(RF_FC, 3.4, 0, 14), for (i=[1:8]) rfm_t(rfm_rev([[3,-0.8],[4.3,-0.8],[4.3,0.8],[3,0.8]],14), rfm_o(RF_FC[i], RF_FC[i+1]-RF_FC[i-1])),
    rfm_t(rfm_j([rfm_box(20,15,-3,20,2.5,1,1.5), rfm_box(22.4,17.4,4,7,3), rfm_box(7,4,8,19,1,0.6,0.6,3,2,[0,8.6])]), rfm_o(RF_FC[9], RF_FC[9]-RF_FC[8], [0,1,0]))]));

// ============================================================ POMPE À EAU (cartouche ; la volute est dans le bloc)
RF_PV = [for (a=[18:72:360]) 37*[cos(a), sin(a)]];
module rf_pompe_bride() multmatrix(RF_MP) linear_extrude(height=7, convexity=6) difference() {
    offset(r=-5, $fn=24) offset(r=5, $fn=32) { circle(35, $fn=72); for (p=RF_PV) translate(p) circle(7.5, $fn=28); }
    for (p=RF_PV) translate(p) circle(3.3, $fn=16);
    circle(9, $fn=24);
}
module rf_pompe_corps() rfm(rfm_t(rfm_j(concat(
    [rfm_rev([[7.8,-2],[30,-2],[31,-1],[31,3],[33.2,6.8],[31.6,9],[27,10.5],[22,13],[19.4,17],[18.6,21],[17.4,32],[16.6,33],[12,33],[7.8,32]], 64)],
    [for (a=[54:72:360]) rfm_loft([for (x=[17,24,31]) let(h = x<20 ? 25 : x<28 ? 15 : 9.5) [for (p=[[-1.4,6],[1.4,6],[0.9,h],[-0.9,h]]) let(q=[x*cos(a)-p[0]*sin(a), x*sin(a)+p[0]*cos(a)]) [q[0],q[1],p[1]]]])],
    [])), RF_MP));
module rf_pompe_poulie() rfm(rfm_t(rfm_j([rfm_rev(concat([[7,39.4],[15,39.4],[17,40.6],[34,40.6],[38,41.2],[41.4,43]], [[44.6,41.2]], [for (i=[0:12]) [(i%2==0) ? 44.8 : 42.6, 42.4+i*1.78]], [[44.6,65],[41,65.4],[40.2,64.6],[40.2,46],[38,43.6],[34,42.8],[16.6,42.8],[14,42],[7.05,42]]), 80), for (a=[90,210,330]) rfm_vis([15*cos(a), 15*sin(a), 42.1], [0,0,-1], 2.6, 12, 8, 5.6)]), RF_MP));
module rf_pompe_axe() rfm(rfm_t(rfm_j(concat([rfm_rev([[0,-20],[5.6,-20],[6,-19.4],[6,30],[7.6,31],[7.6,34],[21,34.6],[22,35.4],[22,38.4],[21,39.3],[7.2,39.4],[7,44],[6,45],[0,45]], 48)],
    [])), RF_MP));
// turbine ouverte, 7 aubes couchées vers l'arrière ; l'œil regarde le coude d'entrée
module rf_pompe_turbine() rfm(rfm_t(rfm_j(concat([rfm_rev([[5.8,-19],[9,-19],[10,-17],[12,-9],[16,-6.6],[29,-5.4],[29.6,-4.8],[29.6,-3.6],[29,-3],[5.8,-3]], 56)],
    [for (k=[0:6]) rfm_loft([for (z=[-5,-8,-17.6]) let(P=[for (i=[0:8]) let(r=9.5+(z<-17 ? 18 : 19.4)*i/8, a=k*360/7-46*pow(i/8,0.8)) [r,a]])
        rfm_inv(concat([for (q=P) [q[0]*cos(q[1]), q[0]*sin(q[1]), z]], [for (i=[8:-1:0]) let(q=P[i], e=(1.7-0.08*i)/q[0]*57.3) [q[0]*cos(q[1]+e), q[0]*sin(q[1]+e), z]]))])])), RF_MP));
// hybride : moteur électrique étanche à la place de la poulie, prise à trois voies sur le côté
module rf_pompe_moteur() rfm(rfm_t(rfm_j(concat([rfm_rev([[18,22],[33,22],[34,23],[34,27],[31,28.4],[31,66],[29.5,69.5],[24,71],[0,71],[0,68.6],[23,68.6],[28.4,65],[28.4,25.4],[18,25.4]], 72)],
    [for (a=[20:40:340]) rfm_loft([for (z=[31,63]) [for (p=[[-1,30.4],[1,30.4],[0.7,33.6],[-0.7,33.6]]) [p[1]*cos(a)-p[0]*sin(a), p[1]*sin(a)+p[0]*cos(a), z]]])],
    [for (a=[60,180,300]) rfm_vis([26.5*cos(a), 26.5*sin(a), 70], [0,0,-1], 2, 8, 6, 3)])), RF_MP));
module rf_pompe_prise() multmatrix(RF_MP) translate([29.5,0,56]) rotate([0,90,0]) difference() {
    union() { linear_extrude(height=5) offset(r=2, $fn=16) square([15,25], center=true); translate([0,0,4.9]) linear_extrude(height=14) offset(r=2, $fn=16) square([10,20], center=true); translate([-7.6,0,14]) cube([3,7,5], center=true); }
    translate([0,0,8]) linear_extrude(height=12) offset(r=1.2, $fn=16) square([8.6,18.6], center=true);
}
module rf_pompe_joint() multmatrix(RF_MP) translate([0,0,-0.8]) linear_extrude(height=0.8, convexity=6) difference() {
    offset(r=-5, $fn=24) offset(r=5, $fn=32) { circle(34.6, $fn=72); for (p=RF_PV) translate(p) circle(7.2, $fn=28); }
    for (p=RF_PV) translate(p) circle(3.4, $fn=16);
    circle(31.4, $fn=72);
}
module rf_pompe_vis() rfm(rfm_t(rfm_j([for (p=RF_PV) rfm_vis([p[0],p[1],7.02], [0,0,-1], 3, 22, 8, 7)]), RF_MP));

// ============================================================ CONDUITE D'EAU : coude d'entrée de pompe et tube de dérivation
RF_MC = rfm_o([RF_CO[0],-236,RF_CO[2]], [0,1,0], [1,0,0]);                                 // x local = +X, y local = −Z
module rf_conduite_coude() rfm(rfm_j([
    rfm_t(rfm_anneau(rfm_lobe(26, 41, [-22,158], 17), 16, 0.02, 7, 0.8), RF_MC),
    rfm_t(rfm_rev([[15.9,0.6],[21,0.6],[22,5],[20.6,7],[20,9],[20,34],[19,39],[16.8,42],[16,44],[16,53],[15.4,54],[11.05,54],[11.05,42],[14,38],[16,34]], 48), RF_MC),
    rf_piq(RF_S_COUD, true, 44), rf_piq(RF_S_VASC, false, 20),
    rfm_t(rfm_rev([[14,-3],[22.2,-3],[21,1],[19.6,4],[14,4]], 40), rfm_o(RF_S_COUD[0], RF_S_COUD[1]))]));
module rf_conduite_coude_vis() rfm(rfm_t(rfm_j([for (a=[-22,158]) rfm_vis([35*cos(a),35*sin(a),7.04], [0,0,-1], 3, 20, 8, 7)]), RF_MC));
module rf_conduite_joint() rfm(rfm_t(rfm_rev([for (i=[0:9]) [24+1.3*cos(i*36), 1.35+1.3*sin(i*36)]], 48), RF_MC));
module rf_conduite_tube() rfm(rfm_j([
    rfm_t(rfm_rev([[9.6,0],[11,0],[11,366],[10.2,370],[8.3,375],[8,377],[8,408],[8.7,409.5],[8.7,411],[8,412.4],[6.4,412.4],[6.4,376],[9.6,366]], 32), rfm_o([RF_CO[0],-192,RF_CO[2]], [0,1,0])),
    rfm_t(rfm_rev([[10.8,6],[12.9,6.4],[12.9,8.6],[10.8,9]], 32), rfm_o([RF_CO[0],-192,RF_CO[2]], [0,1,0])),
    rf_piq(RF_S_DERT, false, 28),
    // pattes soudées, vissées sur le flanc du bloc
    for (y=[-60,45]) rfm_ruban(rf_chemin([[409,y,472.5],[380,y,472.5],[371.4,y,480],[371.4,y,510]], 5, 15), [0,1,0], 20, 2.2),
    for (y=[-60,45]) rfm_t(rfm_rev([[10.8,-10],[12.8,-10],[12.8,10],[10.8,10]], 20, 60, 240), rfm_o([RF_CO[0],y,RF_CO[2]], [0,1,0], [1,0,0]))]));
module rf_conduite_tube_vis() rfm(rfm_j([for (y=[-60,45]) rfm_vis([372.55,y,499], [-1,0,0], 3, 11, 8, 7)]));

// ============================================================ BOÎTIER DE THERMOSTAT (axe vertical) ET COUVERCLE
RF_BV = [for (a=[60,180,300]) [38*cos(a), 38*sin(a)]];
module rf_b() translate([RF_BO[0],RF_BO[1],0]) children();
module rf_boitier_thermostat() difference() {
    union() {
        rf_b() {
            rotate_extrude($fn=56) polygon([[0,556],[12,556],[14,558],[14.6,580],[24,581],[28,584],[29,589],[29,626],[31,634],[32.5,638],[32.5,645],[0,645]]);
            translate([0,0,637]) linear_extrude(height=8) offset(r=-6, $fn=24) offset(r=6, $fn=24) { circle(32.5, $fn=56); for (p=RF_BV) translate(p) circle(7.5, $fn=24); }
            for (p=RF_BV) translate([p[0]*0.96,p[1]*0.96,618]) cylinder(r1=3, r2=6.4, h=20, $fn=20);
            translate([14,0,612]) rotate([0,90,0]) cylinder(r1=11, r2=9.5, h=24, $fn=28);                 // bossage de sonde
        }
        translate([266,119.05,622.3]) rotate([-90,0,0]) linear_extrude(height=8) offset(r=-8, $fn=24) offset(r=8, $fn=24) { circle(23, $fn=48); for (s=[-1,1]) translate([s*33,0]) circle(8, $fn=24); }
        translate([266,124,622.3]) rotate([-90,0,0]) cylinder(r1=22, r2=19.5, h=24, $fn=40);
        translate([286,164,568]) rotate([0,-90,0]) cylinder(r=11.5, h=20, $fn=28);
        translate([238,164,606]) rotate([0,90,0]) cylinder(r=10, h=10, $fn=28);
    }
    rf_b() rotate_extrude($fn=56) polygon([[0,559],[11,559],[11,585],[25.4,586],[25.4,639],[29.8,640],[29.8,650],[0,650]]);
    translate([266,118,622.3]) rotate([-90,0,0]) cylinder(r=17, h=30, $fn=40);
    translate([266,164,568]) rotate([0,90,0]) cylinder(r=7.5, h=30, $fn=24);
    translate([266,164,606]) rotate([0,-90,0]) cylinder(r=5.8, h=40, $fn=24);
    translate([286,164,612]) rotate([0,90,0]) cylinder(r=6.05, h=30, $fn=24);
    rf_b() for (p=RF_BV) translate([p[0],p[1],622]) cylinder(r=3.05, h=30, $fn=14);
}
module rf_boitier_piquages() rfm(rfm_j([rf_piq(RF_S_DERB, false, 32), rf_piq(RF_S_CHAB, false, 28)]));
module rf_boitier_vis_culasse() rfm(rfm_j([for (s=[-1,1]) rfm_vis([266+s*33,127.1,622.3], [0,-1,0], 3, 24, 8, 7)]));
module rf_boitier_couvercle() rfm(rfm_j(concat([rfm_t(rfm_j(concat(
    [rfm_anneau(rfm_lobe(32.5, 46, [60,180,300], 13), 26.4, 645.05, 652, 1),
     rfm_rev([[26.2,650],[30.5,650],[30,652.6],[29,655],[28.6,668],[27,675],[23,680.5],[16,684],[8,685],[0,685.2],[0,682],[8,682],[15,681],[21,678],[24.6,673.6],[26.2,667]], 56),
     rfm_rev([[0,680],[8,680],[7.6,690],[6.8,691],[0,691]], 28)],
    [for (a=[95,130,230,265]) rfm_loft([for (z=[651,670,682]) let(r = z<660 ? 31.6 : z<675 ? 29.8 : 19) [for (p=[[r-4,-1],[r,-1],[r,1],[r-4,1]]) [p[0]*cos(a)-p[1]*sin(a), p[0]*sin(a)+p[1]*cos(a), z]]])])), RF_MB)],
    [rf_piq(RF_S_COUV, true, 44), rfm_tube([[291.6,164,666],[300,164,666]], 17.2, 14, 40, 0.1)],
    [for (s=[-1,1]) let(m=rfm_loft([for (x=[288,304]) [for (p=[[-0.9,14],[0.9,14],[0.9,x<300?22:17.4],[-0.9,x<300?22:17.4]]) [x, 164+s*p[1], 666+s*p[0]]]])) rfm_flip(m)])));
module rf_boitier_purge() rfm(rfm_t(rfm_j([rfm_rev([[0,690],[3,690],[3,691],[5.4,691.1],[5.4,692.6],[0,692.7]],20), rfm_rev([[0,692],[4.6,692],[4.6,696],[3.8,696.8],[0,696.8]],6)]), RF_MB));
module rf_boitier_vis() rfm(rfm_t(rfm_j([for (p=RF_BV) rfm_vis([p[0],p[1],652.05], [0,0,-1], 3, 24, 8, 7)]), RF_MB));

// ---------- thermostat à cire à double effet (clapet principal en haut, clapet de dérivation en bas), dessiné fermé
// embase, siège et pont : la pointe du piston pousse sur le pont
module rf_thermostat_embase() rfm(rfm_t(rfm_j([
    rfm_rev([[16.8,640.4],[17.8,640],[19.4,642.6],[21,643.2],[26.6,643.2],[27,643.7],[26.6,644.2],[20.6,644.2],[18.6,643.6]], 56),
    rfm_ruban(rf_chemin([[-19.5,0,643.6],[-14,0,661.5],[14,0,661.5],[19.5,0,643.6]], 5, 15), [0,1,0], 8, 1.3),
    rfm_rev([[0,658.6],[3.4,658.6],[4,660],[4,662.4],[3,663.4],[0,663.6]], 24)]), RF_MB));
module rf_thermostat_joint() rfm(rfm_t(rfm_rev([[25,642.6],[26.8,642.6],[27.2,643.7],[26.8,644.6],[25,644.6],[25.4,644.98],[29,644.98],[29.6,643.8],[29,642.1],[25.4,641.9]], 56), RF_MB));
module rf_thermostat_clapet() rfm(rfm_t(rfm_j([
    rfm_rev([[6,637],[14,638],[17.6,639],[18.4,639.8],[18,640.6],[15.6,640.4],[12,641.6],[7,642.4],[6,642.4]], 48)]), RF_MB));
// capsule en laiton, tige du clapet de dérivation
module rf_thermostat_capsule() rfm(rfm_t(rfm_j([
    rfm_rev([[0,603],[7.4,603],[8.6,604.2],[8.6,624],[10.6,624.8],[10.8,628.4],[9.8,629.4],[7,630.4],[6.4,632],[6.4,645],[5.4,646.4],[0,646.4]], 36),
    rfm_rev([[0,590],[1.8,590],[2.2,590.6],[2.2,604],[0,604]], 16)]), RF_MB));
module rf_thermostat_piston() rfm(rfm_t(rfm_rev([[0,634],[2.1,634],[2.1,657],[0.8,659.4],[0,659.4]], 20), RF_MB));
module rf_thermostat_ressort() rfm(rfm_t(rfm_helice(13.4, 15.6, 0.95, 4.6, 22), RF_MB*[[1,0,0,0],[0,1,0,0],[0,0,1,616.2],[0,0,0,1]]));
module rf_thermostat_cage() rfm(rfm_t(rfm_j(concat(
    [rfm_rev([[9.4,615],[10.4,614.4],[16.6,614.4],[18.4,615],[18.4,616],[10.4,616],[9.4,616.4]], 48)],
    [for (s=[-1,1]) rfm_ruban(rf_chemin([[0,s*17,615.2],[0,s*20.4,615.2],[0,s*22.2,643],[0,s*24.4,643]], 2.5, 20), [1,0,0], 10, 1.2)])), RF_MB));
module rf_thermostat_derivation() rfm(rfm_t(rfm_j([
    rfm_rev([[2.3,594.4],[11,594.4],[12.8,595.2],[13,596],[12.6,596.2],[10.4,595.7],[2.3,595.7]], 40), rfm_rev([[1.6,592.2],[3.8,592.2],[3.8,593.2],[1.6,593.2]], 16)]), RF_MB));
module rf_thermostat_ressort_derivation() rfm(rfm_t(rfm_helice(9.6, 6, 0.6, 3, 7.2, 20, 6), RF_MB*[[1,0,0,0],[0,1,0,0],[0,0,1,595.8],[0,0,0,1]]));
// variante pédagogique : capsule coupée au quart, posée à côté de l'empilage
module rf_coupe_laiton() rfm(rfm_t(rfm_rev([[0,603],[7.4,603],[8.6,604.2],[8.6,624],[10.6,624.8],[10.8,628.4],[9.8,629.4],[7,630.4],[6.4,632],[6.4,645],[5.4,646.4],[2.3,646.4],[2.3,632],[3.6,629.6],[7.4,627],[7.4,604.4],[0,604.4]], 30, 0, 250), RF_MB));
module rf_coupe_cire() rfm(rfm_t(rfm_rev([[0,604.5],[7.3,604.5],[7.3,624],[5.2,624.5],[4.4,620],[3,609.6],[1.5,608],[0,607.6]], 30, 0, 250), RF_MB));
module rf_coupe_membrane() rfm(rfm_t(rfm_rev([[0,607.7],[1.5,608.1],[3,609.7],[4.4,620.1],[5.2,624.6],[7.3,624.6],[7.3,627],[3.5,629.5],[2.2,631],[2.2,611],[0,609.6]], 30, 0, 250), RF_MB));
module rf_coupe_piston() rf_thermostat_piston();

// ============================================================ SONDE DE TEMPÉRATURE (vissée dans le corps, en amont du thermostat)
RF_MS = rfm_o([304,164,612], [1,0,0], [0,0,1]);
module rf_sonde_corps() rfm(rfm_t(rfm_j([
    rfm_rev([[0,-19],[2.6,-19],[3.4,-18],[3.4,-14],[5.9,-13],[5.9,-2],[5.2,-1.4],[5.2,0.2],[8.6,0.2],[8.6,1.6],[0,1.6]], 28),
    rfm_rev([[0,1.5],[10.4,1.5],[11,2.2],[11,7.6],[10.2,8.6],[0,8.6]], 6), rfm_rev([[0,8],[8,8],[8,10.4],[7,11],[0,11]], 28)]), RF_MS));
module rf_sonde_connecteur() rfm(rfm_t(rfm_j([
    rfm_rev([[0,10],[7.4,10],[7.4,15],[0,15]], 28), rfm_box(18.5, 13, 14, 16.5, 4, 0.5, 0.5),
    rfm_loft([for (l=[[16,0],[33,0],[33.4,0.4],[33.4,1.4],[20,1.4]]) [for (p=rfm_rr(17-2*l[1], 11.5-2*l[1], 3.4-l[1])) [p[0],p[1],l[0]]]]),
    rfm_box(6, 3, 22, 30, 0.8, 1.2, 0.8, 3, 2, [0,6.8]), for (x=[-3.4,3.4]) rfm_box(2, 0.8, 19, 30, 0.2, 0.1, 0.3, 1, 1, [x,0])]), RF_MS));

// ============================================================ VASE D'EXPANSION ET BOUCHON
function rf_vase_a0(z, d=0) = let(b=20, t=24, z0=620, z1=752, i=z<z0+b ? b-sqrt(max(0,b*b-pow(z0+b-z,2))) : z>z1-t ? t-sqrt(max(0,t*t-pow(z-z1+t,2))) : 0,
    c = (z>692 ? 0 : 1.6)) [for (p=rfm_rr(150-2*i-2*d-c, 114-2*i-2*d-c, max(28-i*0.6-d,3), 10)) [RF_VC[0]+p[0], RF_VC[1]+p[1], z]];
// côtés droits subdivisés, pour un raccord rond au goulot
function rf_vase_an(z, d=0) = let(P=rf_vase_a0(z,d), n=len(P)) [for (i=[0:n-1]) each (i%11==10) ? [for (k=[0:5]) P[i]+(P[(i+1)%n]-P[i])*k/6] : [P[i]]];
RF_VZ = concat([for (k=[0:6]) 620+20*(1-cos(k*15))], [691.9,692.1], [for (k=[6:-1:0]) 752-24*(1-cos(k*15))]);
function rf_vase_col(z) = [for (p=rf_vase_an(749)) let(v=[p[0]-318,p[1]+492]) [318+17.6*v[0]/norm(v), -492+17.6*v[1]/norm(v), z]];
module rf_vase() rfm(rfm_j(concat([rfm_loft(concat([for (z=RF_VZ) rf_vase_an(z)], [for (z=[752,749.6]) rf_vase_col(z)], [for (i=[len(RF_VZ)-1:-1:0]) rf_vase_an(max(622.4,min(749.6,RF_VZ[i])), 2.4)])),
    rfm_t(rfm_box(156, 120, 690.4, 693.6, 31, 0.8, 0.8, 7), [[1,0,0,RF_VC[0]],[0,1,0,RF_VC[1]],[0,0,1,0],[0,0,0,1]]),                      // soudure à la plaque chauffante
    rfm_t(rfm_rev([[17.6,748],[25,748],[22.4,752.5],[21.4,754],[21.4,758],[22.8,759],[21.4,760],[21.4,763],[22.8,764],[21.4,765],[21.4,768],[22.8,769],[21.4,770],[21.4,774],[20.6,775],[17.6,775]], 48), rfm_o([318,-492,0],[0,0,1])),
    rf_piq(RF_S_VASV, false, 24), rf_piq(RF_S_DEGV, false, 20)],
    [for (y=[-540,-460]) rfm_t(rfm_j([rfm_box(24, 22, -2, 2, 5, 0.6, 0.6), rfm_rev([[4.4,-3],[8,-3],[8,3],[4.4,3]],24)]), rfm_o([211,y,716], [0,0,1]))],
    [for (y=[-548,-532,-468,-452]) rfm_loft([for (x=[222,202]) [for (p=[[-0.9,x>210?-18:-3],[0.9,x>210?-18:-3],[0.9,-1],[-0.9,-1]]) [x, y-p[0], 716+p[1]]]])])));
module rf_vase_liquide() rfm(rfm_j([rfm_loft([for (z=concat([for (k=[0:6]) 622.7+17.3*(1-cos(k*15))], [672])) rf_vase_an(z, 2.7)])]));
module rf_vase_reperes() translate([RF_VC[0], -556.6, 0]) rotate([90,0,0]) linear_extrude(height=0.9) {
    for (z=[648,684]) translate([-8,z]) rrect(46, 1.8, 0.8, $fn=12);
    for (i=[1:5]) translate([-26, 648+6*i]) rrect(8, 1.2, 0.5, $fn=8);
    translate([18, 648]) text("MIN", size=9, valign="center", font="Liberation Sans:style=Bold", $fn=16);
    translate([18, 684]) text("MAX", size=9, valign="center", font="Liberation Sans:style=Bold", $fn=16);
}
function rf_mol(r, d, z, n=144) = [for (i=[0:n-1]) let(a=360*i/n, q=r-d*pow(abs(sin(a*9)),6)) [318+q*cos(a), -492+q*sin(a), z]];
module rf_vase_bouchon() rfm(rfm_j([
    rfm_loft([for (l=[[23.4,0,776.6],[23.4,0,757.6],[24.4,0,757],[27.6,1.3,757],[28.2,1.5,758],[28.6,1.6,776],[28.2,1.5,779.6],[27,1,781.8],[25,0.4,783],[20,0,783.2],[17.6,0,781.6],[8,0,781.6]]) rf_mol(l[0],l[1],l[2])]),
    rfm_t(rfm_box(7.5, 38, 781, 788.6, 3.4, 0.2, 2.6, 5), rfm_o([318,-492,0],[0,0,1],[1,0.6,0]))]));
module rf_vase_bouchon_soupape() rfm(rfm_t(rfm_j(concat([rfm_rev([[0,777],[15.5,777],[15.5,758],[17.2,757.5],[17.2,754],[15.8,753.6],[15.8,750.6],[17.2,750],[17.2,747],[15,745.4],[13.4,744.8],[12.6,737],[11,735.6],[4,735.6],[3.6,737],[0,737]], 40)],
    [for (a=[0:45:315]) rfm_t(rfm_box(4, 2, 737, 746, 0.6, 0.4, 0.2, 2, 2, [13,0]), rfm_o([0,0,0],[0,0,1],[cos(a),sin(a),0]))])), rfm_o([318,-492,0],[0,0,1])));
module rf_vase_bouchon_joint() rfm(rfm_t(rfm_rev([for (i=[0:9]) [16.05+1.5*cos(i*36), 752.1+1.5*sin(i*36)]], 40), rfm_o([318,-492,0],[0,0,1])));

// ============================================================ DURITES
module rf_durite_superieure() rfm(rfm_tube(RF_H_SUP, 21.5, 17.02, 36, 1));
module rf_durite_inferieure() rfm(rfm_tube(RF_H_INF, 23.5, 19.02, 36, 1));
module rf_durite_derivation() rfm(rfm_tube(RF_H_DER, 14.2, 10.02, 32, 0.8));
module rf_durite_chauffage_aller() rfm(rfm_tube(RF_H_CHA, 12, 8.02, 28, 0.8));
module rf_durite_chauffage_retour() rfm(rfm_tube(RF_H_CHR, 12, 8.02, 28, 0.8));
module rf_durite_degazage() rfm(rfm_tube(RF_H_DEG, 7.2, 4.22, 22, 0.6));
module rf_durite_vase() rfm(rfm_tube(RF_H_VAS, 8.6, 5.22, 22, 0.6));

// ============================================================ COLLIERS (axe local z, vis ou oreilles vers +x local)
function rfm_collier_vis(r) = rfm_j([
    rfm_rev([[r+0.02,-4.5],[r+0.9,-4.6],[r+0.8,-3.6],[r+0.8,3.6],[r+0.9,4.6],[r+0.02,4.5]], 48),
    rfm_ruban([for (a=[8:6:44]) let(q=r+1.3+max(0,a-20)*0.03) [q*cos(a), q*sin(a), 0]], [0,0,1], 8.4, 0.7),                              // bout de bande
    for (i=[0:9]) let(a=-20-i*4.2) rfm_t(rfm_box(0.5,1,-3,3,0.2,0.1,0.1,1,1), rfm_o([(r+0.95)*cos(a),(r+0.95)*sin(a),0],[0,0,1],[cos(a),sin(a),0])),
    rfm_t(rfm_box(11.5, 13, r+0.6, r+8.4, 1.6, 0.4, 2.8, 4), rfm_o([0,0,0],[1,0,0],[0,0,1])),                                           // cage
    rfm_t(rfm_j([rfm_rev([[0,-9.5],[2.6,-9.5],[3.2,-8.5],[3.2,8],[4.2,8.2],[4.8,8.6],[4.8,9.6],[0,9.7]], 20), rfm_rev([[0,9.5],[4,9.5],[4,13],[3.4,13.6],[2.2,13.6],[2,12.6],[0,12.6]], 6)]), rfm_o([r+4.4,0,0],[0,1,0]))]);
// collier élastique à bande : deux doigts passent dans la fourche, oreilles de pince relevées
function rfm_collier_ressort(r, w=9, t=1.1) = let(q=r+0.05+t/2, g=700/(2*3.1416*q)*1.0, arc=function(a0,a1,z,l) rfm_ruban([for (i=[0:24]) let(a=a0+(a1-a0)*i/24) [q*cos(a), q*sin(a), z]], [0,0,1], l, t),
    or=function(a,s,z,l) rfm_ruban([for (p=[[-0.2,0],[1.2,0.1],[2.6,0.7],[8,1.9]]) [(q+p[0])*cos(a)-s*p[1]*sin(a), (q+p[0])*sin(a)+s*p[1]*cos(a), z]], [0,0,1], l, t))
    rfm_j([arc(g+4, 356-g, 0, w), arc(-g-4.2, g+4.4, 0, w*0.34), for (s=[-1,1]) arc(355.6-g, 360+g, s*w*0.34, w*0.3),
        or(-g, -1, 0, w*0.34), or(g, 1, 0, w), ]);
function rf_col(S, up, r, vis) = rfm_t(vis ? rfm_collier_vis(r) : rfm_collier_ressort(r, r<10 ? 7 : 9, r<10 ? 0.8 : 1.1), rfm_o(rf_s(S, -S[5]*0.52), S[1], up));
module rf_colliers_superieure() rfm(rfm_j([rf_col(RF_S_COUV,[0,-0.3,1],21.5,true), rf_col(RF_S_RADE,[0,-0.5,1],21.5,true)]));
module rf_colliers_inferieure() rfm(rfm_j([rf_col(RF_S_COUD,[0.8,-0.5,0.4],23.5,true), rf_col(RF_S_RADS,[0,0.5,1],23.5,true)]));
module rf_colliers_derivation() rfm(rfm_j([rf_col(RF_S_DERB,[0,-0.6,0.8],14.2,false), rf_col(RF_S_DERT,[0.8,-0.6,0],14.2,false)]));
module rf_colliers_chauffage_aller() rfm(rfm_j([rf_col(RF_S_CHAB,[0,-0.4,1],12,false), rf_col(RF_S_CHAR,[0,-0.5,1],12,false)]));
module rf_colliers_chauffage_retour() rfm(rfm_j([rf_col(RF_S_CHRT,[0.6,0,1],12,false), rf_col(RF_S_CHRR,[0,-1,0.3],12,false)]));
module rf_colliers_degazage() rfm(rfm_j([rf_col(RF_S_DEGR,[0,-0.4,1],7.2,false), rf_col(RF_S_DEGV,[0,-0.4,1],7.2,false)]));
module rf_colliers_retour_vase() rfm(rfm_j([rf_col(RF_S_VASV,[1,-0.6,0],8.6,false), rf_col(RF_S_VASC,[1,-0.6,0],8.6,false)]));

// ============================================================ RADIATEUR DE CHAUFFAGE (derrière le tablier)
module rf_chauffage_ailettes() translate([RF_HC[0]-12.5, RF_HC[1], RF_HC[2]]) rf_to_yz() linear_extrude(height=25) rf_ailettes2d(160, 130, 8, 1.6, 2.6, 0.3);
module rf_chauffage_tubes() rfm(rfm_j(concat(
    [for (k=[1:15]) let(z=RF_HC[2]-65+8*k+0.8) rfm_loft([for (y=[RF_HC[1]+83,RF_HC[1]-83]) [for (p=rfm_rr(27,1.7,0.84,3)) [RF_HC[0]+p[0], y, z+p[1]]]])],
    [for (z=[-65.2,64.4]) rfm_t(rfm_box(28,162,0,1.4,1,0.3,0.3,2,2), rfm_o([RF_HC[0],RF_HC[1],RF_HC[2]+z],[0,0,1],[1,0,0]))])));
module rf_chauffage_boites() rfm(rfm_j(concat(
    [rfm_t(rfm_box(34, 138, 0, 30, 6, 0.8, 11, 5, 4), rfm_o([RF_HC[0],141,RF_HC[2]],[0,1,0],[1,0,0])), rfm_t(rfm_box(38, 142, -1.2, 2, 6, 0.6, 0.6), rfm_o([RF_HC[0],141,RF_HC[2]],[0,1,0],[1,0,0])),
     rfm_t(rfm_box(34, 138, 0, 13, 6, 0.8, 8, 5, 4), rfm_o([RF_HC[0],-21,RF_HC[2]],[0,-1,0],[1,0,0])), rfm_t(rfm_box(38, 142, -1.2, 2, 6, 0.6, 0.6), rfm_o([RF_HC[0],-21,RF_HC[2]],[0,-1,0],[1,0,0]))],
    [for (z=[505,435]) rfm_tube([[-318,155,z],[-134,155,z]], 8, 6.4, 28)], [rf_piq(RF_S_CHAR,false,28), rf_piq(RF_S_CHRR,false,28)],
    [for (z=[505,435]) rfm_t(rfm_rev([[7.9,-5],[12,-5],[11,-2],[9,1],[7.9,2]],28), rfm_o([-310,155,z],[1,0,0]))],
    [rfm_t(rfm_box(34, 112, 0, 2, 14, 0.4, 0.4, 6), rfm_o([-146,155,470],[1,0,0],[0,1,0]))])));
module rf_chauffage_joint() translate([-143.95,155,470]) rf_to_yz() linear_extrude(height=8) difference() { rrect(40, 118, 17, $fn=48); for (z=[35,-35]) translate([0,z]) circle(8.05, $fn=28); }

// ============================================================ MOTEUR (contexte translucide, cotes des vues embiellage et culasse) ET LIQUIDE
module rf_ctx_bloc() rf_mot() { bloc_embiellage(); mirror([0,1,0]) bloc_embiellage(); }
module rf_ctx_culasse() rf_mot() translate([0,0,210.35]) corps_ext();
module rf_ctx_couvre() rf_mot() translate([0,0,210.35+123.65]) coque(0);
module rf_ctx_carter() rf_mot() rfm(rfm_j([rfm_t(rfm_box(372, 196, -60, -0.1, 16, 6, 1, 6), rfm_o([2,0,0],[0,0,1],[1,0,0])), rfm_t(rfm_box(330, 170, -140, -58, 26, 18, 0.5, 6), rfm_o([0,0,0],[0,0,1],[1,0,0]))]));
module rf_ctx_distribution() rf_mot() for (l=[[-245,-203.05,-3],[-243,-205,0]]) translate([l[0],0,0]) rf_to_yz() linear_extrude(height=l[1]-l[0]) offset(delta=l[2]) offset(r=-14, $fn=40) offset(r=26, $fn=40) offset(delta=-12)
    polygon([[-68,-56],[68,-56],[68,206],[95,232],[95,356],[-95,356],[-95,232],[-68,206]]);
// volute coulée avec le bloc : logement de turbine, œil d'aspiration, refoulement vers la chemise d'eau
module rf_ctx_volute() rfm(rfm_j([rfm_t(rfm_rev([[32,-0.85],[41,-0.85],[42,-2],[42,-24],[40,-28],[31,-34],[27,-40],[27,-51],[26,-51.95],[17,-51.95],[17,-24],[31,-22],[32,-20]], 56), RF_MP),
    rfm_t(rfm_box(30, 34, 0, 44, 8, 1, 1), rfm_o([400,-266,486],[-1,0.55,0],[0,0,1]))]));
module rf_liquide_bloc() rf_mot() translate([0,0,107]) linear_extrude(height=92.5, convexity=8) difference() { rrect(346, 122, 6, $fn=24); for (i=[0:3]) translate([-127.5+85*i,0]) circle(44, $fn=56); }
module rf_liquide_amenee() rfm(rfm_tube(rf_chemin([[416,-272,490],[392,-262,490],[362,-238,490],[350,-228,490]], 20), 9, 0, 24, 2));
module rf_liquide_culasse() rf_mot() translate([0,0,224]) linear_extrude(height=46, convexity=8) difference() { translate([-8,0]) rrect(356, 118, 16, $fn=32); for (i=[0:3]) translate([-127.5+85*i,0]) circle(15, $fn=32); }
module rf_liquide_passages() rf_mot() rfm(rfm_j(concat([for (i=[0:4], s=[-1,1]) rfm_cyl([-168+84*i, s*52, 199], [-168+84*i, s*52, 225], 3.6, 14)],
    [rfm_cyl([150,34,270.3], [193.8,34,270.3], 15, 32)])));

// ============================================================ MOTEUR SIMPLIFIÉ, gardé pour climatisation.scad (non utilisé ici)
RF_WP = [350, -301, 450];  RF_TH = [330, 150, 620];
module rf_wp() translate(RF_WP) rotate([90,0,0]) children();
module rf_th() translate(RF_TH) rotate([-90,0,0]) children();
module rf_embout(p1, p2, r, ri, bead=1.8) {
    L = vlen(p2-p1);
    between(p1, p2) rotate_extrude($fn=36)
        polygon([[ri,0],[r,0],[r,L-9],[r+bead,L-6],[r,L-4],[r,L],[ri,L]]);
}
module rf_moteur_bloc() {
    difference() {
        translate([300, -75, 421]) rbox([200, 450, 282], 12);
        rf_wp() translate([0,0,-18]) cylinder(r=37.5, h=30, $fn=fn_mid);      // logement de la turbine de pompe à eau
    }
    for (y=[-246, -158, -70, 18, 106]) translate([401, y, 420]) cube([8, 14, 240], center=true);   // nervures
    translate([307, -75, 243]) hull() {                                                            // carter d'huile
        translate([0,0,34]) rbox([195, 425, 10], 4);
        translate([0,0,-32]) rbox([165, 380, 10], 4);
    }
    rf_embout([205, 60, 430], [172, 60, 430], 8, 5.5, 1.4);                                       // tubulure de retour chauffage
}
module rf_moteur_culasse() difference() {
    translate([300, -72.5, 622]) rbox([220, 445, 120], 10);
    rf_th() {                                                                 // siège et logement du thermostat
        translate([0,0,-34]) cylinder(r=22.5, h=40, $fn=fn_mid);
        translate([0,0,-1]) cylinder(r=26.3, h=5, $fn=fn_mid);
        rotate_extrude($fn=fn_mid) translate([28.5,0]) circle(2.25, $fn=16);
    }
}
module rf_moteur_caches() {
    translate([300, -75, 708]) hull() {                                   // couvre-culasse
        translate([0,0,-24]) rbox([180, 430, 4], 2);
        translate([0,0,20]) rbox([150, 400, 10], 5);
    }
    translate([260, 40, 730]) rcyl(18, 14, 3, 36);                        // bouchon de remplissage d'huile
    translate([245, -312.5, 512]) rbox([80, 28, 445], 10);                  // carter de distribution
}
