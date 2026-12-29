extends RefCounted
## Where Tempest waits: the court it was held in. Its own pieces are models/cradle.glb (made by models/make/cradle.py), the rock is models/land.glb, the old walls are those of the Crimson Ruins (models/ruins.glb, models/relic.glb).
## The story: somebody built the beast, and built it a bed: ribs of bronze that closed over it, and a chain as thick as a leg to each of four posts. The ribs have the same spines and claws as the beast itself.
## Then the storm called. On the left everything still holds. On the right the ribs are snapped and bent open, a post is torn off its foot, and what is left of the chains hangs in the air, pulled tight, up and to the right.
## Three long scratches run from the bed into the middle of the floor. It did not walk away from here. It was dragged.

const Lay := preload("res://lay.gd"); const Isle := preload("res://isle.gd"); const Level := preload("res://level.gd"); const Ruins := preload("res://ruins.gd")
const SUN := Vector3(-38, -56, 0); const SUN2 := Vector3(-10, 128, 0); const SUN2_K := 1.15; const SUN2_C := Color(.10, .62, 1.0)
const FLOOR := 2   # which floor of ground.gdshader
const SIGNS := {}
const ICE := Color("8fe4ff")   # the crystals in the posts. Pink is only for what hurts

static func me() -> GDScript: return load("res://storm.gd")
static func part(what: String) -> Mesh: return Lay.part(["cradle", "ruins", "land", "relic"], what)
static func skin(what: String, L: Dictionary) -> ShaderMaterial:
	var stone := {"stone": Color("86708f"), "pale": Color("d8c0b8"), "deep": Color("2a1744"), "moss": Color("741c3c"), "moss2": Color("d8485e"), "metal": Color("8a4c34"), "bark": Color("4a2c44"), "rim": Color("ffc6b4"), "fresh": Color("ecd6cc"), "grown": -.34, "drop": 2.4, "foot": 15.0}
	var bronze := {"grown": -.40, "ground": .30, "metal": Color("8e4e34"), "moss": Color("1f6f78"), "moss2": Color("4fc4b0"), "rim": Color("ffc89a"), "rim_k": .50}
	return Lay.skin(me(), what, L, stone, {"under": {"stone": Color("64507e"), "pale": Color("9c86ae"), "deep": Color("24143e"), "grown": -.16, "scale": .13, "carved": .5, "drop": 1.6, "foot": 12.5}, "air": {"bob": .20, "rim_k": .5, "ground": 0.0, "grown": -.40}, "rim": {"grown": -.54, "stone": Color("a08aa0"), "pale": Color("ecd8c8"), "ground": .30}, "iron": bronze, "loose": bronze.merged({"bob": .11, "ground": 0.0, "rim_k": .65}, true)})
static func breathe(focus: Vector3) -> void: Lay.breathe(me(), focus)

static func jobs(W: Node3D, c: RefCounted, node: Node3D, P: Dictionary, L: Dictionary, main: PackedVector2Array, grass: Array, _seed: int) -> Array:
	var S := Lay.Pile.new(me()); S.g.seed = 31; S.main = main; S.ways = P.get("ways", [PI * .5]); S.great = "cradle"; var todo: Array = []
	todo.append(_cradle.bind(S, c, node, L)); todo.append(_posts.bind(S, c, main)); todo.append(_walls.bind(W, S, c, node, main, L)); todo.append(_rim.bind(S, main)); todo.append(Lay.cliffs.bind(S, main, Vector2.ZERO, 1.05))
	todo.append(_below.bind(S, c, main, L)); todo.append(_rising.bind(S)); todo.append(Lay.overflow.bind(W, node, S, main, S.ways, P.isles, L)); todo.append(Lay.clumps.bind(S, c, grass, L)); todo.append(Lay.pour.bind(node, S, L)); return todo

