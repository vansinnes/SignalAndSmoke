extends "res://test/farm.gd"
# high ground and tired men, on the hill at (0,175) of the classic field. Its steepest side is about 46 m from the top.
const TOP := Vector2(0, 175)
const FLAT := Vector2(-60, 0)   # measured below, the rise here is small
const TRIES := 16
const N := Vector2(0, -1)
const S := Vector2(0, 1)
## a and e face each other d metres apart around the middle m, a always to the south
func pair(ia, ie, m, d): return setup([ia, ie], [[m + S * d * 0.5, N], [m + N * d * 0.5, S]])
func duel(m):
	var lost = 0; var they = 0; var e = 0.0
	for k in 6:
		var us = pair(1, 11, m, 55); us[0].may_turn = false; us[1].may_turn = false
		for i in 40: run(1); us[0].morale = 85.0; us[1].morale = 85.0; us[0].tired = 0.0; us[1].tired = 0.0
		lost += us[0].losses; they += us[1].losses; e = us[0].edge
	print("INFO 40 s of fire at 55 m, edge %.2f: hits given %.1f, taken %.1f" % [e, they / 6.0, lost / 6.0])
	return [they / 6.0, lost / 6.0, e]
## a charges e, who holds his fire. Returns seconds to contact, tiredness, morale shock, wins, losses
func charge(ia, m, d):
	var t = 0.0; var tired = 0.0; var shock = 0.0; var won = 0; var lo = 0; var el = 0
	for k in TRIES:
		var us = pair(ia, 11, m, d); var a = us[0]; var e = us[1]; e.hold_fire = true; e.may_turn = false
		a._apply({type = "charge", foe = e}); var was = 0.0
		while a.state == 2 and b.time < 90: was = e.morale; b._physics_process(1.0 / 60)
		t += b.time; tired += a.tired; shock += was - e.morale
		while b.time < 150 and a.active() and e.active(): run(0.5)
		won += int(a.active() and not e.active()); lo += a.losses; el += e.losses
	var r = {t = t / TRIES, tired = tired / TRIES, shock = shock / TRIES, won = won, lost = lo / float(TRIES), killed = el / float(TRIES)}
	print("INFO charge ", r); return r
func march(i, from, to):
	var u = setup([i], [[from, (to - from).normalized()]])[0]; u._apply({type = "goto", at = to, face = (to - from).normalized()}); u.goal = to
	while u.state == 1 and b.time < 200: b._physics_process(1.0 / 60)
	var lag = 0.0
	for k in u.n: lag = maxf(lag, u.pos[k].distance_to(u.to_world(u.off[u.slot[k]])))
	return [b.time, u.tired, lag]
