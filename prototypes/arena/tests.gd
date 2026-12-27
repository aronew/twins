extends Node
## Plays every move by itself and checks the result. Run: godot --headless --path . res://tests.tscn

const Arena := preload("res://arena.gd"); const T := preload("res://tune.gd"); const H := 1.0 / 120
var A; var bad := 0; var good := 0

func check(what: String, ok: bool, extra: Variant = "") -> void:
	if ok: good += 1
	else: bad += 1
	print("  ", "ok   " if ok else "FAIL ", what, "" if str(extra) == "" else "   (%s)" % str(extra))

func fresh(style := "cross") -> void:
	if A: A.free()
	T.v = T.fresh(); seed(7); A = Arena.new(); A.auto = false; add_child(A); T.v = T.fresh(); A.paused = false; A.hud.menu = false; A._wipe(); A.mode = "test"; A.meter = 0; A.style = style; A.kit.reset(Vector3.ZERO); A.kit.safe = 0; A._camera(0, true)

func foe(kind: String, x: float, z := 0.0, idle := true) -> Node3D:
	var f: Node3D = A.spawn(kind, Vector3(x, 0, z), idle); f.state = f.MOVE; f.visible = true; return f

## Run for a time. what holds: fire, blade, move, aim_at; presses happen on the first step.
func go(sec: float, what := {}) -> void:
	var n := roundi(sec / H)
	for i in n:
		var it: Dictionary = Arena.nothing(); var at: Vector3 = what.get("at", A.kit.pos + A.kit.aim * 5); it.aim_at = Vector3(at.x, .6, at.z); var a: Vector3 = at - A.kit.pos; a.y = 0; it.aim = a.normalized() if a.length() > .1 else A.kit.aim
		it.move = what.get("move", Vector3.ZERO); it.fire = what.get("fire", false); it.blade = what.get("blade", false)
		if i == 0: for k: String in ["fire_p", "blade_p", "dash_p", "swap_p", "twin_p", "nova_p"]: it[k] = what.has(k)
		A.step(H, it)
		if i % 2 == 0: A.show_all(H * 2)

func until(cond: Callable, limit: float, what := {}) -> float:
	var t := 0.0
	while t < limit and not cond.call(): go(H, what); t += H
	return t

## Any script error anywhere counts as a failure, even if the game carries on.
class Errors extends Logger:
	var n := 0; var first := ""
	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _notify: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		n += 1; if first == "": first = "%s:%d %s %s" % [file, line, code, rationale]

func _ready() -> void:
	var errors := Errors.new(); OS.add_logger(errors)
	var t0 := Time.get_ticks_msec()
	# parts can run side by side: -- moves, -- moves _air_and_slams _shared, or -- play dance
	var a := OS.get_cmdline_user_args()
	if a.is_empty() or a[0] == "moves": for part: String in a.slice(1) if a.size() > 1 else ["_moving", "_guns", "_blade", "_combos", "_flow", "_air_and_slams", "_styles", "_echo", "_nova", "_shared", "_foes", "_cards", "_rides"]: await call(part)
	if a.is_empty() or a[0] == "play": await _soak([a[1]] if a.size() > 1 else ["cross", "dance", "bounce", "thread", "encore", "tag"])
	OS.remove_logger(errors); check("no script errors", errors.n == 0, "%d, first: %s" % [errors.n, errors.first])
	print("%d passed, %d failed, %.1f s" % [good, bad, (Time.get_ticks_msec() - t0) * .001]); get_tree().quit(1 if bad else 0)

func _moving() -> void:
	print("Moving"); fresh(); go(.10, {"move": Vector3.RIGHT}); check("full speed within 0.1 s", A.kit.vel.length() > 7.6, A.kit.vel.length()); go(.08); check("stops within 0.08 s", A.kit.vel.length() < .1, A.kit.vel.length())
	fresh(); A.kit.aim = Vector3.RIGHT; go(.2, {"dash_p": 1, "at": Vector3(9, 0, 0)}); check("a dash covers 5 m", absf(A.kit.pos.x - 5.0) < .5, A.kit.pos.x); check("Echo stands where it began", A.echo.on and A.echo.pos.length() < .1); check("one dash left", A.kit.charges < 1.3, A.kit.charges)
	go(1.2); check("Echo fades after 1.5 s", A.echo.on); go(.2); check("  and is gone", not A.echo.on)
	fresh(); go(3, {"move": Vector3.RIGHT}); check("walking stops at the edge", A.ground(A.kit.pos) == 0 and A.kit.state == A.kit.FREE, A.kit.pos.x)
	go(.7, {"dash_p": 1, "move": Vector3(1, 0, -.2)}); check("a dash over the edge leaps to the next island", A.ground(A.kit.pos) == 1, A.kit.pos)
	fresh(); A.kit.pos = Vector3(8.5, 0, 6.5); go(.3, {"dash_p": 1, "move": Vector3(1, 0, 1)}); check("a dash into nothing falls", A.kit.state == A.kit.FALL or A.kit.state == A.kit.LEAP, A.kit.state); go(1.0); check("  and pops back on land", A.kit.state == A.kit.FREE and A.ground(A.kit.pos) == 0)
	fresh(); T.v.falling = 0; A.kit.pos = Vector3(8.5, 0, 6.5); go(.5, {"dash_p": 1, "move": Vector3(1, 0, 1)}); check("with falling off, it stops at the edge", A.ground(A.kit.pos) == 0 and A.kit.state == A.kit.FREE)
	fresh(); go(.05, {"blade_p": 1, "blade": true}); go(.02, {"dash_p": 1, "move": Vector3.UP * 0 + Vector3.RIGHT}); check("a dash cancels a cut", A.kit.state == A.kit.DASH and A.kit.cut_t < 0)
	fresh(); go(.16, {"dash_p": 1, "move": Vector3.RIGHT}); A.frozen = .1; go(.04, {"dash_p": 1, "move": Vector3.RIGHT}); go(.10, {"move": Vector3.RIGHT}); check("a press during a freeze still counts", A.kit.state == A.kit.DASH)

