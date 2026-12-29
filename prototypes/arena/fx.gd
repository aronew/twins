extends Node3D
## Everything that flashes, flies and fades: sword arcs, cuts, sparks, dust, light, afterimages, and enemies coming apart.

const SH := preload("res://fx.gdshader"); const SLASH := preload("res://slash.gdshader"); const GHOST := preload("res://ghost.gdshader"); const BIT := preload("res://bit.gdshader"); const BLOOD := preload("res://blood.gdshader")
const Hero := preload("res://hero.gd"); const Rig := preload("res://rig.gd")
const CYAN := Color(.16, .78, 1.0); const GOLD := Color(1.0, .74, .24); const CORAL := Color(1.0, .30, .22); const WHITE := Color(.86, .95, 1); const PINK := Color(1.0, .07, .33); const VIOLET := Color(.55, .40, 1.0)
var live: Array = []        # [node, material, age, life]
var bits: Array = []        # [pos, vel, colour, age, life, width, kind, seed]   kind: 0 spark, 1 dust, 1.5 ember, 2 chip, 3 blood
var gems: Array = []        # [pos, vel, age]
var ghosts: Array = []      # [node, material, age, life]
var wrecks: Array = []      # [pieces, age, life]   piece: [node, materials, turn axis, turn speed, vel, plane normal]
var lamps: Array = []       # [light, left, life, strength]
var cam: Camera3D; var got := 0; var grain: ImageTexture; var isles: Array = []   # [middle, half width, half depth, turn]
var _spark := MultiMeshInstance3D.new(); var _chip := MultiMeshInstance3D.new(); var _quad := QuadMesh.new(); var _flat := PlaneMesh.new(); var _strip := PlaneMesh.new()
signal gem_got(kind: int)   # 0 a gem, 1 Light, 2 a heart, 3 a flask filled again
var gore := 1.0; var stains := MultiMeshInstance3D.new(); var _stain_mat: ShaderMaterial; var _next := 0; var now := 0.0; var soon: Array = []   # soon: [time left, what to do]

func _ready() -> void:
	var n := FastNoiseLite.new(); n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.frequency = .035; n.fractal_octaves = 4; var im := n.get_seamless_image(128, 128); im.generate_mipmaps(); grain = ImageTexture.create_from_image(im)
	_flat.size = Vector2(2, 2); _quad.size = Vector2(2, 2); _strip.size = Vector2(2, 2); _strip.subdivide_width = 47; _strip.custom_aabb = AABB(Vector3(-9, -1, -9), Vector3(18, 2, 18))
	for q: Array in [[_spark, 900, _quad], [_chip, 260, Rig.spike(.5, 1.0, 3)]]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = q[2]; mm.instance_count = q[1]; mm.visible_instance_count = 0
		var node: MultiMeshInstance3D = q[0]; node.multimesh = mm; node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.custom_aabb = AABB(Vector3(-900, -60, -900), Vector3(1800, 160, 1800)); add_child(node)
		if node == _spark: var m := ShaderMaterial.new(); m.shader = BIT; m.render_priority = 3; node.material_override = m
		else: var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; node.material_override = m
	var sm := MultiMesh.new(); sm.transform_format = MultiMesh.TRANSFORM_3D; sm.use_custom_data = true; sm.mesh = _flat; sm.instance_count = 150; _stain_mat = ShaderMaterial.new(); _stain_mat.shader = BLOOD; _stain_mat.set_shader_parameter("mode", 1); _stain_mat.set_shader_parameter("grain", grain); _stain_mat.render_priority = -1
	stains.multimesh = sm; stains.material_override = _stain_mat; stains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; stains.custom_aabb = AABB(Vector3(-900, -60, -900), Vector3(1800, 160, 1800)); add_child(stains); _dry()
	for i in 6: var l := OmniLight3D.new(); l.omni_range = 7; l.light_energy = 0; l.visible = false; l.omni_attenuation = 1.4; add_child(l); lamps.append([l, 0.0, 1.0, 0.0])
	for i in 9:
		var root := Node3D.new(); root.visible = false; add_child(root); var m := ShaderMaterial.new(); m.shader = GHOST; m.render_priority = 1
		for k in 56: var g := MeshInstance3D.new(); g.material_override = m; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(g)
		ghosts.append([root, m, 9.0, 1.0])

