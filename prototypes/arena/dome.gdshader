// The bell: panes of clear glass, brighter at the rim, with one long shine. crack: how far it has broken, from the front outwards.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.30, 0.80, 0.92); uniform float crack = 0.0; uniform float flash = 0.0; uniform vec3 flash_color : source_color = vec3(1.0);
varying vec3 p; varying vec3 round_n;
vec2 h2(vec2 q) { return fract(sin(vec2(dot(q, vec2(127.1, 311.7)), dot(q, vec2(269.5, 183.3)))) * 43758.5453); }
void vertex() { p = VERTEX; round_n = (MODELVIEW_MATRIX * vec4(normalize(VERTEX * vec3(1.0, 1.25, 1.0)), 0.0)).xyz; }
void fragment() {
	float rim = 1.0 - clamp(dot(normalize(round_n), VIEW), 0.0, 1.0); float an = atan(p.x, -p.z) / 6.28318; float cut = an * 14.0; float row = p.y < 1.15 ? p.y / 1.15 : p.y < 1.85 ? 1.0 + (p.y - 1.15) / 0.70 : p.y < 2.35 ? 2.0 + (p.y - 1.85) / 0.50 : 3.0 + (p.y - 2.35) / 0.3; float yf = fract(row); float s1 = cut + floor(row) * 0.5 + yf * 0.5; float s2 = cut + floor(row) * 0.5 - yf * 0.5; float pane = fract(sin(floor(s1) * 7.3 + floor(s2) * 3.1 + floor(row) * 17.0) * 437.5);
	float w = length(p.xz) * 6.28318 / 14.0; float seam_ = 1.0 - smoothstep(0.012, 0.035, min(0.5 - abs(fract(s1) - 0.5), 0.5 - abs(fract(s2) - 0.5)) * w);
	float ring = min(abs(p.y - 1.15), min(abs(p.y - 1.85), abs(p.y - 2.35))); seam_ = max(seam_, 1.0 - smoothstep(0.010, 0.030, ring));
	vec3 c = mix(tint, vec3(0.80, 0.98, 1.0), step(0.62, pane) * 0.5); float al = 0.05 + 0.10 * step(0.62, pane) + 0.10 * step(0.86, pane) + 0.50 * smoothstep(0.42, 0.66, rim) + 0.30 * smoothstep(0.72, 0.80, rim);
	c = mix(c, vec3(0.88, 1.0, 1.0), seam_ * 0.6); al = max(al, seam_ * 0.30);
	float shine = step(abs(an + 0.115 - p.y * 0.018), 0.016 - 0.004 * p.y) * step(0.55, p.y) * step(p.y, 2.1) + step(abs(an + 0.070 - p.y * 0.018), 0.005) * step(0.8, p.y) * step(p.y, 1.8); c = mix(c, vec3(1.0), shine); al = max(al, shine * 0.62);
	if (crack > 0.0) {   // jagged lines
		vec2 q = vec2(an * 20.0, p.y * 2.2); vec2 i = floor(q); float d1 = 9.0; float d2 = 9.0; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); float e = length(o + h2(i + o) - fract(q)); if (e < d1) { d2 = d1; d1 = e; } else d2 = min(d2, e); }
		float far = length(vec2(an * 5.0, (p.y - 1.0) * 0.8)); float line = (1.0 - smoothstep(0.03, 0.07, d2 - d1)) * step(far, crack * 2.6); c = mix(c, vec3(1.0), line); al = max(al, line * 0.95);
	}
	ALBEDO = mix(c, flash_color, flash * 0.6); ALPHA = clamp(al + flash * 0.25, 0.0, 0.96);
}
