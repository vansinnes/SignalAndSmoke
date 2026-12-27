class_name Loading extends Control
## The first thing you see: the splash art, while models and sounds load in the background.
## Swap the picture by replacing art/splash.png.

const LEAST := 3.0          # seconds the picture stays up, even on a fast computer
const HINTS := ["Look at an enemy, hold Q and push up: Attack.",
	"Pin the enemy from the front, then send someone round his flank.",
	"Muskets are deadly at 25 metres and nearly useless at 100.",
	"A line behind a fence is hard to hit. Give it one to hold.",
	"Smoke hides your flags. Mind the wind when you place the signal post.",
	"Ride close to steady your men, but not close to the enemy.",
	"The enemy general commands by flag too. So does his signal post."]
const GOLD := Color(1, 0.82, 0.3)
var art: Texture2D
var waiting: Array[String] = []
var kept: Array = []        # holds what is loaded until the battle takes over
var total := 1
var t := 0.0
var shown := 0.0
var hint := ""
var leaving := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art = load("res://art/splash.png")
	hint = HINTS.pick_random()
	waiting = _everything()
	total = waiting.size()
	for p in waiting:
		ResourceLoader.load_threaded_request(p)

func _everything() -> Array[String]:
	var out: Array[String] = ["res://main.tscn", "res://shaders/soldier.gdshader", "res://shaders/smoke.gdshader", "res://shaders/ground.gdshader", "res://shaders/flag.gdshader"]
	for side in 2:
		for k in ["line", "grenadier", "light", "reserve", "gunner", "officer", "signalman", "hussar", "dragoon", "general", "aide", "finial"]:
			out.append("res://models/%s.glb" % Models.key(k, side))
	for f in ["cannon", "cannonball", "tower", "tree_0", "tree_1", "tree_2", "fence", "wall", "farmhouse", "haystack"]:
		out.append("res://models/%s.glb" % f)
	for nm: String in Sfx.COUNT:
		for i in Sfx.COUNT[nm]:
			out.append("res://sounds/%s_%d.ogg" % [nm, i])
	return out

func _process(dt: float) -> void:
	t += minf(dt, 0.1)
	for i in range(waiting.size() - 1, -1, -1):
		var s := ResourceLoader.load_threaded_get_status(waiting[i])
		if s == ResourceLoader.THREAD_LOAD_LOADED:
			kept.append(ResourceLoader.load_threaded_get(waiting[i]))
			waiting.remove_at(i)
		elif s != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			push_warning("Could not load " + waiting[i])
			waiting.remove_at(i)
	# the bar never jumps, and waits for the picture's time to be up
	shown = move_toward(shown, minf(1.0 - float(waiting.size()) / total, t / LEAST), dt * 1.5)
	if waiting.is_empty() and t >= LEAST and not leaving:
		leaving = true
		_leave()
	queue_redraw()

func _leave() -> void:
	shown = 1.0
	# draw "Forming the lines" once before the field is built, which takes a moment
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://main.tscn")

func _draw() -> void:
	var s := size
	draw_rect(Rect2(Vector2.ZERO, s), Color.BLACK)
	if art:
		# fill the window, cropping the edges rather than stretching the picture
		var a := art.get_size()
		var k := maxf(s.x / a.x, s.y / a.y)
		draw_texture_rect(art, Rect2((s - a * k) * 0.5, a * k), false)
	# darken the bottom so the text can be read on any picture
	for i in 24:
		draw_rect(Rect2(0, s.y - 150.0 + i * 6.25, s.x, 6.25), Color(0, 0, 0, 0.78 * i / 23.0))
	var f := ThemeDB.fallback_font
	var y := s.y - 34.0
	draw_string_outline(f, Vector2(60, y - 18), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(0, 0, 0, 0.7))
	draw_string(f, Vector2(60, y - 18), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.93, 0.87, 0.74))
	var what := "Forming the lines" if leaving else "Loading"
	draw_string(f, Vector2(s.x - 360, y - 18), what, HORIZONTAL_ALIGNMENT_RIGHT, 300, 18, GOLD)
	draw_rect(Rect2(60, y, s.x - 120, 5), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(60, y, (s.x - 120) * shown, 5), GOLD)
