// Thème CHAUFFAGE ET DISTRIBUTION D'AIR — bloc de chauffage et de climatisation placé sous la planche de bord.
// Repère : X vers l'avant (tablier), Y vers la gauche (conducteur), Z vers le haut. Unités : mm. Tout est modélisé monté.
// Chemin de l'air : entrée ou recyclage (dessus du pulseur), filtre, pulseur, évaporateur, volet de mélange,
// radiateur de chauffage et chauffage électrique, chambre de mélange, puis volets de dégivrage, d'aération et de pieds.
// Repris tels quels : pulseur, résistance et évaporateur de la vue « climatisation », faisceau du radiateur de la vue « refroidissement »,
// filtre, couvercle et volet de recyclage de la vue « filtre d'habitacle ». Contenu propre à cette vue : préfixe ch_.
include <climatisation.scad>
use <filtre_habitacle_ve.scad>

CH_BL = [10, -305];                      // axe du pulseur
CH_W = 105;                              // demi-largeur du corps central
CH_E = 2.4;                              // paroi
CH_MEL = [-44, 488];  CH_DEG = [-65, 660];  CH_AER = [-140, 638];  CH_PIED = [-151, 562];   // axes des volets [x, z]
CH_RC = [-74, 424];                      // centre du radiateur de chauffage [x, z]
CH_CT = [-108, 424];                     // centre du chauffage électrique [x, z]
CH_N = [-0.511, 0.859];                  // normale de la bouche d'aération

// ============================================================ OUTILS
function ch_u(v) = v/norm(v);
// contour [x, y, rayon] -> points, nombre fixe par angle
function ch_cong(P, m=5) = let(n=len(P)) [for (i=[0:n-1]) let(p=[P[i][0],P[i][1]], a=P[(i+n-1)%n], b=P[(i+1)%n], u=ch_u([a[0],a[1]]-p), v=ch_u([b[0],b[1]]-p),
    r=P[i][2], th=acos(max(-1,min(1,u*v))), d=r/tan(th/2), c=p+ch_u(u+v)*r/sin(th/2), f=180-th, A=p+u*d-c, B=p+v*d-c)
    each [for (k=[0:m]) c + (sin((1-k/m)*f)*A + sin(k/m*f)*B)/sin(f)]];
// décalage vers l'intérieur d'un contour direct
function ch_ins(Q, d) = let(n=len(Q)) [for (i=[0:n-1]) let(t1=ch_u(Q[i]-Q[(i+n-1)%n]), t2=ch_u(Q[(i+1)%n]-Q[i]), n1=[-t1[1],t1[0]], n2=[-t2[1],t2[0]]) Q[i] + (n1+n2)*d/(1+n1*n2)];
// solide de section Q (plan x, z) entre y0 et y1, arêtes de bout arrondies de b0 et b1
function ch_sol(Q, y0, y1, e=0, b0=0, b1=0, m=3) = let(
    L = concat(b1>0 ? [for (k=[0:m]) let(a=90*k/m) [y1-b1*(1-cos(a)), e+b1*(1-sin(a))]] : [[y1,e]],
               b0>0 ? [for (k=[m:-1:0]) let(a=90*k/m) [y0+b0*(1-cos(a)), e+b0*(1-sin(a))]] : [[y0,e]]))
    rfm_loft([for (l=L) let(R=ch_ins(Q,l[1])) [for (p=R) [p[0], l[0], p[1]]]]);
module ch_xz(y0, y1) translate([0,y1,0]) rotate([90,0,0]) linear_extrude(height=y1-y0) children();   // 2D (x, z) étendu en y
// conduit : anneaux [centre, U, V, largeur, hauteur, rayon] ; U x V dans le sens du trajet
function ch_conduit(R, d=0) = rfm_loft([for (r=R) [for (p=rfm_rr(r[3]-2*d, r[4]-2*d, max(r[5]-d,0.6), 5)) r[0] + r[1]*p[0] + r[2]*p[1]]]);
function ch_bez(a, b, c, d, n=16) = [for (i=[0:n]) let(t=i/n) pow(1-t,3)*a + 3*pow(1-t,2)*t*b + 3*(1-t)*t*t*c + pow(t,3)*d];
module ch_vis(p, d, r=2.2, l=14, s=7, h=4.5) rfm(rfm_vis(p, d, r, l, s, h));

// ============================================================ CARTER CENTRAL : contour de la section
CH_C = ch_cong([[-196,386,4],[-150,386,3.5],[-150,342,12],[22,342,20],[45,328,8],[75,328,8],[98,342,10],[136,342,14],[136,590,18],[114,606,12],[-32,606,8],
    [-32,684,3.2],[-98,684,3.2],[-101,664,4],[-112,690,3.2],[-196,640,4]]);
