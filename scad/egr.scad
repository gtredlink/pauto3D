// Thème RECIRCULATION DES GAZ D'ÉCHAPPEMENT (EGR) — 4 cylindres diesel transversal, EGR haute pression refroidie.
// Repère véhicule : X vers l'avant, Y vers la gauche (boîte de vitesses), Z vers le haut. Unités : mm.
// Origine : plan supérieur de la culasse (z = 0), milieu du moteur (y = 0) — même moteur que injection_diesel.scad
// (entraxe 85), échappement côté tablier (-X), admission à l'avant (+X), circuit EGR en bout de culasse, côté boîte (+Y).
// Circuit (vérifié sur schéma d'équipementier) : collecteur d'échappement, avant turbine -> volet de dérivation, qui
// envoie les gaz dans le faisceau refroidi ou dans le canal direct -> vanne EGR, côté froid -> collecteur d'admission,
// après le boîtier papillon. L'eau circule à contre-courant des gaz.
// Chaque raccord de gaz est défini une fois : EGR_R* = [centre de la face amont, sens des gaz, direction des oreilles].
// Brides, joints, bouts de tube et vis en découlent, donc tous dans l'axe.
// Toutes les pièces sont en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

// ============================================================ OUTILS : MAILLAGES [points, triangles]
function egr_u(v) = v / norm(v);
function egr_line(a, b, n=1) = [for (i=[0:n]) a + (b-a)*i/n];
// polyligne aux angles arrondis au rayon R (réduit si le segment est trop court), 2D ou 3D
function egr_coin(p0, p, p1, R, n) = let(a=egr_u(p0-p), b=egr_u(p1-p), c=a*b)
    c < -0.9995 ? [p] : let(f=acos(max(-1, min(1, c)))/2, d=min(R/tan(f), 0.49*norm(p0-p), 0.49*norm(p1-p)), r=d*tan(f),
        C=p+egr_u(a+b)*r/sin(f), e1=(p+a*d-C)/r, q=(p+b*d-C)/r, e2=egr_u(q-(q*e1)*e1), t=180-2*f)
        [for (i=[0:n]) C + r*(cos(t*i/n)*e1 + sin(t*i/n)*e2)];
function egr_fil(P, R, n=8) = R <= 0 ? P : [P[0], for (i=[1:len(P)-2]) each egr_coin(P[i-1], P[i], P[i+1], R, n), P[len(P)-1]];
// rayon de cintrage réellement obtenu à chaque angle (contrôle)
function egr_rcint(P, R) = min([for (i=[1:len(P)-2]) let(a=egr_u(P[i-1]-P[i]), b=egr_u(P[i+1]-P[i]), c=a*b)
    c < -0.9995 ? R : tan(acos(c)/2)*min(R/tan(acos(c)/2), 0.49*norm(P[i-1]-P[i]), 0.49*norm(P[i+1]-P[i]))]);
function egr_long(P) = len(P) < 2 ? 0 : [for (i=1, s=0; i<=len(P); s = i<len(P) ? s+norm(P[i]-P[i-1]) : s, i=i+1) s][len(P)-1];
function egr_centre(L) = let(n=len(L)) [for (k=[0:2]) [for (i=0, s=0; i<=n; s = i<n ? s+L[i][k] : s, i=i+1) s][n]/n];
// enveloppe d'une suite d'anneaux de même nombre de points ; ferme=true : le dernier rejoint le premier (corps creux)
function egr_loft(A, ferme=false) = let(n=len(A), m=len(A[0]), last=ferme ? n-1 : n-2)
    [concat([for (a=A) each a], ferme ? [] : [egr_centre(A[0]), egr_centre(A[n-1])]),
     concat([for (i=[0:last], j=[0:m-1]) let(k=(j+1)%m, u=i*m, v=((i+1)%n)*m) each [[u+j, v+k, u+k], [u+j, v+j, v+k]]],
            ferme ? [] : [for (j=[0:m-1]) let(k=(j+1)%m) each [[n*m, j, k], [n*m+1, (n-1)*m+k, (n-1)*m+j]]])];
// révolution autour de +Z local, profil [r, z] parcouru z croissant côté extérieur ; R = congés
function egr_rev(P, R=0.6, s=40, n0=undef) = let(n = is_undef(n0) ? (R <= 0.8 ? 2 : 3) : n0) egr_loft([for (q=egr_fil(P, R, n)) let(r=max(q[0], 0.02)) [for (j=[0:s-1]) [r*cos(360*j/s), r*sin(360*j/s), q[1]]]]);
function egr_revc(P, R=0.6, s=48, n=2) = let(m=len(P), Q=[for (i=[0:m-1]) each egr_coin(P[(i+m-1)%m], P[i], P[(i+1)%m], R, n)])
    egr_loft([for (q=Q) [for (j=[0:s-1]) [q[0]*cos(360*j/s), q[0]*sin(360*j/s), q[1]]]], true);
function egr_rcyl(r, h, R=0.6, s=28, z=0) = egr_rev([[0,z],[r,z],[r,z+h],[0,z+h]], R, s);
// six-pans chanfreiné (cote sur plats) et corps à section rectangulaire arrondie : liste de [z, demi-x, demi-y, rayon]
function egr_hexa(s, h, z=0) = let(r=s/sqrt(3)) egr_loft([for (q=[[z,r-0.9],[z+0.6,r],[z+h-0.8,r],[z+h,r-1.1]]) [for (j=[0:5]) [q[1]*cos(60*j), q[1]*sin(60*j), q[0]]]]);
function egr_rr(z, a, b, r, n=4) = [for (k=[0:3]) let(sx=[1,-1,-1,1][k], sy=[1,1,-1,-1][k]) for (i=[0:n]) let(t=90*k+90*i/n) [sx*(a-r)+r*cos(t), sy*(b-r)+r*sin(t), z]];
function egr_bloc_r(a, b, h, r=3, c=1.2, z=0) = let(cc=min(c, r*0.95), m = c <= 1 ? 2 : 3) egr_loft(concat(      // pavé 2a × 2b × h, toutes arêtes arrondies
    [for (i=[0:m]) let(t=90*i/m, d=cc*(1-sin(t))) egr_rr(z+cc*(1-cos(t)), a-d, b-d, r-d)],
    [for (i=[0:m]) let(t=90*i/m, d=cc*(1-cos(t))) egr_rr(z+h-cc*(1-sin(t)), a-d, b-d, r-d)]));
