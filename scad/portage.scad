// Thème PORTAGE — barres de toit profilées à pieds pour toit nu, coffre de toit, porte-vélos sur boule d'attelage avec un vélo ;
// pieds pour points de fixation et pour barres longitudinales, porte-vélos de toit et de hayon en variantes ; arrière de voiture en contexte.
// Repère de la vue attelage : X vers l'avant, Y vers la gauche, Z vers le haut, sol à Z = 0, X = 0 sur la peau du pare-chocs, au milieu.
// Boule Ø 50 en [-95, 0, 400]. Cotes représentatives, sans référence de produit. Surfaces : polyèdres directs, sans opération booléenne.
include <attelage.scad>

PT_XB = [900, 1700];                // axes des barres de toit
PT_ZB = 1590;                       // axe du profil de barre
PT_XF = 2380;                       // coupe avant de la caisse
PT_XV = -300;  PT_XV2 = -490;       // rails à vélo
PT_XA = -196;                       // arceau

// ---------- utilitaires
function pt_moy(P) = [for (k=[0:len(P[0])-1]) let(s=[for (p=P) p[k]]) s * [for (p=P) 1] / len(P)];
function pt_ch(P, n=2, c=14) = n == 0 ? P : let(L=len(P)) pt_ch([for (i=[0:L-1]) let(a=P[i], b=P[(i+1)%L], t=min(0.25, c/norm(b-a))) each [a*(1-t)+b*t, a*t+b*(1-t)]], n-1, 1e6);   // coins adoucis, coupe de c mm au plus
module pt_loft(S) {                 // solide fermé par une suite d'anneaux de même nombre de points
    m=len(S); k=len(S[0]);
    polyhedron(points=[for (r=S) each r], faces=concat(
        [for (i=[0:m-2], j=[0:k-1]) let(a=i*k+j, b=i*k+(j+1)%k, c=a+k, d=b+k) each [[a,c,b],[b,c,d]]],
        [[for (j=[0:k-1]) j]], [[for (j=[k-1:-1:0]) (m-1)*k+j]]), convexity=10);
}
module pt_plat(P, h, r=3, n=2) {    // plaque épaisse à arêtes rondes, contour P adouci, centrée en z
    Q=pt_ch(P,n); c=pt_moy(Q);
    function ins(d) = [for (q=Q) let(v=q-c, l=norm(v)) c + v*max(0.05,(l-d)/l)];
    pt_loft([for (s=[-1,1], a=(s<0 ? [0:22.5:90] : [90:-22.5:0])) let(z=s*(h/2-r+r*cos(a)), W=ins(r*(1-sin(a)))) [for (q=W) [q[0],q[1],z]]]);
}
module pt_coque(P, Q) {             // nappe épaisse : P et Q, deux grilles de mêmes dimensions
    n=len(P); m=len(P[0]); N=n*m; function id(k,i,j)=k*N+i*m+j;
    function q(a,b,c,d) = [[a,b,c],[a,c,d]];
    polyhedron(points=concat([for (r=P) each r],[for (r=Q) each r]), faces=concat(
        [for (i=[0:n-2], j=[0:m-2]) each q(id(0,i,j),id(0,i+1,j),id(0,i+1,j+1),id(0,i,j+1))],
        [for (i=[0:n-2], j=[0:m-2]) each q(id(1,i,j),id(1,i,j+1),id(1,i+1,j+1),id(1,i+1,j))],
        [for (j=[0:m-2]) each q(id(0,0,j),id(0,0,j+1),id(1,0,j+1),id(1,0,j))],
        [for (j=[0:m-2]) each q(id(0,n-1,j),id(1,n-1,j),id(1,n-1,j+1),id(0,n-1,j+1))],
        [for (i=[0:n-2]) each q(id(0,i,0),id(1,i,0),id(1,i+1,0),id(0,i+1,0))],
        [for (i=[0:n-2]) each q(id(0,i,m-1),id(0,i+1,m-1),id(1,i+1,m-1),id(1,i,m-1))]), convexity=10);
}
module pt_ruban(P, l, e=2, ferme=false) {   // bande de largeur l (selon z local) le long d'une courbe plane [x, y]
    n=len(P);
    function t(i) = at_u(ferme ? P[(i+1)%n]-P[(i+n-1)%n] : P[min(i+1,n-1)]-P[max(i-1,0)]);
    function o(i,d) = let(v=t(i)) P[i]+d*[-v[1],v[0]];
    linear_extrude(height=l, center=true) { if (ferme) difference() { polygon([for (i=[0:n-1]) o(i,-e)]); polygon(P); }
        else polygon(concat([for (i=[0:n-1]) o(i,0)], [for (i=[n-1:-1:0]) o(i,-e)])); }
}
module pt_trait(P, r) for (i=[0:len(P)-2]) hull() { translate(P[i]) circle(r,$fn=16); translate(P[i+1]) circle(r,$fn=16); }
module pt_yz(x=0) translate([x,0,0]) at_yz() children();            // plan (y, z), épaisseur selon X
module pt_cote(s) { if (s>0) children(); else mirror([0,1,0]) children(); }
module pt_quatre(s) for (x=PT_XB) translate([x,0,0]) pt_cote(s) children();

