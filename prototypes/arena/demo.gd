extends Node
## Performs the moves for a clip. godot --path . --fixed-fps 60 --write-movie out.avi res://demo.tscn
## -- --part combos      only one part        -- --stills folder 12      a picture every 12 frames

const Arena := preload("res://arena.gd"); const T := preload("res://tune.gd")
var A; var folder := ""; var every := 12; var n := 0; var only := ""; var first := 0; var last := 99999

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--stills": folder = a[i + 1]; every = int(a[i + 2])
		if a[i] == "--part": only = a[i + 1]
		if a[i] == "--of": part2 = a[i + 1]
		if a[i] == "--only": first = int(a[i + 1]); last = int(a[i + 2])   # stills from this frame to that one
	T.v = T.fresh(); A = Arena.new(); A.auto = false; add_child(A); T.v = T.fresh(); A.paused = false; A.hud.menu = false; A.hud.plain = true; A.sfx.volume = .8
	for p: String in ["echo", "nova", "star", "wind", "ice", "combos", "slam", "meteor", "dance", "bounce", "thread", "tag", "twin", "cards", "pad", "zip", "ray", "pics", "places", "ruins", "danger", "home", "look", "launch", "stones", "chests", "bramble", "kasa", "tatsu", "row", "pop", "mole", "reed", "bell", "kite", "jelly", "hound", "toad", "prism", "tempest", "enraged", "fight", "guns", "family"]:
		if only == "" and not p in ["pics", "places", "danger", "look", "chests", "row", "guns", "family"] or only == p: seed(5); A.hud.caption = {"echo": "Echo fights", "nova": "Super", "star": "Twinstar", "wind": "Cyclone", "ice": "Crystalfall", "combos": "Gun and blade", "slam": "Slam and gun-cut", "meteor": "Meteor", "dance": "Blade Dance", "bounce": "Ricochet", "thread": "Thread", "tag": "Relay", "twin": "Twin Strike", "cards": "Pick a card", "pad": "Jump pad", "zip": "Zipline", "ruins": "Crimson Ruins", "danger": "Danger", "ray": "Sky ray", "pics": "", "places": "", "row": "", "pop": "Pop Spore", "mole": "Burrower", "reed": "Reed Sniper", "bell": "Bell Monk", "kite": "Paper Kite", "jelly": "Lantern Jelly", "hound": "Cog Hounds", "toad": "Kettle Toad", "prism": "Prism Eye", "tempest": "Tempest, the Skybreaker", "enraged": "Tempest, enraged", "fight": "A real fight, played by a bot"}.get(p, ""); await call("_" + p)
	get_tree().quit()

var look := 0
func stage(style: String, at := Vector3.ZERO) -> void:
	A._wipe(); A.mode = "test"; A.deck.held.clear(); A.deck.supers = [look]; A.cards.close(); A.cards.show_held(); A.style = style; A.kit.reset(at); A.kit.safe = 0; A.kit.aim = Vector3.RIGHT; A._camera(0, true); A.hud.says.clear(); A.chain = 0; A.kit.rig.swing = ""

func foe(kind: String, x: float, z := 0.0, more := 1.0) -> Node3D:
	var f: Node3D = A.spawn(kind, Vector3(x, 0, z), true); f.state = f.MOVE; f.visible = true; f.full *= more; f.hp = f.full; return f

func go(sec: float, what := {}) -> void:
	for i in maxi(1, roundi(sec * 60)):
		var it: Dictionary = Arena.nothing(); var t: Variant = what.get("at", null); var at: Vector3 = A.kit.pos + A.kit.aim * 5
		if t is Node3D and is_instance_valid(t): at = t.pos
		elif t is Vector3: at = t
		it.aim_at = Vector3(at.x, .6, at.z); var a: Vector3 = at - A.kit.pos; a.y = 0; it.aim = a.normalized() if a.length() > .3 else A.kit.aim
		it.move = what.get("move", Vector3.ZERO); it.fire = what.get("fire", false); it.blade = what.get("blade", false); it.use = what.get("use", false)
		if i == 0: for k: String in ["fire_p", "blade_p", "dash_p", "swap_p", "twin_p", "nova_p", "flask_p", "use_p"]: it[k] = what.has(k)
		if folder != "": RenderingServer.render_loop_enabled = n % every == 0 and n >= first and n <= last   # stills: draw only the frames that are kept. Needs --fixed-fps; remove it if the game ever uses GPU particles
		A.run(1.0 / 60, it); await get_tree().process_frame
		if folder != "" and n % every == 0 and n >= first and n <= last: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [folder, n], .9)
		n += 1

func cut(at: Variant, k := 1, gap := .165) -> void:
	for i in k: await go(gap * .5, {"blade_p": 1, "blade": true, "at": at}); await go(gap * .5, {"at": at})

