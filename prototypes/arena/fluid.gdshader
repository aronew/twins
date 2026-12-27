// Falling water, or whatever that pink stuff is: bright sheets with crisp streaks, foam at the lip, gone in the haze below.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
uniform vec3 color : source_color = vec3(0.2, 0.9, 0.84); uniform vec3 haze : source_color = vec3(0.6); uniform float dim = 0.0; uniform float long_ = 14.0;
float h(float n) { return fract(sin(n * 91.7 + 3.1) * 43758.5453); }
void fragment() {
	float y = UV.y * long_; float x = UV.x; float t = TIME; vec3 c = mix(color * 0.72, color, step(0.35, fract(x * 5.0 + h(floor(x * 5.0)) * 0.7)));
	for (int i = 0; i < 3; i++) { float f = float(i); float n = 7.0 + f * 4.0; float col = floor(x * n); float v = fract((y * 0.16 - t * (0.75 + 0.3 * h(col + f * 9.0))) + h(col + f * 31.0)); float u = abs(fract(x * n) - 0.5); c = mix(c, i == 2 ? color * 0.80 : mix(color, vec3(0.92, 0.97, 0.97), 0.55 + 0.25 * f), step(u, 0.36 * smoothstep(0.0, 0.35, v) * step(v, 0.42 + 0.2 * h(col)))); }
	float foam = 0.16 + 0.14 * sin(x * 23.0 + t * 5.0) + 0.10 * sin(x * 41.0 - t * 7.0); c = mix(c, vec3(0.92, 0.96, 0.97), step(y, foam)); float side = min(x, 1.0 - x) + 0.02 * sin(y * 3.0 - t * 9.0); if (side < 0.03) discard;
	ALBEDO = mix(min(c, vec3(0.92)), haze, smoothstep(0.35, 0.95, UV.y)) * mix(1.0, 0.18, dim); ALPHA = 1.0 - smoothstep(0.50, 0.97, UV.y + 0.10 * h(floor(x * 9.0)));
}
