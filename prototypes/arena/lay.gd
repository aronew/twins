extends RefCounted
## What all the places that are put together from sculpted pieces have in common: Runestone Court (works.gd), Crimson Ruins (ruins.gd), Amber Meadow (meadow.gd) and Lantern Wharf (dock.gd).
## A Pile gathers everything that will stand on one island; then it is drawn, each kind of piece in one go. Around it: finding room at the edge, the rock underneath, water that falls, beams of light.
## Each of those places is a script of its own with a story, and gives: part(name) the mesh, skin(name, colours) what it is made of, and SIGNS, where signs may glow on it.

const Isle := preload("res://isle.gd"); const Level := preload("res://level.gd"); const RUNE := preload("res://rune.gdshader"); const SHAFT := preload("res://shaft.gdshader"); const FALL := preload("res://fall.gdshader"); const RELIC := preload("res://relic.gdshader"); const AFAR := preload("res://afar.gdshader"); const IVY := preload("res://ivy.gdshader")

static var _files := {}; static var _skins := {}; static var _falls := {}; static var _beams: Array = []; static var _sign: ShaderMaterial; static var _square: QuadMesh
## One piece out of one of these files (models/<file>.glb), whichever has it.
static func part(files: Array, what: String) -> Mesh:
	for f: String in files:
		if not _files.has(f):
			var all := {}; var sc: Node = (load("res://models/%s.glb" % f) as PackedScene).instantiate(); for n in sc.get_children(): all[str(n.name)] = (n as MeshInstance3D).mesh
			sc.free(); _files[f] = all
		if _files[f].has(what): return _files[f][what]
	return null

## Everything that will stand on one island, gathered first and drawn in as few goes as possible.
class Pile:
	var how: GDScript; var heaps := {}; var runes: Array = []; var g := RandomNumberGenerator.new(); var taken: Array = []; var grown: Array = []; var main: PackedVector2Array; var ways: Array = []; var great := ""; var great_at := Vector3.ZERO; var brook := Callable()   # great: the big thing behind the fight, if there was room. brook: where the stream is at this depth, if there is one
	func _init(how_: GDScript) -> void: how = how_   # the place it belongs to
	## Does a way leave right here? Then nothing may stand or hang here.
	func crossed(x: float, z: float, air: float, but := 99.0) -> bool: return ways.any(func(a: float) -> bool: return a != but and absf(Vector2(x, z).dot(Vector2.from_angle(a).orthogonal())) < air and Vector2(x, z).dot(Vector2.from_angle(a)) > Level.reach(main, a) - 2.0)
	func add(skin_: String, what: String, at: Transform3D, lit := .0) -> void:
		var h: Dictionary = heaps.get_or_add(skin_, {}); (h.get_or_add(what, []) as Array).append(at)
		if lit > 0 and how.SIGNS.has(what): for q: Array in how.SIGNS[what]: sign_(at * Transform3D(Basis(), q[0]), q[1], q[2], lit * g.randf_range(.75, 1.05))
	func sign_(at: Transform3D, w: float, h: float, lit: float, which := -1) -> void: runes.append([at * Transform3D(Basis.from_scale(Vector3(w, h, 1)), Vector3.ZERO), Color(float(g.randi() % 8 if which < 0 else which), g.randf(), lit, 0)])
	func light(at: Transform3D, w: float, h: float, lit: float) -> void: runes.append([at * Transform3D(Basis.from_scale(Vector3(w, h, 1)), Vector3.ZERO), Color(0, g.randf(), lit, 1)])

static func at(p: Vector3, turn := 0.0, s := 1.0, lean := Vector3.ZERO) -> Transform3D: return Transform3D((Basis(Vector3.UP, turn) * Basis.from_euler(lean * PI / 180.0)).scaled(Vector3.ONE * s), p)

## From the gathered lists to things that are drawn: one for each kind of piece.
static func pour(node: Node3D, S: Pile, L: Dictionary) -> void:
	node.set_meta("heaps", S.heaps); node.set_meta("great", S.great); node.set_meta("great_at", S.great_at)   # what stands where, for the checks: drawn in groups, it cannot be asked later
	for k: String in S.heaps:
		for what: String in S.heaps[k]:
			var list: Array = S.heaps[k][what]; var n: GeometryInstance3D
			if list.size() == 1: n = MeshInstance3D.new(); n.mesh = S.how.part(what); n.transform = list[0]
			else:
				var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = S.how.part(what); mm.instance_count = list.size(); for i in list.size(): mm.set_instance_transform(i, list[i])
				n = MultiMeshInstance3D.new(); n.multimesh = mm
			n.material_override = S.how.skin(k, L); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if k.begins_with("under") or k.begins_with("air") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; n.lod_bias = .6; node.add_child(n)
	if S.runes.is_empty(): return
	if not _sign: _sign = ShaderMaterial.new(); _sign.shader = RUNE; _sign.set_shader_parameter("signs", load("res://models/runes.png")); _square = QuadMesh.new(); _square.size = Vector2.ONE
	var mr := MultiMesh.new(); mr.transform_format = MultiMesh.TRANSFORM_3D; mr.use_custom_data = true; mr.mesh = _square; mr.instance_count = S.runes.size(); for i in S.runes.size(): mr.set_instance_transform(i, S.runes[i][0]); mr.set_instance_custom_data(i, S.runes[i][1])
	var r := MultiMeshInstance3D.new(); r.multimesh = mr; r.material_override = _sign; r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(r)

