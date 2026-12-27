extends Node3D
## The islands. Practice has four fixed places. A level is built new each time, a slice at a time, while clouds cover the screen or you are still at home.

const Craft := preload("res://craft.gd"); const Level := preload("res://level.gd"); const Village := preload("res://village.gd"); const LAND := preload("res://land.gdshader"); const GROUND := preload("res://ground.gdshader"); const GRASS := preload("res://grass.gdshader"); const FLUID := preload("res://fluid.gdshader")
## Colours read from the two mockups.
const LOOKS := [
	{"name": "Amber Meadow", "base": Color("8b8d2c"), "lit": Color("a6a234"), "deep": Color("5e661c"), "blade": Color("c4bb22"), "blade2": Color("8f9120"), "plant": Color("d0246e"), "stone": Color("7d6690"), "seam": Color("3c2c52"), "inlay": Color("e8a33a"),
		"lid": Color("7f6296"), "rock": Color("6a4a83"), "low": Color("33244f"), "gem": Color("f08a14"), "fluid": Color("f0288c"), "haze": Color("a9bdf6"), "top": Color("4f97f0"), "bottom": Color("b9c9f8"), "cloud": Color("f0eefb"), "shade": Color("a4b6f2"), "sun": Color(1.0, .92, .78), "sun_k": .80, "sky": Color(.74, .72, 1.0), "sky_k": .40},
	{"name": "Crimson Ruins", "base": Color("7c2c45"), "lit": Color("90394e"), "deep": Color("561c3c"), "blade": Color("b8283f"), "blade2": Color("8c1f44"), "plant": Color("e0566a"), "stone": Color("cf9f7e"), "seam": Color("5c2b48"), "inlay": Color("e9a63c"),
		"lid": Color("d8a688"), "rock": Color("8d6280"), "low": Color("4a2f5c"), "gem": Color("d9b8ff"), "fluid": Color("2fded0"), "haze": Color("c5a0ea"), "top": Color("f79db0"), "bottom": Color("a27fdc"), "cloud": Color("fbd3e0"), "shade": Color("d3a0dd"), "sun": Color(1.0, .90, .80), "sun_k": .80, "sky": Color(.82, .68, 1.0), "sky_k": .40},
	{"name": "Home", "base": Color("63982a"), "lit": Color("7fae30"), "deep": Color("3f7a34"), "blade": Color("86bd34"), "blade2": Color("3f8f42"), "plant": Color("d9cfe6"), "stone": Color("a3949a"), "seam": Color("62536a"), "inlay": Color("d08d40"),
		"lid": Color("a3959a"), "rock": Color("8a7d90"), "low": Color("484a70"), "gem": Color("c08cff"), "fluid": Color("5ccdf0"), "haze": Color("a9cdf7"), "top": Color("3f88e8"), "bottom": Color("cfe5fd"), "cloud": Color("ffffff"), "shade": Color("a8cbf8"), "sun": Color(1.0, .95, .84), "sun_k": .84, "sky": Color(.74, .80, 1.0), "sky_k": .44},
]
## isles: middle, half width, half depth, turn. The first is where the fight is. The four diagonals stay clear: that is where the rides leave and arrive.
const PLANS := [
	{"look": 0, "isles": [[Vector2(0, 0), 11.5, 10.5, .0], [Vector2(19.5, -3.5), 4.2, 4.4, .3], [Vector2(-19.5, 2.5), 4.4, 4.2, .1], [Vector2(3.5, -18.2), 4.8, 4.0, .2], [Vector2(-6.0, 18.6), 4.6, 4.2, .4]], "blocks": [[Vector3(-4.6, 0, -4.2), .95], [Vector3(5.4, 0, 3.6), .95], [Vector3(4.2, 0, -5.6), .7]]},
	{"look": 1, "isles": [[Vector2(0, 0), 12.2, 9.6, .5], [Vector2(20.4, 2.0), 4.6, 4.0, .2], [Vector2(-20.6, -1.0), 4.2, 4.6, .5], [Vector2(-3.0, -17.6), 5.2, 3.8, .1], [Vector2(5.5, 17.4), 4.6, 4.2, .3]], "blocks": [[Vector3(-6.4, 0, 3.4), .85], [Vector3(6.6, 0, -3.2), .85], [Vector3(-1.2, 0, -6.0), .85], [Vector3(2.0, 0, 6.4), .7]]},
	{"look": 0, "isles": [[Vector2(0, 0), 10.6, 10.8, .8], [Vector2(18.8, -1.0), 4.2, 4.6, .6], [Vector2(-18.8, .5), 4.4, 4.4, .2], [Vector2(.5, 19.0), 5.0, 4.2, .2]], "blocks": [[Vector3(-5.4, 0, 2.6), .95], [Vector3(3.6, 0, -4.4), .95]]},
	{"look": 1, "isles": [[Vector2(0, 0), 11.4, 10.2, .2], [Vector2(19.6, 3.0), 4.4, 4.2, .1], [Vector2(-19.4, 3.6), 4.6, 4.0, .4], [Vector2(-1.0, -18.4), 5.0, 4.2, .6]], "blocks": [[Vector3(5.8, 0, 1.8), .85], [Vector3(-5.2, 0, -2.4), .85], [Vector3(.6, 0, 5.8), .7], [Vector3(-2.2, 0, -7.0), .7]]},
]
var A; var areas: Array = []; var places: Array = []; var jobs: Array = []; var level := {}; var stones := {}; var hub := {}; var here := {}; var land: Array = []; var blades: Array = []; var fluids: Array = []; var look := 0; var tint := {}; var far_: Array = []; var storm := 0.0

func setup(arena) -> void:
	A = arena
	for i in LOOKS.size():
		var L: Dictionary = LOOKS[i]; var m := ShaderMaterial.new(); m.shader = LAND; m.set_shader_parameter("haze", L.haze); land.append(m)
		var f := ShaderMaterial.new(); f.shader = FLUID; f.set_shader_parameter("color", L.fluid); f.set_shader_parameter("haze", L.haze); fluids.append(f); _far(i)
	for i in 2: var g := ShaderMaterial.new(); g.shader = GRASS; blades.append(g)
	for i in PLANS.size(): areas.append(_area(i))
	tint = (LOOKS[0] as Dictionary).duplicate(); home()

