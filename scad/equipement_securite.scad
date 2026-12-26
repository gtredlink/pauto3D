// Thème ÉQUIPEMENTS DE SÉCURITÉ À BORD — triangle, gilet, lampe, extincteur, trousse, brise-vitre, coffret d'ampoules ; matériel générique, sans marque.
// Repère : X vers le lecteur, Y vers la droite, Z vers le haut. Unités : mm. Origine : plancher du coffre, devant le dossier.
// Monté : à gauche le bac d'une portière (gilet et brise-vitre à portée de main), à droite le coffre avec son bac de rangement et l'extincteur sur son support.
// À l'éclaté seulement (variantes) : triangle déplié, gilet déplié (échelle 1/2), panneau de la conduite à tenir.
include <common.scad>
include <equipement_securite_formes.scad>
ES_F = "DejaVu Sans:style=Bold";

// ---------- utilitaires
module es_face(x=0) multmatrix([[0,0,1,x],[1,0,0,0],[0,1,0,0],[0,0,0,1]]) children();      // dessin (droite, haut) tourné vers le lecteur
module es_sol(z=0) multmatrix([[0,-1,0,0],[1,0,0,0],[0,0,1,z],[0,0,0,1]]) children();      // dessin (droite, fond) posé à plat
module es_txt(t, s, h="center") text(t, size=s, halign=h, valign="center", font=ES_F, $fn=8);
module es_tour(P, fn=48) rotate_extrude($fn=fn) polygon(P);
module es_coque(sx, sy, h, e, r) difference() {   // demi-boîte ouverte vers le haut, base à z = 0, arêtes adoucies
    union() { translate([0,0,2]) linear_extrude(height=h-2) rrect(sx, sy, r, $fn=32); hull() { linear_extrude(height=0.1) rrect(sx-4, sy-4, r-1, $fn=32); translate([0,0,2]) linear_extrude(height=0.1) rrect(sx, sy, r, $fn=32); } }
    translate([0,0,e]) linear_extrude(height=h) rrect(sx-2*e, sy-2*e, max(1, r-e), $fn=32);
}

// ======================================================= CONTEXTE : plancher, dossier, portière
module es_plancher() {
    hull() { translate([-42,-5,-6]) rbox_v([386,1050,12], 14); translate([-42,-5,-12.4]) rbox_v([378,1042,1], 12); }
}
module es_reperes() es_sol(-0.1) linear_extrude(height=1) { translate([-335,-134]) es_txt("HABITACLE", 15); translate([155,-134]) es_txt("COFFRE", 15); }
module es_dossier() translate([-229,0,0]) {
    difference() {
        es_face(-6) linear_extrude(height=7) translate([210,178]) offset(r=18, $fn=32) square([584,320], center=true);
        for (y=[60,330]) translate([1.2,y,190]) cube([2,2.4,400], center=true);
    }
}
module es_portiere() {
    difference() {
        es_face(-112) linear_extrude(height=10) translate([-335,170]) offset(r=14, $fn=32) polygon([[-171,-155.9],[171,-155.9],[171,150],[120,170],[-171,146]]);
        es_face(-104) linear_extrude(height=4) translate([-300,292]) rrect(110, 26, 12, $fn=32);
    }
    hull() { translate([-88,-335,238]) rbox([32,330,18], 8); translate([-98,-335,216]) rbox([12,320,10], 4); }       // accoudoir
    es_face(-108) linear_extrude(height=9) translate([-296,292]) rrect(74, 9, 4, $fn=24);                          // commande d'ouverture
    difference() {                                                                                                // vide-poches
        hull() { translate([-64,-335,148]) rbox_v([76,340,6], 10); translate([-70,-335,18]) rbox_v([64,330,6], 10); }
        hull() { translate([-64,-335,153]) rbox_v([69,333,6], 8); translate([-70,-335,25]) rbox_v([57,323,6], 8); }
    }
}

