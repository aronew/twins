extends Node3D
## Bodies. Forward is -Z. Each one owns its materials, so it can flash, glow, be sliced and burn away on its own.
## This file builds and moves the enemies. The hero and the twin add a skeleton in hero.gd.

const BODY := preload("res://body.gdshader"); const LINE := preload("res://outline.gdshader"); const Bombs := preload("res://bombs.gd")
static var _mesh := {}
var mats := {}; var parts: Array[MeshInstance3D] = []; var rim := Color(.55, .75, 1.0); var rim_power := .55
var body: Node3D; var head: Node3D; var plate: Node3D; var legs: Array[Node3D] = []; var eye: ShaderMaterial; var size_ := 1.0
var drift := 0.0; var wings: Array = []; var tails: Array = []; var _beat := randf() * 6.0   # floats this high; [wing, side, rest angle, how far, how fast]; ribbons and roots that sway
var wheels: Array = []; var haste := 1.0; var open_ := 0.0; var cap: Node3D; var bite: Node3D; var springs: Array = []; var cargo: Array = []; var lids: Array[Node3D] = []; var _lid := 0.0   # [turning part, how fast]; how fast they turn; a jelly's bell, a toad's throat; a hound's jaw, a toad's kettle; legs that jump; bombs in the kettle; eyelids, the upper one first, and how far they are open: 0 bored, 1 wide, -1 shut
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

## A stone with facets, each in a colour of its own. alpha: half of how much it glows. sides: a list of (radius, height), like lathe.
static func cut(p: Array, n: int, c: Array) -> Mesh:
	var key := "cut" + str(p) + str(n) + str(c)
	if _mesh.has(key): return _mesh[key]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1)
	for i in p.size() - 1:
		for k in n:
			var a := TAU * (k + .5 * (i % 2)) / n; var b := TAU * (k + 1 + .5 * (i % 2)) / n; var a2 := TAU * (k + .5 * ((i + 1) % 2) + (0 if i % 2 == 0 else 1)) / n; var b2 := a2 + (TAU / n if i % 2 == 0 else -TAU / n)
			var q: Array = [Vector3(cos(a) * p[i][0], p[i][1], sin(a) * p[i][0]), Vector3(cos(b) * p[i][0], p[i][1], sin(b) * p[i][0]), Vector3(cos(a2) * p[i + 1][0], p[i + 1][1], sin(a2) * p[i + 1][0]), Vector3(cos(b2) * p[i + 1][0], p[i + 1][1], sin(b2) * p[i + 1][0])]
			if p[i][0] > 0: st.set_color(c[(i * 3 + k * 2) % c.size()]); st.add_vertex(q[0]); st.set_color(c[(i * 3 + k * 2) % c.size()]); st.add_vertex(q[1]); st.set_color(c[(i * 3 + k * 2) % c.size()]); st.add_vertex(q[2])
			if p[i + 1][0] > 0:
				var o: Array = [q[1], q[3], q[2]] if i % 2 == 0 else [q[0], q[2], q[3]]
				for v: Vector3 in o: st.set_color(c[(i * 3 + k * 2 + 1) % c.size()]); st.add_vertex(v)
	st.generate_normals(); var m := st.commit(); _mesh[key] = m; return m

## A gear wheel lying flat.
static func gear(r: float, t: float, n: int) -> Mesh:
	var key := "gear%s,%s,%s" % [r, t, n]
	if _mesh.has(key): return _mesh[key]
	var p: Array = []; for i in n * 4: var a := TAU * (i + .5) / (n * 4); var l := r if i % 4 < 2 else r * .74; p.append(Vector3(cos(a) * l, 0, sin(a) * l))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1); var h := Vector3(0, t * .5, 0)
	for i in p.size():
		var a: Vector3 = p[i]; var b: Vector3 = p[(i + 1) % p.size()]
		for v: Vector3 in [h, a + h, b + h, -h, b - h, a - h, a + h, a - h, b - h, a + h, b - h, b + h]: st.add_vertex(v)
	st.generate_normals(); var m := st.commit(); _mesh[key] = m; return m

func mat(c: Color, glow := 0.0, line := true) -> ShaderMaterial:
	var key := [c, glow, line]
	if mats.has(key): return mats[key]
	var m := ShaderMaterial.new(); m.shader = BODY; m.set_shader_parameter("color", c); m.set_shader_parameter("glow", glow); m.set_shader_parameter("rim", rim); m.set_shader_parameter("rim_power", rim_power if glow <= 0 else 0.0)
	if line and glow <= 0: var o := ShaderMaterial.new(); o.shader = LINE; o.set_shader_parameter("color", c.lerp(Color(.03, .02, .08), .85)); m.next_pass = o
	mats[key] = m; return m

