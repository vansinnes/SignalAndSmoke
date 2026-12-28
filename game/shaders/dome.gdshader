// Clouds with depth, baked by tools/look/skies.c, drifting slowly. The picture is pulled along with the wind twice,
// half a turn apart, and fades from one to the other, so it never jumps.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, ambient_light_disabled;
uniform sampler2D tex : filter_linear, repeat_enable;
uniform vec2 air = vec2(0.0);
uniform vec3 sun = vec3(0.5, 0.6, 0.5);
uniform float bright = 1.0;
varying vec3 ray;
void vertex() { ray = VERTEX; }
vec3 look(vec3 d) {
	return pow(textureLod(tex, vec2(atan(d.x, d.z) / TAU, 1.0 - clamp(asin(clamp(d.y, 0.0, 1.0)) / (PI * 0.5), 0.002, 0.998)), 0.0).rgb, vec3(2.2));
}
vec3 moved(vec3 d, vec2 by) { return look(normalize(vec3(d.x - by.x * d.y, d.y, d.z - by.y * d.y))); }
void fragment() {
	vec3 d = normalize(ray);
	float l = length(air) / 900.0;
	vec2 way = air / max(length(air), 0.001);
	float a = fract(l), b = fract(l + 0.5);
	vec3 c = mix(moved(d, way * (b - 0.5) * 0.45), moved(d, way * (a - 0.5) * 0.45), 1.0 - abs(a * 2.0 - 1.0));
	c = c / (1.0 - 0.25 * c);
	float mu = max(dot(d, normalize(sun)), 0.0);
	float clear = smoothstep(0.75, 0.35, c.r);   // a cloud in front hides the disc
	c += vec3(1.0, 0.86, 0.62) * (pow(mu, 9000.0) * 14.0 * clear + pow(mu, 350.0) * 0.45 + pow(mu, 24.0) * 0.10);
	ALBEDO = c * bright;
}
