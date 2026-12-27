extends Node3D
## The hero. Reads an intent (what the player wants) and turns it into running, dashing, leaping, shooting and cutting.
## The one rule: a dash cancels anything, and no press is ever lost.

const T := preload("res://tune.gd"); const Rig := preload("res://rig.gd"); const Fx := preload("res://fx.gd")
enum {FREE, DASH, LEAP, SLAM, SPIKE, FALL, DOWN}
var A   # the arena
var rig: Node3D
var pos := Vector3.ZERO; var vel := Vector3.ZERO; var aim := Vector3.RIGHT; var aim_at := Vector3(5, .6, 0)
var state := FREE; var st := 0.0; var hearts := 3; var safe := 0.0; var charges := 2.0; var loaded := 0
var b_dash := 0.0; var b_blade := 0.0; var b_swap := 0.0; var b_fire := 0.0; var b_twin := 0.0   # presses still waiting to be used
var held := 0.0; var held_used := false; var firing := false
var from := Vector3.ZERO; var to := Vector3.ZERO; var dir := Vector3.RIGHT; var dur := .16; var high := 0.0; var missed := false; var meteor := false; var span := 0.0
var since_dash := 9.0; var boost := 0.0; var slashing := false; var slash_hit: Array = []; var slid := 0.0; var slip_done := false
var cut_i := -1; var cut_t := -1.0; var cut_done := false; var cut_next := false; var cut_dir := Vector3.RIGHT; var combo := 0.0; var cuts_hit := 0; var cutting: Node3D; var swing := -1.0; var swing_side := 1.0; var lunge := Vector3.ZERO
var gun_wait: Array[float] = [0.0, .1]; var target: Node3D
var history: Array = []; var events: Array = []; var clock := 0.0; var last_safe := Vector3.ZERO

func setup(arena) -> void:
	A = arena; rig = Rig.new(); add_child(rig); rig.build("kit")

func reset(p: Vector3) -> void:
	pos = p; last_safe = p; vel = Vector3.ZERO; state = FREE; st = 0; hearts = 3; safe = 1.0; charges = T.v.dash_charges; loaded = 0; cut_t = -1; cut_i = -1; combo = 0; history.clear(); swing = -1; missed = false

## Presses are remembered for a moment, even while the world is frozen.
func listen(it: Dictionary, rt: float, frozen: bool) -> void:
	if not frozen: b_dash -= rt; b_blade -= rt; b_swap -= rt; b_fire -= rt; b_twin -= rt
	if it.dash_p: b_dash = .12
	if it.swap_p: b_swap = .12
	if it.fire_p: b_fire = .12
	if it.twin_p: b_twin = .2
	if it.blade_p:
		b_blade = .14; held = 0; held_used = false
		if cut_t >= 0: cut_next = true
	if it.blade: held += rt
	else: held = 0
	firing = it.fire
	if it.aim.length_squared() > .01: aim = it.aim
	aim_at = it.aim_at

func busy_cutting() -> bool: return cut_t >= 0 or swing >= 0 and swing < .8
func up() -> bool: return pos.y > .7
func can_be_hit() -> bool: return safe <= 0 and state != FALL and state != DOWN and not up()

func step(dt: float, it: Dictionary) -> void:
	st += dt; clock += dt; since_dash += dt; safe = maxf(0, safe - dt); boost = maxf(0, boost - dt); combo = maxf(0, combo - dt)
	if state != DASH and state != LEAP: charges = minf(T.v.dash_charges, charges + dt / T.v.dash_back)
	if combo <= 0 and cut_t < 0: cut_i = -1; cuts_hit = 0
	if swing >= 0:
		swing += dt / .24
		if swing >= 1: swing = -1
	match state:
		FREE: _free(dt, it)
		DASH: _dash(dt)
		LEAP: _leap(dt)
		SLAM: _slam(dt)
		SPIKE: _spike(dt)
		FALL: _fall(dt)
	if state == FREE and A.ground(pos) >= 0: last_safe = pos
	if state != FALL and state != DOWN:
		_guns(dt)
		if b_swap > 0 and A.echo.swap(): b_swap = 0
		if b_twin > 0 and A.twin_ready(): b_twin = 0; A.twin_strike()
	history.append([clock, pos, aim, events]); events = []
	while history.size() and history[0][0] < clock - 5.0: history.pop_front()

