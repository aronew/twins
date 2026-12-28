extends "res://rig.gd"
## The body of Bramble: an old tortoise with a small island growing on its back. Forward is -Z, and it is built at full size.
## foe_bramble.gd says what it does; this file only shows it.

const Shape := preload("res://tempest_body.gd")
const ROCK := Color(.37, .28, .50); const ROCK2 := Color(.27, .20, .40); const SKIN := Color(.15, .43, .43); const SKIN2 := Color(.09, .29, .33); const CREAM := Color(.74, .66, .50); const MOSS := Color(.60, .47, .08); const MOSS2 := Color(.44, .36, .08); const LEAF := Color(.82, .24, .34); const LEAF2 := Color(.96, .42, .44); const TRUNK := Color(.42, .24, .30); const AMBER := Color(.96, .54, .16); const WATER := Color(.42, .86, .98)
const HIGH := 1.10                    # how high the middle of its shell is
var torso: Node3D; var neck: Node3D; var jaw: Node3D; var paws: Array = []; var stub: Node3D; var tree: Node3D; var blobs: Array = []; var plates: Array = []; var studs: Array = []; var gold: ShaderMaterial; var gold2: ShaderMaterial
# what the fight asks for
var tuck := 0.0; var whirl := 0.0; var flip := 0.0; var gape := 0.0; var rear := 0.0; var look := Vector3.ZERO; var lights := 0; var open := 0.0; var sway := 0.0
var on_step: Callable
var _t := 0.0; var _tuck := 0.0; var _flip := 0.0; var _rear := 0.0; var _was_down := [true, true, true, true]; var _sway := Vector3.ZERO; var _sway_v := Vector3.ZERO

func build(_kind: String) -> void:
	size_ = 2.2; body = joint(self, Vector3.ZERO); torso = joint(body, Vector3(0, HIGH, 0)); eye = mat(Color(1, .50, .08), 1.5)
	_shell_(); _island(); _head_(); _paws(); _belly(); weld()
	for m: ShaderMaterial in mats.values(): if m.next_pass: (m.next_pass as ShaderMaterial).set_shader_parameter("width", .028)

func _holder(to: Node3D) -> Node3D: var h := joint(to, Vector3.ZERO); plates.append(h); return h

func _shell_() -> void:
	var rock := mat(ROCK); var dark := mat(ROCK2); var cream := mat(CREAM)
	add(torso, lathe([[0, -.50], [1.25, -.50], [1.92, -.28], [2.02, .02], [1.80, .44], [1.44, .86], [0, 1.0]], 12, true), dark, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1.12))
	var on := _holder(torso)
	for i in 12:   # a wall of broad stones all the way round, each with a pale lower lip
		var a := TAU * (i + .5) / 12; var big := 1.0 + .10 * sin(i * 2.7); var w := .50 * big
		add(on, Shape.hull([Vector3(-w, -.16, 1.96), Vector3(w, -.16, 1.96), Vector3(-w * 1.02, .26, 2.16), Vector3(w * 1.02, .26, 2.16), Vector3(-w * .74, .92 * big, 1.66), Vector3(w * .74, .92 * big, 1.66), Vector3(-w * .5, .98 * big, 1.36), Vector3(w * .5, .98 * big, 1.36), Vector3(-w * .8, -.1, 1.6), Vector3(w * .8, -.1, 1.6)]), rock if i % 2 else mat(ROCK.lerp(ROCK2, .45))).transform = Transform3D(Basis(Vector3.UP, a).scaled(Vector3(1, 1, 1.10)), Vector3.ZERO)
		add(on, Shape.hull([Vector3(-w * .98, -.30, 1.90), Vector3(w * .98, -.30, 1.90), Vector3(-w * 1.02, -.06, 2.12), Vector3(w * 1.02, -.06, 2.12), Vector3(-w * .9, -.05, 1.7), Vector3(w * .9, -.05, 1.7), Vector3(-w * .5, -.34, 1.7), Vector3(w * .5, -.34, 1.7)]), cream).transform = Transform3D(Basis(Vector3.UP, a).scaled(Vector3(1, 1, 1.10)), Vector3.ZERO)

