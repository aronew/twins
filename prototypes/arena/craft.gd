extends RefCounted
## Builds low-poly things out of flat faces: rock, crystals, trees, stonework, machines. Every face has its own colour and crisp, slightly lit edges.

var st := SurfaceTool.new(); var rng := RandomNumberGenerator.new(); var at := Transform3D(); var count := 0

func _init(seed_ := 1) -> void: st.begin(Mesh.PRIMITIVE_TRIANGLES); rng.seed = seed_
func done() -> ArrayMesh: return st.commit()
func r(a: float, b: float) -> float: return rng.randf_range(a, b)
func tone(c: Color, by := .06) -> Color: var k := 1.0 + r(-by, by); return Color(c.r * k, c.g * k, c.b * k)

## One face. out points away from the middle of the thing. in_ marks sides that are not real edges (the cut across a square).
func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3, glow := 0.0, in_ := Vector3.ZERO) -> void:
	var n := (c - a).cross(b - a); if n.length_squared() < .0000001: return
	var e: Array = [Vector3(1, in_.y, in_.z), Vector3(in_.x, 1, in_.z), Vector3(in_.x, in_.y, 1)]; var p: Array = [a, b, c]   # distance from the side across from each corner
	if n.dot(out) < 0: n = -n; p = [a, c, b]; e = [e[0], e[2], e[1]]
	n = (at.basis * n).normalized()
	for i in 3: st.set_normal(n); st.set_color(col); st.set_uv(Vector2(e[i].x, e[i].y)); st.set_uv2(Vector2(e[i].z, glow)); st.add_vertex(at * (p[i] as Vector3))
	count += 1

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3, glow := 0.0) -> void:
	tri(a, b, c, col, out, glow, Vector3(0, 1, 0)); tri(a, c, d, col, out, glow, Vector3(0, 0, 1))

## A column with a cut corner all round the top. sides 5 to 8. Leaning and tapering down.
func column(p: Vector3, rad: float, top: float, bottom: float, sides: int, taper: float, lid: Color, side: Color, low: Color, wob := .16, glow := 0.0) -> void:
	var ring: Array = []; var spin := r(0, TAU)
	for i in sides: var a := spin + TAU * (i + r(-.18, .18)) / sides; ring.append(Vector3(cos(a), 0, sin(a)) * rad * r(1 - wob, 1 + wob))
	var mid := p + Vector3(0, top + rad * .03, 0); var tilt := Vector3(r(-.06, .06), 0, r(-.06, .06)); var h1 := top - (top - bottom) * r(.30, .45)
	for i in sides:
		var a: Vector3 = ring[i]; var b: Vector3 = ring[(i + 1) % sides]; var out := (a + b).normalized(); var up := func(v: Vector3, k: float, y: float) -> Vector3: return p + Vector3(v.x * k, y + v.x * tilt.x + v.z * tilt.z, v.z * k)
		tri(mid, up.call(a, .86, top), up.call(b, .86, top), tone(lid, .03), Vector3.UP, glow, Vector3(0, 1, 1)); quad(up.call(a, .86, top), up.call(b, .86, top), up.call(b, 1.0, top - rad * .13), up.call(a, 1.0, top - rad * .13), tone(lid.lightened(.10), .03), out + Vector3.UP, glow)
		var c := tone(side); quad(up.call(a, 1.0, top - rad * .13), up.call(b, 1.0, top - rad * .13), up.call(b, lerpf(1, taper, .35), h1), up.call(a, lerpf(1, taper, .35), h1), c, out, glow); quad(up.call(a, lerpf(1, taper, .35), h1), up.call(b, lerpf(1, taper, .35), h1), up.call(b, taper, bottom), up.call(a, taper, bottom), tone(side.lerp(low, .6)), out, glow)

