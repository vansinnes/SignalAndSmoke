class_name Desk extends Control
## All the papers on top of the map: the bar with money and goods, the sheet about whatever is chosen,
## the treasury, the foreign courts, letters, battles to decide and the news.

const INK := Color(0.17, 0.11, 0.07)
const FADED := Color(0.36, 0.27, 0.19)
const PAPER := Color(0.925, 0.865, 0.735)
const RED := Color(0.60, 0.13, 0.09)
const GREEN := Color(0.17, 0.38, 0.14)
const GOLD := Color(1, 0.82, 0.3)
var table: MapTable
var roman: Font
var italic: Font
var caps: Font
var bar: HBoxContainer
var left: PanelContainer       # about the chosen province, army or fleet
var book: PanelContainer       # treasury or courts
var page := ""                 # "", "treasury", "courts"
var court := "gb"              # nation shown in the courts
var modal: PanelContainer
var shade: ColorRect
var go: Button
var skip: Button
var news_box: VBoxContainer
var note := ""
var note_t := 0.0
var marked := {}               # units marked in the army sheet
var sound: AudioStreamPlayer

func setup(t: MapTable) -> void:
	table = t
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	roman = _with_fallback("fell")
	italic = _with_fallback("fell_italic")
	caps = _with_fallback("fell_sc")
	theme = _theme()
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _wood())
	top.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	top.custom_minimum_size.y = 62
	add_child(top)
	bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 14)
	top.add_child(bar)
	left = _sheet(390)
	left.position = Vector2(12, 74)
	add_child(left)
	book = _sheet(640)
	book.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	book.offset_top = 74
	book.offset_right = -12
	book.grow_horizontal = GROW_DIRECTION_BEGIN
	add_child(book)
	news_box = VBoxContainer.new()
	news_box.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	news_box.offset_left = 16
	news_box.offset_bottom = -12
	news_box.grow_vertical = GROW_DIRECTION_BEGIN
	news_box.add_theme_constant_override("separation", 1)
	news_box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(news_box)
	var corner := VBoxContainer.new()
	corner.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	corner.offset_right = -16
	corner.offset_bottom = -14
	corner.grow_horizontal = GROW_DIRECTION_BEGIN
	corner.grow_vertical = GROW_DIRECTION_BEGIN
	add_child(corner)
	skip = _button("Until there is news", func() -> void: table.end_week(8), 18)
	skip.tooltip_text = "Lets up to 8 weeks pass, but stops when something happens. (N)"
	corner.add_child(skip)
	go = _button("End the week", func() -> void: table.end_week(), 28, true)
	go.custom_minimum_size = Vector2(240, 60)
	go.tooltip_text = "Everyone moves, works and trades for one week. (Space)"
	corner.add_child(go)
	shade = ColorRect.new()
	shade.color = Color(0.02, 0.015, 0.01, 0.55)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(shade)
	modal = _sheet(760)
	modal.set_anchors_and_offsets_preset(PRESET_CENTER)
	modal.grow_horizontal = GROW_DIRECTION_BOTH
	modal.grow_vertical = GROW_DIRECTION_BOTH
	add_child(modal)
	for c: Control in [left, book, modal, shade, corner, top]: c.visible = false
	sound = AudioStreamPlayer.new()
	add_child(sound)

func _with_fallback(f: String) -> Font:
	var v := FontVariation.new()
	v.base_font = load("res://art/fonts/%s.ttf" % f)
	v.fallbacks = [ThemeDB.fallback_font]
	return v

