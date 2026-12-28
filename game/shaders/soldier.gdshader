// Draws and animates every soldier, horse and gun on the graphics card.
// Each man sends four numbers: state, seconds in that state, and his velocity.
// UV.x = colour slot, UV2.x = body part, UV.y = baked soft shadow.
// Hands reach for the weapon with two-bone IK, so they always grip it.
shader_type spatial;
render_mode diffuse_lambert;

uniform vec3 pal[16];
uniform float dts = 0.0;   // time since this unit was last simulated
uniform float now = 0.0;   // battle clock
uniform float worn = 0.0;   // 1 = campaign dress: dyes a little faded, cloth with some grain and dust on the legs
uniform int role = 0;      // 0 musket, 1 sabre, 2 gunner's rammer, 3 flag pole
varying vec3 col;
varying float metal;
varying vec3 spot;
float grain(vec3 p) { p = fract(p * vec3(12.9898, 78.233, 37.719)); p += dot(p, p.yzx + 19.19); return fract((p.x + p.y) * p.z); }

void rx(inout vec3 p, inout vec3 n, vec3 piv, float a) {
	float c = cos(a), s = sin(a);
	p -= piv;
	p = vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c) + piv;
	n = vec3(n.x, n.y * c - n.z * s, n.y * s + n.z * c);
}
void rz(inout vec3 p, inout vec3 n, vec3 piv, float a) {
	float c = cos(a), s = sin(a);
	p -= piv;
	p = vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z) + piv;
	n = vec3(n.x * c - n.y * s, n.x * s + n.y * c, n.z);
}
// turn something that hangs straight down so it points along d
vec3 aim(vec3 v, vec3 d) {
	vec3 k = vec3(-d.z, 0.0, d.x);
	return v + cross(k, v) + cross(k, cross(k, v)) / max(1.0 - d.y, 0.02);
}
void arm(inout vec3 p, inout vec3 n, bool lower, vec3 sh, vec3 t, vec3 pole) {
	const float l1 = 0.28, l2 = 0.285;
	vec3 d = t - sh;
	float l = clamp(length(d), 0.08, l1 + l2 - 0.004);
	d = normalize(d);
	float c = clamp((l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l), -1.0, 1.0);
	vec3 q = normalize(pole - d * dot(pole, d));
	vec3 e = sh + d * l1 * c + q * l1 * sqrt(1.0 - c * c);
	if (lower) {
		vec3 f = normalize(sh + d * l - e);
		p = aim(p - sh + vec3(0.0, l1, 0.0), f) + e; n = aim(n, f);
	} else {
		vec3 f = normalize(e - sh);
		p = aim(p - sh, f) + sh; n = aim(n, f);
	}
}
vec3 on(float a, vec3 o, float y, float z) { return vec3(0.0, y * cos(a) - z * sin(a), y * sin(a) + z * cos(a)) + o; }

