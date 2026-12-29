extends Node3D
## The hero. Reads an intent (what the player wants) and turns it into running, dashing, leaping, shooting and cutting.
## The one rule: a dash cancels anything, and no press is ever lost.

const T := preload("res://tune.gd"); const Hero := preload("res://hero.gd"); const Fx := preload("res://fx.gd")
enum {FREE, DASH, LEAP, SLAM, SPIKE, FALL, DOWN, AIR, NOVA, RIDE}
const RISE := .17; const HURL := .50; const TOP := 3.2   # the super: seconds up, seconds until the throw, metres high
const CUTS := ["cut0", "cut1", "cut2"]
const UNDERFOOT := {3: "stepstone", 4: "stepwood", 5: "stepstone", 6: "stepstone"}   # by the look of the level; everywhere else there is grass
var A   # the arena
var rig: Node3D
var pos := Vector3.ZERO; var vel := Vector3.ZERO; var aim := Vector3.RIGHT; var aim_at := Vector3(5, .6, 0)
var state := FREE; var st := 0.0; var hearts := 5; var safe := 0.0; var caught := 0.0; var charges := 2.0; var loaded := 0
var step_n := 0; var b_dash := 0.0; var b_blade := 0.0; var b_swap := 0.0; var b_fire := 0.0; var b_twin := 0.0; var b_nova := 0.0   # presses still waiting to be used
var held := 0.0; var held_used := false; var firing := false
var from := Vector3.ZERO; var to := Vector3.ZERO; var dir := Vector3.RIGHT; var dur := .16; var high := 0.0; var missed := false; var meteor := false; var span := 0.0
var since_dash := 9.0; var boost := 0.0; var slashing := false; var slash_hit: Array = []; var slid := 0.0; var slip_done := false
var cut_i := -1; var cut_t := -1.0; var cut_done := false; var cut_next := false; var cut_dir := Vector3.RIGHT; var combo := 0.0; var cuts_hit := 0; var cutting: Node3D; var slide := Vector3.ZERO; var slide_left := 0.0
var gun_wait: Array[float] = [0.0, .1]; var target: Node3D; var air_n := 0; var air_t := 0.0; var air_side := Vector3.LEFT; var air_hit := false; var launched: Node3D; var land_t := 0.0; var ghost_t := 0.0; var look := Vector3.RIGHT; var look_t := 0.0; var through: Node3D
var history: Array = []; var events: Array = []; var clock := 0.0; var last_safe := Vector3.ZERO
var flasks := 1; var b_flask := 0.0; var drink := 0.0; const DRINK := .42; const HEAL := 2
var ride_k := 0.0; var thrown := false; var diving := false; var mark_at := Vector3.ZERO; var aim_ring: Array = []

func setup(arena) -> void:
	A = arena; rig = Hero.new(); add_child(rig); rig.build("kit")

func reset(p: Vector3) -> void:
	pos = p; position = p; last_safe = p; vel = Vector3.ZERO; state = FREE; st = 0; hearts = A.hearts_max(); safe = 1.0; charges = A.dashes_max(); loaded = 0; cut_t = -1; cut_i = -1; combo = 0; history.clear(); missed = false; launched = null; slide_left = 0; rig.swing = ""; drink = 0

## Presses are remembered for a moment, even while the world is frozen.
func listen(it: Dictionary, rt: float, frozen: bool) -> void:
	if not frozen: b_flask -= rt; b_dash -= rt; b_blade -= rt; b_swap -= rt; b_fire -= rt; b_twin -= rt; b_nova -= rt
	if state == NOVA: b_dash = maxf(b_dash, .05 if b_dash > 0 else 0.0)   # a dash pressed up there waits for the ground
	if it.dash_p: b_dash = .14
	elif it.get("dash", false) and state == FREE and charges >= 1 and since_dash > .06 and A.quick(): b_dash = .05   # held: again as soon as it can
	if it.get("flask_p", false): b_flask = .25
	if it.swap_p: b_swap = .12
	if it.fire_p: b_fire = .12
	if it.twin_p: b_twin = .2
	if it.nova_p: b_nova = .35
	if it.blade_p:
		b_blade = .16; held = 0; held_used = false
		if cut_t >= 0: cut_next = true
	if it.blade: held += rt
	else: held = 0
	firing = it.fire
	if it.aim.length_squared() > .01: aim = it.aim
	aim_at = it.aim_at

func busy_cutting() -> bool: return cut_t >= 0 and cut_t < .13 or state == AIR and air_t < .12
func up() -> bool: return pos.y > .7
func can_be_hit() -> bool: return safe <= 0 and state != FALL and state != DOWN and state != AIR and state != NOVA and state != RIDE and not up()

func step(dt: float, it: Dictionary) -> void:
	st += dt; clock += dt; since_dash += dt; safe = maxf(0, safe - dt); caught = maxf(0, caught - dt); boost = maxf(0, boost - dt); combo = maxf(0, combo - dt); land_t = maxf(0, land_t - dt)
	if state != DASH and state != LEAP: charges = minf(A.dashes_max(), charges + dt / float(T.v.dash_back if not A.quick() else T.v.quick_back))
	if combo <= 0 and cut_t < 0: cut_i = -1; cuts_hit = 0
	match state:
		FREE: _free(dt, it)
		DASH: _dash(dt)
		LEAP: _leap(dt)
		SLAM: _slam(dt)
		SPIKE: _spike(dt)
		FALL: _fall(dt)
		AIR: _air(dt, it)
		NOVA: _nova(dt)
	if state == FREE: var g: int = A.ground(pos); if g >= 0 and A.path.firm(g): last_safe = Vector3(pos.x, 0, pos.z)
	_flask(dt)
	if state != FALL and state != DOWN:
		_guns(dt)
		if state == RIDE: b_swap = 0; b_twin = 0
		if b_swap > 0 and A.echo.swap(): b_swap = 0
		if b_twin > 0 and A.twin_ready() and state != NOVA: b_twin = 0; A.twin_strike()
		if b_nova > 0 and A.nova_ready() and state in [FREE, DASH, AIR]: _start_nova()
	history.append([clock, pos, aim, events]); events = []
	while history.size() and history[0][0] < clock - 5.0: history.pop_front()

