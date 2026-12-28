extends RefCounted
## Builds low-poly things out of flat faces: rock, crystals, trees, stonework, machines. Every face has its own colour and crisp, slightly lit edges.

var st := SurfaceTool.new(); var rng := RandomNumberGenerator.new(); var at := Transform3D(); var count := 0; var lamps: Array = []   # lights that stand on it (see yard.gd)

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

## A heap of leaves: a dark round middle, and small leaves all over it that take the light as one soft ball. Light and warm on top, dark and cool below.
## Each colour is grown four times and then copied.
static var _balls := {}
var rough := false   # for trees far away or far below: fewer and larger leaves
func leaves(p: Vector3, rad: float, flat: float, c: Color, _n := 9) -> void:
	var key := c.to_html(false) + str(rng.randi() % 4) + ("s" if rad < .7 else "r" if rough else ""); if not _balls.has(key): _balls[key] = _ball(c, 0 if rad < .7 else 1 if rough else 2, hash(key))
	st.append_from(_balls[key], 0, at * Transform3D(Basis(Vector3.UP, r(0, TAU)).scaled(Vector3(rad, rad * flat, rad)), p))
static func _ball(c: Color, fine: int, seed_: int) -> ArrayMesh:
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var g := RandomNumberGenerator.new(); g.seed = seed_; var warm := c.lerp(Color(1.0, .86, .42), .24).lightened(.12); var cold := c.lerp(Color(.22, .10, .40), .60)
	var leaf := func(v: Array, col: Color, n: Vector3) -> void:   # one leaf face, lit as if it were part of a ball, with no bright edges
		var f := ((v[2] as Vector3) - (v[0] as Vector3)).cross((v[1] as Vector3) - (v[0] as Vector3)); var order := [0, 1, 2] if f.dot(n) >= 0 else [0, 2, 1]
		for i: int in order: t.set_normal(n); t.set_color(col); t.set_uv(Vector2.ONE); t.set_uv2(Vector2(1, 0)); t.add_vertex(v[i])
	for j in 5:
		for i in 10:
			var on := func(v: int, k: int) -> Vector3: return Vector3(sin(PI * v / 5.0) * cos(TAU * k / 10.0), cos(PI * v / 5.0), sin(PI * v / 5.0) * sin(TAU * k / 10.0))
			for q: Array in [[[j, i], [j, i + 1], [j + 1, i]], [[j, i + 1], [j + 1, i + 1], [j + 1, i]]]: var v: Array = q.map(func(z: Array) -> Vector3: return on.call(z[0], z[1])); var mid_: Vector3 = (v[0] + v[1] + v[2]) / 3.0; leaf.call(v.map(func(z: Vector3) -> Vector3: return z * .88), cold.darkened(.10).lerp(c.darkened(.30), smoothstep(-.5, .7, mid_.y)), (mid_ + Vector3(0, .35, 0)).normalized())
	var many: int = [80, 100, 200][fine]; var size_: float = [.38, .35, .255][fine]
	for i in many:
		var y := 1.0 - 1.80 * (i + .5) / many; var a := i * 2.39996; var k := sqrt(maxf(0, 1 - y * y)); var o := Vector3(cos(a) * k, y, sin(a) * k); var p := o * g.randf_range(.88, 1.02); var side := (o.cross(Vector3.UP) if absf(o.y) < .95 else Vector3.RIGHT).normalized().rotated(o, g.randf_range(-.8, .8)); var down := side.cross(o).normalized(); if down.y > 0: down = -down
		var tip := p + (down + o * g.randf_range(.10, .55)).normalized() * size_ * g.randf_range(.9, 1.35); var back := p - down * size_ * .42; var w := side * size_ * g.randf_range(.30, .42); var mid := p + o * size_ * .10
		var col := cold.lerp(c, smoothstep(-.70, .05, y)).lerp(warm, smoothstep(.10, .95, y + g.randf_range(-.22, .22))); var tone_ := g.randf_range(.90, 1.10); col = Color(col.r * tone_, col.g * tone_, col.b * tone_); var n := (o + Vector3.UP * .35).normalized(); leaf.call([back, mid - w, mid + w], col, n); leaf.call([mid - w, tip, mid + w], col.darkened(.04), n)
	return t.commit()

