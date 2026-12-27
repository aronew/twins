extends Node3D
## The twin. Appears where a dash began. The style decides what it does there and what Swap means.

const T := preload("res://tune.gd"); const Hero := preload("res://hero.gd"); const Fx := preload("res://fx.gd")
const STYLES := ["cross", "dance", "bounce", "thread", "encore", "tag"]
const NAMES := {"cross": "Crossfire", "dance": "Blade Dance", "bounce": "Ricochet", "thread": "Thread", "encore": "Encore", "tag": "Relay"}
const HOW := {
	"cross": "Dash past an enemy so it stands between you, and keep firing. Swap: trade places.",
	"dance": "Cuts and dash slashes mark enemies. Swap: Echo cuts every marked one at once.",
	"bounce": "Shoot Echo, and Echo's blade sends the shot into the nearest enemy. Swap: trade places.",
	"thread": "A wire links you two. Run around enemies to catch them in it. Swap: pull it tight.",
	"encore": "Each dash, Echo replays your last three seconds. Swap: jump back to where you were.",
	"tag": "With Echo out, cut an enemy to lift it between you. Take turns cutting through it. Swap: finish it together.",
}
const FINISH := {"cross": "Trade places", "dance": "Blade Dance", "bounce": "Deflect", "thread": "Pull tight", "encore": "Jump back", "tag": "Relay finish"}
const HUE := Color(.46, .42, 1.0)   # Kit cuts in cyan, Echo in violet
var A
var rig: Node3D; var on := false; var left := 0.0; var pos := Vector3.ZERO; var facing := Vector3.RIGHT; var used := false; var wait := 0.0; var age := 0.0; var working := false; var flip := false; var high := 0.0; var moved := 0.0; var _last := Vector3.ZERO
var wire: MeshInstance3D; var wire_mat: ShaderMaterial
var dance: Array = []; var dance_t := 0.0; var dance_n := 0; var dance_step := .06; var dancing := false; var dance_from := Vector3.ZERO; var dance_planes: Array = []
var tape: Array = []; var tape_at := 0.0; var tape_i := 0
var rally := 0; var the_ball: Node3D

func setup(arena) -> void:
	A = arena; rig = Hero.new(); rig.twin = true; add_child(rig); rig.build("echo"); visible = false
	wire = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(2, 2); wire.mesh = q; wire_mat = ShaderMaterial.new(); wire_mat.shader = Fx.SH; wire_mat.set_shader_parameter("mode", 9); wire_mat.set_shader_parameter("tint", Fx.CYAN); wire_mat.set_shader_parameter("grain", A.fx.grain); wire.material_override = wire_mat; wire.top_level = true; wire.visible = false; wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(wire)

func has_gun() -> bool: return on and A.style in ["cross", "dance", "tag"]
func life() -> float: return T.v.echo_time if A.style in ["cross", "dance"] else T.v.echo_long

func appear(p: Vector3) -> void:
	if dancing or A.style == "encore" and on or the_ball: return
	on = true; left = life(); age = 0; pos = Vector3(p.x, 0, p.z); _last = pos; used = false; wait = .05; facing = A.kit.aim; high = 0; A.fx.light(pos, HUE, 2.0, .12); A.fx.burst(pos + Vector3(0, .8, 0), 6, HUE, 7, Vector3.ZERO, .05); A.sfx.play("echo", .5)
	if A.style == "encore": _rewind_tape()

func leave() -> void:
	if on and visible: A.fx.ghost(rig, HUE, .28); A.fx.burst(pos + Vector3(0, .9, 0), 5, HUE, 5, Vector3.ZERO, .05)
	on = false; the_ball = null; rally = 0

func reset() -> void: on = false; dancing = false; dance.clear(); the_ball = null; rally = 0; A.hold = false; rig.swing = ""

## Move there so fast you only see the cut it leaves.
func blink(to: Vector3, d: Vector3, swing: String, w := .55, life_ := .30) -> void:
	var was := pos; A.fx.ghost(rig, HUE, .24); facing = d; pos = to; rig.global_position = to; rig.face(d); rig.strike(swing, .30, d); A.fx.line(was + Vector3(0, .9, 0), to + Vector3(0, .9, 0) + d * .6, w, HUE, life_, 1, 1.2)

