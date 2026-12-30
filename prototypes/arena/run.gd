extends Node3D
## One run: six levels with home in between. A level is a handful of islands you fight on, with a choice of ways across, and a guard at the end.
## Three levels, then a big fight. Two more, then a bigger one. One more, then the last. Go down, and it starts over.

const Level := preload("res://level.gd"); const Fx := preload("res://fx.gd"); const Deck := preload("res://deck.gd"); const Armory := preload("res://armory.gd"); const Echo := preload("res://echo.gd"); const Purse := preload("res://purse.gd")
var A; var on := false; var n := 0; var plan := {}; var next := {}; var at := 0; var phase := ""; var seen: Array = []; var last_look := -1; var guards: Array = []; var fled := false; var clock := 0.0; var cards_got := 0; var fixed := -1   # fixed: always the same level, for checks

func setup(arena) -> void: A = arena
func hard() -> int: return maxi(0, n - 1) if on else 0
func node() -> Dictionary: return plan.nodes[at]
func name_() -> String: return A.world.LOOKS[plan.look].name
func alive() -> int: return A.foes.filter(func(o: Node3D) -> bool: return not o.gone).size()

## A new run: nothing in your hands.
func fresh() -> void:
	on = true; n = 0; last_look = -1; coming = {}; taught.clear(); clock = 0; cards_got = 0; A.deck.empty(false); A.guns = ["spark", "spark"]; A.styles = []; A.purse.new_run(); A.kills = 0; A.fight = 0; A.promise = ""; A.meter = A.T.v.twin_need * .5

## Which place comes next. A run can begin anywhere. All places come in a shuffled order before any comes back, and never the same twice in a row.
var bag: Array = []; var first := -1   # the place the next run begins in. Once, then it is a surprise again
func _look() -> int:
	var all: Array = A.world.FIELDS
	if fixed >= 0: var f: int = all[fixed % all.size()]; return f if f != last_look else all[(fixed + 1) % all.size()]
	if bag.is_empty() or not on: bag = all.duplicate(); bag.shuffle(); if bag[-1] == last_look: bag.push_front(bag.pop_back())
	if first >= 0 and not on: bag.erase(first); bag.push_back(first); first = -1
	return bag.pop_back()

## Draw the next level and start building it. Never the same colours twice in a row.
func prepare(same := false) -> void:
	if not (same and on): coming = {}
	settle(); next = Level.make(coming.seed, coming.n, coming.look); A.world.begin(next); if on and A.mode == "home": mark("home")
func settle() -> void:
	var to := (n if on else 0) + 1; if coming.get("n", 0) == to: return
	var look := _look(); coming = {"seed": randi() if fixed < 0 else fixed, "n": to, "look": look}
var coming := {}   # the level after this one: its number, how far along the run it is, and its place. The same three always build the same level

## Behind the clouds: the next level takes the place of home.
func enter() -> void:
	if not on: fresh()
	A.roost.leave(); n += 1; coming = {}; plan = next; last_look = plan.look; A.mode = "fight"; A.world.show_level(); seen = []; _stand(0); phase = ""; A.between = true; A.kit.reset(A.home); A.cards.show_held()
	A.flight.title = name_(); A.flight.under = "Level %d of %d" % [n, Level.LAST]

## Feet on the ground.
func landed() -> void: phase = "landing"; A.clear_t = .85; mark("land")
func _begin_level() -> void:
	phase = ""; mark("land")
	if A.styles.is_empty(): A.cards.styles("How will Echo fight?", _begin_level); return
	if A.deck.supers.is_empty(): A.cards.deal(fair("super", A.deck.offer), "Choose your super", _head_start)
	else: ways()
func _head_start() -> void:
	mark("head"); if n == 1 and A.purse.has("start"): A.cards.deal(fair("head", A.deck.offer), "Your head start", ways)
	else: ways()

func _stand(i: int) -> void: at = i; seen.append(i); A.world.enter(node().area)

