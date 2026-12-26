#!/usr/bin/env python3
"""Produits et matériel de peinture (vue « peinture_produits ») : écrit scad/peinture_produits_formes.scad et la géométrie (« geo ») du manifeste.

    COEURS=2,3 python3 outils/peinture_produits_formes.py             # pièces du cache comprises
    COEURS=2,3 python3 outils/peinture_produits_formes.py bombes      # refait seulement les ensembles dont le nom commence ainsi

Paillasse de laboratoire de peinture : plan à z = 0, gradin (dessus à GR), fond perforé ; objets à l'échelle 1, combinaison à l'échelle 1/3.
Étiquettes sans texte : bandeau de couleur, lignes grises, pictogrammes de danger. Bombe 2K : cartouche de durcisseur au fond de la bombe, percée par le bouton.
Repère d'un ensemble : a vers la droite, b vers le fond, c vers le haut (mm) ; pièces posées à c = 0."""
import json, os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module
from emballages_outils import *
from emballages_outils import base_x
from outillage_outils import *
from outillage_haute_tension_formes import miroir_a, courbe_plate, plat
from entretien_vehicule_formes import gachette
from vetements_protection_formes import etoffe, piece, polyd, sym, rectp, masque as v_masque, lunettes as v_lunettes, nitrile as v_nitrile
ICI = os.path.dirname(os.path.abspath(__file__)); TH = "peinture_produits"; RC = os.path.expanduser("~/.cache/" + TH); os.makedirs(RC, exist_ok=True)
O = (0, 0, 0); GR = 92.; FOND = 262.                                    # dessus du gradin, face du fond perforé
# place de chaque ensemble (a, b, c) monté, puis décalage à l'éclaté
LIEU = {"combinaison": ((-640, FOND + 4.2, 40), (0, 0, 0)), "gants": ((-680, 120, 0), (0, 0, 0)), "masque": ((-660, -95, 0), (0, -26, 0)), "lunettes": ((-483, 150, -2.9), (0, 0, 0)),
        "degraissant": ((-350, 40, 0), (0, 0, 0)), "chiffons": ((-470, -70, -.8), (0, -10, 0)), "tampon": ((-470, -205, 0), (0, -30, 0)),
        "disques": ((-292, -150, 0), (0, -30, 0)), "feutres": ((-214, 45, 0), (0, 0, 0)),
        "rubans": ((-58, 20, 0), (0, 0, 0)), "film": ((-62, -72, 0), (0, 0, 0)), "mousse_": ((-120, -205, -.4), (0, -30, 0)),
        "primaire": ((-337, 175, GR), (0, 0, 0)), "plastique": ((-222, 178, GR), (0, 0, 0)), "appret": ((-76, 168, GR), (0, 0, 0)), "base_eau": ((144, 178, GR), (0, 0, 0)),
        "vernis": ((345, 172, GR), (0, 0, 0)), "durcisseur": ((478, 180, GR), (0, 0, 0)), "diluant": ((610, 180, GR), (0, 0, 0)),
        "balance": ((150, 5, 0), (0, 0, 0)), "dosage": ((327, 20, 0), (0, 0, 0)), "nuancier": ((95, -205, 0), (0, -30, 0)), "plaquettes": ((290, -185, 0), (0, -30, 0)),
        "bombes": ((591, 25, 0), (0, 0, 0)), "retouche": ((525, -185, 0), (0, -30, 0)), "polir": ((705, -150, 0), (0, -30, 0)),
        "code": ((215, FOND + 1.5, 465), (0, 0, 0)), "paillasse": (O, O)}
def E(M): P, T = M; return np.c_[P[:, 1], -P[:, 0], P[:, 2]], T                      # repère emballage -> repère de l'outil
def debout(M): P, T = M; return np.c_[P[:, 0], -P[:, 2], P[:, 1]], T                 # décor à plat -> dressé, face vers le lecteur
def cylindre(r, h): return peau_flacon(rangs([(0, 2 * r, 2 * r, r), (h, 2 * r, 2 * r, r)]))
def ech(M, k): return M[0] * k, M[1]
def fin(M, e, l=60): return compact(*alleger(*compact(*M), e, l))
SANTE = """difference() { union() { translate([-.02,.33]) circle(.13, $fn=16); polygon([[-.09,.22],[.07,.22],[.30,.10],[.40,-.46],[-.42,-.46],[-.33,.10]]); }
 polygon([for (i=[0:11]) let(a=30*i, r=i%2==0?.24:.075) [r*cos(a)-.02, r*sin(a)-.10]]); }"""

# ================================================================ étiquettes sans texte
def marquer(F, pre, P, w, z0, z1, coul, pictos=(), dd=9., part=.36, lignes=3, r=4., e=O, l=None, mat="blanc"):
    nu = 25 if w > 150 else 17; zb = z1 - (z1 - z0) * part; R = [(F, pre + "fond", E(etiquette(P, w, z0, zb, r, haut=False, nu=nu, nz=1)), mat, e, l), (F, pre + "bande", E(etiquette(P, w, zb, z1, r, bas=False, nz=1, nu=nu)), coul, e, l)]
    h = (z1 - zb) * .2; B = [etiquette(P, w * .58, zb + (z1 - zb) * .5, zb + (z1 - zb) * .5 + h, h * .3, e=.8, nz=1), etiquette(P, w * .4, zb + (z1 - zb) * .2, zb + (z1 - zb) * .2 + h * .6, h * .2, e=.8, nz=1)]
    R.append((F, pre + "titre", E(reunir(*B)), "blanc", e, l)); bas = z0 + (2 * dd + 5 if pictos else 5); H = (zb - bas) / (lignes + .4)
    G = [etiquette(P, w * k, zb - H * (i + 1) + H * .2, zb - H * (i + 1) + H * .62, 1, e=.8, haut=False, bas=False, nu=13, nz=0) for i, k in zip(range(lignes), (.74, .66, .5, .7, .6))]; R.append((F, pre + "lignes", E(reunir(*G)), "ligne", e, l))
    D = [pictogramme(P, d, z0 + dd + 3, (i - (len(pictos) - 1) / 2) * 2.15 * dd, dd) for i, d in enumerate(pictos)]
    if D: R += [(F, pre + "danger", E(reunir(*[a for a, _ in D])), "danger", e, l), (F, pre + "dessin", E(reunir(*[b for _, b in D])), "encre", e, l)]
    return R

