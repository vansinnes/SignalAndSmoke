class_name Scenery extends Node3D
## Everything on the field you can see but not command: ground, fences, trees, farms.

const TILE := 50.0
var crowns: Array[ShaderMaterial] = []     # one for each grove
var open_want := {}      # grove -> 1 when your own men are in it
var opened := {}         # and how far its crowns have drawn in
var ground: ShaderMaterial
var place := {}          # Vector2i(run, panel) -> [near multimesh, far multimesh, index]

func build() -> void:
	var g := MeshInstance3D.new()
	g.mesh = Terrain.make_mesh()
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/ground.gdshader")
	gm.set_shader_parameter("road_shape", Terrain.road)
	gm.set_shader_parameter("fields", Terrain.field_map())
	gm.set_shader_parameter("strips", Terrain.rows.size())
	gm.set_shader_parameter("turn", Terrain.turn)
	gm.set_shader_parameter("tint", {plains = Vector3(0.95, 1.05, 0.9), hills = Vector3(1.12, 0.98, 0.95), farmland = Vector3(1.0, 1.0, 0.95), classic = Vector3.ONE}[Terrain.kind])
	gm.set_shader_parameter("snow", float(Terrain.here.get("snow", 0.0)))
	gm.set_shader_parameter("dry", float(Terrain.here.get("dry", 0.0)))
	var spots := PackedVector3Array(Terrain.woods)
	var yards := PackedVector3Array(Terrain.yards)
	spots.resize(8)
	yards.resize(4)
	gm.set_shader_parameter("groves", spots)
	gm.set_shader_parameter("grove_n", Terrain.woods.size())
	gm.set_shader_parameter("yards", yards)
	gm.set_shader_parameter("yard_n", Terrain.yards.size())
	g.material_override = gm
	ground = gm
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = Terrain.field_seed + 7
	_trees(rng)
	_fences(rng)
	if Terrain.kind != "classic": _farms(rng)
	for k in Terrain.woods.size(): _grove(k)
	_farmsteads()

func _trees(rng: RandomNumberGenerator) -> void:
	# trees around the edges of the field, detailed ones nearest to you
	var spots: Array[Vector2] = []
	var thick: float = {plains = 0.2, hills = 0.05, farmland = 0.16, classic = 0.12}[Terrain.kind]
	thick -= 0.10 * float(Terrain.here.get("leafy", 0))
	while spots.size() < (900 if Terrain.here.get("leafy", 0) >= 0 else 120):
		var p := Vector2(rng.randf_range(-1000, 1000), rng.randf_range(-1000, 1000))
		var inside := absf(p.x) < 285 and absf(p.y) < 330
		if inside or Terrain.noise.get_noise_2d(p.x * 1.4 + 500, p.y * 1.4) < thick:
			continue
		spots.append(p)
	var mat := Models.material(0, "tree")
	for kind in 3:
		for near in 2:
			var here: Array[Transform3D] = []
			for k in spots.size():
				var p := spots[k]
				var close := absf(p.x) < 390 and absf(p.y) < 420
				if k % 3 == kind and close == (near == 1):
					var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(1.35, rng.randf_range(0.95, 1.05), 1.35))
					here.append(Transform3D(b, Vector3(p.x, Terrain.raw(p.x, p.y), p.y)))
			_many(Models.lods("tree_%d" % kind)[0 if near else 2], mat, here)

