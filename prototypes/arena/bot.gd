extends RefCounted
## Plays the game on purpose, from home to the end of a level: crosses the stones, opens chests, puts Light in, drinks when it has to. In a fight it closes in, cuts, marks, swaps, and spends the gold bar. Used by the showreel and by the long-play checks.

var A; var next := 0.0; var way := 1.0; var press := 0.0; var save := false

## Nobody left: walk to a way on, and use it.
func _travel(w: Dictionary) -> Dictionary:
	var R = A.rides; var k = A.kit; var to := Vector3.ZERO
	if A.loot.waiting().size() and A.run_.phase in ["prize", "home"]: return _walk(w, A.loot.waiting()[0].at)
	if A.flight.pads.size(): return _walk(w, A.flight.pads[0].at, .5)
	if R.list.is_empty(): return w
	if R.on.is_empty():
		var e: Dictionary = R.list[0] if pick < 0 else R.list[mini(pick, R.list.size() - 1)]; to = e.at - k.pos; to.y = 0
		if e.kind == "stones": return _stones(w, e)
		if e.kind == "ray":
			var d: Vector3 = e.pos + e.v * .30 - k.pos; d.y = 0
			if to.length() < 1.2 and d.length() < 8.2 and e.t > 2.4 and k.charges >= 1 and k.state == k.FREE and next <= 0: next = .6; w.dash_p = 1; w.move = d.normalized(); w.at = k.pos + d; return w
			if to.length() < .7: return w
		return _walk(w, e.at, .05)
	elif R.on.kind == "ray":
		if R.on.phase != "dock": w.move = R.side * sin(A.real * 2.1) * .5; return w
		to = R.on.dir
	else:   # after the gems
		for g: Array in R.gems:
			var d: Vector3 = g[1] - k.pos
			if d.dot(R.on.dir) > 2.0: w.move = R.side * clampf(d.dot(R.side) * .9, -1, 1); break
		return w
	w.move = to.normalized(); w.at = k.pos + to; return w
var pick := -1; var clock := 0.0; var last := Vector3.ZERO; var last_t := 0.0; var round_ := 0.0; var shopped := {}

## Walk there. When something is in the way, go around it.
func _walk(w: Dictionary, to: Vector3, near := .3) -> Dictionary:
	var k = A.kit; var d: Vector3 = to - k.pos; d.y = 0
	if A.mode == "fight" and d.length() > 1.5 and k.state == k.FREE and k.charges >= 1 and next <= 0:   # a gap in the island: leap it
		for turn: float in [0, 15, -15, 30, -30, 50, -50, 70, -70]:
			var e: Vector3 = d.normalized().rotated(Vector3.UP, deg_to_rad(turn)); var gap := false
			for i in 4: gap = gap or A.ground(k.pos + e * (.4 + i * .3)) < 0
			if not gap: continue
			var far: Dictionary = A.plan_dash(k.pos, e)
			if far.leap and not far.missed and far.to.distance_to(to) < d.length() - 1.0: next = .5; w.dash_p = 1; w.move = e; w.at = k.pos + e * 5; return w
	if clock - last_t > .35: if k.pos.distance_to(last) < .5 and d.length() > near: round_ = clock + .45; way = -way
	if clock - last_t > .35: last = k.pos; last_t = clock
	if d.length() > near: w.move = d.normalized() if clock > round_ else d.normalized().rotated(Vector3.UP, 1.3 * way)
	w.at = k.pos + d if d.length() > .3 else k.pos + k.aim * 3; return w

