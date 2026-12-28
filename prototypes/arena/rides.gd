extends Node3D
## The way to the next island. Clear one, pick a card, then choose: a jump pad, a zipline, or a sky ray you have to leap onto.
## Gems hang along every way, so there is something to do on it. Steer in the air, hop between the two cables, walk about on the ray.

const Craft := preload("res://craft.gd"); const Fx := preload("res://fx.gd"); const LAND := preload("res://land.gdshader"); const SIGN := preload("res://sign.gdshader")
const NAMES := {"pad": "Jump pad", "zip": "Zipline", "ray": "Sky ray", "stones": "Stepping stones"}; const HOW := {"pad": "Step on it", "zip": "Walk into it", "ray": "Dash onto its back", "stones": "Dash from stone to stone"}
const GAP := 57.0; const HANG := 1.90; const HIGH := 3.3
var A; var list: Array = []; var on := {}; var t := 0.0; var side := Vector3.RIGHT; var lat := 0.0; var lat_v := 0.0; var lane := 1.0; var lane_to := 1.0; var hop := 9.0; var gone := 0.0; var far := {}
var gems: Array = []; var got := 0; var bag: Array = []; var tails: Array = []; var meshes := {}; var metal: ShaderMaterial; var hide: ShaderMaterial; var leaving: Array = []; var gem_mat: ShaderMaterial; var tail_mat: StandardMaterial3D

func setup(arena) -> void:
	A = arena; metal = ShaderMaterial.new(); metal.shader = LAND; metal.set_shader_parameter("foot", 40.0); hide = metal.duplicate(); hide.set_shader_parameter("flap", 3.2); gem_mat = metal.duplicate(); gem_mat.set_shader_parameter("edge_light", .7)
	var c := Craft.new(3); var teal := Color("3a7f90"); var lit := Color("5fb0bd"); var dark := Color("37435e"); var gold := Color("ffb52e")
	c.turned(Vector3.ZERO, [[1.55, -.1, dark], [1.55, .10, teal], [1.36, .22, lit], [1.12, .24, dark], [1.12, .30, gold, .5], [1.0, .30, gold, .5], [1.0, .17, dark], [0, .17, dark]], 12, .1)
	for i in 6: var a := TAU * i / 6; var o := Vector3(cos(a), 0, sin(a)); c.slab(o * 1.46 + Vector3(0, .20, 0), Vector3(.42, .40, .62), Basis(Vector3.UP, -a), teal, .0, .18); c.slab(o * 1.69 + Vector3(0, .2, 0), Vector3(.05, .12, .34), Basis(Vector3.UP, -a), gold, .0, .1, .6)
	meshes.pad = c.done(); c = Craft.new(4)   # the post at each end of the zipline
	c.turned(Vector3.ZERO, [[.72, -.2, dark], [.72, .22, teal], [.52, .36, lit], [.30, .42, dark], [.24, 2.9, dark], [.30, 3.0, gold, .4], [.30, 3.14, gold, .4], [.22, 3.2, teal], [.22, 3.6, teal], [0, 3.95, lit]], 8, .2); c.slab(Vector3(0, HIGH, 0), Vector3(2.35, .22, .26), Basis(), teal, .0, .2)
	for s: float in [-1, 1]: c.slab(Vector3(s * .95, HIGH, 0), Vector3(.30, .42, .42), Basis(), dark, .0, .2); c.slab(Vector3(s * .95, HIGH, -.24), Vector3(.16, .16, .1), Basis(), gold, .0, .1, .6); c.slab(Vector3(s * .5, HIGH - .42, 0), Vector3(.9, .12, .14), Basis(Vector3.BACK, s * .75), dark, .0, .2)
	meshes.post = c.done(); meshes.ray = _manta(); c = Craft.new(5)
	c.turned(Vector3.ZERO, [[0, -.40, Color("ff9d1c"), .25], [.24, 0, Color("ffd257"), .30], [0, .40, Color("fff0b0"), .35]], 4); meshes.gem = c.done()
	c = Craft.new(6); c.slab(Vector3.ZERO, Vector3(.44, .07, .09), Basis(), gold, .0, .2, .4); c.slab(Vector3(0, .09, 0), Vector3(.10, .16, .16), Basis(), dark, .0, .2); meshes.grip = c.done()
	tail_mat = StandardMaterial3D.new(); tail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tail_mat.vertex_color_use_as_albedo = true; tail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 2: var n := MeshInstance3D.new(); n.mesh = ImmediateMesh.new(); n.material_override = tail_mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); tails.append([n, [], [Fx.CYAN, Color(.55, .40, 1.0)][i]])
	for i in 2: var g := MeshInstance3D.new(); g.mesh = meshes.grip; g.material_override = metal; g.visible = false; add_child(g); grips.append(g)
