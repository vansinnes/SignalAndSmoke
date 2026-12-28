class_name Sfx extends Node3D
## Plays the files in sounds/. A name such as "musket" picks one of musket_0, musket_1 ...
## Far-off shots arrive late, as they do in real life: first the flash, then the bang.

const SPEED_OF_SOUND := 340.0
const COUNT := {musket = 6, pistol = 3, volley = 4, cannon = 4, flag = 4, cry = 9, grunt = 6, moan = 8, cheer = 3, hoof = 4, steel = 4, drum = 3, dirt = 3, horse = 2}
# how far each sound carries: size and loudness
const CARRY := {cannon = [70.0, 6.0], volley = [42.0, 3.0], musket = [30.0, 0.0], pistol = [24.0, 0.0], cheer = [26.0, 0.0], drum = [24.0, -2.0],
	cry = [13.0, 0.0], moan = [6.0, -4.0], grunt = [8.0, -2.0], hoof = [9.0, -6.0], steel = [11.0, -5.0], flag = [10.0, 0.0], dirt = [20.0, 0.0], horse = [15.0, -3.0]}
var lib := {}
var pool: Array[AudioStreamPlayer3D] = []
var next := 0
var last := {}
var later: Array[Dictionary] = []
var clock := 0.0
var cloth: AudioStreamPlayer3D
var wind: AudioStreamPlayer

func setup() -> void:
	Settings.buses()
	for nm: String in COUNT:
		var a: Array[AudioStream] = []
		for i in COUNT[nm]:
			a.append(load("res://sounds/%s_%d.ogg" % [nm, i]))
		lib[nm] = a
	for i in 44:
		var p := AudioStreamPlayer3D.new()
		p.max_distance = 1400.0
		p.attenuation_filter_cutoff_hz = 3200.0
		p.attenuation_filter_db = -30.0
		p.bus = "Battle"
		add_child(p)
		pool.append(p)
	cloth = AudioStreamPlayer3D.new()
	cloth.stream = load("res://sounds/flag_loop.ogg")
	(cloth.stream as AudioStreamOggVorbis).loop = true
	cloth.unit_size = 5.0
	cloth.bus = "Air"
	cloth.volume_db = -5.0
	add_child(cloth)
	wind = AudioStreamPlayer.new()
	wind.stream = load("res://sounds/wind_loop.ogg")
	(wind.stream as AudioStreamOggVorbis).loop = true
	wind.volume_db = -25.0
	wind.bus = "Air"
	add_child(wind)
	# keep a big volley from clipping the speakers
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())

func start_loops() -> void:
	cloth.play()
	wind.play()

## Follow the general's flag. Everything holds its breath while the game is stopped.
func frame(dt: float, flag_at: Vector3, wind_speed: float, stopped: bool) -> void:
	cloth.position = flag_at
	cloth.pitch_scale = clampf(0.8 + wind_speed * 0.12, 0.8, 1.15)
	wind.volume_db = -30.0 + wind_speed * 3.5
	cloth.stream_paused = stopped
	for p in pool:
		p.stream_paused = stopped
	clock += dt
	for i in range(later.size() - 1, -1, -1):
		if later[i].at <= clock:
			var l := later[i]
			later.remove_at(i)
			_now(l.nm, l.p, l.db)

func play(nm: String, p: Vector3, db := 0.0, gap_ms := 25) -> void:
	var now := Time.get_ticks_msec()
	if now - int(last.get(nm, -9999)) < gap_ms:
		return
	last[nm] = now
	var cam := get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(p) if cam else 0.0
	if d > 25.0 and later.size() < 60:
		later.append({at = clock + d / SPEED_OF_SOUND, nm = nm, p = p, db = db})
	else:
		_now(nm, p, db)

func _now(nm: String, p: Vector3, db: float) -> void:
	# take a free voice if there is one, otherwise the oldest
	for i in pool.size():
		var k := (next + i) % pool.size()
		if not pool[k].playing:
			next = k
			break
	var a := pool[next]
	next = (next + 1) % pool.size()
	a.stream = lib[nm].pick_random()
	a.position = p
	a.unit_size = CARRY[nm][0]
	a.volume_db = db + CARRY[nm][1]
	a.pitch_scale = randf_range(0.93, 1.07)
	a.play()