// ======================================================= BAC DE RANGEMENT : gradin arrière, trois cases devant
module es_bac_profil() polygon([[-170,0.1],[112,0.1],[112,60],[104,66],[60,78],[-84,110],[-94,120],[-150,196],[-170,200]]);
module es_bac() difference() {
    translate([0,400,0]) rotate([90,0,0]) linear_extrude(height=490) offset(r=2, $fn=16) offset(delta=-2) es_bac_profil();
    difference() {
        translate([9.5,155,106]) rbox_v([197,482,200], 6);
        for (y=[147.5,309.5]) translate([9,y,20]) cube([210,3,70], center=true);
    }
    translate([-130,155,192.1]) rbox_v([72,482,200], 6);
    for (y=[-90,400]) translate([-118,y,120]) rotate([90,0,0]) linear_extrude(height=20, center=true) rrect(56, 20, 9, $fn=24);
}
module es_bac_jonc() for (y=[-88,398]) pipe([[-150,y,197.6],[-94,y,121.6],[-84,y,111.6],[60,y,79.6],[104,y,67.6]], 3, 12);

// ======================================================= TRIANGLE DE PRÉSIGNALISATION
ES_TY = 155; ES_TZ = 130.2;
module es_etui() difference() {
    translate([-130,ES_TY,ES_TZ]) rotate([0,90,0]) hull() { rbox_v([76,472,42], 10); rbox_v([72,468,46], 9); }
    translate([-104,ES_TY,ES_TZ]) rotate([0,90,0]) rbox_v([69,465,90], 7);
}
module es_etui_fond() translate([-150.5,ES_TY,ES_TZ]) rotate([0,90,0]) rbox_v([68.6,464.6,3], 7);
module es_etui_couvercle() {
    translate([-105.4,ES_TY,ES_TZ]) rotate([0,90,0]) hull() { rbox_v([76,472,2.4], 10); translate([0,0,1]) rbox_v([72,468,2.4], 9); }
}
module es_etui_marque() es_face(-103.2) linear_extrude(height=1) { translate([-40,131]) difference() { circle(25, $fn=3); circle(15, $fn=3); } translate([184,131]) es_txt("TRIANGLE  E 27R", 20); }
module es_plie_cadres() for (k=[0:2]) es_face(-148.9+k*11) translate([155+(k-1)*3,126]) linear_extrude(height=9.5) difference() { rrect(440, 54, 14, $fn=32); if (k == 2) for (s=[-1,1]) translate([s*208,-15]) circle(3, $fn=20); }
module es_plie_rouge() for (k=[0:2]) es_face(-139.45+k*11) translate([155+(k-1)*3,137]) linear_extrude(height=1.4) rrect(400, 25, 4, $fn=20);
module es_plie_orange() for (k=[0:2]) es_face(-139.45+k*11) translate([155+(k-1)*3,111.5]) linear_extrude(height=1.4) rrect(360, 18, 3, $fn=20);
module es_plie_pieds() {
    for (s=[-1,1]) translate([-131,155+s*78,97.35]) rbox([7,146,3], 1.2, 10);
    for (s=[-1,1]) translate([-126.8,155+s*211,111]) rotate([0,90,0]) cylinder(r=2.95, h=11.4, $fn=20);
}
// déplié : côté 480, repères du règlement : bord ≤ 5, bande rétroréfléchissante 40, zone fluorescente
module es_t2(rin, r) rotate(90) offset(r=r, $fn=32) circle(r=2*(rin-r), $fn=3);      // triangle de rayon inscrit rin, coins arrondis r
ES_DY = 850; ES_DZ = 200;
module es_dep(x=0) es_face(-60+x) translate([ES_DY,ES_DZ]) children();
module es_deplie_cadre() {
    es_dep(-4) linear_extrude(height=8) difference() { es_t2(138.6, 15); es_t2(38, 3); }
    for (a=[90,210,330]) es_dep(4) rotate(a) translate([252,0]) cylinder(r=5, h=2.4, $fn=28);
}
module es_deplie_rouge() es_dep(4.05) difference() {
    linear_extrude(height=1.6) difference() { es_t2(134, 12); es_t2(94, 6); }
    for (a=[90,210,330]) rotate(a) translate([252,0]) cylinder(r=6, h=6, center=true, $fn=28);
    for (a=[90,210,330]) rotate(a) translate([236,0]) cube([1.2,120,6], center=true);
}
module es_deplie_orange() es_dep(4.05) linear_extrude(height=1.2) difference() { es_t2(88.6, 5); es_t2(41.6, 3); }
module es_deplie_pieds() translate([-60,ES_DY,0]) for (s=[-1,1]) translate([0,s*118,0]) {
    translate([-5.6,0,64]) rbox([3,22,20], 1.2, 10);
    for (q=[-1,1]) hull() { translate([-8.6+q*1.6,0,64]) rotate([0,90,0]) cylinder(r=6, h=1.4, center=true, $fn=24); translate([q*120,s*30,7]) rotate([0,90,0]) cylinder(r=6, h=1.4, center=true, $fn=24); }
}
module es_deplie_patins() translate([-60,ES_DY,0]) for (s=[-1,1], q=[-1,1]) translate([q*120,s*148,5]) rbox([16,18,10], 3, 12);

