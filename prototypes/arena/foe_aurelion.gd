extends "res://foe_boss.gd"
## Aurelion, the Prism Sovereign: the last boss, at the end of level 6. An ancient ruler of floating armour, who pulls the islands into his storm. He stands behind the far edge of his throne; only his hands come to you.
## His armour takes the blows, and everything wears it down: his chest, his hands while they are stuck, and most of all the crystals of his crown. When the last of its six plates breaks, the prism in his chest lies open. That is when to hit it, and from both sides at once it stays open longer.
##   Crown Barrage: the crystals leave his crown, circle the floor and fire inwards. The streams swing, so the safe spot in the middle opens and closes. Every crystal can be broken.
##   Sovereign's Grasp: a hand slams down on you and stays stuck for a moment, or sweeps right across the floor.
##   The palm: a beam that runs along a lane.
## At a third of his health the floor comes apart and his core becomes a small sun: always open, but it throws rays and rings of light, and his hands knock whole sections out of the sky.

const Body := preload("res://aurelion_body.gd"); const Sections := preload("res://sections.gd"); const Throne := preload("res://throne.gd"); const HP := 19500.0
const SLAM := 2.9; const LANE := 5.4; const BEAM := 2.6; const BUSY := ["slam", "sweep", "beam", "barrage", "drop", "rings", "rays"]; const PALE := Color(1.0, .86, .50); const TEAL := Color(.30, .95, .95)
var stage := 1; var shell := 0.0; var shell_full := 2300.0; var left := 6; var grabs: Array = []; var palms: Array = []; var crown: Array = []; var floor_: Node3D
var spin := 0.0; var way := 1.0; var many := 2; var plan: Array = []; var beams: Array = []; var rays: Array = []; var ray_k := 0.0; var ray_a := 0.0; var gap := 0.0; var more := false; var spark := 0.0; var out_t := 0.0; var broken := 0; var rung := 0

func setup(arena, kind_: String, at: Vector3, _guard := 0.0) -> void:
	A = arena; kind = kind_; guard = 1.0; pos = at; home = at; seat = Vector3(A.home.x, 0, A.home.z - 7.0); r = 2.7; mid = 2.2; hung = 2.4; give = 0.0; dry = true; full = HP * T.v.foe_hp * (1.0 + .10 * maxi(0, A.run_.hard() - 5)); hp = full; shell_full *= T.v.foe_hp; shell = shell_full; facing = Vector3.BACK; state = MOVE; need = 5
	rig = Body.new(); add_child(rig); rig.build(kind); position = pos; rig.face(facing); rig.plant(); visible = false; turn_max = .30
	core = _piece("core", 0, 1.15, 2.2); for i in 2: palms.append(_piece("hand", i, 1.75, 1.2)); grabs.append({"s": "", "t": 0.0, "at": pos, "wait": 1.0, "warn": [], "side": -1.0 if rig.hands[i].side > 0 else 1.0, "run": 0.0, "sec": -1})
	for i in 7: var c := _piece("crystal", i, .62, 1.0); c.full = 170.0 * T.v.foe_hp; c.hp = c.full; _gem(c, i); stones.append(c); crown.append({"fly": 0.0, "lost": 0.0, "grow": 1.0})
	for i in 2: beams.append(_flat(16, false))
	for i in 7: rays.append(_flat(16, true))
	for m: MeshInstance3D in beams + rays: m.material_override.set_shader_parameter("ring", Vector4(30, 0, 0, 0))
	place = A.lobe(A.home); A.boss = self; block = [pos, -9.0, true]; A.blocks.append(block)
	if A.world.here.get("pieces", []).size() and not idle_warm(): floor_ = Sections.new(); A.add_child(floor_); floor_.setup(A, A.world.here); A.sections = floor_
func idle_warm() -> bool: return A.hud.cover   # behind the loading cover there is no throne

func _gem(c: Node3D, i: int) -> void:
	var g: Node3D = c.rig; var s: float = Body.CROWN[i][1]; var m: ShaderMaterial = g.mat(Body.CROWN[i][0], .34); g.add(g, Rig.lathe([[0, -.95], [.34, .10], [.10, .75], [0, .95]], 4, true), m, Vector3.ZERO, Vector3.ZERO, Vector3(s, s, s)); g.size_ = 1.0

func pieces() -> Array: return stones + palms + [core]
func view() -> Array: return [37.0, 4.0, Vector3(.46, 0, .74), Vector3(0, 0, -5.4)]
func covers() -> Array:
	var out: Array = []; for i in 2: if grabs[i].s in ["down", "stuck", "sweep"]: out.append([(rig.hands[i].root as Node3D).global_position, 2.1])
	return out
func circles() -> Array:
	var out: Array = []
	for g: Dictionary in grabs:
		if g.s == "up": out.append([g.at, SLAM, g.wait - g.t])
		if g.sec >= 0 and g.s == "up" and floor_: out.append([floor_.heart(g.sec), 5.6, g.wait - g.t])
	return out
func walls() -> Array:
	var out: Array = []; if ray_k > .5: for i in rays.size(): out.append(_ray(i))
	return out
## Where something is about to run along the floor: [from, to, half as wide, seconds left].
func lanes() -> Array:
	var out: Array = []; for g: Dictionary in grabs: if g.s in ["far", "sweep", "aim", "beam"]: out.append([g.from, g.to, g.wide * .5, g.wait - g.t if g.s in ["far", "aim"] else 0.0])
	return out
func attacking() -> bool: return act in BUSY
func waiting() -> bool: return gone or act == "arrive" and st < 3.4 or act in ["dying", "split"]
func low() -> bool: return act == "fallen" or stage == 3 and not act in ["dying", "split"]
func hot_core() -> bool: return low()
func stirred() -> bool: return stage > 1
## Where Echo stands to hit him: on the floor, on the other side of the middle from you.
func flank(from: Vector3, swing: float) -> Vector3: return A.back_on(Vector3(pos.x - clampf(from.x - pos.x, -5, 5) * .8 + swing, 0, A.home.z - Throne.SIZE.y + 1.6), 1.0)
func _open_sky(p: Vector3, room: float) -> Vector3:   # a spot with room round it on the floor
	var d := Vector2(p.x - A.home.x, p.z - A.home.z); var q := d / (Throne.SIZE - Vector2(room, room)); if q.length() > 1: d /= q.length()
	return Vector3(A.home.x + d.x, 0, A.home.z + d.y)

# --- being hit

func _soft(p: Node3D) -> float:
	if p == core: return 2.7 if act == "fallen" else 1.0
	if stage == 3: return .45
	return .55 if p in palms else .30
