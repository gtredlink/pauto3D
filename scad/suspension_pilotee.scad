// Thème SUSPENSION PILOTÉE — jambe de force pneumatique avant, ressort pneumatique et amortisseur séparés à l'arrière, électrovannes
// d'amortissement, compresseur, sécheur, filtre-silencieux, relais, bloc de valves, réservoir, conduites, capteurs, calculateur.
// Repère : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au milieu du châssis, au sol. Châssis raccourci (empattement 1300)
// pour rapprocher les pièces ; les pièces sont à leur taille courante. Roues gauches déposées pour dégager la vue.
include <common.scad>

SP_AV = [650, 360, 190];           // œil inférieur de la jambe avant gauche
SP_RS = [-650, 345, 232];          // appui bas du ressort arrière gauche
SP_RA = [-775, 400, 250];          // œil inférieur de l'amortisseur arrière gauche
SP_T  = 355;                       // dessus du plancher technique
SP_CP = [-20, 70, SP_T];           // groupe compresseur
SP_BV = [250, 40, SP_T];           // bloc de valves
SP_RV = [-400, 0, SP_T + 74];      // réservoir (axe Y)
SP_VA = 60;  SP_VZ = 172;          // électrovanne avant : direction, hauteur
SP_WA = 140; SP_WZ = 74;           // électrovanne arrière

// ---------- utilitaires
module sp_t(P, fn=40) rotate_extrude($fn=fn) polygon(P);
module sp_dr() mirror([0,1,0]) children();                    // côté droit
module sp_x(p=[0,0,0]) translate(p) rotate([0,90,0]) children();     // z local = X
module sp_y(p=[0,0,0]) translate(p) rotate([-90,0,0]) children();    // z local = Y
function sp_u(v) = v / norm(v);
function sp_cr(a,b,c,d,t) = 0.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t*t*t);
function sp_sp(P, s=7) = let(n=len(P), Q=concat([2*P[0]-P[1]], P, [2*P[n-1]-P[n-2]])) concat([for(i=[0:n-2], j=[0:s-1]) sp_cr(Q[i],Q[i+1],Q[i+2],Q[i+3],j/s)], [P[n-1]]);
function sp_tn(P) = [for(i=[0:len(P)-1]) sp_u(P[min(i+1,len(P)-1)]-P[max(i-1,0)])];
function sp_tr(T,i,n) = i>=len(T) ? [] : let(m=sp_u(n-(n*T[i])*T[i])) concat([m], sp_tr(T,i+1,m));
module sp_tube(P, r, k=9) {       // tube plein le long d'une courbe
    T=sp_tn(P); n0=sp_u(cross(T[0], abs(T[0][2])<0.9 ? [0,0,1] : [1,0,0])); N=sp_tr(T,0,n0); L=len(P);
    polyhedron(points=[for(i=[0:L-1]) let(b=cross(N[i],T[i])) for(j=[0:k-1]) P[i]+r*cos(360*j/k)*N[i]+r*sin(360*j/k)*b],
        faces=concat([for(i=[0:L-2], j=[0:k-1]) [i*k+j, i*k+(j+1)%k, (i+1)*k+(j+1)%k, (i+1)*k+j]], [[for(j=[k-1:-1:0]) j]], [[for(j=[0:k-1]) (L-1)*k+j]]), convexity=6);
}
function sp_nr(P) = let(T=sp_tn(P)) [for(t=T) [-t[1], t[0]]];
function sp_bd(P, e) = let(N=sp_nr(P), n=len(P)) concat([for(i=[0:n-1]) P[i]+N[i]*e/2], [for(i=[n-1:-1:0]) P[i]-N[i]*e/2]);   // bande d'épaisseur e
module sp_six(s, h, c=0.7) intersection() { hex(s,h); sp_t([[0,0],[s*0.62,0],[s*0.62,h-c*1.6],[s*0.475,h],[0,h]], 30); }
module sp_vis(d, l, s) { translate([0,0,-l]) cylinder(r=d/2, h=l+0.5, $fn=20); sp_t([[0,0],[s*0.72,0],[s*0.72,1],[s*0.6,1.8],[0,1.8]], 28); translate([0,0,1.7]) sp_six(s, d*0.75); }   // tête au-dessus de z = 0
module sp_raccord() {              // raccord instantané : six pans, corps, bague de tenue
    sp_six(14, 8, 0.6); sp_t([[0,7.9],[6,7.9],[6,14],[7,14.6],[7,18.6],[6.4,19.4],[0,19.4]], 18);
}

