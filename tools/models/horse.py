from kit import *
import people as P
BODY = [(-.88, 1.20, .07, .11), (-.80, 1.19, .155, .215), (-.64, 1.20, .205, .285), (-.40, 1.19, .245, .315), (-.05, 1.175, .27, .32), (.30, 1.20, .268, .305), (.56, 1.255, .268, .285), (.78, 1.285, .245, .262), (.93, 1.265, .185, .21), (1.02, 1.235, .08, .10)]
def around(z, a, out=0.0):
    """point on the barrel: a = 0 is the spine, 90 the right flank"""
    r = np.array(BODY); y, w, h = [np.interp(z, r[:, 0], r[:, k]) for k in (1, 2, 3)]
    a = math.radians(a); return V((w + out) * sin(a), y + (h + out) * cos(a), z)
def ring(m, part, pal, c, u, v, r, n=12): m.tube(part, pal, [c + u * cos(a) + v * sin(a) for a in np.linspace(0, tau, n, endpoint=False)], r, n=5, sub=1, closed=True)

def horse(m, rank="line"):
    m.loft(20, HORSE, [(V(0, y, z), V(w, 0, 0), V(0, h, 0)) for z, y, w, h in BODY], n=22, n1=8, sub=3, p=2.05)
    for x in (-1, 1): m.ball(20, HORSE, (x * .085, 1.15, -.68), (.105, .19, .175), n=14)
    m.limb(20, HORSE, [((0, 1.40, -.40), .07, .07), ((0, 1.47, -.20), .075, .06), ((0, 1.46, .05), .07, .06)], n=10, sub=2)
    # neck and head
    neck = [((0, 1.20, -.52), .150, .260), ((0, 1.36, -.64), .135, .250), ((0, 1.55, -.785), .105, .200), ((0, 1.74, -.905), .083, .158), ((0, 1.91, -1.005), .070, .125), ((0, 2.02, -1.055), .062, .095)]
    m.limb(25, HORSE, neck, n=16, n1=7, sub=3)
    hd = [((0, 2.075, -1.02), .052, .060), ((0, 2.045, -1.085), .080, .110), ((0, 1.975, -1.165), .089, .138), ((0, 1.895, -1.245), .078, .118), ((0, 1.80, -1.325), .059, .083), ((0, 1.72, -1.395), .055, .068), ((0, 1.665, -1.445), .058, .066), ((0, 1.635, -1.475), .040, .042)]
    m.limb(25, HORSE, hd, n=16, n1=7, sub=3, p=2.3)
    for x in (-1, 1):
        m.limb(25, HORSE, [((x * .045, 2.09, -1.045), .026, .020), ((x * .056, 2.155, -1.055), .028, .016), ((x * .058, 2.21, -1.072), .016, .010), ((x * .054, 2.245, -1.085), .003, .003)], n=8, n1=4, sub=2)
        m.ball(25, HORSE, (x * .062, 1.945, -1.13), (.034, .060, .060), n=10)
        if m.lod == 0:
            m.ball(25, BLACK, (x * .084, 2.005, -1.155), (.010, .019, .021), n=10)
            m.limb(25, HORSE, [((x * .076, 2.030, -1.135), .008, .008), ((x * .088, 2.030, -1.155), .010, .009), ((x * .083, 2.015, -1.185), .006, .006)], side=V(0, 1, 0), n=6)
            m.ball(25, BLACK, (x * .046, 1.675, -1.462), (.010, .016, .014), n=8)
    # mane and forelock
    top = [(1.42, -.42), (1.60, -.60), (1.80, -.76), (1.97, -.90), (2.09, -.99), (2.11, -1.05)]
    c = catmull([(0, y, z) for y, z in top], 4); G = []
    for i, q in enumerate(c):
        l = .15 + .05 * sin(i * 2.7) + .02 * sin(i * 5.1); G.append([q + V(-.012, .012, 0), q + V(.045, .005, -.01), q + V(.105 - .02 * i / len(c), -l * .6, -.005), q + V(.112 - .02 * i / len(c), -l * 1.35, .02)])
    m.sheet(25, HAIR, G, .022)
    m.limb(25, HAIR, [((0, 2.12, -1.03), .03, .025), ((0, 2.09, -1.13), .03, .018), ((.004, 2.02, -1.21), .018, .012), ((.006, 1.97, -1.25), .004, .004)], n=7, n1=4)
    # legs: upper part hangs from the shoulder/hip, lower part from knee/hock
    for sx, fu, fl, bu, bl_ in ((-1, 21, 28, 23, 30), (1, 22, 29, 24, 31)):
        x = sx * .15
        m.limb(fu, HORSE, [((x * .82, 1.30, -.56), .075, .16), ((x * .92, 1.12, -.58), .092, .155), ((x, .94, -.585), .080, .108), ((x, .78, -.588), .060, .078), ((x, .65, -.592), .049, .057), ((x, .59, -.597), .054, .062), ((x, .53, -.594), .044, .050)], n=12, n1=5, sub=2)
        m.limb(fl, HORSE, [((x, .58, -.596), .050, .058), ((x, .50, -.590), .038, .045), ((x, .34, -.588), .031, .038), ((x, .21, -.590), .036, .046), ((x, .15, -.600), .038, .046), ((x, .085, -.628), .036, .042)], n=12, n1=5, sub=2)
        m.limb(fl, BOOT, [((x, .095, -.627), .044, .050), ((x, .05, -.640), .052, .062), ((x, 0, -.650), .058, .070)], n=12, n1=5, sub=1)
        m.limb(bu, HORSE, [((x * .75, 1.36, .70), .10, .19), ((x * .92, 1.18, .72), .120, .235), ((x, 1.00, .715), .108, .185), ((x, .84, .765), .076, .118), ((x, .72, .84), .054, .078), ((x, .62, .905), .047, .066), ((x, .55, .912), .040, .052)], n=12, n1=5, sub=2)
        m.limb(bl_, HORSE, [((x, .645, .925), .040, .052), ((x, .57, .912), .046, .062), ((x, .46, .900), .035, .044), ((x, .30, .880), .032, .040), ((x, .20, .866), .038, .048), ((x, .14, .846), .038, .046), ((x, .085, .820), .036, .042)], n=12, n1=5, sub=2)
        m.limb(bl_, BOOT, [((x, .095, .822), .044, .050), ((x, .05, .806), .052, .062), ((x, 0, .795), .057, .068)], n=12, n1=5, sub=1)
        if m.lod == 0 and rank != "hussar":   # white socks
            m.limb(fl, WHITE, [((x, .20, -.590), .039, .049), ((x, .15, -.600), .041, .049), ((x, .09, -.627), .039, .046)], n=12, sub=1, caps=(0, 0))
    m.limb(32, HAIR, [((0, 1.40, .96), .035, .035), ((0, 1.39, 1.06), .05, .045), ((0, 1.24, 1.15), .068, .058), ((0, .98, 1.19), .080, .066), ((0, .72, 1.19), .066, .05), ((.01, .52, 1.17), .012, .012)], n=10, n1=5, sub=3, jitter=.10)
    # bridle and reins
    def strap(i, k=1.06, w=.009):
        p, a, b = hd[i]; d = unit(V(*hd[i + 1][0]) - V(*hd[i - 1][0])); vv = np.cross(d, V(1, 0, 0)); ring(m, 25, LEATHER, V(*p), V(a * k, 0, 0), vv * b * k, w)
    if m.lod == 0:
        strap(5, 1.10); strap(1, 1.08); strap(2, 1.05)
        for x in (-1, 1):
            m.tube(25, LEATHER, [(x * .088, 2.03, -1.10), (x * .094, 1.93, -1.20), (x * .066, 1.80, -1.33), (x * .062, 1.715, -1.385)], .008, n=5)
            ring(m, 25, BRASS, V(x * .066, 1.695, -1.40), V(0, .02, 0), V(0, 0, .02), .005, 8)
    for x in (-1, 1): m.tube(25, LEATHER, [(x * .066, 1.69, -1.39), (x * .12, 1.60, -1.02), (x * .11, 1.64, -.62), (x * .03, 1.74, -.30)], .008, n=5, n1=3)

