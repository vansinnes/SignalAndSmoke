class_name CommanderAI
## The enemy general. He sends his orders through the same flag chain as you do,
## so his army also goes deaf if you smoke, shoot or ride down his signalmen.
## And he only knows what his own men can see: every enemy he acts on comes from battle.vision.

enum Phase {FORM, ADVANCE, FIGHT}

var battle: Node
var side := 1
var corps := 0               # which part of the army is his
var me := 1                  # his place in battle.generals and battle.nets
var t := 0.0
var think := 3.0
var last := {}               # unit -> when he last sent it an order
var reserve_cd := 30.0
var advance_at := 50.0
var cav_at := 140.0          # when the cavalry may strike in earnest. Earlier if the lines are engaged

var style := ""              # attacker, careful or schemer. Empty: picked when the battle begins
var phase := Phase.FORM
var plan: GroundPlan
var fwd := Vector2(0, 1)     # towards the enemy's half
var known: Array = []        # what he knows: {u, at, face, now}. now = in sight at this moment
var runners: Array = []      # broken enemy units he can see
# the line
var line_at := Vector2.ZERO
var line_face := Vector2(0, 1)
var places := {}             # company -> where it belongs in the line
var strong := false          # the line stands on a good hill
var sent_t := -99.0          # when the line got its last order
var contact_t := -1.0        # when the enemy came close
var engaged_t := -1.0        # when the companies began to shoot
var attacking := false
var alone_t := 0.0           # fighting phase without an enemy near
var raised := {}             # reserves that took the place of a lost company
var hunt_i := 0              # looking for the last of them: which corner is next
var guns_placed := false
# the scout
var scout: Unit
var scouting := false
var scout_t := 0.0
var found_t := 0.0
var looks := 0
# the hidden wing
var ambush: Unit
var ambush_at := Vector2.INF
var ambush_look := 0.0

func step(dt: float) -> void:
	if plan == null:
		_begin()
	t += dt
	reserve_cd -= dt
	think -= dt
	var g: General = battle.generals[me]
	_ride(g)
	if think > 0.0 or battle.over or not g.up():
		return
	think = Config.ENEMY_THINKS[Config.level] if side == 1 else 1.6
	_look()
	_phase()
	if battle.nets[me].msgs.size() > 3:
		return
	var budget := 2 - _first()
	if budget > 0 and _command_line(): budget -= 1
	if budget > 0 and _command_ambush(): budget -= 1
	var mine: Array = battle.units.filter(func(u: Unit) -> bool: return _own(u) and u.active() and u != ambush)
	mine.shuffle()
	mine.sort_custom(func(a: Unit, b: Unit) -> bool: return float(last.get(a, -99.0)) < float(last.get(b, -99.0)))
	for u: Unit in mine:
		if budget <= 0:
			break
		var o := _decide(u)
		if o.is_empty():
			continue
		var who: Unit = o.get("who", u)
		_send(o.type, {who: o})
		last[u] = t
		budget -= 1

## Is this one of his own units?
func _own(u: Unit) -> bool:
	return u.side == side and u.corps == corps

## What he does before anything else. An allied general looks after his friend here. Returns the orders spent.
func _first() -> int:
	return 0

## One message, the same for everyone in it except for the details.
func _send(type: String, orders: Dictionary) -> void:
	battle.nets[me].send(orders.keys(), type, orders)
	for u: Unit in orders:
		last[u] = t

func _begin() -> void:
	plan = GroundPlan.new()
	plan.setup(side)
	fwd = plan.fwd
	line_face = fwd
	if style == "":
		style = Config.GENERAL_STYLES.pick_random()
	if side == 1 and Config.level == 0:
		style = "attacker"
	advance_at = Config.GENERAL_FORMS_UP[style] + randf_range(-4.0, 8.0)
	line_at = _middle(_line())
	for u: Unit in _all(Unit.Kind.CAV):
		if u.look == "hussar" or scout == null: scout = u
	if style == "schemer":
		_plan_ambush()

