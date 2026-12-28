"""Draws the flags the armies carry, 384 x 256, into game/art/flags. Simplified from regimental colours of the time."""
import cairocffi as c, os, math
W, H = 384, 256; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "art", "flags")
def rgb(h): return [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
def new(bg):
    s = c.ImageSurface(c.FORMAT_RGB24, W, H); x = c.Context(s); x.set_source_rgb(*rgb(bg)); x.paint(); return s, x
def rect(x, col, *r): x.set_source_rgb(*rgb(col)); x.rectangle(*r); x.fill()
def poly(x, col, pts): x.set_source_rgb(*rgb(col)); x.move_to(*pts[0]); [x.line_to(*p) for p in pts[1:]]; x.close_path(); x.fill()
def line(x, col, w, *p): x.set_source_rgb(*rgb(col)); x.set_line_width(w); x.move_to(*p[:2]); x.line_to(*p[2:]); x.stroke()
def eagle(x, cx, cy, s, col, heads=2, gold="#d9a92e"):
    x.save(); x.translate(cx, cy); x.scale(s, s); x.set_source_rgb(*rgb(col))
    for m in (-1, 1):   # wings: a shoulder, then five feathers hanging outwards
        x.move_to(0, -6); x.curve_to(m * 12, -14, m * 18, -30, m * 34, -40)
        for k, (px, py) in enumerate(((58, -34), (60, -18), (56, -2), (47, 12), (34, 22))):
            x.line_to(m * px, py); x.line_to(m * (px - 17 + k), py + 5)
        x.line_to(0, 24); x.close_path(); x.fill()
        x.move_to(0, 24); x.curve_to(m * 12, 28, m * 24, 34, m * 28, 46); x.line_to(m * 20, 44); x.line_to(m * 20, 50); x.line_to(m * 10, 44); x.line_to(m * 8, 60); x.line_to(0, 54); x.close_path(); x.fill()
    x.save(); x.scale(.75, 1.25); x.arc(0, 4, 19, 0, math.tau); x.restore(); x.fill()
    for m in ((-1, 1) if heads == 2 else (1,)):
        d = 11 if heads == 2 else 2; x.save(); x.scale(m, 1)
        x.move_to(-5, 0); x.curve_to(d * .4 - 8, -16, d - 9, -26, d - 6, -38); x.curve_to(d - 2, -47, d + 8, -47, d + 10, -39)
        x.line_to(d + 19, -34); x.line_to(d + 9, -32); x.curve_to(d + 7, -22, d * .4 + 8, -14, 9, 0); x.close_path(); x.fill(); x.restore()
    x.translate(0, -8)
    x.set_source_rgb(*rgb(gold)); x.move_to(-9, -46); x.line_to(-12, -58); x.line_to(-5, -52); x.line_to(0, -61); x.line_to(5, -52); x.line_to(12, -58); x.line_to(9, -46); x.close_path(); x.fill(); x.restore()
def save(s, n): s.write_to_png(os.path.join(OUT, n + ".png"))
s, x = new("#d8d2c4"); rect(x, "#25356f", 0, 0, 128, H); rect(x, "#b02a2e", 256, 0, 128, H); save(s, "fr")
s, x = new("#24326b")   # the union of 1801
for a in ((0, 0, W, H), (0, H, W, 0)): line(x, "#e6e0d2", 54, *a)
x.save(); [line(x, "#b02a2e", 18, *a) for a in ((0, 9, W / 2, H / 2 + 9), (W, H - 9, W / 2, H / 2 - 9), (0, H - 27 + 9, W / 2, H / 2 - 9), (W, 18, W / 2, H / 2 + 9))]; x.restore()
rect(x, "#e6e0d2", W / 2 - 42, 0, 84, H); rect(x, "#e6e0d2", 0, H / 2 - 42, W, 84); rect(x, "#b02a2e", W / 2 - 25, 0, 50, H); rect(x, "#b02a2e", 0, H / 2 - 25, W, 50); save(s, "gb")
def flames(x, cols, n=(14, 9), d=26):
    for i in range(n[0]):
        a = W / n[0]; col = cols[i % len(cols)]; poly(x, col, [(i * a, 0), ((i + 1) * a, 0), ((i + .5) * a, d)]); poly(x, col, [(i * a, H), ((i + 1) * a, H), ((i + .5) * a, H - d)])
    for i in range(n[1]):
        a = H / n[1]; col = cols[(i + 1) % len(cols)]; poly(x, col, [(0, i * a), (0, (i + 1) * a), (d, (i + .5) * a)]); poly(x, col, [(W, i * a), (W, (i + 1) * a), (W - d, (i + .5) * a)])
s, x = new("#d9ab33"); flames(x, ["#1c1b1d", "#e6e0d2", "#a92a2c"]); eagle(x, W / 2, H / 2 + 4, 1.55, "#1c1b1d", 2); save(s, "at")
s, x = new("#e4dfd2")   # white with a black iron cross pattern in the corners
for a in ((0, 0), (W, 0), (W, H), (0, H)):
    poly(x, "#232226", [a, (abs(a[0] - 74), a[1]), (W / 2, H / 2), (a[0], abs(a[1] - 74))])
x.set_source_rgb(*rgb("#e4dfd2")); x.arc(W / 2, H / 2, 82, 0, math.tau); x.fill(); x.set_source_rgb(*rgb("#d9a92e")); x.set_line_width(6); x.arc(W / 2, H / 2, 82, 0, math.tau); x.stroke(); eagle(x, W / 2, H / 2 + 6, 1.15, "#1c1b1d", 1); save(s, "pr")
s, x = new("#e4dfd2")   # white cross over green corners, orange disc
for a in ((0, 0), (W, 0), (W, H), (0, H)):
    sx = 1 if a[0] == 0 else -1; sy = 1 if a[1] == 0 else -1; poly(x, "#2e5a3c", [(a[0] + sx * 40, a[1]), (W / 2 - sx * 34, H / 2 - sy * 30), (W / 2 - sx * 30, a[1])]); poly(x, "#2e5a3c", [(a[0], a[1] + sy * 40), (W / 2 - sx * 40, H / 2 - sy * 26), (a[0], H / 2 - sy * 24)])
x.set_source_rgb(*rgb("#d98a2c")); x.arc(W / 2, H / 2, 62, 0, math.tau); x.fill(); x.set_source_rgb(*rgb("#d9b84a")); x.set_line_width(9); x.arc(W / 2, H / 2, 64, 0, math.tau); x.stroke(); eagle(x, W / 2, H / 2 + 5, .85, "#1c1b1d", 2); save(s, "ru")
s, x = new("#e6e0d2")   # the ragged cross of Burgundy
for f in (0, 1):
    a, b = ((0, 0), (W, H)) if f == 0 else ((0, H), (W, 0)); line(x, "#a92a2c", 26, *a, *b)
    L = math.hypot(W, H); d = ((b[0] - a[0]) / L, (b[1] - a[1]) / L); n = (-d[1], d[0])
    for k in range(1, 12):
        for sg in (-1, 1):
            t = (k + (.5 if sg > 0 else 0)) * L / 12; p = (a[0] + d[0] * t, a[1] + d[1] * t); q = (p[0] + n[0] * sg * 30 + d[0] * 10, p[1] + n[1] * sg * 30 + d[1] * 10); line(x, "#a92a2c", 13, *p, *q)
save(s, "es")
s, x = new("#2c5596"); rect(x, "#d9b03c", 118, 0, 50, H); rect(x, "#d9b03c", 0, H / 2 - 25, W, 50); save(s, "se")
s, x = new("#e6e2d6")   # white and blue lozenges
a, b = 64, 64
for j in range(-1, 6):
    for i in range(-3, 9): cx = i * 64 + j * 20; cy = j * 52 + 26; poly(x, "#6d9bcb", [(cx, cy - 26), (cx + 32, cy), (cx, cy + 26), (cx - 32, cy)])
save(s, "by")
# --- the smaller states of the campaign
s, x = new("#a8262b"); rect(x, "#e6e0d2", 118, 0, 44, H); rect(x, "#e6e0d2", 0, 106, W, 44); save(s, "dk")
s, x = new("#e4dfd2"); x.set_source_rgb(*rgb("#d9a92e")); x.arc(W / 2, H / 2, 62, 0, math.tau); x.fill(); poly(x, "#b02a2e", [(150, 82), (234, 82), (234, 140), (192, 182), (150, 140)]); poly(x, "#e4dfd2", [(164, 96), (220, 96), (220, 134), (192, 162), (164, 134)])
for a in ((192, 104), (192, 146), (176, 124), (192, 124), (208, 124)): rect(x, "#25356f", a[0] - 5, a[1] - 5, 10, 12)
save(s, "pt")
s, x = new("#e4dfd2"); x.set_source_rgb(*rgb("#d9a92e")); x.arc(W / 2, H / 2 + 4, 66, 0, math.tau); x.fill(); x.set_source_rgb(*rgb("#2f4d8c")); x.arc(W / 2, H / 2 + 4, 52, 0, math.tau); x.fill()
for a in ((172, 118), (212, 118), (192, 150)): poly(x, "#d9a92e", [(a[0], a[1] - 16), (a[0] + 11, a[1]), (a[0], a[1] + 14), (a[0] - 11, a[1])])
poly(x, "#d9a92e", [(150, 62), (160, 38), (176, 56), (192, 32), (208, 56), (224, 38), (234, 62)]); save(s, "na")
s, x = new("#a3232a"); x.set_source_rgb(*rgb("#e6e0d2")); x.arc(170, H / 2, 62, 0, math.tau); x.fill(); x.set_source_rgb(*rgb("#a3232a")); x.arc(190, H / 2, 50, 0, math.tau); x.fill()
poly(x, "#e6e0d2", [(262 + (26 if k % 2 == 0 else 11) * math.cos(k * math.pi / 8 + math.pi), H / 2 + (26 if k % 2 == 0 else 11) * math.sin(k * math.pi / 8 + math.pi)) for k in range(16)]); save(s, "ot")
s, x = new("#b02a2e"); rect(x, "#e6e0d2", W / 2 - 24, 48, 48, 160); rect(x, "#e6e0d2", W / 2 - 80, 104, 160, 48); save(s, "ch")
