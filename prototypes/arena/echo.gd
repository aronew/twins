extends Node3D
## The twin. Appears where a dash began, and fights from there. The style decides how, and what Swap means.

const T := preload("res://tune.gd"); const Hero := preload("res://hero.gd"); const Fx := preload("res://fx.gd")
const STYLES := ["cross", "dance", "bounce", "thread", "encore", "tag"]
const NAMES := {"cross": "Crossfire", "dance": "Blade Dance", "bounce": "Ricochet", "thread": "Thread", "encore": "Encore", "tag": "Relay"}
const HOW := {
	"cross": "Echo slips behind whoever you shoot, so it is hit from both sides. Swap: trade places.",
	"dance": "Your cuts mark enemies, and Echo hunts down the ones you missed. Swap: Echo cuts every marked one at once.",
	"bounce": "Shoot Echo to send your shots into the nearest enemy. Swap: trade places.",
	"thread": "A wire links you two, and Echo runs it around the crowd. Swap: pull it tight.",
	"encore": "Each dash, Echo replays your last three seconds. Swap: jump back to where you were.",
	"tag": "With Echo out, cut an enemy to lift it, then take turns cutting it. Swap: finish it together.",
}
const FINISH := {"cross": "Trade places", "dance": "Blade Dance", "bounce": "Deflect", "thread": "Pull tight", "encore": "Jump back", "tag": "Relay finish"}
const HUE := Color(.46, .42, 1.0)   # Kit cuts in cyan, Echo in violet
var A
var rig: Node3D; var on := false; var left := 0.0; var pos := Vector3.ZERO; var facing := Vector3.RIGHT; var used := false; var wait := 0.0; var age := 0.0; var working := false; var flip := false; var high := 0.0; var moved := 0.0; var _last := Vector3.ZERO
var wire: MeshInstance3D; var wire_mat: ShaderMaterial
var dance: Array = []; var dance_t := 0.0; var dance_n := 0; var dance_step := .06; var dancing := false; var dance_from := Vector3.ZERO; var dance_planes: Array = []
var tape: Array = []; var tape_at := 0.0; var tape_i := 0
var rally := 0; var the_ball: Node3D
# fighting alone
var act := ""; var act_t := 0.0; var act_dur := .1; var act_from := Vector3.ZERO; var act_to := Vector3.ZERO; var prey: Node3D; var last_prey: Node3D; var blow := 0; var struck := false; var pause := 0.0; var run := Vector3.ZERO; var opened := false; var hop := 0.0; var trail_t := 0.0

func setup(arena) -> void:
	A = arena; rig = Hero.new(); rig.twin = true; add_child(rig); rig.build("echo"); visible = false
	wire = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(2, 2); wire.mesh = q; wire_mat = ShaderMaterial.new(); wire_mat.shader = Fx.SH; wire_mat.set_shader_parameter("mode", 9); wire_mat.set_shader_parameter("tint", Fx.CYAN); wire_mat.set_shader_parameter("grain", A.fx.grain); wire.material_override = wire_mat; wire.top_level = true; wire.visible = false; wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(wire)

var riding := false
func roams() -> bool: return T.v.echo_moves > 0 and A.style != "encore"
func has_gun() -> bool: return on and (A.style in ["cross", "dance", "tag"] if not roams() else A.style == "cross")
func life() -> float: return (T.v.echo_time if A.style in ["cross", "dance"] else T.v.echo_long) * (1 + A.deck.n("stay")) + .25 * A.fam.count("Twin")

func appear(p: Vector3) -> void:
	if dancing or A.style == "encore" and on or the_ball: return
	_rest(.05 if A.style != "bounce" else .30); opened = false; last_prey = null; on = true; left = life(); age = 0; pos = Vector3(p.x, 0, p.z); _last = pos; used = false; wait = .05; facing = A.kit.aim; high = 0; A.fx.light(pos, HUE, 2.0, .12); A.fx.burst(pos + Vector3(0, .8, 0), 6, HUE, 7, Vector3.ZERO, .05); A.sfx.play("echo", .5)
	if A.style == "encore": _rewind_tape()

