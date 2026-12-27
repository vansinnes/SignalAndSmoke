extends "res://test/tac.gd"
func _ready():
	# --- accuracy by distance
	for d in [25.0, 50.0, 75.0, 98.0]:
		fresh(); var u = b.units; var a = u[1]; var e = u[11]; only([a, e])
		put(a, Vector2(0, d), Vector2(0, -1)); put(e, Vector2(0, 0), Vector2(0, 1)); e.hold_fire = true; e.may_turn = false
		var shots = 0; var l0 = e.losses
		for f in 60 * 30:
			var pr = a.reload.duplicate(); b._physics_process(1.0/60); a.morale = 85; e.morale = 85
			for i in mini(a.n, pr.size()): if a.reload[i] > pr[i] + 5: shots += 1
		print("INFO at %d m: %d shots, %d hits, %.0f%%" % [d, shots, e.losses - l0, 100.0 * (e.losses - l0) / maxf(shots, 1)])
	# --- the general under fire
	for c in [["alone at 25 m", Vector2(0, 28), 0], ["alone at 50 m", Vector2(0, 53), 0], ["behind his line, 50 m", Vector2(0, 62), 1], ["riding through their ranks", Vector2(0, 0), 0]]:
		var t = []
		for k in 5:
			fresh(); var u = b.units; var e = u[11]; var mine = u[1]
			only([e, mine] if c[2] else [e]); put(e, Vector2(0, 0), Vector2(0, 1))
			if c[2]: put(mine, Vector2(0, 50), Vector2(0, -1))
			var g = b.generals[0]; g.pos = c[1]; g.fpos = c[1] + Vector2(3, 2)
			var z = b.time
			while g.up() and b.time - z < 120: run(0.5); e.morale = 85; mine.morale = 85
			t.append(int(b.time - z))
		print("INFO general %s: seconds until he falls %s (120 = survived)" % [c[0], t])
	# --- skirmishing
	for m in ["steady line", "shaken line", "square"]:
		var il = 0; var cl = 0; var mo = 0; var cm = 0
		for k in 6:
			fresh(); var u = b.units; var inf = u[1]; var c = u[15]; only([inf, c])
			put(inf, Vector2(0, 30), Vector2(0, -1)); put(c, Vector2(0, -80), Vector2(0, 1))
			if m == "square": inf._apply({type = "square"}); inf.guard = false
			run(6); if m == "shaken line": inf.morale = 48
			c._apply({type = "skirmish", foe = inf}); run(90)
			il += inf.losses; cl += c.losses; mo += inf.morale; cm += c.morale
		print("INFO skirmish 90 s vs %s: infantry lost %d (morale %d), cavalry lost %d (morale %d)" % [m, il / 6, mo / 6, cl / 6, cm / 6])
	# does a dash bait infantry on counter-flank into square, and pinning infantry behind it profit?
	fresh(); var u = b.units; only([u[1], u[15]]); put(u[1], Vector2(0, 30), Vector2(0, -1)); put(u[15], Vector2(0, -80), Vector2(0, 1)); u[1]._apply({type = "counter"}); u[15]._apply({type = "skirmish", foe = u[1]})
	var sq = false
	for i in 40: run(1); sq = sq or u[1].form == 2
	ok("a dash baits guarding infantry into square", sq)
	# --- nobody in command
	fresh(); u = b.units
	for i in range(10, 20): u[i].anchor.y += 40; put(u[i], u[i].anchor, u[i].face)
	var m0 = 0.0; for i in 7: m0 += u[i].morale
	b.generals[0].hurt(500); ok("general down, battle goes on", not b.generals[0].up() and not b.over)
	run(34); var m1 = 0.0; var acts = {}
	for i in 7: m1 += u[i].morale
	print("INFO leaderless 34 s: average morale %d -> %d; states %s" % [m0 / 7, m1 / 7, range(7).map(func(i): return "HMCXRFGSBP"[u[i].state])])
	for l in b.hud.lines: print("     news: ", l.t)
	run(4); ok("second in command after 35 s", b.generals[0].up())
	b.generals[0].hurt(500); b.generals[0].down_t = 0.1; run(1); b.generals[0].hurt(500); run(60); ok("after the third he stays down and the battle still runs", not b.generals[0].up() and b.generals[0].lives == 0)
	get_tree().quit()
