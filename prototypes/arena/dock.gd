extends RefCounted
## Lantern Wharf: the last harbour. Its own pieces are models/dock.glb (made by models/make/dock.py), its rock models/land.glb. The deck, its rail and its boards are built in yard.gd and yard.gdshader.
## The story: a ship came in on the last night, when the water froze in the middle of a wave. She never got off again. The lanterns on her still burn, the cargo still stands on the deck,
## and at the end of the way the lighthouse is still looking for all the others. You can see them, out there in the ice.

const Lay := preload("res://lay.gd"); const Isle := preload("res://isle.gd"); const Yard := preload("res://yard.gd"); const Level := preload("res://level.gd"); const RAY := preload("res://ray.gdshader")
const SUN := Vector3(-42, -50, 0); const SUN2 := Vector3(-14, 126, 0); const SUN2_K := .80; const SUN2_C := Color(1.0, .40, .24)   # cold light from the left, and the warmth of a town from the right
const FLOOR := 4   # the planks of yard.gdshader
const SIGNS := {}; const LOW := 1.15   # how far the ice lies below the deck
## The great things: how wide to each side, how deep, how high.
const GREAT := {"ship": [5.2, 4.5, 6.3], "beacon": [3.0, 3.8, 8.2], "fall": [5.0, 5.0, 5.8], "crane": [3.1, 2.6, 5.4]}
const GLOW := Color(1.0, .66, .30); const SAIL := Color("a8248c")

static func me() -> GDScript: return load("res://dock.gd")
static func part(what: String) -> Mesh: return Lay.part(["dock", "land"], what)
static func skin(what: String, L: Dictionary) -> ShaderMaterial:
	var stone := {"stone": Color("6c74bc"), "pale": Color("c3cdf6"), "deep": Color("1e1c58"), "moss": Color("a0b3f2"), "moss2": Color("d6e0ff"), "metal": Color("3f4a86"), "bark": Color("6e4660"), "rim": Color("d5e4ff"), "fresh": Color("e4ecff"), "grown": .02, "drop": 2.4, "foot": 15.0}
	return Lay.skin(me(), what, L, stone, {"under": {"stone": Color("575cae"), "pale": Color("98a4e4"), "deep": Color("1c1a56"), "bark": Color("54385e"), "grown": .06, "scale": .13, "carved": .5, "drop": 1.6, "foot": 12.5}, "air": {"stone": Color("6db8ec"), "pale": Color("e2f8ff"), "deep": Color("2a4cc0"), "bob": .20, "rim_k": .5, "ground": 0.0}, "wood": {"grown": -.22, "bark": Color("7a4a62"), "rim": Color("ffd9b4"), "rim_k": .5},
		"ice": {"stone": Color("58b4ea"), "pale": Color("dcf6ff"), "deep": Color("2148b8"), "moss": Color("a9d4ff"), "moss2": Color("f2faff"), "rim": Color("ffffff"), "rim_k": .9, "grown": -.10, "ground": .2, "carved": .4}})
static func breathe(focus: Vector3) -> void: Lay.breathe(me(), focus)

## Everything about one island, as small jobs. main: the edge of its deck.
static func jobs(W: Node3D, c: RefCounted, node: Node3D, P: Dictionary, L: Dictionary, main: PackedVector2Array, _grass: Array, seed_: int) -> Array:
	var S := Lay.Pile.new(me()); S.g.seed = seed_ * 7 + 9; var ways: Array = P.get("ways", [.785, 2.356, -.785, -2.356]); S.main = main; S.ways = ways; var kind: String = P.get("kind", "fight"); var todo: Array = []
	var which: String = "ship" if kind == "start" else "beacon" if kind == "gate" else ["fall", "ship"][seed_ % 2]
	todo.append(_great.bind(W, S, c, node, P.isles, which, L)); for i in 3: todo.append(Yard.boards.bind(c, main, true, i, L))
	todo.append(Yard.rail.bind(c, main, ways, L)); todo.append(_walls.bind(S, c, main, ways, P.isles, L)); todo.append(_ice.bind(W, S, node, main, ways, P.isles, L)); todo.append(Lay.cliffs.bind(S, _wider(main, 1.09), Vector2.ZERO, 1.0, LOW))
	for i in range(1, P.isles.size()): var q: Array = P.isles[i]; todo.append(_small.bind(W, S, c, node, q, i, L))
	todo.append(_blocks.bind(S, c, P.blocks)); todo.append(_below.bind(S, c, main, ways, P.isles, L)); todo.append(_adrift.bind(S, main, ways)); todo.append(Lay.pour.bind(node, S, L)); return todo