module ch_c2d(d=0) { if (d>=0) polygon(ch_ins(CH_C, d)); else offset(r=-d, $fn=32) polygon(CH_C); }
CH_VIS = [[143,392],[143,560],[48,613],[-203,446],[-203,600],[-96,335],[4,335],[118,335]];     // vis d'assemblage des coquilles
module ch_cloisons2d() {
    translate([-45,572]) square([2,33]);  translate([-45,343]) square([2,62]);                 // passage froid, passage chaud
    translate([-119,499]) square([68,2]);                                                      // dessus du radiateur
    for (x=[39,79]) translate([x,325]) square([2,21.62]); translate([59,601.38]) square([2,8]);   // appuis de l'évaporateur
    translate([-152,384]) square([2.2,171]);                                                   // canal des pieds
}
module ch_collerette2d() difference() {
    union() { ch_c2d(-6); for (p=CH_VIS) translate(p) circle(6.5, $fn=28); }
    ch_c2d(0.6);
    translate([-110,672]) square([90,40]); translate([-160,640]) rotate(30.8) translate([-60,18]) square([130,60]); translate([-230,300]) square([84,92]); translate([-124,689]) square([30,20]);
}
module ch_trous_axes(y0, y1) for (p=[CH_MEL,CH_DEG,CH_AER,CH_PIED]) translate([p[0],y0,p[1]]) rotate([-90,0,0]) cylinder(r=4.35, h=y1-y0, $fn=28);
module ch_bouches() {                                                                          // dégivrage, aération, pieds
    translate([-65,0,684]) cube([59,2*CH_W-7,8], center=true);
    translate([-154,0,665]) rotate([0,-30.8,0]) cube([88,2*CH_W-7,8], center=true);
    translate([-172.7,0,386]) cube([40.5,2*CH_W-7,8], center=true);
}
CH_BOSS_G = [[-39,515],[-2,515],[-135,665],[-88,668]];                                          // bossages des moteurs de volets
module ch_coquille_g() difference() {
    union() {
        difference() { rfm(ch_sol(CH_C, 0, CH_W, 0, 0, 3)); rfm(ch_sol(CH_C, -1, CH_W-CH_E, CH_E)); }
        intersection() { ch_xz(0, CH_W-1) ch_cloisons2d(); ch_xz(0, CH_W-1) ch_c2d(1); }
        ch_xz(0.05, 3) ch_collerette2d();
        for (p=CH_VIS) translate([p[0],0.05,p[1]]) rotate([-90,0,0]) cylinder(r=5, h=9, $fn=28);
        for (p=CH_BOSS_G) translate([p[0],CH_W-1.5,p[1]]) rotate([-90,0,0]) cylinder(r1=5.5, r2=4.4, h=16.4, $fn=24);
        for (z=[430,470,510,545]) translate([84,CH_W-0.5,z]) cube([50,3,2]);                   // nervures
        for (x=[-20,0,20]) translate([x,CH_W-0.5,352]) cube([2,3,60]);
        translate([-65,CH_W-0.5,626]) cube([30,2.4,2]);
    }
    ch_trous_axes(90, 130);  ch_bouches();
    translate([CH_RC[0],CH_W,CH_RC[1]]) cube([39,14,144], center=true);
    translate([CH_CT[0],CH_W,CH_CT[1]]) cube([19,14,134], center=true);
    translate([60,CH_W,579]) cube([48,14,30], center=true);                                    // tubes de l'évaporateur
    for (p=[[33,372,4.2],[-116,548,4.2],[0,580,6.6]]) translate([p[0],90,p[1]]) rotate([-90,0,0]) cylinder(r=p[2], h=40, $fn=24);
    for (p=CH_VIS) translate([p[0],-1,p[1]]) rotate([-90,0,0]) cylinder(r=2.25, h=20, $fn=16);
    for (p=CH_BOSS_G) translate([p[0],CH_W+2,p[1]]) rotate([-90,0,0]) cylinder(r=2.25, h=30, $fn=16);
}
// volute du pulseur : spirale fermée, puis canal droit vers l'évaporateur
CH_SP = [for (i=[0:71]) let(a=30+5*i, r=83+39*i/72) CH_BL + r*[cos(a), sin(a)]];
function ch_plan(Q, z0, z1, e, b) = rfm_loft([for (l=concat(b>0 ? [for (k=[0:3]) let(a=30*k) [z0+b*(1-cos(a)), e+b*(1-sin(a))]] : [[z0,e]], b>0 ? [for (k=[3:-1:0]) let(a=30*k) [z1-b*(1-cos(a)), e+b*(1-sin(a))]] : [[z1,e]]))
    let(R=ch_ins(Q,l[1])) [for (p=R) [p[0],p[1],l[0]]]]);
