class_name Hud extends Control
## Everything drawn on top of the picture.

const PAPER := Color(0.93, 0.87, 0.74)
const INK := Color(0.07, 0.075, 0.08, 0.72)
const KEYS := [["W A S D", "Ride, Shift to gallop"], ["Right mouse", "Spyglass"], ["Left mouse", "Sabre"], ["E", "Rally the men around you"], ["", ""],
		["1 to 9", "Choose a unit, 0 for all infantry"], ["Tap Q", "Choose the unit you look at"], ["Hold Q", "Order wheel: push the mouse, let go"], ["Esc", "Let go of the chosen units, then menu"], ["", ""],
		["Space", "Pause to think"], ["Tab", "Half speed"], ["M", "Move the signal post here"], ["F", "Manual drill, if you want it"]]
const TIPS := ["Look at an enemy, hold Q and push up: Attack. That is most of it.",
		"Your officers do the rest. They advance, line up, open fire,",
		"cover their flanks, charge a wavering enemy and form square.",
		"",
		"Every order travels by flag: your flagman, the signal post, the unit.",
		"Hills, distance and smoke can stop it. After a while a rider is sent.",
		"Close to a unit you simply shout.",
		"",
		"Pin the enemy from the front, then send someone round his flank.",
		"Muskets: deadly at 25 m, fair at 50 m, poor at 100 m.",
		"A company near a fence takes cover behind it. Cannon balls break fences.",
		"You can be shot. Without you the officers act alone and lose heart."]
var battle: Battle
var menu_rect := Rect2()   # the button back to the main menu
var font: Font
var lines: Array = []
var hurt := 0.0
var card_rects := {}
var start_rect := Rect2()

func setup(b: Battle) -> void:
	battle = b
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func log_line(t: String, c: Color) -> void:
	lines.append({t = t, c = c, at = battle.time})
	if lines.size() > 7:
		lines.pop_front()

func finish() -> void:
	battle.frozen = false
	battle.slow = false
	battle.set_speed()
	await get_tree().create_timer(3.0).timeout
	battle.running = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(dt: float) -> void:
	hurt = maxf(0.0, hurt - dt)
	queue_redraw()

