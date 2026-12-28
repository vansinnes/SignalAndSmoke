shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec3 wp;
uniform vec4 road_shape = vec4(26.0, 0.011, 0.0, 12.0);
uniform vec3 tint = vec3(1.0);
uniform sampler2D fields : filter_nearest, repeat_disable; // columns of field borders, see Terrain.field_map()
uniform int strips = 0;
uniform float turn = 0.0;
uniform vec3 groves[8];   // x, z, radius
uniform int grove_n = 0;
uniform vec3 yards[4];    // the same for farmsteads
uniform int yard_n = 0;
uniform float snow = 0.0;
uniform float dry = 0.0;
// cloud shadows, set by air.gd
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap, hint_default_black;
uniform vec2 cloud_air = vec2(0.0);
uniform vec2 cloud_throw = vec2(0.0);
uniform float cloud_dark = 0.0;
uniform float tile = 2600.0;
uniform float cover = 0.56;
float h(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float ns(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = wp.xz;
	float big = ns(q * 0.013) * 0.6 + ns(q * 0.05) * 0.4;
	float fine = ns(q * 1.7) * 0.4 + ns(q * 6.0) * 0.35 + ns(q * 23.0) * 0.25;
	vec3 c = mix(vec3(0.060, 0.085, 0.024), vec3(0.150, 0.145, 0.052), smoothstep(0.25, 0.75, big));
	// distant farmland patchwork
	vec2 cell = floor((q + vec2(ns(q * 0.01)) * 30.0) / vec2(130.0, 95.0));
	float far = smoothstep(330.0, 420.0, max(abs(q.x), abs(q.y) * 1.15));
	vec3 crop = mix(vec3(0.24, 0.19, 0.07), vec3(0.055, 0.085, 0.028), h(cell + 3.0));
	c = mix(c, crop, far * 0.75);
	if (strips > 0 && far < 1.0) {
		float ct = cos(turn), st = sin(turn);
		vec2 u = vec2(q.x * ct + q.y * st, -q.x * st + q.y * ct);
		vec2 w = u + (vec2(ns(q * 0.35), ns(q * 0.35 + 40.0)) - 0.5) * 1.6;   // field edges are never quite straight
		int strip = -1, crop = 0;
		float edge = 99.0;
		for (int i = 0; i < strips; i++) {
			float x0 = texelFetch(fields, ivec2(i, 12), 0).r, x1 = texelFetch(fields, ivec2(i + 1, 12), 0).r;
			if (w.x >= x0 && w.x < x1) { strip = i; edge = min(w.x - x0, x1 - w.x); }
		}
		if (strip >= 0) {
			for (int k = 0; k < 11; k++) {
				vec2 a = texelFetch(fields, ivec2(strip, k), 0).rg;
				float b = texelFetch(fields, ivec2(strip, k + 1), 0).r;
				if (b > 9000.0) break;
				if (w.y >= a.x && w.y < b) { crop = int(a.y + 0.5); edge = min(edge, min(w.y - a.x, b - w.y)); }
			}
			float close = 1.0 - smoothstep(12.0, 75.0, length(wp - CAMERA_POSITION_WORLD));
			float furrow = mix(0.5, 0.5 + 0.5 * sin(u.x * 7.5 + ns(q * 0.6)), close);
			vec3 f = c * vec3(0.85, 1.12, 0.85);
			if (crop == 1) f = mix(vec3(0.070, 0.046, 0.028), vec3(0.145, 0.098, 0.060), furrow);
			if (crop == 2) f = mix(vec3(0.235, 0.165, 0.050), vec3(0.330, 0.245, 0.085), ns(q * 0.9) * 0.8 + furrow * 0.2);
			if (crop == 3) f = mix(vec3(0.165, 0.125, 0.050), vec3(0.235, 0.185, 0.080), ns(q * 1.3) * 0.65 + furrow * 0.35);
			// a strip of grass is left along every border
			c = mix(c, f, smoothstep(1.0, 1.9, edge) * (1.0 - far));
		}
	}
	// trodden earth around a farm
	for (int i = 0; i < yard_n; i++) {
		float d = length(q - yards[i].xy) + (ns(q * 0.22) - 0.5) * 9.0;
		c = mix(mix(vec3(0.150, 0.122, 0.088), vec3(0.215, 0.180, 0.132), ns(q * 0.5)), c, smoothstep(yards[i].z * 0.8, yards[i].z * 1.1, d));
	}
	// the floor of a grove: moss, old leaves and shade
	for (int i = 0; i < grove_n; i++) {
		float d = length(q - groves[i].xy);
		if (d < groves[i].z + 8.0) {
			d += (ns(q * 0.12) - 0.5) * 9.0 + (ns(q * 0.7) - 0.5) * 2.5;
			vec3 f = mix(vec3(0.030, 0.042, 0.013), vec3(0.092, 0.060, 0.026), smoothstep(0.3, 0.75, ns(q * 0.45) * 0.6 + ns(q * 2.9) * 0.4));
			c = mix(f, c, smoothstep(groves[i].z - 3.5, groves[i].z + 3.0, d));
		}
	}
	c = mix(c, c * vec3(1.55, 1.18, 0.95) + vec3(0.03, 0.02, 0.0), dry * 0.8);
	if (snow > 0.0) c = mix(c, vec3(0.43, 0.46, 0.51), snow * smoothstep(0.16, 0.42, big * 0.6 + ns(q * 0.35) * 0.4 + 0.12));
	// dirt road across the field
	float road = abs(q.x - road_shape.x * sin(q.y * road_shape.y + road_shape.z) - road_shape.w);
	c = mix(vec3(0.17, 0.125, 0.075), c, smoothstep(2.2, 4.0, road + fine));
	c *= 0.62 + 0.76 * fine;
	c *= 1.0 - cloud_dark * smoothstep(cover - 0.02, cover + 0.18, texture(clouds, (q + cloud_throw - cloud_air) / tile).r);
	ALBEDO = c * 1.3 * tint;
	ROUGHNESS = 1.0;
}
