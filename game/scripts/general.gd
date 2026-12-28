class_name General extends Node3D
## A general with his flagman riding at his side. The player steers one, the enemy AI the other.

var battle: Node
var side := 0
var pos := Vector2.ZERO
var face := Vector2(0, -1)
var speed := 0.0
var hp := 100.0
var lives := 3
var down_t := 0.0
var flagman_down := 0.0
var fpos := Vector2.ZERO
var fig: Figure
var ffig: Figure
var flag: Node3D
var sig: Node3D
var signalling := false
var speech_cd := 0.0
var ring := 0.0            # seconds left to show how far the rally reached
var since_hurt := 99.0
var fell_at := 0.0
var swing := 0.0
var wish := Vector2.ZERO
var gallop := false
var hoof := 0.0
var saluted := 0
var kills := 0
var title := ""           # his name in the campaign

func setup(b: Node, s: int, at: Vector2) -> void:
	battle = b
	side = s
	pos = at
	fpos = at + Vector2(3, 2)
	face = Vector2(0, -1) if s == 0 else Vector2(0, 1)
	fig = Models.figure("general", s)
	add_child(fig)
	ffig = Models.figure("aide", s)
	add_child(ffig)
	flag = Models.flag(s, 3.6, 1.3, 1.0)
	add_child(flag)
	sig = Models.flag(2, 3.4, 1.4, 1.2)
	add_child(sig)

func up() -> bool:
	return down_t <= 0.0 and lives > 0

func flag_top() -> Vector3:
	return Terrain.v3(fpos, 4.8)

func hurt(d: float) -> void:
	if not up():
		return
	hp -= d
	since_hurt = 0.0
	if d > 15.0: battle.sfx.play("grunt", Terrain.v3(pos, 2.0), 3.0, 0)
	battle.on_general_hurt(self, d)
	if hp <= 0.0:
		lives -= 1
		down_t = Config.GENERAL_DOWN
		speed = 0.0
		fell_at = battle.time
		for u: Unit in battle.units:
			if u.side == side and u.active() and battle.generals[battle.chief_of(u)] == self:
				u.morale -= Config.GENERAL_SHOCK
				u.mind_t = randf_range(2.0, 6.0)
		battle.sfx.play("cry", Terrain.v3(pos, 2.0), 3.0, 0)
		battle.sfx.play("horse", Terrain.v3(pos, 2.0), 0.0, 0)
		battle.on_general_down(self)

func speech() -> bool:
	if speech_cd > 0.0 or not up():
		return false
	speech_cd = Config.SPEECH_COOLDOWN
	ring = 2.5
	saluted = 0
	for u: Unit in battle.units:
		if u.side == side and not u.gone and u.anchor.distance_to(pos) < Config.SPEECH_RADIUS + u.half_w:
			u.morale = minf(u.morale + Config.SPEECH_BOOST, u.morale_cap())
			saluted += 1
	battle.sfx.play("cheer", Terrain.v3(pos, 2), 6.0)
	return true

func step(dt: float) -> void:
	speech_cd = maxf(0.0, speech_cd - dt)
	swing = maxf(0.0, swing - dt)
	ring = maxf(0.0, ring - dt)
	if up():
		since_hurt += dt
		if since_hurt > 15.0: hp = minf(100.0, hp + 0.5 * dt)
	elif lives > 0:
		down_t -= dt
		if down_t <= 0.0:
			hp = 100.0
			pos = battle.nets[battle.generals.find(self)].post + Vector2(8, 0)
			fpos = pos + Vector2(3, 2)
			if self == battle.generals[side]: battle.say(side, "The second-in-command takes over!", null)
	if flagman_down > 0.0:
		flagman_down -= dt
		if flagman_down <= 0.0:
			if self == battle.generals[side]: battle.say(side, "A new flagman joins the general", null)
	var top := 0.0
	if up() and wish != Vector2.ZERO:
		top = 14.0 if gallop else 7.0
		var a := face.angle_to(wish)
		face = face.rotated(clampf(a, -2.6 * dt, 2.6 * dt)).normalized()
		if absf(a) > 1.2: top *= 0.35
	speed = move_toward(speed, top, (9.0 if top > speed else 14.0) * dt)
	pos += face * speed * dt
	pos = pos.clamp(Vector2(-370, -320), Vector2(370, 320))
	pos = Terrain.outside(pos)
	var want := pos + Vector2(-face.y, face.x) * 2.4 - face * 1.6
	var d := want - fpos
	var fv := d.limit_length(maxf(speed * 1.25, 4.0) * dt * 1.0) if d.length() > 0.25 else Vector2.ZERO
	if d.length() > 40.0: fv = d
	fpos += fv
	# hooves
	if speed > 1.0:
		hoof += speed * dt
		if hoof > (3.0 if speed > 8.0 else 1.7):
			hoof = 0.0
			battle.sfx.play("hoof", Terrain.v3(pos), -8.0)
	fig.place(pos, face, 4.0 if not up() else (6.0 if swing > 0.0 else 0.0), 1.0 if up() else 0.0, speed)
	if swing > 0.0:
		fig.multimesh.set_instance_custom_data(0, Color(6, 0.55 - swing, face.x * speed, face.y * speed))
	if not up():
		fig.multimesh.set_instance_custom_data(0, Color(4, floorf(fell_at), fell_at - floorf(fell_at), 0))
		(fig.material_override as ShaderMaterial).set_shader_parameter("now", battle.time)
	ffig.visible = flagman_down <= 0.0
	flag.visible = ffig.visible
	sig.visible = ffig.visible and signalling
	ffig.place(fpos, face, 0.0, 1.0, fv.length() / maxf(dt, 0.001))
	for f: Figure in [fig, ffig]:
		(f.material_override as ShaderMaterial).set_shader_parameter("dts", 0.0)
	var r := Vector2(-face.y, face.x)
	flag.position = Terrain.v3(fpos - r * 0.35, 1.7)
	sig.position = Terrain.v3(fpos + r * 0.4, 1.8)
	sig.rotation.z = lerpf(sig.rotation.z, sin(battle.time * 7.0) * 0.9 if signalling else 0.0, 0.2)

## Sabre cut. Returns true if someone was hit.
func slash() -> bool:
	if swing > 0.0 or not up():
		return false
	swing = 0.55
	battle.sfx.play("steel", Terrain.v3(pos, 2), -4.0)
	var enemy: General = battle.generals[1 - side]
	if enemy.up() and enemy.pos.distance_to(pos) < 4.0:
		enemy.hurt(50.0)
		return true
	if enemy.flagman_down <= 0.0 and enemy.fpos.distance_to(pos) < 4.0:
		enemy.flagman_down = 15.0
		battle.say(side, "You cut down the enemy general's flagman!", null)
		return true
	var net: SignalNet = battle.nets[1 - side]
	if net.post_down <= 0.0 and net.post.distance_to(pos) < 5.5:
		net.kill_post()
		return true
	for u: Unit in battle.units:
		if u.side == side or u.gone or u.anchor.distance_to(pos) > 60.0:
			continue
		for i in u.n:
			var d := u.pos[i] - pos
			if d.length_squared() < 9.0 and (d.length_squared() < 2.0 or d.normalized().dot(face) > -0.2):
				u.kill(i, pos)
				kills += 1
				return true
	return false
