// Mist lying between the cliffs below: wide soft drifts, never a straight edge.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.8); uniform float much = 0.5; varying vec3 w;
uniform sampler2D dots : filter_linear, repeat_enable, hint_default_white;   // random dots, given to every shader that paints (see World)
float noise(vec2 p) { vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f); return textureLod(dots, (i + f + 0.5) / 256.0, 0.0).r; }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { vec2 p = w.xz * vec2(0.035, 0.060) + vec2(TIME * 0.012, w.y); float n = noise(p) * 0.55 + noise(p * 2.3 + 5.0) * 0.30 + noise(p * 5.1 + 11.0) * 0.15; float e = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x) * smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.82, UV.y); ALBEDO = tint; ALPHA = smoothstep(0.32, 0.72, n) * much * e; }
