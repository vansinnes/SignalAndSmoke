// One quad per puff. Custom = birth second, birth fraction, size, kind (0 smoke, 1 flash, 2 dust, 3 clod of earth)
// The two pictures hold each puff lit from six sides, see tools/look/puffs.c. Mixing them after where the sun stands
// gives smoke with a bright side, a dark side and a glowing rim.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D puff_a : filter_linear_mipmap, repeat_disable;   // lit from the right, above, behind
uniform sampler2D puff_b : filter_linear_mipmap, repeat_disable;   // left, below, the viewer
uniform float now = 0.0;
uniform float life_s = 30.0;
uniform vec2 drift = vec2(0.0);   // total distance the air has moved
uniform vec3 sun = vec3(0.5, 0.6, 0.5);
uniform vec3 sun_c = vec3(1.0, 0.92, 0.78);
uniform vec3 sky_c = vec3(0.42, 0.47, 0.55);
uniform vec3 earth = vec3(0.20, 0.145, 0.09);
varying float alpha; varying float vz; varying float glow; varying vec2 at;
varying flat float kind; varying flat float sd; varying flat vec3 lit;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
void vertex() {
	float age = now - INSTANCE_CUSTOM.x - INSTANCE_CUSTOM.y;
	float size = INSTANCE_CUSTOM.z;
	kind = INSTANCE_CUSTOM.w;
	float life = kind < 0.5 ? life_s * (0.75 + 0.5 * fract(MODEL_MATRIX[3].x * 7.7)) : (kind < 1.5 ? 0.10 : (kind < 2.5 ? 2.6 : 1.25));
	float t = clamp(age / life, 0.0, 1.0);
	sd = fract(MODEL_MATRIX[3].x * 3.17 + MODEL_MATRIX[3].z * 1.31);
	float s2 = fract(sd * 37.7), s3 = fract(sd * 91.3);
	vec3 c = MODEL_MATRIX[3].xyz;
	vec2 blown = drift - MODEL_MATRIX[0].xz;
	vec3 dir = MODEL_MATRIX[2].xyz;
	float s = size;
	float a = sd * 6.28 + age * (s2 - 0.5) * 0.22;
	glow = 0.0;
	if (kind < 0.5) {
		c += dir * 2.4 * (1.0 - exp(-age * 2.5));
		// the breeze takes hold after a moment; higher smoke moves a bit faster
		c.xz += blown * (0.85 + 0.3 * sd) * smoothstep(0.0, 3.0, age);
		c.y += 0.10 * age + 0.5 * sd * (1.0 - exp(-age * 0.15));
		s *= 0.62 + 3.1 * (1.0 - exp(-age * 0.55)) + 0.065 * age;
		// dense for the first seconds, then a thinning haze
		alpha = smoothstep(0.0, 0.012, t) * (0.80 * exp(-age * 0.20) + 0.24 * pow(1.0 - t, 1.6));
		glow = exp(-age * 16.0) * smoothstep(0.1, 0.8, length(dir));   // the flash still burns inside it
	} else if (kind < 1.5) {
		alpha = 1.0 - t * 0.6; s *= 1.25 + 0.5 * s2; c += dir * size * 0.5;
	} else if (kind < 2.5) {
		c += dir * 0.8 * (1.0 - exp(-age * 2.0)); c.xz += blown * smoothstep(0.0, 1.5, age);
		c.y += (0.7 + 1.5 * s2 * size) * (1.0 - exp(-age * 2.6));
		s *= 0.55 + 1.7 * (1.0 - exp(-age * 2.2)); alpha = 0.62 * pow(1.0 - t, 1.3) * smoothstep(0.0, 0.03, t);
	} else {
		float w = s2 * 6.283;
		c += dir * age * 1.6 + vec3(cos(w), 0.0, sin(w)) * age * (0.6 + 2.2 * s3);
		c.y = max(c.y + (3.0 + 4.5 * sd) * age - 4.9 * age * age, c.y - 0.12);
		a += age * 11.0 * (s3 - 0.5); alpha = 1.0;
	}
	if (age < 0.0 || t >= 1.0) s = 0.0;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * s;
	at = VERTEX.xy / 0.8;
	vec3 r = INV_VIEW_MATRIX[0].xyz, u = INV_VIEW_MATRIX[1].xyz;
	VERTEX = (VIEW_MATRIX * vec4(c + r * q.x + u * q.y, 1.0)).xyz;
	// the sun as the puff sees it, turned with it
	vec3 l = (VIEW_MATRIX * vec4(sun, 0.0)).xyz;
	lit = vec3(l.x * cos(a) + l.y * sin(a), -l.x * sin(a) + l.y * cos(a), l.z);
	// fade puffs right in front of the camera
	vz = -VERTEX.z;
	if (kind < 0.5) alpha *= smoothstep(1.0, 11.0, vz);
	MODELVIEW_MATRIX = mat4(1.0);
}
void fragment() {
	float k = floor(sd * 15.99);
	vec2 uv = (vec2(mod(k, 4.0), floor(k / 4.0)) + clamp(UV, 0.01, 0.99)) / 4.0;
	if (kind > 0.5 && kind < 1.5) {
		// a jagged star of burning powder
		float r = length(at), w = atan(at.y, at.x);
		float edge = 0.46 + 0.20 * sin(w * 3.0 + sd * 40.0) * sin(w * 2.0 + sd * 17.0) + 0.10 * sin(w * 9.0 + sd * 60.0);
		float m = smoothstep(edge, edge * 0.25, r) + 0.35 * exp(-r * r * 7.0) * smoothstep(1.0, 0.6, r);
		ALBEDO = mix(vec3(1.0, 0.33, 0.06), vec3(1.0, 0.86, 0.55), clamp(m, 0.0, 1.0)) * (2.0 + 5.0 * m);
		ALPHA = clamp(m, 0.0, 1.0) * alpha;
	} else {
		vec4 a = texture(puff_a, uv), b = texture(puff_b, uv);
		vec3 l = normalize(lit), l2 = l * l;
		float light = l2.x * (l.x > 0.0 ? a.r : b.r) + l2.y * (l.y > 0.0 ? a.g : b.g) + l2.z * (l.z > 0.0 ? b.b : a.b * 1.5);
		float amb = (a.r + b.r + a.g * 1.6 + b.g * 0.4 + b.b) / 5.0;
		vec3 c = sun_c * pow(light, 2.6) * 1.05 + sky_c * amb * amb;
		float al = a.a;
		if (kind > 2.5) { c *= earth * 1.3; al = smoothstep(0.35, 0.6, al); }
		else if (kind > 1.5) c *= earth * 2.1;
		else c += vec3(1.0, 0.42, 0.10) * glow * 5.0 * al;
		ALBEDO = c;
		// melt softly into the ground and into men instead of cutting a hard line
		float d0 = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec4 vp = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d0) * 2.0 - 1.0, 1.0);
#else
		vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d0, 1.0);
#endif
		float soft = kind < 2.5 ? clamp((-vp.z / vp.w - vz) / 2.5, 0.0, 1.0) : 1.0;
		ALPHA = al * alpha * soft;
	}
}
