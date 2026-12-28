class_name Grass extends MultiMeshInstance3D
## A patch of grass tufts that follows the camera. Tufts left behind are replanted ahead.

var COUNT := 5000          # set by the options
const R := 34.0
var at := PackedVector2Array()
var next := 0

func setup() -> void:
	add_to_group("grass")
	COUNT = maxi(1, int(Settings.V.grass))
	next = 0
	visible = Terrain.here.get("snow", 0.0) < 0.5 and Settings.V.grass > 0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in 7:
		var a := rng.randf() * TAU
		var o := Vector3(rng.randf_range(-0.16, 0.16), 0, rng.randf_range(-0.16, 0.16))
		var s := Vector3(cos(a), 0, sin(a)) * 0.022
		var tip := o + Vector3(rng.randf_range(-0.13, 0.13), rng.randf_range(0.16, 0.36), rng.randf_range(-0.13, 0.13))
		for v: Array in [[o - s, 0.0], [o + s, 0.0], [tip, 1.0]]:
			st.set_uv(Vector2(0, v[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
varying float t;
varying float crop;
void vertex() {
	t = UV.y;
	crop = INSTANCE_CUSTOM.x;
	vec3 w = MODEL_MATRIX[3].xyz;
	VERTEX *= 1.0 - smoothstep(24.0, 33.0, distance(w.xz, INV_VIEW_MATRIX[3].xz));
	VERTEX.x += UV.y * 0.06 * sin(TIME * 1.8 + w.x * 0.4 + w.z * 0.3);
}
void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 straw = mix(vec3(0.17, 0.12, 0.035), vec3(0.42, 0.31, 0.11), t);
	ALBEDO = mix(mix(vec3(0.06, 0.085, 0.024), vec3(0.20, 0.21, 0.07), t), straw, crop);
	ROUGHNESS = 1.0;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = st.commit()
	multimesh.instance_count = COUNT
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-900, -100, -900), Vector3(1800, 300, 1800))
	at.resize(COUNT)
	for i in COUNT:
		at[i] = Vector2(randf_range(-R, R), randf_range(-R, R))
		_plant(i)

func _plant(i: int) -> void:
	var p := at[i]
	var c := Terrain.crop(p)
	# wheat stands to a man's waist, stubble is short, ploughed earth is bare
	var size: Vector2 = [Vector2(1, 1), Vector2(0, 0), Vector2(1.9, 2.9), Vector2(1.1, 0.55)][c]
	if Terrain.wooded(p): size = Vector2(1.0, 0.7) if randf() < 0.3 else Vector2.ZERO   # little grows in the shade
	var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3(size.x, size.y, size.x) * randf_range(0.6, 1.25)) if size.x > 0.0 else Basis.from_scale(Vector3.ONE * 0.001)
	multimesh.set_instance_transform(i, Transform3D(b, Terrain.v3(p, -0.02)))
	multimesh.set_instance_custom_data(i, Color(1.0 if c >= Terrain.Crop.WHEAT else 0.0, 0, 0, 0))

func follow(c: Vector2) -> void:
	# check a slice each frame; everything after a big jump
	var jump := at[next].distance_to(c) > R * 4.0
	for k in (COUNT if jump else mini(700, COUNT)):
		next = (next + 1) % COUNT
		var p := at[next]
		var q := Vector2(c.x + fposmod(p.x - c.x + R, R * 2.0) - R, c.y + fposmod(p.y - c.y + R, R * 2.0) - R)
		if q.distance_squared_to(p) > 1.0:
			at[next] = q
			_plant(next)
