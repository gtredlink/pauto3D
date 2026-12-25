#!/usr/bin/env python3
"""Formes galbées de la vue « Poste de conduite » -> scad/poste_conduite_formes.scad.
Repère : X vers l'avant, Y vers la gauche, Z vers le haut ; origine au plancher, dans l'axe du véhicule. mm.
Repère local d'une façade : u vers la droite du conducteur, v vers le haut, w vers le conducteur (normale)."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maillage import tube, revolution, reunir, compact, normales, bord, triangles, scad_module
PI = np.pi; A = lambda *x: np.array(x, float)

# ------------------------------------------------------------------ repères
def repere(o, t, lacet=0.0):
    """t : inclinaison de la normale vers le plafond (degrés, jamais négative) ; lacet : vers le conducteur"""
    assert t >= 0
    t, l = np.radians(t), np.radians(lacet); c, s = np.cos(t), np.sin(t)
    R = A([0, s, -c], [-1, 0, 0], [0, c, s]); L = A([np.cos(l), np.sin(l), 0], [-np.sin(l), np.cos(l), 0], [0, 0, 1])
    M = np.eye(4); M[:3, :3] = L.T @ R; M[:3, 3] = o; return M
TP = 15                                                   # façade de planche : inclinaison commune
def sur_planche(y, v): return repere((572 + np.sin(np.radians(TP)) * v, y, 640 + np.cos(np.radians(TP)) * v), TP)
YC = 370.0
REP = dict(volant=repere((400, YC, 705), 25), combine=sur_planche(YC, 138), clim=sur_planche(0, 35), depart=sur_planche(165, 10),
           ecran=repere((592, 0, 930), 12, 9), planche=sur_planche(0, 0),
           pad_emb=repere((700, 478, 195), 40), pad_fr=repere((700, 385, 195), 40), pad_acc=repere((764, 292, 212), 38))
def pose(m, r):
    M = REP[r]; P, T = m; return P @ M[:3, :3].T + M[:3, 3], T

# ------------------------------------------------------------------ outils
def sens(P, T):
    v = np.einsum("ij,ij->i", P[T[:, 0]], np.cross(P[T[:, 1]], P[T[:, 2]])).sum(); return (P, T if v > 0 else T[:, ::-1])
def epaissir(P, T, N, d):
    """peau fermée : surface, sa copie reculée de d mm et les chants"""
    n = len(P); w = []
    for a, b in bord(T): w += [[b, a, n+a], [b, n+a, n+b]]
    return np.vstack([P, P-N*d]), np.vstack([T, T[:, ::-1]+n, np.array(w)])
def c3(c, w): return np.column_stack([c, np.full(len(c), w)])
def loft(cs, bouts=True):
    m, n = len(cs), len(cs[0]); P = np.vstack(cs); T = []
    for i in range(m - 1 if bouts else m):
        k = (i + 1) % m
        for j in range(n):
            q = (j + 1) % n; T += [[i*n+j, i*n+q, k*n+q], [i*n+j, k*n+q, k*n+j]]
    if bouts:
        P = np.vstack([P, cs[0].mean(0), cs[-1].mean(0)])
        for j in range(n):
            q = (j + 1) % n; T += [[m*n, q, j], [m*n+1, (m-1)*n+j, (m-1)*n+q]]
    return sens(P, np.array(T))
def rr(l, h, r, n=48, c=(0, 0)):
    k = n // 4; r = min(r, l/2-1e-3, h/2-1e-3); out = []
    for i, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        a = (i + np.linspace(0, 1, k)) * PI/2
        out.append(np.column_stack([sx*(l/2-r) + r*np.cos(a), sy*(h/2-r) + r*np.sin(a)]))
    return np.vstack(out) + A(*c)
def boite(l, h, w0, w1, r=4, a=1.0, c=(0, 0), n=32):
    """boîte à coins ronds, arêtes adoucies de a"""
    b = [(a, w0), (a*.3, w0+a*.3), (0, w0+a), (0, w1-a), (a*.3, w1-a*.3), (a, w1)]
    return loft([c3(rr(l-2*d, h-2*d, max(r-d, .4), n, c), w) for d, w in b])
def cadre(le, he, re, li, hi, ri, w0, w1, a=1.2, n=64, ci=(0, 0)):
    e = lambda d, w: c3(rr(le-2*d, he-2*d, re-d, n), w); i = lambda d, w: c3(rr(li+2*d, hi+2*d, ri+d, n, ci), w)
    return loft([e(0, w0), e(0, w1-a), e(a*.3, w1-a*.3), e(a, w1), i(a, w1), i(a*.3, w1-a*.3), i(0, w1-a), i(0, w0)], False)
def spline(poly, n):
    p = A(*poly) if not isinstance(poly, np.ndarray) else poly; m = len(p); t = np.linspace(0, m, 600, endpoint=False); i = t.astype(int); f = (t-i)[:, None]
    q = (p[(i-1) % m]*(1-f)**3 + p[i % m]*(3*f**3-6*f**2+4) + p[(i+1) % m]*(-3*f**3+3*f**2+3*f+1) + p[(i+2) % m]*f**3)/6
    d = np.r_[0, np.cumsum(np.linalg.norm(np.roll(q, -1, 0)-q, axis=1))]; s = np.linspace(0, d[-1], n, endpoint=False); q = np.vstack([q, q[0]])
    return np.column_stack([np.interp(s, d, q[:, k]) for k in (0, 1)])
def cyl(r, w0, w1, c=(0, 0), n=32, a=.6, r0=0):
    if r0: p = [(r0, w0), (r-a, w0), (r, w0+a), (r, w1-a), (r-a, w1), (r0, w1)]; m = revolution(p, n)
    else: m = loft([c3(np.column_stack([np.cos(t:=np.arange(n)*2*PI/n), np.sin(t)])*q, w) for q, w in ((r-a, w0), (r, w0+a), (r, w1-a), (r-a, w1))])
    return sens(m[0] + A(c[0], c[1], 0), m[1])
def lisser(P, k):                                         # rééchantillonne une ligne de points (Catmull-Rom)
    P = np.asarray(P, float); Q = np.vstack([2*P[0]-P[1], P, 2*P[-1]-P[-2]]); out = []
    for i in range(1, len(P)):
        for f in np.linspace(0, 1, k, endpoint=False):
            a, b, c, d = Q[i-1:i+3]; out.append(.5*(2*b + (c-a)*f + (2*a-5*b+4*c-d)*f*f + (3*b-a-3*c+d)*f**3))
    return np.vstack([out, P[-1:]])
def branche(sec, axe, r=.45, k=5, n=24):
    """sections (position le long de l'axe, centre transverse, w, largeur, épaisseur) ; axe 0 = u, 1 = v"""
    cs = []
    for s, t, w, h, e in lisser(sec, k):
        q = rr(h, e, min(h, e)*r, n); cs.append(np.column_stack([np.full(n, s), t+q[:, 0], w+q[:, 1]]) if axe == 0 else np.column_stack([t+q[:, 0], np.full(n, s), w+q[:, 1]]))
    return loft(cs)
def bras(pts, larg, ep, k=6):
    """bras de pédale : ligne (x, y, z) dans un plan y constant, section plate"""
    C = lisser(pts, k); t = np.gradient(C, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; N = np.column_stack([-t[:, 2], 0*t[:, 0], t[:, 0]])
    L = np.interp(np.linspace(0, 1, len(C)), np.linspace(0, 1, len(larg)), larg)
    return loft([c + np.outer(q[:, 0], n) + np.outer(q[:, 1], A(0, 1, 0)) for c, n, l in zip(C, N, L) for q in [rr(l, ep, ep*.35, 16)]])
def cyl_y(r, y0, y1, x, z, n=32, a=.8, r0=0):
    P, T = cyl(r, y0, y1, n=n, a=a, r0=r0); return sens(np.column_stack([P[:, 0]+x, P[:, 2], P[:, 1]+z]), T)
def plaque_y(poly, y0, y1):
    p = A(*poly); return loft([np.column_stack([p[:, 0], np.full(len(p), y), p[:, 1]]) for y in (y0, y1)])
def bmonde(x0, x1, y0, y1, z0, z1, r=2):
    q = rr(y1-y0, z1-z0, r, 16, ((y0+y1)/2, (z0+z1)/2)); d = min(.8, (x1-x0)/4); c = q.mean(0); g = lambda x, k: np.column_stack([np.full(16, x), c+(q-c)*k])
    return loft([g(x0, .97), g(x0+d, 1), g(x1-d, 1), g(x1, .97)])
def miroir_u(m): return m[0]*A(-1, 1, 1), m[1][:, ::-1]

M = {}
# ------------------------------------------------------------------ volant (repère « volant », jante dans le plan w = 0)
th = np.arange(168)*2*PI/168; jc = 169*np.column_stack([np.cos(th), np.sin(th), 0*th])
bas = jc[:, 1] < -118; jc[bas, 1] = -118 - (jc[bas, 1]*-1-118)*.6                     # bas de jante aplati
dg = np.degrees(np.abs(np.arctan2(jc[:, 1], np.abs(jc[:, 0])) - np.radians(28))); rj = 16.4 + 2.2*np.exp(-(dg/11)**2)
M["pf_jante"] = pose(tube(jc, rj, 20, True), "volant")
pas = []; tg = np.roll(jc, -1, 0)-np.roll(jc, 1, 0); tg /= np.linalg.norm(tg, axis=1)[:, None]
for i in range(168):
    ri = np.cross(A(0, 0, 1), tg[i]); d = ri*.80+A(0, 0, .60); o = jc[i]+d*(rj[i]+.1); e = np.cross(d, tg[i]); pas.append(tube([o-tg[i]*1.9-e*1.3, o+tg[i]*1.9+e*1.3], .62, 5))
M["pf_couture"] = pose(reunir(*pas), "volant")
cont = spline(A([-70, 34], [-62, 62], [-20, 64], [20, 64], [62, 62], [70, 34], [66, -14], [48, -52], [18, -62], [-18, -62], [-48, -52], [-66, -14]), 72)[::-1]
k = lambda s, w: c3(cont*s, w)
lat = [(67, 2.5, -41, 58, 26), (84, 3, -36, 54, 27), (112, 6, -25, 46, 24), (142, 9, -10, 38, 20), (165, 10, 0, 36, 15)]
br = branche(lat, 0)
M["pf_branches"] = pose(reunir(loft([k(.70, -80), k(.86, -78), k(.98, -66), k(1.06, -46), k(1.07, -31), k(1.055, -29.5), k(1.03, -30), k(1.0, -40), k(.93, -74)]), br, miroir_u(br),
    branche([(-60.5, 0, -48, 52, 24), (-78, 0, -42, 48, 24), (-105, 0, -26, 42, 20), (-128, 0, -10, 40, 17), (-142, 0, -1, 44, 14)], 1)), "volant")
def u_bas(s): return [(-60, s*17, -33.5, 7, 6), (-84, s*16.5, -26.5, 7, 6), (-106, s*15, -14.8, 7, 6), (-124, s*14.5, -3.2, 7, 6)]
M["pf_satin_vol"] = pose(reunir(branche(u_bas(1), 1), branche(u_bas(-1), 1)), "volant")
arm = [cyl(17, -74.2, -67, n=36, r0=8.2)] + [cyl(4.6, -74.2, -42, (43*np.cos(a), 43*np.sin(a)), 20) for a in np.radians((38, 142, 270))]
hx = np.column_stack([np.cos(q := np.arange(6)*PI/3), np.sin(q)])
vis = [cyl(13, -72, -69, n=36), loft([c3(hx*9, -69.2), c3(hx*9, -64.6), c3(hx*8, -64)])]
M["pf_moyeu"] = pose(reunir(*arm), "volant"); M["pf_vis"] = pose(reunir(*vis), "volant")
# touches au volant : un bloc par branche
def touches():
    P, T = boite(54, 46, -9, 0, 13, 1.6, n=40); a = np.radians(13); R = A([np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)])
    f = lambda m: (m[0] @ R.T + A(96, 5, -11.5), m[1])
    c = [boite(24, 11, -1, 2.2, 4, .8, (0, y)) for y in (13.5, -13.5)] + [boite(11, 13, -1, 2.2, 4, .8, (x, 0)) for x in (-17, 17)]
    return f((P, T)), f(reunir(*c)), f(cyl(9, -1, 1.6, (0, 0), 28))
t0, t1, t2 = touches()
M["pf_touches_fond"] = pose(reunir(t0, miroir_u(t0)), "volant"); M["pf_touches"] = pose(reunir(t1, miroir_u(t1)), "volant"); M["pf_touches_satin"] = pose(reunir(t2, miroir_u(t2)), "volant")
REP["touche_d"] = REP["volant"] @ np.block([[A([np.cos(g := np.radians(13)), 0, -np.sin(g)], [0, 1, 0], [np.sin(g), 0, np.cos(g)]), A([96], [5], [-11.5])], [np.zeros((1, 3)), np.ones((1, 1))]])
REP["touche_g"] = REP["volant"] @ np.block([[A([np.cos(g), 0, np.sin(g)], [0, 1, 0], [-np.sin(g), 0, np.cos(g)]), A([-96], [5], [-11.5])], [np.zeros((1, 3)), np.ones((1, 1))]])
# airbag : couvercle bombé, platine, générateur
M["pf_ab_couvercle"] = pose(loft([k(.95, -37), k(.975, -36), k(.978, -30), k(.975, -25.5), k(.96, -21.5), k(.90, -18), k(.80, -15), k(.66, -12.4), k(.5, -10.4), k(.33, -9.2), k(.14, -8.6)]), "volant")
M["pf_ab_badge"] = pose(revolution([(0.01, -9.5), (15, -9.5), (16.2, -8.6), (16, -7.4), (14.6, -6.9), (13.6, -7.5), (12, -7.8), (.01, -7.2)], 48), "volant")
M["pf_ab_platine"] = pose(reunir(loft([k(.80, -41.5), k(.92, -41.2), k(.92, -37), k(.8, -37)]), *[cyl(3, -46, -41, (50*np.cos(a), 44*np.sin(a)), 16) for a in np.radians((0, 90, 180))]), "volant")
M["pf_ab_gaz"] = pose(revolution([(.01, -62), (27, -62), (30, -60.5), (31, -58), (31, -50), (37, -49.6), (37, -47.6), (31, -47.2), (31, -41.4), (.01, -41.4)], 48), "volant")
M["pf_ab_prise"] = pose(reunir(boite(15, 11, -63.4, -61.6, 2, .5, (-9, 0)), boite(15, 11, -63.4, -61.6, 2, .5, (9, 0))), "volant")

# ------------------------------------------------------------------ contacteur tournant
M["pf_ct_corps"] = pose(reunir(revolution([(46, -108), (46, -85), (45, -84), (41, -84), (41, -104), (24.5, -104), (24.5, -84), (20, -84), (20, -108)], 72),
    boite(40, 13, -107, -90, 2, .6, (0, -47.5)), *[boite(9, 12, -107, -98, 3, .6, (47*s, 10)) for s in (1, -1)]), "volant")
ns = 220; a = np.linspace(0, 2*PI*5, ns); rs = np.linspace(27, 39.5, ns); L = [np.column_stack([rs*np.cos(a), rs*np.sin(a), np.full(ns, w)]) for w in (-102, -88)]
P = np.vstack(L); T = np.array([q for i in range(ns-1) for q in ([i, i+1, ns+i+1], [i, ns+i+1, ns+i])])
M["pf_ct_ruban"] = pose(sens(*epaissir(P, T, normales(P, T), .5)), "volant")
M["pf_ct_glace"] = pose(revolution([(24.6, -86), (40.9, -86), (40.9, -84.6), (24.6, -84.6)], 72), "volant")
M["pf_ct_prise"] = pose(boite(17, 9, -84.6, -81.4, 2, .6, (0, 33)), "volant")
M["pf_ct_prise_noire"] = pose(reunir(boite(20, 9, -84.6, -81.4, 2, .6, (-21, -26)), boite(30, 8, -110, -106.8, 1, .4, (0, -47.5))), "volant")
M["pf_ct_ergot"] = pose(reunir(boite(12, 7, -84.4, -80.8, 2.5, .8, (31, 22)), boite(5, 5, -92, -81.5, 1.5, .5, (34, 25.5))), "volant")

# ------------------------------------------------------------------ commodos et support
n = 48; ro = c3(np.column_stack([np.cos(q := (np.arange(n)+.5)*2*PI/n), np.sin(q)])*24.5, 0); ext = rr(94, 84, 9, n)
M["pf_support"] = pose(reunir(loft([c3(ext, -166), c3(ext, -108.3), ro+A(0, 0, -108.3), ro+A(0, 0, -166)], False),
    *[boite(60, 5, -160, -116, 2, .8, (0, 43.5*s)) for s in (1, -1)], boite(46, 9, -156, -128, 2, .8, (0, -47)), *[boite(9, 18, -158, -148, 3, .8, (x, 49.3*s)) for x in (-24, 24) for s in (1, -1)]), "volant")
man = [(68, 0, -130, 17, 14), (88, 0, -129, 15, 12.5), (106, 1.5, -124, 17, 13), (122, 3.5, -115, 23, 14.5), (134, 5, -110.5, 26, 16), (152, 6, -110, 27, 16), (172, 6, -110, 27, 16)]
corps = reunir(boite(25.4, 58, -152, -114, 4, 1, (59.8, 0)), boite(8, 18, -140, -120, 3, 1, (74, 0)), boite(18, 14, -164, -151, 2, .6, (60, -12)))
nb = 36; q = np.arange(nb)*2*PI/nb; el = lambda u, f: np.column_stack([np.full(nb, u), 6+14*np.cos(q)*f, -110+9*np.sin(q)*f])
cr = lambda u: np.column_stack([np.full(nb, u), 6+(14.6+(np.arange(nb) % 2)*.9)*np.cos(q), -110+(9.4+(np.arange(nb) % 2)*.9)*np.sin(q)])
bague = loft([el(174, .92), el(174.6, 1), cr(176), cr(193), el(194.5, 1), el(198, .93), el(200, .75), el(200.6, .4)])
col = loft([el(171.5, .8), el(174.4, .8)])
for nom, s in (("d", 1), ("g", -1)):
    f = (lambda m: m) if s > 0 else miroir_u
    M["pf_com_corps_"+nom] = pose(f(corps), "volant"); M["pf_com_manette_"+nom] = pose(f(reunir(branche(man, 0, .42), col)), "volant"); M["pf_com_bague_"+nom] = pose(f(bague), "volant")
# ------------------------------------------------------------------ habillage de colonne : deux coques minces, passages de manettes
ws = np.array([-84, -86, -90, -96, -104, -112, -118, -124, -130, -136, -142, -155, -170, -190, -216.])
aa = np.interp(-ws, [84, 86, 90, 96, 104, 112, 142, 216], [54, 60, 66, 71.5, 75.5, 78, 79, 76]); bb = np.interp(-ws, [84, 86, 90, 96, 104, 112, 142, 216], [54, 57, 59, 60.5, 61.5, 62, 62, 57]); ee = np.interp(-ws, [84, 104, 216], [2.1, 3.0, 3.2])
fs = np.r_[0, .03, .0975, np.linspace(.2, PI-.2, 30), PI-.0975, PI-.03, PI]
def coque(s):
    G = np.array([[[a*np.sign(np.cos(f))*abs(np.cos(f))**(2/e), s*(b*max(np.sin(f), 0)**(2/e)+.25), w] for f in fs] for w, a, b, e in zip(ws, aa, bb, ee)])
    nf = len(fs); F = [[i*nf+j, i*nf+j+1, (i+1)*nf+j+1, (i+1)*nf+j] for i in range(len(ws)-1) for j in range(nf-1) if not (-143 < ws[i+1] and ws[i] < -117 and (j < 2 or j > nf-4))]
    P = G.reshape(-1, 3); P, T = compact(P, triangles(P, np.array(F))); N = normales(P, T)
    if (N[:, :2]*P[:, :2]).sum() < 0: T = T[:, ::-1]; N = -N
    return sens(*epaissir(P, T, N, 2.4))
M["pf_coque_h"] = pose(coque(1), "volant"); M["pf_coque_b"] = pose(coque(-1), "volant")
# colonne et sa traverse (contexte)
M["pf_colonne"] = reunir(pose(cyl(12, -168, -80.3, n=32), "volant"), pose(cyl(26, -400, -166.5, n=40, a=2), "volant"), pose(boite(84, 26, -330, -250, 5, 2, (0, 26)), "volant"),
    *[tube([(690, YC+s*34, 600), (735, YC+s*34, 690), (782, YC+s*34, 752)], 9, 12) for s in (1, -1)], cyl_y(24, -235, 685, 800, 765, 40),
    *[tube([(805, y, 765), (890, y, 775)], 12, 14) for y in (-190, 640)])

# ------------------------------------------------------------------ planche de bord : peau continue, ouvertures aux façades
TR = [(YC-160, YC+160, 78, 198), (YC-79, YC+79, -75.3, 48.7), (-108, 108, -2, 72), (148, 182, -7, 27), (8, 108, 124, 172), (-108, -8, 124, 172), (556, 650, 124, 172)]
def lignes(b, pas): 
    b = sorted(set(b)); out = [b[0]]
    for p, q in zip(b, b[1:]): m = max(1, int(round((q-p)/pas))); out += list(p+(q-p)*np.arange(1, m+1)/m)
    return np.array(out)
ys = lignes([-240, 690, 140, 175, 205, 535, 565, 600]+[x for t in TR for x in t[:2]], 26); vs = lignes([-85, 208]+[x for t in TR for x in t[2:]], 40)
def profil(y):
    d = abs(y-YC); H = np.clip((262-d)/92, 0, 1); H = H*H*(3-2*H); g = lambda *p: lisser(p, 3)
    b = REP["planche"]; pl = [(b @ A(-y, v, 0, 1))[[0, 2]] for v in vs]
    dessous = g((720, 512), (640, 498), (585, 504), (560, 518), (551, 536), tuple(pl[0]))[:-1]
    x = pl[-1][0]; dessus = g(tuple(pl[-1]), (x-30*H+1, 847+H), (x-43*H+5, 856+2*H), (x-40*H+14, 868+6*H), (652-20*H, 882+18*H), (705, 896+26*H), (800, 910+14*H), (920, 920+2*H), (985, 902))[1:]
    return np.vstack([dessous, pl, dessus]), len(dessous)
G = [profil(y) for y in ys]; nd = G[0][1]; G = np.array([[[p[0], y, p[1]] for p in g[0]] for y, g in zip(ys, G)]); nv = G.shape[1]; F = []
for i in range(len(ys)-1):
    for j in range(nv-1):
        y = (ys[i]+ys[i+1])/2; jv = j-nd; v = (vs[jv]+vs[jv+1])/2 if 0 <= jv < len(vs)-1 else None
        if v is not None and any(a < y < b and c < v < d for a, b, c, d in TR): continue
        F.append([i*nv+j, (i+1)*nv+j, (i+1)*nv+j+1, i*nv+j+1])
P = G.reshape(-1, 3); P, T = compact(P, triangles(P, np.array(F))); N = normales(P, T)
if N[:, 0].sum() > 0: T = T[:, ::-1]; N = -N
M["pf_planche"] = sens(*epaissir(P, T, N, 4))
# aérateurs et jonc (contexte de la planche)
def aer(y0, y1, v0, v1):
    l, h, c = y1-y0, v1-v0, (-(y0+y1)/2, (v0+v1)/2); dep = lambda m: (m[0]+A(c[0], c[1], 0), m[1])
    return dep(cadre(l+10, h+10, 9, l-8, h-8, 6, .1, 4)), dep(reunir(*[boite(l-7, 2.4, -14, 1, 1, .5, (0, q)) for q in np.linspace(-h/2+11, h/2-11, 4)], *[boite(2, h-7, -34, -16, .9, .4, (q, 0)) for q in np.linspace(-l/2+12, l/2-12, 7)], cadre(l-1, h-1, 7, l-8, h-8, 5, -36, .2, .4)))
ae = [aer(*t) for t in TR[4:]]
M["pf_aer_cadre"] = pose(reunir(*[a[0] for a in ae]), "planche"); M["pf_aer_ailettes"] = pose(reunir(*[a[1] for a in ae]), "planche")
M["pf_jonc"] = pose(reunir(boite(432, 8, .05, 4, 3.5, 1.4, (20, 98)), boite(140, 8, .05, 4, 3.5, 1.4, (-615, 98))), "planche")
# tablier et plancher (contexte translucide)
pr = lisser([(895.2, 900), (895.2, 600), (895.2, 300), (884, 200), (830, 125), (740, 96), (600, 90)], 5); yy = np.linspace(-240, 690, 8)
P = np.array([[x, y, z] for y in yy for x, z in pr]); m = len(pr); T = triangles(P, np.array([[i*m+j, (i+1)*m+j, (i+1)*m+j+1, i*m+j+1] for i in range(7) for j in range(m-1)])); N = normales(P, T)
M["pf_tablier"] = sens(*epaissir(P, T, N if N[:, 0].sum() < 0 else -N, 2))

# ------------------------------------------------------------------ combiné d'instruments
M["pf_cb_boitier"] = pose(reunir(boite(314, 114, -50, -5, 14, 2), boite(250, 84, -64, -49, 12, 2, (0, 4)), *[boite(3, 100, -56, -48, 1, .5, (x, 0)) for x in (-146, -136, 136, 146)],
    boite(46, 18, -74, -62, 3, 1, (60, 8))), "combine")
M["pf_cb_prise"] = pose(boite(38, 11, -76, -73, 2, .5, (60, 8)), "combine")
M["pf_cb_fond"] = pose(boite(304, 104, -4.8, -2, 19, .6, n=64), "combine")
def cad(x): return [revolution([(47.6, -2.1), (50, -2.1), (50, 1), (48.6, 2), (47.4, 1)], 72), revolution([(17, -2.1), (18.2, -2.1), (18, -.8), (17.2, -.8)], 48)]
M["pf_cb_anneaux"] = pose(reunir(*[(m[0]+A(x, 0, 0), m[1]) for x in (-98, 98) for m in cad(x)]), "combine")
M["pf_cb_ecran"] = pose(boite(78, 88, -2.1, -1.2, 8, .3), "combine")
def aig(x, d, L=40):
    a = np.radians(d); u, v = A(np.cos(a), np.sin(a)), A(-np.sin(a), np.cos(a)); c = A(x, 0); p = np.array([c-u*9+v*1.9, c-u*9-v*1.9, c+u*L-v*.5, c+u*L+v*.5]); return loft([c3(p, .3), c3(p, 1.5)])
M["pf_cb_aiguilles"] = pose(reunir(aig(-98, 225), aig(98, 225)), "combine")
M["pf_cb_moyeux"] = pose(reunir(*[cyl(8, -2, 3, (x, 0), 32, 1.2) for x in (-98, 98)]), "combine")
M["pf_cb_cadre"] = pose(cadre(338, 138, 33, 304.5, 105, 19.5, .1, 9, 2.5, 80), "combine")
M["pf_cb_glace"] = pose(loft([c3(rr(304, 104.4, 19, 64), 3.6), c3(rr(304, 104.4, 19, 64), 4.8), c3(rr(250, 74, 16, 64), 6.2), c3(rr(120, 30, 10, 64), 6.8)]), "combine")

# ------------------------------------------------------------------ écran central
M["pf_ec_coque"] = pose(reunir(boite(268, 158, -13, -1.6, 15, 3, n=64), boite(196, 104, -21, -12, 12, 3)), "ecran")
M["pf_ec_dalle"] = pose(boite(265, 155, -2, 0, 13.5, .7, n=64), "ecran")
M["pf_ec_jonc"] = pose(cadre(271, 161, 16.5, 265.4, 155.4, 13.7, -5, -.4, .6), "ecran")
M["pf_ec_prise"] = pose(boite(34, 10, -25, -20.5, 1.5, .5, (-62, -34)), "ecran")
pied = [np.column_stack([rr(l, e, 5, 32)[:, 0]*0+x+rr(l, e, 5, 32)[:, 1], -rr(l, e, 5, 32)[:, 0], np.full(32, z)]) for l, e, x, z in ((120, 12, 622, 958), (124, 14, 620, 930), (130, 16, 624, 902), (134, 18, 629, 885), (134, 20, 633, 875.5))]
M["pf_ec_pied"] = loft(pied)

# ------------------------------------------------------------------ façade de climatisation, touche de détresse
M["pf_cl_corps"] = pose(reunir(boite(212, 70, -46, .3, 6, 1.5), boite(150, 50, -54, -45, 5, 1.5), boite(40, 14, -62, -53, 2, .6, (-30, 8))), "clim")
M["pf_cl_facade"] = pose(boite(234, 90, .2, 5, 13, 1.6, n=64), "clim")
def molette(x):
    nn = 72; q = np.arange(nn)*2*PI/nn; o = lambda r, w, d=0: c3(np.column_stack([np.cos(q), np.sin(q)])*(r+(np.arange(nn) % 3 == 0)*d)[:, None], w)+A(x, 0, 0)
    e = np.zeros(nn); return loft([o(22+e, 4.8), o(22+e, 7), o(21.4+e, 8, -.0), o(21+e, 9, .8), o(20.4+e, 21, .8), o(19.6+e, 23.4), o(18+e, 24.4), o(15.5+e, 24.4), o(14.8+e, 23.2)])
M["pf_cl_molettes"] = pose(reunir(molette(-88), molette(88)), "clim")
M["pf_cl_bagues"] = pose(reunir(*[(m[0]+A(x, 0, 0), m[1]) for x in (-88, 88) for m in (revolution([(22.4, 4.8), (25, 4.8), (25, 6.4), (24, 7.2), (22.4, 6.6)], 72),)]), "clim")
M["pf_cl_lcd"] = pose(boite(112, 24, 4.6, 5.6, 4, .4, (0, 25)), "clim")
TC = [(-45, -1), (-24, -1), (24, -1), (45, -1), (-44, -26), (-22, -26), (0, -26), (22, -26), (44, -26)]
M["pf_cl_touches"] = pose(reunir(*[boite(19 if y < -5 else 18, 15 if y < -5 else 17, 4.6, 7.4, 3, .9, (x, y)) for x, y in TC]), "clim")
M["pf_detresse"] = pose(boite(26, 19, 4.6, 8.4, 4, 1.1, (0, -1)), "clim")

# ------------------------------------------------------------------ bouton de démarrage
M["pf_dm_corps"] = pose(reunir(cyl(16, -34, .4, n=40, a=1), boite(20, 13, -46, -33, 2, .8)), "depart")
M["pf_dm_bague"] = pose(revolution([(20.4, .15), (26, .15), (26, 2.4), (24.6, 4.4), (22, 5), (20.4, 4)], 72), "depart")
M["pf_dm_touche"] = pose(revolution([(.01, .3), (20, .3), (20, 4.4), (19, 5.6), (15, 5.0), (.01, 4.6)], 72), "depart")

# ------------------------------------------------------------------ pédalier (repère du véhicule)
XP, ZP = 815, 455; lig = lambda y: [(XP, y, ZP), (806, y, 400), (782, y, 325), (742, y, 250), (712, y, 207)]
M["pf_pd_bras_emb"] = reunir(bras(lig(478), [30, 27, 25, 24, 24], 9), cyl_y(15, 455, 501, XP, ZP), cyl_y(7, 468, 495, 803, 388))
M["pf_pd_bras_fr"] = reunir(bras(lig(385), [34, 31, 28, 26, 26], 11), cyl_y(16, 357, 413, XP, ZP), cyl_y(7, 374, 402, 803, 388))
def patin(l, h):
    return reunir(boite(l, h, -4, 6, 9, 2.2, n=40), *[boite(l-15, 4.2, 5, 9, 2, 1.2, (0, q)) for q in np.linspace(-h/2+10, h/2-10, 5)])
for nom in ("emb", "fr"):
    l = 60 if nom == "emb" else 70
    M["pf_pd_semelle_"+nom] = pose(boite(l-6, 48, -8, -3.6, 7, 1), "pad_"+nom); M["pf_pd_patin_"+nom] = pose(patin(l, 54), "pad_"+nom)
joue = [(894, 512), (894, 405), (860, 415), (828, 432), (796, 436), (792, 455), (798, 474), (830, 486), (860, 506)][::-1]
M["pf_pd_support"] = reunir(*[plaque_y(joue, y, y+3) for y in (342, 424, 512)], bmonde(891, 895, 334, 530, 398, 520, 10), bmonde(840, 843, 342, 515, 480, 492, 2))
M["pf_pd_axe"] = reunir(cyl_y(7, 336, 521, XP, ZP), *[cyl_y(11, a, b, XP, ZP, 6) for a, b in ((332, 340), (516.5, 524))], *[tube([(887, y, z), (892, y, z)], 7, 6) for y in (346, 440, 508) for z in (410, 508)])
el = lambda y0, y1, r, t: np.array([[XP+r*np.cos(a), y0+(y1-y0)*a/(2*PI*t), ZP+r*np.sin(a)] for a in np.linspace(0, 2*PI*t, int(18*t)+1)])
M["pf_pd_ressort"] = reunir(tube(np.vstack([[(806, 453, 402)], el(449, 430, 8.9, 5), [(850, 428.4, 462)]]), 1.7, 8), tube([(803, 490, 388), (893, 490, 392)], 4.5, 14), tube([(803, 398, 388), (893, 398, 392)], 5.5, 14))
# accélérateur : module de pédale suspendue
ya = 292
M["pf_ac_corps"] = reunir(bmonde(858, 895, ya-30, ya+26, 385, 500, 9), cyl_y(29, ya-28, ya-8, 848, 445, 48, 2), cyl_y(29, ya+8, ya+24, 848, 445, 48, 2), bmonde(888, 895, ya-44, ya+40, 392, 414, 8), bmonde(888, 895, ya-24, ya+20, 495, 520, 8))
M["pf_ac_capteur"] = reunir(cyl_y(24, ya-37, ya-27.6, 848, 445, 48, 2), bmonde(846, 884, ya-46, ya-29, 462, 486, 3))
M["pf_ac_prise"] = bmonde(832, 846.4, ya-44.5, ya-30.5, 464, 484, 2)
M["pf_ac_bras"] = reunir(bras([(848, ya, 445), (842, ya, 390), (826, ya, 325), (802, ya, 262), (778, ya, 222)], [40, 30, 26, 24, 24], 13), cyl_y(20, ya-7.4, ya+7.4, 848, 445, 40, 1))
M["pf_ac_pale"] = pose(reunir(boite(48, 112, -7, 3, 10, 2.4, n=40), *[boite(34, 4, 2, 5.4, 1.8, 1.2, (0, q)) for q in np.linspace(-42, 42, 8)]), "pad_acc")
M["pf_ac_vis"] = reunir(*[tube([(882, y, z), (889, y, z)], 6.5, 6) for y, z in ((ya-37, 403), (ya+34, 403), (ya-2, 510))])

if __name__ == "__main__":
    ici = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); dst = os.path.join(ici, "scad", "poste_conduite_formes.scad")
    t = "// Fichier produit par outils/poste_conduite_formes.py : ne pas modifier à la main.\n"
    for kk, m in REP.items(): t += f"pf_R_{kk} = [" + ",".join("[%s]" % ",".join("%.6g" % x for x in l) for l in m) + "];\n"
    tot = 0
    for kk, m in M.items():
        t += scad_module(kk, m, f"{len(m[1])} triangles"); tot += len(m[1])
        v = np.einsum("ij,ij->i", m[0][m[1][:, 0]], np.cross(m[0][m[1][:, 1]], m[0][m[1][:, 2]])).sum()/6
        if v <= 0: print("volume négatif", kk, v)
    open(dst, "w").write(t); print(len(M), "modules,", tot, "triangles")