# ================================================================ pots, bidons
def boite_metal(F, pre, r, h, coul, liquide, nom, pictos, anse=False, leve=70., dd=9.):
    """pot métallique à couvercle embouti : corps creux, contenu, couvercle ; anse en fil"""
    c = bague([(0, 1.5), (r - 5, 1.5), (r - 3.5, 0), (r + .8, 0), (r + .8, 2.5), (r, 3.4), (r, 4.6), (r, 5.8), (r, h - 3), (r + 1.1, h - 2.4), (r + 1.1, h), (r - 9, h), (r - 9, h - 5), (r - 8.2, h - 5), (r - 8.2, h - 1.2), (r - 1.2, h - 1.2), (r - 1.2, 4), (0, 3)], r=.6, n=64, k=1)
    li = bague([(0, 3.4), (r - 1.6, 3.4), (r - 1.6, h * .8), (0, h * .8)], r=.2, n=48, k=1)
    co = bague([(0, h - 1.8), (r - 14, h - 1.8), (r - 12.5, h - 5.4), (r - 9.6, h - 5.4), (r - 9.3, h + .35), (r - 3, h + .35), (r - 3, h + 1.8), (r - 10, h + 1.8), (r - 11, h - 3.6), (r - 13, h - .4), (0, h - .4)], r=.5, n=64, k=1)
    R = [(F, pre + "corps", c, "fer", O, nom), (F, pre + "liquide", li, liquide, O, nom), (F, pre + "couvercle", co, "fer", (0, 0, leve), "Couvercle")]
    if anse:
        o = [suivant(bague([(0, 0), (7, 0), (6, 2.4), (0, 3)], r=.4, n=24, k=2), (s * (r + .05), 0, h * .72), (s, 0, 0)) for s in (-1, 1)]; t = np.radians(np.linspace(0, 180, 41)); q = r + 4.4
        w = np.c_[q * np.cos(t), -(q * .86) * np.sin(t) * .55 - 0, h * .72 - q * .86 * np.sin(t) * .83]; k = -np.sin(t) * 0; w[:, 1] -= 6 * np.sin(t); W = w.copy(); d = np.hypot(W[:, 0], W[:, 1]); g = np.maximum(r + 3.6, d); W[:, :2] *= (g / np.maximum(d, 1))[:, None]
        R += [(F, pre + "oeillets", reunir(*o), "fer", O, nom), (F, pre + "anse", sens(tube(W, 1.7, 8)), "acier", O, nom)]
    return R + marquer(F, pre, cylindre(r, h), r * 2.35, 9, h - 13, coul, pictos, dd, r=4, l=nom)
def bidon_metal(F, pre, w, d, h, coul, nom, pictos, bouchon_, leve=62., dd=9., liq="solvant"):
    """bidon métallique à section rectangulaire, col fileté et bouchon à visser"""
    S = [(0, w - 6, d - 6, 9), (1.5, w, d, 11), (h - 1.5, w, d, 11), (h, w - 4, d - 4, 10), (h, w - 16, d - 16, 9), (h - 2.4, w - 18, d - 18, 8)]; R0 = np.array([(*s, 0) for s in S], float); cy = -w * .26 if w > 130 else 0
    c = E(flacon(R0, 9)); ax = (cy, 0, h - 2.35); rc = 15.; n = bague([(0, 0), (rc - 2.4, 0), (rc - 2.4, 0.01), (rc + 4, 0), (rc + 3, 2.4), (rc - .8, 3.4), (rc - .8, 20), (rc - 2.2, 20), (rc - 2.2, 1.2), (0, 1.2)], r=.3, n=44, k=2)
    li = secteur([(0, 1.3), (rc - 2.5, 1.3), (rc - 2.5, 8), (0, 8)], n=36); b = bouchon(rc + 2.4, 20, 28)
    R = [(F, pre + "corps", c, "fer", O, nom), (F, pre + "col", bouge(n, ax), "fer", O, nom), (F, pre + "liquide", bouge(li, ax), liq, O, nom), (F, pre + "bouchon", bouge(b, (ax[0], 0, h + 1.5)), bouchon_, (0, 0, leve), "Bouchon")]
    if w > 130:
        A = np.array([(w * .02, 0, h - 2), (w * .04, 0, h + 14), (w * .12, 0, h + 23), (w * .28, 0, h + 23), (w * .36, 0, h + 14), (w * .38, 0, h - 2)]); R.append((F, pre + "poignee", courbe_plate(A, 16, 2.2), "acier", O, nom))
    return R + marquer(F, pre, peau_flacon(np.array([(0, w, d, 11, 0), (h, w, d, 11, 0)], float)), w - 18, 12, h - 16, coul, pictos, dd, l=nom)
def primaire(): return boite_metal("appret_primaire", "p_", 50, 122, "e_ocre", "ocre", "Primaire anticorrosion", (FLAMME, EXCLAMATION), leve=74)
def appret(): return boite_metal("appret_primaire", "a_", 82, 172, "e_gris", "appret", "Apprêt garnissant", (FLAMME, EXCLAMATION), anse=True, leve=86, dd=11)
def plastique(): return boite_metal("primaire_plastique", "", 46, 108, "e_vert", "incolore", "Primaire d'adhérence", (FLAMME, EXCLAMATION), leve=74, dd=8.5)
def vernis(): return boite_metal("vernis_durcisseur", "v_", 72, 158, "e_or", "vernis", "Vernis", (FLAMME, EXCLAMATION), anse=True, leve=86, dd=10.5)
def durcisseur(): return bidon_metal("vernis_durcisseur", "h_", 92, 62, 172, "e_rouge", "Durcisseur", (FLAMME, SANTE, EXCLAMATION), "rouge", dd=8.6)
def diluant(): return bidon_metal("vernis_durcisseur", "d_", 158, 96, 206, "e_bleu", "Diluant", (FLAMME, EXCLAMATION), "noir", dd=12)
def base_eau():
    """trois flacons de teintes de base, bec doseur et capuchon basculant ; fluide opaque visible au col"""
    F = "base_eau"; R = []; r, h = 36., 128.; S = [(0, 2 * r - 12, 2 * r - 12, r - 6), (0, 2 * r - 2, 2 * r - 2, r - 1, 0, 4), (6, 2 * r, 2 * r, r, 0, 5), (h, 2 * r, 2 * r, r, 0, 16), (h + 16, 46, 46, 23, 0, 8), (h + 20, 42, 42, 21)]
    c0 = flacon(rangs(S), 14); cl = col(20, 17, e=2.2, pas=4, tours=1.3); li = secteur([(0, -2.2), (17.6, -2.2), (17.6, 7), (0, 7)], n=40); bo = reunir(bouchon(24, 18, 24), bague([(0, 17.4), (13, 17.4), (12, 27, 3), (8.5, 29), (0, 29)], r=.8, n=40)); be = suivant(bague([(0, 0), (5, 0), (4, 12), (0, 12)], r=.5, n=20, k=2), (0, -11, 22.5), (0, -1, .25))
    for i, (n, m, l) in enumerate((("b1", "bleu", "Base bleue"), ("b2", "violet", "Base violette"), ("b3", "nacre", "Base blanche"))):
        d = ((i - 1) * 82., 0, 0); X = [(F, n + "_corps", c0, "plastique", O, l), (F, n + "_col", bouge(cl, (0, 0, h + 20)), "plastique", O, l), (F, n + "_liquide", bouge(li, (0, 0, h + 22.3)), m, O, l), (F, n + "_bouchon", bouge(reunir(bo, be), (0, 0, h + 23.6)), "noir", (0, 0, 60), "Bouchon doseur")]
        X += marquer(F, n + "_", cylindre(r, h), 66, 10, 116, m, (), part=.42, l=l); R += [(a, q, bouge(M, d), k, e, t) for a, q, M, k, e, t in X]
    return R