// ======================================================= GILET
module es_gp(d=0) translate([-68,-268,-3.2]) rotate([90,0,0]) translate([0,0,d]) children();
module es_gilet_plis() es_gp() linear_extrude(height=212) for (k=[0:4]) translate([-20+k*9.4,0]) {      // cinq épaisseurs repliées
    translate([0,30+2*(k%2)]) offset(r=4, $fn=20) square([0.9,168-4*(k%2)]);
    if (k < 4) translate([4.7, k%2 == 0 ? 199 : 34]) difference() { circle(8.6, $fn=36); circle(1.2, $fn=16); translate([-10, k%2 == 0 ? -20 : 0]) square(20); }
}
module es_gilet_bande() for (z=[62,172]) translate([-45.4,-374,z-3.2]) rotate([0,90,0]) linear_extrude(height=1.3) square([25,212.6], center=true);
module es_gu() translate([-60,-775,-250]) rotate([0,90,0]) children();
module es_dd_dos() es_gu() es_g_dos();
module es_dd_devant() es_gu() es_g_devant();
module es_dd_bandes() es_gu() es_g_bandes();
module es_dd_galon() es_gu() es_g_galon();
module es_dd_attaches() es_gu() es_g_attaches();

// ======================================================= BRISE-VITRE ET COUPE-CEINTURE (debout dans le vide-poches)
module es_bvp() translate([-66,-206,-11.8]) children();
module es_bv_corps() es_bvp() difference() {
    union() {
        hull() { translate([0,0,176]) rbox([20,26,20], 6, 16); translate([0,0,100]) rbox([17,22,20], 6, 16); }
        hull() { translate([0,0,100]) rbox([17,22,20], 6, 16); translate([0,0,72]) rbox([18,30,20], 6, 16); }
        hull() { translate([0,-4,60]) rbox([14,40,30], 6, 16); translate([0,-8,46]) rbox([14,34,24], 6, 16); }
        translate([0,0,192]) rotate([90,0,0]) hull() { cylinder(r=13, h=44, center=true, $fn=40); cylinder(r=11, h=50, center=true, $fn=40); }
    }
    translate([0,-20,54]) rotate([0,90,0]) hull() { cylinder(r=4.5, h=40, center=true, $fn=24); translate([0,-24,0]) cylinder(r=8, h=40, center=true, $fn=24); }   // bouche du coupe-ceinture
}
module es_bv_grip() es_bvp() for (k=[0:6]) translate([0,0,104+k*10]) difference() { rbox([20.5+k*0.3,25.4+k*0.4,4], 1.8, 12); cube([16,20.6,9], center=true); }
module es_bv_pointes() es_bvp() for (s=[-1,1]) translate([0,s*25.05,192]) rotate([-s*90,0,0]) es_tour([[0,0],[6,0],[6,3],[4.4,4],[0.5,13],[0,13.3]], 32);
module es_bv_lame() es_bvp() translate([0,-20,54]) rotate([0,90,0]) linear_extrude(height=1, center=true) intersection() { translate([0,-3]) rotate(35) square([3.4,40], center=true); hull() { circle(4.4, $fn=24); translate([0,-24]) circle(7.8, $fn=24); } }

