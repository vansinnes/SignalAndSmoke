class_name OldGeneral extends CommanderAI
## The general as he was before he could use the ground, kept to compare with.
## The enemy general. He sends his orders through the same flag chain as you do,
## so his army also goes deaf if you smoke, shoot or ride down his signalmen.

func _init() -> void:
	advance_at = 50.0
	cav_at = 140.0

func step(dt: float) -> void:
	t += dt
	reserve_cd -= dt
	think -= dt
	var g: General = battle.generals[side]
	_ride(g)
	if think > 0.0 or battle.over or not g.up():
		return
	think = Config.ENEMY_THINKS[Config.level] if side == 1 else 1.6
	var net: SignalNet = battle.nets[side]
	if net.msgs.size() > 3:
		return
	var budget := 2
	var mine: Array = battle.units.filter(func(u: Unit) -> bool: return u.side == side and u.active())
	mine.shuffle()
	mine.sort_custom(func(a: Unit, b: Unit) -> bool: return float(last.get(a, -99.0)) < float(last.get(b, -99.0)))
	for u: Unit in mine:
		if budget <= 0:
			break
		var o := _decide(u)
		if o.is_empty():
			continue
		var type: String = o.type
		var who: Unit = o.get("who", u)
		net.send([who], type, {who: o})
		last[u] = t
		budget -= 1

func _ride(g: General) -> void:
	# stay behind the centre, move up to units that are wavering
	var c := Vector2.ZERO
	var k := 0
	var worst: Unit
	for u: Unit in battle.units:
		if u.side == side and u.active() and u.kind == Unit.Kind.INF and not u.is_reserve:
			c += u.anchor
			k += 1
			if u.morale < 50.0 and (worst == null or u.morale < worst.morale):
				worst = u
	if k == 0:
		g.wish = Vector2.ZERO
		return
	var back := Vector2(0, -1 if side == 1 else 1)
	var at := c / k + back * 45.0
	if worst:
		at = worst.anchor - worst.face * 17.0
	var d := at - g.pos
	g.wish = d.normalized() if d.length() > 7.0 else Vector2.ZERO
	g.gallop = d.length() > 45.0
	if worst and worst.anchor.distance_to(g.pos) < 35.0:
		g.speech()

func _decide(u: Unit) -> Dictionary:
	if t - float(last.get(u, -99.0)) < 6.0:
		return {}
	var e: Unit = battle.nearest_enemy(u, 900.0, u.anchor)
	if e == null or u.state == Unit.St.MELEE:
		return {}
	var d := u.gap(e)
	if u.is_reserve:
		# keep the reserves within reach of the line
		var c := Vector2.ZERO
		var k := 0
		for f: Unit in battle.units:
			if f.side == side and f.active() and f.kind == Unit.Kind.INF and not f.is_reserve:
				c += f.anchor
				k += 1
		if k > 0 and u.state == Unit.St.HOLD:
			var want := c / k + Vector2(signf(u.anchor.x) * 35.0, -70 if side == 1 else 70)
			if want.distance_to(u.anchor) > 50.0:
				return {type = "goto", at = want, face = u.face}
		elif k == 0 and u.state == Unit.St.HOLD:
			return {type = "goto", at = e.anchor - (e.anchor - u.anchor).normalized() * 55.0, face = (e.anchor - u.anchor).normalized()}
		return {}
	if u.kind == Unit.Kind.CAV:
		# one unit guards the infantry against your cavalry, the other looks for a flank
		var foe_cav: bool = battle.units.any(func(f: Unit) -> bool: return f.side != side and f.kind == Unit.Kind.CAV and f.active())
		if u.look == "dragoon" and foe_cav and t < cav_at + 110.0:
			return {type = "counter"} if t > 32.0 and u.state == Unit.St.HOLD and not u.guard else {}
		# tease your line before the real attack
		if t > 38.0 and t < cav_at and u.state == Unit.St.HOLD and u.morale > 60.0 and e.kind == Unit.Kind.INF:
			return {type = "skirmish", foe = e}
		if t < cav_at or not u.state in [Unit.St.HOLD, Unit.St.GUARD, Unit.St.SKIRMISH] or (u.state == Unit.St.SKIRMISH and t - float(last.get(u, 0.0)) < 45.0) or u.morale < 45.0:
			return {}
		var best: Unit
		var bs := -1e9
		for f: Unit in battle.units:
			if f.side == side or f.gone or f.form == Unit.Form.SQUARE:
				continue
			var s := -f.anchor.distance_to(u.anchor) * 0.25
			if f.state == Unit.St.ROUT: s += 5.0
			else: s += (75.0 - f.morale) * 0.9
			if f.kind == Unit.Kind.ART: s += 25.0
			if (u.anchor - f.anchor).normalized().dot(f.face) < 0.3: s += 25.0
			if f.state == Unit.St.MELEE: s += 15.0
			if s > bs:
				bs = s
				best = f
		if best and (bs > -25.0 or t > cav_at + 60.0):
			var easy := best.state == Unit.St.ROUT or best.morale < 40.0 or best.state == Unit.St.MELEE
			if not easy and best.target == null and u.state != Unit.St.SKIRMISH:
				return {type = "skirmish", foe = best}   # nobody holds their attention yet
			return {type = "charge" if easy else "flank", foe = best}
		return {}
	if u.kind == Unit.Kind.ART:
		return {}
	# infantry
	var cav: Unit = battle.cavalry_threat(u, 150.0)
	if cav and u.target == null and u.form != Unit.Form.SQUARE:
		return {type = "square"}
	if u.form == Unit.Form.SQUARE:
		return {type = "line"} if cav == null and u.form_t > 8.0 else {}
	if u.n < 80 and reserve_cd <= 0.0:
		for r: Unit in battle.units:
			if r.side == side and r.is_reserve and r.active():
				reserve_cd = 22.0
				return {type = "reserve", to = u, who = r}
	if d < 60.0 and u.state == Unit.St.HOLD:
		if (e.morale < 32.0 and u.morale > 45.0) or (e.kind == Unit.Kind.ART and u.morale > 50.0):
			return {type = "charge", foe = e}
		# his grenadiers, and any company that has the upper hand, finish it with a volley and the bayonet
		if e.kind == Unit.Kind.INF and u.plan != "vcharge" and u.morale > 62.0 and u.morale > e.morale + (4.0 if u.look == "grenadier" else 16.0) and u.n > e.n * 0.8 and t - float(last.get(u, 0.0)) > 20.0:
			return {type = "vcharge", foe = e}
		return {}
	if t < advance_at or u.morale < 30.0 or u.state != Unit.St.HOLD:
		return {}
	# pick the enemy straight ahead rather than bunching up
	var foe: Unit = e
	var bd := 1e9
	for f: Unit in battle.units:
		if f.side != side and f.active():
			var k := absf(f.anchor.x - u.anchor.x) * 2.0 + absf(f.anchor.y - u.anchor.y) + (60.0 if f.kind != Unit.Kind.INF or f.is_reserve else 0.0)
			if k < bd:
				bd = k
				foe = f
	if u.plan == "attack" and u.plan_foe and u.plan_foe.active():
		return {}
	return {type = "attack", foe = foe}
