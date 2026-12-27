extends Node
# headless balance run: AI vs AI (or passive player)
var b
var t0
var worst := 0.0
var args
func _ready():
	args = OS.get_cmdline_user_args()
	seed(int(args[1]) if args.size() > 1 else 1)
	if args.size() > 4: Nations.side = [args[3], args[4]]
	Terrain.want = args[2] if args.size() > 2 else "classic"; b = load("res://main.tscn").instantiate()
	add_child(b)
	b.set_physics_process(false); b.set_process(false)
	if args[0] == "ai":
		var a = CommanderAI.new(); a.side = 0; a.battle = b; b.ais.append(a)
	b.running = true
	Config.level = int(OS.get_environment("LEVEL")) if OS.get_environment("LEVEL") != "" else 1
	t0 = Time.get_ticks_usec()
	var steps = 0
	var next = 30.0
	while not b.over and b.time < 720.0:
		var s = Time.get_ticks_usec()
		b._physics_process(1.0/60)
		for g in b.generals: g.step(1.0/60)
		worst = maxf(worst, (Time.get_ticks_usec()-s)/1000.0)
		steps += 1
		if b.time > next:
			next += 30.0
			var o = "%4d " % b.time
			for u in b.units:
				o += ("|| " if u == b.units[10] else "") + "%s%d/%d%s " % ["" if not u.gone else "x", u.n, u.morale, "HMCXRFGSBP"[u.state] + ("s" if u.form == 2 else "")]
			print(o)
	print("END t=%d win=%d str %.2f %.2f avg %.2f ms/step worst %.1f" % [b.time, b.winner, b.strength(0), b.strength(1), (Time.get_ticks_usec()-t0)/1000.0/steps, worst])
	for u in b.units: print(u.side, " ", u.uname, " n", u.n, " lost ", u.losses, " kills ", u.kills_total)
	get_tree().quit()
