"""Emballages d'atelier (vues « huiles_fluides », « produits_atelier ») : flacon tiré de sections, bidon moulé à poignée, col fileté,
bouchon cranté, bague d'inviolabilité, opercule, bec souple, étiquette épousant le corps, texte en relief, coupelle de fluide, aérosol.
Unités : mm. Repère d'un emballage : centre du fond à l'origine, face d'étiquette vers +X, largeur suivant Y, Z vers le haut.
Maillages (points, triangles). Une « peau » est une fonction (u, z) -> points, normales : u suit la largeur développée de la face avant."""
import hashlib, os, pickle, subprocess, sys, tempfile
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import reunir, tube, normales, compact
from freinage_formes import arrondi2, contourer, droit, oter, uni
from suspension_ar_formes import alleger, bouge, sens
from filtres_outils import bague, secteur, courbe
CALME = ["chrt", "--idle", "0", "nice", "-n", "19", "ionice", "-c3", "taskset", "-c", os.environ.get("COEURS", "4,5")]


def grille(P, m, tour=True, bouts=True):
    """rangs de m points reliés en tube ; bouts : fermés en éventail"""
    n = len(P) // m; T = []
    for i in range(n - 1):
        for j in range(m if tour else m - 1):
            k = (j + 1) % m; T += [[i * m + j, i * m + k, (i + 1) * m + k], [i * m + j, (i + 1) * m + k, (i + 1) * m + j]]
    if bouts:
        o = len(P); P = np.vstack([P, P[:m].mean(0), P[-m:].mean(0)]); b = (n - 1) * m
        for j in range(m): k = (j + 1) % m; T += [[o, k, j], [o + 1, b + j, b + k]]
    return P, np.array(T)


# ================================================================ corps
def rangs(S, n=6):
    """profil d'un flacon : lignes (z, largeur, profondeur, rayon d'angle, décalage en Y, congé vertical) ; congés adoucis"""
    S = [tuple(s) + (0,) * (6 - len(s)) for s in S]; A = np.array([s[:5] for s in S], float); R = [A[0]]
    for i in range(1, len(A) - 1):
        p = A[i]; a, b = A[i - 1] - p, A[i + 1] - p; la, lb = (np.hypot(v[0], max(abs(v[1]), abs(v[2])) / 2) for v in (a, b)); d = min(S[i][5], la * .49, lb * .49)
        if d <= 0: R.append(p); continue
        a, b = p + a / la * d, p + b / lb * d; R += [(1 - t) ** 2 * a + 2 * t * (1 - t) * p + t * t * b for t in np.linspace(0, 1, n)]
    return np.array(R + [A[-1]])


def flacon(R, k=12):
    """corps plein à sections en rectangle arrondi, d'après rangs()"""
    P = []
    for z, w, d, r, cy in R:
        r = min(r, w / 2 - .01, d / 2 - .01)
        for q, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
            t = np.radians(90 * q + np.linspace(0, 90, k)); P.append(np.c_[sx * (d / 2 - r) + r * np.cos(t), cy + sy * (w / 2 - r) + r * np.sin(t), np.full(k, z)])
    return sens(grille(np.vstack(P), 4 * k))


def peau_flacon(R):
    """peau de la face avant d'un flacon : u se développe autour des angles arrondis"""
    def peau(u, z):
        w, d, r, cy = (np.interp(z, R[:, 0], R[:, i]) for i in range(1, 5)); r = np.minimum(np.minimum(r, w / 2), d / 2); a = w / 2 - r
        t = np.maximum(np.abs(u) - a, 0) / np.maximum(r, .1); s = np.sign(u); y = np.where(np.abs(u) < a, np.abs(u), a + r * np.sin(t))
        return np.c_[d / 2 - r + r * np.cos(t), cy + s * y, z], np.c_[np.cos(t), s * np.sin(t), 0 * t]
    return peau


def mouler(f, lo, hi, pas=2., err=.055, lmax=40):
    """corps moulé décrit par une distance f(p) : maillage lisse et allégé"""
    P, T = droit(contourer(f, lo, hi, pas)); n = len(T); P, T = compact(*alleger(P, T, err, lmax)); print(f"   {n} -> {len(T)} triangles", flush=True); return P, T


