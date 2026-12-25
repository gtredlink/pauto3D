#!/usr/bin/env python3
"""Pièces de la vue « supports_moteur » : support hydroélastique en coupe, support de boîte, biellette anti-couple, contexte.

    python3 outils/supports_moteur_formes.py                # écrit scad/supports_moteur_formes.scad
    python3 outils/supports_moteur_formes.py bras cage      # refait seulement ces pièces (les autres viennent du cache)

Repère : X vers l'avant, Y vers la gauche, Z vers le haut ; origine sur l'axe du vilebrequin, dans le plan de joint
moteur / boîte. Moteur côté Y < 0 (distribution en bout), boîte côté Y > 0. Tout est modélisé monté. Unités : mm.
"""
import os, pickle, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import scad_module, reunir
from freinage_formes import arrondi2, cyl, boite, fuseau, plaque, uni, oter, contourer, droit, polygone
from suspension_ar_formes import alleger, base, bouge, lisser, prof, vis, ecrou, rr2, axe_y
ICI = os.path.dirname(os.path.abspath(__file__)); SORTIE = os.path.join(ICI, "..", "scad", "supports_moteur_formes.scad")
CACHE = os.environ.get("SUPPORTS_CACHE", os.path.expanduser("~/.cache/supports_moteur_formes.pkl"))

ZL = 290.0                                      # dessus des longerons
H = np.array([0., -530., ZL]); TH = 98.0         # support hydroélastique : centre de l'embase, hauteur du noyau
ZB = ZL + TH; HB = 24.0                         # dessous du bras, épaisseur du bras
PB = [(-48., -420.), (48., -420.), (0., -390.)]   # vis du bras sur la patte moteur
PE = [(62., -502.), (62., -558.), (-68., -520.)]  # vis de l'embase sur le longeron
G = np.array([-10., 318., 306.])                # support de boîte : centre du noyau
PP = [(-62., 414.), (42., 414.), (-10., 432.)]   # vis de la platine sur le longeron gauche
YB = 80.0; BS = np.array([-170., -160.]); BB = np.array([-425., -178.])   # biellette : plan médian, œil côté boîte, œil côté berceau
AZ = 225.0; OUV = 52.0                          # direction de la coupe (vers la caméra) et demi-ouverture du panneau

def fondre(f, lo, hi, pas, err=.02, lmax=22):
    P, T = droit(contourer(f, lo, hi, pas)); n = len(T); P, T = alleger(P, T, err, lmax); print(f"   {n} -> {len(T)} triangles", flush=True); return P, T
def disque(x, y, c, r): return np.hypot(x - c[0], y - c[1]) - r
def seg2(x, y, a, b, r): return fuseau(x, y, a, b, r, r)
def x_vers(M, o, s): return base(M, o, (0, 1, 0), np.cross((s, 0, 0), (0, 1, 0)), (s, 0, 0))     # z local suivant s*X
def y_vers(M, o, s): return base(M, o, (1, 0, 0), np.cross((0, s, 0), (1, 0, 0)), (0, s, 0))     # z local suivant s*Y

# ================================================================ révolution partielle, avec ses faces de coupe
def oreilles(S):
    """triangulation d'un polygone simple"""
    S = np.asarray(S, float); n = len(S); a = np.roll(S, -1, 0)
    I = list(range(n)); T = []
    if (S[:, 0] * a[:, 1] - a[:, 0] * S[:, 1]).sum() < 0: I.reverse()
    cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(I) > 3:
        meilleur = None
        for k in range(len(I)):
            i, j, l = I[k - 1], I[k], I[(k + 1) % len(I)]; s = cr(S[i], S[j], S[l])
            if s <= 1e-9: continue
            if any(cr(S[i], S[j], S[m]) >= -1e-9 and cr(S[j], S[l], S[m]) >= -1e-9 and cr(S[l], S[i], S[m]) >= -1e-9 for m in I if m not in (i, j, l)): continue
            q = s / max(np.sum((S[i] - S[j]) ** 2), np.sum((S[j] - S[l]) ** 2), np.sum((S[l] - S[i]) ** 2))
            if meilleur is None or q > meilleur[0]: meilleur = (q, k, (i, j, l))
        if meilleur is None:                                   # points alignés : on retire le plus plat
            k = min(range(len(I)), key=lambda k: abs(cr(S[I[k - 1]], S[I[k]], S[I[(k + 1) % len(I)]]))); I.pop(k); continue
        T.append(meilleur[2]); I.pop(meilleur[1])
    return T + [tuple(I)]