## Grass, a tree, a cluster of crystals, an old stone lantern and a small waterfall.
func _island() -> void:
	var grass := mat(MOSS); var grass2 := mat(MOSS2); var trunk := mat(TRUNK); var amber := mat(AMBER, .30)
	add(torso, lathe([[1.30, .74], [1.70, .84], [1.74, 1.00], [1.42, 1.16], [.70, 1.30], [0, 1.34]], 11, true), grass, Vector3.ZERO, Vector3(0, 11, 0), Vector3(1, 1, 1.12)); add(torso, lathe([[1.2, .62], [1.62, .72], [1.66, .86], [1.3, .9]], 11, true), grass2, Vector3.ZERO, Vector3(0, 11, 0), Vector3(1, 1, 1.12))
	for i in 26:   # tufts of grass
		var a := i * 2.4; var l := .62 + 1.0 * fmod(i * .37, 1.0); for k in 3: add(torso, spike(.10, .34 + .20 * fmod(i * .61 + k * .3, 1.0), 4), grass if (i + k) % 3 else grass2, Vector3(cos(a) * l + (k - 1) * .09, 1.20 - l * .10, sin(a) * l * 1.1), Vector3(sin(a) * 18, i * 40, -cos(a) * 18 - (k - 1) * 20), Vector3(1, 1, .6))
	tree = joint(torso, Vector3(.28, 1.24, .42)); add(tree, Shape.tube([Vector3(0, -.2, 0), Vector3(-.10, .45, .04), Vector3(.10, 1.0, .02), Vector3(.02, 1.55, -.06), Vector3(-.16, 2.0, -.02)], [.30, .21, .17, .13, .08], 7), trunk); add(tree, Shape.tube([Vector3(.08, .95, .02), Vector3(.55, 1.30, .08), Vector3(.86, 1.62, .02)], [.12, .09, .05], 6), trunk); add(tree, Shape.tube([Vector3(-.02, .62, .02), Vector3(-.55, 1.02, -.12), Vector3(-.80, 1.34, -.18)], [.11, .08, .05], 6), trunk)
	for q: Array in [[-.14, 2.28, -.06, .74, 0], [.86, 1.86, .06, .58, 1], [-.84, 1.62, -.20, .56, 0], [.34, 2.02, .44, .52, 1], [.22, 2.62, -.18, .48, 1], [-.52, 2.12, .34, .46, 0]]:
		var j := joint(tree, Vector3(q[0], q[1], q[2])); var r_: float = q[3]; add(j, lathe([[0, -r_ * .55], [r_ * .72, -r_ * .42], [r_, 0], [r_ * .80, r_ * .46], [0, r_ * .72]], 8, true), mat(LEAF)); add(j, lathe([[0, 0], [r_ * .62, .02], [r_ * .46, r_ * .34], [0, r_ * .50]], 7, true), mat(LEAF2), Vector3(-.08, r_ * .34, -.06)); blobs.append(j)
	for q: Array in [[-.95, .55, .62, 0, 10], [-1.18, .22, .40, 14, 24], [-.72, .80, .36, -20, -8]]: add(torso, lathe([[0, -.1], [.17, 0], [.15, q[2]], [0, q[2] * 1.5]], 5, true), amber, Vector3(q[0], 1.10, q[1]), Vector3(q[3], 0, q[4]))
	var stone := mat(Color(.62, .56, .70)); add(torso, box(.30, .10, .30), stone, Vector3(-.62, 1.32, -.72)); add(torso, box(.13, .34, .13), stone, Vector3(-.62, 1.52, -.72)); add(torso, box(.26, .20, .26), eye, Vector3(-.62, 1.78, -.72)); add(torso, lathe([[0, 0], [.32, 0], [.26, .08], [.06, .22], [0, .24]], 4, true), stone, Vector3(-.62, 1.88, -.72), Vector3(0, 45, 0))
	var fall := mat(WATER, .45, false); add(torso, box(.42, .05, .75), fall, Vector3(1.02, 1.17, -.42), Vector3(0, 62, -7)); add(torso, box(.40, 1.02, .06), fall, Vector3(1.66, .66, -.76), Vector3(-34, 62, 0), Vector3(1, 1, 1))

