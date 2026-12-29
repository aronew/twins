extends "res://foe_boss.gd"
## Vesper, the Stormbell: the second boss, at the end of level 5. A sky-jellyfish as big as a house, with a living thundercloud under a bell of glass.
## Its golden heart comes out after every slam, and that is when to hit it. From both sides at once, and you ring the bell: it hangs there dazed, and all its mines go up.
##   Stinger slams: arms go up, circles say where they come down. One of them always goes for Echo. A stinger stuck in the floor can be cut off, and then the heart stays out longer.
##   Lightning mines: they go round the court in pairs, with a wall of lightning between each pair. Break one, and its lightning strikes Vesper.
##   Spiral volley: streams of bullets wind outwards, and half-way they turn round. Run with the curve.
## At half health the glass bursts and the storm is free: it roams the whole court with its heart in the open, and lightning strikes the floor again and again.

const Body := preload("res://vesper_body.gd"); const HP := 21000.0; const BUSY := ["sting", "mines", "spiral"]
const WIDE := 1.75                          # how wide the circle of a stinger is
var arms: Array = []; var stings: Array = []   # for each arm what it is doing, and the stinger you can hit while it is stuck
var order_: Array = []; var links: Array = []; var spin := 0.0; var way := 1.0; var life := 0.0; var turn_ := 0.0; var bolts: Array = []; var flashes_: Array = []; var bolt_t := 1.0; var on_you := false; var many := 3; var broken := 0; var rung := 0

func setup(arena, kind_: String, at: Vector3, _guard := 0.0) -> void:
	A = arena; kind = kind_; guard = 1.0; pos = at; home = at; seat = at; r = 2.5; mid = 3.4; give = 0.0; dry = true; full = HP * T.v.foe_hp * (1.0 + .10 * maxi(0, A.run_.hard() - 4)); hp = full; facing = Vector3.BACK; state = MOVE
	rig = Body.new(); add_child(rig); rig.build(kind); position = pos; rig.face(facing); rig.plant(); visible = false
	core = _piece("core", 0, 1.0, 1.7); for i in 6: var s := _piece("sting", i, .55, .9); stings.append(s); arms.append({"s": "", "t": 0.0, "wait": 1.0, "at": pos, "who": "kit", "warn": []})
	for i in 6: var c := _piece("mine", i, .62, .95); c.full = 120.0 * T.v.foe_hp; c.hp = c.full; _mine(c); stones.append(c)
	for i in 3: links.append(_flat(15, false))
	for i in 5: flashes_.append([_flat(15, false), 0.0, Vector3.ZERO, Vector3.ZERO])
	turn_max = .5; place = A.lobe(at); A.boss = self; block = [pos, -9.0, true]; A.blocks.append(block)

## A purple stone in a cage of bronze, with a spike on every side.
func _mine(c: Node3D) -> void:
	var g: Node3D = c.rig; var brass: ShaderMaterial = g.mat(Body.BRASS, .06); var dark: ShaderMaterial = g.mat(Body.BRASS2); var stone: ShaderMaterial = g.mat(Color(.50, .26, .92), .42, false); var pink: ShaderMaterial = g.mat(Body.MAGENTA, .55, false)
	g.add(g, Rig.lathe([[0, -.46], [.34, -.30], [.46, 0], [.34, .30], [0, .46]], 7, true), stone); g.add(g, Rig.lathe([[.44, -.07], [.54, -.05], [.54, .05], [.44, .07], [.44, -.07]], 10, true), brass); g.add(g, Rig.lathe([[.44, -.06], [.52, -.04], [.52, .04], [.44, .06], [.44, -.06]], 10, true), brass, Vector3.ZERO, Vector3(90, 0, 0)); g.add(g, Rig.lathe([[.44, -.06], [.52, -.04], [.52, .04], [.44, .06], [.44, -.06]], 10, true), dark, Vector3.ZERO, Vector3(90, 90, 0))
	for i in 4: var a := TAU * i / 4; g.add(g, Rig.spike(.13, .36, 4), brass, Vector3(cos(a), 0, sin(a)) * .48, Vector3(0, -rad_to_deg(a), -90))
	g.add(g, Rig.spike(.15, .42, 4), brass, Vector3(0, .44, 0)); g.add(g, Rig.spike(.13, .40, 4), pink, Vector3(0, -.44, 0), Vector3(180, 0, 0))

func pieces() -> Array: return stones + stings + [core]
func covers() -> Array: return [[pos + Vector3(0, rig._y + 1.0, 0), 2.9]]
func circles() -> Array:
	var out: Array = []; for a: Dictionary in arms: if a.s == "raise": out.append([a.at, WIDE, a.wait - a.t])
	for b: Array in bolts: out.append([b[0], b[1], b[3] - b[2]])
	return out
