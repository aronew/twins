extends RefCounted
## What stands round Vesper's court: a broken balustrade with brackets of bronze, arches, wooden posts with coral banners and lanterns, blue crystals, and an old observatory. All of it open to the storm.
## c is the block builder of craft.gd; L the colours of the place.

const Yard := preload("res://yard.gd"); const Level := preload("res://level.gd")
const BRONZE := Color("8a5a34"); const BRASS := Color("d9964a"); const OAK := Color("6b4634"); const OAK2 := Color("8a5f42"); const CORAL := Color("ee5f5c"); const PALE := Color("ffd2bd"); const SKY := Color("52a6f7"); const VINE := Color("5d8f56")

static func edge(main: PackedVector2Array, a: float, out: float) -> Vector3: var p := Vector2.from_angle(a) * (Level.reach(main, a) + out); return Vector3(p.x, 0, p.y)
static func facing(p: Vector3) -> Basis: var out := Vector2(p.x / 302.0, p.z / 231.0).normalized(); return Basis(Vector3.UP, -out.angle())   # x points outwards

## The low wall all round. In front it is only a kerb, so it never hides anyone; behind, posts carry a rail that is broken in places.
static func balustrade(c: RefCounted, main: PackedVector2Array, L: Dictionary, from: int, to: int) -> void:
	var n := 52
	for i in range(from, mini(to, n)):
		var a := TAU * i / n; var p := edge(main, a, .72); var b := facing(p); var back := p.z < 5.0; var tone: Color = L.stone.lightened(.05) if i % 2 else L.stone.darkened(.05); var len := edge(main, a, .72).distance_to(edge(main, a + TAU / n, .72)); var gone := i in [7, 20, 33, 44]
		c.slab(p + Vector3(0, .10, 0), Vector3(1.05, .42, len * 1.03), b, tone, .02, .12)
		if not back:
			if i % 4 == 1: c.slab(p + Vector3(0, .16, 0), Vector3(1.18, .44, .34), b, BRONZE, .0, .2); c.slab(p + Vector3(0, .40, 0), Vector3(1.0, .08, .40), b, BRASS, .0, .2)
			continue
		if i % 2 == 0: c.slab(p + Vector3(0, .72, 0), Vector3(.62, 1.05, .62), b, L.stone, .03, .12); c.slab(p + Vector3(0, 1.28, 0), Vector3(.80, .16, .80), b, L.stone.lightened(.12), .02, .2)
		if i % 6 == 2: c.slab(p + Vector3(0, .62, 0), Vector3(.72, .22, .72), b, BRONZE, .0, .2); c.slab(p + Vector3(0, .98, 0), Vector3(.72, .12, .72), b, BRASS, .0, .2)
		if gone: c.slab(p + b * Vector3(.3, .32, .3), Vector3(.5, .34, .7), Basis(Vector3(.2, 1, .1).normalized(), .7), tone, .06, .12); continue
		c.slab(p + Vector3(0, 1.0, 0), Vector3(.42, .20, len * 1.02), b, tone.lightened(.05), .02, .16)
		for k: float in [-.30, 0.0, .30]: c.slab(p + b * Vector3(0, .60, k * len), Vector3(.18, .62, .18), b, L.stone.darkened(.08), .02, .2)

## Pillars with round arches between them, and a bit of wall on top. broken: the last arch has come down.
static func arcade(c: RefCounted, p: Vector3, b: Basis, n: int, h: float, L: Dictionary, broken := true) -> void:
	var w := 2.5
	for i in n + 1:
		var q := p + b * Vector3((i - n * .5) * w, 0, 0); var tall: float = h if not broken or i < n else h * .62; c.slab(q + Vector3(0, .2, 0), Vector3(1.0, .5, 1.0), b, L.stone.darkened(.10), .02, .12); var y := .42
		while y < tall: var s: float = c.r(.55, .85); c.slab(q + Vector3(0, y + s * .5, 0), Vector3(.66, s, .66), b, L.stone if c.r(0, 1) < .6 else L.stone.lightened(.06), .03, .10); y += s
		c.slab(q + Vector3(0, y + .10, 0), Vector3(.90, .22, .90), b, L.stone.lightened(.12), .02, .2)
		if i == n or broken and i == n - 1: continue
		for k in 7: var a := PI * (k + .5) / 7; c.slab(q + b * Vector3(w * .5 - cos(a) * w * .5, h + .35 + sin(a) * w * .40, 0), Vector3(.52, .60, .62), b * Basis(Vector3.BACK, PI * .5 - a), L.stone if k != 3 else L.stone.lightened(.12), .03, .10)
		c.slab(q + b * Vector3(w * .5, h + 1.75, 0), Vector3(w * 1.02, .36, .74), b, L.stone.lightened(.04), .02, .12)
		if i % 2 == 0: c.leaves(q + b * Vector3(.5, h + 1.9, .2), .50, .6, VINE, 6); c.leaves(q + b * Vector3(.25, h + 1.2, .36), .30, 1.2, VINE.lightened(.1), 6)

