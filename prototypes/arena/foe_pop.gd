extends "res://foe.gd"
## Pop Spore. It drifts up to you, swells, and bursts. Any blow lights it instead of killing it, and sends it flying: into its friends, if you aim well.

const REACH := 2.4; const BLAST := 110.0
var lit := 0.0; var yours := false; var by := "kit"

func attacking() -> bool: return state == WARN and lit <= 0
func light() -> bool: return lit <= 0

## Out of health: not dead yet, but on its way.
func die(dir: Vector3, how: String, who := "kit") -> void:
	if gone: return
	if how == "ring" or how == "burst": super(dir, how, who); return
	hp = 1; var hit := how in ["cut", "slash", "loaded", "slam", "twincut", "kick"]
	if lit <= 0: lit = .60 if hit else .16; A.sfx.at(pos, "warn", .7, 2.0); A.fx.star(center(), 1.0, Fx.WHITE, .1); A.did("lit", pos)
	elif not hit: return
	yours = true; by = who if who == "echo" else "kit"; _calm(); state = MOVE; stunned = 0; dazed = 0; vy = 0; pos.y = 0; spiked = false; ball = {}
	if hit and who == "echo":   # Echo never sends one your way
		dir = pos - A.kit.pos; var near_ := 7.0
		for f: Node3D in A.foes: if f != self and not f.gone and not f.waiting() and f.pos.distance_to(pos) < near_: near_ = f.pos.distance_to(pos); dir = f.pos - pos
	if hit: vel = _toward_a_friend(Vector3(dir.x, 0, dir.z).normalized()) * 19.0; A.fx.line(center() - vel * .05, center() + vel * .04, .5, Fx.CYAN, .2, 7)
	else: vel = Vector3.ZERO

func step(dt: float) -> void:
	if lit <= 0 or gone: super(dt); return
	st += dt; lit -= dt; var to := pos + vel * dt; stunt += dt * 14; hop = move_toward(hop, .35 if vel.length() > 1 else 0.0, dt * 4)
	for f: Node3D in A.foes:
		if f != self and not f.gone and not f.waiting() and Vector2(f.pos.x - to.x, f.pos.z - to.z).length() < r + f.r + .1: pos = to; burst(); return
	if lit <= 0 or A.ground(to) < 0 or A.push_out(to, r * .8).distance_to(to) > .02: burst(); return
	pos = to; if randf() < dt * 40: A.fx.burst(center(), 1, Fx.CYAN, 4, -vel.normalized(), .06)

func _think(dt: float) -> void:
	var d: Vector3 = A.fam.prey(self) - pos; d.y = 0; var far := d.length(); var to := d.normalized() if far > .01 else facing; wait -= dt; _shown = Vector3.ZERO
	match state:
		MOVE:
			_turn(to, dt, 8)
			if A.ground(pos) == A.ground(A.kit.last_safe): _go(to + to.cross(Vector3.UP) * orbit * sin(A.clock * 2.0 + orbit) * .5, dt)
			if wait <= 0 and far < 1.9 and A.may_attack(self): _begin(.85); warned = A.fx.warn_circle(pos, REACH, .85 * T.v.warn)
		WARN: if st >= wait_for: warned = []; burst()
		_: if st > .3: state = MOVE; st = 0

func burst() -> void:
	if gone: return
	var at := Vector3(pos.x, 0, pos.z); var c: Color = Fx.PINK if not yours else A.echo.HUE if by == "echo" else Fx.CYAN; var mid_ := center()
	A.cut_plane = Vector3.ZERO; super.die(Vector3.UP, "burst", by); A.fx.ring(at, REACH * 1.2, c, .30); A.fx.star(mid_, 2.2, Fx.WHITE, .12); A.fx.burst(mid_, 22, c, 16, Vector3.ZERO, .08); A.fx.cracks(at, REACH * .8, c, .9); A.fx.light(at, c, 4, .16); A.sfx.at(pos, "boom", .7, 1.5, .08, .03); A.kick(Vector3(0, 0, .16))
	if yours: A.power.boom(mid_, 1.7, 1.0 if by == "echo" else 2.0, .5)
	else:
		if at.distance_to(Vector3(A.kit.pos.x, 0, A.kit.pos.z)) < REACH + .1 and A.kit.pos.y < .7: A.kit.hurt(at)
		if A.run_.hard() >= 2: for i in 6: A.shots.foe_fire(at + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6) * .5, Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6), false, .8)
	var n := 0
	for f: Node3D in A.near(at, REACH + .4):
		var d: Vector3 = f.pos - at; d.y = 0; d = d.normalized() if d.length() > .05 else Vector3.RIGHT
		if f.hurt(BLAST, "bowl", at, "bowl"): n += 1
		if not f.gone: f.push(d * 9); f.stun(.4); f.launch(5.0)
	if n and yours: A.score(n); A.did("popped", at); A.punch = maxf(A.punch, .4)

func show_body(dt: float) -> void:
	super(dt)
	if gone or waiting(): return
	var k := clampf(st / maxf(wait_for, .01), 0, 1) if state == WARN else 0.0; rig.scale = Vector3.ONE * (1.0 + (.42 * k * k + .05 * sin(A.clock * 40) * k if lit <= 0 else .16 + .06 * sin(A.clock * 60)))
	if lit > 0: rig.tell("pulse", (A.echo.HUE if by == "echo" else Fx.CYAN) * (.7 + .4 * sin(A.clock * 50))); rig.body.rotation.x = -stunt
