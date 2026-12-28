class_name SignalNet extends Node3D
## The flag chain: general's flagman -> central signal post -> flag of each unit.
## Both armies use this same code. No order reaches a unit any other way,
## except by shouting up close or sending a rider.

const NAMES := {goto = "March", halt = "Halt", back = "Fall back", face = "Face", charge = "CHARGE", vcharge = "VOLLEY AND CHARGE", line = "Form line", column = "Form column",
	square = "FORM SQUARE", volley = "Volley!", hold = "Hold fire", free = "Fire at will", reserve = "Call reserves", target = "Fire at that unit", ball = "Ball shot", canister = "Canister shot", freetarget = "Free targets",
	forward = "Forward", attack = "ATTACK", stand = "Hold position", flank = "FLANK ATTACK", counter = "Counter-flank", skirmish = "Skirmish", keep = "Keep facing", think = "Officers turn freely"}
const COLORS := {goto = [Color.WHITE, Color.ROYAL_BLUE], halt = [Color.RED, Color.RED], back = [Color.WHITE, Color.BLACK], face = [Color.SKY_BLUE, Color.WHITE],
	charge = [Color.RED, Color.BLACK], vcharge = [Color.ORANGE, Color.GOLD], line = [Color.GREEN, Color.WHITE], column = [Color.GREEN, Color.BLACK], square = [Color.GOLD, Color.BLACK],
	volley = [Color.ORANGE, Color.RED], hold = [Color.BLACK, Color.RED], free = [Color.ORANGE, Color.WHITE], reserve = [Color.MAGENTA, Color.WHITE], target = [Color.PURPLE, Color.GOLD], ball = [Color.BLACK, Color.WHITE], canister = [Color.ORANGE, Color.BLACK], freetarget = [Color.PURPLE, Color.WHITE],
	forward = [Color.ROYAL_BLUE, Color.GOLD], attack = [Color.RED, Color.GOLD], stand = [Color.RED, Color.WHITE], flank = [Color.RED, Color.WHITE], counter = [Color.SKY_BLUE, Color.RED], skirmish = [Color.GOLD, Color.RED], keep = [Color.GRAY, Color.WHITE], think = [Color.GRAY, Color.GOLD]}

static func title(o: Dictionary) -> String:
	if o.has("form"): return "%s, then %s" % [NAMES[o.type], NAMES[["line", "column", "square"][o.form]].to_lower()]
	var f: Unit = o.get("foe")
	if f and f.fleeing() and o.type in ["charge", "flank"]: return "RIDE THEM DOWN"
	return "%s %d paces" % [NAMES[o.type], o.paces] if o.has("paces") else NAMES[o.type]

var battle: Node
var side := 0
var chief: General        # whose flagman starts the chain
var post := Vector2.ZERO
var msgs: Array = []      # stage 0: your flagman, 1: post, 2: waiting for units to answer
var riders: Array = []
var post_down := 0.0
var post_move := Vector2.INF
var figure: Figure
var big_flag: Node3D
var tower: Node3D
var check_t := 0.0
var link_reason := ""     # why your flagman can't reach the post right now

func setup(b: Node, s: int, at: Vector2) -> void:
	battle = b
	side = s
	if chief == null: chief = b.generals[s]
	post = at
	tower = Node3D.new()
	add_child(tower)
	var tm := MeshInstance3D.new()
	tm.mesh = Models.lods("tower")[0]
	tm.material_override = Models.material(s, "signalman")
	tm.rotation.y = 0.0 if s == 0 else PI
	tower.add_child(tm)
	figure = Models.figure("signalman", s)
	add_child(figure)
	big_flag = Models.flag(2, 4.4, 2.2, 1.7)
	add_child(big_flag)
	var nat := Models.flag(s, 7.5, 2.4, 1.6)
	nat.position = Vector3(1.6, 0, 1.6)
	tower.add_child(nat)
	_paint(big_flag, "halt")
	_place()

func _place() -> void:
	tower.position = Terrain.v3(post)
	big_flag.position = Terrain.v3(post, 3.0) + Vector3(0, 1.0, -0.3 if side == 0 else 0.3)
	figure.place(post, Vector2(0, -1 if side == 0 else 1), 0.0 if post_down <= 0.0 else 4.0, 9.0 if post_down <= 0.0 else -9.0, 0.0, 3.0)

