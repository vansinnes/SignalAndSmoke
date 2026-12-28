class_name Deploy extends Node3D
## Before the battle: a view from above, a box to stay inside, and direct control of your troops.
## No flags are needed here, because the fighting has not started.

const GOLD := Color(1, 0.82, 0.3)
const RED := Color(1, 0.3, 0.22)
var battle: Battle
var player: Player
var walls: MeshInstance3D
var centre := Vector2(0, 150)
var zoom := 120.0
var yaw := 0.0
var tilt := -0.78
var held: Variant = null       # "units", "general", "post" while dragging with the left button
var from := Vector2.ZERO
var mouse_ground := Vector2.ZERO
var banding := false           # drawing a selection box on screen
var band_from := Vector2.ZERO
var lining := false            # drawing a line with the right button
var line_from := Vector2.ZERO
var home := {}                 # starting places, for Backspace
var note := ""
var note_t := 0.0
var spot := {}                 # about the place you drag a unit to, see Player.ground_note
var spot_ms := 0

func setup(b: Battle, p: Player) -> void:
	battle = b
	player = p

func open() -> void:
	if walls == null:
		_build_walls()
		for u in battle.units:
			if u.yours(): home[u] = [u.anchor, u.face, u.form]
		home["general"] = battle.generals[0].pos
		home["post"] = battle.nets[0].post
	walls.visible = true
	centre.x = battle.generals[0].pos.x
	battle.env.fog_density = 0.00015   # clear view from above

func close() -> void:
	battle.deploying = false
	walls.visible = false
	battle.env.fog_density = 0.0008
	held = null
	banding = false
	lining = false

func begin() -> void:
	close()
	player.selected.clear()
	battle.begun = true
	battle.clear_guns()
	player.yaw = 0.0
	player.pitch = -0.22
	player.start()
	battle.hud.log_line("The battle begins. From now on your orders travel by flag", GOLD)
	for i in range(2, battle.generals.size()):
		var g := battle.generals[i]
		if g.side == 0: battle.hud.log_line("%s leads his own men on your %s. T asks him for help where you look" % [g.title, "right" if g.pos.x > battle.generals[0].pos.x else "left"], Color(0.7, 1, 0.72))

## Throw this field away and go on to the next kind of country.
func another_field() -> void:
	if Battle.campaign():
		say("This is where the armies met")
		return
	var next: String = Terrain.KINDS[(Terrain.KINDS.find(Terrain.kind) + 1) % Terrain.KINDS.size()]
	Battle.quick()
	Terrain.want = next
	battle.get_tree().reload_current_scene()

func say(t: String) -> void:
	note = t
	note_t = 3.0

# ---------------------------------------------------------------- rules

## Push a spot back until the whole unit is inside the box.
func fit(u: Unit, at: Vector2, f: Vector2) -> Vector2:
	var z := Config.ZONE
	var lo := Vector2.ZERO
	var hi := Vector2.ZERO
	for c in u.corners(at, f):
		lo = lo.max(z.position - c)   # how far it sticks out on the left and front
		hi = hi.max(c - z.end)        # and on the right and back
	return at + lo - hi

func inside(p: Vector2, edge := 4.0) -> Vector2:
	var z := Config.ZONE.grow(-edge)
	return p.clamp(z.position, z.end)

static func _apart(a: Array[Vector2], b: Array[Vector2]) -> bool:
	# two rectangles are apart if some side of either separates them
	for q: Array[Vector2] in [a, b]:
		for i in 2:
			var ax := (q[i + 1] - q[i]).normalized()
			var a0 := INF
			var a1 := -INF
			var b0 := INF
			var b1 := -INF
			for c in a:
				a0 = minf(a0, c.dot(ax))
				a1 = maxf(a1, c.dot(ax))
			for c in b:
				b0 = minf(b0, c.dot(ax))
				b1 = maxf(b1, c.dot(ax))
			if a1 <= b0 or b1 <= a0:
				return true
	return false

