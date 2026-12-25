#!/usr/bin/env python3
"""Pièces de la vue « roues » : jante alliage, jante tôle, enjoliveur, valve, capteur de pression, visserie, masses, kit anti-crevaison.

    python3 outils/roues_formes.py              # écrit scad/roues_formes.scad (pièces déjà calculées : cache)
    python3 outils/roues_formes.py capt valve   # refait seulement les pièces dont le nom commence ainsi

Repère : centre de la roue, Y = axe (+Y vers l'extérieur), X vers l'avant, Z vers le haut. Tout est modélisé monté. Unités : mm.
"""
import os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module, reunir, tube, bord
from freinage_formes import arrondi2, cyl, uni, oter, contourer, droit, polygone, boite, etrier, barre
from suspension_ar_formes import alleger, base, bouge, axe_y, prof, filet, six, sens, rev, rr2
from filtres_outils import ligne, secteur, courbe, tuyau, tore
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, "..", "scad", "roues_formes.scad")
CACHE = os.environ.get("ROUES_CACHE", os.path.expanduser("~/.cache/roues_formes.pkl"))
rad, deg = np.radians, np.degrees
def ss(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

# ================================================================ cotes communes
PCD, TROUS = 54., [54 + 72 * k for k in range(5)]       # 5 x 108, trous en face de ceux du moyeu de freinage_avant
AV = rad(18.); VO = (191., 46.5)                        # valve : angle, point de l'axe sur la paroi côté pneu (r, y)
ER, ET, EY = np.array([np.cos(AV), 0, np.sin(AV)]), np.array([-np.sin(AV), 0, np.cos(AV)]), np.array([0, 1., 0])
VW = -.6 * ER + .8 * EY; O_V = VO[0] * ER + VO[1] * EY
def valve(M): return base(M, O_V, ET, np.cross(VW, ET), VW)      # z local = axe de la tige, 0 sur la paroi côté pneu
def fondre(f, lo, hi, pas, err=.004, lmax=16):
    P, T = droit(contourer(f, lo, hi, pas)); n = len(T); P, T = alleger(P, T, err, lmax); print(f"   {n} -> {len(T)} triangles", flush=True); return P, T
def polaire(f, r, y, pa, pr, py, ra=190., dec=None, err=.02, lmax=26):
    """contourage en coordonnées de roue f(R, a, y) sur un tour complet, refermé sur lui-même ; dec(R) : cisaillement de y"""
    N = round(2 * np.pi * ra / pa); dec = dec or (lambda R: 0 * R)
    def carte(q): R = q[:, 1] * pr; return R, q[:, 0] * 2 * np.pi / N, q[:, 2] * py + dec(R)
    P, T = contourer(lambda q: np.maximum(f(*carte(q)), 9 * np.maximum(-1 - q[:, 0], q[:, 0] - N - 1)), (0, r[0] / pr, y[0] / py), (N, r[1] / pr, y[1] / py), 1.)
    T = T[(P[T][:, :, 0].min(1) > -.6) & (P[T][:, :, 0].max(1) < N + .8)]           # un tour exactement, sans les parois de fermeture
    R, a, h = carte(P); P = np.stack([R * np.cos(a), h, R * np.sin(a)], 1)
    for k in range(40):
        u, inv = np.unique(np.floor(P * 500 + k * .137).astype(np.int64), axis=0, return_inverse=True); inv = inv.reshape(-1)
        t = inv[T]; t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]; t = t[np.unique(np.sort(t, 1), axis=0, return_index=True)[1]]
        if len(bord(t)) == 0: break
    else: print("   ATTENTION : maillage non refermé", len(bord(t)))
    Q = np.zeros((len(u), 3)); Q[inv] = P; n = len(t); print(f"   {n} triangles à alléger", flush=True); Q, t = alleger(*droit((Q, t)), err, lmax); print(f"   {n} -> {len(t)} triangles", flush=True); return Q, t
class Section:
    """distance signée à un contour fermé (r, y), tabulée tous les 0,25 mm"""
    def __init__(s, V, pas=.25):
        V = np.array(V); s.o = V.min(0) - 12; s.pas = pas; s.n = np.ceil((V.max(0) + 12 - s.o) / pas).astype(int) + 1
        G = np.stack(np.meshgrid(*[s.o[i] + pas * np.arange(s.n[i]) for i in (0, 1)], indexing="ij"), -1).reshape(-1, 2); s.D = polygone(G[:, 0], G[:, 1], V).reshape(s.n)
    def __call__(s, r, y):
        u = np.clip((np.stack([r, y], 1) - s.o) / s.pas, 0, s.n - 1.001); i = u.astype(int); f = u - i; D = s.D; a, b = i.T
        return (D[a, b] * (1 - f[:, 0]) + D[a + 1, b] * f[:, 0]) * (1 - f[:, 1]) + (D[a, b + 1] * (1 - f[:, 0]) + D[a + 1, b + 1] * f[:, 0]) * f[:, 1]
def dvalve(R, a, y):
    """distance à l'axe de valve et abscisse le long de cet axe"""
    p = np.stack([R * np.cos(a), y, R * np.sin(a)], 1) - O_V; t = p @ VW; return np.linalg.norm(p - t[:, None] * VW, axis=1), t
def rep(a, n, a0): m = 2 * np.pi / n; return (a - rad(a0) + m / 2) % m - m / 2

