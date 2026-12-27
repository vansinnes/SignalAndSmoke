extends "res://test/look.gd"
# fences, cover, gun crews on foot, volley and charge, pointing out where to march
func fence(a, c, stone := false):
	var r = RandomNumberGenerator.new(); r.seed = 1
	Terrain._fence(r, a, c, stone, false)
	for k in Terrain.FP[-1].size(): Terrain.FP[-1][k] = 1
	b.scenery._fences(r)
func setup(list, at):
	fresh(); var us = list.map(func(i): return b.units[i]); only(us)
	for i in us.size():
		put(us[i], at[i][0], at[i][1])
		for g in us[i].guns.size(): us[i].guns[g].pos = us[i].gun_slot(g); us[i].guns[g].face = us[i].face
	return us
func _ready():
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	var vis = DisplayServer.get_name() != "headless"
	var N = Vector2(0, -1); var S = Vector2(0, 1)
	if vis: await pictures(); get_tree().quit(); return
	# crossing a fence
	for q in [[1, 0.0, 14.0], [5, 0.0, 8.0]]:
		var u = setup([q[0]], [[Vector2(0, 40), N]])[0]; fence(Vector2(-60, 20), Vector2(60, 20)); Terrain.FP[-1].fill(1)
		var jumped = {}; var walked = 0; var prev = u.pos.duplicate(); u._apply({type = "goto", at = Vector2(0, -20), face = N})
		for i in 60 * 40:
			b._physics_process(1.0/60)
			for m in u.n:
				if (prev[m].y > 20.0) != (u.pos[m].y > 20.0):
					if u.hop[m] > 0.0 or u.hop[m] > -0.06 and u.buf[m * 16 + 12] == 11.0: jumped[m] = absf(u.hop[m] - 0.35)
					else: walked += 1
			prev = u.pos.duplicate()
		var off = 0.0; for m in jumped: off += jumped[m]
		ok("%s: %d of %d jump the fence, %d walk through it, top of the jump off by %.2f s" % [u.uname, jumped.size(), u.n, walked, off / maxf(jumped.size(), 1)], jumped.size() >= u.n - 2 and walked <= 2); ok("arrived in order", u.anchor.distance_to(Vector2(0, -20)) < 1.0 and u.pos[7].distance_to(u.to_world(u.off[u.slot[7]])) < 0.6)
	# sent close to a fence they line up behind it
	var u = setup([1], [[Vector2(0, 80), N]])[0]; fence(Vector2(-60, 32), Vector2(60, 24), true); u._apply({type = "goto", at = Vector2(0, 35), face = N}); run(35)
	ok("sent near a wall: cover %.2f, %.1f m behind it" % [u.cover, (Terrain.FA[-1] - u.anchor).dot(u.face)], u.cover > 0.9)
	u = setup([1], [[Vector2(0, 80), N]])[0]; fence(Vector2(-60, 20), Vector2(60, 20)); u._apply({type = "goto", at = Vector2(0, 45), face = N}); run(25); ok("no fence within 10 m: goes exactly where told", u.anchor.distance_to(Vector2(0, 45)) < 0.6)
	# the officer uses a fence by himself
	var us = setup([1, 11], [[Vector2(0, 40), N], [Vector2(0, -60), S]]); fence(Vector2(-50, 33), Vector2(50, 33)); us[1].hold_fire = true; run(14)
	ok("officer moves up to the fence himself: cover %.2f, crouching %d" % [us[0].cover, Array(us[0].anim).count(13.0)], us[0].cover > 0.6)
	var none = setup([1], [[Vector2(0, 40), N]])[0]; fence(Vector2(-50, 33), Vector2(50, 33)); run(14); ok("with no enemy about he stays", none.anchor.distance_to(Vector2(0, 40)) < 0.5)
	# how much it helps
	for c in ["open", "rails", "stone"]:
		var lost = 0; var they = 0
		for k in 4:
			us = setup([1, 11], [[Vector2(0, 40), N], [Vector2(0, -10), S]])
			if c != "open": fence(Vector2(-50, 39), Vector2(50, 39), c == "stone")
			for i in 45: run(1); us[0].morale = 85.0; us[1].morale = 85.0
			lost += us[0].losses; they += us[1].losses
		print("INFO 45 s at 50 m, %s: our losses %d, theirs %d" % [c, lost / 4, they / 4])
	# gunners
	us = setup([7, 11], [[Vector2(0, 40), N], [Vector2(0, -20), S]]); var gun = us[0]; gun.hold_fire = false; us[1].hold_fire = true; run(3); ok("at 57 m they serve the guns", gun.at_guns())
	put(us[1], Vector2(0, 12), S); us[1].may_turn = false; run(4); var gp = gun.guns[0].pos
	ok("at 25 m they take up muskets, form %d, %d m behind the guns" % [gun.form, gun.anchor.distance_to(gun.gun_anchor)], gun.on_foot and gun.form == 0); var l0 = us[1].losses; run(25); print("INFO 24 gunners shot %d in 25 s" % (us[1].losses - l0))
	us[1]._apply({type = "charge", foe = gun}); run(8); print("INFO charged: gunners state %s, lost %d, attackers lost %d" % ["HMCXRFGSBP"[gun.state], gun.losses, us[1].losses - l0])
	us = setup([7, 11], [[Vector2(0, 40), N], [Vector2(0, 12), S]]); gun = us[0]; us[1].hold_fire = true; run(3); us[1].gone = true; run(25); ok("danger over: back at the guns", gun.at_guns() and gun.form == 3 and gun.anchor.distance_to(Vector2(0, 40)) < 0.5); run(20)
	# a gun drives through a fence
	us = setup([7], [[Vector2(0, 60), N]]); fence(Vector2(-60, 50), Vector2(60, 50)); us[0]._apply({type = "goto", at = Vector2(0, 35), face = N}); run(25); ok("guns break %d panels" % Array(Terrain.FP[-1]).count(0), Array(Terrain.FP[-1]).count(0) in range(4, 13))
	# volley and charge
	for k in 3:
		us = setup([1, 11], [[Vector2(0, 90), N], [Vector2(0, -10), S]]); us[0]._apply({type = "vcharge", foe = us[1]}); var ev = []; var last = -1; var loaded = 0; var at_charge = 0; var went = -1.0
		for i in 60 * 75:
			b._physics_process(1.0/60)
			if us[0].plan == "vcharge" and us[0].salvo != last: last = us[0].salvo; ev.append("%s at %d m (%.0f s)" % [["closing", "ready", "volley"][last], us[0].gap(us[1]), b.time]); if last == 2: at_charge = us[1].losses
			if us[0].state == 2 and went < 0: went = b.time; loaded = Array(us[0].reload).filter(func(r): return r > 0.0).size(); ev.append("charge at %d m (%.0f s), %d had fired, enemy lost %d to the volley" % [us[0].gap(us[1]), b.time, loaded, us[1].losses - at_charge])
			if us[1].broke_count > 0 or us[0].broke_count > 0: break
		print("INFO vcharge ", ev, " lost ", us[0].losses, " enemy lost ", us[1].losses, " broke ", us[0].broke_count, "/", us[1].broke_count); if k == 0: ok("volley first, then the charge", went > 0 and loaded > us[0].n * 0.4)
	for w in [["fresh", 85.0, 0], ["worn", 58.0, 30]]:
		for t in ["charge", "vcharge", "attack"]:
			var won = 0; var lo = 0; var el = 0
			for k in 8:
				us = setup([1, 11], [[Vector2(0, 60), N], [Vector2(0, -10), S]]); us[1].morale = w[1]
				for i in w[2]: us[1].kill(randi() % us[1].n, Vector2(0, 60))
				us[1].morale = w[1]; var l = us[1].losses; us[0]._apply({type = t, foe = us[1]})
				while b.time < 90 and us[0].broke_count + us[1].broke_count == 0: run(0.5)
				won += int(us[1].broke_count > 0); lo += us[0].losses; el += us[1].losses - l
			print("INFO %s against a %s line from 70 m: won %d of 8, lost %d, enemy lost %d" % [t, w[0], won, lo / 8, el / 8])
	# pointing and Esc
	fresh(); u = b.units; var pl = b.player; b.generals[0].pos = Vector2(-42, 118); key(KEY_2); pl._start_placing(false); ok("time crawls while pointing", Engine.time_scale < 0.5); pl._process(0.02); pl.look_at_ground = Vector2(-42, 70)
	var e = InputEventMouseButton.new(); e.button_index = 5; e.pressed = true; pl._unhandled_input(e); e.button_index = 1; pl._unhandled_input(e); e.pressed = false; pl._unhandled_input(e); run(2.5)
	ok("click sends them there, turned %d deg" % rad_to_deg(N.angle_to(u[1].goal_face)), not pl.placing and u[1].state == 1 and u[1].goal.distance_to(Vector2(-42, 70)) < 1.0 and absf(N.angle_to(u[1].goal_face) - PI / 12) < 0.02 and pl.sent.has(u[1]))
	pl._start_placing(false); key(KEY_ESCAPE); ok("Esc 1 stops pointing", not pl.placing and pl.selected.size() == 1 and Engine.time_scale == 1.0); key(KEY_ESCAPE); ok("Esc 2 lets go of the unit", pl.selected.is_empty() and b.running); key(KEY_ESCAPE); ok("Esc 3 opens the menu", not b.running)
	get_tree().quit()
