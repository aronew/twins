extends Node3D
## Look test: one Coral Canopy combat moment, assembled from the Blender kit.
## First run:    godot --headless --path . --import
## Interactive:  godot --path .            Screenshot:  godot --path . -- --shot out.png

const KIT := "res://kit/coral_kit.glb"
## Isometric rig, measured from the mockups: 30 deg pitch (floor circles are 2:1) through a long lens.
## The world grid sits at 45 deg to the camera, so walls and gates run along the screen diagonals.
const CAM_PITCH := 30.0
const CAM_FOV := 15.0
const CAM_DIST := 47.0
const CAM_FOCUS := Vector3(0.6, 0.0, -0.4)
## Characters use their own fixed key light and a lifted shadow, so faces read from every angle.
const CHAR := {"edge_wobble": 0.03, "brush_strength": 0.04, "rim": 0.25, "shade_lift": 0.45, "halftone": 0.55, "key_dir": Vector3(0.35, 0.80, 0.60)}
const CHAR_INK := {"width_px": 2.6, "tint": 0.12, "ink": Color("2a1220")}
var clock := 0.0
var kit := {}
var mats := {}
var host: Node = self          # where spawned nodes go; clips swap this out every frame
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()

func _process(delta: float) -> void:
	clock += delta; RenderingServer.global_shader_parameter_set("game_time", clock)

func _ready() -> void:
	rng.seed = 7
	noise.seed = 3; noise.frequency = 0.16
	_materials(); _load_kit(); _environment(); _build(); _grass(); _action()
	var a := OS.get_cmdline_user_args()
	if a.size() >= 2 and a[0] == "--shot":
		for i in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[1])
		print("tris/frame ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		get_tree().quit()

func _sm(path: String, p := {}, next: Material = null) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % path); m.next_pass = next
	for k in p: m.set_shader_parameter(k, p[k])
	return m

func _materials() -> void:
	var ink := _sm("outline")
	mats = {
		"toon": _sm("toon", {}, ink), "crystal": _sm("crystal", {}, ink),
		"leaf": _sm("leaf"), "cloud": _sm("cloud"), "water": _sm("water"),
		"ground": _sm("toon", {"ground_mix": 1.0, "rim": 0.0, "brush_strength": 0.07, "ground_a": Color("e65568"), "ground_b": Color("f26d62"), "ground_c": Color("cf4169")}, ink),
		"hero": _sm("toon", CHAR, _sm("outline", CHAR_INK)),
		"flat": _sm("toon", CHAR.merged({"rim": 0.0, "shade_lift": 0.8}, true)),
		"scarf": _sm("toon", CHAR.merged({"wave": 1.0}), _sm("outline", CHAR_INK.merged({"wave": 1.0}))),
		"glow_pink": _sm("fx", {"color": Color(1, 0.16, 0.6), "core": 0.72}), "glow_cyan": _sm("fx", {"color": Color(0.1, 0.85, 1), "core": 0.5}),
		"glow_gold": _sm("crystal", {"glow": 0.75}, ink),
	}

## Copies every kit mesh, adding position-averaged normals in CUSTOM0 for clean outlines.
func _load_kit() -> void:
	var root: Node = (load(KIT) as PackedScene).instantiate()
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var src: Mesh = n.mesh; var dst := ArrayMesh.new()
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s); var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var nm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var acc := {}
			for i in v.size():
				var k := Vector3i(v[i] * 2000.0); acc[k] = acc.get(k, Vector3.ZERO) + nm[i]
			var c := PackedFloat32Array(); c.resize(v.size() * 3)
			for i in v.size():
				var q: Vector3 = (acc[Vector3i(v[i] * 2000.0)] as Vector3).normalized(); c[i * 3] = q.x; c[i * 3 + 1] = q.y; c[i * 3 + 2] = q.z
			arr[Mesh.ARRAY_CUSTOM0] = c
			dst.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			dst.surface_set_material(dst.get_surface_count() - 1, mats.get(src.surface_get_material(s).resource_name, mats["toon"]))
		kit[str(n.name)] = dst
	root.free()

