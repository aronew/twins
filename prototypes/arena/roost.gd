extends Node3D
## Home. A compass in the middle that throws you up to the next level, and four small islands on rope bridges:
## the workshop and the glass garden sell for good, for Light. The market sells for one run, for gems. The balloon goes to the practice ground.

const Craft := preload("res://craft.gd"); const Fx := preload("res://fx.gd"); const Npc := preload("res://npc.gd"); const Purse := preload("res://purse.gd")
const LIGHT := Color(.62, .95, 1.0); const MINT := Color(.30, .95, .62)
const Village := preload("res://village.gd"); const START := Vector3(0, 0, 6.3); const REACH := 1.9
## Who, where, and which way they look when nobody is near.
const FOLK := [["pim", "Pim", Vector3(-13.4, 0, -10.6), Vector3(.2, 0, 1)], ["fern", "Fern", Vector3(-13.2, 0, 9.6), Vector3(.7, 0, .7)], ["tully", "Tully", Vector3(20.4, 0, .9), Vector3(0, 0, 1)], ["gale", "Gale", Vector3(12.0, 0, -13.2), Vector3(-.5, 0, 1)], ["guest", "", Vector3(24.7, 0, 5.4), Vector3(-.7, 0, -.8)]]
const SAYS := {
	"pim": ["Put in what you have. I keep count, bit by bit.", "Once it is paid for, it is yours on every run.", "Light you carry can be lost. Light you put in here cannot."],
	"pim_none": ["No Light on you? The guard at the end of a level has some.", "Look for chests off to the side of the stones."],
	"pim_all": ["That is everything I can build. Go and use it."],
	"fern": ["A flask gives back two hearts. Drink when nobody is close.", "A second flask is not cheap. Pay a little every time you come by.", "I fill them up again whenever you come home."],
	"fern_all": ["Three flasks! Mind you do not slosh."],
	"tully": ["Gems are no use once the run is over. Spend them!", "Good for this run only. That is why it is cheap.", "Something new on the rug every time you come by."],
	"tully_none": ["Come back with gems. Everything out there drops them."],
	"gale": ["Press E, and I will fly you to the practice ground.", "Cracked stones hold for a moment. A moment is enough."],
}
const BENCH := [Vector3(-19.6, 0, -8.0), Vector3(-17.2, 0, -7.4), Vector3(-14.8, 0, -7.9)]; const BED := Vector3(-15.0, 0, 12.6); const RUG := [Vector3(17.5, 0, 6.5), Vector3(19.8, 0, 6.9), Vector3(22.1, 0, 6.5)]
var A; var goods: Array = []; var folk: Array = []; var focus := {}; var talk := {}; var hold := 0.0; var part := 0.0; var meshes := {}; var foot: Mesh; var kept := {}; var t := 0.0; var visits := 0; var won := false; var used := false

func setup(arena) -> void:
	A = arena; visible = false; _shapes(); A.purse.came.connect(_look_again)
	for q: Array in FOLK: var n := Npc.new(); add_child(n); n.build(q[0]); n.position = q[2]; n.face(q[3]); folk.append({"what": "npc", "id": q[0], "name": q[1], "at": q[2], "dir": q[3], "rig": n, "line": "", "k": 0.0})

## Behind the clouds. dead: you went down out there.
func enter(dead: bool) -> void:
	var w = A.world; won = A.run_.won(); if won: A.purse.wins += 1; A.purse.best = 6; A.run_.on = false; A.purse.gems = 0; A.purse.run = {}
	if not w.hub.size(): w.hub = w._begin(Village.plan(), 77); for j: Callable in w.hub.todo: j.call()
	A._wipe(); A.cards.close(); w.leave_level(); w.hide_all(); w.place(w.hub, Vector2.ZERO); w.enter(w.hub); A.mode = "home"; A.between = true; visible = true; visits += 1; A.kit.visible = true
	if A.run_.on and kept.size(): unpack()
	elif not A.run_.on: A.deck.empty(false); A.meter = 0.0; A.guns = ["spark", "spark"]; A.styles = []
	if A.run_.on: A.run_.settle()
	kept = {}; A.kit.reset(START); A.kit.flasks = A.purse.flasks(); A.cards.show_held(); _lay_out(); _lines(); focus = {}; talk = {}
	A.flight.pad(Vector3.ZERO, A.run_.enter, A.run_.landed, false, true)
	A.flight.title = "Home" if not won else "You made it"; A.flight.under = ("The storm is gone, and the islands are free" if won else "What you carried is gone. What you paid for is not." if dead else "Hearts and flask are full" if A.purse.flasks() == 1 else "Hearts and flasks are full"); A.purse.changed.emit()
