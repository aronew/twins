extends "res://foe.gd"
## Gauntlet. A hand of old armour that hangs over you, follows, and comes down. Up there hardly anything gets through its plates. After a slam its fingers are stuck in the floor, and that is your moment.
## Whoever stands under it is flattened, its friends too.

const HIGH := 2.5; const REACH := 2.25; const FALL := .13; const CLENCH := .45
var aloft := true; var goal := Vector3.ZERO; var twice := false; var first := true; var felled := false

func airborne() -> bool: return up() and not aloft
func light() -> bool: return false
func lift() -> void: pass
func hang(_t: float) -> void: pass
func shut() -> bool: return aloft and pos.y > 1.0
## Once it clenches for the slam it shows a glint of gold. From then on it can be smashed out of the air, and lies there for long.
func ripe() -> bool: return not aloft or state == WARN and st >= wait_for * CLENCH
func spike(_land: Vector3, dmg := 80.0) -> void:
	if not ripe(): hurt(dmg, "cut", pos + Vector3.UP, "kit"); return
	if hurt(dmg * 1.5, "slam", pos + Vector3.UP, "kit") and not gone: felled = true; daze(1.9); felled = false; A.did("felled", pos)
## Nothing small brings it down.
func daze(t: float) -> void:
	if shut() and not felled: return
	if aloft: aloft = false; vy = -6 if pos.y > .1 else 0.0
	super(t)
func hurt(dmg: float, how: String, from_: Vector3, who: String) -> bool:
	if shut() and not gone and not waiting() and not how in HEAVY:
		dmg *= .20
		if ping <= 0 and not how in QUIET: ping = .10; A.sfx.at(pos, "hard", 1.0, .8, .06, .05); A.fx.star(center() + (from_ - pos).normalized() * r, .7, Fx.WHITE, .07); A.fx.burst(center(), 3, Fx.GOLD, 9, Vector3.ZERO, .05)
	return super(dmg, how, from_, who)

func _physics(dt: float) -> void:
	if not aloft: super(dt); return
	vel = vel.move_toward(Vector3.ZERO, vel.length() * dt * 6.0 + dt); pos += Vector3(vel.x, 0, vel.z) * dt; if state == STRIKE: return
	var want := HIGH + sin(A.clock * 2.0 + orbit) * .12; if state == WARN: want = HIGH + .6 * clampf(st / wait_for * 1.6, 0, 1)
	pos.y = lerpf(pos.y, want, 1.0 - exp(-dt * (9.0 if state == WARN else 4.0)))

## It flies, so no edge stops it.
func _go(want: Vector3, dt: float) -> void:
	for f: Node3D in A.foes: if f != self and not f.gone and f.kind == "fist": var d: Vector3 = pos - f.pos; d.y = 0; if d.length() < 3.4 and d.length() > .01: want += d.normalized() * .9
	var v: Vector3 = want.limit_length(1.2) * pace * T.v.foe_speed * (.22 if tangled > 0 else 1.0); pos += v * dt; _shown = v
func _stand(dt: float) -> void: aloft = true; var d: Vector3 = home - pos; d.y = 0; _go(d.limit_length(1) * (.6 if d.length() > .3 else 0.0), dt); _turn(A.kit.pos - pos, dt, 3.0)

func _think(dt: float) -> void:
	aloft = true; if first: first = false; wait = minf(wait, .25)   # it comes for you at once
	var d: Vector3 = A.fam.prey(self) - pos; d.y = 0; var far := d.length(); var to := d.normalized() if far > .6 else facing; wait -= dt; _shown = Vector3.ZERO
	match state:
		MOVE:
			_turn(to, dt, 4); _go(d.limit_length(1) * (1.0 if wait <= .4 else .45), dt)
			if wait <= 0 and far < 2.2 and pos.y > 1.9 and A.may_attack(self): turn += 1; twice = turn % 3 == 0; _over(.85)
		WARN:
			if st < wait_for * .55: goal = _near_kit(); if warned.size() and is_instance_valid(warned[0]): warned[0].position = Vector3(goal.x, .05, goal.z)
			var p := pos.lerp(Vector3(goal.x, pos.y, goal.z), 1.0 - exp(-dt * 11)); pos = Vector3(p.x, pos.y, p.z)
			if st >= wait_for * CLENCH and st - dt < wait_for * CLENCH: A.fx.star(center() + Vector3(0, .2, 0), 2.2, Fx.GOLD, .20); A.fx.ring(center(), 1.3, Fx.GOLD, .22); rig.flash(1.0, Fx.GOLD); A.sfx.at(pos, "full", .7, 1.3)
			if st >= wait_for: state = STRIKE; st = 0; warned = []; hop_from = pos; A.sfx.at(pos, "hurl", .9, .6)
		STRIKE:
			var k := clampf(st / FALL, 0, 1); pos = hop_from.lerp(goal, k * k); if k >= 1: _slam()
		REST: if st > .3: state = MOVE; st = 0

func _over(t: float) -> void: goal = _near_kit(); _begin(t); warned = A.fx.warn_circle(goal, REACH, (t + FALL) * T.v.warn); A.sfx.at(pos, "draw", .4, .6)

func _slam() -> void:
	pos = goal; rig.squash(1); A.fx.cracks(pos, REACH * 1.35, Fx.CORAL, 1.4); A.fx.ring(pos, REACH * 1.5, Fx.PINK, .3); A.fx.puff(pos, 16, Color(.90, .88, .98), 8); A.fx.chips(pos, 12, Color(.42, .44, .58), 8, Vector3.ZERO, .2); A.sfx.at(pos, "slam", 1.0, .75); A.sfx.at(pos, "kick", .8, .6); A.kick(Vector3(0, 0, .45)); A.rumble(.8, .18); A.freeze(.03)
	var k := Vector2(A.kit.pos.x - pos.x, A.kit.pos.z - pos.z).length(); if k < REACH and A.kit.pos.y < .7: A.kit.hurt(pos)
	var flat := 0
	for f: Node3D in A.near(pos, REACH - .3):
		if f == self or f.up(): continue
		flat += 1; var out: Vector3 = f.pos - pos; out.y = 0; f.hurt(150, "bowl", pos, "bowl"); A.fx.star(f.center(), 1.4, Fx.GOLD, .12); if f.gone: continue
		f.push(out.normalized() * 8); f.launch(7); f.popped = true
	if flat > 0: A.did("flattened", pos); A.score(flat)
	if twice: twice = false; pos.y = 1.4; _over(.62); return   # up again at once, and down on you a second time
	daze(2.0); wait = randf_range(1.2, 1.9); state = MOVE; st = 0

func show_body(dt: float) -> void:
	super(dt); if gone or waiting(): return
	rig.curl = 1.0 if state == WARN or state == STRIKE else .72 if dazed > 0 else .18 + .08 * sin(A.clock * 2.4 + orbit)
	rig.body.rotation.x += -.10 if dazed > 0 else .16 if state == MOVE else 0.0
