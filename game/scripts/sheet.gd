class_name Sheet extends Control
## The look all menus share: paper, ink and the old typeface, and the small parts they are put together from.

const INK := Color(0.17, 0.11, 0.07)
const FADED := Color(0.36, 0.27, 0.19)
const PAPER := Color(0.925, 0.865, 0.735)
const RED := Color(0.60, 0.13, 0.09)
const GREEN := Color(0.17, 0.38, 0.14)
const GOLD := Color(1, 0.82, 0.3)
var roman: Font
var italic: Font
var caps: Font

func _dress() -> void:
	roman = _with_fallback("fell")
	italic = _with_fallback("fell_italic")
	caps = _with_fallback("fell_sc")
	theme = _theme()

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

## A row of buttons of which one is chosen. list: [[value, text, tooltip]...]
func _choice(list: Array, now: Variant, f: Callable, size_ := 18, wide := 0.0) -> HFlowContainer:
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 5)
	r.add_theme_constant_override("v_separation", 5)
	for q: Array in list:
		var b := _button(q[1], f.bind(q[0]), size_)
		if q.size() > 2: b.tooltip_text = q[2]
		if wide > 0.0: b.custom_minimum_size.x = wide
		if q[0] == now: _mark(b)
		r.add_child(b)
	return r

func _mark(b: Button) -> void:
	for k: String in ["normal", "hover"]: b.add_theme_stylebox_override(k, _box(Color(0.98, 0.90, 0.66), RED, 2, 5, 2))
	b.add_theme_color_override("font_color", RED)

## Minus, the value, plus.
func _stepper(now: int, least: int, most: int, step: int, f: Callable, show: Callable = Callable(), wide := 70.0) -> HBoxContainer:
	var r := _row(4)
	var less := _button("-", func() -> void: f.call(maxi(least, now - step)), 20)
	var l := _label(show.call(now) if show.is_valid() else str(now), 21)
	var more := _button("+", func() -> void: f.call(mini(most, now + step)), 20)
	less.disabled = now <= least
	more.disabled = now >= most
	l.custom_minimum_size.x = wide
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for b: Button in [less, more]: b.custom_minimum_size.x = 34
	for c: Control in [less, l, more]: r.add_child(c)
	return r

func _slider(now: float, least: float, most: float, step: float, f: Callable, wide := 240.0) -> HSlider:
	var s := HSlider.new()
	s.min_value = least
	s.max_value = most
	s.step = step
	s.value = now
	s.focus_mode = FOCUS_NONE
	s.custom_minimum_size = Vector2(wide, 26)
	s.size_flags_vertical = SIZE_SHRINK_CENTER
	s.value_changed.connect(f)
	return s
