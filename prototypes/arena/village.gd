extends RefCounted
## What stands at home: a round island with a compass in the middle, and four smaller ones around it on rope bridges.
## A workshop, a glass garden, a market, and a dock with a balloon.

const Level := preload("res://level.gd"); const GLASS := preload("res://glass.gdshader")
const SHOP := Vector2(-16.8, -10.2); const GARDEN := Vector2(-16.4, 9.8); const MARKET := Vector2(19.4, 4.4); const DOCK := Vector2(13.2, -14.4)
const WOOD := Color("8a5b46"); const DARK := Color("5e3f40"); const COPPER := Color("b8694c"); const GOLD := Color("d9a03c"); const TEAL := Color("22a698"); const LEAF := Color("1c8060"); const YELLOW := Color("eab127"); const ORANGE := Color("d85c2e"); const CREAM := Color("e6d5c4"); const VIOLET := Color("a56bf0"); const CYAN := Color("4fd8f5")

static func plan() -> Dictionary:
	var isles := [[Vector2.ZERO, 9.4, 8.4, .4], [SHOP, 7.9, 6.4, .1], [GARDEN, 7.4, 6.2, .5], [MARKET, 7.6, 6.4, .3], [DOCK, 6.4, 4.8, .0]]; var bridges: Array = []; var main := round_(isles[0])
	for i in range(1, 5): var o: Vector2 = (isles[i][0] as Vector2).normalized(); var a := o * (Level.reach(main, o.angle()) - .7); var b: Vector2 = isles[i][0] - o * (Level.reach(moved_(isles[i]), (-o).angle()) - .7); bridges.append([a, b])
	var blocks := [[Vector3(-19.4, 0, -13.2), 2.1], [Vector3(-16.2, 0, -13.2), 2.1], [Vector3(-22.6, 0, -11.0), 1.0], [Vector3(-18.6, 0, 8.2), 3.45], [Vector3(17.6, 0, 1.9), 1.75], [Vector3(20.4, 0, 1.9), 1.75], [Vector3(23.2, 0, 1.9), 1.75], [Vector3(15.2, 0, -15.6), 1.35], [Vector3(24.7, 0, 5.4), .5]]
	for q: Vector2 in posts(): blocks.append([Vector3(q.x, 0, q.y), .62])
	return {"look": 2, "home": true, "main": main, "isles": isles, "bridges": bridges, "blocks": blocks}
static func round_(q: Array) -> PackedVector2Array:
	var p := PackedVector2Array(); for i in 14: var a := TAU * (i + .5) / 14; p.append(q[0] + Vector2(cos(a) * q[1], sin(a) * q[2]) * (1.0 + .035 * sin(i * 2.6)))
	return p
static func moved_(q: Array) -> PackedVector2Array:
	var p := PackedVector2Array(); for i in 8: var a := TAU * (i + .5) / 8 + float(q[3]) * .3; p.append(Vector2(cos(a) * q[1], sin(a) * q[2]))
	return p
## Where the four crystal posts stand: beside the bridges, on the far side, so nobody walks into them.
static func posts() -> Array: return [SHOP, GARDEN, MARKET, DOCK].map(func(q: Vector2) -> Vector2: var o := q.normalized(); var s := o.orthogonal() * signf(o.orthogonal().y) * -1.0; return o * 7.0 + s * 2.35)

static func bridge_poly(q: Array) -> PackedVector2Array: var a: Vector2 = q[0]; var b: Vector2 = q[1]; var s := (b - a).normalized().orthogonal() * 1.35; return PackedVector2Array([a - s, a + s, b + s, b - s])

static func jobs(w: Node3D, c: RefCounted, node: Node3D, P: Dictionary, L: Dictionary) -> Array:
	return [_middle.bind(w, c, node, P, L), _workshop.bind(w, c), _garden.bind(w, c, node, L), _market.bind(w, c), _dock.bind(w, c), _green.bind(w, c, node, P, L)]

static func at(q: Vector2, x: float, y: float, z: float) -> Vector3: return Vector3(q.x + x, y, q.y + z)

