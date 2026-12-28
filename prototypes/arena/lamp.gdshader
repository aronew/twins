// The light round a lantern or a carved cube: a soft glow in the air, and a pool of it on the floor. All of an island in one mesh.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform float dim = 0.0; varying vec3 c; varying vec2 k;   // k: 0 on the floor, 1 in the air; when it breathes
void vertex() { c = COLOR.rgb; k = UV2; }
void fragment() { float r = length(UV); float soft = pow(max(1.0 - r, 0.0), mix(1.5, 2.4, k.x)); ALBEDO = c * (1.0 - 0.8 * dim); ALPHA = soft * (0.92 + 0.08 * sin(TIME * 1.7 + k.y * 6.3)); }