# --- on foot

func _free(dt: float, it: Dictionary) -> void:
	if pos.y > 0: pos.y = maxf(0, pos.y - dt * 16)
	var want: Vector3 = it.move * float(T.v.run) * A.deck.quick() * (.55 if drink > 0 else 1.0); want.z *= float(T.v.iso_up)
	if cut_t >= 0: want *= .45
	want *= _sprinting(dt, it)
	if boost > 0 and sprint_k <= 1.0: want *= lerpf(1.0, T.v.dash_after, minf(1, boost / .15))
	if slid > 0: slid -= dt; want = vel
	var up_t: float = T.v.run_up if want.length() > .1 else T.v.run_down
	vel = vel.move_toward(want, dt * float(T.v.run) * 1.4 / maxf(up_t, .001))
	var move := vel * dt
	if slide_left > 0: var s := minf(slide_left, (42.0 if not through else 75.0) * dt); slide_left -= s; move += slide * s; _trail(dt, .028)
	_walk(move)
	if b_dash > 0 and charges >= 1: start_dash(it.move if it.move.length() > .2 else aim); return
	if b_fire > 0 and (cut_i == 1 or cut_i == 0 and slash_hit.size() and since_dash < .9) and cut_done and (cut_t >= 0 or combo > 0): _gun_cut(); return
	if held >= T.v.slam_hold and not held_used: held_used = true; start_slam(); return
	if since_dash < .30 and b_blade > 0 and _try_spike(): return
	if since_dash < .15 and b_blade > 0 and not slashing: b_blade = 0; _slash_now(); return
	if b_blade > 0 and is_instance_valid(launched) and not launched.gone and launched.pos.y > .45 and launched.pos.distance_to(pos) < 5.5 and (cut_t < 0 or cut_t > .11): _start_air(); return
	if cut_t >= 0: _cut(dt)
	elif b_blade > 0: b_blade = 0; _start_cut(cut_i + 1 if combo > 0 else 0)

## After a dash you keep running fast, until you let go of the stick or plant your feet to cut. Shooting slows you a little.
var gilt := 0.0; var sprint := false; var sprint_k := 1.0; var sprint_off := 0.0; var puff_t := 0.0
func _sprinting(dt: float, it: Dictionary) -> float:
	if sprint and clock - left_t > .8 and vel.length() > T.v.run * 1.2: A.did("sprint")
	sprint_off = sprint_off + dt if it.move.length() < .3 else 0.0
	if sprint and (not A.quick() or sprint_off > .10 or cut_t >= 0 or drink > 0 or slid > 0): sprint = false
	var to_k: float = 1.0 if not sprint else float(T.v.sprint_gun) if firing else float(T.v.sprint); sprint_k = move_toward(sprint_k, to_k, dt * 6.0) if sprint and firing else to_k
	if sprint:
		puff_t -= dt; if puff_t <= 0 and vel.length() > 5.0: puff_t = .05; _wind()
	return sprint_k

## Thin lines of wind that stay behind a sprint, and bits of the floor the feet kick up, in its own colours.
var gust := 0
func _wind() -> void:
	gust += 1; var d := vel.normalized(); var side := d.cross(Vector3.UP); var a := pos + side * randf_range(.25, .75) * (1 if gust % 2 == 0 else -1) + Vector3(0, [.22, 1.15, .55, 1.45][gust % 4], 0) - d * randf_range(.1, .5)
	A.fx.line(a - d * randf_range(2.4, 3.8), a, randf_range(.20, .32), Color(.82, .94, 1.0), .20, 1, 1.0)
	if gust % 2 == 0: var L: Dictionary = A.world.LOOKS[clampi(A.world.look, 0, A.world.LOOKS.size() - 1)]; A.fx.chips(pos - d * .25, 2, L.blade.lightened(.12) if gust % 4 == 0 else L.blade2, 2.4, -d * .8, .15)

func _trail(dt: float, every: float, life := .20) -> void:
	ghost_t -= dt
	if ghost_t <= 0: ghost_t = every; A.fx.ghost(rig, Fx.CYAN, life)

func _walk(move: Vector3) -> void:
	var to_ := pos + move
	for f: Node3D in A.foes:
		if f.gone or f.waiting() or f.up() or f.ball.size() or f.state == f.FALLING or f.hung > 2.5: continue   # (or hangs above your head)
		var d: Vector3 = to_ - f.pos; d.y = 0; var gap: float = f.r + .28 - d.length()
		if gap > 0: to_ += (d.normalized() if d.length() > .05 else -aim) * minf(gap, .12)
	pos = A.keep_on(pos, to_, .38, int(T.v.falling) == 2)

# --- the blade

## Who you most likely mean: near, and roughly where you are pointing.
func _pick(reach: float) -> Node3D:
	var best: Node3D; var score := 99.0
	for f: Node3D in A.foes:
		if f.gone or f.waiting(): continue
		var d: Vector3 = f.pos - pos; d.y = 0; var gap: float = d.length() - f.r
		if f.ball.size() and gap < 5: return f
		if gap > reach or d.length() > .01 and aim.dot(d.normalized()) < (.35 if gap > .6 else -.2): continue
		var s: float = gap + (1 - aim.dot(d.normalized())) * 3.0
		if s < score: score = s; best = f
	return best

