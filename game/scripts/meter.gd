class_name Meter extends CanvasLayer
## The small counter in the corner: pictures a second, and in battle how many men are on the field.

var label: Label
var t := 0.0
var slow := 0.0      # the longest wait between two pictures lately
var last := 0

func _init() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	label = Label.new()
	label.position = Vector2(6, 2)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(1, 1, 0.75))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)

func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()
	if last > 0: slow = maxf(slow, now - last)
	t += (now - last) / 1000.0
	last = now
	if t < 0.5: return
	t = 0.0
	var s := "%d frames a second   slowest %d ms" % [Engine.get_frames_per_second(), slow]
	slow = 0.0
	var b := get_tree().current_scene
	if b is Battle:
		var men := 0
		for u: Unit in b.units: if not u.gone: men += u.n
		s += "   %d men in %d units   thinking %.1f ms" % [men, b.units.size(), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0]
	label.text = s