## One dash each, then hands off, so you can see what Echo does alone.
func _echo() -> void:
	stage("dance", Vector3(-6.5, 0, 1.8)); for q: Array in [["mite", -3.4, .4], ["mite", -2.4, -1.4], ["beetle", .2, .6], ["mite", 1.4, -1.8], ["mite", 2.8, .9], ["beetle", 4.4, -1.0]]: foe(q[0], q[1], q[2])
	await go(.15, {"dash_p": 1, "move": Vector3(.3, 0, 1)}); await go(1.7, {"at": Vector3(0, 0, 0)})
	stage("cross", Vector3(-6, 0, 1.0)); var f := foe("beetle", 1.4, 0, 3); foe("mite", 2.4, 1.8); foe("mite", 3.0, -1.6)
	await go(.2, {"fire": true, "at": f}); await go(.15, {"dash_p": 1, "move": Vector3(.5, 0, 1), "fire": true, "at": f}); await go(1.5, {"fire": true, "at": f, "move": Vector3(.5, 0, -.6)})

func _star() -> void: look = 0; await _nova()
func _wind() -> void: look = 1; await _nova()
func _ice() -> void: look = 2; await _nova()
func _nova() -> void:
	stage("dance", Vector3(-4, 0, 1.4)); for q: Array in [["beetle", 1.4, -.8], ["mite", .4, .9], ["mite", 2.6, .8], ["mite", 3.2, -1.2], ["beetle", 3.4, .4], ["mite", 1.6, -2.6], ["mite", 2.2, 2.0], ["shell", 4.8, -.8]]: foe(q[0], q[1], q[2])
	A.meter = T.v.twin_need * .5; await go(.25, {"move": Vector3(1, 0, -.2), "at": Vector3(2, 0, 0)}); await go(1.0, {"nova_p": 1, "at": Vector3(2.2, 0, -.2)}); await go(1.7, {"at": Vector3(3, 0, 0)})

## Shoot on the run, dash in, three cuts, follow it up, three cuts in the air, smash it into its friends, keep going.
func _combos() -> void:
	stage("cross", Vector3(-7, 0, 1.6)); var f := foe("beetle", -.4, .2, 2.6); foe("beetle", 3.4, -.6); foe("mite", 3.0, 1.2, 1.4); foe("mite", 4.6, .8); var g := foe("mite", 4.2, -2.2); foe("mite", 5.6, -1.4)
	await go(.62, {"fire": true, "at": f, "move": Vector3(.5, 0, -1).normalized()}); await go(.40, {"fire": true, "at": f, "move": Vector3(1, 0, .3).normalized()})
	await go(.13, {"dash_p": 1, "move": Vector3(1, 0, .1), "at": f}); await cut(f, 3); await cut(f, 4, .19); await go(.10, {"at": Vector3(9, 0, -1)})
	await go(.16, {"dash_p": 1, "blade_p": 1, "move": Vector3(1, 0, -.35), "at": g}); await cut(g, 3); await go(.55, {"at": g, "move": Vector3(-.5, 0, .5)})

func _slam() -> void:
	stage("cross", Vector3(-4, 0, .6)); for q: Array in [[1.4, -1.0], [2.4, .6], [3.2, -.8], [2.2, -2.0], [3.6, .6], [1.2, 1.4]]: foe("mite", q[0], q[1], 1.4)
	await go(.13, {"dash_p": 1, "move": Vector3.RIGHT, "at": Vector3(9, 0, 0)}); await go(.55, {"blade_p": 1, "blade": true, "at": Vector3(2.4, 0, -.2), "move": Vector3.RIGHT}); await go(.50, {"fire": true, "at": Vector3(6, 0, -.5), "move": Vector3(.3, 0, .6)})
	A._wipe(); var f := foe("beetle", 6.4, 1.0, 1.3); foe("mite", 7.6, -.6); await go(.13, {"dash_p": 1, "move": Vector3(1, 0, -.1), "at": f}); await cut(f, 2); await go(.42, {"fire_p": 1, "at": f, "move": Vector3(-.4, 0, .3)})

func _meteor() -> void:
	stage("cross", Vector3(6.4, 0, -.8)); for q: Array in [[18.2, -3.4], [19.6, -4.6], [20.4, -2.8], [19.0, -2.0], [21.2, -4.0]]: foe("mite", q[0], q[1])
	await go(.22, {"move": Vector3(1, 0, -.1), "at": Vector3(20, 0, -3)}); await go(.13, {"dash_p": 1, "move": Vector3(1, 0, -.22), "at": Vector3(20, 0, -3)}); await go(.95, {"blade_p": 1, "at": Vector3(22, 0, -3.4)})