func _plan_ambush() -> void:
	var eyes := plan.likely_eyes()
	# rather the heavy cavalry, but the light has another wing with other ground
	var pick: Array = _all(Unit.Kind.CAV)
	if pick.size() > 1 and pick[0] == scout: pick.reverse()
	var saved: Array = _all(Unit.Kind.INF).filter(func(u: Unit) -> bool: return u.is_reserve)
	if pick.is_empty() or randf() < Config.GENERAL_RESERVE_HIDES: pick = saved + pick
	else: pick.append_array(saved)
	for u: Unit in pick:
		var wing := signf(u.anchor.x) if u.anchor.x != 0.0 else 1.0
		var at := plan.hide_spot(u.anchor, wing, 230.0 if u.kind == Unit.Kind.CAV else 120.0, eyes)
		if at != Vector2.INF:
			ambush = u
			ambush_at = at
			if u == scout: scout = null   # the other squadron does the riding then
			return
	style = "attacker"   # nowhere to hide on this field, so he makes no tricks
	advance_at = Config.GENERAL_FORMS_UP[style] + randf_range(-4.0, 8.0)

# ---------------------------------------------------------------- what he knows

func _look() -> void:
	known.clear()
	runners.clear()
	for u: Unit in battle.units:
		if u.side == side or u.gone:
			continue
		if battle.vision.sees(side, u):
			if u.active(): known.append({u = u, at = u.anchor, face = u.face, now = true})
			elif u.fleeing(): runners.append(u)
			continue
		var m: Dictionary = battle.vision.last_seen(side, u)
		if m.is_empty() or battle.time - float(m.t) > Config.GENERAL_REMEMBERS:
			continue
		# his men stand where it was and it is not there any more
		if battle.units.any(func(f: Unit) -> bool: return f.side == side and f.active() and f.anchor.distance_to(m.at) < 45.0):
			continue
		known.append({u = u, at = m.at, face = m.face, now = false})

func _in_sight() -> Array:
	return known.filter(func(k: Dictionary) -> bool: return k.now)

## The nearest enemy he knows of, or nothing.
func _nearest(p: Vector2, only_inf := false, now := false) -> Dictionary:
	var best := {}
	var bd := 1e9
	for k: Dictionary in known:
		if (now and not k.now) or (only_inf and k.u.kind != Unit.Kind.INF):
			continue
		var d := p.distance_to(k.at)
		if d < bd:
			bd = d
			best = k
	return best

func _all(kind: Unit.Kind) -> Array:
	return battle.units.filter(func(u: Unit) -> bool: return _own(u) and u.kind == kind and u.active())

## The companies of the first line, from left to right.
func _line() -> Array:
	var out: Array = _all(Unit.Kind.INF).filter(func(u: Unit) -> bool: return u != ambush and (not u.is_reserve or raised.has(u)))
	var r := Vector2(-line_face.y, line_face.x)
	out.sort_custom(func(a: Unit, b: Unit) -> bool: return a.anchor.dot(r) < b.anchor.dot(r))
	return out

func _middle(list: Array) -> Vector2:
	var c := Vector2.ZERO
	for u: Unit in list: c += u.anchor
	return c / list.size() if list.size() > 0 else line_at

func _free(u: Unit) -> bool:
	return u.state in [Unit.St.HOLD, Unit.St.MOVE] and u.form != Unit.Form.SQUARE and not _busy(u)

## Is he away on a special errand?
func _busy(_u: Unit) -> bool:
	return false

func _steady(f: Unit) -> bool:
	return f.kind == Unit.Kind.INF and f.morale > Config.SHAKEN and f.state != Unit.St.ROUT and f.state != Unit.St.MELEE

func _fighting(u: Unit) -> bool:
	return u.target != null or u.state == Unit.St.MELEE or u.under_fire < 4.0

# ---------------------------------------------------------------- the battle as a whole