function ch_canal(d, y0, y1) = ch_conduit([for (i=[0:7]) let(t=i/7, s=t*t*(3-2*t), y=y0+(y1-y0)*t, x0=65+19*s, x1=132+2*s, z0=452-104*s, z1=541+59*s) [[(x0+x1)/2,y,(z0+z1)/2],[0,0,1],[1,0,0],z1-z0,x1-x0,5]], d);
module ch_coquille_d() difference() {
    union() {
        difference() {
            union() { rfm(ch_sol(CH_C, -CH_W, 0, 0, 3, 0)); rfm(ch_plan(CH_SP, 452, 541, 0, 4)); rfm(ch_conduit([for (y=[-300,-161.9]) [[98.5,y,496.5],[0,0,1],[1,0,0],89,67,5]])); rfm(ch_canal(0,-162,-104)); }
            rfm(ch_sol(CH_C, -CH_W+CH_E, 1, CH_E)); rfm(ch_plan(CH_SP, 454.4, 538.6, CH_E, 0)); rfm(ch_conduit([for (y=[-299,-161.8]) [[98.5,y,496.5],[0,0,1],[1,0,0],89,67,5]], CH_E)); rfm(ch_canal(CH_E,-162,-100));
        }
        intersection() { ch_xz(-CH_W+1, 0) ch_cloisons2d(); ch_xz(-CH_W+1, 0) ch_c2d(1); }
        ch_xz(-3, -0.05) ch_collerette2d();
        for (p=CH_VIS) translate([p[0],-12,p[1]]) rotate([-90,0,0]) cylinder(r=5, h=11.95, $fn=28);
        translate([60,-50,311]) cylinder(r=9, h=18.5, $fn=32);                 // embout d'évacuation
        for (a=[90,210,330]) hull() for (q=[82,96]) translate([CH_BL[0]+q*cos(a), CH_BL[1]+q*sin(a), 452.05]) cylinder(r=5, h=13, $fn=24);     // bossages du pulseur
    }
    translate([60,-50,290]) cylinder(r=7, h=45, $fn=28);
    ch_trous_axes(-103.6, -90);  ch_bouches();
    translate([CH_BL[0],CH_BL[1],440]) cylinder(r=77.5, h=30, $fn=96);
    translate([CH_BL[0],CH_BL[1],530]) cylinder(r=66, h=30, $fn=96);
    translate([98,-190,450]) cube([57,43,12], center=true);
    for (a=[90,210,330]) translate([CH_BL[0]+96*cos(a), CH_BL[1]+96*sin(a), 445]) cylinder(r=2.45, h=18, $fn=16);
    for (s=[-1,1]) translate([98+s*33,-190,445]) cylinder(r=2.25, h=14, $fn=16);
    for (p=CH_VIS) translate([p[0],-10,p[1]]) rotate([-90,0,0]) cylinder(r=2.25, h=20, $fn=16);
}
module ch_vis_coquilles() rfm(rfm_j([for (p=CH_VIS) rfm_vis([p[0],9.1,p[1]],[0,-1,0],2.2,18,7,4.5)]));
module ch_joint_coquilles() ch_xz(-0.04, 0.04) difference() { ch_c2d(0.6); ch_c2d(2); }
// obturateurs des logements non utilisés
module ch_obt(c, w, h) translate([c[0],CH_W+0.05,c[1]]) rotate([-90,0,0]) { rfm(rfm_box(w-1.5,h+9,0,2.4,3,0.4,0.8)); for (x=[-1,1]) translate([0,x*h/4,2]) cube([w-7,2,2.4], center=true); }
module ch_obturateur_ctp() ch_obt(CH_CT, 23, 134);

// ============================================================ BOÎTIER D'ENTRÉE D'AIR (repère local : axe du pulseur)
CH_B = ch_cong([[-128,541.1,5],[112,541.1,5],[112,772,8],[-10,772,8],[-128,655,10]]);
CH_S0 = [-10,772];  CH_SD = [-0.7101,-0.7041];
module ch_bl() translate([CH_BL[0],CH_BL[1],0]) children();
module ch_entree() ch_bl() difference() {
    union() {
        difference() { rfm(ch_sol(CH_B, -116, 116, 0, 4, 4)); rfm(ch_sol(CH_B, -113.6, 113.6, CH_E)); }
        for (s=[-1,1]) translate([-126, s>0 ? 98.5 : -114, 581.6]) cube([236,15.5,2.8]);        // glissières du filtre
        for (s=[-1,1], x=[-60,10,80]) translate([x-1, s>0 ? 115.5 : -119, 620]) cube([2,3.5,120]);
        for (x=[-100,95], s=[-1,1]) translate([x, s*113, 541.1]) hull() { cylinder(r=5, h=3, $fn=24); translate([0,s*9,0]) cylinder(r=5, h=3, $fn=24); }
    }
    translate([0,0,535]) cylinder(r=74, h=12, $fn=96);
    translate([-128,0,600]) cube([16,208,39], center=true);
    translate([53,0,772]) cube([90,180,12], center=true);
    for (k=[-2:2]) translate([CH_S0[0]+CH_SD[0]*74, k*35, CH_S0[1]+CH_SD[1]*74]) rotate([0,-44.76,0]) cube([90,30,12], center=true);
    translate([-13.5,108,757]) rotate([-90,0,0]) cylinder(r=6, h=14, $fn=28);
    for (x=[-100,95], s=[-1,1]) translate([x,s*122,540]) cylinder(r=2.3, h=6, $fn=16);
}
module ch_entree_vis() ch_bl() rfm(rfm_j([for (x=[-100,95], s=[-1,1]) rfm_vis([x,s*122,544.2],[0,0,-1],2.2,3,7,4.5)]));
module ch_f() translate([CH_BL[0]+700, CH_BL[1]+280, -175]) children();                         // vue « filtre d'habitacle » ramenée à notre pulseur
module ch_joint_entree() translate([0,0,-11.15]) ch_f() fhv() fhv_joint_entree();
module ch_filtre(k) ch_f() { if (k==0) fhv_filtre_pollen(); if (k==1) fhv_filtre_charbon(); if (k==2) fhv_filtre_support(); if (k==3) fhv_filtre_cadre(); if (k==4) fhv_filtre_languette(); if (k==5) fhv_filtre_marquage(); }

