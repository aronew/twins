extends "res://foe_guard.gd"
## Tatsu, the Dragon Kite: the guard at the end of level 4. A long paper dragon, flown on a string from a reel in the middle of the island.
##   Swoop: a stripe shows where it will come through, and its whole body follows its head. A wall that runs past.
##   Coil: it flies round you in a ring that gets smaller. Dash out through it, or through the gap.
##   Paper storm: it circles high up and lets spirals rain down.
## After each of them the string pulls tight and glows gold. Dash or cut through it, and the dragon falls out of the sky.
## Below half health the last of its lanterns break off and fly on as Paper Kites.

const Body := preload("res://tatsu_body.gd"); const HP := 3900.0
const SOFT_AT := [1, 4, 7, 10, 13]          # the lanterns you can hit
var limbs: Array = []; var at := Vector3.ZERO; var way := Vector3.LEFT; var fast := 9.0; var high := 3.2; var reel: Node3D; var foot := Vector3.ZERO; var string: MeshInstance3D; var tight := 0.0; var was := Vector3.ZERO; var turnd := 1.0
var from_ := Vector3.ZERO; var end_ := Vector3.ZERO; var mid_ := Vector3.ZERO; var left := 0; var ang := 0.0; var wide := 5.0; var hit_t := 0.0; var gun_a := 0.0; var bite := false; var drum: Node3D

func setup(arena, kind_: String, at_: Vector3, _guard := 0.0) -> void:
	_build(arena, kind_, at_, Body.new(), HP, .85, 1.2); dry = true; hold = 3.8; A.blocks.erase(block); core = _piece("core", 0, 1.05, 1.2)
	for i in SOFT_AT.size(): limbs.append(_piece("limb", i, .62, 1.2))
	foot = _room(A.push_out(at_ + Vector3(0, 0, 1.0), .9), 1.2); _reel(); string = _flat(13, false); string.material_override.set_shader_parameter("tint", AMBER); at = foot + Vector3(-22, -6, -14); way = Vector3(1, .3, .5).normalized(); rig.stretch(at, -way); was = A.kit.pos
func _reel() -> void:
	reel = Node3D.new(); add_child(reel); reel.top_level = true; reel.global_position = foot; var wood: ShaderMaterial = rig.mat(Color(.44, .27, .20)); var dark: ShaderMaterial = rig.mat(Body.INDIGO); var gold_: ShaderMaterial = rig.mat(AMBER, .2)
	rig.add(reel, Rig.lathe([[0, 0], [.62, 0], [.56, .16], [.30, .24], [0, .24]], 8, true), wood); for s: float in [-1.0, 1.0]: rig.add(reel, Rig.box(.14, 1.25, .20), wood, Vector3(.44 * s, .72, 0), Vector3(0, 0, 6 * s))
	drum = Node3D.new(); reel.add_child(drum); drum.position = Vector3(0, 1.10, 0); rig.add(drum, Rig.lathe([[.40, -.30], [.40, -.24], [.20, -.20], [.20, .20], [.40, .24], [.40, .30], [0, .30]], 10, true), dark, Vector3.ZERO, Vector3(0, 0, 90)); rig.add(drum, Rig.lathe([[.26, -.18], [.27, 0], [.26, .18]], 10, true), gold_, Vector3.ZERO, Vector3(0, 0, 90)); rig.add(drum, Rig.box(.10, .10, .42), wood, Vector3(.40, .22, 0))
func top() -> Vector3: return foot + Vector3(0, 1.10, 0)
func pieces() -> Array: return [core] + limbs
func covers() -> Array: return []
func attacking() -> bool: return act in ["swoop", "coil", "storm"]
func hot_core() -> bool: return open_t > 0 and act == "down" or act == "fallen"
func waiting() -> bool: return gone or act == "arrive" and st < 1.2 or act == "dying"
func lanes() -> Array: return [[from_, end_, 1.25, maxf(0, wait_for - st) if leg == 1 else 0.0]] if act == "swoop" and leg in [1, 2] else []
func circles() -> Array: return [[mid_, 2.1, wait_for - st]] if act == "coil" and leg == 3 else []
## The body as a wall, for whoever wants to keep clear of it: the lanterns that are low enough to touch.
func walls() -> Array:
	var out: Array = []; if not sharp(): return out
	for i in range(0, Body.MANY - rig.short - 2, 2): if rig.spine[i].y < 1.7: out.append([rig.spine[i] * Vector3(1, 0, 1), rig.spine[i + 2] * Vector3(1, 0, 1)])
	return out
