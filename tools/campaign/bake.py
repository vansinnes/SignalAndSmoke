"""Works out the provinces, the ground and the ports of the campaign map. Then run paint.py for the picture."""
from bake_lib import *
print("land and provinces")
L = 1.0; h, w = int(H_KM * L), int(W_KM * L)
land = fill([(f["geometry"], 1) for f in load("ne_50m_land")], L)
adm = [f for f in load("ne_10m_admin_1_states_provinces") if f["geometry"]]
cx, cy = zip(*[km(p["lon"], p["lat"]) for p in PROV]); C = np.array([cx, cy]).T; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
country = {}
for i, p in enumerate(PROV):
    for s in p["src"]: country.setdefault(s, []).append(i)
ids = np.zeros((h, w), np.uint8)                          # 0 = nobody's, otherwise province number + 1
wob = np.stack([noise(h, w, 70, 4, 5) - .5, noise(h, w, 70, 4, 6) - .5], -1) * 95
for f in adm:
    a3 = prop(f, "adm0_a3"); g = f["geometry"]
    a3 = {"PSX": "ISR", "KOS": "KOS"}.get(a3, a3)
    if a3 == "FRA" and (prop(f, "latitude") or 0) < 30: continue
    use = country.get(a3)
    if not use: continue
    m = np.zeros((h, w), np.uint8); fill([(g, 1)], L, out=m)
    ys, xs = np.nonzero(m)
    if len(ys) == 0: continue
    c = np.array([xs.mean(), ys.mean()]); U = C[use]
    if a3 == "RUS" and np.min(np.hypot(*(U - c).T)) > 330: continue
    if a3 == "TUR" and c[0] > km(35.2, 39)[0]: continue
    if a3 == "NOR" and prop(f, "latitude") > 64.8: continue
    if len(ys) < 9000 or a3 in ("FRA", "GBR", "ITA", "CHE"):
        ids[ys, xs] = use[int(np.argmin(np.hypot(*(U - c).T)))] + 1
    else:
        q = np.stack([xs, ys], 1) + wob[ys, xs]; d, k = cKDTree(U).query(q); ids[ys, xs] = np.array(use)[k] + 1
name = {p["name"]: i + 1 for i, p in enumerate(PROV)}
# Pomerania's Swedish corner, and Finnmark and the far east stay outside
ids[land == 0] = 0
known = ids > 0
near_i = nd.distance_transform_edt(~known, return_distances=True, return_indices=True)
grow = (~known) & (land == 1) & (near_i[0] < 14); ids[grow] = ids[near_i[1][0][grow], near_i[1][1][grow]]
# smooth the borders a little and drop crumbs
for i in range(1, len(PROV) + 1):
    m = ids == i; lab, k = nd.label(m)
    if k == 0: print("EMPTY", PROV[i - 1]["name"]); continue
    big = nd.sum(m, lab, range(1, k + 1))
    for q in range(1, k + 1):
        if big[q - 1] < 60: ids[lab == q] = 0
known = ids > 0; near_i = nd.distance_transform_edt(~known, return_distances=True, return_indices=True)
grow = (~known) & (land == 1) & (near_i[0] < 22); ids[grow] = ids[near_i[1][0][grow], near_i[1][1][grow]]

print("terrain")
WEIGHT = {"ALPS": 1.0, "PYRENEES": 1, "CARPATHIAN MOUNTAINS": .8, "Transylvanian Alps": 1, "Tatra Mts.": 1, "Dinaric Alps": .85, "Pindus Mts.": .85, "Balkan Mts.": .8, "APPENNINI": .7, "KJØLEN MOUNTAINS": .9, "Hardanger-vidda": .9, "S. Nevada": 1, "Cord. Cantábrica": .85, "Taurus Mts.": .9, "PONTIC MOUNTAINS": .8, "Grampian Mts.": .6, "Lesser Caucasus": 1}
mt = np.zeros((h, w), np.float32)
hill = {"Böhmerwald", "Harz", "Vosges", "Sudetes Mts.", "Erzgebirge", "Ardennes", "Jura", "Cambrian Mts.", "Sierra Morena", "Calabria"}
reg = [f for f in load("ne_10m_geography_regions_polys") if f["geometry"]]
for f in reg:
    n = prop(f, "name")
    if n in WEIGHT or n in hill:
        m = fill([(f["geometry"], 1)], L); v = WEIGHT.get(n, .45); mt = np.maximum(mt, m * v)
