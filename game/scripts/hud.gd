class_name Hud extends Control
## Everything drawn on top of the picture.

const PAPER := Color(0.93, 0.87, 0.74)
const INK := Color(0.07, 0.075, 0.08, 0.72)
const KEYS := [["W A S D", "Ride, Shift to gallop"], ["Right mouse", "Spyglass"], ["Left mouse", "Sabre"], ["E", "Rally the men around you"],
		["1 to 9", "Choose a unit, 0 for all infantry"], ["Tap Q", "Choose the unit you look at"], ["Hold Q", "Order wheel: push the mouse, let go"], ["Hold left", "Move here: drag to choose their front"], ["Esc", "Let go of the chosen units, then menu"],
		["Space", "Pause to think and give orders"], ["Tab", "Half speed"], ["N", "Map on or off"], ["M", "Move the signal post here"], ["F", "Manual drill, if you want it"]]
const TIPS := ["Look at an enemy, hold Q and push up: Attack. Your officers do the rest.",
		"Pause with Space as often as you like. Orders can be given meanwhile.",
		"",
		"Orders travel by flag: your flagman, the signal post, the unit.",
		"Hills, distance and smoke can stop them. Then a rider goes instead.",
		"",
		"Light cavalry hunts down broken units. Heavy cavalry breaks steady ones.",
		"High ground shoots and fights better. Climbing and running tire men.",
		"Hills, trees and standing still hide troops. Closed eye: not seen.",
		"A pale outline shows where a hidden enemy was last seen.",
		"Muskets: deadly at 25 m, fair at 50 m, poor at 100 m.",
		"A company near a fence takes cover behind it.",
		"You can be shot. Without you the officers act alone and lose heart."]
const TacMap := preload("res://scripts/tac_map.gd")
const ALARM := 150.0       # metres: the first enemy this close gets a warning
const HIDDEN := Color(0.66, 0.9, 0.95)
var map := TacMap.new()
var map_on := true
var alarm_at := -1.0       # when the warning was given
var alarm_t := 0.0
var battle: Battle
var again_rect := Rect2()
var end_t := 0.0            # seconds the end screen has been up
var report := []           # what each side did, filled in when the battle ends
var flecks: Array[Vector4] = []
var options_rect := Rect2()
var menu_rect := Rect2()   # the button back to the main menu
var font: Font
var lines: Array = []
var hurt := 0.0
var card_rects := {}
var start_rect := Rect2()

func setup(b: Battle) -> void:
	battle = b
	font = ThemeDB.fallback_font
	map.bake()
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
	make_report()
	end_t = 0.0
	var ear := battle.player.cam.position
	battle.sfx.play("drum", ear, 4.0, 0)
	battle.sfx.play("cheer" if battle.winner == 0 else "moan", ear, 4.0, 0)

func _process(dt: float) -> void:
	hurt = maxf(0.0, hurt - dt)
	if battle.running and alarm_at < 0.0: _watch_enemy(dt)
	if battle.over and not battle.running: end_t += dt / maxf(Engine.time_scale, 0.01)
	queue_redraw()

## The moment the first enemy comes near, so that you still have time to give orders.
func _watch_enemy(dt: float) -> void:
	alarm_t -= dt
	if alarm_t > 0.0 or battle.over:
		return
	alarm_t = 0.4
	for e in battle.units:
		if e.side != 1 or not e.active() or not battle.vision.sees(0, e): continue
		for u in battle.units:
			if u.yours() and u.active() and u.gap(e) < ALARM:
				alarm_at = battle.time
				battle.sfx.play("drum", battle.player.cam.position, 6.0, 0)
				return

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
	if not battle.player.selected.is_empty() and not battle.player.wheel and not battle.player.dragging and g.up():
		var foe := battle.player.looked_foe()
		if foe:
			var old := battle.player.ghost_of(foe)
			var far := int((battle.player.believed(foe).at as Vector2).distance_to(g.pos))
			txt(Vector2(0, h * 0.5 - 22), "Enemy %s%s%s, %s" % [foe.uname, " (%s)" % foe.what().to_lower() if foe.what() != "" else "", ", running" if foe.fleeing() else "", "%d m" % far if old.is_empty() else "out of sight, last seen %d m from you" % far], 15, Color(1, 0.72, 0.62) if old.is_empty() else Color(1, 0.86, 0.8), HORIZONTAL_ALIGNMENT_CENTER, w)
	if not battle.player.wheel: draw_circle(Vector2(w, h) * 0.5, 2.0, Color(1, 1, 1, 0.8))
	if battle.player.fov < 30.0:
		var r := h * 0.47
		draw_arc(Vector2(w, h) * 0.5, r + 700, 0, TAU, 96, Color(0, 0, 0, 0.95), 1400.0)
	if battle.player.fov < 30.0:
		txt(Vector2(0, h * 0.5 + 0.40 * h), "%d m" % int(battle.player.look_at_ground.distance_to(battle.generals[0].pos)), 18, PAPER, HORIZONTAL_ALIGNMENT_CENTER, w)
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
	_ghost_labels()
	_tags()
	if battle.player.placing: _placing(w, h)
	if map_on: map.draw(self, Vector2(20, 200))
	_cards(w, h)
	if alarm_at >= 0.0 and battle.time - alarm_at < 8.0 and not battle.frozen: _alarm(w, 1.0 - clampf(battle.time - alarm_at - 7.0, 0.0, 1.0))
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

