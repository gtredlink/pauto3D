// Thème ADDITIF DE FILTRE À PARTICULES — berline compacte diesel, réservoir d'additif rigide derrière le réservoir de gazole.
// Repère : X vers l'avant, Y vers la gauche, Z vers le haut, en mm ; origine au centre du réservoir de gazole (voir circuit_carburant.scad).
// Réservoir d'additif vissé par dessous sur la traverse, pompe doseuse sur sa face arrière, injecteur sur le réservoir de gazole.
// Goulotte de carburant raccourcie. La version à poche souple et le kit de remplissage n'apparaissent qu'à l'éclaté.
include <circuit_carburant.scad>

AF_C   = [-410, 200];            // centre du réservoir d'additif
AF_FIL = [-430, -540, 330];      // tête de remplissage du gazole
AF_INJ = [-120, 110];            // injecteur, entre deux nervures du réservoir de gazole
AF_P   = [-524, 130, -8];        // pompe : centre de la bride
AF_S   = [-390, 235];            // sonde de niveau
AF_EAR = [[-547, 255], [-547, 75], [-281, 200]];
AF_LON = 460;                    // axe du longeron (y)

module af_tour(P, fn=56) rotate_extrude($fn=fn) polygon(P);
module af_y() rotate([-90,0,0]) children();                 // z local = +Y
module af_x() rotate([0,-90,0]) children();                 // z local = -X
module af_anneau(R, r, h, fn=56) difference() { cylinder(r=R, h=h, $fn=fn); translate([0,0,-1]) cylinder(r=r, h=h+2, $fn=fn); }
module af_vis(l, r=3, s=10, h=5) {                          // tête six pans à embase sous z = 0, tige vers le haut
    translate([0,0,-1.6]) cylinder(r=s*0.82, h=1.6, $fn=36);
    translate([0,0,-1.6-h]) intersection() { hex(s, h+0.01); af_tour([[0,0],[s*0.48,0],[s*0.62,1.4],[s*0.62,h+0.01],[0,h+0.01]], 36); }
    translate([0,0,-0.01]) af_tour([[0,0],[r,0],[r,l-1],[r-0.8,l],[0,l]], 24);
}
// raccord rapide : femelle, axe z, ouverture en z = 0, sortie de tube en z = 38
module af_raccord(r=4.2) {
    difference() {
        union() { af_tour([[r,0],[8.6,0],[9.4,0.8],[9.4,5],[8.2,6],[8.2,20],[7.2,22],[7.2,26],[r+1.6,28],[r+1.6,31],[r+0.6,31.6],[r+1.6,34],[r+0.6,34.6],[r+1.4,38],[r-1,38],[r-1,24],[r,24]], 40);
                  for (s=[0,180]) rotate(s) translate([8.4,0,10]) rbox([5,9,13], 1.4, 10); }
        translate([0,0,-1]) cylinder(r=r+0.05, h=24, $fn=32);
    }
}

// ======================================================= CONTEXTE : réservoir de gazole, traverse, longeron, goulotte, faisceau
module af_ctx_reservoir() {
    difference() { crb_reservoir(); translate([AF_INJ[0], AF_INJ[1], 90]) cylinder(r=11.2, h=40, $fn=40); }
    crb_reservoir_details();
}
module af_ctx_dessus() { crb_module_platine(); crb_bague(); crb_soupape_ventilation(); }
module af_ctx_sangles() crb_sangles();
module af_ctx_traverse() difference() {
    union() {
        translate([0,0,62]) linear_extrude(height=40) difference() {
            union() { translate([-570,-420]) square([45, 850]); translate([-300,22]) square([38, 396]); translate([-570,395]) square([308,23]); translate([-570,22]) square([308,16]); }
            offset(r=22, $fn=32) offset(delta=-22) translate([-525,38]) square([225,357]);
        }
        translate([-200, AF_LON, 125]) rotate([0,90,0]) linear_extrude(height=800, center=true) offset(r=9, $fn=24) offset(delta=-9) square([70,60], center=true);
        translate([-200, AF_LON, 91]) cube([800, 78, 3], center=true);
    }
    translate([-200, AF_LON, 125]) cube([802, 54, 64], center=true);
    for (e=AF_EAR) translate([e[0], e[1], 50]) cylinder(r=3.6, h=60, $fn=20);
    for (x=[-137, 37]) translate([x, AF_LON, 150]) cylinder(r=2.7, h=20, $fn=20);
}
AF_NECK = crb_bez([-252,-300,CRB_ZN], [-400,-300,CRB_ZN], AF_FIL+[0,0,-210], AF_FIL+[0,0,-40], 20);
module af_ctx_goulotte() {
    crb_sweep(AF_NECK, [for (i=[0:len(AF_NECK)-1]) i < 3 ? 33 : 26], 2, 40);
    translate(AF_FIL+[0,0,-48]) difference() { union() { cylinder(r=34, h=48, $fn=64); translate([0,0,40]) cylinder(r=46, h=6, $fn=64); } translate([0,0,12]) cylinder(r=29, h=40, $fn=64); }
}
module af_ctx_manchon() crb_manchon();
AF_CAB1 = crb_join([crb_line([-160,460,186],[-190,460,180],2), crb_bez([-190,460,180],[-260,460,166],[-480,460,164],[-590,460,164],12), crb_bez([-590,460,164],[-632,460,164],[-622,420,70],[-616,340,24],16), crb_bez([-616,340,24],[-606,220,-20],[-650,150,-12],[-598,150,-12],16)]);
AF_CAB2 = crb_join([crb_bez([-160,458,186],[-250,440,176],[-330,430,176],[-370,400,168],12), crb_bez([-370,400,168],[-388,386,165],[-390,330,96],[-390,286,96],14)]);
module af_ctx_faisceau() {
    crb_poly([crb_mesh(AF_CAB1, 3.4, 0, 14)]);
    crb_poly([crb_mesh(AF_CAB2, 2.8, 0, 14)]);
}
module af_fiche(l=20, w=20, h=13) {         // fiche de faisceau : axe z, du côté de la pièce en z = 0
    translate([0,0,l/2]) rbox([w,h,l], 1.6, 10); translate([0,h/2+0.8,l*0.42]) rbox([w*0.4,2.6,l*0.6], 0.9, 8);
    translate([0,0,l-0.5]) af_tour([[0,0],[5.4,0],[5.4,1.6],[4.6,2.4],[5,4],[4.2,5],[4.4,6.6],[0,6.6]], 28);
}
module af_ctx_fiches() {
    translate([-573.4,150,-12]) af_x() rotate(-90) af_fiche(22);
    translate([AF_S[0],261,96]) af_y() rotate(180) af_fiche(22, 18, 12);
    translate([-137.4,460,188]) af_x() rotate(-90) af_fiche(22, 44, 15);
}

