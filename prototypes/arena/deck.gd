extends Node3D
## What you pick up on a run. Every card, which ones you hold, and what each one does in a fight. cards.gd shows them.

const T := preload("res://tune.gd"); const Fx := preload("res://fx.gd")
const SUPERS := ["star", "wind", "ice"]   # in the order of the looks in power.gd
## id: what it belongs to, name, what it does, how many you can hold, the super it needs
const LIST := {
	"star": ["Super", "Twinstar", "A spinning star that throws everyone outwards.", 1, ""],
	"wind": ["Super", "Cyclone", "A twister that drags everyone into the middle.", 1, ""],
	"ice": ["Super", "Crystalfall", "A giant crystal that freezes everyone.", 1, ""],
	"binary": ["Twinstar", "Binary star", "Echo throws a star too.", 1, "star"],
	"hunt": ["Cyclone", "Restless wind", "The twister goes after whoever it missed.", 1, "wind"],
	"shatter": ["Crystalfall", "Shatter", "The crystals blow up when they go.", 1, "ice"],
	"dash": ["Dash", "Third wind", "One more dash in a row.", 2, ""],
	"trail": ["Dash", "Razor trail", "Your dash leaves a line that cuts whoever touches it.", 1, ""],
	"stay": ["Echo", "Stay a while", "Echo stays twice as long.", 1, ""],
	"last": ["Echo", "Last word", "Echo goes out with a blast.", 1, ""],
	"wave": ["Blade", "Flying edge", "Your third cut flies across the island.", 1, ""],
	"again": ["Slam", "Aftershock", "Every slam hits twice.", 1, ""],
	"skip": ["Guns", "Skip shot", "Your shots jump on to a second enemy.", 1, ""],
	"heart": ["Body", "Spare heart", "One more heart.", 2, ""],
	"fill": ["Gold bar", "Bright side", "The gold bar fills twice as fast.", 1, ""],
	# six families. Every further card of one makes that family stronger
	"wire": ["Volt", "Live wire", "Your hits build up. Then lightning jumps to someone else.", 1, ""],
	"rod": ["Volt", "Lightning rod", "Lightning strikes around Echo.", 1, ""],
	"static": ["Volt", "Static", "Dash past enemies to charge them. Cut one, and all of them go off.", 1, ""],
	"storm": ["Volt", "Thunderhead", "After your super, lightning keeps falling.", 1, ""],
	"soaker": ["Tide", "Soaker", "Your shots soak. Soaked enemies are slow and slide far.", 1, ""],
	"rip": ["Tide", "Riptide", "When Echo leaves, a wave drags everyone in.", 1, ""],
	"wake": ["Tide", "Wake", "Your dash washes bullets away.", 1, ""],
	"flood": ["Tide", "Flood", "Your super sends a wave that sweeps everyone to the edge.", 1, ""],
	"seeds": ["Bloom", "Seeds", "Keep shooting someone, and a flower bursts on them.", 1, ""],
	"pot": ["Bloom", "Flowerpot", "Echo leaves a flower behind, and it shoots.", 1, ""],
	"petals": ["Bloom", "Petals", "Dash through a bullet to pick a petal. Eight petals are a heart.", 1, ""],
	"garden": ["Bloom", "Garden", "A heart grows where your super lands. Fetch it before it wilts.", 1, ""],
	"chain": ["Nova", "Chain reaction", "Whoever you shoot down bursts, and can set off the next.", 1, ""],
	"bound": ["Nova", "Bound", "Echo ties enemies together. Hurt one, and the others feel it.", 1, ""],
	"billiards": ["Nova", "Billiards", "Dash into an enemy to knock it into its friends.", 1, ""],
	"perpetual": ["Nova", "Perpetual", "Everyone your super takes down fills the gold bar again.", 1, ""],
	"rungun": ["Swift", "Run and gun", "Your guns speed up while you keep running.", 1, ""],
	"sling": ["Swift", "Slingshot", "Dash through Echo: you fly further, get the dash back, and hit twice as hard.", 1, ""],
	"heels": ["Swift", "Charged heels", "Every dash loads two gold shots.", 1, ""],
	"over": ["Swift", "Overdrive", "After your super, everyone but you is slow.", 1, ""],
	"stereo": ["Twin", "Stereo", "Echo fires your gun as well.", 1, ""],
	"standin": ["Twin", "Stand-in", "Enemies go for Echo, not for you.", 1, ""],
	"second": ["Twin", "Second twin", "Dash again, and the first Echo stays and shoots.", 1, ""],
	"cast": ["Twin", "Full cast", "Your super calls four more twins.", 1, ""],
	# fusions: two neighbouring families in one card
	"conductor": ["Volt + Tide", "Conductor", "Lightning on a soaked enemy hits every soaked enemy.", 1, ""],
	"rain": ["Tide + Bloom", "Spring rain", "Soaked enemies leave a flower that bursts and soaks.", 1, ""],
	"bouquet": ["Bloom + Twin", "Bouquet", "Your flowers shoot Echo's gun.", 1, ""],
	"blur": ["Twin + Swift", "Blur", "A twin runs every dash again and cuts who is in the way.", 1, ""],
	"comet": ["Swift + Nova", "Comet", "The second dash in a row lands like a slam.", 1, ""],
	"overload": ["Nova + Volt", "Overload", "Everyone you take down throws lightning at two others.", 1, ""],
}
const Family := preload("res://family.gd")
var A
var held: Array = []; var supers: Array = [0]
var edges: Array = []; var trails: Array = []   # [node, place, way, age, who it hit]; [from, to, time left, time to the next cut]
var _again := false

