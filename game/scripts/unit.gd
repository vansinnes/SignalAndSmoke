class_name Unit extends Node3D
## One company, squadron or battery. The unit thinks; each man inside it keeps
## his place in the ranks, loads, aims, fires, flinches, fights, runs and dies on his own.

enum Kind {INF, CAV, ART}
enum Form {LINE, COLUMN, SQUARE, BATTERY}
enum St {HOLD, MOVE, CHARGE, MELEE, ROUT, FLANK, GUARD, SKIRMISH, BREAK, PURSUE}   # BREAK: riding through a formation, PURSUE: after men who run
# soldier animation states, shared with soldier.gdshader
const A_IDLE := 0.0
const A_AIM := 1.0
const A_RELOAD := 3.0
const A_DEAD := 4.0
const A_RUN := 5.0
const A_MELEE := 6.0
const A_KNEEL := 8.0   # front rank, reloading on one knee
const A_RISE := 9.0
const A_PISTOL := 10.0
const A_HOP := 11.0      # over a fence
const A_HOP_RUN := 2.0   # the same without a weapon, for men who run away
const A_CROUCH := 13.0   # behind a fence, waiting
const A_DOWN := 14.0     # thrown to the ground by a horse
const A_UP := 15.0       # and getting up again

var battle: Node
var side := 0
var kind := Kind.INF
var uname := ""
var officer := ""
var personality := "steady"
var is_reserve := false
var look := "line"       # which model the men use
var key := 0

# --- the unit as a whole
var anchor := Vector2.ZERO
var face := Vector2(0, -1)
var goal := Vector2.ZERO
var goal_face := Vector2(0, -1)
var state := St.HOLD
var form := Form.LINE
var open := false          # skirmishers in open order
var form_t := 99.0
var morale := 80.0
var start_n := 0
var losses := 0
var recent := 0.0
var under_fire := 99.0
var hold_fire := false
var target: Unit
var foe: Unit            # charge or melee opponent
var gone := false
var broke_count := 0
var charge_t := 0.0
var disobey := 0.0       # cavalry in full charge can't be recalled at once
var first_volley := true
var fire_phase := 0      # 0 front rank's turn, 1 second rank's turn, 2 pause
var fire_t := 0.0
var half_w := 15.0
var half_d := 1.5
var lost_since_dress := 0
var dress_t := 0.0
var think_t := 0.0
var orders: Array = []   # orders the officer has read but not shouted yet
var officer_down := 0.0
var last_order_t := 0.0
var aim_point := Vector2.INF
var ammo := "auto"         # battery: auto lets the gunners choose, or "ball" or "canister"
var lane_blocked := false   # battery: own men stand in front of the guns
var prefer: Unit          # battery: the enemy you told it to shell
var kills_total := 0

# --- the officer's own judgement
var plan := "hold"         # what the general wants: "attack", "flank", "hold" or "" for a drill order
var plan_foe: Unit
var plan_t := 0.0
var plan_wide := false
var watch: Unit            # what he thinks is the biggest threat
var notice := 0.0          # how long it has bothered him
var look_t := 0.0
var may_turn := true       # false after a Keep facing order
var facing_lock := 0.0     # battle time until which your own Face order stands
var own_turn := false      # this turn was his idea
var guard := false         # counter-flank: cavalry hunts cavalry, infantry forms square by itself
var clear_t := 0.0
var alarm := 0.0
var flank_side := 0.0
var flank_t := 0.0
var mind_t := 4.0          # next time he makes up his own mind, when nobody commands
var at_general := false    # shooting at the enemy general himself
var sk_phase := 0          # skirmish: 0 waiting out of reach, 1 dashing in, 2 firing, 3 riding out
var sk_t := 0.0
var feint := false
var tired := 0.0           # 0 fresh, 1 worn out
var edge := 0.0            # -1 to 1: how much higher he stands than the enemy he is fighting
var climb := 0.0           # how steep the way is, negative is downhill
var going := 1.0           # what the slope and tired legs do to the speed right now
var effort := 0.0          # 0 walking, 1 running flat out
var posted := false        # you showed him exactly where to stand
var on_high := false       # stands where he stands because it is high
var high_at := Vector2.INF # the last better ground he moved to
var high_cd := 0.0
var cover := 0.0           # how much of a fence the line has right in front of it, 0 to 1
var cover_cd := 0.0
var to_cover := false      # on his way to a fence
var form_then := {}        # {at, form, drawn}: what you want when he gets there
var salvo := 0             # volley and charge: 0 closing in, 1 waiting to fire, 2 firing
var salvo_t := 0.0
var drive := Vector2.ZERO  # current speed of the whole unit
var in_grove := false      # among trees: slower, harder to hit, no cavalry charge
var thick := 1.0           # what that leaves of its speed
# --- riding through a formation, see _impact
var brk := 0               # 0 ploughing in, 1 riding clear, 2 reforming
var brk_t := 0.0
var charge_v := 0.0        # speed of the charge right now
var rush := Vector2.ZERO   # the way they ride
var far_side := 0.0        # where the ranks they hit end, measured along rush
var imp_loss := 0.0        # speed a rider loses for every man he hits
var imp_floor := 0.0       # but never below this
var imp_price := 0.0       # chance that hitting a man brings the horse down
var imp_front := 1.0       # 1 if they rode at his front, 0 for side and rear
var stuck_t := 0.0         # how long this hand to hand fight has lasted
var pull_at := 10.0        # riders who get nowhere turn back after this long
var clear_look := 0.0      # riding clear: next time they look out for others in the way
var brunt := Vector2.ZERO  # where the riders came from who are now in among his men
var reel := 0.0            # ridden through: seconds until the ranks are closed again
var by_house := false      # so near a house that the men must walk round it

# --- colours
var bearer := 0
var flag_down := 0.0
var flag: Node3D
var ack: Node3D
var officer_fig: Figure

# --- what the player's side knows about it
var seen_n := 0
var seen_morale := 80.0
var seen_t := 0.0

# --- sight
var in_view := false         # the other army sees this unit right now, see Vision
var fired_t := -99.0         # last shot, it gives the unit away
var hunt_foe: Unit           # the enemy who slipped out of sight
var hunt_at := Vector2.INF   # where to look for him
var hunt_goal := Vector2.INF

# --- pursuit
var leash := false           # told to hold or to guard: he does not run after anyone
var loose := false           # among the runners, every rider for himself
var loose_t := 0.0           # seconds until the ranks are in order again
var chase_from := Vector2.ZERO
var chase_t := 0.0
var chase_look := 0.0
var hounded := -99.0         # routed: riders are after them until this moment
var corps := 0              # whose men: 0 the general in command (you), 1 and 2 the generals who came along
var roll := -1             # its place in the campaign army it belongs to
var finished := false        # routed: ridden down, they will never rally
var finished_t := 0.0

# --- the men (one entry per man)
var n := 0
var pos := PackedVector2Array()
var vel := PackedVector2Array()
var mface := PackedVector2Array()
var reload := PackedFloat32Array()
var fire_at := PackedFloat32Array()
var skill := PackedFloat32Array()
var nerve := PackedFloat32Array()
var anim := PackedFloat32Array()
var age := PackedFloat32Array()
var height := PackedFloat32Array()
var slot := PackedInt32Array()
var opp := PackedInt32Array()
var flee := PackedByteArray()
var ident := PackedInt32Array()
var kills := PackedInt32Array()
var hop := PackedFloat32Array()   # seconds left of a jump over a fence
var down := PackedFloat32Array()  # above 0: seconds until a man who was thrown down stands again. Below 0: staggering
var push := PackedFloat32Array()  # riders: speed left while ploughing in, below 0 for one who was stopped
var coat := PackedByteArray()   # 1 = came up from the reserve, still in his greatcoat

# --- places in the formation
var off := PackedVector2Array()
var odir := PackedVector2Array()
var man_at := PackedInt32Array()
var ranks := 3

var mm: MultiMesh
var mat: ShaderMaterial
var buf := PackedFloat32Array()
var mm2: MultiMesh       # reserve men serving in a line company
var mat2: ShaderMaterial
var buf2 := PackedFloat32Array()
var lod := -1
var tick_time := 0.0
var room := 140          # places in the drawing buffers, more for very large companies
# orders that don't change where the unit goes or what it is trying to do
const SIDE_ORDERS := ["volley", "hold", "free", "keep", "think", "target", "reserve", "ball", "canister", "freetarget"]

# --- battery only
var guns: Array[Dictionary] = []
var gun_mm: MultiMesh
var setup_t := 0.0
var on_foot := false      # the gunners have left their guns and fight with muskets
var gun_anchor := Vector2.ZERO
var gun_face := Vector2.ZERO
var gun_clear := 0.0
var going_back := false

func setup(b: Node, s: int, k: Kind, nm: String, at: Vector2, f: Vector2, count: int, quality: float) -> void:
	battle = b
	side = s
	kind = k
	uname = nm
	room = maxi(140, count)
	anchor = at
	goal = at
	face = f
	goal_face = f
	personality = ["steady", "steady", "cautious", "reckless"].pick_random()
	officer = Names.officer(side)
	mat = Models.material(side, look)
	var mmi := MultiMeshInstance3D.new()
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Models.lods(Models.key(look, side))[2]
	mm.instance_count = room
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.custom_aabb = AABB(Vector3(-900, -100, -900), Vector3(1800, 300, 1800))
	add_child(mmi)
	buf.resize(room * 16)
	morale = 78.0 + quality * 10.0
	for i in count:
		add_man(at, f, clampf(randfn(quality, 0.18), 0.35, 1.8), randf(), randi(), randf_range(0, 2.0))
	start_n = count
	seen_n = count
	seen_morale = morale
	flag = Models.flag(side)
	add_child(flag)
	ack = Models.flag(2, 4.2, 1.0, 1.0)
	add_child(ack)
	ack.visible = false
	officer_fig = Models.figure("aide" if k == Kind.CAV else "officer", side)
	add_child(officer_fig)
	if k == Kind.ART:
		form = Form.BATTERY
		var g := MultiMeshInstance3D.new()
		gun_mm = MultiMesh.new()
		gun_mm.transform_format = MultiMesh.TRANSFORM_3D
		gun_mm.use_custom_data = true
		gun_mm.mesh = Models.lods("cannon")[0]
		gun_mm.instance_count = Config.GUNS_PER_BATTERY
		g.multimesh = gun_mm
		g.material_override = Models.material(side, "gunner")
		g.custom_aabb = mmi.custom_aabb
		add_child(g)
		for i in Config.GUNS_PER_BATTERY:
			guns.append({pos = at, face = f, reload = randf_range(2, 7), kick = 0.0})
	set_form(Form.BATTERY if k == Kind.ART else Form.LINE)
	for i in n:
		var o := off[slot[i]]
		pos[i] = anchor + right() * o.x - face * o.y
	for i in guns.size():
		guns[i].pos = gun_slot(i)
	bearer = nearest_to_centre()

func add_man(p: Vector2, f: Vector2, sk: float, nv: float, id: int, rl: float, kl := 0, ct := 0) -> void:
	coat.append(ct)
	hop.append(0.0)
	down.append(0.0)
	push.append(0.0)
	pos.append(p)
	vel.append(Vector2.ZERO)
	mface.append(f)
	reload.append(rl)
	fire_at.append(0.0)
	skill.append(sk)
	nerve.append(nv)
	anim.append(A_IDLE)
	age.append(9.0)
	height.append(0.94 + 0.12 * randf())
	slot.append(0)
	opp.append(-1)
	flee.append(0)
	ident.append(id)
	kills.append(kl)
	n += 1

func right() -> Vector2:
	return Vector2(-face.y, face.x)

func to_world(o: Vector2) -> Vector2:
	return anchor + right() * o.x - face * o.y

func gun_slot(i: int) -> Vector2:
	return to_world(Vector2((i - (Config.GUNS_PER_BATTERY - 1) * 0.5) * 9.0, 0))

func active() -> bool:
	return not gone and state != St.ROUT and n > 0

## A battery whose crew is serving the guns, not fighting on foot.
func at_guns() -> bool:
	return kind == Kind.ART and not on_foot

## Big men on big horses: dragoons and their like.
func heavy() -> bool:
	return look == "dragoon"

## Routed and still worth riding after.
func fleeing() -> bool:
	return state == St.ROUT and not gone and not finished and n > 0

func _by_weight(row: Dictionary) -> float:
	return row.heavy if heavy() else row.light

func charge_speed() -> float:
	return _by_weight(Config.CHARGE_SPEED) if kind == Kind.CAV else Config.RUN

func what() -> String:
	match look:
		"grenadier": return "Heavy infantry"
		"line": return "Line infantry"
		"light": return "Light infantry"
		"hussar": return "Light cavalry"
		"dragoon": return "Heavy cavalry"
		"gunner": return "Field guns"
	return ""

## Light infantry on foot: fewer men, longer reach, and they can skirmish.
func yours() -> bool:
	return side == 0 and corps == 0

func skirmisher() -> bool:
	return look == "light"

## All musket distances are multiplied by this.
func reach() -> float:
	return Config.LIGHT_REACH if skirmisher() else 1.0

## Where an attack halts and opens fire.
func stand_off() -> float:
	return Config.LIGHT_STAND if plan == "skirmish" else Config.ATTACK_RANGE * reach()

func mood() -> String:
	if state == St.ROUT: return "ROUTING"
	if morale < Config.WAVERING: return "Wavering"
	if morale < Config.SHAKEN: return "Shaken"
	return "Steady"

# ---------------------------------------------------------------- formations

func set_form(f: Form) -> void:
	if f != form:
		form_t = 0.0
	form = f
	off.clear()
	odir.clear()
	var fwd := Vector2(0, -1)
	if n == 0:
		return
	if at_guns():
		ranks = 1
		for i in n:
			var g := i % Config.GUNS_PER_BATTERY
			var r := i / Config.GUNS_PER_BATTERY
			var spots: Array[Vector2] = [Vector2(-1.35, -0.7), Vector2(1.35, -0.7), Vector2(-1.3, 1.0), Vector2(1.3, 1.0), Vector2(-0.7, 2.8), Vector2(0.8, 3.0)]
			off.append(Vector2((g - (Config.GUNS_PER_BATTERY - 1) * 0.5) * 9.0, 0) + spots[r % 6] + Vector2(0, (r / 6) * 1.5))
			odir.append(fwd)
		half_w = 16.0
		half_d = 3.0
	elif f == Form.SQUARE:
		ranks = 3
		var m := ceili(n / 12.0)
		var hs := m * 0.36 + 1.6
		for i in n:
			var file := i / 3
			var sd := file % 4
			var c := file / 4
			var o := Vector2((c - (m - 1) * 0.5) * 0.72, -hs + (i % 3) * 0.85)
			off.append(o.rotated(sd * PI * 0.5))
			odir.append(fwd.rotated(sd * PI * 0.5))
		half_w = hs
		half_d = hs
	else:
		var sx := 1.4 if kind == Kind.CAV else 0.72
		var sy := 2.9 if kind == Kind.CAV else 0.95
		if f == Form.LINE:
			ranks = 3
			if n < 45 or open: ranks = 2
			elif n > 150: ranks = 4 if n <= 200 else 5
			if open:
				sx = Config.OPEN_FILE
				sy = Config.OPEN_RANK
		else:
			ranks = 10 if kind == Kind.CAV else 15
			sx *= 1.1
		var files := ceili(float(n) / ranks)
		for i in n:
			off.append(Vector2((i / ranks - (files - 1) * 0.5 + (0.5 * (i % ranks) if open and f == Form.LINE else 0.0)) * sx, (i % ranks) * sy))
			# nobody dresses the ranks in open order: each man picks his own spot
			if open and f == Form.LINE: off[i] += Vector2(fposmod(sin(i * 12.99) * 437.5, 1.0) - 0.5, (fposmod(sin(i * 78.23) * 437.5, 1.0) - 0.3) * 2.2)
			odir.append(fwd)
		half_w = files * sx * 0.5
		half_d = ranks * sy * 0.5
	_assign()

