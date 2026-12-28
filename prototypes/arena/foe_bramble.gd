extends "res://foe_guard.gd"
## Bramble, the Walking Island: the guard at the end of level 1. An old tortoise that carries an island on its back.
##   Spin: it pulls in and spins across the island, bouncing off the edges. Then it is dizzy and lands on its back, golden belly up. Get a rock between you and it, and it lands there at once.
##   Stomp: it stands up and comes down hard. A ring runs out over the floor: dash as it comes, and you leap over it.
##   Shake: its tree throws rings of petals.
## Below half health half its leaves are gone, and everything comes twice.

const Body := preload("res://bramble_body.gd"); const HP := 2700.0
const WIDE := 2.05; const FAST := 13.5
var skull: Node3D; var way := Vector3.BACK; var left := 0; var going := 0.0; var slam_t := 0.0; var end_ := Vector3.ZERO; var turned := 0.0

func setup(arena, kind_: String, at: Vector3, _guard := 0.0) -> void:
	_build(arena, kind_, at, Body.new(), HP, WIDE, 1.2); rig.on_step = _foot; core = _piece("core", 0, 1.0, 1.5); skull = _piece("head", 0, .62, 1.0)
func pieces() -> Array: return [core, skull]
func covers() -> Array: return [[pos + Vector3(0, 1.7, 0), 2.1], [pos + Vector3(0, 3.6, 0), 1.2]] if act != "spin" else []
func circles() -> Array: return [[goal, 3.4, wait_for - st]] if act == "stomp" and leg <= 1 else []
func lanes() -> Array: return [[pos, end_, WIDE + .15, maxf(0, wait_for - st) if leg == 1 else 0.0]] if act == "spin" and leg in [1, 2] else []
func attacking() -> bool: return act in ["spin", "stomp", "shake"]
func hot_core() -> bool: return open_t > 0 and act == "flipped" or act == "fallen"
func _soft(p: Node3D) -> float:
	if p == core: return 1.8
	if act in ["flipped", "fallen"]: return .7
	return 1.0 if p == skull else .40

func step(dt: float) -> void:
	_tick(dt); _run_waves(dt); _fly(dt); _shown = Vector3.ZERO; slam_t = maxf(0, slam_t - dt)
	match act:
		"arrive": _arrive(dt)
		"walk": _walk(dt)
		"spin": _spin(dt)
		"stomp": _stomp(dt)
		"shake": _shake(dt)
		"flipped": _on_its_back(dt)
		"fallen": if st > hold: _begin_("rise")
		"rise": _get_up(dt)
		"burst": _burst(dt)
		"dying": _dying(1.5, Body.ROCK)
	if beaten and act == "flipped": _topple()
	if not angry and hp < full * .5 and act == "walk": angry = true; _begin_("burst")
	_slide(pos); var there := not waiting(); block[0] = Vector3(pos.x, 0, pos.z); block[1] = 1.75 if there and act != "spin" else -9.0
	core.on = there and hot_core(); core.pos = Vector3(pos.x, 0, pos.z) + facing * 1.35; skull.on = there and act in ["walk", "stomp", "shake", "burst"]; skull.pos = Vector3(pos.x, 0, pos.z) + facing * 2.7

func _walk(dt: float) -> void:
	var k := _kit(); _look(k, dt, 1.7 if not angry else 2.4); var d := k - pos; _walk_to(pos + facing * (1.0 if d.length() > 4.5 else 0.0), 2.1 if not angry else 2.8, dt, 2.2); cool -= dt
	if cool > 0 or not A.may_attack(self): return
	_next_of(["stomp", "spin"] if not stirred() else ["spin", "shake", "stomp"] if not angry else ["spin", "stomp", "shake"])

# --- spin

## How far that way until the edge or a rock stops it.
func _reach(from: Vector3, d: Vector3) -> Vector3:
	var p := from
	for i in 60:
		var q := p + d * .4; if A.ground(q + d * WIDE * .75) < 0 or _rock(q, WIDE * .80).size(): break
		p = q
	return p
func _aim(t: float) -> void:
	var d := _kit() + Vector3(A.kit.vel.x, 0, A.kit.vel.z) * .12 - pos; d.y = 0; way = d.normalized() if d.length() > .5 else facing; end_ = _reach(pos, way); wait_for = t * T.v.warn; warned = A.fx.warn_lane(pos, way, maxf(pos.distance_to(end_) + WIDE, 3.0), WIDE * 2.0, wait_for); A.sfx.at(pos, "warn", .9, .7); st = 0; leg = 1