// weapon angle a, weapon position o, right hand rt, left hand lt
void pose(int st, float age, float sw, float seed, out float a, out vec3 o, out vec3 rt, out vec3 lt) {
	float ram = 0.5 + 0.5 * sin(age * 4.5);
	if (st == 5 || st == 2) { // running away, weapon thrown down
		a = 0.0; o = vec3(0.0, -50.0, 0.0);
		rt = vec3(0.27, 1.18 + 0.12 * sw, -0.26 - 0.22 * sw); lt = vec3(-0.27, 1.18 - 0.12 * sw, -0.26 + 0.22 * sw);
		return;
	}
	if (st == 12) { // wounded, seed says where: 0 leg, 1 arm, 2 belly
		a = 0.03; o = vec3(0.62, 0.1, 0.0);
		float q = 0.03 * sin(age * 2.3);
		if (seed < 0.5) { rt = vec3(-0.02, 0.86 + q, -0.33); lt = vec3(-0.17, 0.86 + q, -0.33); }
		else if (seed < 1.5) { rt = vec3(-0.20, 1.16 + q, -0.13); lt = vec3(-0.30, 0.95, -0.12 + q); }
		else { rt = vec3(0.04, 1.02 + q, -0.17); lt = vec3(-0.06, 1.05 - q, -0.17); }
		return;
	}
	if (st == 4 || st == 14) {
		a = 0.03; o = vec3(0.5 + seed * 0.3, 0.2, 0.0);
		rt = vec3(0.62, 1.15 + seed * 0.6, 0.0); lt = vec3(-0.58, 1.75 - seed * 0.7, 0.0);
		return;
	}
	if (role == 1) {
		float k = sin(age * 6.0);
		if (st == 6) { a = -0.55 + 0.6 * k; o = vec3(0.26, 1.42 + 0.2 * k, -0.40); }
		else { a = 0.16; o = vec3(0.27, 1.06, -0.20); }
		rt = o; lt = vec3(-0.255, 0.87, 0.02 + 0.25 * sw);
		return;
	}
	if (role == 2) {
		if (st == 3) { a = -1.5; o = vec3(0.10, 1.08, 0.55 - 0.5 * ram); rt = on(a, o, 0.42, 0.0); lt = on(a, o, 0.85, 0.0); }
		else { a = -0.04; o = vec3(0.33, 0.02, -0.16); rt = on(a, o, 1.10, 0.0); lt = vec3(-0.25, 0.86, -0.02 + 0.3 * sw); }
		return;
	}
	if (role == 3) {
		a = 0.0; o = vec3(0.0); rt = vec3(0.04, 1.32, -0.30); lt = vec3(-0.02, 1.08, -0.30);
		return;
	}
	if (st == 13) { // crouching behind cover, musket across the knee
		a = -0.55; o = vec3(0.21, 0.52, 0.10);
		rt = on(a, o, 0.42, 0.0); lt = on(a, o, 0.86, 0.0);
		return;
	}
	if (st == 11) { // over a fence, musket at the trail, one hand on the rail
		a = -1.35; o = vec3(0.30, 0.86, 0.52);
		rt = on(a, o, 0.62, 0.0); lt = vec3(-0.32, 0.80, -0.24);
		return;
	}
	if (st == 8) { // reloading on one knee, butt to the rear
		a = -0.65; o = vec3(0.20, 0.46, 0.45);
		rt = on(a, o, 1.47 + 0.16 * ram, 0.02); lt = on(a, o, 0.90, 0.0);
		return;
	}
	if (st == 1) { a = -1.55; o = vec3(0.135, 1.425, 0.06); rt = on(a, o, 0.35, 0.0); lt = on(a, o, 0.60, -0.03); }
	else if (st == 3) { a = -0.10; o = vec3(0.02, 0.03, -0.27); rt = vec3(0.05, 1.50 + 0.22 * ram, -0.33); lt = on(a, o, 1.02, 0.0); }
	else if (st == 6) { a = -1.38; o = vec3(0.17, 0.98, 0.30 - 0.34 * max(0.0, sin(age * 7.0))); rt = on(a, o, 0.36, 0.0); lt = on(a, o, 0.74, -0.02); }
	else { a = 0.10; o = vec3(-0.215, 0.835, -0.085); rt = vec3(0.245, 0.86 + 0.05 * abs(sw), -0.03 - 0.42 * sw); lt = o + vec3(0.0, -0.012, -0.01); }
}

