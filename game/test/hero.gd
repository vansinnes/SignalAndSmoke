extends Node
var b
func _ready():
	seed(8)
	b = load("res://main.tscn").instantiate(); add_child(b)
	b.set_physics_process(false); b.set_process(false); b.player.set_process(false); b.running = true; b.ais.clear(); b.hud.visible = false
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	var u = b.units[1]; var e = b.units[11]; var c = b.units[5]; var t = b.units[12]
	for x in b.units: if not x in [u, e, c, t]: x.anchor += Vector2(0, 0)
	place(u, Vector2(0, 30), Vector2(0, -1)); place(e, Vector2(0, -22), Vector2(0, 1))
	place(c, Vector2(-70, -8), Vector2(1, 0)); place(t, Vector2(-2, -48), Vector2(0, 1))
	for i in 30: e.kill(randi() % e.n, Vector2(0, 30))
	for k in 30: u.kill(randi() % u.n, Vector2(0, -20))
	u.morale = 90; e.morale = 90; u._apply({type="halt"})
	b.units[8].anchor = Vector2(5, 50); b.units[8].goal = Vector2(5, 50)
	for i in b.units[8].n: b.units[8].pos[i] = Vector2(-10 + i * 0.2, 40)
	b.units[8].send_men_to(u)
	run(3.5)
	await snap("h1", Vector3(17, 1.9, 24), Vector3(-6, 1.0, 29), 50)
	c._apply({type="charge", foe=e}); run(4.2)
	await snap("h2", Vector3(c.anchor.x + 17, 2.2, c.anchor.y + 13), Vector3(c.anchor.x, 1.4, c.anchor.y), 52)
	run(2.6)
	await snap("h3", Vector3(e.anchor.x - 4, 2.6, e.anchor.y + 13), Vector3(e.anchor.x - 9, 1.0, e.anchor.y), 58)
	get_tree().quit()
func place(u, a, f):
	u.anchor = a; u.goal = a; u.face = f; u.goal_face = f
	for i in u.n: u.pos[i] = a + u.right() * u.off[u.slot[i]].x - f * u.off[u.slot[i]].y; u.reload[i] = randf() * 2.0
func run(t):
	var z = b.time + t
	while b.time < z: b._physics_process(1.0/60)
func snap(n, p, l, fov):
	var cam = b.player.cam
	p.y += Terrain.at(p.x, p.z); l.y += Terrain.at(l.x, l.z)
	cam.position = p; cam.look_at(l); cam.fov = fov
	b._process(0.3); RenderingServer.render_loop_enabled = true
	for i in 8: b.grass.follow(Vector2(p.x, p.z))
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.9)
	RenderingServer.render_loop_enabled = false
