extends Node3D
## Six families of cards and the six fusions between neighbours: what each of them does in a fight. deck.gd says which cards you hold.
## Everything here that hurts by itself (lightning, petals, a tie) never sets off another card of the same kind, so nothing runs away.

const T := preload("res://tune.gd"); const Fx := preload("res://fx.gd"); const Hero := preload("res://hero.gd")
const COLOR := {"Volt": Color(1.0, .90, .16), "Tide": Color(.16, .52, 1.0), "Bloom": Color(.36, .95, .50), "Nova": Color(.80, .36, 1.0), "Swift": Color(.36, .92, .88), "Twin": Color(.56, .44, 1.0)}
## what every further card of a family adds
const MORE := {"Volt": "Lightning jumps once more", "Tide": "Soaked enemies get slower", "Bloom": "Flowers burst wider", "Nova": "Bursts reach further", "Swift": "You run faster", "Twin": "Echo stays longer"}
## a fusion needs a card of both
const PAIR := {"conductor": ["Volt", "Tide"], "rain": ["Tide", "Bloom"], "bouquet": ["Bloom", "Twin"], "blur": ["Twin", "Swift"], "comet": ["Swift", "Nova"], "overload": ["Nova", "Volt"]}
const SIDE := ["after", "thread", "zap", "petal", "tie", "splash", "chain"]   # what happens by itself: it sets off nothing
const PETALS := 8
var A
var bolts: Array = []; var waves: Array = []; var washes: Array = []; var blooms: Array = []; var pots: Array = []; var flashes: Array = []; var shades: Array = []; var heart := {}
var petals := 0; var wire := 0.0; var rod_t := 0.0; var storm := 0.0; var storm_t := 0.0; var run_k := 0.0; var hard := false; var hard_t := 0.0; var super_at := -9.0; var dash_at := -9.0; var knocked: Array = []; var slung := false; var stereo := 0.0
static var _poses := {}   # the two shapes a shade can have, made once
var _mm := MultiMeshInstance3D.new(); var _any := false; var _count := {}

func setup(arena) -> void:
	A = arena; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2, 2); mm.mesh = q; mm.instance_count = 170; mm.visible_instance_count = 0
	var m := ShaderMaterial.new(); m.shader = preload("res://family.gdshader"); m.render_priority = 2; _mm.multimesh = mm; _mm.material_override = m; _mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _mm.custom_aabb = AABB(Vector3(-900, -60, -900), Vector3(1800, 160, 1800)); add_child(_mm); _bake()

## The deck changed. Counted once here, because these are asked for all the time.
func recount() -> void:
	_count.clear(); _any = false
	for id: String in A.deck.held:
		var g: String = A.deck.LIST[id][0]
		if PAIR.has(id): for f: String in PAIR[id]: _count[f] = _count.get(f, 0) + 1
		elif COLOR.has(g): _count[g] = _count.get(g, 0) + 1
		else: continue
		_any = true
func count(f: String) -> int: return _count.get(f, 0)
func n(id: String) -> int: return A.deck.n(id) if _any else 0
func clear() -> void:
	for s: Dictionary in shades: s.node.queue_free()
	for a: Array in [bolts, waves, washes, blooms, pots, flashes, shades, knocked]: a.clear()
	heart = {}; wire = 0; storm = 0; rod_t = 0; hard = false; run_k = 0; super_at = -9; dash_at = -9
	recount()

# --- what the rest of the game asks

func jumps() -> int: return maxi(0, count("Volt") - 1)
func wide() -> float: return 1.0 + .12 * count("Nova")
## How fast a soaked enemy still is.
func drag(f: Node3D) -> float: return 1.0 if f.soaked <= 0 else .85 if f.guard > 0 else maxf(.30, .68 - .07 * count("Tide"))
func haste(who: String) -> float: return 1.0 + .40 * run_k if who == "kit" and _any else 1.0
## The next blow after a sling is twice as hard: everyone caught in it, not only the first.
func harder(how: String, who: String) -> float:
	if who != "kit" or not (hard or hard_t > 0) or how in SIDE or how in ["nova", "twin", "shot"]: return 1.0
	if hard: hard = false; hard_t = .07; A.fx.star(A.kit.pos + Vector3(0, 1, 0), 1.6, COLOR.Swift, .12)
	return 2.0