## A chain along a curve, link by link, every second one turned. torn: the last link is open.
static func chain(S: Lay.Pile, skin_: String, a: Vector3, b: Vector3, d: Vector3, e: Vector3, s := 1.0, torn := true) -> void:
	var long := 0.0; var last := a; var line: Array = [[0.0, a]]
	for i in range(1, 61): var p := a.bezier_interpolate(b, d, e, i / 60.0); long += last.distance_to(p); last = p; line.append([long, p])
	var n := maxi(1, roundi(long / (.82 * s))); var j := 0
	for i in n:
		var want := long * (i + .5) / n; while j < 59 and line[j + 1][0] < want: j += 1
		var u: float = (want - line[j][0]) / maxf(.001, line[j + 1][0] - line[j][0]); var p: Vector3 = (line[j][1] as Vector3).lerp(line[j + 1][1], u); var x: Vector3 = (line[j + 1][1] - line[j][1]).normalized(); var up := Vector3.UP if absf(x.y) < .95 else Vector3.BACK; var z := x.cross(up).normalized(); var y := z.cross(x)
		S.add(skin_, "open_link" if torn and i == n - 1 else "link", Transform3D((Basis(x, y, z) * Basis(Vector3.RIGHT, PI * .5 * (i % 2) + .25 * sin(i * 1.7))).scaled(Vector3.ONE * s), p))

# --- the bed, behind the fight

static func _cradle(S: Lay.Pile, c: RefCounted, node: Node3D, L: Dictionary) -> void:
	var X := Lay.at(Vector3(0, -.06, -16.1)); S.great_at = X.origin; S.add("rim", "bed", X); Lay.take(S, Vector2(0, -15.0), Vector2(0, -1), 7.4, 8.0); S.grown.append([X * Lay.at(Vector3(0, 0, -.2)), 7.2])
	for i in 3: for j in 2: S.add("under", "ledge%d" % ((i + j) % 2), X * Lay.at(Vector3((i - 1) * 4.9, -.10 - .05 * j, .5 - j * 4.6), 0.0, 1.05))
	for q: Array in [[-.95, 1.72], [-3.15, 2.02], [-5.35, 2.37]]: S.add("iron", "rib0", X * Lay.at(Vector3(-5.15, q[1], q[0]), 0.0, 1.0, Vector3(0, 0, S.g.randf_range(-2, 2))))   # on the left they still hold
	S.add("iron", "rib1", X * Lay.at(Vector3(5.15, 1.72, -.95), PI, 1.0)); S.add("iron", "rib0", X * Transform3D(Basis(Vector3.BACK, -.92) * Basis(Vector3.UP, PI - .25), Vector3(5.25, 2.10, -3.15))); S.add("iron", "rib1", X * Lay.at(Vector3(5.15, 2.37, -5.35), PI, 1.0, Vector3(0, 0, 9)))
	S.add("loose", "rib2", X * Lay.at(Vector3(6.4, 4.6, -4.6), .35, .95, Vector3(14, 0, -38))); S.add("loose", "rib2", X * Lay.at(Vector3(13.5, 9.6, -9.0), 1.1, 1.0, Vector3(-20, 0, 48)))
	chain(S, "loose", X * Vector3(5.2, 1.5, -5.2), X * Vector3(8.2, .4, -5.0), X * Vector3(9.5, 7.0, -6.5), X * Vector3(17.5, 13.5, -9.5), 1.25)   # what tied it down here now shows where it went
	chain(S, "iron", X * Vector3(-3.7, .95, -2.6), X * Vector3(-2.2, .2, -2.0), X * Vector3(-1.4, 1.3, -1.2), X * Vector3(.4, .85, -.9), .95)
	Isle.cloth(node, [[X * Vector3(-3.55, 9.6, -3.0), Vector3(4.6, 1.3, .8), .8, L.carved]]); c.lamps.append([X * Vector3(.0, 1.6, -3.6), 0.0, ICE, .55, 5.4]); c.lamps.append([X * Vector3(0, .5, 2.4), 6.0, Color(1.0, .66, .52), .16, 3.0])
	c.crystal(X * Vector3(0, .62, -3.9), .30, 1.05, Vector3(.12, 0, .10), ICE, 6, .55); c.crystal(X * Vector3(.55, .60, -4.1), .18, .60, Vector3(.35, 0, .0), ICE, 6, .45); c.crystal(X * Vector3(-.50, .60, -3.7), .16, .48, Vector3(-.4, 0, .1), ICE, 6, .45)   # a splinter of its core stayed behind
	Lay.beam(S, node, X * Vector3(-2.2, .5, 1.0), 2.2, 0); Lay.beam(S, node, X * Vector3(1.6, .5, .2), 1.3, 2)