def peau_moulee(f, x0=0., x1=140.):
    """peau de la face avant d'un corps moulé : point le plus avancé en X pour chaque (y, z)"""
    def avant(y, z):
        a, b = np.full(len(y), x0), np.full(len(y), x1)
        for _ in range(26): m = (a + b) / 2; s = f(np.c_[m, y, z]) < 0; a, b = np.where(s, m, a), np.where(s, b, m)
        return a
    def peau(u, z):
        x = avant(u, z); h = .6; N = np.c_[np.ones(len(u)), -(avant(u + h, z) - avant(u - h, z)) / 2 / h, -(avant(u, z + h) - avant(u, z - h)) / 2 / h]
        return np.c_[x, u, z], N / np.linalg.norm(N, axis=1, keepdims=True)
    return peau


def creux(M, e):
    """paroi d'épaisseur e : ajoute la face intérieure (corps translucide dont on voit le contenu)"""
    P, T = M; I = compact(*alleger(P - normales(P, T) * e, T, .22, 60)); return reunir(M, (I[0], I[1][:, ::-1]))


# ================================================================ col et fermeture (axe Z, dessus du col à z = h)
def helice(r, s, z0, pas, tours, n=26):
    t = np.linspace(0, 1, int(tours * n) + 1); a = 2 * np.pi * tours * t
    return sens(tube(np.c_[r * np.cos(a), r * np.sin(a), z0 + pas * tours * t], s * np.clip(np.minimum(t, 1 - t) * 12, .15, 1), 5))


def col(r, h, e=2., pas=4., tours=1.6, n=46):
    """col creux de rayon r, filet en hélice et collerette d'appui de la bague"""
    return reunir(bague([(r - e, -2), (r, -2), (r, 1.2), (r + 2, 2), (r + 2, 3.6), (r, 4.4), (r, h), (r - e, h)], r=.5, n=n, k=2), helice(r + .1, 1.05, h - 3 - pas * tours, pas, tours))


def bouchon(r, h, stries=48, e=2., creux_=.7, bombe=.8, n=None):
    """bouchon à visser creux, jupe crantée ; bas de la jupe à z = 0 ; r : rayon extérieur"""
    q = 3 * stries; m = lambda R, z, t: np.where((R > r - .3) & (z > 1.5) & (z < h - 3), R - creux_ * (.5 - .5 * np.cos(stries * t)) ** 2, R)
    P = [(r - e, 0), (r, 0), (r, 1.4), (r, 1.8), (r, h - 3.2), (r, h - 2.4), (r - .5, h - 1.2), (r - 1.9, h - .2), (r - 4, h), (r - 5, h - bombe), (0, h - bombe), (0, h - e - bombe), (r - e, h - e - bombe)]
    return secteur(P, n=n or q, mod=m)


def inviolable(r, h=4.5, ponts=12):
    """bague d'inviolabilité, avec les amorces des ponts rompus à l'ouverture"""
    from maillage import boite
    B = [bague([(r - 1.6, 0), (r, 0), (r, h), (r - 1.6, h)], r=.4, n=46, k=2)]
    for i in range(ponts):
        a = 2 * np.pi * i / ponts; P, T = boite((r - .8, 0, h + .35), (1, 1.3, .9)); c, s = np.cos(a), np.sin(a); B.append((P @ np.array([[c, s, 0], [-s, c, 0], [0, 0, 1]]), T))
    return reunir(*B)


def opercule(r, langue=9.):
    """opercule scellé sur le col : disque gaufré et languette couchée, dessous à z = 0"""
    D = secteur([(0, 0), (r, 0), (r + .2, .3), (r - .3, .55), (r - 2.2, .6), (r - 2.8, .3), (r * .5, .35), (0, .35)], n=40)
    C = np.array([(r - 2.6, 0, .35), (r - 3.6, 0, .75), (r - 3 - langue * .6, 0, 1.2), (r - 3 - langue, 0, 1.45)], float); w = [4, 4, 3.6, 2.2]; P = []
    for (x, _, z), b in zip(C, w): P += [(x, -b, z), (x, b, z), (x + .25, b, z + .35), (x + .25, -b, z + .35)]
    return reunir(D, sens(grille(np.array(P), 4)))


def bec_souple(r0, r1, L, plis=5):
    """bec conique souple : soufflet à la base, cône effilé percé"""
    ex = [(r0, 0)]
    for i in range(plis): z = 3 + i * 4.4; R = r0 + (r0 * .72 - r0) * i / plis; ex += [(R, z), (R + .2, z + 1), (R - 2, z + 2.2), (R - 2, z + 3.2)]
    z = 3 + plis * 4.4; ex += [(r0 * .7, z), (r1, L)]; C = np.array(ex); return bague(np.vstack([C, (C - [1.3, 0])[::-1]]), r=.8, n=36, k=2)


