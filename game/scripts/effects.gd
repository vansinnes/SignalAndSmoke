class_name Effects extends Node3D
## What the fighting does to the field: light from the guns, holes from the balls, and grass worn down to earth.

const LIGHTS := 12
const HOLES := 260
var battle: Battle
var lights: Array[OmniLight3D] = []
var turn := 0
var holes: MultiMesh
var next := 0
var who := 0
var show_t := 0.0
var dirty := false
var bank: FogVolume
var bank_map: ImageTexture
var dust_t := 0.0

func setup(b: Battle) -> void:
	battle = b
	if Look.modern():
		for i in LIGHTS:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.62, 0.28)
			l.shadow_enabled = false
			l.omni_attenuation = 1.4
			l.light_volumetric_fog_energy = 2.5
			l.visible = false
			add_child(l)
			lights.append(l)
		bank_map = ImageTexture.create_from_image(Image.create_empty(Smoke.GW, Smoke.GW, false, Image.FORMAT_RF))
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/bank.gdshader")
		m.set_shader_parameter("map", bank_map)
		m.set_shader_parameter("height", Look.height)
		bank = FogVolume.new()
		bank.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
		bank.material = m
		add_child(bank)
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	holes = MultiMesh.new()
	holes.transform_format = MultiMesh.TRANSFORM_3D
	holes.use_custom_data = true
	holes.mesh = q
	holes.instance_count = HOLES
	holes.visible_instance_count = 0
	var hm := ShaderMaterial.new()
	hm.shader = load("res://shaders/mark.gdshader")
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = holes
	mi.material_override = hm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-900, -100, -900), Vector3(1800, 300, 1800))
	add_child(mi)

func flash(p: Vector3, power: float, reach: float) -> void:
	if lights.is_empty() or Settings.V.fx < 1: return
	var l := lights[turn]
	turn = (turn + 1) % LIGHTS
	l.position = p
	l.omni_range = reach
	l.light_energy = power
	l.visible = true

func frame(dt: float) -> void:
	for l in lights:
		if l.visible:
			l.light_energy *= exp(-dt * 22.0)
			if l.light_energy < 0.05: l.visible = false
	if bank: (bank.material as ShaderMaterial).set_shader_parameter("drift", battle.smoke.drift)

## A ball strikes the ground. deep: 1 where it dug in, less where it skipped.
func hole(p: Vector2, size: float, deep: float, way := Vector2.ZERO) -> void:
	var up := Vector3(Terrain.at(p.x - 0.6, p.y) - Terrain.at(p.x + 0.6, p.y), 1.2, Terrain.at(p.x, p.y - 0.6) - Terrain.at(p.x, p.y + 0.6)).normalized()
	var z := Vector3(way.x, 0, way.y).normalized() if way != Vector2.ZERO else Vector3(0, 0, 1).rotated(Vector3.UP, randf() * TAU)
	z = (z - up * z.dot(up)).normalized()
	holes.set_instance_transform(next, Transform3D(Basis(up.cross(z), up, z) * Basis.from_scale(Vector3(size, 1.0, size * (1.0 if way == Vector2.ZERO else 1.9))), Terrain.v3(p, 0.03 + 0.0001 * next)))
	holes.set_instance_custom_data(next, Color(deep, randf(), 0, 0))
	next = (next + 1) % HOLES
	holes.visible_instance_count = maxi(holes.visible_instance_count, next if next > 0 else HOLES)

func throw_earth(p: Vector3, way: Vector2, power: float) -> void:
	for k in int(4 + 5 * power): battle.smoke.puff(p + Vector3(randf_range(-0.4, 0.4), 0.1, randf_range(-0.4, 0.4)), way, randf_range(0.09, 0.26) * (0.7 + 0.5 * power), 3, battle.time)
	for k in int(2 + 4 * power): battle.smoke.puff(p + Vector3(randf_range(-0.9, 0.9), randf() * 1.1 * power, randf_range(-0.9, 0.9)), way * randf_range(0.3, 1.6), randf_range(0.5, 1.2) * (0.6 + 0.5 * power), 2, battle.time)

## One company a step leaves its tracks.
func step(dt: float) -> void:
	var n := battle.units.size()
	if n == 0: return
	who = (who + 1) % n
	var u: Unit = battle.units[who]
	if not u.gone and u.n > 0:
		var v := u.pace()
		var fight := u.state == Unit.St.MELEE
		if v > 0.3 or fight:
			_wear(u, clampf((v * (1.5 if u.kind == Unit.Kind.CAV else 0.55) + (5.0 if fight else 0.0)) * n * dt * 1.7, 1.0, 40.0))
	dust_t -= dt
	if dust_t <= 0.0:
		dust_t = 0.10
		var c: Unit = battle.units[randi() % n]
		if c.kind == Unit.Kind.CAV and not c.gone and c.n > 0 and c.pace() > 4.0 and Terrain.here.get("snow", 0.0) < 0.5:
			for k in 3:
				var p := c.pos[randi() % c.n]
				battle.smoke.puff(Terrain.v3(p, 0.25), Vector2.ZERO, randf_range(0.5, 0.9), 2, battle.time)
	show_t -= dt
	if show_t <= 0.0:
		show_t = 0.5
		if dirty: Look.show_trod()
		dirty = false
		if bank and Settings.V.fx > 1: bank_map.update(Image.create_from_data(Smoke.GW, Smoke.GW, false, Image.FORMAT_RF, battle.smoke.density.to_byte_array()))

func _wear(u: Unit, much: float) -> void:
	dirty = true
	var k := Look.TROD / 800.0
	var r := u.right()
	var a := Look.trod_at
	for i in range(-int(u.half_w / 1.5), int(u.half_w / 1.5) + 1):
		for j in range(-int(u.half_d / 1.5), int(u.half_d / 1.5) + 1):
			var p := (u.anchor + r * i * 1.5 + u.face * j * 1.5 + Vector2(400, 400)) * k
			if p.x >= 0 and p.y >= 0 and p.x < Look.TROD and p.y < Look.TROD:
				var q := int(p.y) * Look.TROD + int(p.x)
				a[q] = mini(230, a[q] + int(much * randf_range(0.3, 1.7)))
	Look.trod_at = a