func pictures():
	var N = Vector2(0, -1); var S = Vector2(0, 1)
	var u = setup([1], [[Vector2(0, 40), N]])[0]; fence(Vector2(-60, 20), Vector2(60, 20)); u._apply({type = "goto", at = Vector2(0, -20), face = N})
	while Array(u.hop).filter(func(h): return h > 0.3 and h < 0.4).size() < 20 and b.time < 30: b._physics_process(1.0/60)
	await snap("f_hop", Vector3(u.anchor.x + 9, 1.9, 16), Vector3(u.anchor.x + 3, 1.0, 20.5), 50)
	var us = setup([1, 11], [[Vector2(0, 40), N], [Vector2(0, -45), S]]); fence(Vector2(-50, 38.9), Vector2(50, 38.9), true); us[1].hold_fire = true; run(9)
	print("INFO anims ", range(14).map(func(k): return Array(us[0].anim).count(float(k))))
	await snap("f_cover", Vector3(-20, 2.2, 34), Vector3(-10, 0.9, 40), 50)
	us = setup([5], [[Vector2(0, 50), N]]); fence(Vector2(-60, 20), Vector2(60, 20)); us[0]._apply({type = "goto", at = Vector2(0, -30), face = N})
	while Array(us[0].hop).filter(func(h): return h > 0.2 and h < 0.5).size() < 6 and b.time < 30: b._physics_process(1.0/60)
	await snap("f_cav", Vector3(us[0].anchor.x + 14, 2.0, 13), Vector3(us[0].anchor.x + 5, 1.3, 20), 50)
	us = setup([7, 11], [[Vector2(0, 40), N], [Vector2(0, 12), S]]); us[1].hold_fire = true; run(5.2)
	await snap("f_guns", Vector3(12, 3.0, 29), Vector3(0, 0.8, 44), 50)
	fresh_farm(); u = b.units; b.generals[0].pos = Vector2(0, 122); b.generals[0].fpos = Vector2(3, 124); run(1); b.generals[0].step(0.01); b.player.pick(3, false); b.player.yaw = 0.0; b.player._start_placing(false); b.frozen = true
	for i in 12: b.player._process(0.2); OS.delay_msec(60)
	b.hud.visible = true; await snap("f_place", null, null, 0)
func fresh_farm():
	if b: b.free()
	Terrain.want = "farmland"; Terrain.want_seed = 13; b = load("res://main.tscn").instantiate(); add_child(b)
	b.set_physics_process(false); b.set_process(false); b.player.set_process(false); b.ais.clear(); b.running = true
