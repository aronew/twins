// The super, and every burst of energy: clean flat shapes with crisp edges. No fire, no noise. One quad each.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
uniform int mode = 0;   // 0 the ball, 1 a burst, 2 the floor, 3 rising (star: light, wind: a twister), 4 a ring, 5 muzzle, 6 the big blast, 7 around an enemy it caught
uniform int look = 0;   // 0 Twinstar, 1 Cyclone, 2 Crystalfall
uniform float t = 0.0; uniform float seed = 0.0; uniform float tail = 0.0; uniform float hue = 0.0;   // 0 the super's own, 1 violet for Echo, 2 cyan for Kit, 3 gold for finishers
uniform vec4 isle = vec4(0.0); uniform float turn = 0.0; varying vec3 w; varying flat float asp;
const vec3 CY = vec3(0.16, 0.76, 1.0); const vec3 VI = vec3(0.56, 0.36, 1.0); const vec3 CY2 = vec3(0.62, 0.95, 1.0); const vec3 VI2 = vec3(0.82, 0.70, 1.0); const vec3 WHITE = vec3(1.12, 1.14, 1.2); const vec3 INK = vec3(0.10, 0.08, 0.30);
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; asp = length(MODEL_MATRIX[0].xyz) / max(length(MODEL_MATRIX[1].xyz), 0.001); }

