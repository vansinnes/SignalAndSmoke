extends "res://test/farm.gd"
# do cannon balls skip, and only when they come in low?
func shot(from, dir, down):
	var n = MeshInstance3D.new(); b.add_child(n); var sp = 125.0
	b.balls = [{p = Terrain.v3(from, 1.5), v = Vector3(dir.x * cos(down), -sin(down), dir.y * cos(down)) * sp, side = 0, u = b.units[7], node = n, hits = 0, bounces = 0, dug = false}] as Array[Dictionary]
	var ball = b.balls[0]; var last = ball.p; var g = 0
	while not b.balls.is_empty() and g < 1500: last = ball.p; b._balls(1.0 / 60); g += 1
	return [ball.bounces, int(Vector2(last.x, last.z).distance_to(from)), ball.dug]
func _ready():
	fresh(); only([b.units[7]])
	for deg in [2, 5, 8, 12, 16, 25, 40]:
		var r = shot(Vector2(-60, 150), Vector2(0, -1), deg_to_rad(deg)); print("INFO comes in at %d deg: %d bounces, stops after %d m, digs in: %s" % [deg, r[0], r[1], r[2]])
	# a column three ranks of units deep
	var tot = {hits = 0, after = 0, shots = 0, dug = 0, bn = 0}
	for k in 60:
		var us = setup([7, 11, 12, 13], [[Vector2(0, 200), Vector2(0, -1)], [Vector2(0, -20), Vector2(0, 1)], [Vector2(0, -60), Vector2(0, 1)], [Vector2(0, -100), Vector2(0, 1)]]) if k % 12 == 0 else null
		if us: for q in us: q.may_turn = false; q.hold_fire = true
		var u = b.units; var h0 = u[11].losses + u[12].losses + u[13].losses; var t = u[11]
		u[7].target = t; u[7].aim_point = Vector2.INF
		if not b.fire_cannon(u[7], u[7].guns[k % 4]): continue
		var ball = b.balls[-1]; var g = 0; var first = 0; tot.shots += 1
		while not b.balls.is_empty() and g < 1500:
			var n0 = u[11].losses + u[12].losses + u[13].losses; var bn = ball.bounces; b._balls(1.0 / 60); g += 1
			if bn > 0: tot.after += u[11].losses + u[12].losses + u[13].losses - n0
		tot.hits += u[11].losses + u[12].losses + u[13].losses - h0; tot.dug += int(ball.dug); tot.bn += ball.bounces
	print("INFO %d shots at 220 m: %d men hit, %d of them by a ball that had already bounced, %.1f bounces a shot, %d dug in" % [tot.shots, tot.hits, tot.after, tot.bn / float(tot.shots), tot.dug])
	get_tree().quit()
