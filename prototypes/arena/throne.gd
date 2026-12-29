extends RefCounted
## Where Aurelion waits: a round floor in a frame of gold, cut by six seams of violet crystal, high up under the eye of the storm. Its own pieces are models/sovereign.glb (made by models/make/sovereign.py), the rock is models/land.glb.
## The story: this was his seat. It is as high as a house, and it stands empty and broken behind him, because he wanted everything there is and got up to take it. Now the storm that he called takes it all:
## the old tree and the watchtower of the meadow, the gate of the ruins, a wheel of the court, the ship and the lighthouse, Tempest's cradle, the bell towers, his own castle, and the other half of his throne. Two arms of islands that turn up into the eye.
## It is built as seven sections that fit together without a gap: a disc in the middle and six wedges. In the last phase they come apart and drift.
## c is the block builder of craft.gd; L the colours of the place. Every section is laid out as seen from the middle of the floor, so the pattern goes along when it moves.

const Lay := preload("res://lay.gd"); const Isle := preload("res://isle.gd"); const Craft := preload("res://craft.gd"); const Yard := preload("res://yard.gd"); const Ruins := preload("res://ruins.gd"); const GROUND := preload("res://ground.gdshader")
const SUN := Vector3(-36, -44, 0); const SUN2 := Vector3(-10, 146, 0); const SUN2_K := 1.25; const SUN2_C := Color(.05, .62, .80)
const FLOOR := 6; const SIGNS := {}   # which floor of ground.gdshader
const SIZE := Vector2(15.6, 11.4); const HUB := 3.7                  # half width and depth of the floor, and how wide the disc in the middle is
const SEAMS := [0.0, 48.0, 132.0, 180.0, 228.0, 312.0]               # which way the seams run. 90 is toward the camera
const GOLD := Color("c98a34"); const VIOLET := Color("7a3cf0"); const VIOLET2 := Color("b184ff"); const TEAL := Color("2f8f98")
const SEAT := Vector3(0, -9.5, -35.0)   # where it stands

static func rim_at(a: float) -> Vector2: var d := Vector2.from_angle(a); return d / (d / SIZE).length()

## The seven shapes, the disc first: its outline, which way it drifts, and how much of the outline is the outer rim.
static var _made: Array = []
static func sections() -> Array:
	if _made.size(): return _made
	var hub := PackedVector2Array(); for i in 18: hub.append(Vector2.from_angle(TAU * i / 18.0) * HUB)
	_made.append({"poly": hub, "way": Vector2.ZERO, "rim": 0})
	for k in 6:
		var a := deg_to_rad(SEAMS[k]); var b := deg_to_rad(SEAMS[(k + 1) % 6] + (360.0 if k == 5 else 0.0)); var n := 6 if k in [1, 4] else 5; var p := PackedVector2Array()
		for i in n + 1: p.append(rim_at(lerpf(a, b, float(i) / n)))
		for i in 5: p.append(Vector2.from_angle(lerpf(b, a, i / 4.0)) * HUB)
		_made.append({"poly": p, "way": Vector2.from_angle((a + b) * .5), "rim": n + 1})
	return _made
## The whole floor in one piece.
static func outline() -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(1, 7): var s: Dictionary = sections()[i]; for k in int(s.rim) - 1: p.append(s.poly[k])
	return p
static func heart(p: PackedVector2Array) -> Vector2:
	var m := Vector2.ZERO; for v in p: m += v
	return m / p.size()

