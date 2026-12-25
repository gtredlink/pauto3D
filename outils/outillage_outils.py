"""Modules communs aux vues d'outillage d'atelier : boîtier en deux coques, gaine surmoulée, écran allumé, carte électronique,
bouton, câble galbé, pince crocodile, fiche, vis, pile, BNC, connecteur de diagnostic J1962.
Repère d'un outil posé à plat, face vers le haut : a = vers la droite, b = vers le fond de l'établi, c = vers le haut (mm).
Chaque fonction renvoie un maillage (points, triangles) ; poser() le place dans la scène (X vers le lecteur, Y à droite, Z en haut)."""
import os, pickle, subprocess, sys, tempfile
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import reunir, tube, compact, boite as pave
from freinage_formes import arrondi2, polygone, uni, oter, barre, boite, cyl
from suspension_ar_formes import base, bouge, rr2, sens, six, alleger
from filtres_outils import bague, courbe, feuille, tore, secteur
from emballages_outils import flacon, mouler, helice, CALME

# ================================================================ placement
def tourner(M, deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg)); return M[0] @ np.array([[c, s, 0], [-s, c, 0], [0, 0, 1]]), M[1]
def poser(M, a=0., b=0., c=0., deg=0.):
    """tourne de deg autour de la verticale, déplace, puis passe du repère de l'outil à celui de la scène"""
    P, T = tourner(M, deg); P = P + [a, b, c]; return np.c_[-P[:, 1], P[:, 0], P[:, 2]], T
def vers(da, db, dc): return [round(float(-db), 1), round(float(da), 1), round(float(dc), 1)]
def suivant(M, o, d, haut=(0, 0, 1)):
    """pose un maillage d'axe z le long de la direction d, origine en o"""
    d = np.array(d, float); d /= np.linalg.norm(d); h = np.array(haut, float)
    if abs(d @ h) > .95: h = np.array([0, 1., 0])
    u = np.cross(h, d); u /= np.linalg.norm(u); return base(M, o, u, np.cross(d, u), d)

# ================================================================ boîtiers
def prisme(p, d2, c0, c1, r): return arrondi2(d2, np.abs(p[:, 2] - (c0 + c1) / 2) - (c1 - c0) / 2, r)
def contour(W, L, r, galbe=0.):
    """plan d'un boîtier : rectangle arrondi, taille resserrée de galbe mm au milieu"""
    return lambda a, b: rr2(a, b, W / 2 - galbe * np.cos(np.clip(b / L, -.5, .5) * np.pi) ** 2, L / 2, r)
def boitier(plan, W, L, H, joint, trous=(), r=5., e=2., gaine=0., ouv=None, pas=1.5, err=.02, grip=.5, trous_dos=()):
    """deux coques creuses (dos, face) coupées au plan c = joint, et gaine souple facultative.
    trous : fonctions (a, b) -> distance, percées dans la face ; ouv : ouverture de la gaine sur la face.
    pas : maille du calcul, à garder sous e / 1,75, sinon la paroi se perce aux angles"""
    E = lambda p: prisme(p, plan(p[:, 0], p[:, 1]), 0, H, r); I = lambda p: E(p) + e; lo, hi = (-W / 2, -L / 2, 0), (W / 2, L / 2, H)
    def face(p):
        d = np.maximum(E(p), -I(p)); d = np.maximum(d, joint + .12 - p[:, 2])
        for t in trous: d = np.maximum(d, -np.maximum(t(p[:, 0], p[:, 1]), H - e - 3 - p[:, 2]))
        return d
    def dos(p):
        d = np.maximum(np.maximum(E(p), -I(p)), p[:, 2] - joint + .12)
        for t in trous_dos: d = np.maximum(d, -np.maximum(t(p[:, 0], p[:, 1]), p[:, 2] - e - 3))
        return d
    D = {"dos": mouler(dos, lo, (*hi[:2], joint), pas, err, 60), "face": mouler(face, (*lo[:2], joint), hi, pas, err, 60)}
    if gaine:
        g = gaine
        def G(p):
            s = grip * .5 * (1 - np.cos(p[:, 1] * 2 * np.pi / 7)) * (np.abs(p[:, 1]) < L * .28) * (np.abs(p[:, 2] - H / 2) < H * .28)
            d = np.maximum(arrondi2(E(p) - g + s, p[:, 2] - H - 2.2, .9), -(E(p) - .15))
            return oter(.8, d, np.maximum(ouv(p[:, 0], p[:, 1]), H * .5 - p[:, 2]))
        D["gaine"] = mouler(G, (-W / 2 - g, -L / 2 - g, -g), (W / 2 + g, L / 2 + g, H + g), pas, err, 60)
    return D