int tint() { return hue > 2.5 ? 3 : hue > 1.5 ? 2 : hue > 0.5 ? 1 : look == 1 ? 4 : 2; }
vec3 low() { int c = tint(); return c == 1 ? VI : c == 2 ? CY : c == 3 ? vec3(1.0, 0.80, 0.22) : vec3(0.13, 0.66, 0.70); }
vec3 mid() { int c = tint(); return c == 1 ? VI2 : c == 2 ? CY2 : c == 3 ? vec3(1.0, 0.94, 0.62) : vec3(0.58, 0.96, 0.90); }
float hash(float n) { return fract(sin(n * 12.9898 + 4.1) * 43758.5453); }
void lay(inout vec3 c, inout float a, vec3 col, float m) { m = clamp(m, 0.0, 1.0); c = mix(c, col, m); a = mix(a, 1.0, m); }
float cut(float x) { return clamp(x / max(fwidth(x), 0.0005) + 0.5, 0.0, 1.0); }   // a crisp edge on any smooth value
vec2 rot(vec2 p, float a) { return vec2(p.x * cos(a) + p.y * sin(a), p.y * cos(a) - p.x * sin(a)); }
// Arms winding out from the middle. Positive inside an arm.
float arms(vec2 p, float n, float wind, float spin) { return sin(n * atan(p.y, p.x) + wind * log(length(p) + 0.06) + spin); }
// A long sharp sliver along +y, from a to b.
float sliver(vec2 p, float a, float b, float wide) { float u = clamp((p.y - a) / (b - a), 0.0, 1.0); return p.y < a || p.y > b ? -0.05 : wide * (u < 0.3 ? u / 0.3 : (1.0 - u) / 0.7) - abs(p.x); }
// An arc of a circle that starts thick at angle 0 and tapers away behind it. Positive inside.
float arc(vec2 p, float R, float wide, float head, float len) { float d = mod(head - atan(p.y, p.x), 6.28318) / len; return d > 1.0 ? -0.05 : wide * (1.0 - d) - abs(length(p) - R); }

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0); float r = length(p); vec3 c = vec3(0.0); float a = 0.0; float s = seed * 37.0; float px = max(fwidth(UV.y) * 2.0, 0.0005); float T = TIME;
	if (mode == 0) {
		p.x *= asp; float R = mix(0.42, 0.30, tail); vec2 q = p + vec2(0.0, 0.48 * tail); float d = length(q); float halo = max(1.0 - length(q) / 0.98, 0.0); c = mix(low(), VI, look == 0 ? step(0.0, q.x) * 0.6 : 0.0) * halo * halo * 0.55;
		if (tail > 0.5) for (int i = 0; i < 3; i++) {   // ribbons twisting out behind it
			float u = clamp(q.y / 1.40, 0.0, 1.0); float x = sin(u * 9.0 - T * 34.0 + float(i) * 2.0944) * 0.20 * sqrt(u); float k = q.y < (look == 2 ? 0.35 : 0.0) ? -1.0 : (look == 2 ? 0.07 : 0.13) * (1.0 - u) - abs(q.x - x); lay(c, a, i == 0 ? (look == 0 ? VI : low()) : i == 1 ? low() : WHITE, k / px + 0.5);
		}
		if (look == 2) {   // only the glow: the crystal itself is a solid thing
			for (int i = 0; i < 3; i++) lay(c, a, i == 1 ? WHITE : CY, arc(rot(q * vec2(1.0, 1.7), float(i) * 1.05), 0.78, 0.05, T * 9.0 + float(i) * 2.1, 2.2) / px + 0.5);
		} else if (look == 1) {
			float in_ = clamp((R - d) / px + 0.5, 0.0, 1.0); lay(c, a, vec3(0.05, 0.30, 0.42), in_ * 0.75); float b = arms(q, 3.0, 5.0, T * 22.0); lay(c, a, low(), cut(b - 0.15) * in_); lay(c, a, mid(), cut(b - 0.60) * in_); lay(c, a, WHITE, cut(b - 0.90) * in_); lay(c, a, WHITE, (R * 0.22 - d) / px + 0.5);
			for (int i = 0; i < 4; i++) lay(c, a, i % 2 == 0 ? WHITE : mid(), arc(rot(q * vec2(1.0, 1.0 + 0.5 * float(i % 2)), float(i) * 0.8), R + 0.10 + 0.07 * float(i), 0.040, -T * (17.0 - float(i) * 2.0) + float(i) * 1.7, 2.4) / px + 0.5);
		} else {
			// two halves chasing each other, one for each twin
			lay(c, a, INK, (R + 0.03 - d) / px + 0.5); float in_ = clamp((R - d) / px + 0.5, 0.0, 1.0); float b = arms(q, 1.0, 3.4, T * 14.0); float two = arms(q, 2.0, 6.8, T * 28.0 + 1.5708); lay(c, a, mix(VI, CY, cut(b)), in_); lay(c, a, mix(VI2, CY2, cut(b)), cut(two + 0.10) * in_); lay(c, a, WHITE, cut(two - 0.62) * in_); lay(c, a, WHITE, (R * (0.30 + 0.03 * sin(T * 40.0)) - d) / px + 0.5);
			if (tail < 0.5) for (int i = 0; i < 2; i++) { vec2 o = rot(q, i == 0 ? 0.5 : -0.6) * vec2(1.0, 2.1); lay(c, a, i == 0 ? CY2 : VI2, arc(o, 0.72, 0.065, T * (i == 0 ? 11.0 : -11.0) + s, 2.6) / px + 0.5); }
		}
	} else if (mode == 1) {
		// a pop: one white blink, then two blades of light chasing each other round as they open, and slivers flying out
		float e = 1.0 - pow(1.0 - min(t * 2.4, 1.0), 4.0); float R = mix(0.36, 0.78, e); float open = smoothstep(0.02, 0.85, t); float b = arms(p, 2.0, 5.0 - 3.0 * e, t * 9.0 + s); float hole = R * mix(0.0, 0.93, smoothstep(0.04, 0.70, t)); float keep = cut(b + 1.02 - open * 1.95 + 1.5 * (1.0 - smoothstep(0.0, 0.10, t))) * clamp((r - hole) / px + 0.5, 0.0, 1.0);
		lay(c, a, INK, ((R + 0.022 - r) / px + 0.5) * keep * step(t, 0.5)); lay(c, a, low(), ((R - r) / px + 0.5) * keep); lay(c, a, mid(), min((R * 0.93 - r) / px + 0.5, 1.0) * cut(b + 0.50 - open * 1.65) * keep); lay(c, a, WHITE, min((R * 0.86 - r) / px + 0.5, 1.0) * cut(b - 0.05 - open * 1.2) * keep); lay(c, a, WHITE, (R * 0.72 * (1.0 - smoothstep(0.0, 0.16, t)) - r) / px + 0.5);
		for (int i = 0; i < 9; i++) { float h = hash(float(i) + s); float g = float(i) * 0.6981 + s + h * 0.5; vec2 v = rot(p, g); float at_ = mix(0.20, 0.62, e) * (0.75 + 0.35 * h); float len = 0.42 * (1.0 - t) * (0.6 + 0.6 * h); lay(c, a, i % 3 == 0 ? WHITE : mid(), sliver(v, at_, at_ + len, 0.045 * (1.0 - t)) / px + 0.5); }
	} else if (mode == 6) {
		// the big one: a dome of spinning arms that thins to blades, with two rings racing out
		float e = 1.0 - pow(1.0 - min(t * 2.6, 1.0), 4.0); float R = mix(0.40, 0.80, e); float in_ = clamp((R - r) / px + 0.5, 0.0, 1.0); float open = smoothstep(0.16, 0.92, t); float eye = R * smoothstep(0.30, 1.0, t);
		if (look == 0) {
			float b = arms(p, 1.0, 4.2 - 2.0 * e, T * 9.0 + s); float two = arms(p, 2.0, 8.4 - 4.0 * e, T * 18.0 + s * 2.0 + 1.5708); float keep = cut(two + 1.15 - open * 2.3) * clamp((r - eye) / px + 0.5, 0.0, 1.0);
			lay(c, a, INK, (R + 0.018 - r) / px * keep); lay(c, a, mix(VI, CY, cut(b)), in_ * keep); lay(c, a, mix(VI2, CY2, cut(b)), cut(two + 0.55 - open * 2.3) * in_ * keep); lay(c, a, WHITE, cut(two - 0.42 - open * 1.8) * in_ * keep); lay(c, a, WHITE, (R * 0.60 * (1.0 - smoothstep(0.02, 0.20, t)) - r) / px + 0.5);
		} else if (look == 2) {   // one blink and flying splinters: the crystals themselves are the blast
			lay(c, a, WHITE, (R * 0.80 * (1.0 - smoothstep(0.03, 0.26, t)) - r) / px + 0.5);
			for (int i = 0; i < 14; i++) { float h = hash(float(i) * 1.7 + s); vec2 v = rot(p, float(i) * 0.4488 + h * 0.3); float at_ = mix(0.10, 0.50, e) * (0.7 + 0.5 * h); float len = (0.30 + 0.25 * h) * (1.0 - smoothstep(0.3, 1.0, t)); float k = sliver(v, at_, at_ + len, 0.055 * (1.0 - t)); lay(c, a, i % 2 == 0 ? CY : CY2, k / px + 0.5); lay(c, a, WHITE, (k - 0.016) / px + 0.5); }
		} else {
			float b = arms(p, 4.0, 6.0, T * 16.0 + s); float keep = cut(b + 0.10 + 1.6 * (1.0 - smoothstep(0.0, 0.13, t)) - open * 1.2) * clamp((r - eye) / px + 0.5, 0.0, 1.0);
			lay(c, a, INK, (R + 0.018 - r) / px * keep); lay(c, a, low(), in_ * keep); lay(c, a, mid(), cut(b - 0.42 - open * 0.75) * in_ * keep); lay(c, a, WHITE, cut(b - 0.80 - open * 0.35) * in_ * keep); lay(c, a, WHITE, (R * 0.56 * (1.0 - smoothstep(0.02, 0.20, t)) - r) / px + 0.5);
		}
		for (int i = 0; i < 2; i++) { float q = R + 0.05 + 0.13 * e * float(i + 1) * min(t * 2.2, 1.0); lay(c, a, i == 0 ? WHITE : (look == 0 ? VI2 : mid()), (0.022 * (1.0 - smoothstep(0.35, 0.9, t)) * (0.5 + 0.5 * sin(atan(p.y, p.x) * 3.0 + s + float(i) * 2.0 - T * 12.0)) - abs(r - q)) / px + 0.3); }
		for (int i = 0; i < 12; i++) { float h = hash(float(i) + s); vec2 v = rot(p, float(i) * 0.5236 + h * 0.4 + s); float at_ = mix(0.35, 0.70, e) * (0.8 + 0.3 * h); lay(c, a, i % 3 == 0 ? WHITE : i % 3 == 1 ? (look == 0 ? VI2 : mid()) : mid(), sliver(v, at_, at_ + 0.36 * (1.0 - t), 0.030 * (1.0 - t)) / px + 0.5); }
	} else if (mode == 2) {
		vec2 q = (w.xz - isle.xy) / max(isle.zw, 0.01); float io = mod(atan(q.y, q.x) - turn + 0.3927, 0.7854) - 0.3927; if (isle.z > 0.0 && length(q) * cos(io) > 0.915) discard;   // stays on the island
		float grow = (1.0 - pow(1.0 - min(t * 10.0, 1.0), 3.0)) * (1.0 - smoothstep(0.86, 1.0, t)); float R = 0.88 * grow; float in_ = clamp((R - r) / px + 0.5, 0.0, 1.0); float gone = smoothstep(0.35, 0.95, t);
		if (look == 0) {   // a small galaxy, turning
			lay(c, a, vec3(0.13, 0.09, 0.36), in_); float two = arms(p, 2.0, 7.0, -T * 6.0 + s); float b = arms(p, 1.0, 3.5, -T * 3.0 + s * 0.5 - 0.7854); vec3 col = mix(VI, CY, cut(b)); vec3 col2 = mix(VI2, CY2, cut(b)); lay(c, a, col * 0.85, cut(two - 0.10 - gone * 0.95) * in_); lay(c, a, col2, cut(two - 0.68 - gone * 0.4) * in_); lay(c, a, WHITE, (0.13 * (1.0 - gone) - r) / px + 0.5);
			vec2 g = rot(p, -T * 1.0) * 6.0; vec2 id = floor(g); float h = hash(dot(id, vec2(1.7, 9.2)) + s); vec2 o = fract(g) - 0.5 - (vec2(h, hash(h * 9.0)) - 0.5) * 0.5; lay(c, a, WHITE, (h > 0.5 ? 1.0 : 0.0) * (0.075 * (0.6 + 0.4 * sin(T * 9.0 + h * 40.0)) - abs(o.x) - abs(o.y)) / (px * 6.0) * in_); lay(c, a, WHITE, (0.018 - abs(r - R)) / px + 0.5); a *= 0.94; c *= 0.94;
		} else if (look == 1) {   // wind tearing round and in
			lay(c, a, vec3(0.10, 0.34, 0.46), in_); a *= 0.55; c *= 0.55; float b = arms(p, 3.0, 9.0, T * 13.0); lay(c, a, low(), cut(b - 0.35 - gone * 0.7) * in_); lay(c, a, WHITE, cut(b - 0.80 - gone * 0.25) * in_);
			for (int i = 0; i < 3; i++) lay(c, a, i == 1 ? mid() : WHITE, arc(p, R * (0.98 - 0.09 * float(i)), 0.022, -T * (10.0 + 2.0 * float(i)) + float(i) * 2.1, 2.6) / px + 0.5);
		} else {   // frost in flat facets
			float far = -9.0; float next = -9.0; int who = 0; for (int i = 0; i < 11; i++) { float g = (float(i) + 0.6 * hash(float(i) + s)) * 0.5712; float d = dot(p, vec2(cos(g), sin(g))) / (0.62 + 0.24 * hash(float(i) * 2.7 + s)); if (d > far) { next = far; far = d; who = i; } else if (d > next) next = d; }
			float k = (grow - far) * 0.7; lay(c, a, WHITE, k / px + 0.5); lay(c, a, who % 3 == 0 ? vec3(0.50, 0.86, 1.0) : who % 3 == 1 ? vec3(0.36, 0.72, 0.98) : vec3(0.27, 0.60, 0.92), (k - 0.022) / px + 0.5); lay(c, a, vec3(0.80, 0.97, 1.0), (0.010 - (far - next) * 0.4) / px * clamp(k / px, 0.0, 1.0)); a *= 0.90; c *= 0.90;
		}
	} else if (mode == 3) {
		p.x *= asp; float life = smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(0.72, 1.0, t));
		if (look == 1) {   // a twister: stacked bands sliding round a funnel
			float y = (p.y + 1.0) * 0.5; float top_ = life; if (y > top_ || life < 0.02) discard; float half_ = mix(0.10, 0.66, pow(y, 1.25)) * mix(0.4, 1.0, life) * min(asp, 1.0); float x = (p.x - sin(y * 5.0 - T * 9.0) * 0.07 * y) / half_; if (abs(x) > 1.0) discard;
			float curve = sqrt(max(1.0 - x * x, 0.0)); float b = sin(y * 26.0 + curve * 2.4 - x * 2.6 - T * 26.0); float side = 1.0 - abs(x); lay(c, a, vec3(0.05, 0.30, 0.42), side / max(fwidth(x), 0.001)); a *= 0.42; c *= 0.42; lay(c, a, low(), cut(b - 0.05)); lay(c, a, mid(), cut(b - 0.50)); lay(c, a, WHITE, cut(b - 0.86)); float fade = clamp((top_ - y) / 0.30, 0.0, 1.0); c *= fade; a *= fade;
		} else for (int i = 0; i < 3; i++) {   // slivers of light lifting off the floor
			float f = fract(T * 0.9 + seed * 5.0 + float(i) * 0.333); float x = (hash(float(i) + s) - 0.5) * 0.9 * asp; float y = -0.95 + f * 1.1; float len = 0.75 * sin(f * 3.1416) * life; vec3 col = look == 2 ? CY2 : i % 2 == 0 ? CY2 : VI2; float k = sliver(p - vec2(x, 0.0), y, y + len, 0.075 * life * (1.0 - f * 0.6)); lay(c, a, col, k / px + 0.5); lay(c, a, WHITE, (k - 0.028) / px + 0.5);
		}
	} else if (mode == 7) {
		// what it caught wears two comets, circling
		for (int i = 0; i < 2; i++) { vec2 q = rot(p, i == 0 ? 0.35 : -0.35) * vec2(1.0, 2.5); float k = arc(q, 0.80, 0.11, T * (i == 0 ? 10.0 : -10.0) + s, 2.8); lay(c, a, look == 0 ? (i == 0 ? CY : VI) : low(), k / px + 0.5); lay(c, a, WHITE, (k - 0.045) / px + 0.5); }
	} else if (mode == 5) {
		// a hard flash: one long point forward, two short ones, a white ball at the barrel
		float x = UV.x * 1.9 - 0.22; float g = 1.0 - t * 0.6; vec2 q = vec2(p.y, x); float long_ = 1.05 + 0.45 * hash(s); float side = 0.50 + 0.25 * hash(s + 3.0); float py = max(fwidth(UV.x) * 2.0, px);
		float k = max(sliver(q, -0.10, long_, 0.24 * g), max(sliver(rot(q, 0.95), -0.05, side, 0.13 * g), sliver(rot(q, -0.95), -0.05, side, 0.13 * g))); float ball = 0.24 * g - length(q - vec2(0.0, 0.10)); lay(c, a, low(), max(k, ball) / py + 0.5); lay(c, a, mid(), max(k - 0.040, ball - 0.035) / py + 0.5); lay(c, a, WHITE * 1.1, max(k - 0.085, ball - 0.080) / py + 0.5);
	} else {
		// a ring that runs out along the floor and tapers into arcs
		float R = (1.0 - pow(1.0 - t, 3.0)) * 0.92; float an = atan(p.y, p.x); for (int i = 0; i < 2; i++) { float wd = (i == 0 ? 0.075 : 0.045) * (1.0 - t) * (0.55 + 0.45 * sin(an * 3.0 + s + float(i) * 2.0 + t * 6.0)); float k = wd - abs(r - R * (i == 0 ? 1.0 : 0.80)); lay(c, a, look == 0 && i == 1 ? VI : low(), k / px + 0.3); lay(c, a, WHITE, (k - 0.018) / px + 0.5); }
	}
	if (a < 0.003 && max(c.r, c.b) < 0.003) discard;
	ALBEDO = c; ALPHA = clamp(a, 0.0, 1.0);
}