## The four posts. Three stand. The fourth has lost its head, and the chain still pulls at it.
static func _posts(S: Lay.Pile, c: RefCounted, main: PackedVector2Array) -> void:
	for q: Array in [[214.0, 0], [326.0, 1], [20.0, 0], [160.0, 0]]:
		var a := deg_to_rad(q[0]); var d := Vector2.from_angle(a); var p := d * (Level.reach(main, a) + 1.75); var turn := clampf(-d.x * .75, -.6, .6) * (1.0 if d.y < 0 else .55); var X := Lay.at(Vector3(p.x, -.12, p.y), turn, 1.0, Vector3(0, 0, S.g.randf_range(-2, 2)) if q[1] == 0 else Vector3(0, 0, -7)); Lay.take(S, p, d, 1.8, 1.0)
		S.add("stone", "post%d" % q[1], X); S.add("under", "ledge%d" % (S.g.randi() % 2), Lay.at(Vector3(p.x, -.16, p.y + .9), 0.0, .82)); S.grown.append([Lay.at(Vector3(p.x, -.12, p.y - .4), turn), 2.6])
		if q[1] == 0: var e := X * Vector3(0, 2.35, 0); c.turned(e, [[0, -.95, ICE.darkened(.35), .30], [.40, .05, ICE, .45], [0, .90, ICE.lightened(.45), .60]], 4, .3 + turn); c.lamps.append([e, 2.8, ICE, .20, 2.0])
		var hook := X * Vector3(.55, 3.75, 0)
		match int(q[0]):
			214: chain(S, "iron", hook, hook + Vector3(2.2, -2.6, -2.6), Vector3(-8.2, -.6, -18.0), Vector3(-6.2, 2.2, -19.2), 1.15, false)   # this one held: from the post to the ribs
			326: S.add("loose", "cap", X * Lay.at(Vector3(3.4, 5.4, -1.6), .5, 1.0, Vector3(10, 0, -34))); chain(S, "loose", X * Vector3(3.6, 6.0, -1.7), X * Vector3(6.0, 6.4, -2.6), X * Vector3(8.0, 10.5, -4.0), X * Vector3(15.0, 14.5, -7.0), 1.15)
			20: chain(S, "loose", hook, hook + Vector3(1.8, -1.6, -.4), hook + Vector3(4.0, 3.2, -1.8), hook + Vector3(10.5, 8.0, -4.5), 1.15)
			_: chain(S, "iron", hook + Vector3(-1.1, 0, 0), hook + Vector3(-2.2, -1.6, .8), hook + Vector3(-2.4, -4.2, 1.6), hook + Vector3(-3.3, -9.0, 2.4), 1.15)

# --- what stands around it

