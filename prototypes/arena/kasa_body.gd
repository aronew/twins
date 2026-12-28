extends "res://rig.gd"
## The body of Kasa: a tall swordsman under a wide straw hat. Forward is -Z, and it is built at full size.
## He has no walk: the wind carries him. The fight only names a stance, and the body flows into it. foe_kasa.gd says what he does.

const Shape := preload("res://tempest_body.gd")
const ROBE := Color(.72, .68, .62); const ROBE2 := Color(.52, .48, .52); const INK_ := Color(.11, .10, .20); const INK2 := Color(.20, .18, .34); const JADE := Color(.06, .52, .42); const LACQ := Color(.15, .15, .38); const LACQ2 := Color(.09, .08, .20); const STRAW := Color(.86, .56, .20); const STRAW2 := Color(.50, .32, .16); const STEEL := Color(.88, .94, 1.0)
const REACH := 2.45                   # how long the blade is
## Right hand, where the blade points, left hand, how low he sinks, how far he leans forward, how far the chest turns
const STANCES := {
	"rest": [Vector3(.72, 1.20, -.06), Vector3(.80, -.28, .52), Vector3(-.46, 1.34, -.30), .0, .05, .10],
	"guard": [Vector3(.34, 1.62, -.78), Vector3(-.96, .30, -.10), Vector3(-.62, 1.92, -.76), .10, .02, -.10],
	"sheath": [Vector3(-.16, 1.16, -.46), Vector3(-.44, -.12, .89), Vector3(-.48, 1.12, -.16), .52, .46, .62],
	"cut": [Vector3(.98, 1.34, -.62), Vector3(.86, .06, -.50), Vector3(-.72, 1.20, .30), .42, .34, -.55],
	"cut2": [Vector3(-.62, 1.50, -.74), Vector3(-.90, .20, -.38), Vector3(-.74, 1.30, .10), .34, .26, .60],
	"high": [Vector3(.12, 2.62, .10), Vector3(.10, .52, .85), Vector3(-.12, 2.44, .16), .06, -.20, .0],
	"down": [Vector3(.06, .92, -1.04), Vector3(.0, -.34, -.94), Vector3(-.14, 1.04, -.92), .62, .72, .0],
	"kneel": [Vector3(.10, 1.26, -.72), Vector3(.0, -1.0, .06), Vector3(-.10, 1.40, -.70), .74, .42, .0],
	"broken": [Vector3(1.02, 1.72, .26), Vector3(.62, .72, .30), Vector3(-.96, 1.56, .22), .24, -.48, -.20]}
var hip: Node3D; var chest: Node3D; var skirt: Node3D; var hat: Node3D; var sword: Node3D; var arms: Array = []; var strips: Array = []; var ribbons: Array = []; var edge: ShaderMaterial; var steel: ShaderMaterial; var gold: ShaderMaterial; var plates: Array = []; var studs: Array = []
# what the fight asks for
var stance := "rest"; var quick := 16.0; var glint := 0.0; var hot := 0.0; var open := 0.0; var lights := 0; var look := Vector3.ZERO; var gust := 0.0
var _t := 0.0; var _now: Array = STANCES.rest.duplicate(); var _glide := Vector3.ZERO; var _open := 0.0