## The practice ground.
func home() -> void:
	hide_all()
	place(areas[0], Vector2.ZERO); enter(areas[0]); tint = (LOOKS[0] as Dictionary).duplicate()

func place(a: Dictionary, at: Vector2) -> void: a.at = at; a.node.position = Vector3(at.x, 0, at.y); a.node.visible = true

## Stand here from now on: this is the ground, these are the edges, these are the things in the way.
func enter(a: Dictionary) -> void:
	here = a; look = a.look; A.islands.clear(); A.outline.clear(); A.blocks.clear(); A.home = Vector3(a.at.x, 0, a.at.y)
	A.boxes.clear()
	for q: Array in a.lobes + a.isles.slice(1): A.outline.append([q[0] + a.at, q[1], q[2], q[3]])
	for p: PackedVector2Array in a.polys: A.add_island(Level.moved(p, a.at))
	for b: Array in a.blocks: A.blocks.append([b[0] + A.home, b[1]])

func only(a: Dictionary) -> void: for o in areas: if o != a: o.node.visible = false
## Two places to go next, never the one you are in, and never two that look alike.
func ahead() -> Array:
	var out: Array = areas.filter(func(a: Dictionary) -> bool: return a != here); out.shuffle(); return [out[0], out[1] if out[1].look != out[0].look else out[2]]

## Where the edge of a place's big island is, going out from its middle.
func rim(a: Dictionary, d: Vector3) -> Vector3:
	var p: Vector2 = a.at + Vector2(d.x, d.z) * Level.reach(a.polys[0], Vector2(d.x, d.z).angle()); return Vector3(p.x, 0, p.y)
## A spot over there with nothing standing on it.
func push_clear(a: Dictionary, p: Vector3) -> Vector3:
	for b: Array in a.blocks: var c: Vector3 = b[0] + Vector3(a.at.x, 0, a.at.y); var d := p - c; if d.length() < b[1] + 1.4: p = c + d.normalized() * (b[1] + 1.4)
	return p

static func shape(c: Vector2, rx: float, rz: float, turn: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 8: var a := TAU * (i + .5) / 8 + turn * .3; p.append(c + Vector2(cos(a) * rx, sin(a) * rz))
	return p

# --- building

func _area(i: int) -> Dictionary:
	var a := _begin(PLANS[i], 11 + i * 7); while a.todo.size(): a.todo.pop_front().call()
	return a

## Everything it takes to build one place, as a list of small jobs.
func _begin(P: Dictionary, seed_: int) -> Dictionary:
	var L: Dictionary = LOOKS[P.look]; var node := Node3D.new(); node.visible = false; add_child(node); var c := Craft.new(seed_); var grass: Array = []; var polys: Array = []; var todo: Array = []
	for k in P.isles.size(): var q: Array = P.isles[k]; polys.append(P.main if k == 0 and P.has("main") else shape(q[0], q[1], q[2], q[3]))
	for k in P.isles.size():
		var q: Array = P.isles[k]; var poly: PackedVector2Array = polys[k]; todo.append(func() -> void: _top(node, poly, q[0], P.look, k == 0, P.get("court", Vector2.ZERO)); _tufts(c, poly, q[0], grass, L, k == 0 and not P.has("home"), P.blocks, P.has("court"))); todo.append(func() -> void: _rock(c, poly, q[0], L, k == 0 or P.has("home")))
	if not P.has("home"): for b: Array in P.blocks: todo.append(_block.bind(c, b[0], b[1], L, P.look))
	if P.has("props"): for q: Array in P.props: todo.append(func() -> void: _prop(c, node, polys[0], q, L, P.look))
	if P.has("court"): todo.append(_court.bind(c, polys[0], L)); todo.append(_gates.bind(c, polys[0], L))
	if P.has("home"): for q: Array in P.bridges: polys.append(Village.bridge_poly(q))
	if P.has("home"): todo.append_array(Village.jobs(self, c, node, P, L))
	else: todo.append(_shores.bind(c, node, P, L) if P.has("props") else _dress.bind(c, node, P, L))
	todo.append(func() -> void: var m := MeshInstance3D.new(); m.mesh = c.done(); m.material_override = land[P.look]; node.add_child(m); _grass(node, grass))
	return {"look": P.look, "isles": P.isles, "lobes": P.get("lobes", [P.isles[0]]), "polys": polys, "blocks": P.blocks, "node": node, "at": Vector2.ZERO, "todo": todo}

# --- a level

## Start building a level. The one before it goes away.
func begin(plan: Dictionary) -> void:
	leave_level(); level = plan; if not stones.has(plan.look): jobs.append(func() -> void: _stock(plan.look))
	for q: Dictionary in plan.nodes: var a := _begin(q.plan, plan.seed + q.i * 31); place(a, q.at); a.node.visible = false; q.area = a; places.append(a); jobs.append_array(a.todo); a.erase("todo")
func leave_level() -> void:
	jobs.clear(); level = {}
	for a in places: a.node.queue_free()
	places.clear()
## Do some of the building. Says when all of it is done.
func work(ms: float) -> bool:
	var until := Time.get_ticks_usec() + ms * 1000.0
	while jobs.size() and Time.get_ticks_usec() < until: jobs.pop_front().call()
	return jobs.is_empty()
func show_level() -> void: hide_all(); for a in places: a.node.visible = true
func hide_all() -> void: for a in areas + places + ([hub] if hub.size() else []): a.node.visible = false

## Eight stepping stones in the colours of a place, built once and used again and again.
func _stock(l: int) -> void:
	var L: Dictionary = LOOKS[l]; var set_: Array = []
	for i in Level.STONES.size():
		var q: Array = Level.STONES[i]; var poly := shape(Vector2.ZERO, q[0], q[1], q[2]); var c := Craft.new(200 + l * 20 + i); var grass: Array = []; var n := Node3D.new(); _top(n, poly, Vector2.ZERO, l, false); _rock(c, poly, Vector2.ZERO, L, false, .62 if i < 5 else .85); _tufts(c, poly, Vector2.ZERO, grass, L, false, [])
		if i >= 5: c.cluster(Vector3(-q[0] * .62, 0, -q[2] * .3 - q[1] * .55), .9, L.gem, 4)
		var m := MeshInstance3D.new(); m.mesh = c.done(); m.material_override = land[l]; n.add_child(m); _grass(n, grass); set_.append(n)
	stones[l] = set_
func stone(l: int, v: int) -> Node3D:
	if not stones.has(l): _stock(l)
	return stones[l][v].duplicate()

func _top(node: Node3D, poly: PackedVector2Array, mid: Vector2, l: int, main: bool, court := Vector2.ZERO) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in poly.size():
		var a := poly[i]; var b := poly[(i + 1) % poly.size()]
		for v: Vector2 in [mid, a, b]: st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0 if v == mid else 1.0, 0)); st.add_vertex(Vector3(v.x - mid.x, 0, v.y - mid.y))
	var n := MeshInstance3D.new(); n.mesh = st.commit(); var m := ShaderMaterial.new(); m.shader = GROUND
	for k in ["base", "lit", "deep", "stone", "seam", "inlay"]: m.set_shader_parameter(k, LOOKS[l][k])
	m.set_shader_parameter("kind", 2 if court.x > 0 else 1 if l == 1 and main else 0); if court.x > 0: m.set_shader_parameter("court", court); m.set_shader_parameter("stone", Color("7d6c98")); m.set_shader_parameter("seam", Color("3a2b56")); m.set_shader_parameter("inlay", Color("f0ac4c"))
	n.material_override = m; n.position = Vector3(mid.x, 0, mid.y); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(n)

