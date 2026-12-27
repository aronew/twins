// Blood the way ink splashes in a drawn fight: hard edges, long drops, three flat tones. Never glows, so it is never mistaken for danger.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
uniform int mode = 0;   // 0 a spray that starts at the left edge and flies right, 1 stains on the floor (many at once)
uniform float t = 0.0; uniform float seed = 0.0; uniform float now = 0.0; varying flat vec4 k;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void vertex() { k = INSTANCE_CUSTOM; }
float hash(float x) { return fract(sin(x * 127.1 + 3.7) * 43758.5453); }
void fragment() {
	vec3 deep = vec3(0.20, 0.004, 0.022); vec3 red = vec3(0.50, 0.010, 0.040); vec3 lit = vec3(0.86, 0.055, 0.085); vec3 c = red; float a = 0.0;
	if (mode == 0) {
		vec2 q = vec2(UV.x, (UV.y * 2.0 - 1.0) * 0.5); float open = 1.0 - pow(1.0 - t, 5.0); float s = seed * 7.3;
		float bend = (hash(s + 2.0) - 0.5) * 0.9;   // the whole splash curls one way, as if still turning with the blade
		for (int i = 0; i < 8; i++) {
			float h = hash(float(i) + s); float g = hash(float(i) * 3.1 + s + 9.0); float j = hash(float(i) * 5.7 + s + 2.0); float an = (h - 0.5) * 0.85; vec2 e = vec2(cos(an), sin(an)); float len = 0.30 + 0.62 * g * g; float s1 = len * open; float s0 = len * smoothstep(0.04, 0.80, t);
			float u = dot(q, e); float v = q.y * e.x - q.x * e.y - bend * (0.5 + j) * u * u * 0.55 + sin(u * 26.0 + h * 40.0) * 0.006; float f = (u - s0) / max(s1 - s0, 0.001);
			if (f >= 0.0 && f <= 1.0) { float wd = (0.006 + 0.026 * j) * (0.35 + 0.65 * f + 0.30 * sin(f * 15.0 + h * 30.0) * f); wd *= f > 0.80 ? sqrt(max(1.0 - pow((f - 0.80) / 0.20, 2.0), 0.0)) : 1.0; if (abs(v) < wd) { a = 1.0; c = v < -wd * 0.25 && f > 0.45 ? lit : v > wd * 0.50 ? deep : red; } }
			// beads that broke off and fly ahead
			for (int b = 0; b < 2; b++) { float o = s1 + (0.05 + 0.07 * float(b)) * open * (0.6 + j); vec2 z = vec2((u - o) * 0.75, q.y * e.x - q.x * e.y - bend * (0.5 + j) * o * o * 0.55); float rr = (0.017 - 0.006 * float(b)) * (0.5 + j) * (1.0 - smoothstep(0.55, 1.0, t)); if (length(z) < rr) { a = 1.0; c = z.y < -rr * 0.2 ? lit : red; } }
		}
		float n = texture(grain, UV * 0.8 + s).r; if (length(q) < (0.06 + 0.20 * n) * open && n > 0.30 + t * 0.75) { a = 1.0; c = n > 0.56 ? lit : red; }
	} else {
		vec2 p = UV * 2.0 - 1.0; float s = k.x * 9.0; float age = now - k.y; float grow = 1.0 - pow(1.0 - clamp(age * 9.0, 0.0, 1.0), 3.0); float left = 1.0 - smoothstep(k.z * 0.75, k.z, age); if (left <= 0.0) discard;
		float n = texture(grain, p * 0.22 + s).r; float m = texture(grain, p * 0.7 - s).r; float d = length(p) + (n - 0.5) * 1.1 + (m - 0.5) * 0.35 - 0.46 * grow;
		for (int i = 0; i < 7; i++) { float h = hash(float(i) + s); float g = hash(float(i) * 2.3 + s + 4.0); float an = h * 6.28318; vec2 o = vec2(cos(an), sin(an)) * (0.45 + 0.42 * g) * grow; vec2 z = p - o; vec2 e = normalize(o + 0.0001); z = vec2(dot(z, e) * 0.55, z.x * e.y - z.y * e.x); d = min(d, length(z) - (0.025 + 0.055 * hash(h * 9.0)) * grow); }
		d += (1.0 - left) * 0.5; a = (1.0 - smoothstep(-0.012, 0.012, d)) * 0.93 * smoothstep(1.0, 0.94, length(p)); c = mix(vec3(0.115, 0.004, 0.020), vec3(0.27, 0.007, 0.032), smoothstep(0.03, 0.06, -d)); c = mix(c, vec3(0.42, 0.03, 0.06), smoothstep(0.60, 0.62, m) * step(0.10, -d) * (1.0 - smoothstep(0.5, 3.0, age)));
	}
	if (a <= 0.0) discard; ALBEDO = c * a; ALPHA = a;
}
