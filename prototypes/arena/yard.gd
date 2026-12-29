extends RefCounted
## What people built on the Lantern Wharf: the dark deck in the snow, its lanterns, masts and stalls. (What stands on Runestone Court is in works.gd.)
## c is the builder (craft.gd). Lights go into c.lamps: [where, how wide the pool is, colour, how strong, whether it falls on the floor].

const PLANK := .62   # how wide a plank is (yard.gdshader knows it too)
const Level := preload("res://level.gd")
const WOOD := Color("412c42"); const WOOD2 := Color("5d4150"); const IRON := Color("2b2a4a"); const ROPE := Color("8a6248"); const ROPE2 := Color("5c3c44"); const CLOTH := Color("8f1f78"); const CLOTH2 := Color("5a2496"); const BLUE := Color("2b57e0"); const GLOW := Color("ffb866"); const WARM := Color(1.0, .42, .20)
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
## A coil of thick rope, light and dark by turns.
static func coil(c: RefCounted, p: Vector3, rad: float, w: float, tilt := Vector3.ZERO) -> void:
	var b := Basis.from_euler(tilt); var n := 16
	for i in n: var u := TAU * i / n; var v := TAU * (i + 1.0) / n; c.pipe([p + b * Vector3(cos(u), 0, sin(u)) * rad, p + b * Vector3(cos(v), 0, sin(v)) * rad], [w, w * .92], ROPE if i % 2 else ROPE2, 6)

static func barrel(c: RefCounted, p: Vector3, s: float, L: Dictionary) -> void:
	c.turned(p, [[.35 * s, 0, WOOD], [.42 * s, .22 * s, WOOD2], [.445 * s, .24 * s, IRON], [.45 * s, .32 * s, IRON], [.46 * s, .48 * s, WOOD2], [.45 * s, .64 * s, IRON], [.445 * s, .72 * s, IRON], [.38 * s, .95 * s, WOOD2], [.33 * s, .96 * s, L.snow], [0, 1.06 * s, L.snow]], 9, c.r(0, 1))

static func crate(c: RefCounted, p: Vector3, s: float, turn: float, L: Dictionary) -> void:
	var b := Basis(Vector3.UP, turn); c.slab(p + Vector3(0, s * .5, 0), Vector3(s * .92, s * .94, s * .92), b, WOOD, .0, .04)
	for x: float in [-1, 1]: for z: float in [-1, 1]: c.slab(p + b * Vector3(x * s * .45, s * .5, z * s * .45), Vector3(s * .15, s, s * .15), b, WOOD2, .0, .15)
	for y: float in [0, 1]: c.slab(p + b * Vector3(0, s * (.07 + .86 * y), s * .46), Vector3(s * .8, s * .13, s * .12), b, WOOD2, .0, .15)
	c.slab(p + b * Vector3(0, s * .5, s * .46), Vector3(s * 1.0, s * .12, s * .07), b * Basis(Vector3.BACK, .74), WOOD2.lightened(.06), .0, .15); snow(c, p + Vector3(0, s, 0), s * .52, s * .16, L)

static func pines(c: RefCounted, p: Vector3, h: float, L: Dictionary, n := 3) -> void:
	for i in n: var a: float = c.r(0, TAU) + TAU * i / n; var k: float = h * (1.0 if i == 0 else c.r(.55, .8)); var d: float = 0.0 if i == 0 else h * c.r(.26, .36); c.pine(p + Vector3(cos(a) * d, -.05, sin(a) * d * .8), k, PINES[c.rng.randi() % PINES.size()], L.snow)
	snow(c, p + Vector3(.2, 0, .3), h * .26, .24, L)

static func cloth(c: RefCounted, a: Vector3, b: Vector3, drop: Vector3, col: Color, n := 5) -> void:   # hangs from a to b
	for i in n:
		var u := float(i) / n; var v := (i + 1.0) / n; var za := Vector3(0, 0, .12 * sin(i * 2.4)); var zb := Vector3(0, 0, .12 * sin((i + 1) * 2.4)); var k := col if i % 2 else col.lightened(.07); var la := .92 + .08 * sin(i * 1.9); var lb := .92 + .08 * sin((i + 1) * 1.9)
		c.quad(a.lerp(b, u), a.lerp(b, v), a.lerp(b, v) + drop * lb + zb, a.lerp(b, u) + drop * la + za, k, Vector3.BACK + Vector3.UP * .3); c.quad(a.lerp(b, u) + drop * la + za, a.lerp(b, v) + drop * lb + zb, a.lerp(b, v) + drop * (lb + .07) + zb, a.lerp(b, u) + drop * (la + .07) + za, Color("d9a24a"), Vector3.BACK)

