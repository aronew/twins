extends "res://rig.gd"
## The hero and the twin: a jointed body. Each frame picks where the hips, chest, hands and feet want to be,
## eases toward it, and bends the arms and legs to reach. The blade's path here is the same one the slash effect uses.

enum {HIP, HIPR, CHEST, HEAD, HR, HL, FR, FL}
## name: [tilt of the swing, start angle, end angle, height, lunge, spin of the body]. Angles are from straight ahead, right is plus.
const SWINGS := {
	"cut0": [-.42, 2.2, -2.0, 1.02, .30, 0.0], "cut1": [.46, -2.3, 2.0, 1.0, -.30, 0.0], "cut2": [1.18, -2.3, 1.9, 1.0, .34, 0.0],
	"air0": [-.18, 2.3, -4.1, .95, .1, TAU], "air1": [.70, -2.4, 2.1, .95, -.1, 0.0], "spike": [1.30, 2.5, -1.2, 1.15, .25, 0.0],
	"dash": [-.12, 2.4, -1.7, .85, .55, 0.0], "slam": [1.42, 2.3, -.5, 1.0, .35, 0.0], "draw": [-.05, -2.4, 2.2, .95, .5, 0.0],
}
const SWEEP := [.018, .062]     # seconds: when the blade starts to move, and how long it takes to come round
const REST: Array[Vector3] = [Vector3(0, .80, 0), Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(.24, .98, -.30), Vector3(-.24, .98, -.30), Vector3(.15, .05, .16), Vector3(-.15, .05, -.14)]
var twin := false
var hip: Node3D; var chest: Node3D; var limbs: Array[Node3D] = []; var guns: Array[Node3D] = []; var sword: Node3D; var ears: Array[Node3D] = []; var tail: Array[Node3D] = []; var _yaw := 0.0; var _wag := 0.0; var scarf: MeshInstance3D
var now: Array[Vector3] = REST.duplicate(); var want: Array[Vector3] = REST.duplicate(); var stiff := 18.0
var swing := ""; var swing_t := 9.0; var swing_len := .3; var tilt := 0.0; var recoil: Array[float] = [0.0, 0.0]; var aim_k := 0.0; var side_ := 1.0
var empty: Array = [false, false]; var mood := "run"; var mood_k := 0.0; var firing := false; var _v := Vector3.ZERO; var _acc := Vector3.ZERO; var _ear := Vector3.ZERO; var _ear_v := Vector3.ZERO; var _time := 0.0
var _chain: Array = [[], []]; var blade_glow: ShaderMaterial