# ================================================================ profil de jante 16 x 6,5 J, côté pneu, du rebord extérieur au rebord intérieur
PNEU = [(213, 94), (220.5, 93.2, 3.4), (220.5, 82.6, 5), (203.2, 82.55, 6.5), (201.6, 64, 3), (203.2, 59, 3), (201, 54, 3.5), (181, 39, 6), (181, -6, 9), (190.5, -18, 9),
        (192, -49, 7), (201, -55, 4), (203.2, -59.5, 3), (201.6, -64.5, 3), (203.2, -82.55, 6.5), (220.5, -82.6, 5), (220.5, -93.2, 3.4), (213, -94)]
DESSOUS = [(212.6, -90, 1.5), (209, -88.4, 4), (197, -88, 5), (196, -61, 4), (187, -50.5, 7), (185.2, -19, 8), (175.5, -7, 8), (175.5, 41.5, 6), (196.2, 57.1, 5), (196.6, 85.4, 1.2), (205.6, 86, 1.2), (207.6, 92.6, 1.5)]
_fa = [None]
def fut_a(R, y):
    _fa[0] = _fa[0] or Section(ligne(PNEU + DESSOUS + [(213, 94)], 1, 7)[:-1]); return _fa[0](R, y)

# ================================================================ jante alliage : cinq branches doubles en V, face tournée polie
_yf = np.polyfit([40, 70, 95, 130, 165, 197, 208], [72, 72.6, 74.4, 78, 82.4, 86, 86.8], 3)
def yf(R): return np.polyval(_yf, np.maximum(R, 40))
def dessin(R, a, e=0.):
    """contour des branches et du moyeu vu de face ; e : retrait"""
    ph = rep(a, 5, 18); s, q = R * np.sin(ph), R * np.cos(ph); t = np.clip((q - 58) / 142, 0, 1.1); c = 8 + 43 * t ** 1.3; k = np.cos(np.arctan(.39 * t ** .3))
    w = 5.2 + 3.4 * (1 - ss(60, 118, q)) + 4.2 * ss(165, 200, q); d = uni(7, (np.abs(s - c) - w) * k, (np.abs(s + c) - w) * k)
    return uni(9, np.maximum(d, 55 - q), R - 68) + e
def poche(R, a, r): b = rep(a, 5, 54); return np.hypot(R * np.cos(b) - PCD, R * np.sin(b)) - r
def corps_a(R, a, y):
    h = yf(R) - .5; d = dessin(R, a) - .13 * np.clip(h - y, 0, 40); b = 54.2 + 6 * ss(120, 195, R) - 14.2 * (1 - ss(74, 86, R))
    d = arrondi2(np.maximum(d, y - h), b - y, 4.5); d = arrondi2(d, R - 199, .01); d = uni(6, d, fut_a(R, y)); d = np.maximum(d, np.where(R < 196, y - h, -9))
    d = oter(.8, d, np.maximum(poche(R, a, 13.4), 55.2 - y)); d = oter(0, d, poche(R, a, 0) - np.clip(6.6 + (y - 49.2) * .577, 6.6, 10.1))
    b = rep(a, 5, 18); d = oter(2, d, arrondi2(np.hypot(R * np.cos(b) - 54, R * np.sin(b)) - 10.5, y - 60, 4))                      # évidements arrière, entre les trous
    d = oter(.6, d, np.maximum(R - 36.3, y - 57)); d = oter(.6, d, R - 31)                                                             # alésage, logement du cache-moyeu
    r, t = dvalve(R, a, y); d = uni(2, d, arrondi2(r - 10.6, np.abs(t - 2.7) - 2.65, .5)); d = np.where(r < 10.6, np.maximum(d, t - 5.35), d)
    return oter(.5, d, r - 5.75)
def j_alliage(): return polaire(corps_a, (29, 222), (-96, 96), 2.6, 1.8, 1.9, err=.045, lmax=34)
def j_polie():
    def f(R, a, y):
        d = np.minimum(dessin(R, a, 1.), arrondi2(R - 204.6, 197.6 - R, .5)); d = uni(5, dessin(R, a, 1.), np.abs(R - 201.1) - 3.5); d = arrondi2(d, R - 204.6, .3)
        d = oter(0, d, poche(R, a, 14.8), R - 34.9); return np.maximum(np.maximum(d, y - yf(R)), yf(R) - .7 - y)
    return polaire(f, (33, 207), (-1.05, .2), 1.7, 1.2, .35, dec=yf, err=.004, lmax=26)
def j_cache(): return axe_y(reunir(prof([(0, 73), (33.6, 73, .3), (33.6, 74.3, .8), (31, 75.8, 1.5), (27, 75.4, 1), (25.5, 74.6, .8), (12, 75.8, 6), (0, 76)], .5, 110, 4),
    *[secteur([(28.6, 60.5), (30.3, 60.5), (30.9, 62), (30.3, 64), (30.3, 73.2), (28.6, 73.2)], k * 45, k * 45 + 26, 60) for k in range(8)]), 0, 0, 0)

# ================================================================ jante tôle : fût roulé, voile embouti soudé dans le creux
def decal(C, d):
    t = np.gradient(C, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); return C + d * np.stack([t[:, 1], -t[:, 0]], 1)