func _guns() -> void:
	print("Guns"); fresh(); var f := foe("shell", 5); f.armour = false; f.full = 5000; f.hp = 5000; go(4, {"fire": true, "at": Vector3(5, 0, 0)}); check("both guns do about 100 a second", absf((5000 - f.hp) / 4 - 100) < 12, (5000 - f.hp) / 4)
	fresh(); f = foe("beetle", 5); var t := until(func() -> bool: return not is_instance_valid(f) or f.gone, 5, {"fire": true, "at": Vector3(5, 0, 0)}); check("guns kill a beetle in about 1.8 s", t > 1.5 and t < 2.2, t)
	fresh(); f = foe("beetle", 5); t = until(func() -> bool: return f.dazed > 0, 3, {"fire": true, "at": Vector3(5, 0, 0)}); check("40% of its health in shots dazes it", f.hp <= 109 and f.hp > 80, f.hp)
	# same start, but dash in and cut once it sees stars
	fresh(); f = foe("beetle", 5); t = until(func() -> bool: return f.dazed > 0, 3, {"fire": true, "at": Vector3(5, 0, 0)}); go(.10, {"dash_p": 1, "at": f.pos, "move": Vector3.RIGHT}); t += .10; var i := 0
	while is_instance_valid(f) and not f.gone and t < 4: go(H, {"blade": true, "blade_p": 1} if i % 12 == 0 else {"at": f.pos}); t += H; i += 1
	check("mixing gun and blade is faster", t < 1.5, t)

func _blade() -> void:
	print("Blade"); fresh(); var f := foe("beetle", 1.7); go(.09, {"blade_p": 1, "at": f.pos}); check("the first cut lands in 0.07 s for 30", absf(f.hp - 150) < 1, f.hp); check("  and charges a shot", A.kit.loaded == 1)
	fresh(); f = foe("beetle", 3.0); go(.2, {"blade_p": 1, "at": f.pos}); check("you step in to reach it", f.hp < 180, f.hp)
	fresh(); f = foe("shell", 2.0); f.facing = Vector3.LEFT; go(.2, {"blade_p": 1, "at": f.pos}); check("a shield stops the blade from the front", f.hp == 500, f.hp)
	fresh(); f = foe("shell", 2.0); f.facing = Vector3.RIGHT; T.v.foe_speed = 0; go(.1, {"blade_p": 1, "at": f.pos}); check("  but not from behind", f.hp < 500, f.hp)
	fresh(); f = foe("beetle", 3.0); var g := foe("mite", 4.6); go(.2, {"dash_p": 1, "blade_p": 1, "move": Vector3.RIGHT}); check("a dash slash cuts everything in the path", f.hp <= 130 and g.hp <= 10, [f.hp, g.hp]); check("  and is counted", A.counts.has("slash"))
	fresh(); f = foe("beetle", 3.0); go(.2, {"dash_p": 1, "move": Vector3.RIGHT}); go(.05, {"blade_p": 1}); check("pressing Blade just after the dash also works", f.hp <= 130, f.hp)
	fresh(); f = foe("beetle", 8); A.shots.foe_fire(Vector3(2.6, 0, 0), Vector3.LEFT, true); go(.09, {"at": f.pos}); go(.6, {"blade_p": 1, "at": f.pos}); check("a cut sends a diamond back", A.counts.has("return") and f.hp < 180, f.hp)
	fresh(); A.shots.foe_fire(Vector3(2.0, 0, 0), Vector3.LEFT, false); go(.3, {"blade_p": 1, "at": Vector3(5, 0, 0)}); check("a round bullet ignores the blade", A.kit.safe > 0)

func _flow() -> void:
	print("Flow"); fresh(); var f := foe("beetle", 5.0); var t := until(func() -> bool: return f.hp < f.full, 1, {"blade": false, "blade_p": 1, "at": f.pos}); check("one press reaches an enemy 5 m away in 0.15 s", t <= .15, t)
	fresh(); f = foe("beetle", 3.0); f.full = 900; f.hp = 900; go(.13, {"dash_p": 1, "blade_p": 1, "move": Vector3.RIGHT, "at": f.pos}); _cuts(1, f.pos); go(.25, {"fire_p": 1, "at": f.pos}); check("a dash slash counts as the first cut of a gun-cut", A.counts.has("slash") and A.counts.has("guncut"), A.counts)
	fresh(); f = foe("mite", 1.6); f.hp = 20; A.kit.charges = 0; go(.12, {"blade_p": 1, "at": f.pos}); check("a blade kill gives a dash back", A.kit.charges >= 1, A.kit.charges); check("  and a burst of speed", A.kit.boost > 0)
	fresh(); f = foe("beetle", 1.7); f.full = 900; f.hp = 900; t = 0; while f.hp > 790 and t < 2: go(H, {"blade_p": 1, "at": f.pos} if fmod(t, .05) < H else {"at": f.pos}); t += H
	check("three cuts land inside half a second", t < .5, t)

func _cuts(n: int, at: Vector3) -> void:
	for i in n: go(.10, {"blade_p": 1, "at": at, "blade": true}); go(.12, {"at": at})