static func _middle(_w: Node3D, c: RefCounted, _node: Node3D, P: Dictionary, L: Dictionary) -> void:
	for q: Array in P.bridges: _bridge(c, q[0], q[1])
	for q: Vector2 in posts():
		var p := Vector3(q.x, 0, q.y); c.slab(p + Vector3(0, .12, 0), Vector3(1.15, .34, 1.15), Basis(), L.stone.darkened(.10)); c.slab(p + Vector3(0, .72, 0), Vector3(.82, 1.0, .82), Basis(), L.stone); c.slab(p + Vector3(0, 1.28, 0), Vector3(1.05, .20, 1.05), Basis(), L.stone.lightened(.06)); c.crystal(p + Vector3(0, 1.42, 0), .34, 1.15, Vector3.ZERO, VIOLET.lerp(CYAN, .35), 6, .35)
	# flat stones from the compass to every bridge
	for q: Array in P.bridges:
		var o: Vector2 = (q[0] as Vector2).normalized(); var n := int((q[0].length() - 4.9) / 1.05) + 1
		for i in n: var m: Vector2 = o * (5.2 + i * 1.05) + o.orthogonal() * c.r(-.22, .22); c.slab(Vector3(m.x, -.03, m.y), Vector3(c.r(1.3, 1.8), .12, c.r(.75, .95)), Basis(Vector3.UP, -o.angle() + PI * .5 + c.r(-.15, .15)), c.tone(L.stone, .05), .04, .12)

## Planks, posts and a sagging rope.
static func _bridge(c: RefCounted, a2: Vector2, b2: Vector2) -> void:
	var a := Vector3(a2.x, 0, a2.y); var b := Vector3(b2.x, 0, b2.y); var d := (b - a); var l := d.length(); d /= l; var s := d.cross(Vector3.UP); var t := Basis(s, Vector3.UP, -d); var n := int(l / .46)
	for i in n: c.slab(a + d * (i + .5) * l / n + Vector3(0, -.04 + c.r(-.02, .02), 0), Vector3(2.5 + c.r(-.12, .12), .13, l / n * .90), t.rotated(Vector3.UP, c.r(-.03, .03)), c.tone(WOOD, .10), .01, .10)
	for k: float in [-1, 1]:
		c.slab(a.lerp(b, .5) + s * k * 1.05 + Vector3(0, -.20, 0), Vector3(.20, .22, l * .96), t, DARK, .0, .1); var many := maxi(2, roundi(l / 2.0)); var last := Vector3.ZERO
		for i in many + 1:
			var p := a.lerp(b, (i + .0) / many) + s * k * 1.30; c.slab(p + Vector3(0, .42, 0), Vector3(.26, 1.16, .26), t, DARK, .01, .1); c.slab(p + Vector3(0, 1.02, 0), Vector3(.34, .12, .34), t, GOLD.darkened(.12), .0, .15)
			if i > 0: c.pipe([last + Vector3(0, .82, 0), last.lerp(p, .33) + Vector3(0, .60, 0), last.lerp(p, .67) + Vector3(0, .60, 0), p + Vector3(0, .82, 0)], [.05, .05, .05, .05], Color("d9b27a"), 5)
			last = p

## A cloth on two or four poles, sagging in the middle.
static func _awning(c: RefCounted, p: Vector3, w: float, d: float, high: float, low: float, col: Color, poles := true) -> void:
	var n := 4
	for i in n:
		for j in 3:
			var q := func(x: int, z: int) -> Vector3: var u := float(x) / n; var v := float(z) / 3; return p + Vector3((u - .5) * w, lerpf(high, low, v) - .30 * sin(u * PI) * (.4 + .6 * sin(v * PI)), (v - .5) * d)
			c.quad(q.call(i, j), q.call(i + 1, j), q.call(i + 1, j + 1), q.call(i, j + 1), c.tone(col if (i + j) % 2 else col.lightened(.07), .02), Vector3(0, 1, .4))
	for i in 5: var x := (float(i) / 4 - .5) * w * .9; var y := low - .30 * sin((float(i) / 4 * .9 + .05) * PI) * .4; c.tri(p + Vector3(x - w * .12, y, d * .5 + .01), p + Vector3(x + w * .12, y, d * .5 + .01), p + Vector3(x, y - .34, d * .5 + .03), col.darkened(.08), Vector3(0, 0, 1))
	if poles: for x: float in [-1, 1]: c.pipe([p + Vector3(x * w * .5, 0, d * .5), p + Vector3(x * w * .5, low + .12, d * .5)], [.11, .09], DARK, 6); c.pipe([p + Vector3(x * w * .5, 0, -d * .5), p + Vector3(x * w * .5, high + .12, -d * .5)], [.11, .09], DARK, 6)

