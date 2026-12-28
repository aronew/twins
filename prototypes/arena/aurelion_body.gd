extends "res://rig.gd"
## The body of Aurelion: an ancient ruler made of floating armour, with a crown of crystals and two hands that are not joined to him. Forward is -Z, and it is built at full size.
## Each part that moves is one single shape with its colours painted in, so all of him costs little to draw. foe_aurelion.gd says what he does; this file only shows it.

const Boss := preload("res://tempest_body.gd")
const IVORY := Color(.80, .72, .64); const IVORY2 := Color(.66, .57, .56); const GOLD_ := Color(.80, .52, .15); const GOLD2 := Color(.55, .32, .12); const TEAL := Color(.10, .40, .47); const TEAL2 := Color(.08, .30, .40); const VOID := Color(.15, .08, .30); const VOID2 := Color(.24, .13, .45); const MAGENTA := Color(1.0, .22, .72); const PINK_ := Color(.95, .30, .62)
const HIGH := 1.7; const BIG := .90     # how high the middle of his chest is, and how large he is drawn
## the crystals of the crown, from one side to the other: colour and size
const CROWN := [[Color(.10, .78, .80), .86], [Color(.58, .28, .95), .80], [Color(1.0, .66, .14), .94], [Color(.26, .50, 1.0), 1.30], [Color(1.0, .22, .34), .94], [Color(.58, .28, .95), .80], [Color(1.0, .66, .14), .86]]
var chest: Node3D; var prism: Node3D; var swirl: Node3D; var shoulders: Array = []; var bits: Array = []; var hands: Array = []; var plates: Array = []; var skin: ShaderMaterial; var facets: Array = []; var star_: ShaderMaterial; var gold_: ShaderMaterial; var halo_: Node3D; var frame_: Node3D; var sun_: Node3D; var rays: Array = []
# what the fight asks for
var high := HIGH; var open := 0.0; var fallen := 0.0; var lights := 0; var sun := 0.0; var glare := 0.0; var look := Vector3.ZERO; var tilt := 0.0; var broken := 0; var spread := 0.0; var gather := 1.0   # gather: 0, the plates are scattered round him; 1, they are where they belong
var _t := 0.0; var _y := HIGH; var _open := 0.0; var _bow := 0.0; var _brush := {}

# --- shapes

## Something painted: it will be one shape with everything else on the same part. glow: how much it lights itself.
func put(to: Node3D, mesh: Mesh, c: Color, at := Vector3.ZERO, turn := Vector3.ZERO, size := Vector3.ONE, glow_ := 0.0) -> void:
	if not _brush.has(to): _brush[to] = []
	_brush[to].append([mesh, c, Transform3D(Basis.from_euler(turn * PI / 180.0).scaled_local(size), at), glow_])
func _bake() -> void:
	for to: Node3D in _brush:
		var v := PackedVector3Array(); var n := PackedVector3Array(); var col := PackedColorArray()
		for q: Array in _brush[to]:
			var a: Array = (q[0] as Mesh).surface_get_arrays(0); var t: Transform3D = q[2]; var nb := t.basis.inverse().transposed(); var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var c: Color = q[1]; c.a = float(q[3]) * .5
			var list: Variant = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else range(vs.size())
			for k: int in list: v.append(t * vs[k]); n.append((nb * ns[k]).normalized()); col.append(c)
		var out := []; out.resize(Mesh.ARRAY_MAX); out[Mesh.ARRAY_VERTEX] = v; out[Mesh.ARRAY_NORMAL] = n; out[Mesh.ARRAY_COLOR] = col; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out); add(to, m, skin)
	_brush.clear()

## A flat stone with sharp edges, standing up and facing -Z: its outline, how thick, and how far the front is drawn in.
static func slab_(p: Array, deep: float, in_ := .10) -> Mesh:
	var c := Vector2.ZERO; for v: Vector2 in p: c += v / p.size()
	var all: Array = []; for v: Vector2 in p: all.append(Vector3(v.x, v.y, deep * .5)); all.append(Vector3(v.x, v.y, -deep * .18)); var f := v + (c - v).normalized() * in_; all.append(Vector3(f.x, f.y, -deep * .5))
	return Boss.hull(all)
static func grown(p: Array, by: float) -> Array:
	var c := Vector2.ZERO; for v: Vector2 in p: c += v / p.size()
	return p.map(func(v: Vector2) -> Vector2: return v + (v - c).normalized() * by)
static func flip(p: Array, s: float) -> Array: return p.map(func(v: Vector2) -> Vector2: return Vector2(v.x * s, v.y))
## A plate of his armour: stone in a frame of gold.
func panel(to: Node3D, p: Array, c: Color, at := Vector3.ZERO, turn := Vector3.ZERO, deep := .34, edge := .13) -> void:
	var b := Basis.from_euler(turn * PI / 180.0); put(to, slab_(grown(p, edge), deep * .8, .05), GOLD_, at, turn); put(to, slab_(p, deep, .09), c, at + b * Vector3(0, 0, -deep * .30), turn)