## Open every way out of this island.
func ways() -> void:
	phase = "ways"; mark("ways"); var list: Array = []; var groups: Array = fair("ways", A.deck.groups)
	for l: int in node().out:
		var e: Dictionary = plan.links[l]; var to: Dictionary = plan.nodes[e.b]; var group: String = "Gate" if to.kind == "gate" else {"card": groups[list.size() % groups.size()], "gun": "Gun", "gems": "Gems", "light": "Light", "heal": "Heal"}[to.prize]
		list.append({"kind": e.kind, "dir": Vector3(e.dir.x, 0, e.dir.y), "area": to.area, "group": group, "node": to.i, "link": e})
	A.rides.open_ways(list)

## Across. The fight starts.
func arrive(i: int) -> void:
	at = i; if not i in seen: seen.append(i)
	phase = "fight"; A.between = false; mark("fight"); A.fight += 1; A.wave = 0; A.wave_wait = .55; guards.clear()
	for f in A.foes: A._bury(f)
	A.foes.clear(); if node().kind == "gate" and node().waves.size(): A.hud.say("The way out is guarded")

## Straight into a fight, for checks.
func jump(i: int) -> void: A.rides.clear(); A.path.clear(); seen.append(i); A.world.enter(plan.nodes[i].area); A.kit.reset(A.world.push_clear(node_area(i), A.home)); arrive(i)
func node_area(i: int) -> Dictionary: return plan.nodes[i].area

func step(dt: float) -> void:
	_keep(dt)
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
	phase = "clear"; mark("clear"); A.clear_t = 1.3 if not last() else 3.6; A.between = true; A.sfx.play("wave"); A.shots.theirs.clear()
	if last(): A.hud.say("The storm is over", "The islands are free")
	else: A.hud.say("Island clear" if node().kind != "gate" else "The way out is open")
## The very end: he is gone, and the floor has found itself again.
func last() -> bool: return n >= Level.LAST and node().kind == "gate"

func _prize() -> void:
	mark("clear"); var g: Dictionary = node(); var spot: Vector3 = A.push_out(A.home + Vector3(0, 0, 1.5), 1.4)
	if last(): A.loot.put(A.push_out(A.home + Vector3(0, 0, 5.4), 1.2), "light", true, 10.0, _way_home)   # cards would be no use any more: this one pays in Light
	elif g.kind == "gate" and Level.BOSS.has(n) and not taught.has(n): taught.append(n); A.cards.styles("Echo learns another way to fight", _prize)
	elif g.kind == "gate": A.cards.deal(fair("gate", A.deck.offer), "Pick a card", func() -> void: cards_got += 1; _chest())
	elif g.prize == "gun": A.cards.guns(ways)
	elif g.prize == "card": A.cards.deal(fair("card", A.deck.offer.bind(A.promise)), "Pick a card", func() -> void: cards_got += 1; ways())
	else: A.loot.put(spot, g.prize, true, 1.0, ways)

func _chest() -> void: mark("chest"); A.loot.put(A.push_out(A.home + Vector3(0, 0, 4.6), 1.2), "light", true, 4.0 if Level.BOSS.has(n) else 2.4, _way_home)
## The giant pad. The things in the way sink, so there is room for it.
func _way_home() -> void: phase = "home"; mark("pad"); A.flight.pad(A.push_out(A.home + Vector3(0, 0, -1.5), 3.4), A.roost.enter.bind(false), A.roost.landed)

var taught: Array = []   # the bosses Echo has learnt from
func won() -> bool: return on and n >= Level.LAST and phase == "home"

## Down. Everything you carried is gone; what you paid for at home is not.
func over() -> void: on = false; phase = ""; A.purse.best = maxi(A.purse.best, n); A.purse.lost()

# --- closing the game, and carrying on later

## Where you can start again: at home, on an island before its fight, or after it. In a fight you start that fight again, with the hearts and flasks you have left,
## and with what you had in your pockets when it began. So closing the game never saves you from anything, and never pays twice.
const STAGES := ["home", "land", "head", "ways", "fight", "clear", "chest", "pad"]
const CALM := ["ways", "clear", "pad"]   # nothing left to win twice here: what still flies to you counts
var stage := ""; var had := 0; var out := false; var nap := 0.0   # had: the Light you had then. out: you have left the island since

