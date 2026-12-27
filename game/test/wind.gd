extends "res://test/tac.gd"
func _ready():
	# does the smoke map follow the air?
	fresh(); b.smoke.base_dir = 0.0; b.smoke.base_speed = 2.0
	b.smoke.thicken(Vector2(0, 0), 2.5)
	for f in 60 * 20: b.smoke.step(1.0/60)
	var d = b.smoke.drift; var here = b.smoke.at(d.x, d.y)
	ok("smoke map moved %.0f m with the wind in 20 s, density %.2f" % [d.length(), here], here > 0.4 and b.smoke.at(0, 0) == 0.0)
	# full battle: how often are signals blocked by smoke, and how many puffs live
	if DisplayServer.get_name() == "headless":
		for s in 6:
			seed(s + 1); fresh()
			for q in 2:
				var a = CommanderAI.new(); a.side = q; a.battle = b; b.ais.append(a)
			var tot := 0; var bl := 0; var H = [0, 0, 0, 0, 0, 0]; var link := 0; var chk := 0
			while not b.over and b.time < 330:
				run(2)
				chk += 1; link += int(b.nets[0].link_reason == "smoke in the way")
				for u in b.units:
					if u.side == 0 and u.active():
						tot += 1; b.smoke.sight(b.nets[0].top(), u.flag_top())
						for q in 6: H[q] += int(b.smoke.last_sum > [0.3, 0.6, 0.9, 1.2, 1.6, 2.2][q])
						bl += int(b.smoke.sight(b.nets[0].top(), u.flag_top()) == "smoke in the way")
			print("INFO battle %d: %d s, unit flags hidden by smoke %d%%, your own link %d%%, wind %.1f" % [s, b.time, 100 * bl / tot, 100 * link / chk, b.smoke.base_speed])
			print("INFO   over .3/.6/.9/1.2/1.6/2.2: ", H.map(func(x): return 100 * x / tot), " toward own post %.2f" % Vector2.from_angle(b.smoke.base_dir).y)
	else:
		seed(4); fresh(); RenderingServer.render_loop_enabled = false
		var a = CommanderAI.new(); a.side = 1; a.battle = b; b.ais.append(a)
		b.smoke.base_dir = 0.35; b.smoke.base_speed = 1.6
		var art = b.units[7]
		while art.guns[1].kick < 0.9 or b.time < 6: b._physics_process(1.0/60)
		for i in 25: b._physics_process(1.0/60)
		await snap("w1", Vector3(art.anchor.x + 24, 3.0, art.anchor.y + 14), Vector3(art.anchor.x - 3, 2.0, art.anchor.y - 8), 62)
		for i in 60 * 9: b._physics_process(1.0/60)
		await snap("w2", Vector3(art.anchor.x + 24, 3.0, art.anchor.y + 14), Vector3(art.anchor.x - 3, 2.0, art.anchor.y - 8), 62)
		while b.time < 128: b._physics_process(1.0/60)
		b.hud.visible = true; b.generals[0].pos = Vector2(-10, 145); b.generals[0].fpos = Vector2(-7, 147); b.generals[0].step(0.01); b.player.yaw = 0.0; b.player.pitch = -0.12; b.player.dist = 9.0
		for i in 3: b.player._process(0.2)
		await snap("w3", null, null, 0)
	get_tree().quit()
func snap(n, p, l, fov):
	var cam = b.player.cam
	if p != null:
		b.hud.visible = false; b.generals[0].pos = Vector2(200, 250); b.generals[0].fpos = Vector2(200, 250)
		p.y += Terrain.at(p.x, p.z); l.y += Terrain.at(l.x, l.z); cam.position = p; cam.look_at(l); cam.fov = fov
	b._process(0.0001); RenderingServer.render_loop_enabled = true
	for i in 8: b.grass.follow(Vector2(cam.position.x, cam.position.z))
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.9); RenderingServer.render_loop_enabled = false
