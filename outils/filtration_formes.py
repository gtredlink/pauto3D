#!/usr/bin/env python3
"""Pièces de la vue « filtration » : filtre à air et son boîtier, filtre d'habitacle, filtre à huile à visser et à élément,
filtre à carburant en ligne.

    python3 outils/filtration_formes.py              # écrit scad/filtration_formes.scad et scad/filtre_habitacle_formes.scad
    python3 outils/filtration_formes.py bac couv     # refait seulement ces pièces (les autres viennent du cache)

Repère véhicule : X vers l'avant, Y vers la gauche, Z vers le haut ; sol de présentation à z = 0. Tout est modélisé monté.
Les ouvertures en coupe sont tournées vers la caméra de la vue. Unités : mm.
"""
import os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module, reunir, boite as pave
from freinage_formes import arrondi2, cyl, plaque, uni, oter, contourer, droit
from suspension_ar_formes import alleger, base, bouge, tourne, vis, filet, six, rr2, sens
import suspension_ar_formes as outil
from filtres_outils import *
ICI = os.path.dirname(os.path.abspath(__file__)); SCAD = os.path.join(ICI, "..", "scad")
CACHE = os.environ.get("FILTRES_CACHE", os.path.expanduser("~/.cache/filtration_formes_b.pkl"))

# ================================================================ implantation
AIR = (0., 0., 16.)                       # filtre à air : centre du dessous du bac
HAB = (-205., -250., 0.)                  # filtre d'habitacle, posé à plat
OS = (222., -92., 50.)                    # filtre à visser : centre de la portée de joint, axe vers +X
OE = (335., 155., 0.)                      # boîtier à élément : centre du dessous, axe vertical
CARB = (185., -232., 44.)                 # filtre à carburant : centre, axe X, sortie côté +X
VX, VC = 245., 141.                       # directions de coupe : axe vertical (plan XY), axe couché (plan YZ)
def couche(M, o, s=1): return base(M, o, (0, s, 0), (0, 0, 1), (s, 0, 0))      # z local -> s*X, angle 0 -> s*Y, 90 -> +Z
def ouvert(c, demi): return dict(a0=c + demi, a1=c + 360 - demi)               # secteur conservé
def visl(*a):                                # visserie courante, facettes réduites
    outil.LEGER = True
    try: return vis(*a)
    finally: outil.LEGER = False
def fondre(f, lo, hi, pas, err=.02, lmax=40):
    P, T = droit(contourer(f, lo, hi, pas)); n = len(T); P, T = alleger(P, T, err, lmax); print(f"   {n} -> {len(T)} triangles", flush=True); return P, T

# ================================================================ BOÎTIER DE FILTRE À AIR (repère local : dessous du bac à z = 0)
A, B, RC, ZJ, EJ = 133., 98., 26., 90., 5.              # demi-côtés au plan de joint, rayon d'angle, plan de joint, joint écrasé
SX, SY, SZ = -A, 0., 139.                               # sortie d'air du couvercle, vers -X
def fenetre(p, z0): x, y, z = p.T; return np.maximum(rr2(x, z - z0 - 100, 44, 100, 12), y + 56)
def bac(p):
    x, y, z = p.T; dep = (ZJ - z) * .06; q = rr2(x, y, A, B, RC) + dep
    ext = arrondi2(q, -z, 13); inte = arrondi2(q + 3.1, 3.1 - z, 11)
    ov = rr2(y - 12, z - 38, 44, 21, 17)
    ext = uni(7, ext, np.maximum(ov, np.abs(x - 152) - 32)); inte = np.minimum(inte, np.maximum(ov + 2.7, np.abs(x - 155) - 40))
    # nervures verticales, plus hautes sous la bride
    h = 1 + 6.5 * np.clip((z - 8) / 78, 0, 1); xr = np.abs((x + 11) % 22 - 11); yr = np.abs((y + 11) % 22 - 11)
    nx = np.maximum(np.maximum(xr - 1.15, np.abs(x) - 118), np.where(np.abs(np.abs(x) - 88) < 13, 9., -9.)); ny = np.maximum(np.maximum(yr - 1.15, np.abs(y) - 72), np.where((x > 0) & (np.abs(y - 12) < 50) & (z < 66), 9., -9.))
    ner = np.maximum(np.maximum(np.minimum(np.where(np.abs(y) > B - 14, nx, 9.), np.where(np.abs(x) > A - 14, ny, 9.)), q - h), np.maximum(8 - z, z - ZJ + 2))
    bri = arrondi2(rr2(x, y, A + 9, B + 9, RC + 9), np.abs(z - ZJ + 1.7) - 1.7, .8)
    bou = np.maximum(np.abs(ov + 1.2) - 2.9, np.abs(x - 181) - 2.6)                # bourrelet de l'entrée
    d = uni(2.5, ext, bri); d = uni(1.5, d, ner); d = uni(2, d, bou)
    for cx, cy in PLOTS: d = uni(4, d, cyl(p, 2, (cx, cy), 9, -3, 12, 1))
    d = np.maximum(d, z - ZJ); d = oter(0, d, inte)
    return oter(0, d, fenetre(p, 34))
