"""Outils de maillage pour outils/carrosserie.py : cage de points lissée par subdivision de Catmull-Clark
(arêtes marquées comprises), écriture en polyhedron OpenSCAD et en STL. Unités : mm."""
import struct
import numpy as np


class Cage:
    """Cage de quadrilatères : sommets nommés, faces étiquetées, arêtes marquées (netteté en nombre de niveaux)."""
    def __init__(self):
        self.noms, self.pts, self.faces, self.tags, self.nets = {}, [], [], [], {}

    def v(self, nom, p):
        self.noms[nom] = len(self.pts)
        self.pts.append(np.asarray(p, float))

    def f(self, noms, tag):
        self.faces.append([self.noms[n] for n in noms])
        self.tags.append(tag)

    def net(self, a, b, s):
        i, j = self.noms[a], self.noms[b]
        self.nets[(min(i, j), max(i, j))] = max(s, self.nets.get((min(i, j), max(i, j)), 0))

    def symetrique(self):
        """ajoute la moitié droite (y < 0) ; les sommets du plan médian sont communs"""
        P = np.array(self.pts); n = len(P)
        centre = np.abs(P[:, 1]) < 1e-6
        autre = np.where(centre, np.arange(n), n + np.cumsum(~centre) - 1)
        Q = np.vstack([P, P[~centre] * [1, -1, 1]])
        F = np.array(self.faces)
        F2 = np.vstack([F, autre[F][:, ::-1]])
        nets = dict(self.nets)
        for (a, b), s in self.nets.items():
            i, j = int(autre[a]), int(autre[b]); nets[(min(i, j), max(i, j))] = s
        return Q, F2, list(self.tags) + list(self.tags), nets


def catmull_clark(P, F, tags, nets):
    """un niveau de subdivision ; règles semi-marquées de DeRose (une arête nette le reste s niveaux)"""
    n, m = len(P), len(F)
    fp = P[F].mean(1)
    E = np.stack([F, np.roll(F, -1, 1)], 2).reshape(-1, 2)
    Es = np.sort(E, 1)
    U, inv = np.unique(Es, axis=0, return_inverse=True)
    inv = inv.reshape(-1)
    ne = len(U)
    nf = np.bincount(inv, minlength=ne)
    som = np.zeros((ne, 3)); np.add.at(som, inv, fp[np.repeat(np.arange(m), 4)])
    mil = P[U].mean(1)
    s = np.array([nets.get((int(a), int(b)), 0.0) for a, b in U])
    s = np.where(nf < 2, 99.0, s)
    lisse = np.where((nf == 2)[:, None], (mil * 2 + som) / 4, mil)
    k = np.clip(s, 0, 1)[:, None]
    ep = lisse * (1 - k) + mil * k
    # sommets
    val = np.bincount(F.reshape(-1), minlength=n).astype(float)
    Q = np.zeros((n, 3)); np.add.at(Q, F.reshape(-1), fp[np.repeat(np.arange(m), 4)]); Q /= val[:, None]
    R = np.zeros((n, 3)); ve = np.zeros(n)
    for c in (0, 1):
        np.add.at(R, U[:, c], mil); np.add.at(ve, U[:, c], 1)
    R /= ve[:, None]
    vs = (Q + 2 * R + (val - 3)[:, None] * P) / val[:, None]
    vif = s > 0
    nb = np.zeros(n); smoy = np.zeros(n); vois = np.zeros((n, 3))
    for c in (0, 1):
        np.add.at(nb, U[vif, c], 1); np.add.at(smoy, U[vif, c], s[vif]); np.add.at(vois, U[vif, c], P[U[vif, 1 - c]])
    smoy = np.divide(smoy, nb, out=np.zeros(n), where=nb > 0)
    pli = (vois + 6 * P) / 8
    dur = np.where((nb == 2)[:, None], pli, P)
    kv = np.where(nb >= 2, np.clip(smoy, 0, 1), 0)[:, None]
    vp = vs * (1 - kv) + dur * kv
    N = np.vstack([vp, ep, fp])
    e = inv.reshape(m, 4) + n
    c = np.arange(m) + n + ne
    G = np.concatenate([np.stack([F[:, i], e[:, i], c, e[:, i - 1]], 1)[:, None] for i in range(4)], 1).reshape(-1, 4)
    T = [t for t in tags for _ in range(4)]
    nn = {}
    for i in np.nonzero((s > 1) & (nf == 2))[0]:
        for a in U[i]:
            nn[(int(a), int(i + n))] = s[i] - 1
    return N, G, T, nn


