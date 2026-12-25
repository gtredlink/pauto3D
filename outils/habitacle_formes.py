#!/usr/bin/env python3
"""Formes galbées de la vue « Habitacle » (mousses, housses, nappes, garnitures), calculées puis écrites en polyhedron.

    python3 outils/habitacle_formes.py      # écrit scad/habitacle_formes.scad
Chaque coussin est une fonction (longueur, largeur, retrait d) : housse, nappe et mousse sont la même forme à des
retraits croissants, donc elles s'emboîtent sans se traverser. Repères locaux décrits dans scad/habitacle.scad. mm."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import reunir, sortie, compact, bord
from equipement import bien

S = lambda t: (lambda c: c * c * (3 - 2 * c))(np.clip(t, 0, 1))          # transition douce
G = lambda t: np.exp(-t * t)
QP = 2.5                                                                # rondeur des chants (2 = quart d'ellipse)


class Coussin:
    """x de x0 à x1, demi-largeur W(x), coins de rayon R ; dessus T(x, a, y), dessous B, plan de joint J ; a = |v| de 0 à 1"""
    def __init__(s, x0, x1, W, T, B, J=lambda x, a, y: 0 * x, R=(60, 60), ru=(50, 50), rv=60, pas=16, xs=(), vs=(), nb=8, pasy=None):
        s.x0, s.x1, s.W, s.T, s.B, s.J, s.R, s.ru, s.rv = x0, x1, W, T, B, J, R, ru, rv
        q = 1 - np.cos(np.linspace(0, np.pi / 2, nb)) ** (2 / QP); L = x1 - x0; Wm = float(np.max(W(np.linspace(x0, x1, 40))))
        def axe(a, b, fins, pas=pas):                                            # abscisses entre les chants, resserrées autour des coutures
            l = list(np.linspace(a, b, max(3, int((b - a) / pas) + 1))); f = sorted(c + e for c in fins for e in (-8, -3.5, 0, 3.5, 8) if a < c + e < b)
            return sorted([p for p in l if not f or min(abs(p - g) for g in f) > 3 or p in (a, b)] + f)
        X = list(x0 + ru[0] * q[:-1]) + axe(x0 + ru[0], x1 - ru[1], xs) + list((x1 - ru[1] * q[:-1])[::-1])
        h = axe(0, Wm - rv, [v * Wm for v in vs], pasy or pas); Y = h + list((Wm - rv * q[:-1])[::-1]); Y = [-y for y in Y[:0:-1]] + Y
        s.us = (np.array(X) - x0) / L; s.vs = np.array(Y) / Wm

    def pt(s, u, v, cote=1, d=0.0):
        u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float)); a = np.abs(v)
        x = s.x0 + d + (s.x1 - s.x0 - 2 * d) * u; xn = s.x0 + (s.x1 - s.x0) * u; w = s.W(xn) - d
        e0, e1 = x - s.x0 - d, s.x1 - d - x
        for e, R in ((e0, s.R[0]), (e1, s.R[1])):
            t = np.clip(R - e, 0, R); w = w - (R - np.sqrt(np.maximum(R * R - t * t, 0)))
        k = lambda q: (1 - (1 - np.clip(q, 0, 1)) ** QP) ** (1 / QP)
        K = k(e0 / s.ru[0]) * k(e1 / s.ru[1]) * k((1 - a) * w / s.rv); y = v * w; j = s.J(xn, a, y)
        z = j + ((s.T(xn, a, y) - d if cote > 0 else s.B(xn, a, y) + d) - j) * K
        return np.stack([x, y, z], -1)

    def grille(s, d=0.0):
        U, V = np.meshgrid(s.us, s.vs, indexing="ij"); return np.vstack([s.pt(U, V, 1, d).reshape(-1, 3), s.pt(U, V, -1, d).reshape(-1, 3)])

    def cellules(s, choix=None):
        """quadrilatères (dessus puis dessous, bord commun) ; choix(x, a, cote) -> bool au centre de la maille"""
        n, m = len(s.us), len(s.vs); F = []
        def ix(i, j, c): return i * m + j + (0 if c > 0 or i in (0, n - 1) or j in (0, m - 1) else n * m)
        for c in (1, -1):
            for i in range(n - 1):
                for j in range(m - 1):
                    x = s.x0 + (s.x1 - s.x0) * (s.us[i] + s.us[i + 1]) / 2; v = (s.vs[j] + s.vs[j + 1]) / 2
                    if choix is None or choix(x, v, c):
                        q = [ix(i, j, c), ix(i + 1, j, c), ix(i + 1, j + 1, c), ix(i, j + 1, c)]; q = q if c > 0 else q[::-1]
                        F += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
        T = np.array(F); return T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]

    def plein(s, d=0.0, B=None):
        o = s.B; s.B = B or o; M = bien(compact(s.grille(d), s.cellules())); s.B = o; return M

    def peau(s, d0, d1, choix=None):
        """tôle ou tissu d'épaisseur d1 - d0, limité aux mailles choisies, chants fermés"""
        P, Q, T = s.grille(d0), s.grille(d1), s.cellules(choix); n = len(P); w = []
        for a, b in bord(T): w += [[b, a, n + a], [b, n + a, n + b]]
        return bien(compact(np.vstack([P, Q]), np.vstack([T, T[:, ::-1] + n, w])))


