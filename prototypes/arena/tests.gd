extends Node
## Plays every move by itself and checks the result. Run: godot --headless --path . res://tests.tscn

const Bombs := preload("res://bombs.gd"); const Rig := preload("res://rig.gd"); const Arena := preload("res://arena.gd"); const T := preload("res://tune.gd"); const H := 1.0 / 120
var A; var bad := 0; var good := 0

func check(what: String, ok: bool, extra: Variant = "") -> void:
	if ok: good += 1
	else: bad += 1
	print("  ", "ok   " if ok else "FAIL ", what, "" if str(extra) == "" else "   (%s)" % str(extra))

var quick_ := 2   # the new movement. A few old checks look at one thing only, and do that with it off
func fresh(style := "cross") -> void:
	if A: A.free()
	T.v = T.fresh(); T.v.quick = quick_; seed(7); A = Arena.new(); A.auto = false; add_child(A); T.v = T.fresh(); T.v.quick = quick_; A.paused = false; A.hud.menu = false; A._wipe(); A.mode = "test"; A.meter = 0; A.style = style; A.kit.reset(Vector3.ZERO); A.kit.safe = 0; A._camera(0, true)

func foe(kind: String, x: float, z := 0.0, idle := true) -> Node3D:
	var f: Node3D = A.spawn(kind, Vector3(x, 0, z), idle); f.state = f.MOVE; f.visible = true; return f

## Run for a time. what holds: fire, blade, move, aim_at; presses happen on the first step.
func go(sec: float, what := {}) -> void:
	var n := roundi(sec / H)
	for i in n:
		var it: Dictionary = Arena.nothing(); var at: Vector3 = what.get("at", A.kit.pos + A.kit.aim * 5); it.aim_at = Vector3(at.x, .6, at.z); var a: Vector3 = at - A.kit.pos; a.y = 0; it.aim = a.normalized() if a.length() > .1 else A.kit.aim
		it.move = what.get("move", Vector3.ZERO); it.fire = what.get("fire", false); it.blade = what.get("blade", false); it.use = what.get("use", false)
		if i == 0: for k: String in ["fire_p", "blade_p", "dash_p", "swap_p", "twin_p", "nova_p", "flask_p", "use_p"]: it[k] = what.has(k)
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
	if a.is_empty() or a[0] == "moves": for part: String in a.slice(1) if a.size() > 1 else ["_moving", "_volt", "_tide", "_bloom", "_burst", "_swift", "_twin", "_fused", "_guns", "_armory", "_hands", "_hands2", "_finds", "_blade", "_combos", "_flow", "_air_and_slams", "_styles", "_echo", "_nova", "_shared", "_foes", "_cards", "_rides", "_levels", "_stones", "_purse", "_home", "_run", "_carry", "_slots", "_menus", "_lesson", "_music", "_sound", "_guards", "_framed", "_bramble", "_kasa", "_tatsu", "_flask", "_slow", "_fields", "_meadow", "_ruins", "_court", "_wharf", "_sight", "_isle", "_quick", "_hero", "_nofall", "_room", "_flights", "_pop", "_mole", "_reed", "_bell", "_kite", "_five", "_jelly", "_hound", "_toad", "_ink", "_ink_more", "_ink_last", "_prism", "_late", "_who", "_tempest", "_enraged", "_vesper", "_mines", "_storm", "_king", "_crown", "_apart"]: await call(part)
	if a.is_empty() or a[0] == "play": await _soak([a[1]] if a.size() > 1 else ["cross", "dance", "bounce", "thread", "encore", "tag"])
	if a.is_empty() or a[0] == "journey": await _journey(int(a[1]) if a.size() > 1 else 1)
	OS.remove_logger(errors); check("no script errors", errors.n == 0, "%d, first: %s" % [errors.n, errors.first])
	print("%d passed, %d failed, %.1f s" % [good, bad, (Time.get_ticks_msec() - t0) * .001]); get_tree().quit(1 if bad else 0)

func _moving() -> void:
	print("Moving"); fresh(); go(.10, {"move": Vector3.RIGHT}); check("full speed within 0.1 s", A.kit.vel.length() > 7.6, A.kit.vel.length()); go(.08); check("stops within 0.08 s", A.kit.vel.length() < .1, A.kit.vel.length())
	fresh(); A.kit.aim = Vector3.RIGHT; go(.2, {"dash_p": 1, "at": Vector3(9, 0, 0)}); check("a dash covers 5 m", absf(A.kit.pos.x - 5.0) < .5, A.kit.pos.x); check("Echo stands where it began", A.echo.on and A.echo.pos.length() < .1); check("one dash left", A.kit.charges < 1.3, A.kit.charges)
	go(1.2); check("Echo fades after 1.5 s", A.echo.on); go(.2); check("  and is gone", not A.echo.on)
	fresh(); go(3, {"move": Vector3.RIGHT}); check("walking stops at the edge", A.ground(A.kit.pos) == 0 and A.kit.state == A.kit.FREE, A.kit.pos.x)
	go(.7, {"dash_p": 1, "move": Vector3(1, 0, -.2)}); check("a dash over the edge leaps to the next island", A.ground(A.kit.pos) == 1, A.kit.pos)
	fresh(); T.v.falling = 1; var off := Vector3(1, 0, 1).normalized(); var rim: Vector3 = A.back_on(off * 40, .6); A.kit.pos = rim; go(.3, {"dash_p": 1, "move": off}); check("with falling on, a dash into nothing falls", A.kit.state == A.kit.FALL or A.kit.state == A.kit.LEAP, A.kit.state); go(1.0); check("  and pops back on land", A.kit.state == A.kit.FREE and A.ground(A.kit.pos) == 0)
	fresh(); A.kit.pos = rim; go(.5, {"dash_p": 1, "move": off}); check("without it, as the game is now, it stops at the edge", A.ground(A.kit.pos) == 0 and A.kit.state == A.kit.FREE)
	fresh(); T.v.falling = 1; A.kit.pos = rim - off * 2.4; go(.2, {"dash_p": 1, "move": off}); check("a dash that is a little too long stops at the edge", A.ground(A.kit.pos) == 0 and A.kit.pos.distance_to(rim) < .9, A.kit.pos.distance_to(rim)); go(.2, {"dash_p": 1, "move": off}); check("  a quick second press does not throw you off", A.ground(A.kit.pos) == 0 and A.kit.state == A.kit.FREE)
	A.kit.charges = 2; go(.7, {"move": off}); go(.3, {"dash_p": 1, "move": off}); check("  but a new one from the very edge does", A.kit.state == A.kit.FALL or A.kit.state == A.kit.LEAP, A.kit.state); go(1.0)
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

## Shoots with one gun for a while and says how much it did.
func gun_dps(id: String, far: float, sec := 4.0) -> float:
	fresh(); A.guns = [id, id]; var f := foe("shell", far); f.armour = false; f.full = 9000; f.hp = 9000; f.give = 0.0; go(sec, {"fire": true, "at": Vector3(far, 0, 0)}); return (9000.0 - f.hp) / sec
func row(kind: String, xs: Array) -> Array: return xs.map(func(x: float) -> Node3D: var f := foe(kind, x); f.full = 5000; f.hp = 5000; f.give = 0.0; return f)
func _armory() -> void:
	print("The eight guns"); var all: Array = []; var far_: Dictionary = {"clap": 2.6}
	for id: String in A.Armory.LIST if A else Arena.Armory.LIST: var d := gun_dps(id, far_.get(id, 5.0)); all.append("%s %.0f" % [id, d]); check("%s does its share" % Arena.Armory.LIST[id][0], d > 70 and d < 135, d)
	fresh(); A.guns = ["long", "spark"]; var fs := row("beetle", [4.0, 6.2, 8.4]); A.kit.gun_wait[1] = 9.0; go(.4, {"fire": true, "at": Vector3(5, 0, 0)}); var took: Array = fs.map(func(f: Node3D) -> float: return 5000 - f.hp); check("Longwing goes through all three, harder each time", took[0] > 40 and took[1] > took[0] * 1.2 and took[2] > took[1] * 1.2, took)
	fresh(); A.guns = ["hum", "hum"]; fs = row("beetle", [4.0]); go(.5, {"fire": true, "at": Vector3(4, 0, 0)}); var one: float = 5000 - fs[0].hp; go(1.0, {"fire": true, "at": Vector3(4, 0, 0)}); var mid: float = fs[0].hp; go(.5, {"fire": true, "at": Vector3(4, 0, 0)}); check("Hummer speeds up while you hold Fire", mid - fs[0].hp > one * 1.6, [one, mid - fs[0].hp])
	fresh(); A.guns = ["stone", "stone"]; A.kit.pos = Vector3(8, 0, 0); go(.05, {"fire": true, "at": Vector3(60, 0, 0)}); var b: Array = A.shots.mine[0]; var hops := 0; var had: int = b[12]; for i in 200: go(H); hops += 1 if b[12] < had else 0; had = b[12]; if A.shots.mine.is_empty(): break
	check("Skipstone bounces off the island's edge", hops >= 1 and b[4] > T.v.stone_dmg * 1.2, [hops, b[4]])
	fresh(); A.guns = ["lob", "spark"]; A.kit.gun_wait[1] = 9.0; fs = [foe("mite", 5.0, 1.4), foe("mite", 5.0, -1.4)]; for f: Node3D in fs: f.hp = 500; f.full = 500
	go(.1, {"fire": true, "at": Vector3(5, 0, 0)}); go(.6); check("a lantern bursts between two and gets both", fs.all(func(f: Node3D) -> bool: return f.hp < 480), fs.map(func(f: Node3D) -> float: return f.hp))
	fresh(); A.guns = ["lob", "spark"]; A.kit.gun_wait[1] = 9.0; var s := foe("shell", 5.0); s.facing = Vector3.LEFT; go(.1, {"fire": true, "at": Vector3(6.6, 0, 0)}); go(.7); check("  and behind a shield it gets through", s.hp < s.full, s.hp)
	fresh(); A.guns = ["beam", "spark"]; fs = [foe("beetle", 3.0, 3.0)]; fs[0].hp = 5000; fs[0].full = 5000; A.echo.appear(Vector3(6, 0, 6)); A.echo.left = 9; A.echo.act = "cut"; A.echo.act_t = -9; go(.5, {"fire": true, "at": Vector3(5, 0, 0)}); check("Threadneedle runs between Kit and Echo", fs[0].hp < 4990, fs[0].hp)
	fresh(); A.guns = ["disc", "spark"]; A.kit.gun_wait[1] = 9.0; fs = row("beetle", [4.0, 6.5]); go(.05, {"fire": true, "at": Vector3(5, 0, 0)}); go(.14); took = fs.map(func(f: Node3D) -> float: return 5000 - f.hp); go(1.5); var back: Array = fs.map(func(f: Node3D) -> float: return 5000 - f.hp); check("the disc cuts out and back", took[0] > 10 and back[0] > took[0] * 1.8 and back[1] > 25, [took, back]); check("  and is caught", A.armory.discs.is_empty() and A.armory.streak.kit.n == 1, A.armory.streak)

func _hands() -> void: _every_style(["cross", "dance"])
func _hands2() -> void: _every_style(["bounce", "thread", "encore", "tag"])
func _every_style(which: Array) -> void:
	print("Every gun with Echo as ", ", ".join(which))
	for style: String in which:   # both hands and Echo, without a script error
		for id: String in Arena.Armory.LIST: fresh(style); A.guns = [id, id]; row("beetle", [4.0, 6.0]); foe("mite", 5.0, 2.0); go(.4, {"fire": true, "at": Vector3(5, 0, 0)}); go(.2, {"dash_p": 1, "move": Vector3(.2, 0, 1), "fire": true, "at": Vector3(5, 0, 0)}); go(.7, {"fire": true, "at": Vector3(5, 0, 0)}); go(.3, {"swap_p": 1, "fire": true, "at": Vector3(5, 0, 0)}); if A.chain <= 0: missed_.append(style + " " + id)
	check("every gun hits, whatever Echo is doing", missed_.is_empty(), missed_)
var missed_: Array = []

# --- the families. Everyone here has a lot of health, so what is measured is what the card does
func big(kind: String, x: float, z := 0.0) -> Node3D: var f := foe(kind, x, z); f.full = 4000; f.hp = 4000; return f
func lost(f: Node3D) -> float: return f.full - f.hp
func with(ids: Array, style := "cross") -> void: fresh(style); for id: String in ids: hold(id)
func super_at(p: Vector3) -> void: A.meter = 30; go(1.2, {"nova_p": 1, "at": p})
func _volt() -> void:
	print("Volt"); with(["wire"]); var a := big("beetle", 4); var b := big("beetle", 6, 2.5); go(2.0, {"fire": true, "at": a.pos}); check("Live wire: lightning jumps to the one beside", lost(b) > 25 and lost(b) < lost(a), [lost(a), lost(b)]); var one: float = lost(b)
	with(["wire", "rod", "static"]); a = big("beetle", 4); b = big("beetle", 6, 2.5); var c := big("beetle", 7, -2.5); go(2.0, {"fire": true, "at": a.pos}); check("  with three Volt cards it reaches a third one", lost(c) > 25 and one > 0, lost(c))
	with(["rod"]); a = big("beetle", 5); go(.05, {"dash_p": 1, "move": Vector3(0, 0, 1)}); a.pos = A.echo.pos + Vector3(4, 0, 0); A.echo.left = 5; var n0: int = 0; for i in 12: go(.2); n0 += A.fam.bolts.size(); 
	check("Lightning rod: it strikes near Echo", n0 >= 3 and lost(a) > 50, [n0, lost(a)])
	with(["static"]); a = big("beetle", 2.4, 1.6); b = big("beetle", 2.4, -1.6); go(.25, {"dash_p": 1, "move": Vector3.RIGHT}); check("Static: a dash past them charges them", a.charged > 0 and b.charged > 0); one = lost(b); A.kit.pos = Vector3(1.2, 0, 1.6); go(.4, {"blade_p": 1, "blade": true, "at": a.pos}); check("  and one cut sets off both", lost(b) >= one + 40 and b.charged <= 0, lost(b))
	with(["storm"]); a = big("beetle", 4); super_at(a.pos); go(3.0); check("Thunderhead: lightning falls for a while after the super", A.fam.storm <= 0 or A.fam.storm < 2.2, A.fam.storm); n0 = 0; with(["storm"]); a = big("beetle", 4, 5.0); a.idle = true; A.fam.super_hit(Vector3(30, 0, 0)); go(4.5); check("  and it is that which hurts", lost(a) > 200, lost(a))
func _tide() -> void:
	print("Tide"); with(["soaker"]); var a := big("mite", 4); go(.3, {"fire": true, "at": a.pos}); check("Soaker: shots soak, and that slows", a.soaked > 0 and A.fam.drag(a) < .65, A.fam.drag(a)); go(5.0); check("  until it dries", a.soaked <= 0)
	with([]); a = big("beetle", 4); a.push(Vector3(10, 0, 0)); go(.8); var dry: float = a.pos.x; with([]); a = big("beetle", 4); a.soaked = 4; a.push(Vector3(10, 0, 0)); go(.8); check("  a wet one slides further", a.pos.x - 4 > (dry - 4) * 1.35, [dry, a.pos.x])
	with(["rip"]); a = big("beetle", 5); var b := big("mite", 0, 5); A.echo.appear(Vector3.ZERO); A.kit.pos = Vector3(-8, 0, 0); A.echo.leave(); go(.7); check("Riptide: everyone is dragged to where Echo was", a.pos.length() < 3.2 and b.pos.length() < 3.0, [a.pos.length(), b.pos.length()])
	with(["wake"]); for i in 6: A.shots.foe_fire(Vector3(1.0 + i * .5, 0, 1.4), Vector3(0, 0, -.02), false)
	go(.3, {"dash_p": 1, "move": Vector3.RIGHT}); check("Wake: the dash washes bullets away", A.shots.theirs.size() == 0, A.shots.theirs.size())
	with(["flood"]); a = big("beetle", 3); b = big("mite", -4, 2); A.fam.super_hit(Vector3.ZERO); go(1.4); check("Flood: a wave carries everyone outwards", a.pos.length() > 5.2 and b.pos.length() > 7 or a.gone or b.gone, [a.pos.length(), b.pos.length()])
func _bloom() -> void:
	print("Bloom"); with(["seeds"]); var a := big("beetle", 4); var b := big("beetle", 5, 2.0); go(2.4, {"fire": true, "at": a.pos}); check("Seeds: a flower bursts and reaches the one beside", lost(b) >= 36, lost(b))
	with(["pot"]); a = big("beetle", 4); A.echo.appear(Vector3(0, 0, 2)); A.kit.pos = Vector3(-8, 0, 0); A.echo.leave(); go(4.0); check("Flowerpot: the flower Echo leaves shoots", lost(a) > 60, lost(a)); go(3.5); check("  and wilts", A.fam.pots.is_empty())
	with(["petals"]); for i in A.fam.PETALS: A.kit.hearts = 2; A.fam.petals = i; if i < A.fam.PETALS - 1: continue
	A.shots.foe_fire(Vector3(1.6, 0, 0), Vector3.LEFT, false); A.kit.pos = Vector3.ZERO; go(.2, {"dash_p": 1, "move": Vector3.RIGHT}); check("Petals: the last petal gives a heart back", A.kit.hearts == 3 and A.fam.petals == 0, [A.kit.hearts, A.fam.petals])
	with(["garden"]); A.kit.hearts = 2; A.fam.super_hit(Vector3(4, 0, 0)); go(.7); check("Garden: a heart grows where the super lands", A.fam.heart.size() > 0); A.kit.pos = Vector3(4, 0, 0); go(.1); check("  and walking there picks it", A.kit.hearts == 3 and A.fam.heart.is_empty()); A.fam.super_at = -9; A.kit.pos = Vector3(-6, 0, 0); A.fam.super_hit(Vector3(4, 0, 0)); go(6.3); check("  or it wilts", A.fam.heart.is_empty() and A.kit.hearts == 3)
func _burst() -> void:
	print("Nova"); with(["chain"]); var a := foe("mite", 4); var b := foe("mite", 5.6); var c := foe("mite", 7.2); b.hp = 40; c.hp = 40; go(1.2, {"fire": true, "at": Vector3(4, 0, 0)}); check("Chain reaction: one goes, and takes the others along", a.gone and b.gone and c.gone, [b.hp, c.hp])
	with(["bound"]); a = big("beetle", 4); b = big("beetle", -5); a.hurt(5, "shot", Vector3.ZERO, "echo"); b.hurt(5, "shot", Vector3.ZERO, "echo"); var was: float = lost(b); a.hurt(100, "cut", Vector3.ZERO, "kit"); check("Bound: what hurts one hurts the other", lost(b) - was > 30 and lost(b) - was < 60, lost(b) - was)
	with(["billiards"]); a = big("mite", 2.6); b = big("mite", 5.6); go(.8, {"dash_p": 1, "move": Vector3.RIGHT}); check("Billiards: a dash knocks one into the other", lost(a) >= 26 and lost(b) >= 39, [lost(a), lost(b)])
	with(["perpetual"]); A.meter = 0; for i in 3: foe("mite", 3 + i).hurt(999, "nova", Vector3.ZERO, "kit")
	check("Perpetual: what the super takes down fills the bar", A.meter >= T.v.twin_need * .2, A.meter)
func _swift() -> void:
	print("Swift"); var n0 := 0; var n1 := 0; with([]); A.kit.pos = Vector3(-8, 0, 3); go(1.6, {"fire": true, "move": Vector3.RIGHT, "at": Vector3(20, 0, 3)}); n0 = A.counts.get("none", 0); var plain_: float = A.deck.haste("kit"); with(["rungun"]); A.kit.pos = Vector3(-8, 0, 3); go(1.3, {"fire": true, "move": Vector3.RIGHT, "at": Vector3(20, 0, 3)}); check("Run and gun: guns speed up on the run", A.deck.haste("kit") > plain_ * 1.3, A.deck.haste("kit")); go(.6); check("  and calm down when you stop", A.deck.haste("kit") < 1.05, A.deck.haste("kit")); check("  a Swift card makes you quicker", A.deck.quick() > 1.04)
	var far := func(ids: Array) -> Array: with(ids); A.echo.appear(Vector3(2.2, 0, 0)); A.echo.left = 9; A.echo.act = "cut"; A.echo.act_t = -9; var c: float = A.kit.charges; go(.4, {"dash_p": 1, "move": Vector3.RIGHT}); return [A.kit.pos.x, A.kit.charges - c, A.fam.hard]
	var p0: Array = far.call([]); var p1: Array = far.call(["sling"]); check("Slingshot: through Echo you go further and get the dash back", p1[0] > p0[0] + 2 and p1[1] >= -.05 and p1[2], [p0, p1]); var a := big("beetle", A.kit.pos.x + 1.6); go(.12, {"blade_p": 1, "blade": true, "at": a.pos}); check("  and hit twice as hard, once", lost(a) >= T.v.cut_dmg * 1.9 and not A.fam.hard, lost(a))
	with(["heels"]); go(.3, {"dash_p": 1, "move": Vector3.RIGHT}); check("Charged heels: a dash loads two gold shots", A.kit.loaded == 2, A.kit.loaded)
	with(["over"]); A.fam.super_hit(Vector3.ZERO); go(1.5); check("Overdrive: after the super the world is slow", A.slip_t > 1.2 and A.foe_time() < 1, [A.slip_t, A.foe_time()]); n1 = n0
func _twin() -> void:
	print("Twin"); var dealt := func(ids: Array) -> float: with(ids, "dance"); A.guns = ["long", "spark"]; var f := big("beetle", 5); A.echo.appear(Vector3(1, 0, 1)); A.echo.left = 9; A.kit.pos = Vector3(-7, 0, 0); go(2.0); return A.dealt.echo
	var n0: float = dealt.call([]); var n1: float = dealt.call(["stereo"]); check("Stereo: Echo fires Kit's gun as well", n1 > n0 * 1.15, [n0, n1])
	with(["standin"]); var a := foe("mite", 6, 0, false); a.wait = 99; A.echo.appear(Vector3(6, 0, 5)); A.echo.left = 9; A.echo.act = "cut"; A.echo.act_t = -9; go(.6); check("Stand-in: they go for Echo", a.pos.z > 1.0, a.pos)
	with(["second"]); big("beetle", 6); go(.3, {"dash_p": 1, "move": Vector3(0, 0, 1)}); check("Second twin: one dash leaves one Echo", A.fam.shades.is_empty()); go(.3, {"dash_p": 1, "move": Vector3(1, 0, 0)}); check("  and a second dash leaves another", A.fam.shades.size() == 1, A.fam.shades.size())
	with(["cast"]); a = big("beetle", 4); A.fam.super_hit(Vector3(3, 0, 0)); go(.6); check("Full cast: four more twins", A.fam.shades.size() == 4, A.fam.shades.size()); go(3.5); check("  who shoot, and then go", A.fam.shades.is_empty() and lost(a) > 80, lost(a)); check("  a Twin card makes Echo stay longer", A.echo.life() > T.v.echo_time + .2, A.echo.life())
func _fused() -> void:
	print("Fusions"); fresh(); check("a fusion needs a card of both families", not A.deck.can("conductor")); hold("rod"); check("  one is not enough", not A.deck.can("conductor")); hold("soaker"); check("  both are", A.deck.can("conductor")); var seen_ := 0; for i in 60: seen_ += 1 if A.deck.offer().has("conductor") else 0
	check("  and then it comes up often", seen_ > 15, seen_); hold("conductor"); check("  and it counts for both", A.fam.count("Volt") == 2 and A.fam.count("Tide") == 2)
	var a := big("beetle", 3); var b := big("beetle", 9, 4); var c := big("beetle", -9, 4); a.soaked = 3; b.soaked = 3; A.fam.zap(Vector3.ZERO, a, 40); check("Conductor: one bolt reaches everyone who is wet", lost(b) >= 30 and lost(c) == 0, [lost(b), lost(c)])
	with(["soaker", "seeds", "rain"]); a = foe("mite", 4); b = big("beetle", 5.2, 1.0); a.soaked = 3; a.hurt(999, "cut", Vector3.ZERO, "kit"); go(1.0); check("Spring rain: a wet one leaves a flower that bursts and soaks", lost(b) >= 36 and b.soaked > 0, lost(b))
	with(["pot", "stereo", "bouquet"]); A.guns = ["spark", "long"]; a = big("beetle", 4); A.echo.appear(Vector3(0, 0, 2)); A.kit.pos = Vector3(-8, 0, 0); A.echo.leave(); go(1.0); check("Bouquet: the flower shoots Echo's gun", A.shots.mine.any(func(q: Array) -> bool: return q[10] == "long") or lost(a) >= 36, lost(a)); go(5)
	for id: String in Arena.Armory.LIST: with(["seeds", "stereo", "bouquet", "cast", "second"]); A.guns = [id, id]; big("beetle", 4); go(.9, {"fire": true, "at": Vector3(4, 0, 0)}); A.fam.super_hit(Vector3(4, 0, 0)); go(.8, {"fire": true, "at": Vector3(4, 0, 0)})
	with(["second", "sling", "blur"]); a = big("beetle", 2, .4); go(.7, {"dash_p": 1, "move": Vector3.RIGHT}); check("Blur: a twin runs the dash again and cuts", lost(a) >= 34, lost(a))
	with(["heels", "chain", "comet"]); a = big("beetle", 5.4, 1.5); go(.3, {"dash_p": 1, "move": Vector3.RIGHT}); check("Comet: the first dash is only a dash", A.fam.dash_at > 0, A.fam.dash_at); go(.3, {"dash_p": 1, "move": Vector3(-1, 0, 0)}); A.kit.pos = Vector3(5, 0, 0); check("  the second lands like a slam", A.fam.dash_at < 0)
	with(["chain", "wire", "overload"]); a = foe("mite", 3); b = big("beetle", 6); c = big("beetle", 3, 5); a.hurt(999, "cut", Vector3.ZERO, "kit"); go(.4); check("Overload: whoever goes down strikes two others", lost(b) >= 30 and lost(c) >= 30, [lost(b), lost(c)])
	fresh(); for id: String in A.deck.LIST: A.deck.take(id)
	for id: String in A.deck.LIST: A.deck.take(id)
	A.guns = ["hum", "clap"]; for i in 9: foe(["mite", "beetle", "shell"][i % 3], 3 + (i % 3) * 1.6, (i / 3 - 1) * 2.0, false)
	A.mode = "test"; var t0 := Time.get_ticks_msec(); for i in 6: A.meter = 30; go(.3, {"dash_p": 1, "move": Vector3(1 if i % 2 else -1, 0, .2), "fire": true, "at": Vector3(5, 0, 0)}); go(.4, {"fire": true, "blade": true, "blade_p": 1, "at": Vector3(5, 0, 0)}); if i == 3: go(1.3, {"nova_p": 1, "at": Vector3(5, 0, 0)})
	check("every card at once holds together", true, "%d ms for 5.5 s" % (Time.get_ticks_msec() - t0))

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
	print("Edges"); fresh(); f = foe("mite", A.back_on(Vector3(40, 0, 0), .6).x); f.push(Vector3(14, 0, 0)); go(1.2); check("a hard shove off the edge is a ring-out", A.counts.has("ring") and A.kills == 1)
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
	fresh(); A.shots.foe_fire(Vector3(1.5, 0, 0), Vector3.LEFT, false); A.mode = "fight"; A.clear_t = 0; A.wave = 1; go(.4); check("a bullet costs a heart", A.kit.hearts == A.hearts_max() - 1, A.kit.hearts)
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
	check("never more than three attack at once, and one more against a faster hero", most <= 3 + T.v.crowd and most > 0, most); early = first; check("they do shoot", early > 0, early)
	fresh(); var f := foe("beetle", 5, 0, false); f.wait = 0; A.mode = "fight"; var t := until(func() -> bool: return f.state == f.WARN, 3); t = until(func() -> bool: return A.shots.theirs.size() > 0, 3); check("a beetle warns for at least 0.4 s", t >= .4, t)
	fresh(); f = foe("shell", 5, 0, false); f.wait = 0; f.facing = Vector3.LEFT; A.mode = "fight"; until(func() -> bool: return f.state == f.WARN, 3); t = until(func() -> bool: return f.state == f.STRIKE, 3); check("a charge warns for at least 0.65 s", t >= .65, t)
	fresh(); f = foe("shell", 0, 0, false); f.pos = Vector3(5.4, 0, -1.5); f.facing = Vector3(0, 0, 1); A.kit.pos = Vector3(5.4, 0, 6); f.wait = 0; A.mode = "fight"; go(2.2); check("bait it into a rock and it is dazed", f.dazed > 0, f.pos)

