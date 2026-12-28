class_name Smoke extends MultiMeshInstance3D
## Powder smoke. The puffs you see, plus a coarse smoke map that blocks flag signals.

const MAX := 5000
const CELL := 6.0
const SMOKE_TOP := 9.0   # above this a signal passes over the smoke
const GW := 134
var next := 0
var density := PackedFloat32Array()
var decay_t := 0.0
var wind := Vector2(1, 0)      # metres per second right now
var drift := Vector2.ZERO      # how far the air has moved since the battle began
var base_dir := 0.0
var base_speed := 1.5
var clock := 0.0
var last_sum := 0.0            # smoke along the last line checked

func setup() -> void:
	density.resize(GW * GW)
	base_dir = randf() * TAU
	base_speed = randf_range(Config.WIND_MIN, Config.WIND_MAX)
	_blow()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6)
	multimesh.mesh = q
	multimesh.instance_count = MAX
	for i in MAX:
		multimesh.set_instance_custom_data(i, Color(0, 0, 0, 3))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/smoke.gdshader")
	m.set_shader_parameter("life_s", Config.SMOKE_LIFE)
	for k: String in ["puff_a", "puff_b"]: m.set_shader_parameter(k, Look.picture(k, true))
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-900, -100, -900), Vector3(1800, 300, 1800))

func puff(p: Vector3, dir: Vector2, size: float, kind: int, now: float) -> void:
	# the first column remembers where the air was when the puff was born
	var b := Basis(Vector3(drift.x, 0, drift.y), Vector3.UP, Vector3(dir.x, 0, dir.y))
	multimesh.set_instance_transform(next, Transform3D(b, p))
	multimesh.set_instance_custom_data(next, Color(floorf(now), now - floorf(now), size, kind))
	next = (next + 1) % MAX

## The smoke map is fixed to the air, not the ground, so it drifts with the puffs.
func _cell(x: float, z: float) -> int:
	return posmod(floori((z - drift.y) / CELL), GW) * GW + posmod(floori((x - drift.x) / CELL), GW)

func thicken(p: Vector2, amount: float) -> void:
	var k := _cell(p.x, p.y)
	density[k] = minf(density[k] + amount, 3.0)

## The wind wanders a little and comes in gusts.
func _blow() -> void:
	var a := base_dir + 0.35 * sin(clock * 0.021) + 0.15 * sin(clock * 0.067 + 1.0)
	var sp := base_speed * (1.0 + 0.28 * sin(clock * 0.11) + 0.16 * sin(clock * 0.31 + 2.0))
	wind = Vector2.from_angle(a) * sp

func step(dt: float) -> void:
	clock += dt
	_blow()
	drift += wind * dt
	(material_override as ShaderMaterial).set_shader_parameter("drift", drift)
	decay_t += dt
	if decay_t > 0.5:
		var k := pow(0.5, decay_t / 11.0)
		decay_t = 0.0
		for i in density.size():
			if density[i] > 0.0:
				density[i] = density[i] * k if density[i] > 0.02 else 0.0

func at(x: float, z: float) -> float:
	return density[_cell(x, z)]

## "" when b can be seen from a, otherwise the reason it can't.
func sight(a: Vector3, b: Vector3, maxd := Config.FLAG_RANGE) -> String:
	var d := b - a
	var l := d.length()
	if l > maxd:
		return "too far away"
	var steps := maxi(1, int(l / CELL))
	var sum := 0.0
	last_sum = 0.0
	for k in range(1, steps):
		var p := a + d * (float(k) / steps)
		var g := Terrain.at(p.x, p.z)
		if p.y < g:
			return "hill in the way"
		if p.y < g + SMOKE_TOP:
			sum += at(p.x, p.z)
	last_sum = sum
	if Terrain.in_trees(a, b) > Config.GROVE_VIEW: return "trees in the way"
	if Terrain.behind_house(a, b): return "a house in the way"
	return "smoke in the way" if sum > Config.SMOKE_BLOCK else ""
