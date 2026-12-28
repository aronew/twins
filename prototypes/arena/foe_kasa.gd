extends "res://foe_guard.gd"
## Kasa, the Wandering Blade: the guard at the end of level 2. The wind carries him, and his blade turns away whatever comes from the side he looks at.
## He can only look one way. So hit him from two sides, or hit him while he draws.
##   The draw: he crouches, a line shows where he will cut, and his blade glints gold. Strike in that moment and the blades clash: his guard breaks.
##   Crescents: diamonds thrown off the blade. Cut one, and it flies home.
##   Falling cut: he is gone, a circle follows you, and he comes down in it.
## After his cuts he kneels, and his chest is gold. Below half health he cuts three times in a row.

const Body := preload("res://kasa_body.gd"); const HP := 4300.0
const LONG := 12.0; const HALF := .95
var way := Vector3.BACK; var left := 0; var from_ := Vector3.ZERO; var end_ := Vector3.ZERO; var watch: Vector3 = Vector3.BACK; var turnd := 1.0; var hidden := false; var parry_t := 0.0; var slit := 0.0; var clash_t := 0.0

func setup(arena, kind_: String, at: Vector3, _guard := 0.0) -> void:
	_build(arena, kind_, at, Body.new(), HP, .78, 1.5); core = _piece("core", 0, .75, 1.5); hold = 3.4
func covers() -> Array: return [[pos + Vector3(0, 1.7, 0), 1.0]]
func circles() -> Array: return [[goal, 2.7, 1.05 * T.v.warn - st if leg == 1 else 0.0]] if act == "fall" and leg in [1, 2] else [[pos, 2.9, wait_for - st]] if act == "swipe" and leg == 0 else []
func lanes() -> Array: return [[from_, end_, HALF, maxf(0, wait_for - st)]] if act == "draw" and leg == 1 else []
func attacking() -> bool: return act in ["draw", "crescents", "fall", "swipe"]
func hot_core() -> bool: return open_t > 0 and act in ["kneel", "broken"] or act == "fallen"
func waiting() -> bool: return gone or act == "arrive" and st < .9 or act == "dying" or hidden
func _soft(p: Node3D) -> float: return 1.7 if p == core else 1.0
## The moment to strike back.
func ripe_now() -> bool: return act == "draw" and leg == 1 and wait_for - st < .42 and wait_for - st > -.02

## His blade is up while he walks and while he throws.
func guarding() -> bool: return act == "walk" or act == "crescents" or act == "swipe" and leg == 0
func struck(p: Node3D, dmg: float, how: String, from: Vector3, who: String) -> bool:
	if waiting(): return false
	var to: Vector3 = from - pos; to.y = 0; to = to.normalized() if to.length() > .1 else facing
	if ripe_now() and how in ["cut", "slash"] and who == "kit": _clash(); return true
	if who in ["kit", "echo"] and not how in ALONE: watch = to; lost = 0   # he turns to whoever hit him last
	if not guarding() or not how in ["shot", "loaded", "cut", "slash", "twincut"] or facing.dot(to) < .15: return super(p, dmg, how, from, who)
	if parry_t <= 0:
		parry_t = .09; var at := center() + to * .9 + Vector3(randf_range(-.3, .3), randf_range(-.3, .4), 0); A.sfx.at(pos, "clang", .5, 1.5, .12, .04); A.fx.burst(at, 5, Color(.85, .95, 1.0), 13, (to + facing.cross(Vector3.UP) * randf_range(-1, 1)).normalized(), .05); A.fx.star(at, .8, Fx.WHITE, .07); rig.hot = .35
		_say("guard", "His blade turns it away", "He can only look one way. Hit him from two sides")
	if how in ["cut", "slash"] and who == "kit": A.kit.vel = to * 8; A.kit.slid = maxf(A.kit.slid, .07); A.sfx.at(pos, "clang", .8, 1.1); A.kick(-to * .12)
	return false

