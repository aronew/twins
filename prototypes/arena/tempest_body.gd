extends "res://rig.gd"
## The body of Tempest: a dragon made of machine parts. Forward is -Z, and it is built at full size.
## Its feet stay where they stand and take real steps, so it has weight. foe_tempest.gd says what it does; this file only shows it.

const TEAL := Color(.15, .46, .49); const TEAL2 := Color(.10, .36, .42); const CORAL := Color(.80, .24, .20); const PLUM := Color(.17, .10, .23); const PLUM2 := Color(.29, .18, .36); const BRONZE := Color(.60, .35, .15); const BONE := Color(.93, .85, .70); const PALE := Color(.62, .84, .80); const ICE := Color(.60, .86, 1.0)
const HIGH := 2.45                     # how high the middle of its body is
var torso: Node3D; var jaw: Node3D; var chest: Node3D; var turrets: Array = []; var barrels: Array = []; var blades: Array = []; var tail: Array = []; var limbs: Array = []
var plates: Array = []; var ice: Array = []                                  # what comes off when it is enraged, and what is there instead
var core: ShaderMaterial; var star_: ShaderMaterial; var muzzles: Array = []; var lamp: ShaderMaterial
# what the fight asks for
var studs: Array = []; var lights := 0                                       # the studs round the core: how many are lit
var open := 0.0; var gape := 0.0; var aims: Array = [null, null]; var hot := [0.0, 0.0]; var recoil := [0.0, 0.0]; var fallen := 0.0; var tuck := 0.0; var crouch := 0.0; var whip := 0.0; var rear := 0.0; var look := Vector3.ZERO
var hold: Array = [null, null, null, null]                                   # a foot the fight is using: where it has to be
var on_step: Callable
var _breath := 0.0; var _whip := 0.0; var _open := 0.0; var _turn_was := 0.0

# --- shapes

static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var n := Plane(a, b, c).normal; if n.dot(out) < 0: n = -n; var t := b; b = c; c = t
	for v: Vector3 in [a, b, c]: st.set_normal(n); st.add_vertex(v)

## The tightest skin around a handful of points: every plate of its armour is one of these.
static func hull(p: Array) -> Mesh:
	var key := "hull" + str(p); if _mesh.has(key): return _mesh[key]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := p.size(); var mid_ := Vector3.ZERO; for v: Vector3 in p: mid_ += v / n
	for i in n: for j in range(i + 1, n): for k in range(j + 1, n):
		var o: Vector3 = (p[j] - p[i]).cross(p[k] - p[i]); if o.length() < .0004: continue
		o = o.normalized(); var plus := false; var minus := false; var flat := []
		for m in n:
			var d := o.dot(p[m] - p[i])
			if d > .0008: plus = true
			elif d < -.0008: minus = true
			else: flat.append(m)
			if plus and minus: break
		if plus and minus: continue
		if flat.size() > 3 and not _corner(p, flat, i, j, k, o): continue
		_face(st, p[i], p[j], p[k], p[i] - mid_)
	var mesh_ := st.commit(); _mesh[key] = mesh_; return mesh_
## A flat side with more than three corners is drawn as a fan from its first corner, so nothing is drawn twice.
static func _corner(p: Array, flat: Array, i: int, j: int, k: int, o: Vector3) -> bool:
	var c := Vector3.ZERO; for m: int in flat: c += p[m] / flat.size()
	var x: Vector3 = (p[flat[0]] - c).normalized(); var y := o.cross(x); var round_ := flat.slice(1); round_.sort_custom(func(a: int, b: int) -> bool: return fposmod(atan2((p[a] - c).dot(y), (p[a] - c).dot(x)), TAU) < fposmod(atan2((p[b] - c).dot(y), (p[b] - c).dot(x)), TAU)); round_.push_front(flat[0])   # always from the same corner, whichever way round the three were given: otherwise there are holes
	for q in range(1, round_.size() - 1):
		var want := [round_[0], round_[q], round_[q + 1]]; if i in want and j in want and k in want: return true
	return false

