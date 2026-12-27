// Bullets. Danger is always hot pink with a white core, a white line and a dark rim, so it reads on any ground. Yours never are.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_premul_alpha;
varying flat vec4 k;
const vec3 INK = vec3(0.07, 0.01, 0.10); const vec3 PINK = vec3(1.0, 0.04, 0.30);
void vertex() { k = INSTANCE_CUSTOM; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d;
	if (k.x < 1.5 || k.x > 3.5) {          // theirs: round (dodge it) or a diamond (shoot or cut it). 4 is a diamond you sent back
		d = (k.x < 0.5 ? length(p) : abs(p.x) + abs(p.y)) * 1.85; vec3 hue = k.x > 3.5 ? vec3(0.10, 0.75, 1.0) : PINK; float px = fwidth(d);
		float solid = 1.0 - smoothstep(1.0 - px, 1.0, d); vec3 c = mix(vec3(1.0), hue, smoothstep(0.24, 0.24 + px * 1.5, d)); c = mix(c, vec3(1.0), smoothstep(0.66, 0.66 + px * 1.5, d)); c = mix(c, INK, smoothstep(0.80, 0.80 + px * 1.5, d));
		float halo = pow(max(1.0 - d / 1.85, 0.0), 2.0) * (1.0 - solid) * 1.3; ALBEDO = c * solid + hue * halo; ALPHA = solid + halo * 0.25;
	} else {                               // yours: a streak of light, brightest at the front
		vec3 hue = k.x > 2.5 ? vec3(1.0, 0.55, 0.12) : k.y > 0.5 ? vec3(0.42, 0.36, 1.0) : vec3(0.12, 0.72, 1.0); float w = pow(UV.x, 0.8) * sqrt(max(1.0 - pow(UV.x, 8.0), 0.0)); d = abs(p.y) / max(w, 0.001); if (d > 1.0) discard;
		float core = 1.0 - smoothstep(0.16, 0.42, d); float g = pow(1.0 - d, 1.5) * UV.x; ALBEDO = hue * g * 1.4 + vec3(1.0) * core * smoothstep(0.35, 0.8, UV.x) + hue * core; ALPHA = clamp(core + g * 0.4, 0.0, 1.0);
	}
}