static func _wider(poly: PackedVector2Array, k: float) -> PackedVector2Array:
	var out := PackedVector2Array(); for p in poly: out.append(p * k)
	return out

# --- the great thing behind the fight

static func _great(W: Node3D, S: Lay.Pile, c: RefCounted, node: Node3D, isles: Array, which: String, L: Dictionary) -> void:
	var q := Lay.spot(S, isles, which, "crane" if which != "ship" or S.g.randf() < .3 else "beacon", GREAT, .22, LOW); if q.is_empty(): return
	match q[0]:
		"ship": _ship(S, c, node, q[1], L)
		"beacon": _beacon(S, c, node, q[1], L)
		"fall": _fall(W, S, c, node, q[1], L)
		_: _crane(S, c, node, q[1], L)

## She lies on her side a little, bow up, in the wave that froze around her. Her stern is gone, but there is still light behind the portholes.
static func _ship(S: Lay.Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	X = X * Transform3D(Basis.from_scale(Vector3.ONE * .82), Vector3.ZERO); S.add("wood", "ship", X); S.add("ice", "ship_ice", X); var H := X * Transform3D(Basis.from_euler(Vector3(15, -13, 9) * PI / 180.0), Vector3(.2, .55, -3.3))
	for x: float in [-1.9, -.55, .8, 2.1]: c.lamps.append([H * Vector3(x, 1.32, 1.75), 0.0, GLOW, .62, .75])
	_lamp(S, c, X * _hang(X, H * Vector3(6.9, 4.6, 0)), 0.0); _lamp(S, c, X * _hang(X, H * Vector3(2.7, 5.66, .22)), 0.0); _lamp(S, c, X * _hang(X, H * Vector3(-1.7, 5.28, .22)), 0.0); c.lamps.append([H * Vector3(-1.2, 2.5, 1.0), 0.0, GLOW, .55, 1.6]); c.lamps.append([H * Vector3(-3.4, 1.2, .4), 0.0, GLOW, .40, 2.6])
	Isle.cloth(node, [[H * Vector3(2.4, 5.55, .35), Vector3(3.0, -1.7, .7), 1.5, SAIL], [H * Vector3(.5, 5.35, .35), Vector3(2.1, -2.2, .8), 1.2, SAIL], [H * Vector3(.55, 7.0, 0), Vector3(2.2, .5, .3), .55, SAIL]])
	c.pine(X * Vector3(-6.2, 0, -4.4), 3.6, Yard.PINES[1], L.snow); c.pine(X * Vector3(6.6, 0, -4.8), 4.2, Yard.PINES[0], L.snow); c.pine(X * Vector3(5.6, 0, -5.2), 2.8, Yard.PINES[3], L.snow); Lay.beam(S, node, X * Vector3(1.4, 0, 1.6), 1.7, 1)
static func _hang(X: Transform3D, p: Vector3) -> Transform3D: return X.affine_inverse() * Transform3D(Basis(), p)   # straight down, whatever it hangs from

## It has been looking for the others ever since. The keeper is at home.
static func _beacon(S: Lay.Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	X = X * Transform3D(Basis.from_scale(Vector3.ONE * .84), Vector3.ZERO); S.add("stone", "beacon", X); var o := X * Vector3(-.55, 7.8, -2.4); c.lamps.append([o + Vector3(0, 0, .6), 0.0, Color(1.0, .80, .50), 1.0, 4.2]); c.lamps.append([X * Vector3(2.45, 1.05, -.8), 0.0, GLOW, .75, 1.4]); c.lamps.append([X * Vector3(-.55, 2.3, -.5), 0.0, GLOW, .45, 1.6]); _ray(node, o)
	_lamp(S, c, X * Lay.at(Vector3(.62, 2.75, -.35), .3, .9), 2.2); S.add("stone", "anchor", X * Lay.at(Vector3(3.9, .05, .2), -.5, .85)); S.add("wood", "boat", X * Lay.at(Vector3(-4.0, .05, -.4), .5, .95))
	c.pine(X * Vector3(-3.4, 0, -4.6), 3.9, Yard.PINES[3], L.snow); c.pine(X * Vector3(4.4, 0, -3.8), 3.4, Yard.PINES[1], L.snow); c.pine(X * Vector3(-4.5, 0, -3.7), 2.6, Yard.PINES[0], L.snow); Lay.beam(S, node, X * Vector3(.8, 0, 1.4), 1.3, 2)
static var _light: Array = []
static func _ray(node: Node3D, o: Vector3) -> void:
	if _light.is_empty():
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for way: float in [1, -1]: for flat: bool in [true, false]: for v: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: var wide: float = (float(v[0]) - .5) * lerpf(.9, 7.0, v[1]); st.set_uv(Vector2(v[0], v[1])); st.set_uv2(Vector2(way, 0)); st.add_vertex(Vector3(way * 30.0 * float(v[1]), 0 if flat else wide, wide if flat else .0) + Vector3(0, 2.4 * float(v[1]), 0))
		var m := ShaderMaterial.new(); m.shader = RAY; m.render_priority = 3; _light = [st.commit(), m]
	var r := MeshInstance3D.new(); r.mesh = _light[0]; r.material_override = _light[1]; r.position = o; r.extra_cull_margin = 40.0; r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(r)

## A waterfall that stopped in one night, from the outside in.
static func _fall(W: Node3D, S: Lay.Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	S.add("stone", "fall_rock", X); S.add("ice", "fall_ice", X); c.lamps.append([X * Vector3(0, 2.6, -1.4), 0.0, Color(.45, .80, 1.0), .50, 5.0]); Lay.fall(W, node, X * Lay.at(Vector3(.2, .25, -.9)), 1.2, .5, 1.5, L)
	for q: Array in [[Vector3(-3.4, 4.9, -3.0), 2.9, 0], [Vector3(3.5, 4.5, -3.0), 2.5, 1], [Vector3(-1.9, 6.6, -4.3), 2.3, 3], [Vector3(-5.6, 0, -3.4), 3.8, 1], [Vector3(5.7, 0, -3.6), 4.2, 0], [Vector3(2.4, 6.5, -4.4), 1.7, 4]]: c.pine(X * (q[0] as Vector3), q[1], Yard.PINES[q[2]], L.snow)
	S.add("ice", "berg0", X * Lay.at(Vector3(-3.6, .1, .3), .4, .8)); S.add("ice", "berg1", X * Lay.at(Vector3(3.7, .1, .4), 2.0, .9)); Lay.beam(S, node, X * Vector3(-.6, 0, 1.6), 1.8, 1)

## The harbour crane. It has a crate on the hook, and nobody has said where it goes.
static func _crane(S: Lay.Pile, c: RefCounted, node: Node3D, X: Transform3D, L: Dictionary) -> void:
	S.add("wood", "crane", X * Lay.at(Vector3(-.6, .1, 0))); _lamp(S, c, X * Lay.at(Vector3(-2.15, 4.75, -.9), .2, 1.0), 2.0); _lamp(S, c, X * Lay.at(Vector3(2.0, 5.65, -.85), .2, 1.0), 0.0); S.add("wood", "stock2", X * Lay.at(Vector3(-2.9, .05, .2), .25, .9)); c.pine(X * Vector3(-2.6, 0, -3.0), 3.7, Yard.PINES[0], L.snow); c.pine(X * Vector3(1.9, 0, -3.2), 3.0, Yard.PINES[1], L.snow); Lay.beam(S, node, X * Vector3(.4, 0, 1.4), 1.3, 2)

# --- what stands beside it

## A lantern that hangs. pool: how far it lights the deck.
static func _lamp(S: Lay.Pile, c: RefCounted, X: Transform3D, pool: float) -> void:
	S.add("wood", "lamp", X); var p := X * Vector3(0, -.55, 0); c.lamps.append([p, 0.0, GLOW, .95, 1.30 * X.basis.get_scale().x]); if pool > 0: c.lamps.append([Vector3(p.x, .4, p.z + 1.0), pool, Yard.WARM, .38, 1.4])

## Posts with a lantern where a way leaves; cargo, boats and pines along the back, down on the ice behind the rail.
static func _walls(S: Lay.Pile, c: RefCounted, main: PackedVector2Array, ways: Array, isles: Array, L: Dictionary) -> void:
	for a: float in ways:
		var d := Vector2.from_angle(a); if d.y > .30: continue
		var p := d * (Level.reach(main, a) + .15); var lit := S.g.randi() % 2
		for k in 2:
			var s: float = [-1, 1][k]; var q := p + d.orthogonal() * s * 2.75; if S.crossed(q.x, q.y, 2.6, a): continue
			S.add("wood", "pile", Lay.at(Vector3(q.x, -.10, q.y), S.g.randf() * TAU, 1.0)); if k == lit: _lamp(S, c, Lay.at(Vector3(q.x, 2.86, q.y), S.g.randf(), .95), 2.4)
	for q: Array in Lay.along(main, 2.4, S.g.randf() * 2.0):
		var o: Vector2 = q[1]; if o.y > -.12: continue
		var p: Vector2 = q[0] + o * 1.9; if not Lay.room(S, main, ways, isles, p, o, 1.9, 1.8, 3.6): continue
		Lay.take(S, p, o, 2.1, 1.8); var X := Lay.at(Vector3(p.x, -LOW - .1, p.y), atan2(-o.x, -o.y)); var r := S.g.randf(); S.add("under", "ledge%d" % (S.g.randi() % 2), X * Lay.at(Vector3(0, .02, .4), 0.0, .95))
		if r < .24: S.add("wood", "stock2", X * Lay.at(Vector3(0, .05, 0), S.g.randf_range(-.3, .3), 1.0))
		elif r < .40: S.add("wood", "boat", X * Lay.at(Vector3(0, .05, 0), S.g.randf_range(-.4, .4), 1.0))
		elif r < .52: S.add("stone", "anchor", X * Lay.at(Vector3(-.3, .05, 0), S.g.randf_range(-.4, .4), .95))
		elif r < .66: S.add("ice", "berg%d" % (S.g.randi() % 2), X * Lay.at(Vector3(0, .1, 0), S.g.randf() * TAU, 1.25))
		else: Yard.pines(c, X * Vector3(0, .1, -.5), S.g.randf_range(2.9, 4.2), L, 3)
		if S.g.randf() < .5: c.pine(X * Vector3(S.g.randf_range(-1.6, 1.6), 0, -2.0), S.g.randf_range(2.6, 3.9), Yard.PINES[S.g.randi() % 5], L.snow)

## Ice under the front edge of the deck, and water that still runs from under it.
static func _ice(W: Node3D, S: Lay.Pile, node: Node3D, main: PackedVector2Array, ways: Array, isles: Array, L: Dictionary) -> void:
	for q: Array in Lay.along(main, 2.5, .6):
		var o: Vector2 = q[1]; if o.y < .12 or S.g.randf() < .22: continue
		var p: Vector2 = q[0] + o * .10; S.add("ice", "icicles%d" % (S.g.randi() % 2), Lay.at(Vector3(p.x, -.44, p.y), atan2(o.x, o.y), S.g.randf_range(.85, 1.05)))
	for q: Array in Lay.along(_wider(main, 1.12), 3.3, 1.0): if S.g.randf() < .45 and q[1].y > -.2 and not S.crossed(q[0].x, q[0].y, 2.2): S.add("ice", "berg%d" % (S.g.randi() % 2), Lay.at(Vector3(q[0].x, -LOW - .35, q[0].y), S.g.randf() * TAU, S.g.randf_range(.6, .95)))
	Lay.overflow(W, node, S, main, ways, isles, L, LOW + .25, 1.6)

## A small island beside the big one: snow, pines, a boat or an anchor, and water falling off it.
static func _small(W: Node3D, S: Lay.Pile, c: RefCounted, node: Node3D, q: Array, i: int, L: Dictionary) -> void:
	var m: Vector2 = q[0]; Lay.cliffs(S, W.shape(m, q[1], q[2], q[3]), m, .74); var o := m.normalized(); var s := m + Vector2(o.x * q[1], o.y * q[2]) * .50; var p := Vector3(s.x, 0, s.y) if o.y < .3 else Vector3(m.x - q[1] * .5, 0, m.y - q[2] * .45)
	Yard.pines(c, p, 3.4 if o.y < .3 else 2.4, L, 3); S.add("wood" if i % 2 else "stone", "boat" if i % 2 else "anchor", Lay.at(p + Vector3(1.9, -.04, .8), S.g.randf_range(-.6, .6), .8)); S.add("ice", "berg1", Lay.at(p + Vector3(-1.7, -.1, .8), S.g.randf(), .6))
	Lay.fall(W, node, Lay.at(Vector3(m.x + q[1] * (.30 if i % 2 else -.35), -.03, m.y + q[2] * .90)), 1.4, 13.0, 1.0, L)

## Things in the way of a fight: cargo that nobody came for, as wide as it is to walk into. On each stands a lantern, so you see it at once.
static func _blocks(S: Lay.Pile, c: RefCounted, blocks: Array) -> void:
	for b: Array in blocks:
		var p: Vector3 = b[0]; var X := Lay.at(p, S.g.randf_range(-.6, .6)); var big: bool = b[1] > .8; S.add("wood", "stock0" if big else "stock1", X * Lay.at(Vector3(0, -.02, 0), 0.0, 1.0 if big else .94)); _lamp(S, c, X * (Lay.at(Vector3(-.32, 2.10, -.22), .3, .95) if big else Lay.at(Vector3(0, 2.12, -.09), .2, .90)), 0.0); c.lamps.append([p + Vector3(0, .5, .7), 3.6, Yard.WARM, .42, 1.2])

## Lower ground in front and at the sides: ledges with pines, and once another ship, far below. Everything stays under the edge.
static func _below(S: Lay.Pile, c: RefCounted, main: PackedVector2Array, ways: Array, isles: Array, L: Dictionary) -> void:
	var a0 := S.g.randf_range(.1, .5); var lost := S.g.randi() % 6
	for i in 6:
		var a := -.35 + a0 + i * .62; var d := Vector2.from_angle(a); if ways.any(func(b: float) -> bool: return absf(angle_difference(a, b)) < .26): continue
		var p := d * (Level.reach(main, a) + S.g.randf_range(4.2, 6.6)); if range(1, isles.size()).any(func(k: int) -> bool: return p.distance_to(isles[k][0]) < isles[k][1] + 2.4) or S.taken.any(func(t: Array) -> bool: return d.y > .2 and absf(p.x - t[0].x) < 2.4): continue
		var y := S.g.randf_range(-7.8, -6.8); var X := Lay.at(Vector3(p.x, y, p.y), S.g.randf_range(-.3, .3)); S.add("under", "ledge%d" % (i % 2), X * Lay.at(Vector3(0, 0, 2.2), 0.0, .95)); S.add("under", "cliff%d" % (i % 3), X * Lay.at(Vector3(2.0, -1.2, 1.6), .3, .8))
		if i == lost: S.add("under", "far_ship", X * Lay.at(Vector3(0, .1, 1.2), S.g.randf_range(-.5, .5), .52))
		elif i % 3 != 1: Yard.pines(c, X.origin, S.g.randf_range(3.2, 4.6), L, 3)
		else: S.add("under", "berg0", X * Lay.at(Vector3(-.5, .2, .8), S.g.randf() * TAU, 1.7)); c.pine(X * Vector3(1.8, -.1, .9), 2.4, Yard.PINES[S.g.randi() % 5], L.snow)

## Pieces of the frozen sea that drift behind the island.
static func _adrift(S: Lay.Pile, main: PackedVector2Array, ways: Array) -> void:
	var z := -Level.reach(main, -PI * .5)
	for i in 7: var k := S.g.randf(); var p := Vector3((1 if i % 2 else -1) * (6.0 + 9.0 * k), .2 + 4.8 * S.g.randf(), z - 5.0 - 4.5 * k); if not S.crossed(p.x, p.z, 3.4): S.add("air", ["berg0", "berg1"][S.g.randi() % 2], Lay.at(p, S.g.randf() * TAU, S.g.randf_range(.45, 1.0), Vector3(S.g.randf_range(-30, 30), 0, S.g.randf_range(-30, 30))))

# --- the rest of the place

## A stepping stone: the same number as in level.gd.
static func stone(c: RefCounted, node: Node3D, i: int, q: Array, L: Dictionary) -> void:
	var S := Lay.Pile.new(me()); S.g.seed = 80 + i; S.add("under", "isle%d" % i, Lay.at(Vector3(0, -.12, 0)))
	var poly: PackedVector2Array = load("res://world.gd").shape(Vector2.ZERO, q[0], q[1], q[2]); for k in 3: Yard.boards(c, poly, false, k, L)
	for k in (2 if i < 5 else 5): var a := S.g.randf_range(2.6, 6.8) if k % 2 else S.g.randf_range(-2.9, -.3); var p := Vector2.from_angle(a) * (Level.reach(poly, a) + .10); S.add("ice", "berg%d" % (k % 2), Lay.at(Vector3(p.x, -.34 if p.y > 0 else -.16, p.y), S.g.randf() * 3.0, S.g.randf_range(.32, .52)))
	if i >= 5: var p := Vector3(-q[0] * .60, 0, -q[1] * .72); S.add("wood", ["stock2", "boat", "stock1"][i - 5], Lay.at(p, .3, .85)); c.pine(p + Vector3(-1.2, -.05, .1), 2.4, Yard.PINES[i % 5], L.snow); _lamp(S, c, Lay.at(p + Vector3(-.2, 1.9 if i != 6 else 1.6, 0), .3, .9), 0.0)
	Lay.pour(node, S, L)

## Far away: the others, still in the ice, and lighthouses that have gone dark. Gives [node, how much lower it stands than the others], for World to keep around you.
static func far(W: Node3D, depth: int, i: int, L: Dictionary) -> Array:
	match i % 5:
		0: return [Lay.distant(W, me(), depth, [["far_ship", Lay.at(Vector3.ZERO)]], [[Vector3(1.6, -.5, 3.2), 1.1, 13.0]], L), .5]
		1: return [Lay.distant(W, me(), depth, [["far_light", Lay.at(Vector3.ZERO)]], [], L), 0.0]
		2: return [Lay.distant(W, me(), depth, [["isle7", Lay.at(Vector3.ZERO, 0.0, 1.15)], ["cliff1", Lay.at(Vector3(0, -2.0, 2.0))], ["fall_rock", Lay.at(Vector3(-.4, -.1, .6), 0.0, .72)]], [[Vector3(-.3, 4.4, -1.9), 1.5, 14.0]], L), .5]
		3: return [Lay.distant(W, me(), depth, [["isle6", Lay.at(Vector3.ZERO, .4, 1.2)], ["cliff2", Lay.at(Vector3(.4, -2.0, 1.6), 0.0, 1.0)], ["berg0", Lay.at(Vector3(-1.2, .3, 0), .4, 2.0)], ["berg0", Lay.at(Vector3(1.8, .2, .4), 2.6, 1.4)]], [], L), 0.0]
		_: return [Lay.distant(W, me(), depth, [["berg0", Lay.at(Vector3(0, -3.0, 0), .5, 4.2)], ["berg1", Lay.at(Vector3(3.8, -4.0, 1.0), 1.2, 3.4)]], [], L), 1.0]