def tack(m, rank):
    # saddle cloth
    long = rank in ("hussar", "general")
    zs = np.linspace(-.24, .50, 9); G = []
    for z in zs:
        t = (z + .24) / .74; drop = 100 + (34 * max(0, (t - .45) / .55) ** 1.4 if long else 0)
        G.append([around(z + (.16 * abs(a) ** 3 * t if long else 0), a * drop, .020) for a in np.linspace(-1, 1, 19)])
    m.sheet(20, FACING if rank != "dragoon" else COAT, G, .014)
    if m.lod == 0:
        e = [G[i][0] for i in range(9)]; f = [G[i][-1] for i in range(9)]
        for q in ([*f], [*e], G[-1], G[0]):
            m.tube(20, LACE, [p * V(1.012, 1, 1) for p in q], .016, n=6, sub=1)
    # saddle, rolled cloak, holsters, girth, breast strap
    m.loft(20, LEATHER, [(V(0, 1.515, -.20), V(.10, 0, 0), V(0, .075, 0)), (V(0, 1.505, -.10), V(.17, 0, 0), V(0, .050, 0)), (V(0, 1.495, .06), V(.19, 0, 0), V(0, .045, 0)), (V(0, 1.525, .20), V(.17, 0, 0), V(0, .055, 0)), (V(0, 1.575, .27), V(.10, 0, 0), V(0, .05, 0))], n=14, n1=6, sub=3)
    m.tube(20, CANVAS if rank != "general" else FACING, [(-.27, 1.50, .40), (-.12, 1.585, .39), (.12, 1.585, .39), (.27, 1.50, .40)], .066, n=12, n1=5)
    for x in (-1, 1):
        m.limb(20, LEATHER, [((x * .17, 1.56, -.26), .055, .050), ((x * .245, 1.40, -.33), .048, .045), ((x * .285, 1.24, -.37), .036, .034)], n=10, n1=5)
        m.tube(20, LEATHER, [around(-.80, x * 95, .01), around(-.62, x * 88, .01), around(-.40, x * 70, .015), around(-.2, x * 45, .02)], .013, n=6, n1=3)
        m.sheet(26, LEATHER, [[V(x * .315, y, z), V(x * .320, y, z + .03)] for y, z in ((1.42, -.05), (1.15, -.09), (.92, -.12))], .008)
        ring(m, 26, STEEL, V(x * .365, .875, -.115), V(.075, 0, 0), V(0, .075, 0), .010, 10)
        m.box(26, STEEL, (x * .365, .815, -.115), (.055, .008, .050), .004)
    if m.lod == 0: m.tube(20, LEATHER, [around(-.30, a, .012) for a in range(95, 266, 17)], .018, n=6)