func struck(p: Node3D, dmg: float, how: String, from: Vector3, who: String) -> bool:
	var was := hp; var felt := super(p, dmg, how, from, who); var took_ := was - hp; if stage < 3 and act != "dying": hp = maxf(hp, full * (.40 if stage == 1 else .20))
	if took_ > 0 and shell > 0 and p != core and not p in stones: _wear(took_ / _soft(p) * (1.8 if p in palms else 1.0), p)
	return felt
## The armour gives. Plate by plate, and then all at once.
func _wear(k: float, p: Node3D = null) -> void:
	if shell <= 0 or stage == 3 or act in ["arrive", "fallen", "shatter", "rise", "split", "dying"]: return
	shell = maxf(0, shell - k); var now_: int = ceili(6.0 * shell / shell_full)
	if p in palms and spark <= 0: spark = .14; A.fx.line(p.center(), rig.core_at(), .34, PALE, .16); A.fx.star(rig.core_at(), 1.2, Fx.WHITE, .08)
	while left > now_: left -= 1; _crack_plate(left)
	if shell <= 0: _shatter()
func _crack_plate(i: int) -> void:
	var j: Node3D = rig.plates[i]; var at: Vector3 = rig.plate_at(i); j.visible = false; A.fx.chips(at, 16, Body.IVORY, 11, facing, .30); A.fx.chips(at, 8, Fx.GOLD, 10, facing, .22); A.fx.burst(at, 16, Fx.GOLD, 17, facing, .07); A.fx.star(at, 2.2, Fx.WHITE, .13); A.sfx.at(pos, "crack", .9, 1.5 - .1 * i); A.sfx.at(pos, "clang", .7, .7); rig.flash(.5); rig.jolt(-facing, 4); A.kick(Vector3(0, 0, -.2)); A.freeze(.03, true); A.score(1)
	_say("armour", "His armour is cracking", "His hands and his crown wear it down fastest")

## A crystal is broken: what is left of it flies into his armour and takes a plate with it.
func _smash(c: Node3D, away: Vector3, fly := true) -> void:
	c.on = false; crown[c.n].lost = 15.0; crown[c.n].fly = 0.0; crown[c.n].grow = 0.0; var col: Color = Body.CROWN[c.n][0]; var at: Vector3 = c.center(); A.fx.chips(at, 22, col, 10, away, .26); A.fx.burst(at, 22, col.lightened(.4), 18, Vector3.ZERO, .08); A.fx.star(at, 2.4, Fx.WHITE, .14); A.fx.ring(c.pos, 2.4, col.lightened(.3), .3); A.fx.light(c.pos, col, 5, .2); A.sfx.at(pos, "pop", .9, 1.2); A.sfx.at(pos, "crack", .7, 1.6); A.score(2)
	if not fly or act == "dying": return
	broken += 1; A.freeze(.05, true); A.kick(away * .25); var n := MeshInstance3D.new(); n.mesh = c.rig.parts[0][0].mesh if c.rig.parts.size() and c.rig.parts[0] is Array else _dart(); n.material_override = c.rig.mats.values()[0]; n.top_level = true; add_child(n); darts.append([n, at, at + away * 1.6 + Vector3(0, 2.2, 0), 0.0]); A.fx.later(.34, func() -> void: if not gone: _wear(shell_full / 6.0 + 1.0))
	_say("crown", "A crystal down", "Its shard breaks a plate of his armour")
func _dart() -> Mesh: return Rig.lathe([[0, -.5], [.18, .05], [0, .5]], 4, true)

## The last plate is gone: everything he does stops.
func _shatter() -> void:
	_quit(); _begin_("shatter"); rung += 1; more = false; A.shots.theirs.clear(); A.slow_t = .45; A.freeze(.12, true); A.impact(rig.core_at(), Fx.GOLD); A.punch = 2.2; A.roll = .035; A.kick(Vector3(.3, 0, -.5)); A.rumble(1, .5); A.sfx.at(pos, "finish", 1.1, .8); A.sfx.at(pos, "nova", 1.0, 1.0); A.sfx.at(pos, "crack", 1.2, .6)
	var at: Vector3 = rig.core_at(); A.fx.chips(at, 60, Body.IVORY, 18, facing, .42); A.fx.chips(at, 34, Fx.GOLD, 15, facing, .30); A.fx.burst(at, 60, Fx.GOLD, 26, facing, .10, 9); A.fx.star(at, 5.0, Fx.WHITE, .22); A.fx.light(core.pos, Fx.GOLD, 9, .5, 18); for i in 3: A.fx.later(i * .07, func() -> void: A.fx.ring(Vector3(pos.x, 0, A.home.z - Throne.SIZE.y + 2.0), 6.0 + i * 5.0, [Fx.WHITE, Fx.GOLD, TEAL][i], .5))

## Drop everything in his hands.
func _quit() -> void:
	for g: Dictionary in grabs: A.fx.drop(g.warn); g.warn = []; g.s = ""; g.t = 0.0; g.sec = -1
	for i in 2: palms[i].on = false; rig.hands[i].hot = 0.0
	for c: Node3D in stones: c.on = false
	ray_k = 0.0; A.fx.drop(warned); warned = []
	if floor_: for s: Dictionary in floor_.list: if s.s == "warn": s.s = ""

# --- his mind

func step(dt: float) -> void:
	_tick(dt); spark -= dt; _crown_go(dt); _run_waves(dt); _fly(dt); _shown = Vector3.ZERO
	match act:
		"arrive": _arrive(dt)
		"walk": _walk(dt)
		"slam": _slam(dt)
		"sweep": _sweep(dt)
		"beam": _beam(dt)
		"barrage": _barrage(dt)
		"drop": _drop(dt)
		"rings": _rings(dt)
		"rays": _rays(dt)
		"shatter": if st > .55: _begin_("fallen"); open_t = 5.6; both = 0; took = 0; beaten = false; A.sfx.at(pos, "wave", .9, 1.2); _say("open", "The prism is open", "Now! From both sides at once, and it stays open longer", true)
		"fallen": _fallen()
		"rise": _get_up(dt)
		"rage": _rage(dt)
		"split": _come_apart(dt)
		"dying": _dying(dt)
	_hands(dt)
	if stage == 3 and beaten and not act in ["fallen", "rise", "dying", "split"]: _dazed()
	if stage == 3 and act != "fallen" and act != "dying": open_t = maxf(open_t, .2)
	var there := not waiting(); var c: Vector3 = rig.core_at(); core.on = there and low(); core.pos = Vector3(c.x, 0, c.z + .1); core.mid = c.y; core.hung = c.y; hung = rig._y + .2; mid = rig._y
	block[0] = Vector3(c.x, 0, c.z - .5); block[1] = minf(1.5, maxf(block[1], -.4) + dt * 5.0) if act == "fallen" else -9.0