def fenetre(a0, a1, b0, b1, r=2.): return lambda a, b: rr2(a - (a0 + a1) / 2, b - (b0 + b1) / 2, (a1 - a0) / 2, (b1 - b0) / 2, r)
def rond(a0, b0, r): return lambda a, b: np.hypot(a - a0, b - b0) - r
def plaque(a0, a1, b0, b1, c0, c1, r=2., cg=.4, k=5):
    """plaque à coins arrondis et arêtes adoucies"""
    w, l = b1 - b0, a1 - a0; P, T = flacon(np.array([(c0, w - 2 * cg, l - 2 * cg, r, 0), (c0 + cg, w, l, r, 0), (c1 - cg, w, l, r, 0), (c1, w - 2 * cg, l - 2 * cg, r, 0)], float), k)
    return P + [(a0 + a1) / 2, (b0 + b1) / 2, 0], T

# ================================================================ écrans et marquages (plan horizontal à la cote c)
_T = os.path.expanduser("~/.cache/outillage_textes.pkl")
def lettres_plates(t):
    """dessus des lettres seul (capitale 1, centré) : quatre fois moins lourd qu'un texte en relief"""
    c = pickle.load(open(_T, "rb")) if os.path.exists(_T) else {}
    if t not in c:
        with tempfile.TemporaryDirectory() as d:
            open(d + "/t.scad", "w").write(f'linear_extrude(1) text("{t}", size=100, font="Liberation Sans Narrow:style=Bold", halign="center", $fn=4);')
            subprocess.run(CALME + ["openscad", "-o", d + "/t.stl", d + "/t.scad"], check=True, capture_output=True, timeout=120)
            V = np.array([[float(x) for x in l.split()[1:]] for l in open(d + "/t.stl") if l.strip().startswith("vertex")]).reshape(-1, 3, 3)
        V = V[(V[:, :, 2] > .5).all(1)]; u, i = np.unique(np.round(V.reshape(-1, 3), 2), axis=0, return_inverse=True); c[t] = (u / [100, 100, 1], i.reshape(-1, 3)); pickle.dump(c, open(_T, "wb"))
    return c[t]
def ecrit(t, h, a, b, c, ancre="c", large=None, e=.25):
    """texte de capitales h, pied à b ; ancre c, g (gauche) ou d (droite)"""
    P, T = lettres_plates(t); L = np.ptp(P[:, 0]); h = min(h, large / L) if large else h
    x = {"c": 0, "g": -P[:, 0].min(), "d": -P[:, 0].max()}[ancre]; return np.c_[(P[:, 0] + x) * h + a, P[:, 1] * h + b, c + P[:, 2] * e], T
def rect(a0, a1, b0, b1, c, e=.2): return pave(((a0 + a1) / 2, (b0 + b1) / 2, c + e / 2), (a1 - a0, b1 - b0, e))
def trait(P, l, c, e=.2): return feuille(np.array(P, float), -l / 2, l / 2, c, c + e)
def cadre(a0, a1, b0, b1, c, l=.5, e=.2): return reunir(rect(a0, a1, b0, b0 + l, c, e), rect(a0, a1, b1 - l, b1, c, e), rect(a0, a0 + l, b0 + l, b1 - l, c, e), rect(a1 - l, a1, b0 + l, b1 - l, c, e))

