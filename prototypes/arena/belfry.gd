extends RefCounted
## Where Vesper waits. Its own pieces are models/bells.glb (made by models/make/bells.py), the rock is models/land.glb, the arches are those of the Crimson Ruins (models/ruins.glb).
## The story: people hung a bell of glass here, to catch the storm in it. They built a tower round it, and a house beside it to watch the sky from, and hung small bells everywhere, to say when it comes.
## Then the storm was in the bell, and the bell got up and left. The hole in the wall has exactly its shape. The rope still swings, the lanterns still burn, and what it used to ring with lies on the steps.
## The floor is wet, so all of that is there twice: the lanterns, the evening sky, the tower, and Vesper itself.

const Lay := preload("res://lay.gd"); const Isle := preload("res://isle.gd"); const Level := preload("res://level.gd"); const Ruins := preload("res://ruins.gd"); const Yard := preload("res://yard.gd")
const SUN := Vector3(-30, 58, 0); const SUN2 := Vector3(-12, -126, 0); const SUN2_K := 1.10; const SUN2_C := Color(.12, .46, 1.0)
const FLOOR := 5   # which floor of ground.gdshader
const FLAG := preload("res://flag.gdshader")
const SIGNS := {}
const SKY := Color("52a6f7"); const LAMP := Color(1.0, .70, .36)
const TOWER := Vector3(0, -.06, -17.7)   # where the bell hung. The floor knows it too, because it mirrors it

static func me() -> GDScript: return load("res://belfry.gd")
static func part(what: String) -> Mesh: return Lay.part(["bells", "ruins", "land", "relic"], what)
static func skin(what: String, L: Dictionary) -> ShaderMaterial:
	var stone := {"stone": Color("8478a4"), "pale": Color("d2bcc6"), "deep": Color("231a46"), "moss": Color("2f5a58"), "moss2": Color("6f9f62"), "metal": Color("8a5636"), "bark": Color("5a3440"), "rim": Color("ffb8a8"), "fresh": Color("ecd6cc"), "grown": -.44, "drop": 2.4, "foot": 15.0}
	return Lay.skin(me(), what, L, stone, {"under": {"stone": Color("5c4a8c"), "pale": Color("8f7cc0"), "deep": Color("1f1544"), "grown": -.24, "scale": .13, "carved": .5, "drop": 1.6, "foot": 12.5}, "air": {"bob": .20, "rim_k": .5, "ground": 0.0, "grown": -.50}, "rim": {"stone": Color("a894ac"), "pale": Color("eed6cc"), "grown": -.58, "ground": .30}, "iron": {"grown": -.60, "ground": .25, "rim_k": .5, "rim": Color("ffd9a0")}, "turn": {"grown": -.70, "ground": 0.0, "metal": Color("c08448"), "spin": .42, "rim_k": .6}, "turn2": {"grown": -.70, "ground": 0.0, "metal": Color("a86a3c"), "spin": -.65, "rim_k": .6}})
static func breathe(focus: Vector3) -> void: Lay.breathe(me(), focus)
## What moves and shines stands in the wet floor as well: Vesper first, then its mines.
static func mirror(node: Node3D, who: Node3D) -> void:
	var at := PackedVector4Array(); at.resize(8)
	if is_instance_valid(who) and who.visible and who.kind == "vesper":
		var p: Vector3 = who.position - node.position; at[0] = Vector4(p.x, p.y + who.rig.high + 1.4, p.z, who.shown); var i := 1
		for m: Node3D in who.alive_stones(): if i < 8: var q: Vector3 = m.center() - node.position; at[i] = Vector4(q.x, q.y, q.z, 1.0); i += 1
	Lay.ground(node, "glints", at)

