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
	} else if (k.z > 0.5) {                // yours from a Longwing: a spear with two swept wings. From a Skipstone: a cut pebble with a short tail
		vec3 hue = k.x > 2.5 ? vec3(1.0, 0.62, 0.12) : k.y > 0.5 ? vec3(0.42, 0.36, 1.0) : vec3(0.12, 0.72, 1.0); float px = max(fwidth(p.y), 0.001); float u = UV.x; vec3 c = vec3(0.0); float a = 0.0; float y = abs(p.y);
		if (k.z < 1.5) {
			float shaft = min(u / 0.86, 1.0) * (u > 0.86 ? (1.0 - u) / 0.14 : 1.0); float w1 = 0.30 * shaft - y; float wing = min(0.95 - u * 1.05 - 0.0, 0.0) + min((0.92 - u) * 2.2 - y, 0.95 - y) * step(0.62, u); float wg = min(min(y - (0.95 - u) * 1.6 + 0.30, (0.97 - u) * 2.6 - y), u - 0.58); wing = wg;
			float g = pow(max(1.0 - y, 0.0), 3.0) * u; c = hue * g * 0.8; a = g * 0.25; float m = clamp(max(w1, wing) / px + 0.5, 0.0, 1.0); c = mix(c, hue, m); a = mix(a, 1.0, m); m = clamp(max(w1 - 0.09, wing - 0.10) / px + 0.5, 0.0, 1.0); c = mix(c, vec3(1.1), m); a = mix(a, 1.0, m);
		} else if (k.z > 2.5) {            // a petal from a flowerpot
			float e = 0.80 - length(vec2(p.x, p.y * 1.25 + 0.25 * p.x * p.x)); a = clamp(e / px + 0.5, 0.0, 1.0); c = vec3(0.05, 0.20, 0.22) * a; float m = clamp((e - 0.14) / px + 0.5, 0.0, 1.0); c = mix(c, vec3(0.22, 0.86, 0.46), m); m = clamp((e - 0.34) / px + 0.5, 0.0, 1.0); c = mix(c, vec3(1.1), m);
		} else {
			vec2 q = vec2((u - 0.74) * 4.7, p.y); float an = k.w * 2.0; vec2 v = vec2(q.x * cos(an) + q.y * sin(an), q.y * cos(an) - q.x * sin(an)); float hex = max(abs(v.x) * 0.866 + abs(v.y) * 0.5, abs(v.y)); float tail = u < 0.72 ? pow(u / 0.72, 1.5) * 0.62 - y : -1.0;
			float m = clamp(tail / px + 0.5, 0.0, 1.0) * u; c = hue * m; a = m * 0.55; m = clamp((0.92 - hex) / px + 0.5, 0.0, 1.0); c = mix(c, vec3(0.10, 0.08, 0.30), m); a = mix(a, 1.0, m); m = clamp((0.74 - hex) / px + 0.5, 0.0, 1.0); c = mix(c, hue, m); m = clamp(min(0.74 - hex, v.x * 0.6 + v.y) / px + 0.5, 0.0, 1.0); c = mix(c, vec3(1.1), m);
		}
		if (a < 0.004) discard; ALBEDO = c; ALPHA = a;
	} else {                               // yours: a streak of light, brightest at the front
		vec3 hue = k.x > 2.5 ? vec3(1.0, 0.55, 0.12) : k.y > 0.5 ? vec3(0.42, 0.36, 1.0) : vec3(0.12, 0.72, 1.0); float w = pow(UV.x, 0.8) * sqrt(max(1.0 - pow(UV.x, 8.0), 0.0)); d = abs(p.y) / max(w, 0.001); if (d > 1.0) discard;
		float core = 1.0 - smoothstep(0.16, 0.42, d); float g = pow(1.0 - d, 1.5) * UV.x; ALBEDO = hue * g * 1.4 + vec3(1.0) * core * smoothstep(0.35, 0.8, UV.x) + hue * core; ALPHA = clamp(core + g * 0.4, 0.0, 1.0);
	}
}