static func _flag(u: float, s: float) -> Vector3: return Vector3(.1 + 1.5 * u, -.42 + s * .36 * (1.0 - u * .75) - .10 * u + .07 * sin(u * 7.0), .12 * sin(u * 6.0))
static func mast(c: RefCounted, p: Vector3, h: float, L: Dictionary) -> void:
	c.pipe([p + Vector3(0, -.4, 0), p + Vector3(0, h * .5, 0), p + Vector3(0, h, 0)], [.24, .20, .13], WOOD2, 8); c.turned(p, [[.40, 0, IRON], [.40, .34, IRON], [.26, .40, IRON]], 8); var y := h * .66
	c.pipe([p + Vector3(-2.3, y - .12, .1), p + Vector3(0, y, .1), p + Vector3(2.3, y + .12, .1)], [.08, .12, .08], WOOD, 6); cloth(c, p + Vector3(-1.9, y - .10, .24), p + Vector3(1.9, y + .10, .24), Vector3(0, -h * .34, .22), CLOTH, 8); for i in 5: c.slab(p + Vector3(-1.8 + .9 * i, y + .02 * (i - 2), .1), Vector3(.10, .32, .34), Basis(), ROPE, .0, .2)
	c.turned(p + Vector3(0, h * .84, 0), [[.20, -.05, WOOD], [.52, 0, WOOD2], [.60, .42, WOOD2], [.62, .48, L.snow], [.52, .48, L.snow], [.46, .06, WOOD]], 8)
	for i in 4: c.quad(_flag(i / 4.0, 1.0) + p + Vector3(0, h, 0), _flag((i + 1) / 4.0, 1.0) + p + Vector3(0, h, 0), _flag((i + 1) / 4.0, -1.0) + p + Vector3(0, h, 0), _flag(i / 4.0, -1.0) + p + Vector3(0, h, 0), CLOTH2, Vector3.BACK)
	for k: float in [-1, 1]: var end := p + Vector3(2.2 * k, y + .12 * k, .1); rope(c, p + Vector3(0, h * .95, 0), end, .1, .035); lantern(c, end + Vector3(.02, -.62, .1), 1.0, 0.0); c.pipe([end, end + Vector3(.02, -.28, .1)], [.025, .025], ROPE, 4)

## A stall with a striped roof, lanterns under it.
static func stall(c: RefCounted, p: Vector3, L: Dictionary) -> void:
	for x: float in [-1, 1]: for z: float in [-1, 1]: c.pipe([p + Vector3(x * 1.35, -.2, z * .8), p + Vector3(x * 1.35, 2.5 - z * .35, z * .8)], [.10, .09], WOOD2, 6)
	c.slab(p + Vector3(0, .42, .55), Vector3(2.5, .84, .7), Basis(), WOOD, .01, .05); c.slab(p + Vector3(0, .88, .55), Vector3(2.8, .12, .95), Basis(), WOOD2, .01, .15)
	for i in 6: var x := -1.62 + .54 * i; var col := CLOTH if i % 2 else CLOTH2.lightened(.05); c.quad(p + Vector3(x, 3.0, -1.0), p + Vector3(x + .54, 3.0, -1.0), p + Vector3(x + .54, 2.12, 1.25), p + Vector3(x, 2.12, 1.25), col, Vector3(0, 1, .4)); c.tri(p + Vector3(x, 2.12, 1.25), p + Vector3(x + .54, 2.12, 1.25), p + Vector3(x + .27, 1.74, 1.30), col, Vector3.BACK)
	c.slab(p + Vector3(.1, 3.06, -.72), Vector3(3.1, .18, .9), Basis(Vector3.RIGHT, .37), L.snow, .02, .3); lantern(c, p + Vector3(-.75, 1.62, 1.0), .9, 0.0); lantern(c, p + Vector3(.8, 1.62, 1.0), .9, 0.0); barrel(c, p + Vector3(2.1, 0, .5), .95, L); crate(c, p + Vector3(-2.05, 0, .4), .75, .3, L)