func landed() -> void: A.run_.prepare(true)
func unpack() -> void: A.deck.held = kept.held; A.deck.supers = kept.supers; A.meter = kept.meter; A.guns = kept.guns; A.styles = kept.styles; A.set_style(kept.style); A.fam.petals = kept.petals; A.fam.recount(); kept = {}
func leave() -> void: visible = false; focus = {}; talk = {}
## Practice in the middle of a run: your cards wait here.
func keep_cards() -> void: if A.run_.on: kept = {"held": A.deck.held.duplicate(), "supers": A.deck.supers.duplicate(), "meter": A.meter, "guns": A.guns.duplicate(), "styles": A.styles.duplicate(), "style": A.style, "petals": A.fam.petals}

## The browser found your save a moment after you arrived.
func _look_again() -> void:
	if A.menu: A.menu.fresh_()
	if A.mode != "home" or A.flight.busy(): return
	if A.auto and not A.run_.on and not A.hud.menu and A.run_.told() != "": A.menu.open("title")   # there is a run after all
	_lay_out(); _lines(); focus = {}; A.kit.hearts = maxi(A.kit.hearts, A.hearts_max()) if not A.run_.on else A.kit.hearts; A.kit.flasks = A.purse.flasks()

func _lines() -> void:
	for f: Dictionary in folk:
		var id: String = f.id; var p = A.purse
		if id == "pim": id = "pim_all" if p.has("start") and p.has("choice") and p.has("heart") else "pim_none" if p.light <= 0 else id
		if id == "fern" and p.has("flask2"): id = "fern_all"
		if id == "tully" and p.gems <= 0: id = "tully_none"
		f.line = SAYS[id][(visits - 1) % SAYS[id].size()] if SAYS.has(id) else ""

# --- what is for sale

func _lay_out() -> void:
	for g: Dictionary in goods: g.node.queue_free()
	goods.clear(); var bench := ["start", "choice", "heart"]
	for i in 3: _good(bench[i], "light", BENCH[i])
	_good("flask2" if A.purse.has("flask") else "flask", "light", BED)
	A.run_.fair("rug", _rug)
func _rug() -> void:
	var rest: Array = ["blade", "guns", "speed", "heart"].filter(func(id: String) -> bool: return A.purse.can_buy(id)); rest.shuffle(); var new: Array = ["gun", "style"].filter(func(id: String) -> bool: return A.purse.can_buy(id) and A.run_.on); new.shuffle(); var table: Array = (["card"] if A.purse.can_buy("card") and A.deck.offer().size() else []) + new.slice(0, 1) + rest
	for i in mini(3, table.size()): _good(table[i], "gems", RUG[i])

func _good(id: String, pay: String, at: Vector3) -> void:
	var n := Node3D.new(); add_child(n); n.position = at; var f := MeshInstance3D.new(); f.mesh = foot; f.material_override = A.world.land[2]; n.add_child(f); var m := MeshInstance3D.new(); m.mesh = meshes[id if pay == "light" else id + "_"]; m.material_override = A.rides.metal; n.add_child(m); goods.append({"what": "good", "id": id, "pay": pay, "at": at, "node": n, "thing": m, "pop": 0.0, "done": pay == "light" and A.purse.has(id), "n": goods.size()})

func info(g: Dictionary) -> Array: return Purse.GOODS[g.id] if g.pay == "light" else Purse.WARES[g.id]