// ======================================================= JAMBE AVANT (z = 0 : œil inférieur ; +Y vers la roue)
module sp_av() translate(SP_AV) children();
module sp_a_amortisseur() {        // fourche, tube, siège du piston, tige
    for (s=[-1,1]) mirror([s<0?1:0,0,0]) {
        difference() { sp_x([24.4,0,0]) rcyl(19, 15, 2, 48); sp_x([20,0,0]) cylinder(r=6.6, h=30, $fn=28); }
        hull() { translate([31.9,0,19]) rbox([13,27,6], 2.5); translate([30,0,60]) rbox([13,30,8], 3); }
        hull() { translate([30,0,60]) rbox([13,30,8], 3); translate([25,0,112]) rbox([15,44,14], 3); }
    }
    sp_t([[0,96],[33,96],[36,100],[36,148],[34,151],[27,151],[27,208],[42,208],[43,209],[43,214],[42,214.9],[27,214.9],[27,326],[25,330],[13,330],[12,333],[10,333],[10,521.5],[7,522],[7,564],[6,565],[0,565]], 44);
    translate([0,-37,124]) rbox([26,12,34], 3);
    for (z=[115,133]) sp_x([-16,-39,z]) { cylinder(r=4, h=32, $fn=20); translate([0,0,-6]) sp_six(10,6.1); }
    rotate(SP_VA) sp_x([24,0,SP_VZ]) sp_t([[0,0],[18.5,0],[18.5,8.6],[17.5,9.6],[0,9.6]], 48);      // bossage de l'électrovanne
}
module sp_electrovanne(L=150) {    // axe = +X local, depuis x = 33.7 ; fil remontant jusqu'à une prise agrafée
    sp_x([33.7,0,0]) sp_t([[0,0],[17,0],[17.6,0.8],[17.6,6],[15,7],[15,9],[17,10],[17,34],[16,36.5],[8,37.5],[0,37.5]], 48);
    for (k=[0:5]) rotate([k*60,0,0]) translate([40,16.8,0]) rbox([4,2.2,5], 0.8);
    translate([62,0,17.5]) rbox([15,12,11], 2);
}
module sp_ev_fil(P) sp_tube(sp_sp(P), 2.4, 8);
module sp_ev_prise() { rbox([13,17,26], 2.5); translate([0,0,-15]) rbox([10,13,10], 2); translate([0,0,15]) rbox([11,14,8], 2); }
module sp_a_valve() rotate(SP_VA) translate([0,0,SP_VZ]) sp_electrovanne();
module sp_a_valve_fil() rotate(SP_VA) { sp_ev_fil([[62,0,SP_VZ+20],[63,0,SP_VZ+34],[74,0,SP_VZ+62],[78,0,250],[77,0,330],[73.5,0,400],[73.5,0,448]]); translate([73,0,462]) sp_ev_prise(); translate([67.9,0,473]) rbox([4,9,8],1); }
function sp_plis(z0,z1,r0,r1,n,d) = [for(i=[0:n*6]) let(t=i/(n*6)) [r0+(r1-r0)*t + d*cos(360*n*t), z0+(z1-z0)*t]];
module sp_a_cache() sp_t(concat([[62.7,343],[65.2,343],[65.4,334]], [for(p=sp_plis(329,226,66.5,48.5,7,2.6)) p+[0.8,0]], [[46,219],[44.4,219],[44.4,223]], [for(i=[42:-1:0]) sp_plis(329,226,66.5,48.5,7,2.6)[i]-[0.8,0]], [[62.7,331]]), 44);
module sp_a_piston() sp_t([[27.4,215],[44,215],[44.2,216],[44.2,218.6],[43,222],[41.4,238],[41.4,346],[39,350],[33,350],[31,347],[31,332],[27.4,328],[27.4,303],[29.4,303],[29.4,300],[27.4,300],[27.4,294],[29.4,294],[29.4,291],[27.4,291]], 44);
module sp_a_joints() for (z=[292.5,301.5]) translate([0,0,z]) rotate_extrude($fn=56) translate([28.2,0]) circle(1.1, $fn=12);
SP_GA = concat([[59,488],[59,440],[59,380],[59,330],[59,319]], [for(a=[-15:-15:-165]) [51+8*cos(a), 319+8*sin(a)]], [[42.9,319],[42.9,330],[42.9,343]]);
module sp_a_soufflet() sp_t(sp_bd(SP_GA, 2.4), 52);
module sp_a_bagues() { sp_t([[44.4,331],[46,331],[46,340],[44.4,340]], 44); sp_t([[63.6,470],[65.3,470],[65.8,471],[65.8,479],[65.3,480],[63.6,480]], 44); }
module sp_a_guide() { sp_t([[60.5,329],[62.4,329],[62.4,467.6],[60.5,467.6]], 52); for (z=[352,440]) sp_t([[62.3,z],[63.2,z+1],[63.2,z+4],[62.3,z+5]], 52); }
module sp_a_cloche() {
    sp_t([[10.3,517],[35,517],[50.5,509.5],[60.5,497],[60.5,468],[63.5,468],[63.5,498],[52,512],[36,520],[10.3,520]], 52);
    translate([0,-61.8,486]) rotate([90,0,0]) sp_t([[0,0],[11,0],[10,7],[0,7.4]], 36);
}
module sp_a_raccord() translate([0,-69.1,486]) rotate([90,0,0]) sp_raccord();
module sp_a_butee() sp_t([[10.1,441],[15,440],[18,445],[17,452],[21,458],[22,464],[19,470],[23,477],[24,484],[21,490],[26,498],[27,516.8],[10.1,516.8]], 48);
SP_ST = [90, 210, 330];
module sp_a_coupelle_tole() {
    sp_t([[7.2,522],[20,522],[20,526],[22,540.5],[76,540.5],[78,541.5],[78,545],[77,546],[24,546],[22,548.8],[7.2,548.8]], 52);
    for (a=SP_ST) at_polar(62, a, 545.5) { cylinder(r=3.9, h=24, $fn=20); translate([0,0,24]) cylinder(r1=3.9, r2=3, h=1.5, $fn=20); }
}
module sp_a_coupelle_gomme() sp_t([[20.1,520.2],[36,520.2],[46,524],[52,531],[54,540.4],[22.1,540.4],[20.1,526]], 44);
module sp_a_ecrou() translate([0,0,548.9]) difference() { union() { sp_t([[0,0],[14,0],[14,2],[11.5,3],[0,3]], 40); translate([0,0,2.8]) sp_six(21, 9); } translate([0,0,-1]) cylinder(r=7.05, h=20, $fn=36); }
module sp_a_ecrous_dome() for (a=SP_ST) at_polar(62, a, 549.4) difference() { union() { cylinder(r=9.5, h=1.6, $fn=32); translate([0,0,1.5]) sp_six(13, 6.4); } translate([0,0,-1]) cylinder(r=3.95, h=12, $fn=20); }
module sp_a_vis() { sp_x([-52,0,0]) cylinder(r=6, h=101, $fn=28); sp_x([-39.6,0,0]) mirror([0,0,1]) { sp_t([[0,0],[13,0],[13,2],[0,2]], 32); translate([0,0,1.9]) sp_six(18, 8); } sp_x([39.6,0,0]) { sp_t([[0,0],[13,0],[13,2],[0,2]], 32); translate([0,0,1.9]) sp_six(18, 9); } }
module sp_a_noir()  { sp_a_cache(); sp_a_soufflet(); sp_a_coupelle_gomme(); }
module sp_a_acier() { sp_a_ecrou(); sp_a_ecrous_dome(); sp_a_vis(); sp_a_coupelle_tole(); }

