extends RefCounted
## The test island: how far can one place go? Everything big on it is sculpted (models/relic.glb, made by models/make/relic.py) and painted (relic.gdshader).
## A guardian with long ears stood here, and somebody cut him in two with one stroke. The same straight cut runs through the gate, the stairs and the floor.
## And everything that is loose leans, blows and drifts the same way: up and to the right, to where the storm pulls.

const RELIC := preload("res://relic.gdshader"); const GROUND := preload("res://ground.gdshader"); const IVY := preload("res://ivy.gdshader"); const WATER := preload("res://water.gdshader"); const FALL := preload("res://fall.gdshader"); const CLOTH := preload("res://cloth.gdshader"); const SHAFT := preload("res://shaft.gdshader"); const MIST := preload("res://mist.gdshader"); const Craft := preload("res://craft.gd")
## Where you can walk, and where the water is. The same in models/make/relic.py.
const FLOOR := [Vector2(-14.6, -9.2), Vector2(-15.6, -5.0), Vector2(-14.9, .5), Vector2(-15.4, 4.6), Vector2(-12.9, 8.2), Vector2(-8.6, 10.5), Vector2(-3.8, 10.1), Vector2(.6, 11.4), Vector2(5.4, 10.5), Vector2(9.6, 9.1), Vector2(12.6, 6.8), Vector2(13.5, 3.0), Vector2(12.9, -.4), Vector2(11.3, -3.6), Vector2(10.8, -7.0), Vector2(9.6, -9.2)]
const POOL := [Vector2(11.2, -9.6), Vector2(11.4, -6.9), Vector2(11.9, -3.7), Vector2(13.5, -.4), Vector2(14.2, 3.0), Vector2(13.8, 6.2), Vector2(13.9, 8.3), Vector2(16.3, 8.3), Vector2(16.6, 6.4), Vector2(17.0, 3.0), Vector2(17.0, .2), Vector2(18.2, -2.5), Vector2(18.6, -6.0), Vector2(17.6, -9.6)]
const SUN := Vector3(-34, -62, 0)   # lower and more from the side than elsewhere: long shadows, and every edge shows
const SUN2 := Vector3(-9, 128, 0); const SUN2_K := 1.45; const SUN2_C := Color(.06, .62, 1.0)   # the second light: low, from behind on the right, the colour of the water. It only finds what stands up, never the floor
const BUST := Vector3(-3.2, 0, -7.1)
static func plan(look: int) -> Dictionary: return {"look": look, "main": PackedVector2Array(FLOOR), "isles": [[Vector2.ZERO, 14.6, 10.4, 0.0]], "lobes": [[Vector2.ZERO, 14.6, 10.4, 0.0]],
	"blocks": [[BUST + Vector3(.2, 0, -.2), 1.75], [BUST + Vector3(-1.9, 0, .2), 1.0], [Vector3(-9.6, 0, 3.4), 1.45], [Vector3(8.6, 0, 3.6), 1.0], [Vector3(3.4, 0, 6.9), .8]]}

static var _parts := {}; static var _paint: Texture2D
static func part(what: String) -> Mesh:
	if _parts.is_empty(): var sc: Node = (load("res://models/relic.glb") as PackedScene).instantiate(); for n in sc.get_children(): _parts[str(n.name)] = (n as MeshInstance3D).mesh
	return _parts[what]
static func paint() -> Texture2D:
	if not _paint: _paint = load("res://models/paint.png")
	return _paint
