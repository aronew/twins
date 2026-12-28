extends "res://rig.gd"
## The body of Vesper: a sky-jellyfish with a thundercloud under a bell of glass. Forward is -Z, and it is built at full size.
## Six long arms hang from the rim and end in crystal stingers. foe_vesper.gd says what it does; this file only shows it.

const Boss := preload("res://tempest_body.gd")
const CYAN_ := Color(.13, .66, .84); const PINK_ := Color(.90, .25, .58); const TIP := Color(.80, .36, .95); const CORAL := Color(.95, .38, .32); const CORAL2 := Color(.80, .24, .30); const BRASS := Color(.80, .55, .26); const BRASS2 := Color(.50, .31, .20); const STORM := Color(.40, .24, .74); const STORM2 := Color(.27, .14, .54); const STORM3 := Color(.56, .40, .92); const MAGENTA := Color(.86, .36, .96)
const R := 3.0                          # how wide the bell is
## where each arm hangs from the rim (degrees from the front) and its colour
const ARMS := [[-34.0, PINK_], [34.0, PINK_], [-82.0, CYAN_], [82.0, CYAN_], [-132.0, PINK_], [132.0, CYAN_]]
const PUFFS := [[0, .95, .20, 1.30], [-1.20, .92, -.45, .82], [1.18, 1.00, -.42, .86], [-.72, 1.72, -.10, .74], [.62, 1.78, -.05, .80], [-.05, 2.02, .10, .66], [-1.78, .42, -.10, .66], [1.80, .46, -.05, .68], [-1.05, .28, -1.25, .66], [1.02, .30, -1.28, .70], [0, .55, 1.25, 1.05], [-.12, .10, -1.45, .62], [1.62, 1.38, .10, .52], [-1.62, 1.36, .15, .50]]
var bell: Node3D; var storm: Node3D; var gaze: Node3D; var lid: Node3D; var heart: Node3D; var dome: MeshInstance3D; var glass: ShaderMaterial; var puffs: Array = []; var petals: Array = []; var spires: Array = []; var tones: Array = []; var teeth: Node3D
var gold: ShaderMaterial; var gold2: ShaderMaterial; var iris: ShaderMaterial; var arms: Array = []
# what the fight asks for
var high := 2.6; var open := 0.0; var fallen := 0.0; var lights := 0; var crack := 0.0; var bare := false; var swell := 0.0; var look := Vector3.ZERO; var glare := 0.0; var spin := 0.0; var flare := 0.0; var blink := 0.0
## each arm: null and it sways by itself; or [where the stinger is, how: "up", "down" or "out"]
var tips: Array = [null, null, null, null, null, null]; var hot: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; var short: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # short: cut off, and growing back
var _t := 0.0; var _open := 0.0; var _y := 2.6; var _tilt := Vector3.ZERO; var _wink := 2.0; var _spark := 0.0; var _bare := 0.0; var _thud := 0.0

## The tube every arm is bent from.
static func _tube() -> Mesh:
	if _mesh.has("arm"): return _mesh["arm"]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows := 30; var n := 8
	for i in rows:
		for k in n:
			var a := TAU * k / n; var b := TAU * (k + 1) / n; var y := float(i) / rows; var z := float(i + 1) / rows; var q := [Vector3(cos(a), y, sin(a)), Vector3(cos(b), y, sin(b)), Vector3(cos(b), z, sin(b)), Vector3(cos(a), z, sin(a))]
			for v: int in [0, 2, 1, 0, 3, 2]: st.set_normal(Vector3(q[v].x, 0, q[v].z)); st.add_vertex(q[v])
	var m := st.commit(); _mesh["arm"] = m; return m

func build(_kind: String) -> void:
	size_ = 3.0; rim = Color(.72, .78, 1.0); rim_power = .7; body = joint(self, Vector3.ZERO); bell = joint(body, Vector3(0, high, 0)); eye = mat(Color(1.0, .66, .12), .9, false)
	_storm(); _eye(); _rim(); _spires(); _heart(); _dome(); for i in ARMS.size(): _arm(i)
	plant()

func _storm() -> void:
	storm = joint(bell, Vector3(0, .05, 0)); tones = [_cloud(STORM, "a"), _cloud(STORM2, "b"), _cloud(STORM3, "c")]
	for i in PUFFS.size(): var q: Array = PUFFS[i]; var j := joint(storm, Vector3(q[0], q[1], q[2])); add(j, ball(q[3], 12), tones[[1, 0, 2, 2, 0, 2, 1, 0, 0, 1, 1, 1, 2, 0][i]]); puffs.append([j, j.position, q[3]])