def secteur(prf, a0, a1, r=.4, n=76):
    """profil fermé (rayon, z) tourné de a0 à a1 degrés, faces de coupe comprises"""
    p = np.array(lisser(prf, r, 3)); p[:, 0] = np.maximum(p[:, 0], .3); q = [p[0]]
    for s in p[1:]:
        if np.hypot(*(s - q[-1])) > .05: q.append(s)
    p = np.array(q); m = len(p); k = max(4, round(n * (a1 - a0) / 360)); a = np.radians(np.linspace(a0, a1, k + 1)); O = oreilles(p)
    P = np.stack([np.outer(np.cos(a), p[:, 0]), np.outer(np.sin(a), p[:, 0]), np.tile(p[:, 1], (k + 1, 1))], 2).reshape(-1, 3); T = []
    aire = (p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1]).sum()
    for i in range(k):
        for j in range(m):
            q = [i * m + j, (i + 1) * m + j, (i + 1) * m + (j + 1) % m, i * m + (j + 1) % m]; q = q if aire > 0 else q[::-1]; T += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
    for x, y, z in O: T += [[x, y, z], [k * m + x, k * m + z, k * m + y]]
    return droit((P, np.array(T)))
def deux(*profils):
    """corps ouvert et panneau de coupe, faces communes"""
    f = lambda a0, a1: bouge(reunir(*[secteur(p, a0, a1, r) for p, r in profils]), H)
    return f(AZ + OUV, AZ - OUV + 360), f(AZ - OUV, AZ + OUV)

# ================================================================ support moteur hydroélastique (z compté depuis le longeron)
GODET = [(45, 3.6), (47, 3.6), (47, 31.8, 1.5), (54, 31.8, 1.5), (54, 47.4, 1.2), (49.6, 47.4, .5), (49.6, 45.4, .3), (52, 45.4, .5), (52, 33.8, .5), (45, 33.8, 1.5)]
VIROLE = [(47.2, 43.2, .3), (52, 43.2, .2), (52, 45.4, .2), (47.2, 45.4, 1), (47.2, 73, 2), (50.5, 78, .4), (49, 79.2, .4), (45, 74, 2), (45, 43.2, .3)]
CONE = [(45, 47, .5), (45, 74, 1), (49, 79.2, .3), (50.5, 78, .5), (51, 82, 1.5), (47.5, 83.5, 1.5), (42, 77, 4), (36, 76.5, 5), (26.2, 85, .8), (25, 78, .6), (13, 60, .6), (12, 58, .4), (15, 56.5, 1.5), (28, 60, 6), (38, 54, 6), (42, 47, 1.5)]
CLOISON = [(17, 27.5, .8), (41.2, 27.5, 1), (41.2, 38), (52, 38), (52, 43.2), (39.6, 43.2), (39.6, 32, .8), (28.5, 32, .8), (28.5, 40.2), (25, 40.2), (25, 33.2), (17, 33.2)]
COUVERCLE = [(17, 37), (25, 37), (25, 40.2), (39.6, 40.2), (39.6, 43.2), (17, 43.2, 1.2)]
DECOUPLEUR = [(0, 34.2), (12, 34.2, 2), (17, 33.2, 1), (25, 33.2), (25, 37), (17, 37, 1), (12, 36, 2), (0, 36)]
SOUFFLET = [(52, 33.8), (52, 38), (42.4, 38, .8), (41.4, 26.5, 2), (38.6, 16, 3), (34.6, 14.2, 3), (29, 23.2, 4), (20.5, 23.5, 4), (15, 14.4, 4), (0, 13.5), (0, 11.5), (16, 12.5, 4), (21.5, 21.5, 4), (28, 21, 4), (33.5, 12, 4), (40, 14, 4), (43.2, 26, 2), (44.4, 33.8, .5)]
LIQ_HAUT = [(0, 36.2), (12, 36.2), (16.8, 37.4), (16.8, 43.4), (44.8, 43.4), (44.8, 46.8), (41.8, 46.8), (37.8, 53.8, 6), (28, 59.8, 6), (15, 56.3, 1.5), (11.8, 57.8), (0, 57.8)]
LIQ_BAS = [(0, 13.7), (15, 14.6, 4), (20.5, 23.7, 4), (29, 23.4, 4), (34.6, 14.4, 3), (38.4, 16.2, 3), (41.2, 26.5, 2), (42.4, 27.3), (16.8, 27.3), (16.8, 33), (12, 34), (0, 34)]
LIQ_CANAL = [(28.7, 32.2), (39.4, 32.2), (39.4, 40), (28.7, 40)]
_h = {}
def hydro():
    if not _h:
        _h["acier"] = deux((GODET, .4), (VIROLE, .4)); _h["gomme"] = deux((CONE, .4), (DECOUPLEUR, 0), (SOUFFLET, 0)); _h["alu"] = deux((CLOISON, 0), (COUVERCLE, 0)); _h["liquide"] = deux((LIQ_HAUT, 0), (LIQ_BAS, 0), (LIQ_CANAL, 0))
    return _h
