extends RefCounted
## Where Aurelion waits: a round floor of pale stone in a frame of gold, cut by six seams of violet crystal, high up under the eye of the storm.
## It is built as seven sections that fit together without a gap: a disc in the middle and six wedges. In the last phase they come apart and drift.
## c is the block builder of craft.gd; L the colours of the place. Every section is laid out as seen from the middle of the floor, so the pattern goes along when it moves.

const Craft := preload("res://craft.gd"); const Yard := preload("res://yard.gd"); const Belfry := preload("res://belfry.gd"); const GROUND := preload("res://ground.gdshader")
const SIZE := Vector2(15.6, 11.4); const HUB := 3.7                  # half width and depth of the floor, and how wide the disc in the middle is
const SEAMS := [0.0, 48.0, 132.0, 180.0, 228.0, 312.0]               # which way the seams run. 90 is toward the camera
const GOLD := Color("c98a34"); const GOLD2 := Color("f0bf62"); const DARK := Color("7d4d2a"); const VIOLET := Color("7a3cf0"); const VIOLET2 := Color("b184ff"); const TEAL := Color("2f8f98"); const ROOF := Color("8a4fa6"); const CREAM := Color("b59c9c")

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

## Everything, as small jobs. out gets the sections: [the node, its floor].
static func jobs(W: Node3D, node: Node3D, L: Dictionary, land: Material, out: Array) -> Array:
	var todo: Array = []
	for k in 7: todo.append(_floor.bind(node, k, L, out)); todo.append(_body.bind(k, L, land, out))
	var c := Craft.new(611); todo.append(_castle_isle.bind(c, L)); todo.append(_gate_isle.bind(c, L)); todo.append(_bridges.bind(c, L)); todo.append(_towers.bind(c, L)); todo.append(_rubble.bind(c, L)); todo.append(func() -> void: var m := MeshInstance3D.new(); m.mesh = c.done(); m.material_override = land; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(m))
	return todo

static func _floor(node: Node3D, k: int, L: Dictionary, out: Array) -> void:
	var s: Dictionary = sections()[k]; var poly: PackedVector2Array = s.poly; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var list := Geometry2D.triangulate_polygon(poly)
	for i in range(0, list.size(), 3):
		var v: Array = [poly[list[i]], poly[list[i + 1]], poly[list[i + 2]]]; if (v[1] - v[0]).cross(v[2] - v[0]) < 0: v.reverse()
		for q: Vector2 in v: st.set_normal(Vector3.UP); st.set_uv(Vector2.ZERO); st.add_vertex(Vector3(q.x, 0, q.y))
	var n := Node3D.new(); node.add_child(n); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var g := ShaderMaterial.new(); g.shader = GROUND; g.set_shader_parameter("kind", 6); g.set_shader_parameter("court", SIZE)
	for key in ["stone", "seam", "inlay"]: g.set_shader_parameter(key, L[key])
	m.material_override = g; n.add_child(m); out.append([n, g])