## Half the width and half the depth this unit has, or would have in another formation. Same sums as set_form.
func size_in(f: Form) -> Vector2:
	if f == form or kind == Kind.ART or n == 0: return Vector2(half_w, half_d)
	if f == Form.SQUARE: return Vector2.ONE * (ceili(n / 12.0) * 0.36 + 1.6)
	if f == Form.LINE and open: return Vector2(ceili(n / 2.0) * Config.OPEN_FILE, 2 * Config.OPEN_RANK) * 0.5
	var deep := (2 if n < 45 else (3 if n <= 150 else (4 if n <= 200 else 5))) if f == Form.LINE else (10 if kind == Kind.CAV else 15)
	var sx := (1.4 if kind == Kind.CAV else 0.72) * (1.0 if f == Form.LINE else 1.1)
	return Vector2(ceili(float(n) / deep) * sx, deep * (2.9 if kind == Kind.CAV else 0.95)) * 0.5

## Give every man the free place that is closest to his side of the unit.
func _assign() -> void:
	man_at.resize(off.size())
	man_at.fill(-1)
	var r := right()
	var men := PackedInt64Array()
	if form == Form.SQUARE:
		var sl := PackedInt64Array()
		for i in n:
			var d := pos[i] - anchor
			men.append(int((Vector2(d.dot(r), -d.dot(face)).angle() + 4.0) * 10000.0) * 1000 + i)
			sl.append(int((off[i].angle() + 4.0) * 10000.0) * 1000 + i)
		men.sort()
		sl.sort()
		for i in n:
			_put(int(men[i] % 1000), int(sl[i] % 1000))
	elif at_guns():
		for i in n:
			_put(i, i)
	else:
		for i in n:
			men.append(int(((pos[i] - anchor).dot(r) + 2000.0) * 100.0) * 1000 + i)
		men.sort()
		var i := 0
		while i < n:
			var chunk := PackedInt64Array()
			for j in range(i, mini(i + ranks, n)):
				var id := int(men[j] % 1000)
				chunk.append(int((2000.0 - (pos[id] - anchor).dot(face)) * 100.0) * 1000 + id)
			chunk.sort()
			for j in chunk.size():
				_put(int(chunk[j] % 1000), i + j)
			i += ranks
	lost_since_dress = 0
	dress_t = 0.0

func _put(man: int, s: int) -> void:
	slot[man] = s
	man_at[s] = man

func redress() -> void:
	set_form(form)

func nearest_to_centre() -> int:
	var best := 0
	var bd := 1e9
	for i in n:
		var d := pos[i].distance_squared_to(anchor)
		if d < bd and flee[i] == 0:
			bd = d
			best = i
	return best

# ---------------------------------------------------------------- losses

func kill(i: int, from: Vector2, cannon := false, by_general := false) -> void:
	if i >= n:
		return
	battle.add_corpse(self, i, from, cannon)
	losses += 1
	lost_since_dress += 1
	recent += 1.0
	under_fire = 0.0
	var drain := Config.LOSS_DRAIN + recent * 0.035
	var dir := (from - anchor).normalized()
	if brunt != Vector2.ZERO and state == St.MELEE: dir = brunt
	if form != Form.SQUARE and state != St.ROUT and dir.dot(face) < 0.35:
		drain *= Config.FLANK_MULT
	if cannon:
		drain *= Config.CANNON_MULT
	if battle.general_near(self):
		drain *= 0.65
	morale -= drain * Config.fear(side)
	if officer_down <= 0.0 and randf() < 0.012:
		officer_down = 12.0
		morale -= 7.0
		officer_fig.visible = false
		battle.say(side, "%s: %s has fallen!" % [uname, officer], self)
		officer = Names.officer(side)
	if i == bearer:
		flag_down = randf_range(4.0, 8.0)
		morale -= 4.0
		battle.say(side, "%s: the flag is down!" % uname, self)
	# the man behind steps up
	var s := slot[i]
	if form != Form.BATTERY:
		while (s + 1) % ranks != 0 and s + 1 < man_at.size() and man_at[s + 1] >= 0:
			_put(man_at[s + 1], s)
			s += 1
	man_at[s] = -1
	_remove(i)
	if n == 0:
		gone = true
		visible = false
		return
	if flag_down > 0.0 and bearer == i or bearer >= n:
		bearer = nearest_to_centre()

func _remove(i: int) -> void:
	var l := n - 1
	if i != l:
		pos[i] = pos[l]; vel[i] = vel[l]; mface[i] = mface[l]; reload[i] = reload[l]
		fire_at[i] = fire_at[l]; skill[i] = skill[l]; nerve[i] = nerve[l]; anim[i] = anim[l]
		age[i] = age[l]; height[i] = height[l]; slot[i] = slot[l]; opp[i] = opp[l]
		flee[i] = flee[l]; ident[i] = ident[l]; kills[i] = kills[l]; coat[i] = coat[l]; hop[i] = hop[l]
		down[i] = down[l]; push[i] = push[l]
		if slot[i] < man_at.size() and man_at[slot[i]] == l:
			man_at[slot[i]] = i
		if bearer == l:
			bearer = i
	pos.resize(l); vel.resize(l); mface.resize(l); reload.resize(l); fire_at.resize(l)
	skill.resize(l); nerve.resize(l); anim.resize(l); age.resize(l); height.resize(l)
	slot.resize(l); opp.resize(l); flee.resize(l); ident.resize(l); kills.resize(l); coat.resize(l); hop.resize(l)
	down.resize(l); push.resize(l)
	n = l

## Reserves: men leave this unit and run to fill the gaps in another.
func send_men_to(t: Unit) -> int:
	var k := mini(t.start_n - t.n, n)
	if k <= 0 or not t.active():
		return 0
	if not t.is_reserve:
		t.make_room_for_coats()
	var avg := (t.morale * t.n + morale * k) / (t.n + k)
	t.tired = (t.tired * t.n + tired * k) / (t.n + k)
	for j in k:
		var i := n - 1
		t.add_man(pos[i], mface[i], skill[i], nerve[i], ident[i], reload[i], kills[i], 1)
		t.down[t.n - 1] = down[i]
		_remove(i)
	t.morale = minf(avg + 7.0, t.morale_cap())
	t.redress()
	if n == 0:
		gone = true
		visible = false
	else:
		if bearer >= n:
			bearer = 0
		redress()
	return k

## Reserve men keep their greatcoats when they join, so you can see who came up.
func make_room_for_coats() -> void:
	if mm2:
		return
	var m := MultiMeshInstance3D.new()
	mm2 = MultiMesh.new()
	mm2.transform_format = MultiMesh.TRANSFORM_3D
	mm2.use_custom_data = true
	mm2.mesh = Models.lods(Models.key("reserve", side))[maxi(lod, 0)]
	mm2.instance_count = room
	mm2.visible_instance_count = 0
	m.multimesh = mm2
	mat2 = Models.material(side, "reserve")
	m.material_override = mat2
	m.custom_aabb = AABB(Vector3(-900, -100, -900), Vector3(1800, 300, 1800))
	add_child(m)
	buf2.resize(room * 16)

## Before the battle: put the whole unit down at a spot at once, men, guns and all.
func deploy_at(at: Vector2, f: Vector2) -> void:
	anchor = at
	goal = at
	face = f.normalized()
	goal_face = face
	var r := right()
	for i in n:
		var o := off[slot[i]]
		var d := odir[slot[i]]
		pos[i] = to_world(o)
		vel[i] = Vector2.ZERO
		mface[i] = r * d.x - face * d.y
	for i in guns.size():
		guns[i].pos = gun_slot(i)
		guns[i].face = face
	setup_t = 0.0
	tick(0.0001)

## The four corners of the ground a unit covers if it stood at a spot.
func corners(at: Vector2, f: Vector2) -> Array[Vector2]:
	var r := Vector2(-f.y, f.x)
	var front := half_d if form == Form.SQUARE or at_guns() else 1.0
	var back := half_d if form == Form.SQUARE else half_d * 2.0
	return [at - r * half_w + f * front, at + r * half_w + f * front, at + r * half_w - f * back, at - r * half_w - f * back]

func set_detail(cam: Vector2, height := 0.0) -> void:
	var d := maxf(0.0, cam.distance_to(anchor) - Vector2(half_w, half_d).length() * (0.55 if state != St.ROUT else 1.0))
	d = Vector2(d, height).length()
	var l := Models.lod_for(d)
	if l == lod:
		return
	lod = l
	mm.mesh = Models.lods(Models.key("line" if on_foot else look, side))[l]
	if mm2: mm2.mesh = Models.lods(Models.key("reserve", side))[l]
	if gun_mm: gun_mm.mesh = Models.lods("cannon")[maxi(0, l - 1)]

func morale_cap() -> float:
	return 100.0 - 45.0 * clampf(float(losses) / maxf(start_n, 1), 0.0, 1.0)

# ---------------------------------------------------------------- orders

## Called when an order has truly arrived (by flag, voice or rider).
func receive(o: Dictionary) -> void:
	last_order_t = battle.time
	var react := randf_range(0.5, 1.2) + (1.5 if officer_down > 0.0 else 0.0) + (1.0 if morale < Config.WAVERING else 0.0)
	orders.append({o = o, t = react})

func _apply(o: Dictionary) -> void:
	if state == St.ROUT or _late(o) or _sent_after(o):
		return
	if disobey > 0.0 and o.type != "charge":
		orders.append({o = o, t = disobey})
		return
	if state == St.BREAK and (brk < 2 or o.type in ["charge", "flank", "attack", "skirmish"]) and not o.type in SIDE_ORDERS:
		orders.append({o = o, t = 1.0})   # first they must get clear and find their places again
		return
	var fighting := state == St.MELEE
	if o.type in ["attack", "flank", "stand", "vcharge"]: plan = {attack = "attack", flank = "flank", stand = "hold", vcharge = "vcharge"}[o.type]
	elif o.type == "skirmish" and kind == Kind.INF: plan = "skirmish" if skirmisher() else "hold"
	elif not o.type in SIDE_ORDERS:
		plan = "hold" if o.type in ["goto", "halt", "back", "charge"] else ""
	if not o.type in SIDE_ORDERS:
		leash = o.type in ["stand", "halt", "counter"]
		own_turn = false
		to_cover = false
		going_back = false
		form_then = {}
		cover_cd = 0.0
		on_high = false
		if o.type != "skirmish": _open_order(false)
		posted = not o.type in ["attack", "flank", "stand"]
		salvo = 0
		if kind == Kind.CAV or o.type in ["line", "column", "square"]:
			guard = false
	match o.type:
		"goto":
			if fighting and kind != Kind.CAV:
				return
			foe = null
			goal = o.at
			goal_face = o.face
			state = St.MOVE
			if form == Form.SQUARE:
				set_form(Form.LINE)
			# a fence close to where he is told to stand is worth a few steps
			var there: Form = o.get("form", form)
			var spot := cover_for(goal, goal_face, there)
			if not spot.is_empty():
				goal = spot.at
				goal_face = spot.face
				to_cover = true
			if o.has("form") or o.has("drawn"): form_then = {at = goal, form = there if o.has("form") else -1, drawn = o.has("drawn")}
		"halt":
			if not fighting:
				state = St.HOLD
				goal = anchor
				goal_face = face
		"back":
			foe = null
			goal = anchor - face * 45.0
			goal_face = face
			state = St.MOVE
			if form == Form.SQUARE:
				set_form(Form.LINE)
		"face":
			if not fighting:
				goal = anchor
				goal_face = o.face
				state = St.MOVE
				facing_lock = battle.time + Config.FACING_LOCK
		"forward":
			if fighting:
				return
			foe = null
			# straight ahead, dressed on the colours, facing kept
			goal = (anchor + face * float(o.paces) * Config.PACE).clamp(Vector2(-350, -300), Vector2(350, 300))
			goal_face = face
			state = St.MOVE
			if form == Form.SQUARE:
				set_form(Form.LINE)
		"flank", "attack", "vcharge":
			var f: Unit = o.get("foe")
			if f == null or not f.active():
				f = battle.nearest_enemy(self, 400.0, o.get("at", anchor))
				if f == null: f = battle.vision.nearest_known(side, o.get("at", anchor), 400.0)
			if f == null or kind == Kind.ART:
				plan = "hold"
				if f == null: battle.say(side, "The %s sees no enemy to attack" % uname, self)
				return
			may_turn = true
			hold_fire = false
			if form == Form.SQUARE: set_form(Form.LINE)
			if kind == Kind.CAV:
				# the squadron leader picks the way in: a steady line that faces him is no target head-on
				var facing: bool = f.kind == Kind.INF and f.morale > Config.SHAKEN and (anchor - f.anchor).normalized().dot(f.face) > 0.4
				plan = "hold"
				if o.type == "flank" or facing: begin_flank(f)
				else: begin_charge(f)
			else:
				plan_foe = f
				plan_t = 0.0
				plan_wide = false
				if plan == "flank": _pick_side(f)
				if not fighting: _run_plan(0.0)
		"stand":
			may_turn = true
			hold_fire = false
			facing_lock = 0.0
			plan_foe = null
			aim_point = Vector2.INF
			prefer = null
			if not fighting:
				foe = null
				state = St.HOLD
				goal = anchor
				goal_face = face
		"counter":
			if kind == Kind.ART:
				return
			guard = true
			if kind == Kind.CAV and not fighting:
				foe = null
				state = St.GUARD
		"skirmish":
			if fighting or not (kind == Kind.CAV or skirmisher()):
				return
			var f: Unit = o.get("foe")
			if f == null or not f.active():
				f = battle.nearest_enemy(self, 400.0, o.get("at", anchor))
				if f == null and kind == Kind.INF: f = battle.vision.nearest_known(side, o.get("at", anchor), 400.0)
			if f and kind == Kind.CAV:
				begin_skirmish(f)
			elif kind == Kind.INF:
				if f == null:
					plan = "hold"
					battle.say(side, "The %s sees no enemy to skirmish with" % uname, self)
					return
				may_turn = true
				hold_fire = false
				foe = null
				plan_foe = f
				plan_t = 0.0
				if form == Form.COLUMN or form == Form.SQUARE: set_form(Form.LINE)
				if state != St.MOVE: goal = anchor
				state = St.HOLD if state != St.MOVE else state
				_run_plan(0.0)
		"keep":
			may_turn = false
		"think":
			may_turn = true
			facing_lock = 0.0
		"charge":
			if kind == Kind.ART:
				return
			var f: Unit = o.get("foe")
			if f == null or not f.active():
				f = battle.nearest_enemy(self, 300.0, o.get("at", anchor))
			if f:
				begin_charge(f)
		"line", "column", "square":
			if kind == Kind.ART or fighting or (kind == Kind.CAV and o.type == "square"):
				return
			var nf: Form = {line = Form.LINE, column = Form.COLUMN, square = Form.SQUARE}[o.type]
			if nf == Form.SQUARE:
				state = St.HOLD
				goal = anchor
			set_form(nf)
		"volley":
			volley(0.6)
		"hold":
			hold_fire = true
			fire_at.fill(0.0)
		"free":
			hold_fire = false
		"reserve":
			var t: Unit = o.to
			if t and t.active():
				var k := send_men_to(t)
				if k > 0:
					battle.say(side, "%d men move up to join the %s" % [k, t.uname], t)
		"ball", "canister":
			ammo = o.type
			hold_fire = false
			target = battle.pick_target(self)
		"freetarget":
			ammo = "auto"
			prefer = null
			aim_point = Vector2.INF
			hold_fire = false
		"target":
			aim_point = o.at
			prefer = o.get("foe")
			hold_fire = false
			target = battle.pick_target(self)   # no last salvo at the old one
			if prefer and gap(prefer) > Config.CANNON_RANGE:
				battle.say(side, "The %s is out of range. The guns wait for it" % prefer.uname, self)

## Skirmishers spread out, two and two, and close up again for everything else.
func _open_order(yes: bool) -> void:
	if open == yes:
		return
	open = yes
	if form == Form.LINE and state != St.MELEE:
		form_t = 0.0
		set_form(Form.LINE)

func begin_charge(f: Unit) -> void:
	if kind != Kind.CAV and form == Form.SQUARE:
		set_form(Form.LINE)
	foe = f
	state = St.CHARGE
	charge_t = 0.0
	battle.sfx.play("cheer", Terrain.v3(anchor, 2), 2.0)