static func jobs(W: Node3D, c: RefCounted, node: Node3D, P: Dictionary, L: Dictionary, main: PackedVector2Array, grass: Array, _seed: int) -> Array:
	var S := Lay.Pile.new(me()); S.g.seed = 47; S.main = main; S.ways = P.get("ways", [PI * .5]); S.great = "belfry"; var lamps: Array = []; var todo: Array = []
	todo.append(_tower.bind(S, c, node, L)); todo.append(_watch.bind(S, c, L)); todo.append(_masts.bind(S, c, node, main, lamps)); todo.append(_rail.bind(S, main)); todo.append(Lay.cliffs.bind(S, main, Vector2.ZERO, 1.05))
	todo.append(_beside.bind(W, S, c, node, main, L)); todo.append(_below.bind(S, c, main, L)); todo.append(_rising.bind(S)); todo.append(Lay.overflow.bind(W, node, S, main, S.ways, P.isles, L)); todo.append(Lay.clumps.bind(S, c, grass, L))
	todo.append(func() -> void: var at := PackedVector3Array(); for i in 6: at.append(lamps[i] if i < lamps.size() else Vector3(0, -99, 0)); Lay.ground(node, "lamps", at))
	todo.append(Lay.pour.bind(node, S, L)); return todo

static func edge(main: PackedVector2Array, a: float, out: float) -> Vector3: var p := Vector2.from_angle(a) * (Level.reach(main, a) + out); return Vector3(p.x, 0, p.y)
static func gems(c: RefCounted, p: Vector3, size: float, n := 6) -> void: c.cluster(p, size, SKY, n, .30)
static func ring(S: Lay.Pile, X: Transform3D, how := "iron") -> void: S.add(how, "bell", X * Transform3D(Basis().scaled(Vector3.ONE * .25), Vector3.ZERO))
## Small bells on a rope from here to there.
static func rope(S: Lay.Pile, c: RefCounted, a: Vector3, b: Vector3, sag: float, n: int) -> void:
	Yard.rope(c, a, b, sag, .035); for i in n: var u := (i + 1.0) / (n + 1.0); ring(S, Lay.at(a.lerp(b, u) - Vector3(0, 4.0 * sag * u * (1.0 - u) + .02, 0), i * 1.3, .80 + .22 * sin(i * 2.1), Vector3(8.0 * sin(i * 1.7), 0, 10.0 * cos(i * 2.3))))

# --- the tower it hung in

static func _tower(S: Lay.Pile, c: RefCounted, node: Node3D, L: Dictionary) -> void:
	var X := Lay.at(TOWER); S.great_at = X.origin; S.add("stone", "belfry", X); Lay.take(S, Vector2(0, -15.4), Vector2(0, -1), 6.2, 5.0); S.grown.append([X * Lay.at(Vector3(0, 0, 1.5)), 5.8])
	for i in 3: S.add("under", "ledge%d" % (i % 2), X * Lay.at(Vector3((i - 1) * 4.6, -.10, 2.0), 0.0, 1.05))
	S.add("iron", "clapper", X * Lay.at(Vector3(2.75, .66, 2.15), .42, 1.15, Vector3(0, 0, -7)))
	for q: Array in [[Vector3(-5.72, 7.7, .42), 6.4, .4], [Vector3(-2.95, 7.7, .02), 2.6, -.3]]:   # what is left of the ropes
		var top: Vector3 = X * (q[0] as Vector3); var len_: float = q[1]; c.pipe([top, top + Vector3(q[2] * .1, -len_ * .4, .1), top + Vector3(q[2] * .5, -len_ * .8, .22), top + Vector3(q[2], -len_, .35)], [.07, .07, .07, .06], Yard.ROPE, 5); c.dome(top + Vector3(q[2], -len_ - .16, .36), Vector3(.15, .30, .15), Yard.ROPE)
	c.lamps.append([X * Vector3(-2.1, 3.0, -.2), 0.0, LAMP, .30, 2.6]); c.lamps.append([X * Vector3(0, .4, 4.2), 5.6, Color(1.0, .62, .46), .15, 2.6]); Lay.beam(S, node, X * Vector3(1.0, .5, 2.4), 2.2, 0); Lay.beam(S, node, X * Vector3(-2.2, .5, 3.0), 1.3, 2)
	for q: Array in [[Vector3(-4.6, .55, 1.6), 1.25], [Vector3(5.5, .2, 1.9), 1.0]]: gems(c, X * (q[0] as Vector3), q[1])