## A post with an arm: a coral banner with the sign of the storm on it, and a lantern on the other side.
static func banner(c: RefCounted, p: Vector3, h: float, side: float, L: Dictionary) -> void:
	c.slab(p + Vector3(0, .22, 0), Vector3(.95, .55, .95), Basis(), L.stone, .03, .14); c.slab(p + Vector3(0, .55, 0), Vector3(.60, .22, .60), Basis(), BRONZE, .0, .2); c.slab(p + Vector3(0, h * .5, 0), Vector3(.32, h, .32), Basis(), OAK, .02, .14); c.slab(p + Vector3(side * .25, h - .10, 0), Vector3(3.1, .26, .30), Basis(), OAK2, .02, .14); c.slab(p + Vector3(side * .1, h + .16, 0), Vector3(2.2, .18, .24), Basis(), OAK, .02, .14)
	for k: float in [-1, 1]: c.slab(p + Vector3(k * .02, h - .10, 0), Vector3(.40, .36, .40), Basis(), BRONZE, .0, .2)
	var x := side * .96; var z := .08; var top := h - .34; var low := h - 2.75; var w := .62; var red := CORAL
	c.quad(p + Vector3(x - w, top, z), p + Vector3(x + w, top, z), p + Vector3(x + w, low, z + .22), p + Vector3(x - w, low, z + .10), red, Vector3.BACK); for s: float in [-1, 1]: c.tri(p + Vector3(x + s * w, low, z + (.22 if s > 0 else .10)), p + Vector3(x, low, z + .16), p + Vector3(x + s * w * .5, low - .55, z + .22), red.darkened(.10), Vector3.BACK)
	for s: float in [-1, 1]: c.quad(p + Vector3(x + s * w * .84 - .035, top - .08, z + .012), p + Vector3(x + s * w * .84 + .035, top - .08, z + .012), p + Vector3(x + s * w * .84 + .035, low + .06, z + .20 + s * .04), p + Vector3(x + s * w * .84 - .035, low + .06, z + .20 + s * .04), PALE, Vector3.BACK)
	var m := p + Vector3(x, (top + low) * .5 + .18, z + .13)   # a cloud, with a bell's tongue under it
	for q: Vector3 in [Vector3(0, .16, .26), Vector3(-.24, .02, .19), Vector3(.24, .02, .19)]: for i in 8: var a := TAU * i / 8; c.tri(m + Vector3(q.x, q.y, .02), m + Vector3(q.x + cos(a) * q.z, q.y + sin(a) * q.z, .02), m + Vector3(q.x + cos(a + TAU / 8) * q.z, q.y + sin(a + TAU / 8) * q.z, .02), PALE, Vector3.BACK)
	c.quad(m + Vector3(-.07, -.10, .03), m + Vector3(.07, -.10, .03), m + Vector3(.07, -.52, .06), m + Vector3(-.07, -.52, .06), PALE, Vector3.BACK)
	c.pipe([p + Vector3(-side * 1.05, h - .2, 0), p + Vector3(-side * 1.05, h - .62, 0)], [.03, .03], OAK, 4); Yard.lantern(c, p + Vector3(-side * 1.05, h - 1.02, 0), 1.35, 4.6)

static func gems(c: RefCounted, p: Vector3, size: float, n := 6) -> void: c.cluster(p, size, SKY, n, .30); c.leaves(p + Vector3(.55 * size, .05, .25), .26 * size, .7, VINE, 6)

