from kit import *

TORSO = [(.88, .152, .118), (.97, .146, .110), (1.08, .155, .116, -.004), (1.20, .176, .126, -.008), (1.31, .190, .126, -.004), (1.385, .186, .108, .004), (1.44, .140, .085, .008), (1.485, .078, .070, .006)]
S = Surface(TORSO)

def head(m, part=0, moustache=0, hair=1):
    m.stack(part, SKIN, [(1.46, .056, .058, .004), (1.52, .053, .056, .002), (1.56, .054, .058, 0)], n=12, sub=2, caps=(0, 0))
    m.stack(part, SKIN, [(1.518, .028, .034, -.040), (1.535, .046, .060, -.026), (1.565, .060, .078, -.016), (1.60, .068, .088, -.008), (1.645, .073, .093, -.002),
        (1.69, .074, .095, .002), (1.73, .064, .083, .004), (1.758, .036, .05, .005)], n=16, n1=7, sub=2, p=2.2)
    if m.lod == 0:
        m.limb(part, SKIN, [((0, 1.657, -.088), .009, .008), ((0, 1.635, -.101), .010, .012), ((0, 1.612, -.112), .015, .013), ((0, 1.603, -.097), .013, .008)], n=8, sub=2)
        for x in (-1, 1):
            m.ball(part, SKIN, (x * .075, 1.633, .008), (.011, .027, .017))
            m.ball(part, WHITE, (x * .029, 1.648, -.081), (.0125, .0075, .009), n=8)
            m.ball(part, BLACK, (x * .029, 1.648, -.0875), (.0055, .0058, .005), n=6)
            m.limb(part, HAIR, [((x * .014, 1.664, -.094), .004, .004), ((x * .03, 1.669, -.091), .005, .005), ((x * .047, 1.662, -.080), .003, .003)], side=V(0, 1, 0), n=6, sub=2)
            m.sheet(part, HAIR, [[V(x * (.0725 + .002), y, z) for z in (-.026, -.008, .01)] for y in (1.575, 1.61, 1.65, 1.69)], .009)
        m.limb(part, SKIN, [((-.022, 1.572, -.0905), .004, .004), ((0, 1.574, -.0965), .0055, .006), ((.022, 1.572, -.0905), .004, .004)], side=V(0, 1, 0), n=6, sub=2)
    if moustache:
        for x in (-1, 1):
            m.limb(part, HAIR, [((0, 1.592, -.098), .007, .008), ((x * .026, 1.587, -.094), .008, .008), ((x * .046, 1.580, -.078), .003, .003)], side=V(0, 1, 0), n=6, n1=3, sub=2)
    if hair:
        hs = Surface([(1.55, .066, .086, 0), (1.60, .071, .091, 0), (1.65, .076, .097, .002), (1.72, .074, .096, .004)])
        m.sheet(part, HAIR, hs.patch(1.555, 1.70, 95, 265, .003, 4, 9), .012)

