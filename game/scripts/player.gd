class_name Player extends Node3D
## Camera, riding, choosing units and giving orders.

# The order wheel: hold Q, push the mouse towards an order, let go. Clockwise from the top.
# Each kind of unit only shows what it can do. With mixed units you get what they have in common.
const NAMES := {attack = "Attack", charge = "Charge", vcharge = "Volley and charge", flank = "Flank", counter = "Counter-flank", skirmish = "Skirmish", stand = "Hold position",
	back = "Fall back", reserve = "Call reserves", goto = "Move here", freetarget = "Free targets", target = "This target", ball = "Ball shot", canister = "Canister shot"}
const INF_WHEEL := ["attack", "charge", "vcharge", "flank", "skirmish", "counter", "back", "stand", "reserve", "goto"]
const CAV_WHEEL := ["charge", "flank", "skirmish", "counter", "back", "stand", "goto"]
const ART_WHEEL := ["freetarget", "target", "canister", "back", "goto", "ball"]
# F opens the drill book, for those who want to do the officers' work themselves.
const DRILL := [["p10", "Forward 10 paces"], ["p25", "Forward 25 paces"], ["p50", "Forward 50 paces"], ["p75", "Forward 75 paces"], ["face", "Face where I look"],
	["line", "Form line"], ["column", "Form column"], ["square", "Form square"], ["volley", "Fire a volley"], ["fire", "Hold fire / fire at will"]]
var battle: Battle
var cam: Camera3D
var yaw := 0.0
var pitch := -0.22
var dist := 7.5
var fov := 68.0
var shake := 0.0
var selected: Array[Unit] = []
var look_at_ground := Vector2.ZERO
var ghost: MeshInstance3D
var im: ImmediateMesh
var looked_man := ""
var man_t := 0.0
var orbit := 0.0
var last_us := 0
var fly := Vector2.ZERO     # where the view hangs while you are down
var deploy: Deploy
var drill := false         # drill book open
var q_down := false
var q_t := 0.0
var wheel := false         # order wheel open
var wheel_v := Vector2.ZERO
var placing := false      # Move here was chosen: the next left click says where
var place_rider := false
var place_turn := 0.0      # turned with the mouse wheel
var place_form := -1       # Unit.Form they should take up when they get there, or -1 to stay as they are
var dragging := false      # the left button is down: the spot is fixed, the mouse draws the front
var drag_at := Vector2.ZERO
var drag_v := Vector2.ZERO # how far the hand has moved, x to the right and y towards you
var drag_ms := 0
var drag_zoom := false     # the spyglass was up when the drag began
var rise := 0.0            # the view climbs while you draw
var lift := 0.0           # the view rises a little while you point
var sent := {}             # unit -> where you last sent it, shown until it gets there
var slices: Array = INF_WHEEL   # the orders on the open wheel
const GHOST_TIME := 90.0  # seconds until you forget where a hidden enemy was last seen
var note := {}             # what kind of place you are pointing at, see ground_note()
var note_ms := 0

func setup(b: Battle) -> void:
	battle = b
	deploy = Deploy.new()
	add_child(deploy)
	deploy.setup(b, self)
	cam = Camera3D.new()
	cam.far = 2500.0
	cam.near = 0.15
	add_child(cam)
	cam.make_current()
	im = ImmediateMesh.new()
	ghost = MeshInstance3D.new()
	ghost.mesh = im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	ghost.material_override = m
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ghost)

func start() -> void:
	if not battle.begun:
		battle.deploying = true
		deploy.open()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	battle.running = true
	battle.set_speed()
	if not battle.sfx.wind.playing: battle.sfx.start_loops()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e: InputEvent) -> void:
	if battle.deploying:
		deploy.input(e)
		return
	if e is InputEventMouseMotion and dragging:
		drag_v = (drag_v + e.relative).limit_length(Config.DRAG_REACH)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and dragging:
		_place()
	elif e is InputEventMouseMotion and wheel:
		wheel_v = (wheel_v + e.relative).limit_length(150.0)
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k: float = 0.0025 * fov / 68.0 * Settings.V.mouse
		yaw -= e.relative.x * k
		pitch = clampf(pitch - e.relative.y * k * (-1.0 if Settings.V.flip else 1.0), -1.2, 0.5)
	elif e is InputEventMouseButton and e.pressed and placing and battle.running and e.button_index != MOUSE_BUTTON_RIGHT:
		match e.button_index:
			MOUSE_BUTTON_LEFT: _start_drag()
			MOUSE_BUTTON_WHEEL_UP: _turn_place(-PI / 12.0)
			MOUSE_BUTTON_WHEEL_DOWN: _turn_place(PI / 12.0)
	elif e is InputEventMouseButton and e.pressed:
		if not battle.running:
			if e.button_index == MOUSE_BUTTON_LEFT:
				if battle.hud.options_rect.has_point(e.position): Options.open(battle.hud)
				elif battle.hud.menu_rect.has_point(e.position):
					if Battle.campaign():
						battle.report_back(not battle.over)
						return
					Engine.time_scale = 1.0
					get_tree().change_scene_to_file("res://menu.tscn")
				elif battle.over and not battle.hud.again_rect.has_point(e.position):
					battle.hud.end_t = maxf(battle.hud.end_t, 9.0)   # a click hurries the counting
				elif battle.over:
					Engine.time_scale = 1.0
					Battle.quick()
					get_tree().reload_current_scene()
				else: start()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if not battle.frozen: battle.generals[0].slash()
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP: dist = maxf(4.0, dist - 0.8)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: dist = minf(16.0, dist + 0.8)
	elif e is InputEventKey and e.pressed and not e.echo:
		_key(e)
	elif e is InputEventKey and not e.pressed and (e.physical_keycode if e.physical_keycode != 0 else e.keycode) == KEY_Q and q_down:
		_let_go(e.ctrl_pressed)

