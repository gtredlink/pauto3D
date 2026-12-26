#!/usr/bin/env python3
"""Peinture : couches et réparation (vue « peinture_couches ») : écrit scad/peinture_couches_formes.scad et la géométrie (« geo ») du manifeste.

    COEURS=0,1 python3 outils/peinture_couches_formes.py

Pièce maîtresse : la peau de l'aile avant gauche (carrosserie_panneaux.scad) ; chaque couche est cette peau, coupée un peu plus en arrière que la précédente
et décalée vers l'extérieur : gradins. Épaisseurs très agrandies, sans échelle commune.
À l'éclaté seulement (variantes) : panneaux de principe ; un « pavé » y montre sa surface peinte et sa tranche.
Repère : X vers le lecteur, Y vers la droite, Z vers le haut (mm). Repère d'un panneau : a vers la droite, b vers le haut, c vers le lecteur."""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module, bord
from outillage_outils import *
from outillage_serrage_formes import fleche
from entretien_vehicule_formes import lire
ICI = os.path.dirname(os.path.abspath(__file__)); TH = "peinture_couches"; G, S = {}, {}
def ajoute(piece, nom, M, mat, explode=None, label=None, variante=False):
    assert f"pc_{nom}" not in S, nom
    S[f"pc_{nom}"] = M; g = {"call": f"pc_{nom}();", "mat": f"{TH}_{mat}"}
    if label: g["label"] = label
    if explode is not None: g["explode"] = [round(float(x), 1) for x in explode]
    if variante: g["variante"] = True
    G.setdefault(piece, []).append(g)