PLOTS = [(-96., -62.), (-96., 62.), (100., 0.)]
def g_bac(): return bouge(fondre(bac, (-A - 10, -B - 10, -3), (185, B + 10, ZJ), 1.5, .05, 60), AIR)
def g_plots():
    M = []
    for x, y in PLOTS: M.append(bouge(bague([(0, -3), (6.5, -3), (6.5, -6), (10.5, -6), (11.5, -9), (9.5, -12.5), (8, -16), (0, -16)], r=1, n=30, k=2), (x, y, 0)))
    return bouge(reunir(*M), AIR)
ZT = ZJ + EJ
def couv(p):
    x, y, z = p.T; dep = (z - ZT) * .10; q = rr2(x, y, A, B, RC) + dep; zt = 163 - .11 * x - 9 * (y / B) ** 2
    ext = arrondi2(q, z - zt, 20); inte = arrondi2(q + 3.1, z - zt + 3.1, 17)
    rs = np.hypot(y - SY, z - SZ); ext = uni(16, ext, np.maximum(rs - 36, np.abs(x + 150) - 29)); inte = np.minimum(inte, np.maximum(rs - 33, np.abs(x + 160) - 42))
    haut = z - zt; yr = np.abs((y + 13) % 26 - 13); xr = np.abs(np.abs(x - 4) - 52)
    ner = np.maximum(np.minimum(np.maximum(yr - 1.4, np.maximum(np.abs(y) - 66, np.abs(x - 6) - 104)), np.maximum(xr - 1.4, np.abs(y) - 66)), np.maximum(haut - 2.8, -haut - 2.5))
    lat = np.maximum(np.maximum(np.abs((x + 11) % 22 - 11) - 1.15, np.where(np.abs(np.abs(x) - 88) < 14, 9., np.abs(x) - 112)), np.maximum(q - 7.5 * np.clip((ZT + 34 - z) / 34, 0, 1) + 2, np.maximum(z - ZT - 36, 70 - np.abs(y))))
    bri = arrondi2(rr2(x, y, A + 9, B + 9, RC + 9), np.abs(z - ZT - 1.7) - 1.7, .8)
    bou = np.maximum(np.abs(rs - 35.6) - 1.9, np.abs(x + 174.5) - 2.2)
    d = uni(2.5, ext, bri); d = uni(3.5, d, ner); d = uni(1.5, d, lat); d = uni(1.5, d, bou)
    d = np.maximum(d, ZT - z); d = oter(0, d, inte)
    return oter(0, d, fenetre(p, 34))
def g_couv(): return bouge(fondre(couv, (-180, -B - 10, ZT), (A + 10, B + 10, 184), 1.5, .05, 60), AIR)
def clip():
    """agrafe à ressort en tôle, u vers l'extérieur, z depuis le plan de joint ; bord de bride à u = 0"""
    L = [(-4.6, 8.95), (-4.6, 10.2, .6), (-1.2, 11.2, 1.5), (2.4, 9.8, 2.5), (5.6, 1, 6), (4.2, -7, 3), (1.4, -8.6, 1.5), (-3.2, -4.9, 1.2), (-5.4, -4.0)]
    M = [ruban(ligne(L, 2, 6), 1.1, 17), ruban(ligne([(5.0, -2.5), (6.4, -9, 4), (12.5, -17, 3), (15.6, -17.6)], 3, 6), 1.1, 13), ruban(ligne([(5.0, 7.0), (6.9, 1.5, 6), (6.1, -4)], 5, 6), 1.0, 4)]
    return reunir(*M)
