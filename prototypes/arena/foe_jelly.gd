extends "res://foe.gd"
## Lantern Jelly. It swims in pulses, and sends out chains of bullets that bend in on you from both sides. A diamond leads each chain: cut it, and the whole chain turns round and flies home.
## When it goes down, its lightning jumps to whoever is near.

const LINKS := 8; const EVERY := .095; const OUT := .75; const JUMP := 5.4
var chains: Array = []; var gap := 0.0; var beat := randf() * 6.0; var from := Vector3.ZERO

func _think(dt: float) -> void:
	var d: Vector3 = A.fam.prey(self) - pos; d.y = 0; var far := d.length(); var to := d.normalized() if far > .01 else facing; wait -= dt; _shown = Vector3.ZERO
	match state:
		MOVE:
			beat += dt * 2.7; _turn(to, dt, 5); var go := to * clampf((far - 8.0) * .4, -1, 1) + to.cross(Vector3.UP) * orbit * .7; if not A.on_screen(pos): go = to
			_go(go.limit_length(1) * (.25 + 2.0 * pow(maxf(0, sin(beat)), 2)), dt)
			if wait <= 0 and far < 13 and A.may_attack(self): _begin(.90); A.fx.star(center(), 1.3, Fx.VIOLET, .25)
		WARN:
			_turn(to, dt, 6)
			if st >= wait_for: state = STRIKE; st = 0; _cast(to, far)
		STRIKE:
			gap -= dt
			if gap <= 0 and shots_left > 0: gap = EVERY; shots_left -= 1; _link()
			if shots_left <= 0 and st > .2: _rest(randf_range(2.8, 3.8))
		REST: if st > .4: state = MOVE; st = 0

## Every chain leaves to one side and bends back, so that all of them come together where you are now.
func _cast(to: Vector3, far: float) -> void:
	var v: float = A.bullets() * 1.05; var l := clampf(far, 4.5, 12.0); chains = []; from = pos; shots_left = LINKS; gap = 0
	for a: float in ([-60.0, 60.0] if A.run_.hard() < 5 else [-74.0, 0.0, 74.0]):
		var o := deg_to_rad(a); var time: float = l * (o / sin(o) if absf(o) > .01 else 1.0) / v; var bend := -2.0 * o / time; var t0 := OUT / v; var out := to.rotated(Vector3.UP, o)
		chains.append({"at": from + out.rotated(Vector3.UP, bend * t0 * .5) * OUT, "dir": out.rotated(Vector3.UP, bend * t0), "bend": bend, "time": time - t0, "cut": false, "n": 0})

func _link() -> void:
	for c: Dictionary in chains:
		if c.cut: continue
		var head: bool = c.n == 0; c.n += 1; A.shots.link(c, head, 1.05, self); A.fx.star(c.at + Vector3(0, .6, 0), .5, Fx.PINK, .07)
	A.sfx.at(pos, "foe", .45, 1.5 + .05 * (LINKS - shots_left), .02, .03)

func die(dir: Vector3, how: String, who := "kit") -> void:
	if gone: return
	var at := center(); var here := pos; super(dir, how, who)
	if how == "ring": return
	var list: Array = A.near(here, JUMP); list.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.pos.distance_squared_to(here) < b.pos.distance_squared_to(here))
	A.sfx.at(pos, "zap", .8, .8); A.fx.ring(here, JUMP * .8, Fx.CYAN, .3)
	for i in mini(4, list.size()): _spark(at, list[i], .05 + i * .06)

func _spark(at: Vector3, f: Node3D, t: float) -> void:
	A.fx.later(t, func() -> void: if is_instance_valid(f) and not f.gone: A.fam.zap(at, f, 80, 0))

func show_body(dt: float) -> void:
	super(dt); if gone or waiting(): return
	var k := pow(maxf(0, sin(beat)), 2) if state == MOVE else clampf(st / maxf(wait_for, .01), 0, 1) if state == WARN else 0.0; rig.cap.scale = Vector3(1.0 - .20 * k, 1.0 + .26 * k, 1.0 - .20 * k)
	rig.body.position.y += .16 * k; rig.haste = 1.0 + 2.0 * k
