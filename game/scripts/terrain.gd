class_name Terrain
## Makes a new battlefield for every battle: hills, road, fields and fences.
## The height map is shared by the simulation and the visible ground.

const N := 201
const STEP := 4.0
const HALF := 400.0
const KINDS := ["plains", "hills", "farmland"]
const TITLES := {plains = "Grass plains", hills = "Hill country", farmland = "Farmland", classic = "The old field"}
const PANEL := 3.0          # metres of fence in one piece
enum Crop {GRASS, PLOUGH, WHEAT, STUBBLE}
static var kind := "plains"
static var want := ""       # set this before the battle loads to choose the kind of country
static var want_seed := 0   # and this to get the same field again
static var field_seed := 0
## What the campaign knows about the place: leafy 0 to 2, steep 1 or more, snow 0 or 1, dry 0 to 1.
static var place := {}
static var here := {}           # the same for the field that is standing now
static var H := PackedFloat32Array()
static var noise: FastNoiseLite
static var amp := 3.0
static var hills: Array[Vector4] = []   # x, z, height, width squared
static var road := Vector4(26, 0.011, 0, 12)   # how far it swings, how often, phase, offset
# fences: straight runs made of panels that can be smashed one by one
static var FA := PackedVector2Array()   # where each run starts
static var FD := PackedVector2Array()   # which way it goes
static var FL := PackedFloat32Array()   # length
static var FS := PackedByteArray()      # 1 = stone
static var FP: Array[PackedByteArray] = []   # panels, 1 = standing
static var FG := PackedInt32Array()     # which run is near each square of the map, 0 = none
# fields: columns with their own row borders, all turned by the same angle
static var turn := 0.0
static var cols := PackedFloat32Array()
static var rows: Array[PackedFloat32Array] = []
static var crops: Array[PackedByteArray] = []

static func raw(x: float, z: float) -> float:
	var h := noise.get_noise_2d(x, z) * amp
	for k in hills:
		var d := (x - k.x) * (x - k.x) + (z - k.y) * (z - k.y)
		if d < k.w * 7.0: h += k.z * (exp(-d / k.w) - 0.0009)
	var far := maxf(absf(x), absf(z)) - 420.0
	if far > 0.0:
		h += minf(far * 0.05, 45.0) * (0.5 + noise.get_noise_2d(x * 0.25, z * 0.25) * 1.6)
	return h

static func build() -> void:
	kind = want if want != "" else KINDS.pick_random()
	field_seed = want_seed if want_seed != 0 else (1805 if kind == "classic" else randi() % 1000000 + 1)
	want = ""
	want_seed = 0
	here = place
	place = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = field_seed
	noise = FastNoiseLite.new()
	noise.frequency = 0.008
	noise.fractal_octaves = 2
	for attempt in 60:
		noise.seed = field_seed + attempt
		_shape(rng)
		if _fair(): break
	H.resize(N * N)
	for j in N:
		for i in N:
			H[j * N + i] = raw(-HALF + i * STEP, -HALF + j * STEP)
	FA.clear(); FD.clear(); FL.clear(); FS.clear(); FP.clear()
	FG.resize(N * N)
	FG.fill(0)
	cols.clear(); rows.clear(); crops.clear()
	woods.clear(); houses.clear(); yards.clear()
	match kind:
		"farmland": _farm(rng)
		"plains": _loose_fences(rng, rng.randi_range(5, 8), 0.15)
		"hills": _loose_fences(rng, rng.randi_range(5, 8), 0.75)
	if kind == "farmland": _farmsteads(rng)
	if kind != "classic": _groves(rng)

static func _shape(rng: RandomNumberGenerator) -> void:
	hills.clear()
	if kind == "classic":
		amp = 3.0
		hills.assign([Vector4(0, 175, 11, 4200), Vector4(15, -180, 11, 4200), Vector4(-165, 15, 8, 3800), Vector4(185, -25, 7, 3300)])
		road = Vector4(26, 0.011, 0, 12)
		return
	road = Vector4(rng.randf_range(15, 45), rng.randf_range(0.007, 0.014), rng.randf() * TAU, rng.randf_range(-70, 70))
	var knoll: float = {plains = 6.0, hills = 13.0, farmland = 7.0}[kind]
	amp = {plains = 2.0, hills = 5.5, farmland = 2.4}[kind]
	amp *= here.get("steep", 1.0)
	# a rise for each general, so neither army starts blind
	hills.append(Vector4(rng.randf_range(-20, 20), 178, knoll, 4400))
	hills.append(Vector4(rng.randf_range(-20, 20), -178, knoll, 4400))
	for k in rng.randi_range(7, 10) if kind == "hills" else rng.randi_range(1, 4):
		var hi: float = rng.randf_range(7, 17) * here.get("steep", 1.0) if kind == "hills" else rng.randf_range(2.5, 5.5)
		hills.append(Vector4(rng.randf_range(-300, 300), rng.randf_range(-230, 230), hi, rng.randf_range(2600, 6000) if kind == "hills" else rng.randf_range(4000, 9000)))

