extends Node3D
## Bodies made of plain shapes. Forward is -Z. "kit" is used for the hero and the twin; the rest are enemies.

const INK := Color(0.11, 0.08, 0.2)
static var _mats := {}
static var _white: StandardMaterial3D; static var _soft: StandardMaterial3D
var parts: Array[MeshInstance3D] = []
var ghost := false
var body: Node3D; var head: Node3D; var arms: Array[Node3D] = []; var legs: Array[Node3D] = []; var guns: Array[Node3D] = []
var blade: Node3D; var plate: Node3D; var tail: Array[Node3D] = []
var _lit := 0; var _walk := 0.0; var _squash := 0.0; var _tail_at: Array[Vector3] = []

static func paint(c: Color) -> StandardMaterial3D:
	if _mats.has(c): return _mats[c]
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; m.roughness = 0.4
	var o := StandardMaterial3D.new(); o.albedo_color = c.lerp(INK, .82); o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; o.cull_mode = BaseMaterial3D.CULL_FRONT; o.grow = true; o.grow_amount = .028
	m.next_pass = o; _mats[c] = m; return m

static func see_through(c: Color) -> StandardMaterial3D:
	var key := Color(c.r, c.g, c.b, .5)
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	_mats[key] = m; return m

func add(to: Node3D, mesh: Mesh, c: Color, at := Vector3.ZERO, turn := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.position = at; m.rotation_degrees = turn; m.scale = size
	m.material_override = see_through(c.lerp(Color(.25, .95, .95), .72) * Color(1, 1, 1, .62)) if ghost else paint(c)
	if ghost: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m); parts.append(m); return m