func _key(e: InputEventKey) -> void:
	var k := e.physical_keycode if e.physical_keycode != 0 else e.keycode
	if k == KEY_ESCAPE:
		# one step back at a time: what you are doing, then the chosen units, then the menu
		if battle.running and placing:
			_stop_placing()
		elif battle.running and wheel:
			_shut_wheel()
		elif battle.running and drill:
			drill = false
		elif battle.running and not selected.is_empty():
			selected.clear()
		elif battle.running:
			battle.running = false
			battle.frozen = false
			_shut_wheel()
			battle.set_speed()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif not battle.over:
			start()
		return
	if not battle.running:
		return
	if k == KEY_SPACE:
		battle.frozen = not battle.frozen
		battle.set_speed()
		return
	if k == KEY_TAB:
		battle.slow = not battle.slow
		battle.set_speed()
		return
	if k == KEY_Q:
		_stop_placing()
		q_down = true
		q_t = 0.0
	elif placing and k in [KEY_Z, KEY_X, KEY_C]:
		_choose_form({KEY_Z: Unit.Form.LINE, KEY_X: Unit.Form.COLUMN, KEY_C: Unit.Form.SQUARE}[k])
	elif k == KEY_F:
		if selected.is_empty(): _pick_looked()
		drill = not drill and not selected.is_empty()
	elif drill and k >= KEY_0 and k <= KEY_9:
		order(DRILL[posmod(k - KEY_1, 10)][0], e.ctrl_pressed)
		drill = false
	elif k >= KEY_0 and k <= KEY_9:
		pick(k - KEY_0, e.ctrl_pressed)
	elif k == KEY_E and not battle.frozen:
		var g := battle.generals[0]
		if g.speech():
			battle.hud.log_line("You wave your hat and call to the men! %d units cheer" % g.saluted, Color(1, 0.85, 0.4))
	elif k == KEY_T:
		_ask_for_help()
	elif k == KEY_N:
		battle.hud.map_on = not battle.hud.map_on
	elif k == KEY_M:
		battle.nets[0].move_post(look_at_ground)
		battle.hud.log_line("The signal post packs up and moves", Color(1, 0.93, 0.75))

## T: ask the general who came along to help here: against the enemy you look at, by the unit you have chosen, or on that ground.
func _ask_for_help() -> void:
	var friends := battle.ais.filter(func(a: CommanderAI) -> bool: return a is AllyAI and a.side == 0)
	if friends.is_empty():
		battle.hud.log_line("There is no other general here to ask", Color(1, 0.8, 0.5))
		return
	var foe := looked_foe(false)
	var at: Vector2 = believed(foe).at if foe else (selected[0].anchor if not selected.is_empty() else look_at_ground)
	friends.sort_custom(func(a: AllyAI, b: AllyAI) -> bool: return a.where().distance_to(at) < b.where().distance_to(at))
	(friends[0] as AllyAI).asked(at, foe)

func _open_wheel() -> void:
	if selected.is_empty(): _pick_looked()
	if selected.is_empty():
		battle.hud.log_line("Choose a unit first: 1-9, or look at one and tap Q", Color(1, 0.8, 0.5))
		q_down = false
		return
	slices = orders_for(selected)
	wheel = true
	drill = false
	wheel_v = Vector2.ZERO
	battle.choosing = true
	battle.set_speed()

func _shut_wheel() -> void:
	q_down = false
	wheel = false
	battle.choosing = false
	battle.set_speed()

## Which slice the mouse is pushed towards, or -1 near the middle.
func slice() -> int:
	if not wheel or wheel_v.length() < 38.0:
		return -1
	return posmod(roundi((wheel_v.angle() + PI * 0.5) / (TAU / slices.size())), slices.size())

func _let_go(rider: bool) -> void:
	var k := slice()
	var was := wheel
	_shut_wheel()
	if was and k >= 0:
		if slices[k] == "goto": _start_placing(rider)
		else: order(slices[k], rider)
	elif not was: _pick_looked()   # a quick tap chooses the unit you look at

