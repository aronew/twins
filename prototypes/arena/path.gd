extends Node3D
## The way across on foot: stones that rise out of the clouds one after another. Some give way under you, some slide from side to side.
## Falling off costs a few gems, never a heart. Bigger stones have enemies on them, and off to the side there is often a chest.

const Fx := preload("res://fx.gd"); const Level := preload("res://level.gd")
const HOLD := .85; const AWAY := 2.2; const UP := .50; const CATCH := 1.6   # seconds a cracked stone holds you, stays away, and takes to rise; how near a gem has to be
var A; var list: Array = []; var leaving: Array = []; var gems: Array = []; var t := 0.0

func setup(arena) -> void: A = arena

## Lay the stones of one way. The nearest rises first.
func lay(e: Dictionary, look: int) -> void:
	clear(); t = 0; var from: Vector2 = e.from
	for i in e.stones.size():
		var o: Dictionary = e.stones[i]; var q: Array = Level.STONES[o.v]; var n: Node3D = A.world.stone(look, o.v); add_child(n); n.visible = false; var at := Vector3(o.at.x, 0, o.at.y); n.position = at
		var s := {"node": n, "v": o.v, "kind": o.kind, "at": at, "pos": at, "idx": A.add_island(), "line": [o.at, q[0], q[1], q[2]], "up": false, "age": -.12 - .020 * from.distance_to(o.at), "shake": 0.0, "gone": -1.0, "who": o.who, "loot": o.loot, "side": o.side, "drop": 0.0, "cracks": null, "n": i}
		if o.kind == "move": s.axis = Vector3(o.axis.x, 0, o.axis.y); s.speed = o.speed; s.phase = o.phase
		if o.kind == "crumble": s.cracks = (n.get_child(0) as MeshInstance3D).material_override.duplicate(); s.cracks.set_shader_parameter("cracked", 1.0); (n.get_child(0) as MeshInstance3D).material_override = s.cracks
		A.outline.append(s.line); list.append(s)
	var main: Array = list.filter(func(s: Dictionary) -> bool: return not s.side); var was := Vector3(e.from.x, 0, e.from.y)
	for i in main.size() + 1:   # three gems over each gap, along the line you jump
		var to: Vector3 = main[i].at if i < main.size() else Vector3(e.to.x, 0, e.to.y); var l := was.distance_to(to)
		for k in 3: var u := .32 + .18 * k; var p := was.lerp(to, u); p.y = .9 + 1.4 * clampf(l / 8.0, .4, 1.0) * 4 * u * (1 - u); _gem(p, .5 + i * .16 + k * .04)
		was = to
	for s: Dictionary in list: if s.side: var o: Dictionary = list[e.stones[s.n].off]; for k in 2: _gem(o.at.lerp(s.at, .42 + .16 * k) + Vector3(0, 2.2, 0), 1.0)

func _gem(p: Vector3, wait: float) -> void:
	var m := MeshInstance3D.new(); m.mesh = A.rides.meshes.gem; m.material_override = A.rides.gem_mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); m.position = p; m.scale = Vector3.ONE * .01; gems.append([m, p, -wait])

func clear() -> void:
	for s: Dictionary in list + leaving: s.node.queue_free()
	for g: Array in gems: g[0].queue_free()
	list.clear(); leaving.clear(); gems.clear()

## You are across, or you went another way: they sink back into the clouds.
func sink() -> void:
	for s: Dictionary in list: A.loot.lost_with(s.pos, s.node); s.drop = 0.0; s.age = 0.0; leaving.append(s)
	for g: Array in gems: g[0].queue_free()
	list.clear(); gems.clear()

func stone_at(i: int) -> Dictionary:
	for s: Dictionary in list: if s.idx == i: return s
	return {}
## Ground you can be put back on after a fall.
func firm(i: int) -> bool: var s := stone_at(i); return s.is_empty() or s.kind == "still" and s.up

func step(dt: float) -> void:
	t += dt
	for i in range(leaving.size() - 1, -1, -1):
		var s: Dictionary = leaving[i]; s.age += dt; s.drop += dt * dt * 60 * s.age + dt * 1.5; s.node.position.y = -s.drop
		if s.age > 1.3: s.node.queue_free(); leaving.remove_at(i)
	if list.is_empty(): return
	var k = A.kit; var on: int = A.ground(k.pos) if k.pos.y < .4 and not k.state in [k.FALL, k.DOWN, k.LEAP] else -1
	for s: Dictionary in list:
		s.age += dt; var n: Node3D = s.node
		if not s.up:
			if s.age <= 0: continue
			var u: float = clampf(s.age / UP, 0, 1); n.visible = true; n.position = s.pos + Vector3(0, -9.0 * pow(1.0 - u, 2.4) + .5 * sin(u * PI) * u, 0)
			if u >= 1: _rise(s)
			continue
		if s.kind == "move":
			var to: Vector3 = s.at + s.axis * sin(t * s.speed + s.phase); _carry(s, to - s.pos); s.pos = to; n.position = to; s.line[0] = Vector2(to.x, to.z); A.set_island(s.idx, _shape(s))
		elif s.kind == "crumble": _crumble(s, dt, on)
		if s.who.size() and s.at.distance_to(k.pos) < 17:
			for j in s.who.size(): var a: float = TAU * j / s.who.size() + s.v; var f: Node3D = A.spawn(s.who[j], A.back_on(s.pos + Vector3(cos(a), 0, sin(a)) * 1.9)); f.st = -.1 * j
			s.who = []
	_collect(dt)