func leave() -> void:
	if on and not A.between: A.deck.echo_left(pos)
	if on and visible: A.fx.ghost(rig, HUE, .28); A.fx.burst(pos + Vector3(0, .9, 0), 5, HUE, 5, Vector3.ZERO, .05)
	on = false; the_ball = null; rally = 0; _rest(0)

func reset() -> void: on = false; dancing = false; dance.clear(); the_ball = null; rally = 0; A.hold = false; rig.swing = ""; prey = null; last_prey = null; _rest(0)

## A star of Echo's own. Echo steps out beside Kit for it, or throws from where the fight is.
func throw_star(to: Vector3) -> void:
	if not on: appear(A.back_on(A.push_out(A.kit.pos - A.kit.aim.cross(Vector3.UP) * 1.4, .4))); rig.global_position = pos
	if not on: return
	left = maxf(left, .9); var d := to - pos; d.y = 0; facing = d.normalized() if d.length() > .2 else facing; rig.face(facing); rig.strike("spike", .34, facing); A.power.hurl(rig.global_position + Vector3(0, 1.8, 0), to, .6, "echo"); A.sfx.play("hurl", .8, 1.25)

## Move there so fast you only see the cut it leaves.
func blink(to: Vector3, d: Vector3, swing: String, w := .55, life_ := .30) -> void:
	var was := pos; A.fx.ghost(rig, HUE, .24); facing = d; pos = to; rig.global_position = to; rig.face(d); rig.strike(swing, .30, d); A.fx.line(was + Vector3(0, .9, 0), to + Vector3(0, .9, 0) + d * .6, w, HUE, life_, 1, 1.2)

func step(dt: float) -> void:
	age += dt; working = false
	if riding: return
	if dancing: _dance(dt); return
	if not on: return
	left -= dt; high = move_toward(high, hop, dt * (6 if hop < high else 14))
	if left <= 0 and not the_ball and A.style != "encore" and (act == "" or left < -.45): leave(); return   # never vanishes in the middle of a cut
	if roams() and not the_ball: _roam(dt); return
	var kit = A.kit; var at: Vector3 = kit.aim_at
	match A.style:
		"cross", "dance", "tag":
			working = kit.firing and not the_ball
			if kit.busy_cutting() and is_instance_valid(kit.cutting) and not kit.cutting.gone and not the_ball: at = kit.cutting.pos; working = true
			var d := at - pos; d.y = 0
			if d.length() > .3 and not the_ball: facing = d.normalized()
			wait -= dt
			if working and wait <= 0:
				_shoot(at)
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
			_rest(.08); used = true; A.fx.ghost(kit.rig, Fx.CYAN, .30); A.fx.ghost(rig, HUE, .30); var p: Vector3 = kit.pos; kit.pos = pos; pos = Vector3(p.x, 0, p.z); kit.state = kit.FREE; kit.since_dash = .1; kit.from = pos; kit.safe = maxf(kit.safe, .15); kit.vel = Vector3.ZERO; kit.slide_left = 0; kit.boost = .2; left = maxf(left, .8)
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

# --- fighting alone: dash through one, cut it to pieces, go on to the next

func _rest(t: float) -> void: act = ""; act_t = 0; pause = t; hop = 0; run = Vector3.ZERO

func _roam(dt: float) -> void:
	var kit = A.kit; act_t += dt; if A.style == "thread": _wire(dt)
	if act == "dash": _dash_on(dt); return
	if act == "cut": _cut_on(dt); return
	pause -= dt
	if A.style == "bounce" and _watched(): run = Vector3.ZERO; facing = (kit.pos - pos).normalized(); facing.y = 0; return
	if pause > 0: return
	prey = _choose()
	if not prey: _keep_near(dt); return
	var d: Vector3 = prey.pos - pos; d.y = 0; var gap: float = d.length() - prey.r
	if A.style == "thread" and opened: _circle(dt); return
	if A.style == "cross" and kit.firing and opened: _flank(dt); return
	if gap > 7.5: _run(prey.pos, dt); facing = d.normalized(); return
	if gap > 1.5 or prey.armour and prey.facing.dot(-d.normalized()) > .2: _dash_at()
	else: _cut_at(0)

