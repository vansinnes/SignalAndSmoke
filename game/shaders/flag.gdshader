// style 0 and 1 = the picture of a nation's flag, 2 = signal flag (two colours)
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform int style = 0;
uniform sampler2D picture : source_color, filter_linear_mipmap;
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
	if (style < 2) c = texture(picture, UV).rgb * 0.62;
	else c = (UV.x + UV.y < 1.0) ? ca : cb;
	ALBEDO = c;
	EMISSION = c * 0.12;
}