def balayer(C, sec, haut=(0, 0, 1), ferme=False):
    """section 2D (k, 2), ou une par point, promenée le long de C ; 1re coordonnée = côté, 2e = proche de « haut » ; bouts fermés en éventail"""
    C = np.asarray(C, float); m = len(C); sec = np.asarray(sec, float)
    if sec.ndim == 2: sec = np.broadcast_to(sec, (m, *sec.shape))
    k = sec.shape[1]; t = np.roll(C, -1, 0) - np.roll(C, 1, 0) if ferme else np.gradient(C, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
    h = np.asarray(haut, float); c = np.cross(h, t); c /= np.linalg.norm(c, axis=1, keepdims=True); b = np.cross(t, c)
    P = (C[:, None] + sec[..., :1] * c[:, None] + sec[..., 1:] * b[:, None]).reshape(-1, 3); T = []
    for i in range(m if ferme else m - 1):
        i2 = (i + 1) % m
        for j in range(k):
            j2 = (j + 1) % k; T += [[i * k + j, i * k + j2, i2 * k + j2], [i * k + j, i2 * k + j2, i2 * k + j]]
    if not ferme:
        n = len(P); P = np.vstack([P, P[:k].mean(0), P[-k:].mean(0)])
        for j in range(k): j2 = (j + 1) % k; T += [[n, j2, j], [n + 1, (m - 1) * k + j, (m - 1) * k + j2]]
    return bien((P, np.array(T)))


rond = lambda r, n=14, ry=None, p=2: np.stack([np.sign(np.cos(a)) * np.abs(np.cos(a)) ** (2 / p) * r for a in [np.arange(n) * 2 * np.pi / n]] + [np.sign(np.sin(a)) * np.abs(np.sin(a)) ** (2 / p) * (ry or r) for a in [np.arange(n) * 2 * np.pi / n]], 1)


def courbe(P, pas=6):
    """courbe lisse (Catmull-Rom) passant par les points"""
    P = np.asarray(P, float); Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); R = []
    for i in range(1, len(Q) - 2):
        n = max(2, int(np.linalg.norm(Q[i + 1] - Q[i]) / pas))
        for t in np.arange(n) / n:
            a, b, c, d = Q[i - 1:i + 3]; R.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(R + [P[-1]])


def arrondie(P, r, n=7):
    """polyligne aux angles arrondis (tube cintré)"""
    P = np.asarray(P, float); R = [P[0]]
    for i in range(1, len(P) - 1):
        a, b = P[i - 1] - P[i], P[i + 1] - P[i]; l = min(r, np.linalg.norm(a) * .49, np.linalg.norm(b) * .49); a = P[i] + a / np.linalg.norm(a) * l; b = P[i] + b / np.linalg.norm(b) * l
        R += [(1 - t) ** 2 * a + 2 * t * (1 - t) * P[i] + t * t * b for t in np.linspace(0, 1, n)]
    return np.array(R + [P[-1]])


def fil(C, r, n=12): return balayer_libre(C, r, n)


def balayer_libre(C, r, n):
    from maillage import tube
    return bien(tube(C, r, n))


