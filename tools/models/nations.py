"""What each army wears. One year per nation, so that the clothes belong together.
Sources: wtj.com uniform tables (Austria, Prussia, Russia, Bavaria), balagan.info (Spain, Britain),
hhogman.se (Sweden), littlewars.se (Spanish dragoons), Wikipedia (France, British light cavalry)."""
from kit import *
import people as P, horse as H
from people import S

# ------------------------------------------------------------------ headgear
def pom(m, part, c, y, z=-.112): m.ball(part, c, (0, y, z), (.024, .032, .024), n=10, n1=5)
def plume(m, part, c, x, y, z, h=.22, r=.028):
    m.stack(part, c, [(y, .010, .010, z, x), (y + h * .22, r * .8, r * .8, z, x), (y + h * .62, r, r, z + .004, x), (y + h * .9, r * .75, r * .75, z + .010, x), (y + h, .006, .006, z + .014, x)], n=10, n1=4, sub=2, jitter=.09)
def peak(m, part, H_, y=1.682, w=65, pal=BLACK, l=.052):
    m.sheet(part, pal, [[H_.at(y, a, .0) + V(sin(math.radians(a)) * .035 * r, -.010 * r - .012 * r * r, -cos(math.radians(a)) * l * r) for a in range(-w, w + 1, 13)] for r in (0, .5, 1)], .006)
def crest(m, part, pal, arc, w, h, jitter=.06, n=10):
    m.limb(part, pal, [((0, y, z), w, h) for z, y in arc], n=n, n1=5, sub=3, jitter=jitter)

def helmet_at(m, part=0, stripe=1):
    """Austria: black leather, brass-edged front plate, tall comb with a yellow stripe"""
    rows = [(1.665, .086, .106), (1.70, .089, .109), (1.77, .088, .106), (1.83, .070, .088), (1.862, .032, .045)]
    h = Surface(rows); m.stack(part, BLACK, rows, n=18, n1=8, sub=2); peak(m, part, h, l=.060)
    m.sheet(part, BLACK, [[h.at(1.70 + .10 * t, a, .008) for a in range(-52, 53, 13)] for t in (0, .5, 1)], .008)
    m.sheet(part, BRASS, h.patch(1.715, 1.785, -21, 21, .014, 4, 5, lambda t: 1.0 - .45 * t), .006)
    if m.lod == 0: m.tube(part, BRASS, [h.at(1.80, a, .012) for a in range(-52, 53, 13)], .006, n=5); m.sheet(part, LEATHER, h.band([(1.60, 75), (1.55, 40), (1.525, 0), (1.55, -40), (1.60, -75)], .012, .004), .004)
    crest(m, part, BLACK, [(-.110, 1.80), (-.105, 1.90), (-.05, 1.945), (.03, 1.94), (.09, 1.89), (.125, 1.79)], .017, .046, 0)
    if stripe: crest(m, part, LACE, [(-.128, 1.83), (-.124, 1.93), (-.055, 1.982), (.035, 1.977), (.108, 1.922), (.143, 1.80)], .024, .018, .04)

def raupenhelm(m, part=0, tuft=PLUME, big=0):
    """Bavaria: tall leather helmet under a caterpillar of black wool"""
    rows = [(1.665, .087, .107), (1.72, .090, .110), (1.81, .088, .107), (1.875, .074, .092), (1.905, .035, .050)]
    h = Surface(rows); m.stack(part, BLACK, rows, n=18, n1=8, sub=2); peak(m, part, h, l=.055)
    crest(m, part, BLACK, [(-.145, 1.86), (-.118, 1.925), (-.05, 1.965), (.03, 1.96), (.10, 1.915), (.135, 1.84), (.145, 1.76)], .047, .046, .10, 12)
    m.sheet(part, BRASS, h.patch(1.725, 1.80, -17, 17, .008, 5, 5, lambda t: .35 + sin(t * pi) * .8), .006)
    if m.lod == 0:
        m.sheet(part, BRASS, h.band([(1.695, a) for a in range(-180, 181, 30)], .010, .004, 24), .005)
        for x in (-1, 1): m.tube(part, BRASS, [(x * .092, 1.70, 0), (x * .080, 1.61, -.03), (x * .055, 1.545, -.055), (0, 1.518, -.068)], .009, n=6); m.ball(part, BRASS, (x * .094, 1.705, -.005), .017, n=8)
    if tuft is not None: plume(m, part, tuft, -.108, 1.79, -.02, .26 if big else .12, .028 if big else .022)

