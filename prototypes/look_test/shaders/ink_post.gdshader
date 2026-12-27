// Full-screen pass: thin interior ink lines where the surface direction changes.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_test_disabled, depth_draw_never;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 ink : source_color = vec3(0.27, 0.10, 0.28);
uniform float strength = 0.55;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
float lin_depth(vec2 uv, mat4 inv) { vec4 v = inv * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0); return -v.z / v.w; }
void fragment() {
	vec2 px = 1.1 / VIEWPORT_SIZE; vec2 u = SCREEN_UV;
	vec3 a = texture(normal_tex, u + px * vec2(-1, -1)).xyz; vec3 b = texture(normal_tex, u + px * vec2(1, 1)).xyz;
	vec3 c = texture(normal_tex, u + px * vec2(1, -1)).xyz; vec3 d = texture(normal_tex, u + px * vec2(-1, 1)).xyz;
	float n = length(a - b) + length(c - d);
	float z = lin_depth(u, INV_PROJECTION_MATRIX);
	ALBEDO = ink; ALPHA = smoothstep(0.45, 0.95, n) * strength * smoothstep(70.0, 52.0, z);
}