func top() -> Vector3:
	return Terrain.v3(post, 7.4)

func _paint(f: Node3D, type: String) -> void:
	var m: ShaderMaterial = f.get_node("Cloth").material_override
	m.set_shader_parameter("ca", COLORS[type][0])
	m.set_shader_parameter("cb", COLORS[type][1])

func post_sees(u: Unit) -> bool:
	return post_down <= 0.0 and battle.smoke.sight(top(), u.flag_top()) == ""

## Issue an order. units: who it is for. per_unit: extra data for each unit.
func send(units: Array, type: String, per_unit := {}, by_rider := false) -> void:
	var g: General = chief
	if not g.up():
		return
	var far: Array = []
	for u: Unit in units:
		if u.gone:
			continue
		var o := {type = type}
		o.merge(per_unit.get(u, {}))
		if u.anchor.distance_to(g.pos) < Config.VOICE_RANGE + u.half_w:
			u.receive(o)
			_ack(u, type)
			_heard(u, o, "voice")
		else:
			far.append([u, o])
	if far.is_empty():
		return
	if by_rider:
		for e in far:
			if not _ride(e[0], e[1]):
				_say("No more riders to send", null)
				break
		return
	var to := {}
	for e in far:
		to[e[0]] = {o = e[1], t = Config.T_ACK, why = "", stuck = 0.0}
	msgs.append({type = type, name = title(far[0][1]), to = to, stage = 0, t = Config.T_YOUR_FLAG, why = ""})

func _ride(u: Unit, o: Dictionary) -> bool:
	if riders.size() >= 4 or not chief.up():
		return false
	var f := Models.figure("aide", side)
	add_child(f)
	f.visible = side == 0 or battle.vision.sees_general(0)
	riders.append({pos = chief.pos, u = u, o = o, fig = f})
	return true

## An order that no flag can carry goes by horse instead.
func _unstick(dt: float) -> void:
	for m: Dictionary in msgs:
		for u: Unit in m.to.keys():
			var e: Dictionary = m.to[u]
			if (m.why if m.stage < 2 else e.why) == "":
				continue
			e.stuck += dt
			if e.stuck > Config.RIDER_AFTER and _ride(u, e.o):
				_say("No flag gets through. A rider goes to the %s" % u.uname, null)
				m.to.erase(u)

func cancel_all() -> void:
	msgs = msgs.filter(func(m: Dictionary) -> bool: return m.stage == 2)

func move_post(at: Vector2) -> void:
	post_move = at

func _ack(u: Unit, type: String) -> void:
	_paint(u.ack, type)
	u.ack.visible = true
	u.set_meta("ack_t", 2.5)
	u.seen_n = u.n
	u.seen_morale = u.morale
	u.seen_t = battle.time

