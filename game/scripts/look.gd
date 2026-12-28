class_name Look
## Light, sky and the pictures the field is made of. Forward+ gets all of it, the classic renderer what it can manage.

const MEAN := [Vector3(0.0576, 0.0660, 0.0192), Vector3(0.1667, 0.1244, 0.0795), Vector3(0.0991, 0.0657, 0.0387), Vector3(0.2480, 0.1968, 0.1030), Vector3(0.0820, 0.0555, 0.0235)]   # their mean colours
const LAYERS := ["grass", "dirt", "plough", "straw", "forest"]
static var env: Environment      # of the field on screen now
static var kept := {}
static var height: ImageTexture
static var growth: ImageTexture
static var trod: ImageTexture
static var trod_at := PackedByteArray()
const TROD := 512

static func modern() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"

static func picture(file: String, mips := false) -> ImageTexture:
	if not kept.has(file):
		var im: Image = (load("res://art/look/%s.%s" % [file, "png" if file in ["leaves", "puff_a", "puff_b"] else "webp"]) as Texture2D).get_image()
		if im.is_compressed(): im.decompress()
		if mips: im.generate_mipmaps()
		kept[file] = ImageTexture.create_from_image(im)
	return kept[file]

static func surfaces(tail := "") -> Texture2DArray:
	if not kept.has("surf" + tail):
		var all: Array[Image] = []
		for n: String in LAYERS:
			var im: Image = (load("res://art/look/%s%s.webp" % [n, tail]) as Texture2D).get_image()
			if im.is_compressed(): im.decompress()
			im.convert(Image.FORMAT_RGB8)
			im.generate_mipmaps()
			all.append(im)
		var t := Texture2DArray.new()
		t.create_from_images(all)
		kept["surf" + tail] = t
	return kept["surf" + tail]

static func dress(m: ShaderMaterial) -> void:
	m.set_shader_parameter("surf", surfaces())
	m.set_shader_parameter("surf_n", surfaces("_n"))
	m.set_shader_parameter("mean_c", PackedVector3Array(MEAN))
	m.set_shader_parameter("rich", Settings.V.grass > 0)

## The heights and what grows where, as pictures the graphics card can read.
static func chart() -> void:
	height = ImageTexture.create_from_image(Image.create_from_data(Terrain.N, Terrain.N, false, Image.FORMAT_RF, Terrain.H.to_byte_array()))
	var n := 400
	var b := PackedByteArray()
	b.resize(n * n)
	for j in n:
		for i in n:
			var p := Vector2((i + 0.5) * 2.0 - 400.0, (j + 0.5) * 2.0 - 400.0)
			var c := Terrain.crop(p)
			if c == 0:
				if Terrain.wooded(p): c = 4
				else:
					for y in Terrain.yards: if p.distance_squared_to(Vector2(y.x, y.y)) < y.z * y.z * 0.85: c = 5
			b[j * n + i] = c * 40
	growth = ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_L8, b))
	trod_at = PackedByteArray()
	trod_at.resize(TROD * TROD)
	trod = ImageTexture.create_from_image(Image.create_from_data(TROD, TROD, false, Image.FORMAT_L8, trod_at))

static func show_trod() -> void:
	trod.update(Image.create_from_data(TROD, TROD, false, Image.FORMAT_L8, trod_at))

## Which of the baked skies hangs over this field. The numbers are how grey the day is.
static func pick_sky() -> int:
	if Terrain.here.get("snow", 0.0) > 0.5: return [2, 4, 4][randi() % 3]
	return [1, 1, 2, 2, 3, 4][randi() % 6]

static func outdoors(sky: int) -> Environment:
	var e := Environment.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sky.gdshader")
	m.set_shader_parameter("tex", picture("sky_%d" % sky))
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = m
	e.sky.radiance_size = Sky.RADIANCE_SIZE_128
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.95 if modern() else 1.35
	e.fog_enabled = true
	e.fog_light_color = Color(0.66, 0.72, 0.78)
	e.fog_density = 0.0008
	e.fog_sky_affect = 0.0
	e.fog_aerial_perspective = 0.2
	e.fog_sun_scatter = 0.12
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env = e
	effects()
	return e

## The parts that the options turn on and off.
static func effects() -> void:
	if env == null: return
	var fx: int = Settings.V.fx if modern() else 0
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if modern() else Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15 if modern() else 1.0
	env.adjustment_enabled = modern()
	env.adjustment_contrast = 1.2
	env.adjustment_saturation = 1.18
	env.glow_enabled = fx > 0
	env.glow_intensity = 0.55
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.3
	env.ssao_enabled = fx > 0
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.4
	env.ssao_power = 1.6
	env.ssao_light_affect = 0.12
	env.ssil_enabled = fx > 2
	env.ssil_radius = 3.0
	env.ssil_intensity = 0.7
	env.volumetric_fog_enabled = fx > 1
	env.volumetric_fog_density = 0.0004
	env.volumetric_fog_albedo = Color(0.93, 0.95, 1.0)
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 190.0
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_ambient_inject = 0.25
	env.volumetric_fog_sky_affect = 0.0
	if modern():
		var fine := 128 if fx > 2 else 80
		RenderingServer.environment_set_volumetric_fog_volume_size(fine, 96 if fx > 2 else 64)
		RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][fx])