func put(id: String, pos: Vector3, yaw := 0.0, sc := 1.0, over := {}) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = kit[id]; host.add_child(m)
	m.position = pos; m.rotation.y = deg_to_rad(yaw); m.scale = Vector3.ONE * sc
	for i in m.mesh.get_surface_count():
		for k in over:
			if m.mesh.surface_get_material(i) == mats[k]: m.set_surface_override_material(i, mats[over[k]] if over[k] is String else over[k])
	return m

## The fennec is exported in parts so code can pose the run. Returns {root, legs, scarf, head}.
func hero_rig(pos: Vector3, yaw: float, sc: float, mat: Material = null) -> Dictionary:
	var root := Node3D.new(); host.add_child(root); root.position = pos; root.rotation.y = deg_to_rad(yaw); root.scale = Vector3.ONE * sc
	var out := {"root": root, "legs": []}
	for d in [["kit_body", Vector3.ZERO], ["kit_head", Vector3(.06, .91, 0)], ["kit_scarf", Vector3(-.14, .88, .04)], ["kit_leg", Vector3(.0, .45, .11)], ["kit_leg", Vector3(.0, .45, -.11)]]:
		var m := MeshInstance3D.new(); m.mesh = kit[d[0]]; root.add_child(m); m.position = d[1]
		for i in m.mesh.get_surface_count():
			if mat: m.set_surface_override_material(i, mat); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif m.mesh.surface_get_material(i) == mats.toon or m.mesh.surface_get_material(i) == mats.crystal: m.set_surface_override_material(i, mats.scarf if d[0] == "kit_scarf" else mats.hero)
		if d[0] == "kit_scarf": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if d[0] == "kit_leg": out.legs.append(m)
		else: out[str(d[0]).trim_prefix("kit_")] = m
	return out

## phase in turns; one stride per turn.
func run_pose(h: Dictionary, phase: float, amount := 1.0) -> void:
	for i in 2:
		var a := sin((phase + i * .5) * TAU); h.legs[i].rotation.z = a * 1.05 * amount; h.legs[i].position.y = .45 + maxf(0, cos((phase + i * .5) * TAU)) * .07 * amount
	h.body.position.y = .04 + absf(sin(phase * TAU)) * .05 * amount; h.head.position.y = .91 + absf(sin(phase * TAU - .5)) * .06 * amount; h.root.rotation.z = -.10 * amount

func _environment() -> void:
	var cam := Camera3D.new(); add_child(cam); cam.fov = CAM_FOV; cam.near = 5.0; cam.far = 220
	var pitch := deg_to_rad(CAM_PITCH)
	cam.position = CAM_FOCUS + Vector3(0, sin(pitch), cos(pitch)) * CAM_DIST; cam.look_at(CAM_FOCUS); cam.current = true
	var sun := DirectionalLight3D.new(); add_child(sun); sun.rotation_degrees = Vector3(-50, -52, 0)
	sun.shadow_enabled = true; sun.shadow_blur = 0.6; sun.directional_shadow_max_distance = 78; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("a893ec")
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR     # filmic curves grey out a cartoon palette
	e.glow_enabled = true; e.glow_hdr_threshold = 1.05; e.glow_intensity = 0.75; e.glow_bloom = 0.0; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7: e.set_glow_level(i, [0.6, 1.0, 0.8, 0.4, 0.0, 0.0, 0.0][i])
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_light_color = Color("c0a9f7"); e.fog_density = 0.7; e.fog_depth_begin = CAM_DIST + 9; e.fog_depth_end = CAM_DIST + 75; e.fog_sky_affect = 0.0
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(2, 2); qm.flip_faces = true; q.mesh = qm; q.extra_cull_margin = 16384
	q.material_override = _sm("ink_post"); q.material_override.render_priority = -10; add_child(q)

