// Clouds that rush past and close over the screen while you fly: banks of round puffs, two flat tones each, near ones faster than far ones.
shader_type canvas_item;
render_mode unshaded;
uniform float cover = 0.0;      // 0 open sky, 1 nothing but cloud
uniform float run = 0.0;        // how far the clouds have gone past, in screens
uniform vec3 light : source_color = vec3(0.98, 0.97, 1.0); uniform vec3 shade : source_color = vec3(0.70, 0.74, 0.96); uniform vec3 deep : source_color = vec3(0.45, 0.52, 0.90);
uniform vec2 size = vec2(1600.0, 900.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// A bank of cloud, the same as in the sky: balls of different sizes on a line. How far under its outline you are, and how far inside the lit part of a ball.
vec2 heap(vec2 p, float s) {
	float top_ = -9.0; float ball = -9.0;
	for (int i = -1; i <= 1; i++) { float c = floor(p.x) + float(i); float k = h(vec2(c, s)); float r = 0.36 + 0.42 * k; vec2 d = vec2(p.x - c - 0.5 - 0.3 * (h(vec2(c, s + 7.0)) - 0.5), p.y - 0.34 * h(vec2(c, s + 3.0)) + 0.18); float v = r - length(d); top_ = max(top_, v); ball = max(ball, v - 0.25 * length(d - vec2(-0.12, 0.16))); }
	return vec2(max(top_, -(p.y + 0.16 + 0.13 * sin(p.x * 1.9 + s) + 0.06 * sin(p.x * 4.3 + s * 2.0))), ball);
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * size.x / size.y, 0.5 - UV.y) * 2.0; vec3 c = mix(shade, deep, 0.30 + 0.35 * (0.5 - 0.5 * p.y)); float a = smoothstep(0.72, 0.98, cover);
	for (int i = 0; i < 7; i++) {
		// each bank rushes down past you, the near ones faster and larger
		float f = float(i); float tall = 0.36 + 0.09 * f; float y = mod(p.y + run * (0.9 + 0.32 * f) - f * 0.83 + 1.7, 3.4) - 1.7; vec2 q = vec2(p.x * (2.3 - 0.21 * f) + f * 17.3 + floor((p.y + run * (0.9 + 0.32 * f) - f * 0.83 + 1.7) / 3.4) * 5.7, y / tall);
		vec2 big = heap(q, f * 13.0); vec2 small = heap(q * 2.2 + vec2(4.0, -0.50), f * 13.0 + 2.0) / 2.2; float gap = (1.0 - cover) * (2.3 - 0.55 * abs(p.x)); float v = max(big.x, small.x) - gap; float px = max(fwidth(q.x), 0.0005) * 1.4;
		float k = clamp(v / px + 0.5, 0.0, 1.0) * smoothstep(-2.6 + 0.1 * f, -0.7, q.y) * step(-1.62, y); float lit = max(big.y, small.y) - gap; vec3 body = mix(mix(deep, shade, 0.55 + 0.06 * f), shade, smoothstep(-1.6, 0.2, q.y)); body = mix(body, light, 0.10 + 0.07 * f + 0.25 * smoothstep(-0.8, 0.5, q.y)); body = mix(body, light, clamp((lit - 0.02) / px, 0.0, 1.0) * 0.72);
		c = mix(c, body, k); a = max(a, k);
	}
	COLOR = vec4(c, a);
}
