"""Outils de forme pour les lignes d'échappement (vues « echappement » et, plus tard, « echappement_diesel »).

Un maillage est un couple (points, triangles) fermé, orienté vers l'extérieur ; cotes en mm. Rien n'est propre à une vue :
- tuyau, coque       : tubes et enveloppes balayés le long d'un axe, section ovale variable, fenêtre angulaire possible ;
- perfore, grille    : tube perforé, nid d'abeille (canaux ouverts ou bouchés en quinconce) ;
- bloc_coupe         : monolithe céramique avec un quartier enlevé ; tresse : flexible tressé ;
- plaque + contour   : tôle découpée à partir d'une forme 2D (distance signée), trous compris ;
- vis, ecrou, ressort, cordon, collier, suspente, tige, sonde : petite visserie et accessoires.
"""
import numpy as np
from maillage import compact, reunir, tube
X, Y, Z = np.eye(3)
rad = np.radians


# ------------------------------------------------------------------ placement
def pose(M, o=(0, 0, 0), u=X, v=Y):
    """repère local (u, v, w) posé en o ; w = u x v"""
    u, v = np.asarray(u, float), np.asarray(v, float); u = u / np.linalg.norm(u); v = v - u * (u @ v); v /= np.linalg.norm(v)
    return M[0] @ np.array([u, v, np.cross(u, v)]) + np.asarray(o, float), M[1]


def selon(M, o, w, ref=Z):
    """oriente +Z local selon w"""
    w = np.asarray(w, float) / np.linalg.norm(w); u = np.cross(ref, w)
    if np.linalg.norm(u) < 1e-3: u = np.cross(X, w)
    u /= np.linalg.norm(u); return pose(M, o, u, np.cross(w, u))


yz = lambda M, x, y=0, z=0: pose(M, (x, y, z), Y, Z)            # dessin dans le plan (y, z), épaisseur vers +x


def dehors(M):
    P, T = M; v = P[T]
    return (P, T) if np.einsum("ij,ij->", v[:, 0], np.cross(v[:, 1], v[:, 2])) > 0 else (P, T[:, ::-1])


# ------------------------------------------------------------------ axes et sections
def chemin(P, R, pas=7.0, droit=40):
    """ligne brisée aux angles cintrés au rayon R (un rayon, ou un par angle)"""
    P = np.asarray(P, float); R = np.broadcast_to(R, (len(P) - 2,)); out = [P[0]]
    for i in range(1, len(P) - 1):
        a, b, c = P[i - 1], P[i], P[i + 1]; u, v = (a - b) / np.linalg.norm(a - b), (c - b) / np.linalg.norm(c - b)
        th = np.arccos(np.clip(u @ v, -1, 1)); r = R[i - 1]; d = r / np.tan(th / 2); m = (u + v) / np.linalg.norm(u + v)
        o = b + m * r / np.sin(th / 2); e1 = b + u * d - o; k = max(2, int(np.ceil((np.pi - th) / rad(pas)))); e1 /= np.linalg.norm(e1)
        assert d < np.linalg.norm(a - b) + 1e-6 and d < np.linalg.norm(c - b) + 1e-6, f"cintrage trop grand à l'angle {i} : {d:.0f}"
        for t in np.linspace(0, np.pi - th, k + 1): out.append(o + r * (e1 * np.cos(t) - u * np.sin(t)))
    out.append(P[-1]); q = [out[0]]
    for p in out[1:]:
        if np.linalg.norm(p - q[-1]) > .05: q.append(p)
    return np.array(q)


def reperes(C, haut=Z):
    C = np.asarray(C, float); s = np.diff(C, axis=0); assert np.linalg.norm(s, axis=1).min() > 1e-6, "deux stations confondues"; s /= np.linalg.norm(s, axis=1, keepdims=True)
    t = np.vstack([s[:1], s[:-1] + s[1:], s[-1:]]); t /= np.linalg.norm(t, axis=1, keepdims=True)
    n = np.asarray(haut, float); n = n if abs(n @ t[0]) < .95 else -X; N = []
    for k in t: n = n - k * (n @ k); n = n / np.linalg.norm(n); N.append(n)
    N = np.array(N); return t, N, np.cross(t, N)


def ovale(a, b, e, ang):
    """section superelliptique : demi-axes a (latéral) et b (haut), exposant e"""
    c, s = np.cos(ang), np.sin(ang); return np.stack([a * np.sign(c) * np.abs(c) ** (2 / e), b * np.sign(s) * np.abs(s) ** (2 / e)], -1)


def anneaux(C, S, ang, haut=Z):
    """points [station, angle] ; S : (a, b, e) par station"""
    C = np.asarray(C, float); t, N, V = reperes(C, haut); S = np.broadcast_to(np.asarray(S, float), (len(C), 3))
    q = np.array([ovale(a, b, e, ang) for a, b, e in S]); return C[:, None] + q[..., :1] * V[:, None] + q[..., 1:] * N[:, None]