# ================================================================ nettoyage
def degraissant():
    F = "degraissant"; w, d, h = 90., 58., 152.; S = [(0, w - 20, d - 18, 10), (0, w - 4, d - 3, 16, 0, 4), (6, w, d, 18, 0, 5), (h, w, d, 18, 0, 26), (h + 34, 34, 32, 15, 0, 14), (h + 42, 25, 25, 12.4), (h + 60, 25, 25, 12.4)]; L = "Dégraissant en pulvérisateur"
    Z = rangs(S); R = [(F, "corps", E(flacon(Z, 9)), "plastique", O, L)]; C = {"tete": "blanc", "levier": "rouge", "buse": "rouge", "bague": "rouge"}
    for n, m in gachette().items(): R.append((F, n, E(bouge(m, (0, 0, h + 45))), C[n], (0, 0, 118), "Tête de pulvérisation"))
    q = np.array([(0, 0, h + 58), (0, 0, h), (0, 6, 40), (0, 14, 12)], float); R.append((F, "tube", E(sens(tube(courbe(q + [0, 0, 0], 24)[0], 2, 10))), "blanc", (0, 0, 118), "Tête de pulvérisation"))
    return R + marquer(F, "", peau_flacon(Z), w - 14, 13, h - 14, "e_bleu", (FLAMME, EXCLAMATION), 10, l=L)
def chiffons():
    F = "degraissant"; R = []; g = np.random.default_rng(4); L = "Chiffons d'essuyage non pelucheux"
    for i in range(4):
        x, y = g.uniform(-3, 3, 2); u = i * 1.7
        def f(p, u=u):
            a, b, c = p.T; z0 = .8 * np.sin(a / 23 + u) * np.sin(b / 19 + 1.3 * u) * (np.hypot(a / 70, b / 50) < 3); d = arrondi2(rr2(a, b, 74, 52, 6), np.abs(c - 6 - z0 * .5) - 5.2, 3.4); r = np.minimum(np.abs(c - 6 - z0 * .5 - 1.6), np.abs(c - 6 - z0 * .5 + 2)) - .5
            return np.maximum(d, -np.maximum(r, -(a + 70) * 1 if u % 2 < 1 else (b + 48)))
        R.append((F, f"chiffon_{i}", bouge(tourner(mouler(f, (-76, -54, -1), (76, 54, 13), 2., .1, 30), g.uniform(-3, 3)), (x, y, .45 + i * 12.4)), "bleu_clair" if i % 2 == 0 else "blanc", (0, 0, i * 16), L))
    return R
def tampon():
    """tampon collant : gaze enduite pliée, bords effrangés, ondulée"""
    F = "degraissant"; h = lambda a, b: 13 + 2.6 * np.sin(a / 9 + b / 21) + 1.8 * np.sin(b / 7 - a / 15) - 7 * np.clip((np.abs(a) - 38) / 24, 0, 1) ** 2
    def f(p): a, b, c = p.T; d = rr2(a + 2 * np.sin(b / 8), b + 2 * np.sin(a / 9), 57, 38, 7); return np.maximum(np.maximum(arrondi2(d, c - h(a, b), 4), -c), -np.maximum(np.abs(c - .5 * h(a, b)) - .55, -(b + 26)))
    return [(F, "tampon", mouler(f, (-62, -43, 0), (62, 43, 19), 2.2, .2, 30), "ambre", O, "Tampon collant")]

# ================================================================ abrasifs, masquage
def disques():
    """quatre disques à trous, du plus gros au plus fin grain"""
    F = "abrasifs_matage"; t = "".join(f"rotate({k*360/n+d})translate([{q},0])circle(4.6,$fn=12);" for n, q, d in ((8, 40, 0), (8, 62, 22)) for k in range(n)); D = cad(f"linear_extrude(1.1)difference(){{circle(75,$fn=72);circle(6,$fn=24);{t}}}"); v = cad(f"linear_extrude(.9)difference(){{circle(74.6,$fn=60);circle(6,$fn=24);{t}}}")
    R = []
    for i, m in enumerate(("abr_4", "abr_3", "abr_2", "abr_1")): o = ((i - 1.5) * 9, (i - 1.5) * 5, i * 2.35); R += [(F, f"disque_{i}", bouge(D, (o[0], o[1], o[2] + 1.05)), m, (0, 0, i * 34), "Disques abrasifs, du grain moyen au grain fin"), (F, f"velours_{i}", bouge(v, (o[0], o[1], o[2] + .1)), "blanc", (0, 0, i * 34), "Disques abrasifs, du grain moyen au grain fin")]
    return R[::-1]
def nattes(W, L, e, g):
    """natte de fibres non tissées : dessus et dessous irréguliers"""
    n, m = 24, 17; g = np.random.default_rng(g); u, v = np.linspace(-W / 2, W / 2, n), np.linspace(-L / 2, L / 2, m); A, B = np.meshgrid(u, v, indexing="ij"); I = np.arange(n * m).reshape(n, m); T = []
    A = A + g.uniform(-1, 1, A.shape); B = B + g.uniform(-1, 1, B.shape); hi, lo = e + g.uniform(-.9, .6, A.shape), g.uniform(.1, .9, A.shape); P = np.vstack([np.c_[A.ravel(), B.ravel(), z.ravel()] for z in (hi, lo)]); k = n * m
    for i in range(n - 1):
        for j in range(m - 1): a, b, c, d = I[i, j], I[i + 1, j], I[i + 1, j + 1], I[i, j + 1]; T += [[a, b, c], [a, c, d], [k + a, k + c, k + b], [k + a, k + d, k + c]]
    X = list(I[:, 0]) + list(I[-1, 1:]) + list(I[-2::-1, -1]) + list(I[0, -2:0:-1])
    for s, t in zip(X, X[1:] + X[:1]): T += [[s, k + s, k + t], [s, k + t, t]]
    return sens((P, np.array(T)))
def feutres():
    F = "abrasifs_matage"; L = "Feutres de matage, fin et très fin"
    return [(F, "feutre_1", bouge(tourner(nattes(150, 112, 9, 1), 4), (0, 0, 0)), "feutre_rouge", O, L), (F, "feutre_2", bouge(tourner(nattes(150, 112, 9, 2), -7), (4, 3, 9.9)), "feutre_gris", (0, 0, 46), L)]
