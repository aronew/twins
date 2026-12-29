// Sculpted stone (models/relic.glb) with a painted skin. The sculpt brings its own masks (see models/make/sculpt.py), the paint is one picture that repeats (models/paint.png).
// Pale cool stone, darker and bluer where it is closed in, light broken edges, carved rings, and moss that grows on whatever faces up and runs down from the ledges.
render_mode specular_disabled;
#ifdef WINDOW
#include "window.gdshaderinc"
#endif
uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform vec3 stone : source_color = vec3(0.59, 0.62, 0.73); uniform vec3 pale : source_color = vec3(0.76, 0.78, 0.85); uniform vec3 deep : source_color = vec3(0.25, 0.22, 0.42); uniform vec3 moss : source_color = vec3(0.35, 0.14, 0.22); uniform vec3 moss2 : source_color = vec3(0.78, 0.38, 0.24); uniform vec3 fresh : source_color = vec3(0.80, 0.79, 0.86);
uniform vec3 metal : source_color = vec3(0.32, 0.42, 0.50); uniform vec3 bark : source_color = vec3(0.30, 0.18, 0.28);
uniform float grown = -0.22; uniform float carved = 1.0; uniform float scale = 0.21; uniform vec3 rim : source_color = vec3(0.95, 0.72, 0.92); uniform float rim_k = 0.30;
uniform vec3 haze : source_color = vec3(0.70, 0.62, 0.93); uniform float far = 0.0; uniform float foot = 15.0; uniform float drop = 1.5;   // haze: with depth, and all over if it is far away
varying vec3 o; varying vec3 on; varying vec4 m; varying vec2 u; varying float depth; varying float back; varying float low; uniform vec4 tread : source_color = vec4(0.0);   // tread: what the top of a step looks like, so stairs read as stairs
uniform float ground = 0.5;   // ground: how much darker it gets toward the floor
uniform float calm = 0.55;   // calm: how much of the fine painting is left out, so a block reads as one block
uniform float air = 0.34; uniform float mid = 0.0; uniform float spin = 0.0; uniform float bob = 0.0;   // mid: where the picture has its middle, from which it gets paler toward the back. spin: gears that still turn   // bob: how far it rises and sinks, for what hangs in the air
   // air: how pale it gets toward the back of the island
void vertex() { if (spin != 0.0) { float t_ = TIME * spin; mat2 r_ = mat2(vec2(cos(t_), sin(t_)), vec2(-sin(t_), cos(t_))); on = NORMAL; o = VERTEX; VERTEX.xy = r_ * VERTEX.xy; NORMAL.xy = r_ * NORMAL.xy; }
	if (bob > 0.0) { vec3 at_ = MODEL_MATRIX[3].xyz; float a_ = TIME * 0.6 + at_.x * 1.7 + at_.y; VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(0.0, sin(a_) * bob, 0.0)); } if (spin == 0.0) { o = VERTEX; on = NORMAL; } m = COLOR; u = UV; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; depth = -w.y; back = smoothstep(-7.0, -30.0, w.z - mid); low = smoothstep(2.6, -0.2, w.y) * smoothstep(-3.0, -1.0, w.y); }