func txt(p: Vector2, s: String, sz := 15, c := PAPER, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string_outline(font, p, s, al, w, sz, 4, Color(0, 0, 0, 0.7 * c.a))
	draw_string(font, p, s, al, w, sz, c)

func mood_col(m: float) -> Color:
	return Color(0.45, 0.8, 0.4) if m >= Config.SHAKEN else (Color(0.95, 0.75, 0.25) if m >= Config.WAVERING else Color(0.95, 0.35, 0.25))

func _draw() -> void:
	var w := get_viewport_rect().size.x
	var h := get_viewport_rect().size.y
	if battle.deploying:
		_deploy(w, h)
		return
	if not battle.running:
		if battle.over: _end_screen(w, h)
		else: _title(w, h)
		return
	var g := battle.generals[0]
	var net := battle.nets[0]
	# crosshair, and whom you would attack
	if not battle.player.selected.is_empty() and not battle.player.wheel and g.up():
		var foe := battle.player.looked_enemy()
		if foe: txt(Vector2(0, h * 0.5 - 22), "Enemy %s%s, %d m" % [foe.uname, " (%s)" % foe.what().to_lower() if foe.what() != "" else "", int(foe.anchor.distance_to(g.pos))], 14, Color(1, 0.6, 0.5), HORIZONTAL_ALIGNMENT_CENTER, w)
	if not battle.player.wheel: draw_circle(Vector2(w, h) * 0.5, 2.0, Color(1, 1, 1, 0.8))
	if battle.player.fov < 30.0:
		var r := h * 0.47
		draw_arc(Vector2(w, h) * 0.5, r + 700, 0, TAU, 96, Color(0, 0, 0, 0.95), 1400.0)
	if battle.player.fov < 30.0:
		txt(Vector2(0, h * 0.5 + 0.40 * h), "%d m" % int(battle.player.look_at_ground.distance_to(battle.generals[0].pos)), 18, PAPER, HORIZONTAL_ALIGNMENT_CENTER, w)
	if battle.player.placing:
		var pl := battle.player.place_plan()
		var safe := pl.values().any(func(q: Dictionary) -> bool: return q.cover)
		txt(Vector2(0, h * 0.5 + 46), "Left click: march here, %d m%s" % [int(battle.player.look_at_ground.distance_to(battle.player.selected[0].anchor)) if not battle.player.selected.is_empty() else 0, ", behind the fence" if safe else ""], 18, Color(0.6, 1, 0.6) if safe else Color(1, 0.85, 0.35), HORIZONTAL_ALIGNMENT_CENTER, w)
		txt(Vector2(0, h * 0.5 + 68), "Mouse wheel turns their front. Esc cancels", 14, Color(PAPER, 0.85), HORIZONTAL_ALIGNMENT_CENTER, w)
	if battle.frozen or battle.slow:
		txt(Vector2(0, 62), "PAUSED" if battle.frozen else "HALF SPEED", 26, Color(1, 0.82, 0.3), HORIZONTAL_ALIGNMENT_CENTER, w)
		txt(Vector2(0, 84), "Look around, use the spyglass, give orders. Space continues" if battle.frozen else "Tab for full speed, Space to pause", 15, Color(PAPER, 0.85), HORIZONTAL_ALIGNMENT_CENTER, w)
	if battle.player.looked_man != "":
		var ls := battle.player.looked_man.split("\n")
		txt(Vector2(w * 0.5 + 24, h * 0.5 + 30), ls[0], 17)
		txt(Vector2(w * 0.5 + 24, h * 0.5 + 50), ls[1], 14, Color(PAPER, 0.8))
	_strength(w)
	_wind(Vector2(w * 0.5 + 232, 21), battle.player.yaw)
	# news
	var y := 34.0
	for l: Dictionary in lines:
		var a := clampf(9.0 - (battle.time - l.at), 0.0, 1.0)
		if a > 0.0:
			txt(Vector2(22, y), l.t, 16, Color(l.c, a))
			y += 22
	_tags()
	_cards(w, h)
	if not battle.player.selected.is_empty():
		_menu(h)
		if battle.player.wheel: _wheel(w, h)
	_signals(w, net)
	# the general
	var x := w - 270.0
	var by := h - 186.0
	draw_rect(Rect2(x, by, 250, 58), INK)
	txt(Vector2(x + 10, by + 20), "General" + (" (wounded)" if not g.up() else ""), 15)
	for i in g.lives:
		draw_circle(Vector2(x + 232 - i * 14, by + 14), 4, Color(0.85, 0.3, 0.25))
	draw_rect(Rect2(x + 10, by + 27, 230, 6), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(x + 10, by + 27, 230 * clampf(g.hp / 100.0, 0, 1), 6), Color(0.8, 0.3, 0.25))
	txt(Vector2(x + 10, by + 50), ("E: rally %d units in reach" % battle.units.filter(func(u: Unit) -> bool: return u.side == 0 and not u.gone and u.anchor.distance_to(g.pos) < Config.SPEECH_RADIUS + u.half_w).size()) if g.speech_cd <= 0.0 else "Rally again in %d s" % ceili(g.speech_cd), 14, Color(1, 0.85, 0.4) if g.speech_cd <= 0.0 else Color(PAPER, 0.6))
	if hurt > 0.0 or not g.up():
		var a := maxf(hurt * 0.35, 0.3 * clampf(1.0 - (battle.time - g.fell_at) / 8.0, 0.25, 1.0) if not g.up() else 0.0)
		draw_rect(Rect2(0, 0, w, h), Color(0.5, 0.02, 0.0, a))
	if not g.up():
		var last := g.lives <= 0
		txt(Vector2(0, h * 0.26), "You have fallen" if last else "You are down", 32, PAPER, HORIZONTAL_ALIGNMENT_CENTER, w)
		txt(Vector2(0, h * 0.26 + 30), "Your officers fight on without you. W A S D moves the view" if last else "Your officers decide for themselves. Your second takes command in %d s" % ceili(g.down_t), 18, PAPER, HORIZONTAL_ALIGNMENT_CENTER, w)

func _strength(w: float) -> void:
	var c := w * 0.5
	draw_rect(Rect2(c - 204, 12, 408, 18), INK)
	draw_rect(Rect2(c - 2 - 200 * battle.strength(0), 15, 200 * battle.strength(0), 12), Color(0.25, 0.4, 0.8))
	draw_rect(Rect2(c + 2, 15, 200 * battle.strength(1), 12), Color(0.75, 0.2, 0.2))
	# an army breaks at this mark
	for s: float in [-1.0, 1.0]:
		draw_rect(Rect2(c + s * 44 - 1, 12, 2, 18), PAPER)

## Which way the smoke will go, seen from where you are looking.
func _wind(c: Vector2, yaw: float) -> void:
	var v := battle.smoke.wind
	var d := v.normalized().rotated(yaw)
	draw_circle(c, 17, INK)
	draw_line(c - d * 11, c + d * 11, PAPER, 2.5, true)
	draw_line(c + d * 11, c + d * 3 + d.orthogonal() * 6, PAPER, 2.5, true)
	draw_line(c + d * 11, c + d * 3 - d.orthogonal() * 6, PAPER, 2.5, true)
	txt(c + Vector2(24, 5), "Wind: " + ("light" if v.length() < 1.3 else ("fresh" if v.length() < 2.1 else "strong")), 14)

func _tags() -> void:
	var cam := battle.player.cam
	for u in battle.units:
		if u.side != 0 or u.gone:
			continue
		var p := Terrain.v3(u.anchor, 6.5)
		if cam.is_position_behind(p):
			continue
		var s := cam.unproject_position(p)
		var sel := u in battle.player.selected
		draw_circle(s, 12, Color(1, 0.82, 0.3, 0.95) if sel else Color(0.1, 0.15, 0.3, 0.75))
		draw_string(font, s + Vector2(-12, 5), str(u.key), HORIZONTAL_ALIGNMENT_CENTER, 24, 15, Color.BLACK if sel else PAPER)

func _cards(w: float, h: float) -> void:
	card_rects.clear()
	var mine := battle.units.filter(func(u: Unit) -> bool: return u.side == 0)
	var cw := minf(148.0, (w - 40.0) / mine.size() - 6.0)
	var x := (w - mine.size() * (cw + 6)) * 0.5
	for u: Unit in mine:
		var y := h - 116.0
		card_rects[u] = Rect2(x, y, cw, 102)
		var sel := u in battle.player.selected
		var stale := battle.time - u.seen_t
		var fade := 0.55 if stale > 3.0 else 1.0
		draw_rect(Rect2(x, y, cw, 102), Color(0.28, 0.22, 0.08, 0.88) if sel else INK)
		if sel: draw_rect(Rect2(x, y, cw, 102), Color(1, 0.82, 0.3), false, 2)
		txt(Vector2(x + 8, y + 20), "%d  %s" % [u.key, u.uname], 14, Color(PAPER, fade), HORIZONTAL_ALIGNMENT_LEFT, cw - 10)
		if u.what() != "": txt(Vector2(x + 8, y + 35), u.what(), 12, Color(1, 0.82, 0.3, 0.85 * fade), HORIZONTAL_ALIGNMENT_LEFT, cw - 10)
		if u.gone:
			txt(Vector2(x + 8, y + 58), "All sent forward" if u.is_reserve and u.broke_count == 0 else "Gone from the field", 13, Color(0.7, 0.6, 0.55))
		else:
			txt(Vector2(x + 8, y + 56), "%d men" % u.seen_n, 16, Color(1, 1, 1, fade))
			draw_rect(Rect2(x + 8, y + 64, cw - 16, 6), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(x + 8, y + 64, (cw - 16) * u.seen_morale / 100.0, 6), Color(mood_col(u.seen_morale), fade))
			if stale > 3.0:
				txt(Vector2(x + 8, y + 90), "last seen %d s ago" % int(stale), 13, Color(0.95, 0.7, 0.4))
			else:
				var st: String = ["Holding", "Marching", "Charging", "Hand to hand", "ROUTING", "Riding around", "Guarding", "Skirmishing"][u.state]
				if battle.deploying: st = "Ready"
				elif u.flag_down > 0.0: st = "FLAG DOWN"
				elif u.state == Unit.St.HOLD and u.hold_fire: st = "Holding fire"
				elif u.state == Unit.St.HOLD and u.target: st = "Firing at %d m" % int(u.gap(u.target))
				elif u.state == Unit.St.SKIRMISH: st = ["Waiting to dash", "Dashing in!", "Pistols!", "Riding out"][u.sk_phase]
				elif u.state == Unit.St.MOVE and u.own_turn: st = "Turning to face"
				elif u.state == Unit.St.HOLD and u.watch: st = "Watching " + ["infantry", "cavalry", "guns"][u.watch.kind]
				if u.on_foot and u.state != Unit.St.ROUT: st = "Back to the guns" if u.going_back else ("On foot: " + st.to_lower())
				if u.at_guns() and u.state == Unit.St.HOLD and not battle.deploying:
					var shot: String = {auto = "", ball = "Ball: ", canister = "Canister: "}[u.ammo]
					if u.lane_blocked: st = "Own men in the way"
					elif u.target: st = shot + ("target" if u.prefer == u.target else "free") + ", %d m" % int(u.gap(u.target))
					else: st = shot + ("out of range" if u.prefer else ("waiting" if u.ammo == "canister" else "no target"))
				if u.plan == "attack" and u.state in [Unit.St.MOVE, Unit.St.HOLD] and u.kind == Unit.Kind.INF: st = "Attack: " + st.to_lower()
				elif u.plan == "vcharge" and u.state in [Unit.St.MOVE, Unit.St.HOLD]: st = ["Closing in", "Making ready", "Volley!"][u.salvo]
				elif u.plan == "flank" and u.kind == Unit.Kind.INF: st = "Flanking"
				if u.to_cover and u.state == Unit.St.MOVE: st = "To the fence"
				elif u.cover > 0.4: st += ", in cover"
				if u.form == Unit.Form.SQUARE: st += ", square"
				elif u.form == Unit.Form.COLUMN: st += ", column"
				txt(Vector2(x + 8, y + 90), st, 13, Color(PAPER, 0.85), HORIZONTAL_ALIGNMENT_LEFT, cw - 10)
		x += cw + 6

func _menu(h: float) -> void:
	var p := battle.player
	var rows: Array = [["Hold Q", "Give an order"], ["F", "Manual drill"], ["Esc", "Choose nobody"]]
	if p.drill:
		rows = []
		for i in Player.DRILL.size(): rows.append([str((i + 1) % 10), Player.DRILL[i][1]])
		rows.append(["F", "Close"])
	var y := h - 144.0 - rows.size() * 22.0
	draw_rect(Rect2(16, y - 10, 250, rows.size() * 22.0 + 16), INK)
	for q: Array in rows:
		y += 22
		txt(Vector2(28, y - 6), q[0], 14, Color(1, 0.82, 0.3))
		txt(Vector2(90, y - 6), q[1], 14)

## The order wheel.
func _wheel(w: float, h: float) -> void:
	var p := battle.player
	var c := Vector2(w, h) * 0.5
	var n := p.slices.size()
	var hot := p.slice()
	var st := TAU / n
	for i in n:
		var mid := -PI * 0.5 + st * i
		var pts := PackedVector2Array()
		for k in 9: pts.append(c + Vector2.from_angle(mid - st * 0.48 + st * 0.96 * k / 8.0) * 205.0)
		for k in 9: pts.append(c + Vector2.from_angle(mid + st * 0.48 - st * 0.96 * k / 8.0) * 78.0)
		draw_colored_polygon(pts, Color(0.62, 0.44, 0.12, 0.92) if i == hot else Color(0.07, 0.075, 0.08, 0.82))
		var at := c + Vector2.from_angle(mid) * 143.0
		# the flag colours your signalman will show
		var col: Array = SignalNet.COLORS[p.slices[i]]
		var f := at + Vector2(-15, -30)
		draw_colored_polygon(PackedVector2Array([f, f + Vector2(30, 0), f + Vector2(0, 20)]), Color(col[0], 1.0))
		draw_colored_polygon(PackedVector2Array([f + Vector2(30, 0), f + Vector2(30, 20), f + Vector2(0, 20)]), Color(col[1], 1.0))
		var ws: PackedStringArray = Player.NAMES[p.slices[i]].replace("-", "- ").split(" ")
		for k in ws.size():
			txt(at + Vector2(-60, 12 + k * 17), ws[k], 15, PAPER, HORIZONTAL_ALIGNMENT_CENTER, 120)
	draw_circle(c, 74, Color(0.07, 0.075, 0.08, 0.85))
	var who := ", ".join(p.selected.map(func(u: Unit) -> String: return str(u.key)))
	txt(c + Vector2(-70, -8), "Units " + who if p.selected.size() > 1 else p.selected[0].uname, 14, Color(1, 0.82, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 140)
	var foe := p.looked_enemy()
	txt(c + Vector2(-70, 14), "against " + foe.uname if foe else "nearest enemy", 12, PAPER, HORIZONTAL_ALIGNMENT_CENTER, 140)
	draw_line(c, c + p.wheel_v * 0.45, Color(1, 0.82, 0.3), 3.0, true)

func _signals(w: float, net: SignalNet) -> void:
	var x := w - 330.0
	var y := 14.0
	var ok := net.link_reason == ""
	draw_rect(Rect2(x, y, 314, 26), INK)
	draw_circle(Vector2(x + 14, y + 13), 5, Color(0.45, 0.85, 0.4) if ok else Color(0.95, 0.3, 0.2))
	txt(Vector2(x + 26, y + 18), "Signal post can see you" if ok else "No signal: " + net.link_reason, 14, PAPER if ok else Color(1, 0.6, 0.5), HORIZONTAL_ALIGNMENT_LEFT, 285)
	y += 32
	var shown := 0
	for m: Dictionary in net.msgs:
		if shown >= 7:
			break
		shown += 1
		var who := ""
		var why: String = m.why if m.stage < 2 else ""
		for u: Unit in m.to:
			who += ("" if who == "" else ", ") + str(u.key)
			if m.stage == 2 and m.to[u].why != "": why = m.to[u].why
		draw_rect(Rect2(x, y, 314, 40), INK)
		var c: Array = SignalNet.COLORS[m.type]
		draw_colored_polygon(PackedVector2Array([Vector2(x + 8, y + 8), Vector2(x + 36, y + 8), Vector2(x + 8, y + 30)]), c[0])
		draw_colored_polygon(PackedVector2Array([Vector2(x + 36, y + 8), Vector2(x + 36, y + 30), Vector2(x + 8, y + 30)]), c[1])
		txt(Vector2(x + 46, y + 17), "%s  (%s)" % [m.name, who], 14)
		var stage: String = ["your flagman signals", "signal post repeats it", "waiting for their flag"][m.stage]
		txt(Vector2(x + 46, y + 33), stage if why == "" else "blocked: " + why, 13, Color(PAPER, 0.7) if why == "" else Color(1, 0.5, 0.4), HORIZONTAL_ALIGNMENT_LEFT, 215)
		for i in 3:
			var on: bool = m.stage > i
			draw_circle(Vector2(x + 270 + i * 15, y + 20), 5, Color(0.45, 0.85, 0.4) if on else (Color(1, 0.82, 0.3) if m.stage == i else Color(0.3, 0.3, 0.3)))
		y += 44
	for r: Dictionary in net.riders:
		draw_rect(Rect2(x, y, 314, 24), INK)
		txt(Vector2(x + 10, y + 17), "Rider to %s: %s" % [r.u.uname, SignalNet.title(r.o)], 14)
		y += 28

func _deploy(w: float, h: float) -> void:
	var d := battle.player.deploy
	_wind(Vector2(w - 240, h - 210), d.yaw)
	txt(Vector2(0, 44), "Place your army", 32, PAPER, HORIZONTAL_ALIGNMENT_CENTER, w)
	txt(Vector2(0, 70), "%s against %s. %s. Press N for another field. Stay inside the gold box, the enemy deploys in the red one." % [Nations.of(0).title, Nations.of(1).title, Terrain.TITLES[Terrain.kind]], 16, Color(PAPER, 0.85), HORIZONTAL_ALIGNMENT_CENTER, w)
	_tags()
	for t: Array in [[battle.generals[0].pos, "You"], [battle.nets[0].post, "Signal post"]]:
		var p := Terrain.v3(t[0], 9.0)
		if not battle.player.cam.is_position_behind(p):
			txt(battle.player.cam.unproject_position(p) - Vector2(60, 0), t[1], 15, Color(1, 0.85, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 120)
	_cards(w, h)
	var rows := [["Left click", "Choose a unit"], ["Left drag", "Move it, or box-select"], ["Right click", "Put chosen units here"], ["Right drag", "Draw the line they form"], ["Q  E", "Turn chosen units"],
		["Z  X  C", "Line, column, square"], ["1 to 9, 0", "Choose by number"], ["W A S D", "Move the view"], ["Wheel", "Zoom"], ["Middle drag", "Turn the view"], ["Backspace", "Reset everything"], ["N", "Another field"]]
	var y := h - 144.0 - rows.size() * 22.0
	draw_rect(Rect2(16, y - 10, 306, rows.size() * 22.0 + 16), INK)
	for r: Array in rows:
		y += 22
		txt(Vector2(28, y - 6), r[0], 14, Color(1, 0.82, 0.3))
		txt(Vector2(130, y - 6), r[1], 14)
	start_rect = Rect2(w - 270, h - 186, 250, 52)
	var over := start_rect.has_point(get_viewport().get_mouse_position())
	draw_rect(start_rect, Color(0.62, 0.45, 0.13) if over else Color(0.45, 0.32, 0.09))
	draw_rect(start_rect, Color(1, 0.82, 0.3), false, 2)
	txt(Vector2(start_rect.position.x, start_rect.position.y + 33), "Start battle (Enter)", 20, PAPER, HORIZONTAL_ALIGNMENT_CENTER, start_rect.size.x)
	if d.note_t > 0.0:
		txt(Vector2(0, h * 0.22), d.note, 20, Color(1, 0.6, 0.45, minf(1.0, d.note_t)), HORIZONTAL_ALIGNMENT_CENTER, w)
	if d.banding:
		var r := d.band_rect()
		draw_rect(r, Color(1, 0.85, 0.35, 0.12))
		draw_rect(r, Color(1, 0.85, 0.35, 0.9), false, 1.5)

func _title(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.05, 0.68))
	var x := w * 0.5 - 520.0
	var y := h * 0.5 - 300.0
	txt(Vector2(x, y + 40), "Smoke and Signal" if battle.time == 0.0 else "Paused", 54)
	txt(Vector2(x, y + 82), "You command by flag. No unit knows what you want until its own flag answers.", 20, Color(PAPER, 0.85))
	var yy := y + 136.0
	for l: Array in KEYS:
		txt(Vector2(x, yy), l[0], 17, Color(1, 0.82, 0.3))
		txt(Vector2(x + 130, yy), l[1], 17)
		yy += 27
	yy = y + 136.0
	for t: String in TIPS:
		txt(Vector2(x + 500, yy), t, 17, Color(PAPER, 0.92))
		yy += 27
	txt(Vector2(x, y + 530), "Click to place your army" if battle.time == 0.0 else "Click or press Esc to continue", 26, Color(1, 0.82, 0.3))
	_menu_button(Vector2(x + 780, y + 498))

func _end_screen(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.05, 0.6))
	var x := w * 0.5 - 330.0
	var y := h * 0.5 - 240.0
	txt(Vector2(x, y + 40), "The field is yours" if battle.winner == 0 else "Your army has broken", 50)
	txt(Vector2(x, y + 80), "The battle lasted %d minutes and %d seconds" % [int(battle.time) / 60, int(battle.time) % 60], 18, Color(PAPER, 0.8))
	y += 124
	txt(Vector2(x, y), "Unit", 15, Color(1, 0.82, 0.3))
	txt(Vector2(x + 220, y), "Standing", 15, Color(1, 0.82, 0.3))
	txt(Vector2(x + 340, y), "Lost", 15, Color(1, 0.82, 0.3))
	txt(Vector2(x + 440, y), "Enemies felled", 15, Color(1, 0.82, 0.3))
	var hero := ""
	var hk := 0
	for u in battle.units:
		if u.side != 0:
			continue
		y += 24
		txt(Vector2(x, y), u.uname, 16)
		txt(Vector2(x + 220, y), str(u.n if not u.gone else 0), 16)
		txt(Vector2(x + 340, y), str(u.losses), 16)
		txt(Vector2(x + 440, y), str(u.kills_total), 16)
		for i in u.n:
			if u.kills[i] > hk:
				hk = u.kills[i]
				hero = "%s of the %s, with %d enemies felled" % [Names.soldier(0, u.ident[i]), u.uname, hk]
	if hero != "":
		txt(Vector2(x, y + 44), "Bravest man standing: " + hero, 18)
	txt(Vector2(x, y + 96), "Click to fight again", 26, Color(1, 0.82, 0.3))
	_menu_button(Vector2(x + 400, y + 66))

func _menu_button(p: Vector2) -> void:
	menu_rect = Rect2(p, Vector2(220, 46))
	var over := menu_rect.has_point(get_viewport().get_mouse_position())
	draw_rect(menu_rect, Color(0.62, 0.45, 0.13) if over else Color(0.2, 0.17, 0.1, 0.95))
	draw_rect(menu_rect, Color(1, 0.82, 0.3), false, 2)
	txt(p + Vector2(0, 30), "Main menu", 20, PAPER, HORIZONTAL_ALIGNMENT_CENTER, 220)
