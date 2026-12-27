extends "res://test/dep.gd"
# what the screen says about hidden enemies, hidden friends, high ground and the first enemy who comes near
class Fake extends Vision:
	var hid := {}      # unit -> true: the other side can't see it
	func sees(_side: int, u: Unit) -> bool: return not hid.has(u)
	func hide(u: Unit, ago: float) -> void:
		hid[u] = true
		known[1 - u.side][u] = {at = u.anchor, face = u.face, t = battle.time - ago}
var v: Fake
func put(u, a, f):
	u.anchor = a; u.goal = a; u.face = f; u.goal_face = f
	for i in u.n: u.pos[i] = u.to_world(u.off[u.slot[i]])
func aim(p):
	var pl = b.player; pl.cam.look_at(Terrain.v3(p, 1.5)); pl.look_at_ground = p
func run(t):
	for i in int(t * 60): b._physics_process(1.0 / 60)
func fresh(kind := "classic", sd := 0):
	if b: b.free()
	Terrain.want = kind; Terrain.want_seed = sd
	b = load("res://main.tscn").instantiate(); add_child(b); d = b.player.deploy
	b.set_physics_process(false); b.set_process(false); b.player.set_process(false); b.ais.clear()
	v = Fake.new(); v.setup(b); b.vision = v
