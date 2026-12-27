extends "res://foe.gd"
## Tempest, the Skybreaker: the first boss, at the end of level 3. A dragon made of machine parts.
## Its armour lets almost nothing through. After each big attack the core in its chest opens and blazes gold: that is when to hit it. From both sides at once, and it falls over.
##   Claw slam: a ring runs across the floor. Dash as it comes, and you leap over it. The claw is stuck for a moment, and soft.
##   Storm cannons: they take turns sweeping, with a gap in the stream. The second one turns to follow Echo.
##   Pounce: it jumps, a circle follows you, and it lands there.
##   Tail: only if you stand behind it.
## Below half health its armour bursts into six crystals that go round it, with lightning between them and two gaps. A crystal can be smashed: its pieces fly into the beast.

const Part := preload("res://foe_part.gd"); const Body := preload("res://tempest_body.gd"); const HP := 12000.0; const GOLD_ := Color(1.0, .70, .20)
const ICY := Color(.62, .88, 1.0); const LINKS := [[0, 1], [1, 2], [3, 4], [4, 5]]                       # which crystals have lightning between them. The other two pairs are the gaps
const BOTH := 5            # this many hits on the open core from both sides at once, and it falls over
const BUSY := ["slam", "cannons", "pounce", "tail"]
var act := "arrive"; var leg := 0; var now := 0.0; var cool := 1.0; var order := 0; var angry := false; var behind := 0.0; var seat := Vector3.ZERO; var block: Array = []
var core: Node3D; var hips: Node3D; var claws: Array = []; var stones: Array = []; var links: Array = []; var wide := 5.8; var spin := 0.0; var quiet := 0.0; var lost := 0.0
var waves: Array = []                       # rings on the floor: [middle, how far out, speed, has it hit you, the picture of it]
var open_t := 0.0; var both := 0; var both_t := -9.0; var took := 0.0; var beaten := false                # this opening: how long still, how often hit from both sides, how much it took
var claw := 0; var goal := Vector3.ZERO; var from_ := Vector3.ZERO; var many := 1; var held: Array = [null, null]; var stuck: Array = [0.0, 0.0]; var gap := 0.0; var tick := 0.0; var gun := 0; var last_way := Vector3.BACK; var leap_ := Vector3.ZERO; var land_ := Vector3.ZERO
var darts: Array = []; var bitsof: Array = []; var blow := {}; var shown := 0.0; var bar := 0.0; var glint := 0.0; var over := ""; var rise := 0.0; var shake := 0.0

func setup(arena, kind_: String, at: Vector3, _guard := 0.0) -> void:
	A = arena; kind = kind_; guard = 1.0; pos = at; home = at; seat = at; r = 2.2; mid = 2.3; give = 0.0; dry = true; full = HP * T.v.foe_hp * (1.0 + .10 * maxi(0, A.run_.hard() - 2)); hp = full; facing = Vector3.BACK; state = MOVE
	rig = Body.new(); add_child(rig); rig.build(kind); rig.on_step = _foot; position = pos; rig.face(facing); rig.plant(); visible = false
	for i in 2: claws.append(_piece("claw", i, .95, .7))
	core = _piece("core", 0, 1.0, 1.5); hips = _piece("hips", 0, 1.5, 1.7)
	for i in 6: var c := _piece("crystal", i, .72, 1.4); c.full = 150.0 * T.v.foe_hp; c.hp = c.full; _crystal(c); stones.append(c)
	for i in LINKS.size(): links.append(_flat(15, false))
	place = A.lobe(at); A.boss = self; block = [pos, -9.0, true]; A.blocks.append(block)

func _piece(what: String, n: int, r_: float, mid_: float) -> Node3D: var p := Part.new(); A.add_child(p); p.setup_part(A, self, what, n, r_, mid_); A.foes.append(p); return p
func _crystal(c: Node3D) -> void:
	var m: ShaderMaterial = c.rig.mat(ICY, .32); c.rig.add(c.rig, Rig.lathe([[0, -.95], [.40, -.25], [.36, .35], [0, 1.15]], 5, true), m); c.rig.add(c.rig, Rig.lathe([[0, -.5], [.20, -.1], [.17, .2], [0, .62]], 5, true), c.rig.mat(Color(.86, .97, 1.0), .55), Vector3(.36, -.28, .12), Vector3(0, 30, -24)); c.rig.add(c.rig, Rig.lathe([[0, -.4], [.16, -.1], [.14, .15], [0, .5]], 5, true), m, Vector3(-.34, .10, -.10), Vector3(0, 70, 22)); c.visible = false
## A flat picture of its own: a ring on the floor, or lightning.
func _flat(mode: int, floor_: bool) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = A.fx._flat if floor_ else A.fx._quad; var m := ShaderMaterial.new(); m.shader = Fx.SH; m.set_shader_parameter("mode", mode); m.set_shader_parameter("tint", Fx.PINK); m.set_shader_parameter("seed", randf() * 50); m.set_shader_parameter("grain", A.fx.grain); m.render_priority = 2
	n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.top_level = true; n.visible = false; add_child(n); return n

func waiting() -> bool: return gone or act == "arrive" and st < .8 or act == "dying" or pos.y > 1.5
func waiting_no_more() -> void: pass
func attacking() -> bool: return act in BUSY
func light() -> bool: return false
func up() -> bool: return false
func right() -> Vector3: return facing.cross(Vector3.UP)
func rest_of(i: int) -> Vector3: return pos * Vector3(1, 0, 1) + facing * 2.65 + right() * 3.30 * (-1.0 if i == 0 else 1.0)
func hot_core() -> bool: return open_t > 0 or act == "fallen"
func stirred() -> bool: return hp < full * .78
func alive_stones() -> Array: return stones.filter(func(c: Node3D) -> bool: return c.on)