static func _walls(W: Node3D, S: Lay.Pile, c: RefCounted, node: Node3D, main: PackedVector2Array, L: Dictionary) -> void:
	for q: Array in [[194.0, 1.15, 0.0, L.leaf2], [232.0, 1.05, 1.9, L.leaf], [-10.0, 1.0, 2.6, L.leaf]]: var a := deg_to_rad(q[0]); var p := Vector2.from_angle(a) * (Level.reach(main, a) + 2.7); Lay.take(S, p, Vector2.from_angle(a), 1.6, 1.0); S.add("under", "ledge0", Lay.at(Vector3(p.x, -.2, p.y + 1.4), 0.0, .85)); Lay.tree(S, c, Lay.at(Vector3(p.x, -.2, p.y), q[2], q[1]), q[3], L.leaf if q[3] == L.leaf2 else L.leaf2)
	for q: Array in Lay.along(main, 2.3, .9):
		var o: Vector2 = q[1]; if o.y > -.22 or q[0].y > 1.0: continue
		var p: Vector2 = q[0] + o * 1.05; if not Lay.room(S, main, [], [[]], p, o, 2.1, 1.8): continue
		var i: int = [0, 4][S.g.randi() % 2] if o.y > -.60 else [1, 3, 2][S.g.randi() % 3]; Lay.take(S, p, o, 2.3, 2.0); var X := Lay.at(Vector3(p.x, -.10, p.y), atan2(-o.x, -o.y), S.g.randf_range(.92, 1.04)); S.add("stone", "rwall%d" % i, X); S.add("under", "ledge%d" % (S.g.randi() % 2), X * Lay.at(Vector3(0, -.05, .7), 0.0, .88)); if i in [1, 3]: S.add("ivy", "ivy_wall%d" % i, X)
	for q: Array in [[238.0, 2.6, 0, .0], [302.0, 2.4, 1, 6.0], [306.0, 5.0, 0, -4.0], [345.0, 2.2, 2, 5.0], [186.0, 2.0, 1, -4.0]]:
		var a := deg_to_rad(q[0]); var p := Vector2.from_angle(a) * (Level.reach(main, a) + float(q[1])); S.add("stone", "column%d" % q[2], Lay.at(Vector3(p.x, -.15, p.y), S.g.randf() * TAU, 1.08, Vector3(0, 0, q[3]))); S.add("under", "ledge1", Lay.at(Vector3(p.x, -.2, p.y + 1.1), 0.0, .62))
	Lay.fall(W, node, Lay.at(Vector3(-9.6, -.3, -13.9), .2), 1.5, 14.0, 1.0, L)

## The broken blocks round the edge, pale against the dark floor. In front they stay under the knee. Some of them it held on to.
static func _rim(S: Lay.Pile, main: PackedVector2Array) -> void:
	var k := 0
	for q: Array in Lay.along(main, 1.52):
		var p: Vector2 = q[0]; var o: Vector2 = q[1]; k += 1; if S.g.randf() < .13 or S.ways.any(func(a: float) -> bool: return absf(p.dot(Vector2.from_angle(a).orthogonal())) < 2.9 and p.dot(Vector2.from_angle(a)) > 0): continue
		if o.y < 0 and absf(p.x) < 5.0 and p.y < -8.0: continue   # here are the steps
		var z := p + o * S.g.randf_range(.30, .55); var front := o.y > .2; var claw := k % 9 == 4
		S.add("rim", "clawed" if claw else ["stone0", "stone1", "stone3", "stone2", "stone3"][S.g.randi() % 5], Lay.at(Vector3(z.x, -.40 if front else -.12, z.y), atan2(-o.x, -o.y) + S.g.randf_range(-.18, .18) + (PI if claw else 0.0), (1.0 if claw else S.g.randf_range(1.25, 1.65)), Vector3(S.g.randf_range(-6, 6), 0, S.g.randf_range(-6, 6))))

