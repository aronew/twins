// Rock, stone, metal, crystal and leaves: a colour a face with brush strokes over it, lit edges, warm light, cool shade, and far below everything melts into the sky.
render_mode specular_disabled;
#ifdef WINDOW
#include "window.gdshaderinc"
#endif
uniform vec3 haze : source_color = vec3(0.55, 0.62, 0.93); uniform float far = 0.0; uniform float foot = 13.0; uniform float flap = 0.0; uniform float edge_light = 0.30; uniform float paint = 1.0; uniform float cool = 1.0;   // cool: how much a blue light does to it. Red leaves would go green

varying vec3 e; varying float glow; varying float depth; varying vec3 col; varying vec3 o; varying vec3 on;
uniform sampler2D dots : filter_linear, repeat_enable, hint_default_white;   // random dots, given to every shader that paints (see World)
float noise(vec2 p) { vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f); return textureLod(dots, (i + f + 0.5) / 256.0, 0.0).r; }
void vertex() {
	o = VERTEX; on = NORMAL;
	if (flap > 0.0) { float x = abs(VERTEX.x); float k = pow(max(x - 1.4, 0.0), 1.5) * 0.105; VERTEX.y += sin(TIME * flap - x * 0.55) * k + k * 0.25; VERTEX.x *= 1.0 - k * 0.02; float b = max(VERTEX.z - 2.6, 0.0); VERTEX.x += sin(TIME * 2.2 - b * 0.7) * b * 0.10; VERTEX.y += sin(TIME * 2.7 - b * 0.6) * b * 0.07; }
	e = vec3(UV, UV2.x); glow = UV2.y; depth = -(MODEL_MATRIX * vec4(VERTEX, 1.0)).y; col = COLOR.rgb;
}
void fragment() {
#ifdef WINDOW
	{ vec4 at_w = INV_VIEW_MATRIX * vec4(VERTEX, 1.0); if (in_window(VERTEX, at_w, VIEW_MATRIX, PROJECTION_MATRIX) && window_dots(VERTEX, FRAGCOORD.xy, VIEW_MATRIX) < 0.0) discard; }
#endif
	vec3 w = e / max(fwidth(e), vec3(0.0001)); float line = 1.0 - smoothstep(0.6, 1.9, min(w.x, min(w.y, w.z))); vec3 c = mix(col, min(col * 1.25 + 0.10, vec3(1.0)), line * edge_light * (1.0 - far));
	float h = max(far, smoothstep(1.5, foot, depth));
	// strokes: down the walls, across the tops; a few cracks; walls darker under the lip and cooler going down. Nothing is painted where haze would hide it
	if (paint > 0.0 && h < 0.85) {
		vec3 a = abs(on); float flat_ = smoothstep(0.55, 0.8, on.y); vec2 q = mix(vec2(o.x * a.z + o.z * a.x + o.y * 0.12, o.y * 0.34), o.xz * vec2(0.8, 1.1), flat_); float n1 = noise(q * 1.7 + 11.0); float n2 = noise(q * vec2(6.1, 3.4) + 3.0); float n3 = noise(q * vec2(17.0, 7.0) + 27.0);
		float stroke = smoothstep(0.30, 0.42, n1 * 0.62 + n2 * 0.38) * 0.5 + smoothstep(0.52, 0.66, n1 * 0.45 + n2 * 0.55) * 0.5; c *= mix(1.0, 0.78 + 0.30 * stroke + 0.12 * n3, paint);
		if (flat_ > 0.0) c = mix(c, c * vec3(1.06, 0.97, 0.88), paint * flat_ * smoothstep(0.45, 0.75, noise(q * 0.8 + 50.0)));
		if (flat_ < 1.0) { float crack = 1.0 - smoothstep(0.0, 0.022, abs(noise(q * vec2(0.9, 1.3) + 80.0) - 0.5)); c *= 1.0 - 0.34 * paint * (1.0 - flat_) * crack * step(0.55, noise(q * 0.6 + 20.0)); c *= 1.0 - paint * (1.0 - flat_) * 0.30 * smoothstep(-0.05, -0.5, o.y) * smoothstep(-2.6, -0.6, o.y); }
	}
	ALBEDO = c * (1.0 - h); EMISSION = c * glow * (1.0 - h) + haze * h; ROUGHNESS = 1.0;
}
void light() { float d = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += mix(1.0, cool, step(LIGHT_COLOR.r * 1.5, LIGHT_COLOR.b)) * (smoothstep(-0.05, 0.85, d) * 0.86 + smoothstep(0.0, 0.12, d) * 0.14) * ATTENUATION * LIGHT_COLOR / PI; }
