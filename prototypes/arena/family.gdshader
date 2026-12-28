// What the card families draw: 0 lightning, 1 a flower about to burst, 2 a wave on the floor, 3 wet ground, 4 a charge, 5 a petal, 6 a tie between two, 7 a burst, 8 the heart in the garden, 9 a dash's wake, 10 a flower that shoots.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
#include "energy.gdshaderinc"
const vec3 LEMON = vec3(1.0, 0.84, 0.08); const vec3 PALE = vec3(1.0, 0.98, 0.62); const vec3 SEA = vec3(0.12, 0.46, 1.0); const vec3 FOAM = vec3(0.66, 0.92, 1.08); const vec3 MINT = vec3(0.22, 0.86, 0.46); const vec3 LEAF = vec3(0.10, 0.52, 0.34); const vec3 ORCHID = vec3(0.74, 0.28, 1.0); const vec3 LILAC = vec3(0.93, 0.74, 1.05);
varying flat vec4 k;
void vertex() { k = INSTANCE_CUSTOM; }
// A daisy: long white petals with a coloured edge, and a round middle.
void daisy(inout vec3 c, inout float a, vec2 p, float turn, float px) {
	float r = length(p); float an = fract((atan(p.y, p.x) + turn) / 6.28318 * 9.0) - 0.5; float R = 0.92 * (1.0 - pow(abs(an) * 1.75, 3.2)); float gap = 0.46 - abs(an) - 0.02 / max(r, 0.05);
	float m = min(R - r, gap * r * 0.9); lay(c, a, INK, (m + 0.07) / px + 0.5); lay(c, a, MINT, m / px + 0.5); lay(c, a, WHITE, (m - 0.055) / px + 0.5); lay(c, a, vec3(0.72, 0.95, 0.90), min(m - 0.055, 0.46 - r) / px + 0.5);
	lay(c, a, INK, (0.33 - r) / px + 0.5); lay(c, a, LEMON, (0.27 - r) / px + 0.5); lay(c, a, PALE, (0.15 - length(p - vec2(-0.06, 0.07))) / px + 0.5);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0); float px = max(fwidth(p.y), 0.0005); float r = length(p); vec3 c = vec3(0.0); float a = 0.0; float T = TIME; int m = int(k.x + 0.5);
	if (m == 0) {              // a jagged line that jumps to a new shape many times a second, thick at first
		float n = max(2.0, floor(k.z * 3.0)); float q = UV.x * n; float s = floor(q); float f = q - s; float se = k.y + floor(T * 22.0) * 3.7; float y0 = (hash(s + se) - 0.5) * 1.3 * step(0.5, s); float y1 = (hash(s + 1.0 + se) - 0.5) * 1.3 * step(0.5, n - s - 1.0);
		float d = abs(p.y - mix(y0, y1, f)) / sqrt(1.0 + (y1 - y0) * (y1 - y0) * 2.2); float w = 0.27 * (1.0 - k.w * k.w) * (0.75 + 0.5 * hash(s + se * 1.7)); lay(c, a, INK, (w + 0.10 - d) / px + 0.5); lay(c, a, LEMON, (w - d) / px + 0.5); lay(c, a, WHITE, (w * 0.38 - d) / px + 0.5);
	} else if (m == 1) { daisy(c, a, p / max(0.2 + 0.8 * k.y, 0.05), k.z, px / max(0.2 + 0.8 * k.y, 0.05));
	} else if (m == 2) {       // out: a wall of foam running to the edge. in: rings closing on the middle
		float an = atan(p.y, p.x); float wob = 0.022 * sin(an * 13.0 + T * 6.0) + 0.016 * sin(an * 23.0 - T * 9.0); float fade = k.y > 0.5 ? 1.0 - k.z * k.z : 1.0 - pow(k.z, 5.0);
		if (k.y < 0.5) { float d = 0.95 + wob - r; float tail = min(3.4 / max(k.w, 1.0), 0.8); lay(c, a, SEA, min(d / px + 0.5, 1.0 - d / tail) * 0.72); lay(c, a, FOAM, min(d, tail * 0.20 * (1.0 + 0.5 * sin(an * 9.0 + T * 5.0)) - d) / px + 0.5); lay(c, a, FOAM, (0.012 - abs(d - tail * 0.55)) / px + 0.5); }
		else for (int i = 0; i < 3; i++) { float R = (0.96 - float(i) * 0.24) * (1.0 - k.z * 0.95) + 0.04; float d = 0.055 * (1.0 - k.z * 0.4) - abs(r - R - wob); lay(c, a, SEA, (d + 0.03) / px + 0.5); lay(c, a, FOAM, d / px + 0.5); }
		if (k.y > 0.5) { float s = arms(p, 5.0, 4.0, T * 16.0); lay(c, a, SEA, cut(s - 0.35) * clamp((0.92 * (1.0 - k.z) - r) / px, 0.0, 1.0) * 0.6); }
		c *= fade; a *= fade;
	} else if (m == 3) {       // a puddle that ripples
		float an = atan(p.y, p.x); float R = 0.86 + 0.06 * sin(an * 3.0 + k.y * 7.0) + 0.04 * sin(an * 5.0 - T * 2.0); lay(c, a, SEA * 0.62, (R - r) / px + 0.5); a *= 0.62; c *= 0.62; float f = fract(T * 0.9 + fract(k.y)); lay(c, a, FOAM, min((0.040 * (1.0 - f) - abs(r - f * R)), R - r) / px + 0.5); lay(c, a, SEA * 1.2, min(R - r, 0.05 - (R - r)) / px + 0.5); c *= k.z; a *= k.z;
	} else if (m == 4) {       // little sparks running round it
		float an = atan(p.y, p.x) / 6.28318 + 0.5; float se = floor(T * 14.0) * 1.3 + k.y; float q = an * 30.0; float s = floor(q); float y = mix(hash(mod(s, 30.0) + se), hash(mod(s + 1.0, 30.0) + se), q - s) * 0.30 + 0.62; float on = step(0.52, hash(floor(an * 5.0) + se)); float d = abs(r - y) * 0.75; lay(c, a, INK, on * ((0.056 - d) / px + 0.5)); lay(c, a, LEMON, on * ((0.036 - d) / px + 0.5)); lay(c, a, WHITE, on * ((0.012 - d) / px + 0.5)); c *= k.z; a *= k.z;
	} else if (m == 5) {
		vec2 q = rot(p, k.y); float d = 0.62 - length(vec2(q.x * 1.9, q.y * 0.9 + q.x * q.x * 0.5)); lay(c, a, INK, (d + 0.16) / px + 0.5); lay(c, a, MINT, d / px + 0.5); lay(c, a, WHITE, (d - 0.13) / px + 0.5);
	} else if (m == 6) {       // links of a chain
		float q = fract(UV.x * k.z * 0.9 - T * 0.8) - 0.5; float d = 0.17 - abs(length(vec2(q * 1.5, p.y * 0.9)) - 0.46); lay(c, a, INK, (d + 0.10) / px + 0.5); lay(c, a, ORCHID, d / px + 0.5); lay(c, a, LILAC, (d - 0.09) / px + 0.5); c *= k.w; a *= k.w;
	} else if (m == 7) {       // points thrown outwards from a ring that opens
		vec3 low = k.y > 0.5 ? MINT : ORCHID; vec3 mid = k.y > 0.5 ? vec3(0.80, 1.05, 0.86) : LILAC; float f = 1.0 - pow(1.0 - k.z, 3.0); float n = k.y > 0.5 ? 9.0 : 12.0; float an = fract((atan(p.y, p.x) + k.w) / 6.28318 * n) - 0.5; float R = mix(0.30, 0.98, f) * (1.0 - (k.y > 0.5 ? pow(abs(an) * 1.9, 2.0) : abs(an) * 1.05)); float in_ = mix(0.0, 0.96, k.z);
		float d = min(R - r, r - in_ * R); lay(c, a, INK, (d + 0.035) / px + 0.5); lay(c, a, low, d / px + 0.5); lay(c, a, mid, (d - 0.05) / px + 0.5); lay(c, a, WHITE, (d - 0.12) / px + 0.5);
	} else if (m == 8) {       // a heart in a ring of petals
		daisy(c, a, p, T * 0.6, px); vec2 q = p / 0.62 + vec2(0.0, 0.42); q.x = abs(q.x); float d = q.y + q.x > 1.0 ? length(q - vec2(0.25, 0.75)) - 0.3536 : sqrt(min(dot(q - vec2(0.0, 1.0), q - vec2(0.0, 1.0)), dot(q - 0.5 * max(q.x + q.y, 0.0), q - 0.5 * max(q.x + q.y, 0.0)))) * sign(q.x - q.y);
		lay(c, a, INK, (0.10 - d) / px * 0.62 + 0.5); lay(c, a, vec3(1.0, 0.30, 0.40), -d / px * 0.62 + 0.5); lay(c, a, WHITE, (0.09 - length(p - vec2(-0.16, 0.16))) / px + 0.5); float blink = k.z < 0.3 ? step(0.0, sin(T * 26.0)) * 0.6 + 0.4 : 1.0; c *= blink; a *= blink;
	} else if (m == 9) {       // two walls of foam parting
		float x = UV.x * k.y; float o = 1.0 - pow(1.0 - k.z, 2.4); float edge = 0.08 + 0.80 * o; float ends = smoothstep(0.0, 0.35, min(x, k.y - x)); edge *= ends; float wob = 0.05 * sin(x * 9.0 + T * 9.0) + 0.03 * sin(x * 17.0 - T * 7.0); float d = edge + wob - abs(p.y); float fade = 1.0 - k.z * k.z;
		lay(c, a, SEA, min(d / px + 0.5, 1.0 - d / 0.75) * 0.75); lay(c, a, FOAM, min(d, 0.13 * (1.0 - k.z * 0.6) - d) / px + 0.5); lay(c, a, FOAM, (0.022 - abs(d - 0.32)) / px + 0.5); c *= fade; a *= fade;
	} else {                   // a stalk, two leaves and a daisy that nods with every shot
		float g = max(k.y, 0.02); vec2 q = vec2(p.x, (p.y + 1.0) / g - 1.0); float sway = 0.05 * sin(T * 2.0 + k.z * 9.0) * (q.y + 1.0); vec2 s = q - vec2(sway, 0.0); float ink = 0.055; float st = min(0.045 - abs(s.x), min(s.y + 1.0, 0.35 - s.y)); float lf = 9.0; for (int i = 0; i < 2; i++) { float sg = i == 0 ? 1.0 : -1.0; vec2 l = rot(s - vec2(0.26 * sg, -0.52 + 0.14 * float(i)), sg * 0.5); lf = min(lf, length(vec2(l.x * 0.95, l.y * 2.6))); }
		float gr = max(st, 0.27 - lf); lay(c, a, INK, (gr + ink) / px + 0.5); lay(c, a, LEAF, gr / px + 0.5); lay(c, a, MINT, min(gr - 0.02, s.y * 0.2 + s.x + 0.12) / px + 0.5); vec2 h = (s - vec2(0.0, 0.42)) / (0.52 * (1.0 + 0.18 * k.w)); daisy(c, a, h, T * 0.8, px / 0.52);
	}
	if (a < 0.004) discard;
	ALBEDO = c; ALPHA = clamp(a, 0.0, 1.0);
}