var grips: Array = []

## A wide, gentle animal. Its back is flat enough to stand on; the wings do the flying.
func _manta() -> Mesh:
	var c := Craft.new(8); var back := Color("3e4fae"); var wing := Color("5a6fd6"); var tip := Color("8d7bea"); var belly := Color("c9d4ff"); var mark := Color("5fe6ff"); var nose := -4.0
	# half outline of the body seen from above: along the length, then width of the back, and where the wing ends
	var rows := [[-4.0, .55, .75, -.10], [-3.2, 1.5, 2.1, .0], [-1.9, 2.3, 4.4, -.02], [-.3, 2.6, 6.2, -.06], [1.2, 2.3, 4.7, -.08], [2.4, 1.3, 2.3, -.10], [3.4, .5, .7, -.12]]
	for s: float in [-1.0, 1.0]:
		for i in rows.size() - 1:
			var a: Array = rows[i]; var b: Array = rows[i + 1]; var ia := Vector3(0, -.04, a[0]); var ib := Vector3(0, -.04, b[0]); var ma := Vector3(s * a[1], a[3] - .05, a[0]); var mb := Vector3(s * b[1], b[3] - .05, b[0]); var za := lerpf(a[0], .6, .25); var zb := lerpf(b[0], .6, .25)
			c.quad(ia, ib, mb, ma, back.lightened(.06 * (i % 2)), Vector3.UP, .10)
			for k in 3:   # three strips out along the wing, so it can bend
				var k0 := k / 3.0; var k1 := (k + 1) / 3.0; var p := ma.lerp(Vector3(s * a[2], -.12, za), k0); var q := mb.lerp(Vector3(s * b[2], -.12, zb), k0); var u := ma.lerp(Vector3(s * a[2], -.12, za), k1); var v := mb.lerp(Vector3(s * b[2], -.12, zb), k1); c.quad(p, q, v, u, c.tone(wing.lerp(tip, k * .42), .05), Vector3.UP, .10); var dn := Vector3(0, -.30 * (1.0 - k1 * .8), 0); c.quad(p + Vector3(0, -.30 * (1.0 - k0 * .8), 0), q + Vector3(0, -.30 * (1.0 - k0 * .8), 0), v + dn, u + dn, belly.darkened(.25), Vector3.DOWN, .05)
				if k == 2: c.quad(u, v, v + dn, u + dn, tip.lightened(.2), Vector3(s, 0, 0), .15)
			c.quad(ia + Vector3(0, -.75, 0), ib + Vector3(0, -.75, 0), mb + Vector3(0, -.30, 0), ma + Vector3(0, -.30, 0), belly.darkened(.18), Vector3.DOWN)
		c.quad(Vector3(s * .35, -.10, nose + .1), Vector3(s * .95, -.08, nose + .55), Vector3(s * 1.05, .02, nose - 1.0), Vector3(s * .78, .02, nose - 1.05), wing.lightened(.12), Vector3.UP, .1)   # the two horns
		c.slab(Vector3(s * 1.45, .02, -2.75), Vector3(.30, .12, .20), Basis(Vector3.UP, s * .5), Color("f6f4ff"), .0, .2, .5)
		for i in 3: c.quad(Vector3(s * (2.9 + i * 1.15), -.03 - i * .012, -.95 + i * .25), Vector3(s * (3.3 + i * 1.15), -.035 - i * .012, -.80 + i * .25), Vector3(s * (3.2 + i * 1.1), -.035 - i * .012, .55 - i * .12), Vector3(s * (2.8 + i * 1.1), -.03 - i * .012, .5 - i * .12), mark, Vector3.UP, .55)
	c.pipe([Vector3(0, -.2, 3.2), Vector3(0, -.12, 4.6), Vector3(0, -.05, 6.2), Vector3(0, .0, 8.0), Vector3(0, .05, 9.6)], [.26, .17, .12, .08, .02], back.lightened(.1), 5); c.quad(Vector3(-.45, -.02, 7.4), Vector3(.45, -.02, 7.4), Vector3(.12, .0, 8.5), Vector3(-.12, .0, 8.5), mark, Vector3.UP, .4)
	# the saddle: a round mat with gold round the edge, where you stand
	c.turned(Vector3(0, .0, -.2), [[2.05, -.09, Color("e39a26"), .1], [2.05, .01, Color("ffc24a"), .15], [1.86, .03, Color("ffc24a"), .15], [1.84, .015, Color("22477f")], [.95, .02, Color("2b5a96")], [.62, .03, Color("ffc24a"), .15], [.52, .03, Color("ffc24a"), .15], [.50, .02, Color("e9f1ff")], [0, .02, Color("f7faff")]], 14)
	return c.done()