# --- being hit

## How much of a blow gets through, and where.
func _soft(p: Node3D) -> float:
	if act == "fallen": return 2.0 if p == core else 1.0
	if p == core: return 1.6
	if p.part == "claw" and stuck[p.n] > 0: return 1.0
	return .45 if angry else .20
func hurt(dmg: float, how: String, from: Vector3, who: String) -> bool: return struck(self, dmg, how, from, who)
var part := "body"; var n := 0; var place: Array = []

func struck(p: Node3D, dmg: float, how: String, from: Vector3, who: String) -> bool:
	if waiting(): return false
	if p.part == "crystal": return _chip(p, dmg, how, from, who)
	var k := _soft(p); var to_it: Vector3 = from - p.pos; to_it.y = 0; var away: Vector3 = (-to_it).normalized() if to_it.length() > .01 else -facing; var blade := how in ["cut", "slash", "mark"]
	if who == "kit" or who == "echo": dmg *= A.deck.harder(how)
	if not how in ["twincut", "nova", "after"] and p._cross(who, to_it):
		dmg *= T.v.cross_dmg
		if p == core and now - both_t > .16 and open_t > 0: both_t = now; both += 1; A.fx.burst(rig.core_at(), 10, Fx.GOLD, 15, facing, .07); A.sfx.play("mark", .7, .8 + both * .12, 0.0, .02); if both >= BOTH: beaten = true
	dmg *= k
	if not how in ["shot", "loaded", "thread"]:   # one swing or one blast can reach several pieces of it: only the best of them counts
		var key := how + who; var was: Array = blow.get(key, [-9.0, 0.0]); if A.real - float(was[0]) < .07: var more := maxf(0, dmg - float(was[1])); blow[key] = [was[0], maxf(dmg, was[1])]; dmg = more
		else: blow[key] = [A.real, dmg]
	A.count(how, who, minf(dmg, maxf(hp, 0))); hp -= dmg; if p == core and open_t > 0: took += dmg
	if hp <= 0: hp = 0; _die_now(); return true
	if took > full * .11 and act != "fallen": beaten = true
	if how == "thread" or how == "after": return true
	var at: Vector3 = p.center() if p != core else rig.core_at()
	if k < .5 and not blade and how != "slam" and how != "nova" and how != "twin":   # off the armour
		if ping <= 0: ping = .07; A.sfx.play("clang", .38, 1.25, .10, .05); A.fx.burst(at - away * (p.r * .8), 3, Color(.75, .85, .95), 11, -away, .045); A.fx.star(at - away * p.r, .55, Fx.WHITE, .06)
		return false
	rig.flash((.16 if how == "shot" else .30) if k >= 1 else .10, Color(1.0, .93, .72) if p == core else Color(.75, .93, 1.0)); rig.jolt(away, 1.2 if how == "shot" else 4.0); A.landed()
	if p == core: A.fx.burst(at, 4 if how == "shot" else 12, Fx.GOLD, 14, -away, .06); A.sfx.play("daze" if how != "shot" else "tick", .5, 1.5, .1, .05)
	elif k < .5: A.sfx.play("clang", .7, .8, .08, .05); A.fx.burst(at - away * p.r * .7, 6, Fx.GOLD, 12, -away, .05)
	return true

## A crystal takes whatever you give it. Broken, its pieces fly into the beast.
func _chip(c: Node3D, dmg: float, how: String, from: Vector3, who: String) -> bool:
	if who == "kit" or who == "echo": dmg *= A.deck.harder(how)
	var away: Vector3 = c.pos - from; away.y = 0; away = away.normalized() if away.length() > .01 else facing; c.hp -= dmg; A.count(how, who, dmg); c.rig.flash(.4); c.rig.squash(.4); A.fx.chips(c.center(), 2 if how == "shot" else 6, ICY, 6, away, .13); if how != "after": A.landed()
	if ping <= 0: ping = .05; A.sfx.play("mark", .8, .7, .1, .03)
	if c.hp <= 0: _smash(c, away)
	return true
func _smash(c: Node3D, away: Vector3, fly := true) -> void:
	c.on = false; c.visible = false; lost = 0; var at: Vector3 = c.center(); A.fx.chips(at, 26, ICY, 10, away, .30); A.fx.burst(at, 26, ICY, 18, Vector3.ZERO, .08); A.fx.star(at, 2.4, Fx.WHITE, .14); A.fx.ring(c.pos, 2.6, ICY, .3); A.fx.light(c.pos, ICY, 5, .2); A.sfx.play("crack", 1.0, 1.2); A.sfx.play("pop", .8, 1.2)
	if not fly: return
	A.freeze(.07, true); A.punch = maxf(A.punch, 1.0); A.kick(away * .3); A.score(2)
	for i in 5: var s: MeshInstance3D = c.rig.add(self, Rig.lathe([[0, -.5], [.17, 0], [0, .6]], 4, true), c.rig.mat(ICY, .32)); c.rig.parts.pop_back(); s.top_level = true; var a := TAU * i / 5; darts.append([s, at + Vector3(0, .2, 0), at + Vector3(cos(a) * 1.7, 1.6 + randf(), sin(a) * 1.7), -.12 - i * .045])
	if alive_stones().is_empty(): beaten = true

func daze(_t: float) -> void: pass
func crack() -> void: pass
func stun(_t: float) -> void: pass
func push(_v: Vector3) -> void: pass
func fling(_v: Vector3) -> void: pass
func launch(_v: float) -> bool: return false
func hang(_t: float) -> void: pass
func lift() -> void: pass
func spike(_land: Vector3, _dmg := 80.0) -> void: pass
func grip(t: float, who := "kit", _l := 0) -> void: gripped = maxf(gripped, t); gripped_by = who