func build(_kind: String) -> void:
	size_ = 1.4; body = joint(self, Vector3.ZERO); hip = joint(body, Vector3(0, 1.02, 0)); eye = mat(Color(1, .50, .08), 1.6)
	var robe := mat(ROBE); var robe2 := mat(ROBE2); var ink := mat(INK_); var ink2 := mat(INK2); var jade := mat(JADE)
	skirt = joint(hip, Vector3.ZERO)   # wide trousers, folded
	for s: float in [-1.0, 1.0]: add(skirt, lathe([[.0, -.98], [.40, -.98], [.44, -.90], [.32, -.42], [.27, .02], [0, .06]], 9, true), ink, Vector3(.22 * s, 0, 0), Vector3.ZERO, Vector3(1, 1, 1.12))
	for i in 5: add(skirt, Shape.hull([Vector3(-.10, .02, -.24), Vector3(.10, .02, -.24), Vector3(-.17, -.92, -.42), Vector3(.17, -.92, -.42), Vector3(0, -.92, -.52), Vector3(0, .02, -.29)]), ink2 if i % 2 else ink, Vector3((i - 2) * .20, 0, absf(i - 2) * .05), Vector3(0, -(i - 2) * 16, 0))
	add(hip, lathe([[.30, -.10], [.38, -.06], [.39, .12], [.31, .17]], 10, true), jade); add(hip, box(.34, .26, .14), jade, Vector3(0, .04, .36), Vector3(10, 0, 0))
	chest = joint(hip, Vector3(0, .12, 0)); add(chest, lathe([[0, 0], [.30, 0], [.38, .32], [.42, .66], [.30, .90], [.13, 1.0], [0, 1.02]], 10, true), robe, Vector3.ZERO, Vector3.ZERO, Vector3(1.05, 1, .74))
	for s: float in [-1.0, 1.0]: add(chest, box(.13, .86, .07), ink2, Vector3(.11 * s, .54, -.285), Vector3(-7, 0, 17 * s)); var p := _holder(chest); add(p, Shape.hull(Shape.pts([Vector3(.16, .98, -.22), Vector3(.16, .98, .26), Vector3(.74, .80, -.30), Vector3(.74, .80, .32), Vector3(.86, .54, -.26), Vector3(.86, .54, .28), Vector3(.30, .70, -.36), Vector3(.30, .66, .40)], s)), robe2); add(p, Shape.hull(Shape.pts([Vector3(.70, .82, -.33), Vector3(.70, .82, .35), Vector3(.90, .52, -.29), Vector3(.90, .52, .31), Vector3(.80, .50, 0), Vector3(.78, .86, 0)], s)), jade)
	for s: float in [-1.0, 1.0]: var p := _holder(hip); add(p, Shape.hull(Shape.pts([Vector3(.26, .06, -.30), Vector3(.26, .06, .30), Vector3(.40, .06, 0), Vector3(.62, -.56, -.36), Vector3(.62, -.56, .40), Vector3(.72, -.52, 0), Vector3(.52, -.60, 0)], s)), robe)   # the coat opens over the trousers
	add(chest, box(.20, .66, .05), gold_(), Vector3(0, .40, -.26), Vector3(-6, 0, 0)); for i in 5: var m := mat(Color(.95, .66, .26), .01 + i * .001); studs.append(m)
	head = joint(chest, Vector3(0, 1.06, -.02)); add(head, ball(.23, 9), ink, Vector3(0, .14, 0), Vector3.ZERO, Vector3(.9, 1.1, .95)); for s: float in [-1.0, 1.0]: add(head, box(.13, .045, .05), eye, Vector3(.095 * s, .15, -.205), Vector3(0, -14 * s, -9 * s))
	add(head, lathe([[.16, -.16], [.27, -.10], [.29, .02], [.22, .06]], 9, true), jade, Vector3(0, -.02, .02))
	hat = joint(head, Vector3(0, .30, .02)); var under := mat(LACQ2); add(hat, lathe([[.90, -.08], [.94, -.04], [.66, .16], [.34, .36], [.11, .52], [0, .54]], 16, true), mat(LACQ)); add(hat, lathe([[0, .20], [.34, .16], [.88, -.10]], 16, true), under); add(hat, lathe([[.87, -.11], [.98, -.08], [.97, -.02], [.86, -.03]], 16, true), mat(STRAW)); add(hat, lathe([[.44, .29], [.50, .30], [.40, .38], [.36, .36]], 16, true), mat(STRAW)); add(hat, ball(.09, 7), mat(STRAW), Vector3(0, .56, 0))
	for i in 8: var a := TAU * (i + .5) / 8; add(hat, box(.03, .03, .60), mat(STRAW), Vector3(cos(a) * .66, .155, sin(a) * .66), Vector3(-30, -rad_to_deg(a) + 90 + 180, 0))
	for i in 5: add(hat, ball(.075, 6), studs[i], Vector3(cos(TAU * i / 5 + 1.57) * .43, .36, sin(TAU * i / 5 + 1.57) * .43))
	for i in 6:   # paper strips hang from the rim, none of them in front of his face
		var a := deg_to_rad(-55 + 58 * i); var j := joint(hat, Vector3(cos(a) * .88, -.08, sin(a) * .88)); j.rotation.y = -a + PI * .5; add(j, box(.17, .42 + .10 * (i % 2), .02), robe, Vector3(0, -.22, 0)); add(j, box(.07, .18, .035), jade, Vector3(0, -.20, 0)); strips.append(j)
	for s: float in [-1.0, 1.0]:
		var u := joint(self, Vector3.ZERO); var l := joint(self, Vector3.ZERO); add(u, lathe([[0, 0], [.17, .02], [.20, .5], [0, 1.0]], 8, true), robe2 if s > 0 else robe2); add(l, lathe([[0, -.04], [.18, 0], [.33, .74], [.30, .80], [0, .70]], 8, true), robe, Vector3.ZERO, Vector3.ZERO, Vector3(.72, 1, 1)); add(l, lathe([[.335, .70], [.35, .76], [.31, .82], [.29, .76], [.335, .70]], 8, true), jade, Vector3.ZERO, Vector3.ZERO, Vector3(.72, 1, 1)); add(l, ball(.10, 7), ink, Vector3(0, 1.0, 0)); arms.append([u, l])
	_blade()
	for s: float in [-1.0, 1.0]:   # two long ends of his scarf
		var list: Array = []; for i in 8: var n := MeshInstance3D.new(); n.mesh = box(.25 - i * .016, .035, .36); n.material_override = jade; n.top_level = true; add_child(n); parts.append(n); list.append([n, Vector3.ZERO])
		ribbons.append(list)
	weld_all()
	for m: ShaderMaterial in mats.values(): if m.next_pass: (m.next_pass as ShaderMaterial).set_shader_parameter("width", .024)

