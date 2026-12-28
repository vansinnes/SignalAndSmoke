class_name Battle extends Node3D
## Sets up the field, runs the battle clock and answers questions like
## "who is the nearest enemy?" for everyone else.

static var straight_in := false   # skip the title, the player only asked for another field
var time := 0.0
var running := false
var deploying := false     # placing troops, clock stopped
var begun := false
var frozen := false        # thinking pause: look around, give orders, nothing moves
var choosing := false      # order wheel open: time crawls
var slow := false          # half speed
var env: Environment
## A battle of the campaign: {fight, me (0 attacker, 1 defender), armies [mine, his], ground}. An army is a list of
## corps, one for each general: {id, who, face, units}. The first of mine is the one you lead. Empty for a single battle.
static var brief := {}

static func campaign() -> bool:
	return brief.has("fight")

## Get a single battle ready: the choices from the menu are in Nations.
static func quick() -> void:
	straight_in = true
	Terrain.want = Nations.field
	Terrain.place = {snow = 1.0} if Nations.snow else {}
	brief = {}
	if Nations.gens == [1, 1] and Nations.troops == [10, 10] and Nations.men == 120: return
	const ORDER := ["grenadier", "line", "light", "line", "hussar", "gunner", "line", "dragoon", "line", "line"]
	var armies := []
	for s in 2:
		var row := []
		var no := {}
		var who: Array = Realm.LEADERS[Nations.side[s]]
		for c: int in Nations.gens[s]:
			var units := []
			for look: String in ORDER.slice(0, Nations.troops[s]):
				no[look] = int(no.get(look, 0)) + 1
				var k: int = no[look]
				var th: String = "th" if k % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(k % 10, "th")
				units.append({look = look, name = "%d%s %s" % [k, th, {line = "Line", light = "Light", grenadier = "Grenadiers", hussar = "Hussars", dragoon = "Dragoons", gunner = "Battery"}[look]], xp = 0.0,
					n = {hussar = Config.RIDERS_PER_UNIT, dragoon = Config.RIDERS_PER_UNIT, gunner = Config.GUNS_PER_BATTERY * Config.CREW_PER_GUN, light = roundi(Nations.men * Config.LIGHT_MEN / float(Config.MEN_PER_UNIT))}.get(look, Nations.men)})
			row.append({id = 0, who = who[c % who.size()], units = units})
		armies.append(row)
	brief = {armies = armies}
var over := false
var winner := -1
var units: Array[Unit] = []
var nets: Array[SignalNet] = []
var generals: Array[General] = []
var ais: Array[CommanderAI] = []
var smoke: Smoke
var sfx: Sfx
var player: Player
var hud: Hud
var grass: Grass
var air: Air
var scenery: Scenery
var vision: Vision = Vision.new()
var start_men := [0, 0]
var balls: Array[Dictionary] = []
var fallen: Fallen
var frame_i := 0
var acc := 0.0
var check_t := 0.0
var melee_t := 0.0
var moan_t := 2.0
var shots_recent := 0.0
var ball_mat: ShaderMaterial

func _ready() -> void:
	randomize()
	vision.setup(self)
	Terrain.build()
	Models.build()
	ball_mat = Models.material(0, "gunner")
	_scenery()
	smoke = Smoke.new()
	add_child(smoke)
	smoke.setup()
	fallen = Fallen.new()
	add_child(fallen)
	sfx = Sfx.new()
	add_child(sfx)
	sfx.setup()
	for s in 2:
		_headquarters(s, _wing(s, 0))
	for s in 2:
		if not brief.is_empty():
			for c in range(1, brief.armies[s].size()): _headquarters(s, _wing(s, c))
		_army(s, 1.0 if s == 0 else -1.0)
	ais.append(CommanderAI.new())
	ais[0].battle = self
	# the generals who came along lead their own men, on both sides
	var i := 2
	for s in 2:
		for c in range(1, 1 if brief.is_empty() else brief.armies[s].size()):
			var a := AllyAI.new()
			a.battle = self
			a.side = s
			a.corps = c
			a.me = i
			ais.append(a)
			i += 1
	grass = Grass.new()
	add_child(grass)
	grass.setup()
	player = Player.new()
	add_child(player)
	player.setup(self)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	layer.add_child(hud)
	hud.setup(self)
	vision.look_now()
	for u in units:
		u.tick(0.02)
	if straight_in:
		straight_in = false
		player.start()
	player._process(0.0)   # put the camera in place before the first picture is drawn

## A general with his flagman and his signal post, behind the middle of his men.
func _headquarters(s: int, x: float) -> void:
	var z := 1.0 if s == 0 else -1.0
	var g := General.new()
	add_child(g)
	g.setup(self, s, Vector2(x, _deep(165, _row_of(s)) * z))
	generals.append(g)
	var net := SignalNet.new()
	net.chief = g
	add_child(net)
	net.setup(self, s, Vector2(x + 8, _deep(172, _row_of(s)) * z))
	nets.append(net)
	if not brief.is_empty():
		var c := 0
		for k in range(2, generals.size()): if generals[k].side == s: c += 1
		g.title = brief.armies[s][c].who

## The row of the corps whose headquarters is being set up: the fourth general and those after him stand behind.
func _row_of(s: int) -> int:
	var c := -1
	for g in generals: if g.side == s: c += 1
	return maxi(c, 0) / 3