def rouleau(r, w, ri, n=80):
    k = [(ri + 3, 0)] + [(q, .5 * (i % 2)) for i, q in enumerate(np.arange(ri + 7, r - 2, 4.5))] + [(r - .6, 0), (r, .6), (r, w - .6), (r - .6, w)]
    k += [(q, w - .5 * (i % 2)) for i, q in enumerate(np.arange(r - 4, ri + 6, -4.5))] + [(ri + 3, w)]; return secteur(k, n=n), bague([(ri, .3), (ri + 2.9, .3), (ri + 2.9, w - .3), (ri, w - .3)], r=.3, n=n, k=1)
def rubans():
    """rubans de masquage empilés : large, étroit, filet de séparation"""
    F = "masquage"; R = []; z = .05
    for i, (r, w, m, a, l) in enumerate(((58, 48, "crepe", 0, "Ruban de masquage"), (55, 24, "crepe", 3, "Ruban de masquage"), (50, 9, "filet", -4, "Ruban fin pour limite nette"))):
        A, B = rouleau(r, w, 36); R += [(F, f"ruban_{i}", bouge(A, (a, 0, z)), m, (0, 0, i * 36), l), (F, f"mandrin_{i}", bouge(B, (a, 0, z)), "carton", (0, 0, i * 36), l)]; z += w + .1
    return R
def film():
    """rouleau de film de masquage couché, nappe tirée vers le lecteur"""
    F = "masquage"; r = 29.; L = 235.; c = lambda M: (np.c_[M[0][:, 2] - L / 2, M[0][:, 0], M[0][:, 1] + r + .3], M[1])
    A, B = rouleau(r, L, 17, 64); t = np.radians(np.linspace(150, 262, 18)); q = [(r + .35) * np.array([np.cos(x), np.sin(x)]) for x in t]; C = np.vstack([q, [(-14, -28.7), (-36, -28.9), (-58, -27.9), (-78, -28.8)]]) + [0, r + .3]
    P, T = feuille(C, -.18, .18, -L / 2 + 1, L / 2 - 1); n = np.c_[P[:, 2], P[:, 0], P[:, 1]]; n[:, 2] = np.maximum(n[:, 2], .05)
    return [(F, "film", c(A), "film", O, "Film de masquage"), (F, "film_mandrin", c(B), "carton", O, "Film de masquage"), (F, "nappe", sens((n, T)), "film_clair", O, "Film de masquage")]
def mousse_():
    """boudin de mousse adhésive pour feuillures, enroulé ; extrémité libre"""
    k = 3.6; t = np.linspace(0, 1, 230); a = 2 * np.pi * k * t + .4; z = 7 + 13.6 * k * t; C = np.c_[46 * np.cos(a), 46 * np.sin(a), np.maximum(z - 13.6 * .0, 7)]
    s = np.clip(t * k, 0, 1); C[:, 2] = 6.7 + np.where(t * k < 1, 13.4 * s ** 3 * 1., 13.4 + 13.4 * (t * k - 1)); C[:, 2] = 6.7 + 13.45 * (k * t)
    b = np.linspace(0, 1, 26)[1:, None]; e = C[0]; tg = -(C[1] - C[0]); tg /= np.linalg.norm(tg); Q = e + tg * b * 62 + np.c_[-14 * b[:, 0] ** 2, -16 * b[:, 0] ** 2, 0 * b[:, 0]]; Q[:, 2] = 6.7
    return [("masquage", "boudin", sens(tube(np.vstack([Q[::-2], C[::2]]), 6.5, 10)), "mousse", O, "Mousse de feuillure")]

# ================================================================ mélange
def godet(r0=40., r1=50., h=118.):
    """godet translucide gradué : (paroi, graduations)"""
    e = 1.3; q = lambda z: r0 + (r1 - r0) * z / h; M = bague([(0, 1.2), (r0 - 3, 1.2), (r0 - 2, 0), (r0, 0), (r1, h - 3), (r1 + 3, h - 3), (r1 + 3, h - 1), (r1 - e, h), (r0 - e, 3), (0, 2.8)], r=.6, n=56, k=1)
    P = peau_flacon(np.array([(z, 2 * q(z), 2 * q(z), q(z), 0) for z in (0, h)], float)); G = []
    for u, pas, n in ((-26, 9, 10), (0, 12, 7), (26, 15, 6)):
        for i in range(n): G.append(etiquette(P, 13 if i % 2 else 18, 14 + i * pas, 15.2 + i * pas, 1, e=.3, u0=u, nu=4, nz=0, haut=False, bas=False))
    return M, E(reunir(*G))
def plein(z0, z1, r0=40., r1=50., h=118., e=1.55, creux_=0.): q = lambda z: r0 + (r1 - r0) * z / h - e; return bague([(0, z0), (q(z0), z0), (q(z1), z1), (0, z1 - creux_)], r=.1, n=60, k=1)
def balance():
    F = "melange"; L = "Balance de laboratoire"; w, d = 172., 205.
    b = mouler(lambda p: uni(6, arrondi2(rr2(p[:, 0], p[:, 1], w / 2, d / 2, 18), np.abs(p[:, 2] - 20) - 15, 5), arrondi2(rr2(p[:, 0], p[:, 1] - 84, 15, 9, 6), np.abs(p[:, 2] - 105) - 103 + 2, 3)), (-w / 2, -d / 2, 4), (w / 2, d / 2, 207), 2.4, .08, 60)
    pi = reunir(*[bouge(bague([(0, 0), (9, 0), (9, 5.6), (0, 5.6)], r=.6, n=20, k=2), (s * 66, t * 82, 0)) for s in (-1, 1) for t in (-1, 1)]); pl = bouge(bague([(0, -1.6), (30, -1.6), (30, 1), (66, 1), (68, 2.4), (68, 4.4), (65, 4.2), (0, 4.2)], r=.6, n=80, k=2), (0, -14, 36.4)); R = [(F, "plateau", pl, "inox", O, L), (F, "bati", b, "gris_clair", O, L), (F, "pieds", pi, "noir", O, L)]
    th = np.radians(62.); n = np.array([0, -np.sin(th), np.cos(th)]); v = np.array([0, np.cos(th), np.sin(th)]); o = np.array([0, 70., 226.]); B = lambda M: base(M, o, (1, 0, 0), v, n)          # l'écran regarde vers le lecteur et un peu vers le haut
    bo = B(mouler(lambda p: arrondi2(rr2(p[:, 0], p[:, 1], 74, 39, 9), np.abs(p[:, 2] + 9) - 9, 4), (-74, -39, -18), (74, 39, 0), 2., .06, 50)); ec = B(plaque(-62, 62, -8, 30, .05, .6, 3, .1)); tx = B(reunir(ecrit("186.5 g", 23, 54, 0, .62, "d", e=.2), rect(-54, 0, 25.6, 26.8, .62, .2)))
    to = B(reunir(*[plaque(x - 11, x + 11, -31, -16, .05, 1.8, 3, .3) for x in (-45, -15, 15, 45)])); R += [(F, "afficheur", bo, "gris_fonce", O, L), (F, "ecran", ec, "ecran", O, L), (F, "chiffres", tx, "chiffres", O, L), (F, "touches", to, "gris_clair", O, L)]
    M, G = godet(); q = lambda m: bouge(m, (0, -14, 40.7)); L = "Godet gradué : teinte pesée"; e = (0, 0, 60)
    return R + [(F, "godet_t", q(M), "godet", e, L), (F, "grad_t", q(G), "encre", e, L), (F, "teinte", q(plein(3.2, 62)), "bleu", e, L)]