def embase():
    def f(p):
        x, y, z = (p - H).T; d2 = disque(x, y, (0, 0), 51)
        for c in PE: d2 = uni(16, d2, fuseau(x, y, (0, 0), (c[0], c[1] - H[1]), 30, 13.5))
        r = np.hypot(x, y); bord_ = plaque(np.abs(d2 + 1.5) - 1.5, z, 0, 8.5, 1); d = uni(3, plaque(d2, z, 0, 3.6, .8), bord_)
        d = uni(2, d, plaque(np.maximum(47 - r, r - 49.4), z, 0, 8, .8))                                  # cordon autour du godet
        for c in PE:
            q = (c[0], c[1] - H[1]); d = oter(1.5, d, cyl(np.c_[x, y, z], 2, q, 10.6, 3.6, 12, .5)); d = oter(0, d, cyl(np.c_[x, y, z], 2, q, 5.4, -5, 12))
        return oter(0, d, cyl(np.c_[x, y, z], 2, (0, 0), 12, -5, 9))
    return fondre(f, H + (-80, -62, -1), H + (86, 62, 10), 1.5, .05, 28)
def noyau(): return bouge(prof([(0, 58), (12, 58, 1), (25, 78, 1.5), (26.2, 85, 1), (26.2, 91, 1), (21, TH, .8), (0, TH)], .5, 110, 4), H)
def goujon():
    from suspension_ar_formes import filet
    return bouge(reunir(prof([(0, TH - 6), (6, TH - 6), (6, TH + 14), (0, TH + 14)], .1, 40), bouge(filet(6, 0, 27, 1.5, 26, 1), (0, 0, TH + 13.8))), H)
def bras():
    c0 = H[:2]
    def f(p):
        x, y, z = p.T; z = z - ZB
        d2 = uni(38, disque(x, y, c0, 32), *[fuseau(x, y, c0 + (0, 30), c, 20, 16.5) for c in PB[:2]], fuseau(x, y, c0 + (0, 30), PB[2], 20, 18))
        haut = HB - 3.5 * ss_(-505, -440, y)                                                              # dos plongeant vers le moteur
        d = arrondi2(d2 + .05 * z, np.maximum(-z, z - haut), 1.6)
        creux = np.maximum(d2 + 5.2 - .05 * z, 5.5 - z)
        nerv = np.minimum.reduce([seg2(x, y, c0, c, 2.3 + 0 * y) for c in PB] + [seg2(x, y, (-34, -462), (34, -462), 2.1)]) - .04 * (haut - z)
        nerv = np.maximum(nerv, z - haut + 2.5)
        plein = np.minimum.reduce([disque(x, y, c0, 18.5)] + [disque(x, y, c, 12.8) for c in PB]) - .05 * (haut - z)
        d = oter(3.5, d, -uni(3, -creux, nerv, plein))
        for s in (-1, 1):                                                                                 # jours de fonderie entre les nervures
            d = oter(1.5, d, plaque(polygone(x, y, [(s * 11, -486), (s * 23, -469), (s * 7, -469)][::s]) - 3.5, z, -5, 40))
            d = oter(1.5, d, plaque(polygone(x, y, [(s * 8, -455), (s * 26, -455), (s * 27, -441), (s * 9, -430)][::s]) - 3.5, z, -5, 40))
        d = oter(1, d, cyl(np.c_[x, y, z], 2, c0, 13, HB - .8, 60, .3), *[cyl(np.c_[x, y, z], 2, c, 11, HB - 4.3, 60, .3) for c in PB])   # portées usinées
        return oter(.8, d, cyl(np.c_[x, y, z], 2, c0, 6.4, -9, 60), *[cyl(np.c_[x, y, z], 2, c, 5.4, -9, 60) for c in PB])
    return fondre(f, (-68, -566, ZB - 1), (68, -368, ZB + HB + 1), 1.6, .035, 26)
def ss_(a, b, v): t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def vis_bras(): return reunir(*[bouge(vis(10, 45, 15, 10, 1.5, 10.4, 30), (*c, ZB + HB - 4.3)) for c in PB])
def ecrou_bras(): return bouge(ecrou(12, 18, 11.5, 12.6), (*H[:2], ZB + HB - .8))
def vis_embase(): return reunir(*[bouge(vis(10, 28, 15, 10, 1.5, 10.2), (*c, ZL + 3.6)) for c in PE])