## Metres behind the middle of the field, squeezed together for the second row.
static func _deep(z: float, row: int) -> float:
	return z if row == 0 else 232.0 + (z - 105.0) * 0.5

## Where the middle of a corps stands, from left to right. Two share the front, a third takes the other wing.
func _wing(s: int, c: int) -> float:
	if brief.is_empty(): return 0.0
	var n: int = brief.armies[s].size()
	var m := 1.0 if s == 0 else -1.0
	return (0.0 if n < 2 else ([-112.0, 112.0][c] if n == 2 else [0.0, 208.0, -208.0][c % 3])) * m

## Which general leads this unit: his place in generals and nets.
func chief_of(u: Unit) -> int:
	if u.corps == 0: return u.side
	var c := 0
	for i in range(2, generals.size()):
		if generals[i].side == u.side:
			c += 1
			if c == u.corps: return i
	return u.side

func net_of(u: Unit) -> SignalNet:
	return nets[chief_of(u)]

## The companies of a campaign army find their places: infantry in line, the rest of it in reserve, horse on the wings.
func _called_up(s: int, z: float, corps: int) -> void:
	var f := Vector2(0, -z)
	var m := -f.y
	var x := _wing(s, corps)
	var many: bool = brief.armies[s].size() > 1
	var out := signf(x) if x != 0.0 else 1.0     # the open wing
	var list: Array = brief.armies[s][corps].units
	var foot := []
	var horse := []
	var guns := []
	for i in list.size():
		var kind: String = list[i].look
		if kind in ["hussar", "dragoon"]: horse.append(i)
		elif kind == "gunner": guns.append(i)
		else: foot.append(i)
	# grenadiers on the right of the line, light infantry on the left, as custom demands
	var rank := {grenadier = 0, line = 1, light = 2}
	foot.sort_custom(func(a: int, b: int) -> bool: return rank[list[a].look] < rank[list[b].look] or (list[a].look == list[b].look and a < b))
	var front := foot.slice(0, 5)
	for i: int in foot:
		if list[i].look == "light" and not i in front and front.size() == 5: front[4] = i
	var back := foot.filter(func(i: int) -> bool: return not i in front)
	var key := 1
	var row := corps / 3
	for k in front.size(): key = _enlist(s, corps, front[k], Vector2(x + (k - (front.size() - 1) * 0.5) * 42.0 * m, _deep(105, row) * z), f, key, false)
	for k in horse.size():
		var at := Vector2((-150.0 if k % 2 == 0 else 150.0) * m, (125 + 30 * (k / 2)) * z)
		if many and brief.armies[s].size() == 2: at = Vector2(x + out * 138.0, (118 + 34 * k) * z) if k < 2 else Vector2(x + (k - 3) * 60.0, 225 * z)
		elif many: at = Vector2(x + (k - (horse.size() - 1) * 0.5) * 60.0, _deep(214, row) * z)
		key = _enlist(s, corps, horse[k], at, f, key, false)
	for k in guns.size(): key = _enlist(s, corps, guns[k], Vector2(x + (-24.0 if k == 0 else (34.0 if k == 1 else (k - 2) * 60.0 - 95.0)) * m, _deep(152, row) * z), f, key, false)
	for k in back.size(): key = _enlist(s, corps, back[k], Vector2(x + (k % 5 - (mini(back.size(), 5) - 1) * 0.5) * 48.0 * m, _deep(185 if k < 5 else 204, row) * z), f, key, true)

func _enlist(s: int, corps: int, i: int, at: Vector2, f: Vector2, key: int, spare: bool) -> int:
	var c: Dictionary = brief.armies[s][corps].units[i]
	var q: float = {line = 0.95, light = 1.05, grenadier = 1.2, hussar = 1.05, dragoon = 1.1, gunner = 1.1}[c.look] + 0.05 * c.xp
	var kind := Unit.Kind.ART if c.look == "gunner" else (Unit.Kind.CAV if c.look in ["hussar", "dragoon"] else Unit.Kind.INF)
	_unit(s, kind, c.name, at, f, int(c.n), q, mini(key, 9), c.look)
	units[-1].is_reserve = spare
	units[-1].roll = i
	units[-1].corps = corps
	return key + 1

## Back to the map table with whoever is left. given_up: you rode off before it was decided.
func report_back(given_up := false) -> void:
	var left := {}
	for s in 2:
		for c in brief.armies[s].size():
			var row := []
			row.resize((brief.armies[s][c].units as Array).size())
			row.fill(0)
			for u in units:
				if u.side == s and u.corps == c and u.roll >= 0: row[u.roll] = roundi(u.n * (0.3 if u.finished else 1.0) * (0.85 if given_up and s == 0 else 1.0))
			left[brief.armies[s][c].id] = row
	var won := winner == 0 and not given_up
	Realm.S.fights.erase(brief.fight)
	Realm.aftermath(brief.fight, won == (int(brief.me) == 0), left)
	Realm.save()
	brief = {}
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://campaign.tscn")