func _dance() -> void:
	stage("dance", Vector3(-6, 0, 1)); for q: Array in [[-2.2, .6, "beetle"], [-.6, .2, "mite"], [.6, 1.2, "beetle"], [2.2, -1.4, "beetle"], [1.0, -2.6, "mite"], [-.8, -3.0, "beetle"]]: foe(q[2], q[0], q[1], .55)
	for f: Node3D in A.foes: f.full = 220.0; f.hp = 60.0
	for f: Node3D in A.foes: f.hp = 105.0
	await go(.18, {"move": Vector3.RIGHT}); await go(.15, {"dash_p": 1, "blade_p": 1, "move": Vector3(1, 0, -.02)}); await go(.05); await go(.17, {"dash_p": 1, "blade_p": 1, "move": Vector3(.55, 0, -1)}); await go(.40, {"fire": true, "at": Vector3(2.2, 0, -1.4), "move": Vector3(-1, 0, -.35)}); await go(.17, {"dash_p": 1, "blade_p": 1, "move": Vector3(-1, 0, -.12)}); await go(1.25, {"swap_p": 1})

func _bounce() -> void:
	stage("bounce", Vector3(-3, 0, 1.6)); foe("beetle", -5, -1.6); foe("beetle", 3.2, -2.4); foe("mite", 0, -2.6); foe("mite", -6.5, 1.0); await go(.15, {"dash_p": 1, "move": Vector3(1, 0, .2)}); var e: Vector3 = A.echo.pos
	await go(.75, {"fire": true, "at": e, "move": Vector3(.35, 0, .6)}); await go(.75, {"fire": true, "at": e, "move": Vector3(-1, 0, .1)}); await go(.10, {"swap_p": 1, "at": Vector3(3.2, 0, -2.4)}); await go(.16, {"dash_p": 1, "blade_p": 1, "move": Vector3(1, 0, -.3), "at": Vector3(3.2, 0, -2.4)}); var l: Node3D = A.closest(Vector3(3.2, 0, -2.4), 5); if l: await cut(l, 3)
	await go(.35)

func _thread() -> void:
	stage("thread", Vector3(-4.6, 0, 2.2)); for q: Array in [[-1.4, .4, "beetle"], [-.2, -.9, "mite"], [1.0, .2, "beetle"], [.2, 1.1, "mite"], [1.6, -1.2, "mite"]]: foe(q[2], q[0], q[1], .75)
	await go(.15, {"dash_p": 1, "move": Vector3(1, 0, .15)}); await go(.30, {"move": Vector3(1, 0, -.35)}); await go(.42, {"move": Vector3(.25, 0, -1)}); await go(.28, {"swap_p": 1}); await go(.55, {"blade_p": 1, "blade": true, "at": Vector3(.2, 0, 0)}); await go(.4)

func _tag() -> void:
	stage("tag", Vector3(-4, 0, 1)); var f := foe("beetle", 2.6, .4, 4); foe("mite", 3.4, 1.8, 1.6); foe("mite", 1.6, -1.2, 1.6); await go(.15, {"dash_p": 1, "move": Vector3(1, 0, -.05)}); await cut(f)
	for i in 300:
		if not is_instance_valid(f) or A.echo.rally >= 8 and f.ball.get("to", "") == "kit" and f.ball.t > .10: break
		if f.ball.get("to", "") == "kit" and f.ball.t > maxf(.06, .16 - A.echo.rally * .012) and A.kit.cut_t < 0: await go(.017, {"blade_p": 1, "at": f})
		else: await go(.017, {"at": f})
	await go(.85, {"swap_p": 1})

func _twin() -> void:
	stage("cross", Vector3(0, 0, 1)); for q: Array in [[-4, -2.6, "beetle"], [3.6, -2.2, "beetle"], [-3.4, 3.0, "mite"], [4.4, 2.0, "shell"], [0, -4, "mite"], [-6, 0, "mite"], [6.4, -.4, "mite"]]: foe(q[2], q[0], q[1])
	A.meter = T.v.twin_need; await go(.35, {"fire": true, "at": Vector3(4, 0, 2), "move": Vector3(-1, 0, 0)}); await go(2.0, {"twin_p": 1})

## A bot plays a real wave, so you can see the pace with enemies that attack.
func _fight() -> void:
	stage("dance"); A.start_fight(); A.cards.t = 9; A.cards.pick(1); A.fight = 2; A.wave_wait = .05; A.kit.hearts = 3; A.meter = T.v.twin_need * .45; var bot := preload("res://bot.gd").new(); bot.A = A
	for i in 780: await go(1.0 / 60, bot.think(1.0 / 60))

## Every picture, three at a time. Only for looking at them.
func _pics() -> void:
	stage("dance"); A.mode = "fight"; var all: Array = A.deck.LIST.keys()
	for i in range(0, all.size(), 3): A.deck.supers = [0, 1, 2] if i > 2 else []; A.cards.deal(all.slice(i, i + 3), "Pick a card"); await go(1.2)

