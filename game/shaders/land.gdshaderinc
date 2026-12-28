// Shared by the ground and the grass on it, so that they always have the same colour.
float h(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float ns(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float broad(vec2 q) { return ns(q * 0.013) * 0.6 + ns(q * 0.05) * 0.4; }
vec3 meadow(vec2 q, float big) {
	vec3 c = mix(vec3(0.050, 0.078, 0.020), vec3(0.128, 0.128, 0.044), smoothstep(0.25, 0.75, big));
	return c * mix(vec3(0.88, 0.95, 0.90), vec3(1.14, 1.06, 0.95), ns(q * 0.21 + 7.0));
}