func joint(to: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new(); n.position = at; to.add_child(n); return n

static func ball(r: float) -> SphereMesh: var m := SphereMesh.new(); m.radius = r; m.height = r * 2; m.radial_segments = 20; m.rings = 10; return m
static func pill(r: float, h: float) -> CapsuleMesh: var m := CapsuleMesh.new(); m.radius = r; m.height = h; m.radial_segments = 14; m.rings = 5; return m
static func box(x: float, y: float, z: float) -> BoxMesh: var m := BoxMesh.new(); m.size = Vector3(x, y, z); return m
static func cone(r: float, h: float, top := 0.0, n := 12) -> CylinderMesh: var m := CylinderMesh.new(); m.bottom_radius = r; m.top_radius = top; m.height = h; m.radial_segments = n; m.rings = 1; return m

func build(kind: String) -> void:
	body = joint(self, Vector3.ZERO)
	match kind:
		"kit": _kit()
		"mite": _mite()
		"beetle": _beetle()
		"shell": _shell()
	if kind == "kit" and not ghost:
		for i in 5:
			var s := MeshInstance3D.new(); s.mesh = box(.20 - i * .02, .15 - i * .018, .07); s.material_override = paint(Color(.95, .27, .28)); s.top_level = true; add_child(s); tail.append(s); _tail_at.append(Vector3.ZERO)

func _kit() -> void:
	var cream := Color(1.0, .89, .68); var teal := Color(.12, .55, .53); var orange := Color(.96, .6, .16); var steel := Color(.36, .43, .58)
	add(body, pill(.27, .74), teal, Vector3(0, .66, 0))
	add(body, box(.46, .46, .26), orange, Vector3(0, .74, .30)); add(body, box(.30, .16, .08), Color(.75, .4, .1), Vector3(0, .66, .46))
	head = joint(body, Vector3(0, 1.12, -.03))
	add(head, ball(.37), cream, Vector3(0, .08, 0), Vector3.ZERO, Vector3(1.06, .94, 1)); add(head, ball(.16), Color(1, .96, .86), Vector3(0, -.02, -.33), Vector3.ZERO, Vector3(1, .75, 1)); add(head, ball(.055), INK, Vector3(0, .05, -.47))
	for s: float in [-1.0, 1.0]:
		add(head, ball(.062), INK, Vector3(.17 * s, .13, -.31), Vector3.ZERO, Vector3(.8, 1.3, .6))
		var ear := joint(head, Vector3(.21 * s, .30, .03)); ear.rotation_degrees = Vector3(8, 0, -17 * s)
		add(ear, cone(.17, .62), cream, Vector3(0, .27, 0), Vector3.ZERO, Vector3(1, 1, .55)); add(ear, cone(.10, .40), Color(.98, .55, .48), Vector3(0, .22, -.06), Vector3.ZERO, Vector3(1, 1, .4)); add(ear, cone(.062, .22), Color(.35, .2, .2), Vector3(0, .50, 0), Vector3.ZERO, Vector3(1, 1, .6))
		var leg := joint(body, Vector3(.13 * s, .38, 0)); add(leg, pill(.09, .36), cream, Vector3(0, -.17, 0)); add(leg, box(.16, .10, .25), Color(.45, .28, .2), Vector3(0, -.33, -.04)); legs.append(leg)
		var arm := joint(body, Vector3(.33 * s, .86, -.02)); add(arm, pill(.075, .36), cream, Vector3(0, -.03, -.14), Vector3(80, 0, 0)); arms.append(arm)
		var gun := joint(arm, Vector3(0, -.02, -.34)); add(gun, box(.13, .17, .44), steel, Vector3(0, .05, -.12)); add(gun, box(.09, .09, .16), Color(.3, .85, .95), Vector3(0, .06, -.40)); add(gun, box(.09, .20, .11), Color(.4, .24, .2), Vector3(0, -.08, .04)); guns.append(gun)
	var scarf := TorusMesh.new(); scarf.inner_radius = .15; scarf.outer_radius = .33; scarf.rings = 16; scarf.ring_segments = 8; add(body, scarf, Color(.95, .27, .28), Vector3(0, .95, 0))
	blade = joint(body, Vector3(0, .78, 0)); var edge := joint(blade, Vector3(.1, 0, -.42))
	add(edge, box(.08, .08, .30), Color(.35, .22, .22)); add(edge, box(.30, .06, .07), Color(1, .8, .3), Vector3(0, 0, -.17)); add(edge, box(.06, .15, 1.05), Color(.86, .98, 1), Vector3(0, 0, -.72)); add(edge, cone(.075, .26, 0, 4), Color(.86, .98, 1), Vector3(0, 0, -1.36), Vector3(-90, 0, 0), Vector3(.55, 1, 1)); blade.visible = false

func _bug(legs_n: int, spread: float, high: float, c: Color) -> void:
	for i in legs_n * 2:
		var s := -1.0 if i % 2 else 1.0; var a := (float(floori(i / 2.0)) / maxf(legs_n - 1, 1) - .5) * 1.5
		var j := joint(body, Vector3(0, high, 0)); j.rotation.y = a * s; add(j, pill(.07 * spread, .62 * spread), c, Vector3(.48 * spread * s, .06, 0), Vector3(0, 0, 62 * s)); add(j, cone(.075 * spread, .5 * spread), c.darkened(.25), Vector3(.76 * spread * s, -.12, 0), Vector3(180, 0, 0)); legs.append(j)

func _mite() -> void:
	var c := Color(.24, .40, .66); _bug(2, .55, .28, Color(.20, .26, .46))
	add(body, ball(.36), c, Vector3(0, .38, 0), Vector3.ZERO, Vector3(1, .85, 1.15)); head = joint(body, Vector3(0, .42, -.3)); add(head, ball(.13), Color(1, .9, .45), Vector3(0, .02, -.04)); add(head, ball(.06), INK, Vector3(0, .02, -.15))
	for s: float in [-1.0, 1.0]: add(head, cone(.05, .24), Color(.95, .85, .8), Vector3(.13 * s, -.12, -.12), Vector3(-110, 0, 0))

func _beetle() -> void:
	_bug(3, .85, .42, Color(.62, .38, .40)); var c := Color(.50, .24, .52)
	add(body, ball(.62), c, Vector3(0, .62, .08), Vector3.ZERO, Vector3(1, .86, 1.12)); add(body, box(.10, .5, 1.2), c.darkened(.45), Vector3(0, .88, .10), Vector3(6, 0, 0)); head = joint(body, Vector3(0, .58, -.56)); add(head, ball(.30), c.darkened(.3)); add(head, ball(.17), Color(1, .87, .35), Vector3(0, .06, -.2)); add(head, ball(.075), INK, Vector3(0, .06, -.35))
	for q: Array in [[-.18, .5, 22.0], [.2, .4, -20.0], [0.0, .62, 0.0]]: add(body, cone(.15, q[1], 0, 6), Color(.72, .62, 1), Vector3(q[0], 1.14 + q[1] * .3, .16), Vector3(12, 0, q[2]))

func _shell() -> void:
	_bug(3, 1.2, .5, Color(.42, .40, .52)); var c := Color(.30, .38, .58)
	add(body, ball(.98), c, Vector3(0, .72, .1), Vector3.ZERO, Vector3(1.05, .82, 1.1)); add(body, ball(.62), Color(1, .72, .38), Vector3(0, .74, .66), Vector3.ZERO, Vector3(1, .8, .75))   # soft back: the weak side
	head = joint(body, Vector3(0, .52, -.86)); add(head, ball(.34), c.darkened(.3)); add(head, ball(.13), Color(1, .87, .35), Vector3(-.14, .1, -.24)); add(head, ball(.13), Color(1, .87, .35), Vector3(.14, .1, -.24))
	plate = joint(body, Vector3(0, .9, -1.12)); add(plate, box(2.1, 1.35, .22), Color(.82, .86, .95)); add(plate, box(.34, 1.05, .3), Color(1, .76, .3)); add(plate, box(1.7, .22, .3), Color(1, .76, .3))
	for s: float in [-1.0, 1.0]: add(plate, box(.5, 1.2, .2), Color(.7, .75, .88), Vector3(1.2 * s, 0, .17), Vector3(0, -38 * s, 0))

## White flash when hit; pink glow while about to attack.
func lit(on: int) -> void:
	if on == _lit: return
	_lit = on
	if not _white:
		_white = StandardMaterial3D.new(); _white.albedo_color = Color.WHITE; _white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_soft = _white.duplicate(); _soft.albedo_color = Color(1, 1, 1, .45); _soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for p in parts: p.material_overlay = _white if on == 2 else _soft if on == 1 else null

func squash(k: float) -> void: _squash = maxf(_squash, k)

func face(dir: Vector3, dt := 1.0, quick := 1000.0) -> void:
	if dir.length_squared() > .0001: rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, dt * quick))