## Who an enemy is after.
func prey(f: Node3D) -> Vector3: return A.echo.pos if _any and A.echo.on and n("standin") and f.guard <= 0 and f.pos.distance_to(A.echo.pos) < 11 else A.kit.pos

# --- hits, and enemies going down

func hit(f: Node3D, dmg: float, how: String, who: String) -> void:
	if not _any or who != "kit" and who != "echo" or how in SIDE: return
	if n("wire") and how != "nova" and how != "twin":
		wire = minf(wire + dmg, 64)
		if wire >= 32: wire -= 32; _spark(f)
	if n("bound"):
		if who == "echo": f.tied = 4.0
		if f.tied > 0:
			var k := 0
			for o: Node3D in A.foes.duplicate(): if o != f and o.tied > 0 and not o.gone and k < 5: k += 1; o.hurt(minf(dmg, 120) * .33 * wide(), "tie", f.pos, who)
	if f.charged > 0 and who == "kit" and how in ["cut", "slash", "slam", "mark"]: _set_off(f)

func _spark(f: Node3D) -> void:
	var p: Vector3 = f.center(); var id := f.get_instance_id(); var to := _next(p, [id])
	if to: zap(p, to, 15, jumps(), [id])
	else: zap(p + Vector3(randf_range(-1.5, 1.5), 5, 0), f, 10, 0)

func _next(p: Vector3, done: Array, reach := 6.0) -> Node3D:
	var out: Node3D; var d := reach
	for o: Node3D in A.foes: if not o.gone and not o.waiting() and not done.has(o.get_instance_id()): var l := Vector2(o.pos.x - p.x, o.pos.z - p.z).length(); if l < d: d = l; out = o
	return out

## Lightning from here into this one, and on to others.
func zap(p: Vector3, f: Node3D, dmg: float, more := 0, done: Array = []) -> void:
	if f.gone or f.waiting(): return
	var c: Vector3 = f.center(); var wet: bool = f.soaked > 0; done.append(f.get_instance_id()); _bolt(p, c); A.sfx.play("zap", .55, 1.0, .10, .04); A.fx.burst(c, 5, COLOR.Volt, 11, Vector3.ZERO, .05); A.fx.star(c, .9, Fx.WHITE, .08); A.fx.light(c, COLOR.Volt, 2.5, .10, 5); f.hurt(dmg, "zap", p, "kit"); if not f.gone: f.stun(.10)
	if wet and n("conductor"):   # through the water, into every other one that is wet
		for o: Node3D in A.foes.duplicate(): if not o.gone and o.soaked > 0 and not done.has(o.get_instance_id()): done.append(o.get_instance_id()); _bolt(c, o.center(), .30); A.fx.star(o.center(), .9, COLOR.Tide, .10); o.hurt(dmg * .8, "zap", c, "kit")
	if more > 0: A.fx.later(.05, func() -> void: var to := _next(c, done); if to: zap(c, to, dmg * .85, more - 1, done))

## Out of the sky.
func strike(f: Node3D, dmg: float) -> void:
	A.fx.ring(f.pos, 1.5, COLOR.Volt, .24); A.fx.light(f.pos + Vector3(0, 1, 0), COLOR.Volt, 4, .12, 7); zap(f.center() + Vector3(randf_range(-2, 2), 9, randf_range(-1, 1)), f, dmg, jumps()); if not f.gone: f.stun(.2)
func _bolt(a: Vector3, b: Vector3, life := .20) -> void: if bolts.size() < 34: bolts.append([a, b, 0.0, life, randf() * 40])

func _set_off(first: Node3D) -> void:
	var all: Array = A.foes.filter(func(o: Node3D) -> bool: return not o.gone and o.charged > 0); all.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.pos.distance_squared_to(first.pos) < b.pos.distance_squared_to(first.pos)); var from: Vector3 = A.kit.pos + Vector3(0, .9, 0)
	for o: Node3D in all: o.charged = 0
	for i in all.size():
		var o: Node3D = all[i]; var p := from; from = o.center(); A.fx.later(.02 + i * .035, func() -> void: if is_instance_valid(o) and not o.gone: zap(p, o, 44, jumps()); A.fx.burst(o.center(), 12, COLOR.Volt, 15, Vector3.ZERO, .06))
	A.freeze(.03); A.kick(Vector3(0, 0, .12))

