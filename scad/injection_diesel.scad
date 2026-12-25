// Thème INJECTION DIESEL À RAMPE COMMUNE — 4 cylindres diesel transversal, injecteurs électromagnétiques.
// Repère véhicule : X vers l'avant, Y vers la gauche (boîte de vitesses), Z vers le haut. Unités : mm.
// Origine : plan supérieur de la culasse (z = 0), au milieu du moteur (y = 0), axe des injecteurs (x = 0).
// Entraxe des cylindres 85 (celui de embiellage.scad et culasse.scad). Distribution côté droit (-Y).
// Circuit (vérifié sur figures) : réservoir et module de gavage -> filtre à gazole (réchauffeur, capteur d'eau)
// -> pompe haute pression radiale à trois pistons, vanne de dosage côté aspiration, une seule sortie haute pression
// -> rampe commune (capteur, régulateur) -> 4 injecteurs. Les trois retours (pompe, rampe, injecteurs) se
// rejoignent dans une conduite commune qui revient au réservoir.
// Vue « système » : filtre et réservoir ramenés près du moteur. Chaque raccord est défini une fois (point, direction) :
// l'écrou, l'embout et le tube en sont tirés, donc tous dans l'axe.
// Les morceaux sont des maillages réunis en un seul polyèdre : fabrication rapide, congés partout.
// Toutes les pièces sont en position montée ; l'éclaté est fait par le visualiseur.
include <common.scad>

// ============================================================ OUTILS : MAILLAGES [points, triangles]
function dsl_u(v) = v / norm(v);
function dsl_line(a, b, n=1) = [for (i=[0:n]) a + (b-a)*i/n];
// polyligne aux angles arrondis au rayon R (réduit si le segment est trop court), 2D ou 3D
function dsl_coin(p0, p, p1, R, n) = let(a=dsl_u(p0-p), b=dsl_u(p1-p), c=a*b)
    c < -0.9995 ? [p] : let(f=acos(max(-1, min(1, c)))/2, d=min(R/tan(f), 0.49*norm(p0-p), 0.49*norm(p1-p)), r=d*tan(f),
        C=p+dsl_u(a+b)*r/sin(f), e1=(p+a*d-C)/r, q=(p+b*d-C)/r, e2=dsl_u(q-(q*e1)*e1), t=180-2*f)
        [for (i=[0:n]) C + r*(cos(t*i/n)*e1 + sin(t*i/n)*e2)];
function dsl_fil(P, R, n=8) = R <= 0 ? P : [P[0], for (i=[1:len(P)-2]) each dsl_coin(P[i-1], P[i], P[i+1], R, n), P[len(P)-1]];
// rayon de cintrage réellement obtenu à chaque angle (contrôle)
function dsl_rcint(P, R) = min([for (i=[1:len(P)-2]) let(a=dsl_u(P[i-1]-P[i]), b=dsl_u(P[i+1]-P[i]), c=a*b)
    c < -0.9995 ? R : tan(acos(c)/2)*min(R/tan(acos(c)/2), 0.49*norm(P[i-1]-P[i]), 0.49*norm(P[i+1]-P[i]))]);
function dsl_long(P) = len(P) < 2 ? 0 : [for (i=1, s=0; i<=len(P); s = i<len(P) ? s+norm(P[i]-P[i-1]) : s, i=i+1) s][len(P)-1];
function dsl_centre(L) = let(n=len(L)) [for (k=[0:2]) [for (i=0, s=0; i<=n; s = i<n ? s+L[i][k] : s, i=i+1) s][n]/n];
// enveloppe d'une suite d'anneaux de même nombre de points ; ferme=true : le dernier rejoint le premier (corps creux)
function dsl_loft(A, ferme=false) = let(n=len(A), m=len(A[0]), last=ferme ? n-1 : n-2)
    [concat([for (a=A) each a], ferme ? [] : [dsl_centre(A[0]), dsl_centre(A[n-1])]),
     concat([for (i=[0:last], j=[0:m-1]) let(k=(j+1)%m, u=i*m, v=((i+1)%n)*m) each [[u+j, v+k, u+k], [u+j, v+j, v+k]]],
            ferme ? [] : [for (j=[0:m-1]) let(k=(j+1)%m) each [[n*m, j, k], [n*m+1, (n-1)*m+k, (n-1)*m+j]]])];
// révolution autour de +Z local, profil [r, z] parcouru z croissant côté extérieur ; R = congés
function dsl_rev(P, R=0.6, s=40, n0=undef) = let(n = is_undef(n0) ? (R <= 0.8 ? 2 : 3) : n0) dsl_loft([for (q=dsl_fil(P, R, n)) let(r=max(q[0], 0.02)) [for (j=[0:s-1]) [r*cos(360*j/s), r*sin(360*j/s), q[1]]]]);
function dsl_revc(P, R=0.6, s=48, n=2) = let(m=len(P), Q=[for (i=[0:m-1]) each dsl_coin(P[(i+m-1)%m], P[i], P[(i+1)%m], R, n)])
    dsl_loft([for (q=Q) [for (j=[0:s-1]) [q[0]*cos(360*j/s), q[0]*sin(360*j/s), q[1]]]], true);
function dsl_rcyl(r, h, R=0.6, s=28, z=0) = dsl_rev([[0,z],[r,z],[r,z+h],[0,z+h]], R, s);
// six-pans chanfreiné (cote sur plats) et corps à section rectangulaire arrondie : liste de [z, demi-x, demi-y, rayon]
function dsl_hexa(s, h, z=0) = let(r=s/sqrt(3)) dsl_loft([for (q=[[z,r-0.9],[z+0.6,r],[z+h-0.8,r],[z+h,r-1.1]]) [for (j=[0:5]) [q[1]*cos(60*j), q[1]*sin(60*j), q[0]]]]);
function dsl_rr(z, a, b, r, n=4) = [for (k=[0:3]) let(sx=[1,-1,-1,1][k], sy=[1,1,-1,-1][k]) for (i=[0:n]) let(t=90*k+90*i/n) [sx*(a-r)+r*cos(t), sy*(b-r)+r*sin(t), z]];
function dsl_bloc_r(a, b, h, r=3, c=1.2, z=0) = let(cc=min(c, r*0.95), m = c <= 1 ? 2 : 3) dsl_loft(concat(      // pavé 2a × 2b × h, toutes arêtes arrondies
    [for (i=[0:m]) let(t=90*i/m, d=cc*(1-sin(t))) dsl_rr(z+cc*(1-cos(t)), a-d, b-d, r-d)],
    [for (i=[0:m]) let(t=90*i/m, d=cc*(1-cos(t))) dsl_rr(z+h-cc*(1-sin(t)), a-d, b-d, r-d)]));
