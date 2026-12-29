// Runestone Court, far away: the same cut stones as up close, with only what the haze lets through. It works its light out by itself, which costs a small part of what the near stones do.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform vec3 stone : source_color; uniform vec3 pale : source_color; uniform vec3 deep : source_color; uniform vec3 moss : source_color; uniform vec3 moss2 : source_color; uniform vec3 metal : source_color; uniform vec3 bark : source_color; uniform vec3 haze : source_color;
uniform float grown = -0.30; uniform float scale = 0.21; uniform float far = 0.4; uniform float drop = 11.0; uniform float foot = 34.0;
uniform vec3 sun : source_color = vec3(1.0); uniform vec3 sky : source_color = vec3(1.0); uniform vec2 much = vec2(1.0, 0.5); uniform vec3 sun_way = vec3(0.4, 0.8, 0.4); uniform vec3 way2 = vec3(0.4, 0.8, 0.4); uniform vec3 sun2 : source_color = vec3(0.0); uniform float much2 = 0.0;
varying vec3 o; varying vec3 on; varying vec3 lit; varying float depth;
float step_(float d) { return smoothstep(-0.10, 0.80, d) * 0.62 + smoothstep(0.04, 0.22, d) * 0.38; }
void vertex() { o = VERTEX; on = NORMAL; vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL); depth = -(MODEL_MATRIX * vec4(VERTEX, 1.0)).y; lit = sun * much.x * step_(dot(n, sun_way)) + sun2 * much2 * much.x * step_(dot(n, way2)) + sky * much.y; }
void fragment() {
	float h = max(far, smoothstep(drop, foot, depth)); vec3 a = abs(on); vec2 q = a.x > a.y && a.x > a.z ? o.zy : a.y > a.z ? o.xz : o.xy; vec4 t = textureLod(paint, q * scale + vec2(UV.x * 3.7, UV.x * 5.1), 2.0);
	float open_ = COLOR.r; float edge = (COLOR.g - 0.5) * 2.0; float up = normalize(on).y; float tree = step(0.75, UV.y); float iron = step(0.25, UV.y) * (1.0 - tree);
	vec3 body = mix(mix(stone, metal, iron), bark, tree); vec3 c = mix(body * 0.80, mix(body, pale, 0.45 * (1.0 - iron) * (1.0 - tree)), smoothstep(0.15, 0.75, 0.2 + 0.4 * t.g + 0.35 * UV.x)); c = mix(c, pale, smoothstep(0.20, 0.52, edge) * 0.5 * (1.0 - tree)); c = mix(c, deep, smoothstep(0.62, 0.12, open_) * 0.7);
	float g = smoothstep(0.30, 0.80, up) * 0.95 + COLOR.a * COLOR.a * 0.34 + (t.b - 0.5) * 1.10 - 0.62 + grown; c = mix(c, mix(moss, moss2, smoothstep(0.42, 0.02, g) * 0.6), smoothstep(0.0, 0.10, g) * (1.0 - tree));
	ALBEDO = mix(c * lit * 0.72, haze * 0.96, h);
}
