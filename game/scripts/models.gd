class_name Models
## Loads the Blender models. Every .glb holds four versions, L0 (close) to L3 (far).
## To change a model: open blender/signal_and_smoke_models.blend, edit it, run export_to_godot.py.

const ROLE := {"officer": 1, "gunner": 2, "signalman": 3}
static var cache := {}
static var shader: Shader

static func build() -> void:
	shader = load("res://shaders/soldier.gdshader")

static func key(kind: String, side: int) -> String:
	return kind + "_" + ("fr" if kind in ["tree", "farm"] else Nations.side[side])

## Some models are cut the same in several armies and only change colour.
static func shape(file: String) -> String:
	var k := file.get_slice("_", 0)
	var nat := file.get_slice("_", 1)
	if Nations.MINOR.has(nat):
		nat = Nations.MINOR[nat].like
		file = k + "_" + nat
	if k == "reserve": return "reserve_fr"
	if k == "finial": return file if nat == "fr" else "finial_gb"
	if k in ["officer", "signalman", "general", "aide"]: return k + ("_fr" if nat in ["fr", "es", "by"] else "_xx")
	return file

## The four detail levels of a model, close to far.
static func lods(file: String) -> Array[Mesh]:
	file = shape(file)
	if not cache.has(file):
		var root: Node = (load("res://models/%s.glb" % file) as PackedScene).instantiate()
		var out: Array[Mesh] = []
		for i in 4:
			for c in root.find_children("L%d*" % i, "MeshInstance3D", true, false) + ([root] if root is MeshInstance3D else []):
				out.append((c as MeshInstance3D).mesh)
				break
		root.free()
		assert(out.size() == 4, "Model %s needs L0 to L3" % file)
		cache[file] = out
	return cache[file]

static func lod_for(dist: float) -> int:
	for i in 3:
		if dist < Config.LOD_DISTANCE[i] * Config.DETAIL:
			return i
	return 3

static func material(side: int, kind := "line") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("pal", PackedVector3Array(_colours(kind, side)))
	m.set_shader_parameter("role", ROLE.get(kind, 0))
	m.set_shader_parameter("worn", 1.0 if Look.modern() else 0.0)
	return m

## The small states borrow a palette and change coat, facings, trousers and plume.
static func _colours(kind: String, side: int) -> Array:
	var k := key(kind, side)
	if Palettes.DATA.has(k): return Palettes.DATA[k]
	var m: Dictionary = Nations.MINOR[Nations.side[side]]
	var out: Array = Palettes.DATA[kind + "_" + m.like].duplicate()
	for q: Array in ([[2, "legs"], [6, "facing"], [13, "plume"]] if kind == "reserve" else [[1, "coat"], [2, "legs"], [6, "facing"], [13, "plume"]]):
		var c := Color(m[q[1]]).srgb_to_linear()
		if kind == "light" and q[1] == "coat": c = c.darkened(0.35)
		if kind in ["hussar", "gunner"] and q[1] == "coat": c = Color(m.facing).srgb_to_linear().darkened(0.45)
		if kind in ["hussar", "gunner"] and q[1] == "facing": c = Color(m.coat).srgb_to_linear()
		out[q[0]] = Vector3(c.r, c.g, c.b)
	return out

static func figure(kind: String, side: int) -> Figure:
	var f := Figure.new()
	f.setup(lods(key(kind, side)), material(side, kind))
	return f

## A flag on a pole. style 0/1 are the colours of the two armies, 2 is a signal flag.
static func flag(style: int, pole := 3.2, w := 1.5, h := 1.1) -> Node3D:
	var root := Node3D.new()
	var p := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.02
	cyl.bottom_radius = 0.028
	cyl.height = pole
	cyl.radial_segments = 8
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.35, 0.22, 0.1)
	cyl.material = pm
	p.mesh = cyl
	p.position.y = pole * 0.5
	root.add_child(p)
	if style < 2:
		var top := MeshInstance3D.new()
		top.mesh = lods(key("finial", style))[0]
		top.material_override = material(style, "general")
		top.position.y = pole
		root.add_child(top)
	var c := MeshInstance3D.new()
	c.name = "Cloth"
	c.add_to_group("cloth")
	var pl := PlaneMesh.new()
	pl.orientation = PlaneMesh.FACE_Z
	pl.size = Vector2(w, h)
	pl.subdivide_width = 14
	pl.subdivide_depth = 3
	pl.center_offset = Vector3(w * 0.5, 0, 0)
	c.mesh = pl
	c.position.y = pole - h * 0.5 - 0.04
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/flag.gdshader")
	m.set_shader_parameter("style", style)
	if style < 2: m.set_shader_parameter("picture", Nations.flag(Nations.side[style]))
	c.material_override = m
	root.add_child(c)
	return root