func _start_placing(rider: bool) -> void:
	placing = true
	place_rider = rider
	place_turn = 0.0
	place_form = -1
	note = {}
	battle.choosing = true   # time crawls while you point
	battle.set_speed()

func _stop_placing() -> void:
	if placing:
		placing = false
		dragging = false
		battle.choosing = false
		battle.set_speed()

func _place() -> void:
	order("goto", place_rider)
	_stop_placing()

## The button goes down: they will stand here. What the mouse does until it comes up says which way they face.
func _start_drag() -> void:
	dragging = true
	drag_at = look_at_ground
	drag_v = Vector2.ZERO
	drag_ms = Time.get_ticks_msec()
	drag_zoom = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)

func _notification(what: int) -> void:
	# the button may come up while another window has the mouse, so nothing is sent
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: dragging = false

## The mouse moves the pointer over the ground as if you saw it from above, not along the screen: up is away
## from you, down is towards you. So a short pull turns them all the way round, however far off they are.
func drag_pull() -> Vector2:
	var f := cam_dir()
	var k := clampf(Vector2(cam.position.x, cam.position.z).distance_to(drag_at) / 700.0, Config.DRAG_SCALE.x, Config.DRAG_SCALE.y)
	return (Vector2(-f.y, f.x) * drag_v.x - f * drag_v.y) * k

## Has the hand moved enough to mean a direction, or is this still just a click?
func drawn() -> bool:
	return dragging and Time.get_ticks_msec() - drag_ms > Config.DRAG_CLICK * 1000.0 and drag_pull().length() >= Config.DRAG_START

func _turn_place(a: float) -> void:
	if drawn(): drag_v = drag_v.rotated(a)
	else: place_turn = wrapf(place_turn + a, -PI, PI)

## Z, X, C while you point: how they form up when they get there. The same key again takes it back.
func _choose_form(f: Unit.Form) -> void:
	if not selected.any(func(u: Unit) -> bool: return can_form(u, f)):
		battle.hud.log_line("Those units can't form up like that", Color(1, 0.8, 0.5))
		return
	place_form = -1 if place_form == f else f

static func can_form(u: Unit, f: Unit.Form) -> bool:
	return u.kind == Unit.Kind.INF or (u.kind == Unit.Kind.CAV and f != Unit.Form.SQUARE)

## The formation this unit will stand in when it has marched there.
func form_there(u: Unit) -> Unit.Form:
	if place_form >= 0 and can_form(u, place_form): return place_form as Unit.Form
	return Unit.Form.LINE if u.form == Unit.Form.SQUARE else u.form   # a square opens up to march

func place_at() -> Vector2:
	return drag_at if dragging else look_at_ground

func place_face() -> Vector2:
	if drawn(): return drag_pull().normalized()
	return cam_dir().rotated(place_turn if placing else 0.0)

## Where the chosen units will really end up if you click now, fences counted in.
func place_plan() -> Dictionary:
	var out := {}
	var lay := layout(place_at(), place_face(), true)
	for u: Unit in lay:
		if u.gone: continue
		var spot := u.cover_for(lay[u].at, lay[u].face, form_there(u))
		out[u] = {at = spot.at, face = spot.face, cover = true} if not spot.is_empty() else {at = lay[u].at, face = lay[u].face, cover = false}
		out[u].form = form_there(u)
		out[u].size = u.size_in(out[u].form)
	return out

static func can_do(u: Unit, type: String) -> bool:
	if not NAMES.has(type):
		return true   # drill orders
	match u.kind:
		Unit.Kind.CAV: return type in CAV_WHEEL
		Unit.Kind.ART: return type in ART_WHEEL
	if type == "skirmish": return u.skirmisher()
	return type in INF_WHEEL and not (type == "reserve" and u.is_reserve)

static func orders_for(us: Array) -> Array:
	var kinds := us.map(func(u: Unit) -> int: return u.kind)
	var base: Array = ART_WHEEL if Unit.Kind.ART in kinds else (CAV_WHEEL if Unit.Kind.CAV in kinds else INF_WHEEL)
	return base.filter(func(t: String) -> bool: return us.all(func(u: Unit) -> bool: return can_do(u, t)))

func pick(num: int, add: bool) -> void:
	if not add:
		selected.clear()
	for u in battle.units:
		if u.yours() and not u.gone and (u.key == num or (num == 0 and u.key <= 5)):
			if u in selected and add: selected.erase(u)
			elif not u in selected: selected.append(u)

func _pick_looked() -> void:
	var best: Unit
	var bd := 0.2
	var f := -cam.global_basis.z
	for u in battle.units:
		if u.yours() and not u.gone:
			var a := f.angle_to(Terrain.v3(u.anchor, 1.5) - cam.global_position)
			if a < bd:
				bd = a
				best = u
	if best:
		selected = [best]