func _cloud(c: Color, key: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = preload("res://storm.gdshader"); m.set_shader_parameter("color", c); mats["storm_" + key] = m; return m

func _eye() -> void:
	gaze = joint(storm, Vector3(0, 1.28, -1.30)); var white := mat(Color(1.0, .95, .84), .22, false); var dark := mat(Color(.10, .04, .16), 0.0, false); iris = eye
	add(gaze, ball(.70, 16), white); var look_ := joint(gaze, Vector3.ZERO); look_.name = "look"
	add(look_, lathe([[.38, 0], [.38, .05], [.30, .10], [0, .11]], 16), mat(Color(.62, .30, .06), .25, false), Vector3(0, 0, -.60), Vector3(-90, 0, 0)); add(look_, lathe([[.32, 0], [.32, .07], [.24, .12], [0, .13]], 16), iris, Vector3(0, 0, -.60), Vector3(-90, 0, 0)); add(look_, lathe([[.14, 0], [.14, .06], [0, .08]], 12), dark, Vector3(0, 0, -.69), Vector3(-90, 0, 0), Vector3(.62, 1, 1.35)); add(look_, ball(.07, 8), mat(Color.WHITE, 1.0, false), Vector3(-.13, .15, -.74))
	lid = joint(gaze, Vector3.ZERO); add(lid, lathe([[.80, -.02], [.78, .18], [.66, .44], [.44, .66], [.20, .77], [0, .80]], 14), tones[1]); add(lid, lathe([[.80, -.02], [.84, .05], [.78, .12]], 14), tones[0])

func _rim() -> void:
	var brass := mat(BRASS, .06); var dark := mat(BRASS2); var hoop: Array = []; var w: Array = []; var n := 42
	for i in n + 1: var a := TAU * i / n; var f := cos(a); hoop.append(Vector3(sin(a) * R * 1.03, .06 + .13 * cos(a * 7.0) - .42 * smoothstep(.86, 1.0, f), -cos(a) * R * 1.03)); w.append(.15 + .05 * smoothstep(.86, 1.0, f))
	add(bell, Boss.tube(hoop, w, 6), brass); add(bell, lathe([[R * .98, -.12], [R * 1.0, .10], [R * .92, .16]], 28), dark)
	add(bell, lathe([[0, -.42], [.30, 0], [0, .42]], 4, true), dark, Vector3(0, -.34, -R * 1.07), Vector3.ZERO, Vector3(1, 1, .6)); add(bell, lathe([[0, -.26], [.19, 0], [0, .26]], 4, true), mat(MAGENTA, .5, false), Vector3(0, -.34, -R * 1.13), Vector3.ZERO, Vector3(1, 1, .6))
	var leaf := Boss.hull([Vector3(-.40, .06, .04), Vector3(.40, .06, .04), Vector3(-.50, -.42, -.12), Vector3(.50, -.42, -.12), Vector3(-.24, -.86, -.20), Vector3(.24, -.86, -.20), Vector3(0, -1.14, -.16), Vector3(0, -.36, -.30), Vector3(0, -.40, .02), Vector3(0, .10, -.10)])
	for row in 2:
		for i in 14:
			var a := TAU * (i + (.5 if row else 0.0)) / 14; var f := cos(a); var j := joint(bell, Vector3(sin(a) * R * (.99 if row == 0 else .90), -.06 - .22 * smoothstep(.86, 1.0, f) - row * .10, -cos(a) * R * (.99 if row == 0 else .90))); j.rotation = Vector3(0, -a, 0); var h := joint(j, Vector3.ZERO)
			add(h, leaf, mat(CORAL if row == 0 and i % 2 == 0 else CORAL.lerp(CORAL2, .45) if row == 0 else CORAL2, .05), Vector3.ZERO, Vector3.ZERO, Vector3(1.12, (1.0 if row == 0 else 1.25) * (1.15 if row == 0 and i == 0 else .82), 1.1)); petals.append([h, row, a])
	teeth = joint(bell, Vector3.ZERO); var shard := mat(Color(.55, .92, 1.0), .28, false)   # what is left of the glass once it has burst
	for i in 16: var a := TAU * i / 16 + .1; var h := .55 + .75 * fmod(i * .618, 1.0); var m := add(teeth, lathe([[0, 0], [.34, .02], [0, h]], 3, true), shard, Vector3(sin(a) * R * .97, .08, -cos(a) * R * .97)); m.rotation = Vector3(.12, -a, .25 * sin(i * 2.4)); m.scale = Vector3(1.15, 1, .28)
	teeth.visible = false

func _spires() -> void:
	for i in 3:
		var s: float = [-1.0, 0.0, 1.0][i]; var j := joint(bell, Vector3(s * 1.38, 2.62 - absf(s) * .40, -.10 * absf(s))); j.rotation.z = -s * .46; j.set_meta("rest", j.transform); add(j, lathe([[0, -.12], [.34, -.10], [.40, .06], [.24, .16], [.25, .34], [.38, .44], [.32, .54], [0, .54]], 8, true), mat(BRASS2)); add(j, lathe([[.41, .02], [.44, .06], [.41, .10]], 8, true), mat(BRASS, .06))
		var m := ShaderMaterial.new(); m.shader = BODY; m.set_shader_parameter("color", MAGENTA); m.set_shader_parameter("glow", .30); m.set_shader_parameter("rim", rim); mats["spire%d" % i] = m; add(j, lathe([[0, .40], [.17, .54], [.27, .92], [.18, 1.30], [0, 2.05 if i == 1 else 1.75]], 5, true), m); spires.append([j, m])

## Two halves of cut gold.
func _heart() -> void:
	heart = joint(bell, Vector3(0, .42, -2.02)); gold = mat(Color(1.0, .56, .06), .30, false); gold2 = mat(Color(1.0, .84, .40), .45, false)
	for s: float in [-1.0, 1.0]:
		add(heart, Boss.hull(Boss.pts([Vector3(0, -.62, 0), Vector3(0, .26, 0), Vector3(.24, .47, 0), Vector3(.47, .40, 0), Vector3(.60, .12, 0), Vector3(.42, -.22, 0), Vector3(.24, .16, -.26), Vector3(.24, .16, .26), Vector3(0, .02, -.20), Vector3(0, .02, .20)], s)), gold); add(heart, Boss.hull(Boss.pts([Vector3(.12, .20, -.20), Vector3(.30, .32, -.18), Vector3(.40, .12, -.17), Vector3(.24, .02, -.24), Vector3(.24, .16, -.30)], s)), gold2)

func _dome() -> void:
	glass = ShaderMaterial.new(); glass.shader = preload("res://dome.gdshader"); dome = MeshInstance3D.new(); dome.mesh = lathe([[R, .02], [R * 1.02, .45], [R * .96, 1.15], [R * .78, 1.85], [R * .50, 2.35], [R * .20, 2.60], [0, 2.64]], 14, true); glass.render_priority = 1; dome.material_override = glass; dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; bell.add_child(dome)

func _arm(i: int) -> void:
	var m := ShaderMaterial.new(); m.shader = preload("res://arm.gdshader"); m.set_shader_parameter("color", ARMS[i][1]); m.set_shader_parameter("tip", TIP); m.set_shader_parameter("beat", i * 1.7); var line := ShaderMaterial.new(); line.shader = preload("res://arm_line.gdshader"); line.set_shader_parameter("beat", i * 1.7); m.next_pass = line
	var n := MeshInstance3D.new(); n.mesh = _tube(); n.material_override = m; n.top_level = true; n.custom_aabb = AABB(Vector3(-900, -60, -900), Vector3(1800, 160, 1800)); add_child(n)
	var sting := joint(self, Vector3.ZERO); sting.top_level = true; var pink := ShaderMaterial.new(); pink.shader = BODY; pink.set_shader_parameter("color", MAGENTA.lerp(ARMS[i][1], .25)); pink.set_shader_parameter("glow", .32); pink.set_shader_parameter("rim", rim); mats["sting%d" % i] = pink
	add(sting, lathe([[0, -.30], [.20, .05], [.27, .42], [.15, .95], [0, 1.75]], 4, true), pink); add(sting, lathe([[0, -.42], [.20, -.18], [.24, .02], [.16, .16], [0, .2]], 6, true), mat(BRASS, .06))
	arms.append({"m": m, "line": line, "n": n, "sting": sting, "glow": pink, "p": [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]})

# --- how it moves

func root(i: int) -> Vector3: var a := deg_to_rad(ARMS[i][0]); return bell.global_transform * Vector3(sin(a) * R * .80, -.10, -cos(a) * R * .80)
func out(i: int) -> Vector3: var a := deg_to_rad(ARMS[i][0]); return (global_basis * Vector3(sin(a), 0, -cos(a))).normalized()
func core_at() -> Vector3: return heart.global_position
func tip_of(i: int) -> Vector3: return arms[i].p[3]

## Where the four points of an arm want to be.
func _wish(i: int) -> Array:
	var r_ := root(i); var o := out(i); var up_ := Vector3.UP; var w := sin(_t * 1.15 + i * 1.9); var v := cos(_t * .9 + i * 2.3)
	if tips[i] == null:   # hanging: out, and trailing behind
		var floor_ := global_position.y; var end := r_ + o * (2.5 + .35 * w) + Vector3(0, -1.55 + .35 * v, 0); if i > 1: end = r_ + o * (2.9 + .3 * v) + up_ * (.2 + .5 * w)
		if fallen > .3: end = r_ + o * 2.6; end.y = floor_ + .25
		end.y = maxf(end.y, floor_ + .35); return [r_, r_ + o * 1.7 + up_ * (.55 + .2 * w), r_ + o * (2.7 + .3 * v) + up_ * (.1 if i > 1 else -.2), end]
	var p: Vector3 = tips[i][0]
	match tips[i][1]:
		"up": return [r_, r_ + o * 1.3 + up_ * 2.6, p + up_ * 1.7 + o * .3, p]
		"out": return [r_, r_ + o * 1.6 + up_ * 1.1, p - o * 1.2 + up_ * .7, p]
	var d := (p - r_) * Vector3(1, 0, 1); return [r_, r_ + d * .22 + up_ * 1.9 + o * .9, p + up_ * 4.2 - d * .10, p + up_ * 1.55]

func warm() -> void: teeth.visible = true; dome.visible = true; plant()
func plant() -> void: for i in 6: arms[i].p = _wish(i); _bend(i)
func _bend(i: int) -> void:
	var q: Dictionary = arms[i]; var p: Array = q.p; var d: Vector3 = (p[3] - p[0]) * Vector3(1, 0, 1); var side := d.cross(Vector3.UP).normalized() if d.length() > .05 else out(i).cross(Vector3.UP); var len_ := lerpf(1.0, .42, short[i])
	for m: ShaderMaterial in [q.m, q.line]: m.set_shader_parameter("a", p[0]); m.set_shader_parameter("b", p[1]); m.set_shader_parameter("c", p[2]); m.set_shader_parameter("d", p[3]); m.set_shader_parameter("side", side); m.set_shader_parameter("len", len_); m.set_shader_parameter("beat", _t * 2.3 + i * 1.7); m.set_shader_parameter("sway", .30 if tips[i] == null else .10)
	q.m.set_shader_parameter("hot", hot[i]); q.m.set_shader_parameter("dull", fallen * .5); q.glow.set_shader_parameter("glow", .32 + hot[i] * .9); var s: Node3D = q.sting; var way: Vector3 = (p[3] - p[2]).normalized(); s.visible = short[i] < .12 and visible; s.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way)) if way.dot(Vector3.DOWN) < .9999 else Basis(Vector3.RIGHT, PI), p[3])
	s.scale = Vector3.ONE * (1.0 + hot[i] * .12) * smoothstep(.12, 0.0, short[i])