func step(dt: float) -> void:
	age += dt; working = false
	if dancing: _dance(dt); return
	if not on: return
	left -= dt; high = move_toward(high, 0, dt * 6)
	if left <= 0 and not the_ball and A.style != "encore": leave(); return
	var kit = A.kit; var at: Vector3 = kit.aim_at
	match A.style:
		"cross", "dance", "tag":
			working = kit.firing and not the_ball
			if kit.busy_cutting() and is_instance_valid(kit.cutting) and not kit.cutting.gone and not the_ball: at = kit.cutting.pos; working = true
			var d := at - pos; d.y = 0
			if d.length() > .3 and not the_ball: facing = d.normalized()
			wait -= dt
			if working and wait <= 0:
				var gun: String = A.guns[1]; wait = 1.0 / (T.v[gun + "_rate"] * T.v.echo_rate); A.shoot(rig.muzzle(1), facing, gun, "echo", false); rig.kick(1)
		"bounce":
			var d: Vector3 = kit.pos - pos; d.y = 0; if d.length() > .1 and not rig.swinging(): facing = d.normalized()
		"thread": _wire(dt)
		"encore": _replay()

## Swap pressed. Returns true if it did something.
func swap() -> bool:
	var kit = A.kit
	match A.style:
		"cross", "bounce":
			if not on or used or kit.state != kit.FREE and kit.state != kit.DASH: return false
			used = true; A.fx.ghost(kit.rig, Fx.CYAN, .30); A.fx.ghost(rig, HUE, .30); var p: Vector3 = kit.pos; kit.pos = pos; pos = Vector3(p.x, 0, p.z); kit.state = kit.FREE; kit.since_dash = .1; kit.from = pos; kit.safe = maxf(kit.safe, .15); kit.vel = Vector3.ZERO; kit.slide_left = 0; kit.boost = .2; left = maxf(left, .8)
			if A.ground(pos) < 0: pos = A.back_on(pos)
			var o := Vector3(0, .8, 0); A.fx.line(p + o, kit.pos + o, .55, Fx.CYAN, .24, 1, 1.2); A.fx.line(kit.pos + o * .6, p + o * .6, .40, HUE, .28); A.fx.light(kit.pos, Fx.CYAN, 3, .12); A.fx.light(pos, HUE, 3, .12); A.kick((kit.pos - p).normalized() * .15); A.sfx.play("swap")
			if A.style == "cross": A.did("style", kit.pos)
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
			used = true; A.fx.ghost(kit.rig, HUE, .4); kit.pos = q; kit.vel = Vector3.ZERO; kit.slide_left = 0; kit.state = kit.FREE; kit.safe = maxf(kit.safe, .3); A.fx.line(p + Vector3(0, .8, 0), q + Vector3(0, .8, 0), .7, HUE, .34); A.fx.ring(q, 2.2, HUE, .3); A.fx.light(q, HUE, 4, .16); A.sfx.play("slip", .8, 1.4); A.did("style", q); return true
		"tag": return _finish()
	return false

# --- Blade Dance: a line through every marked enemy, a held breath, then they all come apart at once

func _begin_dance() -> bool:
	if dancing: return false
	var todo: Array = A.foes.filter(func(f: Node3D) -> bool: return not f.gone and f.marks > 0 and f.state != f.FALLING)
	if todo.is_empty(): return false
	dance.clear(); dance_planes.clear(); var at: Vector3 = pos if on else A.kit.pos
	dance_from = at
	while todo.size():   # always the nearest one next, so the path reads as a dance
		var best: Node3D = todo[0]
		for f: Node3D in todo: if f.pos.distance_squared_to(at) < best.pos.distance_squared_to(at): best = f
		dance.append(best); todo.erase(best); at = best.pos
	dancing = true; on = true; dance_n = 0; dance_t = 0; dance_step = minf(.060, .48 / dance.size()); pos = dance_from; A.hold = true; A.kit.safe = maxf(A.kit.safe, .4 + dance.size() * dance_step); A.sfx.play("draw", 1.0); return true