func walls() -> Array:
	var out: Array = []; if quiet > 0 or act in ["dying", "fallen"]: return out
	for i in 3: if stones[i * 2].on and stones[i * 2 + 1].on: out.append([stones[i * 2].pos, stones[i * 2 + 1].pos])
	return out
func attacking() -> bool: return act in BUSY
func waiting() -> bool: return gone or act == "arrive" and st < 2.0 or act == "dying" or pos.y > 1.5
func low() -> bool: return open_t > 0 or act == "fallen"

# --- being hit

func _soft(p: Node3D) -> float:
	if act == "fallen": return 2.0 if p == core else 1.0
	if p == core: return 1.6 if open_t > 0 else .75
	return .9 if p.part == "sting" else .5 if angry else .25
func struck(p: Node3D, dmg: float, how: String, from: Vector3, who: String) -> bool:
	var was := hp; var felt := super(p, dmg, how, from, who)
	if p.part == "sting" and felt and p.on and act != "dying": p.hp -= was - hp; p.rig.flash(.4); if p.hp <= 0: _cut(p.n)
	return felt

## An arm comes off: it will grow back, but not soon.
func _cut(i: int) -> void:
	var a: Dictionary = arms[i]; var p: Vector3 = a.at; stings[i].on = false; a.s = ""; rig.tips[i] = null; rig.short[i] = 1.0; rig.hot[i] = 0.0; var c: Color = Body.ARMS[i][1]
	A.fx.chips(p + Vector3(0, 1.4, 0), 26, c, 10, Vector3.ZERO, .30); A.fx.chips(p + Vector3(0, .8, 0), 14, Body.MAGENTA, 9, Vector3.ZERO, .26); A.fx.burst(p + Vector3(0, 1.4, 0), 30, Fx.GOLD, 19, Vector3.ZERO, .08); A.fx.star(p + Vector3(0, 1.4, 0), 2.6, Fx.WHITE, .14); A.fx.ring(p, 2.8, Fx.GOLD, .3); A.fx.pay(p, 5)
	A.sfx.at(pos, "crack", .9, 1.3); A.sfx.at(pos, "cut", 1.0, .8); A.freeze(.07, true); A.punch = maxf(A.punch, 1.1); A.score(2); hp = maxf(1, hp - full * .012); if open_t > 0: open_t += .8
	_say("cut", "You cut an arm off", "The heart stays out longer")

## A mine that is broken lets go of its lightning, and that goes home.
func _smash(c: Node3D, away: Vector3, fly := true) -> void:
	c.on = false; c.visible = false; var at: Vector3 = c.center(); A.fx.chips(at, 18, Body.BRASS, 10, away, .22); A.fx.chips(at, 16, Color(.60, .36, 1.0), 9, away, .24); A.fx.burst(at, 24, Color(.75, .62, 1.0), 18, Vector3.ZERO, .08); A.fx.star(at, 2.2, Fx.WHITE, .14); A.fx.ring(c.pos, 2.4, Color(.75, .62, 1.0), .3); A.fx.light(c.pos, Color(.6, .5, 1.0), 5, .2); A.sfx.at(pos, "pop", .9, 1.1); A.sfx.at(pos, "strike", .8, 1.0)
	if not fly: return
	broken += 1; A.freeze(.05, true); A.kick(away * .25); A.score(2); _flash(at, center()); if act != "dying": hp = maxf(1, hp - full * .010); rig.flash(.35, Color(.85, .80, 1.0)); rig.jolt(-facing, 3)
	if alive_stones().is_empty() and broken >= 4: beaten = true
## Lightning from here to there, for a moment.
func _flash(from: Vector3, to: Vector3, hurts := false) -> void:
	var f: Array = flashes_[0]; for q: Array in flashes_: if q[1] < f[1]: f = q
	f[1] = .20; f[2] = from; f[3] = to; f[0].material_override.set_shader_parameter("seed", randf() * 50); f[0].material_override.set_shader_parameter("power", 1.0); f[0].material_override.set_shader_parameter("tint", Fx.PINK if hurts else Color(.62, .48, 1.0))   # red only where it hurts

# --- its mind