// placement : +Z local -> d, +X local -> le plus près de h
function dsl_pose(M, p, d=[0,0,1], h=[1,0,0]) = let(w=dsl_u(d), a=abs(w*dsl_u(h)) > 0.99 ? [0,1,0] : h, e=dsl_u(a-(a*w)*w), f=cross(w, e))
    [[for (q=M[0]) p + q[0]*e + q[1]*f + q[2]*w], M[1]];
// tube balayé le long de P, rayon R (scalaire ou liste), alésage visible b aux deux bouts
function dsl_tan(P) = [for (i=[0:len(P)-1]) dsl_u(P[min(i+1, len(P)-1)] - P[max(i-1, 0)])];
function dsl_pt(T, i, acc) = i >= len(T) ? acc : dsl_pt(T, i+1, concat(acc, [dsl_u(acc[i-1] - (acc[i-1]*T[i])*T[i])]));
function dsl_tube(P, R, b=1.2, s=20, prof=5) = let(n=len(P), T=dsl_tan(P), u=abs(T[0][2]) > 0.9 ? [1,0,0] : [0,0,1],
    N=dsl_pt(T, 1, [dsl_u(u-(u*T[0])*T[0])]), an=function(i, r, dz=0) let(B=cross(T[i], N[i])) [for (j=[0:s-1]) P[i] + dz*T[i] + r*cos(360*j/s)*N[i] + r*sin(360*j/s)*B])
    dsl_loft(concat([an(0, b, prof), an(0, b)], [for (i=[0:n-1]) an(i, is_list(R) ? R[i] : R)], [an(n-1, b), an(n-1, b, -prof)]));
// plusieurs maillages en un seul polyèdre
module dsl_poly(M) let(offs = [for (i=0, a=0; i<len(M); a=a+len(M[i][0]), i=i+1) a])
    polyhedron(points=[for (m=M) each m[0]], faces=[for (k=[0:len(M)-1]) for (f=M[k][1]) [for (v=f) v+offs[k]]], convexity=10);

// ---------- petites pièces communes
// filet suggéré : profil en dents de scie de z0 à z1
function dsl_filet(r, z0, z1, pas=1.75, s=16) = let(n=floor((z1-z0)/pas)) dsl_rev(concat([[0,z0]], [for (i=[0:n-1]) each [[r-0.65, z0+i*pas], [r, z0+(i+0.5)*pas]]], [[r-0.65,z1],[0,z1]]), 0, s);
// vis à embase : appui en z = 0, tête vers +Z ; d = diamètre, L = longueur sous tête, s = cote sur plats
function dsl_vis(d, L, s) = [dsl_filet(d/2, -L, -L*0.35), dsl_rcyl(d/2-0.2, L*0.35+0.5, 0.2, 16, -L*0.35), dsl_rcyl(s*0.68, 1.8, 0.5, 24), dsl_hexa(s, d*0.75, 1.5)];
// vis cylindrique à empreinte creuse
function dsl_chc(d, L) = [dsl_rev([[0,-L],[d/2-0.3,-L],[d/2-0.3,0],[d*0.8,0],[d*0.8,d*0.95],[d*0.45,d*0.95],[d*0.45,d*0.4],[0,d*0.4]], 0.3, 18, 1)];
function dsl_poses(L, p, d=[0,0,1], h=[1,0,0]) = [for (m=L) dsl_pose(m, p, d, h)];
// connecteur électrique : embase en p, ouverture vers d, verrou du côté h
function dsl_conn(p, d, h, a=6.2, b=9, L=22) = dsl_poses([
    dsl_loft(concat([for (q=[[0,-1.2],[0.5,-0.4],[1.3,0],[L-0.8,0],[L-0.2,-0.3],[L,-0.7],[L-0.2,-1.5],[L-11,-1.6]]) dsl_rr(q[0], a+q[1], b+q[1], 2.6+q[1])])),
    dsl_bloc_r(a+1.1, b+1.1, 2.6, 3, 0.7, L*0.38),
    dsl_bloc_r(1.6, 3.2, L*0.62, 1.2, 0.6, L*0.36),
    dsl_bloc_r(a*0.35, 0.5, 8, 0.4, 0.2, L-12.5), dsl_bloc_r(0.5, b*0.55, 6, 0.4, 0.2, L-12.5)], p, d, h);
// embout cannelé pour raccord encliqueté : de 0 à L
function dsl_embout(p, d, L=22, r=4) = dsl_pose(dsl_rev([[0,-3],[r+1.8,-3],[r+1.8,1.5],[r,2.5],[r,L-9],[r+1.3,L-8],[r+1.3,L-6.5],[r,L-5],[r-0.4,L],[1.8,L],[1.8,L-6],[0,L-6]], 0.4, 20, 1), p, d);
// raccord encliqueté : p = bout d'embout, d = sens de sortie du tube ; verrou à deux touches
function dsl_raccord(p, d, h=[0,0,1]) = dsl_poses([
    dsl_rev([[0,-3],[5.4,-3],[5.4,-15],[6.9,-15],[7.6,-14],[7.6,-9],[6.8,-8],[6.8,2],[6,3.5],[6,9],[5,10],[0,10]], 0.4, 20, 1),
    dsl_bloc_r(8.9, 3.2, 8, 1.2, 0.7, -10)], p, d, h);
// écrou de conduite haute pression : z = 0 au cône, corps vers d (sens de sortie du tube)
function dsl_hexp(r, z, s=24) = [for (j=[0:s-1]) let(a=360*j/s, m=a-60*floor(a/60)-30, q=r*cos(30)/cos(m)) [q*cos(a), q*sin(a), z]];
function dsl_cer(r, z, s=24) = [for (j=[0:s-1]) [r*cos(360*j/s), r*sin(360*j/s), z]];
function dsl_ecrou_hp(p, d) = dsl_poses([dsl_loft([dsl_cer(3.2,-2), dsl_cer(7.05,-5), dsl_cer(7.05,-14), dsl_cer(7.6,-14.6), dsl_hexp(8.7,-14.6), dsl_hexp(9.81,-13.8), dsl_hexp(9.81,1.2), dsl_hexp(8.7,2)]), dsl_rev([[0,1],[8.2,1],[8.2,3.2],[6,4],[5.6,8],[0,8]], 0.6, 24, 2)], p, d);

