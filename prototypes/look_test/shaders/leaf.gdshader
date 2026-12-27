shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
#include "toon.gdshaderinc"
uniform float wind = 0.06;
uniform float ground_tint = 0.0;       // grass: fade the roots into the ground colour
varying vec3 wpos; varying float up; varying vec3 inst;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(game_time * 1.7 + wpos.x * 0.7 + wpos.z * 0.5) + 0.5 * sin(game_time * 3.9 + wpos.x * 2.1);
	VERTEX.x += sway * wind * clamp(VERTEX.y, 0.0, 1.0);
	inst = INSTANCE_CUSTOM.rgb; up = (MODEL_NORMAL_MATRIX * NORMAL).y;
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;   // keep the painted dome normal on both sides
	vec3 c = COLOR.rgb * (1.0 + (vnoise(wpos * 3.0) - 0.5) * 0.18);
	ALBEDO = c; ROUGHNESS = 1.0;
	EMISSION = c * toon_shadow_tint * 1.04;
}
void light() {
	float nl = dot(normalize(NORMAL), LIGHT) + (vnoise(wpos * 2.5) - 0.5) * 0.25;
	float band = smoothstep(0.05, 0.15, nl) * 0.5 + smoothstep(0.45, 0.55, nl) * 0.5;
	if (LIGHT_IS_DIRECTIONAL) { DIFFUSE_LIGHT += band * smoothstep(0.3, 0.7, ATTENUATION) * (toon_light_tint - toon_shadow_tint); }
	else { DIFFUSE_LIGHT += max(nl, 0.0) * ATTENUATION * LIGHT_COLOR / PI; }
}
