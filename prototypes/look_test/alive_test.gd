extends "res://paint_test.gd"
## The Coral Canopy painting, cut into pieces that each move by themselves, the way Dead Sols builds its places.
## Wind runs across the island, plants lean away from the hero, leaves whirl up, birds scatter, the camera follows.
##   godot --path . res://alive_test.tscn            plays it in a loop
##   ... -- --shot out.png                            one still from the mockup's own camera
##   ... -- --clip folder 0 90                        frames 0 to 90 of the clip

const Draw := preload("res://dead_sols_shapes.gd")
const EYE := [-.018, -.018, .018, -.018, .018, .018, -.018, .018]
const FPS := 24
const LEN := 7.0             # seconds of the clip
const START := 1.9           # until here only the island moves
const KILL := 2.30           # in seconds after START, see _frame() in paint_test.gd
const BACK := [-80,470, 100,455, 215,440, 330,420, 450,392, 520,356, 690,312, 830,285, 905,232, 1070,250, 1200,300, 1330,325, 1420,372, 1560,476, 1672,500, 1760,520]
const EDGE := [1760,545, 1672,565, 1620,605, 1560,645, 1500,655, 1430,692, 1300,770, 1210,800, 1150,832, 1010,885, 880,980, -80,1010]
var movers: Array[ShaderMaterial] = []
var leaves: Array[Dictionary] = []
var birds: Array[Dictionary] = []
var ticks := 0
var dice := RandomNumberGenerator.new()
var now_t := 0.0

func _pts(a: Array) -> PackedVector2Array:
	var o := PackedVector2Array(); for i in range(0, a.size(), 2): o.append(Vector2(a[i], a[i + 1]))
	return o

## Where a painted pixel is, if what it shows stands upright with its foot at this height in the painting.
func up(x: float, y: float, foot: float, near := 0.0) -> Vector3:
	var z := at(x, foot).z + near; var d := _ray(x, y); return eye.origin + d * ((z - eye.origin.z) / d.z)

func _painting() -> void:
	var vp := Projection.create_perspective(CAM_FOV, PX.x / PX.y, 5, 200) * Projection(eye.affine_inverse())
	var p := {"motion": load("res://painted/pieces/motion.png"), "paint_camera": vp}
	var land := p.merged({"plate": load("res://painted/pieces/behind.png")}); var front := p.merged({"plate": load("res://painted/pieces/main.png"), "receives_shadow": 0.0})
	var back := _pts(BACK); var edge := _pts(EDGE); var all := back + edge; var v := PackedVector3Array()
	for q in all: v.append(at(q.x, q.y))
	var ground := _sm("place", land.merged({"cloud_shade": 1.0})); var wall := _sm("place", land.merged({"receives_shadow": 0.0}))
	_poly(v, Geometry2D.triangulate_polygon(all), ground)
	for line in [[back, 16.0], [edge, -12.0]]:                    # upright walls: the ruins and trees behind, the cliff in front
		var w := PackedVector3Array(); var idx := PackedInt32Array()
		for i in line[0].size():
			var f := at(line[0][i].x, line[0][i].y); w.append(f); w.append(f + Vector3.UP * line[1])
			if i: var k: int = i * 2; idx.append_array([k - 2, k - 1, k, k, k - 1, k + 1])
		_poly(w, idx, wall)
	movers = [ground, wall]
	for c in [[832, [0,445, 45,436, 78,447, 88,480, 103,462, 166,466, 166,500, 157,512, 157,600, 152,745, 163,770, 163,805, 110,830, 28,815, 28,765, 48,750, 44,600, 28,580, 28,556, 0,545]],
			[842, [905,820, 905,780, 926,775, 926,735, 970,725, 1013,742, 1025,735, 1075,714, 1172,752, 1172,800, 1140,830]],
			[482, [1402,455, 1402,428, 1418,415, 1418,300, 1440,272, 1500,268, 1560,288, 1556,320, 1540,330, 1540,415, 1568,440, 1568,480]]]:
		var q := _pts(c[1]); v = PackedVector3Array(); for k in q: v.append(up(k.x, k.y, c[0]))
		var m := _sm("place", front); _poly(v, Geometry2D.triangulate_polygon(q), m); movers.append(m)
	var sky := _sm("piece", {"tex": load("res://painted/pieces/sky.png"), "kind": 4}); sky.render_priority = -20; _card(sky, Rect2(-900, -500, 3472, 1941), Rect2(-900.0 / PX.x, -500.0 / PX.y, 3472 / PX.x, 1941 / PX.y), 130.0)
	for d: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://painted/pieces/pieces.json")):
		var r := Rect2(d.rect[0], d.rect[1], d.rect[2] - d.rect[0], d.rect[3] - d.rect[1]); var kind: int = ["billow", "cloth", "hang", "float"].find(d.kind)
		var far := 78.0 if kind == 3 else 0.0; var m := _sm("piece", {"tex": load("res://painted/pieces/%s.png" % d.name), "kind": kind, "size": r.size, "corner": r.position,
				"pivot": Vector2((d.pivot[0] - r.position.x) / r.size.x, (d.pivot[1] - r.position.y) / r.size.y), "move": d.move})
		var here := (eye.origin.distance_to(up(r.get_center().x, r.get_center().y, d.foot)) if kind < 3 else far); m.set_shader_parameter("unit", 2 * tan(deg_to_rad(CAM_FOV) * .5) * here / PX.y)
		m.render_priority = -10 if kind == 3 else -5 + kind; _card(m, r, Rect2(0, 0, 1, 1), far, d.foot, 1.0 if kind == 0 else .12); movers.append(m)