def rider(m, kind, nat, spec=None):
    lift = V(0, .66, .05); m.xf = lambda p: p + lift
    braid = kind == "hussar" and (spec is None or spec["cut"] != "lapel")   # Bavaria's light horse had no hussar dress
    P.coat(m, nat, "hussar" if braid or kind == "aide" else "light", 26, cut=spec and spec["cut"], lapel=spec and spec["lapel"])
    P.head(m, 26, moustache=kind != "general")
    if spec: import nations; nations.hat(m, spec, 26)
    if kind == "hussar" and not braid: P.crossbelts(m, one=1, part=26)
    elif kind == "hussar":
        if not spec: P.shako(m, nat, 26, plume=2) if nat == 0 else busby(m)
        for k in range(m.seg(11, 0)):
            y = 1.04 + k * .037; w = 24 + 2.2 * k
            m.tube(26, LACE, [P.S.at(y, a, .007) for a in (-w, -w / 2, 0, w / 2, w)], .0065, n=5)
            for a in (-w, 0, w): m.ball(26, BRASS, P.S.at(y, a, .010), .009, n=8)
        if m.lod: m.sheet(26, LACE, P.S.patch(1.05, 1.40, -30, 30, .004, 3, 4), .005)
        # pelisse slung from the left shoulder
        G = [[V(-.20 - .10 * sin(u * pi) - .03 * t, 1.47 - .52 * t - .03 * sin(u * 5), -.13 + .33 * u + .05 * t) for u in np.linspace(0, 1, 9)] for t in np.linspace(0, 1, 8)]
        m.sheet(26, FACING if nat == 0 else COAT, G, .022)
        if m.lod == 0:
            for q in (G[0], G[-1], [g[0] for g in G], [g[-1] for g in G]): m.tube(26, HAIR, q, .021, n=7, sub=2)
            for r in range(1, 7): m.tube(26, LACE, [G[r][0] * V(1.05, 1, 1), G[r][3] * V(1.05, 1, 1)], .006, n=5, sub=1)
        P.sash(m, PLUME, 26)
    elif kind == "dragoon":
        if not spec: P.helmet(m, 26)
        P.crossbelts(m, one=1, part=26)
    elif kind == "aide":
        if not spec: busby(m) if nat == 0 else P.shako(m, 1, 26, plume=2)
        for k in range(m.seg(9, 0)): m.tube(26, LACE, [P.S.at(1.05 + k * .045, a, .007) for a in (-30, -15, 0, 15, 30)], .0065, n=5)
        P.crossbelts(m, one=1, part=26, col=LACE)
    else:
        P.bicorne(m, 26, gold=1, along=0 if nat == 0 else 1, plume=1) if not spec else None; P.sash(m, LACE, 26)
        m.sheet(26, PLUME, P.S.band([(1.462, 118), (1.45, 62), (1.36, 34), (1.22, 4), (1.08, -34), (.99, -72)], .075, .016, 30), .008)
        if m.lod == 0:
            for x, y in ((-24, 1.30), (-34, 1.27)):
                c = P.S.at(y, x, .018)
                for a in range(5): m.limb(26, BRASS, [(c, .010, .006), (c + rotz(a * tau / 5) @ V(0, .032, 0), .003, .003)], n=5, sub=1)
                m.ball(26, WHITE, c, .012, n=8)
    # right arm (moves) and left arm (fixed, holding the reins)
    ep = {"general": 2, "dragoon": 1, "aide": 2}.get(kind, 0)
    P.arm(m, 27, 33, .215, epaul=ep, strap=LACE, glove=WHITE if kind != "hussar" else SKIN, body=26)
    m2 = Model(m.lod); P.arm(m2, 5, 9, -.215, epaul=ep, strap=LACE, glove=WHITE if kind != "hussar" else SKIN, body=26)
    import pose
    L1, L2, Le = pose.ik(V(-.215, 1.40, 0), V(-.05, 1.10, -.36), V(-.6, -1, .4))
    own = {}
    for f, p in zip(m2.f, m2.part):
        for i in f: own[i] = p
    vs = []
    for i, v in enumerate(m2.v):
        if own[i] == 5: v = L1 @ (v - V(-.215, 1.40, 0)) + V(-.215, 1.40, 0)
        elif own[i] == 9: v = L2 @ (v - V(-.215, 1.12, 0)) + Le
        vs.append(v)
    o = len(m.v); m.v += [m.xf(v) for v in vs]; m.f += [[o + i for i in f] for f in m2.f]; m.pal += m2.pal; m.part += [26] * len(m2.f); m.comp += [c + m.nc for c in m2.comp]; m.nc += m2.nc
    m.xf = None
    # legs astride, boots
    for x in (-1, 1):
        m.limb(26, LEGS, [((x * .06, 1.63, .06), .105, .105), ((x * .14, 1.57, -.04), .102, .108), ((x * .235, 1.485, -.17), .086, .090), ((x * .305, 1.395, -.285), .066, .068), ((x * .32, 1.34, -.30), .058, .062)], n=12, n1=6, sub=2)
        m.limb(26, BOOT if kind != "aide" else LEGS, [((x * .315, 1.415, -.315), .068, .070), ((x * .325, 1.33, -.295), .062, .068), ((x * .345, 1.17, -.215), .058, .066), ((x * .360, 1.00, -.120), .043, .050), ((x * .365, .90, -.070), .042, .052)], n=12, n1=6, sub=2)
        m.limb(26, BOOT, [((x * .362, .865, -.010), .032, .034), ((x * .365, .875, -.05), .044, .048), ((x * .372, .855, -.14), .044, .034), ((x * .378, .850, -.215), .030, .020), ((x * .380, .848, -.235), .012, .010)], n=10, n1=5, sub=2)
        if m.lod == 0: m.limb(26, BRASS, [((x * .365, .90, .0), .006, .006), ((x * .365, .90, .06), .005, .005)], n=5, sub=1)
    # scabbard on the left
    m.limb(26, STEEL if kind != "dragoon" else LEATHER, [((-.20, 1.62, .08), .014, .020), ((-.31, 1.38, .17), .014, .020), ((-.36, 1.12, .30), .013, .018), ((-.37, .88, .46), .008, .012)], n=8, n1=4, sub=2)
    if kind == "hussar":
        m.box(26, FACING, (-.39, 1.02, .12), (.012, .11, .085), .006, rotx(.15), .8); m.box(26, LACE, (-.402, 1.02, .12), (.004, .055, .045), .003, rotx(.15))
    if kind == "dragoon":
        mk = Model(m.lod); P.musket(mk, 26); R = rotz(.30) @ rotx(.10)
        o = len(m.v); m.v += [R @ (v * .72) + V(.12, 1.52, .23) for v in mk.v]; m.f += [[o + i for i in f] for f in mk.f]; m.pal += mk.pal; m.part += [26] * len(mk.f); m.comp += [c + m.nc for c in mk.comp]; m.nc += mk.nc
    P.sabre(m, 34, straight=kind == "dragoon")

