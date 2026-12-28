class_name FrontPage extends Sheet
## The main menu itself: campaign, quick battle, options.

var menu: Menu
var page := "main"            # main, quick, help
var body: Control
var painting: TextureRect

func setup(m: Menu) -> void:
	menu = m
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_dress()
	painting = TextureRect.new()
	painting.texture = load("res://art/battle.webp")
	painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	painting.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(painting)
	painting.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_go(page)

## The painting covers the soldiers, except before a quick battle. It comes closer very slowly.
func _process(_dt: float) -> void:
	painting.visible = page != "quick"
	painting.pivot_offset = painting.size * Vector2(0.72, 0.45)
	painting.scale = Vector2.ONE * (1.03 + 0.025 * sin(menu.t * 0.05))

func _go(p: String) -> void:
	page = p
	if body: body.queue_free()
	body = Control.new()
	body.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(body)
	body.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	match page:
		"main": _main()
		"quick": _quick()
		"help": _help()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and page != "main": _go("main")

func _light(s: String, size_: int, c := Color(1, 0.95, 0.82), f: Font = null) -> Label:
	var l := _label(s, size_, c, f if f else roman)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02, 0.8))
	l.add_theme_constant_override("outline_size", 8)
	return l

# ---------------------------------------------------------------- the front page

func _main() -> void:
	var v := _col(10)
	body.add_child(v)
	v.position = Vector2(90, 90)
	v.add_child(_light("Smoke and Signal", 76, Color(1, 0.95, 0.82), caps))
	v.add_child(_light("You command by flag. No unit knows what you want until its own flag answers.", 21, Color(1, 0.93, 0.76), italic))
	var p := _sheet(400)
	p.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var c := _col(9)
	c.add_child(_rule("Campaign"))
	if Realm.has_save(): c.add_child(_big("Continue", func() -> void: _campaign(true), true))
	c.add_child(_big("New campaign", func() -> void: _campaign(false), not Realm.has_save()))
	c.add_child(_rule("Battle"))
	c.add_child(_big("Quick battle", func() -> void: _go("quick")))
	c.add_child(_rule("Game"))
	c.add_child(_big("Options", func() -> void: Options.open(self)))
	c.add_child(_big("How to play", func() -> void: _go("help")))
	c.add_child(_big("Quit", func() -> void: get_tree().quit()))
	p.add_child(c)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	v.add_child(gap)
	v.add_child(p)

func _big(s: String, f: Callable, strong := false) -> Button:
	var b := _button(s, f, 26, strong)
	b.custom_minimum_size = Vector2(360, 48)
	return b

func _wait(s: String) -> void:
	body.queue_free()
	body = Control.new()
	add_child(body)
	body.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var l := _light(s, 46, Color(1, 0.95, 0.82), caps)
	body.add_child(l)
	l.set_anchors_and_offsets_preset(PRESET_CENTER)
	# let it be drawn before the work begins
	await get_tree().process_frame
	await get_tree().process_frame

func _campaign(old: bool) -> void:
	Battle.brief = {}
	Realm.S = {}
	if old and not Realm.load_game():
		_go("main")
		return
	await _wait("Unrolling the map")
	get_tree().change_scene_to_file("res://campaign.tscn")

# ---------------------------------------------------------------- quick battle

func _quick() -> void:
	var t := _light("Quick Battle", 46, Color(1, 0.95, 0.82), caps)
	body.add_child(t)
	t.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	t.offset_top = 14
	t.grow_horizontal = GROW_DIRECTION_BOTH
	for s in 2: _side(s)
	_middle()

func _side(s: int) -> void:
	var p := _sheet(384)
	body.add_child(p)
	p.set_anchors_and_offsets_preset(PRESET_TOP_LEFT if s == 0 else PRESET_TOP_RIGHT)
	p.offset_top = 24
	if s == 0: p.offset_left = 24
	else:
		p.offset_right = -24
		p.grow_horizontal = GROW_DIRECTION_BEGIN
	var v := _col(7)
	v.add_child(_label("Your army" if s == 0 else "The enemy", 28, INK, caps))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 5)
	for n: String in Nations.ORDER + Nations.MINOR.keys():
		var b := _button(Nations.data(n).title, func() -> void: _nation(s, n), 17 if Nations.data(n).title.length() < 12 else 15)
		b.icon = Nations.flag(n)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 34)
		b.add_theme_constant_override("h_separation", 6)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.custom_minimum_size = Vector2(170, 34)
		if Nations.side[s] == n: _mark(b)
		g.add_child(b)
	v.add_child(g)
	v.add_child(_text(Nations.of(s).text, 15, FADED, 340))
	v.add_child(_rule("Size"))
	for q: Array in [["Generals", Nations.gens, 1, 6, "Every general leads his own units. The extra ones are led by the computer and fight beside " + ("you." if s == 0 else "their chief.")],
			["Units for each", Nations.troops, 3, 10, "Companies, squadrons and batteries under each general"]]:
		var r := _row(8)
		var l := _label(q[0], 20)
		l.tooltip_text = q[4]
		l.mouse_filter = MOUSE_FILTER_STOP
		r.add_child(l)
		r.add_child(_gap())
		r.add_child(_stepper(q[1][s], q[2], q[3], 1, func(x: int) -> void:
			q[1][s] = x
			_go("quick"), Callable(), 40))
		v.add_child(r)
	var r2 := _row(8)
	r2.add_child(_label("Men", 20))
	r2.add_child(_gap())
	r2.add_child(_label(_count(_men(s)), 26, RED, caps))
	v.add_child(r2)
	p.add_child(v)

