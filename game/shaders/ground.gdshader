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
// what the ground is made of, photographed from above: grass, dirt, ploughed soil, straw, forest floor
uniform sampler2DArray surf : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray surf_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool rich = false;
uniform sampler2D trod : filter_linear, repeat_disable, hint_default_black;   // where men and horses have worn the grass away
uniform vec3 mean_c[5];
#include "land.gdshaderinc"
// one layer: how it differs from its own mean colour. Two sizes laid over each other hide that it repeats
vec3 grain(int k, vec2 u, vec2 dx, vec2 dy, float w, float m, float ang, inout vec3 nsum) {
	vec2 a = u / 3.0, b = vec2(u.x * 0.8 - u.y * 0.6, u.x * 0.6 + u.y * 0.8) / 4.3 + 0.37;
	bool rows = k == 2 || k == 3;
	vec3 c = textureGrad(surf, vec3(a, float(k)), dx / 3.0, dy / 3.0).rgb;
	vec3 n = textureGrad(surf_n, vec3(a, float(k)), dx / 3.0, dy / 3.0).rgb * 2.0 - 1.0;
	if (!rows) {
		c = mix(c, textureGrad(surf, vec3(b, float(k)), dx / 4.3, dy / 4.3).rgb, m);
		vec3 n2 = textureGrad(surf_n, vec3(b, float(k)), dx / 4.3, dy / 4.3).rgb * 2.0 - 1.0;
		n = mix(n, vec3(n2.x * 0.8 - n2.y * 0.6, n2.x * 0.6 + n2.y * 0.8, n2.z), m);
	}
	vec2 g = vec2(n.x, -n.y);
	if (rows) g = vec2(g.x * cos(ang) - g.y * sin(ang), g.x * sin(ang) + g.y * cos(ang));
	nsum += vec3(g, n.z) * w;
	return pow(c, vec3(2.2)) / max(mean_c[k], vec3(0.01));
}
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	vec2 q = wp.xz;
	float big = broad(q);
	float fine = ns(q * 1.7) * 0.4 + ns(q * 6.0) * 0.35 + ns(q * 23.0) * 0.25;
	vec3 c = meadow(q, big);
	float w[5] = {1.0, 0.0, 0.0, 0.0, 0.0};
	float ang = turn;
	// distant farmland patchwork
	vec2 cell = floor((q + vec2(ns(q * 0.01)) * 30.0) / vec2(130.0, 95.0));
	float far = smoothstep(330.0, 420.0, max(abs(q.x), abs(q.y) * 1.15));
	vec3 patch_c = mix(vec3(0.24, 0.19, 0.07), vec3(0.055, 0.085, 0.028), h(cell + 3.0));
	c = mix(c, patch_c, far * 0.75);
	if (strips > 0 && far < 1.0) {
		float ct = cos(turn), st = sin(turn);
		vec2 u = vec2(q.x * ct + q.y * st, -q.x * st + q.y * ct);
		vec2 pw = u + (vec2(ns(q * 0.35), ns(q * 0.35 + 40.0)) - 0.5) * 1.6;   // field edges are never quite straight
		int strip = -1, crop = 0;
		float edge = 99.0;
		for (int i = 0; i < strips; i++) {
			float x0 = texelFetch(fields, ivec2(i, 12), 0).r, x1 = texelFetch(fields, ivec2(i + 1, 12), 0).r;
			if (pw.x >= x0 && pw.x < x1) { strip = i; edge = min(pw.x - x0, x1 - pw.x); }
		}
		if (strip >= 0) {
			for (int k = 0; k < 11; k++) {
				vec2 a = texelFetch(fields, ivec2(strip, k), 0).rg;
				float b = texelFetch(fields, ivec2(strip, k + 1), 0).r;
				if (b > 9000.0) break;
				if (pw.y >= a.x && pw.y < b) { crop = int(a.y + 0.5); edge = min(edge, min(pw.y - a.x, b - pw.y)); }
			}
			float close = 1.0 - smoothstep(12.0, 75.0, length(wp - CAMERA_POSITION_WORLD));
			float furrow = rich ? 0.5 : mix(0.5, 0.5 + 0.5 * sin(u.x * 7.5 + ns(q * 0.6)), close);
			vec3 f = c * vec3(0.85, 1.12, 0.85);
			if (crop == 1) f = mix(vec3(0.070, 0.046, 0.028), vec3(0.145, 0.098, 0.060), furrow);
			if (crop == 2) f = mix(vec3(0.235, 0.165, 0.050), vec3(0.330, 0.245, 0.085), ns(q * 0.9) * 0.8 + furrow * 0.2);
			if (crop == 3) f = mix(vec3(0.165, 0.125, 0.050), vec3(0.235, 0.185, 0.080), ns(q * 1.3) * 0.65 + furrow * 0.35);
			// a strip of grass is left along every border
			float in_f = smoothstep(1.0, 1.9, edge) * (1.0 - far);
			c = mix(c, f, in_f);
			if (crop == 1) { w[0] -= in_f; w[2] += in_f; }
			if (crop >= 2) { w[0] -= in_f; w[3] += in_f; }
		}
	}
	// trodden earth around a farm
	for (int i = 0; i < yard_n; i++) {
		float d = length(q - yards[i].xy) + (ns(q * 0.22) - 0.5) * 9.0;
		c = mix(mix(vec3(0.150, 0.122, 0.088), vec3(0.215, 0.180, 0.132), ns(q * 0.5)), c, smoothstep(yards[i].z * 0.8, yards[i].z * 1.1, d));
		float yw = 1.0 - smoothstep(yards[i].z * 0.8, yards[i].z * 1.1, d);
		for (int k = 0; k < 5; k++) w[k] *= 1.0 - yw;
		w[1] += yw;
	}
	// the floor of a grove: moss, old leaves and shade
	for (int i = 0; i < grove_n; i++) {
		float d = length(q - groves[i].xy);
		if (d < groves[i].z + 8.0) {
			d += (ns(q * 0.12) - 0.5) * 9.0 + (ns(q * 0.7) - 0.5) * 2.5;
			vec3 f = mix(vec3(0.030, 0.042, 0.013), vec3(0.092, 0.060, 0.026), smoothstep(0.3, 0.75, ns(q * 0.45) * 0.6 + ns(q * 2.9) * 0.4));
			float gw = 1.0 - smoothstep(groves[i].z - 3.5, groves[i].z + 3.0, d);
			c = mix(c, f, gw);
			for (int k = 0; k < 5; k++) w[k] *= 1.0 - gw;
			w[4] += gw;
		}
	}
	// worn by boots and hooves
	float worn = texture(trod, q / 800.0 + 0.5).r;
	worn = smoothstep(0.12, 0.80, worn + (fine - 0.5) * 0.35 + (ns(q * 0.8) - 0.5) * 0.25) * 0.85;
	c = mix(c, vec3(0.118, 0.084, 0.050), worn);
	for (int k = 0; k < 5; k++) w[k] *= 1.0 - worn;
	w[1] += worn;
	// thin places in the grass where the earth shows
	float bare = rich ? smoothstep(0.66, 0.80, ns(q * 0.11 + 31.0) * 0.7 + fine * 0.3) * 0.45 * w[0] : 0.0;
	c = mix(c, vec3(0.125, 0.095, 0.056), bare); w[0] -= bare; w[1] += bare;
	c = mix(c, c * vec3(1.55, 1.18, 0.95) + vec3(0.03, 0.02, 0.0), dry * 0.8);
	float white = 0.0;
	if (snow > 0.0) { white = snow * smoothstep(0.16, 0.42, big * 0.6 + ns(q * 0.35) * 0.4 + 0.12) * (1.0 - worn * 0.8); c = mix(c, vec3(0.43, 0.46, 0.51), white); }
	// dirt road across the field, with two wheel ruts
	float rx = q.x - road_shape.x * sin(q.y * road_shape.y + road_shape.z) - road_shape.w;
	float road = 1.0 - smoothstep(2.0, 3.6, abs(rx) + fine);
	float rut = exp(-pow((abs(rx + (ns(q * 0.15) - 0.5) * 0.5) - 0.85) * 4.2, 2.0));
	c = mix(c, vec3(0.170, 0.125, 0.078) * (1.0 - 0.32 * rut), road);
	for (int k = 0; k < 5; k++) w[k] *= 1.0 - road;
	w[1] += road;
	white *= 1.0 - road;
	if (rich) {
		vec2 dx = dFdx(q), dy = dFdy(q);
		float ct = cos(turn), st = sin(turn);
		vec2 u = vec2(q.x * ct + q.y * st, -q.x * st + q.y * ct);
		float m = smoothstep(0.35, 0.65, ns(q * 0.31));
		vec3 g = vec3(0.0), nsum = vec3(0.0); float all = 0.0;
		for (int k = 0; k < 5; k++) {
			if (w[k] < 0.02) continue;
			bool rows = k == 2 || k == 3;
			g += w[k] * (rows ? grain(k, u, vec2(dx.x * ct + dx.y * st, -dx.x * st + dx.y * ct), vec2(dy.x * ct + dy.y * st, -dy.x * st + dy.y * ct), w[k], m, ang, nsum) : grain(k, q, dx, dy, w[k], m, ang, nsum));
			all += w[k];
		}
		g /= max(all, 0.01);
		c *= mix(g, vec3(1.0), white * 0.85) * (0.86 + 0.28 * fine);
		vec2 n = nsum.xy / max(all, 0.01) * 1.15 * (1.0 - white * 0.6);
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(normalize(wn) + vec3(n.x, 0.0, n.y)), 0.0)).xyz);
	} else c *= 0.62 + 0.76 * fine;
	c *= 1.0 - cloud_dark * smoothstep(cover - 0.02, cover + 0.18, texture(clouds, (q + cloud_throw - cloud_air) / tile).r);
	ALBEDO = c * 1.3 * tint;
	ROUGHNESS = 1.0;
}