def flexible(C, r, pas=5., n=16):
    """tuyau annelé le long des points C"""
    K, s = courbe(C, 200); L = s[-1]; m = int(L / pas) * 4 + 1; K, s = courbe(C, m); R = r - 1.1 + 1.1 * np.cos(2 * np.pi * s / pas); R[[0, -1]] = r - 1
    return sens(tube(K, R, n))


# ================================================================ étiquettes
def etiquette(peau, w, z0, z1, r=5., e=.35, haut=True, bas=True, u0=0., nu=15, nz=5):
    """feuille à coins arrondis posée sur la peau ; haut / bas : arrondir ces coins (bandeau raccordé : non)"""
    t = np.radians(np.linspace(0, 90, 6)); b = [(z0 + r - r * np.cos(a), w / 2 - r + r * np.sin(a)) for a in t] if bas else [(z0, w / 2)]
    h = [(z1 - r + r * np.sin(a), w / 2 - r + r * np.cos(a)) for a in t] if haut else [(z1, w / 2)]
    ii = [(z, w / 2) for z in np.linspace(b[-1][0], h[0][0], nz + 2)[1:-1]]; L = b + ii + h; s = np.linspace(-1, 1, nu)
    U = np.concatenate([l * s for _, l in L]) + u0; Z = np.repeat([z for z, _ in L], nu); P, N = peau(U, Z); A, B = P + N * e, P - N * .05; q = len(L); T = []
    G = grille(A, nu, False, False)[1]; o = len(A); T = [*G, *(G[:, ::-1] + o)]
    tour = list(range(nu)) + [i * nu + nu - 1 for i in range(1, q)] + [(q - 1) * nu + j for j in range(nu - 2, -1, -1)] + [i * nu for i in range(q - 2, 0, -1)]
    for a, c in zip(tour, tour[1:] + tour[:1]): T += [[a, o + a, o + c], [a, o + c, c]]
    return sens((np.vstack([A, B]), np.array(T)))


_TXT = os.path.expanduser("~/.cache/emballages_textes.pkl")
def lettres(txt, police="Liberation Sans Narrow:style=Bold"):
    """texte plat de hauteur de capitale 1, centré (OpenSCAD, mis en cache)"""
    c = pickle.load(open(_TXT, "rb")) if os.path.exists(_TXT) else {}; k = hashlib.sha1((txt + police + '8').encode()).hexdigest()
    if k not in c:
        with tempfile.TemporaryDirectory() as d:
            open(d + "/t.scad", "w").write(f'linear_extrude(1) text("{txt}", size=100, font="{police}", halign="center", $fn=8);')
            subprocess.run(CALME + ["openscad", "-o", d + "/t.stl", d + "/t.scad"], check=True, capture_output=True, timeout=120)
            V = np.array([[float(x) for x in l.split()[1:]] for l in open(d + "/t.stl") if l.strip().startswith("vertex")])
        cap = 100.; u, inv = np.unique(np.round(V, 3), axis=0, return_inverse=True); c[k] = (u / [cap, cap, 1], inv.reshape(-1, 3)); pickle.dump(c, open(_TXT, "wb"))
    return c[k]


def quatre(P, T):
    """chaque triangle en quatre, par les milieux d'arêtes"""
    E = np.sort(np.vstack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1); u, i = np.unique(E, axis=0, return_inverse=True); a, b, c = i.reshape(3, -1) + len(P); x, y, z = T.T
    return np.vstack([P, P[u].mean(1)]), np.vstack([np.c_[x, a, c], np.c_[a, y, b], np.c_[c, b, z], np.c_[a, b, c]])


def ecrire_sur(peau, txt, h, z, u0=0., large=None, e=.35, relief=.3, fin=0):
    """texte sur une étiquette d'épaisseur e : capitales de hauteur h, pied à la cote z ; large : largeur à ne pas dépasser ;
    fin : découpages des triangles, pour de grandes lettres sur un petit rayon (sinon leurs faces plates passent sous l'étiquette)"""
    P, T = lettres(txt)
    for _ in range(fin): P, T = quatre(P, T)
    L = np.ptp(P[:, 0]); h2 = min(h, large / L) if large else h; Q, N = peau(P[:, 0] * h2 + u0, P[:, 1] * h2 + z + (h - h2) / 2)
    return sens((Q + N * (e - .15 + (relief + .15) * P[:, 2:3]), T))