## The rock under an island: rings that jut in and out and narrow to a point, with cut columns standing along the rim.
func _rock(c: RefCounted, poly: PackedVector2Array, mid: Vector2, L: Dictionary, main: bool, deep := 1.0) -> void:
	var rim: Array = []
	for i in poly.size(): var a := poly[i]; var b := poly[(i + 1) % poly.size()]; var per := maxi(1, roundi(a.distance_to(b) / (1.75 if main else 1.2))); for k in per: rim.append(a.lerp(b, float(k) / per))
	var n := rim.size(); var size_ := (poly[0] - mid).length(); var levels := [[.02, 1.0], [-.16, 1.045], [-1.5, 1.05], [-4.2, .94], [-7.6, .70], [-11.0, .38], [-14.5, .06]] if main else [[.02, 1.0], [-.14, 1.07], [-1.2, 1.08], [-3.0, .92], [-5.4 * deep, .60], [-8.4 * deep, .08]]; var rows: Array = []
	for j in levels.size():
		var row: Array = []
		for i in n: var o: Vector2 = rim[i] - mid; var jag: float = 0.0 if j == 0 else c.r(-.045, .055) * (1.0 + j * .5) + (.05 if (i / 2) % 2 == 0 and j > 1 and j < 5 else 0.0); var q: Vector2 = mid + o * (levels[j][1] + jag) + o.normalized() * (c.r(.1, .5) if j == 1 else 0.0); row.append(Vector3(q.x, levels[j][0] + (0.0 if j == 0 else c.r(-.16, .16) * size_ * .05 * j), q.y))
		rows.append(row)
	for j in levels.size() - 1:
		for i in n:
			var k := (i + 1) % n; var a: Vector3 = rows[j][i]; var out := Vector3(a.x - mid.x, 0, a.z - mid.y).normalized(); var col: Color = L.lid if j == 0 else (L.rock as Color).lerp(L.low, clampf((j - 1) * .24, 0, 1)); out += Vector3.UP * (3.0 if j == 0 else 0.0)
			if j > 0: col = col.lightened(.12) if (i / 2) % 2 == 0 else col.darkened(.10)
			c.tri(a, rows[j][k], rows[j + 1][i], c.tone(col, .08), out); c.tri(rows[j][k], rows[j + 1][k], rows[j + 1][i], c.tone(col, .08), out)
	# the columns. Low in front, so they never hide anyone; taller at the back
	var step := 1 if main else 2
	for i in range(0, n, step):
		if c.r(0, 1) < .22: continue
		var o: Vector2 = (rim[i] - mid).normalized(); var back := o.y < -.35; var rad: float = c.r(.55, 1.05) * (1.0 if main else .8); var p: Vector2 = rim[i] + o * rad * .72; var top: float = c.r(.10, .75) if back else c.r(-.75, -.06); c.column(Vector3(p.x, 0, p.y), rad, top, c.r(-4.6, -2.4), 5 + c.rng.randi() % 3, c.r(.62, .9), L.lid, L.rock, L.low)
		if c.r(0, 1) < .5: var p2: Vector2 = rim[i] + o * rad * 1.9 + o.orthogonal() * c.r(-.6, .6); c.column(Vector3(p2.x, 0, p2.y), rad * .7, top - c.r(.5, 1.6), -5.0, 6, .7, L.lid.lerp(L.rock, .4), L.rock, L.low)

func _tufts(c: RefCounted, poly: PackedVector2Array, mid: Vector2, out: Array, L: Dictionary, main: bool, blocks: Array, court := false) -> void:
	if court:   # only outside the stones
		for k in 420: var a: float = c.r(0, TAU); var p: Vector2 = Vector2.from_angle(a) * Level.reach(poly, a) * float(c.r(1.055, 1.13)); var s: float = c.r(.8, 1.5) * (1.0 if p.y < 3 else .7); out.append([Vector3(p.x, -.22, p.y), s, L.blade if c.r(0, 1) < .6 else L.blade2 if c.r(0, 1) < .85 else L.plant])
		return
	for i in poly.size():   # a thick, uneven fringe along the edge
		var a := poly[i]; var b := poly[(i + 1) % poly.size()]; var n := int(a.distance_to(b) / .34)
		for k in n:
			if sin(k * .55 + i * 2.0) > .72: continue
			var p := a.lerp(b, (k + c.r(-.4, .4)) / n); p = mid + (p - mid) * c.r(.945, 1.01); var s: float = c.r(.75, 1.35) * (1.0 if (p - mid).y < 2 else .72); out.append([Vector3(p.x, -.02, p.y), s, L.blade if c.r(0, 1) < .6 else L.blade2])
			if c.r(0, 1) < .06: out.append([Vector3(p.x, -.02, p.y), s * 1.15, L.plant])
	if not main: return
	for k in 26:   # and a few low clumps inside, where they are not in the way
		var a: float = c.r(0, TAU); var d: float = c.r(.42, .88); var q := mid + Vector2.from_angle(a) * (Level.reach(poly, a) - 1.2) * d
		for j in 5: var p := q + Vector2(c.r(-.8, .8), c.r(-.5, .5)); out.append([Vector3(p.x, -.02, p.y), c.r(.34, .62), L.blade if c.r(0, 1) < .5 else L.blade2])
	for b: Array in blocks:
		for j in 9: var a: float = TAU * j / 9 + c.r(-.2, .2); out.append([b[0] + Vector3(cos(a), 0, sin(a)) * b[1] * c.r(1.0, 1.25), c.r(.5, .85), L.blade if j % 3 else L.plant])

