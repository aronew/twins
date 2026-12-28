// The living thundercloud: painted light on round puffs, dark creases where they meet, and lightning from inside.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 color : source_color = vec3(0.45, 0.28, 0.80); uniform float glow = 0.0; uniform float spark = 0.0;
uniform vec3 pulse : source_color = vec3(0.0); uniform float flash = 0.0; uniform vec3 flash_color : source_color = vec3(1.0);
uniform vec4 slice = vec4(0.0); uniform float sliced = 0.0; uniform float burn = 0.0; uniform vec3 burn_color : source_color = vec3(1.0);
varying vec3 wn; varying vec3 p;
void vertex() { wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (burn > 0.0 && fract(sin(dot(floor(p * 5.0), vec3(12.9, 78.2, 37.7))) * 43758.5) < burn) discard;
	vec3 n = normalize(wn); float wob = 0.10 * sin(p.x * 5.0 + p.y * 3.0 + TIME) + 0.08 * sin(p.y * 7.0 - p.z * 4.0); float k = n.y * 0.70 + n.z * 0.22 - n.x * 0.30 + wob;
	vec3 c = mix(color * 0.42, color * 0.74, smoothstep(-0.32, -0.26, k)); c = mix(c, color, smoothstep(0.10, 0.16, k)); c = mix(c, min(color * 1.30 + vec3(0.10, 0.08, 0.10), vec3(1.0)), smoothstep(0.55, 0.61, k));
	float edge = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0); c = mix(c, color * vec3(0.26, 0.20, 0.36), smoothstep(0.70, 0.84, edge));
	c += vec3(0.72, 0.62, 1.0) * spark * (0.30 + 0.5 * smoothstep(0.1, 0.7, 1.0 - edge)) + pulse * 0.6; ALBEDO = mix(c, flash_color, flash);
}
