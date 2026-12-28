// A place where a cannonball struck: a torn hole with earth thrown round it. Custom.x = how deep, .y = its own shape
shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_lambert, specular_disabled, shadows_disabled;
varying flat vec2 me;
varying vec3 wp;
#include "land.gdshaderinc"
void vertex() { me = INSTANCE_CUSTOM.xy; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float w = atan(p.y, p.x), r = length(p);
	float e = r + (ns(vec2(w * 2.2 + me.y * 30.0, me.y * 9.0)) - 0.5) * 0.30 + (ns(wp.xz * 9.0) - 0.5) * 0.22;
	float hole = 1.0 - smoothstep(0.16, 0.34, e), rim = smoothstep(0.20, 0.36, e) * (1.0 - smoothstep(0.40, 0.72, e));
	float spray = (1.0 - smoothstep(0.45, 1.0, e)) * smoothstep(0.45, 0.75, ns(wp.xz * 14.0 + me.y * 50.0));
	vec3 c = mix(vec3(0.115, 0.078, 0.045), vec3(0.165, 0.118, 0.072), ns(wp.xz * 17.0));
	ALBEDO = c * mix(1.0, 0.45, hole * me.x) * 1.2;
	// the walls of the hole and the rim catch the light
	vec2 out_ = p / max(r, 0.01) * (rim * smoothstep(0.38, 0.6, e) * 1.2 - hole * 0.6);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(out_.x, 0.0, out_.y, 0.0)).xyz * me.x);
	ALPHA = clamp(max(max(hole, rim * 0.92), spray * 0.8), 0.0, 1.0) * smoothstep(1.0, 0.85, r);
	ROUGHNESS = 1.0;
}
