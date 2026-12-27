extends Node
# The enemy general: whole battles for every kind of general and field, then new against old.
# Args: "styles", "versus <first seed> <how many>", nothing = styles.
class Eyes extends Vision:
	## A simple stand-in: clear view from any unit of his within 350 m. Checked twice a second.
	var seen := [{}, {}]
	var next := 0.0
	var blind := false
	func step(_dt: float) -> void:
		if battle.time < next: return
		next = battle.time + 0.5
		for s in 2:
			seen[s].clear()
			if blind and battle.time < 60.0: continue
			for u in battle.units:
				if u.side == s or u.gone: continue
				for f in battle.units:
					if f.side != s or not f.active(): continue
					var d: float = f.anchor.distance_to(u.anchor)
					if d < 350.0 and (d < 60.0 or not Terrain.wooded(u.anchor)) and Terrain.clear_view(Terrain.v3(f.anchor, 2.0), Terrain.v3(u.anchor, 2.0)):
						seen[s][u] = true
						known[s][u] = {at = u.anchor, face = u.face, t = battle.time}
						break
	func sees(side: int, u: Unit) -> bool: return seen[side].has(u)
	func last_seen(side: int, u: Unit) -> Dictionary: return known[side].get(u, {})
var b
func ok(n, c): print(("PASS " if c else "FAIL ") + n)
func fresh(kind, sd, blind := false):
	if b: b.free()
	seed(sd); Terrain.want = kind; Terrain.want_seed = sd
	b = load("res://main.tscn").instantiate(); add_child(b)
	seed(sd * 7 + 1)
	b.set_physics_process(false); b.set_process(false); b.player.set_process(false)
	var v = Eyes.new(); v.blind = blind; b.vision = v; v.setup(b); v.step(0.0)
	b.ais.clear(); b.running = true; Config.level = 1
func add(side, style):
	var a = OldGeneral.new() if style == "old" else CommanderAI.new()
	a.side = side; a.battle = b
	if style != "old": a.style = style
	b.ais.append(a); return a
func tick():
	b._physics_process(1.0/60)
	for g in b.generals: g.step(1.0/60)
func run_for(t):
	var e = b.time + t
	while b.time < e: tick()
func _ready():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] == "versus": versus(int(args[1]), int(args[2]), args[3] if args.size() > 3 else "")
	else: styles(args[1] if args.size() > 1 else "")
	b.free()
	get_tree().quit()
