// The skin of a tentacle: flat facets like cut glass, one colour that turns to pink at the tip.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "arm.gdshaderinc"
uniform vec3 color : source_color = vec3(0.16, 0.72, 0.86); uniform vec3 tip : source_color = vec3(0.85, 0.30, 0.86); uniform float hot = 0.0; uniform float flash = 0.0; uniform vec3 flash_color : source_color = vec3(1.0); uniform float dull = 0.0;
varying vec2 cell; varying float along;
void vertex() { along = VERTEX.y; cell = vec2(atan(VERTEX.z, VERTEX.x) / 6.28318 * 8.0, VERTEX.y * 26.0); bend(VERTEX, NORMAL, 0.0); }
void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); n = dot(n, VIEW) < 0.0 ? -n : n; NORMAL = normalize(mix(n, FRONT_FACING ? NORMAL : -NORMAL, 0.35));
	float k = fract(sin(dot(floor(cell + 0.001), vec2(12.99, 78.23))) * 43758.5); vec3 col = mix(color, tip, smoothstep(0.62, 0.98, along)); col = mix(col * 0.84, min(col * 1.16 + 0.05, vec3(1.0)), step(0.5, k)); col = mix(col, vec3(dot(col, vec3(0.35))) * vec3(0.8, 0.8, 1.05), dull);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); ALBEDO = mix(col, vec3(0.0), flash); ROUGHNESS = 1.0;
	EMISSION = mix(col * 0.16 + vec3(0.75, 0.9, 1.0) * edge * 0.35 + vec3(1.0, 0.12, 0.42) * hot * smoothstep(0.35, 1.0, along), flash_color, flash);
}
void light() { float q = dot(NORMAL, LIGHT); float s = smoothstep(-0.02, 0.10, q) * 0.80 + smoothstep(0.55, 0.62, q) * 0.20; DIFFUSE_LIGHT += s * mix(0.42, 1.0, ATTENUATION) * LIGHT_COLOR / PI; }