func shot(f: Node3D, dmg: float) -> void:
	if not _any: return
	if n("soaker"): soak(f)
	if n("seeds") and not f.gone:
		f.sprout += dmg
		if f.sprout >= 46: f.sprout = 0; _plant(f.pos, f)

func soak(f: Node3D, t := 4.5) -> void:
	if f.gone: return
	if f.soaked <= 0: A.fx.burst(f.center(), 7, COLOR.Tide, 7, Vector3.ZERO, .07, 6)
	f.soaked = maxf(f.soaked, t)

## An enemy went down.
func fell(f: Node3D, how: String, who: String) -> void:
	if not _any or who != "kit" and who != "echo": return
	var p := Vector3(f.pos.x, 0, f.pos.z); var c: Vector3 = f.center()
	if n("chain") and how in ["shot", "loaded", "chain"]: A.fx.later(.10, func() -> void: _pop(c))
	if n("perpetual") and how in ["nova", "after"]: A.meter = minf(T.v.twin_need, A.meter + T.v.twin_need * .08); A.fx.star(c, 1.5, Fx.GOLD, .14); A.fx.burst(c, 10, Fx.GOLD, 9, Vector3.UP, .07, 6)
	if n("rain") and f.soaked > 0: _plant(p, null)
	if n("overload"): for i in 2: A.fx.later(.06 + .05 * i, func() -> void: var to := _next(c, _hot, 8.0); if to: _hot.append(to.get_instance_id()); zap(c, to, 30, jumps()))
var _hot: Array = []   # struck a moment ago, so the lightning spreads out

func _pop(c: Vector3) -> void:
	var r := 2.2 * wide(); flashes.append([c, r * 1.05, 0.0, .30, 0.0]); A.fx.ring(Vector3(c.x, 0, c.z), r * 1.2, COLOR.Nova, .28); A.fx.burst(c, 16, COLOR.Nova, 14, Vector3.ZERO, .07); A.fx.light(c, COLOR.Nova, 4, .14, 7); A.sfx.play("boom", .7, 1.25, .08, .04); A.kick(Vector3(randf() - .5, 0, .8) * .14)
	for f: Node3D in A.near(c, r): var d := Vector3(f.pos.x - c.x, 0, f.pos.z - c.z).normalized(); f.hurt(42, "chain", c, "kit"); if not f.gone: f.push(d * 5); f.stun(.15)

# --- flowers

## On an enemy, or on the floor where one went down.
func _plant(p: Vector3, f: Node3D) -> void: if blooms.size() < 24: blooms.append({"pos": p, "foe": f, "t": 0.0, "sec": .65 if f else .34, "wet": f == null}); A.sfx.play("bloom", .35, 1.5, .08, .06)
func _unfold(b: Dictionary) -> void:
	var p: Vector3 = b.pos + Vector3(0, .7, 0); var r := (2.7 if b.wet else 2.1) * (1.0 + .10 * count("Bloom")); flashes.append([p, r, 0.0, .28, 1.0]); A.fx.burst(p, 16, COLOR.Bloom, 11, Vector3.ZERO, .08, 5); A.fx.burst(p, 10, Fx.WHITE, 8, Vector3.ZERO, .09, 5); A.fx.ring(b.pos, r * 1.15, COLOR.Bloom, .28); A.sfx.play("bloom", .7, 1.0, .06, .04)
	for f: Node3D in A.near(p, r): var d := Vector3(f.pos.x - p.x, 0, f.pos.z - p.z).normalized(); f.hurt(66 if b.wet else 36, "petal", p, "kit"); if not f.gone: f.push(d * 3); f.stun(.15); if b.wet: soak(f)
	if n("bouquet"): var k: int = {"clap": 3, "long": 3, "lob": 3, "hum": 8}.get(A.guns[1], 6); var a0 := randf() * TAU; for i in k: var d := Vector3(cos(a0 + TAU * i / k), 0, sin(a0 + TAU * i / k)); borrow(p, d, p + d * 4.0, .6)