# --- on foot

func _free(dt: float, it: Dictionary) -> void:
	var want: Vector3 = it.move * float(T.v.run); want.z *= float(T.v.iso_up)
	if cut_t >= 0: want *= .30
	if boost > 0: want *= lerpf(1.0, T.v.dash_after, boost / .15)
	if slid > 0: slid -= dt; want = vel
	var up_t: float = T.v.run_up if want.length() > .1 else T.v.run_down
	vel = vel.move_toward(want, dt * float(T.v.run) * 1.4 / maxf(up_t, .001))
	_walk((vel + lunge) * dt); lunge = lunge.move_toward(Vector3.ZERO, dt * 90)
	if b_dash > 0 and charges >= 1: start_dash(it.move if it.move.length() > .2 else aim); return
	if b_fire > 0 and cut_i == 1 and cut_done and (cut_t >= 0 or combo > 0): _gun_cut(); return
	if held >= T.v.slam_hold and not held_used: held_used = true; start_slam(); return
	if since_dash < .30 and b_blade > 0 and _try_spike(): return
	if since_dash < .15 and b_blade > 0 and not slashing: b_blade = 0; _slash_now(); return
	if cut_t >= 0: _cut(dt)
	elif b_blade > 0: b_blade = 0; _start_cut(cut_i + 1 if combo > 0 else 0)

func _walk(move: Vector3) -> void:
	var to_ := pos + move
	for f: Node3D in A.foes:
		if f.gone or f.waiting() or f.up() or f.ball.size() or f.state == f.FALLING: continue
		var d: Vector3 = to_ - f.pos; d.y = 0; var gap: float = f.r + .28 - d.length()
		if gap > 0: to_ += (d.normalized() if d.length() > .05 else -aim) * minf(gap, .12)
	pos = A.keep_on(pos, to_, .38, int(T.v.falling) == 2)

# --- the blade

func _start_cut(i: int) -> void:
	cut_i = i if i < 3 else 0
	if cut_i == 0: cuts_hit = 0
	cut_t = 0; cut_done = false; cut_next = false; cut_dir = aim; cutting = null; swing = 0; swing_side = -1.0 if cut_i == 1 else 1.0
	# step in toward the enemy you most likely mean
	var best: Node3D; var score := 99.0
	for f: Node3D in A.foes:
		var d: Vector3 = f.pos - pos; d.y = 0; var gap: float = d.length() - f.r
		if f.gone or gap > T.v.cut_reach + T.v.cut_step or d.length() > .01 and aim.dot(d.normalized()) < .35: continue
		var s: float = gap + (1 - aim.dot(d.normalized())) * 2.5
		if s < score: score = s; best = f
	if best:
		var d: Vector3 = best.pos - pos; d.y = 0; cut_dir = d.normalized(); lunge = cut_dir * sqrt(2.0 * 90.0 * clampf(d.length() - best.r - .9, 0, T.v.cut_step))
	A.sfx.play("swing3" if cut_i == 2 else "swing", .8, 1.0 + cut_i * .08)

func _cut(dt: float) -> void:
	cut_t += dt; var wind: float = T.v.cut_wind; var end: float = T.v.cut_gap + (T.v.cut_rest if cut_i == 2 else 0.0)
	if cut_t >= wind:
		if not cut_done: cut_done = true; _land_cut()
		if cut_t < wind + .12 and A.shots.cut_back(pos, cut_dir, T.v.cut_reach + .7): A.did("return", pos)
	if cut_t >= end or cut_i < 2 and cut_next and cut_t >= T.v.cut_gap:
		if cut_next and cut_i < 2: _start_cut(cut_i + 1)
		else: cut_t = -1; combo = .40 if cut_i < 2 else 0.0; if cut_i == 2: cut_i = -1

