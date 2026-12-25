#!/usr/bin/env python3
"""Pièces galbées de la vue « pare_brise » : vitrages, sérigraphie, film, cordon, enjoliveur, baie, rétroviseur, cache et caméra.

    python3 outils/pare_brise_formes.py      # écrit scad/pare_brise_formes.scad

Repère du vitrage : a (vers la gauche), b (vers le haut le long du verre), z (normale, vers l'extérieur ; 0 = face extérieure).
Repère de sortie : X vers l'avant, Y vers la gauche, Z vers le haut, origine au milieu du pare-brise. Unités : mm.
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module, reunir, compact, bord
from freinage_formes import arrondi2, polygone, boite, oter, uni
from emballages_outils import mouler, ecrire_sur, etiquette
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, "..", "scad", "pare_brise_formes.scad")
rad = np.radians
def ss(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

# ---------------------------------------------------------------- cotes
H, AB, AT = 780., 685., 545.            # hauteur, demi-largeurs en bas et en haut
RAKE = rad(31.); EXT, PVB, INT = 2.1, .76, 1.6
Z1, Z2, Z3 = -EXT, -EXT - PVB, -EXT - PVB - INT       # -2,1 ; -2,86 ; -4,46
ZF = Z3 - .25                                         # dessous de la sérigraphie
ZT = ZF - 6.5                                         # feuillure : cordon écrasé de 6,5 mm
HT = H + 22                                           # bord supérieur au milieu
CAM, PLU, RET = (-30., HT - 113), (62., HT - 146), (0., HT - 268)      # objectif, capteur de pluie, embase du rétroviseur

def fleche(a, b):
    A = AB + (AT - AB) * b / H
    return -105 * np.abs(a / A) ** 2.5 - 14 * ((b - H / 2) / (H / 2)) ** 2
def surf(a, b, z):
    """point du vitrage, z compté sur la normale"""
    a, b = np.broadcast_arrays(np.asarray(a, float), np.asarray(b, float)); e = .5
    da = (fleche(a + e, b) - fleche(a - e, b)) / (2 * e); db = (fleche(a, b + e) - fleche(a, b - e)) / (2 * e)
    n = np.stack([-da, -db, np.ones_like(da)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    p = np.stack([a, b, fleche(a, b)], -1) + n * np.asarray(z)[..., None]
    return monde(p)
def monde(p):
    s, c = np.sin(RAKE), np.cos(RAKE); b = p[..., 1] - H / 2
    return np.stack([-b * c + p[..., 2] * s, p[..., 0], b * s + p[..., 2] * c], -1)

# ---------------------------------------------------------------- contour du verre
def contour(pas=17.):
    V = []
    for a in np.linspace(-AB + 170, AB - 170, 9): V.append((a, -30 * (1 - (a / AB) ** 2)))
    V.append((AB, 0)); V.append((AT, H))
    for a in np.linspace(AT - 170, -AT + 170, 9): V.append((a, H + 22 * (1 - (a / AT) ** 2)))
    V += [(-AT, H), (-AB, 0)]; V = np.array(V); P = []
    for i in range(len(V)):
        p, a, b = V[i], V[i - 1], V[(i + 1) % len(V)]
        if abs(p[0]) in (AB, AT):                                              # quatre coins, rayon proche de 75
            u, w = (a - p) / np.linalg.norm(a - p), (b - p) / np.linalg.norm(b - p)
            for t in np.linspace(0, 1, 14): P.append((1 - t) ** 2 * (p + u * 80) + 2 * t * (1 - t) * p + t * t * (p + w * 80))
        else: P.append(p)
    P = np.array(P); d = np.r_[0, np.cumsum(np.linalg.norm(np.roll(P, -1, 0) - P, axis=1))]; n = round(d[-1] / pas); s = np.arange(n) * d[-1] / n
    Q = np.vstack([P, P[:1]]); C = np.c_[np.interp(s, d, Q[:, 0]), np.interp(s, d, Q[:, 1])]
    for _ in range(2): C = (np.roll(C, 1, 0) + 2 * C + np.roll(C, -1, 0)) / 4
    return C
C = contour(); NC = len(C)
_t = np.roll(C, -1, 0) - np.roll(C, 1, 0); _t /= np.linalg.norm(_t, axis=1, keepdims=True)
DED = np.c_[-_t[:, 1], _t[:, 0]]                                               # normale vers l'intérieur (contour en sens direct)

def balayer(prf, k=None, ferme=True):
    """profil fermé [(retrait d, z)] promené le long du contour ; prf : tableau (m, 2) ou fonction(i) ; k : indices (parcours ouvert)"""
    k = np.arange(NC) if k is None else k; R = [np.asarray(prf(i) if callable(prf) else prf, float) for i in k]; m = len(R[0]); n = len(k)
    Q = np.concatenate([C[i] + DED[i] * r[:, :1] for i, r in zip(k, R)]); z = np.concatenate([r[:, 1] for r in R]); P = surf(Q[:, 0], Q[:, 1], z); T = []
    for i in range(n if ferme else n - 1):
        j = (i + 1) % n
        for u in range(m):
            v = (u + 1) % m; T += [[i * m + u, j * m + u, j * m + v], [i * m + u, j * m + v, i * m + v]]
    if not ferme:
        for i, s in ((0, 1), (n - 1, -1)):
            P = np.vstack([P, P[i * m:i * m + m].mean(0)]); o = len(P) - 1
            for u in range(m): T.append([o, i * m + u, i * m + (u + 1) % m][::s])
    return droit((P, np.array(T)))
def droit(M):
    P, T = M; v = P[T]; return (P, T if np.einsum("ij,ij->", v[:, 0], np.cross(v[:, 1], v[:, 2])) > 0 else T[:, ::-1])
def souder(P, T):
    u, inv = np.unique(np.round(P * 200).astype(np.int64), axis=0, return_index=False, return_inverse=True); inv = inv.reshape(-1)
    Q = np.zeros((len(u), P.shape[1])); Q[inv] = P; return compact(Q, inv[T])
def feuille(z0, z1, d=0., rangs=14):
    """lame pleine entre deux cotes z, bord en retrait de d"""
    B = C + DED * d; M = np.c_[np.clip(B[:, 0] * .8, -330, 330), np.full(NC, H / 2)]; t = np.linspace(0, 1, rangs + 1)
    G = np.concatenate([(1 - u) * B + u * M for u in t]); T = []
    for r in range(rangs):
        for i in range(NC): j = (i + 1) % NC; a, b, c, e = r * NC + i, r * NC + j, (r + 1) * NC + j, (r + 1) * NC + i; T += [[a, b, c], [a, c, e]]
    n = len(G); T = np.array(T); w = [[i, n + (i + 1) % NC, (i + 1) % NC] for i in range(NC)] + [[i, n + i, n + (i + 1) % NC] for i in range(NC)]
    P = np.vstack([surf(G[:, 0], G[:, 1], np.full(n, max(z0, z1))), surf(G[:, 0], G[:, 1], np.full(n, min(z0, z1)))])
    return souder(P, np.vstack([T, T[:, ::-1] + n, np.array(w)]))
def region(f, z0, z1, pas=9., lo=(-700, -40), hi=(700, 820)):
    """plaque mince là où f(a, b) < 0 : grille de triangles coupée sur la ligne f = 0"""
    x, y = np.arange(lo[0], hi[0] + pas, pas), np.arange(lo[1], hi[1] + pas, pas); X, Y = np.meshgrid(x, y, indexing="ij"); G = np.c_[X.ravel(), Y.ravel()]; F = f(G[:, 0], G[:, 1]); F = np.where(np.abs(F) < 1e-4, 1e-4, F)
    q = np.arange(len(G)).reshape(X.shape); a, b, c, d = q[:-1, :-1].ravel(), q[1:, :-1].ravel(), q[1:, 1:].ravel(), q[:-1, 1:].ravel(); pts, T = [], []
    T0 = np.vstack([np.c_[a, b, c], np.c_[a, c, d]]); T0 = T0[(F[T0] < 0).any(1)]
    for t in T0:
        poly = []
        for i in range(3):
            u, v = t[i], t[(i + 1) % 3]
            if F[u] < 0: poly.append(G[u])
            if (F[u] < 0) != (F[v] < 0): k = F[u] / (F[u] - F[v]); poly.append(G[u] + k * (G[v] - G[u]))
        o = len(pts); pts += poly; T += [[o, o + i, o + i + 1] for i in range(1, len(poly) - 1)]
    Q, T = souder(np.array(pts), np.array(T)); n = len(Q)
    P = np.vstack([surf(Q[:, 0], Q[:, 1], np.full(n, max(z0, z1))), surf(Q[:, 0], Q[:, 1], np.full(n, min(z0, z1)))])
    w = [t for u, v in bord(T) for t in ([v, u, n + u], [v, n + u, n + v])]
    return droit((P, np.vstack([T, T[:, ::-1] + n, np.array(w)])))

# ---------------------------------------------------------------- sérigraphie
def retrait(a, b): return -polygone(a, b, C)
def largeur(b): return 42 + 46 * ss(150, 0, b) + 14 * ss(H - 130, H, b)
def patte(a, b):
    """zone noire du capteur, de la caméra et de l'embase"""
    return uni(24, polygone(a, b, [(-150, HT + 20), (-104, HT - 220), (104, HT - 220), (150, HT + 20)]) - 6, polygone(a, b, [(-16, HT - 180), (-16, HT - 284), (16, HT - 284), (16, HT - 180)]) - 16)
