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
// Broken flagstones without end: how far inside one you are (below 0: between them), which one, and the way to its middle.
float slabs(vec2 p, out vec2 id, out vec2 at) {
	vec2 q = p / 1.32; vec2 c = floor(q); vec2 f = q - c; float a = 9.0; float b = 9.0; at = vec2(0.0); id = c; for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); vec2 z = o + 0.16 + 0.68 * vec2(h(c + o), h(c + o + 37.0)) - f; float d = dot(z, z); if (d < a) { b = a; a = d; id = c + o; at = z; } else if (d < b) { b = d; } } }
	return (sqrt(b) - sqrt(a)) * 0.66 - 0.055 + (noise(p * 4.0) - 0.5) * 0.06;
}
// Crimson Ruins (ruins.gd). The same kind of way on any island, from the great thing at the back to where people went. road: from x, z to x, z.
uniform vec4 road = vec4(0.0, -10.0, 0.0, 10.0); uniform vec4 stroke = vec4(1.0, 0.0, 99.0, 0.0);   // stroke: the line one sword drew over the floor: which way it faces, how far out it lies, and how deep it went
float off_road(vec2 p, out float k) { vec2 d = road.zw - road.xy; float l = max(length(d), 0.1); d /= l; k = dot(p - road.xy, d) / l; return abs(dot(p - road.xy, vec2(-d.y, d.x)) + 1.5 * sin(k * 4.2 + road.x) * smoothstep(0.1, 0.5, k)); }
float avenue(vec2 p, out vec2 id) {
	float k; float side = off_road(p, k); float in_ = 2.5 + 1.1 * (noise(p * 0.45 + 9.0) - 0.5) - side * mix(1.0, 1.25, clamp(k, 0.0, 1.0)); id = vec2(0.0); if (in_ < -0.4 || k > 1.1) return -1.0;
	vec2 at; float gap = slabs(p, id, at); float gone = step(h(id + 5.0), mix(0.05, 0.80, smoothstep(0.08, 0.95, k + max(0.0, 0.7 - in_) * 0.5))); float mk; float ms = off_road(p + at * 1.32, mk); return mix(gap, -1.0, max(gone, step(2.35, ms)));
}
float struck(vec2 p, out float wide) { vec2 n = stroke.xy; wide = stroke.w * smoothstep(4.5, -7.0, p.y); return abs(dot(p, n) - stroke.z); }
// Amber Meadow (meadow.gd). A shallow stream from the back edge to the front. brook: where it is at the middle, how it leans, how far it swings and how wide it is. How deep inside the water you are, in metres (below 0: on land).
uniform vec4 brook = vec4(99.0, 0.0, 1.0, 1.2); uniform float swing = 0.0;
float stream(vec2 p) { float a = p.y * 0.30 + swing; float x = brook.x + brook.y * p.y + brook.z * sin(a); float s = brook.y + brook.z * 0.30 * cos(a); return brook.w * (0.86 + 0.34 * noise(vec2(p.y * 0.42 + swing, 5.0))) - abs(p.x - x) / sqrt(1.0 + s * s); }
// The test island (isle.gd). The way from the stairs down to the front edge: broken flagstones, fewer and fewer. How far inside one you are (below 0: between them), and which one.
float trail(vec2 p, out vec2 id) {
	float k = (p.y + 9.2) / 20.0; float side = abs(p.x - 4.85 + 1.4 * k + 8.0 * k * k) * mix(1.0, 0.78, clamp(k, 0.0, 1.0)); float in_ = 2.35 + 1.1 * (noise(p * 0.45 + 9.0) - 0.5) - side; id = vec2(0.0); if (in_ < -0.4) return -1.0;
	vec2 at; float gap = slabs(p, id, at);
	float gone = step(h(id + 5.0), mix(0.04, 0.62, smoothstep(0.1, 1.0, k + max(0.0, 0.7 - in_) * 0.5))); vec2 mid = p + at * 1.32; float mk = (mid.y + 9.2) / 20.0; gone = max(gone, step(2.2, abs(mid.x - 4.85 + 1.4 * mk + 8.0 * mk * mk) * 0.85)); return mix(gap, -1.0, gone);
}
// Where one stroke of a sword went through all of it: how far the straight line is, and how wide the gap still is here.
float slit(vec2 p, out float wide) { wide = 0.11 * smoothstep(6.4, -4.0, p.y); return abs(p.x * 0.36 + p.y * 0.25 - 0.808) / 0.4383; }
