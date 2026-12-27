extends "res://test/farm.gd"
# what each side sees: hills, smoke, groves, grace time, hidden enemies, hunting for someone who left
func flat(hills := []):
	# an empty table of a field, with only the hills we ask for: [x, z, height, width]
	Terrain.H.fill(0.0); Terrain.woods.clear()
	for j in 201: for i in 201: for h in hills:
		var d = Vector2(-400 + i * 4 - h[0], -400 + j * 4 - h[1]).length_squared()
		Terrain.H[j * 201 + i] += h[2] * exp(-d / h[3])
	b.nets[0].post = Vector2(300, 300); b.nets[1].post = Vector2(300, -300); b.nets[0].post_down = 999.0; b.nets[1].post_down = 999.0
	b.smoke.base_speed = 0.0; b.smoke.density.fill(0.0)
	for g in b.generals: g.pos = Vector2(370, 320 if g.side == 0 else -320); g.fpos = g.pos   # in charge, but too far off to see
func pair(list, at, hills := []):
	var us = setup(list, at); flat(hills); us.map(func(x): x.may_turn = false; x.hold_fire = true); b.vision.spotted_at.clear(); b.vision.known = [{}, {}] as Array[Dictionary]; b.start_men = [100, 100]; b.vision.look_now()
	return us