## Both signal posts must see all their units where the armies start.
static func _fair() -> bool:
	if kind == "classic":
		return true
	for z: float in [1.0, -1.0]:
		var a := Vector3(8, raw(8, 172 * z) + 7.4, 172 * z)
		for u: Vector2 in [Vector2(-84, 105), Vector2(-42, 105), Vector2(0, 105), Vector2(42, 105), Vector2(84, 105), Vector2(-150, 125), Vector2(150, 125), Vector2(-55, 185), Vector2(60, 185)]:
			var b := Vector3(u.x, raw(u.x, u.y * z) + 4.4, u.y * z)
			for k in range(1, 12):
				var p := a.lerp(b, k / 12.0)
				if raw(p.x, p.z) > p.y: return false
	return true

static func road_x(z: float) -> float:
	return road.x * sin(z * road.y + road.z) + road.w

# ---------------------------------------------------------------- fields and fences

static func _farm(rng: RandomNumberGenerator) -> void:
	turn = rng.randf_range(-0.28, 0.28)
	var u := -345.0
	while u < 345.0 and cols.size() < 11:
		cols.append(u)
		var r := PackedFloat32Array()
		var c := PackedByteArray()
		var v := -345.0 + rng.randf_range(-25, 25)
		while v < 345.0 and r.size() < 11:
			r.append(v)
			c.append([Crop.GRASS, Crop.PLOUGH, Crop.WHEAT, Crop.WHEAT, Crop.STUBBLE, Crop.GRASS][rng.randi() % 6])
			v += rng.randf_range(62, 105)
		r.append(v)
		rows.append(r)
		crops.append(c)
		u += rng.randf_range(80, 125)
	cols.append(u)
	for c in rows.size():
		for r in rows[c]:
			if rng.randf() < 0.52: _fence_uv(rng, Vector2(cols[c], r), Vector2(cols[c + 1], r))
		if c > 0:
			for r in rows[c].size() - 1:
				if rng.randf() < 0.36: _fence_uv(rng, Vector2(cols[c], rows[c][r]), Vector2(cols[c], rows[c][r + 1]))

static func _fence_uv(rng: RandomNumberGenerator, a: Vector2, b: Vector2) -> void:
	a = a.rotated(turn)
	b = b.rotated(turn)
	if maxf(absf(a.x), absf(b.x)) < 340.0 and maxf(absf(a.y), absf(b.y)) < 310.0:
		_fence(rng, a, b, rng.randf() < 0.35, true)

static func _loose_fences(rng: RandomNumberGenerator, count: int, stone: float) -> void:
	for k in count:
		# most run across the field, where they are worth fighting over
		var m := Vector2(rng.randf_range(-190, 190), rng.randf_range(-115, 115))
		var d := Vector2.from_angle(rng.randf_range(-0.35, 0.35) + (PI * 0.5 if rng.randf() < 0.2 else 0.0)) * rng.randf_range(22, 45)
		_fence(rng, m - d, m + d, rng.randf() < stone, false)

static func _fence(rng: RandomNumberGenerator, a: Vector2, b: Vector2, stone: bool, gate: bool) -> void:
	var l := a.distance_to(b)
	var n := int(l / PANEL)
	if n < 4:
		return
	var d := (b - a) / l
	a += d * (l - n * PANEL) * 0.5
	var up := PackedByteArray()
	up.resize(n)
	up.fill(1)
	if gate:
		var g := rng.randi_range(1, n - 3)
		up[g] = 0
		up[g + 1] = 0
	for i in n:
		var p := a + d * (i + 0.5) * PANEL
		if rng.randf() < 0.03 or absf(p.x - road_x(p.y)) < 6.0 or absf(p.y) > 160.0 and absf(p.x - 8.0) < 9.0: up[i] = 0
	FA.append(a); FD.append(d); FL.append(n * PANEL); FS.append(1 if stone else 0); FP.append(up)
	var side := d.orthogonal()
	for k in range(0, int(n * PANEL) + 1):
		for o: float in [-2.0, 0.0, 2.0]:
			var q := cell(a + d * k + side * o)
			if FG[q] == 0: FG[q] = FA.size()