## Picking cards, and what each one does.
func hold(id: String) -> void: A.deck.take(id)
func _cards() -> void:
	print("Cards"); fresh(); A.start_fight(); check("a run starts with a choice of three supers", A.cards.open and A.cards.ids == ["star", "wind", "ice"]); var at: Vector3 = A.kit.pos; go(.3, {"fire_p": 1, "move": Vector3.RIGHT}); check("  a click straight away picks nothing", A.cards.open and A.deck.supers.is_empty()); check("  and the world waits", A.kit.pos == at and A.foes.is_empty())
	go(.4); go(.1, {"move": Vector3.LEFT}); go(.05); check("left and right choose", A.cards.sel == 1 or A.cards.sel == 0, A.cards.sel); A.cards.sel = 2; go(.05, {"fire_p": 1}); check("Fire takes it", not A.cards.open and A.deck.supers == [2] and A.power.title() == "Crystalfall", A.power.title()); go(1.4); check("  and the ways on open", A.rides.list.size() >= 1 and A.run_.phase == "ways" and A.foes.is_empty(), A.rides.list.size())
	A.deck.take("dash"); A.deck.take("heart"); check("a dash card gives a third dash", A.dashes_max() == 3 and A.kit.charges >= 3, A.kit.charges); check("a heart card gives one more heart", A.hearts_max() == int(T.v.hearts) + 1 and A.kit.hearts == A.hearts_max()); A.next_super(); check("V does nothing on a run", A.deck.supers == [2]); A.start_fight(); check("a new run starts with nothing", A.deck.held.is_empty() and A.deck.supers.is_empty() and A.kit.hearts == int(T.v.hearts) and A.dashes_max() == 2)
	A.cards.t = 1; A.cards.pick(0); var bad_ := 0; var same := 0; var lost := 0
	for i in 200:
		A.deck.held.clear(); A.deck.supers = [i % 3]; for j in i % 9: var o: Array = A.deck.offer(); A.deck.take(o[0])
		var o: Array = A.deck.offer(); 
		for id: String in o: bad_ += 0 if A.deck.can(id) else 1; same += 1 if o.count(id) > 1 else 0
		var g: String = A.deck.groups()[0]; if not A.deck.offer(g).any(func(id: String) -> bool: return A.deck.LIST[id][0] in A.deck.GROUPS[g]): lost += 1
	check("every card offered is one you can take, and never the same one twice", bad_ == 0 and same == 0, [bad_, same]); check("the card a way promised is always there", lost == 0, lost)
	var all: Array = A.deck.LIST.keys(); A.deck.held.clear(); A.deck.supers = [0, 1, 2]; for k in 3: for id: String in all: A.deck.take(id)
	check("with every card in hand it still deals nothing broken", A.deck.offer().size() == 0, A.deck.offer()); check("nobody can hold more than there are", A.deck.held.size() == 44, A.deck.held.size())
	var went := [false]; A.cards.deal(A.deck.offer(), "Pick a card", func() -> void: went[0] = true); check("with every card in hand you get gems, and the run goes on", went[0] and not A.cards.open)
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
	fresh(); A.rides.open(["ray", "pad"]); var e: Dictionary = A.rides.list[0]; var kit = A.kit; go(3.0); kit.pos = Vector3(e.pos.x, 0, e.pos.z); go(1.4); check("the ray sets off with you on it", e.phase == "go" and A.ground(kit.pos) == e.idx, e.phase); var was: Vector3 = kit.pos; var spot: Vector3 = (kit.pos - e.pos) * Vector3(1, 0, 1); go(.4); check("  and carries you", kit.pos.distance_to(was) > 1.5 and A.ground(kit.pos) == e.idx, kit.pos.distance_to(was)); spot -= (kit.pos - e.pos) * Vector3(1, 0, 1); check("  and you keep your place on its back", spot.length() < .1, spot.length())
	kit.charges = 2; go(.6, {"dash_p": 1, "move": A.rides.side}); go(1.2); check("fall off it and you are back on it", A.ground(kit.pos) == e.idx or A.rides.list.is_empty(), kit.pos); check("  and it costs nothing", kit.hearts == A.hearts_max())
	fresh(); A.rides.open(["zip", "pad"]); A.kit.pos = A.rides.list[0].at + Vector3(0, 0, .3); go(.6); A.kit.charges = 0; var lane: float = A.rides.lane; go(.4, {"dash_p": 1}); check("Dash hops to the other cable, and costs no dash", A.rides.lane == -lane and A.kit.state == A.kit.RIDE, A.rides.lane); go(.3, {"fire": true}); check("  and you can shoot on the way", A.shots.mine.size() > 0)
	A.practice(); go(1.0); check("practice has its fourteen enemies, all in sight", A.foes.size() == 14 and A.foes.all(func(o: Node3D) -> bool: return o.visible), A.foes.size()); A.try_rides(); check("in practice one key opens two ways on", A.rides.list.size() == 2 and A.foes.is_empty()); var kinds: Array = A.rides.list.map(func(q: Dictionary) -> String: return q.kind); A.try_rides(); check("  and again for others", A.rides.list.size() == 2 and A.rides.list.map(func(q: Dictionary) -> String: return q.kind) != kinds); bot = preload("res://bot.gd").new(); bot.A = A; for i in 400: go(.05, bot.think(.05)); if A.rides.list.is_empty() and not A.between: break
	go(.5); check("  with things to hit when you get there", A.foes.size() > 6 and A.home != Vector3.ZERO and A.foes.all(func(o: Node3D) -> bool: return A.ground(o.pos) >= 0), A.foes.size())
	fresh(); A.rides.open(["pad", "ray"]); A.practice(); check("going back to practice closes the ways", A.rides.list.is_empty() and A.home == Vector3.ZERO and A.ground(A.kit.pos) == 0 and not A.between)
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

# --- a run

const Level := preload("res://level.gd"); const Purse := preload("res://purse.gd")
## Start a run on a level that is always the same, with a super in hand.
func run_(level_seed := 21, n := 1) -> void:
	fresh(); A.run_.fixed = level_seed; A.start_fight(); A.cards.t = 1; A.cards.pick(0)
	if n > 1: A.run_.n = n - 1; A.run_.prepare(); A.world.work(9999.0); A.run_.enter(); A.run_.ways()
func kill_all() -> void: for f in A.foes.duplicate(): if not f.gone: f.hurt(99999, "nova", f.pos, "bowl")
## Clear the island you are on, wave after wave.
func mow() -> bool:
	A.kit.hearts = maxi(A.kit.hearts, 3); A.kit.safe = 1; kill_all(); return A.run_.phase in ["prize", "ways", "home"]
func clear_() -> void:
	if await until(mow, 40) >= 39.9: print("     not cleared: wave ", A.wave, " of ", A.run_.node().waves.size(), " guards ", A.run_.guards, " foes ", A.foes.map(func(f: Node3D) -> Array: return [f.kind, f.state, f.hp, f.gone, f.pos, f.guard]), " kit ", A.kit.state, " flight ", A.flight.phase, " wait ", A.wave_wait, " cards ", A.cards.open, A.cards.ids, " twin ", A.twin_t, " frozen ", A.frozen, " mode ", A.mode, " phase ", A.run_.phase, " at ", A.run_.at, " held ", A.deck.held.size())
func to_guards() -> bool:
	A.kit.safe = 1; if A.run_.guards.is_empty(): kill_all()
	return A.run_.guards.size() > 0
func calm() -> bool: A.kit.safe = 1; return A.run_.phase != "fight"
func use_card() -> void:
	go(.8); var many := 0; while A.cards.open and many < 5: A.cards.t = 1; A.cards.pick(0); many += 1

func _levels() -> void:
	print("Levels"); var bad_ := {"stuck": 0, "gate": 0, "jump": 0, "close": 0, "empty": 0, "same": 0, "prize": 0}; var short_ := 99.0; var long_ := 0.0; var kinds := {}; var points := []; var fights := []; var far := 0.0
	for i in 72:
		var n := 1 + i % 6; var d := Level.make(900 + i * 31, n, i % 2); var seen := {0: true}
		for q: Dictionary in d.nodes:   # nodes are in order, from the start to the gate
			if not seen.has(q.i): bad_.stuck += 1
			for l: int in q.out: seen[d.links[l].b] = true
			if q.kind != "gate" and q.out.is_empty() or q.kind == "gate" and q.i != d.nodes.size() - 1: bad_.gate += 1
			if q.kind != "start" and q.waves.any(func(w: Array) -> bool: return w.is_empty()): bad_.empty += 1
			if q.kind == "fight" and not q.has("prize"): bad_.prize += 1
			for o: Dictionary in d.nodes: if o.i > q.i and Level.between(Level.moved(q.plan.main, q.at), Level.moved(o.plan.main, o.at)) < 9.0: bad_.close += 1
		if d.nodes[-1].guards.size() != 1 or (d.nodes[-1].guards == ["tempest"]) != (n == 3) or (d.nodes[-1].guards == ["vesper"]) != (n == 5) or (d.nodes[-1].guards == ["aurelion"]) != (n == 6): bad_.gate += 1
		for q: Dictionary in d.nodes: far = maxf(far, maxf(absf(q.at.x), absf(q.at.y)) + 20.0)
		for e: Dictionary in d.links:
			kinds[e.kind] = kinds.get(e.kind, 0) + 1; if e.kind != "stones": continue
			var was := Level.moved(d.nodes[e.a].plan.main, d.nodes[e.a].at)
			for o: Dictionary in e.stones + [{}]:
				if o.get("side", false): continue
				var p := Level.round_([o.at] + Level.STONES[o.v]) if o.size() else Level.moved(d.nodes[e.b].plan.main, d.nodes[e.b].at); var w := Level.between(was, p); was = p; short_ = minf(short_, w); long_ = maxf(long_, w); if w < 1.5 or w > 6.5: bad_.jump += 1
		var sum := 0.0; for q: Dictionary in d.nodes: for w: Array in q.waves: for k: String in w: sum += Level.COST[k]
		if i < 6: points.append(sum)
		if i < 12: fights.append(d.rows.size() - 1)
	check("72 levels: you can always get to the end", bad_.stuck == 0 and bad_.gate == 0, bad_); check("  every jump on foot can be made", bad_.jump == 0 and long_ < T.v.leap_len, "%.1f to %.1f m" % [short_, long_]); check("  no two islands touch, none is empty, and each has a prize", bad_.close == 0 and bad_.empty == 0 and bad_.prize == 0)
	check("  all four ways across turn up", kinds.size() == 4, kinds); check("  four fights in each", fights.all(func(k: int) -> bool: return k == 4)); check("  later levels are harder", points[5] > points[0] * 1.8, points)
	fresh(); var box := 9999.0; for o: Node3D in [A.fx, A.shots]: for m: Node in o.find_children("*", "MultiMeshInstance3D", true, false): box = minf(box, minf(-m.custom_aabb.position.x, m.custom_aabb.end.z))
	check("bullets, sparks and stains are drawn on the furthest island too", box > far and far > 60, "box %.0f, furthest %.0f" % [box, far])
	var one := Level.make(5, 2, 0); var two := Level.make(5, 2, 0); var other := Level.make(6, 2, 0); var say := func(d: Dictionary) -> String: return str(d.nodes.map(func(q: Dictionary) -> Array: return [q.at, q.waves, q.plan.main]))
	check("the same number gives the same level, another gives another", say.call(one) == say.call(two) and say.call(one) != say.call(other))

## Lay some stones far from everything: a firm one, one that gives way, one that moves, and a big one to the side with a chest.
func _path(which: Array) -> Array:
	fresh(); A.mode = "fight"; A.between = true; A.run_.on = true; A.purse.gems = 0; var stones: Array = []; var x := 206.0
	for k: String in which: stones.append({"at": Vector2(x, 0), "v": 0, "kind": k, "who": [], "loot": "", "side": false, "axis": Vector2(0, 1), "speed": 1.2, "phase": 0.0}); x += 7.5
	stones.append({"at": Vector2(206, -11), "v": 5, "kind": "still", "who": [], "loot": "light", "side": true, "off": 0})
	A.path.lay({"from": Vector2(200, 0), "to": Vector2(x, 0), "stones": stones}, 0); A.kit.reset(Vector3(206, 0, 0)); A.kit.pos = Vector3(206, 0, 0); A.kit.state = A.kit.AIR; A.kit.state = A.kit.FREE; A.path.step(.01); for s: Dictionary in A.path.list: s.age = .6; s.node.visible = true
	A.path.step(.01); return A.path.list
func _stones() -> void:
	print("Stepping stones"); var s: Array = _path(["still", "crumble", "move"]); check("the stones are up, and you can stand on them", s.all(func(q: Dictionary) -> bool: return q.up) and A.ground(A.kit.pos) == s[0].idx, A.ground(A.kit.pos)); go(1.0); var safe_: Vector3 = A.kit.last_safe
	go(.35, {"dash_p": 1, "move": Vector3.RIGHT}); check("a dash takes you to the next one", A.ground(A.kit.pos) == s[1].idx, A.kit.pos); check("  with a gem or two from the gap", A.purse.gems >= 1, A.purse.gems); check("the cracked one shakes under you", s[1].shake > 0); go(.25); check("  and still holds", A.ground(A.kit.pos) == s[1].idx); A.purse.gems = 10; T.v.falling = 1; go(.6); check("  then gives way", A.ground(s[1].pos) < 0 and A.kit.state == A.kit.FALL, A.kit.state)
	go(.8); check("you are back on the last firm stone", A.kit.pos.distance_to(safe_) < 2.2 and A.ground(A.kit.pos) == s[0].idx, A.kit.pos); check("  four gems poorer, with every heart", A.purse.gems == 6 and A.kit.hearts == A.hearts_max(), [A.purse.gems, A.kit.hearts]); go(2.6); T.v.falling = 0; check("the cracked one comes back", s[1].up and A.ground(s[1].pos) == s[1].idx)
	A.kit.pos = Vector3(s[2].pos.x, 0, s[2].pos.z); A.kit.vel = Vector3.ZERO; var was: Vector3 = s[2].pos; var rel: Vector3 = A.kit.pos - s[2].pos; go(1.0); check("the sliding one carries you", s[2].pos.distance_to(was) > .4 and (A.kit.pos - s[2].pos).distance_to(rel) < .1, s[2].pos.distance_to(was)); check("  but is not a place to come back to", A.ground(A.kit.last_safe) != s[2].idx)
	A.kit.state = A.kit.LEAP; A.kit.to = A.kit.pos; was = A.kit.to; A.path._carry(s[2], Vector3(.2, 0, 0)); check("a leap follows the stone it is going to", A.kit.to.distance_to(was + Vector3(.2, 0, 0)) < .01, A.kit.to - was); A.kit.state = A.kit.FREE
	check("there is a chest on the stone at the side", A.loot.waiting().size() == 1); A.kit.pos = A.loot.waiting()[0].at + Vector3(1.2, 0, 0); go(1.6); check("  touch it and the Light is yours", A.purse.light >= 3 and A.loot.waiting().is_empty(), A.purse.light); go(1.0)
	s = _path(["still", "still"]); check("stones that you leave sink, and the chest with them", A.loot.waiting().size() == 1); A.path.sink(); check("  at once", A.loot.waiting().is_empty() and A.path.list.is_empty()); go(1.5); check("  and nothing is left", A.path.leaving.is_empty())
	# every way on foot of a few levels, by the bot
	var worst := 0.0; var falls := 0; var ok := 0; var tried := 0
	for i in 3:
		run_(40 + i); var bot := preload("res://bot.gd").new(); bot.A = A; bot.pick = 0; var time := 0.0; tried += 1; A.counts.clear()
		while time < 25 and A.run_.phase == "ways": go(1.0 / 60, bot.think(1.0 / 60)); time += 1.0 / 60; falls += 1 if A.kit.state == A.kit.FALL and A.kit.st < .02 else 0
		ok += 1 if A.run_.phase == "fight" and A.ground(A.kit.pos) >= 0 and A.world.here == A.run_.node().area else 0; worst = maxf(worst, time); go(1.2)
		if A.foes.is_empty(): ok -= 1
	check("the bot crosses three paths, and a fight waits on the other side", ok == tried, "%d of %d, slowest %.1f s, %d falls" % [ok, tried, worst, falls])

func _purse() -> void:
	print("Money"); var p := Purse.new(); p.light = 15; check("put in the 15 you have, and 35 are left to pay", p.pour("flask", 99) == 15 and p.left("flask") == 35 and p.light == 0 and p.flasks() == 1, p.left("flask")); p.light = 20; p.pour("flask", 5); p.lost(); check("  going down takes what you carry, not what you paid", p.light == 0 and p.left("flask") == 30); check("  a third flask has to wait for the second", not p.on_sale("flask2"))
	p.light = 40; check("  the next run finishes it", p.pour("flask", 99) == 30 and p.light == 10 and p.flasks() == 2); p.new_run(); p.lost(); check("  and it is yours from then on", p.has("flask") and p.flasks() == 2 and p.on_sale("flask2")); check("  nothing more goes into it", p.pour("flask", 5) == 0)
	var one: int = Purse.WARES.speed[2]; var two: int = one + Purse.WARES.speed[3]; p.gems = one + two + 50
	check("gems buy things for one run", p.buy("speed") and p.gems == two + 50); check("  dearer each time, and only so often", two > one and p.price("speed") == two and p.buy("speed") and not p.can_buy("speed") and not p.buy("speed") and p.gems == 50); check("  not without the money", p.price("card") > 50 and not p.buy("card") and p.gems == 50); p.new_run(); check("  and a new run starts without them", p.gems == 0 and p.bought.is_empty())
	# keeping it. A game that is opened: first the save in this browser, then, later, the one the page keeps
	var make := func(at: int, light: int, base: Array, paid := {}, owned := []) -> String: return JSON.stringify({"v": 1, "at": at, "base": base, "light": light, "paid": paid, "owned": owned, "runs": 4, "wins": 0, "best": 3})
	var q := Purse.new(); q._read(make.call(100, 7, [0, 0], {"start": 12}, ["flask"])); check("what you own is saved and comes back", q.light == 7 and q.left("start") == 28 and q.has("flask") and q.runs == 4 and q.best == 3, q.pack()); check("  and reading it is no reason to write it again", not q.dirty)
	q = Purse.new(); q.changed.emit(); q._read(make.call(100, 30, [100, 30], {"flask": 15}), true); check("just opening the game takes nothing away", q.light == 30 and q.left("flask") == 35 and not q.dirty, q.pack())
	q = Purse.new(); q.light = 4; q.runs = 1; q.stamp = 500; q._read(make.call(100, 30, [100, 30]), true); check("Light found before the page answered is added", q.light == 34 and q.dirty, q.light)
	q = Purse.new(); q._read(make.call(200, 12, [100, 30], {"flask": 33})); q._read(make.call(100, 30, [100, 30], {"flask": 15}), true); check("the page is behind: what you spent stays spent", q.light == 12 and q.left("flask") == 17 and q.dirty, q.pack())
	q = Purse.new(); q._read(make.call(100, 30, [100, 30])); q._read(make.call(300, 5, [300, 5], {"flask": 25}), true); check("this browser is behind: the page knows better", q.light == 5 and q.left("flask") == 25 and not q.dirty, q.pack())
	q = Purse.new(); q._read(make.call(300, 36, [100, 30])); q._read(make.call(200, 10, [200, 10], {"flask": 20}), true); check("played in two places at once: both count", q.light == 16 and q.left("flask") == 30, q.pack())
	q = Purse.new(); q._read("", true); check("nothing kept yet, and nothing to keep", q.agreed and not q.dirty); q._read(make.call(100, 7, [0, 0], {"start": 12}))
	for junk: String in ["", "x", "[]", "5", "{}", '{"v":1,"paid":5,"owned":3,"light":"x"}', '{"v":1,"at":"z","base":[1],"light":[],"paid":{"heart":"no","nope":3},"owned":[1,null]}', '{"v":2,"light":500}']: q._read(junk); q._read(junk, true)
	check("a broken save does no harm", q.light == 7 and q.left("start") == 28 and not q.paid.has("nope") and q.left("heart") == 90, q.pack())

## Guns and ways to fight are things you find.
func _finds() -> void:
	print("Finding things"); fresh(); A.guns = ["disc", "lob"]; A.purse.runs = 0; A.run_.fixed = 21; A.run_.on = false; A.run_.prepare(); A.world.work(9999.0); A.run_.enter(); A.run_.landed(); go(1.6)
	check("a run starts with the question how Echo will fight", A.cards.open and A.cards.ids == ["style:cross", "style:dance", "style:bounce"], A.cards.ids); check("  and with Twin Sparks in both hands", A.guns == ["spark", "spark"], A.guns); A.cards.pick(1); check("  you pick Blade Dance", A.style == "dance" and A.styles == ["dance"], A.styles)
	check("  then a super", A.cards.open and A.cards.ids == ["star", "wind", "ice"], A.cards.ids); A.cards.t = 1; A.cards.pick(0); go(.8); check("  and off you go", A.run_.phase == "ways" and A.rides.list.size() > 0, A.run_.phase)
	A._key(KEY_1); A._key(KEY_2); A._cycle(1); check("the number keys only know what Echo knows", A.style == "dance", A.style); A._key(KEY_G); check("G gives no guns away on a run", A.guns == ["spark", "spark"])
	A.cards.styles("Another way", Callable()); check("Echo can learn another", A.cards.ids.size() == 3 and not A.cards.ids.has("style:dance"), A.cards.ids); A.cards.t = 1; A.cards.pick(2); var new: String = A.style; go(.7); A._key(KEY_1); check("  and then 1 and 2 change between them", A.style == "dance" and A.styles == ["dance", new]); A._cycle(1); check("  and so does the d-pad", A.style == new)
	# a gun
	var went := [0]; A.cards.guns(func() -> void: went[0] += 1); check("a gun: three you do not carry", A.cards.ids.size() == 3 and not A.cards.ids.has("gun:spark"), A.cards.ids); var g: String = A.cards.ids[1].substr(4); A.cards.t = 1; A.cards.pick(1); check("  who takes it", A.cards.open and A.cards.ids == ["who:0", "who:1", "who:2"] and went[0] == 0, A.cards.title); A.cards.t = 1; A.cards.pick(1); check("  Echo", A.guns == ["spark", g] and went[0] == 1, A.guns); go(.7)
	check("  both pictures are in the corner", A.cards.hands.size() == 2)
	A.cards.guns(func() -> void: went[0] += 1); A.cards.t = 1; A.cards.pick(0); A.cards.t = 1; A.cards.pick(2); check("  or sell it", went[0] == 2 and A.guns == ["spark", g]); var had: int = A.purse.gems; A.kit.safe = 9; go(2.5); check("  for 40 gems", A.purse.gems - had >= 30, A.purse.gems - had)
	# it comes home with you, and through practice
	A.deck.held = ["petals"]; A.fam.recount(); A.fam.petals = 5; A.roost.enter(false); A.roost.landed(); go(.3); check("home again, with your guns and what Echo knows", A.guns == ["spark", g] and A.styles == ["dance", new] and A.fam.petals == 5)
	A.roost.to_practice(); go(3.0); A.next_gun(0); A.next_gun(1); A._key(KEY_6); check("in practice you can try them all", A.mode == "practice" and A.style == "tag" and A.guns[0] == "clap", [A.mode, A.style, A.guns]); A._switch(); go(3.0); check("  and get your own back", A.mode == "home" and A.guns == ["spark", g] and A.styles == ["dance", new] and A.style == new and A.fam.petals == 5 and A.fam.n("petals") == 1, [A.guns, A.style, A.fam.petals])
	# the market
	var seen := {}; for i in 40: A.run_.coming = {"seed": i, "n": 2, "look": 0}; A.roost._lay_out(); for o: Dictionary in A.roost.goods: if o.pay == "gems": seen[o.id] = seen.get(o.id, 0) + 1
	check("Tully sometimes has a gun, sometimes a lesson", seen.get("gun", 0) > 6 and seen.get("style", 0) > 6 and seen.get("card", 0) == 40, seen); A.roost._give("gun"); check("  a gun is dealt at once", A.cards.open and A.cards.ids[0].begins_with("gun:")); A.cards.t = 1; A.cards.pick(0); A.cards.t = 1; A.cards.pick(0); check("  and you have it", A.guns[0] != "spark"); go(.7); A.roost._give("style"); A.cards.t = 1; A.cards.pick(0); check("  a lesson too", A.styles.size() == 3, A.styles)
	# down
	A.run_.on = false; A.roost.enter(true); check("go down, and they are gone", A.guns == ["spark", "spark"] and A.styles.is_empty())
	var first := 0; var some := 0; var cards_ := 0; for s in 60: for n: int in [1, 2 + s % 5]: var plan: Dictionary = Level.make(s, n, 0); var has_: bool = plan.nodes.any(func(q: Dictionary) -> bool: return q.get("prize", "") == "gun" and q.kind == "fight"); first += int(has_ and n == 1); some += int(has_ and n > 1); cards_ += plan.nodes.filter(func(q: Dictionary) -> bool: return q.get("prize", "") == "card" and q.kind == "fight").size()
	check("the first level always has a gun, and most others", first == 60 and some > 30 and some < 60, [first, some]); check("  and there are still cards everywhere", cards_ / 120.0 > 1.8, snappedf(cards_ / 120.0, .1))
	check("every card, gun and way to fight has a picture", (A.deck.LIST.keys().slice(15) + A.armory.LIST.keys() + A.echo.STYLES + ["who0", "who1", "who2"]).all(func(id: String) -> bool: return A.cards.Pics.has(id) and A.cards.Pics.P[id].size() <= 16))
	var long: Array = []; var font: Font = A.hud.font; for id: String in A.deck.LIST.keys() + A.armory.LIST.keys().map(func(x: String) -> String: return "gun:" + x) + A.echo.STYLES.map(func(x: String) -> String: return "style:" + x): var q: Dictionary = A.cards.about(id); if font.get_multiline_string_size(q.words, HORIZONTAL_ALIGNMENT_LEFT, A.cards.W - 40, 19).y > font.get_height(19) * (3.1 if q.foot != "" else 4.1): long.append(id)
	check("the words on every card fit", long.is_empty(), long)

func sold(id: String, pay: String) -> Dictionary: return A.roost.goods.filter(func(g: Dictionary) -> bool: return g.id == id and g.pay == pay)[0]
func _home() -> void:
	print("Home"); fresh(); A.purse.light = 15; A.roost.enter(false); A.roost.landed(); go(.5); check("home has six people and seven things for sale", A.roost.folk.size() >= 5 and A.roost.goods.size() == 7, [A.roost.folk.size(), A.roost.goods.size()]); check("  and no enemies", A.foes.is_empty())
	var g: Dictionary = sold("flask", "light"); A.kit.pos = g.at + Vector3(0, 0, 1.3); go(.1); check("walk up to something and it tells you what it is", A.roost.focus.get("id") == "flask", A.roost.focus.get("id")); go(.05, {"use_p": 1, "use": true}); check("one press puts in one Light", A.purse.light == 14 and A.purse.left("flask") == 49, A.purse.light); go(.1); go(3.0, {"use_p": 1, "use": true}); check("holding it puts in the rest", A.purse.light == 0 and A.purse.left("flask") == 35, [A.purse.light, A.purse.left("flask")])
	go(.1); A.purse.light = 50; go(3.0, {"use_p": 1, "use": true}); check("  until it is paid, and no more", A.purse.has("flask") and A.purse.light == 15 and A.kit.flasks == 2, [A.purse.light, A.kit.flasks])
	A.purse.gems = 400; A.run_.on = true; g = A.roost.goods.filter(func(o: Dictionary) -> bool: return o.pay == "gems" and o.id != "card")[0]; A.kit.pos = g.at + Vector3(0, 0, 1.2); go(.1); var before: int = A.purse.gems; go(1.0, {"use_p": 1, "use": true}); check("the market sells one thing for one press", before - A.purse.gems == Purse.WARES[g.id][2], before - A.purse.gems)
	g = sold("card", "gems"); A.deck.supers = [0]; A.kit.pos = g.at + Vector3(0, 0, 1.2); go(.1); go(.1, {"use_p": 1}); check("a card is dealt at once", A.cards.open and A.cards.ids.size() == 3); A.cards.t = 1; A.cards.pick(0); check("  and you have it", A.deck.held.size() + A.deck.supers.size() == 2, [A.deck.held, A.deck.supers])
	A.meter = 30; A.kit.pos = Vector3(0, 0, 6); go(.4, {"nova_p": 1, "use_p": 1}); check("no supers at home", A.kit.state != A.kit.NOVA); A.kit.pos = Vector3(0, 0, 7.5); go(3.0, {"move": Vector3.BACK}); check("nobody falls off by walking", A.ground(A.kit.pos) >= 0 and A.kit.state == A.kit.FREE)
	var bot := preload("res://bot.gd").new(); bot.A = A; var slow := 0.0; var got := 0
	for to: Vector3 in [Vector3(-17.2, 0, -5.9), Vector3(-15, 0, 11), Vector3(19.8, 0, 8.4), Vector3(10.6, 0, -11.6), Vector3(0, 0, 3)]:
		var time := 0.0
		while time < 9 and Vector2(A.kit.pos.x - to.x, A.kit.pos.z - to.z).length() > .8: bot.clock += 1.0 / 60; go(1.0 / 60, bot._route({"fire": false}, to)); time += 1.0 / 60
		slow = maxf(slow, time); got += 1 if time < 9 else 0; if time >= 9: print("     on the way to ", to, " stuck at ", A.kit.pos)
	check("every shop can be walked to over the bridges", got == 5, "slowest %.1f s" % slow); check("  a visit to all of them is well under a minute", slow * 5 < 45)
	A.purse.gems = 77; A.deck.held = ["dash"]; A.roost.to_practice(); go(3.0); check("Gale takes you to practice", A.mode == "practice" and A.foes.size() == 14, A.mode); A._switch(); go(3.0); check("  and back, with your cards and your gems", A.mode == "home" and A.deck.held == ["dash"] and A.purse.gems == 77, [A.mode, A.deck.held])

func _run() -> void:
	print("A whole run"); run_(); check("level 1 starts on an island without a fight", A.run_.n == 1 and A.foes.is_empty() and A.run_.phase == "ways"); check("  with one flask", A.kit.flasks == 1)
	var fights := 0; var bosses: Array = []
	for level in range(1, 7):
		check("level %d of 6" % level, A.run_.n == level and A.mode == "fight", A.run_.n)
		var steps := 0
		while A.run_.node().kind != "gate" and steps < 6: var e: Dictionary = A.run_.plan.links[A.run_.node().out[0]]; A.run_.jump(e.b); await clear_(); fights += 1; steps += 1; if A.cards.open: use_card()
		bosses.append(A.run_.guards.size()); check("  a card, a chest, and the giant pad", A.loot.waiting().size() == 1, A.run_.phase); var light: int = A.purse.light; A.kit.pos = A.loot.waiting()[0].at; await until(func() -> bool: return A.flight.pads.size() > 0, 3); go(.6); check("  the chest holds Light", A.purse.light - light >= 6, A.purse.light - light)
		A.kit.hearts = 1; A.kit.flasks = 0; A.kit.pos = A.flight.pads[0].at + Vector3(4, 0, 0); go(.3); A.kit.pos = A.flight.pads[0].at; var cards_: int = A.deck.held.size(); var t0 := await until(func() -> bool: return A.flight.busy(), 3); check("  stand on it and you are off", t0 < 1.6 and A.kit.state == A.kit.RIDE, "%.1f s" % t0)
		await until(func() -> bool: return not A.flight.busy(), 8); check("  home, with hearts and flask full, and your cards", A.mode == "home" and A.kit.hearts == A.hearts_max() and A.kit.flasks == 1 and (A.deck.held.size() == cards_ or level == 6), [A.kit.hearts, A.kit.flasks, A.deck.held.size()])
		if level < 6: go(.3); A.kit.pos = Vector3(6, 0, 0); go(.3); A.kit.pos = Vector3.ZERO; await until(func() -> bool: return A.flight.busy(), 3); await until(func() -> bool: return not A.flight.busy(), 8); go(1.0)
	check("24 fights, with one guard at the end of each level", fights == 24 and bosses == [1, 1, 1, 1, 1, 1], [fights, bosses]); check("the last one down is a win", A.purse.wins == 1 and not A.run_.on and A.purse.gems == 0 and A.deck.held.is_empty(), A.purse.wins)
	# going down
	run_(); A.run_.jump(1); A.purse.gems = 50; A.purse.light = 9; A.purse.paid = {"flask": 15}; A.deck.held = ["dash"]; A.kit.hearts = 1; go(1.0); A.kit.safe = 0; A.kit.state = A.kit.FREE; A.kit.hurt(A.kit.pos + Vector3.RIGHT); check("the last heart gone and you are down", A.kit.state == A.kit.DOWN and not A.run_.on); go(1.5); go(.1, {"fire_p": 1, "fire": true}); await until(func() -> bool: return A.mode == "home" and not A.flight.busy(), 8)
	check("  you wake up at home with nothing", A.mode == "home" and A.purse.gems == 0 and A.purse.light == 0 and A.deck.held.is_empty() and A.deck.supers.is_empty(), [A.purse.gems, A.purse.light]); check("  but what you paid in is still there", A.purse.left("flask") == 35); A.kit.pos = Vector3(6, 0, 0); go(.3); A.kit.pos = Vector3.ZERO; await until(func() -> bool: return A.flight.busy(), 3); await until(func() -> bool: return not A.flight.busy(), 8); check("  and the next run is level 1 again", A.run_.n == 1 and A.run_.on)
	# what you own
	fresh(); A.purse.owned = {"start": true, "choice": true, "heart": true, "flask": true}; A.start_fight(); check("an extra heart and a second flask from the start", A.kit.hearts == int(T.v.hearts) + 1 and A.kit.flasks == 2, [A.kit.hearts, A.kit.flasks]); A.cards.t = 1; A.cards.pick(0); go(.8); check("  a head start: four cards to choose from", A.cards.open and A.cards.ids.size() == 4, A.cards.ids); A.cards.t = 1; A.cards.pick(3); check("  and the fourth can be taken", A.deck.held.size() == 1 and not A.cards.open)
	run_(); A._switch(); check("T asks first", A.run_.on); A._switch(); await until(func() -> bool: return A.mode == "home" and not A.flight.busy(), 8); check("  and gives up the run at the second press", A.mode == "home" and not A.run_.on)