def triangles(P, F):
    """quadrilatères -> triangles, coupés par la plus courte diagonale"""
    F = np.asarray(F)
    d1 = np.linalg.norm(P[F[:, 0]] - P[F[:, 2]], axis=1); d2 = np.linalg.norm(P[F[:, 1]] - P[F[:, 3]], axis=1)
    A = F[d1 <= d2]; B = F[d1 > d2]
    return np.vstack([A[:, [0, 1, 2]], A[:, [0, 2, 3]], B[:, [0, 1, 3]], B[:, [1, 2, 3]]]).astype(int)


def normales(P, T):
    n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    N = np.zeros_like(P)
    for i in range(3): np.add.at(N, T[:, i], n)
    return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)


def compact(P, T):
    """ne garde que les sommets utilisés, supprime les triangles plats"""
    T = np.asarray(T); T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]
    u, inv = np.unique(T, return_inverse=True)
    return P[u], inv.reshape(-1, 3)


def reunir(*mailles):
    Ps, Ts, n = [], [], 0
    for P, T in mailles:
        Ps.append(np.asarray(P, float)); Ts.append(np.asarray(T, int) + n); n += len(P)
    return np.vstack(Ps), np.vstack(Ts)


def miroir(M):
    P, T = M
    return P * [1, -1, 1], T[:, ::-1]


def bord(T):
    """arêtes de bord orientées d'un maillage de triangles"""
    vu = {}
    for t in T:
        for i in range(3): vu[(int(t[i]), int(t[(i + 1) % 3]))] = 1
    return [(a, b) for a, b in vu if (b, a) not in vu]


def enfoncer(P, T, N, d, parois=True):
    """recule une région de d mm sous la surface et relie son bord par des parois"""
    Q = P - N * d
    if not parois: return Q, T
    n = len(P); w = []
    for a, b in bord(T): w += [[a, b, n + b], [a, n + b, n + a]]
    return np.vstack([P, Q]), np.vstack([T + n, np.array(w)])


def tube(chemin, r, n=8, ferme=False, bouts=True, ry=None):
    """tube le long d'une polyligne ; r : rayon (ou liste de rayons)"""
    C = np.asarray(chemin, float); m = len(C)
    r = np.broadcast_to(np.asarray(r, float), (m,))
    t = np.roll(C, -1, 0) - np.roll(C, 1, 0) if ferme else np.gradient(C, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9)
    u = np.cross(t[0], [0, 0, 1.0]);
    if np.linalg.norm(u) < 1e-3: u = np.cross(t[0], [0, 1.0, 0])
    u /= np.linalg.norm(u); pts = []
    a = np.arange(n) * 2 * np.pi / n
    for i in range(m):
        u = u - t[i] * (u @ t[i]); u /= np.linalg.norm(u); v = np.cross(t[i], u)
        pts.append(C[i] + r[i] * (np.outer(np.cos(a), u) + np.outer(np.sin(a), v)))
    P = np.vstack(pts); T = []
    for i in range(m if ferme else m - 1):
        i2 = (i + 1) % m
        for j in range(n):
            j2 = (j + 1) % n; q = [i * n + j, i2 * n + j, i2 * n + j2, i * n + j2]
            T += [[q[0], q[2], q[1]], [q[0], q[3], q[2]]]
    if bouts and not ferme:
        P = np.vstack([P, C[0], C[-1]])
        for j in range(n):
            j2 = (j + 1) % n
            T += [[m * n, j2, j], [m * n + 1, (m - 1) * n + j, (m - 1) * n + j2]]
    return P, np.array(T)


def revolution(profil, n=96, ferme=True):
    """profil [(r, z)...] tourné autour de Z"""
    p = np.asarray(profil, float); m = len(p); a = np.arange(n) * 2 * np.pi / n
    P = np.stack([np.outer(np.cos(a), p[:, 0]), np.outer(np.sin(a), p[:, 0]), np.tile(p[:, 1], (n, 1))], 2).reshape(-1, 3)
    T = []
    for i in range(n):
        for j in range(m if ferme else m - 1):
            q = [i * m + j, ((i + 1) % n) * m + j, ((i + 1) % n) * m + (j + 1) % m, i * m + (j + 1) % m]
            T += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
    return P, np.array(T)


def ecrire_stl(chemin, M):
    P, T = M; v = P[T].astype(np.float32)
    rec = np.zeros(len(T), dtype=[("n", "<f4", 3), ("v", "<f4", (3, 3)), ("a", "<u2")]); rec["v"] = v
    with open(chemin, "wb") as f:
        f.write(b"carrosserie.py".ljust(80)); f.write(struct.pack("<I", len(T))); f.write(rec.tobytes())