func _shape(mode: int, xf: Transform3D, life: float, c: Color, flat := true, power := 1.0) -> Array:
	var n := MeshInstance3D.new(); n.mesh = _flat if flat else _quad; var m := ShaderMaterial.new(); m.shader = SH
	m.set_shader_parameter("mode", mode); m.set_shader_parameter("tint", c); m.set_shader_parameter("seed", randf() * 6.0); m.set_shader_parameter("grain", grain); m.set_shader_parameter("power", power); m.render_priority = 2
	n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.global_transform = xf
	var a := [n, m, 0.0, life]; live.append(a); return a

## The light of a sword swing. It uses the hero's own swing, so blade and light always agree.
func slash(p: Vector3, dir: Vector3, swing: String, reach: float, c := CYAN, life := .26, power := 1.0) -> void:
	var q: Array = Hero.SWINGS[swing]; var n := MeshInstance3D.new(); n.mesh = _strip; var m := ShaderMaterial.new(); m.shader = SLASH; m.render_priority = 2
	for k: Array in [["a0", q[1]], ["a1", q[2]], ["inner", reach * .16], ["outer", reach], ["tint", c], ["seed", randf()], ["power", power], ["grain", grain]]: m.set_shader_parameter(k[0], k[1])
	n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP) * Hero.plane(swing, dir), p + Vector3(0, q[3], 0)); live.append([n, m, 0.0, life])

func line(a: Vector3, b: Vector3, w: float, c := CYAN, life := .24, mode := 1, power := 1.0) -> void:
	var d := b - a; if d.length() < .05: return
	var x := d.normalized(); var y := x.cross(cam.global_basis.z).normalized() if cam else Vector3.UP
	_shape(mode, Transform3D(Basis(x * d.length() * .5, y * w * .5, x.cross(y)), (a + b) * .5), life, c, false, power)

## A thin cut across something, along the way the blade went. Reads as contact.
func slit(p: Vector3, along: Vector3, size: float, c := CYAN, life := .16) -> void:
	var d := along.normalized() * size; var o := cam.global_basis.z * 1.2 if cam else Vector3.ZERO; line(p - d + o, p + d + o, .34 * sqrt(size), c, life, 1, 1.3)

## Do something a moment from now. A cut enemy bursts after it has come apart, not before.
func later(t: float, what: Callable) -> void: soon.append([t, what])

func _isle_at(p: Vector3, room := 0.0) -> Array:
	for q: Array in isles:
		var o := (Vector2(p.x, p.z) - (q[0] as Vector2)) / Vector2(q[1] - room, q[2] - room); var a: float = wrapf(atan2(o.y, o.x) - q[3] * .3, -PI / 8, PI / 8)
		if o.length() * cos(a) < .915: return q
	return []

func _dry() -> void: for i in 150: stains.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))

## A stain on the floor. It fades after a while, and never hangs over an edge.
func stain(p: Vector3, size: float) -> void:
	if gore <= 0: return
	while size > .15 and _isle_at(p, size).is_empty(): size *= .6
	if size <= .15: return
	_next = (_next + 1) % 150; stains.multimesh.set_instance_transform(_next, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(size, 1, size)), Vector3(p.x, .03, p.z))); stains.multimesh.set_instance_custom_data(_next, Color(randf(), now, randf_range(6, 9), 0))

## Drops thrown along d. Without one they go everywhere. Some of them stain where they land.
func bleed(p: Vector3, n: float, d := Vector3.ZERO, speed := 9.0, w := .07) -> void:
	for i in roundi(n * gore):
		if bits.size() > 860: return
		var v := Vector3(randf() - .5, 0, randf() - .5).normalized() * randf_range(.25, .9) if d == Vector3.ZERO else d.normalized().rotated(Vector3.UP, randfn(0, .28)) * randf_range(.3, 1.2); v = v * speed + Vector3(0, randf_range(1.5, 5.5), 0); bits.append([p, v, Color(.62, .012, .045).lerp(Color(.30, .006, .03), randf()), 0.0, 1.2, w * randf_range(.5, 1.5), 3, randf()])

