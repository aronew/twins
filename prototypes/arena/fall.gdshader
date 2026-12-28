// Falling water, painted: long soft sheets, a few crisp white threads, foam where it tips over and where it lands. far: how much of the air is in front of it.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
uniform sampler2D dots : filter_linear, repeat_enable, hint_default_white;
uniform vec3 deep : source_color = vec3(0.07, 0.40, 0.50); uniform vec3 mid : source_color = vec3(0.26, 0.68, 0.75); uniform vec3 light_ : source_color = vec3(0.84, 0.96, 0.97); uniform vec3 haze : source_color = vec3(0.7, 0.62, 0.93);
uniform float far = 0.0; uniform float long_ = 14.0; uniform float wide = 2.0; uniform float lands = 0.0; uniform float dim = 0.0;
float noise(vec2 p) { vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f); return textureLod(dots, (i + f + 0.5) / 256.0, 0.0).r; }
void fragment() {
	float x = (UV.x - 0.5) * wide; float y = UV.y * long_; float t = TIME; float s = 1.0 / (1.0 + 0.10 * long_ * (1.0 + 2.0 * far)); vec2 q = vec2((x + 0.05 * sin(y * 1.3 - t * 2.0)) * mix(1.0, 0.22, smoothstep(0.0, 0.5, far)), y * s * 1.6 - t * (1.5 + 0.5 * far) * (0.6 + s));
	float a = noise(q * vec2(3.2, 1.0) + 5.0) * 0.6 + noise(q * vec2(8.0, 1.7) + 40.0) * 0.4; float b = noise(q * vec2(13.0, 1.1) + 80.0); vec3 c = mix(deep, mid, smoothstep(0.30, 0.55, a)); c = mix(c, light_, smoothstep(0.58, 0.72, a) * 0.75); c = mix(c, light_, smoothstep(0.70, 0.76, b) * 0.8 * (1.0 - smoothstep(0.2, 0.5, far)));
	float lip = 1.0 - smoothstep(0.10, 0.34, y + 0.22 * noise(vec2(x * 4.0, t * 1.4))); c = mix(c, light_, lip * 0.9); float side = min(UV.x, 1.0 - UV.x) * wide - 0.10 * noise(vec2(y * 1.6 - t * 3.0, step(0.5, UV.x) * 9.0)); if (side < 0.02) discard; c = mix(c, light_, (1.0 - smoothstep(0.03, 0.10, side)) * 0.7);
	float end = mix(smoothstep(0.35, 0.97, UV.y + 0.18 * (a - 0.5)), smoothstep(0.80, 0.97, UV.y + 0.10 * (a - 0.5)), lands); c = mix(c, mix(haze, light_, max(lands, 0.35)), end); c = mix(c, haze, far); ALBEDO = c * mix(1.0, 0.18, dim); ALPHA = lands > 0.5 ? 1.0 : 1.0 - smoothstep(0.55, 1.0, UV.y + 0.15 * (a - 0.5));
}