func _start_cut(i: int) -> void:
	cut_i = i if i < 3 else 0
	if cut_i == 0: cuts_hit = 0
	cut_t = 0; cut_done = false; cut_next = false; cut_dir = aim; cutting = null; slide_left = 0; through = null
	var best := _pick(T.v.cut_reach + T.v.cut_step); var bomb = A.shots.bombs.close(pos, aim, T.v.cut_reach + .9)
	if bomb:   # a bomb comes before anybody: back it goes
		var d: Vector3 = bomb.pos - pos; d.y = 0; slide = d.normalized(); slide_left = clampf(d.length() - 1.1, 0, .9)
	elif best:   # the blade carries you to them
		var d: Vector3 = best.pos - pos; d.y = 0
		if d.length() > .05: cut_dir = d.normalized()
		slide = cut_dir; slide_left = clampf(d.length() - best.r - .85, 0, T.v.cut_step)
		if best.ball.size(): through = best; slide_left = d.length() + best.r + 1.3   # Relay: straight through and out the other side
	rig.strike(CUTS[cut_i], .30 if cut_i < 2 else .36, cut_dir); A.sfx.play("swing3" if cut_i == 2 else "swing", .8, 1.0 + cut_i * .08)

func _cut(dt: float) -> void:
	cut_t += dt; var wind: float = T.v.cut_wind; var end: float = T.v.cut_gap + (T.v.cut_rest if cut_i == 2 else 0.0)
	if cut_t >= wind:
		if not cut_done and (slide_left <= .4 or cut_t > .11 and not through or through and slide_left <= 2.0): cut_done = true; _land_cut()
		if cut_t < wind + .12 and A.shots.cut_back(pos, cut_dir, T.v.cut_reach + .7): A.did("return", pos)
	if cut_t >= end or cut_i < 2 and cut_next and cut_t >= T.v.cut_gap:
		if cut_next: _start_cut((cut_i + 1) % 3)
		else: cut_t = -1; combo = .45 if cut_i < 2 else 0.0; if cut_i == 2: cut_i = -1

func _land_cut() -> void:
	var third := cut_i == 2; var reach: float = T.v.cut_reach * (1.15 if third else 1.0); var arc := deg_to_rad(T.v.cut_arc); var name_: String = CUTS[cut_i]
	A.fx.slash(pos if not is_instance_valid(through) else Vector3(through.pos.x, .2, through.pos.z) - cut_dir * .7, cut_dir, name_, reach + (.55 if third else .35), Fx.GOLD if third else Fx.CYAN, .27 if third else .20, 1.15 if third else 1.0)
	events.append(["cut", cut_i, cut_dir])
	if third: A.deck.third_cut(pos, cut_dir); A.fx.scar(pos + cut_dir * .5, pos + cut_dir * (reach + 1.6), .34); A.fx.slash(pos, cut_dir, name_, reach + 1.3, Fx.GOLD, .20, .45)
	var hits: Array = A.in_arc(pos, cut_dir, reach, arc); var landed := 0
	if is_instance_valid(through) and not through.gone and not hits.has(through): hits.append(through)
	for f: Node3D in hits:
		if f.ball.size(): A.echo.volley(f); landed += 1; continue
		A.cut_plane = Hero.normal(name_, cut_dir)
		if f.hurt(T.v.cut_dmg3 if third else T.v.cut_dmg, "cut", pos, "kit"):
			landed += 1; cutting = f; f.mark(); f.push(cut_dir * (3.0 if not third else 1.2)); f.stun(.09); contact(f, cut_dir, name_)
			if A.style == "tag" and A.echo.on and not f.gone and f.light() and A.echo.serve(f): continue
			if third and f.launch(T.v.launch): f.popped = false; launched = f; A.did("launch", f.pos)
	if landed:
		cuts_hit += 1; load_up(1); A.sfx.play("launch" if third else "cut", 1.0, 1.0 + cut_i * .06); A.kick(cut_dir * (.26 if third else .13)); A.rumble(.25 if not third else .5, .06); A.freeze(.055 if third else .028)
		if third: A.punch = maxf(A.punch, .5)

## What a blade does where it meets a body: a thin cut of light, sparks thrown along the swing, and a flash on the floor.
func contact(f: Node3D, d: Vector3, name_: String, c := Fx.CYAN) -> void:
	var q: Array = Hero.SWINGS[name_]; var along: Vector3 = Basis.looking_at(d, Vector3.UP) * Hero.plane(name_, d) * Vector3(signf(q[2] - q[1]), 0, 0)
	var out := (along + d * .7).normalized(); var big := 1.0 if c != A.echo.HUE else .62; if f.paper: A.fx.scraps(f.center(), int(8 * big), 8, out)
	elif f.dry: A.fx.burst(f.center(), int(12 * big), Fx.GOLD, 16, out, .07, 9); A.fx.chips(f.center(), int(5 * big), Color(.55, .42, .30), 8, out, .16); A.sfx.at(f.pos, "clang", .45, .9, .12, .05)
	else: A.fx.gush(f.center() - out * f.r * .3, out, (.95 + f.r * .8) * big); A.fx.bleed(f.center(), (5 + f.r * 5) * big * big, out, 9, .062 + f.r * .025); A.sfx.at(f.pos, "splat", .6, 1.25 - f.r * .3, .12, .05)
	A.fx.slit(f.center(), along, 1.3 + f.r * 1.2, Fx.WHITE if c == Fx.CYAN else c); A.fx.burst(f.center(), 9, c, 15, (along + d * .5).normalized(), .06, 3); A.fx.light(f.pos, c, 2.6, .10)

func load_up(n: int) -> void: loaded = mini(int(T.v.load_max), loaded + n)

