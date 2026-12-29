// Creepers and other loose leaves. Every corner brings its colour, and how much the wind moves it.
render_mode cull_disabled, specular_disabled;
#ifdef WINDOW
#include "window.gdshaderinc"
#endif
uniform vec3 haze : source_color = vec3(0.7, 0.62, 0.93); varying vec3 c; varying vec2 q;
void vertex() { c = COLOR.rgb; q = UV; float k = COLOR.a; vec3 p = VERTEX; VERTEX.x += (0.05 * sin(TIME * 2.1 + p.y * 1.6 + p.x * 0.9) + 0.04 * sin(TIME * 3.7 + p.y * 3.0) + 0.05) * k * 1.6; VERTEX.z += 0.05 * sin(TIME * 1.7 + p.y * 1.9 + p.x) * k; VERTEX += NORMAL * 0.012 * sin(TIME * 4.0 + p.x * 5.0 + p.y * 7.0); }
void fragment() {
#ifdef WINDOW
	{ vec4 at_w = INV_VIEW_MATRIX * vec4(VERTEX, 1.0); if (in_window(VERTEX, at_w, VIEW_MATRIX, PROJECTION_MATRIX) && window_dots(VERTEX, FRAGCOORD.xy, VIEW_MATRIX) < 0.0) discard; }
#endif
	float rib = 1.0 - smoothstep(0.02, 0.07, abs(q.x - 0.5)); ALBEDO = mix(c, c * 1.3, rib * 0.4) * mix(0.8, 1.1, q.y); ROUGHNESS = 1.0; NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL); BACKLIGHT = c * 0.5; }
void light() { float d = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += (smoothstep(-0.25, 0.75, d) * 0.7 + smoothstep(0.1, 0.3, d) * 0.3) * ATTENUATION * LIGHT_COLOR / PI; }