def points_couture(c, trajet, d=-.3, pas=10, long_=6.6, r=.75):
    """points de couture : petits brins de fil posés sur la surface le long de trajet(t) -> (u, v)"""
    t = np.linspace(0, 1, 400); u, v = trajet(t); P = c.pt(u, v, 1, d); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; R = []
    for a in np.arange(3, L[-1] - long_, pas):
        q = np.stack([np.interp(a + e * long_, L, P[:, i]) for i in range(3) for e in (0, .5, 1)]).reshape(3, 3).T; R.append(fil(q, [r * .7, r, r * .7], 4))
    return reunir(*R)


# ================================================================ siège
VC = .60                                                                # couture entre le tissu central et le bourrelet
CX = [-105, -35, 35, 105, 175]                                          # coutures transversales de l'assise


def canaux(x, cs, a, creux=5):
    """matelassage : boudins entre les coutures transversales, limités au panneau central"""
    c = np.array(cs); d = c[1] - c[0]; f = np.abs(np.sin(np.pi * (x - c[0]) / d)) ** .75; dedans = (x > c[0]) & (x < c[-1])
    return np.where(dedans, creux * f - creux, np.where((x > c[0] - d / 2) & (x < c[-1] + d / 2), creux * f - creux, 0)) * (1 - S((a - VC + .06) / .06))


def T_assise(x, a, y):
    b = 36 * S((a - VC) / .2) * (1 - .55 * S((x - 120) / 130)) - 8 * S((a - .84) / .16)
    return 314 + .05 * x - 9 * S((x - 190) / 80) + b + canaux(x, CX, a) - 7 * G((a - VC) * 250 / 5.5) + 9 * a * a * (a < VC) + 3.24 * (a >= VC)


W_ass = lambda x: 250 + 4 * np.cos(x / 90)
ASS = Coussin(-215, 278, W_ass, T_assise, lambda x, a, y: 205 + 0 * x, lambda x, a, y: 236 + 0 * x, (48, 74), (46, 78), 44, 15, CX, (VC,))

CS = [185, 255, 325, 395, 465]
W_dos = lambda s: 250 - 44 * S((s - 230) / 400)


def T_dossier(s, a, y):
    e = S((s - 130) / 130) * (1 - .62 * S((s - 420) / 170))
    return 60 + 13 * G((s - 235) / 120) + 44 * e * S((a - VC) / .22) - 8 * S((a - .84) / .16) + canaux(s, CS, a) - 7 * G((a - VC) * 230 / 5.5) + 7 * a * a * (a < VC) + 2.52 * (a >= VC)


def J_dossier(s, a, y): return 33 * (1 - S((a - .885) / .05)) * (1 - S((s - 78) / 40))


def B_mousse(s, a, y):
    r = (1 - S((a - .885) / .05)) * S((652 - s) / 22); return -46 + (17.4 + 46) * r


DOS = Coussin(70, 692, W_dos, T_dossier, lambda s, a, y: -56 + 8 * a * a, J_dossier, (26, 78), (34, 60), 46, 15, CS, (VC, .91), 8)
VT = .5
TET = Coussin(-88, 88, lambda s: 132 - 10 * S((s + 20) / 100), lambda s, a, y: 46 - 9 * a * a - 5 * G((a - VT) * 130 / 5) + 5 * np.cos(s / 60), lambda s, a, y: -34 + 6 * a * a, lambda s, a, y: 4 + 0 * s, (44, 50), (40, 44), 42, 9, (), (VT,))