def shako(m, nat, part=0, plume=1, h=0):
    if nat == 0:   # flared French shako
        rows = [(1.672, .087, .107), (1.70, .088, .108), (1.79, .097, .115), (1.875, .113, .127), (1.884, .113, .127)]
        top = 1.884; tr = (.113, .127)
    else:          # straight stovepipe with raised front
        rows = [(1.672, .087, .107), (1.72, .089, .108), (1.83, .087, .105), (1.90, .088, .106), (1.908, .086, .104)]
        top = 1.908; tr = (.088, .106)
    H = Surface(rows, 2.1)
    m.stack(part, BLACK, rows, n=18, n1=8, sub=2, p=2.1, caps=(1, 1))
    if m.lod == 0:
        for y, w, c in ((1.683, .022, LEATHER), (top - .012, .024, LACE if nat == 0 else LEATHER)):
            m.sheet(part, c, H.band([(y, a) for a in range(-180, 181, 30)], w, .003, 24), .006)
    vis = [[H.at(1.682, a, .0) + V(sin(math.radians(a)) * .035 * r, -.010 * r - .012 * r * r, -cos(math.radians(a)) * .052 * r) for a in range(-65, 66, 13)] for r in (0, .5, 1)]
    m.sheet(part, BLACK, vis, .006)
    # plate
    if nat == 0:
        m.sheet(part, BRASS, H.patch(1.735, 1.815, -25, 25, .006, 5, 5, lambda t: .35 + sin(t * pi) * .8), .006)
        if m.lod == 0:
            m.ball(part, BRASS, H.at(1.822, 0, .012), (.014, .018, .008))
            for sx in (-1, 1):
                m.sheet(part, LACE, H.band([(1.86, sx * 95), (1.80, sx * 60), (1.772, sx * 30), (1.765, 0)], .011, .010), .009)
                m.tube(part, LACE, [H.at(1.86, sx * 97, .008), H.at(1.80, sx * 100, .016), H.at(1.76, sx * 102, .018)], .007)
                m.ball(part, LACE, H.at(1.745, sx * 102, .018), (.012, .022, .012))
    else:
        m.sheet(part, BLACK, [[H.at(1.90 + (.032 * cos(math.radians(a) * 1.4) if t else 0), a, .004) for a in range(-60, 61, 12)] for t in (0, 1)], .010)
        m.sheet(part, BRASS, H.patch(1.745, 1.845, -24, 24, .006, 5, 5, lambda t: .75 + .3 * sin(t * pi)), .006)
        if m.lod == 0:
            m.ball(part, BRASS, H.at(1.80, 0, .012), (.016, .016, .006))
            m.tube(part, LACE, [H.at(1.875 - .055 * sin((a + 80) / 160 * pi), a, .008) for a in range(-80, 81, 16)], .006)
    if plume:
        z = -tr[1] * .96; y = top - .01
        m.ball(part, WHITE if nat == 0 else BLACK, (0, y - .012, z - .008), (.022, .022, .010), n=8, n1=4)
        if plume == 1: m.ball(part, PLUME, (0, y + .035, z + .004), (.024, .034, .024), n=10, n1=5)
        else: m.stack(part, PLUME, [(y, .010, .010, z), (y + .05, .022, .022, z), (y + .14, .028, .028, z + .004), (y + .20, .022, .022, z + .012), (y + .225, .006, .006, z + .018)], n=10, n1=4, sub=2, jitter=.09)

def bearskin(m, nat, part=0):
    m.stack(part, BLACK, [(1.665, .094, .112, 0), (1.71, .112, .130, 0), (1.80, .126, .142, .002), (1.90, .128, .140, .006), (1.97, .108, .118, .012), (2.01, .05, .055, .016)], n=24, n1=8, sub=4, jitter=.02)
    if m.lod == 0:   # fur
        F = Surface([(1.665, .094, .112), (1.71, .112, .130), (1.80, .126, .142, .002), (1.90, .128, .140, .006), (1.97, .108, .118, .012), (2.008, .055, .06, .016)])
        for _ in range(520):
            y = m.rng.uniform(1.69, 2.005); a = m.rng.uniform(-180, 180)
            if y < 1.82 and abs(a) < 30: continue
            b = F.at(y, a, -.004); t = F.at(y - .03, a + m.rng.uniform(-9, 9), .013); q = F.at(y, a + 6, -.004); r = F.at(y, a - 6, -.004)
            m.add(part, BLACK, [q, r, t, b + V(0, .012, 0)], [[0, 1, 2], [1, 3, 2], [3, 0, 2], [0, 3, 1]])
    H = Surface([(1.665, .094, .112), (1.71, .112, .130), (1.80, .126, .142), (1.90, .128, .140, .006), (1.97, .108, .118, .012)])
    m.sheet(part, BRASS, H.patch(1.70, 1.80, -27, 27, .012, 5, 5, lambda t: 1.05 - .55 * t), .008)
    if m.lod == 0:
        for sx in (-1, 1):
            m.tube(part, LACE, [H.at(1.93, sx * 80, .012), H.at(1.86, sx * 55, .014), H.at(1.83, sx * 28, .016), H.at(1.835, 0, .016)], .008)
        m.ball(part, LACE, H.at(1.74, 92, .018), (.014, .028, .014))
    x = -.128 if nat == 0 else .128
    m.stack(part, PLUME, [(1.80, .012, .012, -.02, x), (1.86, .024, .024, -.02, x * 1.04), (1.98, .030, .030, -.015, x * 1.05), (2.07, .024, .024, -.01, x), (2.10, .007, .007, -.01, x * .97)], n=10, n1=4, sub=2, jitter=.09)