# ================================================================ aile en gradins
ECH = .75; AZ = np.radians(33); D = np.array([.94, 0, .34]); D /= np.linalg.norm(D)
def rot(P): c, s = np.cos(AZ), np.sin(AZ); return np.c_[P[:, 0] * c - P[:, 1] * s, P[:, 0] * s + P[:, 1] * c, P[:, 2]]
def peau():
    """face extérieure de l'aile seule, dans le repère de la vue avant rotation"""
    P, T = lire("carrosserie_panneaux.scad", "pan_aile_g")
    n = next(n for n in range(200, len(P) // 2 + 1) if np.ptp(e := np.linalg.norm(P[:200] - P[n:n + 200], axis=1)) < .05 and e.max() < 5)
    T = T[(T < n).all(1)]; Q = np.c_[P[:n, 1] - 800, -P[:n, 0], P[:n, 2] - 258.8] * ECH
    N = np.cross(Q[T[:, 1]] - Q[T[:, 0]], Q[T[:, 2]] - Q[T[:, 0]]); N /= np.linalg.norm(N, axis=1)[:, None] + 1e-12; T = T[N @ D > .12]      # sans le bord rentrant du passage de roue
    c = np.arange(n)                                                                      # plus grand morceau d'un seul tenant
    while True:
        m = c[T].min(1); d = c.copy(); [np.minimum.at(d, T[:, i], m) for i in range(3)]
        if (d == c).all(): break
        c = d
    v, k = np.unique(c[T[:, 0]], return_counts=True); return compact(*alleger(*compact(Q, T[c[T[:, 0]] == v[k.argmax()]]), .03, 60))
def couper(P, T, s):
    """garde s > 0 ; coupe nette des triangles traversés"""
    P = list(map(tuple, P)); s = list(s); neuf = {}; R = []
    def m(a, b):
        k = (min(a, b), max(a, b))
        if k not in neuf: t = s[a] / (s[a] - s[b]); neuf[k] = len(P); P.append(tuple(np.array(P[a]) * (1 - t) + np.array(P[b]) * t)); s.append(0.)
        return neuf[k]
    for t in T:
        q = []
        for i in range(3):
            a, b = int(t[i]), int(t[(i + 1) % 3])
            if s[a] > 0: q.append(a)
            if (s[a] > 0) != (s[b] > 0): q.append(m(a, b))
        R += [[q[0], q[i], q[i + 1]] for i in range(1, len(q) - 1)]
    return compact(np.array(P), np.array(R))
def coquille(P, T, e0, e1):
    n = len(P); w = []
    for a, b in bord(T): w += [[b, a, n + a], [b, n + a, n + b]]
    return np.vstack([P + D * e1, P + D * e0]), np.vstack([T, T[:, ::-1] + n, np.array(w)])
# pièce, couche, matière, épaisseur dessinée, début du gradin (y, avant de l'aile à gauche)
ANCRE = {}
COUCHES = [("aile", "tole", "tole", 7, -999, "Tôle d'acier"), ("zinc_phosphate", "zinc", "zinc", 4, -330, "Zinc"), ("zinc_phosphate", "phosphate", "phosphate", 3, -245, "Phosphatation"),
           ("cataphorese", "cataphorese", "cata", 7, -160, "Cataphorèse"), ("appret", "appret", "appret", 9, -65, "Apprêt"), ("base", "base", "base", 6, 35, "Base teintée"), ("vernis", "vernis", "vernis", 10, 140, "Vernis")]
PAS = 102.; DECAL = np.array([0, -105., 0])
def aile():
    P, T = peau(); N = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); N /= np.linalg.norm(N, axis=1)[:, None] + 1e-12; print("peau", len(T), "normale . direction, 1er centile :", np.quantile(N @ D, .01).round(2)); e = 0.; d = rot(D[None])[0]
    s = P[:, 1] + .30 * (P[:, 2] - 380) + 9 * np.sin(P[:, 2] / 38)
    for k, (p, n, m, ep, y, l) in enumerate(COUCHES):
        Q, U = (P, T) if y < -900 else couper(P, T, s - y); A = coquille(Q, U, e, e + ep); ajoute(p, n, (rot(A[0]) + DECAL, A[1]), m, d * PAS * k, l); e += ep + .05
        y1 = COUCHES[k + 1][4] if k < 6 else 330; y0 = max(y, -430); i = np.argmin(np.hypot(P[:, 1] - (y0 + y1) / 2 + .3 * 60, P[:, 2] - 440)); ANCRE.setdefault(p, [round(float(x), 1) for x in (rot((P[i] + D * e)[None]) + DECAL)[0]])
    # support de présentation : deux montants et leurs tampons, au dos de la tôle
    t = P[T]; R = []; X0 = P[:, 0].min() - 70
    def dos(y, z):
        a, b, c = t[:, 0], t[:, 1], t[:, 2]; f = lambda u, v: (v[:, 1] - u[:, 1]) * (z - u[:, 2]) - (v[:, 2] - u[:, 2]) * (y - u[:, 1]); w = np.c_[f(b, c), f(c, a), f(a, b)]; i = np.flatnonzero((w >= 0).all(1) | (w <= 0).all(1)); g = w[i] / w[i].sum(1)[:, None]; return float((g[:, :, None] * t[i]).sum(1)[:, 0].max())
    for y, zs in ((-310, (415,)), (395, (120, 400))):
        R += [cable([(X0, y, 8), (X0, y, max(zs) + 14)], 9, 20, 4), cable([(X0 - 110, y, 8), (X0 + 60, y, 8)], 8, 20, 4)]
        for z in zs: x = min(dos(y + 12 * np.cos(a), z + 12 * np.sin(a)) for a in np.arange(8) * np.pi / 4); R += [cable([(X0, y, z), (x - 9, y, z)], 6, 16, 4), suivant(secteur([(.05, 0), (15, 0), (17, 2), (17, 6), (12, 9.4), (.05, 9.4)], n=32), (x - 9.6, y, z), (1, 0, 0))]
    R.append(cable([(X0, -310, 60), (X0, 395, 60)], 7, 16, 4)); A = reunir(*R); ajoute("aile", "support", (rot(A[0]) + DECAL, A[1]), "support", (0, 0, 0), "Support de présentation")

# ================================================================ panneaux
AL = np.radians(38)
BORD = {'t': (.5, 1), 'd': (.5, 1), 'a': (0, .45), 's': (1, .5), 'e': (.5, 0), 'r': (.5, 0), 'p': (.5, 0)}      # accroche du repère : au bord, hors du texte
class Panneau:
    """tableau vertical face au lecteur ; (y, z) : coin bas gauche dans la vue, posé en variante"""
    def __init__(s, piece, cle, y, z, w, h, titre, sous=None):
        s.p, s.k, s.o, s.w, s.h, s.l, s.t, s.M = piece, cle, (XP, y, z), w, h, titre, [], {}; f = BORD[cle]; ANCRE[piece] = [XP + 6, round(y + f[0] * w, 1), round(z + f[1] * h, 1)]
        s.mettre("fond", plaque(0, w, 0, h, .05, 5, 8, .8), "panneau"); s.ecrire(titre.upper(), 21, w / 2, h - 34, "c", w - 40)
        if sous: s.ecrire(sous, 13, w / 2, h - 55, "c", w - 40)
    def mettre(s, n, M, mat): s.M.setdefault((n, mat), []).append(M)
    def ecrire(s, t, h, a, b, ancre="c", large=None): s.t.append(ecrit(t, h, a, b, 5.02, ancre, large))
    def fin(s):
        s.mettre("texte", reunir(*s.t), "encre")
        for (n, mat), L in s.M.items(): P, T = reunir(*L); ajoute(s.p, f"{s.k}_{n}", (np.c_[P[:, 2], P[:, 0], P[:, 1]] + s.o, T), {'vernis': 'vernis_b', 'base': 'base_b'}.get(mat, mat), (0, 0, 0), s.l, True)      # matières des pavés : moins brillantes
def champ(W, Dp, lo, hi, nu, nv, v0=0., u0=0.):
    """volume entre deux surfaces de hauteur"""
    u, v = np.meshgrid(np.linspace(u0, W, nu), np.linspace(v0, Dp, nv), indexing="ij"); f = lambda h: np.broadcast_to(np.asarray(h(u, v) if callable(h) else h, float), u.shape); b, t = f(lo), f(hi); t = np.maximum(t, b + .03)
    P = np.vstack([np.c_[u.ravel(), v.ravel(), t.ravel()], np.c_[u.ravel(), v.ravel(), b.ravel()]]); i, j = np.meshgrid(np.arange(nu - 1), np.arange(nv - 1), indexing="ij"); a = (i * nv + j).ravel(); g = (t - b).ravel() > .04; a = a[g[a] | g[a + 1] | g[a + nv] | g[a + nv + 1]]; c = a + nv      # rien là où l'épaisseur est nulle
    T = np.vstack([np.c_[a, c, c + 1], np.c_[a, c + 1, a + 1]]); n = nu * nv; w = []
    for x, y in bord(T): w += [[y, x, n + x], [y, n + x, n + y]]
    if callable(lo) or len(a) < (nu - 1) * (nv - 1): return compact(P, np.vstack([T, T[:, ::-1] + n, np.array(w)]))
    P = np.vstack([P, [[(u0 + W) / 2, (v0 + Dp) / 2, b[0, 0]]]]); return compact(P, np.vstack([np.array(w), [[2 * n, n + y, n + x] for x, y in bord(T)]] + [T]))      # dessous plan : éventail
def leger(M, err):
    """retire les sommets inutiles d'un relief ; résultat gardé en cache"""
    if len(M[1]) < 1500: return M
    import hashlib, pickle
    R = os.path.expanduser("~/.cache/" + TH); os.makedirs(R, exist_ok=True); f = os.path.join(R, hashlib.sha1(M[0].tobytes() + M[1].tobytes() + str(err).encode()).hexdigest() + ".pkl")
    if not os.path.exists(f): pickle.dump(compact(*alleger(*M, err, 30)), open(f, "wb"))
    return pickle.load(open(f, "rb"))
def incline(M, a, b, Dp, al=AL):
    P, T = M; c, s = np.cos(al), np.sin(al); return np.c_[a + P[:, 0], b + P[:, 1] * c + P[:, 2] * s, 6 + (Dp - P[:, 1]) * s + P[:, 2] * c], T
def haut(M, k): return M[0] * [1, 1, k], M[1]
CO = np.radians(64)      # pavés montrés surtout par la tranche
def pave_(pan, a, b, W, Dp, C, al=AL, k=1.):
    """C : (matière, bas, haut, nu, nv[, v0, u0]) ; hauteurs constantes ou fonctions (u, v) ; al : inclinaison ; k : épaisseurs multipliées"""
    c, s = np.cos(al), np.sin(al); pan.mettre("cale", (np.array([[x, *q] for x in (a + 1, a + W - 1) for q in ((b + .5, 5.05), (b + Dp * c - .5, 5.05), (b + .5, 5.9 + Dp * s - .4))]), np.array([[0, 2, 1], [3, 4, 5], [0, 1, 4], [0, 4, 3], [1, 2, 5], [1, 5, 4], [2, 0, 3], [2, 3, 5]])), "cale")
    for mat, lo, hi, nu, nv, *r in C: pan.mettre(mat, incline(leger(champ(W, Dp, lo, hi, nu, nv, *r), .02) if k == 1 else haut(leger(champ(W, Dp, lo, hi, nu, nv, *r), .008), k), a, b, Dp, al), mat)
TO, CA, AP = 13., 5., 8.      # tôle, cataphorèse, apprêt : épaisseurs dessinées
SOL = [("tole", 0, TO, 2, 2), ("cata", TO + .05, TO + CA, 2, 2)]; H1 = TO + CA
def paillettes(pan, a, b, W, Dp, z0, z1, mat, graine, n=26, dessus=None):
    """traits sur la tranche ; hexagones plats sur la couche, vus à travers le vernis"""
    r = np.random.default_rng(graine); R = []
    for i in range(n):
        x = 4 + (W - 8) * (i + r.uniform(.1, .9)) / n; z = r.uniform(z0 + 1, z1 - 1); R.append(bouge(sens(tourne_v(pave((0, 0, 0), (r.uniform(4, 6.5), .8, .75), 0), r.uniform(-9, 9))), (x, -.05, z)))
    for i in range(int(n * 3.4)): q = r.uniform(1.1, 1.9); R.append(bouge(secteur([(.05, 0), (q, 0), (q, .25), (.05, .25)], n=6), (r.uniform(3, W - 3), r.uniform(3, Dp - 3), dessus + .06)))
    pan.mettre(mat, incline(reunir(*R), a, b, Dp), mat)
def tourne_v(M, deg): c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg)); return M[0] @ np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), M[1]
def legende(pan, t, a, b, W, h=17.): [pan.ecrire(x, h if i == 0 else 15, a + W / 2, b - 19 * i, "c", W + 14) for i, x in enumerate(t)]