## The rock under one section. Outside: a rim of cut stone with gold on it, broken pillars, and crystal running down the wall. Where it touches its neighbours: nothing but crystal.
static func _body(k: int, L: Dictionary, land: Material, out: Array) -> void:
	var s: Dictionary = sections()[k]; var poly: PackedVector2Array = s.poly; var c := Craft.new(620 + k); var mid := heart(poly) if k else Vector2.ZERO; var stone: Color = L.stone; var ring: Array = []; var hard: Array = []
	for i in poly.size():
		var a := poly[i]; var b := poly[(i + 1) % poly.size()]; var per := maxi(1, roundi(a.distance_to(b) / 1.5)); var outer: bool = i < int(s.rim) - 1
		for j in per: ring.append(a.lerp(b, float(j) / per)); hard.append(outer)
	var n := ring.size(); var levels: Array = [[0.0, 1.0], [-.34, 1.0], [-1.1, .995], [-2.6, .95], [-5.2, .74], [-8.6, .42], [-12.5, .05]] if k else [[0.0, 1.0], [-.30, 1.0], [-1.0, .97], [-2.4, .84], [-4.6, .58], [-7.0, .30], [-9.6, .03]]; var rows: Array = []
	for j in levels.size():
		var row: Array = []; for i in n: var o: Vector2 = ring[i] - mid; var u: float = levels[j][1] + (c.r(-.05, .05) if j > 2 else 0.0); var q := mid + o * u; row.append(Vector3(q.x, float(levels[j][0]) + (c.r(-.3, .3) * j * .4 if j > 2 else 0.0), q.y))
		rows.append(row)
	for j in levels.size() - 1:
		for i in n:
			var i2 := (i + 1) % n; var a: Vector3 = rows[j][i]; var side: Vector2 = (ring[i2] - ring[i]).orthogonal().normalized(); if side.dot(ring[i] - mid) < 0 and hard[i]: side = -side
			var way := Vector3(side.x, 0, side.y); if not hard[i]: var e: Vector2 = (ring[i] + ring[i2]) * .5; way = Vector3(e.x, 0, e.y).normalized() * (1.0 if k == 0 or e.length() > HUB + .1 else -1.0); if k and e.length() > HUB + .1: way = Vector3(side.x, 0, side.y); if way.dot(Vector3(e.x - mid.x, 0, e.y - mid.y)) < 0: way = -way
			var col: Color; var glow := 0.0
			if hard[i] and j == 0: col = stone.darkened(.10)
			elif hard[i]: col = (L.rock as Color).lerp(L.low, clampf((j - 1) * .24, 0, 1)); col = col.lightened(.10) if (i / 2) % 2 == 0 else col.darkened(.10)
			elif j == 0: col = GOLD; glow = .10
			else: col = VIOLET2.lerp(VIOLET, clampf(j * .22, 0, 1)); glow = .30 - j * .04; col = col.lightened(.10) if i % 2 == 0 else col.darkened(.16)
			if k == 0 and j > 2: col = col.lerp(L.low, .35)
			c.tri(a, rows[j][i2], rows[j + 1][i], c.tone(col, .07), way, glow); c.tri(rows[j][i2], rows[j + 1][i2], rows[j + 1][i], c.tone(col, .07), way, glow)
	if k: _rim(c, s, k, L)
	else: for i in 7: var a := TAU * i / 7.0; c.crystal(Vector3(cos(a) * 1.7, -3.0, sin(a) * 1.7), .55, 4.6 + c.r(-1, 1), Vector3(cos(a) * .35, -2.4, sin(a) * .35), VIOLET2, 5, .4)
	var m := MeshInstance3D.new(); m.mesh = c.done(); m.material_override = land; out[k][0].add_child(m)

