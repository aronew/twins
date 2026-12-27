extends Node3D
## One enemy. Three kinds: mite (small, bites), beetle (fans of bullets), shell (armoured front, charges).

const T := preload("res://tune.gd"); const Rig := preload("res://rig.gd"); const Fx := preload("res://fx.gd")
const KINDS := {"mite": [60.0, .42, 4.6, 1.0], "beetle": [180.0, .75, 2.6, .75], "shell": [500.0, 1.15, 1.7, .16]}   # health, size, speed, how easily it is pushed
enum {ARRIVE, MOVE, WARN, STRIKE, REST, FALLING}
var A
var rig: Node3D; var kind := "mite"; var pos := Vector3.ZERO; var vel := Vector3.ZERO; var vy := 0.0
var hp := 60.0; var full := 60.0; var r := .42; var give := 1.0
var state := ARRIVE; var st := 0.0; var wait := 1.0; var facing := Vector3.LEFT; var aim := Vector3.LEFT; var turn := 0; var shots_left := 0; var orbit := 1.0
var gone := false; var idle := false; var turret := false; var home := Vector3.ZERO; var armour := false
var gun_in := 0.0; var dazed := 0.0; var flash := 0.0; var stunned := 0.0; var air_t := 0.0; var air_hits := 0; var spiked := false; var spike_dmg := 80.0
var seen := {}          # who hit it last, when, and from where: this is how a Crossfire is spotted
var marks := 0; var mark_t := 0.0; var tangled := 0.0; var ball := {}; var bump := 0.0; var popped := false; var warned: Array = []
var stars: Node3D; var loop: MeshInstance3D

func setup(arena, kind_: String, at: Vector3) -> void:
	A = arena; kind = kind_; pos = at; home = at; var k: Array = KINDS[kind]; full = k[0] * T.v.foe_hp; hp = full; r = k[1]; give = k[3]; armour = kind == "shell"
	rig = Rig.new(); add_child(rig); rig.build(kind); wait = randf_range(.5, 1.6); orbit = 1.0 if randf() < .5 else -1.0; visible = false; position = pos
	stars = Node3D.new(); add_child(stars); stars.position.y = 1.0 + r * 1.35; stars.visible = false
	for i in 3: var s := MeshInstance3D.new(); s.mesh = Rig.box(.17, .17, .17); s.material_override = Rig.paint(Color(1, .84, .25)); s.position = Vector3(cos(i * TAU / 3), 0, sin(i * TAU / 3)) * (r * .75 + .1); s.rotation = Vector3(.7, .7, 0); stars.add_child(s)
	loop = MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = r * 1.02; tm.outer_radius = r * 1.18; loop.mesh = tm; loop.material_override = Rig.see_through(Color(.2, .95, 1, .9)); loop.position.y = r * .8; loop.visible = false; add_child(loop)
	A.fx.ring(pos, r * 2.2, Fx.VIOLET, .55)

func waiting() -> bool: return state == ARRIVE
func up() -> bool: return pos.y > .3
func light() -> bool: return kind != "shell" or dazed > 0
func attacking() -> bool: return state == WARN or state == STRIKE
func center() -> Vector3: return pos + Vector3(0, r * .9, 0)

# --- being hit

## how: shot, loaded, cut, slash, slam, mark, bowl, thread, kick, twin. from: where the blow came from. who: kit or echo.
func hurt(dmg: float, how: String, from: Vector3, who: String) -> bool:
	if gone or waiting() or state == FALLING: return false
	var to_it := from - pos; to_it.y = 0
	if armour and how in ["shot", "loaded", "cut"] and dazed <= 0 and to_it.length() > .01 and facing.dot(to_it.normalized()) > .30:
		A.sfx.play("clang", .7, 1.0, .08, .05); A.fx.burst(center() + facing * r, 3, Color(1, 1, .85), 5, facing); rig.squash(.25)
		_cross(who, to_it)   # the shield still takes the crossfire: that is what cracks it
		return false
	var blade := how in ["cut", "slash", "mark"]
	if blade and dazed > 0: dmg *= T.v.daze_cut; A.score(.3)
	if _cross(who, to_it): dmg *= T.v.cross_dmg
	A.count(how, who, minf(dmg, hp)); hp -= dmg; heavy = how != "shot" and how != "thread"; flash = .07 if heavy else .035; rig.squash(.55 if blade or how == "slam" else .25)
	if hp <= 0: die((-to_it).normalized() if to_it.length() > .01 else facing, how); return true
	if how == "shot" or how == "loaded":
		gun_in += dmg
		if gun_in >= T.v.daze_at * full and dazed <= 0: daze(T.v.daze_time); A.did("daze", pos)
	return true