func n(id: String) -> int: return held.count(id)
func tint(id: String) -> Color:
	if Family.PAIR.has(id): return Family.COLOR[Family.PAIR[id][0]]
	if Family.COLOR.has(LIST[id][0]): return Family.COLOR[LIST[id][0]]
	match LIST[id][0]:
		"Twinstar", "Dash": return Fx.CYAN
		"Cyclone": return A.power.WIND
		"Crystalfall", "Guns": return A.power.ICE
		"Echo": return Fx.VIOLET
		"Body": return Color(1.0, .36, .42)
		"Super": return A.power.tone("kit", SUPERS.find(id))
	return Fx.GOLD

## A run starts with nothing, not even a super. Practice always has one.
func empty(practice: bool) -> void: held.clear(); supers = [0] if practice else []; clear(); A.fam.petals = 0
## What Tully sold you for this run.
func more(id: String) -> int: return A.purse.bought.get(id, 0) if A.mode == "fight" else 0
func harder(how: String, who := "kit") -> float: return A.fam.harder(how, who) * (1.0 + .20 * more("blade") if how in ["cut", "slash", "slam", "mark", "kick"] else 1.0 + .20 * more("guns") if how in ["shot", "loaded"] else 1.0)
func quick() -> float: return 1.0 + .08 * more("speed") + .05 * A.fam.count("Swift")
func clear() -> void: edges.clear(); trails.clear(); A.fam.clear()

func can(id: String) -> bool:
	if id in SUPERS: return not supers.has(SUPERS.find(id))
	if Family.PAIR.has(id) and not Family.PAIR[id].all(func(f: String) -> bool: return A.fam.count(f) > 0): return false
	var q: Array = LIST[id]; return n(id) < q[3] and (q[4] == "" or supers.has(SUPERS.find(q[4])))

## What a way to the next island can promise. Only things there are still cards for, and first of all a family you have begun.
const GROUPS := {"Super": ["Super", "Twinstar", "Cyclone", "Crystalfall"], "Volt": ["Volt"], "Tide": ["Tide"], "Bloom": ["Bloom"], "Nova": ["Nova"], "Swift": ["Swift"], "Twin": ["Twin"], "Moves": ["Dash", "Guns", "Blade", "Slam", "Echo"], "Body": ["Body", "Gold bar"]}
func groups() -> Array:
	var out: Array = GROUPS.keys().filter(func(g: String) -> bool: return LIST.keys().any(func(id: String) -> bool: return LIST[id][0] in GROUPS[g] and can(id))); out.shuffle()
	var kin: Array = out.filter(func(g: String) -> bool: return A.fam.count(g) > 0); if kin.size() and randf() < .75: out.erase(kin[0]); out.insert(randi() % mini(2, out.size() + 1), kin[0])
	return out if out.size() else ["Body"]