// ============================================================ COTES GÉNÉRALES
function dsl_py(i) = -127.5 + 85*i;             // axes des cylindres et des injecteurs
DSL_TIPZ = -112;                                // bout de nez d'injecteur (dépasse sous la culasse)
DSL_CUL  = 110;                                 // hauteur de culasse
DSL_INU  = [cos(35), 0, sin(35)];               // direction de l'entrée haute pression d'injecteur
DSL_INO  = [0, 0, DSL_TIPZ+142];
function dsl_inj_e(i) = [0, dsl_py(i), 0] + DSL_INO + 34*DSL_INU;   // cône d'entrée
DSL_LEAKZ = 80;                                 // axe des tuyaux de retour de fuite
DSL_RAIL = [120, 25];                           // axe de la rampe (x, z)
DSL_RY0 = -172;  DSL_RY1 = 182;
DSL_DY = 14;                                    // décalage des sorties de rampe par rapport aux injecteurs
function dsl_rail_s(i) = [DSL_RAIL[0], dsl_py(i)+DSL_DY, DSL_RAIL[1]+33];
DSL_RIN = [DSL_RAIL[0]+33, -71, DSL_RAIL[1]];   // entrée de rampe (vient de la pompe)
DSL_LUG = [-50, 100];
DSL_P = [172, -110];                            // axe de la pompe (x, z)
DSL_PY = -148;                                  // plan des trois pistons
DSL_PHP = [DSL_P[0]+20, -118, DSL_P[1]+66];     // sortie haute pression de la pompe
DSL_PIN = [DSL_P[0]+15, -80, DSL_P[1]-14];      // arrivée basse pression (bout d'embout)
DSL_PRT = [DSL_P[0]-15, -80, DSL_P[1]-14];      // retour
DSL_F = [205, 84];                              // axe du filtre
DSL_FZ = -50;                                   // plan de joint du couvercle
DSL_M = [150, 312, -88];                        // module : dessus du réservoir
DSL_COLX = 120; DSL_COLZ = -62;                 // conduite de retour commune

// ============================================================ CONTEXTE TRANSLUCIDE
module dsl_pav(x0, x1, y0, y1, z0, z1, r=8) translate([(x0+x1)/2, (y0+y1)/2, (z0+z1)/2]) rbox([x1-x0, y1-y0, z1-z0], r, 16);
module dsl_moteur() difference() {
    union() {
        dsl_pav(-88, 90, -186, 186, -DSL_CUL, 0, 7);                                                    // culasse
        dsl_pav(-80, 84, -186, 186, -205, -DSL_CUL-0.5, 9);                                             // haut du bloc
        for (y=DSL_LUG) translate([84, y, -12]) rotate([0, 90, 0]) cylinder(r1=15, r2=12, h=20, $fn=40);  // bossages de rampe
    }
    for (i=[0:3]) translate([0, dsl_py(i), 0]) {
        translate([0, 0, -96]) cylinder(r=10.6, h=100, $fn=40);
        translate([0, 0, -125]) cylinder(r=4.3, h=40, $fn=24);
        translate([0, 0, -150]) cylinder(r1=30, r2=30, h=150-DSL_CUL, $fn=40);
        translate([-27, 0, -34]) cylinder(r=4.2, h=40, $fn=20);
    }
    for (y=DSL_LUG) translate([78, y, -12]) rotate([0, 90, 0]) cylinder(r=4.2, h=40, $fn=20);
}
module dsl_couvre_culasse() translate([-66, 0, 0.05]) hull() { linear_extrude(4) rrect(38, 360, 9, $fn=32); translate([0,0,30]) scale([1,1,1]) rbox([30, 350, 10], 4.5, 16); }
// plaque de distribution qui porte la pompe
module dsl_distribution() translate([0, -186.5, 0]) rotate([90, 0, 0]) linear_extrude(height=9) difference() {
    offset(r=10) offset(delta=-10) offset(r=-14) offset(delta=14) union() { translate([1, -102]) square([178, 206], center=true); translate([DSL_P[0], DSL_P[1]]) circle(66, $fn=96); }
    translate(DSL_P) { circle(27, $fn=64); for (a=[30, 150, 270]) rotate(a) translate([57, 0]) circle(4.3, $fn=24); }
}
// support du filtre
module dsl_support_filtre() difference() {
    union() { translate([DSL_F[0], DSL_F[1], -140]) cylinder(r=48.5, h=26, $fn=96); hull() { dsl_pav(84.5, 92, 64, 104, -160, -100, 3); dsl_pav(150, 164, 72, 96, -138, -116, 3); } }
    translate([DSL_F[0], DSL_F[1], -150]) cylinder(r=43.4, h=50, $fn=96);
}
module dsl_poulie_pompe() translate([DSL_P[0], -222, DSL_P[1]]) rotate([-90, 0, 0]) linear_extrude(height=20) difference() {
    union() { circle(41, $fn=96); for (k=[0:31]) rotate(k*11.25) translate([41, 0]) rrect(3.6, 4.4, 1, $fn=16); }
    circle(9, $fn=32); for (a=[0:72:288]) rotate(a) translate([25, 0]) circle(7.5, $fn=32); }
// portion de réservoir : enveloppe creuse, ouverture du module
module dsl_reservoir() difference() {
    dsl_pav(62, 238, 224, 398, -250, DSL_M[2], 22);
    dsl_pav(66, 234, 228, 394, -246, DSL_M[2]-4, 18);
    translate([DSL_M[0], DSL_M[1], DSL_M[2]-20]) cylinder(r=53, h=40, $fn=72);
}