def clips(s): return reunir(*[bouge(base(clip(), (x, s * (B + 9), ZJ), (0, s, 0), (-s, 0, 0), (0, 0, 1)), AIR) for x in (-88, 88)])
def g_clips_av(): return clips(-1)
def g_clips_ar(): return clips(1)

# ---------------- élément : média plissé, colle, joint polyuréthane
MA, MB = 117., 82.
def g_air_plis():
    C = zigzag(2 * MA - 1, 64, ZJ - 46, ZJ + EJ - 1.5, .9); P, T = feuille(C, -.25, .25, -MB, MB)
    return bouge(sens((np.c_[P[:, 0], -P[:, 2], P[:, 1]], T)), AIR)
def g_air_colle():
    return bouge(reunir(*[pave((0, y, z), (2 * MA - 2, 1.5, 1.5), .4) for y in (-41, 0, 41) for z in (ZJ - 46.2, ZJ + EJ - 1.4)]), AIR)
def g_air_pu():
    p = [(-1.5, ZJ - 14), (2.4, ZJ - 14), (3.2, ZJ - 12.5), (4, ZJ - 1.2), (5.2, ZJ + .2), (13, ZJ + .2), (22, ZJ + .2), (22.8, ZJ + .9), (22.8, ZJ + 4.2), (22, ZJ + 5), (17, ZJ + 5), (15, ZJ + 5), (5, ZJ + 5), (3, ZJ + 6.4), (.6, ZJ + 6.4), (-1.5, ZJ + 5)]
    return bouge(cadre(p, MA, MB, 4, 9), AIR)

# ================================================================ DURITE D'ADMISSION À SOUFFLET
def g_durite():
    C, s = courbe([(-153, 0, SZ), (-184, 0, SZ), (-206, 1, SZ), (-240, 12, SZ + 3), (-262, 27, SZ + 7), (-282, 44, SZ + 11)], 100)
    L = s[-1]; k = np.clip(np.minimum(s - 31, L - 30 - s) / 3, 0, 1); w = 3.4 * k * (1 - np.cos((s - 31) * 2 * np.pi / 9.6)) - 1.2 * k
    bout = 1.2 * np.exp(-((s - 0) / 1.6) ** 2) + 1.2 * np.exp(-((s - L) / 1.6) ** 2)
    return bouge(tuyau(C, 39.4 + w - bout * .6, 36.1 + w * .95 * (k > 0), 40), AIR)
def collier(r):
    """collier à vis sans fin, axe z, tête côté +x"""
    M = [secteur(lisser([(r, -4.5), (r + .8, -4.5), (r + .8, 4.5), (r, 4.5)], .2, 2), 0, 360, 80), bouge(pave((0, 0, 0), (5.6, 13, 11), 1.4), (r + 3.4, 0, 0)),
         base(visl(5.5, 12, 7, 5, 1.4, 4.6), (r + 3.9, 8.5, 0), (1, 0, 0), (0, 0, -1), (0, 1, 0)), pave((r + 1.4, -15, 0), (1, 18, 8.6), .3)]
    return reunir(*M)
def g_colliers():
    c, s = np.cos(np.radians(40)), np.sin(np.radians(40)); u = np.array([0, -c, s]); w = np.array([-1., 0, 0])
    C, x = courbe([(-153, 0, SZ), (-184, 0, SZ), (-206, 1, SZ), (-240, 12, SZ + 3), (-262, 27, SZ + 7), (-282, 44, SZ + 11)], 130)
    i = int(np.argmin(np.abs(x - x[-1] + 13))); t = C[i + 1] - C[i - 1]; t /= np.linalg.norm(t); v = u - t * (u @ t); v /= np.linalg.norm(v)
    return bouge(reunir(base(collier(39.5), (-165, 0, SZ), u, np.cross(w, u), w), base(collier(39.5), C[i], v, np.cross(t, v), t)), AIR)