## The guards of levels 1, 2 and 4: in runs, and what each of them asks of you.
func keeper_(n: int, only := "") -> Node3D:
	run_(21, n); A.run_.jump(A.run_.plan.nodes.size() - 1); A.wave = A.run_.node().waves.size(); A.wave_wait = 0; A.run_._guards(); var b: Node3D = A.boss; if only != "": b.set_meta("only", only)
	await until(func() -> bool: A.kit.safe = 1; return b.act == "walk", 6); A.kit.hearts = 99; A.kit.safe = 0; return b
## Close the game now, and open it again: only what is written down comes along.
func reopen() -> void:
	A.run_.nap = 0; go(.3 if A.run_.stage == "home" else .02); A.purse.stamp += 100; A.purse.set_at += 100; var words := JSON.stringify(A.purse.pack()); fresh(); A.purse.keep = false; A.purse._read(words)
func again() -> void: reopen(); check("  there is a run to carry on with", A.run_.carry_on(), A.run_.told()); await until(func() -> bool: return not A.flight.busy(), 12); go(.1)
## Three games in one save.
func trial() -> Purse: var p := Purse.new(); p.keep = false; return p   # one that never touches the real save
func _slots() -> void:
	print("Save slots"); var say := func(d: Dictionary) -> String: return JSON.stringify(d)
	var G := func(p: Purse, i: int) -> Purse.Game: return p.games[i]
	var old := {"v": 1, "at": 300, "base": [300, 9], "light": 9, "paid": {"heart": 20}, "owned": ["flask"], "runs": 6, "wins": 1, "best": 6, "run": {"stage": "ways", "seed": 4}, "set": {"music": .3, "learnt": 1}}
	var p := trial(); p._read(say.call(old)); check("a save from before there were slots is slot 1, all of it", p.now == 0 and p.light == 9 and p.has("flask") and p.left("heart") == 70 and p.runs == 6 and p.wins == 1 and p.run.get("seed") == 4 and p.learnt and p.prefs == {"music": .3}, p.pack()); check("  the other two are empty, and nothing needs writing", not G.call(p, 1).used() and not G.call(p, 2).used() and not p.dirty)
	p._read(say.call(old), true); check("  the page has the same old save: still nothing twice", p.light == 9 and p.runs == 6 and not p.dirty, [p.light, p.dirty])
	p.gems = 40; p.bought = {"speed": 1}; p.choose(1); check("slot 2 begins with nothing", p.light == 0 and p.owned.is_empty() and p.runs == 0 and p.run.is_empty() and p.gems == 0 and p.bought.is_empty() and p.flasks() == 1 and not p.learnt); p.light = 50; p.pour("flask", 30); p.new_run(); p.prefs.music = .8
	var both := p.written(); var q := trial(); q._read(both); check("  and is saved beside slot 1", q.now == 1 and q.light == 20 and q.left("flask") == 20 and q.runs == 1 and G.call(q, 0).light == 9 and G.call(q, 0).owned.has("flask"), q.pack()); q.choose(0); check("  back in slot 1 everything is as you left it, with the same settings", q.light == 9 and q.runs == 6 and q.run.get("seed") == 4 and q.prefs.music == .8, [q.light, q.runs, q.prefs])
	# two copies of the save: this browser and the page
	var far := func(one: Dictionary, two: Dictionary, more := {}) -> Dictionary: var d := {"v": 1, "at": 100, "base": [100, 0], "gen": 0, "light": 0, "runs": 1, "set": {}, "set_at": 100, "slot": 0, "more": [{}, {}]}; d.merge(one, true); d.more[0] = two; d.merge(more, true); return d
	p = trial(); p._read(say.call(far.call({"light": 5}, {"at": 200, "light": 8, "runs": 2}))); p._read(say.call(far.call({"at": 400, "light": 30, "runs": 9}, {"at": 150, "light": 1, "runs": 1, "base": [150, 1]})), true); check("two copies: every slot is brought together on its own", G.call(p, 0).light == 35 and G.call(p, 0).runs == 9 and G.call(p, 1).light == 9 and G.call(p, 1).runs == 2 and p.dirty, [G.call(p, 0).light, G.call(p, 1).light])
	var page: Dictionary = far.call({"light": 12, "owned": ["flask"], "runs": 7}, {"at": 90, "light": 3, "runs": 2, "learnt": 1}); var there: Dictionary = page.duplicate(true); there.base = [100, 12]; there.more[0].base = [90, 3]
	p = trial(); p._read(say.call(there)); p._read(say.call(page), true); check("the page and this browser agree", not p.dirty and p.light == 12, [p.dirty, p.light]); p.empty(0); check("deleting a slot: it is empty, and you are in the other one", not G.call(p, 0).used() and p.now == 1 and p.light == 3 and p.dirty, [p.now, p.light, p.dirty])
	var kept := p.written(); q = trial(); q._read(kept); q._read(say.call(page), true); check("  an older copy does not bring it back", not G.call(q, 0).used() and G.call(q, 1).light == 3 and q.dirty, q.pack())
	p = trial(); p._read(say.call(old)); p._read(say.call(old), true); p.empty(0); q = trial(); q._read(p.written()); q._read(say.call(old)); q._read(say.call(old), true); check("  nor does one from before there were slots: not even the lesson counts as done", not G.call(q, 0).used() and q.prefs.music == .3, q.pack())
	p = trial(); p._read(say.call(there)); p._read(say.call(page), true); p.empty(0)
	q = trial(); q._read(say.call(there)); q._read(kept, true); check("  and it goes in every other place, too", not G.call(q, 0).used() and G.call(q, 1).runs == 2 and not q.dirty, q.pack())
	q.choose(0); q.light = 4; q.new_run(); p._read(q.written(), true); check("  what you begin there afterwards counts", G.call(p, 0).light == 4 and G.call(p, 0).runs == 1 and G.call(p, 0).owned.is_empty(), p.pack())
	q = trial(); q.choose(0); q.light = 6; q.new_run(); q.stamp = 950; q._read(say.call(far.call({"gen": 2, "light": 40, "owned": ["flask"], "runs": 5}, {}, {"slot": 1})), true); check("a new browser, played in before the page answered: added, nothing lost", q.light == 46 and q.has("flask") and q.runs == 5 and G.call(q, 0).gen == 2, q.pack()); check("  and you stay in the slot you are playing", q.now == 0)
	q = trial(); q._read(say.call(far.call({}, {"at": 90, "runs": 3}, {"slot": 1})), true); check("not picked one yet: the one you played last, wherever that was", q.now == 1)
	for junk: Variant in [{"more": 5}, {"more": [1, "x"]}, {"more": [{"gen": "x", "light": [], "run": 3, "owned": 2}, {"at": {}}]}, {"slot": 77}, {"slot": "a"}, {"set": 4, "set_at": "b"}, {"more": [{}, {}, {}, {}, {}]}]: var d := {"v": 1, "at": 100, "light": 7, "runs": 1}; d.merge(junk, true); q = trial(); q._read(JSON.stringify(d)); q._read(JSON.stringify(d), true); if q.light + G.call(q, 0).light < 7 or q.now < 0 or q.now > 2: check("a broken save does no harm", false, junk)
	# the screen
	fresh(); A.purse.keep = false; var M = A.menu; M.open("title"); check("never played: Play, and no slots to think about", names()[0] == "play" and M.list[0].name == "Play" and not "slots" in names(), names())
	A.purse.learnt = true; A.purse.light = 5; run_(); A.purse.keep = false; A.purse.learnt = true; A.purse.owned = {"heart": true}; A.purse.light = 5; A.deck.supers = [1]; A.deck.held = ["dash"]; A.styles = ["dance"]; A.set_style("dance"); A.purse.gems = 33; A.run_.ways(); go(.4); var hearts: int = A.hearts_max(); var seed_: int = A.run_.plan.seed; M = A.menu; M.to_title()
	check("a run in slot 1: Continue says so", names().slice(0, 3) == ["continue", "drop", "slots"] and M.list[0].sub.begins_with("Slot 1.  Level 1 of 6"), M.list[0]); stand_on("slots"); press(KEY_ENTER); check("the slots, and you stand on yours", M.page == "slots" and M.list[M.sel].id == "slot0" and names() == ["slot0", "slot1", "slot2", "del0", "back"], names())
	press(KEY_DOWN); check("below it: Delete", M.list[M.sel].id == "del0"); press(KEY_DOWN); check("  then Back", M.list[M.sel].id == "back"); press(KEY_DOWN); check("  and round again", M.list[M.sel].id == "slot0"); press(KEY_LEFT); check("left and right: the slots, all the way round", M.list[M.sel].id == "slot2"); press(KEY_DOWN); check("  an empty one has no Delete", M.list[M.sel].id == "back"); press(KEY_UP); press(KEY_LEFT); check("  slot 2", M.list[M.sel].id == "slot1")
	for i in M.list.size(): for k in i: if M._box(i).intersects(M._box(k)): check("no two things to click on overlap", false, [M.list[i].id, M.list[k].id])
	# the mouse and a gamepad's stick
	var over := func(id: String) -> void: var e := InputEventMouseMotion.new(); e.position = M._box(M._find(id)).get_center(); M.handle(e)
	over.call("slot2"); check("the mouse: over slot 3", M.list[M.sel].id == "slot2"); press(KEY_LEFT); check("  and the keys go on from there", M.list[M.sel].id == "slot1"); over.call("del0"); check("  over Delete", M.list[M.sel].id == "del0"); over.call("back"); M._turn(1); check("  left and right do nothing on Back", M.list[M.sel].id == "back"); M._move(-1); M._move(-1); check("a stick: up from Back, to the slot you came from", M.list[M.sel].id == "slot0", M.list[M.sel].id); M._turn(1)
	press(KEY_ENTER); check("an empty slot: a new game", A.purse.now == 1 and not A.hud.menu and A.deck.held.is_empty() and A.purse.gems == 0 and A.purse.light == 0 and A.hearts_max() == hearts - 1, [A.purse.now, A.purse.gems, A.hearts_max()]); until(func() -> bool: return A.lesson.on and not A.flight.busy(), 9); check("  and the lesson begins", A.lesson.on)
	A.lesson.leave(); until(func() -> bool: return A.mode == "home" and not A.flight.busy(), 9); go(.3); check("  then home, where nothing is paid for", A.purse.learnt and A.roost.goods.filter(func(g: Dictionary) -> bool: return g.done).is_empty()); A.purse.light = 3; A.purse.runs = 2
	M.to_title(); check("Continue is slot 2 now", names()[0] == "play" and M.list[0].name == "Continue" and M.list[0].sub.begins_with("Slot 2."), M.list[0]); stand_on("slots"); M.pick(); press(KEY_LEFT); press(KEY_ENTER); until(func() -> bool: return A.run_.on and not A.flight.busy(), 9); go(.3)
	check("back to slot 1: into its run, with your card, gems and hearts", A.purse.now == 0 and A.run_.on and A.run_.plan.seed == seed_ and A.deck.held == ["dash"] and A.purse.gems == 33 and A.purse.light == 5 and A.hearts_max() == hearts, [A.purse.now, A.deck.held, A.purse.gems, A.purse.light]); check("  slot 2 has kept its own", G.call(A.purse, 1).light == 3 and G.call(A.purse, 1).runs == 2 and G.call(A.purse, 1).run.is_empty())
	M.to_title(); stand_on("slots"); M.pick(); press(KEY_DOWN); press(KEY_ENTER); check("deleting asks first, says what goes, and Keep it is first", M.page == "ask" and names() == ["no", "yes"] and M.ask.words.contains("the run that is waiting") and M.ask.words.contains("your upgrades") and M.ask.words.contains("5 Light"), M.ask.get("words")); press(KEY_ENTER); check("  keep it", M.page == "slots" and G.call(A.purse, 0).used()); press(KEY_ENTER); press(KEY_DOWN); press(KEY_ENTER)
	check("  delete it: slot 1 is empty, and slot 2 is the one you played last", M.page == "slots" and not G.call(A.purse, 0).used() and A.purse.now == 1 and A.purse.light == 3 and M.list[M.sel].id == "slot0" and A.mode == "home" and not A.run_.on, [M.page, A.purse.now, A.purse.light]); check("  home belongs to slot 2 now", A.hearts_max() == hearts - 1 and A.roost.goods.filter(func(g: Dictionary) -> bool: return g.done).is_empty())
	press(KEY_ESCAPE); check("back: Continue is slot 2", M.page == "title" and M.list[0].sub.begins_with("Slot 2."), M.list[0]); stand_on("slots"); M.pick(); press(KEY_DOWN); press(KEY_ENTER); press(KEY_DOWN); press(KEY_ENTER); press(KEY_ESCAPE); check("everything deleted: like the very first time", names()[0] == "play" and M.list[0].name == "Play" and not "slots" in names() and A.purse.now == 0, names())

# --- the start screen, the options and the keys
func press(k: Key) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = true; A.menu.handle(e)
func stand_on(id: String) -> void: for i in A.menu.list.size(): if A.menu.list[i].id == id: A.menu.sel = i
func names() -> Array: return A.menu.list.filter(func(q: Dictionary) -> bool: return q.kind != "head").map(func(q: Dictionary) -> String: return q.id)
func _menus() -> void:
	print("Menus"); fresh(); var K = A.Keys; var M = A.menu
	check("every key does one thing, but for the pair that may share", K.LIST.keys().all(func(id: String) -> bool: return (K.key[id] as Array).all(func(c: int) -> bool: return K.does(c, false) == [id] or K.does(c, false) == K.PAIR)))
	K.bind("dash", KEY_J, false); check("a free key: that is all", K.key.dash == [KEY_J] and K.does(KEY_J, false) == ["dash"] and K.does(KEY_SPACE, false).is_empty())
	check("a key somebody has: the two change places", K.bind("fire", K.MOUSE - 2, false) == ["blade"] and K.key.fire == [K.MOUSE - 2] and K.key.blade == [K.MOUSE - 1]); check("one of two keys: the other one stays", K.bind("flask", KEY_Q, false) == ["swap"] and K.key.swap == [KEY_SHIFT] and K.key.flask == [KEY_Q])
	K.restore({}); check("the shared key, taken by a third: both get another", K.bind("flask", KEY_E, false) == ["super", "use"] and K.key.super == [KEY_F] and K.key.use == [KEY_F] and K.key.flask == [KEY_E]); K.restore({}); K.bind("use", KEY_F, false); check("one of the pair takes a key: nobody ends up on the same one", K.does(KEY_E, false) == ["flask"] and K.does(KEY_F, false) == ["super", "use"], K.key)
	K.restore({}); check("Esc can never be taken", K.bind("dash", KEY_ESCAPE, false).is_empty() and K.key.dash == [KEY_SPACE]); K.bind("dash", JOY_BUTTON_A, true); check("the gamepad has its own", K.pad.dash == [JOY_BUTTON_A] and K.pad.use == [K.LT] and K.key.dash == [KEY_SPACE])
	var kept: Dictionary = JSON.parse_string(JSON.stringify(K.changed())); K.restore({}); K.restore(kept); check("what you changed comes back from a save, and only that is in it", K.pad.dash == [JOY_BUTTON_A] and kept.size() == 2, kept); K.restore({"k_dash": "x", "k_fire": [], "p_swap": [3.0, null]}); check("  nonsense in it does no harm", K.key.dash == [KEY_SPACE] and K.key.fire == [K.MOUSE - 1] and K.pad.swap == [3]); K.restore({})
	# the pages
	M.open("title"); check("never played: Play, and it begins with the lesson", names()[0] == "play" and M.list[0].sub.contains("lesson") and not "lesson" in names(), names()); press(KEY_ESCAPE); check("Esc does not leave the start screen", A.hud.menu and M.page == "title"); stand_on("options"); press(KEY_ENTER); check("the options", M.page == "options" and names()[0] == "sound")
	stand_on("music"); for i in 20: press(KEY_LEFT)
	check("music down to nothing", T.v.music == 0.0 and A.purse.prefs.music == 0.0, T.v.music); stand_on("blood"); press(KEY_RIGHT); check("more blood", T.v.blood == 2.0); press(KEY_RIGHT); check("  and round to none", T.v.blood == 0.0); stand_on("rumble"); press(KEY_RIGHT); check("no rumble", A.prefs.rumble == 0.0)
	stand_on("keys"); press(KEY_ENTER); stand_on("dash"); press(KEY_ENTER); check("it waits for a key", M.grab == "dash"); press(KEY_ESCAPE); check("  Esc: never mind", M.grab == "" and K.key.dash == [KEY_SPACE] and M.page == "keys"); press(KEY_ENTER); press(KEY_K); check("  K it is, and it is saved", K.key.dash == [KEY_K] and A.purse.prefs.k_dash == [KEY_K])
	press(KEY_ESCAPE); check("back to where you were", M.page == "options" and M.list[M.sel].id == "keys"); press(KEY_ESCAPE); check("  and to the start", M.page == "title" and M.list[M.sel].id == "options")
	check("texts name the new key", A.hud.key("dash") == "K"); reopen(); check("all of it is there the next time", T.v.music == 0.0 and T.v.blood == 0.0 and A.prefs.rumble == 0.0 and A.Keys.key.dash == [KEY_K], [T.v.music, T.v.blood, A.prefs.rumble, A.Keys.key.dash]); M = A.menu; M.open("title"); stand_on("options"); M.pick(); stand_on("keys"); M.pick(); stand_on("normal"); M.pick(); check("all keys back to normal", A.Keys.changed().is_empty() and not A.purse.prefs.has("k_dash"))
	# a run in the save
	T.v = T.fresh(); run_(); A.deck.supers = [0]; A.run_._head_start(); go(.6); M = A.menu; M.open("pause"); check("the pause, on a run", names() == ["on", "options", "moves", "give", "leave"], names()); stand_on("leave"); M.pick(); check("save and leave: the start screen, with Continue", M.page == "title" and A.mode == "home" and names()[0] == "continue" and not "play" in names() and M.list[0].sub.contains("Level 1 of 6"), M.list[0])
	stand_on("continue"); M.pick(); until(func() -> bool: return not A.flight.busy(), 9); go(.5); check("  and you are in it again", A.run_.on and A.mode == "fight" and not A.hud.menu and A.run_.n == 1)
	M.open("pause"); stand_on("give"); M.pick(); check("giving up asks first, and No is first", M.page == "ask" and names() == ["no", "yes"]); M.pick(); check("  no", M.page == "pause" and A.run_.on); stand_on("give"); M.pick(); stand_on("yes"); M.pick(); until(func() -> bool: return not A.flight.busy() and A.mode == "home", 9); go(.3); check("  yes: home, and that run is gone", A.mode == "home" and not A.run_.on and A.purse.run.is_empty())
	M.open("title"); check("now there is Play, and the lesson", names().slice(0, 3) == ["play", "slots", "lesson"], names()); stand_on("play"); M.pick(); check("Play: you stand at home", A.mode == "home" and not A.hud.menu and not A.paused)

# --- the lesson, played by a robot that does what it is told
func _lesson() -> void:
	print("The lesson"); fresh(); A.roost.enter(false); A.roost.landed(); var L = A.lesson; L.start(); until(func() -> bool: return L.on and not A.flight.busy(), 9); check("it begins with running", L.on and L.now() == "walk" and A.mode == "practice" and A.foes.is_empty())
	var near := func() -> Node3D: var all: Array = A.foes.filter(func(f: Node3D) -> bool: return not f.gone); all.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.pos.distance_to(A.kit.pos) < b.pos.distance_to(A.kit.pos)); return all[0] if all.size() else null
	for i in L.STEPS.size() - 1:
		var id: String = L.STEPS[i][0]; if L.i != i: check("  stuck before " + id, false, L.now()); return
		var t := 0.0; var full: int = A.kit.hearts; var least := full; var struck := 0.0
		while L.i == i and t < 40.0:
			var f: Node3D = near.call(); var p: Vector3 = f.pos if f else A.home; var way: Vector3 = (p - A.kit.pos).normalized(); t += .4; least = mini(least, A.kit.hearts); struck = maxf(struck, A.stain)
			match id if not L.done else "":
				"walk": go(.4, {"move": Vector3.RIGHT.rotated(Vector3.UP, t)})
				"fire": go(.4, {"fire": true, "fire_p": 1, "at": p})
				"dash": go(.4, {"dash_p": 1, "move": Vector3.RIGHT.rotated(Vector3.UP, t * 2)})
				"echo": go(.05, {"dash_p": 1, "move": way.rotated(Vector3.UP, .5), "at": p}); go(.7, {"fire": true, "at": p})
				"swap": go(.35, {"dash_p": 1, "move": way.rotated(Vector3.UP, .5), "at": p}); go(.4, {"swap_p": 1, "at": p})
				"blade":
					if p.distance_to(A.kit.pos) > 2.2: go(.2, {"move": way, "at": p})
					else: go(.24, {"blade_p": 1, "at": p})
				"dodge":
					if t < 5.0: go(.4)   # first it stands there and lets it happen
					else: go(.4, {"fire": true, "at": p})
				"flask": go(.3, {"flask_p": 1})
				"super": go(.4, {"nova_p": 1, "at": p})
				"twin": go(.4, {"twin_p": 1, "at": p})
				"leap": var to: Vector3 = L.goal - A.kit.pos; to.y = 0; go(.4, {"move": to.normalized(), "dash_p": 1} if A.ground(A.kit.pos + to.normalized() * 1.5) < 0 else {"move": to.normalized()})
				_: go(.4)
		check("%s: done" % L.STEPS[i][1], L.i == i + 1, "%.1f s, %.2f" % [t, L.far()])
		if id == "dodge": check("  and being hit cost nothing", least == full and struck > .1, [least, struck])
		if id == "flask": check("  and the hearts are back", A.kit.hearts > A.hearts_max() - 2, A.kit.hearts)
	check("the compass is there", A.flight.pads.size() > 0); var c: Vector3 = A.flight.pads[-1].at; var t_ := 0.0
	while A.mode != "home" and t_ < 20: t_ += .2; var to: Vector3 = c - A.kit.pos; to.y = 0; go(.2, {"move": to.normalized() if to.length() > .5 else Vector3.ZERO, "dash_p": 1} if A.ground(A.kit.pos) > 0 else {"move": to.normalized() if to.length() > .5 else Vector3.ZERO})
	until(func() -> bool: return not A.flight.busy(), 6); check("it throws you home", A.mode == "home" and not L.on, [A.mode, t_]); check("  and you have learnt it", A.prefs.learnt()); check("  with nothing left over from it", A.deck.supers.is_empty() and A.foes.is_empty() and A.kit.hearts == A.hearts_max(), [A.deck.supers, A.foes.size()])
	# leaving it early
	L.start(); until(func() -> bool: return L.on and not A.flight.busy(), 9); go(1); A.menu.open("pause"); check("the pause offers to skip it", "skip" in names() and not "give" in names() and not "leave" in names(), names()); stand_on("skip"); A.menu.pick(); until(func() -> bool: return not A.flight.busy() and A.mode == "home", 9); check("skipped: you are home", A.mode == "home" and not L.on)

func _carry() -> void:
	print("Carrying on"); run_(); A.run_.taught = []; var R = A.run_; A.styles = ["dance"]; A.set_style("dance"); A.deck.supers = [1]; A.deck.held = ["dash", "wire", "heart"]; A.fam.recount(); A.guns = ["long", "hum"]; A.meter = 12.0; A.purse.gems = 77; A.purse.light = 6; A.purse.bought = {"speed": 1}; A.kit.hearts = 4; R.ways(); go(.3)
	var plan_: Dictionary = R.plan; var held: Array = A.deck.held.duplicate(); var offered: Array = A.rides.list.map(func(e: Dictionary) -> String: return e.group)
	await again(); R = A.run_; check("you stand where you stood, in the same level", R.n == 1 and R.at == 0 and R.plan.seed == plan_.seed and R.plan.look == plan_.look and A.mode == "fight" and R.phase == "ways", [R.n, R.at, R.phase]); check("  with your cards, super, guns and way to fight", A.deck.held == held and A.deck.supers == [1] and A.guns == ["long", "hum"] and A.style == "dance" and A.styles == ["dance"], [A.deck.held, A.guns, A.style])
	check("  your gems, Light, hearts and what you bought", A.purse.gems == 77 and A.purse.light == 6 and A.kit.hearts == 4 and A.purse.bought == {"speed": 1}, [A.purse.gems, A.purse.light, A.kit.hearts, A.purse.bought]); check("  and the same ways on", A.rides.list.map(func(e: Dictionary) -> String: return e.group) == offered, offered); check("  the family card still counts", A.fam.count("Volt") == 1)
	# out on the way: a chest of Light off to the side
	R.out = true; A.purse.light += 5; A.purse.gems += 9; await again(); check("a chest on the way is not paid twice", A.purse.light == 6 and A.purse.gems == 77, [A.purse.light, A.purse.gems])
	# in a fight
	R = A.run_; A.rides.clear(); R.jump(1); go(1.2); check("a fight has begun", R.phase == "fight" and A.foes.size() > 1); A.kit.hearts = 2; A.purse.gems += 30; go(.4); await again(); R = A.run_
	check("in the middle of a fight: that fight again, with the hearts you had left", R.phase == "fight" and R.at == 1 and A.kit.hearts == 2 and A.wave <= 1, [R.phase, R.at, A.kit.hearts, A.wave]); check("  and none of its gems", A.purse.gems == 77, A.purse.gems); check("  the map knows where you have been", R.seen == [0, 1], R.seen)
	# after it: the cards on offer are the same ones
	R.plan.nodes[1].prize = "card"; for f in A.foes: A._bury(f)
	A.foes.clear(); A.wave = 99; A.wave_wait = 0; R._clear(); go(1.6); check("the island is clear, and there are cards", A.cards.open); var ids: Array = A.cards.ids.duplicate(); await again(); go(1.2); R = A.run_
	if R.node().prize == "card": check("the same cards again, not new ones", A.cards.open and A.cards.ids == ids, [ids, A.cards.ids])
	# at home, between two levels
	fresh(); run_(); R = A.run_; R.jump(R.plan.nodes[-1].i); A.deck.supers = [2]; A.deck.held = ["fill"]; A.purse.gems = 200; R._way_home(); go(.2); await again(); R = A.run_; check("on the way home: the pad is there again", A.flight.pads.size() == 1 and R.phase == "home", R.phase); R = A.run_
	A.run_.phase = "home"; A.flight.go(A.kit.pos, A.roost.enter.bind(false), A.roost.landed); await until(func() -> bool: return not A.flight.busy(), 14); go(.3); var next_: Dictionary = R.coming.duplicate(); var rug: Array = A.roost.goods.map(func(g: Dictionary) -> String: return g.id); check("at home the next level is already settled", next_.n == 2 and R.stage == "home", [next_, R.stage])
	await again(); R = A.run_; check("  and it stays the same when you come back", A.mode == "home" and R.on and R.n == 1 and R.coming == next_ and R.next.seed == next_.seed, R.coming); check("  so does what is for sale", A.roost.goods.map(func(g: Dictionary) -> String: return g.id) == rug, rug); check("  and your cards", A.deck.held == ["fill"] and A.deck.supers == [2] and A.purse.gems == 200, [A.deck.held, A.purse.gems])
	# going down is final, and so is giving up
	A.world.work(9999.0); R.enter(); R.landed(); go(.2); R.jump(1); go(.2); A.kit.hearts = 1; A.kit.safe = 0; A.kit.state = A.kit.FREE; A.kit.hurt(A.kit.pos + Vector3(1, 0, 0)); check("down: there is nothing to carry on with", A.purse.run.is_empty() and A.run_.saved().is_empty()); reopen(); check("  not even after opening the game again", not A.run_.carry_on())
	# a save that somebody has been at, or that an older game has made
	for bad: Variant in [{}, {"stage": "fight"}, {"stage": "nope", "seed": 4}, {"stage": "ways", "seed": 4, "look": 55}, {"stage": "ways", "seed": "x", "look": 0}]: fresh(); A.purse.run = bad; if A.run_.carry_on(): check("a broken save is not used", false, bad)
	fresh(); A.purse.keep = false; A.purse.run = {"stage": "fight", "seed": 5, "look": 1, "n": 3, "at": 77, "seen": [0, "a", 99], "held": ["dash", "nope", 4], "supers": [9], "guns": ["x"], "styles": ["cross", 3], "hearts": 500, "gems": -4, "bought": {"nope": 3, "speed": 900}}; check("one with nonsense in it still starts", A.run_.carry_on()); await until(func() -> bool: return not A.flight.busy(), 12); go(1.0)
	check("  at the first island of that level, with what made sense", A.run_.n == 3 and A.run_.at == 0 and A.deck.held == ["dash"] and A.guns == ["spark", "spark"] and A.kit.hearts <= A.hearts_max() and A.purse.gems == 0 and A.purse.bought == {"speed": 2}, [A.run_.n, A.run_.at, A.deck.held, A.guns, A.purse.bought])
	# two places: the newer run counts
	var p := Purse.new(); p._read(JSON.stringify({"v": 1, "at": 100, "base": [100, 3], "light": 3, "run": {"stage": "ways", "seed": 1}, "set": {"music": .2}})); p._read(JSON.stringify({"v": 1, "at": 300, "base": [300, 8], "light": 8, "run": {"stage": "land", "seed": 2}, "set": {"music": .9}}), true); check("played somewhere else since: that run, and those settings", p.run.get("seed") == 2 and p.prefs.get("music") == .9 and p.light == 8, p.run)
	p = Purse.new(); p._read(JSON.stringify({"v": 1, "at": 400, "base": [100, 3], "light": 3, "run": {"stage": "ways", "seed": 1}})); p._read(JSON.stringify({"v": 1, "at": 300, "base": [300, 8], "light": 8, "run": {"stage": "land", "seed": 2}}), true); check("the run here is newer: it stays", p.run.get("seed") == 1 and p.light == 8, [p.run, p.light])

