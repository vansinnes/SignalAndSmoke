class_name MapTable extends Node3D
## The campaign screen: a map on an oak table by candlelight, with the armies standing on it.
## This part is the picture and the mouse. The rules are in realm.gd, the panels in desk.gd.

const M := 0.01                # one kilometre on the table
var cam: Camera3D
var look := Vector2(1900, 1700)    # the place in the middle of the view, km
var look_want := look
var far := 17.0                # height of the camera
var far_want := 17.0
var sheet: ShaderMaterial
var lut: ImageTexture
var desk: Desk
var pieces := {}               # "a7" or "f3" -> node
var show_at := {}              # and where it stands on the picture, km
var traders := []              # [node, path, length, how far, speed]
var candle: OmniLight3D
var flame: MeshInstance3D
var lines: ImmediateMesh
var lines_node: MeshInstance3D
var clock := 0.0
var army := 0                  # chosen army
var fleet := 0                 # or fleet
var prov := -1                 # or province
var hover := -1
var moving := 0.0              # seconds left of the pieces' walk after a week has passed
var skipping := 0              # weeks still to pass by themselves
var plan := {}                 # route under the mouse for the chosen army
var plan_t := 0.0
var plan_at := Vector2.INF
var dragging := false
var tour := Vector2.INF

func _ready() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	World.build()
	_room()
	_table()
	var layer := CanvasLayer.new()
	add_child(layer)
	desk = Desk.new()
	layer.add_child(desk)
	desk.setup(self)
	if Realm.S.is_empty(): desk.choose_nation()
	else: begin()

## The game is loaded or started: put everything on the table.
func begin() -> void:
	var home := World.city(Realm.capital(Realm.S.me)) if Realm.capital(Realm.S.me) >= 0 else World.size * 0.5
	look_want = home
	look = home
	far_want = 11.0
	for f: Array in Realm.S.log.slice(-1): if f[3] != Vector2.INF and Realm.S.week > 0: look_want = f[3]
	Realm.refresh(Realm.S.me)
	recolour()
	restock(true)
	_traders()
	desk.start()

func spot(p: Vector2, y := 0.0) -> Vector3:
	return Vector3((p.x - World.size.x * 0.5) * M, y, (p.y - World.size.y * 0.5) * M)

func _room() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.009, 0.007)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.80, 0.92)
	env.ambient_light_energy = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()       # daylight from a tall window on the left
	sun.rotation_degrees = Vector3(-48, -62, 0)
	sun.light_color = Color(1.0, 0.93, 0.80)
	sun.light_energy = 0.50
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.2
	cam.far = 160.0
	add_child(cam)
	cam.make_current()

func _table() -> void:
	var top := PlaneMesh.new()
	top.size = Vector2(150, 120)
	var om := ShaderMaterial.new()
	om.shader = load("res://shaders/oak.gdshader")
	Pieces.add(self, top, om, Vector3(0, -0.06, 0))
	var pm := PlaneMesh.new()
	pm.size = World.size * M
	pm.subdivide_width = 96
	pm.subdivide_depth = 80
	sheet = ShaderMaterial.new()
	sheet.shader = load("res://shaders/map.gdshader")
	sheet.set_shader_parameter("paper", load("res://campaign/map.webp"))
	sheet.set_shader_parameter("ids", load("res://campaign/ids.png"))
	sheet.set_shader_parameter("borders", load("res://campaign/borders.png"))
	lut = ImageTexture.create_from_image(Image.create(256, 1, false, Image.FORMAT_RGBA8))
	sheet.set_shader_parameter("nations", lut)
	Pieces.add(self, pm, sheet)
	# what lies about on a general's table
	var brass := Pieces.stuff(Color(0.80, 0.58, 0.24), 0.28, 0.85)
	var c := Vector3(-26.5, 0, -11)
	Pieces.add(self, Pieces.shape("stick"), brass, c)
	Pieces.add(self, Pieces.shape("candle"), Pieces.stuff(Color(0.93, 0.87, 0.72), 0.6), c)
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color(1.0, 0.78, 0.35)
	flame = Pieces.add(self, Pieces.shape("flame"), fire, c)
	candle = OmniLight3D.new()
	candle.light_color = Color(1.0, 0.68, 0.34)
	candle.omni_range = 34.0
	candle.light_energy = 3.4
	candle.position = c + Vector3(1.2, 8.0, 0)
	add_child(candle)
	var ink := Vector3(26.6, 0, -9)
	Pieces.add(self, Pieces.shape("ink"), Pieces.stuff(Color(0.10, 0.12, 0.16), 0.12, 0.2), ink)
	var quill := Pieces.add(self, Pieces.lathe([Vector2(0.03, 0), Vector2(0.06, 2.0), Vector2(0.30, 4.2), Vector2(0.34, 6.0), Vector2(0.02, 8.0)], 6), Pieces.stuff(Color(0.90, 0.88, 0.82), 0.9), ink + Vector3(0, 1.2, 0))
	quill.rotation_degrees = Vector3(18, 0, -34)
	quill.scale = Vector3(1, 1, 0.12)
	var tube := Pieces.add(self, Pieces.shape("glass"), Pieces.stuff(Color(0.42, 0.22, 0.10), 0.3, 0.1), Vector3(26.0, 0.8, 4.0))
	tube.rotation_degrees = Vector3(90, 22, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 26:
		var a := Vector3(-26.8 + rng.randf_range(-1.9, 1.9), 0, 8.0 + rng.randf_range(-2.4, 2.4))
		for j in rng.randi_range(1, 5): Pieces.add(self, Pieces.shape("coin"), Pieces.stuff(Color(0.90, 0.68, 0.25) if k % 3 else Color(0.75, 0.75, 0.74), 0.3, 0.8), a + Vector3(rng.randf_range(-0.05, 0.05), j * 0.11, rng.randf_range(-0.05, 0.05)))
	lines = ImmediateMesh.new()
	lines_node = MeshInstance3D.new()
	lines_node.mesh = lines
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.vertex_color_use_as_albedo = true
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.render_priority = 2
	lines_node.material_override = lm
	lines_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lines_node)