## One long splash that follows the blade.
func gush(p: Vector3, along: Vector3, size: float, life := .34) -> void:
	if gore <= 0 or not cam: return
	var z := cam.global_basis.z; var x := (along - z * along.dot(z)); if x.length() < .05: return
	x = x.normalized(); var y := z.cross(x); var n := MeshInstance3D.new(); n.mesh = _quad; var m := ShaderMaterial.new(); m.shader = BLOOD; m.set_shader_parameter("seed", randf()); m.set_shader_parameter("grain", grain); m.render_priority = 1; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n); n.global_transform = Transform3D(Basis(x * size, y * size, z), p + x * size + z * .6); live.append([n, m, 0.0, life])

## What is under a mark: an island, or a small stone on the way. A mark ends where that ends.
var under := Callable()
func _slab(p: Vector3) -> Array:
	var q := _isle_at(p, -1.0); return q if q.size() or not under.is_valid() else under.call(p)
func _keep(m: ShaderMaterial, q: Array) -> void: if q.size(): m.set_shader_parameter("isle", Vector4(q[0].x, q[0].y, q[1], q[2])); m.set_shader_parameter("turn", q[3] * .3)

## The mark a heavy cut leaves in the stone: white hot, then black.
func scar(a: Vector3, b: Vector3, w: float, c := GOLD, life := 2.2) -> void:
	var q := _slab((a + b) * .5); if q.is_empty(): q = _slab(a)
	if q.is_empty(): q = _slab(b)
	if q.is_empty(): return   # nothing down there to cut
	var d := b - a; d.y = 0; if d.length() < .2: return
	var s := _shape(10, Transform3D(Basis.looking_at(d.normalized(), Vector3.UP) * Basis(Vector3.UP, PI * .5) * Basis().scaled(Vector3(d.length() * .5, 1, w)), Vector3((a.x + b.x) * .5, .05, (a.z + b.z) * .5)), life, c)
	_keep(s[1], q)

func ring(p: Vector3, r: float, c := WHITE, life := .34) -> void: _shape(2, Transform3D(Basis().scaled(Vector3(r, 1, r)), Vector3(p.x, maxf(p.y, 0) + .07, p.z)), life, c)
func cracks(p: Vector3, r: float, c := GOLD, life := 1.5) -> void:
	var a := _shape(8, Transform3D(Basis().scaled(Vector3(r, 1, r)), Vector3(p.x, .045, p.z)), life, c)
	_keep(a[1], _slab(p))
func star(p: Vector3, r: float, c := CYAN, life := .13) -> void:
	_shape(3, Transform3D((cam.global_basis if cam else Basis()).scaled(Vector3.ONE * r * 1.35), p + (cam.global_basis.z * 1.0 if cam else Vector3.ZERO)), life, c, false)
func warn_circle(p: Vector3, r: float, life: float) -> Array: return _shape(4, Transform3D(Basis().scaled(Vector3(r, 1, r)), p + Vector3(0, .05, 0)), life, PINK)
func warn_lane(p: Vector3, dir: Vector3, l: float, w: float, life: float) -> Array: return _shape(5, Transform3D(Basis.looking_at(dir, Vector3.UP).scaled_local(Vector3(w * .5, 1, l * .5)), p + dir * l * .5 + Vector3(0, .05, 0)), life, PINK)
func drop(a: Array) -> void:
	if a.size() and is_instance_valid(a[0]): a[2] = a[3]

func light(p: Vector3, c := CYAN, strength := 3.0, life := .12, reach := 7.0) -> void:
	var best: Array = lamps[0]
	for l: Array in lamps: if l[1] < best[1]: best = l
	best[1] = life; best[2] = life; best[3] = strength; var o: OmniLight3D = best[0]; o.position = p + Vector3(0, .9, 0); o.light_color = c; o.omni_range = reach; o.visible = true; o.light_energy = strength

## Sparks thrown from p. With a direction they fan out along it, without one they go everywhere.
func burst(p: Vector3, n: int, c: Color, speed := 9.0, dir := Vector3.ZERO, width := .07, up := 4.0) -> void:
	for i in n:
		if bits.size() > 880: return
		var v: Vector3
		if dir == Vector3.ZERO: var a := randf() * TAU; v = Vector3(cos(a), randf_range(.1, .9) * up / maxf(speed, 1) * 1.6, sin(a)) * speed * randf_range(.35, 1.0)
		else: v = (dir.normalized().rotated(Vector3.UP, randf_range(-.55, .55)) + Vector3(0, randf_range(-.1, .6) * up / 6.0, 0)) * speed * randf_range(.4, 1.5)
		bits.append([p, v, c, 0.0, randf_range(.12, .34), width * randf_range(.6, 1.3), 0, randf()])