// ======================================================= PROTECTION
module af_empreinte(d=0) translate(AF_C) offset(r=d) offset(r=34, $fn=48) offset(delta=-34) polygon([[-110,-140],[80,-140],[110,-100],[110,140],[-110,140]]);
AF_PV = [[-478,96],[-478,300],[-338,108],[-338,300]];
module af_protection() difference() {
    union() {
        hull() { translate([0,0,-73]) linear_extrude(height=1) af_empreinte(-2); translate([0,0,-66]) linear_extrude(height=2) af_empreinte(8); }
        translate([0,0,-64.1]) linear_extrude(height=20) af_empreinte(8);
    }
    hull() { translate([0,0,-70.4]) linear_extrude(height=1) af_empreinte(-4); translate([0,0,-64]) linear_extrude(height=0.2) af_empreinte(5.5); }
    translate([0,0,-64.2]) linear_extrude(height=30) af_empreinte(5.5);
    for (k=[0:5]) translate([-452+k*18, 200, -80]) linear_extrude(height=14) offset(r=3, $fn=16) square([2, 110], center=true);      // ouïes
    for (p=AF_PV) translate([p[0],p[1],-80]) cylinder(r=3.6, h=20, $fn=24);
    translate([-540,70,-52]) cube([30,122,40]);                                    // dégagement de la pompe
}
module af_protection_vis() for (p=AF_PV) translate([p[0],p[1],-73.4]) {
    af_tour([[0,-5],[5,-5],[7,-3.4],[9.6,-2],[10,-1.4],[10,0],[3,0],[3,17],[2,19],[0,19]], 36);
}