static func skin(L: Dictionary, more := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = RELIC; m.set_shader_parameter("paint", paint()); m.set_shader_parameter("haze", L.haze); for k: String in more: m.set_shader_parameter(k, more[k])
	return m

## Many small pieces at once: [name, where]. One thing to draw for each kind.
static func heap(node: Node3D, list: Array, m: Material, shadow := true) -> void:
	var kinds := {}; for q: Array in list: if not kinds.has(q[0]): kinds[q[0]] = []
	for q: Array in list: kinds[q[0]].append(q[1])
	for k: String in kinds:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = part(k); mm.instance_count = kinds[k].size(); for i in mm.instance_count: mm.set_instance_transform(i, kinds[k][i])
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(n)

static func put(node: Node3D, what: String, m: Material, at := Transform3D(), shadow := true) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = part(what); n.material_override = m; n.transform = at; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(n); return n
## z shows one way, and y as near as it can to another.
static func facing(z: Vector3, up: Vector3) -> Basis: z = z.normalized(); up = (up - z * up.dot(z)).normalized(); return Basis(up.cross(z), up, z)
static func at(p: Vector3, turn := Vector3.ZERO, s := 1.0) -> Transform3D: return Transform3D(Basis.from_euler(turn * PI / 180.0).scaled(Vector3.ONE * s), p)

## Everything, as small jobs.
static func jobs(W: Node3D, node: Node3D, L: Dictionary, look: int) -> Array:
	var stone := skin(L); var c := Craft.new(77); var todo: Array = []
	todo.append(_floor.bind(W, node, L, look)); todo.append(_built.bind(node, stone, L)); todo.append(_loose.bind(node, stone)); todo.append(_drift.bind(node, L)); todo.append(_water.bind(W, node, L)); todo.append(_trees.bind(W, node, c, L, stone)); todo.append(_edges.bind(W, node, c, L)); todo.append(_cloth.bind(node, L)); todo.append(_light.bind(W, node, L)); todo.append(_far.bind(W, node, L))
	todo.append(func() -> void: var m := MeshInstance3D.new(); m.mesh = c.done(); m.material_override = W.land[look]; node.add_child(m))
	return todo

static func _floor(W: Node3D, node: Node3D, L: Dictionary, look: int) -> void:
	var poly := PackedVector2Array(FLOOR); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in poly.size(): for v: Vector2 in [Vector2.ZERO, poly[(i + 1) % poly.size()], poly[i]]: st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0 if v == Vector2.ZERO else 1.0, 0)); st.add_vertex(Vector3(v.x, 0, v.y))
	var n := MeshInstance3D.new(); n.mesh = st.commit(); var m := ShaderMaterial.new(); m.shader = GROUND; for k in ["base", "lit", "deep", "soil", "stone", "seam", "inlay"]: m.set_shader_parameter(k, L[k])
	m.set_shader_parameter("kind", 7); m.set_shader_parameter("bare", .55); m.set_shader_parameter("paint", paint()); n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(n)
	W._carpet(node, poly, Vector2.ZERO, look, true)
	# the terraces at the back are overgrown too
	for q: Array in [[[Vector2(-5.2, -10.35), Vector2(1.3, -10.35), Vector2(1.3, -15.2), Vector2(-5.2, -15.2)], 1.50], [[Vector2(-16.2, -10.35), Vector2(-11.2, -10.35), Vector2(-11.2, -15.2), Vector2(-16.2, -15.2)], 1.50], [[Vector2(8.4, -10.7), Vector2(10.7, -10.7), Vector2(10.7, -15.4), Vector2(8.4, -15.4)], 2.75], [[Vector2(14.6, -10.7), Vector2(17.0, -10.7), Vector2(17.0, -15.4), Vector2(14.6, -15.4)], 2.75], [[Vector2(.8, -17.6), Vector2(9.0, -17.6), Vector2(9.6, -20.4), Vector2(7.6, -22.8), Vector2(2.2, -23.0), Vector2(-.2, -20.4)], 4.34]]:
		var p := PackedVector2Array(q[0]); var mid := Vector2.ZERO; for v in p: mid += v / p.size()
		var up := Node3D.new(); up.position.y = float(q[1]) + .03; node.add_child(up); W._carpet(up, p, mid, look, false); var g: ShaderMaterial = W.carpets[-1][1]; g.set_shader_parameter("kind", 8); g.set_shader_parameter("level", up.position.y)

