extends Node3D
## Bodies. Forward is -Z. Each one owns its materials, so it can flash, glow, be sliced and burn away on its own.
## This file builds and moves the enemies. The hero and the twin add a skeleton in hero.gd.

const BODY := preload("res://body.gdshader"); const LINE := preload("res://outline.gdshader")
static var _mesh := {}
var mats := {}; var parts: Array[MeshInstance3D] = []; var rim := Color(.55, .75, 1.0); var rim_power := .55
var body: Node3D; var head: Node3D; var plate: Node3D; var legs: Array[Node3D] = []; var eye: ShaderMaterial; var size_ := 1.0
var _walk := 0.0; var _squash := 0.0; var _lean := Vector3.ZERO; var _lean_v := Vector3.ZERO; var _flash := 0.0; var _flash_c := Color.WHITE; var _was := {}

# --- shapes

## A shape turned on a lathe: points of (radius, height). flat gives it hard facets.
static func lathe(p: Array, n := 14, flat := false) -> Mesh:
	var key := str(p) + str(n) + str(flat)
	if _mesh.has(key): return _mesh[key]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1 if flat else 0)
	for i in p.size() - 1:
		for k in n:
			var a := TAU * k / n; var b := TAU * (k + 1) / n; var q: Array = [Vector3(cos(a) * p[i][0], p[i][1], sin(a) * p[i][0]), Vector3(cos(b) * p[i][0], p[i][1], sin(b) * p[i][0]), Vector3(cos(b) * p[i + 1][0], p[i + 1][1], sin(b) * p[i + 1][0]), Vector3(cos(a) * p[i + 1][0], p[i + 1][1], sin(a) * p[i + 1][0])]
			if p[i][0] > 0: for v: int in [0, 1, 2]: st.add_vertex(q[v])
			if p[i + 1][0] > 0: for v: int in [0, 2, 3]: st.add_vertex(q[v])
	st.generate_normals(); var m := st.commit(); _mesh[key] = m; return m

static func box(x: float, y: float, z: float) -> Mesh:
	var key := "box%s,%s,%s" % [x, y, z]
	if not _mesh.has(key): var m := BoxMesh.new(); m.size = Vector3(x, y, z); _mesh[key] = m
	return _mesh[key]

static func spike(r: float, h: float, n := 5) -> Mesh: return lathe([[0, 0], [r, .0], [r * .82, h * .30], [0, h]], n, true)
static func ball(r: float, n := 14) -> Mesh: return lathe([[0, -r], [r * .5, -r * .866], [r * .866, -r * .5], [r, 0], [r * .866, r * .5], [r * .5, r * .866], [0, r]], n)

func mat(c: Color, glow := 0.0, line := true) -> ShaderMaterial:
	var key := [c, glow, line]
	if mats.has(key): return mats[key]
	var m := ShaderMaterial.new(); m.shader = BODY; m.set_shader_parameter("color", c); m.set_shader_parameter("glow", glow); m.set_shader_parameter("rim", rim); m.set_shader_parameter("rim_power", rim_power if glow <= 0 else 0.0)
	if line and glow <= 0: var o := ShaderMaterial.new(); o.shader = LINE; o.set_shader_parameter("color", c.lerp(Color(.03, .02, .08), .85)); m.next_pass = o
	mats[key] = m; return m

func add(to: Node3D, mesh: Mesh, m: ShaderMaterial, at := Vector3.ZERO, turn := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.position = at; n.rotation_degrees = turn; n.scale = size; n.material_override = m; to.add_child(n); parts.append(n); return n

func joint(to: Node3D, at: Vector3) -> Node3D: var n := Node3D.new(); n.position = at; to.add_child(n); return n

## Tell every material the same thing: flash, pulse, slice, burn.
func tell(what: String, v: Variant) -> void:
	if _was.get(what) == v: return
	_was[what] = v
	for m: ShaderMaterial in mats.values():
		m.set_shader_parameter(what, v)
		if m.next_pass: (m.next_pass as ShaderMaterial).set_shader_parameter(what, v)

# --- enemies

func build(kind: String) -> void:
	body = joint(self, Vector3.ZERO)
	match kind:
		"mite": _mite()
		"beetle": _beetle()
		"shell": _shell()

func _leg(at: Vector3, turn: float, side: float, out: float, high: float, m: ShaderMaterial, thick: float) -> void:
	var j := joint(body, at); j.rotation.y = turn; j.set_meta("turn", turn); j.set_meta("side", side)
	var knee := Vector3(out * .55 * side, high, 0); var foot := Vector3(out * side, -at.y, 0)
	for q: Array in [[Vector3.ZERO, knee, [[0, 0], [thick, .02], [thick * .8, 1], [0, 1.02]]], [knee, foot, [[0, 0], [thick * 1.15, .04], [thick * .5, .6], [0, 1]]]]:
		var d: Vector3 = q[1] - q[0]; var n := add(j, lathe(q[2], 6, true), m, q[0]); n.basis = Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, d.length(), 1))
	legs.append(j)

