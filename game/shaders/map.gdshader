// The map of Europe as a sheet of paper: washes in each nation's colour, borders that move, and fog of war.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D paper : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ids : filter_nearest, repeat_disable;       // province, its nearest neighbour, distance to the coast
uniform sampler2D borders : filter_linear, repeat_disable;    // distance to the border, 42 km is white
uniform sampler2D nations : filter_nearest, repeat_disable;   // per province: colour of the owner, alpha 1 = we see it
uniform vec3 eyes[48];                                        // km x, km y, radius: what our armies see
uniform int eye_n = 0;
uniform int picked = 0;
uniform int hover = 0;
uniform vec2 km = vec2(4400.0, 3600.0);
uniform float wash = 1.0;
varying vec2 at;
float h(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	at = UV;
	// the paper lifts a little at the corners and along the folds
	vec2 c = abs(UV * 2.0 - 1.0);
	VERTEX.y += 0.9 * pow(max(c.x * c.y, 0.0), 14.0) + 0.05 * pow(1.0 - abs(fract(UV.x * 4.0 + 0.5) - 0.5) * 2.0, 24.0);
}
void fragment() {
	vec3 c = texture(paper, at).rgb;
	vec3 t = texture(ids, at).rgb;
	int me = int(t.r * 255.0 + 0.5), other = int(t.g * 255.0 + 0.5);
	vec2 p = at * km;
	float seen = 0.0;
	for (int i = 0; i < eye_n; i++) seen = max(seen, 1.0 - smoothstep(eyes[i].z * 0.72, eyes[i].z, distance(p, eyes[i].xy)));
	float rough = 0.86;
	if (me > 0) {
		vec4 mine = texelFetch(nations, ivec2(me, 0), 0), his = texelFetch(nations, ivec2(other, 0), 0);
		seen = max(seen, mine.a);
		float d = texture(borders, at).r * 42.0;
		bool abroad = other > 0 && distance(mine.rgb, his.rgb) > 0.01;
		vec3 ink = pow(mine.rgb, vec3(2.2));
		// colourists painted a strong band along the frontier and let it fade inwards
		float w = (0.22 + (abroad ? 0.50 * exp(-d / 11.0) : 0.0)) * wash * (0.86 + 0.28 * ns(p * 0.02));
		c = mix(c, c * (0.30 + 0.80 * ink / max(max(ink.r, max(ink.g, ink.b)), 0.2)) * mix(1.0, 0.72, step(max(ink.r, max(ink.g, ink.b)), 0.2)), clamp(w * 1.25, 0.0, 0.85));
		if (abroad) c *= 1.0 - 0.72 * (1.0 - smoothstep(1.4, 2.9, d));
		else c *= 1.0 - 0.42 * (1.0 - smoothstep(0.7, 1.7, d)) * step(0.45, fract((p.x + p.y) / 13.0));
		if (me == picked) c = mix(c, c * vec3(1.45, 1.10, 0.50), 0.55 + 0.25 * exp(-d / 5.0));
		else if (me == hover) c *= 1.10;
	} else if (t.b < 0.01) seen = max(seen, 0.85);           // the sea is no secret, only what sails on it
	// where nobody of ours is looking, the map is dull and hatched
	float fog = 1.0 - clamp(seen, 0.0, 1.0);
	float grey = dot(c, vec3(0.35, 0.5, 0.15));
	float hatch = smoothstep(0.30, 0.5, abs(fract((p.x - p.y) / 15.0) - 0.5) * 2.0 + (ns(p * 0.09) - 0.5) * 0.4);
	c = mix(c, mix(c, vec3(grey) * vec3(0.92, 0.86, 0.74), 0.6) * (0.70 + 0.05 * hatch) * (0.9 + 0.2 * ns(p * 0.008)), fog);
	ALBEDO = c * 0.74;
	ROUGHNESS = rough;
	SPECULAR = 0.25;
}