## Echo's gun in other hands: flowers and shades. Beams and discs need a real hand, so those shoot sparks.
func borrow(p: Vector3, d: Vector3, at: Vector3, strength: float) -> float:
	var gun: String = A.guns[1]; if gun in ["beam", "disc"]: gun = "spark"
	A.armory.weak = strength; A.armory.fire(p, d, gun, "echo", false, 9, at); A.armory.weak = 1.0; return 1.0 / float(T.v[gun + "_rate"])

func petal(p: Vector3) -> void:
	if not n("petals"): return
	petals += 1; A.fx.burst(p, 8, COLOR.Bloom, 7, Vector3.UP, .08, 5); A.sfx.play("bloom", .5, 1.0 + .1 * petals)
	if petals >= PETALS and A.kit.hearts < A.hearts_max(): petals = 0; A.kit.heal(1)
	petals = mini(petals, PETALS)

# --- dashes

## Before Echo moves to where the dash begins. Returns how much further this one goes.
func dash_starts(from: Vector3, to: Vector3) -> float:
	knocked.clear(); slung = false
	if not _any or not A.echo.on: return 0.0
	if n("second") and A.echo.age > .12 and A.style != "encore": _shade(A.echo.pos, 2.6, A.echo.facing); A.fx.ring(A.echo.pos, 1.4, COLOR.Twin, .25)
	if n("sling") and A.off_line(A.echo.pos, from, to) < 1.25 and from.distance_to(A.echo.pos) > 1.3:
		slung = true; hard = true; A.kit.charges = minf(A.dashes_max(), A.kit.charges + 1); A.sfx.play("slip", .7, 1.5); A.fx.line(from + Vector3(0, .7, 0), to + Vector3(0, .7, 0), 1.3, COLOR.Swift, .26, 7); A.fx.star(A.echo.pos + Vector3(0, .9, 0), 1.7, COLOR.Swift, .12); A.did("sling"); return 3.2
	return 0.0

## Every moment of a dash.
func dashing(p: Vector3, d: Vector3) -> void:
	if not _any or not n("billiards"): return
	for f: Node3D in A.near(p, .95):
		if knocked.has(f.get_instance_id()) or f.up() and not f.light(): continue
		knocked.append(f.get_instance_id()); A.cut_plane = Vector3.ZERO; f.hurt(26 * wide(), "kick", p - d, "kit"); A.sfx.play("kick", .9, 1.0); A.fx.star(f.center(), 1.4, COLOR.Nova, .10); A.fx.burst(f.center(), 10, COLOR.Nova, 14, d, .06); A.freeze(.04); A.kick(d * .2)
		if not f.gone: var v: Vector3 = f._toward_a_friend(d) if f.light() else d; f.push(v * 24.0 / maxf(f.give, .5) * (1.0 if f.light() else .4)); f.stun(.35); if f.light(): f.launch(2.2)

func dashed(from: Vector3, to: Vector3) -> void:
	if not _any: return
	var d := to - from; d.y = 0; var l := d.length(); if l < .5: return
	d /= l; var side := d.cross(Vector3.UP)
	if n("heels"): A.kit.load_up(2)
	if n("static"):
		for f: Node3D in A.foes: if not f.gone and not f.waiting() and A.off_line(f.pos, from, to) < f.r + 1.7: f.charged = 6.0; _bolt(Geometry3D.get_closest_point_to_segment(f.center(), from + Vector3(0, .8, 0), to + Vector3(0, .8, 0)), f.center(), .14); A.sfx.play("zap", .35, 1.5, .1, .05)
	if n("wake"):
		washes.append([from, to, 0.0, .62]); A.sfx.play("splash", .7); for i in 4: var p := from.lerp(to, i / 3.0); A.shots.clear_near(p, 1.9); A.fx.later(.18, func() -> void: A.shots.clear_near(p, 2.3))
		for f: Node3D in A.foes: if not f.gone and not f.waiting() and A.off_line(f.pos, from, to) < f.r + 2.2: soak(f); f.push(side * signf(side.dot(f.pos - from)) * 5.0)
	if n("blur"): _shade(from, .60, d, to)
	if n("comet") and A.clock - dash_at < .75: dash_at = -9; A.fx.star(to + Vector3(0, .6, 0), 2.2, COLOR.Nova, .12); A.shock(to, T.v.slam_size * .85 * wide(), T.v.slam_dmg * .65, "slam", 6.0, false)
	else: dash_at = A.clock