func step(dt: float) -> void:
	_tick(dt); _arms(dt); _mines_go(dt); _strikes(dt); _fly(dt); _shown = Vector3.ZERO
	match act:
		"arrive": _arrive(dt)
		"walk": _walk(dt)
		"sting": _sting(dt)
		"mines": _lay(dt)
		"spiral": _spiral(dt)
		"open": if open_t <= 0: _let_go(); _over(.45)
		"fallen": if st > 3.9: _begin_("rise")
		"rise": _get_up(dt)
		"burst": _burst(dt)
		"dying": _dying(dt)
	if beaten and not act in ["arrive", "fallen", "rise", "burst", "dying"]: _ring_it()
	if not angry and hp < full * .5 and act in ["walk", "open"]: angry = true; _shut(); _let_go(); _begin_("burst"); A.sfx.at(pos, "warn", 1.0, .5)
	var there := not waiting(); block[0] = Vector3(pos.x, 0, pos.z); block[1] = minf(1.7, maxf(block[1], -.4) + dt * 5.0) if there and low() else -9.0; mid = rig._y + .9; hung = rig._y + .5
	core.on = there and (low() or angry and act != "burst"); core.pos = Vector3(pos.x, 0, pos.z) + facing * (3.0 if low() else 2.5); core.mid = rig.core_at().y; core.hung = core.mid

## It floats, and half looks where you are going.
func _walk(dt: float) -> void:
	var k := _kit(); var d := k - seat; var roam := 7.0 if angry else 4.0
	var to := _inside(seat + Vector3(clampf(d.x * .6, -roam, roam), 0, clampf((d.z - 8.0) * .5, -1.5, 5.0 if angry else 2.0)), 4.8); var v := (to - pos) * Vector3(1, 0, 1); v = v.limit_length(1.0) * (2.3 if not angry else 4.0) * T.v.foe_speed; if v.length() > .25: pos += v * dt; _shown = v
	_look(k, dt); cool -= dt; if not A.may_attack(self) or cool > 0: return
	var list: Array = ["sting", "spiral", "sting", "mines"] if not stirred() else ["mines", "sting", "spiral", "sting"]; if has_meta("only"): list = [get_meta("only")]   # for checks and the showreel
	var what: String = list[order % list.size()]; order += 1; if what == "mines" and alive_stones().size() and not has_meta("only"): what = list[order % list.size()]; order += 1
	_begin_(what)

func _open_up(t: float) -> void:
	open_t = t; both = 0; took = 0; beaten = false; A.shots.clear_near(core.pos, 8.0); A.sfx.at(pos, "wave", .8, 1.3); A.sfx.at(pos, "toll", .5, 1.3); A.fx.ring(Vector3(core.pos.x, 0, core.pos.z), 3.0, Fx.GOLD, .4); A.fx.light(core.pos + facing, Fx.GOLD, 5, .4, 9); _say("open", "Its heart is out", "Hit it from both sides, and you ring the bell")

# --- stinger slams

func _sting(_dt: float) -> void:
	match leg:
		0:   # a faster hero: one arm more
			many = mini(5, (3 if not stirred() else 4 if not angry else 5) + (1 if A.quick() else 0)); order_.clear(); leg = 1; tick = 0; A.sfx.at(pos, "draw", .7, .6); _look(_kit(), 1.0, .4)
		1:
			while order_.size() < many and st >= order_.size() * (.34 if not angry else .26): _raise(order_.size())
			if order_.size() >= many and arms.all(func(a: Dictionary) -> bool: return not a.s in ["raise", "down"]): leg = 2; st = 0
		2: if st > .10: _open_up(2.9 if not angry else 2.6); _begin_("open")
## The next arm goes up. The second one is for Echo; the others for where you are, and to both sides of it.
func _raise(k: int) -> void:
	var i := _arm_for(_kit()); order_.append(i); if i < 0: return
	var a: Dictionary = arms[i]; a.s = "raise"; a.t = 0.0; a.wait = (1.0 if not angry else .86) * A.warning(); a.who = "echo" if k == 1 and A.echo.on else "kit"; a.side = [0.0, 0.0, 1.0, -1.0, 2.0][k]; a.at = _mark(a); a.warn = A.fx.warn_circle(a.at, WIDE, a.wait + .10); A.sfx.at(pos, "warn", .8, .75 + k * .08, .0, .02)
	if a.who == "echo": _say("echo", "One goes for Echo", "Leave your twin where you want it to strike")
## The free arm that hangs nearest to that way.
func _arm_for(p: Vector3) -> int:
	var best := -1; var near := 9.0; var d := (p - pos) * Vector3(1, 0, 1); d = d.normalized() if d.length() > .1 else facing
	for i in 6: if arms[i].s == "" and rig.short[i] <= 0 and not i in order_: var g: float = 1.0 - rig.out(i).dot(d) + randf() * .25; if g < near: near = g; best = i
	return best