## Lines of gold laid on a plate: points in the plane of the plate.
func lines_(to: Node3D, p: Array, w: float, at: Vector3, turn: Vector3, c := GOLD_) -> void:
	var b := Basis.from_euler(turn * PI / 180.0)
	for i in p.size() - 1: var q: Vector2 = p[i]; var d: Vector2 = p[i + 1] - q; var m := q + d * .5; put(to, box(d.length() + w, w, .06), c, at + b * Vector3(m.x, m.y, 0), (b * Basis(Vector3.BACK, d.angle())).get_euler() * 180.0 / PI)
static func arc_(c: Vector2, r_: float, from: float, to: float, n := 8) -> Array:
	var out: Array = []; for i in n + 1: out.append(c + Vector2.from_angle(deg_to_rad(lerpf(from, to, float(i) / n))) * r_)
	return out

# --- the build

func build(_kind: String) -> void:
	size_ = 4.6; rim = Color(.80, .74, 1.0); rim_power = .55; skin = mat(Color(.93, .88, .78)); skin.set_shader_parameter("painted", 1.0); (skin.next_pass as ShaderMaterial).set_shader_parameter("color", Color(.13, .06, .20)); (skin.next_pass as ShaderMaterial).set_shader_parameter("width", .032)
	body = joint(self, Vector3.ZERO); chest = joint(body, Vector3(0, high, 0)); eye = mat(Color(1.0, .30, .80), 1.5, false)
	_torso(); _prism(); _plates(); _head(); for s: float in [-1.0, 1.0]: _shoulder(s)
	_loose(); for s: float in [-1.0, 1.0]: _hand(s)
	_bake(); plant()

func _torso() -> void:
	put(chest, lathe([[0, -5.6], [.30, -5.0], [.75, -3.7], [1.20, -2.5], [1.80, -1.2], [2.25, .2], [2.15, 1.1], [1.45, 1.8], [.70, 2.15], [.55, 2.9], [0, 3.0]], 12, true), VOID, Vector3(0, 0, .55), Vector3.ZERO, Vector3(1, 1, .58))
	for s: float in [-1.0, 1.0]:
		# the golden brackets that hold the prism
		put(chest, Boss.tube([Vector3(.62 * s, 1.95, -.62), Vector3(1.75 * s, 1.62, -.66), Vector3(2.52 * s, 1.18, -.52), Vector3(2.66 * s, .15, -.45), Vector3(2.18 * s, -.95, -.50), Vector3(1.42 * s, -1.80, -.60)], [.17, .24, .27, .27, .25, .12], 4), GOLD_); put(chest, Boss.tube([Vector3(1.10 * s, -1.75, -.58), Vector3(1.70 * s, -1.05, -.62), Vector3(2.10 * s, -.30, -.58)], [.05, .13, .06], 4), GOLD2)
		put(chest, slab_(flip([Vector2(.10, 2.35), Vector2(.75, 2.60), Vector2(.92, 1.95), Vector2(.16, 1.42)], s), .30), GOLD_, Vector3(0, 0, -.72)); put(chest, slab_(flip([Vector2(.05, 1.72), Vector2(.42, 1.95), Vector2(.20, 1.30), Vector2(.02, .98)], s), .24), IVORY, Vector3(0, 0, -.90))
		panel(chest, flip([Vector2(1.02, 2.10), Vector2(1.55, 3.02), Vector2(2.18, 2.42), Vector2(1.86, 1.86)], s), IVORY, Vector3(0, 0, -.34), Vector3(0, -14 * s, 0), .42, .08)   # the collar
		for q: Array in [[[Vector2(2.55, 1.55), Vector2(3.30, 1.25), Vector2(3.42, .42), Vector2(2.92, .30)], 0.0], [[Vector2(2.95, .12), Vector2(3.40, .10), Vector2(3.05, -.95), Vector2(2.50, -.95)], 0.0], [[Vector2(2.42, -1.12), Vector2(2.90, -1.12), Vector2(2.22, -2.10), Vector2(1.72, -1.85)], 0.0]]: put(chest, slab_(flip(q[0], s), .55, .12), IVORY if q[0][0].y > 0 else IVORY2, Vector3(0, 0, -.05), Vector3(0, -16 * s, 0))
	swirl = joint(chest, Vector3(0, 0, .5))
	for i in 5:   # what he stands on: ribbons of the storm
		var pts_: Array = []; var w: Array = []; for k in 15: var u := k / 14.0; var a := TAU * i / 5 + u * 4.6; var r_ := lerpf(.7, 2.9, pow(u, .8)) + .15 * sin(u * 9 + i); pts_.append(Vector3(cos(a) * r_, lerpf(-4.9, -1.5, u) + .25 * sin(i * 2.0 + u * 4), sin(a) * r_ * .72)); w.append(.20 * sin(PI * clampf(u * 1.05, 0, 1)) + .01)
		put(swirl, Boss.tube(pts_, w, 4), [Color(.58, .20, .96), Color(.16, .74, .98), Color(.82, .28, .96), Color(.40, .22, .92), Color(.24, .86, .98)][i], Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1), .55)

