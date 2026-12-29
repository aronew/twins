// The shadow under a brush-and-ink body: a wash of ink, laid on with the same dry brush, that shows the body and every leg. Where a foot stands, a few ticks of ink, like trodden grass.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 blob = vec4(0.0, 0.0, 0.62, 0.86); uniform vec2 ahead = vec2(0.0, -1.0);   // where the shadow of the body lies, how wide and long; and which way he looks
uniform vec4 knee[6]; uniform vec4 foot[6]; uniform vec2 away = vec2(0.7, 0.7);              // xy: from the hip's shadow, zw: to the knee's; to the foot's shadow, and the foot itself
uniform float stands[6]; uniform vec3 ink : source_color = vec3(0.055, 0.015, 0.12); uniform float much = 0.62; uniform float seed = 0.0; uniform float span = 1.0; uniform vec3 thick = vec3(0.10, 0.085, 0.02); varying vec2 p;
uniform vec4 pane = vec4(1.0, 0.0, 0.0, 1.0); uniform vec4 pane_at = vec4(0.0);   // something wide it carries: how its shadow runs to the side and up, its middle, and whether it is there: 1 a board, 0.5 a pot
float h(vec2 q) { q = fract(q * vec2(0.1031, 0.1030)); q += dot(q, q.yx + 33.33); return fract((q.x + q.y) * q.x); }
float noise(vec2 x) { vec2 i = floor(x); vec2 f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float leg(vec2 q, vec2 a, vec2 b, float wa, float wb) { vec2 d = b - a; float t = clamp(dot(q - a, d) / max(dot(d, d), 1e-4), 0.0, 1.0); return length(q - a - d * t) - mix(wa, wb, t); }
float shade(vec2 at_) {
	vec2 q = at_ - blob.xy; q = vec2(dot(q, vec2(-ahead.y, ahead.x)), dot(q, ahead)); float d = (length(q / blob.zw) - 1.0) * min(blob.z, blob.w);
	for (int i = 0; i < 6; i++) d = min(d, min(leg(at_, knee[i].xy, knee[i].zw, thick.x, thick.y), leg(at_, knee[i].zw, foot[i].xy, thick.y, thick.z)));
	if (pane_at.z > 0.0) {
		vec2 o = at_ - pane_at.xy; float s = pane.x * pane.w - pane.y * pane.z; s = abs(s) < 0.02 ? 0.02 : s; vec2 k = abs(vec2(o.x * pane.w - o.y * pane.z, o.y * pane.x - o.x * pane.y) / s); vec2 l = vec2(length(pane.xy), max(length(pane.zw), 0.12)); k.y *= length(pane.zw) / l.y;
		d = min(d, pane_at.z > 0.75 ? max((k.x - 1.0) * l.x, (k.y - 1.0) * l.y) - 0.06 : (length(k) - 1.0) * min(l.x, l.y) - 0.08);
	}
	return d;
}
void vertex() {   // UV: the middle of the square this corner belongs to. A square without ink is folded away
	VERTEX.xz *= span; p = VERTEX.xz; vec2 q = UV * span; float d = shade(q); for (int i = 0; i < 6; i++) d = min(d, length(q - foot[i].zw) - 0.26 * step(0.02, stands[i])); if (d > 0.14 + 0.24 * span) VERTEX = vec3(0.0, -400.0, 0.0);
}
void fragment() {
	vec2 side = vec2(-away.y, away.x); vec2 along = vec2(dot(p, side), dot(p, away)); float hair = noise(along * vec2(34.0, 3.2) + seed) * 0.65 + noise(along * vec2(80.0, 6.0) + seed + 9.0) * 0.35;
	float d = shade(p); float t = 0.0;
	for (int i = 0; i < 6; i++) {
		vec2 o = p - foot[i].zw; if (stands[i] > 0.02 && dot(o, o) < 0.10) for (int k = 0; k < 4; k++) { float r = h(vec2(float(i) * 7.0 + float(k), seed)); float a = -1.05 + 0.62 * float(k) + 0.35 * r; vec2 e = vec2(sin(a), -cos(a)); float l = (0.16 + 0.12 * r) * stands[i]; float s = dot(o, e) - 0.035; float w = abs(dot(o, vec2(e.y, -e.x)) + s * s * (r - 0.5) * 4.0); t = max(t, step(0.0, s) * step(s, l) * smoothstep(0.004, -0.004, w - 0.016 * (1.0 - s / l))); }
	}
	float a = smoothstep(0.012, -0.012, d + (hair - 0.42) * 0.17) * (0.80 + 0.20 * step(0.36, hair)) * much;
	ALBEDO = ink; ALPHA = max(a, t * 0.92);
}