## The start of a run: three supers dealt, one chosen, and it lands in the corner.
func _cards() -> void:
	stage("dance"); A.start_fight(); await go(.75); await go(.35, {"move": Vector3.RIGHT}); await go(.1); await go(.5, {"move": Vector3.LEFT}); await go(.1); await go(.55, {"move": Vector3.LEFT}); await go(.9, {"fire_p": 1})

## Each place, from the middle, from its edges, and from far away. Only for looking at them.
func _places() -> void:
	for a in A.world.areas:
		stage("dance"); A.world.only(a); A.world.place(a, Vector2.ZERO); A.world.enter(a); A.world.tint = A.world.LOOKS[a.look].duplicate(); A.deck.supers = [0]
		foe("beetle", 2.4, .4); foe("mite", 3.4, -1.4); foe("shell", -2.6, -2.6); A.shots.foe_fire(Vector3(1.4, 0, 1.4), Vector3(-1, 0, .2), false); A.shots.foe_fire(Vector3(1.6, 0, -1.0), Vector3(-1, 0, -.2), true)
		await go(.2); A.kit.pos = Vector3(-7.4, 0, -6.2); A._camera(0, true); await go(.2); A.kit.pos = Vector3(7.6, 0, 5.6); A._camera(0, true); await go(.2); T.v.zoom = 92.0; A.kit.pos = Vector3(0, 0, 1); A._camera(0, true); await go(.2); T.v.zoom = 39.0

## Clear an island, then ride. The other way on is always a different one.
func _way(first_: Array, sec: float) -> void:
	stage("dance", Vector3(first_[2], 0, first_[3])); A.world.home(); A.rides.open([first_[0], first_[1]]); var bot := preload("res://bot.gd").new(); bot.A = A; bot.pick = 0; var over := 0.0
	for i in int(sec * 60):
		await go(1.0 / 60, bot.think(1.0 / 60)); if A.rides.list.is_empty(): over += 1.0 / 60
		if over > 1.1: break
func _pad() -> void: await _way(["pad", "zip", -1.5, -1.5], 9)
func _zip() -> void: await _way(["zip", "ray", -1.5, -1.5], 9)
func _ray() -> void: await _way(["ray", "pad", -1.5, -1.5], 16)

## The same fight on the red island, with a couple of cards in hand.
func _ruins() -> void:
	stage("dance"); A.start_fight(); A.cards.close(); A.world.home(); A.world.areas[0].node.visible = false; A.world.place(A.world.areas[1], Vector2.ZERO); A.world.enter(A.world.areas[1]); A.world.tint = A.world.LOOKS[1].duplicate()
	A.deck.supers = [2]; for id: String in ["wave", "again", "skip"]: A.deck.take(id)
	A.cards.show_held(); A.kit.reset(Vector3(-2, 0, 0)); A.fight = 2; A.wave = 0; A.wave_wait = .05; A.meter = T.v.twin_need * .7; var bot := preload("res://bot.gd").new(); bot.A = A
	for i in 780: await go(1.0 / 60, bot.think(1.0 / 60))

## Everything that can hurt you, on both grounds. Only for looking at.
func _danger() -> void:
	for i in 2:
		stage("dance"); A.world.only(A.world.areas[i]); A.world.place(A.world.areas[i], Vector2.ZERO); A.world.enter(A.world.areas[i]); A.world.tint = A.world.LOOKS[i].duplicate(); A.kit.pos = Vector3(-3.5, 0, 2.5); A._camera(0, true); A.fx.warn_circle(Vector3(1, 0, -1), 2.4, 1.2); A.fx.warn_lane(Vector3(-5, 0, -2), Vector3(1, 0, .4).normalized(), 5.0, 1.4, 1.2); foe("beetle", 3.0, 3.0)
		for j in 5: A.shots.foe_fire(Vector3(-3 + j * 1.2, 0, .8 + (j % 2)), Vector3(.05, 0, .02), j % 2 == 1)
		A.fx.pool(Vector3(-1, 0, 4), 1.4) if A.fx.has_method("pool") else null; await go(1.0); print("drawn: ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " triangles in ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " calls")

## Home, from every side. Only for looking at.
func at_home(light := 30, gems := 200) -> void:
	A.run_.on = false; A.run_.fixed = 4; A.hud.plain = false; A._wipe(); A.purse.light = light; A.purse.gems = gems; A.roost.enter(false); A.roost.landed(); A.world.tint = A.world.LOOKS[2].duplicate(); A.world.storm = 1.0; A._camera(0, true); A.flight.shown = 0; A.run_.on = false
func _look() -> void:
	at_home(); await go(.3)
	for p: Vector3 in [Vector3(-16.8, 0, -5.6), Vector3(-13.6, 0, 13.4), Vector3(19.8, 0, 8.2), Vector3(10.6, 0, -11.6)]: A.kit.pos = p; A._camera(0, true); await go(.3)

