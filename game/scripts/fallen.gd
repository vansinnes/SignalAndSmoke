class_name Fallen extends Node3D
## The dead stay on the field. They are grouped in map squares, so far-off groups
## use simple models and groups behind the camera cost nothing.

const CELL := 70.0
const CAP := 96
var groups: Array[Dictionary] = []
var open := {}
var mats := {}
var wounded: Array[Dictionary] = []
var t := 0.0

func add(kind: String, side: int, p: Vector2, f: Vector2, height: float, now: float, hurt := false) -> void:
	var file := Models.key(kind, side)
	var c := Vector2i((p / CELL).floor())
	var k := [file, c]
	var g: Dictionary = open.get(k, {})
	if g.is_empty() or g.n >= CAP:
		if not mats.has(file):
			mats[file] = Models.material(side, kind)
		var mmi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = Models.lods(file)[1]
		mm.instance_count = CAP
		mm.visible_instance_count = 0
		mmi.multimesh = mm
		mmi.material_override = mats[file]
		mmi.custom_aabb = AABB(Vector3(c.x * CELL - 3, -30, c.y * CELL - 3), Vector3(CELL + 6, 90, CELL + 6))
		add_child(mmi)
		g = {mm = mm, n = 0, lods = Models.lods(file), mid = (Vector2(c) + Vector2(0.5, 0.5)) * CELL}
		open[k] = g
		groups.append(g)
	var life := randi_range(50, 230)   # seconds before a wounded man lies still
	if hurt:
		wounded.append({p = p, until = now + life})
	var mm2: MultiMesh = g.mm
	mm2.set_instance_transform(g.n, Transform3D(Basis(Vector3(-f.y, 0, f.x), Vector3(0, height, 0), Vector3(-f.x, 0, -f.y)), Terrain.v3(p)))
	mm2.set_instance_custom_data(g.n, Color(12, floorf(now), now - floorf(now), randi_range(0, 2) * 256 + life) if hurt else Color(4, floorf(now), now - floorf(now), 0))
	g.n += 1
	mm2.visible_instance_count = g.n

## A wounded man near the listener, or INF.
func someone_hurt(near: Vector2, now: float) -> Vector2:
	for k in 14:
		if wounded.is_empty():
			break
		var i := randi() % wounded.size()
		if wounded[i].until < now:
			wounded.remove_at(i)
		elif wounded[i].p.distance_to(near) < 45.0:
			return wounded[i].p
	return Vector2.INF

func frame(now: float, cam: Vector2, dt: float) -> void:
	for m: ShaderMaterial in mats.values():
		m.set_shader_parameter("now", now)
	t -= dt
	if t <= 0.0:
		t = 0.25
		for g in groups:
			var mesh: Mesh = g.lods[maxi(1, Models.lod_for(maxf(0.0, cam.distance_to(g.mid) - CELL * 0.6)))]
			if g.mm.mesh != mesh:
				g.mm.mesh = mesh
