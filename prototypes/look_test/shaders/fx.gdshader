// Bullets, trails, ghosts. Values above 1.0 feed the glow pass; the core stays white so shape reads first.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled, depth_draw_never;
uniform vec3 color : source_color = vec3(1.0, 0.18, 0.62);
uniform float core = 0.55; uniform float energy = 2.2; uniform float alpha = 1.0;
uniform float rim_at = -1.0;   // > 0 adds a dark rim (hostile bullets use 0.42)
uniform float hot = 1.0;       // 0 = flat colour with no white-hot centre
uniform int mode = 0;   // 0 orb, 1 vertical-fade streak (UV.x along), 2 ghost fresnel
void fragment() {
	float f = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (mode == 0) { float k = smoothstep(core - 0.06, core + 0.06, f); ALBEDO = mix(color * energy, vec3(1.7), k);
		// dark rim: pink alone has no brightness contrast on the coral and lilac floors
		ALBEDO = mix(vec3(0.10, 0.01, 0.12), ALBEDO, smoothstep(rim_at - 0.05, rim_at + 0.05, f)); ALPHA = alpha; }
	else if (mode == 1) { float y = 1.0 - abs(UV.y * 2.0 - 1.0); float k = pow(max(UV.x, 0.0), 1.6) * smoothstep(0.0, 0.5, y); ALBEDO = mix(color * energy, vec3(1.8), smoothstep(0.55, 0.95, y) * UV.x * hot); ALPHA = k * alpha; }
	else { ALBEDO = color * energy; ALPHA = (0.42 + 0.58 * pow(1.0 - f, 1.4)) * alpha; }
}
