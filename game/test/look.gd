extends "res://test/tac.gd"
func snap(n, p, l, fov):
	var cam = b.player.cam
	if p != null:
		b.hud.visible = false; b.generals[0].pos = Vector2(200, 250); b.generals[0].fpos = Vector2(200, 250)
		p.y += Terrain.at(p.x, p.z); l.y += Terrain.at(l.x, l.z); cam.position = p; cam.look_at(l); cam.fov = fov
	b._process(0.3); RenderingServer.render_loop_enabled = true
	for i in 8: b.grass.follow(Vector2(cam.position.x, cam.position.z))
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.9); RenderingServer.render_loop_enabled = false
func _ready():
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	seed(5); fresh(); var u = b.units; var a = u[1]; only([a]); put(a, Vector2(0, 30), Vector2(0, -1))
	for i in 34: a.kill(randi() % 40, Vector2(0, -10))
	for i in a.n: a.pos[i] = a.pos[i]
	run(6); a.anchor = Vector2(0, 60); a.goal = a.anchor; run(8)
	var w = b.fallen.wounded; var c = Vector2.ZERO
	var best = Vector2(0, 30); var bn = 0
	for q in w:
		var k = w.filter(func(o): return o.p.distance_to(q.p) < 3.0).size()
		if k > bn: bn = k; best = q.p
	print("INFO wounded ", w.size(), " near ", bn)
	await snap("x1", Vector3(best.x + 1.6, 2.1, best.y - 3.6), Vector3(best.x, 0.1, best.y), 50)
	await snap("x2", Vector3(best.x - 2.6, 1.5, best.y - 2.2), Vector3(best.x, 0.15, best.y), 50)
	fresh(); u = b.units; var inf = u[11]; var cav = u[5]; only([inf, cav]); put(inf, Vector2(0, 0), Vector2(0, 1)); put(cav, Vector2(0, 100), Vector2(0, -1)); cav.reload.fill(0.0); b.smoke.base_speed = 1.0
	cav._apply({type = "skirmish", foe = inf}); var gd = 0
	while cav.sk_phase != 2 and gd < 4000: b._physics_process(1.0/60); gd += 1
	for i in 24: b._physics_process(1.0/60)
	await snap("x3", Vector3(cav.anchor.x + 11, 2.3, cav.anchor.y - 9), Vector3(cav.anchor.x + 1, 1.7, cav.anchor.y), 50)
	fresh(); u = b.units
	b.generals[0].pos = Vector2(-42, 118); b.generals[0].fpos = Vector2(-39, 120); run(1); b.generals[0].step(0.01)
	b.player.pick(2, false); b.player.pitch = -0.2; b.player.dist = 11.0; b.hud.visible = true; b.frozen = true
	for i in 3: b.player._process(0.2)
	await snap("x4", null, null, 0)
	get_tree().quit()