func add(to: Node3D, mesh: Mesh, m: ShaderMaterial, at := Vector3.ZERO, turn := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.position = at; n.rotation_degrees = turn; n.scale = size; n.material_override = m; to.add_child(n); parts.append(n); return n

func joint(to: Node3D, at: Vector3) -> Node3D: var n := Node3D.new(); n.position = at; to.add_child(n); return n

## Everything that moves together and has one colour becomes one shape: a fifth of the work for the graphics card.
func weld() -> void:
	var sets := {}
	for p: MeshInstance3D in parts:
		var key := [p.get_parent(), p.material_override]
		if not sets.has(key): sets[key] = []
		sets[key].append(p)
	parts.clear()
	for key: Array in sets:
		var v := PackedVector3Array(); var n := PackedVector3Array()
		for p: MeshInstance3D in sets[key]:
			var a := p.mesh.surface_get_arrays(0); var t := p.transform; var nb := t.basis.inverse().transposed(); var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			if a[Mesh.ARRAY_INDEX] != null: for k: int in a[Mesh.ARRAY_INDEX]: v.append(t * vs[k]); n.append((nb * ns[k]).normalized())
			else: for k in vs.size(): v.append(t * vs[k]); n.append((nb * ns[k]).normalized())
			p.free()
		var out := []; out.resize(Mesh.ARRAY_MAX); out[Mesh.ARRAY_VERTEX] = v; out[Mesh.ARRAY_NORMAL] = n; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out); add(key[0], m, key[1])

## Tell every material the same thing: flash, pulse, slice, burn.
func tell(what: String, v: Variant) -> void:
	if _was.get(what) == v: return
	_was[what] = v
	for m: ShaderMaterial in mats.values():
		m.set_shader_parameter(what, v)
		if m.next_pass: (m.next_pass as ShaderMaterial).set_shader_parameter(what, v)

# --- brush and ink: sculpted and painted by models/make (brush.py is the painter), the line round it is drawn here

const INK := preload("res://ink.gdshader"); const INK_LINE := preload("res://ink_line.gdshader")
const CALM := Color(1, .42, .10)   # eyes and lamps while nothing happens. body.gdshaderinc knows it as AMBER
const BODIES := {"beetle": preload("res://models/beetle.glb"), "mite": preload("res://models/mite.glb"), "shell": preload("res://models/shell.glb"), "toad": preload("res://models/toad.glb"), "pop": preload("res://models/pop.glb"), "mole": preload("res://models/mole.glb"), "reed": preload("res://models/reed.glb"), "bell": preload("res://models/bell.glb"), "hound": preload("res://models/hound.glb"), "kite": preload("res://models/kite.glb"), "jelly": preload("res://models/jelly.glb"), "prism": preload("res://models/prism.glb")}
const PAINTS := {"beetle": preload("res://models/beetle.png"), "mite": preload("res://models/mite.png"), "shell": preload("res://models/shell.png"), "toad": preload("res://models/toad.png"), "pop": preload("res://models/pop.png"), "mole": preload("res://models/mole.png"), "reed": preload("res://models/reed.png"), "bell": preload("res://models/bell.png"), "hound": preload("res://models/hound.png"), "kite": preload("res://models/kite.png"), "jelly": preload("res://models/jelly.png"), "prism": preload("res://models/prism.png")}
static func _shapes(kind: String) -> Dictionary:
	if not _mesh.has(kind):
		var whole: Node = BODIES[kind].instantiate(); var d := {}
		for n: Node in whole.get_children(): d[String(n.name)] = (n as MeshInstance3D).mesh
		_mesh[kind] = d; whole.free()
	return _mesh[kind]

## The painted material of one kind. gem: for its eyes and crystals, which take on the colour they are told. line: how heavy the ink line round it is, in metres.
func inked(kind: String, gem := false, line := .044) -> ShaderMaterial:
	var key := [kind, gem]
	if mats.has(key): return mats[key]
	var paint: Texture2D = PAINTS[kind]; var m := ShaderMaterial.new(); m.shader = INK; m.set_shader_parameter("paint", paint); m.set_shader_parameter("rim", rim); m.set_shader_parameter("rim_power", 0.0 if gem else rim_power * (.7 if rim_power < .9 else 1.5))   # on dark floors its edges shine more
	m.set_shader_parameter("gem", 1.0 if gem else 0.0); m.set_shader_parameter("color", CALM)
	var o := ShaderMaterial.new(); o.shader = INK_LINE; o.set_shader_parameter("paint", paint); o.set_shader_parameter("width", line); m.next_pass = o
	if gem: o.set_shader_parameter("color", Color(.30, .10, .05))
	mats[key] = m; return m

## A leg that walks: the foot stays where it stands on the ground until the body has moved on, then it steps after it.
class Leg:
	var hip: Vector3; var home: Vector3; var at: Vector3; var from: Vector3; var knee: Vector3; var t := 1.0; var stand := 0.0; var band := 0; var phase := 0.0; var thigh: Node3D; var shin: Node3D