# ================================================================ électronique
def carte(a0, a1, b0, b1, c, graine=1, libre=(), n=22, haut=2.4):
    """carte équipée : (circuit, boîtiers noirs, blindages et métal, pistes) ; libre : zones (a0, a1, b0, b1) sans composant"""
    g = np.random.default_rng(graine); occ = [tuple(z) for z in libre]; N, M, O = [], [], []; W, L = a1 - a0, b1 - b0
    def place(w, l, essais=60):
        for _ in range(essais):
            a, b = g.uniform(a0 + 3 + w / 2, a1 - 3 - w / 2), g.uniform(b0 + 3 + l / 2, b1 - 3 - l / 2)
            if all(a + w / 2 + 1 < z[0] or a - w / 2 - 1 > z[1] or b + l / 2 + 1 < z[2] or b - l / 2 - 1 > z[3] for z in occ): occ.append((a - w / 2, a + w / 2, b - l / 2, b + l / 2)); return a, b
    z = c + 1.6; s = min(W, L)
    for w, l in ((s * .26, s * .26), (s * .2, s * .13)):
        q = place(w + 3, l + 3)
        if q:
            N.append(pave((*q, z + .75), (w, l, 1.3), .25))
            for k in np.arange(-w / 2 + 1, w / 2 - .5, 1.6):
                for t in (-1, 1): M.append(pave((q[0] + k, q[1] + t * (l / 2 + .55), z + .25), (.6, 1.3, .4)))
    q = place(s * .3, s * .24)
    if q: M.append(plaque(q[0] - s * .15, q[0] + s * .15, q[1] - s * .12, q[1] + s * .12, z, z + haut, 1, .3, 2))
    for i in range(n):
        w, l, h = [(3.2, 1.6, .9), (1.6, 3.2, .9), (4.4, 3.6, 1.4), (2, 1.2, .6)][i % 4]; q = place(w, l)
        if not q: continue
        N.append(pave((*q, z + h / 2), (w * .62, l, h)) if w > l else pave((*q, z + h / 2), (w, l * .62, h)))
        for t in (-1, 1): d = (t * w * .4, 0) if w > l else (0, t * l * .4); M.append(pave((q[0] + d[0], q[1] + d[1], z + h / 2), (w * .19, l * .98, h * .98) if w > l else (w * .98, l * .19, h * .98)))
    for i in range(9):
        b = b0 + L * (i + 1) / 10; a = g.uniform(a0 + 4, a0 + W * .4); e = g.uniform(a0 + W * .55, a1 - 4); d = g.uniform(-4, 4); d = np.clip(b + d, b0 + 3, b1 - 3) - b
        O.append(trait([(a, b), ((a + e) / 2, b), ((a + e) / 2 + abs(d), b + d), (e, b + d)], .5, c + 1.58, .08))
    return plaque(a0, a1, b0, b1, c, c + 1.6, 2.5, .15, 4), reunir(*N), reunir(*M), reunir(*O)
def vis(o, d, r=2.6, L=9.):
    """vis à empreinte cruciforme, tête du côté opposé à d"""
    t = bague([(0, 0), (r * .5, 0), (r * .5, L), (0, L)], r=.1, n=10, k=1); h = secteur([(0, -1.6), (r * .8, -1.6), (r, -1), (r, 0), (0, 0)], n=20); x = pave((0, 0, -1.62), (r * 1.1, .55, .25)); y = pave((0, 0, -1.62), (.55, r * 1.1, .25))
    return suivant(reunir(t, h), o, d), suivant(reunir(x, y), o, d)
def pile9v(a, b, c):
    """6LR61 couchée, bornes vers +b : (corps, bande, bornes)"""
    B = [suivant(bague([(0, 0), (3.6, 0), (3.6, 2), (2.6, 2.6), (0, 2.6)], r=.3, n=20, k=2), (a - 6.35, b + 22.6, c + 8.7), (0, 1, 0)), suivant(secteur([(0, 0), (3.4, 0), (4.4, 2.6), (3.4, 2.6), (2.8, .6), (0, .6)], n=6), (a + 6.35, b + 22.6, c + 8.7), (0, 1, 0))]
    return plaque(a - 13, a + 13, b - 22.5, b + 7, c, c + 17.4, 2.2, .8), plaque(a - 13, a + 13, b + 7.1, b + 22.5, c, c + 17.4, 2.2, .8), reunir(*B)
def fusible(o, d, L=38., r=5.1):
    """fusible à haut pouvoir de coupure : (corps céramique, calottes)"""
    c = lambda z0, z1, q: bague([(0, z0), (q, z0), (q, z1), (0, z1)], r=.5, n=26, k=2)
    return suivant(c(-L / 2 + 6, L / 2 - 6, r - .35), o, d), suivant(reunir(c(-L / 2, -L / 2 + 8, r), c(L / 2 - 8, L / 2, r)), o, d)
def bouton_rotatif(r=22., h=9.):
    """sélecteur : disque cranté à barrette de préhension, repère vers +b ; dessous à c = 0"""
    def f(p):
        a, b, c = p.T; q = np.hypot(a, b); t = np.arctan2(b, a); d = arrondi2(q - r + .5 * (1 + np.cos(30 * t)), np.abs(c - h * .28) - h * .28, 1.2)
        return uni(1.5, d, arrondi2(rr2(a, b, r * .2 + 1.2, r * .86, r * .2), np.abs(c - h / 2) - h / 2, 1.4))
    return mouler(f, (-r, -r, 0), (r, r, h), 1.1, .012, 30)

