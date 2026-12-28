class_name Trees
## Grows the trees: a trunk with boughs, and sprigs of leaves on them. 0 oak, 1 beech, 2 fir. Four detail levels, close to far.

static var grown := {}
static var skin: ImageTexture

static func material() -> ShaderMaterial:
	if skin == null: skin = Look.picture("leaves", true)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/leaves.gdshader")
	m.set_shader_parameter("tex", skin)
	m.set_shader_parameter("snow", float(Terrain.here.get("snow", 0.0)))
	return m

static func lods(kind: int) -> Array:
	if not grown.has(kind): grown[kind] = range(4).map(func(l: int) -> ArrayMesh: return _grow(kind, l))
	return grown[kind]

static func _grow(kind: int, lod: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 40 + kind
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sprigs: Array = []   # [foot, way, size]
	if kind == 2:
		var high := 9.5
		_limb(st, [Vector3.ZERO, Vector3(0.05, high * 0.5, 0), Vector3(0, high, 0)], 0.20, 0.03, [7, 5, 4, 3][lod])
		var y := 1.3
		while y < high - 0.3:
			var k := 1.0 - (y - 1.0) / (high - 0.7)
			var reach := 0.55 + 2.2 * pow(k, 0.85)
			var many := int(5 + 6 * k)
			for i in many:
				var a := TAU * i / many + y * 2.3 + r.randf() * 0.5
				sprigs.append([Vector3(cos(a) * 0.08, y + r.randf_range(-0.12, 0.12), sin(a) * 0.08), Vector3(cos(a), -0.28 - 0.18 * k, sin(a)).normalized(), reach * r.randf_range(0.85, 1.12)])
			y += 0.34 + 0.24 * k
		sprigs.append([Vector3(0, high - 0.9, 0), Vector3(0.02, 1, 0), 1.1])
	else:
		var stem := 2.0 if kind == 0 else 2.5
		var mid := Vector3(0, stem + 2.9, 0)
		var wide := Vector3(3.3, 2.6, 3.3) if kind == 0 else Vector3(2.7, 3.2, 2.7)
		_limb(st, [Vector3.ZERO, Vector3(0.10, stem * 0.6, 0.05), Vector3(-0.08, stem + 1.0, 0.06), Vector3(0.1, stem + 3.4, -0.1)], 0.34 if kind == 0 else 0.26, 0.06, [8, 6, 4, 3][lod])
		# the crown is a handful of lobes, each at the end of a bough
		for i in 11:
			var a := TAU * i * 0.382 * 1.618 + r.randf() * 0.4
			var up := -0.45 + 1.35 * float(i) / 10.0
			var flat := sqrt(maxf(0.05, 1.0 - up * up)) if up < 1.0 else 0.2
			var c := mid + Vector3(cos(a) * flat * wide.x * 0.68, up * wide.y * 0.72, sin(a) * flat * wide.z * 0.68)
			var from := Vector3(0, stem * 0.85 + 1.9 * (up + 0.45) / 1.35, 0)
			if lod < 3: _limb(st, [from, from.lerp(c, 0.5) + Vector3(0, -0.25, 0), c], 0.11, 0.02, [5, 4, 3, 3][lod])
			var lobe := r.randf_range(1.25, 1.65)
			for j in 26:
				var d := Vector3(r.randfn(), r.randfn() + 0.25, r.randfn()).normalized()
				var s := lobe * pow(r.randf(), 0.45)
				sprigs.append([c + d * s * 0.62, (d + (c - mid).normalized() * 0.5 + Vector3(0, 0.2, 0)).normalized(), r.randf_range(1.0, 1.45)])
	var every: int = [1, 2, 4, 9][lod]
	var more: float = [1.0, 1.28, 1.7, 2.35][lod]
	var heart := Vector3(0, 4.8 if kind < 2 else 4.0, 0)
	for i in range(0, sprigs.size(), every):
		if kind == 2: _sprig(st, r, 2, sprigs[i][0], sprigs[i][1], sprigs[i][2] * lerpf(1.0, more, 0.35), 0.75 * lerpf(1.0, more, 0.9), heart, 0.0)
		else: _sprig(st, r, kind, sprigs[i][0], sprigs[i][1], sprigs[i][2] * more, sprigs[i][2] * more, heart, 1.0)
	var mesh := st.commit()
	return mesh

## A card with leaves. It is lit as part of the round crown, and darker the deeper in it sits.
static func _sprig(st: SurfaceTool, r: RandomNumberGenerator, kind: int, foot: Vector3, way: Vector3, long: float, wide: float, heart: Vector3, roll: float) -> void:
	var side := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized()
	if roll > 0.0: side = side.rotated(way, r.randf() * PI)
	var half := side * wide * 0.5
	var q := Vector2(0.5 * (kind % 2), 0.5 * (kind / 2))
	var id := r.randf()
	var sag := Vector3(0, -0.14 * long, 0) if kind == 2 else Vector3.ZERO
	var c := [[foot - half, Vector2(0.01, 0.49), 0.0], [foot + half, Vector2(0.49, 0.49), 0.0], [foot + half + way * long + sag, Vector2(0.49, 0.01), 1.0], [foot - half + way * long + sag, Vector2(0.01, 0.01), 1.0]]
	for k: int in [0, 1, 2, 0, 2, 3]:
		var p: Vector3 = c[k][0]
		var out := p - heart
		if kind == 2: out = Vector3(p.x, 0.35 + absf(p.x + p.z) * 0.1, p.z)
		var deep := clampf(Vector3(out.x / 3.6, out.y / 3.4, out.z / 3.6).length(), 0.0, 1.0) if kind < 2 else clampf(Vector2(p.x, p.z).length() / (0.4 + 2.4 * (1.0 - p.y / 9.5)), 0.0, 1.0)
		var low := clampf(0.72 + 0.28 * out.y / 3.0, 0.45, 1.0) if kind < 2 else 1.0
		st.set_uv2(Vector2((0.38 + 0.72 * deep * deep) * low + 2.0, id * 0.99 + c[k][2]))   # shade, +2 for a leaf; its own number, +1 at the tip
		st.set_normal((out.normalized() + Vector3(0, 0.25, 0)).normalized())
		st.set_uv(q + c[k][1])
		st.add_vertex(p)

## A round piece of wood along a line of points, thinner towards its end.
static func _limb(st: SurfaceTool, line: Array, r0: float, r1: float, sides: int) -> void:
	var rings := []
	for i in line.size():
		var d: Vector3 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var x := d.cross(Vector3(0.3, 0.1, 1.0)).normalized()
		var y := d.cross(x)
		var t := float(i) / (line.size() - 1)
		var rad := lerpf(r0, r1, sqrt(t)) * (1.45 if i == 0 and r0 > 0.15 else 1.0)
		var ring := []
		for s in sides + 1:
			var a := TAU * s / sides
			var n := x * cos(a) + y * sin(a)
			ring.append([line[i] + n * rad, n, Vector2(0.51 + 0.48 * float(s) / sides, 0.51 + 0.48 * t)])
		rings.append(ring)
	for i in line.size() - 1:
		for s in sides:
			for q: Array in [[i, s], [i + 1, s], [i, s + 1], [i, s + 1], [i + 1, s], [i + 1, s + 1]]:
				var v: Array = rings[q[0]][q[1]]
				st.set_uv2(Vector2(0.75, 0))
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])
