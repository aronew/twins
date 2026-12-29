// The beam of the lighthouse: it goes round and round, and only shows where it points away from you.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform vec3 tint : source_color = vec3(1.0, 0.80, 0.52); uniform float much = 0.55; uniform float pace = 0.42; uniform float dim = 0.0; varying float away;
void vertex() { float a = TIME * pace; float c = cos(a); float s = sin(a); vec3 v = VERTEX; float way = UV2.x; VERTEX = vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c); away = smoothstep(0.30, -0.25, -s * way); }
void fragment() { float x = abs(UV.x - 0.5) * 2.0; float side = pow(max(1.0 - x, 0.0), 1.7); ALBEDO = tint; ALPHA = side * smoothstep(1.0, 0.0, UV.y) * smoothstep(0.0, 0.02, UV.y) * much * away * (1.0 - dim); }