# ---------------------------------------------------------------- groves and farmsteads

# groves on the field: x, z, radius. Whoever stands inside is hard to see
static var woods: Array[Vector3] = []
# buildings and haystacks on the field, as round things you can't walk or see through: x, z, radius, height
static var houses: Array[Vector4] = []
static var yards: Array[Vector3] = []     # the trodden ground of each farmstead: x, z, radius
const HOUSE := Vector2(6.9, 6.5)          # radius and height of the farmhouse model
const STACK := Vector2(2.3, 3.6)
## Where the armies stand when nobody moves them, for the side at +z. Groves and farms leave these places alone.
const POST := Vector2(8, 172)
const STARTS: Array[Vector2] = [Vector2(-84, 105), Vector2(-42, 105), Vector2(0, 105), Vector2(42, 105), Vector2(84, 105), Vector2(-150, 125), Vector2(150, 125), Vector2(-24, 152), Vector2(24, 152), Vector2(-55, 185), Vector2(55, 185), Vector2(-60, 185), Vector2(60, 185)]

## Some between the armies, and as many on your half as on his.
static func _groves(rng: RandomNumberGenerator) -> void:
	var leafy: int = here.get("leafy", 0)
	var each := (2 if kind == "hills" else 1) + (1 if leafy > 1 else 0)
	var middle := rng.randi_range(1 if kind == "farmland" else 0, {plains = 2, hills = 2, farmland = 3}[kind]) + mini(leafy, 1)
	if leafy < 0:   # the steppe
		each = 0
		middle = 0
	for k in middle:
		_try_places(rng, rng.randf_range(17, 27), 24.0, func(r: float) -> Vector2:
			# spread over the front, and not all on one side of the centre line
			var m := (k - (middle - 1) * 0.5) * 130.0
			return Vector2(m + rng.randf_range(-110, 110), rng.randf_range(8, 48) * (1.0 if k % 2 == 0 else -1.0) if middle > 1 else rng.randf_range(-15, 15)).clamp(Vector2(-280 + r, -60), Vector2(280 - r, 60)), true)
	for k in each:
		var size := rng.randf_range(23, 33)
		var fore := rng.randf() < 0.6     # beside the army, or far back
		for z: float in ([1.0, -1.0] if rng.randf() < 0.5 else [-1.0, 1.0]):
			_try_places(rng, size + rng.randf_range(-1, 1), 24.0, func(r: float) -> Vector2:
				return Vector2(rng.randf_range(-280 + r, 280 - r), (rng.randf_range(62, 175) if fore else rng.randf_range(120, 292 - r)) * z), true)
	for w in woods: _clear_fences(Vector2(w.x, w.y), w.z + 2.0)

## One farm in the middle, or one on each half.
static func _farmsteads(rng: RandomNumberGenerator) -> void:
	var two := rng.randf() < 0.6
	for z: float in ([1.0, -1.0] if two else [0.0]):
		_try_places(rng, 17.0, 14.0, func(_r: float) -> Vector2:
			return Vector2(rng.randf_range(-215, 215), rng.randf_range(35, 200) * z if two else rng.randf_range(-45, 45)), false)
	for y in yards: _clear_fences(Vector2(y.x, y.y), y.z)

## Look for a free place, and make the thing smaller if there is none.
static func _try_places(rng: RandomNumberGenerator, r: float, room: float, pick: Callable, grove: bool) -> void:
	for attempt in 400:
		if grove and attempt % 80 == 79: r = maxf(r - 2.5, 16.0)
		var p: Vector2 = pick.call(r)
		if not _is_free(p, r, room):
			continue
		if grove:
			woods.append(Vector3(p.x, p.y, r))
			if _posts_see(): return
			woods.pop_back()
		else:
			var had := houses.size()
			_farmstead(rng, p)
			if _posts_see():
				yards.append(Vector3(p.x, p.y, r))
				return
			houses.resize(had)

