"""Builds every sound for the game from scratch (no recordings, no licences)."""
import numpy as np, subprocess, os
from scipy.signal import butter, sosfilt, lfilter
SR = 44100; R = np.random.default_rng(1805)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "sounds")
def T(d): return np.arange(int(d * SR)) / SR
def noise(n): return R.normal(0, 1, n)
def filt(x, lo=None, hi=None, o=2):
    if lo and hi: s = butter(o, [lo, hi], "band", fs=SR, output="sos")
    elif lo: s = butter(o, lo, "high", fs=SR, output="sos")
    else: s = butter(o, hi, "low", fs=SR, output="sos")
    return sosfilt(s, x)
def env(t, a, d): return np.clip(t / a, 0, 1) * np.exp(-np.maximum(t - a, 0) / d)
def sweep(t, f0, f1, tau): f = f1 + (f0 - f1) * np.exp(-t / tau); return np.sin(2 * np.pi * np.cumsum(f) / SR)
def echo(x, taps, hi):
    y = x.copy()
    for d, g in taps:
        k = int(d * SR); e = np.zeros_like(x); e[k:] = filt(x, hi=hi)[:-k] * g; y += e; hi = hi * .8
    return y
def save(name, x, peak=.9, loop=0):
    if loop:   # crossfade the ends so it repeats without a click
        k = int(loop * SR); f = np.linspace(0, 1, k); x[:k] = x[:k] * np.sqrt(f) + x[-k:] * np.sqrt(1 - f); x = x[:-k]
    else:
        k = min(len(x) // 4, int(.03 * SR)); x[-k:] *= np.linspace(1, 0, k)
    x = x - x.mean() if not loop else x; x = x / np.abs(x).max() * peak
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", f"{OUT}/{name}.ogg"], input=x.astype("<f4").tobytes(), check=True)
    return x
def gun(d, crack, body, thump, size, tail):
    """crack, hot gas, chest thump, then the sound rolling off the hills"""
    t = T(d); n = len(t); v = R.uniform(.9, 1.1)
    x = 1.6 * crack * filt(noise(n), lo=1800) * env(t, .0004, .0035 * size)
    x += 1.3 * body * filt(noise(n), 250, 3200 / size ** .5) * env(t, .0008, .034 * size)
    x += 1.8 * thump * sweep(t, 190 * v / size, 48 / size ** .5, .035 * size) * env(t, .001, .07 * size)
    x += .45 * filt(noise(n), hi=1300 / size ** .5) * env(t, .012, .13 * size)
    x = np.tanh(x * 1.9)
    x += tail * filt(noise(n), hi=520 / size ** .4) * env(t, .05, .36 * size) * 2.2
    return echo(x, [(.09 * R.uniform(.8, 1.2), .20), (.21 * R.uniform(.8, 1.2), .15), (.43 * R.uniform(.8, 1.2), .10)] if size < 2 else [(.28, .30), (.62, .24), (1.15, .17), (1.9, .10)], 1500 / size ** .5)
muskets = []
for i in range(6):
    m = gun(1.7, 1.7, 1.7, .30, R.uniform(.95, 1.15), .10)
    pan = T(1.7); hiss = filt(noise(len(pan)), 2500, 9000) * env(pan, .008, .02) * .16   # flint and pan a moment before
    k = int(.045 * SR); m = hiss + np.concatenate([np.zeros(k), m[:-k]])
    muskets.append(save(f"musket_{i}", m))
for i in range(3): save(f"pistol_{i}", gun(1.1, 1.6, 1.3, .22, .72, .06), .8)
for i in range(4):   # a rank firing: thirty muskets, tight at first, stragglers after
    x = np.zeros(int(2.9 * SR))
    for k in range(34):
        s = int((abs(R.normal(0, .16)) + (R.uniform(.2, .7) if k > 28 else 0)) * SR); m = muskets[R.integers(6)]
        q = R.uniform(.9, 1.12); m = np.interp(np.arange(0, len(m), q), np.arange(len(m)), m); m = m[:len(x) - s]; x[s:s + len(m)] += m * R.uniform(.3, 1)
    save(f"volley_{i}", np.tanh(x * .42) + .25 * filt(x, lo=900))
for i in range(4):
    x = gun(5.0, 2.0, 3.2, .8, R.uniform(3.6, 4.4), .34); t = T(5.0)
    x += .42 * sweep(t, 74, 34, .25) * env(t, .004, .55) + .5 * filt(noise(len(t)), hi=95) * env(t, .15, 1.2) * 1.3 + 1.1 * filt(noise(len(t)), 160, 900) * env(t, .01, .5)
    save(f"cannon_{i}", np.tanh(x * 1.15), .97)
# ---- cloth
def flaps(d, rate, snap):
    t = T(d); x = np.zeros(len(t)); p = 0
    while p < d - .3:
        k = int(p * SR); l = T(R.uniform(.09, .22)); a = R.uniform(.25, 1) ** 1.5
        b = filt(noise(len(l)), 120, R.uniform(500, 1300)) * env(l, R.uniform(.008, .03), R.uniform(.02, .055)) * a
        if R.random() < snap: b += filt(noise(len(l)), 900, 4200) * env(l, .0008, .007) * a * 1.4   # the edge cracking
        b += .22 * np.sin(2 * np.pi * R.uniform(70, 110) * l) * env(l, .01, .03) * a
        x[k:k + len(l)] += b[:len(x) - k]; p += R.exponential(1 / rate) * .6 + .4 / rate
    return x + filt(noise(len(t)), 200, 900) * .05 * (1 + np.sin(2 * np.pi * .4 * t))
save("flag_loop", flaps(9.0, 7.5, .25), .6, loop=.6)
for i in range(4):   # a big signal flag swung hard
    t = T(.85); s = np.sin(np.pi * np.clip(t / .5, 0, 1)) ** 2
    x = filt(noise(len(t)), 180, 1100) * s * .8 + np.roll(flaps(.85, 16, .7), int(.12 * SR)); save(f"flag_{i}", x, .75)
# ---- voices: a buzzing throat pushed through mouth shapes
VOW = {"a": (760, 1180, 2550, 3500), "o": (520, 880, 2450, 3300), "u": (360, 760, 2300, 3200), "e": (560, 1750, 2500, 3500), "uh": (620, 1150, 2400, 3300), "i": (320, 2150, 2900, 3600)}
def voice(d, f0, vowels, rough=.3, breath=.15, size=1.0):
    n = int(d * SR); u = np.linspace(0, 1, n); f = np.interp(u, np.linspace(0, 1, len(f0)), f0)
    wob = filt(noise(n), hi=14); wob /= np.abs(wob).max() + 1e-9; f = f * (1 + .035 * wob + .012 * np.sin(2 * np.pi * 5.6 * T(d)[:n]))
    ph = np.cumsum(f) / SR % 1.0; src = np.where(ph < .62, np.sin(np.pi * ph / .62) ** 2, 0); src = np.diff(src, prepend=0) * 60
    g = filt(noise(n), 25, 75); g /= np.abs(g).max() + 1e-9; src *= 1 + rough * 2.2 * g       # strain in the throat
    src += filt(noise(n), 800, 6000) * breath * (0.4 + (ph < .5)); y = np.zeros(n); B = 441
    keys = [np.array(VOW[v]) * size for v in vowels]; z = [np.zeros(2) for _ in range(4)]
    for b in range(0, n, B):
        q = b / n * (len(keys) - 1); i = min(int(q), len(keys) - 2) if len(keys) > 1 else 0
        F = keys[i] * (1 - (q - i)) + keys[min(i + 1, len(keys) - 1)] * (q - i); seg = src[b:b + B]
        for j, (fr, bw, gn) in enumerate(zip(F, (90, 120, 170, 260), (1, .75, .42, .22))):
            r = np.exp(-np.pi * bw / SR); w = 2 * np.pi * fr / SR
            o, z[j] = lfilter([(1 - r) * 2 * np.sin(w) + .02], [1, -2 * r * np.cos(w), r * r], seg, zi=z[j]); y[b:b + B] += o * gn
    return y
def shape(x, a, h): n = len(x); t = np.arange(n) / n; return x * np.clip(t / a, 0, 1) ** .7 * np.clip((1 - t) / h, 0, 1) ** 1.3
for i in range(9):
    p = R.uniform(150, 215); d = R.uniform(.55, 1.25); hi = p * R.uniform(1.6, 2.3)
    path = [["a", "a", "uh"], ["e", "a", "a"], ["o", "a", "uh"]][i % 3]
    save(f"cry_{i}", shape(np.tanh(voice(d, [p * 1.2, hi, hi * .94, p * 1.25, p * .8], path, R.uniform(.35, .75), .22, R.uniform(.95, 1.08)) * 1.6), .05, .45), .85)
for i in range(6):
    p = R.uniform(115, 160); d = R.uniform(.20, .38)
    x = shape(voice(d, [p * 1.35, p * 1.1, p * .75], ["uh", "u"], .5, .35), .04, .6); t = T(d)[:len(x)]
    save(f"grunt_{i}", x / np.abs(x).max() + .7 * filt(noise(len(x)), hi=260) * env(t, .001, .03), .8)
for i in range(8):
    p = R.uniform(105, 150); d = R.uniform(1.3, 2.6)
    path = [["u", "o", "a", "u"], ["o", "uh", "o"], ["uh", "a", "o", "u"], ["e", "uh", "u"]][i % 4]
    save(f"moan_{i}", shape(voice(d, [p, p * 1.3, p * 1.12, p * 1.22, p * .8], path, .22, .32, R.uniform(.96, 1.06)), .22, .5), .7)
for i in range(3):   # forty men cheering
    x = np.zeros(int(2.6 * SR))
    for k in range(40):
        p = R.uniform(125, 235); d = R.uniform(1.2, 1.9); v = shape(voice(d, [p, p * 1.5, p * 1.6, p * 1.1], ["u", "a", "a", "uh"], .3, .2, R.uniform(.92, 1.12)), .08, .35)
        s = int(abs(R.normal(0, .14)) * SR + R.uniform(0, .05) * SR); v = v[:len(x) - s]; x[s:s + len(v)] += v / np.abs(v).max() * R.uniform(.3, 1)
    save(f"cheer_{i}", echo(np.tanh(x * .16), [(.05, .3), (.12, .2)], 2500), .85)
# ---- the rest
for i in range(4):
    t = T(.16); save(f"hoof_{i}", sweep(t, R.uniform(190, 260), 75, .02) * env(t, .001, .022) + .5 * filt(noise(len(t)), 300, 1800) * env(t, .001, .012) + .3 * filt(noise(len(t)), hi=500) * env(t, .02, .03), .7)
for i in range(4):
    t = T(.7); f = R.uniform(1700, 2600); x = sum(np.sin(2 * np.pi * f * q * t + R.uniform(0, 6)) * np.exp(-t / (.16 / q ** .6)) / q ** .5 for q in (1, 1.51, 2.27, 2.93, 3.77, 4.6))
    save(f"steel_{i}", x * .25 + filt(noise(len(t)), lo=3500) * env(t, .0005, .012), .6)
for i in range(3):
    t = T(.55); x = np.zeros(len(t))
    for k, s in enumerate((0, .075, .15, .225, .30)):
        q = T(.22); b = filt(noise(len(q)), 900, 6500) * env(q, .0008, .035) + .9 * sweep(q, 330, 190, .01) * env(q, .0008, .04); j = int(s * SR); b = b[:len(x) - j]; x[j:j + len(b)] += b * (.55 + .11 * k)
    save(f"drum_{i}", x, .7)
for i in range(3):
    t = T(.9); save(f"dirt_{i}", .6 * sweep(t, 120, 45, .04) * env(t, .001, .09) + filt(noise(len(t)), hi=700) * env(t, .003, .12) + .35 * filt(noise(len(t)), 1200, 5000) * env(t, .05, .16), .85)
for i in range(2):   # a frightened horse
    d = 1.3; t = T(d); p = np.array([520, 980, 860, 700, 420]) * R.uniform(.9, 1.1); f = np.interp(t / d, np.linspace(0, 1, 5), p) * (1 + .09 * np.sin(2 * np.pi * 12.5 * t))
    x = np.sin(2 * np.pi * np.cumsum(f) / SR); x = np.sign(x) * np.abs(x) ** .5 + .5 * filt(noise(len(t)), 900, 4000); save(f"horse_{i}", shape(filt(x, 500, 3800) * (1 + .5 * np.sin(2 * np.pi * 12.5 * t)), .1, .5), .6)
t = T(13); g = filt(noise(len(t)), hi=.35, o=1); g = (g - g.min()) / np.ptp(g); save("wind_loop", filt(noise(len(t)), 90, 620) * (.25 + .75 * g), .5, loop=1.0)