static var _tuft: Mesh
func _blade_mesh() -> Mesh:
	if _tuft: return _tuft
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rng := RandomNumberGenerator.new(); rng.seed = 4
	for i in 7:
		var a := -1.15 + 2.3 * i / 6.0 + rng.randf_range(-.12, .12); var h := (.92 - absf(a) * .32) * rng.randf_range(.8, 1.1); var tip := Vector3(sin(a) * h * .75, cos(a) * h, rng.randf_range(-.18, .22)); var root := Vector3(sin(a) * .14, 0, tip.z * .3); var w := Vector3(.062, 0, 0); var mid := root.lerp(tip, .55) + Vector3(-sin(a) * .05, .05, 0); var k := rng.randf_range(.88, 1.08)
		for v: Array in [[root - w, 0], [mid - w * .8, .55], [mid + w * .8, .55], [root - w, 0], [mid + w * .8, .55], [root + w, 0], [mid - w * .8, .55], [tip, 1], [mid + w * .8, .55]]: st.set_color(Color(k, k, k)); st.set_uv(Vector2(0, v[1])); st.set_normal(Vector3.UP); st.add_vertex(v[0])
	_tuft = st.commit(); return _tuft

func _grass(node: Node3D, list: Array) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _blade_mesh(); mm.instance_count = list.size(); var i := 0
	for q: Array in list: var s: float = q[1]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, sin(i * 12.9) * .5).scaled(Vector3(s, s, s)), q[0])); mm.set_instance_color(i, q[2]); i += 1
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = blades[0]; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(n)

func _block(c: RefCounted, p: Vector3, rad: float, L: Dictionary, l: int) -> void:
	if l == 0:
		if rad > .8: _crate(c, p + Vector3(-.12, .62, 0), 1.24, c.r(.2, .7)); c.cluster(p + Vector3(.75, 0, .42), .8, L.gem, 4); c.column(p + Vector3(-.5, 0, .62), .42, .30, -.3, 6, .9, L.lid, L.rock, L.low)
		else: c.column(p, .66, .85, -.3, 7, 1.05, L.lid, L.rock, L.low); c.cluster(p + Vector3(.1, .7, .1), .85, L.gem, 5)
	else:
		var b := Basis(Vector3.UP, c.r(.1, .8)); c.slab(p + Vector3(0, .16, 0), Vector3(rad * 1.9, .42, rad * 1.9), b, L.stone.darkened(.10)); c.slab(p + Vector3(0, .95, 0), Vector3(rad * 1.25, 1.3, rad * 1.25), b, L.stone); c.slab(p + Vector3(0, 1.72, 0), Vector3(rad * 1.6, .32, rad * 1.6), b, L.stone.lightened(.05)); c.slab(p + Vector3(0, 1.50, 0), Vector3(rad * 1.42, .12, rad * 1.42), b, L.inlay)
		if rad > .8: c.crystal(p + Vector3(0, 1.8, 0), .26, 1.15, Vector3.ZERO, L.gem, 6, .45)
		else: c.slab(p + Vector3(.9, .18, .5), Vector3(.7, .4, .5), Basis(Vector3(.2, 1, .1).normalized(), 1.0), L.stone)

func _crate(c: RefCounted, p: Vector3, s: float, turn: float) -> void:
	var b := Basis(Vector3.UP, turn); var teal := Color("3f8291"); var dark := Color("4a3c5c"); c.slab(p, Vector3(s * .94, s * .90, s * .94), b, dark, .0, .06); c.slab(p + Vector3(0, s * .47, 0), Vector3(s * .82, s * .10, s * .82), b, teal, .0, .25)
	for x: float in [-1, 1]: for z: float in [-1, 1]: c.slab(p + b * Vector3(x, 0, z) * s * .45, Vector3(s * .16, s * 1.04, s * .16), b, Color("6b5a80"), .0, .2)
	for y: float in [-1, 1]: for k: float in [-1, 1]: c.slab(p + b * Vector3(0, y * s * .46, k * s * .46), Vector3(s * .84, s * .12, s * .12), b, Color("6b5a80"), .0, .2); c.slab(p + b * Vector3(k * s * .46, y * s * .46, 0), Vector3(s * .12, s * .12, s * .84), b, Color("6b5a80"), .0, .2)
	for k: float in [0, 1]: c.slab(p + b * Vector3(k * s * .485, -s * .02, (1 - k) * s * .485), Vector3(s * (.62 - .58 * k), s * .10, s * (.04 + .58 * k)), b, Color("ffb52e"), .0, .1, .75)

## A ledge outside the edge, standing on its own columns. Gives the place on top of it.
func _ledge(c: RefCounted, main: PackedVector2Array, a: float, out: float, rad: float, top: float, L: Dictionary) -> Vector3:
	var p := Vector2.from_angle(a) * (Level.reach(main, a) + out); c.column(Vector3(p.x, 0, p.y), rad, top, -7.5, 9, .45, L.lid.lerp(L.base, .55), L.rock, L.low, .10)
	for i in 7: var b: float = TAU * i / 7.0 + c.r(-.2, .2); c.column(Vector3(p.x + cos(b) * rad * .92, 0, p.y + sin(b) * rad * .92), c.r(.5, .95), top + (c.r(.0, .5) if sin(b) < .2 else c.r(-.6, -.1)), c.r(-5, -3), 6, .7, L.lid, L.rock, L.low)
	return Vector3(p.x, top, p.y)