# ================================================================ FILTRE À HUILE À VISSER (local : portée du joint sur le support à z = 0, culot vers +z)
def os_(M): return couche(M, OS)
CO = ouvert(VC, 50)
def can_mod(r, z, t): return r - .75 * (1 + np.cos(15 * t)) * np.exp(-((z - 86.5) / 5.5) ** 2) * (r > 20)
def g_os_corps():
    return os_(tole([(34.4, 5.2), (35.2, 1.7, 1), (38.9, 1.7, 1.6), (39.4, 5.6, 1.6), (38, 7.6, 1), (38, 80, 0), (38, 84, 2), (35.4, 90.2, 5), (24, 94.2, 6), (0, 95.2)], .9, **CO, n=120, mod=can_mod, k=4))
def g_os_plaque():
    def f(p):
        x, y, z = p.T; r = np.hypot(x, y); d = arrondi2(r - 35.6, np.abs(z - 4.9) - 1.7, .5); d = uni(2, d, arrondi2(r - 12.4, np.abs(z - 9) - 5.5, .6))
        d = oter(0, d, r - 9.55)
        for i in range(8): a = np.radians(45 * i + 10); d = oter(0, d, np.hypot(x - 20.4 * np.cos(a), y - 20.4 * np.sin(a)) - 3.7)
        al = np.abs((np.arctan2(y, x) - np.radians(VC) + np.pi) % (2 * np.pi) - np.pi); e = np.radians(44)          # échancrure de coupe : montre le clapet
        return oter(0, d, np.maximum(np.where(al < np.pi / 2 + e, r * np.sin(al - e), r), 14.5 - r))
    M = fondre(f, (-36, -36, 3), (36, 36, 15), .75, .006, 16)
    return os_(reunir(M, bague([(26.6, .9), (27.4, .9), (27.4, 3.3), (26.6, 3.3)], r=.2, **ouvert(VC, 44)), bague([(33.6, 1.1), (34.4, 1.1), (34.4, 3.3), (33.6, 3.3)], r=.2, **ouvert(VC, 44))))
def g_os_joint(): return os_(bague([(27.6, .0), (33.4, .0), (33.4, 3.2), (27.6, 3.2)], r=.8, n=72))
def g_os_clapet():                         # anti-retour : jupe souple plaquée sur les trous d'entrée
    return os_(secteur(lisser([(12.5, 8.2), (14, 8.2), (25.6, 6.75), (26.4, 7.0), (26.2, 8.0), (15.6, 10.6), (14.4, 14.4), (12.5, 14.4)], .5, 3), n=80, **ouvert(VC, 14)))
CF = ouvert(VC, 43); CM = ouvert(VC, 38); CT = ouvert(VC, 30)
def g_os_flasques():
    bas = tole([(12.6, 14.6), (33.2, 14.6, 1), (33.8, 18.6)], .7, n=110, **CF); haut = tole([(33.8, 74), (33.2, 78, 1), (7, 78)], .7, n=110, **CF)
    return os_(reunir(bas, haut))
def g_os_media(): return os_(plis_radiaux(15.3, 32.6, 54, 15.5, 77.1, .5, **CM))
def g_os_tube(): return os_(tube_perfore(13.4, .7, 15.6, 77, 12, 9, 2.0, **CT))
def g_os_derivation():                     # clapet de dérivation : cage emboutie sous le flasque haut
    cage = tole([(9.6, 77.2), (9.4, 60, 1.5), (3.4, 60)], .6, n=48, **CT); r2 = ressort(5.6, .65, 60.6, 75.4, 5, 20)
    return os_(reunir(cage, r2, bague([(0, 75.4), (8, 75.4), (8, 77.25), (0, 77.25)], r=.4, n=40)))
def g_os_ressort(): return os_(ressort(15.5, 1.1, 78, 94, 2.8, 30, 8, 19))
def g_support():
    def f(p):
        x, y, z = p.T; r = np.hypot(x, y); d = arrondi2(r - 36.5, np.abs(z + 11) - 11, 1.2)
        d = uni(9, d, arrondi2(rr2(x, y + 2, 31, 30, 16), np.abs(z + 24) - 12, 2)); pl = arrondi2(rr2(x, y + 3, 45, 47, 11), np.abs(z + 37) - 5, 1.6); d = uni(8, d, pl)
        for sx in (-1, 1):
            for sy in (-1, 1): d = uni(5, d, cyl(p, 2, (sx * 34, sy * 36 - 3), 9.5, -42, -28, 1))
        d = np.maximum(d, z); d = oter(1, d, np.maximum(np.abs(r - 19) - 5.2, -7 - z)); d = oter(0, d, np.maximum(r - 5.6, -36 - z))
        for sx in (-1, 1):
            for sy in (-1, 1): d = oter(0, d, np.hypot(x - sx * 34, y - sy * 36 + 3) - 4.3)
        return d
    return os_(fondre(f, (-46, -50, -42), (46, 44, 0), 1.3, .02, 30))