## Across the bridge, put Light into the flask, and buy something at the market.
func _home() -> void:
	at_home(46, 260); A.purse.paid = {"flask": 12}; A.roost._lay_out(); A.hud.plain = false
	await walk(Vector3(-9.0, 0, 5.4)); await walk(Vector3(-13.4, 0, 12.6)); await go(1.9, {"use": true, "use_p": 1}); await go(.9)

func walk(to: Vector3, sec := 4.0) -> void:
	for i in int(sec * 60):
		if A.kit.pos.distance_to(to) < .5: break
		await go(1.0 / 60, {"move": (to - A.kit.pos).normalized(), "at": A.kit.pos + (to - A.kit.pos).normalized() * 5})

## Up from home, through the clouds, and down on a new level.
func _launch() -> void:
	at_home(); A.kit.pos = Vector3(0, 0, 3.4); await walk(Vector3(0, 0, .6)); await go(5.6)

## Onto the stones and across.
func _stones() -> void:
	A.hud.plain = false; A.run_.fixed = 11; A.start_fight(); A.cards.t = 9; A.cards.pick(1); var bot := preload("res://bot.gd").new(); bot.A = A
	for i in 600: await go(1.0 / 60, bot.think(1.0 / 60))

## Every island of a level, from its middle, and the whole of it from far away. Only for looking at.
func _chests() -> void:
	A.hud.plain = false
	for s in 2:
		A.run_.fixed = 20 + s; A.start_fight(); A.cards.close(); A.world.tint = A.world.LOOKS[s].duplicate(); A.run_.ways(); await go(1.2)
		for q: Dictionary in A.run_.plan.nodes.slice(1): A.path.clear(); A.rides.clear(); A.world.enter(q.area); A.run_.at = q.i; A.kit.reset(A.home + Vector3(0, 0, 3)); A.loot.clear(); A.loot.put(A.home, ["gems", "light", "heal"][q.i % 3], false); A._camera(0, true); await go(.2)

## Until something is true, or the time is up.
func till(sec: float, done: Callable, what := {}) -> bool:
	for i in int(sec * 60):
		if done.call(): return true
		await go(1.0 / 60, what)
	return false
func wild(kind: String, x: float, z := 0.0, wait := 0.0) -> Node3D: var f := foe(kind, x, z); f.idle = false; f.wait = wait; return f

## All of them side by side, from two sides.
func _row() -> void:
	stage("dance", Vector3(0, 0, 3.4)); T.v.zoom = 26.0; var i := 0; var list: Array = []
	for k: String in ["pop", "reed", "bell", "toad", "mole", "kite", "beetle", "mite"] if part2 != "late" else ["jelly", "hound", "hound", "prism"]: list.append(foe(k, -5.0 + i * 2.2, -1.0 + .8 * (i % 2))); i += 1
	A._camera(0, true); await go(.8); A.kit.pos = Vector3(0, 0, -3.6); A._camera(0, true); await go(1.0); T.v.zoom = 39.0

func _pop() -> void:
	stage("cross", Vector3(-4.2, 0, .6)); for q: Array in [["beetle", 2.4, -.6], ["mite", 3.2, 1.0], ["mite", 3.8, -1.6], ["mite", 1.6, -2.4], ["mite", 4.6, .2]]: foe(q[0], q[1], q[2])
	var f := wild("pop", .4, .8, 9); await till(1.2, func() -> bool: return f.pos.distance_to(A.kit.pos) < 2.2, {"at": f}); await cut(f, 1); await go(1.3, {"at": Vector3(3, 0, 0)})
	stage("cross", Vector3(-3, 0, .8)); var g := wild("pop", 1.0, .4); foe("pop", 2.6, -1.0); foe("pop", 4.0, .2); foe("beetle", 5.2, -.6); await till(2.5, func() -> bool: return g.state == g.WARN, {"at": g}); await go(.35, {"at": g, "move": Vector3(-.3, 0, .2)}); await go(.3, {"dash_p": 1, "move": Vector3(-1, 0, .4), "at": g}); await go(.9, {"at": g})
	stage("cross", Vector3(-4, 0, 1)); foe("pop", 1.0, -.4); foe("pop", 2.9, .3); foe("pop", 4.7, -.7); foe("shell", 6.4, 0); await go(1.6, {"fire": true, "at": Vector3(1.0, 0, -.4)})