# --- its mind

func _begin_(what: String) -> void: act = what; st = 0; leg = 0; tick = 0
func step(dt: float) -> void:
	st += dt; now += dt; ping -= dt; mark_t -= dt; quiet = maxf(0, quiet - dt); lost += dt; shake = maxf(0, shake - dt); tangled = maxf(0, tangled - dt); if mark_t <= 0: marks = 0
	if gripped > 0:
		gripped -= dt; grip_t -= dt
		if grip_t <= 0: grip_t = .2; struck(core if core.on else self, T.v.nova_hurt * .2, "after", pos + facing * 5, gripped_by)
	open_t = maxf(0, open_t - dt); for i in 2: stuck[i] = maxf(0, stuck[i] - dt); if stuck[i] <= 0 and act != "slam" and act != "dying": held[i] = null
	_run_waves(dt); _circle(dt); _fly(dt); _shown = Vector3.ZERO
	match act:
		"arrive": _arrive(dt)
		"walk": _walk(dt)
		"slam": _slam(dt)
		"cannons": _cannons(dt)
		"pounce": _pounce(dt)
		"tail": _tail(dt)
		"open": _spent(dt)
		"fallen": if st > 3.8: _begin_("rise")
		"rise": _get_up(dt)
		"burst": _burst(dt)
		"gather": _gather(dt)
		"dying": _dying(dt)
	if beaten and act in ["open", "walk", "slam", "cannons", "tail", "gather"]: _fall_over()
	if not angry and hp < full * .5 and act in ["walk", "open"]: angry = true; _shut(); _begin_("burst"); A.sfx.play("warn", 1.0, .5)
	_place()

## Where its pieces are.
func _place() -> void:
	var there := not waiting() and pos.y < 1.0; block[0] = Vector3(pos.x, 0, pos.z); block[1] = 1.85 if there else -9.0
	core.on = there and hot_core(); core.pos = Vector3(pos.x, 0, pos.z) + facing * 2.45; hips.on = there; hips.pos = Vector3(pos.x, 0, pos.z) - facing * 2.3
	for i in 2: claws[i].on = there and (held[i] == null or held[i].y < .5); claws[i].pos = rest_of(i) if held[i] == null else Vector3(held[i].x, 0, held[i].z)

func _kit() -> Vector3: return Vector3(A.kit.pos.x, 0, A.kit.pos.z)
## It never turns its back on the camera: stand behind it, and you get the tail instead.
func _look(to: Vector3, dt: float, rate := 1.5) -> void:
	var d := to - pos; var a := clampf(atan2(d.x, d.z), -1.15, 1.15); var was := atan2(facing.x, facing.z); var next := rotate_toward(was, a, rate * dt); facing = Vector3(sin(next), 0, cos(next))
func _inside(p: Vector3, room: float) -> Vector3:   # a spot with all of it on the island
	var d := Vector2(p.x - A.home.x, p.z - A.home.z); var size := Vector2(11, 10) if place.is_empty() else Vector2(place[1], place[2])
	var q := d / (size - Vector2(room, room)); if q.length() > 1: d /= q.length()
	return Vector3(A.home.x + d.x, 0, A.home.z + d.y)

func _walk(dt: float) -> void:
	var k := _kit(); var d := k - seat; var to := _inside(seat + Vector3(clampf(d.x * .45, -3.5, 3.5), 0, clampf((d.z - 7.0) * .5, -1.0, 2.6)), 4.6); var v := (to - pos) * Vector3(1, 0, 1); v = v.limit_length(1.0) * (2.0 if not angry else 2.7) * T.v.foe_speed; if v.length() > .25: pos += v * dt; _shown = v
	_look(k, dt); cool -= dt; var o := k - pos; behind = behind + dt if o.normalized().dot(facing) < -.1 and o.length() < 7.0 else 0.0
	if not A.may_attack(self): return
	if behind > .45 and cool < .8: behind = 0; _begin_("tail"); return
	if cool <= 0:
		if angry and alive_stones().size() <= 2 and lost > 9.0: _begin_("gather"); A.sfx.play("charge", .9, .8); return
		var list: Array = ["slam", "cannons"] if not stirred() else ["pounce", "cannons", "slam"]; if angry: list = ["cannons", "slam", "cannons", "pounce"]
		if has_meta("only"): list = [get_meta("only")]   # for checks and the showreel
		many = 1 if not stirred() else 2 if not angry else 3; _begin_(list[order % list.size()]); order += 1

func _over(t: float) -> void: cool = t * (1.0 if not angry else .7); _begin_("walk")
## The core comes open and stays open for a while.
func _open_up(t: float) -> void: open_t = t; both = 0; took = 0; beaten = false; A.shots.clear_near(core.pos, 8.0); A.sfx.play("wave", .7, 1.5); A.fx.ring(Vector3(core.pos.x, 0, core.pos.z), 2.6, Fx.GOLD, .4); A.fx.light(core.pos + facing, Fx.GOLD, 5, .4, 9); _say("open", "Its core is open", "Hit it. From both sides at once, and it falls over")
func _shut() -> void: open_t = 0; stuck = [0.0, 0.0]; held = [null, null]
func _say(id: String, what: String, how: String) -> void: if A.mode in ["fight", "practice"] and not A.met.has("tempest_" + id) and A.hud.quiet(): A.met["tempest_" + id] = true; A.hud.say(what, how)

# --- slam