# ================================================================ câbles, fiches, pinces
def cable(C, r, n=12, m=70): K, _ = courbe(C, m); return sens(tube(K, r, n))
def passe_fil(o, d, r, L=22., k=5):
    """manchon anti-pliage annelé"""
    P = [(r * .98, 0), (r * 2, 0), (r * 2, 3)]
    for i in range(k): z = 3 + (L - 4) * i / k; q = r * (1.9 - .6 * i / k); P += [(q, z + .4), (q, z + (L - 4) / k * .55), (q * .78, z + (L - 4) / k * .62), (q * .78, z + (L - 4) / k * .95)]
    return suivant(bague(P + [(r * 1.25, L), (r * .98, L)], r=.3, n=24, k=2), o, d)
def pince_croco(L=90., w=22.):
    """pince crocodile couchée sur le côté : pivot à l'origine, mors vers +a. (deux demi-pinces embouties, poignées isolées, axe et ressort)"""
    s = L / 90; V = np.array([(-46, 11), (-46, 14), (-14, 12), (0, 12), (30, 9), (43, 4), (45, .25), (43, .25)]) * s; Z = []
    for i in range(9): x = 41 - 3.4 * i; Z += [(x * s, 1.9 * s), ((x - 1.7) * s, .25)]
    V = np.vstack([V, Z, [(8 * s, 0.4), (0, 3.5 * s), (-12 * s, 7 * s)]]); H = []; G = []
    def tole(p):
        a, b, c = p.T; q = polygone(a, b, V); d = arrondi2(q, np.abs(c) - w / 2, 1.1 * s); return np.maximum(d, -np.maximum(polygone(a, b + 1.5 * s, V), np.abs(c) - w / 2 + 1.3 * s))
    def poignee(p):
        a, b, c = p.T; q = polygone(a, b, V); st = .5 * s * (1 - np.cos(a * 2 * np.pi / (4.4 * s))) * (a < -20 * s); d = arrondi2(q - 2 * s + st, np.abs(c) - w / 2 - 1.8 * s, 1.6 * s)
        d = np.maximum(np.maximum(d, a + 9 * s), .3 - b); return np.maximum(d, -np.maximum(q - .12, np.abs(c) - w / 2 - .12))
    m = mouler(tole, (-47 * s, 0, -w / 2), (46 * s, 15 * s, w / 2), .95 * s, .012, 40); g = mouler(poignee, (-50 * s, 0, -w / 2 - 2), (-8 * s, 18 * s, w / 2 + 2), 1.1 * s, .015, 40)
    mir = lambda M: (M[0] * [1, -1, 1], M[1][:, ::-1]); ax = bague([(0, -w / 2 - 1), (3 * s, -w / 2 - 1), (3 * s, -w / 2 - .1), (1.8 * s, -w / 2), (1.8 * s, w / 2), (3 * s, w / 2 + .1), (3 * s, w / 2 + 1), (0, w / 2 + 1)], r=.3, n=20, k=2)
    k = 4; t = np.linspace(0, 1, 90); A = 2 * np.pi * k * t; re = tube(np.vstack([[(-22 * s, 5 * s, -w * .3)], np.c_[3.6 * s * np.cos(A + 2), 3.6 * s * np.sin(A + 2), (t - .5) * w * .55], [(-22 * s, -5 * s, w * .3)]]), .7 * s, 6)
    return {"haut": m, "bas": mir(m), "iso": reunir(g, mir(g)), "axe": reunir(ax, sens(re))}
def fiche_banane(droite=True):
    """fiche de sécurité à fourreau, axe z vers la prise ; (isolant, contact)"""
    return bague([(0, -34), (3.2, -34), (5, -30), (6.6, -14), (6.6, -2), (5.6, 0), (5.6, 20), (4.6, 20), (4.6, 1), (0, 1)], r=.8, n=24, k=2), bague([(0, 1.1), (2, 1.1), (2, 16), (1.2, 18), (0, 18)], r=.4, n=16, k=2)
def fiche_coudee():
    """fiche de sécurité coudée : fourreau vers -z (face d'appui à z = 0), sortie du câble vers -b"""
    c = suivant(bague([(0, 0), (5.6, 0), (6.4, 6), (5.6, 16), (3.6, 30), (0, 30)], r=1.5, n=24, k=3), (0, 0, 6.8), (0, -1, 0)); t = bague([(0, 13), (5, 13), (6.8, 11), (6.8, 1), (5.6, 0), (5.6, -19), (4.7, -19), (4.7, -1), (0, -1)], r=1, n=24, k=3)
    return reunir(t, c), bague([(0, -1.1), (2, -1.1), (2, -16), (1.2, -18), (0, -18)], r=.4, n=16, k=2)
