extends RefCounted
## Crimson Ruins: the hall the guardians kept. Its own pieces are models/ruins.glb (made by models/make/ruins.py), its rock models/land.glb, and what it shares with the test island models/relic.glb.
## The story: they stood here for a thousand years, each as tall as a house, with swords as long as a street is wide. Then one stroke went through all of it. It runs through the gate, the arches and the floor, and it is always the same straight line.
## The head of one lies in the grass where a level begins, with the sword still standing beside it; the gate at the end has lost half its ring; and in a niche somewhere stands a small one that nobody touched.

const Lay := preload("res://lay.gd"); const Isle := preload("res://isle.gd"); const Level := preload("res://level.gd")
const SUN := Vector3(-35, -60, 0); const SUN2 := Vector3(-10, 130, 0); const SUN2_K := 1.20; const SUN2_C := Color(.05, .68, .92)
const FLOOR := 9   # which floor of ground.gdshader
const SIGNS := {}
## The great things: how wide to each side, how deep, how high.
const GREAT := {"fallen": [5.6, 4.8, 9.8], "gate": [5.2, 5.8, 9.9], "hall": [6.0, 3.4, 6.6], "legs": [2.9, 4.4, 7.2]}

static func me() -> GDScript: return load("res://ruins.gd")
static func part(what: String) -> Mesh: return Lay.part(["ruins", "land", "relic"], what)
static func skin(what: String, L: Dictionary) -> ShaderMaterial:
	var stone := {"stone": Color("8a748e"), "pale": Color("d3b9b8"), "deep": Color("321a44"), "moss": Color("6b1d33"), "moss2": Color("dd5a3c"), "metal": Color("4c6880"), "bark": Color("4c3048"), "rim": Color("ffc3ac"), "fresh": Color("ecd6cc"), "grown": -.20, "drop": 2.4, "foot": 15.0}
	return Lay.skin(me(), what, L, stone, {"under": {"stone": Color("6d5880"), "pale": Color("a58fae"), "deep": Color("2a1842"), "grown": -.14, "scale": .13, "carved": .5, "drop": 1.6, "foot": 12.5}, "air": {"bob": .20, "rim_k": .5, "ground": 0.0, "grown": -.36}, "iron": {"grown": -.62, "ground": .3, "metal": Color("5b7f96"), "rim": Color("a8f4ff"), "rim_k": .45}})
static func breathe(focus: Vector3) -> void: Lay.breathe(me(), focus)

## Everything about one island, as small jobs. main: the edge of its floor.
static func jobs(W: Node3D, c: RefCounted, node: Node3D, P: Dictionary, L: Dictionary, main: PackedVector2Array, grass: Array, seed_: int) -> Array:
	var S := Lay.Pile.new(me()); S.g.seed = seed_ * 7 + 3; var ways: Array = P.get("ways", [.785, 2.356, -.785, -2.356]); S.main = main; S.ways = ways; var kind: String = P.get("kind", "fight"); var todo: Array = []
	var which: String = "fallen" if kind == "start" else "gate" if kind == "gate" else ["hall", "legs", "hall", "fallen"][seed_ % 4]
	todo.append(_great.bind(W, S, c, node, P.isles, which, L)); todo.append(_walls.bind(S, main, ways, P.isles)); todo.append(_rim.bind(S, main, ways)); todo.append(Lay.cliffs.bind(S, main, Vector2.ZERO, 1.0))
	for i in range(1, P.isles.size()): var q: Array = P.isles[i]; todo.append(_small.bind(W, S, c, node, q, i, L))
	todo.append(_blocks.bind(S, c, P.blocks)); todo.append(_below.bind(S, c, main, ways, P.isles, L)); todo.append(_rising.bind(S, main, ways)); todo.append(Lay.overflow.bind(W, node, S, main, ways, P.isles, L))
	todo.append(func() -> void: W._tufts(c, main, Vector2.ZERO, grass, L, false, []); Lay.clumps(S, c, grass, L))
	todo.append(Lay.pour.bind(node, S, L)); return todo