// placement : +Z local -> d, +X local -> le plus près de h
function egr_pose(M, p, d=[0,0,1], h=[1,0,0]) = let(w=egr_u(d), a=abs(w*egr_u(h)) > 0.99 ? [0,1,0] : h, e=egr_u(a-(a*w)*w), f=cross(w, e))
    [[for (q=M[0]) p + q[0]*e + q[1]*f + q[2]*w], M[1]];
// tube balayé le long de P, rayon R (scalaire ou liste), alésage visible b aux deux bouts
function egr_tan(P) = [for (i=[0:len(P)-1]) egr_u(P[min(i+1, len(P)-1)] - P[max(i-1, 0)])];
function egr_pt(T, i, acc) = i >= len(T) ? acc : egr_pt(T, i+1, concat(acc, [egr_u(acc[i-1] - (acc[i-1]*T[i])*T[i])]));
function egr_tube(P, R, b=1.2, s=20, prof=5) = let(n=len(P), T=egr_tan(P), u=abs(T[0][2]) > 0.9 ? [1,0,0] : [0,0,1],
    N=egr_pt(T, 1, [egr_u(u-(u*T[0])*T[0])]), an=function(i, r, dz=0) let(B=cross(T[i], N[i])) [for (j=[0:s-1]) P[i] + dz*T[i] + r*cos(360*j/s)*N[i] + r*sin(360*j/s)*B])
    egr_loft(concat([an(0, b, prof), an(0, b)], [for (i=[0:n-1]) an(i, is_list(R) ? R[i] : R)], [an(n-1, b), an(n-1, b, -prof)]));
// plusieurs maillages en un seul polyèdre
module egr_poly(M) let(offs = [for (i=0, a=0; i<len(M); a=a+len(M[i][0]), i=i+1) a])
    polyhedron(points=[for (m=M) each m[0]], faces=[for (k=[0:len(M)-1]) for (f=M[k][1]) [for (v=f) v+offs[k]]], convexity=10);

// ---------- petites pièces communes
// filet suggéré : profil en dents de scie de z0 à z1
function egr_filet(r, z0, z1, pas=1.75, s=16) = let(n=floor((z1-z0)/pas)) egr_rev(concat([[0,z0]], [for (i=[0:n-1]) each [[r-0.65, z0+i*pas], [r, z0+(i+0.5)*pas]]], [[r-0.65,z1],[0,z1]]), 0, s);
// vis à embase : appui en z = 0, tête vers +Z ; d = diamètre, L = longueur sous tête, s = cote sur plats
function egr_vis(d, L, s) = [egr_filet(d/2, -L, -L*0.35), egr_rcyl(d/2-0.2, L*0.35+0.5, 0.2, 16, -L*0.35), egr_rcyl(s*0.68, 1.8, 0.5, 24), egr_hexa(s, d*0.75, 1.5)];
// vis cylindrique à empreinte creuse
function egr_chc(d, L) = [egr_rev([[0,-L],[d/2-0.3,-L],[d/2-0.3,0],[d*0.8,0],[d*0.8,d*0.95],[d*0.45,d*0.95],[d*0.45,d*0.4],[0,d*0.4]], 0.3, 18, 1)];
function egr_poses(L, p, d=[0,0,1], h=[1,0,0]) = [for (m=L) egr_pose(m, p, d, h)];
// connecteur électrique : embase en p, ouverture vers d, verrou du côté h
function egr_conn(p, d, h, a=6.2, b=9, L=22) = egr_poses([
    egr_loft(concat([for (q=[[0,-1.2],[0.5,-0.4],[1.3,0],[L-0.8,0],[L-0.2,-0.3],[L,-0.7],[L-0.2,-1.5],[L-11,-1.6]]) egr_rr(q[0], a+q[1], b+q[1], 2.6+q[1])])),
    egr_bloc_r(a+1.1, b+1.1, 2.6, 3, 0.7, L*0.38),
    egr_bloc_r(1.6, 3.2, L*0.62, 1.2, 0.6, L*0.36),
    egr_bloc_r(a*0.35, 0.5, 8, 0.4, 0.2, L-12.5), egr_bloc_r(0.5, b*0.55, 6, 0.4, 0.2, L-12.5)], p, d, h);

// ---------- outils propres à cette vue
module egr_sep(M) for (m=M) egr_poly([m]);              // corps qui se chevauchent, à réunir par opération booléenne
// tube creux ouvert aux deux bouts (rayon extérieur scalaire ou liste)
function egr_creux(P, ro, e=1.2, s=32) = let(n=len(P), T=egr_tan(P), u=abs(T[0][2]) > 0.9 ? [1,0,0] : [0,0,1], N=egr_pt(T, 1, [egr_u(u-(u*T[0])*T[0])]),
    an=function(i, r) let(B=cross(T[i], N[i])) [for (j=[0:s-1]) P[i] + r*cos(360*j/s)*N[i] + r*sin(360*j/s)*B], R=function(i) is_list(ro) ? ro[i] : ro)
    egr_loft(concat([for (i=[0:n-1]) an(i, R(i))], [for (i=[n-1:-1:0]) an(i, R(i)-e)]), true);
function egr_bez(a, b, c, d, n=24) = [for (i=[0:n]) let(t=i/n) pow(1-t,3)*a + 3*pow(1-t,2)*t*b + 3*(1-t)*t*t*c + pow(t,3)*d];
// repère posé en p : +Z local -> d, +X local -> h
module egr_at(p, d, h) { w=egr_u(d); e=egr_u(h-(h*w)*w); f=cross(w, e);
    multmatrix([[e[0],f[0],w[0],p[0]], [e[1],f[1],w[1],p[1]], [e[2],f[2],w[2],p[2]], [0,0,0,1]]) children(); }
// soufflet à ondes fines, tôle mince, le long de +Z
function egr_ondes(r0, r1, L, n) = let(m=12*n, P=[for (i=[0:m]) [(r0+r1)/2 - (r1-r0)/2*sin(90*max(-1, min(1, 1.5*cos(360*i/12)))), L*i/m]])
    egr_revc0(concat([for (p=P) p], [for (i=[m:-1:0]) P[i]-[0.7, 0]]), 48);
function egr_revc0(P, s) = egr_loft([for (q=P) [for (j=[0:s-1]) [q[0]*cos(360*j/s), q[0]*sin(360*j/s), q[1]]]], true);