func cam_dir() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))

## Where each selected unit would stand if told to march to the point you look at.
## marching: count with the formation they will have there, not the one they have now.
func layout(at: Vector2, f: Vector2, marching := false) -> Dictionary:
	var r := Vector2(-f.y, f.x)
	var us := selected.duplicate()
	us.sort_custom(func(a: Unit, b: Unit) -> bool: return a.anchor.dot(r) < b.anchor.dot(r))
	var total := 0.0
	var wide := {}
	for u: Unit in us:
		wide[u] = u.size_in(form_there(u)).x if marching else u.half_w
		total += wide[u] * 2.0 + 7.0
	var x := -total * 0.5
	var out := {}
	for u: Unit in us:
		x += wide[u] + 3.5
		out[u] = {at = (at + r * x).clamp(Vector2(-350, -300), Vector2(350, 300)), face = f}
		x += wide[u] + 3.5
	return out

func order(type: String, rider := false) -> void:
	selected = selected.filter(func(u: Unit) -> bool: return not u.gone)
	if selected.is_empty():
		battle.hud.log_line("Choose a unit first (1-9)", Color(1, 0.8, 0.5))
		return
	var net := battle.nets[0]
	if not battle.generals[0].up():
		return
	var data := {}
	var to: Array = selected
	if type.begins_with("p") and type.substr(1).is_valid_int():
		for u in selected: data[u] = {paces = int(type.substr(1))}
		type = "forward"
	if type == "fire":
		type = "free" if selected[0].hold_fire else "hold"
	to = selected.filter(func(u: Unit) -> bool: return can_do(u, type))
	if to.is_empty():
		battle.hud.log_line("Those units can't do that", Color(1, 0.8, 0.5))
		return
	match type:
		"attack", "flank", "skirmish", "charge", "vcharge":
			# only riders sent to charge or round the flank can go after men who run
			var t := looked_foe(false)
			var prey := looked_foe() if type in ["charge", "flank"] else t
			for u: Unit in to: data[u] = {foe = prey if u.kind == Unit.Kind.CAV else _share_out(u, t, to.size()), at = u.anchor}
		"target":
			var t := looked_enemy()
			if t == null:
				battle.hud.log_line("Look at the enemy unit the guns should fire at", Color(1, 0.8, 0.5))
				return
			for u: Unit in to: data[u] = {foe = t, at = Vector2.INF}
		"goto":
			data = layout(place_at(), place_face(), true)
			if place_form >= 0:
				for u: Unit in data: if can_form(u, place_form): data[u].form = place_form
			if drawn():
				for u: Unit in data: data[u].drawn = true
			var plan := place_plan()
			for u: Unit in plan: sent[u] = plan[u].merged({t = battle.time, order = u.last_order_t})
		"face":
			for u in selected: data[u] = {face = cam_dir()}
		"reserve":
			_call_reserves(rider)
			return
	if not type in Unit.SIDE_ORDERS and type != "goto":
		for u: Unit in to: sent.erase(u)
	net.send(to, type, data, rider)

## The enemy unit under the crosshair, or null to let the officers choose. Only enemies you can see.
func looked_enemy() -> Unit:
	var u := _aimed(false)
	return u if u else _near_enemy(look_at_ground, 45.0)

## The same, but the mark of an enemy who has gone out of sight will do too.
## With cavalry chosen also one that is running, unless somebody still in order is nearer the crosshair.
func looked_foe(runners := true) -> Unit:
	runners = runners and selected.any(func(s: Unit) -> bool: return s.kind == Unit.Kind.CAV)
	var u := _aimed(true, runners)
	return u if u else _near_enemy(look_at_ground, 45.0, runners)

func _aimed(ghosts: bool, runners := false) -> Unit:
	var best: Unit
	var bd := 0.09
	var f := -cam.global_basis.z
	for u in battle.units:
		if u.side == 1 and (u.active() or (runners and u.fleeing() and battle.vision.sees(0, u))):
			var seen := battle.vision.sees(0, u)
			var g := {at = u.anchor} if seen else (ghost_of(u) if ghosts else {})
			if g.is_empty(): continue
			var to_u := Terrain.v3(g.at, 1.5) - cam.global_position
			var a := f.angle_to(to_u) - atan(u.half_w * 0.6 / maxf(to_u.length(), 1.0)) + (0.0 if seen else 0.01)
			if a < bd:
				bd = a
				best = u
	return best

func _near_enemy(p: Vector2, maxd: float, runners := false) -> Unit:
	var best: Unit
	for u in battle.units:
		if u.side == 1 and (u.active() or (runners and u.fleeing())) and u.anchor.distance_to(p) < maxd and battle.vision.sees(0, u):
			maxd = u.anchor.distance_to(p)
			best = u
	return best

