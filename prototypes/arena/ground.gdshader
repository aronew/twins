// Dusk stone: large slabs with thin seams, a carved ring in the middle, a lit edge, and rock that fades into the clouds.
shader_type spatial;
render_mode specular_disabled;
uniform vec3 top : source_color = vec3(0.205, 0.300, 0.400); uniform vec3 low : source_color = vec3(0.13, 0.17, 0.33);
varying vec3 w; varying vec3 n;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = NORMAL; }
void fragment() {
	vec3 c;
	if (n.y > 0.5) {
		vec2 g = vec2(w.x + w.z, w.x - w.z) * 0.70711 / 2.4; g.x += floor(g.y) * 0.5; vec2 id = floor(g); vec2 f = fract(g); vec2 e = min(f, 1.0 - f); float px = max(fwidth(g.x + g.y), 0.0005);
		float seam = 1.0 - smoothstep(0.012, 0.012 + px * 1.6, min(e.x, e.y)); float bevel = 1.0 - smoothstep(0.02, 0.07, min(f.x, 1.0 - f.y));
		c = top * (0.90 + 0.16 * h(id) + 0.12 * (noise(w.xz * 0.55) - 0.5)); c = mix(c, c * 1.08, bevel * 0.6); c = mix(c, top * 0.80, seam);
		float r = length(w.xz); c = mix(c, vec3(0.15, 0.36, 0.42), (1.0 - smoothstep(4.55, 4.65, r)) * 0.55); c += vec3(0.11, 0.045, 0.02) * clamp((w.x - w.z) * 0.05 + 0.35, 0.0, 1.0); float ring = 1.0 - smoothstep(0.03, 0.03 + fwidth(r) * 1.5, min(abs(r - 4.6), min(abs(r - 4.95), abs(r - 1.7)))); c = mix(c, vec3(0.30, 0.62, 0.70), ring * 0.55);
		float edge = smoothstep(0.945, 0.96, UV.x); c = mix(c, vec3(0.52, 0.58, 0.62), edge * 0.8);
	} else {
		float k = clamp(-w.y / 6.5, 0.0, 1.0); float rock = noise(vec2(UV.x * 2.0, w.y * 0.5)); c = mix(top * 0.80, low, k) * (0.85 + 0.3 * rock); if (w.y > -0.22) c = vec3(0.44, 0.52, 0.60); EMISSION = vec3(0.12, 0.15, 0.36) * smoothstep(0.3, 1.0, k);
	}
	ALBEDO = c; ROUGHNESS = 1.0;
}
