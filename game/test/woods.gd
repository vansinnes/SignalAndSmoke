extends "res://test/farm.gd"
# groves and farmsteads: where they stand, what they hide, how they slow and shelter men
func grove(x, z, r): Terrain.woods.append(Vector3(x, z, r))
func on_map(k, sd):
	if b: b.free()
	Terrain.want = k; Terrain.want_seed = sd; b = load("res://main.tscn").instantiate(); add_child(b)
	b.set_physics_process(false); b.set_process(false); b.player.set_process(false); b.ais.clear(); b.running = true
	b.scenery.open_groves(b.units); b.scenery._process(5)
func places():
	var span = {plains = [2, 4], hills = [4, 6], farmland = [3, 5]}
	for k in ["plains", "hills", "farmland"]:
		var bad = {}; var count = {}; var farms = {}; var sizes = []; var worst = 0.0; var mid = 0; var ms = 0
		for sd in range(1, 41):
			Terrain.want = k; Terrain.want_seed = sd; var t = Time.get_ticks_msec(); Terrain.build(); ms = maxi(ms, Time.get_ticks_msec() - t)
			var W = Terrain.woods; count[W.size()] = count.get(W.size(), 0) + 1; farms[Terrain.yards.size()] = farms.get(Terrain.yards.size(), 0) + 1
			if W.size() < span[k][0] or W.size() > span[k][1]: bad["count"] = sd
			if k == "farmland" and Terrain.yards.is_empty(): bad["no farm"] = sd
			var area = [0.0, 0.0]
			for i in W.size():
				var w = W[i]; var p = Vector2(w.x, w.y); sizes.append(w.z)
				if w.z < 16 or w.z > 34: bad["radius"] = sd
				if absf(w.x) + w.z > 285 or absf(w.y) + w.z > 300: bad["outside"] = sd
				for z in range(-300, 301, 3): if p.distance_to(Vector2(Terrain.road_x(z), z)) < w.z + 4: bad["road"] = sd
				if absf(w.y) > 60: area[0 if w.y > 0 else 1] += w.z * w.z
				else: mid += 1
				for j in i: if p.distance_to(Vector2(W[j].x, W[j].y)) < w.z + W[j].z + 20: bad["close together"] = sd
				for y in Terrain.yards: if p.distance_to(Vector2(y.x, y.y)) < w.z + y.z + 10: bad["on a farm"] = sd
			worst = maxf(worst, absf(area[0] - area[1]) / maxf(area[0], area[1]))
			for c in W + Terrain.yards:
				var p = Vector2(c.x, c.y)
				for s in [1, -1]:
					if p.distance_to(Vector2(8, 172 * s)) < c.z + 45: bad["post"] = sd
					for q in [[-84, 105], [-42, 105], [0, 105], [42, 105], [84, 105], [-150, 125], [150, 125], [-24, 152], [24, 152], [-55, 185], [60, 185]]:
						if p.distance_to(Vector2(q[0], q[1] * s)) < c.z + 20: bad["start"] = sd
				for f in Terrain.FA.size(): for m in Terrain.FP[f].size():
					if Terrain.FP[f][m] == 1 and p.distance_to(Terrain.FA[f] + Terrain.FD[f] * (m + 0.5) * 3.0) < c.z: bad["fence inside"] = sd
			for s in [1, -1]: for q in Terrain.STARTS:
				if Terrain.in_trees(Terrain.v3(Vector2(8, 172 * s), 7.4), Terrain.v3(Vector2(q.x, q.y * s), 4.6)) > 20: bad["post blinded"] = sd
		sizes.sort()
		ok("%s, 40 maps: groves %s, farms %s, radius %d to %d (middle one %d), %d between the armies, halves differ by at most %d%%, slowest map %d ms %s" % [k, count, farms, sizes[0], sizes[-1], sizes[sizes.size() / 2], mid, worst * 100, ms, bad], bad.is_empty() and worst < 0.5)
	Terrain.want = "hills"; Terrain.want_seed = 7; Terrain.build(); var one = Terrain.woods.duplicate()
	Terrain.want = "hills"; Terrain.want_seed = 7; Terrain.build(); ok("same seed, same groves", one == Terrain.woods)