var feet: Array[Leg] = []; var props: Array = []; var aloft := false; var _set := false; var _buck := 0.0; var _drawn := 0.0
var thigh_ := .55; var shin_ := 1.07; var stride := 1.0; var nod := .50; const LOPE := 2.3; const DOWN := .26; var folds := Vector3.ZERO; var gallop := 0.0; var _lope := 0.0; var _bound := 0.0   # from this speed on it runs in leaps, like a dog. The rest: how long its legs are, how big its steps are next to a beetle's, how far it throws its head up before it strikes, which way its knees go if not up and out
func _step_leg(hip: Vector3, home: Vector3, thigh: Mesh, shin: Mesh, m: ShaderMaterial, band: int) -> void:   # band: the legs of one band step together
	var f := Leg.new(); f.hip = hip; f.home = home; f.band = band; f.thigh = add(body, thigh, m); f.shin = add(body, shin, m); feet.append(f)

func _tread(dt: float, vel: Vector3, coil: float) -> void:
	var here := global_transform; var trunk := here * body.transform; var in_body := trunk.affine_inverse(); var busy := [false, false]; var spread := 1.0 + coil * .10; var quick := 1.0 / clampf((.19 - vel.length() * .028 / sqrt(stride)) * sqrt(stride), .06, .30); var lead := (vel * .10).limit_length(.64 * stride)
	for f in feet: busy[f.band] = busy[f.band] or f.t < 1.0
	var bounds := gallop > 0 and not aloft and vel.length() > gallop * (1.0 if _bound < .5 else .8); _bound = move_toward(_bound, 1.0 if bounds else 0.0, dt * 6.0); if bounds: _lope = fposmod(_lope + vel.length() * dt / LOPE, 1.0); lead = vel.normalized() * LOPE * DOWN * .5
	for f in feet:
		var home := f.home
		if aloft: var hang := trunk * (home * .72 + Vector3(0, .04 + .10 * stride * sin(_beat * 17.0 + home.x * 3.0 + home.z * 5.0), 0)); f.at = hang + (f.at.lerp(hang, 1.0 - exp(-dt * 26.0)) - hang).limit_length(.40 * stride) if _set else hang; f.t = 1.0; f.from = f.at
		else:
			f.at.y = minf(f.at.y, here.origin.y + .35 * stride); var want := here * Vector3(home.x * spread, 0, home.z * spread) + lead; var off := f.at.distance_to(want)
			if not _set or off > 3.0: f.at = want; f.t = 1.0
			elif bounds:
				if f.t >= 1.0 and fposmod(_lope + f.phase, 1.0) >= DOWN and fposmod(_lope + f.phase, 1.0) < .8: f.t = 0.0; f.from = f.at
			elif f.t >= 1.0 and (off > .95 * stride or (off > .20 * stride or absf(f.at.y - want.y) > .02) and not busy[1 - f.band]): f.t = 0.0; f.from = f.at; busy[f.band] = true
			if f.t < 1.0:   # in a leap each foot is down for a quarter of the time, and swings forward for the rest of it
				var p := (fposmod(_lope + f.phase, 1.0) - DOWN) / (1.0 - DOWN); f.t = minf(1.0, f.t + dt * quick if not bounds else maxf(f.t + dt * 1.5, p) if p >= 0 else 1.0); var k := f.t; f.at = f.from.lerp(want, k * k * (3.0 - 2.0 * k)); f.at.y += sin(k * PI) * (.26 + .22 * _bound) * stride
		_crook(f, in_body * f.at); f.stand = move_toward(f.stand, 1.0 if f.t >= 1.0 and not aloft else 0.0, dt * (5.0 if f.t >= 1.0 else 12.0))
	if coil <= 0 and _drawn > .5: _buck = -.68 * nod   # it throws its head forward as it lets go
	_drawn = coil; _buck = lerpf(_buck, coil * nod, 1.0 - exp(-dt * 14.0)); if head: head.rotation.x = _buck
	_set = true; _wash(trunk)

## Thigh and shin, so that the tip of the foot is at `to`. The knee goes up and out, or the way it folds.
func _crook(f: Leg, to: Vector3) -> void:
	var hip := f.hip; var d := to - hip; var l := clampf(d.length(), absf(shin_ - thigh_) + .04, shin_ + thigh_ - .01); d = d.normalized(); var out := Vector3(signf(hip.x), 0, 0); var dog := folds != Vector3.ZERO; var up := (Vector3.UP if not dog else folds) + out * .15; up = (up - d * up.dot(d)).normalized()
	var c := clampf((thigh_ * thigh_ + l * l - shin_ * shin_) / (2.0 * thigh_ * l), -1.0, 1.0); var knee := hip + (d * c + up * sqrt(1.0 - c * c)) * thigh_; f.knee = knee
	f.thigh.transform = Transform3D(_shank((knee - hip).normalized(), Vector3.UP if not dog else -folds), hip); f.shin.transform = Transform3D(_shank((hip + d * l - knee).normalized(), out + Vector3(0, .6, 0) if not dog else -folds), knee)
static func _shank(y: Vector3, z: Vector3) -> Basis: var x := y.cross(z).normalized(); return Basis(x, y, x.cross(y))