func _ready():
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	var N = Vector2(0, -1)
	if DisplayServer.get_name() != "headless": await pictures(); get_tree().quit(); return
	fresh(); b.running = true; b.begun = true; run(1); var u = b.units; var pl = b.player; pl._process(0.02)
	key(KEY_3); aim(u[12].anchor); ok("sees the enemy he looks at", pl.looked_enemy() == u[12])
	b.hud._watch_enemy(1.0); ok("no warning at %d m" % u[2].gap(u[12]), b.hud.alarm_at < 0.0)
	v.hide(u[12], 20.0); var was = u[12].anchor; put(u[12], Vector2(200, 0), -N)
	aim(was); ok("hidden: not under the crosshair", pl._aimed(false) != u[12] and pl.looked_enemy() != u[12]); ok("but his ghost is", pl.looked_foe() == u[12] and pl.ghost_of(u[12]).at == was)
	b.generals[0].pos = Vector2(0, 115); pl.order("attack"); ok("attack on the ghost is sent with him as foe", u[2].orders.any(func(o): return o.o.foe == u[12]))
	aim(u[12].anchor); ok("looking at where he really is gives nothing", pl.looked_foe() == null)
	key(KEY_0); aim(u[11].anchor); v.hide(u[10], 5.0); ok("hidden ones are not shared out", range(5).all(func(i): return pl._share_out(u[i], u[11], 5) not in [u[10], u[12]]))
	var g = b.vision.known[0][u[12]]; g.t = b.time - 91.0; ok("the ghost is forgotten after 90 s", pl.ghost_of(u[12]).is_empty()); aim(was); ok("and can't be aimed at", pl.looked_foe() != u[12])
	put(u[12], u[2].anchor + Vector2(0, -100), -N); b.hud._watch_enemy(1.0); ok("a hidden enemy at 100 m gives no warning", b.hud.alarm_at < 0.0)
	v.hid.erase(u[12]); b.hud._watch_enemy(1.0); ok("one you see does", b.hud.alarm_at >= 0.0)
	ok("nobody of yours is hidden", not b.hud.hidden(u[2])); v.hide(u[2], 0.0); ok("now one is", b.hud.hidden(u[2]))
	key(KEY_N); ok("N hides the map", not b.hud.map_on); key(KEY_N); ok("and shows it", b.hud.map_on)
	# places: the classic field has a hill at (-165, 15) that is 8 m high
	var eyes: Array[Vector2] = [Vector2(-165, -90)]
	var top = pl.ground_note({u[2]: {at = Vector2(-165, 15), face = N}}, eyes, " over the enemy"); print("INFO on the hill ", top); ok("on top: high and seen", top.rise > 4.0 and top.hide == "")
	var behind = pl.ground_note({u[2]: {at = Vector2(-165, 75), face = N}}, eyes, " over the enemy"); print("INFO behind it ", behind); ok("behind it: out of sight", behind.hide != "")
	Terrain.woods.assign([Vector3(0, 40, 30)]); ok("in the trees", pl.ground_note({u[2]: {at = Vector2(0, 40), face = N}}, eyes).hide == "in the trees"); Terrain.woods.clear()
	# cost
	var t0 = Time.get_ticks_usec(); b.hud.map.bake(); print("INFO map painted in %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	t0 = Time.get_ticks_usec(); var many: Array[Vector2] = []
	for i in 12: many.append(Vector2(-165 + i, -90))
	for i in 20: pl.ground_note({u[2]: {at = Vector2(-165, 75), face = N}}, many)
	print("INFO one look at a place %.2f ms" % ((Time.get_ticks_usec() - t0) / 20000.0))
	get_tree().quit()
func shot(n):
	b._process(0.3); b.hud.queue_redraw(); RenderingServer.render_loop_enabled = true
	for i in 8: b.grass.follow(Vector2(b.player.cam.position.x, b.player.cam.position.z))
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/s_%s_%d.jpg" % [n, get_window().size.x], 0.92); RenderingServer.render_loop_enabled = false
func pictures():
	var N = Vector2(0, -1)
	fresh("hills", 21); Terrain.woods.assign([Vector3(-90, 10, 24), Vector3(110, -30, 30), Vector3(-95, 80, 34)])
	b.hud.map.bake(); b.deploying = true; d.open(); d.centre = Vector2(0, 150); fr(); key(KEY_1); d.held = "units"; d.from = b.units[0].anchor; d.mouse_ground = Vector2(-90, 82); fr(); await shot("deploy"); Terrain.woods.remove_at(2)
	d.held = null; d.close(); b.player.selected.clear(); b.begun = true; b.running = true
	var u = b.units; run(1); b.generals[0].pos = Vector2(0, 122); b.generals[0].fpos = Vector2(3, 124); b.generals[0].step(0.01)
	for q in [[10, 60, -70], [11, 20, -20], [13, -70, -40], [14, -30, -35], [16, -160, -60]]: put(u[q[0]], Vector2(q[1], q[2]), -N)
	for q in [[11, 12.0], [14, 30.0], [16, 70.0], [15, 25.0]]: v.hide(u[q[0]], q[1])
	u[11].visible = false; u[14].visible = false; u[15].visible = false; u[16].visible = false
	for i in [0, 2, 5, 8]: v.hide(u[i], 0.0)
	b.time += 60.0; for x in v.known[0].values(): x.t += 60.0
	for x in u: x.seen_t = b.time
	u[1].tired = 0.45; u[2].tired = 0.8; u[5].tired = 0.9
	b.player.yaw = 0.0; b.player.pitch = -0.12; b.player.dist = 12.0; b.hud.alarm_at = b.time - 1.0; b.generals[0].step(0.01)
	b.player.sent[u[0]] = {at = Vector2(-120, 30), face = N, cover = false, t = b.time, order = 0.0}
	b.player.sent[u[4]] = {at = Vector2(100, 30), face = N, cover = true, t = b.time, order = 0.0}
	for i in 7: b.hud.log_line("News line number %d for the size of it" % i, Color.WHITE)
	key(KEY_3); for i in 5: b.player._process(0.2)
	await shot("battle")
	b.hud.alarm_at = 0.0; key(KEY_F); for i in 3: b.player._process(0.1)
	await shot("drill"); key(KEY_F)
	b.player._start_placing(false); for i in 14: b.player._process(0.2); OS.delay_msec(60)
	await shot("place")
	b.player._stop_placing(); b.running = false; await shot("help")