def kiwer(m, part=0, tall=0, pompon=PLUME, cords=WHITE):
    """Russia 1812: the crown dips at the sides and rises front and back"""
    n = m.seg(24, 10); vs = []; fs = []; R = [(1.668, .088, .108, 0), (1.70, .088, .108, 0), (1.78, .092, .110, .004), (1.86, .102, .120, .018), (1.895, .108, .126, .030), (1.880, .070, .085, .022), (1.868, .002, .002, 0)]
    for y, w, d, dip in R:
        for i in range(n):
            a = tau * i / n; vs.append(V(w * sin(a), y + dip * cos(2 * a), -d * cos(a)))
    for j in range(len(R) - 1):
        for i in range(n): fs.append([j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i])
    m.add(part, BLACK, vs, fs)
    h = Surface([r[:3] for r in R[:5]]); peak(m, part, h)
    m.sheet(part, BRASS, h.patch(1.735, 1.815, -17, 17, .007, 5, 5, lambda t: .3 + sin(t * pi) * .8), .006)
    if m.lod == 0:
        for sx in (-1, 1):
            m.tube(part, cords, [h.at(1.845, sx * 92, .008), h.at(1.79, sx * 62, .010), h.at(1.755, sx * 30, .012), h.at(1.748, 0, .012)], .008, n=6)
            m.tube(part, BRASS, [(sx * .088, 1.68, -.01), (sx * .078, 1.61, -.03), (sx * .055, 1.545, -.055), (0, 1.518, -.068)], .008, n=6)
        m.tube(part, cords, [h.at(1.845, 94, .010), h.at(1.76, 100, .020), h.at(1.70, 102, .022)], .008, n=6); m.ball(part, cords, h.at(1.665, 102, .024), (.013, .026, .013), n=8)
    pom(m, part, pompon, 1.925, -.122)
    if tall: plume(m, part, BLACK, 0, 1.94, -.115, .40, .022)

def shako_plain(m, part=0, plate=0, top=None, hi=None, pompon=None):
    """flared shako: Prussia wore it under a black oilcloth cover, others with a plate and plume"""
    rows = [(1.670, .088, .108), (1.70, .089, .109), (1.79, .098, .116), (1.880, .114, .129), (1.892, .110, .125)]
    h = Surface(rows, 2.1); m.stack(part, BLACK, rows, n=18, n1=8, sub=2, p=2.1); peak(m, part, h)
    if plate: m.sheet(part, BRASS, h.patch(1.735, 1.82, -20, 20, .007, 5, 5, lambda t: .4 + sin(t * pi) * .7), .006)
    if m.lod == 0:
        m.sheet(part, LEATHER if not plate else LACE, h.band([(1.875, a) for a in range(-180, 181, 30)], .014, .003, 24), .005)
        for sx in (-1, 1): m.tube(part, BRASS, [(sx * .088, 1.68, -.01), (sx * .078, 1.61, -.03), (sx * .055, 1.545, -.055), (0, 1.518, -.068)], .008, n=6)
    if pompon is not None: pom(m, part, pompon, 1.905, -.122)
    if hi is not None: plume(m, part, hi, 0, 1.89, -.116, .34 if hi == BLACK else .24, .024)

def round_hat(m, part=0, tuft=WHITE, bear=0):
    """Sweden: tall round felt hat, brim up on the left, with a crest for grenadiers"""
    rows = [(1.672, .090, .110), (1.74, .089, .108), (1.85, .091, .109), (1.925, .094, .112), (1.935, .088, .106)]
    h = Surface(rows); m.stack(part, BLACK, rows, n=18, n1=8, sub=2)
    G = [[h.at(1.682, a, 0) + V(sin(math.radians(a)) * .050 * r, r * (.052 * max(0, -sin(math.radians(a))) ** 2 - .008), -cos(math.radians(a)) * .046 * r) for a in range(-180, 181, 20)] for r in (0, .5, 1)]
    m.sheet(part, BLACK, G, .008)
    if m.lod == 0: m.sheet(part, LACE, h.band([(1.70, a) for a in range(-180, 181, 30)], .020, .004, 24), .005)
    m.ball(part, LACE, h.at(1.80, -88, .008), (.008, .024, .024), n=10, n1=5)
    if bear: crest(m, part, BLACK, [(-.135, 1.80), (-.125, 1.90), (-.06, 1.965), (.03, 1.965), (.11, 1.91), (.140, 1.80)], .040, .036, .12, 12)
    plume(m, part, tuft, -.112, 1.80, -.01, .25, .026)

