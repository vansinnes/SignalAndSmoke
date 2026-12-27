extends "res://test/farm.gd"
# the weight of a cavalry charge: how deep it gets, what it costs, what is left. Units 15 light, 16 heavy, 1 infantry, 12 pins it in front
const TRIES := 12
const N := Vector2(0, -1)
const S := Vector2(0, 1)
## c charges the infantry once and is watched for `t` seconds
func trial(ci, how, t := 45.0):
	fresh(); var u = b.units; var inf = u[1]; var c = u[ci]; var pin = u[12]
	only([inf, c, pin] if how == "pinned flank" else [inf, c]); put(inf, Vector2(0, 30), N); inf.may_turn = false
	var from = Vector2(0, -70)
	match how:
		"flank": from = Vector2(115, 31)
		"pinned flank": from = Vector2(115, 31); put(pin, Vector2(0, -28), S)
		"rear": from = Vector2(0, 131)
		"column": inf.set_form(1); put(inf, Vector2(0, 30), N)
		"square", "shaken square": inf.set_form(2); put(inf, Vector2(0, 30), N)
	put(c, from, (Vector2(0, 30) - from).normalized())
	run(0.5 if how != "pinned flank" else 5.0)
	if how == "empty": inf.reload.fill(9.0); inf.hold_fire = true
	if how == "shaken" or how == "shaken square": inf.morale = 45.0
	c._apply({type = "charge", foe = inf})
	var r = {depth = 0.0, through = 0, sp = 0.0, down = 0, broke = 0, stuck = false, shock = 0.0, before = 0, cl0 = 0, clear = 0.0}
	var way = (inf.anchor - c.anchor).normalized(); var front = -1e9; var z = b.time + t; var hit = -1.0; var most = []
	while b.time < z:
		if hit < 0: inf.alarm = -99.0; r.before = inf.morale; r.cl0 = c.losses; r.sp = c.charge_v
		b._physics_process(1.0 / 60)
		if hit < 0 and c.state in [3, 8]:
			hit = b.time; r.shock = r.before - inf.morale; front = 1e9
			for q in inf.pos: front = minf(front, q.dot(way))
		if hit > 0 and c.state == 8 and c.brk == 0:
			most = Array(c.pos).map(func(q): return q.dot(way) - front)
			r.down = maxi(r.down, Array(inf.down).filter(func(d): return d > 0.0).size())
		if hit > 0 and c.state == 3 and not r.stuck and inf.kind == 0: r.stuck = true
		r.broke = maxi(r.broke, inf.broke_count)
		r.clear = maxf(r.clear, -1.0 if inf.gone else c.anchor.distance_to(inf.anchor) if hit > 0 and c.state == 8 and c.brk == 2 else 0.0)
	most.sort()
	if most.size() > 0: r.depth = most[most.size() / 2]; r.through = 100 * most.filter(func(d): return d > 3.4).size() / most.size()
	r.lost = inf.losses; r.cav = c.losses; r.morale = inf.morale; r.cstate = "HMCXRFGSBP"[c.state]; r.cm = c.morale; r.cb = c.broke_count
	return r
func many(ci, how, tries := TRIES):
	var a = {depth = 0.0, through = 0.0, sp = 0.0, down = 0.0, broke = 0.0, stuck = 0.0, shock = 0.0, lost = 0.0, cav = 0.0, cl0 = 0.0, clear = 0.0, cb = 0.0}
	for k in tries:
		seed(k + 1); var r = trial(ci, how)
		for q in a: a[q] += float(r[q])
	for q in a:
		if not q in ["broke", "cb", "stuck"]: a[q] /= tries
	print("INFO %-6s %-13s hits at %.1f m/s, middle rider %5.1f m deep, %3d%% through, stopped %2d; line broke %2d of %d, lost %4.1f, %4.1f thrown down, shock %4.1f; riders lost %4.1f (%.1f before contact), broke %d; clear %.0f m" % ["light" if ci == 15 else "heavy", how, a.sp, a.depth, a.through, a.stuck, a.broke, tries, a.lost, a.down, a.shock, a.cav, a.cl0, a.cb, a.clear])
	return a