def bicorne(m, part=0, gold=0, along=0, plume=0):
    rows = []
    for i in range(11):
        t = -1 + 2 * i / 10; b = max(0, 1 - t * t)
        c = V(.235 * t, 1.705 + .045 * b - .035 * abs(t) ** 2.5, .004); hy = .018 + .085 * b ** .75; hz = .014 + .108 * b ** .55
        if along: c = V(0, c[1], c[0] * 1.02)
        rows.append((c, V(0, hy, 0), V(hz, 0, 0) if along else V(0, 0, hz)))
    m.loft(part, BLACK, rows, n=14, n1=6, sub=1, p=1.55)
    if m.lod == 0:
        for sg in (-1, 1):
            pts = []
            for r in rows:
                pts.append(r[0] + r[1] * .97 + r[2] * .18 * sg)
            m.tube(part, LACE if gold else BLACK, pts, .008 if gold else .005, n=6)
    f = V(.106, 1.77, -.03) if along else V(.055, 1.775, -.080)
    m.ball(part, WHITE, f, (.012, .026, .026) if along else (.026, .026, .012), n=10, n1=5)
    m.ball(part, PLUME, f + (V(.004, 0, 0) if along else V(0, 0, -.005)), (.012, .016, .016) if along else (.016, .016, .012), n=8, n1=4)
    if plume:
        for k in range(7 if m.lod == 0 else 3):
            t = -.8 + 1.6 * k / (6 if m.lod == 0 else 2); b = (1 - t * t)
            c = V(.235 * t, 1.79 + .095 * b, .004)
            m.ball(part, WHITE, V(0, c[1], c[0]) if along else c, (.030, .024, .034), n=8, n1=4)

def forage(m, part=0):
    m.stack(part, COAT, [(1.678, .088, .108), (1.71, .090, .110), (1.735, .118, .134, .004), (1.752, .116, .132, .006), (1.765, .07, .08, .006)], n=16, n1=7, sub=2)
    if m.lod == 0:
        H = Surface([(1.678, .088, .108), (1.72, .092, .112)])
        m.sheet(part, FACING, H.band([(1.695, a) for a in range(-180, 181, 30)], .026, .003, 24), .006)
    vis = [[V(.09 * sin(math.radians(a)) * (1 + .3 * r), 1.683 - .02 * r, -.108 * cos(math.radians(a)) - .045 * r) for a in range(-60, 61, 15)] for r in (0, .5, 1)]
    m.sheet(part, BLACK, vis, .006)

def helmet(m, part=0):
    m.stack(part, BRASS, [(1.665, .084, .104), (1.70, .087, .107), (1.76, .083, .102), (1.81, .060, .078), (1.835, .025, .035)], n=18, n1=8, sub=2)
    H = Surface([(1.665, .084, .104), (1.70, .087, .107), (1.76, .083, .102)])
    m.sheet(part, BLACK, H.band([(1.695, a) for a in range(-180, 181, 30)], .035, .005, 24), .010)
    m.sheet(part, BRASS, [[H.at(1.68, a, 0) + V(sin(math.radians(a)) * .02 * r, -.012 * r, -cos(math.radians(a)) * .045 * r) for a in range(-60, 61, 15)] for r in (0, .5, 1)], .006)
    arc = [(-.125, 1.815), (-.112, 1.868), (-.06, 1.893), (0, 1.89), (.06, 1.868), (.10, 1.82)]
    m.limb(part, BRASS, [((0, y - .02, z), .014, .030) for z, y in arc], n=8, n1=4, sub=2, p=4)
    m.limb(part, HAIR, [((0, 1.87, -.10), .018, .02), ((0, 1.91, -.05), .022, .025), ((0, 1.905, .03), .024, .028), ((0, 1.85, .11), .028, .03), ((0, 1.74, .155), .034, .03), ((0, 1.60, .165), .038, .026), ((0, 1.46, .162), .034, .018), ((0, 1.38, .16), .01, .008)], n=10, n1=5, sub=3, jitter=.10)
    m.stack(part, PLUME, [(1.70, .008, .008, -.02, -.095), (1.78, .020, .020, -.02, -.10), (1.90, .025, .025, -.015, -.104), (1.97, .006, .006, -.01, -.10)], n=8, n1=4, sub=2, jitter=.08)
    if m.lod == 0:
        for sx in (-1, 1): m.tube(part, BRASS, [(sx * .082, 1.68, -.01), (sx * .078, 1.61, -.03), (sx * .055, 1.545, -.055), (0, 1.518, -.068)], .009, n=6)