func _army(s: int, z: float) -> void:
	if not brief.is_empty():
		for c in brief.armies[s].size(): _called_up(s, z, c)
		return
	var f := Vector2(0, -z)
	var m := -f.y  # mirror so unit 1 is always on its own left
	var line := ["1st Grenadiers", "2nd Line", "3rd Line", "4th Line", Nations.of(s).light]
	var cav: Array = Nations.of(s).cav
	var c := Config.MEN_PER_UNIT
	for i in 5:
		_unit(s, Unit.Kind.INF, line[i], Vector2((i - 2) * 42.0 * m, 105 * z), f, c if i < 4 else Config.LIGHT_MEN, [1.2, 0.95, 0.95, 0.95, 1.05][i], i + 1, ["grenadier", "line", "line", "line", "light"][i])
	_unit(s, Unit.Kind.CAV, cav[0], Vector2(-150 * m, 125 * z), f, Config.RIDERS_PER_UNIT, 1.05, 6, "hussar")
	_unit(s, Unit.Kind.CAV, cav[1], Vector2(150 * m, 125 * z), f, Config.RIDERS_PER_UNIT, 1.1, 7, "dragoon")
	_unit(s, Unit.Kind.ART, "Battery", Vector2(-24 * m, 152 * z), f, Config.GUNS_PER_BATTERY * Config.CREW_PER_GUN, 1.1, 8, "gunner")
	_unit(s, Unit.Kind.INF, "1st Reserve", Vector2(-55 * m, 185 * z), f, c, 0.8, 9, "reserve")
	_unit(s, Unit.Kind.INF, "2nd Reserve", Vector2(60 * m, 185 * z), f, c, 0.8, 9, "reserve")

func _unit(s: int, k: Unit.Kind, nm: String, at: Vector2, f: Vector2, count: int, q: float, key: int, look: String) -> void:
	var u := Unit.new()
	u.look = look
	u.is_reserve = look == "reserve"
	u.key = key
	add_child(u)
	u.setup(self, s, k, nm, at, f, count, q)
	units.append(u)
	start_men[s] += count

func _scenery() -> void:
	scenery = Scenery.new()
	add_child(scenery)
	scenery.build()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -55, 0)
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 170.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	Settings.light(sun, 170.0)
	air = Air.new()
	add_child(air)
	air.build(self, sun, scenery.ground)
	var sky_m := ProceduralSkyMaterial.new()
	sky_m.sky_top_color = Color(0.30, 0.46, 0.68)
	sky_m.sky_horizon_color = Color(0.80, 0.80, 0.74)
	sky_m.ground_horizon_color = Color(0.80, 0.80, 0.74)
	sky_m.ground_bottom_color = Color(0.4, 0.4, 0.3)
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_m
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.76, 0.78, 0.76)
	env.fog_density = 0.0011
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

# ---------------------------------------------------------------- clock

func _physics_process(dt: float) -> void:
	if not running or frozen:
		return
	time += dt
	frame_i += 1
	# each unit is simulated 20 times a second, a third of them each frame
	for k in range(frame_i % 3, units.size(), 3):
		units[k].tick(dt * 3.0)
	vision.step(dt)
	_balls(dt)
	smoke.step(dt)
	for n in nets:
		n.step(dt)
	for a in ais:
		a.step(dt)
	melee_t -= dt
	if melee_t <= 0.0:
		melee_t = 0.25
		_melee_on_generals()
	moan_t -= dt
	if moan_t <= 0.0:
		moan_t = randf_range(1.2, 3.6)
		var w := fallen.someone_hurt(Vector2(player.cam.position.x, player.cam.position.z), time)
		if w != Vector2.INF: sfx.play("moan", Terrain.v3(w, 0.4))
	shots_recent = maxf(0.0, shots_recent - dt * 90.0)
	check_t -= dt
	if check_t <= 0.0:
		check_t = 0.5
		_look_around()
		_check_end()

func _process(dt: float) -> void:
	var now := time + Engine.get_physics_interpolation_fraction() / 60.0
	if running:
		for g in generals:
			g.step(minf(dt, 0.05))
	else:
		now = time
		if deploying: vision.step(dt)
	sfx.frame(dt, generals[0].flag_top(), smoke.wind.length(), not running or frozen)
	for u in units:
		u.frame(now)
	# flags fly with the wind
	var fly := Basis(Vector3(smoke.wind.x, 0, smoke.wind.y).normalized(), Vector3.UP, Vector3(-smoke.wind.y, 0, smoke.wind.x).normalized())
	for c in get_tree().get_nodes_in_group("cloth"):
		c.basis = fly
	air.step(dt if (running and not frozen) or deploying else 0.0, smoke.wind, player.cam.position)
	grass.follow(Vector2(player.cam.position.x, player.cam.position.z))
	var cp := Vector2(player.cam.position.x, player.cam.position.z)
	for u in units:
		u.set_detail(cp, maxf(0.0, player.cam.position.y - Terrain.at(cp.x, cp.y) - 4.0))
	fallen.frame(now, cp, dt)
	(smoke.material_override as ShaderMaterial).set_shader_parameter("now", now)

func _look_around() -> void:
	var eye := Terrain.v3(generals[0].pos, 3.0)
	for u in units:
		if u.side == 0 and not u.gone and generals[0].up() and smoke.sight(eye, u.flag_top(), 500.0) == "":
			u.seen_n = u.n
			u.seen_morale = u.morale
			u.seen_t = time
	scenery.open_groves(units)

func strength(s: int) -> float:
	var c := 0
	for u in units:
		if u.side == s and not u.gone:
			# men on the run may still rally, so they count half
			c += u.n if u.active() else u.n / 2
	return float(c) / start_men[s]

func _check_end() -> void:
	if over:
		return
	for s in 2:
		var fighting := 0
		for u in units:
			if u.side == s and u.active() and u.kind != Unit.Kind.ART:
				fighting += 1
		if strength(s) < 0.22 or fighting == 0:
			over = true
			winner = 1 - s
			vision.look_now()   # the curtain goes up
			hud.finish()
			return

