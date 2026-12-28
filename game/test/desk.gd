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
	await snap("c1")
	Realm.new_game("fr"); t.begin(); await wait(3); t.desk._welcome(); await wait(2); await snap("c2")
	t.desk._next_matter(); await wait(40); await snap("c2"); t.far_want = 9.0; t.prov = World.prov_at(World.city(Realm.find("Lille"))); t.fly_to(World.city(Realm.find("Lille"))); t.desk.fill(); await wait(60); await snap("c3")
	var a = Realm.S.armies.values()[0]; t.select_army(a.id); print("order: ", Realm.order(a, World.city(Realm.find("London")))); t.desk.open_page("treasury"); await wait(60); await snap("c4")
	t.desk.open_page("courts"); t.army = 0; t.prov = -1; t.far_want = 34.0; t.look_want = World.size * 0.5; t.desk.fill(); await wait(80); await snap("c5")
	t.desk.open_page("courts"); await wait(3); await snap("c6")
	for i in 40:
		if Realm.S.fights.size() > 0: break
		Realm.S.mail.clear(); t.desk._shut(); t.end_day(); await wait(50)
	print("day ", Realm.S.day, " fights ", Realm.S.fights.size()); await wait(40); await snap("c7")
	get_tree().quit()
