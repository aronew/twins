// A long torn cloth in the wind. UV.x: 0 where it is tied, 1 at the loose end. UV.y: across it.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 color : source_color = vec3(0.80, 0.13, 0.20); uniform vec3 dark : source_color = vec3(0.36, 0.05, 0.18); uniform vec3 trim : source_color = vec3(0.95, 0.66, 0.30); uniform float loose = 1.0; varying float fold;
float h(float n) { return fract(sin(n * 91.7 + 3.1) * 43758.5453); }
void vertex() {
	float k = UV.x; float t = TIME * 3.1; float a = t - k * 7.5 + UV.y * 0.7; float amp = loose * k * (0.35 + 0.65 * k); VERTEX.y += (sin(a) * 0.55 + sin(a * 1.7 + 1.0) * 0.22) * amp; VERTEX.z += (cos(a * 0.8) * 0.50 + sin(a * 2.1) * 0.15) * amp; fold = cos(a) * 0.5 + 0.5;
	float s = (-cos(a) * 7.5 * 0.55) * loose * k * 0.12; NORMAL = normalize(vec3(-s, 1.0 + 0.6 * sin(a * 0.8), 0.8));
}
void fragment() {
	float torn = 0.86 + 0.13 * h(floor(UV.y * 7.0)) - 0.05 * abs(fract(UV.y * 7.0) - 0.5); if (UV.x > torn) discard; float hole = length((UV - vec2(0.62, 0.40)) * vec2(7.0, 2.6)); if (hole < 0.34 + 0.08 * sin(atan(UV.y - 0.40, UV.x - 0.62) * 5.0)) discard;
	vec3 c = mix(dark, color, smoothstep(0.10, 0.62, fold)); c = mix(c, color * 1.35 + vec3(0.04, 0.02, 0.0), smoothstep(0.74, 0.88, fold)); float e = min(UV.y, 1.0 - UV.y); c = mix(c, trim * mix(0.5, 1.0, fold), step(0.05, e) * step(e, 0.10)); float thread = 0.92 + 0.08 * sin(UV.x * 260.0); ALBEDO = c * thread; ROUGHNESS = 1.0;
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
}
void light() { DIFFUSE_LIGHT += (0.45 + 0.55 * smoothstep(-0.2, 0.7, dot(NORMAL, LIGHT))) * mix(0.35, 1.0, ATTENUATION) * LIGHT_COLOR / PI; }