# ================================================================ support de boîte : cage en tôle, noyau porté par deux jambes de caoutchouc
CW, CH, CR = 59.0, 43.0, 20.0                    # demi-largeur, demi-hauteur, rayon de la cage (plan YZ)
def cage():
    def f(p):
        x, y, z = (p - G).T; r = rr2(y, z, CW, CH, CR)
        d = arrondi2(np.abs(r + 1.5) - 1.5, np.abs(x) - 28, .9)
        d = uni(4, d, arrondi2(np.abs(r - 2) - 5, np.abs(np.abs(x) - 26.6) - 1.4, .9))                      # collerettes rabattues
        zp = ZL - G[2]; Y = p[:, 1]; X = p[:, 0] - G[0]
        d2 = polygone(X, Y, [(-46, 372), (46, 372), (62, 398), (62, 420), (26, 444), (-26, 444), (-62, 420), (-62, 398)]) - 6; d2 = np.maximum(d2, 375.5 - Y)
        plat = uni(3, plaque(d2, z, zp, zp + 3.6, .8), plaque(np.maximum(np.abs(d2 + 1.5) - 1.5, 384 - Y), z, zp, zp + 10, .9))
        plat = uni(3, plat, arrondi2(seg2(X, Y, (-28, 398), (28, 398), 7), np.abs(z - zp - 3.5) - 3.3, 3))    # nervure emboutie
        d = uni(5, d, plat)
        t = np.clip((Y - 372) / 62, 0, 1)
        for s in (-1, 1):                                                                                # deux goussets entre la cage et la platine
            g = np.maximum.reduce([np.abs(X - s * 24) - 1.6, 374 - Y, Y - 430, zp - z, z - (30 - (30 - zp - 7) * t ** .8), -(disque(Y, z, (390, zp + 16), 6.5))]); d = uni(3, d, g)
        for c in PP: d = oter(1, d, cyl(p, 2, c, 10.8, ZL + 3.6, ZL + 30, .4)); d = oter(0, d, cyl(p, 2, c, 5.4, ZL - 9, ZL + 30))
        d = np.maximum(d, -np.maximum(z - zp, 382 - Y))                                                      # dessous plat, posé sur le longeron
        d = oter(0, d, np.maximum(r + 3, np.abs(x) - 60))
        return oter(1, d, *[plaque(rr2(x, y - s * 0, 13, 5, 5), z, -60, -30) for s in (0,)])                 # trou d'écoulement
    return fondre(f, (G[0] - 72, G[1] - 68, G[2] - 52), (G[0] + 72, 454, G[2] + 52), 1.7, .045, 28)
def _noy(y, z): return polygone(y, z, [(-13, -9), (13, -9), (17, 4), (9, 14), (-9, 14), (-17, 4)]) - 4
def boite_noyau():
    def f(p):
        x, y, z = (p - G).T; d = arrondi2(_noy(y, z), np.abs(x) - 33, 1); return oter(1, d, cyl(np.c_[x, y, z], 0, (0, 0), 6.4, -50, 50))
    return fondre(f, G - (34, 24, 16), G + (34, 24, 21), 1.4, .01, 40)
def boite_gomme():
    def f(p):
        x, y, z = (p - G).T; r = rr2(y, z, CW, CH, CR) + 3; n = _noy(y, z); pr = 22.5 - 3.5 * ss_(0, 14, np.minimum(np.abs(r), n)) 
        peau = np.maximum(-r - 3, r); a = np.abs(y)
        jambe = fuseau(a, z, (12, -2), (50, -27), 11.5, 12.5)                                              # deux jambes en V : comprimées par le poids
        haut = uni(6, fuseau(a, z, (13, 38), (13, 31), 14, 8), fuseau(y, z, (-15, 28), (15, 28), 5, 5))      # butée de rebond
        bas = uni(5, fuseau(y, z, (-9, -40), (9, -40), 9, 9), fuseau(y, z, (-6, -33), (6, -33), 4.5, 4.5))   # butée d'enfoncement
        lat = fuseau(a, z, (57, 4), (45, 6), 13, 7)                                                       # butées latérales
        d2 = uni(7, peau, jambe, haut, bas, lat, n - 2.6)
        d2 = uni(1, np.maximum(d2, r), -9 * 0 + n - 2.6); d2 = np.maximum(d2, r)
        d = arrondi2(d2, np.abs(x) - pr, 2.2)
        d = np.minimum(d, arrondi2(n - 2.6, np.abs(x) - 26, 1)); return np.maximum(d, -n)
    return fondre(f, G - (28, 62, 46), G + (28, 62, 46), 1.5, .05, 24)
def vis_platine(): return reunir(*[bouge(vis(10, 28, 15, 10, 1.5, 10.2), (*c, ZL + 3.6)) for c in PP])
def vis_noyau(): return x_vers(vis(12, 108, 18, 12, 1.5, 13, 32), G - (45, 0, 0), -1)
def ecrou_noyau(): return x_vers(ecrou(12, 18, 11.5, 12.6), G + (45, 0, 0), 1)