func build(_kind: String) -> void:
	rim = Color(.62, .80, 1.0) if not twin else Color(.46, .42, 1.0); rim_power = .50 if not twin else 1.7
	var ink := Color(.05, .10, .20); var col := func(c: Color) -> ShaderMaterial: return mat(ink.lerp(c, .06) if twin else c)
	var fur: ShaderMaterial = col.call(Color(.78, .75, .80)); var coat: ShaderMaterial = col.call(Color(.06, .42, .47)); var trim: ShaderMaterial = col.call(Color(.98, .56, .16)); var dark: ShaderMaterial = col.call(Color(.12, .13, .24)); var steel: ShaderMaterial = col.call(Color(.33, .38, .52)); var red := mat(Color(.95, .16, .20)) if not twin else mat(Color(.36, .26, 1.0), .75)
	var glow := mat(Color(.20, .85, 1.0) if not twin else Color(.55, .48, 1.0), 1.5); blade_glow = mat(Color(.80, .97, 1.0), 1.7)
	body = joint(self, Vector3.ZERO); hip = joint(body, REST[0]); chest = joint(hip, Vector3(0, .10, 0)); head = joint(chest, Vector3(0, .47, -.01))
	add(hip, lathe([[0, -.13], [.12, -.10], [.155, 0], [.13, .10], [0, .12]]), dark, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, .82)); add(hip, lathe([[.13, .04], [.165, .05], [.16, .10], [.12, .11]]), trim, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, .84))
	add(chest, lathe([[0, -.02], [.125, 0], [.145, .10], [.205, .27], [.19, .36], [.09, .43], [0, .45]]), coat, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, .74)); add(chest, box(.05, .34, .04), trim, Vector3(0, .20, -.135), Vector3(-7, 0, 0))
	for s: float in [-1.0, 1.0]: add(chest, lathe([[0, 0], [.10, .0], [.12, -.16], [.07, -.24], [0, -.24]], 8), coat, Vector3(.09 * s, .02, .10), Vector3(26, 0, 8 * s), Vector3(1, 1.25, .4))   # coat tails
	add(chest, lathe([[0, -.06], [.11, -.04], [.125, .02], [.07, .09], [0, .10]], 10), trim, Vector3(.235, .34, 0), Vector3(0, 0, -28))   # one shoulder guard
	add(chest, lathe([[.10, -.04], [.175, -.02], [.18, .05], [.11, .09]], 12), red, Vector3(0, .42, .0), Vector3(-8, 0, 0), Vector3(1, 1, .92))
	add(head, lathe([[0, -.03], [.10, 0], [.185, .08], [.232, .20], [.215, .32], [.13, .415], [0, .44]], 16), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, .98)); add(head, lathe([[0, -.05], [.105, 0], [.075, .10], [.03, .165], [0, .175]], 10), fur, Vector3(0, .125, -.17), Vector3(-84, 0, 0), Vector3(1, 1, .82)); add(head, ball(.032, 8), dark, Vector3(0, .15, -.34))
	for s: float in [-1.0, 1.0]:
		add(head, ball(.055, 8), dark if not twin else glow, Vector3(.105 * s, .215, -.185), Vector3(0, -24 * s, -26 * s), Vector3(1.25, .62, .5))
		var ear := joint(head, Vector3(.115 * s, .36, .03)); ear.rotation = Vector3(.62, 0, -.30 * s); ears.append(ear)
		add(ear, lathe([[0, -.04], [.085, 0], [.098, .14], [.055, .40], [0, .58]], 10), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, .42)); add(ear, lathe([[0, .02], [.055, .06], [.06, .16], [.03, .36], [0, .46]], 8), trim, Vector3(0, 0, -.022), Vector3.ZERO, Vector3(1, 1, .42))
	for q: Array in [[.0, .40, .10, 124.0, .40, 0.0], [.10, .33, .11, 136.0, .30, 10.0], [-.10, .33, .11, 136.0, .30, -10.0]]: add(head, lathe([[0, -.05], [.085, .02], [.075, .14], [0, q[4]]], 8), fur, Vector3(q[0], q[1], q[2]), Vector3(q[3], 0, q[5]), Vector3(1, 1, .55))   # fur swept down the neck
	var soft := mat(ink.lerp(Color(.78, .75, .80), .06) if twin else Color(.78, .75, .80), 0.0, false); var tip := mat(ink.lerp(Color(.98, .56, .16), .06) if twin else Color(.98, .56, .16), 0.0, false)
	var at: Node3D = hip; var where := Vector3(0, .02, .10)
	for i in 4:   # a tail that lags behind
		var t := joint(at, where); tail.append(t); at = t; where = Vector3(0, .15, 0); var a: float = [.045, .085, .115, .095][i]; var b: float = [.085, .115, .095, .0][i]; add(t, lathe([[0, -.03], [a, 0], [(a + b) * .52, .08], [b, .15], [0, .17 if i < 3 else .24]], 10), soft if i < 3 else tip)
	# upper arm, lower arm, thigh, shin: right then left. Made one long unit tall, stretched to length
	for s: float in [1.0, -1.0]:
		limbs.append(_bone([[0, -.03], [.062, 0], [.068, .10], [.05, .25], [0, .27]], coat)); var low := _bone([[0, -.03], [.05, 0], [.055, .08], [.082, .15], [.072, .22], [0, .25]], dark); add(low, ball(.062, 8), fur, Vector3(0, .26, 0)); limbs.append(low)
	for s: float in [1.0, -1.0]:
		limbs.append(_bone([[0, -.05], [.092, 0], [.098, .12], [.068, .36], [0, .39]], dark)); var shin := _bone([[0, -.05], [.066, 0], [.085, .10], [.078, .24], [.09, .33], [0, .37]], fur); add(shin, lathe([[.075, .06], [.092, .07], [.094, .11], [.08, .12]], 10), trim); limbs.append(shin)
		limbs.append(joint(body, Vector3.ZERO)); add(limbs[-1], lathe([[0, -.12], [.07, -.09], [.085, .02], [.066, .14], [0, .19]], 10), dark, Vector3(0, .0, -.03), Vector3(-90, 0, 0), Vector3(1, 1, .72))
	for i in 2:
		guns.append(joint(body, Vector3.ZERO)); carries.append("")
	_metal = [steel, dark, glow, trim]; for i in 2: arm(i, "spark")
	sword = joint(body, Vector3.ZERO); add(sword, box(.045, .045, .26), dark, Vector3(0, 0, .02)); add(sword, box(.05, .17, .05), trim, Vector3(0, 0, -.12)); add(sword, lathe([[0, 0], [.055, .02], [.062, .72], [.045, 1.02], [0, 1.24]], 4, true), blade_glow, Vector3(0, 0, -.14), Vector3(-90, 0, 0), Vector3(.30, 1, 1)); sword.visible = false
	scarf = MeshInstance3D.new(); scarf.mesh = ImmediateMesh.new(); scarf.material_override = red; scarf.top_level = true; add_child(scarf)
	for c in 2: for i in 9: _chain[c].append([Vector3.ZERO, Vector3.ZERO])