## Two blades meet. Everything stops, and both of them fly apart.
func _clash() -> void:
	var k := _kit(); var mid_ := (pos + k) * .5 + Vector3(0, 1.3, 0); var d := pos - k; d.y = 0; d = d.normalized() if d.length() > .1 else -facing; A.fx.drop(warned); warned = []; clash_t = .5; _begin_("broken"); left = 0; way = d
	A.sfx.at(pos, "clang", 1.2, .7); A.sfx.at(pos, "cross", 1.0, .8); A.sfx.at(pos, "finish", .9, 1.2); A.freeze(.1, true); A.slow_t = .30; A.punch = 2.0; A.roll = .035; A.kick(d * .45); A.rumble(1, .3); A.impact(mid_, Fx.GOLD); A.fx.star(mid_, 4.2, Fx.WHITE, .20); A.fx.star(mid_, 2.8, Fx.GOLD, .30); A.fx.burst(mid_, 44, Fx.GOLD, 24, Vector3.ZERO, .09, 6); A.fx.slit(mid_, Vector3(1, .6, 0), 4.0, Fx.WHITE, .22); A.fx.slit(mid_, Vector3(-1, .6, 0), 4.0, Fx.GOLD, .26); A.fx.ring(Vector3(mid_.x, 0, mid_.z), 5, Fx.GOLD, .35)
	A.kit.safe = maxf(A.kit.safe, .6); A.kit.vel = -d * 11; A.kit.slid = maxf(A.kit.slid, .14); A.shots.theirs.clear(); A.score(4); facing = -d; _open_up(3.3); A.did("clash", pos); if A.mode != "test": A.hud.say("Clash", "His guard is broken" if not A.met.has("kasa_clash") else ""); A.met["kasa_clash"] = true

func step(dt: float) -> void:
	_tick(dt); _run_waves(dt); _fly(dt); _shown = Vector3.ZERO; parry_t -= dt; clash_t = maxf(0, clash_t - dt)
	match act:
		"arrive": _arrive(dt)
		"walk": _walk(dt)
		"draw": _draw(dt)
		"crescents": _crescents(dt)
		"fall": _fall_cut(dt)
		"swipe": _swipe(dt)
		"kneel": if open_t <= 0: _begin_("rise")
		"broken":
			if st < .22: pos = _room(pos + way * 15 * dt * (1 - st / .22), .9)
			if open_t <= 0: _begin_("rise")
		"fallen": if st > hold: _begin_("rise")
		"rise": _get_up(dt)
		"burst": _burst(dt)
		"dying": _dying(1.2, Body.STRAW)
	if beaten and act in ["kneel", "broken"]: _topple()
	if not angry and hp < full * .5 and act == "walk": angry = true; _begin_("burst")
	_slide(pos); var there := not waiting(); block[0] = Vector3(pos.x, 0, pos.z); core.on = there and hot_core(); core.pos = Vector3(pos.x, 0, pos.z) + facing * .30

func _walk(dt: float) -> void:
	var k := _kit(); var d := k - pos; var far := d.length(); var to := d.normalized() if far > .1 else facing; if watch.dot(to) < .2 and lost > .9: watch = to; lost = 0
	watch = watch.slerp(to, 1 - exp(-dt * 1.3)).normalized() if watch.dot(to) > -.95 else watch.rotated(Vector3.UP, dt * turnd); _look(pos + watch * 5, dt, 8.0); if fmod(now, 2.6) < dt: turnd = -turnd
	_walk_to(pos + to * clampf((far - 6.2) * .6, -1, 1) * 2 + to.cross(Vector3.UP) * turnd * 1.4, 4.6 if not angry else 5.6, dt, .9); cool -= dt; if far < 2.7: quiet += dt * 2
	if not A.may_attack(self): return
	if quiet > .5 and far < 3.0: quiet = 0; _begin_("swipe"); return
	if cool <= 0: _next_of(["draw", "crescents", "draw"] if not stirred() else ["draw", "fall", "crescents"] if not angry else ["draw", "fall", "draw", "crescents"])

# --- the draw

func _line() -> void:
	var d := _kit() + Vector3(A.kit.vel.x, 0, A.kit.vel.z) * .10 - pos; d.y = 0; way = d.normalized() if d.length() > .3 else facing; from_ = pos; end_ = pos + way * .6
	for i in 30:
		var q := pos + way * (.8 + i * .4); if q.distance_to(pos) > LONG or A.ground(q + way * .8) < 0 or _rock(q, .6).size(): break
		end_ = q