def g_raccord_filete(): return os_(reunir(bague([(5.7, -8), (9, -8), (9, 1), (5.7, 1)], r=.3, n=40), filet_creux(9.5, 5.7, .8, 15, 1.59)))
def filet_creux(r, ri, z0, z1, pas):
    q = [(ri, z0), (r - .9, z0)]; z = z0 + .3
    while z < z1 - pas: q += [(r, z + pas * .35), (r - .9, z + pas * .9)]; z += pas
    return secteur(q + [(r - 1.1, z1), (ri, z1)], 0, 360, 40)
def g_support_vis(): return os_(reunir(*[bouge(visl(8, 14, 13, 8.5, 1.25, 8.6), (sx * 34, sy * 36 - 3, -28)) for sx in (-1, 1) for sy in (-1, 1)]))

# ================================================================ FILTRE À HUILE À ÉLÉMENT : boîtier, tube, élément, couvercle
def oe(M): return bouge(M, OE)
ZH = 118.; AD = np.radians(195); LUG = [28, 148, 268]
def boitier_h(p):
    x, y, z = p.T; r = np.hypot(x, y); a = np.arctan2(y, x)
    d = arrondi2(r - 43.6 - (ZH - z) * -.012, np.abs(z - ZH / 2) - ZH / 2, 2); d = uni(5, d, arrondi2(r - 47, np.abs(z - ZH + 5) - 5, 1.4))
    n = 18; t = (a + np.pi / n) % (2 * np.pi / n) - np.pi / n; d = uni(3, d, np.maximum(np.maximum(np.abs(r * np.sin(t)) - 1.4, r - 46.6), np.maximum(14 - z, z - ZH + 6)))
    d = uni(6, d, arrondi2(r - 47, np.abs(z - 5) - 5, 1.5))
    for k in LUG:
        c, s = np.cos(np.radians(k)), np.sin(np.radians(k)); u = np.clip(x * c + y * s, 30, 57); d = uni(6, d, plaque(np.hypot(x - u * c, y - u * s) - 10.5, z, 0, 10, 1.5))
    u = x * np.cos(AD) + y * np.sin(AD); v = np.hypot(-x * np.sin(AD) + y * np.cos(AD), z - 13); d = uni(5, d, arrondi2(v - 10.5, np.abs(u - 42) - 14, 1))
    d = np.maximum(d, z - ZH); d = np.maximum(d, -z)
    d = oter(3, d, np.maximum(r - 39.5, 24 - z)); d = oter(0, d, np.maximum(r - 42.3, ZH - 11 - z), np.maximum(v - 6.05, 20 - u))
    for k in LUG: d = oter(0, d, np.hypot(x - 57 * np.cos(np.radians(k)), y - 57 * np.sin(np.radians(k))) - 4.4)
    d = oter(0, d, np.maximum(r - 7, 16 - z), np.maximum(np.hypot(x * np.cos(AD) + y * np.sin(AD) - 24, -x * np.sin(AD) + y * np.cos(AD)) - 4, 12 - z))
    g = np.radians(VX); e = np.radians(50); al = np.abs((a - g + np.pi) % (2 * np.pi) - np.pi); co = np.where(al < np.pi / 2 + e, r * np.sin(al - e), r)
    return np.maximum(d, -np.maximum(np.maximum(co, 28 - z), 8 - r))
def g_oe_boitier(): return oe(fondre(boitier_h, (-68, -68, 0), (68, 68, ZH), 1.45, .025, 30))
def g_oe_vis(): return oe(reunir(*[bouge(visl(8, 22, 13, 8.5, 1.25, 8.6), (57 * np.cos(np.radians(k)), 57 * np.sin(np.radians(k)), 10)) for k in LUG]))
def g_oe_tube():
    return oe(reunir(tube_perfore(7.8, 1.2, 30, 92, 8, 6, 2.2), bague([(6.9, 16.2), (7, 16), (9, 24), (12, 24), (12, 26), (9, 28), (9, 30), (7.8, 30)], r=.3, n=48), bague([(7.8, 92), (9, 92), (8.6, 96), (7.8, 96)], r=.3, n=48)))