// ============================================================ INJECTEURS (repère local : bout du nez à z = 0)
function dsl_meplat(z, r, f, s=40) = [for (j=[0:s-1]) [r*cos(360*j/s), max(-f, min(f, r*sin(360*j/s))), z]];
function dsl_inj_corps() = [
    dsl_rev([[0,54.5],[7.8,54.5],[9.4,56],[9.4,96],[8.4,97],[8.4,100],[9.4,101],[9.4,114.5],[12.4,115.5],[12.4,121.8],[0,121.8]], 0.6, 32),
    dsl_loft([for (q=[[121,9.2],[132,9.2]]) dsl_meplat(q[0], q[1], 8.7)]),
    dsl_rev([[0,131.3],[12,131.3],[12,150],[10.4,152.5],[0,152.5]], 0.8, 32),
    dsl_pose(dsl_rev([[0,2],[9,2],[9,13],[7.4,15],[7.4,17],[0,17]], 0.8, 32), DSL_INO-[0,0,DSL_TIPZ], DSL_INU),
    dsl_pose(dsl_filet(7, 16.5, 31.5), DSL_INO-[0,0,DSL_TIPZ], DSL_INU),
    dsl_pose(dsl_rev([[0,31],[6.3,31],[5.6,33],[3.4,34],[1.6,31],[0,31]], 0.2, 24, 1), DSL_INO-[0,0,DSL_TIPZ], DSL_INU)];
function dsl_inj_ecrous() = [                                                                    // écrou de nez et écrou d'électroaimant
    dsl_rev([[0,18],[6.9,18],[7.8,18.8],[7.8,30],[8.6,31.5],[8.6,48],[0,48]], 0.7, 32), dsl_hexa(17, 8, 47), dsl_hexa(23.5, 9, 152)];
function dsl_inj_nez() = [dsl_rev([[0,0],[1,0.15],[1.75,0.9],[2.1,2.2],[2.6,3.2],[3.5,5.2],[3.5,19],[0,19]], 0.4, 24)];
function dsl_inj_trous() = [for (a=[0:60:300]) dsl_pose(dsl_rcyl(0.32, 0.5, 0, 8), [1.08*cos(a), 1.08*sin(a), 0.85], [cos(a), sin(a), -0.75])];
function dsl_inj_plast() = concat([
    dsl_rev([[0,160.5],[12.2,160.5],[12.2,174],[10.6,177],[6,178.5],[5.4,181],[0,181]], 0.8, 32),
    dsl_rev([[0,180],[3.3,180],[3.3,184],[4,184.8],[4,186],[3.2,187.5],[1.4,187.5],[1.4,184],[0,184]], 0.3, 24)],
    dsl_conn([-8, 0, 168.5], [-1, 0, 0.18], [0, 0, 1], 5.4, 8, 24));
module dsl_x4(M) dsl_poly([for (i=[0:3]) each dsl_poses(M, [0, dsl_py(i), DSL_TIPZ])]);
module dsl_injecteurs()           dsl_x4(dsl_inj_corps());
module dsl_injecteurs_ecrous()    dsl_x4(dsl_inj_ecrous());
module dsl_injecteurs_nez()       dsl_x4(dsl_inj_nez());
module dsl_injecteurs_trous()     dsl_x4(dsl_inj_trous());
module dsl_injecteurs_plastique() dsl_x4(dsl_inj_plast());
module dsl_rondelles() dsl_x4([dsl_revc([[3.75,16],[8,16],[8,17.95],[3.75,17.95]], 0.35, 36, 2)]);
// brides à fourche : les branches glissent sur les méplats et appuient sur la collerette ; talon sur la culasse
module dsl_bride_2d(d=0) offset(delta=-d) difference() {
    offset(r=-3) offset(delta=3) offset(r=2.5) offset(delta=-2.5) difference() {
        union() { circle(17, $fn=64); hull() { translate([-27, 0]) circle(11, $fn=48); translate([-6, 0]) circle(13.5, $fn=48); translate([-36, 0]) rrect(8, 16, 3, $fn=32); } }
        hull() { circle(9.3, $fn=48); translate([30, 0]) square([1, 18.6], center=true); }
        translate([31, 0]) square([40, 50], center=true); }
    translate([-27, 0]) circle(4.6, $fn=32); }
module dsl_brides() for (i=[0:3]) translate([0, dsl_py(i), DSL_TIPZ+121.9]) {
    translate([0,0,0.8]) linear_extrude(height=6.9) dsl_bride_2d();
    linear_extrude(height=8.5) dsl_bride_2d(0.8);
    translate([-37, 0, -9.8]) linear_extrude(height=12, scale=1) rrect(6, 15, 2, $fn=24);
}
module dsl_brides_vis() dsl_poly([for (i=[0:3]) each dsl_poses(dsl_vis(8, 42, 13), [-27, dsl_py(i), DSL_TIPZ+130.5])]);

// ============================================================ RAMPE COMMUNE, CAPTEUR, RÉGULATEUR
function dsl_nipple(p, d) = dsl_poses([dsl_rev([[0,8],[13,8],[10.4,13],[9.6,17],[9.6,20],[7.4,21],[0,21]], 1.6, 24), dsl_filet(7, 20.5, 31), dsl_rev([[0,30.5],[6.2,30.5],[5.4,32.2],[3.4,33],[1.6,30],[0,30]], 0.2, 24, 1)], p, d);
module dsl_rampe() let(a=[DSL_RAIL[0], 0, DSL_RAIL[1]], L=DSL_RY1-DSL_RY0) dsl_poly(concat(
    [dsl_pose(dsl_rev([[0,0],[14.6,0],[15.6,1],[15.6,15],[12.6,20],[12.6,L-32],[15.6,L-27],[15.6,L-1],[14.6,L],[0,L]], 1.8, 56, 4), a+[0,DSL_RY0,0], [0,1,0])],
    [for (i=[0:3]) each dsl_nipple([DSL_RAIL[0], dsl_py(i)+DSL_DY, DSL_RAIL[1]], [0,0,1])],
    dsl_nipple([DSL_RAIL[0], DSL_RIN[1], DSL_RAIL[1]], [1,0,0]),
    [dsl_pose(dsl_rcyl(8.2, 20, 1.5, 32), a+[0,168,0], [0,0,-1]), dsl_embout(a+[0,168,-20], [0,0,-1], 20)]));     // sortie de retour, sous le régulateur
module dsl_rampe_pattes() for (y=DSL_LUG) translate([104, y, 0]) multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) for (e=[0, 0.8]) translate([0, 0, 0.8-e]) linear_extrude(height=8.4+2*e) offset(delta=-e) difference() {
    offset(r=-5) offset(delta=5) union() { translate([0, -12]) circle(12, $fn=48); translate([0, 25]) circle(17, $fn=64); translate([0, 4]) square([17, 30], center=true); }
    translate([0, -12]) circle(4.5, $fn=32); translate([0, 25]) circle(e == 0 ? 11 : 10.2, $fn=48); }
