// The floor you fight on: painted grass in three tones with crisp edges, flat stones, and in the ruins a broken ring of paving.
shader_type spatial;
render_mode specular_disabled;
uniform vec3 base : source_color = vec3(0.70, 0.66, 0.20); uniform vec3 lit : source_color = vec3(0.80, 0.74, 0.20); uniform vec3 deep : source_color = vec3(0.55, 0.52, 0.12); uniform vec3 stone : source_color = vec3(0.5); uniform vec3 seam : source_color = vec3(0.3); uniform vec3 inlay : source_color = vec3(0.9, 0.6, 0.2);
uniform float cracked = 0.0; uniform float split = 0.0;   // a stone that will not hold: dark lines from the middle, wider and wider
uniform vec2 court = vec2(1.0); uniform int kind = 0; varying vec3 l;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float cut(float x) { return clamp(x / max(fwidth(x), 0.0005) + 0.5, 0.0, 1.0); }
void vertex() { l = VERTEX; }
void fragment() {
	vec2 p = l.xz; vec2 j = vec2(noise(p * 3.1), noise(p * 3.1 + 40.0)) - 0.5; vec2 q = p + j * 0.55; float px = max(fwidth(p.x) + fwidth(p.y), 0.001) * 0.6;
	float n = noise(q * vec2(0.42, 0.62)) * 0.68 + noise(q * vec2(1.3, 1.9) + 9.0) * 0.32; float m = noise(q * vec2(0.33, 0.50) + 31.0) * 0.70 + noise(q * vec2(1.7, 2.4) + 3.0) * 0.30;
	vec3 c = base; c = mix(c, mix(base, lit, 0.75), cut(n - 0.56)); c = mix(c, mix(base, deep, 0.42), cut(m - 0.60)); c = mix(c, mix(base, deep, 0.75), cut(m - 0.70)); c = mix(c, lit, cut(n - 0.70) * 0.9);
	// a few short strokes, each a leaning pair of blades
	vec2 g = p * vec2(0.95, 1.25); g.x += floor(g.y) * 0.43; vec2 id = floor(g); float k = h(id); vec2 f = fract(g) - vec2(0.25 + 0.5 * h(id + 9.0), 0.2 + 0.45 * h(id + 13.0)); float d1 = (h(id + 5.0) - 0.5) * 1.6; f.y = -f.y;
	float b = max(0.030 * (1.0 - f.y / 0.26) - abs(f.x - f.y * d1), 0.026 * (1.0 - f.y / 0.19) - abs(f.x - 0.05 - f.y * (d1 + 0.9))) * step(0.0, f.y); c = mix(c, k > 0.80 ? lit : mix(c, deep, 0.6), clamp(b / px + 0.5, 0.0, 1.0) * step(0.001, f.y) * step(0.58, k) * step(f.y, 0.26));
	vec3 s = stone * (0.92 + 0.14 * noise(p * 1.7));
	if (kind == 1) {   // rings of paving, worn away in places
		float r = length(p); float ring = floor((r - 1.6) / 1.05); float rf = fract((r - 1.6) / 1.05); float cells = floor(6.2832 * (1.6 + (ring + 0.5) * 1.05) / 1.55); float a = (atan(p.y, p.x) / 6.28318 + 0.5) * cells + ring * 0.37; float ai = floor(a); float af = fract(a); float wide = 6.28318 * r / cells;
		float e = min(min(af, 1.0 - af) * wide, min(rf, 1.0 - rf) * 1.05) + (noise(p * 4.0) - 0.5) * 0.07; float there = step(0.0, ring) * step(ring, 3.0) * step(0.36 + 0.10 * ring, h(vec2(ring * 7.0, mod(ai, cells)))); vec3 t = s * (0.90 + 0.18 * h(vec2(ai, ring))); float on = there * cut(e - 0.055);
		c = mix(c, mix(deep, seam, 0.35), there * cut(e - 0.0) * 0.8); c = mix(c, t, on); c = mix(c, min(t * 1.14, vec3(0.98)), on * (1.0 - cut(e - 0.10))); float gold = abs(ring - 1.0) < 0.5 && h(vec2(ai, 3.0)) > 0.45 ? cut(0.035 - abs(max(abs(af - 0.5) * wide, abs(rf - 0.5) * 1.05) - 0.24)) : 0.0; c = mix(c, inlay, gold * on);
		float hub = 1.25 - r; c = mix(c, mix(deep, seam, 0.35), cut(hub + 0.06) * 0.8); c = mix(c, s, cut(hub)); vec2 d = abs(p); c = mix(c, inlay, cut(0.045 - abs(d.x + d.y - 0.72)) + cut(0.045 - abs(d.x + d.y - 0.32)));
	}
	if (kind == 2) {   // the boss's court: cut stones in rings, with lines of gold let into them
		float R = court.y; vec2 e = p / court * R; float r = length(e); float an2 = atan(e.y, e.x) / 6.28318 + 0.5; float cx = max(fwidth(r), 0.001);
		float rw = R / 9.0; float ring = floor(r / rw); float rf = fract(r / rw); float cells = floor(6.28318 * (ring + 0.5) * rw / 1.75) + 1.0; float a = an2 * cells + ring * 0.37; float ai = mod(floor(a), cells); float wide = 6.28318 * r / cells; float af = fract(a);
		float ed = min(min(af, 1.0 - af) * wide, min(rf, 1.0 - rf) * rw) + (noise(p * 4.0) - 0.5) * 0.05; float tone_ = h(vec2(ai, ring)); vec3 t = mix(stone * 0.88, stone * 1.08, floor(tone_ * 3.0) * 0.5) * (0.96 + 0.08 * noise(p * 1.7)); t = mix(t, vec3(0.55, 0.40, 0.56), step(0.90, tone_) * 0.40);
		c = mix(seam, t, cut(ed - 0.045)); c = mix(c, min(t * 1.13, vec3(0.98)), cut(ed - 0.045) * (1.0 - cut(ed - 0.10)) * step(0.5, fract(af * 0.5 + 0.5)));
		// a chip out of a stone here and there
		c = mix(c, seam, cut(noise(p * 0.9 + 60.0) * noise(p * 3.7 + 12.0) - 0.68));
		float u = r / R; float gold = max(cut(0.10 - abs(u - 0.955) * R), cut(0.075 - abs(u - 0.70) * R));
		float zig = abs(fract(an2 * 18.0) - 0.5) * 2.0; gold = max(gold, cut(0.085 - abs(u - mix(0.745, 0.905, zig)) * R * 0.62)); float in_ = abs(fract(an2 * 18.0 + 0.5) - 0.5) * 2.0;
		vec2 dz = vec2((fract(an2 * 18.0) - 0.5) * 6.28318 * r / 18.0, (u - 0.775) * R); gold = max(gold, cut(0.24 - abs(dz.x) - abs(dz.y)));   // small diamonds between the teeth
		gold = max(gold, cut(0.075 - abs(u - 0.34) * R)); float sp = abs(fract(an2 * 8.0 + 0.5) - 0.5) * 6.28318 * r / 8.0; gold = max(gold, cut(0.055 - sp) * step(0.34, u) * step(u, 0.70)); vec2 d4 = abs(e); float dm = (d4.x + d4.y) / R; gold = max(gold, max(cut(0.085 - abs(dm - 0.27) * R * 0.7), cut(0.07 - abs(dm - 0.13) * R * 0.7)));
		float worn = smoothstep(0.30, 0.46, noise(p * 1.1 + 21.0)); vec3 gc = mix(inlay * 0.72, mix(inlay, vec3(1.0, 0.86, 0.55), 0.25 * step(0.6, noise(p * 2.3))), worn); c = mix(c, seam * 0.8, cut(0.0) * 0.0); c = mix(c, gc, gold);
		c = mix(c, c * vec3(0.86, 0.80, 0.98), smoothstep(0.35, 1.0, u) * 0.5);
	}
	// loose flat stones in the grass
	vec2 v = p / 2.3; vec2 vi = floor(v); vec2 vf = fract(v) - 0.5; float vh = h(vi + 3.0); vec2 o = (vec2(h(vi + 11.0), h(vi + 17.0)) - 0.5) * 0.5; vec2 z = (vf - o) * mix(vec2(1.0, 1.7), vec2(1.4, 1.2), h(vi + 23.0)); float an = atan(z.y, z.x); float edge = 0.13 + 0.13 * h(vi + 29.0) - length(z) * (0.92 + 0.10 * cos(floor(an * 1.1 + vh * 6.0) * 2.4)); float is = step(kind == 1 ? 0.82 : 0.72, vh) * (kind == 2 ? 0.0 : 1.0);
	c = mix(c, mix(deep, seam, 0.5), is * cut(edge + 0.022)); c = mix(c, s, is * cut(edge)); c = mix(c, min(s * 1.16, vec3(0.98)), is * cut(edge) * cut(-z.y * 0.6 + z.x * 0.2 - 0.02));
	if (cracked > 0.5) {
		float r = length(p); float a = atan(p.y, p.x) / 6.28318 + 0.5 + (noise(p * 1.9) - 0.5) * 0.16; float w = 6.28318 * r / 7.0; float ray = abs(fract(a * 7.0) - 0.5) * w; float loop_ = abs(r - 1.05 - (noise(p * 2.3 + 5.0) - 0.5) * 0.8); float g2 = min(ray, loop_); float wide = 0.035 + 0.15 * split;
		c = mix(c, mix(stone, base, 0.35), 0.45); c = mix(c, min(c * 1.25, vec3(1.0)), cut(wide + 0.05 - g2) * 0.7); c = mix(c, deep * 0.22, cut(wide - g2));
	}
	float rim = UV.x; if (kind != 2) c = mix(c, lit, cut(rim - 0.965 + 0.02 * j.x) * 0.55); ALBEDO = c; ROUGHNESS = 1.0;
}
void light() { float d = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += smoothstep(0.0, 0.62, d) * ATTENUATION * LIGHT_COLOR / PI; }