func _cross(who: String, to_it: Vector3) -> bool:
	if who != "kit" and who != "echo" or to_it.length() < .01: return false
	var now: float = A.clock; seen[who] = [now, to_it.normalized()]; var other: Array = seen.get("echo" if who == "kit" else "kit", [])
	if other.is_empty() or now - other[0] > .3: return false
	if A.style != "encore" and rad_to_deg(to_it.normalized().angle_to(other[1])) < T.v.cross_angle: return false
	A.crossed(self)
	if armour: crack()
	return true

func crack() -> void:
	armour = false; rig.plate.visible = false; A.fx.burst(center() + facing * r, 18, Color(.85, .9, 1), 9, facing, .22); A.sfx.play("crack"); A.call_out("ARMOUR CRACKED", pos, Fx.GOLD); daze(T.v.daze_time); A.freeze(.05)

func daze(t: float) -> void:
	dazed = maxf(dazed, t); gun_in = 0; _calm(); A.sfx.play("daze", .8, 1.0, .02, .08)

func _calm() -> void:
	A.fx.drop(warned); warned = []; shots_left = 0
	if state == WARN or state == STRIKE: state = REST; st = 0; wait = .5

func stun(t: float) -> void:
	stunned = maxf(stunned, t)
	if kind == "mite": _calm()

func push(v: Vector3) -> void: vel += v * give * (1.6 if up() else 1.0) * (2.2 if kind == "shell" and dazed > 0 else 1.0)

## A charged shot: a shove on the ground, a pinball in the air.
func fling(v: Vector3) -> void:
	if up() and popped and light(): vel = v.normalized() * maxf(v.length() * 1.5, 12)
	elif up(): push(v * .12)
	else: push(v)

func launch(v: float) -> bool:
	if gone or not light(): return false
	_calm(); vy = v * (.8 if kind == "shell" else 1.0); pos.y = maxf(pos.y, .05); air_t = 0; air_hits = 0; return true

func hang(t: float) -> void: vy = maxf(vy, 1.5); stunned = maxf(stunned, t)

func lift() -> void:
	if not up() or spiked: return
	air_hits += 1
	if air_t < 3.2 and T.v.juggle > 0: vy = maxf(vy, T.v.juggle * clampf(2.6 - pos.y, 0, 1))   # the higher it is, the less a shot lifts: it hovers near 2 m
	if air_hits == 4: A.did("juggle", pos)

func spike(land: Vector3, dmg := 80.0) -> void:
	spiked = true; spike_dmg = dmg; vy = -26; var d := land - pos; d.y = 0; vel = d / maxf(pos.y / 26.0, .06); vel = vel.limit_length(45); ball = {}

func mark() -> void:
	if A.style == "dance" and not gone: marks = mini(3, marks + 1); mark_t = 8.0; A.sfx.play("mark", .7, 1.0 + marks * .12)

func tangle() -> void:
	if gone or waiting() or tangled > 0 and tangled > 2.0 or up(): return
	if tangled <= 0: A.sfx.play("mark", .7, .8); A.fx.star(center(), .7)
	tangled = 2.6; stunned = maxf(stunned, .15)

func die(dir: Vector3, how: String) -> void:
	if gone: return
	gone = true; _calm(); visible = false; var c := Color(.24, .40, .66) if kind == "mite" else Color(.50, .24, .52) if kind == "beetle" else Color(.30, .38, .58)
	if how != "ring":
		var n := 7 if kind == "mite" else 14 if kind == "beetle" else 26
		A.fx.burst(center(), n, c, 8, dir, .16 + r * .16, 7); A.fx.burst(center(), int(n * .5), c.lightened(.5), 9, dir, .10, 7); A.fx.star(center(), .9 + r * 1.1, Fx.WHITE, .12); A.fx.ring(pos, .8 + r * 1.6); A.fx.pay(pos, 2 if kind == "mite" else 5 if kind == "beetle" else 12)
	A.sfx.play("pop", 1.0, 1.35 if kind == "mite" else 1.0 if kind == "beetle" else .7, .08, .02); A.freeze(.05 if kind != "mite" else .03); A.kick(dir * .14); A.killed(self)

# --- moving