module dsl_rampe_vis() dsl_poly([for (y=DSL_LUG) each dsl_poses(dsl_vis(8, 30, 13), [114, y, -12], [1,0,0], [0,0,1])]);
DSL_CAPT = [DSL_RAIL[0], DSL_RY0, DSL_RAIL[1]];
module dsl_capteur_rampe() dsl_poly(dsl_poses([dsl_rcyl(8.5, 6, 0.5, 32, -4), dsl_hexa(24, 9, 1.5), dsl_rev([[0,10],[11.2,10],[11.2,20],[10,22],[0,22]], 0.8, 40)], DSL_CAPT, [0,-1,0]));
module dsl_capteur_rampe_plastique() dsl_poly(concat([dsl_pose(dsl_rev([[0,20],[9,20],[9,29],[0,29]], 0.8, 32), DSL_CAPT, [0,-1,0])], dsl_conn(DSL_CAPT-[0,27,0], [0,-1,0], [0,0,1], 5.6, 8.2, 19)));
DSL_REG = [DSL_RAIL[0], DSL_RY1, DSL_RAIL[1]];
module dsl_regulateur_rampe() dsl_poly(dsl_poses([dsl_rcyl(9, 6, 0.5, 32, -4), dsl_hexa(27, 9, 1.5), dsl_rcyl(11, 5, 0.6, 40, 9), dsl_rcyl(6, 4, 1, 32, 37.5)], DSL_REG, [0,1,0]));
module dsl_regulateur_rampe_plastique() dsl_poly(concat([dsl_pose(dsl_rev([[0,13],[14.6,13],[15.4,14],[15.4,36],[13.6,38.5],[0,38.5]], 1, 48), DSL_REG, [0,1,0])],
    [dsl_pose(dsl_bloc_r(8.5, 7.5, 8, 2.5, 1), DSL_REG+[0,26,11], [0,0,1])], dsl_conn(DSL_REG+[0,26,17], [0,0,1], [0,1,0], 5.6, 8.2, 20)));

// ============================================================ POMPE HAUTE PRESSION RADIALE, TROIS PISTONS À 120°
function dsl_rad(a) = [cos(a), 0, sin(a)];
DSL_PO = [DSL_P[0], 0, DSL_P[1]];
module dsl_pompe_hp() dsl_poly(concat(
    [dsl_pose(dsl_rev([[0,-186],[26.5,-186],[26.5,-176.5],[43,-176.5],[43,-129],[39,-125],[37,-109],[33,-105],[13,-104],[13,-102.5],[0,-102.5]], 2.2, 72, 4), DSL_PO, [0,1,0])],
    // carter coulé : un fût évasé par piston, nervures entre les fûts
    [for (a=[90, 210, 330]) dsl_pose(dsl_loft([for (q=[[24,27,24,10],[37,25,22,9],[40,22.5,20.5,8.5],[42.5,21,19.8,8],[45.4,20.6,19.6,8],[46,20,19,7.5]]) dsl_rr(q[0], q[1], q[2], q[3])]), DSL_PO+[0,DSL_PY,0], dsl_rad(a))],
    [for (a=[30, 150, 270], b=[-15, 15]) dsl_pose(dsl_bloc_r(1.8, 22, 9, 1.6, 1.5, 38), DSL_PO+[0,-151,0], dsl_rad(a+b), [-sin(a+b),0,cos(a+b)])],
    // bossages : sortie haute pression, vanne de dosage, arrivée et retour basse pression
    [dsl_pose(dsl_rev([[0,18],[15,18],[12.4,36],[11.4,44],[0,44]], 1.6, 40), DSL_PO+[20,-118,0], [0,0,1]),
     dsl_pose(dsl_rev([[0,24],[17,24],[15,37],[15,42],[0,42]], 1.6, 40), DSL_PO+[0,-115,0], [1,0,0])],
    [for (s=[-1,1]) dsl_pose(dsl_rev([[0,-112],[10.5,-112],[8,-101],[0,-101]], 1.2, 32), DSL_PO+[s*15,0,-14], [0,1,0])],
    dsl_poses(dsl_chc(5, 6), DSL_PO+[0,-104.6,24], [0,1,0]), dsl_poses(dsl_chc(5, 6), DSL_PO+[-22,-104.6,9], [0,1,0]), dsl_poses(dsl_chc(5, 6), DSL_PO+[22,-104.6,9], [0,1,0])));
module dsl_pompe_bride() translate([DSL_P[0], -186.2, DSL_P[1]]) mirror([0,0,1]) rotate([-90, 0, 0]) for (e=[0, 0.8]) translate([0, 0, 0.8-e]) linear_extrude(height=8.4+2*e) offset(delta=-e) difference() {
    offset(r=-10) offset(delta=10) union() { circle(46, $fn=96); for (a=[30, 150, 270]) rotate(a) translate([57, 0]) circle(10.5, $fn=40); }
    for (a=[30, 150, 270]) rotate(a) translate([57, 0]) circle(4.5, $fn=28); circle(24, $fn=64); }
module dsl_pompe_tetes() dsl_poly([for (a=[90, 210, 330]) each dsl_poses(concat(
    [dsl_bloc_r(20, 19, 12.5, 7, 1.4, 46.2), dsl_rev([[0,58],[10,58],[9,60.5],[0,60.5]], 0.8, 32), dsl_hexa(15, 6, 60)]), DSL_PO+[0,DSL_PY,0], dsl_rad(a))]);
module dsl_pompe_acier() dsl_poly(concat(
    [for (a=[90, 210, 330], x=[-13.5,13.5], y=[-12.5,12.5]) dsl_pose(dsl_pose(dsl_chc(5, 9)[0], [x, y, 58.6]), DSL_PO+[0,DSL_PY,0], dsl_rad(a))],
    [dsl_pose(dsl_hexa(19, 5, 43.6), DSL_PO+[20,-118,0], [0,0,1]), dsl_pose(dsl_filet(7, 48.4, 64), DSL_PO+[20,-118,0], [0,0,1]),
     dsl_pose(dsl_rev([[0,63.5],[6.2,63.5],[5.4,65.2],[3.4,66],[1.6,63],[0,63]], 0.2, 24, 1), DSL_PO+[20,-118,0], [0,0,1])],
    [for (p=[DSL_PIN, DSL_PRT]) dsl_embout(p-[0,21,0], [0,1,0], 21)],
    [dsl_pose(dsl_rev([[0,-226],[7.5,-226],[7.5,-206],[10,-190],[10,-185],[0,-185]], 0.6, 32), DSL_PO, [0,1,0]), dsl_pose(dsl_hexa(19, 7, -229), DSL_PO, [0,1,0])]));