FEN_CAM = [(CAM[0] - 13, HT - 132), (CAM[0] - 40, HT - 196), (CAM[0] + 40, HT - 196), (CAM[0] + 13, HT - 132)]
def noir(a, b):
    r = retrait(a, b); f = uni(16, r - largeur(b), patte(a, b)); f = np.maximum(f, 1.5 - r)
    f = np.maximum(f, -(polygone(a, b, FEN_CAM) - 5)); return np.maximum(f, -(np.hypot(a - PLU[0], b - PLU[1]) - 15))
def points(z0, z1):
    P, T, vus = [], [], np.zeros((0, 3)); per = np.linalg.norm(np.roll(C, -1, 0) - C, axis=1).sum()
    for r, (e, R) in enumerate(((8, 3.9), (19, 2.9), (28.5, 1.9))):
        n = round(per / 14.); s = (np.arange(n) + .5 * (r % 2)) * NC / n; i = s.astype(int); t = (s - i)[:, None]; j = (i + 1) % NC
        c = C[i] * (1 - t) + C[j] * t; d = DED[i] * (1 - t) + DED[j] * t; q = c + d * (largeur(c[:, 1]) + e)[:, None]; q = q[patte(q[:, 0], q[:, 1]) > R + 5]
        w = np.arange(7) * 2 * np.pi / 7
        for x, y in q:
            if len(vus) and (np.hypot(vus[:, 0] - x, vus[:, 1] - y) < vus[:, 2] + R + 2).any(): continue        # coins : les rangées se resserrent
            vus = np.vstack([vus, [x, y, R]])
            X, Y = x + R * np.cos(w), y + R * np.sin(w); o = sum(map(len, P)); P.append(np.vstack([surf(X, Y, np.full(7, z)) for z in (z1, z0)]))
            T += [[o, o + k, o + k + 1] for k in range(1, 6)] + [[o + 7, o + 7 + k + 1, o + 7 + k] for k in range(1, 6)]
            T += [t for k in range(7) for t in ([o + k, o + 7 + k, o + 7 + (k + 1) % 7], [o + k, o + 7 + (k + 1) % 7, o + (k + 1) % 7])]
    return droit((np.vstack(P), np.array(T)))

