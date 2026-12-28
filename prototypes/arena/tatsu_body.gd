extends "res://rig.gd"
## The body of Tatsu: a dragon made of paper lanterns, flying on a string. The head leads, and the body follows wherever it went.
## Only the head is steered. foe_tatsu.gd says where it goes; this file only shows it.

const Shape := preload("res://tempest_body.gd")
const PAPER := Color(.76, .69, .55); const PAPER2 := Color(.60, .48, .32); const INDIGO := Color(.17, .20, .50); const JADE := Color(.05, .56, .52); const CORAL := Color(.92, .36, .28); const INK_ := Color(.12, .09, .20); const AMBER := Color(1.0, .64, .16)
const MANY := 17; const GAP := .66    # how many lanterns, and how far apart
var links: Array = []; var skull: Node3D; var jaw: Node3D; var whisk: Array = []; var gold: ShaderMaterial; var gold2: ShaderMaterial; var lamp: ShaderMaterial; var studs: Array = []; var plates: Array = []
var spine: Array = []                 # where each lantern is, from the neck to the tail
# what the fight asks for
var look := Vector3.ZERO; var gape := 0.0; var open := 0.0; var lights := 0; var fallen := 0.0; var hot := 0.0; var short := 0      # short: this many lanterns are gone from the end
var _t := 0.0; var _open := 0.0; var _fell := 0.0

func build(_kind: String) -> void:
	size_ = 1.4; body = joint(self, Vector3.ZERO); eye = mat(Color(1, .50, .08), 1.8); lamp = mat(Color(1.0, .74, .34), .50)
	_skull(); for i in MANY: _link(i)
	weld(); for m: ShaderMaterial in mats.values(): if m.next_pass: (m.next_pass as ShaderMaterial).set_shader_parameter("width", .024)

func wide(i: int) -> float: return lerpf(.62, .30, pow(i / float(MANY - 1), 1.4)) * (.80 if i == 0 else 1.0)

func _skull() -> void:
	skull = joint(self, Vector3.ZERO); skull.top_level = true; head = joint(skull, Vector3.ZERO); var paper := mat(PAPER); var dark := mat(INDIGO); var coral := mat(CORAL); var jade := mat(JADE)
	add(head, Shape.hull(Shape.pts([Vector3(-.50, .10, .42), Vector3(.50, .10, .42), Vector3(-.40, .56, .30), Vector3(.40, .56, .30), Vector3(-.52, .12, -.20), Vector3(.52, .12, -.20), Vector3(-.36, .52, -.24), Vector3(.36, .52, -.24), Vector3(-.36, -.10, .40), Vector3(.36, -.10, .40), Vector3(-.32, .30, -.72), Vector3(.32, .30, -.72)])), paper)
	add(head, Shape.hull(Shape.pts([Vector3(-.36, .32, -.62), Vector3(.36, .32, -.62), Vector3(-.38, .02, -.60), Vector3(.38, .02, -.60), Vector3(-.30, .30, -1.32), Vector3(.30, .30, -1.32), Vector3(-.34, .02, -1.34), Vector3(.34, .02, -1.34), Vector3(-.16, .42, -1.42), Vector3(.16, .42, -1.42), Vector3(0, .04, -1.52)])), paper)   # the snout
	add(head, Shape.hull(Shape.pts([Vector3(-.18, .40, -1.18), Vector3(.18, .40, -1.18), Vector3(-.13, .58, -1.32), Vector3(.13, .58, -1.32), Vector3(0, .42, -1.56), Vector3(-.22, .30, -1.50), Vector3(.22, .30, -1.50)])), coral)
	jaw = joint(head, Vector3(0, .02, .06)); add(jaw, Shape.hull(Shape.pts([Vector3(-.36, -.02, .12), Vector3(.36, -.02, .12), Vector3(-.30, -.02, -1.20), Vector3(.30, -.02, -1.20), Vector3(0, -.02, -1.36), Vector3(-.24, -.24, -.02), Vector3(.24, -.24, -.02), Vector3(-.18, -.18, -1.06), Vector3(.18, -.18, -1.06)])), dark); add(jaw, box(.34, .06, .90), coral, Vector3(0, .02, -.58))
	for s: float in [-1.0, 1.0]:
		add(head, ball(.17, 9), eye, Vector3(.40 * s, .44, -.42), Vector3.ZERO, Vector3(.72, 1, 1)); add(head, Shape.hull(Shape.pts([Vector3(.20, .60, -.66), Vector3(.58, .50, -.54), Vector3(.62, .64, -.10), Vector3(.26, .74, -.20), Vector3(.40, .72, -.40), Vector3(.72, .86, .16), Vector3(.40, .52, -.30)], s)), jade)
		add(head, Shape.tube([Vector3(.26 * s, .56, .10), Vector3(.40 * s, .98, .34), Vector3(.52 * s, 1.24, .86), Vector3(.46 * s, 1.60, 1.30)], [.11, .10, .07, .02], 6), dark); add(head, Shape.tube([Vector3(.44 * s, 1.06, .50), Vector3(.72 * s, 1.30, .56), Vector3(.86 * s, 1.58, .74)], [.065, .05, .015], 5), dark)
		for i in 3: add(head, Shape.hull(Shape.pts([Vector3(.44, .42 - i * .22, .10), Vector3(.44, .16 - i * .20, .20), Vector3(.52, .28 - i * .20, .16), Vector3(1.02 - i * .10, .50 - i * .34, .74 - i * .06), Vector3(.60, .10 - i * .18, .52)], s)), coral if i % 2 == 0 else jade)   # a mane of folded paper
		for z in 3: add(head, spike(.055, .20, 4), mat(Color(1, 1, .95)), Vector3(.27 * s, .04, -.74 - z * .24), Vector3(180, 0, 0)); add(jaw, spike(.05, .17, 4), mat(Color(1, 1, .95)), Vector3(.24 * s, 0, -.66 - z * .24))
		var w := joint(head, Vector3(.28 * s, .26, -1.30)); add(w, Shape.tube([Vector3.ZERO, Vector3(.42 * s, .16, .16), Vector3(.78 * s, .02, .62), Vector3(1.06 * s, .22, 1.22), Vector3(1.10 * s, .10, 1.72)], [.05, .045, .038, .028, .008], 5), mat(AMBER, .25)); whisk.append([w, s])
	gold = mat(Color(1.0, .54, .06), .30, false); gold2 = mat(Color(1.0, .82, .38), .50, false); add(head, lathe([[0, -.10], [.15, -.02], [.17, .10], [0, .30]], 6, true), gold, Vector3(0, .62, -.34), Vector3(-18, 0, 0)); add(head, lathe([[0, 0], [.075, .08], [0, .36]], 5, true), gold2, Vector3(0, .62, -.34), Vector3(-18, 0, 0))   # the pearl on its brow