func _phase() -> void:
	var line := _line()
	var shooting := 0
	var close := false
	for u: Unit in line:
		if u.state == Unit.St.MELEE or (u.target != null and u.target.kind == Unit.Kind.INF): shooting += 1
		var e := _nearest(u.anchor, true, true)
		if not e.is_empty() and u.anchor.distance_to(e.at) < Config.GENERAL_CONTACT: close = true
	if shooting >= 2 and engaged_t < 0.0:
		engaged_t = t
		cav_at = minf(cav_at, t + 15.0)
	# a lost company is replaced by a reserve
	if phase == Phase.FIGHT and raised.size() < 5 - _first_line_left():
		for r: Unit in _all(Unit.Kind.INF):
			if r.is_reserve and r != ambush and r.n >= 60 and not raised.has(r):
				raised[r] = true
				break
	if phase != Phase.FIGHT:
		if close:
			phase = Phase.FIGHT
			contact_t = t
			attacking = false
			alone_t = 0.0
		elif phase == Phase.FORM and t > (Config.GENERAL_KEEPS_HILL if strong and style == "careful" else advance_at):
			phase = Phase.ADVANCE
			sent_t = -99.0
		return
	if close or shooting > 0:
		alone_t = 0.0
	else:
		alone_t += think
		if alone_t > 9.0:
			# nobody left in front: dress the line and go on
			phase = Phase.ADVANCE
			line_at = _middle(line)
			sent_t = -99.0
	if not attacking and _time_to_attack(line):
		attacking = true

## How many companies of the first line are still in the fight.
func _first_line_left() -> int:
	return _all(Unit.Kind.INF).filter(func(u: Unit) -> bool: return not u.is_reserve).size()

## Standing and shooting at an enemy who walks up is worth more than walking up to him.
func _time_to_attack(line: Array) -> bool:
	if t > Config.GENERAL_LATEST:
		return true
	var waited := t - contact_t
	if waited < 4.0:
		return false
	var coming := false
	for k: Dictionary in _in_sight():
		var f: Unit = k.u
		if f.kind == Unit.Kind.INF and f.state == Unit.St.MOVE and line.any(func(u: Unit) -> bool: return u.gap(f) < 170.0 and (u.anchor - f.anchor).normalized().dot(f.face) > 0.5):
			coming = true
	if strong and style == "careful" and t < Config.GENERAL_KEEPS_HILL:
		return false
	return waited > Config.GENERAL_RECEIVES[style] * (1.0 if coming else 0.35)

func _command_line() -> bool:
	var line := _line()
	if line.is_empty():
		return false
	match phase:
		Phase.FORM:
			if sent_t > 0.0 or t < 4.0:
				return false
			sent_t = t
			var spot := plan.line_spot(line_at, line.size(), {attacker = 20.0, careful = 95.0, schemer = 45.0}[style])
			strong = spot.edge > Config.GENERAL_GOOD_HILL
			if spot.at.distance_to(line_at) < 6.0:
				return false
			line_at = spot.at
			return _dress(line)
		Phase.ADVANCE:
			if t - sent_t < 5.0 or (t - sent_t < 50.0 and not _in_place(line)):
				return false
			sent_t = t
			_next_bound(line)
			return _dress(line)
		Phase.FIGHT:
			if not attacking or t - sent_t < 12.0:
				return false
			# everyone who is free goes in at the same moment
			var foes := _share_out(line.filter(func(u: Unit) -> bool: return _free(u) and u.target == null and u.morale > 45.0 and not u.skirmisher() and not u.plan in ["attack", "flank", "vcharge"] and not _pending(u) and t - float(last.get(u, -99.0)) > 6.0))
			if foes.size() < 2:
				return false
			sent_t = t
			_send("attack", foes)
			return true
	return false

## Has every company reached its place? The ones in front wait for the last.
func _in_place(line: Array) -> bool:
	for u: Unit in line:
		# (one that stands still may have found a fence close by, or be left behind in square)
		if places.has(u) and u.anchor.distance_to(places[u]) > (6.0 if u.state == Unit.St.MOVE else 20.0):
			return false
	# the ones who have not even read the order yet
	return not battle.nets[me].msgs.any(func(m: Dictionary) -> bool: return m.type == "goto" and m.to.size() > 0 and m.to.keys().any(func(u: Unit) -> bool: return places.has(u)))