# ---------------------------------------------------------------- baie, cordon, enjoliveur
def cote(i):
    """0 sur les montants, 1 en haut, -1 en bas, adouci dans les coins"""
    return ss(.45, .95, -DED[i][1]) - ss(.45, .95, DED[i][1])
def baie_peau(i):
    k = cote(i); h, b = max(k, 0), max(-k, 0); W = 62 + 78 * h + 30 * b; D = 34 - 26 * h - 6 * b
    L = [(41, ZT), (-3.5, ZT), (-6.4, ZT + 2.4), (-8.6, -2.5), (-10.4, -.2), (-13.5, .6), (-.45 * W, .4 - .12 * D), (-.75 * W, -.45 * D), (-W, -D)]
    return L + [(x - (1.1 if -9 < x < -3 else 0), z - (1.2 if not -9 < x < -6 else .4)) for x, z in L[::-1]]
def baie_caisson(i):
    b = max(-cote(i), 0); p = 46 + 24 * b
    L = [(36, ZT - 1.4), (30, ZT - 8), (24, -p + 6), (16, -p), (-26, -p - 4), (-36, -p + 4), (-44, -26)]
    return L + [(x - 1.2, z + 1.2) for x, z in L[::-1]]
OUV = [i for i in np.roll(np.arange(NC), -int(np.argmin(C[:, 1] + 1e3 * (C[:, 0] < 0)))) if C[i, 1] > 34]      # montants et haut : le bas est couvert par la grille d'auvent
def cordon(): return balayer([(16, ZF), (15.4, ZT + 3.2), (15.8, ZT + .27), (24.2, ZT + .27), (24.6, ZT + 3.2), (24, ZF)][::-1])
def enjoliveur():
    return balayer([(6.5, .15), (6.5, .7), (3, 1.9), (-3, 2.6), (-7, 2.1), (-9.4, 1.35), (-9.4, .95), (-6.6, .7), (-4.9, -1.4), (-5.6, -3.2), (-4.6, -3.7), (-3.2, -3.3), (-3.2, -7.4), (-1.8, -9.4), (6, -9.4), (9.5, -7.2), (9.5, ZF - .1), (-.25, ZF - .1), (-.25, .15)], OUV, False)

