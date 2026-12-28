extends Node3D
## The floor of the throne in the last phase: a disc and six wedges that have come apart and drift. Whoever stands on one goes with it.
## A section that is struck too hard falls out of the sky, and comes back a while later. When it is all over they find each other again.

const T := preload("res://tune.gd"); const Throne := preload("res://throne.gd"); const Fx := preload("res://fx.gd")
const WIDE := 1.9; const AWAY := 6.5; const BACK := 5          # how far apart they drift, how long a fallen one stays away, and which one lies in front of him
var A; var area := {}; var list: Array = []; var apart := false; var whole := true; var wide := 0.0; var pull := 0.0; var t := 0.0; var glow := 0.0; var rest := 9.0; var line: Array = []; var size := Vector2.ZERO

func setup(arena, area_: Dictionary) -> void:
	A = arena; area = area_; var shapes: Array = Throne.sections()
	for k in 7: list.append({"node": area.pieces[k][0], "mat": area.pieces[k][1], "poly": shapes[k].poly, "way": shapes[k].way, "idx": A.add_island(), "off": Vector2.ZERO, "s": "", "t": 0.0, "y": 0.0, "hot": 0.0})
	line = A.outline[0]; size = Vector2(line[1], line[2])

## Which section is under this spot. -1: none.
func at(p: Vector3) -> int:
	var g: int = A.ground(p)
	for k in 7: if list[k].idx == g: return k
	return -1
func heart(k: int) -> Vector3: var m: Vector2 = Throne.heart(list[k].poly) if k else Vector2.ZERO; m += area.at + (list[k].off as Vector2); return Vector3(m.x, 0, m.y)
func missing() -> int: return list.filter(func(s: Dictionary) -> bool: return s.s in ["falls", "away"]).size()
func there(k: int) -> bool: return list[k].s in ["", "warn"]

func split() -> void:
	if apart: return
	apart = true; whole = false; t = 0.0; pull = 2.2; A.set_island(0, PackedVector2Array()); for s: Dictionary in list: _lay(s)
	line[1] = size.x + 3.0; line[2] = size.y + 3.0
func join() -> void:
	apart = false
	for s: Dictionary in list: if s.s == "warn": s.s = ""
## It glows: get off.
func warn(k: int) -> void:
	if list[k].s == "": list[k].s = "warn"; list[k].t = 0.0
## Struck. Down it goes, with whoever is on it.
func fall(k: int) -> void:
	var s: Dictionary = list[k]; if s.s in ["falls", "away"]: return
	var kit = A.kit; var here: bool = A.ground(kit.pos) == s.idx and kit.pos.y < .3 and kit.state in [kit.FREE, kit.SLAM]; s.s = "falls"; s.t = 0.0; A.set_island(s.idx, PackedVector2Array())
	for a: Array in A.fx.live: if is_instance_valid(a[0]) and a[1].get_shader_parameter("mode") in [8, 10] and Vector2(a[0].position.x - heart(k).x, a[0].position.z - heart(k).z).length() < 6.5: A.fx.drop(a)   # no cracks left hanging in the air
	var m := heart(k); for i in 7: A.fx.later(i * .03, func() -> void: A.fx.puff(m + Vector3(randf_range(-4, 4), 0, randf_range(-3, 3)), 4, Color(.80, .66, .96), 6); A.fx.chips(m + Vector3(randf_range(-4, 4), .1, randf_range(-3, 3)), 5, Throne.VIOLET2, 7, Vector3.ZERO, .26))
	if here:
		if T.v.falling < 1: kit.hurt(heart(k))   # no fall, but you were warned: it still costs a heart
		if kit.state != kit.DOWN: kit.spring()
	if A.echo.on and A.ground(A.echo.pos) < 0: A.echo.pos = A.back_on(A.echo.pos, .6)

func _lay(s: Dictionary) -> void:
	var o: Vector2 = area.at + (s.off as Vector2); var p := PackedVector2Array(); for v: Vector2 in s.poly: p.append(v + o)
	A.set_island(s.idx, p)