// ======================================================= RESSORT ARRIÈRE (z = 0 : appui sur le bras)
module sp_rs() translate(SP_RS) children();
module sp_r_piston() { sp_t([[0,0.1],[37,0.1],[45,5],[50,16],[50,24],[47,46],[44,58],[44,89],[42,92],[0,92]], 44); for (k=[0:11]) rotate(k*30) translate([44,0,3]) cube([8,2.4,5.8], center=true); }
SP_GR = concat([[61,184],[61,168],[63,158],[67.5,140],[69,115],[68.5,85],[67,60]], [for(a=[-10:-20:-170]) [58+9*cos(a), 52+9*sin(a)]], [[47.8,56],[45.4,63],[45.4,74],[45.4,87]]);
module sp_r_soufflet() sp_t(sp_bd(SP_GR, 2.6), 52);
module sp_r_bagues() { sp_t([[46.8,70],[48.4,70],[48.4,82],[46.8,82]], 44); sp_t([[62.4,170],[64,170],[64.6,171],[64.6,180],[64,181],[62.4,181]], 44); }
module sp_r_tete() { sp_t([[0,186],[56,186],[56,167],[59.6,167],[59.6,185.4],[62.4,185.4],[63,187],[63,195],[61,198],[20,198],[20,203.4],[18,203.4],[18,206.4],[20,206.4],[20,212],[18,214],[0,214]], 80);
    for (k=[0:11]) rotate(k*30) translate([42,0,196.6]) rbox([34,2.4,2.6], 0.4); }
module sp_r_clip() translate([0,0,203.6]) linear_extrude(height=2.6) difference() { circle(28, $fn=56); circle(18.2, $fn=48); rotate(90) translate([26,0]) square([40,28], center=true); }
module sp_r_raccord() translate([0,0,214.1]) sp_raccord();
module sp_r_vis() translate([0,0,-4.2]) mirror([0,0,1]) { sp_t([[0,0],[10,0],[10,1.6],[0,1.6]], 32); translate([0,0,1.5]) sp_six(13, 6); translate([0,0,-4]) cylinder(r=4, h=4.5, $fn=20); }

// ======================================================= AMORTISSEUR ARRIÈRE (z = 0 : œil)
module sp_ra() translate(SP_RA) children();
module sp_d_corps() {
    difference() { union() { sp_x([-17,0,0]) rcyl(19, 34, 1.5, 48); translate([0,0,20]) cylinder(r1=13, r2=19, h=12, $fn=40); } sp_x([-20,0,0]) cylinder(r=14.1, h=40, $fn=40); }
    sp_t([[0,30],[21,30],[23,32.5],[23,248],[21,251],[9,251],[8,254],[6.2,254],[6.2,379.1],[5,379.2],[5,412],[0,412]], 52);
    rotate(SP_WA) sp_x([20,0,SP_WZ]) sp_t([[0,0],[18.5,0],[18.5,12.6],[17.5,13.6],[0,13.6]], 48);
}
module sp_d_bague() difference() { sp_x([-19,0,0]) cylinder(r=14, h=38, $fn=40); sp_x([-22,0,0]) cylinder(r=6.1, h=44, $fn=28); }
module sp_d_vis() { sp_x([-36,0,0]) cylinder(r=6, h=70, $fn=28); sp_x([-25,0,0]) mirror([0,0,1]) { cylinder(r=12.5, h=2, $fn=32); translate([0,0,1.9]) sp_six(18, 8); } sp_x([25,0,0]) { cylinder(r=12.5, h=2, $fn=32); translate([0,0,1.9]) sp_six(18, 9); } }
module sp_d_valve() rotate(SP_WA) translate([0,0,SP_WZ]) sp_electrovanne();
module sp_d_valve_fil() rotate(SP_WA) { sp_ev_fil([[62,0,SP_WZ+20],[62,0,SP_WZ+34],[52,0,SP_WZ+58],[38,0,SP_WZ+78],[33.5,0,SP_WZ+94]]); translate([33,0,184]) sp_ev_prise(); translate([25.5,0,184]) rbox([4,9,12],1); }
module sp_d_cache() sp_t(concat([[14,377.4],[27,377.4],[28.5,374]], [for(p=sp_plis(370,212,30,30,10,2.4)) p+[0.7,0]], [for(i=[60:-1:0]) sp_plis(370,212,30,30,10,2.4)[i]-[0.7,0]], [[25,375],[14,375.6]]), 32);
module sp_d_butee() sp_t([[6.3,318],[11,317],[14,322],[13,330],[17,337],[18,344],[15,350],[19,357],[20,374.9],[13.8,374.9],[13.8,378.9],[6.3,378.9]], 44);
module sp_d_coupelle_tole() {
    difference() { translate([0,0,379.2]) linear_extrude(height=4) offset(r=4,$fn=24) offset(delta=-4) hull() { circle(27,$fn=60); for(s=[-1,1]) translate([s*42,0]) circle(13,$fn=36); }
        translate([0,0,370]) cylinder(r=5.2, h=20, $fn=24); for(s=[-1,1]) translate([s*42,0,370]) cylinder(r=5.1, h=20, $fn=24); }
    translate([0,0,397.2]) sp_t([[5.1,0],[16,0],[17,1],[17,2.6],[5.1,2.6]], 40);
}
module sp_d_coupelle_gomme() translate([0,0,383.3]) sp_t([[5.1,0],[17,0],[19,3],[17,7],[18,11],[15.5,13.8],[5.1,13.8]], 48);
module sp_d_ecrou() translate([0,0,399.9]) difference() { sp_six(16, 9); translate([0,0,-1]) cylinder(r=5.05, h=12, $fn=28); }
module sp_d_vis_haut() for(s=[-1,1]) translate([s*42,0,379.1]) mirror([0,0,1]) sp_vis(9.8, 22, 15);
module sp_d_noir() { sp_d_cache(); sp_d_coupelle_gomme(); sp_d_bague(); }

