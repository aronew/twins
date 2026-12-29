extends RefCounted
## What people built on the Lantern Wharf: the dark deck in the snow, its railing, lanterns and pines. (The wreck, the ice and the rest are in dock.gd.)
## c is the builder (craft.gd). Lights go into c.lamps: [where, how wide the pool is, colour, how strong, whether it falls on the floor].

const PLANK := .62   # how wide a plank is (yard.gdshader knows it too)
const Level := preload("res://level.gd")
const WOOD := Color("412c42"); const WOOD2 := Color("5d4150"); const IRON := Color("2b2a4a"); const ROPE := Color("8a6248"); const GLOW := Color("ffb866"); const WARM := Color(1.0, .42, .20)
const PINES := [Color("4bb6e6"), Color("7a78f2"), Color("3496b4"), Color("5686f0"), Color("9a86f6")]

# --- the wharf

## A heap of snow.
static func snow(c: RefCounted, p: Vector3, r: float, h: float, L: Dictionary) -> void:
	c.turned(p, [[r, -.06, L.snow.darkened(.10)], [r * .90, h * .42, L.snow.darkened(.03)], [r * .58, h * .86, L.snow], [0, h, L.snow]], 8, c.r(0, 6))

static func lantern(c: RefCounted, p: Vector3, s := 1.0, pool := 3.4) -> void:
	c.turned(p, [[0, .36 * s, IRON], [.07 * s, .32 * s, IRON], [.21 * s, .22 * s, IRON], [.17 * s, .19 * s, IRON], [.15 * s, .17 * s, GLOW, 1.0], [.19 * s, 0, GLOW, 1.0], [.15 * s, -.17 * s, GLOW, 1.0], [.17 * s, -.19 * s, IRON], [.12 * s, -.26 * s, IRON], [0, -.27 * s, IRON]], 8)
	for i in 4: var a := TAU * (i + .5) / 4; c.slab(p + Vector3(cos(a), 0, sin(a)) * .19 * s, Vector3(.035, .40, .035) * s, Basis(Vector3.UP, -a), IRON, .0, .1)
	c.lamps.append([p, pool, WARM, .52, 1.35 * s])

static func rope(c: RefCounted, a: Vector3, b: Vector3, sag: float, w := .05) -> void:
	var pts: Array = []; var r: Array = []; var n := 5; for i in n + 1: var u := float(i) / n; pts.append(a.lerp(b, u) - Vector3(0, sag * 4 * u * (1 - u), 0)); r.append(w)
	c.pipe(pts, r, ROPE, 4)

static func pines(c: RefCounted, p: Vector3, h: float, L: Dictionary, n := 3) -> void:
	for i in n: var a: float = c.r(0, TAU) + TAU * i / n; var k: float = h * (1.0 if i == 0 else c.r(.55, .8)); var d: float = 0.0 if i == 0 else h * c.r(.26, .36); c.pine(p + Vector3(cos(a) * d, -.05, sin(a) * d * .8), k, PINES[c.rng.randi() % PINES.size()], L.snow)
	snow(c, p + Vector3(.2, 0, .3), h * .26, .24, L)

## Which way the slabs or planks run.
static func turn(poly: PackedVector2Array, l: int) -> float: return (.35 if l == 3 else -.42) + sin(poly[0].x * 37.0) * .22

## The edge of the deck: every plank ends in the air, some long, some broken short, over a dark beam.
static func boards(c: RefCounted, poly: PackedVector2Array, main: bool, from: int, L: Dictionary) -> void:
	var a := turn(poly, 4); var u := Vector2(cos(a), -sin(a)); var v := Vector2(sin(a), cos(a)); var b := Basis(Vector3.UP, a); var n := poly.size()
	for i in n:
		var p := poly[i]; var q := poly[(i + 1) % n]; var d := (q - p).normalized(); var out := d.orthogonal(); if out.dot((p + q) * .5) < 0: out = -out
		if from == 0: var m := (p + q) * .5 + out * -.05; c.slab(Vector3(m.x, -.36, m.y), Vector3(p.distance_to(q) + .1, .36, .30), Basis(Vector3.UP, -d.angle()), WOOD.darkened(.4), .01, .08)
		var y0 := v.dot(p) / PLANK; var y1 := v.dot(q) / PLANK; var way := u if u.dot(out) > 0 else -u; var steep := absf(u.dot(out))
		for row in range(ceili(minf(y0, y1) - .5), floori(maxf(y0, y1) - .5) + 1):
			if posmod(row, 3) != from or absf(y1 - y0) < .001: continue
			var at := p.lerp(q, (row + .5 - y0) / (y1 - y0)); var long: float = c.r(.16, .95) * (1.0 if main else .7) * clampf(steep * 1.4, .35, 1.0) + .5 * (1.0 / maxf(steep, .5) - 1.0); at += way * (long * .5 - .22); c.slab(Vector3(at.x, -.085 + c.r(-.012, .012), at.y), Vector3(long + .44, .16, PLANK * .95), b, c.tone((L.floor as Color).lerp(WOOD2, c.r(.05, .5)), .12), .02, .07)
