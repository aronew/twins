// Plain floor with a grid turned 45 degrees, so speed and distance are easy to read.
shader_type spatial;
render_mode shadows_disabled;
uniform vec3 top : source_color = vec3(0.47, 0.43, 0.60);
uniform float shade = 1.0;
varying vec3 w; varying vec3 n;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = NORMAL; }
void fragment() {
	vec2 g = vec2(w.x + w.z, w.x - w.z) * 0.70711 / 2.0; vec2 f = abs(fract(g) - 0.5); float line = max(f.x, f.y);
	float check = mod(floor(g.x) + floor(g.y), 2.0);
	vec3 c = top * (check > 0.5 ? 1.0 : 0.965);
	float px = fwidth(g.x) + fwidth(g.y); c = mix(c, top * 0.86, smoothstep(0.5 - 0.012 - px, 0.5 - 0.012, line));
	if (n.y < 0.5) { c = top * mix(0.62, 0.34, clamp(-w.y / 5.0, 0.0, 1.0)); c = mix(c, vec3(0.2, 0.17, 0.33), smoothstep(2.0, 7.0, -w.y)); if (w.y > -0.16) c = top * 1.22; }
	ALBEDO = c * shade; ROUGHNESS = 1.0; SPECULAR = 0.0;
}