func _combos() -> void:
	print("Combos"); fresh(); var f := foe("beetle", 1.7); f.full = 900; f.hp = 900; _cuts(3, f.pos); go(.1); check("the third cut launches", f.pos.y > .3 and A.counts.has("launch"), f.pos.y)
	fresh(); f = foe("beetle", 1.7); f.full = 900; f.hp = 900; _cuts(3, f.pos); var was: float = f.hp; _cuts(3, f.pos); check("Blade again follows it into the air", A.counts.has("air") and A.kit.pos.y > .5 and f.pos.y > .8, [A.kit.pos.y, f.pos.y]); check("  three more cuts land up there", was - f.hp >= 89, was - f.hp); _cuts(1, f.pos); go(.4); check("  and the fourth drives it down", A.counts.has("spike") and f.pos.y == 0 and A.kit.pos.y == 0, [f.pos.y, A.kit.pos.y])
	fresh(); f = foe("beetle", 1.7); f.full = 900; f.hp = 900; _cuts(3, f.pos); go(.1)
	var top: float = 0.0; var air := 0.0
	while f.pos.y > 0 and air < 5: go(H, {"fire": true, "at": f.pos}); air += H; top = maxf(top, f.pos.y)
	check("shots hold it in the air", air > 1.6 and A.counts.has("juggle"), "%.1f s, %.1f m" % [air, top])
	fresh(); f = foe("beetle", 1.7); f.full = 900; f.hp = 900; _cuts(3, f.pos); go(1.1); check("without shots it is down within a second", f.pos.y == 0, f.pos.y)
	fresh(); f = foe("beetle", 1.7); f.full = 900; f.hp = 900; var g := foe("beetle", 5.0); _cuts(3, f.pos); go(.16, {}); go(.10, {"dash_p": 1, "blade_p": 1, "move": Vector3.RIGHT, "at": Vector3(9, 0, 0)}); go(.5); check("Dash, Blade on a launched enemy spikes it", A.counts.has("spike"), A.counts); check("  into its friend", g.hp < 180, g.hp); check("  and you land on your feet", A.kit.state == A.kit.FREE and A.kit.pos.y == 0)
	fresh(); f = foe("beetle", 1.7); f.full = 900; f.hp = 900; _cuts(2, f.pos); var x: float = f.pos.x; var kx: float = A.kit.pos.x; go(.3, {"fire_p": 1, "fire": true, "at": f.pos}); check("cut, cut, Fire is a gun-cut", A.counts.has("guncut")); check("  it throws the enemy", f.pos.x > x + 1.0, f.pos.x - x); check("  and slides you back", A.kit.pos.x < kx - 1.0, A.kit.pos.x - kx)

func _air_and_slams() -> void:
	print("Slams"); fresh(); var m: Array = []
	for i in 4: m.append(foe("mite", 2.6 + i * .8, (i % 2) * 1.6 - .8)); m[i].full = 400; m[i].hp = 400
	foe("mite", 7.0, -3.2)
	go(.30, {"blade_p": 1, "blade": true, "at": Vector3(3, 0, 0)}); check("holding Blade starts a slam", A.kit.state == A.kit.SLAM); go(.32, {"blade": true, "at": Vector3(3, 0, 0)}); check("it hits everything around", m.all(func(f: Node3D) -> bool: return f.hp < 400)); go(.12); check("small ones pop up", m[0].pos.y > .4, m[0].pos.y); check("it charges three shots", A.kit.loaded >= 3, A.kit.loaded)
	go(1.0, {"fire": true, "at": m[2].pos}); check("charged shots play pinball", A.counts.has("pinball"), A.counts)
	fresh(); var f := foe("mite", 18.5, -3.2); f.full = 900; f.hp = 900; A.kit.pos = Vector3(10.2, 0, -1.5); go(.1, {"dash_p": 1, "move": Vector3(1, 0, -.25)}); go(.7, {"blade_p": 1}); check("Blade in a leap is a meteor", A.counts.has("meteor") and f.hp < 830, f.hp)
	print("Edges"); fresh(); f = foe("mite", 10.4); f.push(Vector3(14, 0, 0)); go(1.2); check("a hard shove off the edge is a ring-out", A.counts.has("ring") and A.kills == 1)
	fresh(); T.v.ringouts = 0; f = foe("mite", 10.4); f.push(Vector3(14, 0, 0)); go(1.2); check("  unless ring-outs are off", is_instance_valid(f) and not f.gone and A.ground(f.pos) == 0)

