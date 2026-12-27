// A sea of clouds far below, warm where the sun goes down.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec2 at = vec2(0.0); uniform float dim = 0.0; varying vec2 w;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 q = w * vec2(0.055, 0.10) + vec2(TIME * 0.030, 0.0); float n = noise(q) * 0.6 + noise(q * 2.3 + 7.0) * 0.28 + noise(q * 5.1) * 0.12;
	float lay = smoothstep(0.34, 0.50, n) * 0.40 + smoothstep(0.50, 0.60, n) * 0.35 + smoothstep(0.62, 0.72, n) * 0.25; vec2 s = (w - at) / vec2(38.0, 34.0); float warm = clamp(0.5 - s.y * 0.75 + s.x * 0.35, 0.0, 1.0);
	vec3 deep = mix(vec3(0.045, 0.075, 0.20), vec3(0.17, 0.11, 0.31), warm); vec3 high = mix(vec3(0.12, 0.20, 0.42), vec3(0.55, 0.30, 0.46), warm * warm); ALBEDO = mix(deep, high, lay) * mix(1.0, 0.12, dim);
}