func _mark(a: Dictionary) -> Vector3:
	if a.who == "echo": return A.back_on(Vector3(A.echo.pos.x, 0, A.echo.pos.z), .5)
	var k := _kit(); var v := leading(.22); var off := (k - pos).normalized().cross(Vector3.UP) * float(a.side) * 2.7; if a.side == 2.0: off = (k - pos).normalized() * 2.8
	return A.back_on(k + v + off, .5)
func _arms(dt: float) -> void:
	for i in 6:
		var a: Dictionary = arms[i]; a.t += dt; if rig.short[i] > 0 and act != "dying": rig.short[i] = maxf(0, rig.short[i] - dt / 9.0)
		match a.s:
			"raise":
				if a.t < a.wait * .60: a.at = (a.at as Vector3).lerp(_mark(a), 1 - exp(-dt * 8)); if a.warn.size() and is_instance_valid(a.warn[0]): a.warn[0].position = Vector3(a.at.x, .05, a.at.z)
				var u: float = clampf(a.t / a.wait, 0, 1); rig.hot[i] = u; var top: Vector3 = rig.root(i) + rig.out(i) * 2.2; rig.tips[i] = [top.lerp(a.at, .30 * smoothstep(0, .6, u)) * Vector3(1, 0, 1) + Vector3(0, 4.4 + sin(a.t * 38) * .06 * u, 0), "up"]
				if a.t >= a.wait: a.s = "down"; a.t = 0.0; a.warn = []; A.sfx.at(pos, "dash", .7, .55, .05, .02)
			"down":
				rig.tips[i] = [(rig.tips[i][0] as Vector3).lerp(a.at, clampf(a.t / .09, 0, 1)), "down"]; if a.t >= .09: a.s = "stuck"; a.t = 0.0; rig.tips[i] = [a.at, "down"]; _stab(i)
			"stuck": rig.hot[i] = move_toward(rig.hot[i], .15, dt * 3); if low() == false and act != "sting" and a.t > .3: _loose(i)
func _stab(i: int) -> void:
	var p: Vector3 = arms[i].at; var s: Node3D = stings[i]; s.pos = p; s.on = true; s.full = 330.0 * T.v.foe_hp; s.hp = s.full; s.age = 0
	A.fx.cracks(p, WIDE * 1.15, Fx.PINK, 2.0); A.fx.ring(p, WIDE * 1.7, Fx.WHITE, .26); A.fx.puff(p, 9, Color(.72, .74, .95), 6); A.fx.chips(p, 12, Color(.36, .42, .56), 8, Vector3.ZERO, .24); A.fx.burst(p + Vector3(0, .1, 0), 18, Fx.PINK, 15, Vector3.ZERO, .07, 6); A.fx.light(p, Fx.PINK, 5, .2, 8)
	A.sfx.at(pos, "slam", .9, 1.0 + i * .05); A.sfx.at(pos, "launch", .6, .8); A.kick(Vector3(0, 0, .30)); A.rumble(.7, .15); A.kit.struck(p, WIDE + .12, .7, p)
func _loose(i: int) -> void:
	var a: Dictionary = arms[i]; if a.s == "stuck": A.fx.puff(a.at, 5, Color(.72, .74, .95), 4); A.fx.chips(a.at, 5, Color(.36, .42, .56), 6)
	A.fx.drop(a.warn); a.warn = []; a.s = ""; rig.tips[i] = null; rig.hot[i] = 0.0; stings[i].on = false
func _let_go() -> void: for i in 6: if arms[i].s != "": _loose(i)

# --- lightning mines

func _lay(_dt: float) -> void:
	var n_ := 4 if not angry else 6
	match leg:
		0:
			if tick == 0: tick = 1; A.sfx.at(pos, "charge", .8, 1.2)
			if st > .55 * A.warning(): leg = 1; st = 0; tick = 0; way = 1.0 if randf() < .5 else -1.0; spin = randf() * TAU; life = 12.0 if not angry else 14.0; quiet = 1.7; broken = 0; for c: Node3D in stones: c.on = false; c.n = -1
		1:
			while tick < n_ and st >= tick * .09: var c: Node3D = stones[int(tick)]; c.n = int(tick); c.on = true; c.hp = c.full; c.age = 0; c.visible = true; c.pos = pos; tick += 1; A.sfx.at(pos, "lob", .6, .8 + tick * .06, .0, .02)
			if tick >= n_ and st > .9: _say("mines", "Break a mine", "Its lightning goes back into Vesper"); _over(.15)