def nappe(G, ferme=True, base=0):
    m, n = G.shape[:2]; i, j = np.meshgrid(np.arange(m - 1), np.arange(n if ferme else n - 1), indexing="ij"); j2 = (j + 1) % n
    a, b, c, d = (base + i * n + j).ravel(), (base + (i + 1) * n + j).ravel(), (base + (i + 1) * n + j2).ravel(), (base + i * n + j2).ravel()
    return np.vstack([np.c_[a, b, c], np.c_[a, c, d]])


rond = lambda r: np.stack([np.asarray(r, float)] * 2 + [np.full(np.shape(r), 2.0)], -1)


def tuyau(C, S, ep=1.6, n=48, creux=45, haut=Z, bouts=(1, 1)):
    """tube ; l'intérieur n'est creusé que sur `creux` mm à chaque bout ouvert (le reste ne se voit pas)"""
    C = np.asarray(C, float); S = np.asarray(S, float); S = rond(np.full(len(C), S)) if S.ndim == 0 else rond(S) if S.ndim == 1 else S
    ang = np.arange(n) * 2 * np.pi / n; s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
    for q in (creux, s[-1] - creux):                              # une station au fond de chaque partie creusée
        if 0 < q < s[-1] and np.abs(s - q).min() > 1: k = int(np.searchsorted(s, q)); f = lambda A: np.insert(A, k, [np.interp(q, s, A[:, c]) for c in range(3)], 0); C, S, s = f(C), f(S), np.insert(s, k, q)
    ext, inn = anneaux(C, S, ang, haut), anneaux(C, S - [ep, ep, 0], ang, haut); G = [*ext]
    if bouts[0]: G = [r for r in inn[(s <= creux)][::-1]] + G
    if bouts[1]: G = G + [r for r in inn[(s[-1] - s <= creux)][::-1]]
    G = np.array(G); P = np.vstack([G.reshape(-1, 3), G[0].mean(0), G[-1].mean(0)]); k, q = len(G) * n, (len(G) - 1) * n; j = np.arange(n); j2 = (j + 1) % n
    return dehors((P, np.vstack([nappe(G), np.c_[np.full(n, k), j, j2], np.c_[np.full(n, k + 1), q + j2, q + j]])))


def coque(C, S, ep=1.4, n=72, a0=0, a1=360, haut=Z):
    """enveloppe de tôle ouverte aux deux bouts, entière ou limitée au secteur a0-a1 (degrés, 0 = côté, 90 = dessus)"""
    plein = a1 - a0 >= 359.9; k = max(2, int(round(n * (a1 - a0) / 360))); ang = rad(a0) + np.arange(k if plein else k + 1) * rad(a1 - a0) / k; m = len(ang)
    S = np.broadcast_to(np.asarray(S, float), (len(C), 3)); E, I = anneaux(C, S, ang, haut), anneaux(C, S - [ep, ep, 0], ang, haut)
    N = len(C) * m; T = [nappe(E, plein), nappe(I, plein, N)[:, ::-1]]; j = np.arange(m if plein else m - 1); j2 = (j + 1) % m; f = (len(C) - 1) * m
    T += [np.c_[j, j2, N + j2], np.c_[j, N + j2, N + j], np.c_[f + j2, f + j, N + f + j], np.c_[f + j2, N + f + j, N + f + j2]]
    if not plein:
        i = np.arange(len(C) - 1) * m; e = m - 1
        T += [np.c_[i + m, i, N + i], np.c_[i + m, N + i, N + i + m], np.c_[i + e, i + e + m, N + i + e + m], np.c_[i + e, N + i + e + m, N + i + e]]
    return dehors((np.vstack([E.reshape(-1, 3), I.reshape(-1, 3)]), np.vstack(T)))


def profil(st, n=7):
    """stations [s, a, b, e] adoucies : cônes en doucine, parties droites sans point inutile"""
    st = np.asarray(st, float); out = [st[0]]
    for p, q in zip(st[:-1], st[1:]):
        d = np.abs(p[1:3] - q[1:3]).max(); k = 1 if d < .3 else 2 if d < 4 else n
        out += [np.r_[p[0] + (q[0] - p[0]) * t, p[1:] + (q[1:] - p[1:]) * (t * t * (3 - 2 * t) * .55 + t * .45 if k > 2 else t)] for t in np.linspace(0, 1, k + 1)[1:]]
    return np.array(out)


def entre(st, s0, s1):
    """partie des stations comprise entre s0 et s1, bouts interpolés"""
    f = lambda s: np.array([s] + [np.interp(s, st[:, 0], st[:, k]) for k in range(1, 4)]); m = (st[:, 0] > s0 + .05) & (st[:, 0] < s1 - .05)
    return np.vstack([f(s0), st[m], f(s1)])