def siege():
    M = {}
    tis = lambda b0, b1: (lambda x, v, c: c > 0 and abs(v) < VC and b0 < x < b1)
    # housses : panneau central en tissu, bourrelets et tour en similicuir ; ouvertes dessous (assise) ou en bas (dossier)
    t = tis(-190, 252); M["ass_tissu"] = ASS.peau(0, 1.8, t)
    M["ass_cuir"] = ASS.peau(0, 1.8, lambda x, v, c: not t(x, v, c) and (c > 0 or x < -180 or x > 240 or abs(v) > .87))
    t2 = tis(95, 662); M["dos_tissu"] = DOS.peau(0, 1.8, t2)
    M["dos_cuir"] = DOS.peau(0, 1.8, lambda x, v, c: not t2(x, v, c) and (c > 0 or x > 112))
    U = lambda c, x: (np.asarray(x) - c.x0) / (c.x1 - c.x0)
    def lignes(c, b0, b1, w): return [points_couture(c, lambda t, s=s, e=e: (U(c, b0 + (b1 - b0) * t), s * (VC + e / w) + 0 * t)) for s in (-1, 1) for e in (9, 14)]
    M["ass_fil"] = reunir(*lignes(ASS, -165, 215, 250)); M["dos_fil"] = reunir(*lignes(DOS, 118, 620, 230))
    # nappes chauffantes : non-tissé mince et cordon chauffant en lacets
    M["ass_nappe"] = ASS.peau(3.1, 4.1, lambda x, v, c: c > 0 and abs(v) < .5 and -150 < x < 205)
    M["dos_nappe"] = DOS.peau(3.1, 4.1, lambda x, v, c: c > 0 and abs(v) < .5 and 135 < x < 520)
    def lacet(c, x0, x1, n, vm):
        P = []
        for i in range(n):
            v = -vm + 2 * vm * i / (n - 1); xs = np.linspace(x0, x1, 46); xs = xs if i % 2 == 0 else xs[::-1]; P.append(np.stack([xs, v + 0 * xs], 1))
            if i < n - 1:
                r = vm / (n - 1); a = np.linspace(0, np.pi, 7)[1:-1]; sg = 1 if i % 2 == 0 else -1
                P.append(np.stack([xs[-1] + sg * 14 * np.sin(a), v + r - r * np.cos(a)], 1))
        q = np.vstack(P); return c.pt(U(c, q[:, 0]), q[:, 1], 1, 3.45)
    M["ass_cordon"] = fil(lacet(ASS, -122, 176, 9, .43), 1.05, 5); M["dos_cordon"] = fil(lacet(DOS, 160, 495, 9, .43), 1.05, 5)
    # mousses
    M["ass_mousse"] = ASS.plein(4.8); M["dos_mousse"] = DOS.plein(4.8, B_mousse)
    # appuie-tête
    tt = lambda x, v, c: c > 0 and abs(v) < VT and -66 < x < 62
    M["tete_tissu"] = TET.peau(0, 2, tt); M["tete_cuir"] = TET.peau(0, 2, lambda x, v, c: not tt(x, v, c)); M["tete_mousse"] = TET.plein(2.2)
    M["tete_fil"] = reunir(*[points_couture(TET, lambda t, s=s: (U(TET, -55 + 108 * t), s * (VT + .07) + 0 * t)) for s in (-1, 1)])
    # armature du dossier : montants emboutis en U, tube supérieur cintré, traverse, nappe de ressorts. Repère (n, y, s)
    e = 1.8; U_ = np.array([(0, -33), (0, 15), (-13, 15), (-13, 15 - e), (-e, 15 - e), (-e, -33 + e), (-13, -33 + e), (-13, -33)], float)
    ss = np.linspace(-30, 575, 40); A = []
    for sg in (1, -1):
        C = np.stack([0 * ss, sg * .79 * W_dos(ss), ss], 1); large = 1 - .30 * S((ss - 330) / 220) + .10 * G((ss - 0) / 60)
        sec = np.stack([U_ * [sg, 1] * [1, k] for k in large]); A.append(balayer(C, sec[:, :, :] * [-1, 1] if False else sec, (1, 0, 0)))
    y1 = .79 * W_dos(540.) - 14
    A.append(fil(arrondie([(-7, y1 + 1, 430), (-7, y1 - 6, 610), (-7, -y1 + 6, 610), (-7, -y1 - 1, 430)], 70, 12), 12, 22))
    A.append(fil([(-8, -196.6, 62), (-8, 0, 62), (-8, 196.6, 62)], 10, 20))
    M["dos_montants"] = reunir(*A); R = []
    for s0 in np.linspace(150, 500, 8):                                    # nappe de fil : traverses ondulées et deux cordons
        w = .79 * W_dos(s0) - 7; ys = np.linspace(-w, w, 48); R.append(fil(np.stack([20.5 - 4.6 * S((np.abs(ys) - w + 40) / 40), ys, s0 + 7 * np.sin(ys / 13) * (1 - S((np.abs(ys) - w + 45) / 40))], 1), 1.5, 5))
    for y0 in (-72, 72): R.append(fil([(18.2, y0, 140), (18.2, y0, 330), (18.2, y0, 510)], 1.9, 8))
    M["dos_ressorts"] = reunir(*R)
    R = []                                                               # assise : quatre ressorts en S
    for y0 in (-126, -42, 42, 126):
        a = np.linspace(0, 1, 121); xs = -156 + 361 * a; R.append(fil(np.stack([xs, y0 + 27 * np.sin(2 * np.pi * 9 * a) * np.minimum(1, np.minimum(a, 1 - a) * 14), 208.05 + 0 * a], 1), 1.75, 6))
    M["ass_ressorts"] = reunir(*R)
    # habillage latéral : coque mince de 2,2 mm. Repère local (x, hauteur, n vers l'extérieur) avant décalage
    haut = lambda x: 34 + 22 * S((60 - x) / 200) + 16 * G((x + 205) / 62); V = Coussin(-275, 262, haut, lambda x, a, y: 15 - 3 * a * a + 0 * x, lambda x, a, y: -2 + 0 * x, lambda x, a, y: 0 * x, (52, 32), (15, 15), 15, 9)
    P, T = V.peau(0, 2.2, lambda x, v, c: c > 0); P = P.copy(); P[:, 1] += 134 + 22 * S((60 - P[:, 0]) / 200) + 12 * G((P[:, 0] + 205) / 62); M["habillage"] = (P[:, [0, 2, 1]] * [1, 1, 1], T[:, ::-1]); M["habillage"] = bien(M["habillage"])
    # poignée de réglage en hauteur : manche galbé
    t = np.linspace(0, 1, 26); C = np.stack([70 + 165 * t, 0 * t, -10 * np.sin(np.pi * t) + 6 * t], 1); k = np.sqrt(np.clip(1 - np.clip((t - .86) / .14, 0, 1) ** 2, .02, 1)) * np.sqrt(np.clip(t / .05, .1, 1))
    M["poignee"] = balayer(C, np.stack([rond(6.5 * q, 20, (11 + 4 * S((u - .3) / .4)) * q, 2.6) for q, u in zip(k, t)]))
    return M


