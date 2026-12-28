class_name Settings
## What the player has chosen in the options, kept in user://settings.cfg. V holds the values, use() puts them to work.

const FILE := "user://settings.cfg"
const NAMES := ["Low", "Medium", "High", "Ultra"]
# sharp: size of the 3D picture. soft: smoothing of edges, 0 to 3. shade: shadows, 0 to 3. detail: how far off men are drawn with all details
const PRESETS := [
	{sharp = 0.7, soft = 0, shade = 0, detail = 0.55, grass = 0, fx = 0},
	{sharp = 0.85, soft = 0, shade = 1, detail = 0.8, grass = 2500, fx = 1},
	{sharp = 1.0, soft = 1, shade = 2, detail = 1.0, grass = 5000, fx = 2},
	{sharp = 1.0, soft = 2, shade = 3, detail = 1.7, grass = 9000, fx = 3}]
const SIZES := [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1080), Vector2i(2560, 1440), Vector2i(3440, 1440), Vector2i(3840, 2160)]
static var V := {mode = 0, size = Vector2i(1600, 900), vsync = true, cap = 0, meter = false, ui = 1.0, preset = 2, sharp = 1.0, soft = 1, shade = 2, detail = 1.0, grass = 5000, fx = 2,
	loud = 1.0, guns = 1.0, air = 1.0, mouse = 1.0, flip = false}
static var tree: SceneTree
static var planted := -1
static var meter: Meter

static func start(t: SceneTree) -> void:
	tree = t
	var c := ConfigFile.new()
	if c.load(FILE) == OK:
		for k: String in V:
			var x: Variant = c.get_value("options", k, V[k])
			if typeof(x) == typeof(V[k]): V[k] = x
	use(true)

static func save() -> void:
	var c := ConfigFile.new()
	for k: String in V: c.set_value("options", k, V[k])
	c.save(FILE)

## Read by the engine itself before the game starts, see config/project_settings_override.
static func write_renderer(modern: bool) -> void:
	var c := ConfigFile.new()
	c.set_value("rendering", "renderer/rendering_method", "forward_plus" if modern else "gl_compatibility")
	c.save("user://renderer.cfg")

static func pick_preset(i: int) -> void:
	V.preset = i
	V.merge(PRESETS[i], true)

## window: also move and resize the window, which is only wanted when that was what changed.
static func use(window := false) -> void:
	Config.DETAIL = V.detail
	buses()
	for q: Array in [["Master", V.loud], ["Battle", V.guns], ["Air", V.air]]:
		var b := AudioServer.get_bus_index(q[0])
		AudioServer.set_bus_volume_db(b, linear_to_db(maxf(q[1], 0.0001)))
		AudioServer.set_bus_mute(b, q[1] < 0.01)
	if tree == null: return
	var root := tree.root
	if DisplayServer.get_name() != "headless":
		if window: _window(root)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if V.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = V.cap
	root.content_scale_factor = V.ui
	# in full screen the picture always fills the screen, so a smaller resolution means a coarser 3D picture
	var coarse := 1.0
	if V.mode > 0: coarse = minf(1.0, float(V.size.y) / maxf(DisplayServer.screen_get_size(root.current_screen).y, 1.0))
	root.scaling_3d_scale = clampf(V.sharp * coarse, 0.3, 1.0)
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if Look.modern() and root.scaling_3d_scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X][V.soft]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][V.shade], true)
	for s: Node in tree.get_nodes_in_group("suns"): _light(s)
	if V.grass != planted:
		planted = V.grass
		for g: Node in tree.get_nodes_in_group("grass"): (g as Grass).setup()
	Look.effects()
	if V.meter and meter == null:
		meter = Meter.new()
		root.add_child.call_deferred(meter)
	elif not V.meter and meter != null:
		meter.queue_free()
		meter = null

static func _window(w: Window) -> void:
	match int(V.mode):
		1: w.mode = Window.MODE_FULLSCREEN
		2: w.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		_:
			w.mode = Window.MODE_WINDOWED
			var area := DisplayServer.screen_get_usable_rect(w.current_screen)
			var s: Vector2i = V.size
			if area.size.x > 0 and (s.x > area.size.x or s.y > area.size.y):   # never larger than the screen
				s = Vector2i(Vector2(s) * minf(float(area.size.x) / s.x, float(area.size.y) / s.y))
			w.size = s
			if area.size.x > 0: w.position = area.position + (area.size - s) / 2

## Resolutions that fit this screen, its own always among them.
static func sizes() -> Array:
	var full := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()) if DisplayServer.get_name() != "headless" else Vector2i(1920, 1080)
	var out := SIZES.filter(func(s: Vector2i) -> bool: return s.x <= full.x and s.y <= full.y)
	if not full in out: out.append(full)
	return out

## Every scene's sun comes by here. far: how far off it throws shadows on High.
static func light(sun: DirectionalLight3D, far: float) -> void:
	sun.set_meta("far", far)
	sun.add_to_group("suns")
	_light(sun)

static func _light(sun: DirectionalLight3D) -> void:
	sun.shadow_enabled = V.shade > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if V.shade > 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_blur = 1.0 if Look.modern() else 1.0
	sun.directional_shadow_max_distance = float(sun.get_meta("far")) * [0.5, 0.6, 1.0, 1.5][V.shade]

static func buses() -> void:
	for n: String in ["Battle", "Air"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