func clear() -> void:
	for e in list + leaving: for n in e.nodes: if is_instance_valid(n): n.queue_free()
	list.clear(); leaving.clear(); on = {}; for g in gems: g[0].queue_free()
	gems.clear(); gone = 0; A.between = false; for q in tails: q[1].clear(); (q[0].mesh as ImmediateMesh).clear_surfaces()
	for g in grips: g.visible = false
	if A.echo.riding: A.echo.riding = false; A.echo.on = false

## One of each new thing, drawn once behind the start screen.
var _warmed := {"nodes": []}
func warm(at: Vector3, on_: bool) -> void:
	if on_:
		for i in 4: _sign(i, Vector2.ONE, at, Basis(), _warmed)
		_put(meshes.gem, gem_mat, at, Vector3.RIGHT, _warmed); _put(meshes.ray, hide, at, Vector3.RIGHT, _warmed); for i in 4: for q in tails: q[1].append([at + Vector3(i * .2, 0, 0), 0.0])
	else: for n in _warmed.nodes: n.queue_free()

func busy() -> bool: return not on.is_empty() and (on.kind != "ray" or on.phase in ["go", "dock"])

func _kinds() -> Array:   # every kind turns up before one comes again
	if bag.size() < 2: var more: Array = ["pad", "zip", "ray"]; more.shuffle(); more = more.filter(func(k: String) -> bool: return not bag.has(k)); bag.append_array(more)
	return [bag.pop_front(), bag.pop_front()]

func open(only := []) -> void:
	clear(); A.between = true; var to: Array = A.world.ahead(); var kinds: Array = _kinds() if only.is_empty() else only; var groups: Array = A.deck.groups(); var dirs := [Vector3(-.7071, 0, -.7071), Vector3(.7071, 0, -.7071)]; A.sfx.play("echo", 1.1, .7)
	for i in 2:
		var d: Vector3 = dirs[i]; var p: Vector3 = A.home + d * GAP; A.world.place(to[i], Vector2(p.x, p.z)); var e := {"kind": kinds[i], "dir": d, "area": to[i], "t": -.12 * i, "nodes": [], "group": groups[i % groups.size()], "from": A.world.rim(A.world.here, d), "to": A.world.rim(to[i], -d)}; call("_make_" + e.kind, e); list.append(e)

## On a run the level says which ways there are.
func open_ways(ways: Array) -> void:
	clear(); A.between = true; A.sfx.play("echo", 1.1, .7)
	for i in ways.size(): var e: Dictionary = ways[i]; e.t = -.12 * i; e.nodes = []; e.from = A.world.rim(A.world.here, e.dir); e.to = A.world.rim(e.area, -e.dir); call("_make_" + e.kind, e); list.append(e)

## On foot. The next island is ground from the start: you are there when you stand on it.
func _make_stones(e: Dictionary) -> void:
	e.at = e.from - e.dir * 1.2; A.path.lay(e.link, A.run_.plan.look if A.run_.on else e.area.look); e.goal = []; for p: PackedVector2Array in e.area.polys: e.goal.append(A.add_island(A.world.Level.moved(p, e.area.at)))
	for b: Array in e.area.blocks: A.blocks.append([b[0] + Vector3(e.area.at.x, 0, e.area.at.y), b[1]])
	_sign(3, Vector2(2.6, 2.6), e.at + Vector3(0, .05, 0), Basis(Vector3.UP.cross(-e.dir), e.dir, Vector3.UP), e)

func _across(e: Dictionary) -> void:
	on = e; _close(); A.kit.last_safe = A.back_on(Vector3(A.kit.pos.x, 0, A.kit.pos.z)); e.gone = 0.0; leaving.append(e); list.clear(); on = {}; A.fx.ring(A.kit.pos, 3.0, Fx.WHITE, .3); A.did("stones"); A.arrive(e.group, e.node)