// ======================================================= CONTEXTE : ARRIÈRE DE LA VOITURE
function pt_r(z) = lookup(z, [[245,33],[262,25],[290,13],[330,4],[370,0],[470,0],[505,3],[560,9],[600,12],[622,24],[640,30],[720,36],[800,48],[900,66],[960,92],[1000,112],[1405,345],[1420,356],[1450,372],[1475,400],[1490,450],[1498,540],[1502,700]]);
function pt_w(z) = lookup(z, [[245,817],[290,837],[370,850],[505,847],[600,838],[640,826],[800,812],[900,800],[960,786],[1405,616],[1420,606],[1450,585],[1475,540],[1490,455],[1498,290],[1502,0.6]]);
function pt_zt(y) = lookup(abs(y), [[0.6,1502],[290,1498],[455,1490],[540,1475],[585,1450],[606,1420]]);
function pt_c(u, z, e=0) = let(n=2/3.4, c=cos(u), s=sin(u)) [pt_r(z)+e+330*(1-pow(abs(c),n)), (pt_w(z)-e)*sign(s)*pow(abs(s),n), z];
module pt_peau(Z, u0, u1, m=36, e=3, ez=0) pt_coque([for (z=Z) [for (j=[0:m]) pt_c(u0+(u1-u0)*j/m, z, e)-[0,0,ez]]], [for (z=Z) [for (j=[0:m]) pt_c(u0+(u1-u0)*j/m, z)]]);
function pt_arche(x) = let(d=abs(x-690)) d < 345 ? 315+sqrt(345*345-d*d) : 262;
module pt_flanc() at_deux() pt_flanc_g();
module pt_flanc_g(e=3) {
    X=concat([345],[for (a=[180:-9:0]) 690+344.9*cos(a)],[1100,1700,PT_XF]);
    function g(i,v,d) = let(z=pt_arche(X[i])+(960-pt_arche(X[i]))*v/10, s=(X[i]-345)/(PT_XF-345), x0=pt_r(z)+330) [x0+(PT_XF-x0)*s, pt_w(z)-d, z];
    pt_coque([for (i=[0:len(X)-1]) [for (v=[0:10]) g(i,v,0)]], [for (i=[0:len(X)-1]) [for (v=[0:10]) g(i,v,e)]]);
}
PT_ZH = [960,1000,1100,1200,1300,1405];
function pt_anneau(z, e=0) = concat([[PT_XF,-(pt_w(z)-e),z]], [for (u=[-90:4:-2]) pt_c(u,z,e)], [for (u=[2:4:90]) pt_c(u,z,e)], [[PT_XF,pt_w(z)-e,z]]);
module pt_c_caisse(k) {                     // une surface à la fois : elles se touchent sans se couper
    if (k==0) pt_peau([245,262,290,330,370,470,505,560,600,622], -89, 89, 48);        // pare-chocs
    if (k==1) pt_peau([626,640,720,800,900,960], -44, 44, 28);                        // hayon
    if (k==2) for (s=[-1,1]) pt_peau([626,640,720,800,900,960], s*80-8, s*80+8, 10);
    if (k==3) pt_flanc();
    if (k==4) for (s=[-1,1]) pt_peau([963,1000,1100,1200,1300,1405], s*74-16, s*74+16, 16);      // montants arrière
}
module pt_c_pavillon() { Z=[1420,1430,1440,1450,1463,1475,1483,1490,1498,1502]; pt_coque([for (z=Z) pt_anneau(z,2)-[for (q=pt_anneau(z)) [0,0,2]]], [for (z=Z) pt_anneau(z)]); }
module pt_c_vitres() {
    pt_peau([975,1000,1100,1200,1300,1398], -55, 55, 30, 4);
    at_deux() pt_coque([for (z=[985,1100,1250,1396]) [for (x=[760,1300,1880,PT_XF]) [x,pt_w(z),z]]], [for (z=[985,1100,1250,1396]) [for (x=[760,1300,1880,PT_XF]) [x,pt_w(z)-4,z]]]);
}
module pt_c_feux() for (s=[-1,1]) pt_peau([630,720,800,900,955], s*58-12, s*58+12, 14, 12);
module pt_c_attelage() { at_traverse(); at_ferrures(); translate([AT_XR,0,0]) at_tour([[0,240],[20.4,240],[20.4,372],[0,372]],48); at_cou_bras(); }
module pt_c_boule() at_boule();
module pt_c_prise() { at_support(); at_prise_pos() at_prise_corps(13); }

