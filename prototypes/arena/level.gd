extends RefCounted
## Draws a new level every time: where the islands are, what shape they have, who waits on them, and how you get across.
## Only plans, no pictures. world.gd builds the islands, path.gd lays the stones, rides.gd does the rest. The same seed always gives the same level.

const LAST := 6                                   # levels in a run
const BIG := [3, 5, 6]                            # after these comes a big fight: 3 levels, then 2, then 1
const COST := {"mite": 1.0, "beetle": 2.5, "shell": 5.0, "pop": 1.5, "mole": 3.0, "reed": 3.0, "bell": 4.0, "kite": 3.0, "jelly": 4.0, "hound": 2.5, "fist": 6.0, "prism": 4.5}
## Who you meet when: the level, and the row of islands in it. From then on they can be anywhere.
const FIRST := {"pop": [1, 1], "mole": [1, 2], "reed": [2, 1], "bell": [3, 1], "kite": [4, 1], "jelly": [5, 1], "hound": [5, 2], "fist": [6, 1], "prism": [6, 2]}
static func most(kind: String, n: int) -> int: return {"mite": 99, "beetle": 5 + n / 2, "shell": 1 + n / 2, "pop": 4 + n / 2, "mole": 1 + n / 2, "reed": 1 + n / 3, "bell": 1 + n / 5, "kite": 1 + n / 3, "jelly": 1 + n / 5, "hound": 2 if n < 6 else 4, "fist": 1, "prism": 1 + n / 6}[kind]   # at once, in one wave
## Stepping stones: half width, half depth, turn. The last three are big enough for a chest or a few enemies.
const STONES := [[1.85, 1.65, .2], [2.05, 1.75, .9], [1.70, 1.80, 1.6], [2.30, 1.90, .5], [2.00, 2.05, 2.1], [4.3, 3.7, .3], [3.8, 4.1, 1.2], [4.7, 3.6, 2.0]]
const ROOM := 1.2                                 # how much wider the islands you fight on are than first drawn. Two quick dashes from the middle should not carry you off
const Throne := preload("res://throne.gd")
const COURT := Vector2(17.4, 15.2)                # half width and depth of a boss court
const NEAR := 2.4; const FAR := 6.4               # the shortest and longest jump on a path, edge to edge
const GUARDS := ["shell", "beetle", "mite"]
const PUDDLES := [Vector3(-8.6, 3.4, 1.9), Vector3(7.4, 6.6, 2.1), Vector3(-3.2, 9.4, 1.7), Vector3(10.6, -1.6, 1.8), Vector3(2.4, 2.2, 1.6), Vector3(-10.4, -4.0, 1.7), Vector3(4.6, -7.4, 1.6)]   # where water stands on Vesper's court: x, z, how wide
const BOSS := {3: "tempest", 5: "vesper", 6: "aurelion"}       # who waits at the end of which level

static func acts(n: int) -> int: return 1 if n <= 3 else 2 if n <= 5 else 3