# ---------------------------------------------------------------- repères des accessoires : matrice (x = vers le bas du verre, y = gauche, z = normale extérieure)
def repere(a, b, z=0.):
    p = surf(a, b, np.array(z)); v = p - surf(a, b + 1, np.array(z)); v /= np.linalg.norm(v); n = surf(a, b, np.array(z + 1.)) - p; n /= np.linalg.norm(n); y = np.cross(n, v)
    return [[v[i], y[i], n[i], p[i]] for i in range(3)] + [[0, 0, 0, 1]]

# ---------------------------------------------------------------- pièces moulées
def cache(p):
    """cache du haut de pare-brise, coque ouverte côté verre ; x vers le bas du verre, origine au bord haut (HT)"""
    x, y, z = p.T
    def corps(e):
        w = polygone(x, y, [(52, -118), (214, -74), (214, 90), (52, 124)][::-1]) + 12 + e
        prof = -(26 + 57 * ss(222, 70, x)) + e + 7 * (y / 110) ** 2
        return arrondi2(w - 12, prof - z, 14 - e * .8)
    d = np.maximum(corps(0), z + 7.4 + 14 * (x / 390) ** 2 + 105 * (np.abs(y) / 545) ** 2.5)      # le bord suit le bombé du verre
    d = np.maximum(d, z + 7.2); d = np.maximum(d, -np.maximum(corps(2.4), z - 5))
    for k in range(6): d = np.maximum(d, -(np.maximum(np.abs(x - 92 - 8.5 * k) - 1.7, np.abs(y - 2) - 34) + np.where(z < -20, 0, 99)))      # ouïes d'aération
    return d