## What a click would do now, on a dark plate because it often lies on top of your own men.
func _placing(w: float, h: float) -> void:
	var p := battle.player
	var pl := p.place_plan()
	var safe := pl.values().any(func(q: Dictionary) -> bool: return q.cover)
	var q := p.place_note(pl)
	# out of the way while you draw, or it would hide a front that faces you
	var y := lerpf(h * 0.5 + 26.0, h - 208.0, smoothstep(0.0, 1.0, p.rise))
	draw_rect(Rect2(w * 0.5 - 250, y, 500, 74), Color(INK, 0.8))
	var far := int(p.place_at().distance_to(p.selected[0].anchor)) if not p.selected.is_empty() else 0
	var then: String = "" if p.place_form < 0 else ", then form " + ["line", "column", "square"][p.place_form]
	txt(Vector2(0, y + 23), "%s: march here, %d m%s%s" % ["Let go" if p.dragging else "Left click", far, then, ", behind the fence" if safe else ""], 18, Color(0.6, 1, 0.6) if safe else Color(1, 0.85, 0.35), HORIZONTAL_ALIGNMENT_CENTER, w)
	txt(Vector2(0, y + 44), "They will face the way of the arrow" if p.drawn() else "Hold and drag to choose which way they face", 16, PAPER, HORIZONTAL_ALIGNMENT_CENTER, w)
	_ground(Vector2(w * 0.5, y + 65), q)
	_facing_dial(Vector2(w * 0.5 + 296, y + 37), pl, Color(0.6, 1, 0.6) if safe else Color(1, 0.85, 0.35))

## Their front seen from above, with you at the bottom. Easy to read when they are far away.
func _facing_dial(c: Vector2, pl: Dictionary, col: Color) -> void:
	if pl.is_empty(): return
	var f: Vector2 = Vector2.ZERO
	for q: Dictionary in pl.values(): f += q.face
	var d := f.normalized().rotated(-battle.player.cam_dir().angle() - PI * 0.5)
	var r := d.orthogonal()
	draw_circle(c, 40, Color(INK, 0.8))
	draw_arc(c, 40, 0, TAU, 48, Color(PAPER, 0.35), 1.5, true)
	draw_line(c - r * 23 - d * 5, c + r * 23 - d * 5, col, 7.0, true)
	draw_line(c - d * 5, c + d * 18, col, 3.0, true)
	draw_colored_polygon(PackedVector2Array([c + d * 32, c + d * 16 + r * 9, c + d * 16 - r * 9]), col)
	draw_circle(c + Vector2(0, 40), 4.0, PAPER)
	txt(c + Vector2(18, 48), "you", 13, Color(PAPER, 0.8))