// ======================================================= EXTINCTEUR À POUDRE 1 KG ET SON SUPPORT
ES_EY = 462; ES_EX = -176;
module es_ex() translate([ES_EX,ES_EY,0]) children();
module es_ex_corps() es_ex() es_tour([[0,16],[8,16.6],[30,12],[38,13],[41.5,18],[42.5,24],[42.5,222],[41,233],[36,243],[27,251],[17,255],[16,257],[16,268],[11,268],[11,256],[20,252],[33,242],[39.5,231],[41,222],[41,24],[38,16.6],[30,14.5],[8,18.4],[0,18]], 96);
module es_ex_etiquette() es_ex() difference() { translate([0,0,104]) cylinder(r=43, h=74, $fn=96); translate([0,0,100]) cylinder(r=42.52, h=90, $fn=96); translate([-60,0,140]) cube([90,120,120], center=true); }
module es_ex_encre() es_ex() intersection() {
    difference() { cylinder(r=43.5, h=240, $fn=96); translate([0,0,-1]) cylinder(r=43.02, h=242, $fn=96); }
    es_face(20) linear_extrude(height=30) {
        translate([0,167]) es_txt("POUDRE ABC", 7.4); translate([0,153]) es_txt("1 kg", 9);
        for (k=[0:2]) translate([(k-1)*19,132]) difference() { rrect(15, 15, 2, $fn=16); es_txt(["A","B","C"][k], 9); }
        for (k=[0:2]) translate([-24,119-k*4.5]) square([48-k*8,1.5]);
    }
}
module es_ex_vanne() es_ex() {
    es_tour([[0,250],[10.6,250],[10.6,268.2],[18.5,268.2],[19.4,269],[19.4,276],[18.5,277],[13,278],[12,280],[12,296],[0,296]], 48);
    translate([0,0,287]) rbox([22,20,20], 3, 16);
    translate([0,14,286]) rotate([-90,0,0]) es_tour([[0,-6],[7,-6],[7,2],[0,2]], 28);
    translate([0,0,24]) { es_tour([[3,0],[5,0],[5,230],[3,230]], 28); }                      // tube plongeur
}
module es_ex_diffuseur() es_ex() translate([0,16.2,286]) rotate([-90,0,0]) es_tour([[2.5,0],[8,0],[8,10],[7,12],[9,34],[10.5,36],[10.5,40],[7.8,40],[5.4,12],[2.5,10]], 36);
module es_ex_leviers() es_ex() {
    translate([0,0,302.2]) hull() { rbox([18,24,8], 3, 12); translate([0,-52,0]) rbox([17,14,7], 3, 12); translate([0,-72,-6]) rbox([15,8,6], 2.5, 12); }                        // poignée fixe
    hull() { translate([0,20,316]) rbox([18,14,7], 3, 12); translate([0,-10,322]) rbox([18,14,7], 3, 12); } hull() { translate([0,-10,322]) rbox([18,14,7], 3, 12); translate([0,-78,338]) rbox([17,12,6], 2.8, 12); }   // levier de percussion
    translate([0,16,309]) rbox([12,8,12], 2, 10);
}
module es_ex_goupille() es_ex() {
    translate([0,-4,311]) rotate([0,90,0]) cylinder(r=1.6, h=34, center=true, $fn=16);
    translate([26.5,-4,311]) rotate([90,0,0]) rotate_extrude($fn=40) translate([10.5,0]) circle(1.6, $fn=12);
}
module es_ex_scelle() es_ex() { translate([-15,-4,311]) rbox([4,9,9], 1.4, 10); }
module es_ex_mano_corps() es_ex() translate([11.2,0,287]) rotate([0,90,0]) es_tour([[0,0],[5,0],[5,5],[13,6],[14,7],[14,13],[12.6,13],[12.6,10],[0,10]], 40);
module es_ex_mano_cadran() es_ex() es_face(21.3) translate([0,287]) linear_extrude(height=0.8) circle(12.4, $fn=40);
module es_ex_mano_vert() es_ex() es_face(22.12) translate([0,287]) linear_extrude(height=0.5) arc2d(6.4, 11, 50, 130, 16);
module es_ex_mano_rouge() es_ex() es_face(22.12) translate([0,287]) linear_extrude(height=0.5) { arc2d(6.4, 11, 135, 205, 12); arc2d(6.4, 11, -25, 45, 12); }
module es_ex_mano_aiguille() es_ex() es_face(22.7) translate([0,287]) linear_extrude(height=0.6) { circle(1.8, $fn=16); translate([-0.5,-3]) square([1,12.6]); }
module es_sup_platine() es_ex() {
    translate([-48.8,0,130]) rotate([0,90,0]) difference() { rbox_v([250,40,3], 6); for (z=[-112,112]) translate([z,0,0]) cylinder(r=3.2, h=9, center=true, $fn=20); }
    difference() { translate([0,0,4]) cylinder(r=47, h=16, $fn=72); translate([0,0,7]) cylinder(r=43.4, h=30, $fn=72); translate([0,0,1]) cylinder(r=26, h=30, $fn=48); }
    translate([-46,0,8]) cube([6,36,8], center=true);
}
module es_sup_sangles() es_ex() for (z=[78,204]) translate([0,0,z]) {
    difference() { cylinder(r=44.4, h=14, $fn=80); translate([0,0,-1]) cylinder(r=43.1, h=16, $fn=80); }
    translate([-45.4,0,7]) cube([4,26,14], center=true);
    translate([47,0,7]) rbox([6,30,16], 1.6, 10); translate([51,4,7]) rbox([3,34,10], 1.2, 10);
}
module es_sup_vis() es_ex() for (z=[18,242]) translate([-47.3,0,z]) rotate([0,90,0]) { difference() { es_tour([[0,-9.6],[2.6,-9.6],[2.6,0],[5.6,0],[5.6,1.4],[3.6,3],[0,3.2]], 28); translate([0,0,1.6]) cylinder(r=2, h=3, $fn=6); } }