func _mole() -> void:
	stage("cross", Vector3(-4, 0, 1)); var f := wild("mole", 3.6, -1.0, .1); await till(4.0, func() -> bool: return f.state == f.WARN, {"at": f}); await go(.75, {"at": f, "move": Vector3(-1, 0, .5).normalized()}); await go(.35, {"at": f}); await go(.12, {"dash_p": 1, "blade_p": 1, "move": (f.pos - A.kit.pos).normalized(), "at": f}); await cut(f, 3); await go(.4)
	stage("cross", Vector3(-3, 0, 1)); f = wild("mole", 2.6, .4, .1); foe("mite", 1.6, 2.6); await till(1.6, func() -> bool: return f.under and f.pos.distance_to(A.kit.pos) < 3.6, {"at": f}); await go(.5, {"dash_p": 1, "move": Vector3(1, 0, -.1), "swap_p": 1, "at": f}); A.kit.aim_at = f.pos; A.kit.start_slam(); await go(.6, {"at": f}); await go(.12, {"dash_p": 1, "blade_p": 1, "at": f, "move": Vector3(1, 0, 0)}); await cut(f, 3); await go(.4)

func _reed() -> void:
	stage("cross", Vector3(-6, 0, 1)); var f := wild("reed", 4.6, -1.2, .2); var b := func() -> bool: return A.shots.theirs.size() and A.shots.theirs[0][0].distance_to(A.kit.pos) < 3.6
	await till(3, b, {"at": f}); await go(.5, {"blade_p": 1, "at": f}); await go(.8, {"at": f})
	stage("cross", Vector3(-6, 0, 1)); f = wild("reed", 4.0, -1.2, .2); wild("reed", 3.0, 3.0, .7); await go(2.2, {"at": f, "move": Vector3(.4, 0, .9).normalized()})

func _bell() -> void:
	stage("cross", Vector3(-5, 0, 1.2)); var s := foe("beetle", .6, -.2, 2); var m := wild("bell", 5.0, -1.4, 9); m.cool = .1; foe("mite", 1.6, 2.0); await till(3, func() -> bool: return s.warded(), {"at": s}); await go(.7, {"fire": true, "at": s, "move": Vector3(.2, 0, -.5)})
	var c: Vector3 = (s.pos + m.pos) * .5; await go(.35, {"move": (Vector3(1.2, 0, 2.6) - A.kit.pos).normalized(), "at": c}); A.kit.pos = c + Vector3(-.6, 0, 2.6); A.kit.charges = 3; await go(.20, {"dash_p": 1, "move": Vector3(.2, 0, -1), "at": c}); await go(.35, {"at": s}); await go(.13, {"dash_p": 1, "blade_p": 1, "move": (s.pos - A.kit.pos).normalized(), "at": s}); await cut(s, 4); await go(.5, {"at": m})

func _kite() -> void:
	stage("cross", Vector3(-4, 0, 1)); var f := wild("kite", 3.0, -2.0, .4); await till(4, func() -> bool: return f.state == f.WARN, {"at": f}); await go(.5, {"at": f}); await go(.3, {"dash_p": 1, "move": f.facing.cross(Vector3.UP), "at": f}); await go(.35, {"at": f}); await go(1.8, {"fire": true, "at": f, "move": Vector3(.2, 0, .3)}); await go(.12, {"dash_p": 1, "blade_p": 1, "at": f, "move": (f.pos - A.kit.pos).normalized()}); await cut(f, 3); await go(.3)
	stage("cross", Vector3(-3, 0, 1)); f = wild("kite", 2.2, -.6, 9); foe("mite", 4.4, .2); foe("mite", 4.8, -1.4); foe("beetle", 5.6, -.4); await go(.7, {"at": f}); await go(.6, {"dash_p": 1, "blade_p": 1, "move": Vector3(f.pos.x - A.kit.pos.x, 0, f.pos.z - A.kit.pos.z).normalized(), "at": f}); await go(.6)

func _jelly() -> void:
	stage("cross", Vector3(-5, 0, 1.6)); var f := wild("jelly", 4.0, -1.4, .2); foe("mite", 5.6, -.2); foe("beetle", 5.9, -2.4); foe("mite", 3.6, -3.4); await till(4, func() -> bool: return A.shots.theirs.size() >= 15, {"at": f, "move": Vector3(.1, 0, .3)}); if A.shots.theirs.is_empty(): return
	var e: Array = A.shots.theirs.filter(func(o: Array) -> bool: return o[3] == 1)[0]; var d: Vector3 = e[0] + e[1] * .1 - A.kit.pos; d.y = 0; await go(.25, {"dash_p": 1, "blade_p": 1, "move": d.normalized(), "at": e[0]}); await go(1.1, {"at": f}); await go(.13, {"dash_p": 1, "blade_p": 1, "move": (f.pos - A.kit.pos).normalized(), "at": f}); await cut(f, 3); await go(.8)

func _hound() -> void:
	stage("cross", Vector3(0, 0, 1)); var f := wild("hound", 5.6, -.8, .6); var g := wild("hound", -4.6, -1.6, .6); await till(5, func() -> bool: return f.state == f.WARN or g.state == g.WARN, {"at": f}); await go(.76, {"at": f}); await go(.30, {"dash_p": 1, "move": f.facing.cross(Vector3.UP), "at": f}); await go(.30, {"at": f})
	await go(.13, {"dash_p": 1, "blade_p": 1, "move": (f.pos - A.kit.pos).normalized(), "at": f}); await cut(f, 4); await cut(g, 3); await go(.5)