## Are you pointing at Echo? Then Echo stands ready for the shot.
func _watched() -> bool: var d: Vector3 = pos - A.kit.pos; d.y = 0; return d.length() > 1.2 and A.kit.aim.dot(d.normalized()) > .955

func _choose() -> Node3D:
	var best: Node3D; var score := 13.0; var kit = A.kit
	for f: Node3D in A.foes:
		if f.gone or f.waiting() or f.state == f.FALLING or f.ball.size() or kit.state == kit.AIR and f == kit.target: continue
		var s: float = Vector2(f.pos.x - pos.x, f.pos.z - pos.z).length() + Vector2(f.pos.x - kit.pos.x, f.pos.z - kit.pos.z).length() * .25
		if f == last_prey: s += 2.5
		if A.style == "dance": s += f.marks * 4.0
		if A.style == "cross" and kit.firing: s = Vector2(f.pos.x - kit.aim_at.x, f.pos.z - kit.aim_at.z).length()
		if s < score: score = s; best = f
	return best

func _run(to: Vector3, dt: float) -> void:
	var d := to - pos; d.y = 0; run = run.move_toward(d.normalized() * minf(T.v.echo_run, d.length() / .07), dt * 150); pos = A.keep_on(pos, pos + run * dt, .38, false); pos.y = 0

## Nobody left: run along beside Kit.
func _keep_near(dt: float) -> void:
	var kit = A.kit; var side: Vector3 = kit.aim.cross(Vector3.UP); if side.dot(pos - kit.pos) < 0: side = -side
	if age < .30 or A.ground(kit.pos) != A.ground(pos): return
	_run(kit.pos + side * 1.7 - kit.aim * .7, dt); facing = kit.aim if run.length() < 2 else run.normalized()

## Crossfire: always on the far side of whoever you are shooting, moving, firing.
func _flank(dt: float) -> void:
	var goal: Vector3 = A.back_on(A.push_out(prey.flank(A.kit.pos, sin(age * 3.4)), .4)); goal.y = 0
	_run(goal, dt); var d: Vector3 = prey.pos - pos; d.y = 0; facing = d.normalized() if d.length() > .1 else facing; working = true; wait -= dt
	if wait <= 0: _shoot(prey.pos)

## One shot from Echo's own gun.
func _shoot(at: Vector3) -> void:
	var gun: String = A.guns[1]; if not A.armory.ready_(gun, "echo", 1): return
	wait = 1.0 / A.armory.rate(gun, "echo", 1); A.armory.fire(rig.muzzle(1), facing, gun, "echo", false, 1, at); if gun != "beam": rig.kick(1)

## Thread: sweeps round the far side, so the wire goes through all of them.
func _circle(dt: float) -> void:
	var kit = A.kit; var mid := Vector3.ZERO; var n := 0
	for f: Node3D in A.near(prey.pos, 3.5): mid += f.pos; n += 1
	mid /= maxi(n, 1); mid.y = 0; var away: Vector3 = mid - kit.pos; away.y = 0; away = away.normalized() if away.length() > .1 else kit.aim
	var goal: Vector3 = A.back_on(A.push_out(mid + away.rotated(Vector3.UP, sin(age * 4.2) * 1.15) * 3.0, .4)); goal.y = 0; _run(goal, dt); facing = run.normalized() if run.length() > 1 else facing
	if pause < -.32 and A.closest(pos, 1.9): prey = A.closest(pos, 1.9); _cut_at(2)

