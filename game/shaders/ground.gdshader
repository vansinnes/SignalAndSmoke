shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec3 wp;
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
	// dirt road across the field
	float road = abs(q.x - 26.0 * sin(q.y * 0.011) - 12.0);
	c = mix(vec3(0.17, 0.125, 0.075), c, smoothstep(2.2, 4.0, road + fine));
	c *= 0.62 + 0.76 * fine;
	ALBEDO = c * 1.3;
	ROUGHNESS = 1.0;
}