static func make(seed_: int, n: int, look: int) -> Dictionary:
	var g := RandomNumberGenerator.new(); g.seed = seed_; var wide: Array = [[1, 2, 1], [2, 1, 2], [2, 2, 1], [1, 2, 2], [2, 1, 1]][g.randi() % 5]; var rows: Array = [1] + wide + [1]
	var nodes: Array = []; var links: Array = []; var by: Array = []; var x := 0.0; var z := 0.0; var lean := 1.0 if g.randf() < .5 else -1.0
	for l in rows.size():
		if l > 0: z -= g.randf_range(58, 65); x += lean * g.randf_range(7, 13); lean = -lean if g.randf() < .65 else lean
		var row: Array = []; var w := g.randf_range(26.6, 30)
		for i in rows[l]:
			var kind: String = "start" if l == 0 else "gate" if l == rows.size() - 1 else "fight"; row.append(nodes.size())
			nodes.append({"i": nodes.size(), "row": l, "kind": kind, "at": Vector2(x, z) if rows[l] == 1 else Vector2(x + (w if i else -w), z + g.randf_range(-3, 3)), "out": [], "in": []})
		by.append(row)
	for l in rows.size() - 1:
		for a: int in by[l]:
			var to: Array = by[l + 1] if by[l].size() == 1 or by[l + 1].size() == 1 else [by[l + 1][by[l].find(a)]]   # two by two: straight on, left to left and right to right
			for b: int in to: var e := {"i": links.size(), "a": a, "b": b, "kind": "stones"}; nodes[a].out.append(e.i); nodes[b]["in"].append(e.i); links.append(e)
	_kinds(g, nodes, links); _prizes(g, nodes, n)
	for q: Dictionary in nodes:
		var ways: Array = []; var others: Array = []
		for e: int in q.out: ways.append((nodes[links[e].b].at - q.at).angle())
		for e: int in q["in"]: ways.append((nodes[links[e].a].at - q.at).angle())
		for o: Dictionary in nodes: if o != q and o.at.distance_to(q.at) < 84: others.append((o.at - q.at).angle())
		q.plan = _place(g, look, q.kind, ways, others); q.waves = [] if q.kind == "start" else _waves(g, n, q.row, q.kind == "gate"); q.guards = _guards(g, n) if q.kind == "gate" else []
		if q.kind == "gate" and BOSS.has(n): q.plan = _court(BOSS[n]); q.waves = []; q.guards = [BOSS[n]]
	for e: Dictionary in links: _lay(g, e, nodes, n)
	return {"seed": seed_, "n": n, "look": look, "nodes": nodes, "links": links, "rows": by}

## How you get across. The first way is always on foot. Two ways out of one island are never the same.
static func _kinds(g: RandomNumberGenerator, nodes: Array, links: Array) -> void:
	var bag: Array = []; var ride := func() -> String:
		if bag.is_empty(): bag.append_array(["pad", "zip", "ray"]); for i in range(2, 0, -1): var j: int = g.randi() % (i + 1); var t: String = bag[i]; bag[i] = bag[j]; bag[j] = t
		return bag.pop_back()
	var walked := 0
	for q: Dictionary in nodes:
		if q.row == 0:
			for k in q.out.size(): links[q.out[k]].kind = "stones" if k == 0 else ride.call()
		elif q.out.size() == 2: var foot := g.randi() % 2; for k in 2: links[q.out[k]].kind = "stones" if k == foot else ride.call()
		elif q.out.size() == 1:
			var on_foot: bool = g.randf() < (.5 if walked < 2 else .25); walked += 1 if on_foot else 0; links[q.out[0]].kind = "stones" if on_foot else ride.call()

## What each island gives you: mostly cards. Where you can choose, the two are different kinds of thing.
static func _prizes(g: RandomNumberGenerator, nodes: Array, n: int) -> void:
	var odd := ["light", "gems", "heal"]
	for l in range(1, 4):
		var row: Array = nodes.filter(func(q: Dictionary) -> bool: return q.row == l); var other: String = odd[g.randi() % (3 if l > 1 else 2)]
		if row.size() == 1: row[0].prize = "card" if g.randf() < .85 or l == 1 else other
		else: var s := g.randi() % 2; row[s].prize = "card"; row[1 - s].prize = other if g.randf() < .7 else "card"
	# somewhere on the way there is a gun: always on the first level, and on most others. Beside a card if it can be, so it is your choice
	if n > 1 and g.randf() < .25: return
	var spots: Array = []; for l: int in ([1, 2] if n == 1 else [1, 2, 3]): var row: Array = nodes.filter(func(q: Dictionary) -> bool: return q.row == l); spots.append(row)
	var wide: Array = spots.filter(func(row: Array) -> bool: return row.size() > 1); var row: Array = (wide if wide.size() else spots)[g.randi() % (wide if wide.size() else spots).size()]
	var other_: Array = row.filter(func(q: Dictionary) -> bool: return q.prize != "card"); (other_[0] if other_.size() else row[g.randi() % row.size()]).prize = "gun"

# --- the shape of one island