func _bone(p: Array, m: ShaderMaterial) -> Node3D: var j := joint(body, Vector3.ZERO); add(j, lathe(p, 10), m); return j

func kick(which: int) -> void: recoil[which % 2] = 1.0
func muzzle(which: int) -> Vector3: return guns[which % 2].global_transform * Vector3(0, .07, -float(Armory.BARREL[carries[which % 2]]))

const Armory := preload("res://armory.gd")
var carries: Array[String] = []; var _metal: Array = []; var loose: Array = [null, null]   # loose: the disc on top, gone while it flies
## Put another gun in this hand. Each has an outline of its own, big enough to know from up here.
func arm(i: int, id: String) -> void:
	if carries[i] == id: return
	carries[i] = id; loose[i] = null; var g := guns[i]; var steel: ShaderMaterial = _metal[0]; var dark: ShaderMaterial = _metal[1]; var glow: ShaderMaterial = _metal[2]; var trim: ShaderMaterial = _metal[3]; var fwd := Vector3(-90, 0, 0)
	for n: Node in g.get_children(): if n is MeshInstance3D: parts.erase(n)
	for n: Node in g.get_children(): n.queue_free()
	add(g, box(.05, .13, .07), dark, Vector3(0, -.03, .02), Vector3(14, 0, 0))   # the grip
	match id:
		"clap":   # two fat barrels side by side
			add(g, box(.17, .12, .20), dark, Vector3(0, .06, -.07)); add(g, box(.19, .03, .12), trim, Vector3(0, .13, -.07))
			for s: float in [-1, 1]: add(g, lathe([[0, 0], [.055, 0], [.055, .12], [.068, .13], [.068, .18], [0, .18]], 10), steel, Vector3(.052 * s, .065, -.15), fwd); add(g, lathe([[0, 0], [.042, 0], [0, .01]], 10), glow, Vector3(.052 * s, .065, -.332), fwd)
		"long":   # a long barrel between two swept wings
			add(g, box(.065, .09, .34), steel, Vector3(0, .06, -.08)); add(g, lathe([[0, 0], [.030, 0], [.022, .44], [.034, .45], [.034, .50], [0, .50]], 8), dark, Vector3(0, .07, -.24), fwd); add(g, box(.03, .03, .40), glow, Vector3(0, .115, -.26)); add(g, box(.05, .06, .16), dark, Vector3(0, .15, -.06))
			for s: float in [-1, 1]: add(g, box(.15, .018, .11), trim, Vector3(.10 * s, .075, .02), Vector3(0, 32 * s, 14 * s)); add(g, box(.11, .016, .07), glow, Vector3(.09 * s, .075, .08), Vector3(0, 32 * s, 14 * s))
		"hum":   # a fat drum and three thin barrels
			add(g, lathe([[0, 0], [.10, 0], [.115, .03], [.115, .13], [.10, .16], [0, .16]], 12), steel, Vector3(0, .07, .02), fwd); add(g, lathe([[.117, .06], [.122, .065], [.122, .095], [.117, .10]], 12), glow, Vector3(0, .07, .02), fwd)
			for k in 3: var a := TAU * k / 3 + .52; add(g, lathe([[0, 0], [.024, 0], [.020, .24], [0, .24]], 7), dark, Vector3(cos(a) * .046, .07 + sin(a) * .046, -.12), fwd)
			add(g, lathe([[0, 0], [.062, 0], [.062, .03], [0, .03]], 10), trim, Vector3(0, .07, -.30), fwd)
		"stone":   # a fork with a pebble held between its arms
			add(g, box(.07, .09, .20), steel, Vector3(0, .055, -.06)); for s: float in [-1, 1]: add(g, box(.03, .06, .22), trim, Vector3(.075 * s, .07, -.24), Vector3(0, -8 * s, 0)); add(g, box(.09, .05, .03), dark, Vector3(.04 * s, .07, -.14), Vector3(0, -20 * s, 0))
			add(g, ball(.052, 6), glow, Vector3(0, .07, -.27), Vector3(20, 30, 0))
		"lob":   # a wide mouth with a light down its throat
			add(g, lathe([[0, 0], [.07, 0], [.075, .16], [.085, .24], [.115, .34], [.095, .34], [.07, .26], [0, .24]], 12), steel, Vector3(0, .07, .02), fwd); add(g, lathe([[0, 0], [.085, 0], [0, .02]], 12), glow, Vector3(0, .07, -.27), fwd); add(g, lathe([[.077, .10], [.092, .11], [.092, .15], [.079, .16]], 12), trim, Vector3(0, .07, .02), fwd); add(g, box(.05, .05, .10), dark, Vector3(0, .17, .0))
		"beam":   # a needle, and a ring of thread
			add(g, box(.055, .08, .22), dark, Vector3(0, .055, -.06)); add(g, lathe([[0, 0], [.030, .02], [.016, .28], [0, .50]], 6, true), glow, Vector3(0, .07, -.16), fwd)
			for k in 2: add(g, lathe([[.066, 0], [.092, .010], [.092, .035], [.066, .045]], 12), trim, Vector3(0, .07, -.17 - k * .11), fwd, Vector3.ONE * (1.0 - .25 * k))
		"disc":   # a holder with the disc lying on top
			add(g, box(.07, .06, .22), steel, Vector3(0, .04, -.08)); for s: float in [-1, 1]: add(g, box(.03, .035, .20), trim, Vector3(.10 * s, .07, -.13), Vector3(0, 14 * s, 0))
			var d := joint(g, Vector3(0, .105, -.13)); loose[i] = d; add(d, lathe([[0, -.014], [.16, -.004], [.16, .004], [0, .014]], 8, true), glow); add(d, lathe([[0, 0], [.07, .014], [0, .022]], 8), dark)
		_:
			add(g, box(.062, .10, .30), steel, Vector3(0, .055, -.13)); add(g, box(.072, .035, .24), dark, Vector3(0, .115, -.13)); add(g, box(.076, .02, .20), glow, Vector3(0, .078, -.13)); add(g, lathe([[0, 0], [.028, 0], [.024, .07], [0, .07]], 8), steel, Vector3(0, .07, -.28), fwd)