# ---------------------------------------------------------------- what stands on it

## Colours of the provinces and how far we can see.
func recolour() -> void:
	var im := Image.create(256, 1, false, Image.FORMAT_RGBA8)
	for i in Realm.S.prov.size():
		var c: Color = Realm.COLOUR[Realm.S.prov[i].owner]
		c.a = 1.0 if Realm.allied(Realm.S.me, Realm.S.prov[i].owner) else 0.0
		im.set_pixel(i + 1, 0, c)
	lut.update(im)
	var eyes := PackedVector3Array()
	for a: Dictionary in Realm.S.armies.values():
		if Realm.allied(Realm.S.me, a.nat) and eyes.size() < 48: eyes.append(Vector3(a.pos.x, a.pos.y, Realm.SIGHT))
	for f: Dictionary in Realm.S.fleets.values():
		if f.nat == Realm.S.me and eyes.size() < 48: eyes.append(Vector3(f.pos.x, f.pos.y, Realm.SIGHT * 0.8))
	sheet.set_shader_parameter("eye_n", eyes.size())
	eyes.resize(48)
	sheet.set_shader_parameter("eyes", eyes)

func seen(d: Dictionary) -> bool:
	return Realm.allied(Realm.S.me, d.nat) or Realm.sees(Realm.S.me, d.pos)

func restock(at_once := false) -> void:
	var here := {}
	for a: Dictionary in Realm.S.armies.values():
		if a.ship == 0 and seen(a): here["a%d" % a.id] = a
	for f: Dictionary in Realm.S.fleets.values():
		if seen(f): here["f%d" % f.id] = f
	for k: String in pieces.keys():
		if not here.has(k):
			pieces[k].queue_free()
			pieces.erase(k)
			show_at.erase(k)
	for k: String in here:
		var d: Dictionary = here[k]
		if not pieces.has(k):
			var n := Pieces.army(d.nat, d.face) if k[0] == "a" else Pieces.ship(d.nat)
			add_child(n)
			pieces[k] = n
			show_at[k] = d.pos
		if at_once: show_at[k] = d.pos
	if not Realm.S.armies.has(army): army = 0
	if not Realm.S.fleets.has(fleet): fleet = 0

func _traders() -> void:
	for t: Array in traders: t[0].queue_free()
	traders.clear()
	var ports := {}
	for n: String in Realm.nations():
		if not Realm.S.nat[n].alive: continue
		var own := Realm.lands(n).filter(func(i: int) -> bool: return Realm.S.prov[i].b.port > 0 and World.prov[i].has("sea"))
		own.sort_custom(func(a: int, b: int) -> bool: return Realm.S.prov[a].people > Realm.S.prov[b].people)
		ports[n] = own
	var pairs := []
	for a: String in ports:
		for b: String in ports:
			if a < b and Realm.pact(a, b).trade and ports[a].size() > 0 and ports[b].size() > 0: pairs.append([a, b, a == Realm.S.me or b == Realm.S.me])
	pairs.sort_custom(func(p: Array, q: Array) -> bool: return p[2] and not q[2])
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for p: Array in pairs.slice(0, 16):
		var path := World.lane(ports[p[0]][rng.randi() % mini(3, ports[p[0]].size())], ports[p[1]][rng.randi() % mini(3, ports[p[1]].size())])
		if path.size() < 4: continue
		var n := Pieces.ship(p[0], true)
		add_child(n)
		traders.append([n, path, Realm.length(path), rng.randf(), rng.randf_range(16.0, 26.0)])

