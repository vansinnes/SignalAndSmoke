extends "res://test/tac.gd"
func snap(n, p, l, fov):
	var cam = b.player.cam
	if p != null:
		b.hud.visible = false
		p.y += Terrain.at(p.x, p.z); l.y += Terrain.at(l.x, l.z); cam.position = p; cam.look_at(l); cam.fov = fov
	b._process(0.05); RenderingServer.render_loop_enabled = true
	for i in 8: b.grass.follow(Vector2(cam.position.x, cam.position.z))
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.9); RenderingServer.render_loop_enabled = false
func _ready():
	var pics = OS.has_environment("PICS")
	if pics: RenderingServer.render_loop_enabled = false
	seed(4); fresh(); var u = b.units; var l = u[4]; var e = u[11]
	ok("80 light infantry", l.n == 80 and u[14].n == 80 and u[1].n == 120)
	ok("only light infantry skirmishes", Player.can_do(l, "skirmish") and not Player.can_do(u[1], "skirmish"))
	only([l, e]); put(l, Vector2(0, 100), Vector2(0, -1)); put(e, Vector2(0, -90), Vector2(0, 1)); e.may_turn = false
	l._apply({type = "skirmish", foe = e}); run(75)
	print("INFO standing enemy: open %s, %d m, enemy lost %d, own %d" % [l.open, l.gap(e), e.losses, l.losses])
	ok("skirmishers shoot from beyond his reach", l.open and l.gap(e) > 100 and l.gap(e) < 150 and e.losses > 0)
	if pics:
		await snap("k1", Vector3(l.anchor.x - 24, 5.5, l.anchor.y + 17), Vector3(l.anchor.x + 8, 1, l.anchor.y - 14), 55)
		await snap("k2", Vector3(l.anchor.x - 60, 24, l.anchor.y + 60), Vector3(0, 12, -150), 62)
	e.may_turn = true; e._apply({type = "attack", foe = l}); var least := 999.0; var y0: float = l.anchor.y
	for i in 60: run(1); least = minf(least, l.gap(e))
	print("INFO advancing enemy: nearest %d m, gave %d m, enemy lost %d, own %d, state %d" % [least, l.anchor.y - y0, e.losses, l.losses, e.state])
	ok("they give ground", l.anchor.y > y0 + 20 and least > 45)
	l._apply({type = "stand"}); run(1); ok("Hold closes the ranks", not l.open and l.ranks == 3)
	# horsemen
	var sq := 0
	for k in 4:
		fresh(); u = b.units; l = u[4]; e = u[11]; var c = u[15]; only([l, e, c]); put(l, Vector2(0, 60), Vector2(0, -1)); put(e, Vector2(0, -75), Vector2(0, 1)); put(c, Vector2(60, -160), Vector2(0, 1)); e.may_turn = false
		l._apply({type = "skirmish", foe = e}); run(15); c._apply({type = "charge", foe = l})
		for i in 25:
			run(1)
			if l.form == 2: sq += 1; break
		print("INFO cavalry: form %d, lost %d, state %d" % [l.form, l.losses, l.state])
	print("INFO squares formed in time %d/4" % sq)
	if pics:
		fresh(); run(12)
		b.player._process(0.05); b.hud.visible = true
		await snap("k3", null, null, 0)
		await snap("k4", Vector3(-150, 55, 230), Vector3(40, 20, -150), 60)
		b.shots_recent = 50.0; for i in 90: b.shots_recent = 50.0; b.air.step(0.05, Vector2.RIGHT, b.player.cam.position)
		if Terrain.woods.size() > 0:
			var w = Terrain.woods[0]
			await snap("k5", Vector3(w.x + 50, 6, w.y + 60), Vector3(w.x, 30, w.y), 60)
	get_tree().quit()
