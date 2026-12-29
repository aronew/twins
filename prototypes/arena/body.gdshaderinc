// Shared by body.gdshader, clothes.gdshader and ink.gdshader.
uniform vec3 color : source_color = vec3(0.5);
#ifdef CLOTHES
uniform sampler2D clothes : source_color, filter_linear_mipmap_anisotropic, repeat_disable;   // flat colours; alpha: 1 glows, about a half is the eyes
uniform float dusk = 0.0; uniform vec3 dusk_glow : source_color = vec3(0.55, 0.48, 1.0);              // Echo: the same clothes as a night shade
#endif
#ifdef INK
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;     // painted by models/make/brush.py; alpha: the grain of the brush
uniform float gem = 0.0; const vec3 AMBER = vec3(1.0, 0.42, 0.10); varying float grain;      // crystals and eyes: painted amber, but they take on any other colour they are told (told colours arrive here as they were written)
#endif
uniform float glow = 0.0;                                   // lights itself
uniform float painted = 0.0;                                // the colour is in the shape itself, and how much each spot glows
uniform vec3 rim : source_color = vec3(0.55, 0.75, 1.0);
uniform float rim_power = 0.55;
uniform float flash = 0.0; uniform vec3 flash_color : source_color = vec3(1.0);
uniform vec3 pulse : source_color = vec3(0.0);              // added light: dazed, about to strike
uniform vec4 slice = vec4(0.0); uniform float sliced = 0.0; // keep only this side of a plane
uniform float burn = 0.0; uniform vec3 burn_color : source_color = vec3(1.0, 0.55, 0.15);
varying vec3 w;
float h(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) { vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y), mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 hot = vec3(0.0);
	if (sliced > 0.5) { if (dot(w, slice.xyz) < slice.w) discard; if (!FRONT_FACING) hot = burn_color * 1.6; }
	if (burn > 0.0) { float n = noise(w * 3.6); if (n < burn) discard; hot += n < burn + 0.045 ? vec3(1.3) : n < burn + 0.10 ? burn_color * 1.2 : vec3(0.0); }
	vec3 nv = FRONT_FACING ? NORMAL : -NORMAL; NORMAL = nv;
	float edge = pow(1.0 - clamp(dot(nv, VIEW), 0.0, 1.0), 2.4) * smoothstep(-0.35, 0.6, nv.y + nv.x * 0.45);
#ifdef CLOTHES
	vec4 t = texture(clothes, UV); vec3 c = t.rgb; float lit = smoothstep(0.72, 0.95, t.a); float g = lit * 1.1;
	if (dusk > 0.0) {   // fur turns to night, the jacket deep violet; belt, trims and scarf shine
		lit = smoothstep(0.25, 0.5, t.a); float warm = smoothstep(0.30, 0.50, c.r) * (1.0 - smoothstep(0.12, 0.25, c.b)); float tie = warm * (1.0 - smoothstep(0.07, 0.14, c.g)); float teal = smoothstep(0.05, 0.10, c.g - c.r * 1.5) * (1.0 - warm);
		vec3 n = mix(vec3(0.014, 0.012, 0.055) + c * vec3(0.075, 0.07, 0.13), vec3(0.075, 0.035, 0.27) * (0.5 + 4.0 * c.g), teal); n = mix(n, vec3(0.30, 0.20, 0.85), warm * 0.8);
		c = mix(n, dusk_glow, max(lit, tie * 0.6)); g = max(lit * 1.4, max(tie * 0.55, warm * 0.30)); }
#elif defined(INK)
	vec4 t = texture(paint, UV); vec3 c = t.rgb; grain = t.a - 0.5; float g = glow;
	if (gem > 0.5) { float l = dot(c, vec3(0.30, 0.59, 0.11)); float told = smoothstep(0.02, 0.10, distance(color, AMBER)); vec3 other = l < 0.30 ? color * (0.35 + l * 2.2) : mix(color, vec3(1.0), (l - 0.30) * 0.9); c = mix(c * vec3(0.92, 0.80, 0.36), other, told); g += 0.10 + 0.22 * smoothstep(0.42, 0.75, l) + mix(0.38, 0.45, told); }
	edge *= smoothstep(-0.20, 0.10, grain + 0.35 * edge);
	float told_ = max(pulse.r, max(pulse.g, pulse.b));   // the paint itself takes on the colour of the warning: pink light alone on green skin would only make it beige
	if (told_ > 0.001) c = mix(c, pulse / told_ * (0.10 + 1.15 * dot(c, vec3(0.30, 0.59, 0.11))), min(told_ * 0.85, 0.68) * (1.0 - gem));
#else
	vec3 c = mix(color, COLOR.rgb, painted); float g = mix(glow, COLOR.a * 2.0, painted);
#endif
	ALBEDO = mix(c, vec3(0.0), max(flash, step(0.01, hot.r))); ROUGHNESS = 1.0;
	float all = 0.25;
#ifdef INK
	all = 0.42 + 0.35 * grain;   // a warning runs through the whole body
#endif
	EMISSION = c * g + rim * edge * rim_power + pulse * (all + edge * 1.4) + hot;
	EMISSION = mix(EMISSION, flash_color, flash);
}
void light() {
	float d = dot(NORMAL, LIGHT);
#ifdef INK
	d += grain * 0.42;   // the shadow is laid on with a dry brush: it ends in bristles
#endif
	float s = smoothstep(-0.02, 0.10, d) * 0.80 + smoothstep(0.55, 0.62, d) * 0.20;
#ifdef INK
	s *= 1.0 - gem * 0.62;   // crystals and eyes shine by themselves
#endif
	DIFFUSE_LIGHT += s * mix(0.42, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