func size_now() -> float:
	return clampf(0.34 + far * 0.052, 0.55, 2.3)

func _process(dt: float) -> void:
	clock += dt
	candle.light_energy = 1.7 + 0.2 * sin(clock * 7.3) * sin(clock * 3.1) + 0.1 * sin(clock * 17.0)
	flame.scale = Vector3(1, 1.0 + 0.10 * sin(clock * 9.0) * sin(clock * 4.1), 1)
	_camera(dt)
	if Realm.S.is_empty(): return
	if moving > 0.0:
		moving -= dt
		if moving <= 0.0: _week_done()
	var s := size_now()
	for k: String in pieces:
		var d: Dictionary = (Realm.S.armies if k[0] == "a" else Realm.S.fleets).get(int(k.substr(1)), {})
		if d.is_empty(): continue
		var go: Vector2 = d.pos - show_at[k]
		show_at[k] += go * minf(1.0, dt * 5.0)
		var n: Node3D = pieces[k]
		n.position = spot(show_at[k] + _aside(k, d), 0.02)
		var mine: bool = (k[0] == "a" and (d.id == army or (army != 0 and Realm.S.armies.has(army) and Realm.group(Realm.S.armies[army]).any(func(b: Dictionary) -> bool: return b.id == d.id)))) or (k[0] == "f" and d.id == fleet)
		n.scale = Vector3.ONE * s * (1.12 if mine else 1.0) * (1.0 if k[0] == "a" else 0.78)
		if mine: n.position.y += 0.10 * s * (1.0 + sin(clock * 4.0)) * 0.5
		if k[0] == "f" and go.length() > 1.0: n.rotation.y = -go.angle()
		if k[0] == "a": (n.get_node("card").material_override as ShaderMaterial).set_shader_parameter("glow", 1.0 if mine else 0.0)
	for t: Array in traders:
		t[3] = fposmod(t[3] + dt * t[4] / t[2], 2.0)
		var u: float = t[3] if t[3] < 1.0 else 2.0 - t[3]
		var f: float = u * (t[1].size() - 1)
		var i := mini(int(f), t[1].size() - 2)
		var dir: Vector2 = (t[1][i + 1] - t[1][i]) * (1.0 if t[3] < 1.0 else -1.0)
		t[0].position = spot(t[1][i].lerp(t[1][i + 1], f - i), 0.02)
		t[0].rotation.y = lerp_angle(t[0].rotation.y, -dir.angle(), minf(1.0, dt * 3.0))
		t[0].scale = Vector3.ONE * s * 0.42
	_hover(dt)
	_draw_lines()

## Pieces in the same town stand beside each other.
func _aside(k: String, d: Dictionary) -> Vector2:
	if k[0] == "f": return Vector2.ZERO
	var n := 0
	for a: Dictionary in Realm.S.armies.values():
		if a.id < d.id and a.ship == 0 and pieces.has("a%d" % a.id) and a.pos.distance_to(d.pos) < 22.0: n += 1
	return Vector2(n % 3, 0) * size_now() * 105.0 + Vector2(0, n / 3) * size_now() * 70.0

func _camera(dt: float) -> void:
	var v := Vector2.ZERO
	if not desk.busy():
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): v.x -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): v.x += 1
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): v.y -= 1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): v.y += 1
	look_want = (look_want + v * dt * far * 75.0).clamp(Vector2(100, 100), World.size - Vector2(100, 100))
	far = lerpf(far, far_want, minf(1.0, dt * 8.0))
	look = look.lerp(look_want, minf(1.0, dt * 9.0))
	var tilt := lerpf(0.98, 1.22, clampf((far - 4.0) / 26.0, 0.0, 1.0))      # flatter when close
	cam.position = spot(look) + Vector3(0, sin(tilt), cos(tilt)) * far / sin(tilt)
	cam.rotation = Vector3(-tilt, 0, 0)

func under(m: Vector2) -> Vector2:
	var o := cam.project_ray_origin(m)
	var d := cam.project_ray_normal(m)
	if d.y > -0.01: return Vector2.INF
	var p := o - d * (o.y / d.y)
	return Vector2(p.x / M + World.size.x * 0.5, p.z / M + World.size.y * 0.5)

