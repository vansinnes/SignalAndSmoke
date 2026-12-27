from kit import *
import people as P
def cannon(lod):
    m = Model(lod)
    # barrel: turned on a lathe, muzzle toward -Z
    prof = [(.80, .0), (.80, .028), (.775, .040), (.75, .030), (.725, .030), (.71, .060), (.695, .135), (.66, .150), (.62, .150), (.60, .138), (.30, .128), (.28, .137), (.25, .137), (.23, .124), (-.10, .114), (-.13, .124), (-.16, .124), (-.18, .108), (-.78, .088), (-.82, .096), (-.86, .092), (-.92, .118), (-.965, .120), (-.985, .105), (-.985, .060), (-.90, .058)]
    if lod: prof = [prof[i] for i in (0, 2, 5, 7, 9, 13, 18, 21, 22, 24)]
    el = rotx(.035); c = V(0, 1.05, 0)
    m.loft(0, BRASS, [(c + el @ V(0, 0, z), V(max(r, .001), 0, 0), el @ V(0, max(r, .001), 0)) for z, r in prof], n=24, n1=9, sub=1)
    m.ball(0, BLACK, c + el @ V(0, 0, -.972), (.058, .058, .012), n=14)
    m.tube(0, BRASS, [(-.245, 1.045, -.02), (.245, 1.045, -.02)], .045, n=12, n1=6, sub=1)
    if lod == 0:
        for x in (-1, 1):
            m.tube(0, BRASS, [c + el @ V(x * .045, .115, -.16), c + el @ V(x * .062, .175, -.12), c + el @ V(x * .062, .175, .0), c + el @ V(x * .045, .115, .05)], .013, n=6)
        m.ball(0, BLACK, c + el @ V(0, .149, .63), (.010, .006, .010), n=6)
    # cheeks and trail
    for x in (-1, 1):
        s = [(-.42, .74, .10), (-.30, .90, .20), (-.02, .93, .235), (.30, .84, .20), (.75, .66, .145), (1.35, .39, .105), (1.95, .125, .080), (2.12, .085, .055)]
        m.loft(0, WOOD, [(V(x * (.215 - .035 * max(0, z) / 2), y, z), V(.042, 0, 0), V(0, h, h * .30)) for z, y, h in s], n=12, n1=4, sub=3, p=6)
        if lod == 0:
            m.box(0, STEEL, (x * .262, 1.03, -.02), (.012, .050, .085), .008)
            for z, y in ((-.28, .86), (.12, .90), (.55, .74), (1.1, .50), (1.7, .235)): m.ball(0, STEEL, (x * (.262 - .035 * max(0, z) / 2), y, z), (.012, .022, .022), n=8)
            m.sheet(0, STEEL, [[V(x * .218 + dx, y + .012, z) for dx in (-.045, .045)] for z, y in ((-.44, .82), (-.33, 1.085), (-.12, 1.13))], .012)
    for z, y, h in ((.42, .80, .10), (1.15, .47, .07), (2.0, .11, .055)): m.box(0, WOOD, (0, y, z), (.18, h, .055), .008)
    m.tube(0, STEEL, [(0, .72, .50), (0, .98, .52)], .022, n=8, n1=4, sub=1)
    if lod == 0:
        for a in range(4): m.tube(0, STEEL, [(0, .80, .505), V(0, .80, .505) + V(cos(a * pi / 2), 0, sin(a * pi / 2)) * .09], .009, n=6, sub=1)
        m.tube(0, WOOD, [(.0, .20, 1.98), (.12, .34, 2.35), (.17, .40, 2.52)], .022, n=8)
        m.tube(0, STEEL, [(0, .02, 2.16), (.05, -.0, 2.22), (0, .02, 2.28), (-.05, .04, 2.22)], .016, n=6, closed=True)
        # water bucket under the axle
        m.stack(0, WOOD, [(.27, .085, .085, -.30, .0), (.46, .105, .105, -.30, .0)], n=14, sub=1); m.stack(0, STEEL, [(.40, .107, .107, -.30), (.43, .110, .110, -.30)], n=14, sub=1)
        m.tube(0, STEEL, [(-.1, .45, -.30), (-.06, .62, -.28), (0, .66, -.24), (.06, .62, -.28), (.1, .45, -.30)], .008, n=5)
    m.box(0, WOOD, (0, .72, 0), (.62, .062, .068), .012)
    m.tube(0, STEEL, [(-.86, .72, 0), (.86, .72, 0)], .030, n=10, n1=4, sub=1)
    for x in (-1, 1):
        X = x * .74; n = m.seg(28, 12); vs, fs, vt, ft = [], [], [], []
        def ringwheel(r0, r1, w, pal):
            v = []; f = []
            for i in range(n):
                a = tau * i / n
                for r, d in ((r0, -w), (r1, -w), (r1, w), (r0, w)): v.append(V(X + d, .72 + r * sin(a), r * cos(a)))
            for i in range(n):
                j = (i + 1) % n
                for k in range(4): f.append([i * 4 + k, i * 4 + (k + 1) % 4, j * 4 + (k + 1) % 4, j * 4 + k])
            m.add(0, pal, v, f)
        ringwheel(.600, .690, .036, WOOD); ringwheel(.690, .718, .040, STEEL)
        m.tube(0, WOOD, [(X - .16, .72, 0), (X - .10, .72, 0), (X, .72, 0), (X + .10, .72, 0), (X + .16, .72, 0)], .075, n=14, n1=6, sub=1)
        if lod == 0:
            for d in (-.15, -.06, .06, .15): m.tube(0, STEEL, [(X + d - .012, .72, 0), (X + d + .012, .72, 0)], .084, n=14, sub=1)
        for i in range(m.seg(12, 6)):
            a = tau * (i + .5) / m.seg(12, 6); d = V(0, sin(a), cos(a))
            m.limb(0, WOOD, [(V(X, .72, 0) + d * .06, .026, .030), (V(X, .72, 0) + d * .35, .019, .024), (V(X, .72, 0) + d * .615, .024, .026)], n=8, n1=4, sub=1)
    return m