func _slot(i: int) -> Vector3:
	var pairs := 2 if stones[4].n < 0 else 3; var a: float = spin + TAU * int(i / 2.0) / pairs + (i % 2) * (1.10 if pairs == 2 else .92); var mid_: Vector3 = A.home; var room: float = 1.0 if place.is_empty() else minf(1.0, float(place[1]) / 17.4 + .12); var wide := Vector2(9.2, 7.6) * room * (1.0 + .12 * sin(now * .6)); return Vector3(mid_.x + cos(a) * wide.x, 0, mid_.z + sin(a) * wide.y)
func _mines_go(dt: float) -> void:
	life -= dt; spin += dt * way * (.26 if not angry else .34) * T.v.foe_speed
	for i in 6:
		var c: Node3D = stones[i]; if not c.on: continue
		var k := clampf(c.age / .7, 0, 1); c.pos = Vector3(pos.x, 0, pos.z).lerp(_slot(i), smoothstep(0, 1, k)); c.set_meta("up", 4.0 * sin(PI * k) + 2.2 * (1 - k))
		if life <= 0 and act != "dying": c.on = false; c.visible = false; A.fx.puff(c.center(), 6, Color(.62, .50, .95), 3); A.sfx.at(pos, "tick", .5, .7)
	for w: Array in walls(): if A.kit.lined(w[0], w[1], .40, 1.3, (w[0] as Vector3).lerp(w[1], .5)): A.fx.burst(A.kit.pos + Vector3(0, .8, 0), 14, Fx.PINK, 14)

# --- the spiral

func _spiral(dt: float) -> void:
	var long_ := 3.6 if not angry else 4.2; var streams := 3 if not stirred() else 4; var second: bool = angry or A.quick() and stirred()   # the other spiral, turning against the first: from the start of its anger, or sooner against a faster hero
	var at_ := Vector3(pos.x, 0, pos.z)
	for i in 6: if arms[i].s == "": var o: Vector3 = Vector3(cos(turn_ + TAU * i / 6), 0, sin(turn_ + TAU * i / 6)); rig.tips[i] = [at_ + o * 6.0 + Vector3(0, 3.6 + .5 * sin(now * 3 + i), 0), "out"]; rig.hot[i] = .7 if leg == 1 else .3
	match leg:
		0:
			if tick == 0: tick = 1; A.sfx.at(pos, "charge", .9, .8); A.sfx.at(pos, "warn", .9, .7); turn_ = atan2(facing.z, facing.x) + PI / streams; way = 1.0 if randf() < .5 else -1.0
			_look(_kit(), dt, .6); turn_ += way * dt * .4; if st > 1.05 * A.warning(): leg = 1; st = 0; tick = 0
		1:
			var half := st > long_ * .5; var pause := absf(st - long_ * .5) < .20
			turn_ += way * (-1.0 if half else 1.0) * (.72 if not angry else .62) * dt * T.v.foe_speed; tick -= dt
			if tick <= 0 and not pause:
				tick = .088; var y := Vector3(0, 2.3, 0); A.sfx.at(pos, "foe", .42, 1.1, .05, .06)
				for k in streams: var a := turn_ + TAU * k / streams; var d := Vector3(cos(a), 0, sin(a)); A.shots.rain(at_ + d * 2.9 + y, d, .66, self)
				if second and int(st / .088) % 3 == 0: for k in streams: var a := -turn_ * 1.0 + TAU * k / streams + 1.0; var d := Vector3(cos(a), 0, sin(a)); A.shots.rain(at_ + d * 2.9 + y, d, .52, self)
			if st > long_: leg = 2; st = 0
		2: if st > .45: for i in 6: if arms[i].s == "": rig.tips[i] = null; rig.hot[i] = 0.0
	if act == "spiral" and leg == 2 and st > .45: _over(.25)

# --- the storm

