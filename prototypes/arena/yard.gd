extends RefCounted
## What people built on the two newer kinds of island: the purple court of carved cubes in its rusted frame, and the dark wharf in the snow with its lanterns.
## c is the builder (craft.gd). Lights go into c.lamps: [where, how wide the pool is, colour, how strong, whether it falls on the floor].

const PLANK := .62   # how wide a plank is (yard.gdshader knows it too)
const Level := preload("res://level.gd")
const RUST := Color("7c4538"); const RUST2 := Color("b06a4c"); const GLINT := Color("c2b2ff"); const VIOLET := Color(.42, .30, 1.0)
const WOOD := Color("412c42"); const WOOD2 := Color("5d4150"); const IRON := Color("2b2a4a"); const ROPE := Color("8a6248"); const ROPE2 := Color("5c3c44"); const CLOTH := Color("8f1f78"); const CLOTH2 := Color("5a2496"); const BLUE := Color("2b57e0"); const GLOW := Color("ffb866"); const WARM := Color(1.0, .42, .20)
const PINES := [Color("4bb6e6"), Color("7a78f2"), Color("3496b4"), Color("5686f0"), Color("9a86f6")]

# --- the court

## A thin line on the face of a stone, fat in the middle when it is open, lit from inside.
static func line(c: RefCounted, o: Vector3, x: Vector3, y: Vector3, pts: Array, w: float, closed := false, col := GLINT) -> void:
	var n := pts.size(); var out := x.cross(y); var many := n if closed else n - 1
	for i in many:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[(i + 1) % n]; var d := (b - a).normalized(); var s := d.orthogonal() * .5; var wa := w if closed else w * (.2 + sin(PI * i / many)); var wb := w if closed else w * (.2 + sin(PI * (i + 1) / many)); if closed: a -= d * w * .35; b += d * w * .35
		var q: Array = []; for v: Vector2 in [a - s * wa, a + s * wa, b + s * wb, b - s * wb]: q.append(o + x * v.x + y * v.y)
		c.tri(q[0], q[1], q[2], col, out, .75, Vector3.ONE); c.tri(q[0], q[2], q[3], col, out, .75, Vector3.ONE)

static func gear(mid: Vector2, r: float, teeth: int, deep: float, part := 1.0, turn := 0.0) -> Array:
	var out: Array = []
	for i in int(teeth * part): for q: Vector2 in [Vector2(-.30, 0), Vector2(-.19, 1), Vector2(.19, 1), Vector2(.30, 0)]: out.append(mid + Vector2.from_angle(turn + TAU * (i + .5 + q.x) / teeth) * (r + deep * q.y))
	return out
static func arc(mid: Vector2, r: float, from: float, to: float, n := 6, grow := 0.0) -> Array:
	var out: Array = []; for i in n + 1: var u := float(i) / n; out.append(mid + Vector2.from_angle(lerpf(from, to, u)) * r * (1.0 + grow * u))
	return out

