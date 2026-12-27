extends Node
var b
var d
func ok(n, c): print(("PASS " if c else "FAIL ") + n)
func key(k):
	var e = InputEventKey.new(); e.physical_keycode = k; e.pressed = true; b.player._unhandled_input(e)
func mouse(btn, down, g):
	var e = InputEventMouseButton.new(); e.button_index = btn; e.pressed = down; e.position = b.player.cam.unproject_position(Terrain.v3(g)); b.player._unhandled_input(e)
func drag(btn, a, c):
	mouse(btn, true, a); fr(); mouse(btn, false, c); fr()
func fr(): b.player._process(0.01)
func _ready():
	seed(3); Terrain.want = "classic"; b = load("res://main.tscn").instantiate(); add_child(b); await get_tree().process_frame
	b.set_physics_process(false); b.player.set_process(false); d = b.player.deploy
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	b.player._unhandled_input(click()); ok("click opens deployment", b.deploying and not b.running and b.time == 0.0)
	fr(); await snap("d1")
	var u = b.units; d.zoom = 200.0; d.centre = Vector2(0, 170); fr()
	drag(1, u[1].anchor, u[1].anchor + Vector2(0, -30)); ok("drag moves a unit %s" % u[1].anchor, u[1].anchor.distance_to(Vector2(-42, 75)) < 1.5 and b.player.selected == [u[1]])
	ok("men and unit agree", u[1].pos[5].distance_to(u[1].to_world(u[1].off[u[1].slot[5]])) < 0.1)
	drag(1, u[1].anchor, Vector2(-42, 10)); ok("can't leave the box: z %.1f" % u[1].anchor.y, u[1].anchor.y >= 50.9 and absf(u[1].anchor.x + 42) < 2 and u[1].anchor.y < 52)
	drag(1, u[1].anchor, u[2].anchor + Vector2(3, 0)); ok("can't stand on another unit", u[1].anchor.y < 52 and d.note_t > 0)
	mouse(2, true, Vector2(-120, 200)); fr(); mouse(2, false, Vector2(-120, 240)); fr(); ok("line drawn front to back faces right %s" % u[1].face, u[1].anchor.distance_to(Vector2(-120, 220)) < 2 and u[1].face.dot(Vector2(1, 0)) > 0.98)
	key(KEY_6); key(KEY_Q); ok("Q turns", u[5].face.angle_to(Vector2(0, -1)) > 0.2)
	key(KEY_0); mouse(2, true, Vector2(-105, 80)); fr(); await snap("d2", Vector2(105, 80)); mouse(2, false, Vector2(105, 80)); fr()
	ok("five companies in one drawn line", range(5).all(func(i): return absf(u[i].anchor.y - 80) < 1.0 and u[i].face.dot(Vector2(0, -1)) > 0.99))
	key(KEY_3); key(KEY_C); ok("square", u[2].form == 2); key(KEY_Z)
	drag(1, b.nets[0].post, Vector2(-40, 230)); ok("post moves", b.nets[0].post.distance_to(Vector2(-40, 230)) < 2)
	drag(1, b.generals[0].pos, Vector2(20, -100)); ok("general stays in the box %s" % b.generals[0].pos, b.generals[0].pos.distance_to(Vector2(20, 54)) < 3)
	key(KEY_ESCAPE); ok("esc first lets go of the units", b.deploying and b.player.selected.is_empty()); key(KEY_ESCAPE); ok("esc shows the title", not b.deploying and not b.running); b.player._unhandled_input(click()); ok("and back", b.deploying)
	d.zoom = 45.0; d.centre = Vector2(-20, 110); d.tilt = -0.5; key(KEY_1); fr(); await snap("d3")
	key(KEY_BACKSPACE); ok("reset", u[1].anchor == Vector2(-42, 105) and b.nets[0].post == Vector2(8, 172))
	var t0 = u[7].guns[0].reload
	key(KEY_ENTER); ok("battle starts", b.running and b.begun and not b.deploying and not d.walls.visible)
	for i in 600: b._physics_process(1.0 / 60); 
	ok("battle runs", b.time > 9.9 and u[0].active()); b.player._process(0.1)
	key(KEY_ESCAPE); ok("pause still works", not b.running); b.player._unhandled_input(click()); ok("resume goes to the battle", b.running and not b.deploying)
	get_tree().quit()
func click():
	var e = InputEventMouseButton.new(); e.button_index = 1; e.pressed = true; e.position = Vector2(800, 450); return e
func snap(n, hover = null):
	if DisplayServer.get_name() == "headless": 
		if hover: d.mouse_ground = hover
		return
	if hover: d.mouse_ground = hover
	fr(); b._process(0.3); RenderingServer.render_loop_enabled = true
	for i in 8: b.grass.follow(Vector2(b.player.cam.position.x, b.player.cam.position.z))
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.88); RenderingServer.render_loop_enabled = false
