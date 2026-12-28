"""Draws the campaign map and works out its provinces. Needs the Natural Earth files (public domain) in /tmp/geo.
python3 bake.py  ->  game/campaign/map.webp, ids.png, borders.png, grid.png, europe.json"""
import json, math, sys, numpy as np, cv2
from scipy import ndimage as nd
from scipy.spatial import cKDTree
import cairocffi as cairo
from shapely.geometry import shape, Point
from provinces import PROV, CITY
GEO = "/tmp/geo/"; OUT = "../../game/campaign/"
W_KM, H_KM = 4400, 3600; X0, Y0 = -2130, -1900           # the piece of the plane we show, km
S = 1.2; W, H = int(W_KM * S), int(H_KM * S)
# Lambert's conformal cone, as on the good maps of the time
f1, f2, f0, l0 = [math.radians(a) for a in (42, 60, 50, 13)]; R = 6371
n_ = math.log(math.cos(f1) / math.cos(f2)) / math.log(math.tan(math.pi / 4 + f2 / 2) / math.tan(math.pi / 4 + f1 / 2))
F_ = math.cos(f1) * math.tan(math.pi / 4 + f1 / 2) ** n_ / n_; r0 = R * F_ / math.tan(math.pi / 4 + f0 / 2) ** n_
def km(lon, lat):
    lat = np.radians(np.clip(lat, -30, 89)); t = n_ * (np.radians(lon) - l0); r = R * F_ / np.tan(np.pi / 4 + lat / 2) ** n_
    return r * np.sin(t) - X0, -(r0 - r * np.cos(t)) - Y0
def rings(g):
    if g["type"] == "Polygon": return [g["coordinates"]]
    return g["coordinates"] if g["type"] == "MultiPolygon" else []
def pts(ring):
    a = np.array(ring, float)[:, :2]; x, y = km(a[:, 0], a[:, 1]); return np.stack([x, y], 1)
load = lambda n: json.load(open(GEO + n + ".geojson"))["features"]
prop = lambda f, k: f["properties"].get(k) or f["properties"].get(k.lower()) or f["properties"].get(k.upper())
def fill(shapes, scale, val=1, dtype=np.uint8, out=None):
    im = np.zeros((int(H_KM * scale), int(W_KM * scale)), dtype) if out is None else out
    for g, v in shapes:
        for poly in rings(g):
            if max(c[1] for c in poly[0]) < 25 or min(c[0] for c in poly[0]) > 75 or max(c[0] for c in poly[0]) < -30: continue
            P = [np.round(pts(r) * scale * 16).astype(np.int32) for r in poly]
            cv2.fillPoly(im, P, v if v is not None else val, cv2.LINE_8, 4)
    return im
rng = np.random.default_rng(1805)
def noise(h, w, scale, octaves=4, seed=0):
    r = np.random.default_rng(seed); out = np.zeros((h, w), np.float32); a = 1; tot = 0
    for o in range(octaves):
        gh, gw = max(2, int(h / scale) + 3), max(2, int(w / scale) + 3)
        out += a * cv2.resize(r.random((gh, gw), np.float32), (w, h), interpolation=cv2.INTER_CUBIC); tot += a; a *= .5; scale = max(scale / 2, 1.01)
    return out / tot