## Where a hidden enemy was last seen: {at, face, t}. Empty if you see him now, never did, or have forgotten.
func ghost_of(u: Unit) -> Dictionary:
	if u.gone or battle.vision.sees(0, u): return {}
	var g := battle.vision.last_seen(0, u)
	return g if not g.is_empty() and battle.time - g.t < GHOST_TIME else {}

## Where you believe this enemy stands: {at, face}. Never gives away someone who is hidden.
func believed(u: Unit) -> Dictionary:
	if battle.vision.sees(0, u): return {at = u.anchor, face = u.face}
	return battle.vision.last_seen(0, u)

## Where you know of enemies, nearest to p first.
func known_enemies(p: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for u in battle.units:
		if u.side == 1 and u.active():
			if battle.vision.sees(0, u): out.append(u.anchor)
			else:
				var g := ghost_of(u)
				if not g.is_empty(): out.append(g.at)
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(p) < b.distance_squared_to(p))
	return out

## What kind of place this is for a unit: {rise, above, high, low, hide}.
## spots: unit -> {at, face}. eyes: where the enemy may be looking from. above: what the height is compared with.
func ground_note(spots: Dictionary, eyes: Array[Vector2], above := "") -> Dictionary:
	if spots.is_empty(): return {}
	var rise := 0.0
	var woods := true
	var hidden := not eyes.is_empty()
	for u: Unit in spots:
		var c: Vector2 = spots[u].at
		var r: Vector2 = Vector2(-spots[u].face.y, spots[u].face.x) * (spots[u].size.x if spots[u].has("size") else u.half_w) * 0.85
		var from: Vector2 = eyes[0] if above != "" and not eyes.is_empty() else u.anchor
		rise += (Terrain.at(c.x, c.y) - Terrain.at(from.x, from.y)) / spots.size()
		# both ends of the line count, or half of it would stick out
		for p: Vector2 in ([c, c - r, c + r] if spots.size() < 3 else [c]):
			woods = woods and Terrain.wooded(p)
			for i in mini(eyes.size(), 12):
				if not hidden: break
				hidden = not Terrain.clear_view(Terrain.v3(eyes[i], 2.0), Terrain.v3(p, 1.6))
	return {rise = rise, above = above if not eyes.is_empty() else "", hide = "in the trees" if woods else ("out of the enemy's sight" if hidden else "")}

## The note for the place you point at with Move here. Looked up a few times a second, not every frame.
func place_note(plan: Dictionary) -> Dictionary:
	var now := Time.get_ticks_msec()
	if note.is_empty() or now - note_ms > 200:
		note_ms = now
		note = ground_note(plan, known_enemies(place_at()), " over the enemy")
	return note

## Several companies sent at one enemy also take on his neighbours, each the one in front of it.
func _share_out(u: Unit, t: Unit, count: int) -> Unit:
	if t == null or count < 2 or u.kind != Unit.Kind.INF:
		return t
	var best := t
	var bs := 1e9
	var c: Vector2 = believed(t).at
	for e in battle.units:
		if e.side == 1 and e.active() and e.kind == Unit.Kind.INF and (e == t or battle.vision.sees(0, e)):
			var p: Vector2 = believed(e).at
			if p.distance_to(c) >= 60.0 * count: continue
			var s := absf((p - u.anchor).dot(u.right())) + p.distance_to(c) * 0.3
			if s < bs:
				bs = s
				best = e
	return best

func _call_reserves(rider: bool) -> void:
	var used := {}
	for t in selected:
		if t.kind != Unit.Kind.INF or t.is_reserve or t.n >= t.start_n - 3:
			continue
		var best: Unit
		for r in battle.units:
			if r.yours() and r.is_reserve and r.active() and r.n - int(used.get(r, 0)) > 5:
				if best == null or r.anchor.distance_to(t.anchor) < best.anchor.distance_to(t.anchor):
					best = r
		if best == null:
			battle.hud.log_line("There are no reserves left", Color(1, 0.8, 0.5))
			return
		used[best] = int(used.get(best, 0)) + t.start_n - t.n
		battle.nets[0].send([best], "reserve", {best: {to = t}}, rider)
	if used.is_empty():
		battle.hud.log_line("Choose an infantry company that has lost men", Color(1, 0.8, 0.5))