def arm(m, pu, pf, x, y=1.40, z=0, strap=FACING, epaul=0, cuff=FACING, sleeve=COAT, body=0, glove=SKIN):
    """arm hanging straight down from (x,y,z)"""
    s = 1 if x > 0 else -1
    m.limb(pu, sleeve, [((x - s * .035, y + .035, z), .030, .045), ((x, y + .022, z), .052, .058), ((x + s * .010, y - .04, z), .058, .062), ((x + s * .008, y - .14, z), .050, .054), ((x, y - .24, z), .044, .047), ((x, y - .30, z), .040, .043)], n=12, n1=5, sub=2)
    m.limb(pf, sleeve, [((x, y - .255, z), .040, .043), ((x, y - .32, z), .043, .046), ((x, y - .42, z), .038, .040), ((x, y - .50, z), .034, .036)], n=12, n1=5, sub=2)
    m.limb(pf, cuff, [((x, y - .435, z), .044, .046), ((x, y - .515, z), .041, .043)], n=12, n1=5, sub=1)
    m.limb(pf, glove, [((x, y - .505, z), .024, .028), ((x, y - .545, z - .004), .026, .040), ((x, y - .585, z - .008), .025, .042), ((x, y - .625, z - .010), .019, .032)], n=10, n1=4, sub=2)
    if m.lod == 0:
        m.limb(pf, glove, [((x - s * .008, y - .53, z - .03), .011, .012), ((x - s * .014, y - .57, z - .052), .011, .012), ((x - s * .016, y - .60, z - .056), .008, .009)], n=6, sub=2)
        for k in range(3): m.ball(pf, BRASS, (x + s * .043, y - .45 - k * .024, z), .006, n=6)
    # on top of the shoulder
    if epaul:
        c = LACE if epaul == 2 else PLUME
        m.sheet(body, c, [[V(x - s * .10 + s * .125 * t, y + .070 - .030 * t * t, z + w) for w in (-.032, 0, .032)] for t in (0, .35, .7, 1)], .012)
        m.ball(body, c, (x + s * .022, y + .035, z), (.052, .018, .060), n=12, n1=6)
        n = m.seg(14, 0)
        for k in range(n):
            a = -pi / 2 + pi * k / (n - 1)
            q = V(x + s * (.022 + .050 * cos(a)), y + .030, z + .058 * sin(a))
            m.tube(body, c, [q, q + V(s * .008 * cos(a), -.045, .008 * sin(a))], .0065, n=5, sub=1)
    elif strap is not None:
        m.sheet(body, strap, [[V(x - s * .11 + s * .125 * t, y + .075 - .034 * t * t, z + w) for w in (-.024, .024)] for t in (0, .35, .7, 1)], .009)

def legs(m, trouser=LEGS, gaiter=BLACK, high=1, y0=0):
    for sx, pt, ps in ((-1, 1, 6), (1, 2, 7)):
        x = sx * .095
        m.limb(pt, trouser, [((x * .85, .965, .004), .080, .098), ((x, .90, .004), .085, .102), ((x, .80, 0), .079, .092), ((x, .66, -.004), .066, .074), ((x, .54, -.006), .057, .063), ((x, .47, -.004), .054, .060)], n=14, n1=6, sub=2)
        if high:
            m.limb(ps, gaiter, [((x, .515, -.006), .058, .064), ((x, .47, -.006), .057, .063), ((x, .38, .008), .057, .066), ((x, .24, .008), .046, .052), ((x, .12, .004), .040, .046), ((x, .07, -.004), .046, .062)], n=14, n1=6, sub=2)
        else:
            m.limb(ps, trouser, [((x, .515, -.006), .056, .062), ((x, .42, .002), .058, .066), ((x, .28, .006), .056, .062), ((x, .16, .004), .057, .064), ((x, .085, 0), .060, .072)], n=14, n1=6, sub=2)
        if m.lod == 0 and gaiter is not None and high:
            for k in range(7): m.ball(ps, BRASS if gaiter != WHITE else BLACK, (x + sx * .052 - sx * .0018 * k, .43 - k * .05, 0), .0055, n=6)
        # shoe
        m.limb(ps, BOOT, [((x, .036, .062), .030, .032), ((x, .046, .035), .040, .044), ((x, .048, -.03), .043, .046), ((x, .036, -.10), .046, .034), ((x, .028, -.155), .038, .026), ((x, .022, -.182), .018, .016)], n=12, n1=5, sub=2, p=2.5)

