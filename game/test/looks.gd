extends Node
# pictures of a battle for judging the graphics. args: name, seconds of fighting, preset, field
func _ready():
	var a := OS.get_cmdline_user_args(); var nm: String = a[0]
	seed(11); RenderingServer.render_loop_enabled = false # needs --fixed-fps
	Settings.tree = get_tree(); Settings.pick_preset(int(a[2])); Settings.use()
	Nations.gens = [1, 1]; Nations.troops = [10, 10]; Nations.men = 120; Nations.side = ["fr", "at"]; Nations.field = a[3]; Nations.snow = a.size() > 4 and a[4] == "snow"
	Battle.quick(); Terrain.want_seed = 7
	var b = load("res://main.tscn").instantiate(); add_child(b); b.set_process(false); b.player.set_process(false)
	b.deploying = false; b.begun = true; b.running = true
	# the two sides stand close so that there is a fight to look at
	for u in b.units:
		var by := Vector2(0, (-1 if u.side == 0 else 1) * 66.0)
		u.anchor += by; u.goal += by
		for i in u.n: u.pos[i] += by
	print("INFO renderer ", RenderingServer.get_current_rendering_method())
	var n := int(float(a[1]) * 60)
	for i in n:
		b._physics_process(1.0 / 60)
		if i % 6 == 0:
			for g in b.generals: g.step(0.1)
	b.hud.visible = false; if b.player.deploy.walls: b.player.deploy.close()
	var u = b.units[1]
	var f: Vector2 = u.anchor
	await look(b, nm + "1", Terrain.v3(f + Vector2(15, 13), 2.3), Terrain.v3(f + Vector2(-6, -14), 1.0), 60)
	await look(b, nm + "2", Terrain.v3(f + Vector2(40, 60), 24), Terrain.v3(f + Vector2(-5, -25), 0), 55)
	var c = b.units[7]
	await look(b, nm + "3", Terrain.v3(c.anchor + Vector2(-9, 5), 1.9), Terrain.v3(c.anchor + Vector2(8, -8), 1.0), 60)
	if OS.get_environment("SHORT") != "": get_tree().quit(); return
	var g = c.guns[0].pos
	var way := Vector2(0, -1)
	var mz: Vector3 = Terrain.v3(g + way * 1.8, 1.1)
	b.smoke.puff(mz, way, 1.9, 1, b.time); b.smoke.puff(mz + Vector3(0, 0, -0.9), way, 1.2, 1, b.time)
	b.effects.flash(mz + Vector3(0, 0.4, -1), 9.0, 20.0); b._cannon_smoke(mz, way)
	for i in 2: b._physics_process(1.0 / 60)
	await look(b, nm + "4", Terrain.v3(g + Vector2(-7.5, 1.5), 1.8), Terrain.v3(g + Vector2(4, -4), 1.3), 60)
	for i in 100: b._physics_process(1.0 / 60)
	await look(b, nm + "5", Terrain.v3(g + Vector2(-9, 9), 3.0), Terrain.v3(g + Vector2(4, -12), 1.0), 60)
	var h0 := Terrain.v3(g + Vector2(-22, 12))
	for k in 4: b.effects.hole(Vector2(h0.x, h0.z) + Vector2(-2.5 * k, 1.5 * (k % 2)), 2.4 - 0.4 * k, 1.0 - 0.15 * k, Vector2.ZERO if k < 2 else way)
	b.effects.throw_earth(h0 + Vector3(-5, 0, -4), Vector2(0.4, -0.4), 1.5)
	for i in 16: b._physics_process(1.0 / 60)
	await look(b, nm + "6", h0 + Vector3(2.5, 2.0, 5.0), h0 + Vector3(-3, 0.3, -1), 60)
	if not Terrain.woods.is_empty():
		var w: Vector3 = Terrain.woods[0]
		await look(b, nm + "7", Terrain.v3(Vector2(w.x + w.z + 11, w.y + 9), 2.0), Terrain.v3(Vector2(w.x, w.y), 4.0), 65)
	get_tree().quit()
func look(b, n, p, l, fov):
	var cam = b.player.cam; cam.position = p; cam.look_at(l); cam.fov = fov
	b._process(0.016); cam.position = p; cam.look_at(l); cam.fov = fov

	RenderingServer.render_loop_enabled = true
	for i in 12: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.92); RenderingServer.render_loop_enabled = false
