// The cliffs behind and below. The same colours and light as the rock up close (land.gdshader), but worked out by hand and in one go, with one brush stroke instead of six: haze covers the rest.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 haze : source_color = vec3(0.55, 0.62, 0.93); uniform float far = 0.3; uniform float foot = 30.0;
uniform vec3 sun_way = vec3(0.4, 0.7, 0.5); uniform vec3 sun : source_color = vec3(1.0); uniform vec3 sky : source_color = vec3(0.8); uniform vec2 much = vec2(0.92, 0.38);   // much: how strong sun and sky are
varying vec3 col; varying vec3 light_; varying float depth; varying vec2 q;
uniform sampler2D dots : filter_linear, repeat_enable, hint_default_white;
float noise(vec2 p) { vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f); return textureLod(dots, (i + f + 0.5) / 256.0, 0.0).r; }
void vertex() {
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL); float d = dot(n, sun_way); light_ = sky * much.y + sun * much.x * (smoothstep(-0.05, 0.85, d) * 0.86 + smoothstep(0.0, 0.12, d) * 0.14); depth = -(MODEL_MATRIX * vec4(VERTEX, 1.0)).y; col = COLOR.rgb * (1.0 + UV2.y);
	vec3 a = abs(NORMAL); q = mix(vec2(VERTEX.x * a.z + VERTEX.z * a.x, VERTEX.y * 0.22), VERTEX.xz * 0.8, step(0.6, NORMAL.y));
}
void fragment() { float h = max(far, smoothstep(1.5, foot, depth)); ALBEDO = col * light_ * (0.80 + 0.40 * smoothstep(0.30, 0.68, noise(q * 2.4))) * (1.0 - h) + haze * h; }