func _next(list: Array) -> String: var what: String = list[order % list.size()]; order += 1; return what
## He leans after you, no more. The rest he leaves to his hands.
func _walk(dt: float) -> void:
	_drift(dt); if stage == 1 and hp < full * .66: stage = 2; angry = true; _begin_("rage"); return
	if stage == 2 and hp < full * .33: _begin_("split"); return
	cool -= dt; if cool > 0 or A.kit.state == A.kit.DOWN or A.flight.busy() or A.mode == "practice" and not live: return
	var list: Array = [["slam", "barrage", "sweep"], ["beam", "sweep", "barrage", "slam"], ["drop", "rings", "slam", "rays", "drop", "barrage"]][stage - 1]; if has_meta("only"): list = [get_meta("only")]
	_begin_(_next(list))
func _drift(dt: float) -> void:
	var k := _kit(); var z := home.z - (2.9 if stage == 3 else 0.0); var to := Vector3(A.home.x + clampf((k.x - A.home.x) * .26, -3.4, 3.4), 0, z); var v: Vector3 = ((to - pos) * Vector3(1, 0, 1)).limit_length(2.4) * T.v.foe_speed; if v.length() > .15: pos += v * dt; _shown = v
	_look(k, dt, .9)

func _fallen() -> void:
	if both >= need and not more: more = true; st -= 2.2; open_t += 2.2; hp = maxf(1, hp - full * .012); A.sfx.at(pos, "toll", .8, 1.3); A.sfx.at(pos, "finish", .7, 1.3); A.impact(rig.core_at(), Fx.GOLD); A.punch = 1.4; A.fx.burst(rig.core_at(), 40, Fx.GOLD, 22, facing, .09, 7); A.fx.ring(core.pos, 6.0, Fx.GOLD, .4); _say("both", "Both of you at once", "The prism stays open")
	if st < (5.4 if stage < 3 else 3.6): return
	open_t = 0; if stage == 2 and hp < full * .33: _begin_("split")
	else: _begin_("rise")
func _get_up(_dt: float) -> void:
	if leg == 0: leg = 1; A.sfx.at(pos, "aurelion", .7, 1.1); if stage < 3: rig.gather = 0.0; for j: Node3D in rig.plates: j.visible = true
	rig.gather = clampf(st / .9, 0, 1)
	if leg == 1 and st > .75: leg = 2; _blow_back(9); A.fx.ring(Vector3(pos.x, 0, A.home.z - Throne.SIZE.y + 2.0), 7.0, Fx.WHITE, .4); A.sfx.at(pos, "clang", 1.0, .6); if stage < 3: shell = shell_full; left = 6
	if st > 1.1: rig.gather = 1.0; both = 0; took = 0; beaten = false; _over(.35)
## In the end, enough blows from both sides at once put even a sun out for a moment.
func _dazed() -> void:
	_quit(); beaten = false; both = 0; took = 0; more = true; rung += 1; _begin_("fallen"); A.shots.theirs.clear(); A.slow_t = .30; A.impact(rig.core_at(), Fx.GOLD); A.punch = 1.8; A.kick(Vector3(.2, 0, .4)); A.sfx.at(pos, "finish", .9, .9); A.sfx.at(pos, "toll", 1.0, .85); A.fx.burst(rig.core_at(), 50, Fx.GOLD, 22, facing, .10, 8); A.fx.ring(core.pos, 9.0, Fx.GOLD, .6)

## Two thirds left: his crown flares, and the hands open.
func _rage(_dt: float) -> void:
	if leg == 0: leg = 1; A.sfx.at(pos, "warn", 1.0, .5); A.sfx.at(pos, "charge", 1.0, .7); A.shots.theirs.clear()
	if leg == 1 and st > .7: leg = 2; A.sfx.at(pos, "aurelion", 1.0); _blow_back(10); A.kick(Vector3(.2, 0, .3)); A.rumble(1, .5); A.fx.ring(Vector3(pos.x, 0, A.home.z - Throne.SIZE.y + 1.0), 16.0, TEAL, .6); A.fx.ring(Vector3(pos.x, 0, A.home.z - Throne.SIZE.y + 1.0), 9.0, Fx.WHITE, .4); for i in 7: A.fx.star(stones[i].position, 2.0, Fx.WHITE, .16)
	if st > 1.5: order = 0; _say("palm", "The Sovereign is angry", "His palms carry light now. Get off the lane"); _over(.3)

# --- his hands

func _basis(pitch: float, yaw := 0.0, roll := 0.0) -> Basis: return Basis.from_euler(Vector3(pitch, PI + yaw, roll))
func _near_hand() -> int: var i := 0 if (rig.hands[0].root as Node3D).global_position.distance_to(_kit()) < (rig.hands[1].root as Node3D).global_position.distance_to(_kit()) else 1; return i if grabs[i].s == "" else 1 - i
func _raise(i: int, at: Vector3, wait: float, sec := -1) -> void:
	var g: Dictionary = grabs[i]; g.s = "up"; g.t = 0.0; g.wait = wait * T.v.warn; g.at = at; g.sec = sec; g.warn = A.fx.warn_circle(at, SLAM, g.wait + .10); A.sfx.at(pos, "warn", .9, .62 + .1 * i); A.sfx.at(pos, "draw", .7, .5)
func _far(i: int, z: float, wait: float) -> void:   # to one side, flat, ready to sweep
	var g: Dictionary = grabs[i]; var half := Throne.SIZE.x * sqrt(maxf(.1, 1.0 - pow(z / Throne.SIZE.y, 2.0))); g.s = "far"; g.t = 0.0; g.wait = wait * T.v.warn; g.wide = LANE; g.from = A.home + Vector3(g.side * -1.0 * half, 0, z); g.to = A.home + Vector3(g.side * half, 0, z); g.warn = A.fx.warn_lane(g.from, Vector3(g.side, 0, 0), half * 2.0, LANE, g.wait + .12); g.hit = false; A.sfx.at(pos, "warn", .9, .55); A.sfx.at(pos, "draw", .8, .45)
func _aim(i: int, wait: float) -> void:   # the palm
	var g: Dictionary = grabs[i]; var k := _kit(); var from: Vector3 = A.home + Vector3(-g.side * 7.0, 0, -6.4); var d := k + Vector3(A.kit.vel.x, 0, A.kit.vel.z) * .25 - from; d.y = 0; d = d.normalized() if d.length() > 1.0 else Vector3.BACK; var l := 6.0; while l < 34.0 and Vector2((from + d * l).x - A.home.x, (from + d * l).z - A.home.z).length() < 60 and (((from + d * l) - A.home) / Vector3(Throne.SIZE.x, 1, Throne.SIZE.y)).length() < 1.0: l += .5
	g.s = "aim"; g.t = 0.0; g.wait = wait * T.v.warn; g.wide = BEAM; g.from = from; g.to = from + d * l; g.warn = A.fx.warn_lane(from, d, l, BEAM, g.wait + .10); g.run = 0.0; A.sfx.at(pos, "charge", .9, .8); A.sfx.at(pos, "warn", .8, .9)

