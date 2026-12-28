"""Paints the picture behind the main menu. First run test/paint.tscn, which saves the scene in layers in /tmp/pt.
Here the sky, smoke and light are added, and everything is laid on again with brush strokes (strokes.c)."""
import cv2, numpy as np, ctypes, subprocess, os, sys
D = os.path.dirname(os.path.abspath(__file__)); W, H = 2560, 1440; rng = np.random.default_rng(12)
yy, xx = np.mgrid[0:H // 4, 0:W // 4].astype(np.float32); u = xx / (W / 4); v = yy / (H / 4); asp = W / H
def fbm(x, y, f, seed, oct=5):
    g = np.random.default_rng(seed); o = np.zeros_like(x); a = .5
    for k in range(oct):
        t = g.random((128, 128), np.float32); o += a * cv2.remap(t, (x * f + 40.3) % 126, (y * f + 40.7) % 126, cv2.INTER_CUBIC); f *= 2.03; a *= .5
    return o / (1 - .5 ** oct)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
mix = lambda a, b, k: a * (1 - k[..., None]) + b * k[..., None]
C = lambda *c: np.array(c, np.float32)
X = u * asp; Y = v
def cloud(sc, seed, sh=0.):
    x = X + sh; y = Y - sh * .8; w = fbm(x, y * 1.5, 2.2 * sc, seed) - .5; w2 = fbm(x + 3, y * 1.5, 2.2 * sc, seed + 1) - .5
    return fbm(x + w * .55, y * 1.7 + w2 * .55, 2.6 * sc, seed + 2, 6)
# --- sky: storm to the left, the light breaking through above the general
gx, gy = .60 * asp, .30
glow = np.exp(-(((X - gx) / .62) ** 2 + ((Y - gy) / .34) ** 2))
sky = mix(np.full((H // 4, W // 4, 3), 0, np.float32) + C(.34, .45, .56), C(.95, .80, .55), glow)
sky = mix(sky, C(.86, .68, .46), ss(.35, .60, v) * .75)
d = cloud(1., 3); lit = np.clip((d - cloud(1., 3, .035)) * 5.5 + .45, 0, 1)
cover = ss(.40, .60, d + .16 * (1 - glow) + .10 * (1 - u) - .17 * glow)
dark = mix(np.zeros_like(sky) + C(.155, .165, .19), C(.42, .34, .29), glow * .9); light = mix(np.zeros_like(sky) + C(.50, .47, .45), C(1., .90, .70), np.clip(glow * 1.3, 0, 1))
sky = mix(sky, dark * (1 - lit[..., None]) + light * lit[..., None], cover)
sky *= (1 - .45 * ss(.45, 0, u) * ss(.75, 0, v))[..., None]
big = lambda a: cv2.resize(a, (W, H), interpolation=cv2.INTER_CUBIC)
img = big(sky)
def smoke(img, seed, sc, y0, y1, amount, warm, bias):
    m = cloud(sc, seed); l = np.clip((m - cloud(sc, seed, .03 / sc)) * 5 + .5, 0, 1)
    band = ss(y0 - .16, y0 + .03, v) * (1 - ss(y1 - .05, y1 + .06, v))
    a = ss(.38, .66, m + bias) * band * amount
    c = mix(np.zeros_like(sky) + C(.40, .37, .36), C(.96, .86, .70) * warm, l); return mix(img, big(c), np.clip(big(a), 0, 1))
def lay(img, n, tint=None, k=0., grade=1.):
    a = cv2.imread(f"/tmp/pt/{n}.png", -1).astype(np.float32) / 255; c = a[..., 2::-1]; g = c.mean(2, keepdims=True)
    c = g + (c - g) * .74                              # old pigments are quieter than the game's
    c = c * C(1.02, .97, .90) * grade
    if tint is not None: c = c * (1 - k) + tint * k
    return img * (1 - a[..., 3:]) + c * a[..., 3:]
def fire(img, x, y, r):
    g = np.exp(-(((X - x * asp) / r) ** 2 + ((Y - y) / (r * .8)) ** 2)); return img + big(g)[..., None] * C(.85, .36, .08)
img = smoke(img, 20, 1.3, .44, .60, .8, 1., .03)
img = lay(img, "far", C(.62, .55, .47), .58)
img = fire(img, .335, .565, .035); img = fire(img, .30, .57, .02)
# the pillar of smoke from the burning farm
p = cloud(1.5, 31); cx = .33 - .20 * (.57 - Y); wd = .012 + .20 * np.clip(.57 - Y, 0, 1)
a = np.exp(-((u - cx) / wd) ** 2) * ss(.02, .25, Y) * (1 - ss(.55, .58, Y)) * ss(.30, .58, p + .06); img = mix(img, big(mix(np.zeros_like(sky) + C(.13, .11, .11), C(.60, .42, .28), np.clip((p - cloud(1.5, 31, .03)) * 6 + .3, 0, 1))), np.clip(big(a) * .85, 0, 1))
img = smoke(img, 41, 1.7, .52, .62, .85, 1., .05)
img = lay(img, "mid", C(.60, .52, .43), .20, .95)
for x, y in ((.44, .575), (.47, .572), (.52, .575), (.13, .60)): img = fire(img, x, y, .008)
img = smoke(img, 52, 1.5, .57, .68, .80, 1., .0)
img = lay(img, "hero", None, 0, 1.04)
img = smoke(img, 77, 1.5, .62, .73, .45 * ss(.62, .3, u), .9, .02)
img = lay(img, "fore", C(.10, .07, .05), .22, .72)
# --- light and shade over the whole: bright round the general, deep corners
L = .60 + .62 * np.exp(-(((u - .66) / .30) ** 2 + ((v - .42) / .40) ** 2)); L *= 1 - .50 * ss(.80, 1.02, v); L *= 1 - .30 * ss(.30, 0, u); L *= 1 - .22 * ss(.90, 1.0, u)
img = np.clip(img * big(L)[..., None], 0, 1.3); img = img / (1 + .16 * img) * 1.10
g = img.mean(2, keepdims=True); img = img + (1 - ss(0, .4, g)) * C(.035, .020, .006) # warm shadows, never black
src = (np.clip(img, 0, 1) * 255).astype(np.uint8).copy(); cv2.imwrite("/tmp/pt/under.jpg", src[..., ::-1])
# --- brush strokes, from broad to fine
so = "/tmp/pt/strokes.so"; subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-shared", "-fPIC", "-o", so, D + "/strokes.c", "-lm"])
lib = ctypes.CDLL(so); canvas = np.empty_like(src); canvas[:] = (92, 66, 42); relief = np.zeros((H, W), np.uint8); P_ = lambda a: a.ctypes.data_as(ctypes.c_void_p)
al = sum(cv2.imread(f"/tmp/pt/{n}.png", -1)[..., 3].astype(np.int32) for n in ("hero", "fore")); keep = cv2.GaussianBlur((al > 128).astype(np.uint8) * 255, (0, 0), 6)
sharp = cv2.convertScaleAbs(cv2.Laplacian(cv2.GaussianBlur(cv2.cvtColor(src, cv2.COLOR_RGB2GRAY), (0, 0), 1.5), cv2.CV_16S, ksize=5), alpha=.25); need = cv2.blur(sharp, (9, 9))
for k, (rad, step, thr, ln) in enumerate(((26, 15, -1, 9), (13, 8, 8, 9), (7, 4, 11, 9), (4, 3, 13, 8), (2, 2, 13, 7))):
    ref = cv2.GaussianBlur(src, (0, 0), max(rad * .45, .6)); gr = cv2.cvtColor(cv2.GaussianBlur(src, (0, 0), rad * .6 + 1.5), cv2.COLOR_RGB2GRAY).astype(np.float32)
    sx, sy = cv2.Sobel(gr, cv2.CV_32F, 1, 0), cv2.Sobel(gr, cv2.CV_32F, 0, 1); s = rad * 1.6 + 14 if rad > 4 else rad * 1.2 + 3 # smoothed structure tensor gives the direction
    a, b, c = (cv2.GaussianBlur(q, (0, 0), s) for q in (sx * sx, sx * sy, sy * sy)); th = (.5 * np.arctan2(2 * b, a - c) + np.pi / 2).astype(np.float32)
    lib.paint(P_(canvas), P_(relief), P_(ref), P_(th), P_(need), W, H, ctypes.c_float(rad), step, thr, ln, 100 + k, 1 if rad <= 4 else 0)
f = canvas.astype(np.float32); s = src.astype(np.float32); fig = (keep / 255.)[..., None]; soft = cv2.GaussianBlur(s, (0, 0), 5); f = f * .72 + s * .28; f = f * (1 - .36 * (1 - fig)) + soft * .36 * (1 - fig) # figures keep their drawing, sky and smoke are blended soft
# --- thickness of the paint, weave of the canvas, varnish
r = cv2.GaussianBlur(relief, (0, 0), .8).astype(np.float32); em = np.clip((r - np.roll(r, (2, 2), (0, 1))) * .085, -7, 7)
y, x = np.mgrid[0:H, 0:W]; weave = (np.sin(x * 2.1) * np.sin(y * .52) + np.sin(y * 2.1) * np.sin(x * .52)) * 1.4
f = f + em[..., None] + weave[..., None]; f = f * C(1.03, .995, .90) + C(3, 1, 0); out = np.clip(f, 0, 255).astype(np.uint8)
cv2.imwrite(sys.argv[1], out[..., ::-1], [cv2.IMWRITE_WEBP_QUALITY, 88]); cv2.imwrite("/tmp/pt/out.jpg", cv2.resize(out, (1600, 900), interpolation=cv2.INTER_AREA)[..., ::-1]); cv2.imwrite("/tmp/pt/near.jpg", out[250:1150, 1350:2550, ::-1])