func _spin(dt: float) -> void:
	match leg:
		0:
			if tick == 0: tick = 1; left = 3 if not angry else 4; A.sfx.at(pos, "draw", .8, .6); _say("spin", "Get a rock between you", "It spins into it and lands on its back")
			if st > .30: _aim(.80)
		1:
			turned += dt * (6 + 22 * st / wait_for); if st > .1 and fmod(st, .12) < dt: A.fx.puff(pos - way * 1.6, 2, Color(.80, .74, .60), 4)
			if st >= wait_for: warned = []; leg = 2; st = 0; going = 0; A.sfx.at(pos, "dash", 1.0, .5); A.sfx.at(pos, "swing3", .8, .5); A.kick(way * .2)
		2:
			turned += dt * 30; var p: Vector3 = pos + way * FAST * (1.0 if not angry else 1.12) * T.v.foe_speed * dt; _shown = way * 8; going += dt; if fmod(now, .05) < dt: A.fx.puff(pos - way * 1.4, 2, Color(.80, .74, .60), 5)
			if fmod(now, .07) < dt: A.fx.burst(pos + Vector3(0, .15, 0), 3, Fx.GOLD, 12, -way, .06)
			if _kit().distance_to(p) < WIDE + .30 and A.kit.pos.y < 1.4 and A.kit.can_be_hit(): A.kit.hurt(pos)
			var b := _rock(p, WIDE * .80)
			if b.size(): _crash(b, true); return
			if A.ground(p + way * WIDE * .75) < 0: _crash([], false); return
			pos = p
		3:   # one bounce done: it turns on the spot, and marks the next one
			turned += dt * 26; if st > .16: _aim(.52)
		4:   # out of breath, it wobbles, and over it goes
			turned += dt * maxf(3, 20 - st * 34); if st > .55: _flip_over(2.8)
func _crash(b: Array, rock: bool) -> void:
	left -= 1; A.kick(way * .4); A.rumble(.7, .15); A.sfx.at(pos, "slam", .9, .9 if not rock else .7); A.fx.puff(pos + way * WIDE, 12, Color(.80, .74, .60), 7); rig.squash(.7); leg = 3 if left > 0 else 4; st = 0
	if not rock: A.fx.chips(pos + way * WIDE, 8, Body.ROCK, 7, -way, .2); return
	var at: Vector3 = b[0] + (pos - (b[0] as Vector3)).normalized() * float(b[1]); A.fx.star(at + Vector3(0, 1, 0), 2.4, Fx.WHITE, .14); A.fx.burst(at + Vector3(0, 1, 0), 30, Fx.GOLD, 18, -way, .08); A.fx.chips(at + Vector3(0, 1, 0), 16, Body.ROCK, 9, -way, .26); A.sfx.at(pos, "crack", 1.0, .9); A.freeze(.07, true); A.punch = 1.3; A.score(2); pos = _room(pos - way * .8, 1.7); _flip_over(4.0)

func _flip_over(t: float) -> void:
	_begin_("flipped"); var k := _kit() - pos; var a := clampf(atan2(k.x, k.z), -.75, .75); facing = Vector3(sin(a), 0, cos(a)); turned = 0; _open_up(t); A.fx.puff(pos, 18, Color(.80, .74, .60), 7); A.sfx.at(pos, "slam", .9, .8); A.sfx.at(pos, "bramble2", .7, 1.2); A.kick(Vector3(0, 0, .35)); _say("open", "Its belly is gold", "Hit it. From both sides at once is best", true)
func _on_its_back(_dt: float) -> void: if open_t <= 0: _begin_("rise")

# --- stomp and shake

func _stomp(dt: float) -> void:
	match leg:
		0:
			tick += 1; leg = 1; st = 0; wait_for = (.95 if tick <= 1 else .60) * T.v.warn; goal = pos; goal.y = 0; warned = A.fx.warn_circle(goal, 3.4, wait_for); A.sfx.at(pos, "warn", .9, .55); A.sfx.at(pos, "bramble2", .8, .85)
		1:
			_look(_kit(), dt, .8)
			if st >= wait_for:
				warned = []; leg = 2; st = 0; pos = goal; rig.squash(1.0); _thump(goal, 3.4, .85); if waves.size(): waves[-1][2] = 7.4 if not angry else 8.4
				_petals(6, .7); _say("leap", "Dash as the ring comes", "You leap right over it")
		2:
			if st > .42 and tick < (1 if not angry else 2): leg = 0
			elif st > .42: _over(1.0)

func _petals(n: int, fast: float) -> void:
	var o := randf() * TAU; for i in n: var a := o + TAU * i / n; A.shots.rain(center() + Vector3(0, 2.4, 0) + Vector3(cos(a), 0, sin(a)) * 1.3, Vector3(cos(a), 0, sin(a)), fast, self)
	A.sfx.at(pos, "foe", .7, .8)
