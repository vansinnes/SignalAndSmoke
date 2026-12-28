extends Node
## From the map into a battle and back again.
var me
func snap(n):
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.9)
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
func wait(n): for i in n: await get_tree().process_frame
func _ready():
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	reparent.call_deferred(get_tree().root); await wait(2); get_tree().current_scene = null
	seed(5); Realm.new_game("ru")
	var big = ["grenadier", "line", "line", "line", "light", "hussar", "dragoon", "gunner", "line", "line"]
	for q in [["Kiev", [big, big], [big, big], 2], ["Berlin", [big, big, big], [big, big], 3], ["Kharkov", [["hussar"], ["line", "gunner"]], [["line", "light"]], 20]]:
		get_tree().change_scene_to_file("res://campaign.tscn"); await wait(6)
		var t = get_tree().current_scene; t.desk._shut()
		Realm.S.week = q[3]; Realm.S.armies.clear(); Realm.S.fights.clear(); Realm.S.mail.clear()
		var at = World.city(Realm.find(q[0])) + Vector2(20, 5)
		var a = q[1].map(func(c): return Realm.raise("ru", at, c.map(func(l): return Realm.recruit("ru", l)))); var d = q[2].map(func(c): return Realm.raise("fr", at + Vector2(9, 0), c.map(func(l): return Realm.recruit("fr", l))))
		for g in [a, d]: for k in range(1, g.size()): Realm.join_up(g[0], g[k])
		if not Realm.at_war("ru", "fr"): Realm._to_war("ru", "fr")
		Realm.S.fights.clear(); Realm._clash(d[0], a[0].id, {}); var f = Realm.S.fights[0]
		if OS.has_environment("PICS"): t.desk._battle(f); await wait(30); await snap("t0")
		t.fight(f); await wait(8)
		var b = get_tree().current_scene
		print("INFO ", q[0], " generals ", b.generals.map(func(g): return g.title), " units ", b.units.size(), " ais ", b.ais.size())
		if OS.has_environment("PICS"): await wait(5); await snap("t1")
		b.player.deploy.begin()
		if OS.has_environment("PICS"): await wait(60); await snap("t2")
		var me = CommanderAI.new(); me.battle = b; me.side = 0; me.me = 0; b.ais.append(me)   # stands in for the player
		var n = 0; var t0 = Time.get_ticks_msec(); var lines = []
		while not b.over and n < 60 * int(OS.get_environment("LONG") if OS.has_environment("LONG") else "840"):
			await get_tree().process_frame; n += 1
			for l in b.hud.lines.map(func(x): return x.t): if "\"" in str(l) and not str(l) in lines: lines.append(str(l)); print("   %d s %s" % [b.time, str(l).substr(0, 150)])
			if OS.has_environment("PICS") and n == 60 * 75: await snap("t3")
		print("INFO over %s after %d s, winner %d, %.1f ms per frame" % [b.over, b.time, b.winner, float(Time.get_ticks_msec() - t0) / n])
		await wait(10); b.report_back(not b.over); await wait(8)
		print("PASS back on the map" if get_tree().current_scene is MapTable and Realm.S.fights.is_empty() else "FAIL not back")
		print("INFO ", Realm.S.armies.values().map(func(x): return "%s %d" % [x.leader, Realm.men(x.units)]), " ", Realm.S.log.slice(-2).map(func(x): return x[1]))
		if OS.has_environment("ONE"): break
	get_tree().quit()
