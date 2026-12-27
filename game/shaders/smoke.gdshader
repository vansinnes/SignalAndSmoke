// One quad per puff. Custom = birth second, birth fraction, size, kind (0 smoke, 1 flash, 2 dirt)
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float now = 0.0;
uniform float life_s = 30.0;
uniform vec2 drift = vec2(0.0);   // total distance the air has moved
varying float alpha; varying float kind; varying float sd; varying float vz;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
void vertex() {
	float age = now - INSTANCE_CUSTOM.x - INSTANCE_CUSTOM.y;
	float size = INSTANCE_CUSTOM.z;
	kind = INSTANCE_CUSTOM.w;
	float life = kind < 0.5 ? life_s * (0.75 + 0.5 * fract(MODEL_MATRIX[3].x * 7.7)) : (kind < 1.5 ? 0.11 : 1.3);
	float t = clamp(age / life, 0.0, 1.0);
	sd = fract(MODEL_MATRIX[3].x * 3.17 + MODEL_MATRIX[3].z * 1.31);
	vec3 c = MODEL_MATRIX[3].xyz;
	vec2 blown = drift - MODEL_MATRIX[0].xz;
	vec3 dir = MODEL_MATRIX[2].xyz;
	float s = size;
	if (kind < 0.5) {
		c += dir * 2.4 * (1.0 - exp(-age * 2.5));
		// the breeze takes hold after a moment; higher smoke moves a bit faster
		c.xz += blown * (0.85 + 0.3 * sd) * smoothstep(0.0, 3.0, age);
		c.y += 0.10 * age + 0.5 * sd * (1.0 - exp(-age * 0.15));
		s *= 0.5 + 2.6 * (1.0 - exp(-age * 0.55)) + 0.055 * age;
		// dense for the first seconds, then a thinning haze
		alpha = smoothstep(0.0, 0.012, t) * (0.52 * exp(-age * 0.20) + 0.20 * pow(1.0 - t, 1.6));
	} else if (kind < 1.5) {
		alpha = 1.0;
	} else {
		c.y += 5.0 * age - 5.5 * age * age;
		s *= 0.6 + age; alpha = 0.8 * (1.0 - t);
	}
	if (age < 0.0 || t >= 1.0) s = 0.0;
	float a = sd * 6.28 + age * 0.12;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * s;
	vec3 r = INV_VIEW_MATRIX[0].xyz, u = INV_VIEW_MATRIX[1].xyz;
	VERTEX = (VIEW_MATRIX * vec4(c + r * q.x + u * q.y, 1.0)).xyz;
	// fade puffs right in front of the camera
	vz = -VERTEX.z;
	if (kind < 0.5) alpha *= smoothstep(1.0, 11.0, vz);
	MODELVIEW_MATRIX = mat4(1.0);
}
float h(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float ns(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	float n = ns(UV * 3.5 + sd * 40.0);
	float m = smoothstep(1.0, 0.15, d + (n - 0.5) * 0.55);
	if (kind < 0.5) { ALBEDO = mix(vec3(0.62, 0.62, 0.61), vec3(0.93, 0.91, 0.86), n * 0.6 + 0.4 * (1.0 - UV.y)); }
	else if (kind < 1.5) { ALBEDO = mix(vec3(1.0, 0.45, 0.1), vec3(1.0, 0.95, 0.7), m); }
	else { ALBEDO = vec3(0.27, 0.21, 0.13); }
	// melt softly into the ground and into men instead of cutting a hard line
	float d0 = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 vp = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d0) * 2.0 - 1.0, 1.0);
#else
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d0, 1.0);
#endif
	float soft = kind < 0.5 ? clamp((-vp.z / vp.w - vz) / 2.5, 0.0, 1.0) : 1.0;
	ALPHA = m * alpha * soft;
}