// ======================================================= TROUSSE DE SECOURS
module es_tr() translate([12,30,0]) children();
module es_tr_fond() es_tr() translate([0,0,6]) { difference() { es_coque(150, 212, 38, 3, 14); for (s=[-1,1]) translate([76,s*62,34]) cube([8,24,10], center=true); } }
module es_tr_couvercle() es_tr() translate([0,0,80.2]) rotate([180,0,0]) es_coque(150, 212, 36, 3, 14);
module es_tr_croix() es_tr() {
    es_sol(80.25) linear_extrude(height=1) { square([66,20], center=true); square([20,66], center=true); }
    es_face(75.1) translate([0,61]) linear_extrude(height=0.8) es_txt("PREMIERS SECOURS", 9.6);
}
module es_tr_fermoirs() es_tr() for (s=[-1,1]) translate([76.2,s*72,40]) rbox([4,20,22], 1.6, 10);
module es_tr_bandes() es_tr() for (y=[-82,-46]) translate([-2,y,26.1]) rotate([0,90,0]) {
    linear_extrude(height=70, center=true) difference() { circle(17, $fn=48); for (r=[4,8,12]) difference() { circle(r+0.5, $fn=36); circle(r-0.3, $fn=36); translate([-1.2,0]) square([2.4,20]); } }
}
module es_tr_compresses() es_tr() for (k=[0:3]) translate([-14+(k%2)*2,40+(k%2)*2,11.1+k*4.05]) { rbox([92,100,4], 1.4, 10); }
module es_tr_compresses_txt() es_tr() es_sol(25.2) translate([42,12]) linear_extrude(height=0.9) { translate([0,14]) es_txt("COMPRESSE", 9); translate([0,-4]) es_txt("STÉRILE", 9); translate([0,-24]) es_txt("10 x 10 cm", 7); }
module es_tr_pansements() es_tr() translate([52,40,18.1]) { rbox([32,100,18], 2.4, 12); }
module es_tr_pansements_motif() es_tr() es_sol(27) translate([40,-52]) linear_extrude(height=0.8) for (q=[-1,1]) translate([q*25.7,0]) rotate(q*20) difference() { rrect(38, 12, 5.7, $fn=24); square([11,8], center=true); }
module es_tr_couverture() es_tr() for (k=[0:3]) translate([-14,40,27.8+k*3.6]) rbox([84-2*(k%2),92-2*(k%2),3.3], 1.4, 10);
module es_tr_echarpe() es_tr() for (k=[0:2]) translate([-14,40,42.1+k*3.8]) rbox([80-3*k,86-2*k,3.6], 1.6, 10);
module es_tr_gants() es_tr() es_sol(51.6) translate([40,16]) for (s=[0,1]) translate([s*7,s*3,s*2.7]) linear_extrude(height=2.4) {      // gants à plat, l'un sur l'autre
    offset(r=3, $fn=16) offset(delta=-3) translate([0,-15]) square([34,46], center=true);
    for (i=[0:3]) hull() { translate([-12.4+i*8.2,4]) circle(3.9, $fn=20); translate([-14+i*9,[24,31,32,26][i]]) circle(3.4, $fn=20); }
    hull() { translate([14,-16]) circle(5, $fn=20); translate([27,0]) circle(3.6, $fn=20); }
}
module es_tr_ciseaux() es_tr() translate([-4,-64,43.6]) for (s=[0,1]) mirror([0,s,0]) translate([0,0,s*2.2]) rotate(8) {
    linear_extrude(height=2) { polygon([[4,-4],[-54,-1.4],[-55,0.6],[-8,4.6],[10,4]]); translate([2,0]) circle(5.4, $fn=24); hull() { translate([4,0]) circle(3.6, $fn=16); translate([28,3]) circle(3, $fn=16); } }
}
module es_tr_anneaux() es_tr() translate([-4,-64,43.6]) for (s=[0,1]) mirror([0,s,0]) translate([0,0,s*2.2-0.4]) rotate(8) translate([43,8]) linear_extrude(height=3.2) difference() { scale([1.35,1]) circle(12.5, $fn=36); scale([1.4,1]) circle(8.4, $fn=32); }

