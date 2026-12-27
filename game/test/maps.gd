extends "res://test/look.gd"
func fresh_on(k, sd):
	if b: b.free()
	Terrain.want = k; Terrain.want_seed = sd
	b = load("res://main.tscn").instantiate(); add_child(b)
	b.set_physics_process(false); b.set_process(false); b.player.set_process(false); b.ais.clear(); b.running = true
func _ready():
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	for q in [["plains", 11], ["hills", 12], ["farmland", 13]]:
		var t = Time.get_ticks_msec(); fresh_on(q[0], q[1]); print("INFO ", q, " built in ", Time.get_ticks_msec() - t, " ms, ", Terrain.FA.size(), " fences")
		b.env.fog_density = 0.0002
		await snap("m_%s_top" % q[0], Vector3(0, 190, 330), Vector3(0, 0, 40), 60)
		b.env.fog_density = 0.0011
		await snap("m_%s_low" % q[0], Vector3(-20, 9, 150), Vector3(0, 3, 0), 60)
	var f = 0
	for i in Terrain.FA.size(): if Terrain.FS[i] == 0 and absf(Terrain.FA[i].x) < 150 and absf(Terrain.FA[i].y) < 120: f = i
	var p = Terrain.FA[f] + Terrain.FD[f] * 9; var n = Terrain.FD[f].orthogonal() * 7
	await snap("m_fence", Vector3(p.x + n.x, 2.0, p.y + n.y), Vector3(p.x, 0.6, p.y), 60)
	get_tree().quit()
