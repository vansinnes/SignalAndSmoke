extends "res://test/farm.gd"
# fights a real battle to the end, checks the sums and photographs the end screen
func _ready():
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	var shots = DisplayServer.get_name() != "headless"
	for q in [[3, "se", "ru", 0], [21, "gb", "fr", 1]]:
		Nations.side = [q[1], q[2]]; seed(q[0]); if b: b.free()
		Terrain.want = "farmland"; Terrain.want_seed = q[0]; b = load("res://main.tscn").instantiate(); add_child(b)
		b.set_physics_process(false); b.set_process(false); b.player.set_process(false); b.running = true; b.begun = true
		var a = CommanderAI.new(); a.side = 0; a.battle = b; b.ais.append(a)
		Config.level = [0, 2][q[3]]
		while not b.over and b.time < 700: run(1)
		Config.level = 1
		b.running = false; b.hud.make_report(); var r = b.hud.report
		print("INFO winner ", b.winner, " verdict ", b.hud.verdict(), " lost/killed ", r[0].lost, "/", r[1].killed, " and ", r[1].lost, "/", r[0].killed)
		ok("every kill is somebody's loss", r[0].lost == r[1].killed and r[1].lost == r[0].killed)
		var men = [0, 0]; for u in b.units: men[u.side] += u.n + u.losses
		ok("nobody vanished %s" % [men], men[0] == b.start_men[0] and men[1] == b.start_men[1])
		if shots:
			b.hud.visible = true; b.player.im.clear_surfaces()
			for t in [1.3, 5.0]:
				b.hud.end_t = t; b.hud.set_process(false); b.hud.queue_redraw(); await snap("e%d_%d" % [q[3], t], null, null, 0)
	# the way it ends in the game: a pause, then the report, and only the buttons lead on
	b.running = true; await b.hud.finish(); ok("the report comes up by itself", not b.running and b.hud.report.size() == 2)
	if shots:
		var e = InputEventMouseButton.new(); e.button_index = 1; e.pressed = true; e.position = Vector2(300, 400)
		b.hud.end_t = 1.0; b.player._unhandled_input(e); ok("a click elsewhere only hurries the counting", b.hud.end_t >= 9.0 and is_inside_tree()); ok("buttons in place", b.hud.again_rect.size.x > 100 and b.hud.menu_rect.size.x > 100)
	get_tree().quit()