func begin_flank(f: Unit) -> void:
	foe = f
	state = St.FLANK
	flank_t = 0.0
	_pick_side(f)

func _pick_side(f: Unit) -> void:
	var side_now := (anchor - f.anchor).dot(f.right())
	if absf(side_now) < 25.0:
		# straight in front: take the side with fewer enemies
		var l := 0
		for u: Unit in battle.units:
			if u.side == f.side and u != f and u.active() and battle.vision.sees(side, u) and u.anchor.distance_to(f.anchor) < 130.0:
				l += 1 if (u.anchor - f.anchor).dot(f.right()) > 0.0 else -1
		side_now = -float(l) if l != 0 else side_now
	flank_side = 1.0 if side_now >= 0.0 else -1.0

func volley(wait: float, between := 1.9) -> void:
	# ragged when the men are frightened
	var rag := 0.12 + (1.0 - clampf(morale / 80.0, 0.0, 1.0)) * 1.8
	for i in n:
		var rk := slot[i] % ranks
		if reload[i] <= 0.0 and rk < Config.RANKS_FIRING:
			fire_at[i] = wait + 0.7 + rk * between + randf() * rag * (1.3 - nerve[i])
	fire_phase = 2
	fire_t = -2.0

## One rank levels its muskets. Steady men fire together, nervous men raggedly.
func _rank_volley(rk: int) -> void:
	var rag := 0.10 + (1.0 - clampf(morale / 85.0, 0.0, 1.0)) * 1.6
	for i in n:
		if slot[i] % ranks == rk and reload[i] <= 0.0 and flee[i] == 0:
			fire_at[i] = 1.05 + randf() * rag * (1.3 - nerve[i])

func _rank_ready(rk: int) -> float:
	var all := 0
	var ok := 0
	for i in n:
		if slot[i] % ranks == rk:
			all += 1
			if reload[i] <= 0.0: ok += 1
	return float(ok) / maxf(all, 1.0)

## Fire by ranks: front fires and kneels, then the second rank fires over them.
func _fire_by_ranks(dt: float) -> void:
	fire_t += dt
	match fire_phase:
		0:
			if fire_t > 0.4 and (_rank_ready(0) > 0.85 or fire_t > 9.0):
				_rank_volley(0)
				fire_phase = 1
				fire_t = 0.0
		1:
			if fire_t > 2.0 and (_rank_ready(1) > 0.7 or fire_t > 6.0):
				_rank_volley(1)
				fire_phase = 2
				fire_t = 0.0
		2:
			if fire_t > 2.0:
				fire_phase = 0
				fire_t = 0.0

# ---------------------------------------------------------------- unit thinking

func dashing() -> bool:
	return state == St.SKIRMISH and sk_phase == 1

## Does this cavalry look as if it is about to hit someone? Skirmishers fool people here.
func menacing() -> bool:
	return state == St.CHARGE or state == St.FLANK or dashing() or ploughing()

## Riding into and through the ranks of an enemy at this moment?
func ploughing() -> bool:
	return state == St.BREAK and brk == 0

## How fast the whole unit is moving right now.
func pace() -> float:
	if state == St.CHARGE: return charge_speed()
	if state in [St.PURSUE, St.SKIRMISH, St.FLANK, St.GUARD, St.BREAK]: return drive.length()
	return top_speed() if state == St.MOVE else 0.0

## Gap in metres between the edges of two formations.
func gap(u: Unit) -> float:
	var d := u.anchor - anchor
	var l := Vector2(absf(d.dot(right())), absf(d.dot(face)))
	var e := absf(u.face.dot(right()))
	var uw := lerpf(u.half_w, u.half_d, e)
	var ud := lerpf(u.half_d, u.half_w, e)
	return Vector2(maxf(0, l.x - half_w - uw), maxf(0, l.y - half_d - ud)).length()

## Running, climbing and fighting wear men out, standing still brings them back.
func _tire(dt: float) -> void:
	var up := maxf(climb, 0.0)
	var r := 0.0
	if state == St.ROUT: effort = 1.0
	if state == St.MELEE: r = Config.TIRE_FIGHT
	elif state == St.HOLD or (state in [St.GUARD, St.SKIRMISH] and drive == Vector2.ZERO): r = -Config.REST
	else:
		r = (Config.TIRE_GALLOP if kind == Kind.CAV else Config.TIRE_RUN) * effort * (1.0 + up * Config.TIRE_CLIMB_RUN)
		if state == St.PURSUE: r *= _by_weight(Config.CHASE_TIRES)
		r += (Config.TIRE_MARCH + Config.TIRE_CLIMB * up) * (1.0 - effort)
	tired = clampf(tired + r * dt, 0.0, 1.0)
	effort = 0.0
	climb = 0.0
	going = 1.0

## The speed left on this ground in this direction. hard: 0 for a walk, 1 for a flat out run.
func _on_ground(sp: float, dir: Vector2, hard: float) -> float:
	var who := "horse" if kind == Kind.CAV else ("guns" if at_guns() else "foot")
	climb = Terrain.slope(anchor, dir)
	effort = clampf(hard, 0.0, 1.0)
	going = clampf(1.0 - climb * (Config.CLIMB[who] if climb > 0.0 else Config.DESCENT), Config.SLOWEST[who], Config.FASTEST)
	going *= 1.0 - Config.TIRED_SPEED * tired * effort
	return sp * going

func _think(dt: float) -> void:
	_tire(dt)
	recent = maxf(0.0, recent - recent * 0.22 * dt)
	under_fire += dt
	form_t += dt
	if reel > 0.0: _reel(dt)
	in_grove = Terrain.wooded(anchor)
	thick = 1.0
	if in_grove: thick = Config.GROVE_RIDE if kind == Kind.CAV else (Config.GROVE_GUNS if at_guns() else Config.GROVE_WALK)
	disobey = maxf(0.0, disobey - dt)
	loose_t = maxf(0.0, loose_t - dt)
	if officer_down > 0.0:
		officer_down -= dt
		if officer_down <= 0.0:
			officer_fig.visible = true
	if flag_down > 0.0:
		flag_down -= dt
		if flag_down <= 0.0:
			bearer = nearest_to_centre()
			battle.say(side, "%s: %s raises the flag again" % [uname, Names.soldier(side, ident[bearer])], self)
	for i in range(orders.size() - 1, -1, -1):
		orders[i].t -= dt
	while orders.size() > 0 and orders[0].t <= 0.0:
		var o: Dictionary = orders.pop_front().o
		_apply(o)
		if gone:
			return

	# --- morale
	var near: bool = battle.general_near(self)
	var gain := 0.0
	if near: gain += Config.GENERAL_REGEN
	if under_fire > 7.0: gain += 0.7
	gain += 0.15 * mini(battle.friends_near(self, 55.0), 2)
	if state == St.ROUT:
		gain = 0.0
		if battle.nearest_enemy_dist(self) > 75.0: gain = 2.2
		if near: gain += 5.0
		if battle.time < hounded or finished: gain = 0.0
	var cav: Unit = battle.cavalry_threat(self)
	if cav:
		gain -= 0.6 if form == Form.SQUARE else Config.CHARGE_FEAR
	if state == St.MELEE and foe:
		gain -= 1.0 + 2.0 * clampf(float(foe.n) / maxf(n, 1) - 0.8, 0.0, 1.5)
		if foe.kind == Kind.CAV and kind != Kind.CAV and form != Form.SQUARE:
			gain -= 1.2 * (1.0 if foe.heavy() else 1.0 - smoothstep(Config.WAVERING, Config.SHAKEN, morale))
	if flag_down > 0.0: gain -= 0.5
	if gain > 0.0: gain *= 1.0 - Config.TIRED_HEART * tired
	if not battle.led(side):
		# nobody at the head of the army: no comfort from rest or neighbours, and doubt creeps in
		gain = minf(gain, 0.0) - Config.LEADERLESS
	morale = clampf(morale + gain * dt, 0.0, maxf(morale_cap(), 20.0))

	if state == St.ROUT:
		if finished: _last_men(dt)
		elif morale > Config.RALLY_AT and n > mini(25, int(start_n * 0.35)) and broke_count < 3:
			state = St.HOLD
			goal = anchor
			face = Vector2(0, -1) if side == 0 else Vector2(0, 1)
			goal_face = face
			flee.fill(0)
			fire_at.fill(0.0)
			opp.fill(-1)
			redress()
			battle.say(side, "The %s has rallied!" % uname, self)
		return
	if morale < Config.ROUTING or n < (12 if kind == Kind.INF else 7) and not at_guns():
		rout()
		return

	# the most frightened men slip away first, and come back if things improve
	if morale < Config.WAVERING and state != St.MELEE:
		for k in 2:
			var i := randi() % n
			if nerve[i] < 0.45 and randf() < 0.35 and i != bearer:
				flee[i] = 1
	elif morale > 45.0:
		for k in 6:
			flee[randi() % n] = 0

	# --- choosing a target
	think_t -= dt
	if think_t <= 0.0:
		think_t = 0.5
		by_house = Terrain.house_near(anchor, 40.0)
		var old := target
		target = battle.pick_target(self)
		if state != St.MELEE:
			var other: Unit = target if target else foe
			edge = battle.height_edge(anchor, other.anchor) if other else 0.0
		if target and old == null and form == Form.LINE:
			first_volley = true
		_initiative()
		_look_around(0.5)
		at_general = target == null and kind == Kind.INF and battle.general_in_reach(self)
		if kind == Kind.ART:
			_crew(0.5)
			if at_guns(): _serve_guns()
		_seek_cover(0.5)
		_seek_high(0.5)
		if not battle.led(side): _own_mind(0.5)
		_run_plan(0.5)
	if target and not target.active() and not at_guns():
		target = null

	# --- closing ranks
	dress_t += dt
	if lost_since_dress > 0 and dress_t > 6.0 and state != St.MELEE and state != St.BREAK and reel <= 0.0 and (lost_since_dress > 7 or under_fire > 6.0) and not at_guns():
		redress()

	match state:
		St.MOVE: _march(dt)
		St.CHARGE: _charge(dt)
		St.MELEE: _melee(dt)
		St.FLANK: _flank(dt)
		St.GUARD: _guard(dt)
		St.SKIRMISH: _skirmish(dt)
		St.PURSUE: _pursue(dt)
		St.BREAK: _break(dt)
	if state in [St.HOLD, St.MOVE, St.GUARD, St.FLANK, St.SKIRMISH, St.PURSUE] or (state == St.BREAK and brk == 2):
		var hit: Unit = battle.touching_enemy(self, 1.5)
		# whoever is charging this unit strikes first, so that his charge counts
		if hit and not at_guns() and not (hit.state == St.CHARGE and hit.foe == self and hit.gap(self) >= 0.5):
			enter_melee(hit)

## The gunners stand by their guns until someone is on top of them. Then they take up muskets
## and fight like infantry, and go back to the guns when it is over.
func _crew(dt: float) -> void:
	var near := 1e9
	var who: Unit
	for e: Unit in battle.units:
		if e.side != side and e.active() and not e.at_guns() and battle.vision.sees(side, e):
			var d := gap(e) if not on_foot else minf(gap(e), maxf(0.0, e.anchor.distance_to(gun_anchor) - e.half_w * 0.5 - 10.0))
			if d < near:
				near = d
				who = e
	if not on_foot:
		if near < Config.GUNS_LOST_AT and state in [St.HOLD, St.MOVE]: _leave_guns(who)
		return
	if going_back:
		if near < Config.GUNS_LOST_AT:
			going_back = false
			state = St.HOLD
			goal = anchor
			goal_face = (who.anchor - anchor).normalized()
		elif state == St.HOLD:
			_man_guns()
		return
	gun_clear = gun_clear + dt if near > Config.GUNS_BACK_AT and state == St.HOLD else 0.0
	if gun_clear > 4.0:
		going_back = true
		goal = gun_anchor
		goal_face = gun_face
		state = St.MOVE
		battle.say(side, "The gunners go back to their guns", self)

func _leave_guns(e: Unit) -> void:
	on_foot = true
	going_back = false
	gun_clear = 0.0
	gun_anchor = anchor
	gun_face = face
	target = null
	lod = -1                       # muskets instead of rammers from the next picture on
	mat.set_shader_parameter("role", 0)
	for i in n: reload[i] = randf_range(0.0, 1.2)
	if e:
		# a short line right behind the guns, facing whoever comes
		face = (e.anchor - anchor).normalized()
		goal_face = face
		anchor = gun_anchor - face * 6.0
		goal = anchor
		state = St.HOLD
	set_form(Form.LINE)
	first_volley = true
	battle.say(side, "%s: the gunners leave the guns and take up muskets!" % uname, self)

func _man_guns() -> void:
	on_foot = false
	going_back = false
	anchor = gun_anchor
	face = gun_face
	goal = anchor
	goal_face = face
	target = null
	lod = -1
	mat.set_shader_parameter("role", 2)
	set_form(Form.BATTERY)
	setup_t = 4.0

## The place behind a fence this unit would use if it were sent here, or nothing.
func cover_for(at: Vector2, f: Vector2, there := form) -> Dictionary:
	if kind != Kind.INF or there in [Form.COLUMN, Form.SQUARE]:
		return {}
	var hw := size_in(there).x
	var spot := Terrain.cover_spot(at, f, hw, Config.COVER_REACH)
	return spot if not spot.is_empty() and battle.room_at(self, spot.at, spot.face, hw) else {}

## He stands where you sent him: now the formation you asked for. A front you drew counts like a Face order.
func _form_up() -> void:
	if goal == form_then.at:
		if form_then.drawn: facing_lock = battle.time + Config.FACING_LOCK
		if form_then.form >= 0 and form != form_then.form and not at_guns():
			set_form(form_then.form)
			if form == Form.SQUARE: clear_t = -1e9   # an ordered square stands until cavalry has come and gone
	form_then = {}

## An officer with an enemy in sight and a fence close by puts his men behind it.
func _seek_cover(dt: float) -> void:
	cover = Terrain.cover(anchor, face, half_w) if kind == Kind.INF and form == Form.LINE and state == St.HOLD else 0.0
	cover_cd -= dt
	if cover_cd > 0.0 or cover > 0.4 or kind != Kind.INF or form != Form.LINE or state != St.HOLD or officer_down > 0.0 or not may_turn or plan in ["flank", "vcharge"]:
		return
	cover_cd = 1.5
	var e: Unit = target if target else battle.nearest_enemy(self, 190.0, anchor)
	if e == null or gap(e) < 28.0 or (e.kind == Kind.CAV and e.menacing()):
		return
	var to := (e.anchor - anchor).normalized()
	var spot := cover_for(anchor, face)
	if spot.is_empty() or spot.face.dot(to) < 0.6 or (e.anchor - spot.at).dot(spot.face) < 26.0 + e.half_d:
		return
	cover_cd = 25.0
	goal = spot.at
	goal_face = spot.face
	own_turn = false
	to_cover = true
	state = St.MOVE
	battle.say(side, "%s takes the %s behind the %s" % [officer, uname, "wall" if spot.stone else "fence"], self)

## Middle height of the ground a line would stand on.
func _footing(at: Vector2) -> float:
	var r := right() * half_w * 0.7
	return (Terrain.at(at.x, at.y) + Terrain.at(at.x + r.x, at.y + r.y) + Terrain.at(at.x - r.x, at.y - r.y)) / 3.0

func _can_see_from(at: Vector2, e: Unit) -> bool:
	return Terrain.clear_view(Terrain.v3(at, 1.7), Terrain.v3(e.anchor, 1.5))

