// The sky: two colours top to bottom, and banks of round clouds with crisp edges that drift by.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec2 at = vec2(0.0); uniform float dim = 0.0; uniform vec3 top : source_color = vec3(0.5, 0.72, 0.99); uniform vec3 low : source_color = vec3(0.84, 0.84, 0.98); uniform vec3 cloud : source_color = vec3(0.92); uniform vec3 shade : source_color = vec3(0.7); uniform float swirl = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// A bank of cloud: many balls of different sizes sitting on a line. Gives the height of the outline, and how far below it you are in the ball itself.
vec2 heap(vec2 p, float s) {
	float top_ = -9.0; float ball = -9.0;
	for (int i = -1; i <= 1; i++) { float c = floor(p.x) + float(i); float k = h(vec2(c, s)); float r = 0.34 + 0.42 * k; vec2 d = vec2(p.x - c - 0.5 - 0.3 * (h(vec2(c, s + 7.0)) - 0.5), p.y - 0.34 * h(vec2(c, s + 3.0)) + 0.18); float v = r - length(d); top_ = max(top_, v); ball = max(ball, v - 0.25 * length(d - vec2(-0.12, 0.16))); }
	return vec2(max(top_, -(p.y + 0.16 + 0.13 * sin(p.x * 1.9 + s) + 0.06 * sin(p.x * 4.3 + s * 2.0))), ball);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0) * vec2(1.7778 * 1.25, 1.0) ; vec3 c = mix(low, top, smoothstep(-0.9, 0.9, p.y + 0.12 * p.x)); vec2 go = at * vec2(0.011, -0.009);
	if (swirl > 0.01) {   // the storm over home: arms of blue and violet that turn in to a bright eye
		vec2 q = (p - vec2(0.12, 0.70) + vec2(at.x, -at.y) * vec2(0.006, 0.004)) * vec2(1.0, 1.75); float r = length(q); float a = atan(q.y, q.x) / 6.28318; float turn = a + 0.42 * log(r + 0.02) + TIME * 0.018; float n = h(floor(vec2(turn * 9.0, 1.0))) * 0.4; float arm = fract(turn * 3.0); float fine = fract(turn * 9.0 + r * 1.5); float reach = 1.0 - smoothstep(0.50, 1.02, r + 0.16 * sin(turn * 18.85) + n * 0.12);
		vec3 s = mix(vec3(0.14, 0.24, 0.72), vec3(0.24, 0.42, 0.92), step(0.35, arm)); s = mix(s, vec3(0.50, 0.32, 0.90), step(0.62, arm) * step(arm, 0.90)); s = mix(s, vec3(0.82, 0.48, 0.98), step(0.72, arm) * step(arm, 0.80) * step(0.4, fine)); s = mix(s, vec3(0.42, 0.80, 1.0), step(0.86, fine) * step(r, 0.62)); s = mix(s, vec3(0.62, 0.95, 1.0), 1.0 - smoothstep(0.10, 0.17, r + 0.05 * sin(turn * 37.7))); s = mix(s, vec3(0.94, 1.0, 1.0), 1.0 - smoothstep(0.035, 0.06, r));
		c = mix(c, s, reach * swirl * 0.94);
	}
	for (int i = 0; i < 5; i++) {
		float f = float(i); float near = 0.35 + f * 0.18; float s = f * 13.0; float line = 0.95 - f * 0.52; float y = mod(p.y - line - go.y * near + 1.6, 3.2) - 1.6; float x = p.x * (1.9 - f * 0.18) + go.x * near * 1.9 + TIME * (0.010 + 0.006 * f) + s;
		float z = 0.34 + 0.05 * f; vec2 q = vec2(x, y / z); vec2 big = heap(q, s); vec2 small = heap(q * 2.3 + vec2(5.0, -0.55), s + 2.0) / 2.3; float gap = 1.1 * smoothstep(0.15, -0.75, sin(x * 0.8 + s * 1.7)); float v = max(big.x, small.x) - gap; float px = max(fwidth(q.y), 0.0005) * 1.5;
		float k = clamp(v / px + 0.5, 0.0, 1.0) * smoothstep(-1.5, -0.1, q.y); float light = max(big.y, small.y) - gap; vec3 body = mix(shade, cloud, 0.28 + 0.4 * smoothstep(-0.9, 0.5, q.y)); body = mix(body, cloud, clamp((light - 0.02) / px, 0.0, 1.0) * 0.65); c = mix(c, mix(body, c, 0.42 - f * 0.08), k);
	}
	ALBEDO = min(c, vec3(0.93)) * mix(1.0, 0.13, dim);
}