# ================================================================ console, levier, frein, accoudoir
def console(d=0.0):
    """corps de console en volume plein ; retrait d pour l'intérieur"""
    q = np.linspace(0, 1, 9); ar = np.r_[1 - np.cos(q * np.pi / 2)]; xs = np.r_[-236 + d + 34 * ar, np.linspace(-195, 585, 50), 622 - d - 26 * ar[::-1]]; ks = np.r_[1 - (1 - np.sin(q * np.pi / 2)) * .30, np.ones(50), 1 - (1 - np.sin(q[::-1] * np.pi / 2)) * .2]
    a = np.arange(56) * 2 * np.pi / 56; pw = lambda c, p: np.sign(c) * np.abs(c) ** (2 / p); S_ = []
    for x, k in zip(xs, ks):
        h = 236 + 104 * S((x - 455) / 150) - d; w = (86 + 8 * S((x - 420) / 180)) * (1 - (1 - k) * .5) - d; h = h - (1 - k) * 60
        y = w * pw(np.cos(a), 5.5); z = pw(np.sin(a), 6); z = np.where(z > 0, h * .5 + h * .5 * z, h * .5 * (1 + z)) - (3 if d else 0) * (z < 0); y = y * (1 - .07 * z / 236)
        S_.append(np.stack([0 * y + x, y, z], 1))
    P = np.vstack(S_); m, k = len(xs), 56; T = [[i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k] for i in range(m - 1) for j in range(k)] + [[i * k + j, (i + 1) * k + (j + 1) % k, (i + 1) * k + j] for i in range(m - 1) for j in range(k)]
    n = len(P); P = np.vstack([P, S_[0].mean(0), S_[-1].mean(0)]); T += [[n, (j + 1) % k, j] for j in range(k)] + [[n + 1, (m - 1) * k + j, (m - 1) * k + (j + 1) % k] for j in range(k)]
    return bien((P, np.array(T)))