func _head_() -> void:
	var skin := mat(SKIN); var dark := mat(SKIN2); var cream := mat(CREAM); neck = joint(torso, Vector3(0, -.05, -1.75))
	add(neck, lathe([[.44, .3], [.42, 0], [.36, -.5], [.32, -.9]], 9, true), dark, Vector3.ZERO, Vector3(90, 0, 0)); for i in 2: add(neck, lathe([[.36, -.08], [.44 - i * .04, 0], [.36, .08]], 9, true), skin, Vector3(0, 0, -.28 - i * .32), Vector3(90, 0, 0))
	head = joint(neck, Vector3(0, .14, -.92)); add(head, Shape.hull(Shape.pts([Vector3(-.46, .10, .28), Vector3(.46, .10, .28), Vector3(-.52, .10, -.18), Vector3(.52, .10, -.18), Vector3(-.36, .46, .18), Vector3(.36, .46, .18), Vector3(-.34, .40, -.30), Vector3(.34, .40, -.30), Vector3(-.26, .12, -.78), Vector3(.26, .12, -.78), Vector3(0, .26, -.80), Vector3(-.30, -.10, .22), Vector3(.30, -.10, .22), Vector3(-.36, -.04, -.40), Vector3(.36, -.04, -.40)])), skin)
	add(head, Shape.hull([Vector3(-.28, .13, -.62), Vector3(.28, .13, -.62), Vector3(0, .30, -.66), Vector3(-.16, .02, -.92), Vector3(.16, .02, -.92), Vector3(0, -.22, -.98), Vector3(-.22, -.06, -.60), Vector3(.22, -.06, -.60)]), cream)   # the beak
	jaw = joint(head, Vector3(0, -.08, .10)); add(jaw, Shape.hull([Vector3(-.30, .02, .08), Vector3(.30, .02, .08), Vector3(-.32, .02, -.50), Vector3(.32, .02, -.50), Vector3(0, .02, -.86), Vector3(-.18, -.18, -.02), Vector3(.18, -.18, -.02), Vector3(0, -.16, -.58)]), dark)
	for s: float in [-1.0, 1.0]:
		add(head, ball(.12, 8), eye, Vector3(.40 * s, .24, -.32), Vector3.ZERO, Vector3(.7, 1, 1)); add(head, Shape.hull(Shape.pts([Vector3(.22, .34, -.52), Vector3(.56, .34, -.34), Vector3(.52, .42, .02), Vector3(.22, .52, -.10), Vector3(.30, .46, -.44), Vector3(.50, .27, -.20)], s)), mat(ROCK)); add(head, spike(.12, .50, 5), mat(AMBER, .30), Vector3(.30 * s, .44, .10), Vector3(38, 0, -20 * s)); add(head, spike(.08, .30, 5), mat(AMBER, .30), Vector3(.44 * s, .30, .22), Vector3(48, 0, -46 * s))
	for i in 3: add(jaw, spike(.09, .34, 4), mat(MOSS), Vector3((i - 1) * .16, -.14, -.34 + absf(i - 1) * .1), Vector3(196, 0, 0), Vector3(1, 1, .5))