// ======================================================= COMPRESSEUR (z = 0 : plancher)
module sp_cp() translate(SP_CP) children();
SP_SB = [[-110,-44],[-110,44],[40,-44],[40,44]];
module sp_c_silent() for(p=SP_SB) translate([p[0],p[1],0]) sp_t([[0,0],[10,0],[12,2],[9,6],[12,10],[10,12],[0,12]], 36);
module sp_c_silent_vis() for(p=SP_SB) translate([p[0],p[1],15.1]) sp_vis(6, 2, 10);
module sp_c_support() difference() {
    union() { translate([-35,0,13.5]) rbox_v([176,112,3], 12); for(x=[-112,-46]) translate([x,0,20]) rbox([9,66,13], 2); translate([18,0,18]) rbox([50,64,8], 2); }
    translate([-79,0,10]) rbox_v([36,40,30], 8); }
module sp_c_moteur() { sp_x([-132,0,55.4]) sp_t([[0,0],[12,0],[14,2],[14,8],[32,9],[36,13],[36,118],[35,121.5],[0,121.5]], 44); for(k=[0:7]) sp_x([-92,0,55.4]) rotate(k*45) translate([35.6,0,30]) rbox([2.4,5,56], 1); }
module sp_c_tete() {               // carter de manivelle, cylindre à ailettes, culasse
    translate([18,0,50]) rbox([56,68,56], 7, 20); sp_x([45,0,50]) sp_t([[0,0],[25,0],[25,3],[22,5],[0,5]], 48);
    for(k=[0:5]) sp_x([49.8,0,50]) rotate(k*60) translate([20,0,0]) cylinder(r=2.6, h=2.4, $fn=6);
    translate([18,0,76]) cylinder(r=23, h=36, $fn=48); for(k=[0:5]) translate([18,0,81+k*5]) rbox_v([58,56,2.2], 9);
    translate([18,0,122]) rbox([60,58,20], 5, 16); for(x=[-6,42], y=[-22,22]) translate([x,y,131.8]) sp_six(8, 5);
    sp_x([-19,0,122]) cylinder(r=13, h=12, $fn=36);
    sp_y([18,-33,50]) mirror([0,0,1]) sp_t([[0,0],[6,0],[6,12],[7.4,14],[6,17],[6,20],[0,20]], 32);      // aspiration
}
module sp_c_prise() { translate([-140,0,70]) rbox([16,24,14], 2.5); translate([-150,0,70]) rbox([8,19,10], 2); sp_tube(sp_sp([[-153,0,70],[-164,-2,68],[-176,-16,50],[-178,-34,24],[-176,-60,4.2]]), 3, 8); }
// sécheur : cartouche, sortie et électrovanne de mise à l'air
module sp_s_corps() { sp_x([-134,0,122]) difference() { sp_t([[0,0],[27,0],[29,2],[29,112],[28,114.6],[0,114.6]], 44); translate([0,0,3]) cylinder(r=26.6, h=108.6, $fn=60); } }
module sp_s_billes() for(i=[0:7], k=[0:11]) sp_x([-126.5+i*13.6,0,122]) rotate(k*30+i*15) translate([20.6,0,0]) sphere(5.2, $fn=8);
module sp_s_centre() sp_x([-130.8,0,122]) cylinder(r=15.6, h=108, $fn=32);
module sp_s_sortie() {
    translate([-147.6,0,122]) rbox([27,46,46], 4, 16);
    sp_x([-161,0,112]) mirror([0,0,1]) { sp_t([[0,0],[15,0],[15,3],[16,4],[16,28],[14,31],[0,31]], 44); translate([10,0,18]) rbox([16,14,13], 2); }
    for(y=[-17,17], z=[-17,17]) sp_x([-161,y,122+z]) mirror([0,0,1]) sp_six(6, 3);
    sp_y([-147.6,-23,132]) mirror([0,0,1]) sp_t([[0,0],[6,0],[7.4,2],[6,5],[6,14],[0,14]], 32);      // rejet d'air vers le silencieux
}
module sp_s_raccord() translate([-147.6,0,145.1]) sp_raccord();
// filtre et silencieux
SP_FS = [60, -118, SP_T];
module sp_fs() translate(SP_FS) children();
module sp_f_boite() { sp_x([-62,0,38]) sp_t(concat([[0,0],[30,0],[34,4]], [for(k=[0:5]) each [[34,14+k*8],[32.4,15+k*8],[32.4,17+k*8],[34,18+k*8]]], [[34,70]]  ,[[34,84],[36,85],[36,90],[34,91],[34,112],[30,117],[0,117]]), 44);
    for(x=[-40,34]) translate([x,0,5]) rbox([18,76,9.8], 2); 
    sp_x([54,12,38]) sp_t([[0,0],[8,0],[9.4,2],[8,5],[8,14],[0,14]], 32); }