func _count(n: int) -> String:
	return "%d %03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)

func _men(s: int) -> int:
	var all := 0
	for look: String in ["grenadier", "line", "light", "line", "hussar", "gunner", "line", "dragoon", "line", "line"].slice(0, Nations.troops[s]):
		all += {hussar = Config.RIDERS_PER_UNIT, dragoon = Config.RIDERS_PER_UNIT, gunner = Config.GUNS_PER_BATTERY * Config.CREW_PER_GUN, light = roundi(Nations.men * Config.LIGHT_MEN / float(Config.MEN_PER_UNIT))}.get(look, Nations.men)
	return all * int(Nations.gens[s])

func _nation(s: int, n: String) -> void:
	var old: String = Nations.side[s]
	if n == old: return
	if n == Nations.side[1 - s]:   # the two change places
		Nations.side[1 - s] = old
		Nations.side[s] = n
		menu.show_side(1 - s)
	else: Nations.side[s] = n
	menu.show_side(s)
	_go("quick")

func _middle() -> void:
	var p := _sheet(660)
	body.add_child(p)
	p.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	p.offset_bottom = -18
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BEGIN
	var v := _col(8)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 8)
	for q: Array in [["Men in a company", _stepper(Nations.men, 60, 240, 20, func(x: int) -> void:
				Nations.men = x
				_go("quick"), Callable(), 60)],
			["Field", _choice([["", "Any"], ["plains", "Grass plains"], ["hills", "Hills"], ["farmland", "Farmland"]], Nations.field, func(x: String) -> void:
				Nations.field = x
				_go("quick"))],
			["Season", _choice([[false, "Summer"], [true, "Winter"]], Nations.snow, func(x: bool) -> void:
				Nations.snow = x
				_go("quick"))],
			["Difficulty", _choice([[0, "Easy", "The enemy shoots worse, loses heart sooner and thinks slower"], [1, "Normal", "An even fight"], [2, "Hard", "The enemy shoots better, holds longer and thinks faster"]], Config.level, func(x: int) -> void:
				Config.level = x
				_go("quick"))]]:
		var l := _label(q[0], 20)
		l.size_flags_vertical = SIZE_SHRINK_CENTER
		g.add_child(l)
		if q[1] is HFlowContainer: q[1].custom_minimum_size.x = 450
		g.add_child(q[1])
	v.add_child(g)
	var all := _men(0) + _men(1)
	var w := _text("%s men on the field. %s" % [_count(all), "" if all <= 2000 else ("A big battle." if all <= 4000 else ("Heavy work for most computers." if all <= 7000 else "Very heavy. This is for finding the limit."))], 18, FADED if all <= 4000 else RED, 620)
	v.add_child(w)
	var r := _row(10)
	r.add_child(_button("Back", func() -> void:
		Nations.remember()
		_go("main"), 21))
	var m := _button("Frame counter: " + ("on" if Settings.V.meter else "off"), func() -> void:
		Settings.V.meter = not Settings.V.meter
		Settings.use()
		Settings.save()
		_go("quick"), 18)
	m.tooltip_text = "Shows frames a second and the number of men during the battle"
	r.add_child(m)
	r.add_child(_gap())
	var go := _button("To battle", _fight, 28, true)
	go.custom_minimum_size = Vector2(230, 52)
	r.add_child(go)
	v.add_child(r)
	p.add_child(v)

func _fight() -> void:
	Nations.remember()
	Battle.quick()
	await _wait("Forming the lines")
	get_tree().change_scene_to_file("res://main.tscn")

# ---------------------------------------------------------------- help

func _help() -> void:
	var p := _sheet(1180)
	body.add_child(p)
	var v := _col(8)
	v.add_child(_label("How to play a battle", 34, INK, caps))
	var two := _row(36)
	var keys := GridContainer.new()
	keys.columns = 2
	keys.add_theme_constant_override("h_separation", 16)
	for q: Array in Hud.KEYS:
		keys.add_child(_label(q[0], 17, RED))
		keys.add_child(_label(q[1], 17))
	two.add_child(keys)
	var tips := _col(3)
	for s: String in Hud.TIPS: tips.add_child(_text(s, 17, INK, 600) if s != "" else _label(" ", 8))
	two.add_child(tips)
	v.add_child(two)
	v.add_child(_text("The campaign shows its own instructions when you begin one, and later under Menu.", 17, FADED, 900))
	var back := _button("Back", func() -> void: _go("main"), 22, true)
	back.size_flags_horizontal = SIZE_SHRINK_BEGIN
	back.custom_minimum_size.x = 140
	v.add_child(back)
	p.add_child(v)
	p.reset_size()
	p.set_anchors_and_offsets_preset(PRESET_CENTER)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