def etapes(y, z):
    pan = Panneau("etapes_reparation", "e", y, z, 1500, 268, "Les étapes d'une réparation, de la tôle nue au polissage", "Épaisseurs grossies, sans échelle commune"); W, Dp = 150., 88.
    r = np.random.default_rng(4); bruit = [r.uniform(0, 6.3, 6) for _ in range(3)]
    creux = lambda u, v: 9.5 * np.exp(-((u - 75) / 25) ** 2 - ((v - 6) / 34) ** 2)
    t = 21.; tole = lambda u, v: t - creux(u, v); raye = lambda A, f: (lambda u, v: A * np.abs(np.sin(u * f + .5 * np.sin(v / 9))))
    mas = lambda u, v: np.exp(-((u - 75) / 46) ** 4 - ((v - 6) / 58) ** 4)
    brut = lambda u, v: t - .1 + np.where(mas(u, v) > .3, 5.5 * (mas(u, v) - .3) + 1.3 * np.sin(u / 5 + bruit[0][0]) * np.sin(v / 7) * mas(u, v), 0) - 1.2 * creux(u, v) * (mas(u, v) < .3); lisse = lambda u, v: np.maximum(tole(u, v), t - .06) 
    mast = lambda f: ("mastic", lambda u, v: tole(u, v) + .04, lambda u, v: np.maximum(f(u, v), tole(u, v) + .06), 52, 30)
    grain = lambda u, v: .55 * np.sin(u * .9 + 3 * np.sin(v / 6)) * np.sin(v * .8 + 2 * np.sin(u / 7)); T0 = ("tole", 0, tole, 52, 30); M0 = mast(lambda u, v: np.full_like(u, t - .05)); a1 = t + 8.5
    E_ = [("1", ["DÉGRAISSER", "avant tout ponçage"], [T0]), ("2", ["PONCER À NU", "P80 à P180"], [("tole", 0, lambda u, v: tole(u, v) - raye(1.3, 1.1)(u, v), 126, 14)]),
          ("3", ["MASTIC", "étalé en couches fines"], [T0, mast(brut)]), ("4", ["PONCER LE MASTIC", "P80 à P240"], [T0, M0]),
          ("5", ["APPRÊT", "au pistolet"], [T0, M0, ("appret", t + .05, lambda u, v: a1 + grain(u, v), 60, 34)]), ("6", ["PONCER L'APPRÊT", "P400 à P500"], [T0, M0, ("appret", t + .05, a1 - .8, 2, 2)]),
          ("7", ["BASE TEINTÉE", "laisser mater"], [T0, M0, ("appret", t + .05, a1 - .8, 2, 2), ("base_mate", a1 - .7, a1 + 4, 2, 2)]),
          ("8", ["VERNIS, POLISSAGE", "défauts : P1200 à P3000"], [T0, M0, ("appret", t + .05, a1 - .8, 2, 2), ("base", a1 - .7, a1 + 4, 2, 2), ("vernis", a1 + 4.05, a1 + 12, 2, 2)])]
    for i, (n, tx, C) in enumerate(E_):
        a = 20 + i * 184.; pave_(pan, a, 80, W, Dp, C); pan.mettre("pastille", bouge(secteur([(.05, 5), (12, 5), (12, 5.8), (.05, 5.8)], n=32), (a + 4, 190, 0)), "rouge"); pan.mettre("chiffre", ecrit(n, 14, a + 4, 185, 5.85), "encre_claire"); legende(pan, tx, a, 39, W, 17)
        if i < 7: pan.mettre("fleches", fleche([(a + 155, 122), (a + 177, 122)], 7, 5.05), "rouge")
    pan.fin()