def pointe_de_touche():
    """pointe de touche, pointe vers +z : (corps à garde, contact dont 4 mm au plus découverts)"""
    P = [(0, -92), (3, -92), (4.4, -88)]
    for z in range(-60, -14, 5): P += [(5.6, z), (5.6, z + 2.6), (4.8, z + 3), (4.8, z + 4.6)]
    return bague(P + [(5.2, -9), (5.2, -5), (9.5, -4), (9.5, -1.4), (5, 0), (4.2, 4), (2.2, 18), (2.2, 30), (0, 30)], r=.6, n=24, k=2), secteur([(0, 30.1), (1, 30.1), (1, 33), (0, 34)], n=14)
def bnc(L=14.):
    """embase BNC, base à z = 0, sortie vers +z : (métal, isolant)"""
    m = [bague([(0, 0), (7.2, 0), (7.2, 2), (4.9, 2.4), (4.9, L), (3.9, L), (3.9, 3), (0, 3)], r=.3, n=28, k=2)] + [suivant(bague([(0, 0), (1, 0), (1, 1.6), (0, 1.6)], r=.2, n=10, k=1), (0, 4.7 * s, 6), (0, s, 0)) for s in (-1, 1)]
    return reunir(*m), bague([(.9, 3.1), (2.4, 3.1), (2.4, L - 1), (.9, L - 1)], r=.2, n=18, k=1)

# ================================================================ connecteur de diagnostic SAE J1962 / ISO 15031-3, type A (12 V)
PAS, RANG = 4., 8.                     # pas des broches et écart des deux rangs (dessin de la prise, zone d'accès 48 x 25 mm)
def broche(n): return ((4.5 - n) * PAS, RANG / 2) if n <= 8 else ((12.5 - n) * PAS, -RANG / 2)     # vue côté broches de la fiche : 1 en haut à droite
def forme_d(x, z, j=0.):
    """contour en D : 35,6 mm côté broches 1 à 8, 31,4 mm côté 9 à 16, hauteur 13,5 mm ; j : jeu"""
    return polygone(x, z, [(-13.7, -4.75), (13.7, -4.75), (15.8, 4.75), (-15.8, 4.75)]) - 2 - j
def fiche_obd(prof=17.):
    """fiche mâle (outil), sortie vers -b, axe à c = 0 : (coque, 16 lames)"""
    def f(p):
        a, b, c = p.T; q = forme_d(a, c, 2.); d = arrondi2(q, np.abs(b + prof / 2) - prof / 2, .7); d = np.maximum(d, -np.maximum(forme_d(a, c, .35), b + 1.4))
        return np.minimum(d, arrondi2(rr2(a, c, 14.1, .75, .7), np.abs(b + prof / 2 - .5) - prof / 2 + 1, .2))
    B = [pave((*(broche(n)[0], -6.9), broche(n)[1]), (2.8, 13.6, .8), .2) for n in range(1, 17)]
    return mouler(f, (-21, -prof, -10), (21, 0, 10), .8, .006, 30), reunir(*B)
def prise_obd():
    """prise femelle du véhicule, face vers +b à b = 0, axe à c = 0 : (corps à 16 alvéoles, gorge et patte ; contacts)"""
    def f(p):
        a, b, c = p.T; d = arrondi2(forme_d(a, c), np.abs(b + 9) - 9, .5)
        d = np.maximum(d, -np.maximum(rr2(a, c, 14.5, .95, .9), -b - 14))
        for n in range(1, 17): u, v = broche(n); d = np.maximum(d, -np.maximum(rr2(a - u, c - v, 1.55, .8, .2), -b - 14.5))
        t = arrondi2(rr2(a, b + 25, 25, 5, 2), np.abs(c - 9) - 1.3, .5); t = np.maximum(t, 3.2 - np.hypot(np.abs(a) - 20.5, b + 25)); s = arrondi2(rr2(a, c, 16.4, 8, 3), np.abs(b + 25) - 7.3, .8)
        return uni(1, uni(.6, d, t), s)
    return mouler(f, (-25, -33, -9), (25, 0, 11), .8, .006, 30)

