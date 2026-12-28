// Light you can see: a long soft beam that slowly comes and goes, with dust in it.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform vec3 tint : source_color = vec3(1.0, 0.78, 0.62); uniform float much = 0.35; uniform float dim = 0.0; uniform float seed = 0.0;
void fragment() { float x = abs(UV.x - 0.5) * 2.0; float side = pow(1.0 - x, 1.6); float along = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.55, UV.y); float band = 0.65 + 0.35 * sin(UV.x * 17.0 + seed * 5.0 + 0.6 * sin(TIME * 0.35 + seed)); ALBEDO = tint; ALPHA = side * along * band * much * (0.80 + 0.20 * sin(TIME * 0.5 + seed * 3.0)) * (1.0 - dim); }
