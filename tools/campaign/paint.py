"""Paints the campaign map like a hand-coloured copperplate of 1805. Run bake.py first."""
from bake_lib import *
z = np.load("/tmp/geo/baked.npz"); land, ids, mt, forest, kind = [z[k] for k in ("land", "ids", "mt", "forest", "kind")]
O = json.load(open("/tmp/geo/out.json")); INK = (.20, .13, .08)
big = lambda a, i=cv2.INTER_LINEAR: cv2.resize(a, (W, H), interpolation=i)
# --- paper
fib = noise(H, W, 5, 2, 21); blot = noise(H, W, 420, 5, 22); fine = noise(H, W, 60, 4, 23)
paper = np.array([.905, .835, .685], np.float32) * (1 + (blot[..., None] - .5) * .20 + (fine[..., None] - .5) * .08 + (fib[..., None] - .5) * .055)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); e = np.minimum(np.minimum(xx, W - xx), np.minimum(yy, H - yy)) / 420 + (blot - .5) * .9
paper *= (1 - .30 * np.clip(1 - e, 0, 1) ** 2)[..., None] * np.array([1, .985, .95]) ** (np.clip(1 - e, 0, 1)[..., None] * 2)
# --- sea: a thin blue-green wash that is strongest along the coast, and the engraver's water lines
L4 = big(land * 255); sea = L4 < 128
ds = cv2.distanceTransform(sea.astype(np.uint8), cv2.DIST_L2, 5); dl = cv2.distanceTransform((~sea).astype(np.uint8), cv2.DIST_L2, 5)
wash = (.20 + .30 * np.exp(-ds / 60) + (blot - .5) * .22) * cv2.GaussianBlur(sea.astype(np.float32), (0, 0), 1)
paper = paper * (1 - wash[..., None]) + np.array([.50, .62, .60]) * paper * 1.12 * wash[..., None]
line = np.zeros((H, W), np.float32); wob = (noise(H, W, 26, 2, 24) - .5) * 2.0
r = 5.0; gap = 5.2
for k in range(8):
    line = np.maximum(line, np.clip(1.05 - np.abs(ds + wob * (1 + k * .25) - r) / .75, 0, 1) * (.62 - k * .068)); gap *= 1.17; r += gap
line *= sea
ink = np.clip(line, 0, 1)
ink = np.maximum(ink, np.clip(1.6 - np.maximum(ds, dl) / 1.0, 0, 1) * ((ds < 3) & (dl < 3)) * .95)
# land outside the game is left pale, only hinted at
paper = paper * (1 - ink[..., None] * .8) + np.array(INK) * ink[..., None] * .8
im = np.zeros((H, W, 4), np.uint8); im[..., :3] = np.clip(paper[..., ::-1] * 255, 0, 255); im[..., 3] = 255
sf = cairo.ImageSurface.create_for_data(im, cairo.FORMAT_ARGB32, W, H); c = cairo.Context(sf); c.set_antialias(cairo.ANTIALIAS_BEST)
def col(a=1, k=INK): c.set_source_rgba(*k, a)
R_ = np.random.default_rng(7)
# --- graticule
def geo(lon, lat): x, y = km(lon, lat); return float(x) * S, float(y) * S
c.set_line_width(.8); col(.20)
for lat in range(30, 75, 5):
    for i, lon in enumerate(np.arange(-40, 75, 1.0)): (c.move_to if i == 0 else c.line_to)(*geo(lon, lat))
    c.stroke()
for lon in range(-40, 75, 5):
    for i, lat in enumerate(np.arange(28, 75, 1.0)): (c.move_to if i == 0 else c.line_to)(*geo(lon, lat))
    c.stroke()
# --- rivers and lakes
WAT = (.20, .33, .38)
for f in load("ne_50m_rivers_lake_centerlines"):
    g = f["geometry"]; 
    if not g: continue
    sr = prop(f, "scalerank") or 5; lines = [g["coordinates"]] if g["type"] == "LineString" else g["coordinates"]
    for l in lines:
        a = np.array(l)[:, :2]
        if a[:, 0].max() < -14 or a[:, 0].min() > 60 or a[:, 1].max() < 32: continue
        q = pts(l) * S; m = len(q)
        for i in range(m - 1):
            c.set_line_width((2.6 - .28 * min(sr, 6)) * (.55 + .45 * i / m)); col(.72, WAT); c.move_to(*q[i]); c.line_to(*q[i + 1]); c.set_line_cap(1); c.stroke()
