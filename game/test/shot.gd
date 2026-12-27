extends Node
# renders chosen moments. args: list of name:time:x:z:yaw:pitch:dist[:mode]
var b
func _ready():
	seed(3)
	Terrain.want = "classic"; b = load("res://main.tscn").instantiate()
	add_child(b)
	b.set_physics_process(false); b.set_process(false); b.player.set_process(false)
	await frames(3)
	var args = OS.get_cmdline_user_args()
	if args[0] == "title":
		b.player.set_process(true); await frames(2); await save("title"); args.remove_at(0)
	b.running = true
	RenderingServer.render_loop_enabled = false
	var a = CommanderAI.new(); a.side = 0; a.battle = b; b.ais.append(a)
	for s in args:
		var q = s.split(":")
		var g = b.generals[0]
		while b.time < float(q[1]):
			b._physics_process(1.0/60)
			for k in b.generals: k.step(1.0/60)
		if q[2][0] == "u":
			var u = b.units[int(q[2].substr(1))]
			var v = u.face.rotated(float(q[3])) * float(q[6])
			var c = u.anchor + v
			b.hud.visible = false
			g.pos = c + v.normalized() * 60.0; g.fpos = g.pos
			b._physics_process(1.0/60)
			var cam = b.player.cam
			cam.position = Terrain.v3(c, 1.9); cam.look_at(Terrain.v3(u.anchor + u.face.orthogonal() * float(q[4]), 1.2)); cam.fov = 50.0
			RenderingServer.render_loop_enabled = true
			g.fig.visible = false; b._process(0.0); b.player.im.clear_surfaces()
			await frames(3); await save(q[0])
			print(q[0], " state ", u.state, " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			RenderingServer.render_loop_enabled = false
			continue
		if q[2] != "-":
			g.pos = Vector2(float(q[2]), float(q[3])); g.fpos = g.pos + Vector2(3,2); g.wish = Vector2.ZERO
			g.face = Vector2(0,-1).rotated(-float(q[4]))
		for i in 12:
			b._physics_process(1.0/60)
			for k in b.generals: k.step(1.0/60)
		b.player.yaw = float(q[4]); b.player.pitch = float(q[5]); b.player.dist = float(q[6])
		if q.size() > 7:
			if q[7] == "sel":
				b.player.pick(2, false); b.player.pick(3, true)
				b.player._process(0.1); b.player.order("goto"); b.player.order("charge")
				for i in 20: b._physics_process(1.0/60)
		RenderingServer.render_loop_enabled = true
		b.hud.visible = not (q.size() > 7 and q[7] == "nohud")
		b._process(0.0)
		b.player._process(0.0)
		b.player._process(0.0)
		await frames(2)
		await save(q[0])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
func frames(n):
	for i in n: await RenderingServer.frame_post_draw
func save(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shot_%s.png" % n)
	print("saved ", n)