func sharp() -> bool: return act == "swoop" and leg == 2 or act == "coil" and leg in [2, 3]
func _soft(p: Node3D) -> float: return 1.7 if p == core else .8 if act in ["down", "fallen"] else .55 if p.part == "limb" else .9

# --- flying

## Turn toward a spot and fly on. The body follows.
func _fly_to(to: Vector3, speed: float, turn_: float, dt: float) -> void:
	var d := to - at; if d.length() > .1: var a := way.angle_to(d.normalized()); way = way.slerp(d.normalized(), minf(1, turn_ * dt / maxf(a, .001))).normalized() if a < 3.0 else way.rotated(Vector3.UP, turn_ * dt)
	fast = move_toward(fast, speed, dt * 40); at += way * fast * T.v.foe_speed * dt
func _round(c: Vector3, rad: float, h: float, speed: float, dt: float) -> void:   # along a circle
	ang += turnd * speed / maxf(rad, .5) * dt * T.v.foe_speed; var to := c + Vector3(cos(ang) * rad, h, sin(ang) * rad); var d := to - at; way = way.slerp((Vector3(-sin(ang), 0, cos(ang)) * turnd + d * .25).normalized(), 1 - exp(-dt * 12)).normalized(); at = at.move_toward(to, dt * (speed + 9))
func _burn() -> void:   # paper edges are sharp: whoever the body touches is hurt
	if not A.kit.can_be_hit() or A.kit.pos.y > 1.6 or hit_t > 0: return
	var k := _kit(); var n: int = Body.MANY - rig.short
	if at.y < 1.8 and Vector2(at.x - k.x, at.z - k.z).length() < 1.0: hit_t = .5; A.kit.hurt(at); return
	for i in n: var p: Vector3 = rig.spine[i]; if p.y < 1.7 and Vector2(p.x - k.x, p.z - k.z).length() < rig.wide(i) * .75 + .30: hit_t = .5; A.kit.hurt(p); return

func step(dt: float) -> void:
	_tick(dt); _fly(dt); hit_t -= dt; tight = move_toward(tight, 1.0 if act == "held" else 0.0, dt * 5)
	match act:
		"arrive": _arrive(dt)
		"walk": _hover(dt)
		"swoop": _swoop(dt)
		"coil": _coil(dt)
		"storm": _storm(dt)
		"held": _held(dt)
		"down": _down(dt)
		"fallen":
			if st > hold: _begin_("rise")
		"rise": _get_up(dt)
		"burst": _burst(dt)
		"dying": _going(dt)
	if beaten and act == "down" and leg > 0: _topple()
	if not angry and hp < full * .5 and act == "walk": angry = true; _begin_("burst")
	var low: bool = act in ["down", "fallen"]; rig.lead(at, way, dt, 1.0 if low or act == "dying" else 0.0); if sharp(): _burn()
	pos = Vector3(at.x, 0, at.z); mid = at.y; hung = at.y if not low else 0.0; var f := way * Vector3(1, 0, 1); facing = f.normalized() if f.length() > .1 else facing; _slide(foot.lerp(pos, .4)); was = A.kit.pos
	var there := not waiting(); core.on = there and hot_core(); core.pos = pos + facing * .1; core.mid = at.y + .5
	for i in limbs.size(): var p: Vector3 = rig.spine[SOFT_AT[i]]; var q: Node3D = limbs[i]; q.on = there and SOFT_AT[i] < Body.MANY - rig.short and p.y > -1.0; q.pos = Vector3(p.x, 0, p.z); q.mid = p.y; q.hung = p.y if p.y > 1.0 else 0.0

## High round the reel, looking down at you.
func _hover(dt: float) -> void:
	_round(foot, 6.0, 3.1 + sin(now * 1.7) * .4, 8.5, dt); cool -= dt
	if cool > 0 or A.kit.state == A.kit.DOWN: return
	if A.mode == "practice" and not live: return
	_next_of(["swoop", "coil"] if not stirred() else ["storm", "swoop", "coil"] if not angry else ["coil", "swoop", "storm"])