// ============================================================ PULSEUR, RÉSISTANCE, ÉVAPORATEUR
module ch_p() translate([CH_BL[0]-CL_BL[0], CH_BL[1]-CL_BL[1], 0]) children();
module ch_pulseur(k) ch_p() { if (k==0) cl_pulseur_moteur(); if (k==1) cl_pulseur_flasque(); if (k==2) cl_pulseur_turbine(); if (k==3) cl_pulseur_vis(); }
module ch_resistance(k) ch_p() { if (k==0) cl_resistance_platine(); if (k==1) cl_resistance_element(); if (k==2) cl_resistance_metal(); }
module ch_ev() mirror([0,1,0]) translate([60-CL_EV[0], -CL_EV[1], 0]) children();
module ch_evaporateur(k) ch_ev() { if (k==0) cl_evaporateur_ailettes(); if (k==1) cl_evaporateur_plaques(); if (k==2) cl_evaporateur_tubulures(); if (k==3) cl_evaporateur_mousses(); }

// ============================================================ RADIATEUR DE CHAUFFAGE (faisceau de la vue « refroidissement ») ; sorti par le flanc gauche
module ch_rc() translate([CH_RC[0]-RF_HC[0], -RF_HC[1], CH_RC[1]-RF_HC[2]]) children();
module ch_radiateur_ailettes() ch_rc() rf_chauffage_ailettes();
module ch_radiateur_tubes() ch_rc() rf_chauffage_tubes();
CH_TZ = [CH_RC[1]+32, CH_RC[1]-32];
function ch_boites(tr) = concat(
    [for (s=[-1,1]) rfm_t(rfm_box(34,138,0,s>0?27:13,6,0.8,s>0?6:8,5,4), rfm_o([CH_RC[0],s*81,CH_RC[1]],[0,s,0],[1,0,0]))],
    [for (s=[-1,1]) rfm_t(rfm_box(37,141,-1.2,2,6,0.6,0.6), rfm_o([CH_RC[0],s*81,CH_RC[1]],[0,s,0],[1,0,0]))],
    [for (k=[0,1]) rfm_t(rfm_rev([[tr[k]-0.5,-2],[tr[k]+4,-2],[tr[k]+3,1],[tr[k]+1,3],[tr[k]-0.5,3]],28), rfm_o([CH_RC[0],108,CH_TZ[k]],[0,1,0]))],
    [for (k=[0,1]) rfm_tube(rf_chemin([[CH_RC[0],106,CH_TZ[k]],[CH_RC[0],126,CH_TZ[k]],[176,126,CH_TZ[k]]],14,8), tr[k], tr[k]-1.4, 26)]);
module ch_radiateur_boites() rfm(rfm_j(concat(ch_boites([8,8]), [for (z=CH_TZ, x=[158,166]) rfm_t(rfm_rev([[7.4,-1.2],[8.9,0],[7.4,1.2]],28), rfm_o([x,126,z],[1,0,0]))])));
module ch_bride2d(w, h) difference() { rrect(w, h+16, 4, $fn=24); rrect(w-7, h-5, 3, $fn=24); for (s=[-1,1]) translate([0,s*(h/2+2.5)]) circle(2.4, $fn=16); }
module ch_radiateur_bride() translate([CH_RC[0],CH_W+0.05,CH_RC[1]]) rotate([90,0,0]) mirror([0,0,1]) linear_extrude(height=1.8) ch_bride2d(43, 144);
module ch_radiateur_bride_vis() rfm(rfm_j([for (s=[-1,1]) rfm_vis([CH_RC[0],CH_W+1.9,CH_RC[1]+s*74.5],[0,-1,0],2,10,6,4)]));
module ch_radiateur_joint() ch_xz(CH_W-6, CH_W-0.1) translate(CH_RC) difference() { rrect(38.8,143.8,5,$fn=24); rrect(34.2,138.2,6,$fn=32); }
module ch_radiateur_passage() translate([140,126,CH_RC[1]]) rf_to_yz() linear_extrude(height=10) difference() { rrect(36,104,16,$fn=48); for (k=[0,1]) translate([0,(k==0?1:-1)*32]) circle(8.05,$fn=28); }
// condenseur intérieur : même place, tubes de fluide frigorigène
module ch_condenseur_boites() rfm(rfm_j(concat(ch_boites([8,5]), [rfm_t(rfm_box(30,96,0,10,6,0.8,0.8,5), rfm_o([166,126,CH_RC[1]],[1,0,0],[0,1,0]))])));

// ============================================================ CHAUFFAGE ÉLECTRIQUE (12 V ou haute tension) ; barreaux couchés, tête sur le flanc gauche
module ch_ctp_ailettes(ep=11) translate([CH_CT[0]-ep/2,0,CH_CT[1]]) for (k=[0:3]) translate([0,0,-43.5+k*29]) rf_to_yz() linear_extrude(height=ep) rf_ailettes2d(176,22,10.6,0.5,3,0.35);
module ch_ctp_barreaux(ep=13) rfm(rfm_j(concat([for (k=[0:4]) rfm_t(rfm_box(ep,190,-3.6,3.6,1.2,0.4,0.4,3,2), cl_tr([CH_CT[0],3,CH_CT[1]-58+k*29]))])));
module ch_ctp_cadre() rfm(rfm_j(concat(
    [rfm_t(rfm_box(17,130,0,8,3,0.8,1.2), rfm_o([CH_CT[0],-90,CH_CT[1]],[0,-1,0],[1,0,0]))],
    [rfm_t(rfm_box(17,130,0,CH_W-90,3,0.8,0.6), rfm_o([CH_CT[0],90,CH_CT[1]],[0,1,0],[1,0,0]))],
    [rfm_t(rfm_box(21.5,152,0,3,3,0.4,0.8), rfm_o([CH_CT[0],CH_W+0.05,CH_CT[1]],[0,1,0],[1,0,0]))])));
