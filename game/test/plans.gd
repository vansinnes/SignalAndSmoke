extends Node
# does a plan matter? the same army led in different ways against the enemy general. args: plan from to
var b
func near(u):
	return b.nearest_enemy(u, 900.0, u.anchor)
func give(u, type, foe = null):
	var o = {type = type}
	if foe: o.foe = foe
	b.nets[0].send([u], type, {u: o})
func _ready():
	var a = OS.get_cmdline_user_args(); var won = 0; var n = 0; var mine = 0; var his = 0; var firsts = 0.0; var chaoses = 0.0
	for sd in range(int(a[1]), int(a[2]) + 1):
		seed(sd); Terrain.want = Terrain.KINDS[sd % 3]; Terrain.want_seed = sd
		b = load("res://main.tscn").instantiate(); add_child(b); b.set_physics_process(false); b.set_process(false); b.player.set_process(false)
		b.begun = true; b.running = true; Config.level = 1
		if a[0] == "general":
			var c = CommanderAI.new(); c.side = 0; c.battle = b; b.ais.append(c)
		var next = 1.0; var last = {}; var first = 0.0; var chaos = 0.0
		while not b.over and b.time < 600:
			b._physics_process(1.0 / 60)
			for g in b.generals: g.step(1.0 / 60)
			if b.time > next:
				next += 2.0; plan(a[0], last)
				var busy = b.units.filter(func(u): return u.side == 0 and u.kind == 0 and not u.is_reserve and (u.state == 3 or u.target != null and u.under_fire < 5.0)).size()
				if first == 0.0 and busy >= 1: first = b.time
				if chaos == 0.0 and busy >= 3: chaos = b.time
		firsts += first; chaoses += chaos
		won += int(b.winner == 0); n += 1
		for u in b.units:
			if u.side == 0: mine += u.losses
			else: his += u.losses
		b.free()
	print("PLAN %s won %d of %d, lost %d, enemy lost %d; first company in the fight after %d s, three of them after %d s" % [a[0], won, n, mine / n, his / n, firsts / n, chaoses / n])
	get_tree().quit()
func plan(p, last):
	if p == "general" or p == "nothing" or not b.generals[0].up(): return
	var us = b.units.filter(func(u): return u.side == 0 and u.active())
	for u in us:
		if b.time - last.get(u, -99.0) < 12.0 or u.state in [2, 3]: continue
		var e = near(u); if e == null: continue
		if p == "rush":   # everybody straight at the nearest enemy
			if u.kind == 1: give(u, "charge", e); last[u] = b.time
			elif u.kind == 0 and u.state == 0: give(u, "charge" if u.gap(e) < 80 else "attack", e); last[u] = b.time
		elif p == "hold+flank":   # let them come, feed the line, horse guards first and then takes pinned lines in the side
			if u.kind == 0 and u.is_reserve:
				var weak = null
				for f in us: if f.kind == 0 and not f.is_reserve and f.n < 80 and (weak == null or f.n < weak.n): weak = f
				if weak: b.nets[0].send([u], "reserve", {u: {type = "reserve", to = weak}}); last[u] = b.time
			elif u.kind == 0 and u.state == 0 and u.gap(e) < 60 and e.kind == 0 and e.morale < 50 and u.morale > 55: give(u, "vcharge", e); last[u] = b.time
			elif u.kind == 1:
				var t = null; var s = -1e9
				for f in b.units:
					if f.side == 1 and f.active() and f.kind == 0 and f.form != 2 and f.target != null:
						var q = 80.0 - f.morale - f.anchor.distance_to(u.anchor) * 0.15 + (30.0 if absf(f.anchor.x) > 60.0 else 0.0)
						if q > s: s = q; t = f
				if t and u.morale > 45 and u.state in [0, 6]: give(u, "flank", t); last[u] = b.time
				elif u.state == 0 and not u.guard: give(u, "counter"); last[u] = b.time
	if p == "hold+flank":   # the general rides to whoever wavers
		var g = b.generals[0]; var w = null
		for u in us: if u.kind == 0 and u.morale < 60 and (w == null or u.morale < w.morale): w = u
		var at = (w.anchor - w.face * 20.0) if w else Vector2(0, 125)
		g.wish = (at - g.pos).normalized() if at.distance_to(g.pos) > 6.0 else Vector2.ZERO; g.gallop = at.distance_to(g.pos) > 40.0
		if w and w.anchor.distance_to(g.pos) < 45: g.speech()