## A crown for the test island: one big smooth dome in clear colours, with large leaves lying on it like tiles and a ragged rim. size: how wide, how high, how deep.
func dome(p: Vector3, size: Vector3, c: Color, turn := 0.0) -> void:
	var key := "dome" + c.to_html(false) + str(rng.randi() % 3); if not _balls.has(key): _balls[key] = _dome(c, hash(key))
	st.append_from(_balls[key], 0, at * Transform3D(Basis(Vector3.BACK, turn) * Basis(Vector3.UP, r(0, TAU)).scaled_local(size), p))
static func _dome(c: Color, seed_: int) -> ArrayMesh:
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var g := RandomNumberGenerator.new(); g.seed = seed_; var warm := c.lerp(Color(1.0, .80, .34), .30).lightened(.06); var cold := c.lerp(Color(.26, .06, .36), .62)
	var tone := func(y: float) -> Color: return cold.lerp(c, smoothstep(-.10, .30, y)).lerp(warm, smoothstep(.52, .86, y))
	var put := func(v: Array, col: Array, n: Array) -> void:
		var f := ((v[2] as Vector3) - (v[0] as Vector3)).cross((v[1] as Vector3) - (v[0] as Vector3)); var mid: Vector3 = (n[0] + n[1] + n[2]) / 3.0; var order := [0, 1, 2] if f.dot(mid) >= 0 else [0, 2, 1]
		for i: int in order: t.set_normal((n[i] as Vector3).normalized()); t.set_color(col[i]); t.set_uv(Vector2.ONE); t.set_uv2(Vector2(1, 0)); t.add_vertex(v[i])
	var on := func(j: float, i: float) -> Vector3: var a: float = PI * .5 * j / 5.0; var b := TAU * i / 14.0; var w := 1.0 + .05 * sin(b * 3.0 + seed_ % 7); return Vector3(sin(a) * cos(b) * w, cos(a), sin(a) * sin(b) * w)
	for j in 5: for i in 14:
		for q: Array in [[[j, i], [j, i + 1], [j + 1, i]], [[j, i + 1], [j + 1, i + 1], [j + 1, i]]]: var v: Array = q.map(func(z: Array) -> Vector3: return on.call(z[0], z[1])); put.call(v, v.map(func(z: Vector3) -> Color: return tone.call(z.y)), v)
	for i in 14: var a: Vector3 = on.call(5, i); var b: Vector3 = on.call(5, i + 1); put.call([a, b, Vector3(0, -.10, 0)], [cold.darkened(.25), cold.darkened(.25), cold.darkened(.45)], [Vector3(a.x, -.6, a.z), Vector3(b.x, -.6, b.z), Vector3.DOWN])   # underneath
	for i in 84:   # leaves: the lower third of them hang over the rim
		var rim: bool = i >= 52; var y: float = g.randf_range(.02, .16) if rim else 1.0 - .92 * (i + .5) / 52.0; var b: float = TAU * (i - 52 + g.randf_range(-.3, .3)) / 32.0 if rim else i * 2.39996; var k := sqrt(maxf(0, 1 - y * y)); var o := Vector3(cos(b) * k, y, sin(b) * k)
		var side := (o.cross(Vector3.UP) if absf(o.y) < .97 else Vector3.RIGHT).normalized().rotated(o, g.randf_range(-.45, .45)); var down := side.cross(o).normalized(); if down.y > 0: down = -down
		var big: float = g.randf_range(.30, .42); var tip := o * 1.05 + (down + o * (.30 if rim else .10)).normalized() * big; var back := o * 1.01 - down * big * .40; var w := side * big * .36; var mid := o * 1.07; var col: Color = tone.call(y + g.randf_range(-.16, .22)); col = col.lightened(.05) if g.randf() < .5 else col.darkened(.05); var n := (o + Vector3.UP * .25).normalized()
		put.call([back, mid - w, mid + w], [col, col, col], [n, n, n]); put.call([mid - w, tip, mid + w], [col, col.darkened(.05), col], [n, n, n])
	return t.commit()

## A pine in the snow: a dark cone, and on it rows of hanging twigs, dark at the root and pale at the tip. Each colour is grown three times and then copied.
func pine(p: Vector3, h: float, c: Color, white: Color) -> void:
	var key := "pine" + c.to_html(false) + str(rng.randi() % 3) + ("r" if rough else ""); if not _balls.has(key): _balls[key] = _pine(c, white, 6 if rough else 10, hash(key))
	pipe([p + Vector3(0, -.3, 0), p + Vector3(0, h * .2, 0)], [h * .035, h * .03], Color("3c2a4a"), 5); st.append_from(_balls[key], 0, at * Transform3D((Basis(Vector3(r(-1, 1), 0, r(-1, 1)).normalized(), r(0, .05)) * Basis(Vector3.UP, r(0, TAU))).scaled(Vector3(h, h, h)), p))
