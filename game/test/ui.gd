extends Node
var b
func key(k):
	var e = InputEventKey.new(); e.physical_keycode = k; e.pressed = true; b.player._unhandled_input(e)
func _ready():
	seed(3); b = load("res://main.tscn").instantiate(); add_child(b)
	b.set_physics_process(false); b.set_process(false); b.player.set_process(false); b.running = true
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	for i in 300: b._physics_process(1.0/60)
	var g = b.generals[0]
	g.pos = Vector2(-42, 128); g.fpos = g.pos + Vector2(3, 2); b.player.yaw = 0.0; b.player.pitch = -0.2; b.player.dist = 12.0
	key(KEY_2); await snap("u1"); key(KEY_G); await snap("u2"); key(KEY_G); key(KEY_2); key(KEY_F); await snap("u3")
	for i in 60: b._physics_process(1.0/60)
	g.pos = Vector2(-150, 150); g.fpos = g.pos + Vector2(3, 2); b.units[10].anchor = Vector2(-120, 20); b.units[10].goal = Vector2(-120, 20); b.units[10].goal_face = b.units[10].face
	for i in b.units[10].n: b.units[10].pos[i] = b.units[10].to_world(b.units[10].off[b.units[10].slot[i]])
	for i in 60: b._physics_process(1.0/60)
	b.player.yaw = -0.15; b.player.pitch = -0.1; b.player.dist = 15.0; key(KEY_ESCAPE); key(KEY_6); key(KEY_F); await snap("u4")
	get_tree().quit()
func snap(n):
	b.generals[0].step(1.0/60); b._process(0.0); b.player._process(0.3); b.player._process(0.0); b._process(0.3)
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.88); RenderingServer.render_loop_enabled = false