func _put(mesh: Mesh, m: Material, at: Vector3, d: Vector3, e: Dictionary) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; add_child(n); n.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), at); e.nodes.append(n); return n

func _sign(mode: int, size_: Vector2, at: Vector3, b: Basis, e: Dictionary) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = size_; var m := ShaderMaterial.new(); m.shader = SIGN; m.set_shader_parameter("mode", mode); var n := MeshInstance3D.new(); n.mesh = q; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.global_transform = Transform3D(b, at); e.nodes.append(n); return n

func _make_pad(e: Dictionary) -> void:
	e.at = A.push_out(e.from - e.dir * 2.1, 1.7); e.land = A.world.push_clear(e.area, e.to + e.dir * 6.5); _put(meshes.pad, metal, e.at, e.dir, e)
	_sign(0, Vector2(2.0, 2.0), e.at + Vector3(0, .32, 0), Basis(Vector3.UP.cross(-e.dir), -e.dir * -1.0, Vector3.UP), e); e.beam = _sign(1, Vector2(2.2, 3.4), e.at + Vector3(0, 2.1, 0), A.cam.global_basis, e)

func _make_zip(e: Dictionary) -> void:
	e.at = e.from - e.dir * .9; e.end = e.to + e.dir * .9; side = e.dir.cross(Vector3.UP); _put(meshes.post, metal, e.at, e.dir, e); _put(meshes.post, metal, e.end, e.dir, e); e.long = e.at.distance_to(e.end)
	for s: float in [-1, 1]:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var up: Vector3 = A.cam.global_basis.y; var seg := 30
		for i in seg: var p := wire(e, float(i) / seg, s); var q := wire(e, float(i + 1) / seg, s); var w := (q - p).normalized().cross(A.cam.global_basis.z).normalized() * .16; for v: Array in [[p - w, i, 0], [q - w, i + 1, 0], [q + w, i + 1, 1], [p - w, i, 0], [q + w, i + 1, 1], [p + w, i, 1]]: st.set_uv(Vector2(float(v[1]) / seg, v[2])); st.set_normal(up); st.add_vertex(v[0])
		var m := ShaderMaterial.new(); m.shader = SIGN; m.set_shader_parameter("mode", 2); m.set_shader_parameter("long_", e.long); var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); e.nodes.append(n)
	_sign(3, Vector2(2.6, 2.6), e.at - e.dir * .75 + Vector3(0, .05, 0), Basis(Vector3.UP.cross(-e.dir), e.dir, Vector3.UP), e)

func wire(e: Dictionary, k: float, s: float) -> Vector3: var p: Vector3 = (e.at as Vector3).lerp(e.end, k) + (e.dir as Vector3).cross(Vector3.UP) * s * .95; p.y = HIGH - 1.5 * 4.0 * k * (1.0 - k) * .9; return p

func _make_ray(e: Dictionary) -> void:
	e.at = e.from - e.dir * .9; e.phase = "wait"; e.c = e.from + e.dir * 7.6; e.pos = e.c + e.dir * 14.0; e.face = -e.dir; e.v = Vector3.ZERO; e.nodes.append(null); e.body = _put(meshes.ray, hide, e.pos, e.face, e); e.nodes.erase(null); e.bank = 0.0; e.dip = 0.0
	_board_isle(e); _sign(3, Vector2(2.6, 2.6), e.at + Vector3(0, .05, 0), Basis(Vector3.UP.cross(-e.dir), e.dir, Vector3.UP), e)

func _board_isle(e: Dictionary) -> void: e.idx = A.add_island(); e.line = [Vector2.ZERO, 2.9, 2.9, 0.0]; A.outline.append(e.line); _ground(e)
func _ground(e: Dictionary) -> void: var c := Vector2(e.pos.x, e.pos.z); A.set_island(e.idx, A.world.shape(c, 2.9, 2.9, 0.0)); e.line[0] = c

func step(dt: float) -> void:
	_leave(dt)
	if gone > 0: gone -= dt; if gone <= 0 and A.mode != "fight": A.world.only(A.world.here)
	if list.is_empty(): return
	for e in list:
		e.t += dt
		if e.kind == "ray": _swim(e, dt)
	if on.is_empty():
		var k = A.kit; if not k.state in [k.FREE, k.DASH, k.SLAM, k.LEAP]: return
		for e in list:
			if e.t < .4: continue
			if e.kind == "stones":
				if k.state == k.FREE and k.pos.y < .3 and A.ground(k.pos) in e.goal: _across(e); return
				continue
			var d := Vector2(k.pos.x - e.at.x, k.pos.z - e.at.z).length()
			if e.kind == "ray" and k.state != k.LEAP and A.ground(k.pos) == e.idx or e.kind == "pad" and d < 1.35 and k.pos.y < 1 or e.kind == "zip" and d < 1.5 and k.pos.y < 1.2: _start(e); return
		return
	t += dt; call("_ride_" + on.kind, dt); _gems(dt)

