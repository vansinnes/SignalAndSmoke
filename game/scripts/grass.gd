class_name Grass extends Node3D
## Grass and corn round the camera. The graphics card plants it: every tuft finds its own place, height and crop
## from the charts in look.gd, so nothing has to be moved from here.

const SHADER := """shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D height : filter_linear, repeat_disable;
uniform sampler2D growth : filter_nearest, repeat_disable;
uniform sampler2D trod : filter_linear, repeat_disable;
uniform float space = 0.4;    // metres between tufts
uniform float from = 0.0;     // this ring begins and ends here
uniform float to = 24.0;
uniform vec3 tint = vec3(1.0);
uniform float dry = 0.0;
uniform vec4 road_shape = vec4(26.0, 0.011, 0.0, 12.0);
uniform vec2 wind = vec2(1.0, 0.0);
uniform float breeze = 0.0;
varying vec3 col;
varying float t;
#include "res://shaders/land.gdshaderinc"
float up(vec2 q) { return texture(height, ((q + 400.0) / 4.0 + 0.5) / 201.0).r; }
void vertex() {
	t = UV.y;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec2 id = floor(eye.xz / space) + INSTANCE_CUSTOM.xy;
	float a = h(id * 0.137 + 3.1), b = h(id * 0.171 + 9.7), c = h(id * 0.093 + 5.3);
	vec2 q = (id + vec2(a, b)) * space;
	float d = distance(q, eye.xz);
	int g = int(texelFetch(growth, ivec2(clamp((q + 400.0) / 2.0, vec2(0.0), vec2(399.0))), 0).r * 255.0 / 40.0 + 0.5);
	float worn = texture(trod, q / 800.0 + 0.5).r;
	float big = broad(q);
	vec2 s = vec2(1.0, 0.55 + 0.75 * c) * (0.75 + 0.5 * ns(q * 0.21 + 7.0));
	col = meadow(q, big);
	float thin = smoothstep(0.66, 0.80, ns(q * 0.11 + 31.0) * 0.7 + 0.15);
	if (g == 1 || g == 5) s = vec2(0.0);
	if (g == 2) { s = vec2(1.15, 2.7 + 0.5 * c); col = mix(vec3(0.250, 0.180, 0.060), vec3(0.330, 0.245, 0.090), b); }
	if (g == 3) { s = vec2(0.9, 0.62); col = mix(vec3(0.215, 0.165, 0.070), vec3(0.265, 0.210, 0.095), b); }
	if (g == 4) s *= c < 0.3 ? 0.8 : 0.0;       // little grows in the shade
	if (g == 0) { s *= 1.0 - 0.75 * thin * step(b, 0.7); if (a > 0.93) { s.y *= 1.6; col = mix(col, vec3(0.20, 0.17, 0.075), 0.6); } }
	float rx = abs(q.x - road_shape.x * sin(q.y * road_shape.y + road_shape.z) - road_shape.w);
	s *= smoothstep(2.4, 3.8, rx + c);
	s.y *= 1.0 - 0.85 * smoothstep(0.10, 0.65, worn);
	s *= step(max(abs(q.x), abs(q.y)), 398.0) * step(from, d) * (1.0 - smoothstep(to * 0.72, to, d));
	float turn = a * 6.283 + b * 9.0;
	vec3 v = VERTEX;
	v.xz = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * v.xz * s.x * (1.0 + space);
	v.y *= s.y;
	// gusts run over the field
	float gust = ns(q * 0.045 - wind * breeze * 0.35) * 0.75 + 0.25 * sin(TIME * 2.3 + a * 6.0);
	v.xz += wind * (0.05 + 0.20 * gust) * t * t * v.y * 2.2;
	float y0 = up(q);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(q.x + v.x, y0 + v.y - 0.02, q.y + v.z, 1.0)).xyz;
	float e = 1.5;
	NORMAL = normalize(vec3(up(q - vec2(e, 0.0)) - up(q + vec2(e, 0.0)), 2.0 * e, up(q - vec2(0.0, e)) - up(q + vec2(0.0, e))) + vec3(cos(turn), 0.0, sin(turn)) * 0.55);
	col = mix(col, col * vec3(1.55, 1.18, 0.95) + vec3(0.03, 0.02, 0.0), dry * 0.8);
	col *= tint * (0.85 + 0.3 * b);
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = col * mix(0.62, 2.05, t);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	BACKLIGHT = col * t * vec3(1.1, 1.1, 0.5);
#endif
	ROUGHNESS = 1.0;
}"""
static var code: Shader
var mats: Array[ShaderMaterial] = []

