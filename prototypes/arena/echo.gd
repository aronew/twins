extends Node3D
## The twin. Appears where a dash began. The style decides what it does there and what Swap means.

const T := preload("res://tune.gd"); const Rig := preload("res://rig.gd"); const Fx := preload("res://fx.gd")
const STYLES := ["cross", "dance", "bounce", "thread", "encore", "tag"]
const NAMES := {"cross": "Crossfire", "dance": "Blade Dance", "bounce": "Ricochet", "thread": "Thread", "encore": "Encore", "tag": "Tag Team"}
const HOW := {
	"cross": "Dash past an enemy so it stands between you, and keep firing. Swap: trade places.",
	"dance": "Cuts and dash slashes mark enemies. Swap: Echo cuts every marked one at once.",
	"bounce": "Echo holds a mirror. Shoot Echo, and the shot bounces to the nearest enemy. Swap: trade places.",
	"thread": "A string links you two. Run around enemies to tangle them. Swap: yank them together.",
	"encore": "Each dash, Echo replays your last three seconds. Swap: jump back to where you were.",
	"tag": "With Echo out, cut an enemy to kick it over. Cut it again when it comes back. Swap: spike it.",
}
const FINISH := {"cross": "Trade places", "dance": "Blade Dance", "bounce": "Trick shot", "thread": "Yank", "encore": "Jump back", "tag": "Rally and spike"}
var A
var rig: Node3D; var on := false; var left := 0.0; var pos := Vector3.ZERO; var facing := Vector3.RIGHT; var used := false; var wait := 0.0; var swing := -1.0; var age := 0.0; var glow := 0.0; var stretch := 0.0
var mirror: MeshInstance3D; var string: MeshInstance3D
var dance: Array = []; var dance_t := 0.0; var dance_n := 0; var dance_step := .06; var dancing := false; var dance_from := Vector3.ZERO
var tape: Array = []; var tape_at := 0.0; var tape_i := 0
var rally := 0; var the_ball: Node3D

func setup(arena) -> void:
	A = arena; rig = Rig.new(); rig.ghost = true; add_child(rig); rig.build("kit"); visible = false
	mirror = MeshInstance3D.new(); var d := CylinderMesh.new(); d.top_radius = .72; d.bottom_radius = .72; d.height = .07; d.radial_segments = 6; mirror.mesh = d; mirror.material_override = Rig.paint(Color(.55, .95, 1)); mirror.rotation_degrees.x = 90; mirror.position = Vector3(0, .85, -.6); mirror.visible = false; add_child(mirror)
	string = MeshInstance3D.new(); string.mesh = Rig.box(1, 1, 1); string.material_override = Rig.see_through(Color(.55, 1, 1, .95)); string.top_level = true; string.visible = false; add_child(string)

func has_gun() -> bool: return on and A.style in ["cross", "dance", "tag"]
func life() -> float: return T.v.echo_time if A.style in ["cross", "dance"] else T.v.echo_long

func appear(p: Vector3) -> void:
	if dancing or A.style == "encore" and on or the_ball: return
	on = true; left = life(); age = 0; pos = Vector3(p.x, 0, p.z); used = false; wait = .05; facing = A.kit.aim; A.fx.ring(pos, 1.3, Fx.CYAN, .3); A.sfx.play("echo", .6)
	if A.style == "encore": _rewind_tape()

func leave() -> void:
	on = false; the_ball = null; rally = 0
	if visible: A.fx.puff(pos, 6, Color(.6, 1, 1))

func reset() -> void: on = false; dancing = false; dance.clear(); the_ball = null; rally = 0; A.hold = false

func step(dt: float) -> void:
	age += dt; glow = maxf(0, glow - dt * 5); stretch = maxf(0, stretch - dt * 6)
	if swing >= 0: swing += dt / .24; if swing >= 1: swing = -1
	if dancing: _dance(dt); return
	if not on: return
	left -= dt
	if left <= 0 and not the_ball and A.style != "encore": leave(); return
	var kit = A.kit; var at: Vector3 = kit.aim_at
	match A.style:
		"cross", "dance", "tag":
			var working: bool = kit.firing
			if kit.busy_cutting() and is_instance_valid(kit.cutting) and not kit.cutting.gone: at = kit.cutting.pos; working = true
			var d := at - pos; d.y = 0
			if d.length() > .3: facing = d.normalized()
			wait -= dt
			if working and wait <= 0:
				var gun: String = A.guns[1]; wait = 1.0 / (T.v[gun + "_rate"] * T.v.echo_rate); A.shoot(rig.muzzle(1), facing, gun, "echo", false); rig.kick(1)
		"bounce":
			var d: Vector3 = kit.pos - pos; d.y = 0; facing = d.normalized() if d.length() > .1 else facing
		"thread": _string(dt)
		"encore": _replay()