def tour(p, n=40):
    """solide de révolution autour de Z ; p : profil ouvert [(r, z)] parti de l'axe et revenu à l'axe, ou profil fermé"""
    p = np.asarray(p, float); a = np.arange(n) * 2 * np.pi / n; ferme = p[0, 0] > 0
    p = np.vstack([p, p[:1]]) if ferme else p
    G = np.stack([np.outer(p[:, 0], np.cos(a)), np.outer(p[:, 0], np.sin(a)), np.repeat(p[:, 1:], n, 1)], -1); P, T = G.reshape(-1, 3), nappe(G)
    if ferme: T = np.where(T >= (len(p) - 1) * n, T - (len(p) - 1) * n, T)
    _, u, inv = np.unique(np.round(P, 4), axis=0, return_index=True, return_inverse=True); T = inv.reshape(-1)[T]; T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]
    return dehors((P[u], T))


bague = lambda r0, r1, h, b=.5, n=48: tour([(r0, 0), (r1 - b, 0), (r1, b), (r1, h - b), (r1 - b, h), (r0, h)], n)


# ------------------------------------------------------------------ formes 2D et tôles découpées
disque = lambda x, y, r: (lambda p: np.hypot(p[..., 0] - x, p[..., 1] - y) - r)
def capsule(a, b, ra, rb=None):
    a, b = np.array(a, float), np.array(b, float); rb = ra if rb is None else rb; d = b - a
    def f(p): t = np.clip(((p - a) @ d) / (d @ d), 0, 1); return np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)
    return f
def cadre(x, y, l, h, r):
    def f(p): q = np.abs(p - [x, y]) - [l / 2 - r, h / 2 - r]; return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
    return f
def uni(k, *F):
    def f(p):
        d = F[0](p)
        for g in F[1:]: e = g(p); h = np.maximum(k - np.abs(d - e), 0) / k; d = np.minimum(d, e) - h * h * k / 4
        return d
    return f


def contour(f, lo, hi, pas=1.5, tol=.09):
    """plus grand contour de f = 0, sens direct, points superflus retirés"""
    xs, ys = np.arange(lo[0], hi[0] + pas, pas) + .0137, np.arange(lo[1], hi[1] + pas, pas) + .0171; D = f(np.stack(np.meshgrid(xs, ys, indexing="ij"), -1)); suiv = {}; pt = {}
    def ar(i, j, k):                                              # point sur l'arête (i, j) -> direction k
        c = (i, j, k)
        if c not in pt: a, b = D[i, j], D[i + (k == 0), j + (k == 1)]; t = a / (a - b); pt[c] = (xs[i] + pas * t * (k == 0), ys[j] + pas * t * (k == 1))
        return c
    for i, j in np.argwhere((np.minimum(np.minimum(D[:-1, :-1], D[1:, :-1]), np.minimum(D[:-1, 1:], D[1:, 1:])) < 0) & (np.maximum(np.maximum(D[:-1, :-1], D[1:, :-1]), np.maximum(D[:-1, 1:], D[1:, 1:])) >= 0)):
        s = [D[i, j] < 0, D[i + 1, j] < 0, D[i + 1, j + 1] < 0, D[i, j + 1] < 0]; A = [(i, j, 0), (i + 1, j, 1), (i, j + 1, 0), (i, j, 1)]
        ent = [k for k in range(4) if s[k] and not s[(k + 1) % 4]]; sor = [k for k in range(4) if not s[k] and s[(k + 1) % 4]]
        for a in ent: b = min(sor, key=lambda q: (a - q) % 4); suiv[ar(*A[a])] = ar(*A[b])
    B = []
    while suiv:
        c0 = c = next(iter(suiv)); L = []
        while c in suiv: L.append(pt[c]); c = suiv.pop(c)
        B.append(np.array(L))
    P = max(B, key=lambda q: abs(aire(q))); P = P if aire(P) > 0 else P[::-1]
    def dp(a, b):
        if b - a < 2: return []
        u = P[b % len(P)] - P[a]; q = P[np.arange(a + 1, b) % len(P)] - P[a]; l = np.linalg.norm(u); d = np.abs(q[:, 0] * u[1] - q[:, 1] * u[0]) / l if l > 1e-9 else np.linalg.norm(q, axis=1); k = int(d.argmax())
        return [] if d[k] < tol else dp(a, a + 1 + k) + [a + 1 + k] + dp(a + 1 + k, b)
    m = int(np.linalg.norm(P - P[0], axis=1).argmax()); return P[[0] + dp(0, m) + [m] + dp(m, len(P))]


aire = lambda P: .5 * np.sum(P[:, 0] * np.roll(P[:, 1], -1) - P[:, 1] * np.roll(P[:, 0], -1))
cercle = lambda x, y, r, n=24, a=1.0: np.stack([x + a * r * np.cos(np.arange(n) * 2 * np.pi / n), y + r * np.sin(np.arange(n) * 2 * np.pi / n)], 1)