// ======================================================= RÉSERVOIR D'ADDITIF RIGIDE
module af_vol(d=0) hull() {
    translate([0,0,-58+d]) linear_extrude(height=1) af_empreinte(-13-d);
    translate([0,0,-44]) linear_extrude(height=86) af_empreinte(-d);
    translate([0,0,57-d]) linear_extrude(height=1) af_empreinte(-15-d);
}
module af_reservoir() difference() {
    union() {
        difference() { af_vol(); for (y=[90,140,290]) translate([-420,y,60]) rotate([0,90,0]) rotate(90) linear_extrude(height=150, center=true) circle(r=5, $fn=20);
                       for (x=[-460,-410,-360]) translate([x,342,-4]) cylinder(r=5, h=66, center=true, $fn=20); }
        translate([0,0,-1.5]) linear_extrude(height=3) af_empreinte(4);           // ligne de soudure
        translate(AF_P) translate([0,0,0]) rotate([90,0,-90]) translate([0,0,-12]) linear_extrude(height=12) rrect(104,68,12);
        translate([AF_S[0],AF_S[1],50]) cylinder(r=25, h=15, $fn=64);
        for (p=AF_PV) translate([p[0],p[1],-70.2]) cylinder(r=9, h=20, $fn=32);
        for (e=AF_EAR) let(q=[e[0]+(e[0]<-400?50:-50), e[1]]) translate([0,0,34]) linear_extrude(height=8) hull() { translate(e) circle(17, $fn=40); translate(q) circle(24, $fn=40); }
        translate([-460,336,18]) af_y() cylinder(r=7, h=24, $fn=36);              // embout de remplissage
        translate([-400,318,50]) cylinder(r=5, h=22, $fn=36);                     // embout de trop-plein
        translate([-335,120,50]) cylinder(r=9, h=16, $fn=36);                     // mise à l'air
    }
    difference() { af_vol(3.2); for (p=AF_PV) translate([p[0],p[1],-70]) cylinder(r=9, h=20, $fn=32); }
    for (p=AF_PV) translate([p[0],p[1],-74]) cylinder(r=3.05, h=21, $fn=24);
    translate(AF_P) rotate([90,0,-90]) { translate([0,0,-40]) linear_extrude(height=60) rrect(86,50,8); for (p=[[-46,0],[46,0],[-26,28.5],[26,28.5],[-26,-28.5],[26,-28.5]]) translate([p[0],p[1],-10.5]) cylinder(r=2.1, h=20, $fn=24); }
    translate([AF_S[0],AF_S[1],40]) cylinder(r=19.2, h=40, $fn=64);
    for (e=AF_EAR) translate([e[0],e[1],20]) cylinder(r=8.1, h=30, $fn=32);
    translate([-460,300,18]) af_y() cylinder(r=4.6, h=70, $fn=28);
    translate([-400,318,40]) cylinder(r=3.2, h=40, $fn=28);
    translate([-335,120,40]) cylinder(r=4, h=40, $fn=28);
}
module af_liquide() difference() {
    intersection() { af_vol(3.6); translate([-600,0,-100]) cube([400,400,88]); }
    for (p=AF_PV) translate([p[0],p[1],-74]) cylinder(r=9.6, h=26, $fn=32);
    translate([-530,82,-40]) cube([152,96,60]);
    translate([AF_S[0],AF_S[1],-60]) cylinder(r=18, h=80, $fn=40);
}
module af_event() translate([-335,120,60]) {      // mise à l'air à filtre
    af_tour([[9.2,-3],[11,-3],[11,7.5],[15,9],[16,10],[16,18],[15,19.4],[5,21],[0,21],[0,6.3],[9.2,6.3]], 48);
    for (k=[0:15]) rotate(k*22.5) translate([15.9,0,14]) cube([1.2,1.8,7], center=true);
}
module af_silentblocs() for (e=AF_EAR) translate([e[0],e[1],0]) af_tour([[4.2,30],[14,30],[14.8,31],[14.8,33.2],[14,33.9],[8,33.9],[8,42.1],[14,42.1],[14.8,43],[14.8,45],[13,47.5],[14.6,50],[13,53],[13.6,56],[12,61.9],[4.2,61.9]], 44);
module af_fixations() for (e=AF_EAR) translate([e[0],e[1],29.9]) { af_vis(55, 3.4, 13, 6.5); translate([0,0,-0.02]) cylinder(r=14.5, h=0.02, $fn=24); }

// ======================================================= POMPE DOSEUSE (repère : +z vers l'arrière du véhicule, x vers la droite)
module af_pm() translate(AF_P) rotate([90,0,-90]) children();
AF_PVIS = [[-46,0],[46,0],[-26,28.5],[26,28.5],[-26,-28.5],[26,-28.5]];
module af_pompe_joint() af_pm() difference() { linear_extrude(height=2) rrect(98,62,11); translate([0,0,-1]) linear_extrude(height=4) rrect(87,51,8);
    for (p=AF_PVIS) translate([p[0]*1.0,p[1],-1]) cylinder(r=2.2, h=5, $fn=20); }
module af_pompe_platine() af_pm() difference() {
    union() {
        translate([0,0,2]) linear_extrude(height=4) rrect(104,68,12);
        translate([0,0,5.9]) linear_extrude(height=2) difference() { rrect(80,44,7); rrect(74,38,5); }
        for (y=[-10,0,10]) translate([0,y,6.8]) cube([74,1.8,2], center=true);
        translate([0,0,-6]) linear_extrude(height=8.1) rrect(84,48,7);
        translate([-20,-4,5]) linear_extrude(height=24) difference() { rrect(27,20,3); rrect(23,16,2); }      // embase du connecteur
        translate([24,4,5]) af_tour([[0,0],[9,0],[9,3],[6.4,5],[4,5],[4,16],[4.9,17.4],[4.9,19],[4,20.6],[4,27],[3.2,28],[2,28],[2,2],[0,2]], 36);   // embout de sortie
    }
    for (p=AF_PVIS) translate([p[0],p[1],-1]) cylinder(r=2.2, h=12, $fn=20);
}
module af_pompe_broches() af_pm() for (i=[-1.5:1.5]) translate([-20+i*4.4,-4,14]) cube([0.9,2.2,16], center=true);
module af_pompe_corps() af_pm() {
    translate([0,0,-24]) rbox([66,36,37], 4, 14);
    for (x=[-22,0,22]) translate([x,0,-24]) rbox([3,38.4,30], 1, 8);
    translate([26,-3,-47]) rbox([16,14,20], 3, 10);
}
module af_pompe_electro() af_pm() translate([-8,0,-42]) rotate([180,0,0]) {        // corps cylindrique de la pompe à piston
    af_tour([[0,0],[14,0],[14,2],[16.4,3],[16.4,44],[14.6,46],[10,47],[10,54],[7,56],[0,56]], 60);
    for (z=[10,36]) translate([0,0,z]) af_anneau(17, 16.3, 2.4, 60);
}
module af_pompe_crepine() af_pm() {
    crb_poly([crb_mesh(crb_bez([26,-3,-54],[26,-3,-76],[24,-18,-70],[24,-18,-92],10), 3.4, 0, 14)]);
    translate([22,-18,-108]) rotate([180,0,0]) translate([0,0,-18]) { rbox_v([34,20,3], 6); translate([0,0,14]) rbox([34,18,26], 5, 12); for (z=[6:4:22]) translate([0,0,z]) rbox_v([35.2,19.2,1.2], 5); }
}
module af_pompe_vis() af_pm() for (p=AF_PVIS) translate([p[0],p[1],0]) af_tour([[0,-9.5],[1.4,-9],[2,-8],[2,6],[5,6],[5.2,6.8],[4.4,9],[3.4,9.6],[1.6,9.6],[1.6,8],[0,8]], 28);