## Where people once watched the stars: four arches, a ring of bronze, the ribs of a dome, and a great crystal still turning in its rings.
static func observatory(c: RefCounted, p: Vector3, s: float, L: Dictionary) -> void:
	for i in 6:
		var a := TAU * i / 6 + .26; var q := p + Vector3(cos(a), 0, sin(a)) * 2.6 * s; var b := Basis(Vector3.UP, -a); c.slab(q + Vector3(0, .25, 0) * s, Vector3(1.0, .6, 1.0) * s, b, L.stone.darkened(.10), .02, .12); c.slab(q + Vector3(0, 1.9, 0) * s, Vector3(.72, 3.0, .72) * s, b, L.stone, .03, .10); c.slab(q + Vector3(0, 3.45, 0) * s, Vector3(.95, .26, .95) * s, b, L.stone.lightened(.12), .02, .2)
		var a2 := a + TAU / 12; var m := p + Vector3(cos(a2), 0, sin(a2)) * 2.42 * s; c.slab(m + Vector3(0, 3.95, 0) * s, Vector3(.66, .80, 2.7) * s, Basis(Vector3.UP, -a2), L.stone.lightened(.03), .03, .08); if i % 2 == 0: c.leaves(m + Vector3(cos(a2) * .4, 3.6, sin(a2) * .4 + .1) * s, .55 * s, .9, VINE, 6)
		var rib: Array = []; for k in 7: var u := PI * .5 * k / 6; rib.append(p + Vector3(cos(a) * cos(u) * 2.6, 4.5 + sin(u) * 2.5, sin(a) * cos(u) * 2.6) * s)
		c.pipe(rib, [.17 * s, .16 * s, .15 * s, .14 * s, .13 * s, .12 * s, .10 * s], BRONZE, 5)
	c.turned(p + Vector3(0, 4.42, 0) * s, [[2.42 * s, -.16 * s, BRONZE], [2.92 * s, -.14 * s, BRONZE], [2.92 * s, .10 * s, BRASS], [2.42 * s, .16 * s, BRASS]], 18); c.turned(p + Vector3(0, 7.0, 0) * s, [[0, .9 * s, BRASS], [.12 * s, .3 * s, BRASS], [.42 * s, .05 * s, BRASS], [.42 * s, -.12 * s, BRONZE], [0, -.2 * s, BRONZE]], 8)
	var mid := p + Vector3(0, 5.15, 0) * s; c.turned(mid, [[0, -.95 * s, L.gem.darkened(.2), .35], [.62 * s, -.05 * s, L.gem, .5], [0, 1.0 * s, L.gem.lightened(.4), .6]], 6, .3)
	for t: Array in [[.5, 1.55], [-.7, 1.25]]:
		var pts: Array = []; var w: Array = []; for k in 17: var a := TAU * k / 16; pts.append(mid + Basis(Vector3(.3, 0, 1).normalized(), t[0]) * (Vector3(cos(a), 0, sin(a)) * float(t[1]) * s)); w.append(.07 * s)
		c.pipe(pts, w, BRASS, 4)

## Everything round the court, as small jobs.
static func jobs(W: Node3D, c: RefCounted, main: PackedVector2Array, L: Dictionary) -> Array:
	var out: Array = []; for k in 4: out.append(balustrade.bind(c, main, L, k * 13, k * 13 + 13))
	for q: Array in [[-12.0, -1.0], [22.0, -1.0], [192.0, 1.0], [158.0, 1.0]]: out.append(_post.bind(W, c, main, L, q))
	for q: Array in [[-58.0, 2.4, 2, 2.7], [-116.0, 2.4, 2, 2.9]]: out.append(_arches.bind(W, c, main, L, q))
	out.append(_watch.bind(W, c, main, L)); out.append(_small.bind(c, main)); return out
static func _post(W: Node3D, c: RefCounted, main: PackedVector2Array, L: Dictionary, q: Array) -> void: banner(c, W._ledge(c, main, deg_to_rad(q[0]), 2.1, 1.5, -.10, L), 5.2, q[1], L)
static func _arches(W: Node3D, c: RefCounted, main: PackedVector2Array, L: Dictionary, q: Array) -> void: var p: Vector3 = W._ledge(c, main, deg_to_rad(q[0]), q[1], 2.6, -.05, L); arcade(c, p, Basis(Vector3.UP, -.45 if p.x > 0 else .45), q[2], q[3], L)
static func _watch(W: Node3D, c: RefCounted, main: PackedVector2Array, L: Dictionary) -> void: observatory(c, W._ledge(c, main, deg_to_rad(-144.0), 4.6, 4.2, -.30, L), .98, L); tower(c, W._ledge(c, main, deg_to_rad(-36.0), 4.2, 3.0, -.30, L), 5.2, L)
static func _small(c: RefCounted, main: PackedVector2Array) -> void:
	for q: Array in [[-88.0, 1.0, 1.5], [-70.0, 1.0, 1.1], [-103.0, 1.0, 1.1], [-26.0, .9, 1.4], [-154.0, .9, 1.3], [6.0, .9, 1.2], [174.0, .9, 1.3], [38.0, 1.5, 1.3], [142.0, 1.5, 1.4], [62.0, 1.6, 1.0], [118.0, 1.6, .9]]: var p := edge(main, deg_to_rad(q[0]), q[1] + .35); gems(c, p + Vector3(0, .0 if p.z < 5 else -.35, 0), q[2])
	for q: Array in [[-80.0, 1.05], [-96.0, 1.05], [-48.0, 1.0], [-130.0, 1.0]]: var p := edge(main, deg_to_rad(q[0]), q[1]); c.pipe([p, p + Vector3(0, 2.9, 0), p + Vector3(0, 3.15, .35)], [.11, .08, .05], OAK, 5); Yard.lantern(c, p + Vector3(0, 2.62, .42), 1.15, 3.6)