## Legs, bounce, lean and squash. vel is on the floor; cut is -1, or 0 to 1 through a swing; side is which way it swings.
func pose(dt: float, vel: Vector3, stretch := 0.0, cut := -1.0, side := 1.0, spin := 0.0) -> void:
	var sp := vel.length(); _walk += dt * sp * 2.1; _squash = move_toward(_squash, 0, dt * 4.0)
	var step := sin(_walk) * clampf(sp / 5.0, 0, 1)
	for i in legs.size(): legs[i].rotation.x = step * (1.0 if i % 2 else -1.0) * (.95 if arms.size() else .5)
	var q := _squash * .45 - stretch * .3
	body.scale = Vector3(1 + q, 1 - q, 1 + q * .5 + stretch * .55); body.position.y = absf(cos(_walk)) * .10 * clampf(sp / 5.0, 0, 1)
	var here := vel.rotated(Vector3.UP, -rotation.y); body.rotation = Vector3(clampf(here.z * .022, -.3, .3) + spin, 0, clampf(-here.x * .022, -.25, .25))
	if head: head.rotation.x = -body.rotation.x * .5
	if blade:
		blade.visible = cut >= 0
		if cut >= 0:
			var k := 1.0 - pow(1.0 - clampf(cut * 1.6, 0, 1), 3.0); body.rotation.y = side * (1.15 - 2.0 * k); blade.rotation = Vector3(0, side * (1.0 - 2.3 * k), side * .25)
			arms[1].rotation = blade.rotation; arms[0].rotation = Vector3(.6, .3, 0)
		else:
			for a in arms: a.rotation = a.rotation.lerp(Vector3.ZERO, minf(1, dt * 22))
	for g in guns: g.position.z = move_toward(g.position.z, -.34, dt * 2.2); g.rotation.x = move_toward(g.rotation.x, 0, dt * 6)
	if tail.size() and dt > 0:
		var at := body.global_transform * Vector3(0, .98, .30); var back := global_basis.z
		for i in tail.size():
			var want := (at if i == 0 else _tail_at[i - 1]) + back * .10 + Vector3(0, sin(_walk * .9 - i * .9) * .02 * minf(sp, 6) - .02 * i * (1.0 - minf(sp / 6, 1)), 0)
			if _tail_at[i].distance_squared_to(want) > 9: _tail_at[i] = want
			_tail_at[i] = _tail_at[i].lerp(want, minf(1, dt * (34 - i * 4)))
			var from := at if i == 0 else _tail_at[i - 1]; _tail_at[i] = from + (_tail_at[i] - from).limit_length(.42); var d := _tail_at[i] - from; var l := maxf(d.length(), .02)
			tail[i].global_transform = Transform3D(Basis.looking_at(d.normalized() if d.length() > .01 else back, Vector3.UP).scaled_local(Vector3(1, 1, (l + .10) / .07)), from + d * .5)

func kick(which: int) -> void:
	if which < guns.size(): guns[which].position.z = -.16; guns[which].rotation.x = .5

func muzzle(which: int) -> Vector3: return guns[which].global_transform * Vector3(0, .06, -.52)