// ======================================================= BARRES DE TOIT
PT_PR = [[-40,-1],[-36,-8],[-22,-13],[0,-14],[20,-13],[34,-8],[40,0],[36,9],[24,14],[-26,14],[-37,9]];      // profil, x vers l'avant
module pt_barres() for (x=PT_XB) translate([x,0,PT_ZB]) rotate([90,0,0]) linear_extrude(height=1236, center=true) difference() {
    polygon(pt_ch(PT_PR,2));
    offset(delta=-2.6) difference() { polygon(pt_ch(PT_PR,2)); translate([0,6]) square([27,20], center=true); for (s=[-1,1]) translate([s*17,0]) square([2,60], center=true); }
    translate([0,14]) square([10,5.6], center=true);                 // rainure en T
    translate([0,8]) square([20,8], center=true);
}
module pt_barres_joint() for (x=PT_XB) translate([x,0,PT_ZB+12.2]) rotate([90,0,0]) linear_extrude(height=1232, center=true) polygon([[-4.8,-1.8],[4.8,-1.8],[4.8,1.6],[3.6,2.8],[-3.6,2.8],[-4.8,1.6]]);
module pt_barres_bouts() for (x=PT_XB, s=[-1,1]) translate([x,s*618.2,PT_ZB]) rotate([-s*90,0,0]) mirror([0,s>0?1:0,0]) {
    Q=pt_ch(PT_PR,2); pt_loft([for (q=[[0,1.03],[7,1.03],[12,0.9],[15,0.66],[16.4,0.36]]) [for (p=Q) [p[0]*q[1],p[1]*q[1],q[0]]]]);
}

// ======================================================= PIEDS POUR TOIT NU, y local vers l'extérieur
module pt_pied() translate([0,0,0]) at_yz() pt_plat([[466,pt_zt(466)+7.8],[500,pt_zt(500)+7.8],[540,pt_zt(540)+8.4],[562,pt_zt(562)+9],[584,1500],[594,1548],[594,1576.3],[474,1576.3],[484,1545],[472,1515]], 76, 9);
module pt_pied_semelle() { Y=[458,480,500,520,540,556,568]; function g(d,e) = [for (y=Y) [for (x=[-44+e,-40,40,44-e]) [x,y,pt_zt(y)+d]]]; pt_coque([for (r=g(7,2)) [for (k=[3:-1:0]) r[k]]], [for (r=g(0.4,0)) [for (k=[3:-1:0]) r[k]]]); }
module pt_griffe() {
    at_yz() pt_ruban(at_spl([[603,1545],[600,1500],[600,1462],[606,1441],[612,1426],[613.4,1417],[609,1413],[598,1412.4]],5), 58, -3);
}
module pt_griffe_patin() translate([0,0.4,0]) at_yz() pt_ruban(at_spl([[606,1437],[609.6,1426],[610.6,1419]],4), 60, 1.6);
module pt_griffe_vis() translate([0,0,1526]) rotate([-90,0,0]) { translate([0,0,606]) { at_tour([[0,0],[11,0],[11,2],[0,2]],32); difference() { translate([0,0,1.9]) cylinder(r=7,h=8,$fn=32); translate([0,0,6]) cylinder(r=3.4,h=6,$fn=6); } } translate([0,0,560]) cylinder(r=3.9,h=47,$fn=20); }
module pt_capot() { pt_capot_peau(); for (s=[-1,1]) translate([s*26,608,1564]) rbox([9,28.2,11],2,8); }
module pt_capot_peau() at_yz() pt_ruban(at_spl([[623,1574],[625,1552],[622,1520],[616,1488],[612,1468]],6), 74, 3);
module pt_serrure_pied() translate([0,623,1548]) rotate([-90,0,0]) pt_barillet();
module pt_barillet(r=9) difference() { union() { at_tour([[0,-9],[r-2,-9],[r-2,-0.5],[r+2,-0.5],[r+2,2],[r+0.6,3.2],[r-1,3.4],[r-1.6,2.6],[0,2.6]],40); } translate([0,0,2.4]) cube([1.8,r*1.1,3], center=true); }
module pt_cle() rotate([-90,0,0]) { translate([0,0,12]) cube([1.6,7,22], center=true); translate([0,0,33]) rotate([0,90,0]) pt_plat([[-12,-10],[10,-13],[14,0],[10,13],[-12,10]],5,1.6); }