func _slam(dt: float) -> void:
	var k := _kit(); var lead := k + Vector3(A.kit.vel.x, 0, A.kit.vel.z) * .10
	match leg:
		0:   # which claw, and up it goes
			var side := (k - pos).dot(right()); claw = 1 if side > 0 else 0; if many > 1 and held[claw] != null: claw = 1 - claw
			if tick > 0: claw = 1 - claw
			from_ = rest_of(claw); held[claw] = from_; goal = _reach(lead); wait_for = (1.0 if tick <= 0 else .62) * T.v.warn; warned = A.fx.warn_circle(goal, 2.4, wait_for + .11); A.sfx.play("warn", .9, .6); leg = 1; st = 0
		1:
			_look(k, dt, .9); if st < wait_for * .6: goal = goal.lerp(_reach(lead), 1 - exp(-dt * 9)); if warned.size() and is_instance_valid(warned[0]): warned[0].position = Vector3(goal.x, .05, goal.z)
			var u := smoothstep(0, .75, st / wait_for); held[claw] = from_.lerp(goal, u * .5) + Vector3(0, u * 3.9 + sin(st * 40) * .05 * u, 0)
			if st >= wait_for: leg = 2; st = 0; from_ = held[claw]; warned = []; A.sfx.play("dash", .8, .5); var o := (goal - pos) * Vector3(1, 0, 1); leap_ = pos; land_ = pos + o.normalized() * maxf(0, o.length() - 4.5)
		2:
			var u := clampf(st / .11, 0, 1); held[claw] = from_.lerp(goal, u * u); pos = leap_.lerp(land_, u)   # the whole beast throws itself after it
			if u >= 1: held[claw] = goal; _thump(goal, 2.4, 1.0); many -= 1; leg = 3; st = 0; tick += 1; if many <= 0: stuck[claw] = 2.5; _open_up(2.5); _say("leap", "Dash as the ring comes", "You leap right over it")
		3:
			if many > 0: if st > .30: held[claw] = null; leg = 0; st = 0
			if many <= 0:   # stuck in the floor: it pulls and pulls
				_look(k, dt, .25); if stuck[claw] <= 0 or not hot_core(): held[claw] = null; A.fx.puff(goal, 9); A.fx.chips(goal, 8, Color(.42, .34, .50), 6); _over(1.0)
func _reach(p: Vector3) -> Vector3:   # as far as a claw can go
	var d := p - pos; d.y = 0; var a := clampf(facing.signed_angle_to(d.normalized(), Vector3.UP), -1.0, 1.0) if d.length() > .1 else 0.0; return A.back_on(pos * Vector3(1, 0, 1) + facing.rotated(Vector3.UP, a) * clampf(d.length(), 3.6, 7.6), .6)

## Something very heavy hits the floor.
func _thump(p: Vector3, size: float, loud: float, ring := true) -> void:
	A.fx.cracks(p, size * 1.35, Fx.PINK, 2.4); A.fx.ring(p, size * 1.5, Fx.WHITE, .30); A.fx.puff(p, int(16 * loud), Color(.80, .72, .92), 7); A.fx.chips(p, int(22 * loud), Color(.45, .36, .55), 9, Vector3.ZERO, .30); A.fx.burst(p + Vector3(0, .1, 0), int(26 * loud), Fx.PINK, 17, Vector3.ZERO, .08, 7); A.fx.light(p, Fx.PINK, 6, .25, 10)
	A.sfx.play("meteor", .95 * loud, .85); A.sfx.play("slam", .8, .7); A.kick(Vector3(0, 0, .55 * loud)); A.freeze(.05, true); A.rumble(1, .25); A.punch = maxf(A.punch, .9 * loud); rig.jolt(Vector3.BACK, 5)
	if _kit().distance_to(p) < size + .15 and A.kit.pos.y < .7: A.kit.hurt(p)
	if ring and waves.size() < 6: var m := _flat(14, true); waves.append([p, size * .75, 9.0 if not angry else 10.0, false, m]); m.visible = true; if place.size(): var q: Array = place; m.material_override.set_shader_parameter("isle", Vector4(q[0].x, q[0].y, q[1], q[2])); m.material_override.set_shader_parameter("turn", q[3] * .3)

func _run_waves(dt: float) -> void:
	for i in range(waves.size() - 1, -1, -1):
		var w: Array = waves[i]; w[1] += w[2] * dt; var d: float = _kit().distance_to(w[0]) - w[1]
		if not w[3] and absf(d) < .42 and A.kit.pos.y < .5 and A.kit.state != A.kit.LEAP and A.kit.can_be_hit() and A.ground(_kit()) >= 0: w[3] = true; A.kit.hurt(w[0])
		if w[1] > 27 or act == "dying": w[4].queue_free(); waves.remove_at(i)
## Is one about to reach you? Then a dash is a leap.
func wave_near(p: Vector3) -> bool:
	for w: Array in waves: var d := Vector2(p.x - w[0].x, p.z - w[0].z).length() - float(w[1]); if d > -.7 and d < 4.6: return true
	return false

# --- cannons

func _mouth(i: int, d: Vector3) -> Vector3: return Vector3(pos.x, 0, pos.z) + right() * 2.12 * (-1.0 if i == 0 else 1.0) - facing * .3 + d * 1.9 + Vector3(0, 4.8, 0)
## One quick and one slow, so a sweep leaves two curves, one inside the other.
func _fire(i: int, d: Vector3, speeds: Array) -> void:
	for v: float in speeds: A.shots.rain(_mouth(i, d), d, v, self)
	rig.recoil[i] = 1.0; A.sfx.play("foe", .55, .62 + .1 * i, .06, .05); A.fx.star(_mouth(i, d), 1.0, Fx.PINK, .07)