func step(dt: float) -> void:
	st += dt; flash -= dt; stunned -= dt; mark_t -= dt; bump -= dt; tangled = maxf(0, tangled - dt)
	if mark_t <= 0: marks = 0
	if state == ARRIVE:
		if st > .6: state = MOVE; st = 0; visible = true; rig.squash(1); A.fx.puff(pos, 5)
		return
	if state == FALLING:
		vy -= 34 * dt; pos.y += vy * dt; pos += vel * dt * .5
		if st > .55: die(Vector3.UP, "ring")
		return
	if ball.size(): A.echo.carry(self, dt); return
	if dazed > 0: dazed -= dt
	_physics(dt)
	if state == FALLING or gone: return
	if up() or stunned > 0 or dazed > 0: return
	if idle: _stand(dt)
	else: _think(dt)

func _physics(dt: float) -> void:
	if pos.y > 0 or vy > 0:
		air_t += dt; vy -= (17.0 if not spiked else 0.0) * dt; pos.y += vy * dt
		if pos.y <= 0:
			pos.y = 0; vy = 0; popped = false
			if spiked:
				spiked = false; A.shock(pos, 3.0, spike_dmg, "slam", 5.0, false, self); vel *= .15
				if A.ground(pos) >= 0: hurt(spike_dmg, "slam", pos, "kit")
			elif A.ground(pos) >= 0: A.fx.puff(pos, 4); stunned = maxf(stunned, .35); rig.squash(.8)
			if gone: return
	vel = vel.move_toward(Vector3.ZERO, vel.length() * dt * (1.2 if up() else 7.0) + dt * 1.0)
	if vel.length_squared() < .01: vel = Vector3.ZERO
	var to := pos + vel * dt; var out: bool = A.ground(to) < 0
	if vel.length() > 7 and bump <= 0:   # hit hard enough, it bowls into its friends
		for f: Node3D in A.foes:
			if f == self or f.gone or f.waiting() or f.ball.size() or absf(f.pos.y - pos.y) > 1.6: continue
			var d: Vector3 = f.pos - pos; d.y = 0
			if d.length() < r + f.r + .1:
				bump = .22; f.bump = .22; var v := vel; vel *= .45
				if popped and up(): A.did("pinball", pos)
				f.push(v * .8 / maxf(f.give, .3)); A.fx.star((center() + f.center()) * .5, 1.0, Fx.GOLD); A.sfx.play("kick", .9, 1.2)
				if f.up() or f.kind == "mite": f.launch(4.5); f.popped = popped
				f.hurt(40, "bowl", pos, "bowl"); hurt(20, "bowl", f.pos, "bowl"); break
		if gone: return
	if out and (pos.y > 0 or vel.length() > 2.2) and T.v.ringouts > 0 and (kind != "shell" or not armour):
		pos = Vector3(to.x, pos.y, to.z)
		if pos.y <= 0: state = FALLING; st = 0; vy = 1.0; _calm(); A.sfx.play("fall"); A.did("ring", pos)
		return
	pos = Vector3(to.x, pos.y, to.z) if not out else A.keep_on(pos, to, .1, false)
	var clear: Vector3 = A.push_out(pos, r * .8)
	if clear.distance_squared_to(pos) > .00001 and vel.length() > 5: vel *= -.4; A.fx.puff(pos, 3)
	pos = Vector3(clear.x, pos.y, clear.z)

func _go(want: Vector3, dt: float) -> void:
	var push_ := Vector3.ZERO
	for f: Node3D in A.foes:
		if f == self or f.gone: continue
		var d: Vector3 = pos - f.pos; d.y = 0; var gap: float = d.length() - (r + f.r + .35)
		if gap < 0 and d.length() > .01: push_ += d.normalized() * -gap * 3.0
	var v: Vector3 = (want + push_).limit_length(1.4) * KINDS[kind][2] * T.v.foe_speed * (.22 if tangled > 0 else 1.0)
	pos = A.push_out(A.keep_on(pos, pos + v * dt, .3, false), r * .8); _shown = v
var _shown := Vector3.ZERO
var heavy := false

func _turn(to: Vector3, dt: float, rate: float) -> void:
	to.y = 0
	if to.length() < .01: return
	var a := atan2(facing.x, facing.z); a = rotate_toward(a, atan2(to.x, to.z), rate * dt); facing = Vector3(sin(a), 0, cos(a))

func _stand(dt: float) -> void:
	var d: Vector3 = home - pos; d.y = 0; _go(d.limit_length(1) * (.6 if d.length() > .3 else 0.0), dt); _turn(A.kit.pos - pos, dt, 3.0 if kind != "shell" else 1.3)