# --- swoop

func _swoop(dt: float) -> void:
	match leg:
		0:   # out over the edge, on the far side of you
			if tick == 0:
				tick = 1; if left <= 0: left = 1 if not stirred() else 2 if not angry else 3
				var k := _kit(); var a := atan2(at.z - k.z, at.x - k.x); if absf(sin(a)) > .82: a += .5   # mostly from the side, where there is the most to see
				var d := Vector3(cos(a), 0, sin(a)); goal = _over_edge(k, d) + d * 4.0; A.sfx.at(pos, "dash", .6, .7)
			_fly_to(goal + Vector3(0, 2.6, 0), 19.0 if not angry else 22.0, 7.5, dt)
			if (at - goal).length() < 5.0 or st > 1.9: leg = 1; st = 0; wait_for = (.95 if tick == 1 else .7) * T.v.warn; _stripe(); warned = A.fx.warn_lane(from_, (end_ - from_).normalized(), from_.distance_to(end_), 2.5, wait_for + .1); A.sfx.at(pos, "warn", .9, .9); A.sfx.at(pos, "tatsu2", .7, 1.1); _say("swoop", "It comes through the stripe", "Get off it. The whole body follows")
		1:
			var back := (from_ - end_).normalized(); _fly_to(from_ + back * (5.0 - 3.0 * st / wait_for) + Vector3(0, 2.2, 0), 7.0, 9.0, dt); var d := (end_ - from_).normalized(); if st > wait_for * .5: way = way.slerp(d, 1 - exp(-dt * 14)).normalized()
			if st >= wait_for: leg = 2; st = 0; warned = []; way = d; at = Vector3(at.x, 1.1, at.z); var o := Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), Vector2(from_.x, from_.z) - Vector2(d.x, d.z) * 8, Vector2(from_.x, from_.z)); at = Vector3(o.x, 1.1, o.y); fast = 24.0; A.sfx.at(pos, "dash", 1.1, .6); A.sfx.at(pos, "fall", .8, 1.4); A.kick(d * .25)
		2:
			var d := (end_ - from_).normalized(); way = d; at += d * 23.0 * T.v.foe_speed * dt; at.y = 1.05; if fmod(now, .06) < dt and A.ground(at) >= 0: A.fx.puff(at, 2, Color(.82, .76, .62), 5); A.fx.chips(at, 1, Body.PAPER, 6, -d, .16)
			if (at - end_).dot(d) > Body.GAP * (Body.MANY - rig.short) + 1.0:
				left -= 1; leg = 0; st = 0; tick = 2 if left > 0 else 0
				if left > 0: tick = 0
				else: _pull()
## The stripe goes through you, from edge to edge.
func _stripe() -> void: var k := _kit() + Vector3(A.kit.vel.x, 0, A.kit.vel.z) * .12; var d := (at - k) * Vector3(1, 0, 1); d = d.normalized(); from_ = _over_edge(k, d); end_ = _over_edge(k, -d)
func _over_edge(p: Vector3, d: Vector3) -> Vector3:
	var out := p; for i in 80: out = p + d * i * .4; if A.ground(out) < 0 and A.ground(out + d * 1.6) < 0: break
	return out

# --- coil