func _guards() -> void:
	print("Guards"); var who := {1: "bramble", 2: "kasa", 4: "tatsu"}; var planned := true
	for s in 30: for n: int in who: var g: Dictionary = Level.make(s, n, 0).nodes[-1]; if g.guards != [who[n]] or g.waves.is_empty(): planned = false
	check("every level 1, 2 and 4 ends with its own guard, after a few waves", planned)
	for n: int in who:
		run_(21, n); A.run_.jump(A.run_.plan.nodes.size() - 1); check("level %d: first the small ones" % n, not is_instance_valid(A.boss) and A.run_.node().waves.size() > 0); await until(to_guards, 30); var b: Node3D = A.boss; check("  then %s, alone" % who[n], is_instance_valid(b) and b.kind == who[n] and A.run_.guards == [b], A.run_.guards)
		var hearts_: int = A.kit.hearts; var t0 := await at_(b, "walk", 0, 6); check("  it comes in, and that does not hurt", t0 > 1.5 and t0 < 4.0 and A.kit.hearts == hearts_, "%.1f s" % t0); check("  its health is a guard's, not a boss's", b.full > 2000 and b.full < 6000, b.full)
		var off := ""
		for k in 200:
			A.kit.hearts = 99; go(.1, {"move": Vector3(sin(k * .13), 0, cos(k * .13)) * .3})
			if n != 4 and off == "" and A.ground(b.pos) < 0: off = "%s %d %s" % [b.act, b.leg, b.pos - A.home]
		check("  it never leaves its island", off == "", off); b.hp = b.full * .45; await until(func() -> bool: A.kit.hearts = 99; return b.angry, 14); check("  at half health it gets angry", b.angry)
		A.spawn("mite", A.home + Vector3(2, 0, 2)); var light: float = A.purse.light; b.hurt(99999, "nova", b.pos, "bowl"); check("  its end is a scene, not a pop", b.act == "dying" and not b.gone, b.act); await until(func() -> bool: A.kit.hearts = 99; return b.gone, 4); check("  and then it is over", b.gone and A.boss != b, b.act); await until(calm, 4); check("  the small ones go down with it, and the way is open", A.run_.phase != "fight" and A.purse.light >= light, A.run_.phase)

func _bramble() -> void:
	print("Bramble"); var b := await keeper_(1, "stomp"); check("its belly is hidden while it walks", not b.core.on)
	var walker: Node3D = b.rig; var wrong := 0; var good := 0
	var tip := func(i: int) -> Vector3: return walker.paws[i].transform * Vector3(0, -.9, 0)
	var tips: Array = range(4).map(tip)
	for t in 120:
		walker.pose(1.0 / 60, Vector3(0, 0, -2.1))
		for i in 4:
			var p: Vector3 = tip.call(i); var ahead: bool = p.z < tips[i].z - .005; var lifted: bool = walker.paws[i].position.y > walker.paws[i].get_meta("rest").y + .06; tips[i] = p
			if lifted: good += int(ahead); wrong += int(not ahead)
	check("  its paws go forward in the air, not backward", good > wrong * 4, [good, wrong])
	b = await keeper_(1, "stomp"); var hp: float = b.hp; b.hurt(100, "loaded", b.pos + Vector3(0, 0, -9), "kit"); var shell: float = hp - b.hp; check("  its shell lets less through", shell > 20 and shell < 60, shell)
	await at_(b, "stomp", 1); var t0 := await until(func() -> bool: A.kit.pos = b.pos + b.facing * 2.6; A.kit.vel = Vector3.ZERO; return A.kit.hearts < 99, 3); check("the stomp warns you first", t0 > .7 and A.kit.hearts == 98, "%.2f s" % t0)
	b = await keeper_(1, "stomp"); var spot: Vector3 = A.back_on(b.pos + Vector3(-6.5, 0, 2.5), 1.0); await until(func() -> bool: A.kit.pos = spot; return b.waves.size() > 0, 6); await until(func() -> bool: A.kit.pos = spot; A.shots.theirs.clear(); return A.kit.pos.distance_to(b.waves[0][0]) - b.waves[0][1] < 1.2, 4); check("  its ring comes for you", b.waves.size() > 0 and A.kit.hearts == 99); go(.03, {"dash_p": 1, "move": (b.pos - A.kit.pos).normalized()}); check("  a dash becomes a leap", A.kit.state == A.kit.LEAP, A.kit.state); go(.6); check("  right over it", A.kit.hearts == 99, A.kit.hearts)
	# the spin
	b = await keeper_(1, "spin"); A.blocks = A.blocks.filter(func(q: Array) -> bool: return is_same(q, b.block)); await at_(b, "spin", 1); var bounces := 0; t0 = 0.0; var was := 1
	while b.act == "spin" and t0 < 12:
		go(H); t0 += H; A.kit.pos = A.back_on(b.pos - b.way * 7 + Vector3(0, 0, 5), 1.0)
		if b.leg == 3 and was != 3: bounces += 1
		was = b.leg
	check("it bounces off the edges", bounces == 2 and A.ground(b.pos) >= 0, bounces); check("  and then it lies on its back, belly up", b.act == "flipped" and b.core.on, b.act); hp = b.hp; b.core.hurt(100, "loaded", A.kit.pos, "kit"); check("  where it hurts most", hp - b.hp > shell * 3.5, [hp - b.hp, shell]); t0 = await at_(b, "walk", 0, 6); check("  and it gets up again", t0 > 2.0 and t0 < 4.5, "%.1f s" % t0)
	b = await keeper_(1, "spin"); b.pos = A.home; A.blocks = [b.block, [A.home + Vector3(6.5, 0, 0), .9]]; await until(func() -> bool: A.kit.pos = A.home + Vector3(9.0, 0, 0); return b.act == "flipped", 5); check("a rock between you, and one spin is enough", b.act == "flipped" and b.open_t > 3.0 and b.left == 2, [b.act, b.left, b.open_t]); check("  and you are not hurt behind it", A.kit.hearts == 99)
	for i in b.need + 1: if b.act != "fallen": b.core.hurt(4, "shot", b.core.pos + Vector3(5, 0, 2), "kit"); b.core.hurt(4, "shot", b.core.pos + Vector3(-5, 0, 2), "echo"); go(.2)
	check("hit from both sides, it stays down longer", b.act == "fallen", [b.act, b.both])
	b = await keeper_(1, "spin"); await at_(b, "spin", 2); t0 = await until(func() -> bool: A.kit.pos = A.back_on(b.pos + b.way * 2.0, .5); return A.kit.hearts < 99, 2); check("being in its way hurts", A.kit.hearts == 98, A.kit.hearts)
	b = await keeper_(1, "shake"); await at_(b, "shake"); await until(func() -> bool: return A.shots.theirs.size() > 5, 4); check("its tree throws petals", A.shots.theirs.size() > 5, A.shots.theirs.size())

func _kasa() -> void:
	print("Kasa"); var b := await keeper_(2, "crescents"); b.cool = 9; go(.3, {"at": b.pos}); var hp: float = b.hp; b.hurt(40, "shot", b.pos + b.facing * 5, "kit"); check("his blade turns away what he can see", b.hp == hp, hp - b.hp); b.hurt(40, "shot", b.pos - b.facing * 5, "echo"); check("  but not what comes from behind", hp - b.hp >= 39, hp - b.hp)
	var back: Vector3 = -b.facing; go(.25); check("  he turns to whoever hit him last", b.facing.dot(back) > .3, b.facing.dot(back))
	# the draw
	b = await keeper_(2, "draw"); stand(0, 5); await at_(b, "draw", 1); var t0 := await until(func() -> bool: return b.leg == 2, 3); check("his cut warns you", t0 > .7, "%.2f s" % t0); check("  stay on the line and it hits", A.kit.hearts == 98, A.kit.hearts); t0 = await at_(b, "kneel", 0, 5); check("  then he kneels, chest open", b.act == "kneel" and b.core.on, b.act); hp = b.hp; b.hurt(40, "shot", b.pos + b.facing * 5, "kit"); check("  and turns nothing away", hp - b.hp >= 39)
	b = await keeper_(2, "draw"); await at_(b, "draw", 1); await until(func() -> bool: return b.st > b.wait_for * .6, 3); A.kit.pos = A.back_on(b.from_ + b.way.cross(Vector3.UP) * 4 + b.way * 3, .8); await until(func() -> bool: return b.leg == 2, 3); check("a step to the side is enough", A.kit.hearts == 99, A.kit.hearts)
	b = await keeper_(2, "draw"); await until(func() -> bool: A.kit.pos = A.back_on(b.pos + b.facing * 2.2, .5); A.kit.vel = Vector3.ZERO; return b.ripe_now(), 6); check("his blade glints before the cut", b.ripe_now() and A.kit.hearts == 99); go(.35, {"blade_p": 1, "at": b.pos}); check("  strike then, and his guard breaks", b.act == "broken" and b.core.on, b.act); check("  and you are not hurt", A.kit.hearts == 99, A.kit.hearts); hp = b.hp; b.core.hurt(100, "loaded", A.kit.pos, "kit"); check("  his chest takes far more", hp - b.hp > 160, hp - b.hp); t0 = await at_(b, "walk", 0, 6); check("  after a while his blade is up again", t0 > 2.5 and t0 < 5.0 and b.guarding(), "%.1f s" % t0)
	b = await keeper_(2, "draw"); await at_(b, "draw", 1); A.kit.pos = A.back_on(b.pos + b.facing * 2.0, .5); go(.2, {"blade_p": 1, "at": b.pos}); check("too early is just a cut", b.act == "draw", b.act)
	# falling cut, crescents, swipe
	b = await keeper_(2, "fall"); await until(func() -> bool: return b.act == "fall" and b.leg == 1, 5); check("he is out of reach up there", b.waiting()); t0 = await until(func() -> bool: return b.act == "kneel", 4); check("the circle warns you", t0 > .9, "%.2f s" % t0); check("  and stay in it and it hits", A.kit.hearts == 98, A.kit.hearts)
	b = await keeper_(2, "crescents"); stand(0, 6); await until(func() -> bool: A.kit.safe = 1; return A.shots.theirs.size() >= 5, 5); var gems_: Array = A.shots.theirs.filter(func(q: Array) -> bool: return q[3] == 1); check("crescents: there are diamonds among them", gems_.size() == 3, gems_.size())
	b = await keeper_(2, "crescents"); b.cool = 9; await until(func() -> bool: A.kit.pos = A.back_on(b.pos + b.facing * 1.8, .5); return b.act == "swipe", 5); check("stay too close and he sweeps round", b.act == "swipe", b.act); t0 = await until(func() -> bool: A.kit.pos = b.pos + b.facing * 1.8; A.kit.vel = Vector3.ZERO; return A.kit.hearts < 99, 2); check("  after a warning", t0 > .4 and A.kit.hearts == 98, "%.2f s" % t0)

func _tatsu() -> void:
	print("Tatsu"); var b := await keeper_(4, "swoop"); check("it flies", b.hung > 1.0 and not b.core.on, b.hung); var hp: float = b.hp; b.limbs[2].hurt(100, "loaded", A.kit.pos, "kit"); check("  its lanterns can be hit", hp - b.hp > 30, hp - b.hp); hp = b.hp; go(1.4, {"at": b.pos, "fire": true}); check("  your shots bend up to it", b.hp < hp, hp - b.hp)
	# swoop
	b = await keeper_(4, "swoop"); await at_(b, "swoop", 1); var t0 := await at_(b, "swoop", 2); check("the stripe warns you", t0 > .7, "%.2f s" % t0); await until(func() -> bool: return A.kit.hearts < 99 or b.act != "swoop", 4); check("  stay on it and it hits", A.kit.hearts == 98, A.kit.hearts)
	b = await keeper_(4, "swoop"); await at_(b, "swoop", 1); var d: Vector3 = (b.end_ - b.from_).normalized(); A.kit.pos = A.back_on(A.kit.pos + d.cross(Vector3.UP) * 3.4, 1.0); await until(func() -> bool: return b.act != "swoop", 5); check("  a few steps aside, and its whole body misses you", A.kit.hearts == 99, A.kit.hearts)
	# the string
	t0 = await until(func() -> bool: return b.act == "held" and b.leg == 1, 5); check("then its string is tight", b.act == "held", b.act); var a: Vector3 = b.foot; var c: Vector3 = b.rig.neck() * Vector3(1, 0, 1); var m := a.lerp(c, .45); var side := (c - a).normalized().cross(Vector3.UP); A.kit.pos = A.back_on(m + side * 2.4, .5); A.kit.charges = 3; go(.3, {"dash_p": 1, "move": (m - A.kit.pos).normalized()}); check("  a dash through it cuts it", b.act == "down", b.act); await until(func() -> bool: return b.core.on, 2); check("  the dragon lies on the ground, open", b.core.on and A.ground(b.pos) >= 0 and b.hung < .1, [b.pos, b.hung]); hp = b.hp; b.core.hurt(100, "loaded", A.kit.pos, "kit"); check("  and there it hurts", hp - b.hp > 160, hp - b.hp); t0 = await at_(b, "walk", 0, 8); check("  then it flies again", t0 > 3.0 and t0 < 6.0 and b.hung > 1.0, "%.1f s" % t0)
	b = await keeper_(4, "storm"); await until(func() -> bool: A.kit.safe = 1; return b.act == "held" and b.leg == 1, 9); a = b.foot; c = b.rig.neck() * Vector3(1, 0, 1); A.kit.pos = A.back_on(a.lerp(c, .4) + (c - a).normalized().cross(Vector3.UP) * 1.5, .4); go(.3, {"blade_p": 1, "at": a.lerp(c, .4)}); check("  the blade cuts it too", b.act == "down", b.act)
	b = await keeper_(4, "storm"); await until(func() -> bool: A.kit.safe = 1; return b.act == "held", 9); t0 = await until(func() -> bool: stand(-8, 6); A.kit.safe = 1; return b.act == "walk", 6); check("  leave it, and the moment passes", b.act == "walk" and t0 > 2.0, "%.1f s" % t0)
	# coil and storm
	b = await keeper_(4, "coil"); stand(0, 3); await at_(b, "coil", 1); t0 = await at_(b, "coil", 2); check("it shows its ring before it is dangerous", t0 > .7 and A.kit.hearts == 99, "%.2f s" % t0); await until(func() -> bool: return b.leg == 4, 5); check("  stay inside and it bites", A.kit.hearts < 99, A.kit.hearts)
	b = await keeper_(4, "coil"); stand(0, 3); await at_(b, "coil", 2); go(.5); A.kit.charges = 3; go(.35, {"dash_p": 1, "move": Vector3(0, 0, 1)}); check("  a dash takes you out, right through it", A.kit.hearts == 99 and A.kit.pos.distance_to(b.mid_) > 4.0, [A.kit.hearts, A.kit.pos.distance_to(b.mid_)])
	b = await keeper_(4, "storm"); await at_(b, "storm"); t0 = await until(func() -> bool: A.kit.safe = 1; return A.shots.theirs.size() > 0, 3); check("the paper storm warms up first", t0 > .6, "%.2f s" % t0); go(1.2); check("  and fills the air", A.shots.theirs.size() > 12, A.shots.theirs.size())
	# half
	b = await keeper_(4, "storm"); b.cool = 1; b.hp = b.full * .45; await at_(b, "burst", 2, 5); go(.2); check("below half its tail breaks off", b.rig.short == 5, b.rig.short); check("  and two kites fly on", A.foes.filter(func(f: Node3D) -> bool: return f.kind == "kite" and not f.gone).size() == 2)

## The music: every piece is there, its layers fit together, and the right one plays.
func _music() -> void:
	print("Music"); fresh(); var M = A.music; var want: Array = M.PLACES.values() + M.FIGHTS.values() + M.AIR.values(); var there := true; var same := true
	for id: String in want + ["won", "lost"]:
		for k in M.layers(id):
			if not ResourceLoader.exists("res://music/%s_%s.ogg" % [id, k]): there = false; continue
			if M.LONG.has(id) and absf(M._stream(id, k).get_length() - M.LONG[id] / 44100.0) > .0006: same = false; print("     ", id, k, " ", M._stream(id, k).get_length(), " ", M.LONG[id] / 44100.0)
	check("every piece is there", there); check("  and its layers have exactly the same length", same); check("every place has wind, water or birds of its own", range(7).all(func(i: int) -> bool: return M.AIR.has(i)))
	var listen := func(sec: float) -> void: for i in roundi(sec * 60): M.tick(1.0 / 60)
	listen.call(.5); check("silence while testing moves", M.cur == "" and M.on.is_empty(), M.cur)
	run_(); A.run_.jump(1); listen = func(sec: float) -> void: for i in roundi(sec * 60): A.music.tick(1.0 / 60)
	M = A.music; listen.call(2.0); var here: String = M.PLACES[A.world.look]; check("a level plays its own music", M.cur == here and M.on[here].vol.a == 1.0 and M.on[here].player.playing, M.cur); check("  a fight brings the drums in", A.run_.phase == "fight" and M.on[here].vol.b == 1.0, M.on[here].vol)
	check("  Echo's voice waits for Echo", M.on[here].vol.e == 0.0); A.kit.charges = 3; go(.05, {"dash_p": 1, "move": Vector3.RIGHT}); listen.call(.15); check("  and is there at once", A.echo.on and M.on[here].vol.e == 1.0, M.on[here].vol)
	await until(func() -> bool: return mow(), 30); listen.call(3.0); check("  after the fight it is calm again", M.on[here].vol.b == 0.0 and M.on[here].vol.a == 1.0, M.on[here].vol)
	A.cards.close(); listen.call(.5); var loud_: float = AudioServer.get_bus_volume_linear(M.bus); A.paused = true; listen.call(.5); check("a pause sounds far away", M.soft.cutoff_hz < 2000 and AudioServer.get_bus_volume_linear(M.bus) < loud_, M.soft.cutoff_hz); A.paused = false; T.v.music = 0.0; listen.call(.5); check("the slider can turn it off", AudioServer.get_bus_volume_linear(M.bus) < .001 and M.soft.cutoff_hz > 19000); T.v.music = .7
	var b := await keeper_(1); M = A.music; listen.call(.2); check("a guard has its own music, at once", M.cur == "guard" and M.on.guard.gain == 1.0, M.cur); check("  calm at first", M.on.guard.vol.b == 0.0); b.angry = true; listen.call(.6); check("  and more of it when it is angry", M.on.guard.vol.b == 1.0); b.hurt(99999, "nova", b.pos, "bowl"); listen.call(.5); check("  it stops when the guard falls", M.cur == "" and M.on.keys() == [M.air], M.on.keys()); await until(func() -> bool: return b.gone, 4); listen.call(1.0); check("  a short song for winning", M.on.keys() == [M.air] and M.get_children().size() >= 2, M.get_children().size()); listen.call(6.0); check("  and the place goes on", M.cur == M.PLACES[A.world.look], M.cur)
	for q: Array in [[3, "tempest"], [5, "vesper"], [6, "aurelion"]]: run_(21, q[0]); A.run_.jump(A.run_.plan.nodes.size() - 1); await until(func() -> bool: A.kit.safe = 1; return is_instance_valid(A.boss), 9); A.music.tick(.1); check("%s has a piece of its own" % q[1], A.music.cur == q[1], A.music.cur)

## What you hear: real sounds, never twice the same, from where they happen, and never too much at once.
func _sound() -> void:
	print("Sound"); fresh(); var X = A.sfx; X.volume = .8; for k: String in X.REAL.duplicate(): if k in X.fetch: X._fetch(k)
	check("every sound has its files", X.REAL.all(func(k: String) -> bool: return X.takes[k].size() > 0)); check("  what is heard all the time has several", ["shot", "shot2", "hit", "cut", "swing", "pop", "step", "boom"].all(func(k: String) -> bool: return X.takes[k].size() >= 4))
	var code := ""; for f in DirAccess.get_files_at("res://"): if f.ends_with(".gd") and f != "tests.gd": code += FileAccess.get_file_as_string("res://" + f)
	var find := RegEx.create_from_string('sfx\\.(?:play\\(|at\\([^"]*?)"([a-z0-9]+)"(?: if [^,]*? else "([a-z0-9]+)")?'); var lost := {}; var n := 0
	for m in find.search_all(code):
		for w in [m.get_string(1), m.get_string(2)]: if w != "": n += 1; if not X.takes.has(w): lost[w] = true
	check("every sound the game asks for exists", n > 200 and lost.is_empty(), "%d asked, missing: %s" % [n, lost.keys()])
	var own: Array = A.music.FIGHTS.keys(); check("every guard and boss has a voice of its own", own.size() == 6 and own.all(func(k: String) -> bool: return X.takes.get(k, []).size() >= 3 and k in X.FIRST and X.DIP.has(k) and FileAccess.get_file_as_string("res://foe_%s.gd" % k).contains('"%s", ' % k)), own)
	var twice := false; for i in 40: var a = X.before.get("hit", -1); X._take("hit"); twice = twice or X.before.hit == a
	check("the same take never comes twice in a row", not twice)
	var tick_ := func(t: float) -> void: for i in roundi(t * 60): X._process(1.0 / 60)
	X.note = true; var f: Node3D = foe("mite", 5.0); tick_.call(1.0); X.said.clear()
	for i in 30: X.hit(f, false, false, "kit"); tick_.call(1.0 / 17)
	check("the first hit of a burst is the loudest", X.said.size() > 15 and X.said[0][2] > X.said[-1][2] * 1.4, [X.said.size(), X.said[0][2], X.said[-1][2]]); check("  and a burst is never quicker than an ear can follow", X.said.size() <= 30 and X.clock > 1.0)
	tick_.call(1.0); X.said.clear(); for i in 5: X.play("hitbig"); tick_.call(.2)
	check("one heavy blow after another gets softer", X.said.size() == 5 and X.said[0][2] > X.said[-1][2] * 1.15, X.said.map(func(q: Array) -> float: return q[2])); tick_.call(2.0); X.said.clear(); X.play("hitbig"); check("  and after a rest it has its full weight again", X.said.size() == 1 and X.said[0][2] > .4, X.said); tick_.call(1.0)
	X.said.clear(); for i in 3: X.hit(f, false, false, "kit")
	check("  three at once are one", X.said.size() <= 1, X.said.size())
	tick_.call(3.0); X.said.clear(); X.at(A.focus, "warn"); X.hit(f, false, false, "kit"); tick_.call(2.0); X.hit(f, false, false, "kit"); check("a warning makes the small sounds step back", X.said[1][2] < X.said[2][2] * .75, [X.said[1][2], X.said[2][2]])
	X.at(A.focus + A.cam.basis.x * 6, "foe"); var right: float = X.around.filter(func(p) -> bool: return X.talk.has(p) and X.talk[p][0] == "foe")[0].global_position.x; tick_.call(.2); X.said.clear(); X.at(A.focus - A.cam.basis.x * 6, "swing3"); var left: float = X.around.filter(func(p) -> bool: return X.talk.has(p) and X.talk[p][0] == "swing3")[0].global_position.x
	check("a sound comes from where it happens", right > left + 200, [left, right])
	tick_.call(2.0); X.said.clear(); X.at(A.focus, "foe", 1.0, 1.0, 0.0); tick_.call(2.0); X.at(A.focus + Vector3(25, 0, 0), "foe", 1.0, 1.0, 0.0); check("  and is softer from far away", X.said[1][2] < X.said[0][2] * .6, [X.said[0][2], X.said[1][2]])
	tick_.call(3.0); X.play("nova"); var deep: float = X.dip; tick_.call(3.0); check("the music makes room for the biggest moments", deep > .4 and X.dip == 0.0, [deep, X.dip])
	for i in 60: X.play("swing", .5, 1.0, .0, .0)
	X.play("hurt"); check("being hurt is heard, however busy it is", X.talk.values().any(func(t: Array) -> bool: return t[0] == "hurt")); X.volume = 0.0; X.said.clear(); X.play("hurt"); check("the slider turns it off", X.said.is_empty())
	fresh(); X = A.sfx; X.volume = .8; X.note = true; for i in 60: go(1.0 / 60, {"move": Vector3.RIGHT if i < 30 else Vector3.LEFT}); X._process(1.0 / 60)
	var steps: int = X.said.filter(func(q: Array) -> bool: return q[0] == "step").size(); check("Kit's feet are heard", steps >= 3 and steps <= 8, steps)
	for q: Array in [[3, "stepstone"], [4, "stepwood"]]:
		A.world.look = q[0]; X.said.clear(); for i in 60: go(1.0 / 60, {"move": Vector3.RIGHT if i < 30 else Vector3.LEFT}); X._process(1.0 / 60)
		check("  on %s too" % ("stone" if q[0] == 3 else "planks"), X.said.any(func(w: Array) -> bool: return w[0] == q[1]) and not X.said.any(func(w: Array) -> bool: return w[0] == "step"))
	A.world.look = 0; X.volume = 0.0

## Kit is fast, so there has to be room.
func _room() -> void:
	print("Room"); run_(); var small := 9e9; var near := 9e9; var tries := 0; var over := 0; var g := RandomNumberGenerator.new(); g.seed = 3
	for i in 24:
		for q: Dictionary in Level.make(500 + i, 1 + i % 6, 0).nodes:
			if q.kind == "start": continue
			var p: PackedVector2Array = q.plan.main; var a := 0.0
			for k in p.size(): a += p[k].cross(p[(k + 1) % p.size()]) * .5
			small = minf(small, absf(a)); A.islands.clear(); A.boxes.clear(); A.blocks.clear(); A.add_island(p); A.kit.caught = 0.0
			for k in 24: near = minf(near, Level.reach(p, TAU * k / 24.0))
			for k in 12:
				var at := Vector2(g.randf_range(-18, 18), g.randf_range(-18, 18))
				if Level.inside(p, at, .4): tries += 1; over += 1 if A.plan_dash(Vector3(at.x, 0, at.y), Vector3.RIGHT.rotated(Vector3.UP, g.randf() * TAU)).missed else 0
	check("every fighting island is roomy", small > 400, small); check("  a dash from the middle never reaches the edge", near > float(T.v.dash_len) + 1.5, near)
	check("a careless dash rarely goes over the edge", over < tries * .09, "%d of %d" % [over, tries])

## The four places a level can be in.
func _fields() -> void:
	print("Places"); run_(); var W = A.world; var all: Array = W.FIELDS; var met: Array = []; A.run_.fixed = -1; A.run_.bag.clear(); A.run_.last_look = -1
	A.run_.on = false; var first: int = A.run_._look(); A.run_.fresh(); check("the levels after the first are the other places", not first in A.run_.bag and A.run_.bag.size() == all.size() - 1, A.run_.bag); var firsts := {}; for i in 60: A.run_.on = false; firsts[A.run_._look()] = true
	A.run_.on = true; check("  and a run can begin in any of them", firsts.size() == all.size(), firsts.keys()); A.run_.bag.clear(); A.run_.last_look = -1
	A.run_.on = false; A.run_.first = W.COURT; A.run_.bag.clear(); var led: Array = [A.run_._look(), A.run_.first, A.run_.bag.has(W.COURT), A.run_.bag.size()]; check("the first run after opening the game begins in the newest place, just once", led == [W.COURT, -1, false, all.size() - 1], led); A.run_.on = true; A.run_.bag.clear(); A.run_.last_look = -1
	for i in 40: var l: int = A.run_._look(); met.append(l); A.run_.last_look = l
	var twice := 0; var whole := true
	for i in 39: twice += 1 if met[i] == met[i + 1] else 0
	for i in range(0, 40, all.size()): whole = whole and all.all(func(l: int) -> bool: return l in met.slice(i, i + all.size()))
	check("you see all %d places before one comes back" % all.size(), whole and all.size() == 4, met.slice(0, 8)); check("  and never the same one twice in a row", twice == 0, twice)
	for l: int in all:
		var P: Dictionary = W.Level.make(77 + l, 2, l); W.begin(P); W.work(99999.0); var floors := 0; var grass := 0; var high := 0.0
		for q: Dictionary in P.nodes:
			var main: PackedVector2Array = q.area.polys[0]
			for n: Node in q.area.node.get_children():
				var m := n as MeshInstance3D; if not m: continue
				var s: Shader = (m.material_override as ShaderMaterial).shader; if s == W.YARD: floors += 1
				if s == W.GROUND: grass += 1
				if m.material_override != W.land[l]: continue
				for v: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:   # just outside the front edge
					if v.y < high or v.z < 3.0: continue
					var f := Vector2(v.x, v.z); var a := f.angle(); if a > .5 and a < 2.6 and f.length() > W.Level.reach(main, a) + .1 and f.length() < W.Level.reach(main, a) + 1.0 and not q.plan.isles.slice(1).any(func(o: Array) -> bool: return f.distance_to(o[0]) < o[1] + 2.0): high = v.y
		check(W.LOOKS[l].name + (": every fight stands on the floor somebody built" if l >= W.COURT else ": every island is a meadow"), floors == (P.nodes.size() if l >= W.COURT else 0) and (grass > 0), [floors, grass]); check("  nothing at the front edge hides anyone", high < 1.0, snappedf(high, .01))
		var was: Node = W.stones.get([l, 0]); W.begin(P); W.work(99999.0); check("  its stepping stones are built once", was != null and W.stones[[l, 0]] == was)
		W.enter(W.places[0]); for i in 200: W.breathe(.016)
		check("  snow or rising light only where it belongs", W.drift_.visible == W.dark(l))
	A.simple = true; for i in 300: W.breathe(.016)
	check("a slow machine leaves the snow out", not W.drift_.visible); A.simple = false; W.thin = false

## The four places are put together anew every time, so what must always hold is checked over many islands.
func _meadow() -> void: _site(0, "hollow", ["stool", "rock0", "rock2"]); _brook()
func _ruins() -> void: _site(1, "gate", ["column"])
func _court() -> void: _site(3, "door", ["block"])
## Whatever covers the hero opens up, and a mark on the floor ends where the floor ends.
func _sight() -> void:
	run_(); print("Seeing the hero"); var W = A.world; var all := []
	while W.jobs.size(): W.jobs.pop_front().call()
	var P0: Dictionary = W.places[0]; W.enter(P0); var out: Vector3 = Vector3(P0.at.x, 0, P0.at.y) + P0.node.get_meta("great_at") * Vector3(1, 0, 1) + Vector3(0, 0, -3)
	A.kit.pos = Vector3(P0.at.x, 0, P0.at.y); W.opened = 0; W._see_through(.1); var shut := func() -> int: return (W.land + W.Works._skins.values() + W.Lay._skins.values()).filter(func(m: ShaderMaterial) -> bool: return m.shader in W.OPEN.values()).size()
	check("in a fight every paint is the quick one", shut.call() == 0, shut.call())
	A.kit.pos = out; W._see_through(.1); for m: ShaderMaterial in W.land + W.Works._skins.values() + W.Lay._skins.values(): if m.shader in W.OPEN: all.append(m.shader.resource_path)
	check("behind something tall, everything that can cover the hero opens up", all.is_empty() and shut.call() > 9, [all, shut.call()])
	A.kit.pos = Vector3(P0.at.x, 0, P0.at.y); for i in 8: W._see_through(.1)
	check("  and closes again on the next island", shut.call() == 0, shut.call())
	open_ground(); W = A.world; A.set_island(0, PackedVector2Array()); for i in range(1, A.islands.size()): A.set_island(i, PackedVector2Array())
	A.fx.isles = []; var off := 0.0
	for q: Array in [[Vector2(40, 3), 2.4, 1.7, .3], [Vector2(-31, 22), 1.4, 2.6, 1.9], [Vector2(8, -50), 3.0, 3.0, .0]]:
		A.set_island(0, W.shape(q[0], q[1], q[2], q[3])); var r: Array = A.slab(Vector3(q[0].x + .3, 0, q[0].y - .2)); if r.is_empty(): off = 99.0; continue
		off = maxf(off, maxf((r[0] as Vector2).distance_to(q[0]), maxf(absf(r[1] - q[1]), maxf(absf(r[2] - q[2]), absf(r[3] - q[3])))))
	check("the game knows the shape of every small stone", off < .01, off)
	var at := Vector3(8, 0, -50); var n: int = A.fx.live.size(); A.fx.scar(at, at + Vector3(4.5, 0, 0), .3); var m: ShaderMaterial = A.fx.live.back()[1] if A.fx.live.size() > n else null
	check("a cut across the edge of a stone ends where the stone ends", m and (m.get_shader_parameter("isle") as Vector4).distance_to(Vector4(8, -50, 3, 3)) < .02, m)
	n = A.fx.live.size(); A.fx.scar(at + Vector3(20, 0, 0), at + Vector3(24, 0, 0), .3); check("  and over thin air it leaves none", A.fx.live.size() == n)