func _draw(dt: float) -> void:
	match leg:
		0:
			if tick == 0: tick = 1; left = 1 if not stirred() else 2 if not angry else 3; A.sfx.at(pos, "draw", .9, .7)
			wait_for = (1.0 if tick == 1 else .62) * T.v.warn; _line(); warned = A.fx.warn_lane(from_, way, from_.distance_to(end_) + .6, HALF * 2, wait_for); A.sfx.at(pos, "warn", .8, 1.25); leg = 1; st = 0; slit = 0
		1:
			if st < wait_for * .55:   # the line follows you, and then it stays
				_line(); if warned.size() and is_instance_valid(warned[0]): var l := from_.distance_to(end_) + .6; warned[0].global_transform = Transform3D(Basis.looking_at(way, Vector3.UP).scaled_local(Vector3(HALF, 1, l * .5)), from_ + way * l * .5 + Vector3(0, .05, 0))
			facing = way; if ripe_now() and slit <= 0: slit = 1; A.sfx.at(pos, "mark", 1.0, 1.6); A.fx.star(rig.blade_mid(), 2.6, Fx.GOLD, .22); A.fx.light(pos, Fx.GOLD, 4, .2, 6); _say("draw", "His blade glints gold", "Strike now, and the blades clash", true)
			if st >= wait_for: warned = []; _cut_through()
		2:
			if st > (.30 if left > 0 else .34):
				if left > 0: leg = 0; tick += 1; facing = way
				else: _begin_("kneel"); _open_up(2.5 if not angry else 2.8); _say("open", "Now he kneels", "Hit him")
func _cut_through() -> void:
	var k := _kit(); var hits: bool = A.off_line(k, from_, end_ + way * .6) < HALF + .15 and A.kit.pos.y < 1.4
	if hits and (A.kit.cut_t >= 0 and A.kit.cut_t < .26 or A.kit.slashing): pos = k - way * 1.2; _clash(); return
	for i in 6: rig.position = from_.lerp(end_, i / 6.0); rig.stance = "cut"; A.fx.ghost(rig, Color(.55, .95, .85), .20 + i * .03)
	rig.position = Vector3.ZERO; rig.snap("cut" if left % 2 else "cut2"); pos = end_; leg = 2; st = 0; left -= 1; A.sfx.at(pos, "slice", 1.1, .8); A.sfx.at(pos, "dash", .9, 1.2); A.sfx.at(pos, "swing3", .9, 1.2); A.kick(way * .3); A.punch = maxf(A.punch, .6)
	A.fx.line(from_ + Vector3(0, 1.2, 0), end_ + way * 1.4 + Vector3(0, 1.2, 0), .8, Fx.PINK, .26, 1, 1.2); A.fx.line(from_ + Vector3(0, 1.2, 0), end_ + way * 1.4 + Vector3(0, 1.2, 0), .34, Fx.WHITE, .16); A.fx.scar(from_, end_ + way * .8, .34, Fx.PINK); A.fx.puff(from_, 7, Color(.80, .74, .66), 5)
	if hits and A.kit.can_be_hit(): A.kit.hurt(from_)
	if angry: A.fx.later(.16, _aside.bind(end_, way.cross(Vector3.UP)))
## The cut leaves the line to both sides.
func _aside(at: Vector3, d: Vector3) -> void:
	if gone or act in ["broken", "dying"]: return
	for s: float in [-1.0, 1.0]: A.shots.foe_fire(at, d * s, true, .9, self)

# --- crescents, the falling cut, and the one for whoever stands too close

func _crescents(dt: float) -> void:
	_look(_kit(), dt, 5.0)
	match leg:
		0: leg = 1; st = 0; wait_for = (.62 if tick == 0 else .42) * T.v.warn; tick += 1; A.sfx.at(pos, "draw", .8, 1.1); A.sfx.at(pos, "warn", .7, 1.4)
		1: if st >= wait_for: leg = 2; st = 0; _throw()
		2:
			if st > .30 and tick < (2 if not angry else 3): leg = 0
			elif st > .55: _over(.75)