func sword_hand() -> Vector3: return limbs[1].global_transform * Vector3(0, .26, 0)
func strike(name_: String, sec := .30, d := Vector3.ZERO) -> void: swing = name_; swing_t = 0; swing_len = sec; tilt = tilt_of(name_, d if d != Vector3.ZERO else -global_basis.z)
func swinging() -> bool: return swing != "" and swing_t < swing_len
## Where the blade is, t seconds into a swing: 0 at the start, 1 when it has come all the way round.
static func sweep(t: float) -> float: return 1.0 - pow(1.0 - clampf((t - SWEEP[0]) / SWEEP[1], 0, 1), 2.4)
static func plane(name_: String, d: Vector3) -> Basis: return Basis(Vector3.BACK, tilt_of(name_, d))
## The way the two halves part when this swing cuts something in two.
static func normal(name_: String, d: Vector3) -> Vector3: var n := (Basis.looking_at(d, Vector3.UP) * plane(name_, d)).y; return n if n.y > 0 else -n
## A swing seen edge-on is only a line, so it leans until the camera can see it.
static func tilt_of(name_: String, d: Vector3) -> float:
	var a: float = SWINGS[name_][0]; var b := Basis.looking_at(d, Vector3.UP)
	for k: float in [1.0, .8, -1.0, .6, -.8, .4, -.6, -.4, .2]: if absf((b * Basis(Vector3.BACK, a * k)).y.dot(Vector3(0, .5, .866))) > .40: return a * k
	return 0.0