def corsican(m, part=0, tuft=PLUME):
    """round hat with one side of the brim pinned up: Austrian Jäger and gunners"""
    rows = [(1.672, .092, .112), (1.73, .092, .111), (1.79, .086, .104), (1.825, .060, .075), (1.835, .02, .03)]
    h = Surface(rows); m.stack(part, BLACK, rows, n=18, n1=8, sub=2)
    G = []
    for r in (0, .5, 1):
        row = []
        for a in range(-180, 181, 20):
            s = sin(math.radians(a)); up = max(0, -s) ** 1.5
            row.append(h.at(1.690, a, 0) + V(s * .085 * r * (1 - .75 * up), r * (.105 * up - .012), -cos(math.radians(a)) * .070 * r))
        G.append(row)
    m.sheet(part, BLACK, G, .008)
    if m.lod == 0: m.sheet(part, LEATHER, h.band([(1.705, a) for a in range(-180, 181, 30)], .018, .004, 24), .005)
    m.ball(part, LACE, V(-.118, 1.765, 0), (.008, .020, .020), n=8, n1=4)
    if tuft is not None: plume(m, part, tuft, -.120, 1.78, 0, .24, .026)

def mirliton(m, part=26, wing=LACE):
    """tall tapering felt cap with a wing wound around it"""
    rows = [(1.668, .092, .112), (1.76, .090, .108), (1.88, .082, .098), (1.985, .074, .088), (1.995, .066, .080)]
    h = Surface(rows); m.stack(part, BLACK, rows, n=18, n1=8, sub=2)
    m.sheet(part, wing, h.band([(1.69, -20), (1.73, 60), (1.79, 150), (1.86, 240), (1.94, 330)], .055, .006, 30), .007)
    if m.lod == 0: m.tube(part, WHITE, [h.at(1.95, 90, .008), h.at(1.86, 60, .012), h.at(1.83, 25, .014), h.at(1.835, 0, .014)], .007, n=6)
    m.ball(part, LACE, h.at(1.90, 0, .010), (.020, .020, .008), n=10, n1=5); plume(m, part, PLUME, 0, 1.95, -.085, .25)

def bicorne(m, part=0, tuft=PLUME, h_=.22):
    P.bicorne(m, part, gold=0, along=0); plume(m, part, tuft, -.075, 1.79, -.075, h_, .024)

def bearskin(m, part=0, style="at"):
    if style == "es":   # no plate, a long embroidered bag down the back
        rows = [(1.665, .094, .112, 0), (1.72, .114, .132, 0), (1.84, .126, .142, .002), (1.95, .118, .132, .006), (2.05, .085, .095, .012), (2.08, .03, .035, .016)]
        m.stack(part, BLACK, rows, n=24, n1=8, sub=4, jitter=.02)
        F = Surface(rows)
        if m.lod == 0:
            for _ in range(420):
                y = m.rng.uniform(1.69, 2.05); a = m.rng.uniform(-180, 180); b = F.at(y, a, -.004); t = F.at(y - .03, a + m.rng.uniform(-9, 9), .013); q = F.at(y, a + 6, -.004); r = F.at(y, a - 6, -.004)
                m.add(part, BLACK, [q, r, t, b + V(0, .012, 0)], [[0, 1, 2], [1, 3, 2], [3, 0, 2], [0, 3, 1]])
        m.limb(part, FACING, [((0, 2.02, .06), .075, .035), ((0, 1.98, .135), .078, .024), ((0, 1.80, .165), .066, .018), ((0, 1.60, .172), .040, .015), ((0, 1.50, .170), .012, .010)], n=10, n1=5, sub=2)
        m.ball(part, LACE, (0, 1.47, .170), (.018, .030, .018), n=8, n1=4)
        if m.lod == 0:
            for x in (-.045, .045): m.tube(part, LACE, [(x, 1.97, .162), (x * .9, 1.80, .186), (x * .5, 1.60, .189)], .006, n=5)
        return
    P.bearskin(m, 1, part)