## Send the companies to their places around line_at.
func _dress(line: Array) -> bool:
	var orders := {}
	places.clear()
	for i in line.size():
		var u: Unit = line[i]
		var at := (line_at + GroundPlan.slot(i, line.size(), line_face)).clamp(Vector2(-345, -295), Vector2(345, 295))
		places[u] = at
		if _free(u) and (u.anchor.distance_to(at) > 3.0 or u.face.dot(line_face) < 0.97):
			orders[u] = {at = at, face = line_face}
	if orders.is_empty():
		return false
	_send("goto", orders)
	return true

## Where the line goes next: towards the enemy he knows, by the flattest way, or forward to find one.
func _next_bound(line: Array) -> void:
	var c := Vector2.ZERO
	var k := 0
	var r := Vector2(-line_face.y, line_face.x)
	var ahead := known.filter(func(e: Dictionary) -> bool: return e.u.kind == Unit.Kind.INF and not e.u.is_reserve)
	if battle.generals.size() > 2:
		var near := ahead.filter(func(e: Dictionary) -> bool: return absf((e.at - line_at).dot(r)) < 130.0)
		if not near.is_empty(): ahead = near
	for e: Dictionary in ahead:
		c += e.at
		k += 1
	if k == 0 and known.size() > 0:
		c = known[0].at
		k = 1
	var here := _middle(line)
	if line_at.distance_to(here) > 60.0: line_at = here
	var goal: Vector2
	if k > 0:
		c /= k
		goal = plan.approach(c, line_at, Config.GENERAL_CONTACT - 25.0)
		if line_at.distance_to(goal) < 8.0: goal = c   # nothing here, look closer
		_wheel(c - line_at)
	else:
		goal = _hunt(line_at)
		_wheel(goal - line_at)
	line_at += (goal - line_at).limit_length(Config.GENERAL_BOUND)

## The whole line turns only a little at each bound, or the wings can't keep up.
func _wheel(to: Vector2) -> void:
	if to.length() > 8.0:
		line_face = line_face.rotated(clampf(line_face.angle_to(to), -Config.GENERAL_WHEEL, Config.GENERAL_WHEEL)).normalized()

## Nothing in sight: straight on to the enemy's side of the field, then from corner to corner.
func _hunt(from: Vector2) -> Vector2:
	var tour: Array[Vector2] = [Vector2(0, 0), fwd * 110.0, fwd * 210.0, fwd * 170.0 + Vector2(-210, 0), Vector2(-210, 0), Vector2(210, 0), fwd * 170.0 + Vector2(210, 0), fwd * -170.0]
	if from.distance_to(tour[hunt_i]) < 25.0 or (hunt_i < 2 and (from - tour[hunt_i]).dot(fwd) > 0.0):
		hunt_i = (hunt_i + 1) % tour.size()
	if hunt_i < 3: return Vector2(from.x * 0.6, tour[hunt_i].y)
	return tour[hunt_i]

## Give every company an enemy: the one straight ahead, not the one everybody else goes for,
## and rather not a steady line on top of a slope.
func _share_out(line: Array) -> Dictionary:
	var out := {}
	var taken := {}
	for u: Unit in line:
		var f := _pick_foe(u, taken)
		if f == null:
			continue
		taken[f] = int(taken.get(f, 0)) + 1
		out[u] = {foe = f}
	return out

func _pick_foe(u: Unit, taken := {}) -> Unit:
	var best: Unit
	var bs := 1e9
	var r := Vector2(-line_face.y, line_face.x)
	for k: Dictionary in _in_sight():
		var f: Unit = k.u
		var d: Vector2 = f.anchor - u.anchor
		var s := absf(d.dot(r)) * 2.0 + absf(d.dot(line_face)) + (60.0 if f.kind != Unit.Kind.INF or f.is_reserve else 0.0)
		s += int(taken.get(f, 0)) * 30.0
		if _steady(f): s += maxf(0.0, _climb(u, f) - 1.0) * 8.0
		if s < bs:
			bs = s
			best = f
	return best

## Metres uphill to the enemy.
func _climb(u: Unit, f: Unit) -> float:
	return GroundPlan.ground(f.anchor) - GroundPlan.ground(u.anchor)