func animate(dt: float, vel: Vector3, spin := 0.0) -> void:
	if dt <= 0: return
	_time += dt; swing_t += dt; var v := vel.rotated(Vector3.UP, -rotation.y); v.y = 0; var sp := v.length(); var acc := (v - _v) / maxf(dt, .001); _v = v; _acc = _acc.lerp(acc.limit_length(90), 1 - exp(-dt * 16)); var go := clampf(sp / 6.0, 0, 1); var d := v / maxf(sp, .01)
	for i in 2: recoil[i] = move_toward(recoil[i], 0, dt * 9)
	aim_k = move_toward(aim_k, 1.0 if firing else 0.0, dt * (14.0 if firing else 3.2)); stiff = 20.0; want = REST.duplicate()
	_run(dt, v, sp, go, d); _arms()
	match mood:
		"dash": _to([Vector3(0, .58, -.12), Vector3(-.75, 0, 0), Vector3(-.42, 0, 0), Vector3(.85, 0, 0), Vector3(.40, .88, .50), Vector3(-.40, .88, .50), Vector3(.12, .16, .72), Vector3(-.14, .14, -.42)], 34)
		"leap": var k := smoothstep(.1, .9, mood_k); _to([Vector3(0, .84, 0), Vector3(-.35, 0, 0), Vector3(-.15, .2, 0), Vector3(.3, 0, 0), Vector3(.52, 1.12, .12), Vector3(-.50, 1.25, -.05), Vector3(.14, .42, .34 - .5 * k), Vector3(-.14, .56, -.38 + .3 * k)], 18)
		"zip": var aim_ := want[HR] as Vector3; _to([Vector3(0, .88, .06), Vector3(-.42, 0, 0), Vector3(-.10, 0, 0), Vector3(.45, 0, 0), aim_ if firing else Vector3(.13, 1.74, -.05), Vector3(-.13, 1.74, -.05), Vector3(.13, .34 + sin(_time * 7) * .04, .52), Vector3(-.13, .46 + cos(_time * 7) * .04, .62)], 20)
		"fall": _to([Vector3(0, .84, 0), Vector3(.3, 0, 0), Vector3(.2, 0, 0), Vector3(-.4, 0, 0), Vector3(.55, 1.5, 0), Vector3(-.55, 1.5, 0), Vector3(.2, .3, -.3), Vector3(-.2, .3, .2)], 16)
		"slam": _to([Vector3(0, .90, 0), Vector3(-.2, 0, 0), Vector3(.25, 0, 0), Vector3(.1, 0, 0), Vector3(.12, 1.72, .12), Vector3(-.10, 1.66, .10), Vector3(.14, .40, .34), Vector3(-.14, .52, -.20)], 30)
		"land": _to([Vector3(0, .42, -.10), Vector3(-.62, .25, 0), Vector3(-.30, 0, 0), Vector3(.55, 0, 0), Vector3(.30, .42, -.62), Vector3(-.58, .80, .42), Vector3(.24, .05, .46), Vector3(-.20, .05, -.36)], 40)
		"air": _to([Vector3(0, .82, 0), Vector3(-.3, 0, 0), want[CHEST], want[HEAD], want[HR], want[HL], Vector3(.14, .30, .42), Vector3(-.16, .50, -.24)], 26)
		"nova": _to([Vector3(0, .90, .04), Vector3(.22, 0, 0), Vector3(.34, 0, 0), Vector3(.18, 0, 0), Vector3(.25, 1.76, -.02), Vector3(-.25, 1.76, -.02), Vector3(.15, .50, -.30), Vector3(-.13, .20, .34)], 26)
		"hurl": _to([Vector3(0, .92, .10), Vector3(-.55, 0, 0), Vector3(-.80, 0, 0), Vector3(.75, 0, 0), Vector3(.17, .66, -.62), Vector3(-.17, .66, -.62), Vector3(.14, .46, .52), Vector3(-.16, .66, .40)], 44)
		"draw": _to([Vector3(0, .50, .10), Vector3(-.30, -.7, 0), Vector3(-.42, -.45, 0), Vector3(.45, .9, 0), Vector3(-.26, .74, .14), Vector3(-.34, .72, .24), Vector3(.26, .05, -.42), Vector3(-.22, .05, .50)], 26)
	var on := swinging(); var hand := Basis()
	if on: hand = _swing_pose(); stiff = 46.0 if swing_t < .10 else 24.0
	for i in now.size(): now[i] = now[i].lerp(want[i], 1 - exp(-dt * stiff))
	_spring(dt); _squash = move_toward(_squash, 0, dt * 5.0); body.scale = Vector3(1 + _squash * .12, 1 - _squash * .2, 1 + _squash * .12)
	body.transform = Transform3D(Basis.from_euler(Vector3(spin, 0, 0)).scaled_local(body.scale), Vector3(0, .85, 0) - Basis.from_euler(Vector3(spin, 0, 0)) * Vector3(0, .85, 0) * body.scale)
	hip.position = now[HIP]; hip.rotation = now[HIPR] + _lean * .5; chest.rotation = now[CHEST] + _lean * .5; head.rotation = now[HEAD]
	var up := hip.transform * chest.transform
	for i in 2:
		var s := 1.0 - 2.0 * i; var a := up * Vector3(.205 * s, .335, 0); var r := _bend(a, now[HR + i], .25, .26, Vector3(.7 * s, -1, .55)); _lay(limbs[i * 2], a, r[0]); _lay(limbs[i * 2 + 1], r[0], r[1])
		var g := guns[i]; var kick_ := pow(recoil[i], 1.6); g.position = r[1]; g.rotation = Vector3(lerpf(-.55, 0, aim_k) + kick_ * .75, 0, 0) if not on else Vector3(-.4, 0, 0); g.visible = not (on and i == 0) and not mood in ["draw", "nova", "hurl"]; if loose[i]: loose[i].visible = not empty[i]; loose[i].rotation.y = _time * 5.0
		var b := hip.transform * Vector3(.085 * s, -.04, 0); var f: Array = _bend(b, now[FR + i], .37, .36, Vector3(.18 * s, .1, -1)); var foot := limbs[4 + i * 3 + 2]; _lay(limbs[4 + i * 3], b, f[0]); _lay(limbs[4 + i * 3 + 1], f[0], f[1]); foot.position = f[1]; foot.rotation = Vector3(-clampf((now[FR + i].y - .05) * 2.2, 0, 1.1) * (1.0 if now[FR + i].z > -.1 else -.3), hip.rotation.y * .6, 0)
	sword.visible = on or mood == "slam" or mood == "draw"
	if sword.visible: sword.position = limbs[1].transform * Vector3(0, .26, 0); sword.basis = hand if on else Basis.from_euler(Vector3(1.9, 0, 0)) if mood == "slam" else Basis.from_euler(Vector3(.25, PI - .5, 0)); sword.scale = Vector3.ONE * minf(1, .4 + swing_t * 14) if on else Vector3.ONE
	_ear_v += (-_ear * 260 - _ear_v * 13 + Vector3(acc.z, 0, -acc.x).limit_length(60) * -1.6) * dt; _ear = (_ear + _ear_v * dt).limit_length(.7)
	for i in 2: ears[i].rotation = Vector3(.62 + go * .38, 0, -.30 * (1.0 if i == 1 else -1.0)) + Vector3(-_ear.x, 0, _ear.z)
	_wag = lerpf(_wag, clampf(angle_difference(_yaw, global_rotation.y) / maxf(dt, .001) * .06, -.6, .6), 1 - exp(-dt * 12)); _yaw = global_rotation.y
	for i in 4: var k := .5 + i * .3; tail[i].rotation = Vector3((2.05 - go * .45 if i == 0 else -.20) + sin(_time * 3.0 - i * .8) * .07 + sin(_walk * 2 - i * .9) * .12 * go - _ear.x * .35 * k, 0, _wag * k + cos(_walk - i * .8) * .16 * go + sin(_time * 2.1 - i * .7) * .06)
	_cloth(dt)