## One big thing beside a generated island. q: how tall it may be, which way, how far out, how wide its ledge is, which one.
func _prop(c: RefCounted, _node: Node3D, main: PackedVector2Array, q: Array, L: Dictionary, l: int) -> void:
	var p := _ledge(c, main, q[1], q[2], q[3], .1 if q[0] == "tall" else -.1 if q[0] == "mid" else -.25, L); var k: int = q[4]
	match [l, q[0]]:
		[0, "tall"]:
			if k < 2: _tank(c, p, 1.0, L); _banner(c, p + Vector3(3.0 if k else -4.0, 0, 1.5), 3.4)
			elif k == 2: _hoop(c, p + Vector3(0, -.2, 0), 2.6, Color("e8549a"), .45); c.cluster(p + Vector3(-1.9, 0, .6), 1.2, L.gem, 5); _crate(c, p + Vector3(1.8, .55, .8), 1.1, .3)
			else: c.tree(p, 5.2, Color("5b3d5e"), Color("d8c22a"), Vector3(-.2, 0, 0)); _banner(c, p + Vector3(1.8, 0, 1.2), 3.0)
		[0, "mid"]:
			if k < 2: c.cluster(p, 1.7, L.gem, 7)
			elif k == 2: c.tree(p, 3.4, Color("5b3d5e"), Color("d8c22a"))
			else: for i in 3: c.column(p + Vector3(i * .9 - .9, 0, -.2 * i), .62, 2.2 - i * .6, -.3, 6, 1.0, L.lid, L.rock, L.low)
		[1, "tall"]:
			if k < 2: _arch(c, p, 3.7, L)
			elif k == 2: c.tree(p, 5.4, Color("4e2b40"), Color("b02f86"), Vector3(-.25, 0, 0)); _pillar(c, p + Vector3(1.9, 0, .8), 1.8, L)
			else: _pillar(c, p + Vector3(-1.4, 0, 0), 3.6, L); _pillar(c, p + Vector3(1.0, 0, -.4), 2.4, L); c.crystal(p + Vector3(-1.4, 4.0, 0), .36, 1.5, Vector3.ZERO, L.gem, 6, .45)
		[1, "mid"]:
			if k == 0: c.tree(p, 3.8, Color("5a3345"), Color("efbd63"), Vector3(.2, 0, 0))
			elif k == 1: c.tree(p, 4.2, Color("4e2b40"), Color("b02f86"), Vector3(-.2, 0, 0))
			elif k == 2: _pedestal(c, p, L)
			else: _pillar(c, p, 2.6, L)
		_:
			if l == 0: _crate(c, p + Vector3(0, .55, 0), 1.1, .4); _crate(c, p + Vector3(1.25, .45, .5), .9, .9); c.cluster(p + Vector3(-.9, 0, .8), .9, L.gem, 4)
			else: c.slab(p + Vector3(.2, .3, 0), Vector3(1.0, .8, .9), Basis(Vector3.UP, .6), L.stone); c.slab(p + Vector3(-.9, .2, .5), Vector3(.7, .5, .8), Basis(Vector3.UP, 1.2), L.stone.darkened(.06)); c.leaves(p + Vector3(.9, .2, .7), .45, .7, L.plant, 7)

## The boss's court: a rim of pale cut stones, low in front so they never hide anyone.
func _court(c: RefCounted, main: PackedVector2Array, L: Dictionary) -> void:
	var n := 44
	for i in n:
		var a := TAU * i / n; var p := Vector2.from_angle(a) * (Level.reach(main, a) + .80); var out := Vector2(p.x / 237.0, p.y / 180.0).normalized(); var h := .46 if p.y < 2 else .24; var big := i % 11 == 5; c.slab(Vector3(p.x, h * .5 - .06, p.y), Vector3(.92 if not big else 1.15, h + .3 + (.3 if big and p.y < 2 else 0.0), 1.86), Basis(Vector3.UP, -out.angle()), L.stone.lightened(.06) if i % 2 else L.stone.darkened(.05), .03, .14)
		if big: c.slab(Vector3(p.x, h + .12 + (.3 if p.y < 2 else 0.0) * .5, p.y), Vector3(.5, .12, .9), Basis(Vector3.UP, -out.angle()), Color("d98a3a"), .0, .2, .15)

## Four bronze gates with a hanging crystal, two on each side, and what is left of the ruins behind.
func _gates(c: RefCounted, main: PackedVector2Array, L: Dictionary) -> void:
	for deg: float in [-21, 24, 156, 201]:
		var a := deg_to_rad(deg); var p := _ledge(c, main, a, 2.0, 2.1, -.05, L); var x := Vector3(-sin(a), 0, cos(a)).lerp(Vector3(signf(cos(a)) * .35, 0, 1), .5).normalized(); var bronze := Color("9a5a2a"); var lit := Color("e09a48"); var pink := Color("f58ad2"); var h := 3.5
		for s: float in [-1, 1]:
			var q := p + x * s * 1.25; c.slab(q + Vector3(0, .25, 0), Vector3(1.0, .7, 1.0), Basis(Vector3.UP, a), L.stone); c.slab(q + Vector3(0, 1.45, 0), Vector3(.62, 2.0, .62), Basis(Vector3.UP, a), bronze, .0, .2); c.slab(q + Vector3(0, .78, 0), Vector3(.84, .30, .84), Basis(Vector3.UP, a), lit, .0, .2); c.slab(q + Vector3(0, 2.45, 0), Vector3(.84, .30, .84), Basis(Vector3.UP, a), lit, .0, .2)
		var bow: Array = []; var w: Array = []; for i in 11: var b := PI * i / 10; bow.append(p + x * cos(b) * 1.25 + Vector3(0, 2.5 + sin(b) * 1.35, 0)); w.append(.30)
		c.pipe(bow, w, bronze, 6); c.slab(p + Vector3(0, h + .55, 0), Vector3(.6, .8, .6), Basis(Vector3.UP, a), lit, .0, .2); c.turned(p + Vector3(0, 2.15, 0), [[0, -1.0, pink.darkened(.25), .35], [.50, 0, pink, .55], [0, 1.0, pink.lightened(.45), .65]], 4, .3)
		for s: float in [-1, 1]: c.pipe([p + x * s * 1.45 + Vector3(0, 2.6, 0), p + x * s * 1.95 + Vector3(0, 3.5, 0), p + x * s * 1.6 + Vector3(0, 4.3, 0)], [.24, .17, .03], lit, 5)
	var teal := Color("2f938f"); var trunk := Color("4e2b40")
	for q: Array in [[-54.0, 2.0, 2.3, 4.4], [-127.0, 2.0, 2.4, 4.8], [48.0, 1.7, 1.7, 2.6], [133.0, 1.7, 1.8, 2.8]]: var p := _ledge(c, main, deg_to_rad(q[0]), q[1], q[2], .0, L); c.tree(p, q[3], trunk, teal, Vector3(-.2 if q[0] < -90 or q[0] > 90 else .2, 0, 0)); c.slab(p + Vector3(.9, .25, .8), Vector3(.8, .6, .7), Basis(Vector3.UP, .6), L.stone)
	for q: Array in [[-78.0, 4.4, 3.4, 5.4], [-102.0, 4.8, 3.2, 4.2]]:
		var p := _ledge(c, main, deg_to_rad(q[0]), q[1], q[2], -.4, L); _pillar(c, p + Vector3(-1.4, 0, 0), q[3], L); _pillar(c, p + Vector3(1.3, 0, .2), q[3] * .62, L); c.crystal(p + Vector3(1.3, q[3] * .62 + .3, .2), .30, 1.4, Vector3.ZERO, L.gem, 6, .45); c.slab(p + Vector3(.1, .3, 1.2), Vector3(1.2, .8, .9), Basis(Vector3(.1, 1, .2).normalized(), .7), L.stone)