## Free, it strikes the floor again and again: where you are going, and into the puddles.
func _strikes(dt: float) -> void:
	for i in range(bolts.size() - 1, -1, -1):
		var b: Array = bolts[i]; b[2] += dt; if b[2] < b[3]: continue
		bolts.remove_at(i); var p: Vector3 = b[0]; _flash(center() + Vector3(0, .6, 0), p, true); A.fx.cracks(p, b[1] * 1.1, Color(.80, .72, 1.0), 1.4); A.fx.ring(p, b[1] * 1.6, Fx.WHITE, .24); A.fx.burst(p + Vector3(0, .2, 0), 20, Color(.80, .72, 1.0), 16, Vector3.ZERO, .07, 7); A.fx.star(p + Vector3(0, .4, 0), 2.0, Fx.WHITE, .12); A.fx.light(p, Color(.7, .6, 1.0), 7, .18, 10); A.sfx.at(pos, "strike", .9, .95, .08, .03); A.sfx.at(pos, "boom", .5, 1.3); A.kick(Vector3(0, 0, .16))
		A.kit.struck(p, b[1] + .1, .9, p)
	if not angry or act in ["burst", "fallen", "rise", "dying", "open"]: return
	bolt_t -= dt; if bolt_t > 0 or bolts.size() > 3: return
	bolt_t = (1.05 if hp > full * .25 else .75) * (.8 if A.quick() else 1.0); on_you = not on_you; var k := _kit(); var p: Vector3 = A.back_on(k + leading(.5), .4); var wide := 1.5
	if not on_you: var near := 9.0; for q: Vector3 in A.world.Level.PUDDLES: var at_ := Vector3(A.home.x + q.x, 0, A.home.z + q.y); var d: float = at_.distance_to(k) + randf() * 3.0; if d < near and A.ground(at_) >= 0: near = d; p = at_; wide = q.z
	var wait_: float = .95 * A.warning(); bolts.append([p, wide, 0.0, wait_]); warned = A.fx.warn_circle(p, wide, wait_ + .04); A.sfx.at(pos, "warn", .45, 1.4, .0, .04)

## The bell has rung.
func _ring_it() -> void:
	beaten = false; both = 0; took = 0; rung += 1; _shut(); _let_go(); for a: Dictionary in arms: a.s = ""
	for i in 6: rig.tips[i] = null; rig.hot[i] = 0.0
	A.fx.drop(warned); warned = []; bolts.clear(); _begin_("fallen"); quiet = 5.2; A.shots.theirs.clear(); for c: Node3D in stones: if c.on: _smash(c, (c.pos - pos).normalized(), false)
	for i in 3: A.fx.later(i * .42, func() -> void: A.sfx.at(pos, "toll", 1.2, .85); A.fx.ring(pos, 9.0 + i * 3.0, Fx.GOLD, .7); A.fx.ring(pos, 5.0 + i * 2.0, Fx.WHITE, .45); A.kick(Vector3(0, 0, .25)))
	A.sfx.at(pos, "finish", .8, .8); A.slow_t = .30; A.punch = 1.8; A.kick(Vector3(.2, 0, .4)); A.rumble(1, .4); A.impact(rig.core_at(), Fx.GOLD); A.fx.burst(rig.core_at(), 40, Fx.GOLD, 20, facing, .09, 7); _say("rung", "You rang the bell", "Give it everything")
func _get_up(_dt: float) -> void:
	if leg == 0: leg = 1; A.sfx.at(pos, "vesper", .5, 1.25)
	if leg == 1 and st > .5: leg = 2; _blow_back(9); A.fx.ring(pos, 7.0, Fx.WHITE, .4)
	if st > .9: _over(.5)

## Half its health is gone: the glass cracks, and bursts.
func _burst(_dt: float) -> void:
	shake = .1 if leg < 4 else shake; rig.crack = clampf(st / 1.25, 0, 1) if leg < 4 else 1.0
	if leg < 4 and st > .15 + leg * .32: leg += 1; A.sfx.at(pos, "crack", .8 + leg * .1, 1.5 - leg * .12); A.kick(Vector3(randf() - .5, 0, randf() - .5) * .3); A.fx.star(rig.bell.global_transform * Vector3(randf_range(-1.6, 1.6), randf_range(.8, 2.2), -2.0), 1.6, Fx.WHITE, .12); A.fx.chips(center(), 8, Color(.62, .94, 1.0), 8, facing, .2)
	if leg == 4 and st > 1.45:
		leg = 5; rig.bare = true; _blow_back(14); A.slow_t = .35; A.impact(center(), Color(.75, .60, 1.0)); A.punch = 2.2; A.kick(Vector3(.3, 0, .5)); A.rumble(1, .5); A.roll = .04; A.shots.theirs.clear(); A.sfx.at(pos, "nova", 1.0, .8); A.sfx.at(pos, "crack", 1.2, .7); A.sfx.at(pos, "toll", 1.0, .95)
		var c := center() + Vector3(0, .6, 0); A.fx.chips(c, 60, Color(.62, .94, 1.0), 17, Vector3.ZERO, .44); A.fx.chips(c, 40, Color(.88, 1.0, 1.0), 13, Vector3.ZERO, .30); A.fx.burst(c, 60, Color(.78, .66, 1.0), 25, Vector3.ZERO, .10, 9); A.fx.ring(pos, 11, Color(.72, .60, 1.0), .55); A.fx.ring(pos, 6.5, Fx.WHITE, .38); A.fx.light(pos, Color(.7, .6, 1.0), 10, .5, 18); for i in 6: var a := TAU * i / 6 + .3; A.fx.later(.08 * i, func() -> void: _flash(center(), A.home + Vector3(cos(a) * 12.0, 0, sin(a) * 10.0)); A.sfx.at(pos, "strike", .8, .85 + i * .06))
	if leg == 5 and st > 2.0: leg = 6; A.sfx.at(pos, "vesper", 1.0, .92)
	if st > 2.9: _say("storm", "The storm is out", "Its heart hangs free now. Watch the floor for lightning"); order = 0; bolt_t = .8; _over(.4)