for f in load("ne_50m_lakes"):
    if not f["geometry"]: continue
    for poly in rings(f["geometry"]):
        a = np.array(poly[0])
        if a[:, 0].max() < -14 or a[:, 0].min() > 55 or a[:, 1].min() < 33: continue
        c.new_path()
        for r in poly:
            for i, p in enumerate(pts(r) * S): (c.move_to if i == 0 else c.line_to)(*p)
            c.close_path()
        col(1, (.70, .73, .64)); c.fill_preserve(); col(.8, WAT); c.set_line_width(1.2); c.stroke()
# --- keep signs off towns
keep = [(p["x"] * S, p["y"] * S) for p in O]
def clear(x, y, r): return all((x - a) ** 2 + (y - b) ** 2 > r * r for a, b in keep)
def at(a, x, y): return a[min(int(y / S), a.shape[0] - 1), min(int(x / S), a.shape[1] - 1)]
# --- mountains and trees, drawn from the north down so that they overlap rightly
marks = []; used = np.zeros((H // 8 + 2, W // 8 + 2), bool)
def spread(step, want, seed):
    r = np.random.default_rng(seed)
    for y in np.arange(20, H - 20, step * .62):
        for x in np.arange(20, W - 20, step):
            a, b = x + r.uniform(-.42, .42) * step + (int(y / step / .62) % 2) * step * .5, y + r.uniform(-.25, .25) * step
            if 0 < a < W and 0 < b < H and want(a, b): marks.append((b, a, r.random(), step))
spread(44, lambda x, y: at(mt, x, y) > .50 and at(land, x, y) and clear(x, y + 6, 32), 1); nm = len(marks)
mm = marks; marks = []
spread(38, lambda x, y: .27 < at(mt, x, y) <= .50 and at(land, x, y) and clear(x, y + 4, 28), 2); hh = marks; marks = []
spread(21, lambda x, y: at(kind, x, y) == 2 and at(land, x, y) and at(forest, x, y) > .60 + .10 * R_.random() and clear(x, y - 3, 24), 3); tt = marks
def mountain(x, y, q, big_):
    h_ = (22 + 15 * q) * big_; w_ = h_ * (.85 + .3 * ((q * 7) % 1)); top = (x + (q - .5) * 5, y - h_)
    ridge = [(x + (q - .5) * 7 * (1 - t) + math.sin(t * 9 + q * 20) * 2.2 * t + w_ * .10 * t, y - h_ * (1 - t)) for t in np.linspace(0, 1, 7)]
    l = [(x - w_ * t ** .85 * .72 + math.sin(t * 8 + q * 30) * 1.4, y - h_ * (1 - t)) for t in np.linspace(0, 1, 8)]; r = [(x + w_ * t ** .9 * .72 + math.sin(t * 7 + q * 11) * 1.4, y - h_ * (1 - t)) for t in np.linspace(0, 1, 8)]
    c.move_to(*top)
    for p in r[1:]: c.line_to(*p)
    for p in l[::-1]: c.line_to(*p)
    c.close_path(); col(.94, (.86, .775, .61)); c.fill()
    c.move_to(*top)                                       # the shaded side
    for p in r[1:]: c.line_to(*p)
    for p in ridge[::-1]: c.line_to(*p)
    c.close_path(); col(.30, (.36, .25, .15)); c.fill()
    c.set_line_width(.9); col(.62)
    for t in np.linspace(.12, .96, int(6 + 4 * big_)):
        i = t * 6; a, b = int(i), min(int(i) + 1, 6); u = i - a; s = [ridge[a][k] * (1 - u) + ridge[b][k] * u for k in (0, 1)]; xr = x + w_ * t ** .9 * .72
        c.move_to(*s); c.line_to(s[0] + (xr - s[0]) * .82, s[1] + h_ * .13); c.stroke()
    c.set_line_width(1.5); col(.88); c.move_to(*l[-1])
    for p in l[::-1][1:]: c.line_to(*p)
    for p in r[1:]: c.line_to(*p)
    c.stroke()
def hillock(x, y, q):
    w_ = 13 + 7 * q; h_ = 8 + 5 * q; c.move_to(x - w_, y); c.curve_to(x - w_ * .5, y - h_ * 1.4, x + w_ * .4, y - h_ * 1.4, x + w_, y); col(.8, (.87, .79, .625)); c.fill_preserve(); col(.72); c.set_line_width(1.2); c.stroke()
    c.set_line_width(.8); col(.5)
    for k in range(5): a = x + w_ * (.05 + .17 * k); b = y - h_ * (1 - (.05 + .17 * k) ** 2) * .95; c.move_to(a, b); c.line_to(a + 2.5, b + h_ * .45); c.stroke()
def tree(x, y, q):
    r = 5.2 + 2.2 * q; c.set_line_width(1.1); col(.7); c.move_to(x, y); c.line_to(x, y - 5); c.stroke()
    if at(z["land"], x, y) and y / S < float(km(20, 56)[1]) and q > .35:      # firs in the north
        c.move_to(x, y - 17 - 3 * q); c.line_to(x + 5.4, y - 4); c.line_to(x - 5.4, y - 4); c.close_path(); col(.62, (.42, .46, .30)); c.fill_preserve(); col(.75); c.set_line_width(1); c.stroke()
    else:
        c.arc(x, y - 5 - r * .75, r, 0, 2 * math.pi); col(.62, (.50, .53, .32)); c.fill_preserve(); col(.70); c.set_line_width(1); c.stroke()
        col(.35); c.arc(x + r * .25, y - 5 - r * .6, r * .62, -.6, 1.6); c.stroke()
for y, x, q, s, f in sorted([(*m, 0) for m in mm] + [(*m, 1) for m in hh] + [(*m, 2) for m in tt]):
    if f == 0: mountain(x, y, q, .75 + .75 * min(1, max(0, at(mt, x, y) - .5) * 2))
    elif f == 1: hillock(x, y, q)
    else: tree(x, y, q)
print(len(mm), "mountains", len(hh), "hills", len(tt), "trees")
# --- names
def text(s, x, y, size, face="IM FELL English", it=0, a=.9, k=INK, sp=0, mid=0, halo=0, rot=0):
    c.save(); c.translate(x, y); c.rotate(rot); c.select_font_face(face, it, 0); c.set_font_size(size); ws = [c.text_extents(ch)[4] + sp for ch in s]; px = -(sum(ws) - sp) * mid
    if halo:
        c.set_line_width(halo); c.set_line_join(1); q = px
        for ch, w_ in zip(s, ws): c.move_to(q, 0); c.text_path(ch); q += w_
        c.set_source_rgba(.90, .82, .66, .72); c.stroke()
    for ch, w_ in zip(s, ws): col(a, k); c.move_to(px, 0); c.show_text(ch); px += w_
    c.new_path()
    c.restore()
SEA = (.22, .32, .34)
for s, lon, lat, size, sp, rot in [("ATLANTIC", -13.4, 55.6, 54, 20, -.22), ("OCEAN", -13.6, 53.6, 54, 20, -.2), ("NORTH SEA", 3.0, 56.3, 50, 18, 0), ("BALTIC SEA", 19.2, 56.4, 32, 8, -.75), ("MEDITERRANEAN SEA", 5.5, 38.35, 46, 20, .02), ("BLACK SEA", 33.6, 43.2, 52, 20, .16), ("Bay of Biscay", -4.6, 45.4, 40, 6, 0), ("Adriatic", 15.2, 43.1, 28, 5, .78), ("Tyrrhenian Sea", 11.6, 40.0, 28, 4, .3), ("Aegean", 25.1, 38.9, 25, 3, .5), ("Gulf of Bothnia", 19.7, 61.9, 28, 4, -1.1), ("Ionian Sea", 18.8, 37.6, 32, 5, .1), ("English Channel", -2.4, 50.05, 25, 3, -.18), ("Irish Sea", -4.75, 53.75, 20, 1, -1.3), ("Sea of Azov", 36.6, 46.05, 16, 1, .1), ("Norwegian Sea", 1.5, 63.6, 52, 14, -.4)]:
    x, y = geo(lon, lat); text(s, x, y, size, it=1, a=.72, k=SEA, sp=sp, mid=.5, rot=rot)
for s, lon, lat, size, sp, rot in [("BARBARY", 3.6, 35.6, 50, 40, .08), ("MOROCCO", -6.2, 34.75, 36, 14, .3)]:
    x, y = geo(lon, lat); text(s, x, y, size, a=.5, sp=sp, mid=.5, rot=rot)
CAP = {"Paris", "London", "Madrid", "Vienna", "Berlin", "Munich", "St. Petersburg", "Stockholm", "Copenhagen", "Lisbon", "Naples", "Constantinople", "Bern"}
for p in O:
    x, y = p["x"] * S, p["y"] * S; cap = p["city"] in CAP
    # a little cluster of towers
    col(1, (.90, .82, .66)); c.arc(x, y - 3, 15 if cap else 11, 0, 6.3); c.fill()
    for dx, w_, h_ in ([(-11, 6, 11), (-4, 7, 20), (4, 6, 14), (10, 5, 9)] if cap else [(-7, 5, 8), (-1, 5, 14), (5, 5, 9)]):
        c.rectangle(x + dx - w_ / 2, y - h_ + 5, w_, h_); col(1, (.80, .36, .25) if cap else (.84, .60, .44)); c.fill_preserve(); col(.95); c.set_line_width(1.1); c.stroke()
        c.move_to(x + dx - w_ / 2 - 1, y - h_ + 5); c.line_to(x + dx, y - h_ - 2); c.line_to(x + dx + w_ / 2 + 1, y - h_ + 5); c.close_path(); col(.95); c.fill()
    c.set_line_width(1.6); c.move_to(x - 15, y + 5.5); c.line_to(x + 15, y + 5.5); c.stroke()
    if p["port"]:
        sx, sy = (p["sea"][0] + .5) * 10 * S, (p["sea"][1] + .5) * 10 * S; dx, dy = sx - x, sy - y; l = max(math.hypot(dx, dy), 1); ax, ay = x + dx / l * 24, y + dy / l * 24
        c.save(); c.translate(ax, ay); c.set_line_width(1.8); col(.85, SEA); c.move_to(0, -8); c.line_to(0, 7); c.move_to(-4, -4); c.line_to(4, -4); c.stroke(); c.arc(0, 1, 7, .25, math.pi - .25); c.stroke(); c.arc(0, -10, 2, 0, 6.3); c.stroke(); c.restore()
    size = 27 if cap else 22; wd = 0; c.select_font_face("IM FELL English", 0 if cap else 1, 0); c.set_font_size(size); wd = c.text_extents(p["city"])[4]
    left = p["city"] in {"Cardiff", "Copenhagen", "Vienna", "Lisbon", "Porto", "Cádiz", "Rostock", "Lille", "Dublin", "Amsterdam", "Brussels", "Rome", "Janina", "Zara", "Trieste", "Bilbao", "Königsberg"}
    text(p["city"], x - 20 - wd if left else x + 19, y + 5, size, it=0 if cap else 1, a=.96, halo=5)
# --- cartouche, compass and frame
def swirl(x, y, r, d, turns=1.6):
    for i, t in enumerate(np.linspace(0, turns * 2 * math.pi, 50)): rr = r * (1 - t / (turns * 2 * math.pi) * .85); (c.move_to if i == 0 else c.line_to)(x + d * math.cos(t) * rr, y + math.sin(t) * rr)
    c.stroke()
cx_, cy_ = 610, 560
c.save(); c.translate(cx_, cy_); c.scale(1, .56); c.new_path(); c.arc(0, 0, 420, 0, 6.3); c.restore(); col(.96, (.90, .825, .665)); c.fill_preserve(); col(.9); c.set_line_width(4); c.stroke()
c.save(); c.translate(cx_, cy_); c.scale(1, .545); c.arc(0, 0, 402, 0, 6.3); c.restore(); c.set_line_width(1.3); c.stroke()
for d in (-1, 1):
    c.set_line_width(4)
    for a, b, r in ((330, -215, 56), (398, -120, 40), (330, 215, 56), (398, 120, 40), (230, -262, 34), (230, 262, 34)): swirl(cx_ + d * a, cy_ + b, r, d)
text("A New & Accurate", cx_, cy_ - 118, 46, it=1, mid=.5); text("MAP of EUROPE", cx_, cy_ - 38, 84, face="IM FELL English SC", mid=.5, sp=4)
text("divided into its Empires, Kingdoms & States", cx_, cy_ + 16, 31, it=1, mid=.5); text("for the use of Generals in the Field", cx_, cy_ + 62, 31, it=1, mid=.5); text("1805", cx_, cy_ + 146, 62, mid=.5, sp=8)
kx, ky = 400, 2330
for r, w_ in ((205, 3), (190, 1.2), (128, 1.2)): c.new_path(); c.set_line_width(w_); col(.75); c.arc(kx, ky, r, 0, 6.3); c.stroke()
for k in range(32): a = k * math.pi / 16; c.set_line_width(1); c.move_to(kx + math.cos(a) * 190, ky + math.sin(a) * 190); c.line_to(kx + math.cos(a) * 205, ky + math.sin(a) * 205); c.stroke()
for ring, n, r, b in ((0, 8, 125, 20), (1, 4, 180, 30)):
    for k in range(n):
        a = k * 2 * math.pi / n + (math.pi / 8 * 0 if ring else 0) - math.pi / 2
        if ring == 0 and k % 2 == 0: continue
        for sd in (-1, 1):
            c.move_to(kx, ky); c.line_to(kx + math.cos(a) * r, ky + math.sin(a) * r); g = a + sd * math.pi / 4; c.line_to(kx + math.cos(g) * b * 1.2, ky + math.sin(g) * b * 1.2); c.close_path()
            col(.95, (.90, .82, .66) if sd < 0 else (.42, .24, .15)); c.fill_preserve(); col(.9); c.set_line_width(1.2); c.stroke()
text("N", kx, ky - 216, 56, face="IM FELL English SC", mid=.5)
# scale of leagues
text("Scale of 500 Kilometres", 400, 2660, 28, it=1, mid=.5)
for k in range(5): c.rectangle(400 - 300 + k * 120, 2676, 120, 12); col(.9 if k % 2 == 0 else 0); c.fill_preserve(); col(.9); c.set_line_width(1.5); c.stroke()
for o_, w_ in ((26, 7), (40, 1.6), (72, 1.6), (80, 3)): c.set_line_width(w_); col(.85); c.rectangle(o_, o_, W - 2 * o_, H - 2 * o_); c.stroke()
for k in range(0, (W - 112) // 56):
    if k % 2: 
        for yb in (42, H - 71): c.rectangle(56 + k * 56, yb, 56, 29); col(.55); c.fill()
for k in range(0, (H - 112) // 56):
    if k % 2:
        for xb in (42, W - 71): c.rectangle(xb, 56 + k * 56, 29, 56); col(.55); c.fill()
sf.flush(); a = im[..., :3]
# --- folds, stains and the ring of a wine glass
sh = np.ones((H, W), np.float32)
for fx in (W * .25, W * .5, W * .75): d = xx - fx + (fine - .5) * 5; sh *= 1 - .13 * np.exp(-(d / 5) ** 2) + .05 * np.exp(-((d - 9) / 6) ** 2) - .035 * np.exp(-np.abs(d) / 70)
for fy in (H * .333, H * .667): d = yy - fy + (fine - .5) * 5; sh *= 1 - .13 * np.exp(-(d / 5) ** 2) + .05 * np.exp(-((d - 9) / 6) ** 2) - .035 * np.exp(-np.abs(d) / 70)
g = np.hypot(xx - 4470, yy - 520); sh *= 1 - .17 * np.exp(-((g - 150 + (fine - .5) * 10) / 6) ** 2) * (fine * 1.3) - .035 * (g < 150)
out = a.astype(np.float32) * sh[..., None]; out[..., 0] *= np.where(sh < 1, sh, 1) ** .5
out = np.clip(out, 0, 255).astype(np.uint8)
cv2.imwrite(OUT + "map.webp", out, [cv2.IMWRITE_WEBP_QUALITY, 88]); cv2.imwrite("/tmp/geo/map.jpg", cv2.resize(out, (2016, 1680), interpolation=cv2.INTER_AREA)); cv2.imwrite("/tmp/geo/map_near.jpg", out[2000:3000, 1900:3400])