func _wharf() -> void: _site(4, "beacon", ["stock"])
func _site(look: int, last: String, solid: Array) -> void:
	run_(); var W = A.world; print(W.LOOKS[look].name); var Works = W.SITES[look]; var some := {}; var nodes := 0; var tall := 0.0; var high := ""; var across := []; var inside := []; var loose := 0.0; var which := []; var bare := 0; var great := {}; var none := 0; var slow := 0.0
	for sd: int in [41, 42, 46, 50, 77, 90, 123, 7, 1001, 555]:
		var P: Dictionary = W.Level.make(sd, [1, 2, 4][sd % 3], look); W.begin(P)
		while W.jobs.size(): var t0 := Time.get_ticks_usec(); W.jobs.pop_front().call(); slow = maxf(slow, (Time.get_ticks_usec() - t0) * .001)
		for q: Dictionary in P.nodes:
			nodes += 1; var main: PackedVector2Array = q.area.polys[0]; var ways: Array = q.plan.ways; var isles: Array = q.plan.isles.slice(1); var blocks: Array = q.plan.blocks; var seen := {}; var held := {}; var big: String = q.area.node.get_meta("great");
			var heaps: Dictionary = q.area.node.get_meta("heaps")
			for made: String in heaps: for name_: String in heaps[made]:
				if not some.has(name_): some[name_] = _few(Works.part(name_))
				for X: Transform3D in heaps[made][name_]:
					for u: Vector3 in some[name_]:
						var v := X * u; if v.y < .3: continue
						var f := Vector2(v.x, v.z); var a := f.angle(); var far: float = W.Level.reach(main, a)
						if made != "air" and a > .5 and a < 2.6 and f.length() > far + .1 and f.length() < far + 1.2 and not isles.any(func(o: Array) -> bool: return f.distance_to(o[0]) < o[1] + 2.0): if v.y > tall: tall = v.y; high = name_
						if v.y > 4.5: continue
						for w: float in ways: var d := Vector2.from_angle(w); var l := f.dot(d) - float(W.Level.reach(main, w)); if l > -1.0 and l < 12.0 and absf(f.dot(d.orthogonal())) < 1.7: across.append([sd, q.i, name_, made, X.origin.snappedf(.1), snappedf(w, .01)])
						var by := -1; for k in blocks.size(): if f.distance_to(Vector2(blocks[k][0].x, blocks[k][0].z)) < 2.2: by = k
						if by >= 0 and made in ["stone", "wood"]: held[by] = true; if v.y > .5 and solid.any(func(k: String) -> bool: return name_.begins_with(k)) and Vector2(X.origin.x, X.origin.z).distance_to(Vector2(blocks[by][0].x, blocks[by][0].z)) < 1.0 and W.Level.inside(main, f, .8): var l := f.distance_to(Vector2(blocks[by][0].x, blocks[by][0].z)) - float(blocks[by][1]); if l > loose: loose = l; which = [sd, q.i, name_, snappedf(v.y, .1)]
						elif by < 0 and v.y > .9 and v.y < 3.0 and W.Level.inside(main, f, .7): inside.append([sd, q.i, name_])
			bare += blocks.size() - held.size(); great[big] = great.get(big, 0) + 1; none += 1 if big == "" else 0
			if q.kind == "gate": seen[big] = true; if big != last: great["another end"] = great.get("another end", 0) + 1
	check("all %d islands have something great behind the fight" % nodes, none == 0, great); check("  not always the same", great.size() >= Works.GREAT.size() - (1 if look == W.COURT else 0), great); check("  and the same one always stands at the end", not great.has("another end"), great)
	check("nothing in front hides anyone", tall < 1.0, [snappedf(tall, .01), high]); check("nothing stands across a way", across.is_empty(), across.slice(0, 4)); check("no wall stands on the floor, where you would run through it", inside.is_empty(), inside.slice(0, 4))
	check("everything you bump into is there to see", bare == 0, bare); check("  and as wide as it looks", loose < .5, [snappedf(loose, .01), which]); check("no single step of building holds up the game", slow < 45, slow)
	W.enter(W.places[0]); check("it has its own light and sees far", A.cam.far == 260, A.cam.far); A.roost.enter(false); check("  and the old light is back at home", A.cam.far == 180 and A.sun2.light_energy < .001, A.cam.far)
## The stream of Amber Meadow is only looks: it is as shallow as the grass is high, so nothing you walk on may change.
func _brook() -> void:
	var W = A.world; var P: Dictionary = W.Level.make(40, 1, 0); W.begin(P); W.work(99999.0); var wet := 0
	for q: Dictionary in P.nodes: if q.kind == "fight": wet += 1 if W.carpets.any(func(e: Array) -> bool: return e.size() > 3 and e[0].get_ref() and q.area.node.is_ancestor_of(e[0].get_ref())) else 0
	check("every fight in the meadow knows who stands in its stream", wet == P.nodes.filter(func(q: Dictionary) -> bool: return q.kind == "fight").size(), wet)
func _few(mesh: Mesh) -> PackedVector3Array:
	var all: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var few := PackedVector3Array(); var by := maxi(1, all.size() / 260)
	for i in range(0, all.size(), by): few.append(all[i])
	return few

## Nobody falls out of the world any more, whatever they do.
func _nofall() -> void:
	print("No falling"); fresh(); var off := Vector3(1, 0, 1).normalized(); var rim: Vector3 = A.back_on(off * 40, .6); var along := Vector3.ZERO
	A.kit.pos = rim; var in_: Vector3 = A.rim(rim, A.ground(rim)); var side := in_.cross(Vector3.UP); var d := (side - in_ * .7).normalized(); go(.2, {"dash_p": 1, "move": d}); along = A.kit.pos - rim
	check("a dash out over the edge at a slant runs along it", A.ground(A.kit.pos) == 0 and along.length() > 3.5 and along.normalized().dot(side) > .7, [along.length(), along.normalized().dot(side)])
	var s: Array = _path(["still", "crumble", "still"]); A.purse.gems = 10; var a := Vector3(s[0].pos.x, 0, s[0].pos.z); A.kit.pos = a; var to: Vector3 = (s[1].pos - s[0].pos).normalized().rotated(Vector3.UP, deg_to_rad(38)); go(.6, {"dash_p": 1, "move": to}); check("a dash 38 degrees off still lands on the next stone", A.ground(A.kit.pos) == s[1].idx, A.kit.pos)
	var gone := 0; var went := false
	for i in 70:
		go(H * 2); gone += 1 if A.kit.state in [A.kit.FALL, A.kit.DOWN] or A.kit.pos.y < -.01 else 0; went = went or A.ground(s[1].pos) < 0
	check("when a stone gives way you jump off it", went and gone == 0 and A.ground(A.kit.pos) >= 0 and A.ground(A.kit.pos) != s[1].idx, [went, gone, A.ground(A.kit.pos)]); check("  and it costs nothing", A.purse.gems >= 10 and A.kit.hearts == A.hearts_max(), [A.purse.gems, A.kit.hearts])
	# two minutes of the wildest running and dashing there is, on stones, on a level and on the test island
	var falls := 0; var off_ := 0; var leaps := 0; var far := 0.0; var g := RandomNumberGenerator.new(); g.seed = 5; var where := []
	for k in 3:
		if k == 0: _path(["still", "crumble", "move", "crumble", "still", "move"])
		elif k == 1: fresh()
		else: fresh(); A.practice(true); while A.world.jobs.size(): A.world.jobs.pop_front().call(); A.wave_wait = 999.0; A.foes.clear()
		var way := Vector3.RIGHT; var was: Vector3 = A.kit.pos
		for i in 1200:
			if g.randf() < .12: way = Vector3.RIGHT.rotated(Vector3.UP, g.randf() * TAU)
			go(H * 2, {"move": way, "dash_p": 1} if g.randf() < .25 else {"move": way}); far += A.kit.pos.distance_to(was) if A.kit.pos.distance_to(was) < 3 else 0.0; was = A.kit.pos
			falls += 1 if A.kit.state == A.kit.FALL or A.kit.pos.y < -.01 else 0; leaps += 1 if A.kit.state == A.kit.LEAP and A.kit.st < H * 2 else 0
			if A.kit.state == A.kit.FREE and A.ground(A.kit.pos) < 0: off_ += 1; if where.size() < 3: where.append([k, i, A.kit.pos])
	check("a minute of wild dashing on three grounds: never a fall, never off the ground", falls == 0 and off_ == 0, "%d falls, %d off the ground, %d leaps, %d metres %s" % [falls, off_, leaps, far, where])

func _to_isle() -> void: fresh(); A.practice(true); while A.world.jobs.size(): A.world.jobs.pop_front().call(); A.wave_wait = 999.0; A.kit.safe = 0; A.kit.reset(Vector3(A.home.x - 3, 0, A.home.z + 4)); A.kit.safe = 0; A.kit.aim = Vector3.RIGHT
func _quick() -> void:
	print("New movement"); quick_ = 0; fresh(); check("switched off, it moves as it used to", not A.quick()); A.kit.aim = Vector3.RIGHT; go(.2, {"dash_p": 1, "move": Vector3.RIGHT}); go(.3, {"move": Vector3.RIGHT}); check("  no sprint then", A.kit.vel.length() < T.v.run + .1, A.kit.vel.length())
	quick_ = 2; fresh(); check("it is on everywhere", A.quick()); _to_isle(); check("  and on the test island", A.quick()); go(.2, {"dash_p": 1, "move": Vector3.RIGHT}); go(.35, {"move": Vector3(0, 0, 1)}); var fast: float = A.kit.vel.length() / (T.v.run * T.v.iso_up); check("after a dash you keep sprinting", absf(fast - T.v.sprint) < .03, fast)
	go(.3, {"move": Vector3(1, 0, 0), "fire": true, "at": A.kit.pos + Vector3(0, 0, -5)}); check("  a little slower while you shoot", absf(A.kit.vel.length() / T.v.run - T.v.sprint_gun) < .03, A.kit.vel.length() / T.v.run); go(.3, {"move": Vector3(-1, 0, 0)}); check("  and at full speed again after it", absf(A.kit.vel.length() / T.v.run - T.v.sprint) < .03, A.kit.vel.length() / T.v.run)
	go(.15); go(.2, {"move": Vector3(-1, 0, 0)}); check("  let go of the stick and it is over", absf(A.kit.vel.length() - T.v.run) < .1, A.kit.vel.length())
	_to_isle(); go(.2, {"dash_p": 1, "move": Vector3.RIGHT}); go(.3, {"move": Vector3.RIGHT}); go(.05, {"move": Vector3.RIGHT, "blade_p": 1}); go(.8, {"move": Vector3.RIGHT}); check("  a cut ends it too", absf(A.kit.vel.length() - T.v.run) < .1, A.kit.vel.length())
	_to_isle(); go(.15, {"dash_p": 1, "move": Vector3.RIGHT}); go(.15, {"dash_p": 1, "move": Vector3.LEFT}); check("two dashes are gone", A.kit.charges < .3, A.kit.charges); go(.36); check("  and the first is back a third of a second later", A.kit.charges >= 1, A.kit.charges)
	# a dodge out of anything
	for kind: String in ["mite", "shell", "pop", "mole", "hound"]:
		var got := 0; var hearts := 0; var tries := 0; var hits := 0
		for i in 6:
			_to_isle(); A.kit.safe = 0; A.slipped = -9.0; tries += 1; var f := foe(kind, A.kit.pos.x + 2.2, A.kit.pos.z, false); f.live = true; f.wait = 0; var t := 0.0; hearts = A.kit.hearts; var done := false
			while t < 7.0 and A.crit_t <= 0:
				# the moment before the blow lands: dash away
				var due: bool = {"mite": f.state == f.STRIKE, "hound": f.state == f.STRIKE and f.st > .10}.get(kind, f.state == f.WARN and f.wait_for - f.st < .05 or f.state == f.STRIKE); var gap: float = Vector2(f.pos.x - A.kit.pos.x, f.pos.z - A.kit.pos.z).length()
				if f.gone: break
				if due and gap < (5.0 if kind != "mite" else 1.9) and A.kit.state == A.kit.FREE and A.kit.charges >= 1 and not done: go(H, {"dash_p": 1, "move": (A.kit.pos - f.pos).normalized() if gap > .1 else Vector3.LEFT}); done = kind != "mite"
				else: go(H)
				t += H
				if done and f.state != f.WARN and f.state != f.STRIKE: done = false
			got += 1 if A.crit_t > 0 else 0
		check("  a late dash out of a %s's attack is a dodge" % kind, got >= 4, "%d of %d" % [got, tries])
	_to_isle(); A.kit.safe = 0; check("standing still is not", not A.kit.struck(A.kit.pos + Vector3(.2, 0, 0), 1.0, .7, A.kit.pos) == false and A.crit_t <= 0, A.crit_t)
	_to_isle(); go(.05, {"dash_p": 1, "move": Vector3.RIGHT}); A.kit.lined(A.kit.left - Vector3(0, 0, 2), A.kit.left + Vector3(0, 0, 2), .4, 1.2, A.kit.left); check("  a beam where you just stood counts", A.crit_t > 1.9 and A.slip_t > 0, A.crit_t)
	go(1.0); check("  for two seconds", A.crit_t > .5); var f := foe("shell", A.kit.pos.x + 4); f.armour = false; var hp: float = f.hp; f.hurt(10, "shot", A.kit.pos, "kit"); var with_: float = hp - f.hp; go(1.3); hp = f.hp; f.hurt(10, "shot", A.kit.pos, "kit"); check("  everything hits harder, then no more", absf(with_ / (hp - f.hp) - T.v.crit) < .02, with_ / (hp - f.hp))
	fresh(); go(.05, {"dash_p": 1, "move": Vector3.RIGHT}); A.kit.struck(A.kit.left, 1.0, .7, A.kit.left); check("in the rest of the game too", A.crit_t > 1.9, A.crit_t)
	# the lens
	var tall := func() -> float: return A.cam.unproject_position(A.kit.pos).distance_to(A.cam.unproject_position(A.kit.pos + Vector3(0, 1.6, 0)))
	_to_isle(); T.v.quick = 0; A._camera(0, true); var flat: float = tall.call(); var fov: float = A.cam.fov; T.v.quick = 1; A._camera(0, true); var deep: float = tall.call(); check("a wider lens, and Kit is as big as before", fov == 15 and A.cam.fov == T.v.lens and absf(deep / flat - 1) < .12, [fov, A.cam.fov, deep / flat])
	var q: MeshInstance3D = A.sky; var z: float = -q.position.z; var need := tan(deg_to_rad(A.cam.fov * .5)) * z * 2.0; check("  the sky still fills the picture", (q.mesh as QuadMesh).size.y * q.scale.y > need and (q.mesh as QuadMesh).size.x * q.scale.x > need * 16.0 / 9.0, [(q.mesh as QuadMesh).size.y * q.scale.y, need])
	T.v.quick = 2; A.practice(false); A._camera(0, true); check("  and it is the same lens everywhere", A.cam.fov == T.v.lens and A.quick(), A.cam.fov)
	_keeping_up()

## A faster hero, and enemies that keep up with it.
func _keeping_up() -> void:
	print("Keeping up"); fresh(); var f := foe("mite", 12.0, 0, false); f.wait = 99; A.kit.reset(Vector3.ZERO); A.kit.safe = 99
	var p: Vector3 = f.pos; go(.4); var far_: float = p.distance_to(f.pos); fresh(); f = foe("mite", 4.6, 0, false); f.wait = 99; check("left behind, they run after you", far_ > .8 and f._hurry() == 1.0, far_); f.pos = Vector3(12, 0, 0); check("  faster the further away you are", absf(f._hurry() - T.v.chase) < .01, f._hurry())
	T.v.quick = 0; check("  not with the old movement", f._hurry() == 1.0); T.v.quick = 2
	fresh(); A.kit.safe = 0; f = foe("mite", 5.2, 0, false); f.live = true; f.wait = 0; var t := until(func() -> bool: return f.leaping, 2.0); check("a Mite a few steps away leaps", f.leaping and f.state == f.WARN and f.warned.size() > 0, t)
	t = until(func() -> bool: return f.state == f.STRIKE, 2.0); check("  after a warning you can see", t > .4, t); var h: int = A.kit.hearts; until(func() -> bool: return not f.leaping, 1.0); check("  stand still and it gets you", A.kit.hearts < h or A.kit.safe > 0, [h, A.kit.hearts])
	fresh(); A.kit.safe = 0; f = foe("mite", 5.2, 0, false); f.live = true; f.wait = 0; until(func() -> bool: return f.leaping, 2.0); until(func() -> bool: return f.state == f.STRIKE, 2.0, {"move": Vector3.BACK}); until(func() -> bool: return not f.leaping, 1.0, {"move": Vector3.FORWARD}); check("  turn round, and it lands beside you", A.kit.safe <= 0, A.kit.pos.distance_to(f.pos))
	fresh(); f = foe("beetle", 6.0, 0, false); A.kit.vel = Vector3(0, 0, 9); var a: Vector3 = f.ahead(.5); check("they aim ahead of you", absf(a.z - A.kit.pos.z - 4.5 * T.v.lead) < .05, a.z); A.kit.vel = Vector3.ZERO; check("  and straight at you if you stand still", f.ahead(.5).distance_to(A.kit.pos) < .01)
	f = foe("mite", 3.0, 0, false); f.leaping = true; f.state = f.WARN; f.stun(.3); check("a blow stops the leap", not f.leaping)

## The hero: a model with bones, moved by the same joints as ever.
func _hero() -> void:
	print("The hero"); fresh(); var Hero: GDScript = load("res://hero.gd"); var h: Node3D = Hero.new(); A.add_child(h); h.build("kit"); var worst := 0.0
	for i in h._at.size(): worst = maxf(worst, (h._in_body(h._at[i]) * h._fit[i]).origin.distance_to(h.bones.get_bone_global_rest(h._bone_of[i]).origin))
	check("every bone has a joint", h._at.size() == h.bones.get_bone_count() and h._bone_of.min() >= 0, h.bones.get_bone_count()); check("  and nothing is bent when he stands as he was made", worst < .001, worst)
	h.firing = true; for i in 40: h.animate(1.0 / 60, Vector3.ZERO)
	worst = 0.0; for i in 2: worst = maxf(worst, h.hands[i].position.distance_to(h.guns[i].position))
	check("his hands are where the guns are", worst < .03, worst); check("  thumb up, knuckles forward", (h.hands[0].basis * h._bind[1].transposed() * Vector3.FORWARD).dot(h.guns[0].basis.y) > .95)
	worst = 0.0; var well := true
	for m: String in ["run", "dash", "leap", "zip", "fall", "slam", "land", "air", "nova", "hurl", "draw"]:
		for vel: Vector3 in [Vector3.ZERO, Vector3(0, 0, -10), Vector3(9, 0, 3), Vector3(0, 0, 9)]:
			h.mood = m; h.mood_k = .5; for i in 14: h.animate(1.0 / 60, vel)
			for i in h._at.size(): var t: Transform3D = h.bones.get_bone_pose(i); well = well and t.is_finite() and absf(t.basis.determinant() - 1.0) < .35; worst = maxf(worst, (h._in_body(h._at[i]).origin - h.hip.position).length())
	check("no pose pulls him apart", well and worst < 1.7, worst)
	# the run: a foot on the floor stays there, and comes forward through the air
	h.mood = "run"; h.firing = true; var drift := 0.0; var steps := 0; var dragged := 0; var turned := []
	for vel: Vector3 in [Vector3(0, 0, -3), Vector3(0, 0, -8), Vector3(0, 0, -12.8), Vector3(8, 0, 0), Vector3(-6, 0, -6), Vector3(0, 0, 7)]:
		for i in 60: h.animate(1.0 / 240, vel)
		var ball := func(k: int) -> Vector3: return h.limbs[6 + k * 3].transform * Vector3(0, -.15, -.17)
		var at: Array = [ball.call(0), ball.call(1)]; var off: Array = [Vector3.INF, Vector3.INF]   # how far this foot has moved over the floor since it came down
		for i in 240:
			h.animate(1.0 / 240, vel)
			for k in 2:
				var p: Vector3 = ball.call(k); var go: Vector3 = (p - at[k]) * 240.0; at[k] = p
				if p.y > .012:
					if off[k] != Vector3.INF and off[k].length() > 0: drift = maxf(drift, off[k].length()); steps += 1
					off[k] = Vector3.ZERO
				elif off[k] != Vector3.INF:
					off[k] += ((go + vel) / 240.0).slide(Vector3.UP); dragged += int(go.dot(vel.normalized()) > 1.0)
		turned.append((-h.limbs[6].basis.z).slide(Vector3.UP).normalized())
	check("a foot on the floor stays where it is while he runs over it", steps > 20 and drift < .08, [steps, drift]); check("  and is never pushed forward along the floor", dragged == 0, dragged)
	check("his feet point where he runs, though he aims ahead", turned[3].x > .85 and turned[4].x < -.45 and turned[1].z < -.9, turned[3]); check("  and backing off he still faces you", turned[5].z < -.7, turned[5]); check("  while his chest keeps aiming", (h.hip.transform * h.chest.transform).basis.z.z > .9)
	h.mood = "run"; h.firing = false; for i in 60: h.animate(1.0 / 60, Vector3.ZERO)
	var calm: float = maxf(h._loose[0][0].length(), h._loose[1][0].length()); for i in 4: h.position.x += .4; h.animate(1.0 / 60, Vector3(24, 0, 0))
	var late: Vector3 = h._loose[0][0]; check("his trousers stay behind when he dashes off", late.x < -.03 and calm < .01, [calm, late.x]); for i in 70: h.animate(1.0 / 60, Vector3.ZERO)
	check("  and hang still again after", h._loose[0][0].length() < .01, h._loose[0][0].length())
	A.fx.ghost(h); var g: Array = A.fx.ghosts.filter(func(q: Array) -> bool: return q.size() > 4 and q[4].visible)[0]; var was: Transform3D = g[4].get_bone_global_pose(h._bone_of[2]); h.mood = "land"; for i in 30: h.animate(1.0 / 60, Vector3.ZERO)
	check("an afterimage keeps the pose it was left in", g[4].get_bone_global_pose(h._bone_of[2]).is_equal_approx(was) and not h.bones.get_bone_global_pose(h._bone_of[2]).is_equal_approx(was)); A.fx.step(9.0, Vector3.ZERO); check("  and is gone soon after", not g[4].visible)
	var still: Array = h.frozen(); var lo := 9.0; var hi := -9.0; for p: Vector3 in still[0]: lo = minf(lo, p.y); hi = maxf(hi, p.y)
	check("a still copy of him crouches as he does", still[0].size() == still[1].size() and lo > -.12 and hi > 1.0 and hi < 1.75, [lo, hi])
	h.flash(1.0, Color.WHITE); h.animate(1.0 / 60, Vector3.ZERO); check("a hit flashes him, clothes and all", h.mats["clothes"].get_shader_parameter("flash") > .5)
	check("Echo wears the same clothes in the dark", A.echo.rig.skin.mesh == h.skin.mesh and A.echo.rig.mats["clothes"].get_shader_parameter("dusk") == 1.0 and h.mats["clothes"].get_shader_parameter("dusk") == 0.0); h.free()

func _isle() -> void:
	print("The test island"); fresh(); var W = A.world; var I = W.Isle
	for k: String in ["guardian", "plinth", "bust", "gate", "stairs", "landing", "left_wall", "right_wall", "island", "column0", "column1", "column2", "drums", "far_gate", "spire0", "spire1", "trunk0", "trunk1", "ivy", "wedge0", "wedge1"]: if I.part(k) == null: check("the piece " + k + " is there", false)
	var tris := 0; for m: Mesh in I._parts.values(): tris += m.surface_get_array_index_len(0) / 3
	check("every sculpted piece is there, and not too heavy", I._parts.size() >= 29 and tris < 260000, "%d pieces, %d triangles" % [I._parts.size(), tris])
	A.practice(true); while W.jobs.size(): W.jobs.pop_front().call()
	check("you can go there from practice", W.look == W.RELIC and A.mode == "practice"); check("  and stand on it", A.ground(A.kit.pos) == 0 and A.push_out(A.kit.pos, .4).is_equal_approx(A.kit.pos))
	var poly: PackedVector2Array = A.islands[0]; var least := 99.0; for i in 48: least = minf(least, W.Level.reach(poly, TAU * i / 48.0))
	check("  a dash from the middle never reaches the edge", least > T.v.dash_len + 2.0, "%.1f metres" % least)
	var bad := 0; for b: Array in A.blocks: if not Geometry2D.is_point_in_polygon(Vector2(b[0].x, b[0].z), poly): bad += 1
	check("  what stands in the way stands on the island", bad == 0 and A.blocks.size() == 5)
	A.wave_wait = 0; go(.1); check("enemies come in groups", A.foes.size() == A.ISLE_WAVES[0].size() and A.foes.all(func(f: Node3D) -> bool: return f.live and A.ground(f.pos) >= 0))
	go(2.0); for f in A.foes.duplicate(): f.idle = true; f.armour = false; f.hurt(9999, "gun", f.pos + Vector3(0, 0, 1), "spark")
	go(1.0); check("  they do not come back one by one", A.comebacks.is_empty() and A.foes.is_empty(), A.foes.map(func(f: Node3D) -> String: return "%s %d" % [f.kind, f.hp])); go(2.6); check("  the next group does", A.foes.size() == A.ISLE_WAVES[1].size() and A.wave == 2)
	A.next_foe(); check("  no boss drops in here", not is_instance_valid(A.boss)); A.try_rides(); check("  and no rides leave", A.rides.on.is_empty())
	A.practice(); A._camera(0, true); check("the light of the next place is there afterwards", W.look == 0 and A.sun2.light_energy > .01 and A.cam.far == 260.0 and A.sun.rotation_degrees.is_equal_approx(W.sun_of(0)))
	A.practice(true); check("it is only built once", W.jobs.is_empty() and W.look == W.RELIC); A.to_isle(); check("the same key brings you home", A.flight.busy()); go(4.0); check("  and you are", A.mode == "home" and W.look == 2)

func _slow() -> void:
	print("Slow machines"); run_(); var vp: Viewport = A.get_viewport(); var pace := func(fps: float, secs: float) -> void: for i in int(fps * secs): A._ease(1.0 / fps)
	A.simple = false; A._slow = 0; A._lag = .016; vp.scaling_3d_scale = 1; T.v.fancy = 2; pace.call(60, 20); check("a quick machine keeps every detail", not A.simple and vp.scaling_3d_scale == 1); pace.call(20, .6); pace.call(60, 6); check("  one bad moment changes nothing", not A.simple)
	pace.call(30, 5); check("a slow one drops the extras first", A.simple and vp.scaling_3d_scale == 1); pace.call(60, 20); check("  and if that was enough, it stays sharp", vp.scaling_3d_scale == 1); A.world.breathe(.016); check("  with thinner grass and plain rock", A.world.thin and A.world.land[0].get_shader_parameter("paint") == 0.0)
	pace.call(30, 8); check("still slow, it draws the 3D a little coarser", vp.scaling_3d_scale == .75); vp.scaling_3d_scale = 1; T.v.fancy = 1; pace.call(30, 12); check("  but not if you forced the effects on", vp.scaling_3d_scale == 1); T.v = T.fresh(); A.simple = false; A._slow = 0; A._lag = .016

func _flask() -> void:
	print("Flask"); run_(); A.run_.jump(1); A.foes.clear(); A.kit.hearts = 1; go(.02, {"flask_p": 1}); check("drinking takes a moment", A.kit.hearts == 1 and A.kit.drink > 0); go(.5); check("  and gives two hearts", A.kit.hearts == 3 and A.kit.flasks == 0, [A.kit.hearts, A.kit.flasks]); A.kit.hearts = 1; go(.6, {"flask_p": 1}); check("  once", A.kit.hearts == 1)
	A.kit.flasks = 1; go(.1, {"flask_p": 1}); go(.3, {"dash_p": 1, "move": Vector3.RIGHT}); go(.5); check("a dash breaks it off and keeps it full", A.kit.hearts == 1 and A.kit.flasks == 1, [A.kit.hearts, A.kit.flasks]); A.kit.safe = 0; go(.1, {"flask_p": 1}); A.kit.hearts = 2; A.kit.safe = 0; A.kit.hurt(A.kit.pos + Vector3.RIGHT); go(.6); check("so does a hit", A.kit.hearts == 1 and A.kit.flasks == 1, [A.kit.hearts, A.kit.flasks])
	A.kit.hearts = A.hearts_max(); go(.6, {"flask_p": 1}); check("full hearts do not waste it", A.kit.flasks == 1)
	A.kit.hearts = 3; A.hud.toggle_panel(); T.v.hearts = 7.0; A.hud.toggle_panel(); check("moving the hearts slider counts at once", A.hearts_max() == 7 and A.kit.hearts == 5, A.kit.hearts); A.hud.toggle_panel(); T.v.hearts = 2.0; A.hud.toggle_panel(); check("  and down again never kills you", A.hearts_max() == 2 and A.kit.hearts == 1, A.kit.hearts); T.v = T.fresh()
	for h: float in [1.0, 5.0, 10.0]: for more in [0, 5]: T.v.hearts = h; A.purse.bought = {"heart": more}; check("  %d hearts leave room for three guards" % A.hearts_max(), (1600 - 2 * maxf(310, A.hud._corner() + 12)) / 3 - 24 > 130, A.hud._corner())
	T.v = T.fresh(); T.save()

func _flights() -> void:
	print("Flights"); fresh(); A.roost.enter(false); A.roost.landed(); go(.5); A.kit.pos = Vector3(6, 0, 0); go(.4); go(.5, {"move": Vector3.LEFT}); A.kit.pos = Vector3.ZERO; go(.3, {"move": Vector3.RIGHT}); check("running across the compass does not set it off", not A.flight.busy()); A.kit.pos = Vector3.ZERO; var up := 0.0; var t := 0.0; await until(func() -> bool: return A.flight.busy(), 3)
	while A.flight.busy() and t < 9: go(.05); t += .05; up = maxf(up, A.kit.pos.y)
	check("up through the clouds and down on a new island", up > 60 and A.mode == "fight" and A.kit.pos.y == 0 and A.ground(A.kit.pos) >= 0 and A.kit.state == A.kit.FREE, "%.0f m, %.1f s" % [up, t]); check("  home is gone", not A.roost.visible and not A.world.hub.node.visible); check("  the cards wait until you have landed", not A.cards.open); go(1.2); check("  a moment", A.cards.open)
	var looks: Array = []
	for i in 4: A.run_.prepare(); looks.append(A.run_.next.look); A.run_.last_look = A.run_.next.look
	check("never the same colours twice in a row", looks[0] != looks[1] and looks[1] != looks[2] and looks[2] != looks[3], looks)

