// One long tentacle: a straight tube that is bent along a curve through four points, and sways.
uniform vec3 a; uniform vec3 b; uniform vec3 c; uniform vec3 d; uniform vec3 side = vec3(1.0, 0.0, 0.0);
uniform float thick = 0.42; uniform float len = 1.0; uniform float sway = 0.25; uniform float beat = 0.0;
vec3 curve(float t) { float u = 1.0 - t; return u * u * u * a + 3.0 * u * u * t * b + 3.0 * u * t * t * c + t * t * t * d + side * sin(t * 7.0 + beat) * sway * t * (1.0 - t) * 4.0; }
void bend(inout vec3 v, inout vec3 n, float grow) {
	float t = v.y * len; vec3 p = curve(t); vec3 z = normalize(curve(t + 0.012) - p); vec3 x = normalize(side - z * dot(side, z)); vec3 y = cross(z, x);
	float r = thick * mix(1.0, 0.34, pow(t, 0.85)) * (1.0 - 0.9 * step(0.999, v.y)); n = normalize(x * v.x / 1.3 + y * v.z / 0.75); v = p + (x * v.x * 1.3 + y * v.z * 0.75) * r + n * grow;
}