## You are on it. The other way closes, and the island behind you is done with.
func _start(e: Dictionary) -> void:
	on = e; t = 0; lat = 0; lat_v = 0; got = 0; side = (e.dir as Vector3).cross(Vector3.UP); var kit = A.kit; A.echo.reset(); hop = 9
	if e.kind == "ray": e.phase = "dip"; e.dip = 1.0; A.sfx.play("land"); A.sfx.play("ray", .9); return
	_close(); kit.state = kit.RIDE; kit.st = 0; kit.vel = Vector3.ZERO; kit.cut_t = -1; kit.cut_i = -1; kit.rig.swing = ""; kit.dir = e.dir; kit.b_dash = 0; _board()
	if e.kind == "pad": e.start = Vector3(e.at.x, 0, e.at.z); kit.rig.squash(1); A.sfx.play("draw", .9, .8); _string_gems(e, 13)
	else: lane = 1.0 if (kit.pos - e.at).dot(side) >= 0 else -1.0; lane_to = lane; e.d = 0.0; A.sfx.play("clang", .7, 1.3); A.sfx.play("zip", .9); _string_gems(e, 14); for g in grips: g.visible = true

func _close() -> void:
	for o in list: if o != on: o.gone = 0.0; leaving.append(o)
	list = [on]; A.world.enter(on.area); A.path.sink()
func _board() -> void: var o = A.echo; o.on = true; o.riding = true; o.age = 9; o.left = 9; o.act = ""; o.facing = on.dir; o.pos = Vector3(on.at.x, 0, on.at.z) + side * .9; o._last = o.pos

func _string_gems(e: Dictionary, n: int) -> void:
	for i in n:
		var k := .10 + .80 * float(i) / (n - 1); var p := Vector3.ZERO
		match e.kind:
			"pad": p = _arc(e, k) + side * sin(k * TAU * 1.15 + (.0 if e.dir.x < 0 else PI)) * 2.7 + Vector3(0, .9, 0)
			"zip": p = wire(e, k, 1.0 if (i / 3) % 2 == (0 if lane > 0 else 1) else -1.0) - Vector3(0, 1.0, 0)
			"ray": p = (e.pos as Vector3).lerp(_dock(e), .12 + .74 * float(i) / (n - 1)) + side * sin(i * 1.05) * 1.9 + Vector3(0, .95, 0)
		var m := MeshInstance3D.new(); m.mesh = meshes.gem; m.material_override = gem_mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.global_position = p; gems.append([m, p, i])

func _gems(dt: float) -> void:
	for i in range(gems.size() - 1, -1, -1):
		var g: Array = gems[i]; var n: MeshInstance3D = g[0]; n.rotation.y += dt * 4.0; n.global_position.y = g[1].y + sin(A.real * 3.0 + g[2]) * .08; var d: float = (A.kit.pos + Vector3(0, .9, 0)).distance_to(g[1])
		if d < 1.55: got += 1; A.sfx.play("gem", .7, .75 + .055 * got, .0, .0); A.fx.burst(g[1], 9, Fx.GOLD, 9, Vector3.ZERO, .06); A.fx.star(g[1], .9, Fx.GOLD, .12); A.score(1.0); A.got("gem"); n.queue_free(); gems.remove_at(i)

# --- the jump pad

func _arc(e: Dictionary, k: float) -> Vector3: var p: Vector3 = (e.start as Vector3).lerp(e.land, k); p.y = 4.0 * 12.5 * k * (1.0 - k); return p