static func _farmstead(rng: RandomNumberGenerator, p: Vector2) -> void:
	var a := rng.randf() * TAU
	var d := Vector2.from_angle(a)
	var s := rng.randf_range(0.7, 0.8)
	houses.append(Vector4(p.x - d.x * 6.5, p.y - d.y * 6.5, HOUSE.x, HOUSE.y))
	houses.append(Vector4(p.x + d.x * 9.5, p.y + d.y * 9.5, HOUSE.x * s, HOUSE.y * s))
	for k: float in [1.0, -1.0]:
		s = rng.randf_range(0.85, 1.05)
		var q := p + d.rotated(PI * 0.5 * k + rng.randf_range(-0.2, 0.2)) * rng.randf_range(11.5, 14.0)
		houses.append(Vector4(q.x, q.y, STACK.x * s, STACK.y * s))

static func _is_free(p: Vector2, r: float, room: float) -> bool:
	for z: float in [1.0, -1.0]:
		if p.distance_to(Vector2(POST.x, POST.y * z)) < r + 46.0: return false
		for s in STARTS:
			if p.distance_to(Vector2(s.x, s.y * z)) < r + 22.0: return false
	var y := p.y - r - 8.0
	while y < p.y + r + 8.0:
		if p.distance_to(Vector2(road_x(y), y)) < r + 6.0: return false
		y += 4.0
	for o: Vector3 in woods + yards:
		if p.distance_to(Vector2(o.x, o.y)) < r + o.z + room: return false
	return true

## Can both signal posts see the flags of all their units where the armies start?
static func _posts_see() -> bool:
	for z: float in [1.0, -1.0]:
		var top := v3(Vector2(POST.x, POST.y * z), 7.4)
		for s in STARTS:
			if in_trees(top, v3(Vector2(s.x, s.y * z), 4.4)) > Config.GROVE_VIEW * 0.6 or behind_house(top, v3(Vector2(s.x, s.y * z), 4.4)): return false
	return true

static func _clear_fences(c: Vector2, r: float) -> void:
	for f in FA.size():
		for k in FP[f].size():
			if (FA[f] + FD[f] * (k + 0.5) * PANEL).distance_to(c) < r + PANEL * 0.5: FP[f][k] = 0

static func wooded(p: Vector2) -> bool:
	for w in woods:
		if p.distance_squared_to(Vector2(w.x, w.y)) < w.z * w.z: return true
	return false

## Between which parts of the line from a to b, 0 to 1, it is inside a circle. (1, 0) if it never is.
static func _chord(a: Vector2, d: Vector2, c: Vector2, r: float) -> Vector2:
	var m := a - c
	var dd := d.length_squared()
	var b := m.dot(d)
	var q := b * b - dd * (m.length_squared() - r * r)
	if q <= 0.0 or dd < 0.01:
		return Vector2(1, 0)
	q = sqrt(q)
	return Vector2(maxf((-b - q) / dd, 0.0), minf((-b + q) / dd, 1.0))

## How many metres of the line from a to b go through trees, below the tops.
static func in_trees(a: Vector3, b: Vector3) -> float:
	var sum := 0.0
	var a2 := Vector2(a.x, a.z)
	var d := Vector2(b.x, b.z) - a2
	for w in woods:
		var t := _chord(a2, d, Vector2(w.x, w.y), w.z)
		if t.x >= t.y:
			continue
		# height over the tree tops at both ends and in the middle, straight lines between
		var over := PackedFloat32Array()
		for k: float in [t.x, (t.x + t.y) * 0.5, t.y]:
			var p := a.lerp(b, k)
			over.append(p.y - at(p.x, p.z) - Config.TREE_TOP)
		var low := 0.0
		for k in 2:
			var u := minf(over[k], over[k + 1])
			var v := maxf(over[k], over[k + 1])
			low += 1.0 if v <= 0.0 else (0.0 if u >= 0.0 else -u / (v - u))
		sum += low * 0.5 * (t.y - t.x) * d.length()
	return sum

## Does a house stand between a and b?
static func behind_house(a: Vector3, b: Vector3) -> bool:
	var a2 := Vector2(a.x, a.z)
	var d := Vector2(b.x, b.z) - a2
	for h in houses:
		var t := _chord(a2, d, Vector2(h.x, h.y), h.z * 0.8)
		if t.x < t.y:
			var p := a.lerp(b, (t.x + t.y) * 0.5)
			if p.y < at(h.x, h.y) + h.w * 0.85: return true
	return false

