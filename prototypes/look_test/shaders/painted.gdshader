// A painting projected from the game camera onto simple geometry.
// The paint is shown exactly as painted, but still takes live shadows, light, wind and water.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
global uniform float game_time;
uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D motion : filter_linear, repeat_disable;                 // R sway, G falling water, B drifting cloud
uniform mat4 paint_camera;                                // view-projection the painting was made from
uniform vec3 shadow_tint = vec3(0.27, 0.31, 0.85);        // measured from the mockup's own shadows
uniform float receives_shadow = 1.0;
varying vec4 clip;
void vertex() { clip = paint_camera * MODEL_MATRIX * vec4(VERTEX, 1.0); }
void fragment() {
	vec2 uv = clip.xy / clip.w * 0.5 + 0.5; uv.y = 1.0 - uv.y;
	vec3 m = texture(motion, uv).rgb;
	vec2 w = vec2(sin(game_time * 2.0 + uv.x * 55.0 + uv.y * 31.0), cos(game_time * 1.6 + uv.x * 38.0)) * 0.0011 * m.r;
	w += vec2(sin(game_time * 0.5 + uv.y * 18.0), cos(game_time * 0.4 + uv.x * 14.0)) * 0.0016 * m.b;
	vec3 c = texture(plate, uv + w).rgb;
	// two offset phases, cross-faded, so the painted water falls for ever without stretching
	float p0 = fract(game_time * 1.1); float p1 = fract(game_time * 1.1 + 0.5);
	vec3 f = mix(texture(plate, uv - vec2(0.0, (p0 - 0.5) * 0.045)).rgb, texture(plate, uv - vec2(0.0, (p1 - 0.5) * 0.045)).rgb, abs(p0 * 2.0 - 1.0));
	c = mix(c, f, m.g);
	ALBEDO = c; ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	EMISSION = c * mix(vec3(1.0), shadow_tint, receives_shadow);
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) { DIFFUSE_LIGHT += smoothstep(0.3, 0.7, ATTENUATION) * (1.0 - shadow_tint) * receives_shadow; }
	else { DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR / PI; }
}