func _to(p: Array, k: float) -> void:
	for i in p.size(): want[i] = p[i]
	stiff = k

## Feet follow the way you are going, whichever way you face. The chest leans into speed and into turns.
func _run(dt: float, _vv: Vector3, sp: float, go: float, d: Vector3) -> void:
	_walk += dt * (sp / 2.75) * TAU * .5 * (1.0 if sp > .2 else 0.0) * 2.0; var fwd := -d.z; var turn := clampf(-d.x * (1.0 if fwd > -.3 else -1.0), -1, 1) * .55 * go
	want[HIP] = Vector3(0, .80 - .05 * go - .03 * absf(sin(_walk)) * go + sin(_time * 2.6) * .008 - .04 * aim_k * (1 - go), -.03 * go); want[HIPR] = Vector3(-.16 * go * signf(fwd + .3), turn, sin(_walk) * .07 * go)
	want[CHEST] = Vector3(clampf(_acc.z * .006, -.3, .3) - .14 * go * signf(fwd + .3), -turn + sin(_walk) * .14 * go, clampf(-_acc.x * .006, -.28, .28) - d.x * .10 * go); want[HEAD] = Vector3(.24 * go, 0, 0) - Vector3(want[CHEST].x * .4, 0, want[CHEST].z * .6)
	for i in 2:
		var p := _walk + PI * i; var s := 1.0 - 2.0 * i; var reach := .46 * go; var step := d * cos(p) * reach
		want[FR + i] = REST[FR + i].lerp(Vector3(.09 * s, .05, 0), go) + Vector3(step.x, maxf(0, sin(p)) * .36 * go, step.z)

