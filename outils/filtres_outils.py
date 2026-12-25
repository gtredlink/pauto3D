"""Formes communes aux filtres (vues « filtration » et « filtre_habitacle_ve ») : média plissé, tôle roulée en coupe,
tube perforé, cadre moulé, durite, et filtre d'habitacle complet. Unités : mm. Maillages (points, triangles)."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import reunir, boite as pave
from suspension_ar_formes import lisser, base, bouge, sens
from supports_moteur_formes import oreilles


def ligne(P, r, n=3):
    """polyligne ouverte aux angles arrondis ; un point (x, y, r) porte son propre rayon"""
    S = [np.array(P[0][:2], float)]
    for i in range(1, len(P) - 1):
        p = np.array(P[i][:2], float); q = P[i][2] if len(P[i]) > 2 else r
        a, b = np.array(P[i - 1][:2], float) - p, np.array(P[i + 1][:2], float) - p; la, lb = np.linalg.norm(a), np.linalg.norm(b)
        if q <= 0: S.append(p); continue
        d = min(q, la * .48, lb * .48); a, b = p + a / la * d, p + b / lb * d
        S += [(1 - t) ** 2 * a + 2 * t * (1 - t) * p + t * t * b for t in np.linspace(0, 1, n)]
    return np.array(S + [np.array(P[-1][:2], float)])


def decaler(C, d):
    """parallèle à la polyligne C, à d mm à sa gauche"""
    C = np.asarray(C, float); s = np.diff(C, axis=0); s /= np.maximum(np.linalg.norm(s, axis=1, keepdims=True), 1e-9)
    n = np.c_[-s[:, 1], s[:, 0]]; m = np.vstack([n[:1], n[:-1] + n[1:], n[-1:]]); m /= np.linalg.norm(m, axis=1, keepdims=True)
    k = 1 / np.maximum(np.r_[1, (m[1:-1] * n[1:]).sum(1), 1], .6)
    return C + m * (d * k)[:, None]


def feuille(C, d0, d1, h0, h1):
    """feuille mince suivant la polyligne C (plan x, y), entre les parallèles d0 et d1, tirée de z = h0 à h1"""
    A, B = decaler(C, d0), decaler(C, d1); n = len(A); L = np.vstack([A, B[::-1]]); m = 2 * n
    P = np.vstack([np.c_[L, np.full(m, h)] for h in (h0, h1)]); T = []
    for j in range(m): k = (j + 1) % m; T += [[j, k, m + k], [j, m + k, m + j]]
    for i in range(n - 1):
        a, b, c, d = i, i + 1, m - 2 - i, m - 1 - i; T += [[a, c, b], [a, d, c], [m + a, m + b, m + c], [m + a, m + c, m + d]]
    return sens((P, np.array(T)))


def zigzag(L, n, z0, z1, r=.8):
    """ligne plissée de n plis sur la longueur L (centrée), entre z0 et z1, sommets arrondis"""
    p = L / n; return ligne([(-L / 2 + i * p / 2, z0 if i % 2 == 0 else z1) for i in range(2 * n + 1)], r, 4)


def plis_radiaux(ri, ro, n, z0, z1, e=.5, a0=0., a1=360., r=.7):
    """média plissé en étoile, de a0 à a1 degrés"""
    k = max(2, round(n * (a1 - a0) / 360)); a = np.radians(np.linspace(a0, a1 - (360 / n * .04 if a1 - a0 > 359 else 0), 2 * k + 1))
    return feuille(ligne([((ri if i % 2 else ro) * np.cos(t), (ri if i % 2 else ro) * np.sin(t)) for i, t in enumerate(a)], r, 4), -e / 2, e / 2, z0, z1)


def secteur(prf, a0=0., a1=360., n=96, mod=None):
    """profil fermé (r, z) tourné de a0 à a1 degrés, faces de coupe comprises ; mod(r, z, angle) modifie le rayon"""
    p = [np.array(prf[0][:2], float)]
    for s in prf[1:]:
        if np.hypot(*(np.array(s[:2]) - p[-1])) > .03: p.append(np.array(s[:2], float))
    if np.hypot(*(p[0] - p[-1])) < .03: p.pop()
    p = np.array(p); p[:, 0] = np.maximum(p[:, 0], .05); m = len(p); plein = a1 - a0 > 359.9
    k = max(3, round(n * (a1 - a0) / 360)); a = np.radians(np.linspace(a0, a1, k + 1)); a = a[:-1] if plein else a; q = len(a); P = []
    for t in a:
        r = p[:, 0] if mod is None else mod(p[:, 0], p[:, 1], t); P.append(np.c_[r * np.cos(t), r * np.sin(t), p[:, 1]])
    T = []
    for i in range(q if plein else q - 1):
        i2 = (i + 1) % q
        for j in range(m): j2 = (j + 1) % m; T += [[i * m + j, i2 * m + j, i2 * m + j2], [i * m + j, i2 * m + j2, i * m + j2]]
    if not plein:
        O = oreilles(p); s = sum((p[t[1]][0] - p[t[0]][0]) * (p[t[2]][1] - p[t[0]][1]) - (p[t[1]][1] - p[t[0]][1]) * (p[t[2]][0] - p[t[0]][0]) for t in O)
        for t in O: t = t if s > 0 else t[::-1]; T += [[t[0], t[1], t[2]], [(q - 1) * m + t[0], (q - 1) * m + t[2], (q - 1) * m + t[1]]]
    return sens((np.vstack(P), np.array(T)))


def tole(P, e, a0=0., a1=360., r=1., n=96, mod=None, k=4):
    """tôle emboutie de révolution : ligne extérieure (r, z), épaisseur e vers la gauche du parcours"""
    C = ligne(P, r, k); return secteur(np.vstack([C, decaler(C, e)[::-1]]), a0, a1, n, mod)


def bague(P, a0=0., a1=360., r=.4, n=72, k=3): return secteur(lisser(P, r, k), a0, a1, n)


def tore(rm, rs, z=0., a0=0., a1=360., n=96, m=12):
    return secteur([(rm + rs * np.cos(t), z + rs * np.sin(t)) for t in np.arange(m) * 2 * np.pi / m], a0, a1, n)


def tube_perfore(r, e, z0, z1, na, nz, rt, a0=0., a1=360.):
    """tube mince (rayon intérieur r) percé de na x nz trous de rayon rt, na compté sur un tour"""
    k = max(1, round(na * (a1 - a0) / 360)); da = np.radians((a1 - a0) / k); dz = (z1 - z0) / nz; H = 8
    t = np.arange(H) * 2 * np.pi / H; c = np.stack([np.cos(t), np.sin(t)], 1); g = c / np.abs(c).max(1, keepdims=True)
    P, T = [], []
    for i in range(k):
        for j in range(nz):
            ac, zc = np.radians(a0) + (i + .5) * da, z0 + (j + .5) * dz; o = len(P)
            for R, G in ((r + e, 0), (r + e, 1), (r, 1), (r, 0)):
                for h in range(H):
                    u, v = (g[h, 0] * da / 2, g[h, 1] * dz / 2) if G == 0 else (c[h, 0] * rt / r, c[h, 1] * rt)
                    P.append([R * np.cos(ac + u), R * np.sin(ac + u), zc + v])
            bords = [abs(abs(g[h, 0]) - 1) < 1e-6 or abs(abs(g[h, 1]) - 1) < 1e-6 for h in range(H)]
            for s in range(3):
                for h in range(H): h2 = (h + 1) % H; A = o + s * H; T += [[A + h, A + h2, A + H + h2], [A + h, A + H + h2, A + H + h]]
            for h in range(H):                                     # tranches aux bouts du tube et aux faces de coupe
                h2 = (h + 1) % H; b = (j == 0 and g[h, 1] < -.999 and g[h2, 1] < -.999) or (j == nz - 1 and g[h, 1] > .999 and g[h2, 1] > .999)
                b |= a1 - a0 < 359.9 and ((i == 0 and g[h, 0] < -.999 and g[h2, 0] < -.999) or (i == k - 1 and g[h, 0] > .999 and g[h2, 0] > .999))
                if b: A = o; B = o + 3 * H; T += [[A + h, B + h2, A + h2], [A + h, B + h, B + h2]]
    P = np.array(P); u, inv = np.unique(np.round(P, 4), axis=0, return_inverse=True); return u, inv.reshape(-1)[np.array(T)]


def cadre(prf, a, b, r, n=7):
    """profil fermé (écart vers l'extérieur, z) promené autour d'un rectangle arrondi de demi-côtés a, b, rayon r"""
    p = np.array(prf, float); m = len(p); S = []
    for k, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for t in np.radians(90 * k + np.linspace(0, 90, n)): S.append((sx * (a - r), sy * (b - r), np.cos(t), np.sin(t)))
    P = np.vstack([np.c_[x + (r + p[:, 0]) * c, y + (r + p[:, 0]) * s, p[:, 1]] for x, y, c, s in S]); q = len(S); T = []
    for i in range(q):
        i2 = (i + 1) % q
        for j in range(m): j2 = (j + 1) % m; T += [[i * m + j, i2 * m + j, i2 * m + j2], [i * m + j, i2 * m + j2, i * m + j2]]
    return sens((P, np.array(T)))


def courbe(P, n=60, r=None):
    """courbe douce passant par les points P (Catmull-Rom), n points à pas régulier"""
    P = np.asarray(P, float); Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); C = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1:i + 3]
        for t in np.linspace(0, 1, 40, endpoint=False): C.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    C = np.array(C + [P[-1]]); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; x = np.linspace(0, s[-1], n)
    return np.stack([np.interp(x, s, C[:, k]) for k in range(3)], 1), x


def tuyau(C, Re, Ri, n=48):
    """tuyau creux le long de C, rayons extérieur et intérieur (scalaires ou listes)"""
    C = np.asarray(C, float); m = len(C); Re, Ri = (np.broadcast_to(np.asarray(v, float), (m,)) for v in (Re, Ri))
    t = np.gradient(C, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); u = np.cross(t[0], [0, 0, 1.]) if abs(t[0][2]) < .9 else np.array([1., 0, 0]); A, B = [], []
    a = np.arange(n) * 2 * np.pi / n
    for i in range(m):
        u = u - t[i] * (u @ t[i]); u /= np.linalg.norm(u); v = np.cross(t[i], u); o = np.outer(np.cos(a), u) + np.outer(np.sin(a), v); A.append(C[i] + Re[i] * o); B.append(C[i] + Ri[i] * o)
    G = A + B[::-1]; P = np.vstack(G); q = len(G); T = []
    for i in range(q):
        i2 = (i + 1) % q
        for j in range(n): k = (j + 1) % n; T += [[i * n + j, i * n + k, i2 * n + k], [i * n + j, i2 * n + k, i2 * n + j]]
    return sens((P, np.array(T)))


def ruban(C, e, w):
    """lame de tôle : polyligne C dans le plan (x, z), épaisseur e, largeur w centrée sur y = 0"""
    P, T = feuille(C, -e / 2, e / 2, -w / 2, w / 2); return sens((np.c_[P[:, 0], P[:, 2], P[:, 1]], T))


def ressort(r, rf, z0, z1, tours, n=26, m=8, r1=None):
    """ressort hélicoïdal, spires d'extrémité jointives ; r1 : rayon en haut (ressort conique)"""
    from maillage import tube
    t = np.linspace(0, 1, int(tours * n) + 1); a = 2 * np.pi * tours * t; k = np.clip((t * tours - .8) / max(tours - 1.6, .1), 0, 1)
    R = r + ((r1 or r) - r) * k; z = z0 + rf + (z1 - z0 - 2 * rf) * (k * .94 + .06 * t)
    return sens(tube(np.stack([R * np.cos(a), R * np.sin(a), z], 1), rf, m))


# ================================================================ filtre d'habitacle : élément plissé à charbon actif, 3 couches
def habitacle(L=215., l=200., h=30., pas=6.6, ecorche=0., marche=24.):
    """Centre du dessous à l'origine, plis suivant Y, air de haut en bas. Trois couches collées : non-tissé à particules
    (dessus), charbon actif, voile support. ecorche > 0 : sur les derniers mm du côté +X, le bord -Y est ouvert et les
    couches sont retirées en escalier. Renvoie {pollen, charbon, support, cadre, languette}."""
    e = 1.4; n = round((L - 2 * e) / pas); C = zigzag(L - 2 * e - .4, n, 1.6, h - 1.6, 1.3); y0, y1 = -l / 2 + e, l / 2 - e
    couches = {"support": (-.75, -.35, 0), "charbon": (-.35, .3, 1), "pollen": (.3, .75, 2)}; R = {}
    xc = L / 2 - ecorche; k = int(np.argmin(np.abs(C[:, 0] - xc))) if ecorche else len(C) - 1
    def cote(d0, d1, C, ya, yb):                                       # (x, z) de la ligne, tirée suivant Y
        P, T = feuille(C, d0, d1, -yb, -ya); return sens((np.c_[P[:, 0], -P[:, 2], P[:, 1]], T))
    for nom, (a, b, m) in couches.items():
        R[nom] = [cote(a, b, C[:k + 1], y0, y1)]
        if ecorche: R[nom].append(cote(a, b, C[k:], y0 + (marche * m + 1 if m else 0), y1))
        R[nom] = reunir(*R[nom])
    bande = lambda c, t: pave(c, t, .5)
    x1 = xc if ecorche else L / 2
    R["cadre"] = reunir(bande((0, l / 2 - e / 2, h / 2), (L, e, h)), bande((-L / 2 + e / 2, 0, h / 2), (e, l, h)), bande((L / 2 - e / 2, 0, h / 2), (e, l, h)),
                        bande(((x1 - L / 2) / 2, -l / 2 + e / 2, h / 2), (x1 + L / 2, e, h)))
    R["languette"] = pave((-L / 2 - 8, 0, h - 1), (17, 46, 1.2), .5)
    return R