func _hands(dt: float) -> void:
	for i in 2:
		var g: Dictionary = grabs[i]; var H: Dictionary = rig.hands[i]; var root: Node3D = H.root; g.t += dt; var want: Transform3D = rig.rest_hand(i); var rate := 5.0; var side: float = -g.side; H.curl = .30; H.spread = .35; var hot := 0.0   # side: which side of the picture it lives on
		match g.s:
			"up":
				if g.t < g.wait * .62 and g.sec < 0: var to := _open_sky(_kit() + Vector3(A.kit.vel.x, 0, A.kit.vel.z) * .20, 1.6); g.at = (g.at as Vector3).lerp(to, 1 - exp(-dt * 7)); if g.warn.size() and is_instance_valid(g.warn[0]): g.warn[0].position = Vector3(g.at.x, .05, g.at.z)
				var u: float = clampf(g.t / g.wait, 0, 1); want = Transform3D(_basis(.75 - .35 * u), g.at + Vector3(0, 5.6 + 1.1 * sin(u * PI) + sin(g.t * 40) * .06 * u, -1.9)); rate = 9.0; H.curl = lerpf(.2, .75, u); H.spread = 1.0; hot = u
				if g.t >= g.wait: g.s = "down"; g.t = 0.0; g.warn = []; A.sfx.at(pos, "dash", .9, .45)
			"down":
				want = _planted(g.at); rate = 60.0; H.curl = .95; H.spread = .9; hot = 1.0; if g.t >= .09: g.s = "stuck"; g.t = 0.0; root.global_transform = want; _land(i)
			"stuck": want = _planted(g.at) if not g.get("flat", false) else _laid(g.at, side); rate = 30.0; H.curl = .95 if not g.get("flat", false) else .45; H.spread = .8; if g.t > g.get("hold", 1.5): g.s = ""; g.flat = false; A.sfx.at(pos, "draw", .5, .6)
			"far":
				var u: float = clampf(g.t / g.wait, 0, 1); want = Transform3D(_basis(.10, 0, g.side * -PI * .5 * smoothstep(.1, .7, u)), g.from + Vector3(-g.side * (2.6 + 1.2 * u), 1.6 + 2.6 * (1 - u), -1.7)); rate = 7.0; H.curl = .10; H.spread = .15; hot = u
				if g.t >= g.wait: g.s = "sweep"; g.t = 0.0; g.warn = []; A.sfx.at(pos, "hurl", 1.0, .6); A.sfx.at(pos, "dash", 1.0, .5)
			"sweep":
				var u: float = clampf(g.t / .70, 0, 1); var x := lerpf(g.from.x - g.side * 3.8, g.to.x - g.side * 1.6, u * u * (3 - 2 * u)); var was: float = root.global_position.x; want = Transform3D(_basis(.10, 0, g.side * -PI * .5), Vector3(x, 1.5, g.from.z - 1.7)); rate = 60.0; H.curl = .08; H.spread = .1; hot = 1.0; var k := _kit()
				if absf(k.z - g.from.z) < LANE * .5 + .1 and k.x > minf(was, x) - 1.5 and k.x < maxf(was, x) + 1.5 and A.kit.pos.y < 1.6 and A.kit.state != A.kit.LEAP: A.kit.hurt(Vector3(x - g.side * 2.0, 0, k.z))
				for q in 2: A.fx.chips(Vector3(x, .1, g.from.z + randf_range(-2.4, 2.4)), 2, Color(.72, .64, .74), 8, Vector3(g.side, 0, 0), .20); A.fx.burst(Vector3(x, .15, g.from.z + randf_range(-2.4, 2.4)), 2, Fx.PINK, 13, Vector3(-g.side, 0, 0), .06, 4)
				if stage > 1 and int(u * 7.0) != int((u - dt / .70) * 7.0) and u < .95: for s: float in [-1, 1]: A.shots.foe_fire(Vector3(x, 0, g.from.z + s * 2.6), Vector3(0, 0, s), true, .42, self)
				if u >= 1: g.s = "stuck"; g.t = 0.0; g.flat = true; g.hold = 1.25; g.at = Vector3(x, 0, g.from.z); palms[i].on = true; palms[i].pos = _open_sky(g.at, .6); A.fx.ring(g.at, 4.5, Fx.WHITE, .3); A.sfx.at(pos, "slam", .9, .7); A.kick(Vector3(g.side * .5, 0, 0)); A.rumble(.8, .2)
			"aim", "beam":
				var u: float = clampf(g.t / g.wait, 0, 1) if g.s == "aim" else 1.0; var over: Vector3 = g.from + Vector3(side * 2.2, 4.7, -2.6); var end: Vector3 = (g.from as Vector3).lerp(g.to, g.run); want = Transform3D(_basis(.95 - .25 * g.run, clampf((end.x - over.x) * .05, -.5, .5), 0), over); rate = 7.0; H.curl = .14; H.spread = 1.0; hot = u
				if g.s == "aim": if fmod(g.t, .05) < dt: var o := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized() * 2.2; A.fx.bits.append([rig.palm_at(i) + o, -o * 4.0, PALE if randf() < .6 else Fx.PINK, 0.0, .24, .08, 0, randf()])
				if g.s == "aim" and g.t >= g.wait: g.s = "beam"; g.t = 0.0; g.warn = []; g.hit = false; A.sfx.at(pos, "sweep", 1.0); A.sfx.at(pos, "nova", .7, 1.3); A.kick(Vector3(0, 0, .3))
				elif g.s == "beam": _burn(i, dt)
		if act in ["fallen", "shatter", "dying"] and g.s == "": want = _laid(Vector3(pos.x + side * 6.2, 0, A.home.z - Throne.SIZE.y + 3.4), side); rate = 9.0; H.curl = .5; H.spread = .5
		if act == "arrive": want = _entrance(i, side); rate = 40.0 if leg < 3 else 5.0; H.curl = .8 if st > .8 + i * .4 and leg < 3 else .2; H.spread = .8
		if act == "split" or act == "rage" and leg > 0: var up := smoothstep(0, 1.2, st); want = Transform3D(_basis(1.15, side * -.35, side * .2), Vector3(pos.x + side * (8.4 + up), 4.4 + up * 2.0 + .3 * sin(st * 3 + i), pos.z + 1.6)); rate = 5.0; H.curl = .1; H.spread = 1.0; hot = 1.0
		root.global_transform = root.global_transform.interpolate_with(want, 1.0 - exp(-dt * rate)) if dt > 0 else root.global_transform; H.hot = lerpf(H.hot, hot, 1.0 - exp(-dt * 12)); palms[i].on = palms[i].on and g.s == "stuck"
		beams[i].visible = g.s == "beam"; if g.s == "beam": var p: Vector3 = rig.palm_at(i); _span(beams[i], p, (g.from as Vector3).lerp(g.to, g.run) + Vector3(0, .1, 0), .95 * (1.0 + .10 * sin(now * 50)) * clampf(g.t * 14, 0, 1) * clampf((.98 - g.t) * 9, 0, 1)); beams[i].material_override.set_shader_parameter("power", 1.0)