## One grove you can march into: trees a few metres apart, bushes along the edge.
func _grove(k: int) -> void:
	var w := Terrain.woods[k]
	var rng := RandomNumberGenerator.new()
	rng.seed = Terrain.field_seed * 10 + k
	var mat := _tree_mat()
	crowns.append(mat)
	var wob := Vector2(rng.randf() * TAU, rng.randf() * TAU)
	var spots: Array[Vector2] = []
	var want := int(PI * w.z * w.z / 42.0)
	for attempt in want * 30:
		if spots.size() >= want: break
		var a := rng.randf() * TAU
		# a little lobed, so it doesn't look drawn with a compass
		var edge := w.z * (0.93 + 0.08 * sin(a * 2.0 + wob.x) + 0.06 * sin(a * 5.0 + wob.y))
		var p := Vector2(w.x, w.y) + Vector2.from_angle(a) * edge * sqrt(rng.randf())
		if not spots.any(func(o: Vector2) -> bool: return o.distance_squared_to(p) < 19.0): spots.append(p)
	var trees: Array = [[], [], []]
	var firs := rng.randf() < 0.35     # some groves are mostly the slim dark ones
	for p in spots:
		var t := (2 if rng.randf() < 0.6 else rng.randi() % 2) if firs else (2 if rng.randf() < 0.12 else rng.randi() % 2)
		var s := rng.randf_range(0.85, 1.2)
		trees[t].append(_plant(p, rng.randf() * TAU, Vector3(s, s * rng.randf_range(0.95, 1.12), s), 0.0))
	for t in 3: _grove_mesh("tree_%d" % t, mat, trees[t], 1)
	var bushes: Array = []
	for i in int(TAU * w.z / 2.7):
		var a := rng.randf() * TAU
		var edge := w.z * (0.96 + 0.08 * sin(a * 2.0 + wob.x) + 0.06 * sin(a * 5.0 + wob.y))
		var s := rng.randf_range(0.2, 0.42)
		bushes.append(_plant(Vector2(w.x, w.y) + Vector2.from_angle(a) * (edge if rng.randf() < 0.7 else edge * rng.randf()), rng.randf() * TAU, Vector3(s * 1.25, s, s * 1.25), -1.6 * s))
	_grove_mesh("tree_1", mat, bushes, 2)

func _tree_mat() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/grove.gdshader")
	mat.set_shader_parameter("pal", PackedVector3Array(Palettes.DATA[Models.key("tree", 0)]))
	mat.set_shader_parameter("snow", float(Terrain.here.get("snow", 0.0)))
	return mat

func _plant(p: Vector2, a: float, s: Vector3, up: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(s), Terrain.v3(p, up))

func _grove_mesh(file: String, mat: Material, list: Array, first: int) -> void:
	var at: Array[Transform3D] = []
	at.assign(list)
	if at.is_empty():
		return
	var lod := Models.lods(file)
	for l in range(first, 4):
		var mi := _many(lod[l], mat, at)
		if l > first: mi.visibility_range_begin = [0.0, 0.0, 80.0, 190.0][l] * Config.DETAIL
		if l < 3: mi.visibility_range_end = [0.0, 80.0, 190.0][l] * Config.DETAIL
		else: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## The crowns over your own men draw in, so you can see them from the saddle and from above.
func open_groves(units: Array[Unit]) -> void:
	for k in crowns.size():
		var w := Terrain.woods[k]
		var ours := units.any(func(u: Unit) -> bool: return u.side == 0 and not u.gone and u.anchor.distance_to(Vector2(w.x, w.y)) < w.z + 6.0)
		open_want[k] = 1.0 if ours else 0.0

func _process(dt: float) -> void:
	for k: int in open_want:
		if opened.get(k, 0.0) != open_want[k]:
			opened[k] = move_toward(opened.get(k, 0.0), open_want[k], dt * 0.7)
			crowns[k].set_shader_parameter("open", opened[k])

func _farmsteads() -> void:
	var mat := Models.material(0, "farm")
	var rng := RandomNumberGenerator.new()
	rng.seed = Terrain.field_seed + 77
	var big: Array[Transform3D] = []
	var small: Array[Transform3D] = []
	for h in Terrain.houses:
		var house := h.w > 4.0
		var s := h.z / (Terrain.HOUSE.x if house else Terrain.STACK.x)
		var t := _stand(Vector2(h.x, h.y), Terrain.turn + (rng.randi() % 4) * PI * 0.5 + rng.randf_range(-0.12, 0.12), s)
		if house: big.append(t)
		else: small.append(t)
	if big.is_empty():
		return
	_many(Models.lods("farmhouse")[0], mat, big)
	_many(Models.lods("haystack")[0], mat, small)
	# a few old trees around the yard
	var trees: Array = []
	for y in Terrain.yards:
		for k in 4:
			var p := Vector2(y.x, y.y) + Vector2.from_angle(rng.randf() * TAU) * y.z * rng.randf_range(0.8, 1.05)
			if not Terrain.house_near(p, 3.0): trees.append(_plant(p, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.8, 1.05), 0.0))
	_grove_mesh("tree_0", _tree_mat(), trees, 1)