def ball_pile(lod):
    m = Model(lod); r = .062
    for lay, k in ((0, 4), (1, 3), (2, 2), (3, 1)):
        for i in range(k):
            for j in range(k): m.ball(0, BLACK, ((i - (k - 1) / 2) * r * 2, r + lay * r * 1.42, (j - (k - 1) / 2) * r * 2), r, n=12, n1=6)
    return m
def cannonball(lod):
    m = Model(lod); m.ball(0, BLACK, (0, 0, 0), .16, n=14); return m
def tower(lod):
    m = Model(lod); H = 3.0
    for x in (-1, 1):
        for z in (-1, 1): m.limb(0, WOOD, [((x * 1.45, -.4, z * 1.45), .085, .085), ((x * 1.08, H - .05, z * 1.08), .070, .070), ((x * 1.0, H + 1.0, z * 1.0), .055, .055)], n=8, n1=4, sub=1, p=5)
    f = lambda y: 1.45 - .37 * (y + .4) / 3.35
    for s in (-1, 1):
        for a, b in ((-1, 1), (1, -1)):
            for y0, y1 in ((.25, 1.55), (1.6, 2.75)):
                m.limb(0, WOOD, [((a * f(y0), y0, s * f(y0)), .035, .055), ((b * f(y1), y1, s * f(y1)), .035, .055)], side=V(0, 0, 1), n=8, n1=4, sub=1, p=5)
                m.limb(0, WOOD, [((s * f(y0), y0, a * f(y0)), .035, .055), ((s * f(y1), y1, b * f(y1)), .035, .055)], n=8, n1=4, sub=1, p=5)
        m.box(0, WOOD, (0, H - .14, s * 1.08), (1.30, .075, .055), .012); m.box(0, WOOD, (0, H + .95, s * 1.0), (1.12, .035, .045), .01); m.box(0, WOOD, (0, H + .50, s * 1.0), (1.05, .025, .030), .008)
        if s > 0:   # back is left open for the ladder on one half
            m.box(0, WOOD, (s * 1.0, H + .95, 0), (.045, .035, 1.12), .01); m.box(0, WOOD, (s * 1.0, H + .50, 0), (.030, .025, 1.05), .008)
        else: m.box(0, WOOD, (s * 1.0, H + .95, -.45), (.045, .035, .62), .01)
    for i in range(m.seg(12, 5)):
        k = m.seg(12, 5); w = 2.70 / k
        m.box(0, WOOD, (-1.35 + w * (i + .5), H - .03 + m.rng.uniform(-.006, .006), m.rng.uniform(-.03, .03)), (w * .47, .030, 1.35), .008)
    for z in (.20, .72): m.tube(0, WOOD, [(-2.05, -.1, z), (-1.08, H + .75, z)], .032, n=8, n1=4, sub=1)
    for i in range(9): y = .2 + i * .34; x = -2.05 + .97 * (y + .1) / 3.85; m.tube(0, WOOD, [(x, y, .18), (x, y, .74)], .022, n=6, n1=3, sub=1)
    # canvas skirt with the army's colours, a drum, a signal locker, and a telescope on a stand
    G = [[V(x, H - .10 - (.42 + .08 * abs(cos(x * 6.98))) * t, -1.40 - .02 * sin(x * 9) * t) for x in np.linspace(-1.30, 1.30, 28)] for t in (0, .5, 1)]
    m.sheet(0, FACING, G, .012); m.sheet(0, LACE, [[p + V(0, .0, -.012) for p in G[2]], [p + V(0, .05, -.012) for p in G[2]]], .010)
    m.box(0, COAT, (.72, H + .19, .85), (.34, .19, .20), .02); m.box(0, LACE, (.72, H + .39, .85), (.36, .025, .22), .01)
    if lod == 0:
        for k, c in ((-.18, PLUME), (-.06, WHITE), (.07, BRASS), (.19, COAT)): m.tube(0, c, [(.72 + k, H + .42, .80), (.72 + k * 1.3, H + 1.02, .95)], .035, n=8)
        for a in range(3): m.tube(0, WOOD, [(-.55, H + .95, -.72), (-.55 + .28 * cos(a * tau / 3), H, -.72 + .28 * sin(a * tau / 3))], .014, n=6, sub=1)
        m.tube(0, BRASS, [(-.55, H + .93, -.45), (-.55, H + 1.0, -.80)], .034, n=12, sub=1); m.tube(0, LEATHER, [(-.55, H + .985, -.72), (-.55, H + 1.03, -.98)], .044, n=12, sub=1)
    return m
