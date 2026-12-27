extends Node
var b
func ok(n, c): print(("PASS " if c else "FAIL ") + n)
func key(k, ctrl := false):
	var e = InputEventKey.new(); e.physical_keycode = k; e.pressed = true; e.ctrl_pressed = ctrl
	b.player._unhandled_input(e)
func run(t):
	var e = b.time + t
	while b.time < e:
		b._physics_process(1.0/60)
		b.generals[0].step(1.0/60); b.generals[1].step(1.0/60)
func fresh():
	if b: b.free()
	Terrain.want = "classic"   # the tests need the same field every time
	b = load("res://main.tscn").instantiate(); add_child(b)
	b.set_physics_process(false); b.set_process(false); b.player.set_process(false)
	for q in b.units: if q.kind == 2: q.hold_fire = true   # their smoke can hide flags, that is tested on its own
	b.ais.clear(); b.running = true
func _ready():
	fresh()
	var u = b.units
	# flag chain
	b.player.look_at_ground = Vector2(-84, 60)
	key(KEY_1); ok("select 1", b.player.selected == [u[0]])
	b.player.order("goto"); ok("order queued, unit unaware", b.nets[0].msgs.size() == 1 and u[0].state == 0)
	run(1.6); ok("post stage", b.nets[0].msgs[0].stage == 1)
	run(1.5); ok("unit stage", b.nets[0].msgs[0].stage == 2)
	run(2.5); ok("unit marches after flag", u[0].state == 1)
	run(20); ok("arrived", u[0].anchor.distance_to(Vector2(-84, 60)) < 1.0)
	# post dead blocks
	b.nets[0].kill_post(); key(KEY_1); b.player.order("square"); run(8)
	ok("dead post blocks: " + b.nets[0].msgs[0].why, u[0].form == 0)
	b.nets[0].cancel_all(); key(KEY_1); b.player.order("square", true); ok("rider out", b.nets[0].riders.size() == 1)
	run(15); ok("rider delivered square", u[0].form == 2)
	run(10)
	# smoke
	for x in range(-90, 100, 3):
		for z in range(110, 170, 3): b.smoke.thicken(Vector2(x, z), 2.0)
	b.generals[0].pos = Vector2(0, 60); b.generals[0].fpos = Vector2(2, 61); run(1)
	ok("smoke blocks: " + b.nets[0].link_reason, b.nets[0].link_reason == "smoke in the way")
	# voice
	fresh(); u = b.units
	b.generals[0].pos = Vector2(0, 115); key(KEY_3); b.player.order("column"); run(2.5); ok("voice order", u[2].form == 1)
	# reserves
	for i in 40: u[2].kill(randi() % u[2].n, Vector2.ZERO)
	var ids = Array(u[9].ident)
	b.player.order("reserve"); run(8); ok("reserves joined %d" % u[2].n, u[2].n == 120 and u[8].n + u[9].n == 240 - u[2].losses); print("INFO losses ", u[2].losses, " reserves left ", u[8].n + u[9].n)
	ok("same men moved", Array(u[2].ident).any(func(i): return i in ids) or u[8].n < 120)
	# move post
	b.player.look_at_ground = Vector2(-20, 160); key(KEY_M); run(12); ok("post moved", b.nets[0].post.distance_to(Vector2(-20,160)) < 0.5)
	# speech
	u[2].morale = 30.0; b.generals[0].pos = u[2].anchor; key(KEY_E); ok("speech", u[2].morale > 45)
	# general down
	b.generals[0].hurt(200); key(KEY_1); b.player.order("stand"); ok("no orders when down", b.nets[0].msgs.is_empty()); run(37); ok("second takes over", b.generals[0].up() and b.generals[0].lives == 2)
	# cavalry vs square and line, many trials
	for form in ["square", "line", "shaken", "flank"]:
		var lost := 0; var cav := 0; var broke := 0
		for k in 12:
			fresh(); u = b.units
			var inf = u[2]; var c = b.units[15]
			for x in u: if x != inf and x != c: x.gone = true
			inf.anchor = Vector2(0, 60); inf.goal = inf.anchor
			c.anchor = Vector2(0, -60); c.face = Vector2(0, 1); c.goal = c.anchor
			for i in 120: inf.pos[i] = inf.anchor
			for i in c.n: c.pos[i] = c.anchor
			inf.redress(); c.redress()
			if form == "square": inf._apply({type = "square"})
			if form == "flank": c.anchor = Vector2(110, 60); c.goal = c.anchor; c.face = Vector2(-1, 0); c.redress(); for i in c.n: c.pos[i] = c.to_world(c.off[c.slot[i]])
			run(8)
			if form == "shaken": inf.morale = 45.0
			c.receive({type = "charge", foe = inf}); run(45)
			lost += inf.losses; cav += c.losses; broke += int(inf.broke_count > 0)
		print("INFO cavalry vs %s: infantry lost %d, cavalry lost %d, infantry broke %d of 12" % [form, lost / 12, cav / 12, broke])
	# real loop with everything on, then restart
	b.free(); b = null
	get_tree().change_scene_to_file("res://test/loop.tscn")