def j_tole_fut():                                         # trou de valve percé dans scad/roues.scad
    C = ligne(PNEU, 1, 3); i = decal(C, 2.9); i = i if i[len(i) // 2, 0] < C[len(C) // 2, 0] else decal(C, -2.9)
    return axe_y(secteur([tuple(q) for q in np.vstack([C, i[::-1]])], n=104), 0, 0, 0)
def j_tole_voile():
    C = ligne([(33.8, 47.5), (34.4, 41.7, 3), (76, 41.7, 6), (90, 58, 9), (112, 64, 12), (147, 62.5, 12), (168, 55, 10), (176.3, 43, 7), (176.3, 15)], 3, 7); S = Section(np.vstack([decal(C, 1.55), decal(C, -1.55)[::-1]]))
    def f(R, a, y):
        b = rep(a, 5, 54); c = rep(a, 5, 18); u = np.hypot(R * np.cos(b) - PCD, R * np.sin(b)); g = rep(a, 10, 0)
        y = y - 3.2 * (1 - ss(13, 19, u)) - 4.5 * np.exp(-(R * c / 11) ** 2) * ss(50, 66, R) * (1 - ss(92, 108, R))                 # bossages de vis, nervures
        v = np.hypot(np.maximum(np.abs(R * np.sin(g)) - 7, 0), R * np.cos(g) - 131) - 10; y = y + 2.6 * (1 - ss(.5, 6, v))              # jours à bord tombé
        return oter(.5, oter(.5, S(R, y), v), u - np.clip(6.7 + (y - 40.2) * .577, 6.7, 10.5))
    return polaire(f, (31, 180), (12, 72), 2., 1.25, 1.1, ra=130, err=.07, lmax=34)

# ================================================================ enjoliveur : coque, jours à bord rentrant, ergots, cerclage
def e_coque():
    C = ligne([(0, 93), (30, 93, 6), (37, 97.5, 6), (70, 101, 20), (135, 103.5, 40), (188, 102.5, 14), (207, 99.5, 7), (213.5, 95.6)], 3, 7); S = Section(np.vstack([decal(C, 1.15) , decal(C, -1.15)[::-1]]))
    def f(R, a, y):
        g = rep(a, 9, 18); s = np.abs(R * np.sin(g)); q = R * np.cos(g); h = R * np.sin(rep(a, 9, 38)); k = ss(48, 85, R) * (1 - ss(180, 202, R))
        v = arrondi2(np.maximum(q - 183, 90 - q), (s - (7 + .25 * (q - 90))) * .97, 7)
        z = y - 3.6 * k * np.exp(-(h / 8) ** 2) + 1.3 * np.exp(-((R - 200) / 2) ** 2) + 1.2 * np.exp(-((R - 47) / 1.8) ** 2)              # arête des branches, filets circulaires
        d = np.minimum(S(R, z), np.maximum(np.abs(v + .8) - 1.4, np.abs(y - 96.6) - 6)); return np.maximum(d, -v - 2.2)                       # jours à bord rentrant
    return polaire(f, (0.8, 215), (89, 111), 1.8, 1.3, .9, ra=150, err=.035, lmax=34)
def e_ergots():
    E = [secteur([(194.5, 100), (194.5, 79), (196, 78), (199.6, 80.6), (199.6, 82), (197, 82.6), (197, 86.4), (199.4, 87.2), (199.4, 89), (197.2, 100.4)], b - 2.3, b + 2.3, 180) for b in np.arange(18, 378, 30.)]
    return axe_y(reunir(*E), 0, 0, 0)
def e_cerclage(): return axe_y(tore(198.7, 1.35, 84.5, n=150, m=10), 0, 0, 0)

# ================================================================ visserie (z local = axe, vers l'extérieur ; portée conique : petit diamètre en z = 0)
def tete(s, z0, z1): return reunir(prof([(0, z0), (10.9, z0), (10.9, z0 + 1.6), (8.6, z0 + 3.4), (0, z0 + 3.4)], .6, 44, 4), six(s, z0 + 2.6, z1, 1.2), prof([(0, z1 - .8), (6.6, z1 - .8), (5.9, z1 + .5), (0, z1 + .5)], .4, 32))
def tige(z0, z1): return reunir(bouge(filet(5.9, 0, z1 - z0 - 7, 1.25), (0, 0, z0)), prof([(0, z1 - 7.5), (5.4, z1 - 7.5), (5.9, z1 - 6.5), (5.9, z1), (0, z1)], 0, 40))
def v_conique(): return reunir(tige(-27, .4), rev([(0, 0), (6.5, 0), (9.85, 5.8), (9.85, 6.5), (0, 6.5)], 48), tete(17, 6.3, 20))
def v_spherique(): return reunir(tige(-27, .4), rev([(0, 0), (6.5, 0)] + [(12 * np.sin(t), 11 - 12 * np.cos(t)) for t in rad(np.linspace(33, 62, 9))] + [(10.6, 6.5), (0, 6.5)], 48), tete(17, 6.3, 20))
def v_plate(): return reunir(tige(-27, 6), tete(17, 5.8, 19.5))
def v_rondelle(): return prof([(6.3, 2.2), (13.4, 2.2), (13.4, 4.2), (11, 5.7), (6.3, 5.7)], .4, 72)
def v_ecrou(): return reunir(rev([(5.9, 0), (6.5, 0), (9.9, 5.9), (9.9, 7), (5.9, 7)], 72), prof([(5.9, 6.6), (11.8, 6.6), (11.8, 8.4), (9.6, 10), (5.9, 10)], .5, 60), six(19, 9.4, 21, 1.2, 5.9), prof([(5.9, 20), (9, 20), (8.9, 22.5, 2), (5.5, 26.4, 4), (0, 27.4), (0, 25.6), (5.9, 22)], .3, 60, 6))
def v_goujon(): return reunir(bouge(filet(5.85, 0, 34, 1.5), (0, 0, -16)), prof([(0, -17), (6.1, -17), (6.1, -15.5), (0, -15.5)], 0, 40), secteur([(0, -27), (6.6, -27), (6.6, -16.5), (0, -16.5)], n=80, mod=lambda r, z, t: r + (r > 5) * .35 * np.cos(20 * t)), prof([(0, -30), (9, -30), (9, -26.8), (0, -26.8)], .6, 48))
def au_trou(M, a, y=50.): return axe_y(M, PCD * np.cos(rad(a)), y, PCD * np.sin(rad(a)))
def vis(): return reunir(*[au_trou(v_conique(), a) for a in TROUS if a != 126])
def serie(M): return lambda: au_trou(M(), 54)
def code(x, z): a = np.arctan2(z, x); return np.hypot(x, z) - (6.3 + .85 * np.sin(5 * a) + .55 * np.sin(3 * a + .7))
def antivol():
    f = lambda p: oter(.25, arrondi2(np.hypot(p[:, 0], p[:, 1]) - 10.9, np.abs(p[:, 2] - 12.9) - 6.8, 1.1), np.maximum(np.abs(code(p[:, 0], p[:, 1])) - 1.1, 14 - p[:, 2]))
    return au_trou(reunir(tige(-27, .4), rev([(0, 0), (6.5, 0), (9.85, 5.8), (9.85, 6.5), (0, 6.5)], 48), fondre(f, (-11, -11, 6), (11, 11, 20), .5, .003, 8)), 126)
def cle():
    f = lambda p: np.minimum(np.maximum(np.abs(code(p[:, 0], p[:, 1])) - .85, np.abs(p[:, 2] - 18) - 3.8), arrondi2(np.hypot(p[:, 0], p[:, 1]) - 12.6, np.abs(p[:, 2] - 24) - 4, .8))
    return au_trou(reunir(fondre(f, (-13, -13, 14), (13, 13, 29), .5, .003, 8), prof([(11.4, 11), (12.6, 11), (12.6, 21), (11.4, 21)], .3, 72), prof([(0, 27), (11.2, 27), (10.4, 29.5), (0, 29.5)], .4, 60), six(19, 28.5, 46, 1.2)), 126)
def bague(): return axe_y(reunir(prof([(32.7, 40.4), (35.2, 40.4), (36.2, 41.6), (36.2, 55), (35.4, 56), (33.4, 56), (32.7, 55)], .3, 100), *[secteur([(35.9, 50), (36.28, 51), (36.28, 53), (35.9, 54)], b, b + 9, 130) for b in range(0, 360, 60)]), 0, 0, 0)

# ================================================================ capteur : boîtier (repère s, -y, h), circuit, pile, couvercle, tige et kit de valve
def pod(M): return base(M, 184 * ER + 16 * EY, ET, -EY, ER)
NZ = np.array([0, -.8, -.6]); NC = np.array([0, -23.7, 12.1])
def dnez(p): q = p - NC; t = q @ NZ; return np.linalg.norm(q - t[:, None] * NZ, axis=1), t
def contour(p, e=0): return rr2(p[:, 0], p[:, 1] - 1.5, 14 + e + .06 * np.minimum(p[:, 1], 0), 19 + e, 5.5 + e)
def c_boitier():
    def f(p):
        z = p[:, 2]; r, t = dnez(p); d = arrondi2(contour(p), np.abs(z - 4.75) - 4.75, 1.4)
        d = uni(3.5, d, arrondi2(r - 7.4, np.abs(t) - 1.5, .5), boite(p, (-9, -21, 2), (9, -15, 12.6), 1.6)); d = np.maximum(d, t - 1.5)
        for s in (-1, 1): d = uni(1.5, d, barre(p, (s * 6.5, -14, 11), (s * 6, -21.5, 11.5), 1.3, 1.2))
        d = oter(.4, d, np.maximum(np.maximum(contour(p, -1.6), 1.6 - z), -13.3 - p[:, 1])); d = oter(.3, d, r - 2.6); d = oter(.3, d, np.maximum(r - 4.4, np.minimum(t + 1.5, 9) ) * 1.)
        for y in (-6, 2, 10): d = uni(.8, d, arrondi2(np.abs(np.abs(p[:, 0]) - 13.6) - .7, np.maximum(np.abs(p[:, 1] - y) - .8, np.abs(z - 4.6) - 3.4), .3))
        return d
    return pod(fondre(f, (-16, -32, -1), (16, 22, 21), .55, .006, 10))
def c_couvercle():
    def f(p):
        z = p[:, 2]; d = arrondi2(contour(p, -.1), np.abs(z - 11.4) - 1.85, 1.); d = np.maximum(d, -14.8 - p[:, 1]); d = uni(1.2, d, arrondi2(contour(p, -4), np.abs(z - 13.2) - .7, .5) + 0 * z)
        d = np.maximum(d, -14.8 - p[:, 1]); q = np.hypot(p[:, 0], p[:, 1] - 13); d = uni(.6, d, arrondi2(q - 2.8, np.abs(z - 13.6) - .9, .3)); d = oter(.2, d, np.maximum(q - 1.1, 12.8 - z))
        return oter(.3, d, np.maximum(np.abs(np.hypot(p[:, 0], p[:, 1] - 0) - 7.2) - .35, 13.5 - z), np.maximum(contour(p, -2.6), z - 11))
    return pod(fondre(f, (-16, -16, 8), (16, 22, 16), .5, .006, 10))
def pave(c, t, r=.15): c, t = np.array(c, float), np.array(t, float) / 2; X = np.array([[sx, sy, sz] for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]) * t + c; return X, np.array([[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]])
def c_carte():
    f = lambda p: oter(0, np.maximum(contour(p, -2.1), np.maximum(np.abs(p[:, 2] - 6.9) - .5, -12.9 - p[:, 1])), np.hypot(np.abs(p[:, 0]) - 9.3, p[:, 1] - 17) - .8); return pod(fondre(f, (-13, -15, 6), (13, 20, 8), .5, .003, 12))
def c_puces(): return pod(reunir(pave((-3, -3, 8), (7, 7, 1.3)), pave((6.5, 4, 7.9), (4, 5, 1)), prof([(0, 7.4), (2.6, 7.4), (2.6, 9.6), (1.1, 9.6), (1.1, 9.2), (0, 9.2)], .1, 28) if 0 else pave((0, 13, 8.2), (5, 5, 1.7)), pave((7, -8, 7.7), (2.4, 3.4, .8))))
def c_metal():
    A = [pave((-3 + sx * 4, -3 + k * 1.1, 7.55), (1.2, .5, .3)) for sx in (-1, 1) for k in (-2.5, -1.5, -.5, .5, 1.5, 2.5)] + [pave((x, y, 7.7), (1.6, .9, .7)) for x, y in ((5, -2.5), (8.5, -3.5), (-7, 5.5), (-3, 5.5), (-8.5, 9), (-5.5, 11.5), (6, 9.5), (2.5, -10))]
    t = np.linspace(0, 6 * 2 * np.pi, 110); A += [tube(np.c_[-8.6 + t / t[-1] * 9 * 0 + .0 * t, -11 + t / t[-1] * 0 + 0 * t, 7.6 + 0 * t] + np.c_[t / t[-1] * 9, 1.1 * np.cos(t), .9 + 1.1 * np.sin(t)], .28, 6)]; return pod(reunir(*A))
def c_pile(): return pod(bouge(reunir(prof([(0, 1.9), (9.4, 1.9), (10, 2.5), (10, 5.1), (0, 5.1)], .35, 72), prof([(0, 1.7), (8.6, 1.7), (8.6, 2), (0, 2)], .1, 60)), (0, 3, 0)))
def c_vis(): return valve(reunir(bouge(filet(2.1, 0, 12, .8, ch=.4), (0, 0, -12.6)), fondre(lambda p: oter(.1, arrondi2(np.hypot(p[:, 0], p[:, 1]) - 3.9, np.abs(p[:, 2] + 11.7) - 1.6, .7), np.maximum(np.hypot(p[:, 0], p[:, 1]) - 1.75 - .35 * np.cos(6 * np.arctan2(p[:, 1], p[:, 0])), p[:, 2] + 11.4)), (-4, -4, -14), (4, 4, -10), .3, .002, 5)))
def gorges(r, z0, z1, pas, c): n = int((z1 - z0) / pas); return [w for k in range(n) for w in ((r - c, z0 + k * pas), (r, z0 + (k + .35) * pas), (r, z0 + (k + .65) * pas))] + [(r - c, z0 + n * pas)]
def c_tige():
    e = [(2.2, -7), (6.6, -7), (7, -6.6), (7, -4), (6.6, -3.6), (4.35, -3.6), (4.05, -3), (4.05, 5.5)] + gorges(4.05, 5.8, 17.8, 1., .55) + [(4.05, 18.4), (4.05, 26), (3.5, 27.2)] + gorges(3.85, 27.6, 36.8, .8, .4) + [(3.3, 37.6), (2.75, 37.8)]
    return valve(rev(e + [(2.75, 14), (1.5, 12.5), (1.5, 1), (2.2, .5)], 48))
def k_joint(): return valve(prof([(4.12, -3.55), (8.6, -3.55, .8), (9, -1.4, 1), (8.4, -.4, .3), (5.7, -.4, .3), (5.65, 4.6, .8), (4.12, 4.9)], .3, 60, 4))
def k_rondelle(): return valve(prof([(4.2, 5.4), (8.9, 5.4), (8.9, 6.6), (4.2, 6.6)], .3, 60))
def k_ecrou(): return valve(reunir(prof([(4.1, 6.65), (7.6, 6.65), (7.6, 8.4), (4.1, 8.4)], .5, 60), six(12, 8, 14.6, .9, 4.1), prof([(4.1, 14.2), (5.7, 14.2), (5.2, 16.4), (4.1, 16.4)], .4, 48)))
def k_obus(): return valve(reunir(rev([(0, 33)] + [(1.9, 33)] + gorges(2.65, 33.2, 36.8, .6, .35) + [(2.2, 37.1), (0, 37.1)], 36), prof([(0, 36.9), (.62, 36.9), (.62, 39.6), (0, 39.8)], .1, 20), prof([(0, 26), (1.5, 26), (1.5, 33.2), (0, 33.2)], .2, 28), prof([(0, 15), (.6, 15), (.6, 26.4), (0, 26.4)], 0, 16), prof([(0, 14.6), (1.6, 14.6), (1.6, 15.8), (0, 15.8)], .2, 24), tube([(1.45 * np.cos(t), 1.45 * np.sin(t), 15.9 + 6.8 * t / 44) for t in np.linspace(0, 44, 130)], .22, 6)))
def k_obus_joint(): return valve(prof([(1.4, 28), (2.3, 28.2), (2.65, 31), (2.3, 31.8), (1.4, 31.8)], .2, 36))
def k_bouchon():
    m = lambda r, z, t: r - (r > 4.7) * .32 * np.clip(np.cos(18 * t), -.3, 1) * ss(29.5, 31, z) * (1 - ss(37, 38.6, z)); P = ligne([(3.95, 28.4), (5.2, 28.4, .5), (5.2, 41, 1.6), (2.8, 42, .8), (0.05, 42)], .3, 5); P = np.vstack([P[:4], [[5.2, z] for z in (29.5, 30, 31, 37, 38, 38.8)], P[4:]])
    return valve(secteur([tuple(p) for p in P] + [(.05, 40.4), (3.95, 40.4)], n=108, mod=m))

# ================================================================ valve caoutchouc à encliqueter (jante tôle de 2,9 mm)
def w_corps(): return valve(prof([(2.4, -6.5), (7.4, -6.5, .8), (9.2, -4.6, 1), (9.2, -.9, 1), (8.6, -.02, .3), (5.65, -.02, .3), (5.65, 2.95, .3), (7.3, 3.4, .8), (7, 6.4, 1.4), (5.6, 13, 3), (5.1, 26, .5), (4.7, 27, .6), (2.4, 27)], .4, 64, 5))
def w_tige(): return valve(rev([(1.4, -7.4), (2.35, -7.4), (2.35, 26.6), (3.4, 27.05), (3.4, 27.6)] + gorges(3.85, 27.8, 37, .8, .4) + [(3.2, 37.6), (2.7, 37.7), (2.7, 14), (1.4, 12)], 48))

# ================================================================ masses
def arc(f, r, b, y, pas, err): return fondre(f, (r[0] * np.cos(b) - 2, y[0], -r[1] - 2), (r[0] * 0 + r[1] * np.sin(b) + 2, y[1], -r[0] * np.cos(b) + 3), pas, err, 14)
def m_adhesives():
    A = []
    for k in range(6): A.append(base(fondre(lambda p: arrondi2(rr2(p[:, 0], p[:, 1], 9.3, 6.6, 1.5), np.abs(p[:, 2]) - 1.7, .8), (-10, -7, -2), (10, 7, 2), .8, .003, 12), *seg_m(k, 172.95)))
    return reunir(*A)
def seg_m(k, r): b = rad(198 + (k - 2.5) * 6.5); er = np.array([np.cos(b), 0, np.sin(b)]); et = np.array([-np.sin(b), 0, np.cos(b)]); return r * er + 17 * EY, et, np.cross(-er, et), -er
def m_ruban(): return axe_y(secteur([(174.75, 9.9), (175.45, 9.9), (175.45, 24.1), (174.75, 24.1)], 162 - 20.3, 162 + 20.3, 300), 0, 0, 0)
def m_frapper():
    def f(p):
        R = np.hypot(p[:, 0], p[:, 2]); s = R * np.arctan2(p[:, 0], -p[:, 2]); y = p[:, 1]; return oter(.3, arrondi2(arrondi2(np.abs(s) - 21, np.abs(R - 212.4) - 5.6, 3.5), np.abs(y - 97.4) - 2.7, 1.6), np.maximum(np.abs(s) - 6.2, 216 - R + 0 * y))
    return fondre(f, (-23, 93, -220), (23, 101, -200), .8, .004, 12)
def m_agrafe():
    C = ligne([(213.5, 100.6), (219, 100.7, 2), (222.6, 96, 3), (222.9, 86, 3), (219.5, 80.9, 2), (212, 80.9)], 1, 5); return axe_y(secteur(np.vstack([C, decal(C, .9)[::-1]]), 90 - 1.55, 90 + 1.55, 900), 0, 0, 0)

# ================================================================ kit anti-crevaison (repère : x vers la droite de l'écran, -y vers la caméra, z = 0 au sol)
KU = np.array([-.655, .755, 0]) / np.hypot(.655, .755); KO = np.array([-205., 262., -220.5])
def kit(M): return base(M, KO, KU, np.cross((0, 0, 1.), KU), (0, 0, 1.))
def en_facade(M, x, z, y=-31.): return base(M, (x, y, z), (1, 0, 0), (0, 0, 1), (0, -1, 0))
def q_corps():
    def f(p):
        x, y, z = p.T; d = arrondi2(rr2(x, z - 57, 74, 53, 20), np.abs(y) - 31 + .00035 * (x * x), 7)
        d = oter(1.2, d, np.maximum(np.abs(rr2(x, z - 57, 66, 45, 14)) - .7, -y - 40 + 0 * x) + 0 * z) if 0 else d
        d = oter(.8, d, np.abs(y - 2) + np.maximum(-d - 1.2, 0) - .7)                                                             # plan de joint des coques
        d = oter(1.2, d, np.maximum(np.hypot(x + 32, z - 68) - 27.6, y + 27.5))                                                    # logement du manomètre
        for k in range(6): d = oter(.6, d, np.maximum(np.maximum(np.abs(z - 34 - 7 * k) - 1.6, np.abs(x - 34) - 21 + 0 * z), y + 25))    # ouïes
        d = oter(1, d, np.maximum(rr2(x + 32, z - 24, 14, 9.5, 2), y + 26))
        for sx in (-1, 1): d = uni(2, d, cyl(p, 2, (sx * 50, 0), 8, 0, 8, 1.5))
        return uni(3, d, boite(p, (-34, -8, 106), (34, 8, 121), 6)) if 0 else oter(1.5, d, boite(p, (-30, -10, 104), (30, 10, 125), 2))
    return kit(fondre(f, (-76, -33, -1), (76, 33, 112), 1.5, .02, 22))
def q_noirs():
    g = lambda M: en_facade(M, -32, 68); H = courbe([(74, 0, 40), (92, 0, 38), (112, -8, 60), (112, -10, 100), (92, -6, 132), (40, 0, 145), (-40, 0, 148), (-88, 0, 158), (-110, 0, 157), (-117.6, 0, 148), (-118, 0, 136)], 90)[0]
    G = courbe([(72, 8, 20), (86, 7, 16), (98, -14, 5), (84, -44, 3.2), (34, -46, 3), (6, -58, 4), (28, -69, 9), (50, -70, 11.5), (66, -70, 11.5)], 80)[0]
    return kit(reunir(tube(H[::2], 4.6, 16), tube(G[::2], 2.6, 10), g(prof([(23.4, -4), (27.2, -4), (27.2, 2.4), (25.2, 3.4), (23.4, 1)], .6, 84)), en_facade(fondre(lambda p: arrondi2(rr2(p[:, 0], p[:, 1], 13, 8.5, 1.5), p[:, 2] - 1.6 - .11 * p[:, 0], .8) * 1. if 0 else np.maximum(arrondi2(rr2(p[:, 0], p[:, 1], 13, 8.5, 1.5), p[:, 2] - 1.8 - .12 * np.abs(p[:, 0]), .7), -5 - p[:, 2]), (-14, -10, -6), (14, 10, 5), .8, .004, 12), -32, 24),
        base(reunir(prof([(0, 0), (9, 0), (10.6, 4), (10.6, 30), (9.6, 33), (0, 33)], 1, 48, 4), prof([(0, 33), (7.8, 33), (7.8, 47), (6.5, 49), (0, 49)], .6, 40), *[secteur([(10.4, 8 + 4 * k), (11.2, 8.6 + 4 * k), (11.2, 10 + 4 * k), (10.4, 10.6 + 4 * k)], n=60) for k in range(5)]), (64, -70, 11.5), (0, 1, 0), (0, 0, 1), (1, 0, 0))))
def q_metal(): return kit(reunir(base(prof([(0, 48.5), (3, 48.5), (3, 52), (1.6, 54), (0, 54)], .6, 32), (64, -70, 11.5), (0, 1, 0), (0, 0, 1), (1, 0, 0)), *[base(ruban_c(), (64 + 38, -70 + s * 7.6, 11.5), (1, 0, 0), (0, s, 0), (0, 0, s)) for s in (-1, 1)], base(reunir(prof([(0, -1), (6.4, -1), (6.4, 9), (0, 9)], .6, 40), six(12, 8, 13, .8)), (72.5, 0, 40), (0, 1, 0), (0, 0, 1), (1, 0, 0))))
def ruban_c(): return tube([(-4, -.6, 0), (0, 1.2, 0), (5, 1.4, 0), (9, -.4, 0)], 1.1, 8)
def q_cadran(): return kit(en_facade(prof([(0, -3.4), (23.5, -3.4), (23.5, -1), (0, -1)], .1, 72), -32, 68))
def q_reperes():
    A = []
    for k in range(25):
        b = rad(225 - k * 11.25); L = 5 if k % 4 == 0 else 2.6; c, s = np.cos(b), np.sin(b); X = pave((0, 0, 0), (L, 1.1 if k % 4 == 0 else .6, .3)); A.append(base(X, ((20.5 - L / 2) * c, (20.5 - L / 2) * s, -.9), (c, s, 0), (-s, c, 0), (0, 0, 1)))
    return kit(en_facade(reunir(*A), -32, 68))
def q_aiguille(): b = rad(135); c, s = np.cos(b), np.sin(b); return kit(en_facade(reunir(base(pave((6, 0, 0), (20, 1.3, .5)), (0, 0, 0), (c, s, 0), (-s, c, 0), (0, 0, 1)), prof([(0, -1), (2.6, -1), (2.6, .7), (0, .7)], .2, 30)), -32, 68))
FX = -118.
def flac(M): return kit(bouge(M, (FX, 0, 0)))
def f_corps():
    P = ligne([(0, 1.6), (22, 1.6, 2), (24, 0, 1.5), (31, 0, 3), (33, 4, 3), (33, 14, 1), (32.2, 15.5, 1), (32.2, 78, 1), (33, 79.5, 1), (33, 88, 12), (17, 106, 7), (15, 108, 1), (15, 116), (0, 116)], 1, 6); return flac(rev([tuple(p) for p in P], 96))
def f_etiquette(): return flac(secteur([(32.25, 20), (32.65, 20), (32.65, 74), (32.25, 74)], 180, 360, 110))
def f_bouchon():
    m = lambda r, z, t: r - (r > 17.5) * .5 * np.clip(np.cos(28 * t), -.4, 1) * (1 - ss(119, 121, z)); return flac(reunir(secteur([(15.1, 107.5), (18.4, 107.5), (18.6, 108.5), (18.6, 119), (18.6, 121), (18, 123.5), (15, 125), (0, 125), (0, 116.2), (15.1, 116.2)], n=168, mod=m), prof([(0, 124), (8, 124), (7.4, 130), (5.2, 131), (5.2, 137), (0, 137)], .7, 40), base(prof([(0, 0), (6, 0), (6, 20), (4.4, 21), (4.4, 28), (0, 28)], .6, 32), (0, 0, 121), (0, 1, 0), (0, 0, 1), (1, 0, 0)) if 0 else prof([(0, 124), (8, 124), (8, 125), (0, 125)], .1, 40)))
def f_flexible():
    C = courbe([(FX, -10, 122), (FX, -30, 122), (FX - 6, -48, 108), (FX - 26, -52, 60), (FX - 30, -50, 18), (FX - 12, -56, 5), (FX + 18, -62, 4.4)], 60)[0]; return kit(tube(C, 3.6, 16))
def f_embout(): return kit(base(reunir(prof([(0, -4), (5, -4), (5, 6), (6.6, 8), (6.6, 22), (5.4, 23.5), (0, 23.5)], .6, 36), *[secteur([(6.4, 10 + 3 * k), (7.1, 10.5 + 3 * k), (7.1, 11.5 + 3 * k), (6.4, 12 + 3 * k)], n=44) for k in range(4)]), (FX + 18, -62, 7.4), (0, .97, .24) if 0 else (0, 1, 0), (0, 0, 1), (1, 0, 0)))

# ================================================================ contexte : disque simplifié et étrier allégé, cotes de freinage_avant (décalées de 4 mm)
def x_disque():
    P = [(76, 33.2), (76, 21.5), (75.6, 18), (90.5, 18), (149.4, 18), (150, 17.4), (150, 9.6), (149.4, 9), (143, 9), (143, -1), (149.4, -1), (150, -1.6), (150, -9.4), (149.4, -10), (89, -10), (86, -8), (86, -1.6), (92, -1), (92, 9), (69.6, 10), (69.6, 33.2)]; return axe_y(rev(P, 120), 0, 0, 0)
def x_ailettes(): return reunir(*[base(pave((117, 0, 0), (52, 3.4, 10.2)), (0, 4, 0), (np.cos(b), 0, np.sin(b)), (np.sin(b), 0, -np.cos(b)), (0, 1, 0)) for b in rad(np.arange(0, 360, 10))])
def x_etrier(): return bouge(fondre(etrier, (90, -95, -100), (175, 48, 100), 2.6, .06, 26), (0, 4, 0))

PIECES = dict(j_alliage=j_alliage, j_polie=j_polie, j_cache=j_cache, j_tole_fut=j_tole_fut, j_tole_voile=j_tole_voile, e_coque=e_coque, e_ergots=e_ergots, e_cerclage=e_cerclage, vis=vis, v_spherique=serie(v_spherique), v_plate=serie(v_plate),
    v_rondelle=serie(v_rondelle), v_ecrou=serie(v_ecrou), v_goujon=serie(v_goujon), antivol=antivol, cle=cle, bague=bague, c_boitier=c_boitier, c_couvercle=c_couvercle, c_carte=c_carte, c_puces=c_puces, c_metal=c_metal, c_pile=c_pile, c_vis=c_vis, c_tige=c_tige,
    k_joint=k_joint, k_rondelle=k_rondelle, k_ecrou=k_ecrou, k_obus=k_obus, k_obus_joint=k_obus_joint, k_bouchon=k_bouchon, w_corps=w_corps, w_tige=w_tige, m_adhesives=m_adhesives, m_ruban=m_ruban, m_frapper=m_frapper, m_agrafe=m_agrafe,
    q_corps=q_corps, q_noirs=q_noirs, q_metal=q_metal, q_cadran=q_cadran, q_reperes=q_reperes, q_aiguille=q_aiguille, f_corps=f_corps, f_etiquette=f_etiquette, f_bouchon=f_bouchon, f_flexible=f_flexible, f_embout=f_embout, x_disque=x_disque, x_ailettes=x_ailettes, x_etrier=x_etrier)
# allégement final : (erreur admise, mm²  ; plus grande arête, mm)
FINAL = dict(j_alliage=(.19, 48), j_tole_voile=(.17, 48), j_tole_fut=(.02, 40), j_polie=(.01, 40), e_coque=(.12, 48), vis=(.0005, 9), antivol=(.0005, 9), cle=(.0005, 9), v_ecrou=(.001, 10), v_spherique=(.0005, 9), v_plate=(.0005, 9), f_corps=(.02, 30),
    q_noirs=(.03, 20), q_corps=(.06, 40), w_corps=(.002, 9), k_bouchon=(.0008, 8), k_obus=(.0003, 5), f_bouchon=(.004, 12), f_flexible=(.01, 16), x_etrier=(.3, 40), x_disque=(.02, 40), j_cache=(.004, 20), bague=(.002, 20), e_cerclage=(.004, 14), c_vis=(.0005, 5))
def final(k, M):
    P, T = M
    if k not in FINAL: return P, T
    u, i = np.unique(np.round(P, 4), axis=0, return_inverse=True); T = i.reshape(-1)[T]; T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]
    Q, R = alleger(u, T, *FINAL[k]); print(f"   {k} : {len(T)} -> {len(R)}", flush=True); return Q, R
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for k, f in PIECES.items():
        if not any(k.startswith(v) for v in voulu) if voulu else k in M: continue
        t = time.time(); P, T = f(); M[k] = (np.asarray(P, float), np.asarray(T)); print(f"{k}: {len(T)} triangles, {time.time() - t:.1f} s", flush=True); pickle.dump(M, open(CACHE, "wb"))
    if any(k not in M for k in PIECES): print("reste à faire :", *[k for k in PIECES if k not in M]); return
    M = {k: final(k, M[k]) for k in PIECES}; pickle.dump(M, open(CACHE.replace('.pkl', '_final.pkl'), 'wb')); print("total", sum(len(m[1]) for m in M.values()), "triangles")
    txt = "// Fichier produit par outils/roues_formes.py : ne pas modifier à la main.\n" + "".join(scad_module("rdm_" + k, m, f"{len(m[1])} triangles") for k, m in M.items())
    if not os.path.exists(SORTIE) or open(SORTIE).read() != txt: open(SORTIE, "w").write(txt)
if __name__ == "__main__": main()
