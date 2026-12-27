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
	match kind:
		"farmland": _farm(rng)
		"plains": _loose_fences(rng, rng.randi_range(5, 8), 0.15)
		"hills": _loose_fences(rng, rng.randi_range(5, 8), 0.75)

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
	# a rise for each general, so neither army starts blind
	hills.append(Vector4(rng.randf_range(-20, 20), 178, knoll, 4400))
	hills.append(Vector4(rng.randf_range(-20, 20), -178, knoll, 4400))
	for k in rng.randi_range(7, 10) if kind == "hills" else rng.randi_range(1, 4):
		var hi := rng.randf_range(7, 17) if kind == "hills" else rng.randf_range(2.5, 5.5)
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

# groves on the field: x, z, radius. Whoever stands inside is hard to see
static var woods: Array[Vector3] = []

static func wooded(p: Vector2) -> bool:
	for w in woods:
		if p.distance_squared_to(Vector2(w.x, w.y)) < w.z * w.z: return true
	return false

## Can b be seen from a? Hills and groves block the view. Smoke is checked separately, by Smoke.sight.
static func clear_view(a: Vector3, b: Vector3) -> bool:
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
	if cols.is_empty():
		return Crop.GRASS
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