## The core: a triangle of cut crystal standing on its point, sky on one side and magenta on the other.
func _prism() -> void:
	frame_ = joint(chest, Vector3(0, 0, -.72)); prism = joint(frame_, Vector3.ZERO); var A_ := Vector3(-1.72, 1.02, 0); var B := Vector3(1.72, 1.02, 0); var C := Vector3(0, -1.92, 0); var a := Vector3(-.82, .56, -.52); var b := Vector3(.82, .56, -.52); var c := Vector3(0, -.86, -.52); var m := Vector3(0, .08, -.60)
	for q: Array in [[[A_, B, b, a], Color(.62, .90, 1.0)], [[A_, a, c, C], Color(.92, .16, .86)], [[B, C, c, b], Color(.06, .78, .92)], [[a, m, c], Color(1.0, .50, .95)], [[b, c, m], Color(.45, .95, 1.0)], [[a, b, m], Color(.86, .96, 1.0)]]:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var p: Array = q[0]; for i in range(1, p.size() - 1): Boss._face(st, p[0], p[i], p[i + 1], Vector3(p[0].x + p[i].x + p[i + 1].x, p[0].y + p[i].y + p[i + 1].y, -3.0))
		var mt := ShaderMaterial.new(); mt.shader = BODY; mt.set_shader_parameter("rim_power", 0.0); mats["facet%d" % facets.size()] = mt; add(prism, st.commit(), mt); facets.append([mt, q[1]])
	for q: Array in [[Vector2(-1.90, 1.12), Vector2(1.90, 1.12)], [Vector2(1.90, 1.12), Vector2(0, -2.16)], [Vector2(0, -2.16), Vector2(-1.90, 1.12)]]: put(frame_, Boss.tube([Vector3(q[0].x, q[0].y, .02), Vector3(q[1].x, q[1].y, .02)], [.13, .13], 4), GOLD_)
	star_ = mat(Color(1.0, .92, .66), 1.4, false); sun_ = joint(prism, Vector3(0, .08, -.62)); add(sun_, ball(.30, 12), star_); gold_ = mat(Color(1.0, .57, .11), .5, false); halo_ = joint(sun_, Vector3(0, 0, .06)); add(halo_, lathe([[0, -.05], [.40, -.05], [.40, 0], [0, 0]], 20, true), gold_, Vector3.ZERO, Vector3(90, 0, 0)); add(halo_, lathe([[.50, -.04], [.57, -.04], [.57, .02], [.50, .02]], 24, true), gold_, Vector3.ZERO, Vector3(90, 0, 0)); for i in 2: add(sun_, lathe([[0, -1.05], [.09, 0], [0, 1.05]], 4, true), star_, Vector3.ZERO, Vector3(0, 0, 90 * i), Vector3(1, 1, .5))
	for i in 12: var j := joint(sun_, Vector3.ZERO); j.rotation.z = TAU * i / 12; add(j, Boss.hull([Vector3(-.13, .46, 0), Vector3(.13, .46, 0), Vector3(0, .46, .05), Vector3(0, .92 + (.34 if i % 2 == 0 else 0.0), 0)]), gold_); rays.append(j)

## Six plates of ivory that lie over it. Each can be broken off.
func _plates() -> void:
	for q: Array in [[Vector2(-2.10, 1.36), Vector2(-.80, 1.36), Vector2(-.62, .46), Vector2(-1.55, .18)], [Vector2(-.66, 1.40), Vector2(.66, 1.40), Vector2(.50, .46), Vector2(0, .20), Vector2(-.50, .46)], [Vector2(2.10, 1.36), Vector2(.80, 1.36), Vector2(.62, .46), Vector2(1.55, .18)], [Vector2(-1.48, .06), Vector2(-.56, .32), Vector2(-.09, .08), Vector2(-.09, -.98), Vector2(-.80, -1.04)], [Vector2(1.48, .06), Vector2(.56, .32), Vector2(.09, .08), Vector2(.09, -.98), Vector2(.80, -1.04)], [Vector2(-.76, -1.16), Vector2(.76, -1.16), Vector2(0, -2.42)]]:
		var c := Vector2.ZERO; for v: Vector2 in q: c += v / q.size()
		var j := joint(chest, Vector3(c.x, c.y, -1.50)); j.set_meta("rest", j.position); var p := q.map(func(v: Vector2) -> Vector2: return (v - c) * .96); panel(j, p, IVORY if plates.size() != 1 else TEAL, Vector3.ZERO, Vector3.ZERO, .36, .05); plates.append(j)
		if plates.size() == 2: put(j, lathe([[0, -.26], [.17, 0], [0, .26]], 4, true), MAGENTA, Vector3(0, .02, -.30), Vector3.ZERO, Vector3(1, 1, .5), .7); lines_(j, [Vector2(-.44, .34), Vector2(0, -.42), Vector2(.44, .34)], .06, Vector3(0, .02, -.27), Vector3.ZERO)
		elif plates.size() == 6: put(j, lathe([[0, -.30], [.15, 0], [0, .30]], 4, true), GOLD_, Vector3(0, .10, -.28), Vector3.ZERO, Vector3(1, 1, .4))

