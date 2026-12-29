// The brush line round a painted body: heavy on the side away from the light, thin where the light falls, never the same twice, with a dry, torn outer edge.
// The way it grows is in the colour of each corner (models/make/brush.py), so it never breaks open at a sharp edge.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec3 color : source_color = vec3(0.045, 0.018, 0.075); uniform float width = 0.044; uniform float least = 2.2;   // metres; and never thinner than this many dots on the screen
uniform vec4 slice = vec4(0.0); uniform float sliced = 0.0; uniform float burn = 0.0; uniform float flash = 0.0; uniform vec3 flash_color : source_color = vec3(1.0);
uniform sampler2D paint : filter_linear_mipmap, repeat_disable;   // only for the grain of its brush
varying vec3 w;
float h(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void vertex() {
	vec3 n = normalize(COLOR.rgb * 2.0 - 1.0); vec3 v = normalize(MODELVIEW_NORMAL_MATRIX * n); float far = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; float dot_ = PROJECTION_MATRIX[3][3] > 0.5 ? 0.0 : 2.0 * far / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);   // the sun looks on too, to make the shadows: for it the line keeps its real width
	float side = dot(normalize(v.xy + vec2(1e-4)), vec2(0.55, -0.835));
	float k = COLOR.a * mix(0.55, 1.45, side * 0.5 + 0.5) * mix(0.70, 1.30, h(floor(VERTEX * 37.0)));
	float big = max(length(MODEL_MATRIX[1].xyz), 0.02);   // a small bomb has as heavy a line as a big one
	VERTEX += n * max(width * k * min(1.0, 0.5 + 0.5 * big), dot_ * least * sqrt(COLOR.a) * mix(0.7, 1.4, side * 0.5 + 0.5)) / big; NORMAL = n; w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (sliced > 0.5 && dot(w, slice.xyz) < slice.w || burn > 0.02) discard;
	float rim = abs(dot(normalize(NORMAL), VIEW)); float torn = texture(paint, UV).a;
	if (rim < (torn - 0.36) * 0.42) discard;
	ALBEDO = mix(color * (0.8 + 0.5 * torn), flash_color, flash);
}
