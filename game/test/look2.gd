extends "res://test/farm.gd"
# two armies up close, in the field
func _ready():
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	for q in [["se", "ru", 13], ["gb", "es", 14], ["pr", "by", 15]]:
		Nations.side = [q[0], q[1]]; if b: b.free()
		Terrain.want = "farmland"; Terrain.want_seed = q[2]; b = load("res://main.tscn").instantiate(); add_child(b)
		b.set_physics_process(false); b.set_process(false); b.player.set_process(false); b.running = true
		var u = b.units; put(u[1], Vector2(0, 40), Vector2(0, -1)); put(u[11], Vector2(4, -4), Vector2(0, 1)); put(u[5], Vector2(-34, 52), Vector2(0, -1)); put(u[10], Vector2(-38, -4), Vector2(0, 1)); run(9)
		b.fallen.frame(b.time, Vector2(-14, 46), 0.3)
		await snap("w_%s" % q[0], Vector3(-19, 3.0, 47), Vector3(-4, 1.0, 34), 55)
		await snap("w_%s" % q[1], Vector3(-16, 2.4, 3), Vector3(-6, 1.1, -4), 55)
	get_tree().quit()