func _toad() -> void:
	var lies := func() -> bool: return A.shots.bombs.list.any(func(b) -> bool: return b.s == 1 and b.pos.distance_to(A.kit.pos) < 3)
	stage("cross", Vector3(-3.4, 0, 1)); var f := wild("toad", 3.2, -1.0, .3); foe("mite", 2.0, .8); foe("mite", 4.4, .6); foe("beetle", 5.2, -.2); A.kit.safe = 99; await till(5, lies, {"at": f}); await go(.18, {"at": f}); await go(.9, {"blade_p": 1, "at": f}); await go(.12, {"dash_p": 1, "blade_p": 1, "move": (f.pos - A.kit.pos).normalized(), "at": f}); await cut(f, 4); await go(.9)
	stage("cross", Vector3(-3.4, 0, 1)); f = wild("toad", 3.2, -.6, .1); foe("mite", 4.6, 1.0); foe("mite", 4.8, -1.8); foe("beetle", 2.4, 1.0); foe("beetle", 5.4, -.4); f.hp = 60; await go(.7, {"at": f}); await till(1.6, func() -> bool: return f.gone, {"fire": true, "at": f}); await go(1.3, {"at": Vector3(4, 0, 0)})

func _prism() -> void:
	stage("cross", Vector3(-4.5, 0, 1)); var f := wild("prism", 4.0, -1.5, .4); foe("mite", -1.2, -2.6); foe("beetle", .4, 2.0); foe("mite", -1.4, 3.0); foe("mite", .2, -.4); await till(5, func() -> bool: return f.state == f.WARN, {"at": f}); var s := 1.0 if f.way < 0 else -1.0
	await go(1.1, {"at": f}); await go(1.4, {"at": f, "move": Vector3(0, 0, s)}); await go(.25, {"dash_p": 1, "move": Vector3(.5, 0, -s), "at": f}); await go(.9, {"at": f, "move": Vector3(1, 0, -.2)}); await go(.13, {"dash_p": 1, "blade_p": 1, "move": (f.pos - A.kit.pos).normalized(), "at": f}); await cut(f, 4); await go(.5)

## The guards, played by the bot on the last island of their level. Each shows all its attacks, loses half its health, and goes down.
func _gate(n: int, seed_: int) -> Node3D:
	stage("cross"); A.run_.fresh(); A.run_.n = n - 1; A.run_.fixed = seed_; A.run_.prepare(); A.world.work(99999.0); A.run_.enter(); A.run_.jump(A.run_.plan.nodes[-1].i); A.wave = A.run_.node().waves.size(); A.wave_wait = 0; A.run_._guards(); A.deck.supers = [0]; A.deck.held = ["stay", "dash"]; A.fam.recount(); A.hud.plain = false; A.kit.hearts = A.hearts_max(); bot = preload("res://bot.gd").new(); bot.A = A; return A.boss
func _duel(b: Node3D, list: Array) -> void:
	while b.act == "arrive": await go(1.0 / 60, {"at": b})
	for id: String in list.slice(0, -1): b.set_meta("only", id); b.hp = b.full * .9; await _bot(3, func() -> bool: return b.act == id); await _bot(12, func() -> bool: return b.act == "walk")
	b.hp = b.full * .52; await _bot(.3, func() -> bool: return false); b.hp = b.full * .49; b.cool = 9.0; await _bot(3.2, func() -> bool: return b.act == "burst"); await _bot(3.2, func() -> bool: return b.act == "walk"); b.set_meta("only", list[-1]); b.cool = .3; await _bot(5, func() -> bool: return b.act == list[-1]); await _bot(11, func() -> bool: return b.hot_core())
	b.hp = minf(b.hp, b.full * .10); A.meter = T.v.twin_need; await _bot(4, func() -> bool: return b.act == "dying"); if b.act != "dying": b.hp = 1; await _bot(3, func() -> bool: return b.act == "dying")
	await go(2.6, {"at": A.home})
func _bramble() -> void: await _duel(_gate(1, 0), ["stomp", "spin", "shake", "spin"])
func _kasa() -> void: await _duel(_gate(2, 1), ["draw", "crescents", "fall", "draw"])
func _tatsu() -> void: await _duel(_gate(4, 3), ["swoop", "coil", "storm", "swoop"])