## From stone to stone: up to the edge, wait until the next one is there, and dash at the middle of it.
func _stones(w: Dictionary, e: Dictionary) -> Dictionary:
	var k = A.kit; var main: Array = A.path.list.filter(func(s: Dictionary) -> bool: return not s.side); var on: int = A.ground(k.pos); var j := -1
	for i in main.size(): if main[i].idx == on: j = i
	var side: Array = A.path.list.filter(func(s: Dictionary) -> bool: return s.side and s.idx == on)
	if side.size(): j = side[0].n - 1; for i in main.size(): if main[i].n == e.link.stones[side[0].n].off: j = i - 1
	var last_one := j + 1 >= main.size(); var goal: Vector3 = e.to - e.dir * -1.6 if last_one else main[j + 1].pos; var ready: bool = last_one or main[j + 1].up and main[j + 1].shake < .3
	if j < 0 and side.is_empty() and k.pos.distance_to(e.at) > 1.6 and on < A.path.list[0].idx: return _walk(w, e.at)
	var d: Vector3 = goal - k.pos; d.y = 0; w.at = k.pos + d; var d1 := d.normalized()
	if k.state != k.FREE: return w
	if A.ground(k.pos + d1 * .9) >= 0 and (j < 0 or main[j].kind != "crumble" or A.ground(k.pos + d1 * .5) >= 0): w.move = d1 if A.ground(k.pos + d1 * .5) >= 0 else Vector3.ZERO
	elif ready and k.charges >= 1 and next <= 0: next = .30; w.dash_p = 1; w.move = d1
	return w

## At home: put the Light into the first thing that is not paid for, buy what the gems are enough for, and go.
func _shop(w: Dictionary) -> Dictionary:
	var h = A.roost
	for g: Dictionary in h.goods:
		if g.done or shopped.get([h.visits, g.n], 0.0) > 6.0: continue
		if g.pay == "light" and A.purse.light <= 0 or g.pay == "gems" and A.purse.gems < A.purse.price(g.id): continue
		shopped[[h.visits, g.n]] = shopped.get([h.visits, g.n], 0.0) + (1.0 / 60 if h.focus.get("n", -1) == g.n else 1.0 / 240)
		if h.focus.get("n", -1) == g.n and A.kit.pos.distance_to(g.at) < 1.7: w.use = true; w.use_p = g.pay == "gems" and fmod(clock, .5) < .03; return w
		return _route(w, g.at)
	return _route(w, Vector3.ZERO, .5)
## Between the small islands and the middle, over the right bridge.
func _route(w: Dictionary, to: Vector3, near := .3) -> Dictionary:
	var V = A.roost.Village; var b: Array = A.world.Village.plan().bridges if not has_meta("b") else get_meta("b"); set_meta("b", b); var me := Vector2(A.kit.pos.x, A.kit.pos.z); var t := Vector2(to.x, to.z); var which := func(p: Vector2) -> int:
		for i in 4: if (p - b[i][1]).dot((b[i][1] - b[i][0]).normalized()) > -.2 and p.distance_to(b[i][1]) < 17.0 and p.normalized().dot((b[i][1] as Vector2).normalized()) > .6: return i
		return -1
	var here: int = which.call(me); var there: int = which.call(t)
	if here < 0: for i in 4: var q: Array = b[i]; if i != there and me.length() > 8.0 and me.distance_to(Geometry2D.get_closest_point_to_segment(me, q[0], q[1])) < 1.5: return _walk(w, Vector3(q[0].x, 0, q[0].y) * .8)   # still on a bridge
	if here == there or V == null: return _walk(w, to, near)
	var q: Array = b[here if here >= 0 else there]; var a: Vector2 = q[1] if here >= 0 else q[0]; var o: Vector2 = q[0] if here >= 0 else q[1]
	var goal := a if me.distance_to(a) > .7 and (me - a).dot((o - a).normalized()) < 0 else o + (o - a).normalized() * .8; return _walk(w, Vector3(goal.x, 0, goal.y))