## A bent tube through some points, thinner and thinner: horns, claws, neck.
static func tube(p: Array, r: Array, n := 6) -> Mesh:
	var key := "tube" + str(p) + str(r) + str(n); if _mesh.has(key): return _mesh[key]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows: Array = []; var side := Vector3.ZERO
	for i in p.size():
		var d: Vector3 = (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized(); if side == Vector3.ZERO: side = d.cross(Vector3.UP if absf(d.y) < .8 else Vector3.RIGHT).normalized()
		side = (side - d * side.dot(d)).normalized(); var up_ := side.cross(d); var row: Array = []; for k in n: var a := TAU * k / n; row.append(p[i] + (side * cos(a) + up_ * sin(a)) * float(r[i]))
		rows.append(row)
	for i in p.size() - 1:
		for k in n:
			var l := (k + 1) % n; var out: Vector3 = (rows[i][k] + rows[i][l]) * .5 - p[i]; if r[i] <= .001: out = (rows[i + 1][k] + rows[i + 1][l]) * .5 - p[i + 1]
			if r[i] > .001: _face(st, rows[i][k], rows[i][l], rows[i + 1][k], out)
			if r[i + 1] > .001: _face(st, rows[i][l], rows[i + 1][l], rows[i + 1][k], out)
	if r[0] > .001: for k in range(1, n - 1): _face(st, rows[0][0], rows[0][k], rows[0][k + 1], p[0] - p[1])
	var m := st.commit(); _mesh[key] = m; return m

## The same points seen in a mirror, made bigger, or moved.
static func pts(p: Array, side := 1.0, grow := Vector3.ONE, by := Vector3.ZERO) -> Array: return p.map(func(v: Vector3) -> Vector3: return Vector3(v.x * side, v.y, v.z) * grow + by)

# --- the build

func build(_kind: String) -> void:
	size_ = 2.6; body = joint(self, Vector3.ZERO); torso = joint(body, Vector3(0, HIGH, 0)); eye = mat(Color(1, .50, .08), 1.5); _torso(); _chest(); _head()
	for s: float in [-1.0, 1.0]: _cannon(s)
	for s: float in [-1.0, 1.0]: _limb(s, true)
	for s: float in [-1.0, 1.0]: _limb(s, false)
	_tail(); weld(); for m: ShaderMaterial in mats.values(): if m.next_pass: (m.next_pass as ShaderMaterial).set_shader_parameter("width", .030)
	for q: Node3D in ice: q.visible = false

## Armour that can come off sits on a holder of its own.
func _holder(to: Node3D, list: Array) -> Node3D: var h := joint(to, Vector3.ZERO); list.append(h); return h
## A plate with a thin coral edge that shows all round. out: the way it faces.
func _plate(to: Node3D, p: Array, m: ShaderMaterial, out: Vector3, edge := .10, sink := .12) -> void:
	var c := Vector3.ZERO; for v: Vector3 in p: c += v / p.size()
	var o := out.normalized(); add(to, hull(p), m); add(to, hull(p.map(func(v: Vector3) -> Vector3: var d := v - c; var flat := d - o * d.dot(o); return v + flat.normalized() * edge - o * sink)), mat(CORAL))
## A square spiral, laid on a plate.
func _sign(to: Node3D, at: Vector3, turn: Vector3, s: float) -> void:
	var j := joint(to, at); j.rotation_degrees = turn; var p := [Vector2(.55, -.75), Vector2(-.75, -.75), Vector2(-.75, .75), Vector2(.75, .75), Vector2(.75, -.15), Vector2(-.10, -.15), Vector2(-.10, .28)]
	for i in p.size() - 1: var a: Vector2 = p[i] * s; var b: Vector2 = p[i + 1] * s; var d := b - a; add(j, box(absf(d.x) + .20 * s, absf(d.y) + .20 * s, .07), mat(PALE, .25), Vector3((a.x + b.x) * .5, (a.y + b.y) * .5, 0))

func _torso() -> void:
	var dark := mat(PLUM); var mid_ := mat(PLUM2); var teal := mat(TEAL); var coral := mat(CORAL); var bronze := mat(BRONZE); var on := _holder(torso, plates); var cold := _holder(torso, ice)
	add(torso, lathe([[0, -2.6], [.90, -2.45], [1.35, -1.6], [1.45, -.4], [1.78, .9], [1.74, 1.6], [1.25, 2.15], [0, 2.3]], 12, true), dark, Vector3.ZERO, Vector3(-90, 0, 0), Vector3(1.08, 1, .96))
	for q: Array in [[-1.7, 1.38], [-.85, 1.46], [0.0, 1.62], [.85, 1.84]]: add(torso, lathe([[q[1] - .05, -.16], [q[1] + .08, -.09], [q[1] + .08, .09], [q[1] - .05, .16]], 12, true), mid_, Vector3.ZERO, Vector3(-90, 0, 0), Vector3(1.08, 1, .96)); torso.get_child(-1).position.z = -float(q[0])
	for i in 4:   # along the back
		var z := -1.35 + i * .98; var w: float = [1.62, 1.66, 1.52, 1.28][i]; var h: float = [1.78, 1.80, 1.62, 1.40][i]; var p := []
		for e: Array in [[-.56, 1.0], [.46, .90]]: for x: float in [-1.0, -.62, 0.0, .62, 1.0]: p.append(Vector3(x * w * e[1], h * e[1] * (1.0 - .92 * pow(absf(x), 2.3)) + .02, z + e[0]))
		_plate(on, p, teal if i % 2 == 0 else mat(TEAL2), Vector3.UP, .09, .10)
		var f: float = [.95, 1.15, 1.0, .75][i]; add(on, hull([Vector3(-.09, 0, -.50), Vector3(.09, 0, -.50), Vector3(-.09, 0, .42), Vector3(.09, 0, .42), Vector3(0, f, .72)]), coral, Vector3(0, h - .08, z))
		for s: float in [-1.0, 1.0]: add(on, hull([Vector3(-.06, 0, -.30), Vector3(.06, 0, -.30), Vector3(-.06, 0, .30), Vector3(.06, 0, .30), Vector3(.10 * s, f * .52, .50)]), coral, Vector3(w * .50 * s, h * .80, z), Vector3(0, 0, -22 * s))
		for s: float in [-1.0, 0.0, 1.0]: add(cold, lathe([[0, -.2], [.26, .15], [.18, .75], [0, 1.45 + (.5 if s == 0 else 0.0)]], 5, true), mat(ICE, .30), Vector3(s * .85, 1.05 - absf(s) * .25, z + .1), Vector3(26, i * 40, -34 * s))
	for s: float in [-1.0, 1.0]:   # over the shoulders and the hips
		var p := pts([Vector3(-.25, .85, -.35), Vector3(-.25, .85, .45), Vector3(.75, .72, -.55), Vector3(.75, .72, .60), Vector3(1.28, -.10, -.62), Vector3(1.28, -.10, .62), Vector3(1.10, -.82, -.40), Vector3(1.10, -.82, .40), Vector3(.35, .15, -1.10), Vector3(1.0, -.25, -1.0), Vector3(.85, -.75, -.80)], s, Vector3.ONE, Vector3(1.42 * s, 1.02, -1.22))
		_plate(on, p, teal, Vector3(.70 * s, .45, -.55), .16, .16); _sign(on, Vector3(2.42 * s, 1.22, -1.98), Vector3(-30, 180 - 28 * s, 0), .40); add(on, spike(.20, .80, 4), coral, Vector3(2.35 * s, 1.85, -.85), Vector3(24, 0, -38 * s), Vector3(.7, 1, 1.5))
		var q := pts([Vector3(-.2, .70, -.60), Vector3(-.2, .60, .70), Vector3(.62, .45, -.62), Vector3(.62, .35, .62), Vector3(.90, -.40, -.45), Vector3(.90, -.45, .45), Vector3(.30, -.80, -.5), Vector3(.30, -.80, .5)], s, Vector3.ONE, Vector3(1.02 * s, .55, 1.62)); _plate(on, q, mat(TEAL2), Vector3(.9 * s, .4, 0), .12, .13)
		add(torso, ball(.62, 9), mid_, Vector3(1.55 * s, .28, -1.30)); add(torso, ball(.55, 9), mid_, Vector3(1.22 * s, .02, 1.60)); add(cold, lathe([[0, -.2], [.34, .15], [.24, .80], [0, 1.6]], 5, true), mat(ICE, .30), Vector3(1.75 * s, 1.0, -1.35), Vector3(-6, 0, -48 * s)); add(torso, box(.12, .5, .5), bronze, Vector3(1.60 * s, -.35, .2), Vector3(0, 0, 14 * s))

## The crystal core, behind eight blades that close like an eye.
func _chest() -> void:
	chest = joint(torso, Vector3(0, -.60, -2.10)); chest.rotation_degrees = Vector3(16, 0, 0); var bronze := mat(BRONZE); var flat_ := Vector3(-90, 0, 0); core = mat(Color(1.0, .52, .06), 1.0); var bright := mat(Color(1.0, .80, .36), 1.0, false); star_ = bright
	add(chest, lathe([[1.0, -.42], [1.36, -.40], [1.44, -.10], [1.40, .16], [1.24, .28], [1.02, .22], [1.0, -.42]], 16, true), bronze, Vector3.ZERO, flat_); add(chest, lathe([[1.40, -.36], [1.56, -.30], [1.58, -.10], [1.40, -.02]], 16, true), mat(PLUM2), Vector3.ZERO, flat_); add(chest, lathe([[0, -.30], [1.02, -.28]], 16, true), mat(Color(.10, .04, .14)), Vector3.ZERO, flat_)
	for i in 8: var a := TAU * (i + .5) / 8; var m := mat(Color(.95, .66, .26), .01 + i * .001); studs.append(m); add(chest, box(.19, .19, .14), m, Vector3(cos(a) * 1.22, sin(a) * 1.22, -.28), Vector3(0, 0, rad_to_deg(a)))
	var heart := joint(chest, Vector3(0, 0, -.02)); add(heart, lathe([[1.0, -.22], [.98, -.12], [.55, .06], [0, .10]], 8, true), core, Vector3.ZERO, flat_); add(heart, lathe([[0, -.1], [.50, .02], [.34, .24], [0, .36]], 8, true), bright, Vector3.ZERO, Vector3(-90, 0, 22.5)); heart.set_meta("heart", true)
	for i in 8:
		var a := TAU * i / 8; var j := joint(chest, Vector3(cos(a) * 1.02, sin(a) * 1.02, -.20 - .012 * (i % 2))); j.rotation.z = a; j.set_meta("rest", a); blades.append(j)
		add(j, hull([Vector3(.02, -.10, -.02), Vector3(.0, .52, -.02), Vector3(-.50, .56, -.05), Vector3(-1.02, .10, -.10), Vector3(-.62, -.10, -.06), Vector3(.0, .2, .04), Vector3(-.6, .1, .02)]), mat(Color(.44, .17, .42) if i % 2 else Color(.33, .12, .35)))
	for s: float in [-1.0, 1.0]:   # coral ribs that hold it
		add(_holder(torso, plates), hull(pts([Vector3(1.15, .75, -1.75), Vector3(1.62, .35, -1.55), Vector3(1.72, -.55, -1.50), Vector3(1.20, -1.45, -1.45), Vector3(.95, -1.55, -1.75), Vector3(1.42, -.60, -2.10), Vector3(1.30, .10, -2.05), Vector3(1.10, -.60, -1.40)], s)), mat(CORAL))

func _head() -> void:
	var teal := mat(TEAL); var dark := mat(PLUM); var bone := mat(BONE); var coral := mat(CORAL)
	add(torso, tube([Vector3(0, .35, -1.55), Vector3(0, .85, -2.05), Vector3(0, 1.45, -2.45)], [1.15, .92, .66], 9), dark); add(torso, tube([Vector3(0, .70, -1.88), Vector3(0, .92, -2.08)], [1.12, 1.02], 9), mat(PLUM2)); add(torso, tube([Vector3(0, 1.12, -2.22), Vector3(0, 1.30, -2.34)], [.90, .82], 9), mat(PLUM2))
	head = joint(torso, Vector3(0, 1.60, -2.55)); head.scale = Vector3.ONE * 1.16
	add(head, hull([Vector3(-.60, .48, .62), Vector3(.60, .48, .62), Vector3(-.80, -.12, .50), Vector3(.80, -.12, .50), Vector3(-.52, .70, .05), Vector3(.52, .70, .05), Vector3(-.80, .22, -.28), Vector3(.80, .22, -.28), Vector3(-.72, -.20, -.40), Vector3(.72, -.20, -.40), Vector3(-.40, .46, -.72), Vector3(.40, .46, -.72)]), teal)
	add(head, hull([Vector3(-.42, .46, -.60), Vector3(.42, .46, -.60), Vector3(-.66, .02, -.40), Vector3(.66, .02, -.40), Vector3(-.60, -.24, -.40), Vector3(.60, -.24, -.40), Vector3(-.26, .22, -1.62), Vector3(.26, .22, -1.62), Vector3(-.44, .02, -1.66), Vector3(.44, .02, -1.66), Vector3(-.40, -.20, -1.60), Vector3(.40, -.20, -1.60)]), teal)
	add(head, hull([Vector3(-.14, .50, -.55), Vector3(.14, .50, -.55), Vector3(-.10, .26, -1.62), Vector3(.10, .26, -1.62), Vector3(0, .62, -.70), Vector3(0, .44, -1.50)]), coral)
	for s: float in [-1.0, 1.0]:
		add(head, hull(pts([Vector3(.16, .56, -.80), Vector3(.34, .40, -.92), Vector3(.92, .62, -.10), Vector3(.86, .40, -.16), Vector3(.62, .86, .10), Vector3(.94, .52, .16), Vector3(.30, .66, -.62)], s)), coral)   # a heavy brow
		add(head, hull(pts([Vector3(.44, .36, -.84), Vector3(.80, .38, -.28), Vector3(.78, .12, -.34), Vector3(.60, .10, -.70), Vector3(.72, .24, -.60)], s)), dark)
		add(head, hull(pts([Vector3(.50, .34, -.80), Vector3(.80, .36, -.36), Vector3(.79, .20, -.40), Vector3(.62, .18, -.70), Vector3(.76, .27, -.62)], s, Vector3.ONE, Vector3(.035 * s, .0, -.035))), eye)
		add(head, box(.10, .07, .12), dark, Vector3(.22 * s, .20, -1.62), Vector3(0, 20 * s, 0))
		add(head, tube([Vector3(.50 * s, .52, .30), Vector3(.98 * s, .72, .52), Vector3(1.42 * s, 1.08, .44), Vector3(1.58 * s, 1.58, .10), Vector3(1.42 * s, 2.06, -.30)], [.27, .26, .21, .13, 0.0], 7), bone); add(head, tube([Vector3(.52 * s, .52, .30), Vector3(.80 * s, .63, .44)], [.35, .33], 7), mat(BRONZE)); add(head, tube([Vector3(1.10 * s, .80, .52), Vector3(1.22 * s, .90, .50)], [.27, .26], 7), mat(BONE.darkened(.18)))
		for q: Array in [[Vector3(.70, .10, .40), Vector3(1.32, .12, 1.02), .22, coral], [Vector3(.70, -.12, .30), Vector3(1.26, -.28, .72), .19, teal], [Vector3(.36, .56, .52), Vector3(.62, .82, 1.30), .20, teal]]: add(head, tube([Vector3(q[0].x * s, q[0].y, q[0].z), Vector3(q[1].x * s, q[1].y, q[1].z)], [q[2], 0.0], 4), q[3])
		add(head, spike(.10, .44, 5), bone, Vector3(.34 * s, -.16, -1.50), Vector3(180, 0, 0)); for i in 4: add(head, spike(.065, .24, 4), bone, Vector3((.44 + i * .055) * s, -.17, -1.24 + i * .23), Vector3(180, 0, 0))
	add(head, hull([Vector3(-.10, .58, -.30), Vector3(.10, .58, -.30), Vector3(-.10, .55, .55), Vector3(.10, .55, .55), Vector3(0, 1.25, .95)]), coral)
	add(head, hull([Vector3(-.52, -.12, .30), Vector3(.52, -.12, .30), Vector3(-.36, -.14, -1.45), Vector3(.36, -.14, -1.45), Vector3(-.40, -.34, .20), Vector3(.40, -.34, .20)]), mat(Color(.62, .07, .33)))
	jaw = joint(head, Vector3(0, -.16, .30)); add(jaw, hull([Vector3(-.66, .02, .16), Vector3(.66, .02, .16), Vector3(-.60, -.30, .10), Vector3(.60, -.30, .10), Vector3(-.40, -.06, -1.74), Vector3(.40, -.06, -1.74), Vector3(-.24, -.26, -1.70), Vector3(.24, -.26, -1.70)]), bone); add(jaw, hull([Vector3(-.44, .04, -.10), Vector3(.44, .04, -.10), Vector3(-.28, -.02, -1.60), Vector3(.28, -.02, -1.60), Vector3(0, -.12, -.8)]), mat(Color(.62, .07, .33)))
	add(jaw, hull([Vector3(-.70, -.02, .22), Vector3(.70, -.02, .22), Vector3(-.62, -.36, .16), Vector3(.62, -.36, .16), Vector3(-.60, -.12, -.72), Vector3(.60, -.12, -.72), Vector3(-.40, -.40, -.60), Vector3(.40, -.40, -.60)]), mat(TEAL2))
	for s: float in [-1.0, 1.0]: add(jaw, spike(.085, .36, 5), bone, Vector3(.30 * s, -.06, -1.58)); for i in 3: add(jaw, spike(.06, .20, 4), bone, Vector3((.40 + i * .05) * s, -.05, -1.28 + i * .26))

func _cannon(s: float) -> void:
	var dark := mat(PLUM); var bronze := mat(BRONZE); var i := turrets.size(); var o := Vector3(2.12 * s, 0, .30); lamp = mat(Color(1.0, .46, .10), 1.25); add(torso, lathe([[.62, -.4], [.56, .1], [.44, .5], [0, .55]], 9, true), dark, o + Vector3(0, 1.66, 0)); add(torso, lathe([[.60, -.08], [.70, 0], [.60, .10], [0, .12]], 9, true), bronze, o + Vector3(0, 1.86, 0))
	var t := joint(torso, o + Vector3(0, 2.42, 0)); turrets.append(t); var b := joint(t, Vector3.ZERO); barrels.append(b); var fwd := Vector3(-90, 0, 0)
	add(b, lathe([[0, -1.25], [.40, -1.22], [.62, -1.0], [.70, -.62], [.70, .10], [.60, .22], [.58, 1.05], [.66, 1.12], [.68, 1.55], [.50, 1.60], [.46, .9], [0, .85]], 10, true), dark, Vector3.ZERO, fwd)
	for q: Array in [[-.72, .80, .13], [-.02, .80, .15], [.62, .70, .09], [1.52, .82, .17]]: add(b, lathe([[.55, -q[2]], [q[1], -q[2] * .8], [q[1], q[2] * .8], [.52, q[2]]], 10, true), bronze, Vector3(0, 0, -q[0]), fwd)
	for a: float in [-.9, -.3, .3, .9]: add(b, box(.075, .05, .44), lamp, Vector3(sin(a) * .71, cos(a) * .71, .36), Vector3(0, 0, -rad_to_deg(a))); add(b, box(.06, .05, .26), lamp, Vector3(sin(a) * .60, cos(a) * .60, -.34), Vector3(0, 0, -rad_to_deg(a)))
	add(b, box(.34, .34, .9), bronze, Vector3(0, .74, .30)); var glow_ := mat(Color(1.0, .07, .33 + .001 * i), .0, false); muzzles.append(glow_); add(b, ball(.47, 9), glow_, Vector3(0, 0, -1.34), Vector3.ZERO, Vector3(1, 1, .5))

## thigh, shin and paw. They hang from the root, and are laid from hip to foot every frame.
func _limb(s: float, front: bool) -> void:
	var dark := mat(PLUM); var mid_ := mat(PLUM2); var teal := mat(TEAL); var coral := mat(CORAL); var bone := mat(BONE); var k := 1.0 if front else .86; var a := 2.05 * k; var b := 1.95 * k
	var L := {"side": s, "front": front, "a": a, "b": b, "hip": Vector3(1.62 * s, .30, -1.35) if front else Vector3(1.28 * s, .0, 1.65), "rest": Vector3(3.30 * s, 0, -2.65) if front else Vector3(2.95 * s, 0, 2.55), "thigh": joint(self, Vector3.ZERO), "shin": joint(self, Vector3.ZERO), "paw": joint(self, Vector3.ZERO), "foot": Vector3.ZERO, "from": Vector3.ZERO, "to": Vector3.ZERO, "t": 1.0}
	add(L.thigh, lathe([[0, -.1], [.52 * k, .0], [.56 * k, a * .5], [.42 * k, a], [0, a + .1]], 8, true), dark); for q: float in [.30, .62]: add(L.thigh, lathe([[.50 * k, -.10], [.64 * k, -.05], [.64 * k, .05], [.50 * k, .10]], 8, true), mid_, Vector3(0, a * q, 0))
	add(L.shin, ball(.50 * k, 8), mat(BRONZE)); add(L.shin, lathe([[0, 0], [.42 * k, .1], [.46 * k, b * .5], [.38 * k, b], [0, b + .05]], 8, true), dark)
	var on := _holder(L.thigh, plates); var th := pts([Vector3(.10, .25, -.62), Vector3(.10, .25, .62), Vector3(.80, .45, -.40), Vector3(.80, .45, .40), Vector3(.85, 1.25, -.42), Vector3(.85, 1.25, .42), Vector3(.30, 1.70, -.50), Vector3(.30, 1.70, .50)], s, Vector3.ONE * k); _plate(on, th, teal, Vector3(s, 0, 0), .11, .12)
	on = _holder(L.shin, plates); var g := k * (1.0 if front else .90)
	add(on, hull([Vector3(-.52, .22, -.60), Vector3(.52, .22, -.60), Vector3(-.60, .30, .42), Vector3(.60, .30, .42), Vector3(-.80, 1.05, -.62), Vector3(.80, 1.05, -.62), Vector3(-.74, 1.05, .55), Vector3(.74, 1.05, .55), Vector3(-.56, 1.62, -.72), Vector3(.56, 1.62, -.72), Vector3(-.55, 1.62, .50), Vector3(.55, 1.62, .50), Vector3(0, .85, -.92)].map(func(v: Vector3) -> Vector3: return v * g)), teal)
	for q: Array in [[1.52, 1.80, .60], [.12, .32, .56]]: add(on, hull([Vector3(-q[2], q[0], -.78), Vector3(q[2], q[0], -.78), Vector3(-q[2], q[1], -.80), Vector3(q[2], q[1], -.80), Vector3(-q[2], q[0], .58), Vector3(q[2], q[0], .58), Vector3(-q[2], q[1], .58), Vector3(q[2], q[1], .58)].map(func(v: Vector3) -> Vector3: return v * g)), coral)
	add(on, hull(pts([Vector3(.30, .50, .20), Vector3(.78, .50, -.10), Vector3(.78, .95, .20), Vector3(.40, .90, .50), Vector3(.95, -.42, .50)], s, Vector3.ONE * g)), coral)
	if front: _sign(on, Vector3(0, 1.10, -.90), Vector3(-14, 180, 180), .30)
	var cold := _holder(L.shin, ice); for q: Array in [[.55, .7, -.1, 60.0], [.40, 1.2, .3, 80.0], [.1, .8, .5, 0.0]]: add(cold, lathe([[0, -.1], [.18, .12], [.13, .5], [0, .95]], 5, true), mat(ICE, .30), Vector3(q[0] * s, q[1], q[2]) * g, Vector3(20 if q[3] else 70, 0, -float(q[3]) * s))
	add(L.paw, hull([Vector3(-.62, 0, .55), Vector3(.62, 0, .55), Vector3(-.80, 0, -.45), Vector3(.80, 0, -.45), Vector3(-.42, .72, .35), Vector3(.42, .72, .35), Vector3(-.50, .62, -.45), Vector3(.50, .62, -.45)].map(func(v: Vector3) -> Vector3: return v * k)), dark)
	add(L.paw, hull([Vector3(-.66, .34, .56), Vector3(.66, .34, .56), Vector3(-.76, .30, -.50), Vector3(.76, .30, -.50), Vector3(-.46, .86, .36), Vector3(.46, .86, .36), Vector3(-.46, .80, -.40), Vector3(.46, .80, -.40), Vector3(0, .42, -.70)].map(func(v: Vector3) -> Vector3: return v * k)), coral)
	for x: float in [-.60, -.21, .21, .60]:
		var o := x * 1.30; add(L.paw, tube([Vector3(x, .30, -.30) * k, Vector3(o, .36, -.86) * k, Vector3(o * 1.06, .22, -1.02) * k], [.22 * k, .23 * k, .17 * k], 6), mid_); add(L.paw, tube([Vector3(o * 1.03, .30, -.92) * k, Vector3(o * 1.12, .32, -1.26) * k, Vector3(o * 1.18, .16, -1.56) * k, Vector3(o * 1.20, -.04, -1.74) * k], [.17 * k, .165 * k, .10 * k, 0.0], 6), bone)
	limbs.append(L)

func _tail() -> void:
	var at := torso; var dark := mat(PLUM); var coral := mat(CORAL)
	for i in 11:
		var r := lerpf(1.02, .20, pow(i / 10.0, .82)); var l := lerpf(.92, .70, i / 10.0); var j := joint(at, Vector3(0, .10, 2.15) if i == 0 else Vector3(0, 0, tail[-1].get_meta("long"))); j.set_meta("long", l); tail.append(j); at = j
		if i < 10: add(j, lathe([[r * .72, -.05], [r * .80, l * .5], [r * .70, l + .05]], 8, true), dark, Vector3.ZERO, Vector3(90, 0, 0)); add(j, lathe([[r * .74, -.05], [r * .88, 0], [r * .74, .06]], 8, true), mat(PLUM2), Vector3(0, 0, l * .96), Vector3(90, 0, 0))
		else: add(j, tube([Vector3(0, 0, -.1), Vector3(0, .05, .5), Vector3(0, .25, 1.35)], [r * 1.2, r * 1.5, 0.0], 5), mat(BONE)); continue
		var on := joint(j, Vector3.ZERO); var p := []; for e: Array in [[.02, 1.0], [l * .88, .90]]: for x: float in [-1.0, -.6, .6, 1.0]: p.append(Vector3(x * r * e[1], r * e[1] * (.96 - .86 * pow(absf(x), 2.6)), e[0]))
		_plate(on, p, mat(TEAL) if i % 2 else mat(TEAL2), Vector3.UP, .06, .06); add(on, hull([Vector3(-.07, 0, .02), Vector3(.07, 0, .02), Vector3(-.07, 0, l * .75), Vector3(.07, 0, l * .75), Vector3(0, r * 1.05 + .12, l * 1.05)]), coral, Vector3(0, r * .86, 0))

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

# --- showing it

## All four feet where they belong, at once: when it appears, or lands.
func warm() -> void: for q: Node3D in ice: q.visible = true
func plant() -> void: for L: Dictionary in limbs: L.foot = _rest_of(L); L.t = 1.0
func _rest_of(L: Dictionary) -> Vector3: var p: Vector3 = global_transform * (L.rest as Vector3); return Vector3(p.x, 0, p.z)
func paw_at(i: int) -> Vector3: return limbs[i].foot
func core_at() -> Vector3: return chest.global_transform * Vector3(0, 0, -.45)
func muzzle_at(i: int) -> Vector3: return (barrels[i] as Node3D).global_transform * Vector3(0, 0, -1.7)
## The armour is gone, and crystals grow where it was.
func bare(yes: bool) -> void:
	for q: Node3D in plates: q.visible = not yes
	for q: Node3D in ice: q.visible = yes

func pose(dt: float, vel: Vector3, coil := 0.0, _tumble := 0.0) -> void:
	_spring(dt); _breath += dt; var up_ := global_position.y; var a := 1.0 - exp(-dt * 11.0)
	# steps: a foot that is too far from where it belongs is picked up and put down, never two on one side at once
	var busy := 0; for L: Dictionary in limbs: if L.t < 1: busy += 1
	for i in 4:
		var L: Dictionary = limbs[i]; var want := _rest_of(L) + vel * .22
		if hold[i] != null: L.foot = hold[i]; L.t = 1.0; continue
		if tuck > .02 or up_ > .05: L.foot = L.foot.lerp(_rest_of(L).lerp(global_position, tuck * .45) + Vector3(0, up_ + tuck * .9, 0), 1.0 - exp(-dt * 16)); L.t = 1.0; continue
		if L.t < 1:
			L.t = minf(1, L.t + dt / .25); var k: float = smoothstep(0, 1, L.t); L.to = L.to.lerp(want, minf(1, dt * 7)); L.foot = (L.from as Vector3).lerp(L.to, k) + Vector3(0, sin(PI * L.t) * .75, 0)
			if L.t >= 1: L.foot.y = 0; if on_step.is_valid(): on_step.call(i, L.foot)
		elif L.foot.y > .01: L.foot.y = maxf(0, L.foot.y - dt * 14)
		elif Vector3(L.foot.x - want.x, 0, L.foot.z - want.z).length() > (.75 if vel.length() > .3 else .55) and busy < 2 and (limbs[i ^ 1].t >= 1 and limbs[i ^ 2].t >= 1): L.from = L.foot; L.to = want; L.t = 0.0; busy += 1
	# the body rides on the legs, breathes, leans into a slam, and lies down when it is beaten
	var lift := 0.0; for L: Dictionary in limbs: lift += (L.foot.y - up_) * .06
	var tired := fallen; torso.position = torso.position.lerp(Vector3(0, HIGH + sin(_breath * 1.9) * .05 + lift - coil * .30 - crouch * .55 - tired * 1.12 + rear * .55, coil * .25 + crouch * .15 + rear * .35), a if dt > 0 else 1.0)
	torso.rotation = Vector3(rear * .34 - crouch * .06, 0, tired * .34 + sin(_breath * 1.1) * .012 * (1 - tired)) + _lean * .30
	var d := look.rotated(Vector3.UP, -rotation.y) if look != Vector3.ZERO else Vector3.FORWARD; var yaw := clampf(atan2(-d.x, -d.z), -.75, .75) * (1 - tired); head.rotation = head.rotation.lerp(Vector3(-tired * .55 + rear * .22 - gape * .16 + sin(_breath * 1.9 + .6) * .03, yaw + tired * .85, tired * -.30), a); jaw.rotation.x = lerpf(jaw.rotation.x, -(.10 + gape * .62 + tired * .25 + sin(_breath * 1.9) * .03), a)
	_open = move_toward(_open, open, dt * (7.0 if open > _open else 3.6)); for j: Node3D in blades: j.rotation.z = float(j.get_meta("rest")) - _open * 1.75; j.scale = Vector3.ONE * lerpf(1.0, .56, _open)
	var beat := .5 + .5 * sin(_breath * 13); core.set_shader_parameter("color", Color(.30, .13, .32).lerp(Color(1.0, .50, .05), _open)); core.set_shader_parameter("glow", _open * (.75 + .25 * beat)); star_.set_shader_parameter("color", Color(.30, .13, .32).lerp(Color(1.0, .84, .45), _open)); star_.set_shader_parameter("glow", _open * (.95 + .45 * beat)); chest.scale = Vector3.ONE * (1 + _open * .035 * beat)
	for i in 8: var on: bool = i < lights; (studs[i] as ShaderMaterial).set_shader_parameter("color", Color(.95, .66, .26) if not on else Color(.55, .95, 1.0)); (studs[i] as ShaderMaterial).set_shader_parameter("glow", 0.0 if not on else 1.4)
	for i in 2:
		var t: Node3D = turrets[i]; var to := Vector3.FORWARD if aims[i] == null else (aims[i] as Vector3).rotated(Vector3.UP, -rotation.y); t.rotation.y = lerp_angle(t.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-dt * 14)); t.rotation.x = lerpf(t.rotation.x, -.20 if aims[i] != null else .12 - tired * .5, a); recoil[i] = move_toward(recoil[i], 0, dt * 7); (barrels[i] as Node3D).position.z = recoil[i] * .28
		var h: float = hot[i]; (muzzles[i] as ShaderMaterial).set_shader_parameter("color", Color(.10, .04, .12).lerp(Color(1.0, .10, .36), h)); (muzzles[i] as ShaderMaterial).set_shader_parameter("glow", h * 1.7)
	_whip = lerpf(_whip, whip, 1.0 - exp(-dt * 13))
	for i in tail.size(): var j: Node3D = tail[i]; var k := i / 10.0; j.rotation = Vector3([-.12, -.10, -.04, .04, .10, .14, .14, .06, -.04, -.12, -.20][i] * (1 - tired * .7) + tired * (.10 if i < 4 else 0.0) + sin(_breath * 1.7 - i * .55) * .035, -(.30 if i < 5 else .15) * (1 - absf(_whip)) + _whip * .34 + sin(_breath * 1.25 - i * .5) * (.05 + .05 * k), 0)
	for L: Dictionary in limbs: _bend(L)