func _coil(dt: float) -> void:
	match leg:
		0: mid_ = _room(_kit(), 3.0); wide = 4.9; ang = atan2(at.z - mid_.z, at.x - mid_.x); var d := way * Vector3(1, 0, 1); turnd = 1.0 if Vector3(-sin(ang), 0, cos(ang)).dot(d) > 0 else -1.0; leg = 1; st = 0; A.sfx.at(pos, "tatsu2", .9, .95); A.sfx.at(pos, "warn", .7, 1.1); _say("coil", "It coils around you", "Dash out, right through it")
		1:   # up there it only shows what is coming
			_round(mid_, wide, 2.5, 14.0, dt); if st < .7: mid_ = mid_.lerp(_room(_kit(), 3.0), 1 - exp(-dt * 5))
			if st > 1.15 * T.v.warn: leg = 2; st = 0; A.sfx.at(pos, "dash", .9, .8)
		2:
			wide = lerpf(4.9, 2.9, smoothstep(0, 1.7, st)); _round(mid_, wide, 1.0, 14.5 if not angry else 16.0, dt); if fmod(now, .07) < dt: A.fx.chips(at, 1, Body.PAPER, 5, -way, .14)
			if st > 1.7: leg = 3; st = 0; wait_for = .72 * T.v.warn; warned = A.fx.warn_circle(mid_, 2.1, wait_for); A.sfx.at(pos, "warn", .9, 1.3)
		3:
			_round(mid_, 2.9, 1.0, 15.0, dt)
			if st >= wait_for:
				leg = 4; st = 0; warned = []; A.sfx.at(pos, "slam", 1.0, 1.0); A.sfx.at(pos, "snap", 1.0, .7); A.fx.ring(mid_, 3.0, Fx.PINK, .3); A.fx.burst(mid_ + Vector3(0, .6, 0), 30, Fx.PINK, 17, Vector3.ZERO, .08, 8); A.fx.puff(mid_, 12, Color(.82, .76, .62), 7); A.kick(Vector3(0, 0, .35)); if _kit().distance_to(mid_) < 2.15 and A.kit.pos.y < 1.2 and A.kit.can_be_hit(): A.kit.hurt(mid_)
		4:
			_fly_to(mid_ + Vector3(0, 7, 0) + way * Vector3(1, 0, 1) * 5, 15.0, 6.0, dt); if st > .55: _pull()

# --- paper storm

func _storm(dt: float) -> void:
	_round(foot, 4.2, 3.4, 10.0, dt)
	match leg:
		0:
			if tick == 0: tick = 1; A.sfx.at(pos, "charge", .8, 1.2); A.sfx.at(pos, "warn", .9, 1.1); gun_a = randf() * TAU; _say("storm", "A paper storm", "Go round with the spiral, or through the gaps")
			if st > .85 * T.v.warn: leg = 1; st = 0; tick = 0
		1:
			var every := .17 if not angry else .13
			if st > tick * every:
				tick += 1; gun_a += .31 * turnd; var arms := 3 if not angry else 4; for i in arms: var a := gun_a + TAU * i / arms; var d := Vector3(cos(a), 0, sin(a)); A.shots.rain(top() + Vector3(0, 2.3, 0) + d * .8, d, .84, self)
				A.sfx.at(pos, "foe", .5, 1.2, .06, .05); A.fx.star(top() + Vector3(0, 2.3, 0), 1.1, Fx.PINK, .08); A.kick(Vector3(.05, 0, 0))
			if st > (2.6 if not angry else 3.1): leg = 2; st = 0
		2: if st > .5: _pull()

# --- the string

## It pulls so hard that the string sings. That is the moment.
func _pull() -> void: _begin_("held"); left = 0; var k := _kit() - foot; var a := atan2(k.z, k.x) + turnd * 1.0; goal = foot + Vector3(cos(a), 0, sin(a)) * 7.2 + Vector3(0, 2.7, 0); tight = 0
func _held(dt: float) -> void:
	if leg == 0:
		_fly_to(goal, 15.0, 7.0, dt); if (at - goal).length() < 1.4 or st > 1.4: leg = 1; st = 0; A.sfx.at(pos, "draw", .9, 1.4); A.sfx.at(pos, "mark", .9, .7); A.fx.star(top(), 2.2, Fx.GOLD, .2); A.fx.ring(foot, 2.6, Fx.GOLD, .4); A.shots.clear_near(foot, 6.0); _say("string", "The string is gold", "Dash or cut through it", true)
		return
	var out := (at - foot) * Vector3(1, 0, 1); out = out.normalized(); at = at.lerp(goal + Vector3(sin(now * 9) * .25, sin(now * 7) * .2, cos(now * 8) * .25), 1 - exp(-dt * 7)); way = way.slerp((out + Vector3(0, .35 + .2 * sin(now * 6), 0)).normalized(), 1 - exp(-dt * 9)).normalized()
	if fmod(now, .16) < dt: var u := randf(); A.fx.burst(top().lerp(rig.neck(), u), 1, Fx.GOLD, 5, Vector3.ZERO, .05)
	var a2 := Vector2(foot.x, foot.z); var b2 := Vector2(rig.neck().x, rig.neck().z); var k2 := Vector2(A.kit.pos.x, A.kit.pos.z); var w2 := Vector2(was.x, was.z); var quick_: bool = A.kit.state in [A.kit.DASH, A.kit.LEAP, A.kit.SPIKE]
	var blade: bool = A.kit.cut_t >= .03 and A.kit.cut_t < .16 and A.off_line(A.kit.pos + A.kit.cut_dir * .9, foot, rig.neck() * Vector3(1, 0, 1)) < 1.0
	if quick_ and Geometry2D.segment_intersects_segment(w2, k2, a2, b2) != null or blade: _snap(); return
	if st > 3.0: A.sfx.at(pos, "dash", .7, .8); _over(.8)
