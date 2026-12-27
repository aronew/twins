// Panes of glass: a thin tint, brighter where a pane faces you, and one hard streak of light.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled;
varying vec3 col; varying vec3 p;
void vertex() { col = COLOR.rgb; p = VERTEX; }
void fragment() { float s = fract((p.x + p.y * 0.8 - p.z * 0.4) * 0.30); float streak = step(0.42, s) * step(s, 0.50) + step(0.55, s) * step(s, 0.575); ALBEDO = mix(col, vec3(1.0), streak * 0.7); ALPHA = 0.16 + 0.10 * (1.0 - abs(dot(NORMAL, VIEW))) + 0.26 * streak; }
