// A flat layer of fair weather clouds high above the field, drawn on a dome round the camera.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, ambient_light_disabled;
uniform sampler2D tex : repeat_enable, filter_linear_mipmap;
uniform vec2 air = vec2(0.0);      // how far the clouds have drifted, metres
uniform float high = 420.0;
uniform float tile = 2600.0;
uniform float cover = 0.56;
uniform vec3 sun = vec3(0.5, 0.6, 0.5);
varying vec3 ray;
void vertex() { ray = VERTEX; }
float thick(vec2 p) {
	vec4 a = texture(tex, p / tile), b = texture(tex, p / tile * 3.7 + 0.31);
	return a.r + (b.g - 0.5) * 0.16;
}
void fragment() {
	vec3 d = normalize(ray);
	float up = max(d.y, 0.012);
	vec2 p = CAMERA_POSITION_WORLD.xz + d.xz / up * high - air;
	float t = thick(p);
	float body = smoothstep(cover - 0.03, cover + 0.20, t);
	// lit from the sun's side, grey where they are deep
	float lit = clamp((t - thick(p + normalize(sun.xz) * 70.0)) * 3.2 + 0.62, 0.0, 1.0);
	float deep = smoothstep(cover + 0.10, 1.0, t);
	vec3 c = mix(vec3(0.60, 0.64, 0.70), vec3(1.0, 0.975, 0.93), lit * (1.0 - 0.45 * deep));
	float haze = smoothstep(0.02, 0.22, d.y);
	ALBEDO = pow(mix(vec3(0.84, 0.84, 0.80), c, haze), vec3(2.2)) * 1.15;
	ALPHA = body * 0.92 * smoothstep(0.015, 0.13, d.y);
}
