"""Small modelling toolkit. Models are built in game axes (Y up, facing -Z, +X right)
and split into body parts, so the game can move arms, legs and weapons separately."""
import math, random
import numpy as np
from math import sin, cos, pi, tau

SKIN, COAT, LEGS, BLACK, WOOD, STEEL, FACING, WHITE, HORSE, BRASS, BOOT, HAIR, LACE, PLUME, LEATHER, CANVAS = range(16)
PAL_NAMES = ["Skin", "Coat", "Trousers", "Black", "Wood", "Steel", "Facing", "White", "Horse", "Brass", "Boot", "Hair", "Lace", "Plume", "Leather", "Canvas"]
# body part -> (name, pivot)
PARTS = {0: ("body", (0, 0, 0)), 1: ("thigh_L", (-.095, .9, 0)), 2: ("thigh_R", (.095, .9, 0)), 3: ("weapon", (0, 0, 0)),
 4: ("arm_R", (.215, 1.40, 0)), 5: ("arm_L", (-.215, 1.40, 0)), 6: ("shin_L", (-.095, .48, 0)), 7: ("shin_R", (.095, .48, 0)),
 8: ("forearm_R", (.215, 1.12, 0)), 9: ("forearm_L", (-.215, 1.12, 0)), 20: ("horse_body", (0, 0, 0)), 21: ("leg_FL", (-.15, 1.1, -.58)),
 22: ("leg_FR", (.15, 1.1, -.58)), 23: ("leg_BL", (-.15, 1.15, .72)), 24: ("leg_BR", (.15, 1.15, .72)), 25: ("horse_head", (0, 1.42, -.66)),
 26: ("rider", (0, 0, 0)), 27: ("rider_arm_R", (.215, 2.06, .05)), 28: ("shin_FL", (-.15, .57, -.59)), 29: ("shin_FR", (.15, .57, -.59)),
 30: ("shin_BL", (-.15, .59, .91)), 31: ("shin_BR", (.15, .59, .91)), 32: ("tail", (0, 1.38, .95)), 33: ("rider_forearm_R", (.215, 1.78, .05)), 34: ("sabre", (0, 0, 0))}

def V(*a): return np.array(a, float)
def unit(v): return v / max(np.linalg.norm(v), 1e-9)

def catmull(P, sub):
    P = np.asarray(P, float)
    if sub <= 1 or len(P) < 3: return P
    Q = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out = []
    for i in range(1, len(Q) - 2):
        a, b, c, d = Q[i - 1:i + 3]
        for k in range(sub):
            t = k / sub
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out.append(P[-1])
    return np.array(out)