## The frame. Low in front, so it never hides anyone: the floor is level with the top of it there.
static func _rim(c: RefCounted, s: Dictionary, k: int, L: Dictionary) -> void:
	var poly: PackedVector2Array = s.poly; var stone: Color = L.stone; var pts: Array = []; var last := int(s.rim) - 1
	for i in last: var per := maxi(1, roundi(poly[i].distance_to(poly[i + 1]) / 1.45)); for j in per: pts.append([poly[i].lerp(poly[i + 1], (j + .5) / per), poly[i + 1] - poly[i], poly[i].distance_to(poly[i + 1]) / per])
	for i in pts.size():
		var q: Array = pts[i]; var t: Vector2 = (q[1] as Vector2).normalized(); var o := t.orthogonal(); if o.dot(q[0]) < 0: o = -o
		var b := Basis(Vector3(o.x, 0, o.y), Vector3.UP, Vector3(o.x, 0, o.y).cross(Vector3.UP)); var p := Vector3(q[0].x, 0, q[0].y) + Vector3(o.x, 0, o.y) * .42; var back: bool = q[0].y < 3.0; var h := .20 if back else .06; var gone: bool = c.r(0, 1) < .13 and i > 0 and i < pts.size() - 1
		if gone: c.slab(p + Vector3(0, -.34, 0), Vector3(.7, .4, float(q[2]) * .8), b * Basis(Vector3.UP, c.r(-.3, .3)), stone.darkened(.14), .08, .12)
		else:
			c.slab(p + Vector3(0, h - .32, 0), Vector3(.92, .64, float(q[2]) * .985), b, (stone.lightened(.06) if i % 2 else stone.darkened(.04)), .03, .12)
			if i % 5 != 2: c.slab(p + b * Vector3(.34, h + .02, 0), Vector3(.30, .16, float(q[2]) * 1.0), b, GOLD, .0, .2, .06); c.slab(p + b * Vector3(.49, h - .30, 0), Vector3(.10, .22, float(q[2]) * .98), b, GOLD2, .0, .2, .08)
		# the wall: blocks and broken pillars, and between them crystal that runs down like water
		var w := p + b * Vector3(.05, 0, 0); var pick: int = (i * 7 + k * 3) % 5
		if pick == 0 or pick == 3: for u: float in [-.30, .28]: var deep: float = c.r(2.2, 5.2); c.slab(w + b * Vector3(c.r(-.1, .12), -.6 - deep * .5, u * q[2]), Vector3(.52, deep, c.r(.30, .46)), b, c.tone(VIOLET2 if u > 0 else VIOLET, .1), .02, .2, .42)
		else: var deep: float = c.r(1.0, 3.6); c.slab(w + b * Vector3(c.r(-.08, .2), -.62 - deep * .5, 0), Vector3(.9, deep, float(q[2]) * c.r(.78, .98)), b, c.tone(L.rock.lerp(stone, .30 if pick == 1 else .08), .10), .05, .10); if pick == 1: c.slab(w + b * Vector3(.16, -.80, 0), Vector3(.9, .30, float(q[2]) * .9), b, stone.darkened(.08), .04, .12)
	# a bracket of gold where a seam reaches the rim, half of it on each side
	for e in 2:
		var v: Vector2 = poly[0] if e == 0 else poly[last]; var t: Vector2 = ((poly[1] - poly[0]) if e == 0 else (poly[last - 1] - poly[last])).normalized(); var o := t.orthogonal(); if o.dot(v) < 0: o = -o
		var x := Vector3(o.x, 0, o.y); var z := Vector3(t.x, 0, t.y); var b := Basis(x, Vector3.UP, x.cross(Vector3.UP)); var p := Vector3(v.x, 0, v.y) + x * .62; var h := .34 if v.y < 3.0 else .12
		c.slab(p + z * .66 + Vector3(0, h - .28, 0), Vector3(1.02, .66, 1.26), b, GOLD, .0, .12, .05); c.slab(p + z * .70 + Vector3(0, h + .10, 0), Vector3(.66, .14, .86), b, GOLD2, .0, .2, .10); c.slab(p + x * .30 + z * .40 + Vector3(0, -1.10, 0), Vector3(.34, 1.7, .70), b, GOLD, .0, .12, .05); c.slab(p + x * .26 + z * .98 + Vector3(0, -.82, 0), Vector3(.28, .9, .40), b, DARK, .0, .16); c.slab(p + x * .30 + z * .22 + Vector3(0, -2.5, 0), Vector3(.30, 2.6, .34), b, VIOLET2, .0, .2, .55)
	if k == 2: _jewel(c, Vector3(0, 0, SIZE.y + .60))

