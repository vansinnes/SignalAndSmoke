extends Node
func key(b, k):
	var e = InputEventKey.new(); e.physical_keycode = k; e.pressed = true; b.player._unhandled_input(e)
func ok(n, c): print(("PASS " if c else "FAIL ") + n)
func _ready():
	Terrain.want = "classic"; var b = load("res://main.tscn").instantiate(); add_child(b); await get_tree().process_frame
	b.player.start(); b.player.deploy.begin()
	for i in 60: await get_tree().process_frame
	key(b, KEY_SPACE); var t = b.time; var y = b.player.cam.basis; b.player.yaw += 1.0
	for i in 60: await get_tree().process_frame
	ok("pause stops the clock", b.time - t < 0.05 and Engine.time_scale == 0.0); ok("but you can look round", not b.player.cam.basis.is_equal_approx(y))
	key(b, KEY_1); b.player.order("stand"); ok("orders queue while paused", b.nets[0].msgs.size() == 1)
	key(b, KEY_SPACE); var t1 = b.time; var r = Time.get_ticks_msec()
	while Time.get_ticks_msec() - r < 1500: await get_tree().process_frame
	var full = (b.time - t1) / 1.5; key(b, KEY_TAB); t1 = b.time; r = Time.get_ticks_msec()
	while Time.get_ticks_msec() - r < 1500: await get_tree().process_frame
	ok("half speed: %.2f then %.2f" % [full, (b.time - t1) / 1.5], absf((b.time - t1) / 1.5 - full / 2) < 0.12 and full > 0.8)
	key(b, KEY_SPACE); key(b, KEY_ESCAPE); ok("esc first lets go of the unit", b.running and b.player.selected.is_empty()); key(b, KEY_ESCAPE); ok("escape menu", not b.running and not b.frozen); b.player.start(); ok("back at half speed", Engine.time_scale == 0.5)
	get_tree().quit()