var slip := 0.0; var on_it := false   # how late it reacts this time, and whether something is coming
## Against the big one: keep away while it swings, dash as the ring comes, and go for the core when it opens.
func _big(w: Dictionary, dt: float) -> Dictionary:
	var b = A.boss; var k = A.kit; var me := Vector3(k.pos.x, 0, k.pos.z); var open_: bool = b.core.on; var to: Vector3 = b.core.pos if open_ else b.pos; var stones: Array = b.alive_stones(); var alarm := false; var run := Vector3.ZERO
	if not open_ and stones.size() and b.act == "walk": stones.sort_custom(func(p: Node3D, q: Node3D) -> bool: return p.pos.distance_to(me) < q.pos.distance_to(me)); to = stones[0].pos
	var d := to - me; d.y = 0; w.at = to; var near: float = 8.6 if not open_ else 1.9 if b.act == "fallen" or int(b.now / 11.0) % 2 else 5.4; var l := d.length(); var side := d.normalized().cross(Vector3.UP) * way
	w.move = (d.normalized() * clampf((l - near) * .8, -1, 1) + side * (.8 if l > 2.4 else .2)).limit_length(1.0); w.fire = l > 2.6
	if fmod(clock, 2.3) < dt: way = -way if randf() < .6 or A.ground(me + side * 4.0) < 0 else way
	if A.ground(me + (w.move as Vector3) * 1.6) < 0: way = -way; w.move = (A.home - me).normalized()
	for v: Array in b.waves: var o := me.distance_to(v[0]) - float(v[1]); if not v[3] and o > -.3 and o < 1.5 + slip: alarm = true; run = ((v[0] as Vector3) - me).normalized()
	var rings: Array = [["slam", 1, 2.4], ["pounce", 2, 4.4], ["pounce", 3, 4.4], ["tail", 1, 4.1]]
	for q: Array in rings:
		if b.act != q[0] or b.leg != q[1] or me.distance_to(b.goal) > q[2] + 1.0: continue
		var o: Vector3 = me - b.goal; o.y = 0; o = o.normalized() if o.length() > .2 else Vector3.BACK; if A.ground(me + o * 3.0) < 0: o = (o + (A.home - me).normalized() * 1.4).normalized()
		w.move = o; if b.st > b.wait_for * (.55 + slip * .3) or b.leg == 3: alarm = true; run = o
	if b.kind == "vesper" and (me - b.pos).normalized().dot(b.facing) < .25 and l < 11.0: w.move = (b.pos + b.facing * 7.0 + side * 3.0 - me).normalized()   # its heart is in front
	for q: Array in b.circles():
		var o: Vector3 = me - q[0]; o.y = 0; if o.length() > float(q[1]) + .7 or float(q[2]) < 0: continue
		o = o.normalized() if o.length() > .2 else side.normalized(); if A.ground(me + o * 3.0) < 0: o = (o + (A.home - me).normalized() * 1.4).normalized()
		w.move = o; if float(q[2]) < .30 - slip * .2: alarm = true; run = o
	for q: Array in b.walls():
		var ab: Vector3 = q[1] - q[0]; var u := clampf((me - q[0]).dot(ab) / maxf(.1, ab.length_squared()), 0, 1); var o: Vector3 = me - (q[0] + ab * u); o.y = 0; if o.length() > 2.0: continue
		w.move = ((w.move as Vector3) + o.normalized() * 1.6).normalized(); if o.length() < 1.1 + slip * .4: alarm = true; run = -o.normalized() if A.ground(me - o.normalized() * 4.0) >= 0 else o.normalized()
	if not alarm:
		for e: Array in A.shots.theirs: var o: Vector3 = me - e[0]; o.y = 0; if o.length() < 1.5 + slip and e[0].y < 1.5 and o.normalized().dot((e[1] as Vector3).normalized()) > .5: alarm = true; run = (e[1] as Vector3).normalized().cross(Vector3.UP) * way; break
	if not alarm and stones.size() and not open_: for c: Node3D in stones: if c.pos.distance_to(me) < 2.4 and l < 5.0: w.move = -d.normalized()
	if alarm and not on_it: slip = randf_range(-.9, .5)   # each time a little early or a little late
	on_it = alarm
	if alarm and k.charges >= 1 and next <= 0 and k.state == k.FREE: next = .35; w.dash_p = 1; w.move = run if A.ground(me + run * 5.0) >= 0 else run.rotated(Vector3.UP, 2.2)
	elif A.twin_ready() and (open_ or stones.size() > 4): w.twin_p = 1; save = false
	elif A.nova_ready() and open_ and not save: w.nova_p = 1; save = true
	elif open_ and next <= 0 and not A.echo.on and k.charges >= 1.9: next = 1.0; w.dash_p = 1; w.move = side.normalized() if l < 7.0 else d.normalized()   # leave Echo on the other side
	elif l < 3.6 and press <= 0: press = .15; w.blade_p = 1
	return w

