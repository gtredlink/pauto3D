// Outils communs et repère véhicule.
// Unités : mm. Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut.
// Origine : au sol, à l'aplomb du centre de l'essieu avant.

// ---------- gabarit véhicule (berline compacte générique, traction, moteur transversal)
WB        = 2600;   // empattement
TRACK_H   = 760;    // demi-voie (centre de la bande de roulement)
WR        = 316;    // hauteur du centre de roue (pneu 205/55 R16)
HUB_Y     = 750;    // plan médian du disque / face d'appui : demi-voie - déport du pneu (10)
REAR_X    = -WB;

eps = 0.01;
fn_hi = 144;
fn_mid = 72;
fn_lo = 40;

// ---------- utilitaires 2D
module rrect(w, h, r) { offset(r=r) offset(delta=-r) square([w, h], center=true); }
module arc2d(r0, r1, a0, a1, n=32) {
    polygon(concat([for (i=[0:n]) let(a=a0+i*(a1-a0)/n) [r0*cos(a), r0*sin(a)]],
                   [for (i=[0:n]) let(a=a1-i*(a1-a0)/n) [r1*cos(a), r1*sin(a)]]));
}

// ---------- utilitaires 3D
module at_polar(r, a, z=0) { rotate([0,0,a]) translate([r,0,z]) children(); }
module hex(s, h) { cylinder(r=s/sqrt(3), h=h, $fn=6); }

// cylindre à arêtes arrondies, base à z=0
module rcyl(r, h, rr, fn=fn_lo) {
    rr2 = min(rr, r-0.01, h/2-0.01);
    rotate_extrude($fn=fn) hull() {
        square([eps, h]);
        translate([r-rr2, rr2]) circle(rr2, $fn=12);
        translate([r-rr2, h-rr2]) circle(rr2, $fn=12);
    }
}
// boîte à arêtes arrondies centrée
module rbox(size, r, fn=12) {
    r2 = min(r, min(size)/2-0.01);
    hull() for (x=[-1,1], y=[-1,1], z=[-1,1])
        translate([x*(size[0]/2-r2), y*(size[1]/2-r2), z*(size[2]/2-r2)]) sphere(r2, $fn=fn);
}
// boîte arrondie seulement sur les arêtes verticales (aspect tôle/plastique moulé)
module rbox_v(size, r, fn=24) {
    translate([0,0,-size[2]/2]) linear_extrude(height=size[2]) rrect(size[0], size[1], r);
}

// orienter un objet modélisé selon +Z entre deux points (longueur = distance)
function vlen(v) = sqrt(v*v);
module between(p1, p2) {
    v = p2 - p1; L = vlen(v);
    b = acos(max(-1, min(1, v[2]/L)));          // borné : l'arrondi donnait parfois NaN pour un segment vertical
    c = (abs(v[0]) < 1e-9 && abs(v[1]) < 1e-9) ? 0 : atan2(v[1], v[0]);
    translate(p1) rotate([0, b, c]) children();
}
// tube plein suivant une polyligne (raccords sphériques)
module pipe(pts, r, fn=24) {
    for (i=[0:len(pts)-2]) hull() {
        translate(pts[i]) sphere(r, $fn=fn);
        translate(pts[i+1]) sphere(r, $fn=fn);
    }
}
// tube cylindrique (sans sphères) entre deux points
module rod(p1, p2, r, fn=24) { between(p1, p2) cylinder(r=r, h=vlen(p2-p1), $fn=fn); }

// soufflet (accordéon) le long de +Z
module soufflet(r_base, r_top, h, plis=8, fn=fn_lo) {
    rotate_extrude($fn=fn) polygon(concat(
        [[0,0]],
        [for (i=[0:2*plis]) let(t=i/(2*plis), r=r_base+(r_top-r_base)*t) [ (i%2==0) ? r : r*0.82, t*h ]],
        [[0,h]]));
}

// ressort hélicoïdal : polyèdre balayé (rapide en CGAL)
function _ring(c, tdir, rw, sides) =
    let(n = [cos(atan2(c[1],c[0])), sin(atan2(c[1],c[0])), 0])
    [for (j=[0:sides-1]) let(a=360*j/sides) c + rw*cos(a)*n + rw*sin(a)*[0,0,1]];
module ressort(R, rw, turns, h, seg=28, sides=10) {
    N = floor(turns*seg);
    // extrémités rapprochées (spires jointives) : pas réduit sur 3/4 de tour à chaque bout
    function zf(t) = let(e=0.75/turns) (t<e) ? t*0.35 : (t>1-e) ? 1-(1-t)*0.35 : 0.35*e + (t-e)*(1-0.7*e)/(1-2*e);
    pts = [for (i=[0:N]) let(t=i/N, a=360*turns*t) each _ring([R*cos(a), R*sin(a), rw + (h-2*rw)*zf(t)], 0, rw, sides)];
    faces = concat(
        [for (i=[0:N-1], j=[0:sides-1]) [i*sides+j, i*sides+(j+1)%sides, (i+1)*sides+(j+1)%sides, (i+1)*sides+j]],
        [[for (j=[sides-1:-1:0]) j]],
        [[for (j=[0:sides-1]) N*sides+j]]);
    polyhedron(points=pts, faces=faces, convexity=10);
}

// ---------- coins de roue : repère local « disque » (axe de roue = +Z local, vers l'extérieur)
// local X -> avant, local Y -> bas (monde -Z), local Z -> extérieur
module coin(front=true, left=true) {
    x = front ? 0 : REAR_X;
    if (left)  translate([x,  HUB_Y, WR]) rotate([-90,0,0]) children();
    else       mirror([0,1,0]) translate([x, HUB_Y, WR]) rotate([-90,0,0]) children();
}
module quatre_coins(av=true, ar=true) {
    if (av) { coin(true, true) children(); coin(true, false) children(); }
    if (ar) { coin(false, true) children(); coin(false, false) children(); }
}
module deux_cotes() { children(); mirror([0,1,0]) children(); }