func _head() -> void:
	head = joint(chest, Vector3(0, 3.62, -.42)); head.scale = Vector3.ONE * 1.18
	put(head, Boss.hull([Vector3(-.62, .70, -.12), Vector3(.62, .70, -.12), Vector3(-.70, .1, 0), Vector3(.70, .1, 0), Vector3(-.36, -.72, -.10), Vector3(.36, -.72, -.10), Vector3(0, -1.0, -.12), Vector3(0, .35, -.56), Vector3(0, -.40, -.56), Vector3(-.5, .1, .5), Vector3(.5, .1, .5), Vector3(0, .9, .4)]), VOID)
	put(head, Boss.hull([Vector3(-.88, .62, -.10), Vector3(.88, .62, -.10), Vector3(-.74, 1.12, -.10), Vector3(.74, 1.12, -.10), Vector3(0, 1.42, -.12), Vector3(0, .26, -.74), Vector3(-.46, .72, -.58), Vector3(.46, .72, -.58), Vector3(0, 1.10, -.60), Vector3(-.72, .74, .62), Vector3(.72, .74, .62), Vector3(0, 1.25, .60)]), IVORY)
	put(head, Boss.hull([Vector3(-.15, 1.02, -.62), Vector3(.15, 1.02, -.62), Vector3(0, .16, -.84), Vector3(0, 1.66, -.42), Vector3(-.10, 1.2, -.3), Vector3(.10, 1.2, -.3)]), GOLD_); put(head, lathe([[0, -.20], [.12, 0], [0, .20]], 4, true), MAGENTA, Vector3(0, .84, -.76), Vector3.ZERO, Vector3(1, 1, .6), .8)
	for s: float in [-1.0, 1.0]:
		put(head, Boss.hull(Boss.pts([Vector3(.60, .70, -.40), Vector3(.98, .72, .05), Vector3(.96, .05, .02), Vector3(.72, .02, -.44), Vector3(.52, -.66, -.38), Vector3(.72, -.62, -.08), Vector3(.22, -1.12, -.36), Vector3(.34, -1.06, -.12), Vector3(.86, .30, -.34)], s)), IVORY)
		put(head, Boss.tube([Vector3(.56 * s, .52, -.52), Vector3(.62 * s, 0, -.54), Vector3(.42 * s, -.64, -.46), Vector3(.12 * s, -1.12, -.42)], [.05, .06, .06, .02], 4), GOLD_)
		put(head, Boss.hull(Boss.pts([Vector3(.62, .92, -.36), Vector3(.98, .80, -.02), Vector3(.74, .84, .32), Vector3(.60, 1.15, 0), Vector3(1.40, 1.46, -.18), Vector3(1.26, 1.94, -.10)], s)), IVORY); put(head, Boss.tube([Vector3(.66 * s, .86, -.42), Vector3(1.14 * s, 1.10, -.30), Vector3(1.36 * s, 1.50, -.20), Vector3(1.26 * s, 1.98, -.10)], [.05, .08, .07, 0.0], 4), GOLD_)
		put(head, Boss.hull(Boss.pts([Vector3(.22, 1.12, -.38), Vector3(.56, 1.02, -.30), Vector3(.40, 1.05, .2), Vector3(.56, 1.86, -.12)], s)), IVORY2)
		add(head, Boss.hull(Boss.pts([Vector3(.10, .02, -.66), Vector3(.50, .27, -.55), Vector3(.52, .14, -.54), Vector3(.20, -.06, -.66), Vector3(.30, .10, -.70)], s)), eye)
	lines_(head, [Vector2(.18, 1.02), Vector2(.36, .84), Vector2(.28, .72), Vector2(.52, .56)], .05, Vector3(0, .02, -.68), Vector3(0, 0, 0), GOLD_.lightened(.2))