func _styles() -> void:
	print("Crossfire"); fresh("cross"); var f := foe("shell", 2.5); f.facing = Vector3.LEFT; T.v.foe_speed = 0; A.kit.aim = Vector3.RIGHT; go(.20, {"dash_p": 1, "move": Vector3.RIGHT}); go(.5, {"fire": true, "at": f.pos}); check("caught between you, it is crossfired", A.counts.has("cross")); check("  and its armour cracks", not f.armour)
	fresh("cross"); T.v.echo_moves = 0; f = foe("shell", 5.0); f.armour = false; f.full = 9000; f.hp = 9000; go(.18, {"dash_p": 1, "move": Vector3.LEFT}); go(.6, {"fire": true, "at": f.pos}); check("both on one side is not a Crossfire", not A.counts.has("cross"))
	fresh("cross"); go(.2, {"dash_p": 1, "move": Vector3.RIGHT}); var p: Vector3 = A.kit.pos; go(.02, {"swap_p": 1}); check("Swap trades places", A.kit.pos.distance_to(Vector3.ZERO) < .3 and A.echo.pos.distance_to(p) < .3); go(.05, {"swap_p": 1}); check("  once for each Echo", A.kit.pos.distance_to(Vector3.ZERO) < .3)
	fresh("cross"); f = foe("beetle", 2.4); f.full = 9000; f.hp = 9000; go(.2, {"dash_p": 1, "move": Vector3.RIGHT}); var hp: float = f.hp; _cuts(2, f.pos); check("Echo shoots what you cut", A.dealt.echo > 0 and f.hp < hp - 60, A.dealt.echo)
	print("Blade Dance"); fresh("dance"); var m: Array = []
	for i in 5: m.append(foe("beetle", 1.6 + i * .75, (i % 2) * .8 - .4)); m[i].full = 2000; m[i].hp = 2000
	go(.2, {"dash_p": 1, "blade_p": 1, "move": Vector3.RIGHT}); check("a dash slash marks the crowd", m.all(func(q: Node3D) -> bool: return q.marks == 1)); var before: float = m[0].hp; var t := H; go(.07); go(H, {"swap_p": 1}); check("Swap starts it, and the enemies hold still", A.echo.dancing and A.hold); t += until(func() -> bool: return not A.echo.dancing, 3); check("everyone is cut at once", m.all(func(q: Node3D) -> bool: return q.hp <= 1871), [before, m.map(func(q: Node3D) -> float: return q.hp)]); check("  in under a second", t < 1.0, t); check("  and time moves again", not A.hold)
	fresh("dance"); go(.1, {"swap_p": 1}); check("with no marks, Swap does nothing", not A.echo.dancing and not A.hold)
	fresh("dance"); m = []; for i in 3: m.append(foe("beetle", 1.6 + i * .75)); m[i].full = 2000; m[i].hp = 2000
	go(.2, {"dash_p": 1, "blade_p": 1, "move": Vector3.RIGHT}); go(.07); go(H, {"swap_p": 1}); m[2].hurt(9999, "gun", Vector3.ZERO, "kit"); t = 0; while A.echo.dancing and t < 1.5: go(.02); t += .02; await get_tree().process_frame
	check("an enemy that dies first does not stop the dance", t < 1.0 and not A.hold and m[0].hp <= 1890 and m[1].hp <= 1890, t)
	print("Ricochet"); fresh("bounce"); f = foe("beetle", 0, 5.0); go(.2, {"dash_p": 1, "move": Vector3.RIGHT}); go(1.0, {"fire": true, "at": Vector3(0, 0, 0)}); check("shooting Echo hits an enemy off to the side", f.hp < 100 or f.gone, f.hp); check("  for double damage", A.dealt.echo > A.dealt.gun)
	print("Thread"); fresh("thread"); m = [foe("beetle", 2, 1.0), foe("beetle", 2.5, 2.0), foe("mite", 3, 1.5)]; for q: Node3D in m: q.full = 2000; q.hp = 2000
	go(.2, {"dash_p": 1, "move": Vector3.RIGHT}); go(.75, {"move": Vector3(-.35, 0, 1).normalized()}); var caught := m.filter(func(q: Node3D) -> bool: return is_instance_valid(q) and not q.gone and q.tangled > 0); check("the string tangles what it sweeps", caught.size() >= 2, caught.size())
	var one: Node3D = caught[0]; var two: Node3D = caught[1]; two.pos = one.pos + Vector3(-2.4, 0, 2.6); var spread: float = one.pos.distance_to(two.pos); go(.02, {"swap_p": 1}); go(.45); check("Swap yanks the caught ones together", A.counts.has("style") and one.pos.distance_to(two.pos) < spread * .6, [spread, one.pos.distance_to(two.pos)])
	print("Encore"); fresh("encore"); f = foe("shell", 6); f.armour = false; f.full = 9000; f.hp = 9000; go(1.5, {"fire": true, "at": f.pos}); go(.2, {"dash_p": 1, "move": Vector3(0, 0, 1)}); hp = A.dealt.echo; go(2.0); check("Echo replays your shots", A.dealt.echo > hp + 60, A.dealt.echo - hp); check("  while you rest", not A.kit.firing)
	fresh("encore"); go(1.0); go(1.0, {"move": Vector3.RIGHT}); go(1.6); p = A.kit.pos; go(.02, {"swap_p": 1}); check("Swap takes you back three seconds", A.kit.pos.x < p.x - 2, "%.1f to %.1f" % [p.x, A.kit.pos.x])
	print("Relay"); fresh("tag"); f = foe("beetle", 6.4); f.full = 9000; f.hp = 9000; go(.2, {"dash_p": 1, "move": Vector3.RIGHT}); go(.12, {"blade_p": 1, "at": f.pos}); check("a cut lifts it for Echo", f.ball.get("to", "") == "echo", f.ball); go(.25); check("Echo cuts through it, and it is your turn", f.ball.get("to", "") == "kit" and A.echo.rally == 1); var n := 0
	for i in 400:
		if f.ball.get("to", "") == "kit" and f.ball.t > .1 and A.kit.cut_t < 0: go(H, {"blade_p": 1, "at": f.pos}); n += 1
		else: go(H, {"at": f.pos})
	check("you can keep taking turns", A.echo.rally >= 8, A.echo.rally); hp = f.hp; go(.02, {"swap_p": 1}); go(.4); check("Swap finishes it together", f.hp < hp - 100 and A.echo.the_ball == null, hp - f.hp)

func _echo() -> void:
	print("Echo fights alone"); fresh("dance"); var f := foe("beetle", 3.0); f.full = 900; f.hp = 900; go(.13, {"dash_p": 1, "move": Vector3(0, 0, 1)}); var t := until(func() -> bool: return f.hp < f.full, 1); check("Echo reaches an enemy within 0.2 s of appearing", t + .13 < .25, t + .13); go(.45); check("  and keeps cutting", f.hp <= 900 - 14 * 3, f.hp); check("  and marks it for Blade Dance", f.marks > 0, f.marks)
	fresh("dance"); var m: Array = []; for i in 4: m.append(foe("mite", 2.0 + i * 1.6, (i % 2) * 3.0 - 1.5)); m[i].full = 900; m[i].hp = 900
	go(.13, {"dash_p": 1, "move": Vector3(0, 0, 1)}); go(1.5); var n := m.filter(func(q: Node3D) -> bool: return q.hp < q.full).size(); check("one Echo gets round to several enemies", n >= 3, n); go(.6); check("  then leaves", not A.echo.on)
	fresh("cross"); go(.13, {"dash_p": 1, "move": Vector3.RIGHT}); go(.9); check("with nobody left, Echo runs beside you", A.echo.pos.distance_to(A.kit.pos) < 2.6, A.echo.pos.distance_to(A.kit.pos))
	fresh("cross"); f = foe("beetle", 4.0); f.full = 9000; f.hp = 9000; go(.13, {"dash_p": 1, "move": Vector3(-.2, 0, 1)}); go(.8, {"fire": true, "at": f.pos}); var a: Vector3 = (A.kit.pos - f.pos).normalized(); var b: Vector3 = (A.echo.pos - f.pos).normalized(); check("Crossfire: Echo is on the far side of whoever you shoot", a.dot(b) < 0 and A.counts.has("cross"), a.dot(b))
	fresh("bounce"); f = foe("beetle", 0, 6.0); f.full = 9000; f.hp = 9000; go(.13, {"dash_p": 1, "move": Vector3.RIGHT}); go(.6); var e: Vector3 = A.echo.pos; check("Ricochet: Echo goes off to fight", e.length() > 1, e); go(.4, {"at": e}); e = A.echo.pos; go(.3, {"at": e}); check("  and stands still when you point at them", A.echo.pos.distance_to(e) < .1, A.echo.pos.distance_to(e))
	fresh("dance"); f = foe("shell", 4.0); f.facing = Vector3.LEFT; T.v.foe_speed = 0; go(.13, {"dash_p": 1, "move": Vector3(0, 0, 1)}); go(.4); check("Echo goes round a shield", f.hp < 500 and f.armour, f.hp)
	fresh(); A.kit.pos = Vector3(9.4, 0, 0); f = foe("mite", 17.6, -2.5); f.full = 900; f.hp = 900; go(.13, {"dash_p": 1, "move": Vector3.LEFT}); var over := 0
	for i in 180: go(H); over += 1 if A.echo.on and A.echo.act == "" and A.ground(A.echo.pos) < 0 else 0
	check("Echo never stands on nothing", over == 0, over)