## How bad it is to stand here. soon: only count what strikes within so many seconds.
func _risk(p: Vector3, soon: float) -> float:
	var b = A.boss; var bad := 0.0
	for q: Array in b.circles(): if q[2] < soon and Vector2(p.x - q[0].x, p.z - q[0].z).length() < float(q[1]) + .5: bad += 1.0
	for q: Array in b.lanes(): if q[3] < soon and A.off_line(p, q[0], q[1]) < float(q[2]) + .5: bad += 1.0
	for q: Array in b.walls(): var o: float = A.off_line(p, q[0], q[1]); if o < 1.05: bad += 1.2 - o * .5
	for e: Array in A.shots.theirs:
		if e[0].y > 1.6 or Vector2(p.x - e[0].x, p.z - e[0].z).length() > 5.0: continue
		if A.off_line(p, Vector3(e[0].x, 0, e[0].z), Vector3(e[0].x, 0, e[0].z) + (e[1] as Vector3) * Vector3(1, 0, 1) * minf(soon, .45)) < .62: bad += .8
	return bad

## Against a guard: the same eyes, and the one thing each of them asks for. Now and then it is late, like a person.
func _keeper(w: Dictionary, dt: float) -> Dictionary:
	var b = A.boss; var k = A.kit; var me := Vector3(k.pos.x, 0, k.pos.z); var open_: bool = b.core.on; var to: Vector3 = b.core.pos if open_ else b.pos; var string_: bool = b.kind == "tatsu" and b.act == "held" and b.leg == 1
	var d := to - me; d.y = 0; var l := d.length(); var near: float = (2.2 if int(b.now / 7.0) % 2 else 5.0) if open_ else 7.5 if b.kind != "kasa" else 5.2; w.at = to; w.fire = l > 2.6
	if fmod(clock, 2.3) < dt: way = -way if randf() < .5 else way
	var goal: Vector3 = A.back_on(to - d.normalized().rotated(Vector3.UP, .4 * way) * near, 1.2)
	if string_:   # to the string, and through it
		var a: Vector3 = b.foot; var c: Vector3 = b.rig.neck() * Vector3(1, 0, 1); var u := clampf((me - a).dot(c - a) / maxf(.1, (c - a).length_squared()), .2, .8); goal = a + (c - a) * u; if A.ground(goal) < 0: goal = a + (c - a) * .3
		if goal.distance_to(me) < 3.4 and b.st > .25 and k.charges >= 1 and next <= 0 and k.state == k.FREE: next = .5; w.dash_p = 1; w.move = (goal - me).normalized(); return w
	var top := -INF; var go := Vector3.ZERO
	for i in 13:
		var e := Vector3.ZERO if i == 12 else Vector3(cos(TAU * i / 12), 0, sin(TAU * i / 12)); var p := me + e * 1.5; if i < 12 and A.ground(p) < 0: continue
		var s := -_risk(p, 1.1) * 3.0 - _risk(p, .4) * 4.0 - p.distance_to(goal) * .5; if s > top: top = s; go = e
	w.move = go; var alarm := _risk(me, .22 - slip * .12) > .5
	for v: Array in b.waves: var o := me.distance_to(v[0]) - float(v[1]); if not v[3] and o > -.3 and o < 1.5 + slip: alarm = true
	if b.kind == "kasa" and b.ripe_now() and not dared: dared = true; dare = randf() < .6
	if b.kind == "kasa" and not b.ripe_now(): dared = false
	if b.kind == "kasa" and dare and b.act == "draw" and b.leg == 1 and A.off_line(me, b.from_, b.end_) < 1.1: w.move = Vector3.ZERO; if b.wait_for - b.st < .10 and press <= 0: press = .3; w.blade_p = 1
	if b.kind == "kasa" and dare and b.act == "draw" and b.leg == 1: return w
	if alarm and not on_it: slip = randf_range(-.9, .5)
	on_it = alarm
	if alarm and k.charges >= 1 and next <= 0 and k.state == k.FREE:
		top = -INF
		for i in 16:
			var e := Vector3(cos(TAU * i / 16), 0, sin(TAU * i / 16)); var far: Dictionary = A.plan_dash(k.pos, e); if far.missed: continue
			var s := -_risk(far.to, .8) * 4.0 - (far.to as Vector3).distance_to(goal) * .4; if s > top: top = s; go = e
		if top > -INF: next = .32; w.dash_p = 1; w.move = go; return w
	if A.twin_ready() and open_: w.twin_p = 1; save = false
	elif A.nova_ready() and open_ and not save: w.nova_p = 1; save = true
	elif (open_ or b.kind == "kasa" and b.act == "walk") and next <= 0 and not A.echo.on and k.charges >= 1.9 and top > -4.0: var side := d.normalized().cross(Vector3.UP) * way; if A.ground(me + side * 5.0) >= 0: next = 1.0; w.dash_p = 1; w.move = side
	elif l < 3.6 and press <= 0 and (open_ or b.kind != "kasa"): press = .15; w.blade_p = 1
	return w
