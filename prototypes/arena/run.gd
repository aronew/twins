extends Node3D
## One run: six levels with home in between. A level is a handful of islands you fight on, with a choice of ways across, and a guard at the end.
## Three levels, then a big fight. Two more, then a bigger one. One more, then the last. Go down, and it starts over.

const Level := preload("res://level.gd"); const Fx := preload("res://fx.gd")
var A; var on := false; var n := 0; var plan := {}; var next := {}; var at := 0; var phase := ""; var seen: Array = []; var last_look := -1; var guards: Array = []; var fled := false; var clock := 0.0; var cards_got := 0; var fixed := -1   # fixed: always the same level, for checks

func setup(arena) -> void: A = arena
func hard() -> int: return maxi(0, n - 1) if on else 0
func node() -> Dictionary: return plan.nodes[at]
func name_() -> String: return A.world.LOOKS[plan.look].name
func alive() -> int: return A.foes.filter(func(o: Node3D) -> bool: return not o.gone).size()

## A new run: nothing in your hands.
func fresh() -> void:
	on = true; n = 0; last_look = -1; taught.clear(); clock = 0; cards_got = 0; A.deck.empty(false); A.guns = ["spark", "spark"]; A.styles = []; A.purse.new_run(); A.kills = 0; A.fight = 0; A.promise = ""; A.meter = A.T.v.twin_need * .5

## Which place comes next. A run can begin anywhere. All places come in a shuffled order before any comes back, and never the same twice in a row.
var bag: Array = []; var first := -1   # the place the next run begins in. Once, then it is a surprise again
func _look() -> int:
	var all: Array = A.world.FIELDS
	if fixed >= 0: var f: int = all[fixed % all.size()]; return f if f != last_look else all[(fixed + 1) % all.size()]
	if bag.is_empty() or not on: bag = all.duplicate(); bag.shuffle(); if bag[-1] == last_look: bag.push_front(bag.pop_back())
	if first >= 0 and not on: bag.erase(first); bag.push_back(first); first = -1
	return bag.pop_back()

## Draw the next level and start building it. Never the same colours twice in a row.
func prepare() -> void:
	var look := _look(); next = Level.make(randi() if fixed < 0 else fixed, (n if on else 0) + 1, look); A.world.begin(next)

## Behind the clouds: the next level takes the place of home.
func enter() -> void:
	if not on: fresh()
	A.roost.leave(); n += 1; plan = next; last_look = plan.look; A.mode = "fight"; A.world.show_level(); seen = []; _stand(0); phase = ""; A.between = true; A.kit.reset(A.home); A.cards.show_held()
	A.flight.title = name_(); A.flight.under = "Level %d of %d" % [n, Level.LAST]

## Feet on the ground.
func landed() -> void: phase = "landing"; A.clear_t = .85
func _begin_level() -> void:
	phase = ""
	if A.styles.is_empty(): A.cards.styles("How will Echo fight?", _begin_level); return
	if A.deck.supers.is_empty(): A.cards.deal(A.deck.offer(), "Choose your super", _head_start)
	else: ways()
func _head_start() -> void:
	if n == 1 and A.purse.has("start"): A.cards.deal(A.deck.offer(), "Your head start", ways)
	else: ways()

func _stand(i: int) -> void: at = i; seen.append(i); A.world.enter(node().area)

## Open every way out of this island.
func ways() -> void:
	phase = "ways"; var list: Array = []; var groups: Array = A.deck.groups()
	for l: int in node().out:
		var e: Dictionary = plan.links[l]; var to: Dictionary = plan.nodes[e.b]; var group: String = "Gate" if to.kind == "gate" else {"card": groups[list.size() % groups.size()], "gun": "Gun", "gems": "Gems", "light": "Light", "heal": "Heal"}[to.prize]
		list.append({"kind": e.kind, "dir": Vector3(e.dir.x, 0, e.dir.y), "area": to.area, "group": group, "node": to.i, "link": e})
	A.rides.open_ways(list)

## Across. The fight starts.
func arrive(i: int) -> void:
	at = i; seen.append(i); phase = "fight"; A.between = false; A.fight += 1; A.wave = 0; A.wave_wait = .55; guards.clear()
	for f in A.foes: A._bury(f)
	A.foes.clear(); if node().kind == "gate" and node().waves.size(): A.hud.say("The way out is guarded")

## Straight into a fight, for checks.
func jump(i: int) -> void: A.rides.clear(); A.path.clear(); seen.append(i); A.world.enter(plan.nodes[i].area); A.kit.reset(A.world.push_clear(node_area(i), A.home)); arrive(i)
func node_area(i: int) -> Dictionary: return plan.nodes[i].area