for lon, lat, r, v in [(3.2, 45.2, 95, .5), (-1.9, 41.9, 80, .5), (-4.2, 40.6, 70, .65), (-1.8, 54.4, 50, .4), (9.1, 42.1, 45, .7), (9.2, 40.1, 40, .5), (14.2, 37.8, 50, .5), (24.8, 35.2, 40, .7), (22.3, 37.6, 60, .7), (8.2, 48.1, 45, .45), (9.8, 50.5, 45, .4), (22.8, 42.0, 80, .75), (34.2, 44.8, 25, .6), (16.4, 39.1, 50, .55), (13.5, 42.3, 60, .75), (30.5, 39.2, 120, .5), (28.9, 37.4, 80, .6), (-7.8, 42.2, 70, .5), (-4.6, 57.3, 80, .75), (-9.6, 52.0, 40, .5)]:
    x, y = km(lon, lat); mt = np.maximum(mt, v * np.clip(1.5 - np.hypot(xx - x, yy - y) / r, 0, 1))
mt = cv2.GaussianBlur(mt, (0, 0), 14) * (land > 0)
mt += (noise(h, w, 60, 3, 9) - .5) * .5 * np.clip(mt * 3, 0, 1)
lat_ = np.linspace(66, 34, h)[:, None]
wet = noise(h, w, 130, 4, 3); fx, fy = km(28, 57)
northern = np.clip((lat_ - 54.5) / 5, 0, 1); german = np.exp(-(((xx - 1900) / 700) ** 2 + ((yy - 1700) / 330) ** 2)); belarus = np.exp(-(((xx - km(28, 53.3)[0]) / 380) ** 2 + ((yy - km(28, 53.3)[1]) / 260) ** 2)); carp = np.clip(mt * 1.2, 0, .5)
forest = wet + northern * .22 + german * .10 + belarus * .2 + carp * .35
brit = xx < km(1.8, 52)[0]; forest = np.where(brit & (yy < 2000), forest - .16, forest); forest -= np.clip((km(0, 44)[1] - yy) * -1 / 900, 0, .2)
steppe = np.clip((yy - (km(36, 50.2)[1] - (xx - 3000) * .06)) / 200, 0, 1) * (xx > km(29, 48)[0]) * (yy < km(34, 44)[1])
forest -= steppe * .5
kind = np.ones((h, w), np.uint8)                          # 1 open fields
kind[steppe > .3] = 5; kind[forest > .615] = 2; kind[mt > .30] = 3; kind[mt > .55] = 4; kind[land == 0] = 0