func echo_left(p: Vector3) -> void:
	if not _any: return
	if n("rip"):
		waves.append({"pos": p, "r": 6.6, "in": true, "t": 0.0, "hit": []}); A.sfx.play("splash", .9, .85)
		for f: Node3D in A.near(p, 6.6): var v: Vector3 = p - f.pos; v.y = 0; soak(f); f.hurt(16, "splash", f.pos * 2 - p, "echo"); if not f.gone: f.push(v.normalized() * minf(v.length() * 4.2, 25.0)); f.stun(.25)
	if n("pot") and A.ground(p) >= 0:
		if pots.size() >= 3: pots.pop_front()
		pots.append({"pos": p, "left": 5.0 + count("Bloom"), "t": 0.0, "wait": .35, "pulse": 0.0, "seed": randf()}); A.sfx.play("bloom", .6, .9)

## Your super has gone off. Once each time, however many you hold.
func super_hit(at: Vector3) -> void:
	if not _any or A.clock - super_at < 2.2: return
	super_at = A.clock; var p: Vector3 = A.back_on(at)
	if n("storm"): storm = 4.0
	if n("flood"): A.fx.later(.30, func() -> void: waves.append({"pos": p, "r": .5, "in": false, "t": 0.0, "hit": []}); A.sfx.play("splash", 1.1, .7))
	if n("garden"): heart = {"pos": p, "left": 6.0, "t": 0.0}
	if n("over"): A.slip_t = maxf(A.slip_t, 3.0); A.sfx.play("slip", .9, .8); A.fx.ring(A.kit.pos, 4.0, COLOR.Swift, .5)
	if n("cast"): for i in 4: var a := TAU * i / 4 + .785; var q: Vector3 = A.back_on(A.push_out(p + Vector3(cos(a), 0, sin(a)) * 4.6, .5)); A.fx.later(.10 + i * .07, func() -> void: _shade(q, 3.0, (p - q).normalized()))

# --- shades: Echo again, as a cut-out of light

func _bake() -> void:
	if _poses.size(): return
	var rig := Hero.new(); rig.twin = true; add_child(rig); rig.build("echo")
	for q: Array in [["aim", "run"], ["dash", "dash"]]:
		rig.firing = q[0] == "aim"; rig.aim_k = 1.0; rig.mood = q[1]; for i in 20: rig.animate(1.0 / 60, Vector3.ZERO if q[0] == "aim" else Vector3(0, 0, 0))
		var v := PackedVector3Array(); var nn := PackedVector3Array(); var inv: Transform3D = rig.global_transform.affine_inverse()
		for p: MeshInstance3D in rig.parts:
			if not p.mesh or not p.is_visible_in_tree(): continue
			if p == rig.skin: var still: Array = rig.frozen(); v.append_array(still[0]); nn.append_array(still[1]); continue
			var t: Transform3D = inv * p.global_transform
			for s in p.mesh.get_surface_count():
				var a: Array = p.mesh.surface_get_arrays(s); var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var ix: Variant = a[Mesh.ARRAY_INDEX]
				for i in (ix.size() if ix != null and ix.size() else vs.size()): var j: int = ix[i] if ix != null and ix.size() else i; v.append(t * vs[j]); nn.append((t.basis * ns[j]).normalized())
		var out: Array = []; out.resize(Mesh.ARRAY_MAX); out[Mesh.ARRAY_VERTEX] = v; out[Mesh.ARRAY_NORMAL] = nn; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out); _poses[q[0]] = am
	remove_child(rig); rig.free()