func _think(dt: float) -> void:
	var d: Vector3 = A.kit.pos - pos; d.y = 0; var far := d.length(); var to := d.normalized() if far > .01 else facing; var same: bool = A.ground(pos) == A.ground(A.kit.last_safe); wait -= dt; _shown = Vector3.ZERO
	match state:
		MOVE:
			if kind == "beetle":
				_turn(to, dt, 6); var side := to.cross(Vector3.UP) * orbit
				if not turret: _go(to * clampf((far - 6.5) * .5, -1, 1) + side * .55, dt)
				if wait <= 0 and far < 13 and A.may_attack(self): _begin(.55)
			elif kind == "mite":
				_turn(to, dt, 10)
				if same: _go(to + to.cross(Vector3.UP) * orbit * clampf(far * .12, 0, .8), dt)
				if wait <= 0 and far < 2.3 and A.may_attack(self): _begin(.42)
			else:
				_turn(to, dt, 1.5)
				if same: _go(facing * (1.0 if far > 3 else .2), dt)
				if wait <= 0 and far < 9 and facing.dot(to) > .95 and same and A.may_attack(self): _begin(.75); warned = A.fx.warn_lane(pos, facing, 8.5, 2.2, .75 * T.v.warn)
		WARN:
			if kind != "shell" and st < wait_for * .7: _turn(to, dt, 8); aim = facing
			if st >= wait_for: state = STRIKE; st = 0; warned = []; _strike(to)
		STRIKE:
			if kind == "mite":
				pos = A.keep_on(pos, pos + aim * 10 * dt, .2, false); _touch(.35)
				if st > .26: _rest(randf_range(.7, 1.2))
			elif kind == "shell":
				var was := pos; pos = A.keep_on(pos, pos + aim * 10.5 * dt, .8, false); _shown = aim * 10; var clear: Vector3 = A.push_out(pos, r * .85)
				if clear.distance_to(pos) > .02: pos = clear; A.kick(aim * .3); A.sfx.play("slam", .8, 1.3); A.fx.puff(pos, 10); _rest(1.0); daze(2.0); return
				_touch(.3)
				if st > .8 or was.distance_to(pos) < .02: _rest(1.3)
			else:
				if shots_left > 0 and st > .16: st = 0; shots_left -= 1; _spit(aim, true)
				if shots_left <= 0 and st > .15: _rest(randf_range(1.7, 2.7))
		REST:
			_turn(to, dt, 2)
			if st > .35: state = MOVE; st = 0
var wait_for := .5

func _begin(t: float) -> void: state = WARN; st = 0; wait_for = t * T.v.warn; aim = facing; A.sfx.play("warn", .8, 1.0 if kind == "beetle" else 1.4 if kind == "mite" else .7)
func _rest(t: float) -> void: state = REST; st = 0; wait = t

func _strike(to: Vector3) -> void:
	if kind == "beetle":
		aim = to; turn += 1
		if turn % 2 == 0: shots_left = 2
		else:
			for a: float in [-21.0, -7.0, 7.0, 21.0]: _spit(aim.rotated(Vector3.UP, deg_to_rad(a)), false)
		vel -= aim * 1.5
	elif kind == "mite": aim = to; A.sfx.play("swing", .4, 1.5)
	else: A.sfx.play("dash", .9, .6)

func _spit(d: Vector3, diamond: bool) -> void: A.shots.foe_fire(pos + d * (r + .25), d, diamond); A.sfx.play("foe", .8, 1.25 if diamond else 1.0, .05, .05); A.fx.puff(pos + d * r + Vector3(0, .5, 0), 1, Color(1, .75, .85))

func _touch(extra: float) -> void:
	var d: Vector3 = A.kit.pos - pos; d.y = 0
	if d.length() < r + extra + .2 and A.kit.pos.y < .7: A.kit.hurt(pos)

func show_body(dt: float) -> void:
	if gone or waiting(): return
	position = pos; var glow := state == WARN and fmod(st, .16) < .08
	rig.lit(2 if flash > 0 and heavy else 1 if flash > 0 or glow else 0); rig.face(facing if not up() else facing, dt, 18)
	var tumble := air_t * 7.0 if up() and not spiked else 0.0
	if ball.size(): tumble = ball.t * 14.0
	rig.pose(dt, _shown if not up() else Vector3.ZERO, -.35 * clampf(st / maxf(wait_for, .01), 0, 1) if state == WARN else 0.0, -1, 1, tumble if light() else 0.0)
	if dazed > 0 and not up(): rig.body.rotation.z = sin(A.clock * 9) * .13
	stars.visible = dazed > 0; stars.rotation.y += dt * 5; loop.visible = tangled > 0; loop.rotation.y += dt * 4
	if turret: rig.scale = Vector3.ONE * 1.1