def dosage():
    """vernis et durcisseur dosés à la réglette (2 volumes pour 1), filtre-cône posé dans un second godet"""
    F = "melange"; M, G = godet(); L = "Godet gradué : vernis et durcisseur"; R = [(F, "godet_v", M, "godet", O, L), (F, "grad_v", G, "encre", O, L), (F, "vernis", plein(3.2, 52), "vernis", O, L), (F, "durc", plein(52.05, 77), "durcisseur", O, L)]
    g = lambda M: base(M, (9, 11, 5.2), (1, 0, 0), (0, .10, .995), (0, -.995, .10)); C = reunir(*[rect(a - .3, a + .3, 14, 236, 1.65, .15) for a in (-5.5, 5.5)], *[rect(x, x + (9 if i % 2 else 6.4), 18 + i * p, 18.9 + i * p, 1.65, .15) for x, p in ((-15.5, 10), (-4.6, 13), (6.4, 17)) for i in range(int(210 / p))])
    tx = reunir(*[ecrit(t, 6.4, a, 243, 1.65, large=9.4, e=.15) for t, a in (("2:1", -10.6), ("4:1", 0), ("5:1", 10.6))]); e = (0, 0, 205); L = "Réglette de mélange"; R += [(F, "reglette", g(plaque(-17, 17, 0, 258, 0, 1.6, 4, .3)), "alu", e, L), (F, "reglette_traits", g(reunir(C, tx)), "encre", e, L)]
    d = (116, 0, 0); L = "Filtre-cône"; zc = 60.; R += [(F, "godet_f", bouge(M, d), "godet", O, "Godet gradué vide"), (F, "grad_f", bouge(G, d), "encre", O, "Godet gradué vide")]
    K = lambda z: 11 + (z - 0) * .56; H = 104.; pa = bague([(K(26), 26), (K(H), H), (K(H) - 1, H), (K(26) - 1, 26)], r=.1, n=72, k=1); to = bague([(3, 12.2), (K(26) - 1.1, 26), (K(26) - 1.1, 34), (K(26) - 1.9, 34), (K(26) - 1.9, 26.4), (3, 13)], r=.1, n=48, k=1); pl = [sens(tube(np.array([[(K(z) + .3) * np.cos(x), (K(z) + .3) * np.sin(x), z] for z in (28, H - 1)]), .5, 5)) for x in np.radians((40, 41.5))]; o = (d[0], 0, zc - 1.3)
    return R + [(F, "filtre", bouge(reunir(pa, *pl), o), "papier", (0, 0, 96), L), (F, "tamis", bouge(to, o), "tamis", (0, 0, 96), L)]