// ============================================================ COTES GÉNÉRALES
EGR_J = 1.2;                                    // joint embouti, épaisseur serrée
EGR_RT = 16;                                    // tubes Ø 32
EGR_EB = 5;                                     // brides en tôle épaisse découpée
EGR_ENT = 31;                                   // demi-entraxe des vis de bride
EGR_CY = 246; EGR_CZ = 60;                      // axe du refroidisseur, parallèle à X
EGR_CX0 = -92; EGR_CX1 = 70;                    // corps du refroidisseur
EGR_V = [190, 125, 8];                          // vanne : centre du plan de joint sur le collecteur d'admission
EGR_R1 = [[-132, 158, -75], [0,1,0], [1,0,0]];      // collecteur d'échappement / tube
EGR_R2 = [[-132, EGR_CY, 10], [0,0,1], [0,1,0]];    // tube / boîtier de dérivation
EGR_R3 = [[102, EGR_CY, EGR_CZ], [1,0,0], [0,0,1]]; // refroidisseur / tube
EGR_R4 = [[EGR_V[0], EGR_V[1]+52, EGR_V[2]+EGR_J+27], [0,-1,0], [1,0,0]];   // tube / vanne
function egr_am(R) = R[0];                      // face amont
function egr_av(R) = R[0] + EGR_J*R[1];         // face aval, après le joint

// ============================================================ BRIDES, JOINTS ET VIS
module egr_bride2d(ri, d=0, rv=4.4) difference() {
    offset(r=-7, $fn=48) offset(delta=7) union() { circle(EGR_RT+7+d, $fn=72); for (s=[-1,1]) translate([s*EGR_ENT, 0]) circle(9.5+d, $fn=48);
        square([2*EGR_ENT, 12+2*d], center=true); }
    circle(ri, $fn=48); for (s=[-1,1]) translate([s*EGR_ENT, 0]) circle(rv, $fn=24); }
module egr_bride(p, R, sens=1, ri=EGR_RT-0.2, e=EGR_EB, rv=4.4) egr_at(p, sens*R[1], R[2]) linear_extrude(height=e, convexity=6) egr_bride2d(ri, 0, rv);
// joint embouti : tôle de 0,4 et deux nervures annulaires
module egr_joint(R) egr_at(R[0], R[1], R[2]) { translate([0,0,EGR_J/2-0.2]) linear_extrude(height=0.4, convexity=6) egr_bride2d(EGR_RT-0.6, -0.6, 4.6);
    for (r=[18.3, 21]) egr_poly([egr_revc0([[r-0.9,0.45],[r-0.3,0.02],[r+0.3,0.02],[r+0.9,0.45],[r+0.9,0.75],[r+0.3,EGR_J-0.02],[r-0.3,EGR_J-0.02],[r-0.9,0.75]], 60)]); }
module egr_joint_collecteur_ech() egr_joint(EGR_R1);
module egr_joint_refroid_entree() egr_joint(EGR_R2);
module egr_joint_refroid_sortie() egr_joint(EGR_R3);
module egr_joint_vanne_entree() egr_joint(EGR_R4);
// vis M8 à embase : têtes toujours du côté du tube ; aval = vrai quand le tube est en aval du joint
function egr_vis_bride(R, aval) = let(d = aval ? R[1] : -R[1], p = (aval ? egr_av(R) : egr_am(R)) + (EGR_EB+0.02)*d)
    [for (s=[-1,1]) each egr_poses(egr_vis(7.8, 15, 12), p + s*EGR_ENT*R[2], d, R[2])];
module egr_vis_tube_1() egr_poly(egr_vis_bride(EGR_R1, true));
module egr_vis_tube_1_haut() egr_poly(egr_vis_bride(EGR_R2, false));
module egr_vis_tube_2() egr_poly(egr_vis_bride(EGR_R3, true));
module egr_vis_tube_2_vanne() egr_poly(egr_vis_bride(EGR_R4, false));

// ============================================================ TUBE COLLECTEUR -> REFROIDISSEUR (soufflet de dilatation)
EGR_T1 = egr_fil([egr_av(EGR_R1)+[0,0.4,0], [-132, EGR_CY, -75], [-132, EGR_CY, 9.6]], 44, 18);
module egr_tube_1() { egr_poly([egr_creux(EGR_T1, EGR_RT, 1.2, 40)]); egr_bride(egr_av(EGR_R1), EGR_R1); egr_bride(egr_am(EGR_R2), EGR_R2, -1); }
module egr_tube_1_soufflet() translate([-132, EGR_CY, -29]) egr_poly([egr_ondes(17.1, 20.6, 32, 6),
    egr_revc0([[16.02,-3.5],[17.3,-3.5],[17.3,0.6],[16.02,0.6]], 48), egr_revc0([[16.02,31.4],[17.3,31.4],[17.3,33.8],[16.02,33.8]], 48)]);

// ============================================================ TUBE REFROIDISSEUR -> VANNE
EGR_T2 = concat([egr_av(EGR_R3)+[0.4,0,0]], egr_bez(egr_av(EGR_R3)+[9,0,0], egr_av(EGR_R3)+[56,0,0], egr_am(EGR_R4)+[0,54,0], egr_am(EGR_R4)+[0,9,0], 28), [egr_am(EGR_R4)+[0,0.4,0]]);
module egr_tube_2() { egr_poly([egr_creux(EGR_T2, EGR_RT, 1.2, 40)]); egr_bride(egr_av(EGR_R3), EGR_R3); egr_bride(egr_am(EGR_R4), EGR_R4, -1); }

// ============================================================ REFROIDISSEUR : BOÎTIER DU VOLET, CORPS, FAISCEAU, CANAL DIRECT
// section rectangulaire arrondie posée dans un plan : centre c, axes ez (demi-hauteur a) et Y (demi-largeur b)
function egr_sec(c, ez, a, b, r, n=6) = [for (q=egr_rr(0, a, b, min(r, a-0.01, b-0.01), n)) c + q[0]*ez + q[1]*[0,1,0]];
// boîtier : coude dont la section passe du rond de la bride au rectangle du corps, en tournant autour de EGR_BP
EGR_BP = [EGR_CX0, EGR_CY, 11.2];
function egr_bs(t) = let(s=t/90) s*s*(3-2*s);
function egr_bri(t) = 19 + (2.5-19)*egr_bs(t);        // rayon intérieur du coude
function egr_bro(t) = 61 + (94.8-61)*egr_bs(t);          // rayon extérieur
function egr_bd(t) = [-cos(t), 0, sin(t)];
function egr_bsec(t, e=0) = let(a=(egr_bro(t)-egr_bri(t))/2-e, b=21+6*egr_bs(t)-e, r=21-13*egr_bs(t)-e)
    egr_sec(EGR_BP + (egr_bri(t)+egr_bro(t))/2*egr_bd(t), egr_bd(t), a, b, max(r, 1));
