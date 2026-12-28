// The table: broad oak planks, worn and waxed.
shader_type spatial;
varying vec3 w;
float h(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float row = floor(w.z / 7.5); float z = fract(w.z / 7.5);
	vec2 q = vec2(w.x * 0.10 + h(vec2(row, 3.0)) * 40.0, w.z * 1.5 + row * 7.0);
	float bend = ns(q * vec2(1.4, 0.5)) * 3.0;
	float grain = ns(vec2(q.x * 2.0, q.y * 5.0 + bend * 4.0)) * 0.55 + ns(vec2(q.x * 9.0, q.y * 22.0 + bend * 9.0)) * 0.45;
	vec3 c = mix(vec3(0.050, 0.024, 0.011), vec3(0.165, 0.083, 0.037), grain) * (0.75 + 0.5 * h(vec2(row, 1.0)));
	float gap = smoothstep(0.0, 0.012, z) * smoothstep(1.0, 0.988, z);
	c *= mix(0.25, 1.0, gap) * (0.8 + 0.35 * ns(w.xz * 0.12));
	ALBEDO = c; ROUGHNESS = 0.42 + 0.25 * grain; SPECULAR = 0.4;
}