module dsl_pompe_hp_vis() dsl_poly([for (a=[30, 150, 270]) each dsl_poses(dsl_vis(8, 24, 13), DSL_PO+57*dsl_rad(a)+[0,-176.6,0], [0,1,0])]);
DSL_VD = DSL_PO+[42,-115,0];
module dsl_vanne_dosage() dsl_poly(concat(dsl_poses([dsl_rcyl(8, 8, 1, 32, -7), dsl_loft([for (q=[[0.2,0.8],[0.9,0],[4,0],[4.6,0.6]]) let(o=q[1]) [for (j=[0:47]) let(t=360*j/48, r=13.6+6.4*pow(abs(cos(t)),6)-o) [r*cos(t), r*sin(t), q[0]]]])], DSL_VD, [1,0,0], [0,0,1]),
    [for (s=[-1,1]) each dsl_poses(dsl_chc(4.4, 6), DSL_VD+[4.7,0,0]+s*16.3*[0,0,1], [1,0,0])]));
module dsl_vanne_dosage_plastique() dsl_poly(concat([dsl_pose(dsl_rev([[0,4],[12,4],[12.6,5],[12.6,24],[10.5,27.5],[0,28]], 1.2, 44), DSL_VD, [1,0,0])], [dsl_pose(dsl_bloc_r(7, 8.6, 9, 2.5, 1, 6), DSL_VD+[15.5,0,0], [0,0,1])], dsl_conn(DSL_VD+[15.5,0,14], [0,0,1], [1,0,0], 5.6, 8.2, 20)));

// ============================================================ CONDUITES HAUTE PRESSION (acier Ø 6, cintrage R 18 au moins)
DSL_RHP = 18;
function dsl_hpi_l(i) = [dsl_rail_s(i), dsl_rail_s(i)+[0,0,56], dsl_inj_e(i)+42*DSL_INU, dsl_inj_e(i)];
DSL_HPP_L = [DSL_PHP, [DSL_PHP[0], DSL_PHP[1], -8], [DSL_PHP[0], DSL_RIN[1], DSL_RIN[2]], DSL_RIN];
// extrémités refoulées : cône d'étanchéité et collerette sous l'écrou
function dsl_hp_mesh(L, R=DSL_RHP) = let(F=dsl_fil(L, R, 10), n=len(F), a=dsl_u(F[1]-F[0]), b=dsl_u(F[n-2]-F[n-1]),
    P=concat([F[0], F[0]+1.6*a, F[0]+3.2*a, F[0]+4.4*a], [for (i=[1:n-2]) F[i]], [F[n-1]+4.4*b, F[n-1]+3.2*b, F[n-1]+1.6*b, F[n-1]]))
    dsl_tube(P, concat([2.6, 4.6, 4.6, 3], [for (i=[1:n-2]) 3], [3, 4.6, 4.6, 2.6]), 1.2, 20);
echo(longueurs_hp=[for (i=[0:3]) dsl_long(dsl_fil(dsl_hpi_l(i), DSL_RHP, 10))], pompe=dsl_long(dsl_fil(DSL_HPP_L, DSL_RHP, 10)));
echo(rayons_hp=dsl_rcint(dsl_hpi_l(0), DSL_RHP), pompe=dsl_rcint(DSL_HPP_L, DSL_RHP));
module dsl_conduites_hp_inj() dsl_poly([for (i=[0:3]) dsl_hp_mesh(dsl_hpi_l(i))]);
module dsl_conduites_hp_inj_ecrous() dsl_poly([for (i=[0:3]) each concat(dsl_ecrou_hp(dsl_rail_s(i)+[0,0,6], [0,0,1]), dsl_ecrou_hp(dsl_inj_e(i)+6*DSL_INU, DSL_INU))]);
module dsl_conduite_hp_pompe() dsl_poly([dsl_hp_mesh(DSL_HPP_L)]);
module dsl_conduite_hp_pompe_ecrous() dsl_poly(concat(dsl_ecrou_hp(DSL_PHP+[0,0,6], [0,0,1]), dsl_ecrou_hp(DSL_RIN+[6,0,0], [1,0,0])));

// ============================================================ RETOUR DE FUITE DES INJECTEURS (tuyau souple tressé Ø 7)
DSL_TEE2 = [DSL_COLX, 232, DSL_COLZ];           // arrivée des retours d'injecteurs sur la conduite commune
function dsl_lk(i, dy=0) = [0, dsl_py(i)+dy, DSL_LEAKZ];
module dsl_retour_fuite() dsl_poly(concat(
    [for (i=[0:2]) dsl_tube(dsl_fil([dsl_lk(i,12), dsl_lk(i,24), dsl_lk(i,42.5)+[0,0,9], dsl_lk(i+1,-24), dsl_lk(i+1,-12)], 30, 6), 3.6, 2, 18)],
    [dsl_tube(dsl_fil([dsl_lk(3,12), [0, 232, DSL_LEAKZ], [0, 232, DSL_COLZ], DSL_TEE2-[14,0,0]], 28, 10), 3.6, 2, 18)]));
module dsl_retour_fuite_agrafes() dsl_poly([for (i=[0:3]) each concat(
    [dsl_pose(dsl_rev([[0,76.2],[4.1,76.2],[4.1,71],[6.4,71],[6.4,78],[5.6,80],[5.6,84],[4.6,85.5],[0,85.5]], 0.6, 24, 2), [0, dsl_py(i), 0]),
     dsl_pose(dsl_bloc_r(8.2, 3.2, 3.4, 1.4, 0.7, 72.5), [0, dsl_py(i), 0])],
    [for (s = i == 0 ? [1] : [-1,1]) dsl_pose(dsl_rev([[0,0],[3.9,0],[3.9,10],[4.7,11],[4.7,12.5],[4.7,17],[0,17]], 0.4, 18, 1), [0, dsl_py(i), DSL_LEAKZ], [0,s,0])])]);