# --- the great thing behind the fight, and the way that leads to it

static func _great(W: Node3D, S: Lay.Pile, c: RefCounted, node: Node3D, isles: Array, which: String, L: Dictionary) -> void:
	var q := Lay.spot(S, isles, which, "legs", GREAT, .28); var X := Transform3D(Basis(), Vector3(0, 0, -Level.reach(S.main, -PI * .5))) if q.is_empty() else q[1] as Transform3D
	if q.size():
		match q[0]:
			"fallen": _fallen(S, c, node, X, L)
			"gate": _gate(S, c, node, X, L)
			"hall": _hall(W, S, c, node, X, L)
			_: _legs(S, c, node, X, L)
	var from := X * Vector3(0, 0, 1.0); var to := Vector2(-from.x * .3, Level.reach(S.main, PI * .5)); for a: float in S.ways: var p := Vector2.from_angle(a) * Level.reach(S.main, a); if p.y > 2.0 and p.distance_to(Vector2(from.x, from.z)) > 12.0: to = p
	Lay.ground(node, "road", Vector4(from.x, from.z, to.x, to.y))

## A head as big as a house, half sunk into the grass. His sword still stands beside it, and his hand still wants it.
static func _fallen(S: Lay.Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	S.add("stone", "bust", X * Transform3D(Isle.facing(Vector3(.10, .16, .95), Vector3(-.50, .86, -.08)).scaled(Vector3.ONE * 2.30), Vector3(-1.7, .55, -2.9))); S.add("stone", "ear", X * Lay.at(Vector3(-4.6, .42, .1), .8, 1.7, Vector3(70, 0, 30)))
	S.add("iron", "sword", X * Lay.at(Vector3(3.5, -.35, -1.5), -.30, .98, Vector3(7, 0, -8))); S.add("stone", "hand", X * Lay.at(Vector3(1.65, -.25, -.1), .35, 1.15, Vector3(0, 0, -6))); var top := X * (Lay.at(Vector3(3.5, -.35, -1.5), -.30, .98, Vector3(7, 0, -8)) * Vector3(1.2, 7.7, .4))
	Isle.cloth(node, [[top, Vector3(4.6, 1.5, 1.0), .85], [top + Vector3(-.1, -.1, 0), Vector3(3.0, .4, 1.5), .6]])
	Lay.tree(S, c, X * Lay.at(Vector3(-6.0, -.1, -3.6), 1.0, 1.05), L.leaf, L.leaf2); S.add("stone", "stone1", X * Lay.at(Vector3(4.7, .15, .2), .4, 1.5)); S.add("stone", "rock1", X * Lay.at(Vector3(.4, .2, .5), .9, .9)); Lay.beam(S, node, X * Vector3(.8, 0, 2.4), 1.7, 1)

## The gate at the end. The right half of the ring is gone: it lies in the grass and in the air behind.
static func _gate(S: Lay.Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	S.add("stone", "gate", X); S.add("ivy", "ivy_gate", X); for s: float in [-1, 1]: Lay.tree(S, c, X * Lay.at(Vector3(s * 6.3, .1, -3.6), s * .8 + 1.0, 1.0), L.leaf if s < 0 else L.leaf2, L.leaf2 if s < 0 else L.leaf)
	for q: Array in [["wedge0", Vector3(4.9, .55, .7), .5, 1.5, Vector3(20, 0, 70)], ["wedge1", Vector3(3.6, .35, 1.3), 1.4, 1.2, Vector3(8, 0, 4)]]: var e: Vector3 = X * (q[1] as Vector3); if not S.crossed(e.x, e.z, 3.6): S.add("stone", q[0], X * Lay.at(q[1], q[2], q[3], q[4]))
	for q: Array in [["wedge1", Vector3(4.9, 9.4, -4.4), .2, 1.6, Vector3(0, 0, 24)], ["wedge0", Vector3(5.9, 7.6, -4.2), 1.5, 1.6, Vector3(0, 0, 62)], ["wedge0", Vector3(6.9, 11.0, -5.0), .8, 1.4, Vector3(20, 0, 40)]]: S.add("air", q[0], X * Lay.at(q[1], q[2], q[3], q[4]))
	c.lamps.append([X * Vector3(0, 4.9, -4.6), 0.0, Color(1.0, .62, .42), .42, 4.6]); c.lamps.append([X * Vector3(0, .5, 1.6), 4.2, Color(1.0, .60, .44), .20, 3.0]); Lay.beam(S, node, X * Vector3(-.5, 0, 2.6), 2.0, 0); Lay.beam(S, node, X * Vector3(1.5, 0, 1.0), 1.2, 2)

## Three arches with water along the top, until the wall ends. Under one of them stands a guardian, small and whole.
static func _hall(W: Node3D, S: Lay.Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	S.add("stone", "hall", X); S.add("ivy", "ivy_hall", X); S.add("stone", "stone0", X * Lay.at(Vector3(-3.17, .16, -1.6), .1, 1.25)); S.add("stone", "spared", X * Lay.at(Vector3(-3.17, .38, -1.6), 0.0, .70))
	Lay.fall(W, node, X * Lay.at(Vector3(3.35, 5.80, -1.70), PI * .5), .95, 7.6, 1.5, L); Lay.fall(W, node, X * Lay.at(Vector3(5.1, -.12, .55)), 2.0, 15.0, .8, L)
	Lay.tree(S, c, X * Lay.at(Vector3(-5.2, -.2, -4.9), 1.7, 1.2), L.leaf, L.leaf2); S.add("stone", "rock0", X * Lay.at(Vector3(5.6, .25, -.6), .4, 1.3)); S.add("stone", "stone2", X * Lay.at(Vector3(3.9, .10, .7), 1.1, 1.2)); Lay.beam(S, node, X * Vector3(-1.4, 0, 2.2), 1.5, 1)

## What still stands of one of them. His cloak is stone, and stone does not fall.
static func _legs(S: Lay.Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	var o := X * Lay.at(Vector3(0, -.05, -2.1)) * Transform3D(Basis(), Vector3(8.2, -1.3, 12.0)); S.add("stone", "plinth", o); S.add("stone", "guardian", o); S.add("air", "ear", X * Lay.at(Vector3(1.9, 7.6, -2.6), .4, 1.4, Vector3(20, 0, -40))); S.add("air", "rock0", X * Lay.at(Vector3(2.9, 8.8, -3.0), .9, .8, Vector3(0, 0, 25)))
	Lay.tree(S, c, X * Lay.at(Vector3(-3.7, -.1, -3.2), .8, .95), L.leaf, L.leaf2); S.add("stone", "rock1", X * Lay.at(Vector3(2.4, .2, .4), .3, .9)); Lay.beam(S, node, X * Vector3(.2, 0, 2.0), 1.3, 2)

# --- what stands beside it

## Old walls along the back, where nothing else is, and a column to each side where a way leaves. Lower toward the sides, and never in front.
static func _walls(S: Lay.Pile, main: PackedVector2Array, ways: Array, isles: Array) -> void:
	for a: float in ways:
		var d := Vector2.from_angle(a); if d.y > -.15: continue
		var p := d * (Level.reach(main, a) + .9); var gone := S.g.randi() % 3
		for k in 2: var s: float = [-1, 1][k]; var q := p + d.orthogonal() * s * 3.25; if Lay.room(S, main, [], isles, q, d, .6, .6) and not S.crossed(q.x, q.y, 2.95, a): S.add("stone", "column%d" % (1 if gone == k else 0), Lay.at(Vector3(q.x, -.1, q.y), S.g.randf() * TAU, 1.0, Vector3(S.g.randf_range(-3, 3), 0, S.g.randf_range(-3, 3)))); Lay.take(S, q, d, .9, 0); S.add("under", "cliff%d" % (S.g.randi() % 3), Lay.at(Vector3(q.x, -.1, q.y) + Vector3(0, 0, 1.0), 0.0, .6))
	for q: Array in Lay.along(main, 2.3, S.g.randf() * 2.0):
		var o: Vector2 = q[1]; if o.y > -.30 or q[0].y > 1.5: continue
		var p: Vector2 = q[0] + o * .92; var i: int = [0, 4][S.g.randi() % 2] if o.y > -.72 else [1, 3, 2, 1, 0][S.g.randi() % 5]; var big := S.g.randf_range(.88, 1.02); if not Lay.room(S, main, ways, isles, p, o, 2.2, 2.0, 4.0): continue
		Lay.take(S, p, o, 2.3, 2.0); if S.g.randf() < .30: continue
		var X := Lay.at(Vector3(p.x, -.08, p.y), atan2(-o.x, -o.y), big); S.add("stone", "rwall%d" % i, X); S.add("under", "ledge%d" % (S.g.randi() % 2), X * Lay.at(Vector3(0, -.05, .7), 0.0, .88)); if i in [1, 3]: S.add("ivy", "ivy_wall%d" % i, X)
		if i == 3: S.add("stone", "spared", X * Lay.at(Vector3(0, .32, -.98), 0.0, .56))
		if S.g.randf() < .6: S.add("stone", ["rock0", "stone1", "stone2", "rock3"][S.g.randi() % 4], X * Lay.at(Vector3(S.g.randf_range(-1.6, 1.6), .12, .55), S.g.randf() * 3.0, S.g.randf_range(.7, 1.1)))

## Broken stones along the edge, with gaps. In front they stay under the knee.
static func _rim(S: Lay.Pile, main: PackedVector2Array, ways: Array) -> void:
	for q: Array in Lay.along(main, 1.75):
		var p: Vector2 = q[0]; var o: Vector2 = q[1]; if S.g.randf() < .34 or ways.any(func(a: float) -> bool: return absf(p.dot(Vector2.from_angle(a).orthogonal())) < 2.9 and p.dot(Vector2.from_angle(a)) > 0): continue
		if o.y < 0 and S.taken.any(func(t: Array) -> bool: return p.distance_to(t[0]) < t[1] + .5): continue
		var z := p + o * S.g.randf_range(.20, .45); S.add("stone", ["stone0", "stone1", "stone2", "rock2", "stone3"][S.g.randi() % 5], Lay.at(Vector3(z.x, -.34 if o.y > .2 else -.14, z.y), atan2(-o.x, -o.y) + S.g.randf_range(-.25, .25), S.g.randf_range(1.0, 1.35), Vector3(S.g.randf_range(-7, 7), 0, S.g.randf_range(-7, 7))))
		if o.y < -.2 and p.y < 1.5 and S.g.randf() < .14: S.add("stone", "column2", Lay.at(Vector3(z.x, -.10, z.y) + Vector3(o.x, 0, o.y) * .5, S.g.randf() * TAU, .85, Vector3(S.g.randf_range(-6, 6), 0, S.g.randf_range(-6, 6))))

## A small island beside the big one: red grass, a tree or a column, and water falling off it.
static func _small(W: Node3D, S: Lay.Pile, c: RefCounted, node: Node3D, q: Array, i: int, L: Dictionary) -> void:
	var m: Vector2 = q[0]; Lay.cliffs(S, W.shape(m, q[1], q[2], q[3]), m, .74); var o := m.normalized(); var s := m + Vector2(o.x * q[1], o.y * q[2]) * .50; var p := Vector3(s.x, 0, s.y) if o.y < .3 else Vector3(m.x - q[1] * .5, 0, m.y - q[2] * .45)
	if S.g.randi() % 3: Lay.tree(S, c, Lay.at(p, S.g.randf() * TAU, .86), L.leaf if i % 2 else L.leaf2, L.leaf2 if i % 2 else L.leaf); S.add("stone", "column2", Lay.at(p + Vector3(1.4, -.05, .5), .4, .8, Vector3(5, 0, -4)))
	else: S.add("stone", "column0", Lay.at(p, S.g.randf() * TAU, .95, Vector3(0, 0, 4))); S.add("stone", "drums", Lay.at(p + Vector3(1.7, -.04, .5), S.g.randf() * TAU, .8)); S.add("stone", "rock3", Lay.at(p + Vector3(-1.2, .15, .5), .9))
	Lay.fall(W, node, Lay.at(Vector3(m.x + q[1] * (.30 if i % 2 else -.35), -.03, m.y + q[2] * .90)), 1.4, 13.0, 1.0, L)

## Things in the way of a fight: what is left of columns, as wide as they are to walk into. A little light lies on the floor in front, so you see them at once.
static func _blocks(S: Lay.Pile, c: RefCounted, blocks: Array) -> void:
	for b: Array in blocks:
		var p: Vector3 = b[0]; var X := Lay.at(p, S.g.randf() * TAU); var big: bool = b[1] > .8; S.add("stone", "column1" if big and p.z < 1.0 and S.g.randf() < .6 else "column2", X * Lay.at(Vector3(0, -.05, 0), 0.0, 1.0 if big else .84, Vector3(S.g.randf_range(-4, 4), 0, S.g.randf_range(-4, 4))))
		S.add("stone", ["stone1", "rock3", "stone2"][S.g.randi() % 3], X * Lay.at(Vector3(1.02 if big else .86, .10, .2), S.g.randf() * 3.0, .72)); c.lamps.append([p + Vector3(0, .5, .8), 2.3, Color(1.0, .58, .46), .13, 1.3])

## Lower ground in front and at the sides: ledges with trees, and once a hand that reaches out of the rock. Their crowns stay under the edge.
static func _below(S: Lay.Pile, c: RefCounted, main: PackedVector2Array, ways: Array, isles: Array, L: Dictionary) -> void:
	var a0 := S.g.randf_range(.1, .5); var hand := S.g.randi() % 6
	for i in 6:
		var a := -.35 + a0 + i * .62; var d := Vector2.from_angle(a); if ways.any(func(b: float) -> bool: return absf(angle_difference(a, b)) < .26): continue
		var p := d * (Level.reach(main, a) + S.g.randf_range(3.6, 6.0)); if range(1, isles.size()).any(func(k: int) -> bool: return p.distance_to(isles[k][0]) < isles[k][1] + 2.4): continue
		var y := S.g.randf_range(-7.4, -6.3); var X := Lay.at(Vector3(p.x, y, p.y), S.g.randf_range(-.3, .3)); S.add("under", "ledge%d" % (i % 2), X * Lay.at(Vector3(0, 0, 2.2), 0.0, .95)); S.add("under", "cliff%d" % (i % 3), X * Lay.at(Vector3(2.0, -1.2, 1.6), .3, .8))
		if i == hand: S.add("under", "hand", X * Lay.at(Vector3(0, .6, .4), S.g.randf_range(-.4, .4), 2.1, Vector3(-14, 0, 6))); c.dome(X * Vector3(-1.9, -.1, 1.2), Vector3(1.0, .7, .9), L.leaf2)
		elif i % 3 != 1: Lay.tree(S, c, X * Lay.at(Vector3.ZERO, S.g.randf() * TAU, S.g.randf_range(.92, 1.08)), L.leaf if i % 2 else L.leaf2, L.leaf2 if i % 2 else L.leaf, "under")
		else: S.add("under", "column1", X * Lay.at(Vector3(-.6, 0, .4), .3, 1.1, Vector3(0, 0, 9))); S.add("under", "drums", X * Lay.at(Vector3(1.4, 0, .9), .9)); c.dome(X * Vector3(-1.9, -.1, 1.0), Vector3(1.0, .7, .9), L.leaf2)

## Stones the storm has already picked up. They hang behind the island and are on their way: up and to the right.
static func _rising(S: Lay.Pile, main: PackedVector2Array, ways: Array) -> void:
	var z := -Level.reach(main, -PI * .5); var lean := ways.any(func(a: float) -> bool: return angle_difference(-PI * .5, a) > .05 and angle_difference(-PI * .5, a) < 1.0)
	for i in 9:
		var k := pow(S.g.randf(), .8); var p := Vector3((5.5 if not lean else 10.5) + 10.0 * k + S.g.randf_range(-1.5, 1.5), .6 + 6.4 * k + S.g.randf_range(-1.0, 1.0), z - 3.0 - 4.0 * k + S.g.randf_range(-1.5, 1.5)); if S.crossed(p.x, p.z, 3.0): continue
		S.add("air", ["rock0", "rock1", "stone1", "wedge0", "stone2"][S.g.randi() % 5], Lay.at(p, S.g.randf() * TAU, S.g.randf_range(.6, 1.3), Vector3(S.g.randf_range(-35, 35), 0, S.g.randf_range(-35, 35))))

# --- the rest of the place

## A stepping stone: the same number as in level.gd.
static func stone(c: RefCounted, node: Node3D, i: int, q: Array, L: Dictionary) -> void:
	var S := Lay.Pile.new(me()); S.g.seed = 40 + i; S.add("under", "isle%d" % i, Lay.at(Vector3(0, -.03, 0)))
	var poly := PackedVector2Array(); for j in 8: var b := TAU * (j + .5) / 8 + float(q[2]) * .3; poly.append(Vector2(cos(b) * q[0], sin(b) * q[1]))
	for k in (2 if i < 5 else 5): var a := S.g.randf_range(2.6, 6.8) if k % 2 else S.g.randf_range(-2.9, -.3); var p := Vector2.from_angle(a) * (Level.reach(poly, a) + .12); S.add("stone", "stone%d" % (k % 4), Lay.at(Vector3(p.x, -.26 if p.y > 0 else -.10, p.y), S.g.randf() * 3.0, S.g.randf_range(.6, .95)))
	if i >= 5: var p := Vector3(-q[0] * .60, 0, -q[1] * .72); S.add("stone", ["column1", "column0", "drums"][i - 5], Lay.at(p, .3, .9, Vector3(0, 0, 4))); S.add("stone", "rock3", Lay.at(p + Vector3(1.05, .1, .15), -.2, .8)); c.dome(p + Vector3(-.8, -.1, .5), Vector3(.6, .5, .55), L.leaf)
	Lay.pour(node, S, L)

## Far away: more of the hall, and one of them as tall as a mountain, whole. Gives [node, how much lower it stands than the others], for World to keep around you.
static func far(W: Node3D, depth: int, i: int, L: Dictionary) -> Array:
	match i % 5:
		0: return [Lay.distant(W, me(), depth, [["far_gate", Lay.at(Vector3.ZERO)]], [[Vector3(2.0, -.6, 1.6), 1.1, 14.0]], L), 1.0]
		1: return [Lay.distant(W, me(), depth, [["spire0", Lay.at(Vector3(0, -14.5, 0), 0.0, 1.35, Vector3(0, 0, -5))], ["spire1", Lay.at(Vector3(3.2, -13.0, 1.0), 1.0, 1.2, Vector3(0, 0, -7))]], [], L), 0.0]
		2: return [Lay.distant(W, me(), depth, [["spared", Lay.at(Vector3(0, -.3, -1.6), 0.0, 2.7)], ["ledge0", Lay.at(Vector3(0, 0, .6), 0.0, 1.5)]], [[Vector3(-2.6, -.4, 1.1), .9, 12.0]], L), 2.4]
		3: return [Lay.distant(W, me(), depth, [["isle7", Lay.at(Vector3.ZERO, 0.0, 1.15)], ["cliff1", Lay.at(Vector3(0, -2.0, 2.0), 0.0, 1.0)], ["rwall1", Lay.at(Vector3(-1.4, 0, -1.4), .2, 1.2)], ["column0", Lay.at(Vector3(3.0, 0, -.8), 0.0, 1.2)]], [[Vector3(1.2, -.2, 3.9), 1.2, 13.0]], L), 0.0]
		_: return [Lay.distant(W, me(), depth, [["spire1", Lay.at(Vector3(0, -13.0, 0), .5, 1.6, Vector3(0, 0, -8))], ["rock2", Lay.at(Vector3(3.6, -3.0, .5), .4, 1.6, Vector3(10, 0, -8))]], [], L), 0.0]