func crystal(p: Vector3, rad: float, h: float, lean: Vector3, c: Color, sides := 6, glow := .14) -> void:
	var up := (Vector3.UP + lean).normalized(); var x := up.cross(Vector3.BACK).normalized(); var z := x.cross(up); var tip := p + up * h + x * rad * r(-.2, .2)
	for i in sides:
		var a := TAU * i / sides; var b := TAU * (i + 1) / sides; var va := x * cos(a) + z * sin(a); var vb := x * cos(b) + z * sin(b); var out := va + vb; var k := .5 + .5 * out.normalized().dot(Vector3(-.6, .5, .6).normalized()); var col := c.darkened(.38).lerp(c.lightened(.22), k)
		quad(p + va * rad * .62, p + vb * rad * .62, p + up * h * .30 + vb * rad, p + up * h * .30 + va * rad, col.darkened(.15), out, glow); quad(p + up * h * .30 + va * rad, p + up * h * .30 + vb * rad, p + up * h * .74 + vb * rad * .86, p + up * h * .74 + va * rad * .86, col, out, glow); tri(p + up * h * .74 + va * rad * .86, p + up * h * .74 + vb * rad * .86, tip, col.lightened(.12), out + up, glow)

func cluster(p: Vector3, size: float, c: Color, n := 5, glow := .14) -> void:
	crystal(p, .20 * size, 1.25 * size, Vector3(r(-.1, .1), 0, r(-.1, .1)), c, 6, glow)
	for i in n - 1: var a := TAU * (i + r(-.2, .2)) / (n - 1); var o := Vector3(cos(a), 0, sin(a)); crystal(p + o * .22 * size, r(.10, .16) * size, r(.5, .95) * size, o * r(.35, .75), c, 6, glow)

## A cut block. b turns it.
func slab(p: Vector3, s: Vector3, b: Basis, c: Color, rough := .05, bevel := .10, glow := 0.0) -> void:
	var h := s * .5; var v: Array = []; var k := minf(minf(h.x, h.y), h.z) * bevel * 2.0
	for i in 8: v.append(Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z) + Vector3(r(-1, 1), r(-1, 1), r(-1, 1)) * rough * minf(minf(s.x, s.y), s.z))
	# six faces pulled in a little, with a lighter strip along every edge between them
	var faces := [[0, 2, 3, 1, Vector3.FORWARD], [4, 6, 7, 5, Vector3.BACK], [0, 4, 6, 2, Vector3.LEFT], [1, 5, 7, 3, Vector3.RIGHT], [2, 6, 7, 3, Vector3.UP], [0, 4, 5, 1, Vector3.DOWN]]; var put := func(i: int, n: Vector3) -> Vector3:
		var q: Vector3 = v[i]; var sgn := Vector3(signf(q.x), signf(q.y), signf(q.z)); return p + b * (q - sgn * (Vector3.ONE - n.abs()) * k)
	for f: Array in faces: var n: Vector3 = f[4]; quad(put.call(f[0], n), put.call(f[1], n), put.call(f[2], n), put.call(f[3], n), tone(c, .04), b * n, glow)
	for e: Array in [[2, 3, 1, 4], [6, 7, 1, 5], [2, 6, 1, 2], [3, 7, 1, 3], [4, 6, 5, 2], [5, 7, 5, 3], [0, 2, 4, 2], [1, 3, 4, 3], [0, 1, 0, 0]]:
		if e[2] == e[3]: continue
		var n1: Vector3 = [Vector3.FORWARD, Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][e[2]]; var n2: Vector3 = [Vector3.ZERO, Vector3.ZERO, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][e[3]]
		quad(put.call(e[0], n1), put.call(e[1], n1), put.call(e[1], n2), put.call(e[0], n2), c.lightened(.16), b * (n1 + n2), glow)

## A shape turned round an upright line: rows of [radius, height, colour, glow].
func turned(p: Vector3, rows: Array, sides := 10, spin := 0.0) -> void:
	for j in rows.size() - 1:
		var q: Array = rows[j]; var w: Array = rows[j + 1]
		for i in sides:
			var a := spin + TAU * i / sides; var b := spin + TAU * (i + 1) / sides; var va := Vector3(cos(a), 0, sin(a)); var vb := Vector3(cos(b), 0, sin(b)); var out := va + vb + Vector3.UP * clampf((q[0] - w[0]) / maxf(absf(w[1] - q[1]), .02), -9, 9) * 2.0
			quad(p + va * q[0] + Vector3(0, q[1], 0), p + vb * q[0] + Vector3(0, q[1], 0), p + vb * w[0] + Vector3(0, w[1], 0), p + va * w[0] + Vector3(0, w[1], 0), tone(q[2], .045), out, q[3] if q.size() > 3 else 0.0)