func setup() -> void:
	add_to_group("grass")
	for c in get_children(): c.queue_free()
	mats.clear()
	var g: int = Settings.V.grass
	if Terrain.here.get("snow", 0.0) > 0.5 or g <= 0 or Look.growth == null: return
	if g < 4000: _ring(0.52, 0.0, 20.0, 7, 2, 1.25)
	elif g < 8000:
		_ring(0.36, 0.0, 23.0, 9, 3, 1.0)
		_ring(0.80, 17.0, 60.0, 6, 1, 1.55)
	else:
		_ring(0.27, 0.0, 28.0, 10, 3, 0.95)
		_ring(0.62, 21.0, 95.0, 7, 1, 1.5)

## One ring of tufts. parts: how many pieces a blade bends in.
func _ring(space: float, from: float, to: float, blades: int, parts: int, size: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for k in blades:
		var a := r.randf() * TAU
		var o := Vector3(r.randf_range(-0.17, 0.17), 0, r.randf_range(-0.17, 0.17))
		var side := Vector3(cos(a), 0, sin(a)) * 0.0085 * size * (1.8 if parts == 1 else 1.0)
		var lean := Vector3(r.randf_range(-0.14, 0.14), 0, r.randf_range(-0.14, 0.14))
		var high := r.randf_range(0.15, 0.34) * size
		var pts := []
		for i in parts + 1:
			var t := float(i) / parts
			var c := o + lean * t * t + Vector3(0, high * (t - 0.12 * t * t), 0)
			var w := side * (1.0 - t * t)
			pts.append([c - w, c + w, t])
		for i in parts:
			var p: Array = pts[i]
			var q: Array = pts[i + 1]
			for v: Array in ([[p[0], p[2]], [p[1], p[2]], [q[1], q[2]], [p[0], p[2]], [q[1], q[2]], [q[0], q[2]]] if i < parts - 1 else [[p[0], p[2]], [p[1], p[2]], [q[0], q[2]]]):
				st.set_uv(Vector2(0, v[1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0])
	if code == null:
		code = Shader.new()
		code.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = code
	for q: Array in [["height", Look.height], ["growth", Look.growth], ["trod", Look.trod], ["space", space], ["from", from], ["to", to], ["road_shape", Terrain.road], ["dry", float(Terrain.here.get("dry", 0.0))], ["tint", Scenery.TINT[Terrain.kind]]]:
		m.set_shader_parameter(q[0], q[1])
	mats.append(m)
	var n := ceili(to / space)
	var at := PackedVector2Array()
	for j in range(-n, n + 1): for i in range(-n, n + 1):
		var d := Vector2(i, j).length() * space
		if d < to + space and d > from - space * 2.0: at.append(Vector2(i, j))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = at.size()
	var buf := PackedFloat32Array()
	buf.resize(at.size() * 16)
	for i in at.size():
		var k := i * 16
		buf[k] = 1.0
		buf[k + 5] = 1.0
		buf[k + 10] = 1.0
		buf[k + 12] = at[i].x
		buf[k + 13] = at[i].y
	mm.buffer = buf
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-900, -100, -900), Vector3(1800, 300, 1800))
	add_child(mi)

func blow(wind: Vector2, moved: Vector2) -> void:
	for m in mats:
		m.set_shader_parameter("wind", wind.normalized())
		m.set_shader_parameter("breeze", moved.length())