static func me() -> GDScript: return load("res://throne.gd")
static func part(what: String) -> Mesh: return Lay.part(["sovereign", "land"], what)
static func skin(what: String, L: Dictionary) -> ShaderMaterial:
	var stone := {"stone": Color("80719c"), "pale": Color("dccbd6"), "deep": Color("221444"), "moss": Color("46306e"), "moss2": Color("8a62b8"), "metal": Color("c98a34"), "bark": Color("6b3f98"), "rim": Color("ffd2a0"), "fresh": Color("c9a2ff"), "grown": -.62, "drop": 3.0, "foot": 18.0}
	var air := {"bob": .32, "rim_k": .55, "ground": 0.0, "drop": 60.0, "foot": 90.0}   # what is on its way up. Every place kept its colours
	return Lay.skin(me(), what, L, stone, {"rim": {"stone": Color("9c8aa8"), "pale": Color("ecdcd8"), "ground": .25}, "under": {"stone": Color("574488"), "pale": Color("8a74c0"), "deep": Color("1c1242"), "grown": -.40, "scale": .13, "carved": .5, "drop": 1.8, "foot": 14.0}, "air_own": air,
		"air_meadow": air.merged({"stone": Color("a08a86"), "pale": Color("ecd8bc"), "moss": Color("4e7a34"), "moss2": Color("a8b848"), "bark": Color("7a4a34"), "grown": -.20}), "air_ruins": air.merged({"stone": Color("7484b0"), "pale": Color("c2cce4"), "moss": Color("9c2c3a"), "moss2": Color("e0603a"), "grown": -.26}), "air_court": air.merged({"metal": Color("b4683c"), "stone": Color("6f6a9c")}),
		"air_wharf": air.merged({"stone": Color("7e94bc"), "pale": Color("e4f2fa"), "moss": Color("cfe6f4"), "moss2": Color("f6fcff"), "bark": Color("7a4a3a"), "grown": -.22}), "air_storm": air.merged({"metal": Color("a8683e")}), "air_bell": air.merged({"stone": Color("a08cae"), "pale": Color("ecd2cc"), "moss": Color("3c6a60"), "moss2": Color("7aa868"), "grown": -.36})})
static func breathe(focus: Vector3) -> void: Lay.breathe(me(), focus)
## All that has been taken sways in the storm. When the storm is over the air clears, and it sinks back down, slowly.
static func turn(W: Node3D, dt: float) -> void:
	if not W.here.node.has_meta("taken"): return   # it is still being built
	var n: Node3D = W.here.node.get_meta("taken")
	var t: float = n.get_meta("t", 0.0) + dt; n.set_meta("t", t); n.rotation.y = .035 * sin(t * .13); n.rotation.z = .012 * sin(t * .19); n.position.y = lerpf(n.position.y, -13.0, 1.0 - exp(-dt * .10)) if W.dawn else 0.0
	var clear: float = move_toward(n.get_meta("clear", 0.0), 1.0 if W.dawn else 0.0, dt * .45); if clear == n.get_meta("clear", -1.0): return
	n.set_meta("clear", clear); var haze: Color = (W.LOOKS[W.THRONE].haze as Color).lerp(Color("ffe2cc"), clear); for k: Array in Lay._skins: if k[0] == me(): Lay._skins[k].set_shader_parameter("haze", haze)

## Everything, as small jobs. out gets the sections: [the node, its floor].
static func jobs(W: Node3D, node: Node3D, L: Dictionary, land: Material, out: Array) -> Array:
	var todo: Array = []; var c := Craft.new(611); var S := Lay.Pile.new(me()); S.g.seed = 61; S.main = outline(); S.great = "seat"; S.great_at = SEAT
	for k in 7: todo.append(_floor.bind(node, k, L, out)); todo.append(_body.bind(k, L, land, out)); todo.append(_edge.bind(k, L, out))
	todo.append(_seat.bind(S, c, node)); todo.append(_taken.bind(node, L)); todo.append(_loose.bind(S)); todo.append(Lay.pour.bind(node, S, L)); todo.append(func() -> void: var m := MeshInstance3D.new(); m.mesh = c.done(); m.material_override = land; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(m); Yard.shine(node, c.lamps, [outline()], W._glow))
	return todo