# ---------------------------------------------------------------- questions

## -1 to 1: how much higher the shooter or fighter at a stands than the one at b.
func height_edge(a: Vector2, b: Vector2) -> float:
	return clampf((Terrain.at(a.x, a.y) - Terrain.at(b.x, b.y)) / Config.HIGH_GROUND, -1.0, 1.0)

func general_near(u: Unit) -> bool:
	for g in generals:
		if g.side == u.side and g.up() and g.pos.distance_to(u.anchor) < Config.GENERAL_RADIUS + u.half_w * 0.4: return true
	return false

func friends_near(u: Unit, d: float) -> int:
	var c := 0
	for o in units:
		if o != u and o.side == u.side and o.active() and o.anchor.distance_to(u.anchor) < d:
			c += 1
	return c

func nearest_enemy(u: Unit, maxd: float, near: Vector2) -> Unit:
	return nearest_enemy_of_side(u.side, near, maxd)

## Only enemies this side can see, unless you ask for the hidden ones too. Null if there are none.
func nearest_enemy_of_side(s: int, p: Vector2, maxd: float, hidden_too := false) -> Unit:
	var best: Unit
	for o in units:
		if o.side != s and o.active() and (hidden_too or vision.sees(s, o)):
			var d := o.anchor.distance_to(p)
			if d < maxd:
				maxd = d
				best = o
	return best

func nearest_enemy_dist(u: Unit) -> float:
	var e := nearest_enemy(u, 999.0, u.anchor)
	return e.anchor.distance_to(u.anchor) if e else 999.0

func cavalry_threat(u: Unit, d := 75.0) -> Unit:
	if u.kind == Unit.Kind.CAV:
		return null
	for o in units:
		if o.side != u.side and o.kind == Unit.Kind.CAV and (o.state == Unit.St.CHARGE or o.dashing()) and (o.foe == u or o.anchor.distance_to(u.anchor) < 45.0) and o.anchor.distance_to(u.anchor) < d and vision.sees(u.side, o):
			return o
	return null

func touching_enemy(u: Unit, g: float) -> Unit:
	for o in units:
		if o.side != u.side and o.active() and o.anchor.distance_to(u.anchor) < 80.0 and u.gap(o) < g and not (o.state == Unit.St.BREAK and o.brk < 2):
			return o
	return null

## What an officer sees when he looks around: the most dangerous enemy, and how
## dangerous the enemy already in front of him is. Smoke and hills hide units from him.
func assess(u: Unit) -> Dictionary:
	var out := {who = null, score = 0.0, list = []}
	for o in units:
		if o.side == u.side or not o.active() or not vision.sees(u.side, o):
			continue
		var d := u.gap(o)
		if d > Config.OFFICER_SIGHT or smoke.sight(u.flag_top(), o.flag_top(), 400.0) != "":
			continue
		var dir := (o.anchor - u.anchor).normalized()
		var s := 100.0 * exp(-d / 70.0)
		if o.kind == Unit.Kind.CAV and u.kind != Unit.Kind.CAV:
			s = s * 1.4 + (15.0 if d < 150.0 else 0.0)
		elif o.kind == Unit.Kind.ART and d > 60.0:
			s *= 0.25
		if o.foe == u and o.state == Unit.St.CHARGE: s += 80.0
		elif o.foe == u and (o.state == Unit.St.FLANK or o.dashing()): s += 40.0
		elif o.target == u: s += 20.0
		if o.face.dot(-dir) > 0.7: s *= 1.2
		if o.state == Unit.St.MELEE and o.foe != u: s *= 0.3
		if o.morale < Config.WAVERING: s *= 0.6
		if _blocked(u, o): s *= 0.35   # a friend is already dealing with it
		if _covered(u, o) and o.face.dot(-dir) < 0.6: s *= 0.35   # a neighbour is already fighting him
		if s > 3.0: out.list.append([dir, s])
		if s > out.score:
			out.score = s
			out.who = o
	return out

func _covered(u: Unit, o: Unit) -> bool:
	if o.foe == u or o.target == u:
		return false
	for f in units:
		if f != u and f.side == u.side and f.active() and (f.target == o or f.foe == o) and f.anchor.distance_to(o.anchor) < u.anchor.distance_to(o.anchor):
			return true
	return false

## How many enemies close by would have this unit's flank or back if it faced this way?
func open_flanks(u: Unit, f: Vector2) -> int:
	var c := 0
	for o in units:
		if o.side != u.side and o.active() and vision.sees(u.side, o) and u.gap(o) < 115.0 and (o.anchor - u.anchor).normalized().dot(f) < 0.34:
			c += 1
	return c

## How dangerous it would be to stand facing this way: enemies on the flank or behind count,
## and so does breaking away from the line your neighbours form.
func risk(u: Unit, list: Array, f: Vector2) -> float:
	var r := 0.0
	for e: Array in list:
		var a := absf(f.angle_to(e[0]))
		r += e[1] * (smoothstep(0.55, 1.5, a) + 0.4 * smoothstep(1.5, 2.6, a) + 0.12 * a)
	for o in units:
		if o != u and o.side == u.side and o.kind == Unit.Kind.INF and o.active() and not o.is_reserve and o.form == Unit.Form.LINE and o.anchor.distance_to(u.anchor) < 60.0:
			r += 9.0 * absf(f.angle_to(o.face))
	return r

