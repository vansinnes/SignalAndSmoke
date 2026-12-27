extends "res://test/farm.gd"
# Move here: click, hold and drag for the front, formation keys, cancel, paused, several units
var pl
func btn(i, down):
	var e = InputEventMouseButton.new(); e.button_index = i; e.pressed = down; pl._unhandled_input(e)
func move(v):
	var e = InputEventMouseMotion.new(); e.relative = v; pl._unhandled_input(e)
func sent_to(u):   # the order as it is on its way to him
	for m in b.nets[0].msgs: if m.to.has(u): return m.to[u].o
	return u.orders[-1].o if u.orders.size() else {}
func start(keys, spot, yaw := 0.0):
	b.nets[0].msgs.clear(); for u in b.units: u.orders.clear()
	pl.selected.clear(); for k in keys: pl.pick(k, true)
	pl.yaw = yaw; pl._process(0.02); pl._start_placing(false); aim_at(spot)
func aim_at(p):
	for i in 4: pl._process(0.05); OS.delay_msec(5)
	pl.look_at_ground = p
func wait(ms): OS.delay_msec(ms); pl._process(0.02)
# the place on the ground the pointer must be pulled to, in steps like a real hand
func pull(v, steps := 8):
	for i in steps: move(v / steps); pl._process(0.016)
func _ready():
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	var N = Vector2(0, -1); fresh(); pl = b.player; var u = b.units; var g = b.generals[0]; g.pos = Vector2(-42, 140); g.fpos = g.pos + Vector2(3, 2)
	if DisplayServer.get_name() != "headless": await shots(); get_tree().quit(); return
	# a click is what it always was
	var spot = Vector2(-42, 60); start([2], spot); btn(1, true); ok("the button down sends nothing yet", sent_to(u[1]).is_empty() and pl.dragging); btn(1, false)
	var o = sent_to(u[1]); ok("click", o.at.distance_to(spot) < 0.1 and o.face.dot(N) > 0.999 and not o.has("form") and not pl.placing and Engine.time_scale == 1.0)
	start([2], spot); btn(1, true); wait(200); move(Vector2(12, 9)); btn(1, false); ok("a shaky click", sent_to(u[1]).face.dot(N) > 0.999)
	start([2], spot); btn(1, true); move(Vector2(90, 0)); btn(1, false); ok("a quick click with the hand moving", sent_to(u[1]).face.dot(N) > 0.999)
	start([2], spot); btn(5, true); btn(5, true); btn(1, true); btn(1, false); ok("wheel then click", absf(N.angle_to(sent_to(u[1]).face) - PI / 6) < 0.01)
	# eight directions, near and far, with the view turned too
	for far in [30.0, 150.0, 250.0]:
		var worst = 0.0; var off = 0.0; var still = true; var least = 0.0
		for yaw in [0.0, 0.7]:
			for i in 8:
				var f = Vector2(-sin(yaw), -cos(yaw)); spot = (g.pos + f * far)
				start([2], spot, yaw); var hand = Vector2(0, -1).rotated(TAU * i / 8); btn(1, true); wait(170)
				move(Vector2(3, -2)); pull(hand * 60.0); pl.look_at_ground = Vector2(9, 9); still = still and pl.yaw == yaw; btn(1, false)
				o = sent_to(u[1]); worst = maxf(worst, absf(rad_to_deg(o.face.angle_to(f.rotated(TAU * i / 8))))); off = maxf(off, o.at.distance_to(spot))
		ok("%d m: 8 directions, %.1f deg off at worst, spot %.2f m off" % [far, worst, off], worst < 5.0 and off < 0.1 and still)
	# from pointing away to facing the player and back, never far to go
	start([2], Vector2(-42, 60)); btn(1, true); wait(170); pull(Vector2(0, -900)); ok("away", pl.place_face().dot(N) > 0.999); pull(Vector2(0, 200)); ok("200 px later they face you", pl.place_face().dot(N) < -0.999)
	btn(5, true); ok("the wheel turns the drawn front", absf((-N).angle_to(pl.place_face()) - PI / 12) < 0.01); btn(1, false); o = sent_to(u[1]); u[1]._apply(o); while u[1].state != 0 or b.time < 5: run(1)
	run(15); ok("he stands %.1f m off, facing you by %.0f deg" % [u[1].anchor.distance_to(o.at), rad_to_deg(u[1].face.angle_to(-N))], u[1].anchor.distance_to(o.at) < 1.0 and u[1].face.dot(o.face) > 0.99)
	# back to the spot is a click again
	fresh(); pl = b.player; u = b.units; g = b.generals[0]; g.pos = Vector2(-42, 140); g.fpos = g.pos + Vector2(3, 2)
	start([2], spot); btn(1, true); wait(170); pull(Vector2(80, 0)); pull(Vector2(-80, 0)); ok("pulled back to the spot", not pl.drawn() and pl.place_face().dot(N) > 0.999)
	# Esc, and a button that comes up afterwards
	pull(Vector2(80, 0)); key(KEY_ESCAPE); btn(1, false); ok("Esc cancels all of it", sent_to(u[1]).is_empty() and not pl.placing and not pl.dragging and Engine.time_scale == 1.0 and pl.selected == [u[1]])
	start([2], spot); btn(1, true); pl._notification(NOTIFICATION_APPLICATION_FOCUS_OUT); btn(1, false); ok("losing the window sends nothing", sent_to(u[1]).is_empty() and pl.placing); key(KEY_ESCAPE)
	var y = pl.yaw; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; start([2], spot); btn(2, true); ok("right button is not a click", not pl.dragging and pl.placing); key(KEY_ESCAPE)
	# paused
	key(KEY_SPACE); start([2], spot); btn(1, true); OS.delay_msec(170); pull(Vector2(80, 0)); pl._process(0.0); btn(1, false); ok("works while paused", sent_to(u[1]).face.dot(Vector2(1, 0)) > 0.999 and Engine.time_scale == 0.0); key(KEY_SPACE)
	# three units side by side along the drawn front
	start([1, 2, 3], Vector2(-42, 40)); btn(1, true); wait(170); pull(Vector2(80, 80)); btn(1, false); var f = Vector2(1, 1).normalized(); var r = Vector2(-f.y, f.x); var os = [sent_to(u[0]), sent_to(u[1]), sent_to(u[2])]; var along = os.map(func(q): return q.at.dot(r)); along.sort()
	ok("three units: one line, %.0f and %.0f m apart" % [along[1] - along[0], along[2] - along[1]], os.all(func(q): return q.face.dot(f) > 0.999 and absf((q.at - Vector2(-42, 40)).dot(f)) < 0.1) and along[1] - along[0] > 28 and along[2] - along[1] > 28)
	# a fence near the spot decides only when it is about the way you drew
	u = setup([1], [[Vector2(0, 80), N]]); pl = b.player; b.generals[0].pos = Vector2(0, 100); fence(Vector2(-60, 24), Vector2(60, 24)); start([2], Vector2(0, 28))
	btn(1, true); wait(170); pull(Vector2(20, -90)); var pp = pl.place_plan()[u[0]]; ok("roughly at the fence: behind it", pp.cover and pp.face.dot(N) > 0.999); pull(Vector2(120, 90)); pp = pl.place_plan()[u[0]]; ok("along the fence: as drawn", not pp.cover and pp.face.dot(Vector2(1, 0)) > 0.99)
	key(KEY_ESCAPE)
	# formations
	for q in [[KEY_X, 1, "column"], [KEY_C, 2, "square"], [KEY_Z, 0, "line"]]:
		u = setup([1], [[Vector2(0, 80), N]]); pl = b.player; b.generals[0].pos = Vector2(0, 100)
		if q[1] == 0: u[0].set_form(1); run(4)
		start([2], Vector2(0, 60)); key(q[0]); btn(1, true); wait(170); pull(Vector2(80, 0)); pp = pl.place_plan()[u[0]]; btn(1, false); o = sent_to(u[0]); var was = u[0].form; run(8); var on_way = u[0].form; var moving = u[0].state == 1; run(40)
		ok("%s: marches as %d, then forms %d, facing right" % [q[2], on_way, u[0].form], o.get("form") == q[1] and moving and on_way == was and u[0].form == q[1] and u[0].face.dot(Vector2(1, 0)) > 0.98 and u[0].anchor.distance_to(Vector2(0, 60)) < 1.0)
		ok("the footprint was right: %s, %s" % [pp.size, Vector2(u[0].half_w, u[0].half_d)], pp.size.distance_to(Vector2(u[0].half_w, u[0].half_d)) < 0.05)
	start([2], Vector2(0, 30)); key(KEY_C); key(KEY_C); btn(1, true); btn(1, false); ok("the same key again takes it back", not sent_to(u[0]).has("form"))
	fresh(); pl = b.player; u = b.units; start([6, 8], Vector2(0, 40)); key(KEY_C); ok("no squares for horses and guns", pl.place_form == -1); key(KEY_X); btn(1, true); btn(1, false); ok("a column for the horses only", sent_to(u[5]).get("form") == 1 and not sent_to(u[7]).has("form"))
	# a new order on the way forgets the formation
	u = setup([1], [[Vector2(0, 80), N]]); u[0]._apply({type = "goto", at = Vector2(0, 78), face = N, form = 2}); run(40); ok("an ordered square stands", u[0].form == 2)
	u = setup([1], [[Vector2(0, 80), N]]); u[0]._apply({type = "goto", at = Vector2(0, 60), face = N, form = 2}); run(3); u[0]._apply({type = "goto", at = Vector2(0, 65), face = N}); run(25); ok("a newer order wins", u[0].form == 0)
	get_tree().quit()