func step(dt: float) -> void:
	var g: General = chief
	check_t -= dt
	var check := check_t <= 0.0
	if check:
		check_t = 0.3
		if not g.up(): link_reason = "the general is down"
		elif g.flagman_down > 0.0: link_reason = "your flagman is down"
		elif post_down > 0.0: link_reason = "the signal post is down"
		elif post_move != Vector2.INF: link_reason = "the signal post is moving"
		else: link_reason = battle.smoke.sight(g.flag_top(), top())
		_dangers()

	# 1. your flagman signals, one order at a time
	var mine := false
	for m: Dictionary in msgs:
		if m.stage == 0:
			m.why = link_reason
			if link_reason == "":
				mine = true
				if m.t == Config.T_YOUR_FLAG:
					_paint(g.sig, m.type)
					battle.sfx.play("flag", g.flag_top())
				m.t -= dt
				if m.t <= 0.0:
					m.stage = 1
					m.t = Config.T_POST
			break
	g.signalling = mine
	# 2. the post repeats it for the whole field
	var busy := false
	for m: Dictionary in msgs:
		if m.stage == 1:
			m.why = "the signal post is down" if post_down > 0.0 else ("the signal post is moving" if post_move != Vector2.INF else "")
			if m.why == "":
				busy = true
				if m.t == Config.T_POST:
					_paint(big_flag, m.type)
					battle.sfx.play("flag", top())
				m.t -= dt
				if m.t <= 0.0:
					m.stage = 2
					# a newer order replaces older ones the unit never saw
					for old: Dictionary in msgs:
						if old != m and old.stage == 2:
							for u in m.to:
								old.to.erase(u)
			break
	# 3. each unit answers with its own flag once it has seen the post
	var waving := busy
	for m: Dictionary in msgs:
		if m.stage != 2:
			continue
		for u: Unit in m.to.keys():
			var e: Dictionary = m.to[u]
			if u.gone or u.state == Unit.St.ROUT:
				m.to.erase(u)
				continue
			if check:
				if post_down > 0.0: e.why = "the signal post is down"
				elif post_move != Vector2.INF: e.why = "the signal post is moving"
				elif u.flag_down > 0.0: e.why = "their flag is down"
				else: e.why = battle.smoke.sight(top(), u.flag_top())
			if e.why == "":
				waving = true
				e.t -= dt
				if e.t <= 0.0:
					u.receive(e.o)
					_ack(u, m.type)
					_heard(u, e.o, "flag")
					m.to.erase(u)
	_unstick(dt)
	msgs = msgs.filter(func(m: Dictionary) -> bool: return not m.to.is_empty())
	_riders(dt)
	for u: Unit in battle.units:
		if u.side == side and u.ack.visible and battle.net_of(u) == self:
			var t: float = u.get_meta("ack_t") - dt
			u.set_meta("ack_t", t)
			if t <= 0.0: u.ack.visible = false

	if post_move != Vector2.INF:
		var d := post_move - post
		if d.length() < 3.5 * dt:
			post_move = Vector2.INF
			_say("The signal post is ready", null)
		else:
			post += d.normalized() * 3.5 * dt
		_place()
	if post_down > 0.0:
		post_down -= dt
		if post_down <= 0.0:
			_say("A new signalman takes over the post", null)
			_place()
	big_flag.position = Terrain.v3(post, 3.0) + Vector3(0, 1.0 if post_down <= 0.0 else 0.1, -0.3 if side == 0 else 0.3)
	var sway := sin(battle.time * 5.5) * 0.85 if waving and post_down <= 0.0 else 0.12
	big_flag.rotation.z = lerpf(big_flag.rotation.z, sway if post_down <= 0.0 else 1.5, 0.2)

func _dangers() -> void:
	if post_down > 0.0:
		return
	for u: Unit in battle.units:
		if u.side != side and u.active() and u.anchor.distance_to(post) < u.half_w + 7.0:
			kill_post()
			return

func kill_post() -> void:
	if post_down > 0.0:
		return
	post_down = 18.0
	_place()
	_say("The central signalman is dead!", null)
	if battle.vision.post_seen[side]: battle.say(1 - side, "The enemy signal post is silenced!", null)

func _riders(dt: float) -> void:
	for r: Dictionary in riders.duplicate():
		var u: Unit = r.u
		var d: Vector2 = u.anchor - r.pos
		var dead := u.gone
		var e: Unit = battle.nearest_enemy_of_side(side, r.pos, 45.0, true)   # hidden men shoot too
		if e and randf() < 0.07 * dt:
			dead = true
			_say("The rider to the %s was shot down" % u.uname, null)
		if d.length() < 8.0 + u.half_d and not dead:
			u.receive(r.o)
			_ack(u, r.o.type)
			_heard(u, r.o, "rider")
			dead = true
		if dead:
			r.fig.queue_free()
			riders.erase(r)
			continue
		r.pos += d.normalized() * Config.RIDER_SPEED * dt
		(r.fig as Figure).place(r.pos, d.normalized(), 0.0, 1.0, Config.RIDER_SPEED)
		((r.fig as Figure).material_override as ShaderMaterial).set_shader_parameter("dts", 0.0)

## You only hear about your own flags. The other generals look after theirs.
func _say(text: String, _u: Unit) -> void:
	if chief == battle.generals[side]: battle.say(side, text, null)

func _heard(u: Unit, o: Dictionary, how: String) -> void:
	if chief == battle.generals[side]: battle.heard(side, u, o, how)
