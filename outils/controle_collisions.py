#!/usr/bin/env python3
"""Contrôle numérique d'un thème à partir des STL fabriqués (numpy seul).

  inter.py THEME [--t 0|1] [--min 5] [--n 110] [--near 0.6] [--noctx]

Chaque STL est découpé en corps connexes. Pour chaque paire de corps dont les boîtes se touchent :
volume commun (mm3) et profondeur approchée, par rayons parallèles (parité) sur une grille fine.
Puis graphe de contact (distance < near) : les corps isolés « flottent ».
Les morceaux `variante` sont ignorés à t=0.
"""
import argparse, json, os, sys
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ap = argparse.ArgumentParser()
ap.add_argument("theme"); ap.add_argument("--t", type=float, default=0)
ap.add_argument("--min", type=float, default=5); ap.add_argument("--n", type=int, default=110)
ap.add_argument("--near", type=float, default=0.6); ap.add_argument("--variants", action="store_true")
ap.add_argument("--pair", default=""); ap.add_argument("--models", default=f"{ROOT}/web/models")
a = ap.parse_args()

def load(path):
    b = open(path, "rb").read(); n = int.from_bytes(b[80:84], "little")
    r = np.frombuffer(b[84:84+50*n], dtype=[("n","<f4",3),("v","<f4",(3,3)),("a","<u2")])
    return r["v"].astype(np.float64)

def split(tri):
    key = np.round(tri.reshape(-1,3)*1e3).astype(np.int64)
    _, inv = np.unique(key, axis=0, return_inverse=True); f = inv.reshape(-1,3)
    lab = np.arange(f.max()+1)
    while True:
        m = lab[f].min(axis=1); new = lab.copy()
        np.minimum.at(new, f.ravel(), np.repeat(m,3)); new = new[new]
        if (new == lab).all(): break
        lab = new
    cl = lab[f[:,0]]; out = []; holes = []
    for c in np.unique(cl):
        t = tri[cl == c]
        vol = np.einsum("ij,ij->i", t[:,0], np.cross(t[:,1], t[:,2])).sum()/6
        (out if vol > 0 else holes).append(t)
    for h in holes:                                       # cavité interne : rattachée au corps qui la contient
        lo, hi = h.min((0,1)), h.max((0,1)); best = None
        for i, t in enumerate(out):
            if (t.min((0,1)) <= lo+1e-3).all() and (t.max((0,1)) >= hi-1e-3).all():
                s = np.prod(np.ptp(t.reshape(-1,3), axis=0))
                if best is None or s < best[0]: best = (s, i)
        if best: out[best[1]] = np.concatenate([out[best[1]], h])
    return out

th = json.load(open(f"{ROOT}/scad/themes/{a.theme}.json")); B = []
for p in th["pieces"]:
    for i, g in enumerate(p["geo"]):
        if g.get("variante") and a.t < 0.35 and not a.variants: continue
        f = f"{a.models}/{a.theme}/{p['id']}__{i}.stl"
        e = np.array(g.get("explode", p.get("explode", [0,0,0])), float)*a.t
        name = g["call"].rstrip(";").strip()
        parts = split(load(f))
        for k, t in enumerate(parts):
            t = t + e
            B.append(dict(piece=p["id"], call=name, name=f"{name}" + (f"#{k+1}" if len(parts) > 1 else ""), geo=(p["id"], i),
                          tri=t, lo=t.min((0,1)), hi=t.max((0,1))))

def inside(tri, ox, oy, zs):
    """occupation [x,y,z] par parité le long de z"""
    nx, ny = len(ox), len(oy); occ = np.zeros((nx, ny, len(zs)+1), np.int32)
    lo, hi = tri.min(1), tri.max(1)
    keep = (hi[:,0] >= ox[0]) & (lo[:,0] <= ox[-1]) & (hi[:,1] >= oy[0]) & (lo[:,1] <= oy[-1])
    tri, lo, hi = tri[keep], lo[keep], hi[keep]
    i0 = np.searchsorted(ox, lo[:,0]); i1 = np.searchsorted(ox, hi[:,0], "right")
    j0 = np.searchsorted(oy, lo[:,1]); j1 = np.searchsorted(oy, hi[:,1], "right")
    for t, a0, a1, b0, b1 in zip(tri, i0, i1, j0, j1):
        if a0 >= a1 or b0 >= b1: continue
        (x1,y1,z1),(x2,y2,z2),(x3,y3,z3) = t
        d = (y2-y3)*(x1-x3)+(x3-x2)*(y1-y3)
        if abs(d) < 1e-12: continue
        X = ox[a0:a1,None]; Y = oy[None,b0:b1]
        l1 = ((y2-y3)*(X-x3)+(x3-x2)*(Y-y3))/d; l2 = ((y3-y1)*(X-x3)+(x1-x3)*(Y-y3))/d; l3 = 1-l1-l2
        m = (l1 >= 0) & (l2 >= 0) & (l3 >= 0)
        if not m.any(): continue
        z = l1*z1+l2*z2+l3*z3
        ii, jj = np.nonzero(m); k = np.searchsorted(zs, z[m])
        np.add.at(occ, (ii+a0, jj+b0, k), 1 if d > 0 else -1)     # signe : robuste aux recouvrements
    return np.cumsum(occ, axis=2)[:,:,:-1] != 0

