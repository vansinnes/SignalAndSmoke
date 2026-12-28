// Trees made of leaf sprigs. A crown fades right before the camera,
// and all crowns draw in a little over your own men, so you can see them.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform float open = 0.0;   // 1 = your men stand among these trees
uniform float snow = 0.0;
varying float up;
varying float near;
varying vec3 shade;
varying float leaf;
float h(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float seed = h(root.xz);
	leaf = step(1.5, UV2.x);
	float dark = UV2.x - 2.0 * leaf, id = fract(UV2.y), tip = step(1.0, UV2.y);
	float big = step(0.6, length(MODEL_MATRIX[1].xyz));
	VERTEX.xz *= 1.0 - 0.4 * open * big * leaf;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = w.y - root.y;
	near = distance(w, INV_VIEW_MATRIX[3].xyz);
	// the whole tree sways, every sprig trembles by itself
	float gust = 0.6 + 0.4 * sin(TIME * 0.5 + root.x * 0.05 + root.z * 0.03);
	VERTEX.xz += vec2(sin(TIME * 1.1 + root.x * 0.3), cos(TIME * 0.9 + root.z * 0.3)) * 0.014 * gust * max(VERTEX.y - 1.5, 0.0);
	VERTEX += vec3(sin(TIME * 3.1 + id * 40.0 + w.x), sin(TIME * 2.6 + id * 60.0), cos(TIME * 2.9 + id * 50.0 + w.z)) * 0.045 * gust * leaf * tip;
	shade = vec3(dark * (0.80 + 0.35 * seed));
	shade *= mix(vec3(1.0), mix(vec3(1.22, 1.03, 0.75), vec3(0.85, 1.0, 1.0), fract(seed * 7.3)), leaf);   // every tree its own green
}
void fragment() {
	float gone = smoothstep(1.4, 2.6, up) * (1.0 - smoothstep(5.0, 13.0, near));
	int x = int(FRAGCOORD.x) & 3, y = int(FRAGCOORD.y) & 3;
	int k = x ^ y;
	float grid = float(((k & 1) << 3) | ((y & 1) << 2) | (k & 2) | ((y & 2) >> 1));
	if (gone > (grid + 0.5) / 16.0) discard;
	vec4 c = texture(tex, UV);
	c.rgb = pow(c.rgb, vec3(2.2));
	vec2 px = fwidth(UV) * 1024.0;
	float lod = max(0.0, log2(max(px.x, px.y)));
	if (c.a * (1.0 + 0.35 * lod) < 0.42) discard;   // leaves would thin out and vanish far away
	if (!FRONT_FACING) NORMAL = -NORMAL;             // the crown is lit as one round shape, not leaf by leaf
	ALBEDO = mix(c.rgb * shade * 1.55, vec3(0.46, 0.49, 0.54), snow * 0.6 * smoothstep(1.5, 5.0, up) * smoothstep(0.4, 0.9, shade.r));
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	BACKLIGHT = c.rgb * vec3(0.9, 0.85, 0.35) * leaf * 1.2;
#endif
	ROUGHNESS = 0.95;
}