# ================================================================ teinte
TEINTES = ("bleu", "bleu_v", "bleu_g", "violet", "nacre", "rouge_t", "argent")
def nuancier():
    """éventail de lames percées : chaque lame porte cinq pastilles"""
    F = "nuancier"; n = 13; L = np.linspace(58, -58, n); B, C = [], {k: [] for k in TEINTES}; lame = cad("linear_extrude(.7)difference(){translate([0,72])offset(4)square([32,156],center=true);circle(2.6,$fn=20);}"); o = (0, -52, .1)
    for i, x in enumerate(L):
        z = i * .85; q = lambda M: bouge(tourner(bouge(M, (0, 0, z)), x), o); B.append(q(lame))
        for j in range(5): C[TEINTES[(i + (j // 2)) % 7]].append(q(plaque(-16.5, 16.5, 24 + j * 25.4, 46 + j * 25.4, .72, .84, 1.5, .02, 3)))
    ri = bouge(reunir(bague([(0, 0), (2.4, 0), (2.4, n * .85), (4.6, n * .85), (4, n * .85 + 1.8), (0, n * .85 + 2)], r=.2, n=24, k=1)), o); l = "Nuancier"
    return [(F, "lames", reunir(*B), "blanc", O, l)] + [(F, "past_" + k, reunir(*M), k, O, l) for k, M in C.items() if M] + [(F, "rivet", ri, "acier", O, l)]
def plaquettes():
    """plaquettes de contrôle peintes, bandes de contraste ; trois variantes proches de la même teinte"""
    F = "nuancier"; R = []; l = "Plaquettes de contrôle : variantes d'une même teinte"
    for i, m in enumerate(("bleu", "bleu_v", "bleu_g")):
        o = ((i - 1) * 37, (i - 1) * 6, .1 + i * 1.5); e = ((i - 1) * 27, 0, 0); q = lambda M: bouge(tourner(M, 0), o)
        R += [(F, f"plq_{i}", q(cad("linear_extrude(1.2)difference(){offset(4)square([62,124],center=true);translate([0,57])circle(3,$fn=20);}")), "blanc", e, l), (F, f"plq_t{i}", q(plaque(-33, 33, -64, 30, 1.21, 1.45, 3, .04)), m, e, l), (F, f"plq_n{i}", q(reunir(*[rect(-33 + k * 13.2, -33 + (k + 1) * 13.2, 32, 45, 1.21, .15) for k in (0, 2, 4)])), "encre", e, l)]
    return R
def code():
    """panneau accroché au fond : emplacements usuels de l'étiquette du code couleur, et étiquette type"""
    F = "code_couleur"; W, H = 520., 216.; L = "Panneau : où lire le code couleur"; f = [(F, "panneau", plaque(-W / 2, W / 2, -H / 2, H / 2, .6, 6, 10, .8), "panneau", O, L)]; z = 6.05; ox, oy = -95., -30.
    ca = cad("""linear_extrude(.5) difference() { union() { polygon([for (p=[[-138,8],[-140,34],[-134,48],[-104,54],[-84,56],[-54,82],[-38,88],[30,88],[52,82],[86,58],[118,52],[134,44],[139,30],[138,10],[132,6],[-132,6]]) p]); }
 for (x=[-86,88]) translate([x,6]) circle(24,$fn=48); }"""); vi = cad("linear_extrude(.4) { polygon([[-72,58],[-49,79],[-36,83],[-14,83],[-14,58]]); polygon([[-8,58],[-8,83],[28,83],[47,78],[70,58]]); }"); ro = cad("linear_extrude(.5) for (x=[-86,88]) translate([x,6]) difference() { circle(20,$fn=48); circle(12,$fn=40); }")
    q = lambda M, k=0.: bouge(M, (ox, oy, z + k)); po = cad("linear_extrude(.3) { translate([-11.6,8]) square([1.6,50]); translate([-62,24]) square([1.4,33]); translate([-94,52]) square([26,1.2]); translate([52,30]) square([1.4,26]); translate([28,47]) square([12,3]); translate([-52,47]) square([12,3]); }")
    X = [(-11, 44), (108, 36), (-108, 40), (-62, 60)]          # montant, coffre, compartiment moteur, tablier (avant à gauche)
    pt = reunir(*[bouge(secteur([(0, 0), (11, 0), (11, .8), (0, .8)], n=32), (ox + x, oy + y, z + .75)) for x, y in X]); nu = reunir(*[bouge(ecrit(str(i + 1), 13, 0, -6.5, 0, e=.2), (ox + x, oy + y, z + 1.6)) for i, (x, y) in enumerate(X)])
    ti = ecrit("OÙ LIRE LE CODE COULEUR", 15, -240, 78, z, "g", 290); le = [ecrit(t, 9.4, x, y, z, "g") for t, x, y in (("1  Montant de porte", -240, -72), ("2  Coffre", -240, -92), ("3  Compartiment moteur", -88, -72), ("4  Tablier", -88, -92))]
    et = plaque(82, 246, -92, 92, z, z + .8, 6, .1); y0 = z + .85; g = np.random.default_rng(8); G = [rect(96, 96 + w, y, y + 6, y0) for w, y in ((104, 68), (76, 55), (118, 42), (60, -52), (92, -65), (84, -78))]; x = 176.
    while x < 232: w = g.choice([1.2, 2, 3]); G.append(rect(x, x + w, -44, -26, y0)); x += w + g.choice([1.4, 2.2])
    cc = cadre(94, 234, -16, 28, y0, 3., .3); cx = ecrit("COULEUR  B2X", 17, 164, -3, y0, large=122)
    return [(a, n, debout(m), k, e, l) for a, n, m, k, e, l in f + [(F, "caisse", q(ca), "gris_panneau", O, L), (F, "vitres", q(vi, .55), "vitre_panneau", O, L), (F, "roues", q(ro), "encre", O, L), (F, "traits", q(po, .55), "ligne", O, L), (F, "points", pt, "danger", O, L), (F, "numeros", nu, "blanc", O, L), (F, "textes", reunir(ti, *le, cx), "encre", O, L), (F, "etiquette", et, "blanc", O, L), (F, "etiquette_lignes", reunir(*G), "ligne", O, L), (F, "cadre", cc, "danger", O, L)]]

# ================================================================ bombes, retouche, polissage
def bombes():
    """bombe 1K à gauche ; bombe 2K à droite : cartouche de durcisseur sertie au fond, aiguille poussée par le bouton rouge, sous-bouchon"""
    F = "bombes"; r, h = 29., 142.; R = []; L = "Bombe 1K"; D = {n: fin(m, .004) if len(m[1]) > 2000 else m for n, m in bombe(r, h).items()}; D.pop("plongeur"); M = dict(corps="fer", decor="e_bleu", dome="fer", valve="acier", poussoir="blanc", gicleur="noir", capuchon="bleu")
    X = {"poussoir": (0, 0, 36), "gicleur": (0, 0, 36), "capuchon": (0, 0, 88)}; N = {"poussoir": "Diffuseur", "gicleur": "Diffuseur", "capuchon": "Capuchon"}
    for n, m in D.items(): R.append((F, "k1_" + n, bouge(E(m), (-48, 0, 0)), M[n], X.get(n, O), N.get(n, L)))
    R += [(a, n, bouge(m, (-48, 0, 0)), k, e, l) for a, n, m, k, e, l in marquer(F, "k1_", cylindre(r + .38, h), 62, 18, h - 10, "e_bleu", (FLAMME, EXCLAMATION), 9, l=L)]
    L = "Bombe 2K"; d = (48, 0, 11.1); u = 172.; e = (0, 0, u); D = {n: fin(m, .004) if len(m[1]) > 2000 else m for n, m in bombe(r, h, plongeur=True).items()}; M.update(decor="e_or", capuchon="rouge"); q = lambda m: bouge(m, d)
    D["corps"] = bague([(15.6, 7), (r - 9, 5), (r - 4, 0), (r + .8, 0), (r + .8, 3), (r, 4), (r, h), (r + .7, h + .6), (r + .7, h + 3), (r - 1.2, h + 3.6), (r - 1.2, 9), (15.6, 9.5)], r=.6, n=60, k=1)
    t = np.linspace(0, 1, 13); D["plongeur"] = reunir(bague([(0, h + 18.9), (5.4, h + 18.9), (5.4, h + 9), (3, h + 7), (3, h + 1), (0, h + 1)], r=.5, n=28, k=2), sens(tube(np.c_[-21.5 * np.sin(np.clip(t * 1.6, 0, 1) * np.pi / 2) ** 2, 0 * t, h + 2 - t * (h - 13)], 1.9, 12)))
    for n, m in D.items(): R.append((F, "k2_" + n, q(E(m)), M.get(n, "blanc"), (0, 0, u + X.get(n, O)[2]), N.get(n, L)))
    R += [(a, n, q(m), k, e, l) for a, n, m, k, _, l in marquer(F, "k2_", cylindre(r + .38, h), 62, 18, h - 10, "e_or", (FLAMME, SANTE, EXCLAMATION), 8.4, l=L)]
    e = (0, 0, 74); l = "Cartouche de durcisseur et aiguille"; am = bague([(0, 78), (6, 76.5, 3), (10.6, 70, 4), (11, 62), (11, 9.7), (9.9, 9.7), (9.9, 62), (5, 75, 3), (0, 76.6)], r=.6, n=32, k=1); cu = bague([(2.4, 6.6), (12, 6.6), (12, 5), (15.4, 5), (15.4, 9.4), (2.4, 9.4)], r=.4, n=40, k=1); li = bague([(4.4, 10), (9.7, 10), (9.7, 58), (4.4, 58)], r=.2, n=40, k=1)
    fo = bague([(2.4, 9.5), (4.2, 9.5), (4.2, 46), (2.4, 46)], r=.2, n=28, k=1); ai = bague([(0, 8), (2.2, 8), (2.2, 60), (0, 69)], r=.2, n=20, k=1)
    R += [(F, "k2_ampoule", q(am), "verre", e, l), (F, "k2_durcisseur", q(li), "durcisseur", e, l), (F, "k2_coupelle", q(reunir(cu, fo)), "blanc", e, l), (F, "k2_aiguille", q(ai), "acier", e, l)]
    bt = bague([(0, -5.4), (13, -5.4), (14, -3.6), (14, -2), (3, -2), (2.1, -1), (2.1, 7.6), (0, 7.6)], r=.4, n=32, k=1); sb = bague([(0, -11), (r + 1.5, -11), (r + 2.4, -9.8), (r + 2.4, 2.6), (r + 1, 2.6), (r + 1, -.1), (r - 4, -.1), (r - 4, -9.4), (0, -9.4)], r=.6, n=60, k=1)
    return R + [(F, "k2_bouton", q(bt), "rouge", (0, 0, 30), "Bouton d'activation"), (F, "k2_sous", q(sb), "noir", O, "Sous-bouchon")]
def retouche():
    """flacons de couleur et de vernis à pinceau dans le bouchon, et stylo à pointe"""
    F = "retouche"; R = []
    for i, (m, x, l) in enumerate((("bleu", -56, "Flacon de couleur"), ("vernis", -14, "Flacon de vernis"))):
        c = bague([(0, 1), (12, 1), (13, 0), (15, 0), (16, 1.4), (16, 42), (14, 48, 3), (8.6, 51, 2), (8.6, 62), (6.8, 62), (6.8, 50), (12.4, 46.4, 3), (14.6, 41), (14.6, 3), (0, 3)], r=.5, n=40, k=1); li = bague([(0, 3.3), (14.4, 3.3), (14.4, 36), (0, 36)], r=.2, n=40, k=1)
        b = secteur([(8.8, 53), (10.6, 53), (10.6, 54), (9.4, 96), (8, 98), (0, 98), (0, 62.6), (8.8, 62.6)], n=72, mod=lambda q, z, t: np.where((q > 9) & (z > 53.5), q - .35 * (.5 - .5 * np.cos(18 * t)), q)); ti = bague([(0, 62.8), (4, 62.8), (4, 58), (1.7, 57), (1.7, 24), (0, 24)], r=.3, n=20, k=2); po = secteur([(0, 9), (.7, 10), (2.4, 17), (2, 24.4), (0, 24.4)], n=16)
        n = f"f{i}_"; e = (0, 0, 74); R += [(F, n + "corps", c, "verre", O, l), (F, n + "liquide", li, m, O, l), (F, n + "bouchon", b, "noir", e, "Bouchon à pinceau"), (F, n + "tige", ti, "blanc", e, "Bouchon à pinceau"), (F, n + "poils", po, "poils", e, "Bouchon à pinceau")]
        R[-5:] = [(a, q, bouge(M, (x, 12, 0)), k, e_, t) for a, q, M, k, e_, t in R[-5:]]
    l = "Stylo de retouche"; A = lambda M: suivant(M, (-72, -34, 8.6), (1, 0, 0)); co = bague([(0, 0), (6.4, 0), (7.4, 1.4), (7.4, 86), (5.6, 88), (5.6, 100), (3, 104), (0, 104)], r=.5, n=30, k=1); an = bague([(7.45, 60), (7.7, 60), (7.7, 80), (7.45, 80)], r=0, n=36); pt = bague([(0, 104.1), (1.5, 104.1), (1.2, 109), (0, 110)], r=.2, n=16, k=2); ca = bague([(5.8, 88.3), (8.4, 88.3), (8.4, 126), (7, 128), (0, 128), (0, 124), (5.8, 122)], r=.5, n=30, k=1)
    return R + [(F, "stylo", A(co), "blanc", O, l), (F, "stylo_teinte", A(an), "bleu", O, l), (F, "stylo_pointe", A(pt), "acier", O, l), (F, "stylo_capuchon", A(ca), "bleu", (46, 0, 0), "Capuchon du stylo")]
def polir():
    F = "pate_polir"; w, d, h = 74., 46., 138.; S = [(0, w - 20, d - 16, 10), (0, w - 4, d - 3, 18, 0, 4), (6, w, d, 21, 0, 6), (h, w - 4, d - 2, 20, 0, 22), (h + 20, 40, 34, 16, 0, 8), (h + 26, 36, 34, 16.5), (h + 28, 36, 34, 16.5)]; Z = rangs(S); L = "Pâte à polir"
    ne = bague([(0, 0), (12, 0), (12, 12), (5, 13), (4.4, 24), (2.4, 24), (2.4, 14), (0, 13)], r=.4, n=30, k=1); b = secteur([(12.3, 0), (17, 0), (17, 1), (13, 34), (10, 37), (0, 37), (0, 34.6), (8.6, 34.4), (12.3, 14)], n=72, mod=lambda q, z, t: np.where((q > 12.5) & (z > .5) & (z < 33), q - .4 * (.5 - .5 * np.cos(24 * t)), q)); R = [(F, "corps", E(flacon(Z, 9)), "gris_clair", O, L), (F, "bec", bouge(ne, (0, 0, h + 28)), "gris_clair", O, L), (F, "bouchon", bouge(b, (0, 0, h + 28.1)), "noir", (0, 0, 58), "Bouchon")]
    R += marquer(F, "", peau_flacon(Z), w - 14, 14, h - 12, "e_violet", (), l=L); pa = bouge(bague([(0, 0), (35, 0), (37, 4), (37, 18), (34, 22), (0, 22)], r=3, n=60), (0, -84, .1)); no = bouge(noix(13, 8), (0, -84, 22.2)); return R + [(F, "tampon", pa, "mousse_o", O, "Tampon de mousse"), (F, "noix", no, "pate", O, L)]

# ================================================================ protection du peintre
def combinaison():
    """combinaison à capuche, à l'échelle 1/3, pendue au fond ; dessinée à plat : b = hauteur"""
    F = "protection_peintre"; L = "Combinaison à capuche"; co = [(-74, 212), (74, 212), (82, 330), (88, 420), (46, 446), (-46, 446), (-88, 420), (-82, 330)]; ma = [(84, 420), (100, 408), (152, 232), (128, 222), (76, 356)]; ja = [(4, 214), (76, 236), (72, 120), (64, 6), (22, 6), (12, 120)]
    f, H = etoffe([lambda p: polyd(p, co, 6), lambda p: polyd(p, ma, 5), lambda p: polyd(p, sym(ma), 5), lambda p: polyd(p, ja, 4), lambda p: polyd(p, sym(ja), 4), lambda p: np.hypot(p[:, 0] / 45, (p[:, 1] - 480) / 52) * 45 - 45], 15, 1.5, 5.)
    ou = lambda p: (np.hypot(p[:, 0] / 25, (p[:, 1] - 484) / 32) - 1) * 25; C = mouler(lambda p: np.maximum(f(p), -np.maximum(ou(p), 8 - p[:, 2])), (-165, -3, 0), (165, 536, 21), 3.4, .22, 44)
    fe = piece(H, rectp(-3, 3, 226, 444), 1.4, (2, 30)); el = [piece(H, [(126, 228), (152, 238), (149, 249), (123, 239)], 1.6, (5, 2)), piece(H, [(20, 6), (66, 6), (66, 15), (20, 15)], 1.6, (6, 2)), piece(H, rectp(6, 74, 296, 303), 1.5, (10, 1))]; el = reunir(*el, *[miroir_a(m) for m in el])
    vi = sens(tube(np.c_[27 * np.cos(np.linspace(0, 2 * np.pi, 49)[:-1]), 484 + 34 * np.sin(np.linspace(0, 2 * np.pi, 49)[:-1]), np.full(48, 15.6)], 2, 7, ferme=True)); cr = bouge(suivant(bague([(0, -4), (3, -4), (3, 27), (6, 27), (6, 30), (0, 30)], r=.5, n=20, k=2), O, (0, 0, 1)), (0, 512, 0))
    k = 1.; return [(a, n, bouge(debout(ech(m, k)), (0, -4.2, 0)), c, e, l) for a, n, m, c, e, l in [(F, "combinaison", C, "tissu", O, L), (F, "combi_fermeture", fe, "gris", O, L), (F, "combi_elastiques", reunir(el, vi), "bleu_clair", O, L)]]
def masque(): return [("protection_peintre", "m_" + n, m, k, e, "Demi-masque à cartouches" if l == "Pièce faciale souple" else l) for a, n, m, k, e, l in v_masque() if not n.startswith("ffp")]
def lunettes(): return [("protection_peintre", "l_" + n, bouge(m, (88, -60, 0)), k, e, l) for a, n, m, k, e, l in v_lunettes() if not n.startswith("sur_")]
def gants():
    X = {n: (m, k) for a, n, m, k, e, l in v_nitrile()}; R = []
    for n in ("boite", "bandeau", "touffe"): m, k = X[n]; R.append(("protection_peintre", "g_" + n, tourner(bouge(m, (62, -20, 0)), 90), k, O, "Gants nitrile"))
    return R
def paillasse():
    F = "paillasse"; A, B, C1, C2 = 800., -300., FOND + 4, 566.
    pl = plaque(-A, A, B, FOND + 26, -26, -.05, 6, 1.6); g = [plaque(-392, 720, 106, 246, GR - 5, GR - .05, 4, .8), *[plaque(x - 2, x + 2, 110, 244, 0, GR - 5.05, 1.5, .3) for x in (-388, 164, 716)]]
    fe = "".join(f"translate([{x},{y}])offset(2.8,$fn=8)square([46,.01],center=true);" for i, y in enumerate(range(44, 540, 33)) for x in range(-744 + (i % 2) * 36, 765, 72)); fo = debout(cad(f"linear_extrude(3)difference(){{translate([0,282])offset(5)square([1586,554],center=true);{fe}}}"))
    ti = [suivant(bague([(0, 0), (3, 0), (3, 12), (0, 12)], r=.3, n=12, k=1), (x, FOND + 3, z), (0, 1, 0)) for x in (-1,) for z in ()]
    return [(F, "plan", pl, "inox", O, None), (F, "gradin", reunir(*g), "inox", O, None), (F, "fond", bouge(fo, (0, FOND + 4, 0)), "inox_fond", O, None)]

ENS = [degraissant, chiffons, tampon, primaire, appret, plastique, base_eau, vernis, durcisseur, diluant, balance, dosage, bombes, retouche, rubans, film, mousse_, nuancier, plaquettes, code, disques, feutres, polir, masque, lunettes, gants, combinaison, paillasse]
REPERE = {"degraissant": "degraissant_corps", "appret_primaire": "appret_a_corps", "primaire_plastique": "plastique_corps", "base_eau": "base_eau_b2_corps", "vernis_durcisseur": "vernis_v_corps", "melange": "dosage_godet_v", "bombes": "bombes_k2_corps", "retouche": "retouche_f0_corps",
          "masquage": "rubans_ruban_0", "nuancier": "nuancier_lames", "code_couleur": "code_etiquette", "abrasifs_matage": "disques_disque_3", "pate_polir": "polir_corps", "protection_peintre": "masque_m_jupe"}
HAUT = {"appret_primaire", "primaire_plastique", "base_eau", "vernis_durcisseur"}
def ancre(P, k):
    """point tourné vers le lecteur (x) et le haut, près du milieu du morceau ; k : hauteur voulue, de 0 à 1"""
    m = (P.min(0) + P.max(0)) / 2; z = P[:, 2].min() + k * np.ptp(P[:, 2]); d = np.hypot((P[:, 1] - m[1]), (P[:, 2] - z) * 1.) - .8 * (P[:, 0] - P[:, 0].min()); x = P[d.argmin()]; return [round(float(x[0])) + 1, round(float(x[1])), round(float(x[2])) + 1]
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; S, G, B = {}, {}, {}
    for f in ENS:
        k = f.__name__; F = f"{RC}/{k}.pkl"
        if not os.path.exists(F) or any(k.startswith(v) for v in voulu): t = time.time(); r = [(a, n, fin(m, .012 if k == "degraissant" else .008) if len(m[1]) > 2400 and k not in ("code", "paillasse") else m, *x) for a, n, m, *x in f()]; pickle.dump(r, open(F, "wb")); print(f"{k}: {sum(len(x[2][1]) for x in r)} triangles, {time.time() - t:.0f} s", flush=True)
        o, u = LIEU[k]; q = k.strip("_")
        U = {}                                                            # même pièce, même matière, même mouvement : un seul module
        for p, n, m, mat, e, l in pickle.load(open(F, "rb")): U.setdefault((p, mat, tuple(e), l), []).append((n, m))
        for (p, mat, e, l), x in U.items():
            n, c = next((v for v in x if REPERE.get(p) == f"{q}_{v[0]}"), x[0]); m = x[0][1] if len(x) == 1 else reunir(*[m for _, m in x])
            S[f"pp_{q}_{n}"] = M = poser(m, *o); g = {"call": f"pp_{q}_{n}();", "mat": f"{TH}_{mat}", "explode": vers(e[0] + u[0], e[1] + u[1], e[2] + u[2])}
            if l: g["label"] = l
            if REPERE.get(p) == f"{q}_{n}": B[p] = poser(c, *o)[0]; G.setdefault(p, []).insert(0, g)
            else: G.setdefault(p, []).append(g)
    print("total", sum(len(m[1]) for m in S.values()), "triangles")
    open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write(f"// Fichier produit par outils/{TH}_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()))
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json"); d = json.load(open(J))
    for p in d["pieces"]:
        p["geo"] = G.pop(p["id"]); p["explode"] = [0, 0, 0]
        if not p.get("contexte"): p["ancre"] = ancre(B[p["id"]], .8 if p["id"] in HAUT else .6)
        if p["id"] == "base_eau": p["ancre"][1] += 80                    # flacon de droite : celui du milieu est derrière l'afficheur
    assert not G, G.keys(); open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