def busby(m, part=26):
    m.stack(part, HAIR, [(1.672, .090, .110), (1.74, .100, .118), (1.84, .104, .120), (1.90, .100, .116), (1.915, .07, .085)], n=20, n1=8, sub=3, jitter=.045)
    m.limb(part, FACING, [((.05, 1.905, 0), .06, .05), ((.10, 1.90, .02), .05, .035), ((.125, 1.82, .03), .042, .02), ((.128, 1.74, .035), .01, .01)], n=8, n1=4)
    m.stack(part, PLUME, [(1.89, .009, .009, -.10), (1.96, .022, .022, -.10), (2.06, .026, .026, -.092), (2.13, .006, .006, -.08)], n=9, n1=4, sub=2, jitter=.09)

def mounted(kind, nat, lod):
    m = Model(lod); horse(m, kind); tack(m, kind); rider(m, kind, nat); return m
def pose_mounted(m, state="idle", ph=0.0, amp=0.0, gallop=0):
    """state idle/charge/melee; ph = stride phase, amp = stride size"""
    import pose
    if state == "charge": t, a = V(.24, 2.16, -.50), -1.25
    elif state == "melee": t, a = V(.34, 2.36, -.28), -.35
    else: t, a = V(.30, 1.80, -.27), .30
    sh = V(.215, 2.06, .05); R1, R2, Re = pose.ik(sh, t, V(.4, -1, .5)); A = rotx(a); own = {}
    for f, p in zip(m.f, m.part):
        for i in f: own[i] = p
    offs = {21: 0, 22: .7, 23: 3.3, 24: 2.6} if gallop else {21: 0, 22: 3.14, 23: 3.14, 24: 0}
    out = []
    for i, v in enumerate(m.v):
        p = own.get(i, 20)
        if p == 27: v = R1 @ (v - sh) + sh
        elif p == 33: v = R2 @ (v - sh - V(0, -.28, 0)) + Re
        elif p == 34: v = A @ v + t
        elif 21 <= p <= 24 or 28 <= p <= 31:
            u = p if p < 25 else p - 7; s = sin(ph + offs[u]) * amp; c = cos(ph + offs[u]) * amp
            if p > 25:
                k = V(*PARTS[p][1]); front = p < 30
                v = rotx((max(0, c) * 1.5) if front else (max(0, c) * .9 - .1 * amp)) @ (v - k) + k
            k = V(*PARTS[u][1]); v = rotx(s) @ (v - k) + k
        elif p == 32: k = V(0, 1.38, .95); v = rotx(-amp * .9) @ (v - k) + k
        out.append(v)
    return out
