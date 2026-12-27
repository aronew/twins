// Shapes shared by the effects in the world and the pictures on the cards: flat colours, crisp edges.
const vec3 CY = vec3(0.16, 0.76, 1.0); const vec3 VI = vec3(0.56, 0.36, 1.0); const vec3 CY2 = vec3(0.62, 0.95, 1.0); const vec3 VI2 = vec3(0.82, 0.70, 1.0); const vec3 WHITE = vec3(1.12, 1.14, 1.2); const vec3 INK = vec3(0.10, 0.08, 0.30);
float hash(float n) { return fract(sin(n * 12.9898 + 4.1) * 43758.5453); }
void lay(inout vec3 c, inout float a, vec3 col, float m) { m = clamp(m, 0.0, 1.0); c = mix(c, col, m); a = mix(a, 1.0, m); }
float cut(float x) { return clamp(x / max(fwidth(x), 0.0005) + 0.5, 0.0, 1.0); }   // a crisp edge on any smooth value
vec2 rot(vec2 p, float a) { return vec2(p.x * cos(a) + p.y * sin(a), p.y * cos(a) - p.x * sin(a)); }
// Arms winding out from the middle. Positive inside an arm.
float arms(vec2 p, float n, float wind, float spin) { return sin(n * atan(p.y, p.x) + wind * log(length(p) + 0.06) + spin); }
// A long sharp sliver along +y, from a to b.
float sliver(vec2 p, float a, float b, float wide) { float u = clamp((p.y - a) / (b - a), 0.0, 1.0); return p.y < a || p.y > b ? -0.05 : wide * (u < 0.3 ? u / 0.3 : (1.0 - u) / 0.7) - abs(p.x); }
// An arc of a circle that starts thick at angle 0 and tapers away behind it. Positive inside.
float arc(vec2 p, float R, float wide, float head, float len) { float d = mod(head - atan(p.y, p.x), 6.28318) / len; return d > 1.0 ? -0.05 : wide * (1.0 - d) - abs(length(p) - R); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
// Twinstar: two halves chasing each other, one for each twin.
void orb(inout vec3 c, inout float a, vec2 q, float R, float T, float px) {
	float d = length(q); lay(c, a, INK, (R + 0.03 - d) / px + 0.5); float in_ = clamp((R - d) / px + 0.5, 0.0, 1.0); float b = arms(q, 1.0, 3.4, T * 14.0); float two = arms(q, 2.0, 6.8, T * 28.0 + 1.5708);
	lay(c, a, mix(VI, CY, cut(b)), in_); lay(c, a, mix(VI2, CY2, cut(b)), cut(two + 0.10) * in_); lay(c, a, WHITE, cut(two - 0.62) * in_); lay(c, a, WHITE, (R * (0.30 + 0.03 * sin(T * 40.0)) - d) / px + 0.5);
}