func _process(scaled: float) -> void:
	# the camera keeps its own time, so you can look around while the battle stands still
	var now_us := Time.get_ticks_usec()
	var dt := clampf((now_us - last_us) / 1000000.0, 0.0, 0.1) if last_us > 0 and Engine.time_scale < 1.0 else scaled
	last_us = now_us
	var g := battle.generals[0]
	if battle.deploying:
		deploy.frame(dt)
		return
	if not battle.running and battle.time == 0.0:
		orbit += dt * 0.05
		var c := Vector2(sin(orbit + 0.5) * 60.0, 150.0 + cos(orbit) * 10.0)
		cam.position = Terrain.v3(c, 6.0)
		cam.look_at(Terrain.v3(Vector2(0, 95), 1.0))
		return
	if q_down and not wheel:
		q_t += dt
		if q_t > 0.16: _open_wheel()
	if battle.running:
		var mv := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
		var f := cam_dir()
		g.wish = (f * mv.y + Vector2(-f.y, f.x) * mv.x).normalized() if mv != Vector2.ZERO else Vector2.ZERO
		g.gallop = Input.is_physical_key_pressed(KEY_SHIFT)
		if not g.up() and not battle.frozen:
			fly = (fly + g.wish * (45.0 if g.gallop else 22.0) * dt).clamp(Vector2(-350, -300), Vector2(350, 300))
	var zoom := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and battle.running
	if dragging: zoom = drag_zoom   # the view stands still while you draw
	fov = lerpf(fov, 16.0 if zoom else 68.0 + g.speed * 0.6, 1.0 - exp(-dt * 12.0))
	cam.fov = fov
	shake = maxf(0.0, shake - dt)
	if placing and (selected.is_empty() or not battle.running or not g.up()): _stop_placing()
	lift = lerpf(lift, 1.0 if placing and not zoom else 0.0, 1.0 - exp(-dt * 7.0))
	var focus := Terrain.v3(g.pos if g.up() else fly, 3.0 + 11.0 * lift)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clampf(pitch - 0.13 * lift, -1.3, 0.5))
	var back := b * Vector3(0.0 if zoom else 1.1, 0.0, 0.0 if zoom else dist + 5.0 * lift)
	var cp := focus + back
	cp.y = maxf(cp.y, Terrain.at(cp.x, cp.z) + 0.8)
	cam.position = cp + Vector3(randf() - 0.5, randf() - 0.5, 0) * shake
	rise = lerpf(rise, 1.0 if drawn() and not zoom else 0.0, 1.0 - exp(-dt * 5.0))
	if rise > 0.002:
		# up and over, with the crosshair held on the spot, so that a far front is not just a thin line
		cam.position.y += rise * minf(Vector2(cp.x, cp.z).distance_to(drag_at) * Config.DRAG_RISE, Config.DRAG_RISE_MAX)
		var to := Terrain.v3(drag_at) - cam.position
		b = Basis(Vector3.UP, lerp_angle(yaw, atan2(-to.x, -to.z), rise)) * Basis(Vector3.RIGHT, lerpf(b.get_euler().x, atan2(to.y, Vector2(to.x, to.z).length()), rise))
	cam.basis = b
	g.fig.visible = not zoom
	var hit := Terrain.raycast(cam.position, -b.z)
	if hit == Vector3.INF:
		look_at_ground = g.pos + cam_dir() * 250.0
	else:
		look_at_ground = Vector2(hit.x, hit.z)
	look_at_ground = look_at_ground.clamp(Vector2(-350, -300), Vector2(350, 300))
	man_t -= dt
	if man_t <= 0.0:
		man_t = 0.15
		_find_man()
	_draw_ghost()

func _find_man() -> void:
	looked_man = ""
	var o := cam.position
	var f := -cam.basis.z
	var best := 0.9
	for u in battle.units:
		if u.gone or u.side == 1 and not battle.vision.sees(0, u): continue
		if u.anchor.distance_to(battle.generals[0].pos) > (150.0 if fov < 30.0 else 50.0):
			continue
		for i in u.n:
			var p := Vector3(u.pos[i].x, 0, u.pos[i].y)
			var rough := p - o
			rough.y = 0
			var l := rough.length()
			if l < 2.0 or l > (110.0 if fov < 30.0 else 26.0) or rough.dot(Vector3(f.x, 0, f.z)) < l * 0.85:
				continue
			p.y = Terrain.at(p.x, p.z) + 1.3
			var d := p - o
			var off := d.cross(f).length()
			if off + l * 0.01 < best:
				best = off + l * 0.01
				looked_man = Names.describe(u, i)

