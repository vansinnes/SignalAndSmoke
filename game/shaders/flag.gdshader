// style 0 = blue/white/red, 1 = red with gold cross, 2 = signal flag (two colours)
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform int style = 0;
uniform vec3 ca : source_color = vec3(1.0);
uniform vec3 cb : source_color = vec3(0.0);
void vertex() {
	float k = UV.x;
	VERTEX.z += sin(k * 6.0 - TIME * 7.0 + UV.y) * 0.16 * k;
	VERTEX.y -= k * k * 0.12;
	NORMAL = normalize(vec3(-cos(k * 6.0 - TIME * 7.0 + UV.y) * 0.7 * k, 0.0, 1.0));
}
void fragment() {
	vec3 c;
	if (style == 0) c = UV.x < 0.333 ? vec3(0.012, 0.03, 0.16) : (UV.x < 0.666 ? vec3(0.62, 0.6, 0.54) : vec3(0.40, 0.015, 0.02));
	else if (style == 1) { float d = min(abs(UV.x - UV.y), abs(1.0 - UV.x - UV.y)); c = d < 0.1 ? vec3(0.62, 0.40, 0.05) : vec3(0.27, 0.01, 0.018); }
	else c = (UV.x + UV.y < 1.0) ? ca : cb;
	ALBEDO = c;
	EMISSION = c * 0.12;
}