func mark(what: String) -> void: stage = what; out = false; had = A.purse.light; _write(pack())
func pack() -> Dictionary:
	var d := {"stage": stage, "n": n, "at": at, "seen": seen.duplicate(), "print": _print(plan), "held": A.deck.held.duplicate(), "supers": A.deck.supers.duplicate(), "meter": roundi(A.meter * 10) * .1, "guns": A.guns.duplicate(), "styles": A.styles.duplicate(), "style": A.style, "petals": A.fam.petals, "hearts": A.kit.hearts, "flasks": A.kit.flasks,
		"gems": A.purse.gems, "bought": A.purse.bought.duplicate(), "taught": taught.duplicate(), "bag": bag.duplicate(), "promise": A.promise, "cards": cards_got, "clock": roundi(clock), "kills": A.kills, "met": A.met.keys(), "more": A.purse.light - had}
	d.merge({"seed": coming.seed, "look": coming.look} if stage == "home" else {"seed": plan.seed, "look": plan.look}); return d
func _write(d: Dictionary) -> void: A.purse.run = d; A.purse.changed.emit()

## A few times a second: what has changed since. A run you went down in is never written.
func _keep(dt: float) -> void:
	nap -= dt; if nap > 0 or not on or A.purse.run.is_empty() or A.cards.open or A.kit.state == A.kit.DOWN: return
	nap = .25; var home_: bool = stage == "home"; if home_ != (A.mode == "home") or A.flight.busy(): return
	out = out or not home_ and (A.rides.busy() or A.ground(A.kit.pos) >= node().area.polys.size()); var r: Dictionary = A.purse.run
	if home_ or stage in CALM and not out:
		had = A.purse.light; var d := pack(); d.clock = r.get("clock", 0)
		if d != r: _write(d)
	else:
		var now := {"hearts": A.kit.hearts, "flasks": A.kit.flasks, "more": A.purse.light - had}
		if now.keys().any(func(k: String) -> bool: return now[k] != r.get(k)): r = r.duplicate(); r.merge(now, true); _write(r)

## The level the save was made in, in one number. If a later version of the game builds it differently, you begin that level from its first island.
static func _print(p: Dictionary) -> int: return hash(p.nodes.map(func(q: Dictionary) -> Array: return [q.kind, q.get("prize", ""), q.out, Vector2i(q.at)])) if p.has("nodes") else 0

## What the save says, once everything in it has been checked. Empty: there is no run to carry on with.
func saved(d: Dictionary = A.purse.run) -> Dictionary:
	var num := func(k: String, low: int, high: int) -> int: return clampi(int(d.get(k)), low, high) if d.get(k) is float or d.get(k) is int else low
	var all := func(k: String, good: Callable) -> Array: return (d.get(k) as Array).filter(good) if d.get(k) is Array else []
	if not d.get("stage") in STAGES or not (d.get("seed") is float or d.get("seed") is int): return {}
	var whole := func(x: Variant) -> bool: return x is float or x is int
	var q := {"stage": d.stage, "seed": int(d.seed), "n": num.call("n", 1, Level.LAST if d.stage != "home" else Level.LAST - 1), "look": num.call("look", 0, 99), "at": num.call("at", 0, 99), "print": int(d.print) if whole.call(d.get("print")) else 0, "meter": clampf(float(d.meter), 0, 100) if whole.call(d.get("meter")) else 0.0, "petals": num.call("petals", 0, 99), "hearts": num.call("hearts", 1, 99), "flasks": num.call("flasks", 0, 9), "gems": num.call("gems", 0, 99999), "cards": num.call("cards", 0, 999), "clock": num.call("clock", 0, 999999), "kills": num.call("kills", 0, 99999), "more": num.call("more", 0, 999)}
	if not q.look in A.world.FIELDS: return {}
	q.seen = all.call("seen", whole).map(func(x: Variant) -> int: return int(x)); q.taught = all.call("taught", whole).map(func(x: Variant) -> int: return int(x)); q.bag = all.call("bag", whole).map(func(x: Variant) -> int: return int(x)).filter(func(x: int) -> bool: return x in A.world.FIELDS)
	q.held = all.call("held", func(x: Variant) -> bool: return x is String and Deck.LIST.has(x) and not x in Deck.SUPERS); q.supers = all.call("supers", whole).map(func(x: Variant) -> int: return clampi(int(x), 0, Deck.SUPERS.size() - 1))
	q.guns = all.call("guns", func(x: Variant) -> bool: return x is String and Armory.LIST.has(x)); if q.guns.size() != 2: q.guns = ["spark", "spark"]
	q.styles = all.call("styles", func(x: Variant) -> bool: return x is String and x in Echo.STYLES); q.style = d.style if d.get("style") is String and d.style in q.styles else q.styles[0] if q.styles.size() else "cross"
	q.met = all.call("met", func(x: Variant) -> bool: return x is String); q.promise = d.promise if d.get("promise") is String and Deck.GROUPS.has(d.promise) else ""; q.bought = {}
	if d.get("bought") is Dictionary: for k: Variant in d.bought: if k is String and Purse.WARES.has(k) and whole.call(d.bought[k]): q.bought[k] = clampi(int(d.bought[k]), 0, Purse.WARES[k][4])
	return q
