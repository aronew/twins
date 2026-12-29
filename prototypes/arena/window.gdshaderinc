// A window for the hero: what stands between them and the camera opens up around them, with manga dots at its edge.
// It never touches what is low: a wall you can look over stays whole. Shadows stay whole, too.
global uniform vec4 hero_at;   // where the hero stands, and how wide the window is, in metres. 0: none
bool in_window(vec3 here, vec4 mine, mat4 view, mat4 lens) {   // here: the point as the camera sees it. mine: the same in the world
	if (hero_at.w <= 0.0 || lens[3][3] > 0.5 || mine.y < hero_at.y + 1.0) return false;
	vec3 h = (view * vec4(hero_at.xyz + vec3(0.0, 0.9, 0.0), 1.0)).xyz; if (here.z < h.z + 0.5) return false;
	float d = length(here.xy * (h.z / here.z) - h.xy); return d < hero_at.w * 1.5;
}
float window_dots(vec3 here, vec2 px, mat4 view) {   // below 0: a hole
	vec3 h = (view * vec4(hero_at.xyz + vec3(0.0, 0.9, 0.0), 1.0)).xyz; float k = 1.0 - smoothstep(hero_at.w * 0.9, hero_at.w * 1.5, length(here.xy * (h.z / here.z) - h.xy));
	vec2 c = fract(vec2(px.x + px.y, px.x - px.y) * 0.092) - 0.5; return length(c) - k * 0.74;
}
