// Berline diesel factice de la page d'accueil : même caisse et mêmes organes communs que vehicule.scad,
// avec les organes propres au diesel (docs/motorisations.md, section diesel) :
// bougies de préchauffage et boîtier, pompe haute pression entraînée par la distribution, rampe commune,
// turbo à géométrie variable, module DOC + FAP rapproché, SCR sous plancher, réservoir d'AdBlue à l'arrière.
include <vehicule.scad>

module zone_prechauffage() {
    for (k=[0:3]) translate([330, -225 + k*100, 690]) rotate([0, 18, 0]) { cylinder(r=6, h=62, $fn=16); translate([0, 0, 40]) hex(17, 12); translate([0, 0, 62]) rcyl(10, 22, 3, 20); }   // bougies
    pipe([[352, -225, 778], [356, 90, 778]], 5, 10);                                              // faisceau
    translate([470, -270, 760]) { rbox([90, 70, 34], 8); translate([0, 40, 0]) rbox([50, 20, 22], 4); }        // boîtier de préchauffage
}
module zone_alimentation_diesel() {
    reservoir();
    translate([540, 250, 610]) { rcyl(46, 130, 10); translate([0, 0, 128]) rcyl(50, 22, 6); translate([0, 0, -18]) rcyl(18, 22, 5); }          // filtre à gazole avec purge d'eau
    pipe([[-1900, -320, 260], [-600, -340, 205], [150, -400, 260], [520, 150, 600], [540, 230, 745]], 7, 12);
    selon_y([330, -250, 470]) { rcyl(52, 90, 10); translate([0, 0, 40]) rotate([90, 0, 0]) rcyl(26, 74, 6, 28); }       // pompe haute pression (côté distribution)
    rod([412, -290, 690], [412, 120, 690], 15);                                                    // rampe commune
    for (k=[0:3]) { translate([262, -225 + k*100, 720]) { cylinder(r=11, h=64, $fn=20); translate([0, 0, 64]) rbox([34, 26, 26], 6); }
                    pipe([[412, -225 + k*100, 704], [380, -225 + k*100, 770], [280, -225 + k*100, 765]], 4, 10); }     // injecteurs et tubes
}
module zone_echappement_diesel() {
    for (k=[0:3]) let(y=-225+k*100) pipe([[128, y, 620], [80, y*0.8-20, 600], [78, -60, 560]], 20, 16);
    translate([78, -45, 300]) { cylinder(r=80, h=210, $fn=48); translate([0, 0, 210]) cylinder(r1=80, r2=32, h=46, $fn=48); translate([0, 0, -36]) cylinder(r1=30, r2=80, h=36, $fn=48);
        for (z=[6, 100, 196]) translate([0, 0, z]) cylinder(r=85, h=10, $fn=48); }                 // module DOC + FAP rapproché
    pipe([[78, -45, 270], [60, -20, 200], [-100, 40, 160], [-900, 80, 160]], 26);
    silencieux([-1130, 80, 172], 400, 200, 140);                                                   // catalyseur SCR (injecteur AdBlue en amont)
    pipe([[-1320, 80, 165], [-2250, 80, 170], [-2700, 0, 235], [-3100, -60, 250]], 26);
    silencieux([-3320, 0, 256], 230, 480, 120);
    for (s=[-1, 1]) pipe([[-3400, s*190, 250], [-3560, s*440, 225], [-3620, s*450, 190]], 22);
}
module zone_echappement_adblue() {
    translate([-2700, -390, 345]) { rbox([250, 240, 190], 40); translate([0, 0, 92]) rcyl(40, 22, 6); }     // réservoir d'AdBlue
    pipe([[-2600, -330, 300], [-1700, -250, 200], [-900, -40, 200], [-880, 60, 190]], 6, 12);      // conduite d'AdBlue chauffée
}