## The edge as a line of points a step apart: [where, which way is out, how far along].
static func along(poly: PackedVector2Array, step: float, from := 0.0) -> Array:
	var out: Array = []; var d := from; var left := 0.0
	for i in poly.size():
		var a := poly[i]; var b := poly[(i + 1) % poly.size()]; var long := a.distance_to(b); var o := (b - a).orthogonal().normalized(); if o.dot((a + b) * .5) < 0: o = -o
		while d <= left + long: out.append([a.lerp(b, (d - left) / long), o, d]); d += step
		left += long
	return out

## Is there room for something here? half: half its width, deep: how far back it goes. Never across a way, on a small island, or in something else.
static func room(S: Pile, main: PackedVector2Array, ways: Array, isles: Array, p: Vector2, back: Vector2, half: float, deep: float, air := 2.7) -> bool:
	var side := back.orthogonal(); var n := maxi(1, ceili(half / 1.2)); var m := maxi(1, ceili(deep / 1.6))
	for i in range(-n, n + 1): for j in m + 1:
		var q := p + side * half * i / n + back * deep * j / m
		for a: float in ways: var d := Vector2.from_angle(a); var along := q.dot(d); if along > Level.reach(main, a) - 4.0 and absf(q.dot(d.orthogonal())) < air: return false
		for k in range(1, isles.size()): var e: Array = isles[k]; var z: Vector2 = q - e[0]; if Vector2(z.x / (e[1] + 1.0), z.y / (e[2] + 1.0)).length() < 1.0: return false
		for t: Array in S.taken: if q.distance_to(t[0]) < t[1]: return false
	return true

static func take(S: Pile, p: Vector2, back: Vector2, half: float, deep: float) -> void:
	var side := back.orthogonal(); for i in range(-ceili(half), ceili(half) + 1): for j in range(0, ceili(deep) + 1, 2): S.taken.append([p + side * clampf(i, -half, half) + back * j, .9])

## Where the great thing behind the fight goes: as near the middle of the back edge as there is room. sizes: half width, depth and height of each. slim: what fits where the wide one does not.
## Gives [which one, where, half its width], and lays the ground it stands on. Nothing if there is no room at all.
static func spot(S: Pile, isles: Array, which: String, slim: String, sizes: Dictionary, sink := 0.0, low := 0.0) -> Array:   # sink: how much lower it stands for every metre it had to move out, so its top stays in the picture. low: how far the ground there lies below the floor
	var main := S.main; var ways := S.ways; var best := 1e9; var spot_: Array = []; var name_ := which; var line := along(main, 1.4)
	for go: String in [which, slim]:
		var wide: float = sizes[go][0]
		for i in range(-8, 9):
			var a := -PI * .5 + i * .14; var p := Vector2.from_angle(a) * Level.reach(main, a); var turn := clampf((a + PI * .5) * .62, -.42, .42); var back := Vector2(sin(turn), -cos(turn)); var side := back.orthogonal(); var far := 0.0; var gap := 0.0
			for q: Array in line: var z: Vector2 = q[0] - p; if absf(z.dot(side)) < wide - .4: far = maxf(far, z.dot(back))
			for q: Array in line: var z: Vector2 = q[0] - p; if absf(z.dot(side)) < wide - .4 and q[1].y < .2: gap = maxf(gap, far - z.dot(back))
			p += back * (far + .55)
			for push: float in [0.0, 3.0, 6.0, 9.0]:   # between two ways there is only room farther out
				if sizes[go].size() > 3 and push > float(sizes[go][3]) or not room(S, main, ways, isles, p + back * push, back, wide, sizes[go][1]): continue
				var cost := gap + push * .5 + absf(i) * .16 + S.g.randf() * .4; if cost < best: best = cost; spot_ = [p + back * push, back, turn, -low - sink * push]
				break
		if spot_.size(): name_ = go; break
	if spot_.is_empty(): return []
	var p: Vector2 = spot_[0]; var X := at(Vector3(p.x, spot_[3], p.y), -spot_[2]); var half: float = sizes[name_][0]; take(S, p - spot_[1] * 1.0, spot_[1], half, float(sizes[name_][1]) + 1.0)
	var n := ceili(half * 2.0 / 5.0); for i in n: S.add("under", "ledge%d" % (S.g.randi() % 2), X * at(Vector3((i - (n - 1) * .5) * (half * 2.0 / n), -.06 * i, .9), 0.0, 1.06))
	S.great = name_; S.great_at = X.origin; S.grown.append([X, half]); return [name_, X, half]