## Cut, cut, fire: a blast that throws them and slides you back.
func _gun_cut() -> void:
	b_fire = 0; cut_t = -1; cut_i = -1; combo = 0; slide_left = 0; rig.swing = ""; var strong := loaded > 0; loaded = maxi(0, loaded - 2)
	var d := cut_dir; var hit := false; events.append(["clap", 0, d]); rig.firing = true; rig.aim_k = 1
	for f: Node3D in A.in_arc(pos, d, 4.6, 1.3):
		if f.hurt(60.0 * (T.v.load_dmg if strong else 1.0), "loaded", pos, "kit"): hit = true
		f.push(d * 17); f.stun(.1)
	var m := pos + d * .9 + Vector3(0, 1.0, 0); A.power.muzzle(m - d * .3, d, 6.4, 3.0); A.power.boom(pos + d * 2.8 + Vector3(0, .7, 0), 1.5, 3.0, .6); A.fx.scar(pos + d * 1.0, pos + d * 4.6, .55, Fx.GOLD, 1.6); A.fx.burst(m, 34, Fx.GOLD, 26, d, .08, 2); A.fx.puff(pos + d * 1.6, 4, Color(.62, .64, .84), 4); A.fx.light(pos + d * 2, Fx.GOLD, 6, .16, 9); A.sfx.play("clap", 1.2); A.sfx.play("loaded")
	vel = -d * 13; slid = .16; safe = maxf(safe, .18); gun_wait = [.12, .2]; A.kick(d * .40); A.rumble(.8, .12); rig.kick(0); rig.kick(1)
	if hit: A.impact(pos + d * 2.4 + Vector3(0, .8, 0), Color(.16, .50, 1.0)); A.freeze(.07, true); A.did("guncut", pos)

## Up after an enemy you launched. Each press cuts through it to the other side, and the last one drives it into the floor.
func _start_air() -> void:
	target = launched; state = AIR; st = 0; air_n = 0; air_t = 9.0; cut_t = -1; cut_i = -1; combo = 0; slide_left = 0; var d: Vector3 = pos - target.pos; d.y = 0; air_side = d.normalized() if d.length() > .05 else -aim; safe = maxf(safe, .2); A.did("air", target.pos)

func _air(dt: float, it: Dictionary) -> void:
	if b_dash > 0 and charges >= 1: start_dash(it.move if it.move.length() > .2 else aim); return
	if not is_instance_valid(target) or target.gone or target.state == target.FALLING: state = FREE; pos = A.back_on(pos); launched = null; return
	air_t += dt; target.hang(.25); target.vel *= maxf(0, 1 - dt * 12); vel = Vector3.ZERO
	var goal: Vector3 = target.pos + air_side * (target.r + .75); goal.y = maxf(target.pos.y - .25, .8); pos = pos.lerp(goal, 1 - exp(-dt * 34))
	if air_t < .10: _trail(dt, .025)
	if b_blade > 0 and air_t > .125:
		b_blade = 0; air_n += 1
		if air_n >= 4: state = FREE; if _try_spike(): return
		state = AIR; air_t = 0; air_hit = false; cut_dir = -air_side; air_side = (-air_side).rotated(Vector3.UP, randf_range(-.5, .5)); rig.strike("air0" if air_n % 2 else "air1", .28, cut_dir); A.sfx.play("swing", .8, 1.1 + air_n * .08)
	if not air_hit and air_t >= .04 and air_t < 1:
		air_hit = true; var name_ := "air0" if air_n % 2 else "air1"; A.fx.slash(target.pos - Vector3(0, .5, 0), cut_dir, name_, 2.2, Fx.CYAN, .22); events.append(["cut", 0, cut_dir]); A.cut_plane = Hero.normal(name_, cut_dir)
		if target.hurt(T.v.cut_dmg, "cut", pos, "kit"): load_up(1); target.mark(); contact(target, cut_dir, name_); A.sfx.play("cut", 1.0, 1.05 + air_n * .07); A.kick(cut_dir * .12); A.freeze(.025); A.rumble(.3, .05)
	if air_t > .42 and air_t < 9 or st > .5 and air_n == 0: state = FREE; pos = A.back_on(pos); launched = null

# --- dashing and leaping

func start_dash(d: Vector3) -> void:
	b_dash = 0; drink = 0; dir = Vector3(d.x, 0, d.z).normalized(); charges -= 1; cut_t = -1; cut_i = -1; combo = 0; slashing = false; slash_hit = []; meteor = false; missed = false; slide_left = 0; slid = 0; slip_done = false; ghost_t = 0; rig.swing = ""
	pos.y = 0; pos = A.back_on(pos); from = pos; st = 0; A.note_dash(pos, dir); left = pos; left_t = clock; sprint = A.quick(); sprint_off = 0.0
	var plan: Dictionary = A.plan_dash(pos, dir); dir = plan.dir; to = plan.to; span = from.distance_to(to); missed = plan.missed; caught = .5 if plan.get("caught", false) else 0.0
	var more: float = A.fam.dash_starts(from, to)
	if more > 0 and not plan.leap: var far: Vector3 = A.push_out(to + dir * more, .4); if A.ground(far) >= 0 and A.ground(from.lerp(far, .9)) >= 0: to = far; span = from.distance_to(to)
	A.echo.appear(from)
	if not plan.leap and is_instance_valid(A.boss) and A.boss.wave_near(pos): plan.leap = true; to = A.push_out(to, .4); span = maxf(.1, from.distance_to(to))   # over the ring on the floor
	if plan.leap:
		state = LEAP; dur = span / T.v.leap_speed; high = T.v.leap_high * clampf(span / 8.0, .4, 1.0); safe = maxf(safe, T.v.dash_safe); A.sfx.play("leap")
	else:
		state = DASH; dur = T.v.dash_time * clampf(span / T.v.dash_len, .3, 1.0); safe = maxf(safe, T.v.dash_safe); A.sfx.play("dash")
	A.fx.puff(pos, 5, Color(.58, .66, .88), 3.5); A.fx.burst(pos + Vector3(0, .1, 0), 6, Fx.CYAN, 9, -dir, .05, 3)