// ======================================================= COFFRE DE TOIT : anneaux [z, x arrière, x avant, demi-largeur]
PT_K = 68;
function pt_an(q, e=0, n=PT_K) = let(m=(q[1]+q[2])/2, a=max(1,(q[2]-q[1])/2-e), b=max(1,q[3]-e)) [for (k=[0:n-1]) let(u=360*(k+0.5)/n, c=cos(u), s=sin(u)) [m+a*sign(c)*pow(abs(c),0.42), b*sign(s)*pow(abs(s),0.42), q[0]]];
PT_HAUT = [[1702.2,480,2232,392],[1720,480,2231,392],[1752,484,2222,390],[1757,489,2214,385],[1800,494,2184,382],[1850,508,2126,375],[1895,528,2050,363],[1932,556,1966,345],[1960,590,1880,320],[1980,632,1790,288],[1993,690,1690,244],[2000,770,1580,186],[2003,900,1430,110],[2004,1100,1230,30],[2004.2,1160,1170,3]];
PT_BAS = [[1700,480,2232,392],[1682,482,2226,390],[1660,492,2204,382],[1638,520,2160,364],[1620,570,2090,332],[1609,640,2000,288],[1605.6,720,1900,236],[1605.4,860,1760,150],[1605.4,1150,1450,40],[1605.4,1300,1310,3]];
function pt_rg(P,a,b) = [for (i=[a:(b>a?1:-1):b]) P[i]];
module pt_c_haut() {
    n=len(PT_HAUT)-1; e=3;
    pt_loft(concat([for (q=pt_rg(PT_HAUT,0,n)) pt_an(q)], [for (q=pt_rg(PT_HAUT,n,0)) pt_an(q-[e,0,0,0]*(q[0]>1703?1:0),e)]));
}
module pt_c_bas_brut() {
    n=len(PT_BAS)-1; e=3;
    pt_loft(concat([for (q=pt_rg(PT_BAS,0,n)) pt_an(q+[e,0,0,0]*(q[0]<1699?1:0),e)], [for (q=pt_rg(PT_BAS,n,0)) pt_an(q)]));
}
module pt_coffre_haut() pt_c_haut();
module pt_coffre_filets() for (s=[-1,1]) for (y=[90,190]) pt_filet(s,y);
module pt_filet(s,y) {         // deux nervures de chaque côté du capot
    function zc(x,y) = max([for (i=[0:len(PT_HAUT)-2]) let(p=PT_HAUT[i], b=p[3], m=(p[1]+p[2])/2, a=(p[2]-p[1])/2, v=pow(abs(x-m)/a,4.76)+pow(y/b,4.76)) v<=1 ? let(q=PT_HAUT[i+1], v2=pow(abs(x-(q[1]+q[2])/2)/((q[2]-q[1])/2),4.76)+pow(y/q[3],4.76)) v2<=1 ? 0 : p[0]+(q[0]-p[0])*(1-pow(v,1/4.76))/(pow(v2,1/4.76)-pow(v,1/4.76)) : 0]);
    at_tube([for (x=[660:35:1850]) [x,s*y,zc(x,y)-0.3]], 3.4, -1, 10);
}
module pt_coffre_bas() difference() {
    pt_c_bas_brut();
    for (x=PT_XB, y=[-190,190], s=[-1,1]) translate([x+s*52,y,1607]) cube([11,34,20], center=true);
}
module pt_coffre_rebord() { P=pt_an([1697.8,476,2236,396]); N=len(P); at_tube(concat(P,[P[0]]), 4, -1, 10); }
module pt_fixations() for (x=PT_XB, y=[-190,190]) translate([x,y,0]) {
    for (s=[-1,1]) scale([s,1,1]) rotate([90,0,0]) linear_extrude(height=28,center=true) pt_trait([[38,1614.6],[46,1614.6],[50,1611.5],[51.4,1606],[51.4,1590],[48,1578],[42,1573.6],[32,1572.8]],2.1);
}
module pt_fixations_molette() for (x=PT_XB, y=[-190,190]) translate([x,y,0]) {
    translate([0,0,1612.6]) pt_plat([[-62,-28],[62,-28],[62,28],[-62,28]], 7, 2.4);
    translate([0,0,1616.6]) { at_tour([[0,0],[18,0],[18,8],[30,8.2],[32,11],[32,30],[29,34],[0,35]],56); for (k=[0:9]) rotate(k*36) translate([31,0,10]) cylinder(r=3.4,h=20,$fn=12); }
}
PT_V = [[760,-226,1636.8],[760,206,1948]];
function pt_vb(d) = d == 0 ? PT_V[1] : [760,206,1908];         // la coque descend vers l'avant
module pt_verins_corps() for (d=[0,1130]) translate([d,0,0]) let(a=PT_V[0], b=pt_vb(d), u=at_u(b-a)) { rod(a+u*14, a+u*300, 9, 24); rod(a, a+u*18, 5, 16); translate(a) sphere(9,$fn=24); translate(a-[0,0,14]) cylinder(r=11,h=9,center=true,$fn=28); translate(a-[0,0,22]) rbox([36,34,7],2,10); }
module pt_verins_tige() for (d=[0,1130]) translate([d,0,0]) let(a=PT_V[0], b=pt_vb(d), u=at_u(b-a)) { rod(a+u*298, b, 4.2, 18); translate(b) sphere(8,$fn=24); }
module pt_verins_rotule() for (d=[0,1130]) translate(pt_vb(d)+[d,0,0]) { cylinder(r=8,h=d==0?33:37.8,$fn=24); if (d==0) translate([0,0,34.4]) rbox([34,34,6],2,10); }
module pt_serrure_coffre() translate([1355,392.4,1732]) rotate([-90,0,0]) { pt_barillet(12); translate([0,0,0.6]) rotate(0) difference() { at_tour([[14,-0.4],[24,-0.4],[26,1],[24,3],[14,3]],48); } }
module pt_sangles_coffre() for (x=[1130,1480]) translate([x,0,0]) { rotate([0,0,90]) rotate([90,0,0]) pt_ruban(at_spl([[-214,1608.7],[-120,1608.7],[0,1608.7],[120,1608.7],[214,1608.7]],3), 26, -1.8); }
module pt_sangles_boucle() for (x=[1130,1480]) translate([x,40,1616]) rbox([44,62,11],3,12);