module sp_f_vis() for(x=[-40,34], s=[-1,1]) translate([x,s*44,0]) { translate([0,-s*7,3]) rbox([18,24,6], 1.5); translate([0,s*0,6]) sp_vis(6, 2, 10); }
module sp_f_durites() {
    sp_tube(sp_sp([SP_CP+[18,-52,50], SP_CP+[18,-66,50], SP_CP+[22,-90,50], [38,-46,SP_T+52], [66,-54,SP_T+52],[72,-66,SP_T+50],[72,-83,SP_T+48]]), 7.6, 12);
    sp_tube(sp_sp([SP_CP+[-147.6,-30,132], SP_CP+[-147.6,-48,132], SP_CP+[-140,-82,118], [-140,-70,SP_T+70], [-104,-108,SP_T+44], [-60,-118,SP_T+38], [-1.6,-118,SP_T+38]]), 7.6, 12);
}
// relais et son embase
SP_RL = [160, -150, SP_T];
module sp_relais() translate(SP_RL) { translate([0,0,33]) rbox([28,28,26], 2.4, 16); translate([0,0,19]) rbox([30,30,4], 1); for(p=[[8,0],[-8,0],[0,8],[0,-8]]) translate([p[0],p[1],13]) cube([p[0]==0?6.3:0.8, p[0]==0?0.8:6.3, 11], center=true); }
module sp_relais_symbole() translate(SP_RL+[0,0,46]) linear_extrude(height=0.5) { translate([-9,-7]) difference() { square([9,6]); translate([1,1]) square([7,4]); } translate([-9,3]) square([7,1.2]); translate([-2,3]) rotate(28) square([9,1.2]); translate([6,3]) square([4,1.2]); }
module sp_relais_embase() translate(SP_RL) difference() { union() { translate([0,0,8.4]) rbox([32,32,16.6], 2); translate([0,20,3]) rbox([16,16,6], 1.5); } for(p=[[8,0],[-8,0],[0,8],[0,-8]]) translate([p[0],p[1],13]) cube([p[0]==0?7:1.6, p[0]==0?1.6:7, 12], center=true); }

// ======================================================= BLOC DE VALVES
SP_PO = [[28,18],[28,-18],[-28,18],[-28,-18],[0,-18],[0,18]];      // AV G, AV D, AR G, AR D, compresseur, réservoir
module sp_bv() translate(SP_BV) children();
module sp_b_corps() { translate([0,0,34]) rbox([92,64,24], 3, 16); for(x=[-28,0,28], y=[-14,14]) translate([x,y,14]) cylinder(r=11, h=9, $fn=36); }
module sp_b_bobines() { translate([0,0,14]) rbox([98,68,16], 4, 16); translate([58,0,16]) rbox([22,34,16], 3); translate([0,-41,16]) rbox([26,16,15], 3);
    for(x=[-38,38], y=[-26,26]) translate([x,y,3]) cylinder(r=6, h=6.4, center=true, $fn=28); }
module sp_b_vis() for(p=[[-41,0],[41,0],[-14,0],[14,0]]) translate([p[0],p[1],46]) sp_six(8, 5);
module sp_b_raccords() for(p=SP_PO) translate([p[0],p[1],46]) sp_raccord();
// ======================================================= RÉSERVOIR
module sp_v_corps() sp_y(SP_RV+[0,-180,0]) { sp_t([[0,0],[14,0],[30,3],[46,11],[56,22],[61,36],[62,48],[62,312],[61,324],[56,338],[46,349],[30,357],[14,360],[0,360]], 52); translate([0,0,359]) sp_t([[0,0],[12,0],[12,7],[0,7]], 40); }
module sp_v_raccord() translate(SP_RV+[0,186.2,0]) rotate([-90,0,0]) sp_raccord();
module sp_v_sangles() for(y=[-95,95]) translate(SP_RV+[0,y,0]) { sp_y([0,-13,0]) difference() { cylinder(r=64.6, h=26, $fn=60); translate([0,0,-1]) cylinder(r=62.2, h=28, $fn=60); translate([-80,0.01,-2]) cube([160,80,30]); }
    for(s=[-1,1]) { translate([s*63.4,0,-33]) cube([2.4,26,66.2], center=true); translate([s*74,0,-72.8]) rbox([23,26,2.4], 1); translate([s*74,0,-71.6]) sp_vis(8, 2, 13); } }