## What is carved into one face. s: how wide the face is. which: 1 a gear, 2 half a gear with an eye, 3 sweeping strokes, 4 signs.
static func carve(c: RefCounted, o: Vector3, x: Vector3, y: Vector3, s: float, which: int) -> void:
	var w := clampf(s * .040, .028, .075)
	match which:
		1:
			line(c, o, x, y, gear(Vector2.ZERO, s * .20, 8, s * .065, 1.0, c.r(0, 1)), w, true); line(c, o, x, y, arc(Vector2.ZERO, s * .03, 0, TAU * 1.4, 12, 2.6), w * .9)
			for q: Array in [[-.34, .34, 2.0, 3.4], [.34, -.32, -1.2, .2], [.36, .30, -.1, 1.2]]: line(c, o, x, y, arc(Vector2(q[0], q[1]) * s * .55, s * .18, q[2], q[3]), w)
		2:
			line(c, o, x, y, gear(Vector2(0, -s * .10), s * .24, 10, s * .06, .5), w); line(c, o, x, y, arc(Vector2(0, s * .05), s * .085, 0, TAU, 10), w * .9, true); line(c, o, x, y, arc(Vector2(0, s * .05), s * .02, 0, TAU, 6), w * .9, true)
			for k: float in [-1, 1]: for j in 2: line(c, o, x, y, arc(Vector2(k * s * .02, 0), s * (.34 + .07 * j), PI * .5 - k * 1.0, PI * .5 - k * 1.7), w)
		3: for i in 4: var a: float = c.r(0, TAU); line(c, o, x, y, arc(Vector2(c.r(-.18, .18), c.r(-.2, .2)) * s, s * c.r(.14, .30), a, a + c.r(.8, 1.7)), w)
		_:
			for i in 4:
				var m := Vector2(-.30 + .20 * i, c.r(-.06, .06)) * s; var h := s * .15
				match int(c.r(0, 3.99)):
					0: line(c, o, x, y, [m + Vector2(-h * .5, h), m + Vector2(h * .4, 0), m + Vector2(-h * .3, -h)], w)
					1: line(c, o, x, y, [m + Vector2(0, h), m, m + Vector2(0, -h)], w); line(c, o, x, y, [m + Vector2(-h * .5, h * .2), m + Vector2(h * .5, h * .5)], w)
					2: line(c, o, x, y, arc(m, h * .6, .4, 5.2), w)
					_: line(c, o, x, y, [m + Vector2(h * .5, h), m + Vector2(-h * .4, h * .3), m + Vector2(h * .3, -h * .2), m + Vector2(0, -h)], w)

## A block standing at p, paler on top. what: what is carved into the side you see.
static func cube(c: RefCounted, p: Vector3, s: float, turn: float, L: Dictionary, what := 0, rust := false, tall := 1.0) -> void:
	var b := Basis(Vector3.UP, turn); var side: Color = RUST.darkened(c.r(.10, .30)) if rust else c.tone(L.rock, .10); var lid: Color = RUST2.darkened(.1) if rust else L.lid
	c.slab(p + Vector3(0, s * tall * .5, 0), Vector3(s, s * tall, s), b, side, .010, .035); c.slab(p + Vector3(0, s * tall, 0), Vector3(s * .84, .05, s * .84), b, lid, .0, .3)
	if what > 0: carve(c, p + b * Vector3(0, 0, s * .5 + .014) + Vector3(0, s * tall * .5, 0), b.x, Vector3.UP, s, what)

## A great cube with a gear in it, and a heap of others round it.
static func wall(c: RefCounted, p: Vector3, big: float, L: Dictionary, sides := 2) -> void:
	cube(c, p, big, c.r(-.05, .05), L, 1); c.lamps.append([p + Vector3(0, big * .5, big * .62), 0.0, VIOLET, .34, big * .95])
	for i in 2: cube(c, p + Vector3((i * .5 - .22) * big, big, -big * .12), big * c.r(.34, .46), c.r(-.04, .04), L, 0, i == 1)
	for k: float in [-1, 1]:
		var x := big * .5
		for i in sides:
			var u: float = big * c.r(.42, .56); var n: int = 1 + c.rng.randi() % (3 if i == 0 else 2)
			for j in n: cube(c, p + Vector3(k * (x + u * .5), u * j, big * c.r(-.16, .22)), u, c.r(-.05, .05), L, (3 + c.rng.randi() % 2) if j == 0 else 0, j > 0 and c.r(0, 1) < .35)
			cube(c, p + Vector3(k * (x + u * .4), 0, -big * .62), u * 1.1, c.r(-.05, .05), L, 0, c.r(0, 1) < .3, c.r(1.8, 3.6)); x += u
	cube(c, p + Vector3(c.r(-1.2, 1.2), big * 1.75, -big * .3), big * .30, c.r(.1, .5), L); cube(c, p + Vector3(c.r(1.5, 2.2), big * 1.55, 0), big * .18, c.r(.2, .7), L, 0, true)