## Great plates over each shoulder: ivory, then teal with a map of the stars in gold, then a blade.
func _shoulder(s: float) -> void:
	var j := joint(chest, Vector3(4.15 * s, 1.75, -.10)); j.set_meta("rest", j.position); j.set_meta("side", s); shoulders.append(j); var t := Vector3(-12, -20 * s, 9 * s)
	put(j, Boss.hull(Boss.pts([Vector3(-1.5, .75, -.40), Vector3(-1.7, -.35, -.30), Vector3(1.0, 1.0, -.35), Vector3(1.4, -.55, -.30), Vector3(-1.4, .8, .7), Vector3(-1.5, -.2, .8), Vector3(1.0, 1.0, .7), Vector3(1.35, -.4, .7), Vector3(0, 1.25, 0)], s)), VOID2)
	panel(j, flip([Vector2(-1.95, .92), Vector2(-.92, 1.30), Vector2(-.78, -.42), Vector2(-1.60, -.62)], s), IVORY, Vector3(0, 0, -.42), Vector3(-12, 6 * s, 9 * s), .46, .10)
	panel(j, flip([Vector2(-.70, 1.38), Vector2(.98, 1.46), Vector2(1.30, .30), Vector2(1.10, -.66), Vector2(-.60, -.52)], s), TEAL, Vector3(0, 0, -.62), t, .44, .20)
	var c := Vector2(.38 * s, .46); for q: Array in [[.62, 0.0, 360.0, 16], [.30, 0.0, 360.0, 10]]: lines_(j, arc_(c, q[0], q[1], q[2], q[3]), .05, Vector3(0, 0, -.62) + Basis.from_euler(t * PI / 180) * Vector3(0, 0, -.36), t)
	for q: Array in [[Vector2(-.5, .9), Vector2(.10, .60)], [Vector2(.38, 1.08), Vector2(.38, 1.34)], [Vector2(.98, .46), Vector2(1.18, .40)], [Vector2(-.42, -.30), Vector2(.10, .10), Vector2(.38, -.16), Vector2(.86, -.46)], [Vector2(.16, .46), Vector2(.60, .46)], [Vector2(.38, .24), Vector2(.38, .68)]]: lines_(j, flip(q, s), .05, Vector3(0, 0, -.62) + Basis.from_euler(t * PI / 180) * Vector3(0, 0, -.36), t)
	put(j, Boss.hull(Boss.pts([Vector3(1.05, .95, -.55), Vector3(1.40, -.62, -.40), Vector3(1.15, .9, .5), Vector3(1.40, -.5, .5), Vector3(1.75, -.10, -.35), Vector3(1.62, .55, -.42), Vector3(2.95, 2.30, .10), Vector3(1.55, 1.30, 0)], s)), IVORY); put(j, Boss.tube([Vector3(1.46 * s, -.72, -.44), Vector3(1.82 * s, -.08, -.40), Vector3(2.30 * s, 1.02, -.22), Vector3(3.10 * s, 2.55, .10)], [.11, .15, .12, 0.0], 4), GOLD_)
	put(j, Boss.hull(Boss.pts([Vector3(-.60, 1.42, -.55), Vector3(1.0, 1.52, -.55), Vector3(-.5, 1.30, .5), Vector3(1.0, 1.35, .5), Vector3(-.2, 1.86, -.2), Vector3(.9, 1.95, -.1)], s)), IVORY2)

## What floats round him: shards that belong to an arm that is not there any more.
func _loose() -> void:
	for q: Array in [[Vector3(3.35, .15, -.35), .62, 20.0], [Vector3(4.55, .20, -.30), .74, -14.0], [Vector3(5.45, .50, -.10), .52, 34.0], [Vector3(3.95, -.80, -.20), .58, -30.0], [Vector3(4.90, -.95, 0), .44, 12.0], [Vector3(2.75, 3.10, 0), .46, 40.0], [Vector3(5.7, 3.4, .2), .34, 10.0], [Vector3(3.05, -2.35, 0), .42, 24.0], [Vector3(1.30, -2.90, -.3), .36, -20.0]]:
		for s: float in [-1.0, 1.0]:
			var j := joint(chest, Vector3(q[0].x * s, q[0].y, q[0].z)); j.set_meta("rest", j.position); j.rotation_degrees.z = q[2] * s; j.set_meta("turn", j.rotation); var k: float = q[1]
			put(j, slab_(flip([Vector2(-.55, .82), Vector2(.42, 1.0), Vector2(.62, -.30), Vector2(.10, -1.05), Vector2(-.50, -.45)], s).map(func(v: Vector2) -> Vector2: return v * k), .52 * k, .14 * k), IVORY if bits.size() % 3 else IVORY2, Vector3.ZERO, Vector3(0, -12 * s, 0)); if k > .5: put(j, slab_(flip([Vector2(-.60, .88), Vector2(.46, 1.08), Vector2(.50, .72), Vector2(-.58, .52)], s).map(func(v: Vector2) -> Vector2: return v * k), .60 * k, .05), GOLD_, Vector3.ZERO, Vector3(0, -12 * s, 0))
			bits.append(j)

# --- the hands

