// The grass on an island: thousands of short blades, coloured by the paint they stand on. Gusts run over it, and it bends away from the twins.
// Every blade is drawn where it stands, but counts as lying on the floor, so marks, blood and danger circles always show on top of it.
shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
#include "floor.gdshaderinc"
uniform vec3 blade : source_color = vec3(0.8, 0.74, 0.2); uniform vec3 blade2 : source_color = vec3(0.6, 0.55, 0.2);
uniform float edge[64]; uniform float tall = 1.0; uniform float level = 0.0;   // level: how high the ground lies

uniform vec3 who = vec3(0.0); uniform vec3 who2 = vec3(0.0, -99.0, 0.0); varying vec3 c;
float reach(float a) { a = fract(a / 6.28318) * 64.0; int i = int(floor(a)); return mix(edge[i % 64], edge[(i + 1) % 64], fract(a)); }
void vertex() {
	vec2 p = UV + INSTANCE_CUSTOM.xy; vec3 w = (MODEL_MATRIX * vec4(UV.x, 0.0, UV.y, 1.0)).xyz; vec3 root = w; float up = UV2.x; float k = UV2.y; float r = length(p); float room = reach(atan(p.y, p.x)) - r; float n = noise(p * 0.9 + 3.0);
	float s = smoothstep(-0.30, 0.10, room + (n - 0.62) * 0.75 + (k - 0.5) * 0.2); float bald = worn(p); vec2 id; vec3 on; vec2 z; s *= step(bald, 0.35 + k * 0.5) * (1.0 - bald * 0.4); if (kind == 1) s *= step(paving(p, id, on), 0.10 * k - 0.02); if (kind == 7) { float wide; s *= step(trail(p, id), 0.12 * k - 0.03) * step(wide + 0.10 + 0.10 * k, slit(p, wide)); } if (kind == 9) { float wide; s *= step(avenue(p, id), 0.12 * k - 0.03) * step(wide * 1.3 + 0.12 + 0.08 * k, struck(p, wide)); } if (kind == 10) { float e = stream(p); s *= smoothstep(-0.25, -1.0, e + 0.5 * (n - 0.5) + 0.25 * k); } s *= step(loose(p, z), 0.03); if (kind < 7) s *= step(flags(p, r / max(room + r, 0.1), id), 0.02 + 0.05 * k);
	s *= (0.62 + 0.62 * noise(p * vec2(0.55, 0.8) + 40.0) + 0.30 * smoothstep(1.4, 0.0, room)) * tall;
	vec2 go = p * 0.16 - TIME * vec2(0.42, 0.16); float gust = smoothstep(0.50, 0.80, noise(go) * 0.72 + noise(go * 2.7 + 4.0) * 0.28); float lean = 0.03 + 0.17 * gust + 0.035 * sin(TIME * 3.1 + w.x * 1.3 + k * 5.0);
	vec3 push = vec3(lean, -lean * 0.35, lean * 0.25); vec2 d = w.xz - who.xz; float l = length(d); float near = smoothstep(1.15, 0.30, l) * (1.0 - smoothstep(0.4, 1.4, who.y)); push += vec3(d.x / max(l, 0.05) * 0.24, -0.16, d.y / max(l, 0.05) * 0.16) * near; d = w.xz - who2.xz; l = length(d); near = smoothstep(1.05, 0.30, l) * step(-50.0, who2.y); push += vec3(d.x / max(l, 0.05) * 0.24, -0.14, d.y / max(l, 0.05) * 0.16) * near;
	w += (VERTEX - root) * s + push * up * up * s; w.y = max(w.y, level);
	vec3 t = turf(p); vec3 tip = mix(mix(blade2, blade, smoothstep(0.25, 0.75, noise(p * vec2(0.21, 0.30) + 23.0) * 0.7 + k * 0.3)), t * 1.28, 0.50) * (0.90 + 0.18 * k); tip = mix(tip, tip * 1.22 + 0.03, gust * 0.65); c = mix(t * 0.76, tip, up * up * 0.55 + up * 0.45); c = mix(c, t, bald * 0.5);
	// slide the point along the line of sight until it is (nearly) on the floor: it stays where it was on the screen, and has the depth of the floor there
	vec3 ray = w - CAMERA_POSITION_WORLD; VERTEX = w + ray * ((w.y - level - 0.012) / max(-ray.y, 0.01)) * 0.97; NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() { NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); ALBEDO = c; ROUGHNESS = 1.0; }
void light() { float d = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += smoothstep(0.0, 0.62, d) * ATTENUATION * LIGHT_COLOR / PI; }