// ======================================================= SONDE DE NIVEAU
module af_sonde_pos() translate([AF_S[0],AF_S[1],65]) children();
module af_sonde_joint() af_sonde_pos() rotate_extrude($fn=64) translate([21.8,1.55]) circle(1.5, $fn=14);
module af_sonde_tete() af_sonde_pos() {
    af_tour([[0,-14],[17,-14],[18.9,-13],[18.9,0],[19.4,3.1],[26,3.1],[26,9],[24.6,10.2],[19,10.6],[17,20],[14,22],[0,22]], 64);
    for (k=[0:11]) rotate(k*30) translate([24.8,0,6]) rbox([4,5.6,6], 1, 8);
    translate([0,0,22]) rbox_v([28,24,28], 4); 
    translate([0,18,31]) af_y() translate([0,0,-9]) linear_extrude(height=15) difference() { rrect(23,16,3); rrect(19.4,12.8,2); }
}
module af_sonde_tube() af_sonde_pos() {
    difference() { translate([0,0,-104]) cylinder(r=7, h=91, $fn=40); for (z=[-96:16:-24], a=[0,90]) translate([0,0,z]) rotate(a) cube([4,20,9], center=true); }
    af_tour([[0,-108],[13,-108],[15,-106],[15,-94],[13,-92],[0,-92]], 48);
}

// ======================================================= REMPLISSAGE ET TROP-PLEIN
AF_HR = crb_join([crb_line([-460,350,18],[-460,374,18],2), crb_bez([-460,374,18],[-460,398,18],[-470,402,4],[-470,432,4],12)]);
AF_HT = crb_join([crb_line([-400,318,64],[-400,318,76],2), crb_bez([-400,318,76],[-400,322,98],[-400,352,98],[-400,366,66],14), crb_bez([-400,366,66],[-400,378,38],[-400,392,30],[-400,432,30],12)]);
module af_tuyaux_remplissage() crb_poly([crb_mesh(AF_HR, 10, 2.9, 24), crb_mesh(AF_HT, 7.6, 2.5, 22)]);
module af_colliers() {
    translate([-460,353,18]) af_y() { af_anneau(11.2, 10.05, 6, 40); translate([0,-12.5,3]) cube([6,4,6], center=true); }
    translate([-400,318,66]) { af_anneau(8.8, 7.65, 5, 40); translate([10,0,2.5]) cube([4,6,5], center=true); }
}
module af_embout(r) difference() { af_tour([[0,-12],[r-3,-12],[r-3,0],[r,0.2],[r+2,1],[r+2,4],[r-1,5],[r-1,12],[r+0.6,13.4],[r+0.6,15],[r-1,16.4],[r-1,26],[0,26]], 40); translate([0,0,-13]) cylinder(r=r-5, h=36, $fn=28); }
module af_embouts_atelier() { translate([-470,432.2,4]) af_y() af_embout(10); translate([-400,432.2,30]) af_y() af_embout(8); }
module af_capuchon(r) { difference() { af_tour([[0,5.4],[r+3,5.4],[r+4,6.4],[r+4,26],[r+3,28.5],[r,30],[0,30]], 44); translate([0,0,5]) cylinder(r=r+0.7, h=21.2, $fn=40); }
    for (s=[0,180]) rotate(s) translate([r+4.2,0,14]) rbox([4,9,14], 1.4, 10); for (k=[0:17]) rotate(k*20) translate([r+3.8,0,22]) cube([1.2,1.4,8], center=true); }
module af_capuchon_remplissage() translate([-470,432.2,4]) af_y() af_capuchon(10);
module af_capuchon_tropplein() translate([-400,432.2,30]) af_y() af_capuchon(8);
module af_agrafes() {
    translate([-470,421,4]) af_y() af_anneau(12.4, 10.05, 6, 40); translate([-400,421,30]) af_y() af_anneau(9.8, 7.65, 6, 40);
    translate([-484.8,421,4]) cube([3,6,85.4]); translate([-484.8,421,1]) cube([4,6,6]); translate([-412.8,421,30]) cube([3,6,59.4]); translate([-412.8,421,27]) cube([4,6,6]);
    translate([-484.8,421,86.2]) cube([75,24,3.2]);
}