func _throw() -> void:
	way = facing; var n := 2; A.sfx.at(pos, "swing3", 1.0, .9); A.fx.slash(pos, way, "cut0" if int(tick) % 2 else "cut1", 2.9, Fx.PINK, .24, 1.1); rig.snap("cut" if int(tick) % 2 else "cut2"); A.kick(way * .12)
	for i in range(-n, n + 1): A.shots.foe_fire(pos + way.rotated(Vector3.UP, i * .16) * 1.4, way.rotated(Vector3.UP, i * .16), i % 2 == 0, 1.15 - absf(i) * .05, self)
	_say("crescents", "Cut the diamonds", "They fly home")

func _fall_cut(dt: float) -> void:
	var k := _kit()
	match leg:
		0:
			if tick == 0: tick = 1; A.sfx.at(pos, "leap", 1.0, .9); A.fx.puff(pos, 10, Color(.80, .74, .66), 6); A.fx.ring(pos, 2.4, Fx.WHITE, .25)
			pos.y = 16.0 * pow(st / .26, 1.4); if st >= .26: hidden = true; leg = 1; st = 0; goal = _room(k, .9); warned = A.fx.warn_circle(goal, 2.7, 1.05 * T.v.warn + .10); A.sfx.at(pos, "warn", .9, 1.0)
		1:
			if st < .68 * T.v.warn: goal = goal.lerp(_room(k, .9), 1 - exp(-dt * 8)); if warned.size() and is_instance_valid(warned[0]): warned[0].position = Vector3(goal.x, .05, goal.z)
			pos = Vector3(goal.x, 18, goal.z); if st >= 1.05 * T.v.warn: leg = 2; st = 0; warned = []; A.sfx.at(pos, "fall", .7, 1.3)
		2:
			pos.y = 18.0 * (1 - st / .10); if st < .10: return
			pos.y = 0; hidden = false; rig.plant(); var to := k - pos; to.y = 0; facing = to.normalized() if to.length() > .4 else facing; rig.snap("down"); A.sfx.at(pos, "slam", 1.0, 1.1); A.sfx.at(pos, "slice", 1.0, .7); A.fx.cracks(pos, 3.4, Fx.PINK, 1.6); A.fx.ring(pos, 3.6, Fx.WHITE, .28); A.fx.puff(pos, 12, Color(.80, .74, .66), 7); A.kick(Vector3(0, 0, .4)); A.rumble(.8, .2); A.punch = maxf(A.punch, .8); A.fx.line(pos + Vector3(0, 7, 0), pos, .7, Fx.WHITE, .18)
			if k.distance_to(pos) < 2.75 and A.kit.pos.y < 1.0 and A.kit.can_be_hit(): A.kit.hurt(pos)
			var o := atan2(facing.x, facing.z); for i in (8 if not angry else 12): var a := o + TAU * (i + .5) / (8 if not angry else 12); A.shots.foe_fire(pos, Vector3(sin(a), 0, cos(a)), i % 3 == 0, .9, self)
			_begin_("kneel"); _open_up(2.5); _say("open", "Now he kneels", "Hit him")

func _swipe(_dt: float) -> void:
	match leg:
		0:
			if tick == 0: tick = 1; wait_for = .55 * T.v.warn; warned = A.fx.warn_circle(pos, 2.9, wait_for); A.sfx.at(pos, "draw", .8, 1.2)
			if st >= wait_for: leg = 1; st = 0; warned = []; A.sfx.at(pos, "swing3", 1.0, 1.1); for q: String in ["cut0", "cut1"]: A.fx.slash(pos, facing if q == "cut0" else -facing, q, 3.0, Fx.PINK, .22, 1.0)
			if leg == 1 and _kit().distance_to(pos) < 2.95 and A.kit.pos.y < 1.2 and A.kit.can_be_hit(): A.kit.hurt(pos)
		1: facing = facing.rotated(Vector3.UP, _dt * 22 * (1 - clampf(st / .28, 0, 1))); if st > .40: _over(.5)

# --- coming and going