## plan: unit -> [place, facing]. True when nobody ends up standing in someone else.
func room_for(plan: Dictionary) -> bool:
	for u: Unit in plan:
		var mine := u.corners(plan[u][0], plan[u][1])
		for o in battle.units:
			if o == u or o.side != 0:
				continue
			var theirs := o.corners(plan[o][0], plan[o][1]) if plan.has(o) else o.corners(o.anchor, o.face)
			if not _apart(mine, theirs):
				return false
	return true

func apply(plan: Dictionary) -> bool:
	if not room_for(plan):
		say("No room there. Another unit is in the way")
		return false
	for u: Unit in plan:
		u.deploy_at(plan[u][0], plan[u][1])
	return true

func drag_plan() -> Dictionary:
	var plan := {}
	for u in player.selected:
		plan[u] = [fit(u, u.anchor + mouse_ground - from, u.face), u.face]
	return plan

func line_plan() -> Dictionary:
	var a := line_from
	var b := mouse_ground
	var plan := {}
	if player.selected.is_empty():
		return plan
	var f: Vector2 = player.selected[0].face
	var mid := a
	if a.distance_to(b) > 5.0:
		# like drawing the front rank from left to right
		var r := (b - a).normalized()
		f = Vector2(r.y, -r.x)
		mid = (a + b) * 0.5
	var lay := player.layout(mid, f)
	for u: Unit in lay:
		plan[u] = [fit(u, lay[u].at, f), f]
	return plan

## High or low, and whether the enemy could see it from his box. Looked up a few times a second.
func place_note() -> Dictionary:
	var dragging: bool = held == "units" and mouse_ground.distance_to(from) > 1.0
	if not dragging and not lining or player.selected.is_empty():
		spot = {}
		return spot
	var now := Time.get_ticks_msec()
	if spot.is_empty() or now - spot_ms > 200:
		spot_ms = now
		var plan := drag_plan() if dragging else line_plan()
		var spots := {}
		var mid := Vector2.ZERO
		for u: Unit in plan:
			spots[u] = {at = plan[u][0], face = plan[u][1]}
			mid += plan[u][0] / plan.size()
		# he may stand anywhere in his box, so look from its front edge and its middle
		var eyes: Array[Vector2] = []
		for z: float in [-55.0, -130.0]:
			for x: float in [-200.0, -100.0, 0.0, 100.0, 200.0]: eyes.append(Vector2(x, z))
		spot = player.ground_note(spots, eyes)
		spot.at = mid
	return spot

func turn(a: float) -> void:
	var plan := {}
	for u in player.selected:
		var f := u.face.rotated(a)
		plan[u] = [fit(u, u.anchor, f), f]
	if not plan.is_empty(): apply(plan)

func reform(form: Unit.Form) -> void:
	for u in player.selected:
		if u.kind == Unit.Kind.ART or (u.kind == Unit.Kind.CAV and form == Unit.Form.SQUARE):
			continue
		var old := u.form
		u.set_form(form)
		var at := fit(u, u.anchor, u.face)
		if not room_for({u: [at, u.face]}):
			u.set_form(old)
			at = u.anchor
			say("No room for the %s to change formation here" % u.uname)
		u.form_t = 99.0
		u.deploy_at(at, u.face)

func reset() -> void:
	for u: Variant in home:
		if u is Unit:
			u.set_form(home[u][2])
			u.form_t = 99.0
			u.deploy_at(home[u][0], home[u][1])
	move_general(home["general"])
	move_post(home["post"])

func move_general(p: Vector2) -> void:
	var g := battle.generals[0]
	g.pos = inside(p)
	g.fpos = g.pos + Vector2(2.4, 1.6)
	g.speed = 0.0

func move_post(p: Vector2) -> void:
	battle.nets[0].post = inside(p)
	battle.nets[0]._place()

# ---------------------------------------------------------------- mouse and keys