func _ride_pad(dt: float) -> void:
	var kit = A.kit; var k := clampf((t - .13) / 1.75, 0, 1)
	if t < .13: kit.pos = kit.pos.lerp(on.start + Vector3(0, .25, 0), minf(1, dt * 26)); A.echo.pos = Vector3(on.start.x, 0, on.start.z) + side * .7; return
	if not on.has("up"): on.up = true; A.sfx.play("hurl", 1.1, .8); A.sfx.play("launch", 1.0, .8); A.fx.ring(on.start, 4.2, Fx.WHITE, .4); A.fx.puff(on.start, 14, Color(.93, .92, 1.0), 7); A.fx.light(on.start, Fx.CYAN, 6, .25, 9); A.kick(Vector3(0, 0, -.5)); A.punch = maxf(A.punch, 1.0); A.rumble(.9, .2)
	lat_v = lerpf(lat_v, A.stick.dot(side) * 13.0, 1.0 - exp(-dt * 11.0)); lat = clampf(lat + lat_v * dt, -3.2, 3.2); var w := smoothstep(0, .16, k) * (1.0 - smoothstep(.86, 1.0, k)); var was: Vector3 = kit.pos; kit.pos = _arc(on, k) + side * lat * w; kit.ride_k = k
	var j := clampf((t - .24) / 1.75, 0, 1); A.echo.pos = _arc(on, j) + side * (-lat * .5 + cos(j * TAU * 1.5) * 1.7) * smoothstep(0, .16, j) * (1.0 - smoothstep(.86, 1.0, j)) + side * 1.1 * smoothstep(.8, 1.0, j); A.echo.high = A.echo.pos.y; A.echo.pos.y = 0
	_tail(0, kit.pos + Vector3(0, .8, 0)); _tail(1, A.echo.pos + Vector3(0, A.echo.high + .8, 0)); kit.look = ((kit.pos - was) * Vector3(1, 0, 1)).normalized() if kit.pos.distance_to(was) > .01 else on.dir
	if k < 1: return
	kit.pos = A.back_on(A.push_out(Vector3(kit.pos.x, 0, kit.pos.z), .4)); A.fx.cracks(kit.pos, 3.2, Fx.CYAN, 1.2); A.fx.ring(kit.pos, 5.0, Fx.WHITE, .4); A.fx.puff(kit.pos, 16, Color(.93, .92, 1.0), 8); A.fx.light(kit.pos, Fx.CYAN, 7, .25, 11); A.sfx.play("slam"); A.kick(Vector3(0, 0, .55)); A.punch = maxf(A.punch, 1.2); A.rumble(1, .2); kit.rig.squash(1); kit.land_t = .20; kit.aim = on.dir; _done()

# --- the zipline

func _ride_zip(dt: float) -> void:
	var kit = A.kit; on.d += lerpf(6.0, 24.0, smoothstep(0, .75, t)) * dt; var k: float = clampf(on.d / on.long, 0, 1); hop += dt; var push: float = A.stick.dot(side)
	if hop > .30 and (kit.b_dash > 0 or absf(push) > .55 and signf(push) != lane_to): kit.b_dash = 0; lane_to = -lane_to; hop = 0; A.sfx.play("bounce", .8, 1.2); A.sfx.play("swing", .7, 1.3)
	var h := clampf(hop / .26, 0, 1); lane = lerpf(-lane_to, lane_to, smoothstep(0, 1, h)) if hop < .26 else lane_to; var air := sin(h * PI) * .85; var sway := sin(t * 5.0) * .10
	kit.pos = wire(on, k, lane) - Vector3(0, HANG - air, 0) + side * sway; kit.ride_k = h; kit.look = kit.aim if kit.firing else on.dir; var j := clampf(k - .035, 0, 1); var e = A.echo; var q := wire(on, j, -lane) - Vector3(0, HANG - air * .6, 0); e.pos = Vector3(q.x, 0, q.z); e.high = q.y; e.facing = on.dir
	for i in 2: grips[i].visible = air < .3; grips[i].global_transform = Transform3D(Basis.looking_at(on.dir, Vector3.UP), wire(on, k if i == 0 else j, lane if i == 0 else -lane) + Vector3(0, -.06, 0))
	_tail(0, kit.pos + Vector3(0, .7, 0)); _tail(1, q + Vector3(0, .7, 0))
	if fmod(t, .05) < dt and air < .1: A.fx.burst(wire(on, k, lane), 2, Fx.WHITE, 7, -on.dir, .045, 2)
	if fmod(t, .42) < dt and t > .2: A.sfx.play("zip", .6, .9 + .35 * smoothstep(0, 1, t))
	if k < 1: return
	kit.pos = A.back_on(kit.pos + on.dir * .8, .6); kit.pos.y = 1.3; kit.vel = on.dir * 13.0; kit.boost = .3; kit.slid = .16; e.pos = A.back_on(e.pos + on.dir * .8, .6); A.sfx.play("leap", .7); A.fx.puff(kit.pos, 6); _done()

