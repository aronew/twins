shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "toon.gdshaderinc"
uniform float brush_strength = 0.16;
uniform float edge_wobble = 0.16;      // how hand-drawn the light/shadow border is
uniform float softness = 0.035;        // width of that border
uniform float halftone = 0.42;         // brightness of the middle band
uniform float rim = 0.35;
uniform float ground_mix = 0.0;        // 1 = ground: painted colour patches from world noise
uniform vec3 ground_a : source_color = vec3(0.93, 0.33, 0.38);
uniform vec3 ground_b : source_color = vec3(1.0, 0.50, 0.33);
uniform vec3 ground_c : source_color = vec3(0.80, 0.24, 0.38);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);  // hit flash
varying vec3 wpos; varying vec3 wnrm;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnrm = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 c = COLOR.rgb;
	float b = brush(wpos);
	if (ground_mix > 0.5 && wnrm.y > 0.7) {
		float n = vnoise(vec3(wpos.xz * 0.35, 1.0)) * 0.65 + vnoise(vec3(wpos.xz * 1.3, 4.0)) * 0.35;
		c = mix(ground_a, ground_b, smoothstep(0.50, 0.66, n));
		c = mix(c, ground_c, smoothstep(0.44, 0.30, n) * 0.8);
	}
	c *= 1.0 + (b - 0.5) * brush_strength * 2.0;
	c += vec3(0.05, 0.0, 0.07) * (0.5 - b) * brush_strength * 3.0;
	ALBEDO = mix(c, flash.rgb, flash.a);
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * toon_shadow_tint;   // the shadow side. light() adds the lit side on top.
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += ALBEDO * toon_light_tint * fres * rim * smoothstep(0.0, 0.8, wnrm.y + 0.25);
}
void light() {
	float w = (brush(wpos * 0.8 + 3.0) - 0.5) * edge_wobble;
	float nl = dot(NORMAL, LIGHT) + w;
	float band = smoothstep(0.02, 0.02 + softness, nl) * halftone + smoothstep(0.38, 0.38 + softness, nl) * (1.0 - halftone);
	float sh = smoothstep(0.35, 0.65, ATTENUATION);
	if (LIGHT_IS_DIRECTIONAL) { DIFFUSE_LIGHT += band * sh * (toon_light_tint - toon_shadow_tint); }
	else { DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI; }
}