func flat(): fresh(); Terrain.H.fill(0.0); Terrain.woods.clear(); Terrain.houses.clear()
func views():
	flat(); ok("the old field has no groves", Terrain.woods.is_empty())
	var V = func(x, y, z): return Vector3(x, y, z)
	grove(0, 0, 25)
	ok("a grove hides what is behind it", not Terrain.clear_view(V.call(0, 2, 100), V.call(0, 2, -100)))
	ok("and what is deep inside", not Terrain.clear_view(V.call(0, 2, 100), V.call(0, 2, -5)))
	ok("not what stands at its edge", Terrain.clear_view(V.call(0, 2, 100), V.call(0, 2, 15)))
	ok("nor what is seen past its corner", Terrain.clear_view(V.call(23.5, 2, 100), V.call(23.5, 2, -100)) and Terrain.clear_view(V.call(60, 2, 100), V.call(60, 2, -100)))
	ok("over the tops the view is free", Terrain.clear_view(V.call(0, 8, 100), V.call(0, 8, -100)))
	ok("from a hill you see over them, but not right behind them", Terrain.clear_view(V.call(0, 30, 100), V.call(0, 2, -100)) and not Terrain.clear_view(V.call(0, 12, 150), V.call(0, 2, -27)))
	ok("it works both ways", not Terrain.clear_view(V.call(0, 2, -27), V.call(0, 12, 150)))
	ok("flag line: " + b.smoke.sight(V.call(0, 4.6, 100), V.call(0, 4.6, -100)), b.smoke.sight(V.call(0, 4.6, 100), V.call(0, 4.6, -100)) == "trees in the way" and b.smoke.sight(V.call(0, 17, 100), V.call(0, 4.6, -100)) == "")
	var t = Time.get_ticks_usec(); for i in 2000: Terrain.in_trees(V.call(0, 2, 100), V.call(i * 0.02, 2, -100))
	print("INFO in_trees %.1f us with one grove" % ((Time.get_ticks_usec() - t) / 2000.0))
	Terrain.woods.clear(); Terrain.houses.append(Vector4(0, 0, 6.9, 6.5))
	ok("a house hides what is behind it", not Terrain.clear_view(V.call(0, 2, 60), V.call(0, 2, -20)) and Terrain.clear_view(V.call(8, 2, 60), V.call(8, 2, -20)) and Terrain.clear_view(V.call(0, 9, 60), V.call(0, 9, -60)))
func speeds():
	var N = Vector2(0, -1)
	for q in [[1, "infantry", 0.75], [5, "cavalry", 0.45], [7, "guns", 0.35]]:
		var d = []
		for w in 2:
			flat(); var u = b.units[q[0]]; only([u]); put(u, Vector2(0, 60), N)
			for g in u.guns.size(): u.guns[g].pos = u.gun_slot(g); u.guns[g].face = N
			if w: grove(0, 0, 90)
			u._apply({type = "goto", at = Vector2(0, -60), face = N}); run(3); var a = u.anchor.y; var p = u.pos[3].y; run(10); d.append([a - u.anchor.y, p - u.pos[3].y])
		ok("%s among trees: %.2f of the speed, the men %.2f" % [q[1], d[1][0] / d[0][0], d[1][1] / d[0][1]], absf(d[1][0] / d[0][0] - q[2]) < 0.03 and absf(d[1][1] / d[0][1] - q[2]) < 0.08)
	var top = []; var drop = []
	for w in 2:
		var f = 0.0; var most = 0.0; var all = []
		for k in 8:
			flat(); var c = b.units[5]; var i = b.units[11]; only([c, i]); put(c, Vector2(0, 70 + k * 0.13), N); put(i, Vector2(0, 0), Vector2(0, 1)); i.hold_fire = true
			if w: grove(0, 0, 90)
			c._apply({type = "charge", foe = i}); var m = 0.0
			while c.state == 2 and b.time < 60:
				var a = c.anchor; m = i.morale
				for s in 3: b._physics_process(1.0/60)
				f = maxf(f, a.distance_to(c.anchor) * 20)
			all.append(roundi(m - i.morale)); most = maxf(most, m - i.morale)
		top.append(f); drop.append(most); print("INFO shock of 8 charges, trees %d: %s" % [w, all])
	ok("charge: %.1f m/s in the open, %.1f among trees; most morale lost at impact %.0f and %.0f" % [top[0], top[1], drop[0], drop[1]], top[1] < 3.0 and top[0] > 8.0 and drop[1] < 3.0)
