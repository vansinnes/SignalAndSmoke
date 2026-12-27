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
	var names = []
	for i in 8:
		key(KEY_3); var a = -PI/2 + TAU * i / 8; b.nets[0].msgs.clear(); names.append(pl.WHEEL[wheel(Vector2.from_angle(a) * 100)][0])
	ok("eight slices: %s" % [names], names == ["attack","flank","skirmish","counter","back","stand","reserve","goto"])
	b.nets[0].msgs.clear(); key(KEY_3); wheel(Vector2(0, 3)); ok("letting go in the middle gives no order", b.nets[0].msgs.is_empty()); ok("time back to normal", Engine.time_scale == 1.0)
	press(KEY_Q, true); press(KEY_Q, false); ok("tap Q picks the unit looked at", pl.selected.size() == 1)
	if vis: get_tree().quit(); return
	# attack with one flick, officers do the rest
	fresh(); u = b.units; only([u[2], u[12]]); put(u[2], Vector2(0, 105), Vector2(0, -1)); put(u[12], Vector2(10, -60), Vector2(0, 1)); b.generals[0].pos = Vector2(0, 125); b.generals[0].fpos = Vector2(3, 126)
	key(KEY_3); aim(u[12].anchor); pl = b.player; pl.order("attack"); var saw = {}; var dmin = 999.0
	for i in 200:
		run(1); saw["HMCXRFGS"[u[2].state]] = 1; if u[2].state == 0 and u[2].target: dmin = minf(dmin, u[2].gap(u[12]))
		if u[12].broke_count > 0 or u[2].broke_count > 0: break
	print("INFO attack: states %s, fired from %d m, enemy lost %d broke %d, we lost %d broke %d, plan now %s" % [saw.keys(), dmin, u[12].losses, u[12].broke_count, u[2].losses, u[2].broke_count, u[2].plan])
	# five companies attack: do they keep a line?
	fresh(); u = b.units; var five = range(5).map(func(i): return u[i]); var foes = range(10, 15).map(func(i): return u[i]); only(five + foes)
	for i in 5: put(u[i], Vector2(-84 + i * 42, 105), Vector2(0, -1)); put(u[10 + i], Vector2(84 - i * 42, -30), Vector2(0, 1)); u[10 + i].hold_fire = true
	b.generals[0].pos = Vector2(0, 125); key(KEY_0); aim(Vector2(0, -30)); b.player.order("attack"); run(45)
	var ov = 0
	for i in 5: for j in range(i + 1, 5): ov += int(absf((u[i].anchor - u[j].anchor).dot(u[i].right())) < 24 and absf((u[i].anchor - u[j].anchor).dot(u[i].face)) < 12)
	print("INFO five attack: distances %s, overlapping pairs %d, facings off %s deg" % [range(5).map(func(i): return int(u[i].gap(u[14 - i]))), ov, range(5).map(func(i): return int(rad_to_deg(u[i].face.angle_to(Vector2(0, -1)))))])
	# infantry flank march
	fresh(); u = b.units; only([u[1], u[2], u[12]]); put(u[1], Vector2(-5, 60), Vector2(0, -1)); put(u[2], Vector2(35, 80), Vector2(0, -1)); put(u[12], Vector2(0, 0), Vector2(0, 1)); u[2]._apply({type = "flank", foe = u[12]}); run(75)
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
	# rally reach and automatic rider
	fresh(); u = b.units; b.generals[0].pos = Vector2(0, 118)
	b.generals[0].speech(); print("INFO rally reaches %d units" % b.generals[0].saluted)
	b.generals[0].pos = Vector2(0, 170); b.nets[0].kill_post(); key(KEY_1); b.player.order("stand"); run(9); var r0 = b.nets[0].riders.size(); run(3); ok("a rider goes by himself after 10 s", r0 == 0 and b.nets[0].riders.size() == 1)
	get_tree().quit()