## Three cards to choose from. The first choice of a run is your super. After that: often a fusion if you have both halves, one that fits what you hold, sometimes something about supers, and the rest from anywhere.
func offer(promise := "") -> Array:
	if supers.is_empty(): return SUPERS.duplicate()
	var about: Array = []; var fuse: Array = []; var kin: Array = []; var rest: Array = []; var out: Array = []; var ids: Array = LIST.keys().filter(can); ids.shuffle()
	if promise != "":   # the card the way here promised is always among them
		for id: String in ids: if LIST[id][0] in GROUPS[promise]: out.append(id); ids.erase(id); break
	for id: String in ids: (fuse if Family.PAIR.has(id) else about if id in SUPERS or LIST[id][4] != "" else kin if A.fam.count(LIST[id][0]) > 0 else rest).append(id)
	if fuse.size() and randf() < .55: out.append(fuse[0])
	if kin.size() and out.size() < 2 and randf() < .8: out.append(kin.pop_front())
	if about.size() and out.size() < 3 and randf() < .35: out.append(about.pop_front())
	var had: Array = out.map(func(id: String) -> String: return LIST[id][0])
	for id: String in rest: if out.size() < 3 and not had.has(LIST[id][0]): out.append(id); had.append(LIST[id][0])   # three different things, if there are three
	for id: String in rest + kin + about + fuse: if out.size() < 3 and not out.has(id): out.append(id)
	out.shuffle(); return _fourth(out)

## Bought at home: one card more to choose from.
func _fourth(out: Array) -> Array:
	if A.mode != "fight" and A.mode != "home" or not A.purse.has("choice"): return out
	var left: Array = LIST.keys().filter(func(id: String) -> bool: return can(id) and not out.has(id)); if left.size(): out.append(left.pick_random())
	return out

func take(id: String) -> void:
	if not can(id): return
	if id in SUPERS: supers.append(SUPERS.find(id))
	else: held.append(id)
	A.fam.recount(); if id == "heart": A.kit.hearts += 1
	if id == "dash": A.kit.charges += 1

## Every card you hold, supers first, to show in the corner.
func all() -> Array: return supers.map(func(i: int) -> String: return SUPERS[i]) + held

# --- what they do

func step(dt: float) -> void:
	for i in range(edges.size() - 1, -1, -1):
		var e: Array = edges[i]; e[3] += dt; e[1] += e[2] * 27.0 * dt; var gone: bool = e[3] > .42 or A.ground(e[1]) < 0 and e[3] > .05
		if is_instance_valid(e[0]): e[0].global_position = e[1] + Vector3(0, .9, 0)
		for f: Node3D in A.near(e[1], 1.5):
			if e[4].has(f) or f.ball.size() or f.up() and not f.light(): continue
			e[4].append(f); A.cut_plane = Vector3(.1, 1, .1).normalized()
			if f.hurt(T.v.cut_dmg3 * .8, "slash", f.pos - e[2], "kit"): f.push(e[2] * 4); f.stun(.12); A.kit.contact(f, e[2], "cut1"); A.sfx.play("cut", .8, 1.2, .06, .03)
		if gone: if is_instance_valid(e[0]): e[0].visible = false
		if gone: edges.remove_at(i)
	for i in range(trails.size() - 1, -1, -1):
		var q: Array = trails[i]; q[2] -= dt; q[3] -= dt
		if q[3] <= 0:
			q[3] = .22
			for f: Node3D in A.foes.duplicate():
				if f.gone or f.waiting() or f.up() or A.off_line(f.pos, q[0], q[1]) > f.r + .30: continue
				A.cut_plane = Vector3(randf() - .5, 1, randf() - .5).normalized()
				if f.hurt(16.0, "twincut", f.pos + (q[0] - q[1]), "kit"): f.stun(.10); var a := randf() * PI; A.fx.slit(f.center(), Vector3(cos(a), sin(a) * .8, -sin(a) * .5), 1.0 + f.r, Fx.CYAN, .12); A.fx.bleed(f.center(), 3 if not f.dry else 0, Vector3(cos(a), 0, -sin(a)), 8); A.sfx.play("slice", .5, 1.3, .1, .05)
		if q[2] <= 0: trails.remove_at(i)