## One lantern: a paper drum between two rings, a fin on top and a tassel on each side.
func _link(i: int) -> void:
	var n := joint(self, Vector3.ZERO); n.top_level = true; links.append(n); spine.append(Vector3.ZERO); var w := wide(i); var trim := mat([JADE, INDIGO, CORAL][i % 3]); var flat_ := Vector3(90, 0, 0); var lit := i % 4 == 1
	add(n, lathe([[0, -.24], [w * .78, -.24], [w, -.13], [w, .13], [w * .78, .24], [0, .24]], 10, true), lamp if lit else mat(PAPER) if i % 2 else mat(PAPER2.lerp(PAPER, .5)), Vector3.ZERO, flat_)
	for z: float in [-.17, .17]: add(n, lathe([[w * .92, -.05], [w * 1.08, -.03], [w * 1.08, .03], [w * .92, .05]], 10, true), trim, Vector3(0, 0, z), flat_)
	add(n, Shape.hull([Vector3(-.035, w * .9, -.26), Vector3(.035, w * .9, -.26), Vector3(-.035, w * .9, .22), Vector3(.035, w * .9, .22), Vector3(0, w * .9 + .52 * (.6 + w), .46), Vector3(0, w * .9 + .30, .10)]), mat(CORAL) if i % 2 else mat(JADE))
	if i in [2, 6, 10]:   # wide paper fins that carry it
		for s: float in [-1.0, 1.0]: add(n, Shape.hull(Shape.pts([Vector3(w * .9, .12, -.24), Vector3(w * .9, .02, .26), Vector3(w * .9, .16, .02), Vector3(w + 1.10 - i * .05, .62, .34), Vector3(w + .62, .06, .62), Vector3(w + .98 - i * .05, .40, .58)], s)), mat(PAPER)); add(n, Shape.hull(Shape.pts([Vector3(w * .9, .17, -.27), Vector3(w * .9, .12, -.12), Vector3(w * .9, .22, -.18), Vector3(w + 1.18 - i * .05, .70, .34), Vector3(w + 1.10 - i * .05, .58, .40)], s)), mat(INDIGO))
	elif i % 2 == 1: for s: float in [-1.0, 1.0]: add(n, box(.05, .34, .05), mat(AMBER, .25), Vector3(w * 1.02 * s, -.22, 0), Vector3(0, 0, 8 * s)); add(n, spike(.07, .20, 5), mat(CORAL), Vector3(w * 1.04 * s, -.38, 0), Vector3(180, 0, 0))
	if i == MANY - 1:   # the tail: a fan of ribbons
		for k in 5: var a := (k - 2) * .42; add(n, Shape.hull([Vector3(-.06, 0, .2), Vector3(.06, 0, .2), Vector3(0, .03, .2), Vector3(sin(a) * 1.5 - .12, cos(a * 1.3) * .2, .2 + cos(a) * 1.5), Vector3(sin(a) * 1.5 + .12, cos(a * 1.3) * .2, .2 + cos(a) * 1.5), Vector3(sin(a) * 1.7, .02, .3 + cos(a) * 1.72)]), mat([CORAL, JADE, PAPER, JADE, CORAL][k]))
	if i < 5: var m := mat(Color(.95, .66, .26), .01 + i * .001); studs.append(m); add(n, ball(.10, 6), m, Vector3(0, w * 1.05, -.30))