// ======================================================= PORTE-VÉLOS SUR BOULE
module pt_pv_cadre() {
    L=pt_ch([[-190,-300],[-590,-300],[-590,300],[-190,300]],3,130); at_tube([for (p=concat(L,[L[0]])) [p[0],p[1],440]], 15, -1, 18);
    translate([-392,0,440]) rotate([0,-90,0]) pt_plat([[-24,-34],[24,-34],[24,34],[-24,34]], 400, 6, 2);
    for (s=[-1,1]) translate([-605,s*180,440]) rbox([44,40,30],5,14);
}
module pt_pv_arceau() at_tube(concat([[PT_XA,-170,455.2]], at_spl([[PT_XA,-170,470],[PT_XA,-170,800],[PT_XA,-170,1020],[PT_XA,-120,1085],[PT_XA,0,1095],[PT_XA,120,1085],[PT_XA,170,1020],[PT_XA,170,800],[PT_XA,170,470]],8), [[PT_XA,170,455.2]]), 14, -1, 20);
module pt_pv_rails() for (x=[PT_XV,PT_XV2]) translate([x,0,455.2]) rotate([90,0,0]) linear_extrude(height=1420, center=true) offset(r=1,$fn=8) offset(delta=-1) polygon([[-36,0],[36,0],[44,26],[40,26],[33,10],[20,10],[17,14],[-17,14],[-20,10],[-33,10],[-40,26],[-44,26]]);
module pt_pv_embouts() for (x=[PT_XV,PT_XV2], s=[-1,1]) translate([x,s*712,468.5]) rotate([90,0,0]) pt_plat([[-38,-15],[38,-15],[47,15],[-47,15]], 9, 3);
module pt_pv_bras_axe(y,z) translate([0,y,z]) rotate([0,-90,0]) children();         // z local vers l'arrière
module pt_anse(ri, re, h) rotate_extrude($fn=44) polygon([[ri,-h/2+2],[ri,h/2-2],[ri+2,h/2],[re-2,h/2],[re,h/2-2],[re,-h/2+2],[re-2,-h/2],[ri+2,-h/2]]);
PT_T1 = 50.25;                      // inclinaison du tube oblique
module pt_pv_bras() for (b=[[-170,960.4,50.25],[170,1033.5,-14.3]]) {
    translate([PT_XA,b[0],b[1]]) pt_anse(14.1,24,34);
    translate([PT_XV,b[0],b[1]]) rotate([b[2],0,0]) pt_anse(17.3,27,34);
    rod([PT_XA-23,b[0],b[1]],[PT_XV+26,b[0],b[1]],9,24);
}
module pt_pv_molettes() for (b=[[-170,960.4,1],[170,1033.5,-1]]) translate([PT_XA,b[0],b[1]]) rotate([0,90,0]) translate([0,0,23.6]) { cylinder(r=7,h=8,$fn=24); translate([0,0,7.6]) { at_tour([[0,0],[17,0],[19,2],[19,13],[16,16],[0,16.5]],40); for (k=[0:5]) rotate(k*60) translate([17.5,0,1]) cylinder(r=5,h=13.5,$fn=16); } }
module pt_collier() translate([AT_BX,0,0]) {
    at_tour(concat([for (a=[-37:7:89]) [25.15*cos(a), 400+25.15*sin(a)]], [[0,425.2],[0,447],[34,447],[41,443],[45,436],[45,402],[42,396],[40,386],[37,382.5],[21,382.5]]), 72);
    for (s=[-1,1]) translate([8,s*46,419]) rotate([s*90,0,0]) cylinder(r=9,h=8,center=true,$fn=6);
    translate([-60,0,433]) rotate([0,-90,0]) pt_plat([[-14,-25],[18,-25],[18,25],[-14,25]], 39.4, 6);
}
module pt_levier() {
    translate([-104,0,455]) rotate([90,0,0]) pt_plat([[-22,-7.8],[24,-7.8],[24,16],[4,25],[-22,14]], 36, 5);
    at_tube(at_spl([[-112,0,466],[-150,0,486],[-186,0,512],[-212,0,540]],6), 8, -1, 18);
}
module pt_levier_poignee() rod([-196,0,522.6],[-262,0,594],13.5,28);
module pt_serrure_collier() translate([-88,18.4,462]) rotate([-90,0,0]) pt_barillet(7);