def decaler(P, d):
    e = np.roll(P, -1, 0) - P; e /= np.linalg.norm(e, axis=1, keepdims=True); n = np.c_[e[:, 1], -e[:, 0]]; m = n + np.roll(n, 1, 0); return P + m / np.maximum((m * n).sum(1, keepdims=True), .5) * d


def trianguler(B):
    """polygone (sens direct) et trous (sens inverse) -> triangles sur les points empilés"""
    P = np.vstack(B); I = list(range(len(B[0]))); k = len(B[0]); trous = []
    for h in B[1:]: trous.append(list(range(k, k + len(h)))); k += len(h)
    cr = lambda a, b, c: (b[..., 0] - a[..., 0]) * (c[..., 1] - a[..., 1]) - (b[..., 1] - a[..., 1]) * (c[..., 0] - a[..., 0])
    aretes = [np.c_[P[np.r_[I]], P[np.r_[I[1:], I[:1]]]]] + [np.c_[P[h], P[h[1:] + h[:1]]] for h in trous]; A = np.vstack(aretes); a0, a1 = A[:, :2], A[:, 2:]
    for h in sorted(trous, key=lambda h: -P[h][:, 0].max()):
        d = np.linalg.norm(P[I][:, None] - P[h][None], axis=2)
        for q in np.argsort(d, axis=None):
            i, j = np.unravel_index(q, d.shape); p, r = P[I[i]], P[h[j]]
            if not np.any((cr(p, r, a0) * cr(p, r, a1) < -1e-12) & (cr(a0, a1, p) * cr(a0, a1, r) < -1e-12)): break
        I = I[:i + 1] + h[j:] + h[:j + 1] + I[i:]; A = np.vstack([A, np.r_[p, r][None]]); a0, a1 = A[:, :2], A[:, 2:]
    T = []; k = 0; rate = 0
    while len(I) > 3:
        n = len(I); k %= n; a, b, c = I[k - 1], I[k], I[(k + 1) % n]; pa, pb, pc = P[a], P[b], P[c]; q = P[I]
        if cr(pa, pb, pc) > 1e-9 or rate > 2 * n:
            m = (cr(pa, pb, q) > -1e-9) & (cr(pb, pc, q) > -1e-9) & (cr(pc, pa, q) > -1e-9)
            for z in (pa, pb, pc): m &= np.abs(q - z).max(1) > 1e-7
            if not m.any() or rate > 2 * n: T.append((a, b, c)); I.pop(k); rate = 0; k += 0 if len(T) % 2 else 1; continue
        k += 1; rate += 1
    return np.array(T + [tuple(I)])


def plaque(C, trous=(), ep=8, b=.6, z0=0):
    """tôle : contour, trous, épaisseur, arête abattue b"""
    C = np.asarray(C, float); C = C if aire(C) > 0 else C[::-1]; H = [np.asarray(h, float) if aire(np.asarray(h)) < 0 else np.asarray(h, float)[::-1] for h in trous]
    c = decaler(C, -b) if b else C; T = trianguler([c, *H]); Q = np.vstack([c, *H]); n, m = len(Q), len(C)
    P = [np.c_[Q, np.full(n, z0)], np.c_[Q, np.full(n, z0 + ep)]]; F = [T[:, ::-1], T + n]
    j = np.arange(m); j2 = (j + 1) % m; ruban = lambda lo, hi: [np.c_[lo + j, lo + j2, hi + j2], np.c_[lo + j, hi + j2, hi + j]]
    if b: P += [np.c_[C, np.full(m, z0 + b)], np.c_[C, np.full(m, z0 + ep - b)]]; F += ruban(0, 2 * n) + ruban(2 * n, 2 * n + m) + ruban(2 * n + m, n)
    else: F += ruban(0, n)
    k = m
    for h in H: j = np.arange(len(h)); j2 = (j + 1) % len(h); F += ruban(k, n + k); k += len(h)
    return np.vstack(P), np.vstack(F)


hexa = lambda s, h, z0=0, trou=0: plaque(cercle(0, 0, s / np.sqrt(3), 6), [cercle(0, 0, trou, 20)] if trou else [], h, .7, z0)
boite = lambda l, h, ep, r=2, b=.6, z0=0, x=0, y=0, trous=(): plaque(contour(cadre(x, y, l, h, r), (x - l / 2 - 3, y - h / 2 - 3), (x + l / 2 + 3, y + h / 2 + 3), .8, .06), trous, ep, b, z0)


