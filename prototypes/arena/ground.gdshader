// The floor you fight on: soft paint under the grass, soil where it is worn away, flat stones, and in the ruins a broken ring of paving.
shader_type spatial;
render_mode specular_disabled;
#include "floor.gdshaderinc"
uniform vec3 stone : source_color = vec3(0.5); uniform vec3 seam : source_color = vec3(0.3); uniform vec3 inlay : source_color = vec3(0.9, 0.6, 0.2);
uniform sampler2D paint : filter_linear_mipmap, repeat_enable; uniform float cracked = 0.0; uniform float split = 0.0;   // a stone that will not hold: dark lines from the middle, wider and wider
uniform vec3 water1 : source_color = vec3(0.04, 0.20, 0.34); uniform vec3 water2 : source_color = vec3(0.07, 0.32, 0.44); uniform vec3 water3 : source_color = vec3(0.45, 0.80, 0.86); uniform vec3 who = vec3(0.0, -99.0, 0.0); uniform vec3 who2 = vec3(0.0, -99.0, 0.0);   // the stream: deep, shallow, light on it; and who is wading in it (measured from the middle of the island)
uniform vec2 court = vec2(1.0); uniform vec3 wet[7]; uniform float hot = 0.0; varying vec3 l; varying flat vec3 eye;
uniform vec3 lamps[6]; uniform vec4 glints[8];   // what a wet floor mirrors, besides the sky: lanterns; and what moves and shines (the first is big), with how much
float cut(float x) { return clamp(x / max(fwidth(x), 0.0005) + 0.5, 0.0, 1.0); }
void vertex() { l = VERTEX; eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }
void fragment() {
	vec3 shine = vec3(0.0);
	bool wild = kind < 2 || kind == 8; vec2 p = l.xz; vec2 j = vec2(noise(p * 3.1), noise(p * 3.1 + 40.0)) - 0.5; float px = max(fwidth(p.x) + fwidth(p.y), 0.001) * 0.6; vec3 t0 = turf(p);
	// under the grass it is dark, with the feet of the blades; where it is worn away you see soil, brushed on in long soft strokes
	float fine = noise(p * vec2(9.0, 3.2)) * 0.6 + noise(p * vec2(21.0, 6.0) + 8.0) * 0.4; vec3 c = t0 * (0.74 + 0.22 * fine); float bald = worn(p); float brush = noise(p * vec2(1.1, 3.6) + 12.0) * 0.6 + noise(p * vec2(2.9, 8.5) + 31.0) * 0.4;
	c = mix(c, mix(mix(soil, t0, 0.35) * (0.86 + 0.26 * brush), t0 * 0.9, (1.0 - bald) * 0.6), smoothstep(0.05, 0.75, bald));
	float grit = h(floor(p * 7.0)); vec2 gp = fract(p * 7.0) - 0.5; c = mix(c, soil * (grit > 0.97 ? 0.62 : 1.35), step(0.95, grit) * step(length(gp * vec2(1.0, 1.5)), 0.24) * step(0.5, bald) * 0.7);
	float wear = noise(p * 2.7 + 3.0) * 0.6 + noise(p * 7.5) * 0.4; vec3 s = stone * (0.80 + 0.34 * wear); s *= 0.90 + 0.20 * smoothstep(0.40, 0.60, noise(p * vec2(1.3, 4.1) + 70.0));   // worn
	if (kind == 1) {   // rings of paving, worn away in places
		vec2 id; vec3 on; float e = paving(p, id, on); vec3 t = s * (0.80 + 0.26 * h(id)); t = mix(t, t0, 0.16 + 0.22 * step(0.72, h(id + 5.0))); c = mix(c, t0 * 0.48, cut(e + 0.10) * 0.8); c = mix(c, t, cut(e)); c = mix(c, min(t * 1.20, vec3(0.98)), cut(e) * (1.0 - cut(e - 0.05)) * step(on.y, 0.5));
		float gold = abs(id.y - 1.0) < 0.5 && h(vec2(id.x, 3.0)) > 0.45 ? cut(0.030 - abs(max(abs(on.x - 0.5) * on.z, abs(on.y - 0.5) * 1.05) - 0.24)) : 0.0; vec2 d = abs(p); gold = max(gold, max(cut(0.045 - abs(d.x + d.y - 0.72)), cut(0.045 - abs(d.x + d.y - 0.32)))); c = mix(c, inlay * (0.62 + 0.5 * wear), gold * smoothstep(0.30, 0.46, wear) * cut(e));
	}
	if (kind == 2) {   // the court that held Tempest: big dark slabs in rings, worn lines of old gold in them, the spiral it wears in the middle, and three scratches from where it was dragged out
		float R = court.y; vec2 e = p / court * R; float r = length(e); float u = r / R; float an2 = atan(e.y, e.x) / 6.28318 + 0.5; vec4 pt = texture(paint, p * 0.17);
		float rw = R / 6.0; float ring = floor(r / rw); float rf = fract(r / rw); float cells = floor(6.28318 * (ring + 0.5) * rw / 2.9) + 1.0; float a = an2 * cells + ring * 0.37; float ai = mod(floor(a), cells); float wide = 6.28318 * r / cells; float af = fract(a); vec2 id = vec2(ai, ring); float k = h(id + 4.0);
		float ed = min(min(af, 1.0 - af) * wide, min(rf, 1.0 - rf) * rw) + (noise(p * 2.6) - 0.5) * 0.10 - 0.05 * h(id + 9.0); vec3 t = stone * mix(0.80, 1.12, smoothstep(0.10, 0.90, pt.g * 0.55 + k * 0.45)); t = mix(t, t * vec3(0.90, 0.92, 1.16), step(0.6, h(id + 2.0))); t = mix(t, seam, pt.r * 0.34); t *= 0.93 + 0.12 * smoothstep(0.42, 0.58, noise(p * vec2(1.1, 3.8) + 70.0));
		float moss = smoothstep(0.0, 0.25, (pt.b - 0.70) + 0.34 * smoothstep(0.22, 0.0, ed) + 0.55 * smoothstep(0.72, 1.0, u)); t = mix(t, mix(deep, lit, pt.g), moss * 0.62);
		c = mix(seam, t, cut(ed - 0.040)); c = mix(c, t * 1.26, cut(ed - 0.040) * (1.0 - cut(ed - 0.095)) * step(0.5, fract(af * 0.5 + 0.5)) * (1.0 - moss) * 0.7); c = mix(c, seam, cut(noise(p * 1.7 + 60.0) * noise(p * 4.9 + 12.0) - 0.74) * 0.8);
		// the lines: two rings, a zigzag between them where it is not worn off, and the square spiral
		float rub = noise(p * 0.55 + 21.0) * 0.7 + noise(p * 2.3 + 5.0) * 0.3; float gold = max(cut(0.075 - abs(u - 0.945) * R), cut(0.055 - abs(u - 0.735) * R)); float zig = abs(fract(an2 * 14.0) - 0.5) * 2.0; gold = max(gold, cut(0.060 - abs(u - mix(0.775, 0.905, zig)) * R * 0.62)); gold *= smoothstep(0.36, 0.50, rub);
		vec2 q = vec2(p.x + p.y, p.y - p.x) * 0.70711; float m = max(abs(q.x), abs(q.y)); float turn_ = atan(q.y, q.x) / 6.28318 + 0.5; float sp = abs(fract(m / 0.95 - turn_ + 0.5) - 0.5) * 0.95; float mid_ = cut(0.075 - sp) * step(0.45, m) * step(m, 3.1 + 0.95 * (turn_ - 1.0)); mid_ = max(mid_, cut(0.060 - abs(r - 4.55))); gold = max(gold, mid_ * smoothstep(0.26, 0.40, rub));
		c = mix(c, inlay * (0.62 + 0.42 * pt.g), gold * 0.62);
		// the scratches: from the steps into the middle, a little bent, deep at first and then only a line. Fresh stone at one side of each
		float way = p.y + 14.6; if (way > -0.2 && way < 13.0) { float bend = 1.2 * sin(way * 0.24) - 0.4 + 0.10 * noise(vec2(way * 1.4, 2.0)); for (int i = 0; i < 3; i++) { float fi = float(i); float x = p.x - bend - (fi - 1.0) * (0.95 + 0.05 * way); float w = (0.17 - 0.012 * abs(way - 5.0)) * smoothstep(0.0, 1.2, way - fi * 0.4) * smoothstep(12.6 - fi * 1.5, 8.0 - fi, way) * (0.75 + 0.5 * noise(vec2(way * 2.6, fi * 7.0))); c = mix(c, t * 1.75 + 0.02, cut(w * 1.55 - abs(x + 0.06)) * step(0.02, w) * 0.75); c = mix(c, seam * 0.55, cut(w - abs(x)) * step(0.02, w)); } }
		c = mix(c, c * vec3(0.76, 0.70, 0.94), smoothstep(0.45, 1.0, u) * 0.6);
	}
	if (kind == 5) {   // Vesper's court: dark slate, wet from the storm, with an old compass let into it and water standing here and there
		vec2 e = p / court * court.y; float r = length(e); vec2 q = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * p; float row = floor(q.y / 1.55); float ry = fract(q.y / 1.55); float w = 2.0 + 0.9 * h(vec2(row, 4.0)); float qx = q.x / w + h(vec2(row, 9.0)); float cell = floor(qx); float rx = fract(qx);
		float half_ = h(vec2(cell, row)); if (half_ > 0.62) { cell += step(0.5, rx) * 0.5; rx = fract(rx * 2.0); w *= 0.5; } float ed = min(min(rx, 1.0 - rx) * w, min(ry, 1.0 - ry) * 1.55) + (noise(p * 3.3) - 0.5) * 0.06; float k = h(vec2(cell * 2.0, row + 3.0));
		vec3 t = stone * (0.84 + 0.13 * floor(k * 3.0)) * (0.90 + 0.18 * noise(p * vec2(1.1, 3.0))); t = mix(t, stone * vec3(1.18, 0.96, 1.22), step(0.84, k) * 0.55); c = mix(seam, t, cut(ed - 0.035)); c = mix(c, t * 1.28, cut(ed - 0.035) * (1.0 - cut(ed - 0.085)) * step(0.5, ry) * 0.75);
		c = mix(c, seam, cut(noise(p * 0.8 + 60.0) * noise(p * 3.9 + 12.0) - 0.70));
		float a = atan(e.y, e.x) / 6.28318 + 0.5; float g = max(max(cut(0.07 - abs(r - 1.2)), cut(0.10 - abs(r - 3.6))), max(cut(0.05 - abs(r - 4.05)), cut(0.10 - abs(r - court.y * 0.90)))); float s8 = abs(fract(a * 8.0 + 0.5) - 0.5) * 6.28318 * r / 8.0; g = max(g, cut(0.06 - s8) * step(1.2, r) * step(r, 4.7)); float s4 = abs(fract(a * 4.0 + 0.5) - 0.5) * 6.28318 * r / 4.0; g = max(g, cut((5.6 - r) * 0.13 - s4) * step(1.2, r));
		c = mix(c, inlay * (0.66 + 0.24 * noise(p * vec2(1.6, 4.0))), g * smoothstep(0.30, 0.54, noise(p * 0.9 + 21.0)) * 0.42);
		// wet: everything bright stands in it a second time, upside down, long and broken. Where water lies it is a mirror
		vec4 pt = texture(paint, p * 0.15); c = mix(c, c * mix(0.78, 1.16, pt.g), 0.8); float joint = cut(ed - 0.035); float film = smoothstep(0.44, 0.62, noise(vec2(p.x * 0.60, p.y * 0.20) + 5.0) * 0.70 + noise(vec2(p.x * 2.2, p.y * 0.55)) * 0.30); float pool = 0.0; float rim_ = 0.0; float ring = 0.0;
		for (int i = 0; i < 7; i++) {
			vec2 d = p - wet[i].xy; if (dot(d, d) > 14.0) continue; float fi_ = float(i); float edge = wet[i].z * 0.88 - length(d * vec2(0.78, 1.25)) + (noise(p * 0.9 + fi_ * 3.0) - 0.5) * 2.1 + (noise(p * 2.4) - 0.5) * 0.4; if (edge < -0.3) continue;
			float in_ = cut(edge); pool = max(pool, in_); rim_ = max(rim_, in_ * (1.0 - cut(edge - 0.05)) * step(0.48, noise(p * 1.7 + 9.0))); c = mix(c, c * 0.80, cut(edge + 0.12)); float t0_ = fract(TIME * 0.45 + h(vec2(fi_, 2.0))); float rr = length(d - vec2(sin(fi_ * 9.0), cos(fi_ * 5.0)) * 0.4); ring = max(ring, in_ * cut(0.03 - abs(rr - t0_ * 1.2)) * (1.0 - t0_));
		}
		c = mix(c, c * mix(0.62, 0.50, 1.0 - joint), pool * 0.85); vec3 to = normalize(vec3(p.x, 0.0, p.y) - eye); vec2 over = p + to.xz / max(-to.y, 0.05) * 26.0; float drift = noise(over * 0.085 + vec2(TIME * 0.02, 0.0)) * 0.7 + noise(over * 0.26 + 7.0) * 0.3;   // the sky, high above: it slides as you walk
		vec3 above = mix(vec3(0.16, 0.22, 0.62), vec3(0.44, 0.38, 0.86), smoothstep(0.36, 0.52, drift)); above = mix(above, vec3(0.86, 0.64, 0.92), smoothstep(0.560, 0.585, drift) * 0.70); shine = above * (pool * 0.50 + film * joint * 0.10); vec2 wave = (vec2(noise(p * vec2(1.6, 4.5) + TIME * 0.35), noise(p * vec2(1.8, 5.5) + 30.0 - TIME * 0.30)) - 0.5) * mix(0.70, 0.40, pool); float take = mix(0.55 + 0.45 * film, 1.25, pool) * mix(0.40, 1.0, max(joint, pool));
		for (int i = 0; i < 14; i++) {   // where the mirror picture of a light lies on the floor: on the line from you to its double below
			vec4 g_ = i < 6 ? vec4(lamps[i], 1.0) : glints[i - 6]; if (g_.w < 0.01) continue; vec2 on = eye.xz + (g_.xz - eye.xz) * (eye.y / (eye.y + g_.y)); vec2 d = p - on + wave; vec2 way_ = normalize(on - eye.xz); float al = dot(d, way_); float ac = dot(d, vec2(-way_.y, way_.x)); bool big = i == 6; vec2 wide_ = big ? vec2(3.0, 2.2) : i < 6 ? vec2(0.55, 3.4) : vec2(0.50, 1.5); vec2 u = vec2(ac, al) / wide_; float far_ = dot(u, u); if (far_ > 9.0) continue;
			float m_ = exp(-far_ * 1.5); m_ = m_ * 0.45 + 0.55 * smoothstep(0.42, 0.52, m_ + 0.10 * (noise(vec2(p.x * 1.2, p.y * 7.0) + float(i)) - 0.5)); vec3 hue = i < 6 ? vec3(1.0, 0.60, 0.26) : big ? mix(vec3(0.16, 0.34, 0.62), vec3(1.0, 0.72, 0.24), smoothstep(0.30, 0.0, length(u - vec2(0.0, -0.35)))) : vec3(0.48, 0.30, 0.95); shine += hue * m_ * take * g_.w * (big ? 0.95 : 0.80);
		}
		shine += vec3(0.50, 0.78, 0.92) * (rim_ * 0.50 + ring * 0.32);
		c = mix(c, c * vec3(0.70, 0.64, 0.86), smoothstep(court.y * 0.72, court.y, r) * 0.55);
	}
	if (kind == 6) {   // Aurelion's floor: great pale slabs, six seams of violet crystal, a golden star in the middle and arcs of teal. split: how much light stands in the seams. hot: this section is about to be struck
		float r = length(p); vec4 pt = texture(paint, p * 0.15); vec2 g0 = p / 3.6 + vec2(3.3, 1.7); vec2 gi = floor(g0); vec2 gf = g0 - gi; float d1 = 9.0; float d2 = 9.0; vec2 id = gi; for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); vec2 q = o + 0.18 + 0.64 * vec2(h(gi + o), h(gi + o + 37.0)) - gf; float d = dot(q, q); if (d < d1) { d2 = d1; d1 = d; id = gi + o; } else if (d < d2) { d2 = d; } } }
		float ed = (sqrt(d2) - sqrt(d1)) * 1.80 + (noise(p * 3.4) - 0.5) * 0.05; float k = h(id + 5.0); vec3 t = stone * mix(0.80, 1.14, smoothstep(0.1, 0.9, pt.g * 0.6 + k * 0.4)); t = mix(t, seam, pt.r * 0.28); t = mix(t, stone * vec3(0.96, 0.90, 1.12), step(0.62, h(id + 9.0)) * 0.6); t *= 0.95 + 0.08 * smoothstep(0.42, 0.58, noise(p * vec2(1.1, 3.8) + 70.0));
		c = mix(seam, t, cut(ed - 0.030)); c = mix(c, t * 1.22, cut(ed - 0.030) * (1.0 - cut(ed - 0.080)) * 0.55);
		vec2 e = p / court * court.y; float er = length(e) / court.y; float a = atan(e.y, e.x) / 6.28318 + 0.5; float cy = 0.0;   // arcs of teal, broken off here and there
		cy = max(cy, cut(0.055 - abs(er - 0.80) * court.y) * step(0.36, fract(a * 6.0 + 0.32))); cy = max(cy, cut(0.030 - abs(er - 0.835) * court.y) * step(0.62, fract(a * 6.0 + 0.45)));
		for (int i = 0; i < 6; i++) { float fi = float(i); float an = 1.5708 + fi * 1.0472; vec2 m = vec2(cos(an), sin(an)) * vec2(10.2, 7.4); vec2 q = p - m; float w = length(q); cy = max(cy, cut(0.050 - abs(w - 2.5)) * step(0.30, fract(atan(q.y, q.x) / 6.28318 + fi * 0.37))); cy = max(cy, cut(0.030 - abs(w - 1.95)) * step(0.66, fract(atan(q.y, q.x) / 6.28318 + fi * 0.61 + 0.2))); }
		c = mix(c, mix(vec3(0.10, 0.36, 0.42), vec3(0.16, 0.48, 0.52), noise(p * 2.0)), cy * step(4.1, r) * smoothstep(0.24, 0.42, noise(p * 1.3 + 4.0)) * 0.60);
		// the seams run along three straight lines through the middle
		float s = min(abs(p.y), min(abs(p.x * 0.74314 - p.y * 0.66913), abs(p.x * 0.74314 + p.y * 0.66913))); float out_ = step(3.7, r); float run = 0.5 + 0.5 * sin(r * 1.7 - TIME * 2.4 + s * 9.0); float wide = 0.17 + 0.10 * split; float gl = cut(wide + 0.10 - s) * out_; float vi = cut(wide - s) * out_;
		c = mix(c, seam * 0.72, cut(wide + 0.15 - s) * out_ * 0.7); vec3 gold = inlay * (0.80 + 0.36 * noise(p * vec2(2.2, 5.0))); c = mix(c, gold, gl); vec3 vc = mix(vec3(0.27, 0.09, 0.66), vec3(0.50, 0.24, 0.92), 0.35 + 0.35 * noise(p * vec2(3.1, 3.1) + 9.0) + 0.3 * run); vc = mix(vc, vec3(0.90, 0.78, 1.0), clamp(split * (0.5 + 0.5 * run) + cut(0.045 - s) * 0.55, 0.0, 1.0));
		c = mix(c, vc, vi); float halo = (1.0 - smoothstep(wide, wide + 0.9 + 1.2 * split, s)) * out_ * (1.0 - vi); c += vec3(0.16, 0.05, 0.30) * halo * (0.35 + 1.1 * split);
		// the middle: rings, and a star with a lit and a dark side to every ray
		float g2 = max(cut(0.10 - abs(r - 3.42)), max(cut(0.045 - abs(r - 3.05)), cut(0.055 - abs(r - 1.5)))); vec2 ab = abs(p); vec2 hi = vec2(max(ab.x, ab.y), min(ab.x, ab.y)); vec2 r4 = abs(vec2(p.x + p.y, p.x - p.y)) * 0.70711; vec2 lo = vec2(max(r4.x, r4.y), min(r4.x, r4.y));
		float st4 = -dot(hi - vec2(2.75, 0.0), vec2(0.2169, 0.9762)); float st8 = -dot(lo - vec2(1.95, 0.0), vec2(0.2747, 0.9615)); vec2 dn = vec2(abs(p.x), abs(abs(p.y) - 3.92)); g2 = max(g2, cut(0.30 - dn.x * 0.62 - dn.y)); c = mix(c, gold, g2);
		c = mix(c, gold * 0.80, cut(st8 + 0.02)); c = mix(c, mix(vec3(0.30, 0.16, 0.48), vec3(0.38, 0.22, 0.58), step(0.0, (r4.x - r4.y) * p.x * p.y)), cut(st8 - 0.055)); c = mix(c, gold * 1.05, cut(st4 + 0.03)); bool lit_ = (p.x * p.y > 0.0) == (ab.x > ab.y); c = mix(c, lit_ ? gold * 1.18 : vec3(0.32, 0.15, 0.58), cut(st4 - 0.065)); c = mix(c, vec3(0.86, 0.76, 0.92), cut(0.20 - ab.x - ab.y));
		c = mix(c, c * vec3(0.80, 0.72, 0.94), smoothstep(0.55, 1.0, er) * 0.65); float beat = 0.72 + 0.28 * sin(TIME * 18.0); c = mix(c, mix(c * vec3(1.1, 0.35, 0.65), vec3(1.0, 0.16, 0.52), 0.55), hot * beat * 0.80);
	}
	if (kind == 7 || kind == 9) {   // the test island and the Crimson Ruins: quiet dark turf, an old way of cool flagstones, and the line where the sword went through
		c = mix(c, c * vec3(0.80, 0.78, 1.02), smoothstep(0.35, 0.75, noise(p * 0.22 + 3.0)) * 0.6); vec2 id; float e = kind == 7 ? trail(p, id) : avenue(p, id); float k = h(id + 11.0); vec4 pt = texture(paint, p * 0.19 + k * 3.0); vec3 st = stone * mix(0.56, 0.92, smoothstep(0.15, 0.9, pt.g * 0.75 + k * 0.25)); st = mix(st, seam, pt.r * 0.45); st = mix(st, t0, 0.22); st = mix(st, st * vec3(0.90, 0.92, 1.12), step(0.6, k));
		float moss = smoothstep(0.0, 0.22, (pt.b - 0.66) + 0.40 * smoothstep(0.16, 0.0, e) + 0.20 * step(0.75, k)); st = mix(st, mix(t0 * 0.75, t0 * 1.10, pt.g), moss * 0.8); c = mix(c, seam * 0.55, cut(e + 0.09) * 0.85); c = mix(c, st, cut(e)); c = mix(c, min(st * 1.25 + 0.01, vec3(0.9)), cut(e) * (1.0 - cut(e - 0.04)) * (1.0 - moss) * 0.5);
		float wide; float s = kind == 7 ? slit(p, wide) : struck(p, wide); float w2 = wide; float side_ = kind == 7 ? step(0.0, p.x * 0.36 + p.y * 0.25 - 0.808) : step(stroke.z, dot(p, stroke.xy)); c = mix(c, mix(inlay, stone * 1.4, 0.45) * (0.72 + 0.3 * pt.g), cut(w2 + mix(0.035, 0.085, side_) * smoothstep(0.0, 0.06, wide) - s) * step(0.01, wide) * (kind == 7 ? 0.8 : 0.45)); c = mix(c, vec3(0.055, 0.03, 0.10), cut(w2 - s) * step(0.012, wide));
	}
	if (kind == 10) {   // the meadow: quiet dark turf, and a stream you can wade through. The bank is wet earth with pebbles, the water flat and clear, with thin lines of light that run with it
		c = mix(c, c * vec3(0.84, 0.80, 0.98), smoothstep(0.35, 0.75, noise(p * 0.22 + 3.0)) * 0.55); float e = stream(p) + (noise(p * 1.7 + 30.0) - 0.5) * 0.42 + (noise(p * 4.4) - 0.5) * 0.12;
		if (e > -1.1) {
			vec3 bank = soil * (0.80 + 0.30 * brush); c = mix(c, bank, smoothstep(-0.75, -0.30, e + 0.35 * (noise(p * 0.9) - 0.5))); vec2 g = p * 2.1; vec2 gi = floor(g); vec2 gf = fract(g) - 0.5 - 0.5 * (vec2(h(gi + 2.0), h(gi + 6.0)) - 0.5); float gr = 0.20 + 0.22 * h(gi + 9.0); float pb = gr - length(gf * vec2(0.85, 1.25)); float there = step(0.52, h(gi + 13.0)) * smoothstep(-0.95, -0.35, e);
			vec3 peb = stone * (0.72 + 0.5 * h(gi + 21.0)); c = mix(c, bank * 0.55, cut(pb * 0.45 + 0.05) * there); c = mix(c, mix(peb, peb * 1.30, step(0.02, dot(gf, vec2(-0.5, -0.86)))), cut(pb * 0.45) * there);
			float in_ = cut(e); float y = p.y - TIME * 1.15; float lay = noise(vec2(p.x * 1.1 + 0.25 * sin(p.y * 0.8), y * 0.42)) * 0.62 + noise(vec2(p.x * 3.1, y * 1.05) + 9.0) * 0.38; vec3 w = mix(water2, water1, smoothstep(0.05, 0.85, e + 0.2 * (lay - 0.5))); w = mix(w, w * 0.80, step(0.56, lay)); w = mix(w, peb * vec3(0.40, 0.66, 0.74), cut(pb * 0.45) * step(0.5, h(gi + 13.0)) * smoothstep(0.75, 0.10, e) * 0.55);
			float streak = smoothstep(0.655, 0.675, noise(vec2(p.x * 2.6 + 0.3 * sin(p.y * 0.9 + 1.0), y * 0.34) + 21.0)); w = mix(w, water3, streak * 0.42); float lace = cut(0.050 - abs(e - 0.06 - 0.035 * sin(TIME * 1.3 + p.y * 1.7))) * step(0.34, noise(vec2(p.y * 1.4 - TIME * 0.5, 2.0))); w = mix(w, water3, lace * 0.9);
			for (int i = 0; i < 2; i++) { vec3 q = i == 0 ? who : who2; float r = length(p - q.xz); float up_ = 1.0 - smoothstep(0.15, 0.6, q.y); if (r < 2.2 && q.y > -50.0) { float t1 = fract(TIME * 1.1 + float(i) * 0.4); float t2 = fract(t1 + 0.5); w = mix(w, water3, up_ * 0.75 * max(cut(0.035 - abs(r - 0.35 - 1.2 * t1)) * (1.0 - t1), cut(0.035 - abs(r - 0.35 - 1.2 * t2)) * (1.0 - t2))); } }
			c = mix(c, c * 0.62, cut(e + 0.07) * (1.0 - in_)); c = mix(c, w, in_);
		}
	}
	if (wild) { vec2 fi; float fe = flags(p, UV.x, fi); vec3 ft = mix(s * (0.76 + 0.30 * h(fi + 3.0)), t0, 0.14 + 0.25 * step(0.75, h(fi + 6.0))); c = mix(c, t0 * 0.46, cut(fe + 0.07) * 0.75); c = mix(c, ft, cut(fe)); c = mix(c, min(ft * 1.2, vec3(0.98)), cut(fe) * (1.0 - cut(fe - 0.045)) * 0.7); }
	if (wild) { vec2 z; float e = loose(p, z); c = mix(c, t0 * 0.48, cut(e + 0.09) * 0.8); c = mix(c, s, cut(e)); c = mix(c, min(s * 1.18, vec3(0.98)), cut(e) * cut(-z.y * 0.6 + z.x * 0.2 - 0.02)); }
	if (cracked > 0.5) {
		float r = length(p); float a = atan(p.y, p.x) / 6.28318 + 0.5 + (noise(p * 1.9) - 0.5) * 0.16; float w = 6.28318 * r / 7.0; float ray = abs(fract(a * 7.0) - 0.5) * w; float loop_ = abs(r - 1.05 - (noise(p * 2.3 + 5.0) - 0.5) * 0.8); float g2 = min(ray, loop_); float wide = 0.035 + 0.15 * split;
		c = mix(c, mix(stone, base, 0.35), 0.45); c = mix(c, min(c * 1.25, vec3(1.0)), cut(wide + 0.05 - g2) * 0.7); c = mix(c, deep * 0.22, cut(wide - g2));
	}
	ALBEDO = c; EMISSION = shine; ROUGHNESS = 1.0;
}
void light() { float d = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += smoothstep(0.0, 0.62, d) * ATTENUATION * LIGHT_COLOR / PI; }