## Everything about one place, measured from its middle. The big island is one to three rounds that share a middle, so no two look the same.
static func _place(g: RandomNumberGenerator, look: int, kind: String, ways: Array, others: Array) -> Dictionary:
	var r := func(a: float, b: float) -> float: return g.randf_range(a, b)
	var lobes: Array = []; var a0: float = r.call(0, TAU); var s: float = 1.0 if g.randf() < .5 else -1.0
	if kind == "start": lobes = [[Vector2.ZERO, r.call(6.4, 7.6), r.call(6.0, 6.8), r.call(0, 1.5)]]
	else:
		match g.randi() % 5 if kind == "fight" else 0:
			0: lobes = [[Vector2.ZERO, r.call(11.0, 12.6), r.call(9.6, 10.8), r.call(0, 1.5)]]
			1: lobes = [[Vector2(-4.7, 1.8 * s), r.call(8.3, 9.1), r.call(8.4, 9.2), r.call(0, 1.5)], [Vector2(4.7, -1.8 * s), r.call(8.3, 9.1), r.call(8.4, 9.2), r.call(0, 1.5)]]
			2: for i in 3: var a: float = a0 + TAU * i / 3; lobes.append([Vector2(cos(a) * 5.2, sin(a) * 4.8), r.call(7.0, 7.8), r.call(7.0, 7.6), r.call(0, 1.5)])
			3: lobes = [[Vector2.ZERO, r.call(12.6, 13.6), r.call(6.6, 7.4), r.call(0, .5)], [Vector2(3.0 * s, 0), r.call(7.0, 7.8), r.call(10.4, 11.4), r.call(0, .5)]]
			4: lobes = [[Vector2(-3.0 * s, -4.4), r.call(8.6, 9.4), r.call(6.8, 7.4), r.call(0, 1.5)], [Vector2(3.0 * s, 4.0), r.call(8.6, 9.4), r.call(6.8, 7.4), r.call(0, 1.5)]]
	if kind != "start": lobes = lobes.map(func(q: Array) -> Array: return [q[0] * ROOM, q[1] * ROOM, q[2] * ROOM, q[3]])
	var main := round_(lobes[0]); for i in range(1, lobes.size()): var m := Geometry2D.merge_polygons(main, round_(lobes[i])); if m.size() == 1: main = m[0]
	if kind != "start" and range(24).any(func(k: int) -> bool: return reach(main, TAU * k / 24) < 7.0):   # two rounds can leave a waist between them: always room for a dash from the middle
		var ring := PackedVector2Array(); for i in 24: ring.append(Vector2.from_angle(TAU * i / 24) * 7.2)
		var m := Geometry2D.merge_polygons(main, ring); if m.size() == 1: main = m[0]
	main = _tidy(main); var P := {"look": look, "lobes": lobes, "main": main, "isles": [[Vector2.ZERO, reach(main, 0.0), reach(main, PI * .5), 0.0]], "blocks": [], "props": [], "kind": kind, "ways": ways}
	# small islands beside it, never where a way leaves or another island is
	var taken: Array = ways + others; var n := 0 if kind == "start" else g.randi_range(1, 2)
	for i in 30:
		if n <= 0: break
		var a: float = r.call(0, TAU); if taken.any(func(b: float) -> bool: return absf(angle_difference(a, b)) < .80): continue
		var rx: float = r.call(3.8, 4.8); var rz: float = r.call(3.6, 4.4); var d := Vector2.from_angle(a); var at: Vector2 = d * (reach(main, a) + float(r.call(2.4, 4.2)) + _r([0, rx, rz], d)); var isle := [at, rx, rz, r.call(0, 1.5)]; var room := between(main, round_(isle)); if room < 2.0 or room > 5.5: continue
		P.isles.append(isle); taken.append(a); n -= 1
	# things in the way: never at the edge, never in the middle, never too close together
	for i in 60:
		if P.blocks.size() >= (0 if kind == "start" else 3 if kind == "gate" else 4): break
		var a: float = r.call(0, TAU); var p: Vector2 = Vector2.from_angle(a) * r.call(4.6, maxf(reach(main, a) - 2.8, 4.7)); if not inside(main, p, 2.2) or P.blocks.any(func(b: Array) -> bool: return Vector2(b[0].x, b[0].z).distance_to(p) < 4.8): continue
		if ways.any(func(b: float) -> bool: return absf(angle_difference(a, b)) < .30 and p.length() > reach(main, a) - 5.0): continue
		P.blocks.append([Vector3(p.x, 0, p.y), .85 if g.randf() < .65 else .70])
	# big things on their own ledges: tall ones behind, low ones in front
	for q: Array in [["tall", 2.4, 3.1], ["mid", 1.7, 2.0], ["mid", 1.7, 2.0], ["low", 1.7, 1.9]]:
		for i in 24:
			var a: float = r.call(-2.7, -.45) if q[0] == "tall" else r.call(-3.3, .2) if q[0] == "mid" else r.call(.5, 2.6); if taken.any(func(b: float) -> bool: return absf(angle_difference(a, b)) < (.62 if q[0] == "tall" else .48)): continue
			taken.append(a); P.props.append([q[0], a, q[1], q[2] * (1.0 if kind != "start" else .8), g.randi() % 4]); break
	return P