function egr_bp(t, f) = EGR_BP + (egr_bri(t)+f*(egr_bro(t)-egr_bri(t)))*egr_bd(t);
EGR_AXV = egr_bp(35, 0.5);                      // axe du volet
module egr_secteur(t0, t1, f0, f1) translate([0, EGR_CY+14, 0]) rotate([-90,0,0]) linear_extrude(height=40)
    offset(r=3, $fn=24) offset(delta=-3) polygon([for (q=concat([for (i=[0:8]) egr_bp(t0+(t1-t0)*i/8, f1)], [for (i=[8:-1:0]) egr_bp(t0+(t1-t0)*i/8, f0)])) [q[0], -q[2]]]);
module egr_refroidisseur_boitier() difference() {
    union() {
        egr_poly([egr_loft(concat([for (i=[0:15]) egr_bsec(6*i)], [for (i=[15:-1:0]) egr_bsec(6*i, 3)]), true)]);
        egr_bride(egr_av(EGR_R2), EGR_R2, 1, 18, 8, 3.9);
        translate([EGR_AXV[0], EGR_CY+20, EGR_AXV[2]]) rotate([-90,0,0]) egr_poly([egr_revc0([[4.1,0],[11,0],[8,4],[8,14],[7.4,14.6],[4.1,14.6]], 36)]);     // palier de l'axe
        for (s=[-1,1]) translate([-112, EGR_CY+s*13, 78]) egr_poly([egr_rcyl(6.5, 34, 0.8, 28)]);                    // bossages du support d'actionneur
    }
    translate([EGR_AXV[0], EGR_CY+15, EGR_AXV[2]]) rotate([-90,0,0]) cylinder(r=4.05, h=30, $fn=24);
    for (s=[-1,1]) translate([-112, EGR_CY+s*13, 100]) cylinder(r=2.6, h=20, $fn=20);
    egr_secteur(52, 87, 0.09, 0.91); egr_secteur(6, 23, 0.14, 0.86);                // fenêtres de coupe
}
// volet fermant le canal direct, cloison fixe et axe
function egr_lame(P, e, b) = let(n=len(P), N=[for (i=[0:n-1]) let(t=egr_u(P[min(i+1,n-1)]-P[max(i-1,0)])) [-t[2],0,t[0]]])
    egr_loft([for (i=[0:n-1]) [P[i]+e*N[i]-[0,b,0], P[i]-e*N[i]-[0,b,0], P[i]-e*N[i]+[0,b,0], P[i]+e*N[i]+[0,b,0]]]);
EGR_DV = let(up=[-sin(35),0,-cos(35)], in=-egr_bd(35)) cos(70)*up + sin(70)*in;
module egr_refroidisseur_volet() egr_poly([
    egr_lame([for (i=[0:10]) let(t=41+4.8*i, s=i/10) egr_bp(t, 0.5+(0.315-0.5)*s)], 0.8, 20.5),
    egr_lame([EGR_AXV, EGR_AXV+13*EGR_DV, EGR_AXV+26.5*EGR_DV], 1.1, 17.4),
    egr_pose(egr_rcyl(4, 60.5, 0.5, 24), [EGR_AXV[0], EGR_CY-19.5, EGR_AXV[2]], [0,1,0])]);
// corps en tôle mince : nervures embouties, puis diffuseur vers la bride de sortie
function egr_csec(x, d=0, e=0) = egr_sec([x, EGR_CY, EGR_CZ], [0,0,1], 46+d-e, 27+d-e, 8+d-e);
function egr_dif(s, e=0) = let(k=s*s*(3-2*s), q=egr_sec([EGR_CX1+30*s, EGR_CY, EGR_CZ], [0,0,1], 46-e+(16.2-46+e-(e>0?1.2:0))*k, 27-e+(16.2-27+e-(e>0?1.2:0))*k, 8-e+(16.2-8+e-(e>0?1.2:0))*k)) q;
EGR_NERV = [-78, -52, -26, 0, 26, 52];
EGR_CP = concat([[EGR_CX0+0.05, 0]], [for (x=EGR_NERV) each [[x-4,0],[x-2.4,0.5],[x-1,1.5],[x+1,1.5],[x+2.4,0.5],[x+4,0]]]);
module egr_refroidisseur() difference() {
    union() {
        egr_poly([egr_loft(concat([for (p=EGR_CP) egr_csec(p[0], p[1])], [for (i=[0:8]) egr_dif(i/8)], [for (i=[8:-1:0]) egr_dif(i/8, 1.2)],
            [for (i=[len(EGR_CP)-1:-1:0]) egr_csec(EGR_CP[i][0], EGR_CP[i][1], 1.2)]), true)]);
        egr_bride(egr_am(EGR_R3), EGR_R3, -1, 15.9, 6, 3.9);
        egr_poly([egr_loft([for (q=[[EGR_CX0-3,1.2,1],[EGR_CX0-3,4,1],[EGR_CX0-2,5,1],[EGR_CX0+2,5,1],[EGR_CX0+3,4,1],[EGR_CX0+3,-0.6,1],[EGR_CX0-3,-0.6,1]]) egr_csec(q[0], q[1])], true)]);   // cadre de liaison
    }
    translate([-14, EGR_CY+26, EGR_CZ+1]) rotate([90,0,0]) translate([0,0,-10]) linear_extrude(height=24) rrect(104, 74, 7, $fn=24);           // fenêtre de coupe
    translate([EGR_NA[0], EGR_CY, 100]) cylinder(r=8, h=20, $fn=24); translate([EGR_NB[0], EGR_CY, 5]) cylinder(r=8, h=20, $fn=24);
}
// faisceau : 6 tubes plats à intercalaire ondulé, coupés en gradin pour montrer le passage des gaz
EGR_TZ = [for (k=[0:5]) 49+10*k];
EGR_YK = EGR_CY+6; EGR_XK = [-8, 36];            // gradin de coupe : plan Y, étendue en X
module egr_tplat(z) { X=[EGR_CX0+0.5, EGR_CX1-0.5]; g=function(x, e) egr_sec([x, EGR_CY, z], [0,0,1], 3.5-e, 23-e, 3.4-e, 5);
    egr_poly([egr_loft([g(X[0],0), g(X[1],0), g(X[1],0.6), g(X[0],0.6)], true)]); }
