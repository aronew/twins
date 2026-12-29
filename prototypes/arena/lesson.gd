extends Node3D
## The first few minutes. One thing at a time, and you learn it by doing it: the next one comes when you have done this one. Nothing here can hurt you.
## It begins by itself for somebody who has never played, can be left at any moment, and can be had again from the start screen.

const Fx := preload("res://fx.gd")
## id, its name, what to do (words in brackets are keys, see keys.gd), a line underneath, and who is there to try it on
const STEPS := [
	["walk", "Run", "{walk} to run around", "", []],
	["fire", "Shoot", "{aim} to aim, hold {fire} to shoot", "Walking and shooting at the same time is what you do most.", [["mite", 5.0, -1.6], ["mite", 6.2, 1.2]]],
	["dash", "Dash", "{dash} to dash. Try three", "While you dash, nothing can hurt you. Keep running after it, and you sprint.", []],
	["echo", "Your twin", "{dash} past the enemy, and keep shooting it with {fire}", "Echo stays where your dash began, and shoots whoever you shoot.", [["beetle", 4.0, 0.0]]],
	["swap", "Swap", "{dash}, then {swap} to trade places with Echo", "Good for getting out of a corner.", [["beetle", 5.0, 0.0]]],
	["blade", "Blade", "Go close and press {blade} three times", "The third cut throws it into the air. Kills with the blade give you a dash back.", [["beetle", 3.6, 0.0]]],
	["dodge", "Dodge", "It flashes before it strikes. {dash} away, then finish it", "At the very last moment, a dodge makes your next hits critical.", [["beetle", 6.0, -1.0]]],
	["flask", "Drink", "Two hearts are gone. {flask} to drink, and wait a moment", "One flask for each level. It is full again whenever you come home.", []],
	["super", "Super", "Half a gold bar: {super} at them", "Everything you hit fills the bar at the bottom.", [["mite", 4.6, 0.0], ["mite", 5.6, 1.4], ["mite", 5.6, -1.4], ["beetle", 6.4, 0.2], ["mite", 7.0, 1.6]]],
	["twin", "Twin Strike", "A full gold bar: {twin}", "The two of you, through everybody you can see.", [["beetle", 4.6, 1.8], ["beetle", 5.4, -1.8], ["mite", -4.6, 1.6], ["mite", -5.2, -1.8], ["mite", 1.0, -5.0], ["shell", 6.8, .2]]],
	["leap", "Leap", "{dash} over the edge, to the island over there", "You cannot fall. If there is nowhere to land, you stop.", []],
	["pad", "Ready", "Stand on the compass", "It throws you home, up through the clouds. Every run begins there.", []],
]
var A; var on := false; var i := 0; var done := false; var t := 0.0; var n := 0.0; var was := {}; var said := 0.0; var goal := Vector3.ZERO; var ahead := Vector3.RIGHT; var gone_for := 0.0

func setup(arena) -> void: A = arena
func now() -> String: return STEPS[i][0] if on else ""

func start() -> void: A.flight.title = ""; A.flight.wake(_begin, _go.bind(0))
func _begin() -> void:
	on = true; i = 0; A.practice(); _empty(); A.deck.supers = [0]; A.styles = []; A.guns = ["spark", "spark"]; A.set_style("cross"); A.meter = 0; A.kit.reset(Vector3(-3.5, 0, 1.5)); A.kit.flasks = 1; A.cards.show_held(); A.flight.title = "First steps"; A.flight.under = "Nothing here can hurt you"
func _empty() -> void:
	for f: Node3D in A.foes: A._bury(f)
	A.foes.clear(); A.comebacks.clear(); A.shots.clear()

func _go(k: int) -> void:
	i = k; done = false; t = 0; n = 0; gone_for = 0; was = A.counts.duplicate(); was.echo_dealt = A.dealt.echo; was.dashes = A.dashes; if k == 0: was = {"dashes": A.dashes}
	_empty(); _bring()
	match now():
		"flask": A.kit.hearts = maxi(1, A.hearts_max() - 2); A.kit.flasks = 1
		"super": A.meter = float(A.T.v.twin_need) * float(A.T.v.nova_cost)
		"twin": A.meter = A.T.v.twin_need
		"leap": goal = _over_there()
		"pad": A.flight.pad(A.push_out(A.home + Vector3(1.0, 0, -.5), 3.4), _home, A.roost.landed)
