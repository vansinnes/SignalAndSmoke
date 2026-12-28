// Trees of a grove on the field. A crown fades right before the camera,
// and all crowns draw in a little over your own men, so you can see them.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec3 pal[16];
uniform float open = 0.0;
uniform float snow = 0.0;   // 1 = your men stand among these trees
varying vec3 col;
varying float up;           // metres above the root
varying float near;

float h(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float seed = h(root.xz);
	// leaves only: the trunk keeps its size, and so do the bushes
	float leaf = smoothstep(1.2, 2.2, VERTEX.y) * step(0.6, length(MODEL_MATRIX[1].xyz));
	VERTEX.xz *= 1.0 - 0.4 * open * leaf;
	int slot = int(UV.x + 0.5);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = w.y - root.y;
	near = distance(w, INV_VIEW_MATRIX[3].xyz);
	// crowns stir in the wind
	VERTEX.xz += vec2(sin(TIME * 1.1 + root.x * 0.3), cos(TIME * 0.9 + root.z * 0.3)) * 0.012 * max(VERTEX.y - 1.5, 0.0);
	col = pal[slot] * clamp(UV.y, 0.0, 1.0) * (0.78 + 0.4 * seed);
	if (slot == 1) col *= mix(vec3(1.25, 1.02, 0.75), vec3(0.85, 1.0, 1.0), fract(seed * 7.3));   // every tree its own green
}

void fragment() {
	float gone = smoothstep(1.4, 2.6, up) * (1.0 - smoothstep(5.0, 13.0, near));
	// an even screen-door pattern, calmer to look at than noise
	int x = int(FRAGCOORD.x) & 3, y = int(FRAGCOORD.y) & 3;
	int k = x ^ y;
	float grid = float(((k & 1) << 3) | ((y & 1) << 2) | (k & 2) | ((y & 2) >> 1));
	if (gone > (grid + 0.5) / 16.0) discard;
	ALBEDO = mix(col, vec3(0.46, 0.49, 0.54), snow * 0.55 * smoothstep(1.5, 5.0, up));
	ROUGHNESS = 0.95;
}