## Swap pressed. Returns true if it did something.
func swap() -> bool:
	var kit = A.kit
	match A.style:
		"cross", "bounce":
			if not on or used or kit.state != kit.FREE and kit.state != kit.DASH: return false
			used = true; var p: Vector3 = kit.pos; kit.pos = pos; pos = Vector3(p.x, 0, p.z); kit.state = kit.FREE; kit.since_dash = .1; kit.from = pos; kit.safe = maxf(kit.safe, .15); kit.vel = Vector3.ZERO; left = maxf(left, .8)
			if A.ground(pos) < 0: pos = A.back_on(pos)
			A.fx.line(p + Vector3(0, .7, 0), kit.pos + Vector3(0, .7, 0), .5, Fx.CYAN, .22); A.fx.ring(p, 1.4, Fx.CYAN, .3); A.fx.ring(kit.pos, 1.4, Fx.CYAN, .3); A.sfx.play("swap")
			if A.style == "cross": A.did("style", kit.pos, "")
			return true
		"dance": return _begin_dance()
		"thread": return _yank()
		"encore":
			if used and on or kit.history.size() < 60: return false
			var back: Array = kit.history[0]
			for h: Array in kit.history:
				if h[0] <= kit.clock - T.v.encore_back: back = h
			var p: Vector3 = kit.pos; var q: Vector3 = A.back_on(Vector3(back[1].x, 0, back[1].z))
			if p.distance_to(q) < .5: return false
			used = true; kit.pos = q; kit.vel = Vector3.ZERO; kit.state = kit.FREE; kit.safe = maxf(kit.safe, .3); A.fx.line(p + Vector3(0, .7, 0), q + Vector3(0, .7, 0), .6, Fx.VIOLET, .3); A.fx.ring(q, 2.0, Fx.VIOLET); A.sfx.play("slip", .8, 1.4); A.did("style", q, "REWIND"); return true
		"tag":
			if not the_ball or not is_instance_valid(the_ball) or the_ball.gone or A.ground(the_ball.pos) < 0: return false
			var f := the_ball; pos = f.pos - Vector3(0, f.pos.y, 0) + (pos - f.pos).normalized() * .6; pos.y = 0; swing = 0; stretch = 1; var dmg: float = 60.0 + T.v.rally_dmg * rally
			f.pos.y = maxf(f.pos.y, 1.2); f.spike(f.pos, dmg); A.call_out("SPIKE  x%d" % maxi(rally, 1), f.pos, Fx.GOLD); A.fx.star(f.center(), 1.7, Fx.GOLD); A.sfx.play("kick", 1.2, .8); A.freeze(.06); A.score(3 + rally); A.did("style", f.pos, ""); the_ball = null; rally = 0; left = .6; return true
	return false

# --- Blade Dance

func _begin_dance() -> bool:
	if dancing: return false
	var todo: Array = A.foes.filter(func(f: Node3D) -> bool: return not f.gone and f.marks > 0 and f.state != f.FALLING)
	if todo.is_empty(): return false
	dance.clear(); var at: Vector3 = pos if on else A.kit.pos
	dance_from = at
	while todo.size():   # always the nearest one next, so the path reads as a dance
		var best: Node3D = todo[0]
		for f: Node3D in todo: if f.pos.distance_squared_to(at) < best.pos.distance_squared_to(at): best = f
		dance.append(best); todo.erase(best); at = best.pos
	dancing = true; on = true; dance_n = 0; dance_t = 0; dance_step = minf(.075, .60 / dance.size()); pos = dance_from; A.hold = true; A.kit.safe = maxf(A.kit.safe, .4 + dance.size() * dance_step); A.sfx.play("draw", 1.0); A.kit.swing = 0; return true