func _ready():
	RenderingServer.render_loop_enabled = false
	var N = Vector2(0, -1); var S = Vector2(0, 1); var hill = [[0, 0, 12, 1600]]
	# hills
	var us = pair([1, 11], [[Vector2(0, 90), N], [Vector2(0, -90), S]]); var v = b.vision
	ok("open ground: both see each other at 180 m", v.sees(0, us[1]) and v.sees(1, us[0]) and us[1].visible)
	us = pair([1, 11], [[Vector2(0, 90), N], [Vector2(0, -90), S]], hill); v = b.vision
	ok("behind a hill: hidden, not drawn, never seen", not v.sees(0, us[1]) and not v.sees(1, us[0]) and not us[1].visible and us[0].visible and v.last_seen(0, us[1]).is_empty())
	ok("queries know nothing", b.nearest_enemy(us[0], 900.0, us[0].anchor) == null and b.assess(us[0]).who == null and b.nearest_enemy_dist(us[0]) == 999.0)
	us[0]._apply({type = "goto", at = Vector2(0, -20), face = N}); var when = -1.0
	while b.time < 90 and when == -1.0: run(0.2); when = us[0].anchor.y if us[1].visible else -1.0
	ok("he appears when we are up the hill, at %.0f m from the top" % when, us[1].visible and when > -20 and when < 45)
	# last seen place and grace time
	var spot = us[1].anchor; var hidden = -1.0; put(us[0], Vector2(0, 90), N); var t = b.time
	ok("still seen right after", v.sees(0, us[1]))
	while b.time < t + 5 and hidden < 0: run(0.1); hidden = b.time - t if not v.sees(0, us[1]) else -1.0
	ok("lost after %.1f s, last place remembered (off by %.1f m)" % [hidden, v.last_seen(0, us[1]).at.distance_to(spot)], hidden > 1.0 and hidden < 2.4 and v.last_seen(0, us[1]).at.distance_to(spot) < 0.5 and not us[1].visible)
	put(us[1], Vector2(60, -90), S); run(1); ok("he moves unseen, memory stays", v.last_seen(0, us[1]).at.distance_to(spot) < 0.5)
	# out of range, contact, general's eyes
	us = pair([1, 11], [[Vector2(0, 230), N], [Vector2(0, -230), S]]); ok("460 m is too far", not b.vision.sees(0, us[1]))
	us = pair([1, 11], [[Vector2(0, 12), N], [Vector2(0, -12), S]], [[0, 0, 12, 40]]); ok("24 m apart nobody hides", b.vision.sees(0, us[1]) and b.vision.sees(1, us[0]))
	us = pair([1, 11], [[Vector2(0, 90), N], [Vector2(0, -90), S]], hill); b.generals[0].pos = Vector2(0, 5); b.vision.look_now(); ok("the general on the hill sees him", b.vision.sees(0, us[1]))
	b.generals[0].hurt(200.0); run(2.5); ok("not once he is down", not b.vision.sees(0, us[1]))
	us = pair([1, 11], [[Vector2(0, 90), N], [Vector2(0, -90), S]], hill); b.nets[0].post = Vector2(0, 5); b.nets[0].post_down = 0.0; b.vision.look_now(); ok("the signal post sees him", b.vision.sees(0, us[1]))
	# the enemy general and his staff
	us = pair([1], [[Vector2(0, 90), N]], hill); b.generals[1].pos = Vector2(0, -90); b.nets[1].post = Vector2(10, -90); b.nets[1].post_down = 0.0; b.vision.look_now()
	ok("enemy general and signalman hidden, the tower not", not b.generals[1].visible and not b.nets[1].figure.visible and b.nets[1].tower.visible)
	put(us[0], Vector2(0, 0), N); run(1); ok("and seen from the top", b.generals[1].visible and b.nets[1].figure.visible)
	# smoke
	us = pair([1, 11], [[Vector2(0, 70), N], [Vector2(0, -70), S]])
	for x in range(-80, 81, 5): b.smoke.thicken(Vector2(x, 0), 0.5)
	b.vision.look_now(); ok("thin smoke does not hide", b.vision.sees(0, us[1]) and b.vision._find_unit(us[1], 0))
	for x in range(-80, 81, 5): b.smoke.thicken(Vector2(x, 0), 2.0); b.smoke.thicken(Vector2(x, 6), 2.0)
	run(2.5); ok("thick smoke hides", not b.vision.sees(0, us[1]))
	us[0].anchor.y = 45.0; us[1].anchor.y = -45.0; us[1].fired_t = b.time; ok("muzzle flashes at 90 m show through it", b.vision._find_unit(us[1], 0))
	# grove
	us = pair([1, 11], [[Vector2(0, 90), N], [Vector2(0, -60), S]]); Terrain.woods.append(Vector3(0, -60, 30)); v = b.vision
	ok("in a grove 150 m off: hidden", not v._find_unit(us[1], 0)); us[1].fired_t = b.time; ok("until he fires", v._find_unit(us[1], 0)); us[1].fired_t = -99.0
	put(us[0], Vector2(0, -20), N); ok("or we come to 40 m", v._find_unit(us[1], 0)); put(us[0], Vector2(0, 160), N); us[1].fired_t = b.time; ok("220 m is too far to place the shots", not v._find_unit(us[1], 0))
	flat(hill); Terrain.woods.append(Vector3(0, -60, 30)); put(us[0], Vector2(0, 60), N); us[1].fired_t = b.time; ok("a hill still hides him when he fires", not v._find_unit(us[1], 0)); Terrain.woods.clear()
	# targets
	us = pair([1, 11], [[Vector2(0, 40), N], [Vector2(0, -40), S]], [[0, 0, 14, 300]]); ok("no musket target behind a hill", b.pick_target(us[0]) == null); flat(); b.vision.look_now(); ok("a target once it is seen", b.pick_target(us[0]) == us[1])
	us = pair([7, 11, 1], [[Vector2(0, 110), N], [Vector2(0, -90), S], [Vector2(0, 150), N]]); var gun = us[0]; gun.prefer = us[1]; ok("battery sees its target", b.pick_target(gun) == us[1])
	flat(hill); run(3); ok("battery loses a target it can't see", gun.target == null and gun.prefer == us[1]); run(22); ok("and gives up on it", gun.prefer == null)
	# ordered to attack someone who disappears
	for q in [[1, "attack", 11], [1, "charge", 11], [1, "vcharge", 11], [5, "charge", 11], [5, "flank", 11], [5, "skirmish", 11]]:
		us = pair([q[0], q[2]], [[Vector2(0, 90), N], [Vector2(0, -60), S]]); us[0]._apply({type = q[1], foe = us[1]}); run(3)
		put(us[1], Vector2(-380, -400), S); b.vision.spotted_at.clear(); var a = us[0]; var near = 999.0; var done = -1.0; var lost = null
		while b.time < 260 and done < 0:
			run(0.5); near = minf(near, a.anchor.distance_to(Vector2(0, -60)))
			if not b.vision.sees(0, us[1]): lost = true
			put(us[1], Vector2(-380, -400), S)
			if lost and a.state in [0, 6] and a.plan_foe == null and a.foe == null: done = b.time
		ok("%s by %s: went to the last seen place (%.0f m), stopped at %.0f s" % [q[1], a.uname, near, done], done > 0 and near < 16)
	# an order against someone nobody ever saw
	us = pair([1, 11], [[Vector2(0, 90), N], [Vector2(0, -200), S]], hill); us[0]._apply({type = "attack", foe = us[1]}); run(5); ok("attack on someone never seen: goes to look", us[0].state == 1 and us[0].goal.y < 0)
	us = pair([1, 11], [[Vector2(0, 90), N], [Vector2(0, -90), S]], hill); us[0]._apply({type = "attack"}); run(1); ok("attack with nobody in sight: stays", us[0].state == 0 and us[0].plan == "hold")
	# news
	us = pair([1, 11, 12], [[Vector2(0, 90), N], [Vector2(0, -90), S], [Vector2(60, -90), S]], hill); us[1].rout(); var heard = func(): return b.hud.lines.any(func(l): return "is running" in l.t)
	ok("the rout of a hidden unit is not told", not heard.call()); flat(); b.vision.look_now(); us[2].rout(); ok("one we see is", heard.call())
	us = pair([1, 11, 12], [[Vector2(0, 90), N], [Vector2(0, -90), S], [Vector2(60, -90), S]], hill)
	b.over = true; b.vision.look_now(); ok("everything shows when it is over", us[2].visible and us[1].visible and b.generals[1].visible and b.vision.sees(0, us[2]))
	# deployment
	b.free(); b = null; Terrain.want = "hills"; Terrain.want_seed = 7; b = load("res://main.tscn").instantiate(); add_child(b); b.set_process(false); b.set_physics_process(false)
	var e = b.units.filter(func(x): return x.side == 1); print("INFO hills 7 before the battle: %d of 10 enemy units in view, you show %d" % [e.filter(func(x): return x.visible).size(), 10 - e.size() + b.units.filter(func(x): return x.side == 0 and x.in_view).size()])
	ok("same rule for drawn and seen", e.all(func(x): return x.visible == x.in_view) and b.units.all(func(x): return x.side == 1 or x.visible))
	b.deploying = true; var m = b.units.filter(func(x): return x.side == 1 and not x.in_view)
	b.nets[0].post_down = 9.0
	for x in b.units: if x.side == 0: x.anchor = Vector2(-380 + x.key, 390)
	b.generals[0].pos = Vector2(-380, 390); b.vision.look_now(); ok("deployment: nothing seen, nothing remembered", e.all(func(x): return x.visible == x.in_view) and b.vision.known[0].keys().all(func(x): return x.in_view)); print("INFO %d were hidden before" % m.size())
	# who sees how much at the start of a battle
	for kind in ["plains", "hills", "farmland"]:
		var tot = 0; var no_post = 0; var kk = 0
		for sd in 6:
			b.free(); Terrain.want = kind; Terrain.want_seed = 100 + sd; b = load("res://main.tscn").instantiate(); add_child(b); b.set_physics_process(false); b.set_process(false)
			for x in b.units: tot += int(x.in_view); kk += 1
			b.nets[0].post_down = 9.0; b.nets[1].post_down = 9.0; b.vision.spotted_at.clear(); b.vision.look_now()
			for x in b.units: no_post += int(x.in_view)
		print("INFO %s at the start: %d%% of the units in view, %d%% without the signal posts" % [kind, 100 * tot / kk, 100 * no_post / kk])
	# cost
	for kind in ["plains", "hills", "farmland"]:
		b.free(); Terrain.want = kind; Terrain.want_seed = 103; b = load("res://main.tscn").instantiate(); add_child(b); b.set_physics_process(false); b.set_process(false); b.running = true
		var a = CommanderAI.new(); a.side = 0; a.battle = b; b.ais.append(a); var sum = 0.0; var worst = 0.0; var c = 0; var seen = 0; var all = 0; var whole = 0.0
		while b.time < 90:
			var t0 = Time.get_ticks_usec(); b._physics_process(1.0 / 60); whole += Time.get_ticks_usec() - t0
			for g in b.generals: g.step(1.0 / 60)
			t0 = Time.get_ticks_usec(); b.vision.step(1.0 / 60); var us_ = Time.get_ticks_usec() - t0; sum += us_; worst = maxf(worst, us_); c += 1
			if c % 60 == 0: for x in b.units: seen += int(x.in_view); all += 1
		print("INFO %s: vision %.3f ms per step, worst %.2f, whole step %.2f ms, units in view %d%%" % [kind, sum / c / 1000.0, worst / 1000.0, whole / c / 1000.0, 100 * seen / all])
	get_tree().quit()