var dare := false; var dared := false

## Against Aurelion: look at a dozen spots around you, go to the best one, and dash when it is about to strike right here.
func _king(w: Dictionary, dt: float) -> Dictionary:
	var b = A.boss; var k = A.kit; var me := Vector3(k.pos.x, 0, k.pos.z); var open_: bool = b.core.on; var to: Vector3 = b.core.pos if open_ else b.pos; var soft: Array = b.palms.filter(func(p: Node3D) -> bool: return p.on); var stones: Array = b.alive_stones(); var by := func(p: Node3D, q: Node3D) -> bool: return p.pos.distance_to(me) < q.pos.distance_to(me)
	if not open_ and stones.size(): stones.sort_custom(by); to = stones[0].pos
	elif not open_ and soft.size(): soft.sort_custom(by); to = soft[0].pos
	var d := to - me; d.y = 0; var l := d.length(); var near: float = 7.0 if not open_ and soft.is_empty() else 2.3 if b.act == "fallen" or soft.size() and not open_ or int(b.now / 9.0) % 2 else 6.0; w.at = to; w.fire = l > 2.6
	if fmod(clock, 2.3) < dt: way = -way if randf() < .5 else way
	var goal: Vector3 = A.back_on(to - d.normalized().rotated(Vector3.UP, .35 * way) * near, 1.2); var floor_ = b.floor_; var top := -INF; var go := Vector3.ZERO
	for i in 13:
		var e := Vector3.ZERO if i == 12 else Vector3(cos(TAU * i / 12), 0, sin(TAU * i / 12)); var p := me + e * 1.5; if i < 12 and A.ground(p) < 0: continue
		var s := -_risk(p, 1.1) * 3.0 - _risk(p, .4) * 4.0 - p.distance_to(goal) * .5; if floor_ and floor_.at(p) >= 0 and floor_.list[floor_.at(p)].s == "warn": s -= 4.0
		if s > top: top = s; go = e
	w.move = go; var alarm := _risk(me, .22 - slip * .12) > .5
	for v: Array in b.waves: var o := me.distance_to(v[0]) - float(v[1]); if not v[3] and o > -.3 and o < 1.5 + slip: alarm = true
	var off: bool = floor_ and floor_.apart and (floor_.at(me) >= 0 and floor_.list[floor_.at(me)].s == "warn" and floor_.list[floor_.at(me)].t > .35 or A.ground(goal) != A.ground(me) and top > -3.0 and goal.distance_to(me) > 3.0 and randf() < .06)
	if alarm and not on_it: slip = randf_range(-.9, .5)
	on_it = alarm
	if (alarm or off) and k.charges >= 1 and next <= 0 and k.state == k.FREE:   # where would a dash end up?
		top = -INF
		for i in 16:
			var e := Vector3(cos(TAU * i / 16), 0, sin(TAU * i / 16)); var far: Dictionary = A.plan_dash(k.pos, e); if far.missed: continue
			var on: int = floor_.at(far.to) if floor_ else -1; var s := -_risk(far.to, .8) * 4.0 - (far.to as Vector3).distance_to(goal) * .4 - (6.0 if on >= 0 and floor_.list[on].s == "warn" else 0.0); if s > top: top = s; go = e
		if top > -INF: next = .32; w.dash_p = 1; w.move = go; return w
	if A.twin_ready() and (open_ or stones.size() > 4): w.twin_p = 1; save = false
	elif A.nova_ready() and open_ and not save and b.stage < 3: w.nova_p = 1; save = true
	elif open_ and next <= 0 and not A.echo.on and k.charges >= 1.9 and top > -2.0: var side := d.normalized().cross(Vector3.UP) * way; if A.ground(me + side * 5.0) >= 0: next = 1.0; w.dash_p = 1; w.move = side
	elif l < 3.8 and press <= 0: press = .15; w.blade_p = 1
	return w