static func rail(c: RefCounted, poly: PackedVector2Array, ways: Array, L: Dictionary) -> void:
	var at: Array = []; var n := poly.size()
	for i in n:
		var a := poly[i]; var b := poly[(i + 1) % n]; var per := maxi(1, roundi(a.distance_to(b) / 3.6)); for k in per: at.append(a.lerp(b, (k + .15) / per))
	var was: Variant = null; var lit := 1
	for i in at.size() + 1:
		var q: Vector2 = at[i % at.size()]; var o := q.normalized(); q += o * .04; var open := ways.any(func(v: float) -> bool: return absf(angle_difference(v, q.angle())) < .30); var front := o.y > .30; var h := .30 if front else 1.05; var p := Vector3(q.x, 0, q.y)
		if open: was = null; continue
		if i < at.size():
			if not front or i % 2 == 0: c.pipe([p + Vector3(0, -2.2, 0), p + Vector3(0, h, 0)], [.17, .14], WOOD2, 7); c.turned(p + Vector3(0, h, 0), [[.19, -.10, IRON], [.19, 0, IRON], [.14, .05, L.snow], [0, .11, L.snow]], 7)
			lit += 1
			if front and lit % 2 == 0: var e := p + Vector3(o.x, 0, o.y) * .55; c.pipe([p + Vector3(0, -.10, 0), e + Vector3(0, .02, 0), e + Vector3(0, -.20, 0)], [.05, .04, .025], IRON, 5); lantern(c, e + Vector3(0, -.52, 0), .95, 3.0)
			elif not front and lit % 3 == 0: c.pipe([p + Vector3(0, h, 0), p + Vector3(0, h + .8, 0), p + Vector3(.30, h + .95, .05)], [.08, .06, .04], WOOD2, 5); lantern(c, p + Vector3(.32, h + .52, .05), 1.0, 3.8)
		if was != null and not front and Vector3(was).distance_to(p) < 6.0: rope(c, Vector3(was) + Vector3(0, .86, 0), p + Vector3(0, .86, 0), .30, .055)
		was = p if not front else null

# --- both

## All the light of an island in one mesh: a pool on the floor, cut off where the floor ends, and a glow in the air.
static func shine(node: Node3D, lamps: Array, polys: Array, mat: ShaderMaterial) -> void:
	if lamps.is_empty(): return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var up := Vector3(0, .866, -.5); var near := Vector3(0, .5, .866); var n := 0.0
	for q: Array in lamps:
		var p: Vector3 = q[0]; var col: Color = q[2]; var k: float = q[3]; n += .37
		for v: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]: st.set_color(Color(col.r * k, col.g * k, col.b * k)); st.set_uv(v); st.set_uv2(Vector2(1, n)); st.add_vertex(p + near * .35 + (Vector3.RIGHT * v.x + up * v.y) * float(q[4]))
		if q[1] <= 0: continue
		var ring := PackedVector2Array(); for i in 18: ring.append(Vector2(p.x, p.z) + Vector2.from_angle(TAU * i / 18.0) * float(q[1]))
		for part: PackedVector2Array in Geometry2D.intersect_polygons(ring, polys[0]):
			for i in Geometry2D.triangulate_polygon(part): var v := part[i]; st.set_color(Color(col.r * k, col.g * k, col.b * k)); st.set_uv((v - Vector2(p.x, p.z)) / float(q[1])); st.set_uv2(Vector2(0, n)); st.add_vertex(Vector3(v.x, .022, v.y))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(m)