func _dash(dt: float) -> void:
	var was := pos; var k := minf(1, st / dur); pos = A.push_out(from.lerp(to, 1.0 - pow(1.0 - k, 1.6)), .38); vel = dir * T.v.run * T.v.dash_after; _trail(dt, .030); A.fam.dashing(pos, dir)
	if b_blade > 0 and not slashing:   # a second press is kept, and becomes the first cut after the dash
		b_blade = 0
		if _try_spike(): return
		slashing = true; rig.strike("dash", .30, dir); A.sfx.play("swing3")
	if slashing: _slash_path()
	if k >= 1:
		A.fx.line(from + Vector3(0, .6, 0), pos + Vector3(0, .6, 0), 1.0, Fx.CYAN, .22, 7)
		if slashing: _slash_show()
		A.deck.dashed(from, pos); state = FREE; since_dash = 0; boost = .15; if _lost_ground(): return
		pos = A.keep_on(was, pos, .38, false)

func _slash_path() -> void:
	A.shots.cut_line(from, pos + dir * 1.4)   # diamonds too, the moment the blade gets there
	for f: Node3D in A.foes:
		if f.gone or slash_hit.has(f) or f.ball.size() or f.up() and not f.light(): continue
		if A.off_line(f.pos, from, pos) < f.r + .75:
			slash_hit.append(f); A.cut_plane = Hero.normal("dash", dir)
			if f.hurt(T.v.slash_dmg, "slash", f.pos - dir, "kit"):
				cutting = f; f.mark(); f.stun(.16); f.push(dir * 2.5); contact(f, dir, "dash"); A.sfx.play("cut", 1.0, 1.15, .06, .02)
				if A.style == "tag" and A.echo.on and not f.gone and f.light(): A.echo.serve(f)

func _slash_now() -> void:
	slashing = true; rig.strike("dash", .30, dir); A.sfx.play("swing3"); _slash_path(); _slash_show()

func _slash_show() -> void:
	A.fx.line(from - dir * .8 + Vector3(0, .9, 0), pos + dir * 1.8 + Vector3(0, .9, 0), .85, Fx.CYAN, .30, 1, 1.2); A.fx.slash(pos - dir * .3, dir, "dash", 2.5, Fx.CYAN, .24); events.append(["slash", 0, dir, from, pos])
	A.fx.scar(from + dir * .6, pos + dir * 1.4, .26, Fx.CYAN)
	for f: Node3D in slash_hit:   # the cuts you did not see open a moment later
		for i in 3: A.fx.later(.05 + i * .035, func() -> void: if is_instance_valid(f) and not f.gone: var a := randf() * PI; A.fx.slit(f.center(), Vector3(cos(a), sin(a) * .8, -sin(a) * .5), 1.0 + f.r, Fx.CYAN, .12); if not f.dry: A.fx.bleed(f.center(), 2, Vector3(cos(a), 0, -sin(a)), 8))
	if slash_hit.size(): load_up(1); A.kick(dir * .28); A.freeze(.045); A.rumble(.5, .08); A.did("slash", pos)

func _leap(dt: float) -> void:
	if b_blade > 0 and not meteor and not missed: b_blade = 0; meteor = true; A.sfx.play("draw", .8); _aim_meteor()
	if meteor: st += dt * .7
	var k := minf(1, st / dur); pos = from.lerp(to, k); pos.y = (4 * high * k * (1 - k)) if not missed else (4 * high * k * (1 - k)) * (1 - k * .5); _trail(dt, .045)
	vel = dir * T.v.run
	if k < 1: return
	pos.y = 0
	if missed: state = FALL; st = 0; A.sfx.play("fall"); return
	if _lost_ground(): return
	pos = A.back_on(pos, .3); state = FREE; since_dash = 9; boost = .15; safe = maxf(safe, .08); rig.squash(1); land_t = .07
	if meteor:
		var s := clampf(span / T.v.leap_len, 0, 1); rig.strike("slam", .30); land_t = .16; A.shock(pos, lerpf(T.v.slam_size, T.v.meteor_size, s), lerpf(T.v.slam_dmg, T.v.meteor_dmg, s), "slam", 7.5, true); load_up(3); held_used = true; A.did("meteor", pos)
	else:
		A.fx.ring(pos, 1.8, Fx.WHITE, .25); A.fx.puff(pos, 7); A.sfx.play("land", .8)
		for f: Node3D in A.near(pos, 2.2): f.push((f.pos - pos).normalized() * 7)

## The stone you were going for has gone.
func _lost_ground() -> bool:
	if A.ground(pos) >= 0 or A.back_on(pos).distance_to(pos) < 1.5: return false
	spring(); return true

## There is nothing under you any more. You do not fall: one jump, and you are on the nearest thing that holds.
func spring() -> void:
	if T.v.falling >= 1: state = FALL; st = 0; vel = Vector3.ZERO; A.sfx.play("fall"); return
	pos.y = 0; from = pos; to = A.push_out(A.back_on(pos, 1.2), .4); span = maxf(.1, from.distance_to(to)); dir = (to - from).normalized() if span > .2 else aim; aim = dir if not firing else aim
	state = LEAP; st = 0; dur = clampf(span / float(T.v.leap_speed), .30, .60); high = 3.0; missed = false; meteor = false; slashing = false; cut_t = -1; cut_i = -1; slide_left = 0; slid = 0; safe = maxf(safe, dur); A.sfx.play("leap"); A.fx.ring(pos, 1.6, Fx.WHITE, .25); rig.squash(1)