func _dance(dt: float) -> void:
	dance_t += dt; A.hold = true
	while dance_n < dance.size() and dance_t >= dance_n * dance_step + .07:
		var f: Node3D = dance[dance_n]; dance_n += 1
		if not is_instance_valid(f) or f.gone: dance_planes.append(Vector3.UP); continue
		var d: Vector3 = f.pos - pos; d.y = 0; d = d.normalized() if d.length() > .05 else facing; var to: Vector3 = f.pos + d * (f.r + .9); to.y = 0
		flip = not flip; var sw := "cut0" if flip else "cut1"; blink(to, d, sw, .40, .62); dance_planes.append(Hero.normal(sw, d)); f.rig.jolt(d, 5)
		for i in f.marks: var a := randf() * PI; A.fx.slit(f.center(), Vector3(cos(a), sin(a) * .8, sin(a) * .5), 1.1 + f.r * 1.3, Fx.WHITE, .55)
		A.sfx.play("slice", .8, 1.0 + dance_n * .07, .02, .02)
	if dance_t < dance.size() * dance_step + .27: return
	var n := dance.size(); var each: float = T.v.dance_dmg * (1.0 + .15 * (n - 1)); dancing = false; A.hold = false; var mid := Vector3.ZERO
	for i in n:
		var f: Node3D = dance[i]
		if not is_instance_valid(f) or f.gone: continue
		mid += f.pos / n; var m: int = f.marks; var o: Vector3 = f.pos - A.kit.pos; o.y = 0; f.marks = 0; f.push(o.normalized() * 5); f.stun(.5); A.cut_plane = dance_planes[i] if i < dance_planes.size() else Vector3.UP
		A.fx.star(f.center(), 1.2 + f.r, HUE, .16); A.fx.burst(f.center(), 12, HUE, 16, Vector3.ZERO, .07); f.hurt(each * m, "mark", f.pos - o.normalized(), "echo")
	A.sfx.play("finish", 1.1); A.freeze(.09, true); A.kick(Vector3(.3, 0, .2)); A.punch = 1.2; A.rumble(1, .2); A.score(3 + n * 2); A.did("style", mid); dance.clear(); left = .35; pos = A.back_on(pos)

# --- Ricochet: Echo's blade turns your shots toward the nearest enemy

func ping(d: Vector3) -> void:
	facing = d; flip = not flip; rig.strike("cut0" if flip else "cut1", .20, d); A.fx.slash(pos, d, "cut0" if flip else "cut1", 1.7, HUE, .16, .8); A.fx.star(pos + Vector3(0, 1.0, 0) + d * .7, .8, Fx.WHITE, .07); A.fx.burst(pos + Vector3(0, 1.0, 0) + d * .7, 4, Fx.GOLD, 14, d, .05); A.sfx.play("bounce", .6, 1.0, .08, .04)

# --- Thread

func _wire(dt: float) -> void:
	var kit = A.kit; var k: Vector3 = Vector3(kit.pos.x, 0, kit.pos.z); var d: Vector3 = k - pos; facing = d.normalized() if d.length() > .1 else facing
	if d.length() < .8: return
	for f: Node3D in A.foes:
		if f.gone or f.waiting() or f.up() or A.off_line(f.pos, pos, k) > f.r + .22: continue
		f.tangle(); f.hurt(28 * dt, "thread", f.pos, "string")
		if randf() < dt * 22: A.fx.burst(f.center(), 2, Fx.CYAN, 9, Vector3.ZERO, .045)