module sp_v_patins() for(y=[-95,95]) translate(SP_RV+[0,y,0]) difference() { translate([0,0,-62]) rbox([84,34,23.8], 3); sp_y([0,-30,0]) cylinder(r=62.1, h=60, $fn=60); }

// ======================================================= CONDUITES (tracées du raccord vers le bloc)
function sp_p(i) = [SP_BV[0]+SP_PO[i][0], SP_BV[1]+SP_PO[i][1], SP_T+63];
module sp_l(P) sp_tube(sp_sp(P, 6), 3, 8);
function sp_lav(s) = [[650,s*274,676],[650,s*256,676],[648,s*232,668],[644,s*212,640],[640,s*206,560],[636,s*206,440],[622,s*206,378],[590,s*206,360.5],[520,s*206,359.5],[420,s*206,359.5],[330,s*204,360]];
module sp_l_avg() sp_l(concat(sp_lav(1), [[300,190,368],[284,146,440],[279,80,466],[278,58,450],sp_p(0)]));
module sp_l_avd() sp_l(concat(sp_lav(-1), [[300,-190,368],[284,-110,430],[279,0,466],[278,22,450],sp_p(1)]));
function sp_lar(s) = [[-650,s*345,461],[-650,s*345,476],[-646,s*334,496],[-634,s*300,502],[-616,s*250,486],[-598,s*216,430],[-578,s*205,376],[-540,s*204,360],[-420,s*207,359.5],[-200,s*207,359.5],[0,s*207,359.5],[140,s*207,360]];
module sp_l_arg() sp_l(concat(sp_lar(1), [[186,196,370],[212,150,430],[221,84,462],[222,58,450],sp_p(2)]));
module sp_l_ard() sp_l(concat(sp_lar(-1), [[186,-196,370],[212,-110,425],[221,-6,462],[222,22,450],sp_p(3)]));
module sp_l_comp() sp_l([[-167.6,70,516],[-167.6,70,532],[-160,72,552],[-120,84,562],[-20,112,560],[100,86,520],[190,40,490],[236,24,474],[250,22,450],sp_p(4)]);
module sp_l_res() sp_l([[-400,202,429],[-400,204,430],[-394,210,440],[-370,208,446],[-300,186,430],[-180,176,400],[0,172,390],[130,156,420],[206,104,478],[242,66,470],[250,58,450],sp_p(5)]);
module sp_l_agrafes() for(s=[-1,1], x=[-300,-60,420,540]) translate([x,s*207,355]) difference() { translate([0,0,4.6]) rbox([12,13,9.4], 1.5); translate([0,0,4.6]) sp_x([-10,0,0]) cylinder(r=3.05, h=20, $fn=20); }

// ======================================================= CAPTEURS DE HAUTEUR (côté gauche)
module sp_h_av() translate([500,265,322]) children();
module sp_h_ar() translate([-505,265,322]) mirror([1,0,0]) children();
module sp_h_corps() { translate([0,12.1,0]) rbox([42,17.4,46], 5, 16); translate([-2,12,-29]) rbox([18,14,18], 3); sp_y([0,20,6]) sp_t([[0,0],[15,0],[14,3],[6,4],[6,7],[0,7]], 40);  sp_tube(sp_sp([[-2,12,-37],[-3,12,-47],[-14,11,-58],[-34,9,-60]]), 3, 8); }
module sp_h_tole() difference() { translate([0,1.7,4]) rbox([78,3.3,34], 1.4); }
module sp_h_vis() for(s=[-1,1]) sp_y([s*31,3.5,4]) sp_vis(6, 1.6, 10);
module sp_h_levier() { hull() { sp_y([0,27.2,6]) cylinder(r=9, h=4, $fn=32); sp_y([82,27.2,-8]) cylinder(r=6, h=4, $fn=28); } sp_y([82,24,-8]) sphere(6.4, $fn=24); }
module sp_h_biellette() { translate([82,20,-8]) sphere(8, $fn=24); rod([82,20,-10],[82,20,-84], 3.2, 16); translate([82,20,-85.8]) sphere(8, $fn=24); }
// ======================================================= CAPTEURS D'ACCÉLÉRATION, CALCULATEUR
SP_AC = [[800,240,360],[800,-240,360],[-270,-150,SP_T]];
module sp_acc(i) translate(SP_AC[i]) { translate([0,0,13]) rbox([34,30,25.8], 4, 16); translate([0,0,3]) rbox([62,20,5.8], 2); translate([-22,0,15]) rbox([14,18,14], 2.5); translate([8,0,26]) sp_t([[0,-1],[9,-1],[9,1],[8,1.6],[0,1.6]], 32); }
module sp_acc_vis(i) translate(SP_AC[i]) for(s=[-1,1]) translate([s*25,0,6]) if(s>0) sp_vis(6, 2, 10); else translate([-1,0,0]) sp_vis(6,2,10);
SP_CA = [440, 0, SP_T];
module sp_k_boite() translate(SP_CA) { translate([0,0,9]) rbox([150,124,17.8], 4, 16); for(k=[0:10]) translate([-10,-50+k*10,21]) rbox([112,3.4,9], 1.2); for(x=[-60,60], s=[-1,1]) translate([x,s*68,3]) rbox([20,24,5.8], 2); }
module sp_k_vis() translate(SP_CA) for(x=[-60,60], s=[-1,1]) translate([x,s*72,6]) sp_vis(6, 2, 10);
module sp_k_prises() translate(SP_CA) for(y=[-30,30]) { translate([85,y,11]) rbox([26,48,16], 3); translate([102,y,11]) rbox([12,40,12], 3); translate([84,y,20.4]) rbox([14,16,4], 1.4); }