func _shape(s: Dictionary) -> PackedVector2Array: var q: Array = Level.STONES[s.v]; return A.world.shape(Vector2(s.pos.x, s.pos.z), q[0], q[1], q[2])

func _rise(s: Dictionary) -> void:
	s.up = true; s.node.position = s.pos; A.set_island(s.idx, _shape(s)); var q: Array = Level.STONES[s.v]; A.fx.puff(s.pos, 5, Color(.93, .92, 1.0), 4.0)
	if s.gone < 0: A.fx.ring(s.pos, q[0] * 1.3, Fx.WHITE, .25); A.sfx.play("land", .5, .8 + .07 * s.n, .0, .02)
	if s.loot != "": A.loot.put(s.pos, s.loot, false); s.loot = ""

func _crumble(s: Dictionary, dt: float, on: int) -> void:
	if s.shake > 0 or on == s.idx:
		if s.shake == 0: A.sfx.play("tick", .8, .6)
		var was: float = s.shake; s.shake += dt; var u: float = clampf(s.shake / HOLD, 0, 1); s.cracks.set_shader_parameter("split", u); s.node.position = s.pos + Vector3(sin(t * 71), 0, cos(t * 57)) * .05 * u + Vector3(0, -.10 * u, 0)
		if int(was * 7) != int(s.shake * 7): A.fx.chips(s.pos + Vector3(randf_range(-1.4, 1.4), .05, randf_range(-1.2, 1.2)), 3, Color(.62, .50, .66), 3.0, Vector3.ZERO, .14); A.sfx.play("tick", .5, .7 + u * .5, .1)
		if was < HOLD and s.shake >= HOLD: _give_way(s)
	if s.shake < HOLD: return
	s.drop += dt * (4 + 46 * (s.shake - HOLD)); s.node.position.y = -s.drop; s.shake += dt; s.node.visible = s.drop < 22
	if s.shake > HOLD + AWAY: s.up = false; s.age = .001; s.shake = 0.0; s.drop = 0.0; s.gone = 1.0; s.cracks.set_shader_parameter("split", 0.0)

## Nothing under you any more. A dash gets you out, right up to the last moment.
func _give_way(s: Dictionary) -> void:
	var k = A.kit; var here: bool = A.ground(k.pos) == s.idx and k.pos.y < .3 and k.state in [k.FREE, k.SLAM, k.DASH]; A.set_island(s.idx, PackedVector2Array()); A.fx.puff(s.pos, 10, Color(.93, .92, 1.0), 5); A.fx.chips(s.pos, 12, Color(.62, .50, .66), 6, Vector3.ZERO, .22); A.sfx.play("crack", .55, 1.2)
	if here and k.state != k.DASH: k.state = k.FALL; k.st = 0; k.vel = Vector3.ZERO; A.sfx.play("fall")
	for f: Node3D in A.foes: if not f.gone and not f.up() and A.ground(f.pos) < 0 and f.pos.distance_to(s.pos) < 3: f.state = f.FALLING; f.st = 0

## Whoever stands on a moving stone, or is in the air on the way to it, goes with it.
func _carry(s: Dictionary, d: Vector3) -> void:
	var k = A.kit; var here: bool = A.ground(k.pos) == s.idx and k.state != k.LEAP
	if here:
		k.pos += d; if k.state in [k.DASH, k.SLAM]: k.from += d; k.to += d
	elif k.state in [k.LEAP, k.NOVA] and A.ground(k.to) == s.idx: k.to += d
	var o = A.echo; if o.on and A.ground(o.pos) == s.idx: o.pos += d; o._last += d
	for f: Node3D in A.foes: if not f.gone and A.ground(f.pos) == s.idx: f.pos += d; f.home += d

func _collect(dt: float) -> void:
	var me: Vector3 = A.kit.pos + Vector3(0, .9, 0)
	for i in range(gems.size() - 1, -1, -1):
		var g: Array = gems[i]; g[2] += dt; if g[2] < 0: continue
		var n: MeshInstance3D = g[0]; n.scale = Vector3.ONE * minf(1, g[2] * 5); n.rotation.y += dt * 4.0; n.position.y = g[1].y + sin(A.real * 3.0 + g[1].x) * .08
		if me.distance_to(g[1]) < CATCH: A.sfx.play("gem", .7, .8 + .05 * (gems.size() % 9), .0, .0); A.fx.burst(g[1], 9, Fx.GOLD, 9, Vector3.ZERO, .06); A.fx.star(g[1], .9, Fx.GOLD, .12); A.score(1.0); A.got("gem"); n.queue_free(); gems.remove_at(i)