def finial(lod, nat):
    m = Model(lod)
    m.stack(0, BRASS, [(-.02, .036, .036), (.03, .045, .045), (.05, .028, .028), (.09, .040, .040), (.12, .020, .020)], n=12, n1=6, sub=1)
    if nat == 0:   # a gilt bird with raised wings
        m.box(0, BRASS, (0, .14, 0), (.060, .022, .035), .006)
        m.limb(0, BRASS, [((0, .16, .06), .012, .02), ((0, .20, .02), .032, .036), ((0, .27, -.01), .034, .036), ((0, .33, -.02), .020, .022), ((0, .36, -.035), .020, .020), ((0, .355, -.075), .004, .006)], n=10, n1=5)
        for x in (-1, 1):
            m.sheet(0, BRASS, [[V(x * (.03 + .12 * u), .26 + .15 * u ** .7 - w * (.05 + .13 * (1 - u * .4)), .01 + .02 * u) for w in np.linspace(0, 1, 4)] for u in np.linspace(0, 1, 6)], .014)
    else:          # spearhead
        m.limb(0, BRASS, [((0, .12, 0), .012, .012), ((0, .19, 0), .046, .012), ((0, .27, 0), .034, .010), ((0, .40, 0), .001, .001)], n=8, n1=4, sub=2, p=1.4)
    for x in (-1, 1):  # cords and tassels
        m.tube(0, LACE, [(0, .02, 0), (x * .045, -.06, -.03), (x * .055, -.24, -.045), (x * .050, -.40, -.050)], .009, n=6, n1=3)
        m.limb(0, LACE, [((x * .050, -.39, -.05), .012, .012), ((x * .050, -.42, -.05), .022, .022), ((x * .050, -.45, -.05), .017, .017), ((x * .050, -.56, -.05), .026, .026)], n=8, n1=4, sub=1)
    return m