func shots():
	var tag = "%d" % get_window().size.x; var g = b.generals[0]
	for q in [["near", [2], 34.0, Vector2(70, -60), -1], ["back", [2], 34.0, Vector2(20, 110), -1], ["far", [2], 150.0, Vector2(-90, 50), -1], ["three", [1, 2, 3], 80.0, Vector2(90, 40), -1], ["square", [2], 34.0, Vector2(90, 0), KEY_C], ["wait", [2], 34.0, null, -1]]:
		b.frozen = false; g.pos = Vector2(-42, 128); g.fpos = Vector2(-39, 130); run(0.2); g.step(0.01); b.frozen = true; pl.pitch = -0.22; pl.rise = 0.0; start(q[1], Vector2.ZERO); pl.yaw = 0.0
		# turn the view until the crosshair is as far off as wanted
		for i in 400:
			pl._process(0.05); if i % 10 == 0: OS.delay_msec(20)
			if pl.look_at_ground.distance_to(g.pos) < q[2]: pl.pitch += 0.002
			else: pl.pitch -= 0.002
		if q[4] > 0: key(q[4])
		if q[3] != null:
			btn(1, true); wait(170); pull(q[3])
			for i in 25: OS.delay_msec(40); pl._process(0.05)
		b.hud.visible = true; await snap("drag_%s_%s" % [q[0], tag], null, null, 0); key(KEY_ESCAPE)