## An officer on his own moves his line a few steps to clearly higher ground, if no fence is near
## and the shooting has not started. Once only: he stays there until he has been somewhere else.
func _seek_high(dt: float) -> void:
	high_cd -= dt
	if high_cd > 0.0 or posted or cover > 0.4 or kind != Kind.INF or form != Form.LINE or state != St.HOLD or officer_down > 0.0 or not may_turn or plan in ["flank", "vcharge"]:
		return
	high_cd = 2.0
	if anchor.distance_to(high_at) < Config.HIGH_REACH * 2.0:
		return
	var e: Unit = target if target else battle.nearest_enemy(self, 190.0, anchor)
	if e == null or under_fire < 6.0 or gap(e) < 60.0 or (e.kind == Kind.CAV and e.menacing()) or not cover_for(anchor, face).is_empty():
		return
	var now := _footing(anchor)
	var best := 0.0
	var spot := anchor
	for k in 16:
		var at := anchor + face.rotated(k * PI / 4.0) * Config.HIGH_REACH * (1.0 if k < 8 else 0.5)
		var won := _footing(at) - now
		if won > Config.HIGH_WORTH and won > best + 0.15 and battle.room_at(self, at, face) and _can_see_from(at, e):
			best = won
			spot = at
	if best == 0.0:
		return
	_march_to(spot, face)
	on_high = true
	high_at = goal
	battle.say(side, "%s moves the %s to higher ground" % [officer, uname], self)

## Would an attacking line give up the high ground if it went on to its usual distance?
func _on_crest(e: Unit) -> bool:
	var ahead := anchor + (e.anchor - anchor).normalized() * Config.HIGH_REACH
	return Terrain.at(anchor.x, anchor.y) - Terrain.at(ahead.x, ahead.y) > Config.HIGH_WORTH and _can_see_from(anchor, e)

## Volley and charge: close in, fire both ranks at once, and go in with the bayonet through the smoke.
func _volley_charge(dt: float) -> void:
	salvo_t += dt
	var f := plan_foe
	match salvo:
		0:
			var dir := (f.anchor - anchor).normalized()
			if gap(f) <= Config.VOLLEY_CHARGE + 1.0 and dir.dot(face) > 0.85:
				state = St.HOLD
				goal = anchor
				goal_face = face
				salvo = 1
				salvo_t = 0.0
			elif plan_t <= 0.0 or state != St.MOVE:
				plan_t = 1.5
				_march_to(f.anchor - dir * (Config.VOLLEY_CHARGE - 1.0 + f.half_d + half_d), dir)
		1:
			# let them dress their ranks, and those who are still loading get a few seconds to finish
			if gap(f) > Config.VOLLEY_CHARGE + 25.0:
				salvo = 0
			elif salvo_t > 0.9 and ((_rank_ready(0) > 0.75 and _rank_ready(1) > 0.75) or salvo_t > 7.0):
				battle.say(side, "%s: one volley, then the bayonet!" % uname, self)
				# both ranks level together and fire on one word. Frightened men are a little ragged
				var rag := 0.15 + (1.0 - clampf(morale / 85.0, 0.0, 1.0)) * 0.6
				for i in n:
					fire_at[i] = 1.0 + randf() * rag * (1.3 - nerve[i]) if reload[i] <= 0.0 and flee[i] == 0 and slot[i] % ranks < Config.RANKS_FIRING else 0.0
				salvo = 2
				salvo_t = 0.0

## The volley itself, followed every moment: when the last musket has gone off they charge. Nobody reloads.
func _salvo(dt: float) -> void:
	var f := plan_foe
	if state != St.HOLD or plan != "vcharge" or f == null or not f.active():
		salvo = 0
		return
	salvo_t += dt
	target = f
	var left := 0
	for i in n:
		if fire_at[i] > 0.0: left += 1
	if left > 0 and salvo_t < 2.2: return
	fire_at.fill(0.0)
	plan = "hold"
	salvo = 0
	# a whole company firing in his face: he loses heart, and his own next volley too
	f.morale -= Config.VOLLEY_SHOCK
	if f.state == St.HOLD:
		f.fire_at.fill(0.0)
		f.fire_phase = 2
		f.fire_t = -2.5
	begin_charge(f)

## The officer keeps an eye on the field. If something worse than the enemy in front
## of him turns up, he wheels his men to face it.
func _serve_guns() -> void:
	lane_blocked = target != null and not battle.lane_clear(self, anchor, target.anchor)
	if prefer == null:
		return
	if not battle.vision.sees(side, prefer):
		# wait a while for him to show himself again
		if battle.time - float(battle.vision.last_seen(side, prefer).get("t", -99.0)) > Config.GUNS_WAIT:
			battle.say(side, "The guns have lost sight of the %s and pick their own targets again" % prefer.uname, self)
			prefer = null
	elif not prefer.active():
		battle.say(side, "The %s is finished. The guns pick their own targets again" % prefer.uname, self)
		prefer = null
	elif state == St.HOLD and gap(prefer) < Config.CANNON_RANGE and (prefer.anchor - anchor).normalized().dot(face) < 0.8:
		# swing the battery round to keep him in front of the guns
		goal = anchor
		goal_face = (prefer.anchor - anchor).normalized()
		state = St.MOVE

func _look_around(dt: float) -> void:
	var a: Dictionary = battle.assess(self)
	watch = a.who
	# shooting it out with someone: such a line can't dance about
	var pinned := target != null and (under_fire < 6.0 or gap(target) < 72.0)
	if kind == Kind.INF and (guard or open or not pinned or form == Form.SQUARE):
		_guard_square(dt)
	if watch == null or state != St.HOLD or prefer != null or form == Form.SQUARE or officer_down > 0.0 or a.score < 12.0:
		notice = 0.0
		return
	if (not may_turn or battle.time < facing_lock) and battle.led(side):
		notice = 0.0
		return
	# weigh every way he could face, not just the scariest enemy
	var now: float = battle.risk(self, a.list, face)
	var best := face
	var least := now
	var tries: Array[Vector2] = []
	var mid := Vector2.ZERO
	for e: Array in a.list:
		tries.append(e[0])
		mid += e[0] * e[1]
	if mid.length() > 0.1: tries.append(mid.normalized())
	var open_now: int = battle.open_flanks(self, face)
	for f in tries:
		# whatever else, a turn must not show his flank to one more enemy
		if battle.open_flanks(self, f) > open_now:
			continue
		# never turn the muskets away from the enemy he is fighting
		if pinned and f.dot((target.anchor - anchor).normalized()) < 0.72:
			continue
		var r: float = battle.risk(self, a.list, f)
		if r < least:
			least = r
			best = f
	var off_by := absf(face.angle_to(best))
	if off_by < 0.2 or now - least < maxf(7.0, now * Config.TURN_GAIN):
		notice = 0.0
		return
	if cover > 0.4 and off_by < 0.6:
		notice = 0.0   # not worth leaving the fence for
		return
	notice += dt
	var need: float = Config.OFFICER_NOTICE[personality]
	if pinned: need += 2.0
	if morale < Config.SHAKEN: need += 1.5
	if notice < need:
		return
	notice = 0.0
	goal = anchor
	goal_face = best
	own_turn = true
	state = St.MOVE
	if off_by > 0.6:
		battle.say(side, "%s turns the %s to cover its flank" % [officer, uname], self)

## Counter-flank for infantry: permission to form square without waiting for a flag.
func _guard_square(dt: float) -> void:
	if state != St.HOLD and state != St.MOVE:
		return
	var c: Unit = battle.cavalry_coming(self, 120.0)
	if c:
		clear_t = 0.0
		if form != Form.SQUARE:
			# without orders for it he needs time to see them and make up his mind, and shaken men won't manage it
			if not guard:
				if morale < Config.SHAKEN: return
				alarm += dt
				var seen: bool = (c.anchor - anchor).normalized().dot(face) > 0.3
				if alarm < Config.OFFICER_NOTICE[personality] + (1.0 if seen else 4.0): return
			alarm = 0.0
			battle.say(side, "%s sees the cavalry and forms square!" % officer, self)
			state = St.HOLD
			goal = anchor
			goal_face = face
			set_form(Form.SQUARE)
	elif form != Form.SQUARE:
		alarm = 0.0
	else:
		clear_t += dt
		if clear_t > 7.0:
			set_form(Form.LINE)

func _ride_to(p: Vector2, sp: float, dt: float) -> float:
	var d := p - anchor
	var l := d.length()
	if l < 1.0:
		drive = Vector2.ZERO
		return l
	sp *= thick
	if _turn(d / l, dt, sp * 2.0) > 0.7: sp *= 0.4
	sp = _on_ground(sp, d / l, 1.0 if sp > Config.CAV_TROT * 1.7 else 0.0)
	drive = d / l * minf(sp, l / dt)
	anchor += drive * dt
	return l

## Swing wide around the enemy's side, then charge in from there.
func _flank(dt: float) -> void:
	flank_t += dt
	if foe == null or not foe.active():
		if _give_chase(foe): return
		foe = null
		drive = Vector2.ZERO
		_settle()
		return
	if not battle.vision.sees(side, foe):
		if _hunt(foe): _ride_to(hunt_at, Config.CAV_TROT * 1.5, dt)
		return
	var rel := anchor - foe.anchor
	var ahead := rel.dot(foe.face)
	var out := rel.dot(foe.right()) * flank_side
	var wide := foe.half_w + Config.FLANK_WIDTH
	var r := foe.right() * flank_side
	# close to his side or rear already? then go
	if rel.normalized().dot(foe.face) < 0.2 and gap(foe) < 62.0:
		battle.say(side, "%s has found the flank of the enemy %s!" % [uname, foe.uname], self)
		begin_charge(foe)
		return
	if flank_t > 85.0:
		battle.say(side, "%s could not get around the enemy" % uname, self)
		foe = null
		drive = Vector2.ZERO
		_settle()
		return
	var p := foe.anchor + r * wide - foe.face * 14.0
	if ahead > 20.0 and out < wide * 0.8:
		p = foe.anchor + r * (wide + 25.0) + foe.face * minf(ahead, 70.0)
	_ride_to(p.clamp(Vector2(-360, -310), Vector2(360, 310)), Config.CAV_TROT * 1.5, dt)

## Counter-flank for cavalry: stay beside the infantry and ride down enemy cavalry that comes round.
func _guard(dt: float) -> void:
	drive = Vector2.ZERO
	var prey: Unit
	var ward: Unit
	var best := 1e9
	for e: Unit in battle.units:
		if e.side == side or e.kind != Kind.CAV or not e.active() or not battle.vision.sees(side, e):
			continue
		for f: Unit in battle.units:
			if f.side == side and f.kind != Kind.CAV and f.active() and not f.is_reserve:
				var s := f.anchor.distance_to(e.anchor) + f.anchor.distance_to(anchor) * 0.6
				if e.foe == f: s -= 120.0
				if s < best:
					best = s
					prey = e
					ward = f
	if prey == null:
		return
	watch = prey
	var d := prey.anchor.distance_to(anchor)
	if ((prey.menacing() or prey.state == St.PURSUE) and d < Config.GUARD_REACH) or d < 70.0:
		battle.say(side, "%s rides out to stop the enemy cavalry!" % uname, self)
		begin_charge(prey)
		return
	var sg := signf((prey.anchor - ward.anchor).dot(ward.right()))
	var post := ward.anchor + ward.right() * (sg if sg != 0.0 else 1.0) * (ward.half_w + half_w + 8.0) - ward.face * 12.0
	if post.distance_to(anchor) > 14.0:
		_ride_to(post, Config.CAV_TROT * 1.3, dt)
	else:
		_turn((prey.anchor - anchor).normalized(), dt, Config.CAV_TROT)

func begin_skirmish(f: Unit) -> void:
	foe = f
	state = St.SKIRMISH
	sk_phase = 0
	sk_t = 0.0

## Hover out of reach, dash in when the enemy is busy loading, fire the pistols, get out, reload.
## With empty pistols they still dash in and turn away, to frighten infantry into squares.
func _skirmish(dt: float) -> void:
	sk_t += dt
	drive = Vector2.ZERO
	if foe == null or not foe.active():
		foe = battle.nearest_enemy(self, 330.0, anchor)
		if foe == null:
			_settle()
			return
	if morale < Config.WAVERING + 4.0:
		battle.say(side, "%s has had enough and pulls back" % uname, self)
		foe = null
		_apply({type = "back"})
		return
	if sk_phase != 3 and not battle.vision.sees(side, foe):
		sk_phase = 0
		if _hunt(foe): _ride_to(hunt_at, Config.CAV_TROT * 1.5, dt)
		return
	var g := gap(foe)
	var to := (foe.anchor - anchor).normalized()
	# real cavalry coming for them: no more games
	var danger: Unit = battle.nearest_enemy(self, 60.0, anchor)
	if danger and danger.kind == Kind.CAV and danger.state == St.CHARGE and danger.foe == self and sk_phase != 3:
		sk_phase = 3
		sk_t = 0.0
	match sk_phase:
		0:
			if g > Config.SKIRMISH_NEAR + 22.0:
				_ride_to(foe.anchor, Config.CAV_TROT * 1.5, dt)
			elif g < Config.SKIRMISH_NEAR - 25.0 and sk_t < 10.0:
				_ride_to(anchor - to * 30.0, Config.CAV_TROT * 1.3, dt)
			else:
				_turn(to, dt, Config.CAV_TROT)
				var ready := _loaded()
				# the moment to go is just after they have fired
				var chance := foe.kind != Kind.INF or foe.form == Form.SQUARE or foe.target != null or foe._rank_ready(0) < 0.5
				if ready > 0.8 and _lined_up() and (chance or sk_t > 20.0):
					feint = false
					_dash()
				elif sk_t > 5.0 and ready < 0.5 and _lined_up() and foe.kind == Kind.INF and foe.form != Form.SQUARE and foe._rank_ready(0) < 0.5 and randf() < 0.3 * dt:
					feint = true
					_dash()
		1:
			_ride_to(foe.anchor, charge_speed(), dt)
			if g < (65.0 if feint else Config.PISTOL_RANGE):
				sk_phase = 3 if feint else 2
				sk_t = 0.0
				if not feint:
					for i in n: fire_at[i] = 0.05 + randf() * 0.55
			elif sk_t > 22.0:
				sk_phase = 3
				sk_t = 0.0
		2:
			_ride_to(foe.anchor, Config.CAV_TROT * 0.5, dt)
			if sk_t > 0.7:
				sk_phase = 3
				sk_t = 0.0
		3:
			var out := anchor - to * 60.0
			_ride_to(out.clamp(Vector2(-355, -305), Vector2(355, 305)), charge_speed() * 0.95, dt)
			if g > Config.SKIRMISH_NEAR or sk_t > 18.0:
				sk_phase = 0
				sk_t = 0.0

func _dash() -> void:
	sk_phase = 1
	sk_t = 0.0
	battle.sfx.play("cheer", Terrain.v3(anchor, 2), -4.0)

## Most riders back in their places?
func _lined_up() -> bool:
	var c := 0
	for i in n:
		if pos[i].distance_squared_to(to_world(off[slot[i]])) < 5.0: c += 1
	return c > n * 0.8

func _loaded() -> float:
	var c := 0
	for i in n:
		if reload[i] <= 0.0: c += 1
	return float(c) / maxf(n, 1)