## The bot plays from home for a hundred seconds: shops, flies, fights, crosses, comes home. It may lose, but never get stuck.
func _journey(s: int) -> void:
	print("Journey ", s); fresh(); seed(s); var bot := preload("res://bot.gd").new(); bot.A = A; bot.pick = 0 if s % 2 else -1; A.purse.light = 20; A.roost.enter(false); A.roost.landed(); var was := ""; var still := 0.0; var longest := 0.0; var where := ""; var fell := 0; var most := 0; var homes := 0
	for i in 6000:
		if i % 6 == 0: await get_tree().process_frame
		var w: Dictionary = bot.think(1.0 / 60); go(1.0 / 60, w); var r = A.run_; var now := "%s %d %d %s %d %d %d %d" % [A.mode, r.n, r.at, r.phase, A.wave, A.foes.size(), int(A.boss.hp / 60) if is_instance_valid(A.boss) else 0, A.path.stone_at(A.ground(A.kit.pos)).get("n", -1)]; still = 0.0 if now != was else still + 1.0 / 60; if now != was and A.mode == "home" and not was.begins_with("home"): homes += 1
		was = now; if still > longest: longest = still; where = now
		if A.kit.state == A.kit.FALL and A.kit.st < .02: fell += 1
		most = maxi(most, r.n * 10 + r.at if A.mode == "fight" else 0)
	check("journey %d never gets stuck" % s, longest < 16.0, "longest %.1f s at %s" % [longest, where]); check("  and gets somewhere", most >= 13, "furthest level %d island %d, %d times home, %d falls" % [most / 10, most % 10, homes, fell])

## The five you meet later. Each has one thing it asks of you.
func _pop() -> void:
	print("Pop Spore"); var h := 5; var t := 0.0; fresh(); var f := foe("pop", 1.8); var a := foe("mite", 5.2); var b := foe("mite", 5.6, .8); go(.02, {"at": f.pos, "blade_p": 1}); go(.12, {"at": f.pos}); check("a cut lights it instead of killing it", not f.gone and f.lit > 0, f.hp); go(.7); check("  it flies into its friends and takes them with it", f.gone and a.gone and b.gone, [f.gone, a.gone, b.gone]); check("  and not you", A.kit.hearts == A.hearts_max())
	fresh(); f = foe("pop", 2.6, 0, false); f.wait = 0; A.mode = "fight"; A.wave = 1; h = A.kit.hearts; await until(func() -> bool: return f.state == f.WARN, 3); t = await until(func() -> bool: return f.gone, 3); check("left alone it bursts, with a warning first", f.gone and t > .6 and A.kit.hearts == h - 1, [t, A.kit.hearts])
	fresh(); f = foe("pop", 2.6, 0, false); f.wait = 0; A.mode = "fight"; A.wave = 1; await until(func() -> bool: return f.state == f.WARN, 3); go(.7, {"move": Vector3.LEFT}); go(.4); check("  and you can walk out of it", f.gone and A.kit.hearts == h, A.kit.hearts)
	fresh(); f = foe("pop", 6); a = foe("pop", 7.9); b = foe("pop", 9.8); go(1.6, {"fire": true, "at": f.pos}); check("shots set one off, and that sets off the next", f.gone and a.gone and b.gone, [f.gone, a.gone, b.gone])
	fresh(); f = foe("pop", 3.0); A.echo.on = true; f.die(Vector3.LEFT, "twincut", "echo"); check("Echo never sends one your way", f.vel.x >= 0, f.vel)

func _mole() -> void:
	print("Burrower"); var t := 0.0; fresh(); var h: int = A.kit.hearts; var f := foe("mole", 6, 0, false); f.wait = 0; go(.05); check("it goes under", f.under and f.waiting()); check("  where nothing can touch it", not f.hurt(50, "cut", Vector3.ZERO, "kit") and A.closest(f.pos, 9) == null); A.mode = "fight"; A.wave = 1; await until(func() -> bool: return f.state == f.WARN, 5); var at: Vector3 = f.pos; t = await until(func() -> bool: return not f.under, 3); go(.1); check("it comes up under you, after a warning", t > .55 and at.distance_to(A.kit.pos) < 2.1 and A.kit.hearts == h - 1, [t, at, A.kit.hearts]); go(.5); var n: int = f.hp; f.hurt(20, "cut", Vector3.ZERO, "kit"); check("  and then it is yours for a while", f.hp < n and f.wait > 1.0, f.wait)
	fresh(); f = foe("mole", 6, 0, false); f.wait = 0; A.mode = "fight"; A.wave = 1; await until(func() -> bool: return f.state == f.WARN, 5); await until(func() -> bool: return not f.under, 3, {"move": Vector3.LEFT}); go(.1); check("  walking on is enough to be safe", A.kit.hearts == h, A.kit.hearts)
	fresh(); f = foe("mole", 2.0, 0, false); f.wait = 0; go(.1); A.shock(Vector3(1, 0, 0), 3.0, 40, "slam", 6.0, false); check("a slam digs it out, dazed", not f.under and f.dazed > 0 and f.hp < f.full, [f.under, f.dazed]); go(2.6); check("  and later it goes down again", f.pos.y == 0 and not f.gone); await until(func() -> bool: return f.under, 5); check("  ", f.under)
	fresh(); f = foe("mole", 7, 0, false); f.wait = 0; go(.1); f.waiting_no_more(); f.hurt(9999, "nova", f.pos, "bowl"); go(.1); check("it cannot hide from the end of a fight", f.gone)

func _reed() -> void:
	print("Reed Sniper"); var t := 0.0; fresh(); var h: int = A.kit.hearts; var f := foe("reed", 7, 0, false); f.wait = 0; A.mode = "fight"; A.wave = 1; await until(func() -> bool: return f.state == f.WARN, 3); t = await until(func() -> bool: return A.shots.theirs.size() > 0, 3); check("a long line before one fast bolt", t > .8 and A.shots.theirs.size() == 1 and A.shots.theirs[0][1].length() > 20, [t, A.shots.theirs.size()]); await until(func() -> bool: return A.shots.theirs.is_empty() or A.shots.theirs[0][0].distance_to(A.kit.pos) < 3.4, 2); go(.6, {"at": f.pos, "blade_p": 1}); check("  a cut sends it back to the one who fired it", f.gone and A.kit.hearts == h, [f.hp, A.kit.hearts])
	fresh(); f = foe("reed", 7, 0, false); f.wait = 0; A.mode = "fight"; A.wave = 1; await until(func() -> bool: return A.shots.theirs.size() > 0, 5, {"move": Vector3(0, 0, .4)}); var fired: bool = A.shots.theirs.size() > 0; go(1.0, {"move": Vector3(0, 0, 1)}); check("  keep walking and it misses", fired and A.kit.hearts == h, [fired, A.kit.hearts])
	fresh(); f = foe("reed", 7, 0, false); f.wait = 0; await until(func() -> bool: return f.state == f.WARN, 3); var aimed: bool = f.state == f.WARN; f.stun(.1); go(.5); check("  a blow makes it lose its aim", aimed and f.state != f.WARN and A.shots.theirs.is_empty(), f.state)
	fresh(); f = foe("reed", 3.0, 0, false); f.wait = 9; go(.6); check("  it hops away when you come close", f.pos.x > 4.5 and A.ground(f.pos) >= 0, f.pos.x)
	fresh(); f = A.spawn("kasa", Vector3(4, 0, 0), false, false, 1.0); await at_(f, "walk"); f.cool = 9; f.pos = Vector3(4, 0, 0); f.hp = 10; for i in 5: A.shots.foe_fire(Vector3(-6, 0, i), Vector3.LEFT, true)
	A.shots._send_back(A.shots.theirs[4], Vector3.ZERO); go(1.0); check("a bolt sent back can finish a guard, and all bullets go", f.act == "dying" and A.shots.theirs.is_empty(), [f.hp, A.shots.theirs.size()])

func _bell() -> void:
	print("Bell Monk"); fresh(); var f := foe("bell", 7, 0, false); var a := foe("beetle", 2.0); var n := 0; f.cool = 0; f.wait = 99; await until(func() -> bool: return a.warded(), 3); n = a.hp; go(.5, {"fire": true, "at": a.pos}); go(.3, {"blade_p": 1, "at": a.pos}); check("its thread guards a friend from shots and cuts", a.warded() and a.hp == n, a.hp); A.kit.reset((a.pos + f.pos) * .5 + Vector3(0, 0, 1.6)); go(.3, {"dash_p": 1, "move": Vector3(0, 0, -1)}); check("  a dash through the thread cuts it", not a.warded() and f.dazed > 0, f.dazed); go(.1); a.hurt(20, "cut", Vector3.ZERO, "kit"); check("  and the friend can be hurt again", a.hp < n)
	fresh(); f = foe("bell", 7, 0, false); a = foe("beetle", 2.0); f.cool = 0; f.wait = 99; await until(func() -> bool: return a.warded(), 3); a.hurt(5, "shot", a.pos + Vector3.LEFT, "kit"); a.hurt(5, "shot", a.pos + Vector3.RIGHT, "echo"); check("  a Crossfire breaks it", not a.warded())
	fresh(); f = foe("bell", 7, 0, false); a = foe("beetle", 2.0); f.cool = 0; f.wait = 99; await until(func() -> bool: return a.warded(), 3); f.hurt(9999, "cut", Vector3.ZERO, "kit"); go(.05); check("  and so does beating the monk", f.gone and not a.warded())
	fresh(); f = foe("bell", 6, 0, false); f.wait = 0; await until(func() -> bool: return A.shots.theirs.size() > 0, 4); check("  alone it rings, and sends a ring of bullets", A.shots.theirs.size() == 10, A.shots.theirs.size())

func _kite() -> void:
	print("Paper Kite"); var t := 0.0; var n := 0; var at := Vector3.ZERO; fresh(); var a: Node3D; var h: int = A.kit.hearts; var f := foe("kite", 6, 0, false); f.wait = 9; go(1.0); check("it flies", f.pos.y > 1.2 and f.aloft, f.pos.y); f.pos = Vector3(0, 1.7, -60); go(.2); check("  over the edge too", f.state != f.FALLING and not f.gone); f.pos = Vector3(5, 1.7, 0); f.hurt(f.full * .45, "shot", Vector3.ZERO, "kit"); go(.5); check("  shots bring it down", not f.aloft and f.pos.y < .1 and f.dazed > 0, [f.pos.y, f.dazed]); await until(func() -> bool: return f.aloft, 4); check("  after a while it takes off again", f.aloft)
	fresh(); f = foe("kite", 5.5, 0, false); f.wait = 0; A.mode = "fight"; A.wave = 1; await until(func() -> bool: return f.state == f.WARN, 4); at = f.pos; t = await until(func() -> bool: return f.state == f.STRIKE, 3); await until(func() -> bool: return f.state == f.REST, 3); check("it swoops along a marked lane", t > .6 and absf(Vector2(at.x - f.pos.x, at.z - f.pos.z).length() - 12.4) < 1.0 and A.kit.hearts == h - 1, [t, Vector2(at.x - f.pos.x, at.z - f.pos.z).length(), A.kit.hearts]); go(.6); check("  and hangs low afterwards", f.pos.y < 1.0, f.pos.y)
	fresh(); f = foe("kite", 5.5, 0, false); f.wait = 0; await until(func() -> bool: return f.state == f.STRIKE, 5); go(.05); at = f.pos; f.stun(.1); go(.4); check("  a blow stops the swoop", f.state != f.STRIKE and f.pos.distance_to(at) < 3.0, f.pos.distance_to(at))
	fresh(); f = foe("kite", 4.5); a = foe("beetle", 8.0); go(.6); n = a.hp; go(.6, {"dash_p": 1, "blade_p": 1, "move": Vector3.RIGHT, "at": f.pos}); check("dash and blade smash it into its friends", (f.gone or f.hp < f.full) and a.hp < n, [f.hp, a.hp])
	fresh(); f = foe("kite", 5); f.pos = Vector3(0, 1.7, -40); f.daze(2); go(1.5); check("  over the edge, down is down", f.gone)

## No rocks in the way, and you can be hurt.
func open_ground() -> void: fresh(); A.blocks = []; A.mode = "fight"; A.wave = 1

func _jelly() -> void:
	print("Lantern Jelly"); open_ground(); var f := foe("jelly", 7, 0, false); f.wait = 0; var h := 0; var t := await until(func() -> bool: return A.shots.theirs.size() > 0, 5); check("it warns you before it sends its chains", f.wait_for >= .63, f.wait_for); A.kit.safe = 99; go(.76); var all: Array = A.shots.theirs; var heads: Array = all.filter(func(e: Array) -> bool: return e[3] == 1)
	check("  two chains, each led by one diamond", all.size() == 16 and heads.size() == 2, [all.size(), heads.size(), t]); var side: Array = heads.map(func(e: Array) -> float: return signf(e[0].z)); check("  one comes round from each side", side.size() == 2 and side[0] * side[1] < 0, side)
	A.kit.safe = 99; var near_ := [99.0, 99.0]; for i in 150: go(H); for j in 2: near_[j] = minf(near_[j], Vector2(heads[j][0].x, heads[j][0].z).length()); if near_.max() < .7: break
	check("  and both bend in to where you stood", near_.max() < .7, near_)
	open_ground(); f = foe("jelly", 7, 0, false); f.wait = 0; A.kit.safe = 99; await until(func() -> bool: return A.shots.theirs.size() >= 16, 5); heads = A.shots.theirs.filter(func(e: Array) -> bool: return e[3] == 1); A.shots.cut_back(heads[0][0], Vector3.RIGHT, 1.0); check("cut the diamond, and its whole chain turns round", A.shots.theirs.filter(func(e: Array) -> bool: return e[3] == 4).size() == 8, A.shots.theirs.map(func(e: Array) -> int: return e[3])); check("  the other chain does not", A.shots.theirs.filter(func(e: Array) -> bool: return e[3] < 2).size() == 8)
	f.wait = 99; f.hp = 10000; f.full = 10000; go(1.6); check("  and it flies home and hits hard", f.hp < 9750, 10000 - f.hp)
	open_ground(); f = foe("jelly", 7, 0, false); f.wait = 0; f.hp = 9000; A.kit.safe = 99; await until(func() -> bool: return A.shots.theirs.size() == 6, 5); heads = A.shots.theirs.filter(func(e: Array) -> bool: return e[3] == 1); A.shots.cut_back(heads[0][0], Vector3.RIGHT, 1.0); go(.8); check("  a chain that is cut early gets no more links", A.shots.theirs.filter(func(e: Array) -> bool: return e[3] < 2).size() == 8, A.shots.theirs.size())
	open_ground(); f = foe("jelly", 6); var a := foe("beetle", 8.5); var b := foe("mite", 6, 3.5); var c := foe("beetle", 13.5); go(.1); var n: Array = [a.hp, b.hp, c.hp]; f.hurt(9999, "cut", Vector3.ZERO, "kit"); go(.7); check("when it goes down, its lightning jumps to whoever is near", f.gone and a.hp < n[0] and (b.gone or b.hp < n[1]), [a.hp, b.hp]); check("  but not to those far off", c.hp == n[2]); go(.6); check("  and the lightning fades", A.fam.bolts.is_empty(), A.fam.bolts.size())
	open_ground(); for i in 5: foe("jelly", 4 + i * 2.5).hp = 40; go(.1); A.foes[0].hurt(9999, "cut", Vector3.ZERO, "kit"); go(1.6); check("  a whole row goes off, one after the other", A.foes.all(func(o: Node3D) -> bool: return o.gone))
	open_ground(); f = foe("jelly", 7, 0, false); A.run_.on = true; A.run_.n = 6; f.wait = 0; await until(func() -> bool: return A.shots.theirs.size() > 0, 5); go(.1); check("later on it sends three", f.chains.size() == 3, f.chains.size())

	var seen_ := []; for i in 14:   # a diamond coming straight at you, near the end of the dash: what the slash covers, it cuts
		open_ground(); A.kit.safe = 0; h = A.kit.hearts; A.shots.theirs.append([Vector3(5.8 + i * .12, .6, .1), Vector3(-6.5, 0, 0), 7.0, 1, 2, false, null, false]); go(.3, {"dash_p": 1, "blade_p": 1, "move": Vector3.RIGHT, "at": Vector3(9, 0, 0)}); seen_.append("hit" if A.kit.hearts < h else "cut" if A.shots.theirs.any(func(e: Array) -> bool: return e[3] == 4) else "miss")
	check("dash at a diamond with the blade, and you never lose to it", seen_.count("cut") == 14, seen_)

func _hound() -> void:
	print("Cog Hound"); open_ground(); var f := foe("hound", 6, 0, false); var g := foe("hound", 5, 2, false); f.wait = 1.2; g.wait = 1.2; A.kit.safe = 99; go(.05); check("two of them pair up", f.paired() and g.paired() and f.lead != g.lead)
	var t := await until(func() -> bool: return f.state == f.WARN or g.state == g.WARN, 8); var a := Vector2(f.pos.x, f.pos.z); var b := Vector2(g.pos.x, g.pos.z); check("  they go to opposite sides of you", rad_to_deg(absf(a.angle_to(b))) > 105, rad_to_deg(absf(a.angle_to(b)))); check("  and take aim at the same moment, with fair warning", f.state == f.WARN and g.state == g.WARN and minf(f.wait_for, g.wait_for) >= .63, [f.wait_for, g.wait_for, t])
	A.kit.safe = 0; A.kit.pos = Vector3(0, 0, 0); var h: int = A.kit.hearts; await until(func() -> bool: return A.kit.hearts < h, 2.5); check("stand still and they get you", A.kit.hearts == h - 1, A.kit.hearts); go(.6); check("  then nobody crashes", f.dazed <= 0 and g.dazed <= 0)
	open_ground(); f = foe("hound", 6, 0, false); g = foe("hound", -6, 0, false); f.wait = .3; g.wait = .3; A.kit.safe = 99; await until(func() -> bool: return f.state == f.WARN and g.state == g.WARN, 8); go(.5); A.kit.pos = Vector3(0, 0, 5); A.kit.safe = 0; h = A.kit.hearts; var was: Array = [f.hp, g.hp]; await until(func() -> bool: return f.dazed > 0 or g.dazed > 0, 2)
	check("get out, and they crash into each other", f.dazed > 1 and g.dazed > 1 and f.hp < was[0] and g.hp < was[1] and A.kit.hearts == h, [f.dazed, g.dazed]); go(.5); check("  and lie apart", f.pos.distance_to(g.pos) > 1.6, f.pos.distance_to(g.pos))
	open_ground(); f = foe("hound", 5, 0, false); g = foe("hound", -5, 0, false); f.wait = .3; g.wait = .3; A.kit.safe = 99; await until(func() -> bool: return f.state == f.WARN and g.state == g.WARN, 8); f.stun(.1); check("  a blow while it takes aim stops it", f.state != f.WARN)
	open_ground(); f = foe("hound", 5, 0, false); f.wait = .2; h = A.kit.hearts; A.kit.safe = 0; await until(func() -> bool: return A.kit.hearts < h, 6); check("one on its own still bites", A.kit.hearts < h and not f.paired())
	open_ground(); f = foe("hound", 5, 0, false); g = foe("hound", -5, 0, false); go(.1); g.hurt(9999, "cut", Vector3.ZERO, "kit"); g = foe("hound", 7, 2, false); go(.2); check("  and pairs up again when another comes", f.paired() and f.mate == g)
	open_ground(); A.run_.on = true; A.run_.n = 5; for i in 4: foe("hound", 6 - i * 3.6, 3 * (i % 2), false).wait = .2
	A.kit.safe = 99; var most := 0; for i in 900: go(H); most = maxi(most, A.foes.filter(func(o: Node3D) -> bool: return not o.gone and o.attacking()).size())
	check("  two pairs never leap at once with others", most <= 3 + A.run_.hard() / 2, most)
	var slow := 0.0; for turn in 8:   # wherever they start, they come: nobody waits outside the picture for ever
		open_ground(); f = foe("hound", 5.6 * cos(turn * PI / 4), 5.6 * sin(turn * PI / 4), false); g = foe("hound", -f.pos.x, -f.pos.z, false); f.wait = .1; g.wait = .1; A.kit.safe = 99; slow = maxf(slow, await until(func() -> bool: return f.state == f.WARN and g.state == g.WARN, 8))
	check("  from any side they leap before long", slow < 3.5, slow)

## The bodies in brush and ink: their feet stand still on the ground and take real steps, and they can still be cut in half, burnt away and told what to show.
func _ink() -> void:
	for q: Array in [["beetle", 6], ["mite", 4], ["shell", 6]]: await _inked(q[0], q[1])
	print("Brush and ink: what is special"); open_ground(); var f := foe("beetle", 5, 0, false); A.kit.safe = 99; go(.1); var calm: Color = f.rig.eye.get_shader_parameter("color"); f.wait = 0; await until(func() -> bool: return f.state == f.WARN, 4); go(.1); var hot: Color = f.rig.eye.get_shader_parameter("color"); check("eyes and crystals turn pink before it shoots", hot == A.Fx.PINK and calm != hot, [calm, hot])
	go(.12); check("and it rears its head", f.rig.head.rotation.x > .04, f.rig.head.rotation.x)
	open_ground(); f = foe("shell", 5, 0); go(.4); check("the Shellback's gate throws its own shadow", f.rig.wash.get_shader_parameter("pane_at").z == 1.0); check("  its head looks out above the broken edge", (f.rig.head.global_position as Vector3).y > 1.2 and f.rig.head.global_position.distance_to(f.rig.plate.global_position) < 1.0); f.crack(); go(.1); check("  break the gate, and gate and shadow are gone", not f.rig.plate.visible and f.rig.wash.get_shader_parameter("pane_at").z == 0.0)
	open_ground(); f = foe("toad", 5, 0); go(.4); check("the toad stands on four feet, with a shadow for each", f.rig.props.size() == 4 and range(4).all(func(i: int) -> bool: return f.rig._stands[i] > .5), f.rig._stands); check("  three bombs in the pot, the same as those it throws", f.rig.cargo.all(func(o: Node3D) -> bool: return o.visible and (o.get_child(0) as MeshInstance3D).mesh == f.rig._shapes("toad").bomb) and f.rig.cargo.size() == 3)
	f.hop = 1.0; f.show_body(H); check("  in a hop none of them leaves a mark on the ground", range(4).all(func(i: int) -> bool: return f.rig._stands[i] < .01), f.rig._stands); var n: int = A.fx.wrecks.size(); A.cut_plane = Vector3.UP; f.die(Vector3.RIGHT, "cut"); check("  cut in half, it falls in two pieces", A.fx.wrecks.size() == n + 1 and A.fx.wrecks[-1][0].size() == 2)

## The next four in brush and ink: two that walk, two that float.
func _ink_more() -> void:
	for q: Array in [["reed", 4], ["mole", 2]]: await _inked(q[0], q[1])
	print("Brush and ink: what is special about these"); open_ground(); A.kit.safe = 99; var f := foe("reed", 9, 0, false); f.wait = 0; go(.1); var high: float = f.rig.body.position.y; await until(func() -> bool: return f.state == f.WARN, 6); go(.4)
	check("the sniper crouches to aim", f.rig.body.position.y < high - .2, [high, f.rig.body.position.y]); check("  on feet that stay on the ground", f.rig.feet.all(func(q) -> bool: return absf(q.at.y) < .02 and _tip(f, q).distance_to(q.at) < .06), f.rig.feet.map(func(q) -> float: return snappedf(_tip(f, q).distance_to(q.at), .01)))
	var mouth: Vector3 = f.rig.head.global_transform * Vector3(0, -.045, -1.08); var x: Vector3 = f.beam.global_transform.basis.x; var start: Vector3 = f.beam.global_position - x; check("  the line starts at the mouth of its pipe", f.beam.visible and start.distance_to(mouth) < .05, start.distance_to(mouth)); check("  and points the way it will shoot", rad_to_deg(Vector2(x.x, x.z).angle_to(Vector2(f.facing.x, f.facing.z))) < 1.5, rad_to_deg(Vector2(x.x, x.z).angle_to(Vector2(f.facing.x, f.facing.z))))
	open_ground(); A.kit.safe = 99; f = foe("mole", 6, 0, false); f.wait = 0; await until(func() -> bool: return f.under, 3); go(.4); check("the Burrower under the floor: only broken slabs and the tip of its drill", f.mound.visible and not f.rig.visible and f.rocks.body.get_child_count() >= 2 and f.rocks.head.is_visible_in_tree()); var low: float = f.rocks.head.position.y
	await until(func() -> bool: return f.state == f.WARN, 8); go(.6); check("  about to come up, the drill rises and spins faster", f.rocks.head.position.y > low + .15 and f.rocks.haste > 15, [low, f.rocks.head.position.y, f.rocks.haste]); check("  and the glow turns pink", f.rocks.eye.get_shader_parameter("color") == A.Fx.PINK); A.clock += 600; var q0: Quaternion = f.rocks.body.quaternion; go(H); check("  the slabs turn faster, but never flicker, however long you have played", f.rocks.body.quaternion.angle_to(q0) < .4, f.rocks.body.quaternion.angle_to(q0))
	await until(func() -> bool: return f.state == f.STRIKE, 2); go(.05); check("  it comes out nose first", f.rig.visible and not f.mound.visible and f.rig.body.rotation.x > .6, f.rig.body.rotation.x); await until(func() -> bool: return f.state != f.STRIKE, 1); go(.5); check("  and lands on its feet", absf(f.rig.body.rotation.x) < .12 and f.rig.feet.all(func(q) -> bool: return q.at.y < .2) and f.rig.feet.any(func(q) -> bool: return q.at.y < .01), f.rig.feet.map(func(q) -> float: return snappedf(q.at.y, .01))); f.daze(2); go(1); check("  dazed, the drill stands still", f.rig.haste < .1, f.rig.haste)
	open_ground(); A.kit.safe = 99; f = foe("pop", 2.2, 0, false); go(.2); var calm: Color = f.rig.eye.get_shader_parameter("color"); f.wait = 0; await until(func() -> bool: return f.state == f.WARN, 6); go(.3); check("the spore's eyes and slits turn pink before it bursts, and it swells", f.rig.eye.get_shader_parameter("color") == A.Fx.PINK and calm != A.Fx.PINK and f.rig.scale.x > 1.05, f.rig.scale.x)
	open_ground(); A.kit.safe = 99; f = foe("bell", 7, 0, false); f.wait = 9; go(.4); var turn_: float = f.rig.haste; f.wait = 0; await until(func() -> bool: return f.state == f.WARN, 6); go(.5); check("the monk's halo spins up before the bells ring", f.rig.haste > turn_ + 2, [turn_, f.rig.haste])
	for k: String in ["pop", "bell"]:
		open_ground(); f = foe(k, 5, 0); go(.4); check("%s floats, and has a brushed shadow" % f.NAMES[k], f.rig.wash != null and f.rig.body.position.y > .2 and f.rig.feet.is_empty(), f.rig.body.position.y); var n: int = A.fx.wrecks.size(); A.cut_plane = Vector3.UP; f.die(Vector3.RIGHT, "cut")
		if k == "pop": go(.2); check("  cut it, and it flies off, spinning", f.lit > 0 and absf(f.rig.body.rotation.x) > .1, [f.lit, f.rig.body.rotation.x])
		else: check("  cut in half, it falls in two pieces", A.fx.wrecks.size() == n + 1 and A.fx.wrecks[-1][0].size() == 2)

func _ink_last() -> void:
	await _inked("hound", 4)
	print("Brush and ink: what is special about the last four"); var code := FileAccess.get_file_as_string("res://body.gdshaderinc"); check("calm eyes keep their painted amber", code.contains("AMBER = vec3(%.1f, %.2f, %.2f)" % [Rig.CALM.r, Rig.CALM.g, Rig.CALM.b]))
	open_ground(); A.kit.safe = 99; var f := foe("hound", 5, 0, false); go(.2); f.wait = 9; go(.5); var slow: float = f.rig.haste; var shut: float = f.rig.bite.rotation.x; f.wait = 0; await until(func() -> bool: return f.state == f.WARN, 6); go(.5); check("the hound's gears and key spin up before it leaps", f.rig.haste > slow + 3, [slow, f.rig.haste]); check("  and its jaw drops open", f.rig.bite.rotation.x < shut - .4, [shut, f.rig.bite.rotation.x])
	await until(func() -> bool: return f.state == f.STRIKE, 2); go(.2); check("  in the air, all four feet leave the ground", f.hop > .8 and f.rig.feet.all(func(q) -> bool: return q.at.y > .3), f.rig.feet.map(func(q) -> float: return snappedf(q.at.y, .1))); await until(func() -> bool: return f.state != f.STRIKE, 1); var low: Array = [9.0, 9.0, 9.0, 9.0]
	for i in 84: go(H); for k in 4: low[k] = minf(low[k], f.rig.feet[k].at.y)
	check("  and it lands on them", low.max() < .02, low)
	open_ground(); A.kit.safe = 99; f = foe("hound", 9, 0, false); go(.2); f.wait = 9; A.kit.pos = Vector3(-9, 0, 0); A.kit.last_safe = A.kit.pos; go(.4); var turns := 0; var up_ := 0; var most := 0.0
	for i in 60:
		var down: Array = f.rig.feet.map(func(q) -> bool: return q.t >= 1.0); go(H * 2)
		for k in 4: turns += int(down[k] and f.rig.feet[k].t < 1.0)
		most = maxf(most, f.rig._bound); up_ += int(f.rig.feet.all(func(q) -> bool: return q.t < 1.0))
	check("  running, it gallops: a few long leaps a second, not dozens of tiny steps", most > .9 and turns >= 8 and turns <= 17 and up_ > 3, [most, turns, up_])
	open_ground(); A.kit.safe = 99; f = foe("hound", 5.6, 0, false); f.eager = false; f.wait = 99; var side := 0.0; var eyes := 0.0; go(1.0); for i in 120: go(H); side = maxf(side, absf(f.veer)); eyes = maxf(eyes, absf(f.veer + f.rig.head.rotation.y))
	check("  circling you, its body turns to where it goes and its eyes stay on you", side > .5 and eyes < .45, [side, eyes])
	open_ground(); A.kit.safe = 99; f = foe("kite", 6, 0, false); f.wait = 9; go(.5); var lo := 9.0; var hi := -9.0; for i in 60: go(H); lo = minf(lo, f.rig.wings[0][0].rotation.z); hi = maxf(hi, f.rig.wings[0][0].rotation.z)
	check("the kite beats its wings", hi - lo > .15, [lo, hi]); check("  and is made of paper", f.paper and f.dry); A.fx.bits.clear(); f.hurt(20, "bullet", f.pos + Vector3(-3, 0, 0), "kit"); A.cut_plane = Vector3.UP; var n: int = A.fx.wrecks.size(); f.die(Vector3.RIGHT, "cut")
	check("  cut in half, it falls in two pieces", A.fx.wrecks.size() == n + 1 and A.fx.wrecks[-1][0].size() == 2); check("  and sheds scraps, but no blood", A.fx.bits.filter(func(b: Array) -> bool: return b[6] == 2).size() > 15 and A.fx.bits.all(func(b: Array) -> bool: return b[6] != 3))
	open_ground(); A.kit.safe = 99; f = foe("jelly", 7, 0, false); f.wait = 9; lo = 9; hi = 0; for i in 150: go(H); lo = minf(lo, f.rig.cap.scale.y); hi = maxf(hi, f.rig.cap.scale.y)
	check("the lantern pulses as it swims", hi - lo > .15, [lo, hi]); check("  with six arms of three beads", f.rig.tails.size() == 18, f.rig.tails.size()); var calm: Color = f.rig.eye.get_shader_parameter("color"); f.wait = 0; await until(func() -> bool: return f.state == f.WARN, 6); go(.3); check("  its band of light turns pink before the chains", f.rig.eye.get_shader_parameter("color") == A.Fx.PINK and calm == Rig.CALM)
	open_ground(); A.kit.safe = 99; f = foe("prism", 7, 0, false); f.wait = 9; go(1.0); var lid := -9.0; for i in 60: go(H); lid = maxf(lid, f.rig.lids[0].rotation.x)
	check("the stone eye looks bored while it waits", lid > .3 and lid < .6, lid); f.wait = 0; await until(func() -> bool: return f.state == f.WARN, 6); go(.95); check("  and opens wide for its beam", f.rig.lids[0].rotation.x > lid + .4 and f.rig.lids[1].rotation.x < -.9, [f.rig.lids[0].rotation.x, f.rig.lids[1].rotation.x]); await until(func() -> bool: return f.state == f.STRIKE, 2); go(.3)
	var x: Vector3 = f.ray.global_transform.basis.x; var start: Vector3 = f.ray.global_position - x; check("  the beam starts at the front of the eye", start.distance_to(f.rig.head.global_transform * Vector3(0, .02, -.05)) < .30 and x.normalized().dot(f.facing) > .95, start.distance_to(f.rig.head.global_position)); f.daze(2.0); go(.4); check("  dazed, it is nearly shut", f.rig.lids[0].rotation.x < .25, f.rig.lids[0].rotation.x)
	for k: String in ["kite", "jelly", "prism"]: open_ground(); f = foe(k, 5, 0); go(.4); check("%s has a brushed shadow, and no old one" % f.NAMES[k], f.rig.wash != null and f.rig.feet.is_empty())
	for k: String in ["hound", "jelly", "prism"]: open_ground(); f = foe(k, 5, 0); go(.4); n = A.fx.wrecks.size(); A.fx.bits.clear(); A.cut_plane = Vector3.UP; f.die(Vector3.RIGHT, "cut"); check("%s cut in half falls in two pieces" % f.NAMES[k], A.fx.wrecks.size() == n + 1 and A.fx.wrecks[-1][0].size() == 2); check("  %s" % ("with blood" if k == "jelly" else "with sparks and no blood"), A.fx.bits.any(func(b: Array) -> bool: return b[6] == 3) == (k == "jelly"))

