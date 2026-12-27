extends Node3D
## Chests. One drops in when an island is done, or waits on a stone off to the side. Touch it, and what is in it flies to you.

const Craft := preload("res://craft.gd"); const Fx := preload("res://fx.gd")
const TINT := {"gems": Fx.GOLD, "light": Color(.62, .95, 1.0), "heal": Color(.30, .95, .62)}
var A; var list: Array = []; var box: Mesh; var lids := {}

func setup(arena) -> void:
	A = arena; var c := Craft.new(31); var wood := Color("46407e"); var dark := Color("2a2652"); var gold := Color("ffb52e")
	c.slab(Vector3(0, .34, 0), Vector3(1.30, .66, .86), Basis(), wood, .0, .08); c.slab(Vector3(0, .07, 0), Vector3(1.42, .16, .98), Basis(), dark, .0, .2); c.slab(Vector3(0, .64, 0), Vector3(1.38, .10, .94), Basis(), gold, .0, .2, .15)
	for x: float in [-1, 1]: c.slab(Vector3(x * .52, .34, 0), Vector3(.17, .70, .95), Basis(), gold, .0, .15, .10)
	box = c.done()
	for k: String in TINT:
		c = Craft.new(32); c.slab(Vector3(0, .13, .43), Vector3(1.30, .26, .86), Basis(), wood.lightened(.08), .0, .10); c.slab(Vector3(0, .31, .43), Vector3(1.10, .16, .62), Basis(), wood.lightened(.16), .0, .25)
		for x: float in [-1, 1]: c.slab(Vector3(x * .52, .17, .43), Vector3(.17, .40, .95), Basis(), gold, .0, .2, .10)
		c.slab(Vector3(0, .0, .90), Vector3(.34, .40, .12), Basis(), gold, .0, .2, .2); c.slab(Vector3(0, .0, .97), Vector3(.17, .22, .06), Basis(), TINT[k], .0, .2, .9); lids[k] = c.done()

func put(at: Vector3, what: String, falls := true, more := 1.0, after := Callable()) -> void:
	var n := Node3D.new(); add_child(n); n.position = at + Vector3(0, 13 if falls else 0, 0); var parts: Array = []
	for q: Array in [[box, Vector3.ZERO], [lids[what], Vector3(0, .68, -.43)]]: var m := MeshInstance3D.new(); m.mesh = q[0]; m.material_override = A.rides.metal; m.position = q[1]; n.add_child(m); parts.append(m)
	list.append({"node": n, "lid": parts[1], "at": at, "what": what, "y": 13.0 if falls else 0.0, "t": 0.0, "open": -1.0, "more": more, "then": after, "falls": falls})

func clear() -> void:
	for c: Dictionary in list: c.node.queue_free()
	list.clear()
## A chest that was left on a stone goes down with it.
func lost_with(at: Vector3, stone: Node3D) -> void:
	for i in range(list.size() - 1, -1, -1):
		var c: Dictionary = list[i]
		if c.open < 0 and not c.falls and c.at.distance_to(at) < 1.5: c.node.reparent(stone); list.remove_at(i)
func waiting() -> Array: return list.filter(func(c: Dictionary) -> bool: return c.open < 0)

func step(dt: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		var c: Dictionary = list[i]; c.t += dt; var n: Node3D = c.node
		if c.y > 0:
			c.y = maxf(0, 13.0 - 34.0 * c.t * c.t); n.position = c.at + Vector3(0, c.y, 0)
			if c.y <= 0: A.fx.puff(c.at, 12, Color(.93, .92, 1.0), 6); A.fx.ring(c.at, 3.0, TINT[c.what], .35); A.sfx.play("slam", .8, 1.2); A.kick(Vector3(0, 0, .25)); c.t = 0.0
			continue
		if c.open < 0:
			n.scale = Vector3.ONE * (1.0 + .10 * maxf(0, 1.0 - c.t * 6) * sin(c.t * 40)); c.lid.rotation.x = -.05 - .05 * maxf(0, sin(c.t * 5.0)) * step_(sin(c.t * 1.4))
			if fmod(c.t, .30) < dt: A.fx.burst(c.at + Vector3(randf_range(-.6, .6), .8, .3), 1, TINT[c.what], 1.5, Vector3.UP, .06, 5)
			if Vector2(A.kit.pos.x - c.at.x, A.kit.pos.z - c.at.z).length() < 1.7 and A.kit.pos.y < 1.2 and A.kit.state != A.kit.FALL: _open(c)
			continue
		c.open += dt; c.lid.rotation.x = -1.9 * minf(1, c.open * 7) + .25 * exp(-c.open * 5) * sin(c.open * 22)
		if c.open > 1.6: n.scale = Vector3.ONE * maxf(.01, 1.0 - (c.open - 1.6) * 5)
		if c.open > 1.8: n.queue_free(); list.remove_at(i)
func step_(x: float) -> float: return 1.0 if x > 0 else 0.0

func _open(c: Dictionary) -> void:
	c.open = 0.0; var p: Vector3 = c.at + Vector3(0, .5, 0); var tint: Color = TINT[c.what]; A.sfx.play("full", 1.0, 1.15); A.sfx.play("draw", .5, 1.5); A.fx.ring(c.at, 3.6, tint, .4); A.fx.star(p + Vector3(0, .4, 0), 2.0, tint, .18); A.fx.burst(p, 30, tint, 13, Vector3.UP, .08, 10); A.fx.light(p, tint, 7, .35, 8); A.freeze(.04)
	match c.what:
		"gems": A.fx.pay(c.at, roundi((26 + 5 * A.run_.n) * c.more), 0)
		"light": A.fx.pay(c.at, roundi((3 + A.run_.n) * c.more), 1)
		"heal": A.fx.pay(c.at, roundi(2 * c.more), 2); A.fx.pay(c.at, 1, 3)
	if c.then.is_valid(): (c.then as Callable).call()