func _arms() -> void:
	for i in 2:
		var s := 1.0 - 2.0 * i; var p := _walk + PI * i; var go := clampf(_v.length() / 6.0, 0, 1); var low := Vector3(.30 * s, .84, -.10).lerp(Vector3(.28 * s, .90, -.06 + cos(p) * .26), go); var up := Vector3(.17 * s, 1.17, -.52)
		var k := pow(recoil[i], 1.6); want[HR + i] = low.lerp(up, aim_k) + Vector3(0, .07, .17) * k
	want[CHEST].y += (recoil[0] - recoil[1]) * .16 * aim_k; want[CHEST].x += (recoil[0] + recoil[1]) * .05

func _swing_pose() -> Basis:
	var q: Array = SWINGS[swing]; var k := sweep(swing_t); var late := clampf((swing_t - .08) / maxf(swing_len - .08, .01), 0, 1); var a: float = lerpf(q[1], q[2], k) + signf(q[2] - q[1]) * .22 * smoothstep(0, 1, late); var p := Basis(Vector3.BACK, tilt)
	var out := p * Vector3(sin(a), 0, -cos(a)); var in_ := clampf(a, -2.2, 2.2); var back := smoothstep(.55, 1.0, late)
	var hand: Vector3 = Vector3(0, q[3] + .08, -.08) + out * .50 + Vector3(.05, 0, 0); want[HR] = hand.lerp(want[HR], back * .6); want[HL] = Vector3(-.12, q[3], .05) - out * .42 + Vector3(-.14, 0, 0)
	want[HIPR] = Vector3(-.18, -in_ * .26, 0); want[CHEST] = Vector3(-.16 - absf(p.x.y) * .10 * cos(a), -in_ * .36, -p.x.y * .22 * sin(a)); want[HEAD] = Vector3(.14, in_ * .42, 0)
	var low := .12 * (1 - back); want[HIP] = Vector3(0, .80 - low, -.12 * (1 - back))
	if mood != "air" and mood != "dash": var s := signf(q[4]); var l := absf(q[4]) * (1 - back * .5); want[FR] = Vector3(.16, .05, -l * s * 1.2 + .04); want[FL] = Vector3(-.16, .05, l * s * 1.2 + .04)
	return Basis.looking_at(out, p.y).orthonormalized()

