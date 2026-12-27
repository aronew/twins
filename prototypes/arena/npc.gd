extends "res://rig.gd"
## The people at home. Soft round shapes and warm colours, so nobody takes them for an enemy. They breathe, look at you, and hop when you buy something.

var ears: Array[Node3D] = []; var arm: Node3D; var t := 0.0; var hop := 0.0; var glow_: ShaderMaterial; var spin: Node3D

func build(kind: String) -> void:
	rim = Color(1.0, .88, .74); rim_power = .45; body = joint(self, Vector3.ZERO); t = kind.length() * 1.7
	match kind:
		"pim": _pim()
		"fern": _fern()
		"tully": _tully()
		"gale": _gale()
		"guest": _guest()

func _eyes(at: Vector3, apart: float, s: float, ring: ShaderMaterial) -> void:
	var dark := mat(Color(.08, .07, .16)); var white := mat(Color(1, 1, 1), 1.0, false)
	for k: float in [-1.0, 1.0]:
		if ring: add(head, ball(s * 1.9, 12), ring, at + Vector3(apart * k, 0, .03), Vector3(0, -18 * k, 0), Vector3(1, 1, .35))
		add(head, ball(s, 10), dark, at + Vector3(apart * k, 0, -.045), Vector3(0, -18 * k, 0), Vector3(1, 1.15, .5)); add(head, ball(s * .34, 6), white, at + Vector3(apart * k + s * .35, s * .42, -.09))

## Long ears, goggles pushed up, and a work apron. Looks after the workshop.
func _pim() -> void:
	size_ = 1.0; var fur := mat(Color(.96, .82, .62)); var pale := mat(Color(1.0, .94, .84)); var shirt := mat(Color(.18, .56, .60)); var apron := mat(Color(.55, .34, .26)); var gold := mat(Color(1.0, .70, .24)); var steel := mat(Color(.70, .74, .84)); glow_ = mat(Color(.45, .92, 1.0), 1.3)
	add(body, lathe([[0, 0], [.26, .02], [.32, .24], [.29, .54], [.17, .74], [0, .78]], 14), shirt); add(body, lathe([[0, 0], [.20, .02], [.25, .22], [.20, .46], [0, .56]], 10), apron, Vector3(0, .10, -.13), Vector3.ZERO, Vector3(1.1, 1, .9)); add(body, lathe([[.28, 0], [.33, .02], [.32, .09], [.27, .10]], 14), gold, Vector3(0, .26, 0))
	for s: float in [-1.0, 1.0]: add(body, lathe([[0, 0], [.09, .03], [.085, .30], [0, .36]], 8), shirt, Vector3(.30 * s, .32, -.06), Vector3(24, 0, 20 * s)); add(body, ball(.085, 8), fur, Vector3(.34 * s, .28, -.14)); add(body, lathe([[0, -.10], [.11, -.07], [.12, .03], [0, .10]], 8), mat(Color(.32, .22, .30)), Vector3(.14 * s, .05, -.08), Vector3(-90, 0, 0), Vector3(1, 1.5, .8))
	head = joint(body, Vector3(0, .74, 0)); add(head, lathe([[0, -.04], [.20, 0], [.31, .15], [.28, .33], [.14, .45], [0, .47]], 14), fur); add(head, ball(.13, 10), pale, Vector3(0, .12, -.24), Vector3.ZERO, Vector3(1.25, .85, .8)); add(head, ball(.035, 6), mat(Color(.35, .16, .20)), Vector3(0, .17, -.345)); _eyes(Vector3(0, .24, -.265), .125, .052, null)
	add(head, lathe([[.285, 0], [.305, .01], [.295, .08], [.27, .09]], 14), apron, Vector3(0, .32, 0), Vector3(-14, 0, 0))
	for s: float in [-1.0, 1.0]: add(head, lathe([[.10, 0], [.115, .05], [.07, .07], [0, .07]], 10), gold, Vector3(.115 * s, .40, -.22), Vector3(-68, 0, 0)); add(head, ball(.078, 8), glow_, Vector3(.115 * s, .425, -.27), Vector3.ZERO, Vector3(1, 1, .5)); var e := joint(head, Vector3(.12 * s, .40, .06)); e.rotation.x = .20; add(e, lathe([[0, -.02], [.075, .06], [.095, .28], [.06, .58], [0, .74]], 9), fur, Vector3.ZERO, Vector3(0, 0, -9 * s), Vector3(1, 1, .5)); add(e, lathe([[0, .04], [.045, .10], [.055, .28], [.03, .52], [0, .62]], 8), mat(Color(1.0, .62, .56)), Vector3(0, 0, -.03), Vector3(0, 0, -9 * s), Vector3(1, 1, .4)); ears.append(e)
	arm = joint(body, Vector3(.40, .10, -.18)); add(arm, box(.07, .62, .05), steel, Vector3(0, .32, 0)); add(arm, box(.20, .10, .06), steel, Vector3(0, .64, 0)); for s: float in [-1.0, 1.0]: add(arm, box(.06, .15, .06), steel, Vector3(.075 * s, .73, 0))

