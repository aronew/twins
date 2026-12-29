extends RefCounted
## Runestone Court: what is left of the machine that once held the islands in place. Everything big is sculpted (models/works.glb, made by models/make/works.py) and wears the painted skin of the test island (cubes.gdshader).
## The story: whoever built this stacked it from cut cubes and cast what turned in copper. Then it broke. A gear tore loose and rolled through a wall; the mill still turns, for nobody; blocks have begun to rise, up and to the right, to where the storm pulls;
## and at the end of every level stands the door the builders left by. It is not quite shut, and it was made for two.
## Every island is put together anew: one great thing behind the fight, walls and trees beside it, low stones in front, and nothing where a way leaves.

const Isle := preload("res://isle.gd"); const Level := preload("res://level.gd"); const CUBES := preload("res://cubes.gdshader"); const AFAR := preload("res://afar.gdshader"); const RUNE := preload("res://rune.gdshader"); const SHAFT := preload("res://shaft.gdshader"); const FALL := preload("res://fall.gdshader")
const SUN := Vector3(-36, -58, 0); const SUN2 := Vector3(-10, 132, 0); const SUN2_K := 1.05; const SUN2_C := Color(.05, .66, 1.0)
const VIOLET := Color(.42, .30, 1.0)

## Where the smooth fields for signs are, on each piece: middle, width, height.
const SIGNS := {"block0": [[Vector3(0, .89, .90), 1.12, 1.12]], "block1": [[Vector3(0, .67, .68), .86, .86]], "block2": [[Vector3(0, .50, .51), .66, .66]], "block3": [[Vector3(0, 1.62, .50), .80, 1.0]], "wall0": [[Vector3(-1.15, .66, -.02), .82, .82]], "wall1": [[Vector3(0, 2.05, -.02), .9, .9]],
	"pier0": [[Vector3(0, 1.62, .67), .76, .9]], "pier1": [[Vector3(0, 1.62, .67), .76, .9]], "engine": [[Vector3(-3.35, 2.08, -.29), 1.02, 1.02], [Vector3(3.35, 2.08, -.29), 1.02, 1.02], [Vector3(-3.35, 4.98, -.38), .84, .84]],
	"door": [[Vector3(-2.72, 4.05, -3.09), .84, .84], [Vector3(2.72, 4.05, -3.09), .84, .84]], "breach": [[Vector3(-4.4, 2.2, -.18), .84, .84], [Vector3(4.3, .75, -.18), .74, .74]], "mill": [[Vector3(-.75, 1.75, -.93), .74, .74], [Vector3(-4.3, 1.75, -.93), .74, .74]], "stump": [[Vector3(0, .62, .66), .84, .84], [Vector3(-.6, 2.0, -.69), .84, .84]]}
## The great things: how wide to each side, how deep, how high.
const GREAT := {"engine": [5.3, 4.6, 8.6], "door": [5.2, 6.2, 10.9], "breach": [5.5, 6.8, 7.2], "mill": [6.4, 3.6, 6.9], "stump": [3.0, 4.2, 9.6]}

static var _parts := {}; static var _skins := {}; static var _falls := {}; static var _beams: Array = []; static var _sign: ShaderMaterial; static var _square: QuadMesh
static func part(what: String) -> Mesh:
	if _parts.is_empty(): var sc: Node = (load("res://models/works.glb") as PackedScene).instantiate(); for n in sc.get_children(): _parts[str(n.name)] = (n as MeshInstance3D).mesh
	return _parts[what]

## What the pieces are made of. Shared by every island of the court.
static func skin(what: String, L: Dictionary) -> ShaderMaterial:
	if _skins.has(what): return _skins[what]
	var stone := {"stone": Color("6f63b4"), "pale": Color("b3a6ee"), "deep": Color("22144e"), "moss": Color("7c2a4c"), "moss2": Color("e0705e"), "metal": Color("8f4a3c"), "bark": Color("52324e"), "rim": Color("c9a2ff"), "grown": -.30, "drop": 2.4, "foot": 15.0}
	var copper := {"stone": Color("a5523c"), "pale": Color("f0a06c"), "deep": Color("3a1036"), "moss": Color("1f6f78"), "moss2": Color("4fc4b0"), "grown": -.34, "rim": Color("ffc09a"), "carved": .25, "ground": .35}
	var more := {}
	match what:
		"stone": more = stone
		"under": more = stone.merged({"stone": Color("54489c"), "pale": Color("8378cc"), "grown": -.40, "scale": .13, "carved": .4, "drop": 1.2, "foot": 11.5}, true)
		"air": more = stone.merged({"bob": .20, "rim_k": .55, "ground": 0.0, "grown": -.42}, true)
		"copper": more = stone.merged(copper, true)
		"turn": more = stone.merged(copper, true).merged({"spin": -.35}, true)
		"turn2": more = stone.merged(copper, true).merged({"spin": .544}, true)
		"far0": more = stone.merged({"far": .50, "drop": 11.0, "foot": 34.0, "rim_k": .5}, true)
		"far1": more = stone.merged({"far": .70, "drop": 22.0, "foot": 52.0, "rim_k": .4}, true)
		"far2": more = stone.merged({"far": .86, "drop": 38.0, "foot": 84.0, "rim_k": .2}, true)
	var m := Isle.skin(L, more); m.shader = AFAR if what.begins_with("far") else CUBES; _skins[what] = m
	if m.shader == AFAR: m.set_shader_parameter("haze", (L.haze as Color).lerp(L.cloud, [.16, .30, .44][int(what[3])])); m.set_shader_parameter("sun_way", Basis.from_euler(SUN * PI / 180.0).z); m.set_shader_parameter("way2", Basis.from_euler(SUN2 * PI / 180.0).z); m.set_shader_parameter("sun2", SUN2_C); m.set_shader_parameter("much2", SUN2_K / 1.14)
	return m

