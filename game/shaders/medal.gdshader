// A portrait in an oval gilt frame.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D face : source_color, filter_linear_mipmap;
uniform vec3 ring : source_color = vec3(0.85, 0.65, 0.25);
uniform float glow = 0.0;
void fragment() {
	vec2 q = (UV - 0.5) * 2.0; float r = length(q);
	if (r > 1.0) discard;
	vec3 c = texture(face, vec2(0.5, 0.42) + q * vec2(0.50, 0.42) / 0.86).rgb;
	float bevel = 0.72 + 0.45 * dot(normalize(q + 0.0001), vec2(-0.55, -0.75));
	c = mix(c, ring * bevel * (1.0 + 0.25 * sin(atan(q.y, q.x) * 44.0) * step(0.93, r)), smoothstep(0.835, 0.85, r));
	c = mix(c, vec3(0.05, 0.03, 0.02), smoothstep(0.03, 0.0, abs(r - 0.845)) * 0.7 + smoothstep(0.96, 1.0, r) * 0.5);
	ALBEDO = c * (1.0 + glow * 0.35 * smoothstep(0.8, 0.9, r));
}