// ======================================================= CHÂSSIS EN CONTEXTE
module sp_ch_longeron() difference() {
    union() { translate([0,240,320]) rbox([1720,50,80], 10, 16); }
    for(x=[-420,-300,-120,0,120,300,400]) sp_y([x,200,320]) cylinder(r=17, h=80, $fn=32);
}
module sp_ch_tour() translate([650,360,0]) difference() {      // tour d'amortisseur, ouverte côté roue
    union() { translate([0,0,736.3]) cylinder(r=98, h=3, $fn=60);
        difference() { translate([0,0,361]) cylinder(r1=128, r2=98, h=375.4, $fn=60); translate([0,0,360]) cylinder(r1=124.6, r2=94.6, h=376.2, $fn=60); translate([-200,-34,0]) cube([400,400,900]); }
        translate([0,0,361]) difference() { cylinder(r=128,h=3,$fn=60); translate([0,0,-1]) cylinder(r=100,h=6,$fn=60); translate([-200,-34,-5]) cube([400,400,20]); } }
    translate([0,0,730]) cylinder(r=46, h=20, $fn=60); for(a=SP_ST) at_polar(62, a, 730) cylinder(r=5, h=20, $fn=24);
    translate([0,-60,676]) rotate([90,0,0]) cylinder(r=17, h=80, $fn=32);
}
module sp_ch_bras_av() difference() {
    union() {
        hull() { translate([650,300,190]) rbox([40,24,18], 6); translate([650,360,190]) rbox([40,34,22], 6); }
        hull() { translate([650,360,190]) rbox([40,34,22], 6); translate([650,486,190]) rbox([40,40,18], 6); }
        for(s=[-1,1]) { hull() { translate([650,300,190]) rbox([40,24,18], 6); translate([650+s*92,238,194]) rbox([34,34,22], 6); } translate([650+s*92,238,240]) rbox([32,30,76], 4); }
        hull() { translate([600,282,192]) rbox([20,20,14],4); translate([582,285,225]) rbox([20,20,6],2); }
    }
    sp_x([600,360,190]) cylinder(r=6.3, h=100, $fn=28);
    for(s=[-1,1]) sp_x([650+s*37.2-14,360,190]) cylinder(r=24, h=28, $fn=40);
}
module sp_ch_bras_ar() difference() {
    union() {
        translate([0,0,222]) linear_extrude(height=6) offset(r=14,$fn=24) offset(delta=-14) polygon([[-572,250],[-572,420],[-610,500],[-700,500],[-812,440],[-812,360],[-712,250]]);
        translate([-650,345,224]) cylinder(r=58, h=8, $fn=56);
        for(s=[-1,1]) translate([-775+s*22.2,400,248]) rbox([3.4,38,50], 1);
        for(x=[-600,-690]) translate([x,240,248]) rbox([30,32,60], 4);
        
    }
    translate([-650,345,215]) cylinder(r=4.3, h=30, $fn=20); translate([-650,345,215]) cylinder(r=16, h=12.8, $fn=36); sp_x([-830,400,250]) cylinder(r=6.4, h=100, $fn=24);
}
module sp_ch_appuis_ar() {
    difference() { union() { translate([-650,345,432.8]) rbox_v([150,150,5], 20); hull() { translate([-650,268,432.8]) rbox_v([150,10,5], 3); translate([-650,250,362]) rbox_v([150,14,4], 3); } } translate([-650,345,420]) cylinder(r=20.4, h=30, $fn=48); }
    difference() { union() { translate([-775,372,640.4]) rbox_v([140,140,14], 14); hull() { translate([-775,308,640.4]) rbox_v([140,12,14], 4); translate([-775,250,364]) rbox_v([100,20,8], 4); } }
        translate([-775,400,620]) cylinder(r=21, h=40, $fn=48); for(s=[-1,1]) translate([-775+s*42,400,620]) cylinder(r=5.3, h=40, $fn=24); }
}
module sp_ch_moyeu(x, h=420) {      // porte-moyeu et disque
    hull() { translate([x,488,211]) rbox([34,22,26], 6); translate([x,492,290]) rbox([70,22,70], 10); } hull() { translate([x,492,290]) rbox([70,22,70], 10); translate([x,490,h]) rbox([26,18,26], 6); }
    sp_y([x,499,290]) sp_t([[0,0],[40,0],[40,10],[135,10],[136,11],[136,21],[135,22],[66,22],[66,32],[30,32],[30,42],[0,42]], 52);
}
module sp_ch_cote() { sp_ch_longeron(); sp_ch_tour(); sp_ch_bras_av(); sp_ch_bras_ar(); sp_ch_appuis_ar(); sp_ch_moyeu(650); sp_ch_moyeu(-650, 330); }
module sp_ch_gauche() sp_ch_cote();
module sp_ch_droit() sp_dr() sp_ch_cote();
module sp_ch_centre() {
    translate([0,0,353.4]) rbox_v([1120,429,3], 14);
    for(x=[-848,848]) hull() for(y=[-205,205]) translate([x,y,320]) rbox([30,20,56], 8);
    for(x=[-420,0,420]) translate([x,0,340.7]) rbox([60,428,22], 6);
    for(k=[0:11]) let(a=-600+k*100) hull() for(j=[0,1]) let(y=a+j*100) translate([906-y*y/4200,y,320]) rbox([28,8,74], 4);
}
module sp_pneu(x) sp_y([x,-640,290]) sp_t([[218,14],[232,4],[262,0],[286,6],[298,20],[300,60],[300,130],[298,170],[286,184],[262,190],[232,186],[218,176]], 52);
module sp_jante(x) sp_y([x,-640,290]) { sp_t([[210,14],[218,12],[218,178],[210,178],[204,150],[204,40]], 52); for(k=[0:4]) rotate(k*72+18) hull() { translate([50,0,40]) rbox([20,44,16], 4); translate([200,0,34]) rbox([14,60,16], 4); } sp_t([[0,30],[58,30],[62,36],[62,98.9],[0,98.9]], 48); }
module sp_pneus() { sp_pneu(650); sp_pneu(-650); }
module sp_jantes() { sp_jante(650); sp_jante(-650); }