func puff(p: Vector3, n: int, c := Color(.60, .68, .88), speed := 3.0) -> void:
	for i in n:
		if bits.size() > 880: return
		var a := randf() * TAU; bits.append([p + Vector3(0, .15, 0), Vector3(cos(a), .18, sin(a)) * speed * randf_range(.5, 1.1), c, 0.0, randf_range(.35, .70), randf_range(.35, .70), 1, randf()])

func chips(p: Vector3, n: int, c: Color, speed := 7.0, dir := Vector3.ZERO, size := .16) -> void:
	for i in n:
		if bits.size() > 880: return
		var a := randf() * TAU; var v := Vector3(cos(a), 0, sin(a)) * randf_range(.3, 1.0) * speed + dir * speed * randf_range(.3, 1.1); v.y = randf_range(2, 7); bits.append([p, v, c.darkened(randf() * .4), 0.0, randf_range(.4, .8), size * randf_range(.6, 1.4), 2, randf()])

## Torn paper: cream, dark blue, green and a little red.
func scraps(p: Vector3, n: int, speed := 6.0, dir := Vector3.ZERO) -> void:
	for i in n: chips(p, 1, [Color(.96, .88, .68), Color(.96, .88, .68), Color(.14, .30, .72), Color(.24, .74, .70), Color(.86, .24, .30)][i % 5], speed, dir, .15)

func pay(p: Vector3, n: int, kind := 0) -> void:
	for i in n:
		if gems.size() < 158: var a := randf() * TAU; gems.append([p + Vector3(0, .7, 0), Vector3(cos(a), randf_range(.2, .9), sin(a)) * randf_range(4, 9), randf() * -.08 * (1.0 if n < 20 else 4.0), kind])
		elif kind > 0: for g: Array in gems: if g[3] == 0: g[3] = kind; break   # no room: a gem gives way, so Light is never lost

## An afterimage of a body, exactly as it stands.
func ghost(rig: Node3D, c := CYAN, life := .22) -> void:
	var g: Array = ghosts[0]
	for q: Array in ghosts: if q[2] / q[3] > g[2] / g[3]: g = q
	var k := 0; var kids: Array = g[0].get_children()
	for p: MeshInstance3D in rig.parts:
		if k >= kids.size(): break
		if p.is_visible_in_tree() and p.skin == null: var n: MeshInstance3D = kids[k]; n.mesh = p.mesh; n.global_transform = p.global_transform; n.visible = true; k += 1
	for i in range(k, kids.size()): kids[i].visible = false
	_still(g, rig)
	g[0].visible = true; g[1].set_shader_parameter("tint", c); g[1].set_shader_parameter("k", 1.0); g[2] = 0.0; g[3] = life

## The body itself has bones: each afterimage keeps a set of its own, which stays as it was.
func _still(g: Array, rig: Node3D) -> void:
	var has: bool = "bones" in rig and rig.bones != null
	if g.size() < 5:
		if not has: return
		var b := Skeleton3D.new(); for i in rig.bones.get_bone_count(): b.add_bone(rig.bones.get_bone_name(i)); b.set_bone_rest(i, rig.bones.get_bone_rest(i))
		var n := MeshInstance3D.new(); n.mesh = rig.skin.mesh; n.skin = rig.skin.skin; n.material_override = g[1]; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = rig.skin.custom_aabb; b.add_child(n); add_child(b); n.skeleton = NodePath(".."); g.append(b)
	g[4].visible = has
	if has: g[4].global_transform = rig.bones.global_transform; for i in rig.bones.get_bone_count(): g[4].set_bone_pose(i, rig.bones.get_bone_pose(i))

