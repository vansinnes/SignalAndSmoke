extends Node
# pictures of the main menu, and that choosing works
func _ready():
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	Nations.side = ["fr", "at"]
	var m = load("res://menu.tscn").instantiate(); add_child(m); m.set_process(false)
	Nations.side = ["fr", "at"]; for s in 2: m._show(s)
	var k = 0
	for p in [["fr", "at"], ["se", "ru"], ["gb", "es"], ["pr", "by"]]:
		m.press("nat0_" + p[0]); m.press("nat1_" + p[1]); k += 1
		print("INFO chosen ", Nations.side, " PASS" if Nations.side == p else " FAIL")
		await snap(m, "n%d" % k)
	m.press("nat0_by"); print("INFO same army swaps sides: ", Nations.side)
	m.press("help"); await snap(m, "n5")
	get_tree().quit()
func snap(m, n):
	m._process(0.0); RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.9); RenderingServer.render_loop_enabled = false
