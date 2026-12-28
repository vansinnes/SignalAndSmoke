extends Node
## Pictures of the campaign screens. Needs --fixed-fps and a display.
var t
func snap(n, frames := 3):
	RenderingServer.render_loop_enabled = true
	for i in frames: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/%s.jpg" % n, 0.9)
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
func wait(n):
	for i in n: await get_tree().process_frame
func _ready():
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	seed(2); Realm.S = {}
	t = load("res://campaign.tscn").instantiate(); get_tree().root.add_child.call_deferred(t); await wait(4)
	Realm.new_game("se"); t.begin(); t.desk._next_matter()
	var a = Realm.S.armies.values().filter(func(x): return x.nat == "se")[0]
	Realm._to_war("se", "dk")
	for c in ["Malmö", "Copenhagen", "Christiania", "Berlin", "Vienna"]:
		var r = Realm.route(a, World.city(Realm.find(c))); print("INFO Stockholm to ", c, ": ", r.get("weeks", r.get("why")))
	print("INFO hire: '", Realm.hire(0), "'"); var i = Realm.find("Stockholm")
	for k in 4: Realm.S.prov[i].garrison.append(Realm.recruit("se", "line"))
	var b = Realm.raise("se", World.city(i), Realm.S.prov[i].garrison.duplicate(), Realm.S.nat.se.staff[0]); Realm.S.prov[i].garrison.clear()
	Realm.launch("se", World.harbour(i), 4)
	print("INFO join: '", Realm.join_up(a, b), "' order: '", Realm.order(a, World.city(Realm.find("Copenhagen"))), "'")
	Realm.S.prov[i].garrison.append(Realm.recruit("se", "light"))
	t.restock(true); t.select_army(a.id); t.far_want = 8.0; t.desk.open_page("generals"); await wait(60); await snap("c1")
	t.desk.open_page("generals"); t.army = 0; t.prov = i; Realm.train(i, "line"); Realm.train(i, "hussar"); Realm.start_work(i, "mill"); t.desk.fill(); await wait(5); await snap("c2")
	for w in 6:
		t.end_week(); await wait(70); Realm.S.mail.clear(); t.desk._shut()
		print("INFO week ", Realm.S.week, " ", Realm.near(a.pos), " ship ", a.ship, " pos ", a.pos, " with same ", b.pos == a.pos, " fights ", Realm.S.fights.size(), " ", Realm.news.filter(func(n): return n[2] != Vector2.INF).map(func(n): return n[0]).slice(0, 4))
		for f in Realm.S.fights.duplicate(): Realm.S.fights.erase(f); Realm.settle(f)
	t.desk.fill(); await snap("c3")
	get_tree().quit()