HATS = dict(helmet_at=helmet_at, raupenhelm=raupenhelm, kiwer=kiwer, shako_plain=shako_plain, round_hat=round_hat, corsican=corsican, mirliton=mirliton, bicorne=bicorne, bearskin=bearskin,
    shako_fr=lambda m, part=0, plume=1: P.shako(m, 0, part, plume), shako_gb=lambda m, part=0, plume=1: P.shako(m, 1, part, plume), forage=P.forage, busby=lambda m, part=26: H.busby(m, part),
    helmet_fr=P.helmet, officer=lambda m, part=0, along=0: P.bicorne(m, part, gold=1, along=along))

# ------------------------------------------------------------------ who wears what
# hat, its options, coat cut, colour of lapels, belts, gaiters (None = trousers down to the shoe), epaulettes, moustache
def I(hat, cut="double", lapel=FACING, belts=WHITE, gaiter=BLACK, ep=0, mo=0, **k): return dict(hat=hat, cut=cut, lapel=lapel, belts=belts, gaiter=gaiter, ep=ep, mo=mo, k=k)
SPEC = {
 "gb": dict(line=I("shako_gb", "lace"), grenadier=I("shako_gb", "lace", ep=1, plume=2), light=I("shako_gb", "double", belts=BLACK, gaiter=None, plume=2), gunner=I("shako_gb", "lace", gaiter=None),
    hussar=I("busby", mo=1), dragoon=I("helmet_fr", "lace")),
 "at": dict(line=I("helmet_at", "single"), grenadier=I("bearskin", "single", gaiter=None, mo=1), light=I("corsican", "single", belts=BLACK), gunner=I("corsican", "single", belts=WHITE),
    hussar=I("shako_plain", mo=1, plate=0, hi=PLUME), dragoon=I("helmet_at", "single")),
 "pr": dict(line=I("shako_plain"), grenadier=I("shako_plain", mo=1, plate=1, hi=BLACK), light=I("shako_plain", belts=BLACK), gunner=I("shako_plain", belts=BLACK, mo=1),
    hussar=I("shako_plain", mo=1), dragoon=I("shako_plain", hi=WHITE)),
 "ru": dict(line=I("kiwer"), grenadier=I("kiwer", mo=1, ep=1, tall=1), light=I("kiwer", belts=BLACK), gunner=I("kiwer", mo=1), hussar=I("kiwer", mo=1, tall=1), dragoon=I("helmet_at", stripe=0)),
 "es": dict(line=I("bicorne", "lapel"), grenadier=I("bearskin", "lapel", mo=1, style="es"), light=I("bicorne", "lapel"), gunner=I("bicorne", "lapel"), hussar=I("mirliton", mo=1, wing=FACING), dragoon=I("bicorne", "lapel")),
 "se": dict(line=I("round_hat"), grenadier=I("round_hat", ep=1, gaiter=None, tuft=PLUME, bear=1), light=I("round_hat", belts=BLACK, tuft=PLUME), gunner=I("round_hat", tuft=PLUME),
    hussar=I("mirliton", mo=1, wing=LACE), dragoon=I("shako_plain", plate=1, hi=WHITE)),
 "by": dict(line=I("raupenhelm", "lapel", tuft=None), grenadier=I("raupenhelm", "lapel", ep=1, mo=1, big=1), light=I("raupenhelm", "lapel", belts=BLACK, big=1), gunner=I("raupenhelm", "lapel", big=1, mo=1),
    hussar=I("raupenhelm", "lapel", tuft=WHITE, big=1), dragoon=I("raupenhelm", "lapel", tuft=WHITE, big=1)),
 # officers, general, aide and signalman for every army in a plain double-breasted coat (France and Britain have their own)
 "xx": dict(officer=I("officer"), signalman=I("forage"), general=I("officer", along=1), aide=I("shako_plain", hi=PLUME)),
}