## A long flag with the twin star on it.
static func _flag(c: RefCounted, p: Vector3, w: float, h: float, col: Color) -> void:
	c.quad(p + Vector3(-w * .5, 0, 0), p + Vector3(w * .5, 0, 0), p + Vector3(w * .5, -h, .06), p + Vector3(-w * .5, -h, .06), col, Vector3(0, 0, 1)); c.tri(p + Vector3(-w * .5, -h, .06), p + Vector3(0, -h, .06), p + Vector3(-w * .5, -h - w * .55, .08), col.darkened(.05), Vector3(0, 0, 1)); c.tri(p + Vector3(0, -h, .06), p + Vector3(w * .5, -h, .06), p + Vector3(w * .5, -h - w * .55, .08), col.darkened(.05), Vector3(0, 0, 1))
	_star(c, p + Vector3(0, -h * .52, .10), w * .34, CREAM)
static func _star(c: RefCounted, p: Vector3, s: float, col: Color) -> void:
	for k: float in [-1, 1]: c.tri(p + Vector3(k * s * .08, s * 1.1, 0), p + Vector3(k * s * .62, -.05 * s, 0), p + Vector3(k * s * .08, -.05 * s, 0), col, Vector3.BACK); c.tri(p + Vector3(k * s * .72, -.22 * s, 0), p + Vector3(k * s * 1.0, -.95 * s, 0), p + Vector3(k * s * .12, -.22 * s, 0), col, Vector3.BACK)
	c.tri(p + Vector3(-.08 * s, -.3 * s, 0), p + Vector3(.08 * s, -.3 * s, 0), p + Vector3(0, -1.0 * s, 0), col, Vector3.BACK)
static func _lantern(c: RefCounted, p: Vector3) -> void: c.pipe([p + Vector3(0, .5, 0), p + Vector3(0, .28, 0)], [.03, .03], DARK, 5); c.turned(p, [[.16, .22, DARK], [.05, .32, DARK], [0, .32, DARK]], 6); c.turned(p + Vector3(0, -.12, 0), [[0, 0, Color("ffd97a"), .9], [.12, .02, Color("ffd97a"), .9], [.15, .18, Color("ffe9a8"), .9], [.10, .34, Color("ffd97a"), .9]], 6); c.turned(p + Vector3(0, -.16, 0), [[0, 0, DARK], [.15, 0, DARK], [.15, .05, DARK]], 6)
## A wooden board with a gold edge. The picture on it is drawn by the caller, .16 in front.
static func _board(c: RefCounted, p: Vector3, w: float, h: float, col: Color) -> void: c.slab(p, Vector3(w, h, .14), Basis(), GOLD.darkened(.08), .0, .14); c.slab(p + Vector3(0, 0, .05), Vector3(w * .84, h * .82, .14), Basis(), col, .0, .12)

