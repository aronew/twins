// Fire in clean bands, like drawn anime flame: dark red, orange, gold, white. One quad each.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
uniform int mode = 0;          // 0 the ball, 1 blast, 2 scorched floor, 3 flame, 4 ring of fire, 5 muzzle
uniform float t = 0.0; uniform float seed = 0.0; uniform float tail = 0.0; uniform float hue = 0.0;   // 0 fire, 1 violet for Echo, 2 cyan for Kit's guns
uniform vec4 isle = vec4(0.0); uniform float turn = 0.0; varying vec3 w;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

vec3 pick(vec3 a, vec3 b, vec3 c) { return hue < 0.5 ? a : hue < 1.5 ? b : c; }
float n1(vec2 p) { return clamp((texture(grain, p).r - 0.5) * 1.5 + 0.5, 0.0, 1.0); }
vec3 ramp(float k) {
	vec3 c = pick(vec3(0.50, 0.03, 0.03), vec3(0.16, 0.03, 0.55), vec3(0.01, 0.10, 0.45));
	c = mix(c, pick(vec3(1.0, 0.17, 0.02), vec3(0.36, 0.16, 1.0), vec3(0.03, 0.36, 1.0)), smoothstep(0.12, 0.17, k));
	c = mix(c, pick(vec3(1.0, 0.44, 0.04), vec3(0.55, 0.36, 1.0), vec3(0.10, 0.66, 1.0)), smoothstep(0.32, 0.38, k));
	c = mix(c, pick(vec3(1.0, 0.78, 0.24), vec3(0.78, 0.66, 1.0), vec3(0.50, 0.92, 1.0)), smoothstep(0.56, 0.62, k));
	return mix(c, vec3(1.0, 0.98, 0.88), smoothstep(0.80, 0.88, k)) * (0.85 + 0.75 * smoothstep(0.2, 0.9, k));
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0); float r = length(p); vec3 c = vec3(0.0); float a = 0.0; float s = seed * 3.7;
	if (mode == 0) {
		// the flame streams toward +y, faster when thrown
		float up = smoothstep(-0.25, 0.9, p.y); float go = TIME * mix(0.9, 2.6, tail);
		float n = n1(vec2(p.x * 0.55 + s, p.y * 0.34 - go * 0.5)); float m = n1(vec2(p.x * 1.2 - s, p.y * 0.75 - go));
		vec2 q = p; q.x += (n - 0.5) * 0.55 * up; q.y *= p.y > 0.0 ? mix(0.66, 0.44, tail) : 1.0; q.x *= 1.0 + max(p.y, 0.0) * mix(0.55, 0.9, tail);
		float d = length(q) / 0.44; float k = 1.0 - d; float lick = (m - 0.5) * mix(0.35, 1.25, up);
		float an = atan(p.y, p.x); float swirl = n1(vec2(an / 6.28318 * 2.0 + TIME * 0.7 + s, r * 0.9 - TIME * 0.9));
		float h = k * 1.25 + lick * (1.0 - smoothstep(0.35, 0.9, k)) + (swirl - 0.5) * 0.42 * smoothstep(0.0, 0.3, k);
		a = smoothstep(0.0, 0.05, h); c = ramp(h) * a; float halo = exp(-r * r * 4.2) * (1.0 - smoothstep(0.7, 1.0, r)); c += ramp(0.42) * halo * 0.40; a = max(a, halo * 0.10);
	} else if (mode == 1) {
		// a cloud of fire that swells at once, cools from the edge in, and tears apart
		float R = 1.0 - pow(1.0 - min(t * 1.15, 1.0), 6.0); vec2 q = p - vec2(0.0, t * 0.12);
		float n = n1(q * 0.36 / max(R, 0.2) + s) * 0.62 + n1(q * 0.95 / max(R, 0.2) - s + vec2(0.0, -t * 0.35)) * 0.38;
		float edge = R * (0.50 + 0.46 * n) - r; float body = clamp(edge / (R * 0.42), 0.0, 1.0);
		float h = body * 1.15 + (n - 0.5) * 1.1 + 0.35 - t * 1.75; float hole = smoothstep(0.30, 1.0, t) * 1.05;
		a = smoothstep(0.0, 0.02, edge) * smoothstep(hole - 0.02, hole + 0.02, n * 0.8 + body * 0.25 + 0.02);
		vec3 smoke = pick(vec3(0.10, 0.045, 0.075), vec3(0.05, 0.035, 0.12), vec3(0.04, 0.05, 0.10)) * (0.7 + 0.9 * n);
		c = mix(smoke, ramp(h), smoothstep(-0.02, 0.05, h)); a *= mix(0.80, 1.0, smoothstep(-0.02, 0.05, h)); c *= a;
	} else if (mode == 2) {
		vec2 q = (w.xz - isle.xy) / max(isle.zw, 0.01); float io = mod(atan(q.y, q.x) - turn + 0.3927, 0.7854) - 0.3927; if (isle.z > 0.0 && length(q) * cos(io) > 0.915) discard;
		float n = n1(p * 0.42 + s); float m = n1(p * 1.3 - s + vec2(TIME * 0.05, 0.0)); float in_ = (1.0 - smoothstep(0.45, 0.90, r + (n - 0.5) * 0.6)) * (1.0 - smoothstep(0.80, 0.97, r));
		float vein = 1.0 - smoothstep(0.0, 0.09, abs(m - 0.5)); float hot = clamp(1.15 - t * 1.25, 0.0, 1.0);
		a = in_ * 0.80 * (1.0 - smoothstep(0.75, 1.0, t)); c = vec3(0.03, 0.015, 0.03) * a + ramp(0.30 + 0.5 * hot * n) * vein * in_ * hot * hot * 1.1;
	} else if (mode == 3) {
		// one tongue of flame, rooted at the bottom
		float y = UV.y; float h = 1.0 - y; float life = smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.60, 1.0, t));
		float n = n1(vec2(p.x * 0.30 + s, h * 0.42 - TIME * 1.25 + s)); float m = n1(vec2(p.x * 0.8 - s, h * 0.9 - TIME * 2.1));
		float x = p.x + (n - 0.5) * 1.1 * h; float wide = 0.62 * pow(max(1.0 - h / max(life, 0.02), 0.0), 0.75) * smoothstep(0.0, 0.14, h + 0.06);
		float k = 1.0 - abs(x) / max(wide, 0.001) + (m - 0.5) * 0.8 * smoothstep(0.1, 0.6, h); if (wide < 0.01) discard;
		a = smoothstep(0.0, 0.08, k); c = ramp(k * 0.95 * (1.0 - h * 0.55)) * a;
	} else if (mode == 5) {
		// a jet from the left edge with two side petals, gone in a few frames
		float x = UV.x; float y = p.y; float n = n1(vec2(x * 0.45 + s, y * 0.5 - s)); float near = smoothstep(t * 0.70 - 0.05, t * 0.70 + 0.02, x);
		float wide = (0.52 * pow(max(1.0 - x / 0.62, 0.0), 0.8) * smoothstep(0.0, 0.16, x) + 0.17 * pow(max(1.0 - x, 0.0), 0.9)) * (0.55 + 0.9 * n) * (1.0 - t * 0.45); float k = 1.0 - abs(y) / max(wide, 0.001);
		for (int i = 0; i < 4; i++) { float e = (i < 2 ? 0.62 : 1.25) * (mod(float(i), 2.0) < 0.5 ? 1.0 : -1.0); float l = i < 2 ? 0.80 : 0.62; vec2 v = vec2(x * 1.9, y); vec2 q = vec2(v.x * cos(e) + v.y * sin(e), v.y * cos(e) - v.x * sin(e)); if (q.x > 0.0 && q.x < l) k = max(k, 1.0 - abs(q.y) / max(0.15 * pow(1.0 - q.x / l, 0.9) * smoothstep(0.0, 0.12, q.x) * (1.0 - t * 0.7), 0.001)); }
		k = min(k, 1.0); a = smoothstep(0.0, 0.10, k) * near; c = ramp(k * 1.05 + 0.12) * a;
	} else {
		float R = (1.0 - pow(1.0 - t, 3.0)) * 0.90; float an = atan(p.y, p.x) / 6.28318; float n = n1(vec2(an * 3.0 + s, r * 0.5 - t * 0.7)); float m = n1(vec2(an * 7.0 - s, r * 1.1 - t * 1.4));
		float wd = 0.30 * (1.0 - t) + 0.03; float x = (R - r) / wd; float k = x > 0.0 ? 1.0 - x : 1.0 + x * 6.0; k += (n * 0.6 + m * 0.4 - 0.62) * 1.3 - t * 0.55; a = smoothstep(0.0, 0.06, k) * (1.0 - smoothstep(0.92, 1.0, r)); c = ramp(k) * a;
	}
	ALBEDO = c * 1.12; ALPHA = clamp(a, 0.0, 1.0);
}
