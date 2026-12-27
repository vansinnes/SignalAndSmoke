class_name Names
## Every soldier gets a name from his own number, so he keeps it for life.

static func soldier(side: int, id: int) -> String:
	var a: Array = Nations.of(side).first
	var b: Array = Nations.of(side).last
	return "%s %s" % [a[id % 16], b[(id / 16) % 20]]

static func officer(side: int) -> String:
	return "Captain " + (Nations.of(side).last as Array).pick_random()

static func describe(u: Unit, i: int) -> String:
	var nv := u.nerve[i]
	var sk := u.skill[i]
	var t1 := "nerves of iron" if nv > 0.8 else ("steady" if nv > 0.45 else ("nervous" if nv > 0.2 else "close to running"))
	var t2 := "crack shot" if sk > 1.25 else ("good soldier" if sk > 0.95 else ("average soldier" if sk > 0.75 else "raw recruit"))
	return "%s, %s\n%s, %s, kills: %d" % [soldier(u.side, u.ident[i]), u.uname, t2, t1, u.kills[i]]