## Infantry carrying out "attack" or "flank": the captain works out the details himself.
func _run_plan(dt: float) -> void:
	if open and plan != "skirmish" and state == St.HOLD: _open_order(false)
	if kind != Kind.INF or plan == "hold" or plan == "" or state in [St.MELEE, St.CHARGE, St.ROUT] or form == Form.SQUARE or (officer_down > 0.0 and plan != "vcharge") or reel > 0.0:
		return
	plan_t -= dt
	if salvo == 2: return   # see _salvo
	if plan == "vcharge" and (plan_foe == null or not plan_foe.active()):
		# the one they were sent against is finished: the next one close by gets it instead
		plan_foe = battle.nearest_enemy(self, 80.0, anchor)
		salvo = 0
		plan_t = 0.0
	if plan_foe == null or not plan_foe.active():
		plan_foe = battle.nearest_enemy(self, 230.0, anchor) if plan != "vcharge" else null
		if plan != "skirmish": plan = "attack"
		if plan_foe == null:
			plan = "hold"
			battle.say(side, "The %s sees no enemy left to attack" % uname, self)
			return
	if morale < Config.WAVERING + 5.0 and salvo == 0:
		plan = "hold"
		state = St.HOLD
		goal = anchor
		goal_face = face
		battle.say(side, "%s halts the attack. His men have had enough" % officer, self)
		return
	if plan == "skirmish" and not battle.vision.sees(side, plan_foe):
		var other: Unit = battle.nearest_enemy(self, 200.0, anchor)
		if other: plan_foe = other
	if not battle.vision.sees(side, plan_foe) and salvo == 0:   # so close, smoke hides nobody
		_plan_hunt()
		return
	if plan == "vcharge":
		_volley_charge(dt)
		return
	if to_cover and state == St.MOVE:
		return
	if plan == "skirmish":
		_plan_skirmish()
		return
	var g := gap(plan_foe)
	# an enemy that is falling apart gets the bayonet
	var near: Unit = target if target else plan_foe
	if gap(near) < 55.0 and near.kind != Kind.CAV and morale > 50.0 and state == St.HOLD and (near.morale < Config.WAVERING or near.n < n * 0.5 or near.kind == Kind.ART):
		battle.say(side, "%s sees them waver and orders the charge!" % officer, self)
		begin_charge(near)
		return
	# someone nearer blocks the way: fight him first
	if target and target != plan_foe and gap(target) < stand_off() + 12.0:
		if state == St.MOVE and not own_turn and plan == "attack":
			state = St.HOLD
			goal = anchor
			goal_face = face
			first_volley = true
		return
	if plan == "flank":
		_plan_flank()
		return
	if g <= stand_off() + (25.0 if cover > 0.4 or on_high else 10.0):
		var crest := state == St.MOVE and g <= stand_off() + Config.CREST_HALT and _on_crest(plan_foe)
		if state == St.MOVE and not own_turn and (g <= stand_off() + 2.0 or crest) and (plan_foe.anchor - anchor).normalized().dot(face) > 0.8:
			state = St.HOLD
			goal = anchor
			goal_face = face
			first_volley = true
			on_high = crest
		if state == St.MOVE or (plan_foe.anchor - anchor).normalized().dot(face) > 0.45:
			return
	if plan_t > 0.0 and state == St.MOVE:
		return
	plan_t = 2.5
	var dir := (plan_foe.anchor - anchor).normalized()
	# keep a common front with the companies on either side
	var front := dir
	for u: Unit in battle.units:
		if u != self and u.side == side and u.kind == Kind.INF and u.active() and not u.is_reserve and u.anchor.distance_to(anchor) < 75.0:
			var gf := u.goal_face if u.state == St.MOVE else u.face
			if gf.dot(dir) > 0.7: front += gf * 0.7
	dir = front.normalized()
	_march_to(_lane(plan_foe.anchor - dir * (stand_off() + plan_foe.half_d), dir), dir)

## Light infantry in open order: stay where your muskets reach him and his don't reach you.
## When he comes on, run back a little, turn round and shoot again.
func _plan_skirmish() -> void:
	_open_order(true)
	var near: Unit
	var g := 1e9
	for e: Unit in battle.units:
		if e.side != side and e.active() and e.kind != Kind.CAV and battle.vision.sees(side, e):
			var d := gap(e)
			if d < g:
				g = d
				near = e
	if near == null:
		return
	var to := (near.anchor - anchor).normalized()
	var way := (goal - anchor).dot(to) if state == St.MOVE and not own_turn else 0.0
	if g < Config.LIGHT_GIVE:
		if way < -3.0: return
		var back := (anchor - to * Config.LIGHT_STEP).clamp(Vector2(-350, -300), Vector2(350, 300))
		if back.distance_to(anchor) > 12.0:
			_march_to(back, to)
			return
	if way > 0.0 and g <= Config.LIGHT_STAND and to.dot(face) > 0.8:
		state = St.HOLD
		goal = anchor
		goal_face = face
	elif g > Config.LIGHT_FOLLOW and plan_foe.kind != Kind.CAV and (state == St.HOLD or plan_t <= 0.0):
		plan_t = 2.5
		var dir := (plan_foe.anchor - anchor).normalized()
		_march_to(plan_foe.anchor - dir * (Config.LIGHT_STAND - 2.0 + plan_foe.half_d), dir)

func _march_to(at: Vector2, f: Vector2) -> void:
	goal = at.clamp(Vector2(-350, -300), Vector2(350, 300))
	goal_face = f
	own_turn = false
	to_cover = false
	on_high = false
	state = St.MOVE

## Find a place in the line that no neighbour has taken.
func _lane(at: Vector2, f: Vector2) -> Vector2:
	var r := Vector2(-f.y, f.x)
	for k in 3:
		for u: Unit in battle.units:
			if u == self or u.side != side or not u.active() or u.is_reserve or u.kind == Kind.CAV:
				continue
			var d := at - u.goal
			var room := half_w + u.half_w + 5.0
			if absf(d.dot(f)) < 22.0 and absf(d.dot(r)) < room:
				var s := signf((anchor - u.anchor).dot(r))
				at += r * ((s if s != 0.0 else 1.0) * room - d.dot(r))
	return at

## Infantry marching round the enemy's side to fire into it.
func _plan_flank() -> void:
	var f := plan_foe
	var r := f.right() * flank_side
	var rel := anchor - f.anchor
	var spot := f.anchor + r * (f.half_w + 38.0) - f.face * 4.0
	if anchor.distance_to(spot) < 9.0 or (rel.normalized().dot(f.face) < 0.25 and gap(f) < 48.0):
		plan = "attack"
		plan_t = 6.0
		battle.say(side, "The %s is on the enemy's flank!" % uname, self)
		_march_to(anchor, (f.anchor - anchor).normalized())
		return
	if plan_t > 0.0 and state == St.MOVE:
		return
	plan_t = 2.0
	if rel.dot(f.face) > 30.0 and rel.dot(r) < f.half_w + 30.0:
		_march_to(f.anchor + r * (f.half_w + 62.0) + f.face * minf(rel.dot(f.face), 75.0), -r)
	else:
		_march_to(spot, -r)

## Nobody commands the army. Each officer does what his eyes and his character tell him.
func _own_mind(dt: float) -> void:
	mind_t -= dt
	if mind_t > 0.0 or reel > 0.0 or state in [St.MELEE, St.CHARGE, St.ROUT, St.PURSUE, St.BREAK] or officer_down > 0.0 or form == Form.SQUARE:
		return
	mind_t = randf_range(4.0, 8.0) * (1.3 if personality == "cautious" else 1.0)
	if kind == Kind.CAV and _mind_chase(): return
	var e: Unit = battle.nearest_enemy(self, 350.0, anchor)
	if e == null and kind == Kind.INF and not is_reserve and state == St.HOLD and personality != "cautious" and morale > 50.0 and randf() < 0.4:
		_decided("marches his men forward to look for the enemy")
		var to_them: Vector2 = (battle.vision.guess(side, anchor) - anchor).limit_length(60.0)
		if to_them.length() > 20.0: _apply({type = "goto", at = anchor + to_them, face = to_them.normalized()})
		return
	if e == null or kind == Kind.ART:
		return
	var g := gap(e)
	var to := (e.anchor - anchor).normalized()
	if is_reserve:
		var weak: Unit
		for f: Unit in battle.units:
			if f.side == side and f.kind == Kind.INF and not f.is_reserve and f.active() and f.n < f.start_n * 0.75 and f.anchor.distance_to(anchor) < 170.0 and (weak == null or f.n < weak.n):
				weak = f
		if weak:
			_decided("leads his men up to join the %s" % weak.uname)
			_apply({type = "reserve", to = weak})
		return
	if kind == Kind.CAV:
		if state in [St.FLANK, St.SKIRMISH] or (state == St.GUARD and randf() < 0.7):
			return
		if morale < 45.0:
			_decided("pulls his riders back")
			_apply({type = "back"})
		elif personality == "reckless" or (e.target != null and personality == "steady"):
			_decided("goes for the flank of the enemy %s" % e.uname)
			_apply({type = "flank", foe = e})
		elif personality == "steady":
			_decided("sends his riders out to skirmish")
			_apply({type = "skirmish", foe = e})
		elif state != St.GUARD:
			_decided("stays close to guard the infantry")
			_apply({type = "counter"})
		return
	if state != St.HOLD:
		return
	if morale < 40.0 and personality != "reckless" and g < 95.0:
		_decided("pulls his men back")
		_apply({type = "back"})
	elif g < 45.0 and personality != "cautious" and morale > (50.0 if personality == "reckless" else 60.0) and (e.morale < Config.WAVERING or e.n < n * 0.55 or (personality == "reckless" and randf() < 0.35)):
		_decided("orders the charge!")
		_apply({type = "charge", foe = e})
	elif plan in ["attack", "flank", "skirmish"]:
		return
	elif g > 80.0 and morale > 50.0 and (personality == "reckless" or (personality == "steady" and randf() < 0.5)):
		_decided("sends his men out to skirmish" if skirmisher() else "marches his men towards the enemy")
		_apply({type = "skirmish" if skirmisher() else "attack", foe = e})

func _decided(what: String) -> void:
	battle.say(side, "%s (%s) %s" % [officer, uname, what], self)

## Where to look for an enemy who is out of sight: the place he was last seen, or else his army's side
## of the field. False when the unit is there and finds nobody. It then stops and reports.
func _hunt(f: Unit) -> bool:
	var k: Dictionary = battle.vision.last_seen(side, f)
	if f != hunt_foe:
		hunt_foe = f
		hunt_at = battle.vision.guess(side, anchor)
		hunt_goal = Vector2.INF
	if not k.is_empty(): hunt_at = k.at
	var there := state == St.HOLD and hunt_goal != Vector2.INF and goal == hunt_goal
	if not there and anchor.distance_to(hunt_at) > Config.SEARCH_NEAR:
		return true
	battle.say(side, "The %s reaches the place and finds no enemy there" % uname, self)
	battle.vision.forget(side, f)
	hunt_foe = null
	foe = null
	plan_foe = null
	plan = "hold"
	salvo = 0
	drive = Vector2.ZERO
	_settle()
	return false

## Infantry whose enemy has disappeared marches to where he was, unless someone else turns up on the way.
func _plan_hunt() -> void:
	salvo = 0
	if target and gap(target) < stand_off() + 12.0:
		if state == St.MOVE and not own_turn:
			state = St.HOLD
			goal = anchor
			goal_face = face
			first_volley = true
		return
	if not _hunt(plan_foe) or (state == St.MOVE and (plan_t > 0.0 or to_cover)):
		return
	plan_t = 2.5
	var dir := (hunt_at - anchor).normalized()
	_march_to(_lane(hunt_at, dir), dir)
	hunt_goal = goal

## After a fight or a missed chance: back to guarding, or just stand.
func _settle() -> void:
	goal = anchor
	goal_face = face
	state = St.GUARD if guard and kind == Kind.CAV and morale > Config.WAVERING else St.HOLD

# ---------------------------------------------------------------- riding down men who run

## How keen this side is on it. On Easy the enemy lets many of your men go.
func _keen() -> float:
	return Config.ENEMY_CHASES[Config.level] if side == 1 else 1.0

## An order that reaches riders in full pursuit takes a while to get through. True: not yet.
func _late(o: Dictionary) -> bool:
	if state != St.PURSUE or o.type in SIDE_ORDERS:
		return false
	if o.has("late"):
		_end_chase()
		return false
	var again := o.duplicate()
	again.late = true
	orders.append({o = again, t = _by_weight(Config.CHASE_OBEYS)})
	return true

## Charge or Flank against a unit that is already running: ride it down. True if that is the order.
func _sent_after(o: Dictionary) -> bool:
	if kind != Kind.CAV or not o.type in ["charge", "flank", "attack"]:
		return false
	var f: Unit = o.get("foe")
	if f == null or not f.fleeing() or not battle.vision.sees(side, f):
		return false
	if disobey > 0.0:
		orders.append({o = o, t = disobey})
		return true
	plan = "hold"
	guard = false
	leash = false
	begin_pursuit(f)
	return true

## The unit he was fighting has broken, f may be null. Does he go after it, or for somebody else?
func _give_chase(f: Unit) -> bool:
	if kind != Kind.CAV or leash or guard or f == null or not f.fleeing() or not battle.vision.sees(side, f):
		return false
	if morale < Config.WAVERING or tired > Config.CHASE_SPENT * 0.9 or battle.touching_enemy(self, 6.0) != null:
		return false
	if heavy():
		var next := _next_foe()
		if next:
			battle.say(side, "%s goes straight on into the enemy %s!" % [uname, next.uname], self)
			begin_charge(next)
			return true
	if gap(f) > _by_weight(Config.CHASE_START) or randf() > _keen() or _wall_ahead((f.anchor - anchor).normalized()) != null:
		return false
	begin_pursuit(f)
	return true

func begin_pursuit(f: Unit) -> void:
	foe = f
	state = St.PURSUE
	loose = false
	chase_t = 0.0
	chase_look = 0.0
	disobey = 0.0
	drive = Vector2.ZERO
	opp.fill(-1)
	fire_at.fill(0.0)
	battle.sfx.play("cheer", Terrain.v3(anchor, 2), 2.0)
	battle.say(side, "%s rides after the fleeing %s!" % [uname, f.uname], self)

## A shaken or half turned formation close ahead, for heavy cavalry that has just broken another.
func _next_foe() -> Unit:
	var best: Unit
	var bd := Config.CHASE_NEXT
	for e: Unit in battle.units:
		if e.side == side or not e.active() or e.form == Form.SQUARE or not battle.vision.sees(side, e):
			continue
		var to := (e.anchor - anchor).normalized()
		var ripe := e.morale < Config.SHAKEN or e.state == St.MELEE or -to.dot(e.face) < 0.3
		var d := gap(e)
		if ripe and d < bd and to.dot(face) > 0.3:
			bd = d
			best = e
	return best

## Steady enemies in good order ahead of loose riders, or cavalry coming straight at them.
func _wall_ahead(dir: Vector2) -> Unit:
	for e: Unit in battle.units:
		if e.side == side or not e.active() or not battle.vision.sees(side, e):
			continue
		var g := gap(e)
		if g > Config.CHASE_STOP:
			continue
		var near := g < Config.CHASE_STOP * 0.7
		if e.kind == Kind.CAV:
			# riders who look at their prey notice other horsemen late
			if near and e.menacing() and e.foe == self: return e
		elif e.morale > Config.SHAKEN and e.state != St.MELEE and (near or (e.anchor - anchor).dot(dir) > g * 0.25 or (e.anchor - anchor).normalized().dot(drive) > 1.0):
			return e
	return null

func _pursue(dt: float) -> void:
	chase_t += dt
	loose_t = _by_weight(Config.CHASE_REFORM)
	if foe and foe.active():
		# they have rallied before he got there
		var f := foe
		if gap(f) < 40.0: begin_charge(f)
		else: _end_chase()
		return
	if foe == null or not foe.fleeing():
		foe = _more_runners()
		if foe == null:
			_end_chase()
			return
	var d := foe.anchor - anchor
	var dir := d.normalized() if d.length() > 6.0 else face
	if not loose:
		_ride_to(foe.anchor, _by_weight(Config.CHASE_SPEED) if d.length() < 120.0 else Config.CAV_TROT * 1.5, dt)
		if d.length() < 24.0:
			loose = true
			chase_from = anchor
			chase_t = 0.0
		elif chase_t > 60.0:
			_end_chase()
			return
	else:
		_on_ground(1.0, dir, 1.0)
		face = face.slerp(dir, minf(1.0, dt * 2.0)).normalized()
		foe.hounded = battle.time + Config.CHASE_HOUNDED
		if foe.n < foe.start_n * Config.CHASE_FINISHED:
			foe.cut_to_pieces()
			return
		var far := anchor.distance_to(chase_from)
		if far > _by_weight(Config.CHASE_REACH) * _keen() or chase_t > _by_weight(Config.CHASE_TIME) or tired > Config.CHASE_SPENT:
			battle.say(side, "%s breaks off the pursuit and forms up again" % uname, self)
			_end_chase()
			return
	chase_look -= dt
	if chase_look > 0.0:
		return
	chase_look = 0.4
	if absf(anchor.x) > Config.CHASE_EDGE.x or absf(anchor.y) > Config.CHASE_EDGE.y:
		_end_chase()
	elif not battle.vision.sees(side, foe):
		battle.say(side, "%s has lost sight of the runners" % uname, self)
		_end_chase()
	else:
		var wall := _wall_ahead(dir)
		if wall:
			battle.say(side, "%s pulls up before the enemy %s" % [uname, wall.uname], self)
			_end_chase(wall)