// ======================================================= PANNEAU : trois états, ressort en coupe (face vers -Y local)
module sp_pan() translate([-760,-900,600]) rotate([0,0,148]) scale(1.25) children();
SP_ET = [[-250, 34], [0, 0], [250, -34]];       // position, course du piston (montée : la caisse s'écarte du bras)
function sp_gc(h) = concat([[61,184],[61,168],[63,158],[67.5,140],[69,115],[68.5,95],[67,70-h]], [for(a=[-10:-20:-170]) [58+9*cos(a), 60-h+9*sin(a)]], [[48,66-h],[45.4,70-h],[45.4,87-h]]);
module sp_p_soufflet() for(e=SP_ET) translate([e[0],0,0]) rotate_extrude(angle=180, $fn=72) polygon(sp_bd(sp_gc(e[1]), 3.4));
module sp_p_piston() for(e=SP_ET) translate([e[0],0,-e[1]]) rotate_extrude(angle=180, $fn=72) polygon([[0,-10],[42,-10],[48,-2],[49,18],[46,46],[43.6,58],[43.6,89],[41,92],[37,92],[37,4],[0,4]]);
module sp_p_tete() for(e=SP_ET) translate([e[0],0,0]) rotate_extrude(angle=180, $fn=72) polygon([[5,186],[56,186],[56,167],[59.2,167],[59.2,185.4],[62.8,185.4],[63,196],[60,199],[20,199],[20,214],[5,214]]);
module sp_p_butee() for(e=SP_ET) translate([e[0],0,0]) rotate_extrude(angle=180, $fn=48) polygon([[7,186],[24,186],[24,172],[19,166],[21,158],[14,150],[7,150]]);
module sp_p_fond() { translate([0,76,172]) rbox([800,6,476], 3); }
module sp_p_tuyau() for(e=SP_ET) { translate([e[0],0,214]) cylinder(r=5, h=36, $fn=24); translate([e[0],0,276]) cylinder(r=5, h=30, $fn=24); }
module sp_p_valve_o() for(i=[0,2]) sp_p_vv(i, 0);
module sp_p_valve_f() sp_p_vv(1, 90);
module sp_p_vv(i, a) translate([SP_ET[i][0],0,263]) rotate([90,0,0]) { difference() { cylinder(r=15, h=12, center=true, $fn=48); rotate(a) cube([9,60,20], center=true); } }
module sp_fl2(l=44, w=8) linear_extrude(height=4) polygon([[-w/2,0],[w/2,0],[w/2,l-16],[w*1.25,l-16],[0,l],[-w*1.25,l-16],[-w/2,l-16]]);
module sp_p_fleche_m() translate([SP_ET[0][0],0,0]) { translate([24,-2,302]) rotate([90,180,0]) sp_fl2(); translate([88,-2,150]) rotate([90,0,0]) sp_fl2(60,10); translate([-88,-2,150]) rotate([90,0,0]) sp_fl2(60,10); }
module sp_p_fleche_d() translate([SP_ET[2][0],0,0]) { translate([24,-2,258]) rotate([90,0,0]) sp_fl2(); translate([88,-2,210]) rotate([90,180,0]) sp_fl2(60,10); translate([-88,-2,210]) rotate([90,180,0]) sp_fl2(60,10); }
module sp_tx(t, s, p) translate(p) rotate([90,0,0]) linear_extrude(height=1.6) text(t, size=s, halign="center", valign="center", font="DejaVu Sans:style=Bold");
module sp_p_texte() for(i=[0:2]) { sp_tx(["MONTÉE","MAINTIEN","DESCENTE"][i], 30, [SP_ET[i][0],72.4,372]); sp_tx(["air admis","vanne fermée","air rejeté"][i], 20, [SP_ET[i][0],72.4,334]); }

// ======================================================= VARIANTE : amortisseur piloté sur ressort hélicoïdal
module sp_he() translate([100,-1130,150]) children();
module sp_he_corps() { sp_a_amortisseur(); translate([0,0,224]) sp_t([[27.2,0],[34,0],[64,8],[72,10],[72,18],[70,18],[69,12.6],[60,11],[34,4],[27.2,4]], 44); }
module sp_he_ressort() translate([0,0,236.8]) ressort(59, 6, 6, 258, 18, 8);
module sp_he_coupelle() { sp_a_coupelle_tole(); translate([0,0,494.9]) sp_t([[30,24.6],[30,21],[48,20],[53,4],[72,2],[72,0],[50,0],[45,16],[24,18],[24,24.6]], 44); }
module sp_he_noir() { sp_a_coupelle_gomme(); sp_t([[10.1,441],[15,440],[18,445],[17,452],[21,458],[21,464],[17,470],[21,477],[22,488],[22,519],[10.1,519]], 48); }