func step(dt: float, it: Dictionary) -> void:
	A.run_._keep(dt)
	if A.world.jobs.size(): A.world.work(3.0)
	if A.flight.busy(): focus = {}; return
	var p: Vector3 = A.kit.pos; var near := REACH; focus = {}
	for g: Dictionary in goods: var d: float = Vector2(g.at.x - p.x, g.at.z - p.z).length(); if d < near: near = d; focus = g
	talk = {}; var far := 3.6
	for f: Dictionary in folk: if f.line != "": var d: float = f.at.distance_to(p); if d < far: far = d; talk = f
	if not it.get("use", false) and not it.get("use_p", false): hold = 0; part = 0; used = false
	if focus.get("what") == "good": _deal(focus, dt, it)
	elif talk.get("id") == "gale" and it.get("use_p", false): to_practice()

func to_practice() -> void: keep_cards(); A.flight.wake(func() -> void: leave(); A.practice(); A.flight.title = "Practice"; A.flight.under = "Nothing here can hurt you", func() -> void: pass)

func _deal(g: Dictionary, dt: float, it: Dictionary) -> void:
	if g.done or used: return
	if g.pay == "gems":
		if not it.get("use_p", false): return
		used = true
		if not A.purse.buy(g.id): A.sfx.play("tick", 1.0, .6); A.hud.shake = 1.0; return
		_bought(g, Fx.GOLD); _give(g.id); g.done = not A.purse.can_buy(g.id); return
	# paying in: slowly at first, then faster and faster
	if not (it.get("use", false) or it.get("use_p", false)): return
	if A.purse.light <= 0: if hold == 0: A.sfx.play("tick", 1.0, .6); A.hud.shake = 1.0
	if A.purse.light <= 0: hold += dt; return
	if hold == 0: part = 1.0
	hold += dt; part += dt * minf(60.0, 5.0 + 34.0 * hold * hold)
	while part >= 1.0:
		part -= 1.0; if A.purse.pour(g.id, 1) == 0: part = 0; break
		var k: float = 1.0 - float(A.purse.left(g.id)) / info(g)[2]; A.sfx.play("gem", .6, .7 + .8 * k, .0, .02); g.pop = 1.0
		var a: Vector3 = A.kit.pos + Vector3(randf_range(-.2, .2), 1.0, 0); var b: Vector3 = g.at + Vector3(0, 1.9, 0); A.fx.bits.append([a, (b - a) / .22 + Vector3(randf_range(-2, 2), 2.6, randf_range(-1, 1)), LIGHT, 0.0, .24, .09, 2 if randf() < .1 else 5, randf()])
	if A.purse.has(g.id): g.done = true; used = true; _bought(g, LIGHT); _own(g)

func _bought(g: Dictionary, tint: Color) -> void:
	var at: Vector3 = g.at + Vector3(0, 1.7, 0); g.pop = 1.6; A.sfx.play("full", 1.0, 1.0); A.sfx.play("nova", .45, 1.6); A.fx.star(at, 2.6, tint, .20); A.fx.ring(g.at, 4.2, tint, .45); A.fx.ring(at, 2.4, Fx.WHITE, .25); A.fx.burst(at, 40, tint, 14, Vector3.UP, .09, 12); A.fx.light(at, tint, 8, .4, 9); A.kick(Vector3(0, 0, -.25)); A.punch = maxf(A.punch, .7); A.rumble(.6, .2)
	for f: Dictionary in folk: if f.id == ("tully" if g.pay == "gems" else "fern" if g.id in ["flask", "flask2"] else "pim"): f.rig.hop = 1.0
func _own(g: Dictionary) -> void:
	A.hud.say(Purse.GOODS[g.id][0] + ": yours for good"); A.did("own")
	if g.id in ["flask", "flask2"]: A.kit.flasks += 1
	if g.id == "heart": A.kit.hearts += 1
func _give(id: String) -> void:
	match id:
		"card": A.cards.deal(A.run_.fair("card", A.deck.offer), "Pick a card", A.cards.show_held)
		"gun": A.cards.guns(A.cards.show_held)
		"style": A.cards.styles("Echo learns another way to fight")
		"heart": A.kit.hearts += 1
	if not id in ["card", "gun", "style"]: A.hud.say(Purse.WARES[id][0] + ": yours for this run")