func _ready():
	RenderingServer.render_loop_enabled = false
	seed(4); fresh()
	var side = TOP + N * 46   # middle of the slope towards the enemy
	var far_side = TOP + S * 46
	print("INFO rise over 55 m: slope %.1f, flat %.1f" % [Terrain.at(0, side.y + 27.5) - Terrain.at(0, side.y - 27.5), Terrain.at(FLAT.x, 27.5) - Terrain.at(FLAT.x, -27.5)])
	# 1 shooting
	var hi = duel(side); var lo = duel(far_side); var fl = duel(FLAT)
	ok("edge high %.2f low %.2f flat %.2f" % [hi[2], lo[2], fl[2]], hi[2] > 0.7 and lo[2] < -0.7 and absf(fl[2]) < 0.35)
	ok("high ground gives more hits than it takes, low ground fewer", hi[0] > hi[1] * 1.2 and lo[0] * 1.2 < lo[1])
	ok("aim factors %.2f %.2f %.2f" % [Config.high_aim(1), Config.high_aim(0), Config.high_aim(-1)], Config.high_aim(1) > 1.25 and Config.high_aim(-1) < 0.8)
	# 2 charges
	for i in [1, 5]:
		var d = charge(i, side, 80); var u = charge(i, far_side, 80); var f = charge(i, FLAT, 80)
		ok("%s charge: down %.1f s, flat %.1f, up %.1f" % [["foot", "horse"][int(i == 5)], d.t, f.t, u.t], d.t < f.t and f.t < u.t)
		ok("tired at contact: down %.2f, flat %.2f, up %.2f" % [d.tired, f.tired, u.tired], d.tired <= f.tired and f.tired < u.tired)
		ok("shock: down %.1f, flat %.1f, up %.1f" % [d.shock, f.shock, u.shock], d.shock > f.shock and f.shock > u.shock)
		ok("killed per man lost: down %.2f, flat %.2f, up %.2f" % [d.killed / d.lost, f.killed / f.lost, u.killed / u.lost], d.killed / d.lost > u.killed / u.lost)
	# 3 marching 80 m
	for i in [1, 5, 7]:
		var a = FLAT + S * 40; var c = FLAT + N * 40
		var f = march(i, a, c); var u = march(i, side + N * 40, side + S * 40); var d = march(i, side + S * 40, side + N * 40)
		ok("%s 80 m: down %.0f s, flat %.0f, up %.0f; tired %.2f %.2f %.2f; worst man out of place %.1f m" % [{1: "foot", 5: "horse", 7: "guns"}[i], d[0], f[0], u[0], d[1], f[1], u[1], maxf(u[2], d[2])], d[0] < f[0] and f[0] < u[0] and f[1] < 0.06 and maxf(u[2], d[2]) < 2.0)
	# 4 tiredness curve: 100 m uphill at the double, then rest
	var us = setup([1, 11], [[TOP + N * 105, S], [TOP + S * 12, N]]); var u = us[0]; var e = us[1]; e.hold_fire = true; e.may_turn = false; u._apply({type = "charge", foe = e})
	var from = u.anchor; var curve = []
	while u.anchor.distance_to(from) < 100 and u.state == 2: 
		run(5); curve.append("%.0f m %.2f" % [u.anchor.distance_to(from), u.tired])
	var peak = u.tired; e.gone = true; run(1); u._apply({type = "halt"}); var rest = []
	for k in 6: run(10); rest.append("%.2f" % u.tired)
	print("INFO uphill ", curve, " rest every 10 s ", rest)
	ok("100 m uphill leaves them at %.2f, a minute later %.2f" % [peak, u.tired], peak > 0.5 and peak < 0.72 and u.tired < 0.2)
	# what tired men lose, same men fresh and worn out
	u = pair(1, 11, FLAT, 60)[0]; u.foe = b.units[11]; var fresh_blow = u._blow(0, 0); u.tired = 1.0; ok("tired blow %.3f, fresh %.3f" % [u._blow(0, 0), fresh_blow], u._blow(0, 0) < fresh_blow * 0.8)
	u.foe = null; b.units[11].gone = true; var got = []
	for w in [0.0, 1.0]:
		u.morale = 50.0; u.reload.fill(8.0)
		for k in 80: u.tired = w; u.under_fire = 20.0; run(0.05)
		got.append([u.morale - 50.0, 8.0 - u.reload[0]])
	ok("in 4 s: morale +%.1f fresh, +%.1f tired; loading %.1f and %.1f" % [got[0][0], got[1][0], got[0][1], got[1][1]], got[1][0] < got[0][0] and got[1][1] < got[0][1])
	# 5 officers
	var steep = TOP + N * 46
	for x in range(-40, 41, 5):
		for z in range(105, 155, 5):
			if Terrain.slope(Vector2(x, z), S) > Terrain.slope(steep, S): steep = Vector2(x, z)
	print("INFO steepest at %s, slope %.2f" % [steep, Terrain.slope(steep, S)])
	for w in ["himself", "goto", "fence", "keep"]:
		us = setup([1, 11], [[steep, N], [steep + N * 130, S]]); u = us[0]; us[1].may_turn = false; us[1].hold_fire = true
		if w == "fence": fence(u.anchor + Vector2(-50, -6), u.anchor + Vector2(50, -6))
		if w == "goto": u._apply({type = "goto", at = u.anchor, face = N})
		if w == "keep": u._apply({type = "keep"})
		from = u.anchor; var moves = 0; var last = 0
		for k in 180: run(0.5); moves += int(u.state == 1 and last != 1); last = u.state
		var up = Terrain.at(u.anchor.x, u.anchor.y) - Terrain.at(from.x, from.y); var far = u.anchor.distance_to(from)
		print("INFO %s: moved %.1f m, %.1f m higher, set off %d times, cover %.2f" % [w, far, up, moves, u.cover])
		match w:
			"himself": ok("officer takes the higher ground once", up > 1.0 and far < 12.5 and moves == 1)
			"fence": ok("a fence comes first", u.cover > 0.6 and moves == 1)
			_: ok("stays where he was put (%s)" % w, far < 0.6)
	# an attack that comes over the hill halts on the high side
	for m in [side + N * 9, FLAT]:
		us = setup([1, 11], [[m + S * 70, N], [m + N * 45, S]]); u = us[0]; us[1].hold_fire = true; us[1].may_turn = false; u._apply({type = "attack", foe = us[1]})
		var stops = 0; var last = 1; var at_stop = -1.0
		for k in 180:
			run(0.5); u.morale = 85.0; us[1].morale = 85.0
			if u.state == 0 and last == 1: stops += 1; at_stop = u.gap(us[1])
			last = u.state
		print("INFO attack: halted %d times, last at %.0f m, edge %.2f" % [stops, at_stop, u.edge]); ok("attack halts once and fires", stops == 1)
		if m != FLAT: ok("and on the high ground he halts sooner", at_stop > 48.0)
	get_tree().quit()