static func _floor(node: Node3D, k: int, L: Dictionary, out: Array) -> void:
	var s: Dictionary = sections()[k]; var poly: PackedVector2Array = s.poly; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var list := Geometry2D.triangulate_polygon(poly)
	for i in range(0, list.size(), 3):
		var v: Array = [poly[list[i]], poly[list[i + 1]], poly[list[i + 2]]]; if (v[1] - v[0]).cross(v[2] - v[0]) < 0: v.reverse()
		for q: Vector2 in v: st.set_normal(Vector3.UP); st.set_uv(Vector2.ZERO); st.add_vertex(Vector3(q.x, 0, q.y))
	var n := Node3D.new(); node.add_child(n); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var g := ShaderMaterial.new(); g.shader = GROUND; g.set_shader_parameter("kind", 6); g.set_shader_parameter("court", SIZE); g.set_shader_parameter("paint", Isle.paint())
	for key in ["seam", "inlay"]: g.set_shader_parameter(key, L[key])
	g.set_shader_parameter("stone", L.floor); m.material_override = g; n.add_child(m); out.append([n, g])

## The rock under one section. You see it where it touches its neighbours, once they come apart: nothing but crystal. Outside, pieces of cliff hang in front of it.
static func _body(k: int, L: Dictionary, land: Material, out: Array) -> void:
	var s: Dictionary = sections()[k]; var poly: PackedVector2Array = s.poly; var c := Craft.new(620 + k); var mid := heart(poly) if k else Vector2.ZERO; var ring: Array = []; var hard: Array = []
	for i in poly.size():
		var a := poly[i]; var b := poly[(i + 1) % poly.size()]; var per := maxi(1, roundi(a.distance_to(b) / 1.5)); var outer: bool = i < int(s.rim) - 1
		for j in per: ring.append(a.lerp(b, float(j) / per)); hard.append(outer)
	var n := ring.size(); var levels: Array = [[0.0, 1.0], [-.34, 1.0], [-1.1, .985], [-2.6, .92], [-5.2, .70], [-8.6, .38], [-12.5, .05]] if k else [[0.0, 1.0], [-.30, 1.0], [-1.0, .97], [-2.4, .84], [-4.6, .58], [-7.0, .30], [-9.6, .03]]; var rows: Array = []
	for j in levels.size():
		var row: Array = []; for i in n: var o: Vector2 = ring[i] - mid; var u: float = levels[j][1] + (c.r(-.05, .05) if j > 2 else 0.0); var q := mid + o * u; row.append(Vector3(q.x, float(levels[j][0]) + (c.r(-.3, .3) * j * .4 if j > 2 else 0.0), q.y))
		rows.append(row)
	for j in levels.size() - 1:
		for i in n:
			var i2 := (i + 1) % n; var a: Vector3 = rows[j][i]; var side: Vector2 = (ring[i2] - ring[i]).orthogonal().normalized(); if side.dot(ring[i] - mid) < 0 and hard[i]: side = -side
			var way := Vector3(side.x, 0, side.y); if not hard[i]: var e: Vector2 = (ring[i] + ring[i2]) * .5; way = Vector3(e.x, 0, e.y).normalized() * (1.0 if k == 0 or e.length() > HUB + .1 else -1.0); if k and e.length() > HUB + .1: way = Vector3(side.x, 0, side.y); if way.dot(Vector3(e.x - mid.x, 0, e.y - mid.y)) < 0: way = -way
			var col: Color; var glow := 0.0
			if hard[i]: col = (L.rock as Color).lerp(L.low, clampf(j * .24, 0, 1)).darkened(.2)
			elif j == 0: col = GOLD; glow = .10
			else: col = VIOLET2.lerp(VIOLET, clampf(j * .22, 0, 1)); glow = .30 - j * .04; col = col.lightened(.10) if i % 2 == 0 else col.darkened(.16)
			if k == 0 and j > 2: col = col.lerp(L.low, .35)
			c.tri(a, rows[j][i2], rows[j + 1][i], c.tone(col, .07), way, glow); c.tri(rows[j][i2], rows[j + 1][i2], rows[j + 1][i], c.tone(col, .07), way, glow)
	if k == 0: for i in 7: var a := TAU * i / 7.0; c.crystal(Vector3(cos(a) * 1.7, -3.0, sin(a) * 1.7), .55, 4.6 + c.r(-1, 1), Vector3(cos(a) * .35, -2.4, sin(a) * .35), VIOLET2, 5, .4)
	else:   # crystal grows out between the stones, and hangs down like ice
		for i in ring.size(): if hard[i] and (i * 7 + k * 3) % 5 == 0: var o: Vector2 = (ring[i] as Vector2).normalized(); var e := Vector2(-o.y, o.x); for j in 3: var long: float = [2.6, 1.5, 1.0][j] * c.r(.75, 1.25); var w: Vector2 = ring[i] + o * [.42, .52, .36][j] + e * ([0.0, .42, -.38][j] as float); c.crystal(Vector3(w.x, -.85, w.y), [.24, .17, .14][j], long, Vector3(o.x * .12 + e.x * [0.0, .2, -.2][j], -PI + .10, o.y * .12 + e.y * [0.0, .2, -.2][j]), VIOLET.lerp(VIOLET2, [.55, .85, .35][j]), 5, .34)
	if k == 2: _jewel(c, Vector3(0, .02, SIZE.y + 1.05))
	var m := MeshInstance3D.new(); m.mesh = c.done(); m.material_override = land; out[k][0].add_child(m)