## In front: a great diamond in gold, as the sign of the place.
static func _jewel(c: RefCounted, p: Vector3) -> void:
	for s: float in [-1, 1]: for q: Array in [[.62, -.10, .5], [.62, -1.02, -.5]]: c.slab(p + Vector3(s * q[0], q[1], .10), Vector3(1.55, .26, .34), Basis(Vector3.BACK, -s * float(q[2])), GOLD2, .0, .2, .08)
	for s: float in [-1, 1]: c.slab(p + Vector3(s * 1.95, .02, 0), Vector3(1.5, .34, .52), Basis(Vector3.BACK, s * .10), GOLD, .0, .2, .06)
	c.slab(p + Vector3(0, -.56, -.02), Vector3(1.0, 1.0, .30), Basis(Vector3.BACK, PI * .25), DARK, .0, .1)
	for q: Array in [[Vector3(-.42, 0, 0), Vector3(0, .62, 0), VIOLET2.lightened(.35)], [Vector3(0, .62, 0), Vector3(.42, 0, 0), VIOLET2], [Vector3(.42, 0, 0), Vector3(0, -.62, 0), VIOLET], [Vector3(0, -.62, 0), Vector3(-.42, 0, 0), VIOLET2.darkened(.12)]]: var m := p + Vector3(0, -.56, .16); c.tri(m + q[0], m + q[1], m + Vector3(0, 0, .26), q[2], Vector3.BACK, .55)

# --- what hangs in the air round it

## A piece of rock with something on it, and water falling off if there is any.
static func isle(c: RefCounted, p: Vector3, rx: float, rz: float, deep: float, L: Dictionary, water := 0.0) -> void:
	for i in 11:
		var a: float = TAU * i / 11.0 + c.r(-.2, .2); var u: float = c.r(.45, .85) if i % 3 else c.r(.0, .4); c.column(p + Vector3(cos(a) * rx * u, 0, sin(a) * rz * u), c.r(.32, .48) * (rx + rz) * .5, c.r(-.35, .02), -deep * c.r(.45, 1.0) * (1.15 - u * .7), 7, .16, (L.stone as Color).lerp(L.lid, .4), L.rock, L.low, .14)
	if absf(water) > 0: var w := .34 * rz; var x := p.x + water * rx; var z := p.z + rz * .92; for k in 5: var y0 := p.y - .1 - k * 2.6; var y1 := y0 - 2.6; c.quad(Vector3(x - w, y0, z), Vector3(x + w, y0, z), Vector3(x + w * 1.08, y1, z + .12), Vector3(x - w * 1.08, y1, z + .12), (L.fluid as Color).darkened(.18).lerp(Color.WHITE, .08 * k), Vector3.BACK, .18); c.quad(Vector3(x - w * .5, y0, z + .02), Vector3(x - w * .05, y0, z + .02), Vector3(x + w * .05, y1, z + .14), Vector3(x - w * .55, y1, z + .14), Color(.80, .95, 1.0), Vector3.BACK, .3)

static func spire(c: RefCounted, p: Vector3, r: float, h: float, L: Dictionary, roof := 1.0) -> void:
	var w: Color = CREAM.lerp(L.stone, .25); c.turned(p, [[r * 1.10, 0, w.darkened(.12)], [r, h * .12, w], [r * .92, h, w.lightened(.05)], [r * 1.22, h + r * .3, w.lightened(.10)], [r * 1.22, h + r * .75, w]], 7, .3); c.turned(p + Vector3(0, h + r * .7, 0), [[r * 1.18, 0, ROOF.darkened(.10)], [0, r * 4.4 * roof, ROOF.lightened(.15)]], 7, .3)
	c.slab(p + Vector3(0, h * .62, r * .86), Vector3(r * .34, r * .95, .1), Basis(), Color(1.0, .86, .55), .0, .1, .8)

static func _castle(c: RefCounted, p: Vector3, s: float, L: Dictionary) -> void:
	var w := CREAM.lerp(L.stone, .25); c.slab(p + Vector3(0, 1.1, 0) * s, Vector3(5.4, 2.2, 3.4) * s, Basis(), w, .02, .05); for k in 6: c.slab(p + Vector3(-2.4 + k * .96, 2.36, 1.5) * s, Vector3(.5, .42, .4) * s, Basis(), w.lightened(.08), .02, .1)
	c.slab(p + Vector3(.2, 2.9, -.5) * s, Vector3(2.7, 2.8, 2.0) * s, Basis(), w.lightened(.03), .02, .05); c.slab(p + Vector3(0, .85, 1.74) * s, Vector3(.95, 1.7, .12) * s, Basis(), Color("4a2f6a"), .0, .1); for x: float in [-1.7, 1.75]: c.slab(p + Vector3(x, 1.25, 1.74) * s, Vector3(.42, .8, .1) * s, Basis(), Color(1.0, .84, .55), .0, .1, .7)
	for q: Array in [[-2.7, 1.5, .52, 3.0], [2.7, 1.5, .52, 2.7], [-1.5, -.4, .50, 4.5], [1.75, -.5, .54, 5.2], [.2, -.9, .66, 6.8], [-2.8, -1.2, .46, 3.5], [2.9, -1.3, .48, 3.9], [.9, .5, .34, 4.9]]: spire(c, p + Vector3(q[0], 0, q[1]) * s, q[2] * s, q[3] * s, L)