## The boss, played by the bot. Its health is set along the way, so you see all of it in under a minute.
var bot: Object
func _court() -> Node3D:
	stage("cross"); A.run_.fresh(); A.run_.n = 2; A.run_.fixed = 6; A.run_.prepare(); A.world.work(99999.0); A.run_.enter(); A.run_.jump(A.run_.plan.nodes[-1].i); A.deck.supers = [0]; A.deck.held = ["stay", "dash"]; A.hud.plain = false; A.kit.hearts = A.hearts_max(); bot = preload("res://bot.gd").new(); bot.A = A
	while not is_instance_valid(A.boss): await go(1.0 / 60)
	return A.boss
func _bot(limit: float, cond: Callable) -> void:
	var t := 0.0
	while t < limit and not cond.call(): await go(1.0 / 60, bot.think(1.0 / 60)); t += 1.0 / 60
func _tempest() -> void:
	var b := await _court(); b.set_meta("only", "slam"); while b.act == "arrive": await go(1.0 / 60, {"at": b, "move": Vector3(.5, 0, .2) if b.leg == 3 else Vector3.ZERO})
	await _bot(9, func() -> bool: return b.act == "slam" and b.hot_core()); b.set_meta("only", "cannons"); await _bot(4, func() -> bool: return b.act == "walk")
	await _bot(9, func() -> bool: return b.act == "open"); await _bot(1.1, func() -> bool: return b.beaten); b.beaten = true; A.meter = T.v.twin_need; await _bot(3.4, func() -> bool: return b.act != "fallen" and b.act != "open")
func _enraged() -> void:
	var b := await _court(); b._begin_("walk"); b.pos = b.seat; b.shown = 1; b.hp = b.full * .505; b.bar = .505; A.kit.pos = b.pos + Vector3(2, 0, 8); b.set_meta("only", "slam"); b.cool = 9; await go(.2, {"at": b}); b.hp = b.full * .499; await _bot(3.2, func() -> bool: return b.act == "walk")
	b.set_meta("only", "cannons"); b.cool = .8; await _bot(9, func() -> bool: return b.act == "open"); b.set_meta("only", "slam"); await _bot(5, func() -> bool: return b.act == "slam"); await _bot(4, func() -> bool: return b.hot_core())
	b.hp = minf(b.hp, b.full * .05); A.meter = T.v.twin_need; await _bot(5, func() -> bool: return b.act == "dying"); if b.act != "dying": b.hp = 1; await _bot(3, func() -> bool: return b.act == "dying")
	await go(4.2, {"at": A.home})

## Every gun for two seconds: alone first, then with Echo out.
func _guns() -> void:
	for id: String in A.Armory.LIST:
		if part2 != "" and part2 != id: continue
		stage("cross", Vector3(-6, 0, 1.0)); A.guns = [id, id]; A.hud.caption = A.armory.name_(id); for q: Array in [["beetle", 1.2, .4], ["mite", 2.8, .1], ["mite", 4.4, -.4], ["beetle", 2.6, -2.6], ["mite", .6, 2.8]]: foe(q[0], q[1], q[2], 4)
		await go(.9, {"fire": true, "at": Vector3(1.2, 0, .4), "move": Vector3(0, 0, -.3)}); await go(.15, {"dash_p": 1, "move": Vector3(.3, 0, 1), "fire": true, "at": Vector3(1.2, 0, .4)}); await go(1.1, {"fire": true, "at": Vector3(1.2, 0, .4), "move": Vector3(.2, 0, -.4)})
	A.guns = ["spark", "spark"]
var part2 := ""

## One card at a time, in a crowd.
func _family() -> void:
	for id: String in A.deck.LIST:
		if part2 != id: continue
		stage("cross", Vector3(-5, 0, 1.0)); for q: Array in [["beetle", 1.2, .4], ["mite", 2.8, .1], ["mite", 4.0, -1.4], ["beetle", 2.6, -2.6], ["mite", .6, 2.8], ["mite", 3.6, 2.0]]: foe(q[0], q[1], q[2], 3 if not id in ["chain", "rain", "overload"] else .3 if id == "chain" else .5)
		var g: String = A.deck.LIST[id][0]
		for f: String in A.fam.PAIR.get(id, []): for o: String in A.deck.LIST: if A.deck.LIST[o][0] == f: A.deck.held.append(o); break
		A.deck.held.append(id); A.fam.recount(); A.hud.caption = A.deck.LIST[id][1]; var at := Vector3(2.0, 0, 0)
		if id in ["storm", "flood", "garden", "over", "cast", "perpetual"]: A.meter = T.v.twin_need; await go(1.5, {"nova_p": 1, "at": at}); await go(1.5, {"at": at, "fire": true}); continue
		await go(.7, {"fire": true, "at": at}); await go(.3, {"dash_p": 1, "move": Vector3(1, 0, .25), "fire": true, "at": at}); await go(.3, {"dash_p": 1, "move": Vector3(1, 0, -.5), "fire": true, "at": at}); await cut(at, 3); await go(1.2, {"fire": true, "at": at, "move": Vector3(-.4, 0, .2)})