func gold_() -> ShaderMaterial: gold = mat(Color(1.0, .56, .08), .20, false); return gold
func _holder(to: Node3D) -> Node3D: var h := joint(to, Vector3.ZERO); plates.append(h); return h
## The scarf keeps its pieces apart: each one flies by itself.
func weld_all() -> void:
	var free_: Array = []; for r_: Array in ribbons: for q: Array in r_: free_.append(q[0])
	parts = parts.filter(func(p: MeshInstance3D) -> bool: return not p in free_); weld(); for p: MeshInstance3D in free_: parts.append(p)

func _blade() -> void:   # along -Z, the hand at the origin
	sword = joint(self, Vector3.ZERO); steel = mat(STEEL, .16); edge = mat(Color(.75, .95, 1.0), .9, false)
	add(sword, Shape.hull([Vector3(0, .085, -.24), Vector3(0, -.075, -.24), Vector3(.026, .03, -.24), Vector3(-.026, .03, -.24), Vector3(0, .165, -1.30), Vector3(0, .02, -1.30), Vector3(.022, .10, -1.30), Vector3(-.022, .10, -1.30), Vector3(0, .34, -REACH)]), steel)
	add(sword, Shape.hull([Vector3(.012, -.075, -.26), Vector3(-.012, -.075, -.26), Vector3(.030, -.03, -.26), Vector3(-.030, -.03, -.26), Vector3(.012, .015, -1.30), Vector3(-.012, .015, -1.30), Vector3(.028, .055, -1.30), Vector3(-.028, .055, -1.30), Vector3(0, .335, -REACH - .01)]), edge)
	add(sword, lathe([[0, -.03], [.15, -.03], [.15, .03], [0, .03]], 8, true), mat(STRAW), Vector3(0, 0, -.22), Vector3(90, 0, 0)); add(sword, box(.06, .085, .62), mat(INK_), Vector3(0, -.02, .10)); for i in 3: add(sword, box(.075, .10, .06), mat(JADE), Vector3(0, -.02, -.06 + i * .16))

func core_at() -> Vector3: return chest.global_transform * Vector3(0, .50, -.30)
func blade_tip() -> Vector3: return sword.global_transform * Vector3(0, .3, -REACH)
func blade_mid() -> Vector3: return sword.global_transform * Vector3(0, .1, -1.3)
func warm() -> void: pass
## Into a stance at once.
func snap(s: String) -> void: stance = s; _now = STANCES[s].duplicate()
func plant() -> void:
	for r_: Array in ribbons: for q: Array in r_: q[1] = global_position + Vector3(0, 2.1, 0)