// ======================================================= CONDUITE D'ADDITIF
AF_L0 = [-557.4,106,-4];         // début du raccord côté pompe
AF_LP = crb_join([crb_line([-590,106,-4],[-604,106,-4],2), crb_bez([-604,106,-4],[-650,106,-4],[-650,4,0],[-606,4,22],16), crb_bez([-606,4,22],[-588,4,32],[-570,4,38],[-545,4,38],8),
    crb_line([-545,4,38],[-300,4,38],6), crb_bez([-300,4,38],[-250,4,38],[-262,4,142],[-232,20,146],14), crb_bez([-232,20,146],[-210,32,149],[-226,110,146],[-200,110,146],12), crb_line([-200,110,146],[-188,110,146],2)]);
module af_conduite() crb_poly([crb_mesh(AF_LP, 4, 0, 18)]);
module af_conduite_raccords() {
    translate([-556.6,106,-4]) af_x() af_raccord();
    translate([-192.4+38,110,146]) af_x() af_raccord();
}
module af_conduite_clips() for (x=[-547]) translate([x,4,38]) {
    rotate([0,90,0]) translate([0,0,-5]) difference() { af_anneau(6.4, 4.05, 10, 32); translate([4,-1.5,-1]) cube([8,3,12]); }
    translate([0,0,14.8]) rbox([10,7,18.4], 1.4, 8);
}

// ======================================================= INJECTEUR D'ADDITIF
module af_inj() translate([AF_INJ[0],AF_INJ[1],110]) children();
module af_injecteur() af_inj() difference() {
    union() {
        af_tour([[0,-26],[4,-26],[5.4,-24],[5.4,-17],[10.6,-16],[10.8,-15],[9.6,-12],[9.6,-3],[10.6,-2.2],[10.6,1.7],[26,1.7],[27,2.6],[27,11],[26,12],[12,12.4],[10,14],[9.6,34],[10.4,35],[10.4,43],[9,45.4],[0,46]], 60);
        translate([0,0,36]) af_x() af_tour([[0,0],[7,0],[7,16],[8.6,17],[8.6,20],[4,21],[4,37],[4.9,38.4],[4.9,40],[4,41.6],[4,46],[3.2,47.4],[0,47.4]], 40);
        for (a=[45,135,225,315]) rotate(a) translate([13,0,15]) rbox([10,3,8], 1, 8);
    }
    translate([-60,0,36]) rotate([0,90,0]) cylinder(r=1.8, h=62, $fn=20); translate([0,0,-30]) cylinder(r=1.8, h=66, $fn=20);
}
module af_injecteur_joint() af_inj() rotate_extrude($fn=64) translate([17,0.85]) circle(0.8, $fn=12);

// ======================================================= BOUCHON DE CARBURANT, AIMANT ET CONTACT
module af_bouchon() translate(AF_FIL) {
    difference() {
        union() {
            translate([0,0,-14]) cylinder(r=28.6, h=14.1, $fn=64);
            af_tour([[0,0],[44,0],[46,1.4],[46,8],[44,10],[33,10.6],[31.5,24],[29,26],[0,26]], 96);
            for (k=[0:35]) rotate(k*10) translate([45.6,0,5]) cube([1.6,2.4,6.4], center=true);
        }
        for (s=[-1,1]) translate([0,s*20,21]) rbox([72,24,22], 6, 16);
        translate([-39.5,0,-1]) cylinder(r=4.1, h=9.1, $fn=28);
        translate([0,0,-0.5]) af_anneau(34.4, 28.6, 2.5, 64);
    }
}
module af_bouchon_joint() translate(AF_FIL+[0,0,0.03]) af_anneau(34, 29.2, 1.9, 64);
module af_aimant() translate(AF_FIL+[-39.5,0,0.1]) cylinder(r=4, h=7.8, $fn=36);
module af_contact() translate(AF_FIL+[-34.2,0,-9]) {
    translate([-5,0,-29]) rotate([90,0,-90]) translate([0,0,-4.6]) linear_extrude(height=6) difference() { hull() { for (s=[-1,1]) translate([0,s*25]) circle(4, $fn=24); square([28,34], center=true); } for (s=[-1,1]) translate([0,s*24.5]) circle(2.2, $fn=20); }
    translate([-16.4,0,-29]) af_x() difference() { rbox_v([20,24,20], 3); translate([0,0,8]) rbox_v([16,20,30], 2); }
}
module af_contact_broches() translate(AF_FIL+[-34.2,0,-38]) for (s=[-1,1]) translate([-14,s*4,0]) cube([10,0.9,2.4], center=true);
module af_contact_fiche() translate(AF_FIL+[-60.8,0,-38]) { af_x() translate([0,0,-3]) rbox_v([15,19,6], 1.6); af_x() rotate(-90) af_fiche(18, 20, 16); 
    crb_poly([crb_mesh(crb_bez([-23,0,0],[-60,0,0],[-56,6,-60],[-30,34,-100],16), 2.8, 0, 14)]); }