func _cannons(dt: float) -> void:
	var long_ := 1.75 if not angry else 1.9; var k := _kit(); var to := (k - pos).normalized()
	match leg:
		0:
			if tick == 0: tick = 1; A.sfx.play("charge", .8, 1.1); A.sfx.play("warn", .9, .8); gap = randf_range(-26, 26); gun = 0 if (k - pos).dot(right()) > 0 else 1; last_way = facing
			_look(k, dt, 1.2); wait_for = .95 * T.v.warn; var h := clampf(st / wait_for, 0, 1); for i in 2: rig.hot[i] = h if i == gun or angry else h * .35; rig.aims[i] = _sweep(i, 0)
			if st > wait_for: leg = 1; st = 0; tick = 0; _say("echo", "One cannon follows Echo", "Dash past, and its fire goes with your twin")
		1, 2:   # leg 1: the first one sweeps. leg 2: the other one. Enraged, both at once, crossing
			_look(k, dt, .35); tick -= dt; var u := clampf(st / long_, 0, 1)
			for i in 2:
				var mine: bool = angry or (i == gun) == (leg == 1); rig.hot[i] = move_toward(rig.hot[i], 1.0 if mine else .35, dt * 5); if not mine: continue
				var d := _sweep(i, u); var at_echo: bool = i != gun and A.echo.on
				if at_echo: var e: Vector3 = A.echo.pos - pos; e.y = 0; d = last_way.slerp(e.normalized(), 1 - exp(-dt * 10)) if last_way.dot(e.normalized()) > -.95 else e.normalized(); d = d.normalized()
				if i != gun: last_way = d
				rig.aims[i] = d
				if tick <= 0 and (at_echo or absf(_deg(u) - gap * (1 if i == gun else -1)) > 9.5): _fire(i, d, [1.30, .82] if not at_echo else [1.15])
			if tick <= 0: tick = .075 if not angry else .11
			if st > long_: leg += 1 if not angry else 2; st = 0; tick = 0; gap = randf_range(-26, 26); last_way = rig.aims[1 - gun]
		_:
			for i in 2: rig.hot[i] = move_toward(rig.hot[i], 0, dt * 4)
			if st > .25: for i in 2: rig.aims[i] = null; rig.hot[i] = 0.0; A.fx.puff(_mouth(i, facing), 5, Color(.75, .70, .85), 2)
			if st > .25: _open_up(2.7 if not angry else 2.2); _begin_("open")
func _deg(u: float) -> float: return lerpf(-68, 68, u)
## From the outside in and across. The two go opposite ways.
func _sweep(i: int, u: float) -> Vector3: return facing.rotated(Vector3.UP, deg_to_rad(_deg(u) * (-1.0 if i == 0 else 1.0)))

## Out of breath, and wide open.
func _spent(_dt: float) -> void: if open_t <= 0: _over(.9)

# --- pounce

func _pounce(dt: float) -> void:
	var k := _kit()
	match leg:
		0:
			_look(k, dt, 1.6); if tick == 0: tick = 1; A.sfx.play("warn", 1.0, .5)
			if st > .62 * T.v.warn: leg = 1; st = 0; A.sfx.play("leap", 1.0, .5); A.fx.puff(pos, 20, Color(.80, .72, .92), 9); A.fx.ring(pos, 5.0, Fx.WHITE, .4); A.kick(Vector3(0, 0, .4)); goal = _inside(k, 4.0); warned = A.fx.warn_circle(goal, 4.4, .42 + 1.0 * T.v.warn + .16)
		1: pos.y = 24.0 * pow(st / .42, 1.6); if st >= .42: leg = 2; st = 0
		2:
			if st < .62 * T.v.warn: goal = goal.lerp(_inside(k, 4.0), 1 - exp(-dt * 7)); if warned.size() and is_instance_valid(warned[0]): warned[0].position = Vector3(goal.x, .05, goal.z)
			pos = Vector3(goal.x, 24, goal.z); if st >= 1.0 * T.v.warn: leg = 3; st = 0; warned = []; A.sfx.play("fall", 1.0, .7)
		3:
			pos.y = 24.0 * (1 - pow(clampf(st / .16, 0, 1), .8)); if st < .16: return
			pos.y = 0; rig.plant(); rig.squash(.8); _thump(goal, 4.4, 1.5); A.impact(pos + Vector3(0, 1, 0), Color(.60, .12, .50)); A.roll = .03; held = [rest_of(0), rest_of(1)]; stuck = [2.4, 2.4]; _open_up(2.4); _begin_("open")

# --- tail

func _tail(dt: float) -> void:
	match leg:
		0: goal = pos - facing * 3.9; wait_for = .85 * T.v.warn; warned = A.fx.warn_circle(goal, 4.1, wait_for + .1); A.sfx.play("warn", .9, .9); leg = 1; st = 0
		1: rig.whip = -1.6 * smoothstep(0, .8, st / wait_for); if st >= wait_for: leg = 2; st = 0; warned = []; A.sfx.play("swing3", 1.0, .5); A.sfx.play("dash", .8, .6)
		2:
			rig.whip = lerpf(-1.6, 1.9, clampf(st / .16, 0, 1))
			if st >= .10 and tick == 0:
				tick = 1; A.fx.puff(goal, 16, Color(.80, .72, .92), 9); A.fx.chips(goal, 10, Color(.45, .36, .55), 8); A.kick(right() * .3); A.sfx.play("slam", .7, 1.2)
				if _kit().distance_to(goal) < 4.1 and A.kit.pos.y < 1.2: A.kit.hurt(pos)
			if st > .5: rig.whip = 0; _over(.7)

# --- falling over, getting up, losing its armour