## Nobody walks through a wall: the nearest place outside the houses.
static func outside(p: Vector2) -> Vector2:
	for h in houses:
		var d := p - Vector2(h.x, h.y)
		var l := d.length_squared()
		if l < h.z * h.z: return Vector2(h.x, h.y) + (d / sqrt(l) if l > 0.0001 else Vector2.RIGHT) * h.z
	return p

static func house_near(p: Vector2, r: float) -> bool:
	for h in houses:
		if p.distance_squared_to(Vector2(h.x, h.y)) < (r + h.z) * (r + h.z): return true
	return false

## Does a ball at c hit a house?
static func hits_house(c: Vector3) -> bool:
	for h in houses:
		if Vector2(c.x - h.x, c.z - h.y).length_squared() < h.z * h.z * 0.8 and c.y < at(h.x, h.y) + h.w: return true
	return false

## Can b be seen from a? Hills and groves block the view. Smoke is checked separately, by Smoke.sight.
static func clear_view(a: Vector3, b: Vector3) -> bool:
	if in_trees(a, b) > Config.GROVE_VIEW or behind_house(a, b): return false
	var steps := maxi(2, int(a.distance_to(b) / 6.0))
	for k in range(1, steps):
		var p := a.lerp(b, float(k) / steps)
		if p.y < at(p.x, p.z): return false
	return true

## How much the ground rises per metre when you go from p in direction dir. Negative is downhill.
static func slope(p: Vector2, dir: Vector2) -> float:
	return (at(p.x + dir.x * 6.0, p.y + dir.y * 6.0) - at(p.x - dir.x * 2.0, p.y - dir.y * 2.0)) / 8.0

static func cell(p: Vector2) -> int:
	return int(clampf((p.y + HALF) / STEP, 0.0, N - 1.01)) * N + int(clampf((p.x + HALF) / STEP, 0.0, N - 1.01))

## Seconds until someone at p moving at v reaches run f, or -1 if he won't cross a standing panel.
static func time_to_cross(f: int, p: Vector2, v: Vector2) -> float:
	var d := FD[f]
	var vn := v.cross(d)
	if absf(vn) < 0.05:
		return -1.0
	var t := (FA[f] - p).cross(d) / vn
	if t < 0.0:
		return -1.0
	var along := (p + v * t - FA[f]).dot(d)
	if along < 0.0 or along >= FL[f] or FP[f][int(along / PANEL)] == 0:
		return -1.0
	return t

## The panel a cannon or a ball going from p to q runs into: [run, panel] or nothing.
static func panel_between(p: Vector2, q: Vector2) -> Array:
	for at_cell: int in [cell(q), cell(p)]:
		var f := FG[at_cell] - 1
		if f >= 0:
			var t := time_to_cross(f, p, q - p)
			if t >= 0.0 and t <= 1.0:
				return [f, int((p + (q - p) * t - FA[f]).dot(FD[f]) / PANEL)]
	return []

## Share of a line's front with a fence right before it. Stone counts full, rails less.
static func cover(at: Vector2, f: Vector2, hw: float) -> float:
	var best := 0.0
	for i in FA.size():
		var n := FD[i].orthogonal()
		if n.dot(f) < 0.0: n = -n
		var ahead := (FA[i] - at).dot(n)
		if n.dot(f) > 0.9 and ahead > -0.3 and ahead < 2.4:
			best = maxf(best, _along(i, (at - FA[i]).dot(FD[i]), hw) * (1.0 if FS[i] == 1 else 0.75))
	return best

static func _along(i: int, t: float, hw: float) -> float:
	var up := 0
	var all := 0
	var k := t - hw + 1.0
	while k < t + hw:
		all += 1
		if k >= 0.0 and k < FL[i] and FP[i][int(k / PANEL)] == 1: up += 1
		k += PANEL * 0.7
	return float(up) / maxi(all, 1)