// ailettes ondulées : une lame mince par flanc, arrêtée au plan de coupe
function egr_ailettes(z, x0, x1, ym) = let(p=2.35) [for (i=[-8:7]) let(y0=EGR_CY+i*p, s=(i%2==0 ? 1 : -1)*3.1) if (y0+p <= ym)
    egr_loft([for (x=[x0, x1]) s < 0 ? [[x,y0-0.2,z+s], [x,y0+0.2,z+s], [x,y0+p+0.2,z-s], [x,y0+p-0.2,z-s]] : [[x,y0+p-0.2,z-s], [x,y0+p+0.2,z-s], [x,y0+0.2,z+s], [x,y0-0.2,z+s]]])];
module egr_refroidisseur_ailettes() egr_poly([for (z=EGR_TZ) each concat(egr_ailettes(z, EGR_CX0+4, EGR_XK[0], 999), egr_ailettes(z, EGR_XK[0]+0.1, EGR_XK[1], EGR_YK), egr_ailettes(z, EGR_XK[1]+0.1, EGR_CX1-4, 999))]);
module egr_refroidisseur_faisceau() {
    difference() { for (z=EGR_TZ) egr_tplat(z); translate([EGR_XK[0], EGR_YK, 41]) cube([EGR_XK[1]-EGR_XK[0], 40, 70]); }
    for (x=[EGR_CX0+0.6, EGR_CX1-2]) translate([x, EGR_CY, 0]) multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) linear_extrude(height=1.4, convexity=10) difference() {
        translate([0, EGR_CZ]) rrect(51.4, 89.4, 6.6, $fn=24); for (z=EGR_TZ) translate([0,z]) rrect(45.8, 6.8, 3.3, $fn=24); translate([0, 27.5]) rrect(45.8, 19.8, 4, $fn=24); }
}
// canal direct (dérivation) : conduit isolé de l'eau, au bas du corps
module egr_refroidisseur_canal() egr_poly([let(s=function(x, e) egr_sec([x, EGR_CY, 27.5], [0,0,1], 10-e, 23-e, 4-e)) egr_loft([s(EGR_CX0+0.5,1), s(EGR_CX1-0.5,1), s(EGR_CX1-0.5,0), s(EGR_CX0+0.5,0)], true)]);
// tubulures d'eau à bourrelet
EGR_NA = [-62, EGR_CY, 106]; EGR_NB = [42, EGR_CY, 14];
function egr_tubulure(L=26) = egr_revc([[7.6,-1.6],[11.5,-1.6],[11.5,0.8],[9,2.2],[9,L-6],[9.8,L-4.6],[9.8,L-3.4],[9,L-1.5],[8.6,L],[7.6,L]], 0.3, 36, 1);
module egr_refroidisseur_tubulures() egr_poly([egr_pose(egr_tubulure(), EGR_NA+[0,0,0.4], [0,0,1]), egr_pose(egr_tubulure(), EGR_NB-[0,0,0.4], [0,0,-1])]);
// pattes de fixation sur le bout de culasse, en tôle pliée
module egr_refroidisseur_pattes() for (x=[-66, 36]) translate([x-12, 0, 0]) multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) difference() {
    linear_extrude(height=24) offset(r=1.2, $fn=20) offset(delta=-1.2) offset(r=-3, $fn=20) offset(delta=3) polygon([[219.2,62],[216.7,62],[216.7,33],[186.1,14],[186.1,-34],[188.6,-34],[188.6,12.6],[219.2,31.6]]);
    translate([180,-20,12]) rotate([0,90,0]) cylinder(r=4.3, h=14, $fn=24); }
module egr_refroidisseur_vis() egr_poly([for (x=[-66, 36]) each egr_poses(egr_vis(7.8, 17, 12), [x, 188.62, -20], [0,1,0], [1,0,0])]);

// ============================================================ ACTIONNEUR DU VOLET : CAPSULE À DÉPRESSION, TIGE, LEVIER, SUPPORT
EGR_YL = EGR_CY+38;                             // plan du levier
EGR_XC = EGR_AXV[0]-22; EGR_YC = EGR_YL+7;      // axe de la tige et de la capsule
module egr_actionneur_bypass() translate([EGR_XC, EGR_YC, 114.6]) egr_poly([
    egr_rev([[0,0],[14,0],[15,4],[24,9],[24.6,10],[26,10.6],[26,15.4],[24.6,16],[23.6,17],[21,27],[17,30],[0,30]], 0.9, 60, 3),
    for (a=[0:45:315]) egr_pose(egr_bloc_r(1.1, 1.1, 15, 0.8, 0.5), [22.3*cos(a), 22.3*sin(a), 14.5], [-cos(a)*0.22, -sin(a)*0.22, 1], [cos(a),sin(a),0]),
    egr_rcyl(8, 5, 0.8, 32, 29),
    egr_pose(egr_rev([[0,-6],[3.4,-6],[3.4,4],[2.6,5],[2.6,14],[3.3,15],[3.3,16.5],[2.4,19],[0,19]], 0.3, 20, 1), [6,0,32.4], [1,0,0])]);
module egr_actionneur_tige() { egr_sep([
        egr_pose(egr_rcyl(2.5, 88, 0.4, 18), [EGR_XC, EGR_YC, EGR_AXV[2]-4.5]),
        egr_pose(egr_rcyl(4.6, 11, 0.7, 24), [EGR_XC, EGR_YC, EGR_AXV[2]-5.5]),
        egr_pose(egr_rcyl(3, 13, 0.5, 20), [EGR_XC, EGR_YL-1.6, EGR_AXV[2]], [0,1,0]),
        egr_pose(egr_rev([[0,0],[3.6,0],[3.6,1.4],[0,1.4]], 0.2, 20, 1), [EGR_XC, EGR_YL+11.1, EGR_AXV[2]], [0,1,0])]);
    translate([0, EGR_YL+3, 0]) rotate([90,0,0]) linear_extrude(height=3) difference() { offset(r=-6,$fn=32) offset(delta=6) union() { translate([EGR_AXV[0], EGR_AXV[2]]) circle(8.5, $fn=40);
        translate([EGR_XC, EGR_AXV[2]]) circle(6, $fn=36); translate([EGR_XC, EGR_AXV[2]-4]) square([22, 8]); } translate([EGR_AXV[0], EGR_AXV[2]]) circle(3.95, $fn=24); } }