func pose(dt: float, vel: Vector3, _coil := 0.0, _tumble := 0.0) -> void:
	_spring(dt); _t += dt; var a := 1.0 - exp(-dt * 7.0) if dt > 0 else 1.0; _open = move_toward(_open, open, dt * (6.0 if open > _open else 3.0)); _bare = move_toward(_bare, 1.0 if bare else 0.0, dt * 2.2)
	# it swims: the bell draws in and lets go
	var swim := sin(_t * 2.1); var draw := maxf(0, swim) * .05 * (1 - fallen); _y = lerpf(_y, high + swim * .12 * (1 - _open), a); bell.position.y = _y; bell.scale = Vector3(1.0 - draw, 1.0 + draw * 1.3, 1.0 - draw) * (1.0 + _squash * .05); _squash = move_toward(_squash, 0, dt * 6)
	var v := vel.rotated(Vector3.UP, -rotation.y); _tilt = _tilt.lerp(Vector3(v.z * .05, 0, -v.x * .05), a); bell.rotation = _tilt + _lean * .22 + Vector3(-.10 * _open + .10 * fallen, 0, .16 * fallen + .03 * sin(_t * .8)); spin += dt * flare * 5.0
	# the cloud rolls, and grows once it is free
	var free := maxf(_bare, swell); storm.scale = Vector3.ONE * (1.0 + free * .22 + .02 * sin(_t * 3.1)); storm.position.y = .05 + free * .35
	for i in puffs.size(): var q: Array = puffs[i]; var j: Node3D = q[0]; var w := _t * (.8 + i * .07) + i * 2.1; j.position = q[1] * (1.0 + free * .20) + Vector3(sin(w), cos(w * 1.3) * .8, cos(w)) * (.07 + free * .20); j.scale = Vector3.ONE * (1.0 + sin(w * 1.7) * (.04 + free * .07))
	_spark -= dt; if _spark <= 0: _spark = randf_range(.25, 1.3) * (1.0 - .6 * free); _thud = 1.0
	_thud = move_toward(_thud, 0, dt * 6); for i in 3: tones[i].set_shader_parameter("spark", _thud * (.35 + .5 * free) * (1.0 if i == 2 else .55) + glare * .3)
	# the eye finds you, and blinks
	var d := look.rotated(Vector3.UP, -rotation.y) if look != Vector3.ZERO else Vector3.FORWARD; var to := gaze.get_node("look") as Node3D; to.rotation = to.rotation.lerp(Vector3(.20 + clampf(d.z, -1, 1) * .12 - fallen * .5, clampf(atan2(-d.x, -d.z), -.55, .55), 0), a); gaze.scale = Vector3.ONE * (1.0 + free * .16)
	_wink -= dt; if _wink < 0: _wink = randf_range(2.2, 5.5)
	var shut := maxf(blink, maxf(fallen * .8, 1.0 - clampf(absf(_wink - .10) / .10, 0, 1))); lid.rotation = Vector3(lerpf(.95 - .34 * maxf(free, glare), -1.0, shut), 0, 0); iris.set_shader_parameter("glow", .9 + glare * .8 - fallen * .6)
	# the heart comes out to the front
	var beat := pow(.5 + .5 * sin(_t * (13.0 if open > 0 else 4.0)), 3.0); heart.position = Vector3(0, lerpf(.44, .40, _open), lerpf(lerpf(-2.02, -2.55, _bare), -3.42, _open)); heart.scale = Vector3.ONE * (lerpf(1.0, 1.62, _open) + beat * (.05 + .10 * _open)); heart.rotation.y = sin(_t * 1.3) * .25
	gold.set_shader_parameter("glow", .22 + _open * .22 + beat * .20); gold2.set_shader_parameter("glow", .35 + _open * .30 + beat * .30)
	for q: Array in petals: var front := smoothstep(.55, 1.0, cos(q[2])); (q[0] as Node3D).rotation.x = -(.30 + q[1] * -.16 + .10 * sin(_t * 2.1 - 1.0 + q[2]) + _open * (.35 + .75 * front) + flare * .75 - fallen * .22)
	for i in 3:
		var q: Array = spires[i]; var on: bool = lights > 0 and i < ceili(lights * .5); q[1].set_shader_parameter("color", GOLD_ if on else MAGENTA); q[1].set_shader_parameter("glow", (.9 if on else .30) + .25 * flare + (.25 if on else .0) * sin(_t * 20)); var j: Node3D = q[0]; var rest: Transform3D = j.get_meta("rest")
		if _bare > 0: var w := _t * .9 + TAU * i / 3; var there := Transform3D(Basis(Vector3(cos(w), 0, sin(w)), .30), Vector3(cos(w) * 2.5, 3.25 + .22 * sin(_t * 1.7 + i), sin(w) * 2.1)); j.transform = rest.interpolate_with(there, smoothstep(0, 1, _bare))
	dome.visible = not bare; teeth.visible = bare; glass.set_shader_parameter("crack", crack); glass.set_shader_parameter("flash", _flash); glass.set_shader_parameter("flash_color", _flash_c)
	for i in 6:
		var want := _wish(i); var p: Array = arms[i].p; var k: float = 1.0 - exp(-dt * (30.0 if tips[i] != null and tips[i][1] == "down" else 9.0)) if dt > 0 else 1.0; p[0] = want[0]; for e in [1, 2, 3]: p[e] = (p[e] as Vector3).lerp(want[e], k)
		if tips[i] != null and tips[i][1] == "down": p[3] = want[3]
		arms[i].m.set_shader_parameter("flash", _flash * .8); arms[i].m.set_shader_parameter("flash_color", _flash_c); _bend(i)
	return
const GOLD_ := Color(1.0, .78, .22)
