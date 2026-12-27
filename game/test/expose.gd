extends "res://test/tac.gd"
# share of time a holding infantry unit has an enemy within 90 m in its flank or rear, and turns made while fighting
func _ready():
	var tot := 0; var bad := 0; var turns := 0; var fight := 0; var opened := 0; var closed := 0; var how = {}
	for s in 5:
		seed(100 + s); fresh()
		for q in 2:
			var a = CommanderAI.new(); a.side = q; a.battle = b; b.ais.append(a)
		var was = {}
		while not b.over and b.time < 300:
			run(0.5)
			for u in b.units:
				if u.kind != 0 or u.is_reserve or not u.active() or u.form == 2: continue
				var close = b.units.filter(func(e): return e.side != u.side and e.active() and u.gap(e) < 90)
				if u.state in [0, 1] and close.size() > 0:
					tot += 1; var ex = close.any(func(e): return (e.anchor - u.anchor).normalized().dot(u.face) < 0.3); bad += int(ex)
					if ex: var k = ["hold","move"][u.state] + (" own turn" if u.own_turn else "") + (" pinned" if u.target and u.under_fire < 6 else "") + (" cav" if close.filter(func(e): return (e.anchor - u.anchor).normalized().dot(u.face) < 0.3).all(func(e): return e.kind == 1) else ""); how[k] = how.get(k, 0) + 1
				var ot = u.state == 1 and u.own_turn
				if ot and not was.get(u, false):
					var o0 = close.filter(func(e): return e.state != 4 and (e.anchor - u.anchor).normalized().dot(u.face) < 0.3).size(); var o1 = close.filter(func(e): return e.state != 4 and (e.anchor - u.anchor).normalized().dot(u.goal_face) < 0.3).size()
					opened += int(o1 > o0); closed += int(o1 < o0)
					turns += 1; fight += int(u.under_fire < 5)
				was[u] = ot
	print("INFO exposed flank %.1f%% of the time near enemies; officers' own turns %d, of which under fire %d (5 battles)\nINFO turns that opened a flank %d, that closed one %d\nINFO exposed while: %s" % [100.0 * bad / tot, turns, fight, opened, closed, how])
	get_tree().quit()
