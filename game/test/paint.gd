extends Node
## Sets the scene for the painting behind the main menu and saves it in layers. tools/art/painting.py paints over them.
const SIZE := Vector2i(2560, 1440)
var vp: SubViewport
var layer: Node3D
var r := RandomNumberGenerator.new()
func h(x: float, z: float) -> float:
	var k := 1.55 * exp(-(pow((x - 3.0) / 4.6, 2.0) + pow((z + 1.0) / 4.2, 2.0)))
	return k + 0.05 * sin(x * 2.1 + z) + 0.04 * sin(z * 3.3 - x * 0.7) + (0.012 * maxf(0.0, -z - 20.0))
func ground(x0: float, x1: float, z0: float, z1: float, n: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var no := FastNoiseLite.new()
	no.frequency = 0.35
	for i in n + 1: for j in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		var z := lerpf(z0, z1, float(j) / n)
		var q := no.get_noise_2d(x * 2.0, z * 2.0) * 0.5 + 0.5
		st.set_color(Color(0.30, 0.22, 0.12).lerp(Color(0.34, 0.33, 0.14), smoothstep(0.35, 0.7, q)) * (0.8 + 0.4 * r.randf()))
		st.add_vertex(Vector3(x, h(x, z) + no.get_noise_2d(x * 8.0, z * 8.0) * 0.07, z))
	for i in n: for j in n:
		var a := i * (n + 1) + j
		for k: int in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]: st.add_index(k)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	layer.add_child(m)
func fig(kind: String, side: int, x: float, z: float, yaw: float, st := 0.0, age := 5.0, tilt := 0.0, size := 1.0, sp := 0.0) -> void:
	var f := Models.figure(kind, side)
	layer.add_child(f)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var p := Vector3(x, h(x, z), z)
	if tilt != 0.0: # the horse rears about its hind hooves
		var t := b * Basis(Vector3.RIGHT, deg_to_rad(tilt))
		p += b * Vector3(0, 0, 0.95) - t * Vector3(0, 0, 0.95)
		b = t
	f.multimesh.set_instance_transform(0, Transform3D(b.scaled(Vector3.ONE * size), p))
	var d := -b.z * sp
	if st == 4.0 or st == 12.0: age = -age # these count from a clock that stands at zero
	f.multimesh.set_instance_custom_data(0, Color(st, age, d.x, d.z))
func colours(side: int, x: float, z: float, pole: float, yaw: float, lean := 0.0) -> void:
	var f := Models.flag(side, pole, 1.75, 1.25)
	f.position = Vector3(x, h(x, z), z)
	f.rotation = Vector3(0, deg_to_rad(yaw), deg_to_rad(lean))
	layer.add_child(f)
func prop(file: String, x: float, z: float, yaw: float, kind := "gunner", tilt := 0.0, size := 1.0) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Models.lods(file)[0]
	m.material_override = Models.material(0, kind)
	m.position = Vector3(x, h(x, z), z)
	m.rotation_degrees = Vector3(0, yaw, tilt)
	m.scale = Vector3.ONE * size
	layer.add_child(m)
func _ready() -> void:
	r.seed = 5
	Models.build()
	Nations.side = ["fr", "at"]
	vp = SubViewport.new()
	vp.size = SIZE
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	RenderingServer.directional_shadow_atlas_set_size(8192, true)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 48, 0)
	sun.light_color = Color(1.0, 0.88, 0.66)
	sun.light_energy = 2.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60
	vp.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.50, 0.50, 0.58)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 33.0
	vp.add_child(cam)
	cam.position = Vector3(0, 1.55, 11.5)
	cam.look_at(Vector3(0, 2.35, 0))
	cam.make_current()
	for n: String in ["hero", "fore", "mid", "far"]:
		layer = Node3D.new()
		vp.add_child(layer)
		call(n)
		for i in 4: await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("/tmp/pt/%s.png" % n)
		layer.queue_free()
		await get_tree().process_frame
	get_tree().quit()
func hero() -> void:
	ground(-9, 14, -7, 5, 150)
	fig("general", 0, 1.9, 0.2, 62, 7, 5, 17, 1.14)
	fig("aide", 0, 4.3, -2.2, 50, 0, 5, 0, 1.05)
	fig("hussar", 0, 5.9, -3.2, 62, 0, 5)
	fig("hussar", 0, 3.2, -4.6, 42, 0, 5)
	fig("dragoon", 0, 7.2, -4.8, 55, 0, 5)
	colours(0, 5.0, -2.9, 4.5, 8, -5)
	fig("officer", 0, 4.4, 1.0, 66, 6, 0.2)
	fig("grenadier", 0, 5.2, 0.5, 60)
	fig("grenadier", 0, 5.9, 0.9, 66)
	fig("grenadier", 0, 5.6, -0.5, 58)
	for i in 7: fig("line", 0, -0.4 - i * 0.78, -3.0 - 0.14 * i + 0.2 * (i % 2), 24, 3 if i % 3 == 1 else 1, 1.0 + i)
	fig("officer", 0, 0.5, -3.9, 28, 6, 0.3)
	fig("line", 1, 0.2, 2.2, 150, 12, 4.0)
	fig("line", 0, 3.3, 2.6, 60, 4, 5)
func fore() -> void:
	ground(-8, 9, 3.2, 8.5, 120)
	prop("cannon", -0.75, 4.7, 128, "gunner", -15, 0.92)
	fig("gunner", 1, 0.75, 5.0, 75, 4, 5)
	fig("line", 1, 1.9, 4.6, 215, 4, 5, 0, 1.03)
	fig("line", 1, -2.6, 4.6, 250, 4, 5)
	prop("ball_pile", 0.1, 5.7, 20)
func mid() -> void:
	ground(-60, 60, -70, -6, 160)
	for c in 3: for i in 26: for k in 3:
		fig("grenadier" if c == 1 else "line", 0, -13.0 + c * 7.0 + i * 0.62 - c * 6.0 + k * 0.5, -15.0 - c * 9.0 - i * 0.12 - k * 0.9 + r.randf() * 0.15, 24, 0, r.randf() * 9.0, 0, r.randf_range(0.96, 1.05), 1.2)
	colours(0, -8.5, -16.5, 4.2, 10, 4)
	colours(0, 1.5, -26.0, 4.2, 10, 3)
	fig("aide", 0, -11.5, -13.2, 60, 7, 5)
	for i in 34: fig("hussar" if i % 2 else "dragoon", 0, 6.0 + i * 0.9 + r.randf(), -34.0 - (i % 3) * 2.6 - r.randf(), 64, 7, r.randf() * 5.0, 0, 1, 6.0)
func far() -> void:
	ground(-160, 160, -240, -60, 160)
	for c in 5: for i in 46:
		fig("line", 1, -62.0 + c * 26.0 + i * 0.5, -92.0 - c % 2 * 14.0 - (i % 2) * 1.0, 190, 1 if c % 2 == 0 else 0, 5)
	for c in 5: colours(1, -50.0 + c * 26.0, -92.0 - c % 2 * 14.0, 4.4, 10)
	for i in 40: fig("hussar", 1, 20 + i * 1.1, -78 - (i % 3) * 3.0, 100, 6, r.randf() * 5.0, 0, 1, 6.0)
	prop("farmhouse", -44, -120, 30, "tree", 0, 1.6)
	prop("farmhouse", -60, -132, -20, "tree", 0, 1.6)
	for i in 70: prop("tree_%d" % (i % 3), r.randf_range(-130, 130), r.randf_range(-225, -150), r.randf() * 360.0, "tree", 0, 1.5)
