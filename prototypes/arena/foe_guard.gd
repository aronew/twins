extends "res://foe_boss.gd"
## What the three guards share: Bramble (level 1), Kasa (level 2) and Tatsu (level 4). They are small bosses. Gold means hit me now, and from both sides at once is best.
## They fight on an ordinary island, among its rocks, so everything here works on any shape of ground. They pay like a guard, not like a boss.

var hold := 3.0                             # how long it stays down once you have toppled it
func view() -> Array: return [7.0, 0.0, Vector3(.34, .5, .36), Vector3(0, 0, -.8)]
func pieces() -> Array: return [core]

func _build(arena, kind_: String, at: Vector3, body: Node3D, health: float, wide: float, mid_: float) -> void:
	A = arena; kind = kind_; guard = 1.0; pos = at; home = at; seat = at; r = wide; mid = mid_; give = 0.0; dry = false; full = health * T.v.foe_hp; hp = full; facing = Vector3.BACK; state = MOVE; enough = .26; turn_max = PI
	rig = body; add_child(rig); if A.world.look >= A.world.COURT: rig.rim = Color(.66, .80, 1.0); rig.rim_power = 1.25   # brighter edges where the floor is dark
	rig.build(kind); position = pos; rig.face(facing); rig.plant(); visible = false; A.boss = self; block = [pos, -9.0, true]; A.blocks.append(block)

## Down on the ground, wherever it is now, with room all round it.
func _room(p: Vector3, room: float) -> Vector3:
	p.y = 0
	for i in 40:
		if A.ground(p) < 0: p = p.lerp(Vector3(A.home.x, 0, A.home.z), .12); continue
		var back := Vector3.ZERO; for k in 8: var e := Vector3(cos(TAU * k / 8), 0, sin(TAU * k / 8)) * room; if A.ground(p + e) < 0: back -= e
		if back.length() < .1: break
		p += back.normalized() * .3
	return p
## Is a rock in the way? Its own space does not count.
func _rock(p: Vector3, wide: float) -> Array:
	for b: Array in A.blocks: if not is_same(b, block) and b[1] > 0 and Vector2(p.x - b[0].x, p.z - b[0].z).length() < b[1] + wide: return b
	return []
func _walk_to(to: Vector3, speed: float, dt: float, room := 1.6) -> void:
	var v := (to - pos) * Vector3(1, 0, 1); if v.length() < .2: return
	v = v.limit_length(1.0) * speed * T.v.foe_speed; var p: Vector3 = pos + v * dt; var b := _rock(p, r * .8); if b.size(): var o: Vector3 = p - b[0]; o.y = 0; p = b[0] + o.normalized() * (float(b[1]) + r * .8); p.y = 0
	var q := _room(p, room); pos = p if q.distance_to(p) < .05 else pos.lerp(q, minf(1, dt * 5)); _shown = v
func _next_of(list: Array) -> void:
	if has_meta("only"): list = [get_meta("only")]   # for checks and the showreel
	_begin_(list[order % list.size()]); order += 1
func _over(t: float) -> void: cool = t * (1.0 if not angry else .75) * (float(T.v.boss_rest) if A.quick() else 1.0); _begin_("walk")
func _slide(p: Vector3) -> void: seat = seat.lerp(Vector3(p.x, 0, p.z), .02)   # the camera follows it slowly

## Gold: hit it now.
func _open_up(t: float) -> void: open_t = t; both = 0; took = 0; beaten = false; A.shots.clear_near(pos, 5.0); A.sfx.at(pos, "wave", .6, 1.6); A.fx.ring(Vector3(pos.x, 0, pos.z), r + 1.6, Fx.GOLD, .4); A.fx.light(Vector3(pos.x, 0, pos.z) + facing, Fx.GOLD, 4, .35, 8)
func _topple() -> void:
	beaten = false; both = 0; took = 0; open_t = 0; A.fx.drop(warned); warned = []; _begin_("fallen"); quiet = hold + 1.2; A.shots.theirs.clear(); A.sfx.at(pos, "crack", 1.0, .75); A.sfx.at(pos, "finish", .8, .95); A.slow_t = .22; A.punch = 1.5; A.kick(Vector3(.2, 0, .3)); A.rumble(.9, .3); A.impact(rig.core_at(), Fx.GOLD); A.fx.ring(pos, 5.5, Fx.GOLD, .45); A.fx.burst(rig.core_at(), 32, Fx.GOLD, 19, facing, .08); A.score(3); A.did("topple", pos)
	if A.mode != "test": A.hud.say("It is down" if kind != "kasa" else "He is down", ("All of it is soft now" if kind != "kasa" else "Give him everything") if not A.met.has("tempest_down") else ""); A.met["tempest_down"] = true