def tree(kind, lod):
    m = Model(lod); r = m.rng; r.seed(11 + kind)
    H = (3.0, 2.2, 3.6)[kind]
    m.limb(0, WOOD, [((0, -.8, 0), .50, .50), ((0, .1, 0), .34, .34), ((.06, .9, .03), .25, .25), ((.02, H, 0), .19, .19), ((-.05, H + 2.0, .05), .09, .09)], n=10, n1=5, sub=2, jitter=.05)
    clumps = []
    if kind < 2:
        for i in range(5 if kind else 7):
            a = i * 2.4 + kind; d = r.uniform(1.2, 1.9); y = H + r.uniform(.3, 2.0)
            m.limb(0, WOOD, [((0, H - .5 + i * .12, 0), .10, .10), ((cos(a) * d * .5, H + (y - H) * .4, sin(a) * d * .5), .075, .075), ((cos(a) * d, y, sin(a) * d), .035, .035)], n=6, n1=3)
            clumps.append((V(cos(a) * d, y + .3, sin(a) * d), r.uniform(1.15, 1.6)))
        clumps += [(V(0, H + 2.5, 0), 1.7), (V(.3, H + 1.3, -.2), 1.8)]
    else:
        for i in range(7): clumps.append((V(r.uniform(-.2, .2), 1.6 + i * 1.05, r.uniform(-.2, .2)), 1.05 - abs(i - 2.2) * .13))
    for c, R in clumps:
        n = m.seg(9, 6); q = m.seg(6, 4); vs = []; fs = []
        for i in range(q + 1):
            t = -pi / 2 + pi * i / q
            for j in range(n):
                a = tau * (j + .5 * (i % 2)) / n; k = R * r.uniform(.78, 1.14)
                vs.append(c + V(cos(t) * cos(a) * k, sin(t) * k * (.72 if kind < 2 else 1.0), cos(t) * sin(a) * k))
        for i in range(q):
            for j in range(n): fs.append([i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j])
        m.add(0, COAT, vs, fs)
        if lod == 0:   # leaf sprays break up the outline
            for _ in range(150):
                d = unit(V(r.gauss(0, 1), r.gauss(0, 1) * .9 + .25, r.gauss(0, 1))); p = c + d * V(1, .72 if kind < 2 else 1, 1) * R * r.uniform(.86, 1.12)
                a = unit(V(r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))); b = unit(np.cross(a, d)); s = r.uniform(.10, .22)
                m.add(0, COAT, [p - a * s, p + b * s * .6, p + a * s, p - b * s * .6 + d * .05], [[0, 1, 2], [0, 2, 3]])
    return m
def flagcloth(w=1.5, h=1.1):
    G = [[V(w * u, h * v - .10 * u * u, .13 * u * sin(u * 6.2 + v * .8)) for v in np.linspace(0, 1, 6)] for u in np.linspace(0, 1, 28)]
    return G

