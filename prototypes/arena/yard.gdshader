// The floors that somebody built: the purple court (kind 3), smooth stone with a gear carved into it that glows softly, and the dark deck (kind 4), planks with snow blown over them.
shader_type spatial;
render_mode specular_disabled;
#include "floor.gdshaderinc"
uniform vec3 stone : source_color = vec3(0.3, 0.1, 0.6); uniform vec3 seam : source_color = vec3(0.1, 0.0, 0.3); uniform vec3 inlay : source_color = vec3(0.8, 0.7, 1.0);
uniform float turn = 0.0; uniform float sign_ = 1.0;   // which way the slabs or planks run; whether there is a gear in the middle
uniform float cracked = 0.0; uniform float split = 0.0;   // a stone that will not hold (see ground.gdshader)
varying vec3 l;
// 1 where x is above 0, with a soft edge one pixel wide. px: how much floor one pixel covers.
#define cut(x) clamp((x) / px + 0.5, 0.0, 1.0)
// How far you are from the outline of a gear.
float gear(vec2 p, float r, float teeth, float deep_) {
	float f = abs(fract(atan(p.y, p.x) / 6.28318 * teeth) - 0.5) * 2.0; float t = clamp((f - 0.44) / 0.12, 0.0, 1.0); float slope = step(0.001, t) * step(t, 0.999) * deep_ / 0.12 * teeth / (3.14159 * r); return abs(length(p) - r - deep_ * t) / sqrt(1.0 + slope * slope);
}
// Short curved strokes scratched into the stone.
float swirl(vec2 p, float cell, float seed, float px) {
	vec2 v = p / cell + seed; vec2 vi = floor(v); vec2 z = (fract(v) - 0.5 - (vec2(h(vi + 11.0), h(vi + 17.0)) - 0.5) * 0.4) * cell; float r = cell * (0.13 + 0.16 * h(vi + 5.0)); float a = fract(atan(z.y, z.x) / 6.28318 + h(vi + 7.0)); float long_ = 0.18 + 0.34 * h(vi + 9.0); float u = a / long_;
	return step(0.55, h(vi + 3.0)) * step(u, 1.0) * cut(0.034 * sin(3.14159 * clamp(u, 0.0, 1.0)) - abs(length(z) - r));
}
void vertex() { l = VERTEX; }
void fragment() {
	vec2 p = l.xz; float px = max(length(fwidth(p)) * 0.75, 0.002); float cs = cos(turn); float sn = sin(turn); vec2 q = vec2(p.x * cs - p.y * sn, p.x * sn + p.y * cs); vec3 c; vec3 shine = vec3(0.0); float edge = UV.x;
	if (kind == 3) {
		// wide soft clouds of colour, brush strokes across them, and slabs so large that you mostly see their seams
		float n = noise(p * vec2(0.17, 0.23) + 3.0) * 0.62 + noise(p * vec2(0.52, 0.71) + 9.0) * 0.38; float b = noise(q * vec2(0.9, 3.8) + 20.0) * 0.6 + noise(q * vec2(2.6, 9.0) + 41.0) * 0.4;
c = mix(stone * vec3(0.84, 0.86, 0.94), stone * vec3(1.13, 1.09, 1.03), smoothstep(0.32, 0.68, n)); c *= 0.95 + 0.09 * smoothstep(0.32, 0.66, b);   // calm: this is where you read the fight
		vec2 s = q + (vec2(noise(p * 0.7), noise(p * 0.7 + 30.0)) - 0.5) * 0.12; float row = floor(s.y / 2.7); s.x += h(vec2(row, 4.0)) * 3.6; vec2 id = vec2(floor(s.x / 3.6), row); vec2 f = fract(s / vec2(3.6, 2.7)); vec2 e = min(f, 1.0 - f) * vec2(3.6, 2.7); float d = min(e.x, e.y) - 0.05 * smoothstep(0.55, 0.75, noise(p * 2.1 + 71.0)); float k = h(id + 1.0);
		c *= 0.91 + 0.17 * k; float there = smoothstep(0.30, 0.44, noise(p * 0.8 + 50.0)); c = mix(c, seam, cut(0.034 - d) * mix(0.35, 0.90, there)); c = mix(c, c * 1.32, cut(0.085 - d) * (1.0 - cut(0.034 - d)) * there * step(f.y, 0.5) * 0.55);
		float near = smoothstep(0.58, 0.90, edge); float far_ = swirl(p + 1.3, 3.4, 40.0, px) * near * 0.5;
		if (sign_ > 0.5) {   // the carved gear
			float r = length(p); float g = cut(0.050 - gear(p, 2.55, 10.0, 0.52)); g = max(g, cut(0.036 - abs(r - 2.02))); float in_ = atan(p.y, p.x) / 6.28318; float coil = fract(in_ - r * 0.85); g = max(g, cut(0.040 - abs(coil - 0.5) / 0.85) * step(0.18, r) * step(r, 1.35)); g = max(g, cut(0.036 - abs(r - 3.62)) * step(0.35, fract(in_ * 6.0 + 0.1)));
			far_ = max(far_, g * smoothstep(0.26, 0.42, noise(p * 1.9 + 7.0)));
		}
		c = mix(c, mix(c, inlay, 0.30), far_); shine = inlay * far_ * (0.09 + 0.05 * sin(TIME * 1.4 - length(p) * 1.1));
		// moss: thick at the edge, and out along the joints
		float mo = noise(p * vec2(0.42, 0.50) + 21.0) * 0.62 + noise(p * 1.5 + 4.0) * 0.28 + noise(p * 5.0) * 0.10 + 0.30 * smoothstep(0.70, 1.0, edge) - 0.13 * (1.0 - smoothstep(0.35, 0.72, edge)) + 0.055 * smoothstep(0.30, 0.0, d); float g_ = smoothstep(0.715, 0.728, mo); vec3 mc = mix(deep, base, smoothstep(0.72, 0.84, mo + 0.10 * (b - 0.5))); mc = mix(mc, lit, smoothstep(0.84, 0.98, mo + 0.12 * (noise(p * 3.1) - 0.5)) * 0.75);
		c = mix(c, seam, (smoothstep(0.690, 0.715, mo) - g_) * 0.55); mc *= 0.74 + 0.40 * noise(p * vec2(5.0, 9.0)) + 0.14 * step(0.62, noise(p * vec2(9.0, 15.0) + 3.0)); c = mix(c, mc, g_ * 0.94); shine *= 1.0 - g_;
	} else {
		float w = 0.62; float row = floor(q.y / w); float fy = fract(q.y / w); float len = 4.6 + 3.2 * h(vec2(row, 2.0)); float x = q.x + h(vec2(row, 7.0)) * 9.0; float at_ = floor(x / len); float fx = (x / len - at_) * len; vec2 id = vec2(at_, row); float k = h(id + 1.0);
		float ey = min(fy, 1.0 - fy) * w; float ex = min(fx, len - fx); float d = min(ey, ex); float warp = noise(vec2(x * 0.5, row * 3.0)) * 1.4; float grain = noise(vec2(x * 0.9 + k * 30.0, fy * 5.0 + warp + row * 7.0)) * 0.55 + noise(vec2(x * 2.6, fy * 13.0 + warp * 2.0 + row * 7.0)) * 0.45;
		c = mix(stone, stone * vec3(0.86, 0.93, 1.10), step(0.62, k)); c = mix(c, stone * vec3(1.10, 1.03, 0.99), step(k, 0.24)); c *= (0.93 + 0.14 * h(id + 4.0)) * (0.90 + 0.18 * smoothstep(0.28, 0.72, grain)); float n = noise(p * vec2(0.20, 0.27) + 5.0); c *= 0.86 + 0.30 * smoothstep(0.25, 0.70, n);   // calm: this is where you read the fight
		float gap = cut(0.020 - d); c = mix(c, c * 1.40 + vec3(0.01, 0.01, 0.03), cut(0.050 - fy * w) * (1.0 - gap) * 0.55); vec2 nail = vec2(ex - 0.15, min(abs(fy - 0.26), abs(fy - 0.74)) * w); float nl = length(nail); c = mix(c, seam, cut(0.046 - nl)); c = mix(c, vec3(0.42, 0.42, 0.66), cut(0.022 - length(nail + vec2(0.010, 0.010))) * 0.5);
		// boards nailed across where something broke
		vec2 v = p / 4.7 + 0.37; vec2 vi = floor(v); vec2 z = (fract(v) - 0.5 - (vec2(h(vi + 11.0), h(vi + 17.0)) - 0.5) * 0.45) * 4.7; float a = h(vi + 23.0) * 3.14; z = vec2(z.x * cos(a) - z.y * sin(a), z.x * sin(a) + z.y * cos(a)); vec2 hs = vec2(0.80 + 0.45 * h(vi + 31.0), 0.25); float on = step(0.74, h(vi + 3.0));
		vec2 zs = z - vec2(cos(a), -sin(a)) * 0.05 - vec2(sin(a), cos(a)) * 0.07; float shadow_ = cut(min(hs.x - abs(zs.x), hs.y - abs(zs.y)) + 0.03) * on; float board = min(hs.x - abs(z.x), hs.y - abs(z.y)); c = mix(c, c * 0.42, shadow_); gap *= 1.0 - shadow_;
		vec3 bc = stone * vec3(1.45, 1.30, 1.20) * (0.76 + 0.46 * noise(vec2(z.x * 1.6 + vi.x * 9.0, z.y * 22.0 + vi.y * 5.0))); bc = mix(bc, bc * 1.45, cut(0.035 - board)); bc = mix(bc, seam, cut(0.045 - length(vec2(abs(z.x) - hs.x + 0.14, abs(z.y) - 0.10)))); c = mix(c, bc, cut(board) * on);
		c = mix(c, c * vec3(0.55, 1.10, 0.92) + vec3(0.0, 0.022, 0.016), 0.65 * smoothstep(0.50, 0.68, noise(p * 0.45 + 33.0)) * smoothstep(0.25, 0.8, edge)); c = mix(c, seam * 0.6, gap);
		// snow, blown against the edge and into the seams
		float s = noise(p * vec2(0.42, 0.55) + 61.0) * 0.66 + noise(p * 1.3 + 14.0) * 0.26 + noise(p * 4.2) * 0.08 + mix(-0.10, 0.17, smoothstep(0.60, 1.0, edge)) + 0.035 * step(ey, 0.06) - 0.30 * smoothstep(0.955, 0.99, edge); float lies = smoothstep(0.700, 0.730, s); float thick = smoothstep(0.730, 0.83, s); c = mix(c, mix(inlay * vec3(0.70, 0.76, 0.94), inlay, thick) * (0.94 + 0.10 * noise(p * 6.0)), lies * mix(0.80, 0.96, thick)); c = mix(c, inlay * 1.08, (smoothstep(0.725, 0.740, s) - smoothstep(0.755, 0.785, s)) * 0.5);
	}
	if (cracked > 0.5) {
		float r = length(p); float a = atan(p.y, p.x) / 6.28318 + 0.5 + (noise(p * 1.9) - 0.5) * 0.16; float w = 6.28318 * r / 7.0; float ray = abs(fract(a * 7.0) - 0.5) * w; float loop_ = abs(r - 1.05 - (noise(p * 2.3 + 5.0) - 0.5) * 0.8); float g2 = min(ray, loop_); float wide = 0.035 + 0.15 * split;
		c = mix(c, stone * 1.7 + 0.08, 0.40); c = mix(c, min(c * 1.4, vec3(1.0)), cut(wide + 0.05 - g2) * 0.7); c = mix(c, seam * 0.4, cut(wide - g2)); shine *= 0.0;
	}
	ALBEDO = c; EMISSION = shine; ROUGHNESS = 1.0;
}
void light() { float d = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += smoothstep(0.0, 0.62, d) * ATTENUATION * LIGHT_COLOR / PI; }