def soufflet_cuir(bx, by, h, rt, plis, dep=(0, 0), e=1.4):
    """soufflet en similicuir : base rectangulaire arrondie, col rond, plis souples irréguliers ; coque mince"""
    n, m = 52, 9 * plis; a = np.arange(n) * 2 * np.pi / n; S_ = []
    for d in (0, e):
        for i in range(m + 1):
            t = i / m; f = t ** .8; px = bx * (1 - f) + rt * f; py = by * (1 - f) + rt * f; p = 5 - 3 * S(t * 1.5)
            c, s = np.cos(a), np.sin(a); r = (np.abs(c / px) ** p + np.abs(s / py) ** p) ** (-1 / p)
            fr = np.sin(np.pi * np.clip(t * 1.02, 0, 1)) ** .6; onde = np.abs(np.sin(np.pi * plis * t + .55 * np.sin(2 * a + 4 * t) + .34 * np.sin(3 * a + 1))) ** .8
            r = r * (1 - .30 * np.sin(np.pi * t) * (1 - t)) + (6.4 - 2.4 * t) * fr * onde + 1.4 * fr * np.sin(5 * a + 9 * t) - d
            S_.append(np.stack([r * c + dep[0] * t, r * s + dep[1] * t, h * t - d * .3 * (t > .02) + 0 * a], 1))
    P = np.vstack(S_); T = []; q = (m + 1) * n
    for i in range(m):
        for j in range(n):
            j2 = (j + 1) % n; A = [i * n + j, i * n + j2, (i + 1) * n + j2, (i + 1) * n + j]; T += [[A[0], A[1], A[2]], [A[0], A[2], A[3]], [A[0] + q, A[2] + q, A[1] + q], [A[0] + q, A[3] + q, A[2] + q]]
    for i, sg in ((0, 1), (m, -1)):
        for j in range(n):
            j2 = (j + 1) % n; A = [i * n + j, i * n + j2, i * n + j2 + q, i * n + j + q]; A = A[::-1] if sg > 0 else A; T += [[A[0], A[1], A[2]], [A[0], A[2], A[3]]]
    return bien((P, np.array(T)))


def commandes():
    M = dict(console_ext=console(), console_int=console(3))
    M["soufflet_levier"] = soufflet_cuir(66.6, 49.6, 92, 12.5, 5, (10, 0)); M["soufflet_frein"] = soufflet_cuir(104.6, 23.6, 26, 17, 2, (8, 0))
    # pommeau : galbe en poire légèrement aplati
    z = np.linspace(0, 1, 34); r = 14.5 + 11 * S(z / .55) ; r = r * np.sqrt(np.clip(1 - np.clip((z - .5) / .5, 0, 1) ** 3, 0.004, 1)); r[0] = 13; z = np.where(z > .5, .5 + .5 * np.sin((z - .5) * np.pi), z)
    M["pommeau"] = balayer(np.stack([-4 * z, 0 * z, 68 * z], 1), np.stack([rond(q * .94, 40, q * 1.08) for q in r]), (1, 0, 0))
    # levier de frein à main : poignée galbée, repère véhicule relatif au pivot
    C = courbe([(18, 0, 14), (70, 0, 42), (130, 0, 68), (205, 0, 92), (250, 0, 100)], 5); t = np.linspace(0, 1, len(C)); k = np.sqrt(np.clip(1 - np.clip((t - .93) / .07, 0, 1) ** 2, .35, 1)); g = S((t - .30) / .12)
    r = (8 + 7.5 * g + 1.7 * np.sin((t - .3) * 26) * g * (t < .9)) * k; M["frein_poignee"] = balayer(C, np.stack([rond(q * .92, 26, q * 1.12, 2.3) for q in r]))
    c0 = C[-1]; dr = C[-1] - C[-3]; dr /= np.linalg.norm(dr); M["frein_bouton"] = fil([c0 - dr * 6, c0 + dr * 5, c0 + dr * 8, c0 + dr * 9.4], [5.2, 5.2, 4.4, 1.5], 20)
    # accoudoir : coussin garni, coutures le long du bord
    A = Coussin(-262, 46, lambda x: 74 - 5 * S((x + 40) / 90), lambda x, a, y: 352 - 7 * a * a + 4 * np.cos((x + 100) / 80) - 4 * G((a - .7) * 74 / 4), lambda x, a, y: 304 + 0 * x, lambda x, a, y: 316 + 0 * x, (30, 40), (30, 38), 26, 9, (), (.7,))
    M["accoudoir"] = A.peau(0, 2, lambda x, v, c: c > 0); M["accoudoir_ame"] = A.plein(2.2); L = lambda x: (np.asarray(x) + 262) / 308
    M["accoudoir_fil"] = reunir(*[points_couture(A, lambda t, s=s: (L(-228 + 238 * t), s * .78 + 0 * t)) for s in (-1, 1)])
    return M


