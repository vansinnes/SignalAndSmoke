class_name Options extends Sheet
## The options. They open on top of whatever is on screen: the main menu, a stopped battle or the campaign.

var page := "graphics"
var box: PanelContainer
var closed := Callable()
var sure := ""

static func open(over: Node, after := Callable()) -> void:
	var c := CanvasLayer.new()
	c.layer = 60
	over.get_tree().current_scene.add_child(c)
	var o := Options.new()
	o.closed = after
	c.add_child(o)

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_dress()
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.015, 0.01, 0.6)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)
	box = _sheet(880)
	box.grow_horizontal = GROW_DIRECTION_BOTH
	box.grow_vertical = GROW_DIRECTION_BOTH
	add_child(box)
	_fill()

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed:
		get_viewport().set_input_as_handled()
		if e.keycode == KEY_ESCAPE: _close()

func _close() -> void:
	Settings.save()
	if closed.is_valid(): closed.call()
	get_parent().queue_free()

## One line: what it is, what it does when you point at it, and the thing to press.
func _line(g: GridContainer, name_: String, tip: String, c: Control) -> void:
	var l := _label(name_, 20)
	l.tooltip_text = tip
	l.mouse_filter = MOUSE_FILTER_STOP
	l.custom_minimum_size.x = 210
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	g.add_child(l)
	if c is HFlowContainer: c.custom_minimum_size.x = 600
	g.add_child(c)

func _put(k: String, v: Variant) -> void:
	Settings.V[k] = v
	if Settings.PRESETS[0].has(k): Settings.V.preset = 4   # no longer one of the presets
	Settings.use(k in ["mode", "size"])
	_fill.call_deferred()

## The renderer can only change when the game starts, so it does that now. A battle in progress would be lost.
func _renderer(new: bool) -> void:
	if new == Look.modern(): return
	var scene := get_tree().current_scene
	if scene is Battle:
		sure = "Change this from the main menu, or the battle is lost."
		_fill.call_deferred()
		return
	if scene.scene_file_path == "res://campaign.tscn": Realm.save()
	Settings.save()
	Settings.write_renderer(new)
	OS.set_restart_on_exit(true)
	get_tree().quit()

func _percent(k: String, least: float, most: float) -> Control:
	var r := _row(12)
	var l := _label("%d%%" % roundi(Settings.V[k] * 100.0), 19, FADED)
	var s := _slider(Settings.V[k], least, most, 0.05, func(x: float) -> void:
		Settings.V[k] = x
		l.text = "%d%%" % roundi(x * 100.0)
		if k != "ui": Settings.use())
	# the size of the menus only changes when you let go, or the slider would run away from the mouse
	if k == "ui": s.drag_ended.connect(func(_c: bool) -> void: Settings.use())
	r.add_child(s)
	r.add_child(l)
	return r