## Standing on its fingertips. And lying flat on the stone.
func _planted(at: Vector3) -> Transform3D: return Transform3D(_basis(.30), at + Vector3(0, 2.45, -1.9))
func _laid(at: Vector3, side: float) -> Transform3D: return Transform3D(_basis(.12, side * .25, side * .10), at + Vector3(0, .85, -1.4))
func _span(m: MeshInstance3D, p: Vector3, q: Vector3, wide: float) -> void: var d := q - p; var x := d.normalized(); var y: Vector3 = x.cross(A.cam.global_basis.z).normalized(); m.global_transform = Transform3D(Basis(x * d.length() * .5, y * maxf(.01, wide), x.cross(y)), (p + q) * .5)

func _land(i: int) -> void:
	var g: Dictionary = grabs[i]; g.flat = false; g.hold = 1.55 if stage == 1 else 1.35; var p: Vector3 = g.at; palms[i].on = true; palms[i].pos = p + Vector3(0, 0, -.6); palms[i].age = 0
	if g.sec >= 0 and floor_:
		var on: bool = floor_.at(_kit()) == g.sec; if on: A.kit.safe = maxf(A.kit.safe, .1)
		_thump(p, SLAM, 1.1, false); floor_.fall(g.sec); g.sec = -1; g.hold = .30; palms[i].on = false; A.sfx.at(pos, "crack", 1.1, .6); return
	_thump(p, SLAM, 1.0, not (stage == 3 and floor_)); A.fx.ring(p, SLAM * 2.4, TEAL, .5); A.fx.ring(p, SLAM * 1.6, TEAL, .36); A.fx.chips(p, 14, Color(.16, .55, .60), 10, Vector3.ZERO, .30); A.fx.burst(p, 20, TEAL, 18, Vector3.ZERO, .08, 7)
	_say("hand", "His hand is stuck", "Hit it. It feels every blow, and so does his armour")
## The beam eats its way along the lane.
func _burn(i: int, dt: float) -> void:
	var g: Dictionary = grabs[i]; var was: Vector3 = (g.from as Vector3).lerp(g.to, g.run); var u: float = clampf(g.t / .82, 0, 1); g.run = u * u * (3 - 2 * u); var p: Vector3 = (g.from as Vector3).lerp(g.to, g.run); var d: Vector3 = ((g.to as Vector3) - g.from).normalized()
	A.fx.burst(p + Vector3(0, .15, 0), 5, PALE, 16, d * .5, .08, 8); A.fx.chips(p, 1, Color(.72, .60, .74), 8, Vector3.ZERO, .2); g.tick = float(g.get("tick", 0.0)) - dt; if g.tick <= 0: g.tick = .075; A.fx.cracks(p, 1.7, Fx.PINK, 1.0); A.fx.star(p + Vector3(0, .3, 0), 2.2, Fx.WHITE, .10); A.fx.light(p, PALE, 5, .14, 9); A.kick(Vector3(0, 0, .07)); A.sfx.at(pos, "boom", .35, 1.5, .1, .04)
	if A.off_line(A.kit.pos, was, p) < BEAM * .5 and A.kit.pos.y < 1.2 and A.kit.can_be_hit(): A.kit.hurt(p)
	if g.t > .98: g.s = ""; g.t = 0.0

func _busy_hands() -> bool: return grabs.any(func(g: Dictionary) -> bool: return g.s != "")
func _slam(dt: float) -> void:
	_drift(dt); match leg:
		0: leg = 1; many = 2 if stage == 1 else 3; tick = 0; st = 9.0
		1:
			if tick < many and st > (1.75 if stage == 1 else 1.0): var i := _near_hand(); if grabs[i].s == "": tick += 1; st = 0; _raise(i, _open_sky(_kit(), 1.6), 1.15 if stage == 1 else .98)
			if tick >= many and st > .5 and not grabs.any(func(g: Dictionary) -> bool: return g.s in ["up", "down"]): _over(1.1)
func _sweep(dt: float) -> void:
	_drift(dt); match leg:
		0:
			leg = 1; var lanes_: Array = [-6.2, -.4, 5.6]; var k: float = _kit().z - A.home.z; lanes_.sort_custom(func(a: float, b: float) -> bool: return absf(a - k) < absf(b - k)); plan = lanes_; var i := _near_hand(); _far(i, clampf(k, -6.6, 6.2) if stage == 1 else plan[0], 1.25)
			if stage > 1: _far(1 - i, plan[1] if randf() < .5 else plan[2], 1.40)
			_say("sweep", "The hand sweeps the floor", "Get off the lane, or dash right through")
		1: if st > .5 and not grabs.any(func(g: Dictionary) -> bool: return g.s in ["far", "sweep"]): _over(1.0)
func _beam(dt: float) -> void:
	_drift(dt); match leg:
		0: leg = 1; tick = 0; many = 3; st = 9.0
		1:
			if tick < many and st > .95: var i := int(tick) % 2; if grabs[i].s == "": tick += 1; st = 0; _aim(i, 1.05)
			if tick >= many and st > .6 and not _busy_hands(): _over(.8)

# --- the crown

func _slot(i: int) -> Vector3:
	var inner := stage == 2 and i % 2 == 1; if inner: var a := -spin * 1.7 + TAU * (i / 2) / 3.0; return A.home + Vector3(cos(a), 0, sin(a)) * 3.1
	var n_ := 7 if stage != 2 else 4; var k := i if stage != 2 else i / 2; var a := spin + TAU * k / n_; var w := 1.0 if stage < 3 else 1.16; return A.home + Vector3(cos(a) * Throne.SIZE.x * .90 * w, 0, sin(a) * Throne.SIZE.y * .86 * w)
func _crown_go(dt: float) -> void:
	var out_ := act == "barrage" and leg < 2; spin += dt * way * .30 * T.v.foe_speed
	for i in 7:
		var c: Node3D = stones[i]; var q: Dictionary = crown[i]; if q.lost > 0: q.lost -= dt; if q.lost <= 0: c.hp = c.full; q.grow = 0.0
		if q.lost <= 0: q.grow = minf(1.0, q.grow + dt * 1.4)
		q.fly = move_toward(q.fly, 1.0 if out_ and q.lost <= 0 else 0.0, dt * 1.25); c.pos = _slot(i); c.on = out_ and q.lost <= 0 and q.fly > .98
