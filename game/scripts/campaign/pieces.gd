class_name Pieces
## The things that stand on the map table. Everything round is turned on a lathe from a profile.

static var made := {}

static func lathe(rows: Array, seg := 28) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size() - 1:
		for k in seg:
			var a := TAU * k / seg
			var b := TAU * (k + 1) / seg
			var p := [Vector3(cos(a) * rows[i].x, rows[i].y, sin(a) * rows[i].x), Vector3(cos(b) * rows[i].x, rows[i].y, sin(b) * rows[i].x), Vector3(cos(b) * rows[i + 1].x, rows[i + 1].y, sin(b) * rows[i + 1].x), Vector3(cos(a) * rows[i + 1].x, rows[i + 1].y, sin(a) * rows[i + 1].x)]
			for v: Vector3 in [p[0], p[2], p[1], p[0], p[3], p[2]]: st.add_vertex(v)
	st.generate_normals()
	return st.commit()

static func stuff(c: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var k := "%s %.2f %.2f" % [c.to_html(), rough, metal]
	if not made.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		m.metallic = metal
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		made[k] = m
	return made[k]

static func add(to: Node3D, mesh: Mesh, m: Material, at := Vector3.ZERO, s := 1.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = at
	n.scale = Vector3.ONE * s
	to.add_child(n)
	return n

static func shape(k: String) -> Mesh:
	if made.has(k): return made[k]
	var m: Mesh
	match k:
		"base": m = lathe([Vector2(0, 0), Vector2(0.50, 0), Vector2(0.52, 0.04), Vector2(0.50, 0.09), Vector2(0.40, 0.12), Vector2(0.34, 0.15), Vector2(0.10, 0.17), Vector2(0.075, 0.30), Vector2(0.06, 0.55), Vector2(0, 0.55)])
		"pole": m = lathe([Vector2(0.022, 0), Vector2(0.018, 1.85), Vector2(0.05, 1.88), Vector2(0.0, 1.98)], 8)
		"flag":
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 8:
				for q: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
					var u: float = (i + q[0]) / 8.0
					st.set_uv(Vector2(u, q[1]))
					st.add_vertex(Vector3(u * 0.72, 1.84 - q[1] * 0.48, sin(u * 7.0) * 0.05 * u))
			st.generate_normals()
			m = st.commit()
		"hull":
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var ribs := []
			for i in 9:
				var u := i / 8.0
				var w := 0.17 * pow(sin(clampf(u * 0.88 + 0.12, 0, 1) * PI), 0.55)
				var up := 0.20 + 0.10 * pow(absf(u - 0.45) * 1.8, 2.0)
				ribs.append([Vector3(u * 1.2 - 0.6, up, -w), Vector3(u * 1.2 - 0.6, 0.04, -w * 0.55), Vector3(u * 1.2 - 0.6, 0.04, w * 0.55), Vector3(u * 1.2 - 0.6, up, w)])
			for i in 8:
				for j in 4:
					var a: Vector3 = ribs[i][j]
					var b: Vector3 = ribs[i + 1][j]
					var c: Vector3 = ribs[i + 1][(j + 1) % 4]
					var d: Vector3 = ribs[i][(j + 1) % 4]
					for v: Vector3 in [a, b, c, a, c, d]: st.add_vertex(v)
			st.generate_normals()
			m = st.commit()
		"sails":
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for q: Array in [[-0.30, 0.62, 0.20], [0.06, 0.78, 0.25], [0.38, 0.60, 0.19]]:
				for deck in 2:
					var y0: float = 0.27 + deck * q[1] * 0.42
					var y1: float = y0 + q[1] * 0.38
					var w: float = q[2] * (1.0 - 0.28 * deck)
					for i in 4:
						var a := i / 4.0
						var b := (i + 1) / 4.0
						var f := func(t: float, y: float, ww: float) -> Vector3: return Vector3(q[0] + 0.09 * sin(t * PI), y, (t - 0.5) * 2.0 * ww)
						for v: Vector3 in [f.call(a, y0, w), f.call(b, y0, w), f.call(b, y1, w * 0.82), f.call(a, y0, w), f.call(b, y1, w * 0.82), f.call(a, y1, w * 0.82)]: st.add_vertex(v)
			st.generate_normals()
			m = st.commit()
		"candle": m = lathe([Vector2(0, 2.4), Vector2(0.55, 2.4), Vector2(0.55, 6.2), Vector2(0.46, 6.35), Vector2(0.38, 6.22), Vector2(0, 6.2)])
		"stick": m = lathe([Vector2(0, 0), Vector2(2.6, 0), Vector2(2.75, 0.22), Vector2(2.5, 0.34), Vector2(1.0, 0.40), Vector2(0.55, 0.8), Vector2(0.75, 1.2), Vector2(0.42, 1.6), Vector2(0.5, 2.0), Vector2(1.05, 2.3), Vector2(1.1, 2.5), Vector2(0.55, 2.5)], 36)
		"flame": m = lathe([Vector2(0, 6.4), Vector2(0.14, 6.6), Vector2(0.17, 6.85), Vector2(0.09, 7.3), Vector2(0, 7.75)], 12)
		"ink": m = lathe([Vector2(0, 0), Vector2(1.5, 0), Vector2(1.6, 0.3), Vector2(1.45, 1.3), Vector2(0.8, 1.6), Vector2(0.75, 1.9), Vector2(0.95, 2.0), Vector2(0.85, 2.1), Vector2(0.6, 1.9), Vector2(0, 1.8)])
		"coin": m = lathe([Vector2(0, 0), Vector2(0.55, 0), Vector2(0.58, 0.05), Vector2(0.55, 0.11), Vector2(0, 0.11)], 20)
		"glass": m = lathe([Vector2(0, 0), Vector2(0.72, 0), Vector2(0.76, 0.2), Vector2(0.70, 0.3), Vector2(0.70, 3.4), Vector2(0.80, 3.5), Vector2(0.80, 3.8), Vector2(0.58, 3.85), Vector2(0.58, 6.4), Vector2(0.68, 6.5), Vector2(0.68, 6.8), Vector2(0.46, 6.85), Vector2(0.46, 9.0), Vector2(0.60, 9.1), Vector2(0.55, 9.5), Vector2(0, 9.5)])
	made[k] = m
	return m

static func portrait(nat: String, k: int) -> Texture2D:
	var f := "res://art/portraits/%s_%d.webp" % [nat, k]
	return load(f) if ResourceLoader.exists(f) else Nations.flag(nat)

## An army: a turned foot in the nation's colour, the general's portrait and the flag.
static func army(nat: String, face: int) -> Node3D:
	var n := Node3D.new()
	add(n, shape("base"), stuff(Realm.COLOUR[nat], 0.35))
	add(n, shape("pole"), stuff(Color(0.72, 0.55, 0.22), 0.3, 0.6), Vector3(0.36, 0.08, -0.05))
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = Nations.flag(nat)
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.roughness = 0.9
	add(n, shape("flag"), fm, Vector3(0.38, 0.08, -0.05))
	var q := QuadMesh.new()
	q.size = Vector2(0.98, 1.2)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/medal.gdshader")
	m.set_shader_parameter("face", portrait(nat, face))
	var card := add(n, q, m, Vector3(-0.08, 0.95, 0.05))
	card.name = "card"
	card.rotation.x = -0.62
	return n

static func ship(nat: String, small := false) -> Node3D:
	var n := Node3D.new()
	add(n, shape("hull"), stuff(Color(0.30, 0.17, 0.08), 0.5))
	add(n, shape("sails"), stuff(Color(0.90, 0.85, 0.72), 0.9))
	for x: float in [-0.28, 0.08, 0.40]: add(n, shape("pole"), stuff(Color(0.30, 0.17, 0.08), 0.5), Vector3(x, 0.15, 0), 0.48)
	if not small:
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = Nations.flag(nat)
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		var f := add(n, shape("flag"), fm, Vector3(-0.60, -0.42, 0), 0.62)
		f.rotation.y = PI
		f.position = Vector3(-0.28, 0.02, 0)
	return n