## Enemy cavalry that is about to hit this unit, or coming round its side.
func cavalry_coming(u: Unit, d: float) -> Unit:
	for o in units:
		if o.side != u.side and o.kind == Unit.Kind.CAV and o.active() and o.menacing() and vision.sees(u.side, o):
			var r := o.anchor.distance_to(u.anchor)
			if r < d and (o.foe == u or r < 55.0):
				return o
	return null

func pick_target(u: Unit) -> Unit:
	if u.kind == Unit.Kind.CAV:
		return null
	var art := u.at_guns()
	var reach := Config.MUSKET_RANGE * u.reach()
	if art: reach = Config.CANISTER_REACH if u.ammo == "canister" else Config.CANNON_RANGE
	if art and u.prefer and u.prefer.active():
		# told to shoot at him and nobody else
		return u.prefer if vision.sees(u.side, u.prefer) and u.prefer.state != Unit.St.MELEE and u.gap(u.prefer) < reach else null
	var best: Unit
	var bs := 1e9
	for o in units:
		if o.side == u.side or not o.active() or not vision.sees(u.side, o):
			continue
		var g := u.gap(o)
		if g > reach:
			continue
		var dir := (o.anchor - u.anchor).normalized()
		if u.form != Unit.Form.SQUARE and dir.dot(u.face) < 0.42:
			continue
		var s := g
		if o.state == Unit.St.MELEE or o.ploughing(): s += 200.0
		if o == u.target: s -= 8.0
		if art and o.kind == Unit.Kind.ART: s += 60.0
		if art and not lane_clear(u, u.anchor, o.anchor): s += 250.0
		if o.state == Unit.St.CHARGE and o.foe == u: s -= 50.0
		if s < bs and not (_blocked(u, o) if not art else false):
			bs = s
			best = o
	if best and (best.state == Unit.St.MELEE or best.ploughing()):
		return null
	return best

## Is a friendly unit standing in the line of fire?
func _blocked(u: Unit, o: Unit) -> bool:
	var d := o.anchor - u.anchor
	var l := d.length()
	var dn := d / l
	for f in units:
		if f == u or f.side != u.side or f.gone:
			continue
		var r := f.anchor - u.anchor
		var ahead := r.dot(dn)
		if ahead > 5.0 and ahead < l and absf(r.cross(dn)) < f.half_w * 0.6 + 3.0:
			return true
	return false

# ---------------------------------------------------------------- shooting

func shoot(u: Unit, i: int, p: Vector2, dir: Vector2) -> void:
	u.fired_t = time
	var t := u.target
	var h := Terrain.at(p.x, p.y) + 1.45
	var m := p + dir * 1.5
	smoke.puff(Vector3(m.x, h, m.y), dir, 0.32, 1, time)
	if randf() < Config.SMOKE:
		smoke.puff(Vector3(m.x, h, m.y), dir * randf_range(0.7, 1.5), randf_range(0.75, 1.3), 0, time)
	if randf() < 0.35 * Config.SMOKE: # smoke from the pan, right by his face
		smoke.puff(Vector3(p.x, h + 0.15, p.y), dir * 0.1, 0.55, 0, time)
	smoke.thicken(p + dir * 3.0, 0.06)
	shots_recent += 1.0
	if shots_recent > 14.0:
		sfx.play("volley", Vector3(p.x, h, p.y), 0.0, 260)
		if randf() < 0.3: sfx.play("musket", Vector3(p.x, h, p.y), 0.0, 40)
	else:
		sfx.play("musket", Vector3(p.x, h, p.y), 0.0, 30)
	_shot_at_general(u, p, dir)
	if t == null or t.gone or t.n == 0:
		return
	var c := Config.aim_chance(p.distance_to(t.anchor) / u.reach()) * u.skill[i] * Config.skill(u.side) * Config.high_aim(u.edge)
	if t.form == Unit.Form.COLUMN: c *= 1.3
	elif t.open and t.form == Unit.Form.LINE: c *= Config.OPEN_COVER
	elif t.form == Unit.Form.SQUARE: c *= 1.2
	if t.kind == Unit.Kind.CAV: c *= 1.25 if t.pace() < 6.0 else Config.MOVING_TARGET
	elif t.at_guns(): c *= 0.4
	if u.morale < Config.SHAKEN: c *= 0.8
	if t.cover > 0.0 and dir.dot(t.face) < -0.4: c *= 1.0 - Config.COVER * t.cover
	if t.in_grove: c *= 1.0 - Config.GROVE_COVER
	if t.state == Unit.St.PURSUE: c *= Config.CHASE_EXPOSED
	if randf() < c:
		var j := randi() % t.n
		if t.pos[j].distance_to(t.anchor) < t.half_w + 20.0:
			t.kill(j, p)
			u.kills[i] += 1
			u.kills_total += 1

