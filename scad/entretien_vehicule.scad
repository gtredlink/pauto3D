// Thème LAVAGE ET ENTRETIEN DU VÉHICULE — chariot de produits, seaux à grille, nettoyeur haute pression, aspirateur, près d'une aile et d'une roue.
// Repère : X vers le lecteur (face des étiquettes), Y vers la droite, Z vers le haut, sol à z = 0. Unités : mm.
// Formes calculées par outils/entretien_vehicule_formes.py (implantation en tête de ce script) : modules ev_<ensemble>_<morceau>().
// Ici : le chariot et le panneau de la peinture en coupe (épaisseurs agrandies, sans échelle commune).
include <common.scad>
include <entretien_vehicule_formes.scad>

// ---------- chariot à deux plateaux
EV_Y = [18, 902]; EV_X = [18, 387];
module ev_plateau(z) translate([(EV_X[0]+EV_X[1])/2, (EV_Y[0]+EV_Y[1])/2, z]) {
    l = EV_X[1]-EV_X[0]; w = EV_Y[1]-EV_Y[0];
    translate([0,0,-3]) linear_extrude(2.95) rrect(l, w, 22);
    difference() {
        translate([0,0,-24]) linear_extrude(44) rrect(l, w, 22);
        translate([0,0,-25]) linear_extrude(60) offset(delta=-2.5) rrect(l, w, 22);
    }
    translate([0,0,20]) for (s=[-1,1]) { translate([s*(l/2-1.2),0,0]) rotate([90,0,0]) cylinder(r=3, h=w-46, center=true, $fn=16); translate([0,s*(w/2-1.2),0]) rotate([0,90,0]) cylinder(r=3, h=l-46, center=true, $fn=16); }
}
module ev_chariot_plateaux() { ev_plateau(146); ev_plateau(520); }
module ev_chariot_montants() {
    for (x=[EV_X[0]-9, EV_X[1]+9], y=[EV_Y[0]+34, EV_Y[1]-34]) { translate([x,y,92]) cylinder(r=11, h=452, $fn=20); translate([x,y,544]) sphere(r=11, $fn=16); }
    // poignée de poussée, au bout droit
    for (x=[60, 345]) hull() { translate([x, EV_Y[1]+4, 512]) sphere(r=9, $fn=20); translate([x, EV_Y[1]+62, 600]) sphere(r=9, $fn=20); }
}
module ev_chariot_poignee() translate([202, EV_Y[1]+62, 600]) rotate([0,90,0]) rcyl(13, 320, 4);
module ev_chariot_roulettes() for (x=[EV_X[0]-9, EV_X[1]+9], y=[EV_Y[0]+34, EV_Y[1]-34]) translate([x,y,0]) {
    translate([0,0,37]) rotate([90,0,0]) difference() { rcyl(37, 24, 4, 28); }
    for (s=[-1,1]) translate([0,s*15.5,58]) rbox([26,4,60], 0.8);
    translate([0,0,89]) rbox([30,36,7], 1.5);
}

// ---------- panneau : la peinture en coupe (variante, éclaté seul)
EP_L = 660; EP_P = 80; EP_Z = [0, 84, 98, 132, 160, 222];      // tôle, antirouille, apprêt, base, vernis
EP_K = 1.28; EP_W = EP_L/3; EP_POLI = 210;                                 // surface après polissage
module ev_couche(z0, z1) translate([-EP_P/2, -EP_L/2, z0]) cube([EP_P, EP_L, z1-z0-0.05]);
module ev_rayure(y, zt, prof, l) translate([0, y, zt]) rotate([90,0,90]) linear_extrude(EP_P+4, center=true) polygon([[-l/2, 2], [-l/2, 0], [-l*0.12, -prof], [l*0.12, -prof], [l/2, 0], [l/2, 2]]);
EP_FINES = [[-306,7,9],[-284,10,8],[-262,5,9],[-243,9,7],[-226,6,10],[-176,8,8],[-158,10,9],[-139,6,8],[-124,9,8]];
module ev_pan_tole() scale(EP_K) ev_couche(EP_Z[0], EP_Z[1]);
module ev_pan_antirouille() scale(EP_K) ev_couche(EP_Z[1], EP_Z[2]);
module ev_pan_appret() scale(EP_K) ev_couche(EP_Z[2], EP_Z[3]);
module ev_pan_base() scale(EP_K) ev_couche(EP_Z[3], EP_Z[4]);
module ev_pan_vernis() scale(EP_K) difference() {
    union() {
        translate([-EP_P/2, -EP_L/2, EP_Z[4]]) cube([EP_P, EP_W, EP_Z[5]-EP_Z[4]]);
        translate([-EP_P/2, -EP_L/2+EP_W-0.01, EP_Z[4]]) cube([EP_P, 2*EP_W+0.01, EP_POLI-EP_Z[4]]);
    }
    for (r=EP_FINES) ev_rayure(r[0], EP_Z[5], r[1], r[2]);
    ev_rayure(-200, EP_Z[5], 40, 15); ev_rayure(30, EP_POLI, 28, 11);      // rayure profonde : le polissage ne l'efface pas
}
module ev_pan_enleve() scale(EP_K) translate([-EP_P/2, -EP_W/2+0.3, EP_POLI+0.1]) cube([EP_P, EP_W-0.6, EP_Z[5]-EP_POLI]);
module ev_pan_cire() scale(EP_K) translate([0, EP_W, EP_POLI+0.1]) linear_extrude(5) rrect(EP_P, EP_W-2, 1);
module ev_pan_gouttes() scale(EP_K) for (g=[[14,150,13],[-12,186,9],[18,214,10],[-8,246,15],[20,284,11],[-18,306,8]]) translate([g[0], g[1], EP_POLI+5.15]) difference() { scale([1,1,0.8]) translate([0,0,g[2]*0.45]) sphere(r=g[2], $fn=22); translate([0,0,-40]) cube(80, center=true); }
module ev_pan_dos() scale(EP_K) translate([-EP_P/2-7, 0, 160]) rotate([0,90,0]) linear_extrude(6) rrect(350, EP_L+20, 14);
module ev_pan_txt(t, y, z, h, x=EP_P/2) translate([x, y, z]) rotate([90,0,90]) linear_extrude(1) text(t, size=h, halign="center", font="Liberation Sans Narrow:style=Bold", $fn=16);
module ev_pan_titres() scale(EP_K) { ev_pan_txt("RAYÉ", -EP_W, 270, 34, -EP_P/2-1.1); ev_pan_txt("POLI", 0, 270, 34, -EP_P/2-1.1); ev_pan_txt("CIRÉ", EP_W, 270, 34, -EP_P/2-1.1); }
module ev_pan_noms_clairs() scale(EP_K) { ev_pan_txt("BASE (COULEUR)", 0, 137, 17); }
module ev_pan_noms_sombres() scale(EP_K) { ev_pan_txt("TÔLE", 0, 28, 28); ev_pan_txt("APPRÊT", 0, 105, 20); ev_pan_txt("VERNIS", EP_W, 173, 25); }
