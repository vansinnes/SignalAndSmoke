extends Node
# pictures of the main menu, and that choosing works
func _ready():
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	var m = load("res://menu.tscn").instantiate(); add_child(m)
	Nations.side = ["fr", "at"]; for s in 2: m.show_side(s)
	Nations.gens = [2, 3]; Nations.troops = [10, 8]; Nations.men = 120
	await snap(m, "m1")
	m.ui._go("quick"); m.ui._nation(0, "se"); m.ui._nation(1, "dk")
	print("INFO chosen ", Nations.side, " PASS" if Nations.side == ["se", "dk"] else " FAIL")
	m.ui._nation(0, "dk"); print("INFO same army swaps sides: ", Nations.side, " PASS" if Nations.side == ["dk", "se"] else " FAIL")
	for i in 90: await get_tree().process_frame
	await snap(m, "m2")
	m.ui._go("help"); await snap(m, "m3")
	m.ui._go("main"); Options.open(m)
	await snap(m, "m4")
	var o = get_children().back().get_child(0); o.page = "screen"; o._fill(); await snap(m, "m5")
	for i in 4:
		Settings.pick_preset(i); Settings.use()
		print("INFO %s: scale %.2f msaa %d detail %.2f" % [Settings.NAMES[i], get_tree().root.scaling_3d_scale, get_tree().root.msaa_3d, Config.DETAIL])
	Settings.V.loud = 0.5; Settings.V.ui = 1.1; Settings.save(); Settings.V.loud = 1.0; Settings.start(get_tree())
	print("INFO saved and read back ", "PASS" if Settings.V.loud == 0.5 and Settings.V.preset == 3 else "FAIL", " volume ", AudioServer.get_bus_volume_db(0))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.FILE))
	get_tree().quit()
func snap(_m, n):
	for i in 3: await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.9); RenderingServer.render_loop_enabled = false