## A tower with a wheel for the wind on top.
static func tower(c: RefCounted, p: Vector3, h: float, L: Dictionary) -> void:
	var y := .0; var k := 0
	while y < h: var s: float = c.r(1.0, 1.4); c.slab(p + Vector3(0, y + s * .5, 0), Vector3(2.5 - y * .05, s, 2.3 - y * .05), Basis(Vector3.UP, c.r(-.04, .04)), L.stone if k % 2 else L.stone.darkened(.05), .02, .06); y += s; k += 1
	c.slab(p + Vector3(0, h * .55, 1.12), Vector3(.62, 1.25, .16), Basis(), Color("3b2c5c"), .0, .1); c.slab(p + Vector3(0, y + .12, 0), Vector3(3.0, .34, 2.8), Basis(), L.stone.lightened(.10), .02, .12); for q: Vector2 in [Vector2(-1.2, -1.1), Vector2(0, -1.1), Vector2(1.2, -1.1), Vector2(-1.2, 1.1), Vector2(0, 1.1), Vector2(1.2, 1.1)]: if c.r(0, 1) < .8: c.slab(p + Vector3(q.x, y + .55, q.y), Vector3(.62, .62, .5), Basis(), L.stone, .03, .12)
	wheel(c, p + Vector3(0, y + .2, 0), 1.0); c.leaves(p + Vector3(-.9, y * .7, 1.2), .6, 1.0, VINE, 6); c.leaves(p + Vector3(.9, .5, 1.2), .8, .7, VINE, 6)
static func wheel(c: RefCounted, p: Vector3, s: float) -> void:
	c.pipe([p, p + Vector3(0, 3.4 * s, 0)], [.11 * s, .06 * s], BRONZE, 5); var m := p + Vector3(0, 2.5 * s, 0); var pts: Array = []; var w: Array = []; for k in 13: var a := TAU * k / 12; pts.append(m + Vector3(cos(a), sin(a), 0) * 1.05 * s); w.append(.085 * s)
	c.pipe(pts, w, BRASS, 4); for k in 3: var a := PI * k / 3; var d := Vector3(cos(a), sin(a), 0) * 1.35 * s; c.pipe([m - d, m + d], [.055 * s, .055 * s], BRONZE, 4)

## What floats in the distance: an island with a tower, arches or a dome, and water falling out of it into the clouds.
static func far(c: RefCounted, L: Dictionary, i: int, s: float) -> void:
	for k in 6: var a: float = TAU * k / 6.0 + c.r(-.3, .3); var d: float = c.r(1.4, 3.0) * s if k else 0.0; c.column(Vector3(cos(a) * d, 0, sin(a) * d), c.r(1.5, 2.5) * s, c.r(-1.6, -.2) * s if k else 0.0, c.r(-13.0, -8.0) * s, 7, .18, (L.lid as Color).lerp(VINE, .25), L.rock, L.low, .14)
	match i:
		0: tower(c, Vector3(-.4, 0, 0) * s, 6.0 * s, L); c.slab(Vector3(1.9, 1.4, .3) * s, Vector3(1.4, 2.8, 1.5) * s, Basis(), L.stone, .03, .08)
		1: arcade(c, Vector3(0, -.1, .2) * s, Basis(), 3, 2.6 * s, L); wheel(c, Vector3(-2.2, 0, -1.2) * s, 1.7 * s)
		2: observatory(c, Vector3.ZERO, .72 * s, L)
		_: tower(c, Vector3(.6, 0, -.3) * s, 4.2 * s, L); arcade(c, Vector3(-2.0, -.2, .8) * s, Basis(Vector3.UP, .3), 1, 2.4 * s, L)
	if i != 2: var w := .85 * s; var x := (1.7 if i % 2 else -1.5) * s; var z := 3.1 * s; for k in 4: var y0 := (-.3 - k * 3.4) * s; var y1 := y0 - 3.4 * s; c.quad(Vector3(x - w, y0, z), Vector3(x + w, y0, z), Vector3(x + w * 1.06, y1, z + .2 * s), Vector3(x - w * 1.06, y1, z + .2 * s), (L.fluid as Color).lerp(Color.WHITE, .25 + .1 * k), Vector3.BACK, .55); c.quad(Vector3(x - w * .3, y0, z + .02), Vector3(x + w * .1, y0, z + .02), Vector3(x + w * .1, y1, z + .22 * s), Vector3(x - w * .35, y1, z + .22 * s), Color(.95, 1.0, 1.0), Vector3.BACK, .7)