## What was built here, and what is left of it.
static func _built(node: Node3D, stone: Material, L: Dictionary) -> void:
	for k in ["guardian", "plinth", "left_wall", "right_wall", "gate"]: put(node, k, stone)
	put(node, "stairs", skin(L, {"stone": Color("4d4a74"), "pale": Color("7f80ac"), "deep": Color("221a42"), "moss": Color("5e2c46"), "moss2": Color("c4643e"), "grown": -.55, "air": .20, "tread": Color(.80, .55, .56, .85)}))   # dark behind the pale gate, so the gate stands out
	put(node, "landing", skin(L, {"grown": -.50, "air": .95}))
	put(node, "island", skin(L, {"scale": .11, "grown": -.16, "carved": .5, "drop": 5.0, "foot": 19.0, "stone": Color("5d5c8c"), "pale": Color("8f90bd"), "deep": Color("231a46")}), at(Vector3(0, -.17, 0)))
	put(node, "bust", stone, Transform3D(facing(Vector3(-.22, .20, .95), Vector3(.52, .85, -.10)).scaled(Vector3.ONE * 1.36), BUST + Vector3(-.3, .62, -.9)))
	put(node, "ear", stone, at(Vector3(.9, .28, -7.6), Vector3(70, 40, 20), 1.1))
	for q: Array in [["column1", Vector3(8.6, -.12, 3.6), Vector3(0, 20, 5)], ["column2", Vector3(3.4, -.10, 6.9), Vector3(0, 50, 4)], ["column0", Vector3(-14.2, 1.4, -10.9), Vector3(0, 0, 6)], ["column1", Vector3(9.3, 2.65, -11.2), Vector3(0, 30, 6)], ["column0", Vector3(16.4, 2.6, -14.6), Vector3(0, 60, 9)], ["column2", Vector3(1.2, 4.2, -19.4), Vector3(0, 10, 7)], ["column1", Vector3(8.6, 4.2, -21.2), Vector3(0, 80, 8)], ["drums", Vector3(-9.6, 0, 3.4), Vector3(0, -20, 0)]]: put(node, q[0], stone, at(q[1], q[2]))

## Stones that lie about: heaps at the foot of the walls, a broken rim along the edge, some in the water.
static func _loose(node: Node3D, stone: Material) -> void:
	var g := RandomNumberGenerator.new(); g.seed = 12; var all: Array = []
	for q: Array in [[Vector2(-13.6, -8.5), 2, 1.75], [Vector2(-5.9, -8.8), 2, 1.25], [Vector2(8.6, -8.5), 2, 1.2], [Vector2(18.6, -8.0), 1, 1.5], [Vector2(18.2, -.6), 2, 1.5], [Vector2(17.6, 5.0), 2, 1.4], [Vector2(14.9, .8), 1, .9]]:
		for i in int(q[1]): var s: float = float(q[2]) * (1.0 if i == 0 else g.randf_range(.45, .6)); var p: Vector2 = q[0] + (Vector2.ZERO if i == 0 else Vector2(1.5 * float(q[2]) * (1 if g.randf() < .5 else -1), g.randf_range(-.1, .5))); all.append([["rock0", "stone1", "stone2", "rock1", "stone0"][g.randi() % 5], at(Vector3(p.x, s * .22, p.y), Vector3(g.randf_range(-16, 16), g.randf() * 360, g.randf_range(-16, 16)), s)])
	var poly := PackedVector2Array(FLOOR)   # the rim. Low in front, so it never hides anyone
	for i in poly.size():
		var a := poly[i]; var b := poly[(i + 1) % poly.size()]; if (a.y < -8 and b.y < -8) or (a.x > 9.7 and b.x > 9.7 and a.y < 6.8): continue
		var n := int(a.distance_to(b) / 2.6); var out := (b - a).orthogonal().normalized(); if out.dot(a) < 0: out = -out
		for k in n:
			if g.randf() < .40: continue
			var p := a.lerp(b, (k + g.randf_range(.25, .75)) / n) + out * g.randf_range(.18, .45); var s := g.randf_range(1.0, 1.35); all.append([["stone0", "stone1", "stone2", "rock2"][g.randi() % 4], at(Vector3(p.x, -.38 if p.y > 0 else -.16, p.y), Vector3(g.randf_range(-7, 7), rad_to_deg(-(b - a).angle()) + g.randf_range(-14, 14), g.randf_range(-7, 7)), s)])
	heap(node, all, stone)