## Fingers point to -Z, the back of the hand is up. s: which side of him it belongs to, so the thumb points inwards.
func _hand(s: float) -> void:
	var root := joint(self, Vector3.ZERO); root.top_level = true; var g := joint(root, Vector3.ZERO); g.scale = Vector3.ONE * 1.28; var H := {"root": root, "grip": g, "side": s, "fingers": [], "curl": .4, "spread": .3, "_c": .4, "_s": .3, "hot": 0.0}
	put(g, Boss.hull([Vector3(-.98, -.30, -.90), Vector3(.98, -.30, -.90), Vector3(-1.02, .28, -.86), Vector3(1.02, .28, -.86), Vector3(-.62, -.34, .92), Vector3(.62, -.34, .92), Vector3(-.66, .34, .92), Vector3(.66, .34, .92), Vector3(-1.0, -.32, .1), Vector3(1.0, -.32, .1)]), PINK_.darkened(.25), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, .20)
	put(g, Boss.hull([Vector3(-1.06, .16, -.94), Vector3(1.06, .16, -.94), Vector3(-.94, .52, -.84), Vector3(.94, .52, -.84), Vector3(-.74, .16, .90), Vector3(.74, .16, .90), Vector3(-.60, .62, .70), Vector3(.60, .62, .70), Vector3(-1.10, .10, .0), Vector3(1.10, .10, .0), Vector3(0, .70, -.30)]), IVORY)   # the back of the hand
	put(g, slab_([Vector2(-.42, .60), Vector2(.42, .60), Vector2(.56, -.35), Vector2(0, -.80), Vector2(-.56, -.35)], .20, .06), TEAL, Vector3(0, .70, -.05), Vector3(-93, 0, 0)); lines_(g, [Vector2(-.42, .60), Vector2(.42, .60), Vector2(.56, -.35), Vector2(0, -.80), Vector2(-.56, -.35), Vector2(-.42, .60)], .09, Vector3(0, .80, -.05), Vector3(-93, 0, 0))
	var glow_ := ShaderMaterial.new(); glow_.shader = BODY; glow_.set_shader_parameter("color", Color(1.0, .30, .70)); glow_.set_shader_parameter("rim_power", 0.0); mats["rune%d" % hands.size()] = glow_; H.glow = glow_; var rune := joint(g, Vector3(0, -.38, -.05)); H.rune = rune   # the sign in its palm
	for q: Array in [[.86, .80], [.62, .57], [.24, .16]]: add(rune, lathe([[q[0], -.02], [q[1], -.05], [q[1], 0.0], [q[0], 0.0]], 24, true), glow_)
	for i in 3: add(rune, box(.05, .03, 1.24), glow_, Vector3(0, -.02, 0), Vector3(0, 60 * i, 0))
	for i in 4:
		var x := -.75 + i * .5; var k: float = [.90, 1.04, 1.0, .84][i] if s > 0 else [.84, 1.0, 1.04, .90][i]; _finger(g, H, Vector3(x, .06, -.92), -x * 14.0, k, 3, .44)
	_finger(g, H, Vector3(-.94 * s, -.02, .20), 62.0 * s, .92, 2, .46)
	# the cuff: it stands away from the hand, with a blade on top
	var c := joint(g, Vector3(0, .10, 1.62)); H.cuff = c
	put(c, Boss.hull([Vector3(-.80, -.62, -.55), Vector3(.80, -.62, -.55), Vector3(-.86, .62, -.55), Vector3(.86, .62, -.55), Vector3(-1.22, -.86, .80), Vector3(1.22, -.86, .80), Vector3(-1.22, .92, .80), Vector3(1.22, .92, .80), Vector3(0, .95, -.45), Vector3(0, 1.30, .80), Vector3(-1.4, 0, .75), Vector3(1.4, 0, .75)]), IVORY)
	put(c, Boss.tube(_ring_pts(.92, -.55), _same(.14, 9), 4), GOLD_); put(c, Boss.tube(_ring_pts(1.42, .80), _same(.18, 9), 4), GOLD_)
	put(c, slab_([Vector2(-.62, .60), Vector2(.62, .60), Vector2(.44, -.62), Vector2(-.44, -.62)], .16, .05), TEAL, Vector3(0, 1.10, .14), Vector3(-101, 0, 0)); lines_(c, arc_(Vector2(0, .10), .36, 0, 360, 12), .06, Vector3(0, 1.20, .14), Vector3(-101, 0, 0)); lines_(c, [Vector2(-.5, -.45), Vector2(0, .10), Vector2(.5, -.45)], .06, Vector3(0, 1.20, .14), Vector3(-101, 0, 0))
	put(c, Boss.hull([Vector3(-.10, 1.05, -.35), Vector3(.10, 1.05, -.35), Vector3(-.16, 1.2, .8), Vector3(.16, 1.2, .8), Vector3(0, 2.05, 1.30), Vector3(0, 1.75, .75)]), GOLD_)
	for q: Array in [[Vector3(1.15 * s, .55, 1.55), .42], [Vector3(-.75 * s, .95, 1.75), .34], [Vector3(.35, -.55, 1.80), .36]]: put(c, slab_([Vector2(-.5, .7), Vector2(.45, .8), Vector2(.55, -.4), Vector2(0, -.8), Vector2(-.45, -.3)].map(func(v: Vector2) -> Vector2: return v * float(q[1])), .3, .08), IVORY2, q[0], Vector3(40, 60 * q[1], 20))
	hands.append(H)
static func _ring_pts(r_: float, z: float) -> Array:
	var p: Array = []; for k in 9: var a := TAU * (k + .5) / 8; p.append(Vector3(cos(a) * r_, sin(a) * r_ * .84 + .06, z))
	return p
