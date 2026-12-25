// Outils communs aux thèmes d'électronique (calculateurs_groupe, calculateurs_habitacle, calculateurs_securite,
// multimedia, adas) : embase et fiche de connecteur appariées, gaines et câbles balayés, vis, carte électronique.
// Uniquement des modules préfixés « el_ ». Unités : mm.
// Règle de construction : l'embase et sa fiche partagent le même repère local (x = 0 sur la face de l'embase,
// ouverture et enfichage le long de +X), donc elles sont coaxiales par construction.
include <common.scad>

EL_PAROI = 2;        // épaisseur de la jupe d'embase
EL_JEU   = 0.3;      // jeu par face entre la jupe et le nez de la fiche
EL_PROF  = 20;       // profondeur de la jupe

module el_x(l) rotate([90, 0, 90]) linear_extrude(height=l, convexity=12) children();           // profil 2D (x -> Y, y -> Z) extrudé selon +X

// ---------- connecteurs (w = largeur selon Y, h = hauteur selon Z, nx × nz voies)
module el_grille(w, h, nx, nz, c) {
    px = (w - 2*EL_PAROI - 4) / max(nx, 1);  pz = (h - 2*EL_PAROI - 3) / max(nz, 1);
    for (i=[0:nx-1], j=[0:nz-1]) translate([(i - (nx-1)/2)*px, (j - (nz-1)/2)*pz]) square(c, center=true);
}
module el_embase(w, h, nx, nz, fond=3, prof=EL_PROF, broche=0.9) {
    translate([-fond, 0, 0]) el_x(fond + 1) rrect(w, h, 2.5);                                  // fond
    el_x(prof) difference() { rrect(w, h, 2.5); rrect(w - 2*EL_PAROI, h - 2*EL_PAROI, 1.2); } // jupe
    translate([1 - eps, 0, 0]) el_x(prof - 7) el_grille(w, h, nx, nz, broche);                 // broches
    translate([prof - 9, 0, h/2 - eps]) rotate([90, 0, 0]) linear_extrude(height=min(10, w*0.4), center=true) polygon([[0, 0], [5, 0], [0, 2]]);   // rampe de verrouillage
}
module el_fiche(w, h, nx, nz, prof=EL_PROF, broche=0.9, corps=22, levier=false) {
    n = [w - 2*EL_PAROI - 2*EL_JEU, h - 2*EL_PAROI - 2*EL_JEU];
    translate([1.6, 0, 0]) el_x(prof - 5) difference() { rrect(n[0], n[1], 1); el_grille(w, h, nx, nz, broche + 0.5); }   // nez alvéolé, dans la jupe
    translate([prof - 4, 0, 0]) el_x(4.4) rrect(n[0], n[1], 1);
    translate([prof + 0.3, 0, 0]) el_x(corps) rrect(w, h, 3);                                  // corps
    // languette de verrouillage, au-dessus de la rampe de l'embase
    lg = min(12, w*0.5);
    translate([prof - 13.5, -lg/2, h/2 + 2.2]) cube([22, lg, 1.6]);
    translate([prof - 13.5, -lg/2, h/2 + 0.4]) cube([4, lg, 2]);
    translate([prof + 4, -lg/2, h/2 - 1]) cube([4.5, lg, 4]);
    if (levier) translate([prof + 8, 0, 0]) {                                                  // levier de verrouillage (grandes fiches)
        for (s=[-1, 1]) translate([0, s*(w/2 + 1.4), 0]) rotate([90, 0, 0]) linear_extrude(height=3, center=true) hull() { circle(5, $fn=20); translate([9, h/2 + 2.6]) circle(3, $fn=16); }
        translate([9, 0, h/2 + 2.6]) rotate([90, 0, 0]) cylinder(r=3, h=w + 5.8, center=true, $fn=16);
        for (s=[-1, 1]) translate([0, s*(w/2), 0]) rotate([90, 0, 0]) cylinder(r=3, h=3, center=true, $fn=16);
    }
}
function el_fiche_bout(corps=22, prof=EL_PROF) = prof + 0.3 + corps;                           // x de la sortie des fils

// ---------- câbles et gaines : tube balayé le long d'une polyligne à coudes arrondis (polyèdre, rapide)
function el_u(v) = v / norm(v);
function el_coudes(p, r, n=6) = concat([p[0]], [for (i=[1:1:len(p)-2])
    let(a=el_u(p[i-1]-p[i]), b=el_u(p[i+1]-p[i]), d=min(r, norm(p[i-1]-p[i])*0.48, norm(p[i+1]-p[i])*0.48), A=p[i]+a*d, B=p[i]+b*d)
    each [for (k=[0:n]) let(t=k/n) (1-t)*(1-t)*A + 2*t*(1-t)*p[i] + t*t*B]], [p[len(p)-1]]);