func _land_cut() -> void:
	var third := cut_i == 2; var reach: float = T.v.cut_reach * (1.12 if third else 1.0); var arc := deg_to_rad(T.v.cut_arc)
	A.fx.arc(pos + Vector3(0, .85, 0) + cut_dir * .25, cut_dir, reach + .55, arc * 1.12, swing_side, Fx.GOLD if third else Fx.CYAN, .55 if third else .28, .26 if third else .19)
	events.append(["cut", cut_i, cut_dir])
	var hits: Array = A.in_arc(pos, cut_dir, reach, arc); var landed := 0
	for f: Node3D in hits:
		if f.ball.size(): A.echo.volley(f); landed += 1; continue
		if f.hurt(T.v.cut_dmg3 if third else T.v.cut_dmg, "cut", pos, "kit"):
			landed += 1; cutting = f; f.mark(); f.push(cut_dir * (2.0 if not third else 1.2)); f.stun(.05)
			if A.style == "tag" and A.echo.on and not f.gone and f.light() and A.echo.serve(f): continue
			if third and f.launch(T.v.launch): f.popped = false; A.did("launch", f.pos)
	if landed:
		cuts_hit += 1; load_up(1); A.sfx.play("launch" if third else "cut", 1.0, 1.0 + cut_i * .06); A.kick(cut_dir * (.20 if third else .10)); A.rumble(.25 if not third else .5, .06)
		if third: A.freeze(.05)
	for b: Array in A.blocks:
		var d: Vector3 = b[0] - pos; if d.length() < reach + b[1] and cut_dir.dot(d.normalized()) > .5: A.fx.burst(pos + cut_dir * (d.length() - b[1]) + Vector3(0, .8, 0), 4, Color(1, .95, .8), 4)

func load_up(n: int) -> void: loaded = mini(int(T.v.load_max), loaded + n)

## Cut, cut, fire: a blast that throws them and slides you back.
func _gun_cut() -> void:
	b_fire = 0; cut_t = -1; cut_i = -1; combo = 0; swing = -1; var strong := loaded > 0; loaded = maxi(0, loaded - 2)
	var d := cut_dir; var hit := false; events.append(["clap", 0, d])
	for f: Node3D in A.in_arc(pos, d, 4.6, 1.3):
		if f.hurt(60.0 * (T.v.load_dmg if strong else 1.0), "loaded", pos, "kit"): hit = true
		f.push(d * 17); f.stun(.1)
	A.fx.star(pos + d * 1.7 + Vector3(0, .8, 0), 1.7, Fx.GOLD, .15); A.fx.burst(pos + d * 1.2 + Vector3(0, .8, 0), 16, Fx.GOLD, 11, d); A.sfx.play("clap", 1.2); A.sfx.play("loaded")
	vel = -d * 13; slid = .16; safe = maxf(safe, .18); gun_wait = [.12, .2]; A.kick(d * .35); A.rumble(.8, .12); rig.kick(0); rig.kick(1)
	if hit: A.freeze(.05); A.did("guncut", pos)

# --- dashing and leaping

func start_dash(d: Vector3) -> void:
	b_dash = 0; dir = Vector3(d.x, 0, d.z).normalized(); charges -= 1; cut_t = -1; cut_i = -1; combo = 0; swing = -1; slashing = false; slash_hit = []; meteor = false; missed = false; lunge = Vector3.ZERO; slid = 0; slip_done = false
	from = pos; pos.y = 0; st = 0; A.note_dash(pos, dir)
	var plan: Dictionary = A.plan_dash(pos, dir); dir = plan.dir; to = plan.to; span = from.distance_to(to); missed = plan.missed
	A.echo.appear(from)
	if plan.leap:
		state = LEAP; dur = span / T.v.leap_speed; high = T.v.leap_high * clampf(span / 8.0, .4, 1.0); safe = maxf(safe, T.v.dash_safe); A.sfx.play("leap")
	else:
		state = DASH; dur = T.v.dash_time * clampf(span / T.v.dash_len, .3, 1.0); safe = maxf(safe, T.v.dash_safe); A.sfx.play("dash")
	A.fx.puff(pos, 6)

func _dash(dt: float) -> void:
	var was := pos; var k := minf(1, st / dur); pos = A.push_out(from.lerp(to, k), .38); vel = dir * T.v.run * T.v.dash_after
	if b_blade > 0:
		b_blade = 0
		if _try_spike(): return
		slashing = true; swing = 0; swing_side = 1; A.sfx.play("swing3")
	if slashing: _slash_path()
	if k >= 1:
		A.fx.line(from + Vector3(0, .6, 0), pos + Vector3(0, .6, 0), .75, Color(.45, .95, .95), .22, 7)
		if slashing: _slash_show()
		state = FREE; since_dash = 0; boost = .15; pos = A.keep_on(was, pos, .38, false)
		if b_dash > 0 and charges >= 1: return

