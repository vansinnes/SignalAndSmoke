extends Node
# how much of your own half can hide a company from the enemy where he starts? and who can see it
func _ready():
	for kind in Terrain.KINDS:
		var sum = {all = 0.0, nopost = 0.0, unseen = 0.0}; var n = 0
		for sd in 5:
			Terrain.want = kind; Terrain.want_seed = 100 + sd
			var b = load("res://main.tscn").instantiate(); add_child(b); b.set_physics_process(false); b.set_process(false); b.begun = true; b.running = true
			b.vision.look_now()
			var u = b.units[1]; var hid = 0; var hid2 = 0; var c = 0
			sum.unseen += b.units.slice(0, 10).filter(func(q): return not b.vision.sees(1, q)).size() / 10.0
			var home = u.anchor
			for x in range(-240, 241, 40):
				for z in range(70, 280, 30):
					u.anchor = Vector2(x, z); c += 1
					if not b.vision._find_unit(u, 1): hid += 1
					b.nets[1].post_down = 9.0
					if not b.vision._find_unit(u, 1): hid2 += 1
					b.nets[1].post_down = 0.0
			sum.all += float(hid) / c; sum.nopost += float(hid2) / c; n += 1; b.free()
		print("HIDE %s: %.0f%% of your half hides a company, %.0f%% if the signal post had no eyes; %.0f%% of your units start unseen" % [kind, sum.all / n * 100, sum.nopost / n * 100, sum.unseen / n * 100])
	get_tree().quit()
