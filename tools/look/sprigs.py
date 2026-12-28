"""Leaf sprigs (oak, beech, fir) with see-through ground, and bark, as one picture of four quarters: the skin of the trees."""
import bpy, numpy as np, sys, math, cv2
sys.argv = ['x']; sys.path.insert(0, __file__.rsplit('/', 1)[0]); import surfaces as S
rng = np.random.default_rng(8)
def sprig(kind):
    V = []; F = []; C = []
    def leaf(p, d, s, col, out):
        d = d / np.linalg.norm(d); sd = np.array([-d[1], d[0], rng.normal(0, .5)]); sd /= np.linalg.norm(sd); up = np.cross(d, sd); w = out; m = len(w); b = len(V)
        for t in np.linspace(0, 1, m): V.append(p + d * s * t + up * s * .12 * math.sin(t * 3.1)); C.append(col * .85)
        for e in (-1, 1):
            for t, h in zip(np.linspace(0, 1, m), w): V.append(p + d * s * t + sd * e * h * s + up * s * (.12 * math.sin(t * 3.1) + .25 * h)); C.append(col * (1.05 if e > 0 else .95))
        for e in (0, 1):
            for i in range(m - 1): F.append((b + i, b + i + 1, b + m * (1 + e) + i + 1, b + m * (1 + e) + i))
    def twig(a, b, r):
        d = b - a; s = np.array([-d[1], d[0], 0]); s = s / (np.linalg.norm(s) + 1e-9) * r; q = len(V)
        for p, k in ((a, 1), (b, .5)): V.extend([p - s * k, p + s * k]); C.extend([np.array([.07, .05, .035])] * 2)
        F.append((q, q + 1, q + 3, q + 2))
    if kind == 'fir':
        for br in range(9):
            y = .06 + br * .095; L = .43 * (1 - br * .085)
            for e in (-1, 1):
                a = np.array([.5, y, 0]); b = a + np.array([e * L, .22 * L + .05, -.04]); twig(a, b, .004)
                for t in np.linspace(.05, 1, int(70 * L / .43)):
                    for g in (-1, 1): leaf(a + (b - a) * t + np.array([0, 0, rng.uniform(-.01, .02)]), np.array([e * .55 + rng.normal(0, .15), g * .9 + .3, rng.normal(0, .3)]), rng.uniform(.045, .07), np.array([.030, .075, .032]) * rng.uniform(.7, 1.6), [.02, .05, .05, .01])
        twig(np.array([.5, 0, 0]), np.array([.5, .97, 0]), .008)
    else:
        big = kind == 'oak'; sh = [.03, .20, .13, .27, .18, .24, .02] if big else [.02, .20, .28, .24, .13, .01]; ends = []
        for i in range(17 if big else 20):
            a0 = rng.uniform(-1.35, 1.35); L = rng.uniform(.25, .46) ; st = np.array([.5, .12 + .5 * rng.random() , 0]); en = st + np.array([math.sin(a0) * L, math.cos(a0) * L * .8, rng.uniform(-.1, .1)]); en[:2] = np.clip(en[:2], .10, .90); twig(st, en, .004); ends.append((st, en))
        twig(np.array([.5, 0, 0]), np.array([.5, .7, 0]), .008)
        for st, en in ends:
            for t in np.linspace(.15, 1, 13 if big else 15):
                g = rng.random(); base = np.array([.075, .115, .026]) * (1 - g) + np.array([.150, .180, .048]) * g if big else np.array([.075, .135, .034]) * (1 - g) + np.array([.165, .215, .060]) * g
                d = (en - st) / np.linalg.norm(en - st); a1 = rng.normal(0, 1.1); d = np.array([d[0] * math.cos(a1) - d[1] * math.sin(a1), d[0] * math.sin(a1) + d[1] * math.cos(a1), rng.normal(0, .45)]); leaf(st + (en - st) * t + np.array([0, 0, rng.uniform(-.06, .08)]), d, rng.uniform(.075, .115) if big else rng.uniform(.06, .09), base * rng.uniform(.75, 1.25), sh)
    S.add(np.array(V) * 3.0, np.array(F), np.array(C), False)
def bark():
    N = S.N; S.soil(lambda x, y: .10 * (1 - np.abs(2 * N(x, y * 1, 16, 3, 3) - 1)) ** 2 * 1 + .05 * np.abs(np.sin(x / 3 * math.pi * 13 + 3 * N(x, y, 6, 4, 3))) ** .6, (.040, .031, .024), (.155, .130, .105))
Q = []
for k in ('oak', 'beech', 'fir', 'bark'):
    S.clear(); s = bpy.context.scene; s.render.film_transparent = True; s.render.image_settings.color_mode = 'RGBA'; s.render.resolution_x = s.render.resolution_y = 512; bark() if k == 'bark' else sprig(k)
    m = S.material(False)
    for o in s.collection.objects:
        if o.type == 'MESH': o.data.materials.append(m)
    s.render.filepath = f'/tmp/bk/{k}.png'; bpy.ops.render.render(write_still=True); a = cv2.imread(f'/tmp/bk/{k}.png', -1)
    if k != 'bark': # the colour runs on under the edge, so that no dark rims show from afar
        al = a[..., 3].astype(np.float32) / 255; c = a[..., :3].astype(np.float32); n = c * al[..., None]; w = al.copy(); out = c.copy(); done = al > .5
        for r in (3, 9, 27, 81, 243): b = cv2.blur(n, (r, r)); bw = cv2.blur(w, (r, r)); g = (~done) & (bw > .002); out[g] = (b / np.maximum(bw, 1e-4)[..., None])[g]; done |= g
        a = np.dstack([out, a[..., 3]]).astype(np.uint8)
    Q.append(a)
cv2.imwrite('/tmp/bk/leaves.png', np.vstack([np.hstack(Q[:2]), np.hstack(Q[2:])]))