func core_at() -> Vector3: return skull.global_transform * Vector3(0, .62, -.42)
func mouth() -> Vector3: return skull.global_transform * Vector3(0, .05, -1.35)
func neck() -> Vector3: return spine[0]
func warm() -> void: pass
func plant() -> void: pass

## Lay the whole body out behind the head, along a line.
func stretch(at: Vector3, back: Vector3) -> void: for i in MANY: spine[i] = at + back.normalized() * (.75 + i * GAP)

## The head goes there, looking that way. Every lantern keeps its distance from the one before it.
func lead(at: Vector3, way: Vector3, dt: float, floor_ := 0.0) -> void:
	skull.global_transform = Transform3D(Basis.looking_at(way.normalized(), Vector3.UP if absf(way.normalized().y) < .95 else Vector3.BACK), at); var was: Vector3 = at + way.normalized() * -.15
	for i in MANY:
		var p: Vector3 = spine[i]; if floor_ > 0: p.y = move_toward(p.y, wide(i) * .9, dt * 26.0)
		elif dt > 0: p.y += sin(_t * 3.4 - i * .62) * dt * .55
		var d := p - was; if d.length() < .001: d = -way
		p = was + d.normalized() * (GAP if i else .62); if floor_ > 0: p.y = maxf(p.y, wide(i) * .9)
		spine[i] = p; was = p

func pose(dt: float, _vel: Vector3, _coil := 0.0, _tumble := 0.0) -> void:
	_spring(dt); _t += dt; _open = move_toward(_open, open, dt * 6.0); _fell = move_toward(_fell, fallen, dt * 5.0); var beat := .5 + .5 * sin(_t * 13)
	head.rotation = Vector3(_lean.x * .6 + sin(_t * 2.3) * .04 - _fell * .10, sin(_t * 6.0) * .16 * _fell, _lean.z * .5 + _fell * .30); head.scale = Vector3.ONE * (1.0 + _flash * .05); jaw.rotation.x = lerpf(jaw.rotation.x, -(.06 + gape * .55 + _fell * .30 + sin(_t * 2.3) * .03), 1.0 - exp(-dt * 14.0))
	for w: Array in whisk: (w[0] as Node3D).rotation = Vector3(sin(_t * 2.9 + w[1]) * .14, sin(_t * 2.2) * .12 * float(w[1]), 0)
	gold.set_shader_parameter("glow", .30 + _open * (.6 + .3 * beat)); gold2.set_shader_parameter("glow", .5 + _open * (.7 + .5 * beat)); lamp.set_shader_parameter("color", Color(1.0, .74, .34).lerp(Color(1.0, .20, .42), hot)); lamp.set_shader_parameter("glow", .50 + .12 * sin(_t * 3.0) + hot * .7 - _fell * .3)
	for i in studs.size(): var on: bool = i < lights; (studs[i] as ShaderMaterial).set_shader_parameter("color", Color(.95, .66, .26) if not on else Color(.55, .95, 1.0)); (studs[i] as ShaderMaterial).set_shader_parameter("glow", 0.0 if not on else 1.4)
	var was: Vector3 = skull.global_position
	for i in MANY:
		var p: Vector3 = spine[i]; var d := was - p; d = d.normalized() if d.length() > .01 else Vector3.FORWARD; var up_ := Vector3.UP if absf(d.y) < .9 else Vector3.BACK; var n: Node3D = links[i]; n.visible = visible and i < MANY - short; var b := Basis.looking_at(d, up_) * Basis(Vector3.BACK, sin(_t * 1.8 - i * .5) * .14 + _fell * sin(i * 2.1) * .5)
		n.global_transform = Transform3D(b.scaled(Vector3.ONE * (1.0 + _flash * .06)), p); was = p
	skull.visible = visible
