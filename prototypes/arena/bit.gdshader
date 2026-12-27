// Sparks (streaks of light), dust (flat round puffs) and motes. Which one is in the alpha of the colour.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
varying vec4 c; varying flat vec4 k;
void vertex() { c = COLOR; k = INSTANCE_CUSTOM; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	if (k.x > 1.5) { float w = pow(UV.x, 0.7) * sqrt(max(1.0 - pow(UV.x, 9.0), 0.0)); if (abs(p.y) > w) discard; ALBEDO = c.rgb * (p.y < -w * 0.1 && UV.x > 0.5 ? 1.7 : 1.0); ALPHA = 1.0; }
	else if (k.x < 0.5) { float w = pow(UV.x, 0.8) * sqrt(max(1.0 - pow(UV.x, 8.0), 0.0)); float d = abs(p.y) / max(w, 0.001); if (d > 1.0) discard; float h = (1.0 - d) * 1.5 * k.y; ALBEDO = mix(c.rgb, vec3(1.0), smoothstep(0.7, 1.3, h)) * h; ALPHA = h * 0.3; }
	else { float a = clamp((0.72 * sqrt(k.y) - length(p)) / max(fwidth(p.x), 0.001) + 0.5, 0.0, 1.0); if (a < 0.01) discard; ALBEDO = c.rgb * a; ALPHA = a; }   // flat round puffs: where they overlap they merge into one cartoon cloud
}