func _dance(dt: float) -> void:
	dance_t += dt; A.hold = true; swing = clampf(fmod(dance_t, dance_step) / dance_step, 0, .99); stretch = 1
	while dance_n < dance.size() and dance_t >= dance_n * dance_step + .06:
		var f: Node3D = dance[dance_n]; dance_n += 1
		if not is_instance_valid(f) or f.gone: continue
		var was := pos; var d: Vector3 = f.pos - was; d.y = 0; d = d.normalized() if d.length() > .05 else facing; facing = d; pos = f.pos + d * (f.r + .7); pos.y = 0
		A.fx.line(was + Vector3(0, .8, 0), pos + Vector3(0, .8, 0), .7, Fx.CYAN, .5)
		for i in f.marks: var a := randf() * TAU; var v: Vector3 = Vector3(cos(a), sin(a) * .8, sin(a) * .6) * (1.6 + f.r); A.fx.line(f.center() - v, f.center() + v, .42, Color.WHITE, .45)
		A.sfx.play("swing", .9, 1.1 + dance_n * .09, .02, .02); A.sfx.play("mark", .8, 1.0 + dance_n * .12, .0, .02)
	if dance_t < dance.size() * dance_step + .30: return
	var n := dance.size(); var each: float = T.v.dance_dmg * (1.0 + .15 * (n - 1)); dancing = false; A.hold = false; var mid := Vector3.ZERO
	for f: Node3D in dance:
		if not is_instance_valid(f) or f.gone: continue
		mid += f.pos / n; var m: int = f.marks; f.marks = 0; f.push((f.pos - A.kit.pos).normalized() * 5); f.stun(.5); A.fx.star(f.center(), 1.2 + f.r, Fx.CYAN, .16); f.hurt(each * m, "mark", f.pos, "echo")
	A.sfx.play("finish", 1.1); A.freeze(.08, true); A.kick(Vector3(.4, 0, .2)); A.rumble(1, .2); A.score(3 + n * 2); A.did("style", mid, "BLADE DANCE  x%d" % n); dance.clear(); left = .35; pos = A.back_on(pos)

# --- Ricochet

func ping() -> void: glow = 1; A.sfx.play("bounce", .8, 1.0, .10, .03); A.fx.star(pos + Vector3(0, .85, 0) + facing * .7, .8)

# --- Thread

func _string(dt: float) -> void:
	var kit = A.kit; var k: Vector3 = Vector3(kit.pos.x, 0, kit.pos.z); var d: Vector3 = k - pos; facing = d.normalized() if d.length() > .1 else facing
	if d.length() < .8: return
	for f: Node3D in A.foes:
		if f.gone or f.waiting() or f.up() or A.off_line(f.pos, pos, k) > f.r + .22: continue
		f.tangle(); f.hurt(28 * dt, "thread", f.pos, "string")

func _yank() -> bool:
	if not on: return false
	var caught: Array = A.foes.filter(func(f: Node3D) -> bool: return not f.gone and f.tangled > 0)
	if caught.is_empty(): return false
	var mid := Vector3.ZERO
	for f: Node3D in caught: mid += f.pos / caught.size()
	mid = A.back_on(Vector3(mid.x, 0, mid.z)); var n := caught.size()
	for f: Node3D in caught:
		var d: Vector3 = mid - f.pos; d.y = 0; A.fx.line(f.center(), mid + Vector3(0, .8, 0), .4, Fx.CYAN, .25); f.tangled = 0; f.hurt(T.v.thread_dmg * (1 + .15 * (n - 1)), "thread", f.pos, "string")
		if f.gone: continue
		f.vel = d * (6.8 if f.kind != "shell" else 2.5); f.bump = .5; f.daze(1.2)
	A.fx.ring(mid, 2.6, Fx.CYAN); A.sfx.play("snap", 1.1); A.freeze(.05); A.kick(Vector3(0, 0, .25)); A.score(n * 2.5); A.did("style", mid, "YANK  x%d" % n); left = .3; return true

# --- Encore

func _rewind_tape() -> void:
	tape.clear(); var start: float = A.kit.clock - T.v.encore_back
	for h: Array in A.kit.history: if h[0] >= start: tape.append(h)
	tape_i = 0; tape_at = 0
	if tape.is_empty(): leave()

func _replay() -> void:
	if tape_i >= tape.size(): leave(); return
	tape_at = age + float(tape[0][0])
	while tape_i < tape.size() and tape[tape_i][0] <= tape_at:
		var h: Array = tape[tape_i]; tape_i += 1; pos = h[1]; facing = h[2]
		for e: Array in h[3]:
			var d: Vector3 = _help(e[2])
			if e[0] == "shot": A.shoot(rig.muzzle(randi() % 2), d, e[1], "echo", false)
			elif e[0] == "slam": A.shock(Vector3(pos.x, 0, pos.z), T.v.slam_size, T.v.slam_dmg * .6, "slam", 4.0, false, null, "echo")
			elif e[0] == "slash":
				A.fx.line(e[3] + Vector3(0, .8, 0), e[4] + d * 1.3 + Vector3(0, .8, 0), 1.0, Fx.CYAN, .3)
				for f: Node3D in A.foes: if not f.gone and A.off_line(f.pos, e[3], e[4]) < f.r + .75: f.hurt(T.v.slash_dmg, "slash", f.pos - d, "echo")
			elif e[0] == "cut":
				swing = 0; A.fx.arc(pos + Vector3(0, .85, 0), d, T.v.cut_reach + .4, 2.2, 1, Fx.CYAN); A.sfx.play("swing", .4)
				for f: Node3D in A.in_arc(pos, d, T.v.cut_reach, 2.1): f.hurt(T.v.cut_dmg, "cut", pos, "echo"); f.push(d * 2)