func _shade(p: Vector3, life: float, d: Vector3, to := Vector3.INF) -> void:
	if shades.size() > 6: return
	var m := MeshInstance3D.new(); m.mesh = _poses["aim" if to == Vector3.INF else "dash"]; var mat := ShaderMaterial.new(); mat.shader = preload("res://ghost.gdshader"); mat.set_shader_parameter("tint", COLOR.Twin); mat.set_shader_parameter("k", 1.0); m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	m.position = p; m.basis = Basis.looking_at(d if d.length() > .1 else Vector3.FORWARD, Vector3.UP); m.visible = to == Vector3.INF; shades.append({"node": m, "mat": mat, "pos": p, "left": life, "full": life, "wait": .12, "from": p, "to": to, "hit": []}); if to == Vector3.INF: A.sfx.play("echo", .4, 1.3)

func _shades(dt: float) -> void:
	for i in range(shades.size() - 1, -1, -1):
		var s: Dictionary = shades[i]; s.left -= dt; s.mat.set_shader_parameter("k", clampf(s.left / .3, 0.0, 1.0))
		if s.left <= 0: s.node.queue_free(); shades.remove_at(i); continue
		if s.to != Vector3.INF:   # runs the dash again, a moment behind you, and cuts what is in the way
			var k := clampf((s.full - .20 - s.left) / .15, 0, 1); s.node.visible = s.full - s.left > .18; s.node.position = (s.from as Vector3).lerp(s.to, k)
			if k > 0 and s.hit.is_empty():
				s.hit = [0]; A.sfx.play("swing3", .5, 1.3); A.fx.line(s.from + Vector3(0, .8, 0), s.to + Vector3(0, .8, 0), .8, COLOR.Twin, .26, 1, 1.1)
				for f: Node3D in A.foes.duplicate(): if not f.gone and not f.waiting() and A.off_line(f.pos, s.from, s.to) < f.r + .8: A.cut_plane = Hero.normal("dash", (s.to - s.from).normalized()); f.hurt(34, "twincut", s.from, "echo"); A.fx.slit(f.center(), (s.to - s.from).normalized() + Vector3(0, .4, 0), 1.0 + f.r, COLOR.Twin, .14)
			continue
		s.wait -= dt; if s.wait > 0 or A.between: continue
		var f: Node3D = A.closest(s.pos, 12.0); if not f: s.wait = .1; continue
		var d: Vector3 = f.pos - s.pos; d.y = 0; d = d.normalized() if d.length() > .1 else Vector3.RIGHT; s.node.basis = Basis.looking_at(d, Vector3.UP); s.wait = borrow(s.pos + d * .5 + Vector3(0, .85, 0), d, f.pos, .55)

# --- every moment

