extends "res://test/tac.gd"
func _ready():
	for k in 3:
		fresh(); var u = b.units; var inf = u[1]; var pin = u[12]; var c = u[15]
		only([inf, pin, c]); put(inf, Vector2(0, 30), Vector2(0, -1)); put(c, Vector2(-70, -90), Vector2(0, 1)); put(pin, Vector2(0, -28), Vector2(0, 1))
		run(6); c._apply({type = "flank", foe = inf})
		for i in 20:
			run(3)
			print("%3d cav %s n%d m%d at %s gap %d | inf %s n%d m%d face %.1f tgt %s | pin %s n%d m%d" % [b.time, c.state, c.n, c.morale, c.anchor.round(), c.gap(inf), inf.state, inf.n, inf.morale, rad_to_deg(inf.face.angle_to(Vector2(0,-1))), inf.target != null, pin.state, pin.n, pin.morale])
			if c.gone or inf.gone or inf.state == 4: break
		print("--")
	get_tree().quit()