## Light cavalry that has finished one unit takes the next one if it runs close by.
func _more_runners() -> Unit:
	if not heavy() and loose:
		for e: Unit in battle.units:
			if e.side != side and e.fleeing() and battle.vision.sees(side, e) and e.anchor.distance_to(anchor) < 60.0:
				return e
	return null

## Sound the recall: ranks closed again where they are, or out of musket shot of whoever stopped them.
func _end_chase(wall: Unit = null) -> void:
	foe = null
	loose = false
	drive = Vector2.ZERO
	opp.fill(-1)
	loose_t = _by_weight(Config.CHASE_REFORM)
	for q: Dictionary in orders: q.t = minf(q.t, 0.5)
	if wall: face = (wall.anchor - anchor).normalized()
	_settle()
	redress()
	if wall and wall.kind != Kind.CAV:
		goal = (anchor - face * 75.0).clamp(-Config.CHASE_EDGE, Config.CHASE_EDGE)
		state = St.MOVE

## One rider among the runners: pick a man, cut at him in passing, ride on to the next.
func _ride_down(i: int, p: Vector2, v: Vector2, dt: float) -> Vector2:
	var on := foe.n
	var o := opp[i]
	if o >= on or (o >= 0 and foe.fire_at[o] > 0.0): o = -1
	var bd := p.distance_squared_to(foe.pos[o]) if o >= 0 else 1e9
	for k in 4:
		var c := randi() % on
		var to := foe.pos[c] - p
		var dd := to.length_squared() * (1.0 if to.dot(v) > 0.0 else 2.0) * (1.0 if to.dot(face) > 0.0 else 2.5)
		if dd < bd and foe.fire_at[c] <= 0.0:
			bd = dd
			o = c
	opp[i] = o
	var sp := _by_weight(Config.CHASE_SPEED) * going * thick * (0.9 + 0.2 * skill[i])
	var aim := anchor + face * 12.0 - p
	if o >= 0:
		var q := foe.pos[o]
		var d := p.distance_to(q)
		if d < 2.8 and randf() < dt * _by_weight(Config.CHASE_SWING):
			_cut(i, o, p)
			opp[i] = -1
			return v
		# beside him he only goes a little faster than the man runs
		if p.distance_to(anchor) < _by_weight(Config.CHASE_SPREAD) or d < 8.0: aim = q + foe.vel[o] * 0.3 - p
		if d < 7.0: sp = minf(sp, foe.vel[o].length() + 3.0)
	if v.length_squared() < 1.0:
		return aim.normalized() * sp
	# horses turn in a curve
	return v.normalized().rotated(clampf(v.angle_to(aim), -dt * 5.0, dt * 5.0)) * sp

func _cut(i: int, o: int, p: Vector2) -> void:
	var c := _by_weight(Config.CHASE_KILL) * skill[i] * Config.skill(side) * (1.0 - Config.TIRED_BLOW * tired)
	if foe.kind == Kind.CAV: c *= 0.5
	if randf() < c:
		foe.kill(o, p)
		kills[i] += 1
		kills_total += 1
	elif foe.kind != Kind.CAV and randf() < Config.CHASE_FLAT:
		foe.fire_at[o] = randf_range(4.0, 9.0)
	elif randf() < Config.CHASE_SCATTER:
		foe.opp[o] = -2 if randf() < 0.5 else -3

## So few are left that nobody will form them up again. They run in all directions and leave the battle.
func cut_to_pieces() -> void:
	if finished: return
	finished = true
	finished_t = 0.0
	battle.on_finished(self)

func _last_men(dt: float) -> void:
	finished_t += dt
	if finished_t > Config.CHASE_LAST:
		gone = true
		visible = false

## Struck while the riders are scattered: they have no weight and little heart to meet it.
func _caught_loose(by: Unit) -> void:
	if loose_t <= 0.0 or kind != Kind.CAV:
		return
	loose_t = 0.0
	loose = false
	if by.kind == Kind.CAV and by.state == St.CHARGE:
		morale -= Config.CHASE_CAUGHT
		tired = minf(1.0, tired + 0.15)
		battle.say(side, "%s is caught in loose order!" % uname, self)

## Nobody commands: hussars go for runners by themselves, and tired riders rest.
func _mind_chase() -> bool:
	if state == St.FLANK:
		return false
	if tired > Config.GENERAL_SPENT:
		var near: Unit = battle.nearest_enemy(self, 120.0, anchor)
		if near and state != St.MOVE:
			_decided("pulls his tired horses back to rest")
			_apply({type = "back"})
		return true
	if heavy() or leash or morale < 45.0 or randf() > _keen():
		return false
	for e: Unit in battle.units:
		if e.side != side and e.fleeing() and battle.vision.sees(side, e) and e.anchor.distance_to(anchor) < 130.0 and _wall_ahead((e.anchor - anchor).normalized()) == null:
			_decided("rides after the fleeing %s" % e.uname)
			begin_pursuit(e)
			return true
	return false

func _initiative() -> void:
	# a cut-off officer falls back on his own character
	if battle.time - last_order_t < 45.0 or state != St.HOLD or kind != Kind.INF or is_reserve:
		return
	if flag_down <= 0.0 and battle.net_of(self).post_sees(self):
		return
	if personality == "reckless" and target and gap(target) < 35.0 and morale > 65.0:
		battle.say(side, "%s has no orders. %s charges on his own!" % [uname, officer], self)
		last_order_t = battle.time
		begin_charge(target)
	elif personality == "cautious" and morale < 40.0:
		battle.say(side, "%s has no orders. %s pulls his men back" % [uname, officer], self)
		last_order_t = battle.time
		_apply({type = "back"})

func rout() -> void:
	if at_guns(): _leave_guns(null)
	going_back = false
	state = St.ROUT
	broke_count += 1
	open = false
	foe = null
	target = null
	loose = false
	opp.fill(-1)       # from now on -2 and -3 mean: runs off to the left or right
	fire_at.fill(0.0)  # and this: lies flat for so long
	morale = minf(morale, 10.0)
	battle.on_rout(self)

func top_speed() -> float:
	match kind:
		Kind.CAV: return Config.CAV_TROT
		Kind.ART: return Config.WALK * 1.3 if on_foot else Config.GUN_MOVE
	return Config.WALK * (1.35 if form == Form.COLUMN else (1.5 if plan == "vcharge" else (Config.LIGHT_PACE if open else 1.0))) * (0.45 if form == Form.SQUARE else 1.0)

func _turn(want: Vector2, dt: float, sp: float, slow := false) -> float:
	var a := face.angle_to(want)
	if absf(a) > 1.9 and not at_guns():
		face = -face
		_assign_after_flip()
		a = face.angle_to(want)
	var rate := clampf(2.2 * sp / maxf(half_w, 4.0), 0.15, 1.2)
	if slow and kind != Kind.CAV: rate = Config.OFFICER_WHEEL
	face = face.rotated(clampf(a, -rate * dt, rate * dt)).normalized()
	return absf(face.angle_to(want))

func _assign_after_flip() -> void:
	# turn about: keep the unit's footprint in the same place
	anchor -= face * (half_d * 2.0)
	_assign()

func _march(dt: float) -> void:
	var d := goal - anchor
	var l := d.length()
	var sp := top_speed()
	sp *= thick
	var want := goal_face
	if l > 14.0:
		var dn := d / l
		if dn.dot(goal_face) < 0.75 and not (dn.dot(goal_face) < -0.6 and l < 60.0):
			want = dn
	var a := _turn(want, dt, sp * 1.6, own_turn)
	if a > 0.5: sp *= 0.25
	setup_t = 4.0
	if l > 1.0: sp = _on_ground(sp, d / l, 0.3 if plan == "vcharge" else 0.0)
	if l > sp * dt:
		anchor += d / l * sp * dt
	else:
		anchor = goal
		if a < 0.05:
			face = goal_face
			state = St.HOLD
			first_volley = true
			if not own_turn:
				facing_lock = maxf(facing_lock, battle.time + 5.0)
			own_turn = false
			to_cover = false
			if not form_then.is_empty(): _form_up()

func _charge(dt: float) -> void:
	charge_t += dt
	if foe == null or not foe.active():
		if _give_chase(foe): return
		foe = null
		_settle()
		redress()
		return
	if not battle.vision.sees(side, foe):
		disobey = 0.0
		if _hunt(foe): _ride_to(hunt_at, Config.CAV_TROT * 1.3 if kind == Kind.CAV else Config.RUN * 0.7, dt)
		else: redress()
		return
	var d := foe.anchor - anchor
	var g := gap(foe)
	var top := charge_speed()
	var sp := lerpf(top_speed(), top, clampf(charge_t / 3.0, 0.0, 1.0))
	var hard := sp / top
	if kind == Kind.CAV and g > 110.0:
		sp = Config.CAV_TROT * 1.3
		hard = 0.0
	if in_grove and kind == Kind.CAV: charge_t = 0.0   # no room to gather speed
	sp *= thick
	if _turn(d.normalized(), dt, sp * 2.0) > 0.7: sp *= 0.4
	charge_v = _on_ground(sp, d.normalized(), hard)
	anchor += d.normalized() * charge_v * dt
	if kind == Kind.CAV:
		disobey = 4.0 if g < 60.0 else 0.0
		if g < 9.0 and foe.form == Form.SQUARE and foe.form_t > 4.0 and foe.morale > (Config.SQUARE_HEAVY if heavy() else Config.SQUARE_LIGHT):
			# horses won't ride onto a wall of bayonets
			morale -= 14.0
			disobey = 0.0
			battle.say(side, "%s recoils from the square!" % uname, self)
			battle.say(foe.side, "The %s holds in square. The cavalry turns away!" % foe.uname, foe)
			var away := (anchor - foe.anchor).normalized()
			goal = anchor + away * 85.0
			goal_face = -away
			foe = null
			state = St.MOVE
			return
	if g < 1.0:
		var f := foe
		if kind == Kind.CAV:
			_impact(f, d.normalized())
			return
		enter_melee(f)
		f.morale -= 6.0 * (1.0 + Config.HIGH_SHOCK * edge)

func enter_melee(f: Unit) -> void:
	_caught_loose(f)
	f._caught_loose(self)
	if at_guns(): _leave_guns(null)
	if f.at_guns() and f.state != St.ROUT: f._leave_guns(null)
	foe = f
	state = St.MELEE
	stuck_t = 0.0
	pull_at = randf_range(Config.STUCK_MIN, Config.STUCK_MAX)
	# the lines soon mix, so who came from above is settled here, for as long as this fight lasts
	var to := (f.anchor - anchor).normalized() * Config.LEAN
	edge = battle.height_edge(anchor - to, f.anchor + to)
	opp.fill(-1)
	fire_at.fill(0.0)
	if f.state != St.MELEE and f.state != St.ROUT:
		f.foe = self
		f.state = St.MELEE
		f.brunt = Vector2.ZERO
		f.stuck_t = 0.0
		f.edge = -edge
		f.opp.fill(-1)
		f.fire_at.fill(0.0)
		if f.kind == Kind.CAV: f.disobey = 0.0

func _melee(_dt: float) -> void:
	if kind == Kind.CAV:
		disobey = maxf(disobey, 1.0)
	var c := Vector2.ZERO
	for i in range(0, n, 4):
		c += pos[i]
	anchor = anchor.lerp(c / ceilf(n / 4.0), 0.1)
	if foe == null or not foe.active():
		if _give_chase(foe): return
		var hit: Unit = battle.touching_enemy(self, 6.0)
		if hit:
			enter_melee(hit)
			return
		foe = null
		_settle()
		if kind == Kind.CAV:
			disobey = 2.0
		redress()
	elif anchor.distance_to(foe.anchor) > 70.0:
		foe = null
	elif kind == Kind.CAV: _stuck(_dt)

# ---------------------------------------------------------------- the weight of a cavalry charge

## The front riders reach the enemy at speed. Everything that decides how deep they get is worked out here, once.
func _impact(f: Unit, dir: Vector2) -> void:
	var v := charge_v * (1.0 - Config.IMPACT_FENCE * f.cover * maxf(0.0, -dir.dot(f.face)))
	var counter := f.kind == Kind.CAV and f.state == St.CHARGE and f.foe == self
	var loaded := f._loaded() if f.kind == Kind.INF else 0.0
	var busy := f.state == St.MELEE
	var fv := f.charge_v
	enter_melee(f)
	if in_grove or v < Config.IMPACT_MIN:
		return   # they come in at a walk, that frightens nobody
	_ride_into(f, dir, v, loaded, busy)
	if counter and f.active() and fv >= Config.IMPACT_MIN:
		f._ride_into(self, -dir, fv, 0.0, false)

func _ride_into(f: Unit, dir: Vector2, v: float, loaded: float, busy: bool) -> void:
	var big := heavy()
	var front := smoothstep(0.25, 0.7, -dir.dot(f.face))
	if f.form == Form.SQUARE: front = 1.0
	imp_front = front * (0.4 if f.form == Form.COLUMN or f.open else 1.0)
	var steady := smoothstep(Config.IMPACT_WEAK, Config.IMPACT_FIRM, f.morale)
	var shock := (1.0 + Config.HIGH_SHOCK * edge) * v / Config.CAV_CHARGE
	if f.kind == Kind.CAV:
		imp_loss = Config.IMPACT_LOSS_HORSE * (0.7 if big else 1.0)
		imp_floor = 4.5
		imp_price = 0.0
		f.morale -= (Config.IMPACT_SHOCK_HEAVY if big and not f.heavy() else Config.IMPACT_SHOCK_LIGHT) * shock
	else:
		# how hard it is to get through these men: 1 is a fresh line that faces them with loaded muskets
		var hard := lerpf(Config.IMPACT_SOFT, 1.0, steady) * lerpf(Config.IMPACT_SIDE, 1.0, front) * lerpf(Config.IMPACT_EMPTY, 1.0, loaded)
		hard *= lerpf(0.5, 1.0, clampf(f.n / 100.0, 0.0, 1.0)) * (1.0 - 0.3 * f.tired) * (1.0 - Config.IMPACT_SLOPE * edge)
		if f.form == Form.COLUMN: hard *= Config.IMPACT_COLUMN
		elif f.open and f.form == Form.LINE: hard *= Config.OPEN_IMPACT
		if busy or f.reel > 0.0: hard *= Config.IMPACT_BUSY
		if f.form == Form.SQUARE and f.form_t < 4.0: hard *= 0.8
		if not big: hard *= Config.IMPACT_LIGHT
		imp_loss = Config.IMPACT_LOSS * hard
		imp_floor = Config.CAV_CHARGE * maxf(0.0, Config.IMPACT_FLOOR - hard)
		imp_price = Config.IMPACT_PRICE * front * steady * lerpf(0.5, 1.0, loaded) * (1.0 - Config.IMPACT_SLOPE * edge)
		f.morale -= ((Config.IMPACT_SHOCK_HEAVY if big else Config.IMPACT_SHOCK_LIGHT) * (1.0 - 0.6 * f.cover) + Config.IMPACT_SHOCK_SIDE * (1.0 - imp_front)) * shock
		imp_front *= lerpf(0.6, 1.0, steady)   # riding through frightened men tells more
	if not busy: f.brunt = -dir
	state = St.BREAK
	brk = 0
	brk_t = 0.0
	rush = dir
	face = dir
	drive = dir * v
	charge_v = v
	tired = minf(1.0, tired + Config.IMPACT_TIRES)
	far_side = -1e9
	for q in f.pos: far_side = maxf(far_side, minf(q.dot(dir), f.anchor.dot(dir) + f.half_w + 8.0))
	for i in n: push[i] = v * randf_range(0.88, 1.08)
	var at := Terrain.v3(anchor, 1.5)
	battle.sfx.play("horse", at, 3.0, 0)
	battle.sfx.play("steel", Terrain.v3(f.anchor, 1.5), 3.0, 0)
	_quake(at, 0.45)

