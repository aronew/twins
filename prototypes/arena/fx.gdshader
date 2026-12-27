// Every flat effect in the arena, drawn as hard-edged shapes on one quad.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform int mode = 0;          // 0 sword arc, 1 long cut, 2 shockwave, 3 star, 4 floor warning (circle), 5 floor warning (lane), 6 soft disc, 7 dash trail
uniform float t = 0.0;         // life, 0 to 1
uniform vec4 tint : source_color = vec4(0.2, 0.9, 1.0, 1.0);
uniform float arc = 2.1;       // sword arc, in radians
uniform float side = 1.0;      // which way the sword swings
uniform float seed = 0.0;
const vec3 INK = vec3(0.09, 0.06, 0.16);
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); vec3 c = tint.rgb; float a = 1.0;
	if (mode == 0) {
		float u = atan(p.x, -p.y) * side / arc + 0.5;
		float head = smoothstep(0.0, 0.38, t) * 1.05; float tail = smoothstep(0.22, 1.0, t) * 1.06;
		if (u < 0.0 || u > 1.0 || u < tail || u > head) discard;
		float along = clamp((u - tail) / max(head - tail, 0.001), 0.0, 1.0);
		float w = 0.52 * sin(3.14159 * pow(along, 1.7)) * (1.0 - t * 0.55);
		float d = (0.97 - r) / max(w, 0.0001);
		if (d < 0.0 || d > 1.0) discard;
		c = d < 0.10 ? INK : d < 0.62 ? vec3(1.0) : tint.rgb;
	} else if (mode == 1) {
		float w = sin(3.14159 * clamp(pow(UV.x, 0.8), 0.0, 1.0)) * (1.0 - smoothstep(0.15, 1.0, t));
		float d = abs(p.y) / max(w, 0.0001);
		if (d > 1.0 || UV.x > t * 6.0) discard;
		c = d < 0.45 ? vec3(1.0) : d < 0.80 ? tint.rgb : INK;
	} else if (mode == 2) {
		float e = 1.0 - pow(1.0 - t, 3.0); float w = 0.30 * (1.0 - t); float wob = 0.03 * sin(atan(p.y, p.x) * 11.0 + seed);
		float d = (e * 0.96 + wob * e - r) / max(w, 0.0001);
		if (d < 0.0 || d > 1.0) discard;
		c = d < 0.45 ? vec3(1.0) : tint.rgb; a = 1.0 - smoothstep(0.6, 1.0, t);
	} else if (mode == 3) {
		float ang = atan(p.y, p.x) + seed; float k = abs(fract(ang * 8.0 / 6.28318) * 2.0 - 1.0);
		float e = mix(0.30, 1.0, pow(k, 2.6)) * (1.0 - smoothstep(0.35, 1.0, t)) * smoothstep(-0.2, 0.25, t);
		if (r > e) discard;
		c = r < e * 0.66 ? vec3(1.0) : tint.rgb;
	} else if (mode == 4 || mode == 5) {
		float edge = mode == 4 ? 1.0 - r : min(1.0 - abs(p.x), (1.0 - abs(p.y)) * 3.0);
		float fill = mode == 4 ? r : 1.0 - UV.y;
		if (edge < 0.0) discard;
		a = edge < 0.05 ? 0.85 : edge < 0.11 ? 1.0 : fill < t ? 0.62 : 0.20; c = edge < 0.05 ? INK : tint.rgb;
	} else if (mode == 6) { a = (1.0 - smoothstep(0.55, 1.0, r)) * tint.a; }
	else {
		float w = pow(UV.x, 0.6) * (1.0 - t);
		if (abs(p.y) > w) discard;
		a = 0.75 * UV.x * (1.0 - t); c = abs(p.y) < w * 0.35 ? mix(tint.rgb, vec3(1.0), 0.7) : tint.rgb;
	}
	ALBEDO = c; ALPHA = a;
}
