extends "res://look_test.gd"
## Paint test: the mockup's own painting projected onto simple geometry, with live 3D characters,
## shadows, light, wind, water and bullets on top.
## Interactive:  godot --path . res://paint_test.tscn      Screenshot: add  -- --shot out.png

const PX := Vector2(1672, 941)      # size of the painting
const DIST := 36.0                  # hero stands about 14% of screen height, as in the mockup
var cam: Camera3D
var eye: Transform3D               # where the painting was made from. The camera may move away from it

func _ready() -> void:
	rng.seed = 11
	get_viewport().scaling_3d_scale = {"--shot": 2.0, "--clip": 1.5}.get("".join(OS.get_cmdline_user_args().slice(0, 1)), 1.0)      # supersample stills
	_materials(); _load_kit(); _camera_and_light(); _painting(); _hud()
	if not "--clip" in OS.get_cmdline_user_args(): _moment()
	var a := OS.get_cmdline_user_args()
	if a.size() >= 4 and a[0] == "--clip": await _clip(a[1], int(a[2]), int(a[3])); get_tree().quit()
	if a.size() >= 2 and a[0] == "--shot":
		for i in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[1]); get_tree().quit()

func _camera_and_light() -> void:
	cam = Camera3D.new(); add_child(cam); cam.fov = CAM_FOV; cam.near = 5; cam.far = 200
	var p := deg_to_rad(CAM_PITCH); cam.position = Vector3(0, sin(p), cos(p)) * DIST; cam.look_at(Vector3.ZERO); cam.current = true; eye = cam.global_transform
	var sun := DirectionalLight3D.new(); add_child(sun); sun.look_at_from_position(Vector3(2.4, 8, -1.4), Vector3.ZERO)   # shadows fall left, like the painted ones
	sun.shadow_enabled = true; sun.shadow_blur = .5; sun.directional_shadow_max_distance = 60; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("ccadfb"); e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.glow_enabled = true; e.glow_hdr_threshold = 1.05; e.glow_intensity = .7; e.glow_bloom = 0.0; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7: e.set_glow_level(i, [.7, 1.0, .7, .3, 0, 0, 0][i])
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	for m in [mats.toon, mats.crystal, mats.hero, mats.scarf, mats.glow_gold]: (m.next_pass as ShaderMaterial).set_shader_parameter("focus_distance", DIST)

## Painting pixel -> world point on the horizontal plane at height h.
func at(x: float, y: float, h := 0.0) -> Vector3:
	var d := _ray(x, y); return eye.origin + d * ((h - eye.origin.y) / d.y)
func _ray(x: float, y: float) -> Vector3:
	var t := tan(deg_to_rad(CAM_FOV) * .5); var v := Vector3((x / PX.x * 2 - 1) * t * PX.x / PX.y, (1 - y / PX.y * 2) * t, -1)
	return (eye.basis * v).normalized()

func _painting() -> void:
	var vp := Projection.create_perspective(CAM_FOV, PX.x / PX.y, 5, 200) * Projection(cam.global_transform.affine_inverse())
	var p := {"plate": load("res://painted/coral_plate.png"), "motion": load("res://painted/motion_mask.png"), "paint_camera": vp}
	var floor_quad := PackedVector3Array([at(-300, -200), at(PX.x + 300, -200), at(PX.x + 300, PX.y + 200), at(-300, PX.y + 200)])
	_poly(floor_quad, PackedInt32Array([0, 1, 2, 0, 2, 3]), _sm("painted", p))
	# standing pieces: a tight outline in painting pixels, plus where its foot touches the floor
	for c in [[825, [0,445, 45,436, 78,447, 88,480, 103,462, 166,466, 166,500, 157,512, 157,600, 152,745, 163,770, 163,805, 110,830, 28,815, 28,765, 48,750, 44,600, 28,580, 28,556, 0,545]],
			[820, [905,820, 905,780, 926,775, 926,735, 970,725, 1013,742, 1025,735, 1075,714, 1172,752, 1172,800, 1140,830]],
			[455, [1402,455, 1402,428, 1418,415, 1418,300, 1440,272, 1500,268, 1560,288, 1556,320, 1540,330, 1540,415, 1568,440, 1568,480]]]:
		var pts := PackedVector2Array(); for i in range(0, c[1].size(), 2): pts.append(Vector2(c[1][i], c[1][i + 1]))
		var z := at(PX.x * .5, c[0]).z; var v := PackedVector3Array()
		for q in pts: var d := _ray(q.x, q.y); v.append(eye.origin + d * ((z - eye.origin.z) / d.z))
		_poly(v, Geometry2D.triangulate_polygon(pts), _sm("painted", p.merged({"receives_shadow": 0.0})))