# ---- farm country. Wood = weathered timber, Coat/Trousers = field stone, Canvas = straw, White = plaster, Facing = roof tiles
def fence(lod):
    """three metres of split rails, running along x"""
    m = Model(lod); r = m.rng; r.seed(21)
    m.limb(0, WOOD, [((-1.5, -.35, 0), .070, .060), ((-1.5, .6, .01), .066, .056), ((-1.49, 1.20, .01), .055, .048)], n=7, n1=4, sub=1, p=4, jitter=.10)
    m.limb(0, WOOD, [((0, -.35, .02), .050, .045), ((.01, .6, .03), .048, .043), ((0, 1.12, .02), .040, .036)], n=7, n1=4, sub=1, p=4, jitter=.12)
    for k, y in enumerate((.34, .70, 1.05)):
        a = [r.uniform(-.045, .045) for _ in range(4)]
        m.limb(0, WOOD, [((-1.62, y + a[0], -.06), .040, .050), ((-.5, y + a[1] * .6, -.055), .046, .060), ((.5, y + a[2] * .6, -.06), .044, .056), ((1.62, y + a[3], -.075), .036, .046)], side=V(0, 0, 1), n=7, n1=4, sub=1, p=3, jitter=.12)
    return m
def wall(lod):
    """three metres of dry stone wall, running along x"""
    m = Model(lod); r = m.rng; r.seed(22)
    m.box(0, COAT, (0, .36, 0), (1.5, .52, .17), .01)
    for row, (y, h, d) in enumerate(((.10, .20, .27), (.42, .15, .25), (.68, .13, .23), (.90, .10, .25))):
        x = -1.5
        while x < 1.46:
            w = min(r.uniform(.30, .58), 1.5 - x)
            if 1.5 - x - w < .12: w = 1.5 - x
            c = COAT if r.random() < .62 else LEGS
            m.box(0, c, (x + w / 2, y + r.uniform(-.015, .015), r.uniform(-.02, .02)), (w / 2 - .008, h - .012, d + r.uniform(-.03, .03)), .035, rot=rotz(r.uniform(-.04, .04)), taper=r.uniform(.90, .98))
            x += w
    return m
def haystack(lod):
    m = Model(lod); m.rng.seed(23)
    m.stack(0, CANVAS, [(-.2, 1.9, 1.9), (.5, 2.15, 2.15), (1.4, 2.05, 2.05), (2.3, 1.35, 1.35), (3.0, .45, .45), (3.25, .08, .08)], n=16, n1=8, sub=2, jitter=.05)
    m.tube(0, WOOD, [(0, 2.8, 0), (.03, 3.7, .02)], .05, n=6, sub=1)
    return m
def farmhouse(lod):
    m = Model(lod); W, D, H, R = 6.0, 3.3, 3.0, 3.1
    m.box(0, COAT, (0, -.1, 0), (W + .10, .55, D + .10), .03)
    m.box(0, WHITE, (0, 1.6, 0), (W, 1.45, D), .02)
    for s in (-1, 1):   # gables, then the two roof slopes
        m.add(0, WHITE, [V(s * W, H, -D), V(s * W, H, D), V(s * W, H + R - .1, 0), V(s * (W - .2), H, -D), V(s * (W - .2), H, D), V(s * (W - .2), H + R - .1, 0)], [[0, 1, 2], [3, 5, 4], [0, 3, 4, 1], [1, 4, 5, 2], [2, 5, 3, 0]])
        e = V(0, H - .32, s * (D + .42)); t = V(0, H + R, 0); up = unit(np.cross(V(1, 0, 0), t - e)) * .10
        if up[1] < 0: up = -up
        a, b = V(-W - .4, 0, 0), V(W + .4, 0, 0)
        m.add(0, FACING, [a + e, b + e, b + t, a + t, a + e + up, b + e + up, b + t + up, a + t + up], [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]])
        for x in (-4.4, -2.2, 2.2, 4.4):
            m.box(0, BLACK, (x, 1.85, s * (D + .005)), (.42, .55, .03), .005); m.box(0, WOOD, (x - .62, 1.85, s * (D + .03)), (.19, .58, .03), .005); m.box(0, WOOD, (x + .62, 1.85, s * (D + .03)), (.19, .58, .03), .005)
        m.box(0, WOOD, (0, 1.25, s * (D + .02)), (.55, 1.05, .05), .01)
    m.box(0, COAT, (3.6, H + R - .1, .0), (.45, 1.0, .40), .02)
    return m