func _paws() -> void:
	var skin := mat(SKIN); var dark := mat(SKIN2); var cream := mat(CREAM)
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0; var f := -1.0 if i < 2 else 1.0; var j := joint(torso, Vector3(1.34 * s, -.22, 1.34 * f)); j.set_meta("rest", j.position); j.set_meta("s", s); j.set_meta("f", f); paws.append(j)
		add(j, Shape.tube([Vector3(-.30 * s, .10, -.24 * f), Vector3(.22 * s, .02, .14 * f), Vector3(.38 * s, -.42, .24 * f), Vector3(.40 * s, -.86, .24 * f)], [.40, .44, .38, .42], 8), dark); add(j, Shape.hull(Shape.pts([Vector3(.10, .30, -.34), Vector3(.10, .30, .34), Vector3(.62, .14, -.30), Vector3(.62, .14, .34), Vector3(.76, -.34, -.18), Vector3(.76, -.34, .26), Vector3(.40, -.40, -.26), Vector3(.40, -.40, .30)], s, Vector3.ONE, Vector3(0, 0, .14 * f))), skin)
		for k in 3: add(j, spike(.12, .34, 4), cream, Vector3(.40 * s + (k - 1) * .24, -.80, .24 * f - .34), Vector3(-104, 0, 0))
	stub = joint(torso, Vector3(0, -.20, 2.05)); add(stub, spike(.26, .95, 6), dark, Vector3.ZERO, Vector3(104, 0, 0))

## The soft side: pale plates round a golden crystal, and five studs that light up.
func _belly() -> void:
	var cream := mat(CREAM); gold = mat(Color(1.0, .52, .06), .5); gold2 = mat(Color(1.0, .80, .36), .8, false)
	add(torso, lathe([[0, -.62], [1.02, -.62], [1.52, -.52], [1.56, -.40], [0, -.36]], 10, true), cream, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1.14)); add(torso, lathe([[.72, -.70], [.94, -.66], [.96, -.56], [.70, -.56], [.72, -.70]], 10, true), mat(ROCK))
	for i in 6: var a := TAU * (i + .5) / 6; add(torso, box(.07, .06, .72), mat(ROCK), Vector3(cos(a) * 1.26, -.61, sin(a) * 1.36), Vector3(0, -rad_to_deg(a) + 90, 0))
	add(torso, lathe([[0, -.98], [.36, -.86], [.62, -.66], [.66, -.55], [0, -.5]], 7, true), gold); add(torso, lathe([[0, -1.04], [.20, -.95], [.32, -.84], [0, -.8]], 5, true), gold2)
	for i in 5: var a := TAU * (i + .25) / 5; var m := mat(Color(.95, .66, .26), .01 + i * .001); studs.append(m); add(torso, ball(.10, 6), m, Vector3(cos(a) * .83, -.70, sin(a) * .83))

func core_at() -> Vector3: return torso.global_transform * Vector3(0, -.95, 0)
func warm() -> void: pass
func plant() -> void: _tuck = tuck; _flip = flip

## Half of its leaves fly off.
func bare(yes: bool) -> void: for i in blobs.size(): blobs[i].visible = not yes or i < 3

