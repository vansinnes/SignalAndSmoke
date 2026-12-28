extends Node
# volley and charge: how many fire together, and does the charge follow
var b
func _ready():
	var sums := {}
	for start in [90.0, 50.0, 35.0]:
		for k in 5:
			seed(k + 1); Battle.brief = {}; Terrain.want = "plains"
			b = load("res://main.tscn").instantiate(); add_child(b)
			b.set_physics_process(false); b.set_process(false); b.player.set_process(false); b.ais.clear(); b.deploying = false; b.running = true
			var u = b.units[1]; var e = b.units[11]
			for x in b.units:
				if x != u and x != e: x.anchor += Vector2(0, 2000); for i in x.n: x.pos[i] += Vector2(0, 2000)
			put(u, Vector2(0, start / 2), Vector2(0, -1)); put(e, Vector2(0, -start / 2), Vector2(0, 1))
			b.generals[0].pos = Vector2(0, 80); b.generals[1].pos = Vector2(0, -80)
			if start < 60: run(12.0 + k * 1.7)
			u._apply({type = "vcharge", foe = e})
			if k == 3: u.officer_down = 10.0
			var t0 = b.time; var shots := []; var prev := Array(u.reload); var s0 = -1; var charged = -1.0; var stage := []
			while b.time - t0 < 75.0 and charged < 0.0 and u.state != Unit.St.ROUT and e.active():
				var before = u.reload.duplicate(); var nn = u.n
				b._physics_process(1.0 / 60)
				var c := 0
				if u.n == nn: for i in u.n: if u.reload[i] > before[i] + 1.0: c += 1
				if c: shots.append([b.time - t0, c])
				var now = "%s/%d/%d/%s" % [u.plan, u.salvo, u.state, b.vision.sees(0, e)]
				if u.salvo == 1 and k == 4: b.smoke.thicken(Vector2(u.anchor.x, u.anchor.y - 12), 3.0)
				if stage.is_empty() or stage.back()[1] != now: stage.append([snappedf(b.time - t0, 0.1), now])
				if u.state == Unit.St.CHARGE: charged = b.time - t0
			# the most shots in any one second, and all others
			var best := 0; var all := 0
			for q in shots:
				all += q[1]; var c := 0
				for w in shots: if w[0] >= q[0] and w[0] < q[0] + 1.0: c += w[1]
				best = maxi(best, c)
			var c0 = b.time; var hit = -1.0
			while b.time - c0 < 15.0 and hit < 0.0:
				b._physics_process(1.0 / 60)
				if u.state in [Unit.St.MELEE, Unit.St.PURSUE] or not e.active(): hit = b.time - c0
			print("%s contact after %.1f s, enemy state %d men %d | " % ["PASS" if charged > 0 and best > all * 0.85 else "FAIL", hit, e.state, e.n])
			print("INFO from %d m: men %d, shots %d, most in 1 s %d, charge at %.1f, gap %.0f, morale %.0f, state %d | " % [start, u.n, all, best, charged, u.gap(e), u.morale, u.state], str(stage).left(330))
			b.free()
	get_tree().quit()
func put(u, a, f):
	u.anchor = a; u.goal = a; u.face = f; u.goal_face = f
	for i in u.n: u.pos[i] = a + u.right() * u.off[u.slot[i]].x - f * u.off[u.slot[i]].y
func run(t):
	var z = b.time + t
	while b.time < z: b._physics_process(1.0 / 60)