func step(dt: float) -> void:
	if A.kit.state == A.kit.DOWN or A.flight.busy(): return
	clock += dt
	if phase == "landing":
		A.clear_t -= dt; if A.clear_t <= 0: _begin_level()
		return
	if phase == "clear":
		A.clear_t -= dt; if A.clear_t <= 0 and (not is_instance_valid(A.sections) or A.sections.whole): phase = "prize"; _prize()
		return
	if phase != "fight": return
	var many := alive(); var waves: Array = node().waves
	if A.wave_wait > 0:
		A.wave_wait -= dt
		if A.wave_wait <= 0: _next(waves)
	elif A.wave >= waves.size() and (guards.size() or node().kind != "gate"):
		if many == 0: _clear()
		elif guards.size() and guards.all(func(g: Variant) -> bool: return not is_instance_valid(g) or g.gone): for f in A.foes: if not f.gone: f.waiting_no_more(); f.hurt(9999, "nova", f.pos, "bowl")   # the small ones go with the last guard
	elif A.wave < waves.size() and many <= maxi(1, int(A._wave_size * .2)) or A.wave >= waves.size() and many == 0: A.wave_wait = .5 if A.wave < waves.size() else 1.1

func _next(waves: Array) -> void:
	A.wave += 1
	if A.wave > waves.size(): _guards(); return
	var list: Array = waves[A.wave - 1].duplicate(); if A.quick(): for i in roundi(list.size() * float(A.T.v.more)): list.append("mite" if i % 3 != 2 or n < 2 else "pop")   # a faster hero gets through them sooner: more small ones, not tougher ones
	A._wave_size = list.size(); A.sfx.play("warn", 1.0, .6)
	for k: String in list: A.spawn(k, _spot(k))

## Somewhere on this island, not on top of you, and not inside anything. Never the same twice.
func _spot(kind: String, room := .8) -> Vector3:
	var out: Vector3 = A.home
	for tries in 60:
		var i := 0 if randf() < .86 or kind == "shell" or A.wave <= 1 else randi_range(0, A.islands.size() - 1); var b: Rect2 = A.boxes[i]; var p := Vector2(randf_range(b.position.x, b.end.x), randf_range(b.position.y, b.end.y))
		if not Level.inside(A.islands[i], p, room): continue
		var v := Vector3(p.x, 0, p.y); if v.distance_to(A.kit.pos) < (5.0 if kind != "reed" else 8.5 - tries * .08) or A.push_out(v, 1.2).distance_to(v) > .01: continue
		out = v; break
	return out

## Whoever guards the way out. They make their own entrance.
func _guards() -> void:
	var who: String = node().guards[0]; A.sfx.play("nova", .8, .6); A.kick(Vector3(0, 0, .4)); A.shots.theirs.clear(); var off := {"tempest": -4.4, "vesper": -7.6, "aurelion": -13.7}
	var at_: Vector3 = A.home + Vector3(0, 0, off.get(who, -2.5)); if Level.GUARD.has(n): at_ = A.back_on(A.push_out(at_, 2.2), 2.2)
	guards = [A.spawn(who, at_, false, false, 1.0)]; A._wave_size = 1

func last_one() -> bool: return phase == "fight" and A.wave >= node().waves.size() and (node().kind != "gate" or guards.size() > 0) and alive() == 0

func _clear() -> void:
	phase = "clear"; A.clear_t = 1.3 if not last() else 3.6; A.between = true; A.sfx.play("wave"); A.shots.theirs.clear()
	if last(): A.hud.say("The storm is over", "The islands are free")
	else: A.hud.say("Island clear" if node().kind != "gate" else "The way out is open")
## The very end: he is gone, and the floor has found itself again.
func last() -> bool: return n >= Level.LAST and node().kind == "gate"

func _prize() -> void:
	var g: Dictionary = node(); var spot: Vector3 = A.push_out(A.home + Vector3(0, 0, 1.5), 1.4)
	if last(): A.loot.put(A.push_out(A.home + Vector3(0, 0, 5.4), 1.2), "light", true, 10.0, _way_home)   # cards would be no use any more: this one pays in Light
	elif g.kind == "gate" and Level.BOSS.has(n) and not taught.has(n): taught.append(n); A.cards.styles("Echo learns another way to fight", _prize)
	elif g.kind == "gate": A.cards.deal(A.deck.offer(), "Pick a card", func() -> void: cards_got += 1; A.loot.put(A.push_out(A.home + Vector3(0, 0, 4.6), 1.2), "light", true, 4.0 if Level.BOSS.has(n) else 2.4, _way_home))
	elif g.prize == "gun": A.cards.guns(ways)
	elif g.prize == "card": A.cards.deal(A.deck.offer(A.promise), "Pick a card", func() -> void: cards_got += 1; ways())
	else: A.loot.put(spot, g.prize, true, 1.0, ways)

## The giant pad. The things in the way sink, so there is room for it.
func _way_home() -> void: phase = "home"; A.flight.pad(A.push_out(A.home + Vector3(0, 0, -1.5), 3.4), A.roost.enter.bind(false), A.roost.landed)

var taught: Array = []   # the bosses Echo has learnt from
func won() -> bool: return on and n >= Level.LAST and phase == "home"

## Down. Everything you carried is gone; what you paid for at home is not.
func over() -> void: on = false; phase = ""; A.purse.best = maxi(A.purse.best, n); A.purse.lost()