void fragment() {
#ifdef WINDOW
	{ vec4 at_w = INV_VIEW_MATRIX * vec4(VERTEX, 1.0); if (in_window(VERTEX, at_w, VIEW_MATRIX, PROJECTION_MATRIX) && window_dots(VERTEX, FRAGCOORD.xy, VIEW_MATRIX) < 0.0) discard; }
#endif
	float h = max(max(far, smoothstep(drop, foot, depth)), back * air); vec3 a = abs(normalize(on)); vec3 w = pow(a, vec3(6.0)); w /= w.x + w.y + w.z; vec2 s1 = vec2(u.x * 3.7, u.x * 5.1);
	vec4 t; float fine; if (far > 0.0) { vec2 q = a.x > a.y && a.x > a.z ? o.zy : a.y > a.z ? o.xz : o.xy; t = textureLod(paint, q * scale + s1, 2.0); fine = t.g; }   // far away one look is enough
#ifdef CUBES   // cut cubes have six flat sides, so each point looks at one side of the paint only: less than half the work, and the same picture
	else { vec3 dx = dFdx(o) * scale; vec3 dy = dFdy(o) * scale; vec2 q; vec2 gx; vec2 gy; if (a.x > a.y && a.x > a.z) { q = o.zy; gx = dx.zy; gy = dy.zy; } else if (a.y > a.z) { q = o.xz; gx = dx.xz; gy = dy.xz; } else { q = o.xy; gx = dx.xy; gy = dy.xy; }
		t = textureGrad(paint, q * scale + s1, gx, gy); fine = textureGrad(paint, q * scale * 2.7 + 0.37, gx * 2.7, gy * 2.7).g; }
#else
	else { t = texture(paint, o.zy * scale + s1) * w.x + texture(paint, o.xz * scale + s1) * w.y + texture(paint, o.xy * scale + s1) * w.z; fine = texture(paint, (o.xy * w.z + o.zy * w.x + o.xz * w.y) * scale * 2.7 + 0.37).g; }
#endif
	float open_ = m.r; float edge = (m.g - 0.5) * 2.0; float up = normalize(on).y; float cut = m.b; float tree = step(0.75, u.y); float iron = step(0.25, u.y) * (1.0 - tree);
	// stone: broad strokes, every block a little different, bluer and darker where it is closed in
	t.r *= 1.0 - calm; t.a *= 1.0 - calm; fine = mix(fine, 0.5, calm * 0.8); float tone = mix(0.60 * t.g + 0.25 * fine + 0.15 * u.x, 0.30 * t.g + 0.12 + 0.46 * u.x, calm); vec3 body = mix(stone, metal, iron); body = mix(body, bark, tree); vec3 c = mix(body * 0.80, mix(body, pale, 0.45 * (1.0 - iron) * (1.0 - tree)), smoothstep(0.20, 0.85, tone)); c = mix(c, c * vec3(0.88, 0.92, 1.10), smoothstep(0.55, 0.25, t.b) * (1.0 - 0.7 * calm)); c *= mix(vec3(1.0), mix(vec3(0.90, 0.93, 1.06), vec3(1.08, 1.03, 0.96), u.x), calm);
	c = mix(c, deep, t.r * 0.42 * carved * (1.0 - tree) * (1.0 - cut) * smoothstep(0.25, 0.6, open_)); c = mix(c, c * 0.72, t.a * 0.30 * (1.0 - cut));
	float lift = smoothstep(0.20, 0.52, edge + (t.g - 0.5) * 0.36 * (1.0 - calm)); c = mix(c, mix(pale, c * 1.35, max(tree, iron) * 0.7), lift * (0.45 + 0.20 * calm)); c = mix(c, deep * 0.9, smoothstep(0.10, 0.55, -edge + (fine - 0.5) * 0.2) * 0.60);
	c = mix(c, mix(deep, c, 0.25), smoothstep(0.62, 0.12, open_) * 0.85);
	// a fresh cut is clean: pale, smooth, with thin straight strokes of the blade
#ifndef CUBES
	float stroke_ = texture(paint, vec2(dot(o, vec3(0.9, -0.36, 0.1)) * 0.06, dot(o, vec3(0.1, 0.1, 1.0)) * 0.9)).g; c = mix(c, fresh * (0.62 + 0.26 * stroke_), cut);
#endif
	// moss, with a dark line round every patch of it
	float g = smoothstep(0.30, 0.80, up) * 0.95 + m.a * m.a * 0.34 - 0.30 * lift + (t.b - 0.5) * 1.10 + (t.g - 0.5) * 0.35 * (1.0 - calm) - 0.62 + grown; g -= 3.0 * max(cut, tree); float px = 0.06 + fwidth(g); float on_ = smoothstep(0.0, px, g); float line = smoothstep(-0.085 - px, -0.02, g) * (1.0 - on_); c = mix(c, moss * 0.34, line * 0.45);
	vec3 mo = mix(moss * 0.62, moss, smoothstep(0.15, 0.55, t.g)); mo = mix(mo, moss2, max(smoothstep(0.42, 0.02, g) * 0.85, smoothstep(0.25, 0.5, edge) * 0.9) * smoothstep(0.22, 0.70, fine * 0.6 + t.g * 0.4)); mo = mix(mo * 0.55, mo, smoothstep(0.15, 0.6, open_)); c = mix(c, mo, on_);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * (0.35 + 0.65 * smoothstep(-0.2, 0.8, up)) * open_;
	c = mix(c, tread.rgb * (0.80 + 0.35 * t.g), tread.a * smoothstep(0.55, 0.85, up) * (1.0 - 0.6 * on_));
	c = mix(c, c * vec3(0.50, 0.46, 0.74), low * ground * (1.0 - far));
	ALBEDO = c * (1.0 - h); EMISSION = rim * f * rim_k * (1.0 - h) + haze * h; ROUGHNESS = 1.0; AO = mix(0.45, 1.0, open_); AO_LIGHT_AFFECT = 0.0;
}
// a soft step from light to shade, with a crisp first half
void light() { float d = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += (smoothstep(-0.10, 0.80, d) * 0.62 + smoothstep(0.04, 0.22, d) * 0.38) * ATTENUATION * LIGHT_COLOR / PI; }