func _fall_over() -> void:
	beaten = false; both = 0; took = 0; _shut(); for i in 2: rig.aims[i] = null; rig.hot[i] = 0.0
	A.fx.drop(warned); warned = []; rig.whip = 0; _begin_("fallen"); quiet = 5.2; A.shots.theirs.clear(); A.sfx.play("crack", 1.1, .6); A.sfx.play("finish", .9, .8); A.slow_t = .30; A.punch = 1.8; A.kick(Vector3(.2, 0, .4)); A.rumble(1, .4); A.impact(rig.core_at(), Fx.GOLD); A.fx.ring(pos, 7.0, Fx.GOLD, .5); A.fx.burst(rig.core_at(), 40, Fx.GOLD, 20, facing, .09); A.fx.puff(pos, 24, Color(.80, .72, .92), 9); A.score(4); A.did("topple", pos); if A.mode != "test": A.hud.say("It is down", "All of it is soft now" if not A.met.has("tempest_down") else ""); A.met["tempest_down"] = true
func _get_up(_dt: float) -> void:
	if leg == 0: leg = 1; A.sfx.play("roar", .7, 1.25)
	if leg == 1 and st > .5: leg = 2; _blow_back(9); A.fx.ring(pos, 7.0, Fx.WHITE, .4)
	if st > .9: _over(.5)
## Air, and only air: it clears a space round itself.
func _blow_back(k: float) -> void:
	var d := _kit() - pos; d.y = 0; if d.length() < 8.0 and A.kit.state == A.kit.FREE: A.kit.vel = d.normalized() * k; A.kit.slid = .22

func _burst(_dt: float) -> void:
	if leg == 0 and st > .30: leg = 1; A.sfx.play("roar", 1.1)
	if leg <= 1: shake = .1
	if leg == 1 and st > 1.0:
		leg = 2; rig.bare(true); _throw_plates(); _blow_back(14); _raise_stones(); A.slow_t = .30; A.impact(center(), ICY); A.punch = 2.0; A.kick(Vector3(.3, 0, .5)); A.rumble(1, .5); A.roll = .04; A.shots.theirs.clear(); A.sfx.play("nova", 1.0, .9); A.sfx.play("crack", 1.2, .7)
		A.fx.ring(pos, 10, ICY, .5); A.fx.ring(pos, 6, Fx.WHITE, .35); A.fx.chips(center(), 40, Body.TEAL, 15, Vector3.ZERO, .40); A.fx.chips(center(), 24, Body.CORAL, 14, Vector3.ZERO, .34); A.fx.burst(center(), 50, ICY, 24, Vector3.ZERO, .10, 9); A.fx.light(pos, ICY, 9, .5, 16)
	if st > 2.3: _say("stones", "Dash through the gaps", "Or smash a crystal: the pieces hit the beast"); order = 0; _over(.5)
func _gather(_dt: float) -> void:
	if leg == 0: leg = 1; _open_up(1.6)
	if leg == 1 and st > 1.4: leg = 2; _raise_stones(); A.sfx.play("roar", .8, 1.2); A.fx.ring(pos, 9, ICY, .5); A.punch = 1.0
	if st > 2.0: _over(.6)
func _raise_stones() -> void: wide = 1.5; quiet = 1.6; lost = 0; for c: Node3D in stones: c.on = true; c.hp = c.full; c.visible = true; c.age = 0
func _throw_plates() -> void:
	for h: Node3D in rig.plates:
		for m: Node in h.get_children():
			if not m is MeshInstance3D or bitsof.size() > 60: continue
			var p := MeshInstance3D.new(); p.mesh = m.mesh; p.material_override = m.material_override; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.top_level = true; add_child(p); var t := (m as Node3D).global_transform; p.global_transform = t; var out: Vector3 = t * (m.mesh.get_aabb().get_center()) - center(); out.y = absf(out.y) * .4; bitsof.append([p, out.normalized() * randf_range(9, 17) + Vector3(0, randf_range(5, 11), 0), Vector3(randf() - .5, randf() - .5, randf() - .5).normalized(), 0.0, m.mesh.get_aabb().get_center()])

## The crystals go round, nearer and further, and the lightning goes with them.
func _circle(dt: float) -> void:
	if not angry: return
	wide = lerpf(wide, 6.0 + sin(now * .7) * .75, 1 - exp(-dt * 2.6)); spin += dt * (.42 if act != "fallen" else .10) * T.v.foe_speed
	for c: Node3D in stones: var a: float = spin + TAU * c.n / 6; c.pos = Vector3(pos.x, 0, pos.z) + Vector3(cos(a), 0, sin(a)) * wide; if c.on and (pos.y > 1.5): c.pos.y = 0
	if quiet > 0 or act == "dying" or pos.y > 1.5: return
	for l: Array in LINKS:
		var a: Node3D = stones[l[0]]; var b: Node3D = stones[l[1]]; if not a.on or not b.on: continue
		if A.off_line(A.kit.pos, a.pos, b.pos) < .40 and A.kit.pos.y < 1.3 and A.kit.can_be_hit(): A.kit.hurt(a.pos.lerp(b.pos, .5)); A.fx.burst(A.kit.pos + Vector3(0, .8, 0), 14, Fx.PINK, 14)
