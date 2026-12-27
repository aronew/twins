// The picture on a card, and the small ones in the corner. Flat colours and crisp edges, the same shapes the effect has in the fight.
shader_type canvas_item;
#include "energy.gdshaderinc"
uniform int pic = 0; uniform vec3 tint = vec3(0.2, 0.8, 1.0); uniform float asp = 1.0; uniform float live = 1.0; uniform float gone = 0.0;
varying float clock;
void vertex() { clock = TIME; }
vec3 hi() { return mix(tint, vec3(1.0), 0.62); }
float diamond(vec2 p, float w, float up, float down) { return min(w * (1.0 - (p.y > 0.0 ? p.y / up : -p.y / down)), 1.0) - abs(p.x); }
// A long cut crystal standing at the foot of p. Light on the left, dark on the right.
void crystal(inout vec3 c, inout float a, vec2 p, float w, float h, float px) {
	float k = min(min(w, w * (h - p.y) / (h * 0.30)), w * (0.55 + p.y / (h * 0.5))) - abs(p.x); if (p.y < 0.0) k = -1.0;
	lay(c, a, INK, (k + 0.035) / px + 0.5); lay(c, a, tint, k / px + 0.5); float in_ = clamp(k / px + 0.5, 0.0, 1.0);
	lay(c, a, hi(), min(in_, (-0.20 * w - p.x) / px + 0.5)); lay(c, a, tint * 0.62, min(in_, (p.x - 0.46 * w) / px + 0.5)); lay(c, a, WHITE, min(in_, min((-0.50 * w - p.x) / px + 0.5, (p.y - h * 0.18) / px))); lay(c, a, WHITE, min(in_, (p.y - h * 0.72 - p.x * 0.5) / px) * 0.85);
}
void twister(inout vec3 c, inout float a, vec2 p, float T, float px) {
	for (int i = 0; i < 6; i++) {
		float f = float(i) / 5.0; vec2 q = p - vec2(sin(T * 2.4 + f * 3.0) * 0.07 * f, -0.66 + f * 1.24); float R = 0.10 + 0.50 * f; q.y *= 3.0; float r = length(q); float an = atan(q.y, q.x) - T * (5.0 - 2.0 * f) + f * 2.0;
		float w = 0.17 + 0.10 * f; float k = w - abs(r - R); lay(c, a, INK, (k + 0.07) / (px * 2.4)); lay(c, a, tint * 0.72, k / (px * 2.4)); lay(c, a, tint, min(k / (px * 2.4), cut(sin(an) + 0.25))); lay(c, a, hi(), min((k - 0.03) / (px * 2.4), cut(sin(an) - 0.45))); lay(c, a, WHITE, min((k - 0.06) / (px * 2.4), cut(sin(an) - 0.88)));
	}
}
// Echo's head: a fox seen from the front, ears up.
float fox(vec2 p) {
	p.x = abs(p.x); float face = 0.34 - max(length((p - vec2(0.0, 0.02)) * vec2(1.0, 1.22)), abs(p.x) * 0.92 + max(0.0, -p.y) * 0.75 + 0.02); vec2 e = p - vec2(0.215, 0.16); float ear = min(min(0.155 - e.x - e.y * 0.16, e.x + 0.15 - e.y * 0.36), min(e.y + 0.16, 0.50 - e.y - abs(e.x - 0.10) * 1.2)); return max(face, ear);
}
void head(inout vec3 c, inout float a, vec2 p, float s, float px) {
	p /= s; px /= s; float k = fox(p); lay(c, a, INK, (k + 0.045) / px + 0.5); lay(c, a, tint, k / px + 0.5); vec2 q = vec2(abs(p.x), p.y); float in_ = clamp(k / px + 0.5, 0.0, 1.0);
	lay(c, a, hi(), min(in_, (0.17 - abs(p.x) * 0.55 - (p.y + 0.13) * 1.0) / px)); vec2 e = q - vec2(0.225, 0.22); lay(c, a, tint * 0.55, min(min(0.075 - e.x - e.y * 0.10, e.x + 0.085 - e.y * 0.33), min(e.y + 0.05, 0.30 - e.y)) / px); vec2 y = q - vec2(0.135, 0.015); lay(c, a, WHITE, (0.052 - max(abs(y.x + y.y * 0.3) * 0.62, abs(y.y - y.x * 0.35) * 1.7)) / px + 0.5); lay(c, a, INK, (0.030 - length((p - vec2(0.0, -0.215)) * vec2(0.8, 1.2))) / px + 0.5);
}
void bolt(inout vec3 c, inout float a, vec2 p, vec2 from, vec2 to, float w, float px) { vec2 d = normalize(to - from); float l = distance(from, to); vec2 q = vec2(dot(p - from, vec2(-d.y, d.x)), dot(p - from, d)); float k = sliver(vec2(q.x, l - q.y), 0.0, l, w); lay(c, a, tint, k / px + 0.5); lay(c, a, WHITE, (k - w * 0.45) / px + 0.5); }
void fragment() {
	vec2 p = vec2((UV.x * 2.0 - 1.0) * asp, 1.0 - UV.y * 2.0); float px = max(fwidth(p.y), 0.0005); float T = clock * mix(0.35, 1.0, live); float r = length(p); vec3 deep = mix(vec3(0.055, 0.060, 0.150), tint, 0.20); vec3 c = deep; float a = 1.0;
	// behind everything: wide slanted bands of the card's own colour
	float b = p.x * 0.86 + p.y * 0.52; lay(c, a, mix(deep, tint, 0.16), cut(sin(b * 3.1 + T * 0.35) - 0.25)); lay(c, a, mix(deep, tint, 0.30), cut(sin(b * 3.1 + T * 0.35) - 0.86));
	if (pic == 0 || pic == 3) {
		for (int i = 0; i < 10; i++) { vec2 v = rot(p, float(i) * 0.6283 + T * 0.4); lay(c, a, i % 2 == 0 ? CY : VI, sliver(v, 0.52, 0.80 + 0.30 * hash(float(i)), 0.045) / px + 0.5); }
		if (pic == 0) { lay(c, a, WHITE, (arc(p, 0.70, 0.045, -T * 2.2, 2.4)) / px + 0.5); lay(c, a, CY2, (arc(p, 0.70, 0.045, -T * 2.2 + 3.1416, 2.4)) / px + 0.5); orb(c, a, p, 0.50, T * 0.35, px); }
		else { orb(c, a, p - vec2(0.44, 0.20 + 0.03 * sin(T * 2.0)), 0.30, T * 0.35, px); orb(c, a, p + vec2(0.36, 0.14 + 0.03 * sin(T * 2.0 + 2.0)), 0.44, T * 0.35 + 1.0, px); }
	} else if (pic == 1 || pic == 4) {
		if (pic == 4) for (int i = 0; i < 4; i++) { float f = float(i); vec2 q = p - vec2(-0.95 + f * 0.05, -0.55 + f * 0.34); lay(c, a, hi(), sliver(vec2(q.y, q.x), 0.0, 0.62 - f * 0.06, 0.040) / px + 0.5); }
		twister(c, a, pic == 4 ? vec2(p.x - 0.22 - p.y * 0.22, p.y) : p, T, px);
	} else if (pic == 2) {
		crystal(c, a, rot(p - vec2(-0.34, -0.80), 0.42), 0.17, 0.95, px); crystal(c, a, rot(p - vec2(0.36, -0.80), -0.46), 0.16, 0.82, px); crystal(c, a, p - vec2(0.0, -0.86), 0.27, 1.62, px); crystal(c, a, rot(p - vec2(-0.13, -0.88), 0.20), 0.11, 0.60, px); crystal(c, a, rot(p - vec2(0.20, -0.88), -0.24), 0.12, 0.70, px);
	} else if (pic == 5) {
		float out_ = 0.05 * sin(T * 3.0);
		for (int i = 0; i < 11; i++) { float h = hash(float(i) * 7.0); vec2 v = rot(p, float(i) * 0.5712 + h * 0.3); lay(c, a, INK, (sliver(v, 0.18 + out_ - 0.03, 0.70 + h * 0.45 + out_ + 0.03, 0.145)) / px + 0.5); float k = sliver(v, 0.18 + out_, 0.70 + h * 0.45 + out_, 0.115); lay(c, a, i % 2 == 0 ? tint : hi(), k / px + 0.5); lay(c, a, WHITE, min(k, -v.x - 0.01) / px + 0.5); }
		float hx = 0.23 - max(abs(p.x) * 0.866 + abs(p.y) * 0.5, abs(p.y)); lay(c, a, WHITE, hx / px + 0.5);
	} else if (pic == 6) {
		for (int i = 0; i < 3; i++) { vec2 q = p - vec2(-0.72 + float(i) * 0.52 + 0.04 * sin(T * 4.0 - float(i)), 0.0); float k = 0.115 - abs(q.x - 0.34 + abs(q.y) * 0.62); k = min(k, 0.56 - abs(q.y)); vec3 col = i == 2 ? WHITE : i == 1 ? hi() : tint; lay(c, a, INK, (k + 0.04) / px + 0.5); lay(c, a, col, k / px + 0.5); }
	} else if (pic == 7) {
		vec2 q = rot(p, 0.42); float k = 0.085 * (1.0 - pow(abs(q.x) / 1.15, 3.0)) - abs(q.y); lay(c, a, INK, (k + 0.05) / px + 0.5); lay(c, a, tint, k / px + 0.5); lay(c, a, WHITE, (k - 0.035) / px + 0.5);
		for (int i = 0; i < 6; i++) { float f = float(i); vec2 v = rot(q - vec2(-0.75 + f * 0.31, 0.0), 0.55 + 0.35 * hash(f + floor(T * 5.0))); float l = 0.28 + 0.26 * hash(f * 3.0 + floor(T * 5.0)); float s = sliver(v, -l, l, 0.045); lay(c, a, i % 2 == 0 ? hi() : WHITE, s / px + 0.5); }
	} else if (pic == 8 || pic == 9) {
		if (pic == 9) for (int i = 0; i < 14; i++) { float h = hash(float(i) * 5.0); vec2 v = rot(p, float(i) * 0.4488); float k = sliver(v, 0.40, 0.86 + 0.34 * h + 0.05 * sin(T * 5.0 + h * 6.0), 0.085); lay(c, a, i % 2 == 0 ? tint : hi(), k / px + 0.5); lay(c, a, WHITE, (k - 0.04) / px + 0.5); }
		else { lay(c, a, mix(deep, tint, 0.35), (0.045 - abs(r - 0.80)) / px + 0.5); float f = fract(T * 0.12); float an = fract(atan(p.x, p.y) / 6.28318 + 1.0); lay(c, a, WHITE, min((0.045 - abs(r - 0.80)) / px + 0.5, (1.0 - f - an) * 60.0)); }
		head(c, a, p + vec2(0.0, 0.06), pic == 9 ? 1.05 : 1.18, px);
	} else if (pic == 10) {
		vec2 q = rot(p, 0.35) - vec2(0.05 + 0.04 * sin(T * 3.0), 0.0);
		for (int i = 0; i < 5; i++) { float y = -0.56 + float(i) * 0.28; lay(c, a, hi(), sliver(vec2(q.y - y, -q.x - 0.05), 0.0, 0.55 + 0.4 * hash(float(i)), 0.030) / px + 0.5); }
		float k = min(0.86 - length(q - vec2(-0.22, 0.0)), length(q - vec2(-0.62, 0.0)) - 0.94); lay(c, a, INK, (k + 0.045) / px + 0.5); lay(c, a, tint, k / px + 0.5); lay(c, a, hi(), min(k, length(q - vec2(-0.22, 0.0)) - 0.66) / px + 0.5); lay(c, a, WHITE, min(k, length(q - vec2(-0.22, 0.0)) - 0.77) / px + 0.5);
	} else if (pic == 11) {
		vec2 q = (p - vec2(0.0, -0.42)) * vec2(1.0, 2.1); float l = length(q); float f = fract(T * 0.55);
		lay(c, a, mix(deep, tint, 0.55), (0.92 - l) / px + 0.5); lay(c, a, deep, (0.82 - l) / px + 0.5); lay(c, a, tint, (0.60 - l) / px + 0.5); lay(c, a, deep, (0.46 - l) / px + 0.5); lay(c, a, hi(), (0.05 * (1.0 - f) - abs(l - 0.30 - f * 0.75)) / px + 0.5);
		vec2 d = p - vec2(0.0, -0.40 + 0.05 * abs(sin(T * 3.0))); float k = d.y < 0.0 ? -1.0 : min(d.y * 0.42, 0.16) - abs(d.x); k = min(k, 1.25 - d.y); lay(c, a, INK, (k + 0.045) / px + 0.5); lay(c, a, tint, k / px + 0.5); lay(c, a, WHITE, min(k, -d.x) / px + 0.5); for (int i = 0; i < 6; i++) { vec2 v = rot(p - vec2(0.0, -0.42), -1.25 + float(i) * 0.5); lay(c, a, WHITE, sliver(v, 0.34, 0.66, 0.035) / px + 0.5); }
	} else if (pic == 12) {
		vec2 A = vec2(-0.02, 0.34); vec2 B = vec2(0.62, -0.44); bolt(c, a, p, vec2(-1.1, -0.52), A, 0.11, px); bolt(c, a, p, A, B, 0.11, px);
		for (int i = 0; i < 2; i++) { vec2 q = p - (i == 0 ? A : B); float l = length(q); lay(c, a, INK, (0.24 - l) / px + 0.5); lay(c, a, tint, (0.20 - l) / px + 0.5); lay(c, a, WHITE, (0.11 - l) / px + 0.5); for (int j = 0; j < 6; j++) lay(c, a, WHITE, sliver(rot(q, float(j) * 1.047 + 0.3), 0.27, 0.40 + 0.05 * sin(T * 8.0 + float(j)), 0.035) / px + 0.5); }
	} else if (pic == 13) {
		vec2 q = (p + vec2(0.0, 0.42)) / (1.02 + 0.03 * sin(T * 4.0)); q.x = abs(q.x); float d = q.y + q.x > 1.0 ? length(q - vec2(0.25, 0.75)) - 0.3536 : sqrt(min(dot(q - vec2(0.0, 1.0), q - vec2(0.0, 1.0)), dot(q - 0.5 * max(q.x + q.y, 0.0), q - 0.5 * max(q.x + q.y, 0.0)))) * sign(q.x - q.y);
		lay(c, a, INK, (0.05 - d) / px + 0.5); lay(c, a, tint, -d / px + 0.5); lay(c, a, tint * 0.72, min(-d, (p.x - 0.10 + p.y * 0.5) - 0.22) / px + 0.5); vec2 s = p - vec2(-0.27, 0.34); lay(c, a, WHITE, (0.075 - length(s * vec2(1.0, 1.5))) / px + 0.5); lay(c, a, WHITE, (0.035 - seg(p, vec2(-0.13, 0.42), vec2(-0.10, 0.42))) / px + 0.5);
		vec2 u = abs(p - vec2(0.60, 0.52)); lay(c, a, INK, (0.235 - max(u.x, u.y) - max(min(u.x, u.y) - 0.095, 0.0) * 9.0) / px + 0.5); lay(c, a, WHITE, (0.19 - max(u.x, u.y) - max(min(u.x, u.y) - 0.055, 0.0) * 9.0) / px + 0.5);
	} else if (pic == 14) {
		vec2 q = rot(p, 0.42); float k = min(0.92 - abs(q.x) + (q.y) * 0.4, 0.17 - abs(q.y)); lay(c, a, INK, (k + 0.05) / px + 0.5); lay(c, a, deep * 0.6, k / px + 0.5); float f = 0.45 + 0.25 * sin(T * 1.4); lay(c, a, tint, min(k - 0.035, f - q.x) / px + 0.5); lay(c, a, hi(), min(min(k - 0.035, f - q.x), q.y - 0.02) / px + 0.5); lay(c, a, WHITE, min(k - 0.035, 0.05 - abs(q.x - f + 0.04)) / px + 0.5);
		for (int i = 0; i < 5; i++) { float h = hash(float(i) * 9.0); vec2 g = p - vec2(-0.75 + float(i) * 0.36, 0.55 + 0.2 * h - 0.5 * float(i % 2) * 1.9 + 0.05 * sin(T * 3.0 + h * 6.0)); float d = 0.10 - abs(g.x) * 1.3 - abs(g.y); lay(c, a, INK, (d + 0.045) / px + 0.5); lay(c, a, tint, d / px + 0.5); lay(c, a, WHITE, min(d, -g.x) / px + 0.5); }
	}
	COLOR = vec4(mix(min(c, vec3(1.0)), vec3(1.0), gone), 1.0) * vec4(1.0, 1.0, 1.0, COLOR.a);
}