## The workshop: a round teal roof on copper ribs, open at the front.
static func _workshop(w: Node3D, c: RefCounted) -> void:
	var p := at(SHOP, -1.0, 0, -3.0); var r := 3.5; var wall := 1.5; var dep := 3.8; var inside := Color("3d2e44")
	c.slab(p + Vector3(0, .02, 0), Vector3(r * 2 + .7, .22, dep + .9), Basis(), Color("8f8088"), .02, .05)
	for i in 9:
		var a := PI * (i + .5) / 9; var o := Vector3(cos(a) * r, wall + sin(a) * r * .86, 0); var tilt := Basis(Vector3.BACK, atan2(sin(a) * .86, cos(a)) - PI * .5)
		for j in 3: c.slab(p + o + Vector3(0, 0, (j - 1) * dep * .333), Vector3(1.24, .15, dep * .325), tilt, TEAL.lightened(.08) if (i + j) % 2 else TEAL, .0, .05)
	for z: float in [-.5, -.17, .17, .53]:
		var arc: Array = []; var th: Array = []; for i in 13: var a := PI * i / 12; arc.append(p + Vector3(cos(a) * (r + .12), wall + sin(a) * (r + .12) * .86, z * dep)); th.append(.15 if absf(z) > .4 else .09)
		c.pipe(arc, th, COPPER, 6)
	for x: float in [-1, 1]:
		c.slab(p + Vector3(x * r, wall * .5, 0), Vector3(.24, wall, dep), Basis(), WOOD.darkened(.1), .0, .05)
		for z: float in [-.5, .53]: c.slab(p + Vector3(x * r, wall * .5 + .05, z * dep), Vector3(.42, wall + .2, .42), Basis(), DARK, .0, .1)
	for i in 10:   # the back wall, dark, so the things in front of it stand out
		var a := PI * i / 10; var b := PI * (i + 1) / 10; c.tri(p + Vector3(0, .1, -dep * .30), p + Vector3(cos(a) * r, wall + sin(a) * r * .86, -dep * .30), p + Vector3(cos(b) * r, wall + sin(b) * r * .86, -dep * .30), inside, Vector3.BACK)
	c.quad(p + Vector3(-r, .1, -dep * .30), p + Vector3(r, .1, -dep * .30), p + Vector3(r, wall, -dep * .30), p + Vector3(-r, wall, -dep * .30), inside, Vector3.BACK); c.slab(p + Vector3(.2, 2.55, -dep * .26), Vector3(2.2, .22, .10), Basis(), CYAN, .0, .3, 1.1); c.slab(p + Vector3(-2.4, 1.5, -dep * .26), Vector3(.20, 1.5, .10), Basis(), Color("ffd070"), .0, .3, .9)
	c.slab(p + Vector3(.1, .86, .1), Vector3(3.2, .16, 1.1), Basis(), WOOD, .0, .06); for x: float in [-1.3, 1.5]: c.slab(p + Vector3(x, .42, .1), Vector3(.22, .8, .9), Basis(), DARK, .0, .06)
	c.slab(p + Vector3(-.2, 1.16, .1), Vector3(1.5, .20, .20), Basis(Vector3.BACK, .06), Color("8f6bd8"), .0, .2); c.slab(p + Vector3(.45, 1.02, .1), Vector3(.24, .30, .18), Basis(), Color("4a4a72"), .0, .1); c.slab(p + Vector3(-.95, 1.14, .1), Vector3(.5, .10, .10), Basis(), CYAN, .0, .1, .9)
	# the sign: two crossed spanners
	var s := p + Vector3(1.2, 4.35, dep * .5 + .35); _board(c, s, 1.7, 1.45, Color("7a4c3e")); for k: float in [-1, 1]: var b := Basis(Vector3.BACK, k * .78); c.slab(s + Vector3(0, 0, .16 + .02 * k), Vector3(.17, 1.02, .05), b, CREAM, .0, .1); for e: float in [-1, 1]: c.slab(s + b * Vector3(.09, .50 * e, 0) + Vector3(0, 0, .16 + .02 * k), Vector3(.14, .26, .05), b, CREAM, .0, .1); c.slab(s + b * Vector3(-.09, .50 * e, 0) + Vector3(0, 0, .16 + .02 * k), Vector3(.14, .26, .05), b, CREAM, .0, .1)
	# chimney, dish, and a pipe along the side
	var y := wall + r * .86; c.turned(p + Vector3(-1.1, y - .5, -.5), [[.42, 0, COPPER], [.42, .9, COPPER], [.56, .95, COPPER.lightened(.1)], [.56, 1.15, COPPER.lightened(.1)], [.42, 1.2, COPPER], [.42, 1.6, COPPER], [.62, 1.65, COPPER.lightened(.12)], [.62, 1.95, COPPER.lightened(.12)], [.40, 1.96, DARK], [0, 1.80, DARK]], 9)
	c.pipe([p + Vector3(1.6, y - .6, -.8), p + Vector3(1.6, y + .7, -.8)], [.10, .10], DARK, 6); for i in 10: var a := TAU * i / 10; var b := TAU * (i + 1) / 10; var f := Basis(Vector3(1, 0, 0), .85) * Basis(Vector3.BACK, -.35); var m := p + Vector3(1.7, y + .95, -.7); c.tri(m, m + f * Vector3(cos(a), .28, sin(a)) * 1.05, m + f * Vector3(cos(b), .28, sin(b)) * 1.05, Color("efe3da"), f.y); c.tri(m + f * Vector3(0, -.1, 0), m + f * Vector3(cos(a), .24, sin(a)) * 1.05, m + f * Vector3(cos(b), .24, sin(b)) * 1.05, Color("9a8c98"), -f.y)
	c.pipe([p + Vector3(1.7, y + .95, -.7), p + Vector3(1.85, y + 1.75, .1)], [.05, .05], DARK, 5); c.crystal(p + Vector3(1.85, y + 1.70, .1), .10, .28, Vector3.ZERO, ORANGE, 5, .8)
	c.pipe([p + Vector3(-r - .1, .2, -1.6), p + Vector3(-r - .7, .5, -1.5), p + Vector3(-r - .7, 2.6, -1.5), p + Vector3(-r - .1, 3.0, -1.4)], [.20, .20, .20, .20], COPPER, 7)
	_awning(c, at(SHOP, -6.0, 0, -1.0), 2.4, 2.6, 2.7, 2.1, YELLOW); w._crate(c, at(SHOP, -6.3, .50, -1.2), 1.0, .2); w._crate(c, at(SHOP, -5.3, .42, -.5), .84, .5); w._crate(c, at(SHOP, 3.7, .46, -2.6), .92, .35)