static func _jewel(c: RefCounted, p: Vector3) -> void:   # the stone in the sign at the front
	var m := p + Vector3(0, -.62, .02); for q: Array in [[Vector3(-.62, 0, 0), Vector3(0, .62, 0), VIOLET2.lightened(.35)], [Vector3(0, .62, 0), Vector3(.62, 0, 0), VIOLET2], [Vector3(.62, 0, 0), Vector3(0, -.62, 0), VIOLET], [Vector3(0, -.62, 0), Vector3(-.62, 0, 0), VIOLET2.darkened(.12)]]: c.tri(m + q[0], m + q[1], m + Vector3(0, 0, .30), q[2], Vector3.BACK, .55)

## The frame of one section: stones with a band of gold, the clasps, and the cliff. Low in front, so it never hides anyone.
static func _edge(k: int, L: Dictionary, out: Array) -> void:
	if k == 0: return
	var s: Dictionary = sections()[k]; var poly: PackedVector2Array = s.poly; var last := int(s.rim) - 1; var S := Lay.Pile.new(me()); S.g.seed = 70 + k; var line: Array = []; var long := 0.0
	for i in last: line.append([poly[i], poly[i + 1], long, poly[i].distance_to(poly[i + 1])]); long += poly[i].distance_to(poly[i + 1])
	var on := func(d: float) -> Array:   # where the edge is after d metres, and which way is out
		for q: Array in line: if d <= q[2] + q[3] + .001: var o: Vector2 = (q[1] - q[0]).orthogonal().normalized(); o = -o if o.dot(q[0]) < 0 else o; return [(q[0] as Vector2).lerp(q[1], (d - q[2]) / q[3]), o]
		return [line[-1][1], Vector2.UP]
	var n := roundi((long - 1.9) / 2.9); var step := (long - 1.9) / n
	for i in n: var q: Array = on.call(.95 + (i + .5) * step); var o: Vector2 = q[1]; var up := .10 if q[0].y < 3.0 else .0; S.add("rim", "frame%d" % (1 if (i * 5 + k * 3) % 4 == 1 else 0), Lay.at(Vector3(q[0].x + o.x * .50, up, q[0].y + o.y * .50), atan2(o.x, o.y) + S.g.randf_range(-.02, .02), 1.0, Vector3(S.g.randf_range(-1.5, 1.5), 0, S.g.randf_range(-1.5, 1.5))) * Transform3D(Basis.from_scale(Vector3(step / 2.92, 1, 1)), Vector3.ZERO))
	for e in 2: var q: Array = on.call(.02 if e == 0 else long - .02); var o: Vector2 = q[1]; S.add("rim", "clasp%d" % (1 - e), Lay.at(Vector3(q[0].x + o.x * .56, .10 if q[0].y < 3.0 else .02, q[0].y + o.y * .56), atan2(o.x, o.y)))
	n = maxi(1, roundi((long - .4) / 3.7)); step = (long - .4) / n
	for i in n: var q: Array = on.call(.2 + (i + .5) * step); var o: Vector2 = q[1]; S.add("under", "cliff%d" % (S.g.randi() % 3), Lay.at(Vector3(q[0].x - o.x * .06, S.g.randf_range(-.55, -.40), q[0].y - o.y * .06), atan2(o.x, o.y), 1.0) * Transform3D(Basis.from_scale(Vector3(step / 4.4, S.g.randf_range(.85, 1.1), .8)), Vector3.ZERO))
	if k == 2: S.add("rim", "sign", Lay.at(Vector3(0, .02, SIZE.y + 1.05)))
	Lay.pour(out[k][0], S, L)

