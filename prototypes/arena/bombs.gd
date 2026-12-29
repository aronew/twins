extends Node3D
## Every bomb in the air and on the floor. A Kettle Toad lobs them. One lies there for a moment before it bursts.
## Cut it, and it flies back. Shoot it, and it goes off early. From then on it is yours: it hurts only them.

const Fx := preload("res://fx.gd"); const Rig := preload("res://rig.gd")
const REACH := 2.05; const SIZE := .33; const BACK := 25.0; const THEIRS := 90.0; const YOURS := 170.0   # how far a burst reaches; how fast a cut one flies; what a burst does to them, theirs and yours
const ICE := Color(.40, .84, 1.0); const TOUGH := 4      # shots it takes
enum {FLY, LIE, HOME}
class Bomb:
	var pos := Vector3.ZERO; var from := Vector3.ZERO; var to := Vector3.ZERO; var high := 2.0; var s := 0; var t := 0.0; var air := .8; var fuse := .7; var vel := Vector3.ZERO; var spin := randf() * TAU
	var who: Node3D; var goal: Node3D; var yours := false; var by := "kit"; var hops := 0; var took := 0; var done := false; var mark: Array = []; var rig: Rig
	func left() -> float: return fuse - t if s == LIE else air - t + fuse if s == FLY and hops == 0 else 9.0   # until it bursts
var A
var list: Array[Bomb] = []; var _spare: Array = []

## Throws one. hops: how often it bounces on, toward you, before it lies still.
func lob(from: Vector3, to: Vector3, who: Node3D, air: float, high: float, hops := 0) -> Bomb:
	var b := _new(from, to, air, high); b.who = who; b.hops = hops; b.fuse = .85 * A.warning(); _mark(b); return b
func _mark(b: Bomb) -> void: A.fx.drop(b.mark); b.mark = A.fx.warn_circle(b.to, REACH if b.hops == 0 else .8, b.air + (b.fuse if b.hops == 0 else 0.0))
func _new(from: Vector3, to: Vector3, air: float, high: float) -> Bomb:
	var b := Bomb.new(); b.pos = from; b.from = from; b.to = Vector3(to.x, 0, to.z); b.air = air; b.high = high; list.append(b)
	b.rig = _spare.pop_back() if _spare.size() else _body(); b.rig.visible = true; b.rig.position = from; return b
func _body() -> Rig:
	var g := Rig.new(); add_child(g); g.body = g.joint(g, Vector3.ZERO); shape(g, g.body, SIZE); return g
## The bomb itself: a ball of light in a brass band. The ones in the kettle are the same.
static func shape(g: Rig, to: Node3D, size: float) -> void:
	g.add(to, Rig.lathe([[0, -1], [.62, -.78], [.97, -.25], [.97, .25], [.62, .78], [0, 1]], 8, true), g.mat(ICE, .30), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * size); g.add(to, Rig.lathe([[.95, -.13], [1.06, -.10], [1.06, .10], [.95, .13], [.95, -.13]], 8, true), g.mat(Color(.62, .40, .16)), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * size)

func theirs() -> int: return list.reduce(func(n: int, b: Bomb) -> int: return n + int(not b.yours), 0)
func step(dt: float, fdt: float) -> void:
	if list.is_empty(): return
	for b: Bomb in list.duplicate(): if not b.done: _one(b, dt if b.yours else fdt)
	for b: Bomb in list: if b.done: A.fx.drop(b.mark); b.rig.visible = false; _spare.append(b.rig)
	list = list.filter(func(b: Bomb) -> bool: return not b.done)

func _one(b: Bomb, dt: float) -> void:
	b.t += dt
	match b.s:
		FLY:
			var k := clampf(b.t / b.air, 0, 1); b.pos = b.from.lerp(b.to + Vector3(0, SIZE, 0), k) + Vector3(0, 4.0 * b.high * k * (1 - k), 0); b.spin += dt * 9.0
			if randf() < dt * 30: A.fx.burst(b.pos, 1, ICE, 1.5, Vector3.ZERO, .05, 5)
			if k >= 1: _down(b)
		LIE: if b.t >= b.fuse: burst(b)
		HOME:
			if is_instance_valid(b.goal) and not b.goal.gone: var d: Vector3 = b.goal.pos - b.pos; d.y = 0; b.vel = b.vel.normalized().slerp(d.normalized(), minf(1, dt * 16)).normalized() * BACK if d.length() > .2 and b.vel.normalized().dot(d.normalized()) > -.9 else b.vel
			b.pos += b.vel * dt; b.pos.y = lerpf(b.pos.y, .65 if not is_instance_valid(b.goal) or b.goal.gone else maxf(.65, b.goal.pos.y + .3), minf(1, dt * 12)); b.spin += dt * 26.0; A.fx.burst(b.pos, 1, Fx.CYAN, 3, -b.vel.normalized(), .06, 5)
			for f: Node3D in A.foes: if not f.gone and not f.waiting() and Vector2(f.pos.x - b.pos.x, f.pos.z - b.pos.z).length() < f.r + SIZE + .12: burst(b); return
			if b.t > 1.2 or A.ground(b.pos) < 0 or A.push_out(b.pos, SIZE * .5).distance_to(b.pos) > .02: burst(b)

