class_name Air extends Node3D
## The sky above the field: clouds that drift with the wind and drag their shadows over the ground,
## crows over the groves that fly up when the guns begin, geese on their way south, smoke from the farms.

var battle: Battle
var dome: MeshInstance3D
var sky := 1                 # which of the baked skies
var to_sun := Vector3.UP
var clouds: ShaderMaterial
var ground: ShaderMaterial
var drift := Vector2.ZERO
var crows: Array[ShaderMaterial] = []
var geese: ShaderMaterial
var geese_at := Vector2.ZERO
var geese_way := Vector2.RIGHT
var geese_wait := 6.0
var alarm := 0.0
var hearth_t := 0.0
static var bird: ArrayMesh

## b is null in the main menu, where there is only the sky.
func build(b: Battle, sun: DirectionalLight3D, gm: ShaderMaterial = null) -> void:
	battle = b
	ground = gm
	drift = Vector2(randf(), randf()) * Config.CLOUD_TILE
	to_sun = sun.basis.z.normalized()
	sky = Look.pick_sky()
	var m := SphereMesh.new()
	m.radius = 2000.0
	m.height = 4000.0
	m.radial_segments = 48
	m.rings = 24
	clouds = ShaderMaterial.new()
	clouds.shader = load("res://shaders/dome.gdshader")
	clouds.render_priority = -100
	clouds.set_shader_parameter("tex", Look.picture("sky_%d" % sky))
	clouds.set_shader_parameter("sun", to_sun)
	dome = MeshInstance3D.new()
	dome.mesh = m
	dome.material_override = clouds
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.extra_cull_margin = 16000.0
	add_child(dome)
	if sky == 4:     # a grey day has a soft sun
		sun.light_energy *= 0.62
		sun.light_color = Color(1.0, 0.97, 0.93)
	if ground:
		ground.set_shader_parameter("clouds", load("res://art/sky/clouds.png"))
		ground.set_shader_parameter("tile", Config.CLOUD_TILE)
		ground.set_shader_parameter("cover", 1.0 - [0.0, 0.42, 0.52, 0.30, 0.45][sky])
		ground.set_shader_parameter("cloud_throw", Vector2(to_sun.x, to_sun.z) / maxf(to_sun.y, 0.2) * Config.CLOUD_HIGH)
		ground.set_shader_parameter("cloud_dark", Config.CLOUD_SHADOW * (0.4 if sky == 4 else 1.0))
	if b == null:
		return
	var homes: Array[Vector2] = []
	for w in Terrain.woods: homes.append(Vector2(w.x, w.y))
	if homes.size() < 2: homes.append(Vector2(randf_range(-200, 200), randf_range(-60, 60)))
	for h in homes.slice(0, 4): crows.append(_flock(randi_range(9, 16), false, Terrain.v3(h, 17.0)))
	geese = _flock(11, true, Vector3(0, -500, 0))

func _flock(count: int, v: bool, at: Vector3) -> ShaderMaterial:
	if bird == null: bird = _bird()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/birds.gdshader")
	m.set_shader_parameter("geese", v)
	m.set_shader_parameter("centre", at)
	if v: m.set_shader_parameter("ink", Color(0.16, 0.15, 0.14))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = bird
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(randf(), randf(), float((i + 1) / 2) if v else randf(), 1.0 if i % 2 == 0 else -1.0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-900, -100, -900), Vector3(1800, 400, 1800))
	add_child(n)
	return m

## Body and two wings, about a metre across.
static func _bird() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [Vector3(-0.07, 0, -0.32), Vector3(0.07, 0, -0.32), Vector3(0, 0.02, 0.34),
			Vector3(0, 0, 0.14), Vector3(0, 0, -0.12), Vector3(0.36, 0, 0.12), Vector3(0.36, 0, 0.12), Vector3(0, 0, -0.12), Vector3(0.62, 0, -0.12),
			Vector3(0, 0, 0.14), Vector3(0, 0, -0.12), Vector3(-0.36, 0, 0.12), Vector3(-0.36, 0, 0.12), Vector3(0, 0, -0.12), Vector3(-0.62, 0, -0.12)]:
		st.add_vertex(p)
	return st.commit()

## dt is 0 while the battle is paused.
func step(dt: float, wind: Vector2, cam: Vector3) -> void:
	dome.position = cam
	drift += wind * dt * Config.CLOUD_SPEED
	clouds.set_shader_parameter("air", drift)
	if ground: ground.set_shader_parameter("cloud_air", drift)
	if battle == null:
		return
	# the first shots send every bird up, and they settle when it has been quiet for a while
	var loud := battle.shots_recent > 4.0
	alarm = move_toward(alarm, 1.0 if loud else 0.0, dt * (0.35 if loud else 0.03))
	for c in crows: c.set_shader_parameter("alarm", smoothstep(0.0, 1.0, alarm))
	geese_wait -= dt
	if geese_wait <= 0.0:
		geese_wait = randf_range(110.0, 200.0)
		var a := randf_range(-0.5, 0.5) + (0.0 if randf() < 0.5 else PI)
		geese_way = Vector2.from_angle(a)
		geese_at = geese_way * -700.0 + geese_way.orthogonal() * randf_range(-160, 160)
		geese.set_shader_parameter("way", geese_way)
	geese_at += geese_way * 14.0 * dt
	geese.set_shader_parameter("centre", Vector3(geese_at.x, 62.0, geese_at.y) if geese_at.length() < 760.0 else Vector3(0, -500, 0))
	# somebody has left the stove burning
	hearth_t -= dt
	if hearth_t <= 0.0 and battle.running and dt > 0.0:
		hearth_t = 1.1
		for h in Terrain.houses:
			if h.w > 4.0: battle.smoke.puff(Terrain.v3(Vector2(h.x, h.y), h.w * 0.95), Vector2.ZERO, 0.42, 0, battle.time)
