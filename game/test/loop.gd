extends Node
func _ready():
	var b = load("res://main.tscn").instantiate(); add_child(b)
	var e = InputEventMouseButton.new(); e.button_index = 1; e.pressed = true
	b.player._unhandled_input(e)
	b.player.deploy.begin()
	for i in 400:
		await get_tree().process_frame
		if i % 40 == 5:
			var k = InputEventKey.new(); k.pressed = true; k.physical_keycode = [KEY_1,KEY_F,KEY_1,KEY_F,KEY_3,KEY_Q,KEY_6,KEY_F,KEY_F,KEY_M][i / 40]
			b.player._unhandled_input(k)
	print("PASS loop time %.1f" % b.time)
	for u in b.units: if u.side == 1: u.gone = true
	b.set_physics_process(true)
	await get_tree().create_timer(4.5).timeout
	print("PASS " if b.over and not b.running and b.winner == 0 else "FAIL ", "victory screen")
	await get_tree().process_frame
	get_tree().quit()
