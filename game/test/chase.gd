extends "res://test/farm.gd"
# riding down broken units: how many fall, when the riders stop, orders, sums
const N := Vector2(0, -1)
const S := Vector2(0, 1)
## A company of theirs breaks at 0,0 and runs north. The riders (or nobody) are close behind.
func hunt(rider, men := 80, back := 20.0):
	var list = [11] if rider < 0 else [11, rider]
	var us = setup(list, [[Vector2(0, 0), S], [Vector2(0, back), N]].slice(0, list.size())); var inf = us[0]
	b.nets[0].post_down = 999.0; b.nets[1].post_down = 999.0; b.smoke.base_speed = 0.0
	b.start_men = [100, 100]; b.over = false
	while inf.n > men: inf.kill(randi() % inf.n, Vector2(0, 40))
	inf.kills_total = 0; b.vision.look_now()
	return us
func sums():
	var lost = [0, 0]; var killed = [0, 0]
	for u in b.units: lost[u.side] += u.losses; killed[u.side] += u.kills_total
	return [lost, killed]
func _ready():
	RenderingServer.render_loop_enabled = false
	if DisplayServer.get_name() != "headless": await pictures(); get_tree().quit(); return
	var res = {}
	for q in [["hussars", 5], ["dragoons", 6], ["nobody", -1]]:
		var lost = 0; var rally = 0; var far = 0.0; var tir = 0.0; var fin = 0; var secs = 0.0; var stopped = 0; var top = 0.0
		for k in 12:
			var us = hunt(q[1]); var inf = us[0]; var l0 = inf.losses; var c = us[1] if q[1] >= 0 else null
			if c: c.foe = inf; c.state = 2; c.charge_t = 3.0
			inf.rout(); run(0.2)
			if c and k == 0: ok("%s go after them by themselves (state %d)" % [q[0], c.state], c.state == 9)
			var from = c.anchor if c else Vector2.ZERO; var tt = b.time; var max_d = 0.0; var done = false
			while b.time < tt + 110 and not inf.gone and inf.broke_count == 1 and inf.state == 4:
				run(0.5)
				if c and c.state == 9: max_d = maxf(max_d, c.anchor.distance_to(from)); secs += 0.5; top = maxf(top, c.pace())
				if c and c.state != 9 and not done: done = true; tir += c.tired; stopped += 1
			if c and not done: tir += c.tired
			lost += inf.losses - l0; rally += int(inf.state != 4 and not inf.gone); fin += int(inf.finished); far += max_d
		res[q[0]] = lost / 12.0
		print("INFO chased by %s: %.1f of 80 men lost, rallied %d of 12, cut to pieces %d, chase %.0f m in %.0f s, tired %.2f, top speed %.1f" % [q[0], lost / 12.0, rally, fin, far / 12, secs / 12, tir / 12, top])
	ok("light kills clearly more than heavy (%.1f times)" % (res.hussars / res.dragoons), res.hussars > res.dragoons * 1.6 and res.nobody == 0.0)
	# stopping before a steady line
	for r in [5, 6]:
		var us = setup([11, r, 12], [[Vector2(0, 0), S], [Vector2(0, 25), N], [Vector2(0, -120), S]]); us[2].hold_fire = true; us[2].may_turn = false; us[0].hold_fire = true
		us[0].rout(); us[1].begin_pursuit(us[0]); var near = 999.0; var saw = -1.0
		while b.time < 40: run(0.25); near = minf(near, us[1].gap(us[2])); saw = b.time if saw < 0 and us[1].state != 9 else saw
		ok("%s stop before a steady line: nearest %.0f m, stopped after %.0f s, state %d" % [us[1].uname, near, saw, us[1].state], near > 35 and saw > 0 and us[1].state != 9 and us[1].broke_count == 0)
	# told to hold: nobody rides
	for t in ["stand", "counter"]:
		var us = hunt(5); us[1]._apply({type = t}); us[1].foe = us[0]; us[1].state = 3; us[0].rout(); run(1); ok("after %s they stay" % t, us[1].state in [0, 6])
	# recall by order
	for r in [5, 6]:
		var us = hunt(r, 120); us[0].rout(); us[1].begin_pursuit(us[0]); run(3); us[1].orders.append({o = {type = "goto", at = Vector2(0, 90), face = N}, t = 0.0}); var t0 = b.time
		while us[1].state == 9 and b.time < t0 + 20: run(0.1)
		var w = b.time - t0; ok("%s obey after %.1f s" % [us[1].uname, w], us[1].state == 1 and w > 2.5 and w < 6.0 and us[1].goal.y > 80)
	# the player points at a running unit
	for t in ["charge", "flank"]:
		var us = hunt(5, 120, 80.0); us[0].rout(); run(0.5); b.generals[0].pos = Vector2(0, 90); b.player.selected.assign([us[1]])
		b.player.look_at_ground = us[0].anchor
		b.player.cam.position = Terrain.v3(us[1].anchor, 6.0); b.player.cam.look_at(Terrain.v3(us[0].anchor, 1.5))
		ok("crosshair finds the runners", b.player.looked_foe() == us[0] and b.player.looked_foe(false) == null)
		b.player.order(t); run(6); ok("%s against them: rides them down (state %d)" % [t, us[1].state], us[1].state == 9 and us[1].foe == us[0]); run(30); print("INFO they lost ", us[0].losses)
	var us3 = hunt(5, 120, 80.0); us3[0].rout(); b.player.selected.assign([b.units[1]]); b.player.look_at_ground = us3[0].anchor; ok("infantry can't aim at them", b.player._near_enemy(us3[0].anchor, 45.0) == null and b.player.looked_foe() == null)
	# without a general the hussars go by themselves, tired ones don't
	for tir in [0.0, 0.8]:
		var us = hunt(5, 120, 70.0); us[0].rout(); b.generals[0].hurt(200.0); us[1].tired = tir; us[1].mind_t = 0.0; run(2)
		ok("no general, tired %.1f: state %d" % [tir, us[1].state], (us[1].state == 9) == (tir == 0.0))
	# caught in loose order
	for loose in [false, true]:
		var won = 0; var lost = 0; var theirs = 0
		for k in 8:
			var us = setup([11, 5, 15], [[Vector2(0, 0), S], [Vector2(0, 25), N], [Vector2(-90, 0), Vector2(1, 0)]])
			us[0].rout()
			if loose: us[1].begin_pursuit(us[0]); run(3)
			else: us[1].leash = true; us[0].gone = true
			us[2].begin_charge(us[1])
			while b.time < 60 and us[1].broke_count + us[2].broke_count == 0: run(0.5)
			won += int(us[2].broke_count > 0); lost += us[1].losses; theirs += us[2].losses
		print("INFO countercharged %s: held %d of 8, lost %d, attackers lost %d" % ["in pursuit" if loose else "in good order", won, lost / 8, theirs / 8])
	# falling back in good order with cavalry behind them
	for r in [5, 6]:
		var t = 0.0; var hit = 0; var sq = 0
		for k in 6:
			var us = setup([11, r], [[Vector2(0, 0), N], [Vector2(0, 100), N]]); us[0].hold_fire = true; us[0]._apply({type = "goto", at = Vector2(0, -80), face = N}); us[1]._apply({type = "charge", foe = us[0]})
			while b.time < 40 and us[1].state == 2 and us[0].form != 2: run(0.1); us[0].alarm = -9.0
			t += b.time; hit += int(us[1].state in [3, 8]); sq += int(us[0].form == 2)
		print("INFO %s against a company marching away, 100 m: contact or square after %.1f s, caught %d, square %d of 6" % [["hussars", "dragoons"][r - 5], t / 6, hit, sq])
	# whole battles: sums and errors. Also what the cavalry did
	if OS.get_environment("QUICK") != "": get_tree().quit(); return
	for q in [["plains", 4], ["hills", 5], ["farmland", 6]]:
		seed(q[1]); if b: b.free()
		Terrain.want = q[0]; Terrain.want_seed = q[1]; b = load("res://main.tscn").instantiate(); add_child(b)
		b.set_physics_process(false); b.set_process(false); b.player.set_process(false); b.running = true; b.begun = true
		var a = CommanderAI.new(); a.side = 0; a.battle = b; b.ais.append(a); var chases = [0, 0]; var was = {}; var t0 = Time.get_ticks_usec()
		while not b.over and b.time < 600:
			run(0.25)
			for u in b.units:
				if u.state == 9 and not was.get(u, false): chases[u.side] += 1
				was[u] = u.state == 9
		var x = sums(); var men = [0, 0]; for u in b.units: men[u.side] += u.n + u.losses
		x[1][0] += b.generals[0].kills; x[1][1] += b.generals[1].kills
		ok("%s: over at %d s, winner %d, chases %s, lost %s, killed %s, cut to pieces %d, %.1f ms a step" % [q[0], b.time, b.winner, chases, x[0], x[1], b.units.filter(func(u): return u.finished).size(), (Time.get_ticks_usec() - t0) / 1000.0 / (b.time * 60)], x[0][0] == x[1][1] and x[0][1] == x[1][0] and men[0] == b.start_men[0] and men[1] == b.start_men[1])
	get_tree().quit()
func pictures():
	seed(3); var us = hunt(5, 110); var inf = us[0]; inf.rout(); us[1].begin_pursuit(inf); run(6)
	var c = us[1].anchor; print("INFO flat ", Array(inf.fire_at).filter(func(t): return t > 0).size(), " lost ", inf.losses)
	await snap("c1", Vector3(c.x + 20, 5.0, c.y - 16), Vector3(c.x, 0.8, c.y), 50)
	run(4); c = us[1].anchor
	await snap("c2", Vector3(c.x + 8, 2.4, c.y - 9), Vector3(c.x, 0.9, c.y), 50)