class Model:
    def __init__(s, lod=0):
        s.v, s.f, s.pal, s.part, s.comp = [], [], [], [], []
        s.lod = lod; s.nc = 0; s.xf = None
        s.rng = random.Random(5)
    def add(s, part, pal, vs, fs):
        o = len(s.v)
        for p in vs:
            p = np.asarray(p, float)
            s.v.append(s.xf(p) if s.xf else p)
        for f in fs:
            s.f.append([o + i for i in f]); s.pal.append(pal); s.part.append(part); s.comp.append(s.nc)
        s.nc += 1
    def seg(s, hi, lo): return hi if s.lod == 0 else lo
    # ---- a skin stretched over cross sections. ring = (centre, half axis u, half axis v)
    def loft(s, part, pal, rings, n=14, n1=6, sub=3, p=2.0, caps=(1, 1), jitter=0):
        R = np.array([np.concatenate([r[0], r[1], r[2]]) for r in rings], float)
        if s.lod == 0: R = catmull(R, sub)
        elif len(R) > 5: R = R[sorted({0, len(R) - 1, *np.linspace(0, len(R) - 1, 5).round().astype(int)})]
        n = s.seg(n, n1); vs = []; fs = []
        for r in R:
            c, u, v = r[:3], r[3:6], r[6:]
            for i in range(n):
                a = tau * (i + .5) / n; ca, sa = cos(a), sin(a)
                k = (abs(ca) ** p + abs(sa) ** p) ** (-1 / p)
                j = 1 + s.rng.uniform(-jitter, jitter) if jitter else 1
                vs.append(c + (u * ca + v * sa) * k * j)
        m = len(R)
        for j in range(m - 1):
            for i in range(n):
                fs.append([j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i])
        for end, on in ((0, caps[0]), (m - 1, caps[1])):
            if on:
                vs.append(R[end][:3]); q = len(vs) - 1
                fs += [[end * n + i, end * n + (i + 1) % n, q] for i in range(n)]
        s.add(part, pal, vs, fs)
    # rings stacked upwards: (y, half width x, half depth z, centre z=0, centre x=0)
    def stack(s, part, pal, rows, **k):
        s.loft(part, pal, [(V(r[4] if len(r) > 4 else 0, r[0], r[3] if len(r) > 3 else 0), V(r[1], 0, 0), V(0, 0, r[2])) for r in rows], **k)
    # limb along a path: (point, width, depth); width is measured sideways (x)
    def limb(s, part, pal, pts, side=V(1, 0, 0), **k):
        P = [np.asarray(p[0], float) for p in pts]; rings = []
        for i, p in enumerate(pts):
            d = unit(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)])
            u = unit(side - d * side.dot(d)); w = np.cross(d, u)
            rings.append((P[i], u * p[1], w * (p[2] if len(p) > 2 else p[1])))
        s.loft(part, pal, rings, **k)
    def tube(s, part, pal, pts, r, n=8, n1=3, sub=2, closed=False):
        pts = [np.asarray(p, float) for p in pts]
        if closed: pts = pts + [pts[0]]
        side = V(1, 0, 0) if abs(unit(pts[1] - pts[0])[0]) < .8 else V(0, 1, 0)
        s.limb(part, pal, [(p, r, r) for p in pts], side=side, n=n, n1=n1, sub=sub, caps=(0, 0) if closed else (1, 1))
    def ball(s, part, pal, c, r, n=10, n1=5, p=2.0):
        r = (r, r, r) if np.isscalar(r) else r; m = s.seg(7, 4)
        rows = []
        for i in range(m):
            a = -pi / 2 + pi * (i + .15) / (m - .7)
            rows.append((c[1] + r[1] * sin(a), r[0] * cos(a), r[2] * cos(a), c[2], c[0]))
        s.stack(part, pal, rows, n=n, n1=n1, sub=1, p=p)
    def box(s, part, pal, c, h, b=.01, rot=None, taper=1.0):
        c = np.asarray(c, float); vs = []; fs = []
        def loop(y, ix, k):
            hx, hz = (h[0] - ix) * k, (h[2] - ix) * k
            if s.lod: return [V(-hx, y, -hz), V(hx, y, -hz), V(hx, y, hz), V(-hx, y, hz)]
            return [V(-hx + b, y, -hz), V(hx - b, y, -hz), V(hx, y, -hz + b), V(hx, y, hz - b), V(hx - b, y, hz), V(-hx + b, y, hz), V(-hx, y, hz - b), V(-hx, y, -hz + b)]
        L = [loop(-h[1], 0, 1), loop(h[1], 0, taper)] if s.lod else [loop(-h[1], b, 1), loop(-h[1] + b, 0, 1), loop(h[1] - b, 0, taper), loop(h[1], b, taper)]
        n = len(L[0])
        for l in L: vs += l
        for j in range(len(L) - 1):
            fs += [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for i in range(n)]
        fs += [list(range(n)), list(range(len(vs) - n, len(vs)))]
        if rot is not None: vs = [rot @ v for v in vs]
        s.add(part, pal, [v + c for v in vs], fs)
    # a curved sheet with thickness, from a grid of points
    def sheet(s, part, pal, G, th=.012):
        G = np.array(G, float); a, b = G.shape[:2]
        if s.lod and b > 4: G = G[:, sorted({0, b - 1, *range(0, b, 3)})]; b = G.shape[1]
        if s.lod and a > 4: G = G[sorted({0, a - 1, *range(0, a, 3)})]; a = G.shape[0]
        N = np.zeros_like(G)
        for i in range(a):
            for j in range(b):
                d1 = G[min(i + 1, a - 1), j] - G[max(i - 1, 0), j]; d2 = G[i, min(j + 1, b - 1)] - G[i, max(j - 1, 0)]
                N[i, j] = unit(np.cross(d1, d2))
        vs = list((G + N * th / 2).reshape(-1, 3)) + list((G - N * th / 2).reshape(-1, 3)); q = a * b; fs = []
        for i in range(a - 1):
            for j in range(b - 1):
                k = i * b + j; fs += [[k, k + 1, k + b + 1, k + b], [q + k, q + k + b, q + k + b + 1, q + k + 1]]
        for i in range(a - 1):
            for j in (0, b - 1): k = i * b + j; fs.append([k, k + b, q + k + b, q + k])
        for j in range(b - 1):
            for i in (0, a - 1): k = i * b + j; fs.append([k, k + 1, q + k + 1, q + k])
        s.add(part, pal, vs, fs)

def rotx(a): c, s = cos(a), sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def rotz(a): c, s = cos(a), sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def roty(a): c, s = cos(a), sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])

class Surface:
    """Lets belts, buttons and braid follow the curve of a body. angle 0 = front (-Z), + = wearer's right."""
    def __init__(s, rows, p=2.3): s.r = catmull([[*r[:3], r[3] if len(r) > 3 else 0] for r in rows], 6); s.p = p
    def at(s, y, ang, out=0.0):
        r = [np.interp(y, s.r[:, 0], s.r[:, k]) for k in (1, 2, 3)]
        a = math.radians(ang); sx, cz = sin(a), -cos(a)
        k = (abs(sx) ** s.p + abs(cz) ** s.p) ** (-1 / s.p)
        return V(r[0] * sx * k + sx * out, y, r[2] + r[1] * cz * k + cz * out)
    def band(s, path, w, out=.008, steps=14):
        """strap: path = [(y, angle), ...], w = width"""
        P = catmull(path, max(1, steps // max(1, len(path) - 1)))
        C = [s.at(y, a, out) for y, a in P]; G = []
        for i, c in enumerate(C):
            d = unit(C[min(i + 1, len(C) - 1)] - C[max(i - 1, 0)])
            n = unit(s.at(P[i][0], P[i][1], out + .05) - c); t = np.cross(d, n)
            G.append([c - t * w / 2, c + t * w / 2])
        return G
    def patch(s, y0, y1, a0, a1, out, ny=5, na=7, bow=None):
        return [[s.at(y0 + (y1 - y0) * i / (ny - 1), (a0 + (a1 - a0) * j / (na - 1)) * (bow(i / (ny - 1)) if bow else 1), out) for j in range(na)] for i in range(ny)]