# ------------------------------------------------------------------ nid d'abeille, tubes perforés, tresse
def grille(us, vs, H, base):
    """relief en marches : hauteur H[i, j] sur chaque rectangle (nan = rien), fond plat à `base`"""
    H = np.where(np.isnan(H), base, H); nu, nv = H.shape; P, T = [], []; n = 0
    def quad(a, b, c, d):
        nonlocal n
        k = len(a)
        if k: P.append(np.concatenate([a, b, c, d])); i = n + np.arange(k); T.append(np.c_[i, i + k, i + 2 * k]); T.append(np.c_[i, i + 2 * k, i + 3 * k]); n += 4 * k
    f = lambda u, v, h: np.stack([u, v, h], -1)
    for A, sens in ((H, 1), (np.where(H > base + 1e-6, base - 1.0, np.nan), -1)):       # dessus, puis fond : rectangles voisins de même hauteur réunis
        A = np.where(np.isnan(A), base, A); L = []
        for j in range(nv):
            c = np.r_[0, np.nonzero(np.diff(A[:, j]))[0] + 1, nu]; L += [(us[p], us[q], vs[j], vs[j + 1], A[p, j]) for p, q in zip(c[:-1], c[1:]) if abs(A[p, j] - base) > 1e-6]
        a0, a1, b0, b1, h = np.array(L).T; h = h if sens > 0 else np.full(len(h), base); q = [(a0, b0), (a1, b0), (a1, b1), (a0, b1)]; quad(*[f(x, y, h) for x, y in q[::sens]])
    E = np.pad(H, 1, constant_values=base)
    for ax in (0, 1):                                             # parois entre rectangles voisins de hauteurs différentes
        a, b = (E[:-1, 1:-1], E[1:, 1:-1]) if ax == 0 else (E[1:-1, :-1], E[1:-1, 1:]); i, j = np.nonzero(np.abs(a - b) > 1e-6); ha, hb = a[i, j], b[i, j]
        p, q = (np.c_[us[i], vs[j]], np.c_[us[i], vs[j + 1]]) if ax == 0 else (np.c_[us[i + 1], vs[j]], np.c_[us[i], vs[j]]); z = lambda w, h: np.c_[w, h]
        quad(z(p, hb), z(q, hb), z(q, ha), z(p, ha))              # orientée vers le côté le plus bas
    return np.vstack(P), np.vstack(T)


def mailles(lo, hi, pas, paroi):
    """bords des bandes paroi / canal ; renvoie (bords, vrai si canal)"""
    n = int(np.ceil((hi - lo) / pas)); c = lo + np.arange(n + 1) * pas; b = np.sort(np.r_[c - paroi / 2, c + paroi / 2]); return b, np.arange(len(b) - 1) % 2 == 1