## The shadow, brushed on the ground in ink. It goes the way the sun of the place wants it to.
static var daylight := Vector3(-44, -38, 0); static var _paper: ArrayMesh; var wash: ShaderMaterial; var sheet: MeshInstance3D; var _knees := PackedVector4Array(); var _tips := PackedVector4Array(); var _stands := PackedFloat32Array()
var trunk_ := Vector3(0, .55, .05); var spread_ := Vector2(.62, .86); var limb := Vector3(.10, .085, .02); var span := 1.0; var brushed := false; var sink := 0.0; var pane: Array = []   # for its shadow: the middle of the body, half as wide and long as it is; how thick a leg is at the hip, the knee and the foot; how big the sheet is; something wide it carries: [part, middle, half to the side, half up, how square]
func _wash(trunk: Transform3D) -> void:
	if not wash:
		wash = ShaderMaterial.new(); wash.shader = preload("res://ink_wash.gdshader"); wash.render_priority = -4; wash.set_shader_parameter("seed", float(get_instance_id() % 97) * .41); _knees.resize(6); _tips.resize(6); _stands.resize(6); wash.set_shader_parameter("span", span); wash.set_shader_parameter("thick", limb); wash.set_shader_parameter("blob", Vector4(0, 0, spread_.x, spread_.y))
		sheet = MeshInstance3D.new(); sheet.mesh = _squares(); sheet.material_override = wash; sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; sheet.top_level = true; sheet.extra_cull_margin = 2.0; add_child(sheet)
	var ray := -Basis.from_euler(daylight * PI / 180.0).z; var slant := Vector2(ray.x, ray.z) / maxf(-ray.y, .3); var mid := trunk * trunk_; var far := maxf(mid.y, 0.0); var at := Vector2(mid.x, mid.z) + slant * far; var ahead := -trunk.basis.z
	sheet.global_transform = Transform3D(Basis.IDENTITY, Vector3(at.x, .022, at.y))
	for i in 6:
		var a := mid; var b := mid; var c := mid; _stands[i] = 0.0
		if i < feet.size(): var f := feet[i]; a = trunk * f.hip; b = trunk * f.knee; c = f.at; _stands[i] = f.stand
		elif i - feet.size() < props.size(): var q: Array = props[i - feet.size()]; var t: Transform3D = (q[0] as Node3D).global_transform; a = t * (q[1] as Vector3); b = t * (q[2] as Vector3); c = t * (q[3] as Vector3); _stands[i] = clampf(1.0 - c.y * 8.0, 0.0, 1.0)
		var hip := _fall(a, slant) - at; var knee := _fall(b, slant) - at; var end := _fall(c, slant) - at; _knees[i] = Vector4(hip.x, hip.y, knee.x, knee.y); _tips[i] = Vector4(end.x, end.y, c.x - at.x, c.z - at.y)
	if pane.size():
		var n: Node3D = pane[0]; var t := n.global_transform; var m: Vector3 = t * (pane[1] as Vector3); var c := _fall(m, slant) - at; var u := _fall(m + t.basis * (pane[2] as Vector3), slant) - at - c; var v := _fall(m + t.basis * (pane[3] as Vector3), slant) - at - c
		wash.set_shader_parameter("pane", Vector4(u.x, u.y, v.x, v.y)); wash.set_shader_parameter("pane_at", Vector4(c.x, c.y, pane[4] if n.visible else 0.0, 0))
	wash.set_shader_parameter("knee", _knees); wash.set_shader_parameter("foot", _tips); wash.set_shader_parameter("stands", _stands); wash.set_shader_parameter("ahead", Vector2(ahead.x, ahead.z).normalized()); wash.set_shader_parameter("away", slant.normalized()); wash.set_shader_parameter("much", 0.74 * clampf(1.3 - far * .16, .25, 1.0))
static func _fall(p: Vector3, slant: Vector2) -> Vector2: return Vector2(p.x, p.z) + slant * maxf(p.y, 0.0)
## A sheet of loose squares: the shader folds away those with no ink on them, so they cost nothing.
static func _squares() -> ArrayMesh:
	if _paper: return _paper
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 14; var w := 5.0 / n
	for i in n * n:
		var c := Vector2((i % n + .5) * w - 2.5, (int(i / float(n)) + .5) * w - 2.5)
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]: st.set_uv(c); var v := c + q * w * .5; st.add_vertex(Vector3(v.x, 0, v.y))
	_paper = st.commit(); return _paper

# --- enemies

func build(kind: String) -> void:
	body = joint(self, Vector3.ZERO)
	match kind:
		"mite": _mite()
		"beetle": _beetle()
		"shell": _shell()
		"pop": _pop()
		"mole": _mole()
		"reed": _reed()
		"bell": _bell()
		"kite": _kite()
		"jelly": _jelly()
		"hound": _hound()
		"toad": _toad()
		"prism": _prism()

func _leg(at: Vector3, turn: float, side: float, out: float, high: float, m: ShaderMaterial, thick: float) -> void:
	var j := joint(body, at); j.rotation.y = turn; j.set_meta("turn", turn); j.set_meta("side", side)
	var knee := Vector3(out * .55 * side, high, 0); var foot := Vector3(out * side, -at.y, 0)
	for q: Array in [[Vector3.ZERO, knee, [[0, 0], [thick, .02], [thick * .8, 1], [0, 1.02]]], [knee, foot, [[0, 0], [thick * 1.15, .04], [thick * .5, .6], [0, 1]]]]:
		var d: Vector3 = q[1] - q[0]; var n := add(j, lathe(q[2], 6, true), m, q[0]); n.basis = Basis(Quaternion(Vector3.UP, d.normalized())).scaled_local(Vector3(1, d.length(), 1))
	legs.append(j)