## The ground shakes under anyone who watches from close by.
func _quake(at: Vector3, k: float) -> void:
	var near: float = 1.0 - battle.player.cam.position.distance_to(at) / Config.IMPACT_SHAKE_REACH
	if near > 0.0: battle.player.shake = maxf(battle.player.shake, k * near)

func _break(dt: float) -> void:
	brk_t += dt
	disobey = 1.0 if brk < 2 else 0.0
	match brk:
		0: _ride_in(dt)
		1: _ride_clear(dt)
		2: _reform(dt)

## Every rider keeps going until the men he runs into have taken all his speed.
func _ride_in(dt: float) -> void:
	if foe == null or foe.gone or foe.n == 0:
		_get_clear(1.0)
		return
	var f := foe
	effort = 1.0
	_plough(f)
	if gone or n == 0: return
	var through := 0
	var riding := 0
	var c := Vector2.ZERO
	for i in n:
		c += pos[i]
		if pos[i].dot(rush) > far_side + 1.5: through += 1
		elif push[i] > 0.0: riding += 1
	anchor = c / n + rush * half_d
	drive = rush * charge_v * 0.8
	if f.gone or f.n == 0:
		_get_clear(1.0)
	elif brk_t > 1.0 and _run_them_down(f):
		return
	elif f.kind == Kind.CAV:
		# horse against horse: through each other, then turn round and fight it out
		if (riding == 0 and brk_t > 1.2) or brk_t > 2.2:
			if f.active(): enter_melee(f)
			else: _get_clear(1.0)
	elif through >= n * Config.IMPACT_THROUGH and (riding < n * 0.15 or brk_t > 4.0):
		var ours := "The %s ride right through the enemy %s!" % [uname, f.uname]
		battle.say(side, ours, self)
		battle.say(f.side, "The enemy %s ride right through the %s!" % [uname, f.uname], f)
		f.morale -= Config.IMPACT_ROLLED * (1.0 - imp_front)
		if f.form == Form.SQUARE: f.morale -= Config.IMPACT_SQUARE   # a square with horsemen inside is lost
		_get_clear(1.0)
	elif riding == 0 or brk_t > 7.0:
		if f.active():
			battle.say(side, "The %s are stopped in the ranks of the enemy %s" % [uname, f.uname], self)
			battle.say(f.side, "The %s stops the enemy %s!" % [f.uname, uname], f)
			enter_melee(f)
		else: _get_clear(1.0)

# a coarse net over the men in the way, so that a rider only looks at those right in front of him
static var net_head := PackedInt32Array()
static var net_next := PackedInt32Array()

func _plough(f: Unit, shove_only := false) -> void:
	net_head.resize(1024)
	net_head.fill(-1)
	net_next.resize(room)
	var fp := f.pos
	var fd := f.down
	for j in f.n:
		if fd[j] == 0.0:
			var q := fp[j]
			var c := (int(floorf(q.x * 0.5)) & 31) + (int(floorf(q.y * 0.5)) & 31) * 32
			net_next[j] = net_head[c]
			net_head[c] = j
	var horse := f.kind == Kind.CAV
	var wide := 0.95 if horse else 0.72
	for i in range(n - 1, -1, -1):
		if push[i] <= 0.0 and not shove_only: continue
		var way := rush
		if shove_only:
			if vel[i].length_squared() < 6.0: continue
			way = vel[i].normalized()
		var p := pos[i] + way * 0.7
		var done := false
		var x0 := int(floorf((p.x - 1.4) * 0.5))
		var y0 := int(floorf((p.y - 1.4) * 0.5))
		for cx in range(x0, int(floorf((p.x + 1.4) * 0.5)) + 1):
			for cy in range(y0, int(floorf((p.y + 1.4) * 0.5)) + 1):
				var j := net_head[(cx & 31) + (cy & 31) * 32]
				while j >= 0:
					var nj := net_next[j]
					if j < f.n and i < n and f.down[j] == 0.0:
						var d := f.pos[j] - p
						var side_off := way.cross(d)
						if absf(d.dot(way)) < 1.15 and absf(side_off) < wide:
							if shove_only: f.stagger(j, way.orthogonal() * (-3.0 if side_off > 0.0 else 3.0) + way)
							elif not _ram(i, j, f, side_off): done = true
							if f.n == 0 or n == 0: return
					j = -1 if done else nj
				if done: break
			if done: break

## Rider i runs into man j. False when that is the end of his ride.
func _ram(i: int, j: int, f: Unit, side_off: float) -> bool:
	var sp := push[i]
	var at := f.pos[j]
	var hard := sp / Config.CAV_CHARGE
	var out := rush.orthogonal() * (-1.0 if side_off > 0.0 else 1.0)
	var c := (Config.IMPACT_KILL_HEAVY if heavy() else Config.IMPACT_KILL_LIGHT) * hard
	if f.kind == Kind.CAV:
		c = Config.IMPACT_KILL_HORSE * hard * (1.0 if heavy() == f.heavy() else (1.5 if heavy() else 0.6))
	if randf() < c * Config.skill(side) * (1.0 + Config.HIGH_BLOW * edge):
		f.kill(j, f.anchor - rush * 40.0)
		kills[i] += 1
		kills_total += 1
	elif f.kind == Kind.CAV:
		f.stagger(j, f.vel[j] + out * 1.5)
	elif randf() < Config.IMPACT_THROW * hard:
		f.throw_down(j, rush * sp * randf_range(0.3, 0.6) + out * randf_range(0.5, 2.5))
	else:
		f.stagger(j, out * randf_range(2.5, 4.0) + rush * sp * 0.25)
	if randf() < 0.3:
		battle.smoke.puff(Terrain.v3(at, 0.3), rush * 0.5, randf_range(0.6, 1.1), 2, battle.time)
		var ear := Terrain.v3(at, 1.4)
		battle.sfx.play(["steel", "cry", "horse", "grunt"][randi() % 4], ear, 0.0, 110)
		_quake(ear, 0.2)
	push[i] = maxf(sp - imp_loss * randf_range(0.7, 1.3), imp_floor)
	if randf() < imp_price * Config.skill(f.side):
		if j < f.n: f.kills[j] += 1
		f.kills_total += 1
		kill(i, at)
		return false
	if push[i] < Config.IMPACT_STOP:
		push[i] = -9.0
		return false
	return true

## Knocked off his feet by a horse. He is out of the fight until he stands again.
func throw_down(j: int, v: Vector2) -> void:
	down[j] = randf_range(Config.DOWN_MIN, Config.DOWN_MAX)
	vel[j] = v
	fire_at[j] = 0.0
	opp[j] = -1
	anim[j] = A_DOWN
	age[j] = 0.0 if v.dot(mface[j]) < 0.0 else 20.0   # 20 and up tells the shader that he falls on his face

func stagger(j: int, v: Vector2) -> void:
	down[j] = -Config.STAGGER
	vel[j] = v
	fire_at[j] = 0.0

## Leave the enemy behind. ahead: 1 rides on past him, -1 turns back the way they came.
func _get_clear(ahead: float) -> void:
	var c := Vector2.ZERO
	for i in n:
		c += pos[i]
		push[i] = -randf_range(0.2, 1.6) if push[i] < 0.0 else 0.0
	state = St.BREAK
	brk = 1
	brk_t = 0.0
	rush *= ahead
	face = rush
	anchor = c / maxf(n, 1) + rush * half_d
	fire_at.fill(0.0)
	set_form(Form.LINE)
	# a rallying point with as few enemies around it as possible
	var from := far_side if foe and ahead > 0.0 else anchor.dot(rush)
	var least := 1e9
	for a: float in [0.0, 0.45, -0.45, 0.9, -0.9]:
		var w := rush.rotated(a)
		var at := anchor + w * maxf(12.0, from + Config.RALLY_BEYOND + half_d - anchor.dot(rush))
		at = at.clamp(Vector2(-350, -300), Vector2(350, 300))
		var bad := absf(a) * 0.5
		for u: Unit in battle.units:
			if u.side != side and u != foe and u.active() and battle.vision.sees(side, u):
				bad += maxf(0.0, 1.0 - u.anchor.distance_to(at) / 60.0) * 3.0
		if bad < least:
			least = bad
			goal = at

func _ride_clear(dt: float) -> void:
	var left := _ride_to(goal, Config.CAV_CHARGE * Config.RALLY_SPEED, dt)
	for i in n:
		if push[i] < 0.0: push[i] = minf(0.0, push[i] + dt)
	if foe and (foe.gone or foe.n == 0): foe = null
	if foe and _run_them_down(foe): return
	if foe and brk_t < 5.0: _plough(foe, true)
	if foe and brk_t > 2.0: _let_go(foe)
	clear_look -= dt
	if clear_look <= 0.0 and brk_t > 1.0:
		clear_look = 0.4
		for u: Unit in battle.units:
			if u.side != side and u != foe and u.active() and not u.ploughing() and gap(u) < 0.5 and u.reel <= 0.0:
				enter_melee(u)   # they ran into the next line
				return
	if left < 3.0 or brk_t > 16.0:
		if foe: _let_go(foe)
		foe = null
		brk = 2
		brk_t = 0.0
		drive = Vector2.ZERO
		push.fill(0.0)

## The formation they rode into has broken: no need to rally first, after them!
func _run_them_down(f: Unit) -> bool:
	if not f.fleeing() or not _give_chase(f):
		return false
	push.fill(0.0)
	return true

## Turn round, find the ranks again, let the horses blow.
func _reform(dt: float) -> void:
	drive = Vector2.ZERO
	_turn(-rush, dt, Config.CAV_TROT * 2.0)
	if brk_t > Config.REFORM_MAX or (brk_t > Config.REFORM_MIN and _lined_up()):
		face = -rush
		battle.say(side, "The %s have reformed" % uname, self)
		_settle()
		# not within reach of muskets that point this way
		var e: Unit = battle.nearest_enemy(self, 110.0, anchor)
		if e and e.kind == Kind.INF and gap(e) < 90.0 and (anchor - e.anchor).normalized().dot(e.face) > 0.4:
			goal = (anchor + (anchor - e.anchor).normalized() * (105.0 - gap(e))).clamp(Vector2(-350, -300), Vector2(350, 300))
			goal_face = (e.anchor - anchor).normalized()
			state = St.MOVE

## The men who were ridden over are alone again and have to find their places.
func _let_go(f: Unit) -> void:
	if f.state == St.MELEE and f.foe == self:
		f.foe = null
		f._settle()
		if f.kind != Kind.CAV:
			f.reel = randf_range(Config.REEL_MIN, Config.REEL_MAX)
			f.form_t = 0.0

func _reel(dt: float) -> void:
	var was := reel
	reel = maxf(0.0, reel - dt)
	if state == St.ROUT: reel = 0.0
	elif was > Config.REEL_DRESS and reel <= Config.REEL_DRESS and state != St.MELEE: redress()
	elif reel == 0.0: first_volley = true

## Riders who hack away at a steady formation without getting anywhere pull out and reform.
func _stuck(dt: float) -> void:
	stuck_t += dt
	if stuck_t < (pull_at if morale > Config.STUCK_AFRAID else Config.STUCK_MIN * 0.6) or foe.kind == Kind.CAV or foe.morale < Config.STUCK_STEADY:
		return
	battle.say(side, "The %s can't break the enemy %s and pull back" % [uname, foe.uname], self)
	rush = (foe.anchor - anchor).normalized()
	if rush == Vector2.ZERO: rush = face
	far_side = 0.0
	push.fill(0.0)
	_get_clear(-1.0)

# ---------------------------------------------------------------- every man