module ch_ctp12_tete() rfm(rfm_j(concat([rfm_t(rfm_box(20,92,0,20,3,0.6,2), rfm_o([CH_CT[0],CH_W+3,CH_CT[1]-14],[0,1,0],[1,0,0]))],
    [rfm_t(cl_prise(17,30,16,2.5), rfm_o([CH_CT[0],CH_W+23,CH_CT[1]-38],[0,1,0],[1,0,0])), rfm_t(cl_prise(17,30,16,2.5), rfm_o([CH_CT[0],CH_W+23,CH_CT[1]+8],[0,1,0],[1,0,0]))])));
module ch_ctp12_broches() rfm(rfm_j(concat([for (z=[-46,-30,0,16]) rfm_t(rfm_box(8,1.2,-1,13,0.4,0.1,0.4,2,2), rfm_o([CH_CT[0],CH_W+26,CH_CT[1]+z],[0,1,0],[1,0,0]))],
    [for (s=[-1,1]) rfm_vis([CH_CT[0],CH_W+3.1,CH_CT[1]+s*71],[0,-1,0],2,10,6,4)])));
module ch_ctpht_boitier() rfm(rfm_j(concat([rfm_t(rfm_box(21,124,0,28,3,0.6,2), rfm_o([CH_CT[0],CH_W+3,CH_CT[1]],[0,1,0],[1,0,0]))],
    [for (k=[-4:4]) rfm_t(rfm_box(17,2,27.5,32,0.8,0.1,0.6,2,2), rfm_o([CH_CT[0],CH_W+3,CH_CT[1]+20+k*5],[0,1,0],[1,0,0]))])));
module ch_ctpht_prise() rfm(rfm_j([rfm_t(rfm_box(19,30,0,16,4,0.6,1,5), rfm_o([CH_CT[0],CH_W+31,CH_CT[1]-36],[0,1,0],[1,0,0])),
    rfm_tube(rf_chemin([[CH_CT[0],CH_W+46,CH_CT[1]-43],[CH_CT[0],CH_W+66,CH_CT[1]-43],[CH_CT[0],CH_W+72,CH_CT[1]-86]],18,8),4,0,16), rfm_tube(rf_chemin([[CH_CT[0],CH_W+46,CH_CT[1]-29],[CH_CT[0],CH_W+78,CH_CT[1]-29],[CH_CT[0],CH_W+84,CH_CT[1]-86]],18,8),4,0,16)]));
module ch_ctpht_vis() rfm(rfm_j([for (s=[-1,1]) rfm_vis([CH_CT[0],CH_W+3.1,CH_CT[1]+s*71],[0,-1,0],2,10,6,4)]));

// ============================================================ VOLETS (axe à l'origine, plan du volet vers +X local tourné de a dans le plan x, z)
module ch_axe(p, a) translate([p[0],0,p[1]]) rotate([0,-a,0]) children();
module ch_volet2d(L, papillon) { circle(6.4, $fn=28); translate([papillon ? -L : 0, -1.2]) square([papillon ? 2*L : L, 2.4]); }
module ch_volet(p, a, L, papillon) ch_axe(p, a) {
    ch_xz(-100, 100) ch_volet2d(L-1.5, papillon);
    ch_xz(-103.4, 107.5) circle(4, $fn=28);
    for (y=[-66,-33,0,33,66]) ch_xz(y-0.9, y+0.9) { polygon([[4,0],[L-6,0],[L-6,1.5],[5,5.4]]); if (papillon) polygon([[-4,0],[-L+6,0],[-L+6,1.5],[-5,5.4]]); }
    translate([0,107.4,0]) rotate([-90,0,0]) intersection() { cylinder(r=4, h=9.4, $fn=28); translate([-5,-2.8,0]) cube([10,5.6,20]); }          // carré d'entraînement
}
module ch_volet_joint(p, a, L, papillon) ch_axe(p, a) for (s=papillon ? [-1,1] : [1]) ch_xz(-100.6, 100.6) translate([s*(L-3),0]) { difference() { translate([-6,-2.7]) square([12,5.4]); translate([-20,-1.21]) square([40-20+1.5*s,2.42]); if (s<0) translate([-1.5,-1.21]) square([20,2.42]); } }
CH_A_MEL = 8;  CH_A_AER = 118;  CH_A_PIED = 146;                                                 // positions montrées
module ch_v_melange() ch_volet(CH_MEL, CH_A_MEL, 80, false);
module ch_v_degivrage() ch_volet(CH_DEG, 0, 27.4, true);
module ch_v_aeration() ch_volet(CH_AER, CH_A_AER, 32, true);
module ch_v_pieds() ch_volet(CH_PIED, CH_A_PIED, 36, false);
module ch_v_joints() { ch_volet_joint(CH_MEL, CH_A_MEL, 80, false); ch_volet_joint(CH_DEG, 0, 27.4, true); ch_volet_joint(CH_AER, CH_A_AER, 32, true); ch_volet_joint(CH_PIED, CH_A_PIED, 36, false); }
module ch_recyclage() ch_f() fhv() fhv_volet();
module ch_recyclage_joint() ch_f() fhv() fhv_volet_joint();