static func lamp_post(c: RefCounted, p: Vector3, h: float, L: Dictionary, pool := 3.6) -> void:
	c.pipe([p + Vector3(0, -.3, 0), p + Vector3(0, h, 0), p + Vector3(.16, h + .30, 0), p + Vector3(.52, h + .30, .1)], [.11, .09, .07, .05], WOOD2, 6); c.slab(p + Vector3(0, .15, 0), Vector3(.40, .34, .40), Basis(), IRON, .0, .2); snow(c, p + Vector3(.02, h + .02, 0), .13, .12, L); lantern(c, p + Vector3(.52, h - .14, .1), 1.05, pool)

static func wharf_block(c: RefCounted, p: Vector3, rad: float, L: Dictionary) -> void:
	if rad > .8:   # a capstan in a blue ring, with its rope
		c.turned(p, [[.98, 0, BLUE.darkened(.45)], [1.0, .40, BLUE.darkened(.1)], [.95, .50, BLUE.lightened(.18)], [.72, .50, BLUE.lightened(.10)], [.68, .42, BLUE.darkened(.4)], [.68, .14, Color("160b34")], [0, .12, Color("160b34")]], 8, .2)
		coil(c, p + Vector3(.02, .36, .02), .48, .125); coil(c, p + Vector3(-.03, .56, 0), .42, .12, Vector3(.10, 0, .08)); c.pipe([p, p + Vector3(.03, .9, 0), p + Vector3(.08, 1.34, 0)], [.23, .21, .24], WOOD2, 7); for i in 3: var a: float = i * 2.1 + .4; c.slab(p + Vector3(.08 + cos(a) * .13, 1.42 + .06 * i, sin(a) * .13), Vector3(.13, .42, .10), Basis(Vector3(.2, 1, .1 * i).normalized(), a), WOOD2.lightened(.08), .05, .1)
	else: barrel(c, p + Vector3(-.22, 0, -.1), 1.16, L); crate(c, p + Vector3(.52, 0, .34), .58, .5, L); lantern(c, p + Vector3(-.20, 1.52, -.1), .95, 4.0)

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
## Pines on the snow below the deck: tall ones behind, and in front only what stays under its edge.
static func grove(c: RefCounted, poly: PackedVector2Array, ways: Array, L: Dictionary) -> void:
	for i in 13:
		var a: float = TAU * i / 13.0 + c.r(-.14, .14); if ways.any(func(v: float) -> bool: return absf(angle_difference(v, a)) < .34): continue
		var o := Vector2.from_angle(a); var front := o.y > .25; var p := o * (Level.reach(poly, a) * 1.03 + float(c.r(.7, 1.0))); var h: float = c.r(.9, 1.25) if front else c.r(2.9, 4.3)
		c.pine(Vector3(p.x, -1.55, p.y), h, PINES[c.rng.randi() % PINES.size()], L.snow); if c.r(0, 1) < .6: var q := p + o.orthogonal() * float(c.r(.7, 1.0)) * (1.0 if front else 1.3); c.pine(Vector3(q.x, -1.6, q.y), h * float(c.r(.55, .8)), PINES[c.rng.randi() % PINES.size()], L.snow)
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

## One big thing on a ledge beside the island. size: tall, mid or low. k: which one.
static func thing(c: RefCounted, l: int, size: String, k: int, p: Vector3, L: Dictionary) -> void:
	match size:
		"tall":
			if k < 2: mast(c, p, 6.6, L); barrel(c, p + Vector3(1.3, 0, .9), 1.0, L); crate(c, p + Vector3(-1.3, 0, .8), .9, .3, L)
			elif k == 2: pines(c, p, 5.6, L, 4)
			else: stall(c, p, L)
		"mid":
			if k < 2: pines(c, p, 4.0, L, 3)
			elif k == 2: lamp_post(c, p + Vector3(-.2, 0, 0), 2.5, L, 0.0); barrel(c, p + Vector3(-.95, 0, .4), 1.0, L); barrel(c, p + Vector3(.8, 0, .7), .9, L)
			else: c.pine(p, 4.4, PINES[2], L.snow); snow(c, p, 1.1, .3, L); crate(c, p + Vector3(1.0, 0, .8), .8, .5, L)
		_: crate(c, p + Vector3(-.3, 0, 0), .95, .3, L); barrel(c, p + Vector3(.85, 0, .2), .85, L); coil(c, p + Vector3(.1, .12, 1.0), .42, .12); coil(c, p + Vector3(.12, .30, 1.0), .38, .11, Vector3(.08, 0, .1))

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