## The glass garden: a dome on brass ribs with crystals growing in it.
static func _garden(w: Node3D, c: RefCounted, node: Node3D, L: Dictionary) -> void:
	var p := at(GARDEN, -2.2, 0, -1.6); var r := 3.2; var g: RefCounted = w.Craft.new(5); var brass := Color("b87d40"); var rows := [[r, 0.0], [r, 1.7], [r * .80, 3.0], [r * .42, 3.85], [.0, 4.05]]; var n := 8; var spot := func(i: int, j: int) -> Vector3: var a := TAU * i / n + .2; return p + Vector3(cos(a) * rows[j][0], rows[j][1], sin(a) * rows[j][0])
	c.turned(p + Vector3(0, -.05, 0), [[r + .35, 0, L.stone], [r + .35, .30, L.stone], [r - .1, .32, L.stone], [r - .1, .12, Color("5a4a5e")], [0, .12, Color("5a4a5e")]], 8, .2)
	for i in n:
		var door := i == 1
		for j in 4:
			if not (door and j == 0): c.pipe([spot.call(i, j), spot.call(i, j + 1)], [.09, .08], brass, 5)
			if j < 3 and j > 0 or j == 0 and not door: c.pipe([spot.call(i, j + 1), spot.call(i + 1, j + 1)], [.08, .08], brass, 5)
			if door and j == 0: continue
			var a: Vector3 = spot.call(i, j); var b: Vector3 = spot.call(i + 1, j); var d: Vector3 = spot.call(i, j + 1); var e: Vector3 = spot.call(i + 1, j + 1); var out: Vector3 = (a + b + d + e) * .25 - p - Vector3(0, 1.0, 0); g.tri(a, b, d, g.tone(Color("a8ecff"), .10), out); g.tri(b, e, d, g.tone(Color("c8f6ff"), .10), out)
	for i in 2: c.pipe([spot.call(1 + i, 0), spot.call(1 + i, 1)], [.14, .14], WOOD, 6)
	var glass := MeshInstance3D.new(); glass.mesh = g.done(); var m := ShaderMaterial.new(); m.shader = GLASS; glass.material_override = m; glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(glass)
	c.cluster(p + Vector3(-.6, .1, -.4), 2.3, VIOLET, 7, .35); c.cluster(p + Vector3(1.3, .1, -.9), 1.4, Color("8fd0ff"), 5, .35); for q: Array in [[-1.6, .9, .55], [.6, -1.6, .6], [-1.9, -.9, .6], [1.7, .5, .45]]: c.leaves(p + Vector3(q[0], .5, q[1]), q[2], .8, LEAF.lightened(.12), 7)
	var s := p + Vector3(.95, 2.35, r + .10); _board(c, s, 1.35, 1.2, Color("3f9a52")); c.tri(s + Vector3(0, -.36, .16), s + Vector3(-.36, .22, .16), s + Vector3(-.03, .02, .16), CREAM, Vector3.BACK); c.tri(s + Vector3(0, -.36, .17), s + Vector3(.40, .34, .17), s + Vector3(.03, .06, .17), CREAM, Vector3.BACK)
	# a tank of something green and good, with copper pipes
	var t := p + Vector3(-r - .9, 0, -.6); c.turned(t, [[.62, -.1, COPPER], [.62, .5, COPPER], [.46, .55, Color("38e0a0"), .7], [.46, 2.1, Color("8ff5c8"), .7], [.62, 2.15, COPPER], [.62, 2.7, COPPER], [.36, 2.9, COPPER], [0, 2.9, COPPER]], 8); c.pipe([t + Vector3(0, 2.8, 0), t + Vector3(0, 3.7, 0), t + Vector3(.9, 3.9, 0), t + Vector3(1.6, 3.1, .1)], [.17, .17, .17, .17], COPPER, 7)
	for q: Array in [[-1.0, 4.35, 1.5], [3.3, 2.0, 1.2]]:
		var b := at(GARDEN, q[0], .26, q[1]); c.slab(b, Vector3(q[2], .52, .62), Basis(), WOOD, .0, .08); for i in 5: var x: float = (i - 2) * q[2] * .19; c.leaves(b + Vector3(x, .34, c.r(-.1, .1)), .22, .8, LEAF.lightened(.2), 5); c.crystal(b + Vector3(x, .40, 0), .08, c.r(.45, .75), Vector3(c.r(-.1, .1), 0, 0), Color("a98bff"), 5, .15)