// ======================================================= COFFRET D'AMPOULES ET DE FUSIBLES
module es_co() translate([12,228.5,0]) children();
ES_AMP = [[-24,-52],[-24,-18],[-24,16],[-24,48]];      // H7, H4, P21W, W5W : (X, Y) dans le coffret
module es_co_fond() es_co() translate([0,0,6]) es_coque(104, 148, 28, 2.4, 9);
module es_co_mousse() es_co() difference() {
    translate([0,0,19.5]) rbox_v([98.6,142.6,21.4], 6);
    for (i=[0:3]) translate([ES_AMP[i][0],ES_AMP[i][1],14]) cylinder(r=[13,14.6,9.2,6.4][i], h=30, $fn=32);
    translate([8,40,14]) rbox_v([16,48,20], 3); for (k=[0:4]) translate([32,-52+k*26,14]) rbox_v([7.4,21.4,20], 1);
    translate([8,-28,30]) rbox_v([3,70,3], 1);
}
module es_co_couvercle() es_co() translate([0,0,70.2]) rotate([180,0,0]) es_coque(104, 148, 36, 2, 9);
module es_amp(i) es_co() translate([ES_AMP[i][0],ES_AMP[i][1],14.2]) children();
module es_co_verre() {
    es_amp(0) translate([0,0,16]) es_tour([[0,0],[5.8,0],[5.8,22],[4.4,25.6],[1.4,27.2],[0,27.4]], 32);
    es_amp(1) translate([0,0,17]) es_tour([[0,0],[8,0],[8.2,20],[7,27],[3,30],[0,30.4]], 32);
    es_amp(2) translate([0,0,16]) es_tour([[0,0],[6.4,0],[9,5],[12.4,12],[12.5,18],[10,25],[5,29],[0,30]], 36);
    es_amp(3) translate([0,0,10]) es_tour([[0,0],[4.8,0],[5,12],[3.4,16],[0,17.4]], 28);
    es_co() translate([8,40,24]) rotate([90,0,0]) cylinder(r=4.8, h=26, center=true, $fn=28);
}
module es_co_culots() {
    es_amp(0) { translate([0,0,6]) rbox([12,18,12], 1.6, 10); es_tour([[0,11],[12.6,11],[12.6,12.4],[8.4,12.6],[8.4,15.9],[0,15.9]], 36); for (s=[-1,1]) translate([-0.4,s*5,0.2]) cube([0.8,6,1], center=true); }
    es_amp(1) { translate([0,0,7]) rcyl(9, 6, 1, 28); es_tour([[0,13],[14,13],[14,14.4],[10,14.6],[10,16.9],[0,16.9]], 40); for (a=[0,90,180]) rotate(a) translate([5,0,3.6]) cube([0.8,6,7.2], center=true); }
    es_amp(2) { es_tour([[0,0],[2.6,0],[3,1.6],[7,2.4],[7.5,3.4],[7.5,15.9],[0,15.9]], 32); for (s=[-1,1]) translate([0,s*7.8,5]) rotate([90,0,0]) cylinder(r=1, h=2, center=true, $fn=12); }
    es_amp(3) translate([0,0,5]) rbox([4.6,9.6,9.9], 1, 10);
    es_co() for (s=[-1,1]) translate([8,40+s*13.05,24]) rotate([-s*90,0,0]) es_tour([[0,0],[5.2,0],[5.2,4],[2.6,6.6],[0,7]], 28);
}
module es_fus(k) es_co() translate([32,-52+k*26,14]) children();
module es_fusible(k, n) es_fus(k) {      // corps moulé, calibre en relief
    translate([0,0,14]) rbox([4.6,19,12], 1, 10); translate([0,0,21]) rbox([5.6,19.6,4], 1, 10);
    es_face(2.2) translate([0,14]) linear_extrude(height=0.7) es_txt(n, 6);
}
module es_fus_10() es_fusible(0, "10");
module es_fus_15() es_fusible(1, "15");
module es_fus_20() es_fusible(2, "20");
module es_fus_25() es_fusible(3, "25");
module es_fus_30() es_fusible(4, "30");
module es_fus_lames() for (k=[0:4]) es_fus(k) for (s=[-1,1]) translate([0,s*6.4,4.2]) cube([0.8,5,7.8], center=true);