## One line about it, for the start screen.
func told(d: Dictionary = A.purse.run) -> String:
	var q := saved(d); if q.is_empty(): return ""
	return "At home, before level %d of %d" % [q.n + 1, Level.LAST] if q.stage == "home" else "Level %d of %d, %s" % [q.n, Level.LAST, A.world.LOOKS[q.look].name]

## Carry on. Through the clouds, to where you were.
func carry_on() -> bool:
	var q := saved(); if q.is_empty(): A.purse.run = {}; A.purse.changed.emit(); return false
	A.flight.title = ""; A.flight.wake(_back.bind(q), _back_down.bind(q)); return true
func _back(q: Dictionary) -> void:
	var P = A.purse; on = true; n = q.n; taught = q.taught; bag = q.bag; cards_got = q.cards; clock = q.clock; A.kills = q.kills; A.promise = q.promise; last_look = q.look if q.stage != "home" else -1; P.gems = q.gems; P.bought = q.bought; P.light = maxi(0, P.light - q.more); A.met = {}; for k: String in q.met: A.met[k] = true
	A.roost.kept = {"held": q.held, "supers": q.supers, "meter": q.meter, "guns": q.guns, "styles": q.styles, "style": q.style, "petals": q.petals}
	if q.stage == "home": coming = {"seed": q.seed, "n": n + 1, "look": q.look}; A.roost.enter(false); A.kit.hearts = mini(q.hearts, A.hearts_max()); return
	A.roost.unpack(); A.roost.leave(); coming = {}; next = Level.make(q.seed, n, q.look); A.world.begin(next); plan = next; A.mode = "fight"; A.world.show_level(); phase = ""; A.between = true
	if q.print != _print(plan) or q.at >= plan.nodes.size() or q.seen.any(func(i: int) -> bool: return i < 0 or i >= plan.nodes.size()): q.at = 0; q.seen = [0]; q.stage = "ways" if q.supers.size() else "land"
	seen = q.seen; at = q.at; A.world.enter(node().area); A.kit.reset(A.world.push_clear(node().area, A.home)); A.kit.hearts = mini(q.hearts, A.hearts_max()); A.kit.flasks = mini(q.flasks, P.flasks()); A.cards.show_held(); A.flight.title = name_(); A.flight.under = "Level %d of %d" % [n, Level.LAST]
func _back_down(q: Dictionary) -> void:
	match q.stage:
		"home": A.roost.landed()
		"land": landed()
		"head": _head_start()
		"ways": ways()
		"fight": arrive(at)
		"clear": _prize()
		"chest": _chest()
		"pad": _way_home()

## Off to the start screen. The run stays in the save.
func leave() -> void: nap = 0; _keep(0); A.purse.tick(9.0); on = false; phase = ""; plan = {}; A.purse.gems = 0; A.purse.bought = {}

## You gave it up. The same as going down, only by choice.
func give_up() -> void: on = false; phase = ""; A.purse.best = maxi(A.purse.best, n if n > 0 else int(saved().get("n", 0))); A.purse.lost()

## Which cards you are offered is settled by the level and the island, not by the moment you look. Closing the game and coming back brings the same ones.
func fair(what: String, how: Callable) -> Variant:
	if not on: return how.call()
	var then := randi(); seed(hash([[coming.get("seed", 0), n] if A.mode == "home" else [plan.get("seed", 0), n, at], what, A.purse.bought])); var got: Variant = how.call(); seed(then); return got