func third_cut(p: Vector3, d: Vector3) -> void:
	if not n("wave"): return
	var z := d.cross(Vector3.UP); var q: Array = A.power.put(8, Transform3D(Basis(d * 1.5, Vector3.UP, -z * 1.9), p + d * 1.2 + Vector3(0, .9, 0)), .46, 3.0, true); edges.append([q[0], p + d * 1.2, d, 0.0, []]); A.sfx.play("swing3", .8, 1.35)

func dashed(from: Vector3, to: Vector3) -> void:
	A.fam.dashed(from, to)
	var d := to - from; d.y = 0; var l := d.length()
	if not n("trail") or l < 1: return
	d /= l; A.power.put(9, Transform3D(Basis(d * (l * .5 + .4), Vector3.UP, d.cross(Vector3.UP) * .75), (from + to) * .5 + Vector3(0, .10, 0)), 1.7, 2.0, true); trails.append([from, to, 1.5, .10])

func slammed(p: Vector3, r: float, dmg: float, pop: float, big: bool) -> void:
	if not n("again") or _again: return
	A.fx.later(.30, func() -> void: _again = true; A.shock(p, r * 1.35, dmg * .7, "slam", pop, big); _again = false)

func echo_left(p: Vector3) -> void:
	A.fam.echo_left(p)
	if not n("last"): return
	A.power.boom(p + Vector3(0, .8, 0), 2.0, 1.0); A.cut_plane = Vector3.ZERO; A.shots.clear_near(p, 3.0)
	for f: Node3D in A.near(p, 3.0): var d: Vector3 = f.pos - p; d.y = 0; f.hurt(75.0, "nova", p, "echo"); if not f.gone: f.push(d.normalized() * 8); f.stun(.3); f.launch(5.0)

## A shot that has hit someone looks for someone else.
func shot_hit(f: Node3D, _p: Vector3, _d: Vector3, dmg: float, who: String, hot: bool, jumped: bool, gun: String) -> void:
	A.fam.shot(f, dmg)
	if not n("skip") or jumped: return
	if gun in ["beam", "lob", "disc"]: _spare += dmg; if _spare < 24.0: return   # these hit all the time, so one in a few jumps on
	if gun in ["beam", "lob", "disc"]: dmg = _spare; _spare = 0
	var to: Node3D; var best := 7.0
	for o: Node3D in A.foes: if o != f and not o.gone and not o.waiting() and o.pos.distance_to(f.pos) < best: best = o.pos.distance_to(f.pos); to = o
	if not to: return
	var d: Vector3 = to.pos - f.pos; d.y = 0; d = d.normalized(); var p: Vector3 = Vector3(f.pos.x, .8, f.pos.z) + d * (f.r + .25); var b: Array = A.shots.fire(p, d * float(T.v.shot_speed), dmg * .7, who, p, hot); b[9] = true; b[11] = [f]; A.fx.star(p, .7, A.power.ICE, .07)
var _spare := 0.0
## How much faster this one's gun fires.
func haste(who: String) -> float: return A.fam.haste(who)

## Kit's super has gone off. Echo looks for a crowd it missed.
func super_hit(at: Vector3, l: int) -> void:
	A.fam.super_hit(at)
	if l != 0 or not n("binary") or A.echo.dancing: return
	var to := at; var top := 0
	for f: Node3D in A.foes:
		if f.gone or f.waiting() or f.pos.distance_to(at) < T.v.nova_size * .9 or f.pos.distance_to(at) > 13: continue
		var c: int = A.near(f.pos, 2.6).size(); if c > top: top = c; to = Vector3(f.pos.x, 0, f.pos.z)
	A.fx.later(.12, func() -> void: A.echo.throw_star(A.back_on(to)))