## It is on the floor: it bounces on, or lies still and starts to blink.
func _down(b: Bomb) -> void:
	b.pos = b.to + Vector3(0, SIZE, 0); b.t = 0; b.rig.squash(.8); A.fx.puff(b.to, 2, Color(.60, .68, .88), 4.5)
	if b.hops <= 0: b.s = LIE; A.sfx.at(b.to, "tock", .8, .7); return
	b.hops -= 1; var d: Vector3 = Vector3(A.kit.pos.x, 0, A.kit.pos.z) - b.to; b.from = b.pos; b.to = A.back_on(A.push_out(b.to + d.limit_length(3.0), .5), .5); b.to.y = 0; b.air = .46; b.high = 1.3; _mark(b); A.sfx.at(b.to, "bounce", .6, 1.2); A.fx.ring(b.from, .9, Fx.PINK, .2)

## Splinters of light, no fire.
func burst(b: Bomb) -> void:
	if b.done: return
	b.done = true; var at := Vector3(b.pos.x, 0, b.pos.z); var mid := Vector3(b.pos.x, maxf(.5, b.pos.y), b.pos.z); var c: Color = Fx.PINK if not b.yours else A.echo.HUE if b.by == "echo" else Fx.CYAN; A.cut_plane = Vector3.ZERO
	A.fx.ring(at, REACH * 1.2, c, .30); A.fx.star(mid, 2.0, Fx.WHITE, .12); A.fx.burst(mid, 20, c, 17, Vector3.ZERO, .08); A.fx.burst(mid, 10, Fx.WHITE, 10, Vector3.ZERO, .06, 6); A.fx.chips(mid, 9, ICE, 11, Vector3.ZERO, .15); A.fx.cracks(at, REACH * .8, c, .9); A.fx.light(at, c, 4, .16); A.sfx.at(b.pos, "boom", .75, 1.25, .08, .03); A.sfx.at(b.pos, "crack", .30, 1.8, .08, .05); A.kick(Vector3(0, 0, .18))
	if b.yours: A.power.boom(mid, 1.6, 1.0 if b.by == "echo" else 2.0, .5)
	else: A.kit.struck(at, REACH, .9, at)
	var n := 0
	for f: Node3D in A.near(at, REACH - (.35 if not b.yours else 0.0)):
		var d: Vector3 = f.pos - at; d.y = 0; d = d.normalized() if d.length() > .05 else Vector3.RIGHT
		if f.hurt(YOURS if b.yours else THEIRS, "bowl", at, "bowl"): n += 1
		if f.gone: continue
		f.push(d * 8); f.stun(.35); if f.small(): f.launch(5.0)
		if f == b.who and b.yours and b.s == HOME: f.daze(1.7)   # its own bomb, full in the face
	if not b.yours: return
	for o: Bomb in list: if not o.done and o != b and Vector2(o.pos.x - at.x, o.pos.z - at.z).length() < REACH + .3 and o.pos.y < 1.6: _yours(o, b.by); if o.s != HOME: o.s = LIE; o.fuse = .08; o.t = 0   # one sets off the next
	if n: A.score(n); A.did("bombed", at); A.punch = maxf(A.punch, .4)

func _yours(b: Bomb, by: String) -> void: b.yours = true; b.by = by if by == "echo" else "kit"; A.fx.drop(b.mark); b.mark = []

# --- what you do to them

## A blade meets one: back it goes, to the one it came from, or to whoever stands that way.
func cut(p: Vector3, dir: Vector3, reach: float, by := "kit") -> bool:
	var any := false
	for b: Bomb in list:
		if b.done or b.s == HOME or b.pos.y > 1.7: continue
		var d := b.pos - p; d.y = 0; if d.length() < reach and (d.length() < .9 or dir.dot(d.normalized()) > .2): send(b, A.kit.aim if by == "kit" else dir, by); any = true
	return any
## The one within reach of a blade that you most likely mean: the nearest, at your feet or where you are pointing.
func close(p: Vector3, dir: Vector3, reach: float) -> Bomb:
	var best: Bomb = null; var l := reach
	for b: Bomb in list:
		if b.done or b.s == HOME or b.yours or b.pos.y > 1.7: continue
		var d := b.pos - p; d.y = 0; if d.length() < l and (d.length() < 1.3 or dir.dot(d.normalized()) > .5): l = d.length(); best = b
	return best
func cut_line(a: Vector3, to: Vector3) -> bool:
	var any := false
	for b: Bomb in list: if not b.done and b.s != HOME and b.pos.y < 1.7 and A.off_line(b.pos, a, to) < 1.1: send(b, (to - a).normalized(), "kit"); any = true
	return any
