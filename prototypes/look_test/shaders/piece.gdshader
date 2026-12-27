// One cut-out piece of the painting that moves by itself. kind 0: a crown of leaves, 1: cloth on a pole, 2: something that hangs, 3: a floating island, 4: sky
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
global uniform float game_time;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform int kind = 0;
uniform vec2 size = vec2(100.0);      // in pixels of the painting
uniform vec2 pivot = vec2(0.0);       // 0 to 1 inside the piece: where it is held
uniform float move = 5.0;             // pixels
uniform float unit = 0.01;            // how long one of those pixels is out there
uniform vec4 push[8];
uniform vec2 corner = vec2(0.0);
float when() { return floor(game_time * 12.0) / 12.0; }
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float soft(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() {
	float t = when(); vec2 q = UV * size; vec2 p = corner + q; vec2 o = vec2(0.0);
	float gust = smoothstep(0.52, 0.80, soft(vec2(p.x * 0.0035 - t * 0.85, p.y * 0.0025)));
	if (kind == 0) { float far = clamp(distance(UV, pivot) * 1.6, 0.0, 1.0) * smoothstep(0.0, 70.0, p.x) * smoothstep(0.0, 60.0, p.y);      // held where the picture ends
		o = vec2(sin(t * 1.5 + p.x * 0.021 + p.y * 0.012) + 1.3 * gust, 0.75 * cos(t * 1.9 + p.x * 0.026)) * move * far; }
	if (kind == 1) { float down = UV.y * UV.y;
		o = vec2(sin(t * 3.0 - UV.y * 4.2) + 1.5 * gust, 0.25 * sin(t * 6.0 - UV.y * 5.0) - 0.5 * gust) * move * down; }
	if (kind == 2) { float down = pow(clamp((UV.y - pivot.y) / (1.0 - pivot.y), 0.0, 1.0), 1.4);
		o = vec2(sin(t * 2.2 - UV.y * 1.8 + corner.x) + 1.8 * gust, 0.0) * move * down; }
	if (kind == 3) { o = vec2(0.0, sin(t * 0.8 + corner.x) * move); }
	for (int i = 0; i < 8; i++) { vec2 d = p - push[i].xy; float r = length(d) / max(push[i].z * 1.5, 1.0); if (kind < 3) o += normalize(d + 0.001) * push[i].w * 0.7 * exp(-r * r * 2.0); }
	VERTEX += (vec3(1.0, 0.0, 0.0) * o.x + vec3(0.0, -1.1547, 0.0) * o.y) * unit;
}
void fragment() {
	float t = when(); vec2 uv = UV;
	if (kind == 4) { uv.x += t * 0.004; }
	vec4 c = texture(tex, clamp(uv, vec2(kind == 4 ? -9.0 : 0.002), vec2(kind == 4 ? 9.0 : 0.998)));
	if (kind == 1) {                                            // folds: one hard dark band and one light one wander down the cloth
		float f = fract(UV.y * 1.15 + UV.x * 0.25 - t * 0.55); c.rgb *= f < 0.20 ? vec3(0.80, 0.70, 0.86) : (f < 0.30 ? vec3(1.12, 1.10, 1.06) : vec3(1.0)); }
	if (kind == 0) { vec2 p = corner + UV * size; float g = soft(vec2(p.x * 0.012 - t * 1.6, p.y * 0.016)); c.rgb *= g > 0.70 ? 1.13 : 1.0; }
	ALBEDO = c.rgb; ALPHA = c.a;
}