func _many(mesh: Mesh, mat: Material, at: Array[Transform3D]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
		mm.set_instance_custom_data(i, Color(0, 9, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	add_child(mi)
	return mi

func _fences(rng: RandomNumberGenerator) -> void:
	var mat := Models.material(0, "farm")
	var tiles := {}
	for f in Terrain.FA.size():
		for k in Terrain.FP[f].size():
			if Terrain.FP[f][k] == 0:
				continue
			var d := Terrain.FD[f]
			var p := Terrain.FA[f] + d * (k + 0.5) * Terrain.PANEL
			# lean with the ground so the rails meet
			var h0 := Terrain.at(p.x - d.x * 1.5, p.y - d.y * 1.5)
			var h1 := Terrain.at(p.x + d.x * 1.5, p.y + d.y * 1.5)
			var x := Vector3(d.x, (h1 - h0) / Terrain.PANEL, d.y)
			if rng.randf() < 0.5: x = -x
			var b := Basis(x, Vector3(0, rng.randf_range(0.95, 1.05), 0), Vector3(-x.z, 0, x.x).normalized())
			var key := Vector3i(floori(p.x / TILE), floori(p.y / TILE), Terrain.FS[f])
			if not tiles.has(key): tiles[key] = []
			tiles[key].append([Vector2i(f, k), Transform3D(b, Vector3(p.x, (h0 + h1) * 0.5, p.y))])
	for key: Vector3i in tiles:
		var lod := Models.lods("wall" if key.z == 1 else "fence")
		var at: Array[Transform3D] = []
		for e: Array in tiles[key]: at.append(e[1])
		var near := _many(lod[0 if key.z == 0 else 1], mat, at)
		near.visibility_range_end = 95.0 * Config.DETAIL
		var far := _many(lod[2], mat, at)
		far.visibility_range_begin = 95.0 * Config.DETAIL
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in tiles[key].size(): place[tiles[key][i][0]] = [near.multimesh, far.multimesh, i]

## Knock down one panel of fence.
func smash(f: int, k: int) -> void:
	Terrain.FP[f][k] = 0
	var e: Array = place.get(Vector2i(f, k), [])
	if not e.is_empty():
		for m: MultiMesh in [e[0], e[1]]:
			# what is left lies flat in the grass
			var t := m.get_instance_transform(e[2])
			t.basis = t.basis * Basis(Vector3.RIGHT, 1.45) if Terrain.FS[f] == 0 else t.basis * Basis.from_scale(Vector3(1, 0.22, 1.3))
			m.set_instance_transform(e[2], t)

func _farms(rng: RandomNumberGenerator) -> void:
	var houses: Array[Transform3D] = []
	var stacks: Array[Transform3D] = []
	for k in {plains = 2, hills = 3, farmland = 6}[Terrain.kind]:
		var a := rng.randf() * TAU
		var p := Vector2(cos(a) * rng.randf_range(385, 440), sin(a) * rng.randf_range(350, 420))
		if absf(p.x) < 372 and absf(p.y) < 338: p = p.normalized() * 400.0
		houses.append(_stand(p, rng.randf() * TAU, 1.0))
		if rng.randf() < 0.6: houses.append(_stand(p + Vector2.from_angle(a + 1.5) * 19.0, rng.randf() * TAU, 0.75))
		for i in rng.randi_range(1, 3): stacks.append(_stand(p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(14, 24), rng.randf() * TAU, rng.randf_range(0.8, 1.05)))
	var mat := Models.material(0, "farm")
	_many(Models.lods("farmhouse")[0], mat, houses)
	_many(Models.lods("haystack")[0], mat, stacks)

func _stand(p: Vector2, a: float, s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * s), Vector3(p.x, Terrain.raw(p.x, p.y), p.y))