func pose(dt: float, vel: Vector3, coil := 0.0, _tumble := 0.0) -> void:
	_spring(dt); _t += dt; var want: Array = STANCES[stance]; var k := 1.0 - exp(-dt * quick) if dt > 0 else 1.0; for i in 6: _now[i] = lerp(_now[i], want[i], k)
	_open = move_toward(_open, open, dt * 5.0); _glide = _glide.lerp(vel.rotated(Vector3.UP, -rotation.y), 1.0 - exp(-dt * 9.0)); var go := clampf(_glide.length() / 5.0, 0, 1); var low: float = _now[3] + coil * .1; var breath := sin(_t * (2.0 + 4.0 * _open)) * (.02 + .03 * _open)
	hip.position = Vector3(0, 1.02 - low * .62 + breath * .5 + go * .10, 0); hip.rotation = Vector3(-_glide.z * -.035 - float(_now[4]) * .30, float(_now[5]) * .35, -_glide.x * .035) + _lean * .30; skirt.position.y = 0; skirt.scale = Vector3(1.0 + low * .34 + go * .06, (1.02 - low * .62 + go * .02) / 1.02, 1.0 + low * .40 + go * .10); skirt.rotation = Vector3(float(_now[4]) * .30 + _glide.z * .030 + sin(_t * 7.0) * .04 * go, 0, _glide.x * .03)
	chest.rotation = Vector3(-float(_now[4]) * .75, float(_now[5]) * .65, 0) + _lean * .35; chest.scale = Vector3.ONE * (1.0 + breath)
	var d := look.rotated(Vector3.UP, -rotation.y) if look != Vector3.ZERO else Vector3.FORWARD; var yaw := clampf(atan2(-d.x, -d.z), -.9, .9) * (1 - _open); head.rotation = Vector3(float(_now[4]) * .75 - _open * .30, yaw - float(_now[5]) * .85, sin(_t * 1.4) * .03); hat.rotation = Vector3(.34 - float(_now[4]) * .22 + _glide.z * -.012 + sin(_t * 2.1) * .02 - _lean.x * .4, 0, -.06 + sin(_t * 1.7) * .02 - _lean.z * .4)
	for i in strips.size(): var s: Node3D = strips[i]; s.rotation.x = .10 + sin(_t * 4.0 + i * 1.3) * (.10 + .10 * go) + go * .35
	# two arms that reach for the sword, and the sword itself
	var hands: Array = [_now[2], _now[0]]; var b := body.transform
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var sh: Vector3 = b * (hip.transform * (chest.transform * Vector3(.40 * s, .80, .0))); var h: Vector3 = b * ((hands[i] as Vector3) + Vector3(0, -low * .30 + breath, 0)); var q := _reach(sh, h, .66, .66, Vector3(s * .9, -.35, .55)); _lay(arms[i][0], sh, q[0], .66); _lay(arms[i][1], q[0], q[1], .66)
		if i == 1: var way: Vector3 = (_now[1] as Vector3).normalized(); var up_ := Vector3.UP if absf(way.y) < .9 else Vector3.BACK; sword.transform = Transform3D(Basis.looking_at(way, up_), q[1] + Vector3(0, 0, 0))
	var g := clampf(glint, 0, 1); steel.set_shader_parameter("color", STEEL.lerp(Color(1.0, .80, .30), g)); steel.set_shader_parameter("glow", .16 + g * .9 + hot * .3); edge.set_shader_parameter("color", Color(.75, .95, 1.0).lerp(Color(1.0, .12, .38), hot).lerp(Color(1.0, .86, .40), g)); edge.set_shader_parameter("glow", .9 + hot * .8 + g * 1.0)
	gold.set_shader_parameter("color", Color(.42, .20, .16).lerp(Color(1.0, .60, .10), _open)); gold.set_shader_parameter("glow", _open * (.8 + .5 * sin(_t * 13)))
	for i in studs.size(): var on: bool = i < lights; (studs[i] as ShaderMaterial).set_shader_parameter("color", LACQ2 if not on else Color(.55, .95, 1.0)); (studs[i] as ShaderMaterial).set_shader_parameter("glow", 0.0 if not on else 1.4)
	_scarf(dt)

func _scarf(dt: float) -> void:
	for r_ in ribbons.size():
		var list: Array = ribbons[r_]; var at: Vector3 = head.global_transform * Vector3(.10 * (-1.0 if r_ == 0 else 1.0), -.02, .22); var back := global_basis.z
		for i in list.size():
			var p: Vector3 = list[i][1]; p += (back * (3.4 + gust) + Vector3(.9 * sin(_t * 1.1), -1.1 - i * .12 + sin(_t * 5.0 - i * .8 + r_) * 2.2, cos(_t * 4.1 - i * .7 + r_ * 2) * 1.3)) * dt; var d := p - at; if d.length() < .01: d = back
			p = at + d.normalized() * .34; p.y = maxf(p.y, .12); list[i][1] = p; var n: MeshInstance3D = list[i][0]; var y := (p - at).normalized(); var x := y.cross(Vector3.UP); if x.length() < .05: x = Vector3.RIGHT
			x = x.normalized(); n.visible = visible; n.global_transform = Transform3D(Basis(x, x.cross(y) * -1.0, -y), (at + p) * .5); at = p

## Two bones from a to t. pole is the way the elbow points.
func _reach(a: Vector3, t: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	var d := t - a; var l := clampf(d.length(), .06, l1 + l2 - .01); var n := d.normalized(); var x := (l1 * l1 - l2 * l2 + l * l) / (2 * l); var h := sqrt(maxf(0, l1 * l1 - x * x)); var p := (pole - n * pole.dot(n)).normalized(); return [a + n * x + p * h, a + n * l]
func _lay(n: Node3D, a: Vector3, b: Vector3, _l: float) -> void:
	var y := b - a; var u := y.normalized(); var x := u.cross(Vector3.BACK); if x.length() < .05: x = u.cross(Vector3.RIGHT)
	x = x.normalized(); n.transform = Transform3D(Basis(x, y, x.cross(u)), a)
