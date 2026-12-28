// Still and running water, drawn: deep in the middle, clear at the bank, with a moving net of light on it and foam where it meets the stone.
// UV.x: metres from the bank. UV.y: how fast it runs here (toward +z). splash: where water falls in, and how wide.
shader_type spatial;
render_mode specular_disabled;
uniform vec3 deep : source_color = vec3(0.04, 0.24, 0.34); uniform vec3 mid : source_color = vec3(0.08, 0.42, 0.50); uniform vec3 shallow : source_color = vec3(0.27, 0.66, 0.72); uniform vec3 foam : source_color = vec3(0.86, 0.96, 0.98); uniform vec3 splash = vec3(0.0); varying vec3 w; uniform float dim = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 h2(vec2 p) { return vec2(h(p), h(p + 37.0)); }
uniform sampler2D dots : filter_linear, repeat_enable, hint_default_white;
float noise(vec2 p) { vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f); return textureLod(dots, (i + f + 0.5) / 256.0, 0.0).r; }
// a net: how near the border between two cells is
float net(vec2 p, float t) { vec2 i = floor(p); vec2 f = p - i; float a = 9.0; float b = 9.0; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); vec2 k = h2(i + o); vec2 d = o + 0.5 + 0.38 * sin(t + 6.28 * k) - f; float l = dot(d, d); if (l < a) { b = a; a = l; } else if (l < b) b = l; } return sqrt(b) - sqrt(a); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (UV.x < -0.50) discard; float bank = UV.x + 0.30; float run = UV.y; vec2 p = w.xz; float t = TIME; vec2 go = vec2(0.0, run); float ph = fract(t * 0.35); float ph2 = fract(t * 0.35 + 0.5); float bl = abs(ph - 0.5) * 2.0;   // two copies that take turns, so it never tears
	vec2 q1 = p - go * (ph - 0.5) * 2.4; vec2 q2 = p - go * (ph2 - 0.5) * 2.4 + 7.3; vec2 s = vec2(1.0, mix(1.0, 0.45, clamp(run, 0.0, 1.0)));
	float n = mix(noise(q1 * s * 1.3), noise(q2 * s * 1.3), bl); float a = mix(net(q1 * s * 0.95 + n * 0.35, t * 0.9), net(q2 * s * 0.95 + n * 0.35, t * 0.9), bl); float b = mix(net(q1 * s * 2.1 + 3.0, t * 1.3), net(q2 * s * 2.1 + 3.0, t * 1.3), bl);
	float d = bank + (n - 0.5) * 0.55; vec3 c = mix(shallow, mid, smoothstep(0.05, 0.75, d)); c = mix(c, deep, smoothstep(0.6, 1.9, d)); c = mix(c, vec3(0.16, 0.13, 0.26), smoothstep(0.02, -0.12, d)); c = mix(c, c * 1.35 + 0.03, (1.0 - smoothstep(0.03, 0.09, a)) * 0.65); c = mix(c, c * 0.82, (1.0 - smoothstep(0.02, 0.07, b)) * 0.5);
	float glint = smoothstep(0.80, 0.86, noise(vec2(p.x * 0.8 + t * 0.12, p.y * 3.4)) * 0.6 + n * 0.4); c = mix(c, vec3(1.0, 0.86, 0.90), glint * 0.55);   // the sky in it
	float edge = 1.0 - smoothstep(0.0, 0.05, d - 0.10 - 0.05 * sin(t * 1.6 + p.x * 1.4 + p.y * 1.1)); float second = smoothstep(0.03, 0.0, abs(d - 0.36 - 0.07 * sin(t * 1.1 + p.y * 1.7)) - 0.018) * step(0.42, n); edge *= smoothstep(-0.16, -0.02, d); float f = max(edge, second * 0.6);
	f = max(f, smoothstep(0.10, 0.0, b) * smoothstep(0.35, 1.0, run) * smoothstep(0.45, 0.6, n) * 0.9);
	if (splash.z > 0.0) { vec2 e = (p - splash.xy) * vec2(0.62, 1.0); float r = length(e) + (n - 0.5) * 0.35; f = max(f, 1.0 - smoothstep(splash.z * 0.55, splash.z * 0.62, r)); float ring = fract(r * 1.5 - t * 0.9); f = max(f, smoothstep(0.12, 0.0, abs(ring - 0.5) - 0.05 - 0.05 * n) * (1.0 - smoothstep(splash.z * 0.6, splash.z * 1.9, r)) * 0.75); }
	c = mix(c, foam, clamp(f, 0.0, 1.0)); ALBEDO = c * mix(1.0, 0.25, dim); EMISSION = c * 0.16 * (1.0 - dim); ROUGHNESS = 1.0; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void light() { DIFFUSE_LIGHT += 0.85 * mix(0.45, 1.0, ATTENUATION) * LIGHT_COLOR / PI; }