def retro_contour(y, z, e): return polygone(y, z, [(-122, -20), (-113, 28), (0, 35), (113, 28), (122, -20), (104, -30), (0, -34), (-104, -30)][::-1]) + 13 + e
def retro(p):
    """coque : la glace regarde -X, dos bombé vers +X ; origine à la rotule"""
    x, y, z = p.T; c = lambda e: arrondi2(retro_contour(y, z, e) - 13, np.abs(x + 9 - 3 * (1 - (y / 120) ** 2)) - 16 - 3 * (1 - (y / 120) ** 2) + e, 13)
    d = np.maximum(c(0), -21.5 - x); d = np.maximum(d, -np.maximum(c(2.4), x + 4)); return np.maximum(d, -(np.hypot(np.hypot(y, z), x - 1) - 10.8))
def retro_glace(p): x, y, z = p.T; return arrondi2(retro_contour(y, z, 2.9) - 13, np.abs(x + 19.6) - 1.5, .5)
def camera(p):
    """boîtier de caméra, repère véhicule, origine à l'avant de l'objectif ; dessus rampant sous le verre"""
    x, y, z = p.T
    d = arrondi2(np.abs(y) - 39 + 9 * ss(-22, 0, x), np.maximum(np.maximum(-15 - z, z - 8 + .28 * x), np.maximum(-54 - x, x + 7)), 4)
    d = uni(5, d, np.maximum(np.hypot(y, z) - 12.5, np.maximum(x + 1.5, -14 - x)))
    for k in range(-4, 5): d = np.maximum(d, -np.maximum(np.abs(y - 7.2 * k) - 1.7, np.maximum(z + 11.8, np.abs(x + 33) - 15)))      # ailettes de refroidissement dessous
    return np.maximum(d, -np.maximum(np.hypot(y, z) - 9.5, -5 - x))

# ---------------------------------------------------------------- étiquettes des flacons (axe Z, face vers +X)
def rond(r): return lambda u, z: (np.stack([r * np.cos(u / r), r * np.sin(u / r), z], -1), np.stack([np.cos(u / r), np.sin(u / r), 0 * u], -1))
def debout(r): p = rond(r); return lambda u, z: p(-z, u)                        # texte lu de bas en haut
def tour(r, z0, z1, w): return etiquette(rond(r), w, z0, z1, 3., .35)