# ================================================================ pavillon, planche de bord, plancher
def divers():
    M = {}
    # pare-soleil : repère local (x = largeur, y = hauteur, n = vers l'occupant) ; miroir de courtoisie dans une cuvette
    V = Coussin(-205, 205, lambda x: 82 - 10 * S((x - 60) / 140), lambda x, a, y: 9.5 - 2 * a * a - 3.5 * S((62 - np.abs(x + 20)) / 5) * S((41 - np.abs(y - 6)) / 5), lambda x, a, y: -8 + 2 * a * a, lambda x, a, y: 0 * x, (34, 46), (11, 11), 11, 14, (-82, 42), (), 6)
    M["soleil"] = V.plein(); q = V.pt(np.linspace(.03, .97, 90), .93 + 0 * np.linspace(0, 1, 90), 1, -.2)
    # rétroviseur intérieur : coque galbée, glace affleurante
    f = lambda x: 35 + 4 * np.cos(x / 62); J = lambda x, a, y: 0 * x
    R = Coussin(-126, 126, f, lambda x, a, y: 32 - 12 * a * a - 10 * (x / 126) ** 2, lambda x, a, y: -8 + 0 * x, J, (26, 26), (24, 24), 22, 7); M["retro_coque"] = R.peau(0, 2.4, lambda x, v, c: c > 0)
    Rg = Coussin(-122.5, 122.5, lambda x: f(x) - 3.4, lambda x, a, y: 3 + 0 * x, lambda x, a, y: -2.5 + 0 * x, J, (23, 23), (2.5, 2.5), 2.5, 10, nb=5); M["retro_glace"] = Rg.plein()
    # boîte à gants : porte galbée (x = largeur, y = hauteur, n = vers l'occupant), coque et doublure
    P = Coussin(-190, 190, lambda x: 84 + 0 * x, lambda x, a, y: 26 - 9 * (y / 84) ** 2 - 3 * (x / 190) ** 2, lambda x, a, y: -3 + 0 * x, J, (20, 20), (18, 18), 18, 9); M["gants_porte"] = P.plein()
    # tapis : moquette bordée, relevé vers le tablier, talonnette
    W = lambda x: 212 - 26 * S((x - 180) / 160) ; leve = lambda x: 95 * S((x - 215) / 330) * 1.5
    K = Coussin(-215, 300, W, lambda x, a, y: 6 + 0 * x, lambda x, a, y: 0 * x, lambda x, a, y: 2.5 + 0 * x, (42, 60), (4, 4), 4, 22, nb=4); T = K.plein(); T[0][:, 2] += leve(T[0][:, 0]); M["tapis"] = T
    n = 40; tour = np.vstack([K.pt(np.linspace(0, 1, 60), 1), K.pt(1, np.linspace(1, -1, n)[1:-1]), K.pt(np.linspace(1, 0, 60), -1), K.pt(0, np.linspace(-1, 1, n)[1:-1])]); q = [tour[0]]
    for p in tour[1:]:
        if np.linalg.norm(p - q[-1]) > 3: q.append(p)
    q = np.array(q); q[:, 2] = 3.6 + leve(q[:, 0]); from maillage import tube; M["tapis_ganse"] = bien(tube(q, 3.6, 10, True))
    H = Coussin(-120, 95, lambda x: 98 + 0 * x, lambda x, a, y: 8.6 + 1.6 * np.abs(np.sin(np.pi * x / 14)) ** .6 * S((.9 - a) / .05), lambda x, a, y: 5 + 0 * x, lambda x, a, y: 6.2 + 0 * x, (26, 26), (5, 5), 5, 3.5, nb=4, pasy=40); M["talonnette"] = H.plein()
    return M


if __name__ == "__main__":
    M = {**siege(), **commandes(), **divers()}; M = {"hf_" + k: v for k, v in M.items()}
    sortie(M, "habitacle_formes.scad", "habitacle_formes.py", {}); print({k[3:]: len(m[1]) for k, m in M.items()}, sum(len(m[1]) for m in M.values()))
