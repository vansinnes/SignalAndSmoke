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
	for q in [["Moscow", ["line", "line", "light", "light", "gunner", "hussar", "dragoon", "line", "line", "line"], ["line", "line", "line", "hussar"], 110], ["Innsbruck", ["grenadier", "line", "gunner", "gunner"], ["hussar", "hussar", "dragoon", "line", "light"], 20], ["Kharkov", ["hussar"], ["line", "gunner"], 20]]:
		get_tree().change_scene_to_file("res://campaign.tscn"); await wait(6)
		var t = get_tree().current_scene; t.desk._shut()
		Realm.S.day = q[3]; Realm.S.armies.clear(); Realm.S.fights.clear(); Realm.S.mail.clear()
		var at = World.city(Realm.find(q[0])) + Vector2(20, 5)
		var a = Realm.raise("ru", at, q[1].map(func(l): return Realm.recruit("ru", l))); var d = Realm.raise(["fr", "ot", "fr"][int(q[3]) % 3], at + Vector2(9, 0), q[2].map(func(l): return Realm.recruit("fr", l)))
		if not Realm.at_war("ru", d.nat): Realm._to_war("ru", d.nat)
		var f = {a = d.id, d = a.id, pos = at, day = 0}; Realm.S.fights.append(f)
		if OS.has_environment("PICS"): t.desk._battle(f); await wait(30); await snap(("m" if q[0] == "Moscow" else "t") + "0")
		var before = Realm.men(a.units); var his = Realm.men(d.units)
		t.fight(f); await wait(8)
		var b = get_tree().current_scene
		print("INFO ", q[0], " kind ", Terrain.kind, " ", Terrain.here, " units ", b.units.map(func(u): return "%d%s%s" % [u.key, u.look, "*" if u.is_reserve else ""]))
		if OS.has_environment("PICS"): await wait(5); await snap(("m" if q[0] == "Moscow" else "t") + "1"); 
		b.player.deploy.begin()
		if OS.has_environment("PICS"): await wait(60); await snap(("m" if q[0] == "Moscow" else "t") + "2")
		var n = 0
		b.player.selected.assign(b.units.filter(func(u): return u.side == 0)); b.ais.append(CommanderAI.new()); b.ais[1].battle = b; b.ais[1].side = 0
		while not b.over and n < 60 * int(OS.get_environment("LONG") if OS.has_environment("LONG") else "840"): await get_tree().process_frame; n += 1
		print("INFO over %s after %d s, winner %d" % [b.over, b.time, b.winner])
		await wait(260)
		if OS.has_environment("PICS"): b.hud.end_t = 9.0; await snap(("m" if q[0] == "Moscow" else "t") + "3")
		b.report_back(not b.over); await wait(8)
		print("PASS back on the map" if get_tree().current_scene is MapTable and Realm.S.fights.is_empty() else "FAIL not back")
		print("INFO mine %d -> %d, his %d -> %d; %s" % [before, Realm.men(Realm.S.armies[a.id].units) if Realm.S.armies.has(a.id) else 0, his, Realm.men(Realm.S.armies[d.id].units) if Realm.S.armies.has(d.id) else 0, Realm.S.log[-1][1]])
	get_tree().quit()