func _snap() -> void:
	var a := top(); var b: Vector3 = rig.neck(); var c := (a + b) * .5; A.sfx.at(pos, "snap", 1.2, .9); A.sfx.at(pos, "slice", .9, 1.2); A.sfx.at(pos, "finish", .7, 1.3); A.freeze(.08, true); A.slow_t = .25; A.punch = 1.4; A.kick(Vector3(.2, 0, .2)); A.rumble(.8, .2); A.score(3); A.fx.line(a, b, .8, Fx.WHITE, .2); A.fx.star(A.kit.pos + Vector3(0, 1, 0), 2.6, Fx.GOLD, .2); for i in 9: A.fx.burst(a.lerp(b, i / 8.0), 3, Fx.GOLD, 10, Vector3.ZERO, .07)
	A.impact(c, Fx.GOLD); A.did("string", foot); _begin_("down"); goal = _room(at, 1.4); from_ = at
	if A.mode != "test" and not A.met.has("tatsu_cut"): A.met["tatsu_cut"] = true; A.hud.say("Its string is cut", "It falls out of the sky")
func _down(dt: float) -> void:
	if leg == 0:
		var k := clampf(st / .34, 0, 1); at = from_.lerp(goal + Vector3(0, .62, 0), k); at.y = lerpf(from_.y, .62, k * k); way = way.slerp(Vector3(way.x, -.5 * (1 - k), way.z).normalized(), .3).normalized()
		if k >= 1: leg = 1; st = 0; var f := _kit() - at; f.y = 0; way = f.normalized() if f.length() > .3 else Vector3.BACK; _open_up(3.4); A.sfx.at(pos, "slam", 1.0, 1.0); A.kick(Vector3(0, 0, .4)); A.fx.puff(goal, 16, Color(.82, .76, .62), 7); A.fx.chips(goal, 16, Body.PAPER, 8, Vector3.ZERO, .2); rig.jolt(Vector3.BACK, 6)
		return
	if open_t <= 0: _begin_("rise")

# --- coming, getting up, losing its tail

func _get_up(dt: float) -> void:
	if leg == 0: leg = 1; A.sfx.at(pos, "tatsu", .6, 1.15); A.sfx.at(pos, "dash", .7, .7); _blow_back(8); way = (way * Vector3(1, 0, 1) + Vector3(0, .9, 0)).normalized()
	_fly_to(foot + Vector3(cos(now), 0, sin(now)) * 5 + Vector3(0, 4, 0), 11.0, 5.0, dt); if st > .9: ang = atan2(at.z - foot.z, at.x - foot.x); A.sfx.at(pos, "zip", .6, 1.2); _over(.5)
func _burst(dt: float) -> void:
	_round(foot, 5.0, 3.0, 15.0, dt)
	if leg == 0: leg = 1; A.sfx.at(pos, "tatsu", .9, 1.0); shake = .5
	if leg == 1 and st > .6:
		leg = 2; var n: int = Body.MANY; for i in range(n - 5, n): var p: Vector3 = rig.spine[i]; A.fx.chips(p, 9, Body.PAPER, 9, Vector3.ZERO, .2); A.fx.burst(p, 8, Body.CORAL, 12); A.fx.star(p, 1.2, Fx.WHITE, .12)
		rig.short = 5; A.sfx.at(pos, "crack", 1.0, 1.2); A.sfx.at(pos, "snap", 1.0, .8); A.kick(Vector3(.2, 0, .3)); A.punch = 1.1; A.rumble(.7, .3)
		for i in (2 if A.mode != "test" else 0): var p: Vector3 = rig.spine[n - 2 - i * 2]; A.spawn("kite", A.back_on(Vector3(p.x, 0, p.z), 1.0))
		A.hud.say("Its tail breaks off", "And flies on by itself")
	if st > 1.5: order = 0; _over(.4)