func styles(only):
	# blind at first: the scout must go out and come back, and the line must not freeze
	if only == "" or only == "scout":
		fresh("hills", 5, true); var a = add(1, "attacker"); var z0 = a.scout; var far = -999.0; var out = 0.0; var back = -1.0
		while b.time < 130.0 and not b.over:
			tick()
			if a.scouting and out == 0.0: out = b.time
			if a.scout: far = maxf(far, a.scout.anchor.y)
			if out > 0.0 and not a.scouting and back < 0.0: back = b.time
		ok("scout sent out at %d s, reached z = %d, called back at %d s" % [out, far, back], out > 0 and out < 25 and far > -60 and back > 55)
		ok("the line went on: %d m from where it began" % (a._middle(a._line()).y + 105), a._middle(a._line()).y > -80)
		var tricks = 0
		for k in 6:
			fresh("hills", 41); Config.level = 0; a = add(1, "" if k < 3 else "schemer"); run_for(0.1); tricks += int(a.style != "attacker" or a.ambush != null)
		ok("easy: always the plain attacker", tricks == 0)
	for kind in ["plains", "hills", "farmland"]:
		for style in ["attacker", "careful", "schemer"]:
			if only != "" and only != style: continue
			var sd = 40 + ["plains", "hills", "farmland"].find(kind)
			if style == "schemer" and kind != "hills": sd = {plains = 7, farmland = 4}[kind]   # a field with somewhere to hide
			fresh(kind, sd); add(0, ["careful", "attacker", "attacker"][randi() % 3]); var a = add(1, style)
			var spread = 0.0; var ns = 0; var worst = 0.0; var hid = 0; var wait = 0; var name = ""; var struck = -1.0; var moved = -1.0; var strong = false; var next = 0.0; var sent = 0
			var amb = null
			while not b.over and b.time < 720.0:
				tick()
				for m in b.nets[1].msgs:
					if not m.has("id"): m.id = 1; sent += 1
				if a.ambush: amb = a.ambush; name = amb.uname
				if amb and a.ambush == null and struck < 0: struck = b.time
				strong = strong or a.strong
				if b.time < next: continue
				next = b.time + 1.0
				if a.phase == 1 and moved < 0: moved = b.time
				if a.phase == 1 and a.contact_t < 0 and b.time > a.sent_t + 6.0:
					var lo = 1e9; var hi = -1e9
					for u in a._line(): var d = u.anchor.dot(a.line_face); lo = minf(lo, d); hi = maxf(hi, d)
					spread += hi - lo; ns += 1; worst = maxf(worst, hi - lo)
				if a.ambush and a.ambush.state == 0 and b.time > 10.0 and a.contact_t < 0 and a.ambush.anchor.distance_to(a.ambush_at) < 5.0:
					wait += 1
					if not b.vision.sees(0, a.ambush): hid += 1
			print("INFO %-9s %-9s ended %d s, win %d, advanced at %d, contact %d, fire %d, strong %s, spread %.1f m (worst %.1f), flag messages %d, line shot %d lost %d" % [kind, a.style, b.time, b.winner, moved, a.contact_t, a.engaged_t, strong, spread / maxi(ns, 1), worst, sent, kills(1), kills(0)])
			ok("%s %s ends in time" % [kind, style], b.over and b.time < 660)
			if style == "schemer":
				if amb: print("INFO   hidden: %s at %s, out of sight %d of %d s, struck at %d s" % [name, a.ambush_at, hid, wait, struck]); ok("hidden from arrival until the armies meet", wait > 5 and hid > wait * 0.8)
				else: print("INFO   nowhere to hide on this field")
var tr := 0.0
func trace(s):
	if b.time < 0.02: tr = 0.0
	for u in b.units:
		if u.side != s: continue
		for o in u.orders:
			if not o.has("logged"): o.logged = 1; print("    %3d %s <- %s %s" % [b.time, u.uname, o.o.type, o.o.foe.uname if o.o.get("foe") else (o.o.at.round() if o.o.has("at") else "")])
	if b.time < tr: return
	tr = b.time + 15.0
	var o = "%4d" % b.time
	for q in [s, 1 - s]:
		for u in b.units: if u.side == q: o += " %s%d/%d%s@%d,%d" % ["" if not u.gone else "x", u.n, u.morale, "HMCXRFGSBP"[u.state], u.anchor.x, u.anchor.y]
		o += "  ||"
	print(o)
func kills(s): return b.units.reduce(func(c, u): return c + (u.kills_total if u.side == s else 0), 0)
func versus(first, count, style):
	var won = 0; var margin = 0
	for i in count:
		var sd = first + i; var s = i % 2
		fresh(["plains", "hills", "farmland"][(i / 2) % 3], sd)
		var a = add(s, style); add(1 - s, "old"); if i % 4 > 1: b.ais.reverse()
		var sp = [0.0, 0.0]; var ns = 0; var met = false
		while not b.over and b.time < 720.0:
			tick()
			if OS.has_environment("TRACE"): trace(s)
			met = met or b.units.any(func(u): return u.target != null and u.kind == 0)
			if not met and b.time > 60.0:
				ns += 1
				for q in 2:
					var z = range(5).map(func(k): return b.units[k + q * 10].anchor.y); sp[q] += z.max() - z.min()
		var w = b.winner == s; won += int(w); margin += kills(s) - kills(1 - s)
		print("INFO %d %-9s new=%d %-9s %s at %d s, killed %d lost %d, line %d m deep on the way, old %d m" % [sd, Terrain.kind, s, a.style, "WON " if w else ("lost" if b.over else "none"), b.time, kills(s), kills(1 - s), sp[s] / maxi(ns, 1), sp[1 - s] / maxi(ns, 1)])
	print("INFO new won %d of %d, %+d men a battle" % [won, count, margin / count])