// ======================================================= CALCULATEUR D'ADDITIVATION
module af_calc_pos() translate([-50, AF_LON, 160]) children();
module af_calculateur() af_calc_pos() {
    difference() {
        union() {
            translate([0,0,17]) rbox([132,96,30], 5, 16);
            for (x=[-87,87]) hull() { translate([x,0,0.1]) cylinder(r=11, h=5, $fn=36); translate([x*0.72,0,2.6]) cube([6,40,5], center=true); }
            translate([-70,0,28]) rotate([0,-90,0]) translate([0,0,-8]) linear_extrude(height=25) difference() { rrect(22,52,3); rrect(18,48,2); }
        }
        translate([10,0,33]) linear_extrude(height=4) rrect(84,70,6);
        for (x=[-87,87]) translate([x,0,-1]) cylinder(r=3.4, h=9, $fn=24);
    }
    for (k=[-3:3]) translate([10,k*9.4,31.7]) rbox([78,3,2.2], 0.9, 8);
}
module af_calc_broches() af_calc_pos() for (i=[-4:4], s=[-1,1]) translate([-80,i*4.6,28+s*4]) cube([14,1,1.4], center=true);
module af_calc_vis() af_calc_pos() for (x=[-87,87]) translate([x,0,5.2]) rotate([180,0,0]) af_vis(16, 2.6, 8, 4.4);

// ======================================================= VARIANTE : POCHE SOUPLE DANS SON BAC, POMPE À PART
// repère local : x = longueur (vers la droite), z vers le haut
AF_VL = 300; AF_VW = 190;
function af_gonf(u, v) = pow(max(0, 1-pow(abs(u),3.2)), 0.55) * pow(max(0, 1-pow(abs(v),2.6)), 0.6);
function af_pli(u, v) = 1.7*sin(u*560+v*140)*abs(v)*(1-abs(u)) + 1.5*sin(v*760+u*200)*abs(u)*abs(u);
module af_poche_enveloppe() let(N=52, M=34, P=function(s) [for (i=[0:N], j=[0:M]) let(u=-1+2*i/N, v=-1+2*j/M, g=af_gonf(u,v)) [u*AF_VL/2, v*AF_VW/2*(1-0.10*g), s*(1+34*g+af_pli(u,v)*min(1,g*2))]], K=(N+1)*(M+1), q=function(i,j) i*(M+1)+j)
    polyhedron(points=concat(P(1),P(-1)), faces=concat(
        [for (i=[0:N-1], j=[0:M-1], t=[0,1]) t==0 ? [q(i,j),q(i,j+1),q(i+1,j+1)] : [q(i,j),q(i+1,j+1),q(i+1,j)]],
        [for (i=[0:N-1], j=[0:M-1], t=[0,1]) t==0 ? [K+q(i,j),K+q(i+1,j+1),K+q(i,j+1)] : [K+q(i,j),K+q(i+1,j),K+q(i+1,j+1)]],
        [for (i=[0:N-1], t=[0,1]) t==0 ? [q(i,0),q(i+1,0),K+q(i+1,0)] : [q(i,0),K+q(i+1,0),K+q(i,0)]],
        [for (i=[0:N-1], t=[0,1]) t==0 ? [q(i,M),K+q(i,M),K+q(i+1,M)] : [q(i,M),K+q(i+1,M),q(i+1,M)]],
        [for (j=[0:M-1], t=[0,1]) t==0 ? [q(0,j),K+q(0,j),K+q(0,j+1)] : [q(0,j),K+q(0,j+1),q(0,j+1)]],
        [for (j=[0:M-1], t=[0,1]) t==0 ? [q(N,j),q(N,j+1),K+q(N,j+1)] : [q(N,j),K+q(N,j+1),K+q(N,j)]]), convexity=8);
module af_v() rotate([0,0,-90]) children();                  // longueur en travers du véhicule
module af_poche() af_v() {
    af_poche_enveloppe();
    for (s=[-1,1]) translate([s*(AF_VL/2+3),0,0]) rbox([12,AF_VW-8,2.2], 1, 8);
}
module af_poche_etiquette() af_v() translate([-14,0,35.4]) linear_extrude(height=0.7) rrect(96,58,3);
module af_poche_texte() af_v() translate([-14,0,36]) linear_extrude(height=0.5) { translate([0,13]) text("ADDITIF FAP", size=10.5, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=16);
    translate([0,-3]) text("Poche à usage unique", size=6, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=16); translate([0,-15]) text("Ne pas mélanger", size=6, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=16); }