# --- coming and going

## It sinks out of the clouds while a bell tolls. Nothing it does here hurts.
func _arrive(dt: float) -> void:
	if idle: return
	if leg == 0: leg = 1; pos = seat + Vector3(0, 26, 0); A.sfx.at(pos, "toll", 1.2, .80); rig.blink = 1.0
	if leg == 1:
		pos.y = 26.0 * pow(1 - clampf(st / 1.9, 0, 1), 2.4); if st > .95 and tick == 0: tick = 1; A.sfx.at(pos, "toll", 1.2, .80)
		if st > 1.9: leg = 2; pos.y = 0; A.sfx.at(pos, "toll", 1.3, .80); for i in 3: A.fx.ring(pos, 5.0 + i * 4.0, [Fx.WHITE, Color(.72, .60, 1.0), Fx.GOLD][i], .5 + i * .15)
	_look(_kit(), dt, 1.0)
	if leg == 2 and st > 2.35: leg = 3; rig.blink = 0.0; A.sfx.at(pos, "vesper", .9, 1.1); A.rumble(.7, .6); rig.squash(.9); for i in 3: var a := TAU * i / 3; _flash(center(), A.home + Vector3(cos(a) * 13.0, 0, sin(a) * 11.0)); A.sfx.at(pos, "strike", .8, .95)
	if leg == 3: A.lines = maxf(A.lines, .4); A.line_at = pos + Vector3(0, 4.2, 0); if fmod(st, .14) < dt: A.kick(Vector3(randf() - .5, 0, randf() - .5) * .16)
	if st > 3.4: cool = .4; _begin_("walk")

func _die_now() -> void:
	if act == "dying": return
	_shut(); _let_go(); A.fx.drop(warned); warned = []; bolts.clear(); _begin_("dying"); A.shots.theirs.clear(); A.slow_t = .5; A.freeze(.1, true); A.sfx.at(pos, "vesper", 1.0, .85); A.sfx.at(pos, "finish", 1.0, .9); A.sfx.at(pos, "toll", 1.2, .72); A.impact(rig.core_at(), Fx.GOLD); A.kit.safe = maxf(A.kit.safe, 4.0)
	for c: Node3D in stones: if c.on: _smash(c, (c.pos - pos).normalized(), false)
func _dying(_dt: float) -> void:
	shake = .2; if st > leg * .17 and st < 1.9:
		leg += 1; var p := center() + Vector3(randf_range(-2.6, 2.6), randf_range(-1.2, 1.8), randf_range(-1.0, 2.6)); A.power.boom(p, randf_range(1.0, 1.6), 3.0, .5); A.fx.chips(p, 8, Color(.70, .95, 1.0), 9, Vector3.ZERO, .26); A.fx.burst(p, 12, Fx.GOLD, 16); A.kick(Vector3(randf() - .5, 0, randf() - .5) * .3); A.sfx.at(pos, "boom", .7, .9 + randf() * .4); var a := randf() * TAU; _flash(center(), pos + Vector3(cos(a) * 9.0, 0, sin(a) * 8.0)); if leg % 4 == 1: A.sfx.at(pos, "toll", 1.0, .75 + leg * .05)
	if st >= 2.0: _finish_()