def scad_module(nom, M, commentaire=""):
    P, T = compact(*M)
    pts = ",".join("[%g,%g,%g]" % tuple(p) for p in np.round(P, 2))
    # OpenSCAD attend les faces dans le sens horaire vues de l'extérieur
    fc = ",".join("[%d,%d,%d]" % (a, c, b) for a, b, c in T)
    return f"// {commentaire}\nmodule {nom}() polyhedron(points=[{pts}],\n faces=[{fc}], convexity=10);\n"


def boite(c, taille, r=0):
    """boîte centrée, faces planes, arêtes abattues de r"""
    a, b, h = np.asarray(taille, float) / 2
    if not r:
        P = np.array([[x, y, z] for x in (-a, a) for y in (-b, b) for z in (-h, h)])
        F = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
        return P + np.asarray(c), triangles(P, F)
    P = np.array([[x * (a - (i != 0) * r), y * (b - (i != 1) * r), z * (h - (i != 2) * r)] for i in range(3) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)])
    return P + np.asarray(c), enveloppe(P)


def enveloppe(P):
    """enveloppe convexe (petits nuages de points), triangles orientés vers l'extérieur"""
    n = len(P); c = P.mean(0); T = []
    from itertools import combinations
    vus = set()
    for i, j, k in combinations(range(n), 3):
        N = np.cross(P[j] - P[i], P[k] - P[i]); L = np.linalg.norm(N)
        if L < 1e-9: continue
        d = (P - P[i]) @ (N / L)
        if d.max() > 1e-6 and d.min() < -1e-6: continue
        if d.min() < -1e-6: pass
        else: N = -N
        plan = tuple(np.nonzero(np.abs(d) < 1e-6)[0])
        if plan in vus: continue
        vus.add(plan); Q = P[list(plan)]; m = Q.mean(0); N /= L
        u = Q[0] - m; u /= np.linalg.norm(u); v = np.cross(N, u)
        o = np.argsort(np.arctan2((Q - m) @ v, (Q - m) @ u)); q = [plan[t] for t in o]
        T += [[q[0], q[t], q[t + 1]] for t in range(1, len(q) - 1)]
    return np.array(T)


def grille_boite(us, vs, ws):
    """surface d'une boîte découpée aux abscisses données (-1..1) : cage pour coussins et capotages ; renvoie P, F, (u,v) par face"""
    n = [len(us), len(vs), len(ws)]; A = [np.asarray(us, float), np.asarray(vs, float), np.asarray(ws, float)]; ind, P, F, C = {}, [], [], []
    def s(i, j, k):
        if (i, j, k) not in ind: ind[(i, j, k)] = len(P); P.append([A[0][i], A[1][j], A[2][k]])
        return ind[(i, j, k)]
    for ax in range(3):
        b, c = (ax + 1) % 3, (ax + 2) % 3
        for cote in (0, 1):
            for i in range(n[b] - 1):
                for j in range(n[c] - 1):
                    q = []
                    for di, dj in ((0, 0), (1, 0), (1, 1), (0, 1)):
                        t = [0, 0, 0]; t[ax] = cote * (n[ax] - 1); t[b] = i + di; t[c] = j + dj; q.append(s(*t))
                    F.append(q if cote else q[::-1]); C.append([ax * (1 if cote else -1) if ax else (0.5 if cote else -.5), i, j])
    return np.array(P), np.array(F), np.array(C)


def bloc(boite_, forme, div, niv=2, nets=None):
    """bloc doux : boîte (centre, demi-tailles) découpée, déformée par forme(u, v, w) puis lissée"""
    c, d = boite_; P, F, _ = grille_boite(*[np.linspace(-1, 1, k + 1) for k in div])
    Q = np.array([forme(*p) for p in P]) * d + np.asarray(c)
    N = {}; t = ["x"] * len(F)
    for _ in range(niv): Q, F, t, N = catmull_clark(Q, F, t, N)
    return Q, triangles(Q, F)


def sortie(M, fichier, source, coul):
    """écrit les maillages en modules OpenSCAD (seulement si le contenu change) et, avec --stl DOSSIER, en STL de contrôle"""
    import json, os, sys
    ici = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); dst = os.path.join(ici, "scad", fichier)
    txt = f"// Fichier produit par outils/{source} : ne pas modifier à la main.\n" + "".join(scad_module(k, v, f"{len(v[1])} triangles") for k, v in M.items())
    if "--sec" not in sys.argv and (not os.path.exists(dst) or open(dst).read() != txt): open(dst, "w").write(txt)
    if "--stl" in sys.argv:
        d = sys.argv[sys.argv.index("--stl") + 1]
        for k, v in M.items(): ecrire_stl(f"{d}/{k}.stl", v)
        json.dump([[k + ".stl", coul.get(k, "gris")] for k in M], open(f"{d}/liste_{source[:-3]}.json", "w"))