## The island's own rock: pieces of cliff hanging down all round it.
static func cliffs(S: Pile, poly: PackedVector2Array, mid: Vector2, s: float, low := 0.0) -> void:
	var own := PackedVector2Array(); for v in poly: own.append(v - mid)
	for q: Array in along(own, 3.7 * s): var p: Vector2 = mid + q[0]; var o: Vector2 = q[1]; S.add("under", "cliff%d" % (S.g.randi() % 3), at(Vector3(p.x, S.g.randf_range(-.42, -.12) * s - low, p.y) - Vector3(o.x, 0, o.y) * .12, atan2(o.x, o.y) + S.g.randf_range(-.08, .08), s * S.g.randf_range(.94, 1.1)))

## Water leaves over the front edge, where it runs straight, through a gap in the stones.
static func overflow(W: Node3D, node: Node3D, S: Pile, main: PackedVector2Array, ways: Array, isles: Array, L: Dictionary, low := 0.0, out := .25) -> void:
	var best := -9.0; var spot: Array = []
	for q: Array in along(main, .9):
		var o: Vector2 = q[1]; var p: Vector2 = q[0]; if o.y < .72 or ways.any(func(a: float) -> bool: return absf(p.dot(Vector2.from_angle(a).orthogonal())) < 3.4 and p.dot(Vector2.from_angle(a)) > 0) or range(1, isles.size()).any(func(k: int) -> bool: return p.distance_to(isles[k][0]) < isles[k][1] + 3.0): continue
		var k := o.y + .04 * absf(p.x) + S.g.randf() * .1; if k > best: best = k; spot = q
	if spot.is_empty(): return
	var p: Vector2 = spot[0] + spot[1] * out; var turn := atan2(spot[1].x, spot[1].y); fall(W, node, at(Vector3(p.x, -.06 - low, p.y), turn), 2.1, 15.0, 1.0, L)

## Small green and coral things at the feet of the big ones.
static func clumps(S: Pile, c: RefCounted, grass: Array, L: Dictionary) -> void:
	for q: Array in S.grown:
		var X: Transform3D = q[0]; var half: float = q[1]
		for i in 5: var z: float = S.g.randf_range(.42, .85); var u: float = -half + 2.0 * half * (i + S.g.randf()) / 5.0; if absf(u) > 2.2: c.dome(X * Vector3(u, -.12, .9 + S.g.randf_range(-.3, .3)), Vector3(z, z * .75, z * .9), L.leaf if S.g.randf() < .6 else L.leaf2)
		for i in 60: var p: Vector3 = X * Vector3(S.g.randf_range(-half, half), -.05, S.g.randf_range(.3, 1.9)); grass.append([p, S.g.randf_range(.6, 1.15), L.blade if S.g.randf() < .55 else L.blade2 if S.g.randf() < .85 else L.plant])

## Water that falls. The same few materials for all of it.
static func fall(W: Node3D, node: Node3D, X: Transform3D, wide: float, deep: float, out: float, L: Dictionary, lands := 0.0, far := 0.0) -> void:   # lands: 1 if you see where it ends. far: how much of the air is in front of it
	var key := "%s %.1f %.1f %.0f %.2f" % [L.name, wide, deep, lands, far]
	if not _falls.has(key):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 12; var rows: Array = []; for i in n + 1: var k := float(i) / n; rows.append(Vector3(0, .02 - deep * pow(k, 1.7), out * (1.0 - pow(1.0 - k, 2.2))))
		for i in n: for v: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]: var k: float = float(v[0]) / n; st.set_uv(Vector2(v[1], k)); st.set_normal(Vector3.BACK); st.add_vertex(rows[v[0]] + Vector3((v[1] - .5) * wide * (1.0 + k * .16), 0, .10 * sin(v[1] * PI)))
		var f := ShaderMaterial.new(); f.shader = FALL; f.set_shader_parameter("haze", L.haze); f.set_shader_parameter("long_", deep); f.set_shader_parameter("wide", wide); f.set_shader_parameter("lands", lands); f.set_shader_parameter("far", far); if L.has("water"): for j in 3: f.set_shader_parameter(["deep", "mid", "light_"][j], L.water[j])
		_falls[key] = [st.commit(), f]; W.flows.append(f)
	var m := MeshInstance3D.new(); m.mesh = _falls[key][0]; m.material_override = _falls[key][1]; m.transform = X; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(m)

