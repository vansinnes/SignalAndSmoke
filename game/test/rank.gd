extends "res://test/tac.gd"
func _ready():
	fresh(); var u = b.units; var a = u[1]; var e = u[11]
	only([a, e]); put(a, Vector2(0, 30), Vector2(0, -1)); put(e, Vector2(0, -28), Vector2(0, 1)); e.hold_fire = true; a.first_volley = true
	for i in a.n: a.reload[i] = 0.0
	var shots = [0, 0, 0]; var bad = 0; var log = ""; var prev = a.reload.duplicate(); var t0 = b.time; var bins = {}
	for f in 60 * 40:
		var pr = {}
		for i in a.n: pr[a.ident[i]] = a.reload[i]
		b._physics_process(1.0/60)
		a.morale = maxf(a.morale, 80.0); e.morale = 80.0
		for i in a.n:
			if pr.get(a.ident[i], 0.0) <= 0.0 and a.reload[i] > 5.0:
				var rk = a.slot[i] % a.ranks; shots[rk] += 1
				var k = int((b.time - t0) * 2) / 2.0; bins[k] = bins.get(k, [0,0,0]); bins[k][rk] += 1
				if rk == 1:
					var m = a.man_at[a.slot[i] - 1]
					if m >= 0 and a.anim[m] != 8.0: bad += 1
	var ks = bins.keys(); ks.sort()
	for k in ks.slice(0, 14): print("INFO t=%.1f front %d second %d third %d" % [k, bins[k][0], bins[k][1], bins[k][2]])
	ok("third rank never fires %s" % str(shots), shots[2] == 0 and shots[0] > 60 and shots[1] > 60)
	ok("second fires only over kneeling men, exceptions %d" % bad, bad == 0)
	if DisplayServer.get_name() != "headless":
		RenderingServer.render_loop_enabled = false
		var got = {}
		for f in 60 * 30:
			b._physics_process(1.0/60); a.morale = 85.0; e.morale = 80.0
			var kn = 0; var aim = 0
			for i in a.n: kn += int(a.anim[i] == 8.0 and a.age[i] > 0.6); aim += int(a.anim[i] == 1.0 and a.slot[i] % a.ranks == 1 and a.age[i] > 0.4)
			if kn > 30 and aim > 25 and not got.has("k1"): got["k1"] = 1; await snap("k1", Vector3(9, 1.7, 22), Vector3(-1, 0.9, 30), 48)
			elif got.has("k1") and kn > 25 and b.shots_recent > 8 and not got.has("k2"): got["k2"] = 1; await snap("k2", Vector3(-12, 2.0, 19), Vector3(1, 0.9, 30), 55)
			elif got.has("k2") and kn > 25 and b.shots_recent < 1 and not got.has("k3"): got["k3"] = 1; await snap("k3", Vector3(4, 1.4, 26), Vector3(0, 0.8, 30.5), 45)
	get_tree().quit()
func snap(n, p, l, fov):
	var cam = b.player.cam; b.hud.visible = false; b.generals[0].pos = Vector2(200, 250); b.generals[0].fpos = Vector2(200, 250)
	p.y += Terrain.at(p.x, p.z); l.y += Terrain.at(l.x, l.z); cam.position = p; cam.look_at(l); cam.fov = fov
	b._process(0.3); RenderingServer.render_loop_enabled = true
	for i in 8: b.grass.follow(Vector2(p.x, p.z))
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.9); RenderingServer.render_loop_enabled = false