func _yank() -> bool:
	if not on: return false
	var caught: Array = A.foes.filter(func(f: Node3D) -> bool: return not f.gone and f.tangled > 0)
	if caught.is_empty(): return false
	var mid := Vector3.ZERO
	for f: Node3D in caught: mid += f.pos / caught.size()
	mid = A.back_on(Vector3(mid.x, 0, mid.z)); var n := caught.size(); A.cut_plane = Vector3.UP
	for f: Node3D in caught:
		var d: Vector3 = mid - f.pos; d.y = 0; A.fx.line(f.center() - d.normalized() * 1.5, mid + Vector3(0, .8, 0), .30, Fx.CYAN, .22); A.fx.slit(f.center(), Vector3(d.z, 0, -d.x) if d.length() > .1 else Vector3.RIGHT, 1.0 + f.r, Fx.WHITE); f.tangled = 0; f.hurt(T.v.thread_dmg * (1 + .15 * (n - 1)), "cut" if not f.armour else "thread", f.pos, "string")
		if f.gone: continue
		f.vel = d * (6.8 if f.kind != "shell" else 2.5); f.bump = .5; f.daze(1.2)
	A.fx.ring(mid, 2.6, Fx.CYAN, .24); A.fx.light(mid, Fx.CYAN, 5, .16); A.sfx.play("snap", 1.1); A.freeze(.06, true); A.punch = .8; A.kick(Vector3(0, 0, .22)); A.score(n * 2.5); A.did("style", mid); left = .3; return true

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
			if e[0] == "shot": working = true; A.shoot(rig.muzzle(randi() % 2), d, e[1], "echo", false); rig.aim_k = 1
			elif e[0] == "slam": A.shock(Vector3(pos.x, 0, pos.z), T.v.slam_size, T.v.slam_dmg * .6, "slam", 4.0, false, null, "echo")
			elif e[0] == "slash":
				A.fx.line(e[3] + Vector3(0, .9, 0), e[4] + d * 1.3 + Vector3(0, .9, 0), .7, HUE, .28); A.cut_plane = Hero.normal("dash", d); rig.strike("dash", .3, d)
				for f: Node3D in A.foes: if not f.gone and A.off_line(f.pos, e[3], e[4]) < f.r + .75: f.hurt(T.v.slash_dmg, "slash", f.pos - d, "echo")
			elif e[0] == "cut":
				var sw := "cut%d" % (int(e[1]) % 3); rig.strike(sw, .3, d); facing = d; A.fx.slash(pos, d, sw, T.v.cut_reach + .35, HUE, .24); A.cut_plane = Hero.normal(sw, d); A.sfx.play("swing", .4)
				for f: Node3D in A.in_arc(pos, d, T.v.cut_reach, 2.1): f.hurt(T.v.cut_dmg, "cut", pos, "echo"); f.push(d * 2)

## The past aims where you aimed, nudged toward whoever is there now.
func _help(d: Vector3) -> Vector3:
	var best := d; var score := .88
	for f: Node3D in A.foes:
		if f.gone or f.waiting(): continue
		var to: Vector3 = f.pos - pos; to.y = 0
		if to.length() < 14 and d.dot(to.normalized()) > score: score = d.dot(to.normalized()); best = to.normalized()
	return best

# --- Relay: the enemy hangs in the air between you, and you take turns cutting straight through it

func serve(f: Node3D) -> bool:
	if the_ball or f.pos.distance_to(pos) > 14: return false
	rally = 0; the_ball = f; f._calm(); f.vy = 0; f.vel = Vector3.ZERO; f.ball = {"to": "echo", "t": 0.0, "dur": .16, "drift": A.kit.cut_dir * 3.0, "spin": 3.0}; return true

## One step of an enemy held between the two. t runs from 0 to 1 over each turn.
func carry(f: Node3D, dt: float) -> void:
	var b: Dictionary = f.ball; b.t += dt / b.dur; var kit = A.kit; b.drift *= maxf(0, 1 - 7 * dt); f.pos = A.back_on(A.push_out(f.pos + b.drift * dt, f.r)); f.pos.y = lerpf(f.pos.y, .75, 1 - exp(-dt * 16)); f.stunned = .3; left = maxf(left, .6)
	if b.t < 1: return
	if b.to == "echo":
		if not on: f.ball = {}; the_ball = null; return
		var d: Vector3 = f.pos - pos; d.y = 0; d = d.normalized() if d.length() > .1 else -kit.aim; var side := d
		if side.dot((kit.pos - f.pos).normalized()) > .7: side = side.rotated(Vector3.UP, .9)   # come out beside Kit, not on top of them
		var to: Vector3 = A.back_on(Vector3(f.pos.x, 0, f.pos.z) + side * (f.r + 1.5)); flip = not flip; var sw := "cut0" if flip else "cut1"; blink(to, d, sw); high = .55; A.fx.slash(Vector3(f.pos.x, .25, f.pos.z) - d * .5, d, sw, 2.3, HUE, .24); f.ball = {"to": "kit", "t": 0.0, "dur": .95, "drift": d * 4.0, "spin": b.spin + 1.0}; rally += 1; _pass(f, d, sw, HUE, "echo")
	else: f.ball = {}; the_ball = null; f.pos = A.back_on(f.pos); f.vy = -4; f.daze(1.0); rally = 0; left = .5

## Kit's turn: you went through it, so now Echo comes back the other way, a little sooner each time.
func volley(f: Node3D) -> void:
	if f.ball.get("to", "") != "kit": return
	rally += 1; f.ball = {"to": "echo", "t": 0.0, "dur": maxf(.09, .20 - rally * .012), "drift": A.kit.cut_dir * 4.0, "spin": float(f.ball.spin) + 1.0}; _pass(f, A.kit.cut_dir, A.kit.CUTS[A.kit.cut_i], Fx.CYAN, "kit")
	if rally >= 3: A.did("style", f.pos)