## A beam of the low sun, standing in the air.
static func beam(S: Pile, node: Node3D, o: Vector3, wide: float, i: int) -> void:
	if _beams.is_empty(): for k in 3: var m := ShaderMaterial.new(); m.shader = SHAFT; m.set_shader_parameter("much", [.26, .22, .20][k]); m.set_shader_parameter("seed", 3.7 * k); m.render_priority = 3; _beams.append(m)
	var up: Vector3 = Basis.from_euler(S.how.SUN * PI / 180.0).z; var x := up.cross(Vector3(0, .5, .866)).normalized() * wide; var top := up * 17.0; var bs := SurfaceTool.new(); bs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Array in [[top - x * .7, 0, 0], [top + x * .7, 1, 0], [x, 1, 1], [top - x * .7, 0, 0], [x, 1, 1], [-x, 0, 1]]: bs.set_uv(Vector2(v[1], v[2])); bs.add_vertex(v[0])
	var b := MeshInstance3D.new(); b.mesh = bs.commit(); b.material_override = _beams[i]; b.position = o; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(b)

## A trunk and three domes of leaves, each in one colour.
static func tree(S: Pile, c: RefCounted, t: Transform3D, one: Color, two: Color, skin_ := "stone") -> void:
	if skin_ == "stone" and S.crossed(t.origin.x, t.origin.z, 3.5): return
	S.add(skin_, "trunk%d" % (S.g.randi() % 2), t); var s := t.basis.get_scale().x
	for b: Array in [[Vector3(2.35, 4.15, .15), Vector3(2.15, 1.45, 1.8), 0.0], [Vector3(-1.30, 3.45, .35), Vector3(1.55, 1.15, 1.4), .10], [Vector3(.65, 4.95, -.35), Vector3(1.65, 1.20, 1.5), 1.0]]: c.dome(t * (b[0] as Vector3), (b[1] as Vector3) * s, one.lerp(two, .7 * float(b[2])), -.10)

## What the pieces of a place are made of. stone: its colours. looks: what is different for "under", "air" and so on. far0 to far2 is the same stone in the distance, paler with every step.
static func skin(how: GDScript, what: String, L: Dictionary, stone: Dictionary, looks: Dictionary) -> ShaderMaterial:
	var key := [how, what]; if _skins.has(key): return _skins[key]
	if what == "ivy": var v := ShaderMaterial.new(); v.shader = IVY; _skins[key] = v; return v
	var d := int(what[3]) if what.begins_with("far") else -1; var m := Isle.skin(L, stone.merged({"far": [.36, .60, .80][d], "drop": [15.0, 28.0, 48.0][d], "foot": [40.0, 60.0, 96.0][d]}, true) if d >= 0 else stone.merged(looks.get(what, {}), true)); _skins[key] = m
	if d < 0: return m
	m.shader = AFAR; m.set_shader_parameter("haze", (L.haze as Color).lerp(L.cloud, [.16, .30, .44][d])); m.set_shader_parameter("sun_way", Basis.from_euler(how.SUN * PI / 180.0).z); m.set_shader_parameter("way2", Basis.from_euler(how.SUN2 * PI / 180.0).z); m.set_shader_parameter("sun2", how.SUN2_C); m.set_shader_parameter("much2", how.SUN2_K / 1.14); return m
## The picture has its middle where the camera looks: what is behind it gets paler.
static func breathe(how: GDScript, focus: Vector3) -> void: for k: Array in _skins: if k[0] == how and k[1] != "ivy" and not (k[1] as String).begins_with("far"): _skins[k].set_shader_parameter("mid", focus.z)

## Something in the distance, put together from a few pieces. list: [which, where]. falls: [where, how wide, how deep] for water.
static func distant(W: Node3D, how: GDScript, depth: int, list: Array, falls: Array, L: Dictionary) -> Node3D:
	var n := Node3D.new(); var m: ShaderMaterial = how.skin("far%d" % depth, L)
	for q: Array in list: var i := MeshInstance3D.new(); i.mesh = how.part(q[0]); i.transform = q[1]; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.lod_bias = .5; n.add_child(i)
	for q: Array in falls: fall(W, n, at(q[0]), q[1], q[2], .8, L, 0.0, [.50, .66, .80][depth])
	return n
## The floor of the big island learns where the path runs, where the stream is, and so on.
static func ground(node: Node3D, what: String, value: Variant) -> void: for m: ShaderMaterial in node.get_meta("floor", []): m.set_shader_parameter(what, value)