## Two bones that reach from a to t. pole is the way the knee or elbow points.
func _bend(a: Vector3, t: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	var d := t - a; var l := clampf(d.length(), .06, l1 + l2 - .004); var n := d.normalized() if d.length() > .001 else Vector3.DOWN; var x := (l1 * l1 - l2 * l2 + l * l) / (2 * l); var h := sqrt(maxf(0, l1 * l1 - x * x)); var p := pole - n * pole.dot(n)
	return [a + n * x + (p.normalized() if p.length() > .001 else Vector3.RIGHT) * h, a + n * l]

func _lay(n: Node3D, a: Vector3, b: Vector3) -> void:
	var y := (b - a).normalized(); var x := y.cross(Vector3.BACK); if x.length() < .05: x = y.cross(Vector3.RIGHT)
	x = x.normalized(); n.transform = Transform3D(Basis(x, y, x.cross(y)), a)

## Two long scarf ends: points that lag behind, held a fixed distance apart.
func _cloth(dt: float) -> void:
	var root := chest.global_transform * Vector3(0, .42, .14); var back := global_basis.z; var m: ImmediateMesh = scarf.mesh; m.clear_surfaces(); scarf.global_transform = Transform3D.IDENTITY
	if not is_visible_in_tree(): return
	for c in 2:
		var ch: Array = _chain[c]; var gap := .125 - c * .02; var off := global_basis.x * (.05 - .10 * c)
		if ch[0][0].distance_to(root) > 5: for q: Array in ch: q[0] = root; q[1] = root
		ch[0][0] = root + off
		for i in range(1, ch.size()):
			var q: Array = ch[i]; var was: Vector3 = q[0]; var move: Vector3 = (q[0] - q[1]) * pow(.0009, dt); q[1] = was
			q[0] = was + move.limit_length(.6) + (Vector3(0, -5.5, 0) + back * 7.0 + Vector3(sin(_time * 7 - i * .8 + c * 2), cos(_time * 9 - i * .7 + c), 0) * 5.0) * dt * dt * 6
		for pass_ in 3:
			for i in range(1, ch.size()): var d: Vector3 = ch[i][0] - ch[i - 1][0]; ch[i][0] = ch[i - 1][0] + d.normalized() * minf(d.length(), gap) if d.length() > .0001 else ch[i - 1][0] + back * gap; ch[i][0].y = maxf(ch[i][0].y, global_position.y + .08)
		m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in ch.size():
			var d: Vector3 = (ch[mini(i + 1, ch.size() - 1)][0] - ch[maxi(i - 1, 0)][0]).normalized(); var side := d.cross(Vector3.UP + back * .3); side = side.normalized() if side.length() > .01 else global_basis.x; var up := (side * .55 + Vector3.UP * .8).normalized(); var u := float(i) / (ch.size() - 1); var w := lerpf(.055, .10, sin(u * PI)) * (1.0 if i < ch.size() - 1 else .25); var nn := d.cross(up).normalized()
			if nn.y < 0: nn = -nn
			m.surface_set_normal(nn); m.surface_add_vertex(ch[i][0] + up * w); m.surface_set_normal(nn); m.surface_add_vertex(ch[i][0] - up * w)
		m.surface_end()