def dil(o):
    r = o.copy()
    for ax in range(3):
        s = [slice(None)]*3; q = [slice(None)]*3; s[ax] = slice(1,None); q[ax] = slice(None,-1)
        n = r.copy(); n[tuple(s)] |= r[tuple(q)]; n[tuple(q)] |= r[tuple(s)]; r = n
    return r
def ero(o): return ~dil(~o)

par = list(range(len(B)))
def find(i):
    while par[i] != i: par[i] = par[par[i]]; i = par[i]
    return i
res = []; rng = np.random.default_rng(1); m = a.near
LO = np.array([b["lo"] for b in B]); HI = np.array([b["hi"] for b in B])
for i in range(len(B)):
    near = np.nonzero((LO[i+1:] <= HI[i]+m).all(1) & (HI[i+1:] >= LO[i]-m).all(1))[0] + i + 1
    for j in near:
        A, C = B[i], B[j]
        if a.pair and not (a.pair in A["name"] or a.pair in C["name"]): continue
        lo = np.maximum(A["lo"], C["lo"]) - m; hi = np.minimum(A["hi"], C["hi"]) + m; s = hi - lo
        h = max(m*0.95, 0) if (np.prod(s/(m*0.95)) < 3e6) else (np.prod(s)/3e6)**(1/3)
        h = min(h, max(min(s)/8, 0.12)); h = max(h, (np.prod(s)/6e6)**(1/3))
        g = max(0, 1.6*h - m); lo = lo - g; hi = hi + g                       # marge d'au moins une maille de chaque côté
        ax = [np.arange(lo[k] + h*rng.uniform(.3,.6), hi[k], h) for k in range(3)]
        if min(map(len, ax)) < 1: continue
        oa = inside(A["tri"], *ax); oc = inside(C["tri"], *ax); c = oa & oc; n = int(c.sum())
        if n:
            d = 0; e = c
            while e.any() and d < 60: e = ero(np.pad(e, 1))[1:-1,1:-1,1:-1]; d += 1
            idx = np.argwhere(c); ctr = [ax[k][idx[:,k]].mean() for k in range(3)]
            res.append((n*h**3, d*h*2, A["name"], C["name"], A["geo"] == C["geo"], A["piece"] == C["piece"], ctr,
                        [(ax[k][idx[:,k].min()], ax[k][idx[:,k].max()]) for k in range(3)]))
        touch = n > 0
        if not touch:
            k = max(1, int(np.ceil(m/h))); da = oa
            for _ in range(min(k, 6)): da = dil(da)
            touch = bool((da & oc).any())
        if touch: par[find(i)] = find(j)
print(f"== {a.theme} t={a.t} : {len(B)} corps")
for v, d, x, y, sg, sp, c, bb in sorted(res, reverse=True):
    if v < a.min: continue
    print(f"{v:9.0f} mm3 ~{d:5.1f} mm  {x}  x  {y}   @({c[0]:.0f},{c[1]:.0f},{c[2]:.0f})  " + " ".join(f"{q:.1f}..{w:.1f}" for q, w in bb) + (" [même pièce]" if sp else ""))
groups = {}
for i in range(len(B)): groups.setdefault(find(i), []).append(i)
gs = sorted(groups.values(), key=len, reverse=True)
print(f"-- {len(gs)} groupe(s) de contact ; hors du groupe principal :")
for g in gs[1:]:
    print("   ", len(g), "|", ", ".join(sorted({B[i]["name"] for i in g}))[:200], "| z", round(min(B[i]["lo"][2] for i in g),1), "| centre", np.round(np.mean([(B[i]["lo"]+B[i]["hi"])/2 for i in g],axis=0),0))