## Where a boss waits: one great round court with nothing in the way. Tempest's is in the ruins; Vesper's hangs in its own storm; Aurelion's is his throne.
static func _court(who: String) -> Dictionary:
	if who == "aurelion": return {"look": 6, "court": Throne.SIZE, "lobes": [[Vector2.ZERO, Throne.SIZE.x, Throne.SIZE.y, 20.0]], "main": Throne.outline(), "isles": [[Vector2.ZERO, Throne.SIZE.x, Throne.SIZE.y, 0.0]], "blocks": [], "props": [], "kind": "gate"}
	var main := PackedVector2Array(); for i in 28: var a := TAU * i / 28; main.append(Vector2(cos(a), sin(a)) * COURT)
	return {"look": 5 if who == "vesper" else 1, "court": COURT, "lobes": [[Vector2.ZERO, COURT.x, COURT.y, 20.0]], "main": main, "isles": [[Vector2.ZERO, COURT.x, COURT.y, 0.0]], "blocks": [], "props": [], "kind": "gate"}

## A place laid out by hand (practice), with as much more room as the others. The small islands beside it move out, so the gaps stay the same.
static func wider(P: Dictionary) -> Dictionary:
	var out := P.duplicate(true); var q: Array = out.isles[0]
	for i in range(1, out.isles.size()): var o: Array = out.isles[i]; var d: Vector2 = (o[0] as Vector2).normalized(); o[0] += d * _r([0, q[1], q[2]], d) * (ROOM - 1.0)
	for b: Array in out.blocks: b[0] *= ROOM
	q[1] *= ROOM; q[2] *= ROOM; return out

static func round_(q: Array) -> PackedVector2Array:
	var p := PackedVector2Array(); for i in 8: var a := TAU * (i + .5) / 8 + float(q[3]) * .3; p.append((q[0] as Vector2) + Vector2(cos(a) * float(q[1]), sin(a) * float(q[2])))
	return p
## Joining two shapes can leave corners almost on top of each other. They would make slivers.
static func _tidy(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array(); for v in p: if out.is_empty() or out[-1].distance_to(v) > .5: out.append(v)
	if out[0].distance_to(out[-1]) < .5: out.remove_at(out.size() - 1)
	return out
## How far it is from the middle to the edge.
static func reach(p: PackedVector2Array, a: float) -> float:
	var far := Vector2.from_angle(a) * 60.0; var best := 0.0
	for i in p.size(): var x: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, far, p[i], p[(i + 1) % p.size()]); if x != null: best = maxf(best, (x as Vector2).length())
	return best
static func inside(p: PackedVector2Array, v: Vector2, room := 0.0) -> bool:
	if not Geometry2D.is_point_in_polygon(v, p): return false
	for i in p.size(): if Geometry2D.get_closest_point_to_segment(v, p[i], p[(i + 1) % p.size()]).distance_to(v) < room: return false
	return true
## Half the width of a stone, going that way.
static func _r(q: Array, d: Vector2) -> float: return .95 / sqrt(pow(d.x / float(q[1]), 2) + pow(d.y / float(q[2]), 2))

# --- who is there