func _dash_at() -> void:
	var kit = A.kit; var d: Vector3 = prey.pos - pos; d.y = 0; d = d.normalized() if d.length() > .05 else facing; var out := d
	if A.style in ["cross", "tag"]: out = prey.pos - kit.pos; out.y = 0; out = out.normalized() if out.length() > .1 else d   # to the far side from Kit
	elif prey.armour: out = -prey.facing   # behind the shield
	var to: Vector3 = A.back_on(A.push_out(Vector3(prey.pos.x, 0, prey.pos.z) + out * (prey.r + 1.05), .4)); to.y = 0
	act = "dash"; act_t = 0; act_from = pos; act_to = to; act_dur = clampf(pos.distance_to(to) / 62.0, .055, .13); trail_t = 0; struck = false; facing = d if pos.distance_to(to) < .3 else (to - pos).normalized(); opened = true; hop = 0; A.sfx.play("dash", .45, 1.25)

func _dash_on(dt: float) -> void:
	var k := minf(1, act_t / act_dur); pos = act_from.lerp(act_to, 1.0 - pow(1.0 - k, 1.5)); trail_t -= dt
	if trail_t <= 0: trail_t = .034; A.fx.ghost(rig, HUE, .17)
	if k < 1: return
	var d := act_to - act_from; d = d.normalized() if d.length() > .1 else facing; rig.strike("dash", .26, d); var n := 0
	A.fx.line(act_from + Vector3(0, .85, 0), act_to + d * 1.1 + Vector3(0, .85, 0), .62, HUE, .26, 1, 1.05)
	for f: Node3D in A.foes: if not f.gone and not f.waiting() and A.off_line(f.pos, act_from, act_to) < f.r + .7 and _hit(f, d, "dash", 1.5): n += 1
	if n: A.sfx.play("cut", .55, 1.3, .08, .03)
	last_prey = prey
	if A.style == "cross" and A.kit.firing: _rest(0)   # you are shooting, so Echo shoots too
	elif is_instance_valid(prey) and not prey.gone: _cut_at(0)
	else: _rest(.03)

func _cut_at(i: int) -> void:
	act = "cut"; act_t = 0; blow = i; struck = false; last_prey = prey; var d: Vector3 = prey.pos - pos; d.y = 0; facing = d.normalized() if d.length() > .05 else facing; hop = maxf(prey.pos.y - .2, 0) if prey.up() else .75 if i == 2 else 0.0
	run = facing * clampf(d.length() - prey.r - .75, 0, 1.6) / .06; rig.strike(["cut0", "cut1", "air0"][i], .27, facing); A.sfx.play("swing", .4, 1.2 + i * .1)

func _cut_on(dt: float) -> void:
	if act_t < .06: pos = A.push_out(A.keep_on(pos, pos + run * dt, .38, false), .38); pos.y = 0
	if act_t >= .05 and not struck:
		struck = true; var sw: String = ["cut0", "cut1", "air0"][blow]; var n := 0; A.fx.slash(pos + Vector3(0, high, 0), facing, sw, 2.25 if blow < 2 else 2.6, HUE, .19, .95)
		for f: Node3D in A.in_arc(pos, facing, 1.9, 2.2 if blow < 2 else TAU): if _hit(f, facing, sw, 1.0 if blow < 2 else 1.6): n += 1; f.push((facing if blow < 2 else (f.pos - pos).normalized()) * (1.0 if blow < 2 else 5.0 if A.style != "thread" else -1.5))   # with the wire out, Echo pulls them in instead
		if n: A.sfx.play("cut", .5, 1.2 + blow * .1, .08, .03)
		if A.style == "bounce": A.shots.cut_back(pos, facing, 2.4, "echo")
	if act_t < (.125 if blow < 2 else .20): return
	if blow < 2 and is_instance_valid(prey) and not prey.gone and not (A.style == "cross" and A.kit.firing): _cut_at(blow + 1)
	else: _rest(.02)

func _hit(f: Node3D, d: Vector3, sw: String, k: float) -> bool:
	A.cut_plane = Hero.normal(sw, d)
	if not f.hurt(T.v.echo_cut * k, "twincut", pos, "echo"): return false
	A.kit.contact(f, d, sw, HUE); f.stun(.10); if f.up(): f.hang(.18)
	if not f.gone and f.marks == 0: f.mark()
	return true

# --- Blade Dance: a line through every marked enemy, a held breath, then they all come apart at once