func _barrage(dt: float) -> void:
	_drift(dt); var long_: float = [6.6, 7.4, 6.8][stage - 1]
	match leg:
		0:
			if tick == 0: tick = 1; way = 1.0 if randf() < .5 else -1.0; spin = randf() * TAU; out_t = randf_range(-.4, .4); A.sfx.at(pos, "charge", 1.0, 1.1); A.sfx.at(pos, "warn", .9, .7); for i in 7: if crown[i].lost > 0 and crown[i].lost < 9.0: crown[i].lost = 0.0; stones[i].hp = stones[i].full
			if st > .95 * maxf(T.v.warn, .85): leg = 1; st = 0; tick = 0; _say("barrage", "The crown takes aim", "Stay in the eye, or break the crystals")
		1:
			tick -= dt; if tick <= 0:
				tick = [.29, .27, .33][stage - 1]; var turn := sin((st + out_t) * 1.05) * .60; A.sfx.at(pos, "foe", .40, 1.3, .06, .06)
				for i in 7:
					var c: Node3D = stones[i]; if not c.on: continue
					var inner := stage == 2 and i % 2 == 1; var d: Vector3 = (A.home - c.pos) * Vector3(1, 0, 1); d = d.normalized().rotated(Vector3.UP, turn * way); if inner: d = -((A.home - c.pos) * Vector3(1, 0, 1)).normalized(); if int(st / .27) % 3 != 0: continue
					A.shots.foe_fire(c.pos + d * .7, d, true, .60, self); A.fx.star(c.pos + d * .7 + Vector3(0, .9, 0), .7, Fx.PINK, .06)
			if st > long_ or not stones.any(func(c: Node3D) -> bool: return c.on): leg = 2; st = 0
		2: if st > .5: _over(.8)

# --- the last phase

## The floor comes apart, and the prism turns into a sun.
func _come_apart(dt: float) -> void:
	_drift(dt); A.kit.safe = maxf(A.kit.safe, .25)
	if leg == 0: leg = 1; _quit(); stage = 3; angry = true; need = 7; shell = 0; left = 0; A.shots.theirs.clear(); A.sfx.at(pos, "warn", 1.0, .4); A.sfx.at(pos, "charge", 1.1, .5); for w: Array in waves: w[4].queue_free()
	if leg == 1 and waves.size(): waves.clear()
	if leg == 1:
		for j: Node3D in rig.plates: if j.visible: j.visible = false; A.fx.chips(j.global_position, 10, Body.IVORY, 10, facing, .28)
		var u := clampf(st / 1.7, 0, 1); rig.sun = u * .75; if floor_: floor_.glow = u
		if fmod(st, .09) < dt: A.kick(Vector3(randf() - .5, 0, randf() - .5) * (.10 + .30 * u)); var a := deg_to_rad(Throne.SEAMS[randi() % 6]); var p: Vector3 = A.home + Vector3(cos(a), 0, sin(a)) * randf_range(4.0, 11.0); A.fx.burst(p, 6, Throne.VIOLET2, 14, Vector3.ZERO, .08, 10); A.fx.chips(p, 2, Throne.VIOLET, 8, Vector3.ZERO, .2); if randf() < .5: A.sfx.at(pos, "crack", .5, .7 + u * .6, .1, .03)
		A.rumble(.4 + .5 * u, .1)
		if st > 1.75:
			leg = 2; rig.sun = 1.0; A.slow_t = .55; A.freeze(.14, true); A.impact(rig.core_at(), Fx.GOLD); A.punch = 2.8; A.roll = .05; A.kick(Vector3(.4, 0, .8)); A.rumble(1, .8); A.sfx.at(pos, "nova", 1.2, .6); A.sfx.at(pos, "finish", 1.1, .7); A.sfx.at(pos, "meteor", 1.2, .6); A.sfx.at(pos, "aurelion", 1.0, .92); A.stain = 0; if floor_: floor_.split()
			for k in 6: var a := deg_to_rad(Throne.SEAMS[k]); var d := Vector3(cos(a), 0, sin(a)); A.fx.line(A.home + d * 3.6 + Vector3(0, .2, 0), A.home + d * 14.0 + Vector3(0, .2, 0), 2.6, Color(.80, .62, 1.0), .5); for m in 5: A.fx.later(m * .03, func() -> void: A.fx.burst(A.home + d * (4.0 + m * 2.2), 12, Throne.VIOLET2, 17, Vector3.ZERO, .10, 13); A.fx.chips(A.home + d * (4.0 + m * 2.2), 5, Throne.VIOLET2, 11, Vector3.ZERO, .34))
			for i in 3: A.fx.ring(A.home, 8.0 + i * 6.0, [Fx.WHITE, PALE, Throne.VIOLET2][i], .5 + .14 * i)
			A.fx.light(A.home, Color(.8, .6, 1.0), 10, .6, 20)
	if leg == 2 and st > 3.3: order = 0; both = 0; took = 0; beaten = false; core.on = true; _say("sun", "His core is a sun now", "It is always open. Mind the gaps: dash across", true); _over(.4)

## A hand picks the section you stand on. It glows, and then it is gone.
func _drop(dt: float) -> void:
	_drift(dt); match leg:
		0: leg = 1; tick = 0; many = 2; st = 9.0
		1:
			if tick < many and st > 1.35:
				var i := _near_hand(); if grabs[i].s != "": return
				tick += 1; st = 0; var k := _pick(); if k < 0: _raise(i, _open_sky(_kit(), 1.6), 1.1); return
				floor_.warn(k); _raise(i, floor_.heart(k), 1.55, k); _say("drop", "The ground glows", "Dash to the next section before he strikes", true)
			if tick >= many and st > .5 and not grabs.any(func(g: Dictionary) -> bool: return g.s in ["up", "down"]): _over(.8)
func _pick() -> int:   # never the disc in the middle, and never more than two gone
	if not floor_ or floor_.missing() >= 2: return -1
	var on: int = floor_.at(_kit()); var list: Array = [1, 2, 3, 4, 5, 6].filter(func(k: int) -> bool: return floor_.list[k].s == ""); if on in list: return on
	return list.pick_random() if list.size() else -1
## Rings of light, each with one way through.
func _rings(dt: float) -> void:
	_drift(dt); match leg:
		0:
			if tick == 0: tick = 1; A.sfx.at(pos, "charge", 1.0, .7); A.sfx.at(pos, "warn", .9, .8); gap = 0.0
			if st > .95 * T.v.warn: leg = 1; st = 9.0; tick = 0; way = 1.0 if randf() < .5 else -1.0
		1:
			if tick < 6 and st > .82:
				tick += 1; st = 0; var c: Vector3 = rig.core_at(); var d := _kit() - Vector3(c.x, 0, c.z); if tick == 1: gap = atan2(d.x, d.z)
				gap = clampf(gap + way * randf_range(.10, .24), -.95, .95); if absf(gap) > .80 or randf() < .25: way = -way
				for i in 58: var a := lerpf(-1.42, 1.42, i / 57.0); if absf(a - gap) > .13: A.shots.rain(c, Vector3(sin(a), 0, cos(a)), .92, self)
				A.fx.ring(Vector3(c.x, 0, c.z), 7.0, PALE, .4); A.fx.star(c, 4.0, Fx.WHITE, .16); A.sfx.at(pos, "boom", .7, 1.2 + tick * .04); A.kick(Vector3(0, 0, .18)); rig.squash(.5)
			if tick >= 6 and st > 1.0: _over(.6)