## Every frame.
func show_body(dt: float) -> void:
	if not visible: return
	t += dt
	for f: Dictionary in folk: var d: Vector3 = A.kit.pos - f.at; f.k = move_toward(f.k, 1.0 if d.length() < 5.0 and A.kit.visible and not A.flight.busy() else 0.0, dt * 4); f.rig.live(dt, d, f.k, f.dir)
	for g: Dictionary in goods:
		g.pop = maxf(0, g.pop - dt * 4); var on: bool = focus.get("n", -1) == g.n and focus.get("what") == "good"; var m: MeshInstance3D = g.thing; m.position = Vector3(0, 1.62 + sin(t * 2.0 + g.n) * .07 + (.12 if on else 0.0), 0); g.turn = g.get("turn", 0.0) + dt * 14.0 * minf(1, g.pop); m.rotation.y = sin(t * 1.3 + g.n) * .55 + g.turn; m.scale = Vector3.ONE * (1.0 + .16 * float(on) + .22 * minf(1, g.pop))
		if g.done and g.pay == "gems": m.visible = false

# --- shapes

func _shapes() -> void:
	var c := Craft.new(61); var st := Color("a3949a"); var gold := Color("f0b440"); var dark := Color("6b5a78")
	c.turned(Vector3.ZERO, [[.80, -.1, dark], [.80, .12, st.darkened(.12)], [.60, .18, st], [.42, .26, st.darkened(.06)], [.36, .74, st], [.52, .84, gold, .15], [.56, .98, gold, .15], [.46, 1.02, st.lightened(.1)], [0, 1.02, st.lightened(.1)]], 8, .2); foot = c.done()
	_make("flask", func(b: Craft) -> void: _flask(b, Vector3.ZERO, 1.0)); _make("flask2", func(b: Craft) -> void: _flask(b, Vector3(-.24, 0, 0), .8); _flask(b, Vector3(.26, .05, .05), .8))
	_make("heart", func(b: Craft) -> void: _heart(b, Color("ff5c6b"))); _make("heart_", func(b: Craft) -> void: _heart(b, Color("ff5c6b")))
	_make("choice", func(b: Craft) -> void: for i in 4: _card(b, Basis(Vector3.BACK, .42 - i * .28), [Color("35c8ff"), Color("8f7bff"), Color("ffb52e"), Color("4df29e")][i], .035 * i))
	_make("start", func(b: Craft) -> void: _card(b, Basis(Vector3.BACK, .10), Color("ffb52e"), 0.0); b.crystal(Vector3(.30, .42, .06), .10, .42, Vector3(.1, 0, 0), Color("fff0b8"), 4, .7))
	_make("card_", func(b: Craft) -> void: _card(b, Basis(Vector3.BACK, -.08), Color("35c8ff"), 0.0))
	_make("gun_", func(b: Craft) -> void: b.slab(Vector3(-.06, .10, 0), Vector3(.80, .22, .20), Basis(), Color("3b4a86"), .0, .12); b.slab(Vector3(.30, .10, 0), Vector3(.46, .13, .24), Basis(), Color("5fe6ff"), .0, .15, .5); b.slab(Vector3(-.30, -.18, 0), Vector3(.20, .44, .17), Basis(Vector3.BACK, -.28), Color("2a2f5e"), .0, .15); b.slab(Vector3(-.12, .25, 0), Vector3(.36, .08, .12), Basis(), Color("ffb52e"), .0, .2, .15); b.slab(Vector3(.58, .10, 0), Vector3(.08, .20, .26), Basis(), Color("ffb52e"), .0, .2, .15))
	_make("style_", func(b: Craft) -> void: b.slab(Vector3(0, .02, 0), Vector3(.62, .46, .20), Basis(), Color("7a5cf0"), .0, .22, .1); b.slab(Vector3(0, -.18, .06), Vector3(.34, .20, .20), Basis(), Color("d8ccff"), .0, .25, .1); for s: float in [-1.0, 1.0]: b.crystal(Vector3(s * .22, .20, 0), .13, .46, Vector3(0, 0, -s * .22), Color("7a5cf0"), 4, .2); b.slab(Vector3(s * .15, .04, .11), Vector3(.15, .055, .05), Basis(Vector3.BACK, s * .30), Color("ffffff"), .0, .2, .9))
	_make("blade_", func(b: Craft) -> void: b.slab(Vector3(0, -.22, 0), Vector3(.78, .24, .34), Basis(Vector3.UP, .2), Color("6f86a8"), .0, .2); b.crystal(Vector3(0, .02, 0), .13, .95, Vector3(.25, 0, 0), Color("d8f6ff"), 4, .5); b.slab(Vector3(.0, .02, 0), Vector3(.36, .09, .14), Basis(Vector3.BACK, -.3), Color("ffb52e"), .0, .2, .1))
	_make("guns_", func(b: Craft) -> void: b.turned(Vector3(0, -.42, 0), [[0, 0, Color("3a7f90")], [.30, 0, Color("3a7f90")], [.36, .16, Color("5fb0bd")], [.36, .46, Color("5fb0bd")], [.24, .60, Color("3a7f90")], [.28, .66, Color("ffb52e"), .2], [.28, .74, Color("ffb52e"), .2], [0, .74, Color("ffb52e"), .2]], 9); b.cluster(Vector3(0, .30, 0), .55, Color("5fe6ff"), 4, .8))
	_make("speed_", func(b: Craft) -> void: for i in 3: var x := -.34 + i * .32; b.slab(Vector3(x, .16, 0), Vector3(.13, .52, .14), Basis(Vector3.BACK, .75), Color("4df29e").lightened(i * .16), .0, .2, .35); b.slab(Vector3(x, -.16, 0), Vector3(.13, .52, .14), Basis(Vector3.BACK, -.75), Color("4df29e").lightened(i * .16), .0, .2, .35))