func send(b: Bomb, dir: Vector3, by := "kit") -> void:
	dir.y = 0; dir = dir.normalized() if dir.length() > .01 else Vector3.RIGHT; _yours(b, by); b.s = HOME; b.t = 0; b.goal = null; var best := 1e9
	for f: Node3D in A.foes:
		if f.gone or f.waiting(): continue
		var d: Vector3 = f.pos - b.pos; d.y = 0; var a := dir.angle_to(d.normalized()) if d.length() > .1 else 0.0; if d.length() > 17 or a > (1.5 if f == b.who else 1.0): continue
		var cost := a * 6.0 + d.length() * .3 - (4.0 if f == b.who else 0.0); if cost < best: best = cost; b.goal = f
	if b.goal: var d: Vector3 = b.goal.pos - b.pos; d.y = 0; if d.length() > .1: dir = d.normalized()
	b.vel = dir * BACK; b.rig.squash(1); A.fx.star(b.pos, 1.7, Fx.WHITE, .12); A.fx.burst(b.pos, 14, Fx.CYAN, 18, dir); A.fx.line(b.pos - dir * .6, b.pos + dir * 2.4, .4, Fx.CYAN, .16); A.fx.light(b.pos, Fx.CYAN, 3, .1); A.sfx.at(b.pos, "clang", .9, 1.1); A.sfx.at(b.pos, "kick", .7, 1.3); A.kick(dir * .18); A.freeze(.03); A.did("batted", b.pos); A.did("return", b.pos)

## A bullet of yours: some of them set it off. True: it stopped the bullet.
func shot(p: Vector3, hot: bool, by: String) -> bool:
	for b: Bomb in list:
		if b.done or b.s == HOME or b.yours or b.pos.y > 1.4 or Vector2(b.pos.x - p.x, b.pos.z - p.z).length() > SIZE + .16: continue
		b.took += 3 if hot else 1; b.rig.flash(1.0); b.rig.squash(.5); A.fx.star(p, .6, Fx.WHITE, .07); A.fx.burst(p, 4, ICE, 9, Vector3.ZERO, .05); A.sfx.at(p, "hard", .7, 1.6, .06, .04)
		if b.took >= TOUGH: _yours(b, by); burst(b)
		return true
	return false
## A blow on the floor sets off all of them round about.
func set_off(p: Vector3, reach: float, by := "kit") -> void:
	for b: Bomb in list: if not b.done and b.s != HOME and not b.yours and b.pos.y < 1.7 and Vector2(b.pos.x - p.x, b.pos.z - p.z).length() < reach: _yours(b, by); b.s = LIE; b.t = 0; b.fuse = .07
## Gone, without a burst.
func sweep(p: Vector3, reach: float) -> void:
	for b: Bomb in list: if not b.done and not b.yours and b.pos.distance_to(p) < reach: b.done = true; A.fx.burst(b.pos, 8, ICE, 6); A.fx.chips(b.pos, 4, ICE, 5, Vector3.ZERO, .10)
## The kettle tips over: what is left in it rolls out among its friends.
func spill(at: Vector3, n: int, by: String) -> void:
	var friends: Array = A.foes.filter(func(f: Node3D) -> bool: return not f.gone and not f.waiting() and Vector2(f.pos.x - at.x, f.pos.z - at.z).length() < 6.5); friends.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.pos.distance_to(at) < b.pos.distance_to(at)); var a0 := randf() * TAU
	for i in n:
		var to: Vector3 = at + Vector3(cos(a0 + i * 2.1), 0, sin(a0 + i * 2.1)) * 1.7; if friends.size(): var f: Node3D = friends[i % friends.size()]; to = at + ((f.pos - at) * Vector3(1, 0, 1)).limit_length(4.6)
		to = A.back_on(A.push_out(to, .4), .4); var b := _new(at + Vector3(0, .9, 0), to, .34 + i * .08, 1.0); b.fuse = .22; _yours(b, by)

func clear() -> void:
	for b: Bomb in list: A.fx.drop(b.mark); b.rig.visible = false; _spare.append(b.rig)
	list.clear()

func show_all(dt: float) -> void:
	for b: Bomb in list:
		var g := b.rig; g.position = b.pos; g.rotation = Vector3(b.spin * .7, b.spin, 0) if b.s != LIE else g.rotation; g._spring(dt); g._squash = move_toward(g._squash, 0, dt * 6); var k := 1.0 - clampf(b.left() / maxf(b.fuse, .01), 0, 1); var beat := .5 + .5 * sin(b.t * lerpf(16.0, 46.0, k)); g.scale = Vector3.ONE * (1.0 + .22 * k * beat) * Vector3(1 + g._squash * .3, 1 - g._squash * .3, 1 + g._squash * .3)
		var c: Color = (A.echo.HUE if b.by == "echo" else Fx.CYAN) if b.yours else ICE.lerp(Fx.PINK, (.35 + .65 * beat) if b.s == LIE else 0.0); g.mat(ICE, .30).set_shader_parameter("color", c); g.mat(ICE, .30).set_shader_parameter("glow", .30 if b.s == FLY else .55 + .5 * beat)
