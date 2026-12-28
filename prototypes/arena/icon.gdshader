// Pictures put together from a few shapes: the family cards, the guns and Echo's ways to fight. pics.gd says which shapes go where.
shader_type canvas_item;
#include "energy.gdshaderinc"
uniform vec4 pa[16]; uniform vec4 pb[16]; uniform int many = 0; uniform vec3 tint = vec3(1.0, 0.9, 0.2); uniform vec3 tint2 = vec3(1.0, 0.9, 0.2); uniform float asp = 1.0; uniform float live = 1.0; uniform float gone = 0.0;
varying float clock;
void vertex() { clock = TIME; }
vec3 paint(float i) { return i < 0.5 ? tint : i < 1.5 ? tint2 : i < 2.5 ? WHITE : i < 3.5 ? vec3(0.13, 0.10, 0.26) : i < 4.5 ? mix(tint, vec3(1.0), 0.62) : i < 5.5 ? vec3(1.0, 0.30, 0.40) : i < 6.5 ? vec3(1.0, 0.74, 0.20) : i < 7.5 ? CY : i < 8.5 ? VI : i < 9.5 ? vec3(1.0, 0.06, 0.32) : mix(tint, vec3(0.13, 0.10, 0.26), 0.58); }
float heart(vec2 q) { q.x = abs(q.x); return q.y + q.x > 1.0 ? length(q - vec2(0.25, 0.75)) - 0.3536 : sqrt(min(dot(q - vec2(0.0, 1.0), q - vec2(0.0, 1.0)), dot(q - 0.5 * max(q.x + q.y, 0.0), q - 0.5 * max(q.x + q.y, 0.0)))) * sign(q.x - q.y); }
float fox(vec2 p) {
	p.x = abs(p.x); float face = 0.34 - max(length((p - vec2(0.0, 0.02)) * vec2(1.0, 1.22)), abs(p.x) * 0.92 + max(0.0, -p.y) * 0.75 + 0.02); vec2 e = p - vec2(0.215, 0.16); float ear = min(min(0.155 - e.x - e.y * 0.16, e.x + 0.15 - e.y * 0.36), min(e.y + 0.16, 0.50 - e.y - abs(e.x - 0.10) * 1.2)); return max(face, ear);
}
void fragment() {
	vec2 p = vec2((UV.x * 2.0 - 1.0) * asp, 1.0 - UV.y * 2.0); float px = max(fwidth(p.y), 0.0005); float T = clock * mix(0.35, 1.0, live); float a = 1.0; float side = p.x * 0.8 + p.y; vec3 back = side > 0.0 ? tint : tint2; vec3 deep = mix(vec3(0.055, 0.060, 0.150), back, 0.20); vec3 c = deep;
	float b = p.x * 0.86 + p.y * 0.52; lay(c, a, mix(deep, back, 0.16), cut(sin(b * 3.1 + T * 0.35) - 0.25)); lay(c, a, mix(deep, back, 0.30), cut(sin(b * 3.1 + T * 0.35) - 0.86)); if (distance(tint, tint2) > 0.05) lay(c, a, mix(tint, tint2, 0.5) * 1.1, (0.012 - abs(side)) / px + 0.5);
	for (int i = 0; i < 16; i++) {
		if (i >= many) break;
		vec4 A = pa[i]; vec4 B = pb[i]; int kind = int(A.x + 0.5); int mv = int(B.w + 0.5); float f = float(i); vec2 q = p - A.yz; float s = A.w; float turn = B.x; float on = 1.0;
		if (mv == 1) q.y -= 0.035 * sin(T * 2.6 + f); else if (mv == 2) turn += T * 1.4; else if (mv == 3) s *= 1.0 + 0.07 * sin(T * 5.0 + f); else if (mv == 5) on = step(-0.35, sin(T * 11.0 + f * 2.1));
		q = rot(q, -turn); if (mv == 4) q.x -= 0.07 * sin(T * 4.0 + f * 1.3);
		vec3 col = paint(B.y); vec3 pale = B.y > 1.5 && B.y < 2.5 ? vec3(0.80, 0.90, 1.10) : mix(col, vec3(1.0), 0.62); float r = length(q); float k = -1.0; float edge = 0.040; float shine = 0.0;
		if (kind == 0) { k = s - r; shine = 1.0; }
		else if (kind == 1) { float u = q.x / s + 0.5; float w = B.z > 0.0 ? B.z : 0.07; float n = 5.0; float g = u * n; float id = floor(g); float fr = g - id; float se = floor(T * 7.0) * 1.7 + f; float y0 = id < 0.5 ? 0.0 : (mod(id, 2.0) * 2.0 - 1.0) * (0.55 + 0.6 * hash(id + se)); float y1 = id > n - 1.5 ? 0.0 : (mod(id + 1.0, 2.0) * 2.0 - 1.0) * (0.55 + 0.6 * hash(id + 1.0 + se)); float y = mix(y0, y1, fr) * w * 2.0; float sl = (y1 - y0) * w * 2.0 * n / s; k = u < 0.0 || u > 1.0 ? -1.0 : w - abs(q.y - y) / sqrt(1.0 + sl * sl); }
		else if (kind == 2) { k = abs(q.x) > s * 0.5 + 0.03 ? -1.0 : sliver(vec2(q.y, s * 0.5 - q.x), 0.0, s, B.z); }
		else if (kind == 3) { k = B.z - abs(r - s); }
		else if (kind == 5) { vec2 d = q / s; d.y += 0.25; float body = d.y < 0.35 ? 0.62 - length(d) : (1.45 - d.y) * 0.46 - abs(d.x); k = min(body, 0.62 - (d.y < 0.35 ? length(d) : 0.0)) * s; shine = 0.6; }
		else if (kind == 6) { k = min(s - r, length(q - vec2(-s * B.z, 0.0)) - s * 0.98); }
		else if (kind == 8) { float an = fract((atan(q.y, q.x)) / 6.28318 * B.z) - 0.5; k = (s * (1.0 - 1.05 * abs(an)) - r) * 0.8; }
		else if (kind == 9) { k = min(s * 0.30 - abs(q.x - s * 0.35 + abs(q.y) * 0.62), s - abs(q.y)); }
		else if (kind == 10) { k = -heart(q / (s * 1.6) + vec2(0.0, 0.55)) * s * 1.6; shine = 0.6; }
		else if (kind == 11) { vec2 d = abs(q) - vec2(s, s * B.z); k = -max(d.x, d.y); shine = B.y > 5.5 && B.y < 6.5 ? 0.6 : 0.0; }
		else if (kind == 14) { k = 0.040 - abs(length(q * vec2(0.58, 1.0)) - s); }
		else if (kind == 16) { k = arc(q, s, B.z, 0.0, 2.6); }
		if (kind == 13) {         // the sea: s is how high the waves are, the extra how close together
			float w = 1.0 - abs(sin(q.x * B.z + T * (0.9 + 0.35 * f) + f)); float top = s * w * w; float m = (top - q.y) * 0.8; lay(c, a, INK, (m + 0.045) / px + 0.5); lay(c, a, WHITE, m / px + 0.5); lay(c, a, col, (m - 0.050 - 0.05 * w) / px + 0.5); lay(c, a, mix(col, INK, 0.28), (m - 0.24 - 0.10 * w) / px + 0.5);
		} else if (kind == 4) {   // a daisy
			vec2 d = q / s; float dx = px / s; float dr = length(d); float an = fract(atan(d.y, d.x) / 6.28318 * 9.0) - 0.5; float R = 0.92 * (1.0 - pow(abs(an) * 1.75, 3.2)); float m = min(R - dr, (0.46 - abs(an) - 0.02 / max(dr, 0.05)) * dr * 0.9); lay(c, a, INK, (m + 0.09) / dx + 0.5); lay(c, a, col, m / dx + 0.5); lay(c, a, WHITE, (m - 0.05) / dx + 0.5); lay(c, a, INK, (0.34 - dr) / dx + 0.5); lay(c, a, vec3(1.0, 0.80, 0.16), (0.28 - dr) / dx + 0.5);
		} else if (kind == 7) {   // a twin's head
			vec2 d = q / s; float dx = px / s; float m = fox(d); lay(c, a, INK, (m + 0.045) / dx + 0.5); lay(c, a, col, m / dx + 0.5); float in_ = clamp(m / dx + 0.5, 0.0, 1.0); lay(c, a, pale, min(in_, (0.17 - abs(d.x) * 0.55 - (d.y + 0.13)) / dx)); vec2 y = vec2(abs(d.x), d.y) - vec2(0.135, 0.015); lay(c, a, B.y > 6.5 && B.y < 7.5 ? INK : WHITE, (0.052 - max(abs(y.x + y.y * 0.3) * 0.62, abs(y.y - y.x * 0.35) * 1.7)) / dx + 0.5); lay(c, a, INK, (0.030 - length((d - vec2(0.0, -0.215)) * vec2(0.8, 1.2))) / dx + 0.5);
		} else if (kind == 12) {  // an enemy: a dark shell with horns and pink eyes
			vec2 d = q / s; float dx = px / s; vec2 m = vec2(abs(d.x), d.y); float body = 0.62 - length(d * vec2(0.86, 1.15)); float horn = min(min(0.95 - m.y, m.y - 0.2), 0.16 * (0.95 - m.y) / 0.75 - abs(m.x - 0.20 - m.y * 0.36)); float leg = min(0.08 - abs(m.x - 0.62 + (m.y + 0.35) * 0.35), min(m.y + 0.85, 0.0 - m.y)); float all_ = max(max(body, horn), leg); lay(c, a, INK, (all_ + 0.09) / dx + 0.5); lay(c, a, vec3(0.36, 0.22, 0.46), all_ / dx + 0.5); lay(c, a, vec3(0.62, 0.34, 0.60), min(body, d.y * 0.7 + d.x * 0.3 - 0.12) / dx + 0.5); vec2 e = m - vec2(0.21, 0.0); lay(c, a, vec3(1.0, 0.10, 0.36), (0.12 - max(abs(e.x), abs(e.y - e.x * 0.5) * 1.8)) / dx + 0.5); lay(c, a, WHITE, (0.045 - length(e)) / dx + 0.5);
		} else if (on > 0.5 && k > -0.2) {
			lay(c, a, INK, (k + edge) / px + 0.5); lay(c, a, col, k / px + 0.5);
			if (shine > 0.0) { lay(c, a, pale, min(k - s * 0.14, (q.y - q.x * 0.6) - s * 0.05) / px + 0.5); lay(c, a, WHITE, (s * 0.13 - length(q - vec2(-s * 0.32, s * 0.30) * shine)) / px + 0.5); }
			else lay(c, a, mix(pale, WHITE, 0.6), (k - (kind == 1 || kind == 2 ? 0.45 * B.z : 0.030)) / px + 0.5);
		}
	}
	COLOR = vec4(mix(min(c, vec3(1.0)), vec3(1.0), gone), 1.0) * vec4(1.0, 1.0, 1.0, COLOR.a);
}
