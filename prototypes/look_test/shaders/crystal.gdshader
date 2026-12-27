shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "toon.gdshaderinc"
uniform float glow = 0.30;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = COLOR.rgb;
	// fake interior: a hard diagonal streak that slides with the camera
	float s = fract(dot(wpos, vec3(0.55, 0.8, -0.35)) * 0.9 + dot(NORMAL, VIEW) * 1.6);
	c = mix(c, vec3(0.85, 1.0, 1.0) * max(c.g, c.r) * 1.15, step(0.80, s) * 0.38);
	ALBEDO = c; EMISSION = c * (toon_shadow_tint * 0.8 + glow);
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += smoothstep(0.1, 0.16, nl) * mix(0.35, 1.0, ATTENUATION) * (toon_light_tint - toon_shadow_tint * 0.8) * 0.75;
}