func ground(m: Vector2) -> Vector2:
	var hit := Terrain.raycast(player.cam.project_ray_origin(m), player.cam.project_ray_normal(m), 900.0)
	return Vector2(hit.x, hit.z) if hit != Vector3.INF else mouse_ground

func unit_at(p: Vector2) -> Unit:
	for u in battle.units:
		if u.yours() and not u.gone:
			var l := p - u.anchor
			var depth := -l.dot(u.face)
			var back := u.half_d if u.form == Unit.Form.SQUARE else u.half_d * 2.0
			if absf(l.dot(u.right())) < u.half_w + 3.0 and depth > (-u.half_d if u.form == Unit.Form.SQUARE else -1.0) - 3.0 and depth < back + 3.0:
				return u
	return null

func band_rect() -> Rect2:
	return Rect2(band_from, player.get_viewport().get_mouse_position() - band_from).abs()

func input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		mouse_ground = ground(e.position)
		if e.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			yaw -= e.relative.x * 0.005
			tilt = clampf(tilt - e.relative.y * 0.004, -1.45, -0.3)
	elif e is InputEventMouseButton:
		mouse_ground = ground(e.position)
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: if e.pressed: zoom = maxf(25.0, zoom * 0.88)
			MOUSE_BUTTON_WHEEL_DOWN: if e.pressed: zoom = minf(230.0, zoom / 0.88)
			MOUSE_BUTTON_LEFT:
				if e.pressed: _press(e)
				else: _release(e)
			MOUSE_BUTTON_RIGHT:
				if e.pressed:
					if player.selected.is_empty():
						say("Choose a unit first")
					else:
						lining = true
						line_from = mouse_ground
				elif lining:
					var plan := line_plan()
					lining = false
					apply(plan)
	elif e is InputEventKey and e.pressed and not e.echo:
		var k: Key = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if k == KEY_ENTER or k == KEY_KP_ENTER: begin()
		elif k == KEY_ESCAPE:
			if player.selected.is_empty(): close()
			else: player.selected.clear()
		elif k == KEY_N: another_field()
		elif k == KEY_BACKSPACE: reset()
		elif k == KEY_Z: reform(Unit.Form.LINE)
		elif k == KEY_X: reform(Unit.Form.COLUMN)
		elif k == KEY_C: reform(Unit.Form.SQUARE)
		elif k == KEY_Q: turn(-PI / 12.0)
		elif k == KEY_E: turn(PI / 12.0)
		elif k >= KEY_0 and k <= KEY_9: player.pick(k - KEY_0, e.ctrl_pressed)

func _press(e: InputEventMouseButton) -> void:
	if battle.hud.start_rect.has_point(e.position):
		begin()
		return
	for u: Unit in battle.hud.card_rects:
		if battle.hud.card_rects[u].has_point(e.position):
			_choose(u, e.ctrl_pressed)
			return
	from = mouse_ground
	if mouse_ground.distance_to(battle.generals[0].pos) < 5.0:
		held = "general"
	elif mouse_ground.distance_to(battle.nets[0].post) < 5.0:
		held = "post"
	else:
		var u := unit_at(mouse_ground)
		if u:
			if e.ctrl_pressed or not u in player.selected:
				_choose(u, e.ctrl_pressed)
			held = "units"
		else:
			if not e.ctrl_pressed: player.selected.clear()
			banding = true
			band_from = e.position

func _choose(u: Unit, add: bool) -> void:
	if not add:
		player.selected.clear()
	if u in player.selected: player.selected.erase(u)
	else: player.selected.append(u)

func _release(_e: InputEventMouseButton) -> void:
	if banding:
		banding = false
		var r := band_rect()
		if r.size.length() > 8.0:
			for u in battle.units:
				var p := Terrain.v3(u.anchor, 1.0)
				if u.yours() and not u.gone and not player.cam.is_position_behind(p) and r.has_point(player.cam.unproject_position(p)) and not u in player.selected:
					player.selected.append(u)
	elif held == "units" and mouse_ground.distance_to(from) > 1.0:
		apply(drag_plan())
	elif held == "general": move_general(mouse_ground)
	elif held == "post": move_post(mouse_ground)
	held = null