// ---------- rampe de feux et plaque (normale vers l'arrière)
module pt_ar(x,y,z) translate([x,y,z]) rotate([0,-90,0]) rotate([0,0,-90]) children();      // x local = -Y (à droite pour qui suit la voiture), y = Z, z = arrière
module pt_rampe() {
    pt_ar(-643,0,440) { pt_plat([[-590,-62],[590,-62],[600,0],[590,62],[-590,62],[-600,0]], 30, 7); }
    pt_ar(-660,0,502) for (s=[-1,1]) translate([s*60,-2,0]) rbox([46,16,30],4,12);           // éclaireurs de plaque
}
module pt_rampe_feux(k) pt_ar(-661.4,0,440) for (s=[-1,1]) {
    if (k==0) translate([s*515,0,0]) pt_plat([[-52,-50],[52,-50],[52,50],[-52,50]], 14, 5, 2);
    if (k==1) translate([s*428,24,0]) pt_plat([[-32,-24],[32,-24],[32,24],[-32,24]], 14, 5, 2);
    if (k==2) translate([s*428,-26,0]) pt_plat([[-32,-23],[32,-23],[32,23],[-32,23]], 14, 5, 2);
}
module pt_plaque() pt_ar(-659.5,0,434) rbox_v([520,110,3],8);
module pt_plaque_texte() pt_ar(-660.9,0,434) linear_extrude(height=0.8) text("AB-123-CD", size=62, halign="center", valign="center", font="DejaVu Sans Mono:style=Bold", $fn=16);
module pt_plaque_bleu() pt_ar(-660.9,0,434) for (s=[-1,1]) translate([s*238,0,0]) rbox_v([40,106,0.8],6);
module pt_cable() at_tube(at_spl([[-626,120,440],[-618,135,418],[-560,140,404],[-420,140,402],[-260,142,396],[-150,150,330],[-120,160,240],[-90,AT_YP,206],[-62,AT_YP,AT_ZP]],8), 4.6, -1, 12);
module pt_fiche() translate([20,AT_YP,AT_ZP]) rotate([0,-90,0]) at_tour([[0,25.4],[27,25.4],[29,28],[29,52],[24,60],[14,68],[9,82],[0,82]],56);