## Water over the edges, and something growing on each small island.
func _shores(c: RefCounted, node: Node3D, P: Dictionary, L: Dictionary) -> void:
	var l: int = P.look; var main: PackedVector2Array = P.main
	for i in range(1, P.isles.size()):
		var q: Array = P.isles[i]; var m: Vector2 = q[0]; var o := m.normalized(); var s := m + Vector2(o.x * q[1], o.y * q[2]) * .55; var p := Vector3(s.x, 0, s.y) if o.y < .3 else Vector3(m.x - q[1] * .5, 0, m.y - q[2] * .4)
		if l == 0 and i % 2: c.cluster(p, 1.5, L.gem, 6)
		elif l == 0: c.tree(p, 3.0, Color("5b3d5e"), Color("d8c22a"))
		elif i % 2: c.tree(p, 3.4, Color("4e2b40"), Color("b02f86"))
		else: _pillar(c, p, 2.2, L)
		_fall(node, Vector3(m.x + q[1] * (.30 if i % 2 else -.35), -.02, m.y + q[2] * .86), 1.5, l)
	# the big one goes where the front edge runs straight across
	var best := 99.0; var at_ := Vector2.ZERO; var turn: float = c.r(-.1, .1)
	for i in 15:
		var a: float = .95 + turn + i * .085; var e1 := Vector2.from_angle(a - .10) * Level.reach(main, a - .10); var e2 := Vector2.from_angle(a + .10) * Level.reach(main, a + .10); var k := absf(e1.y - e2.y) + .02 * absf(i - 7.0)
		if k < best: best = k; at_ = Vector2((e1.x + e2.x) * .5, maxf(e1.y, e2.y))
	_fall(node, Vector3(at_.x, -.02, at_.y - .35), 2.0, l)

## The big things that stand on their own ledges, outside the fight.
func _dress(c: RefCounted, node: Node3D, P: Dictionary, L: Dictionary) -> void:
	var main := shape(P.isles[0][0], P.isles[0][1], P.isles[0][2], P.isles[0][3]); var ledge := func(deg: float, out: float, rad: float, top: float) -> Vector3:
		var d := Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))); var e := Vector2.ZERO
		for i in 8: var x: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, d * 40, main[i], main[(i + 1) % 8]); if x != null: e = x
		var p := e + d * out; c.column(Vector3(p.x, 0, p.y), rad, top, -7.5, 9, .45, L.lid.lerp(L.base, .55), L.rock, L.low, .10)
		for i in 7: var a: float = TAU * i / 7.0 + c.r(-.2, .2); c.column(Vector3(p.x + cos(a) * rad * .92, 0, p.y + sin(a) * rad * .92), c.r(.5, .95), top + (c.r(.0, .5) if sin(a) < .2 else c.r(-.6, -.1)), c.r(-5, -3), 6, .7, L.lid, L.rock, L.low)
		return Vector3(p.x, top, p.y)
	var k: int = P.look; var other: bool = P.isles.size() < 5 or P.isles[1][0].y > 0
	if k == 0:
		var p: Vector3 = ledge.call(-108.0 if not other else -90.0, 2.4, 3.3, .1); _tank(c, p, 1.0, L); _banner(c, p + Vector3(3.0, 0, 1.5), 3.4)
		p = ledge.call(-168.0, 1.6, 2.0, -.05); c.cluster(p, 1.7, L.gem, 7)
		p = ledge.call(75.0, 1.7, 1.9, -.2); _crate(c, p + Vector3(0, .55, 0), 1.1, .4); _crate(c, p + Vector3(1.25, .45, .5), .9, .9); c.cluster(p + Vector3(-.9, 0, .8), .9, L.gem, 4)
	else:
		var p: Vector3 = ledge.call(-105.0 if P.isles[3][0].x > -2 else -75.0, 2.3, 3.0, .1); _arch(c, p, 3.7, L)
		p = ledge.call(-168.0, 1.7, 2.0, .0); c.tree(p, 5.0, Color("4e2b40"), Color("b02f86"), Vector3(-.25, 0, 0)); c.slab(p + Vector3(1.0, .3, 1.0), Vector3(.8, .7, .7), Basis(Vector3.UP, .6), L.stone)
		p = ledge.call(10.0, 1.8, 1.9, -.2); c.tree(p + Vector3(.3, 0, 0), 3.6, Color("5a3345"), Color("efbd63"), Vector3(.2, 0, 0))
		p = ledge.call(163.0, 1.5, 1.7, -.2); _pedestal(c, p, L)
	for i in range(1, P.isles.size()):   # something on each small island, and water falling off it
		var q: Array = P.isles[i]; var m: Vector2 = q[0]; var o := m.normalized(); var s := m + Vector2(o.x * q[1], o.y * q[2]) * .98; var p := Vector3(s.x, 0, s.y); c.column(p + Vector3(o.x, 0, o.y) * .9, 1.7, -.05, -5.0, 8, .5, L.lid.lerp(L.base, .5), L.rock, L.low); p += Vector3(o.x, 0, o.y) * .9
		if k == 0:
			if i % 2: c.cluster(p, 1.7, L.gem, 6)
			else: c.tree(p, 3.4, Color("5b3d5e"), Color("d8c22a"))
		elif i % 2: c.tree(p, 3.8, Color("4e2b40"), Color("b02f86") if i == 1 else Color("efbd63"))
		else: _pillar(c, p, 2.6, L)
		if i != 4: _fall(node, Vector3(m.x + q[1] * (.30 if i % 2 else -.35), -.02, m.y + q[2] * .86), 1.9 if i % 2 else 1.4, k)
	_fall(node, Vector3(P.isles[0][1] * -.42, -.02, P.isles[0][2] * .93), 2.6, k)