func _poly(v: PackedVector3Array, idx: PackedInt32Array, m: Material) -> void:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_INDEX] = idx
	var n := PackedVector3Array(); n.resize(v.size()); n.fill(Vector3.UP); a[Mesh.ARRAY_NORMAL] = n
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; host.add_child(mi)

func _hud() -> void:
	var l := CanvasLayer.new(); add_child(l); var t := TextureRect.new(); t.texture = load("res://painted/hud.png"); t.set_anchors_preset(Control.PRESET_FULL_RECT); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; l.add_child(t)

## Four-pointed manga flash, facing the camera.
func flash(p: Vector3, r: float, col: Color, spin := 0.0, points := 4) -> void:
	for q in [[r * 1.25, col, 1.25], [r * .72, Color.WHITE, 1.1]]:
		var v := PackedVector3Array(); var idx := PackedInt32Array(); v.append(p + cam.global_basis.z * (.3 if q[1] == Color.WHITE else .28)); var n := points * 2
		for i in n:
			var a := TAU * i / n + spin; var k: float = q[0] * (1.0 if i % 2 == 0 else .36); v.append(v[0] + (cam.global_basis.x * cos(a) * 1.25 + cam.global_basis.y * sin(a)) * k); idx.append_array([0, 1 + i, 1 + (i + 1) % n])
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(q[1].r * q[2], q[1].g * q[2], q[1].b * q[2]); m.cull_mode = BaseMaterial3D.CULL_DISABLED; _poly(v, idx, m)

