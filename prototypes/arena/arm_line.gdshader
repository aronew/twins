// The thin dark edge round a tentacle.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "arm.gdshaderinc"
uniform vec3 color : source_color = vec3(0.05, 0.03, 0.14);
void vertex() { bend(VERTEX, NORMAL, 0.022); }
void fragment() { ALBEDO = color; }