## A red panda in a white coat, with round glasses and a notebook. Grows what goes in the flasks.
func _fern() -> void:
	size_ = 1.0; var fur := mat(Color(.80, .38, .22)); var pale := mat(Color(1.0, .92, .84)); var coat := mat(Color(.94, .93, .98)); var dark := mat(Color(.30, .18, .22)); var gold := mat(Color(1.0, .74, .28)); glow_ = mat(Color(.35, .95, .62), 1.0)
	add(body, lathe([[0, 0], [.30, .02], [.34, .22], [.28, .54], [.17, .72], [0, .76]], 14), coat); add(body, box(.13, .50, .06), mat(Color(.30, .62, .52)), Vector3(0, .40, -.29), Vector3(9, 0, 0)); for i in 3: add(body, ball(.022, 6), gold, Vector3(.10, .20 + i * .14, -.325 + i * .015))
	for s: float in [-1.0, 1.0]: add(body, lathe([[0, 0], [.095, .03], [.09, .30], [0, .36]], 8), coat, Vector3(.31 * s, .30, -.08), Vector3(30, 0, 18 * s)); add(body, ball(.08, 8), dark, Vector3(.33 * s, .28, -.19)); add(body, lathe([[0, -.10], [.11, -.07], [.12, .03], [0, .10]], 8), dark, Vector3(.14 * s, .05, -.08), Vector3(-90, 0, 0), Vector3(1, 1.5, .8))
	for i in 5: add(body, ball(.15 - i * .012, 9), fur if i % 2 == 0 else mat(Color(1.0, .70, .46)), Vector3(.10 + i * .11, .16 + i * i * .035, .30 + i * .03))
	head = joint(body, Vector3(0, .72, 0)); add(head, lathe([[0, -.04], [.23, 0], [.35, .15], [.31, .33], [.16, .44], [0, .46]], 14), fur); add(head, ball(.15, 10), pale, Vector3(0, .10, -.24), Vector3.ZERO, Vector3(1.2, .8, .8)); add(head, ball(.042, 6), dark, Vector3(0, .15, -.365)); _eyes(Vector3(0, .22, -.29), .135, .048, null)
	for s: float in [-1.0, 1.0]: add(head, ball(.075, 8), pale, Vector3(.27 * s, .12, -.18), Vector3.ZERO, Vector3(1, .9, .7)); add(head, ball(.05, 6), pale, Vector3(.15 * s, .355, -.21), Vector3.ZERO, Vector3(1.3, .7, .6)); add(head, lathe([[.088, 0], [.108, 0], [.108, .025], [.088, .025]], 14), gold, Vector3(.135 * s, .22, -.325), Vector3(-90, 0, 0)); var e := joint(head, Vector3(.25 * s, .36, .02)); add(e, ball(.115, 9), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.1, .6)); add(e, ball(.075, 8), pale, Vector3(0, 0, -.045), Vector3.ZERO, Vector3(1, 1.1, .5)); ears.append(e)
	arm = joint(body, Vector3(-.34, .30, -.28)); add(arm, box(.30, .38, .05), dark, Vector3(0, .12, 0), Vector3(-28, 14, 0)); add(arm, box(.25, .32, .06), glow_, Vector3(0, .125, .004), Vector3(-28, 14, 0))