func _get_up(_dt: float) -> void:
	if leg == 0 and st > .18: leg = 1; _blow_back(8); A.fx.ring(pos, 4.0, Fx.WHITE, .3); A.fx.ghost(rig, Color(.55, .95, .85), .3); A.sfx.at(pos, "draw", .8, 1.3)
	if st > .38: watch = facing; _over(.45)
func _burst(_dt: float) -> void:
	if leg == 0: leg = 1; A.sfx.at(pos, "kasa", .8, 1.0); A.sfx.at(pos, "draw", 1.0, .6)
	if leg == 1 and st > .5: leg = 2; _blow_back(13); A.fx.ring(pos, 9, Body.JADE.lightened(.4), .5); A.fx.ring(pos, 5, Fx.WHITE, .35); A.fx.chips(center(), 34, Body.JADE.lightened(.2), 12, Vector3.ZERO, .16); A.punch = 1.2; A.kick(Vector3(.2, 0, .3)); A.rumble(.8, .3); A.shots.theirs.clear(); A.sfx.at(pos, "swing3", 1.0, .6)
	if st > 1.05: order = 0; _over(.3)
## He sinks down out of the wind like a leaf, and lifts his head.
func _arrive(dt: float) -> void:
	if idle: return
	if leg == 0: leg = 1; A.sfx.at(pos, "fall", .5, 1.5)
	if leg == 1:
		var k := clampf(st / 1.0, 0, 1); pos = home + Vector3(sin(st * 5.0) * 1.8 * (1 - k), 10.0 * (1 - k) * (1 - k * .3), 0); if fmod(st, .08) < dt: A.fx.chips(center() + Vector3(0, 1, 0), 1, Body.JADE.lightened(.3), 3, Vector3.ZERO, .14)
		if k >= 1: leg = 2; pos = home; A.fx.ring(pos, 3.4, Fx.WHITE, .4); A.fx.puff(pos, 9, Color(.80, .74, .66), 5); A.sfx.at(pos, "land", .7, 1.0); A.kit.safe = maxf(A.kit.safe, .4)
	_look(_kit(), dt, 6.0)
	if leg == 2 and st > 1.45: leg = 3; A.sfx.at(pos, "draw", 1.1, .8); A.fx.star(rig.blade_mid(), 2.2, Fx.WHITE, .2)
	if st > 2.0: cool = .45; watch = facing; _begin_("walk")

func show_body(dt: float) -> void:
	if not _show(dt): return
	if hidden: visible = false; return
	var how := "guard"; var quick_ := 14.0
	match act:
		"arrive": how = "rest" if leg < 3 else "guard"
		"draw": how = "sheath" if leg <= 1 else ("cut" if left % 2 == 0 else "cut2") if st < .22 else "sheath"; quick_ = 20.0
		"crescents": how = ("cut2" if int(tick) % 2 else "cut") if leg == 1 else ("cut" if int(tick) % 2 else "cut2"); quick_ = 9.0 if leg == 1 else 30.0
		"fall": how = "high"; quick_ = 30.0
		"swipe": how = "cut2" if leg == 0 else "cut"; quick_ = 18.0
		"kneel": how = "down" if st < .30 else "kneel"
		"broken", "fallen", "dying": how = "broken" if act != "fallen" else "kneel"; quick_ = 24.0
		"burst": how = "high" if leg < 2 else "guard"
	rig.stance = how; rig.quick = quick_; rig.glint = 1.0 if ripe_now() else 0.0; rig.hot = move_toward(rig.hot, 1.0 if act == "draw" and leg == 1 or act == "crescents" and leg == 1 or act == "swipe" and leg == 0 or act == "fall" else 0.0, dt * 5.0); rig.gust = 9.0 if act == "burst" or act == "draw" and leg == 2 else 3.0 if angry else 0.0
	rig.pose(dt, _shown); _mood(clampf(st / maxf(wait_for, .1), 0, 1) if act in ["draw", "crescents"] and leg == 1 or act == "swipe" and leg == 0 else 0.0)
	if angry and act == "walk" and dt > 0 and fmod(now, .16) < dt: A.fx.ghost(rig, Color(.45, .85, .75), .18)