func _inked(kind: String, legs: int) -> void:
	print("Brush and ink: " + kind); open_ground(); A.kit.safe = 99; var f := foe(kind, 6, 0, false); f.wait = 9; go(.6); var feet: Array = f.rig.feet; check("%d legs" % legs, feet.size() == legs, feet.size()); var big: float = f.rig.stride
	f.idle = true; f.vel = Vector3.ZERO; f.home = f.pos; f.facing = Vector3(-f.pos.x, 0, -f.pos.z).normalized(); go(1.0); var was: Array = feet.map(func(q) -> Vector3: return q.at); go(.5); var slid := 0.0
	for i in legs: slid = maxf(slid, (feet[i].at as Vector3).distance_to(was[i]))
	check("standing still, its feet stay where they are", slid < .01, slid); check("and all of them are on the ground", feet.all(func(q) -> bool: return absf(q.at.y) < .01))
	var creeps := kind == "mole"; f.idle = false; f.wait = 9; f.state = f.MOVE; f.st = 0; A.kit.pos = Vector3(-7, 0, 0) if not creeps else f.pos + Vector3(-1.6, 0, 0); A.kit.last_safe = A.kit.pos; var skate := 0.0; var steps := 0; var least := legs; var from: Vector3 = f.pos; var reach := 0.0
	for i in 120:
		var p := feet.map(func(q) -> Array: return [q.at, q.t]); var p1: Vector3 = f.pos; go(H); var stand := legs if f.pos.distance_to(p1) > (6.0 if f.rig.gallop <= 0 else f.rig.gallop * .75) * H else 0   # at a full run it may leap
		for k in legs:
			var q = feet[k]
			if q.t >= 1.0 and p[k][1] >= 1.0: skate = maxf(skate, (q.at as Vector3).distance_to(p[k][0])); stand += 1
			if q.t < 1.0 and p[k][1] >= 1.0: steps += 1
			reach = maxf(reach, _tip(f, q).distance_to(q.at))
		least = mini(least, stand)
	check("walking, a foot on the ground never slides", skate < .001, skate); check("it takes real steps", steps >= legs and f.pos.distance_to(from) > (.7 if not creeps else .4), [steps, f.pos.distance_to(from)]); check("never with all feet off the ground", least >= 1, least); check("each leg reaches its foot", reach < .16 * maxf(big, .8), reach)
	f.daze(2.0); go(.6); reach = 0.0; for q in feet: reach = maxf(reach, _tip(f, q).distance_to(q.at))
	check("dazed in the middle of a step, it stands on its feet", reach < .05, reach)
	f.idle = true; f.launch(9.0); f.dazed = 0; go(.25); check("thrown up, its feet leave the ground with it", feet.all(func(q) -> bool: return q.at.y > .3), feet.map(func(q) -> float: return snappedf(q.at.y, .1)))
	await until(func() -> bool: return not f.up(), 4); f.home = f.pos; go(1.2); check("back down, they stand again", feet.all(func(q) -> bool: return absf(q.at.y) < .05), feet.map(func(q) -> float: return snappedf(q.at.y, .01)))
	f.state = f.ARRIVE; f.st = .44; var over := 0.0; for i in 24: go(H); if f.visible: for q in feet: over = maxf(over, (f.rig.body.global_transform.affine_inverse() * (q.at as Vector3)).y - q.hip.y)
	check("dropping in, no leg flies up over its back", over < .5 * big, over); go(.5)
	var n: int = A.fx.wrecks.size(); A.cut_plane = Vector3.UP; f.die(Vector3.RIGHT, "cut"); check("cut in half, it falls in two pieces", A.fx.wrecks.size() == n + 1 and A.fx.wrecks[-1][0].size() == 2)
func _tip(f: Node3D, q) -> Vector3: return q.shin.global_transform * Vector3(0, f.rig.shin_, 0)

func _toad() -> void:
	print("Kettle Toad"); open_ground(); var f := foe("toad", 6, 0, false); f.wait = 9; A.kit.safe = 99; var up_ := 0.0; var slid := 0.0; for i in 240: var p0: Vector3 = f.pos; go(H); up_ = maxf(up_, f.hop); if f.hop <= .01: slid = maxf(slid, Vector2(f.pos.x - p0.x, f.pos.z - p0.z).length())
	check("it hops, and never slides along the floor", up_ > .7 and slid < .15, [up_, slid])
	open_ground(); f = foe("toad", 6, 0, false); f.wait = 0; A.kit.safe = 99; await until(func() -> bool: return f.state == f.WARN, 5); check("it swells up before it throws", f.wait_for >= .52, f.wait_for); await until(func() -> bool: return A.shots.bombs.list.size() > 0, 2); var b = A.shots.bombs.list[0]; check("  the circle is there as soon as it throws", b.mark.size() and Vector2(b.to.x, b.to.z).length() < 1.0, b.to); var t := await until(func() -> bool: return b.s == Bombs.LIE, 3); check("  it flies for a good while", t > .7 and t < 1.2, t); t = await until(func() -> bool: return b.done, 3); check("  and lies there before it bursts", t > .55, t)
	open_ground(); f = foe("toad", 6, 0, false); f.wait = 0; var h: int = A.kit.hearts; await until(func() -> bool: return A.kit.hearts < h, 6); check("stand there and it hits you", A.kit.hearts == h - 1, A.kit.hearts)
	open_ground(); f = foe("toad", 6, 0, false); f.wait = 0; h = A.kit.hearts; await until(func() -> bool: return A.shots.bombs.list.size() > 0 and A.shots.bombs.list[0].s == Bombs.LIE, 6); b = A.shots.bombs.list[0]; await until(func() -> bool: return b.done, 2, {"move": Vector3(0, 0, 1)}); check("  walk out of the circle and it does not", A.kit.hearts == h and b.done, A.kit.pos)
	open_ground(); f = foe("toad", 6, 0, false); f.wait = 0; h = A.kit.hearts; await until(func() -> bool: return A.shots.bombs.list.size() > 0 and A.shots.bombs.list[0].s == Bombs.LIE, 6); b = A.shots.bombs.list[0]; await until(func() -> bool: return b.left() < .07, 2); go(.12, {"dash_p": 1, "move": Vector3(0, 0, 1)}); check("  dash out at the last moment and it is a dodge", A.kit.hearts == h and A.crit_t > 1.5, [A.kit.hearts, A.crit_t])
	# back it goes
	open_ground(); f = foe("toad", 6, 0, false); f.wait = 0; await until(func() -> bool: return A.shots.bombs.list.size() > 0 and A.shots.bombs.list[0].s == Bombs.LIE, 6); b = A.shots.bombs.list[0]; var m := foe("mite", 1.9, 0); h = A.kit.hearts; var n: float = f.hp; go(.12, {"blade_p": 1, "at": f.pos}); check("a cut sends it back", b.s == Bombs.HOME and b.yours and b.goal == f, [b.s, b.yours]); check("  even with an enemy right in front of you", is_instance_valid(m)); m.pos = Vector3(0, 0, 9); f.wait = 9; await until(func() -> bool: return b.done, 2); go(.1); check("  the toad gets it in the face", f.hp < n - 120 and f.dazed > .5 and A.kit.hearts == h, [n - f.hp, f.dazed])
	open_ground(); f = foe("toad", 7, 0, false); f.wait = 0; A.kit.pos = Vector3(-3, 0, 0); await until(func() -> bool: return A.shots.bombs.list.size() > 0 and A.shots.bombs.list[0].s == Bombs.LIE, 6); b = A.shots.bombs.list[0]; A.kit.pos = b.pos * Vector3(1, 0, 1) + Vector3(-2.6, 0, 0); go(.4, {"dash_p": 1, "blade_p": 1, "move": Vector3.RIGHT, "at": f.pos}); check("  the dash with the blade does it too", b.yours, [b.s, b.done])
	open_ground(); b = A.shots.bombs.lob(Vector3(4, 1, 0), Vector3.ZERO, null, .2, 1.0); await until(func() -> bool: return b.s == Bombs.LIE, 2); var a := foe("beetle", 6, 1.0); a.wait = 9; n = a.hp; go(.12, {"blade_p": 1, "at": Vector3(6, 0, .6)}); await until(func() -> bool: return b.done, 2); check("  if the thrower is gone it goes where you point", a.hp < n - 100, n - a.hp)
	# friends, shots, slams
	open_ground(); a = foe("beetle", 1.2, 0); var c := foe("mite", -1.0, .6); n = a.hp; h = int(c.hp); A.kit.pos = Vector3(0, 0, 6); b = A.shots.bombs.lob(Vector3(4, 1, 0), Vector3.ZERO, null, .2, 1.0); await until(func() -> bool: return b.done, 3); go(.1); check("a burst hurts its own friends", a.hp < n - 50 and (c.gone or c.hp < h - 30), [n - a.hp])
	open_ground(); A.kit.pos = Vector3(-5, 0, 0); b = A.shots.bombs.lob(Vector3(4, 1, 0), Vector3.ZERO, null, .2, 1.0); a = foe("beetle", 1.0, .5); n = a.hp; await until(func() -> bool: return b.s == Bombs.LIE, 1); b.fuse = 9; t = await until(func() -> bool: return b.done, 3, {"fire": true, "at": Vector3.ZERO}); check("shoot it and it goes off early, and it is yours", b.done and b.yours and t < 1.2 and a.hp < n - 100, [t, n - a.hp])
	open_ground(); b = A.shots.bombs.lob(Vector3(4, 1, 0), Vector3(1, 0, 0), null, .2, 1.0); await until(func() -> bool: return b.s == Bombs.LIE, 1); b.fuse = 9; h = A.kit.hearts; A.kit.aim_at = Vector3(.5, 0, 0); A.kit.start_slam(); go(.7); check("a slam sets them off, for you", b.done and b.yours and A.kit.hearts == h)
	var q: Array = []; open_ground(); for i in 4: q.append(A.shots.bombs.lob(Vector3(4, 1, 0), Vector3(-3 + i * 2, 0, 0), null, .2, 1.0)); q[i].fuse = 9
	A.kit.pos = Vector3(0, 0, 7); go(.3); A.shots.bombs._yours(q[0], "kit"); A.shots.bombs.burst(q[0]); go(.8); check("one sets off the next, all along the row", q.all(func(o) -> bool: return o.done))
	# the kettle
	open_ground(); f = foe("toad", 6, 0, false); f.wait = 0; A.kit.safe = 99; var thrown := {}; for i in 840: go(H); f.wait = minf(f.wait, .2); A.shots.bombs.list.map(func(o) -> void: thrown[o] = true); if f.stock <= 0: break
	check("three, and the kettle is empty", thrown.size() == 3, thrown.size()); await until(func() -> bool: return f.filling, 2); t = await until(func() -> bool: return f.stock >= 3, 6); check("  then it sits and fills it up again", t > 1.6 and f.hop < .01 and f.state != f.WARN, t)
	open_ground(); f = foe("toad", 3, 0); a = foe("beetle", 4.8, .8); c = foe("mite", 3.4, 2.0); go(.3); n = a.hp; h = A.kit.hearts; A.kit.safe = 0; f.hurt(9999, "shot", Vector3.ZERO, "kit"); check("beat it, and the kettle tips over", f.gone and A.shots.bombs.list.size() == 3 and A.shots.bombs.list.all(func(o) -> bool: return o.yours), A.shots.bombs.list.size()); go(1.2); check("  the bombs roll out among its friends", a.hp < n - 100 and (not is_instance_valid(c) or c.gone or c.hp < 0) and A.kit.hearts == h, [n - (a.hp if is_instance_valid(a) else 0.0)])
	open_ground(); f = foe("toad", 3, 0); f.stock = 0; go(.2); f.hurt(9999, "shot", Vector3.ZERO, "kit"); check("  an empty one leaves nothing", f.gone and A.shots.bombs.list.is_empty())
	open_ground(); f = foe("toad", 1.4, 0, false); f.wait = 9; go(.7); check("too near, and it leaps back", f.pos.length() > 3.0, f.pos.length())
	# later on
	open_ground(); A.run_.on = true; A.run_.n = 4; f = foe("toad", 6, 0, false); f.wait = 0; A.kit.safe = 99; await until(func() -> bool: return f.state == f.STRIKE and f.shots_left == 0, 6, {"move": Vector3(0, 0, .5)}); go(.05); q = A.shots.bombs.list.duplicate(); var z: Array = q.map(func(o) -> float: return o.to.z); z.sort(); check("from level 4 on, three in a row", q.size() == 3 and z[2] - z[0] > 4 and z[1] - z[0] > 1.6, z)
	open_ground(); A.run_.on = true; A.run_.n = 5; f = foe("toad", 6, 0, false); f.wait = 0; A.kit.safe = 99; await until(func() -> bool: return f.state == f.STRIKE and f.shots_left == 0, 6); go(.05); q = A.shots.bombs.list.filter(func(o) -> bool: return o.hops == 1); check("from level 5 on, some bounce on toward you", q.size() >= 1); if q.size(): b = q[0]; var l0: float = b.to.distance_to(A.kit.pos); await until(func() -> bool: return b.s == Bombs.LIE, 4); check("  and come closer with it", b.to.distance_to(A.kit.pos) <= maxf(1.0, l0), [l0, b.to.distance_to(A.kit.pos)])
	open_ground(); A.run_.on = true; A.run_.n = 6; for i in 4: foe("toad", 7 * cos(i * 1.57), 7 * sin(i * 1.57), false).wait = .1
	A.kit.safe = 99; var most := 0; var off := 0; for i in 900: go(H); most = maxi(most, A.shots.bombs.list.size()); for o in A.shots.bombs.list: if o.s == Bombs.LIE and A.ground(o.pos) < 0: off += 1
	check("four of them never fill the air", most <= 9, most); check("  and no bomb lies past an edge", off == 0, off); A.shots.clear(); go(.1); check("  all gone when the fight is", A.shots.bombs.list.is_empty() and A.shots.bombs._spare.size() <= 14 and A.shots.bombs._spare.all(func(o: Node3D) -> bool: return not o.visible), A.shots.bombs._spare.size())

func _prism() -> void:
	print("Prism Eye"); open_ground(); var f := foe("prism", 8, 0, false); f.wait = 0; A.kit.safe = 99; await until(func() -> bool: return f.state == f.WARN, 5); go(.85); check("it shows a line first, beside you and not on you", f.wait_for >= .72 and A.off_line(A.kit.pos, f.pos, f.end) > 2.0, [f.wait_for, A.off_line(A.kit.pos, f.pos, f.end)])
	await until(func() -> bool: return f.beam(), 2); var a0: Vector3 = f.facing; go(.8); check("the beam turns after you", f.facing.angle_to(a0) > .3 and f.facing.dot(-f.pos.normalized()) > a0.dot(-f.pos.normalized()), rad_to_deg(f.facing.angle_to(a0))); A.kit.safe = 0; var h: int = A.kit.hearts; await until(func() -> bool: return A.kit.hearts < h, 3); check("  stand still and it reaches you", A.kit.hearts == h - 1)
	open_ground(); f = foe("prism", 3, 0, false); A.kit.pos = Vector3(-3.5, 0, 0); f.wait = 0; A.kit.safe = 0; h = A.kit.hearts; await until(func() -> bool: return f.beam(), 6); var s := 1.0; for i in 330: var o: Vector3 = A.kit.pos - f.pos; o.y = 0; go(H, {"move": Vector3.UP.cross(o.normalized()) * -f.way if f.beam() else Vector3.ZERO})
	check("  run ahead of it and it never does", A.kit.hearts == h, [A.kit.hearts, A.kit.pos])
	open_ground(); f = foe("prism", 7, 0, false); f.wait = 0; A.kit.safe = 0; await until(func() -> bool: return f.beam(), 6); await until(func() -> bool: return A.off_line(A.kit.pos, f.pos, f.end) < 1.1, 4); s = signf(f.pos.direction_to(f.end).cross(-f.pos).y); go(.35, {"dash_p": 1, "move": Vector3(0, 0, -s)}); check("  or dash through it", A.kit.hearts == h and A.off_line(A.kit.pos, f.pos, f.end) > .5, [A.kit.hearts, A.kit.pos])
	open_ground(); f = foe("prism", 8, 0, false); f.wait = 0; A.kit.safe = 99; var list: Array = []; for i in 7: list.append(foe("mite", 3.0, -4.5 + i * 1.5))
	await until(func() -> bool: return f.beam(), 6); go(2.3); check("it cuts its own friends", list.filter(func(o: Node3D) -> bool: return not is_instance_valid(o) or o.gone).size() >= 2, A.foes.size())
	open_ground(); f = foe("prism", 8, 0, false); A.blocks = [[Vector3(5, 0, 0), .85]]; f.pos = Vector3(8, 0, 0); f.wait = 0; A.kit.safe = 0; h = A.kit.hearts; check("a rock stops it", f._far(Vector3.LEFT).x > 5.5, f._far(Vector3.LEFT))
	open_ground(); f = foe("prism", 6, 0, false); f.wait = 0; A.kit.safe = 99; await until(func() -> bool: return f.beam(), 6); f.daze(1.5); go(.1); check("dazing it puts the beam out", not f.beam() and not f.ray.visible); f.hurt(9999, "cut", Vector3.ZERO, "kit"); go(.5); check("  and so does beating it", f.gone and not f.ray.is_visible_in_tree())

func _five() -> void:
	print("All of them"); fresh(); var f := foe("beetle", 3.0); f.launch(9); go(.25); f.spike(Vector3(4, 0, 0)); f.hang(.2); go(.5); check("nothing holds up one that is being smashed down", f.pos.y <= .01 and f.pos.x < 6, f.pos)
	_all_of(["pop", "mole", "reed", "bell", "toad", "kite"])

func _late() -> void: print("The late ones, everywhere"); await _all_of(["jelly", "hound", "prism"])
func _all_of(kinds: Array) -> void:
	var f: Node3D
	for k: String in kinds:
		fresh(); A.mode = "practice"
		for i in 13: if A.foes.filter(func(o: Node3D) -> bool: return o.live and o.kind == k).is_empty(): A.next_foe(); go(.02)
		f = A.foes.filter(func(o: Node3D) -> bool: return o.live)[0]; var acts := {}; for i in 3: foe("mite", 3 + i, 3)
		for i in 60: go(.1); acts[f.state] = true
		check("%s in practice fights back" % f.NAMES[k], f.kind == k and (acts.has(f.STRIKE) or acts.has(f.WARN)) and A.kit.hearts == A.hearts_max(), acts.keys()); f.waiting_no_more(); f.hurt(9999, "nova", f.pos, "kit"); go(.1); await until(func() -> bool: return A.foes.any(func(o: Node3D) -> bool: return o.live and o.kind == k and not o.gone and o != f), 5); check("  and comes back", A.foes.any(func(o: Node3D) -> bool: return o.live and o.kind == k and not o.gone and o != f))
		fresh()
		for s: String in ["nova", "twin", "slam", "after", "thread", "bowl", "kick", "loaded"]: f = foe(k, 4); go(.1); f.waiting_no_more(); f.hurt(9999, s, Vector3.ZERO, "kit"); go(1.0); if not f.gone: check("  %s beats a %s" % [s, k], false, [f.state, f.hp])

func _who() -> void:
	print("Who turns up when"); var first := {}; var many := {}; var over := 0; var lone := 0; var rows5 := 0; var new5 := 0; var rows6 := 0; var new6 := 0
	for s in 40:
		for l in range(1, 7):
			var p: Dictionary = Level.make(s, l, 0)
			for q: Dictionary in p.nodes:
				for w: Array in q.waves:
					for k: String in w: many[k] = many.get(k, 0) + 1; var key := l * 10 + int(q.row); first[k] = mini(first.get(k, 999), key); if w.count(k) > Level.most(k, l): over += 1
					if w.has("bell") and w.size() < 4: over += 1
					if w.count("hound") % 2: lone += 1
					if l == 5: rows5 += 1; new5 += 1 if w.has("jelly") or w.has("hound") else 0
					if l == 6: rows6 += 1; new6 += 1 if w.has("prism") else 0
	check("each new one waits for its level", first.pop == 11 and first.mole == 12 and first.reed == 21 and first.bell == 31 and first.toad == 32 and first.kite == 41 and first.jelly == 51 and first.hound == 52 and first.prism == 61, first); check("  never too many at once", over == 0, over); check("  and all of them turn up often", many.values().min() > 100, many)
	var sure := true
	for s in 30: for q: Array in [["pop", 1, 1], ["mole", 1, 2], ["reed", 2, 1], ["bell", 3, 1], ["toad", 3, 2], ["kite", 4, 1], ["jelly", 5, 1], ["hound", 5, 2], ["prism", 6, 1]]: for o: Dictionary in Level.make(s, q[1], 0).nodes: if o.row == q[2]: sure = sure and o.waves.any(func(w: Array) -> bool: return w.has(q[0]))
	check("  whichever way you go, you meet the new one", sure); check("  hounds always come in twos", lone == 0, lone); check("  level 5 and level 6 feel new", float(new5) / rows5 > .45 and float(new6) / rows6 > .45, [float(new5) / rows5, float(new6) / rows6])

## The first boss, at the end of level 3. only: the one attack it uses.
func boss_(only := "", level := 3) -> Node3D:
	run_(21, level); A.run_.jump(A.run_.plan.nodes.size() - 1); await until(func() -> bool: A.kit.safe = 1; return is_instance_valid(A.boss) and A.boss.act == "walk", 12); var b: Node3D = A.boss
	if only != "": b.set_meta("only", only)
	A.kit.hearts = 99; A.kit.safe = 0; return b
func stand(x: float, z: float) -> void: A.kit.pos = A.home + Vector3(x, 0, z); A.kit.vel = Vector3.ZERO
## Until it does this, and is this far into it.
func at_(b: Node3D, act: String, leg := 0, limit := 9.0) -> float: return await until(func() -> bool: return b.act == act and b.leg >= leg, limit)

## Wherever they stand, the player can see the hero.
func _framed() -> void:
	print("The picture in a fight with somebody big")
	for l: int in [3, 5, 6]:
		var b := await boss_("none", l); b.cool = 99; var worst := Vector2(.5, .5); var out := 0; var top := 0.0
		for k in 12:
			var d := Vector3(cos(TAU * k / 12), 0, sin(TAU * k / 12)); A.kit.pos = A.world.rim(A.world.here, d) - d * .8; A.kit.vel = Vector3.ZERO; for i in 45: A._camera(1.0 / 30)
			var q: Vector2 = A.cam.unproject_position(A.kit.pos) / A.get_viewport().get_visible_rect().size; out += int(q.x < .05 or q.x > .95 or q.y < .1 or q.y > .92); if (q - Vector2(.5, .5)).length() > (worst - Vector2(.5, .5)).length(): worst = q
			if k == 3: top = (A.cam.unproject_position(A.boss.seat + Vector3(0, 5, 0)) / A.get_viewport().get_visible_rect().size).y
		check("%s: from every edge of the floor you see the hero" % b.kind, out == 0, worst); check("  and from the front edge the boss too", top > 0.0 and top < .6, top)

func _tempest() -> void:
	print("Tempest"); run_(21, 3); A.run_.jump(A.run_.plan.nodes.size() - 1); var hearts_: int = A.kit.hearts; await until(func() -> bool: return is_instance_valid(A.boss), 8); var b: Node3D = A.boss; check("it waits at the end of level 3, alone", b != null and A.run_.guards == [b] and b.kind == "tempest", A.run_.guards)
	var t0 := await at_(b, "walk"); check("  it lands and roars, and that does not hurt", t0 > 2.0 and t0 < 5.0 and A.kit.hearts == hearts_, "%.1f s" % t0); check("  its core is shut", not b.core.on)
	var hp: float = b.hp; b.hips.hurt(100, "loaded", b.pos + Vector3(0, 0, -9), "kit"); var armour: float = hp - b.hp; check("  its armour lets little through", armour > 0 and armour < 40, armour)
	# the slam
	b = await boss_("slam"); stand(0, 2); var t1 := await at_(b, "slam", 1); t1 = await at_(b, "slam", 3); check("the slam warns you first", t1 > .7, "%.2f s" % t1); check("  stand in the circle and it hits", A.kit.hearts == 98, A.kit.hearts)
	t1 = await until(func() -> bool: return b.core.on, 4); check("  against a faster hero, a second one follows", t1 > .5, "%.2f s" % t1); check("  then its core is open and the claw is stuck", b.core.on and b.stuck[b.claw] > 1.5); go(.2); hp = b.hp; b.core.hurt(100, "loaded", A.kit.pos, "kit"); check("  the open core takes far more than the armour", hp - b.hp > armour * 5, [hp - b.hp, armour]); t1 = await until(func() -> bool: return not b.core.on, 6); check("  and it shuts again", t1 > 1.5 and t1 < 3.5, "%.1f s" % t1)
	b = await boss_("slam"); await until(func() -> bool: stand(0, 9.6); return b.waves.size() > 0, 9); check("the claw reaches only so far", A.kit.hearts == 99, A.kit.hearts); await until(func() -> bool: return b.waves.is_empty() or A.kit.hearts < 99, 4); check("  but the ring hits you if you stand still", A.kit.hearts == 98, A.kit.hearts)
	b = await boss_("slam"); await until(func() -> bool: stand(0, 9.6); return b.waves.size() > 0 and A.kit.pos.distance_to(b.waves[0][0]) - b.waves[0][1] < 1.3, 9); go(.03, {"dash_p": 1, "move": Vector3(0, 0, -1)}); check("  a dash becomes a leap", A.kit.state == A.kit.LEAP, A.kit.state); go(.7); check("  right over it", A.kit.hearts == 99, A.kit.hearts)
	# the cannons
	b = await boss_("cannons"); stand(0, 6); await at_(b, "cannons"); t1 = await until(func() -> bool: return A.shots.theirs.size() > 0, 4); check("the cannons warm up first", t1 > .7, "%.2f s" % t1); var most := 0; var one_ := true
	for i in 100: stand(0, 6); var was: Array = b.rig.recoil.duplicate(); go(H); if b.rig.recoil[0] > was[0] and b.rig.recoil[1] > was[1]: one_ = false
	most = A.shots.theirs.size(); check("  one at a time, and plenty of it", one_ and most > 12, most); check("  a bullet that finds you hurts", A.kit.hearts < 99 or await until(func() -> bool: stand(0, 6); return A.kit.hearts < 99, 4) < 3.9, A.kit.hearts)
	b = await boss_("cannons"); T.v.echo_time = 5.0; await at_(b, "cannons", 2); stand(-5, 5); go(H, {"dash_p": 1, "move": Vector3.LEFT}); go(.5); var e: Vector3 = (A.echo.pos - b.pos) * Vector3(1, 0, 1); var aim_: Vector3 = b.rig.aims[1 - b.gun]; check("  the second one turns to Echo", A.echo.on and aim_.normalized().dot(e.normalized()) > .97, [A.echo.on, aim_.normalized().dot(e.normalized())])
	t1 = await until(func() -> bool: return b.core.on, 6); check("  and then its core opens", t1 < 5.0, "%.1f s" % t1)
	# from both sides
	for i in b.need + 1:
		if b.act != "fallen": b.core.hurt(4, "shot", b.core.pos + Vector3(5, 0, 2), "kit"); b.core.hurt(4, "shot", b.core.pos + Vector3(-5, 0, 2), "echo"); go(.2)
	check("hit from both sides, it falls over", b.act == "fallen", [b.act, b.both]); hp = b.hp; b.core.hurt(100, "loaded", A.kit.pos, "kit"); check("  and takes double", hp - b.hp >= 199, hp - b.hp); t1 = await at_(b, "walk", 0, 9); check("  and gets up again", t1 > 3.0 and t1 < 7.0, "%.1f s" % t1)
	A.kit.pos = b.pos + Vector3(.4, 0, -1.6); check("behind it, a mark shows where you are", A.hud.covered()); A.kit.pos = b.pos + b.facing * 7.0; check("  and not when you stand in front", not A.hud.covered())
	# the tail and the pounce
	b = await boss_("slam"); b.cool = .7; await until(func() -> bool: A.kit.pos = b.pos - b.facing * 4.0; return b.act == "tail", 5); check("stand behind it and you get the tail", b.act == "tail", b.act); t1 = await until(func() -> bool: A.kit.pos = b.pos - b.facing * 4.0; return A.kit.hearts < 99, 3); check("  after a warning", t1 > .7 and A.kit.hearts == 98, "%.2f s" % t1)
	b = await boss_("pounce"); await at_(b, "pounce", 1); t1 = await until(func() -> bool: return b.act == "open", 5); check("the pounce hits whoever stays", t1 > .9 and A.kit.hearts == 98, ["%.2f s" % t1, A.kit.hearts]); check("  and it stays on its island", A.ground(b.pos) >= 0 and b.core.on, b.pos)