def imprimer(peau, w, z0, z1, titre, lignes, part=.30, u0=0., r=5., utile=.86, pied=0., fins=()):
    """étiquette complète. titre : lignes du bandeau de couleur ; lignes : (texte, hauteur relative) de la zone claire.
    pied : hauteur laissée libre en bas de la zone claire (pictogrammes) ; fins : grandes lignes à découper finement. Renvoie (fond clair, couleur de famille, texte clair du titre, texte foncé)"""
    zb = z1 - (z1 - z0) * part; f = .045 * (z1 - z0); ut = w * utile
    fond = etiquette(peau, w, z0 + f, zb, r, haut=False, bas=False, u0=u0)
    coul = reunir(etiquette(peau, w, zb, z1, r, bas=False, u0=u0, nz=2), etiquette(peau, w, z0, z0 + f, min(r, f * .9), haut=False, u0=u0, nz=1))
    H = (z1 - zb) / (len(titre) * 1.45 + .75); clair = reunir(*[ecrire_sur(peau, t, H, z1 - H * (1.6 + 1.45 * i), u0, ut) for i, t in enumerate(titre)])
    tot = sum(k for _, k in lignes) + .42 * (len(lignes) + 1) * np.mean([k for _, k in lignes]); s = (zb - z0 - f - pied) / tot; g = .42 * s * np.mean([k for _, k in lignes]); z = zb; N = []
    for t, k in lignes: z -= g + k * s; N.append(ecrire_sur(peau, t, k * s, z, u0, ut, fin=1 if t in fins else 0))
    return fond, coul, clair, reunir(*N)


def forme(code):
    """contour plat quelconque (code OpenSCAD 2D), épaisseur 1, mis en cache avec les textes"""
    c = pickle.load(open(_TXT, "rb")) if os.path.exists(_TXT) else {}; k = hashlib.sha1(("2d" + code).encode()).hexdigest()
    if k not in c:
        with tempfile.TemporaryDirectory() as d:
            open(d + "/t.scad", "w").write(f"linear_extrude(1) {{ {code} }}"); subprocess.run(CALME + ["openscad", "-o", d + "/t.stl", d + "/t.scad"], check=True, capture_output=True, timeout=120)
            V = np.array([[float(x) for x in l.split()[1:]] for l in open(d + "/t.stl") if l.strip().startswith("vertex")])
        u, inv = np.unique(np.round(V, 4), axis=0, return_inverse=True); c[k] = (u, inv.reshape(-1, 3)); pickle.dump(c, open(_TXT, "wb"))
    return c[k]


# pictogrammes de danger du règlement CLP, dans un carré sur pointe de demi-diagonale 1
LOSANGE = "difference() { circle(1, $fn=4); circle(.80, $fn=4); }"
FLAMME = """union() { translate([-.40,-.47]) square([.80,.075]);
 difference() { polygon([[-.10,-.34],[-.24,-.30],[-.33,-.18],[-.34,-.04],[-.28,.10],[-.24,.02],[-.19,-.02],[-.20,.12],[-.14,.26],[-.02,.36],[.03,.50],[.10,.38],[.11,.24],[.07,.12],[.14,.17],[.18,.26],[.26,.14],[.24,.04],[.31,.09],[.34,-.06],[.30,-.20],[.20,-.31],[.08,-.34]]);
 polygon([[-.07,-.34],[-.15,-.24],[-.13,-.12],[-.08,-.17],[-.03,-.02],[.03,.02],[.03,-.08],[.09,-.02],[.13,-.14],[.13,-.26],[.05,-.34]]); } }"""
EXCLAMATION = "union() { polygon([[-.105,.48],[.105,.48],[.06,-.14],[-.06,-.14]]); translate([0,-.33]) circle(.10, $fn=16); }"


def pictogramme(peau, dessin, z, u0=0., d=10., e=.35, relief=.3):
    """losange rouge du règlement CLP centré en (u0, z), demi-diagonale d : (liseré rouge, dessin noir)"""
    R = []
    for c in (LOSANGE, dessin): P, T = forme(c); Q, N = peau(P[:, 0] * d + u0, P[:, 1] * d + z); R.append(sens((Q + N * (e - .15 + (relief + .15) * P[:, 2:3]), T)))
    return R