# --- the sky ray

func _dock(e: Dictionary) -> Vector3: return e.to - e.dir * 2.1

func _swim(e: Dictionary, dt: float) -> void:
	var was: Vector3 = e.pos; var want := was; var aim: Vector3 = e.face
	match e.phase:
		"wait":   # round and round, passing close to the edge each time
			var a: float = e.t * 1.10; var s: Vector3 = (e.dir as Vector3).cross(Vector3.UP); var ring: Vector3 = e.c - e.dir * cos(a) * 2.4 + s * sin(a) * 3.0; want = was.lerp(ring, minf(1, dt * (1.2 + e.t * .9))) if e.t < 4 else ring
		"dip": want = was + e.v * dt * .4
		"go", "dock":
			var to := _dock(e); var left := was.distance_to(to); e.speed = minf(move_toward(e.speed, 14.5, dt * 9.0), maxf(left * 1.9, .6)); want = was.move_toward(to, e.speed * dt)
			if left < .25: e.phase = "dock"
		"off": e.speed = move_toward(e.speed, 15.0, dt * 9.0); e.turn = (e.turn as Vector3).rotated(Vector3.UP, dt * .5); want = was + e.turn * e.speed * dt
	var d := want - was; d.y = 0; e.pos = want; e.v = d / maxf(dt, .0001)
	if e.v.length() > .8: aim = e.v.normalized()
	var ang := (e.face as Vector3).signed_angle_to(aim, Vector3.UP); e.face = (e.face as Vector3).rotated(Vector3.UP, ang * minf(1, dt * 3.4)).normalized(); e.bank = lerpf(e.bank, clampf(ang * .5, -.35, .35) if e.phase != "dip" else 0.0, minf(1, dt * 4)); e.dip = move_toward(e.dip, 0, dt * 2.2)
	if e.phase != "off":
		var k = A.kit; var stood: bool = k.state != k.FALL and k.state != k.LEAP and k.state != k.DASH and _over(e, k.pos); _carry(e, d); _ground(e)
		if stood and A.ground(k.pos) < 0: var c := Vector3(e.pos.x, k.pos.y, e.pos.z); k.pos = c + (k.pos - c).limit_length(2.6)
	if e.phase == "off": e.sink = e.get("sink", 0.0) + dt * 2.6
	var held: bool = e.phase in ["dip", "go", "dock"]; var y: float = -float(e.get("sink", 0.0)) - (sin(e.dip * PI) * .22 if held else .10 - sin(e.t * 1.7) * .10); var b := Basis.looking_at(e.face, Vector3.UP) * Basis(Vector3.BACK, 0.0 if held else e.bank); e.body.global_transform = Transform3D(b, e.pos + Vector3(0, y - .03, 0))

## Whoever stands on it, or is in the air on the way to it, moves with it.
func _carry(e: Dictionary, d: Vector3) -> void:
	var k = A.kit; var here: bool = _over(e, k.pos); var going: bool = k.state in [k.DASH, k.LEAP, k.SLAM] and A.ground(k.to) == e.idx
	if A.ground(k.last_safe) == e.idx: k.last_safe += d
	if going:
		k.to += d; if here: k.pos += d; k.from += d
	elif here and k.state != k.LEAP:
		k.pos += d; k.from += d; if k.state in [k.DASH, k.SLAM]: k.to += d
	if (here or going) and e.phase == "go": A.focus += d
	var o = A.echo; if o.on and _over(e, o.pos): o.pos += d; o._last += d

## Standing right on the rim counts as on it. Rounding must never leave somebody behind in the sky.
func _over(e: Dictionary, p: Vector3) -> bool: var g: int = A.ground(p); return g == e.idx or g < 0 and Vector2(p.x - e.pos.x, p.z - e.pos.z).length() < 3.1