# ================================================================ biellette anti-couple (axes des yeux suivant Y)
DB = (BS - BB) / np.linalg.norm(BS - BB); NB = np.array([-DB[1], DB[0]]); LB = np.linalg.norm(BS - BB)
def loc(p):
    """le long de la biellette depuis le gros œil, travers, axe"""
    q = p[:, [0, 2]] - BB; return q @ DB, q @ NB, p[:, 1] - YB
def biellette():
    def f(p):
        u, v, w = loc(p); a = np.abs(w); R = np.hypot(u, v); r = np.hypot(u - LB, v)
        co = uni(26, R - 47, fuseau(u, v, (30, 0), (LB, 0), 33, 20), r - 26.5)                               # contour général
        d = arrondi2(co, a - 4.5, 1.2)                                                                  # voile
        rebord = np.maximum(np.abs(co + 3) - 3 + .05 * a, 0 * u - 99); d = uni(4, d, arrondi2(rebord, a - 14 - 6 * (1 - ss_(30, 120, u)), 1.5))
        for x0, x1 in ((62, 104), (104, 152), (152, 206)):                                                  # nervures croisées
            h0, h1 = 27 - .085 * x0, 27 - .085 * x1
            for s in (-1, 1): d = uni(3, d, arrondi2(seg2(u, v, (x0, s * h0), (x1, -s * h1), 2) + .05 * a, a - 11.5, 1))
        d = uni(5, d, arrondi2(np.maximum(R - 46.5 + .04 * a, 30 - R), a - 26, 1.6), arrondi2(np.maximum(r - 26.5 + .04 * a, 12 - r), a - 15, 1.6))
        for x0, k in ((84, 6), (129, 6.5)):                                                                   # jours entre nervures
            for s in (-1, 1): d = oter(1.5, d, plaque(polygone(u, v, [(x0 - 11, s * (h_(x0) - 8.5)), (x0 + 11, s * (h_(x0) - 8.5)), (x0, s * 6)][::-s]) - 1.5, w, -60, 60))
        return oter(1, d, np.where(a < 90, R - 37.5, 9.), np.where(a < 90, r - 19.5, 9.))
    e = 30
    return fondre(f, (BB[0] - 50, YB - 28, BB[1] - 50), (BS[0] + 30, YB + 28, BS[1] + 32), 1.7, .07, 30)
def h_(x): return 27 - .06 * x
def en_y(M, c): return y_vers(M, (c[0], YB, c[1]), -1)
def bagues(c, R, e, w, ri, re, l):
    """bague extérieure et bague intérieure d'un silent-bloc"""
    return reunir(en_y(prof([(R - e, -w), (R, -w), (R, w), (R - e, w)], .5, 110), c), en_y(prof([(ri, -l), (re, -l), (re, l), (ri, l)], .6, 60), c))
def gros_bagues(): return bagues(BB, 37.45, 1.6, 27.5, 7.2, 13, 33)
def petit_bagues(): return bagues(BS, 19.45, 1.4, 16, 6.2, 9.5, 18)
def gros_gomme():
    def f(p):
        u, v, w = loc(p); R = np.hypot(u, v); a = np.abs(w); th = np.degrees(np.arctan2(np.abs(v), np.abs(u)))
        ann = np.maximum(R - 35.85, 13 - R)
        vide = np.maximum(np.maximum(R - 32.5, 16.2 - R), (np.abs(v) - (15 + .32 * (R - 16)))) + 2.5                 # alvéoles, dans l'axe de la biellette
        but = np.maximum(fuseau(np.abs(u), v, (36, 0), (27.5, 0), 11, 6.5), -99)                                 # butées de part et d'autre
        d2 = oter(3, ann, np.maximum(oter(3, vide, but), -99) - 2.5)
        return arrondi2(np.maximum(d2, ann), a - 25 + 3 * np.sin(np.clip((R - 13) / 22.9, 0, 1) * np.pi), 1.5)
    return fondre(f, (BB[0] - 37, YB - 27, BB[1] - 37), (BB[0] + 37, YB + 27, BB[1] + 37), 1.4, .04, 22)
def petit_gomme():
    def f(p):
        u, v, w = loc(p); u = u - LB; R = np.hypot(u, v); a = np.abs(w); d = arrondi2(np.maximum(R - 18.05, 9.5 - R), a - 14.5 + 2 * np.sin(np.clip((R - 9.5) / 8.5, 0, 1) * np.pi), .8)
        t = (np.degrees(np.arctan2(v, u)) + 720) % 90 - 45
        return oter(1, d, np.maximum(np.abs(R - 13.8) - 1.7, (np.abs(t) - 24) * .24))
    return fondre(f, (BS[0] - 20, YB - 16, BS[1] - 20), (BS[0] + 20, YB + 16, BS[1] + 20), 1.0, .008, 14)