func _tank(c: RefCounted, p: Vector3, s: float, L: Dictionary) -> void:
	var teal := Color("3a7f90"); var lit := Color("5fb0bd"); var dark := Color("37435e"); var amber := Color("e8820c"); var hot := Color("ffb52a")
	c.turned(p, [[0, 0, dark], [2.25 * s, 0, dark], [2.3 * s, .55, teal], [1.95 * s, .85, lit], [1.95 * s, 1.0, dark], [1.62 * s, 1.05, dark], [1.60 * s, 1.1, amber, .22], [1.66 * s, 1.8, hot, .22], [1.60 * s, 2.6, amber, .22], [1.68 * s, 3.4, hot, .22], [1.60 * s, 4.1, dark], [1.95 * s, 4.2, dark], [2.05 * s, 4.75, teal], [1.7 * s, 5.1, lit], [.9 * s, 5.25, teal], [0, 5.3, teal]], 10, .2)
	for i in 5: var a := .3 + TAU * i / 5; var o := Vector3(cos(a), 0, sin(a)); c.slab(p + o * 1.72 * s + Vector3(0, 2.6, 0), Vector3(.24, 3.2, .24), Basis(Vector3.UP, -a), dark, .0, .2); c.slab(p + o * 2.12 * s + Vector3(0, .40, 0), Vector3(.40, .92, .95), Basis(Vector3.UP, -a), teal, .0, .15); c.slab(p + o * 2.36 * s + Vector3(0, .36, 0), Vector3(.06, .14, .6), Basis(Vector3.UP, -a), Color("ffb52e"), .0, .1, .8); c.slab(p + o * 1.95 * s + Vector3(0, 4.55, 0), Vector3(.42, .8, .9), Basis(Vector3.UP, -a), teal, .0, .15)
	for side: float in [-1, 1]:
		c.pipe([p + Vector3(side * 1.9, .9, .6), p + Vector3(side * 2.9, .95, .9), p + Vector3(side * 3.25, .55, 1.0), p + Vector3(side * 3.35, -1.8, 1.1)], [.34, .34, .34, .34], teal, 8); c.turned(p + Vector3(side * 3.32, -.35, 1.06), [[.35, -.16, dark], [.44, -.12, Color("ffb52e"), .8], [.44, .12, Color("ffb52e"), .8], [.35, .16, dark]], 8)

func _banner(c: RefCounted, p: Vector3, h: float) -> void:
	c.pipe([p, p + Vector3(0, h, 0)], [.09, .07], Color("37435e"), 6); c.pipe([p + Vector3(-.12, h - .15, 0), p + Vector3(1.05, h - .10, 0)], [.05, .05], Color("37435e"), 5); var red := Color("cf2a5e"); var z := Vector3(0, 0, .03)
	c.quad(p + Vector3(.12, h - .2, 0), p + Vector3(1.0, h - .16, .05), p + Vector3(.96, h - 1.9, .12), p + Vector3(.14, h - 1.95, 0), red, Vector3.BACK); c.tri(p + Vector3(.14, h - 1.95, 0), p + Vector3(.55, h - 1.93, .06), p + Vector3(.30, h - 2.5, .06), red.darkened(.12), Vector3.BACK); c.tri(p + Vector3(.55, h - 1.93, .06), p + Vector3(.96, h - 1.9, .12), p + Vector3(.80, h - 2.45, .14), red.darkened(.12), Vector3.BACK)
	for q: Vector2 in [Vector2(.56, -.75), Vector2(.36, -1.12), Vector2(.76, -1.12)]: c.tri(p + z + Vector3(q.x, h + q.y + .16, .10), p + z + Vector3(q.x - .17, h + q.y - .14, .10), p + z + Vector3(q.x + .17, h + q.y - .14, .10), Color("f2dfe6"), Vector3.BACK)

func _pillar(c: RefCounted, p: Vector3, h: float, L: Dictionary) -> void:
	c.slab(p + Vector3(0, .2, 0), Vector3(1.25, .5, 1.25), Basis(), L.stone.darkened(.08)); var y := .45
	while y < h: var s: float = c.r(.5, .8); c.slab(p + Vector3(c.r(-.03, .03), y + s * .5, 0), Vector3(.86, s, .86), Basis(Vector3.UP, c.r(-.05, .05)), L.stone); y += s
	c.slab(p + Vector3(0, y + .12, 0), Vector3(1.1, .26, 1.1), Basis(), L.stone.lightened(.05)); c.slab(p + Vector3(0, y - .08, 0), Vector3(.94, .10, .94), Basis(), L.inlay)

func _pedestal(c: RefCounted, p: Vector3, L: Dictionary) -> void: c.slab(p + Vector3(0, .15, 0), Vector3(1.3, .4, 1.3), Basis(Vector3.UP, .5), L.stone); c.slab(p + Vector3(0, .62, 0), Vector3(.85, .7, .85), Basis(Vector3.UP, .5), L.inlay); c.crystal(p + Vector3(0, .9, 0), .34, 1.6, Vector3.ZERO, L.gem, 6, .45)