## The enemy comes apart. With a cut direction it falls in two along the blade; without one it is blown away whole.
func wreck(rig: Node3D, dir: Vector3, cut := Vector3.ZERO, hot := CYAN) -> void:
	var pieces: Array = []; var at: Vector3 = rig.global_position + Vector3(0, rig.size_ * .85, 0)
	for s: float in [1.0, -1.0] if cut != Vector3.ZERO else [1.0]:
		var root := Node3D.new(); add_child(root); root.global_position = at; var copy := {}
		for m: ShaderMaterial in rig.mats.values():
			var c: ShaderMaterial = m.duplicate(); c.set_shader_parameter("flash", 0.0); c.set_shader_parameter("pulse", Color.BLACK); c.set_shader_parameter("burn_color", hot); c.next_pass = null; c.set_shader_parameter("sliced", 1.0 if cut != Vector3.ZERO else 0.0); copy[m] = c
		for p: MeshInstance3D in rig.parts:
			if not p.is_visible_in_tree(): continue
			var n := MeshInstance3D.new(); n.mesh = p.mesh; n.material_override = copy[p.material_override]; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(n); n.global_transform = p.global_transform
		var v := dir * randf_range(2.0, 3.5) + cut * s * 2.6 + Vector3(0, 2.4 + s * 1.2, 0) if cut != Vector3.ZERO else dir * 7.0 + Vector3(0, 4.0, 0)
		pieces.append([root, copy.values(), (dir.cross(Vector3.UP) * -1.0 + cut * .4 * s).normalized(), (2.6 if cut != Vector3.ZERO else 7.0) * (1.0 if s > 0 else .5), v, cut * s])
	wrecks.append([pieces, 0.0, .62 if cut != Vector3.ZERO else .42]); _planes(wrecks[-1])

func _planes(w: Array) -> void:
	for q: Array in w[0]:
		if q[5] == Vector3.ZERO: continue
		var root: Node3D = q[0]; var n: Vector3 = root.basis * q[5]; var pl := Vector4(n.x, n.y, n.z, n.dot(root.global_position) + .012)
		for m: ShaderMaterial in q[1]: m.set_shader_parameter("slice", pl)

func step(dt: float, home: Vector3) -> void:
	now += dt; _stain_mat.set_shader_parameter("now", now); var due: Array = []
	for q: Array in soon: q[0] -= dt; if q[0] <= 0: due.append(q)
	for q: Array in due: soon.erase(q); (q[1] as Callable).call()
	var i := live.size() - 1
	while i >= 0:
		var a: Array = live[i]; a[2] += dt
		if a[2] >= a[3]: a[0].queue_free(); live.remove_at(i)
		else: a[1].set_shader_parameter("t", a[2] / a[3])
		i -= 1
	for g: Array in ghosts:
		if g[2] < g[3]: g[2] += dt; g[1].set_shader_parameter("k", 1.0 - g[2] / g[3]); if g[2] >= g[3]: g[0].visible = false; if g.size() > 4: g[4].visible = false
	for l: Array in lamps:
		if l[1] > 0: l[1] -= dt; l[0].light_energy = l[3] * maxf(0, l[1] / l[2]); if l[1] <= 0: l[0].visible = false
	i = wrecks.size() - 1
	while i >= 0:
		var w: Array = wrecks[i]; w[1] += dt; var k: float = w[1] / w[2]
		if k >= 1: for q: Array in w[0]: q[0].queue_free(); 
		if k >= 1: wrecks.remove_at(i); i -= 1; continue
		for q: Array in w[0]:
			var root: Node3D = q[0]; q[4].y -= 15 * dt; q[4] *= 1.0 - 1.6 * dt; root.global_position += q[4] * dt; root.rotate(q[2], q[3] * dt)
			for m: ShaderMaterial in q[1]: m.set_shader_parameter("burn", smoothstep(.30, 1.0, k))
		_planes(w); i -= 1
	i = bits.size() - 1
	while i >= 0:
		var b: Array = bits[i]; b[3] += dt
		if b[3] >= b[4]: bits[i] = bits[-1]; bits.pop_back()
		else:
			if b[6] == 0: b[1] *= maxf(0, 1 - 5.5 * dt); b[1].y -= 12 * dt
			elif b[6] == 1: b[1] *= maxf(0, 1 - 4.5 * dt)
			elif b[6] == 1.5: b[1] += Vector3(sin(b[3] * 9 + b[7] * 20) * 9, 1, 0) * dt   # an ember rides the heat
			else: b[1].y -= 24 * dt
			b[0] += b[1] * dt
			if b[6] == 3 and b[0].y < .05 and b[1].y < 0 and b[0].y > -.5:
				if randf() < .32 and not _isle_at(b[0]).is_empty(): stain(b[0], b[5] * randf_range(3.0, 6.0))
				b[3] = 9.0
			if (b[6] == 0 or b[6] == 2) and b[0].y < .05 and b[0].y > -.4 and b[1].y < 0: b[0].y = .05; b[1] = Vector3(b[1].x * .6, -b[1].y * .35, b[1].z * .6)
		i -= 1
	_draw_bits(); i = gems.size() - 1
	while i >= 0:
		var g: Array = gems[i]; g[2] += dt; var to: Vector3 = home + Vector3(0, .9, 0) - g[0]
		if g[2] < .22: g[1] *= maxf(0, 1 - 7 * dt)
		else: g[1] = g[1].lerp(to.normalized() * (10 + (g[2] - .22) * 60), minf(1, dt * 11))
		g[0] += g[1] * dt
		if g[2] > .22 and to.length() < .7 or g[2] > 2.5: gems.remove_at(i); got += 1; gem_got.emit(g[3])
		i -= 1