## The late ones have to be dodged, not outshot. Now and then it is too slow, like a person.
func _dodge(dt: float) -> Vector3:
	var me: Vector3 = A.kit.pos; nerve -= dt
	for o: Node3D in A.foes:
		if o.leaping and not o.gone and nerve <= 0 and me.distance_to(o.goal_) < 1.4 and (o.state == o.STRIKE or o.st > o.wait_for * .7): nerve = .5; if randf() < .78: var off: Vector3 = me - o.goal_; off.y = 0; return _safe(off.normalized() if off.length() > .1 else o.facing.cross(Vector3.UP) * way)
		if o.gone or not o.kind in ["hound", "fist", "prism"]: continue
		if o.kind == "prism" and o.beam() and A.off_line(me, o.pos, o.end) < 1.0 and nerve <= 0:   # straight through it
			nerve = .7; if randf() < .22: continue
			var u: Vector3 = o.pos + o.facing * maxf(0, (me - o.pos).dot(o.facing)) - me; u.y = 0; return _safe(u.normalized() if u.length() > .1 else o.facing.cross(Vector3.UP) * way)
		if o.state != o.WARN or o.st < o.wait_for * .72 or o.kind == "prism" or me.distance_to(Vector3(o.goal.x, 0, o.goal.z)) > (2.6 if o.kind == "fist" else 1.3) or nerve > 0: continue
		nerve = .5; if randf() < .22: continue
		var away: Vector3 = o.facing.cross(Vector3.UP) * way if o.kind == "hound" else me - Vector3(o.goal.x, 0, o.goal.z); away.y = 0; return _safe(away.normalized() if away.length() > .1 else Vector3.BACK)
	return Vector3.ZERO
var nerve := 0.0
func _safe(d: Vector3) -> Vector3:
	for turn: float in [0.0, 40.0, -40.0, 80.0, -80.0, 130.0, -130.0, 180.0]: var e := d.rotated(Vector3.UP, deg_to_rad(turn)); if A.ground(A.kit.pos + e * 4.6) >= 0: return e
	return d

