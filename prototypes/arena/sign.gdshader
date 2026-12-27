// What tells you "this way": 0 arrows on the pad, 1 arrows rising above it, 2 a live cable, 3 a ring on the floor to stand in.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
#include "energy.gdshaderinc"
uniform int mode = 0; uniform float grow = 1.0; uniform float long_ = 30.0;
float arrow(vec2 p, float w, float thick) { return min(thick - abs(p.y + abs(p.x) * 0.72), w - abs(p.x)); }
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0); vec3 c = vec3(0.0); float a = 0.0; float px = max(fwidth(UV.y) * 2.0, 0.0005); float T = TIME; float r = length(p);
	if (mode == 0) {
		float in_ = (0.96 - r) / px; for (int i = 0; i < 3; i++) { float y = fract(T * 0.9 + float(i) / 3.0); float k = arrow(p - vec2(0.0, y * 1.7 - 0.75), 0.42, 0.13 * sin(y * PI)); lay(c, a, mix(CY, WHITE, y), min(k / px + 0.5, in_)); }
	} else if (mode == 1) {
		for (int i = 0; i < 3; i++) { float y = fract(T * 0.8 + float(i) / 3.0); float s = sin(y * PI); vec2 q = (p - vec2(0.0, y * 1.9 - 1.0)) * vec2(1.0, 1.55); float k = arrow(q, 0.50 * (1.0 - 0.35 * y), 0.13 * s); lay(c, a, INK, (k + 0.045 * s) / px); lay(c, a, mix(CY, CY2, y), k / px + 0.5); }
	} else if (mode == 2) {
		float y = abs(UV.y * 2.0 - 1.0); float w = fwidth(UV.y) * 2.0; if (UV.x > grow) discard; lay(c, a, INK, (0.62 - y) / w); lay(c, a, vec3(0.78, 0.84, 0.98), (0.36 - y) / w); float run = fract(UV.x * long_ * 0.28 - T * 2.4); lay(c, a, CY, min((0.44 - y) / w, (0.22 - abs(run - 0.5)) * 40.0)); lay(c, a, WHITE, min((0.20 - y) / w, (0.17 - abs(run - 0.5)) * 40.0)); float tip = grow < 1.0 ? step(grow - 0.03, UV.x) : 0.0; c = mix(c, vec3(1.3), tip);
	} else {
		float an = atan(p.y, p.x) + T * 0.8; float b = 0.055 - abs(r - 0.84); float dash = cut(sin(an * 6.0) + 0.55); lay(c, a, INK, (b + 0.03) / px * dash); lay(c, a, WHITE, min(b / px + 0.5, dash)); lay(c, a, mix(CY, WHITE, 0.4), arrow(p - vec2(0.0, 0.10 + 0.10 * sin(T * 5.0)), 0.40, 0.12) / px + 0.5); lay(c, a, CY, (0.03 - abs(r - fract(T * 0.7) * 0.8)) / px * step(0.001, 1.0));
	}
	a *= mode == 2 ? 1.0 : clamp(grow * 3.0, 0.0, 1.0); ALBEDO = c * a; ALPHA = a;
}