## Where they watched the sky. The violet stone in the middle still turns with its rings.
static func _watch(S: Lay.Pile, c: RefCounted, L: Dictionary) -> void:
	var X := Lay.at(Vector3(-15.2, -.12, -11.6), .32, 1.0); S.add("stone", "dome", X); Lay.take(S, Vector2(-14.4, -11.6), Vector2(-.7, -.7), 3.4, 3.0); S.grown.append([X, 3.6]); for i in 2: S.add("under", "ledge%d" % i, X * Lay.at(Vector3((i - .5) * 4.0, -.12, .6), 0.0, 1.0))
	var mid := X * Vector3(0, 5.55, -3.0); S.add("turn", "hoop", Transform3D(Basis(Vector3.UP, .5) * Basis(Vector3.RIGHT, 1.05), mid)); S.add("turn2", "hoop", Transform3D((Basis(Vector3.UP, -.6) * Basis(Vector3.RIGHT, .45)).scaled(Vector3.ONE * .80), mid))
	c.turned(mid, [[0, -1.0, L.gem.darkened(.25), .35], [.66, -.05, L.gem, .50], [0, 1.05, L.gem.lightened(.4), .65]], 6, .3); c.lamps.append([mid, 0.0, L.gem, .50, 3.6]); c.lamps.append([X * Vector3(0, 1.6, -2.6), 0.0, LAMP, .34, 2.4]); gems(c, X * Vector3(3.2, .0, .5), 1.2)

## Posts with a banner on one side and a lantern on the other. What the lanterns are, the wet floor has to know.
static func _masts(S: Lay.Pile, c: RefCounted, node: Node3D, main: PackedVector2Array, lamps: Array) -> void:
	var last := Vector3.ZERO
	for q: Array in [[193.0, 1.0], [160.0, 1.0], [-14.0, -1.0], [20.0, -1.0], [-52.0, -1.0]]:
		var a := deg_to_rad(q[0]); var side: float = q[1]; var p := edge(main, a, 1.75); var X := Lay.at(Vector3(p.x, -.10, p.z), S.g.randf_range(-.12, .12), 1.0, Vector3(0, 0, S.g.randf_range(-1.5, 1.5))); S.add("rim", "mast", X); S.add("under", "ledge%d" % (S.g.randi() % 2), Lay.at(Vector3(p.x, -.16, p.z + .9), 0.0, .62)); Lay.take(S, Vector2(p.x, p.z), Vector2.from_angle(a), 1.1, .6)
		var at := X * Vector3(side * 1.45 + .12, 4.80, 0); c.pipe([at, at + Vector3(0, -.42, 0)], [.03, .03], Color("5a3440"), 4); Yard.lantern(c, at + Vector3(0, -.98, 0), 1.5, 4.8); lamps.append(at + Vector3(0, -.98, 0))
		banner(node, X * Vector3(-side * 1.02 + .12, 4.80, .12)); ring(S, X * Lay.at(Vector3(side * .62 + .1, 4.76, 0), .4, .95))
		var top := X * Vector3(0, 5.4, 0); if q[0] == 160.0 or q[0] == 20.0: rope(S, c, last + Vector3(0, .1, .1), top + Vector3(0, .1, -.1), .9, 5)
		if q[0] == 193.0: rope(S, c, top, Vector3(-13.4, 4.5, -11.6), .7, 3)
		if q[0] == -52.0: rope(S, c, top, TOWER + Vector3(4.6, 7.7, .4), .9, 4)
		last = top