module af_poche_raccord() af_v() translate([AF_VL/2+8.8,0,0]) rotate([0,90,0]) { af_tour([[0,-6],[13,-6],[13,2],[9,4],[9,12],[11,13],[11,17],[9,18],[9,24],[0,24]], 44); }
module af_poche_verrou() af_v() translate([AF_VL/2+32.9,0,0]) rotate([0,90,0]) { af_tour([[0,0],[13,0],[14,1],[14,14],[12,16],[8,17],[8,25],[0,25]], 44); for (s=[0,180]) rotate(s) translate([14,0,8]) rbox([5,12,14], 1.6, 10); for (k=[0:15]) rotate(k*22.5+11) translate([13.8,0,8]) cube([1.4,1.6,10], center=true); }
module af_bac() af_v() translate([10,0,0]) difference() {                // bac rigide ouvert dessous
    union() { hull() { translate([0,0,30]) rbox_v([360,214,60], 28); translate([0,0,58]) rbox_v([330,186,12], 26); } translate([0,0,-2]) rbox_v([380,234,5], 30); for (x=[-1,1], y=[-1,1]) translate([x*176,y*112,0]) cylinder(r=16, h=9, center=true, $fn=36); }
    hull() { translate([0,0,28]) rbox_v([353,207,66], 25); translate([0,0,56]) rbox_v([324,180,10], 23); }
    translate([0,0,-10]) rbox_v([353,207,30], 25);
    for (x=[-1,1], y=[-1,1]) translate([x*176,y*112,-8]) cylinder(r=4.2, h=20, $fn=28);
    translate([170,0,-4]) rbox([60,50,40], 8, 16);
    for (x=[-120:60:120]) translate([x,0,64]) linear_extrude(height=4) rrect(9,140,4);
}
module af_pompe_ligne() af_v() rotate([0,90,0]) {             // pompe en ligne, axe x
    af_tour([[0,-22],[3.2,-22],[4.9,-20],[4.9,-18],[4,-17],[4,-4],[12,-3],[14,0],[20,2],[20,62],[14,64],[12,67],[4,68],[4,82],[4.9,83],[4.9,85],[3.2,87],[0,87]], 60);
    translate([-23,0,20]) rbox([16,22,24], 3, 12);
}
module af_pompe_ligne_support() af_v() rotate([0,90,0]) { translate([0,0,24]) af_anneau(25.6, 20.05, 18, 60); translate([27,0,33]) rbox([6,40,18], 1.4, 10); }

// ======================================================= BIDON D'ADDITIF ET KIT DE REMPLISSAGE (repère local, pied à z = 0, face vers -Y local)
module af_atelier() rotate([0,0,-62]) children();
module af_bidon() af_atelier() difference() {
    union() {
        hull() { translate([0,0,8]) rbox_v([168,104,1], 18); translate([0,0,2]) rbox_v([156,92,4], 16); translate([0,0,150]) rbox_v([168,104,1], 18); translate([-10,0,176]) rbox_v([128,70,2], 16); }
        translate([52,0,160]) af_tour([[0,0],[22,0],[22,24],[19,26],[19,40],[0,40]], 48);
        difference() { translate([-34,0,188]) rbox([110,26,34], 10, 16); translate([-34,0,186]) rbox([74,40,22], 9, 16); }
    }
    translate([52,0,192]) cylinder(r=15, h=10, $fn=40);
    for (z=[24,138]) translate([0,-54.5,z]) cube([140,3,2.4], center=true);
}
module af_bidon_bouchon() af_atelier() translate([52,0,200.2]) { af_tour([[0,0],[24,0],[25,1],[25,18],[23,20.5],[0,21]], 56); for (k=[0:29]) rotate(k*12) translate([24.8,0,10]) cube([1.6,2,15], center=true); }
module af_bidon_etiquette() af_atelier() translate([0,-52,82]) rotate([90,0,0]) linear_extrude(height=0.8) rrect(128,92,5);
module af_bidon_texte() af_atelier() translate([0,-52.7,82]) rotate([90,0,0]) linear_extrude(height=0.7) {
    translate([0,26]) text("ADDITIF FAP", size=13, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=16);
    translate([0,3]) text("Réservoir d'additif", size=9, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=16);
    translate([0,-13]) text("uniquement", size=9, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=16);
    translate([0,-32]) text("Ce n'est pas de l'urée", size=8, halign="center", valign="center", font="Liberation Sans:style=Bold", $fn=16);
}
module af_kit_flacon() af_atelier() difference() { union() { af_tour([[0,0],[38,0],[42,4],[42,120],[36,138],[17,148],[17,166],[0,166]], 64); for (z=[30:22:96]) translate([0,0,z]) af_anneau(42.6, 40, 2.4, 64); } translate([0,0,3]) cylinder(r=14, h=170, $fn=40); }
module af_kit_filet() af_atelier() { for (k=[0:9]) { crb_poly([crb_mesh([for (i=[0:24]) let(z=i*7, a=k*36+i*9, r=z<124?44.4:44.4-(z-124)*0.55) [r*cos(a), r*sin(a), z+0.9]], 0.9, 0, 6)]);
    crb_poly([crb_mesh([for (i=[0:24]) let(z=i*7, a=k*36-i*9, r=z<124?46.4:46.4-(z-124)*0.55) [r*cos(a), r*sin(a), z+0.9]], 0.9, 0, 6)]); }
    translate([0,0,167]) rotate_extrude($fn=48) translate([21.2,0]) circle(2.6, $fn=12); }