static func _castle_isle(c: RefCounted, L: Dictionary) -> void:
	var p := Vector3(17.0, -7.6, -30.0); isle(c, p, 4.6, 3.2, 9.0, L, -.35); _castle(c, p, .84, L); for s: float in [-1, 1]: c.leaves(p + Vector3(s * 3.9, .1, 1.8), .8, .7, L.leaf, 6)
	var q := Vector3(23.0, -9.0, -19.0); isle(c, q, 3.0, 2.2, 6.0, L, .3); _castle(c, q, .55, L)
static func _gate_isle(c: RefCounted, L: Dictionary) -> void:   # what is left of a great gate, with the sign of the king on it, and an aqueduct that leads nowhere
	var p := Vector3(-16.5, -5.6, -24.0); isle(c, p, 4.4, 3.0, 8.0, L); var b := Basis(Vector3.UP, .30); var w := CREAM.lerp(L.stone, .35)
	for x: float in [-1.9, 1.4]: var y := 0.0; while y < (6.4 if x < 0 else 7.6): var s: float = c.r(.8, 1.2); c.slab(p + b * Vector3(x, y + s * .5, 0), Vector3(1.25, s, 1.3), b, c.tone(w, .06), .03, .08); y += s
	c.slab(p + b * Vector3(-.2, 6.2, 0), Vector3(4.2, .9, 1.2), b, w.lightened(.05), .02, .08); c.slab(p + b * Vector3(.2, 5.4, .3), Vector3(2.4, .3, .5), b, GOLD, .0, .2, .06); c.slab(p + b * Vector3(1.4, 7.9, 0), Vector3(1.6, .5, 1.6), b, w.lightened(.10), .04, .12)
	_flag(c, p + b * Vector3(-.25, 5.2, .5), b, 1.5, 3.0); Belfry.arcade(c, p + Vector3(6.6, -1.6, 1.0), Basis(Vector3.UP, .12), 3, 2.3, L)
static func _flag(c: RefCounted, p: Vector3, b: Basis, w: float, h: float) -> void:
	var v := Color("6b2fc0"); c.quad(p + b * Vector3(-w * .5, 0, 0), p + b * Vector3(w * .5, 0, 0), p + b * Vector3(w * .5, -h, .15), p + b * Vector3(-w * .5, -h, .15), v, Vector3.BACK, .10); for s: float in [-1, 1]: c.tri(p + b * Vector3(s * w * .5, -h, .15), p + b * Vector3(0, -h, .15), p + b * Vector3(s * w * .25, -h - .6, .2), v.darkened(.1), Vector3.BACK, .1); c.quad(p + b * Vector3(s * w * .42 - .05, -.1, .03), p + b * Vector3(s * w * .42 + .05, -.1, .03), p + b * Vector3(s * w * .42 + .05, -h, .18), p + b * Vector3(s * w * .42 - .05, -h, .18), GOLD2, Vector3.BACK, .1)
	var m := p + b * Vector3(0, -h * .48, .14); for q: Array in [[0.0, .62], [PI * .5, .40]]: var d := Vector3(sin(q[0]), cos(q[0]), 0) * float(q[1]); var e := Vector3(cos(q[0]), -sin(q[0]), 0) * .13; c.tri(m + b * d, m + b * e, m - b * e, GOLD2, Vector3.BACK, .25); c.tri(m - b * d, m + b * e, m - b * e, GOLD2, Vector3.BACK, .25)