func think(dt: float) -> Dictionary:
	clock += dt; var f: Node3D = A.closest(A.kit.pos, 99); var w := {"fire": false}; next -= dt; press -= dt
	if A.cards.open: if A.cards.t > .9: A.cards.sel = randi() % A.cards.ids.size(); w.fire_p = 1
	if A.cards.open: return w
	if A.kit.state == A.kit.DOWN: if A.kit.st > 1.0: w.fire_p = 1
	if A.kit.state == A.kit.DOWN or A.flight.busy(): return w
	if A.mode == "home": return _shop(w)
	if A.kit.hearts <= 2 and A.kit.flasks > 0 and A.kit.drink <= 0 and A.mode == "fight" and (not f or f.pos.distance_to(A.kit.pos) > 2.6): w.flask_p = 1
	if A.kit.drink > 0: w.move = Vector3.ZERO if not f else (A.kit.pos - f.pos).normalized(); return w
	var deep: Array = A.foes.filter(func(o: Node3D) -> bool: return o.kind == "mole" and o.under and not o.gone)
	if not f and deep.size(): w.move = (A.home - A.kit.pos).normalized().rotated(Vector3.UP, 1.2 * way); w.move.y = 0; return w   # nobody to hit: keep moving
	if is_instance_valid(A.boss) and not A.boss.gone: return _king(w, dt) if A.boss.kind == "aurelion" else _keeper(w, dt) if A.boss.kind in ["bramble", "kasa", "tatsu"] else _big(w, dt)
	var out := _dodge(dt); if out != Vector3.ZERO and next <= 0 and A.kit.charges >= 1 and A.kit.state == A.kit.FREE: next = .4; w.dash_p = 1; w.move = out; w.at = A.kit.pos + out * 4; return w
	if f and f.kind == "fist" and f.shut():   # nothing gets through up there: somebody else first, or wait for it to come down
		var low: Array = A.foes.filter(func(o: Node3D) -> bool: return not o.gone and not o.waiting() and not (o.kind == "fist" and o.shut())); low.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.pos.distance_to(A.kit.pos) < b.pos.distance_to(A.kit.pos))
		if low.is_empty(): w.move = (A.home - A.kit.pos).normalized().rotated(Vector3.UP, 1.3 * way); w.move.y = 0; w.at = f.pos; return w
		f = low[0]
	if not f or A.between and f.pos.distance_to(A.kit.pos) > 6.0: return _travel(w)
	for o: Node3D in A.foes: if o.kind == "bell" and not o.gone and not o.waiting() and f.warded(): f = o; break   # the one who holds the thread first
	var d: Vector3 = f.pos - A.kit.pos; d.y = 0; w.at = f.pos; var marks := 0
	for o: Node3D in A.foes: if o.marks > 0 and not o.gone: marks += 1
	w.move = (d.normalized() + d.normalized().cross(Vector3.UP) * way * (.4 if d.length() > 4 else 1.4)).normalized() * (1.0 if d.length() > 1.5 else .3)
	if A.twin_ready() and A.foes.size() > 4: w.twin_p = 1; save = false
	elif not save and A.nova_ready() and A.near(f.pos, 4).size() >= 3: w.nova_p = 1; save = true   # one super, then save up for a Twin Strike
	elif A.kit.state == A.kit.NOVA and A.kit.thrown and way > 0: w.blade_p = 1
	elif marks >= mini(4, A.foes.size()) and not A.echo.dancing: w.swap_p = 1
	elif deep.any(func(o: Node3D) -> bool: return o.attacking() and o.pos.distance_to(A.kit.pos) < 2.4): w.move = (A.kit.pos - deep[0].pos) * Vector3(1, 0, 1); w.move = w.move.normalized()
	elif next <= 0 and (d.length() > 3.5 or f.attacking()): next = randf_range(.45, .8); way = -way; w.dash_p = 1; w.blade_p = 1; w.move = d.normalized()
	elif d.length() < 4.6 and press <= 0: press = .15; w.blade_p = 1
	elif d.length() >= 4.0: w.fire = true
	return w