## The piece under the mouse, or "".
func piece_at(m: Vector2) -> String:
	var best := ""
	var bd := 44.0 + 8.0 * size_now()
	for k: String in pieces:
		var up := 0.9 if k[0] == "a" else 0.35
		var p := cam.unproject_position(pieces[k].position + Vector3(0, up * size_now(), 0))
		var d := p.distance_to(m)
		if d < bd:
			bd = d
			best = k
	return best

func _hover(dt: float) -> void:
	var m := get_viewport().get_mouse_position()
	var p := under(m)
	hover = World.prov_at(p) if p != Vector2.INF and not desk.over_ui() and Rect2(Vector2.ZERO, World.size).has_point(p) else -1
	sheet.set_shader_parameter("hover", hover + 1)
	sheet.set_shader_parameter("picked", prov + 1)
	plan_t -= dt
	var mine := chosen_army()
	if mine.is_empty() or hover < 0 and not (mine.ship != 0 and p != Vector2.INF):
		plan = {}
		plan_at = Vector2.INF
	elif plan_t <= 0.0 and p.distance_to(plan_at) > 8.0:
		plan_t = 0.12
		plan_at = p
		plan = Realm.route(mine, _snap(p))

func chosen_army() -> Dictionary:
	var a: Dictionary = Realm.S.armies.get(army, {})
	if a.is_empty() or a.nat != Realm.S.me: return {}
	return Realm.group(a)[0]

## Close to a city means the city itself.
func _snap(p: Vector2) -> Vector2:
	for i in World.prov.size():
		if World.city(i).distance_to(p) < 16.0 + far * 1.2: return World.city(i)
	return p

func _draw_lines() -> void:
	lines.clear_surfaces()
	var any := false
	var list := []
	for a: Dictionary in Realm.S.armies.values():
		if a.nat == Realm.S.me and (a.path.size() > 0 or a.get("legs", []).size() > 0):
			var c := Color(0.62, 0.08, 0.05, 0.95 if a.id == army else 0.45)
			list.append([a.path, c])
			for l: Array in a.get("legs", []): list.append([l[1], c])
	for f: Dictionary in Realm.S.fleets.values():
		if f.nat == Realm.S.me and f.path.size() > 0: list.append([f.path, Color(0.08, 0.22, 0.38, 0.7)])
	if plan.has("legs"):
		for l: Array in plan.legs: list.append([l[1], Color(0.10, 0.08, 0.06, 0.6)])
	for l: Array in list:
		var p: PackedVector2Array = l[0]
		if p.size() < 2: continue
		if not any: lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		any = true
		var w := 0.018 + far * 0.0028
		var run := 0.0
		var dash := far * 2.2
		for i in range(1, p.size()):
			var a := p[i - 1]
			var b := p[i]
			var len_ := a.distance_to(b)
			if len_ < 0.1: continue
			var o := (b - a).orthogonal() / len_ * w / M
			if fposmod(run, dash * 2.0) < dash:
				for v: Vector2 in [a + o, b + o, b - o, a + o, b - o, a - o]:
					lines.surface_set_color(l[1])
					lines.surface_add_vertex(spot(v, 0.035))
			run += len_
		var e := p[-1]
		for k in 10:
			for v: Vector2 in [e, e + Vector2.from_angle(TAU * k / 10.0) * w * 3.2 / M, e + Vector2.from_angle(TAU * (k + 1) / 10.0) * w * 3.2 / M]:
				lines.surface_set_color(l[1])
				lines.surface_add_vertex(spot(v, 0.036))
	if any: lines.surface_end()

# ---------------------------------------------------------------- the mouse

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			look_want -= e.relative * far * 0.085
			look = look_want
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var was := far_want
			far_want = clampf(far_want * (0.86 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.16), 3.6, 42.0)
			var p := under(e.position)
			if p != Vector2.INF and far_want < was: look_want = look_want.lerp(p, (1.0 - far_want / was) * 0.9)
			return
		if Realm.S.is_empty() or desk.busy(): return
		if e.button_index == MOUSE_BUTTON_LEFT: _pick(e.position)
		elif e.button_index == MOUSE_BUTTON_RIGHT: _send(e.position)
	elif e is InputEventKey and e.pressed and not e.echo and not Realm.S.is_empty():
		desk.key(e.keycode)