## The past aims where you aimed, nudged toward whoever is there now.
func _help(d: Vector3) -> Vector3:
	var best := d; var score := .88
	for f: Node3D in A.foes:
		if f.gone or f.waiting(): continue
		var to: Vector3 = f.pos - pos; to.y = 0
		if to.length() < 14 and d.dot(to.normalized()) > score: score = d.dot(to.normalized()); best = to.normalized()
	return best

# --- Tag Team

func serve(f: Node3D) -> bool:
	if the_ball or f.pos.distance_to(pos) < 1.0: return false
	rally = 0; the_ball = f; f._calm(); f.vy = 0; f.vel = Vector3.ZERO; _send(f, "echo", .42); A.sfx.play("kick", 1.0); return true

func _send(f: Node3D, to: String, sec: float) -> void: f.ball = {"to": to, "from": f.pos, "t": 0.0, "dur": sec, "high": 1.3 if to == "echo" else 2.3, "hit": []}

func carry(f: Node3D, dt: float) -> void:
	var b: Dictionary = f.ball; b.t += dt / b.dur; var kit = A.kit; var goal: Vector3 = pos if b.to == "echo" else Vector3(kit.pos.x, 0, kit.pos.z); var k := minf(b.t, 1.0)
	f.pos = Vector3(b.from.x, 0, b.from.z).lerp(goal, k); f.pos.y = lerpf(b.from.y, .5, k) + 4 * b.high * k * (1 - k); f.stunned = .3; left = maxf(left, .6)
	for o: Node3D in A.foes:
		if o == f or o.gone or o.waiting() or b.hit.has(o) or o.ball.size(): continue
		if Vector2(o.pos.x - f.pos.x, o.pos.z - f.pos.z).length() < o.r + f.r and f.pos.y < 2.2: b.hit.append(o); o.hurt(35, "bowl", f.pos, "bowl"); o.push((goal - f.pos).normalized() * 7); A.fx.star(o.center(), .9, Fx.GOLD); A.sfx.play("kick", .7, 1.4)
	if k < 1: return
	if b.to == "echo":
		if not on: f.ball = {}; the_ball = null; return
		rally += 1; swing = 0; facing = (kit.pos - pos).normalized(); _send(f, "kit", .72); _hit(f, pos)
	else:
		f.ball = {}; the_ball = null; f.pos = A.back_on(f.pos); f.pos.y = 0; f.daze(1.0); A.fx.puff(f.pos, 6); f.rig.squash(1); rally = 0; left = .5

## Kit's blade met the enemy in the air: send it back, harder.
func volley(f: Node3D) -> void:
	if f.ball.get("to", "") != "kit" or f.ball.t < .45: return
	rally += 1; _send(f, "echo", maxf(.24, .42 - rally * .02)); _hit(f, A.kit.pos)
	if rally >= 3: A.did("style", f.pos, "")

func _hit(f: Node3D, from: Vector3) -> void:
	A.fx.star(f.center(), 1.2, Fx.GOLD); A.sfx.play("kick", 1.0, .9 + rally * .07, .02, .02); A.kick((f.pos - from).normalized() * .15); A.score(1.5)
	if rally > 1: A.call_out("RALLY  x%d" % rally, f.pos, Fx.GOLD)
	f.hurt(T.v.rally_dmg * (1 + .25 * (rally - 1)), "kick", from, "tag")
	if f.gone: f.ball = {}; the_ball = null; rally = 0; left = .5

func show_body(dt: float) -> void:
	visible = on; string.visible = on and A.style == "thread" and not dancing
	if not on: return
	position = pos; rig.face(facing, dt, 30); rig.pose(dt, Vector3.ZERO if A.style != "encore" else facing * 6, stretch, swing, 1)
	if not dancing and left < .3 and A.style != "encore": rig.scale = Vector3.ONE * clampf(left / .3, .01, 1)
	else: rig.scale = Vector3.ONE * lerpf(1.35, 1.0, minf(1, age / .12))
	mirror.visible = A.style == "bounce"; rig.guns[0].visible = A.style != "bounce"; rig.guns[1].visible = A.style != "bounce"
	if mirror.visible: mirror.global_position = pos + Vector3(0, .85, 0) + facing * .62; mirror.global_basis = Basis.looking_at(facing, Vector3.UP) * Basis(Vector3.RIGHT, PI / 2) * Basis().scaled(Vector3.ONE * (1 + glow * .25))
	if string.visible:
		var a := pos + Vector3(0, .75, 0); var b: Vector3 = A.kit.pos + Vector3(0, .75, 0); var d := b - a
		if d.length() > .1: string.global_transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP).scaled_local(Vector3(.07 + .03 * sin(age * 30), .07, d.length())), (a + b) * .5)