func horse(ia, ib, tries := TRIES):
	var won = 0; var la = 0; var lb = 0; var both = 0
	for k in tries:
		seed(k + 1); var us = setup([ia, ib], [[Vector2(0, 40), N], [Vector2(0, -60), S]])
		us[0]._apply({type = "charge", foe = us[1]}); us[1]._apply({type = "charge", foe = us[0]})
		while b.time < 60 and us[0].broke_count + us[1].broke_count == 0:
			b._physics_process(1.0 / 60); both |= int(us[0].ploughing() and us[1].ploughing())
		won += int(us[0].broke_count == 0 and us[1].broke_count > 0); la += us[0].losses; lb += us[1].losses
	print("INFO %s against %s head-on: won %d of %d, lost %.1f, enemy lost %.1f" % [b.units[ia].what(), b.units[ib].what(), won, tries, float(la) / tries, float(lb) / tries])
	return [won, both]
func _ready():
	RenderingServer.render_loop_enabled = false
	if DisplayServer.get_name() != "headless": await film(); get_tree().quit(); return
	var h = many(16, "steady"); var l = many(15, "steady")
	if OS.get_environment("QUICK") == "1": many(16, "shaken"); many(15, "pinned flank"); many(16, "pinned flank"); horse(6, 15); get_tree().quit(); return
	ok("heavy goes deep into a steady line, light is stopped", h.through >= 50 and l.through <= 25)
	ok("a steady line usually holds", h.broke <= TRIES * 0.25 and l.broke <= TRIES * 0.1)
	ok("losses: line %.0f, dragoons %.0f" % [h.lost, h.cav], h.lost >= 13 and h.lost <= 27 and h.cav >= 7 and h.cav <= 16)
	many(16, "empty"); many(15, "empty")
	var hs = many(16, "shaken"); var ls = many(15, "shaken"); ok("heavy breaks a shaken line", hs.broke >= TRIES - 1)
	var hf = many(16, "pinned flank"); var lf = many(15, "pinned flank"); ok("in the flank of a pinned line", hf.broke >= TRIES - 1 and lf.broke >= TRIES * 0.6)
	many(16, "flank"); many(15, "flank"); many(16, "rear"); many(15, "rear"); many(16, "column"); many(15, "column")
	var hq = many(16, "square"); var lq = many(15, "square"); ok("a steady square holds", hq.broke + lq.broke == 0 and hq.depth == 0.0)
	many(16, "shaken square"); many(15, "shaken square")
	var x = horse(6, 15); ok("horse rides through horse, heavy beats light", x[1] and x[0] >= TRIES * 0.7); horse(5, 15); horse(15, 5); horse(6, 16); horse(16, 6)
	get_tree().quit()
## dragoons through a line, seen from the side at eye height
func film():
	seed(3); fresh(); var u = b.units; var inf = u[1]; var c = u[16]; only([inf, c])
	put(inf, Vector2(0, 30), N); put(c, Vector2(0, -50), S); inf.may_turn = false
	c._apply({type = "charge", foe = inf}); var eye = Vector3(13.5, 1.8, 24.5); var at = Vector3(5, 0.9, 31.5)
	while c.state == 2: b._physics_process(1.0 / 60); inf.alarm = -99.0
	for k in 8:
		await snap("imp%d" % k, eye, at, 55)
		print("INFO picture %d: t %.1f state %d%d, down %d, lost %d/%d" % [k, b.time, c.state, c.brk, Array(inf.down).filter(func(d): return d > 0.0).size(), inf.losses, c.losses])
		run([0.45, 0.25, 0.25, 0.3, 0.4, 0.9, 1.2, 0.1][k])
	await snap("imp_far", Vector3(45, 14, 20), Vector3(0, 0, 60), 60)
