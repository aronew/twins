extends Node3D
## Everything that flashes, flies and fades. Shapes are quads with one shader; bits and gems are batched.

const SH := preload("res://fx.gdshader")
const CYAN := Color(.12, .86, 1.0); const GOLD := Color(1.0, .74, .16); const CORAL := Color(1.0, .42, .30); const WHITE := Color(1, 1, 1); const PINK := Color(1.0, .07, .33); const VIOLET := Color(.62, .42, 1.0)
var live: Array = []        # [node, material, age, life, follow, grow_from, grow_to]
var bits: Array = []        # [pos, vel, colour, age, life, size, spin, floor]
var gems: Array = []        # [pos, vel, age]
var cam: Camera3D
var got := 0
var _bit := MultiMeshInstance3D.new(); var _gem := MultiMeshInstance3D.new(); var _quad := QuadMesh.new(); var _flat := PlaneMesh.new()
signal gem_got

func _ready() -> void:
	_flat.size = Vector2(2, 2); _quad.size = Vector2(2, 2)
	for q: Array in [[_bit, 700, BoxMesh.new()], [_gem, 160, PrismMesh.new()]]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = q[2]; mm.instance_count = q[1]; mm.visible_instance_count = 0
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true
		var n: MultiMeshInstance3D = q[0]; n.multimesh = mm; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-90, -30, -90), Vector3(180, 80, 180)); add_child(n)

func _shape(mode: int, xf: Transform3D, life: float, c: Color, flat := true) -> Array:
	var n := MeshInstance3D.new(); n.mesh = _flat if flat else _quad; var m := ShaderMaterial.new(); m.shader = SH
	m.set_shader_parameter("mode", mode); m.set_shader_parameter("tint", c); m.set_shader_parameter("seed", randf() * 6.0); m.render_priority = 2
	n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.global_transform = xf
	var a := [n, m, 0.0, life, null]; live.append(a); return a

## A sword arc around p, facing dir. tilt lifts one side so it reads from this camera.
func arc(p: Vector3, dir: Vector3, reach: float, wide: float, side: float, c := CYAN, tilt := .35, life := .20) -> void:
	var b := Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.BACK, tilt * side)
	var a := _shape(0, Transform3D(b.scaled_local(Vector3.ONE * reach), p), life, c); a[1].set_shader_parameter("arc", wide); a[1].set_shader_parameter("side", side)

func line(a: Vector3, b: Vector3, w: float, c := CYAN, life := .24, mode := 1) -> void:
	var d := b - a; if d.length() < .05: return
	var x := d.normalized(); var y := x.cross(cam.global_basis.z).normalized() if cam else Vector3.UP
	_shape(mode, Transform3D(Basis(x * d.length() * .5, y * w * .5, x.cross(y)), (a + b) * .5), life, c, false)

func ring(p: Vector3, r: float, c := WHITE, life := .38) -> void: _shape(2, Transform3D(Basis().scaled(Vector3(r, 1, r)), Vector3(p.x, maxf(p.y, 0) + .06, p.z)), life, c)
func star(p: Vector3, r: float, c := CYAN, life := .13) -> void:
	_shape(3, Transform3D((cam.global_basis if cam else Basis()).scaled(Vector3.ONE * r), p + (cam.global_basis.z * .8 if cam else Vector3.ZERO)), life, c, false)
func warn_circle(p: Vector3, r: float, life: float) -> Array: return _shape(4, Transform3D(Basis().scaled(Vector3(r, 1, r)), p + Vector3(0, .05, 0)), life, PINK)
func warn_lane(p: Vector3, dir: Vector3, l: float, w: float, life: float) -> Array: return _shape(5, Transform3D(Basis.looking_at(dir, Vector3.UP).scaled_local(Vector3(w * .5, 1, l * .5)), p + dir * l * .5 + Vector3(0, .05, 0)), life, PINK)
func drop(a: Array) -> void:
	if a.size() and is_instance_valid(a[0]): a[2] = a[3]

func burst(p: Vector3, n: int, c: Color, speed := 7.0, dir := Vector3.ZERO, size := .13, up := 4.0) -> void:
	for i in n:
		if bits.size() > 690: return
		var a := randf() * TAU; var v := Vector3(cos(a), 0, sin(a)) * randf_range(.3, 1.0) * speed + dir * speed * randf_range(.4, 1.2); v.y = randf_range(.3, 1.0) * up
		bits.append([p, v, c, 0.0, randf_range(.25, .55), size * randf_range(.6, 1.4), Vector3(randf(), randf(), randf()).normalized(), true])

func puff(p: Vector3, n: int, c := Color(.93, .90, .97), speed := 3.0) -> void:
	for i in n:
		if bits.size() > 690: return
		var a := randf() * TAU; bits.append([p + Vector3(0, .1, 0), Vector3(cos(a), .25, sin(a)) * speed * randf_range(.5, 1.0), c, 0.0, randf_range(.25, .45), randf_range(.2, .36), Vector3.UP, false])

func pay(p: Vector3, n: int) -> void:
	for i in n:
		if gems.size() < 158: var a := randf() * TAU; gems.append([p + Vector3(0, .6, 0), Vector3(cos(a) * randf_range(2, 5), randf_range(4, 7), sin(a) * randf_range(2, 5)), 0.0])

func step(dt: float, home: Vector3) -> void:
	var i := live.size() - 1
	while i >= 0:
		var a: Array = live[i]; a[2] += dt
		if a[2] >= a[3]: a[0].queue_free(); live.remove_at(i)
		else: a[1].set_shader_parameter("t", a[2] / a[3])
		i -= 1
	i = bits.size() - 1
	while i >= 0:
		var b: Array = bits[i]; b[3] += dt
		if b[3] >= b[4]: bits[i] = bits[-1]; bits.pop_back()
		else:
			if b[7]: b[1].y -= 20 * dt
			else: b[1] *= maxf(0, 1 - 5 * dt)
			b[0] += b[1] * dt
			if b[7] and b[0].y < .06 and b[0].y > -.4 and b[1].y < 0: b[0].y = .06; b[1] = Vector3(b[1].x * .5, -b[1].y * .35, b[1].z * .5)
		i -= 1
	var mm := _bit.multimesh; mm.visible_instance_count = bits.size()
	for k in bits.size():
		var b: Array = bits[k]; var left: float = 1.0 - b[3] / b[4]; mm.set_instance_transform(k, Transform3D(Basis(b[6], b[3] * 14.0).scaled(Vector3.ONE * b[5] * left), b[0])); mm.set_instance_color(k, b[2])
	i = gems.size() - 1
	while i >= 0:
		var g: Array = gems[i]; g[2] += dt
		if g[2] < .45: g[1].y -= 16 * dt
		else: g[1] = g[1].lerp((home + Vector3(0, .8, 0) - g[0]).normalized() * (8 + (g[2] - .45) * 34), minf(1, dt * 12))
		g[0] += g[1] * dt
		if g[2] < .45: g[0].y = maxf(g[0].y, .2)
		if g[2] > .45 and g[0].distance_to(home + Vector3(0, .8, 0)) < .6 or g[2] > 3: gems.remove_at(i); got += 1; gem_got.emit()
		i -= 1
	mm = _gem.multimesh; mm.visible_instance_count = gems.size()
	for k in gems.size(): mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, gems[k][2] * 7).scaled(Vector3(.24, .34, .16)), gems[k][0])); mm.set_instance_color(k, GOLD)

func clear() -> void:
	for a: Array in live: a[0].queue_free()
	live.clear(); bits.clear(); gems.clear()