def g_oe_plis(): return oe(plis_radiaux(14.2, 31.4, 60, 33, 101, .55))
def g_oe_flasques():
    bas = bague([(9.4, 30.5), (11, 29.5), (12.5, 31), (32, 31), (32.8, 32), (32.8, 34.4), (32, 34.4), (32, 33.2), (12, 33.2), (12, 37), (9.4, 37)], r=.3, n=76, k=2)
    haut = bague([(9.6, 100.8), (32, 100.8), (32, 99.6), (32.8, 99.6), (32.8, 102), (32, 103), (9.6, 103)], r=.3, n=76, k=2)
    M = [bas, haut]
    for i in range(4):                                               # pattes de retenue dans le couvercle
        a = 90 * i + 30; M += [secteur(lisser([(19, 102.6), (20.8, 102.6), (20.8, 112), (22.6, 113.2), (20.8, 116), (19.4, 116)], .4, 2), a - 15, a + 15, 96)]
    M += [tourne(pave((25.5, 0, 103.4), (10, 1.6, 2), .4), np.radians(30 * i + 15)) for i in range(12)]
    return oe(reunir(*M))
def g_oe_joint(): return oe(tore(40.65, 1.58, 111.6, n=88, m=10))
def g_oe_joint_tube(): return oe(tore(10.25, 1.3, 98.4, n=60, m=12))
def g_oe_couvercle():
    e = [(35.6, 94), (38.4, 94)]; z = 95.2
    while z < 105: e += [(39.2, z + .5), (39.2, z + 1.3), (37.8, z + 2.2), (37.8, z + 2.7)]; z += 3
    e += [(37.8, 108.8), (42, 108.8), (42, 109.7), (39.2, 109.7), (39.2, 113.5), (42, 113.5), (42, ZH + .1), (46.6, ZH + .1), (47.4, ZH + 1), (47.4, ZH + 8), (46.4, ZH + 9.2), (44, ZH + 9.6), (41, ZH + 14), (35, ZH + 18.5), (27, ZH + 21), (19, ZH + 21.6), (0, ZH + 21.6), (0, ZH + 18.6), (18, ZH + 18.6), (26, ZH + 18), (33.6, ZH + 15.6), (35.6, ZH + 11)]
    M = [secteur(e, 0, 360, 120), bouge(six(32, 0, 16, 1.2, rb=11), (0, 0, ZH + 21)), bouge(bague([(0, 0), (11.2, 0), (11.2, 6), (0, 6)], r=.2, n=40), (0, 0, ZH + 21))]
    for i in range(24): M.append(tourne(pave((47.4, 0, ZH + 4.6), (2, 3.2, 7), .7), np.radians(15 * i)))
    for i in range(12):
        P, T = feuille([(18, ZH + 17), (45, ZH + 7)], 0, .1, -.9, .9); C = np.array([(17, ZH + 20), (17, ZH + 25.5), (28, ZH + 24.6), (38, ZH + 20.4), (45.5, ZH + 11), (45.5, ZH + 8), (30, ZH + 14)])
        Q = np.array([(r, s * w, z) for s in (-1, 1) for (r, z), w in zip(C, [1.1] * 7)]); m = 7; T = []
        for j in range(m): k = (j + 1) % m; T += [[j, k, m + k], [j, m + k, m + j]]
        for a, b, c in oreilles(C): T += [[a, c, b], [m + a, m + b, m + c]]
        M.append(tourne(sens(orienter(Q, T)), np.radians(30 * i)))
    return oe(reunir(*M))
def orienter(P, T):
    """remet les triangles d'un petit volume fermé dans un sens cohérent"""
    T = [list(t) for t in T]; vu = {0}; file = [0]
    while file:
        i = file.pop(); ar = {(T[i][k], T[i][(k + 1) % 3]) for k in range(3)}
        for j in range(len(T)):
            if j in vu: continue
            br = {(T[j][k], T[j][(k + 1) % 3]) for k in range(3)}
            if br & ar: T[j].reverse(); vu.add(j); file.append(j)
            elif {(b, a) for a, b in br} & ar: vu.add(j); file.append(j)
    return np.asarray(P, float), np.array(T)