## Coral cloth with the sign of the storm cloud and the bell's tongue under it: hangs straight down and stirs a little.
static func banner(node: Node3D, p: Vector3) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 12; var long := 3.1; var w := .66
	for i in n: for j in 4: for v: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
		var k := float(v[0]) / n; var u: float = v[1] / 4.0; var tail: float = .62 * absf(u - .5) * 2.0 * smoothstep(.70, 1.0, k); st.set_uv(Vector2(u, k)); st.set_normal(Vector3.BACK); st.add_vertex(Vector3((u - .5) * 2.0 * w, -k * (long - .55) - tail * .9, 0))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var c := ShaderMaterial.new(); c.shader = FLAG; c.set_shader_parameter("phase", p.x * .7); m.material_override = c; m.position = p; node.add_child(m)

## The low wall all round. In front it is only a kerb, so it never hides anyone.
static func _rail(S: Lay.Pile, main: PackedVector2Array) -> void:
	var n := 34; var k := 0
	for q: Array in Lay.along(main, 102.6 / n):
		var p: Vector2 = q[0]; var o: Vector2 = q[1]; k += 1; if S.ways.any(func(a: float) -> bool: return absf(p.dot(Vector2.from_angle(a).orthogonal())) < 2.8 and p.dot(Vector2.from_angle(a)) > 0): continue
		var z := p + o * .62; var turn := atan2(o.x, o.y); if absf(p.x) < 5.4 and p.y < -8.0: continue
		if p.y > 4.0: S.add("rim", "kerb%d" % (k % 2), Lay.at(Vector3(z.x, -.10 if p.y < 8.0 else -.16, z.y), turn, 1.0, Vector3(S.g.randf_range(-2, 2), 0, S.g.randf_range(-2, 2))))
		else: S.add("rim", "rail%d" % (1 if k % 5 == 3 else 0), Lay.at(Vector3(z.x, -.06, z.y), turn, 1.0, Vector3(S.g.randf_range(-1.5, 1.5), 0, S.g.randf_range(-1.5, 1.5))))

static func _beside(W: Node3D, S: Lay.Pile, c: RefCounted, node: Node3D, main: PackedVector2Array, L: Dictionary) -> void:
	var X := Lay.at(Vector3(13.4, -.14, -13.2), -.52, .82); S.add("stone", "hall", X); for q: Array in [[Vector3(-4.6, 5.5, -.7), .8, 1.3], [Vector3(-1.6, 5.4, -.7), .5, 1.0], [Vector3(1.7, 5.5, -.7), .7, 1.5]]: c.leaves(X * (q[0] as Vector3), q[1], q[2], L.leaf, 7)
	for i in 2: S.add("under", "ledge%d" % i, X * Lay.at(Vector3((i - .5) * 5.4, -.10, .7), 0.0, 1.05))   # arches, and water still runs along the top of them
	Lay.fall(W, node, X * Lay.at(Vector3(3.35, 5.80, -1.70), PI * .5), .95, 7.6, 1.5, L); for i in 3: ring(S, X * Lay.at(Vector3(-3.17 + 3.17 * i, 4.02, -1.7), .3 * i, 1.5))
	Lay.fall(W, node, Lay.at(Vector3(-9.0, -.3, -13.6), .2), 1.4, 14.0, 1.0, L)
	for q: Array in [[-26.0, .9, 1.4], [205.0, .9, 1.3], [4.0, .9, 1.2], [174.0, .9, 1.3], [40.0, 1.0, 1.2], [140.0, 1.0, 1.3], [66.0, 1.0, .9], [115.0, 1.0, .9]]: var p := edge(main, deg_to_rad(q[0]), float(q[1]) + .5); gems(c, p + Vector3(0, .0 if p.z < 5 else -.45, 0), q[2])