## Rays: first thin, then they burn, and turn like the spokes of a wheel.
func _ray(i: int) -> Array: var c := Vector3(pos.x, 0, pos.z + 1.0); var a := ray_a + (i - 3) * .335; return [c, c + Vector3(sin(a), 0, cos(a)) * 34.0]
func _rays(dt: float) -> void:
	match leg:
		0:
			if tick == 0: tick = 1; way = 1.0 if randf() < .5 else -1.0; ray_a = -way * .22; A.sfx.at(pos, "charge", 1.1, .6); A.sfx.at(pos, "warn", 1.0, .6)
			ray_k = .28; ray_a += way * dt * .02; if st > 1.30 * T.v.warn: leg = 1; st = 0; tick = 0; A.sfx.at(pos, "nova", .9, 1.2); A.sfx.at(pos, "laser", 1.0, .9); A.kick(Vector3(0, 0, .5)); A.fx.star(rig.core_at(), 6.0, Fx.WHITE, .2); A.punch = 1.0
		1:
			ray_k = move_toward(ray_k, 1.0, dt * 6); ray_a += way * dt * (.155 if absf(st - 2.5) > .35 else .0) * (1.0 if st < 2.5 else -1.25) * T.v.foe_speed; tick -= dt; if tick <= 0: tick = .16; A.kick(Vector3(0, 0, .04)); A.sfx.at(pos, "laser", .55, .85, .05, .9)
			if ray_k > .8: for i in rays.size(): var q := _ray(i); if A.off_line(A.kit.pos, q[0], q[1]) < .62 and A.kit.pos.y < 1.2 and A.kit.can_be_hit(): A.kit.hurt(A.kit.pos + ((q[0] as Vector3) - A.kit.pos).normalized())
			if st > 5.2: leg = 2; st = 0
		2: ray_k = move_toward(ray_k, 0.0, dt * 4); if st > .4: ray_k = 0; _over(.6)

# --- coming and going

## Two hands take hold of the far edge, and he pulls himself up out of the storm. The crown comes last.
func _entrance(i: int, side: float) -> Transform3D:
	var at := Vector3(pos.x + side * 5.6, 0, A.home.z - Throne.SIZE.y + .9); var t0 := .55 + i * .42; if leg >= 3: return rig.rest_hand(i)
	if st < t0: return Transform3D(_basis(.9), at + Vector3(0, -9.0 + 15.0 * smoothstep(0, t0, st), -4.0 + 1.5 * st))
	return Transform3D(_basis(.16, 0, 0), at + Vector3(0, lerpf(6.0, .95, clampf((st - t0) / .12, 0, 1)), -1.9))
func _arrive(dt: float) -> void:
	if idle: return
	if leg == 0: leg = 1; pos = home + Vector3(0, -16, 0); A.sfx.at(pos, "warn", 1.0, .4); A.sfx.at(pos, "aurelion", .6, .8); for q: Dictionary in crown: q.grow = 0.0
	if tick < 2 and st > .67 + tick * .42: var s := -1.0 if tick == 0 else 1.0; var g: Dictionary = grabs[int(tick)]; var p := Vector3(home.x - g.side * 5.6, 0, A.home.z - Throne.SIZE.y + 1.6); tick += 1; A.fx.cracks(p, 3.4, Fx.WHITE, 2.0); A.fx.ring(p, 5.0, Fx.WHITE, .35); A.fx.puff(p, 14, Color(.86, .78, .96), 8); A.fx.chips(p, 18, Color(.72, .64, .74), 9, Vector3.ZERO, .30); A.sfx.at(pos, "meteor", .9, .7 + s * .05); A.sfx.at(pos, "slam", .9, .6); A.kick(Vector3(0, 0, .6)); A.rumble(1, .3)
	if leg == 1 and st > 1.35: leg = 2; A.sfx.at(pos, "nova", .7, .5); A.sfx.at(pos, "draw", 1.0, .35)
	if leg == 2: var u := clampf((st - 1.35) / 1.25, 0, 1); pos.y = -16.0 * pow(1.0 - u, 2.2) + .7 * sin(u * PI); if fmod(st, .10) < dt: A.fx.chips(Vector3(pos.x + randf_range(-6, 6), .1, A.home.z - Throne.SIZE.y + .4), 3, Color(.60, .50, .70), 6, Vector3.ZERO, .24); A.kick(Vector3(randf() - .5, 0, randf() - .5) * .12)
	if leg == 2 and st > 2.6: leg = 3; tick = 0; pos.y = 0
	if leg == 3:
		if tick < 7 and st > 2.62 + tick * .09: var i: int = [3, 2, 4, 1, 5, 0, 6][int(tick)]; crown[i].grow = .35; A.fx.star(rig.crown(i).origin, 1.6, Fx.WHITE, .12); A.sfx.at(pos, "mark", .8, .7 + .09 * tick, .0, .0); tick += 1
		if tick == 7 and st > 3.4: tick = 8; A.sfx.at(pos, "aurelion", 1.1, .9); A.sfx.at(pos, "toll", .9, .75); A.rumble(.9, .7); A.impact(rig.head.global_position, Color(.85, .55, 1.0)); A.punch = 1.4; _blow_back(8); for i in 3: A.fx.ring(Vector3(pos.x, 0, A.home.z - Throne.SIZE.y + 2.0), 7.0 + i * 6.0, [Fx.WHITE, Throne.VIOLET2, TEAL][i], .5 + i * .15)
		if st > 3.4: A.lines = maxf(A.lines, .4); A.line_at = pos + Vector3(0, 5.0, 0); if fmod(st, .14) < dt: A.kick(Vector3(randf() - .5, 0, randf() - .5) * .18)
	_look(_kit(), dt, .8); if st > 4.5: cool = .3; _begin_("walk")

func _die_now() -> void:
	if act == "dying": return
	_quit(); stage = 3; rig.sun = 1.0; rig.gather = 1.0; _begin_("dying"); A.shots.theirs.clear(); A.slow_t = .6; A.freeze(.12, true); A.sfx.at(pos, "aurelion", 1.1, .8); A.sfx.at(pos, "finish", 1.1, .8); A.sfx.at(pos, "toll", 1.2, .7); A.impact(rig.core_at(), Fx.GOLD); A.kit.safe = maxf(A.kit.safe, 6.0)
	for w: Array in waves: w[4].queue_free()
	waves.clear()
