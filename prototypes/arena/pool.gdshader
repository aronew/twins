// The light at the feet of a twin: a soft round pool of their own colour, brighter at a thin ring.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
uniform vec3 tint : source_color = vec3(0.2, 0.45, 1.0); uniform float much = 1.0;
void fragment() { vec2 p = (UV - 0.5) * 2.0; float r = length(p); float soft = pow(max(1.0 - r, 0.0), 1.7); float ring = smoothstep(0.045, 0.0, abs(r - 0.36)); float a = (soft * 0.62 + ring * 0.34) * much; ALBEDO = tint * a * (1.0 + 0.55 * soft) + vec3(0.35, 0.45, 0.5) * ring * 0.4 * much; ALPHA = min(a * 0.62, 1.0); }