BASE = dict(Skin="#c99a78", Black="#1c1b1d", Wood="#6b4023", Steel="#a9adb3", White="#ded8c8", Horse="#5a3420", Brass="#c39a45", Boot="#1d1814", Hair="#2a1b12", Lace="#d8cfb6", Plume="#b3262a", Leather="#4a3324", Canvas="#8f887a")
# colours per army; "*" applies to everyone in it
COL = {
 "gb": {"*": dict(Coat="#a3231f", Facing="#c9a03a", Trousers="#6e7075", Lace="#e6dfcc", Plume="#e8e2d2"), "grenadier": dict(Plume="#e8e2d2", Facing="#2b3560"), "light": dict(Coat="#2c4433", Facing="#1c1c1d", Trousers="#2c4433", Lace="#1c1c1d", Plume="#3d7a3a"),
    "gunner": dict(Coat="#2b3560", Facing="#a92c2f", Lace="#d8b04a"), "reserve": dict(Coat="#6b6a66"), "officer": dict(Lace="#d8a93e", Plume="#8c1d35"), "signalman": dict(Lace="#d8a93e"),
    "hussar": dict(Coat="#27356b", Facing="#a92c2f"), "dragoon": dict(Facing="#27356b", Lace="#ded8c8", Horse="#3f3029"), "general": dict(Lace="#d8a93e", Trousers="#e2dccb", Facing="#27356b", Horse="#8a5530", Hair="#4a3a2e", Plume="#b3262a"), "aide": dict(Lace="#d8a93e", Horse="#85552f")},
 "at": {"*": dict(Coat="#e4dfd2", Facing="#a5302c", Trousers="#e4dfd2", Lace="#d9ad3c", Plume="#d9ad3c"), "grenadier": dict(Trousers="#6c93c2", Facing="#5f8fbd", Plume="#d9ad3c"), "light": dict(Coat="#7f8a8f", Facing="#3f6b3c", Trousers="#7f8a8f", Plume="#2f5a35", Lace="#3f6b3c"),
    "gunner": dict(Coat="#6a4a30", Facing="#a5302c", Plume="#d9ad3c"), "reserve": dict(Coat="#7d8082", Trousers="#e4dfd2"), "officer": dict(Trousers="#5e6064"), "signalman": dict(Facing="#a5302c"), "hussar": dict(Coat="#2a3868", Trousers="#2a3868", Horse="#5c3e2c"),
    "dragoon": dict(Facing="#8e2a2c", Horse="#3f3029"), "general": dict(Trousers="#a92a2a", Facing="#a92a2a", Horse="#cfcac0", Plume="#3d7a3a"), "aide": dict(Trousers="#8a8c8e", Coat="#3f6048", Horse="#6e4a30")},
 "pr": {"*": dict(Coat="#26345e", Facing="#b2322f", Trousers="#73767a", Lace="#e4dfd0", Plume="#e4dfd0"), "light": dict(Coat="#2d4a35", Facing="#b2322f"), "gunner": dict(Facing="#1c1b1d", Lace="#b2322f"), "reserve": dict(Coat="#77787a"), "officer": dict(Lace="#cfd0d2", Plume="#cfd0d2"),
    "hussar": dict(Coat="#232226", Facing="#a92c2f", Horse="#4a3226"), "dragoon": dict(Coat="#7ea2c6", Facing="#a92c2f", Horse="#5a3c2a"), "general": dict(Lace="#d8a93e", Horse="#6b4630", Hair="#8d8a84"), "aide": dict(Lace="#d8a93e", Horse="#85552f")},
 "ru": {"*": dict(Coat="#2f4a38", Facing="#b2322f", Trousers="#dedacd", Lace="#e4dfd0", Plume="#b2322f"), "light": dict(Trousers="#2f4a38", Facing="#54755c", Plume="#54755c"), "gunner": dict(Facing="#1c1b1d", Lace="#b2322f"), "reserve": dict(Coat="#8d8270", Trousers="#dedacd"),
    "officer": dict(Lace="#d8a93e", Plume="#cfd0d2"), "hussar": dict(Coat="#6b4427", Facing="#d9ad3c", Trousers="#3b4f8c", Lace="#d9ad3c", Horse="#7a4a2c"), "dragoon": dict(Trousers="#73767a", Horse="#4a3226"), "general": dict(Lace="#d8a93e", Horse="#cfcac0", Plume="#cfd0d2", Hair="#8d8a84"), "aide": dict(Lace="#d8a93e", Trousers="#73767a", Horse="#6e4a30")},
 "es": {"*": dict(Coat="#e6e0d0", Facing="#5b3b78", Trousers="#e6e0d0", Lace="#d8b04a", Plume="#b3262a"), "light": dict(Coat="#2b3b6e", Facing="#d3a83a", Plume="#3d7a3a"), "gunner": dict(Coat="#2b3b6e", Facing="#a92c2f", Trousers="#2b3b6e"), "reserve": dict(Coat="#75583c", Trousers="#e6e0d0"),
    "hussar": dict(Coat="#a8302e", Facing="#7fa6cc", Trousers="#7fa6cc", Lace="#e4dfd0", Horse="#3a2a22"), "dragoon": dict(Coat="#d9bd45", Facing="#a8302e", Trousers="#d9bd45", Lace="#e4dfd0", Horse="#6a4630"),
    "officer": dict(Plume="#a8302e"), "general": dict(Coat="#2b3b6e", Facing="#a92c2f", Horse="#8a5530"), "aide": dict(Coat="#2b3b6e", Facing="#a92c2f", Horse="#85552f"), "signalman": dict(Coat="#2b3b6e", Facing="#a92c2f")},
 "se": {"*": dict(Coat="#2c4076", Facing="#d9b03c", Trousers="#7a7d80", Lace="#d9b03c", Plume="#e6e0d0"), "grenadier": dict(Facing="#b2322f", Trousers="#2c4076", Plume="#1f1e20"), "light": dict(Coat="#5d6163", Facing="#3f6b3c", Trousers="#5d6163", Plume="#3d7a3a", Lace="#3f6b3c"),
    "gunner": dict(Facing="#3c5596", Trousers="#2c4076"), "reserve": dict(Coat="#77787a"), "hussar": dict(Trousers="#2c4076", Horse="#7a4a2c"), "dragoon": dict(Trousers="#2c4076", Horse="#4a3226"), "general": dict(Trousers="#e2dccb", Horse="#cfcac0", Lace="#d8a93e"), "aide": dict(Trousers="#2c4076", Horse="#85552f"), "officer": dict(Plume="#d9b03c")},
 "by": {"*": dict(Coat="#5b87bd", Facing="#b2322f", Trousers="#e2ddd0", Lace="#e4dfd0", Plume="#b2322f"), "light": dict(Coat="#38583c", Facing="#1c1b1d", Trousers="#7a7d80", Plume="#3d7a3a"), "gunner": dict(Coat="#2b3b6e", Facing="#1c1b1d", Trousers="#2b3b6e", Lace="#b2322f"), "reserve": dict(Coat="#7d7f80", Trousers="#e2ddd0"),
    "hussar": dict(Coat="#345640", Horse="#7a4a2c"), "dragoon": dict(Coat="#e2ddd0", Horse="#4a3226"), "officer": dict(Lace="#cfd0d2", Plume="#a9c4e0"), "general": dict(Lace="#cfd0d2", Horse="#6b4630", Plume="#a9c4e0"), "aide": dict(Coat="#345640", Horse="#85552f")},
}
def colours(nat, kind):
    p = dict(BASE); p.update(COL[nat]["*"]); p.update(COL[nat].get(kind, {})); return p