func step(dt: float) -> void:
	for i in range(bolts.size() - 1, -1, -1): bolts[i][2] += dt; if bolts[i][2] > bolts[i][3]: bolts.remove_at(i)   # lightning can come without a card: from a Lantern Jelly
	if not _any: return
	hard_t -= dt; var kit = A.kit
	if fmod(A.clock, .4) < dt: _hot.clear()
	for f: Node3D in A.foes: f.soaked = maxf(0, f.soaked - dt); f.charged = maxf(0, f.charged - dt); f.tied = maxf(0, f.tied - dt); if f.soaked > 0 and randf() < dt * 7: A.fx.bits.append([f.pos + Vector3(randf_range(-f.r, f.r), f.mid * 1.2, randf_range(-.2, f.r)), Vector3(0, .5, 0), COLOR.Tide.lightened(.3), 0.0, .4, .06, 14, randf()])
	if n("rungun"): run_k = clampf(run_k + (dt / 1.1 if Vector2(kit.vel.x, kit.vel.z).length() > T.v.run * .55 else -dt / .35), 0, 1)
	else: run_k = 0
	if run_k > .6 and kit.state == kit.FREE and randf() < dt * 20: A.fx.bits.append([kit.pos + Vector3(randfn(0, .3), randf_range(.2, 1.4), randfn(0, .3)), -kit.vel * .35, COLOR.Swift, 0.0, .24, .05, 0, randf()])
	if n("stereo") and A.echo.on and not A.between and not A.echo.dancing:
		stereo -= dt; var f: Node3D = A.closest(A.echo.pos, 11.0) if stereo <= 0 else null; var gun: String = A.guns[0]
		if f and A.armory.ready_(gun, "echo", 0): var d: Vector3 = f.pos - A.echo.pos; d.y = 0; d = d.normalized() if d.length() > .1 else A.echo.facing; stereo = 1.0 / A.armory.rate(gun, "echo", 0); A.armory.weak = .8; A.armory.fire(A.echo.rig.muzzle(0), d, gun, "echo", false, 0, f.pos); A.armory.weak = 1.0; if gun != "beam": A.echo.rig.kick(0)
	if n("rod") and A.echo.on and not A.between:
		rod_t -= dt; if rod_t <= 0: rod_t = .70; var all: Array = A.near(A.echo.pos, 6.5); if all.size(): strike(all.pick_random(), 26)
	if storm > 0:
		storm -= dt; storm_t -= dt; if storm_t <= 0: storm_t = .26; var all: Array = A.near(kit.pos, 11.0); if all.size(): strike(all.pick_random(), 30)
	for i in range(flashes.size() - 1, -1, -1): flashes[i][2] += dt; if flashes[i][2] > flashes[i][3]: flashes.remove_at(i)
	for i in range(washes.size() - 1, -1, -1): washes[i][2] += dt; if washes[i][2] > washes[i][3]: washes.remove_at(i)
	for i in range(waves.size() - 1, -1, -1):
		var w: Dictionary = waves[i]; w.t += dt
		if w["in"]:
			if w.t > .45: waves.remove_at(i)
			continue
		w.r += 19.0 * dt; A.shots.clear_near(w.pos, w.r); if w.r > 15: waves.remove_at(i)
		for f: Node3D in A.near(w.pos, w.r):
			if w.hit.has(f.get_instance_id()): continue
			w.hit.append(f.get_instance_id()); var d: Vector3 = f.pos - w.pos; d.y = 0; f.hurt(20, "splash", w.pos, "kit"); if not f.gone: soak(f); f.push(d.normalized() * 21.0); f.stun(.3)
	for i in range(blooms.size() - 1, -1, -1):
		var b: Dictionary = blooms[i]; b.t += dt; if b.foe != null and is_instance_valid(b.foe) and not b.foe.gone: b.pos = Vector3(b.foe.pos.x, 0, b.foe.pos.z); b.up = b.foe.pos.y + b.foe.mid * 2.0
		if b.t >= b.sec: blooms.remove_at(i); _unfold(b)
	for i in range(pots.size() - 1, -1, -1):
		var o: Dictionary = pots[i]; o.t += dt; o.left -= dt; o.wait -= dt; o.pulse = maxf(0, o.pulse - dt * 6); if o.left <= 0 or A.ground(o.pos) < 0: pots.remove_at(i); A.fx.burst(o.pos + Vector3(0, .9, 0), 8, COLOR.Bloom, 5, Vector3.ZERO, .07); continue
		if o.wait > 0 or A.between: continue
		var f: Node3D = A.closest(o.pos, 9.0); if not f: o.wait = .12; continue
		var p: Vector3 = o.pos + Vector3(0, 1.0, 0); var d: Vector3 = f.pos - o.pos; d.y = 0; d = d.normalized() if d.length() > .1 else Vector3.RIGHT; o.pulse = 1.0
		if n("bouquet"): o.wait = 1.6 * borrow(p, d, f.pos, .8)
		else: o.wait = .36; A.shots.fire(p + d * .3, d * float(T.v.shot_speed) * .75, 12, "echo", p, false, "petal"); A.sfx.play("shot2", .22, 1.7, .08, .05)
	if heart.size():
		heart.t += dt; heart.left -= dt
		if heart.left <= 0: heart = {}
		elif heart.t > .5 and Vector2(kit.pos.x - heart.pos.x, kit.pos.z - heart.pos.z).length() < 1.35 and kit.pos.y < 1.6: heart = {}; kit.heal(1); A.did("garden")
	_shades(dt)

# --- drawing

func warm(at: Vector3) -> void:
	bolts = [[at, at + Vector3(2, 0, 0), 0.0, 9.0, 1.0]]; flashes = [[at, 1.0, 0.0, 9.0, 0.0]]; pots = [{"pos": at, "left": 9.0, "t": 1.0, "pulse": 0.0, "seed": 0.0}]; heart = {"pos": at, "left": 5.0, "t": 1.0}; _shade(at, 9, Vector3.RIGHT); show_all()