# ================================================================ pièces simples par OpenSCAD, modules de mousse (vue outillage_main)
def cad(txt, fn=40):
    """maillage d'un texte OpenSCAD, gardé en cache d'après son contenu"""
    import hashlib
    R = os.path.expanduser("~/.cache/outillage_cad"); os.makedirs(R, exist_ok=True); s = f"$fn={fn};\n{txt}"; f = os.path.join(R, hashlib.sha1(s.encode()).hexdigest() + ".pkl")
    if os.path.exists(f): return pickle.load(open(f, "rb"))
    with tempfile.TemporaryDirectory() as d:
        open(d + "/t.scad", "w").write(s); r = subprocess.run(CALME + ["openscad", "-o", d + "/t.stl", d + "/t.scad"], capture_output=True, text=True, timeout=300)
        if r.returncode: raise RuntimeError(r.stderr[-800:] + s[:600])
        V = np.array([[float(x) for x in l.split()[1:]] for l in open(d + "/t.stl") if l.strip().startswith("vertex")])
    u, i = np.unique(np.round(V, 3), axis=0, return_inverse=True); m = compact(u, i.reshape(-1, 3)); pickle.dump(m, open(f, "wb")); return m
def silhouettes(M, jeu=1.2, px=.4, tol=.45, prises=()):
    """contours pleins, vus de dessus, d'une liste de maillages agrandis de jeu mm ; prises : (a, b, rayon) des encoches de doigts"""
    from PIL import Image, ImageDraw, ImageFilter
    P = np.vstack([m[0][:, :2] for m in M] + [[[a - r, b - r], [a + r, b + r]] for a, b, r in prises]); lo = P.min(0) - jeu - 4 * px; n = np.ceil((P.max(0) + jeu + 4 * px - lo) / px).astype(int) + 1
    im = Image.new("L", tuple(int(x) for x in n), 0); d = ImageDraw.Draw(im); k = max(1, round(jeu / px))
    for p, t in M:
        for q in ((p[:, :2] - lo) / px)[t]: d.polygon([tuple(x) for x in q], fill=255, outline=255)
    im = im.filter(ImageFilter.MaxFilter(2 * k + 1)); d = ImageDraw.Draw(im)
    for a, b, r in prises: d.ellipse([(a - r - lo[0]) / px, (b - r - lo[1]) / px, (a + r - lo[0]) / px, (b + r - lo[1]) / px], fill=255)
    ImageDraw.floodfill(im, (0, 0), 128); A = np.array(im).T != 128; A = np.pad(A, 1); S = {}
    for (di, dj, e) in ((0, -1, lambda i, j: ((i, j), (i + 1, j))), (1, 0, lambda i, j: ((i + 1, j), (i + 1, j + 1))), (0, 1, lambda i, j: ((i + 1, j + 1), (i, j + 1))), (-1, 0, lambda i, j: ((i, j + 1), (i, j)))):
        for i, j in np.argwhere(A & ~np.roll(A, (-di, -dj), (0, 1))): a, b = e(int(i), int(j)); S.setdefault(a, []).append(b)
    def dp(C):
        if len(C) < 3: return C
        a, b = C[0], C[-1]; e = b - a; w = np.abs(e[0] * (C[:, 1] - a[1]) - e[1] * (C[:, 0] - a[0])) / max(np.hypot(*e), 1e-9); i = int(w.argmax()); return C[[0, -1]] if w[i] < tol else np.vstack([dp(C[:i + 1])[:-1], dp(C[i:])])
    B = []
    while S:
        a = next(iter(S)); L = [a]
        while S.get(L[-1]):
            b = S[L[-1]].pop()
            if not S[L[-1]]: del S[L[-1]]
            L.append(b)
        C = (np.array(L, float) - 1) * px + lo; h = len(C) // 2
        if len(C) > 12: B.append(np.vstack([dp(C[:h + 1])[:-1], dp(C[h:])[:-1]]))
    return B
def mousse(W, L, M, fond=10., h=20., jeu=1.2, prises=(), r=4.):
    """module de mousse à deux couleurs : (fond coloré, dessus découpé à la forme des outils)"""
    p = "".join("polygon([%s]);" % ",".join("[%.2f,%.2f]" % tuple(x) for x in B) for B in silhouettes(M, jeu, prises=prises)); re = f"offset({r})square([{W - 2 * r},{L - 2 * r}],center=true);"
    return cad(f"linear_extrude({fond}){re}"), cad(f"translate([0,0,{fond + .05}])linear_extrude({h - .05})difference(){{{re}{p}}}")