func _mite() -> void:
	size_ = .45; thigh_ = .28; shin_ = .48; stride = .55; nod = .42; trunk_ = Vector3(0, .36, -.02); spread_ = Vector2(.33, .50); limb = Vector3(.06, .055, .012); span = .6; var skin := inked("mite", false, .030); eye = inked("mite", true, .030); var m := _shapes("mite")
	add(body, m.body, skin); head = joint(body, Vector3(0, .36, -.34)); add(head, m.head, skin); add(head, m.eyes, eye)
	for s: float in [-1.0, 1.0]: for q: Array in [[-.18, -.42, 0], [.16, .36, 1]]: _step_leg(Vector3(.17 * s, .30, q[0]), Vector3(.52 * s, 0, q[1]), m.thigh, m.shin, skin, int(q[2]) if s > 0 else 1 - int(q[2]))

func _beetle() -> void:
	size_ = .75; var skin := inked("beetle"); eye = inked("beetle", true); var m := _shapes("beetle")
	add(body, m.body, skin); add(body, m.gems, eye); head = joint(body, Vector3(0, .60, -.66)); add(head, m.head, skin); add(head, m.eyes, eye)
	for s: float in [-1.0, 1.0]: for q: Array in [[.24, -.32, .92, -.86], [.32, .06, 1.16, .02], [.28, .42, .94, .92]]: _step_leg(Vector3(q[0] * s, .56, q[1]), Vector3(q[2] * s, 0, q[3]), m.thigh, m.shin, skin, feet.size() % 2)

func _shell() -> void:
	size_ = 1.1; thigh_ = .60; shin_ = 1.10; stride = 1.15; nod = .20; trunk_ = Vector3(0, 1.0, .12); spread_ = Vector2(.98, 1.05); limb = Vector3(.17, .15, .05); span = 1.55; var skin := inked("shell", false, .056); eye = inked("shell", true, .050); var m := _shapes("shell")
	add(body, m.body, skin); add(body, m.core, eye); head = joint(body, Vector3(.12, 1.32, -.68)); add(head, m.head, skin); add(head, m.eyes, eye)
	plate = joint(body, Vector3(0, .95, -1.24)); add(plate, m.plate, skin); add(plate, m.lamp, eye); pane = [plate, Vector3(0, -.10, .08), Vector3(1.22, 0, 0), Vector3(0, .70, 0), 1.0]
	for s: float in [-1.0, 1.0]: for q: Array in [[.52, -.28, 1.30, -.42], [.58, .20, 1.46, .28], [.48, .66, 1.16, 1.06]]: _step_leg(Vector3(q[0] * s, .74, q[1]), Vector3(q[2] * s, 0, q[3]), m.thigh, m.shin, skin, feet.size() % 2)

## A ripe seed pod in a bad mood: thorns, slits that glow all round it, two leaves it flutters with and roots hanging down.
func _pop() -> void:
	size_ = .5; drift = .62; brushed = true; trunk_ = Vector3.ZERO; spread_ = Vector2(.42, .42); limb = Vector3(.09, .055, .0); span = .75; var skin := inked("pop", false, .034); eye = inked("pop", true, .030); var m := _shapes("pop")
	add(body, m.body, skin); add(body, m.eyes, eye); head = joint(body, Vector3.ZERO)
	for s: float in [-1.0, 1.0]:
		var w := joint(body, Vector3(.05 * s, .44, .03)); add(w, m.leaf, skin, Vector3.ZERO, Vector3(-8, 0, -58 * s)); wings.append([w, s, .12, .16, 7.0])
	for i in 3: var a := TAU * i / 3 + .5; var t := joint(body, Vector3(cos(a) * .15, -.36, sin(a) * .15)); add(t, m.root, skin, Vector3.ZERO, Vector3(0, -120 * i, 0)); tails.append(t)
	for i in 6: var a := TAU * (i + .5) / 6; var d := Vector3(cos(a), .12, sin(a)); props.append([body, d * .30, d * .50, d * .74])   # its thorns, in the shadow

## A mole built like a miner: armour like roof tiles down its back, hands like shovels, and a drill for a nose that really turns.
func _mole() -> void:
	size_ = .65; thigh_ = .276; shin_ = .386; stride = .6; nod = .10; trunk_ = Vector3(0, .55, .10); spread_ = Vector2(.56, .74); limb = Vector3(.19, .15, .09); span = 1.05; var skin := inked("mole", false, .042); eye = inked("mole", true, .030); var m := _shapes("mole")
	add(body, m.body, skin); head = joint(body, Vector3(0, .53, -.53)); add(head, m.head, skin); add(head, m.eyes, eye); drill(head, Vector3(0, -.02, -.265), m, skin).rotation.x = -PI / 2
	for s: float in [-1.0, 1.0]:
		var w := joint(body, Vector3(.44 * s, .57, -.26)); add(w, m.arm_l if s < 0 else m.arm_r, skin); wings.append([w, s, .0, .03, 3.0]); props.append([w, Vector3(.10 * s, 0, 0), Vector3(.27 * s, -.22, -.15), Vector3(.23 * s, -.50, -.66)])
		_step_leg(Vector3(.33 * s, .37, .33), Vector3(.60 * s, 0, .50), m.thigh, m.shin, skin, 0 if s > 0 else 1)