static func _bridges(c: RefCounted, L: Dictionary) -> void:
	var p := Vector3(-21.5, -7.0, -12.0); isle(c, p, 2.6, 2.0, 6.0, L, .2); spire(c, p + Vector3(-.6, 0, -.2), .8, 2.8, L); Belfry.arcade(c, p + Vector3(4.2, -.6, .3), Basis(Vector3.UP, -.05), 2, 2.0, L)
	var q := Vector3(20.5, -7.4, -11.0); isle(c, q, 2.4, 2.0, 5.5, L); Belfry.arcade(c, q + Vector3(-2.4, .1, .2), Basis(Vector3.UP, .16), 3, 2.3, L); spire(c, q + Vector3(1.6, 0, -.2), .62, 3.2, L)
static func _towers(c: RefCounted, L: Dictionary) -> void:
	for q: Array in [[-9.0, -10.4, -40.0, .9], [-25.0, -9.0, -36.0, 1.2], [9.0, -12.0, -48.0, 1.0], [27.0, -11.0, -44.0, 1.4]]: var p := Vector3(q[0], q[1], q[2]); var s: float = q[3]; isle(c, p, 2.2 * s, 1.7 * s, 5.0 * s, L, .1); spire(c, p, .75 * s, 3.6 * s, L); spire(c, p + Vector3(1.1, 0, .3) * s, .42 * s, 2.0 * s, L); spire(c, p + Vector3(-1.05, 0, .2) * s, .38 * s, 1.5 * s, L)
static func _rubble(c: RefCounted, L: Dictionary) -> void:   # stones the storm has torn loose
	for i in 34:
		var a: float = c.r(PI * .98, TAU * 1.02); var d: float = c.r(1.12, 1.75); var p := Vector3(cos(a) * SIZE.x * d, c.r(-6.5, 2.0), sin(a) * SIZE.y * d - 2.0); var s: float = c.r(.2, .62); if absf(p.x) < 9.0 and p.z > -22.0: p.z -= 14.0
		if i % 4 == 0: c.at = Transform3D(Basis(Vector3(c.r(-1, 1), 1, c.r(-1, 1)).normalized(), c.r(0, TAU)), p); c.turned(Vector3.ZERO, [[0, -s, TEAL.darkened(.1), .3], [s * .5, 0, TEAL.lightened(.2), .3], [0, s, TEAL.lightened(.45), .4]], 4); c.at = Transform3D()
		else: c.slab(p, Vector3(s * c.r(.8, 1.4), s, s * c.r(.7, 1.2)), Basis(Vector3(c.r(-1, 1), 1, c.r(-1, 1)).normalized(), c.r(0, TAU)), c.tone((L.rock as Color).lerp(L.stone, c.r(0, .6)), .1), .16, .10)

## Far away: castles, aqueducts and towers on their own rocks, with water falling out of them into the clouds.
static func far(c: RefCounted, L: Dictionary, i: int, s: float) -> void:
	isle(c, Vector3.ZERO, 3.4 * s, 2.8 * s, 11.0 * s, L, [-.3, .4, .1, 0.0][i])
	match i:
		0: _castle(c, Vector3.ZERO, .78 * s, L)
		1: Belfry.arcade(c, Vector3(0, -.1, .2) * s, Basis(), 3, 2.6 * s, L); spire(c, Vector3(-3.2, 0, 0) * s, .7 * s, 3.6 * s, L)
		2: spire(c, Vector3.ZERO, .95 * s, 5.4 * s, L); spire(c, Vector3(1.6, 0, .4) * s, .55 * s, 3.0 * s, L); spire(c, Vector3(-1.4, 0, .5) * s, .48 * s, 2.3 * s, L)
		_: Belfry.tower(c, Vector3(.6, 0, -.3) * s, 4.0 * s, L); Belfry.arcade(c, Vector3(-2.0, -.2, .8) * s, Basis(Vector3.UP, .3), 1, 2.4 * s, L)