// ======================================================= LAMPE DE DÉTRESSE
module es_la() translate([12,353.5,0]) children();
module es_la_base() es_la() { difference() { es_tour([[0,9],[34,9],[36.5,11],[37,14],[37,26],[34.4,26],[34.4,12],[0,12]], 72); } for (k=[0:23]) rotate(k*15) translate([37,0,18]) cube([1.6,3,11], center=true); }
module es_la_aimant() es_la() es_tour([[0,6],[21,6],[22,7],[22,8.95],[0,8.95]], 48);
module es_la_pile() es_la() { translate([0,-13,20.1]) rbox([46,22,16], 3, 14); translate([0,13,20.1]) rbox([46,22,16], 3, 14); }
module es_la_carte() es_la() { translate([0,0,30]) cylinder(r=33, h=1.6, $fn=60); translate([0,0,31.6]) cylinder(r=7, h=9, $fn=6); }
module es_la_led() es_la() { for (k=[0:11]) rotate(k*30) translate([26,0,33.1]) rbox([5,5,3], 0.8, 8); for (k=[0:5]) rotate(k*60+30) translate([6.8,0,37]) rbox([2.6,4,4], 0.8, 8); }
module es_la_dome() es_la() difference() {
    union() { es_tour([[0,26.2],[37,26.2],[37,31],[34,33],[33,44],[27,53],[16,58],[0,59.4]], 72); for (k=[0:17]) rotate(k*20) translate([32.6,0,38]) cylinder(r=1.6, h=12, center=true, $fn=10); }
    es_tour([[0,24],[34.4,24],[34.4,30],[31.6,32.4],[30.6,43],[25,51],[15,55.6],[0,57]], 72);
}

