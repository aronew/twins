// Snow coming down, or light rising from carved stone: small bits all round you, for ever.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform vec3 tint : source_color = vec3(1.0); uniform vec3 way = vec3(-0.5, -1.0, 0.1); uniform float size = 0.05; uniform vec3 focus = vec3(0.0); uniform float much = 0.0; varying float a; varying float sq;
void vertex() {
	vec4 r = COLOR; vec3 box = vec3(36.0, 11.0, 32.0); vec3 q = r.xyz * box + way * TIME * (0.7 + 0.6 * r.w) + vec3(sin(TIME * 0.9 + r.x * 40.0), 0.0, cos(TIME * 0.7 + r.y * 40.0)) * 0.35; vec3 o = vec3(focus.x, 5.0, focus.z); q = mod(q - o + box * 0.5, box) - box * 0.5; a = smoothstep(5.5, 3.5, abs(q.y)); q += o; sq = step(0.0, way.y);
	float t = TIME * (r.w - 0.5) * 2.0 * sq; vec2 v = VERTEX.xy * size * (0.55 + 0.9 * r.w); v = vec2(v.x * cos(t) - v.y * sin(t), v.x * sin(t) + v.y * cos(t)); VERTEX = q + (INV_VIEW_MATRIX * vec4(v, 0.0, 0.0)).xyz;
}
void fragment() { float r = length(UV - 0.5) * 2.0; ALBEDO = tint; ALPHA = a * much * mix(smoothstep(1.0, 0.55, r), 1.0, sq); }