## A round pipe or branch through a row of points.
func pipe(points: Array, radii: Array, c: Color, sides := 7) -> void:
	var rings: Array = []
	for i in points.size():
		var d: Vector3 = ((points[mini(i + 1, points.size() - 1)] as Vector3) - (points[maxi(i - 1, 0)] as Vector3)).normalized(); var x := d.cross(Vector3.BACK if absf(d.z) < .9 else Vector3.UP).normalized(); var y := x.cross(d); var ring: Array = []
		for k in sides: var a := TAU * k / sides; ring.append((points[i] as Vector3) + (x * cos(a) + y * sin(a)) * float(radii[i]))
		rings.append(ring)
	for i in points.size() - 1:
		for k in sides: var m := (k + 1) % sides; var out: Vector3 = rings[i][k] + rings[i][m] - 2 * (points[i] as Vector3); quad(rings[i][k], rings[i][m], rings[i + 1][m], rings[i + 1][k], tone(c, .07), out)

## A ball of leaves: a rough round shape, with leaves standing out of it.
func leaves(p: Vector3, rad: float, flat: float, c: Color, n := 9) -> void:
	var rings := 5; var pts: Array = []
	for j in rings + 1:
		var v := PI * j / rings; var ring: Array = []
		for i in n: var a := TAU * (i + .5 * (j % 2)) / n; ring.append(Vector3(sin(v) * cos(a), cos(v) * flat, sin(v) * sin(a)) * rad * r(.86, 1.12))
		pts.append(ring)
	for j in rings:
		for i in n:
			var a: Vector3 = pts[j][i]; var b: Vector3 = pts[j][(i + 1) % n]; var d: Vector3 = pts[j + 1][i]; var e: Vector3 = pts[j + 1][(i + 1) % n]; var k := lerpf(1.10, .62, float(j) / rings); var col := Color(c.r * k, c.g * k, c.b * k)
			tri(p + a, p + b, p + d, tone(col, .08), a + d); tri(p + b, p + e, p + d, tone(col, .08), b + e)
			if j < 4:   # a leaf lying over the join, pointing down and out
				var o := (a + b + d).normalized(); var side := o.cross(Vector3.UP).normalized() * rad * r(.17, .25); var root := p + (a + b) * .5 + o * rad * .03; var tip := root + (o * .55 + Vector3(0, -.75, 0)).normalized() * rad * r(.42, .62); var mid := root.lerp(tip, .45) + o * rad * .13; var lc := tone(col.lightened(.10), .10)
				tri(root, mid - side, mid + side, lc, o + Vector3.UP); tri(mid - side, tip, mid, lc.darkened(.06), o); tri(mid + side, tip, mid, lc.lightened(.05), o)

func tree(p: Vector3, h: float, trunk: Color, c: Color, lean := Vector3.ZERO) -> void:
	var a := p + Vector3(0, h * .32, 0) + lean * h * .16 + Vector3(r(-.1, .1), 0, 0) * h; var b := p + Vector3(0, h * .60, 0) + lean * h * .42; pipe([p + Vector3(0, -.2, 0), a, b, b + Vector3(0, h * .2, 0) + lean * h * .1], [h * .085, h * .055, h * .040, h * .02], trunk)
	for i in 4:
		var q := TAU * (i + r(-.2, .2)) / 4; var o := Vector3(cos(q), 0, sin(q)); var e := b + o * h * r(.24, .34) + Vector3(0, h * r(.10, .20), 0); pipe([b - Vector3(0, h * .1, 0), b.lerp(e, .5) + Vector3(0, -h * .02, 0), e], [h * .035, h * .026, h * .012], trunk, 5); leaves(e + Vector3(0, h * .06, 0), h * r(.20, .27), .60, c)
	leaves(b + Vector3(0, h * .30, 0), h * .32, .62, c.lightened(.04), 10)
