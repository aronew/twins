// Flat effects on one quad. Light is added on top of a little darkening, so it stays bright on any floor.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
uniform int mode = 0;          // 1 cut, 2 shockwave, 3 flare, 4 warning circle, 5 warning lane, 6 soft shadow, 7 dash streak, 8 cracks, 9 wire, 10 a cut in the stone, 11 an aim line, 12 a bubble, 13 a thread with beads running along it, 14 a ring running across the floor, 15 lightning, 16 a bar of light
uniform float t = 0.0; uniform vec4 tint : source_color = vec4(0.2, 0.8, 1.0, 1.0); uniform float seed = 0.0; uniform float power = 1.0;
uniform vec4 ring = vec4(0.0); uniform vec4 isle = vec4(0.0); uniform float turn = 0.0; uniform vec4 isles[6]; uniform float turns[6]; uniform int lands = 0; varying vec3 w;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); vec3 c = tint.rgb; float k = 0.0; float cover = 0.6;
	if (mode == 1) {
		float open = clamp(t * 14.0, 0.0, 1.0); if (UV.x > open) discard;
		float wd = pow(sin(3.14159 * clamp(UV.x / max(open, 0.01), 0.0, 1.0)), 0.7) * (1.0 - smoothstep(0.10, 1.0, t)); float d = abs(p.y) / max(wd, 0.0001);
		k = (1.0 - smoothstep(0.10, 0.24, d)) * 1.5 + exp(-d * 3.4) * 0.75 * wd; if (wd < 0.004) discard;
	} else if (mode == 2) {
		float e = 1.0 - pow(1.0 - t, 4.0); float x = r - e * 0.94; float g = texture(grain, vec2(atan(p.y, p.x) / 6.28318 * 2.0 + seed, 0.3)).r;
		k = exp(-abs(x) * mix(26.0, 60.0, t)) * 1.3 + smoothstep(-0.42 * (1.0 - t), 0.0, x) * step(x, 0.0) * 0.42 * g; k *= pow(1.0 - t, 1.5); if (r > 1.0) discard;
	} else if (mode == 3) {
		float f = 1.0 - t; vec2 q = vec2(p.x * cos(seed) - p.y * sin(seed), p.x * sin(seed) + p.y * cos(seed));
		k = exp(-r * r * 26.0) * 1.7 + exp(-abs(q.y) * 46.0) * exp(-abs(q.x) * 3.0) * 1.4 + exp(-abs(q.x) * 60.0) * exp(-abs(q.y) * 6.0) * 0.8; k *= f * f * (1.0 - smoothstep(0.75, 1.0, r)); cover = 0.25;
	} else if (mode == 4 || mode == 5) {
		float edge = mode == 4 ? 1.0 - r : min(1.0 - abs(p.x), (1.0 - abs(p.y)) * 3.0); float fill = mode == 4 ? r : 1.0 - UV.y;
		if (edge < 0.0) discard;
		// dark first, so the pink shows on any ground, the red one too; then a crisp fill that grows to the edge; then a white line round it
		float ex = max(fwidth(edge), 0.0005); float fx = max(fwidth(fill), 0.0005); float grown = clamp((t - fill) / fx + 0.5, 0.0, 1.0); float front = grown * clamp((fill - t + 0.05) / fx + 0.5, 0.0, 1.0); float a = mix(0.42, 0.72, grown); vec3 q = mix(vec3(0.10, 0.01, 0.12), c, mix(0.10, 0.92, grown)); q = mix(q, vec3(1.0, 0.80, 0.86), front); a = mix(a, 0.95, front);
		float wide = 0.11 / max(length(MODEL_MATRIX[0].xyz), 0.1); float line = clamp((wide - edge) / ex + 0.5, 0.0, 1.0); q = mix(q, vec3(1.0), line); a = mix(a, 1.0, line); float rim = clamp((wide * 0.38 - edge) / ex + 0.5, 0.0, 1.0); q = mix(q, vec3(0.10, 0.01, 0.12), rim); ALBEDO = q * a; ALPHA = a; k = -1.0;
	} else if (mode == 6) { ALBEDO = tint.rgb * tint.a * (1.0 - smoothstep(0.45, 1.0, r)); ALPHA = tint.a * (1.0 - smoothstep(0.45, 1.0, r)); k = -1.0; }
	else if (mode == 7) {
		float g = texture(grain, vec2(UV.x * 0.35 - t * 0.4 + seed, UV.y * 1.6)).r; float wd = pow(UV.x, 0.5); float d = abs(p.y) / max(wd, 0.001); if (d > 1.0) discard;
		k = smoothstep(0.35 + t * 0.5, 0.75 + t * 0.4, g + UV.x * 0.35) * (1.0 - d * d) * UV.x * (1.0 - t) * 0.8 + (1.0 - smoothstep(0.0, 0.16, d)) * UV.x * (1.0 - t) * 0.5; cover = 0.3;
	} else if (mode == 8) {
		vec2 q = (w.xz - isle.xy) / max(isle.zw, 0.01); float io = mod(atan(q.y, q.x) - turn + 0.3927, 0.7854) - 0.3927; if (isle.z > 0.0 && length(q) * cos(io) > 0.915) discard;   // cracks stay on the island
		float a = atan(p.y, p.x); float n = texture(grain, p * 0.35 + seed).r; float jag = a * 9.0 / 6.28318 + (n - 0.5) * 1.5 + seed; float ray = abs(fract(jag) - 0.5) * 2.0;
		float reach = 0.55 + 0.45 * fract(sin(floor(jag) * 12.9 + seed) * 43758.5); float wd = 0.16 * (1.0 - r / reach); if (r > reach) discard;
		float line = 1.0 - smoothstep(wd * 0.5, wd, (1.0 - ray)); float dark = line * (1.0 - smoothstep(0.6, 1.0, t)); float heat = line * (1.0 - smoothstep(0.0, 0.4, t));
		ALBEDO = c * heat * 1.6 + vec3(0.01, 0.01, 0.03) * dark; ALPHA = max(dark * 0.8, heat); k = -1.0;
	} else if (mode == 10) {
		vec2 q = (w.xz - isle.xy) / max(isle.zw, 0.01); float io = mod(atan(q.y, q.x) - turn + 0.3927, 0.7854) - 0.3927; if (isle.z > 0.0 && length(q) * cos(io) > 0.915) discard;
		float n = texture(grain, vec2(UV.x * 0.9 + seed, 0.4)).r; float wd = pow(max(1.0 - p.x * p.x, 0.0), 0.6) * (0.16 + 0.34 * n); float d = abs(p.y + (n - 0.5) * 0.25); if (d > wd * 2.4) discard;
		float dark = (1.0 - smoothstep(wd * 0.85, wd, d)) * (1.0 - smoothstep(0.70, 1.0, t)); float hot = 1.0 - smoothstep(0.0, 0.32, t); float core = 1.0 - smoothstep(wd * 0.35, wd * 0.75, d);
		ALBEDO = mix(c, vec3(1.0), core * hot) * (core * 1.5 + exp(-d * 9.0) * 0.35) * hot + vec3(0.012, 0.012, 0.03) * dark; ALPHA = max(dark * 0.88, core * hot); k = -1.0;
	} else if (mode == 11) {   // dashes that run at you while it follows, a solid bar once it has stopped
		float d = abs(p.y); float held = step(0.62, t); float wd = mix(0.34, mix(0.46, 0.80, smoothstep(0.62, 1.0, t)), held); float px = max(fwidth(d), 0.001); float dash = step(0.42, fract(UV.x * power * 0.9 - TIME * 2.6));
		float on = clamp((wd - d) / px + 0.5, 0.0, 1.0) * max(dash, held); float rim = clamp((wd + 0.18 - d) / px + 0.5, 0.0, 1.0) * max(dash, held); float core = clamp((wd * 0.42 - d) / px + 0.5, 0.0, 1.0) * held;
		ALBEDO = mix(vec3(0.10, 0.01, 0.08), mix(c, vec3(1.0), core), on); ALPHA = rim * mix(0.80, 1.0, held); ALBEDO *= ALPHA; k = -1.0;
	} else if (mode == 12) {
		float px = fwidth(r); float line = clamp((0.036 - abs(r - 0.92)) / px + 0.5, 0.0, 1.0); float rim = clamp((0.066 - abs(r - 0.92)) / px + 0.5, 0.0, 1.0); if (r > 1.0) discard;
		float a = atan(-p.y, p.x); float shine = step(abs(r - 0.70), 0.045) * step(1.9, a) * step(a, 2.6); float turnin = step(0.5, fract(a * 9.0 / 6.28318 + TIME * 0.35)); float inside = step(r, 0.90) * (0.03 + 0.20 * smoothstep(0.62, 0.9, r));
		ALBEDO = mix(mix(vec3(0.16, 0.05, 0.02), c * 0.9, max(1.0 - rim, 0.0)), mix(c, vec3(1.0), mix(0.55, 0.05, turnin) + 0.9 * clamp(power - 1.0, 0.0, 1.0)), max(line, shine)); ALPHA = clamp(max(max(line, rim * 0.75), max(inside * min(power, 1.6), shine * 0.8)), 0.0, 1.0); ALBEDO *= ALPHA; k = -1.0;
	} else if (mode == 13) {
		float d = abs(p.y); float px = max(fwidth(d), 0.001); float run = fract(UV.x * power * 0.8 + TIME * 1.6); float bead = 1.0 - smoothstep(0.0, 0.22, abs(run - 0.5)); float wd = 0.26 + 0.40 * bead;
		float on = clamp((wd - d) / px + 0.5, 0.0, 1.0); float rim = clamp((wd + 0.22 - d) / px + 0.5, 0.0, 1.0); float core = clamp((wd * 0.45 - d) / px + 0.5, 0.0, 1.0); ALBEDO = mix(vec3(0.16, 0.05, 0.02), mix(c, vec3(1.0), core * (0.35 + 0.65 * bead)), on) * rim; ALPHA = rim; k = -1.0;
	} else if (mode == 14) {   // ring: where its middle is, and how far out it has come. Always as thick, however far
		vec2 q = (w.xz - isle.xy) / max(isle.zw, 0.01); float io = mod(atan(q.y, q.x) - turn + 0.3927, 0.7854) - 0.3927; if (isle.z > 0.0 && length(q) * (turn > 5.0 ? 1.0 : cos(io)) > (turn > 5.0 ? 0.992 : 0.95)) discard;
		if (lands > 0) { bool on = false; for (int i = 0; i < lands; i++) { vec2 l = (w.xz - isles[i].xy) / max(isles[i].zw, 0.01); float o = mod(atan(l.y, l.x) - turns[i] + 0.3927, 0.7854) - 0.3927; on = on || length(l) * cos(o) < 0.95; } if (!on) discard; }
		vec2 v = w.xz - ring.xy; float a = atan(v.y, v.x) / 6.28318; float n = texture(grain, vec2(a * 6.0 + seed, TIME * 0.35)).r; float d = length(v) - ring.z + (n - 0.5) * 0.34; float px = max(fwidth(d), 0.001); float ad = abs(d);
		float band = clamp((0.34 - ad) / px + 0.5, 0.0, 1.0); float rim = clamp((0.50 - ad) / px + 0.5, 0.0, 1.0); float core = clamp((0.13 - ad) / px + 0.5, 0.0, 1.0); float wake = step(d, 0.0) * smoothstep(-2.3, -0.3, d) * step(0.42, n + smoothstep(-2.3, -0.3, d) * 0.35);
		vec3 q3 = mix(mix(vec3(0.10, 0.01, 0.12), c, band), vec3(1.0), core); ALPHA = max(rim, wake * 0.50); ALBEDO = mix(c * 0.75, q3, rim) * ALPHA; k = -1.0;
	} else if (mode == 15) {   // power: how strong. Weak, it is only a thin line that says where it will be
		float beat = floor(TIME * 15.0); float hit = 0.0; float edge = 0.0; float white = 0.0; float pin = sin(3.14159 * UV.x);
		for (int i = 0; i < 3; i++) {
			float s = seed + float(i) * 7.3 + beat * 1.7; float x = UV.x * (5.0 + float(i) * 2.0); float a0 = fract(sin(floor(x) * 12.9898 + s) * 43758.5453) - 0.5; float a1 = fract(sin((floor(x) + 1.0) * 12.9898 + s) * 43758.5453) - 0.5;
			float y = mix(a0, a1, fract(x)) * (i == 0 ? 0.85 : 1.55) * min(pin * 2.2, 1.0); float d = abs(p.y - y); float wd = (i == 0 ? 0.17 : 0.07) * mix(0.35, 1.0, power); float px = max(fwidth(p.y), 0.001);
			hit = max(hit, clamp((wd - d) / px + 0.5, 0.0, 1.0)); edge = max(edge, clamp((wd + 0.10 * power - d) / px + 0.5, 0.0, 1.0)); white = max(white, i == 0 ? clamp((wd * 0.5 - d) / px + 0.5, 0.0, 1.0) : 0.0);
		}
		float glow = exp(-abs(p.y) * 3.2) * 0.35 * power * pin; ALPHA = max(edge * mix(0.55, 1.0, power), glow * 0.4); ALBEDO = mix(mix(vec3(0.10, 0.01, 0.12), c, hit), vec3(1.0), white * power) * edge * mix(0.55, 1.0, power) + c * glow * (1.0 - edge); k = -1.0;
	} else if (mode == 16) {   // power: how strong. Weak, it is only a line that says where it will be. ring.x: how long it is
		float d = abs(p.y); float px = max(fwidth(p.y), 0.001); float on = smoothstep(0.30, 0.85, power); float wd = mix(0.09, 0.62 + 0.012 * sin(TIME * 34.0 + UV.x * ring.x * 1.4), on); float run = texture(grain, vec2(UV.x * ring.x * 0.045 - TIME * 1.6 + seed, p.y * 0.22 + 0.5)).r;
		float body = clamp((wd - d) / px + 0.5, 0.0, 1.0); float rim = clamp((wd + 0.10 - d) / px + 0.5, 0.0, 1.0); float core = clamp((wd * (0.52 + 0.10 * step(0.5, run)) - d) / px + 0.5, 0.0, 1.0); vec3 q = mix(c, vec3(1.0, 0.84, 0.46), clamp((wd * 0.70 - d) / px + 0.5, 0.0, 1.0) * on); q = mix(q, vec3(1.0, 1.0, 0.96), core);
		float dash = mix(step(0.35, fract(UV.x * ring.x * 0.55 - TIME * 2.0)), 1.0, on); float glow = exp(-max(d - wd, 0.0) * 5.0) * 0.40 * on * (1.0 - smoothstep(0.82, 1.0, d)); float a = rim * mix(0.75, 1.0, on) * dash; ALPHA = max(a, glow * 0.45); ALBEDO = mix(vec3(0.16, 0.01, 0.14), q, body) * a + c * glow * (1.0 - rim); k = -1.0;
	} else { float d = abs(p.y); k = (1.0 - smoothstep(0.10, 0.22, d)) * 1.5 + exp(-d * 5.0) * 0.7 * (0.7 + 0.5 * texture(grain, vec2(UV.x * 2.0 - TIME * 3.0, 0.2)).r); }
	if (k >= 0.0) { k *= power; ALBEDO = mix(c, vec3(1.0), smoothstep(0.75, 1.35, k)) * k; ALPHA = clamp(k * cover, 0.0, 1.0); }
}