## The best place behind a fence near a spot, for a line that wants to face f. Empty if there is none.
static func cover_spot(at: Vector2, f: Vector2, hw: float, reach := 10.0) -> Dictionary:
	var out := {}
	var bs := 1e9
	for i in FA.size():
		var d := FD[i]
		var n := d.orthogonal()
		if n.dot(f) < 0.0: n = -n
		var ahead := (FA[i] - at).dot(n)
		if n.dot(f) < 0.82 or absf(ahead) > reach + 1.0:
			continue
		var t := (at - FA[i]).dot(d)
		for slide: float in [0.0, -4.0, 4.0, -8.0, 8.0]:
			var share := _along(i, t + slide, hw)
			var p := at + n * (ahead - 0.95) + d * slide
			if share < 0.6 or p.distance_to(at) > reach + 1.0:
				continue
			var s := absf(ahead) + absf(slide) * 0.6 - share * 8.0 - FS[i] * 2.0
			if s < bs:
				bs = s
				out = {at = p, face = n, stone = FS[i] == 1}
	return out

## How far through a jump something moving this fast is, 0 to 1, or -1 when no fence is near.
static func jump(p: Vector2, v: Vector2) -> float:
	var sp := v.length()
	if sp < 0.8:
		return -1.0
	var r := minf(sp * 0.35, 2.8)
	var d := v / sp
	var start := p - d * r
	for k: float in [0.0, 1.0, -1.0]:
		var f := FG[cell(p + d * r * k)] - 1
		if f >= 0:
			var t := time_to_cross(f, start, d)
			if t >= 0.0 and t <= r * 2.0:
				return 1.0 - t / (r * 2.0)
	return -1.0

static func crop(p: Vector2) -> int:
	if cols.is_empty() or wooded(p):
		return Crop.GRASS
	for y in yards:
		if p.distance_squared_to(Vector2(y.x, y.y)) < y.z * y.z: return Crop.GRASS
	var q := p.rotated(-turn)
	for c in rows.size():
		if q.x >= cols[c] and q.x < cols[c + 1]:
			for r in crops[c].size():
				if q.y >= rows[c][r] and q.y < rows[c][r + 1]: return crops[c][r]
	return Crop.GRASS

## The fields as a tiny picture for the ground shader: one column of border positions and crops per strip.
static func field_map() -> ImageTexture:
	var im := Image.create_empty(13, 13, false, Image.FORMAT_RGF)
	im.fill(Color(9999, 0, 0))
	for c in rows.size():
		for r in rows[c].size():
			im.set_pixel(c, r, Color(rows[c][r], crops[c][r] if r < crops[c].size() else 0, 0))
	for c in cols.size(): im.set_pixel(c, 12, Color(cols[c], 0, 0))
	return ImageTexture.create_from_image(im)

static func at(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / STEP, 0.0, N - 1.001)
	var fz := clampf((z + HALF) / STEP, 0.0, N - 1.001)
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var k := j * N + i
	return lerpf(lerpf(H[k], H[k + 1], fx), lerpf(H[k + N], H[k + N + 1], fx), fz)

static func v3(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, at(p.x, p.y) + up, p.y)

## Where does a ray hit the ground? Returns Vector3.INF if it never does.
static func raycast(o: Vector3, d: Vector3, maxd := 600.0) -> Vector3:
	var t := 1.0
	while t < maxd:
		var p := o + d * t
		if p.y < at(p.x, p.z):
			return p
		t += maxf(0.5, (p.y - at(p.x, p.z)) * 0.5)
	return Vector3.INF

static func make_mesh() -> ArrayMesh:
	var ax := PackedFloat32Array([-1700, -1300, -1000, -800, -660, -560, -500, -450, -425])
	for i in N:
		ax.append(-HALF + i * STEP)
	for v: float in [425, 450, 500, 560, 660, 800, 1000, 1300, 1700]:
		ax.append(v)
	var m := ax.size()
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in m:
		for i in m:
			var x := ax[i]
			var z := ax[j]
			vs.append(Vector3(x, raw(x, z), z))
	for j in m:
		for i in m:
			var w := vs[j * m + maxi(i - 1, 0)]
			var e := vs[j * m + mini(i + 1, m - 1)]
			var n := vs[maxi(j - 1, 0) * m + i]
			var o := vs[mini(j + 1, m - 1) * m + i]
			ns.append(Vector3(-(e.y - w.y) / (e.x - w.x), 1.0, -(o.y - n.y) / (o.z - n.z)).normalized())
	for j in m - 1:
		for i in m - 1:
			var a := j * m + i
			ix.append_array(PackedInt32Array([a, a + 1, a + m, a + 1, a + m + 1, a + m]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