func _box(c: Color, edge: Color, w := 1, pad := 10, round_ := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = edge
	s.set_border_width_all(w)
	s.set_corner_radius_all(round_)
	s.set_content_margin_all(pad)
	return s

func _wood() -> StyleBox:
	var s := _box(Color(0.10, 0.058, 0.032, 0.96), Color(0.62, 0.45, 0.18), 0, 8, 0)
	s.border_width_bottom = 2
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 8
	return s

func _sheet(w: float) -> PanelContainer:
	var p := PanelContainer.new()
	var s := _box(PAPER, Color(0.45, 0.30, 0.16), 2, 16, 3)
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 12
	s.shadow_offset = Vector2(3, 5)
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size.x = w
	p.mouse_filter = MOUSE_FILTER_STOP
	return p

func _theme() -> Theme:
	var t := Theme.new()
	t.default_font = roman
	t.default_font_size = 19
	t.set_color("font_color", "Label", INK)
	for q: Array in [["normal", Color(0.86, 0.77, 0.60), Color(0.50, 0.35, 0.18)], ["hover", Color(0.97, 0.88, 0.66), RED], ["pressed", Color(0.78, 0.66, 0.46), RED], ["disabled", Color(0.86, 0.80, 0.68, 0.5), Color(0.6, 0.5, 0.4, 0.5)]]:
		var s := _box(q[1], q[2], 1, 5, 2)
		s.content_margin_left = 9
		s.content_margin_right = 9
		s.content_margin_top = 2
		s.content_margin_bottom = 2
		t.set_stylebox(q[0], "Button", s)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", RED)
	t.set_color("font_pressed_color", "Button", RED)
	t.set_color("font_disabled_color", "Button", Color(FADED, 0.55))
	var tip := _box(Color(0.96, 0.91, 0.79), Color(0.45, 0.30, 0.16), 1, 8, 2)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font("font", "TooltipLabel", roman)
	t.set_font_size("font_size", "TooltipLabel", 17)
	var groove := _box(Color(0.55, 0.42, 0.26), Color(0.35, 0.24, 0.13), 1, 0, 3)
	groove.content_margin_top = 4
	groove.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", _box(Color(0.60, 0.13, 0.09), Color(0.35, 0.08, 0.05), 1, 4, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(Color(0.70, 0.18, 0.12), Color(0.35, 0.08, 0.05), 1, 4, 3))
	return t

# ---------------------------------------------------------------- small parts

func _label(s: String, size_ := 19, c := INK, f: Font = null) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", c)
	if f: l.add_theme_font_override("font", f)
	return l

func _text(s: String, size_ := 18, c := INK, w := 340.0) -> Label:
	var l := _label(s, size_, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = w
	return l

func _button(s: String, f: Callable, size_ := 18, strong := false) -> Button:
	var b := Button.new()
	b.text = s
	b.focus_mode = FOCUS_NONE
	b.add_theme_font_size_override("font_size", size_)
	if strong:
		b.add_theme_font_override("font", caps)
		for q: Array in [["normal", Color(0.50, 0.12, 0.08)], ["hover", Color(0.66, 0.18, 0.11)], ["pressed", Color(0.40, 0.09, 0.06)], ["disabled", Color(0.34, 0.24, 0.20, 0.8)]]: b.add_theme_stylebox_override(q[0], _box(q[1], Color(0.85, 0.65, 0.28), 2, 8, 3))
		for k: String in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(k, Color(1, 0.93, 0.76))
	b.pressed.connect(f)
	return b

func _row(sep := 8) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", sep)
	return r

func _col(sep := 5) -> VBoxContainer:
	var r := VBoxContainer.new()
	r.add_theme_constant_override("separation", sep)
	return r

func _gap() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.mouse_filter = MOUSE_FILTER_IGNORE
	return c

func _rule(s: String) -> Control:
	var v := _col(0)
	v.add_child(_label(s, 20, RED, caps))
	var r := ColorRect.new()
	r.color = Color(0.45, 0.30, 0.16, 0.6)
	r.custom_minimum_size.y = 1
	v.add_child(r)
	return v

func _flag(n: String, w := 42.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Nations.flag(n)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = Vector2(w, w * 0.667)
	t.size_flags_vertical = SIZE_SHRINK_CENTER
	return t

func _face(n: String, k: int, h := 150.0) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(Color(0.12, 0.07, 0.04), Color(0.80, 0.60, 0.26), 4, 0, 2))
	p.size_flags_vertical = SIZE_SHRINK_BEGIN
	p.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var t := TextureRect.new()
	t.texture = Pieces.portrait(n, k)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = Vector2(h * 0.8, h)
	p.add_child(t)
	return p

func _wipe(c: Control) -> void:
	for k in c.get_children():
		c.remove_child(k)
		k.queue_free()

func _cost(what: String) -> String:
	var c := Realm.price(what)
	var out := "%d money" % c.money
	for g: String in Realm.GOODS:
		if g != "food" and c.get(g, 0) > 0: out += ", %d %s" % [c[g], g]
	return out

func _signed(v: float) -> String:
	return ("+%d" if v >= 0 else "%d") % roundi(v) if absf(v) >= 9.5 or absf(v) < 0.05 else "%+.1f" % v

func busy() -> bool:
	return modal.visible

func over_ui() -> bool:
	return get_viewport().gui_get_hovered_control() != null

func toast(s: String) -> void:
	note = s
	note_t = 4.0

# ---------------------------------------------------------------- the bar

func start() -> void:
	bar.get_parent().visible = true
	go.get_parent().visible = true
	modal.visible = false
	shade.visible = false
	court = Realm.foes(Realm.S.me)[0] if Realm.foes(Realm.S.me).size() > 0 else ("gb" if Realm.S.me != "gb" else "fr")
	fill()
	_show_news(Realm.S.log.slice(-5).map(func(l: Array) -> Array: return [l[1], l[2], l[3]]))
	_next_matter()

func _bar_item(a: String, b: String, tip: String, bad := false) -> Control:
	var v := _col(-4)
	v.tooltip_text = tip
	v.mouse_filter = MOUSE_FILTER_STOP
	var x := _label(a, 21, Color(1, 0.93, 0.76))
	var y := _label(b, 15, Color(1, 0.55, 0.42) if bad else Color(0.80, 0.70, 0.50))
	for l: Label in [x, y]:
		l.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(l)
	return v

func fill() -> void:
	if Realm.S.is_empty(): return
	Realm.refresh(Realm.S.me)
	_wipe(bar)
	var me: String = Realm.S.me
	var N: Dictionary = Realm.S.nat[me]
	var L: Dictionary = N.last
	bar.add_child(_flag(me, 60))
	bar.add_child(_bar_item(Realm.title(me), Realm.date(), "Week %d of your rule" % (Realm.S.week + 1)))
	bar.add_child(_gap())
	var net: float = L.tax + L.customs + L.sales - L.army - L.works
	bar.add_child(_bar_item("Money  %d" % roundi(N.money), _signed(net) + " a week", "Taxes %d, customs %d, goods sold %d\nArmies and ships -%d, upkeep of works -%d" % [L.tax, L.customs, L.sales, L.army, L.works], net < 0))
	for g: String in Realm.GOODS:
		var d: float = L.goods[g] + L.moved.get(g, 0.0)
		bar.add_child(_bar_item("%s  %d" % [Realm.GOOD_NAMES[g], N.stock[g]], _signed(d) + " a week", {food = "Eaten by the people and the armies", lumber = "For buildings, guns and ships", iron = "For weapons and machines", coal = "Burnt by the iron works and the gun foundries", textiles = "For uniforms and sails, and good to sell"}[g], d < 0))
	var h := Realm.content(me)
	bar.add_child(_bar_item("People  %d%%" % roundi(h), Realm.feeling(h), "How content your people are, on average. Below 28% there are riots.", h < 45))
	bar.add_child(_gap())
	for q: Array in [["Generals", "generals", "Your generals, and officers who want an army (G)"], ["Treasury", "treasury", "Taxes, income and trade in goods (T)"], ["Foreign courts", "courts", "Alliances, trade treaties, war and peace (C)"]]:
		var b := _button(q[0], func() -> void: open_page(q[1]), 20)
		b.tooltip_text = q[2]
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		bar.add_child(b)
	var m := _button("Menu", _menu, 20)
	m.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.add_child(m)
	go.disabled = not table.can_end()
	skip.disabled = go.disabled
	_fill_left()
	_fill_book()

func open_page(p: String) -> void:
	page = "" if page == p else p
	_fill_book()

func key(k: int) -> void:
	if k == KEY_ESCAPE:
		if modal.visible: return
		if page != "": open_page(page)
		elif table.army != 0 or table.fleet != 0 or table.prov >= 0:
			table.army = 0
			table.fleet = 0
			table.prov = -1
			fill()
		else: _menu()
	elif modal.visible: return
	elif k == KEY_SPACE or k == KEY_ENTER: table.end_week()
	elif k == KEY_N: table.end_week(8)
	elif k == KEY_T: open_page("treasury")
	elif k == KEY_C: open_page("courts")
	elif k == KEY_G: open_page("generals")
	elif k == KEY_TAB:
		# from one of your armies to the next
		var mine: Array = Realm.S.armies.values().filter(func(a: Dictionary) -> bool: return a.nat == Realm.S.me)
		if mine.size() > 0:
			var i := -1
			for j in mine.size(): if mine[j].id == table.army: i = j
			table.select_army(mine[(i + 1) % mine.size()].id)

# ---------------------------------------------------------------- the sheet on the left

func _fill_left() -> void:
	_wipe(left)
	left.visible = true
	left.reset_size()
	if table.army != 0 and Realm.S.armies.has(table.army): left.add_child(_army_sheet(Realm.S.armies[table.army]))
	elif table.fleet != 0 and Realm.S.fleets.has(table.fleet): left.add_child(_fleet_sheet(Realm.S.fleets[table.fleet]))
	elif table.prov >= 0: left.add_child(_province_sheet(table.prov))
	else: left.visible = false
	left.reset_size()

func _army_sheet(a: Dictionary) -> Control:
	var v := _col()
	var mine: bool = a.nat == Realm.S.me
	var head := _row(12)
	head.add_child(_face(a.nat, a.face, 150))
	var t := _col(2)
	t.add_child(_label(a.leader, 27, INK, caps))
	var r := _row(6)
	r.add_child(_flag(a.nat, 30))
	r.add_child(_label("%s army" % Realm.PEOPLE[a.nat], 18, FADED, italic))
	t.add_child(r)
	t.add_child(_label("%d men, %d units" % [Realm.men(a.units), a.units.size()], 19))
	var how := _label(Realm.MANNERS[a.manner][0], 18, RED, italic)
	how.tooltip_text = Realm.MANNERS[a.manner][1]
	how.mouse_filter = MOUSE_FILTER_STOP
	t.add_child(how)
	if a.won > 0: t.add_child(_label("Battles won: %d" % a.won, 18, GREEN))
	var i := World.prov_at(a.pos)
	var where := "At sea" if a.ship != 0 else ("In %s" % World.prov[i].city if i >= 0 and World.city(i).distance_to(a.pos) < 10.0 else "Near %s" % Realm.near(a.pos))
	t.add_child(_label(where, 18, FADED))
	head.add_child(t)
	v.add_child(head)
	if mine:
		if a.path.size() > 0: v.add_child(_label("On the march" if a.ship == 0 else "Under sail", 18, FADED, italic))
		elif not a.has("told"): v.add_child(_text("Right-click on the map to march. Across water they need transport ships in a port.", 17, FADED, 350))
	var team := Realm.group(a).filter(func(b: Dictionary) -> bool: return b.id != a.id)
	if team.size() > 0:
		var line := _row(6)
		line.add_child(_label("Marches with", 18, GREEN, italic))
		for b: Dictionary in team: line.add_child(_button(b.leader, func() -> void: table.select_army(b.id), 17))
		v.add_child(line)
		v.add_child(_label("Together %d men" % Realm.men(Realm.team(a)), 17, FADED))
	v.add_child(_rule("Units"))
	for u: Dictionary in a.units:
		var line := _row(6)
		var full: int = Realm.TROOP[u.look].men
		var what: String = "%s  %d" % [u.name, u.n] if mine else "%s  about %d" % [Realm.TROOP[u.look].name, maxi(10, roundi(u.n / 20.0) * 20)]
		if mine:
			var b := CheckBox.new()
			b.button_pressed = marked.has(u.name)
			b.focus_mode = FOCUS_NONE
			b.toggled.connect(func(on: bool) -> void:
				if on: marked[u.name] = true
				else: marked.erase(u.name))
			line.add_child(b)
		line.add_child(_label(what, 18))
		line.add_child(_gap())
		if u.xp >= 1.0: line.add_child(_label("veterans" if u.xp >= 2.5 else "seasoned", 16, GREEN, italic))
		var bar_ := ProgressBar.new()
		bar_.show_percentage = false
		bar_.custom_minimum_size = Vector2(64, 8)
		bar_.size_flags_vertical = SIZE_SHRINK_CENTER
		bar_.value = 100.0 * u.n / full
		bar_.add_theme_stylebox_override("fill", _box(GREEN if u.n > full * 0.6 else RED, INK, 0, 0, 1))
		bar_.add_theme_stylebox_override("background", _box(Color(0.7, 0.6, 0.45), INK, 0, 0, 1))
		line.add_child(bar_)
		line.tooltip_text = "%s, %d of %d men" % [Realm.TROOP[u.look].name, u.n, full]
		v.add_child(line)
	if not mine:
		var o: String = a.nat
		v.add_child(_label("At war with you" if Realm.at_war(o, Realm.S.me) else ("Your ally" if Realm.allied(o, Realm.S.me) else "Neutral"), 19, RED if Realm.at_war(o, Realm.S.me) else (GREEN if Realm.allied(o, Realm.S.me) else FADED), italic))
		return v
	var act := HFlowContainer.new()
	act.add_theme_constant_override("h_separation", 6)
	act.add_theme_constant_override("v_separation", 6)
	if a.path.size() > 0 and a.ship == 0: act.add_child(_button("Halt", func() -> void:
		Realm.halt(a)
		fill()))
	if a.ship == 0 and a.units.size() > 1: 
		var b := _button("Detach marked", func() -> void: _detach(a))
		b.tooltip_text = "The marked units form an army of their own under another general"
		act.add_child(b)
	var home: bool = i >= 0 and Realm.S.prov[i].owner == Realm.S.me and World.city(i).distance_to(a.pos) < 12.0 and a.ship == 0
	if home:
		if Realm.S.prov[i].garrison.size() > 0 and a.units.size() < Realm.STACK: act.add_child(_button("Take in the garrison (%d)" % Realm.S.prov[i].garrison.size(), func() -> void:
			while Realm.S.prov[i].garrison.size() > 0 and a.units.size() < Realm.STACK: a.units.append(Realm.S.prov[i].garrison.pop_front())
			fill()))
		act.add_child(_button("Leave marked as garrison", func() -> void:
			for u: Dictionary in a.units.duplicate():
				if marked.has(u.name) and Realm.S.prov[i].garrison.size() < Realm.STACK:
					a.units.erase(u)
					Realm.S.prov[i].garrison.append(u)
			marked.clear()
			if a.units.is_empty(): Realm.disband(a)
			table.restock()
			fill()))
	if team.size() > 0 and a.ship == 0: act.add_child(_button("Go separate ways", func() -> void:
		Realm.part(a)
		fill()))
	for b: Dictionary in Realm.S.armies.values():
		if b.id == a.id or b.nat != a.nat or b.ship != 0 or a.ship != 0 or b.pos.distance_to(a.pos) > 45.0: continue
		if not b in team and Realm.group(a).size() + Realm.group(b).size() <= Realm.TOGETHER:
			var q := _button("March together with %s" % b.leader, func() -> void:
				toast(Realm.join_up(Realm.group(a)[0], Realm.group(b)[0]))
				table.restock()
				fill())
			q.tooltip_text = "Two generals, one big army. They march and fight together, each leading his own men"
			act.add_child(q)
		if b.pos.distance_to(a.pos) < 18.0 and a.units.size() + b.units.size() <= Realm.STACK:
			var m := _button("Take over %s's units" % b.leader, func() -> void:
				Realm.merge(a, b)
				table.restock()
				fill())
			m.tooltip_text = "%s then waits for a new army" % b.leader
			act.add_child(m)
	v.add_child(act)
	return v

func _detach(a: Dictionary) -> void:
	var out: Array = a.units.filter(func(u: Dictionary) -> bool: return marked.has(u.name))
	if out.is_empty() or out.size() == a.units.size():
		toast("Mark some of the units first, but not all")
		return
	if Realm.S.nat[Realm.S.me].staff.is_empty():
		toast("You have no general to spare. Hire one on the Generals page")
		return
	for u: Dictionary in out: a.units.erase(u)
	marked.clear()
	var b := Realm.raise(a.nat, a.pos, out)
	table.restock()
	table.select_army(b.id)

func _fleet_sheet(f: Dictionary) -> Control:
	var v := _col()
	var r := _row(8)
	r.add_child(_flag(f.nat, 40))
	r.add_child(_label("Transport ships", 25, INK, caps))
	v.add_child(r)
	v.add_child(_label("%d ships, room for %d units" % [f.ships, f.ships * Realm.SHIP.carry], 19))
	if f.nat == Realm.S.me: v.add_child(_text("They carry no guns. Send an army to a place across the water and it boards them by itself. Right-click on the sea or a port to move the empty ships.", 17, FADED, 350))
	return v

func _province_sheet(i: int) -> Control:
	var p: Dictionary = Realm.S.prov[i]
	var W: Dictionary = World.prov[i]
	var mine: bool = p.owner == Realm.S.me
	var v := _col(4)
	var r := _row(8)
	r.add_child(_flag(p.owner, 44))
	var t := _col(-4)
	t.add_child(_label(W.name, 25, INK, caps))
	t.add_child(_label("%s, %s%s" % [W.city, Realm.title(p.owner), "" if p.core == p.owner else " (once %s)" % Realm.title(p.core)], 17, FADED, italic))
	r.add_child(t)
	v.add_child(r)
	var known := mine or Realm.allied(p.owner, Realm.S.me)
	v.add_child(_label("%s thousand people" % _thousands(p.people), 18))
	if not known:
		v.add_child(_text("You have no reports from inside this province.", 17, FADED, 350))
		if Realm.sees(Realm.S.me, World.city(i)) and p.garrison.size() > 0: v.add_child(_label("A garrison of %d units" % p.garrison.size(), 18, RED))
		v.add_child(_button("The court of %s" % Realm.title(p.owner), func() -> void:
			court = p.owner
			page = "courts"
			_fill_book()))
		return v
	var work := Realm.jobs(i) / maxf(Realm.workers(i), 1.0)
	v.add_child(_label("%d%% of the workers have jobs in industry" % roundi(work * 100), 17, FADED))
	var mood := _row(6)
	mood.add_child(_label("%s, %d%%" % [Realm.feeling(p.happy), roundi(p.happy)], 19, GREEN if p.happy > 62 else (INK if p.happy > 45 else RED)))
	var goal := Realm.mood_goal(i)
	mood.add_child(_label("rising" if goal > p.happy + 2 else ("falling" if goal < p.happy - 2 else "steady"), 16, FADED, italic))
	mood.tooltip_text = "\n".join(Realm.mood(i).map(func(m: Array) -> String: return "%s  %s" % [_signed(m[0]), m[1]])) + "\nHeading for %d%%" % roundi(goal)
	mood.mouse_filter = MOUSE_FILTER_STOP
	v.add_child(mood)
	if p.quiet > 0: v.add_child(_label("Riots! Work starts again in %s" % Realm.weeks(p.quiet), 18, RED))
	if not p.siege.is_empty(): v.add_child(_label("The enemy is in the streets", 18, RED))
	v.add_child(_rule("Work"))
	for k: String in Realm.BUILD:
		var most := Realm.most(i, k)
		if most == 0 and p.b[k] == 0: continue
		var B: Dictionary = Realm.BUILD[k]
		var line := _row(6)
		var a := _label("%s %d/%d" % [B.name, p.b[k], most], 18)
		a.custom_minimum_size.x = 158
		line.add_child(a)
		if B.good != "": line.add_child(_label("%s %s" % [_signed(Realm.yields(i, k)), B.good], 16, FADED))
		line.add_child(_gap())
		line.tooltip_text = B.text + "\nEach level employs %d thousand people%s" % [B.work, " and gives %.1f %s a week" % [Realm.yields(i, k, 1), B.good] if B.good != "" else ""]
		line.mouse_filter = MOUSE_FILTER_STOP
		if mine and p.b[k] + p.works.filter(func(w: Dictionary) -> bool: return w.what == k).size() < most:
			var b := _button("Build", func() -> void:
				var no := Realm.start_work(i, k)
				if no != "": toast(no)
				fill(), 17)
			b.tooltip_text = "%s\n%s\n%s" % [B.text, _cost(k), Realm.weeks(B.weeks)]
			b.disabled = Realm.can_pay(p.owner, k) != ""
			line.add_child(b)
		v.add_child(line)
	_queue(v, i, "works", mine)
	if mine and p.b.barracks > 0 or p.b.port > 0 and mine:
		v.add_child(_rule("Recruit"))
		var f := HFlowContainer.new()
		f.add_theme_constant_override("h_separation", 5)
		f.add_theme_constant_override("v_separation", 5)
		f.custom_minimum_size.x = 350
		for k: String in Realm.TROOP.keys() + ["ship"]:
			if k == "ship" and p.b.port < 1 or k != "ship" and p.b.barracks < Realm.TROOP[k].level: continue
			var nm: String = "Transport ship" if k == "ship" else Realm.TROOP[k].name
			var b := _button(nm, func() -> void:
				var no := Realm.train(i, k)
				if no != "": toast(no)
				fill(), 17)
			b.tooltip_text = "%s%s\n%s, then %.1f money a week" % ["" if k == "ship" else "%d men. " % Realm.TROOP[k].men, _cost(k), Realm.weeks(Realm.price(k).weeks), Realm.price(k).keep] + ("\nCarries two units, has no guns" if k == "ship" else "")
			b.disabled = Realm.can_pay(p.owner, k) != ""
			f.add_child(b)
		v.add_child(f)
		_queue(v, i, "drill", mine)
	if p.garrison.size() > 0:
		v.add_child(_rule("Garrison"))
		v.add_child(_text(", ".join(p.garrison.map(func(u: Dictionary) -> String: return "%s (%d)" % [u.name, u.n])), 17, INK, 350))
		if mine:
			var staff: Array = Realm.S.nat[Realm.S.me].staff
			v.add_child(_label("Raise an army under", 17, FADED, italic) if staff.size() > 0 else _text("You need a general who is free to lead them. Hire one on the Generals page.", 17, FADED, 350))
			var b := HFlowContainer.new()
			b.add_theme_constant_override("h_separation", 5)
			b.custom_minimum_size.x = 350
			for who: Dictionary in staff:
				var q := _button(who.leader, func() -> void:
					var a := Realm.raise(Realm.S.me, World.city(i), p.garrison.duplicate(), who)
					p.garrison.clear()
					table.restock()
					table.select_army(a.id))
				q.tooltip_text = Realm.MANNERS[who.manner][1]
				b.add_child(q)
			v.add_child(b)
	return v

func _queue(v: Control, i: int, list: String, mine: bool) -> void:
	var l: Array = Realm.S.prov[i][list]
	var p_: Dictionary = Realm.S.prov[i]
	for k in l.size():
		var w: Dictionary = l[k]
		var line := _row(6)
		var nm: String = "Transport ship" if w.what == "ship" else (Realm.BUILD[w.what].name if list == "works" else Realm.TROOP[w.what].name)
		line.add_child(_label("%s: %s" % [nm, Realm.weeks(w.left) + " left" if list == "works" or w.left < w.of or k < (p_.b.port if w.what == "ship" else p_.b.barracks) else "waiting"], 17, GREEN, italic))
		line.add_child(_gap())
		if mine:
			var b := _button("Cancel", func() -> void:
				Realm.call_off(i, list, k)
				fill(), 15)
			line.add_child(b)
		v.add_child(line)

func _thousands(x: float) -> String:
	var n := roundi(x)
	return "%d %03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)

# ---------------------------------------------------------------- treasury and courts

func _fill_book() -> void:
	_wipe(book)
	book.visible = page != ""
	if page != "":
		var c := _treasury() if page == "treasury" else (_courts() if page == "courts" else _generals())
		# long pages scroll, so that they never cover the buttons in the corner
		var s := ScrollContainer.new()
		s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		s.add_child(c)
		book.add_child(s)
		var h := c.get_combined_minimum_size().y
		s.custom_minimum_size = Vector2(606, minf(h, size.y - 240.0))
	book.reset_size()

func _money_line(g: GridContainer, a: String, b: float, strong := false) -> void:
	g.add_child(_label(a, 19 if not strong else 21, INK, caps if strong else null))
	var l := _label(_signed(b), 19 if not strong else 21, RED if b < 0 else GREEN)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.custom_minimum_size.x = 80
	g.add_child(l)

func _treasury() -> Control:
	var me: String = Realm.S.me
	var N: Dictionary = Realm.S.nat[me]
	var L: Dictionary = N.last
	var v := _col(8)
	v.add_child(_label("The Treasury", 30, INK, caps))
	v.add_child(_rule("Taxes"))
	var line := _row(12)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = Realm.TAX_MAX * 100.0
	s.step = 1
	s.value = N.tax * 100.0
	s.custom_minimum_size = Vector2(330, 26)
	s.size_flags_vertical = SIZE_SHRINK_CENTER
	s.focus_mode = FOCUS_NONE
	var what := _label("", 19)
	var effect := _text("", 18, FADED, 590)
	var tell := func() -> void:
		var pay := 0.0
		var goal := 0.0
		var w := 0.0
		for i: int in Realm.lands(me):
			pay += Realm.taxes(i, N.tax)
			goal += Realm.mood_goal(i) * Realm.S.prov[i].people
			w += Realm.S.prov[i].people
		what.text = "%d%%   gives %d a week" % [roundi(N.tax * 100), pay * Realm.grip(me)]
		var h := goal / maxf(w, 1.0)
		effect.text = "The people are %s now (%d%%). With this tax they will become %s (%d%%)." % [Realm.feeling(Realm.content(me)).to_lower(), Realm.content(me), Realm.feeling(h).to_lower(), h]
		effect.add_theme_color_override("font_color", RED if h < 45 else FADED)
	s.value_changed.connect(func(x: float) -> void:
		N.tax = x / 100.0
		tell.call())
	s.drag_ended.connect(func(_c: bool) -> void: fill.call_deferred())
	tell.call()
	line.add_child(s)
	line.add_child(what)
	v.add_child(line)
	v.add_child(effect)
	var two := _row(36)
	var g := GridContainer.new()
	g.columns = 2
	_money_line(g, "Taxes", L.tax)
	_money_line(g, "Customs from trade", L.customs)
	_money_line(g, "Goods sold and bought", L.sales)
	_money_line(g, "Armies and ships", -L.army)
	_money_line(g, "Upkeep of works", -L.works)
	_money_line(g, "Each week", L.tax + L.customs + L.sales - L.army - L.works, true)
	two.add_child(g)
	var pr := _col(3)
	pr.add_child(_label("Trade treaties", 20, RED, caps))
	var ps := Realm.partners(me)
	for o: String in ps.slice(0, 7):
		var r := _row(6)
		r.add_child(_flag(o, 24))
		r.add_child(_label("%s  +%.1f" % [Realm.title(o), Realm.customs(me, o)], 17))
		pr.add_child(r)
	if ps.size() > 7: pr.add_child(_label("and %d more" % (ps.size() - 7), 16, FADED))
	if ps.is_empty(): pr.add_child(_text("None yet. Write to a foreign court.", 17, FADED, 220))
	two.add_child(pr)
	v.add_child(two)
	v.add_child(_rule("Goods"))
	var t := GridContainer.new()
	t.columns = 5
	t.add_theme_constant_override("h_separation", 22)
	for h: String in ["", "In store", "Made less used", "Traded", "Orders to the merchants"]: t.add_child(_label(h, 16, FADED, italic))
	for k: String in Realm.GOODS:
		t.add_child(_label(Realm.GOOD_NAMES[k], 20))
		t.add_child(_label(str(roundi(N.stock[k])), 20))
		var d: float = L.goods[k]
		t.add_child(_label(_signed(d), 20, RED if d < 0 else GREEN))
		t.add_child(_label(_signed(L.moved.get(k, 0.0)), 20, FADED))
		var deal: int = N.deal[k]
		var b := _button({0: "As they see fit", 1: "Sell what we can", -1: "Buy more", 2: "Keep everything"}[deal], func() -> void:
			N.deal[k] = {0: 1, 1: -1, -1: 2, 2: 0}[deal]
			_fill_book(), 17)
		b.tooltip_text = "As they see fit: they sell when the stores are full and buy when they are nearly empty.\nSell what we can: everything above a small reserve.\nBuy more: up to 500, at a higher price.\nKeep everything: no trade.\nOnly nations you have a trade treaty with buy and sell."
		b.custom_minimum_size.x = 170
		t.add_child(b)
	v.add_child(t)
	return v

func _generals() -> Control:
	var me: String = Realm.S.me
	var N: Dictionary = Realm.S.nat[me]
	var v := _col(8)
	v.add_child(_label("Generals", 30, INK, caps))
	v.add_child(_text("Each army needs a general. He wants %d money a week. Armies in the same place can march together, three at the most, and fight side by side." % Realm.PAY, 17, FADED, 600))
	v.add_child(_rule("In the field"))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 8)
	for a: Dictionary in Realm.S.armies.values():
		if a.nat == me: g.add_child(_officer(a, "%d men, %s" % [Realm.men(a.units), "at sea" if a.ship != 0 else "near " + Realm.near(a.pos)], "Show", func() -> void: table.select_army(a.id)))
	v.add_child(g)
	if N.staff.size() > 0:
		v.add_child(_rule("Waiting for an army"))
		var s := GridContainer.new()
		s.columns = 3
		s.add_theme_constant_override("h_separation", 12)
		for q: Dictionary in N.staff: s.add_child(_officer(q, Realm.MANNERS[q.manner][1], "", Callable()))
		v.add_child(s)
		v.add_child(_text("Give him units: choose a province with a garrison, or detach units from an army.", 16, FADED, 600))
	v.add_child(_rule("Officers who want an army"))
	var h := GridContainer.new()
	h.columns = 3
	h.add_theme_constant_override("h_separation", 12)
	for k in N.market.size(): h.add_child(_officer(N.market[k], Realm.MANNERS[N.market[k].manner][1], "Hire for %d" % Realm.HIRE, func() -> void:
		var no := Realm.hire(k)
		if no != "": toast(no)
		fill()))
	v.add_child(h)
	if N.market.is_empty(): v.add_child(_label("New names come every fourth week.", 17, FADED))
	return v

func _officer(q: Dictionary, about: String, button: String, f: Callable) -> Control:
	var r := _row(8)
	r.add_child(_face(Realm.S.me, q.face, 92))
	var c := _col(0)
	c.add_child(_label(q.leader, 19, INK, caps))
	c.add_child(_label(Realm.MANNERS[q.manner][0], 16, RED, italic))
	c.add_child(_text(about, 14, FADED, 118))
	if button != "": c.add_child(_button(button, f, 16))
	r.add_child(c)
	return r

func _courts() -> Control:
	var me: String = Realm.S.me
	var v := _col(8)
	v.add_child(_label("Foreign Courts", 30, INK, caps))
	var two := _row(16)
	var list := _col(3)
	for o: String in Realm.nations():
		if o == me: continue
		var t := Realm.pact(me, o)
		var r := _row(6)
		var b := _button(Realm.title(o), func() -> void:
			court = o
			_fill_book(), 18)
		b.custom_minimum_size.x = 160
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if o == court: b.add_theme_stylebox_override("normal", _box(Color(0.98, 0.90, 0.66), RED, 2, 4, 2))
		b.disabled = not Realm.S.nat[o].alive
		r.add_child(_flag(o, 30))
		r.add_child(b)
		var st: String = "gone" if not Realm.S.nat[o].alive else ("War" if t.war else ("Ally" if t.ally else ("Trade" if t.trade else "")))
		r.add_child(_label(st, 16, RED if t.war else (GREEN if t.ally else FADED), italic))
		list.add_child(r)
	two.add_child(list)
	var o := court
	var N: Dictionary = Realm.S.nat[o]
	var t := Realm.pact(me, o)
	var c := _col(5)
	c.custom_minimum_size.x = 350
	var head := _row(12)
	head.add_child(_face(o, 0, 160))
	var tx := _col(1)
	tx.add_child(_text(Realm.RULER[o], 22, INK, 200))
	tx.add_child(_label(Realm.title(o), 18, FADED, italic))
	var rel: float = t.rel
	tx.add_child(_label("%s (%+d)" % ["Devoted" if rel > 60 else ("Friendly" if rel > 25 else ("Cool" if rel > -25 else ("Hostile" if rel > -60 else "Sworn enemy"))), roundi(rel)], 18, GREEN if rel > 25 else (RED if rel < -25 else INK)))
	var k := Realm.might(o) / maxf(Realm.might(me), 0.5)
	tx.add_child(_label("Army: %s" % ("far stronger than yours" if k > 1.8 else ("stronger than yours" if k > 1.2 else ("like yours" if k > 0.8 else ("weaker than yours" if k > 0.45 else "no match for you")))), 17, FADED))
	tx.add_child(_label("Provinces: %d" % Realm.lands(o).size(), 17, FADED))
	head.add_child(tx)
	c.add_child(head)
	var fr := Realm.friends(o).map(func(q: String) -> String: return Realm.title(q))
	var fo := Realm.foes(o).map(func(q: String) -> String: return Realm.title(q))
	c.add_child(_text("Allies: " + (", ".join(fr) if fr.size() > 0 else "none"), 17, GREEN, 340))
	c.add_child(_text("At war with: " + (", ".join(fo) if fo.size() > 0 else "nobody"), 17, RED, 340))
	if N.alive:
		if t.war:
			var w := Realm.would(o, me, "peace")
			c.add_child(_offer("Sue for peace", "Both sides keep the land they hold. %s %s." % [Realm.title(o), w[1]], func() -> void: _ask(o, "peace")))
			var sum: float = roundf(maxf(200.0, Realm.S.nat[me].last.tax * 5.0) / 50.0) * 50.0
			var w2 := Realm.would(o, me, "peace", sum)
			if w[0] <= 0.0 and Realm.S.nat[me].money >= sum: c.add_child(_offer("Peace for %d money" % sum, "You pay to end the war. %s %s." % [Realm.title(o), w2[1]], func() -> void: _ask(o, "peace", sum)))
			var ask := roundf(maxf(150.0, N.last.get("tax", 50.0) * 4.0) / 50.0) * 50.0
			var w3 := Realm.would(o, me, "peace", -ask)
			if w[0] > 14.0: c.add_child(_offer("Demand %d money for peace" % ask, "%s %s." % [Realm.title(o), w3[1]], func() -> void: _ask(o, "peace", -ask)))
		else:
			if not t.trade: c.add_child(_offer("Propose a trade treaty", "Customs for both, and goods can be bought and sold. %s %s." % [Realm.title(o), Realm.would(o, me, "trade")[1]], func() -> void: _ask(o, "trade")))
			else: c.add_child(_offer("End the trade treaty", "Worth %.1f a week to you." % Realm.customs(me, o), func() -> void:
				Realm.break_off(me, o, "trade")
				table._traders()
				fill()))
			if not t.ally: c.add_child(_offer("Propose an alliance", "Allies let each other's armies through and join when one is attacked. %s %s." % [Realm.title(o), Realm.would(o, me, "ally")[1]], func() -> void: _ask(o, "ally")))
			else: c.add_child(_offer("Leave the alliance", "They won't forget it soon.", func() -> void:
				Realm.break_off(me, o, "ally")
				table.recolour()
				fill()))
			if not t.war:
				var gift := 200.0
				c.add_child(_offer("Send a gift of %d money" % gift, "Improves relations.", func() -> void:
					if Realm.S.nat[me].money < gift: toast("Not enough money")
					else:
						Realm.S.nat[me].money -= gift
						N.money += gift
						t.rel = minf(100.0, t.rel + clampf(gift / maxf(N.last.get("tax", 60.0), 30.0) * 6.0, 3.0, 14.0))
					fill()))
			if not t.ally:
				var left_: int = int(t.truce) - Realm.S.week
				var b := _button("Declare war", func() -> void: _confirm_war(o), 19)
				b.add_theme_color_override("font_color", RED)
				b.disabled = left_ > 0
				b.tooltip_text = "The peace treaty holds for %s more" % Realm.weeks(left_) if left_ > 0 else "Their allies will come to their aid"
				c.add_child(b)
	two.add_child(c)
	v.add_child(two)
	return v

func _offer(s: String, tip: String, f: Callable) -> Control:
	var v := _col(0)
	v.add_child(_button(s, f, 19))
	v.add_child(_text(tip, 16, FADED, 340))
	return v

func _ask(o: String, what: String, money := 0.0) -> void:
	var me: String = Realm.S.me
	if Realm.would(o, me, what, money)[0] > 0.0:
		if what == "peace": Realm.make_peace(me, o, money)
		else: Realm.agree(me, o, what)
		_show_news(Realm.news.slice(-1))
		table.recolour()
		table.restock()
		table._traders()
	else:
		Realm.pact(me, o).rel -= 1.0
		toast("%s declines" % Realm.RULER[o])
	fill()

func _confirm_war(o: String) -> void:
	var with := Realm.friends(o).filter(func(f: String) -> bool: return f != Realm.S.me).map(func(f: String) -> String: return Realm.title(f))
	_ask_box("War with %s?" % Realm.title(o), "This can't be taken back with a word. %s" % ("They stand alone." if with.is_empty() else "%s will stand with them." % ", ".join(with)), o, 0, [["To arms!", func() -> void:
		_shut()
		Realm.declare(Realm.S.me, o)
		_show_news(Realm.news.slice(-4))
		table.recolour()
		table._traders()
		fill()
		_next_matter()], ["Not today", _shut]])

# ---------------------------------------------------------------- letters and decisions

func _open(c: Control) -> void:
	_wipe(modal)
	modal.add_child(c)
	modal.visible = true
	shade.visible = true
	modal.reset_size()
	modal.set_anchors_and_offsets_preset(PRESET_CENTER)

func _shut() -> void:
	modal.visible = false
	shade.visible = false

func _ask_box(title: String, text: String, nat: String, face: int, answers: Array) -> void:
	var r := _row(20)
	r.add_child(_face(nat, face, 260))
	var v := _col(12)
	v.add_child(_label(title, 32, INK, caps))
	v.add_child(_text(text, 21, INK, 470))
	var b := _row(10)
	for a: Array in answers: b.add_child(_button(a[0], a[1], 22, a == answers[0]))
	v.add_child(b)
	r.add_child(v)
	_open(r)

func morning() -> void:
	fill()
	_show_news(Realm.news)
	_next_matter()

## Battles first, then the letters, one at a time.
func _next_matter() -> void:
	_shut()
	go.disabled = not table.can_end()
	skip.disabled = go.disabled
	if Realm.S.fights.size() > 0: _battle(Realm.S.fights[0])
	elif Realm.S.mail.size() > 0: _letter(Realm.S.mail.pop_front())
	else: fill()

func _letter(m: Dictionary) -> void:
	var me: String = Realm.S.me
	var o: String = m.get("from", me)
	var done := func() -> void:
		table.recolour()
		table.restock()
		table._traders()
		_next_matter()
	match str(m.kind):
		"peace", "trade", "ally":
			if m.kind == "peace" and not Realm.at_war(me, o) or m.kind != "peace" and (Realm.at_war(me, o) or Realm.pact(me, o)[m.kind]):
				_next_matter()
				return
			var s: String = {peace = "%s has had enough of this war and offers peace. Both sides keep the land they hold.", trade = "%s proposes a trade treaty. It is worth about " + "%.1f" % Realm.customs(me, o) + " money a week, and goods can be bought and sold between you.", ally = "%s proposes an alliance. You let each other's armies through, and stand together when one is attacked."}[m.kind] % Realm.RULER[o]
			_ask_box("A letter from %s" % Realm.title(o), s, o, 0, [["Accept", func() -> void:
				if m.kind == "peace": Realm.make_peace(o, me)
				else: Realm.agree(o, me, m.kind)
				done.call()], ["Decline", func() -> void:
				Realm.pact(me, o).rel -= 3.0
				done.call()]])
		"join":
			if Realm.at_war(me, m.foe) or not Realm.allied(me, o):
				_next_matter()
				return
			_ask_box("Your ally calls", "%s is at war with %s and calls on you to keep your word." % [Realm.title(o), Realm.the(m.foe)], o, 0, [["Go to war", func() -> void:
				Realm._to_war(me, m.foe)
				Realm.pact(me, o).rel += 8.0
				Realm.say("You go to war with %s" % Realm.the(m.foe), Color(1, 0.6, 0.4))
				done.call()], ["Break the alliance", func() -> void:
				Realm.break_off(me, o, "ally")
				done.call()]])
		"victory": _ask_box("Master of Europe", "Four of the great capitals are yours. No one can stand against %s now. The campaign is won, but you may rule on for as long as you like." % Realm.the(me), me, 0, [["Rule on", done]])
		"defeat": _ask_box("The end", "Your last province has fallen. Others will draw the map of Europe.", me, 0, [["Main menu", func() -> void: get_tree().change_scene_to_file("res://menu.tscn")]])
		_: _next_matter()

func _battle(f: Dictionary) -> void:
	var me: String = Realm.S.me
	if Realm.side_of(f.a) == "" or Realm.side_of(f.d) == "" or Realm.units_of(f.a).is_empty() or Realm.units_of(f.d).is_empty():
		Realm.S.fights.erase(f)
		_next_matter()
		return
	table.fly_to(f.pos)
	var v := _col(12)
	v.custom_minimum_size.x = 860
	var first := Realm.side_of(f.a) == me
	var title := _label("The Battle of %s" % Realm.near(f.pos), 38, INK, caps)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var k := World.kind_at(f.pos)
	var sub := _label("%s, %s%s" % [World.LAND.get(k, "open fields").capitalize(), Realm.date(), ", in the snow" if Realm.winter() and f.pos.y < 1500.0 else ""], 20, FADED, italic)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var row := _row(20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for k_: String in (["as", "ds"] if first else ["ds", "as"]):
		var c := _col(8)
		c.custom_minimum_size.x = 410
		var all := 0
		for id: int in f[k_]: if Realm.side_of(id) != "": all += Realm.men(Realm.units_of(id))
		var n0 := Realm.side_of(f[k_][0])
		var top := _row(8)
		top.add_child(_flag(n0, 40))
		top.add_child(_label("%s, %d men" % [Realm.title(n0), all], 24, INK, caps))
		c.add_child(top)
		for id: int in f[k_]:
			var n := Realm.side_of(id)
			if n == "": continue
			var h := _row(12)
			h.add_child(_face(n, Realm.S.armies[id].face if id > 0 else 0, 178 if f[k_].size() == 1 else 104))
			var tx := _col(1)
			tx.add_child(_label(Realm.S.armies[id].leader if id > 0 else "The garrison", 22, INK, caps))
			var role := ("You lead these men" if id == f[k_][0] else "He leads his own men beside you") if k_ == ("as" if first else "ds") else ""
			if role != "" and f[k_].size() > 1: tx.add_child(_label(role, 16, GREEN, italic))
			var us := Realm.units_of(id)
			var count := {}
			for u: Dictionary in us: count[u.look] = count.get(u.look, 0) + 1
			var list := count.keys().map(func(q: String) -> String: return "%d × %s" % [count[q], Realm.TROOP[q].name])
			tx.add_child(_text("%d men: " % Realm.men(us) + ", ".join(list), 16, FADED, 280 if f[k_].size() > 1 else 240))
			h.add_child(tx)
			c.add_child(h)
		row.add_child(c)
	v.add_child(row)
	var odds := Realm.odds(f)
	if not first: odds = 1.0 - odds
	var say := _label("Your officers think %s." % ("victory is certain" if odds > 0.85 else ("we should win" if odds > 0.62 else ("it could go either way" if odds > 0.4 else ("the odds are against us" if odds > 0.2 else "we can't win this in the open")))), 21, INK, italic)
	say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(say)
	var b := _row(12)
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	var lead := _button("Take the field", func() -> void:
		_open(_label("Forming the lines...", 30, INK, caps))
		table.fight(f), 25, true)
	lead.tooltip_text = "Command the battle yourself"
	b.add_child(lead)
	var auto := _button("Leave it to the officers", func() -> void:
		Realm.S.fights.erase(f)
		Realm.settle(f)
		_after_battle(), 21)
	auto.tooltip_text = "About %d%% chance to win" % roundi(odds * 100)
	b.add_child(auto)
	var id: int = f.a if first else f.d
	if id > 0:
		var back := _button("Fall back", func() -> void:
			Realm.S.fights.erase(f)
			Realm.avoid(f)
			_after_battle(), 21)
		back.tooltip_text = "Avoid the battle. You lose some stragglers"
		b.add_child(back)
	v.add_child(b)
	_open(v)

func _after_battle() -> void:
	Realm.save()
	table.restock()
	table.recolour()
	_show_news(Realm.news.slice(-3))
	_next_matter()

# ---------------------------------------------------------------- news

func matters(n: Array) -> bool:
	var me := Realm.title(Realm.S.me)
	return n[2] != Vector2.INF and (n[1] != Color(0.9, 0.82, 0.68)) or me in n[0]

func _show_news(l: Array) -> void:
	for n: Array in l:
		var b := _button(n[0], func() -> void: table.fly_to(n[2]), 18)
		for k: String in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, _box(Color(0.07, 0.04, 0.025, 0.86 if k != "hover" else 0.96), Color(0.6, 0.45, 0.2, 0.5), 0, 4, 2))
		b.add_theme_color_override("font_color", n[1])
		b.add_theme_color_override("font_hover_color", Color(1, 1, 0.9))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = SIZE_SHRINK_BEGIN
		b.set_meta("t", 16.0)
		news_box.add_child(b)
	while news_box.get_child_count() > 7:
		var c := news_box.get_child(0)
		news_box.remove_child(c)
		c.queue_free()

func _process(dt: float) -> void:
	note_t -= dt
	news_box.offset_left = 420.0 if left.visible else 16.0
	for b in news_box.get_children():
		var t: float = b.get_meta("t") - dt
		b.set_meta("t", t)
		b.modulate.a = clampf(t * 0.7, 0.0, 1.0)
		if t < 0.0: b.queue_free()
	queue_redraw()

func _out(p: Vector2, s: String, size_: int, c: Color, f: Font = roman, w := 300.0) -> void:
	draw_string_outline(f, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_, 5, Color(0.05, 0.03, 0.02, 0.75 * c.a))
	draw_string(f, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_CENTER, w, size_, c)

func _draw() -> void:
	if Realm.S.is_empty() or table == null: return
	var s := table.size_now()
	# names of the realms, when you look at the whole map
	var wide := clampf((table.far - 13.0) / 8.0, 0.0, 1.0)
	if wide > 0.0:
		for n: String in Realm.nations():
			var c := Vector2.ZERO
			var w := 0.0
			for i: int in Realm.lands(n):
				var a: float = World.prov[i].area
				c += Vector2(World.prov[i].mid[0], World.prov[i].mid[1]) * a
				w += a
			if w > 0.0: _out(table.cam.unproject_position(table.spot(c / w, 0.1)), Realm.title(n), clampi(int(14.0 + sqrt(w) * 0.020), 16, 34), Color(1, 0.95, 0.82, wide * 0.92), caps, 460.0)
	for k: String in table.pieces:
		var d: Dictionary = (Realm.S.armies if k[0] == "a" else Realm.S.fleets).get(int(k.substr(1)), {})
		if d.is_empty(): continue
		var p := table.cam.unproject_position(table.pieces[k].position + Vector3(0, -0.05, 0.62 * s))
		if k[0] == "a":
			var foe: bool = Realm.at_war(Realm.S.me, d.nat)
			var c := Color(0.75, 1, 0.75) if d.nat == Realm.S.me else (Color(1, 0.6, 0.5) if foe else Color(1, 0.93, 0.76))
			_out(p + Vector2(0, 14), str(Realm.men(d.units)) if d.nat == Realm.S.me or Realm.allied(d.nat, Realm.S.me) else "~%d" % (roundi(Realm.men(d.units) / 100.0) * 100), 20, c)
			if table.far < 15.0: _out(p + Vector2(0, 31), d.leader, 17, Color(c, 0.9), italic)
		elif table.far < 22.0: _out(p + Vector2(0, 8), ("%s, %d men" % [Realm.S.armies[d.cargo].leader, Realm.men(Realm.S.armies[d.cargo].units)] if d.cargo != 0 and Realm.S.armies.has(d.cargo) else "%d ships" % d.ships), 14, Color(0.85, 0.93, 1.0))
	# signs over the towns
	if table.far < 24.0:
		for i in Realm.S.prov.size():
			var q: Dictionary = Realm.S.prov[i]
			var mine: bool = q.owner == Realm.S.me
			var sign := ""
			var col := GOLD
			if not q.siege.is_empty() and Realm.sees(Realm.S.me, World.city(i)):
				sign = "falls next week"
				col = Color(1, 0.5, 0.4)
			elif mine and q.quiet > 0:
				sign = "riots"
				col = Color(1, 0.5, 0.4)
			elif mine and q.garrison.size() > 0: sign = "%d in garrison" % q.garrison.size()
			if sign != "": _out(table.cam.unproject_position(table.spot(World.city(i))) + Vector2(0, 30), sign, 15, col)
	var m := get_local_mouse_position()
	if table.plan.has("weeks") and table.plan.weeks > 0.03 and not over_ui(): _out(m + Vector2(0, -16), "%s%s" % [Realm.weeks(ceili(table.plan.weeks)), ", by sea" if table.plan.fleet != 0 else ""], 19, Color(1, 0.95, 0.8))
	elif table.plan.has("why") and not over_ui() and table.far < 30.0: _out(m + Vector2(0, -16), table.plan.why, 16, Color(1, 0.7, 0.6, 0.9), roman, 560.0)
	if note_t > 0.0: _out(Vector2(size.x * 0.5, 106), note, 24, Color(1, 0.92, 0.7, clampf(note_t, 0.0, 1.0)), roman, 900.0)

# ---------------------------------------------------------------- beginning and leaving

func choose_nation() -> void:
	var v := _col(12)
	var t := _label("Europe, 1 September 1805", 38, INK, caps)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := _text("Whom will you rule? Build up your country, keep the people content, find allies and win your battles. Hold four foreign capitals of the great powers, and Europe is yours.", 20, FADED, 980)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 10)
	const WORDS := {fr = "Strong army, many enemies", gb = "An island with trade and ships", at = "Large, and next door to Napoleon", pr = "Neutral, with a fine army", ru = "Vast, distant and patient", es = "Bound to France, at war with Britain", se = "Few men, good iron, a long coast", by = "In the middle of everything"}
	for n: String in Realm.GREAT:
		var b := Button.new()
		b.custom_minimum_size = Vector2(238, 236)
		b.focus_mode = FOCUS_NONE
		var c := _col(3)
		c.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.mouse_filter = MOUSE_FILTER_IGNORE
		var f := _face(n, 0, 142)
		f.size_flags_horizontal = SIZE_SHRINK_CENTER
		c.add_child(f)
		for q: Array in [[Realm.title(n), 23, INK, caps], [Realm.RULER[n], 16, FADED, italic], [WORDS[n], 15, FADED, roman]]:
			var l := _label(q[0], q[1], q[2], q[3])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.add_child(l)
		b.add_child(c)
		for k: Control in b.find_children("*", "Control", true, false): k.mouse_filter = MOUSE_FILTER_IGNORE
		b.pressed.connect(func() -> void:
			Realm.new_game(n)
			table.begin()
			_welcome())
		g.add_child(b)
	v.add_child(g)
	var r := _row(10)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(_label("Battles:", 19, FADED))
	for i in 3:
		var b := _button(Config.LEVELS[i], func() -> void:
			Config.level = i
			Nations.remember()
			choose_nation(), 18)
		if Config.level == i: b.add_theme_stylebox_override("normal", _box(Color(0.98, 0.90, 0.66), RED, 2, 5, 2))
		r.add_child(b)
	r.add_child(_button("Back", func() -> void: get_tree().change_scene_to_file("res://menu.tscn"), 18))
	v.add_child(r)
	_open(v)