// ============================================================ MOTEURS, LEVIERS ET BIELLETTES
function ch_pt(c, r, a) = c + r*[cos(a), sin(a)];
CH_M1 = ch_pt(CH_AER, 25, -22);  CH_D1 = ch_pt(CH_DEG, 24, 252);  CH_M2 = ch_pt(CH_AER, 25, 200);  CH_F1 = ch_pt(CH_PIED, 24, 150);
module ch_levier2d(c, L) difference() { union() for (p=L) hull() { translate(c) circle(8, $fn=32); translate(p) circle(4.6, $fn=24); } translate(c) intersection() { circle(4.1, $fn=28); square([9,5.8], center=true); } }
module ch_leviers() {
    ch_xz(CH_W+3, CH_W+6.5) { ch_levier2d(CH_AER, [CH_M1,CH_M2]); ch_levier2d(CH_DEG, [CH_D1]); ch_levier2d(CH_PIED, [CH_F1]); }
    for (p=[CH_M1,CH_M2,CH_D1,CH_F1]) ch_xz(CH_W+6, CH_W+12) translate(p) circle(2.4, $fn=20);
}
module ch_biellettes() for (q=[[CH_M1,CH_D1],[CH_M2,CH_F1]]) {
    ch_xz(CH_W+7.2, CH_W+10) difference() { union() { hull() for (p=q) translate(p) circle(2, $fn=16); for (p=q) translate(p) circle(5, $fn=24); } for (p=q) translate(p) circle(2.45, $fn=20); }
}
// moteur : sortie à l'origine, corps vers +X local, pattes sur les deux bossages
module ch_moteur_pose(p, a) translate([p[0],CH_W+15,p[1]]) rotate([0,-a,0]) rotate([-90,0,0]) children();
module ch_moteur_corps(p, a, B) {
    ch_moteur_pose(p, a) { translate([21,0,0]) { rfm(rfm_box(64,40,0,13,7,1,0.4,5)); rfm(rfm_box(62.6,38.6,12.9,24,6.4,0.2,2.2,5)); }
        translate([53,0,12]) rotate([0,90,0]) translate([0,0,-0.5]) rfm(cl_prise(15,24,15,2.5));
        for (x=[4,14,24,34]) translate([x,0,23.6]) rfm(rfm_box(3,24,0,1.2,1.4,0.1,0.4,2,2)); }
    for (b=B) difference() { hull() { translate([b[0],CH_W+15,b[1]]) rotate([-90,0,0]) cylinder(r=5.5, h=3, $fn=28); let(m=p+[cos(a),sin(a)]*(norm(b-p)<34 ? 4 : 42)) translate([m[0],CH_W+15,m[1]]) rotate([-90,0,0]) cylinder(r=9, h=3, $fn=28); }
        translate([b[0],CH_W,b[1]]) rotate([-90,0,0]) cylinder(r=2.4, h=30, $fn=16); }
}
module ch_moteur_noix(p, a) ch_moteur_pose(p, a) difference() { translate([0,0,-5]) cylinder(r=8, h=5.2, $fn=36); translate([0,0,-6]) cylinder(r=4.1, h=7.2, $fn=28); }
module ch_moteur_vis(B) rfm(rfm_j([for (b=B) rfm_vis([b[0],CH_W+18.05,b[1]],[0,-1,0],2.2,13,7,4.5)]));
module ch_moteur_broches(p, a) ch_moteur_pose(p, a) translate([53,0,12]) rotate([0,90,0]) rotate(90) rfm(cl_broches(5,3.6,12));
CH_BM = [CH_BOSS_G[0],CH_BOSS_G[1]];  CH_BD = [CH_BOSS_G[2],CH_BOSS_G[3]];
module ch_mot_mel(k) { if (k==0) ch_moteur_corps(CH_MEL, 0, CH_BM); if (k==1) ch_moteur_noix(CH_MEL, 0); if (k==2) ch_moteur_vis(CH_BM); if (k==3) ch_moteur_broches(CH_MEL, 0); }
module ch_mot_dis(k) { if (k==0) ch_moteur_corps(CH_AER, 0, CH_BD); if (k==1) ch_moteur_noix(CH_AER, 0); if (k==2) ch_moteur_vis(CH_BD); if (k==3) ch_moteur_broches(CH_AER, 0); }
module ch_mot_rec(k) ch_f() { if (k==0) fhv() fhv_actionneur(); if (k==1) fhv() fhv_actionneur_vis(); if (k==2) fhv() fhv_actionneur_broches(); }

// ============================================================ SONDES
function ch_sonde(p, L) = [rfm_t(rfm_rev([[0,-L],[1.6,-L],[2.6,-L+1.4],[2.6,-L+14],[1.8,-L+16],[1.8,-3],[4,-3],[4,0],[7,0],[7,2],[5,2.6],[0,2.6]],24), rfm_o([p[0],CH_W+0.05,p[1]],[0,1,0]))];
module ch_sonde_evap() rfm(rfm_j(concat(ch_sonde([33,372],58), [rfm_t(cl_prise(9,13,13,2,1.3), rfm_o([33,CH_W+2.4,372],[0,1,0],[1,0,0]))])));
module ch_sonde_air() rfm(rfm_j(concat(ch_sonde([-116,548],34), [rfm_t(cl_prise(9,13,13,2,1.3), rfm_o([-116,CH_W+2.4,548],[0,1,0],[1,0,0]))])));
module ch_sonde_hab() difference() { union() { rfm(rfm_t(rfm_box(34,34,0,5,6,0.6,1.6), rfm_o([-280,168,640],[-1,0,0],[0,1,0]))); rfm(rfm_t(rfm_box(24,24,0,22,4,0.8,0.4), rfm_o([-279.9,168,640],[1,0,0],[0,1,0]))); translate([-258,168,640]) rotate([0,90,0]) cylinder(r=5, h=12, $fn=24); }
    for (k=[-3:3]) translate([-290,157,639+k*3.4]) cube([9,22,1.7]); }