func _fill() -> void:
	_wipe(box)
	var V := Settings.V
	var v := _col(12)
	v.add_child(_label("Options", 36, INK, caps))
	v.add_child(_choice([["graphics", "Graphics"], ["screen", "Screen"], ["sound", "Sound"], ["controls", "Controls"]], page, func(p: String) -> void:
		page = p
		_fill.call_deferred(), 22, 160))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 11)
	g.custom_minimum_size.y = 330
	var yes := [[true, "On"], [false, "Off"]]
	match page:
		"graphics":
			var list := range(4).map(func(i: int) -> Array: return [i, Settings.NAMES[i]])
			if V.preset == 4: list.append([4, "Custom"])
			_line(g, "Preset", "Sets everything below at once", _choice(list, V.preset, func(i: int) -> void:
				if i < 4: Settings.pick_preset(i)
				Settings.use()
				_fill.call_deferred(), 21, 104))
			_line(g, "Sharpness", "The size of the 3D picture before it is stretched over the screen. Lower is faster", _choice([[0.5, "50%"], [0.7, "70%"], [0.85, "85%"], [1.0, "100%"]], V.sharp, func(x: float) -> void: _put("sharp", x)))
			_line(g, "Smooth edges", "Takes the jagged steps off edges (MSAA)", _choice([[0, "Off"], [1, "2x"], [2, "4x"], [3, "8x"]], V.soft, func(x: int) -> void: _put("soft", x)))
			if Look.modern(): _line(g, "Light effects", "Low: glow and soft shade in corners. High: haze and smoke that the sun and the guns light up. Ultra: light that bounces, finer haze", _choice([[0, "Off"], [1, "Low"], [2, "High"], [3, "Ultra"]], V.fx, func(x: int) -> void: _put("fx", x)))
			_line(g, "Shadows", "How far off and how sharp. A big part of the work with many men", _choice([[0, "Off"], [1, "Low"], [2, "High"], [3, "Ultra"]], V.shade, func(x: int) -> void: _put("shade", x)))
			_line(g, "Detail of the men", "How far away soldiers, trees and fences are drawn with all their detail", _choice([[0.55, "Low"], [0.8, "Medium"], [1.0, "High"], [1.7, "Ultra"]], V.detail, func(x: float) -> void: _put("detail", x)))
			_line(g, "Grass", "Grass and corn around you, and the fine pattern of the ground", _choice([[0, "Off"], [2500, "Thin"], [5000, "Normal"], [9000, "Thick"]], V.grass, func(x: int) -> void: _put("grass", x)))
			_line(g, "Renderer", "Modern needs a graphics card with Vulkan. Classic is lighter and looks like the game did before. The game starts again to change it", _choice([[true, "Modern"], [false, "Classic"]], Look.modern(), _renderer))
		"screen":
			_line(g, "Window", "Full screen without a frame lets you switch to other programs quickly", _choice([[0, "In a window"], [1, "Full screen, no frame"], [2, "Full screen"]], V.mode, func(x: int) -> void: _put("mode", x)))
			_line(g, "Resolution", "In a window: its size. In full screen: how fine the 3D picture is, the menus stay sharp", _choice(Settings.sizes().map(func(s: Vector2i) -> Array: return [s, "%d × %d" % [s.x, s.y]]), V.size, func(x: Vector2i) -> void: _put("size", x), 17))
			_line(g, "Vertical sync", "Stops the picture from tearing. Holds the speed to what your screen can show", _choice(yes, V.vsync, func(x: bool) -> void: _put("vsync", x)))
			_line(g, "Most frames a second", "Lower keeps the computer cooler and quieter", _choice([[30, "30"], [60, "60"], [120, "120"], [144, "144"], [0, "No limit"]], V.cap, func(x: int) -> void: _put("cap", x)))
			_line(g, "Show frame rate", "A small counter in the corner. In battle it also counts the men, good for finding the limit of your computer", _choice(yes, V.meter, func(x: bool) -> void: _put("meter", x)))
			_line(g, "Size of menus", "Larger or smaller text and panels", _percent("ui", 0.7, 1.3))
		"sound":
			_line(g, "Everything", "", _percent("loud", 0.0, 1.0))
			_line(g, "Battle", "Guns, drums, horses and men", _percent("guns", 0.0, 1.0))
			_line(g, "Wind and flags", "", _percent("air", 0.0, 1.0))
		"controls":
			_line(g, "Mouse speed", "When you look around in battle", _percent("mouse", 0.2, 3.0))
			_line(g, "Turn up and down around", "Pulling the mouse towards you looks up", _choice(yes, V.flip, func(x: bool) -> void: _put("flip", x)))
			var k := _col(1)
			for q: Array in Hud.KEYS.slice(0, 14): k.add_child(_label("%s   %s" % [q[0], q[1]], 16, FADED))
			_line(g, "Keys in battle", "", k)
	v.add_child(g)
	if sure != "": v.add_child(_label(sure, 18, RED))
	sure = ""
	var r := _row(12)
	r.add_child(_button("Done", _close, 24, true))
	r.add_child(_button("Back to the defaults", func() -> void:
		var was: Array = [Settings.V.mode, Settings.V.size]
		Settings.V.merge({mode = 0, size = Vector2i(1600, 900), vsync = true, cap = 0, meter = false, ui = 1.0, loud = 1.0, guns = 1.0, air = 1.0, mouse = 1.0, flip = false}, true)
		Settings.pick_preset(2)
		Settings.use(was != [Settings.V.mode, Settings.V.size])
		_fill.call_deferred(), 19))
	v.add_child(r)
	box.add_child(v)
	box.reset_size()
	box.set_anchors_and_offsets_preset(PRESET_CENTER)