## A ball flying close to the enemy general may find him or his flagman.
func _shot_at_general(u: Unit, p: Vector2, dir: Vector2) -> void:
	var g := generals[1 - u.side]
	if not g.up():
		return
	var r := g.pos - p
	var along := r.dot(dir)
	if along < 0.0 or along > 110.0 * u.reach() or absf(r.cross(dir)) > 4.0:
		return
	var c := Config.aim_chance(along / u.reach()) * (0.36 if u.at_general else 0.24)
	if u.target and u.target.active() and u.target.anchor.distance_to(p) < along - 4.0:
		c *= Config.GENERAL_SCREENED
	if g.speed > 8.0: c *= 0.6
	if randf() < c:
		if randf() < 0.3 and g.flagman_down <= 0.0:
			g.flagman_down = 14.0
			sfx.play("cry", Terrain.v3(g.fpos, 2.0))
			say(g.side, "Your flagman is shot! No signals until he is replaced", null)
		else:
			g.hurt(randf_range(22.0, 46.0))

## Can this unit see the enemy general well enough to fire at him?
func general_in_reach(u: Unit) -> bool:
	var g := generals[1 - u.side]
	if not g.up() or u.anchor.distance_to(g.pos) > 65.0 * u.reach() or not vision.sees_general(u.side):
		return false
	var dir := (g.pos - u.anchor).normalized()
	if u.form != Unit.Form.SQUARE and dir.dot(u.face) < 0.5:
		return false
	for f in units:
		if f != u and f.side == u.side and not f.gone:
			var r := f.anchor - u.anchor
			var ahead := r.dot(dir)
			if ahead > 5.0 and ahead < g.pos.distance_to(u.anchor) and absf(r.cross(dir)) < f.half_w * 0.6 + 3.0:
				return false
	return smoke.sight(u.flag_top(), Terrain.v3(g.pos, 2.5)) == ""

## Bayonets and sabres: a general who rides into enemy ranks gets cut down.
func _melee_on_generals() -> void:
	for g in generals:
		if not g.up():
			continue
		var near := 0
		for u in units:
			if u.side == g.side or u.gone or u.state == Unit.St.ROUT or u.anchor.distance_to(g.pos) > u.half_w + u.half_d + 25.0:
				continue
			for i in u.n:
				if u.pos[i].distance_squared_to(g.pos) < 7.3:
					near += 1
			if near > 4: break
		if near > 0:
			if randf() < 0.4: sfx.play("steel", Terrain.v3(g.pos, 2.0))
			g.hurt(mini(near, 4) * 1.7 * (0.5 if g.speed > 9.0 else 1.0))

## A rider empties his pistol.
func pistol(u: Unit, i: int, p: Vector2, dir: Vector2) -> void:
	u.fired_t = time
	var m := Vector3(p.x, Terrain.at(p.x, p.y) + 2.1, p.y) + Vector3(dir.x, 0, dir.y) * 1.0
	smoke.puff(m, dir, 0.24, 1, time)
	smoke.puff(m, dir, 0.6, 0, time)
	smoke.thicken(p, 0.03)
	sfx.play("pistol", m, 0.0, 45)
	var t := u.foe
	if t == null or t.gone or t.n == 0:
		return
	var c := Config.PISTOL_HIT * u.skill[i] * Config.skill(u.side) * clampf(1.6 - u.gap(t) / Config.PISTOL_RANGE * 0.6, 0.2, 1.4) * Config.high_aim(u.edge)
	if t.form == Unit.Form.SQUARE: c *= 1.3
	if randf() < c:
		t.kill(randi() % t.n, p)
		u.kills[i] += 1
		u.kills_total += 1

## Guns never shoot through their own men, unless they stand well above them.
func lane_clear(u: Unit, p: Vector2, at: Vector2) -> bool:
	var d := at - p
	var l := maxf(d.length(), 1.0)
	var gh := Terrain.at(p.x, p.y)
	for f in units:
		if f.side == u.side and f != u and not f.gone:
			var r := f.anchor - p
			var ahead := r.dot(d / l)
			var clear := gh > Terrain.at(f.anchor.x, f.anchor.y) + 3.0 and ahead < l - 45.0
			if ahead > 0.0 and ahead < l + 25.0 and absf(r.cross(d / l)) < f.half_w + 2.0 and not clear:
				return false
	return true

func fire_cannon(u: Unit, g: Dictionary) -> bool:
	var at := u.aim_at()
	var p: Vector2 = g.pos
	var d := at - p
	var l := d.length()
	var gh := Terrain.at(p.x, p.y)
	if not lane_clear(u, p, at):
		g.reload = 1.0
		return false
	var t := u.target
	if l > Config.CANNON_RANGE * 1.1:
		return false
	var dir := d / l
	u.fired_t = time
	var mz := Vector3(p.x, gh + 1.1, p.y) + Vector3(dir.x, 0, dir.y) * 1.8
	smoke.puff(mz, dir, 1.6, 1, time)
	_cannon_smoke(mz, dir)
	sfx.play("cannon", mz, 0.0, 0)
	if u.aim_point == Vector2.INF and t and t.active() and (u.ammo == "canister" or (u.ammo == "auto" and l < Config.CANISTER_RANGE)):
		for k in 24:
			if t.in_grove and randf() < Config.GROVE_COVER: continue
			if t.n > 0 and randf() < Config.CANISTER_HITS * Config.skill(u.side) * exp(-l / 70.0) * (1.0 - Config.COVER * t.cover if dir.dot(t.face) < -0.4 else 1.0):
				t.kill(randi() % t.n, p, true)
				u.kills_total += 1
		var eg := generals[1 - u.side]
		if eg.up() and (eg.pos - p).normalized().dot(dir) > 0.985 and eg.pos.distance_to(p) < Config.CANISTER_RANGE and randf() < 0.3:
			eg.hurt(50.0)
		return true
	var off := dir.rotated(randfn(0.0, 0.016))
	var reach := maxf(30.0, l * randfn(0.96, 0.045))
	var tt := reach / Config.BALL_SPEED
	var hit := p + off * reach
	var vy := (Terrain.at(hit.x, hit.y) + 0.8 - mz.y + 4.9 * tt * tt) / tt
	var node := MeshInstance3D.new()
	node.mesh = Models.lods("cannonball")[1]
	node.material_override = ball_mat
	add_child(node)
	balls.append({p = mz, v = Vector3(off.x * Config.BALL_SPEED, vy, off.y * Config.BALL_SPEED), side = u.side, u = u, node = node, hits = 0, bounces = 0, dug = false})
	return true