function el_subd(p, pas) = concat([for (i=[0:len(p)-2]) let(n=max(1, round(norm(p[i+1]-p[i])/pas))) each [for (k=[0:n-1]) p[i] + (p[i+1]-p[i])*k/n]], [p[len(p)-1]]);
module el_balaye(p, R, cotes) {
    N = len(p);
    t = [for (i=[0:N-1]) el_u((i < N-1 ? p[i+1] : p[i]) - (i > 0 ? p[i-1] : p[i]))];
    ref = abs(t[0][2]) < 0.9 ? [0, 0, 1] : [1, 0, 0];
    u = [for (i=0, v=el_u(cross(t[0], ref)); i < N; i=i+1, v=i < N ? el_u(v - (v*t[i])*t[i]) : v) v];
    pts = [for (i=[0:N-1]) let(b=cross(t[i], u[i])) each [for (j=[0:cotes-1]) let(a=360*j/cotes) p[i] + R[i]*(cos(a)*u[i] + sin(a)*b)]];
    polyhedron(points=pts, convexity=8, faces=concat(
        [for (i=[0:N-2], j=[0:cotes-1]) let(k=(j+1)%cotes) each [[i*cotes+j, (i+1)*cotes+j, (i+1)*cotes+k], [i*cotes+j, (i+1)*cotes+k, i*cotes+k]]],
        [[for (j=[0:cotes-1]) j]], [[for (j=[cotes-1:-1:0]) (N-1)*cotes+j]]));
}
module el_cable(pts, r, coude=20, cotes=12) { p = el_coudes(pts, coude); el_balaye(p, [for (i=p) r], cotes); }
module el_gaine(pts, r, coude=30, pas=5, cotes=14) {                                          // gaine annelée
    p = el_subd(el_coudes(pts, coude, 5), pas/2);
    el_balaye(p, [for (i=[0:len(p)-1]) i % 2 == 0 ? r : r*0.86], cotes);
}

// ---------- visserie (tête au-dessus de z = 0, tige vers -Z)
module el_vis(d=6, l=20, s=10) {
    cylinder(r=s*0.78, h=1.5, $fn=28);
    translate([0, 0, 1.5 - eps]) difference() { hex(s, d*0.65); translate([0, 0, d*0.65 - 1]) cylinder(r=s*0.32, h=2, $fn=20); }
    translate([0, 0, -l]) cylinder(r=d/2, h=l + eps, $fn=20);
}
module el_vis_tete(d=3, l=10) {                                                                // petite vis à tête cylindrique, empreinte étoile
    difference() { cylinder(r=d, h=d*0.8, $fn=24); translate([0, 0, d*0.8 - 1]) cylinder(r=d*0.55, h=2, $fn=6); }
    translate([0, 0, -l]) cylinder(r=d/2, h=l + eps, $fn=16);
}

// ---------- carte électronique : nappe en X, Y, face supérieure à z = e
module el_carte(lx, ly, trous=[], e=1.6, d=3.4) linear_extrude(height=e) difference() { rrect(lx, ly, 3); for (t=trous) translate(t) circle(d=d, $fn=20); }
module el_circuit(p, lx, ly, h=1.8, z=1.6) {                                                   // circuit intégré et ses broches
    translate([p[0], p[1], z + h/2 + 0.15]) cube([lx, ly, h], center=true);
    translate([p[0], p[1], z + 0.2]) cube([lx + 3, ly - 2, 0.4 + eps], center=true);
}
module el_condo(p, r=5, h=11, z=1.6) translate([p[0], p[1], z - eps]) rcyl(r, h, 0.8, 24);

// ---------- repères : module posé sur une paroi ou connecteur perpendiculaire à un boîtier
module el_debout() rotate([0, -90, 0]) rotate([180, 0, 0]) children();                         // connecteur : +X -> +Z, languette vers +X
module el_debout_x(l) translate([0, 0, 0]) linear_extrude(height=l, convexity=12) rotate(90) children();   // profil d'embase (w selon Y, h selon X) extrudé selon +Z
module el_poche_debout(p, w, h, fond, marge=0.1) translate([p[0], p[1], p[2] - fond - 0.05]) linear_extrude(height=fond + 4) rrect(h + marge, w + marge, 2.5);
module el_oreilles(pts, r=8, h=4, d=6.6, lg=14, axe=0) for (p=pts) linear_extrude(height=h) difference() {    // oreilles dirigées vers le centre selon X (axe=0) ou Y (axe=1)
    hull() { translate(p) circle(r, $fn=28); translate(axe == 0 ? [p[0] - sign(p[0])*lg, p[1]] : [p[0], p[1] - sign(p[1])*lg]) square(axe == 0 ? [2, 2*r + 5] : [2*r + 5, 2], center=true); }
    translate(p) circle(d=d, $fn=20);
}