// ============================================================ FILTRE À GAZOLE
DSL_FO = [DSL_F[0], DSL_F[1], 0];
module dsl_boitier_filtre() dsl_poly(concat(
    [dsl_pose(dsl_revc([[3,-184],[30,-184],[40.5,-176],[42.5,-60],[46,-57],[46,DSL_FZ-0.3],[39.6,DSL_FZ-0.3],[39.6,-58],[38.4,-174],[29,-181],[3,-181]], 1.4, 64, 3), DSL_FO)],
    [for (a=[0:30:330]) dsl_pose(dsl_bloc_r(1.1, 1.6, 34, 0.9, 0.8, -176), DSL_FO+40.8*[cos(a),sin(a),0], [0,0,1], [cos(a),sin(a),0])],
    [for (a=[45:90:315]) dsl_pose(dsl_rev([[0,-72],[3,-72],[5.6,-63],[5.6,DSL_FZ-0.3],[0,DSL_FZ-0.3]], 0.6, 24), DSL_FO+48*[cos(a),sin(a),0])]));
module dsl_purge_filtre() dsl_poly(concat(dsl_poses([dsl_rcyl(4, 12, 0.6, 24, 0), dsl_rcyl(7.5, 6, 1, 24, 6), dsl_bloc_r(9.5, 1.6, 6, 1.4, 0.7, 6)], [DSL_F[0]+21, DSL_F[1], -183.5], [0,0,-1])));
DSL_FIN = [DSL_F[0], DSL_F[1]+66, -33];         // bouts d'embout du couvercle : arrivée et départ
DSL_FOU = [DSL_F[0], DSL_F[1]-66, -33];
module dsl_couvercle_filtre() dsl_poly(concat(
    [dsl_pose(dsl_rev([[0,DSL_FZ],[46,DSL_FZ],[46,-45],[43,-43],[42,-28],[37,-22.5],[16,-20.5],[14,-15],[0,-15]], 1.8, 64, 3), DSL_FO)],
    [for (a=[45:90:315]) dsl_pose(dsl_rev([[0,DSL_FZ],[6,DSL_FZ],[6,-43.5],[0,-43.5]], 0.6, 24), DSL_FO+48*[cos(a),sin(a),0])],
    [for (a=[22.5:45:337.5]) dsl_pose(dsl_bloc_r(12, 1.1, 5, 1, 0.7, -25.5), DSL_FO+26*[cos(a),sin(a),0], [0,0,1], [cos(a),sin(a),0])],
    [for (s=[-1,1]) dsl_pose(dsl_rev([[0,34],[10.5,34],[8.5,44.5],[0,44.5]], 1, 32), [DSL_F[0],DSL_F[1],-33], [0,s,0])],
    [dsl_embout(DSL_FIN-[0,22,0], [0,1,0], 22), dsl_embout(DSL_FOU+[0,22,0], [0,-1,0], 22)]));
module dsl_couvercle_vis() dsl_poly(concat([for (a=[45:90:315]) each dsl_poses(dsl_chc(5, 16), DSL_FO+48*[cos(a),sin(a),0]+[0,0,-43.4])], [dsl_pose(dsl_hexa(13, 6, -15), DSL_FO), dsl_pose(dsl_rcyl(3.4, 5, 0.6, 24, -9.5), DSL_FO)]));
// élément : papier plissé (60 plis), flasques, grille intérieure
module dsl_cartouche() let(n=60) dsl_poly([dsl_pose(dsl_loft([for (v=[[-168,1],[-168,0],[-62,0],[-62,1]]) [for (k=[0:n-1]) for (q=[[0,35.2],[0.12,35.2],[0.5,27.5],[0.62,27.5]]) let(a=360*(k+q[0])/n, u=v[1] == 1 ? 10 : q[1]) [u*cos(a), u*sin(a), v[0]]]], true), DSL_FO)]);
module dsl_cartouche_flasques() dsl_poly([for (z=[-172, -62.5]) dsl_pose(dsl_revc([[9,z],[36.4,z],[36.4,z+5],[9,z+5]], 1, 64), DSL_FO)]);
module dsl_joint_couvercle() dsl_poly([dsl_pose(dsl_revc([[37.2,-54.6],[39.5,-54.6],[39.5,-52],[37.2,-52]], 1, 72), DSL_FO)]);
// réchauffeur vissé dans le couvercle, capteur d'eau au fond du bol
DSL_HT = [DSL_F[0]+41, DSL_F[1], -36];
module dsl_rechauffeur() dsl_poly(concat(dsl_poses([dsl_rcyl(7, 14, 1, 32, -11), dsl_rcyl(10.8, 4, 1, 40, 2), dsl_rev([[0,5],[9,5],[9,14],[0,14]], 1, 36)], DSL_HT, [1,0,0]), dsl_conn(DSL_HT+[12,0,0], [1,0,0], [0,0,1], 5.6, 8.2, 20)));
module dsl_rechauffeur_ecrou() dsl_poly([dsl_pose(dsl_hexa(22, 6, 5.5), DSL_HT, [1,0,0])]);
module dsl_capteur_eau() dsl_poly(concat(dsl_poses([dsl_rcyl(2.7, 14, 0.4, 24, -10), dsl_rcyl(10.5, 4, 1, 40, 0.2), dsl_hexa(19, 7, 3.8), dsl_rcyl(8.4, 8, 1, 32, 10)], DSL_FO+[0,0,-184], [0,0,-1]), dsl_conn(DSL_FO+[0,0,-200], [0,0,-1], [1,0,0], 5.4, 7.6, 16)));
module dsl_capteur_eau_sondes() dsl_poly([for (s=[-1,1]) dsl_pose(dsl_rcyl(0.9, 7, 0.4, 16, -1), DSL_FO+[s*1.4,0,-176])]);

