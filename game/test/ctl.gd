extends "res://test/tac.gd"
func press(k, down):
	var e = InputEventKey.new(); e.physical_keycode = k; e.pressed = down; b.player._unhandled_input(e)
func push(v):
	var e = InputEventMouseMotion.new(); e.relative = v; b.player._unhandled_input(e)
func wheel(v):
	press(KEY_Q, true); b.player.q_t = 1.0; b.player._process(0.02); push(v); var s = b.player.slice(); press(KEY_Q, false); return s
func aim(p):
	var pl = b.player; pl._process(0.02); pl.cam.look_at(Terrain.v3(p, 1.5)); pl.look_at_ground = p
func snap(n):
	b._process(0.2); RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.9); RenderingServer.render_loop_enabled = false
func _ready():
	var vis = DisplayServer.get_name() != "headless"
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	fresh(); var u = b.units; var pl = b.player; var g = b.generals[0]
	g.pos = Vector2(0, 130); g.fpos = Vector2(3, 132); key(KEY_3); pl.yaw = 0.0; pl.pitch = -0.05; run(0.2); g.step(0.01)
	for i in 3: pl._process(0.2)
	if vis:
		press(KEY_Q, true); pl.q_t = 1.0; pl._process(0.02); push(Vector2(5, -120)); pl._process(0.02); await snap("c1")
		press(KEY_Q, false); b.nets[0].cancel_all()
		key(KEY_8); press(KEY_Q, true); pl.q_t = 1.0; pl._process(0.02); push(Vector2(110, 40)); pl._process(0.02); await snap("c2"); press(KEY_Q, false); b.nets[0].cancel_all()
		key(KEY_6); press(KEY_Q, true); pl.q_t = 1.0; pl._process(0.02); push(Vector2(5, -120)); pl._process(0.02); await snap("c3"); press(KEY_Q, false); b.nets[0].cancel_all()
	var names = []
	for i in 9:
		key(KEY_3); var a = -PI/2 + TAU * i / 9; b.nets[0].msgs.clear(); names.append(pl.slices[wheel(Vector2.from_angle(a) * 100)])
	ok("infantry wheel: %s" % [names], names == pl.INF_WHEEL)
	b.nets[0].msgs.clear(); for q in [[KEY_6, "CAV"], [KEY_8, "ART"], [KEY_9, "reserves"]]:
		key(q[0]); print("INFO wheel ", q[1], ": ", pl.orders_for(pl.selected))
	pl.pick(1, false); pl.pick(6, true); print("INFO wheel infantry+cavalry: ", pl.orders_for(pl.selected)); pl.pick(8, true); print("INFO wheel with guns too: ", pl.orders_for(pl.selected))
	key(KEY_3); wheel(Vector2(0, 3)); ok("letting go in the middle gives no order", b.nets[0].msgs.is_empty()); ok("time back to normal", Engine.time_scale == 1.0)
	press(KEY_Q, true); press(KEY_Q, false); ok("tap Q picks the unit looked at", pl.selected.size() == 1)
	if vis: get_tree().quit(); return
	# attack with one flick, officers do the rest
	fresh(); u = b.units; only([u[2], u[12]]); put(u[2], Vector2(0, 105), Vector2(0, -1)); put(u[12], Vector2(10, -60), Vector2(0, 1)); b.generals[0].pos = Vector2(0, 125); b.generals[0].fpos = Vector2(3, 126)
	key(KEY_3); aim(u[12].anchor); pl = b.player; pl.order("attack"); var saw = {}; var dmin = 999.0
	for i in 200:
		run(1); saw["HMCXRFGSBP"[u[2].state]] = 1; if u[2].state == 0 and u[2].target: dmin = minf(dmin, u[2].gap(u[12]))
		if u[12].broke_count > 0 or u[2].broke_count > 0: break
	print("INFO attack: states %s, fired from %d m, enemy lost %d broke %d, we lost %d broke %d, plan now %s" % [saw.keys(), dmin, u[12].losses, u[12].broke_count, u[2].losses, u[2].broke_count, u[2].plan])
	# five companies attack: do they keep a line?
	fresh(); u = b.units; var five = range(5).map(func(i): return u[i]); var foes = range(10, 15).map(func(i): return u[i]); only(five + foes)
	for i in 5: put(u[i], Vector2(-84 + i * 42, 105), Vector2(0, -1)); put(u[10 + i], Vector2(84 - i * 42, -30), Vector2(0, 1)); u[10 + i].hold_fire = true
	b.generals[0].pos = Vector2(0, 125); key(KEY_0); aim(Vector2(0, -30)); b.player.order("attack"); run(75)
	var ov = 0
	for i in 5: for j in range(i + 1, 5): ov += int(absf((u[i].anchor - u[j].anchor).dot(u[i].right())) < 24 and absf((u[i].anchor - u[j].anchor).dot(u[i].face)) < 12)
	print("INFO five attack: distances %s, overlapping pairs %d, facings off %s deg" % [range(5).map(func(i): return int(u[i].gap(u[14 - i]))), ov, range(5).map(func(i): return int(rad_to_deg(u[i].face.angle_to(Vector2(0, -1)))))])
	# infantry flank march
	fresh(); u = b.units; only([u[1], u[2], u[12]]); put(u[1], Vector2(-5, 60), Vector2(0, -1)); put(u[2], Vector2(35, 80), Vector2(0, -1)); put(u[12], Vector2(0, 0), Vector2(0, 1)); u[2]._apply({type = "flank", foe = u[12]}); run(110)
	print("INFO infantry flank: stands %d deg off the enemy front, %d m away, enemy lost %d" % [rad_to_deg(absf(u[12].face.angle_to(u[2].anchor - u[12].anchor))), u[2].gap(u[12]), u[12].losses])
	# skirmish distances
	fresh(); u = b.units; only([u[5], u[12]]); put(u[12], Vector2(0, -20), Vector2(0, 1)); put(u[5], Vector2(0, 110), Vector2(0, -1)); u[5].reload.fill(0.0); u[5]._apply({type = "skirmish", foe = u[12]})
	var fired = []; var back = []; var ph = 0
	for i in 60 * 120:
		b._physics_process(1.0/60)
		if u[5].sk_phase != ph:
			if u[5].sk_phase == 2: fired.append(int(u[5].gap(u[12])))
			if u[5].sk_phase == 0: back.append(int(u[5].gap(u[12])))
			ph = u[5].sk_phase
	print("INFO skirmish: volleys from %s m, reloading at %s m; enemy lost %d, riders lost %d" % [fired, back, u[12].losses, u[5].losses])
	# guns
	fresh(); u = b.units; var gun = u[7]; gun.hold_fire = false; ok("guns start on free targets", gun.prefer == null and gun.ammo == "auto" and not gun.hold_fire)
	only([gun, u[11], u[13]]); put(gun, Vector2(0, 100), Vector2(0, -1)); put(u[11], Vector2(-30, -60), Vector2(0, 1)); put(u[13], Vector2(150, -40), Vector2(0, 1)); for q in [u[11], u[13]]: q.hold_fire = true; q.may_turn = false
	run(60); print("INFO free: shelled near %d far %d" % [u[11].losses, u[13].losses]); var n0 = u[11].losses
	gun._apply({type = "target", foe = u[13], at = Vector2.INF}); print("INFO balls in the air when told: ", b.balls.size()); run(4); print("INFO they hit +%d" % (u[11].losses - n0)); n0 = u[11].losses
	var told := 0; var after := 0; var broke_at := -1
	for i in 70:
		var was: int = u[11].losses; var held: bool = gun.prefer == u[13]
		run(1)
		if held and gun.prefer == u[13]: told += u[11].losses - was
		else:
			after += u[11].losses - was
			if broke_at < 0: broke_at = i
	print("INFO near unit hit %d while the order stood, %d after; target finished at s %d, active %s, morale %.2f" % [told, after, broke_at, u[13].active(), u[13].morale]); ok("this target only: near +%d, far %d" % [u[11].losses - n0, u[13].losses], u[13].losses > 2 and told == 0)
	run(6); put(u[11], Vector2(-30, -110), Vector2(0, 1)); put(u[13], Vector2(100, -110), Vector2(0, 1)); gun._apply({type = "freetarget"}); gun._apply({type = "canister"}); run(5); var l1 = u[11].losses + u[13].losses; run(40); ok("canister waits at long range", u[11].losses + u[13].losses == l1)
	put(u[11], Vector2(0, 0), Vector2(0, 1)); gun.face = Vector2(0, -1); gun.goal_face = gun.face; run(40); print("INFO canister at 95 m: +%d in 40 s" % (u[11].losses + u[13].losses - l1)); l1 = u[11].losses
	gun._apply({type = "ball"}); run(40); print("INFO ball at 95 m: +%d in 40 s" % (u[11].losses - l1))
	gun._apply({type = "back"}); run(80); ok("guns fall back %d m" % (gun.anchor.y - 100), gun.anchor.y > 140); ok("still on ball", gun.ammo == "ball")
	gun._apply({type = "goto", at = Vector2(40, 120), face = Vector2(0, -1)}); run(75); ok("guns move", gun.anchor.distance_to(Vector2(40, 120)) < 1.5)
	# plain charge, infantry
	fresh(); u = b.units; only([u[1], u[11]]); put(u[1], Vector2(0, 40), Vector2(0, -1)); put(u[11], Vector2(0, -10), Vector2(0, 1)); u[1]._apply({type = "charge", foe = u[11]}); run(1); ok("infantry charges", u[1].state == 2)
	# rally reach and automatic rider
	fresh(); u = b.units; b.generals[0].pos = Vector2(0, 118)
	b.generals[0].speech(); print("INFO rally reaches %d units" % b.generals[0].saluted)
	b.generals[0].pos = Vector2(0, 170); b.nets[0].kill_post(); key(KEY_1); b.player.order("stand"); run(9); var r0 = b.nets[0].riders.size(); run(3); ok("a rider goes by himself after 10 s", r0 == 0 and b.nets[0].riders.size() == 1)
	get_tree().quit()