def teintes(y, z):
    pan = Panneau("teintes", "t", y, z, 600, 470, "Quatre façons de faire la teinte"); W, Dp = 236., 92.; h2 = H1 + AP; A = ("appret", H1 + .05, h2, 2, 2)
    for i, (tx, C, pa) in enumerate(((["MONOCOUCHE OPAQUE", "la teinte brille seule, sans vernis"], [("opaque", h2 + .05, h2 + 12, 2, 2)], None),
                                (["BICOUCHE MÉTALLISÉE", "paillettes d'aluminium sous le vernis"], [("metal", h2 + .05, h2 + 9, 2, 2), ("vernis", h2 + 9.05, h2 + 19, 2, 2)], (h2, h2 + 9, "paillette", 5)),
                                (["BICOUCHE NACRÉE", "paillettes nacrées, reflet changeant"], [("nacre_v", h2 + .05, h2 + 9, 2, 2), ("vernis", h2 + 9.05, h2 + 19, 2, 2)], (h2, h2 + 9, "eclat", 8)),
                                (["TRICOUCHE", "fond opaque, nacre transparente, vernis"], [("fond_blanc", h2 + .05, h2 + 8, 2, 2), ("nacre_t", h2 + 8.05, h2 + 16, 2, 2), ("vernis", h2 + 16.05, h2 + 25, 2, 2)], (h2 + 8, h2 + 16, "eclat_or", 11)))):
        a, b = 32 + 300 * (i % 2), 270 - 200 * (i // 2); pave_(pan, a, b, W, Dp, SOL + [A] + C); legende(pan, tx, a, b - 26, W)
        if pa: paillettes(pan, a, b, W, Dp, pa[0], pa[1], pa[2], pa[3], 24, pa[1])
    pan.fin()
def defauts(y, z):
    pan = Panneau("defauts", "d", y, z, 600, 640, "Défauts reconnaissables"); W, Dp = 236., 96.; h2 = H1 + AP; h3 = h2 + 11.; r = np.random.default_rng(12)
    def cou(u, v):
        h = 0 * u
        for x, l, g in ((52, 30, 13), (118, 14, 16), (182, 40, 12)): c = np.exp(-((u - x) / g) ** 2); h = h + 7.5 * c * np.exp(-(np.clip(l - v, 0, 99) / 7) ** 2) * np.exp(-np.clip(v - l, 0, 200) / 46)
        return h3 - 1 + h + 1.6 * np.exp(-((v - 86) / 10) ** 2)
    c = r.uniform(0, 6.28, 12); ora = lambda u, v: h3 + 1.15 * (np.sin(u / 3.3 + 1.3 * np.sin(v / 5.5 + c[0])) * np.sin(v / 3.1 + 1.4 * np.sin(u / 6.3 + c[1])))
    X = np.array([(30, 24, 11), (66, 62, 8), (96, 0, 11), (122, 44, 13), (158, 78, 8), (178, 20, 9), (208, 56, 11), (212, 0, 7), (44, 88, 7), (88, 84, 6)], float)
    def cra(u, v):
        h = np.full_like(u, h3)
        for x, y_, q in X: d = np.hypot(u - x, v - y_) / q; h = np.minimum(h, np.where(d < 1, h2 + .1 + (h3 - h2) * np.clip((d - .32) / .68, 0, 1) ** 1.6, 99)); h = np.where((d >= 1) & (d < 1.5), h + 1.5 * np.sin((d - 1) * 2 * np.pi), h)
        return h
    B = np.c_[r.uniform(4, W - 4, 85), np.r_[np.zeros(16), r.uniform(5, 92, 69)], r.uniform(1.8, 3., 85)]
    def bul(u, v):
        h = np.full_like(u, h3)
        for x, y_, q in B: d = np.hypot(u - x, v - y_) / q; h = h - 6.5 * np.exp(-(d * 1.5) ** 2) + 1.4 * np.exp(-((d - 1.25) * 2.6) ** 2)
        return np.maximum(h, h2 + 2)
    K = np.array([(40, 0, 24), (104, 40, 21), (158, 0, 27), (196, 58, 22), (60, 72, 18), (128, 84, 14), (18, 48, 12), (216, 10, 13)], float); bosse = lambda u, v: sum(9.5 * (q / 24) * np.clip(1 - ((u - x) ** 2 + (v - y_) ** 2) / q ** 2, 0, 1) ** .9 for x, y_, q in K)
    vide = lambda u, v: h2 + .05 + bosse(u, v)
    for i, (tx, C) in enumerate(((["COULURE", "couche trop chargée"], [("laque", h2 + .05, cou, 90, 44)]), (["PEAU D'ORANGE", "la peinture ne s'est pas tendue"], [("laque", h2 + .05, ora, 118, 50)]),
                                (["CRATÈRES", "silicone ou graisse sur le support"], [("laque", h2 + .05, cra, 110, 50)]), (["MICROBULLAGE", "solvant enfermé"], [("laque", h2 + .05, bul, 150, 62)]),
                                (["CLOQUAGE", "humidité ou solvant sous la peinture"], [("laque", vide, lambda u, v: vide(u, v) + 9, 80, 40)]), (["RAYURES DE PONÇAGE", "grain trop gros ou saut de grain"], [("laque", h2 + .05, lambda u, v: h3 - .2 - 2.2 * np.abs(np.sin((u + .22 * v) / 5.2)) ** 3 * (np.exp(-((u - 118) / 78) ** 4)), 150, 8)]))):
        a, b = 32 + 300 * (i % 2), 456 - 196 * (i // 2); pave_(pan, a, b, W, Dp, SOL + [("appret", H1 + .05, h2, 2, 2)] + C); legende(pan, tx, a, b - 31, W)
    pan.fin()
def rayures(y, z):
    pan = Panneau("rayures", "r", y, z, 600, 262, "Quelle couche la rayure a-t-elle atteinte ?"); W, Dp = 536., 56.; a, b = 32., 96.; h2 = H1 + 10; h3 = h2 + 7; h4 = h3 + 13; XR = [(67, 9, h3 + 6.5), (201, 13, h2 + 3.2), (335, 16, H1 + 4), (469, 20, TO - 3.5)]
    def f(h):
        def g(u, v):
            q = np.full_like(u, h)
            for x, l, fond in XR: d = np.abs(u - x - 5 * np.sin(v / 17)); q = np.minimum(q, np.where(d < l, fond + (h4 - fond) * (d / l) ** 1.5, 99))
            return q
        return g
    pave_(pan, a, b, W, Dp, [("tole", 0, f(TO), 215, 14)] + [(m, l, lambda u, v, h=h, l=l: np.maximum(f(h)(u, v), l), 215, 14) for m, l, h in (("cata", TO + .05, H1), ("appret", H1 + .05, h2), ("base", h2 + .05, h3), ("vernis_p", h3 + .05, h4))], CO, 1.75)
    for (x, l, q), t, k in zip(XR, (["DANS LE VERNIS", "polir"], ["DANS LA BASE", "retoucher ou repeindre"], ["JUSQU'À L'APPRÊT", "repeindre"], ["JUSQU'À LA TÔLE", "traiter, puis repeindre"]), "vojr"): legende(pan, t, a + x - 60, b - 36, 104, 17); pan.mettre("repere_" + k, rect(a + x - 58, a + x + 58, b - 70, b - 63, 5.05, .8), {"v": "vert", "o": "orange", "j": "orange", "r": "rouge"}[k])
    pan.fin()
def raccord(y, z):
    pan = Panneau("raccord", "a", y, z, 560, 470, "Raccord de base et raccord noyé"); W, Dp = 496., 50.; h1 = H1 + 6; h2 = h1 + 6; h3 = h2 + 9; f = lambda u, a, b: np.clip((u - a) / (b - a), 0, 1)
    anc = [("appret", H1 + .05, h1, 2, 2)]; fond = lambda u, v: 5. * (1 - f(u, 170, 330))
    C = SOL + anc + [("base_mate", h1 + .05, h2, 2, 2), ("vernis_a", h2 + .05, h3, 2, 2), ("base", h3 + .05, lambda u, v: h3 + .08 + fond(u, v), 60, 2, 0, 0), ("vernis_p", lambda u, v: h3 + .12 + fond(u, v), lambda u, v: h3 + 9 + fond(u, v), 60, 2)]
    pave_(pan, 32, 302, W, Dp, C, CO, 1.8); n2 = lambda u, v: 8. * (1 - f(u, 300, 440)) ** .8
    C = SOL + anc + [("base_mate", h1 + .05, h2, 2, 2), ("vernis_a", h2 + .05, h3, 2, 2), ("base", h3 + .05, lambda u, v: h3 + .08 + 5 * (1 - f(u, 130, 230)), 60, 2), ("vernis_p", lambda u, v: h3 + .12 + 5 * (1 - f(u, 130, 230)), lambda u, v: h3 + .16 + 5 * (1 - f(u, 130, 230)) + n2(u, v), 90, 2)]
    pave_(pan, 32, 122, W, Dp, C, CO, 1.8)
    for b, t in ((268, ["RACCORD DE BASE", "la teinte se fond ; vernis neuf jusqu'au bord de l'élément"]), (88, ["RACCORD NOYÉ", "le vernis neuf se fond dans l'ancien : seulement si son fabricant l'admet"])): legende(pan, t, 32, b, W)
    pan.ecrire("réparation", 15, 40, 26, "g"); pan.ecrire("ancienne peinture", 15, 520, 26, "d"); pan.mettre("fleches", fleche([(125, 32), (385, 32)], 7, 5.05), "rouge"); pan.fin()
def radar(y, z):
    pan = Panneau("parechocs_radar", "p", y, z, 560, 330, "Pare-chocs peint devant un radar", "Coupe : l'avant de la voiture est à droite"); T = []
    b0, b1 = 62., 262.; x = 268.; B = []
    for m, e, t in (("plastique", 26, "plastique"), ("promoteur", 6, "promoteur"), ("appret", 14, "apprêt"), ("base", 11, "base"), ("vernis_p", 15, "vernis")): pan.mettre(m, plaque(x, x + e, b0, b1, 5.05, 21, .8, .3), m); B.append((x + e / 2, t)); x += e + .1
    pan.mettre("radar", plaque(60, 118, 118, 206, 5.05, 25, 7, 1.2), "noir"); pan.mettre("radar_f", plaque(118.1, 125, 124, 200, 5.05, 23, 3, .8), "gris"); pan.mettre("radar_c", plaque(38, 59.9, 146, 178, 5.05, 19, 3, .8), "noir")
    for r in (40, 72, 104, 236, 268): A = np.radians(np.linspace(-26, 26, 25)); pan.mettre("ondes", trait(np.c_[125 + r * np.cos(A), 162 + r * np.sin(A)], 5, 5.05, 1.2), "orange")
    pan.ecrire("radar", 14, 88, 92, "c")
    for i, (q, t) in enumerate(B): yb = 236 - 38 * i; pan.ecrire(t, 14, 440, yb - 5, "g", 108); pan.mettre("traits", reunir(trait([(q, yb), (434, yb)], 1.5, 21.1, .6)), "encre")
    pan.ecrire("Couche trop épaisse, mastic ou réparation : mesure faussée ou refusée", 13.5, 280, 26, "c", 520); pan.fin()
def securite(y, z):
    pan = Panneau("securite_peinture", "s", y, z, 600, 304, "Sécurité au poste de peinture")
    for i, (k, t, u) in enumerate((("rouge", "DURCISSEUR = ISOCYANATES", "masque à adduction d'air, formation obligatoire"), ("rouge", "SOLVANTS = FEU ET EXPLOSION", "ni flamme ni étincelle, pistolet et véhicule à la terre"), ("orange", "PONÇAGE = POUSSIÈRES", "outil aspirant et masque P3, jamais de soufflette"), ("bleu", "CABINE VENTILÉE", "pistolet asservi à la ventilation, purge avant d'ôter le masque"))):
        b = 206 - 58 * i; pan.mettre("b_" + k, plaque(24, 34, b - 8, b + 36, 5.05, 8, 2, .4), k); pan.ecrire(t, 17, 50, b + 17, "g", 520); pan.ecrire(u, 14, 50, b - 5, "g", 530)
    pan.fin()

XP = -260.
def main():
    aile(); teintes(-1360, 485); raccord(-1340, 0); defauts(790, 315); securite(790, 0)
    etapes(-1360, -350); rayures(160, -344); radar(790, -412)
    print({k: len(m[1]) for k, m in sorted(S.items(), key=lambda x: -len(x[1][1]))[:16]}); print("total", sum(len(m[1]) for m in S.values()), "triangles")
    open(os.path.join(ICI, "..", "scad", TH + "_formes.scad"), "w").write(f"// Fichier produit par outils/{TH}_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(k, m, f"{len(m[1])} triangles") for k, m in S.items()))
    J = os.path.join(ICI, "..", "scad", "themes", TH + ".json"); d = json.load(open(J))
    for p in d["pieces"]:
        if p["id"] in ANCRE: p["ancre"] = ANCRE[p["id"]]
        p["geo"] = G.pop(p["id"]); p["explode"] = p["geo"][0].get("explode", [0, 0, 0])
    assert not G, G.keys(); used = {g["mat"] for p in d["pieces"] for g in p["geo"]}; assert used <= set(d["materiaux"]), used - set(d["materiaux"]); assert used == set(d["materiaux"]), set(d["materiaux"]) - used
    open(J, "w").write(json.dumps(d, ensure_ascii=False, indent=1))
if __name__ == "__main__": main()