module egr_actionneur_support() difference() {
    translate([0,0,112.05]) linear_extrude(height=2.5) difference() { offset(r=-10,$fn=40) offset(delta=10) union() { translate([EGR_XC, EGR_YC]) circle(17, $fn=56);
        hull() for (s=[-1,1]) translate([-112, EGR_CY+s*13]) circle(8, $fn=36); hull() { translate([EGR_XC, EGR_YC]) circle(9); translate([-112, EGR_CY+13]) circle(8, $fn=36); } }
        translate([EGR_XC, EGR_YC]) circle(5, $fn=32); for (s=[-1,1]) translate([-112, EGR_CY+s*13]) circle(2.8, $fn=20); }
}
module egr_actionneur_vis() egr_poly([for (s=[-1,1]) each egr_poses(egr_vis(5, 12, 8), [-112, EGR_CY+s*13, 114.58])]);

// ============================================================ VANNE EGR ÉLECTRIQUE À CLAPET (repère local : plan de joint z = 0, tige selon Z)
EGR_AM = -18;                                   // direction du moteur électrique
EGR_LM = 50;                                    // entraxe tige / moteur
EGR_MO = EGR_LM*[cos(EGR_AM), sin(EGR_AM)];
EGR_VF = [for (a=[35, 145, 270]) 38*[cos(a), sin(a)]];      // vis de fixation
module egr_v() translate(EGR_V+[0,0,EGR_J]) children();
// contour du réducteur : enveloppe de deux cercles, décalée de d, n points
function egr_pf(z, d, r0=27, r1=21) = let(b=acos((r0-r1)/EGR_LM), n=24) concat(
    [for (i=[0:n]) let(a=EGR_AM+b+(360-2*b)*i/n) [(r0+d)*cos(a), (r0+d)*sin(a), z]],
    [for (i=[0:n-8]) let(a=EGR_AM-b+2*b*i/(n-8)) [EGR_MO[0]+(r1+d)*cos(a), EGR_MO[1]+(r1+d)*sin(a), z]]);
EGR_CVV = concat([for (a=[70, 175, 250]) 31.5*[cos(EGR_AM+a), sin(EGR_AM+a)]], [for (a=[-55, 55]) EGR_MO+25.5*[cos(EGR_AM+a), sin(EGR_AM+a)]]);     // vis du couvercle
module egr_flasque_v(d=0, rv=3.4) difference() { offset(r=-9,$fn=48) offset(delta=9) union() { circle(27+d, $fn=72); for (p=EGR_VF) translate(p) circle(8.5+d, $fn=40); }
    for (p=EGR_VF) translate(p) circle(rv, $fn=24); }
module egr_vanne() egr_v() difference() {
    union() {
        linear_extrude(height=8, convexity=6) egr_flasque_v();
        egr_poly([egr_rev([[0,1],[26,1],[26,10],[24.5,14],[24.5,42],[20,49],[13.5,51],[13.5,53],[18,53.6],[18,55.4],[13.5,56],[13.5,58],[18,58.6],[18,60.4],[13.5,61],[13.5,66],[0,66]], 1.2, 48, 2)]);      // chambre, tour à ailettes
        egr_poly([egr_loft([egr_pf(63, -2), egr_pf(64, -0.6), egr_pf(65, 0), egr_pf(73, 0)])]);                                    // carter du réducteur
        for (p=EGR_CVV) translate([p[0], p[1], 61]) egr_poly([egr_rev([[0,0],[3,0],[4.6,3],[4.6,12],[0,12]], 0.6, 20, 1)]);
        translate([EGR_MO[0], EGR_MO[1], 18]) egr_poly([egr_rev([[0,0],[15,0],[18.5,3.5],[19.2,47],[0,47]], 1.4, 48, 3)]);               // logement du moteur
        rotate([-90,0,0]) translate([0,-27,0]) egr_poly([egr_rev([[0,14],[24,14],[20,28],[19,40],[21,47],[0,47]], 2.5, 48, 4)]);         // entrée des gaz
        for (a=[0,-38]) rotate(EGR_AM+a) translate([a==0 ? 18 : 12, 0, 0]) rotate([90,0,0]) translate([0,0,-1.6]) linear_extrude(height=3.2) polygon(a==0 ? [[0,7],[7,7],[18,24],[18,64],[0,64]] : [[4,7],[17,7],[13,30],[13,66],[4,66]]);
        for (a=[115, 200]) rotate(a) translate([14, 0, 0]) rotate([90,0,0]) translate([0,0,-1.5]) linear_extrude(height=3) polygon([[0,30],[10.4,30],[11.5,63.5],[0,63.5]]);        // nervures
        egr_at([0,52,27], [0,-1,0], [1,0,0]) translate([0,0,EGR_J]) linear_extrude(height=8, convexity=6) egr_bride2d(5, 0, 3.9);
    }
    translate([0,0,-1]) cylinder(r=19.05, h=13.05, $fn=48);
    egr_poly([egr_rev([[0,11],[18,11],[20,14],[20,40],[15,45],[0,45]], 1.5, 40, 2)]);
    rotate([-90,0,0]) translate([0,-27,10]) cylinder(r=EGR_RT-1.2, h=60, $fn=40);
    translate([0,0,40]) cylinder(r=3.2, h=40, $fn=20); translate([0,0,52]) cylinder(r=9.5, h=30, $fn=32);
    egr_poly([egr_loft([egr_pf(67.5, -3), egr_pf(75, -3)])]);
    translate([EGR_MO[0], EGR_MO[1], 60]) cylinder(r=5, h=20, $fn=24);
    for (p=EGR_CVV) translate([p[0], p[1], 63]) cylinder(r=1.7, h=20, $fn=12);
}
// clapet et sa tige, ressort de rappel, siège rapporté
module egr_vanne_clapet() egr_v() egr_poly([egr_rev([[0,2.6],[14.6,2.6],[15.6,4],[15.6,5.2],[13,8.4],[6,10],[3.4,14],[2.95,20],[2.95,64],[2.5,65],[2.5,69.4],[0,69.4]], 0.5, 48, 2),
    egr_rcyl(8.6, 1.6, 0.4, 32, 64.6)]);