func _dying(_dt: float) -> void:
	shake = .2; A.kit.safe = maxf(A.kit.safe, .5); rig.spread = clampf(st / 2.8, 0, 1) * .8
	if leg < 7 and st > .25 + leg * .30: var c: Node3D = stones[leg]; leg += 1; c.pos = c.position * Vector3(1, 0, 1); if c.visible: _smash(c, facing, false); A.kick(Vector3(randf() - .5, 0, randf() - .5) * .35); var p: Vector3 = rig.core_at() + Vector3(randf_range(-3.6, 3.6), randf_range(-1.0, 3.0), randf_range(-.5, 1.0)); A.fx.chips(p, 14, Body.IVORY, 10, facing, .32); A.fx.burst(p, 16, Fx.GOLD, 18); A.power.boom(p, randf_range(1.0, 1.6), 3.0, .5); A.sfx.at(pos, "boom", .8, .8 + leg * .07)
	if fmod(st, .06) < .02: var a := randf() * TAU; A.fx.line(rig.core_at(), rig.core_at() + Vector3(cos(a), sin(a), .3) * randf_range(4, 9), .5, PALE, .18)
	if st >= 2.9: _finish_()
func _finish_() -> void:
	var at: Vector3 = rig.core_at(); gone = true; visible = true; rig.show(); A.fx.wreck(rig, -facing, Vector3.ZERO, Fx.GOLD); visible = false; for H: Dictionary in rig.hands: H.root.visible = false
	A.impact(at, Fx.GOLD); A.slow_t = .9; A.punch = 3.0; A.roll = .05; A.kick(Vector3(.5, 0, .8)); A.rumble(1, 1.0); A.sfx.at(pos, "nova", 1.3, .6); A.sfx.at(pos, "finish", 1.2, .7); A.sfx.at(pos, "twin", 1.1, .8); A.sfx.at(pos, "toll", 1.3, .85); A.fx.light(core.pos, Fx.GOLD, 14, 1.0, 30); A.fx.star(at, 9.0, Fx.WHITE, .4)
	for i in 5: A.fx.later(i * .09, func() -> void: A.fx.ring(Vector3(at.x, 0, at.z + 1.0), 7.0 + i * 7, [Fx.WHITE, Fx.GOLD, TEAL, PALE, Fx.WHITE][i], .6 + i * .1))
	A.fx.chips(at, 70, Body.IVORY, 19, facing, .46); A.fx.chips(at, 50, Fx.GOLD, 17, facing, .34); A.fx.chips(at, 40, Color(.55, .30, .95), 15, facing, .40); A.fx.burst(at, 110, Fx.GOLD, 32, facing, .12, 12); A.fx.puff(at, 30, Color(.80, .66, .98), 10); A.power.boom(at, 3.8, 3.0, 1.1); for i in 9: A.fx.later(.06 + i * .07, func() -> void: A.power.boom(at + Vector3(randf_range(-5, 5), randf_range(-1.4, 3.6), randf_range(-1, 2)), randf_range(1.0, 2.0), 3.0, .6))
	A.fx.pay(Vector3(A.home.x, 0, A.home.z - 6.0), 60); A.fx.pay(Vector3(A.home.x, 0, A.home.z - 6.0), 40, 1); if A.world.look == A.world.THRONE: A.world.dawn = true
	if floor_: floor_.join()
	leave(); A.killed(self)
func leave() -> void:
	for g: Dictionary in grabs: A.fx.drop(g.warn); g.warn = []
	for m: MeshInstance3D in beams + rays: m.visible = false
	for H: Dictionary in rig.hands: H.root.visible = false
	super()

# --- showing it

func show_body(dt: float) -> void:
	if gone: return
	visible = act != "arrive" or st > .05 or idle; shown = move_toward(shown, 1.0 if act != "arrive" or st > 3.4 else 0.0, dt * 1.1); position = pos + (Vector3(randf() - .5, 0, randf() - .5) * .18 if shake > 0 and dt > 0 else Vector3.ZERO); rig.face(facing, dt, 14); var k := _kit() - pos
	rig.open = 1.0 if act in ["shatter", "fallen"] else .6 if stage == 3 else 0.0; rig.high = 1.7 if stage < 3 else 2.4; rig.fallen = 1.0 if act in ["fallen", "shatter"] else 0.0; rig.look = k.normalized() if k.length() > 1 else facing
	if stage == 3: rig.sun = move_toward(rig.sun, 1.0 if act != "fallen" else .45, dt * 2.0) if act != "split" else rig.sun
	rig.glare = lerpf(rig.glare, 1.0 if act in ["rage", "split"] or act == "arrive" and st > 3.4 or attacking() and leg == 0 else .3 if stage > 1 else 0.0, 1 - exp(-dt * 9)); rig.spread = lerpf(rig.spread, 1.0 if act == "split" or act == "rage" and leg > 1 else .35 if stage == 3 else 0.0, 1 - exp(-dt * 5)) if act != "dying" else rig.spread; rig.pose(dt, _shown)
	var c := Color.BLACK
	if act == "fallen": c = Fx.GOLD * (.05 + .05 * sin(now * 9))
	elif act == "dying": c = Fx.GOLD * (.10 + st * .28) * (1.0 if fmod(st, .12) < .07 else .5)
	c.a = 1; rig.tell("pulse", c); if low(): _shine(dt)
	for q: Node3D in stones:
		var u: Dictionary = crown[q.n]; q.visible = visible and u.grow > .02 and u.lost <= 0; if not q.visible: continue
		q.rig._spring(dt); var a: Transform3D = rig.crown(q.n); var m := smoothstep(0, 1, float(u.fly)); var to := Transform3D(Basis(Vector3.UP, now * 2.0 + q.n) * Basis(Vector3.RIGHT, .12), q.pos + Vector3(0, 1.15 + .12 * sin(now * 2.6 + q.n), 0)); var t := a.interpolate_with(to, m); t.origin.y += 2.6 * sin(m * PI); if stage == 3 and act != "dying": t = Transform3D(Basis(Vector3.UP, now * 1.5 * (1 - m)) * t.basis, t.origin)
		q.global_transform = Transform3D(t.basis.scaled(Vector3.ONE * minf(1.12, float(u.grow) * 1.12) * (1.0 + q.rig._flash * .15)), t.origin)
	for i in rays.size():
		rays[i].visible = ray_k > .02; if ray_k <= .02: continue
		var q := _ray(i); var d: Vector3 = (q[1] - q[0]).normalized(); var x := d * 17.0; rays[i].global_transform = Transform3D(Basis(x, Vector3.UP, d.cross(Vector3.UP) * (1.0 if ray_k > .3 else .8)), (q[0] + q[1]) * .5 + Vector3(0, .12, 0)); rays[i].material_override.set_shader_parameter("power", ray_k)