func step(dt: float) -> void:
	for s: Dictionary in list: s.mat.set_shader_parameter("split", glow)
	if whole: rest += dt; return
	t += dt; if apart: pull += ((1.0 - wide) * 15.0 - pull * 5.0) * dt; wide += pull * dt; glow = move_toward(glow, .30, dt * (.8 if t > .5 else 0.0))
	else: pull = 0.0; wide = move_toward(wide, 0.0, dt * (.35 + wide * .5)); glow = move_toward(glow, 0.0, dt * .5)
	var loose := clampf(wide, 0, 1) * (1.0 if apart else wide)
	for k in 7:
		var s: Dictionary = list[k]; s.t += dt; var w: Vector2 = s.way; var o: Vector2 = w * (wide * WIDE + .42 * sin(t * .55 + k * 1.7) * loose) + w.orthogonal() * .40 * sin(t * .41 + k * 2.3) * loose; if k == 0: o = Vector2(sin(t * .47), cos(t * .39)) * .30 * loose
		var by := o - (s.off as Vector2); if s.s in ["", "warn"]: A.path._carry(s, Vector3(by.x, 0, by.y))
		s.off = o; s.hot = move_toward(s.hot, 1.0 if s.s == "warn" else 0.0, dt * 6.0)
		match s.s:
			"falls": s.y -= (2.0 + 34.0 * s.t) * dt; if s.t > 1.3: s.s = "away"; s.t = 0.0
			"away": s.y = -40.0; if s.t > AWAY or not apart: s.s = "back"; s.t = 0.0
			"back": s.y = -26.0 * pow(1.0 - clampf(s.t / 1.1, 0, 1), 2.6) + .4 * sin(clampf(s.t / 1.1, 0, 1) * PI); if s.t >= 1.1: s.s = ""; s.y = 0.0; A.fx.ring(heart(k), 5.0, Fx.WHITE, .35); A.fx.puff(heart(k), 9, Color(.86, .76, 1.0), 6); A.sfx.play("land", .8, .7)
		if s.s in ["", "warn"]: _lay(s)
		s.node.position = Vector3(o.x, s.y, o.y); s.node.visible = s.y > -36.0; s.mat.set_shader_parameter("hot", s.hot)
	var kit = A.kit; if apart and t < 1.2 and kit.state == kit.FREE and kit.pos.y < .3 and A.ground(kit.pos) < 0: kit.pos = A.back_on(kit.pos, .5)   # nobody falls in just because it opens
	if A.echo.on and not A.echo.riding and A.ground(A.echo.pos) < 0: A.echo.pos = A.back_on(A.echo.pos, .5)
	if not apart and wide <= .001 and list.all(func(s: Dictionary) -> bool: return s.s == ""): _close()

## One floor again.
func _close() -> void:
	whole = true; rest = 0.0; for s: Dictionary in list: s.off = Vector2.ZERO; s.y = 0.0; s.s = ""; s.hot = 0.0; A.set_island(s.idx, PackedVector2Array()); s.node.position = Vector3.ZERO; s.node.visible = true; s.mat.set_shader_parameter("hot", 0.0)
	A.set_island(0, _outline()); line[1] = size.x; line[2] = size.y; A.fx.ring(Vector3(area.at.x, 0, area.at.y), 15.0, Fx.GOLD, .8); A.fx.ring(Vector3(area.at.x, 0, area.at.y), 9.0, Fx.WHITE, .5); A.sfx.play("slam", .9, .6); A.kick(Vector3(0, 0, .3))
func _outline() -> PackedVector2Array:
	var p := PackedVector2Array(); for v: Vector2 in area.polys[0]: p.append(v + area.at)
	return p
## You leave: the place is as it was.
func over() -> void:
	for s: Dictionary in list: if is_instance_valid(s.node): s.node.position = Vector3.ZERO; s.node.visible = true; s.mat.set_shader_parameter("hot", 0.0); s.mat.set_shader_parameter("split", 0.0)
