extends Node
# quick battles of several sizes: that they start and run, how long a step takes, and how they look
func _ready():
	seed(4); RenderingServer.render_loop_enabled = false # needs --fixed-fps
	for q in [[[1, 1], [3, 5], 60, "se", "dk"], [[1, 2], [10, 6], 120, "fr", "ru"], [[3, 3], [10, 10], 120, "gb", "fr"], [[6, 6], [10, 10], 240, "fr", "at"]]:
		Nations.gens = q[0]; Nations.troops = q[1]; Nations.men = q[2]; Nations.side = [q[3], q[4]]; Nations.field = "plains"; Nations.snow = q[2] == 60
		Battle.quick()
		var b = load("res://main.tscn").instantiate(); add_child(b); b.set_process(false); b.player.set_process(false)
		var men := 0; var odd := 0
		for u in b.units:
			men += u.n
			if not is_finite(u.anchor.x) or absf(u.anchor.x) > 320 or absf(u.anchor.y) > 330: odd += 1
		print("INFO %d units, %d generals, %d men, %d outside " % [b.units.size(), b.generals.size(), men, odd], "PASS" if odd == 0 and not Battle.campaign() else "FAIL")
		await look(b, "q%d" % q[0][0] if q[0][0] != 1 else "q%d%d" % q[0], Vector3(0, 60, 330), Vector3(0, 0, 80))
		if b.deploying: b.deploy_done() if b.has_method("deploy_done") else null
		b.deploying = false; b.running = true
		var t0 := Time.get_ticks_msec(); var n := 60 * (40 if men < 9000 else 12)
		for i in n: b._physics_process(1.0 / 60)
		print("INFO   %.1f ms a step over %d s" % [float(Time.get_ticks_msec() - t0) / n, n / 60])
		b.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	get_tree().quit()
func look(b, n, p, l):
	var cam = b.player.cam; cam.position = p; cam.look_at(l); cam.fov = 60; b._process(0.1)
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.9); RenderingServer.render_loop_enabled = false