# ---------------------------------------------------------------- the hidden wing

func _command_ambush() -> bool:
	if ambush == null:
		return false
	if not ambush.active():
		ambush = null
		return false
	var e := _nearest(ambush.anchor, false, true)
	var near := 999.0 if e.is_empty() else ambush.anchor.distance_to(e.at)
	var found := near < 60.0 or (ambush.under_fire < 2.0 and near < 120.0)
	var now := found or (engaged_t > 0.0 and t > engaged_t + 12.0) or t > Config.GENERAL_LATEST
	if now:
		var foe := _best_prey(ambush)
		if (foe == null or foe.kind == Unit.Kind.CAV) and not found and t < Config.GENERAL_LATEST:
			return false   # he can't see anyone worth it yet
		var u := ambush
		ambush = null
		if u.is_reserve: raised[u] = true
		if foe == null:
			return false
		if u.kind == Unit.Kind.CAV and near < 60.0 and e.u.kind == Unit.Kind.CAV:
			_send("charge", {u: {foe = e.u}})
		else:
			_send("flank", {u: {foe = foe}})
		return true
	if float(last.get(ambush, -99.0)) < 0.0:
		_send("goto", {ambush: {at = ambush_at, face = fwd}})
		return true
	# somebody he can see would see them there: find another place
	ambush_look -= think
	if ambush_look > 0.0 or ambush.state != Unit.St.HOLD:
		return false
	ambush_look = 3.0
	var eyes: Array[Vector2] = []
	for k: Dictionary in known: eyes.append(k.at)
	if eyes.is_empty() or plan.hidden(ambush.anchor, eyes):
		return false
	var at := plan.hide_spot(ambush.anchor, signf(ambush.anchor.x), 130.0 if ambush.kind == Unit.Kind.CAV else 60.0, eyes)
	ambush_look = 10.0
	if at == Vector2.INF or at.distance_to(ambush.anchor) < 12.0:
		return false
	ambush_at = at
	_send("goto", {ambush: {at = at, face = fwd}})
	return true

## Whom should this unit fall upon? Only someone he can see.
func _best_prey(u: Unit) -> Unit:
	var best: Unit
	var bs := -1e9
	for k: Dictionary in _in_sight():
		var f: Unit = k.u
		if f.form == Unit.Form.SQUARE:
			continue
		var s := _prey_score(u, f)
		if s > bs:
			bs = s
			best = f
	return best

func _prey_score(u: Unit, f: Unit) -> float:
	var s := -f.anchor.distance_to(u.anchor) * 0.25 + (75.0 - f.morale) * 0.9
	if f.kind == Unit.Kind.ART: s += 25.0
	if (u.anchor - f.anchor).normalized().dot(f.face) < 0.3: s += 25.0
	if f.state == Unit.St.MELEE: s += 15.0
	if f.kind == Unit.Kind.CAV: s -= 30.0   # chasing horsemen across the field wins nothing
	if _steady(f): s -= maxf(0.0, _climb(u, f)) * 2.0
	if u.heavy() and f.kind == Unit.Kind.INF: s += maxf(0.0, Config.SHAKEN - f.morale) * 0.6 + (15.0 if f.n < f.start_n * 0.7 else 0.0)
	elif u.kind == Unit.Kind.CAV and _steady(f) and not f.open: s -= 15.0   # hussars leave steady lines to the dragoons
	if u.kind == Unit.Kind.CAV and f.open: s += 25.0   # skirmishers in the open are what horsemen dream of
	return s

