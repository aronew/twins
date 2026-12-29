extends "res://foe.gd"
## Kettle Toad. It hops about at a distance, swells its throat, and lobs a bomb at the spot where you are going. Cut the bomb, and the toad gets it back (bombs.gd).
## Three bombs, and the kettle is empty: then it sits there and fills it up again. When it dies, the rest rolls out among its friends.

const LEAP := .36; const AIR := .80; const FULL := 3; const FILL := .85; const FAR := 7.5   # a hop; a throw; bombs in the kettle; how long each takes; how far it likes to be
var stock := FULL; var hopping := 0.0; var way := Vector3.ZERO; var fled := 0.0; var sits := randf_range(.3, .8); var recoil := 0.0; var high := 1.0

func setup(arena, kind_: String, at: Vector3, guard_ := 0.0) -> void: super(arena, kind_, at, guard_); wait = randf_range(.2, .7)   # it throws soon after it lands
func _think(dt: float) -> void:
	var d: Vector3 = A.fam.prey(self) - pos; d.y = 0; var far := d.length(); var to := d.normalized() if far > .01 else facing; wait -= dt; fled -= dt; _shown = Vector3.ZERO
	if hopping > 0: _on(dt); return
	match state:
		MOVE:
			_turn(to, dt, 7); sits -= dt
			if stock <= 0: state = REST; st = 0; A.sfx.at(pos, "daze", .5, .7); return
			if far < 3.6 and fled <= 0: fled = 2.8; _leap(-to.rotated(Vector3.UP, orbit * .5), 3.4, 1.3); return   # too close for it
			if wait <= 0 and far < 13 and _quiet() and A.may_attack(self): _begin(.70); A.sfx.at(pos, "growl", .7, 1.7); return
			if sits <= 0: sits = randf_range(.45, .9) / (T.v.foe_speed * _hurry()); if randf() < .3: orbit = -orbit
			else: return
			var go := to * clampf((far - FAR) * .5, -1, 1) + to.cross(Vector3.UP) * orbit * .55; _leap(go.normalized(), 2.3 if far < 10 else 3.4)
		WARN:
			if st < wait_for * .8: _turn(ahead(.45) - pos, dt, 10)
			aim = facing
			if st >= wait_for: state = STRIKE; st = 9; warned = []; shots_left = mini(stock, 1 if A.run_.hard() < 3 else 3)   # later on three in a row, across your way
		STRIKE:
			if shots_left > 0 and st > .22: st = 0; _lob()
			elif shots_left <= 0 and st > .30: _rest(randf_range(.9, 1.5) if stock > 0 else .4)
		REST:   # an empty kettle takes a while
			_turn(to, dt, 2)
			if stock > 0 and st > .35 and not filling: state = MOVE; st = 0
			elif stock <= 0 or filling:
				filling = true; if st > FILL: st = 0; stock += 1; A.sfx.at(pos, "tick", .6, .8 + .15 * stock); A.fx.burst(mouth(), 6, A.shots.bombs.ICE, 5, Vector3.UP, .05); rig.squash(.4)
				if stock >= FULL: filling = false; state = MOVE; st = 0; wait = .5
var filling := false
## Never so many bombs that there is nowhere to stand: the ones on the way count too.
func _quiet() -> bool:
	var n: int = A.shots.bombs.theirs(); for f: Node3D in A.foes: if f != self and f.kind == "toad" and not f.gone: n += (mini(f.stock, 3) if A.run_.hard() >= 3 else 1) if f.state == WARN else f.shots_left if f.state == STRIKE else 0
	return n < 5
func mouth() -> Vector3: return pos + Vector3(0, 1.75, 0) - facing * .35

func _leap(d: Vector3, l: float, h := .9) -> void:
	var goal: Vector3 = A.back_on(A.push_out(pos + d * l * minf(1.2, T.v.foe_speed) * (.35 if tangled > 0 else A.fam.drag(self)), r), r); way = goal - pos; way.y = 0; hopping = LEAP; high = h; A.sfx.at(pos, "leap", .35, .75, .08, .05); A.fx.puff(pos, 3)
func _on(dt: float) -> void:
	hopping -= dt; var k := clampf(1.0 - hopping / LEAP, 0, 1); pos = A.push_out(A.keep_on(pos, pos + way / LEAP * dt, .3, false), r * .8); hop = 4.0 * high * k * (1 - k); if hopping > 0: return
	hopping = 0; hop = 0; rig.squash(.75); A.fx.puff(pos, 4); A.sfx.at(pos, "land", .45, .85, .08, .05)

func _lob() -> void:
	shots_left -= 1; stock -= 1; recoil = 1.0; var goal := ahead(.55); var run: Vector3 = Vector3(A.kit.vel.x, 0, A.kit.vel.z); var i := turn % 3; turn += 1
	if A.run_.hard() >= 3: goal = ahead(.25); var side := run.normalized() if run.length() > 3 else facing.cross(Vector3.UP); goal += side * ([0.0, 2.7, 5.2][i] if run.length() > 3 else [0.0, 2.6, -2.6][i])   # a row of three: along your way, or left and right of you
	goal = A.back_on(A.push_out(pos + ((goal - pos) * Vector3(1, 0, 1)).limit_length(13), .5), .6); var l := pos.distance_to(goal)
	A.shots.bombs.lob(mouth(), goal, self, AIR + l * .012, 1.6 + l * .13, 1 if A.run_.hard() >= 4 and i % 2 == 0 else 0); A.sfx.at(pos, "lob", .9, .8, .06, .03); A.fx.star(mouth(), .9, A.shots.bombs.ICE, .1); A.fx.puff(mouth(), 3); rig.squash(.9); rig.jolt(-facing, 7)

func _calm() -> void: super(); hopping = 0; shots_left = 0
func die(dir: Vector3, how: String, who := "kit") -> void:
	var was := gone; var n := stock; super(dir, how, who); if gone and not was and n > 0 and how != "ring" and how != "burst": A.did("tipped", pos); A.shots.bombs.spill(Vector3(pos.x, 0, pos.z), n, who)

func show_body(dt: float) -> void:
	super(dt); if gone or waiting(): return
	var w := clampf(st / maxf(wait_for, .01), 0, 1) if state == WARN else 0.0; recoil = move_toward(recoil, 0, dt * 4.0); var air := sin(clampf(1.0 - hopping / LEAP, 0, 1) * PI) if hopping > 0 else 0.0
	rig.cap.scale = Vector3.ONE * (1.0 + .75 * w * w + .06 * sin(A.clock * (3.0 if state != WARN else 30.0))); rig.bite.rotation.x = .28 - recoil * .55 + w * .35 + (.10 * sin(A.clock * 9.0) if filling else 0.0); rig.head.rotation.x += w * .16; rig.cap.position.y = .60 - .10 * w * w
	for i in rig.cargo.size(): rig.cargo[i].visible = i < stock
	for l: Node3D in rig.springs: l.rotation.x = air * 1.15
	rig.body.position.y -= .10 if filling else 0.0; rig.body.rotation.x += -air * .30
	for l: Node3D in rig.springs: l.position.y = .42; var low: Transform3D = rig.body.transform * l.transform; l.position.y += maxf(0, .02 - minf((low * Vector3(0, -.40, -.30)).y, (low * Vector3(0, -.40, .24)).y))   # it crouches: its hind feet stay on the ground