## The picture has its middle where the camera looks: what is behind it gets paler.
static func breathe(focus: Vector3) -> void: for k in ["stone", "under", "air", "copper", "turn", "turn2"]: if _skins.has(k): _skins[k].set_shader_parameter("mid", focus.z)

## Everything that will stand on one island, gathered first and drawn in as few goes as possible.
class Pile:
	var heaps := {}; var runes: Array = []; var g := RandomNumberGenerator.new(); var taken: Array = []; var grown: Array = []; var main: PackedVector2Array; var ways: Array = []
	## Does a way leave right here? Then nothing may stand or hang here.
	func crossed(x: float, z: float, air: float, but := 99.0) -> bool: return ways.any(func(a: float) -> bool: return a != but and absf(Vector2(x, z).dot(Vector2.from_angle(a).orthogonal())) < air and Vector2(x, z).dot(Vector2.from_angle(a)) > Level.reach(main, a) - 2.0)
	func add(skin_: String, what: String, at: Transform3D, lit := .0) -> void:
		var h: Dictionary = heaps.get_or_add(skin_, {}); (h.get_or_add(what, []) as Array).append(at)
		if lit > 0 and SIGNS.has(what): for q: Array in SIGNS[what]: sign_(at * Transform3D(Basis(), q[0]), q[1], q[2], lit * g.randf_range(.75, 1.05))
	func sign_(at: Transform3D, w: float, h: float, lit: float, which := -1) -> void: runes.append([at * Transform3D(Basis.from_scale(Vector3(w, h, 1)), Vector3.ZERO), Color(float(g.randi() % 8 if which < 0 else which), g.randf(), lit, 0)])
	func light(at: Transform3D, w: float, h: float, lit: float) -> void: runes.append([at * Transform3D(Basis.from_scale(Vector3(w, h, 1)), Vector3.ZERO), Color(0, g.randf(), lit, 1)])

static func at(p: Vector3, turn := 0.0, s := 1.0, lean := Vector3.ZERO) -> Transform3D: return Transform3D((Basis(Vector3.UP, turn) * Basis.from_euler(lean * PI / 180.0)).scaled(Vector3.ONE * s), p)

## Everything about one island, as small jobs. main: the edge of its floor.
static func jobs(W: Node3D, c: RefCounted, node: Node3D, P: Dictionary, L: Dictionary, main: PackedVector2Array, grass: Array, seed_: int) -> Array:
	var S := Pile.new(); S.g.seed = seed_ * 7 + 3; var ways: Array = P.get("ways", [.785, 2.356, -.785, -2.356]); S.main = main; S.ways = ways; var kind: String = P.get("kind", "fight"); var todo: Array = []
	var which: String = "engine" if kind == "start" else "door" if kind == "gate" else ["mill", "breach", "stump", "engine"][seed_ % 4]
	todo.append(_great.bind(W, S, c, node, main, ways, P.isles, which, L)); todo.append(_walls.bind(S, main, ways, P.isles)); todo.append(_rim.bind(S, main, ways)); todo.append(_cliffs.bind(S, main, Vector2.ZERO, 1.0))
	for i in range(1, P.isles.size()): var q: Array = P.isles[i]; todo.append(_small.bind(W, S, c, node, q, i, L))
	todo.append(_blocks.bind(S, c, P.blocks)); todo.append(_below.bind(S, c, main, ways, P.isles, L)); todo.append(_rising.bind(S, main, ways)); todo.append(_water.bind(W, node, S, main, ways, P.isles, L))
	todo.append(func() -> void: W._tufts(c, main, Vector2.ZERO, grass, L, false, []); _clumps(S, c, grass, L))
	todo.append(_pour.bind(node, S, L)); return todo