func _put(i: int, xf: Transform3D, a: float, b := 0.0, c := 0.0, d := 0.0) -> int:
	var mm := _mm.multimesh; if i >= mm.instance_count: return i
	mm.set_instance_transform(i, xf); mm.set_instance_custom_data(i, Color(a, b, c, d)); return i + 1
func _strip(a: Vector3, b: Vector3, w: float, z: Vector3) -> Transform3D: var d := b - a; var l := maxf(d.length(), .01); var x := d / l; var y := x.cross(z).normalized(); return Transform3D(Basis(x * l * .5, y * w, z), (a + b) * .5 + z * .5)

func show_all() -> void:
	var i := 0; var b: Basis = A.cam.global_basis; var z := b.z; var flat := Basis(Vector3.RIGHT, -PI * .5)
	if _any or bolts.size():
		for q: Array in washes: var d: Vector3 = q[1] - q[0]; d.y = 0; var l := d.length(); var x := d / maxf(l, .01); i = _put(i, Transform3D(Basis(x * (l * .5 + .8), x.cross(Vector3.UP) * -2.4, Vector3.UP), (q[0] + q[1]) * .5 + Vector3(0, .09, 0)), 9, l / 4.8, q[2] / q[3])
		for w: Dictionary in waves: i = _put(i, Transform3D(flat.scaled(Vector3.ONE * w.r * 1.05), w.pos + Vector3(0, .10, 0)), 2, 1.0 if w["in"] else 0.0, w.t / .45 if w["in"] else w.r / 15.0, w.r)
		var tied: Array = []
		for f: Node3D in A.foes:
			if f.gone or f.waiting(): continue
			if f.soaked > 0: i = _put(i, Transform3D(flat.scaled(Vector3.ONE * (f.r * 1.7 + .3)), Vector3(f.pos.x, .07, f.pos.z)), 3, f.home.x, minf(1, f.soaked * 2))
			if f.charged > 0: i = _put(i, Transform3D(b.scaled(Vector3.ONE * (f.r * 1.2 + .30)), f.center() + z * (f.r + .4)), 4, f.home.x + f.home.z, minf(1, f.charged * 2))
			if f.tied > 0: tied.append(f)
		if n("bound") and tied.size() > 1: for k in mini(6, tied.size() - 1): var f: Node3D = tied[k]; var o: Node3D = tied[k + 1]; i = _put(i, _strip(f.center(), o.center(), .22, z), 6, k, f.pos.distance_to(o.pos) / .44, minf(1, minf(f.tied, o.tied) * 2))
		for o: Dictionary in pots: var g := minf(1, o.t * 5) * minf(1, o.left * 4); i = _put(i, Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK).scaled(Vector3.ONE * .95), o.pos + Vector3(0, .93, 0)), 10, g, o.seed, o.pulse)
		for q: Dictionary in blooms: var k: float = q.t / q.sec; i = _put(i, Transform3D(b.scaled(Vector3.ONE * (.35 + .55 * k)), q.pos + Vector3(0, q.get("up", .8), 0) + z * .6), 1, minf(1, k * 1.6), q.t * 3.0, 0.0)
		if n("petals"): for k in petals: var a: float = A.clock * 1.6 + TAU * k / PETALS; i = _put(i, Transform3D(b.scaled(Vector3.ONE * .24), A.kit.pos + Vector3(cos(a) * 1.05, .35 + .1 * sin(a * 2), sin(a) * 1.05)), 5, a)
		for q: Array in flashes: i = _put(i, Transform3D(b.scaled(Vector3.ONE * q[1]), q[0] + z * q[1]), 7, q[4], q[2] / q[3], q[1])
		if heart.size(): i = _put(i, Transform3D(b.scaled(Vector3.ONE * .72 * minf(1, heart.t * 4)), heart.pos + Vector3(0, .95 + .10 * sin(heart.t * 3), 0)), 8, 0, heart.left / 6.0)
		for q: Array in bolts: var l: float = q[0].distance_to(q[1]); i = _put(i, _strip(q[0], q[1], .55, z), 0, q[4], l / 1.1, q[2] / q[3])
	_mm.multimesh.visible_instance_count = i