func shelter():
	var N = Vector2(0, -1); var lost = []
	lost = [0, 0]
	flat(); var me = b.units[1]; var t = b.units[11]; only([me, t]); put(me, Vector2(0, 25), N); put(t, Vector2(0, -25), Vector2(0, 1)); me.target = t
	for k in 30000:
		t.in_grove = k % 2 == 1; var was = t.losses; b.shoot(me, k / 2 % me.n, me.pos[k / 2 % me.n], N); lost[k % 2] += t.losses - was
		if t.n < 110: t.add_man(t.pos[0], t.face, 1.0, 0.5, k, 0.0); t.redress()
		t.morale = 85.0
	ok("musket hits %d in the open, %d among trees: %d%% fewer" % [lost[0], lost[1], 100 - 100 * lost[1] / lost[0]], absf(1.0 - float(lost[1]) / lost[0] - 0.35) < 0.08)
	lost = []
	for w in 3:
		flat(); var g = b.units[7]; var e = b.units[11]; only([g, e]); put(g, Vector2(0, 140), N); put(e, Vector2(0, -40), Vector2(0, 1)); g.target = e; g.ammo = "ball"
		if w == 1: grove(0, 40, 30)
		if w == 2: grove(0, -40, 25)
		for x in g.guns.size(): g.guns[x].pos = g.gun_slot(x)
		for k in 160:
			b.fire_cannon(g, g.guns[k % 4]); if e.n < 110: for j in 10: e.add_man(e.to_world(Vector2(j, 0)), e.face, 1.0, 0.5, k, 0.0); e.redress()
			e.gone = false; e.morale = 85.0
			for s in 5: b._balls(1.0/60)
		for s in 300: b._balls(1.0/60)
		lost.append(e.losses)
	ok("160 balls kill %d in the open, %d behind a grove, %d in the middle of one" % lost, lost[1] < lost[0] * 0.15 and lost[2] < lost[0] * 0.35)
	flat(); Terrain.houses.append(Vector4(0, 40, 6.9, 6.5)); var g = b.units[7]; var e = b.units[11]; only([g, e]); put(g, Vector2(0, 140), N); put(e, Vector2(0, 0), Vector2(0, 1)); g.target = e; g.ammo = "ball"
	for k in 60: b.fire_cannon(g, {pos = Vector2(0, 140), reload = 0.0}); for s in 5: b._balls(1.0/60)
	for s in 300: b._balls(1.0/60)
	print("INFO 60 balls at a company behind a house: %d killed" % e.losses)
	# men walk round a house
	for q in [1, 5, 7]:
		flat(); Terrain.houses.append(Vector4(3, 20, 6.9, 6.5)); var u = b.units[q]; only([u]); put(u, Vector2(0, 50), N); u.tick(0.02); var inside = 0
		for x in u.guns.size(): u.guns[x].pos = u.gun_slot(x)
		u._apply({type = "goto", at = Vector2(0, -15), face = N})
		for s in 60 * 65:
			b._physics_process(1.0/60)
			if s % 20 == 0: for m in u.n: inside += int(u.pos[m].distance_to(Vector2(3, 20)) < 6.85)
		var late = 0; for m in u.n: late += int(u.pos[m].distance_to(u.to_world(u.off[u.slot[m]])) > 2.0)
		ok("%s walks round a house: %d steps through the wall, %d not back in place" % [u.uname, inside, late], inside == 0 and late == 0 and u.anchor.distance_to(Vector2(0, -15)) < 1)
func _ready():
	RenderingServer.render_loop_enabled = false # needs --fixed-fps
	seed(3)
	if DisplayServer.get_name() != "headless": await pictures(); get_tree().quit(); return
	if "shelter" in OS.get_cmdline_user_args(): shelter(); get_tree().quit(); return
	places(); views(); speeds(); shelter()
	get_tree().quit()
func pictures():
	for q in [["plains", 11], ["hills", 12], ["farmland", 13]]:
		on_map(q[0], q[1]); print("INFO ", q, Terrain.woods, Terrain.yards)
		b.env.fog_density = 0.0002; await snap("w_%s_top" % q[0], Vector3(0, 230, 330), Vector3(0, 0, 40), 62); b.env.fog_density = 0.0011
		var w = Terrain.woods[0]
		await snap("w_%s_rider" % q[0], Vector3(w.x + 25, 3.2, w.y + w.z + 45), Vector3(w.x, 3, w.y), 60)
		if q[0] == "farmland": var y = Terrain.yards[0]; await snap("w_farm", Vector3(y.x + 22, 4.5, y.y + 38), Vector3(y.x, 2, y.y), 60)
	var u = b.units[1]; var w = Terrain.woods[-1]; only([u]); put(u, Vector2(w.x, w.y), Vector2(0, -1)); run(1); b.scenery.open_groves(b.units); b.scenery._process(5)
	await snap("w_inside", Vector3(w.x + 6, 5.5, w.y + 16), Vector3(w.x, 1.5, w.y - 4), 60)
	await snap("w_edge", Vector3(w.x + 10, 3.5, w.y + w.z + 22), Vector3(w.x, 2, w.y), 60)
	await snap("w_over", Vector3(w.x, 45, w.y + 45), Vector3(w.x, 0, w.y), 50)
	u.side = 1; b.scenery.open_groves(b.units); b.scenery._process(5)
	await snap("w_enemy", Vector3(w.x, 45, w.y + 45), Vector3(w.x, 0, w.y), 50); u.side = 0
