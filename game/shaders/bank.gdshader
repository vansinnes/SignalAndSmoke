// The smoke map as real fog in the air: the sun shines into it and flashes light it from inside.
shader_type fog;
uniform sampler2D map : filter_linear, repeat_enable;
uniform sampler2D height : filter_linear, repeat_disable;
uniform vec2 drift = vec2(0.0);
void fog() {
	vec2 q = WORLD_POSITION.xz;
	float d = texture(map, (q - drift) / 804.0).r;
	float up = WORLD_POSITION.y - texture(height, ((q + 400.0) / 4.0 + 0.5) / 201.0).r;
	DENSITY = min(d, 1.6) * 0.055 * smoothstep(6.0, 0.8, up) * step(-1.0, up);
	ALBEDO = vec3(0.90, 0.89, 0.87);
}