func _shake(dt: float) -> void:
	_look(_kit(), dt, .6)
	match leg:
		0:
			rig.sway = 1.0; if tick == 0: tick = 1; A.sfx.at(pos, "warn", .8, 1.2); A.sfx.at(pos, "dig", .8, 1.2)
			if st > .70 * T.v.warn: leg = 1; st = 0; tick = 0
		1:
			if st > tick * .46: tick += 1; _petals(14 if not angry else 18, .80); A.fx.chips(center() + Vector3(0, 2.6, 0), 10, Body.LEAF, 6, Vector3.ZERO, .16); A.kick(Vector3(.1, 0, 0)); rig.jolt(facing, 3)
			if tick >= (3 if not angry else 4): leg = 2; st = 0
		2: rig.sway = move_toward(rig.sway, 0, dt * 3); if st > .5: rig.sway = 0; _over(.7)

# --- coming, getting up, and losing its leaves

func _get_up(_dt: float) -> void:
	if leg == 0: leg = 1; A.sfx.at(pos, "bramble2", .8, 1.0)
	if leg == 1 and st > .35: leg = 2; _blow_back(8); A.fx.ring(pos, 4.5, Fx.WHITE, .35); A.sfx.at(pos, "land", 1.0, .6); A.fx.puff(pos, 14, Color(.80, .74, .60), 6)
	if st > .6: _over(.45)
func _burst(_dt: float) -> void:
	rig.sway = 1.0; shake = .08
	if leg == 0: leg = 1; A.sfx.at(pos, "bramble", .9, 1.0)
	if leg == 1 and st > .55: leg = 2; rig.bare(true); _blow_back(11); A.fx.chips(center() + Vector3(0, 3, 0), 46, Body.LEAF, 11, Vector3.ZERO, .24); A.fx.chips(center() + Vector3(0, 3, 0), 26, Body.LEAF2, 9, Vector3.ZERO, .18); A.fx.ring(pos, 7, Body.LEAF2, .5); _petals(18, .75); A.punch = 1.2; A.kick(Vector3(.2, 0, .3)); A.rumble(.8, .3)
	if st > 1.2: rig.sway = 0; order = 0; _over(.35)
## It comes spinning out of the sky, and looks up.
func _arrive(dt: float) -> void:
	if idle: return
	if leg == 0: leg = 1; A.sfx.at(pos, "fall", 1.0, .7); way = Vector3(1, 0, .25).normalized()
	if leg == 1:
		var k := clampf(st / .80, 0, 1); turned += dt * 26; pos = home - way * 26.0 * (1 - k) + Vector3(0, 13.0 * (1 - k * k), 0)
		if k >= 1: leg = 2; pos = home; turned = 0; rig.squash(1.0); A.kit.safe = maxf(A.kit.safe, .4); _thump(home, 3.0, 1.2, false); _blow_back(9)
	_look(_kit(), dt, 3.0)
	if leg == 2 and st > 1.30: leg = 3; A.sfx.at(pos, "bramble", 1.0, 1.05); A.rumble(.6, .5)
	if leg == 3: A.lines = maxf(A.lines, .4); A.line_at = pos + Vector3(0, 2, 0)
	if st > 2.2: cool = .5; _begin_("walk")
func _foot(_i: int, p: Vector3) -> void: A.fx.puff(p, 3, Color(.80, .74, .60), 3); A.sfx.at(pos, "land", .5, .5, .08, .05); A.kick(Vector3(0, 0, .04))

func show_body(dt: float) -> void:
	if not _show(dt): return
	var spun: bool = act == "spin" or act == "arrive" and leg <= 1; rig.tuck = 1.0 if spun else 0.0; rig.whirl = turned if spun else lerp_angle(rig.whirl, 0.0, minf(1, dt * 12)); rig.flip = 1.0 if act in ["flipped", "fallen"] else .35 * sin(st * 14) if act == "spin" and leg == 4 else 0.0
	var loud: bool = act == "arrive" and leg == 3 or act == "burst" and st < .9 or act == "dying"; rig.gape = 1.0 if loud else .6 if act == "stomp" and leg == 1 else 0.0; rig.rear = smoothstep(0, .7, st / wait_for) if act == "stomp" and leg == 1 else .5 if loud and act != "dying" else 0.0
	rig.pose(dt, _shown if act == "walk" else Vector3.ZERO); _mood(clampf(st / maxf(wait_for, .1), 0, 1) if act == "stomp" and leg == 1 or act == "spin" and leg == 1 else .8 if act == "spin" and leg in [2, 3] else 0.0)
