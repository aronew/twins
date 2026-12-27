// A thin dark edge around every body.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec3 color : source_color = vec3(0.04, 0.03, 0.09); uniform float width = 0.013;
uniform vec4 slice = vec4(0.0); uniform float sliced = 0.0; uniform float burn = 0.0; uniform float flash = 0.0; uniform vec3 flash_color : source_color = vec3(1.0);
varying vec3 w;
void vertex() { VERTEX += NORMAL * width; w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { if (sliced > 0.5 && dot(w, slice.xyz) < slice.w || burn > 0.02) discard; ALBEDO = mix(color, flash_color, flash); }