func _nova() -> void:
	print("Super"); fresh(); A.practice(); check("practice starts with both supers ready", A.nova_ready() and A.meter >= T.v.twin_need); A.start_fight(); A.cards.t = 1; A.cards.pick(0); check("  and a run with one of them, once you have picked it", A.nova_ready() and A.meter < T.v.twin_need); fresh(); var m: Array = [foe("beetle", 5.0), foe("mite", 6.2, 1.0), foe("shell", 6.6, -1.2)]; m[0].full = 900; m[0].hp = 900; m[1].full = 900; m[1].hp = 900; var far := foe("mite", -7, 0)
	go(.1, {"nova_p": 1, "at": m[0].pos}); check("it needs half a bar", A.kit.state == A.kit.FREE); go(.4); A.score(16); go(.05, {"nova_p": 1, "at": m[0].pos}); check("  and then costs half", A.kit.state == A.kit.NOVA and absf(A.meter - 1) < .1, A.meter)
	go(.35, {"at": m[0].pos}); check("Kit goes up", A.kit.pos.y > 3, A.kit.pos.y); check("  the world slows down", A.foe_time() < .2); check("  and nothing can touch you", not A.kit.can_be_hit())
	var t := until(func() -> bool: return m[0].hp < 900, 1, {"at": m[0].pos}); check("the blast lands about 0.6 s after the press", t + .4 > .5 and t + .4 < .8, t + .4); check("  on everyone near", m.all(func(q: Node3D) -> bool: return q.hp < q.full), m.map(func(q: Node3D) -> float: return q.hp)); check("  and nobody far", far.hp == far.full); check("  it splits shields", not m[2].armour)
	var hp: float = m[0].hp; go(1.0); check("it goes on hurting them", m[0].hp < hp - 15, hp - m[0].hp); check("Kit is back on the ground", A.kit.state == A.kit.FREE and A.kit.pos.y == 0); check("the light goes out", not A.power.lamp.visible and not A.power.held.visible and A.power.balls.is_empty())
	fresh(); foe("beetle", 5.0).full = 900; A.meter = 30; go(.55, {"nova_p": 1, "at": Vector3(5, 0, 0)}); go(.10); go(.45, {"blade_p": 1}); check("Blade after the throw dives after it", A.counts.has("dive") and A.kit.pos.x > 2.5, A.kit.pos.x)
	fresh(); A.meter = 30; go(.60, {"nova_p": 1, "at": Vector3(5, 0, 0)}); go(.45, {"dash_p": 1, "move": Vector3.LEFT}); check("a dash pressed in the air happens on landing", A.kit.pos.x < -2, A.kit.pos.x)
	fresh(); A.kit.pos = Vector3(9.8, 0, 0); A.meter = 30; go(1.3, {"nova_p": 1, "at": Vector3(30, 0, 0)}); check("aimed off the edge, it still lands on ground", A.ground(A.kit.pos) == 0 and A.counts.has("nova"))
	fresh("encore"); foe("beetle", 5.0).full = 900; A.meter = 30; go(1.0, {"nova_p": 1, "at": Vector3(5, 0, 0)}); go(.3); go(.13, {"dash_p": 1, "move": Vector3(0, 0, 1)}); A.dealt.echo = 0.0; m = [foe("beetle", 5.4, .4)]; m[0].full = 9000; m[0].hp = 9000; go(2.5); check("Encore: Echo throws it again", m[0].hp < 9000 - 60, 9000 - m[0].hp)
	var hurt := []; var gap := []; var still := []
	for l in 3:
		fresh(); A.deck.supers = [l]; A.meter = 30; var c: Node3D = foe("beetle", 5.0); c.full = 9000; c.hp = 9000; go(2.5, {"nova_p": 1, "at": Vector3(5, 0, 0)}); hurt.append(9000.0 - c.hp)
		fresh(); A.deck.supers = [l]; A.meter = 30; var two: Array = [foe("beetle", 5.0, 1.6), foe("beetle", 5.0, -1.6)]
		for q: Node3D in two: q.full = 9000; q.hp = 9000
		go(1.0, {"nova_p": 1, "at": Vector3(5, 0, 0)}); go(.3); var was: Vector3 = two[0].pos; go(.7); gap.append(two[0].pos.distance_to(two[1].pos)); still.append(two[0].pos.distance_to(was))
	check("all three supers hurt a lone enemy the same", hurt.max() < hurt.min() * 1.1, hurt); check("Cyclone pulls them in", gap[1] < gap[0] - 1, gap); check("Crystalfall holds them still", still[2] < .3, still)
	fresh(); A.practice(); A.next_super(); check("V changes the super", A.power.title() == "Cyclone" and A.hud.says.size() > 0)
	print("Blood stays in bounds"); fresh(); for i in 60: A.fx.stain(Vector3(randf_range(-14, 14), 0, randf_range(-14, 14)), 1.4)
	var out := 0
	for i in 150: var x: Transform3D = A.fx.stains.multimesh.get_instance_transform(i); if x.basis.x.length() > .01 and A.ground(x.origin) < 0: out += 1
	check("no stain hangs in the air", out == 0, out); T.v.blood = 0; A.show_all(H); A.fx._dry(); A.fx.stain(Vector3.ZERO, 1); A.fx.bits.clear(); A.fx.bleed(Vector3.UP, 9); check("the blood slider turns it off", A.fx.bits.is_empty())
	fresh(); A.impact(Vector3.ZERO); var first: float = A.ink; A.ink = 0; go(.4); A.impact(Vector3.ZERO); check("impact frames come at most once a second", first > 0 and A.ink <= 0, A.ink)

