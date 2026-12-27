// The shape you leave behind in a dash: a solid cut-out of light that breaks up fast.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.2, 0.8, 1.0); uniform float k = 0.0; varying vec3 w;
float h(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) { vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y), mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { float n = noise(w * vec3(5.0, 9.0, 5.0)) * 0.55 + clamp(w.y * 0.28, 0.0, 0.45); if (n > k * 1.05) discard; float e = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5); ALBEDO = mix(tint * 0.50, tint * 1.25, clamp(e * 0.9 + (1.0 - smoothstep(k * 1.05 - 0.16, k * 1.05, n)) * 0.15 + 0.10, 0.0, 1.0)); }