## The market: three cloths, a counter, lamps, and a rug out front.
static func _market(w: Node3D, c: RefCounted) -> void:
	var p := at(MARKET, 1.0, 0, -2.6); c.slab(p + Vector3(0, 1.15, -1.35), Vector3(7.6, 2.3, .20), Basis(), WOOD.darkened(.28), .0, .03)
	for i in 5: c.slab(p + Vector3(-3.8 + i * 1.9, 1.55, -1.15), Vector3(.26, 3.3, .26), Basis(), DARK, .0, .08)
	c.slab(p + Vector3(0, 3.15, -1.15), Vector3(8.0, .22, .24), Basis(), DARK, .0, .08); _awning(c, p + Vector3(-2.55, 0, .1), 2.6, 2.7, 3.2, 2.45, ORANGE); _awning(c, p + Vector3(0, 0, .0), 2.5, 2.4, 3.65, 3.0, YELLOW, false); _awning(c, p + Vector3(2.55, 0, .1), 2.6, 2.7, 3.2, 2.45, ORANGE)
	c.slab(p + Vector3(0, .46, .35), Vector3(3.6, .86, .80), Basis(), WOOD, .0, .05); c.slab(p + Vector3(0, .94, .35), Vector3(3.9, .14, 1.0), Basis(), WOOD.lightened(.16), .0, .08); c.slab(p + Vector3(0, .50, .77), Vector3(1.1, .80, .06), Basis(), Color("d8366a"), .0, .02); _star(c, p + Vector3(0, .56, .82), .24, CREAM)
	var s := p + Vector3(0, 2.45, -.95); _flag(c, s + Vector3(0, .75, 0), 1.5, 1.3, ORANGE.darkened(.05)); c.crystal(p + Vector3(-1.4, 1.0, .35), .16, .55, Vector3.ZERO, CYAN, 6, .4); c.crystal(p + Vector3(-1.1, 1.0, .45), .11, .36, Vector3(.1, 0, 0), VIOLET, 6, .4); c.turned(p + Vector3(1.25, 1.0, .35), [[0, 0, GOLD], [.20, .02, GOLD], [.24, .22, GOLD], [.12, .36, GOLD], [.15, .42, GOLD], [0, .42, GOLD]], 8)
	w._crate(c, p + Vector3(-2.9, .42, .5), .84, .1); c.cluster(p + Vector3(-2.9, .82, .5), .85, VIOLET, 5, .35); w._crate(c, p + Vector3(2.8, .44, .4), .88, -.2); c.slab(p + Vector3(2.8, 1.0, .4), Vector3(.5, .26, .4), Basis(Vector3.UP, .3), Color("35c8ff"), .0, .1); for x: float in [-1.35, 1.35, 3.7]: _lantern(c, p + Vector3(x, 2.35, 1.3))
	var rug := at(MARKET, .4, .035, 1.2); c.slab(rug, Vector3(5.6, .07, 1.9), Basis(), ORANGE, .0, .02); c.slab(rug + Vector3(0, .02, 0), Vector3(5.1, .07, 1.5), Basis(), Color("ffb347"), .0, .02); for i in 5: c.slab(rug + Vector3(-2.0 + i, .035, 0), Vector3(.62, .07, .62), Basis(Vector3.UP, PI * .25), Color("d8366a") if i % 2 == 0 else ORANGE, .0, .02)
	c.slab(at(MARKET, 5.8, .45, 2.3), Vector3(1.1, 1.0, 1.0), Basis(Vector3.UP, .5), Color("9d8f96")); w._crate(c, at(MARKET, -5.3, .42, -2.2), .84, .6)