## Pieces the storm has already picked up. They hang in the air and are on their way.
static func _drift(node: Node3D, L: Dictionary) -> void:
	var g := RandomNumberGenerator.new(); g.seed = 5; var m := skin(L, {"bob": .22, "rim_k": .5}); var all: Array = []
	put(node, "wedge0", m, at(Vector3(8.3, 7.5, -10.4), Vector3(14, 10, 38), 1.0))
	for i in 17:
		var k := pow(g.randf(), .8); var p := Vector3(6.0 + 26.0 * k + g.randf_range(-2.5, 2.5), 4.0 + 13.0 * k + g.randf_range(-2.2, 2.2), -12.0 - 22.0 * k + g.randf_range(-3.5, 3.5)); all.append([("rock%d" if g.randf() < .55 else "stone%d") % (g.randi() % 4), at(p, Vector3(g.randf() * 360, g.randf() * 360, g.randf() * 360), g.randf_range(.55, 1.5) * (1.0 + .8 * k))])
	heap(node, all, m, false)

## The pool, the stream that leaves it, and the water that falls into and out of them.
static func _water(W: Node3D, node: Node3D, L: Dictionary) -> void:
	var poly := PackedVector2Array(POOL); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var s := .42; var near := func(v: Vector2) -> float:
		var d := 99.0; for i in poly.size(): if not (poly[i].y > 8 and poly[(i + 1) % poly.size()].y > 8): d = minf(d, Geometry2D.get_closest_point_to_segment(v, poly[i], poly[(i + 1) % poly.size()]).distance_to(v))
		return d if Geometry2D.is_point_in_polygon(v, poly) else -d
	var val := {}; var get_ := func(i: int, j: int) -> Array:
		var k := Vector2i(i, j); if not val.has(k): var v := Vector2(10.6 + i * s, -10.0 + j * s); val[k] = [v, near.call(v)]
		return val[k]
	for j in 44: for i in 20:
		var q := [get_.call(i, j), get_.call(i + 1, j), get_.call(i + 1, j + 1), get_.call(i, j + 1)]; if q.all(func(z: Array) -> bool: return z[1] < -.9) or (q[2][0] as Vector2).y > 8.7: continue
		for k: int in [0, 1, 2, 0, 2, 3]: var z: Array = q[k]; st.set_normal(Vector3.UP); st.set_uv(Vector2(z[1], .15 + .95 * smoothstep(-5.0, 4.0, z[0].y))); st.add_vertex(Vector3(z[0].x, -.30, z[0].y))
	var m := ShaderMaterial.new(); m.shader = WATER; m.set_shader_parameter("splash", Vector3(12.6, -8.35, 1.5)); var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(n); W.flows.append(m)
	_fall(W, node, Vector3(12.6, 2.36, -8.72), 1.55, 2.75, .55, L, 1.0); _fall(W, node, Vector3(15.1, -.29, 8.35), 3.1, 15.0, 1.1, L)

static func _fall(W: Node3D, node: Node3D, p: Vector3, wide: float, deep: float, out: float, L: Dictionary, lands := 0.0, far := 0.0) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 12; var rows: Array = []
	for i in n + 1: var k := float(i) / n; rows.append(Vector3(0, .02 - deep * pow(k, 1.7), out * (1.0 - pow(1.0 - k, 2.2))))
	for i in n: for v: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]: var k: float = float(v[0]) / n; st.set_uv(Vector2(v[1], k)); st.set_normal(Vector3.BACK); st.add_vertex(rows[v[0]] + Vector3((v[1] - .5) * wide * (1.0 + k * .16), 0, .10 * sin(v[1] * PI)))
	var f := ShaderMaterial.new(); f.shader = FALL; f.set_shader_parameter("haze", L.haze); f.set_shader_parameter("long_", deep); f.set_shader_parameter("wide", wide); f.set_shader_parameter("lands", lands); f.set_shader_parameter("far", far); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = f; m.position = p; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(m); W.flows.append(f)