## The drill, at `at`, pointing up. It turns by itself, faster with more haste.
func drill(under: Node3D, at: Vector3, m: Dictionary, skin: ShaderMaterial) -> Node3D: var hold := joint(under, at); var bit := joint(hold, Vector3.ZERO); add(bit, m.drill, skin); wheels.append([bit, 1.6]); return hold
## What you see of it when it digs: broken slabs, a glow between them, and the tip of the drill, like a fin.
func furrow() -> void: var skin := inked("mole", false, .036); eye = inked("mole", true, .0); var m := _shapes("mole"); body = joint(self, Vector3.ZERO); add(body, m.mound, skin); add(body, m.glow, eye); head = drill(self, Vector3.ZERO, m, skin)

## A grasshopper grown from bamboo: all legs and barrel, hard to hit from far away. It walks on four canes.
func _reed() -> void:
	size_ = .6; thigh_ = .56; shin_ = 1.30; stride = 1.0; nod = .0; trunk_ = Vector3(0, 1.18, .16); spread_ = Vector2(.19, .50); limb = Vector3(.050, .044, .014); span = 1.15; var skin := inked("reed", false, .032); eye = inked("reed", true, .026); var m := _shapes("reed")
	add(body, m.body, skin); head = joint(body, Vector3(0, 1.24, -.26)); add(head, m.head, skin); add(head, m.eyes, eye)
	for s: float in [-1.0, 1.0]:
		var w := joint(body, Vector3(.10 * s, 1.31, .08)); add(w, m.leaf, skin, Vector3.ZERO, Vector3(46, 0, -36 * s)); wings.append([w, s, .0, .10, 3.0])
		for q: Array in [[-.06, -.50, 0], [.16, .54, 1]]: _step_leg(Vector3(.13 * s, 1.10, q[0]), Vector3(.54 * s, 0, q[1]), m.thigh, m.shin, skin, int(q[2]) if s > 0 else 1 - int(q[2]))
	props.append([head, Vector3(0, 0, .1), Vector3(0, -.04, -.5), Vector3(0, -.04, -1.05)]); props.append([body, Vector3(0, 1.3, .1), Vector3(0, 1.62, .42), Vector3(0, 1.9, .62)])

## A robe with nobody in it: pleats, a cowl with two eyes in the dark, a bell in each sleeve. Its halo is one stroke of a brush, a circle left open. It floats.
func _bell() -> void:
	size_ = .75; drift = .34; brushed = true; trunk_ = Vector3(0, .30, 0); spread_ = Vector2(.62, .60); limb = Vector3(.36, .30, .02); span = 1.35; var skin := inked("bell", false, .042); eye = inked("bell", true, .026); var m := _shapes("bell")
	add(body, m.body, skin); head = joint(body, Vector3(0, 1.16, -.04)); add(head, m.head, skin); add(head, m.eyes, eye); props.append([body, Vector3(0, .4, 0), Vector3(0, 1.25, 0), Vector3(0, 1.75, .2)])
	var hold := joint(body, Vector3(0, 1.62, .22)); hold.rotation_degrees.x = 64; var ring := joint(hold, Vector3.ZERO); ring.rotation.y = 2.2; add(ring, m.halo, eye); wheels.append([ring, -.55])
	for s: float in [-1.0, 1.0]:
		var w := joint(body, Vector3(.30 * s, .98, -.02)); add(w, m.sleeve, skin, Vector3.ZERO, Vector3(-14, 0, 44 * s)); wings.append([w, s, .10, .10, 2.6])
		var hang := joint(w, Vector3(.33 * s, -.36, -.10)); add(hang, m.bell, skin); add(hang, m.clapper, eye); tails.append(hang)