func _mite() -> void:
	size_ = .45; var c := mat(Color(.30, .27, .46)); var dark := mat(Color(.15, .13, .26)); var pale := mat(Color(.72, .70, .84)); eye = mat(Color(1, .42, .10), 1.3)
	for s: float in [-1.0, 1.0]: _leg(Vector3(.12 * s, .30, -.14), .5 * s, s, .52, .22, dark, .045); _leg(Vector3(.12 * s, .30, .14), -.5 * s, s, .52, .24, dark, .045)
	add(body, lathe([[0, -.46], [.15, -.36], [.29, -.06], [.25, .14], [.12, .34], [0, .42]], 8, true), c, Vector3(0, .36, 0), Vector3(-90, 0, 0), Vector3(1, 1, .72))
	for i in 3: add(body, spike(.085 - i * .012, .34 - i * .05, 4), dark, Vector3(0, .50 - i * .02, .02 + i * .15), Vector3(42 + i * 8, 0, 0), Vector3(.5, 1, 1))
	head = joint(body, Vector3(0, .36, -.34)); add(head, box(.20, .035, .05), eye, Vector3(0, .06, -.02))
	for s: float in [-1.0, 1.0]: add(head, spike(.05, .34, 4), pale, Vector3(.11 * s, -.05, .02), Vector3(-96, 14 * s, 0))

func _beetle() -> void:
	size_ = .75; var c := mat(Color(.50, .22, .40)); var dark := mat(Color(.20, .11, .24)); var pale := mat(Color(.86, .74, .70)); eye = mat(Color(1, .42, .10), 1.3)
	for s: float in [-1.0, 1.0]: _leg(Vector3(.26 * s, .50, -.34), .7 * s, s, .78, .30, dark, .075); _leg(Vector3(.30 * s, .50, .04), 0, s, .84, .34, dark, .075); _leg(Vector3(.26 * s, .50, .40), -.7 * s, s, .78, .32, dark, .075)
	add(body, lathe([[0, -.72], [.30, -.60], [.52, -.15], [.46, .22], [.26, .52], [0, .60]], 10, true), dark, Vector3(0, .60, .06), Vector3(-90, 0, 0), Vector3(1, 1, .78))
	for s: float in [-1.0, 1.0]: add(body, lathe([[0, -.78], [.26, -.62], [.42, -.12], [.34, .26], [0, .44]], 9, true), c, Vector3(.17 * s, .72, .12), Vector3(-90, 0, 5 * s), Vector3(.86, 1, .86))
	for q: Array in [[0.0, .62, .02, .13], [-.22, .42, .26, .10], [.22, .46, .24, .10], [0.0, .40, .46, .09]]: add(body, spike(q[3], q[1], 5), eye, Vector3(q[0], .98, q[2]), Vector3(24, 0, -q[0] * 90))
	head = joint(body, Vector3(0, .56, -.52)); add(head, lathe([[0, -.16], [.24, -.08], [.22, .12], [0, .28]], 8, true), dark, Vector3.ZERO, Vector3(-90, 0, 0), Vector3(1, 1, .8))
	add(head, spike(.10, .62, 5), pale, Vector3(0, .08, -.16), Vector3(-52, 0, 0)); add(head, spike(.06, .26, 5), pale, Vector3(0, .42, -.52), Vector3(-10, 0, 0))
	for s: float in [-1.0, 1.0]: add(head, box(.11, .04, .05), eye, Vector3(.13 * s, .05, -.18), Vector3(0, -26 * s, 14 * s))