func _arch(c: RefCounted, p: Vector3, h: float, L: Dictionary) -> void:
	for s: float in [-1, 1]: _pillar(c, p + Vector3(s * 1.55, 0, 0), h * .62, L)
	for i in 7: var a := PI * (i + .5) / 7; c.slab(p + Vector3(-cos(a) * 1.55, h * .74 + sin(a) * 1.35, 0), Vector3(.86, .74, .86), Basis(Vector3.BACK, PI * .5 - a), L.stone if i != 3 else L.inlay)
	c.crystal(p + Vector3(0, h * .62, 0), .20, .9, Vector3.ZERO, L.inlay, 4, .35); c.slab(p + Vector3(-2.6, .35, .4), Vector3(.9, .8, .8), Basis(Vector3(.1, 1, .2).normalized(), .5), L.stone); c.slab(p + Vector3(2.5, .25, .6), Vector3(.7, .5, .9), Basis(Vector3.UP, 1.1), L.stone.darkened(.05))
	for i in 5: c.leaves(p + Vector3(1.6 + c.r(-.4, .4), h * c.r(.45, .95), .42), c.r(.22, .36), .8, L.plant, 6)

func _fall(node: Node3D, p: Vector3, wide: float, l: int) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows: Array = []
	for i in 9: var k := i / 8.0; var out := 1.15 + sin(minf(k * 5, 1) * PI * .5) * .75; rows.append([Vector3(0, .05 - 14.0 * k * k - .4 * k if i else .05, out if i else -.1), k])
	for i in 8: for v: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]: var q: Array = rows[v[0]]; st.set_uv(Vector2(v[1], q[1])); st.set_normal(Vector3.BACK); st.add_vertex(q[0] + Vector3((v[1] - .5) * wide * (1.0 + q[1] * .25), 0, 0))
	var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = fluids[l]; n.position = p; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(n)

## Small islands far below and behind, faded into the sky. They repeat for ever, so there are always some in view.
func _far(l: int) -> void:
	var L: Dictionary = LOOKS[l]; var m := ShaderMaterial.new(); m.shader = LAND; m.set_shader_parameter("haze", L.haze); m.set_shader_parameter("foot", 60.0); m.set_shader_parameter("far", .66); var set_: Array = []
	for i in 3:
		var c := Craft.new(90 + i + l * 10); var s := 3.0 + i * 1.3; var poly := shape(Vector2.ZERO, s, s * .8, i * .7); _rock(c, poly, Vector2.ZERO, L, false); var n := poly.size()
		for k in n: c.tri(Vector3(0, .1, 0), Vector3(poly[k].x, .03, poly[k].y), Vector3(poly[(k + 1) % n].x, .03, poly[(k + 1) % n].y), L.base, Vector3.UP, 0.0, Vector3(0, 1, 1))
		if l == 0:
			for k in 3: c.column(Vector3(c.r(-1.4, 1.4), 0, c.r(-1, .2)), c.r(.5, .9), c.r(1.2, 3.2), 0, 5, 1.05, L.lid, L.rock, L.low)
			if i > 0: _hoop(c, Vector3(s * .5, .3, -.4), 1.9 + i * .4, Color("e8549a"), .55)
			c.cluster(Vector3(-s * .3, 0, .6), 1.5, L.gem, 4)
		else:
			c.slab(Vector3(0, 2.0 + i, 0), Vector3(1.3, 4 + i * 2, 1.3), Basis(Vector3.UP, .4), L.stone.lightened(.2)); c.crystal(Vector3(0, 3.8 + i * 2, 0), .75, 2.0, Vector3.ZERO, L.stone.lightened(.25), 4, .1); c.slab(Vector3(1.5, .9, .5), Vector3(.9, 2.2, .9), Basis(Vector3.UP, .4), L.stone.lightened(.2)); c.slab(Vector3(-1.4, 1.2, .2), Vector3(.8, 2.8, .8), Basis(Vector3.UP, .4), L.stone.lightened(.2))
			if i != 1: _ring(c, Vector3(0, 3.4 + i, 0), 2.7 + i * .4, L.stone.lightened(.25))
		set_.append(c.done())
	var spots := [[Vector3(-11, -15, -4), 0], [Vector3(10, -13, -17), 1], [Vector3(20, -19, 6), 2], [Vector3(-24, -21, -22), 2], [Vector3(-2, -24, 14), 1], [Vector3(27, -22, -24), 0], [Vector3(-26, -14, 16), 1]]
	for q: Array in spots: var n := MeshInstance3D.new(); n.mesh = set_[q[1]]; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.rotation.y = q[0].x * .3; add_child(n); far_.append([n, q[0], l])

func _hoop(c: RefCounted, p: Vector3, rad: float, col: Color, glow := 0.0) -> void:
	var pts: Array = []; var w: Array = []
	for i in 13: var a := PI * i / 12; pts.append(p + Vector3(cos(a) * rad, sin(a) * rad, 0)); w.append(.24)
	c.pipe(pts, w, col, 5)
func _ring(c: RefCounted, p: Vector3, rad: float, col: Color) -> void: c.turned(p, [[rad, -.12, col], [rad + .4, -.12, col], [rad + .4, .12, col], [rad, .12, col], [rad, -.12, col]], 16)

## Every frame: the sky goes over to the colours of the place you are in, far islands keep up, and grass knows where the twins are.
func breathe(dt: float) -> void:
	var L: Dictionary = LOOKS[look]; var k := 1.0 - exp(-dt * 2.2)
	for key: String in ["top", "bottom", "cloud", "shade", "sun", "sky"]: tint[key] = (tint[key] as Color).lerp(L[key], k)
	for key: String in ["sun_k", "sky_k"]: tint[key] = lerpf(tint[key], L[key], k)
	var s := A.sky.material_override as ShaderMaterial; s.set_shader_parameter("top", tint.top); s.set_shader_parameter("low", tint.bottom); s.set_shader_parameter("cloud", tint.cloud); s.set_shader_parameter("shade", tint.shade); storm = lerpf(storm, 1.0 if look == 2 or is_instance_valid(A.boss) and not A.boss.idle else 0.0, k); s.set_shader_parameter("swirl", storm); A.sun.light_color = tint.sun; A.env.ambient_light_color = tint.sky; var c: Vector3 = A.focus
	for q: Array in far_: q[0].visible = q[2] == look; var b: Vector3 = q[1]; q[0].position = Vector3(c.x + wrapf(b.x - c.x, -34, 34), b.y, c.z - 26 + wrapf(b.z - c.z + 26, -30, 30))
	blades[0].set_shader_parameter("who", A.kit.pos); blades[0].set_shader_parameter("who2", A.echo.pos if A.echo.on else Vector3(0, -99, 0))
	for f: ShaderMaterial in fluids: f.set_shader_parameter("dim", A.dim)