# ---------------------------------------------------------------- picture

func frame(dt: float) -> void:
	note_t = maxf(0.0, note_t - dt)
	var mv := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	centre = (centre + mv.rotated(-yaw) * zoom * 0.9 * dt).clamp(Vector2(-300, -120), Vector2(300, 300))
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
	var cam := player.cam
	cam.basis = b
	cam.fov = 55.0
	cam.position = Terrain.v3(centre, 0.0) + b * Vector3(0, 0, zoom)
	cam.position.y = maxf(cam.position.y, Terrain.at(cam.position.x, cam.position.z) + 3.0)
	if held == "general": move_general(mouse_ground)
	elif held == "post": move_post(mouse_ground)
	battle.generals[0].fig.visible = true
	battle.generals[0].step(0.0)
	for i in range(1, battle.generals.size()): battle.generals[i].step(0.0)
	_draw()

func _draw() -> void:
	var im := player.im
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var blue := Color(0.5, 0.9, 1, 0.8)
	for u in player.selected:
		_outline(u.corners(u.anchor, u.face), blue)
	var plan := {}
	if held == "units" and mouse_ground.distance_to(from) > 1.0: plan = drag_plan()
	elif lining: plan = line_plan()
	if not plan.is_empty():
		var col := GOLD if room_for(plan) else RED
		for u: Unit in plan:
			var c := u.corners(plan[u][0], plan[u][1])
			_outline(c, col)
			# an arrow shows which way they will face
			var f: Vector2 = plan[u][1]
			var m := (c[0] + c[1]) * 0.5
			player._strip(m, m + f * 6.0, col, 0.35)
			player._strip(m + f * 6.0, m + f * 3.5 + f.orthogonal() * 2.0, col, 0.35)
			player._strip(m + f * 6.0, m + f * 3.5 - f.orthogonal() * 2.0, col, 0.35)
	player._strip(Vector2(0, -900), Vector2(0, -900.1), Color(0, 0, 0, 0))
	im.surface_end()

func _outline(c: Array[Vector2], col: Color) -> void:
	for i in 4:
		player._strip(c[i], c[(i + 1) % 4], col, 0.3)

func _build_walls() -> void:
	# a line on the ground with a faint curtain rising from it
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := Config.ZONE
	_wall(mesh, z, GOLD)
	_wall(mesh, Rect2(z.position.x, -z.end.y, z.size.x, z.size.y), RED)
	mesh.surface_end()
	walls = MeshInstance3D.new()
	walls.mesh = mesh
	walls.material_override = player.ghost.material_override
	walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(walls)

func _wall(mesh: ImmediateMesh, r: Rect2, col: Color) -> void:
	var c: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		var a := c[i]
		var b := c[(i + 1) % 4]
		var n := int(a.distance_to(b) / 4.0)
		var w := (b - a).normalized().orthogonal() * 0.5
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var q := a.lerp(b, float(k + 1) / n)
			var solid := Color(col, 0.9)
			var low := Color(col, 0.30)
			var none := Color(col, 0.0)
			_quad(mesh, Terrain.v3(p - w, 0.2), Terrain.v3(p + w, 0.2), Terrain.v3(q - w, 0.2), Terrain.v3(q + w, 0.2), solid, solid)
			_quad(mesh, Terrain.v3(p, 0.1), Terrain.v3(p, 5.0), Terrain.v3(q, 0.1), Terrain.v3(q, 5.0), low, none)

func _quad(m: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color) -> void:
	for v: Array in [[a, ca], [b, cb], [c, ca], [b, cb], [d, cb], [c, ca]]:
		m.surface_set_color(v[1])
		m.surface_add_vertex(v[0])