func _build() -> void:
	put("island_main", Vector3(-1.2, 0, 0), 0, 1, {"toon": "ground"})
	put("tree", Vector3(-9.6, 0, -3.4), 20, 1.15)
	# every built piece sits at +45 or -45 deg: that is what makes the frame read as isometric
	put("gate", Vector3(-5.0, 0, -4.7), 45, 1.05)
	put("pillar_mid", Vector3(-8.0, 0, -1.3), 45, .95); put("pillar_tall", Vector3(-1.6, 0, -7.0), 45)
	put("arch", Vector3(3.6, 0, -6.6), -45, 1.0); put("wall_a", Vector3(5.2, 0, -5.9), -45)
	put("crystals_big", Vector3(6.9, 0, -6.0), 10, 1.0)
	put("pillar_mid", Vector3(9.3, 0, -2.0), -45, .95); put("crystals_big", Vector3(10.7, -.3, -2.2), 50, .95); put("crystals_small", Vector3(9.6, 0, 1.6), 0, 1.1)
	put("pillar_broken", Vector3(-9.6, 0, 3.4), 45, 1.1); put("crystals_small", Vector3(-8.2, 0, 3.9), 30, 1.3)
	put("wall_b", Vector3(-8.0, 0, 4.9), -45); put("wall_b", Vector3(2.6, 0, 8.0), 45)
	put("flagstones", Vector3(-1.2, 0, -3.4), 35, 1.05); put("flagstones", Vector3(1.2, 0, 4.4), 160, 1.1); put("flagstones", Vector3(6.6, 0, -3.0), 60, .85)
	for p in [[-6.0, -1.6, .9, "tubes_a"], [-8.9, 0.6, 1.05, "tubes_a"], [-0.2, -5.8, .85, "tubes_b"], [2.2, -5.6, .9, "tubes_b"], [6.0, -4.6, .9, "tubes_a"], [-3.4, 6.4, 1.0, "tubes_b"], [9.2, 0.0, .95, "tubes_b"], [10.4, -4.0, 1.1, "tubes_a"]]:
		put(p[3], Vector3(p[0], 0, p[1]), rng.randf() * 360, p[2])
	for p: Array in [[-6.8, -0.6, .9], [-7.4, 2.2, 1.0], [-2.0, 6.6, 1.1], [8.4, 3.4, .95], [1.0, -6.4, .9], [8.4, -3.4, .9]]:
		put("fern", Vector3(p[0], 0, p[1]), rng.randf() * 360, p[2])
	# foliage rim: heavy at the edges, nothing in the play space
	for i in 84:
		var t := TAU * i / 84.0 + rng.randf_range(-.03, .03); var r := rng.randf_range(.90, 1.02)
		var p := Vector3(-1.2 + cos(t) * 12.3 * r, -0.12, sin(t) * 8.4 * r)
		if p.x > 4.6 and p.x < 8.8 and p.z > 4.0: continue
		var id: String = ["bush_red", "bush_orange", "bush_low"][rng.randi() % 3] if p.z < 3 else ["bush_orange", "bush_low", "bush_low"][rng.randi() % 3]
		put(id, p, rng.randf() * 360, rng.randf_range(.7, 1.15))
	put("waterfall", Vector3(6.6, 0.02, 6.35), 45, 1.25)
	for c in [[12.5, -6, -20, 1.0, 20], [20.0, -7, -38, 1.7, 50], [14.6, -6, -3.0, .8, 0], [2.5, -8, -44, 1.5, 10], [-9, -9, -52, 1.6, 0]]:
		var o := Vector3(c[0], c[1], c[2]); put("island_far", o, c[4], c[3], {"toon": "ground"})
		for j in 12: put(["bush_red", "bush_orange", "bush_low"][j % 3], o + Vector3(cos(j * .5236) * 2.9, -.1, sin(j * .5236) * 2.1) * c[3], j * 40, c[3] * .75)
		put("arch", o + Vector3(-.6, 0, -.3) * c[3], c[4], c[3] * .5); put("tree", o + Vector3(1.2, 0, .1) * c[3], c[4], c[3] * .42, {"leaf": "leaf"})
		put("bush_red", o + Vector3(-1.7, 0, .7) * c[3], 0, c[3] * .8); put("waterfall", o + Vector3(.2, 0, 2.1) * c[3], 0, c[3] * .55); put("crystals_small", o + Vector3(.3, 0, .9) * c[3], 0, c[3] * .8)
	for i in 190:
		var p := Vector3(rng.randf_range(-36, 40), rng.randf_range(-19, -13), rng.randf_range(-95, 10)); if p.z < -40: p.y += rng.randf_range(0, 4)
		var m := put("cloud_a" if i % 2 else "cloud_b", p, rng.randf_range(-25, 25), rng.randf_range(2.0, 3.8)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _grass() -> void:
	for g in 3:
		var xf: Array[Transform3D] = []
		for i in 9000:
			var t := rng.randf() * TAU; var r := sqrt(rng.randf()); var p := Vector3(-1.2 + cos(t) * 12.0 * r, 0, sin(t) * 8.2 * r)
			var n := noise.get_noise_2d(p.x * 3 + g * 40, p.z * 3) * .5 + .5
			if Vector2(p.x - 6.3, p.z - 6.0).length() < 1.8: continue
			var edge := smoothstep(.45, .95, r)               # readable centre, lush border
			if rng.randf() > (n - .53) * 5.0 * (.10 + edge * 1.5): continue
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(.7, 1.15) * (.62 + edge * .6)), p))
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = kit[["grass_a", "grass_b", "grass_c"][g]]; mm.instance_count = xf.size()
		for i in xf.size(): mm.set_instance_transform(i, xf[i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func orb(p: Vector3, r: float, mat: Material) -> void:
	var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = r; s.height = r * 2; m.mesh = s; m.material_override = mat; m.position = p; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; host.add_child(m)

## Camera-facing-ish ribbon from a to b; bright end at b.
func streak(a: Vector3, b: Vector3, w: float, col: Color, energy := 1.6, alpha := 1.0, hot := 1.0) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var side := (b - a).cross(Vector3(0, .5, .866)).normalized() * w * .5; var n := 10
	for i in n:
		var u0 := float(i) / n; var u1 := float(i + 1) / n; var w0: float = pow(u0, .6); var w1: float = pow(u1, .6); var p0 := a.lerp(b, u0); var p1 := a.lerp(b, u1)
		for q in [[p0 - side * w0, u0, 0], [p1 - side * w1, u1, 0], [p1 + side * w1, u1, 1], [p0 - side * w0, u0, 0], [p1 + side * w1, u1, 1], [p0 + side * w0, u0, 1]]:
			st.set_uv(Vector2(q[1], q[2])); st.set_normal(Vector3.UP); st.add_vertex(q[0])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = _sm("fx", {"mode": 1, "color": col, "energy": energy, "alpha": alpha, "hot": hot}); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; host.add_child(m)

func glow(p: Vector3, col: Color, e: float, r: float) -> void:
	var l := OmniLight3D.new(); l.position = p; l.light_color = col; l.light_energy = e * .45; l.omni_range = r; host.add_child(l)

func _action() -> void:
	var cy := Color(.10, .85, 1); var pk := Color(1, .14, .58)
	var hero := Vector3(-3.0, 0, 1.1); run_pose(hero_rig(hero, -14, 1.42), .27)
	# dash echo
	for i in 2:
		var body := _sm("fx", {"mode": 2, "color": Color(.05, .78, .80), "energy": 1.15, "alpha": 1.0 - i * .4}); body.render_priority = 1 + i
		run_pose(hero_rig(hero + Vector3(-1.75 - i * 1.0, 0, .12 + i * .12), -14, 1.36, _sm("depth_only", {}, body)), .1 + i * .3)
	for i in 5: streak(hero + Vector3(-4.2 - i * .25, .25 + i * .24, .35 - i * .12), hero + Vector3(-.75, .28 + i * .20, .2 - i * .08), .16, Color(.2, .9, .9), 1.0, .55)
	var aim := Vector3(1, 0, -.28).normalized()
	var body_xf := Transform3D(Basis(Vector3.UP, deg_to_rad(-14)).scaled(Vector3.ONE * 1.42), hero)
	for k in [[-.17, .92], [.20, .72]]:
		var mz: Vector3 = body_xf * Vector3(.95, k[1], k[0]); orb(mz, .11, mats.glow_cyan)
		for j in 5: streak(mz, mz + Vector3(1, 0, 0).rotated(Vector3(0, .6, .7).normalized(), (j - 2) * .5) * (.55 if j == 2 else .36), .12, cy, 2.0)
	for s in [[1.5, .1], [3.1, -.05], [4.4, .1]]:
		var p: Vector3 = hero + Vector3(1.25, 1.02, .3) + aim * s[0]; streak(p, p + aim * 1.0, .26, cy, 1.9); orb(p + aim * .94, .10, mats.glow_cyan)
	glow(hero + Vector3(1.6, 1, 0), cy, 1.6, 3.0)
	# enemies: every hostile bullet in the game is this pink with a white core
	var foes := [[Vector3(2.0, 0, -3.3), 205, 1.0], [Vector3(5.6, 0, 3.7), 172, 1.12], [Vector3(5.1, 0, -1.6), 172, 1.0]]
	for i in 3: put("beetle", foes[i][0], foes[i][1], foes[i][2])
	var bm := _sm("fx", {"color": pk, "core": .82, "energy": 1.9, "rim_at": .42}); var sh := StandardMaterial3D.new(); sh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sh.albedo_color = Color(.35, .05, .3, .35); sh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 2:
		var o: Vector3 = foes[i][0] + Vector3(-cos(deg_to_rad(foes[i][1] - 180)) * 1.05, .6, sin(deg_to_rad(foes[i][1] - 180)) * 1.05)
		var rows: Array = [2.2, 3.1] if i == 0 else [2.6]; var cnt := 4
		for r: float in rows:
			for j in cnt:
				var d := Vector3(-1, 0, 0).rotated(Vector3.UP, deg_to_rad(foes[i][1] - 180 + (j - 1.5) * 17 + (8 if r == 3.1 else 0))); var p := o + d * r; p.y = .62
				streak(o + d * .3, p, .13, pk, 1.1, .5); orb(p, .20, bm)
				var c := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = .13; cm.bottom_radius = .13; cm.height = .01; c.mesh = cm; c.material_override = sh; c.position = Vector3(p.x, .03, p.z); c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(c)
		glow(o, pk, 1.2, 2.5)
	# impact on the third beetle
	var hit: Vector3 = foes[2][0] + Vector3(-1.12, .95, .1); orb(hit, .2, mats.glow_cyan); glow(hit, cy, 2.5, 3.0)
	for j in 11: var d := Vector3(1, 0, 0).rotated(Vector3(0, .5, .866).normalized(), j * TAU / 11 + .2); streak(hit, hit + d * (.95 if j % 2 else .55), .13, cy, 2.0)
	for p in [[6.9, .75, -1.5], [7.35, .5, -.5], [6.75, .45, -.1]]: put("gem", Vector3(p[0], p[1], p[2]), rng.randf() * 90, .9)
	glow(Vector3(7, .8, -.6), Color(1, .75, .2), 1.4, 2.2)
	for i in 4: # dash dust
		var c := put("cloud_a", hero + Vector3(-1.0 - i * .5, .1, .75 + sin(i * 2.0) * .15), i * 70, .19 - i * .035); c.set_surface_override_material(0, _sm("cloud", {"top": Color("fff3e0"), "mid": Color("f2cfc4"), "low": Color("d89aa8")}))
