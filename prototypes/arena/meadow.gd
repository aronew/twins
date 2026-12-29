extends RefCounted
## Amber Meadow: a high field with a stream. Its own pieces are models/meadow.glb (made by models/make/meadow.py), its rock models/land.glb, and a few stones come from models/relic.glb.
## The story: somebody kept watch here, and never stopped. A tree has grown up through the watchtower, carried its roof away and holds what is left of the walls together. The lantern still hangs from it, and it is lit.
## Whoever lights it has put lanterns along the ways as well. The path ends at the hollow stump of an even older tree; there is a door in it, and light behind the door.

const Lay := preload("res://lay.gd"); const Level := preload("res://level.gd")
const SUN := Vector3(-38, -56, 0); const SUN2 := Vector3(-12, 128, 0); const SUN2_K := 1.05; const SUN2_C := Color(.16, .50, 1.0)
const FLOOR := 10   # which floor of ground.gdshader
const SIGNS := {}
## The great things: how wide to each side, how deep, how high, and how far out it may stand (the spring only where the stream begins).
const GREAT := {"tower": [3.8, 4.6, 9.4], "hollow": [5.3, 7.0, 6.6], "spring": [5.0, 5.0, 5.5, 0.0], "watch": [2.5, 4.2, 7.2]}
const GLOW := Color(1.0, .74, .36)   # the lanterns

static func me() -> GDScript: return load("res://meadow.gd")
static func part(what: String) -> Mesh: return Lay.part(["meadow", "land", "relic"], what)
static func skin(what: String, L: Dictionary) -> ShaderMaterial:
	var stone := {"stone": Color("8d7aa4"), "pale": Color("dccbc6"), "deep": Color("33265c"), "moss": Color("66621f"), "moss2": Color("d0a52c"), "metal": Color("5a4a5c"), "bark": Color("6a4456"), "rim": Color("ffe0a2"), "fresh": Color("ecdccc"), "grown": -.16, "drop": 2.4, "foot": 15.0}
	return Lay.skin(me(), what, L, stone, {"under": {"stone": Color("6e5a92"), "pale": Color("ab98bc"), "deep": Color("2b2154"), "grown": -.10, "scale": .13, "carved": .5, "drop": 1.6, "foot": 12.5}, "air": {"bob": .20, "rim_k": .5, "ground": 0.0, "grown": -.20}, "cap": {"moss": Color("a8244e"), "moss2": Color("e8486c"), "stone": Color("e6cdb8"), "pale": Color("fff0dc"), "metal": Color("e2cdb4"), "grown": .10, "ground": .3}})
static func breathe(focus: Vector3) -> void: Lay.breathe(me(), focus)

## Everything about one island, as small jobs. main: the edge of its floor.
static func jobs(W: Node3D, c: RefCounted, node: Node3D, P: Dictionary, L: Dictionary, main: PackedVector2Array, grass: Array, seed_: int) -> Array:
	var S := Lay.Pile.new(me()); S.g.seed = seed_ * 7 + 5; var ways: Array = P.get("ways", [.785, 2.356, -.785, -2.356]); S.main = main; S.ways = ways; var kind: String = P.get("kind", "fight"); var todo: Array = []
	var which: String = "tower" if kind == "start" else "hollow" if kind == "gate" else ["spring", "tower"][seed_ % 2]
	todo.append(_great.bind(W, S, c, node, P.isles, which, L, grass)); todo.append(_walls.bind(S, c, main, ways, P.isles)); todo.append(_rim.bind(S, main, ways)); todo.append(Lay.cliffs.bind(S, main, Vector2.ZERO, 1.0))
	for i in range(1, P.isles.size()): var q: Array = P.isles[i]; todo.append(_small.bind(W, S, c, node, q, i, L))
	todo.append(_blocks.bind(S, c, P.blocks)); todo.append(_below.bind(S, c, main, ways, P.isles, L)); todo.append(_adrift.bind(S, main, ways))
	todo.append(func() -> void: W._tufts(c, main, Vector2.ZERO, grass, L, false, []); Lay.clumps(S, c, grass, L))
	todo.append(Lay.pour.bind(node, S, L)); return todo

# --- the great thing behind the fight, and the water