def coat(m, nat, kind="line", part=0, cut=None, lapel=None):
    cut = cut or ("lapel" if nat == 0 else "lace")
    m.stack(part, COAT, TORSO, n=22, n1=9, sub=3, p=2.3)
    m.stack(part, FACING, [(1.455, .072, .072, .006), (1.49, .066, .068, .004), (1.535, .064, .067, .000)], n=16, n1=7, sub=2, caps=(0, 1))
    if kind == "greatcoat":
        G = []
        for t in np.linspace(0, 1, 8):
            y = 1.0 - .60 * t; k = 1 + .42 * t
            G.append([V(sin(a) * (.150 * k + .012 * t * cos(a * 7)), y, -cos(a) * (.114 * k + .012 * t * cos(a * 7)) + .008 * t) for a in np.linspace(math.radians(8), math.radians(352), 33)])
        m.sheet(part, COAT, G, .012)
        for sx in (-1, 1):
            if m.lod == 0:
                for k in range(6): m.ball(part, BRASS, S.at(1.05 + k * .066, sx * 18, .006), .009, n=8)
        m.sheet(part, COAT, [[V(sin(a) * (.075 + .125 * t), 1.475 - .055 * t - .02 * t * t, -cos(a) * (.072 + .06 * t)) for a in np.linspace(-pi * .93, pi * .93, 25)] for t in (0, .5, 1)], .012)
    else:
        # tails with turnbacks
        for sx in (-1, 1):
            tail = []
            for t in np.linspace(0, 1, 7):
                y = .985 - .40 * t; w0 = .010; w1 = .135 - .055 * t
                tail.append([V(sx * (w0 + (w1 - w0) * u), y, .112 + .020 * t + .010 * sin(t * 3) - .040 * u * u) for u in (0, .33, .66, 1)])
            m.sheet(part, COAT, tail, .012)
            m.sheet(part, FACING, [[tail[i][0] + V(0, 0, .010), tail[i][0] * .6 + tail[i][2] * .4 + V(0, 0, .010) + V(sx * -.001, 0, 0)] if i > 0 else [tail[i][0] + V(0, 0, .010), tail[i][0] + V(sx * .004, 0, .010)] for i in range(7)], .007)
            m.sheet(part, COAT, S.patch(.885, .985, sx * 28, sx * 100, .006, 3, 6), .010)
        if cut == "lapel" and kind != "hussar":
            # white or coloured lapels meeting down the chest
            m.sheet(part, lapel if lapel is not None else (WHITE if kind == "line" else FACING), S.patch(1.065, 1.43, -1, 1, .006, 8, 9, lambda t: 20 + 26 * t ** 1.5), .008)
            if m.lod == 0:
                m.tube(part, FACING, [S.at(y, 0, .012) for y in np.linspace(1.065, 1.43, 6)], .004, n=5)
                for sx in (-1, 1):
                    for k in range(6): m.ball(part, BRASS, S.at(1.09 + k * .061, sx * (17 + 24 * (k / 5) ** 1.5), .013), .009, n=8)
        elif cut in ("double", "single") and kind != "hussar":
            # plain coat closed to the neck, one or two rows of buttons, piped down the edge
            if m.lod == 0:
                m.tube(part, FACING, [S.at(y, 3 if cut == "single" else 12, .006) for y in np.linspace(1.03, 1.43, 7)], .005, n=5)
                for sx in ((-1, 1) if cut == "double" else (0,)):
                    for k in range(7): m.ball(part, BRASS, S.at(1.06 + k * .056, sx * (15 + 2.2 * k), .008), .010, n=8)
        elif kind != "hussar":
            for k in range(m.seg(8, 0)):
                y = 1.05 + k * .050; w = 17 + 1.6 * k
                m.sheet(part, LACE, S.band([(y, -w), (y, 0), (y, w)], .013, .005), .005)
                m.ball(part, BRASS, S.at(y, 0, .009), .009, n=8)
            if m.lod: m.sheet(part, LACE, S.patch(1.05, 1.40, -12, 12, .004, 2, 3), .005)
        # white waistcoat edge under the coat front
        m.sheet(part, WHITE, S.patch(.965, 1.03, -30, 30, .003, 3, 5, lambda t: 1 - .3 * t), .006)