## A round badger with more on their back than anyone should carry.
func _tully() -> void:
	size_ = 1.0; var fur := mat(Color(.56, .42, .46)); var pale := mat(Color(.94, .88, .86)); var coat := mat(Color(.90, .42, .30)); var pack := mat(Color(.42, .28, .40)); var gold := mat(Color(1.0, .72, .22)); glow_ = mat(Color(1.0, .74, .18), .9)
	add(body, lathe([[0, 0], [.44, .02], [.60, .26], [.58, .60], [.38, .92], [0, .98]], 16), coat); add(body, lathe([[.56, 0], [.62, .02], [.61, .12], [.55, .14]], 16), gold, Vector3(0, .30, 0)); add(body, lathe([[0, 0], [.24, .04], [.32, .24], [.26, .46], [0, .56]], 12), pale, Vector3(0, .28, -.32), Vector3.ZERO, Vector3(1, 1, .86))
	for s: float in [-1.0, 1.0]: add(body, lathe([[0, 0], [.13, .03], [.13, .32], [.07, .44], [0, .46]], 10), coat, Vector3(.56 * s, .34, -.10), Vector3(20, 0, 24 * s)); add(body, ball(.11, 8), fur, Vector3(.60 * s, .30, -.16)); add(body, lathe([[0, 0], [.16, .02], [.14, .11], [0, .13]], 8), pack, Vector3(.24 * s, -.02, -.18))
	add(body, box(.92, .86, .46), pack, Vector3(0, .82, .52), Vector3(-8, 0, 0)); add(body, box(1.0, .16, .54), gold, Vector3(0, 1.26, .49), Vector3(-8, 0, 0)); add(body, lathe([[0, -.60], [.17, -.58], [.17, .58], [0, .60]], 10), mat(Color(.30, .62, .62)), Vector3(0, 1.48, .46), Vector3(0, 0, 90))
	for q: Array in [[-.34, 1.72, .46, .24], [.10, 1.76, .52, .30], [.42, 1.66, .42, .20]]: add(body, lathe([[0, 0], [q[3] * .55, q[3] * .35], [q[3] * .5, q[3] * .9], [0, q[3] * 1.9]], 6, true), glow_, Vector3(q[0], q[1] - .08, q[2]), Vector3(0, 0, -q[0] * 40))
	head = joint(body, Vector3(0, .92, -.06)); add(head, lathe([[0, -.06], [.28, -.02], [.40, .16], [.35, .36], [.18, .48], [0, .50]], 16), pale); add(head, lathe([[0, -.02], [.17, .0], [.12, .16], [.05, .24], [0, .25]], 10), pale, Vector3(0, .13, -.28), Vector3(-90, 0, 0)); add(head, ball(.055, 8), mat(Color(.10, .08, .16)), Vector3(0, .16, -.53))
	for s: float in [-1.0, 1.0]: add(head, lathe([[0, -.02], [.13, .06], [.15, .30], [.06, .46], [0, .48]], 10), fur, Vector3(.19 * s, .02, -.10), Vector3(-10, 0, -4 * s), Vector3(.85, 1, 1.45)); var e := joint(head, Vector3(.26 * s, .42, .04)); add(e, ball(.12, 10), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, .6)); ears.append(e)
	_eyes(Vector3(0, .23, -.34), .17, .05, null)