## Hearts back, if nobody stops you. A dash breaks it off and keeps the flask full.
func _flask(dt: float) -> void:
	if b_flask > 0 and drink <= 0 and state == FREE and (A.mode != "practice" or A.lesson.on):
		b_flask = 0
		if hearts >= A.hearts_max(): A.hud.say("Your hearts are full"); A.sfx.play("tick")
		elif flasks <= 0: A.hud.say("No flask left"); A.sfx.play("tick", 1.0, .6)
		else: drink = DRINK; cut_t = -1; A.sfx.play("echo", .9, 1.5)
	if drink <= 0: return
	if state != FREE: drink = 0; return
	drink -= dt; if randf() < .5: var a := randf() * TAU; A.fx.bits.append([pos + Vector3(cos(a) * .9, .1, sin(a) * .9), Vector3(-cos(a), 5, -sin(a)), Color(.30, .95, .62), 0.0, .28, .06, 0, randf()])
	if drink <= 0: flasks -= 1; heal(HEAL); A.did("flask")
func heal(n: int) -> void:
	hearts = mini(A.hearts_max(), hearts + n); var c := Color(.30, .95, .62); A.fx.ring(pos, 2.8, c, .35); A.fx.burst(pos + Vector3(0, .6, 0), 26, c, 9, Vector3.UP, .08, 9); A.fx.light(pos, c, 5, .3, 7); A.sfx.play("full", .9, 1.3)

## A meteor bends toward whoever is near where you were going to land.
func _aim_meteor() -> void:
	var k := minf(.85, st / dur); var best: Node3D; var d := 4.5
	for f: Node3D in A.foes:
		if f.gone or f.waiting() or f.up() or A.ground(f.pos) != A.ground(to): continue
		var l: float = f.pos.distance_to(to)
		if l < d: d = l; best = f
	if not best: return
	var at: Vector3 = A.push_out(best.pos - dir * (best.r + .7), .4); if A.ground(at) != A.ground(to): return
	var here := Vector3(pos.x, 0, pos.z); to = at; from = (here - at * k) / (1.0 - k)

# --- the super: up, a ball of power grows overhead while the world crawls, and down it goes

func palms() -> Vector3: return (rig.hands[0].global_position + rig.hands[1].global_position) * .5

func _start_nova() -> void:
	b_nova = 0; A.pay_nova(); state = NOVA; st = 0; from = A.back_on(A.push_out(Vector3(pos.x, 0, pos.z), .4)); thrown = false; diving = false; slashing = false; missed = false; meteor = false; launched = null; safe = maxf(safe, 1.2)
	cut_t = -1; cut_i = -1; combo = 0; slide_left = 0; slid = 0; vel = Vector3.ZERO; b_blade = 0; rig.swing = ""; mark_at = _best_spot(); aim_ring = A.fx._shape(4, Transform3D(Basis().scaled(Vector3(.1, 1, .1)), mark_at + Vector3(0, .06, 0)), HURL + .12, A.power.tone())
	A.fx.ring(from, 2.6, A.power.tone(), .30); A.fx.puff(from, 9, Color(.58, .64, .88), 6); A.fx.chips(from, 8, Color(.32, .42, .56), 6, Vector3.ZERO, .14); A.fx.burst(from + Vector3(0, .1, 0), 16, A.power.tone(), 12, Vector3.ZERO, .06, 9); A.kick(Vector3(0, 0, -.22)); A.rumble(.4, .5); A.sfx.play("leap", 1.0, 1.1); A.sfx.play("charge", 1.1)

## Lands where it catches the most, close to where you point.
func _best_spot() -> Vector3:
	var d: Vector3 = aim_at - from; d.y = 0; var at: Vector3 = from + d.limit_length(8.5); var best := at; var top := 0.0; var r: float = T.v.nova_size * .8
	for f: Node3D in A.foes:
		if f.gone or f.waiting() or Vector2(f.pos.x - at.x, f.pos.z - at.z).length() > 4.0: continue
		var p := Vector3(f.pos.x, 0, f.pos.z); var mid := Vector3.ZERO; var n := 0
		for o: Node3D in A.near(p, r): mid += Vector3(o.pos.x, 0, o.pos.z); n += 1
		var s := n - p.distance_to(at) * .22
		if n and s > top: top = s; best = mid / n
	return A.back_on(best)

func _nova(dt: float) -> void:
	vel = Vector3.ZERO
	if not thrown:
		var k := minf(1, st / RISE); pos = from + Vector3(0, TOP * (1.0 - pow(1.0 - k, 2.6)) + .16 * smoothstep(RISE, HURL, st), 0); mark_at = mark_at.lerp(_best_spot(), 1.0 - exp(-dt * 16)); dir = mark_at - from; dir.y = 0; dir = dir.normalized() if dir.length() > .3 else aim
		if st < RISE + .05: _trail(dt, .032, .20)
		else:   # sparks drawn into the ball
			for i in 2: var o := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized() * randf_range(1.6, 2.8); A.fx.bits.append([A.power.held.global_position + o, -o * 8.5, A.power.tone() if i else A.power.other(), 0.0, .15, .055, 0, randf()])
		if aim_ring.size() and is_instance_valid(aim_ring[0]): var r: float = T.v.nova_size * smoothstep(0.0, .18, st); aim_ring[0].global_transform = Transform3D(Basis().scaled(Vector3(maxf(r, .1), 1, maxf(r, .1))), mark_at + Vector3(0, .06, 0))
		if st < HURL: return
		thrown = true; st = 0; b_blade = 0; A.power.hurl(palms() + Vector3(0, .9, 0), mark_at, 1.0, "kit"); A.sfx.play("hurl", 1.1); A.fx.star(palms() + Vector3(0, .9, 0), 1.8, Fx.WHITE, .10); A.kick(dir * .25); events.append(["nova", 0, dir, mark_at]); A.did("nova", mark_at); return
	if b_blade > 0 and not diving and st > .08: b_blade = 0; diving = true; to = A.back_on(A.push_out(mark_at, .4)); from = pos; st = 0; safe = maxf(safe, .4); rig.strike("slam", .34, dir); A.sfx.play("draw", .8)
	if diving:
		var k := minf(1, st / .13); pos = from.lerp(to, k * k * .6 + k * .4); _trail(dt, .022)
		if k >= 1: pos = to; _touch_down(.16); A.shock(pos, T.v.slam_size * 1.1, T.v.slam_dmg, "slam", 7.5, true); load_up(3); held_used = true; A.did("dive", pos)
		return
	var fall := clampf((st - .15) / .17, 0, 1); pos = Vector3(from.x, (TOP + .16 + .30 * sin(minf(st / .15, 1) * PI * .5)) * (1.0 - fall * fall), from.z) - dir * .5 * minf(st / .3, 1); pos = Vector3(pos.x, pos.y, pos.z)
	if fall >= 1: pos = A.back_on(A.push_out(Vector3(pos.x, 0, pos.z), .38)); _touch_down(.09); A.fx.puff(pos, 6); A.sfx.play("land", .7)