static func _great(W: Node3D, S: Lay.Pile, c: RefCounted, node: Node3D, isles: Array, which: String, L: Dictionary, grass: Array) -> void:
	var q := Lay.spot(S, isles, which, "watch", GREAT, .28); var from := Vector2.INF
	if q.size():
		match q[0]:
			"tower": _tower(S, c, node, q[1], L)
			"hollow": _hollow(S, c, node, q[1], L)
			"spring": _spring(W, S, c, node, q[1], 1.0, L); from = Vector2(q[1].origin.x, q[1].origin.z)
			_: _watch(S, c, node, q[1], L)
	_stream(W, S, c, node, isles, from, L, grass)

## The watchtower and the tree that lives in it now. From one of its branches hangs the lantern.
static func _tower(S: Lay.Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	X = X * Transform3D(Basis.from_scale(Vector3.ONE * .82), Vector3.ZERO); S.add("stone", "tower", X)
	for b: Array in [[Vector3(-3.9, 8.5, -1.9), Vector3(2.7, 1.7, 2.2), 0.0], [Vector3(4.6, 9.4, -2.3), Vector3(2.7, 1.7, 2.2), 1.0], [Vector3(.3, 11.2, -4.2), Vector3(3.5, 2.1, 2.7), .1], [Vector3(2.3, 10.5, -.7), Vector3(2.5, 1.5, 2.0), 0.0], [Vector3(4.1, 5.4, -1.6), Vector3(1.6, 1.05, 1.4), .8], [Vector3(-1.5, 9.9, -2.6), Vector3(2.4, 1.5, 2.0), .35], [Vector3(-3.7, 6.7, -1.9), Vector3(1.7, 1.05, 1.4), .9]]: c.dome(X * (b[0] as Vector3), (b[1] as Vector3) * .86, L.leaf.lerp(L.leaf2, .75 * float(b[2])), -.10)
	_lamp(S, c, X * Lay.at(Vector3(3.62, 4.60, -1.75), .3, 1.3), 2.2); c.lamps.append([X * Vector3(-.2, 1.2, -1.4), 0.0, GLOW, .50, 3.0]); c.lamps.append([X * Vector3(-.2, .4, 1.5), 3.4, GLOW, .22, 2.4])
	for q: Array in [["dry1", Vector3(4.6, -.05, .2), -.25], ["log", Vector3(-4.2, -.05, .3), .35]]: var e: Vector3 = X * (q[1] as Vector3); if not S.crossed(e.x, e.z, 4.2): S.add("stone", q[0], X * Lay.at(q[1], q[2]))
	Lay.beam(S, node, X * Vector3(1.2, 0, 2.2), 1.7, 0)
	var t := X * Vector3(2.9, 0, .75); if not S.crossed(t.x, t.z, 2.6): S.add("cap", "cap0", X * Lay.at(Vector3(2.9, -.02, .75), .4, .8))

## The oldest tree of all, or what is left of it. Somebody has cut a door, and somebody is in.
static func _hollow(S: Lay.Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	S.add("stone", "hollow", X); c.lamps.append([X * Vector3(0, 1.9, -2.6), 0.0, GLOW, .85, 4.2]); c.lamps.append([X * Vector3(0, .4, 2.0), 4.6, GLOW, .26, 2.6]); for s: float in [-1, 1]: S.add("stone", "stool1", X * Lay.at(Vector3(s * 2.05, -.05, .85), s, .8)); _lamp(S, c, X * Lay.at(Vector3(s * 2.05, 1.48, .85), .4 * s, .85), 0.0)
	_oak(S, c, X * Lay.at(Vector3(-6.0, -.1, -4.3), .6, 1.1), L.leaf, L.leaf2); _oak(S, c, X * Lay.at(Vector3(6.2, -.1, -4.6), 2.2, 1.15), L.leaf2, L.leaf); S.add("cap", "cap1", X * Lay.at(Vector3(3.5, -.02, .5), .2, 1.1)); S.add("cap", "cap0", X * Lay.at(Vector3(-3.7, -.02, .35), 1.2, 1.0))
	c.dome(X * Vector3(1.2, 5.1, -5.6), Vector3(1.5, .7, 1.0), L.leaf); c.dome(X * Vector3(-1.7, 5.6, -5.0), Vector3(1.2, .6, .9), L.leaf2); Lay.beam(S, node, X * Vector3(-.4, 0, 2.6), 2.0, 1)

## Where the stream comes out of the hill, between rocks as big as carts. s: how big.
static func _spring(W: Node3D, S: Lay.Pile, c: RefCounted, node: Node3D, X: Transform3D, s: float, L: Dictionary) -> void:
	var Y := X * Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO); S.add("stone", "spring", Y); Lay.fall(W, node, Y * Lay.at(Vector3(.15, 4.52, -3.25)), 1.15, 4.5, 1.9, L, 1.0); Lay.fall(W, node, Y * Lay.at(Vector3(.12, .10, -1.75)), 2.0, .16, 3.4, L)
	if s > .9:
		_oak(S, c, Y * Lay.at(Vector3(-3.6, 1.5, -3.6), .9, 1.0), L.leaf, L.leaf2); _oak(S, c, Y * Lay.at(Vector3(4.3, .6, -3.9), 2.7, .95), L.leaf2, L.leaf); Lay.beam(S, node, Y * Vector3(-.6, 0, 1.6), 1.8, 1); S.add("cap", "cap1", Y * Lay.at(Vector3(-2.55, 0, .3), .5, .9))
	c.dome(Y * Vector3(-1.9, 4.35, -3.9), Vector3(1.3, .7, 1.0) * s, L.leaf); c.dome(Y * Vector3(2.6, 2.35, -2.3), Vector3(.9, .5, .8) * s, L.leaf2); c.lamps.append([Y * Vector3(.1, .5, -.6), 0.0, Color(.55, .95, 1.0), .30 * s, 2.6 * s])

## A small lookout, half of it gone. It has a lantern as well.
static func _watch(S: Lay.Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	S.add("stone", "watch", X); _lamp(S, c, X * Lay.at(Vector3(-1.5, 5.45, -.45), .3, 1.1), 2.0); c.lamps.append([X * Vector3(-.1, 1.0, -.9), 0.0, GLOW, .42, 2.2]); _oak(S, c, X * Lay.at(Vector3(-3.5, -.1, -3.0), .8, 1.0), L.leaf, L.leaf2)
	c.dome(X * Vector3(-.9, 6.1, -2.6), Vector3(1.0, .6, .9), L.leaf); S.add("cap", "cap1", X * Lay.at(Vector3(1.9, -.02, .5), .3, .9)); Lay.beam(S, node, X * Vector3(.3, 0, 2.0), 1.3, 2)

## The stream: out of the rocks at the back, once across the field on one side of it, and over the front edge. from: where the big spring is, if there is one.
static func _stream(W: Node3D, S: Lay.Pile, c: RefCounted, node: Node3D, isles: Array, from: Vector2, L: Dictionary, grass: Array) -> void:
	var best := 1e9; var B := Vector4(99, 0, 1, 1.2); var swing := 0.0; var ends: Array = []
	for i in 60:
		var side: float = -1 if i % 2 else 1; var lean := S.g.randf_range(-.22, .22); var amp := S.g.randf_range(.8, 1.7); var sw := S.g.randf() * TAU; var x0 := side * S.g.randf_range(.30, .62) * Level.reach(S.main, 0.0 if side > 0 else PI)
		if from != Vector2.INF: x0 = from.x - lean * from.y - amp * sin(from.y * .30 + sw)
		var at := func(z: float) -> Vector2: return Vector2(x0 + lean * z + amp * sin(z * .30 + sw), z)
		if not Geometry2D.is_point_in_polygon(at.call(0.0), S.main): continue
		var two: Array = []
		for d: float in [1, -1]:
			var z := 0.0
			while absf(z) < 40 and Geometry2D.is_point_in_polygon(at.call(z), S.main): z += d * .15
			two.append(at.call(z))
		var f: Vector2 = two[0]; var b: Vector2 = two[1]; if S.ways.any(func(a: float) -> bool: return absf(f.dot(Vector2.from_angle(a).orthogonal())) < 3.6 and f.dot(Vector2.from_angle(a)) > 0) or range(1, isles.size()).any(func(k: int) -> bool: return f.distance_to(isles[k][0]) < isles[k][1] + 2.6): continue
		var cost := absf(f.x) * .03 + (2.0 if absf((at.call(0.0) as Vector2).x) < 3.0 else 0.0) + (3.0 if f.y < 4.0 else 0.0); if from == Vector2.INF and not Lay.room(S, S.main, S.ways, isles, b + b.normalized() * .5, b.normalized(), 2.7, 2.4, 3.3): cost += 5.0
		if cost < best: best = cost; B = Vector4(x0, lean, amp, 1.15); swing = sw; ends = two; S.brook = at
	Lay.ground(node, "brook", B); Lay.ground(node, "swing", swing); if ends.is_empty(): return
	var f: Vector2 = ends[0]; var b: Vector2 = ends[1]; var near := 1e9; var o := Vector2.DOWN; for q: Array in Lay.along(S.main, .5): if f.distance_to(q[0]) < near: near = f.distance_to(q[0]); o = q[1]
	Lay.fall(W, node, Lay.at(Vector3(f.x, -.05, f.y) + Vector3(o.x, 0, o.y) * .22, atan2(o.x, o.y)), 2.3, 15.0, 1.0, L); S.taken.append([f, 1.5]); c.lamps.append([Vector3(f.x, .1, f.y), 0.0, Color(.55, .95, 1.0), .16, 2.0])
	if from == Vector2.INF:
		var n := b.normalized(); var p := b + n * .35; if best < 5.0: _spring(W, S, c, node, Lay.at(Vector3(p.x, -.03, p.y), clampf(atan2(-n.x, -n.y), -.7, .7)), .56, L); Lay.take(S, p, n, 2.6, 2.6); S.add("under", "ledge0", Lay.at(Vector3(p.x, -.08, p.y + .4), 0.0, 1.0))
		else: for k in 3: if not S.crossed(b.x + (k - 1) * 1.1, b.y - .2, 3.0): S.add("stone", "rock%d" % k, Lay.at(Vector3(b.x + (k - 1) * 1.1, .15, b.y - .2), k * 1.3, .85))
		S.taken.append([b, 1.8])
	for i in 90:   # reeds and flowers on its banks, thicker towards the back
		var z := lerpf(b.y, f.y, pow(S.g.randf(), 1.6)); var x := B.x + B.y * z + B.z * sin(z * .30 + swing) + (1 if i % 2 else -1) * (B.w + S.g.randf_range(.15, .65)); if Geometry2D.is_point_in_polygon(Vector2(x, z), S.main): grass.append([Vector3(x, 0, z), S.g.randf_range(.7, 1.25) * (1.0 if z < 0 else .75), L.blade if S.g.randf() < .6 else L.plant if S.g.randf() < .5 else L.blade2])

# --- what stands beside it

## A lantern that hangs: iron, with a light that does not flicker. pool: how far it lights the ground.
static func _lamp(S: Lay.Pile, c: RefCounted, X: Transform3D, pool: float) -> void:
	S.add("stone", "lantern", X); var p := X * Vector3(0, -.62, 0); c.lamps.append([p, 0.0, GLOW, .95, 1.25 * X.basis.get_scale().x]); if pool > 0: c.lamps.append([Vector3(p.x, .4, p.z + 1.2), pool, GLOW, .22, 1.6])

## An old, thick, gnarled tree with three flat clouds of leaves.
static func _oak(S: Lay.Pile, c: RefCounted, X: Transform3D, one: Color, two: Color, skin_ := "stone") -> void:
	if skin_ == "stone" and S.crossed(X.origin.x, X.origin.z, 4.3): return
	var i := S.g.randi() % 2; S.add(skin_, "oak%d" % i, X); var s := X.basis.get_scale().x
	for b: Array in ([[Vector3(-1.9, 4.6, .3), Vector3(1.85, 1.15, 1.6), .15], [Vector3(2.0, 5.0, 0), Vector3(2.0, 1.3, 1.7), 0.0], [Vector3(0, 5.9, -.5), Vector3(2.1, 1.3, 1.7), 1.0]] if i == 0 else [[Vector3(1.9, 4.2, .6), Vector3(1.85, 1.15, 1.6), .15], [Vector3(-1.9, 4.9, -.1), Vector3(1.9, 1.25, 1.6), 1.0], [Vector3(.6, 5.8, -.4), Vector3(2.1, 1.35, 1.7), 0.0]]): c.dome(X * (b[0] as Vector3), (b[1] as Vector3) * s, one.lerp(two, .75 * float(b[2])), -.10)

## Dry-stone walls and fences along the back, where nothing else is, and a lantern on a stone where a way leaves.
static func _walls(S: Lay.Pile, c: RefCounted, main: PackedVector2Array, ways: Array, isles: Array) -> void:
	for a: float in ways:
		var d := Vector2.from_angle(a); if d.y > -.15: continue
		var p := d * (Level.reach(main, a) + .7); var lit := S.g.randi() % 2
		for k in 2:
			var s: float = [-1, 1][k]; var q := p + d.orthogonal() * s * 3.15; if not Lay.room(S, main, [], isles, q, d, .5, .5) or S.crossed(q.x, q.y, 2.9, a): continue
			Lay.take(S, q, d, .8, 0); S.add("under", "cliff%d" % (S.g.randi() % 3), Lay.at(Vector3(q.x, -.1, q.y) + Vector3(0, 0, 1.0), 0.0, .55))
			if k == lit: S.add("stone", "column2", Lay.at(Vector3(q.x, -.10, q.y), S.g.randf() * TAU, .95)); _lamp(S, c, Lay.at(Vector3(q.x, 2.12, q.y), S.g.randf(), .95), 2.0)
			else: S.add("stone", "stool0", Lay.at(Vector3(q.x, -.10, q.y), S.g.randf() * TAU, .85)); var u := q + d.orthogonal() * s * .95; if not S.crossed(u.x, u.y, 2.6): S.add("cap", "cap%d" % k, Lay.at(Vector3(u.x, -.05, u.y), S.g.randf(), .7))
	for q: Array in Lay.along(main, 2.15, S.g.randf() * 2.0):
		var o: Vector2 = q[1]; if o.y > -.22 or q[0].y > 1.5: continue
		var p: Vector2 = q[0] + o * .62; if S.brook.is_valid() and absf(float((S.brook.call(p.y) as Vector2).x) - p.x) < 3.2 and o.y < -.4: continue
		if not Lay.room(S, main, ways, isles, p, o, 2.0, .9, 3.8): continue
		Lay.take(S, p, o, 2.05, .9); var X := Lay.at(Vector3(p.x, -.08, p.y), atan2(-o.x, -o.y)); var r := S.g.randf(); S.add("under", "ledge%d" % (S.g.randi() % 2), X * Lay.at(Vector3(0, -.05, .8), 0.0, .82))
		if r < .42: S.add("stone", "dry%d" % (S.g.randi() % 2), X * Lay.at(Vector3.ZERO, 0.0, S.g.randf_range(.95, 1.08)))
		elif r < .68: S.add("stone", "fence%d" % (S.g.randi() % 2), X * Lay.at(Vector3.ZERO, S.g.randf_range(-.06, .06), 1.0))
		elif r < .84: S.add("stone", "log", X * Lay.at(Vector3(0, 0, -.2), S.g.randf_range(-.2, .2), 1.0))
		else: S.add("stone", "rock%d" % (S.g.randi() % 4), X * Lay.at(Vector3(-.5, .25, -.2), S.g.randf() * 3.0, 1.25)); S.add("cap", "cap%d" % (S.g.randi() % 2), X * Lay.at(Vector3(1.0, 0, .1), S.g.randf(), .9))
		if o.y < -.6 and S.g.randf() < .30: _oak(S, c, X * Lay.at(Vector3(S.g.randf_range(-.8, .8), -.2, -2.3), S.g.randf() * TAU, .92), Color("c9a62a"), Color("d0406e")); S.add("under", "ledge0", X * Lay.at(Vector3(0, -.25, -1.6), 0.0, .8))

## Mossy stones along the edge, with gaps, and none where the water goes over. In front they stay under the knee.
static func _rim(S: Lay.Pile, main: PackedVector2Array, ways: Array) -> void:
	for q: Array in Lay.along(main, 1.65):
		var p: Vector2 = q[0]; var o: Vector2 = q[1]; if S.g.randf() < .36 or ways.any(func(a: float) -> bool: return absf(p.dot(Vector2.from_angle(a).orthogonal())) < 3.2 and p.dot(Vector2.from_angle(a)) > 0): continue
		if S.taken.any(func(t: Array) -> bool: return p.distance_to(t[0]) < t[1] + .4): continue
		var z := p + o * S.g.randf_range(.15, .40); S.add("stone", ["rock0", "rock1", "rock2", "rock3", "stone1"][S.g.randi() % 5], Lay.at(Vector3(z.x, -.30 if o.y > .2 else -.06, z.y), S.g.randf() * TAU, S.g.randf_range(.75, 1.20), Vector3(S.g.randf_range(-9, 9), 0, S.g.randf_range(-9, 9))))
		if S.g.randf() < .16: S.add("cap", "cap%d" % (S.g.randi() % 2), Lay.at(Vector3(p.x, -.06, p.y) - Vector3(o.x, 0, o.y) * .3, S.g.randf() * TAU, .5))

## A small island beside the big one: a tree, a cut one or a fence, and water falling off it.
static func _small(W: Node3D, S: Lay.Pile, c: RefCounted, node: Node3D, q: Array, i: int, L: Dictionary) -> void:
	var m: Vector2 = q[0]; Lay.cliffs(S, W.shape(m, q[1], q[2], q[3]), m, .74); var o := m.normalized(); var s := m + Vector2(o.x * q[1], o.y * q[2]) * .50; var p := Vector3(s.x, 0, s.y) if o.y < .3 else Vector3(m.x - q[1] * .5, 0, m.y - q[2] * .45)
	_oak(S, c, Lay.at(p, S.g.randf() * TAU, .82), L.leaf if i % 2 else L.leaf2, L.leaf2 if i % 2 else L.leaf); if S.crossed(p.x + 1.5, p.z + .7, 2.8): pass
	elif S.g.randi() % 2: S.add("stone", "stool1", Lay.at(p + Vector3(1.6, -.05, .6), S.g.randf(), .9))
	else: S.add("cap", "cap0", Lay.at(p + Vector3(1.5, -.03, .7), S.g.randf(), .85))
	Lay.fall(W, node, Lay.at(Vector3(m.x + q[1] * (.30 if i % 2 else -.35), -.03, m.y + q[2] * .90)), 1.4, 13.0, 1.0, L)

## Things in the way of a fight: cut trees and boulders, as wide as they are to walk into. A little light lies on the floor in front, so you see them at once.
static func _blocks(S: Lay.Pile, c: RefCounted, blocks: Array) -> void:
	for b: Array in blocks:
		var p: Vector3 = b[0]; var X := Lay.at(p, S.g.randf() * TAU); var big: bool = b[1] > .8
		var wet: bool = S.brook.is_valid() and absf(float((S.brook.call(p.z) as Vector2).x) - p.x) < 2.6
		if S.g.randf() < .55 and not wet: S.add("stone", "stool0" if big else "stool1", X * Lay.at(Vector3(0, -.05, 0), 0.0, 1.15 if big else 1.05)); S.add("cap", "cap1", X * Lay.at(Vector3(1.0 if big else .8, 0, .25), S.g.randf(), .45))
		else: S.add("stone", ["rock0", "rock2"][S.g.randi() % 2], X * Lay.at(Vector3(0, .34 if big else .22, 0), 0.0, 1.12 if big else .90)); S.add("stone", "rock3", X * Lay.at(Vector3(1.0 if big else .8, .08, .25), S.g.randf() * 3.0, .5))
		c.lamps.append([p + Vector3(0, .5, .8), 2.3, Color(1.0, .80, .50), .13, 1.3])

## Lower ground in front and at the sides: ledges with trees, and once another lookout, far below. Their crowns stay under the edge.
static func _below(S: Lay.Pile, c: RefCounted, main: PackedVector2Array, ways: Array, isles: Array, L: Dictionary) -> void:
	var a0 := S.g.randf_range(.1, .5); var hut := S.g.randi() % 6
	for i in 6:
		var a := -.35 + a0 + i * .62; var d := Vector2.from_angle(a); if ways.any(func(b: float) -> bool: return absf(angle_difference(a, b)) < .26): continue
		var p := d * (Level.reach(main, a) + S.g.randf_range(3.6, 6.0)); if range(1, isles.size()).any(func(k: int) -> bool: return p.distance_to(isles[k][0]) < isles[k][1] + 2.4) or S.taken.any(func(t: Array) -> bool: return d.y > .2 and absf(p.x - t[0].x) < 2.4): continue
		var y := S.g.randf_range(-8.2, -7.2); var X := Lay.at(Vector3(p.x, y, p.y), S.g.randf_range(-.3, .3)); S.add("under", "ledge%d" % (i % 2), X * Lay.at(Vector3(0, 0, 2.2), 0.0, .95)); S.add("under", "cliff%d" % (i % 3), X * Lay.at(Vector3(2.0, -1.2, 1.6), .3, .8))
		if i == hut: S.add("under", "watch", X * Lay.at(Vector3(0, -.2, 1.6), 0.0, .95)); c.dome(X * Vector3(-1.9, -.1, 1.2), Vector3(1.0, .7, .9), L.leaf2)
		elif i % 3 != 1: _oak(S, c, X * Lay.at(Vector3.ZERO, S.g.randf() * TAU, S.g.randf_range(.95, 1.10)), L.leaf if i % 2 else L.leaf2, L.leaf2 if i % 2 else L.leaf, "under")
		else: S.add("under", "log", X * Lay.at(Vector3(-.4, 0, .5), .3, 1.2)); S.add("under", "rock0", X * Lay.at(Vector3(1.8, .3, .9), .9, 1.3)); c.dome(X * Vector3(-1.9, -.1, 1.0), Vector3(1.0, .7, .9), L.leaf)

## Crumbs of the hill that drift behind the island, each with its own bit of grass.
static func _adrift(S: Lay.Pile, main: PackedVector2Array, ways: Array) -> void:
	var z := -Level.reach(main, -PI * .5)
	for i in 5: var k := S.g.randf(); var p := Vector3((1 if i % 2 else -1) * (7.0 + 8.0 * k), .4 + 4.6 * S.g.randf(), z - 5.0 - 4.0 * k); if not S.crossed(p.x, p.z, 3.4): S.add("air", ["isle0", "isle1", "rock0"][S.g.randi() % 3], Lay.at(p, S.g.randf() * TAU, S.g.randf_range(.32, .52)))

# --- the rest of the place

## A stepping stone: the same number as in level.gd.
static func stone(c: RefCounted, node: Node3D, i: int, q: Array, L: Dictionary) -> void:
	var S := Lay.Pile.new(me()); S.g.seed = 60 + i; S.add("under", "isle%d" % i, Lay.at(Vector3(0, -.03, 0)))
	var poly := PackedVector2Array(); for j in 8: var b := TAU * (j + .5) / 8 + float(q[2]) * .3; poly.append(Vector2(cos(b) * q[0], sin(b) * q[1]))
	for k in (2 if i < 5 else 5): var a := S.g.randf_range(2.6, 6.8) if k % 2 else S.g.randf_range(-2.9, -.3); var p := Vector2.from_angle(a) * (Level.reach(poly, a) + .10); S.add("stone", "rock%d" % (k % 4), Lay.at(Vector3(p.x, -.24 if p.y > 0 else -.06, p.y), S.g.randf() * 3.0, S.g.randf_range(.45, .75)))
	if i % 2: S.add("cap", "cap%d" % (i % 4 / 2), Lay.at(Vector3(-q[0] * .55, -.03, -q[1] * .55), .4, .55))
	if i >= 5: var p := Vector3(-q[0] * .60, 0, -q[1] * .72); S.add("stone", ["stool0", "log", "fence1"][i - 5], Lay.at(p, .3, .95)); S.add("stone", "rock3", Lay.at(p + Vector3(1.35, .1, .15), -.2, .8)); c.dome(p + Vector3(-1.1, -.1, .5), Vector3(.6, .5, .55), L.leaf)
	Lay.pour(node, S, L)

## Far away: more towers, more trees that are too big, more water. Gives [node, how much lower it stands than the others], for World to keep around you.
static func far(W: Node3D, depth: int, i: int, L: Dictionary) -> Array:
	match i % 5:
		0: return [Lay.distant(W, me(), depth, [["far_tree", Lay.at(Vector3.ZERO)]], [[Vector3(-2.2, -.4, 3.2), 1.1, 14.0]], L), .5]
		1: return [Lay.distant(W, me(), depth, [["far_tower", Lay.at(Vector3.ZERO)]], [], L), 0.0]
		2: return [Lay.distant(W, me(), depth, [["isle7", Lay.at(Vector3.ZERO, 0.0, 1.15)], ["cliff1", Lay.at(Vector3(0, -2.0, 2.0))], ["spring", Lay.at(Vector3(-.6, -.1, .4), 0.0, .8)]], [[Vector3(-.4, -.1, 3.6), 1.4, 13.0]], L), .5]
		3: return [Lay.distant(W, me(), depth, [["isle6", Lay.at(Vector3.ZERO, .4, 1.2)], ["cliff2", Lay.at(Vector3(.4, -2.0, 1.6), 0.0, 1.0)], ["hollow", Lay.at(Vector3(0, -.2, 1.2), .2, .62)]], [], L), 0.0]
		_: return [Lay.distant(W, me(), depth, [["spire1", Lay.at(Vector3(0, -13.0, 0), .5, 1.6, Vector3(0, 0, -4))], ["far_tree", Lay.at(Vector3(4.0, -6.0, 1.0), 1.2, .5)]], [], L), 1.0]