func _begin_dance() -> bool:
	if dancing: return false
	var todo: Array = A.foes.filter(func(f: Node3D) -> bool: return not f.gone and f.marks > 0 and f.state != f.FALLING)
	if todo.is_empty(): return false
	_rest(0); dance.clear(); dance_planes.clear(); var at: Vector3 = pos if on else A.kit.pos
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
	A.impact(mid + Vector3(0, .8, 0), Color(.42, .22, 1.0)); A.sfx.play("finish", 1.1); A.freeze(.09, true); A.kick(Vector3(.3, 0, .2)); A.punch = 1.2; A.rumble(1, .2); A.score(3 + n * 2); A.did("style", mid); dance.clear(); left = .35; pos = A.back_on(pos)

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
	_rest(.35)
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
			if e[0] == "shot": working = true; _again(e[1], d, e[3]); rig.aim_k = 1
			elif e[0] == "nova": facing = d; rig.strike("spike", .3, d); A.power.hurl(rig.global_position + Vector3(0, 1.8, 0), e[3], .6, "echo"); A.sfx.play("hurl", .7, 1.2)
			elif e[0] == "slam": A.shock(Vector3(pos.x, 0, pos.z), T.v.slam_size, T.v.slam_dmg * .6, "slam", 4.0, false, null, "echo")
			elif e[0] == "slash":
				A.fx.line(e[3] + Vector3(0, .9, 0), e[4] + d * 1.3 + Vector3(0, .9, 0), .7, HUE, .28); A.cut_plane = Hero.normal("dash", d); rig.strike("dash", .3, d)
				for f: Node3D in A.foes: if not f.gone and A.off_line(f.pos, e[3], e[4]) < f.r + .75: f.hurt(T.v.slash_dmg, "slash", f.pos - d, "echo")
			elif e[0] == "cut":
				var sw := "cut%d" % (int(e[1]) % 3); rig.strike(sw, .3, d); facing = d; A.fx.slash(pos, d, sw, T.v.cut_reach + .35, HUE, .24); A.cut_plane = Hero.normal(sw, d); A.sfx.play("swing", .4)
				for f: Node3D in A.in_arc(pos, d, T.v.cut_reach, 2.1): f.hurt(T.v.cut_dmg, "cut", pos, "echo"); f.push(d * 2)

## The same shot again, from where it was fired then.
func _again(gun: String, d: Vector3, at: Vector3) -> void:
	if A.armory.ready_(gun, "echo", 1): A.armory.fire(rig.muzzle(1), d, gun, "echo", false, 1, pos + d * clampf(at.distance_to(pos), 3.0, 11.0))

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
	_rest(0)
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
	position = pos + Vector3(0, high, 0); rig.position = Vector3.ZERO; rig.face(facing, dt, 40); var v := (pos - _last) / maxf(dt, .001) if dt > 0 and act == "" else Vector3.ZERO; _last = pos
	for i in 2: var id: String = A.guns[0 if i == 0 and A.fam.n("stereo") else 1]; rig.arm(i, id); rig.empty[i] = id == "disc" and A.armory.away("echo", i if A.fam.n("stereo") else 1)
	rig.firing = working; rig.mood = ("zip" if A.rides.on.get("kind") == "zip" else "leap") if riding else "draw" if A.twin_t >= 0 or A.style == "bounce" and (not roams() or act == "" and _watched()) else "dash" if act == "dash" else "air" if high > .1 else "run"; rig.animate(dt if A.twin_t < 0 else A.frame, v.limit_length(16) if v.length() < 60 else Vector3.ZERO)
	rig.scale = Vector3.ONE * lerpf(1.18, 1.0, minf(1, age / .10))
	if wire.visible:
		var a: Vector3 = rig.sword_hand(); var b: Vector3 = A.kit.rig.sword_hand(); var d := b - a
		if d.length() > .1: var x := d.normalized(); var y := x.cross(A.cam.global_basis.z).normalized(); wire.global_transform = Transform3D(Basis(x * d.length() * .5, y * .17, x.cross(y)), (a + b) * .5)