func _shared() -> void:
	print("Shared ideas"); fresh(); A.shots.foe_fire(Vector3(1.6, 0, 0), Vector3.LEFT, false); go(.12, {"dash_p": 1, "move": Vector3.RIGHT}); check("dashing through a bullet slows the world", A.slip_t > 0 and A.counts.has("slip")); check("  and Echo stays longer", A.echo.left > 2.5, A.echo.left); check("  and it did not hurt", A.stain == 0)
	fresh(); A.shots.foe_fire(Vector3(1.5, 0, 0), Vector3.LEFT, false); A.mode = "fight"; A.clear_t = 0; A.wave = 1; go(.4); check("a bullet costs a heart", A.kit.hearts == 2, A.kit.hearts)
	fresh(); var m: Array = [foe("beetle", 3), foe("shell", -3), foe("mite", 0, 4)]; m[0].full = 900; m[0].hp = 900; go(.05, {"twin_p": 1}); check("Twin Strike needs a full bar", A.twin_t < 0); A.score(99); go(1.2, {"twin_p": 1}); check("  then hits everyone", m[0].hp < 700 and A.counts.has("twin"), m[0].hp); check("  and lets go of time", not A.hold and A.twin_t < 0); fresh(); A.score(99); foe("mite", 40, 0); go(.1, {"twin_p": 1}); check("  and is not wasted when nobody is on screen", A.meter == T.v.twin_need and A.twin_t < 0)

func _foes() -> void:
	print("Fairness"); fresh(); A.mode = "fight"; A.wave = 1; A.kit.hearts = 99
	for i in 8: foe("beetle", 6.5 * cos(i * .78), 6.5 * sin(i * .78), false)
	for i in 6: foe("mite", 5.5 * cos(i), 5.5 * sin(i), false)
	var most := 0; var early := 0.0; var first := 0.0; T.v.dash_charges = 0
	for i in 1200:
		var n := 0
		for f: Node3D in A.foes: if f.attacking(): n += 1
		most = maxi(most, n); A.kit.safe = 1; go(H); if A.shots.theirs.size() and first == 0: first = i * H
	check("never more than three attack at once", most <= 3 and most > 0, most); early = first; check("they do shoot", early > 0, early)
	fresh(); var f := foe("beetle", 5, 0, false); f.wait = 0; A.mode = "fight"; var t := until(func() -> bool: return f.state == f.WARN, 3); t = until(func() -> bool: return A.shots.theirs.size() > 0, 3); check("a beetle warns for at least 0.4 s", t >= .4, t)
	fresh(); f = foe("shell", 5, 0, false); f.wait = 0; f.facing = Vector3.LEFT; A.mode = "fight"; until(func() -> bool: return f.state == f.WARN, 3); t = until(func() -> bool: return f.state == f.STRIKE, 3); check("a charge warns for at least 0.7 s", t >= .7, t)
	fresh(); f = foe("shell", 0, 0, false); f.pos = Vector3(5.4, 0, -1.5); f.facing = Vector3(0, 0, 1); A.kit.pos = Vector3(5.4, 0, 6); f.wait = 0; A.mode = "fight"; go(2.2); check("bait it into a rock and it is dazed", f.dazed > 0, f.pos)