func _touch_down(t: float) -> void: pos.y = 0; state = FREE; st = 0; since_dash = 9; boost = .15; safe = maxf(safe, .25); rig.squash(1); land_t = t; aim_ring = []

# --- slam and spike

func start_slam() -> void:
	state = SLAM; st = 0; from = Vector3(pos.x, 0, pos.z); cut_t = -1; cut_i = -1; combo = 0; b_blade = 0; slide_left = 0; safe = maxf(safe, .30); meteor = false; rig.swing = ""
	var d: Vector3 = aim_at - pos; d.y = 0; to = A.keep_on(pos, pos + d.limit_length(4.0), .38, false); dir = d.normalized() if d.length() > .1 else aim; A.sfx.play("leap", .8, 1.2)

func _slam(dt: float) -> void:
	if b_dash > 0 and charges >= 1: start_dash(dir); return
	var k: float = st / T.v.slam_time
	if k > .55 and not meteor: meteor = true; rig.strike("slam", .34)
	pos = from.lerp(to, minf(1, k * 1.2)); pos.y = 2.1 * sin(minf(k / .60, 1) * PI * .5) if k < .60 else 2.1 * (1 - pow((k - .60) / .40, 2.0)); _trail(dt, .035, .11)
	if k >= 1:
		pos.y = 0; state = FREE; since_dash = 9; rig.squash(1); land_t = .13; events.append(["slam", 0, dir])
		if A.shock(pos, T.v.slam_size, T.v.slam_dmg, "slam", 6.6, false) > 0: load_up(3)
		A.did("slam", pos)

func _try_spike() -> bool:
	var best: Node3D; var score := 5.5
	for f: Node3D in A.foes:
		if f.gone or f.pos.y < .55 or f.ball.size() or not f.ripe(): continue
		var d: Vector3 = f.pos - pos; d.y = 0
		if d.length() < score: score = d.length(); best = f
	if not best: return false
	target = best; launched = null; state = SPIKE; st = 0; from = pos; b_blade = 0; safe = maxf(safe, .35); best.hang(.3); A.sfx.play("draw", .7, 1.6); return true

func _spike(dt: float) -> void:
	if not is_instance_valid(target) or target.gone: state = FREE; pos = A.back_on(pos); return
	var k := minf(1, st / .09); pos = from.lerp(target.pos + Vector3(0, 1.25, 0) - aim * .5, 1.0 - pow(1.0 - k, 2.0)); _trail(dt, .025)
	if k < 1: return
	# smash it into a friend if there is one ahead
	var land: Vector3 = target.pos + aim * 2.5; var best := 6.0
	for f: Node3D in A.foes:
		if f == target or f.gone or f.pos.y > .4: continue
		var d: Vector3 = f.pos - target.pos; d.y = 0
		if d.length() < best and (d.length() < 1.5 or aim.dot(d.normalized()) > .4): best = d.length(); land = f.pos
	target.spike(land); rig.strike("spike", .34, aim); A.fx.slash(pos - Vector3(0, 1.0, 0), aim, "spike", 2.7, Fx.GOLD, .28, 1.2); contact(target, aim, "spike", Fx.GOLD); A.sfx.play("cut", 1.1, .8); A.freeze(.06); A.punch = maxf(A.punch, .6); load_up(1); A.did("spike", target.pos)
	pos = A.back_on(target.pos - aim * 1.2); pos.y = 1.1; state = FREE; since_dash = 9

func _fall(dt: float) -> void:
	pos.y -= dt * (6 + st * 40); pos += vel * dt * .3
	if st > .5:
		state = FREE; pos = A.back_on(last_safe, .9); pos.y = 0; vel = Vector3.ZERO; safe = 1.2; A.fx.ring(pos, 1.6, Fx.CYAN); A.fx.light(pos, Fx.CYAN, 4, .2); A.sfx.play("swap")
		if A.mode == "fight" and A.fighting() and not (is_instance_valid(A.boss) and A.boss.act == "dying"): lose_heart()
		elif A.mode == "fight": A.fell()

# --- guns

func _guns(dt: float) -> void:
	for i in 2: gun_wait[i] -= dt
	if not firing or drink > 0 or busy_cutting() or state == SLAM or state == SPIKE or state == NOVA or state == RIDE and A.rides.on.get("kind") != "zip" or state == AIR and air_n > 0: return
	var both: bool = not A.echo.has_gun()
	for i in 2:
		if gun_wait[i] > 0 or i == 1 and not both or not A.armory.ready_(A.guns[i], "kit", i): continue
		var gun: String = A.guns[i]; var rate: float = A.armory.rate(gun, "kit", i); gun_wait[i] = 1.0 / rate
		if both and A.guns[0] == A.guns[1] and absf(gun_wait[1 - i]) < .3 / rate: gun_wait[1 - i] = .5 / rate
		var m: Vector3 = rig.muzzle(i); var d: Vector3 = aim_at - m; d.y = 0
		if d.length() < 1.6 or d.normalized().dot(aim) < .5: d = aim
		var hot := loaded > 0
		if hot: loaded -= 1
		A.armory.fire(m, d.normalized(), gun, "kit", hot, i, aim_at); if gun != "beam": rig.kick(i)
		events.append(["shot", gun, d.normalized(), aim_at])

