// The sky: two colours top to bottom, and banks of round clouds with crisp edges that drift by.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec2 at = vec2(0.0); uniform float dim = 0.0; uniform vec3 top : source_color = vec3(0.5, 0.72, 0.99); uniform vec3 low : source_color = vec3(0.84, 0.84, 0.98); uniform vec3 cloud : source_color = vec3(0.92); uniform vec3 shade : source_color = vec3(0.7); uniform float swirl = 0.0; uniform vec3 eye = vec3(0.12, 0.70, 1.0); uniform float dusk = 0.0; uniform float sunup = 0.0; uniform float maw = 0.0;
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
		vec2 q = (p - eye.xy + vec2(at.x, -at.y) * vec2(0.006, 0.004) * step(0.99, eye.z)) * vec2(1.0, 1.75) * eye.z; float r = length(q); float a = atan(q.y, q.x) / 6.28318; float turn = a + 0.42 * log(r + 0.02) + TIME * 0.018; float n = h(floor(vec2(turn * 9.0, 1.0))) * 0.4; float arm = fract(turn * 3.0); float fine = fract(turn * 9.0 + r * 1.5); float reach = 1.0 - smoothstep(0.50, 1.02, r + 0.16 * sin(turn * 18.85) + n * 0.12);
		vec3 s = mix(vec3(0.14, 0.24, 0.72), vec3(0.24, 0.42, 0.92), step(0.35, arm)); s = mix(s, vec3(0.50, 0.32, 0.90), step(0.62, arm) * step(arm, 0.90)); s = mix(s, vec3(0.82, 0.48, 0.98), step(0.72, arm) * step(arm, 0.80) * step(0.4, fine)); s = mix(s, vec3(0.42, 0.80, 1.0), step(0.86, fine) * step(r, 0.62)); s = mix(s, vec3(0.62, 0.95, 1.0), 1.0 - smoothstep(0.10, 0.17, r + 0.05 * sin(turn * 37.7))); s = mix(s, vec3(0.94, 1.0, 1.0), 1.0 - smoothstep(0.035, 0.06, r));
		c = mix(c, s, reach * swirl * 0.94);
	}
	if (dusk > 0.01) {   // the last of the day over Vesper's court: a big low sun behind the arches, and the sky warm all round it
		vec2 q = p - vec2(0.55, 0.60); float r = length(q * vec2(0.80, 1.35)); float px = max(fwidth(r), 0.0005); c = mix(c, vec3(1.0, 0.62, 0.58), dusk * 0.90 * exp(-r * r * 2.2)); c = mix(c, vec3(1.0, 0.78, 0.56), dusk * 0.85 * exp(-r * r * 9.0)); float d = length(q); c = mix(c, vec3(1.0, 0.88, 0.66), dusk * clamp((0.21 - d) / px + 0.5, 0.0, 1.0));
	}
	if (sunup > 0.01) {   // the morning after: a round sun where the storm was, with soft rays
		vec2 q = p - vec2(0.0, 0.52); float r = length(q); float a = atan(q.y, q.x); float ray = smoothstep(0.35, 0.75, 0.5 + 0.5 * sin(a * 11.0 + TIME * 0.10 + 0.8 * sin(a * 3.0))); float px = max(fwidth(r), 0.0005);
		c = mix(c, vec3(1.0, 0.86, 0.58), sunup * clamp(exp(-r * 1.7) * 0.95 + ray * 0.26 * (1.0 - smoothstep(0.2, 1.9, r)), 0.0, 1.0)); c = mix(c, vec3(1.0, 0.91, 0.66), sunup * 0.7 * clamp((0.36 - r) / px + 0.5, 0.0, 1.0)); c = mix(c, vec3(1.0, 0.97, 0.84), sunup * clamp((0.22 - r) / px + 0.5, 0.0, 1.0));
	}
	vec3 maw_ = c; float hide = 0.0;
	if (maw > 0.01) {   // the storm over the throne: a wide mouth of teal and violet that swallows the upper half of the sky, and a last bit of sunset under it
		c = mix(c, vec3(1.0, 0.74, 0.52), maw * 0.85 * (1.0 - smoothstep(0.1, 1.15, length((p - vec2(1.75, 0.02)) * vec2(0.62, 1.5)))));
		vec2 q = (p - vec2(0.0, 0.70)) * vec2(0.66, 1.30); float r = length(q); float a = atan(q.y, q.x); float w = a + 2.10 * log(r + 0.06) + TIME * 0.055; float s1 = sin(w * 3.0 + 0.6 * sin(r * 9.0)); float s2 = sin(w * 7.0 - r * 5.0 + 1.2 * sin(w * 3.0)); float s3 = sin(w * 16.0 + r * 11.0 + sin(w * 4.0));
		float mix_ = s1 * 0.55 + s2 * 0.30 + s3 * 0.15; vec3 s = mix(vec3(0.10, 0.09, 0.36), vec3(0.17, 0.16, 0.56), smoothstep(-0.35, -0.29, mix_)); s = mix(s, vec3(0.34, 0.20, 0.76), smoothstep(-0.05, 0.02, mix_)); s = mix(s, vec3(0.68, 0.30, 0.94), smoothstep(0.30, 0.35, mix_)); s = mix(s, vec3(0.96, 0.52, 0.98), smoothstep(0.62, 0.66, mix_));
		float tq = sin(w * 3.0 + 2.4 + 0.5 * sin(r * 6.0)) * 0.66 + s2 * 0.14 + s3 * 0.20; s = mix(s, vec3(0.05, 0.42, 0.62), smoothstep(0.34, 0.40, tq) * 0.9); s = mix(s, vec3(0.10, 0.72, 0.80), smoothstep(0.66, 0.71, tq)); s = mix(s, vec3(0.52, 0.98, 0.96), smoothstep(0.90, 0.93, tq) * step(r, 0.95)); s = mix(s, vec3(0.05, 0.05, 0.24), 1.0 - smoothstep(0.16, 0.30, r + 0.04 * s2));
		hide = maw * (1.0 - smoothstep(0.80, 1.06, r + 0.09 * s1 + 0.05 * s2 + 0.03 * s3)); maw_ = s;
	}
	for (int i = 0; i < 5; i++) {
		float f = float(i); float near = 0.35 + f * 0.18; float s = f * 13.0; float line = 0.95 - f * 0.52; float y = mod(p.y - line - go.y * near + 1.6, 3.2) - 1.6; float x = p.x * (1.9 - f * 0.18) + go.x * near * 1.9 + TIME * (0.010 + 0.006 * f) + s;
		float z = 0.34 + 0.05 * f; vec2 q = vec2(x, y / z); vec2 big = heap(q, s); vec2 small = heap(q * 2.3 + vec2(5.0, -0.55), s + 2.0) / 2.3; float gap = 1.1 * smoothstep(0.15, -0.75, sin(x * 0.8 + s * 1.7)); float v = max(big.x, small.x) - gap; float px = max(fwidth(p.y) / z, 0.0005) * 1.5;
		float k = clamp(v / px + 0.5, 0.0, 1.0) * smoothstep(-1.5, -0.1, q.y); float light = max(big.y, small.y) - gap; vec3 body = mix(shade, cloud, 0.28 + 0.4 * smoothstep(-0.9, 0.5, q.y)); body = mix(body, cloud, clamp((light - 0.02) / px, 0.0, 1.0) * 0.65); c = mix(c, mix(body, c, 0.42 - f * 0.08), k);
	}
	c = mix(c, maw_, hide);
	ALBEDO = min(c, vec3(0.93)) * mix(1.0, 0.13, dim);
}