## Old trees, all blown the same way, with red crowns. Some grow on ledges below the front edge: they frame the picture and never stand in the way.
static func _trees(W: Node3D, node: Node3D, c: RefCounted, L: Dictionary, stone: Material) -> void:
	var red: Color = L.leaf; var pink: Color = L.leaf2
	for q: Array in [[Vector3(-14.9, 1.4, -12.6), 1.05, 12.0, red], [Vector3(6.6, 4.2, -20.6), 1.15, -14.0, pink], [Vector3(15.6, 2.65, -12.4), 1.0, 25.0, red], [Vector3(-17.6, -3.4, 1.2), .95, 30.0, red], [Vector3(-15.8, -5.4, 11.6), 1.0, 10.0, pink], [Vector3(2.4, -6.0, 15.0), 1.0, -20.0, red], [Vector3(11.6, -5.6, 13.0), .95, 15.0, red], [Vector3(20.6, -3.6, 4.6), .95, 0.0, pink]]:
		var s: float = q[1]; var t := at(q[0], Vector3(0, q[2], 0), s); put(node, "trunk%d" % (c.rng.randi() % 2), stone, t)
		for b: Array in [[Vector3(2.35, 4.15, .15), Vector3(2.15, 1.45, 1.8), 0.0], [Vector3(-1.30, 3.45, .35), Vector3(1.55, 1.15, 1.4), .10], [Vector3(.65, 4.95, -.35), Vector3(1.65, 1.20, 1.5), 1.0]]: c.dome(t * (b[0] as Vector3), (b[1] as Vector3) * s, (q[3] as Color).lerp(pink if q[3] == red else red, .55 * float(b[2])), -.10)   # three big domes, each in one colour
	for p: Vector3 in [Vector3(-16.0, 1.5, -10.6), Vector3(-10.9, 1.5, -10.7), Vector3(.9, 1.5, -11.2), Vector3(14.4, 2.75, -10.8), Vector3(18.6, .0, -9.4), Vector3(18.9, -.2, 1.4), Vector3(-.4, 4.3, -18.0)]: var z: float = c.r(.75, 1.05); c.dome(p - Vector3(0, .15, 0), Vector3(z, z * .78, z * .9), red.lerp(pink, float(c.rng.randi() % 2)))

## Grass that hangs over the edge, and creepers.
static func _edges(W: Node3D, node: Node3D, c: RefCounted, L: Dictionary) -> void:
	var grass: Array = []; W._tufts(c, PackedVector2Array(FLOOR), Vector2.ZERO, grass, L, false, []); W._grass(node, grass)
	var m := ShaderMaterial.new(); m.shader = IVY; put(node, "ivy", m)

## The only cloth left: tied to the hilt, as long as the wind lets it be.
static func _cloth(node: Node3D, _L: Dictionary) -> void: cloth(node, [[Vector3(-7.45, 6.25, -10.2), Vector3(5.6, 1.7, 1.2), .95], [Vector3(-7.45, 6.1, -10.25), Vector3(3.9, .5, 1.9), .7]])
## Torn cloth in the wind: [where it is tied, where it reaches, how wide].
static func cloth(node: Node3D, list: Array) -> void:
	for q: Array in list:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 26; var side := Vector3(-.25, 1, .1).normalized()
		for i in n: for j in 3: for v: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]: var k: float = float(v[0]) / n; var u: float = v[1] / 3.0; st.set_uv(Vector2(k, u)); st.set_normal(Vector3.BACK); st.add_vertex((q[1] as Vector3) * k + side * (u - .5) * float(q[2]) * (.35 + .65 * minf(k * 4.0, 1.0)))
		var m := ShaderMaterial.new(); m.shader = CLOTH; if (q as Array).size() > 3: m.set_shader_parameter("color", q[3]); m.set_shader_parameter("dark", (q[3] as Color).darkened(.62))
		var c := MeshInstance3D.new(); c.mesh = st.commit(); c.material_override = m; c.position = q[0]; node.add_child(c)

