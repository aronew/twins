// Branches you never see, high over an island. Only their shadow falls on it, and it stirs in the wind.
shader_type spatial;
render_mode cull_disabled;
void vertex() { float k = UV.x; VERTEX.x += (sin(TIME * 0.9 + UV.y) + 0.5 * sin(TIME * 2.1 + UV.y * 2.3)) * 0.10 * k; VERTEX.z += sin(TIME * 0.7 + UV.y * 1.7) * 0.08 * k; }
void fragment() { ALBEDO = vec3(0.0); }
