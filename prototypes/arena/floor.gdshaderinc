// What the floor looks like at a spot. The floor and the grass both ask this, so every blade grows out of the paint under it.
uniform vec3 base : source_color = vec3(0.70, 0.66, 0.20); uniform vec3 lit : source_color = vec3(0.80, 0.74, 0.20); uniform vec3 deep : source_color = vec3(0.55, 0.52, 0.12); uniform vec3 soil : source_color = vec3(0.4, 0.33, 0.12);
uniform int kind = 0; uniform float bare = 1.0;   // kind 1: a broken ring of paving. bare: how much of the grass is worn away
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
uniform sampler2D dots : filter_linear, repeat_enable, hint_default_white;   // random dots, given to every shader that paints (see World)
float noise(vec2 p) { vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f); return textureLod(dots, (i + f + 0.5) / 256.0, 0.0).r; }
// Wide, soft changes of colour, never patches with an outline.
vec3 turf(vec2 p) {
	float n = noise(p * vec2(0.13, 0.19) + 7.0) * 0.62 + noise(p * vec2(0.37, 0.52) + 2.0) * 0.38; vec3 c = mix(deep, base, smoothstep(0.26, 0.46, n)); return mix(c, lit, smoothstep(0.48, 0.70, n));
}
// 1 where feet have worn the grass away.
float worn(vec2 p) { float n = noise(p * vec2(0.24, 0.33) + 17.0) * 0.66 + noise(p * vec2(0.70, 0.95) + 5.0) * 0.25 + noise(p * 2.6) * 0.09; return smoothstep(0.615, 0.70, n) * bare; }
// The paving: how far inside a stone you are (below 0: between them), which stone, and where on it.
float paving(vec2 p, out vec2 id, out vec3 on) {
	float r = length(p); float ring = floor((r - 1.6) / 1.05); float rf = fract((r - 1.6) / 1.05); float cells = floor(6.2832 * (1.6 + (ring + 0.5) * 1.05) / 1.55); float a = (atan(p.y, p.x) / 6.28318 + 0.5) * cells + ring * 0.37; float ai = floor(a); float af = fract(a); float wide = 6.28318 * r / cells;
	id = vec2(ai, ring); on = vec3(af, rf, wide); float there = step(0.0, ring) * step(ring, 3.0) * step(0.40 + 0.11 * ring, h(vec2(ring * 7.0, mod(ai, cells)))); float e = min(min(af, 1.0 - af) * wide, min(rf, 1.0 - rf) * 1.05) - 0.055 + (noise(p * 4.0) - 0.5) * 0.10;
	float hub = 1.25 - r; return max(mix(-1.0, e, there), hub);
}
// What is left of an old path: squared stones laid slantwise, in patches.
float flags(vec2 p, float out_, out vec2 id) {   // out_: 0 in the middle of the island, 1 at its edge
	vec2 q = vec2(p.x * 0.88 + p.y * 0.47, p.y * 0.88 - p.x * 0.47) + vec2(noise(p * 1.3), noise(p * 1.3 + 9.0)) * 0.16; q.x += floor(q.y / 0.66) * 0.41; id = floor(q / vec2(0.98, 0.66)); vec2 f = fract(q / vec2(0.98, 0.66)); vec2 e = min(f, 1.0 - f) * vec2(0.98, 0.66);
	float here = noise(id * vec2(0.22, 0.15) + 61.0) * 0.8 + h(id + 2.0) * 0.2; return mix(-1.0, min(e.x, e.y) - 0.045 - 0.05 * h(id + 8.0), step(mix(0.86, 0.655, smoothstep(0.35, 0.95, out_)), here));
}
// Loose flat stones in the grass.
float loose(vec2 p, out vec2 z) {
	vec2 v = p / 2.9; vec2 vi = floor(v); vec2 vf = fract(v) - 0.5; float vh = h(vi + 3.0); vec2 o = (vec2(h(vi + 11.0), h(vi + 17.0)) - 0.5) * 0.5; z = (vf - o) * mix(vec2(1.0, 1.7), vec2(1.4, 1.2), h(vi + 23.0)); float an = atan(z.y, z.x);
	return mix(-1.0, (0.10 + 0.10 * h(vi + 29.0) - length(z) * (0.92 + 0.10 * cos(floor(an * 1.1 + vh * 6.0) * 2.4))) * 2.9, step(0.76, vh));
}