## A swallow folded from paper, on sticks of split bamboo. Bows of paper on a string for a tail.
func _kite() -> void:
	size_ = .7; brushed = true; trunk_ = Vector3(0, .18, .05); spread_ = Vector2(.34, .74); limb = Vector3(.26, .24, .05); span = 1.35; var skin := inked("kite", false, .034); eye = inked("kite", true, .026); var m := _shapes("kite")
	add(body, m.body, skin); head = joint(body, Vector3(0, .12, -.74)); add(head, m.head, skin); add(head, m.eyes, eye)
	for s: float in [-1.0, 1.0]:
		var w := joint(body, Vector3(.10 * s, .12, 0)); add(w, m.wing_l if s < 0 else m.wing_r, skin); wings.append([w, s, .16, .30, 6.0])
		props.append([w, Vector3(.1 * s, 0, -.05), Vector3(.72 * s, 0, -.18), Vector3(1.26 * s, 0, -.02)]); props.append([w, Vector3(.1 * s, 0, .2), Vector3(.60 * s, 0, .28), Vector3(.84 * s, 0, .62)])
	var at := body
	for i in 5: var t := joint(at, Vector3(0, .18 if i == 0 else 0.0, .94 if i == 0 else .34)); add(t, m.knot, skin); tails.append(t); at = t
	props.append([head, Vector3(0, .1, .1), Vector3(0, .05, -.2), Vector3(0, 0, -.6)]); props.append([tails[0], Vector3.ZERO, Vector3(0, 0, .5), Vector3(0, 0, 1.4)])

## A jellyfish that is a paper lantern: silk on hoops with a band of light under it, a ship's lamp for an eye, arms like strings of beads.
func _jelly() -> void:
	size_ = .75; drift = 1.02; brushed = true; trunk_ = Vector3(0, .25, 0); spread_ = Vector2(.80, .80); limb = Vector3(.075, .062, .012); span = 1.15; var skin := inked("jelly", false, .040); eye = inked("jelly", true, .026); var m := _shapes("jelly")
	add(body, m.body, skin); cap = joint(body, Vector3(0, .06, 0)); add(cap, m.cap, skin); add(cap, m.light, eye); head = joint(body, Vector3(0, -.03, -.56)); add(head, m.head, skin); add(head, m.eyes, eye)
	for i in 6:
		var a := TAU * (i + .5) / 6; var hold := joint(body, Vector3(cos(a) * .34, -.10, sin(a) * .34)); hold.rotation = Vector3(-sin(a) * .42, 0, cos(a) * .42); var at := hold; props.append([hold, Vector3.ZERO, Vector3(0, -.5, 0), Vector3(0, -.98, 0)])
		for k in 3: var t := joint(at, Vector3(0, 0 if k == 0 else -.32, 0)); add(t, m["arm%d" % k], skin); tails.append(t); at = t

## An old clockwork watchdog: a gear on each shoulder, a jaw like a trap, a coiled spring for a waist. The key in its back turns, and turns faster before it leaps.
func _hound() -> void:
	size_ = .62; thigh_ = .30; shin_ = .44; stride = .62; nod = .06; gallop = 3.2; folds = Vector3(0, 0, 1); trunk_ = Vector3(0, .72, .10); spread_ = Vector2(.33, .74); limb = Vector3(.11, .070, .045); span = 1.05; var skin := inked("hound", false, .038); eye = inked("hound", true, .028); var m := _shapes("hound")
	add(body, m.body, skin); add(body, m.gems, eye); head = joint(body, Vector3(0, .94, -.56)); add(head, m.head, skin); add(head, m.eyes, eye); bite = joint(head, Vector3(0, -.09, -.02)); add(bite, m.jaw, skin)
	for s: float in [-1.0, 1.0]:
		var h := joint(body, Vector3(.42 * s, .70, -.26)); h.rotation_degrees.z = -90 * s; var g := joint(h, Vector3.ZERO); add(g, m.gear, skin); wheels.append([g, 3.0 * s])
		_step_leg(Vector3(.21 * s, .64, -.32), Vector3(.27 * s, 0, -.46), m.thigh_f, m.shin_f, skin, 0 if s > 0 else 1); _step_leg(Vector3(.17 * s, .62, .54), Vector3(.24 * s, 0, .60), m.thigh_h, m.shin_h, skin, 1 if s > 0 else 0)
	for i in 4: feet[i].phase = [.40, .02, .54, .14][i]   # hind feet first, then the front ones
	var k := joint(body, Vector3(0, .98, .46)); k.rotation.x = .30; var turn := joint(k, Vector3.ZERO); add(turn, m.key, skin); wheels.append([turn, 1.4])
	var at := joint(body, Vector3(0, .82, .78)); at.rotation.x = -.62
	for i in 3: var t := joint(at, Vector3(0, 0, .21 if i else 0.0)); add(t, m.link if i < 2 else m.tip, skin); tails.append(t); at = t
	props.append([head, Vector3(0, .1, 0), Vector3(0, .04, -.34), Vector3(0, -.02, -.70)]); props.append([body, Vector3(0, .9, -.4), Vector3(0, 1.28, -.42), Vector3(0, 1.62, -.30)])