static func _below(S: Lay.Pile, c: RefCounted, main: PackedVector2Array, L: Dictionary) -> void:
	for q: Array in [[.18, 4.4, 1], [.72, 4.8, 2], [1.30, 5.2, 0], [1.98, 5.0, 2], [2.52, 4.6, 1], [3.02, 4.8, 0]]:
		var a: float = q[0]; var p := Vector2.from_angle(a) * (Level.reach(main, a) + float(q[1])); var X := Lay.at(Vector3(p.x, S.g.randf_range(-7.4, -6.3), p.y), S.g.randf_range(-.3, .3)); S.add("under", "ledge%d" % (S.g.randi() % 2), X * Lay.at(Vector3(0, 0, 2.2), 0.0, .95)); S.add("under", "cliff%d" % (S.g.randi() % 3), X * Lay.at(Vector3(2.0, -1.2, 1.6), .3, .8)); c.dome(X * Vector3(-1.9, -.1, 1.0), Vector3(1.0, .7, .9), L.leaf2)
		if q[2] == 1: Lay.tree(S, c, X * Lay.at(Vector3.ZERO, S.g.randf() * TAU, 1.0), L.leaf, L.leaf2, "under")
		elif q[2] == 2: S.add("under", "column1", X * Lay.at(Vector3(-.6, 0, .4), .3, 1.1, Vector3(0, 0, 9))); S.add("under", "drums", X * Lay.at(Vector3(1.4, 0, .9), .9))
	for q: Array in [[.62, .5, 1.5], [.70, .34, 1.0], [1.12, .55, 1.7], [1.19, .36, 1.1], [1.86, .50, 1.5], [1.94, .32, .9], [2.50, .52, 1.6], [2.58, .36, 1.0]]:   # clear stone grows out of the rock under the front edge
		var a: float = q[0]; var p := Vector2.from_angle(a) * (Level.reach(main, a) + .10); c.crystal(Vector3(p.x, -1.75 - q[1], p.y), q[1], q[2], Vector3(.75, 0, -cos(a) * .5), ICE, 6, .30)

## Everything loose is on its way to the storm.
static func _rising(S: Lay.Pile) -> void:
	for i in 13:
		var k := (i + S.g.randf()) / 13.0; var p := Vector3(7.5 + 15.0 * k + S.g.randf_range(-1.6, 1.6), 1.2 + 13.0 * k * k + S.g.randf_range(-1.2, 1.2), -19.0 - 7.0 * k + S.g.randf_range(-1.8, 1.8)); S.add("air", ["rock0", "rock1", "stone1", "stone3", "stone2", "wedge1"][S.g.randi() % 6], Lay.at(p, S.g.randf() * TAU, S.g.randf_range(.7, 1.5), Vector3(S.g.randf_range(-35, 35), 0, S.g.randf_range(-35, 35))))

# --- the rest of the place

static func stone(c: RefCounted, node: Node3D, i: int, q: Array, L: Dictionary) -> void: Ruins.stone(c, node, i, q, L)
static func far(W: Node3D, depth: int, i: int, L: Dictionary) -> Array:
	match i % 5:
		0: return [Lay.distant(W, me(), depth, [["spire0", Lay.at(Vector3(0, -14.5, 0), 0.0, 1.35, Vector3(0, 0, -5))], ["spire1", Lay.at(Vector3(3.2, -13.0, 1.0), 1.0, 1.2, Vector3(0, 0, -7))]], [], L), 0.0]
		1: return [Lay.distant(W, me(), depth, [["isle7", Lay.at(Vector3.ZERO, 0.0, 1.15)], ["cliff1", Lay.at(Vector3(0, -2.0, 2.0))], ["hall", Lay.at(Vector3(-.4, -.1, -.6), 0.0, .72)]], [[Vector3(1.2, -.2, 3.9), 1.2, 13.0]], L), 0.6]
		2: return [Lay.distant(W, me(), depth, [["far_gate", Lay.at(Vector3.ZERO)]], [[Vector3(2.0, -.6, 1.6), 1.1, 14.0]], L), 1.0]
		3: return [Lay.distant(W, me(), depth, [["isle6", Lay.at(Vector3.ZERO, 0.0, 1.1)], ["cliff0", Lay.at(Vector3(.3, -2.0, 2.4))], ["post0", Lay.at(Vector3(-1.2, -.1, .3), .3, 1.15)], ["column0", Lay.at(Vector3(1.9, 0, -.8), 0.0, 1.1)]], [[Vector3(-1.4, -.2, 4.0), 1.1, 13.0]], L), 0.0]
		_: return [Lay.distant(W, me(), depth, [["spire1", Lay.at(Vector3(0, -13.0, 0), .5, 1.6, Vector3(0, 0, -8))], ["rock2", Lay.at(Vector3(3.6, -3.0, .5), .4, 1.6, Vector3(10, 0, -8))]], [], L), 0.0]
