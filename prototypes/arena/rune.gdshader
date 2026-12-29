// A sign cut into the stone, with light standing in it (models/runes.png holds the eight signs as distances). Each one breathes on its own; some have nearly gone out, and flicker.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D signs : filter_linear_mipmap; uniform vec3 core : source_color = vec3(0.96, 0.93, 1.0); uniform vec3 glow : source_color = vec3(0.52, 0.38, 1.0); uniform float dim = 0.0;
varying flat vec4 who;
void vertex() { who = INSTANCE_CUSTOM; }   // who: which sign, when it breathes, how bright, how much of a light it is without a sign
void fragment() {
	vec2 cell = vec2(mod(who.x, 4.0), floor(who.x / 4.0)); float d = textureLod(signs, (cell + clamp(UV, 0.01, 0.99)) / vec2(4.0, 2.0), 0.0).r; float px = fwidth(d) + 0.002; vec2 e = min(UV, 1.0 - UV); float in_ = smoothstep(0.0, 0.10, min(e.x, e.y));
	float beat = 0.80 + 0.20 * sin(TIME * 1.1 + who.y * 6.283); beat *= mix(1.0, step(0.32, fract(sin(floor(TIME * 9.0) * 12.9 + who.y * 78.2) * 437.5)) * 0.5 + 0.5, step(who.z, 0.42));
	float line = smoothstep(0.80 - px, 0.80 + px, d); float near = pow(clamp(d, 0.0, 1.0), 2.2); vec2 c = UV * 2.0 - 1.0; float round_ = pow(max(0.0, 1.0 - dot(c, c)), 2.0);
	ALBEDO = (core * line * 0.95 + glow * (near * 0.62 + 0.10)) * in_ * (1.0 - who.w) * beat * who.z * (1.0 - 0.6 * dim) + mix(glow, core, round_ * 0.4) * round_ * who.w * who.z * beat * (1.0 - 0.6 * dim);
}