## The sun comes in low through a second gate that you never see, only its shadow; and through the leaves. You see the beams, too.
static func _light(W: Node3D, node: Node3D, L: Dictionary) -> void:
	var up := Basis.from_euler(SUN * PI / 180.0).z; var tall := 13.0; var off := up * (tall / up.y); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var g := RandomNumberGenerator.new(); g.seed = 21
	var tri := func(a: Vector2, b: Vector2, c: Vector2, k: float) -> void: for v: Vector2 in [a, b, c]: st.set_uv(Vector2(k, a.x)); st.add_vertex(Vector3(v.x, 0, v.y))
	var quad := func(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void: tri.call(a, b, c, 0.0); tri.call(a, c, d, 0.0)
	# the gate's shadow lies across the floor from the left: two piers and a ring, drawn long
	var way := -Vector2(up.x, up.z).normalized(); var side := way.orthogonal(); var foot := Vector2(-17.0, 6.4); var P := func(x: float, y: float) -> Vector2: return foot + side * x + way * y
	for s: float in [-1, 1]: quad.call(P.call(s * 3.1, -4), P.call(s * 5.3, -4), P.call(s * 5.3, 9.0), P.call(s * 3.1, 9.0)); quad.call(P.call(s * 2.8, 8.2), P.call(s * 5.7, 8.2), P.call(s * 5.7, 9.3), P.call(s * 2.8, 9.3))
	for i in 11:
		if i == 7: continue
		var a := PI * i / 11.0; var b := PI * (i + .97) / 11.0; var r := 5.2 + (.6 if i % 2 == 0 else 0.0); quad.call(P.call(cos(a) * 3.1, 9 + sin(a) * 4.6), P.call(cos(a) * r, 9 + sin(a) * r * 1.42), P.call(cos(b) * r, 9 + sin(b) * r * 1.42), P.call(cos(b) * 3.1, 9 + sin(b) * 4.6))
	# leaves
	for q: Array in [[Vector2(-9.0, -5.5), 3.4, 16], [Vector2(9.5, 6.5), 3.2, 15], [Vector2(6.5, -4.6), 2.2, 9], [Vector2(-10.5, 9.5), 2.4, 10], [Vector2(13.5, -6.5), 2.6, 9]]:
		for i in int(q[2]):
			var p: Vector2 = q[0] + Vector2.from_angle(g.randf() * TAU) * float(q[1]) * sqrt(g.randf()); var r := g.randf_range(.45, 1.25); var k := 7 + g.randi() % 4; var turn := g.randf() * TAU; var pts: Array = []; for j in k * 2: pts.append(p + Vector2.from_angle(turn + TAU * j / (k * 2.0)) * r * (g.randf_range(.92, 1.15) if j % 2 == 0 else g.randf_range(.66, .84)))
			for j in pts.size(): tri.call(p, pts[j], pts[(j + 1) % pts.size()], 1.0)
	var n := MeshInstance3D.new(); n.mesh = st.commit(); if not W._leafy: W._leafy = ShaderMaterial.new(); W._leafy.shader = preload("res://canopy.gdshader")
	n.material_override = W._leafy; n.position = off; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; node.add_child(n)
	# beams, where the light comes through
	for q: Array in [[P.call(-1.3, 9.5), 2.0, .26], [P.call(1.2, 8.0), 1.7, .30], [P.call(.2, 12.0), 1.2, .24], [Vector2(5.4, -8.6), 1.5, .34], [Vector2(3.9, -9.2), .9, .28], [Vector2(-1.0, 6.6), 1.4, .16]]:
		var bs := SurfaceTool.new(); bs.begin(Mesh.PRIMITIVE_TRIANGLES); var o := Vector3(q[0].x, 0, q[0].y); var x := up.cross(Vector3(0, .5, .866)).normalized() * float(q[1]); var top := o + up * 17.0
		for v: Array in [[top - x * .7, 0, 0], [top + x * .7, 1, 0], [o + x, 1, 1], [top - x * .7, 0, 0], [o + x, 1, 1], [o - x, 0, 1]]: bs.set_uv(Vector2(v[1], v[2])); bs.add_vertex(v[0])
		var m := ShaderMaterial.new(); m.shader = SHAFT; m.set_shader_parameter("much", q[2]); m.set_shader_parameter("seed", o.x); m.render_priority = 3; var b := MeshInstance3D.new(); b.mesh = bs.commit(); b.material_override = m; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(b); W.flows.append(m)

## Behind and below: more of the same ruin, paler and bluer the farther it is. One tall rock was cut by the same sword.
static func _far(W: Node3D, node: Node3D, L: Dictionary) -> void:
	var near := skin(L, {"far": .34, "foot": 60.0, "drop": 8.0, "rim_k": .5}); var mid := skin(L, {"far": .58, "foot": 90.0, "drop": 14.0, "rim_k": .4}); var last := skin(L, {"far": .78, "foot": 140.0, "drop": 30.0, "rim_k": .2})
	for q: Array in [["spire0", Vector3(-21, -21, -34), Vector3(0, 10, -5), 1.7, near], ["far_gate", Vector3(19, -9, -40), Vector3(0, -18, -6), 1.15, near], ["spire1", Vector3(33, -18, -30), Vector3(0, 40, -9), 1.4, near], ["island", Vector3(-31, -14, -20), Vector3(0, 70, -4), .30, near], ["rock2", Vector3(-24, -9, 6), Vector3(10, 30, -8), 3.0, near], ["rock0", Vector3(27, -11, 13), Vector3(0, 80, -6), 3.4, near],
		["spire1", Vector3(-46, -34, -66), Vector3(0, 0, -6), 3.0, mid], ["spire0", Vector3(6, -36, -72), Vector3(0, 60, -8), 2.7, mid], ["far_gate", Vector3(-14, -21, -62), Vector3(0, 24, -5), 1.9, mid], ["island", Vector3(42, -26, -64), Vector3(0, 200, -8), .62, mid], ["spire1", Vector3(58, -34, -58), Vector3(0, 90, -11), 2.6, mid], ["island", Vector3(-4, -34, -30), Vector3(0, 120, -5), .55, mid],
		["spire0", Vector3(-78, -60, -118), Vector3(0, 30, -8), 5.2, last], ["spire1", Vector3(-26, -58, -124), Vector3(0, 50, -9), 5.0, last], ["far_gate", Vector3(36, -34, -120), Vector3(0, -20, -9), 4.0, last], ["spire0", Vector3(86, -62, -112), Vector3(0, 10, -12), 5.4, last], ["island", Vector3(14, -52, -86), Vector3(0, 10, -6), 1.2, last], ["island", Vector3(-52, -46, -84), Vector3(0, 90, -6), 1.0, last]]:
		put(node, q[0], q[4], at(q[1], q[2], q[3]), false).lod_bias = .3
	for q: Array in [[Vector3(-1.5, 2.5, -58), 3.6, 46.0, .52], [Vector3(2.6, .5, -60), 1.8, 40.0, .56], [Vector3(24, 3.0, -52), 3.0, 40.0, .45], [Vector3(-33, -2, -46), 4.5, 44.0, .48], [Vector3(-34, 14, -112), 9.0, 80.0, .72], [Vector3(20, 10, -108), 7.0, 80.0, .70], [Vector3(52, 12, -104), 10.0, 80.0, .72]]: _fall(W, node, q[0], q[1], q[2], .8, L, 0.0, q[3])
	put(node, "island", mid, at(Vector3(0, 1.4, -63), Vector3(0, 160, -4), .42), false); put(node, "island", near, at(Vector3(24, 2.2, -57), Vector3(0, 30, -5), .34), false); put(node, "far_gate", mid, at(Vector3(-3.5, 1.5, -64), Vector3(0, 14, -7), .62), false)
	for q: Array in [[Vector3(0, -11, -26), .40, -22], [Vector3(0, -22, -50), .55, -23]]:
		var m := MeshInstance3D.new(); var z := QuadMesh.new(); z.size = Vector2(230, 150); z.orientation = PlaneMesh.FACE_Y; m.mesh = z; var mm := ShaderMaterial.new(); mm.shader = MIST; mm.set_shader_parameter("tint", (L.haze as Color).lerp(L.cloud, .5)); mm.set_shader_parameter("much", q[1]); mm.render_priority = q[2]; m.material_override = mm; m.position = q[0]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(m)