func _shell() -> void:
	size_ = 1.1; var c := mat(Color(.27, .33, .50)); var dark := mat(Color(.14, .16, .28)); var metal := mat(Color(.70, .74, .86)); eye = mat(Color(1, .42, .10), 1.3)
	for s: float in [-1.0, 1.0]: _leg(Vector3(.45 * s, .72, -.50), .6 * s, s, 1.0, .34, dark, .13); _leg(Vector3(.50 * s, .72, .06), 0, s, 1.06, .38, dark, .13); _leg(Vector3(.45 * s, .72, .58), -.6 * s, s, 1.0, .36, dark, .13)
	add(body, lathe([[0, -.95], [.48, -.82], [.88, -.20], [.80, .34], [.46, .80], [0, .90]], 10, true), c, Vector3(0, .86, 0), Vector3(-90, 0, 0), Vector3(1, 1, .80))
	for i in 3: add(body, lathe([[0, -.1], [.80 - i * .12, -.08], [.74 - i * .12, .10], [0, .16]], 9, true), dark, Vector3(0, 1.18 + i * .10, -.18 + i * .26), Vector3(-12 + i * 12, 0, 0), Vector3(1, 1, .5))
	add(body, ball(.42, 9), eye, Vector3(0, .90, .66), Vector3.ZERO, Vector3(1.1, .9, .7))   # the hot core on its back: the weak side
	head = joint(body, Vector3(0, .66, -.86)); add(head, box(.42, .05, .08), eye, Vector3(0, .12, -.12))
	plate = joint(body, Vector3(0, .95, -1.12)); add(plate, box(1.10, 1.45, .16), metal); add(plate, box(.10, 1.30, .20), eye); add(plate, spike(.30, .60, 4), metal, Vector3(0, .62, 0), Vector3.ZERO, Vector3(1.5, 1, .35))
	for s: float in [-1.0, 1.0]: add(plate, box(.70, 1.25, .14), mat(Color(.55, .59, .74)), Vector3(.82 * s, -.02, .20), Vector3(0, -36 * s, 0)); add(plate, box(.62, .07, .20), eye, Vector3(.82 * s, .30, .19), Vector3(0, -36 * s, 0))

# --- reacting and moving

func flash(k: float, c := Color.WHITE) -> void: _flash = maxf(_flash, k); _flash_c = c
func squash(k: float) -> void: _squash = maxf(_squash, k)
## A blow from outside: the body is thrown over in that direction and swings back.
func jolt(dir: Vector3, k: float) -> void: var d := dir.rotated(Vector3.UP, -rotation.y); _lean_v += Vector3(d.z, 0, -d.x) * k

func face(dir: Vector3, dt := 1.0, quick := 1000.0) -> void:
	if dir.length_squared() > .0001: rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-dt * quick))

func pose(dt: float, vel: Vector3, coil := 0.0, tumble := 0.0) -> void:
	var sp := vel.length(); _walk += dt * (sp * 5.0 / maxf(size_, .3) * .55); _squash = move_toward(_squash, 0, dt * 6.0); var go := clampf(sp / 2.0, 0, 1)
	for i in legs.size():
		var a := _walk + (PI if (i + int(i / 2.0)) % 2 else 0.0); var l := legs[i]; var s: float = l.get_meta("side"); l.rotation.y = float(l.get_meta("turn")) + sin(a) * .42 * go * s; l.rotation.z = maxf(0, cos(a)) * .38 * go * s + coil * .25 * s
	_spring(dt); var q := _squash * .35
	body.scale = Vector3(1 + q, 1 - q, 1 + q); body.position = Vector3(0, absf(sin(_walk)) * .04 * go - coil * size_ * .22, coil * size_ * .35); body.rotation = _lean + Vector3(tumble + coil * .22, 0, sin(_walk) * .05 * go)

func _spring(dt: float) -> void:
	for i in 2: _lean_v += (-_lean * 520.0 - _lean_v * 17.0) * dt * .5; _lean = (_lean + _lean_v * dt * .5).limit_length(1.0)
	_flash = move_toward(_flash, 0, dt * 11.0); tell("flash", snappedf(clampf(_flash, 0, 1), .05)); if _flash > 0: tell("flash_color", _flash_c)
