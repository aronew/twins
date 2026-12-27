shader_type spatial;
render_mode unshaded, cull_disabled;
#include "toon.gdshaderinc"
void fragment() {
	vec2 u = COLOR.rg; float t = game_time * 1.4;
	float a = vnoise(vec3(u.x * 9.0, u.y * 7.0 - t * 1.6, 0.0)); float b = vnoise(vec3(u.x * 22.0, u.y * 5.0 - t * 2.4, 5.0));
	float edge = smoothstep(0.42, 0.5, abs(u.x - 0.5) + (a - 0.5) * 0.10);
	vec3 c = mix(vec3(0.05, 0.42, 0.72), vec3(0.16, 0.74, 0.90), smoothstep(0.35, 0.5, a));
	c = mix(c, vec3(0.55, 0.95, 1.0), step(0.64, b)); c = mix(c, vec3(1.0), max(step(0.80, b * 0.7 + a * 0.4), edge * 0.85));
	ALBEDO = c; ALPHA = 1.0 - smoothstep(0.72, 1.0, u.y + (a - 0.5) * 0.2);
}