## The dock: planks over the edge, and a balloon that takes you off to practise.
static func _dock(w: Node3D, c: RefCounted) -> void:
	var p := at(DOCK, .4, 0, -.2)
	for i in 11: c.slab(p + Vector3(-4.6 + i * .92, .02, 0), Vector3(.86, .12, 7.4 + c.r(-.3, .3)), Basis(Vector3.UP, c.r(-.01, .01)), c.tone(WOOD, .10), .01, .08)
	for x: float in [-4.4, 0.0, 4.4]: c.slab(p + Vector3(x, .55, -3.6), Vector3(.30, 1.3, .30), Basis(), DARK, .01, .1); c.slab(p + Vector3(x, -.9, 3.7), Vector3(.34, 2.0, .34), Basis(), DARK, .01, .1); c.pipe([p + Vector3(x, -.6, 3.6), p + Vector3(x * .8, -2.6, 2.0)], [.14, .14], DARK, 5)
	c.slab(p + Vector3(0, -.18, 3.72), Vector3(9.6, .26, .22), Basis(), DARK, .0, .05); c.pipe([p + Vector3(-4.4, 1.1, -3.6), p + Vector3(-2.2, .8, -3.6), p + Vector3(0, 1.1, -3.6), p + Vector3(2.2, .8, -3.6), p + Vector3(4.4, 1.1, -3.6)], [.05, .05, .05, .05, .05], Color("d9b27a"), 5)
	for x: float in [-4.4, 4.6]: c.pipe([p + Vector3(x, 0, 2.9 if x > 0 else -3.2), p + Vector3(x, 3.6, 2.9 if x > 0 else -3.2)], [.09, .07], DARK, 6); var f := p + Vector3(x, 3.5, 2.9 if x > 0 else -3.2); c.quad(f, f + Vector3(1.4, -.1, .1), f + Vector3(1.4, -.75, .1), f + Vector3(0, -.85, 0), YELLOW, Vector3.BACK); c.tri(f + Vector3(1.4, -.1, .1), f + Vector3(1.95, -.3, .1), f + Vector3(1.4, -.42, .1), YELLOW.darkened(.05), Vector3.BACK); c.tri(f + Vector3(1.4, -.42, .1), f + Vector3(1.95, -.7, .1), f + Vector3(1.4, -.75, .1), YELLOW.darkened(.05), Vector3.BACK); _star(c, f + Vector3(.65, -.42, .13), .24, CREAM)
	w._crate(c, p + Vector3(4.0, .5, .6), .95, .2); w._crate(c, p + Vector3(-3.8, .45, -2.3), .86, .4); _flag(c, p + Vector3(-2.2, -.3, 3.86), 1.1, 1.7, YELLOW)
	# basket and balloon
	var b := at(DOCK, 2.0, 0, -1.2); c.slab(b + Vector3(0, .55, 0), Vector3(1.7, .95, 1.5), Basis(), Color("c98a4a"), .0, .06); for k: float in [.18, .62, 1.02]: c.slab(b + Vector3(0, k, 0), Vector3(1.86, .16, 1.66), Basis(), DARK if k > .9 or k < .3 else GOLD, .0, .05)
	var m := b + Vector3(0, 6.3, 0); var rows := [[.55, -3.1], [1.25, -2.3], [2.25, -1.0], [2.65, .2], [2.35, 1.35], [1.45, 2.25], [0.0, 2.65]]; var n := 12
	for i in n:
		var u := TAU * i / n; var v := TAU * (i + 1) / n; var col: Color = [ORANGE, CREAM, YELLOW, CREAM][i % 4]
		for j in rows.size() - 1:
			var q := func(a: float, k: int) -> Vector3: return m + Vector3(cos(a) * rows[k][0], rows[k][1], sin(a) * rows[k][0])
			var x: Color = col if j != 1 else ORANGE.darkened(.06); c.quad(q.call(u, j), q.call(v, j), q.call(v, j + 1), q.call(u, j + 1), c.tone(x, .02), Vector3(cos((u + v) * .5), rows[j][1] * .35, sin((u + v) * .5)))
	for k in 4: var a := TAU * (k + .5) / 4; c.pipe([b + Vector3(cos(a) * .95, 1.0, sin(a) * .85), m + Vector3(cos(a) * 1.2, -2.35, sin(a) * 1.2)], [.04, .04], Color("d9b27a"), 4)
	c.turned(b + Vector3(0, 2.9, 0), [[.22, 0, COPPER], [.30, .22, COPPER], [.16, .30, CYAN, .9], [0, .42, CYAN, .9]], 7); _star(c, m + Vector3(0, .15, 2.72), .85, ORANGE if (n / 4) % 2 else CREAM)