## Tired horses go behind the line, hussars run down broken units, dragoons go for lines about to break.
func _horsemen(u: Unit) -> Dictionary:
	# (hussars on their way round a flank may still turn to an easier prey)
	var riding := u.state == Unit.St.FLANK and not u.heavy() and u.foe != null and u.gap(u.foe) > 60.0
	if not riding and not u.state in [Unit.St.HOLD, Unit.St.GUARD, Unit.St.SKIRMISH, Unit.St.MOVE]:
		return {}
	if u.tired > Config.GENERAL_SPENT and not riding:
		var e := _nearest(u.anchor, false, true)
		if u.state == Unit.St.MOVE or e.is_empty() or u.anchor.distance_to(e.at) > 170.0:
			return {}
		var line := _line()
		var c := _middle(line) if not line.is_empty() else u.anchor
		var at := (c - line_face * 70.0 + Vector2(-line_face.y, line_face.x) * signf((u.anchor - c).dot(Vector2(-line_face.y, line_face.x))) * 60.0).clamp(Vector2(-340, -290), Vector2(340, 290))
		return {type = "goto", at = at, face = line_face} if at.distance_to(u.anchor) > 40.0 else {}
	if u.morale < 45.0 or u.loose_t > 0.0:
		return {}
	var best: Unit
	if not u.heavy():
		if side == 1 and randf() > Config.ENEMY_CHASES[Config.level]:
			return {}
		var bd: float = Config.GENERAL_HUNTS * (Config.ENEMY_CHASES[Config.level] if side == 1 else 1.0)
		for f: Unit in runners:
			var d := f.anchor.distance_to(u.anchor)
			if d < bd and f.fleeing() and f.n > f.start_n * Config.CHASE_FINISHED and not _in_sight().any(func(k: Dictionary) -> bool: return (k.at as Vector2).distance_to(f.anchor) < Config.GENERAL_LONELY):
				bd = d
				best = f
		return {type = "charge", foe = best} if best else {}
	if engaged_t < 0.0:
		return {}
	var bs := 170.0
	for k: Dictionary in _in_sight():
		var f: Unit = k.u
		if f.kind == Unit.Kind.INF and f.form != Unit.Form.SQUARE and f.morale < Config.GENERAL_BREAKS and f.anchor.distance_to(u.anchor) < bs:
			bs = f.anchor.distance_to(u.anchor)
			best = f
	return {type = "charge", foe = best} if best else {}

# ---------------------------------------------------------------- the general himself

func _ride(g: General) -> void:
	# stay behind the centre, move up to units that are wavering
	var c := Vector2.ZERO
	var k := 0
	var worst: Unit
	for u: Unit in battle.units:
		if _own(u) and u.active() and u.kind == Unit.Kind.INF and not u.is_reserve:
			c += u.anchor
			k += 1
			if u.morale < 50.0 and (worst == null or u.morale < worst.morale):
				worst = u
	if k == 0:
		g.wish = Vector2.ZERO
		return
	var at := c / k - line_face * 45.0
	if worst:
		at = worst.anchor - worst.face * 17.0
	var d := at - g.pos
	g.wish = d.normalized() if d.length() > 7.0 else Vector2.ZERO
	g.gallop = d.length() > 45.0
	if worst and worst.anchor.distance_to(g.pos) < 35.0:
		g.speech()

# ---------------------------------------------------------------- one unit at a time

func _decide(u: Unit) -> Dictionary:
	if _busy(u) or t - float(last.get(u, -99.0)) < 6.0 or u.state in [Unit.St.MELEE, Unit.St.PURSUE, Unit.St.BREAK] or _pending(u):
		return {}
	if u.is_reserve and not raised.has(u):
		return _reserve(u)
	match u.kind:
		Unit.Kind.CAV: return _cavalry(u)
		Unit.Kind.ART: return _guns(u)
	return _company(u)

## Is an order still on its way to this unit?
func _pending(u: Unit) -> bool:
	var net: SignalNet = battle.nets[me]
	return not u.orders.is_empty() or net.msgs.any(func(m: Dictionary) -> bool: return m.to.has(u)) or net.riders.any(func(r: Dictionary) -> bool: return r.u == u)

func _eyes() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for k: Dictionary in known:
		if out.size() < 6: out.append(k.at)
	return out if out.size() > 0 else plan.likely_eyes()