// ============================================================ MODULE DE GAVAGE (dans le réservoir)
DSL_MA = [DSL_M[0]+22, DSL_M[1]-50, DSL_COLZ];   // bout d'embout d'aller, vers -Y
DSL_MR = [DSL_COLX, DSL_M[1]-50, DSL_COLZ];      // bout d'embout de retour, dans l'axe de la conduite commune
module dsl_module_platine() let(o=DSL_M) dsl_poly(concat(
    [dsl_pose(dsl_rev([[0,-7],[50,-7],[50,0.4],[58,0.4],[58,3.6],[45,3.6],[43,8],[38,10],[0,11]], 1.2, 64, 3), o)],
    [for (p=[DSL_MA, DSL_MR]) dsl_tube(dsl_fil([[p[0], o[1]-10, o[2]+6], [p[0], o[1]-10, p[2]], [p[0], p[1]+16, p[2]]], 9, 8), 5.6, 2, 24)],
    [for (p=[DSL_MA, DSL_MR]) dsl_embout(p+[0,20,0], [0,-1,0], 20)],
    [for (a=[0:45:315]) dsl_pose(dsl_bloc_r(7, 1, 4, 0.9, 0.6, 8), o+34*[cos(a),sin(a),0], [0,0,1], [cos(a),sin(a),0])],
    [dsl_pose(dsl_bloc_r(9, 13, 10, 3, 1.2, 8), o+[0,22,0])], dsl_conn(o+[0,27,13], [0,1,0], [0,0,1], 5.6, 10, 18)));
module dsl_module_bague() translate(DSL_M+[0,0,3.7]) for (e=[0, 0.6]) translate([0,0,0.6-e]) linear_extrude(height=2.6+2*e) offset(delta=-e) difference() {
    union() { circle(60, $fn=96); for (a=[0:30:330]) rotate(a) translate([60, 0]) rrect(9, 11, 2, $fn=20); } circle(47, $fn=96); }
module dsl_module_bol() let(o=DSL_M) dsl_poly(concat(
    [dsl_pose(dsl_revc([[2,-146],[41,-146],[44,-142],[45,-50],[43,-50],[41.6,-141],[2,-143]], 1, 72), o)],
    [for (a=[0:45:315]) dsl_pose(dsl_bloc_r(1.2, 2, 80, 1, 0.8, -140), o+44*[cos(a),sin(a),0], [0,0,1], [cos(a),sin(a),0])],
    [for (s=[-1,1]) dsl_pose(dsl_rcyl(4.6, 26, 1, 24, -68), o+[s*36,0,0])],
    [dsl_pose(dsl_bloc_r(4, 9, 34, 2, 1, -100), o+[47,0,0])]));
module dsl_module_pompe() let(o=DSL_M+[0,6,0]) dsl_poly(concat([dsl_pose(dsl_rev([[0,-138],[19,-138],[19,-38],[0,-38]], 1.5, 48), o)], [for (s=[-1,1]) dsl_pose(dsl_rcyl(4.1, 62, 0.5, 20, -68), DSL_M+[s*36,0,0])]));
module dsl_module_tete_pompe() let(o=DSL_M+[0,6,0]) dsl_poly([dsl_pose(dsl_rev([[0,-46],[20.4,-46],[20.4,-33],[17,-29],[0,-29]], 1.2, 48), o), dsl_tube(dsl_fil([o+[8,0,-30], o+[8,0,-20], o+[20,-8,-16], o+[20,-8,-5]], 6, 6), 4, 2, 20)]);
module dsl_module_jauge() let(o=DSL_M) dsl_poly([dsl_tube(dsl_fil([o+[48,0,-76], o+[58,0,-76], o+[60,26,-88], o+[60,58,-100]], 8, 6), 1.4, 0.4, 12, 1)]);
module dsl_module_flotteur() let(o=DSL_M) dsl_poly([dsl_pose(dsl_bloc_r(8, 15, 13, 5, 3, -6), o+[60,58,-100])]);
module dsl_module_crepine() let(o=DSL_M) dsl_poly([dsl_pose(dsl_bloc_r(48, 26, 8, 12, 3.8, -153.7), o)]);

// ============================================================ CONDUITES BASSE PRESSION (polyamide Ø 8) ET RETOURS
DSL_RBP = 20;
DSL_TEE1 = [DSL_COLX, 168, DSL_COLZ];           // retour du régulateur de rampe sur la conduite commune
DSL_RGE = [DSL_RAIL[0], 168, DSL_RAIL[1]-40];   // bout d'embout de retour de la rampe
DSL_A1 = [DSL_MA-[0,8,0], DSL_MA-[0,40,0], DSL_FIN+[0,42,0], DSL_FIN+[0,8,0]];
DSL_A2 = [DSL_FOU-[0,8,0], DSL_FOU-[0,46,0], DSL_PIN+[0,46,0], DSL_PIN+[0,8,0]];
DSL_R1 = [DSL_PRT+[0,8,0], DSL_PRT+[0,40,0], [DSL_COLX, 14, DSL_COLZ], DSL_MR-[0,8,0]];
echo(rayons_bp=[for (L=[DSL_A1, DSL_A2, DSL_R1]) dsl_rcint(L, DSL_RBP)]);
module dsl_conduites_aller()  dsl_poly([for (L=[DSL_A1, DSL_A2]) dsl_tube(dsl_fil(L, DSL_RBP, 10), 4, 2.8, 24)]);
module dsl_conduites_retour() dsl_poly([dsl_tube(dsl_fil(DSL_R1, DSL_RBP, 10), 4, 2.8, 24), dsl_tube([DSL_RGE-[0,0,8], DSL_TEE1+[0,0,12]], 4, 2.8, 24)]);
function dsl_te(p, d) = concat([for (s=[-1,1]) dsl_pose(dsl_rev([[0,-1],[5.6,-1],[5.6,13],[6.3,14],[6.3,18],[0,18]], 0.5, 24, 2), p, [0,s,0])], [dsl_pose(dsl_rev([[0,0],[5.4,0],[5.4,11],[6,12],[6,17],[0,17]], 0.5, 24, 2), p, d)]);
module dsl_conduites_raccords() dsl_poly(concat(
    dsl_raccord(DSL_MA, [0,-1,0]), dsl_raccord(DSL_MR, [0,-1,0]), dsl_raccord(DSL_FIN, [0,1,0]), dsl_raccord(DSL_FOU, [0,-1,0]),
    dsl_raccord(DSL_PIN, [0,1,0]), dsl_raccord(DSL_PRT, [0,1,0]), dsl_raccord(DSL_RGE, [0,0,-1], [0,1,0]),
    dsl_te(DSL_TEE1, [0,0,1]), dsl_te(DSL_TEE2, [-1,0,0])));