## From the gathered lists to things that are drawn: one for each kind of piece.
static func _pour(node: Node3D, S: Pile, L: Dictionary) -> void:
	node.set_meta("heaps", S.heaps)   # what stands where, for the checks: drawn in groups, it cannot be asked later
	for k: String in S.heaps:
		for what: String in S.heaps[k]:
			var list: Array = S.heaps[k][what]; var n: GeometryInstance3D
			if list.size() == 1: n = MeshInstance3D.new(); n.mesh = part(what); n.transform = list[0]
			else:
				var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = part(what); mm.instance_count = list.size(); for i in list.size(): mm.set_instance_transform(i, list[i])
				n = MultiMeshInstance3D.new(); n.multimesh = mm
			n.material_override = skin(k, L); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if k in ["under", "air"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; n.lod_bias = .6; node.add_child(n)
	if S.runes.is_empty(): return
	if not _sign: _sign = ShaderMaterial.new(); _sign.shader = RUNE; _sign.set_shader_parameter("signs", load("res://models/runes.png")); _square = QuadMesh.new(); _square.size = Vector2.ONE
	var mr := MultiMesh.new(); mr.transform_format = MultiMesh.TRANSFORM_3D; mr.use_custom_data = true; mr.mesh = _square; mr.instance_count = S.runes.size(); for i in S.runes.size(): mr.set_instance_transform(i, S.runes[i][0]); mr.set_instance_custom_data(i, S.runes[i][1])
	var r := MultiMeshInstance3D.new(); r.multimesh = mr; r.material_override = _sign; r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(r)

# --- finding room

## The edge as a line of points a step apart: [where, which way is out, how far along].
static func _along(poly: PackedVector2Array, step: float, from := 0.0) -> Array:
	var out: Array = []; var d := from; var left := 0.0
	for i in poly.size():
		var a := poly[i]; var b := poly[(i + 1) % poly.size()]; var long := a.distance_to(b); var o := (b - a).orthogonal().normalized(); if o.dot((a + b) * .5) < 0: o = -o
		while d <= left + long: out.append([a.lerp(b, (d - left) / long), o, d]); d += step
		left += long
	return out

## Is there room for something here? half: half its width, deep: how far back it goes. Never across a way, on a small island, or in something else.
static func _free(S: Pile, main: PackedVector2Array, ways: Array, isles: Array, p: Vector2, back: Vector2, half: float, deep: float, air := 2.7) -> bool:
	var side := back.orthogonal(); var n := maxi(1, ceili(half / 1.2)); var m := maxi(1, ceili(deep / 1.6))
	for i in range(-n, n + 1): for j in m + 1:
		var q := p + side * half * i / n + back * deep * j / m
		for a: float in ways: var d := Vector2.from_angle(a); var along := q.dot(d); if along > Level.reach(main, a) - 4.0 and absf(q.dot(d.orthogonal())) < air: return false
		for k in range(1, isles.size()): var e: Array = isles[k]; var z: Vector2 = q - e[0]; if Vector2(z.x / (e[1] + 1.0), z.y / (e[2] + 1.0)).length() < 1.0: return false
		for t: Array in S.taken: if q.distance_to(t[0]) < t[1]: return false
	return true
static func _take(S: Pile, p: Vector2, back: Vector2, half: float, deep: float) -> void:
	var side := back.orthogonal(); for i in range(-ceili(half), ceili(half) + 1): for j in range(0, ceili(deep) + 1, 2): S.taken.append([p + side * clampf(i, -half, half) + back * j, .9])

# --- the great thing behind the fight

static func _great(W: Node3D, S: Pile, c: RefCounted, node: Node3D, main: PackedVector2Array, ways: Array, isles: Array, which: String, L: Dictionary) -> void:
	var best := 1e9; var spot: Array = []; var name_ := which; var line := _along(main, 1.4)
	for go: String in [which, "stump"]:   # the slim one fits where the wide one does not
		var wide: float = GREAT[go][0]
		for i in range(-8, 9):
			var a := -PI * .5 + i * .14; var p := Vector2.from_angle(a) * Level.reach(main, a); var turn := clampf((a + PI * .5) * .62, -.42, .42); var back := Vector2(sin(turn), -cos(turn)); var side := back.orthogonal(); var far := 0.0; var gap := 0.0
			for q: Array in line: var z: Vector2 = q[0] - p; if absf(z.dot(side)) < wide - .4: far = maxf(far, z.dot(back))
			for q: Array in line: var z: Vector2 = q[0] - p; if absf(z.dot(side)) < wide - .4 and q[1].y < .2: gap = maxf(gap, far - z.dot(back))
			p += back * (far + .55)
			for push: float in [0.0, 3.0, 6.0, 9.0]:   # between two ways there is only room farther out
				if not _free(S, main, ways, isles, p + back * push, back, wide, GREAT[go][1]): continue
				var cost := gap + push * .5 + absf(i) * .16 + S.g.randf() * .4; if cost < best: best = cost; spot = [p + back * push, back, turn]
				break
		if spot.size(): name_ = go; break
	if spot.is_empty(): return
	var p: Vector2 = spot[0]; var X := at(Vector3(p.x, 0, p.y), -spot[2]); var half: float = GREAT[name_][0]; _take(S, p - spot[1] * 1.0, spot[1], half, float(GREAT[name_][1]) + 1.0)
	var n := ceili(half * 2.0 / 5.0); for i in n: S.add("under", "ledge%d" % (S.g.randi() % 2), X * at(Vector3((i - (n - 1) * .5) * (half * 2.0 / n), -.06 * i, .9), 0.0, 1.06))
	S.grown.append([X, half])
	match name_:
		"engine": _engine(W, S, c, node, X, L)
		"door": _door(W, S, c, node, X, L)
		"breach": _breach(W, S, c, node, X, L)
		"mill": _mill(W, S, c, node, X, L)
		_: _stump(W, S, c, node, X, L)

## The heart of it. The big gear stands still, half out of its bed.
static func _engine(_W: Node3D, S: Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	S.add("stone", "engine", X, 1.0); S.add("copper", "gear0", X * at(Vector3(-.05, 3.35, -.62), 0.0, 1.0, Vector3(-7, 5, 11))); S.add("copper", "gear1", X * at(Vector3(2.95, 5.35, -.02), 0.0, 1.0, Vector3(0, 0, 8))); S.add("copper", "gear2", X * at(Vector3(3.4, .55, .85), .5, 1.0, Vector3(-62, 0, 20)))
	S.light(X * at(Vector3(0, 3.45, -1.55)), 5.4, 5.4, .55); c.lamps.append([X * Vector3(0, 2.4, .8), 0.0, VIOLET, .30, 4.4]); _beam(node, X * Vector3(-.4, 0, 3.0), 1.5, 1)
	_tree(S, c, X * at(Vector3(-6.1, -.1, -2.6), .4, 1.05), L.leaf, L.leaf2); S.add("stone", "block1", X * at(Vector3(-3.9, 0, .75), .5, .9), .6); S.add("stone", "block5", X * at(Vector3(-2.6, -.02, .95), .9))
	S.add("air", "block2", X * at(Vector3(4.6, 7.4, -1.4), .5, 1.0, Vector3(16, 0, -14)), .7); S.add("air", "block5", X * at(Vector3(5.6, 8.9, -1.8), .2, 1.1, Vector3(30, 10, 20)))

## The door. Light comes through the gap, down the steps and out over the floor.
static func _door(_W: Node3D, S: Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	S.add("stone", "door", X, 1.0); S.sign_(X * at(Vector3(0, 8.45, -3.50)), 1.5, 1.5, 1.0, 1)
	for s in 2: for q: Array in [[4.87, 1.66, 2], [2.77, 1.02, 7]]: var k: float = [-1, 1][s]; S.sign_(X * at(Vector3(k * 1.80, 0, -3.55), deg_to_rad([9, -15][s])) * at(Vector3(-k * .87, q[1] * 0.0 + q[0], .19)), 1.0, q[1] * .92, .95, [0, 3][s] if q[2] == 2 else 7)
	S.light(X * at(Vector3(.1, 4.2, -3.75)), 1.3, 7.2, 1.25); S.light(X * at(Vector3(.1, 3.6, -3.0)), 3.6, 8.6, .42); S.light(X * at(Vector3(.1, 1.9, -1.9), 0.0, 1.0, Vector3(-64, 0, 0)), 3.0, 5.2, .60); c.lamps.append([X * Vector3(0, .6, 2.2), 4.6, VIOLET, .34, 3.4])
	for s: float in [-1, 1]: _tree(S, c, X * at(Vector3(s * 6.2, .2, -3.4), s * .8 + 1.0, 1.0), L.leaf if s < 0 else L.leaf2, L.leaf2 if s < 0 else L.leaf); S.add("stone", "pier%d" % (0 if s < 0 else 1), X * at(Vector3(s * 4.3, -.05, .6), s * .1, .92), .9)
	_beam(node, X * Vector3(-.6, 0, 2.4), 1.7, 0); S.add("air", "block1", X * at(Vector3(3.9, 9.6, -4.4), .4, 1.0, Vector3(12, 0, -20)), .8); S.add("air", "block5", X * at(Vector3(5.0, 10.9, -4.8), .8, 1.2, Vector3(24, 0, 14)))

## A gear that tore loose rolled through the wall, on through the bushes, and lies where it stopped.
static func _breach(_W: Node3D, S: Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	S.add("stone", "breach", X, 1.0); S.add("copper", "gear3", X * at(Vector3(.9, 1.9, -5.0), .34, .98, Vector3(-17, 0, 22))); S.add("copper", "gear2", X * at(Vector3(-2.7, .30, 1.1), .3, .8, Vector3(-74, 0, 0)))
	_tree(S, c, X * at(Vector3(-6.3, -.1, -2.6), 1.4, 1.1), L.leaf2, L.leaf); _beam(node, X * Vector3(.4, 0, 2.6), 1.9, 2)
	S.add("air", "block2", X * at(Vector3(2.1, 5.9, -1.6), .3, .9, Vector3(20, 0, 12)), .7); S.add("air", "block5", X * at(Vector3(3.2, 7.0, -1.9), .9, 1.0, Vector3(8, 0, 30)))

## The one part that still turns. Water runs along the top and drives a wheel that drives nothing.
static func _mill(W: Node3D, S: Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	S.add("stone", "mill", X * at(Vector3(-1.5, 0, 0)), 1.0); S.add("turn", "gear0", X * at(Vector3(4.75, 3.25, -1.55))); S.add("turn2", "gear1", X * at(Vector3(2.35, .82, -1.55), 0.0, .98)); S.add("stone", "wall0", X * at(Vector3(4.4, -.1, -2.6), .1, .9), .7)
	_fall(W, node, X * at(Vector3(3.05, 5.96, -1.6), PI * .5), 1.0, 7.4, 2.9, L); _fall(W, node, X * at(Vector3(5.4, -.1, .6)), 2.2, 15.0, .8, L); c.dome(X * Vector3(-6.0, -.2, .2), Vector3(1.1, .8, 1.0), L.leaf); c.dome(X * Vector3(-3.4, -.2, .1), Vector3(.8, .55, .7), L.leaf2)
	_tree(S, c, X * at(Vector3(-4.4, -.4, -4.6), 2.0, 1.25), L.leaf, L.leaf2); _beam(node, X * Vector3(-2.6, 0, 2.2), 1.5, 1)

## The foot of a tower. Its upper half has begun to rise, one block after the other.
static func _stump(_W: Node3D, S: Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	S.add("stone", "stump", X * at(Vector3.ZERO, 0.0, 1.08), 1.0); var y := 4.7
	for q: Array in [["block0", .92, .1, 6.0], ["block1", .95, .5, -9.0], ["block2", 1.0, .95, 14.0], ["block5", 1.2, 1.7, -22.0]]: S.add("air", q[0], X * at(Vector3(-.5 + q[2], y, -1.7), S.g.randf_range(-.4, .4), q[1], Vector3(q[3] * .5, 0, q[3])), .9); y += float(q[1]) * 1.7
	S.light(X * at(Vector3(-.4, 4.3, -1.2)), 3.4, 2.6, .5); _tree(S, c, X * at(Vector3(-3.6, -.1, -2.8), .8, 1.0), L.leaf, L.leaf2); c.dome(X * Vector3(2.9, -.2, -.6), Vector3(1.0, .75, .9), L.leaf2); _beam(node, X * Vector3(.2, 0, 2.0), 1.3, 2)

# --- what stands beside it

## Old walls along the back, where nothing else is, and two pillars where a way leaves. Lower toward the sides, and never in front.
static func _walls(S: Pile, main: PackedVector2Array, ways: Array, isles: Array) -> void:
	for a: float in ways:
		var d := Vector2.from_angle(a); if d.y > -.15: continue
		var p := d * (Level.reach(main, a) + .9); var gone := S.g.randi() % 3
		for k in 2: var s: float = [-1, 1][k]; var q := p + d.orthogonal() * s * 3.25; if _free(S, main, [], isles, q, d, .6, .6) and not S.crossed(q.x, q.y, 2.95, a): S.add("stone", "pier%d" % (1 if gone == k else 0), at(Vector3(q.x, -.1, q.y), -(a + PI * .5) * .7, .92), .95); _take(S, q, d, .9, 0); S.add("under", "cliff%d" % (S.g.randi() % 3), at(Vector3(q.x, -.1, q.y) + Vector3(0, 0, 1.0), 0.0, .6))
	for q: Array in _along(main, 2.3, S.g.randf() * 2.0):
		var o: Vector2 = q[1]; if o.y > -.30: continue
		var p: Vector2 = q[0] + o * .92; var i: int = 0 if o.y > -.72 else [1, 3, 2, 0][S.g.randi() % 4]; var big := S.g.randf_range(.86, 1.0); if not _free(S, main, ways, isles, p, o, 2.2, 2.0, 4.0): continue
		_take(S, p, o, 2.3, 2.0); if S.g.randf() < .30: continue
		var X := at(Vector3(p.x, -.08, p.y), atan2(-o.x, -o.y), big); S.add("stone", "wall%d" % i, X, .85); S.add("under", "ledge%d" % (S.g.randi() % 2), X * at(Vector3(0, -.05, .7), 0.0, .92))
		if i == 3: S.add("copper", "gear2", X * at(Vector3(0, 2.05, -.55), 0.0, 1.0, Vector3(0, 0, S.g.randf() * 60)))
		if i == 2: S.add("air", "block5", X * at(Vector3(1.4, 3.3, -1.0), .5, 1.1, Vector3(15, 0, 15)))
		if S.g.randf() < .5: S.add("stone", "block5", X * at(Vector3(S.g.randf_range(-1.6, 1.6), .02, .55), S.g.randf() * 3.0, S.g.randf_range(.8, 1.1)))

## Low stones along the edge, with gaps. In front they stay under the knee.
static func _rim(S: Pile, main: PackedVector2Array, ways: Array) -> void:
	for q: Array in _along(main, 2.05):
		var p: Vector2 = q[0]; var o: Vector2 = q[1]; if S.g.randf() < .22 or ways.any(func(a: float) -> bool: return absf(p.dot(Vector2.from_angle(a).orthogonal())) < 2.9 and p.dot(Vector2.from_angle(a)) > 0): continue
		if o.y < 0 and S.taken.any(func(t: Array) -> bool: return p.distance_to(t[0]) < t[1] + .5): continue
		var z := p + o * S.g.randf_range(.26, .40); S.add("stone", "kerb%d" % ([0, 1, 0, 2][S.g.randi() % 4]), at(Vector3(z.x, S.g.randf_range(-.16, -.05) if o.y > .2 else S.g.randf_range(-.06, .10), z.y), atan2(-o.x, -o.y) + S.g.randf_range(-.07, .07), 1.0, Vector3(S.g.randf_range(-3, 3), 0, S.g.randf_range(-3, 3))))
		if o.y < -.2 and S.g.randf() < .16: S.add("stone", "block2", at(Vector3(z.x, -.05, z.y) + Vector3(o.x, 0, o.y) * .5, S.g.randf_range(-.4, .4), .9), .6)

## The island's own rock: the same cubes, grown together, hanging down all round it.
static func _cliffs(S: Pile, poly: PackedVector2Array, mid: Vector2, s: float) -> void:
	var own := PackedVector2Array(); for v in poly: own.append(v - mid)
	for q: Array in _along(own, 3.7 * s): var p: Vector2 = mid + q[0]; var o: Vector2 = q[1]; S.add("under", "cliff%d" % (S.g.randi() % 3), at(Vector3(p.x, S.g.randf_range(-.42, -.12) * s, p.y) - Vector3(o.x, 0, o.y) * .12, atan2(o.x, o.y) + S.g.randf_range(-.08, .08), s * S.g.randf_range(.94, 1.1)))

## A small island beside the big one: coral grass, a tree or a tall stone, and water falling off it.
static func _small(W: Node3D, S: Pile, c: RefCounted, node: Node3D, q: Array, i: int, L: Dictionary) -> void:
	var m: Vector2 = q[0]; _cliffs(S, W.shape(m, q[1], q[2], q[3]), m, .74); var o := m.normalized(); var s := m + Vector2(o.x * q[1], o.y * q[2]) * .50; var p := Vector3(s.x, 0, s.y) if o.y < .3 else Vector3(m.x - q[1] * .5, 0, m.y - q[2] * .45)
	if S.g.randi() % 3: _tree(S, c, at(p, S.g.randf() * TAU, .86), L.leaf if i % 2 else L.leaf2, L.leaf2 if i % 2 else L.leaf); S.add("stone", "block2", at(p + Vector3(1.3, -.05, .5), .4, .9), .8)
	else: S.add("stone", "block3", at(p, S.g.randf_range(-.3, .3)), 1.0); S.add("stone", "block1", at(p + Vector3(1.35, -.04, .1), .4, .9), .7); S.add("stone", "block5", at(p + Vector3(-1.1, 0, .5), .9)); c.lamps.append([p + Vector3(0, .5, .9), 2.0, VIOLET, .28, 1.8])
	_fall(W, node, at(Vector3(m.x + q[1] * (.30 if i % 2 else -.35), -.03, m.y + q[2] * .90)), 1.4, 13.0, 1.0, L)

## Things in the way of a fight. As wide as they are to walk into, and with a light on them, so you see them at once.
static func _blocks(S: Pile, c: RefCounted, blocks: Array) -> void:
	for b: Array in blocks:
		var p: Vector3 = b[0]; var t := S.g.randf_range(-.5, .5); var X := at(p, t); var k := S.g.randi() % 3
		if b[1] > .8: S.add("stone", ["block1", "block4", "block1"][k], X * at(Vector3.ZERO, 0.0, [1.02, .88, 1.02][k]), 1.15); S.add("stone", "block5", X * at(Vector3(.08 if k != 1 else -.35, 1.44, -.1), .4, 1.0)); S.add("stone", "block5", X * at(Vector3(1.02, -.02, .25), .3, .85))
		else: S.add("stone", "block2", X * at(Vector3.ZERO, 0.0, 1.04), 1.15); S.add("stone", "block5", X * at(Vector3(-.76, -.02, .35), -.3, .75))
		c.lamps.append([p + X.basis * Vector3(0, .6, .85), 2.4, VIOLET, .26, 1.4])

## Lower ground in front and at the sides: ledges with trees on them. Their crowns stay under the edge.
static func _below(S: Pile, c: RefCounted, main: PackedVector2Array, ways: Array, isles: Array, L: Dictionary) -> void:
	var a0 := S.g.randf_range(.1, .5)
	for i in 6:
		var a := -.35 + a0 + i * .62; var d := Vector2.from_angle(a); if ways.any(func(b: float) -> bool: return absf(angle_difference(a, b)) < .26): continue
		var p := d * (Level.reach(main, a) + S.g.randf_range(3.6, 6.0)); if range(1, isles.size()).any(func(k: int) -> bool: return p.distance_to(isles[k][0]) < isles[k][1] + 2.4): continue
		var y := S.g.randf_range(-7.4, -6.3); var X := at(Vector3(p.x, y, p.y), S.g.randf_range(-.3, .3)); S.add("under", "ledge%d" % (i % 2), X * at(Vector3(0, 0, 2.2), 0.0, .95)); S.add("under", "cliff%d" % (i % 3), X * at(Vector3(2.0, -1.2, 1.6), .3, .8))
		if i % 3 != 1: _tree(S, c, X * at(Vector3.ZERO, S.g.randf() * TAU, S.g.randf_range(.92, 1.08)), L.leaf if i % 2 else L.leaf2, L.leaf2 if i % 2 else L.leaf, "under")
		else: S.add("copper", "gear1", X * at(Vector3(0, 1.0, .2), .3, 1.0, Vector3(-24, 0, 10))); S.add("under", "block0", X * at(Vector3(1.6, 0, -.6), .3)); c.dome(X * Vector3(-1.5, -.1, .5), Vector3(1.0, .7, .9), L.leaf2)

## Blocks the storm has already picked up. They hang behind the island and are on their way: up and to the right.
static func _rising(S: Pile, main: PackedVector2Array, ways: Array) -> void:
	var z := -Level.reach(main, -PI * .5); var lean := ways.any(func(a: float) -> bool: return angle_difference(-PI * .5, a) > .05 and angle_difference(-PI * .5, a) < 1.0)
	for i in 9:
		var k := pow(S.g.randf(), .8); var p := Vector3((5.5 if not lean else 10.5) + 10.0 * k + S.g.randf_range(-1.5, 1.5), .6 + 6.4 * k + S.g.randf_range(-1.0, 1.0), z - 3.0 - 4.0 * k + S.g.randf_range(-1.5, 1.5)); var s := S.g.randf_range(.5, 1.0); if S.crossed(p.x, p.z, 3.0): continue
		S.add("air", ["block1", "block2", "block5", "block4"][S.g.randi() % 4], at(p, S.g.randf() * TAU, s, Vector3(S.g.randf_range(-35, 35), 0, S.g.randf_range(-35, 35))), .6 if s > .75 else 0.0)

## Water leaves over the front edge, where it runs straight, through a gap in the stones.
static func _water(W: Node3D, node: Node3D, S: Pile, main: PackedVector2Array, ways: Array, isles: Array, L: Dictionary) -> void:
	var best := -9.0; var spot: Array = []
	for q: Array in _along(main, .9):
		var o: Vector2 = q[1]; var p: Vector2 = q[0]; if o.y < .72 or ways.any(func(a: float) -> bool: return absf(p.dot(Vector2.from_angle(a).orthogonal())) < 3.4 and p.dot(Vector2.from_angle(a)) > 0) or range(1, isles.size()).any(func(k: int) -> bool: return p.distance_to(isles[k][0]) < isles[k][1] + 3.0): continue
		var k := o.y + .04 * absf(p.x) + S.g.randf() * .1; if k > best: best = k; spot = q
	if spot.is_empty(): return
	var p: Vector2 = spot[0] + spot[1] * .25; var turn := atan2(spot[1].x, spot[1].y); _fall(W, node, at(Vector3(p.x, -.06, p.y), turn), 2.1, 15.0, 1.0, L)

## Small green and coral things at the feet of the big ones.
static func _clumps(S: Pile, c: RefCounted, grass: Array, L: Dictionary) -> void:
	for q: Array in S.grown:
		var X: Transform3D = q[0]; var half: float = q[1]
		for i in 5: var z: float = S.g.randf_range(.42, .85); var u: float = -half + 2.0 * half * (i + S.g.randf()) / 5.0; if absf(u) > 2.2: c.dome(X * Vector3(u, -.12, .9 + S.g.randf_range(-.3, .3)), Vector3(z, z * .75, z * .9), L.leaf if S.g.randf() < .6 else L.leaf2)
		for i in 60: var p: Vector3 = X * Vector3(S.g.randf_range(-half, half), -.05, S.g.randf_range(.3, 1.9)); grass.append([p, S.g.randf_range(.6, 1.15), L.blade if S.g.randf() < .55 else L.blade2 if S.g.randf() < .85 else L.plant])

static func _tree(S: Pile, c: RefCounted, t: Transform3D, one: Color, two: Color, skin_ := "stone") -> void:
	if skin_ == "stone" and S.crossed(t.origin.x, t.origin.z, 3.5): return
	S.add(skin_, "trunk%d" % (S.g.randi() % 2), t); var s := t.basis.get_scale().x
	for b: Array in [[Vector3(2.35, 4.15, .15), Vector3(2.15, 1.45, 1.8), 0.0], [Vector3(-1.30, 3.45, .35), Vector3(1.55, 1.15, 1.4), .10], [Vector3(.65, 4.95, -.35), Vector3(1.65, 1.20, 1.5), 1.0]]: c.dome(t * (b[0] as Vector3), (b[1] as Vector3) * s, one.lerp(two, .7 * float(b[2])), -.10)

## Water that falls. The same few materials for all of it.
static func _fall(W: Node3D, node: Node3D, X: Transform3D, wide: float, deep: float, out: float, L: Dictionary) -> void:
	var key := "%.1f %.1f" % [wide, deep]
	if not _falls.has(key):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 12; var rows: Array = []; for i in n + 1: var k := float(i) / n; rows.append(Vector3(0, .02 - deep * pow(k, 1.7), out * (1.0 - pow(1.0 - k, 2.2))))
		for i in n: for v: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]: var k: float = float(v[0]) / n; st.set_uv(Vector2(v[1], k)); st.set_normal(Vector3.BACK); st.add_vertex(rows[v[0]] + Vector3((v[1] - .5) * wide * (1.0 + k * .16), 0, .10 * sin(v[1] * PI)))
		var f := ShaderMaterial.new(); f.shader = FALL; f.set_shader_parameter("haze", L.haze); f.set_shader_parameter("long_", deep); f.set_shader_parameter("wide", wide); _falls[key] = [st.commit(), f]; W.fluids.append(f)
	var m := MeshInstance3D.new(); m.mesh = _falls[key][0]; m.material_override = _falls[key][1]; m.transform = X; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(m)

## A beam of the low sun, standing in the air.
static func _beam(node: Node3D, o: Vector3, wide: float, i: int) -> void:
	if _beams.is_empty(): for k in 3: var m := ShaderMaterial.new(); m.shader = SHAFT; m.set_shader_parameter("much", [.26, .22, .20][k]); m.set_shader_parameter("seed", 3.7 * k); m.render_priority = 3; _beams.append(m)
	var up := Basis.from_euler(SUN * PI / 180.0).z; var x := up.cross(Vector3(0, .5, .866)).normalized() * wide; var top := up * 17.0; var bs := SurfaceTool.new(); bs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Array in [[top - x * .7, 0, 0], [top + x * .7, 1, 0], [x, 1, 1], [top - x * .7, 0, 0], [x, 1, 1], [-x, 0, 1]]: bs.set_uv(Vector2(v[1], v[2])); bs.add_vertex(v[0])
	var b := MeshInstance3D.new(); b.mesh = bs.commit(); b.material_override = _beams[i]; b.position = o; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(b)

# --- the rest of the place

## A stepping stone: the same number as in level.gd.
static func stone(c: RefCounted, node: Node3D, i: int, q: Array, L: Dictionary) -> void:
	var S := Pile.new(); S.g.seed = 40 + i; S.add("under", "isle%d" % i, at(Vector3(0, -.03, 0)))
	var poly := PackedVector2Array(); for j in 8: var b := TAU * (j + .5) / 8 + float(q[2]) * .3; poly.append(Vector2(cos(b) * q[0], sin(b) * q[1]))
	for k in (2 if i < 5 else 5):
		var a := S.g.randf_range(2.6, 6.8) if k % 2 else S.g.randf_range(-2.9, -.3)
		var p := Vector2.from_angle(a) * (Level.reach(poly, a) + .12); S.add("stone", "block5" if k else "kerb1", at(Vector3(p.x, -.22 if p.y > 0 else -.06, p.y), S.g.randf() * 3.0, S.g.randf_range(.5, .8)))
	if i >= 5: var p := Vector3(-q[0] * .60, 0, -q[1] * .72); S.add("stone", "block3" if i == 6 else "block1", at(p, .3, .9), 1.0); S.add("stone", "block5", at(p + Vector3(.95, -.03, .15), -.2)); c.dome(p + Vector3(-.7, -.1, .5), Vector3(.6, .5, .55), L.leaf); c.lamps.append([p + Vector3(.2, .6, .8), 2.0, VIOLET, .26, 1.4])
	_pour(node, S, L)

## Far away: more of the machine, paler and bluer with every step. Gives [node, how deep it stands] for World to keep around you.
static func far(depth: int, i: int, L: Dictionary) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = part("far%d" % (i % 4)); n.material_override = skin("far%d" % depth, L); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.lod_bias = .5; return n