func _bring() -> void:
	var to: Vector3 = A.home - A.kit.pos; to.y = 0; ahead = Vector3.RIGHT if to.length() < 3.0 or to.x > absf(to.z) else Vector3.LEFT if -to.x > absf(to.z) else Vector3(0, 0, signf(to.z))   # where there is room
	for q: Array in STEPS[i][4]:
		var at: Vector3 = A.kit.pos + ahead * q[1] + ahead.cross(Vector3.DOWN) * q[2]
		var f: Node3D = A.spawn(q[0], A.back_on(A.push_out(at, 1.0), 1.0), now() != "dodge"); f.live = now() == "dodge"; if now() in ["echo", "swap", "blade"]: f.full *= 2.0; f.hp = f.full
## The nearest island to leap to.
func _over_there() -> Vector3:
	var out: Vector3 = A.home; var d := 9e9
	for k in range(1, A.islands.size()): var m: Vector2 = A.middle(k); var p := Vector3(m.x, 0, m.y); if A.islands[k].size() and p.distance_to(A.home) < d: d = p.distance_to(A.home); out = p
	return out

## Where the camera should look: between you and what this is about, and a little up, under the words.
func look(want: Vector3) -> Vector3:
	var to: Vector3 = goal if now() == "leap" and not done else A.kit.pos; var here: Array = A.foes.filter(func(f: Node3D) -> bool: return not f.gone)
	if here.size():
		to = Vector3.ZERO
		for f: Node3D in here: to += f.pos / here.size()
	return want + (to - A.kit.pos).limit_length(9.0) * .40 + Vector3(1.3, 0, -1.3)

func _count(id: String) -> int: return A.counts.get(id, 0) - was.get(id, 0)
## How much of this one is done, 0 to 1.
func far() -> float:
	if done: return 1.0
	match now():
		"walk": return n / 9.0
		"fire": return 1.0 - A.foes.filter(func(f: Node3D) -> bool: return not f.gone).size() / 2.0
		"dash": return (A.dashes - int(was.dashes)) / 3.0
		"echo": return (A.dealt.echo - float(was.echo_dealt)) / 60.0
		"swap": return float(_count("style"))
		"blade": return float(_count("launch"))
		"dodge": return 1.0 if A.foes.is_empty() else 0.0
		"flask": return float(_count("flask"))
		"super": return float(_count("nova") > 0 and A.kit.state == A.kit.FREE)
		"twin": return float(_count("twin") > 0 and A.twin_t < 0)
		"leap": return float(A.ground(A.kit.pos) > 0 and A.kit.state == A.kit.FREE)
	return 0.0

func step(dt: float) -> void:
	if not on or A.flight.busy(): return
	t += dt
	if done:
		said -= dt; if said <= 0 and i + 1 < STEPS.size(): _go(i + 1)
		return
	if now() == "walk": n += Vector2(A.kit.vel.x, A.kit.vel.z).length() * dt
	if now() == "super" and _count("nova") == 0: A.meter = maxf(A.meter, float(A.T.v.twin_need) * float(A.T.v.nova_cost))   # wasted on something else? It is there again
	if now() == "twin" and _count("twin") == 0: A.meter = A.T.v.twin_need
	if far() >= 1.0: done = true; said = 1.0 if now() != "super" else 1.4; A.sfx.play("full", .9, 1.2); A.fx.ring(A.kit.pos, 2.6, Fx.GOLD, .35); return
	# somebody has to be there to try it on
	if STEPS[i][4].size() and now() != "fire" and A.foes.all(func(f: Node3D) -> bool: return f.gone): gone_for += dt; if gone_for > .9: gone_for = 0; _bring()

func _home() -> void: A.prefs.learn(); on = false; A.roost.enter(false); A.flight.under = "Stand on the big compass to begin your first run"
func leave() -> void: if on: A.prefs.learn(); on = false; A.flight.wake(func() -> void: A.roost.enter(false); A.flight.under = "Stand on the big compass to begin a run", A.roost.landed)
func stop() -> void: on = false