static func _below(S: Lay.Pile, c: RefCounted, main: PackedVector2Array, L: Dictionary) -> void:
	for q: Array in [[.18, 4.6, 1], [.74, 5.0, 2], [1.32, 5.2, 0], [1.96, 5.0, 1], [2.50, 4.8, 2], [3.00, 4.8, 0]]:
		var a: float = q[0]; var p := Vector2.from_angle(a) * (Level.reach(main, a) + float(q[1])); var X := Lay.at(Vector3(p.x, S.g.randf_range(-7.4, -6.3), p.y), S.g.randf_range(-.3, .3)); S.add("under", "ledge%d" % (S.g.randi() % 2), X * Lay.at(Vector3(0, 0, 2.2), 0.0, .95)); S.add("under", "cliff%d" % (S.g.randi() % 3), X * Lay.at(Vector3(2.0, -1.2, 1.6), .3, .8)); c.dome(X * Vector3(-1.9, -.1, 1.0), Vector3(1.0, .7, .9), L.leaf)
		if q[2] == 1: Lay.tree(S, c, X * Lay.at(Vector3.ZERO, S.g.randf() * TAU, .95), L.leaf, L.leaf2, "under")
		elif q[2] == 2: S.add("under", "rail1", X * Lay.at(Vector3(-.4, .1, .6), .4, 1.0, Vector3(0, 0, 7))); ring(S, X * Lay.at(Vector3(1.6, .85, 1.0), .4, 2.0, Vector3(0, 0, 74)), "under")   # one of them has fallen a long way

static func _rising(S: Lay.Pile) -> void:
	for i in 10:
		var k := (i + S.g.randf()) / 10.0; var p := Vector3(6.5 + 14.0 * k + S.g.randf_range(-1.6, 1.6), 3.2 + 10.0 * k * k + S.g.randf_range(-1.0, 1.0), -20.5 - 6.0 * k + S.g.randf_range(-1.5, 1.5)); S.add("air", ["stone0", "stone1", "stone3", "stone2", "kerb1"][S.g.randi() % 5], Lay.at(p, S.g.randf() * TAU, S.g.randf_range(.8, 1.4), Vector3(S.g.randf_range(-35, 35), 0, S.g.randf_range(-35, 35))))

# --- the rest of the place

static func stone(c: RefCounted, node: Node3D, i: int, q: Array, L: Dictionary) -> void: Ruins.stone(c, node, i, q, L)
static func far(W: Node3D, depth: int, i: int, L: Dictionary) -> Array:
	match i % 5:
		0: return [Lay.distant(W, me(), depth, [["far_bell", Lay.at(Vector3.ZERO)]], [[Vector3(1.4, -.4, 3.0), 1.1, 13.0]], L), 0.0]
		1: return [Lay.distant(W, me(), depth, [["isle7", Lay.at(Vector3.ZERO, 0.0, 1.15)], ["cliff1", Lay.at(Vector3(0, -2.0, 2.0))], ["hall", Lay.at(Vector3(-.4, -.1, -.6), 0.0, .72)]], [[Vector3(1.2, -.2, 3.9), 1.2, 13.0]], L), 0.6]
		2: return [Lay.distant(W, me(), depth, [["far_bell", Lay.at(Vector3(-1.5, 0, 0), .5, 1.1)], ["far_bell", Lay.at(Vector3(4.2, -2.8, 1.4), -.3, .75)]], [], L), 0.6]
		3: return [Lay.distant(W, me(), depth, [["isle6", Lay.at(Vector3.ZERO, 0.0, 1.1)], ["cliff0", Lay.at(Vector3(.3, -2.0, 2.4))], ["dome", Lay.at(Vector3(0, -.1, 2.2), .3, .95)]], [[Vector3(-1.4, -.2, 4.0), 1.1, 13.0]], L), 0.0]
		_: return [Lay.distant(W, me(), depth, [["spire1", Lay.at(Vector3(0, -13.0, 0), .5, 1.6, Vector3(0, 0, -8))], ["rock2", Lay.at(Vector3(3.6, -3.0, .5), .4, 1.6, Vector3(10, 0, -8))]], [], L), 0.0]
