// Every body: two-step light (never as dark in the shade as the floor, so nobody gets lost there), a coloured rim, a hit flash, a clean slice, and burning away.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 color : source_color = vec3(0.5);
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
	vec3 c = mix(color, COLOR.rgb, painted); float g = mix(glow, COLOR.a * 2.0, painted);
	ALBEDO = mix(c, vec3(0.0), max(flash, step(0.01, hot.r))); ROUGHNESS = 1.0;
	EMISSION = c * g + rim * edge * rim_power + pulse * (0.25 + edge * 1.4) + hot;
	EMISSION = mix(EMISSION, flash_color, flash);
}
void light() {
	float d = dot(NORMAL, LIGHT); float s = smoothstep(-0.02, 0.10, d) * 0.80 + smoothstep(0.55, 0.62, d) * 0.20;
	DIFFUSE_LIGHT += s * mix(0.42, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
}