## Waves are bought with points. Each island has a taste: swarms, gunners, heavies, or a bit of each. Later levels have more points.
## On top of that, each island has a few guests from the five you meet later. A new one comes in the second wave, so there is room to look at it.
static func _waves(g: RandomNumberGenerator, n: int, row: int, gate: bool) -> Array:
	var points := (20.0 if gate else 21.0 + 5.0 * row) + 8.0 * (n - 1); var taste: Array = [[8, 2, 0], [3, 5, 0], [3, 2, 2], [4, 3, 1]][g.randi() % (2 if n == 1 and row == 1 else 4)]; var many := 2 if gate or row == 1 and n == 1 else 3; var out: Array = []
	var able: Array = FIRST.keys().filter(func(k: String) -> bool: return FIRST[k][0] < n or FIRST[k][0] == n and FIRST[k][1] <= row); var new_: Array = able.filter(func(k: String) -> bool: return FIRST[k][0] == n and FIRST[k][1] == row); var guests: Array = new_.duplicate()
	if n >= 5 and new_.is_empty(): var late: Array = able.filter(func(k: String) -> bool: return FIRST[k][0] == n); if late.size(): guests.append(late[g.randi() % late.size()])   # the last two levels keep their own
	while guests.size() < mini(able.size(), 2 + n / 4): var k: String = able[g.randi() % able.size()]; if not guests.has(k): guests.append(k)
	for w in many:
		var left: float = points * float([[.45, .55], [.26, .34, .40]][many - 2][w]); var list: Array = []
		if w == 1: for k: String in new_: for i in mini(2, most(k, n)): list.append(k); left -= COST[k]   # hounds always hunt in twos
		while left >= 1.0 and list.size() < 15:
			var k: float = g.randf() * float(taste[0] + taste[1] + taste[2]); var kind := "mite" if k < taste[0] else "beetle" if k < taste[0] + taste[1] else "shell"
			if guests.size() and g.randf() < .32: kind = guests[g.randi() % guests.size()]; if w == 0 and new_.has(kind): kind = "mite"
			if w == 0 and kind in ["shell", "bell", "fist"]: kind = "beetle"
			var pair := 2 if kind == "hound" else 1
			if COST[kind] * pair > left or list.count(kind) + pair > most(kind, n): kind = "mite"; pair = 1
			for i in pair: list.append(kind); left -= COST[kind]
		if list.size() < 4 and list.has("bell"): list[list.find("bell")] = "beetle"   # it is nothing without friends
		out.append(list)
	return out

## At the end of a level one guard waits. Before a new act two or three come at once: they stand in for the bosses.
static func _guards(g: RandomNumberGenerator, n: int) -> Array:
	var all := GUARDS.duplicate(); for i in range(2, 0, -1): var j := g.randi() % (i + 1); var t: String = all[i]; all[i] = all[j]; all[j] = t
	return all.slice(0, 1 if not n in BIG else 1 + mini(BIG.find(n) + 1, 2))

# --- the way across on foot

## A curved row of stones. Some give way under you, some move. Often there is something to find off to the side, over a longer jump.
static func _lay(g: RandomNumberGenerator, e: Dictionary, nodes: Array, n: int) -> void:
	for tries in 12:
		_row(g, e, nodes, n)
		if e.kind != "stones" or _fair(e, nodes): return
	e.erase("stones"); e.kind = "zip"   # no fair row of stones fits here, so it gets a cable

## Every jump on the way can be made, and there is always a jump.
static func _fair(e: Dictionary, nodes: Array) -> bool:
	var was := moved(nodes[e.a].plan.main, nodes[e.a].at); var list: Array = e.stones.filter(func(o: Dictionary) -> bool: return not o.side).map(func(o: Dictionary) -> PackedVector2Array: return round_([o.at] + STONES[o.v])); list.append(moved(nodes[e.b].plan.main, nodes[e.b].at))
	for p: PackedVector2Array in list: var w := between(was, p); was = p; if w < NEAR - .6 or w > FAR: return false
	for o: Dictionary in e.stones: if o.side: var p := round_([o.at] + STONES[o.v]); if between(p, round_([e.stones[o.off].at] + STONES[e.stones[o.off].v])) > 7.0 or between(p, list[-1]) < 2.0 or between(p, moved(nodes[e.a].plan.main, nodes[e.a].at)) < 2.0: return false
	return true