module ch_sonde_tuyau() rfm(rfm_tube(ch_bez([-256,168,640],[-150,168,640],[0,200,580],[0,100,580],26), 6.4, 5.05, 18));

// ============================================================ CONDUITS ET AÉRATEURS
CH_RD = concat([[[-65,0,684.1],[0,1,0],[-1,0,0],208,64,5]], [for (i=[0:8]) let(t=i/8, s=t*t*(3-2*t)) [[-65+72*s,0,694+100*t],[0,1,0],ch_u([-1,0,0.5*sin(180*t)]),208+150*s,64-36*s,5]]);
module ch_conduit_degivrage() difference() { union() { rfm(ch_conduit(CH_RD)); translate([7,0,790]) rbox_v([38,368,3.5],5); }
    rfm(ch_conduit([for (i=[0:len(CH_RD)-1]) let(r=CH_RD[i]) [r[0]+[0,0,i==0?-1:i==len(CH_RD)-1?1:0],r[1],r[2],r[3],r[4],r[5]]], 2)); translate([-65,0,680]) cube([60.2,204,9], center=true); }
module ch_degivrage_grille() for (k=[-10:10]) translate([7,k*16.4,790]) cube([25,2,5], center=true);
CH_A0 = [[-154,0,665] + [CH_N[0],0,CH_N[1]]*0.12, [0,1,0], [0.859,0,0.511], 208, 100, 6];
CH_A1 = [[-262,0,722], [0,1,0], [0,0,1], 250, 82, 8];
CH_RA = [for (i=[0:9]) let(t=i/9, s=t*t*(3-2*t), P=ch_bez(CH_A0[0], CH_A0[0]+[CH_N[0],0,CH_N[1]]*44, [-218,0,722], CH_A1[0], 9)) [P[i], [0,1,0], ch_u(CH_A0[2]+(CH_A1[2]-CH_A0[2])*s), 208+42*s, 100-18*s, 6+2*s]];
function ch_lat(s, d) = let(P=rf_chemin([[-222,s*(d>0?90:104),716],[-216,s*330,712],[-266,s*331,712]],34,8)) ch_conduit([for (i=[0:len(P)-1]) let(T=rf_unit(P[min(i+1,len(P)-1)]-P[max(i-1,0)]), Z=[0,0,1]) [P[i]+(d>0&&i==len(P)-1?T:[0,0,0]), rf_unit(cross(Z,T)), Z, 40, 46, 9]], d);
module ch_conduit_aeration() difference() {
    union() { rfm(ch_conduit(CH_RA)); for (s=[-1,1]) rfm(ch_lat(s,0)); }
    rfm(ch_conduit([for (i=[0:9]) let(r=CH_RA[i]) [r[0]+(i==0?-3:i==9?1:0)*(i==0?[CH_N[0],0,CH_N[1]]:[-1,0,0]),r[1],r[2],r[3],r[4],r[5]]], 2)); for (s=[-1,1]) rfm(ch_lat(s,2));
}
module ch_conduit_pieds() difference() {
    R = [[[-172.9,0,385.4],[0,-1,0],[-1,0,0],206,41.4,3],[[-173,0,376],[0,-1,0],[-1,0,0],206,43,4],[[-180,0,356],[0,-1,0],[-1,0,0.3],226,40,6],[[-196,0,334],[0,-1,0],[-0.85,0,0.5],250,36,7]];
    rfm(ch_conduit([for (r=R) [r[0],r[1],ch_u(r[2]),r[3],r[4],r[5]]]));
    difference() { rfm(ch_conduit([for (i=[0:3]) let(r=R[i]) [r[0]+(i==0?[0,0,1]:i==3?[-0.6,0,-1]:[0,0,0]),r[1],ch_u(r[2]),r[3],r[4],r[5]]], 2)); translate([-190,0,350]) cube([90,44,60], center=true); }
}
// aérateur : boîtier, enjoliveur, ailettes verticales derrière, horizontales devant, curseur
module ch_aer_lieux() for (p=[[-262,63,722,0],[-262,-63,722,0],[-266,331,712,1],[-266,-331,712,1]]) let($l=p[3]) translate([p[0],p[1],p[2]]) children();
function ch_aw(l) = l ? 84 : 116;
module ch_aer_cadre() ch_aer_lieux() rotate([0,-90,0]) let(w=ch_aw($l)) difference() {
    union() { translate([0,0,15]) rfm(rfm_box(88,w+8,0,8,12,0.6,3,6)); translate([0,0,0.1]) rfm(rfm_box($l?58:76,$l?62:w-1,0,16,7,0.4,0.4,5)); }
    translate([0,0,-1]) linear_extrude(height=40) rrect($l?52:70, $l?56:w-8, 6, $fn=24); }
module ch_aer_ailettes() ch_aer_lieux() let(w=$l?55.6:ch_aw(0)-8.4, h=$l?51.6:69.6) {
    for (k=[-2:2]) translate([-17,0,k*h/5.4]) rotate([0,14,0]) rbox([13,w,2], 0.9, 6);
    for (k=[-3:3]) translate([-5.5,k*w/7.4,0]) cube([8,1.4,h], center=true); }