## A great rolling bank: a jet from the muzzle, a cloud along the ground, and a puff at the vent.
func _cannon_smoke(mz: Vector3, dir: Vector2) -> void:
	var side_v := dir.orthogonal()
	for k in int(Config.CANNON_PUFFS * Config.SMOKE):
		var f := randf()
		var spread := randfn(0.0, 0.5 + 2.2 * f)
		var at := Vector2(mz.x, mz.z) + dir * f * 9.0 + side_v * spread
		var y := Terrain.at(at.x, at.y) + 0.7 + randf() * (0.8 + 1.8 * f)
		smoke.puff(Vector3(at.x, y, at.y), dir * randf_range(0.6, 2.8) + side_v * spread * 0.25, randf_range(1.7, 3.3), 0, time)
	smoke.puff(mz - Vector3(dir.x, 0, dir.y) * 2.6 + Vector3(0, 0.5, 0), Vector2.ZERO, 1.1, 0, time)
	for k in 4:
		smoke.thicken(Vector2(mz.x, mz.z) + dir * (1.0 + k * 3.5) + side_v * randfn(0.0, 2.0), 0.55)

func _balls(dt: float) -> void:
	for i in range(balls.size() - 1, -1, -1):
		var b := balls[i]
		var a: Vector3 = b.p
		b.v.y -= 9.8 * dt
		var c: Vector3 = a + b.v * dt
		var gh := Terrain.at(c.x, c.z)
		if c.y < gh + 0.1:
			c.y = gh + 0.1
			# a ball that comes in low skips off the ground and flies on, one that comes in steep digs in
			var v: Vector3 = b.v
			var up := Vector3(Terrain.at(c.x - 1.0, c.z) - Terrain.at(c.x + 1.0, c.z), 2.0, Terrain.at(c.x, c.z - 1.0) - Terrain.at(c.x, c.z + 1.0)).normalized()
			var into := -v.dot(up)
			var graze := rad_to_deg(asin(clampf(into / maxf(v.length(), 1.0), -1.0, 1.0)))
			var soft := Terrain.crop(Vector2(c.x, c.z)) == Terrain.Crop.PLOUGH
			if graze > (Config.BOUNCE_ANGLE_SOFT if soft else Config.BOUNCE_ANGLE) or b.bounces >= Config.BOUNCES or v.length() < 35.0:
				b.dug = true
				for k in 7: smoke.puff(c + Vector3(randf_range(-0.6, 0.6), randf() * 1.2, randf_range(-0.6, 0.6)), Vector2(v.x, v.z) * 0.01, randf_range(0.8, 1.6), 2, time)
				sfx.play("dirt", c, 3.0)
			else:
				b.bounces += 1
				if into > 0.0: b.v = (v + up * into) * Config.BOUNCE_KEEPS * (0.8 if soft else 1.0) + up * clampf(into * randf_range(0.35, 0.55), 1.4, 5.0)
				smoke.puff(c, Vector2(v.x, v.z) * 0.02, 0.9, 2, time)
				smoke.puff(c + Vector3(v.x, 6.0, v.z) * 0.006, Vector2(v.x, v.z) * 0.02, 0.8, 2, time)
				sfx.play("dirt", c)
		# a trunk or a wall ends its flight. Gunners in a grove have cleared a lane for their guns
		if not b.dug and (Terrain.hits_house(c) or c.y < gh + Config.TREE_TOP and randf() * Config.GROVE_BALL < a.distance_to(c) and b.u.anchor.distance_to(Vector2(c.x, c.z)) > Config.GROVE_LANE and Terrain.wooded(Vector2(c.x, c.z))):
			b.dug = true
			for k in 5: smoke.puff(c + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 1.5, Vector2(b.v.x, b.v.z) * 0.01, randf_range(0.6, 1.2), 2, time)
			sfx.play("dirt", c, 2.0)
		if c.y < gh + 2.3:
			var a2 := Vector2(a.x, a.z)
			var c2 := Vector2(c.x, c.z)
			if c.y < gh + 1.15:
				var hit := Terrain.panel_between(a2, c2)
				if not hit.is_empty(): break_fence(hit)
			for u in units:
				if u.side == b.side or u.gone or u.anchor.distance_to(c2) > u.half_w + u.half_d + 6.0:
					continue
				var w := 1.0 if u.kind == Unit.Kind.CAV else 0.42
				for j in range(u.n - 1, -1, -1):
					if j < u.n and b.hits < Config.BALL_MAX_HITS - b.bounces and Geometry2D.get_closest_point_to_segment(u.pos[j], a2, c2).distance_to(u.pos[j]) < w:
						u.kill(j, a2, true)
						b.u.kills_total += 1
						b.hits += 1
						b.v *= 0.96
			var net := nets[1 - b.side]
			if net.post_down <= 0.0 and c2.distance_to(net.post) < 2.2:
				net.kill_post()
			var g := generals[1 - b.side]
			if g.up() and Geometry2D.get_closest_point_to_segment(g.pos, a2, c2).distance_to(g.pos) < 1.6:
				g.hurt(80.0)
		b.p = c
		b.node.position = c
		if b.dug or Vector2(b.v.x, b.v.z).length() < 32.0 or b.hits >= Config.BALL_MAX_HITS - b.bounces or absf(c.x) > 420.0 or absf(c.z) > 420.0:
			b.node.queue_free()
			balls.remove_at(i)

