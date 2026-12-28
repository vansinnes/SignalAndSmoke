class_name Menu extends Node3D
## The main menu. This part is the picture behind it, the papers in front are in front_page.gd.

var ui: FrontPage
var men := [[], []]          # the figures on show for each side
var air: Air
var cam: Camera3D
var t := 0.0

func _ready() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Settings.tree == null: Settings.start(get_tree())
	Nations.recall()
	Models.build()
	_stage()
	for s in 2: show_side(s)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = FrontPage.new()
	layer.add_child(ui)
	ui.setup(self)

func _stage() -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1600, 1600)
	g.mesh = pm
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/ground.gdshader")
	gm.set_shader_parameter("road_shape", Vector4(30, 0.01, 0, 60))
	g.material_override = gm
	add_child(g)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 28, 0)
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	add_child(sun)
	Settings.light(sun, 40.0)
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.30, 0.42, 0.60)
	sky.sky_horizon_color = Color(0.86, 0.78, 0.66)
	sky.ground_horizon_color = Color(0.86, 0.78, 0.66)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.84, 0.78, 0.68)
	env.fog_density = 0.004
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam = Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(0, 1.75, 11.5)
	add_child(cam)
	cam.look_at(Vector3(0, 1.32, 0))
	air = Air.new()
	add_child(air)
	air.build(null, sun)
	cam.make_current()

## A few men of the chosen army step forward: line, grenadier, light infantry and gunner, cavalry behind.
func show_side(s: int) -> void:
	for n: Node3D in men[s]: n.queue_free()
	men[s] = []
	var out := -1.0 if s == 0 else 1.0
	var line := [["light", 0.45, 0.1], ["line", 1.12, 0.5], ["grenadier", 1.80, 0.3], ["gunner", 2.50, 0.0], ["hussar", 1.45, -2.4], ["dragoon", 3.0, -3.2]]
	for q: Array in line:
		var f := Models.figure(q[0], s)
		add_child(f)
		# they half turn towards the enemy
		var a := out * -0.5 if q[2] > -1.0 else out * -0.95
		f.multimesh.set_instance_transform(0, Transform3D(Basis(Vector3.UP, PI + a), Vector3(out * q[1], 0, q[2])))
		f.multimesh.set_instance_custom_data(0, Color(0, 9, 0, 0))
		men[s].append(f)
	var fl := Models.flag(s, 3.3, 1.5, 1.0)
	fl.position = Vector3(out * 3.45, 0, -0.9)
	fl.rotation.y = -0.15 if s == 0 else PI + 0.15   # both fly towards the middle
	add_child(fl)
	men[s].append(fl)

func _process(dt: float) -> void:
	air.step(dt, Vector2(1.6, 0.4), cam.position)
	t += dt
	# on the front page the men stand to the right of the menu, before a quick battle between the two sides
	var side := -2.3 if ui.page != "quick" else 0.0
	cam.position.x = lerpf(cam.position.x, side + sin(t * 0.15) * 0.25, minf(1.0, dt * 4.0))
	cam.position.z = lerpf(cam.position.z, 11.5 if ui.page != "quick" else 14.5, minf(1.0, dt * 4.0))
