// Echo: a see-through body with no overlapping limbs. Each pixel blends with the scene BEHIND the
// character, so the nearest surface simply wins and the silhouette stays clean.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_always;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec3 color : source_color = vec3(0.36, 0.80, 0.78);
uniform float strength = 0.5;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float l = sqrt(max(dot(COLOR.rgb, vec3(0.3, 0.6, 0.1)), 0.0));      // keeps the face readable. Never below 0: one bad pixel, and the glow makes it a white blob
	vec3 c = color * (0.45 + l * 0.75) + vec3(0.10, 0.35, 0.34) * f;
	ALBEDO = mix(texture(screen, SCREEN_UV).rgb, c, strength); ALPHA = 1.0; }