# ------------------------------------------------------------------ putting a man together
def hat(m, s, part): HATS[s["hat"]](m, part=part, **s["k"])

def infantry(kind, nat, lod):
    m = Model(lod); s = SPEC[nat][kind]
    P.coat(m, 1, "light", cut=s["cut"], lapel=s["lapel"])
    if kind == "officer": P.legs(m, LEGS, BOOT)
    else: P.legs(m, LEGS, s["gaiter"], high=1 if s["gaiter"] is not None else 0)
    P.head(m, moustache=s["mo"]); hat(m, s, 0)
    if kind == "officer":
        P.sash(m); P.scabbard(m); P.sabre(m, 3); m.sheet(0, BRASS, S.patch(1.375, 1.425, -20, 20, .016, 3, 7), .006)
    elif kind == "gunner":
        P.crossbelts(m, one=1, col=s["belts"]); P.staff(m); c = S.at(.955, 118, .045); m.box(0, LEATHER, c, (.080, .070, .040), .012, roty(math.radians(-30)))
    elif kind == "signalman":
        P.crossbelts(m, one=1); c = S.at(.96, 110, .040); m.limb(0, LEATHER, [(c + V(0, -.10, 0), .035, .035), (c + V(0, .08, 0), .035, .035)], n=12, n1=6, sub=1)
    else: P.crossbelts(m, col=s["belts"]); P.kitbag(m, 0 if nat in ("at", "es", "by") else 1); P.musket(m)
    for x, a, f in ((.215, 4, 8), (-.215, 5, 9)): P.arm(m, a, f, x, epaul=2 if kind == "officer" else s["ep"], strap=LACE if kind == "signalman" else FACING, glove=WHITE if kind == "officer" else SKIN)
    return m

def mounted(kind, nat, lod):
    s = SPEC[nat][kind]; m = Model(lod); H.horse(m, kind); H.tack(m, kind); H.rider(m, kind, nat, spec=s); return m