func _ride_ray(_dt: float) -> void:
	var k = A.kit; var e := on
	if e.phase == "dip":
		if t > .22 and k.state == k.FREE and A.ground(k.pos) != e.idx: e.phase = "wait"; e.t = 0.0; e.c = e.from + e.dir * 7.6; on = {}; return   # changed your mind
		if t < .5: return
		if k.state == k.LEAP: return
		e.phase = "go"; e.speed = 1.5; _close(); _board_isle(e); k.last_safe = Vector3(e.pos.x, 0, e.pos.z); A.sfx.play("ray", 1.0, .8); A.sfx.play("leap", .8, .7); _string_gems(e, 14); A.echo.appear(k.pos - side * .9); A.echo.left = 99
	if e.phase in ["go", "dock"]:
		A.echo.left = 9
		if fmod(t, 1.5) < _dt: A.sfx.play("swing", .35, .45)
		if A.ground(k.pos) >= 0 and A.ground(k.pos) < e.idx and k.state in [k.FREE, k.DASH, k.SLAM] and k.pos.y < .5:
			e.phase = "off"; e.turn = (side * (1.0 if e.dir.x > 0 else -1.0) - e.dir * 1.6).normalized(); e.speed = 2.0; e.sink = 0.0; e.gone = -3.0; A.echo.left = .4; A.set_island(e.idx, PackedVector2Array()); A.outline.erase(e.line); A.sfx.play("ray", .7, 1.2); _done()

# --- the end of a ride

func _done() -> void:
	var e := on; if A.echo.riding: A.echo.riding = false; A.echo.high = 0; A.echo.left = .5; A.echo.age = 1
	for g in grips: g.visible = false
	for g in gems: g[0].queue_free()
	gems.clear(); if A.kit.state == A.kit.RIDE: A.kit.state = A.kit.FREE
	A.kit.st = 0; A.kit.since_dash = 9; A.kit.safe = maxf(A.kit.safe, .8); A.kit.last_safe = A.back_on(Vector3(A.kit.pos.x, 0, A.kit.pos.z)); if not e.has("gone"): e.gone = 0.0
	leaving.append(e); list.clear(); on = {}; gone = 1.6; A.did("ride"); A.arrive(e.group, e.get("node", -1))

## What is no longer needed sinks away.
func _leave(dt: float) -> void:
	for i in range(leaving.size() - 1, -1, -1):
		var e: Dictionary = leaving[i]; e.gone += dt; if e.kind == "ray": e.t += dt; if not e.phase == "off": e.phase = "off"; e.turn = e.dir; e.speed = 4.0
		if e.kind == "ray": _swim(e, dt)
		if e.gone > 1.2:
			for n in e.nodes: n.queue_free()
			leaving.remove_at(i)

## Three thin bright lines behind each of them, like in the mockup.
func _tail(i: int, p: Vector3) -> void: tails[i][1].append([p, 0.0])

func breathe(dt: float) -> void:
	for e in list + leaving:
		var k: float = clampf(e.t / .35, 0, 1) if not e.has("gone") or e.kind == "ray" else 1.0 - clampf((e.gone - .2) / .5, 0, 1); var s := maxf(.001, k * (1.0 + .35 * sin(k * PI)))
		if e.kind != "ray": for n: MeshInstance3D in e.nodes: if n.mesh is QuadMesh or n.mesh == meshes.pad: n.scale = Vector3(s, s, s)
		for n: MeshInstance3D in e.nodes: if n.material_override and (n.material_override as ShaderMaterial).shader == SIGN: n.material_override.set_shader_parameter("grow", clampf((e.t - .1) / .7, 0, 1) if not e.has("gone") else 1.0 - clampf((e.gone - .2) / .5, 0, 1))
	var z: Vector3 = A.cam.global_basis.z
	for q: Array in tails:
		var pts: Array = q[1]; for p: Array in pts: p[1] += dt
		while pts.size() and pts[0][1] > .5: pts.pop_front()
		var m: ImmediateMesh = q[0].mesh; m.clear_surfaces(); if pts.size() < 3: continue
		for s: float in [-1.0, 0.0, 1.0]:
			m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for j in pts.size():
				var d: Vector3 = (pts[mini(j + 1, pts.size() - 1)][0] - pts[maxi(j - 1, 0)][0]); var x := d.cross(z).normalized(); var k: float = 1.0 - pts[j][1] / (.5 if s == 0 else .36); k = maxf(k, 0) * minf(1, (pts.size() - 1 - j) * .34 + .1); var w := (.10 if s == 0 else .055) * k; var c: Vector3 = pts[j][0] + x * s * .30
				m.surface_set_color((q[2] as Color).lerp(Color.WHITE, .55 if s == 0 else .2)); m.surface_add_vertex(c + x * w); m.surface_set_color((q[2] as Color).lerp(Color.WHITE, .55 if s == 0 else .2)); m.surface_add_vertex(c - x * w)
			m.surface_end()
