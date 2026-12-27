// Inverted hull ink line. Reads smoothed normals from CUSTOM0 so hard edges do not split the line.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
global uniform float game_time;
uniform float width_px = 1.9;
uniform float focus_distance = 47.0;  // camera distance at which width_px is exact
uniform vec3 ink : source_color = vec3(0.22, 0.08, 0.24);
uniform float tint = 0.45;             // coloured ink: borrow a little of the surface colour
uniform float wave = 0.0;
void vertex() {
	if (wave > 0.0) { float u = -VERTEX.x; VERTEX.z += sin(u * 7.0 - game_time * 11.0) * 0.09 * u * wave; VERTEX.y += (0.10 * u + sin(u * 6.0 - game_time * 11.0 + 1.0) * 0.10 * u) * wave; }
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * CUSTOM0.xyz);
	vec2 d = normalize((PROJECTION_MATRIX * vec4(n, 0.0)).xy + vec2(1e-5));
	// constant pixel width up close, thinning out with distance
	float px = width_px * clamp(pow(focus_distance / clip.w, 1.6), 0.25, 1.25) * VIEWPORT_SIZE.y / 1080.0;
	clip.xy += d * px * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}
void fragment() { ALBEDO = mix(ink, COLOR.rgb * 0.30, tint); }
