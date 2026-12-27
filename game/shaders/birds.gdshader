// One small flock. Crows circle over a grove, geese cross the sky in a V.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 centre;
uniform vec2 way = vec2(1.0, 0.0);   // where geese are heading
uniform bool geese = false;
uniform float alarm = 0.0;           // 1 when the guns have scared them up
uniform vec3 ink : source_color = vec3(0.05, 0.05, 0.06);
varying float far;
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	vec3 at; vec2 f;
	float beat = TIME * (geese ? 5.0 : 6.0 + 4.0 * s.y + 4.0 * alarm) + s.x * 6.28;
	float flap = sin(beat);
	if (geese) {
		f = way;
		vec2 r = vec2(-f.y, f.x);
		at = centre + vec3(0.0, sin(TIME * 0.6 + s.y * 9.0) * 0.5, 0.0);
		at.xz += -f * s.z * 3.2 + r * s.w * s.z * 2.6;
	} else {
		float turn = s.w * (0.32 + 0.22 * s.y);
		float a = s.x * 6.28 + TIME * turn;
		float R = (9.0 + 20.0 * s.z) * (1.0 + 0.9 * alarm);
		at = centre + vec3(cos(a) * R, (s.y * 9.0 + 2.0 * sin(TIME * 0.7 + s.z * 20.0)) * (1.0 + alarm) + 22.0 * alarm, sin(a) * R);
		f = vec2(-sin(a), cos(a)) * sign(turn);
		flap *= mix(smoothstep(-0.2, 0.5, sin(TIME * 0.5 + s.z * 30.0)), 1.0, alarm);   // now and then they glide
	}
	vec3 v = VERTEX;
	v.y += abs(v.x) * flap * 0.75;
	v.x *= 1.0 - 0.2 * abs(flap);
	vec3 fw = vec3(f.x, 0.0, f.y), rt = vec3(-f.y, 0.0, f.x);
	vec3 w = at + rt * v.x + vec3(0.0, v.y, 0.0) + fw * v.z;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}
void fragment() { ALBEDO = ink; }