func _pick(m: Vector2) -> void:
	var k := piece_at(m)
	army = 0
	fleet = 0
	prov = -1
	if k != "":
		if k[0] == "a": army = int(k.substr(1))
		else:
			fleet = int(k.substr(1))
			var c: int = Realm.S.fleets[fleet].cargo
			if c != 0 and Realm.S.fleets[fleet].nat == Realm.S.me:
				army = c
				fleet = 0
	else:
		var p := under(m)
		if p != Vector2.INF: prov = World.prov_at(p)
	desk.fill()

func _send(m: Vector2) -> void:
	if moving > 0.0: return
	var p := under(m)
	if p == Vector2.INF: return
	var k := piece_at(m)
	var a := chosen_army()
	if not a.is_empty():
		if k != "" and k[0] == "a" and int(k.substr(1)) != army: p = Realm.S.armies[int(k.substr(1))].pos
		else: p = _snap(p)
		var why := Realm.order(a, p)
		if why != "": desk.toast(why)
		else: desk.toast("%s: about %s" % [a.leader, Realm.weeks(maxi(1, ceili(Realm.route(a, p).get("weeks", 1.0))))] if a.ship == 0 else "%s sets sail" % a.leader)
		desk.fill()
	elif Realm.S.fleets.has(fleet) and Realm.S.fleets[fleet].nat == Realm.S.me:
		var f: Dictionary = Realm.S.fleets[fleet]
		var w := World.sail(f.pos, p)
		if w.size() > 1:
			f.path = w
			desk.toast("The ships need about %s" % Realm.weeks(ceili(Realm.length(w) / Realm.WEEK_SAIL)))
		desk.fill()

func fly_to(p: Vector2) -> void:
	if p != Vector2.INF: look_want = p

func select_army(id: int) -> void:
	army = id
	fleet = 0
	prov = -1
	if Realm.S.armies.has(id): fly_to(Realm.S.armies[id].pos)
	desk.fill()

# ---------------------------------------------------------------- time

func can_end() -> bool:
	return moving <= 0.0 and not Realm.S.is_empty() and Realm.S.fights.is_empty() and Realm.S.mail.is_empty()

func end_week(many := 0) -> void:
	if not can_end(): return
	skipping = many
	Realm.end_week()
	recolour()
	restock()
	plan = {}
	moving = 0.45 if many > 0 else 0.8
	desk.fill()

func _week_done() -> void:
	moving = 0.0
	if Realm.S.week % 3 == 0: _traders()
	desk.morning()
	var stop: bool = not Realm.S.fights.is_empty() or not Realm.S.mail.is_empty() or Realm.news.any(func(n: Array) -> bool: return desk.matters(n))
	if skipping > 1 and not stop: end_week(skipping - 1)
	else: skipping = 0

## Into the field: the battle takes over the screen and comes back here when it is decided.
func fight(f: Dictionary) -> void:
	var me: String = Realm.S.me
	var first := Realm.side_of(f.a) == me
	var sides := []
	for k_: String in (["as", "ds"] if first else ["ds", "as"]):
		var corps := []
		for id: int in f[k_]:
			if Realm.side_of(id) != "" and Realm.units_of(id).size() > 0: corps.append({id = id, who = Realm.S.armies[id].leader if id > 0 else "The garrison", units = Realm.units_of(id)})
		sides.append(corps)
	Nations.side = [me, Realm.side_of(f.d if first else f.a)]
	var k := World.kind_at(f.pos)
	var i := World.prov_at(f.pos)
	var near_town: bool = i >= 0 and World.city(i).distance_to(f.pos) < 30.0
	var south := clampf((f.pos.y - 2200.0) / 700.0, 0.0, 1.0)
	var cold: float = 1.0 if Realm.winter() and (f.pos.y < 1500.0 or f.pos.x > 2700.0 and f.pos.y < 2200.0 or k == 4) else 0.0
	Terrain.want = {1: "farmland" if near_town or hash(World.at(f.pos)) % 3 > 0 else "plains", 2: "hills" if hash(World.at(f.pos)) % 3 == 0 else "plains", 3: "hills", 4: "hills", 5: "plains"}.get(k, "plains")
	Terrain.want_seed = absi(hash(World.at(f.pos))) % 900000 + 1
	Terrain.place = {leafy = {2: 2, 5: -1}.get(k, 0), steep = {4: 1.3}.get(k, 1.0), snow = cold, dry = south}
	Battle.brief = {fight = f, me = 0 if first else 1, armies = sides, place = "%s near %s%s" % [{1: "Open country", 2: "Woods", 3: "Hills", 4: "Mountains", 5: "The steppe"}.get(k, "Open country"), Realm.near(f.pos), ", in the snow" if cold > 0.0 else ""]}
	Battle.straight_in = true
	Realm.save()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://main.tscn")