func _draw_ghost() -> void:
	im.clear_surfaces()
	if not battle.running:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var gold := Color(1, 0.85, 0.35, 0.75)
	_forget_sent()
	for u in battle.units:
		if u.side != 1: continue
		var g := ghost_of(u)
		if not g.is_empty():
			var a: float = 1.0 - (battle.time - g.t) / GHOST_TIME
			_rect(g.at - g.face * u.half_d, g.face, u.half_w + 0.5, u.half_d + 1.0, Color(1, 0.88, 0.84, 0.2 + 0.65 * a), _far(g.at) * 1.2)
			# a thin pole up to the label, or you would never find it from the saddle
			var side := cam.basis.x * _far(g.at) * 0.3
			var foot := Terrain.v3(g.at, 0.1)
			_quad(foot - side, foot + side, foot + Vector3(0, 7, 0) - side, foot + Vector3(0, 7, 0) + side, Color(1, 0.88, 0.84, 0.2 + 0.5 * a))
	if not selected.is_empty():
		var f := cam_dir()
		var k := slice()
		var want: String = "goto" if placing else (slices[k] if k >= 0 else "")
		var foe := looked_enemy() if want == "target" else looked_foe()
		var fp := believed(foe) if foe else {}
		var fr := Vector2.ZERO
		if foe: fr = Vector2(-fp.face.y, fp.face.x)
		var red := Color(1, 0.35, 0.25, 0.8)
		if want == "goto":
			var lay := place_plan()
			for u: Unit in lay: _foot(lay[u], Color(0.5, 1, 0.5, 0.9) if lay[u].cover else gold)
			_mark(place_at(), gold, 0.6 if dragging else 1.0)
			_front(lay)
			for u in selected: _strip(u.anchor, lay[u].at if lay.has(u) else u.anchor, Color(1, 0.85, 0.35, 0.35), _far(place_at()) * 0.6)
		if foe and want in ["", "attack", "charge", "vcharge", "flank", "skirmish", "target"]:
			_rect(fp.at - fp.face * foe.half_d, fp.face, foe.half_w + 1.0, foe.half_d + 1.5, red)
		for u in selected:
			if u.gone: continue
			if sent.has(u) and want != "goto":
				var s: Dictionary = sent[u]
				var pale := Color(0.5, 1, 0.5, 0.6) if s.cover else Color(1, 0.85, 0.35, 0.6)
				_foot(s, pale)
				_mark(s.at, pale, 0.6)
			_rect(u.anchor - u.face * (u.half_d if u.form != Unit.Form.SQUARE else 0.0), u.face, u.half_w + 0.8, u.half_d + 1.2, Color(0.5, 0.9, 1, 0.6))
			if foe and want in ["attack", "charge", "vcharge", "skirmish", "target"] and can_do(u, want):
				_strip(u.anchor, believed(_share_out(u, foe, selected.size())).at, red, 0.25)
			elif foe and want == "flank" and can_do(u, want):
				var c: Vector2 = fp.at
				var sd := 1.0 if (u.anchor - c).dot(fr) >= 0.0 else -1.0
				var wide := foe.half_w + Config.FLANK_WIDTH
				var p1: Vector2 = c + fr * sd * (wide + 20.0) + fp.face * 45.0
				_strip(u.anchor, p1, red, 0.25)
				_strip(p1, c + fr * sd * wide, red, 0.25)
				_strip(c + fr * sd * wide, c + fr * sd * foe.half_w, red, 0.25)
			if drill:
				for i in Config.PACES.size():
					var c: Vector2 = u.anchor + u.face * float(Config.PACES[i]) * Config.PACE
					_strip(c - u.right() * u.half_w, c + u.right() * u.half_w, Color(1, 0.85, 0.35, 0.95 - 0.12 * i), 0.3)
			elif u.kind == Unit.Kind.INF and u.state != Unit.St.ROUT and u.form != Unit.Form.SQUARE:
				# how far your muskets reach: deadly, fair, very poor
				for q: Array in [[25.0, Color(1, 0.3, 0.2, 0.75)], [50.0, Color(1, 0.65, 0.2, 0.6)], [100.0, Color(1, 1, 0.9, 0.35)]]:
					var m: Vector2 = u.anchor + u.face * float(q[0]) * u.reach()
					_strip(m - u.right() * u.half_w, m + u.right() * u.half_w, q[1], 0.22)
	var gen := battle.generals[0]
	if gen.ring > 0.0:
		var last := gen.pos + Vector2(Config.SPEECH_RADIUS, 0)
		for i in range(1, 49):
			var p := gen.pos + Vector2.from_angle(TAU * i / 48.0) * Config.SPEECH_RADIUS
			_strip(last, p, Color(1, 0.85, 0.35, minf(gen.ring, 1.0) * 0.9), 0.4)
			last = p
	# the invisible thread between your flagman and the post
	var net := battle.nets[0]
	if net.msgs.any(func(m: Dictionary) -> bool: return m.stage == 0):
		_beam(battle.generals[0].flag_top(), net.top(), Color(0.5, 1, 0.5, 0.7) if net.link_reason == "" else Color(1, 0.25, 0.2, 0.7))
	for m: Dictionary in net.msgs:
		if m.stage == 2:
			for u: Unit in m.to:
				_beam(net.top(), u.flag_top(), Color(0.5, 1, 0.5, 0.7) if m.to[u].why == "" else Color(1, 0.25, 0.2, 0.7))
	_strip(Vector2(0, -900), Vector2(0, -900.1), Color(0, 0, 0, 0)) # keeps the surface non-empty
	im.surface_end()

## A place you sent someone to is marked until he stands there, or has other worries.
func _forget_sent() -> void:
	for u: Unit in sent.keys():
		var s: Dictionary = sent[u]
		var there: bool = u.state == Unit.St.HOLD and u.anchor.distance_to(s.at) < 3.0
		if there or u.gone or battle.time - s.t > 120.0 or u.state in [Unit.St.ROUT, Unit.St.MELEE]: sent.erase(u)

