extends "res://foe.gd"
## Burrower. It hunts under the floor: you see the ground heave. It stops, a circle fills, and it comes up. So keep moving. Then it is out of breath and yours. A slam on the floor digs it out early.

const REACH := 2.05
var under := false; var mound: Node3D; var rocks := Rig.new(); var step_t := 0.0; var lost := 0.0

func setup(arena, kind_: String, at: Vector3, guard_ := 0.0) -> void:
	super(arena, kind_, at, guard_); wait = .7; add_child(rocks); mound = rocks; mound.visible = false; rocks.rim = rig.rim; rocks.rim_power = rig.rim_power; rocks.furrow()

func waiting() -> bool: return state == ARRIVE or under
func waiting_no_more() -> void: under = false; super()
func airborne() -> bool: return up() and not under

func _dig() -> void:
	if tangled > 0 or ball.size(): return
	under = true; state = MOVE; st = 0; marks = 0; lost = 0; A.fx.puff(pos, 9); A.fx.chips(pos, 8, LOOKS.mole[2], 6); A.fx.cracks(pos, 1.3, AMBER, 1.0); A.sfx.at(pos, "dig", .7)

## Dug out by a blast on the floor.
func tremor(p: Vector3, reach: float) -> void:
	if not under or gone or Vector2(p.x - pos.x, p.z - pos.z).length() > reach + r: return
	under = false; _calm(); state = MOVE; st = 0; wait = 2.6; daze(1.7); A.sfx.at(pos, "crack", .8, 1.2); A.fx.chips(pos, 14, LOOKS.mole[2], 9); A.did("dug", pos)

func _think(dt: float) -> void:
	var d: Vector3 = A.fam.prey(self) - pos; d.y = 0; var far := d.length(); var to := d.normalized() if far > .01 else facing; wait -= dt; _shown = Vector3.ZERO; var same: bool = A.ground(pos) == A.ground(A.kit.last_safe)
	match state:
		MOVE:
			if not under:
				_turn(to, dt, 3); _go(-to * .25 if far < 4 else Vector3.ZERO, dt)
				if wait <= 0: _dig()
				return
			if not same:   # you are on another piece of ground: it goes deep, and comes up there
				lost += dt
				if lost > .8: lost = 0; pos = _by_you(to); A.fx.puff(pos, 6)
				return
			_turn(to, dt, 9); _go(facing * minf(1, st * 3), dt); step_t -= dt
			if step_t <= 0: step_t = .11; A.fx.puff(pos, 2, Color(.70, .62, .62), 2.0); A.fx.chips(pos, 2, Color(.36, .32, .42), 4, Vector3.ZERO, .13); A.fx.cracks(pos, .75, AMBER, .8); A.sfx.at(pos, "dig", .18, 1.4, .2, .09)
			if st > .5 and (far < 1.2 or st > 2.6 and far < 4 or st > 4.2) and A.may_attack(self): _begin(.80); warned = A.fx.warn_circle(pos, REACH, .80 * A.warning())
		WARN:
			if st >= wait_for:
				state = STRIKE; st = 0; warned = []; under = false; facing = to; again += 1
				A.fx.chips(pos, 18, Color(.36, .32, .42), 10, Vector3.ZERO, .24); A.fx.puff(pos, 14, Color(.80, .74, .74), 6); A.fx.cracks(pos, REACH, Fx.PINK, 1.2); A.fx.ring(pos, REACH * 1.15, Fx.PINK, .26); A.sfx.at(pos, "slam", .8, 1.25); A.kick(Vector3(0, 0, .22)); rig.squash(1); _touch(REACH - r - .2)
				if A.run_.hard() >= 2: for i in 6: _spit(facing.rotated(Vector3.UP, TAU * (i + .5) / 6), false)
		STRIKE:
			hop = 1.7 * sin(minf(1, st / .40) * PI)
			if st > .40:
				hop = 0; A.fx.puff(pos, 5); rig.squash(.8); _rest(2.2)
				if A.run_.hard() >= 3 and again % 2 == 1: wait = .5   # later on it goes straight back down for more
		REST:
			_turn(to, dt, 3)
			if st > .2: state = MOVE; st = 0

## A place on the ground you stand on, some way off if there is room.
func _by_you(to: Vector3) -> Vector3:
	var k := Vector3(A.kit.last_safe.x, 0, A.kit.last_safe.z); var g: int = A.ground(k)
	for far: float in [4.5, 3.0, 1.8]: for i in 8: var p: Vector3 = A.push_out(k - to.rotated(Vector3.UP, TAU * i / 8) * far, .8); if A.ground(p) == g: return p
	return k

func show_body(dt: float) -> void:
	var idle_ := 1.0 if state != MOVE or wait > .5 else 9.0   # the drill runs up before it goes down, and slows once it is out of breath
	rig.haste = lerpf(rig.haste, 0.0 if dazed > 0 or stunned > 0 else 16.0 if state == STRIKE else idle_, 1.0 - exp(-dt * 6.0)); super(dt)
	if gone: return
	if state == ARRIVE: return
	visible = true; rig.visible = not under; mound.visible = under
	if state == STRIKE and st < .40:   # out of the ground nose first, arms wide, and down on all fours
		var t := st / .40; rig.body.rotation.x += lerpf(1.15, -.30, t)
		for w: Array in rig.wings: (w[0] as Node3D).rotation.z += float(w[1]) * .75 * sin(t * PI)
	if not under: return
	position = pos; var k := clampf(st / maxf(wait_for, .01), 0, 1) if state == WARN else 0.0; var s := minf(1, st * 5 if state == MOVE else 1.0) * (1.0 + k * .30)
	mound.position.y = -.10 + .07 * absf(sin(A.clock * 17)) + k * .10; mound.rotation = Vector3(sin(A.clock * 23) * .07, 0, cos(A.clock * 19) * .07); mound.scale = Vector3(s, s * (1 + k * .35), s); rocks.body.rotate_y(dt * (1.0 + k * 9))
	rocks.haste = 10.0 + 14.0 * k; rocks.roll_wheels(dt); rocks.head.position.y = .06 + .30 * k; rocks.head.rotation = Vector3(facing.z, 0, -facing.x) * (.42 if state == MOVE else 0.0)   # the drill leans the way it goes, and stands up straight when it stops
	rocks.eye.set_shader_parameter("color", Fx.PINK if state == WARN else AMBER); rocks.tell("pulse", Fx.PINK * k * .9 if state == WARN and fmod(st, .1) < .06 else Color.BLACK)
