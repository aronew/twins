// Rock, stone, metal, crystal and leaves: one flat colour a face, lit edges, warm light, cool shade, and far below everything melts into the sky.
shader_type spatial;
render_mode specular_disabled;
uniform vec3 haze : source_color = vec3(0.55, 0.62, 0.93); uniform float far = 0.0; uniform float foot = 13.0; uniform float flap = 0.0; uniform float edge_light = 0.30;
varying vec3 e; varying float glow; varying float depth; varying vec3 col;
void vertex() {
	if (flap > 0.0) { float x = abs(VERTEX.x); float k = pow(max(x - 1.4, 0.0), 1.5) * 0.105; VERTEX.y += sin(TIME * flap - x * 0.55) * k + k * 0.25; VERTEX.x *= 1.0 - k * 0.02; float b = max(VERTEX.z - 2.6, 0.0); VERTEX.x += sin(TIME * 2.2 - b * 0.7) * b * 0.10; VERTEX.y += sin(TIME * 2.7 - b * 0.6) * b * 0.07; }
	e = vec3(UV, UV2.x); glow = UV2.y; depth = -(MODEL_MATRIX * vec4(VERTEX, 1.0)).y; col = COLOR.rgb;
}
void fragment() {
	vec3 w = e / max(fwidth(e), vec3(0.0001)); float line = 1.0 - smoothstep(0.6, 1.9, min(w.x, min(w.y, w.z))); vec3 c = mix(col, min(col * 1.25 + 0.10, vec3(1.0)), line * edge_light * (1.0 - far));
	float h = max(far, smoothstep(1.5, foot, depth)); ALBEDO = c * (1.0 - h); EMISSION = c * glow * (1.0 - h) + haze * h; ROUGHNESS = 1.0;
}
void light() { float d = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += (smoothstep(-0.05, 0.85, d) * 0.86 + smoothstep(0.0, 0.12, d) * 0.14) * ATTENUATION * LIGHT_COLOR / PI; }