module af_kit_crochet() af_atelier() crb_poly([crb_mesh(crb_join([crb_bez([21,0,167],[18,0,230],[0,0,210],[0,0,240],10), crb_bez([0,0,240],[0,0,285],[46,0,285],[42,0,250],14)]), 2.2, 0, 12)]);
AF_KT = crb_join([for (k=[0:2]) [for (i=[(k==0?0:1):36]) let(a=i*10, r=62+k*1.5) [r*cos(a), r*sin(a), 9+k*17+i*17/36]]]);
module af_kit_tuyau() af_atelier() crb_poly([crb_mesh(concat(AF_KT, crb_bez(AF_KT[len(AF_KT)-1]+[0,8,1],[64,60,62],[40,96,60],[-10,100,60],10)), 7, 1.8, 18), crb_mesh([for (i=[0:36]) let(a=-20-i*9) [42*cos(a), 42*sin(a), 9+i*0.5]], 5, 1.4, 16)]);
module af_kit_robinet() af_atelier() translate([-10,100,60]) af_x() { translate([0,0,-10]) af_tour([[0,0],[5,0],[5,9.8],[10,10.4],[10,34],[7,36],[7,52],[0,52]], 40); translate([-15,0,12]) rotate([0,-90,0]) { cylinder(r=5, h=8, $fn=30); translate([0,0,10]) rbox([40,9,5], 2, 12); } }
module af_kit_coupleur() af_atelier() translate([-52.4,100,60]) af_x() af_raccord(7);

// ======================================================= PANNEAU (plan local x, y ; épaisseur vers le lecteur)
module af_pan() rotate([0,0,-117.7]) rotate([90,0,0]) children();
module af_t(p, s, t, h="center") translate(p) text(t, size=s, halign=h, valign="center", font="Liberation Sans:style=Bold", $fn=14);
AF_X0 = -66;  function af_deg(t) = AF_X0 + (t-300)*0.62;          // échelle : 300 °C en AF_X0
module af_pan_fond() af_pan() translate([0,0,-4]) linear_extrude(height=4) rrect(480,470,16);
module af_pan_cadre() af_pan() translate([0,0,-5]) linear_extrude(height=6) difference() { rrect(492,482,20); rrect(480,470,16); }
module af_pan_texte() af_pan() linear_extrude(height=0.8) {
    af_t([0,204],18,"À QUOI SERT L'ADDITIF ?");
    af_t([0,176],11.5,"Dosé dans le gazole à chaque plein, il se lie à la suie :");
    af_t([0,158],11.5,"elle brûle à une température plus basse dans le filtre.");
    af_t([-220,112],12,"Sans additif","left"); af_t([-220,62],12,"Avec additif","left");
    for (t=[300:100:600]) af_t([af_deg(t),18],9.5,str(t," °C"));
    af_t([0,-28],18,"DEUX LIQUIDES À NE PAS CONFONDRE");
    af_t([-118,-166],11,"Réservoir d'additif,"); af_t([-118,-183],11,"rempli à l'atelier");
    af_t([118,-166],11,"Réservoir d'urée,"); af_t([118,-183],11,"bouchon bleu");
    af_t([0,-214],11.5,"Urée dans le gazole : ne pas démarrer.");
}
module af_pan_barre_sans() af_pan() translate([AF_X0,100,0]) linear_extrude(height=5) offset(r=4, $fn=20) offset(delta=-4) square([(550-300)*0.62,26]);
module af_pan_barre_avec() af_pan() translate([AF_X0,50,0]) linear_extrude(height=5) offset(r=4, $fn=20) offset(delta=-4) square([(450-300)*0.62,26]);
module af_pan_echelle() af_pan() linear_extrude(height=1.2) { translate([AF_X0-1,32]) square([200,2]); for (t=[300:100:600]) translate([af_deg(t)-1,28]) square([2,10]); }
module af_pan_bidon2d() { offset(r=7, $fn=24) offset(delta=-7) translate([-46,0]) square([92,76]); translate([14,70]) square([20,14]); translate([-34,70]) difference() { offset(r=4, $fn=16) offset(delta=-4) square([40,22]); translate([7,4]) square([26,10]); } }
module af_pan_bidon_fap() af_pan() translate([-118,-146,0]) linear_extrude(height=6) af_pan_bidon2d();
module af_pan_bidon_uree() af_pan() translate([118,-146,0]) linear_extrude(height=6) af_pan_bidon2d();
module af_pan_noms() af_pan() translate([0,0,6]) linear_extrude(height=0.8) { af_t([-118,-112],15,"ADDITIF"); af_t([-118,-130],12,"FAP"); }
module af_pan_noms2() af_pan() translate([0,0,6]) linear_extrude(height=0.8) { af_t([118,-112],15,"URÉE"); af_t([118,-130],12,"AUS 32"); }