def vis_biel(): return reunir(en_y(bouge(vis(14, 95, 21, 14, 2, 15, 36), (0, 0, 38.5)), BB), en_y(bouge(vis(12, 74, 18, 12, 1.75, 13, 32), (0, 0, 28.5)), BS))
def ecrou_biel(): return reunir(y_vers(ecrou(14, 21, 13, 14.6), (BB[0], YB + 38.5, BB[1]), 1), y_vers(ecrou(12, 18, 11.5, 12.6), (BS[0], YB + 28.5, BS[1]), 1))

# ================================================================ contexte : moteur, boîte, longerons, berceau
def yplaque(x, z, V, r, y, y0, y1, ar): return arrondi2(polygone(x, z, V) - r, np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2, ar)
def moteur():
    CYL = [-55 - 88 * i for i in range(4)]
    def f(p):
        x, y, z = p.T
        d = yplaque(x, z, [(-104, -52), (104, -52), (92, 70), (96, 196), (-96, 196), (-92, 70)], 10, y, -386, 0, 3)
        d = oter(8, d, *[plaque(rr2(np.abs(x) - 112, z - 132, 6, 40, 6), y, c - 30, c + 30, 5) for c in CYL])       # chemises d'eau en relief
        d = oter(6, d, *[plaque(rr2(np.abs(x) - 116, z - 8, 7, 34, 6), y, c - 34, c + 34, 5) for c in CYL])
        d = uni(4, d, *[cyl(p, 0, (c, 138), 15, -108, 108, 2) for c in CYL])                                # pastilles de dessablage
        d = uni(3, d, yplaque(x, z, [(-112, -46), (112, -46), (118, 60), (96, 180), (-96, 180), (-118, 60)], 14, y, -12, 0, 2))
        cul = yplaque(x, z, [(-88, 212), (88, 212), (84, 296), (-84, 296)], 14, y, -386, -4, 3); cul = np.maximum(cul, 200 - z)
        cul = uni(5, cul, *[plaque(rr2(y - c, z - 246, 24, 17, 14), x, -112, -90, 3) for c in CYL])             # brides d'échappement
        cul = oter(2, cul, *[plaque(rr2(y - c, z - 246, 15, 9, 8), x, -130, -98, 1) for c in CYL])
        cc = yplaque(x, z, [(-78, 312), (78, 312), (62, 346), (-62, 346)], 16, y, -356, -14, 6)
        cc = uni(4, cc, plaque(rr2(x, y + 185, 102, 178, 14), z, 310, 318, 2), *[cyl(p, 2, (0, c), 21, 330, 372, 4) for c in CYL])
        cc = oter(3, cc, *[plaque(rr2(np.abs(x) - 52, y - c + 44, 14, 3, 3), z, 357, 380, 1) for c in CYL[:3]])
        car = yplaque(x, z, [(-88, -80), (88, -80), (70, -140), (-70, -140)], 12, y, -372, -10, 8)
        car = uni(4, car, plaque(rr2(x, y + 194, 116, 190, 14), z, -66, -56, 2)); car = oter(4, car, *[plaque(rr2(y + 60 + 52 * i, z + 116, 14, 60, 10), np.abs(x), 88, 130, 3) for i in range(6)])
        car = uni(2, car, cyl(p, 2, (-40, -330), 12, -158, -145, 2))
        dis = yplaque(x, z, [(-84, -50), (84, -50), (92, 60), (84, 200), (74, 318), (-74, 318), (-84, 200), (-92, 60)], 16, y, -418, -390, 5)
        dis = uni(4, dis, *[cyl(p, 1, (s * a, b), 9, -421, -390, 2) for s in (-1, 1) for a, b in ((101, -46), (108, 60), (101, 190), (90, 300))])
        dis = uni(6, dis, cyl(p, 1, (0, 0), 44, -424, -390, 3), yplaque(x, z, [(-30, 60), (30, 60), (50, 250), (-50, 250)], 14, y, -423, -390, 4))
        return np.minimum.reduce([d, cul, cc, car, dis])
    return fondre(f, (-134, -426, -160), (134, 1, 374), 3.4, .9, 90)
