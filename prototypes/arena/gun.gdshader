// What the guns throw: 0 the disc, 1 its tail, 2 a lantern, 3 where it will land, 4 a beam. Flat colours, crisp edges.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
#include "energy.gdshaderinc"
varying flat vec4 k;
void vertex() { k = INSTANCE_CUSTOM; }
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0); float px = max(fwidth(p.y), 0.0005); float r = length(p); vec3 c = vec3(0.0); float a = 0.0; float T = TIME;
	vec3 low = k.y > 1.5 ? vec3(1.0, 0.72, 0.16) : k.y > 0.5 ? VI : CY; vec3 mid = k.y > 1.5 ? vec3(1.0, 0.93, 0.62) : k.y > 0.5 ? VI2 : CY2;
	if (k.x < 1.5) {          // a small sun: eight hooked rays round a bright ring
		float f = k.x < 0.5 ? 1.0 : 0.0; float an = atan(p.y, p.x); float teeth = fract(an / 6.28318 * 8.0 + T * 7.0 + r * 1.1); float R = mix(0.62, 0.98, pow(teeth, 1.6));
		if (f > 0.5) { lay(c, a, INK, (R + 0.05 - r) / px + 0.5); lay(c, a, low, (R - r) / px + 0.5); lay(c, a, mid, (R * 0.80 - r) / px + 0.5); lay(c, a, WHITE, (0.075 - abs(r - 0.50)) / px + 0.5); lay(c, a, INK, (0.36 - r) / px + 0.5); lay(c, a, WHITE, (0.28 - r) / px + 0.5); }
		else { float m = clamp((R - r) / px + 0.5, 0.0, 1.0) * k.z * k.z; c = low * m * 0.55; a = m * 0.22; }
	} else if (k.x < 2.5) {   // a paper lantern with light inside
		vec2 q = abs(p); float body = min(0.50 - q.x - q.y * 0.16, 0.56 - q.y); float caps = min(0.30 - q.x, 0.16 - abs(q.y - 0.62)); lay(c, a, INK, (max(body, caps) + 0.07) / px + 0.5); lay(c, a, low, body / px + 0.5); lay(c, a, mid, min(body - 0.07, 0.30 - q.x) / px + 0.5); lay(c, a, WHITE, (0.23 - length(p * vec2(1.0, 0.72))) / px + 0.5); lay(c, a, INK, min(body, 0.028 - abs(q.y - 0.26)) / px + 0.5); lay(c, a, vec3(1.0, 0.74, 0.24), caps / px + 0.5);
		float g = pow(max(1.0 - r, 0.0), 2.0) * (1.0 - a); c += low * g * 0.8; a += g * 0.15;
	} else if (k.x < 3.5) {   // the ring closes as it comes down
		float in_ = mix(1.0, 0.24, k.z); lay(c, a, low, (0.030 - abs(r - 0.94)) / px + 0.5); a *= 0.5; c *= 0.5; lay(c, a, mid, (0.026 - abs(r - in_ * 0.94)) / px + 0.5); float m = (1.0 - smoothstep(0.0, 0.94, r)) * 0.10; c += low * m; a += m * 0.4;
	} else {                  // a beam: a white thread in a coloured sleeve, with beads running along it
		vec2 q = vec2((p.x + 1.0) * k.z, p.y); float end_ = min(q.x, 2.0 * k.z - q.x); float taper = smoothstep(0.0, 0.9, end_); float wob = 0.06 * sin(q.x * 3.0 - T * 40.0 + k.w * 9.0); float d = abs(q.y - wob * taper); float w = 0.26 * taper * (0.88 + 0.12 * sin(T * 70.0));
		float g = pow(max(1.0 - abs(p.y), 0.0), 2.5) * taper; c = low * g * 0.75; a = g * 0.20; lay(c, a, low, (w - d) / px + 0.5); lay(c, a, mid, (w * 0.66 - d) / px + 0.5); lay(c, a, WHITE, (w * 0.36 - d) / px + 0.5);
		for (int i = 0; i < 2; i++) { float s = i == 0 ? 1.0 : -1.0; float y = s * 0.44 * taper * sin(q.x * 2.2 - T * 26.0); lay(c, a, i == 0 ? mid : low, (0.055 - abs(q.y - y)) / px + 0.5); }
		float b = fract(q.x * 0.16 - T * 4.0); vec2 o = vec2((b - 0.5) / 0.16, q.y); lay(c, a, WHITE, (0.40 * taper - abs(o.x) * 0.45 - abs(o.y)) / px + 0.5);
	}
	if (a < 0.003 && max(c.r, c.b) < 0.003) discard;
	ALBEDO = c; ALPHA = clamp(a, 0.0, 1.0);
}
