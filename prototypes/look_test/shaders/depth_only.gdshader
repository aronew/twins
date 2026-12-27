// First pass for see-through characters: write depth, draw nothing, so limbs do not stack up.
shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled;
void fragment() { ALPHA = 0.0; }