def vid(M): return oe(base(M, (56.2 * np.cos(AD), 56.2 * np.sin(AD), 13), (-np.sin(AD), np.cos(AD), 0), (0, 0, 1), (np.cos(AD), np.sin(AD), 0)))
def g_vidange(): return vid(bouge(vis(12, 15, 17, 9, 1.5, 11), (0, 0, 1.5)))
def g_vidange_joint(): return vid(bague([(6.2, 0), (10, 0), (10, 1.5), (6.2, 1.5)], r=.3, n=56))

# ================================================================ FILTRE À CARBURANT EN LIGNE (local : axe z, entrée en bas, sortie en haut)
def ca(M): return couche(M, CARB)
def g_carb_corps():
    return ca(tole([(4.4, -67), (9, -67, 1), (11, -63.5, 2), (22, -61.5, 5), (27.5, -54, 6), (27.5, 49, 1), (29.3, 50.6, 1), (29.3, 55.4, 1.2), (27.3, 57, 1), (25, 59.5, 2), (11, 63.5, 2), (9, 67, 1), (4.4, 67)], 1.1, n=80, k=3, **ouvert(VC, 50)))
def embout(s): return sens((lambda M: (M[0] * [1, 1, s], M[1]))(bague([(2.9, 60), (5.4, 60), (5.4, 66), (6.6, 66), (6.6, 68), (4, 69), (4, 81), (5.5, 82.2), (5.5, 83.6), (4, 85), (4, 96), (3.6, 97), (2.9, 97)], r=.4, n=32, k=2)))
def g_carb_embouts(): return ca(reunir(embout(1), embout(-1)))
def g_carb_media(): return ca(plis_radiaux(10.4, 22.6, 40, -43.5, 43.5, .5, **ouvert(VC, 39)))
def g_carb_flasques():
    c = ouvert(VC, 44)
    bas = secteur(lisser([(0, -46), (22.6, -46), (23.4, -45.2), (23.4, -41), (22.7, -41), (22.7, -43.4), (0, -43.4)], .3, 2), n=90, **c)
    haut = secteur(lisser([(5.6, 43.4), (22.7, 43.4), (22.7, 41), (23.4, 41), (23.4, 45.2), (22.6, 46), (7, 46), (7, 61.5), (5.6, 61.5)], .3, 2), n=90, **c)
    return ca(reunir(bas, haut))
def g_carb_tube(): return ca(tube_perfore(8.6, .7, -43.3, 43.3, 10, 12, 1.7, **ouvert(VC, 26)))
def g_carb_fleche():                                   # flèche de passage, en relief sur la virole, au bord de la coupe
    P = []; r0, r1 = 27.3, 27.9; a0 = np.radians(VC - 64)
    F = np.array([(-2.4, -24), (2.4, -24), (2.4, 8), (6, 8), (0, 20), (-6, 8), (-2.4, 8)]); m = len(F)
    for r in (r0, r1): P += [(r * np.cos(a0 + u / 27.5), r * np.sin(a0 + u / 27.5), z) for u, z in F]
    T = []
    for j in range(m): k = (j + 1) % m; T += [[j, k, m + k], [j, m + k, m + j]]
    for a, b, c in oreilles(F): T += [[a, c, b], [m + a, m + b, m + c]]
    return ca(sens(orienter(P, T)))
def raccord(coude):
    """raccord rapide emboîté sur l'embout (z = 70 à 97), sortie droite ou coudée vers +x ; renvoie corps, verrou"""
    M = [bague([(4.2, 73), (8.2, 73), (9, 74), (9, 78), (8, 79), (8, 80), (5.8, 80), (5.8, 76), (4.2, 76)], r=.4, n=36, k=2), bague([(4.2, 86), (8, 86), (8.6, 87), (8.6, 97), (7.6, 99), (7.6, 101), (0, 101), (0, 98), (4.2, 98)], r=.5, n=36, k=2)]
    M += [pave((0, s * 7.6, 83), (7, 1.6, 8), .4) for s in (-1, 1)]
    can = lambda: bague([(0, 0), (6, 0), (6, 2), (3.15, 3), (3.15, 3.2), (3.4, 8), (3.1, 8.4), (3.1, 8.6), (3.4, 13.2), (3.1, 13.6), (3.1, 14), (3.4, 18), (2.9, 21), (2.2, 21), (2.2, 12), (0, 12)], r=.2, n=36)
    if coude: C, _ = courbe([(0, 0, 97), (0, 0, 102), (2, 0, 106.5), (6.5, 0, 108.5), (11.5, 0, 108.5)], 16); M += [tuyau(C, 6.6, .5, 32), base(can(), (11, 0, 108.5), (0, 1, 0), (0, 0, 1), (1, 0, 0))]
    else: M.append(bouge(can(), (0, 0, 100.5)))
    V = [bague([(5.7, 80.4), (8.6, 80.4), (8.6, 85.6), (5.7, 85.6)], r=.4, n=44)] + [reunir(pave((s * 9.6, 0, 83), (3.4, 9, 5), 1), *[pave((s * 11.4, y, 83), (.8, 1, 4.6), .2) for y in (-3, 0, 3)]) for s in (-1, 1)]
    return reunir(*M), reunir(*V)