# ================================================================ tube souple, pâtes, grains
def rangs_tube(r, L, z0=0., n=12, plat=9.):
    """tube souple debout sur son bouchon : rond en bas (z0), écrasé puis replié en haut ; périmètre conservé"""
    S = [(z0, .9 * r, .9 * r, .45 * r, 0), (z0 + 5, 2 * r - 1, 2 * r - 1, r - .5, 0), (z0 + 6.5, 2 * r, 2 * r, r, 0)]
    for s in np.linspace(0, 1, n)[1:]: d = max(2 * r * (1 - s ** 1.7), 1.3); S.append((z0 + 6.5 + s * (L - plat - 6.5), np.pi * r - d * (np.pi / 2 - 1), d, d / 2, 0))
    w = S[-1][1]; return np.array(S + [(z0 + L - plat + .4, w, 2.6, 1.2, 0), (z0 + L - .6, w, 2.6, 1.2, 0), (z0 + L, w - 1, 1.8, .85, 0)], float)


def nappe(r, bas, haut, nr=14, nt=48, ri=0.):
    """matière de révolution au dessus libre : haut(rayon, angle) ; dessous plat à la cote bas"""
    a = np.arange(nt) * 2 * np.pi / nt; Q = [np.full(nt, max(ri, .02))] + [np.full(nt, q) for q in np.linspace(ri, r, nr + 1)[1:]]
    H = [np.c_[q * np.cos(a), q * np.sin(a), haut(q, a)] for q in Q]; P = np.vstack([np.c_[Q[0] * np.cos(a), Q[0] * np.sin(a), np.full(nt, bas)], np.c_[r * np.cos(a), r * np.sin(a), np.full(nt, bas)], *H[::-1]])
    return sens(grille(P, nt))


def noix(r, h, bras=2, creux_=.16):
    """noix de graisse ou de pâte déposée en tournant, pointe tirée"""
    return nappe(r, 0, lambda q, a: np.maximum(h * (1 - (q / r) ** 2) ** .8 * (1 + creux_ * np.cos(bras * a - q / r * 7) * np.minimum(q / r * 3, 1)) + h * .22 * np.exp(-(q / r / .13) ** 2), .15), 16, 48)


def grains(C, taille, graine=1, modeles=10):
    """granulés minéraux irréguliers posés aux points C"""
    from maillage import enveloppe
    g = np.random.default_rng(graine); M = []
    for _ in range(modeles): v = g.normal(size=(9, 3)); v /= np.linalg.norm(v, axis=1, keepdims=True); v = v * [1, .85, .7]; M.append((v, enveloppe(v)))
    B = []
    for c in np.asarray(C, float): P, T = M[g.integers(modeles)]; q, _ = np.linalg.qr(g.normal(size=(3, 3))); q *= np.sign(np.linalg.det(q)); B.append((P @ q * taille * g.uniform(.7, 1.2) / 2 + c, T))
    return reunir(*B)


# ================================================================ à côté des emballages
def coupelle(r=20., h=11.):
    """coupelle de verre et son fluide, fond à z = 0 : (verre, fluide)"""
    return bague([(0, 0), (r - 1.5, 0), (r, 2), (r, h), (r - 1.4, h), (r - 1.4, 2.6), (0, 2)], r=.6, n=30, k=2), bague([(0, 2.15), (r - 2.2, 2.15), (r - 1.6, 3), (r - 1.6, h * .66), (0, h * .66)], r=.3, n=30, k=2)


def aerosol(r=32.5, h=190.):
    """bombe aérosol : (corps serti, dôme et valve, diffuseur, capot) ; peau de l'étiquette : peau_flacon(rangs([(z0, 2r, 2r, r), (z1, 2r, 2r, r)]))"""
    corps = bague([(0, 3), (r - 6, 3), (r - 3, 0), (r + .8, 0), (r + .8, 3), (r, 4), (r, h), (r + .7, h + .6), (r + .7, h + 3), (r - 2, h + 3.6), (0, h + 3.6)], r=.7, n=96)
    dome = bague([(0, h + 3), (r - 2.5, h + 3), (r - 6, h + 13, 8), (15, h + 20, 3), (15.8, h + 20), (15.8, h + 24), (12, h + 24), (11, h + 21.5), (4, h + 21.5), (4, h + 27), (0, h + 27)], r=.8, n=80)
    dif = bague([(2, h + 25), (7, h + 25), (7, h + 34), (5.5, h + 39), (0, h + 37.5), (0, h + 28), (2, h + 28)], r=.8, n=48)
    capot = bague([(r - 1.6, h + 4), (r - .2, h + 4), (r - .6, h + 46), (r - 4, h + 52), (0, h + 52), (0, h + 50.4), (r - 5, h + 50.4), (r - 2.1, h + 45)], r=2, n=96)
    return corps, dome, dif, capot