func _welcome() -> void:
	var v := _col(8)
	v.add_child(_label("Before you begin", 32, INK, caps))
	for q: Array in [["Look around", "W A S D or hold the middle button. The wheel zooms in and out."], ["March", "Click one of your generals, then right-click where he should go. An undefended enemy city falls the week after he gets there."],
			["Cross the water", "Build transport ships in a port. An army in reach boards them by itself when you send it overseas."], ["Build", "Click a province of yours to build farms, mills, mines and barracks, and to recruit."],
			["Generals", "Hire more of them on the Generals page. Up to three can march and fight together. In battle you lead your own army, and the others fight beside you."],
			["Rule", "Treasury: set the taxes and tell the merchants what to buy and sell. Foreign courts: treaties, alliances, war and peace."], ["End the week", "Space. One turn is one week. N lets the weeks pass until there is news. G shows your generals. Tab goes to your next army."]]:
		var r := _row(12)
		var a := _label(q[0], 20, RED, caps)
		a.custom_minimum_size.x = 170
		r.add_child(a)
		r.add_child(_text(q[1], 19, INK, 560))
		v.add_child(r)
	v.add_child(_button("To work", _next_matter, 24, true))
	_open(v)

func _menu() -> void:
	var v := _col(10)
	v.custom_minimum_size.x = 320
	v.add_child(_label("The campaign", 30, INK, caps))
	v.add_child(_text("The game is saved every week.", 18, FADED, 320))
	v.add_child(_button("Back to the map", _next_matter, 22, true))
	v.add_child(_button("How to play", _welcome, 20))
	v.add_child(_button("Save and go to the main menu", func() -> void:
		Realm.save()
		get_tree().change_scene_to_file("res://menu.tscn"), 20))
	_open(v)
