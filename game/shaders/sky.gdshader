// The sky as light: colours the shadows and shines in metal. What you see is drawn by dome.gdshader.
shader_type sky;
uniform sampler2D tex : filter_linear, repeat_enable;
void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 c = pow(textureLod(tex, vec2(atan(d.x, d.z) / TAU, 1.0 - clamp(asin(clamp(d.y, 0.0, 1.0)) / (PI * 0.5), 0.002, 0.998)), 0.0).rgb, vec3(2.2));
	c = c / (1.0 - 0.25 * c);
	COLOR = d.y > 0.0 ? c : mix(c, vec3(0.12, 0.12, 0.07), smoothstep(0.0, -0.15, d.y));
}