module ch_aer_curseur() ch_aer_lieux() translate([-24.6,0,0]) rbox([5,15,9], 1.8, 8);

// ============================================================ ÉVACUATION DES CONDENSATS
CH_EV = rf_chemin([[60,-50,325],[60,-50,286],[176,-50,262]],30,10);
module ch_evacuation() rfm(rfm_j(concat([rfm_tube(CH_EV, 12, 9.05, 28)], [rfm_t(rfm_rev([[11.8,-3],[17,-3],[17,-1],[14,0],[14,3],[17,4],[17,6],[11.8,6]],32), rfm_o([150,-50,267.4],ch_u([116,0,-24]))) ],
    [for (z=[318,322]) rfm_t(rfm_rev([[11.9,-1],[13.2,0],[11.9,1]],28), cl_tr([60,-50,z]))])));
module ch_goutte() for (p=[[186,-50,246,4],[187,-50,232,3]]) translate([p[0],p[1],p[2]]) rfm(rfm_rev(concat([for (i=[0:8]) let(a=-90+15*i) [max(0,p[3]*cos(a)),p[3]*sin(a)]], [[0,p[3]*2.6]]), 20));

// ============================================================ PANNEAU : TRAJET DE L'AIR (trois coupes, vues de la gauche ; repère local x vers la droite, y vers le haut)
CH_PE = 0.62;
module ch_pan(e0, e1) translate([110,765,925]) rotate([0,0,-116+180]) rotate([90,0,180]) translate([0,0,e0]) linear_extrude(height=e1-e0) children();
module ch_pcase(k) translate([(k-1)*232+8, 8]) scale([-CH_PE, CH_PE]) translate([28,-510]) children();   // avant du véhicule à gauche
module ch_pan_fond() ch_pan(-3,0) rrect(712, 330, 10, $fn=40);
module ch_pan_parois() ch_pan(0.02,3) for (k=[0:2]) ch_pcase(k) { difference() { ch_c2d(-1.5); ch_c2d(2.5); translate([-93,676]) square([56,20]); translate([-154,665]) rotate(30.8) square([82,16], center=true); translate([-190,380]) square([36,12]); translate([130,360]) square([12,210]); }
    intersection() { offset(delta=0.8) ch_cloisons2d(); ch_c2d(0); } }
module ch_pvolet(c, a, L, pap=false) translate(c) rotate(a) { circle(8,$fn=24); translate([pap?-L:0,-2.6]) square([pap?2*L:L,5.2]); }
module ch_pan_volets() ch_pan(0.02,5) { V = [[90,0,31,146],[270,0,118,180],[90,90,31,180]];     // mélange, dégivrage, aération, pieds : chaud, froid, dégivrage
    for (k=[0:2]) ch_pcase(k) { ch_pvolet(CH_MEL, V[k][0], 80); ch_pvolet(CH_DEG, V[k][1], 25, true); ch_pvolet(CH_AER, V[k][2], 32, true); ch_pvolet(CH_PIED, V[k][3], 36); } }
module ch_pan_evap() ch_pan(0.02,3) for (k=[0:2]) ch_pcase(k) translate([41,346]) difference() { square([38,254]); for (i=[1:12]) translate([4,i*19.5]) square([30,5]); }
module ch_pan_rad() ch_pan(0.02,3) for (k=[0:2]) ch_pcase(k) { translate([-91,355]) difference() { square([32,138]); for (i=[1:7]) translate([4,i*17-2]) square([24,5]); } translate([-116,360]) square([15,128]); }
module ch_fleche(P, w) { n=len(P); for (i=[0:n-2]) hull() { translate(P[i]) circle(w/2,$fn=16); translate(P[i+1]) circle(w/2,$fn=16); } let(d=ch_u(P[n-1]-P[n-2]), q=[-d[1],d[0]]) polygon([P[n-1]+d*w*2.1, P[n-1]+q*w*1.5, P[n-1]-q*w*1.5]); }
function ch_l(P) = let(n=len(P)) concat([P[0]], [for (i=[1:n-2]) for (t=[0:0.2:1]) let(a=(P[i-1]+P[i])/2, b=(P[i]+P[i+1])/2) (1-t)*(1-t)*a+2*t*(1-t)*P[i]+t*t*b], [P[n-1]]);
module ch_pan_froid() ch_pan(3.05,6.2) { for (k=[0:2]) ch_pcase(k) { ch_fleche([[168,470],[96,470]],11); if (k!=1) ch_fleche(ch_l([[34,540],[4,500],[-24,446]]),10); }
    ch_pcase(1) ch_fleche(ch_l([[34,520],[-20,530],[-100,545],[-140,615],[-168,672]]),11); }
module ch_pan_chaud() ch_pan(3.05,6.2) { ch_pcase(0) ch_fleche(ch_l([[-100,425],[-134,440],[-126,560],[-150,606],[-176,566],[-174,360]]),10);
    ch_pcase(2) ch_fleche(ch_l([[-100,425],[-134,440],[-128,540],[-92,590],[-52,628],[-48,694]]),10); }
module ch_pan_textes() ch_pan(0.02,1.2) { T = ["Chaud","Froid","Dégivrage"]; for (k=[0:2]) translate([(k-1)*232,-139]) text(T[k], size=22, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=6);
    translate([0,146]) text("Trajet de l'air (tablier à gauche)", size=22, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=6); }
