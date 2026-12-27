class_name Figure extends MultiMeshInstance3D
## A single animated person or rider outside the big units (generals, flagmen, officers).

var lods: Array[Mesh]

func setup(l: Array[Mesh], mat: ShaderMaterial) -> void:
	lods = l
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = l[0]
	multimesh.instance_count = 1
	material_override = mat
	custom_aabb = AABB(Vector3(-900, -100, -900), Vector3(1800, 300, 1800))

func place(p: Vector2, f: Vector2, state := 0.0, age := 1.0, speed := 0.0, lift := 0.0) -> void:
	var b := Basis(Vector3(-f.y, 0, f.x), Vector3.UP, Vector3(-f.x, 0, -f.y))
	var at := Terrain.v3(p, lift)
	multimesh.set_instance_transform(0, Transform3D(b, at))
	var j := Terrain.jump(p, f * speed) if state != 4.0 else -1.0
	if j >= 0.0:
		state = 11.0
		age = j * 0.7
	multimesh.set_instance_custom_data(0, Color(state, age, f.x * speed, f.y * speed))
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam:
		var m := lods[Models.lod_for(cam.global_position.distance_to(at))]
		if multimesh.mesh != m:
			multimesh.mesh = m
