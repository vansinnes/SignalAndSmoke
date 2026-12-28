class_name Menu extends Node3D
## The main menu: choose who fights whom, and on what kind of field.

const GOLD := Color(1, 0.82, 0.3)
const PAPER := Color(0.93, 0.87, 0.74)
const INK := Color(0.05, 0.055, 0.06, 0.78)
var ui: Control
var men := [[], []]          # the figures on show for each side
var hot := ""                # what the mouse is over
var rects := {}              # name -> where it is on screen
var help := false
var air: Air
var cam: Camera3D
var t := 0.0
var going := false

func _ready() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Nations.recall()
	Models.build()
	_stage()
	for s in 2: _show(s)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_draw_ui)
	layer.add_child(ui)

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
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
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
func _show(s: int) -> void:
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
	cam.position.x = sin(t * 0.15) * 0.25
	hot = ""
	var m := get_viewport().get_mouse_position()
	for k: String in rects:
		if (rects[k] as Rect2).has_point(m): hot = k
	ui.queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if going:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if help:
			help = false
			return
		for k: String in rects:
			if (rects[k] as Rect2).has_point(e.position):
				press(k)
				return
	elif e is InputEventKey and e.pressed and not e.echo:
		if help: help = false
		elif e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER: press("go")

func press(k: String) -> void:
	if k == "camp" or k == "resume":
		Battle.brief = {}
		Realm.S = {}
		if k == "resume" and not Realm.load_game(): return
		going = true
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().change_scene_to_file("res://campaign.tscn")
	elif k == "go":
		Battle.brief = {}
		going = true
		Nations.remember()
		Terrain.want = Nations.field
		Battle.straight_in = true
		# let "Forming the lines" be drawn before the field is built
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().change_scene_to_file("res://main.tscn")
	elif k == "help": help = true
	elif k == "quit": get_tree().quit()
	elif k.begins_with("level_"): Config.level = int(k[6])
	elif k.begins_with("field_"): Nations.field = k.substr(6)
	elif k.begins_with("nat"):
		var s := int(k[3])
		var nat := k.substr(5)
		var old: String = Nations.side[s]
		if nat == old:
			return
		if nat == Nations.side[1 - s]:   # the two change places
			Nations.side[1 - s] = old
			Nations.side[s] = nat
			_show(1 - s)
		else: Nations.side[s] = nat
		_show(s)

# ---------------------------------------------------------------- picture

