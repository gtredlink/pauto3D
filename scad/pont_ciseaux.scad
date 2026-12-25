// Thème OUTILLAGE : PONT ÉLÉVATEUR à double ciseaux. Formes et cinématique : scad/pont.scad (partagées avec la voiture de l'accueil).
// Chemin droit (côté pupitre) démonté à l'éclaté ; chemin gauche complet, pour comprendre le montage.
include <common.scad>
include <pont.scad>
PE_H = 1300;                                   // hauteur représentée du dessus des plateaux
module pe_d() pt_cotes([-1]) children();
module pe_g() pt_cotes([1]) children();
module pe_tout_plateau() pe_g() { pt_plateau(PE_H); for (x=[-1, 1]) pt_rallonge(PE_H, x); }
module pe_tout_bras() pe_g() { pt_bras(PE_H, 0); pt_bras(PE_H, 1); }
module pe_tout_axes() pe_g() { pt_axes(PE_H); pt_traverses(PE_H); pt_verin_tige(PE_H); }
module pe_tout_sombre() pe_g() { pt_chassis(); pt_verin_corps(PE_H); pt_verin_tete(PE_H); pt_cremaillere(PE_H); }
module pe_tout_rouge() pe_g() pt_cliquet(PE_H);
module pe_tampons(s) translate([0, s*812, 0]) pt_tampons(PE_H, 60, [-655, 655]);
module pe_larmes(s) translate([0, s*PT_YC, 0]) pt_larmes(PE_H);
module pe_larmes_r(s, x) translate([x*(PT_L/2 + 3 + PT_R/2), s*PT_YC, 0]) pt_larmes(PE_H, PT_R - 4, PT_W);