print("cities and ports")
G = 10; gw, gh = W_KM // G, H_KM // G
sea_frac = nd.uniform_filter((land == 0).astype(np.float32), G)[G // 2::G, G // 2::G][:gh, :gw]
gkind = np.zeros((gh, gw), np.uint8)
for j in range(gh):
    for i in range(gw):
        if sea_frac[j, i] < .5:
            b = kind[j * G:(j + 1) * G, i * G:(i + 1) * G].ravel(); b = b[b > 0]; gkind[j, i] = np.bincount(b).argmax() if len(b) else 0
gid = np.zeros((gh, gw), np.uint8)
for j in range(gh):
    for i in range(gw):
        if gkind[j, i]:
            b = ids[j * G:(j + 1) * G, i * G:(i + 1) * G].ravel(); b = b[b > 0]; gid[j, i] = np.bincount(b).argmax() if len(b) else 0
gkind[(gkind > 0) & (gid == 0)] = 255                     # land outside the game
# straits an army is ferried over: the Bosphorus and the Danish belts stay sea, small islands must be land
sealab, ns = nd.label(gkind == 0); main = np.argmax(np.bincount(sealab.ravel())[1:]) + 1
def fix(i, j, r=6):
    return [(b, a) for a in range(max(0, j - r), min(gh, j + r + 1)) for b in range(max(0, i - r), min(gw, i + r + 1))]
# open narrow waters so that every sea joins up
for a, b in [((-6.6, 35.95), (-4.6, 36.0)), ((26.0, 39.9), (30.0, 41.6)), ((26.0, 39.7), (27.4, 40.6)), ((27.4, 40.6), (28.7, 40.8)), ((28.7, 40.8), (29.2, 41.5)), ((10.8, 57.6), (12.75, 55.9)), ((12.75, 55.9), (12.6, 54.9)), ((10.9, 56.5), (10.9, 54.8)), ((1.0, 50.9), (2.2, 51.6)), ((36.2, 45.0), (36.9, 45.8)), ((14.9, 37.8), (15.7, 38.4))]:
    A = np.array(km(*a)); B = np.array(km(*b))
    for t in np.linspace(0, 1, 60):
        q = A + (B - A) * t; i, j = int(q[0] // G), int(q[1] // G)
        if 0 <= i < gw and 0 <= j < gh: gkind[j, i] = 0; gid[j, i] = 0
sealab, ns = nd.label(gkind == 0, np.ones((3, 3))); main = np.argmax(np.bincount(sealab.ravel())[1:]) + 1
out = []; taken = []
for k, p in enumerate(PROV):
    la, lo = CITY.get(p["city"], (p["lat"], p["lon"])); x, y = km(lo, la); i, j = int(x // G), int(y // G)
    cand = [(math.hypot(b + .5 - x / G, a + .5 - y / G), b, a) for b, a in fix(i, j, 9) if gid[a, b] == k + 1 and 0 < gkind[a, b] < 6]
    if p["port"]:
        c2 = [c for c in cand if (sealab[max(0, c[2] - 1):c[2] + 2, max(0, c[1] - 1):c[1] + 2] == main).any()]
        if not c2: print("no coast for", p["name"]); 
        else: cand = c2
    if not cand:
        print("NO LAND for", p["name"], p["city"]); ii, jj = np.clip(i, 1, gw - 2), np.clip(j, 1, gh - 2); gid[jj, ii] = k + 1; gkind[jj, ii] = 1
    else: _, ii, jj = min(cand)
    if gkind[jj, ii] == 4: gkind[jj, ii] = 3
    e = dict(name=p["name"], city=p["city"], owner=p["owner"], pop=p["pop"], res=p["res"], port=p["port"], cell=[int(ii), int(jj)], x=float(np.clip(x, ii * G + 1, ii * G + G - 1)), y=float(np.clip(y, jj * G + 1, jj * G + G - 1)))
    if p["port"]:
        s = [(math.hypot(b - ii, a - jj), b, a) for b, a in fix(ii, jj, 3) if sealab[a, b] == main]; e["sea"] = [int(min(s)[1]), int(min(s)[2])] if s else None
        if not s: e["port"] = 0; print("lost port", p["name"])
    m = ids == k + 1; d = nd.distance_transform_edt(np.pad(m, 1))[1:-1, 1:-1]; q = np.unravel_index(np.argmax(d), d.shape); e["mid"] = [int(q[1]), int(q[0])]; e["area"] = int(m.sum())
    e["wild"] = [round(float((kind[m] == t).mean()), 2) if m.any() else 0 for t in (1, 2, 3, 4, 5)]
    out.append(e)
for k, e in enumerate(out):
    nb = set()
    m = gid == k + 1; r = nd.binary_dilation(m, np.ones((3, 3))) & ~m; nb = {int(v) - 1 for v in np.unique(gid[r]) if v}; e["next"] = sorted(nb)
landlab, _ = nd.label((gkind > 0) & (gkind < 255), np.ones((3, 3)))
cv2.imwrite(OUT + "grid.png", np.dstack([np.minimum(landlab, 255).astype(np.uint8), gid, gkind]))   # R kind, G province, B which landmass
json.dump(dict(size=[W_KM, H_KM], cell=G, provinces=out), open(OUT + "europe.json", "w"), ensure_ascii=False, separators=(",", ":"))

print("borders")
B = .5; bh, bw = int(H_KM * B), int(W_KM * B)            # ids at full size, distances at half
nb_other = np.zeros_like(ids); dist = np.zeros((h, w), np.float32)
pid = np.pad(ids, 1, mode="edge")
edge = np.zeros((h, w), bool); other = np.zeros_like(ids)
for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
    q = pid[1 + dy:h + 1 + dy, 1 + dx:w + 1 + dx]; e_ = (q != ids) & (ids > 0) & (q > 0); edge |= e_; other[e_] = q[e_]
d, (iy, ix) = nd.distance_transform_edt(~edge, return_indices=True); other = other[iy, ix]
# the nearest edge may belong to the province on the far side: then its own id is what we want
swap = other == ids; own_at = ids[iy, ix]; other[swap] = own_at[swap]
coast = nd.distance_transform_edt(ids > 0)
cv2.imwrite(OUT + "ids.png", np.dstack([np.clip(coast * 6, 0, 255).astype(np.uint8), other, ids]))       # R id, G nearest other id, B distance to the coast
cv2.imwrite(OUT + "borders.png", cv2.GaussianBlur(np.clip(d * 6, 0, 255).astype(np.uint8), (0, 0), 1.0))
np.savez_compressed("/tmp/geo/baked.npz", land=land, ids=ids, kind=kind, mt=mt, forest=forest)
json.dump(out, open("/tmp/geo/out.json", "w"))
print(len(out), "provinces, sum of people", sum(p["pop"] for p in PROV))