## Two pillars and a beam of cubes, with one hanging in the middle.
static func gate(c: RefCounted, p: Vector3, h: float, L: Dictionary) -> void:
	var u := h * .28
	for k: float in [-1, 1]:
		for j in 3: cube(c, p + Vector3(k * u * 1.35, u * j, 0), u, c.r(-.06, .06), L, 4 if j == 1 else 3 if j == 0 else 0, j == 2 and k > 0)
	for i in 4: cube(c, p + Vector3((i - 1.5) * u * .98, u * 3.0, c.r(-.05, .05)), u, c.r(-.04, .04), L, 3 if i == 1 else 0, i == 3)
	cube(c, p + Vector3(0, u * 1.25, 0), u * .72, .5, L, 1); c.lamps.append([p + Vector3(0, u * 1.6, .5), 0.0, VIOLET, .40, u * 1.7])

## The way things stand in the court: on a square pier of cubes.
static func pier(c: RefCounted, p: Vector3, rad: float, top: float, L: Dictionary) -> void:
	c.slab(Vector3(p.x, top - 3.4, p.z), Vector3(rad * 1.7, 6.8, rad * 1.7), Basis(Vector3.UP, c.r(-.12, .12)), L.rock, .008, .02); c.slab(Vector3(p.x, top, p.z), Vector3(rad * 1.56, .06, rad * 1.56), Basis(), L.lid, .0, .3)
	for i in 6: var a: float = TAU * i / 6.0 + c.r(-.2, .2); var u: float = c.r(.8, 1.3); var up: float = c.r(.0, .4) if sin(a) < .2 else c.r(-1.0, -.4); cube(c, Vector3(p.x + cos(a) * rad * .95, top + up - u * 2.4, p.z + sin(a) * rad * .95), u, c.r(-.15, .15), L, 3 if sin(a) > .4 and i % 2 else 0, i == 2, 2.4)

## Cubes standing all along the edge, low in front.
static func rim(c: RefCounted, rim_: Array, mid: Vector2, L: Dictionary, main: bool, from: int, to: int) -> void:
	for i in range(from, mini(to, rim_.size())):
		if c.r(0, 1) < .14: continue
		var o: Vector2 = (rim_[i] - mid).normalized(); var front := o.y > .25; var u: float = c.r(1.15, 1.9) * (1.0 if main else .7); var p: Vector2 = rim_[i] + o * u * .46; var top: float = c.r(-.9, -.22) if front else c.r(-.6, .32); if not main: top = minf(top, -.25)
		var tall: float = c.r(1.4, 2.6); cube(c, Vector3(p.x, top - u * tall, p.y), u, c.r(-.10, .10), L, (0 if c.r(0, 1) < .45 else 3 if c.r(0, 1) < .7 else 1) if front and main else 0, c.r(0, 1) < .13, tall)
		if front and c.r(0, 1) < .6: var u2: float = u * c.r(.6, .85); var p2: Vector2 = p + o * u * .72 + o.orthogonal() * float(c.r(-.5, .5)); cube(c, Vector3(p2.x, top - c.r(1.0, 2.0) - u2 * 2.0, p2.y), u2, c.r(-.12, .12), L, 0, c.r(0, 1) < .2, 2.0)