## Leaf-shaped muzzle flash pointing along the barrel.
func muzzle(p: Vector3, dir: Vector2, r: float) -> void:
	var f := (cam.global_basis.x * dir.x + cam.global_basis.y * dir.y).normalized(); var u := cam.global_basis.z.cross(f)
	for q in [[1.0, Color(.30, 1.05, 1.25), .28], [.62, Color(1.1, 1.12, 1.12), .30]]:
		var v := PackedVector3Array(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = q[1]; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		for k in [[0, .10], [.16, .46], [.36, .24], [.55, .30], [1.0, 0], [.52, -.26], [.38, -.20], [.14, -.44], [0, -.10]]: v.append(p + cam.global_basis.z * q[2] + (f * k[0] + u * k[1]) * r * q[0])
		_poly(v, PackedInt32Array([0,1,2, 0,2,8, 2,3,4, 2,4,5, 2,5,6, 2,6,8, 6,7,8]), m)

func fan(mouth: Vector2, ends: Array, bm: Material, sh: Material) -> void:
	var o := at(mouth.x, mouth.y, .5)
	for e in ends:
		var p := at(e[0], e[1], .5); streak(o, p, .16, Color(1, .30, .60), 1.15, .95, 0.0); orb(p, .095, bm)
		var c := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = .09; cm.bottom_radius = .09; cm.height = .005; c.mesh = cm; c.material_override = sh; c.position = Vector3(p.x, .02, p.z); c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; host.add_child(c)

func _moment() -> void:
	var cy := Color(.12, .85, 1); var foe := _sm("toon", CHAR.merged({"shade_lift": .30, "edge_wobble": .06}, true), _sm("outline", CHAR_INK.merged({"focus_distance": DIST, "width_px": 2.3}, true)))
	mats["foe"] = foe
	# hero, echo, dash
	run_pose(hero_rig(at(566, 592), -9, .92), .27)
	for g in [[404, 592, .50, .80]]:
		var b := _sm("ghost", {"strength": g[2] + .25}); b.render_priority = 2; run_pose(hero_rig(at(g[0], g[1]), -9, g[3], b), .22)
	for q in [[285, 594, 530, 556, .34, .75], [300, 562, 520, 540, .16, .6], [330, 516, 530, 520, .10, .5], [290, 606, 535, 572, .16, .7], [345, 498, 505, 510, .06, .45]]: streak(at(q[0], q[1], .3), at(q[2], q[3], .3), q[4], Color(.30, .82, .80), 1.0, q[5], 0.0)
	for q in [[508, 598, .16], [447, 616, .10], [405, 620, .045]]:
		var c := put("puff", at(q[0], q[1]), q[0], q[2]); c.set_surface_override_material(0, _sm("cloud", {"top": Color("fbe9d2"), "mid": Color("f3cfc0"), "low": Color("dca3a4")})); c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# shots
	for q in [[664, 506, .30], [652, 532, .27]]: muzzle(at(q[0], q[1], .75), Vector2(1, .16), q[2] * 1.1)
	for q in [[752, 499, 846, 488], [972, 467, 1063, 453]]: var b := at(q[2], q[3], .75); streak(at(q[0], q[1], .75), b, .17, cy, 1.7); orb(b, .062, mats.glow_cyan)
	glow(at(700, 515, .6), cy, .45, 1.6)
	# beetles
	put("beetle", at(985, 336), 208, .70, {"toon": "foe"}); put("beetle", at(1146, 680), 204, .84, {"toon": "foe"})
	var dead := put("beetle", at(1168, 478, .18), 196, .72, {"toon": "foe"}); dead.rotation_degrees.z = -20; dead.rotation_degrees.x = 14
	for q in [[1140,374,.55],[1218,421,.5],[1225,455,.45],[1212,472,.4],[1183,484,.3],[1205,440,.7],[1160,372,.9]]:
		var f := put("gem", at(q[0], q[1], q[2]), q[0], .34); f.rotation = Vector3(q[0], q[1], 1); f.set_surface_override_material(0, _sm("toon", CHAR.merged({"flash": Color(.36, .10, .32, 1.0)}, true), _sm("outline", CHAR_INK.merged({"focus_distance": DIST}, true))))
	flash(at(1118, 440, .8), .30, cy, .2, 7); glow(at(1115, 440, .8), cy, .6, 1.8)
	for q in [[1248, 407], [1273, 479], [1251, 496]]: put("gem", at(q[0], q[1], .3), 45 + q[0], .72)
	glow(at(1258, 500, .4), Color(1, .72, .2), 1.0, 1.3)
	# hostile bullets
	var bm := _sm("fx", {"color": Color(1, .14, .58), "core": .74, "energy": 1.9, "rim_at": .36}); var sh := StandardMaterial3D.new(); sh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sh.albedo_color = Color(.35, .05, .3, .35); sh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fan(Vector2(957, 313), [[780,377],[839,353],[867,373],[816,408],[865,428],[898,386],[938,392]], bm, sh); fan(Vector2(1105, 648), [[940,560],[918,594],[901,635],[922,677]], bm, sh)

# ---------------------------------------------------------------- clip
## Every frame is rebuilt from the time alone, so any range of frames can be rendered on its own.
func _clip(dir: String, from: int, to: int) -> void:
	set_process(false)
	for m in 2: await get_tree().process_frame
	for i in range(from, to):
		if host != self: host.free()
		host = Node3D.new(); add_child(host); var t := i / 24.0; RenderingServer.global_shader_parameter_set("game_time", t); rng.seed = 5
		_frame(t if t < 2.30 else maxf(2.30, t - .10))          # 0.1 s freeze on the kill
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/f%03d.jpg" % [dir, i], .95)

func _soft(a: float, b: float, t: float) -> float: return smoothstep(a, b, t)

func _frame(t: float) -> void:
	var foe := _sm("toon", CHAR.merged({"shade_lift": .30, "edge_wobble": .06}, true), _sm("outline", CHAR_INK.merged({"focus_distance": DIST, "width_px": 2.3}, true))); mats["foe"] = foe
	var cy := Color(.12, .85, 1); var drop := Vector2(335, 604); var stop := Vector2(612, 592); var target := Vector2(1150, 440); var KILL := 2.30
	# hero: run, dash, plant and fire
	var p: Vector2; var amt := 1.0; var ph := t * 2.6
	if t < .75: p = Vector2(-150, 648).lerp(drop, t / .75)
	elif t < .93: p = drop.lerp(stop, 1 - pow(1 - (t - .75) / .18, 2)); ph = .27
	else: p = stop; amt = lerpf(1.0, .42, _soft(.93, 1.08, t)); ph = .27
	var firing := t > 1.02 and t < KILL; var beat := fmod(t - 1.02, .125) / .125 if firing else 1.0
	var h := hero_rig(at(p.x, p.y), -8, 1.0); run_pose(h, ph, amt); h.root.position.x -= .07 * maxf(0, 1 - beat * 2.2)
	if t > .75 and t < .95: h.root.scale = Vector3(1.18, .88, 1)     # dash stretch
	# dash streaks and dust
	var fade := 1 - _soft(.93, 1.30, t)
	if t > .75 and fade > .01:
		for q in [[0, -40, .34, .75], [30, -58, .16, .6], [60, -100, .10, .5], [5, -18, .16, .7], [80, -118, .06, .45]]: streak(at(lerpf(drop.x + q[0], p.x - 60, _soft(.95, 1.3, t)), p.y + q[1] + 12, .1), at(p.x - 30, p.y + q[1], .1), q[2], Color(.30, .82, .80), 1.0, q[3] * fade, 0.0)
	for i in 4:
		var a := (t - .76 - i * .035) / .75
		if a > 0 and a < 1: var c := put("puff", at(drop.x + 40 + i * 48, 604 - i * 2, a * .25), i * 80, (.13 - i * .015) * sin(minf(a * 3, 1.57)) * (1 - a * a)); c.set_surface_override_material(0, _sm("cloud", {"top": Color("fbe9d2"), "mid": Color("f3cfc0"), "low": Color("dca3a4")})); c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# echo holds the spot you left and fires the second gun
	var ea := _soft(.76, .86, t) * (1 - _soft(2.55, 2.85, t))
	if ea > .01: var g := _sm("ghost", {"strength": .80 * ea}); g.render_priority = 2; run_pose(hero_rig(at(drop.x, drop.y), -8, 1.0, g), .27, .42)
	# shots: two guns, two origins, one target
	if t > 1.02:
		for s in 2:
			var o: Vector2 = (stop if s == 0 else drop) + Vector2(108, -86 if s == 0 else -68)
			for k in 11:
				var born := 1.02 + k * .125 + s * .06; var age := t - born; var len := (target - o).length(); var d := age * 1700.0
				if born > KILL - .22 or age < 0: continue
				if age < .05: muzzle(at(o.x - 4, o.y, .75), (target - o).normalized() * Vector2(1, -1), .34)
				if d < len: var b := o.lerp(target, d / len); var tail := o.lerp(target, maxf(0, d - 95) / len); streak(at(tail.x, tail.y, .75), at(b.x, b.y, .75), .16, cy, 1.7); orb(at(b.x, b.y, .75), .06, mats.glow_cyan)
				elif d < len + 110: flash(at(target.x - 26 + (k % 3) * 8, target.y - 8 + s * 14, .8), .24, cy, k * .7, 6);
	# beetles
	var bob := func(k: float) -> float: return .03 * absf(sin(t * 5 + k))
	put("beetle", at(985, 336, bob.call(0.0)), 208, .70, {"toon": "foe"}); put("beetle", at(1146, 680, bob.call(1.0)), 204, .84, {"toon": "foe"})
	if t < KILL + .001:
		var hot := firing and fmod(t, .125) < .045 and t > 1.4
		var fm := _sm("toon", CHAR.merged({"shade_lift": .30, "flash": Color(1, 1, 1, .85 if hot or t >= KILL - .02 else 0.0)}, true), foe.next_pass); mats["foe2"] = fm
		var b := put("beetle", at(1176 + (4 if hot else 0), 478, bob.call(2.0)), 200, .74, {"toon": "foe2"}); if hot: b.scale *= Vector3(.95, 1.05, .95)
		if t >= KILL - .02: flash(at(1160, 440, .9), .85, cy, .3, 9)
	else:
		var a := t - KILL
		if a < .16: flash(at(1160, 440, .9), 1.1 * (1 - a / .16), cy, .3 + a * 3, 9)
		glow(at(1160, 440, .8), cy, 1.2 * maxf(0, 1 - a * 3), 2.5)
		for i in 12:
			var an := i * TAU / 12 + rng.randf() * .4; var sp := rng.randf_range(1.6, 3.4); var y := .5 + (3.2 + rng.randf()) * a - 9 * a * a; if a > .75: continue
			var f := put("gem", at(1165, 470) + Vector3(cos(an) * sp * a, maxf(.05, y), sin(an) * sp * a), 0, rng.randf_range(.3, .7) * (1 - _soft(.5, .75, a))); f.rotation = Vector3(a * 9 + i, a * 7, i)
			f.set_surface_override_material(0, _sm("toon", CHAR.merged({"flash": Color(.42, .12, .38, 1)}, true), _sm("outline", CHAR_INK.merged({"focus_distance": DIST}, true))))
		for i in 5:
			var s0 := at(1165, 470) + Vector3(cos(i * 1.3) * 1.0, 0, sin(i * 1.3) * .8) * _soft(0, .3, a); s0.y = .3 + maxf(0, 2.6 * a - 6 * a * a); var home := _soft(.45 + i * .05, .80 + i * .05, a)
			if home < .99: put("gem", s0.lerp(at(612, 560, .7), home * home), t * 260 + i * 50, .66)
	# hostile volleys
	var bm := _sm("fx", {"color": Color(1, .14, .58), "core": .74, "energy": 1.9, "rim_at": .36}); var sh := StandardMaterial3D.new(); sh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sh.albedo_color = Color(.35, .05, .3, .35); sh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for v in [[.55, Vector2(1066, 640), [[940,560],[918,594],[901,635],[922,677]]], [2.35, Vector2(1066, 640), [[940,560],[918,594],[901,635],[922,677]]], [1.75, Vector2(934, 322), [[780,377],[839,353],[816,408],[865,428],[938,392]]]]:
		var age: float = t - v[0]; if age < 0: continue
		var ends := []
		for e in v[2]: var dv: Vector2 = (Vector2(e[0], e[1]) - v[1]).normalized() * Vector2(1, .8); var q: Vector2 = v[1] + dv * age * 330; if q.x > -20 and q.y < 960: ends.append([q.x, q.y, q - dv * minf(age * 330, 130)])
		for e in ends:
			var b := at(e[0], e[1], .5); streak(at(e[2].x, e[2].y, .5), b, .14, Color(1, .30, .60), 1.15, .9, 0.0); orb(b, .095, bm)
			var c := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = .09; cm.bottom_radius = .09; cm.height = .005; c.mesh = cm; c.material_override = sh; c.position = Vector3(b.x, .02, b.z); c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; host.add_child(c)