def crossbelts(m, one=0, part=0, col=WHITE):
    # over the left shoulder to the right hip, and the other way round
    m.sheet(part, col, S.band([(1.462, -118), (1.45, -62), (1.36, -34), (1.22, -4), (1.08, 34), (.99, 72), (.985, 112), (1.05, 150), (1.22, 178), (1.38, 215), (1.455, 236)], .052, .014, 40), .007)
    if not one:
        m.sheet(part, col, S.band([(1.462, 118), (1.45, 62), (1.36, 34), (1.22, 4), (1.08, -34), (.99, -72), (.985, -112), (1.05, -150), (1.22, -178), (1.38, -215), (1.455, -236)], .052, .021, 40), .007)
        m.box(part, BRASS, S.at(1.235, 0, .027), (.020, .027, .004), .004)

def kitbag(m, nat, part=0, light=0):
    # knapsack, rolled greatcoat, cartridge box, canteen, bread bag, bayonet scabbard
    m.box(part, LEATHER if nat == 0 else BLACK, (0, 1.245, .205), (.150, .130, .058), .022)
    m.box(part, LEATHER if nat == 0 else BLACK, (0, 1.275, .258), (.152, .098, .010), .008)
    m.tube(part, CANVAS, [(-.185, 1.415, .200), (0, 1.420, .206), (.185, 1.415, .200)], .055, n=12, n1=6)
    if m.lod == 0:
        for x in (-.185, .185): m.tube(part, CANVAS, [(x * 1.00, 1.415 + .025 * sin(a), .200 + .025 * cos(a)) for a in np.linspace(0, tau, 8)], .010, n=5, sub=1)
        for x in (-.085, .085):
            m.sheet(part, WHITE, [[V(x - .012, y, z), V(x + .012, y, z)] for y, z in ((1.12, .268), (1.20, .272), (1.36, .272), (1.40, .266), (1.455, .243), (1.478, .205), (1.455, .160))], .006)
            m.box(part, BRASS, (x, 1.19, .276), (.016, .014, .003), .002)
        for sx in (-1, 1):
            m.sheet(part, WHITE, S.band([(1.40, sx * 150), (1.455, sx * 118), (1.44, sx * 70), (1.34, sx * 62), (1.20, sx * 82), (1.14, sx * 120)], .028, .010, 24), .006)
    c = S.at(.955, 128, .040)
    m.box(part, BLACK, c, (.088, .056, .034), .012, roty(math.radians(-38)))
    if m.lod == 0:
        q = S.at(.955, 128, .076); m.ball(part, BRASS, q, (.018, .018, .018), n=10)
    s = S.at(.93, -118, .030)
    m.box(part, CANVAS, s + V(.012, -.02, .012), (.070, .080, .022), .016, roty(math.radians(28)))
    k = S.at(.93, -100, .062)
    m.loft(part, WOOD if nat else STEEL, [(k + V(-.028, 0, 0), V(0, .062, 0), V(0, 0, .062)), (k + V(.028, 0, 0), V(0, .062, 0), V(0, 0, .062))], n=16, n1=7, sub=1)
    m.limb(part, BLACK, [(S.at(.96, -88, .014), .017, .013), (S.at(.96, -88, .014) + V(-.02, -.20, .06), .014, .010), (S.at(.96, -88, .014) + V(-.035, -.40, .12), .006, .005)], n=8, n1=4, sub=1)