## The rusted frame round the floor. It lies low, and lower still where a way leaves.
static func frame(c: RefCounted, poly: PackedVector2Array, ways: Array, main: bool) -> void:
	var n := poly.size(); var w := .34 if main else .24
	for i in n:
		var a := poly[i]; var b := poly[(i + 1) % n]; var d := (b - a).normalized(); var out := d.orthogonal(); if out.dot((a + b) * .5) < 0: out = -out
		var per := maxi(1, roundi(a.distance_to(b) / 1.9)); var long := a.distance_to(b) / per
		for k in per:
			var p := a.lerp(b, (k + .5) / per) + out * w * .42; var low := not main or ways.any(func(v: float) -> bool: return absf(angle_difference(v, p.angle())) < .24); var h := .10 if low else .24 if out.y > .3 else .36
			c.slab(Vector3(p.x, h * .5 - .12, p.y), Vector3(long * 1.01, h + .24, w), Basis(Vector3.UP, -d.angle()), RUST.lerp(RUST2, .30 + .25 * ((i + k) % 2)), .012, .10)
		if not main: continue
		var post := a + (a.normalized() * .16); c.slab(Vector3(post.x, .10, post.y), Vector3(.62, .72 if a.y < 2 else .46, .62), Basis(Vector3.UP, -a.angle()), RUST2.darkened(.15), .02, .12); c.slab(Vector3(post.x, .48 if a.y < 2 else .35, post.y), Vector3(.26, .10, .26), Basis(Vector3.UP, -a.angle()), Color("e0a070"), .0, .2)
		# a plate let into the corner
		var e1 := (poly[(i + n - 1) % n] - a); var e2 := b - a; if i % 2 or e1.length() < 2.4 or e2.length() < 2.4: continue
		e1 = e1.normalized(); e2 = e2.normalized(); if e1.dot(e2) < -.86: continue
		var pts: Array = []; for k in 7: var u := k / 6.0; pts.append((a + e1 * 2.0).lerp(a + (e1 + e2) * .42, u).lerp((a + (e1 + e2) * .42).lerp(a + e2 * 2.0, u), u))
		for k in 6: c.tri(Vector3(a.x, .05, a.y), Vector3(pts[k].x, .05, pts[k].y), Vector3(pts[k + 1].x, .05, pts[k + 1].y), RUST2.darkened(.12), Vector3.UP, 0.0, Vector3(0, 1, 1)); c.quad(Vector3(pts[k].x, .05, pts[k].y), Vector3(pts[k + 1].x, .05, pts[k + 1].y), Vector3(pts[k + 1].x, -.02, pts[k + 1].y), Vector3(pts[k].x, -.02, pts[k].y), RUST.darkened(.3), Vector3(-a.x, 1, -a.y))

static func court_block(c: RefCounted, p: Vector3, rad: float, L: Dictionary) -> void:
	var t: float = c.r(-.5, .5)
	if rad > .8: cube(c, p, 1.42, t, L, [1, 1, 2, 4][c.rng.randi() % 4]); cube(c, p + Vector3(.08, 1.42, -.1), .62, t + .4, L, 3); cube(c, p + Basis(Vector3.UP, t) * Vector3(1.0, 0, .25), .58, t + .2, L, 0, true)
	else: cube(c, p, 1.14, t, L, [2, 1, 4][c.rng.randi() % 3]); cube(c, p + Basis(Vector3.UP, t) * Vector3(-.75, 0, .35), .46, t - .3, L, 0, true)
	c.lamps.append([p + Basis(Vector3.UP, t) * Vector3(0, .7, .8), 2.6, VIOLET, .30, 1.5])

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
	if l == 3:
		match size:
			"tall":
				if k < 2: wall(c, p + Vector3(0, 0, -.2), 2.7, L)
				elif k == 2: c.tree(p + Vector3(-.4, 0, -.4), 5.4, L.bark, L.leaf, Vector3(-.2, 0, 0)); wall(c, p + Vector3(1.3, 0, .7), 1.5, L, 1)
				else: gate(c, p, 5.0, L)
			"mid":
				if k == 0: c.tree(p, 4.0, L.bark, L.leaf2, Vector3(.2, 0, 0)); cube(c, p + Vector3(-1.0, 0, .7), .8, .3, L, 3)
				elif k == 1: c.tree(p, 4.2, L.bark, L.leaf, Vector3(-.2, 0, 0)); cube(c, p + Vector3(1.0, 0, .6), .7, -.3, L, 4)
				else: wall(c, p, 1.7, L, 1)
			_: cube(c, p + Vector3(-.4, 0, 0), .95, .2, L, 2); cube(c, p + Vector3(.75, 0, .3), .7, -.2, L, 3); cube(c, p + Vector3(.2, 0, .95), .5, .5, L, 0, true)
	else:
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