def poulie(): return y_vers(prof([(0, 0), (22, 0), (24, 8), (56, 8), (62, 2), (69, 2, .5), (69, 5, .3), (66, 7, .3), (69, 9, .3), (66, 11, .3), (69, 13, .3), (66, 15, .3), (69, 17, .3), (69, 21, .5), (60, 21), (54, 14), (24, 14), (16, 20), (0, 20)], .6, 52), (0, -424, 0), -1)
def boite_v():
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z)
        k = ss_(8, 118, y); cl = arrondi2(r - (150 - 26 * k), np.abs(y - 63) - 63, 3)
        d = uni(3, cl, yplaque(x, z, [(-112, -46), (112, -46), (118, 60), (96, 150), (-96, 150), (-118, 60)], 14, y, 0, 12, 2))
        an = np.degrees(np.arctan2(z, x)) % 30 - 15
        d = uni(5, d, np.maximum.reduce([np.abs(r * np.radians(an)) - 2.4, r - (152 - 24 * ss_(0, 125, y)) , -y, y - 128]))                   # nervures de cloche
        corps = arrondi2(rr2(x + 4, z - 26, 104, 118, 34) + 9 * ss_(140, 330, y), np.abs(y - 215) - 97, 8)
        corps = oter(4, corps, *[plaque(np.maximum(rr2(x + 4, z - 26, 130, 140, 40), -(rr2(x + 4, z - 26, 104, 118, 34) + 9 * ss_(140, 330, y) + 4)), y, c, c + 22, 3) for c in (138, 170, 202)])
        fond = arrondi2(rr2(x + 4, z - 26, 98, 112, 32), np.abs(y - 236) - 8, 2)                                  # plan de joint du carter arrière
        d = uni(8, d, corps); d = uni(3, d, fond)
        q = np.hypot(x + 118, z + 58); dif = arrondi2(q - 84, np.abs(y - 96) - 66, 14); d = uni(16, d, dif)                      # différentiel
        d = uni(5, d, arrondi2(q - 46, np.abs(y - 176) - 24, 4)); d = oter(2, d, cyl(p, 1, (-118, -58), 19, 180, 260, 1))
        d = uni(8, d, cyl(p, 2, (52, 178), 26, 130, 196, 4), cyl(p, 2, (52, 178), 11, 130, 214, 2))                                  # commande de vitesses
        return d
    return fondre(f, (-206, -1, -146), (156, 316, 216), 3.4, .9, 90)
def attaches():
    """fixations côté moteur et boîte : patte moteur, chape du support de boîte, chape de la biellette"""
    def patte(p):
        x, y, z = p.T; d2 = uni(24, *[disque(x, y, c, 17) for c in PB], seg2(x, y, PB[0], PB[1], 13)); d = plaque(d2, z, ZB - 14, ZB, 1.5)
        d = uni(6, d, *[cyl(p, 2, c, 14, ZB - 42, ZB, 2) for c in PB], arrondi2(rr2(x, z - 318, 66 - .3 * (z - 318) * 0, 60, 10), np.abs(y + 424) - 5, 2))
        d = uni(6, d, *[np.maximum.reduce([np.abs(x - s * 48) - 4, -429 - y, y + 392, 300 - z, z - ZB + 4]) for s in (-1, 1)])
        d = oter(3, d, plaque(rr2(x, z - 306, 30, 22, 12), y, -440, -412, 2)); d = np.maximum(d, -np.maximum.reduce([z - 345, -418.5 - y]))
        return oter(0, np.maximum(d, z - ZB), *[cyl(p, 2, c, 5.15, ZB - 60, ZB + 9) for c in PB])
    def chape(p):
        x, y, z = (p - G).T; a = np.abs(x); f0 = uni(20, fuseau(y, z, (0, 0), (-10, -62), 17, 21), fuseau(y, z, (-12, -66), (-52, -158), 22, 40))
        j = np.maximum(f0, -166 - z); d = arrondi2(j, np.abs(a - 39) - 5.9, 1.5)
        d = uni(6, d, arrondi2(np.maximum(oter(6, f0, fuseau(y, z, (-52, -142), (-44, -118), 17, 9)), np.abs(z + 114) - 52), a - 36, 1.5))              # voile entre les deux flasques, ajouré
        d = uni(5, d, arrondi2(rr2(x, y + 54, 66, 44, 14), np.abs(z + 163) - 6, 1.5), *[cyl(np.c_[x, y, z], 2, (s * 54, t), 11, -166, -150, 1) for s in (-1, 1) for t in (-84, -26)])
        return oter(0, d, cyl(np.c_[x, y, z], 0, (0, 0), 6.3, -80, 80))
    def chb(p):
        x, y, z = p.T; a = np.abs(y - YB); f0 = np.maximum(uni(10, fuseau(x, z, BS, (-150, -124), 21, 34)), z + 112)
        d = arrondi2(f0, np.abs(a - 23.2) - 5, 1.2); d = uni(5, d, arrondi2(rr2(x + 146, y - YB, 38, 44, 10), np.abs(z + 122) - 7, 2)); d = np.maximum(d, -np.maximum(np.hypot(x - BS[0], z - BS[1]) - 28.5, a - 18.2))
        return oter(0, d, cyl(p, 1, tuple(BS), 6.3, 0, 200))
    return reunir(fondre(patte, (-68, -442, 250), (68, -370, ZB + 1), 2.6, .1, 60), fondre(chape, G - (68, 100, 171), G + (68, 24, 20), 2.6, .1, 60), fondre(chb, (-196, YB - 48, -184), (-104, YB + 48, -110), 2.4, .1, 60))