## Two bones from hip to foot, the knee out and up.
func _bend(L: Dictionary) -> void:
	var hip: Vector3 = torso.global_transform * (L.hip as Vector3); var ankle: Vector3 = L.foot + Vector3(0, .60, 0); var d := ankle - hip; var l := clampf(d.length(), absf(L.a - L.b) + .3, L.a + L.b - .02); var u := d.normalized(); var x: float = (L.a * L.a - L.b * L.b + l * l) / (2 * l); var h := sqrt(maxf(0, L.a * L.a - x * x))
	var pole := global_basis * Vector3(L.side * .95, .85, .25 if L.front else .55); pole = (pole - u * pole.dot(u)).normalized(); var knee := hip + u * x + pole * h; var far := maxf(1.0, d.length() / l)   # an arm that reaches further than it can grows longer
	(L.thigh as Node3D).global_transform = _along(hip, hip + (knee - hip) * far, far); (L.shin as Node3D).global_transform = _along(hip + (knee - hip) * far, ankle, far)
	(L.paw as Node3D).global_transform = Transform3D(global_basis.orthonormalized() * Basis(Vector3.UP, -.10 * L.side), L.foot)
func _along(a: Vector3, b: Vector3, far := 1.0) -> Transform3D: var y := (b - a).normalized(); var z := global_basis.z; z = (z - y * z.dot(y)).normalized(); return Transform3D(Basis(y.cross(z), y * far, z), a)