## Picking cards, and what each one does.
func hold(id: String) -> void: A.deck.take(id)
func _cards() -> void:
	print("Cards"); fresh(); A.start_fight(); check("a run starts with a choice of three supers", A.cards.open and A.cards.ids == ["star", "wind", "ice"]); var at: Vector3 = A.kit.pos; go(.3, {"fire_p": 1, "move": Vector3.RIGHT}); check("  a click straight away picks nothing", A.cards.open and A.deck.supers.is_empty()); check("  and the world waits", A.kit.pos == at and A.foes.is_empty())
	go(.4); go(.1, {"move": Vector3.LEFT}); go(.05); check("left and right choose", A.cards.sel == 1 or A.cards.sel == 0, A.cards.sel); A.cards.sel = 2; go(.05, {"fire_p": 1}); check("Fire takes it", not A.cards.open and A.deck.supers == [2] and A.power.title() == "Crystalfall", A.power.title()); go(1.4); check("  and the fight starts", A.foes.size() > 0, A.foes.size())
	A.deck.take("dash"); A.deck.take("heart"); check("a dash card gives a third dash", A.dashes_max() == 3 and A.kit.charges >= 3, A.kit.charges); check("a heart card gives a fourth heart", A.hearts_max() == 4 and A.kit.hearts == 4); A.next_super(); check("V does nothing on a run", A.deck.supers == [2]); A.start_fight(); check("a new run starts with nothing", A.deck.held.is_empty() and A.deck.supers.is_empty() and A.kit.hearts == 3 and A.dashes_max() == 2)
	A.cards.t = 1; A.cards.pick(0); var bad_ := 0; var same := 0; var lost := 0
	for i in 200:
		A.deck.held.clear(); A.deck.supers = [i % 3]; for j in i % 9: var o: Array = A.deck.offer(); A.deck.take(o[0])
		var o: Array = A.deck.offer(); 
		for id: String in o: bad_ += 0 if A.deck.can(id) else 1; same += 1 if o.count(id) > 1 else 0
		var g: String = A.deck.groups()[0]; if not A.deck.offer(g).any(func(id: String) -> bool: return A.deck.LIST[id][0] in A.deck.GROUPS[g]): lost += 1
	check("every card offered is one you can take, and never the same one twice", bad_ == 0 and same == 0, [bad_, same]); check("the card a way promised is always there", lost == 0, lost)
	var all: Array = A.deck.LIST.keys(); A.deck.held.clear(); A.deck.supers = [0, 1, 2]; for k in 2: for id: String in all: A.deck.take(id)
	check("with every card in hand it still deals nothing broken", A.deck.offer().size() == 0, A.deck.offer()); check("nobody can hold more than there are", A.deck.held.size() == 14, A.deck.held.size())
	A.practice(); check("practice gives them all back", A.deck.held.is_empty() and A.deck.supers == [0])
	# what they do
	var gap := func() -> Array: fresh(); return [foe("beetle", 1.7), foe("beetle", 6.4)]
	var m: Array = gap.call(); hold("wave"); for i in 3: go(.165, {"blade_p": 1, "blade": true, "at": m[0].pos})
	go(.5, {"at": Vector3(6, 0, 0)}); check("Flying edge: the third cut reaches the one behind", m[1].hp < 180, m[1].hp)
	fresh(); var f := foe("beetle", 2.5, .3); hold("trail"); go(.2, {"dash_p": 1, "move": Vector3.RIGHT}); go(1.3); check("Razor trail: the line cuts whoever stands in it", f.hp < 180 - 40, f.hp)
	fresh(); f = foe("beetle", 1.8); f.full = 900; f.hp = 900; go(.30, {"blade_p": 1, "blade": true, "at": Vector3(1, 0, 0)}); go(.3, {"blade": true}); go(.8); var once: float = 900.0 - f.hp; fresh(); hold("again"); f = foe("beetle", 1.8); f.full = 900; f.hp = 900; go(.30, {"blade_p": 1, "blade": true, "at": Vector3(1, 0, 0)}); go(.3, {"blade": true}); go(.8); check("Aftershock: a slam hits twice", 900.0 - f.hp > once * 1.4, [once, 900.0 - f.hp])
	m = gap.call(); hold("skip"); m[1].pos = Vector3(4.0, 0, 3.0); go(1.0, {"fire": true, "at": m[0].pos}); check("Skip shot: shots jump to a second enemy", m[1].hp < 180, m[1].hp)
	fresh(); A.echo.appear(Vector3.ZERO); var short_: float = A.echo.left; fresh(); hold("stay"); A.echo.appear(Vector3.ZERO); check("Stay a while: Echo stays twice as long", absf(A.echo.left - short_ * 2) < .05, A.echo.left)
	fresh(); hold("last"); f = foe("beetle", 1.5); f.full = 900; f.hp = 900; A.echo.appear(Vector3.ZERO); A.kit.pos = Vector3(-8, 0, 0); A.echo.left = .05; go(.6); check("Last word: Echo goes out with a blast", f.hp <= 900 - 74, f.hp)
	fresh(); A.score(3); var plain_: float = A.meter; fresh(); hold("fill"); A.score(3); check("Bright side: the bar fills twice as fast", is_equal_approx(A.meter, plain_ * 2), A.meter)
	fresh(); hold("binary"); A.deck.supers = [0]; A.meter = 30; foe("beetle", 5.0); f = foe("beetle", -4.0, 5.0); f.full = 900; f.hp = 900; go(2.6, {"nova_p": 1, "at": Vector3(5, 0, 0)}); check("Binary star: Echo's star finds the ones Kit's missed", f.hp < 760, f.hp)
	fresh(); hold("hunt"); A.deck.supers = [1]; A.deck.held = ["hunt"]; A.meter = 30; foe("beetle", 5.0).hp = 9000; go(.75, {"nova_p": 1, "at": Vector3(5, 0, 0)}); f = foe("beetle", -1.0, 3.0); f.full = 900; f.hp = 900; go(2.6); check("Restless wind: the twister goes after the one it missed", f.hp < 895, f.hp)
	var ice: Array = []
	for k in 2:
		fresh(); A.deck.supers = [2]
		if k: A.deck.held = ["shatter"]
		A.meter = 30; f = foe("beetle", 5.0); f.full = 9000; f.hp = 9000; go(4.2, {"nova_p": 1, "at": Vector3(5, 0, 0)}); ice.append(9000.0 - f.hp)
	check("Shatter: the crystals blow up at the end", ice[1] > ice[0] + 60, ice)
	var two: Array = []
	for have: Array in [[0], [0, 2]]: fresh(); A.deck.supers = have; A.meter = 30; f = foe("beetle", 5.0); f.full = 9000; f.hp = 9000; go(4.2, {"nova_p": 1, "at": Vector3(5, 0, 0)}); two.append(9000.0 - f.hp)
	check("a second super goes off after the first", two[1] > two[0] + 60, two)