func _alarm(w: float, a: float) -> void:
	var r := Rect2(w * 0.5 - 245, 100, 490, 64)
	draw_rect(r, Color(0.20, 0.05, 0.03, 0.85 * a))
	draw_rect(r, Color(1, 0.55, 0.3, a), false, 2.0)
	txt(r.position + Vector2(0, 28), "The enemy is within %d metres" % int(ALARM), 22, Color(1, 0.86, 0.6, a), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	txt(r.position + Vector2(0, 51), "Space pauses, Tab is half speed", 16, Color(PAPER, a), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

## One centred line about a place: high or low, seen or hidden. See Player.ground_note.
func _ground(c: Vector2, q: Dictionary, sz := 16, plate := false) -> void:
	if q.is_empty(): return
	var bits := []
	if q.rise >= 1.5: bits.append(["on high ground, +%d m%s" % [roundi(q.rise), q.above], Color(0.6, 1, 0.6)])
	elif q.rise <= -1.5: bits.append(["low ground, %s" % ("%d m below the enemy" if q.above != "" else "-%d m") % roundi(-q.rise), Color(1, 0.68, 0.32)])
	else: bits.append(["level ground", Color(PAPER, 0.9)])
	if q.hide != "": bits.append([q.hide, HIDDEN])
	var gap_ := 18.0
	var all := -gap_
	for t: Array in bits: all += font.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + gap_
	var x := c.x - all * 0.5
	if plate: draw_rect(Rect2(x - 10, c.y - sz - 3, all + 20, sz + 11), INK)
	for t: Array in bits:
		txt(Vector2(x, c.y), t[0], sz, t[1])
		x += font.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + gap_

## A closed eye: the enemy can't see them.
func _eye(c: Vector2, r: float, col: Color) -> void:
	for q: Array in [[Color(0, 0, 0, 0.75 * col.a), 4.0], [col, 1.8]]:
		draw_arc(c - Vector2(0, r * 0.55), r, 0.35, PI - 0.35, 12, q[0], q[1], true)
		for a: float in [0.75, PI * 0.5, PI - 0.75]:
			var d := Vector2.from_angle(a)
			draw_line(c - Vector2(0, r * 0.55) + d * r, c - Vector2(0, r * 0.55) + d * r * 1.5, q[0], q[1], true)

## Who was seen where, and how long ago. Labels that would cover each other move up.
func _ghost_labels() -> void:
	var p := battle.player
	var taken: Array[Rect2] = []
	for u in battle.units:
		if u.side != 1: continue
		var g := p.ghost_of(u)
		if g.is_empty(): continue
		var at := Terrain.v3(g.at, 7.0)
		if p.cam.is_position_behind(at): continue
		var ago: float = battle.time - g.t
		var s := "Enemy %s, seen %d s ago" % [u.uname, int(ago)]
		var tw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var r := Rect2(p.cam.unproject_position(at) - Vector2(tw * 0.5, 22), Vector2(tw, 16))
		for k in 10:
			var hit := taken.filter(func(o: Rect2) -> bool: return o.intersects(r.grow_individual(8, 0, 8, 0)))
			if hit.is_empty(): break
			r.position.y = hit[0].position.y - 17.0
		taken.append(r)
		txt(r.position + Vector2(0, 13), s, 14, Color(1, 0.92, 0.88, 0.7 + 0.3 * (1.0 - ago / Player.GHOST_TIME)))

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
	for i in range(2, battle.generals.size()):
		var g := battle.generals[i]
		var q := Terrain.v3(g.pos, 6.0)
		if g.side == 0 and g.up() and not cam.is_position_behind(q):
			txt(cam.unproject_position(q) - Vector2(100, 0), g.title, 17, Color(0.7, 1, 0.72), HORIZONTAL_ALIGNMENT_CENTER, 200)
	for u in battle.units:
		if u.side != 0 or u.gone:
			continue
		var p := Terrain.v3(u.anchor, 6.5)
		if cam.is_position_behind(p):
			continue
		var s := cam.unproject_position(p)
		if not u.yours():
			draw_circle(s, 7, Color(0.16, 0.42, 0.24, 0.85))
			draw_arc(s, 7, 0, TAU, 16, PAPER, 1.2, true)
			continue
		var sel := u in battle.player.selected
		draw_circle(s, 12, Color(1, 0.82, 0.3, 0.95) if sel else Color(0.1, 0.15, 0.3, 0.75))
		draw_string(font, s + Vector2(-12, 5), str(u.key), HORIZONTAL_ALIGNMENT_CENTER, 24, 15, Color.BLACK if sel else PAPER)
		if hidden(u): _eye(s + Vector2(23, 0), 8.0, HIDDEN)

## Is this unit of yours out of the enemy's sight?
func hidden(u: Unit) -> bool:
	return battle.running and u.active() and not battle.vision.sees(1, u)

func _cards(w: float, h: float) -> void:
	card_rects.clear()
	var mine := battle.units.filter(func(u: Unit) -> bool: return u.yours())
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
			if hidden(u):
				txt(Vector2(x, y + 35), "hidden", 12, Color(HIDDEN, fade), HORIZONTAL_ALIGNMENT_RIGHT, cw - 8)
			if u.tired > 0.35: txt(Vector2(x, y + 56), "tired" if u.tired > 0.65 else "winded", 13, Color(1, 0.5, 0.35, fade) if u.tired > 0.65 else Color(1, 0.78, 0.4, fade), HORIZONTAL_ALIGNMENT_RIGHT, cw - 8)
			draw_rect(Rect2(x + 8, y + 64, cw - 16, 6), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(x + 8, y + 64, (cw - 16) * u.seen_morale / 100.0, 6), Color(mood_col(u.seen_morale), fade))
			if stale > 3.0:
				txt(Vector2(x + 8, y + 90), "last seen %d s ago" % int(stale), 13, Color(0.95, 0.7, 0.4))
			else:
				var st: String = ["Holding", "Marching", "Charging", "Hand to hand", "ROUTING", "Riding around", "Guarding", "Skirmishing", "Breaking through!", "Running them down"][u.state]
				if battle.deploying: st = "Ready"
				elif u.flag_down > 0.0: st = "FLAG DOWN"
				elif u.state == Unit.St.HOLD and u.hold_fire: st = "Holding fire"
				elif u.state == Unit.St.HOLD and u.target: st = "Firing at %d m" % int(u.gap(u.target))
				elif u.state == Unit.St.BREAK: st = ["Breaking through!", "Riding clear", "Reforming"][u.brk]
				elif u.state == Unit.St.SKIRMISH: st = ["Waiting to dash", "Dashing in!", "Pistols!", "Riding out"][u.sk_phase]
				elif u.state == Unit.St.MOVE and u.own_turn: st = "Turning to face"
				elif u.state == Unit.St.HOLD and u.loose_t > 0.0: st = "Forming up again"
				elif u.state == Unit.St.HOLD and u.watch: st = "Watching " + ["infantry", "cavalry", "guns"][u.watch.kind]
				if u.on_foot and u.state != Unit.St.ROUT: st = "Back to the guns" if u.going_back else ("On foot: " + st.to_lower())
				if u.at_guns() and u.state == Unit.St.HOLD and not battle.deploying:
					var shot: String = {auto = "", ball = "Ball: ", canister = "Canister: "}[u.ammo]
					if u.lane_blocked: st = "Own men in the way"
					elif u.target: st = shot + ("target" if u.prefer == u.target else "free") + ", %d m" % int(u.gap(u.target))
					else: st = shot + (("out of range" if battle.vision.sees(0, u.prefer) else "out of sight") if u.prefer else ("waiting" if u.ammo == "canister" else "no target"))
				if u.plan == "attack" and u.state in [Unit.St.MOVE, Unit.St.HOLD] and u.kind == Unit.Kind.INF: st = "Attack: " + st.to_lower()
				elif u.plan == "vcharge" and u.state in [Unit.St.MOVE, Unit.St.HOLD]: st = ["Closing in", "Making ready", "Volley!"][u.salvo]
				elif u.plan == "flank" and u.kind == Unit.Kind.INF: st = "Flanking"
				elif u.plan == "skirmish" and u.open and u.state in [Unit.St.MOVE, Unit.St.HOLD]:
					if u.state == Unit.St.MOVE and not u.own_turn: st = "Skirmish: " + ("falling back" if (u.goal - u.anchor).dot(u.goal_face) < 0.0 else "moving up")
					else: st = "Skirmish" + (": %d m" % int(u.gap(u.target)) if u.target else "")
				if u.to_cover and u.state == Unit.St.MOVE: st = "To the fence"
				elif u.cover > 0.4: st += ", in cover"
				if u.form == Unit.Form.SQUARE: st += ", square"
				elif u.form == Unit.Form.COLUMN: st += ", column"
				txt(Vector2(x + 8, y + 90), st, 13, Color(PAPER, 0.85), HORIZONTAL_ALIGNMENT_LEFT, cw - 10)
		x += cw + 6

func _menu(h: float) -> void:
	var p := battle.player
	var rows: Array = [["Hold Q", "Give an order"], ["F", "Manual drill"], ["Esc", "Choose nobody"]]
	if p.placing: rows = [["Click", "March here"], ["Drag", "Choose their front"], ["Wheel", "Turn them a little"], ["Esc", "Cancel"]]
	if p.placing and p.selected.any(func(u: Unit) -> bool: return Player.can_form(u, Unit.Form.COLUMN)):
		var sq := p.selected.any(func(u: Unit) -> bool: return Player.can_form(u, Unit.Form.SQUARE))
		rows.insert(3, ["Z X C" if sq else "Z X", "Line, column, square" if sq else "Line, column"])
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
	var foe := p.looked_foe()
	txt(c + Vector2(-70, 14), ("after " if foe.fleeing() else "against ") + foe.uname if foe else "nearest enemy", 12, PAPER, HORIZONTAL_ALIGNMENT_CENTER, 140)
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
	txt(Vector2(0, 70), "%s against %s, %s. %s. %sStay inside the gold box, the enemy deploys in the red one." % [Nations.of(0).title, Nations.of(1).title, Config.LEVELS[Config.level].to_lower(), _ground_name(), "Press N for another field. " if not Battle.campaign() else ""], 16, Color(PAPER, 0.85), HORIZONTAL_ALIGNMENT_CENTER, w)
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
	var spot := d.place_note()
	if not spot.is_empty():
		var sp := Terrain.v3(spot.at, 0.0)
		if not battle.player.cam.is_position_behind(sp): _ground(battle.player.cam.unproject_position(sp) - Vector2(0, 34), spot, 15, true)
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

## Adds up the battle, unit by unit, for both armies.
func make_report() -> void:
	report = []
	for s in 2:
		var r := {rows = [], lost = 0, killed = 0, start = battle.start_men[s], best = -1, hero = "", hero_kills = 0, left = 0}
		for u in battle.units:
			if u.side != s:
				continue
			var end := "standing"
			var men := u.n
			if u.n == 0:
				end = "joined others" if u.is_reserve and u.broke_count == 0 else "wiped out"
			elif u.finished: end = "cut to pieces"
			elif u.gone: end = "fled the field"
			elif u.state == Unit.St.ROUT: end = "running"
			if u.gone: men = 0
			r.rows.append({name = u.uname, what = u.what() if u.what() != "" else "Reserves", lost = u.losses, killed = u.kills_total, men = men, end = end, start = u.start_n})
			r.lost += u.losses
			r.killed += u.kills_total
			r.left += men
			if u.kills_total > 0 and (r.best < 0 or u.kills_total > r.rows[r.best].killed): r.best = r.rows.size() - 1
			for i in u.n:
				if u.kills[i] > r.hero_kills:
					r.hero_kills = u.kills[i]
					r.hero = "%s, %s" % [Names.soldier(s, u.ident[i]), u.uname]
		if battle.generals[s].kills > 0:
			r.killed += battle.generals[s].kills
			r.rows.append({name = "The general", what = "With his own sabre", lost = 3 - battle.generals[s].lives, killed = battle.generals[s].kills, men = 0, end = "", start = 0})
		report.append(r)

## How the day will be remembered.
func verdict() -> Array:
	var won := battle.winner == 0
	var mine := float(report[0].lost) / maxf(report[0].start, 1)
	var his := float(report[1].lost) / maxf(report[1].start, 1)
	if won:
		if mine < his * 0.55: return ["A glorious victory", "They will name a square after this day."]
		if mine < his * 0.95: return ["Victory", "The field is yours. The bells will ring at home."]
		return ["A costly victory", "One more like this and you will have no army left."]
	if his > mine * 0.95: return ["Defeat with honour", "Your army broke, but they paid dearly for it."]
	if his > mine * 0.6: return ["Defeat", "Your army has broken. Gather them and try again."]
	return ["A crushing defeat", "Few will want to speak of this day."]

func _count(v: int, from: float) -> String:
	var k := clampf((end_t - from) / 1.1, 0.0, 1.0)
	return str(int(round(v * (1.0 - pow(1.0 - k, 3.0)))))

func _ground_name() -> String:
	return Terrain.TITLES[Terrain.kind] if not Battle.campaign() else Battle.brief.place

func _end_screen(w: float, h: float) -> void:
	if report.is_empty():
		return
	var won := battle.winner == 0
	var gold := Color(1, 0.82, 0.3)
	var glow := Color(0.95, 0.66, 0.2) if won else Color(0.55, 0.08, 0.06)
	var a := clampf(end_t / 0.8, 0.0, 1.0)
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.035, 0.045, 0.72 * a))
	# light from above for the winner, embers from below for the loser
	for i in 26:
		var k := i / 25.0
		draw_rect(Rect2(0, (k * 330.0) if won else h - 330.0 + k * 330.0, w, 13.3), Color(glow, a * 0.20 * ((1.0 - k) if won else k)))
	_flecks(w, h, won, a)
	var mid := w * 0.5
	var v := verdict()
	var pop := 1.0 + 0.35 * pow(1.0 - clampf((end_t - 0.2) / 0.5, 0.0, 1.0), 3.0)
	var ta := clampf((end_t - 0.2) / 0.4, 0.0, 1.0)
	var size_ := int(60 * pop)
	var tw := font.get_string_size(v[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x
	txt(Vector2(0, 86), v[0], size_, Color(1, 0.86, 0.45, ta) if won else Color(0.95, 0.6, 0.52, ta), HORIZONTAL_ALIGNMENT_CENTER, w)
	for s: float in [-1.0, 1.0]: _laurel(Vector2(mid + s * (tw * 0.5 + 62.0), 62), s, Color(gold if won else Color(0.55, 0.5, 0.45), ta), clampf((end_t - 0.5) / 0.9, 0.0, 1.0))
	txt(Vector2(0, 128), v[1], 19, Color(PAPER, 0.9 * ta), HORIZONTAL_ALIGNMENT_CENTER, w)
	txt(Vector2(0, 152), "%s against %s   ·   %s   ·   %s   ·   %d min %02d s" % [Nations.of(0).title, Nations.of(1).title, _ground_name(), Config.LEVELS[Config.level], int(battle.time) / 60, int(battle.time) % 60], 15, Color(PAPER, 0.6 * ta), HORIZONTAL_ALIGNMENT_CENTER, w)
	_balance(Rect2(mid - 330, 168, 660, 16), clampf((end_t - 0.6) / 1.2, 0.0, 1.0))
	for s in 2: _side_report(s, mid - 690.0 if s == 0 else mid + 20.0, 206.0, 670.0, won == (s == 0))
	var y := h - 72.0
	if Battle.campaign():
		again_rect = Rect2()
		menu_rect = _big_button(Vector2(mid - 110, y), "Back to the map", true)
		return
	again_rect = _big_button(Vector2(mid - 240, y), "Fight again", true)
	menu_rect = _big_button(Vector2(mid + 20, y), "Main menu", false)

func _side_report(s: int, x: float, y: float, pw: float, winner: bool) -> void:
	var r: Dictionary = report[s]
	var gold := Color(1, 0.82, 0.3)
	var a := clampf((end_t - 0.4) / 0.6, 0.0, 1.0)
	var slide := (1.0 - a) * (1.0 - a) * 60.0 * (-1.0 if s == 0 else 1.0)
	x += slide
	var ph: float = 128.0 + r.rows.size() * 37.0 + 34.0
	draw_rect(Rect2(x, y, pw, ph), Color(0.06, 0.065, 0.075, 0.86 * a))
	draw_rect(Rect2(x, y, pw, 3), Color(gold if winner else Color(0.6, 0.2, 0.16), a))
	draw_rect(Rect2(x, y, pw, ph), Color(gold, (0.55 if winner else 0.18) * a), false, 1.0)
	_waving(Nations.flag(Nations.side[s]), Rect2(x + 16, y + 18, 108, 70), a)
	txt(Vector2(x + 142, y + 44), Nations.of(s).title, 28, Color(PAPER, a))
	txt(Vector2(x + 142, y + 68), ("Your army" if s == 0 else "The enemy") + (", victorious" if winner else ", broken"), 15, Color(gold if winner else Color(0.95, 0.55, 0.45), a))
	for q: Array in [["Lost", r.lost, 330.0, Color(0.95, 0.55, 0.45)], ["Killed", r.killed, 445.0, gold], ["Still standing", r.left, 550.0, PAPER]]:
		txt(Vector2(x + q[2], y + 50), _count(q[1], 0.7), 32, Color(q[3], a), HORIZONTAL_ALIGNMENT_CENTER, 110)
		txt(Vector2(x + q[2], y + 71), q[0], 13, Color(PAPER, 0.65 * a), HORIZONTAL_ALIGNMENT_CENTER, 110)
	y += 104
	for q: Array in [["Unit", 16.0, 0, 200.0], ["Lost", 250.0, 2, 50.0], ["Killed", 480.0, 2, 50.0], ["Fate", 556.0, 0, 110.0]]:
		txt(Vector2(x + q[1], y + 12), q[0], 13, Color(gold, 0.85 * a), q[2], q[3])
	y += 20
	var most := 1
	for k: Dictionary in report[0].rows + report[1].rows: most = maxi(most, maxi(k.lost, k.killed))
	for i in r.rows.size():
		var k: Dictionary = r.rows[i]
		var from: float = 0.9 + i * 0.09
		var ra := clampf((end_t - from) / 0.35, 0.0, 1.0)
		var grow := 1.0 - pow(1.0 - clampf((end_t - from) / 1.1, 0.0, 1.0), 3.0)
		var ry: float = y + i * 37.0
		var best: bool = i == r.best
		draw_rect(Rect2(x + 6, ry, pw - 12, 34), Color(0.5, 0.37, 0.1, 0.38 * ra) if best else Color(1, 1, 1, (0.045 if i % 2 == 0 else 0.0) * ra))
		if best: _star(Vector2(x + 222, ry + 17), 9.0, Color(gold, ra))
		txt(Vector2(x + 16, ry + 16), k.name, 16, Color(PAPER, ra))
		txt(Vector2(x + 16, ry + 30), k.what, 11, Color(gold, 0.7 * ra))
		txt(Vector2(x + 250, ry + 23), _count(k.lost, from), 17, Color(1, 0.72, 0.64, ra), HORIZONTAL_ALIGNMENT_RIGHT, 50)
		draw_rect(Rect2(x + 308, ry + 12, 72.0 * k.lost / most * grow, 10), Color(0.75, 0.24, 0.18, ra))
		txt(Vector2(x + 480, ry + 23), _count(k.killed, from), 17, Color(1, 0.88, 0.55, ra), HORIZONTAL_ALIGNMENT_RIGHT, 50)
		var kw: float = 90.0 * k.killed / most * grow
		draw_rect(Rect2(x + 474 - kw, ry + 12, kw, 10), Color(0.85, 0.62, 0.18, ra))
		var fate: String = ("%d men" % k.men) if k.end == "standing" else k.end
		txt(Vector2(x + 556, ry + 22), fate, 14, Color(PAPER, 0.85 * ra) if k.end in ["standing", "joined others"] else Color(0.95, 0.6, 0.45, ra))
	y += r.rows.size() * 37.0
	if r.hero != "":
		var ha := clampf((end_t - 2.3) / 0.5, 0.0, 1.0)
		_star(Vector2(x + 24, y + 19), 8.0, Color(gold, ha))
		txt(Vector2(x + 40, y + 24), "Bravest man standing: %s (%d kills)" % [r.hero, r.hero_kills], 15, Color(PAPER, ha))

## Who bled more: a bar that settles where the losses balance.
func _balance(r: Rect2, k: float) -> void:
	var all := maxf(report[0].lost + report[1].lost, 1)
	var share := lerpf(0.5, report[1].lost / all, 1.0 - pow(1.0 - k, 3.0))
	draw_rect(r.grow(2), Color(0, 0, 0, 0.6 * k))
	draw_rect(Rect2(r.position, Vector2(r.size.x * share, r.size.y)), Color(0.25, 0.4, 0.8, k))
	draw_rect(Rect2(r.position + Vector2(r.size.x * share, 0), Vector2(r.size.x * (1.0 - share), r.size.y)), Color(0.75, 0.2, 0.2, k))
	var at := r.position + Vector2(r.size.x * share, r.size.y * 0.5)
	draw_circle(at, 13, Color(0.07, 0.075, 0.08, k))
	draw_arc(at, 13, 0, TAU, 28, Color(1, 0.82, 0.3, k), 2.0, true)
	for s: float in [-1.0, 1.0]: draw_line(at + Vector2(-6 * s, -6), at + Vector2(6 * s, 6), Color(PAPER, k), 2.0, true)

func _waving(t: Texture2D, r: Rect2, a: float) -> void:
	var n := 27
	var ts := t.get_size()
	for i in n:
		var k := float(i) / n
		var ph := k * 6.5 - end_t * 4.5
		var lift := sin(ph) * 5.0 * k
		var lit := 0.86 + 0.2 * cos(ph) * k
		draw_texture_rect_region(t, Rect2(r.position + Vector2(r.size.x * k, lift), Vector2(r.size.x / n + 0.6, r.size.y)), Rect2(ts.x * k, 0, ts.x / n, ts.y), Color(lit, lit, lit, a))
	draw_line(r.position + Vector2(-2, -8), r.position + Vector2(-2, r.size.y + 18), Color(0.55, 0.38, 0.2, a), 4.0, true)
	draw_circle(r.position + Vector2(-2, -10), 5.0, Color(0.95, 0.75, 0.3, a))

func _star(c: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 10: p.append(c + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.42))
	draw_colored_polygon(p, col)

func _laurel(c: Vector2, s: float, col: Color, k: float) -> void:
	for i in 8:
		if i / 8.0 > k:
			break
		# leaves along an arc, growing from the foot
		var t := i / 7.0
		var ang := lerpf(1.25, -1.15, t)
		var p := c + Vector2(cos(ang) * 30.0 * s, sin(ang) * 40.0)
		var d := Vector2(-sin(ang) * -s, -cos(ang)).normalized()
		for side: float in [-1.0, 1.0]:
			var tip := p + d.rotated(side * 0.75) * (17.0 - 5.0 * t)
			var m := (p + tip) * 0.5
			var o := (tip - p).orthogonal() * 0.24
			draw_colored_polygon(PackedVector2Array([p, m + o, tip, m - o]), Color(col, col.a * (0.95 if side > 0.0 else 0.75)))

## Gold leaf drifting down on a victory, sparks rising from a lost field.
func _flecks(w: float, h: float, won: bool, a: float) -> void:
	if flecks.is_empty():
		for i in 90: flecks.append(Vector4(randf(), randf(), randf_range(0.4, 1.0), randf() * TAU))
	for q in flecks:
		var y := fposmod(q.y + end_t * 0.045 * q.z * (1.0 if won else -1.0), 1.0)
		var p := Vector2(fposmod(q.x + sin(end_t * 0.5 * q.z + q.w) * 0.02, 1.0) * w, y * h)
		if won:
			var turn := end_t * 2.5 * q.z + q.w
			var e := Vector2.from_angle(q.w + end_t * 0.4) * 5.0 * q.z
			var o := e.orthogonal() * 0.55 * cos(turn)
			if absf(cos(turn)) > 0.08: draw_colored_polygon(PackedVector2Array([p - e, p + o, p + e, p - o]), Color(1, 0.8, 0.35, a * 0.55 * q.z))
		else: draw_circle(p, 1.8 * q.z, Color(1, 0.45, 0.18, a * (0.35 + 0.3 * sin(end_t * 5.0 + q.w)) * y))

func _big_button(p: Vector2, s: String, strong: bool) -> Rect2:
	var r := Rect2(p, Vector2(220, 48))
	var over := r.has_point(get_viewport().get_mouse_position())
	draw_rect(r, Color(0.62, 0.45, 0.13) if over else (Color(0.45, 0.32, 0.09) if strong else Color(0.16, 0.14, 0.1, 0.95)))
	draw_rect(r, Color(1, 0.82, 0.3), false, 2)
	txt(p + Vector2(0, 32), s, 21, PAPER, HORIZONTAL_ALIGNMENT_CENTER, 220)
	return r

func _menu_button(p: Vector2) -> void:
	options_rect = Rect2(p + Vector2(232, 0), Vector2(160, 46))
	draw_rect(options_rect, Color(0.62, 0.45, 0.13) if options_rect.has_point(get_viewport().get_mouse_position()) else Color(0.2, 0.17, 0.1, 0.95))
	draw_rect(options_rect, Color(1, 0.82, 0.3), false, 2)
	txt(options_rect.position + Vector2(0, 30), "Options", 20, PAPER, HORIZONTAL_ALIGNMENT_CENTER, 160)
	menu_rect = Rect2(p, Vector2(220, 46))
	var over := menu_rect.has_point(get_viewport().get_mouse_position())
	draw_rect(menu_rect, Color(0.62, 0.45, 0.13) if over else Color(0.2, 0.17, 0.1, 0.95))
	draw_rect(menu_rect, Color(1, 0.82, 0.3), false, 2)
	txt(p + Vector2(0, 30), "Main menu" if not Battle.campaign() else "Leave the field", 20, PAPER, HORIZONTAL_ALIGNMENT_CENTER, 220)