static func _same(w: float, n: int) -> Array:
	var p: Array = []; for k in n: p.append(w)
	return p

func _finger(to: Node3D, H: Dictionary, at: Vector3, fan: float, k: float, n: int, w: float) -> void:
	var at_ := at; var from := to; var chain: Array = []
	for i in n:
		var l: float = ([.98, .80, .74] if n == 3 else [.92, .86])[i] * k; var t := w * (1.0 - i * .05); var j := joint(from, at_); chain.append(j); if i == 0: j.rotation_degrees.y = fan; j.set_meta("fan", j.rotation.y)
		put(j, ball(t * .50, 8), PINK_, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, .95, .95), .55)
		put(j, Boss.hull([Vector3(-t * .50, -t * .46, -.17), Vector3(t * .50, -t * .46, -.17), Vector3(-t * .50, t * .52, -.17), Vector3(t * .50, t * .52, -.17), Vector3(-t * .56, -t * .50, -l * .55), Vector3(t * .56, -t * .50, -l * .55), Vector3(-t * .56, t * .58, -l * .55), Vector3(t * .56, t * .58, -l * .55), Vector3(-t * .42, -t * .40, -l * .96), Vector3(t * .42, -t * .40, -l * .96), Vector3(-t * .42, t * .44, -l * .96), Vector3(t * .42, t * .44, -l * .96)] if i < n - 1 else [Vector3(-t * .50, -t * .46, -.17), Vector3(t * .50, -t * .46, -.17), Vector3(-t * .50, t * .52, -.17), Vector3(t * .50, t * .52, -.17), Vector3(-t * .50, -t * .46, -l * .85), Vector3(t * .50, -t * .46, -l * .85), Vector3(-t * .50, t * .40, -l * .85), Vector3(t * .50, t * .40, -l * .85), Vector3(-t * .28, -t * .30, -l * 1.12), Vector3(t * .28, -t * .30, -l * 1.12), Vector3(-t * .28, t * .12, -l * 1.12), Vector3(t * .28, t * .12, -l * 1.12)]), IVORY)
		put(j, box(t * 1.26, t * 1.24, .16), GOLD_, Vector3(0, t * .03, -.24)); if i == 0 and n == 3: put(j, Boss.hull([Vector3(-t * .3, t * .5, -.2), Vector3(t * .3, t * .5, -.2), Vector3(-t * .2, t * .5, -l * .7), Vector3(t * .2, t * .5, -l * .7), Vector3(0, t * .85, -.32)]), GOLD_)
		at_ = Vector3(0, 0, -l); from = j
	H.fingers.append(chain)

# --- how he moves

func warm() -> void: for h: Node3D in plates: h.visible = true
func plant() -> void: for i in 2: hands[i].root.global_transform = rest_hand(i)
func core_at() -> Vector3: return prism.global_transform * Vector3(0, .08, -.7)
func palm_at(i: int) -> Vector3: return (hands[i].grip as Node3D).global_transform * Vector3(0, -.45, -.05)
func plate_at(i: int) -> Vector3: return (plates[i] as Node3D).global_position
## Where a crystal of the crown belongs.
func crown(i: int) -> Transform3D:
	var a := deg_to_rad(-63.0 + 21.0 * i); var k := 1.0 + .05 * sin(_t * 1.6 + i * .9) + spread * .35; var p := Vector3(sin(a) * 3.25, 1.05 + cos(a) * 2.35, .25) * k * BIG; return head.global_transform.orthonormalized() * Transform3D(Basis(Vector3.BACK, -a), p)
## Beside him, open and at ease.
func rest_hand(i: int) -> Transform3D:
	var s: float = hands[i].side; var w := _t * 1.1 + i * 1.7; var p := Vector3(6.6 * s, _y + 1.2 + .28 * sin(w), -1.6 + .2 * cos(w * .7)); var b := Basis.from_euler(Vector3(deg_to_rad(30) + .05 * sin(w * .8), deg_to_rad(-16 * s), deg_to_rad(12 * s) + .05 * cos(w))); return global_transform.orthonormalized() * Transform3D(b, p)