## Every way to the next island, from both sides, and what happens when you slip.
func _rides() -> void:
	print("Rides"); var bot: RefCounted
	for kind: String in ["pad", "zip", "ray"]:
		for way in 2:
			fresh(); var from: Vector3 = A.home; A.rides.open([kind, "zip" if kind != "zip" else "pad"] if way == 0 else ["zip" if kind != "zip" else "pad", kind]); bot = preload("res://bot.gd").new(); bot.A = A; bot.pick = way; A.meter = 0; var time := 0.0; var under := 0; var to: Dictionary = A.rides.list[way].area
			while time < 20 and not (A.rides.list.is_empty() and A.world.here == to): go(.05, bot.think(.05)); time += .05; under += 1 if A.kit.pos.y < -.5 else 0
			check("%s, %s: you get to the next island" % [A.rides.NAMES[kind], ["left", "right"][way]], A.world.here == to and A.ground(A.kit.pos) == 0 and A.kit.state != A.kit.RIDE and A.home.distance_to(from) > 50, "%.1f s, %d gems" % [time, A.rides.got]); check("  without a fall, and with gems for the bar", under == 0 and A.meter >= 3, A.meter)
			go(2.0 if kind != "ray" else 4.6); check("  the old island is gone, and Echo is free again", not A.echo.riding and A.world.areas.filter(func(a: Dictionary) -> bool: return a.node.visible).size() == 1 and A.rides.leaving.is_empty() and not A.between)
	fresh(); A.rides.open(["ray", "pad"]); var e: Dictionary = A.rides.list[0]; var kit = A.kit; go(3.0); kit.pos = Vector3(e.pos.x, 0, e.pos.z); go(1.4); check("the ray sets off with you on it", e.phase == "go" and A.ground(kit.pos) == e.idx, e.phase); var was: Vector3 = kit.pos; go(.4); check("  and carries you", kit.pos.distance_to(was) > 1.5 and A.ground(kit.pos) == e.idx, kit.pos.distance_to(was))
	kit.charges = 2; go(.6, {"dash_p": 1, "move": A.rides.side}); go(1.2); check("fall off it and you are back on it", A.ground(kit.pos) == e.idx or A.rides.list.is_empty(), kit.pos); check("  and it costs nothing", kit.hearts == 3)
	fresh(); A.rides.open(["zip", "pad"]); A.kit.pos = A.rides.list[0].at + Vector3(0, 0, .3); go(.6); A.kit.charges = 0; var lane: float = A.rides.lane; go(.4, {"dash_p": 1}); check("Dash hops to the other cable, and costs no dash", A.rides.lane == -lane and A.kit.state == A.kit.RIDE, A.rides.lane); go(.3, {"fire": true}); check("  and you can shoot on the way", A.shots.mine.size() > 0)
	A.practice(); go(1.0); check("practice has its fourteen enemies, all in sight", A.foes.size() == 14 and A.foes.all(func(o: Node3D) -> bool: return o.visible), A.foes.size()); A.try_rides(); check("in practice one key opens two ways on", A.rides.list.size() == 2 and A.foes.is_empty()); var kinds: Array = A.rides.list.map(func(q: Dictionary) -> String: return q.kind); A.try_rides(); check("  and again for others", A.rides.list.size() == 2 and A.rides.list.map(func(q: Dictionary) -> String: return q.kind) != kinds); bot = preload("res://bot.gd").new(); bot.A = A; for i in 400: go(.05, bot.think(.05)); if A.rides.list.is_empty() and not A.between: break
	go(.5); check("  with things to hit when you get there", A.foes.size() > 6 and A.home != Vector3.ZERO and A.foes.all(func(o: Node3D) -> bool: return A.ground(o.pos) >= 0), A.foes.size())
	fresh(); A.rides.open(["pad", "ray"]); A.practice(); check("going back to practice closes the ways", A.rides.list.is_empty() and A.home == Vector3.ZERO and A.ground(A.kit.pos) == 0 and not A.between)
	fresh(); A.start_fight(); A.cards.t = 1; A.cards.pick(0); A.wave = 3; A.wave_wait = 0; go(.1); check("the last enemy down clears the island", A.between and A.clear_t > 0); go(1.5); check("  then cards", A.cards.open and A.cards.ids.size() == 3); go(.7); go(.05, {"fire_p": 1}); check("  then two ways on", A.rides.list.size() == 2 and A.rides.list[0].kind != A.rides.list[1].kind); go(2.0); check("  and no enemies until you have moved on", A.foes.is_empty())
	A.kit.pos = A.rides.list[0].at; for i in 90: go(.1, {"move": Vector3.ZERO}); if A.fight == 2: break
	if A.fight == 2: go(2.0); check("a new island is a new fight", A.foes.size() > 0 and A.wave == 1, [A.fight, A.wave]); check("  with enemies on it, not on the old one", A.foes.all(func(o: Node3D) -> bool: return A.ground(o.pos) >= 0 or o.pos.y != 0))

## A clumsy player mashes everything, in every style, through real fights. Nothing may break.
func _soak(which: Array) -> void:
	print("Long play")
	for s: String in which:
		fresh(s); A.start_fight(); go(.6); go(.02, {"fire_p": 1}); var bot := preload("res://bot.gd").new(); bot.A = A; var lost := 0; var stuck := 0.0; var worst := 0; var long := 0.0; var off := 0
		for i in 1100:   # about 75 seconds each; after 20 it stops dying, to see the later waves
			if i == 300: A.start_fight()
			if i > 300: A.kit.hearts = 99
			var f: Node3D = A.closest(A.kit.pos, 40); var at: Vector3 = f.pos if f else Vector3.ZERO; var w := {"at": at, "move": Vector3(randf() - .5, 0, randf() - .5).normalized(), "fire": randf() < .7}; var r := randf()
			if r < .22: w.blade_p = 1; w.blade = true
			elif r < .30: w.blade = true
			elif r < .48: w.dash_p = 1
			elif r < .60: w.swap_p = 1
			elif r < .62: w.twin_p = 1
			elif r < .64: w.fire_p = 1
			elif r < .66: w.nova_p = 1
			if i % 400 >= 200: w = bot.think(.07)   # half of it at random, half on purpose
			await get_tree().process_frame   # real frames, so what is deleted is really gone
			go(.07, w); if A.kit.state == A.kit.DOWN: lost += 1; go(.8); go(.05, {"fire_p": 1, "fire": true})
			worst = maxi(worst, A.foes.size()); if A.hold: stuck += .07; long = maxf(long, stuck)
			else: stuck = 0
			if A.kit.state == A.kit.FREE and A.ground(A.kit.pos) < 0:
				off += 1; if off < 4: print("     off the ground at ", A.kit.pos, " since dash ", A.kit.since_dash, " slid ", A.kit.slid, " safe ", A.kit.safe)
			if not is_finite(A.kit.pos.x + A.kit.pos.y) or A.kit.pos.distance_to(A.home) > 90: check(s + ": position went wrong", false, A.kit.pos); break
		check("%s holds up" % s, long < 2.0 and off == 0 and A.kills + lost > 0, "kills %d, downs %d, island %d wave %d, most enemies %d, longest hold %.1f s, off the ground %d" % [A.kills, lost, A.fight, A.wave, worst, long, off])
