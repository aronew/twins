// A sword cut. The strip is bent into an arc here, and the light runs along it exactly as fast as the blade does.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
uniform float a0 = 2.0; uniform float a1 = -2.0; uniform float inner = 0.9; uniform float outer = 2.6;
uniform float t = 0.0; uniform vec3 tint : source_color = vec3(0.2, 0.8, 1.0); uniform float seed = 0.0; uniform float power = 1.0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void vertex() {
	float a = mix(a0, a1, UV.x); float taper = sin(3.14159 * clamp(UV.x * 0.94 + 0.03, 0.0, 1.0));
	float r = mix(outer - (outer - inner) * mix(0.12, 1.0, pow(taper, 0.8)), outer * mix(0.90, 1.0, taper), UV.y);
	VERTEX = vec3(sin(a) * r, 0.0, -cos(a) * r);
}
void fragment() {
	float head = 1.12 * (1.0 - pow(1.0 - clamp(t / 0.30, 0.0, 1.0), 2.2)); float back = head - UV.x;
	if (back < 0.0) discard;
	float v = max(UV.y, 0.0); float tip = smoothstep(0.0, 0.20, back); v = (v - (1.0 - tip)) / max(tip, 0.001); if (v < 0.0) discard;   // the leading end narrows to a point
	float len = mix(0.55, 1.15, smoothstep(0.1, 0.5, t)); float trail = clamp(1.0 - back / len, 0.0, 1.0);
	float g = texture(grain, vec2(UV.x * 0.55 - t * 0.25 + seed, v * 0.34 + seed)).r; float g2 = texture(grain, vec2(UV.x * 1.5 - t * 0.6 + seed, v * 1.1)).r;
	float wear = smoothstep(0.16, 0.95, t); float body = smoothstep(wear * 1.05 - 0.10, wear * 1.05 + 0.16, g * 0.62 + v * 0.42 * trail + trail * 0.12);
	float rimline = smoothstep(0.88, 0.97, v) * (1.0 - smoothstep(0.98, 1.0, v));
	float fill = (pow(v, 1.5) * 0.85 + smoothstep(0.55, 0.62, v + g2 * 0.12) * 0.40) * (0.50 + 0.70 * g2) * trail;
	float edge = exp(-back * 16.0) * (1.0 - smoothstep(0.30, 0.44, t));
	float ends = smoothstep(0.0, 0.07, UV.x) * (1.0 - smoothstep(0.96, 1.0, UV.x));
	float heat = (fill * 1.25 + rimline * trail * 1.35 + edge * v * 0.9) * body * ends * power;
	vec3 c = mix(tint * 0.55, tint, clamp(heat * 1.4, 0.0, 1.0)); c = mix(c, vec3(1.0), smoothstep(0.62, 1.25, heat));
	ALBEDO = c * heat * 1.25; ALPHA = clamp(heat * 0.90, 0.0, 0.95);
}
