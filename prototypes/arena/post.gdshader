// The lens: a soft dark edge always. On a big hit the picture pulls apart toward the corners, and on the very biggest it turns into a drawn frame:
// three flat tones and speed lines, for a few frames only.
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear; uniform float punch = 0.0; uniform float hurt = 0.0; uniform float dim = 0.0;
uniform float ink = 0.0; uniform vec3 ink_tint = vec3(1.0, 0.45, 0.05); uniform float lines = 0.0; uniform vec2 at = vec2(0.5); uniform float beat = 0.0;
float hash(float x) { return fract(sin(x * 91.7 + 1.3) * 43758.5453); }
void fragment() {
	vec2 d = SCREEN_UV - 0.5; float r = dot(d, d) * 2.0; vec3 c;
	if (punch > 0.02) { vec2 o = d * punch * 0.022 * (0.3 + r); c = vec3(0.0); for (int i = 0; i < 4; i++) { float k = float(i) / 3.0; c.r += texture(screen, SCREEN_UV - o * (k * 1.6 + 0.25)).r; c.g += texture(screen, SCREEN_UV - o * k * 1.3).g; c.b += texture(screen, SCREEN_UV - o * (k * 1.3 - 0.25)).b; } c *= 0.25; }
	else c = texture(screen, SCREEN_UV).rgb;
	// the grade: a little more contrast and colour, warm haze from the sunny corner, violet dark in the others
	float g = dot(c, vec3(0.30, 0.55, 0.15)); c = mix(vec3(g), c, 1.03); c = mix(c, c * c * (3.0 - 2.0 * c), 0.22); c += vec3(1.0, 0.86, 0.95) * 0.10 * smoothstep(0.95, 0.0, length((SCREEN_UV - vec2(0.18, -0.10)) * vec2(1.0, 1.15))) * (1.0 - dim);
	c *= mix(vec3(1.0), vec3(0.50, 0.42, 0.66), smoothstep(0.32, 1.25, r + max(0.0, SCREEN_UV.y - 0.55) * 0.35) * (0.62 + 0.38 * dim)); c = mix(c, vec3(1.0, 0.10, 0.14), hurt * smoothstep(0.25, 1.1, r) * 0.45);
	float line = 0.0;
	if (lines > 0.01 || ink > 0.5) {   // wedges that point at the hit and stop well short of it
		vec2 q = (SCREEN_UV - at) * vec2(1.7778, 1.0); float l = length(q); float a = atan(q.y, q.x) / 6.28318 * 130.0; float id = floor(a); float h = hash(id + beat * 17.0); float w = smoothstep(0.0, 1.0, (l - mix(0.62, 0.36, max(lines, ink)) - h * 0.30) * 1.9); line = h > 0.45 ? 1.0 - smoothstep(w * 0.5 - 0.03, w * 0.5, abs(fract(a) - 0.5)) : 0.0; line *= step(0.001, w);
	}
	if (ink > 0.5) { float v = dot(c, vec3(0.35, 0.5, 0.15)); c = mix(vec3(0.012, 0.008, 0.03), ink_tint, smoothstep(0.330, 0.345, v)); c = mix(c, vec3(1.0, 0.99, 0.95), smoothstep(0.500, 0.515, v)); c = mix(c, vec3(1.0, 0.99, 0.95), line); }
	else c += vec3(0.80, 0.88, 1.0) * line * min(lines, 1.0) * 0.42;
	COLOR = vec4(c, 1.0);
}