# --- what stands behind him

## The seat, on a rock of its own. The light of the storm falls through the round window in its back.
static func _seat(S: Lay.Pile, c: RefCounted, node: Node3D) -> void:
	var X := Lay.at(SEAT, 0.0, 1.22); S.add("stone", "seat", X); S.add("air_own", "torn", X * Transform3D(Basis(Vector3.BACK, -.24), Vector3(5.6, 1.4, .2)))
	for q: Array in [["isle7", Vector3(0, -.75, 1.0), 2.55, .2], ["isle5", Vector3(-9.5, -2.0, 1.4), 1.6, 1.0], ["isle6", Vector3(9.6, -2.6, .8), 1.6, 2.0]]: S.add("under", q[0], X * Lay.at(q[1], q[3], q[2]))
	for i in 6: S.add("under", "cliff%d" % (i % 3), X * Lay.at(Vector3(-9.0 + 3.6 * i, -1.6, 6.8 - absf(i - 2.5) * .7), (i - 2.5) * .16, 1.55))
	for q: Array in [[Vector3(-8.6, -.4, 4.2), 2.4], [Vector3(8.4, -.6, 3.6), 2.0], [Vector3(6.2, 5.0, -.4), 1.6], [Vector3(-3.6, .9, 5.4), 1.1], [Vector3(4.4, 1.3, 4.6), 1.3]]: c.cluster(X * (q[0] as Vector3), q[1], VIOLET2, 6, .42)
	c.lamps.append([X * Vector3(0, 12.3, -3.0), 0.0, Color(.45, .85, 1.0), .55, 7.5]); c.lamps.append([X * Vector3(0, 5.4, .6), 0.0, VIOLET2, .34, 7.0])