## A sheet of the painting out in the world, fine enough to bend: at a distance from the painter, or upright on its foot.
func _card(m: ShaderMaterial, r: Rect2, uv: Rect2, far: float, foot := 0.0, near := .12) -> void:
	var v := PackedVector3Array(); var t := PackedVector2Array(); var idx := PackedInt32Array(); var n := 20
	for j in n + 1:
		for i in n + 1:
			var f := Vector2(i, j) / n; var q := r.position + f * r.size; t.append(uv.position + f * uv.size)
			v.append(eye.origin + _ray(q.x, q.y) * far / -(eye.basis.inverse() * _ray(q.x, q.y)).z if far > 0 else up(q.x, q.y, foot, near))
			if i < n and j < n: var k := j * (n + 1) + i; idx.append_array([k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = t; a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

# ---------------------------------------------------------------- what happens
func hero_px(u: float) -> Vector2:
	if u < .75: return Vector2(-150, 648).lerp(Vector2(335, 604), u / .75)
	return Vector2(335, 604).lerp(Vector2(612, 592), 1 - pow(1 - minf((u - .75) / .18, 1), 2))

## Everything that shoves the plants aside: she, the last steps she took, and the blast.
func _pushes(u: float) -> PackedVector4Array:
	var o := PackedVector4Array()
	for k in 6:
		var a := k * .11; var q := hero_px(u - a); var fast := q.distance_to(hero_px(u - a - .05)) / .05
		o.append(Vector4(q.x, q.y - 14, 62 + k * 7, minf(fast / 75.0, 17.0) * exp(-a * 3.2) * cos(a * 9.0)))
	var b := u - KILL; o.append(Vector4(1165, 470, 70 + 460 * maxf(b, 0), 26 * maxf(0, 1 - b / .7) * cos(b * 11) if b > 0 else 0.0)); o.append(Vector4(0, 0, 1, 0)); return o

func _process(delta: float) -> void:
	if OS.get_cmdline_user_args().size(): return
	now_t += delta
	if now_t > LEN: now_t = 0.0; ticks = 0; leaves.clear(); birds.clear()
	_show(now_t)

func _moment() -> void:
	if OS.get_cmdline_user_args().size(): super._moment()

func _clip(dir: String, from: int, to: int) -> void:
	for m in 2: await get_tree().process_frame
	for i in range(from, to):
		_show(i / float(FPS)); await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/f%03d.jpg" % [dir, i], .95)

func _show(t: float) -> void:
	if host != self: host.free()
	host = Node3D.new(); add_child(host); rng.seed = 5
	var u := t - START; if u > KILL: u = maxf(KILL, u - .10)          # a short freeze on the kill, wind and water included
	RenderingServer.global_shader_parameter_set("game_time", u + START); var sh := _pushes(u)
	for m in movers: m.set_shader_parameter("push", sh)
	while ticks <= int(t * FPS + .01): _tick(ticks / float(FPS) - START); ticks += 1
	var in_ := smoothstep(-.5, 1.1, u) - .55 * smoothstep(3.3, 5.0, u); var go := smoothstep(.2, 2.0, u)      # the camera moves in and follows
	var k := lerpf(1.0, .80, in_); var mid := Vector2(836, 470).lerp(Vector2(lerpf(690, 905, go), 468), in_); var unit := 2 * tan(deg_to_rad(CAM_FOV) * .5) * DIST / PX.y
	var jolt := 0.0 if u < KILL or u > KILL + .3 else 5.0 * (1 - (u - KILL) / .3); mid += Vector2(sin(u * 90), cos(u * 77)) * jolt
	cam.position = eye.origin + eye.basis.x * (mid.x - 836) * unit - eye.basis.y * (mid.y - 470) * unit; cam.fov = rad_to_deg(2 * atan(tan(deg_to_rad(CAM_FOV) * .5) * k))
	_frame(u); _paint_small()

# ---------------------------------------------------------------- leaves and birds
func _leaf() -> Dictionary:
	var s: Array = [[470,120,395,0], [180,150,445,0], [560,100,395,0], [900,85,300,0], [230,435,470,0], [330,340,410,1], [440,240,395,1], [690,150,330,1], [860,180,285,1], [1340,250,330,1], [1480,400,455,1]][dice.randi() % 11]
	return {"p": up(s[0] + dice.randf_range(-60, 60), s[1] + dice.randf_range(-20, 15), s[2], .3), "v": Vector3(.6, -.3, .4), "a": dice.randf() * TAU, "s": dice.randf_range(.8, 1.25), "c": s[3], "rest": -1, "seed": dice.randf() * 9}

func _tick(u: float) -> void:
	var dt := 1.0 / FPS
	if leaves.is_empty():
		dice.seed = 33
		for i in 26: leaves.append(_leaf())
		for q in [[958, 734, 820, 1], [1092, 722, 820, -1], [742, 662, 662, 1], [800, 674, 674, -1], [772, 690, 690, 1], [1488, 270, 455, -1], [985, 640, 640, 1]]: birds.append({"p": up(q[0], q[1], q[2], .06), "d": q[3], "v": Vector3.ZERO, "wait": -1, "n": dice.randi() % 40, "fly": false})
		for i in 130: _drift(-9.0, dt)
	_drift(u, dt)
	var h := at(hero_px(u).x, hero_px(u).y); var coming := u > .05
	for b in birds:
		b.n += 1
		if not b.fly and b.wait < 0 and ((coming and h.distance_to(b.p) < 3.6) or (u > KILL and u < KILL + .2)): b.wait = dice.randi() % 5
		if b.wait >= 0: b.wait -= 1
		if b.wait == 0: b.fly = true; b.d = signf(b.p.x - h.x + .01); b.v = Vector3(b.d * dice.randf_range(2.2, 3.6), dice.randf_range(3.0, 4.2), dice.randf_range(-1.6, .2)); b.n = 0
		if b.fly: b.p += b.v * dt; b.v += Vector3(b.d * 2.4, 1.2, 0) * dt

func _drift(u: float, dt: float) -> void:
	var h := at(hero_px(u).x, hero_px(u).y); var fast := hero_px(u).distance_to(hero_px(u - .05)) / .05 / 99.0
	for l in leaves:
		var near: float = Vector2(l.p.x - h.x, l.p.z - h.z).length(); var boom: float = l.p.distance_to(at(1165, 470)) if u > KILL and u < KILL + .1 else 99.0
		if near < .95 and l.p.y < .8 and fast > 1.0: l.rest = -1; l.v = Vector3(l.p.x - h.x + .9, 0, l.p.z - h.z).normalized() * dice.randf_range(1.2, 2.6) + Vector3(0, dice.randf_range(2.0, 3.6), 0)
		if boom < 4.0: l.rest = -1; l.v = (l.p - at(1165, 470)).normalized() * (5.5 - boom) + Vector3(0, 2.6, 0)
		if l.rest >= 0:
			l.rest -= 1; if l.rest < 0: l.merge(_leaf(), true)
			continue
		l.seed += dt; l.v = l.v.lerp(Vector3(.75 + .9 * sin(l.seed * 2.1), -.85 - .25 * cos(l.seed * 4.2), .55 + .4 * cos(l.seed * 1.3)), 1 - exp(-dt * 2.6)); l.p += l.v * dt; l.a += l.v.x * dt * 2.2
		if l.p.y < .02:
			var on: Vector3 = eye.affine_inverse() * (l.p as Vector3); var px: Vector2 = Vector2(on.x, -on.y) / -on.z / tan(deg_to_rad(CAM_FOV) * .5) * PX.y * .5 + PX * .5
			if Geometry2D.is_point_in_polygon(px, _pts(BACK) + _pts(EDGE)): l.p.y = .02; l.rest = dice.randi_range(40, 130)
			elif l.p.y < -5: l.merge(_leaf(), true)

var pen_v := PackedVector3Array()
var pen_c := PackedColorArray()
func _shape(a: Array, p: Vector3, x: Vector3, y: Vector3, col: Color, ink := .012, lift := 0.0) -> void:
	var q := _pts(a); var z := cam.global_basis.z
	for part in ([[Geometry2D.offset_polygon(q, ink / x.length()), Color("2b1430"), 0.0], [[q], col, .012]] if ink > 0 else [[[q], col, .012]]):
		for g: PackedVector2Array in part[0]:
			for i in Geometry2D.triangulate_polygon(g): pen_v.append(p + x * g[i].x - y * g[i].y + z * (lift + part[2])); pen_c.append(part[1].srgb_to_linear())

func _paint_small() -> void:
	pen_v = PackedVector3Array(); pen_c = PackedColorArray(); var r := cam.global_basis.x; var w := cam.global_basis.y
	for l in leaves:
		var held: float = floorf(l.a * 5.0) / 5.0; var flat: bool = l.rest >= 0; var x := r * cos(held) + (Vector3.BACK if flat else w) * sin(held); var y := (Vector3.FORWARD if flat else w) * cos(held) + r * sin(held)
		if not flat: x *= maxf(.25, absf(cos(l.seed * 5.0)))
		var c: Color = [Color("35d6cb"), Color("f0386e")][l.c]; if cos(l.seed * 5.0) < 0: c = [Color("0d8d98"), Color("a8215f")][l.c]
		_shape(Draw.LEAF, l.p, x * .82 * l.s, y * .82 * l.s, c, .013)
	for b in birds:
		var s := .74; var x: Vector3 = r * b.d * s; var y := w * s
		if b.fly:
			var wing: Array = Draw.WINGS[int(b.n / 2) % 4]; _shape(wing, b.p + r * .03 * b.d, x, y, Color("1b8f97")); _shape(Draw.FLY, b.p, x, y, Color("fdf3dd"), .012, .03); _shape(wing, b.p, x, y, Color("49cfc8"), .012, .06); _shape(EYE, b.p + x * .172 + y * .022, x, y, Color("2b1430"), 0, .08)
		else:
			var low: bool = b.n % 40 > 24 and b.n % 8 < 5; _shape(Draw.PECK if low else Draw.STAND, b.p, x, y, Color("fdf3dd"), .012, .02); _shape(Draw.FOLDED_LOW if low else Draw.FOLDED, b.p, x, y, Color("2bb0ae"), .010, .05); _shape(EYE, b.p + (x * .205 + y * .085 if low else x * .168 + y * .282), x, y, Color("2b1430"), 0, .08); _shape([-.02, -.06, .0, -.06, .0, .03, -.02, .03], b.p, x, y, Color("d8674f"), 0, .0); _shape([.03, -.06, .05, -.06, .05, .03, .03, .03], b.p, x, y, Color("d8674f"), 0, .0)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = pen_v; a[Mesh.ARRAY_COLOR] = pen_c; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; host.add_child(mi)
