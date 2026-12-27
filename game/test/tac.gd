extends "res://test/func.gd"
func put(u, a, f):
	u.gone = false; u.visible = true
	u.anchor = a; u.goal = a; u.face = f; u.goal_face = f; u.morale = 85.0
	for i in u.n: u.pos[i] = u.to_world(u.off[u.slot[i]])
func only(list):
	for x in b.units: if not x in list: x.gone = true
	for g in b.generals: g.pos = Vector2(300, 300 if g.side == 0 else -300); g.fpos = g.pos
func _ready():
	var N := 10
	# menus and paces by key
	fresh(); var u = b.units
	b.generals[0].pos = Vector2(-42, 118); only([u[1]]); put(u[1], Vector2(-42, 105), Vector2(0, -1))
	b.generals[0].pos = Vector2(-42, 118)
	key(KEY_2); key(KEY_F); ok("combat menu opens", b.player.drill); key(KEY_3); ok("menu closed, still unit 2", not b.player.drill and b.player.selected == [u[1]])
	run(25); ok("50 paces = %.1f m" % (105 - u[1].anchor.y), absf(105 - u[1].anchor.y - 37.5) < 0.6 and u[1].face.dot(Vector2(0, -1)) > 0.99)
	key(KEY_F); key(KEY_5); run(2); ok("movement menu face", u[1].state == 1 or u[1].facing_lock > 0)
	b.player.order("skirmish"); ok("infantry can't skirmish", not b.nets[0].msgs.any(func(m): return m.type == "skirmish"))
	# officer turns to a threat on his side
	var t := 0.0; var turned := 0; var kept := 0
	for k in N:
		fresh(); u = b.units; var e = u[11]; only([u[1], e]); put(u[1], Vector2(0, 0), Vector2(0, -1)); put(e, Vector2(110, 10), Vector2(-1, 0)); e.may_turn = false; e.hold_fire = true
		if k % 2 == 1: u[1].may_turn = false
		run(22)
		if k % 2 == 0: turned += int(u[1].face.dot(Vector2(1, 0)) > 0.9)
		else: kept += int(u[1].face.dot(Vector2(0, -1)) > 0.99)
	ok("officers turned %d/6, kept facing when told %d/6" % [turned, kept], turned >= 5 and kept >= 5)
	for mode in ["alone", "pinned", "pinned+cav guard", "pinned+inf guard", "head-on"]:
		var broke := 0; var lost := 0; var cl := 0; var gl := 0; var got := 0
		for k in N:
			fresh(); u = b.units
			var inf = u[1]; var pin = u[12]; var c = u[15]; var g = u[6]
			var l = [inf, c]
			if mode != "alone" and mode != "head-on": l.append(pin)
			if "cav" in mode: l.append(g)
			only(l)
			put(inf, Vector2(0, 30), Vector2(0, -1)); put(c, Vector2(-70, -90), Vector2(0, 1))
			if pin in l: put(pin, Vector2(0, -28), Vector2(0, 1))
			if g in l: put(g, Vector2(30, 55), Vector2(0, -1)); g._apply({type = "counter"})
			if "inf" in mode: inf._apply({type = "counter"})
			run(6)
			c._apply({type = "charge" if mode == "head-on" else "flank", foe = inf})
			var z = b.time + 60
			var bb = false
			while b.time < z:
				run(1); bb = bb or inf.broke_count > 0
				if c.state == 3 or c.state == 2: got |= 0
			broke += int(bb); lost += inf.losses; cl += c.losses; gl += g.losses
		print("INFO %-18s line broke %2d of %d, line lost %d, flanking cavalry lost %d, guard lost %d" % [mode, broke, N, lost / N, cl / N, gl / N])
	get_tree().quit()