## Guns are never left standing in the middle of a fence.
func clear_guns() -> void:
	for u in units:
		for g in u.guns:
			for d: Vector2 in [Vector2(2.4, 0), Vector2(-2.4, 0), Vector2(0, 2.4), Vector2(0, -2.4)]:
				var hit := Terrain.panel_between(g.pos, g.pos + d)
				if not hit.is_empty(): scenery.smash(hit[0], hit[1])

func break_fence(hit: Array) -> void:
	scenery.smash(hit[0], hit[1])
	var p: Vector2 = Terrain.FA[hit[0]] + Terrain.FD[hit[0]] * (hit[1] + 0.5) * Terrain.PANEL
	for k in 3: smoke.puff(Terrain.v3(p, 0.6) + Vector3(randf() - 0.5, 0, randf() - 0.5), Vector2.ZERO, 0.7, 2, time)
	sfx.play("dirt", Terrain.v3(p, 0.5))

## Is there space for this unit to line up here without standing in a friend?
func room_at(u: Unit, at: Vector2, f: Vector2, hw := u.half_w) -> bool:
	for o in units:
		if o != u and o.side == u.side and not o.gone and o.state != Unit.St.ROUT:
			var d := (o.goal if o.state == Unit.St.MOVE else o.anchor) - at
			if absf(d.dot(f)) < 7.0 and absf(d.cross(f)) < o.half_w + hw + 1.0:
				return false
	return true

func add_corpse(u: Unit, i: int, _from: Vector2, cannon := false) -> void:
	var hurt := u.kind != Unit.Kind.CAV and randf() < Config.WOUNDED * (0.45 if cannon else 1.0)
	fallen.add("reserve" if u.coat[i] == 1 else u.look, u.side, u.pos[i], u.mface[i], u.height[i], time - (3.0 if u.down[i] > 0.0 else 0.0), hurt)
	var at := Terrain.v3(u.pos[i], 1.4)
	if player.cam.position.distance_to(at) < 120.0:
		if u.kind == Unit.Kind.CAV and randf() < 0.3: sfx.play("horse", at, 0.0, 400)
		if randf() < 0.45: sfx.play("cry", at, 0.0, 90)
		else: sfx.play("grunt", at, 0.0, 60)

## Is anyone in command of this army?
func led(s: int) -> bool:
	return generals[s].up()

func set_speed() -> void:
	Engine.time_scale = 0.0 if frozen else (0.2 if choosing else (0.5 if slow else 1.0))

# ---------------------------------------------------------------- news

func on_rout(u: Unit) -> void:
	for o in units:
		if o == u or not o.active():
			continue
		var d := o.anchor.distance_to(u.anchor)
		if o.side == u.side and d < 70.0:
			o.morale -= 9.0
		elif o.side != u.side and d < 95.0 and vision.sees(o.side, u):
			o.morale = minf(o.morale + 7.0, o.morale_cap())
	if u.side == 0:
		hud.log_line("The %s breaks and runs!" % u.uname, Color(1, 0.45, 0.35))
	elif vision.sees(0, u):
		hud.log_line("The enemy %s is running!" % u.uname, Color(0.6, 1, 0.6))

func on_finished(u: Unit) -> void:
	if u.side == 0: hud.log_line("The %s is cut to pieces" % u.uname, Color(1, 0.45, 0.35))
	elif vision.sees(0, u): hud.log_line("The enemy %s is cut to pieces" % u.uname, Color(0.6, 1, 0.6))

func say(s: int, text: String, u: Unit) -> void:
	# you only hear news about units you can see
	if s == 0 and (u == null or time - u.seen_t < 3.0):
		hud.log_line(text, Color(1, 0.93, 0.75))

func heard(s: int, u: Unit, o: Dictionary, how: String) -> void:
	if s == 0:
		hud.log_line("%s %s: %s" % [{flag = "⚑", voice = "»", rider = "»"}[how], u.uname, SignalNet.title(o)], Color(0.75, 0.9, 1))
		sfx.play("drum", Terrain.v3(u.anchor, 2))

func on_general_hurt(g: General, d: float) -> void:
	if g == generals[0]:
		hud.hurt = 1.0
		player.shake = minf(d * 0.012, 0.6)

func on_general_down(g: General) -> void:
	if g == generals[0]:
		player.fly = g.pos
		hud.log_line("You are down! Your officers must decide for themselves" if g.lives > 0 else "You have fallen. The officers fight on alone", Color(1, 0.4, 0.3))
	elif g.side == 0:
		hud.log_line("%s has fallen! His men are shaken" % (g.title if g.title != "" else "The other general"), Color(1, 0.4, 0.3))
	elif g.visible:
		hud.log_line("The enemy general has fallen!", Color(0.6, 1, 0.6))