def bombe(r, h, bas=False, plongeur=False):
    """bombe aérosol démontable, en creux : corps serti, décor laqué, dôme, valve (coupelle, corps de valve, tube plongeur), poussoir, gicleur, capuchon.
    Peau du décor : peau_flacon de rayon r + .25. bas : petit capuchon posé sur la valve au lieu du capuchon au diamètre du corps"""
    D = {"corps": bague([(0, 7), (r - 9, 5), (r - 4, 0), (r + .8, 0), (r + .8, 3), (r, 4), (r, h), (r + .7, h + .6), (r + .7, h + 3), (r - 1.2, h + 3.6), (r - 1.2, 9), (0, 9.5)], r=.7, n=72, k=2)}
    D["decor"] = bague([(r + .02, 5), (r + .25, 5.3), (r + .25, h - 1.3), (r + .02, h - 1)], r=0, n=72)
    D["dome"] = bague([(r - 1.35, h + .5), (r - 1.35, h + 3), (r - 6, h + 13, 8), (15, h + 20, 3), (15.8, h + 21), (15.8, h + 24), (13.2, h + 24.4), (12.8, h + 21), (r - 8, h + 11, 8), (r - 2.2, h + .5)], r=.8, n=64)
    D["valve"] = bague([(16, h + 21.8), (16.7, h + 21.8), (16.7, h + 25.3), (12.2, h + 25.3), (11.2, h + 20.6), (5.5, h + 20.6), (4.8, h + 24), (2.1, h + 24.6), (2.1, h + 31), (0, h + 31), (0, h + 19), (12.1, h + 19.2), (12.6, h + 24.7), (16, h + 24.7)], r=.5, n=48, k=2)
    B = [bague([(0, h + 18.9), (5.4, h + 18.9), (5.4, h + 9), (3, h + 7), (3, h + 1), (0, h + 1)], r=.5, n=28, k=2)]
    if plongeur: t = np.linspace(0, 1, 9); B.append(sens(tube(np.c_[r * .55 * t ** 2, 0 * t, h + 2 - t * (h - 13)], 1.9, 14)))
    D["plongeur"] = reunir(*B)
    def f(p):
        x, y, z = p.T; z = z - h; q = np.hypot(x, y); d = arrondi2(q - 8.2 + .06 * (z - 26), np.abs(z - 34) - 7.6, 1.2)
        d = uni(1.5, d, arrondi2(np.hypot(y, z - 36) - 3.2, np.abs(x - 5) - 4.2, .5)); d = oter(1, d, np.sqrt((x + 5) ** 2 + (y * .75) ** 2 + (z - 49.5) ** 2) - 10.6)
        return oter(.3, d, np.maximum(q - 2.5, z - 31.4), np.maximum(np.maximum(q - 6.6, 4 - q), z - 30))
    D["poussoir"] = mouler(f, (-10, -10, h + 25), (11, 10, h + 43), .8, .06, 20)
    D["gicleur"] = base_x(bague([(.6, 0), (1.9, 0), (1.9, 1), (.6, 1)], r=.2, n=20, k=2), (9.22, 0, h + 36))
    D["capuchon"] = bague([(20.6, h + 11.3), (21.8, h + 11.3), (21.4, h + 36), (15.5, h + 48, 5), (0, h + 49), (0, h + 47.6), (14.6, h + 46.6, 5), (20.2, h + 35.4)], r=1, n=60) if bas else \
        bague([(r - .4, h + 3.7), (r + .7, h + 3.7), (r + .3, h + 44, 3), (r - 4, h + 51, 5), (0, h + 52), (0, h + 50.6), (r - 4.6, h + 49.6, 5), (r - 1, h + 43, 3)], r=1.5, n=72)
    return D


def base_x(M, o):
    """tourne un maillage d'axe Z vers l'axe X, puis le pose en o"""
    P, T = M; return np.c_[P[:, 2], P[:, 1], -P[:, 0]] + np.asarray(o, float), T