func _draw_bits() -> void:
	var z := cam.global_basis.z if cam else Vector3.BACK; var b0 := cam.global_basis if cam else Basis(); var n := 0; var c := 0; var mm := _spark.multimesh; var cm := _chip.multimesh
	for b: Array in bits:
		var left: float = 1.0 - b[3] / b[4]
		if b[6] == 2:
			if c < 260: cm.set_instance_transform(c, Transform3D(Basis(Vector3(b[7], 1, 1 - b[7]).normalized(), b[3] * 16.0 + b[7] * 9).scaled(Vector3.ONE * b[5] * minf(1, left * 2.5)), b[0])); cm.set_instance_color(c, b[2]); c += 1
			continue
		if n >= 890: continue
		if b[6] == 3: _streak(mm, n, b[0], b[1], b[5], clampf(b[1].length() * .017, b[5] * 1.15, .26), z); mm.set_instance_color(n, b[2]); mm.set_instance_custom_data(n, Color(2, 1, 0, 0)); n += 1; continue
		if b[6] == 0 or b[6] == 1.5: _streak(mm, n, b[0], b[1], b[5] * left, clampf(b[1].length() * .035, .10, .9), z)
		else: mm.set_instance_transform(n, Transform3D(b0.scaled_local(Vector3.ONE * b[5] * (1.7 - left * .9) * .46), b[0] + Vector3(0, b[5] * .3, 0) + z * b[5] * .3))
		mm.set_instance_color(n, b[2]); mm.set_instance_custom_data(n, Color(1.0 if b[6] == 1 else 0.0, minf(1, left * 1.6), b[7], b[7] * 3.7)); n += 1
	for g: Array in gems:
		if n >= 890: break
		var w: float = [.085, .12, .15, .15][g[3]]; _streak(mm, n, g[0], g[1], w, clampf(g[1].length() * .022, w * 1.2, .6), z); mm.set_instance_color(n, [GOLD, Color(.70, 1.0, 1.0), Color(.30, .95, .62), Color(.30, .95, .62)][g[3]]); mm.set_instance_custom_data(n, Color(0, 1, 0, 0)); n += 1
	mm.visible_instance_count = n; cm.visible_instance_count = c

func _streak(mm: MultiMesh, n: int, p: Vector3, v: Vector3, w: float, l: float, z: Vector3) -> void:
	var x := v.normalized() if v.length() > .05 else Vector3.RIGHT; var y := x.cross(z); y = y.normalized() if y.length() > .01 else Vector3.UP; mm.set_instance_transform(n, Transform3D(Basis(x * l, y * w, z), p - x * l * .6))

func clear() -> void:
	for a: Array in live: a[0].queue_free()
	for w: Array in wrecks: for q: Array in w[0]: q[0].queue_free()
	for g: Array in ghosts: g[2] = 9.0; g[0].visible = false; if g.size() > 4: g[4].visible = false
	for l: Array in lamps: l[1] = 0.0; l[0].visible = false
	live.clear(); bits.clear(); gems.clear(); wrecks.clear(); soon.clear(); _dry()