func _reserve(u: Unit) -> Dictionary:
	if u.state != Unit.St.HOLD:
		return {}
	var line := _line()
	if line.is_empty():
		raised[u] = true
		return {}
	# within reach of the line, and out of sight if the ground allows it
	var c := _middle(line)
	var r := Vector2(-line_face.y, line_face.x)
	var wing := signf((u.anchor - c).dot(r))
	var want := c - line_face * 70.0 + r * wing * 35.0
	if want.distance_to(u.anchor) < 50.0 or (phase == Phase.FORM and t < 12.0):
		return {}
	var spot := plan.wait_spot(want, 40.0, _eyes())
	return {type = "goto", at = spot, face = line_face} if spot.distance_to(u.anchor) > 25.0 else {}

func _guns(u: Unit) -> Dictionary:
	if guns_placed or u.state != Unit.St.HOLD or t < 6.0 or not u.at_guns():
		return {}
	guns_placed = true
	if t > 30.0 or u.under_fire < 10.0:
		return {}
	var at := plan.battery_spot(u.anchor, line_at, 5, 70.0)
	return {type = "goto", at = at, face = fwd} if at.distance_to(u.anchor) > 10.0 else {}

func _cavalry(u: Unit) -> Dictionary:
	var now := _horsemen(u)
	if not now.is_empty() or u.tired > Config.GENERAL_SPENT:
		return now
	if scout == null or not scout.active():
		scout = u
		scouting = false
	if u == scout:
		var o := _scouting(u)
		if not o.is_empty() or scouting:
			return o
	var e := _nearest(u.anchor, false, true)
	# one unit guards the infantry against your cavalry, the other looks for a flank
	var foe_cav: bool = known.any(func(k: Dictionary) -> bool: return k.u.kind == Unit.Kind.CAV)
	var others := _all(Unit.Kind.CAV).size() > 1
	if (u != scout or ambush != null) and (foe_cav or (others and phase != Phase.FIGHT)) and t < cav_at + 110.0:
		return {type = "counter"} if foe_cav and t > 32.0 and u.state == Unit.St.HOLD and not u.guard else _keep_up(u)
	if e.is_empty():
		return _keep_up(u)
	# tease your line before the real attack
	var ef: Unit = e.u
	if t > 38.0 and t < cav_at and u.state == Unit.St.HOLD and u.morale > 60.0 and ef.kind == Unit.Kind.INF and u.anchor.distance_to(ef.anchor) < 330.0:
		return {type = "skirmish", foe = ef}
	if t < cav_at:
		return _keep_up(u)
	if not u.state in [Unit.St.HOLD, Unit.St.GUARD, Unit.St.SKIRMISH] or (u.state == Unit.St.SKIRMISH and t - float(last.get(u, 0.0)) < 45.0) or u.morale < 45.0:
		return {}
	var best := _best_prey(u)
	if best and (_prey_score(u, best) > -25.0 or t > cav_at + 60.0):
		var easy := best.morale < 40.0 or best.state == Unit.St.MELEE
		if not easy and best.target == null and u.state != Unit.St.SKIRMISH:
			return {type = "skirmish", foe = best}   # nobody holds their attention yet
		return {type = "charge" if easy else "flank", foe = best}
	return {}

## Cavalry with nothing to do stays on its wing, beside and a little behind the line.
func _keep_up(u: Unit) -> Dictionary:
	if u.state != Unit.St.HOLD or t < 15.0:
		return {}
	var c := _middle(_line())
	var r := Vector2(-line_face.y, line_face.x)
	var wing := signf((u.anchor - c).dot(r))
	var want := (c + r * (wing if wing != 0.0 else 1.0) * 150.0 - line_face * 25.0).clamp(Vector2(-340, -290), Vector2(340, 290))
	if want.distance_to(u.anchor) < 60.0:
		return {}
	return {type = "goto", at = plan.wait_spot(want, 40.0, _eyes()), face = line_face}