## Fat and low, with a kettle of bombs on its back. The legs it jumps with are joints of their own, and so are its throat, the kettle and each bomb.
func _toad() -> void:
	size_ = .9; brushed = true; trunk_ = Vector3(0, .50, -.04); spread_ = Vector2(.62, .74); limb = Vector3(.20, .15, .09); span = 1.1; var skin := inked("toad", false, .046); eye = inked("toad", true, .030); var m := _shapes("toad")
	add(body, m.body, skin); head = joint(body, Vector3(0, .72, -.20)); add(head, m.head, skin); add(head, m.eyes, eye); cap = joint(body, Vector3(0, .60, -.46)); add(cap, m.throat, skin)
	for s: float in [-1.0, 1.0]: var h := joint(body, Vector3(.58 * s, .42, .30)); springs.append(h); add(h, m.hind_l if s < 0 else m.hind_r, skin); props.append([body, Vector3(.44 * s, .5, -.3), Vector3(.7 * s, .27, -.42), Vector3(.62 * s, .02, -.68)]); props.append([h, Vector3(.1 * s, .1, -.2), Vector3(.22 * s, -.2, .2), Vector3(.26 * s, -.4, -.24)])
	bite = joint(body, Vector3(0, .86, .40)); add(bite, m.pot, skin); pane = [bite, Vector3(0, .10, 0), Vector3(.54, 0, 0), Vector3(0, .30, 0), .5]
	for q: Array in [[.17, .43, -.12], [-.18, .43, -.06], [.03, .45, .18]]: var o := joint(bite, Vector3(q[0], q[1], q[2])); o.rotation = Vector3(q[2] * 2.2, q[0] * 6.0, -q[0] * 2.0); Bombs.shape(self, o, .20); cargo.append(o)

## A cut stone somebody has set in gold and given an eye. It looks bored, its lid half down, until it opens for its beam.
func _prism() -> void:
	size_ = .7; drift = 1.06; brushed = true; trunk_ = Vector3.ZERO; spread_ = Vector2(.46, .46); limb = Vector3(.050, .075, .012); span = 1.15; var skin := inked("prism", false, .040); eye = inked("prism", true, .026); var m := _shapes("prism")
	add(body, m.body, skin); head = joint(body, Vector3(0, .06, -.40)); add(head, m.head, skin); add(head, m.eyes, eye)
	for up: bool in [true, false]: var l := joint(head, Vector3(0, .02, -.05)); add(l, m.lid_u if up else m.lid_d, skin); lids.append(l)
	var hold := joint(body, Vector3(0, .02, .04)); hold.rotation_degrees = Vector3(-20, 0, 14); var ring := joint(hold, Vector3.ZERO); add(ring, m.ring, skin); add(ring, m.gems, eye); wheels.append([ring, .9]); var o := joint(body, Vector3.ZERO); add(o, m.shards, skin); wheels.append([o, -1.6])
	for i in 4: var a := TAU * i / 4; var d := Vector3(cos(a), 0, sin(a)); var e := Vector3(cos(a + .9), 0, sin(a + .9)); props.append([ring, d * .86, e * .92, d.cross(Vector3.UP) * .86])   # its hoop, in the shadow
	props.append([body, Vector3(0, .3, 0), Vector3(0, .6, 0), Vector3(0, .92, 0)]); props.append([body, Vector3(0, -.3, 0), Vector3(0, -.5, 0), Vector3(0, -.82, 0)])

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
	body.scale = Vector3(1 + q, 1 - q, 1 + q); body.position = Vector3(0, absf(sin(_walk)) * .04 * go - coil * size_ * .22, coil * size_ * .35); body.rotation = _lean + Vector3(tumble + coil * .22, 0, sin(_walk) * .05 * go); _beat += dt
	body.position.y -= sink; if _bound > 0: body.position.y -= cos((_lope - .08) * TAU * 2.0) * .05 * _bound; body.rotation.x += cos((_lope - .08) * TAU) * .13 * _bound
	if drift > 0: body.position.y += drift + sin(_beat * 2.6) * .07
	for w: Array in wings: (w[0] as Node3D).rotation.z = float(w[1]) * (float(w[2]) + sin(_beat * float(w[4]) * (1.0 + go * .6)) * float(w[3]) + coil * .55)
	roll_wheels(dt)
	if lids.size(): _lid = lerpf(_lid, -1.0 if open_ <= 0 and fmod(_beat, 3.9) < .11 else open_, 1.0 - exp(-dt * 16.0)); lids[0].rotation.x = lerpf(.42, 1.12, _lid) if _lid > 0 else lerpf(.42, -.10, -_lid); lids[1].rotation.x = -(lerpf(.60, 1.14, _lid) if _lid > 0 else lerpf(.60, .12, -_lid))   # it blinks
	for i in tails.size(): var t: Node3D = tails[i]; t.rotation = Vector3(sin(_beat * 5.0 - i * .8) * .20 + go * .10, cos(_beat * 3.7 - i * .7) * (.16 + .12 * go), 0)
	if feet.size(): _tread(dt, vel, coil)
	elif brushed: _wash(global_transform * body.transform)

func roll_wheels(dt: float) -> void: for w: Array in wheels: (w[0] as Node3D).rotate_object_local(Vector3.UP, dt * float(w[1]) * haste)

func _spring(dt: float) -> void:
	for i in 2: _lean_v += (-_lean * 520.0 - _lean_v * 17.0) * dt * .5; _lean = (_lean + _lean_v * dt * .5).limit_length(1.0)
	_flash = move_toward(_flash, 0, dt * 11.0); tell("flash", snappedf(clampf(_flash, 0, 1), .05)); if _flash > 0: tell("flash_color", _flash_c)