## Every part of a boss has to be drawn once behind the loading cover. What is hidden there makes the browser stand still the first time it turns up.
func _hidden(f: Node3D) -> Array:
	var out: Array = []; for top: Node3D in [f] + f.pieces():
		for n: MeshInstance3D in top.find_children("*", "MeshInstance3D", true, false): if not n.is_visible_in_tree(): out.append(n.get_parent().name)
	return out
func _vesper() -> void:
	print("Vesper"); run_(21, 5)
	for k: String in A.Foe.BOSSES:
		A._show_off(k, A.home + Vector3(0, 1, 0)); var f: Node3D = A.boss
		check("behind the loading cover you would see all of " + k, _hidden(f).is_empty(), _hidden(f).size()); A._bury(f); A.boss = null; A.foes = A.foes.filter(func(g: Node3D) -> bool: return not g.gone)
	run_(21, 5); A.run_.jump(A.run_.plan.nodes.size() - 1); var hearts_: int = A.kit.hearts; await until(func() -> bool: return is_instance_valid(A.boss), 8); var b: Node3D = A.boss; check("it waits at the end of level 5, alone, on its own court", b != null and A.run_.guards == [b] and b.kind == "vesper" and A.world.look == A.world.BELL, A.run_.guards)
	var t0 := await at_(b, "walk"); check("  it comes down out of the clouds, and that does not hurt", t0 > 2.5 and t0 < 5.0 and A.kit.hearts == hearts_, "%.1f s" % t0); check("  its heart is behind glass", not b.core.on); b.cool = 99; stand(0, 3); go(.2)
	var hp: float = b.hp; b.hurt(100, "loaded", A.kit.pos, "kit"); var glass: float = hp - b.hp; check("  the glass lets little through", glass > 0 and glass < 40, glass)
	stand(0, 0); go(.3); hp = b.hp; go(2.0, {"fire": true, "at": b.pos}); check("  shots fly up to where it hangs", hp - b.hp > 5, hp - b.hp); A.kit.pos = Vector3(b.pos.x, 0, b.pos.z); go(.1); check("  you can run under it", (A.kit.pos - b.pos).length() < 1.0, (A.kit.pos - b.pos).length())
	# stinger slams
	b = await boss_("sting", 5); stand(0, 3); T.v.echo_time = 5.0; go(H, {"dash_p": 1, "move": Vector3.LEFT}); go(.5); await at_(b, "sting", 1); await until(func() -> bool: return b.circles().size() >= 3, 3); check("three arms go up, and each shows where it comes down", b.circles().size() == 3, b.circles().size())
	await until(func() -> bool: return b.arms.any(func(a: Dictionary) -> bool: return a.s == "stuck"), 3); var echo_: Array = b.arms.filter(func(a: Dictionary) -> bool: return a.s != "" and a.who == "echo"); check("  one of them is for Echo", echo_.size() == 1 and (echo_[0].at as Vector3).distance_to(A.echo.pos * Vector3(1, 0, 1)) < 2.0, echo_.size())
	b = await boss_("sting", 5); stand(0, 3); await at_(b, "sting", 1); var t1 := await until(func() -> bool: stand(0, 3); return A.kit.hearts < 99, 4); check("  stand in the circle and it hits, after a warning", t1 > .8 and t1 < 2.0 and A.kit.hearts == 98, "%.2f s" % t1)
	b = await boss_("sting", 5); await at_(b, "sting", 1); await until(func() -> bool: var a: Array = b.arms.filter(func(q: Dictionary) -> bool: return q.s == "raise"); stand(0, 3) if a.is_empty() or a[0].t < .5 else stand(0, 11); return b.act == "open", 6); check("  walk out of it and it misses", A.kit.hearts >= 98, A.kit.hearts)
	check("  then the heart is out, low enough to reach", b.core.on and b.open_t > 2.0 and await until(func() -> bool: return b.core.mid < 2.4, 1.0) < .6, [b.open_t, b.core.mid]); hp = b.hp; b.core.hurt(100, "loaded", A.kit.pos, "kit"); check("  and takes far more than the glass", hp - b.hp > glass * 5, [hp - b.hp, glass])
	var arm: Node3D = b.stings.filter(func(q: Node3D) -> bool: return q.on)[0]; var left_: float = b.open_t; hp = b.hp; for i in 12: if arm.on: arm.hurt(60, "loaded", A.kit.pos, "kit"); go(.02)
	check("  a stinger stuck in the floor can be cut off", not arm.on and b.rig.short[arm.n] > .9, b.rig.short[arm.n]); check("  and then the heart stays out longer", b.open_t > left_, [left_, b.open_t]); t1 = await until(func() -> bool: return not b.core.on, 7); check("  until it closes", t1 > 1.5 and t1 < 4.5, "%.1f s" % t1); check("  and pulls its arms back", b.stings.all(func(q: Node3D) -> bool: return not q.on))
	# ringing the bell
	b = await boss_("sting", 5); await at_(b, "open"); for i in b.need + 1: if b.act != "fallen": b.core.hurt(4, "shot", b.core.pos + Vector3(5, 0, 2), "kit"); b.core.hurt(4, "shot", b.core.pos + Vector3(-5, 0, 2), "echo"); go(.2)
	check("hit the heart from both sides and the bell rings", b.act == "fallen", [b.act, b.both]); hp = b.hp; b.core.hurt(100, "loaded", A.kit.pos, "kit"); check("  it hangs there and takes double", hp - b.hp >= 199, hp - b.hp); t1 = await at_(b, "walk", 0, 9); check("  and comes round again", t1 > 3.0 and t1 < 7.0, "%.1f s" % t1)
	# the spiral
	b = await boss_("spiral", 5); stand(0, 9); await at_(b, "spiral"); t1 = await until(func() -> bool: return A.shots.theirs.size() > 0, 4); check("the spiral warms up first", t1 > .7, "%.2f s" % t1); var most := 0; var ways_ := {}; var last: float = b.turn_
	for i in 230: stand(0, 13); go(H); most = maxi(most, A.shots.theirs.size()); if b.act == "spiral" and b.leg == 1: ways_[signf(b.turn_ - last)] = true; last = b.turn_
	check("  streams of bullets", most > 40, most); check("  that turn round half-way", ways_.has(1.0) and ways_.has(-1.0), ways_.keys())
	A.kit.pos = b.pos + Vector3(.4, 0, -2.2); check("behind it, a mark shows where you are", A.hud.covered()); A.kit.pos = b.pos + b.facing * 9.0; check("  and not when you stand in front", not A.hud.covered())

func _king() -> void:
	print("Aurelion"); run_(21, 6); A.run_.jump(A.run_.plan.nodes.size() - 1); var hearts_: int = A.kit.hearts; await until(func() -> bool: return is_instance_valid(A.boss), 8); var b: Node3D = A.boss; check("he waits at the end of level 6, alone, on his throne", b != null and A.run_.guards == [b] and b.kind == "aurelion" and A.world.look == A.world.THRONE, A.run_.guards)
	stand(0, 5); var t0 := await at_(b, "walk"); check("  he pulls himself up over the edge, and that does not hurt", t0 > 3.0 and t0 < 6.0 and A.kit.hearts == hearts_, "%.1f s" % t0); check("  he stands behind the edge", A.ground(b.pos) < 0 and b.pos.z < A.home.z - 11); check("  his core is behind armour", not b.core.on); b.cool = 99
	var hp: float = b.hp; b.hurt(100, "loaded", A.kit.pos, "kit"); var armour_: float = hp - b.hp; check("  the armour lets little through", armour_ > 0 and armour_ < 60, armour_); hp = b.hp; stand(0, 0); go(1.5, {"fire": true, "at": b.pos}); check("  you can shoot him from the middle of the floor", hp - b.hp > 2, hp - b.hp)
	# the hand
	b = await boss_("slam", 6); stand(0, 0); await at_(b, "slam", 1); await until(func() -> bool: stand(0, 0); return b.circles().size() > 0, 3); var t1 := await until(func() -> bool: stand(0, 0); return A.kit.hearts < 99, 4); check("a hand comes down where you stand, after a warning", t1 > .7 and t1 < 2.0 and A.kit.hearts == 98, "%.2f s" % t1)
	b = await boss_("slam", 6); await at_(b, "slam", 1); await until(func() -> bool: stand(0, 0) if b.circles().is_empty() or b.circles()[0][2] > .30 else stand(9, 3); return b.palms.any(func(p: Node3D) -> bool: return p.on), 5); check("  get off the spot and it is stuck instead", b.palms.any(func(p: Node3D) -> bool: return p.on), A.kit.hearts); b.set_meta("only", "none")
	var palm: Node3D = b.palms.filter(func(p: Node3D) -> bool: return p.on)[0]; var worn: float = b.shell; hp = b.hp; palm.hurt(100, "loaded", A.kit.pos, "kit"); check("  hitting it hurts him, and wears his armour more", hp - b.hp > armour_ and worn - b.shell > 150, [hp - b.hp, worn - b.shell]); t1 = await until(func() -> bool: return not palm.on, 4); check("  then he pulls it back", t1 > .8, "%.1f s" % t1)
	# the prism
	b = await boss_("none", 6); b.cool = 99; stand(0, 2); var seen_: int = b.rig.plates.filter(func(p: Node3D) -> bool: return p.visible).size(); b._wear(b.shell_full * .5); check("wear him down and the plates come off", seen_ == 6 and b.rig.plates.filter(func(p: Node3D) -> bool: return p.visible).size() == 3, b.left); A.shots.foe_fire(A.home, Vector3.RIGHT, false); b._wear(b.shell_full); check("the last one breaks, and everything stops", b.act == "shatter" and A.shots.theirs.is_empty(), b.act)
	await at_(b, "fallen"); go(.6); check("  and the screen says so", A.hud.says.size() == 1 and A.hud.says[0][0] == "The prism is open", A.hud.says); check("  the prism lies open, low enough to reach", b.core.on and b.core.mid < 2.6 and A.back_on(b.core.pos, 0.0).distance_to(b.core.pos) < 1.2, [b.core.mid, b.core.pos - A.home]); hp = b.hp; b.core.hurt(100, "loaded", b.core.pos + Vector3(0, 0, 4), "kit"); check("  and takes far more than the armour", hp - b.hp > armour_ * 5, hp - b.hp)
	var left_: float = b.open_t; for i in b.need: b.core.hurt(4, "shot", b.core.pos + Vector3(5, 0, 2), "kit"); b.core.hurt(4, "shot", b.core.pos + Vector3(-5, 0, 2), "echo"); go(.2)
	go(.1); check("  hit from both sides, it stays open longer", b.open_t > left_, [left_, b.open_t]); t1 = await at_(b, "walk", 0, 12); check("  then the plates fly back", t1 > 3.0 and b.shell == b.shell_full and b.rig.plates.all(func(p: Node3D) -> bool: return p.visible) and not b.core.on, "%.1f s" % t1)

func _crown() -> void:
	print("His crown and his palms"); var b := await boss_("barrage", 6); stand(0, 0); await at_(b, "barrage", 1); go(1.2); b.set_meta("only", "none"); check("seven crystals leave the crown", b.alive_stones().size() == 7, b.alive_stones().size()); var was: Vector3 = b.stones[0].pos; var most := 0; for i in 120: A.kit.safe = 1; stand(0, 0); go(H); most = maxi(most, A.shots.theirs.size())
	check("  they go round and fire", most > 40 and b.stones[0].pos.distance_to(was) > 2.0, most); check("  all of them over the floor", b.alive_stones().all(func(c: Node3D) -> bool: return A.ground(c.pos) >= 0)); var left_: int = b.left; b.stones[2].hurt(9999, "loaded", A.kit.pos, "kit"); check("  they can be broken", b.alive_stones().size() == 6); go(.6); check("  and the shard takes a plate of his armour", b.left == left_ - 1, [left_, b.left])
	var t := await at_(b, "walk", 0, 9); check("  then they go home", t < 8 and b.alive_stones().is_empty(), "%.1f s" % t); go(1.5); check("  to the crown", b.stones[0].global_position.distance_to(b.rig.crown(0).origin) < .6)
	b = await boss_("sweep", 6); stand(0, 0); await at_(b, "sweep", 1); var lane: Array = b.lanes()[0]; check("the hand shows its lane first", absf(lane[0].z - A.home.z) < 1.0 and lane[3] > .7, lane); t = await until(func() -> bool: stand(0, 0); return A.kit.hearts < 99, 4); check("  stay on it and it sweeps you away", t > .8 and A.kit.hearts == 98, "%.2f s" % t)
	b = await boss_("sweep", 6); stand(0, 0); await at_(b, "sweep", 1); stand(0, 6.5); await at_(b, "walk", 0, 5); check("  beside it you are safe", A.kit.hearts == 99, A.kit.hearts)
	for what: String in ["sweep", "beam"]:
		b = await boss_("none", 6); b.stage = 2; b.angry = true; b.set_meta("only", what); b.cool = 0; stand(0, 0); await at_(b, what, 1); await until(func() -> bool: return b.lanes().size() == (2 if what == "sweep" else 1), 2); check("angry: %s" % ("both hands sweep, and leave a way through" if what == "sweep" else "the palm shows its line"), b.lanes().size() == (2 if what == "sweep" else 1), b.lanes().size())
		if what == "sweep": check("  the lanes do not touch", absf(b.lanes()[0][0].z - b.lanes()[1][0].z) > b.LANE, b.lanes())
		else: t = await until(func() -> bool: A.kit.pos = (b.lanes()[0][0] as Vector3).lerp(b.lanes()[0][1], .5) if b.lanes().size() else A.kit.pos; A.kit.vel = Vector3.ZERO; return A.kit.hearts < 99, 4); check("  the beam reaches you a moment later", t > .8 and A.kit.hearts == 98, "%.2f s" % t)
	b = await boss_("none", 6); stand(0, 2); b.hp = b.full * .6; b.cool = 99; go(.1); check("a third gone, and he is angry", b.stage == 2 and b.act == "rage", [b.stage, b.act]); await at_(b, "walk"); b.hurt(b.full, "nova", A.kit.pos, "kit"); check("  no single blow skips the last phase", b.act != "dying" and b.hp > 0, b.hp)

func _apart() -> void:
	print("The last phase"); var b := await boss_("none", 6); stand(0, 6); b.stage = 2; b.hp = b.full * .3; b.cool = 0; await at_(b, "split"); var hearts_: int = A.kit.hearts; await until(func() -> bool: return b.act == "walk", 9); var F: Node3D = b.floor_; check("the floor comes apart into seven", F.apart and A.sections == F and F.list.all(func(s: Dictionary) -> bool: return s.off.length() > .9 or s == F.list[0]), F.list.map(func(s: Dictionary) -> float: return s.off.length())); check("  and nobody falls in for that", A.ground(A.kit.pos) >= 0 and A.kit.hearts == hearts_)
	check("  his core is always open now", b.core.on); b.cool = 99; var hp: float = b.hp; stand(0, 2); go(.1); var home_: int = F.at(A.kit.pos); go(2.0); check("  you drift along with the ground", F.at(A.kit.pos) == home_ and home_ >= 0, [home_, F.at(A.kit.pos)])
	A.kit.pos = F.heart(2); go(.1); go(1.5, {"move": Vector3.FORWARD}); check("  walking stops at the gap", F.at(A.kit.pos) == 2 and A.kit.hearts == hearts_, F.at(A.kit.pos)); A.kit.charges = 3; go(H, {"dash_p": 1, "move": Vector3.FORWARD}); go(.8); check("  and a dash leaps it", F.at(A.kit.pos) in [0, 5] and A.kit.hearts == hearts_, F.at(A.kit.pos)); go(1.0, {"fire": true, "at": b.pos}); check("  shots reach the sun", hp - b.hp > 10, hp - b.hp)
	b.set_meta("only", "drop"); b.cool = 0; await at_(b, "drop", 1); var sat := func() -> void: A.kit.pos = F.heart(2) + Vector3(0, 0, .5); A.kit.vel = Vector3.ZERO
	sat.call(); await until(func() -> bool: sat.call(); return F.list[2].s == "warn", 3); check("the ground you stand on glows", F.list[2].s == "warn"); var t := await until(func() -> bool: sat.call(); return F.list[2].s == "falls", 4); check("  and then it is struck out of the sky", t > .9 and F.list[2].s == "falls", "%.2f s" % t); A.kit.hearts = 99; await until(func() -> bool: return A.kit.state == A.kit.FREE, 3); check("  if you stay, you go down with it", A.ground(A.kit.pos) >= 0 and F.at(A.kit.pos) != 2, F.at(A.kit.pos)); b.set_meta("only", "none"); check("  never more than two at once", F.missing() <= 2); t = await until(func() -> bool: b.cool = 99; return F.list[2].s == "", 14); check("  after a while it comes back", t > 4 and t < 11, "%.1f s" % t)
	b.set_meta("only", "rays"); b.cool = 0; b._begin_("walk"); await at_(b, "rays"); A.kit.hearts = 99; A.kit.safe = 0; var q: Array = b._ray(3); A.kit.pos = A.back_on((q[0] as Vector3).lerp(q[1], .3), .3); go(.2); check("the rays are thin at first", A.kit.hearts == 99); await at_(b, "rays", 1); go(.3); q = b._ray(3); var on_: Vector3 = (q[0] as Vector3).lerp(q[1], .3); A.kit.pos = on_ if A.ground(on_) >= 0 else F.heart(0); A.kit.safe = 0; go(.05); check("  and then they burn", A.kit.hearts < 99 or A.off_line(A.kit.pos, q[0], q[1]) > .7, A.kit.hearts); b.set_meta("only", "none"); await at_(b, "walk", 0, 9); check("  and go out", b.walls().is_empty() and not b.rays[0].visible or b.ray_k <= 0)
	b.set_meta("only", "rings"); b.cool = 0; await at_(b, "rings", 1); A.kit.safe = 9; go(.4); check("rings of light, each with a way through", A.shots.theirs.size() > 40, A.shots.theirs.size()); b.set_meta("only", "none"); await at_(b, "walk", 0, 12); b.cool = 99
	for i in b.need + 1: if b.act != "fallen": b.core.hurt(4, "shot", b.core.pos + Vector3(5, 0, 2), "kit"); b.core.hurt(4, "shot", b.core.pos + Vector3(-5, 0, 2), "echo"); go(.2)
	check("hit the sun from both sides and it goes out for a moment", b.act == "fallen", b.act); await at_(b, "walk", 0, 9); b.hp = 1; A.kit.hearts = 1; b.hurt(500, "loaded", A.kit.pos, "kit"); check("he can be beaten", b.act == "dying"); A.kit.state = A.kit.FALL; A.kit.st = 0; go(1.0); check("  and falling off while he dies costs nothing", A.kit.hearts == 1 and A.kit.state != A.kit.DOWN, A.kit.hearts)
	await until(func() -> bool: return A.boss == null, 6); check("  the storm clears", A.boss == null and A.world.dawn and A.shots.theirs.is_empty()); t = await until(func() -> bool: return F.whole, 9); check("  the floor closes again", F.whole and A.ground(A.home) == 0 and F.list.all(func(s: Dictionary) -> bool: return s.node.position == Vector3.ZERO), "%.1f s" % t)
	var light: int = A.purse.light; await until(func() -> bool: return A.loot.waiting().size() > 0, 6); check("  no cards any more, a chest of Light", A.loot.waiting().size() == 1 and not A.cards.open and A.loot.waiting()[0].what == "light"); A.kit.pos = A.loot.waiting()[0].at + Vector3(0, 0, .6); A.kit.vel = Vector3.ZERO; await until(func() -> bool: return A.flight.pads.size() > 0, 8); check("  and the pad home", A.flight.pads.size() == 1 and A.run_.won()); go(2.0); check("  with a lot of Light in it", A.purse.light - light > 60, A.purse.light - light); A.kit.pos = A.flight.pads[0].at; A.kit.vel = Vector3.ZERO; await until(func() -> bool: A.world.work(9.0); return A.mode == "home" and not A.flight.busy(), 12); check("  you made it", A.mode == "home" and A.purse.wins == 1 and A.roost.won, [A.mode, A.purse.wins])

func _mines() -> void:
	print("Vesper's mines"); var b := await boss_("mines", 5); await at_(b, "mines", 1); await until(func() -> bool: return b.alive_stones().size() == 4, 3); check("four mines come out", b.alive_stones().size() == 4, b.alive_stones().size()); b.set_meta("only", "none"); var early: int = A.kit.hearts; for i in 30: A.kit.safe = 0; A.kit.pos = b.stones[0].pos.lerp(b.stones[1].pos, .5); go(H)
	check("  the lightning between them comes after a warning", A.kit.hearts == early, A.kit.hearts); b.cool = 99; await until(func() -> bool: return b.quiet <= 0, 4); A.kit.hearts = 99; A.kit.safe = 0; A.kit.pos = b.stones[0].pos.lerp(b.stones[1].pos, .5); go(.3); check("  and then it hurts", A.kit.hearts == 98, A.kit.hearts)
	A.kit.hearts = 99; for i in 20: A.kit.safe = 0; A.kit.pos = b.stones[1].pos.lerp(b.stones[2].pos, .5); go(H)
	check("  the gap between two pairs is safe", A.kit.hearts == 99, A.kit.hearts); var was: Vector3 = b.stones[0].pos; go(1.0); check("  they go round", b.stones[0].pos.distance_to(was) > .8, b.stones[0].pos.distance_to(was)); check("  and stay on the court", b.alive_stones().all(func(c: Node3D) -> bool: return A.ground(c.pos) >= 0))
	stand(0, 11); go(.1); var hp: float = b.hp; b.stones[1].hurt(9999, "loaded", A.kit.pos, "kit"); check("a mine can be broken", b.alive_stones().size() == 3); check("  its lightning hits Vesper", hp - b.hp > b.full * .008, hp - b.hp); A.kit.hearts = 99; A.kit.safe = 0; A.kit.pos = b.stones[0].pos.lerp(b.stones[1].pos, .5); go(.1); check("  and that wall is gone", A.kit.hearts == 99, A.kit.hearts); stand(0, 11)
	for c: Node3D in b.alive_stones(): c.hurt(9999, "loaded", A.kit.pos, "kit"); go(.1)
	go(.3); check("all of them broken, and the bell rings", b.act == "fallen", b.act); await at_(b, "walk"); b.cool = 0; b.set_meta("only", "mines"); await at_(b, "mines", 1); await until(func() -> bool: return b.alive_stones().size() == 4, 3); b.set_meta("only", "none"); b.cool = 99; var t := await until(func() -> bool: b.cool = 99; return b.alive_stones().is_empty(), 16); check("leave them, and after a while they go out", t > 8.0 and t < 14.0 and b.act == "walk", "%.1f s" % t)

func _storm() -> void:
	print("Vesper, the storm set free"); var b := await boss_("none", 5); b.cool = 99; check("no lightning from the sky yet", b.bolts.is_empty()); b.hp = b.full * .5 - 1; await at_(b, "burst", 5); check("below half, the glass bursts", b.angry and b.rig.bare); check("  and that does not hurt", A.kit.hearts == 99, A.kit.hearts); await at_(b, "walk"); b.cool = 99; go(.2); check("  now its heart hangs free", b.core.on, b.core.mid); b.cool = 99
	A.kit.hearts = 99; A.kit.safe = 0; stand(0, 6); await until(func() -> bool: b.cool = 99; stand(0, 6); return b.bolts.size() > 0, 4); check("lightning marks the floor first", b.bolts.size() > 0 and A.kit.hearts == 99); var t := await until(func() -> bool: b.cool = 99; stand(0, 6); return A.kit.hearts < 99, 6); check("  and strikes whoever stays", t > .6 and A.kit.hearts == 98, "%.2f s" % t)
	var pud := 0; for i in 400: b.cool = 99; A.kit.safe = 1; var n_: int = b.bolts.size(); go(H); if b.bolts.size() > n_: var p: Vector3 = b.bolts[-1][0] - A.home; if A.world.Level.PUDDLES.any(func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.y - p.z).length() < .1): pud += 1
	check("  every other one goes into a puddle", pud >= 2, pud); b.set_meta("only", "sting"); b.cool = 0; await at_(b, "sting", 2); check("five arms at once now", b.order_.size() == 5, b.order_.size()); await at_(b, "walk"); b.set_meta("only", "mines"); b.cool = 0; await at_(b, "mines", 1); await until(func() -> bool: return b.alive_stones().size() == 6, 3); check("  and six mines", b.alive_stones().size() == 6, b.alive_stones().size())
	var walls: int = A.blocks.size(); var light: int = A.loot.waiting().size(); A.kit.hearts = 99; b.hp = 1; b.hurt(500, "loaded", A.kit.pos, "kit"); check("it can be beaten", b.act == "dying", b.act); await until(func() -> bool: return A.boss == null, 5); check("  and leaves nothing behind", A.boss == null and A.blocks.size() == walls - 1 and A.shots.theirs.is_empty(), [A.blocks.size(), walls]); await until(func() -> bool: return A.cards.open, 8); use_card(); go(.6); check("  a card, and then a chest", A.run_.phase != "fight" and A.loot.waiting().size() > light, A.run_.phase)
	b = await boss_("spiral", 5); await at_(b, "spiral", 1); A.kit.hearts = 1; A.kit.safe = 0; A.kit.hurt(b.pos); go(1.6); go(.1, {"fire_p": 1, "fire": true}); await until(func() -> bool: return A.mode == "home" and not A.flight.busy(), 8); check("if it beats you, you wake up at home without it", A.mode == "home" and A.boss == null and A.shots.theirs.is_empty(), A.mode)
	for s: String in ["nova", "twin", "slam", "after", "thread", "kick", "loaded"]: b = await boss_("sting", 5); b.hp = 1; b.hurt(9999, s, A.kit.pos, "kit"); await until(func() -> bool: return A.boss == null, 5); if A.boss != null: check("%s beats it" % s, false, b.act)

func _enraged() -> void:
	print("Tempest, enraged"); var b := await boss_("slam"); check("the crystals are not there yet", b.alive_stones().is_empty()); b.hp = b.full * .5 - 1; await at_(b, "burst", 2); check("below half, its armour bursts into six crystals", b.angry and b.alive_stones().size() == 6, b.alive_stones().size()); check("  and that does not hurt", A.kit.hearts == 99, A.kit.hearts)
	b.set_meta("only", "none"); await until(func() -> bool: b.cool = 99; return b.quiet <= 0 and b.act == "walk", 6); b.cool = 99; go(.5); A.kit.hearts = 99
	for i in 40: A.kit.safe = 0; A.kit.pos = b.stones[2].pos.lerp(b.stones[3].pos, .5); go(H)
	check("  you can stand in the gap", A.kit.hearts == 99, A.kit.hearts); A.kit.safe = 0; A.kit.pos = b.stones[0].pos.lerp(b.stones[1].pos, .5); go(.1); check("  the lightning hurts", A.kit.hearts == 98, A.kit.hearts); stand(0, 9)
	A.kit.hearts = 99; go(.1); var hp: float = b.hp; b.stones[1].hurt(9999, "loaded", A.kit.pos, "kit"); check("a crystal can be smashed", b.alive_stones().size() == 5); go(.8); check("  its pieces hit the beast", hp - b.hp > b.full * .03, hp - b.hp); A.kit.safe = 0; A.kit.pos = b.stones[0].pos.lerp(b.stones[2].pos, .5); go(.1); check("  and the gap is wider", A.kit.hearts == 99, A.kit.hearts); stand(0, 9)
	for c: Node3D in b.alive_stones(): c.hurt(9999, "loaded", A.kit.pos, "kit"); go(.1)
	go(.3); check("all of them gone, and it falls over", b.act == "fallen", b.act); await at_(b, "walk"); b.lost = 10; b.cool = 0; await at_(b, "gather"); check("later it calls new ones", b.act == "gather"); await until(func() -> bool: return b.alive_stones().size() == 6, 4); check("  six again", b.alive_stones().size() == 6)
	var walls: int = A.blocks.size(); var light: int = A.loot.waiting().size(); b.hp = 1; b.hips.hurt(500, "loaded", b.pos + Vector3(0, 0, -9), "kit"); check("it can be beaten", b.act == "dying", b.act); await until(func() -> bool: return A.boss == null, 5); check("  and leaves nothing behind", A.boss == null and A.blocks.size() == walls - 1 and A.shots.theirs.is_empty(), [A.blocks.size(), walls]); await until(func() -> bool: return A.cards.open, 8); use_card(); go(.6); check("  a card, and then a chest", A.run_.phase != "fight" and A.loot.waiting().size() > light and A.foes.all(func(o: Node3D) -> bool: return o.gone), [A.run_.phase, A.foes.size()])
	b = await boss_("cannons"); await at_(b, "cannons", 1); A.kit.hearts = 1; A.kit.safe = 0; A.kit.hurt(b.pos); go(1.6); go(.1, {"fire_p": 1, "fire": true}); await until(func() -> bool: return A.mode == "home" and not A.flight.busy(), 8); check("if it beats you, you wake up at home without it", A.mode == "home" and A.boss == null and A.shots.theirs.is_empty(), A.mode)
	fresh(); A.mode = "practice"; var kinds_: Array = []
	for i in 20:
		if A.boss != null: kinds_.append(A.boss.kind)
		if A.boss == null or A.boss.kind != "tempest": A.next_foe(); go(.02)
	check("the three guards can be practised too", kinds_.slice(0, 3) == ["bramble", "kasa", "tatsu"], kinds_)
	var twice := 0; for i in A.graves.size(): for j in i: if A.graves[i][0] == A.graves[j][0]: twice += 1
	check("nothing is ever deleted twice", twice == 0 and A.graves.size() > 8, [twice, A.graves.size()])
	check("you can practise against it", A.boss != null and A.boss.kind == "tempest"); A.next_foe(); go(.1); check("  and against Vesper", A.boss != null and A.boss.kind == "vesper"); A.boss.set_meta("only", "mines"); await until(func() -> bool: return A.boss.alive_stones().size() == 4, 9); A.boss.set_meta("only", "none"); go(3.0); check("  whose mines stay on the smaller island", A.boss.alive_stones().size() > 2 and A.boss.alive_stones().all(func(c: Node3D) -> bool: return A.ground(c.pos) >= 0), A.boss.alive_stones().size()); A.next_foe(); check("  and then the clouds take you to Aurelion", A.flight.busy()); await until(func() -> bool: A.world.work(9.0); return is_instance_valid(A.boss) and A.boss.kind == "aurelion", 9); check("  who has his own throne", A.world.here.has("pieces") and A.boss != null and A.mode == "practice", A.world.look); go(.5); A.next_foe(); await until(func() -> bool: return A.world.look == 0 and not A.flight.busy(), 9); go(.1); check("  and move on to the next one", A.boss == null and A.foes.any(func(o: Node3D) -> bool: return o.live and not o.gone), A.foes.size())
	for s: String in ["nova", "twin", "slam", "after", "thread", "kick", "loaded"]: b = await boss_("slam"); b.hp = 1; b.hurt(9999, s, A.kit.pos, "kit"); await until(func() -> bool: return A.boss == null, 5); if A.boss != null: check("%s beats it" % s, false, b.act)
