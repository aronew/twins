shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, shadows_disabled;
#include "toon.gdshaderinc"
uniform vec3 top : source_color = vec3(0.90, 0.81, 0.99);
uniform vec3 mid : source_color = vec3(0.73, 0.62, 0.95);
uniform vec3 low : source_color = vec3(0.50, 0.39, 0.84);
varying vec3 wpos; varying vec3 wn;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); VERTEX += NORMAL * (vnoise(wpos * 0.9) - 0.5) * 0.35; }
void fragment() {
	float n = (vnoise(wpos * 0.6) - 0.5) * 0.7 + (vnoise(wpos * 1.7) - 0.5) * 0.25;
	float k = dot(normalize(wn), normalize(vec3(-0.75, 0.42, 0.30))) + n;
	vec3 c = mix(low, mid, smoothstep(-0.30, 0.0, k)); c = mix(c, top, smoothstep(0.50, 0.62, k));
	ALBEDO = vec3(0.0); EMISSION = c;
	NORMAL = vec3(0.0, 0.0, 1.0);          // flat in the normal buffer = no ink on clouds
}