def musket(m, part=3):
    # stands on its butt, muzzle up, lock side toward -Z
    m.limb(part, WOOD, [((0, .0, -.022), .021, .060), ((0, .02, -.022), .022, .061), ((0, .14, -.014), .020, .046), ((0, .25, -.004), .018, .031), ((0, .32, .002), .0175, .024), ((0, .38, .004), .020, .026), ((0, .50, .002), .021, .026), ((0, .62, .002), .018, .022), ((0, .95, .003), .0155, .018), ((0, 1.33, .004), .0135, .015)], n=12, n1=4, sub=2, p=2.4)
    m.limb(part, BRASS, [((0, -.004, -.022), .0215, .061), ((0, .010, -.022), .0225, .062)], n=12, n1=4, sub=1, p=2.4)
    m.limb(part, STEEL, [((0, .42, .019), .0135, .0135), ((0, .60, .019), .0125, .0125), ((0, 1.42, .017), .0100, .0100)], n=10, n1=4, sub=1)
    if m.lod == 0:
        for y in (.68, .98, 1.27): m.limb(part, BRASS, [((0, y - .014, .008), .0195, .0265), ((0, y + .014, .008), .0185, .0255)], n=12, sub=1, p=2.4)
        m.box(part, STEEL, (.022, .42, .006), (.003, .070, .013), .002)
        m.limb(part, STEEL, [((.026, .40, .010), .004, .007), ((.027, .385, .030), .004, .007), ((.027, .405, .046), .004, .008), ((.027, .425, .042), .005, .007)], n=6, sub=2)
        m.box(part, STEEL, (.026, .455, .034), (.004, .006, .015), .002)
        m.tube(part, BRASS, [(0, .33, -.022), (0, .345, -.050), (0, .385, -.056), (0, .42, -.046), (0, .44, -.024)], .0045, n=6)
        m.tube(part, STEEL, [(0, .37, -.024), (0, .378, -.044)], .003, n=5, sub=1)
        m.tube(part, STEEL, [(0, .62, -.021), (0, 1.40, -.013)], .0035, n=6, sub=1)
        m.sheet(part, WHITE, [[V(-.004 + dx, y, z) for dx in (-.013, .013)] for y, z in ((.30, -.036), (.45, -.082), (.66, -.092), (.84, -.070), (.97, -.022))], .004)
    m.limb(part, STEEL, [((0, 1.355, .017), .0145, .0145), ((0, 1.425, .017), .0145, .0145)], n=10, n1=4, sub=1)
    m.limb(part, STEEL, [((.012, 1.40, .017), .006, .006), ((.034, 1.425, .017), .007, .007), ((.036, 1.47, .017), .011, .008), ((.034, 1.66, .017), .009, .006), ((.030, 1.85, .017), .001, .001)], n=6, n1=3, sub=1, p=1.4)

def sabre(m, part, at=(0, 0, 0), straight=0):
    # grip at origin, blade up, cutting edge toward -Z
    a = V(*at); cv = 0 if straight else 1
    m.limb(part, BLACK, [(a + V(0, -.055, .004), .012, .016), (a + V(0, 0, 0), .013, .018), (a + V(0, .055, .002), .012, .015)], n=8, n1=4, sub=2)
    m.ball(part, BRASS, a + V(0, -.064, .006), (.015, .013, .020), n=8, n1=4)
    m.tube(part, BRASS, [a + V(0, .062, .012), a + V(0, .058, -.030), a + V(0, .02, -.056), a + V(0, -.03, -.050), a + V(0, -.062, -.008)], .0065, n=6, n1=3)
    m.ball(part, BRASS, a + V(0, .062, -.008), (.022, .006, .038), n=10, n1=4)
    m.limb(part, STEEL, [(a + V(0, .066, 0), .0045, .018), (a + V(0, .30, -.004 + .010 * cv), .0040, .017), (a + V(0, .55, .000 + .038 * cv), .0035, .016), (a + V(0, .74, .008 + .078 * cv), .0028, .013), (a + V(0, .86, .016 + .112 * cv), .0005, .001)], n=8, n1=4, sub=2, p=1.3)