static func _pine(c: Color, white: Color, rows: int, seed_: int) -> ArrayMesh:
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var g := RandomNumberGenerator.new(); g.seed = seed_; var dark := c.lerp(Color(.12, .05, .44), .66); var pale := c.lerp(white, .50)
	var face := func(v: Array, col: Array, n: Vector3) -> void:
		var f := ((v[2] as Vector3) - (v[0] as Vector3)).cross((v[1] as Vector3) - (v[0] as Vector3)); var order := [0, 1, 2] if f.dot(n) >= 0 else [0, 2, 1]
		for i: int in order: t.set_normal(n); t.set_color(col[i]); t.set_uv(Vector2.ONE); t.set_uv2(Vector2(1, 0)); t.add_vertex(v[i])
	for i in 8: var a := TAU * i / 8; var b := TAU * (i + 1) / 8; var o := Vector3(cos(a) + cos(b), 1.0, sin(a) + sin(b)).normalized(); face.call([Vector3(cos(a) * .25, .10, sin(a) * .25), Vector3(cos(b) * .25, .10, sin(b) * .25), Vector3(0, .97, 0)], [dark.darkened(.15), dark.darkened(.15), dark], o)
	for j in rows:
		var y := .13 + .80 * j / (rows - 1.0); var rad := .305 * pow(1.02 - y, .92) + .014; var many := maxi(6, roundi(rad * (92 if rows > 6 else 46))); var drop := .175 if rows > 6 else .22
		for i in many:
			var a := TAU * (i + g.randf_range(-.3, .3)) / many + j * 1.3; var o := Vector3(cos(a), 0, sin(a)); var side := o.cross(Vector3.UP); var tip := o * rad * g.randf_range(.98, 1.16) + side * g.randf_range(-.02, .02) + Vector3(0, y - drop * g.randf_range(.55, 1.0), 0); var root := o * rad * .52 + Vector3(0, y + drop * .50, 0); var w := side * (rad * .5 + .10) * g.randf_range(.10, .17) * (1.0 if rows > 6 else 1.9); var mid := root.lerp(tip, .50) + o * rad * .10
			var k := g.randf_range(-.10, .10); var lit := pale if g.randf() < .55 else c.lerp(pale, .4); var c1 := dark.lerp(c, .55 + k); var c2 := c.lerp(lit, .45 + k); var n := (o + Vector3.UP * .55).normalized()
			face.call([root, mid - w, mid + w], [c1, c2, c2], n); face.call([mid - w, tip, mid + w], [c2, lit, c2], n)
	for i in 4: var a := TAU * i / 4 + .3; var o := Vector3(cos(a), .7, sin(a)).normalized(); face.call([Vector3(cos(a) * .035, .90, sin(a) * .035), Vector3(cos(a + 1.57) * .035, .90, sin(a + 1.57) * .035), Vector3(0, 1.04, 0)], [pale, pale, white], o)
	return t.commit()

func tree(p: Vector3, h: float, trunk: Color, c: Color, lean := Vector3.ZERO) -> void:
	var a := p + Vector3(0, h * .32, 0) + lean * h * .16 + Vector3(r(-.1, .1), 0, 0) * h; var b := p + Vector3(0, h * .60, 0) + lean * h * .42; pipe([p + Vector3(0, -.2, 0), a, b, b + Vector3(0, h * .2, 0) + lean * h * .1], [h * .085, h * .055, h * .040, h * .02], trunk)
	for i in 4:
		var q := TAU * (i + r(-.2, .2)) / 4; var o := Vector3(cos(q), 0, sin(q)); var e := b + o * h * r(.24, .34) + Vector3(0, h * r(.10, .20), 0); pipe([b - Vector3(0, h * .1, 0), b.lerp(e, .5) + Vector3(0, -h * .02, 0), e], [h * .035, h * .026, h * .012], trunk, 5); leaves(e + Vector3(0, h * .06, 0), h * r(.21, .28), .74, c)
	leaves(b + Vector3(0, h * .30, 0), h * .33, .74, c.lightened(.04), 10)