func pose(dt: float, vel: Vector3, _coil := 0.0, _tumble := 0.0) -> void:
	_spring(dt); _t += dt; var a := 1.0 - exp(-dt * 7.0) if dt > 0 else 1.0; _open = move_toward(_open, open, dt * (5.0 if open > _open else 2.4)); _bow = lerpf(_bow, fallen, 1.0 - exp(-dt * (9.0 if fallen > _bow else 4.0))) if dt > 0 else fallen; _squash = move_toward(_squash, 0, dt * 5)
	_y = lerpf(_y, high + .16 * sin(_t * 1.25), a); chest.position = Vector3(0, _y - _bow * .30, -_bow * 2.0); var v := vel.rotated(Vector3.UP, -rotation.y); chest.rotation = chest.rotation.lerp(Vector3(-.40 * _bow - tilt - v.z * .02, 0, -v.x * .035 + .07 * _bow + .012 * sin(_t * .9)) + _lean * .16, a); chest.scale = Vector3.ONE * BIG * (1 + _squash * .03)
	var d := look.rotated(Vector3.UP, -rotation.y) if look != Vector3.ZERO else Vector3.FORWARD; head.rotation = head.rotation.lerp(Vector3(-.16 - _bow * .35 + .02 * sin(_t * 1.4), clampf(atan2(-d.x, -d.z), -.5, .5) * (1 - _bow), .22 * _bow), a); eye.set_shader_parameter("glow", (1.5 + glare * 1.2) * (1.0 - _bow * .8)); eye.set_shader_parameter("color", Color(1.0, .30, .80).lerp(Color(1.0, .80, .36), sun))
	swirl.rotation.y -= dt * (.7 + glare * 1.6 + sun * .8); swirl.scale = Vector3(1, 1.0 + .06 * sin(_t * 2.0), 1)
	for i in shoulders.size(): var j: Node3D = shoulders[i]; var s: float = j.get_meta("side"); j.position = (j.get_meta("rest") as Vector3) + Vector3(s * (spread * .7 + .05 * sin(_t * 1.3 + i)), .10 * sin(_t * 1.25 + .7) - _bow * .35 + spread * .25, 0); j.rotation = Vector3(0, 0, s * (.04 * sin(_t * 1.25 + .4) - _bow * .20 + spread * .12))
	for i in bits.size(): var j: Node3D = bits[i]; var w := _t * (.8 + .05 * (i % 5)) + i * 1.3; j.position = (j.get_meta("rest") as Vector3) * (1.0 + spread * .22 + sun * .10) + Vector3(sin(w) * .07, sin(w * 1.3) * .12, cos(w) * .06) * (1 + sun); j.rotation = (j.get_meta("turn") as Vector3) + Vector3(.08 * sin(w), .10 * cos(w * .8), .07 * sin(w * 1.1)) * (1 + sun * 1.5)
	# the core: quiet behind the plates, blazing when it is open, and in the end a little sun
	var hot := maxf(_open, sun); var beat := .5 + .5 * sin(_t * (11.0 if open > 0 else 3.0)); for q: Array in facets: q[0].set_shader_parameter("color", (q[1] as Color).lerp(Color(1.0, .70, .20), .42 * _open + .62 * sun)); q[0].set_shader_parameter("glow", .30 + hot * (.10 + .14 * beat))
	star_.set_shader_parameter("color", Color(1.0, .95, .80).lerp(Color(1.0, .80, .34), .35 + .3 * sun)); star_.set_shader_parameter("glow", lerpf(.7 + hot * (.7 + .4 * beat), .55 + .12 * beat, sun)); gold_.set_shader_parameter("glow", .30 + .12 * beat); halo_.scale = Vector3.ONE * (.001 + sun); sun_.scale = Vector3.ONE * (.62 + _open * (.45 + .10 * beat) * (1.0 - sun) + sun * (1.75 + .10 * beat)); sun_.rotation.z += dt * (.4 + sun * .5); sun_.position.z = -.62 - sun * .35; for i in rays.size(): (rays[i] as Node3D).scale = Vector3.ONE * (0.001 + sun * (1.0 + .16 * sin(_t * 5.0 + i * 2.1))); prism.scale = Vector3.ONE * (1.0 + _open * .05 * beat + sun * .12)
	for i in plates.size(): var j: Node3D = plates[i]; var far := pow(1.0 - clampf(gather * 1.5 - i * .1, 0, 1), 2.0); var out: Vector3 = j.get_meta("rest"); j.position = out + Vector3(out.x * 2.2, out.y * 1.4 + 1.0, -2.4) * far + Vector3(0, .02 * sin(_t * 2 + i), -.03 * sin(_t * 1.7 + i * 2)); j.rotation = Vector3(far * 5.0, far * (3.0 if i % 2 else -3.0), far * 2.0)
	for H: Dictionary in hands:
		var k := 1.0 - exp(-dt * 16.0) if dt > 0 else 1.0; H._c = lerpf(H._c, H.curl, k); H._s = lerpf(H._s, H.spread, k); var g: ShaderMaterial = H.glow; g.set_shader_parameter("glow", .25 + float(H.hot) * 1.5); (H.rune as Node3D).rotation.y += dt * (.5 + float(H.hot) * 6.0); (H.rune as Node3D).scale = Vector3.ONE * (1.0 + float(H.hot) * .12)
		for f in H.fingers.size(): var chain: Array = H.fingers[f]; var thumb: bool = f == 4; for i in chain.size(): var j: Node3D = chain[i]; j.rotation.x = -float(H._c) * ([.75, 1.05, .80][i] if not thumb else [.40, .55][i]) - .04 * sin(_t * 1.6 + f * .8 + i); if i == 0: j.rotation.y = float(j.get_meta("fan")) * (float(H._s) * 1.6 + .2 if not thumb else 1.0 - .35 * float(H._c))
	return