module egr_vanne_ressort() egr_v() translate([0,0,52.1]) ressort(7.4, 0.8, 5, 12.4, 28, 10);
module egr_vanne_siege() egr_v() egr_poly([egr_revc([[14.1,5.6],[15.8,4.2],[18.95,4.2],[18.95,11.8],[14.4,11.8],[13.2,10.6],[13.2,7]], 0.3, 60, 1)]);
// réducteur : pignon moteur, roue intermédiaire double, roue de sortie à rampe (axe de la tige) qui pousse le clapet
function egr_roue(r, n, z0, z1, m=1.1) = let(D=function(z, d) [for (i=[0:n-1]) for (q=[[-0.32,-m],[-0.15,m*0.8],[0.15,m*0.8],[0.32,-m]]) let(a=360*(i+q[0])/n) [(r+q[1]-d)*cos(a), (r+q[1]-d)*sin(a), z]])
    egr_loft([D(z0,0.4), D(z0+0.4,0), D(z1-0.4,0), D(z1,0.4)]);
EGR_MI = 30*[cos(EGR_AM), sin(EGR_AM)];
module egr_vanne_reducteur() egr_v() egr_poly([
    egr_roue(23, 46, 71, 76.4), egr_rcyl(12, 6.5, 0.8, 40, 76), egr_rcyl(6.5, 4, 0.6, 32, 82),
    for (a=[0:60:300]) egr_pose(egr_bloc_r(4.5, 1, 2, 0.8, 0.4), [16*cos(a), 16*sin(a), 76], [0,0,1], [cos(a),sin(a),0]),
    each egr_poses([egr_roue(14.6, 30, 77.6, 81.8), egr_roue(6, 12, 70.6, 78), egr_rcyl(4.4, 2.4, 0.4, 24, 81.5)], [EGR_MI[0], EGR_MI[1], 0])]);
module egr_vanne_pignon() egr_v() egr_poly(egr_poses([egr_roue(4.6, 10, 77.4, 83), egr_rcyl(2, 24, 0.3, 16, 61)], [EGR_MO[0], EGR_MO[1], 0]));
module egr_vanne_axe() egr_v() egr_poly([egr_pose(egr_rcyl(1.9, 21, 0.3, 16, 66.5), [EGR_MI[0], EGR_MI[1], 0])]);
// couvercle plastique nervuré et connecteur du moteur
EGR_ZC = 73.1;
module egr_vanne_actionneur() egr_v() egr_poly(concat([
    egr_loft([for (q=[[0,-2.4],[0,1.6],[2.6,1.6],[3.2,1],[3.4,0],[14,-0.8],[16,-1.6],[17.4,-3.4],[18,-6],[18,-22],[15.6,-22],[15.6,-7],[14.4,-4.2],[0.6,-2.6]]) egr_pf(EGR_ZC+q[0], q[1], 27, 23)], true),
    egr_rcyl(17, 3.2, 0.8, 48, EGR_ZC+16.4)],
    [for (p=EGR_CVV) egr_pose(egr_revc([[2.3,0],[5,0],[5,4.4],[2.3,4.4]], 0.5, 20, 1), [p[0], p[1], EGR_ZC])],
    [for (k=[-2:2]) let(n=[-sin(EGR_AM), cos(EGR_AM)], q=EGR_MO*0.78+6*k*n) egr_pose(egr_bloc_r(17-abs(k)*1.6, 0.9, 2.2, 0.7, 0.5), [q[0], q[1], EGR_ZC+17.2], [0,0,1], [cos(EGR_AM), sin(EGR_AM), 0])],
    let(d=[cos(EGR_AM+35), sin(EGR_AM+35), 0]) egr_conn([EGR_MO[0], EGR_MO[1], EGR_ZC+9] + 17*d, d, [0,0,1], 6, 9.5, 24)));
module egr_vanne_vis_couvercle() egr_v() egr_poly([for (p=EGR_CVV) each egr_poses(egr_chc(4, 13), [p[0], p[1], EGR_ZC+4.42])]);
module egr_vanne_vis() egr_v() egr_poly([for (p=EGR_VF) each egr_poses(egr_vis(6.4, 20, 10), [p[0], p[1], 8.02])]);
module egr_joint_vanne_sortie() translate(EGR_V) { translate([0,0,EGR_J/2-0.2]) linear_extrude(height=0.4, convexity=6) difference() { egr_flasque_v(-0.6, 3.6); circle(19.6, $fn=60); }
    egr_poly([egr_revc0([[22,0.45],[22.6,0.02],[23.4,0.02],[24,0.45],[24,0.75],[23.4,EGR_J-0.02],[22.6,EGR_J-0.02],[22,0.75]], 60)]); }
// capteur de position rapporté, dans l'axe de la roue de sortie
EGR_ZS = EGR_ZC+19.62;
EGR_SA = 100;
module egr_capteur_position() egr_v() { translate([0,0,EGR_ZS]) linear_extrude(height=3.4) difference() { offset(r=-5,$fn=36) offset(delta=5) { circle(14, $fn=56); rotate(EGR_SA+90) for (s=[-1,1]) translate([s*17.5,0]) circle(5, $fn=32); }
        rotate(EGR_SA+90) for (s=[-1,1]) translate([s*17.5,0]) circle(2, $fn=20); }
    egr_sep(concat([egr_rev([[0,EGR_ZS+1],[12.4,EGR_ZS+1],[12,EGR_ZS+10],[10,EGR_ZS+12],[0,EGR_ZS+12]], 1, 48, 3)],
        egr_conn([4*cos(EGR_SA), 4*sin(EGR_SA), EGR_ZS+7.4], [cos(EGR_SA), sin(EGR_SA), 0], [0,0,1], 4.4, 7.4, 25))); }
module egr_capteur_position_vis() egr_v() egr_poly([for (s=[-1,1]) each egr_poses(egr_chc(3.5, 7.2), [s*17.5*cos(EGR_SA+90), s*17.5*sin(EGR_SA+90), EGR_ZS+3.42])]);