## Out of the clouds below, up over the edge, and once round the reel.
func _arrive(dt: float) -> void:
	if idle: return
	if leg == 0: leg = 1; A.sfx.at(pos, "dash", .7, .5); A.sfx.at(pos, "zip", .7, .8)
	if st < .9: _fly_to(foot + Vector3(-9, 5.5, -3), 24.0, 3.2, dt)
	elif leg == 1: leg = 2; ang = atan2(at.z - foot.z, at.x - foot.x)
	if leg >= 2: _round(foot, 5.6, 3.2, 14.0, dt)
	if leg == 2 and st > 1.5: leg = 3; A.sfx.at(pos, "tatsu", 1.0, 1.0); A.rumble(.6, .5); A.kick(Vector3(.1, 0, .2))
	if leg == 3: A.lines = maxf(A.lines, .4); A.line_at = at
	if st > 2.5: cool = .5; _begin_("walk")
## One lantern after the other goes, from the tail to the head.
func _going(dt: float) -> void:
	at = at.lerp(Vector3(at.x, 1.1, at.z), 1 - exp(-dt * 5)); var n: int = Body.MANY
	while leg < 14 and st > .12 + leg * .085 and rig.short < n - 1: leg += 1; var p: Vector3 = rig.spine[n - 1 - rig.short]; rig.short += 1; A.power.boom(p, .9, 3.0, .5); A.fx.chips(p, 7, [Body.PAPER, Body.JADE, Body.CORAL][leg % 3], 8, Vector3.ZERO, .2); A.fx.burst(p, 7, Fx.GOLD, 14); A.sfx.at(pos, "pop", .8, .8 + leg * .07, .02, .02); A.kick(Vector3(randf() - .5, 0, randf() - .5) * .16)
	if st > 1.45: mid = 1.0; _finish_(Body.PAPER)

func leave() -> void: super(); if is_instance_valid(reel): reel.visible = false
func warm() -> void: super(); string.visible = true
func show_body(dt: float) -> void:
	if not _show(dt): return
	var down: bool = act in ["down", "fallen", "dying"]; rig.position = Vector3.ZERO; position = Vector3.ZERO; rig.rotation = Vector3.ZERO; rig.fallen = 1.0 if down else 0.0; rig.hot = move_toward(rig.hot, 1.0 if sharp() or act == "swoop" and leg == 1 or act == "coil" and leg == 1 else 0.0, dt * 4); rig.gape = 1.0 if act == "arrive" and leg == 3 or act == "burst" and st < .6 or act == "swoop" and leg == 2 or act == "rise" and st < .5 else .5 if act == "storm" and leg == 1 else 0.0
	rig.pose(dt, Vector3.ZERO); _mood(clampf(st / maxf(wait_for, .1), 0, 1) * .8 if act == "swoop" and leg == 1 or act == "coil" and leg == 3 else .35 if sharp() else 0.0); reel.visible = visible; reel.global_position = foot; drum.rotation.x += dt * (fast * .5 if not down else 0.0) * (1.0 - tight)
	string.visible = visible and not down and act != "rise" and act != "dying" and not (act == "arrive" and st < .3)
	if string.visible:
		var a := top(); var b: Vector3 = rig.neck(); var x := b - a; var l := x.length(); x /= maxf(l, .01); var y: Vector3 = x.cross(A.cam.global_basis.z).normalized(); var w := lerpf(.05, .20 + .05 * sin(now * 16), tight); string.global_transform = Transform3D(Basis(x * l * .5, y * w, x.cross(y)), (a + b) * .5); string.material_override.set_shader_parameter("power", l); string.material_override.set_shader_parameter("tint", Color(.72, .58, .42).lerp(Color(1.0, .74, .18), tight))