if __name__ == "__main__":
    M = {}
    M["pbf_colle_et"] = tour(25, 26, 196, 66); M["pbf_colle_txt"] = reunir(ecrire_sur(debout(25), "COLLE PARE-BRISE", 13, -3, 111, 150), ecrire_sur(debout(25), "polyuréthane", 8, -17, 111, 150))
    M["pbf_net_et"] = tour(29, 22, 92, 78); M["pbf_net_txt"] = reunir(ecrire_sur(rond(29), "NETTOYANT", 11, 62, 0, 66), ecrire_sur(rond(29), "VITRAGE", 11, 42, 0, 66))
    M["pbf_prim_et"] = tour(19, 12, 54, 52); M["pbf_prim_txt"] = reunir(ecrire_sur(rond(19), "PRIMAIRE", 8.5, 34, 0, 44), ecrire_sur(rond(19), "NOIR", 8.5, 20, 0, 44))
    M["pbf_res_et"] = tour(11, 8, 34, 30); M["pbf_res_txt"] = ecrire_sur(rond(11), "RÉSINE", 6, 18, 0, 25)
    M["pbf_ext"] = feuille(0, Z1, 3.5); M["pbf_ext_chant"] = balayer([(0, -.5), (0, Z1 + .5), (.5, Z1), (3.5, Z1), (3.5, 0), (.5, 0)])
    M["pbf_int"] = feuille(Z2, Z3, 3.5); M["pbf_int_chant"] = balayer([(0, Z2 - .4), (0, Z3 + .4), (.4, Z3), (3.5, Z3), (3.5, Z2), (.4, Z2)])
    M["pbf_pvb"] = feuille(Z1, Z2, 1.); M["pbf_pvb_chant"] = balayer([(.6, Z1), (.6, Z2), (3.2, Z2), (3.2, Z1)])
    for k in range(3):                                                         # bande teintée en dégradé : trois tons, au plus 10 cm sous le bord haut
        def bande(a, b, k=k): e = b + 22 * (a / AT) ** 2; g = HT - 98 + 28 * k; return np.maximum(3.4 - retrait(a, b), np.maximum(g - e, e - g - 28 if k < 2 else -9.))
        M[f"pbf_teinte_{k}"] = region(bande, Z1 - .06, Z2 + .06, 16.)
    M["pbf_noir"] = region(noir, Z3, ZF, 9.); M["pbf_points"] = points(Z3, ZF)
    M["pbf_cordon"] = cordon(); M["pbf_primaire"] = balayer([(12, ZT + .25), (28, ZT + .25), (28, ZT + .03), (12, ZT + .03)])
    M["pbf_enjoliveur"] = enjoliveur(); M["pbf_baie"] = balayer(baie_peau); M["pbf_caisson"] = balayer(baie_caisson)
    M["pbf_cache"] = mouler(cache, (46, -126, -92), (222, 132, -5), 2.8, .25, 40)
    M["pbf_retro"] = mouler(retro, (-24, -126, -38), (16, 126, 40), 2.2, .06, 40); M["pbf_retro_glace"] = mouler(retro_glace, (-23, -124, -36), (-17, 124, 38), 1.6, .03, 60)
    M["pbf_camera"] = mouler(camera, (-68, -42, -18), (2, 42, 30), 1.7, .03, 30)
    m = lambda x: "[" + ",".join("[" + ",".join("%.5f" % v for v in r) + "]" for r in x) + "]"
    ob = surf(CAM[0], CAM[1], np.array(-29.)); coin = lambda a, b, z: "[%.2f,%.2f,%.2f]" % tuple(surf(a, b, np.array(z)))
    F = FEN_CAM; t = f"""// Fichier produit par outils/pare_brise_formes.py : ne pas modifier à la main.
PBF_HAUT = {m(repere(0, HT))}; // origine au bord haut, au milieu ; x vers le bas du verre
PBF_PLUIE = {m(repere(*PLU))};
PBF_RETRO = {m(repere(*RET))};
PBF_CAMERA = [{','.join('%.2f' % v for v in ob)}]; // avant de l'objectif, axes du véhicule
PBF_FENETRE = [{coin(F[0][0] + 1, F[0][1] - 1, ZF - 1)},{coin(F[1][0] + 1, F[1][1] + 1, ZF - 1)},{coin(F[2][0] - 1, F[2][1] + 1, ZF - 1)},{coin(F[3][0] - 1, F[3][1] - 1, ZF - 1)}];
PBF_CALES = [{','.join(m(repere(a, -30 * (1 - (a / AB) ** 2))) for a in (-380, 380))}]; // bord bas du verre
PBF_PLOTS = [{','.join(m(repere(*(C[i] + DED[i] * 33.5))) for i in [int(np.argmin(np.hypot(C[:, 0] - x, C[:, 1] - y))) for x, y in ((-300, -20), (300, -20), (-620, 380), (620, 380), (-330, 800), (330, 800))])}];
PBF_ERGOTS = [{','.join(m(repere(*(C[i] + DED[i] * 45.5))) for i in [int(np.argmin(np.hypot(C[:, 0] - x, C[:, 1] - 800))) for x in (-250, 250)])}];
""" + "".join(scad_module(k, compact(*v), f"{len(v[1])} triangles") for k, v in M.items())
    open(SORTIE, "w").write(t); print({k: len(v[1]) for k, v in M.items()}, len(t) // 1000, "ko")