func _make(id: String, how: Callable) -> void: var c := Craft.new(id.length() * 7); how.call(c); meshes[id] = c.done()
func _flask(c: Craft, p: Vector3, s: float) -> void:
	var g := Color("35e08e"); var glass := Color("c9fff0"); c.turned(p + Vector3(0, -.44 * s, 0), [[0, 0, g.darkened(.15), .3], [.24 * s, .02 * s, g.darkened(.15), .3], [.34 * s, .22 * s, g, .45], [.30 * s, .42 * s, g.lightened(.2), .6], [.15 * s, .58 * s, glass, .3], [.13 * s, .76 * s, glass, .3], [.19 * s, .78 * s, Color("ffb52e"), .1], [.19 * s, .88 * s, Color("ffb52e"), .1], [.10 * s, .89 * s, Color("8a5a3c")], [.09 * s, 1.0 * s, Color("8a5a3c")], [0, 1.0 * s, Color("8a5a3c")]], 9)
func _heart(c: Craft, col: Color) -> void:
	var pts: Array = []; for i in 18: var a := TAU * i / 18; pts.append(Vector3(16 * pow(sin(a), 3), 13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a) + 2, 0) * .030)
	for i in 18:
		var a: Vector3 = pts[i]; var b: Vector3 = pts[(i + 1) % 18]
		for s: float in [-1.0, 1.0]: var z := Vector3(0, 0, .10 * s); var m := Vector3(0, .05, .24 * s); c.tri(a + z, b + z, a.lerp(m, .45) + z * .9, col, Vector3((a.x + b.x) * .5, .2, s * .5), .25); c.tri(b + z, b.lerp(m, .45) + z * .9, a.lerp(m, .45) + z * .9, col.lightened(.10), Vector3(a.x * .4, .2, s), .25); c.tri(a.lerp(m, .45) + z * .9, b.lerp(m, .45) + z * .9, m, col.lightened(.18), Vector3(0, 0, s), .3)
		c.quad(a + Vector3(0, 0, .10), b + Vector3(0, 0, .10), b - Vector3(0, 0, .10), a - Vector3(0, 0, .10), col.darkened(.15), (a + b), .2)
func _card(c: Craft, b: Basis, tint: Color, z: float) -> void:
	var o := b * Vector3(0, .14, 0) + Vector3(0, -.10, z); c.slab(o, Vector3(.58, .84, .035), b, Color("1b2146"), .0, .05); c.slab(o, Vector3(.64, .90, .022), b, tint, .0, .05, .35); for s: float in [-1.0, 1.0]: c.crystal(o + b * Vector3(0, -.20, .02 * s), .12, .40, Vector3.ZERO, tint.lightened(.3), 4, .8)