func _slash_path() -> void:
	for f: Node3D in A.foes:
		if f.gone or slash_hit.has(f) or f.ball.size() or f.up() and not f.light(): continue
		if A.off_line(f.pos, from, pos) < f.r + .75:
			slash_hit.append(f)
			if f.hurt(T.v.slash_dmg, "slash", f.pos - dir, "kit"): cutting = f; f.mark(); f.stun(.12); f.push(dir * 1.5); A.fx.star(f.pos + Vector3(0, .8, 0), 1.0); A.sfx.play("cut", 1.0, 1.15, .06, .02); if A.style == "tag" and A.echo.on and not f.gone and f.light(): A.echo.serve(f)

func _slash_now() -> void:
	slashing = true; swing = 0; swing_side = 1; A.sfx.play("swing3"); _slash_path(); _slash_show()

func _slash_show() -> void:
	A.fx.line(from - dir * .6 + Vector3(0, .8, 0), pos + dir * 1.3 + Vector3(0, .8, 0), 1.15, Fx.CYAN, .30); events.append(["slash", 0, dir, from, pos])
	A.shots.cut_line(from, pos)
	if slash_hit.size(): load_up(1); A.kick(dir * .22); A.freeze(.04); A.rumble(.5, .08); A.did("slash", pos)

func _leap(dt: float) -> void:
	if b_blade > 0 and not meteor and not missed: b_blade = 0; meteor = true; A.sfx.play("draw", .8)
	if meteor: st += dt * .35
	var k := minf(1, st / dur); pos = from.lerp(to, k); pos.y = (4 * high * k * (1 - k)) if not missed else (4 * high * k * (1 - k)) * (1 - k * .5)
	vel = dir * T.v.run
	if k < 1: return
	pos.y = 0
	if missed: state = FALL; st = 0; A.sfx.play("fall"); return
	pos = A.back_on(pos, .3); state = FREE; since_dash = 9; boost = .15; safe = maxf(safe, .08); rig.squash(1)
	if meteor:
		var s := clampf(span / T.v.leap_len, 0, 1); A.shock(pos, lerpf(T.v.slam_size, T.v.meteor_size, s), lerpf(T.v.slam_dmg, T.v.meteor_dmg, s), "slam", 7.5, true); load_up(3); held_used = true; A.did("meteor", pos)
	else:
		A.fx.ring(pos, 1.8); A.fx.puff(pos, 8); A.sfx.play("tick", 1.2, .6)
		for f: Node3D in A.near(pos, 2.2): f.push((f.pos - pos).normalized() * 7)

# --- slam and spike

func start_slam() -> void:
	state = SLAM; st = 0; from = pos; cut_t = -1; cut_i = -1; combo = 0; b_blade = 0; safe = maxf(safe, .34)
	var d: Vector3 = aim_at - pos; d.y = 0; to = A.keep_on(pos, pos + d.limit_length(4.0), .38, false); dir = d.normalized() if d.length() > .1 else aim; A.sfx.play("leap", .8, 1.2)

func _slam(_dt: float) -> void:
	var k := st / .36
	pos = from.lerp(to, minf(1, k * 1.25)); pos.y = 1.9 * sin(minf(k / .62, 1) * PI * .5) if k < .62 else 1.9 * (1 - pow((k - .62) / .38, 2.0))
	if k >= 1:
		pos.y = 0; state = FREE; since_dash = 9; rig.squash(1); swing = 0; events.append(["slam", 0, dir])
		if A.shock(pos, T.v.slam_size, T.v.slam_dmg, "slam", 6.6, false) > 0: load_up(3); A.did("slam", pos)
		else: A.did("slam", pos)

func _try_spike() -> bool:
	var best: Node3D; var score := 5.5
	for f: Node3D in A.foes:
		if f.gone or f.pos.y < .55 or f.ball.size(): continue
		var d: Vector3 = f.pos - pos; d.y = 0
		if d.length() < score: score = d.length(); best = f
	if not best: return false
	target = best; state = SPIKE; st = 0; from = pos; b_blade = 0; safe = maxf(safe, .35); swing = 0; swing_side = 1; best.hang(.3); A.sfx.play("swap", .8, 1.4); return true