void vertex() {
	int st = int(INSTANCE_CUSTOM.x + 0.5);
	float age = INSTANCE_CUSTOM.y + dts;
	vec2 v = INSTANCE_CUSTOM.zw;
	bool lying = st == 4 || st == 12;
	if (lying) { age = now - INSTANCE_CUSTOM.y - INSTANCE_CUSTOM.z; v = vec2(0.0); }
	float sp = length(v);
	// 14 thrown down by a horse, 15 getting up again. An age of 20 and more means he fell on his face
	float fallen = 0.0, fall_dir = 1.0, toss = 0.0;
	if (st == 14 || st == 15) {
		if (age >= 20.0) { age -= 20.0; fall_dir = -1.0; }
		sp = 0.0;
		if (st == 14) { fallen = clamp(age / 0.42, 0.0, 1.0); toss = sin(3.14159 * fallen); fallen *= fallen; }
		else fallen = 1.0 - smoothstep(0.0, 0.65, age);
	}
	float seed = clamp((length(MODEL_MATRIX[1].xyz) - 0.94) / 0.12, 0.0, 1.0);
	int part = int(UV2.x + 0.5);
	int slot = int(UV.x + 0.5);
	vec3 p = VERTEX; vec3 n = NORMAL;

	if (part < 20) {
		bool run = sp > 2.7;
		float ph = run ? TIME * 9.2 + seed * 6.28 : TIME * 4.9 + seed * 0.7;
		float amp = smoothstep(0.15, 1.6, sp) * (run ? 0.85 : 0.5);
		float sw = sin(ph) * amp;
		// kneel: 0 standing, 1 right knee on the ground
		float kneel = st == 8 || st == 13 ? smoothstep(0.05, 0.55, age) : (st == 9 ? 1.0 - smoothstep(0.0, 0.42, age) : 0.0);
		if (st == 15) kneel = smoothstep(0.1, 0.45, age) * (1.0 - smoothstep(0.55, 0.9, age));
		// hopping a fence: spring, knees up, land
		float hk = st == 11 || st == 2 ? clamp(age / 0.7, 0.0, 1.0) : 0.0;
		float air = sin(3.14159 * hk);
		amp *= 1.0 - air;
		sw *= 1.0 - air;
		// wounded men writhe, weaker and weaker, and at last lie still
		float kind = floor(INSTANCE_CUSTOM.w / 256.0), wk = 0.0, w1 = 0.0, w2 = 0.0;
		if (st == 12) {
			float life = mod(INSTANCE_CUSTOM.w, 256.0);
			wk = smoothstep(0.9, 2.2, age) * (1.0 - smoothstep(life - 4.0, life + 5.0, age));
			float tire = mix(1.0, 0.35, clamp(age / life, 0.0, 1.0));
			w1 = sin(age * 1.7 + seed * 20.0) * tire; w2 = sin(age * 2.6 + seed * 33.0) * tire;
		}
		if (part == 1 || part == 2 || part == 6 || part == 7) {
			bool left = part == 1 || part == 6;
			float s = left ? sw : -sw;
			float bend = 0.0;
			if (kind < 0.5) bend = left ? 1.12 + 0.14 * w1 : 0.12 + 0.16 * max(0.0, w2);
			else if (kind < 1.5) bend = left ? 0.38 + 0.28 * w1 : 0.22 + 0.22 * w2;
			else bend = left ? 0.95 + 0.16 * w1 : 0.85 + 0.18 * w2;
			bend *= wk;
			if (st == 14) bend += (left ? 0.75 : 0.25) * toss + (left ? 0.45 : 0.1) * fallen * step(0.0, fall_dir);
			bend += (left ? 1.35 : 1.2) * sin(3.14159 * clamp(left ? hk * 1.15 : hk * 1.15 - 0.15, 0.0, 1.0));
			float lift = (left ? cos(ph) : -cos(ph)) * amp;
			if (part > 2) rx(p, n, vec3(0.0, 0.48, 0.0), -max(0.0, lift) * 1.5 - 0.06 * amp - 1.5 * kneel - bend * 1.45);
			rx(p, n, vec3(0.0, 0.90, 0.0), s + (left ? 1.5 * kneel : 0.0) + bend);
		}
		if (part >= 3 && part <= 9 && part != 6 && part != 7) {
			float a; vec3 o; vec3 rt; vec3 lt;
			pose(st, age, sw, st == 12 ? kind : seed, a, o, rt, lt);
			if (age < 0.45 && st != 4 && st != 5 && st != 12) {
				float a0; vec3 o0; vec3 r0; vec3 l0;
				pose((st == 3 || st == 8) ? 1 : (st == 1 ? 3 : (st == 9 ? 8 : (st == 15 ? 4 : 0))), 0.0, sw, seed, a0, o0, r0, l0);
				float k = smoothstep(0.0, 0.45, age);
				a = mix(a0, a, k); o = mix(o0, o, k); rt = mix(r0, rt, k); lt = mix(l0, lt, k);
			}
			if ((st == 3 || st == 8) && role == 0) { float kick = exp(-age * 9.0); a += kick * 0.22; o.z += kick * 0.10; rt.z += kick * 0.1; lt.z += kick * 0.1; }
			if (part == 3) { rx(p, n, vec3(0.0), a); p += o; }
			else if (part == 4 || part == 8) arm(p, n, part == 8, vec3(0.215, 1.40, 0.0), rt, vec3(0.35, -1.0, 0.5));
			else arm(p, n, part == 9, vec3(-0.215, 1.40, 0.0), lt, vec3(-0.35, -1.0, 0.45));
		}
		if (wk > 0.0 && part != 1 && part != 2 && part != 6 && part != 7 && part != 3)
			rx(p, n, vec3(0.0, 0.95, 0.0), -((kind < 0.5 ? 0.42 : (kind < 1.5 ? 0.14 : 0.32)) + 0.08 * w2) * wk);
		p.y += abs(cos(ph)) * amp * 0.07 - amp * 0.05 - 0.42 * kneel + 0.88 * air;
		if (part != 1 && part != 2 && part != 6 && part != 7) rx(p, n, vec3(0.0, 0.9 + 0.88 * air, 0.0), -0.30 * air - (st == 13 ? 0.16 * kneel : 0.0));
		if (run && part != 1 && part != 2 && part != 6 && part != 7) rx(p, n, vec3(0.0, 0.9, 0.0), -0.16);
		if (fallen > 0.0) {
			rx(p, n, vec3(0.0), 1.5 * fall_dir * fallen);
			p.y += 0.16 * fallen + 0.5 * toss;
		}
		if (lying) {
			float f = clamp(age / (0.45 + seed * 0.4), 0.0, 1.0); f *= f;
			rx(p, n, vec3(0.0), (seed > 0.5 || st == 12 ? 1.5 : -1.5) * f);
			p.y += 0.16 * f;
		}
	} else {
		bool gal = sp > 4.6;
		float ph = TIME * (gal ? 11.5 : 6.4) + seed * 6.28;
		float amp = smoothstep(0.2, 3.0, sp) * (gal ? 0.62 : 0.36);
		bool lower = part >= 28 && part <= 31;
		int leg = lower ? part - 7 : part;
		if (leg >= 21 && leg <= 24) {
			bool front = leg < 23;
			float off = leg == 21 ? 0.0 : (leg == 22 ? 0.7 : (leg == 23 ? 3.3 : 2.6));
			if (!gal) off = (leg == 21 || leg == 24) ? 0.0 : 3.14;
			if (lower) rx(p, n, front ? vec3(0.0, 0.57, -0.59) : vec3(0.0, 0.59, 0.91), max(0.0, cos(ph + off)) * amp * (front ? -1.7 : 1.1));
			float leap = st == 11 ? sin(3.14159 * clamp(age / 0.7, 0.0, 1.0)) : 0.0;
			if (lower) rx(p, n, front ? vec3(0.0, 0.57, -0.59) : vec3(0.0, 0.59, 0.91), leap * (front ? -1.7 : 1.0));
			rx(p, n, front ? vec3(0.0, 1.10, -0.58) : vec3(0.0, 1.15, 0.72), sin(ph + off) * amp * (1.0 - leap) + leap * (front ? 0.9 : -0.75));
		}
		if (part == 25) rx(p, n, vec3(0.0, 1.42, -0.60), sin(ph + 0.5) * amp * 0.16 + sin(TIME * 0.7 + seed * 40.0) * 0.04);
		if (part == 32) rx(p, n, vec3(0.0, 1.38, 0.95), -amp * 1.3 + 0.08 * sin(TIME * 2.0 + seed * 20.0));
		if (part == 27 || part == 33 || part == 34) {
			vec3 t = vec3(0.30, 1.80, -0.27); float a = 0.30;
			if (st == 7) { t = vec3(0.24, 2.16, -0.50); a = -1.25; }
			if (st == 6) { float k = sin(age * 6.0 + seed * 6.0); t = vec3(0.36, 2.12 + 0.28 * k, -0.36 + 0.10 * k); a = -1.05 + 0.95 * k; }
			if (st == 10) { // pistol levelled: the sabre shrinks to a barrel in his fist
				t = vec3(0.24, 2.10, -0.52); a = -1.5;
				if (part == 34) p.y *= 0.34;
			}
			if (part == 34) { rx(p, n, vec3(0.0), a); p += t; }
			else arm(p, n, part == 33, vec3(0.215, 2.06, 0.05), t, vec3(0.4, -1.0, 0.5));
		}
		float bob = sin(ph) * amp;
		if (gal && (part < 26 || part == 32)) rx(p, n, vec3(0.0, 1.1, 0.0), bob * 0.09);
		p.y += abs(bob) * 0.16;
		if (st == 11) {
			float hk = clamp(age / 0.7, 0.0, 1.0);
			float tilt = 0.32 * cos(3.14159 * hk) * smoothstep(0.0, 0.2, hk) * (1.0 - smoothstep(0.8, 1.0, hk));
			rx(p, n, vec3(0.0, 1.1, 0.0), tilt);
			p.y += 1.25 * sin(3.14159 * hk);
		}
		if (st == 4) {
			float f = clamp(age / 0.8, 0.0, 1.0); f *= f;
			rz(p, n, vec3(0.0), (seed > 0.5 ? 1.45 : -1.45) * f);
			p.y += 0.28 * f;
		}
	}
	// glide between simulation steps so movement stays smooth
	p += transpose(mat3(MODEL_MATRIX)) * vec3(v.x, 0.0, v.y) * dts;
	VERTEX = p; NORMAL = n;
	col = pal[slot] * clamp(UV.y, 0.0, 1.0);
	metal = (slot == 5 || slot == 9) ? 1.0 : 0.0;
	// faces, hair, horses and cloth differ a little from man to man
	float vary = slot == 8 ? 0.55 : (slot == 0 || slot == 11 ? 0.4 : 0.2);
	if (slot != 5 && slot != 9) { float g0 = dot(col, vec3(0.3, 0.55, 0.15)); col = mix(col, mix(vec3(g0), col, 0.72) * 0.68, worn); col = mix(col, vec3(0.150, 0.115, 0.075), worn * 0.40 * smoothstep(0.42, 0.0, VERTEX.y) * step(-0.1, VERTEX.y)); }
	spot = VERTEX;
	col *= 1.0 - vary * 0.5 + vary * fract(seed * 7.31 + float(slot) * 0.37);
}

void fragment() {
	float near = worn * (1.0 - smoothstep(4.0, 16.0, -VERTEX.z)) * (1.0 - metal);
	ALBEDO = col * (1.0 + near * 0.22 * (grain(floor(spot * 520.0)) - 0.5) * smoothstep(0.5, 2.5, -VERTEX.z) + near * 0.12 * sin(spot.y * 23.0 + sin(spot.x * 19.0) * 2.0) * sin(spot.x * 13.0 + spot.z * 17.0));
	METALLIC = metal * 0.75;
	ROUGHNESS = mix(0.88, 0.34, metal);
	SPECULAR = 0.3;
}
