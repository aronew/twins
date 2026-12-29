shader_type canvas_item;
// One stroke of a loaded brush, from left to right: full where it starts, dry and streaky where it ends.
uniform vec4 tint : source_color = vec4(1.0); uniform vec4 tint2 : source_color = vec4(1.0); uniform float k = 1.0; uniform float seed = 0.0; uniform vec2 size = vec2(600.0, 80.0); uniform float dry = .55;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21) + seed * .137); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 u = UV; float asp = size.x / size.y; float x = u.x * asp;
	float up = .10 + .07 * n(vec2(x * 1.3, 3.0)) + .035 * n(vec2(x * 9.0, 7.0)); float low = .10 + .08 * n(vec2(x * 1.1, 11.0)) + .035 * n(vec2(x * 8.0, 17.0));
	float bow = .05 * sin(u.x * 3.1);                                                  // a hand does not draw straight
	float y = u.y + bow - .025; float body = smoothstep(up - .02, up + .02, y) * smoothstep(low - .02, low + .02, 1.0 - y);
	float hair = n(vec2(x * .55, u.y * 34.0)) * .65 + n(vec2(x * 1.7, u.y * 71.0)) * .35;  // the hairs of the brush
	float end = k * (1.06 + .05 * n(vec2(u.y * 7.0, 1.0))); float left = smoothstep(.0, .012, u.x - .02 * n(vec2(u.y * 9.0, 5.0)));
	float run = smoothstep(dry, 1.02, u.x / max(end, .001)); float ink = step(run * 1.15, hair + .12) * step(u.x, end) * left;
	float thin = mix(1.0, .86 + .14 * hair, .8); COLOR = mix(tint, tint2, u.x); COLOR.rgb *= thin; COLOR.a *= body * ink;
}
