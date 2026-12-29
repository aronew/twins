extends "res://foe.gd"
## Paper Kite. It flies, out over the edge if it likes, and swoops down a lane at you. Shoot it out of the air, or dash and smash it down. A blow stops the swoop. After one it hangs low for a moment.

const HIGH := 1.75
var aloft := true; var low := 0.0; var trail := 0.0

func airborne() -> bool: return up() and not aloft
func _down() -> void: if aloft: aloft = false; vy = 0; hop = 0
func launch(v: float) -> bool: _down(); return super(v * .7)
func spike(land: Vector3, dmg := 80.0) -> void: _down(); super(land, dmg)
func daze(t: float) -> void:
	if aloft: A.sfx.at(pos, "fall", .5, 1.6); A.did("shot_down", pos)
	_down(); super(t)
func hang(t: float) -> void:
	if aloft: stunned = maxf(stunned, t); _calm()
	else: super(t)
func lift() -> void: if not aloft: super()

func _physics(dt: float) -> void:
	if not aloft: super(dt); return
	vel = vel.move_toward(Vector3.ZERO, vel.length() * dt * 5.0 + dt); pos += Vector3(vel.x, 0, vel.z) * dt
	var want := HIGH + sin(A.clock * 2.3 + orbit) * .16 if low <= 0 else .75; if state == WARN: want = HIGH + .7
	if state == STRIKE: want = .40
	low -= dt; pos.y = lerpf(pos.y, want, 1.0 - exp(-dt * (16.0 if state == STRIKE else 5.0)))

## It flies: no edge stops it, but it never goes far from you.
func _go(want: Vector3, dt: float) -> void:
	for f: Node3D in A.foes: if f != self and not f.gone and f.kind == "kite": var d: Vector3 = pos - f.pos; d.y = 0; if d.length() < 2.4 and d.length() > .01: want += d.normalized() * .8
	var v: Vector3 = want.limit_length(1.2) * pace * T.v.foe_speed * (.22 if tangled > 0 else 1.0); pos += v * dt; _shown = v

func _stand(dt: float) -> void: aloft = true; var d: Vector3 = home - pos; d.y = 0; _go(d.limit_length(1) * (.6 if d.length() > .3 else 0.0), dt); _turn(A.kit.pos - pos, dt, 3.0)

func _think(dt: float) -> void:
	aloft = true; var d: Vector3 = A.fam.prey(self) - pos; d.y = 0; var far := d.length(); var to := d.normalized() if far > .01 else facing; wait -= dt; _shown = Vector3.ZERO
	match state:
		MOVE:
			if low > 0: _turn(to, dt, 2); _go(facing * .15, dt); return
			var goal: Vector3 = A.fam.prey(self) - to.rotated(Vector3.UP, orbit * .7) * 6.8; goal.y = pos.y; var go := goal - pos; _go(go.limit_length(1), dt); _turn(go if go.length() > 1.5 else to, dt, 5)
			if wait <= 0 and far > 3.5 and far < 11 and A.may_attack(self): facing = to; _begin(.85); warned = A.fx.warn_lane(pos * Vector3(1, 0, 1), to, 12.5, 1.7, .85 * A.warning()); A.sfx.at(pos, "draw", .35, 1.7)
		WARN: if st >= wait_for: state = STRIKE; st = 0; warned = []; aim = facing; A.sfx.at(pos, "dash", .8, 1.3)
		STRIKE:
			pos += aim * 21.0 * dt; _shown = aim * 12; trail -= dt; if st > .05: _touch(.42)
			if trail <= 0: trail = .03; A.fx.line(center() - aim * 1.8, center(), 1.0, Fx.PINK, .16, 7)
			if st > .58:
				if A.run_.hard() >= 4 and again < 1: again += 1; facing = to; _begin(.55); warned = A.fx.warn_lane(pos * Vector3(1, 0, 1), to, 12.5, 1.7, .55 * A.warning())
				else: again = 0; low = 1.5; _rest(randf_range(2.4, 3.4))
		REST: _go(aim * maxf(0, 1.0 - st * 3), dt); if st > .35: state = MOVE; st = 0

func show_body(dt: float) -> void:
	super(dt); if gone or waiting(): return
	var bank := .0 if state != MOVE else orbit * .30 * clampf(_shown.length() / 4.0, 0, 1); var dip := -.55 if state == STRIKE else .5 if state == WARN else -.12
	if aloft: rig.body.rotation += Vector3(dip * (.4 if state == STRIKE else 1.0), 0, bank)