// ======================================================= VÉLO TRÈS SIMPLIFIÉ (avant vers -Y)
PT_AR=[520,810]; PT_AV=[-520,810]; PT_BB=[95,740]; PT_DB=[-380,1135]; PT_DH=[-345,1250]; PT_SH=[210,1190];
function pt_v(p,x=0) = [PT_XV+x,p[0],p[1]];
module pt_velo_cadre() {
    rod(pt_v(PT_BB),pt_v(PT_DB),16.8,28); rod(pt_v(PT_BB),pt_v(PT_SH),16.8,28); rod(pt_v([-352,1226]),pt_v([204,1166]),15,24); rod(pt_v(PT_DB-[2,8]),pt_v(PT_DH),20,28);
    translate(pt_v(PT_BB)) rotate([0,90,0]) cylinder(r=23,h=74,center=true,$fn=32);
    for (s=[-1,1]) { at_tube(at_spl([pt_v(PT_BB+[20,2],s*18),pt_v(PT_BB+[170,28],s*34),pt_v(PT_AR,s*56)],6),8,6.5,14); at_tube(at_spl([pt_v([203,1160],s*12),pt_v([330,1040],s*32),pt_v(PT_AR,s*56)],6),7,6,14);
        at_tube(at_spl([pt_v([-386,1118],s*8),pt_v([-398,1096],s*44),pt_v([-440,990],s*50),pt_v(PT_AV,s*50)],6),13,8,16); }
}
module pt_velo_pneus() for (p=[PT_AR,PT_AV]) translate(pt_v(p)) rotate([0,90,0]) rotate_extrude($fn=84) translate([322.4,0]) circle(17.8,$fn=16);
module pt_velo_noir() {
    at_tube(at_spl([pt_v([-354,1312],-300),pt_v([-366,1312],-140),pt_v([-382,1306],0),pt_v([-366,1312],140),pt_v([-354,1312],300)],6),11,-1,16);
    for (s=[-1,1]) rod(pt_v([-354,1312],s*196),pt_v([-354,1312],s*302),16,20);
    rod(pt_v([-341,1262]),pt_v([-380,1304]),16,20);
    pt_loft([for (q=[[128,1326,14,8],[150,1330,20,16],[200,1330,30,20],[245,1332,66,22],[290,1336,78,22],[318,1338,60,14]]) [for (k=[0:19]) let(a=k*18) [PT_XV+q[2]*cos(a), q[0], q[1]+q[3]*sin(a)*(sin(a)>0?0.6:1)]]]);
}
module pt_velo_metal() {
    for (p=[PT_AR,PT_AV]) translate(pt_v(p)) rotate([0,90,0]) {
        rotate_extrude($fn=72) translate([298,0]) square([12,22],center=true); cylinder(r=17,h=92,center=true,$fn=24); 
        for (k=[0:13]) rotate(k*360/14) translate([0,(k%2)*8-4,0]) rotate([0,90,0]) cylinder(r=1.5,h=298,$fn=6);
    }
    rod(pt_v(PT_BB,-64),pt_v(PT_BB,64),9,20);
    rod(pt_v([209,1186]),pt_v([232,1322]),13,20);
    translate(pt_v(PT_BB,-46)) rotate([0,90,0]) difference() { cylinder(r=74,h=4,center=true,$fn=48); for (k=[0:4]) rotate(k*72+36) translate([44,0,0]) cylinder(r=17,h=9,center=true,$fn=20); }
    for (s=[-1,1]) { rod(pt_v(PT_BB,s*56),pt_v(PT_BB+s*[0,166],s*62),8,14); translate(pt_v(PT_BB+s*[0,166],s*104)) rbox([84,74,18],4,10); }
}

// ======================================================= SANGLES D'ARRIMAGE
module pt_sangles_roues() for (s=[-1,1]) translate(pt_v([s*520,0])) rotate([90,0,0]) pt_ruban(at_spl([[-47.6,466],[-43,492],[-26,512],[-13,530],[0,535.5],[13,530],[26,512],[43,492],[47.6,466]],5), 25, -2.4);
module pt_sangles_roues_boucle() for (s=[-1,1]) translate(pt_v([s*520,498],-43)) rotate([0,24,0]) rbox([10,34,30],2.5,10);
module pt_sangle_securite() translate([0,0,880]) { A=[PT_XA,170]; B=[PT_XV,131];
    P=concat([for (a=[-80:20:80]) A+16*[cos(a+22),sin(a+22)]], [for (a=[100:20:260]) B+20.8*[cos(a+22),sin(a+22)]]); pt_ruban(P, 30, 2.2, true); }
module pt_sangle_securite_boucle() translate([-252,173,880]) rotate([0,0,24]) rbox([52,9,38],3,10);

// ======================================================= VARIANTES
module pt_var_point() {                    // pied vissé dans l'insert du pavillon (agrandi)
    at_yz() pt_plat([[-46,8],[46,8],[52,16],[36,60],[40,92],[-40,92],[-36,60],[-52,16]], 72, 8);
}
module pt_var_point_metal() { translate([0,0,-26]) cylinder(r=4,h=36,$fn=24); translate([0,-0,-26]) at_tour([[4.2,0],[8,0],[8,20],[13,20],[13,22],[4.2,22]],32); }
module pt_var_point_tole() translate([0,0,-1.6]) rotate([0,0,0]) difference() { rbox_v([230,230,2.4],26); cylinder(r=8.4,h=9,center=true,$fn=32); }
module pt_var_point_semelle() translate([0,0,3.8]) difference() { rbox_v([92,112,7],14); cylinder(r=8,h=20,center=true,$fn=24); }
module pt_var_rail() { translate([0,0,44]) rotate([0,90,0]) scale([1,1.25,1]) cylinder(r=15,h=330,center=true,$fn=44); for (s=[-1,1]) translate([s*140,0,18]) rotate([90,0,0]) pt_plat([[-34,-18],[34,-18],[16,22],[-16,22]],24,5); }
module pt_var_rail_pied() difference() {
    at_yz() pt_plat([[-32,34],[-32,62],[-44,82],[-44,112],[44,112],[44,82],[32,62],[32,34]], 78, 7);
    translate([0,0,44]) rotate([0,90,0]) scale([1,1.25,1]) cylinder(r=15.2,h=120,center=true,$fn=44);
    translate([0,0,30]) cube([120,38.2,26],center=true);
}
module pt_var_rail_bride() { translate([0,0,24.6]) rbox([60,58,7],2.4,12); for (s=[-1,1]) translate([0,s*25.4,16]) cylinder(r=3.6,h=30,$fn=20); for (s=[-1,1]) translate([0,s*25.4,15]) at_six(12,6.4); }
module pt_var_barre(z) translate([0,0,z+14]) rotate([90,0,0]) linear_extrude(height=230,center=true) difference() { polygon(pt_ch(PT_PR,2)); offset(delta=-3) polygon(pt_ch(PT_PR,2)); }