// ======================================================= PANNEAU : CONDUITE À TENIR (éclaté seulement)
ES_P = 192;      // pas des cases
module es_case(k) es_face(-216) translate([-70+(k-2)*ES_P,515]) children();
module es_pn_fond() for (k=[0:4]) es_case(k) { linear_extrude(height=4) rrect(186, 210, 12, $fn=32); }
module es_pn_num() for (k=[0:4]) es_case(k) translate([-72,84,4]) linear_extrude(height=1.4) difference() { circle(14, $fn=36); es_txt(str(k+1), 15); }
ES_T1 = ["FEUX DE", "GILET MIS", "À L'ABRI", "TRIANGLE", "APPELER"];
ES_T2 = ["DÉTRESSE", "AVANT DE SORTIR", "DERRIÈRE LA GLISSIÈRE", "30 M OU PLUS", "LE 112"];
module es_bonhomme() { translate([0,58]) circle(11, $fn=32); hull() { translate([-15,34]) circle(6, $fn=20); translate([15,34]) circle(6, $fn=20); translate([10,-6]) circle(4, $fn=16); translate([-10,-6]) circle(4, $fn=16); }
    for (s=[-1,1]) { hull() { translate([s*17,33]) circle(5, $fn=20); translate([s*25,-2]) circle(4, $fn=20); } hull() { translate([s*7,-4]) circle(6.4, $fn=20); translate([s*9,-48]) circle(5.4, $fn=20); } } }
module es_auto2d() { offset(r=3, $fn=16) polygon([[-46,-8],[46,-8],[46,8],[30,11],[16,28],[-22,28],[-36,11],[-46,8]]); }
module es_pn_noir() {
    for (k=[0:4]) es_case(k) translate([0,0,4]) linear_extrude(height=1.2) { translate([0,-70]) es_txt(ES_T1[k], 11); translate([0,-88]) es_txt(ES_T2[k], [11,11,9.6,11,11][k]); }
    es_case(1) translate([0,10,4]) linear_extrude(height=1.4) es_bonhomme();
    es_case(2) translate([-10,14,4]) linear_extrude(height=1.4) es_bonhomme();
    es_case(3) translate([0,0,4]) { translate([-40,28]) linear_extrude(height=1.4) difference() { es_auto2d(); polygon([[-30,12],[-20,24],[-5,24],[-5,12]]); polygon([[0,12],[0,24],[14,24],[23,12]]); }
        linear_extrude(height=1.4) { for (x=[-66,-14]) translate([x,17]) circle(9, $fn=28); translate([-85,6]) square([170,2.4]); translate([4,-14]) square([50,2.4]); translate([54,-12.8]) circle(6, $fn=3); translate([4,-12.8]) rotate(180) circle(6, $fn=3); translate([29,-28]) es_txt("30 m", 13); translate([0,-50]) es_txt("PAS SUR AUTOROUTE", 9.6); } }
    es_case(4) translate([0,24,4]) linear_extrude(height=1.4) difference() { rrect(66, 122, 10, $fn=28); translate([0,2]) rrect(56, 96, 3, $fn=16); translate([0,-54]) circle(3.4, $fn=20); }
}
module es_pn_rouge() {
    es_case(0) translate([0,18,4]) linear_extrude(height=1.6) rotate(90) { difference() { circle(58, $fn=3); circle(42, $fn=3); } difference() { circle(28, $fn=3); circle(12, $fn=3); } }
    es_case(0) translate([0,18,4]) linear_extrude(height=1.4) for (a=[30,150,-90]) rotate(a) for (d=[-14,0,14]) translate([44,d]) square([14,3.4], center=true);
    es_case(3) translate([64,24,4]) linear_extrude(height=1.6) rotate(90) difference() { circle(24, $fn=3); circle(12, $fn=3); }
    es_case(4) translate([0,30,4]) linear_extrude(height=1.4) es_txt("112", 21);
}
module es_pn_fluo() for (k=[1,2]) es_case(k) translate([k == 1 ? 0 : -10, k == 1 ? 10 : 14, 5.42]) linear_extrude(height=1.2) difference() { hull() { for (s=[-1,1]) { translate([s*14,33]) circle(5, $fn=16); translate([s*11,-4]) circle(3, $fn=12); } } translate([0,40]) circle(6, $fn=3); for (z=[4,17]) translate([-30,z]) square([60,4]); }
module es_pn_gris() es_case(2) translate([0,0,6.8]) { linear_extrude(height=2) for (z=[-22,-10]) translate([0,z]) rrect(168, 9, 3, $fn=16); translate([0,0,-2.7]) linear_extrude(height=2.6) for (x=[-60,0,60]) translate([x,-27]) square([8,46], center=true); }