func _pass(f: Node3D, d: Vector3, sw: String, c: Color, who: String) -> void:
	A.kit.contact(f, d, sw, c); A.sfx.play("cut", 1.0, .95 + rally * .05, .02, .02); A.kick(d * .13); A.freeze(.025, true); A.score(1.5); A.cut_plane = Hero.normal(sw, d); var dmg: float = T.v.rally_dmg * (1 + .25 * (rally - 1))
	for o: Node3D in A.near(f.pos, 1.7):   # whoever stands too close is cut as well
		if o != f and o.ball.is_empty(): o.hurt(dmg * .7, "cut", f.pos - d, "tag"); o.push(d * 4)
	f.hurt(dmg, "kick", f.pos - d, "tag")
	if f.gone: f.ball = {}; the_ball = null; rally = 0; left = .5

## Both at once, from both sides.
func _finish() -> bool:
	if not the_ball or not is_instance_valid(the_ball) or the_ball.gone or A.ground(the_ball.pos) < 0: return false
	var f := the_ball; var kit = A.kit; var d: Vector3 = f.pos - kit.pos; d.y = 0; d = d.normalized() if d.length() > .1 else kit.aim; var side := d.rotated(Vector3.UP, 1.1); var at := Vector3(f.pos.x, 0, f.pos.z); var o := Vector3(0, .9, 0)
	A.fx.ghost(kit.rig, Fx.CYAN, .3); A.fx.line(kit.pos + o, at + d * 2.6 + o, .8, Fx.CYAN, .34, 1, 1.3); kit.pos = A.back_on(A.push_out(at + d * (f.r + 1.3), .4)); kit.cut_dir = d; kit.cut_t = -1; kit.slide_left = 0; kit.vel = Vector3.ZERO; kit.state = kit.FREE; kit.safe = maxf(kit.safe, .35); kit.rig.strike("cut0", .42, d); kit.look_t = .30; kit.look = d
	pos = A.back_on(at - side * 2.6); blink(A.back_on(A.push_out(at + side * (f.r + 1.3), .4)), side, "cut1", .8, .34)
	var dmg: float = 60.0 + T.v.rally_dmg * rally; A.cut_plane = Hero.normal("cut0", d); f.pos.y = maxf(f.pos.y, 1.0); f.ball = {}
	A.fx.star(f.center(), 2.2, Fx.WHITE, .16); A.fx.burst(f.center(), 26, Fx.CYAN, 20, d); A.fx.burst(f.center(), 26, HUE, 20, side); A.fx.light(f.pos, HUE, 6, .2, 9); A.sfx.play("finish", 1.0, 1.15); A.freeze(.09, true); A.punch = 1.2; A.kick(d * .3); A.score(3 + rally); A.did("style", f.pos); the_ball = null; rally = 0; left = .6
	if f.hp <= dmg: f.hurt(dmg, "kick", f.pos - d, "tag")
	else: f.spike(at, dmg)
	return true

func show_body(dt: float) -> void:
	visible = on and not A.twin_gone; wire.visible = on and A.style == "thread" and not dancing
	if not on: return
	position = pos + Vector3(0, high, 0); rig.position = Vector3.ZERO; rig.face(facing, dt, 40); var v := (pos - _last) / maxf(dt, .001) if dt > 0 and A.style == "encore" else Vector3.ZERO; _last = pos
	rig.firing = working; rig.mood = "draw" if A.style == "bounce" or A.twin_t >= 0 else "air" if high > .1 else "run"; rig.animate(dt if A.twin_t < 0 else A.frame, v.limit_length(16) if v.length() < 60 else Vector3.ZERO)
	rig.scale = Vector3.ONE * lerpf(1.18, 1.0, minf(1, age / .10))
	if wire.visible:
		var a: Vector3 = rig.sword_hand(); var b: Vector3 = A.kit.rig.sword_hand(); var d := b - a
		if d.length() > .1: var x := d.normalized(); var y := x.cross(A.cam.global_basis.z).normalized(); wire.global_transform = Transform3D(Basis(x * d.length() * .5, y * .17, x.cross(y)), (a + b) * .5)