module pt_toit_rail() { rotate([90,0,90]) linear_extrude(height=1380,center=true) polygon([[-30,0],[30,0],[36,24],[32,24],[26,8],[-26,8],[-32,24],[-36,24]]); }
module pt_toit_noir() {
    for (x=[-400,400]) translate([x,0,-7]) rbox([90,80,14],4,12);
    for (x=[-500,500]) translate([x,0,20]) rotate([90,0,0]) pt_ruban(at_spl([[-90,4],[-60,10],[-30,-6],[0,-9],[30,-6],[60,10],[90,4]],4),44,4);
    translate([-60,46,14]) rbox([90,26,44],6,14);
    rotate([0,0,0]) translate([150,56,640]) rotate([90,0,0]) pt_anse(18,34,40);
    translate([150,56,602]) rbox([32,32,30],5,12);
}
module pt_toit_bras() at_tube(at_spl([[-60,58,14],[-30,58,120],[60,56,380],[150,56,592]],8), 12, -1, 20);
module pt_toit_sangles() for (x=[-500,500]) translate([x,0,0]) rotate([90,0,90]) pt_ruban(at_spl([[-37,4],[-33,40],[-20,62],[0,68],[20,62],[33,40],[37,4]],4),25,-2.4);

module pt_hayon_tubes() {                 // cadre en appui sur le hayon, bras vers l'arrière
    at_tube(at_spl([[40,-260,0],[20,-262,120],[10,-258,480],[8,-200,560],[8,0,572],[8,200,560],[10,258,480],[20,262,120],[40,260,0]],8),13,-1,20);
    at_tube(at_spl([[44,-262,130],[10,-262,60],[-20,-240,10],[-30,-150,0],[-30,0,0],[-30,150,0],[-20,240,10],[10,262,60],[44,262,130]],8),13,-1,20);
    for (s=[-1,1]) at_tube(at_spl([[8,s*150,568],[-120,s*150,600],[-300,s*150,612],[-440,s*150,622]],6),12,-1,18);
    for (s=[-1,1]) rod([12,s*258,470],[12,s*150,568],10,16);
}
module pt_hayon_noir() {
    for (s=[-1,1], z=[0,1]) translate(z==0?[-30,s*110,0]:[8,s*90,570]) rotate([90,0,0]) pt_anse(13.1,25,90);
    for (s=[-1,1], x=[-190,-290,-390]) translate([x,s*150,628]) rbox([42,52,36],7,14);
    for (s=[-1,1]) translate([-452,s*150,622.8]) rotate([0,-90,0]) at_tour([[0,-10],[16,-10],[17,0],[16,10],[0,12]],32);
}
module pt_hayon_sangles() {
    for (s=[-1,1]) { pt_bande([22,s*180,570],[250,s*200,860]); pt_bande([-10,s*210,-4],[80,s*230,-250]); pt_bande([20,s*266,300],[190,s*560,330]); }
}
module pt_bande(a,b) { u=at_u(b-a); w=at_u(cross(u,[1,0,0.2])); v=cross(u,w); L=norm(b-a);
    multmatrix([[w[0],v[0],u[0],a[0]],[w[1],v[1],u[1],a[1]],[w[2],v[2],u[2],a[2]],[0,0,0,1]]) translate([0,0,L/2]) cube([25,2.4,L],center=true); }
module pt_hayon_crochets() for (s=[-1,1]) { pt_crochet([22,s*180,570],[250,s*200,860]); pt_crochet([-10,s*210,-4],[80,s*230,-250]); pt_crochet([20,s*266,300],[190,s*560,330]); }
module pt_crochet(a,b) { u=at_u(b-a); w=at_u(cross(u,[1,0,0.2])); v=cross(u,w);
    multmatrix([[w[0],v[0],u[0],b[0]],[w[1],v[1],u[1],b[1]],[w[2],v[2],u[2],b[2]],[0,0,0,1]]) rotate([90,0,90]) pt_ruban(at_spl([[0,-14],[0,16],[6,30],[18,32],[24,20],[22,10]],5),34,3);
    translate(a+(b-a)*0.45) multmatrix([[w[0],v[0],u[0],0],[w[1],v[1],u[1],0],[w[2],v[2],u[2],0],[0,0,0,1]]) rbox([36,12,46],3,10); }