func _die_now() -> void:
	if act == "dying": return
	open_t = 0; A.fx.drop(warned); warned = []; _begin_("dying"); A.shots.theirs.clear(); A.slow_t = .4; A.freeze(.1, true); A.sfx.at(pos, kind, 1.0, .85); A.sfx.at(pos, "finish", 1.0, 1.0); A.impact(rig.core_at(), Fx.GOLD); A.kit.safe = maxf(A.kit.safe, 3.0)
## Small bursts all over it, then one big one.
func _dying(long_: float, bits: Color) -> void:
	shake = .2; if st > leg * .15 and st < long_ - .1: leg += 1; var p := center() + Vector3(randf_range(-1, 1), randf_range(-.6, 1.0), randf_range(-1, 1)) * r; A.power.boom(p, randf_range(.7, 1.2), 3.0, .5); A.fx.chips(p, 6, bits, 8, Vector3.ZERO, .22); A.fx.burst(p, 10, Fx.GOLD, 15); A.kick(Vector3(randf() - .5, 0, randf() - .5) * .22); A.sfx.at(pos, "pop", .85, .8 + leg * .06, .05, .02)
	if st >= long_: _finish_(bits)
func _finish_(bits: Color) -> void:
	var at := center(); gone = true; visible = true; rig.show(); A.fx.wreck(rig, -facing, Vector3.ZERO, Fx.GOLD); visible = false; A.impact(at, Fx.GOLD); A.slow_t = .6; A.punch = 2.2; A.roll = .03; A.kick(Vector3(.3, 0, .5)); A.rumble(1, .5); A.sfx.at(pos, "nova", 1.0, 1.0); A.sfx.at(pos, "finish", 1.1, .9); A.fx.light(pos, Fx.GOLD, 10, .5, 16); A.fx.cracks(pos, 6, Fx.GOLD, 2.4)
	for i in 2: A.fx.ring(pos, 6.0 + i * 5, [Fx.WHITE, Fx.GOLD][i], .42 + i * .12)
	A.fx.chips(at, 50, bits, 14, Vector3.ZERO, .34); A.fx.burst(at, 60, Fx.GOLD, 25, Vector3.ZERO, .11, 10); A.power.boom(at, 2.6, 3.0, .9); for i in 5: A.fx.later(.06 + i * .06, func() -> void: A.power.boom(at + Vector3(randf_range(-2.2, 2.2), randf_range(-.8, 1.6), randf_range(-1.6, 2)), randf_range(.8, 1.4), 3.0, .6))
	A.fx.pay(Vector3(pos.x, 0, pos.z) + facing, 55); leave(); A.killed(self)

## What every one of them shows: how much longer it is open, how often you hit it from both sides, and the colour of its anger.
func _show(dt: float) -> bool:
	if gone: return false
	visible = act != "arrive" or st > .1 or idle; shown = move_toward(shown, 1.0 if act != "arrive" or st > .9 else 0.0, dt * 1.6); position = pos + (Vector3(randf() - .5, 0, randf() - .5) * .14 if shake > 0 and dt > 0 else Vector3.ZERO); rig.face(facing, dt, 16); var k := _kit() - pos; k.y = 0
	rig.open = 1.0 if hot_core() else 0.0; rig.lights = 5 if act == "fallen" else mini(5, both) if open_t > 0 else 0; rig.look = k.normalized() if k.length() > 1 else facing; if hot_core(): _shine(dt)
	for w: Array in waves:
		var m: MeshInstance3D = w[4]; var s: float = w[1] + .8; m.global_transform = Transform3D(Basis().scaled(Vector3(s, 1, s)), Vector3(w[0].x, .06, w[0].z)); m.material_override.set_shader_parameter("ring", Vector4(w[0].x, w[0].z, w[1], 0)); if dt > 0: for i in 3: var a := randf() * TAU; var p: Vector3 = w[0] + Vector3(cos(a), 0, sin(a)) * w[1]; if A.ground(p) >= 0: A.fx.bits.append([p + Vector3(0, .1, 0), Vector3(cos(a) * 5, randf_range(3, 7), sin(a) * 5), Fx.PINK, 0.0, randf_range(.18, .34), .06, 0, randf()])
	return true
func _mood(alarm: float) -> void:
	var c := Fx.PINK * (.10 + .30 * alarm * alarm) if alarm > 0 else Fx.GOLD * (.10 + .08 * sin(now * 9)) if act == "fallen" else Fx.GOLD * (.15 + st * .35) * (1.0 if fmod(st, .12) < .07 else .5) if act == "dying" else Color.BLACK
	c.a = 1; rig.tell("pulse", c); rig.eye.set_shader_parameter("color", Color(.25, .22, .30) if act == "fallen" else Fx.PINK if alarm > 0 else Color(1, .50, .08))