## You left the spot this blow lands on only just now.
var left := Vector3.ZERO; var left_t := -9.0
func late() -> bool: return clock - left_t < float(T.v.late) and state in [DASH, LEAP, FREE]
## A blow on a round patch of floor, and one along a line. True: it got you. A dash out of it at the last moment is a dodge.
func struck(at: Vector3, reach: float, high_: float, from_: Vector3) -> bool:
	if Vector2(pos.x - at.x, pos.z - at.z).length() < reach and pos.y < high_: return hurt(from_)
	if late() and Vector2(left.x - at.x, left.z - at.z).length() < reach: A.dodged(from_)
	return false
func lined(a: Vector3, b: Vector3, wide: float, high_: float, from_: Vector3) -> bool:
	if A.off_line(pos, a, b) < wide and pos.y < high_: return hurt(from_)
	if late() and A.off_line(left, a, b) < wide: A.dodged(from_)
	return false

func hurt(from_: Vector3) -> bool:
	if not can_be_hit():
		if state == DASH or late(): A.dodged(from_)
		return false
	safe = 1.0; drink = 0; vel = (pos - from_).normalized() * 9; vel.y = 0; slid = .10; cut_t = -1; cut_i = -1; slide_left = 0; rig.flash(1.0, Fx.CORAL); rig.jolt(vel.normalized(), 9)
	A.freeze(.1, true); A.shots.clear_near(pos, 4.5); A.fx.ring(pos, 4.5, Fx.CORAL, .35); A.fx.burst(pos + Vector3(0, .9, 0), 16, Fx.CORAL, 14, vel.normalized(), .07); A.fx.light(pos, Fx.CORAL, 5, .2); A.kick(vel.normalized() * .5); A.rumble(1, .25); A.sfx.play("hurt"); A.stain = 1.0
	if A.mode == "fight": lose_heart()
	return true

func lose_heart() -> void:
	hearts -= 1
	if hearts <= 0: state = DOWN; st = 0; A.down()

## A blade kill keeps you moving: a dash back, and a burst of speed.
func flow() -> void: charges = minf(A.dashes_max(), charges + float(T.v.flow)); boost = maxf(boost, .22)

func show_body(dt: float) -> void:
	position = pos; visible = state != DOWN and not (safe > .15 and state == FREE and A.stain > 0 and fmod(clock, .10) < .03) and not A.twin_gone
	var on: bool = rig.swinging(); look_t -= dt
	if look_t > 0: pass
	else: look = aim
	if state == RIDE: pass
	elif state == AIR: look = cut_dir if air_t < 1 else -air_side
	elif state == DASH or state == LEAP and not firing: look = dir
	elif on and look_t <= 0 and rig.swing_t < .22: look = cut_dir if rig.swing.begins_with("cut") else dir if rig.swing == "dash" else aim
	elif look_t <= 0 and not firing and vel.length() > 2: look = vel.normalized()
	for i in 2: rig.arm(i, A.guns[i]); rig.empty[i] = A.guns[i] == "disc" and A.armory.away("kit", i)
	rig.face(look, dt, 34.0); rig.firing = firing and not on and state != DASH; rig.mood = "run"; var spin := 0.0
	match state:
		DASH: rig.mood = "dash"
		LEAP: rig.mood = "leap" if not meteor else "slam"; rig.mood_k = st / dur; spin = -TAU * smoothstep(.10, .75, st / dur) if span > 6 and not firing else -.25
		SLAM: rig.mood = "slam"; spin = -TAU * smoothstep(.05, .62, st / T.v.slam_time)
		SPIKE: rig.mood = "slam"; spin = -TAU * smoothstep(0, 1, st / .09)
		FALL: rig.mood = "fall"; spin = st * 7
		AIR: rig.mood = "air"
		RIDE:
			if A.flight.busy(): rig.mood = "slam" if A.flight.phase == "down" else "nova"; spin = -TAU * 2.0 * smoothstep(.0, .5, ride_k) if A.flight.phase == "up" else 0.0
			elif A.rides.on.get("kind") == "zip": rig.mood = "zip"
			else: rig.mood = "land" if A.rides.t < .13 else "leap"; rig.mood_k = ride_k; spin = -TAU * 2.0 * smoothstep(.04, .55, ride_k)
		NOVA: rig.mood = "slam" if diving else "hurl" if thrown else "nova"; spin = TAU * smoothstep(0.0, .85, st / (RISE + .10)) if not thrown else 0.0; look = dir; look_t = 0
	if state == FREE and pos.y > .15: rig.mood = "air"
	if land_t > 0 and state == FREE and not (on and rig.swing_t < .05): rig.mood = "land"
	if A.twin_t >= 0: rig.mood = "draw"; rig.swing = ""
	var hot: float = smoothstep(0.0, .35, A.crit_t); if hot != gilt: gilt = hot; rig.blade_glow.set_shader_parameter("color", Color(.80, .97, 1.0).lerp(Color(1.0, .74, .18), hot))   # a gold blade: critical hits
	rig.animate(dt if A.twin_t < 0 else A.frame, vel if state == FREE else Vector3.ZERO, spin)
	var foot := int(rig._walk / PI); if foot != step_n: step_n = foot; if state == FREE and pos.y < .1 and vel.length() > 2.5 and land_t <= 0: A.sfx.play(UNDERFOOT.get(A.world.look, "step"), clampf(vel.length() / 8.0, .5, 1.1), 1.0, .10, .08)   # a foot comes down