// ============================================================ DURITES D'EAU ET COLLIERS ÉLASTIQUES
EGR_WA = [8, 200, 26]; EGR_WB = [-50, 206, -72];        // départs sur la culasse : sortie d'eau (vers le haut), arrivée (vers +Y)
EGR_PA = concat([EGR_WA+[0,0,4]], egr_bez(EGR_WA+[0,0,30], EGR_WA+[0,0,150], EGR_NA+[0,0,84], EGR_NA+[0,0,26], 30), [EGR_NA+[0,0,4]]);
EGR_PB = concat([EGR_WB+[0,4,0]], egr_bez(EGR_WB+[0,22,0], EGR_WB+[0,66,0], EGR_NB-[0,0,72], EGR_NB-[0,0,26], 26), [EGR_NB-[0,0,4]]);
module egr_durite_a() egr_poly([egr_creux(EGR_PA, 12.4, 3.35, 36)]);
module egr_durite_b() egr_poly([egr_creux(EGR_PB, 12.4, 3.35, 36)]);
function egr_collier(p, d, h) = egr_poses([
    egr_loft([for (i=[0:30]) let(a=14+332*i/30) [for (q=[[12.45,4.5],[13.4,4.5],[13.4,-4.5],[12.45,-4.5]]) [q[0]*cos(a), q[0]*sin(a), q[1]]]]),
    for (s=[-1,1]) egr_pose(egr_bloc_r(0.5, 3.4, 8, 0.4, 0.3), [12.6*cos(14), s*12.6*sin(14)+s*0.3, 0], [cos(s*8), sin(s*8), 0], [0,1,0])], p, d, h);
module egr_colliers_a() egr_poly(concat(egr_collier(EGR_WA+[0,0,13], [0,0,1], [1,0,0]), egr_collier(EGR_NA+[0,0,13], [0,0,1], [0,1,0])));
module egr_colliers_b() egr_poly(concat(egr_collier(EGR_WB+[0,13,0], [0,1,0], [1,0,0.3]), egr_collier(EGR_NB-[0,0,13], [0,0,-1], [1,1,0])));

// ============================================================ CONTEXTE : MOTEUR, COLLECTEURS, PAPILLON
function egr_py(i) = -127.5 + 85*i;
module egr_pav(x0, x1, y0, y1, z0, z1, r=8) translate([(x0+x1)/2, (y0+y1)/2, (z0+z1)/2]) rbox([x1-x0, y1-y0, z1-z0], r, 16);
module egr_contexte_moteur() { difference() { egr_pav(-88, 90, -186, 186, -110, 0, 7); for (x=[-66, 36]) translate([x, 168, -20]) rotate([-90,0,0]) cylinder(r=4.1, h=30, $fn=24); } egr_pav(-80, 84, -186, 186, -150, -110.05, 9); egr_pav(-62, 60, -176, 176, 0.05, 36, 10); }
module egr_contexte_eau() egr_poly([egr_pose(egr_bloc_r(14, 14, 22, 5, 1.5), [EGR_WA[0], 186.05, -14], [0,1,0], [1,0,0]), egr_pose(egr_rcyl(11, 28, 1, 32), [EGR_WA[0], EGR_WA[1], -2]), egr_pose(egr_tubulure(), EGR_WA, [0,0,1]),
    egr_pose(egr_bloc_r(16, 16, 20, 6, 1.5), [EGR_WB[0], 186.05, EGR_WB[2]], [0,1,0], [1,0,0]), egr_pose(egr_tubulure(), EGR_WB, [0,1,0])]);
module egr_contexte_echappement() { egr_sep(concat(
    [for (i=[0:3]) egr_tube(egr_bez([-98, egr_py(i), -60], [-114, egr_py(i), -60], [-124, egr_py(i)+3, -66], [-132, egr_py(i)+6, -75], 10), 17, 13, 28)],
    [egr_pose(egr_rev([[0,-142],[13,-142],[19,-136],[19,140],[18.6,150],[14,150],[14,120],[0,120]], 1.5, 40, 3), [-132,0,-75], [0,1,0], [1,0,0])],
    [for (i=[0:3]) egr_pose(egr_bloc_r(26, 24, 9.5, 8, 1), [-88.05, egr_py(i), -60], [-1,0,0], [0,0,1])]));
    egr_bride(egr_am(EGR_R1), EGR_R1, -1, 14, 9, 3.9); }
module egr_contexte_admission() egr_poly(concat(
    [for (i=[0:3]) egr_tube(egr_bez([96, egr_py(i), -52], [125, egr_py(i), -52], [140, egr_py(i), -46], [172, egr_py(i), -46], 8), 20, 15, 32)],
    [egr_pose(egr_rev([[0,-166],[30,-166],[39,-157],[39,157],[30,166],[0,166]], 5, 56, 4), [EGR_V[0], 0, -45], [0,1,0], [1,0,0])],
    [for (i=[0:3]) egr_pose(egr_bloc_r(26, 24, 8, 8, 1), [90.05, egr_py(i), -52], [1,0,0], [0,0,1])]));
module egr_contexte_piquage() translate(EGR_V) difference() { union() { translate([0,0,-7]) linear_extrude(height=7) egr_flasque_v(); for (p=EGR_VF) translate([p[0],p[1],-22]) cylinder(r=6, h=16, $fn=28);
        translate([0,0,-22]) cylinder(r=24, h=17, $fn=56); }
    translate([0,0,-15]) cylinder(r=18.5, h=20, $fn=48); for (p=EGR_VF) translate([p[0],p[1],-19]) cylinder(r=3.35, h=30, $fn=20); }
// boîtier papillon à l'autre bout du collecteur, en amont du retour des gaz
module egr_contexte_papillon() egr_poly([egr_pose(egr_revc([[25,0],[36,0],[36,8],[30,11],[30,40],[33,43],[33,48],[25,48]], 1.5, 56, 3), [EGR_V[0],-166.05,-45], [0,-1,0]),
    egr_pose(egr_rcyl(24.6, 2, 0.5, 48, -1), [EGR_V[0],-190,-45], [0,-1,0.25]), egr_pose(egr_rcyl(17, 52, 3, 40), [EGR_V[0]+42,-190,-34], [0,0,-1]), egr_pose(egr_bloc_r(15, 34, 14, 5, 2), [EGR_V[0]+26,-190,-34], [0,0,1], [0,1,0])]);