## A blue bird in a flying cap and a red scarf, who has landed on worse than this.
func _gale() -> void:
	_bird(Color(.26, .55, .86), Color(.90, .95, 1.0), Color(.30, .36, .66)); var cap := mat(Color(.44, .28, .28)); var red := mat(Color(.94, .22, .26)); var gold := mat(Color(1.0, .74, .28)); glow_ = mat(Color(.62, .92, 1.0), .9)
	add(head, lathe([[.27, 0], [.31, .02], [.30, .14], [.17, .27], [0, .30]], 14), cap, Vector3(0, .22, .02), Vector3(8, 0, 0)); for s: float in [-1.0, 1.0]: add(head, ball(.10, 8), cap, Vector3(.28 * s, .16, .03), Vector3.ZERO, Vector3(.5, 1.2, 1)); add(head, lathe([[.085, 0], [.10, .04], [.06, .06], [0, .06]], 10), gold, Vector3(.10 * s, .36, -.20), Vector3(-60, 0, 0)); add(head, ball(.065, 8), glow_, Vector3(.10 * s, .385, -.24), Vector3.ZERO, Vector3(1, 1, .5))
	add(body, lathe([[.16, 0], [.25, .02], [.25, .12], [.16, .15]], 12), red, Vector3(0, .66, 0)); add(body, box(.13, .46, .05), red, Vector3(.16, .50, .26), Vector3(26, 0, -10)); add(body, box(.13, .36, .05), red, Vector3(.02, .52, .28), Vector3(34, 0, 8))
## Just looking.
func _guest() -> void:
	_bird(Color(.50, .62, .78), Color(.94, .95, 1.0), Color(.24, .50, .72)); var pack := mat(Color(.66, .42, .28)); add(body, box(.44, .48, .26), pack, Vector3(0, .44, .32)); add(body, box(.48, .12, .30), mat(Color(1.0, .74, .28)), Vector3(0, .70, .32)); add(body, lathe([[0, -.28], [.09, -.27], [.09, .27], [0, .28]], 8), mat(Color(.93, .45, .30)), Vector3(0, .80, .32), Vector3(0, 0, 90))
func _bird(c1: Color, c2: Color, c3: Color) -> void:
	size_ = 1.0; var c := mat(c1); var pale := mat(c2); var coat := mat(c3); var beak := mat(Color(1.0, .66, .20)); var dark := mat(Color(.26, .18, .26))
	add(body, lathe([[0, 0], [.27, .02], [.33, .22], [.30, .50], [.18, .70], [0, .74]], 14), coat); add(body, lathe([[0, 0], [.16, .03], [.22, .22], [.18, .42], [0, .52]], 10), pale, Vector3(0, .12, -.16))
	for s: float in [-1.0, 1.0]: add(body, lathe([[0, 0], [.10, .06], [.11, .26], [.04, .44], [0, .46]], 8), c, Vector3(.31 * s, .20, .02), Vector3(0, 0, 14 * s), Vector3(.6, 1, 1.2)); add(body, lathe([[0, -.10], [.10, -.07], [.11, .03], [0, .10]], 8), dark, Vector3(.13 * s, .05, -.07), Vector3(-90, 0, 0), Vector3(1, 1.5, .8))
	head = joint(body, Vector3(0, .70, 0)); add(head, lathe([[0, -.04], [.20, 0], [.30, .14], [.27, .32], [.13, .43], [0, .45]], 14), c); add(head, ball(.17, 10), pale, Vector3(0, .12, -.17), Vector3.ZERO, Vector3(1.15, .8, .8)); add(head, spike(.075, .26, 6), beak, Vector3(0, .17, -.26), Vector3(-98, 0, 0)); _eyes(Vector3(0, .24, -.255), .12, .05, null)

## Every frame. to: where you are, seen from here. near: 0 far off, 1 right beside.
func live(dt: float, to: Vector3, near: float, home_dir: Vector3) -> void:
	t += dt; hop = maxf(0, hop - dt * 1.6); face(to if near > .05 else home_dir, dt, 5.0); var h := absf(sin(hop * PI * 2.0)) * .38 * minf(1, hop * 2); var b := sin(t * 2.2) * .018
	body.position.y = h; body.scale = Vector3(1 - b * .7, 1 + b, 1 - b * .7); body.rotation = Vector3(0, 0, sin(t * 1.1) * .018); head.rotation = Vector3(sin(t * 1.3) * .04 - .10 * near, sin(t * .7) * .16 * (1 - near), sin(t * .9 + 1.0) * (.05 + .05 * near))
	for i in ears.size(): var flick := maxf(0, sin(t * 1.7 + i * 2.0) - .93) * 9.0; ears[i].rotation.z = flick * (.5 if i else -.5)
	if arm: arm.rotation.z = sin(t * 1.1 + .6) * .025; arm.position.y = h * .3
	_spring(dt)