func tick(dt: float) -> void:
	if gone:
		return
	_think(dt)
	if gone:
		return
	if salvo == 2: _salvo(dt)
	var r := right()
	var cavalry := kind == Kind.CAV
	var walk := top_speed() * going * thick * (Config.REEL_WALK if reel > 0.0 else 1.0)
	var fast := (charge_speed() * 1.1 if cavalry else Config.RUN) * maxf(going, 1.0) * thick
	var lead := Vector2.ZERO
	if state == St.MOVE:
		var gd := goal - anchor
		if gd.length() > 0.5: lead = gd.normalized() * walk * 0.9
	elif state in [St.FLANK, St.GUARD, St.SKIRMISH, St.PURSUE, St.BREAK]:
		lead = drive * 0.9
		walk = maxf(Config.CAV_TROT * 1.6, drive.length() * 1.1)
	elif state == St.CHARGE and foe:
		walk = fast
		lead = (foe.anchor - anchor).normalized() * fast * 0.7 * minf(going, 1.0) if battle.vision.sees(side, foe) else drive * 0.9
	var routed := state == St.ROUT
	var hunting := state == St.PURSUE and loose and foe != null and foe.fleeing()
	var melee := state == St.MELEE and foe != null and not foe.gone
	var plough := ploughing()
	var brawl := state == St.BREAK and foe != null and not foe.gone   # stopped riders fight where they are
	var brace := melee and not cavalry and foe.ploughing()
	var lane := Vector2.ZERO
	if plough and foe:
		# where the riders must keep to if they want to hit anyone
		var e := absf(foe.face.cross(rush))
		lane = Vector2(foe.anchor.cross(rush), lerpf(foe.half_w, foe.half_d, e) + 1.6)
	var home := Vector2(0, 1) if side == 0 else Vector2(0, -1)
	var run_dir := home
	if routed:
		var e: Unit = battle.nearest_enemy(self, 60.0, anchor)
		if e: run_dir = (home + (anchor - e.anchor).normalized() * 0.8).normalized()
	var still := state == St.HOLD and form_t > 1.5
	var foot := kind == Kind.INF or on_foot
	var together := salvo == 2 and target != null
	var can_shoot := (still and foot and reel <= 0.0 and (target != null or at_general)) or together
	var rate := dt * Config.loading(side) * (1.0 if morale > Config.SHAKEN else 0.72) * (1.0 - Config.TIRED_LOAD * tired)
	if skirmisher(): rate /= Config.LIGHT_RELOAD
	var auto := can_shoot and not hold_fire and plan != "vcharge"
	var duck := cover > 0.4 and still and (target != null or watch != null)
	# steady men fire by ranks; shaken men stop listening and fire when they can
	var by_rank := auto and morale >= Config.SHAKEN and not open
	if auto and first_volley:
		first_volley = false
		fire_phase = 0
		fire_t = 0.0
	if by_rank:
		_fire_by_ranks(dt)
	var tpos: Vector2 = target.anchor if target else (battle.generals[1 - side].pos if at_general else Vector2.ZERO)
	var ground := Terrain.H
	var fences := Terrain.FG
	var reach := 2.6 if cavalry else 1.5
	var csum := Vector2.ZERO
	var dead_foes := 0
	var B := buf
	var B2 := buf2
	var split := mm2 != null
	var n1 := 0
	var n2 := 0
	var P := pos
	var V := vel
	var F := mface
	var i := 0
	while i < n:
		var p := P[i]
		var s := slot[i]
		var want: Vector2
		var look_dir: Vector2
		var a := anim[i]
		var ag := age[i] + dt
		var na := A_IDLE
		var dn := down[i]
		if dn != 0.0: down[i] = maxf(0.0, dn - dt) if dn > 0.0 else minf(0.0, dn + dt)
		if dn > 0.0 or (dn < 0.0 and not cavalry):
			# thrown to the ground, or knocked aside: he goes where the horse sent him
			want = V[i] * 0.72
			look_dir = F[i]
			if dn > 0.0: na = A_DOWN if dn > Config.GET_UP else A_UP
		elif routed:
			var j := sin(float(ident[i] % 628) * 0.01) * 0.5
			if finished: j *= 2.6
			if opp[i] < -1: j += 0.9 if opp[i] == -2 else -0.9
			want = run_dir.rotated(j) * fast * (0.75 + 0.35 * nerve[i])
			look_dir = run_dir if opp[i] >= -1 else want.normalized()
			na = A_RUN
			if fire_at[i] > 0.0:
				# flat on the ground until the riders are past
				fire_at[i] -= dt
				want = Vector2.ZERO
				look_dir = F[i]
				na = A_DEAD
		elif hunting:
			want = _ride_down(i, p, V[i], dt)
			look_dir = want.normalized()
			na = A_MELEE if opp[i] >= 0 and opp[i] < foe.n and p.distance_squared_to(foe.pos[opp[i]]) < 30.0 else 7.0
			if not foe.fleeing(): hunting = false
		elif plough and push[i] > 0.0:
			want = rush * push[i]
			var aside := p.cross(rush) - lane.x
			if absf(aside) > lane.y: want += rush.orthogonal() * -signf(aside) * 3.0
			look_dir = want.normalized()
			na = A_MELEE
		elif melee or (brawl and push[i] < 0.0):
			var on := foe.n
			var o := opp[i]
			var bd := 1e9
			if o >= on or o < 0: o = -1
			else: bd = p.distance_squared_to(foe.pos[o])
			# look_dir around for someone closer
			for k in 3:
				var c := randi() % on
				var dd := p.distance_squared_to(foe.pos[c])
				if dd < bd:
					bd = dd
					o = c
			opp[i] = o
			var dv := foe.pos[o] - p
			var dl := sqrt(bd)
			look_dir = dv / maxf(dl, 0.01)
			if form == Form.SQUARE and foe.kind == Kind.CAV:
				var oq := off[s]
				dv = anchor + r * oq.x - face * oq.y - p
				want = dv.limit_length(2.0)
			elif brace and dl > 2.6:
				want = Vector2.ZERO   # they brace themselves where they stand
			elif dl > reach:
				want = look_dir * (fast if cavalry else Config.RUN * 0.75) * (0.8 + 0.4 * skill[i])
			else:
				want = Vector2(sin(ag * 1.7 + i), cos(ag * 1.3 + i * 2)) * 0.5
			na = A_MELEE if dl < 9.0 else A_IDLE
			if dl < reach + 0.5 and randf() < dt * 0.75:
				if randf() < _blow(i, o):
					foe.kill(o, p)
					kills[i] += 1
					kills_total += 1
					if foe.gone or foe.n == 0:
						foe = null
						melee = false
						brawl = false
		elif flee[i] == 1:
			var tt := anchor - face * (24.0 + 14.0 * nerve[i]) + r * (float(ident[i] % 40) - 20.0)
			want = ((tt - p) * 0.8).limit_length(fast * 0.8)
			look_dir = -want.normalized() if want.length() < 0.5 else want.normalized()
			na = A_RUN if want.length() > 1.0 else A_IDLE
		else:
			var o := off[s]
			var d := anchor + r * o.x - face * o.y - p
			var l := d.length()
			var od := odir[s]
			look_dir = r * od.x - face * od.y
			var cap := walk * 1.3 if l < 6.0 else fast
			if l > 0.12 or lead != Vector2.ZERO:
				want = (lead + d * 1.6).limit_length(cap)
				if l > 1.2 and want.length() > 0.7 and state != St.CHARGE:
					look_dir = want.normalized()
			if cavalry and reload[i] > 0.0 and (state != St.SKIRMISH or sk_phase == 0):
				reload[i] -= dt
			if state == St.SKIRMISH and foe:
				if sk_phase == 1: na = 7.0 if feint or reload[i] > 0.0 else A_PISTOL
				elif sk_phase == 2 and reload[i] > 0.0: na = A_PISTOL
				elif sk_phase == 2:
					na = A_PISTOL
					look_dir = (foe.anchor - p).normalized()
					fire_at[i] -= dt
					if fire_at[i] <= 0.0:
						reload[i] = Config.PISTOL_RELOAD * randf_range(0.7, 1.2)
						battle.pistol(self, i, p, look_dir)
						if foe == null or foe.gone: break
			elif state in [St.CHARGE, St.PURSUE, St.BREAK]:
				na = A_IDLE if state == St.BREAK and brk == 2 else A_MELEE if not cavalry else 7.0
			elif foot:
				var rl := reload[i]
				var rk := s % ranks
				var firing := rk < Config.RANKS_FIRING
				if rl > 0.0:
					if l < 2.0:
						rl -= rate * (0.8 + 0.4 * skill[i])
						if still:
							na = A_KNEEL if rk == 0 and (can_shoot or a == A_KNEEL) else A_RELOAD
					reload[i] = rl
					if rl <= 0.0 and a == A_KNEEL: na = A_RISE
					if rl <= 0.0 and auto and firing and not by_rank:
						fire_at[i] = randf_range(0.8, 2.6)
				elif fire_at[i] > 0.0:
					if can_shoot and (l < 2.5 or together):
						var ft := fire_at[i] - dt
						if rk == 1 and ft < 0.3 and not open and not together:
							# never fire into the back of a man who is still standing
							var fm := man_at[s - 1]
							if fm >= 0 and fm < n and anim[fm] != A_KNEEL and anim[fm] != A_CROUCH: ft = 0.3
						fire_at[i] = ft
						if ft < 0.75:
							na = A_AIM
							var td := (tpos - p).normalized()
							if td.dot(look_dir) > 0.35: look_dir = td
							else: ft = 1.0; fire_at[i] = 0.8; na = A_IDLE
						if ft <= 0.0:
							fire_at[i] = 0.0
							reload[i] = Config.RELOAD_TIME * randf_range(0.8, 1.25)
							na = A_KNEEL if rk == 0 else A_RELOAD
							ag = 0.0
							a = na
							battle.shoot(self, i, p, look_dir)
					else:
						fire_at[i] = 0.0
				elif auto and firing and not by_rank:
					fire_at[i] = randf_range(0.8, 2.0)
				if rk == 0 and rl <= 0.0 and fire_at[i] <= 0.0 and by_rank and (fire_phase == 2 or (fire_phase == 1 and fire_t > 1.8)):
					na = A_KNEEL   # loaded already, but out of the second rank's way
				elif a == A_KNEEL and na == A_IDLE: na = A_RISE
				if a == A_RISE and ag < 0.45 and na == A_IDLE: na = A_RISE
				if duck and l < 1.5 and fire_at[i] <= 0.0:
					# behind a fence nobody stands up longer than he has to
					if na == A_IDLE or na == A_RISE: na = A_CROUCH
					elif na == A_RELOAD: na = A_KNEEL
				elif (a == A_CROUCH or (a == A_RISE and ag < 0.4)) and (na == A_IDLE or na == A_AIM): na = A_RISE
			elif kind == Kind.ART and still and reload[i] >= 0.0:
				na = A_RELOAD if i % 3 == 0 and target else A_IDLE
		if na != a: ag = 0.6 if (a == A_CROUCH and na == A_KNEEL) or (a == A_KNEEL and na == A_CROUCH) else (20.0 if a == A_DOWN and ag >= 20.0 else 0.0)
		anim[i] = na
		age[i] = ag
		var v := V[i].lerp(want, 0.45)
		if v.length_squared() < 0.004: v = Vector2.ZERO
		var hp := hop[i]
		if hp > 0.0:
			v = V[i]   # nobody turns in mid-air
			hop[i] = hp - dt
			if hp <= dt and not cavalry: v *= 0.7
		p += v * dt
		if by_house:
			var free := Terrain.outside(p)
			if free != p:
				v = (v + (free - p) / dt).limit_length(fast)
				p = free
		var fc := F[i].lerp(look_dir, 0.35).normalized()
		if fc == Vector2.ZERO: fc = look_dir if look_dir != Vector2.ZERO else face
		P[i] = p
		V[i] = v
		F[i] = fc
		csum += p
		# ground height, read straight from the table for speed
		var gx := clampf((p.x + 400.0) * 0.25, 0.0, 199.99)
		var gz := clampf((p.y + 400.0) * 0.25, 0.0, 199.99)
		var ix := int(gx)
		var iz := int(gz)
		gx -= ix
		gz -= iz
		var q := iz * 201 + ix
		var h0 := ground[q] + (ground[q + 1] - ground[q]) * gx
		var h1 := ground[q + 201] + (ground[q + 202] - ground[q + 201]) * gx
		var y := h0 + (h1 - h0) * gz
		# fences: jump the one in the way, and never stand inside one
		var fn := fences[q] if not cavalry else fences[Terrain.cell(p + v * 0.3)]
		if fn > 0 and hp <= 0.0:
			var vv := v.length()
			if vv > 0.5:
				var tc := Terrain.time_to_cross(fn - 1, p, v)
				var pace_v := clampf(vv, 5.0, 11.0) if cavalry else clampf(vv, 1.9, 4.0)
				if tc >= 0.0 and tc * vv <= pace_v * Config.HOP * 0.5:
					hop[i] = Config.HOP
					V[i] = v * (pace_v / vv)
					v = V[i]
			else:
				var fd := Terrain.FD[fn - 1]
				var away := (p - Terrain.FA[fn - 1]).cross(fd)
				var out := fd.orthogonal() * (signf(away) if away != 0.0 else 1.0)
				if absf(away) < 0.42 and Terrain.time_to_cross(fn - 1, p + out * 0.01, -out) >= 0.0:
					P[i] = p + out * (0.42 - absf(away))
					V[i] = Vector2.ZERO
		if hop[i] > 0.0:
			ag = Config.HOP - hop[i]
			na = A_HOP_RUN if routed and not cavalry else A_HOP
		var c13 := minf(ag, 60.0)
		var c14 := v.x
		if na == A_DEAD:
			# the shader wants the moment he went down, as for the dead
			c13 = floorf(battle.time - ag)
			c14 = battle.time - ag - c13
		if split and coat[i] == 1:
			var c := n2 * 16
			n2 += 1
			B2[c] = -fc.y; B2[c + 2] = -fc.x; B2[c + 3] = p.x
			B2[c + 5] = height[i]; B2[c + 7] = y
			B2[c + 8] = fc.x; B2[c + 10] = -fc.y; B2[c + 11] = p.y
			B2[c + 12] = na; B2[c + 13] = c13; B2[c + 14] = c14; B2[c + 15] = v.y
		else:
			var b := n1 * 16
			n1 += 1
			B[b] = -fc.y; B[b + 2] = -fc.x; B[b + 3] = p.x
			B[b + 5] = height[i]; B[b + 7] = y
			B[b + 8] = fc.x; B[b + 10] = -fc.y; B[b + 11] = p.y
			B[b + 12] = na; B[b + 13] = c13; B[b + 14] = c14; B[b + 15] = v.y
		i += 1
	pos = P
	vel = V
	mface = F
	buf = B
	buf2 = B2
	if n == 0:
		return
	if routed:
		anchor = csum / n
		if absf(anchor.y) > 330.0 or absf(anchor.x) > 380.0:
			gone = true
			visible = false
			return
	elif state == St.PURSUE and loose:
		drive = drive.lerp((csum / n - anchor) / dt, 0.2)
		anchor = csum / n
	if finished:
		# they slip away one by one
		var left := clampf(1.6 - 1.6 * finished_t / Config.CHASE_LAST, 0.0, 1.0)
		n1 = ceili(n1 * left)
		n2 = ceili(n2 * left)
	mm.buffer = buf
	mm.visible_instance_count = n1
	if split:
		mm2.buffer = buf2
		mm2.visible_instance_count = n2
		mat2.set_shader_parameter("dts", 0.0)
	tick_time = battle.time
	mat.set_shader_parameter("dts", 0.0)
	if kind == Kind.ART:
		_guns(dt)

## Chance that a single blow kills.
func _blow(i: int, o: int) -> float:
	var c := 0.13 * skill[i] / foe.skill[o]
	if kind == Kind.CAV:
		if foe.kind == Kind.CAV: c = 0.16
		elif foe.form == Form.SQUARE: c = 0.03
		else: c = Config.SABRE_KILL * lerpf(1.0, Config.SABRE_STEADY, smoothstep(Config.WAVERING, Config.SHAKEN, foe.morale))
		if heavy() and not foe.heavy(): c *= Config.HEAVY_BLOW
	elif foe.kind == Kind.CAV:
		c = 0.22 if form == Form.SQUARE else Config.BAYONET_HORSE
	if foe.at_guns(): c = 0.4
	if morale < Config.WAVERING: c *= 0.7
	return c * Config.skill(side) * (1.0 + Config.HIGH_BLOW * edge) * (1.0 - Config.TIRED_BLOW * tired)

# ---------------------------------------------------------------- cannons

func _guns(dt: float) -> void:
	setup_t = maxf(0.0, setup_t - dt)
	var crewed := ceili(n / float(Config.CREW_PER_GUN))
	for i in guns.size():
		var g := guns[i]
		var want := gun_slot(i)
		if state == St.ROUT or on_foot: want = g.pos
		var step := ((want - g.pos) as Vector2).limit_length(Config.GUN_MOVE * 1.6 * dt)
		if step != Vector2.ZERO:
			# wheels and trail go straight through a fence
			var hit := Terrain.panel_between(g.pos, g.pos + step.normalized() * 1.6)
			if not hit.is_empty(): battle.break_fence(hit)
		g.pos += step
		if by_house: g.pos = Terrain.outside(g.pos)
		g.kick = maxf(0.0, g.kick - dt * 0.7)
		var gf := face
		if on_foot: gf = g.face
		elif target and state == St.HOLD:
			gf = ((aim_at() - g.pos) as Vector2).normalized()
			if gf.dot(face) < 0.5: gf = face
		g.face = (g.face as Vector2).lerp(gf, 0.08).normalized()
		if i < crewed and state != St.ROUT and not on_foot:
			g.reload -= dt * Config.loading(side) * (1.0 if morale > Config.SHAKEN else 0.75) * (1.0 - Config.TIRED_LOAD * tired) * clampf(n / float(guns.size() * 4), 0.4, 1.0)
		if g.reload <= 0.0 and state == St.HOLD and setup_t <= 0.0 and i < crewed and not hold_fire and not on_foot:
			if aim_point != Vector2.INF or (target and target.active()):
				if gf.dot((aim_at() - g.pos).normalized()) > 0.9 and battle.fire_cannon(self, g):
					g.reload = Config.CANNON_RELOAD * randf_range(0.85, 1.2)
					g.kick = 1.0
		var gp: Vector2 = g.pos - g.face * g.kick * 1.1
		var f: Vector2 = g.face
		gun_mm.set_instance_transform(i, Transform3D(Basis(Vector3(-f.y, 0, f.x), Vector3.UP, Vector3(-f.x, 0, -f.y)), Terrain.v3(gp)))
		gun_mm.set_instance_custom_data(i, Color(0, 9, 0, 0))

func aim_at() -> Vector2:
	if aim_point != Vector2.INF:
		return aim_point
	return target.anchor if target else anchor + face * 100.0

# ---------------------------------------------------------------- per frame visuals

func frame(now: float) -> void:
	if gone:
		return
	var dts := clampf(now - tick_time, 0.0, 0.12)
	mat.set_shader_parameter("dts", dts)
	mat.set_shader_parameter("now", now)
	if mat2: mat2.set_shader_parameter("dts", dts)
	if bearer < n:
		var p := pos[bearer] + vel[bearer] * dts
		var down := flag_down > 0.0
		flag.position = Terrain.v3(p, 0.2 if down else (1.6 if kind == Kind.CAV else 0.9))
		flag.rotation.z = lerpf(flag.rotation.z, 1.45 if down else 0.0, 0.1)
		if ack.visible:
			ack.position = Terrain.v3(p + right() * 0.6, 0.9)
			ack.rotation.z = sin(now * 7.0) * 0.6
	var sp := 0.0
	if state == St.MOVE: sp = top_speed() * going * thick
	elif state in [St.FLANK, St.GUARD, St.SKIRMISH, St.PURSUE, St.BREAK]: sp = drive.length()
	elif state == St.CHARGE: sp = charge_speed()
	var op := to_world(Vector2(half_w + 1.6, -0.5))
	if state == St.ROUT and n > 0:
		op = pos[0] + mface[0]
		sp = Config.RUN
	if form == Form.SQUARE: op = anchor
	# he looks at whatever worries him most
	var eye := face
	if watch and not watch.gone and state in [St.HOLD, St.GUARD]:
		eye = (watch.anchor - op).normalized()
	officer_fig.place(op, eye if state != St.ROUT else face, 5.0 if state == St.ROUT else 0.0, 3.0, sp)
	(officer_fig.material_override as ShaderMaterial).set_shader_parameter("dts", 0.0)

func flag_top() -> Vector3:
	return Terrain.v3(pos[bearer] if bearer < n else anchor, 4.6)
