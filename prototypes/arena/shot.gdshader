// Bullets. Danger is always hot pink with a white core and a dark rim. Yours never are.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying flat vec4 k;
const vec3 INK = vec3(0.09, 0.03, 0.14); const vec3 PINK = vec3(1.0, 0.07, 0.33);
void vertex() { k = INSTANCE_CUSTOM; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; vec3 c = vec3(1.0); float d = length(p);
	if (k.x < 0.5) { if (d > 1.0) discard; c = d > 0.80 ? INK : d > 0.44 ? PINK : vec3(1.0); }                    // round: dodge it
	else if (k.x < 1.5) { d = abs(p.x) + abs(p.y); if (d > 1.0) discard; c = d > 0.80 ? INK : d > 0.46 ? PINK : vec3(1.0); }   // diamond: shoot or cut it
	else if (k.x < 2.5) { d = abs(p.y) / max(pow(UV.x, 0.7) * sqrt(max(1.0 - pow(UV.x, 9.0), 0.0)), 0.001); if (d > 1.0) discard; c = d > 0.72 ? vec3(0.03, 0.30, 0.50) : d > 0.42 ? vec3(0.10, 0.80, 1.0) : vec3(1.0); }
	else if (k.x < 3.5) { d = abs(p.y) / max(pow(UV.x, 0.5) * sqrt(max(1.0 - pow(UV.x, 9.0), 0.0)), 0.001); if (d > 1.0) discard; c = d > 0.74 ? vec3(0.45, 0.16, 0.02) : d > 0.40 ? vec3(1.0, 0.70, 0.10) : vec3(1.0, 0.98, 0.85); }
	else { d = abs(p.x) + abs(p.y); if (d > 1.0) discard; c = d > 0.80 ? vec3(0.02, 0.22, 0.38) : d > 0.46 ? vec3(0.15, 0.90, 1.0) : vec3(1.0); }   // a diamond you sent back
	ALBEDO = c;
}