func pose(dt: float, vel: Vector3, coil := 0.0, _tumble := 0.0) -> void:
	_spring(dt); _t += dt; var a := 1.0 - exp(-dt * 12.0) if dt > 0 else 1.0; var sp := vel.length(); _walk += dt * sp * 2.6; var go := clampf(sp / 1.6, 0, 1) * (1 - _tuck)
	_tuck = lerpf(_tuck, tuck, 1.0 - exp(-dt * 16.0) if dt > 0 else 1.0); _flip = lerpf(_flip, flip, a); _rear = lerpf(_rear, rear, a); _squash = move_toward(_squash, 0, dt * 5.0); var q := _squash * .22
	var breath := sin(_t * 1.7); var step := absf(sin(_walk)) * .10 * go; var wob := sin(_t * 9.0) * .05 * _flip * open
	torso.scale = Vector3(1 + q, 1 - q, 1 + q); torso.position = Vector3(0, lerpf(HIGH + step + breath * .03 * (1 - _tuck), .62, _tuck * (1 - _flip)) + _rear * .55 - coil * .22 + _flip * .98, _rear * .25 + _flip * .30)
	torso.rotation = Vector3(_rear * .42 + _flip * 1.78 + wob, whirl, sin(_walk) * .045 * go + sin(_t * 5.0) * .05 * _flip) + _lean * .28 * (1 - _flip)
	# legs: two and two, slow and heavy. Pulled in while it spins, and kicking when it lies there
	for i in 4:
		var j: Node3D = paws[i]; var s: float = j.get_meta("s"); var f: float = j.get_meta("f"); var ph := _walk + (0.0 if i == 0 or i == 3 else PI); var up := maxf(0, cos(ph)) * go; var rest: Vector3 = j.get_meta("rest"); var kick_ := sin(_t * 15.0 + i * 1.9) * _flip
		j.position = rest * Vector3(1 - _tuck * .42, 1, 1 - _tuck * .42) + Vector3(0, up * .30 + _tuck * .18 - _rear * (.12 if f > 0 else -.10), 0); j.rotation = Vector3(-sin(ph) * .42 * go + kick_ * .45 + _rear * (.5 if f < 0 else -.42), 0, kick_ * .25 * s); j.scale = Vector3.ONE * lerpf(1.0, .42, _tuck)
		var down := up < .05
		if down and not _was_down[i] and go > .3 and on_step.is_valid(): on_step.call(i, j.global_transform * Vector3(.4 * s, -.9, .24 * f))
		_was_down[i] = down
	# the head looks at you, and vanishes into the shell
	var d := look.rotated(Vector3.UP, -rotation.y) if look != Vector3.ZERO else Vector3.FORWARD; var yaw := clampf(atan2(-d.x, -d.z), -.8, .8) * (1 - _flip) * (1 - _tuck)
	neck.position = Vector3(0, -.05 - _tuck * .1, -1.75 + _tuck * 1.25); neck.scale = Vector3.ONE * lerpf(1.0, .5, _tuck); neck.rotation = neck.rotation.lerp(Vector3(.16 + breath * .03 - _flip * .7 + gape * .16, yaw * .55 + sin(_t * 7.0) * .30 * _flip, 0), a); head.rotation = head.rotation.lerp(Vector3(-.16 - gape * .10 + _flip * .3, yaw * .6, sin(_t * 5.3) * .30 * _flip), a); jaw.rotation.x = lerpf(jaw.rotation.x, -(.03 + gape * .60 + _flip * .30), a); stub.rotation = Vector3(0, sin(_t * 2.6) * .25, 0); stub.scale = Vector3.ONE * lerpf(1, .4, _tuck)
	# the tree lags behind whatever the shell does
	var want := Vector3(vel.z, 0, -vel.x).rotated(Vector3.UP, -rotation.y - whirl) * .035 + Vector3(sin(_t * 1.3) * .03, 0, cos(_t * 1.1) * .03) * (1 + sway * 5.0) + Vector3(sin(_t * 23.0), 0, cos(_t * 19.0)) * .10 * sway + _lean * .5
	_sway_v += ((want - _sway) * 90.0 - _sway_v * 7.0) * dt; _sway = (_sway + _sway_v * dt).limit_length(.6); tree.rotation = _sway; for i in blobs.size(): blobs[i].rotation = _sway * .6 + Vector3(0, i, 0); blobs[i].scale = Vector3.ONE * (1.0 + .03 * sin(_t * 2.0 + i))
	var beat := .5 + .5 * sin(_t * 13); gold.set_shader_parameter("glow", .30 + open * (.45 + .30 * beat)); gold2.set_shader_parameter("glow", .6 + open * (.5 + .5 * beat))
	for i in studs.size(): var on: bool = i < lights; (studs[i] as ShaderMaterial).set_shader_parameter("color", Color(.95, .66, .26) if not on else Color(.55, .95, 1.0)); (studs[i] as ShaderMaterial).set_shader_parameter("glow", 0.0 if not on else 1.4)