## The ground a unit will stand on. The place is the middle of its front, or of the whole square.
func _foot(s: Dictionary, col: Color) -> void:
	_rect(s.at - s.face * (0.0 if s.form == Unit.Form.SQUARE else s.size.y), s.face, s.size.x, maxf(s.size.y, 1.0), col, _far(s.at))

## A big arrow from the middle of the front: which way they will face. While you draw, its point follows your hand.
func _front(lay: Dictionary) -> void:
	if lay.is_empty(): return
	var c := Vector2.ZERO
	var f := Vector2.ZERO
	var safe := true
	for u: Unit in lay:
		var out: float = lay[u].size.y if lay[u].form == Unit.Form.SQUARE else 0.0
		c += (lay[u].at + lay[u].face * out) / lay.size()
		f += lay[u].face
		safe = safe and lay[u].cover
	if f.length() < 0.1: f = place_face()
	f = f.normalized()
	var w := _far(c)
	var l := 7.0 + w * 14.0
	if drawn(): l = maxf(l, drag_pull().length())
	var col := Color(0.45, 1, 0.45, 0.95) if safe else Color(1, 0.8, 0.2, 0.95)
	if not dragging: col.a = 0.6
	var r := f.orthogonal()
	var head := minf(2.0 + w * 4.0, l * 0.5)
	var neck := c + f * (l - head)
	_strip(c, neck, col, 0.25 + w * 0.9)
	# the head in slices, so that it lies on the slope
	for i in 6:
		var a := i / 6.0
		var b := (i + 1) / 6.0
		var p := neck + f * head * a
		var q := neck + f * head * b
		var pw := r * head * 0.75 * (1.0 - a)
		var qw := r * head * 0.75 * (1.0 - b)
		_quad(Terrain.v3(p - pw, 0.2), Terrain.v3(p + pw, 0.2), Terrain.v3(q - qw, 0.2), Terrain.v3(q + qw, 0.2), col)

func _strip(a: Vector2, b: Vector2, c: Color, thick := 0.12) -> void:
	var n := maxi(1, int(a.distance_to(b) / 3.0))
	var w := (b - a).normalized().orthogonal() * thick
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		_quad(Terrain.v3(p - w, 0.15), Terrain.v3(p + w, 0.15), Terrain.v3(q - w, 0.15), Terrain.v3(q + w, 0.15), c)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	for v: Vector3 in [a, b, c, b, d, c]:
		im.surface_set_color(col)
		im.surface_add_vertex(v)

## Lines on the ground get wider with distance, so they can still be seen.
func _far(p: Vector2) -> float:
	return clampf(Vector2(cam.position.x, cam.position.z).distance_to(p) * 0.005, 0.12, 1.0)

## A circle with a cross in it, and a thin pole so that you find it behind a rise.
func _mark(p: Vector2, col: Color, size := 1.0) -> void:
	var w := _far(p)
	var r := (2.0 + w * 5.0) * size
	var last := p + Vector2(r, 0)
	for i in range(1, 25):
		var q := p + Vector2.from_angle(TAU * i / 24.0) * r
		_strip(last, q, col, w)
		last = q
	for a: float in [0.25, 0.75]:
		var d := Vector2.from_angle(PI * a) * r * 0.62
		_strip(p - d, p + d, col, w)
	var side := cam.basis.x * w * 0.35
	var foot := Terrain.v3(p, 0.1)
	var top := Vector3(0, 5.0 + w * 9.0, 0)
	_quad(foot - side, foot + side, foot + top - side, foot + top + side, Color(col, 0.55))

func _rect(c: Vector2, f: Vector2, hw: float, hd: float, col: Color, thick := 0.12) -> void:
	var r := Vector2(-f.y, f.x)
	var a := c - r * hw + f * hd
	var b := c + r * hw + f * hd
	var d := c + r * hw - f * hd
	var e := c - r * hw - f * hd
	_strip(a, b, col, thick)
	_strip(b, d, col, thick)
	_strip(d, e, col, thick)
	_strip(e, a, col, thick)
	_strip(a.lerp(b, 0.5) - r * 1.5, a.lerp(b, 0.5) + f * 2.5, col, thick)
	_strip(a.lerp(b, 0.5) + r * 1.5, a.lerp(b, 0.5) + f * 2.5, col, thick)

func _beam(a: Vector3, b: Vector3, col: Color) -> void:
	var n := maxi(2, int(a.distance_to(b) / 5.0))
	a = a.move_toward(b, 6.0)
	var ph := fposmod(battle.time * 1.6, 1.0)
	for i in n:
		var p := a.lerp(b, (i + ph) / n)
		var q := a.lerp(b, minf((i + ph + 0.45) / n, 1.0))
		var w := Vector3(0, clampf(p.distance_to(cam.position) * 0.0016, 0.012, 0.3), 0)
		_quad(p - w, p + w, q - w, q + w, col)
