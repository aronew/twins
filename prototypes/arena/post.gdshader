// The lens: a soft dark edge always, and for a few frames on a big hit the picture pulls apart toward the corners.
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear; uniform float punch = 0.0; uniform float hurt = 0.0; uniform float dim = 0.0;
void fragment() {
	vec2 d = SCREEN_UV - 0.5; float r = dot(d, d) * 2.0; vec3 c;
	if (punch > 0.02) { vec2 o = d * punch * 0.022 * (0.3 + r); c = vec3(0.0); for (int i = 0; i < 4; i++) { float k = float(i) / 3.0; c.r += texture(screen, SCREEN_UV - o * (k * 1.6 + 0.25)).r; c.g += texture(screen, SCREEN_UV - o * k * 1.3).g; c.b += texture(screen, SCREEN_UV - o * (k * 1.3 - 0.25)).b; } c *= 0.25; }
	else c = texture(screen, SCREEN_UV).rgb;
	c *= 1.0 - smoothstep(0.35, 1.25, r) * (0.45 + 0.35 * dim); c = mix(c, vec3(1.0, 0.10, 0.14), hurt * smoothstep(0.25, 1.1, r) * 0.45); COLOR = vec4(c, 1.0);
}