func _fly(dt: float) -> void:
	for i in range(darts.size() - 1, -1, -1):   # pieces of a crystal, on their way into the beast
		var q: Array = darts[i]; q[3] += dt / .34; var k: float = clampf(q[3], 0, 1); var to: Vector3 = rig.core_at(); var p: Vector3 = (q[1] as Vector3).lerp(q[2], minf(1, k * 3)).lerp(to, k * k); var d: Vector3 = to - p; q[0].global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) if d.length() > .1 else Basis(), p)
		if k >= 1: q[0].queue_free(); darts.remove_at(i); A.fx.star(to, 1.5, ICY, .10); A.fx.chips(to, 4, ICY, 7, facing, .16); A.fx.burst(to, 6, ICY, 14, facing); rig.flash(.3); rig.jolt(-facing, 3); A.sfx.play("cut", .6, 1.3, .1, .03); if act != "dying": hp = maxf(1, hp - full * .008)
	for i in range(bitsof.size() - 1, -1, -1):
		var q: Array = bitsof[i]; q[3] += dt; q[1] += Vector3(0, -26 * dt, 0); var t: Transform3D = q[0].global_transform; var c: Vector3 = t * (q[4] as Vector3); var b := Basis(q[2], dt * 7) * t.basis; if q[3] > .7: b = b.scaled(Vector3.ONE * maxf(.05, 1 - dt * 7))
		c += (q[1] as Vector3) * dt; q[0].global_transform = Transform3D(b, c - b * (q[4] as Vector3)); if q[3] > 1.3: q[0].queue_free(); bitsof.remove_at(i)

# --- coming and going

## It falls out of the sky, and lets you know it is there. Nothing it does here hurts.
func _arrive(dt: float) -> void:
	if idle: return
	if leg == 0: leg = 1; pos = seat + Vector3(0, 30, 0); A.sfx.play("fall", 1.0, .5)
	if leg == 1:
		pos.y = 30.0 * (1 - pow(clampf((st - .35) / .40, 0, 1), 1.4)); var d := _kit() - seat; if st > .5 and d.length() < 5.0 and A.kit.state == A.kit.FREE: A.kit.vel = d.normalized() * 10 if d.length() > .1 else Vector3.BACK * 10; A.kit.slid = .1
		if st > .75: leg = 2; pos.y = 0; rig.plant(); rig.squash(.9); if not idle: A.kit.safe = maxf(A.kit.safe, .4); _thump(seat, 4.6, 1.6, false); A.impact(seat + Vector3(0, 1, 0), Color(.60, .12, .50))
	_look(_kit(), dt, 1.0)
	if leg == 2 and st > 1.35: leg = 3; A.sfx.play("roar", 1.2); A.rumble(.8, .9)
	if leg == 3: A.lines = maxf(A.lines, .5); A.line_at = pos + Vector3(0, 3.2, 0); if fmod(st, .14) < dt: A.kick(Vector3(randf() - .5, 0, randf() - .5) * .22)
	if st > 2.9: cool = .5; _begin_("walk")

func _die_now() -> void:
	if act == "dying": return
	_shut(); A.fx.drop(warned); warned = []; for i in 2: rig.aims[i] = null; rig.hot[i] = 0.0
	_begin_("dying"); A.shots.theirs.clear(); A.slow_t = .5; A.freeze(.1, true); A.sfx.play("roar", 1.1, .8); A.sfx.play("finish", 1.0, .9); A.impact(rig.core_at(), Fx.GOLD); A.kit.safe = maxf(A.kit.safe, 4.0)
	for c: Node3D in stones: if c.on: _smash(c, c.pos - pos, false)
func _dying(_dt: float) -> void:
	shake = .2; if st > leg * .17 and st < 1.9: leg += 1; var p := center() + Vector3(randf_range(-2.6, 2.6), randf_range(-1.4, 2.0), randf_range(-1.6, 2.6)); A.power.boom(p, randf_range(1.0, 1.6), 3.0, .5); A.fx.chips(p, 8, Body.TEAL if not angry else Body.PLUM2, 9, Vector3.ZERO, .26); A.fx.burst(p, 12, Fx.GOLD, 16); A.kick(Vector3(randf() - .5, 0, randf() - .5) * .3); A.sfx.play("pop", .9, .7 + leg * .05, .05, .02)
	if st < 2.0: return
	_finish_()
func _finish_() -> void:
	var at := center(); gone = true; visible = true; rig.show(); A.fx.wreck(rig, -facing, Vector3.ZERO, Fx.GOLD); visible = false; A.impact(at, Fx.GOLD); A.slow_t = .7; A.punch = 2.6; A.roll = .04; A.kick(Vector3(.4, 0, .6)); A.rumble(1, .7); A.sfx.play("nova", 1.2, .8); A.sfx.play("finish", 1.2, .8); A.sfx.play("twin", 1.0, .9); A.fx.light(pos, Fx.GOLD, 12, .7, 20)
	A.fx.cracks(pos, 9, Fx.GOLD, 3.0); for i in 3: A.fx.ring(pos, 7.0 + i * 5, [Fx.WHITE, Fx.GOLD, Fx.CYAN][i], .45 + i * .12)
	A.fx.chips(at, 70, Body.PLUM2, 16, Vector3.ZERO, .42); A.fx.chips(at, 40, ICY, 14, Vector3.ZERO, .34); A.fx.burst(at, 90, Fx.GOLD, 28, Vector3.ZERO, .12, 11); A.power.boom(at, 3.4, 3.0, 1.0); for i in 7: A.fx.later(.06 + i * .06, func() -> void: A.power.boom(at + Vector3(randf_range(-3.4, 3.4), randf_range(-1.4, 2.2), randf_range(-2, 3)), randf_range(1.0, 1.7), 3.0, .6))
	A.fx.pay(Vector3(pos.x, 0, pos.z) + facing, 110); leave(); A.killed(self)
## Its pieces go when it goes.
func leave() -> void:
	gone = true; for p: Node3D in claws + stones + [core, hips]: p.on = false; p.gone = true; p.visible = false
	for w: Array in waves: w[4].queue_free()
	waves.clear(); A.blocks.erase(block); if A.boss == self: A.boss = null
func _foot(_i: int, p: Vector3) -> void: A.fx.puff(p, 3, Color(.78, .70, .90), 3); A.sfx.play("land", .6, .55, .08, .05); A.kick(Vector3(0, 0, .05))

# --- showing it

