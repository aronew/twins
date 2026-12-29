extends "res://foe.gd"
## Cog Hound. They hunt in pairs, one on each side of you, and leap at the same moment. Dash out, and they crash into each other. One on its own still bites.

const LEAP := .40; const AROUND := 5.6
var mate: Node3D; var lead := true; var bit := false; var goal := Vector3.ZERO; var eager := true; var wide := 0.0; var veer := 0.0   # wide: how long they have been getting into place. veer: how far its body turns to where it runs, while its eyes stay on you

func paired() -> bool: return is_instance_valid(mate) and not mate.gone and mate.mate == self
func _find() -> void:
	mate = null; lead = true
	for f: Node3D in A.foes: if f != self and f.kind == "hound" and not f.gone and not f.waiting() and not f.paired(): mate = f; f.mate = self; f.lead = false; return
func _around(prey: Vector3) -> float: return atan2(pos.z - prey.z, pos.x - prey.x)
func _placed() -> bool: return state == MOVE and wait <= 0 and stunned <= 0 and dazed <= 0 and not airborne()

func _think(dt: float) -> void:
	var prey: Vector3 = A.fam.prey(self); var d := prey - pos; d.y = 0; var far := d.length(); var to := d.normalized() if far > .01 else facing; var same: bool = A.ground(pos) == A.ground(A.kit.last_safe); wait -= dt; _shown = Vector3.ZERO
	if eager: eager = false; wait = minf(wait, .3)   # the hunt starts at once
	if not paired(): _find()
	var two := paired()
	match state:
		MOVE:
			_turn(to, dt, 10); var a := _around(prey); var off := 0.0; if two: off = angle_difference(a, mate._around(prey) + PI)   # where it wants to be: right across from the other one
			var round_ := orbit * .35 if not two or lead and absf(off) < .5 else clampf(off * 1.6, -1, 1)
			var ring := AROUND - minf(1.8, wide if lead else mate.wide if two else 0.0) if A.on_screen(pos) else 3.8   # whoever is out of the picture comes in, and a long wait draws them closer
			if same: _go((to * clampf((far - ring) * .6, -1, 1) + Vector3(-sin(a), 0, cos(a)) * round_).limit_length(1), dt)
			if not lead: return
			if two and _placed() and mate._placed(): wide += dt
			if two:
				if _placed() and mate._placed() and far < 8.5 and mate.pos.distance_to(prey) < 8.5 and (absf(off) < .50 or wide > 2.2 and absf(off) < 1.2) and _room() and A.may_attack(self) and A.may_attack(mate): wide = 0; leap(.85); mate.leap(.85)
			elif wait <= 0 and same and far < 7.0 and A.may_attack(self): leap(.70)
		WARN:
			if st < wait_for * .50: _aim_at(prey)
			if st >= wait_for: state = STRIKE; st = 0; warned = []; aim = facing; hop_from = pos; bit = false; A.sfx.at(pos, "leap", .7, 1.35); A.fx.puff(pos, 5)
		STRIKE:
			var k := clampf(st / LEAP, 0, 1); var end := goal - aim * (r * .75) if two and mate.state == STRIKE else goal + aim * .9; if A.ground(end) < 0: end = goal
			pos = hop_from.lerp(end, k); hop = 5.2 * k * (1 - k); _shown = aim * 8
			if k > .55 and not bit and A.kit.struck(pos, r + .42, .9, pos): bit = true
			if k >= 1: _landed(two)
		REST:
			_turn(to, dt, 3); if st > .35: state = MOVE; st = 0

## A blow stops it while it takes aim. Once it is in the air, it comes.
func stun(t: float) -> void: if state != STRIKE: super(t)

## Two more may join in only if there is room for both.
func _room() -> bool: return A.foes.filter(func(f: Node3D) -> bool: return not f.gone and f.attacking()).size() < 2 + A.run_.hard() / 2

func leap(t: float) -> void: _begin(t); warned = A.fx.warn_lane(pos, facing, 1, 1, t * A.warning()); _aim_at(A.fam.prey(self)); A.sfx.at(pos, "growl", .8, 1.0, .06, .05)
func _aim_at(prey: Vector3) -> void:
	goal = A.back_on(A.push_out(Vector3(prey.x, 0, prey.z), r * .8), .7); var d := goal - pos; d.y = 0; if d.length() < .3: return
	var l := d.length() + (.2 if paired() else 1.4); facing = d.normalized(); aim = facing
	if warned.size() and is_instance_valid(warned[0]): warned[0].transform = Transform3D(Basis.looking_at(facing, Vector3.UP).scaled_local(Vector3(.72, 1, l * .5)), pos + facing * l * .5 + Vector3(0, .05, 0))

func _landed(two: bool) -> void:
	hop = 0; rig.squash(.8); A.fx.puff(pos, 5); A.sfx.at(pos, "land", .8, 1.2)
	if two and mate.state == STRIKE and mate.st > LEAP * .8 and not bit and not mate.bit: _crash(); return
	if not two and not bit and A.run_.hard() >= 5 and again < 1: again += 1; leap(.42); return   # alone, and late in the run: once more
	again = 0; _rest(randf_range(1.3, 1.9))

func _crash() -> void:
	var at: Vector3 = (center() + mate.center()) * .5 + Vector3(0, .2, 0); var other := mate; A.did("crash", at); A.sfx.at(pos, "clang", 1.0, .75); A.sfx.at(pos, "kick", .9, .8); A.fx.star(at, 2.6, Fx.GOLD, .16); A.fx.burst(at, 30, Fx.GOLD, 17, Vector3.ZERO, .08, 8); A.fx.chips(at, 12, LOOKS.hound[2], 9); A.fx.light(at, Fx.GOLD, 5, .15); A.freeze(.05); A.kick(aim * .2); A.score(2)
	for f: Node3D in [self, other]:
		var back: Vector3 = -f.aim; f.hop = 0; f.wait = 1.8; f.hurt(40, "bowl", at, "bowl"); if f.gone: continue
		f.daze(2.3); f.wait = 1.8; f.bump = .4; f.push(back * 11.0); f.rig.jolt(back, 16)

func _front() -> Vector3: return facing.rotated(Vector3.UP, veer)
func show_body(dt: float) -> void:
	var off := facing.signed_angle_to(_shown, Vector3.UP) if state == MOVE and _shown.length() > 1.4 and not airborne() and dazed <= 0 and stunned <= 0 else 0.0
	veer = lerpf(veer, clampf(off, -1.25, 1.25) if absf(off) < 2.5 else 0.0, 1.0 - exp(-dt * (6.0 if state == MOVE else 16.0)))
	super(dt); if gone or waiting(): return
	rig.head.rotation.y = -veer * .72
	var k := clampf(st / maxf(wait_for, .01), 0, 1) if state == WARN else 1.0 if state == STRIKE else 0.0; rig.haste = 1.0 + k * 7.0 if dazed <= 0 else .1; rig.bite.rotation.x = lerpf(rig.bite.rotation.x, -.10 - .75 * k, minf(1, dt * 18))
	if state == STRIKE: rig.body.rotation.x += lerpf(.45, -.35, clampf(st / LEAP, 0, 1))