## The two arms of the storm: near and low outside, high and small in the middle.
static func _taken(node: Node3D, L: Dictionary) -> void:
	var S := Lay.Pile.new(me()); S.g.seed = 67; var n := Node3D.new(); node.add_child(n); node.set_meta("taken", n)
	for q: Array in [["air_meadow", "far_tree", Vector3(-25.5, -9.5, -19.0), .5, 1.0, -9], ["air_meadow", "far_tower", Vector3(-35.0, -5.0, -38.0), .3, 1.15, -13], ["air_ruins", "far_gate", Vector3(-29.0, 4.0, -58.0), .35, 1.2, -17], ["air_court", "gear1", Vector3(-15.5, 7.5, -40.0), .6, 1.5, -24], ["air_storm", "rib2", Vector3(-21.0, 15.5, -66.0), .8, 2.0, -40], ["air_own", "far_castle", Vector3(-8.0, 22.0, -92.0), .2, .95, -14],
		["air_wharf", "far_ship", Vector3(25.5, -8.0, -21.0), -.5, .95, 11], ["air_wharf", "far_light", Vector3(34.5, -4.0, -40.0), -.2, 1.1, 14], ["air_bell", "far_bell", Vector3(27.5, 5.5, -60.0), -.4, 1.15, 18], ["air_own", "far_castle", Vector3(17.5, 11.0, -74.0), -.3, 1.0, 15]]:
		S.add(q[0], q[1], Lay.at(q[2], q[3], q[4], Vector3(S.g.randf_range(-5, 5), 0, q[5])))
	for i in 34:   # and between them, whatever else there was
		var k := (i + S.g.randf()) / 34.0; var side := -1.0 if i % 2 else 1.0; var a := lerpf(.10, 1.5, k); var p := Vector3(side * (34.0 * cos(a) + 3.0) + S.g.randf_range(-3, 3), lerpf(-9.0, 21.0, k * k * .6 + k * .4) + S.g.randf_range(-2.5, 2.5), -20.0 - 66.0 * k + S.g.randf_range(-5, 5)); S.add("air_own" if i % 3 else ["air_meadow", "air_ruins", "air_bell"][i % 9 / 3], ["isle0", "isle1", "isle2", "isle3", "isle4", "frame1"][S.g.randi() % 6], Lay.at(p, S.g.randf() * TAU, S.g.randf_range(.45, 1.15), Vector3(S.g.randf_range(-40, 40), 0, -side * S.g.randf_range(-10, 50))))
	Lay.pour(n, S, L)
## Stones that have just come loose, near the floor.
static func _loose(S: Lay.Pile) -> void:
	for i in 22:
		var a := S.g.randf_range(PI * .95, TAU * 1.05); var d := S.g.randf_range(1.22, 1.6); var p := Vector3(cos(a) * SIZE.x * d, S.g.randf_range(-5.5, 1.0), sin(a) * SIZE.y * d - 1.5); if absf(p.x) < 10.0 and p.z > -20.0: p = Vector3(signf(p.x + .01) * (10.5 + absf(p.x) * .4), p.y - 1.5, p.z - 2.0)
		S.add("air_own", ["frame0", "frame1", "isle0", "isle2", "isle3"][S.g.randi() % 5], Lay.at(p, S.g.randf() * TAU, S.g.randf_range(.28, .62), Vector3(S.g.randf_range(-40, 40), 0, S.g.randf_range(-40, 40))))

# --- the rest of the place

static func stone(c: RefCounted, node: Node3D, i: int, q: Array, L: Dictionary) -> void: Ruins.stone(c, node, i, q, L)
## Far away: more of the same. All of it leans toward the eye.
static func far(W: Node3D, depth: int, i: int, L: Dictionary) -> Array:
	match i % 5:
		0: return [Lay.distant(W, me(), depth, [["far_castle", Lay.at(Vector3.ZERO, 0.0, .50, Vector3(6, 0, 5))]], [], L), 0.0]
		1: return [Lay.distant(W, me(), depth, [["far_gate", Lay.at(Vector3.ZERO, .2, .72, Vector3(8, 0, -9))]], [], L), 0.0]
		2: return [Lay.distant(W, me(), depth, [["far_bell", Lay.at(Vector3(-1.5, 0, 0), .5, .72, Vector3(0, 0, 8))], ["isle5", Lay.at(Vector3(4.4, 2.5, 1.0), .4, .7, Vector3(20, 0, -14))]], [], L), 0.6]
		3: return [Lay.distant(W, me(), depth, [["far_tower", Lay.at(Vector3.ZERO, 0.0, .80, Vector3(5, 0, -7))], ["isle6", Lay.at(Vector3(-4.6, -3.0, 1.4), .3, .8, Vector3(-12, 0, 10))]], [], L), 0.0]
		_: return [Lay.distant(W, me(), depth, [["isle7", Lay.at(Vector3.ZERO, .4, .95, Vector3(14, 0, 12))], ["isle5", Lay.at(Vector3(3.8, 4.2, .5), .4, .6, Vector3(-18, 0, -22))]], [], L), 0.0]