## Nothing to see: one squadron rides to high ground, and comes back when it has found the enemy.
func _scouting(u: Unit) -> Dictionary:
	var seen := _in_sight().size()
	if scouting:
		found_t = found_t + think if seen >= 2 else (found_t + think * 0.4 if seen == 1 else 0.0)
		if found_t > 4.0 or u.morale < 45.0:
			scouting = false
			var c := _middle(_line())
			var wing := signf(u.anchor.x - c.x) if u.anchor.x != c.x else 1.0
			return {type = "goto", at = (c + Vector2(wing * 150.0, 0) - fwd * 25.0).clamp(Vector2(-340, -290), Vector2(340, 290)), face = fwd}
		if u.state != Unit.St.HOLD or t - scout_t < 12.0:
			return {}
	elif not known.is_empty() or t < 8.0 or not u.state in [Unit.St.HOLD, Unit.St.GUARD] or u.morale < 45.0:
		return {}
	# first to high ground in the middle, then deeper and deeper into the enemy's half
	scouting = true
	scout_t = t
	found_t = 0.0
	var at: Vector2
	if looks < 3:
		at = plan.lookout(u.anchor, -50.0 + looks * 55.0, 20.0 + looks * 55.0)
	else:
		at = [fwd * 200.0 + Vector2(200, 0), fwd * 200.0 + Vector2(-200, 0), Vector2(-250, 0), fwd * -150.0 + Vector2(-220, 0), fwd * -150.0 + Vector2(220, 0), Vector2(250, 0)][looks % 6]
	looks += 1
	return {type = "goto", at = at, face = fwd}

func _company(u: Unit) -> Dictionary:
	var cav: Unit = battle.cavalry_threat(u, 150.0)
	if cav and not battle.vision.sees(side, cav): cav = null
	if cav and u.target == null and u.form != Unit.Form.SQUARE:
		return {type = "square"}
	if u.form == Unit.Form.SQUARE:
		return {type = "line"} if cav == null and u.form_t > 8.0 else {}
	if u.n < u.start_n * 0.66 and reserve_cd <= 0.0:
		for r: Unit in battle.units:
			if _own(r) and r.is_reserve and r.active() and r != ambush and not raised.has(r):
				reserve_cd = 22.0
				return {type = "reserve", to = u, who = r}
	var near := _nearest(u.anchor, false, true)
	if near.is_empty() or phase != Phase.FIGHT:
		return {}
	var e: Unit = near.u
	# his light infantry works in open order, in front of a line that waits as well as one that attacks
	if u.skirmisher() and u.plan != "skirmish" and u.state == Unit.St.HOLD and u.morale > 40.0 and e.kind != Unit.Kind.CAV and (attacking or u.gap(e) < 190.0):
		return {type = "skirmish", foe = e}
	if u.plan == "skirmish" and e.morale >= 32.0: return {}
	if u.gap(e) < 60.0 and u.state == Unit.St.HOLD:
		if (e.morale < 32.0 and u.morale > 45.0) or (e.kind == Unit.Kind.ART and u.morale > 50.0):
			return {type = "charge", foe = e}
		# his grenadiers, and any company that has the upper hand, finish it with a volley and the bayonet
		var climb := maxf(0.0, _climb(u, e)) * 2.0
		if e.kind == Unit.Kind.INF and u.plan != "vcharge" and u.morale > 62.0 and u.morale > e.morale + climb + (4.0 if u.look == "grenadier" else 16.0) and u.n > e.n * 0.8 and t - float(last.get(u, 0.0)) > 20.0:
			return {type = "vcharge", foe = e}
		return {}
	if not attacking or u.morale < 30.0 or u.state != Unit.St.HOLD:
		# left behind by the line, after a square for instance: close up
		if not attacking and u.state == Unit.St.HOLD and u.target == null and places.has(u) and u.anchor.distance_to(places[u]) > 15.0:
			return {type = "goto", at = places[u], face = line_face}
		return {}
	if u.plan in ["attack", "flank"] and u.plan_foe and u.plan_foe.active():
		return {}
	var foe := _pick_foe(u)
	if foe == null:
		return {}
	# up a slope against steady men: the company at the end of the line goes round, while somebody else holds them in front
	var line := _line()
	if line.size() > 1 and (u == line[0] or u == line[-1]) and _steady(foe) and _climb(u, foe) > Config.GENERAL_STEEP:
		if line.any(func(f: Unit) -> bool: return f != u and (f.target == foe or f.plan_foe == foe)):
			return {type = "flank", foe = foe}
	return {type = "attack", foe = foe}