def bloc_coupe(a, b, e, xa, xm, xr, pas=3.4, paroi=.7, bouche=False, nappe_=4.5):
    """monolithe d'axe x, de xa (avant) à xr (arrière, xr < xm < xa) ; le quartier côté +y, dessus, est enlevé de xm à xr.
    Renvoie (céramique, nappe fibreuse, bouchons)."""
    sec = lambda d, p: (np.abs(p[..., 0]) / (a - d)) ** e + (np.abs(p[..., 1]) / (b - d)) ** e < 1; ang = np.linspace(0, 2 * np.pi, 97)[:-1]; r = 5.0
    def anneau(d0, d1, t0, t1, x0, x1): return coque([(x0, 0, 0), (x1, 0, 0)], (a - d0, b - d0, e), d1 - d0, 96, t0, t1)
    def face(x, quart, trous3):
        ys, cy = mailles(-a, a, pas, paroi); zs, cz = mailles(-b, b, pas, paroi); yy, zz = np.meshgrid((ys[1:] + ys[:-1]) / 2, (zs[1:] + zs[:-1]) / 2, indexing="ij")
        ok = sec(0, np.stack([yy, zz], -1)); q = (yy > 0) & (zz > 0); ok &= q if quart else ~q
        canal = cy[:, None] & cz[None]; H = np.where(ok, 0.0, np.nan); i, j = np.indices(H.shape); bo = canal & ((i // 2 + j // 2) % 2 == 0) & trous3 & ok
        H[canal & ok & ~bo] = -r; G = grille(ys, zs, np.where(bo, np.nan, H) if trous3 else H, -r - .5)     # w local = -x
        F = [grille(ys, zs, np.where(bo, -.5, np.nan), -r - .5)] if trous3 else []
        return [(M[0] * [1, 1, -1], M[1][:, ::-1]) for M in (G, *F)], x
    met = lambda M, x: (np.c_[M[0][:, 2] + x, M[0][:, 0], M[0][:, 1]], M[1])
    (g1, *_), _ = face(xm, True, False); arr, _ = face(xr, False, bouche); C = [met(g1, xm), met(arr[0], xr)]; Bo = [met(m, xr) for m in arr[1:]]
    t = ovale(a, b, e, ang); C.append(yz(plaque(t, ep=xa - xm - r, b=0), xm + r)); s = 1.6
    tq = np.vstack([ovale(a, b, e, np.linspace(np.pi / 2, 2 * np.pi, 73)), [(a, -s), (-s, -s), (-s, b)]]); tq = np.array([p for p in tq if not (p[0] > -s + 1e-6 and p[1] > -s + 1e-6)])
    C.append(yz(plaque(tq, ep=xm + .5 - xr - r, b=0), xr + r))
    for dire, dim in ((0, a), (1, b)):                            # plans de coupe : canaux vus en long, bouchés un sur deux à l'arrière
        v, cv = mailles(0, dim - nappe_ * .3, pas, paroi); us = np.array([xr + .5, xr + 9, xm]); H = np.full((2, len(v) - 1), 0.0); H[:, cv] = -1.1; k = np.arange(len(v) - 1) // 2 % 2 == 0
        G = np.where(np.array([[1], [0]], bool) & cv & k, np.nan, H) if bouche else H; f = (lambda M: M) if dire == 0 else (lambda M: (M[0][:, [0, 2, 1]], M[1][:, ::-1]))
        C.append(f(grille(us, v, G, -s - .2)))
        if bouche: Bo.append(f(grille(us, v, np.where(np.array([[1], [0]], bool) & cv & k, -.15, np.nan), -s - .2)))
    n = [anneau(-nappe_, 1.5, 0, 360, xa - 3, xm - .3), anneau(-nappe_, 1.5, 90, 360, xm, xr - .3)]
    return reunir(*C), reunir(*n), (reunir(*Bo) if Bo else None)


def perfore(o, axe, r, L, ep=1.2, n=20, d=.30, haut=Z):
    """tube droit perforé en quinconce, de o vers `axe` sur L mm ; d : rayon des trous en fraction de maille"""
    pas = 2 * np.pi * r / n; m = max(2, int(round(L / pas))); P, T = [], []; k = 0; a8 = np.arange(8) * np.pi / 4 + np.pi / 4
    for i in range(m):
        for j in range(n):
            bord = np.array([(0, 0), (1, 0), (1, 1), (0, 1)], float) + [i, j]
            if (i + j) % 2 or i in (0, m - 1): S = bord; f = [(0, 1, 2), (0, 2, 3)]; tr = 0
            else:
                S = np.vstack([bord, [i + .5, j + .5] + 1.35 * d * np.c_[np.cos(a8 + np.pi), np.sin(a8 + np.pi)]]); tr = 1; f = []
                for c in range(4): q, q1 = 4 + 2 * c, 4 + (2 * c + 2) % 8; f += [(c, (c + 1) % 4, q + 1), (c, q + 1, q), ((c + 1) % 4, q1, q + 1)]
            for s, R in ((0, r), (1, r - ep)):
                t = S[:, 1] * 2 * np.pi / n; P.append(np.c_[R * np.cos(t), R * np.sin(t), S[:, 0] * L / m]); g = np.array(f) + k + s * len(S); T.append(g[:, ::-1] if s == 0 else g)
            l = len(S)
            if tr: e = np.arange(8); e2 = (e + 1) % 8; T += [np.c_[k + 4 + e, k + 4 + e2, k + l + 4 + e2][:, ::-1], np.c_[k + 4 + e, k + l + 4 + e2, k + l + 4 + e][:, ::-1]]
            if i == 0: T.append(np.array([(k, k + 3, k + l + 3), (k, k + l + 3, k + l)])[:, ::-1])
            if i == m - 1: T.append(np.array([(k + 2, k + 1, k + l + 1), (k + 2, k + l + 1, k + l + 2)])[:, ::-1])
            k += 2 * l
    return selon(dehors((np.vstack(P), np.vstack(T))), o, axe, haut)


def tresse(x0, x1, r, z, brins=30, large=4.4, pas=190, rf=None):
    """tresse inox d'axe x : deux nappes de brins plats croisés, un dessus un dessous ; rf(t) : rayon le long du flexible"""
    L = x0 - x1; P, T = [], []; k = 0; croix = int(round(2 * brins * L / pas)); m = croix; t = np.linspace(0, 1, m + 1)
    for sens in (1, -1):
        for b in range(brins):
            a = 2 * np.pi * b / brins + sens * 2 * np.pi * L / pas * t; h = .55 * np.cos(np.pi * croix * t + np.pi * b) * sens; R = (rf(t) if rf else r) + h
            c, s = np.cos(a), np.sin(a); x = x0 - L * t; dx = large / 2 * np.sin(np.arctan2(2 * np.pi * r, pas)); da = large / 2 * np.cos(np.arctan2(2 * np.pi * r, pas)) / r * sens
            G = np.stack([np.stack([x + q * dx, (R + u) * np.cos(a + q * da), (R + u) * np.sin(a + q * da)], -1) for q, u in ((-1, 0), (0, .75), (1, 0))], 1)
            j = np.arange(m) * 3 + k; F = [np.c_[j + p, j + 3 + p, j + 3 + q] for p, q in ((0, 1), (1, 2), (2, 0))] + [np.c_[j + p, j + 3 + q, j + q] for p, q in ((0, 1), (1, 2), (2, 0))]
            e = k + 3 * m; F += [np.array([(k, k + 1, k + 2), (e, e + 2, e + 1)])]; P.append(G.reshape(-1, 3)); T.append(dehors((np.vstack(P), np.vstack(F)))[1]); k += 3 * (m + 1)
    P = np.vstack(P); return P + [0, 0, z], np.vstack(T)


# ------------------------------------------------------------------ soudures, visserie, accessoires
def cordon(B, r=1.5, n=5):
    """cordon de soudure le long d'une boucle fermée de points, à peine ondulé"""
    B = np.asarray(B, float); k = np.arange(len(B)); return tube(B, r * (1 + .13 * np.cos(k * np.pi)), n, ferme=True)
def soudure(c, axe, a, b=None, r=1.5, n=42, e=2.0, haut=Z):
    c = np.asarray(c, float); axe = np.asarray(axe, float); return cordon(anneaux([c, c + axe], (a, b or a, e), np.arange(n) * 2 * np.pi / n, haut)[0], r)


def filets(r, z0, z1, pas=2.0):
    """profil (r, z) d'un filetage représenté par des gorges"""
    n = int((z1 - z0) / pas); return [(r - (.55 * pas if k % 2 else 0), z0 + (z1 - z0) * k / (2 * n)) for k in range(2 * n + 1)]
def vis(d=10, L=40, s=None, filet=None, embase=1.0):
    """vis à embase : dessous de tête en z = 0, tige vers -z"""
    r = d / 2; s = s or {8: 13, 10: 16, 6: 10}[d]; h = .62 * d; f = filet or L * .6; R = s * .62 * embase
    return reunir(tour([(0, -L), (r - 1, -L)] + filets(r - .05, -L + 1, -L + f) + [(r - .05, 0), (R, 0), (R, 1.2), (R - 1.6, 2.4), (0, 2.4)], 20), hexa(s, h, 1.8), tour([(0, h + 1.6), (s * .36, h + 1.6), (s * .36, h + 2.2), (0, h + 2.2)], 18))
def ecrou(d=10, s=None, h=None):
    """écrou à embase, appui en z = 0"""
    s = s or {8: 13, 10: 16, 6: 10}[d]; h = h or .95 * d; r = d / 2 + .03; R = s * .64
    return reunir(tour([(r, 0), (R, 0), (R, 1.1), (R - 2, 2.5), (r, 2.5)], 28), hexa(s, h - 2, 2, r))
def ressort(R, w, tours, L, n=26, m=8):
    """ressort de compression, extrémités rapprochées, de z = 0 à z = L"""
    t = np.linspace(0, 1, int(tours * n) + 1); q = np.interp(t * tours, [0, 1, tours - 1, tours], [0, w * 1.02, L - 2 * w - w * 1.02, L - 2 * w]) + w; a = 2 * np.pi * tours * t
    return tube(np.c_[R * np.cos(a), R * np.sin(a), q], w, m)


def bride2(r, ec, ep=9, d=5.4, rb=11.5, marge=7):
    """bride ovale à deux trous d'entraxe 2 x ec selon le premier axe"""
    f = uni(26, disque(0, 0, r + marge), disque(ec, 0, rb), disque(-ec, 0, rb)); f2 = uni(14, f, capsule((-ec, 0), (ec, 0), rb * .75))
    return plaque(contour(f2, (-ec - rb - 4, -r - marge - 6), (ec + rb + 4, r + marge + 6)), [cercle(0, 0, r, 48), cercle(ec, 0, d, 22), cercle(-ec, 0, d, 22)], ep, .9)
def bride3(r, rc, ep=10, d=5.4, a0=90, rb=12, marge=7):
    q = [(rc * np.cos(rad(a0 + 120 * k)), rc * np.sin(rad(a0 + 120 * k))) for k in range(3)]; f = uni(24, disque(0, 0, r + marge), *[capsule((0, 0), p, rb * .8, rb) for p in q])
    return plaque(contour(f, (-rc - 18, -rc - 18), (rc + 18, rc + 18)), [cercle(0, 0, r, 48)] + [cercle(*p, d, 22) for p in q], ep, .9), q


def tige(pied, haut_, doigt, d=5, pose_=24, sens=X, cote=Y, R=11):
    """crochet rond soudé : pied couché sur la pièce, montant, doigt horizontal à tête refoulée"""
    p = np.asarray(pied, float); s, c = np.asarray(sens, float), np.asarray(cote, float); C = chemin([p + s * pose_, p, p + Z * haut_, p + Z * haut_ + c * doigt], R, 18)
    f = p + Z * haut_ + c * doigt; q = np.cross(s, Z); q /= np.linalg.norm(q)
    return reunir(tube(C, d, 14), selon(tour([(0, 0), (d + 2.2, 0), (d + 2.2, 1.5), (d + .4, 4), (d - 2, 8), (0, 8)], 24), f - c * 1, c), *[tube([p + s * (pose_ - 1) + q * e * d * .8 - Z * d * .75, p + s * 9 + q * e * d * .8 - Z * d * .75], 2.0, 8) for e in (-1, 1)])
def suspente(h=46, d=5, ep=15):
    """anneau de caoutchouc à deux trous, plan (u, v), trou bas à l'origine, trou haut en v = h ; épaisseur centrée"""
    f = uni(10, disque(0, 0, d + 12), disque(0, h, d + 12), capsule((0, 0), (0, h), d + 9.5)); C = contour(f, (-30, -30), (30, h + 30), 1.2, .04)
    lum = contour(uni(5, capsule((-6, h / 2), (6, h / 2), 4.4)), (-20, 0), (20, h), .8, .05)
    M = [plaque(C, [cercle(0, 0, d + .1, 28), cercle(0, h, d + .1, 28), lum], ep, 2.2, -ep / 2)]
    for y in (0, h): M += [tour([(d + .1, -ep / 2 - 2), (d + 4, -ep / 2 - 2), (d + 5.5, -ep / 2 - .5), (d + 5.5, ep / 2 + .5), (d + 4, ep / 2 + 2), (d + .1, ep / 2 + 2)], 32)]
    return reunir(*[(M[0][0], M[0][1]), *[(m[0] + [0, y, 0], m[1]) for m, y in zip(M[1:], (0, h))]])


def collier(r, large=40, d=8):
    """collier à manchon, axe z local, oreilles vers +u ; renvoie (bande, visserie)"""
    e, g, q = 2.0, 5.0, r + 24; a0 = np.arcsin(g / (r + e)); a = np.linspace(a0, 2 * np.pi - a0, 60); f = np.arcsin(g / r) if g < r else 0; b = np.linspace(2 * np.pi - f * 1.0, f, 60)
    ext = np.c_[(r + e) * np.cos(a), (r + e) * np.sin(a)]; k = 3.0
    C = np.vstack([[(q, g), (q, g + e + 1), (r + 5.5, g + e + 1), (r + 3.0, g + e + 2.2)], ext[4:-4], [(r + 3.0, -g - e - 2.2), (r + 5.5, -g - e - 1), (q, -g - e - 1), (q, -g)], np.c_[r * np.cos(b), r * np.sin(b)]])
    band = [plaque(C, ep=large, b=0, z0=-large / 2)]
    for z in (-large / 2 + 3, large / 2 - 3): band.append(tube(np.c_[(r + e) * np.cos(a[5:-5]), (r + e) * np.sin(a[5:-5]), np.full(50, z)], 1.7, 8))
    V = []
    for z in (-large / 4, large / 4): V += [selon(vis(d, 2 * g + 20, filet=14), (r + 14, g + e + 1, z), Y), selon(ecrou(d), (r + 14, -g - e - 1, z), -Y)]
    return reunir(*band), reunir(*V)


def sonde(cable, large=5):
    """sonde lambda M18 : appui du joint en z = 0, doigt vers -z ; cable : points de l'axe du câble dans ce repère.
    Renvoie (corps, joint, gaine noire et prise)."""
    corps = [tour([(0, -13), (6.6, -13)] + filets(8.9, -12, -1, 1.5) + [(8.0, 0), (12.3, 0), (12.3, 1.6), (0, 1.6)], 36), hexa(22, 8.5, 1.4),
             tour([(0, 9.5), (9.4, 9.5), (9.4, 12), (8.6, 13), (8.6, 32), (7.6, 33.5), (7.6, 36), (8.4, 37), (8.4, 41), (7.4, 42.5), (0, 42.5)], 36),
             perfore((0, 0, -30.5), Z, 5.6, 18.5, .7, 12, .32), tour([(0, -31.2), (4.4, -31.2), (5.6, -30.4), (5.6, -29.8), (0, -29.8)], 24), tour([(0, -28), (3.4, -28), (3.4, -12), (0, -12)], 20)]
    C = chemin(cable, 22, 12); d = C[-1] - C[-2]; d /= np.linalg.norm(d); f = C[-1]
    noir = [tour([(0, 42.4), (7, 42.4), (7, 46), (5.4, 48), (6, 49), (4.6, 51), (5.2, 52), (3.6, 55), (0, 55)], 28), tube(C, 3.1, 14)]
    noir += [selon(reunir(boite(20, 13, 26, 2.5, .7, 0), boite(23, 16, 5, 3, .7, 3), boite(17, 10.5, 9, 2, .5, 26, trous=[cercle(q, 0, 1.2, 10) for q in (-5.6, -1.9, 1.9, 5.6)]), boite(7, 3, 18, .8, .5, 8, 0, 7.6)), f - d * 2, d)]
    return reunir(*corps), None, reunir(*noir)