static func moved(p: PackedVector2Array, by: Vector2) -> PackedVector2Array: return Transform2D(0, by) * p
static func between(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var best := 999.0
	for i in a.size(): for j in b.size(): var q := Geometry2D.get_closest_points_between_segments(a[i], a[(i + 1) % a.size()], b[j], b[(j + 1) % b.size()]); best = minf(best, q[0].distance_to(q[1]))
	return best

static func _row(g: RandomNumberGenerator, e: Dictionary, nodes: Array, n: int) -> void:
	var A: Dictionary = nodes[e.a]; var B: Dictionary = nodes[e.b]; var d: Vector2 = (B.at - A.at).normalized(); e.dir = d; e.from = A.at + d * reach(A.plan.main, d.angle()); e.to = B.at - d * reach(B.plan.main, (-d).angle())
	if e.kind != "stones": return
	var from: Vector2 = e.from; var to: Vector2 = e.to; var s := d.orthogonal(); var l := from.distance_to(to); var bow := l * g.randf_range(.10, .22) * (1.0 if g.randf() < .5 else -1.0); var wig := g.randf_range(-2.0, 2.0)
	var pts: Array = []; var along: Array = [0.0]
	for i in 61: var t := i / 60.0; pts.append(from.lerp(to, t) + s * (bow * 4 * t * (1 - t) + wig * sin(TAU * t))); if i: along.append(along[-1] + pts[i].distance_to(pts[i - 1]))
	var long_: float = along[-1]; var at := func(m: float) -> Vector2:
		for i in range(1, 61): if along[i] >= m: return pts[i - 1].lerp(pts[i], (m - along[i - 1]) / maxf(along[i] - along[i - 1], .001))
		return to
	var want := 3.5 + .22 * n; var list: Array = []; var gap := 99.0
	for tries in 40:   # as many stones as make the jumps about right
		var many := g.randi_range(2, 11); var kinds: Array = []; var sum := 0.0; var big := g.randi_range(1, many - 1) if many >= 4 else -1
		for i in many: var v := g.randi_range(5, 7) if i == big else g.randi_range(0, 4); kinds.append(v); sum += 2 * _r([0, STONES[v][0], STONES[v][1]], d)
		var each := (long_ - sum) / (many + 1); if absf(each - want) < absf(gap - want): gap = each; list = kinds
	var m := gap; var stones: Array = []; var loose := true
	for i in list.size():
		var v: int = list[i]; var q: Array = STONES[v]; var half := _r([0, q[0], q[1]], d); var p: Vector2 = at.call(m + half); m += 2 * half + gap; var kind := "still"
		if v < 5 and not loose and g.randf() < .26 + .07 * n: kind = "crumble" if g.randf() < .55 else "move"
		loose = kind != "still" or i == 0
		if i > 0 and i < list.size() - 1 and v < 5: p += s * g.randf_range(-.6, .6)
		var o := {"at": p, "v": v, "kind": kind, "who": [], "loot": "", "side": false}; if kind == "move": o.axis = s * g.randf_range(1.6, 2.3); o.speed = g.randf_range(1.0, 1.3) + .05 * n; o.phase = g.randf() * TAU
		if v >= 5: o.who = [["mite", "mite", "mite"], ["beetle", "mite"], ["pop", "mite", "mite"], ["pop", "pop", "mite"], ["beetle", "beetle"], ["reed", "mite"]][g.randi() % (3 if n < 2 else 4 if n < 3 else 6)]
		stones.append(o)
	# a detour: further out, and worth it
	if g.randf() < .75:
		for tries in 12:
			var i := g.randi() % stones.size(); var o: Dictionary = stones[i]; if o.kind != "still": continue
			var side := s * (1.0 if g.randf() < .5 else -1.0); side = side.rotated(g.randf_range(-.35, .35)); var v := g.randi_range(5, 7); var p: Vector2 = o.at + side * (_r([0, STONES[o.v][0], STONES[o.v][1]], side) + _r([0, STONES[v][0], STONES[v][1]], side) + g.randf_range(5.0, 6.1))
			if nodes.any(func(q: Dictionary) -> bool: return q.at.distance_to(p) < 23.5) or range(stones.size()).any(func(j: int) -> bool: return j != i and stones[j].at.distance_to(p) < 7.6): continue
			stones.append({"at": p, "v": v, "kind": "still", "who": [], "loot": ["light", "light", "gems", "heal"][g.randi() % 4], "side": true, "off": i}); break
	e.stones = stones; e.gap = gap