def miroir_z(M): P, T = M; return P * [-1, 1, -1], T                    # demi-tour autour de y : garde le sens des faces
def g_racc_e(): return ca(miroir_z(raccord(False)[0]))
def g_racc_e_verrou(): return ca(miroir_z(raccord(False)[1]))
def g_racc_s(): return ca(raccord(True)[0])
def g_racc_s_verrou(): return ca(raccord(True)[1])
def conduites():
    x, y, z = CARB
    a, _ = courbe([(x - 104, y, z), (x - 124, y, z), (x - 140, y, z - 3), (x - 158, y - 2, z - 14), (x - 174, y - 4, z - 28)], 26)
    b, _ = courbe([(x + 108.5, y + 14.5, z), (x + 108.5, y + 36, z), (x + 113, y + 52, z), (x + 128, y + 66, z), (x + 152, y + 70, z), (x + 168, y + 70, z)], 34)
    return tuyau(a, 4.4, 3.4, 22), tuyau(b, 4.4, 3.4, 22)
def g_conduite_e(): return conduites()[0]
def g_conduite_s(): return conduites()[1]
def g_carb_collier():
    an = np.radians(np.linspace(-62, 242, 60)); r = 28.5; h = CARB[2]
    p0, p1 = [(r * np.cos(t), r * np.sin(t)) for t in (an[0], an[-1])]
    L = [(44, -h + .8), (20, -h + .8, 4), (13.6, -29, 4)] + [tuple(r * np.array([np.cos(t), np.sin(t)])) + (0,) for t in an] + [(-13.6, -29, 4), (-20, -h + .8, 4), (-44, -h + .8)]
    C = ligne(L, 0, 6); P, T = feuille(C, -.8, .8, -6.5, 6.5)
    M = [(P, T)] + [base(visl(6, 7, 10, 7, 1, 7), (s * 34, -h + 1.6, 0), (1, 0, 0), (0, 0, -1), (0, 1, 0)) for s in (-1, 1)]
    return ca(bouge(reunir(*[sens(m) for m in M]), (0, 0, 38)))

PIECES = {k[2:]: v for k, v in list(globals().items()) if k.startswith("g_")}
def ecrire(fichier, prefixe, M):
    txt = "// Fichier produit par outils/filtration_formes.py : ne pas modifier à la main.\n" + "".join(scad_module(prefixe + k, m, f"{len(m[1])} triangles") for k, m in M.items()); dst = os.path.join(SCAD, fichier)
    if not os.path.exists(dst) or open(dst).read() != txt: open(dst, "w").write(txt)
def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; os.makedirs(os.path.dirname(CACHE), exist_ok=True)
    M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for k, f in PIECES.items():
        if k in M and not any(k.startswith(v) for v in voulu) and "--tout" not in sys.argv: continue
        t = time.time(); P, T = f(); M[k] = (np.asarray(P, float), np.asarray(T)); print(f"{k}: {len(T)} triangles, {time.time() - t:.1f} s", flush=True); pickle.dump(M, open(CACHE, "wb"))
    M = {k: M[k] for k in PIECES}; print("total", sum(len(m[1]) for m in M.values()), "triangles")
    ecrire("filtration_formes.scad", "fil_", M)
    H = {"ec_" + k: m for k, m in habitacle(ecorche=84).items()}; H |= {k: m for k, m in habitacle().items()}
    ecrire("filtre_habitacle_formes.scad", "fha_", H)
if __name__ == "__main__": main()
