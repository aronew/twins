// The island: paint projected onto floor and upright walls. Plants bend from their root and lean away from whatever rushes past,
// water falls in drawn strokes, glass glints. Everything that moves is held for two frames, like the drawings in Dead Sols.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
global uniform float game_time;
uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D motion : filter_linear, repeat_disable;      // R how much it sways, G falling water, B glass
uniform mat4 paint_camera;
uniform vec3 shadow_tint = vec3(0.27, 0.31, 0.85);
uniform float receives_shadow = 1.0;
uniform float cloud_shade = 0.0;                               // 1: the shadow of a cloud drifts over it
uniform vec4 push[8];                                          // what shoves the plants aside: x, y, how wide, how hard, in pixels of the painting
const vec2 PX = vec2(1672.0, 941.0);
varying vec4 clip;
varying vec3 at;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float soft(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; clip = paint_camera * vec4(at, 1.0); }
void fragment() {
	vec2 uv = clip.xy / clip.w * 0.5 + 0.5; uv.y = 1.0 - uv.y;
	vec2 p = uv * PX; float t = floor(game_time * 12.0) / 12.0;
	vec3 m = texture(motion, uv).rgb;
	// wind: a slow sway of its own for every plant, and gusts that run across the island from left to right
	float own = soft(p * 0.011) * 6.28; float gust = smoothstep(0.52, 0.80, soft(vec2(p.x * 0.0035 - t * 0.85, p.y * 0.0025)));
	vec2 off = vec2(sin(t * 2.1 + own) * 5.0 + gust * (9.0 + 3.0 * sin(t * 9.0 + own)), cos(t * 1.7 + own) * 1.6) * m.r;
	for (int i = 0; i < 8; i++) {
		vec2 d = p - push[i].xy; d.y *= 1.7; float r = length(d) / max(push[i].z, 1.0);
		off += normalize(d + 0.001) * vec2(1.0, 0.5) * push[i].w * exp(-r * r * 2.2) * smoothstep(0.02, 0.35, m.r);
	}
	vec4 c = texture(plate, uv - off / PX);
	if (m.g > 0.05) {                                           // long strokes run down the painted water
		float n = 0.60 * soft(vec2(p.x * 0.30, p.y * 0.016 - t * 3.6)) + 0.40 * soft(vec2(p.x * 0.62 + 5.0, p.y * 0.030 - t * 5.2));
		vec3 deep = vec3(0.10, 0.52, 0.76); vec3 pale = vec3(0.86, 0.99, 1.0);
		c.rgb = mix(c.rgb, n > 0.60 ? pale : (n < 0.36 ? mix(c.rgb, deep, 0.55) : c.rgb), m.g);
	}
	if (m.b > 0.05) {                                           // a hard bar of light slides over the crystals, and light runs round the gate
		float ring = step(0.75, m.b); float bar = fract((p.x * 0.55 + p.y) / 900.0 - t * 0.30);
		float turn = fract(atan(p.y - 215.0, p.x - 560.0) / 6.2832 - t * 0.16);
		float on = mix(step(0.955, bar) + step(0.925, bar) * step(bar, 0.940), step(0.80, turn) * 0.8, ring);
		c.rgb += vec3(0.42, 0.48, 0.42) * on * smoothstep(0.05, 0.45, m.b) * smoothstep(0.10, 0.45, c.g);
	}
	float shade = 0.0;                                          // the shadow of a cloud: a few round shapes with a hard edge, once in a while
	if (cloud_shade > 0.5) {
		vec2 q = at.xz - vec2(-17.0 + mod(game_time * 3.1, 60.0), 0.6); float d = 9.0;
		d = min(d, length(q * vec2(0.62, 1.0)) - 2.1); d = min(d, length(q - vec2(2.9, -0.9)) - 1.5); d = min(d, length(q - vec2(-3.0, 0.7)) - 1.4); d = min(d, length(q - vec2(0.9, 1.6)) - 1.3);
		shade = 1.0 - smoothstep(-0.03, 0.03, d);
	}
	ALBEDO = c.rgb; ROUGHNESS = 1.0; ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float take = 1.0 - shade * 0.50;
	ALBEDO *= mix(vec3(1.0), vec3(take), receives_shadow);
	EMISSION = c.rgb * mix(vec3(1.0), shadow_tint, receives_shadow);
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) { DIFFUSE_LIGHT += smoothstep(0.3, 0.7, ATTENUATION) * (1.0 - shadow_tint) * receives_shadow; }
	else { DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR / PI; }
}