func show_body(dt: float) -> void:
	if gone: return
	visible = act != "arrive" or st > .3 or idle; shown = move_toward(shown, 1.0 if act != "arrive" or st > 1.35 else 0.0, dt * 1.1); position = pos + (Vector3(randf() - .5, 0, randf() - .5) * .16 if shake > 0 and dt > 0 else Vector3.ZERO); rig.face(facing, dt, 14); var k := _kit() - pos
	rig.open = 1.0 if hot_core() else 0.0; rig.lights = 8 if act == "fallen" else ceili(8.0 * both / BOTH) if open_t > 0 else 0; rig.fallen = move_toward(rig.fallen, 1.0 if act == "fallen" or act == "dying" else 0.0, dt * (6.0 if act == "fallen" else 2.0)); rig.look = k.normalized() if k.length() > 1 else facing
	var loud: bool = act == "arrive" and leg == 3 and st < 2.6 or act == "burst" and st > .3 and st < 1.9 or act == "rise" and st < .7 or act == "gather" and st > 1.3 or act == "dying"; rig.gape = lerpf(rig.gape, 1.0 if loud else .5 if act == "slam" and leg == 1 or act == "cannons" else .22 if hot_core() else 0.0, 1 - exp(-dt * 12))
	rig.rear = lerpf(rig.rear, 1.0 if loud and act != "dying" and act != "rise" else .55 if act == "slam" and leg == 1 else 0.0, 1 - exp(-dt * 9)); rig.crouch = lerpf(rig.crouch, 1.6 if act == "pounce" and leg == 0 else .7 if act == "slam" and leg >= 2 else .5 if act == "open" else 0.0, 1 - exp(-dt * 14)); rig.tuck = lerpf(rig.tuck, 1.0 if pos.y > .5 else 0.0, 1 - exp(-dt * 14))
	for i in 2: rig.hold[i] = held[i] if held[i] == null or stuck[i] <= 0 or stuck[i] > .5 else held[i] + Vector3(0, absf(sin(now * 26)) * .10, 0)
	rig.pose(dt, _shown, 1.0 if act == "tail" and leg == 1 else 0.0)
	var c := Color.BLACK; if act == "slam" and leg == 1 or act == "pounce" and leg == 0 or act == "tail" and leg == 1: var q := clampf(st / maxf(wait_for, .1), 0, 1); c = Fx.PINK * (.10 + .30 * q * q)
	elif act == "burst" and leg < 2: c = ICY * (.2 + .5 * absf(sin(st * 22)))
	elif act == "fallen": c = Fx.GOLD * (.10 + .08 * sin(now * 9))
	elif act == "dying": c = Fx.GOLD * (.15 + st * .35) * (1.0 if fmod(st, .12) < .07 else .5)
	c.a = 1; rig.tell("pulse", c); rig.eye.set_shader_parameter("color", Color(.25, .22, .30) if act == "fallen" else Fx.PINK if attacking() and leg <= 1 else Color(1, .50, .08))
	if hot_core(): _shine(dt)
	for w: Array in waves:
		var m: MeshInstance3D = w[4]; var s: float = w[1] + .8; m.global_transform = Transform3D(Basis().scaled(Vector3(s, 1, s)), Vector3(w[0].x, .06, w[0].z)); m.material_override.set_shader_parameter("ring", Vector4(w[0].x, w[0].z, w[1], 0)); if dt > 0: for i in 3: var a := randf() * TAU; var p: Vector3 = w[0] + Vector3(cos(a), 0, sin(a)) * w[1]; if A.ground(p) >= 0: A.fx.bits.append([p + Vector3(0, .1, 0), Vector3(cos(a) * 5, randf_range(3, 7), sin(a) * 5), Fx.PINK, 0.0, randf_range(.18, .34), .06, 0, randf()])
	_show_stones(dt)

## Gold light pours out of it, so nobody can miss it.
func _shine(dt: float) -> void:
	glint -= dt; if glint > 0 or dt <= 0: return
	glint = .10; var at: Vector3 = rig.core_at(); var a := randf() * TAU; A.fx.light(core.pos + facing * .8, Fx.GOLD, 3.2, .16, 8); A.fx.bits.append([at + rig.chest.global_basis * Vector3(cos(a), sin(a), 0) * .8, facing * randf_range(3, 7) + Vector3(0, randf_range(1, 5), 0), Fx.GOLD, 0.0, .4, .07, 0, randf()]); if randf() < .4: A.fx.star(at, 2.2, GOLD_, .16)
func _show_stones(dt: float) -> void:
	for c: Node3D in stones:
		if not c.on: c.visible = false; continue
		c.visible = visible and pos.y < 2.0; c.rig._spring(dt); c.position = c.pos + Vector3(0, 1.45 + sin(now * 2.1 + c.n) * .16 - (.8 if act == "fallen" else 0.0), 0); c.rig.rotation = Vector3(.18 * sin(now * 1.3 + c.n * 2), now * .9 + c.n, .16); c.rig.scale = Vector3.ONE * minf(1.15, c.age * 2.4) * (1.0 + c.rig._flash * .15)
	for i in links.size():
		var a: Node3D = stones[LINKS[i][0]]; var b: Node3D = stones[LINKS[i][1]]; var m: MeshInstance3D = links[i]; m.visible = angry and a.on and b.on and a.visible and act != "fallen" and act != "dying"; if not m.visible: continue
		var p := a.position; var q := b.position; var d := q - p; var x := d.normalized(); var y: Vector3 = x.cross(A.cam.global_basis.z).normalized(); m.global_transform = Transform3D(Basis(x * d.length() * .5, y * .62, x.cross(y)), (p + q) * .5); m.material_override.set_shader_parameter("power", clampf(1.0 - quiet / 1.1, 0.0, 1.0))
