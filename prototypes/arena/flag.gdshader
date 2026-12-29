// A banner that hangs from a beam: coral cloth with a pale edge, and on it a cloud with a bell's tongue under it. The wind goes through it from top to bottom.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 cloth : source_color = vec3(0.86, 0.27, 0.29); uniform vec3 pale : source_color = vec3(1.0, 0.80, 0.70); uniform float phase = 0.0; varying float fold;
float cut(float x) { return clamp(x / max(fwidth(x), 0.0005) + 0.5, 0.0, 1.0); }
void vertex() { float t = TIME * 2.1 + phase; float k = UV.y; float a = sin(k * 6.5 - t + UV.x * 1.2); VERTEX.z += a * 0.20 * k + 0.30 * k * k + 0.10 * sin(t * 0.7) * k; VERTEX.x += 0.05 * sin(k * 5.0 - t * 0.8) * k; fold = cos(k * 6.5 - t + UV.x * 1.2) * smoothstep(0.0, 0.3, k); }
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 1.32, UV.y * 2.55); float side = 0.66 - abs(p.x); vec3 c = cloth * mix(0.70, 1.10, smoothstep(-0.5, 0.35, fold)); c = mix(c, cloth * 0.55, cut(0.16 - p.y)); float pale_ = cut(0.030 - abs(side - 0.11)) * step(0.16, p.y);
	vec2 q = p - vec2(0.0, 1.12); float cloud = min(min(length(q - vec2(0.0, -0.13)) - 0.24, length(q - vec2(-0.24, 0.03)) - 0.17), min(length(q - vec2(0.24, 0.03)) - 0.17, max(abs(q.x) - 0.26, abs(q.y - 0.09) - 0.11))); pale_ = max(pale_, cut(-cloud)); pale_ = max(pale_, max(cut(0.035 - abs(q.x)) * step(0.18, q.y) * step(q.y, 0.56), cut(0.085 - length(q - vec2(0.0, 0.60)))));
	ALBEDO = mix(c, pale * mix(0.80, 1.05, smoothstep(-0.5, 0.35, fold)), pale_); ROUGHNESS = 1.0;
}
void light() { float d = abs(dot(NORMAL, LIGHT)); DIFFUSE_LIGHT += smoothstep(0.0, 0.7, d * 0.6 + 0.35) * ATTENUATION * LIGHT_COLOR / PI; }
