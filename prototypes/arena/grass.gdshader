// Tufts. They sway together in the wind, and bend away from the twins.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 who = vec3(0.0); uniform vec3 who2 = vec3(0.0, -99.0, 0.0); varying vec3 c; varying float up;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float k = UV.y * UV.y; float s = sin(TIME * 1.9 + w.x * 0.55 + w.z * 0.35) + 0.45 * sin(TIME * 4.3 + w.x * 1.7); vec3 push = vec3(s * 0.085, 0.0, s * 0.03) * k;
	vec2 d = w.xz - who.xz; float l = length(d); push.xz += d / max(l, 0.05) * smoothstep(1.35, 0.25, l) * (1.0 - smoothstep(0.4, 1.4, who.y)) * 0.42 * k; d = w.xz - who2.xz; l = length(d); push.xz += d / max(l, 0.05) * smoothstep(1.2, 0.25, l) * step(-50.0, who2.y) * 0.35 * k;
	VERTEX = (inverse(MODEL_MATRIX) * vec4((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + push, 1.0)).xyz; c = COLOR.rgb; up = UV.y; NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() { NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); ALBEDO = c * mix(0.42, 1.0, smoothstep(0.0, 0.75, up)) + vec3(0.09, 0.08, 0.02) * step(0.72, up); ROUGHNESS = 1.0; }
void light() { float d = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += smoothstep(0.0, 0.62, d) * ATTENUATION * LIGHT_COLOR / PI; }