## Trees, water, and everything that hangs off the edges.
static func _green(w: Node3D, c: RefCounted, node: Node3D, P: Dictionary, L: Dictionary) -> void:
	var trunk := Color("6a4540"); var main: PackedVector2Array = P.main
	var p: Vector3 = w._ledge(c, main, -PI * .5 - .02, 1.3, 1.9, .1, L); c.tree(p, 3.8, trunk, LEAF, Vector3(.1, 0, 0)); p = w._ledge(c, main, PI * .5 + .55, 1.4, 1.7, -2.4, L); c.leaves(p + Vector3(0, .4, 0), .8, .7, LEAF.lightened(.15), 7)
	c.tree(at(SHOP, -5.6, 0, -4.6), 6.6, trunk, LEAF, Vector3(-.2, 0, 0)); c.tree(at(SHOP, 5.3, 0, -4.0), 4.6, trunk, LEAF.lightened(.05), Vector3(.2, 0, 0)); c.tree(at(MARKET, 5.4, 0, -4.7), 6.2, trunk, LEAF, Vector3(.2, 0, 0)); c.tree(at(GARDEN, -5.8, 0, 3.4), 4.2, trunk, LEAF.darkened(.06), Vector3(-.2, 0, 0)); c.tree(at(MARKET, -5.6, 0, -4.2), 3.0, trunk, LEAF.lightened(.08))
	for q: Array in [[-7.6, 2.2, .5], [6.9, 4.4, .55], [-3.4, 7.2, .4], [7.4, -4.0, .5], [.6, -7.5, .4]]: c.leaves(Vector3(q[0], .22, q[1]), q[2], .7, LEAF.lightened(.22), 6)
	# pipe and flag down the front of the rock
	c.pipe([Vector3(-3.3, 1.5, 8.0), Vector3(-3.3, -2.0, 8.9), Vector3(-4.3, -2.6, 8.7), Vector3(-4.3, -4.8, 8.0)], [.24, .24, .24, .24], COPPER, 8); c.turned(Vector3(-3.3, 1.4, 8.0), [[.34, 0, COPPER.lightened(.1)], [.34, .35, COPPER.lightened(.1)], [0, .36, DARK]], 8); c.pipe([Vector3(-3.3, 1.3, 8.0), Vector3(-1.2, 1.3, 8.6)], [.09, .09], DARK, 6); _flag(c, Vector3(-2.1, 1.2, 8.7), 1.2, 1.9, YELLOW)
	w._fall(node, Vector3(3.9, -.02, 7.0), 3.0, 2); w._fall(node, at(SHOP, 2.6, -.02, 5.5), 1.5, 2); w._fall(node, at(GARDEN, 3.0, -.02, 5.2), 1.6, 2); w._fall(node, at(MARKET, -2.6, -.02, 5.6), 1.7, 2)
	for q: Array in [[SHOP, 1.2, 3.4], [SHOP, 3.4, 1.4], [GARDEN, 2.6, .4], [GARDEN, 1.6, 3.4], [MARKET, -4.6, 2.6], [MARKET, -2.8, 3.8]]: c.slab(at(q[0], q[1], -.03, q[2]), Vector3(c.r(1.5, 2.1), .12, c.r(1.0, 1.4)), Basis(Vector3.UP, c.r(-.3, .3)), c.tone(L.stone, .05), .04, .12)