func _spike(_dt: float) -> void:
	if not is_instance_valid(target) or target.gone: state = FREE; pos = A.back_on(pos); pos.y = 0; return
	var k := minf(1, st / .10); pos = from.lerp(target.pos + Vector3(0, 1.1, 0) - aim * .5, k)
	if k < 1: return
	# smash it into a friend if there is one ahead
	var land: Vector3 = target.pos + aim * 2.5; var best := 6.0
	for f: Node3D in A.foes:
		if f == target or f.gone or f.pos.y > .4: continue
		var d: Vector3 = f.pos - target.pos; d.y = 0
		if d.length() < best and (d.length() < 1.5 or aim.dot(d.normalized()) > .4): best = d.length(); land = f.pos
	target.spike(land); A.fx.arc(pos, aim, 2.4, 2.6, 1, Fx.GOLD, 1.1, .24); A.fx.star(target.pos + Vector3(0, .6, 0), 1.5, Fx.GOLD); A.sfx.play("cut", 1.1, .8); A.freeze(.05); load_up(1); A.did("spike", target.pos)
	pos = A.back_on(target.pos - aim * 1.2); pos.y = 0; state = FREE; since_dash = 9; rig.squash(.8); A.fx.puff(pos, 5)

func _fall(dt: float) -> void:
	pos.y -= dt * (6 + st * 40); pos += vel * dt * .3
	if st > .5:
		state = FREE; pos = last_safe; pos.y = 0; vel = Vector3.ZERO; safe = 1.2; A.fx.ring(pos, 1.6, Fx.CYAN); A.sfx.play("swap")
		if A.mode == "fight" and A.fighting(): lose_heart()

# --- guns

func _guns(dt: float) -> void:
	for i in 2: gun_wait[i] -= dt
	if not firing or busy_cutting() or state == SLAM or state == SPIKE: return
	var both: bool = not A.echo.has_gun()
	for i in 2:
		if gun_wait[i] > 0 or i == 1 and not both: continue
		var gun: String = A.guns[i]; var rate: float = T.v[gun + "_rate"] * (T.v.echo_rate if A.echo.on else 1.0); gun_wait[i] = 1.0 / rate
		if both and A.guns[0] == A.guns[1] and absf(gun_wait[1 - i]) < .3 / rate: gun_wait[1 - i] = .5 / rate
		var m: Vector3 = rig.muzzle(i); var d: Vector3 = aim_at - m; d.y = 0
		if d.length() < 1.6 or d.normalized().dot(aim) < .5: d = aim
		var hot := loaded > 0
		if hot: loaded -= 1
		A.shoot(m, d.normalized(), gun, "kit", hot); rig.kick(i); events.append(["shot", gun, d.normalized()])

func hurt(from_: Vector3) -> bool:
	if not can_be_hit(): return false
	safe = 1.0; vel = (pos - from_).normalized() * 9; vel.y = 0; slid = .10; cut_t = -1; cut_i = -1
	A.freeze(.1, true); A.shots.clear_near(pos, 4.5); A.fx.ring(pos, 4.5, Fx.CORAL, .4); A.fx.star(pos + Vector3(0, .8, 0), 1.4, Fx.CORAL); A.kick(vel.normalized() * .5); A.rumble(1, .25); A.sfx.play("hurt"); A.stain = 1.0
	if A.mode == "fight": lose_heart()
	return true

func lose_heart() -> void:
	hearts -= 1
	if hearts <= 0: state = DOWN; st = 0; A.down()

func show_body(dt: float) -> void:
	position = pos; visible = state != DOWN and not (safe > .15 and state == FREE and A.stain > 0 and fmod(clock, .14) < .05)
	var look := cut_dir if busy_cutting() and state == FREE and cut_t >= 0 else dir if slashing and swing >= 0 or state == LEAP and not firing else aim
	rig.face(look, dt, 30.0)
	var stretch := 1.0 if state == DASH else .5 if state == LEAP else 0.0
	var spin := 0.0
	if state == LEAP: spin = -TAU * smoothstep(.1, .85, st / dur) if meteor else -.35
	elif state == SLAM: spin = -TAU * smoothstep(.1, .75, st / .36)
	elif state == FALL: spin = st * 9
	rig.pose(dt, vel, stretch, swing, swing_side, spin)