func txt(p: Vector2, s: String, sz := 16, c := PAPER, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	var f := ThemeDB.fallback_font
	ui.draw_string_outline(f, p, s, al, w, sz, 4, Color(0, 0, 0, 0.7 * c.a))
	ui.draw_string(f, p, s, al, w, sz, c)

func _button(k: String, r: Rect2, s: String, sz := 18, on := false, strong := false) -> void:
	rects[k] = r
	var over := hot == k and not help
	var back := Color(0.62, 0.45, 0.13, 0.95) if (strong and over) or on else (Color(0.45, 0.32, 0.09, 0.95) if strong else (Color(0.2, 0.17, 0.1, 0.9) if over else INK))
	ui.draw_rect(r, back)
	if strong or on or over: ui.draw_rect(r, GOLD if strong or on else Color(GOLD, 0.4), false, 2 if strong else 1)
	txt(Vector2(r.position.x, r.position.y + r.size.y * 0.5 + sz * 0.36), s, sz, PAPER, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

func _draw_ui() -> void:
	rects.clear()
	var v := ui.get_viewport_rect().size
	var mid := v.x * 0.5
	txt(Vector2(0, 74), "Smoke and Signal", 58, PAPER, HORIZONTAL_ALIGNMENT_CENTER, v.x)
	txt(Vector2(0, 108), "You command by flag. No unit knows what you want until its own flag answers.", 17, Color(PAPER, 0.85), HORIZONTAL_ALIGNMENT_CENTER, v.x)
	var saved := Realm.has_save()
	_button("camp", Rect2(mid - (318 if saved else 160), 126, 308 if saved else 320, 52), "New campaign", 24, false, true)
	if saved: _button("resume", Rect2(mid + 10, 126, 308, 52), "Continue the campaign", 24, false, true)
	txt(Vector2(0, 204), "Or fight a single battle:", 17, Color(PAPER, 0.85), HORIZONTAL_ALIGNMENT_CENTER, v.x)
	for s in 2:
		var x := 40.0 if s == 0 else v.x - 300.0
		var y := 158.0
		txt(Vector2(x, y - 12), "Your army" if s == 0 else "The enemy", 22, GOLD)
		for nat: String in Nations.ORDER:
			var k := "nat%d_%s" % [s, nat]
			var r := Rect2(x, y, 260, 50)
			rects[k] = r
			var on: bool = Nations.side[s] == nat
			ui.draw_rect(r, Color(0.32, 0.25, 0.09, 0.92) if on else (Color(0.2, 0.17, 0.1, 0.9) if hot == k else INK))
			if on: ui.draw_rect(r, GOLD, false, 2)
			ui.draw_texture_rect(Nations.flag(nat), Rect2(x + 9, y + 8, 51, 34), false)
			txt(Vector2(x + 74, y + 32), Nations.DATA[nat].title, 19, PAPER if on or hot == k else Color(PAPER, 0.8))
			txt(Vector2(x + 180, y + 32), "%s" % Nations.DATA[nat].year, 14, Color(PAPER, 0.55), HORIZONTAL_ALIGNMENT_RIGHT, 68)
			y += 55
		var d := Nations.of(s)
		var bx := mid - 410.0 if s == 0 else mid + 20.0
		ui.draw_rect(Rect2(bx, v.y - 252, 390, 100), INK)
		txt(Vector2(bx + 14, v.y - 226), "%s, %s" % [d.title, d.year], 19, GOLD)
		ui.draw_multiline_string(ThemeDB.fallback_font, Vector2(bx + 14, v.y - 204), d.text, HORIZONTAL_ALIGNMENT_LEFT, 362, 14, 3, Color(PAPER, 0.9))
	# the field
	var opts := [["", "Any field"], ["plains", "Grass plains"], ["hills", "Hill country"], ["farmland", "Farmland"]]
	for i in opts.size():
		_button("field_" + opts[i][0], Rect2(mid - 318 + i * 161, v.y - 132, 153, 38), opts[i][1], 16, Nations.field == opts[i][0])
	var lx := v.x - 300.0
	txt(Vector2(lx, 646), "Difficulty", 22, GOLD)
	for i in 3: _button("level_%d" % i, Rect2(lx + i * 88, 660, 84, 40), Config.LEVELS[i], 16, Config.level == i)
	txt(Vector2(lx, 724), ["The enemy shoots worse, loses", "An even fight between two", "The enemy shoots better, holds"][Config.level], 14, Color(PAPER, 0.8))
	txt(Vector2(lx, 743), ["heart sooner and thinks slower", "equal armies", "longer and thinks faster"][Config.level], 14, Color(PAPER, 0.8))
	_button("go", Rect2(mid - 160, v.y - 80, 320, 54), "Forming the lines" if going else "To battle", 26, false, true)
	_button("help", Rect2(mid + 176, v.y - 74, 142, 42), "How to play", 16)
	_button("quit", Rect2(mid - 318, v.y - 74, 142, 42), "Quit", 16)
	if help:
		ui.draw_rect(Rect2(Vector2.ZERO, v), Color(0.03, 0.04, 0.05, 0.86))
		var x := mid - 520.0
		var y := v.y * 0.5 - 230.0
		txt(Vector2(x, y), "How to play", 40)
		for l: Array in Hud.KEYS:
			y += 27
			txt(Vector2(x, y + 24), l[0], 17, GOLD)
			txt(Vector2(x + 130, y + 24), l[1], 17)
		y = v.y * 0.5 - 230.0
		for l: String in Hud.TIPS:
			y += 27
			txt(Vector2(x + 500, y + 24), l, 17, Color(PAPER, 0.92))
		txt(Vector2(x, v.y * 0.5 + 250), "Click to go back", 24, GOLD)