def staff(m, part=3):
    # gunner's rammer and sponge
    m.tube(part, WOOD, [(0, 0, 0), (0, .9, 0), (0, 1.85, 0)], .016, n=8, n1=4, sub=1)
    m.stack(part, CANVAS, [(1.80, .02, .02), (1.83, .046, .046), (2.02, .046, .046), (2.05, .02, .02)], n=12, n1=6, sub=1, jitter=.05)
    m.stack(part, WOOD, [(-.02, .040, .040), (.07, .042, .042), (.10, .018, .018)], n=12, n1=6, sub=1)

def sash(m, col=PLUME, part=0):
    m.sheet(part, col, S.band([(.985, a) for a in range(-180, 181, 24)], .075, .012, 30), .012)
    for k in range(2): m.limb(part, col, [(S.at(.96, -78, .022), .020, .010), (S.at(.96, -78, .03) + V(-.02 - k * .02, -.13, .01 * k), .024, .010), (S.at(.96, -78, .03) + V(-.03 - k * .035, -.27, .02 * k), .028, .012)], n=8, n1=4, sub=1)

def scabbard(m, part=0):
    p = S.at(.95, -95, .035)
    m.limb(part, STEEL, [(p, .013, .020), (p + V(-.01, -.22, .10), .013, .019), (p + V(-.01, -.42, .24), .012, .017), (p + V(-.01, -.58, .40), .008, .012)], n=8, n1=4, sub=2)

def infantry(kind, nat, lod):
    m = Model(lod)
    white = nat == 0
    if kind == "line":
        coat(m, nat); legs(m, LEGS, WHITE if nat == 0 else BLACK); head(m); shako(m, nat, plume=1); crossbelts(m); kitbag(m, nat); musket(m)
        for x, a, f in ((.215, 4, 8), (-.215, 5, 9)): arm(m, a, f, x)
    elif kind == "grenadier":
        coat(m, nat); legs(m, LEGS, WHITE if nat == 0 else BLACK); head(m, moustache=1); bearskin(m, nat); crossbelts(m); kitbag(m, nat); musket(m)
        for x, a, f in ((.215, 4, 8), (-.215, 5, 9)): arm(m, a, f, x, epaul=1)
    elif kind == "light":
        coat(m, nat, "light"); legs(m, LEGS, BLACK, high=1 if nat == 0 else 0); head(m); shako(m, nat, plume=2); crossbelts(m, col=WHITE if nat == 0 else BLACK); kitbag(m, nat); musket(m)
        for x, a, f in ((.215, 4, 8), (-.215, 5, 9)): arm(m, a, f, x, epaul=1 if nat == 0 else 0)
    elif kind == "reserve":
        coat(m, nat, "greatcoat"); legs(m, LEGS, None, high=0); head(m); forage(m); crossbelts(m); kitbag(m, nat); musket(m)
        for x, a, f in ((.215, 4, 8), (-.215, 5, 9)): arm(m, a, f, x, strap=COAT)
    elif kind == "gunner":
        coat(m, nat, "light"); legs(m, LEGS, BLACK, high=1); head(m, moustache=1); shako(m, nat, plume=1); crossbelts(m, one=1); staff(m)
        c = S.at(.955, 118, .045); m.box(0, LEATHER, c, (.080, .070, .040), .012, roty(math.radians(-30)))
        for x, a, f in ((.215, 4, 8), (-.215, 5, 9)): arm(m, a, f, x, epaul=1 if nat == 0 else 0)
    elif kind == "officer":
        coat(m, nat, "light"); legs(m, WHITE, BOOT, high=1); head(m); bicorne(m, gold=1, along=0); sash(m); scabbard(m); sabre(m, 3)
        m.sheet(0, BRASS, S.patch(1.375, 1.425, -20, 20, .016, 3, 7), .006)
        for x, a, f in ((.215, 4, 8), (-.215, 5, 9)): arm(m, a, f, x, epaul=2, glove=WHITE)
    elif kind == "signalman":
        coat(m, nat, "light"); legs(m, LEGS, None, high=0); head(m, moustache=1); forage(m); crossbelts(m, one=1)
        c = S.at(.96, 110, .040); m.limb(0, LEATHER, [(c + V(0, -.10, 0), .035, .035), (c + V(0, .08, 0), .035, .035)], n=12, n1=6, sub=1)   # telescope case
        for x, a, f in ((.215, 4, 8), (-.215, 5, 9)): arm(m, a, f, x, strap=LACE)
    return m