func _finish_() -> void:
	var at := center(); gone = true; visible = true; rig.show(); A.fx.wreck(rig, -facing, Vector3.ZERO, Fx.GOLD); visible = false; A.impact(at, Fx.GOLD); A.slow_t = .7; A.punch = 2.6; A.roll = .04; A.kick(Vector3(.4, 0, .6)); A.rumble(1, .7); A.sfx.at(pos, "nova", 1.2, .8); A.sfx.at(pos, "finish", 1.2, .8); A.sfx.at(pos, "twin", 1.0, .9); A.sfx.at(pos, "toll", 1.3, .95); A.fx.light(pos, Fx.GOLD, 12, .7, 22)
	A.fx.cracks(pos, 9, Fx.GOLD, 3.0); for i in 3: A.fx.ring(pos, 7.0 + i * 5, [Fx.WHITE, Fx.GOLD, Fx.CYAN][i], .45 + i * .12)
	A.fx.chips(at, 60, Color(.62, .94, 1.0), 17, Vector3.ZERO, .40); A.fx.chips(at, 40, Body.CORAL, 14, Vector3.ZERO, .34); A.fx.chips(at, 30, Body.STORM3, 12, Vector3.ZERO, .40); A.fx.burst(at, 90, Fx.GOLD, 28, Vector3.ZERO, .12, 11); A.fx.puff(at, 30, Color(.70, .56, .98), 9); A.power.boom(at, 3.4, 3.0, 1.0); for i in 7: A.fx.later(.06 + i * .06, func() -> void: A.power.boom(at + Vector3(randf_range(-3.4, 3.4), randf_range(-1.4, 2.2), randf_range(-2, 3)), randf_range(1.0, 1.8), 3.0, .6))
	A.fx.pay(Vector3(pos.x, 0, pos.z) + facing, 150); leave(); A.killed(self)
func leave() -> void:
	for a: Dictionary in arms: A.fx.drop(a.warn); a.warn = []
	bolts.clear(); super()

# --- showing it

func show_body(dt: float) -> void:
	if gone: return
	visible = act != "arrive" or st > .2 or idle; shown = move_toward(shown, 1.0 if act != "arrive" or st > 2.3 else 0.0, dt * 1.1); position = pos + (Vector3(randf() - .5, 0, randf() - .5) * .16 if shake > 0 and dt > 0 else Vector3.ZERO); rig.face(facing, dt, 14); var k := _kit() - pos
	rig.open = 1.0 if low() else 0.0; rig.high = 1.05 if act == "fallen" or act == "dying" else 1.35 if low() else 3.2 if act == "spiral" and leg < 2 else 2.9 if act == "sting" else 2.6; rig.lights = 6 if act == "fallen" else ceili(6.0 * both / need) if open_t > 0 else 0; rig.fallen = move_toward(rig.fallen, 1.0 if act == "fallen" or act == "dying" else 0.0, dt * (6.0 if act == "fallen" else 2.0)); rig.look = k.normalized() if k.length() > 1 else facing
	rig.glare = lerpf(rig.glare, 1.0 if act == "burst" or act == "arrive" and leg == 3 or attacking() and leg == 0 else .35 if angry else 0.0, 1 - exp(-dt * 9)); rig.flare = lerpf(rig.flare, 1.0 if act == "spiral" and leg < 2 or act == "mines" and leg == 0 else 0.0, 1 - exp(-dt * 9)); rig.pose(dt, _shown)
	var c := Color.BLACK
	if act == "fallen": c = Fx.GOLD * (.10 + .08 * sin(now * 9))
	elif act == "dying": c = Fx.GOLD * (.15 + st * .35) * (1.0 if fmod(st, .12) < .07 else .5)
	elif act == "burst" and leg < 5: c = Color(.75, .65, 1.0) * (.1 + .3 * absf(sin(st * 22)))
	c.a = 1; rig.tell("pulse", c); if low(): _shine(dt)
	for q: Node3D in stones:
		if not q.on: q.visible = false; continue
		q.visible = visible; q.rig._spring(dt); q.position = q.pos + Vector3(0, .95 + sin(now * 2.4 + q.n) * .12 + float(q.get_meta("up", 0.0)), 0); q.rig.rotation = Vector3(.16 * sin(now * 1.7 + q.n * 2), now * 1.4 * way + q.n, 0); q.rig.scale = Vector3.ONE * minf(1.15, .3 + q.age * 2.4) * (1.0 + q.rig._flash * .15)
	for i in 3:
		var a: Node3D = stones[i * 2]; var b: Node3D = stones[i * 2 + 1]; var m: MeshInstance3D = links[i]; m.visible = a.on and b.on and a.visible and b.visible and minf(a.age, b.age) > .7 and act != "dying"; if m.visible: _span(m, a.position, b.position, .62); m.material_override.set_shader_parameter("power", clampf(1.0 - quiet / .5, 0.0, 1.0) * clampf(life * 2.0, .0, 1.0))
	for f: Array in flashes_: f[1] -= dt; f[0].visible = f[1] > 0; if f[1] > 0: _span(f[0], f[2], f[3], 1.15 * clampf(f[1] / .12, .15, 1.0))
func _span(m: MeshInstance3D, p: Vector3, q: Vector3, wide: float) -> void: var d := q - p; var x := d.normalized(); var y: Vector3 = x.cross(A.cam.global_basis.z).normalized(); m.global_transform = Transform3D(Basis(x * d.length() * .5, y * wide, x.cross(y)), (p + q) * .5)