def longeron(yc, l0, l1, trous):
    def f(p):
        x, y, z = p.T; y = y - yc; r = rr2(y, z - ZL + 46.3, 41, 46, 9)
        d = np.maximum(np.maximum(r, -r - 3.4), np.maximum(l0 - x, x - l1))
        for s in (1,): d = uni(2, d, np.maximum(arrondi2(np.abs(np.abs(y) - 47) - 9, np.abs(z - ZL + 72) - 1.8, .8), np.maximum(l0 - x, x - l1)))      # rebords soudés
        d = oter(1, d, *[plaque(disque(x, z, (c, ZL - 44), 13), y, -70, 70) for c in (l0 + 34, (l0 + l1) / 2, l1 - 34)])
        d = uni(1, d, *[arrondi2(disque(x, y + yc, c, 10), np.abs(z - ZL + 9.5) - 7, .8) for c in trous])                              # écrous soudés
        return oter(0, d, *[cyl(p, 2, c, 5.15, ZL - 40, ZL + 9) for c in trous])
    return fondre(f, (l0 - 1, yc - 58, ZL - 94), (l1 + 1, yc + 58, ZL + 1), 2.7, .12, 80)
def longerons(): return reunir(longeron(H[1], -118, 118, PE), longeron(423.5, -118, 98, PP))
def berceau():
    def f(p):
        x, y, z = p.T; a = np.abs(y - YB); xc = -486 + 14 * ss_(60, 140, a); zc = -186 - 6 * ss_(60, 140, a)
        r = rr2(x - xc, z - zc, 36, 27, 12); bout = a - 142
        d = np.maximum(np.maximum(r, -r - 4.6), bout)
        d = uni(2, d, np.maximum(arrondi2(np.abs(np.abs(x - xc) - 41) - 8, np.abs(z - zc + 3) - 1.9, .8), np.maximum(bout, 46 - a)))
        fl = np.maximum(fuseau(x, z, BB, (-470, -186), 22, 30), xc + 36 - x - 6)
        ch_ = arrondi2(fl, np.abs(a - 35.9) - 2.5, .8); d = uni(3, d, ch_)
        d = oter(1, d, *[plaque(disque(y, x, (YB + s * 98, xc_), 12), z, -250, -130) for s in (-1, 1) for xc_ in (-474,)])
        d = np.maximum(d, -np.maximum(np.hypot(x - BB[0], z - BB[1]) - 50.5, a - 33.2))
        return oter(0, d, cyl(p, 1, tuple(BB), 7.3, 0, 200))
    return fondre(f, (-540, YB - 143, -222), (-398, YB + 143, -152), 2.3, .12, 60)

PIECES = {k: globals()[k] for k in "embase noyau goujon bras vis_bras ecrou_bras vis_embase cage boite_noyau boite_gomme vis_platine vis_noyau ecrou_noyau biellette gros_bagues petit_bagues gros_gomme petit_gomme vis_biel ecrou_biel moteur poulie boite_v attaches longerons berceau".split()}
for _k in ("acier", "gomme", "alu", "liquide"):
    PIECES["corps_" + _k] = lambda k=_k: hydro()[k][0]
    if _k != "liquide": PIECES["panneau_" + _k] = lambda k=_k: hydro()[k][1]

def main():
    voulu = [a for a in sys.argv[1:] if not a.startswith("--")]; os.makedirs(os.path.dirname(CACHE), exist_ok=True)
    M = pickle.load(open(CACHE, "rb")) if os.path.exists(CACHE) else {}
    for k, f in PIECES.items():
        if k in M and voulu and not any(k.startswith(v) for v in voulu): continue
        if k in M and not voulu and "--tout" not in sys.argv: continue
        t = time.time(); print(k, flush=True); P, T = f(); M[k] = (np.asarray(P), np.asarray(T)); print(f"   {len(T)} triangles, {time.time() - t:.1f} s", flush=True); pickle.dump(M, open(CACHE, "wb"))
    M = {k: M[k] for k in PIECES}; print("total", sum(len(m[1]) for m in M.values()), "triangles")
    txt = "// Fichier produit par outils/supports_moteur_formes.py : ne pas modifier à la main.\n" + "".join(scad_module("sup_m_" + k, m, f"{len(m[1])} triangles") for k, m in M.items())
    if not os.path.exists(SORTIE) or open(SORTIE).read() != txt: open(SORTIE, "w").write(txt)
if __name__ == "__main__": main()
