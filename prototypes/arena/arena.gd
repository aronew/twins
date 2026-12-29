extends Node3D
## The feel test. Plain shapes, real timing. Holds the world, the camera, time itself, the waves, and the rules everyone shares.

const T := preload("res://tune.gd"); const Rig := preload("res://rig.gd"); const Fx := preload("res://fx.gd"); const Sfx := preload("res://sfx.gd"); const Music := preload("res://music.gd")
const Kit := preload("res://kit.gd"); const Echo := preload("res://echo.gd"); const Foe := preload("res://foe.gd"); const Shots := preload("res://shots.gd"); const Hud := preload("res://hud.gd"); const Power := preload("res://power.gd"); const Deck := preload("res://deck.gd"); const Cards := preload("res://cards.gd"); const World := preload("res://world.gd"); const Rides := preload("res://rides.gd"); const Path := preload("res://path.gd"); const Loot := preload("res://loot.gd"); const Run := preload("res://run.gd"); const Flight := preload("res://flight.gd"); const Purse := preload("res://purse.gd"); const Roost := preload("res://roost.gd"); const Armory := preload("res://armory.gd"); const Family := preload("res://family.gd"); const Keys := preload("res://keys.gd"); const Prefs := preload("res://prefs.gd"); const Menu := preload("res://menu.gd"); const Lesson := preload("res://lesson.gd")

var islands: Array[PackedVector2Array] = []; var boxes: Array[Rect2] = []; var blocks: Array = []; var home := Vector3.ZERO; var world: Node3D; var rides: Node3D; var path: Node3D; var loot: Node3D; var run_: Node3D; var flight: Node3D; var roost: Node3D; var purse: RefCounted; var between := false; var promise := ""; var stick := Vector3.ZERO
var kit: Node3D; var echo: Node3D; var shots: Node3D; var fx: Node3D; var power: Node3D; var deck: Node3D; var cards: Control; var sfx: Node; var music: Node; var hud: Control; var cam: Camera3D; var sun: DirectionalLight3D; var sun2: DirectionalLight3D; var env: Environment;
var foes: Array[Node3D] = []; var comebacks: Array = []
var mode := "practice"; var style := "cross"; var styles: Array = []; var guns: Array = ["spark", "spark"]; var armory: Node3D; var fam: Node3D; var prefs: RefCounted; var menu: Control; var lesson: Node3D   # guns: Kit's, and Echo's
var auto := true; var paused := true; var pad := false
var clock := 0.0; var real := 0.0; var frozen := 0.0; var last_freeze := -9.0; var slow_t := 0.0; var slip_t := 0.0; var hold := false; var stain := 0.0; var dim := 0.0
var meter := 0.0; var twin_t := -1.0; var twin_hit := false
var fight := 0; var wave := 0; var wave_wait := 0.0; var kills := 0; var best := 0; var clear_t := 0.0
var counts := {}; var dealt := {"gun": 0.0, "blade": 0.0, "echo": 0.0, "other": 0.0}; var dashes := 0; var dashes_in := 0; var last_cross := -9.0
var cut_plane := Vector3.UP; var frame := 0.0; var twin_gone := false; var twin_n := 0; var twin_list: Array = []; var twin_end := 1.0; var chain := 0; var chain_t := 0.0; var post: ColorRect; var sky: MeshInstance3D; var roll := 0.0
var focus := Vector3.ZERO; var kicked := Vector3.ZERO; var punch := 0.0
var tapped := {}; var trig := {}

func _ready() -> void:
	T.load_saved(); process_priority = -1; purse = Purse.new(); purse.keep = auto; purse.load_saved(); run_ = Run.new(); add_child(run_); run_.setup(self)
	cam = Camera3D.new(); cam.fov = 15; cam.near = 5; cam.far = 180; cam.rotation_degrees.x = -30; add_child(cam); cam.current = true; _light(); world = World.new(); add_child(world); world.setup(self)
	sfx = Sfx.new(); sfx.A = self; add_child(sfx); music = Music.new(); add_child(music); music.setup(self); fx = Fx.new(); fx.cam = cam; fx.isles = outline; fx.under = slab; add_child(fx); fx.gem_got.connect(_picked)
	fam = Family.new(); add_child(fam); deck = Deck.new(); deck.A = self; add_child(deck); fam.setup(self); shots = Shots.new(); shots.A = self; add_child(shots); armory = Armory.new(); armory.A = self; add_child(armory); kit = Kit.new(); add_child(kit); kit.setup(self); echo = Echo.new(); add_child(echo); echo.setup(self); power = Power.new(); add_child(power); power.setup(self); rides = Rides.new(); add_child(rides); rides.setup(self); path = Path.new(); add_child(path); path.setup(self); loot = Loot.new(); add_child(loot); loot.setup(self); flight = Flight.new(); add_child(flight); flight.setup(self); roost = Roost.new(); add_child(roost); roost.setup(self)
	var under := CanvasLayer.new(); add_child(under); post = ColorRect.new(); post.set_anchors_preset(Control.PRESET_FULL_RECT); post.mouse_filter = Control.MOUSE_FILTER_IGNORE; var pm := ShaderMaterial.new(); pm.shader = preload("res://post.gdshader"); post.material = pm; under.add_child(post)
	var layer := CanvasLayer.new(); layer.layer = 2; add_child(layer); hud = Hud.new(); hud.A = self; layer.add_child(hud); cards = Cards.new(); cards.A = self; layer.add_child(cards); lesson = Lesson.new(); add_child(lesson); lesson.setup(self); prefs = Prefs.new(); prefs.setup(self); var top := CanvasLayer.new(); top.layer = 3; add_child(top); menu = Menu.new(); menu.A = self; top.add_child(menu)
	if auto: get_window().title = "Twins"; Input.joy_connection_changed.connect(func(_i: int, there: bool) -> void: if not there and pad: _wait_for_me())
	if auto: run_.first = 0; roost.enter(false); roost.landed()   # Amber Meadow comes first, once: a bright beginning, and one of the newest places
	else: practice()
	_camera(0, true)

## Draw one of everything behind the start screen, unlit and then lit, so nothing stutters the first time it appears in a fight.
var _warm := 0
func _show_off(k: String, at: Vector3) -> void:
	var f := spawn(k, at, true); f.set_meta("warm", true); if k in Foe.BOSSES: f.warm()
func _warm_up() -> void:
	_warm += 1; hud.cover = true; var at := focus + Vector3(0, 1, 0)
	if _warm == 2:
		if foes.is_empty(): for k: String in Foe.KINDS.keys() + Foe.BOSSES: _show_off(k, at)
		flight.warm(true)
		fx.clear(); for m in range(1, 17): fx._shape(m, Transform3D(Basis(), at), 9, Color.WHITE)
		for m in 10: power.put(m, Transform3D(Basis(), at), 9)
		fx.slash(at, Vector3.RIGHT, "cut0", 2, Color.WHITE, 9); fx.ghost(kit.rig); fx.burst(at, 9, Color.WHITE); fx.puff(at, 3); fx.chips(at, 9, Color.WHITE); fx._draw_bits()
		for f in foes: fx.wreck(f.rig, Vector3.RIGHT, Vector3.UP); fx.wreck(f.rig, Vector3.RIGHT)
		for w: Array in fx.wrecks: for q: Array in w[0]: q[0].global_position = at
		shots.fire(at, Vector3.RIGHT, 0, "kit", at, true); shots.fire(at, Vector3.RIGHT, 0, "echo", at, false); shots.foe_fire(at, Vector3.RIGHT, true); shots.show_all(); armory.warm(at); fam.warm(at); cards.warm(true); rides.warm(at, true); world.warm(at, true); echo.visible = true; echo.wire.visible = true; echo.wire.position = at
	elif _warm == 5: fx.light(at, Fx.CYAN, 1, 9, 40); power.lamp.visible = true; power.lamp.position = at; fx.gush(at, Vector3.RIGHT, 1, 9); fx.stain(at, 1); fx.bleed(at, 3); fx._draw_bits()
	elif _warm == 8: env.glow_enabled = false; post.visible = false
	elif _warm == 11: power.lamp.visible = false; for l: Array in fx.lamps: l[0].visible = false
	elif _warm == 14: flight.warm(false); cards.warm(false); for f: Node3D in foes.duplicate(): if f.has_meta("warm"): _bury(f)
	if _warm == 14: for f: Node3D in foes: if f.gone: _bury(f)   # the pieces of the big one
	if _warm == 14: foes = foes.filter(func(f: Node3D) -> bool: return not f.gone); rides.warm(at, false); world.warm(at, false); env.glow_enabled = true; post.visible = true; fx.clear(); fx._draw_bits(); shots.clear(); shots.show_all(); armory.clear(); armory.show_all(); fam.clear(); fam.show_all(); echo.reset(); echo.visible = false; echo.wire.visible = false; hud.cover = false; menu.open("title")

# --- the place

func _light() -> void:
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-44, -38, 0); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 100; sun.shadow_opacity = .82; sun.shadow_blur = .9; add_child(sun)
	sun2 = DirectionalLight3D.new(); sun2.shadow_enabled = false; sun2.light_energy = World.NIGHT; add_child(sun2)   # the second light, from the other side: every place can have its own colour of it. It is never switched off, only turned down: the graphics card would have to prepare every paint once more
	var w := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(.6, .7, .95); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.glow_enabled = true; env.glow_intensity = .55; env.glow_strength = .95; env.glow_bloom = .0; env.glow_hdr_threshold = .94; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE; w.environment = env; add_child(w)
	sky = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(120, 44); sky.mesh = q; var sm := ShaderMaterial.new(); sm.shader = preload("res://sky.gdshader"); sky.material_override = sm; sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; sky.position.z = -160; cam.add_child(sky)

func ground(p: Vector3) -> int:
	var q := Vector2(p.x, p.z)
	for i in boxes.size(): if boxes[i].has_point(q) and Geometry2D.is_point_in_polygon(q, islands[i]): return i
	return -1

## The small stone at this place: middle, half width, half depth, turn, as in World.shape.
func slab(p: Vector3) -> Array:
	var i := ground(p); if i < 0 or islands[i].size() != 8: return []
	var v := islands[i]; var m := (v[0] + v[4]) * .5; var a := v[0] - m; var b := v[2] - m; var r := Vector2(sqrt(a.x * a.x + b.x * b.x), sqrt(a.y * a.y + b.y * b.y))
	return [m, r.x, r.y, (atan2(a.y / r.y, a.x / r.x) - PI / 8) / .3]

## Ground can come and go: stones rise, give way and move, and the ray flies off.
func add_island(p := PackedVector2Array()) -> int: islands.append(p); boxes.append(Rect2()); set_island(islands.size() - 1, p); return islands.size() - 1
func set_island(i: int, p: PackedVector2Array) -> void:
	islands[i] = p; if p.is_empty(): boxes[i] = Rect2(Vector2(INF, INF), Vector2.ZERO); return
	var r := Rect2(p[0], Vector2.ZERO); for v in p: r = r.expand(v)
	boxes[i] = r
func middle(i: int) -> Vector2: return boxes[i].get_center()

func _edge(p: Vector3, i: int) -> Vector3:
	var q := Vector2(p.x, p.z); var best_ := q; var d := INF; var poly := islands[i]; var mid := middle(i)
	for k in poly.size():
		var c := Geometry2D.get_closest_point_to_segment(q, poly[k], poly[(k + 1) % poly.size()])
		if c.distance_squared_to(q) < d: d = c.distance_squared_to(q); best_ = c
	best_ += (mid - best_).normalized() * .03; return Vector3(best_.x, p.y, best_.y)

## Which way is inwards from the rim of island i, at the spot nearest to p.
func rim(p: Vector3, i: int) -> Vector3:
	var q := Vector2(p.x, p.z); var poly := islands[i]; var d := INF; var out := Vector2.ZERO
	for k in poly.size():
		var a := poly[k]; var b := poly[(k + 1) % poly.size()]; var c := Geometry2D.get_closest_point_to_segment(q, a, b)
		if c.distance_squared_to(q) < d: d = c.distance_squared_to(q); out = (b - a).orthogonal().normalized(); if out.dot(middle(i) - c) < 0: out = -out
	return Vector3(out.x, 0, out.y)

## The nearest solid ground to p.
func back_on(p: Vector3, inside := .4) -> Vector3:
	if ground(p) >= 0: return p
	var out := p; var d := INF
	var on := 0
	for i in islands.size(): if islands[i].size(): var e := _edge(p, i); if e.distance_squared_to(p) < d: d = e.distance_squared_to(p); out = e; on = i
	var mid := middle(on); return out + (Vector3(mid.x, out.y, mid.y) - out).normalized() * inside

## Walking: stops and slides along the edge, and around blocks. free lets you walk off.
func keep_on(was: Vector3, to: Vector3, r: float, free: bool) -> Vector3:
	to = push_out(to, r)
	if ground(to) >= 0: return to
	if free: kit.state = kit.FALL; kit.st = 0; return to
	return _edge(to, maxi(ground(was), 0)) if ground(was) >= 0 else back_on(to)

func push_out(p: Vector3, r: float) -> Vector3:
	for b: Array in blocks:
		var d := Vector2(p.x - b[0].x, p.z - b[0].z); var gap: float = b[1] + r
		if d.length() < gap: d = (d.normalized() if d.length() > .01 else Vector2.RIGHT) * gap; p = Vector3(b[0].x + d.x, p.y, b[0].z + d.y)
	return p

## Where does a dash end up? On the floor it is a dash. Over an edge it becomes a leap, if there is somewhere to land.
func plan_dash(p: Vector3, d: Vector3) -> Dictionary:
	var len_: float = T.v.dash_len; var out := {"dir": d, "to": p + d * len_, "leap": false, "missed": false}; var off := -1.0; var t := .1
	while t <= len_ + .01:
		if ground(p + d * t) < 0: off = t; break
		t += .1
	if off < 0: return out
	if ground(p + d * len_) >= 0: return out
	for turn: float in [0.0, 6.0, -6.0, 12.0, -12.0, 18.0, -18.0]:   # forgiving: a leap bends a little toward land
		var e := d.rotated(Vector3.UP, deg_to_rad(turn)); var s := off + .4; var gap: bool = T.v.falling >= 1 or ground(p + e * (off + .1)) < 0
		while s <= T.v.leap_len:
			if not gap and ground(p + e * s) < 0: gap = true
			if not gap and ground(p + e * s) == ground(p): s += .2; continue   # turned this far there is floor all the way: nothing to leap over
			if ground(p + e * s) >= 0 and (ground(p + e * s) != ground(p) or s > off + 1.0):
				var far := minf(s + 1.1, T.v.leap_len + .8); var at := p + e * (far if ground(p + e * far) >= 0 else s + .2)
				return {"dir": e, "to": push_out(at, .4), "leap": true, "missed": false}
			s += .2
	var tip: Vector3 = p + d * float(T.v.leap_len); var near_ := back_on(tip)
	if near_.distance_to(tip) < 1.6 and ground(near_) != ground(p): return {"dir": (near_ - p).normalized(), "to": near_, "leap": true, "missed": false}
	if T.v.falling < 1:
		for turn: float in [24.0, -24.0, 30.0, -30.0, 36.0, -36.0, 42.0, -42.0]:   # land further to the side, if it is not far
			var e := d.rotated(Vector3.UP, deg_to_rad(turn)); var s := off + .4
			while s <= minf(off + 5.0, T.v.leap_len):
				var g := ground(p + e * s); if g >= 0 and g != ground(p): return {"dir": e, "to": push_out(p + e * (s + 1.1) if ground(p + e * (s + 1.1)) == g else p + e * (s + .2), .4), "leap": true, "missed": false}
				s += .2
		for turn: float in ([10, -10, 20, -20, 30, -30, 40, -40, 50, -50, 60, -60] if len_ - off > .8 else []):   # nothing out there: along the edge instead, at full speed
			var e := d.rotated(Vector3.UP, deg_to_rad(turn)); var s := .3
			while s <= len_ and ground(p + e * s) >= 0: s += .3
			if s > len_ and ground(p + e * len_) >= 0: return {"dir": e, "to": push_out(p + e * len_, .4), "leap": false, "missed": false, "along": true}
	if len_ - off < T.v.catch or T.v.falling < 1 or kit.caught > 0: out.to = p + d * maxf(off - .25, .05); out.caught = true; return out   # only a bit over, or the edge has just caught you, and nowhere to land: stop there
	out.to = p + d * maxf(len_, off + 1.8); out.leap = true; out.missed = true; return out

## The round of land this spot belongs to: [middle, half width, half depth, turn].
func lobe(p: Vector3) -> Array:
	var out: Array = []; var best := 9e9
	for q: Array in outline: var l: float = ((Vector2(p.x, p.z) - (q[0] as Vector2)) / Vector2(q[1], q[2])).length(); if l < best: best = l; out = q
	return out

func off_line(p: Vector3, a: Vector3, b: Vector3) -> float:
	var q := Vector2(p.x, p.z); return q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(a.x, a.z), Vector2(b.x, b.z)))

func in_arc(p: Vector3, d: Vector3, reach: float, arc: float) -> Array:
	return foes.filter(func(f: Node3D) -> bool:
		if f.gone or f.waiting(): return false
		var to: Vector3 = f.pos - p; to.y = 0; var l := to.length()
		return l - f.r <= reach and (l < f.r + .7 or d.angle_to(to.normalized()) <= arc * .5 + asin(clampf(f.r / maxf(l, .01), 0, 1)) * .6))

func near(p: Vector3, reach: float) -> Array:
	return foes.filter(func(f: Node3D) -> bool: return not f.gone and not f.waiting() and Vector2(f.pos.x - p.x, f.pos.z - p.z).length() < reach + f.r)

func closest(p: Vector3, reach: float) -> Node3D:
	var out: Node3D; var d := reach
	for f in foes:
		if f.gone or f.waiting(): continue
		var l := Vector2(f.pos.x - p.x, f.pos.z - p.z).length()
		if l < d: d = l; out = f
	return out

# --- things everyone does

## A blast on the floor: slam, meteor, or a spiked enemy landing. Returns how many it hit.
func shock(p: Vector3, r: float, dmg: float, how: String, pop: float, big: bool, not_me: Node3D = null, who := "kit") -> int:
	var c := Fx.GOLD if big else Fx.CYAN; cut_plane = Vector3.ZERO
	fx.ring(p, r * 1.25, Fx.WHITE if not big else c, .30 if not big else .40); fx.cracks(p, r * (.9 if not big else 1.0), c, 1.3); fx.puff(p, 9 if not big else 18, Color(.56, .64, .86), r * 2.6); fx.chips(p, 10 if not big else 24, Color(.32, .42, .56), r * 1.9, Vector3.ZERO, .16 if not big else .26); fx.burst(p + Vector3(0, .1, 0), 14 if not big else 34, c, r * 6, Vector3.ZERO, .07, 5); fx.light(p, c, 5 if not big else 9, .2, 8 if not big else 13)
	sfx.at(p, "meteor" if big else "slam", 1.0, 1.0, .05, .05); if big: power.boom(p + Vector3(0, .5, 0), r * .42, 3.0, .2)
	kick(Vector3(0, 0, .30 if not big else .55)); freeze(.055 if not big else .09, true); rumble(.7 if not big else 1.0, .15); punch = maxf(punch, .8 if not big else 1.5); shots.bombs.set_off(p, r, who); shots.clear_near(p, r); var n := 0
	for f: Node3D in foes: if not f.gone: f.tremor(p, r)
	for f: Node3D in near(p, r):
		if f == not_me or f.ball.size() or f.spiked: continue
		var d: Vector3 = f.pos - p; d.y = 0; d = d.normalized() if d.length() > .1 else Vector3.RIGHT
		if f.hurt(dmg, how, p, who): n += 1
		if f.gone: continue
		f.push(d * 3.5); f.stun(.3)
		f.popped = true
		if f.small(): f.launch(pop)
		elif f.light(): f.launch(pop * .78)
	if how == "slam" and who == "kit" and not_me == null: deck.slammed(p, r, dmg, pop, big)
	return n

func kick(v: Vector3) -> void: kicked = (kicked + v * float(T.v.shake)).limit_length(.6)
## The biggest hits hold on one drawn frame. Never more than one a second, so the screen does not flicker.
func impact(p: Vector3, tint := Fx.GOLD) -> void:
	lines = 1.0; line_at = p
	if T.v.frames < 1 or real - last_ink < 1.0: return
	last_ink = real; ink = .070; ink_tint = tint
var ink := 0.0; var last_ink := -9.0; var ink_tint := Color.WHITE; var lines := 0.0; var line_at := Vector3.ZERO

func rumble(k: float, t: float) -> void: if pad and prefs.rumble > 0: Input.start_joy_vibration(0, k * .6, k, t)

func freeze(t: float, force := false) -> void:
	if not force and real - last_freeze < .25: return
	frozen = maxf(frozen, minf(t, .1) * float(T.v.freeze)); last_freeze = real

func score(n: float) -> void:
	if twin_t >= 0: return
	if deck.n("fill"): n *= 2
	var need: float = T.v.twin_need; var was := meter; meter = minf(need, meter + n)
	if was < need and meter >= need: sfx.play("full"); fx.ring(kit.pos, 2.0, Fx.GOLD, .4)

func crossed(f: Node3D) -> void:
	if clock - last_cross < .22: return
	last_cross = clock; score(1); sfx.at(f.pos, "cross", .8, 1.0, .05, .12); fx.star(f.center(), 1.4, Fx.WHITE, .10); did("cross", f.pos)
	if echo.on: fx.line(Vector3(kit.pos.x, .7, kit.pos.z), Vector3(echo.pos.x, .7, echo.pos.z), .22, Echo.HUE, .14)
	freeze(.025)

func count(how: String, who: String, dmg: float) -> void:
	if who == "echo": dealt.echo += dmg
	elif how in ["shot", "loaded"]: dealt.gun += dmg
	elif how in ["cut", "slash", "mark", "slam"]: dealt.blade += dmg
	else: dealt.other += dmg

func note_dash(p: Vector3, d: Vector3) -> void:
	dashes += 1; var f := closest(p, 12)
	if f and d.dot((f.pos - p).normalized()) > .4: dashes_in += 1

## A move worked. Practice ticks it off.
func did(id: String, _p := Vector3.ZERO) -> void:
	counts[id] = counts.get(id, 0) + 1
	if counts[id] == 1: hud.tick(id)

func landed() -> void: chain = chain + 1 if chain_t > 0 else 1; chain_t = 1.4

## The new way to move: quick dashes, a sprint after them, a dodge that counts against everything, and the deeper lens.
func quick() -> bool: return T.v.quick >= 2 or T.v.quick >= 1 and world.look == world.RELIC
## A faster hero, and a game that keeps the same margins: bullets fly faster and warnings are shorter, by about as much.
func warning() -> float: return T.v.warn * (T.v.warn_new if quick() else 1.0)
func bullets() -> float: return T.v.bullet * (T.v.bullet_new if quick() else 1.0)
## A dash took you out of a blow at the last moment. What it was does not matter.
func dodged(p: Vector3) -> void:
	if not quick() or kit.slip_done or T.v.slip < 1: return
	kit.slip_done = true; slipstream(p)

var crit_t := 0.0; var slipped := -9.0; var crit_fx := 0.0
## For a moment after a dodge, whatever the two of you hit is a critical hit. This is how much harder.
func crits(f: Node3D, how: String, who: String) -> float:
	if crit_t <= 0 or who != "kit" and who != "echo" or how in Foe.QUIET: return 1.0
	if clock - crit_fx > .05:
		crit_fx = clock; var c: Vector3 = f.center(); var heavy: bool = how != "shot"
		fx.star(c, 1.5 if heavy else .9, Fx.GOLD, .12 if heavy else .08); fx.burst(c, 12 if heavy else 5, Fx.GOLD, 17 if heavy else 12, Vector3.ZERO, .06); sfx.at(c, "mark", .8 if heavy else .45, 1.5, .06, .06)
		if heavy: kick(kit.aim * .10)
	return T.v.crit

func slipstream(p: Vector3) -> void:
	fam.petal(p)
	if T.v.slip < 1 or slip_t > 0: return
	if quick():
		if crit_t <= 0: sfx.play("mark", 1.0, 1.2); fx.ring(kit.pos, 2.2, Fx.GOLD, .35); fx.light(kit.pos, Fx.GOLD, 4, .2, 6)
		crit_t = T.v.crit_time; if clock - slipped < 1.0: return   # the reward every time, the slow motion only now and then
		slipped = clock
	slip_t = T.v.slip_time if not quick() else T.v.crit_slow; echo.left += echo.life(); sfx.play("slip"); fx.ring(kit.pos, 3.0, Fx.VIOLET, .4); fx.ghost(kit.rig, Fx.VIOLET, .5); fx.star(p, .9, Fx.WHITE, .1); score(1); did("slip", kit.pos)

## Ready, and somebody is there to be hit, so a full bar is never wasted on nobody.
func twin_ready() -> bool: return meter >= T.v.twin_need and twin_t < 0 and not echo.dancing and foes.any(func(f: Node3D) -> bool: return not f.gone and not f.waiting() and on_screen(f.pos, 0))
func hearts_max() -> int: return int(T.v.hearts) + deck.n("heart") + (int(purse.has("heart")) + int(purse.bought.get("heart", 0)) if mode in ["fight", "home"] else 0)
func dashes_max() -> float: return T.v.dash_charges + deck.n("dash")
## Practice only. On a run your supers come from cards.
func next_super() -> void:
	if mode == "fight": return
	deck.supers = [(power.look() + 1) % 3]; sfx.play("tick"); hud.say(power.title())
	if mode == "practice": meter = T.v.twin_need
func nova_ready() -> bool: return mode != "home" and deck.supers.size() > 0 and meter >= T.v.twin_need * T.v.nova_cost - .001 and twin_t < 0 and not echo.dancing
func pay_nova() -> void: meter = maxf(0, meter - T.v.twin_need * T.v.nova_cost)
## How fast time runs for everyone but the twins.
func foe_time() -> float: return 0.0 if hold else (float(T.v.slip_slow) if slip_t > 0 else 1.0) * (float(T.v.nova_slow) if kit.state == kit.NOVA and not kit.thrown else 1.0)

## Everything stops. The two of them cross the screen, once for each enemy. A held breath. Then every cut opens at once.
func twin_strike() -> void:
	twin_t = 0; twin_hit = false; twin_gone = false; twin_n = 0; meter = 0; hold = true; kit.safe = 3; twin_list = foes.filter(func(f: Node3D) -> bool: return not f.gone and not f.waiting() and on_screen(f.pos, 0)); twin_list.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.pos.x < b.pos.x); twin_end = .30 + twin_list.size() * _twin_gap() + .17
	if not echo.on: echo.on = true; echo.pos = back_on(push_out(kit.pos + kit.aim.cross(Vector3.UP) * 1.3, .4)); echo.age = 0; echo._last = echo.pos
	# the twins stand side by side on screen, whatever the angle
	var side := cam.basis.x; side.y = 0; side = side.normalized(); var spot: Vector3 = kit.pos - side * 1.7
	for s: float in [-1.7, 1.7]: var p: Vector3 = push_out(kit.pos + side * s, .4); if ground(p) >= 0 and p.distance_to(kit.pos) > 1.2: spot = p; break
	echo.pos = back_on(spot); echo._last = echo.pos
	echo.left = 1.0; echo.the_ball = null; for f in foes: f.ball = {}
	kit.rig.swing = ""; sfx.play("draw", 1.1, .8); fx.light(kit.pos, Fx.CYAN, 3, .3)
func _twin_gap() -> float: return minf(.05, .40 / maxi(1, twin_list.size()))
func _twin(rt: float) -> void:
	var was := twin_t; twin_t += rt
	if was < .26 and twin_t >= .26: twin_gone = true; fx.ghost(kit.rig, Fx.CYAN, .22); fx.ghost(echo.rig, Echo.HUE, .22); sfx.play("dash", 1.0, 1.3)
	while twin_n < twin_list.size() and twin_t >= .30 + twin_n * _twin_gap():
		var f: Node3D = twin_list[twin_n]; twin_n += 1; var a := .35 + fmod(twin_n * 2.4, 2.4); var c := Fx.CYAN if twin_n % 2 else Echo.HUE; var d := Vector3(cos(a), sin(a) * .5, -sin(a) * .87) * 15.0
		if not is_instance_valid(f): continue
		fx.line(f.center() - d, f.center() + d, .55, c, .75, 1, 1.2); fx.slit(f.center(), Vector3(cos(a + 1.3), sin(a + 1.3) * .5, -sin(a + 1.3)), 1.4 + f.r, Fx.WHITE, .7); sfx.at(f.pos, "slice", .8, .9 + twin_n * .05, .0, .02); kick(Vector3(cos(a), 0, -sin(a)) * .05)
	if twin_t > twin_end and not twin_hit:
		twin_hit = true; twin_gone = false; sfx.play("twin", 1.2); impact(kit.pos + Vector3(0, 1, 0), Color(.16, .55, 1.0)); freeze(.1, true); punch = 2.2; roll = .035; kick(Vector3(.4, 0, .3)); rumble(1, .4); shots.theirs.clear(); fx.light(kit.pos, Fx.CYAN, 8, .3, 16); var n := 0
		for f: Node3D in twin_list:
			if not is_instance_valid(f) or f.gone: continue
			n += 1; var a := n * 1.3; cut_plane = Vector3(cos(a) * .5, .8, sin(a) * .5).normalized()
			if f.armour: f.crack()
			fx.star(f.center(), 2.0, Fx.WHITE, .16); fx.burst(f.center(), 14, Fx.CYAN if n % 2 else Echo.HUE, 20, Vector3.ZERO, .08); f.hurt(T.v.twin_dmg, "twin", kit.pos, "twin")
			if not f.gone: f.launch(8); f.push((f.pos - kit.pos).normalized() * 6)
		did("twin"); kit.rig.strike("cut0", .4, kit.aim); kit.look = kit.aim; kit.look_t = .4; echo.rig.strike("cut1", .4)
	if twin_t > twin_end + .16: twin_t = -1; hold = false; kit.safe = .6

func on_screen(p: Vector3, margin := 30.0) -> bool:
	var q := cam.unproject_position(p); var s := Vector2(get_viewport().get_visible_rect().size); return q.x > margin and q.y > margin and q.x < s.x - margin and q.y < s.y - margin

func may_attack(f: Node3D) -> bool:
	if mode == "practice" and not (f.turret or f.live) or kit.state == kit.DOWN or flight.busy(): return false
	var n := 0
	for o in foes: if not o.gone and o.attacking(): n += 1
	return n < 3 + run_.hard() / 2 + (int(T.v.crowd) if quick() else 0) and on_screen(f.pos)

func killed(f: Node3D) -> void:
	kills += 1; if mode != "test" and f.kind in Foe.BOSSES: music.beaten()
	if mode == "practice" and f != boss and not f.kind in Foe.BOSSES and world.look != world.RELIC and not lesson.on: comebacks.append([f.kind, f.home, f.turret, 1.8, f.live])
	elif mode == "fight" and f.guard <= 0 and run_.last_one(): slow_t = .35; punch = 1.2

# --- practice and fights

const KINDS_ := {"pop": preload("res://foe_pop.gd"), "mole": preload("res://foe_mole.gd"), "reed": preload("res://foe_reed.gd"), "bell": preload("res://foe_bell.gd"), "kite": preload("res://foe_kite.gd"), "jelly": preload("res://foe_jelly.gd"), "hound": preload("res://foe_hound.gd"), "toad": preload("res://foe_toad.gd"), "prism": preload("res://foe_prism.gd"), "bramble": preload("res://foe_bramble.gd"), "kasa": preload("res://foe_kasa.gd"), "tatsu": preload("res://foe_tatsu.gd"), "tempest": preload("res://foe_tempest.gd"), "vesper": preload("res://foe_vesper.gd"), "aurelion": preload("res://foe_aurelion.gd")}
var boss: Node3D   # the big one, while it is here
func spawn(kind: String, at: Vector3, idle := false, turret := false, guard := 0.0) -> Node3D:
	var f: Node3D = KINDS_.get(kind, Foe).new(); add_child(f); f.setup(self, kind, at, guard); f.idle = idle; f.turret = turret; foes.append(f)
	if mode == "fight" and guard <= 0 and Foe.HINTS.has(kind) and not met.has(kind) and hud.quiet(): met[kind] = true; hud.say(Foe.NAMES[kind], Foe.HINTS[kind])   # the first time you see one
	return f
var met := {}; var rival := -1
const RIVALS := ["pop", "mole", "reed", "bell", "toad", "kite", "jelly", "hound", "prism", "mite", "beetle", "shell", "bramble", "kasa", "tatsu", "tempest", "vesper", "aurelion"]
## Practice: brings out one enemy that fights back, and each time a different kind.
func next_foe() -> void:
	if mode != "practice" or rides.busy() or flight.busy() or world.look == world.RELIC: return
	var there: bool = world.here.has("pieces"); var king: bool = RIVALS[(rival + 1) % RIVALS.size()] == "aurelion"
	if king and not there: flight.title = "The Prism Throne"; flight.under = Foe.TITLES.aurelion; flight.wake(_to_throne, next_foe); return   # he needs his own floor: over there, through the clouds
	if there and not king: flight.title = "Practice"; flight.under = ""; flight.wake(_from_throne, next_foe); return
	var was_big: bool = is_instance_valid(boss) or rival >= 0 and RIVALS[rival] in Foe.BOSSES; for f in foes: if f.live: _bury(f)
	comebacks = comebacks.filter(func(c: Array) -> bool: return not c[4]); rival = (rival + 1) % RIVALS.size(); var kind: String = RIVALS[rival]
	if kind in Foe.BOSSES:   # it needs the whole island
		for f in foes: if not f.gone: _bury(f)
		foes.clear(); comebacks.clear(); shots.clear(); spawn(kind, home + Vector3(0, 0, -2.5 if kind != "aurelion" else -13.7) if kind in ["tempest", "vesper", "aurelion"] else back_on(push_out(home + Vector3(1.5, 0, -3.0), 2.2), 2.2)).live = true; hud.say(Foe.TITLES[kind]); return
	if was_big: _dummies()
	var at: Vector3 = home + Vector3(6.5, 0, -1.5) if kit.pos.distance_to(home + Vector3(6.5, 0, -1.5)) > 5 else home + Vector3(-6.5, 0, 1.5); spawn(kind, back_on(push_out(at, 1.2), 1.0)).live = true; if kind == "hound": spawn(kind, back_on(push_out(home + home - at, 1.2), 1.0)).live = true   # never one alone
	hud.say(Foe.NAMES[kind], Foe.HINTS.get(kind, ""))

## The test island, from home or from practice, and back again.
func to_isle() -> void:
	if flight.busy() or rides.busy() or cards.open or not mode in ["home", "practice"]: return
	if world.look == world.RELIC: _switch(); return
	flight.title = "The Cut Guardian"; flight.under = "The test island"; if mode == "home": roost.keep_cards()
	flight.wake(func() -> void: practice(true), func() -> void: pass)
const ISLE_WAVES := [["beetle", "mite", "mite", "beetle"], ["pop", "mite", "mite", "shell", "beetle"], ["mole", "beetle", "beetle", "mite", "mite", "mite"], ["reed", "shell", "pop", "mite", "mite"]]
## Enemies come in small groups, and there are always more.
func _isle_step(dt: float) -> void:
	if foes.any(func(f: Node3D) -> bool: return not f.gone): wave_wait = 2.4; return
	wave_wait -= dt; if wave_wait > 0 or flight.busy() or kit.state == kit.DOWN: return
	wave_wait = 2.4; var list: Array = ISLE_WAVES[wave % ISLE_WAVES.size()]; wave += 1; sfx.play("warn", 1.0, .6)
	for i in list.size():
		var at := home; for k in 12: at = home + Vector3(randf_range(-10, 9), 0, randf_range(-4.5, 7.5)); if at.distance_to(kit.pos) > 5.5 and push_out(at, 1.0).is_equal_approx(at) and ground(at) >= 0: break
		spawn(list[i], back_on(push_out(at, 1.0), 1.0)).live = true

func _to_throne() -> void: rides.clear(); world.throne(); kit.visible = true; kit.reset(home + Vector3(0, 0, 4))
func _from_throne() -> void: world.home(); kit.visible = true; kit.reset(Vector3(-5, 0, 2.5)); _dummies()

## The dead stay on record for a few seconds, so a move that was already aimed at one can see it is gone and carry on.
var graves: Array = []
## Once only: deleting the same one twice crashes the browser version.
func _bury(f: Node3D) -> void:
	if f.has_meta("buried"): return
	f.set_meta("buried", true); f.gone = true; f.visible = false; graves.append([f, real]); if f.has_method("leave"): f.leave()

var sections: Node3D   # the floor of the last fight, which can come apart
func _wipe() -> void:
	if is_instance_valid(sections): sections.over(); sections.queue_free(); sections = null
	for f in foes: _bury(f)
	foes.clear(); comebacks.clear(); shots.clear(); fx.clear(); power.clear(); armory.clear(); deck.clear(); rides.clear(); path.clear(); loot.clear(); flight.clear(); echo.reset(); hold = false; twin_t = -1; slip_t = 0; crit_t = 0; slow_t = 0; frozen = 0; stain = 0

func practice(isle := false) -> void:
	mode = "practice"; roost.leave(); if isle: world.isle()
	else: world.home()
	_wipe(); cards.close(); deck.empty(true); cards.show_held(); chain = 0; meter = T.v.twin_need   # both supers are there to be tried at once
	kit.reset(Vector3(-1.5, 0, 5.0) if isle else Vector3(-5, 0, 2.5)); wave = 0; wave_wait = 4.0
	if not isle: _dummies()

## Things to hit in practice, wherever you are.
func _dummies() -> void:
	for q: Array in [["beetle", 1.2, .2], ["beetle", 3.4, 1.6], ["beetle", 3.0, -1.6], ["mite", -1.0, -4.8], ["mite", .2, -5.8], ["mite", 1.2, -4.6], ["mite", -8.8, -1.2], ["shell", -1.6, 6.4], ["mite", 18.6, -3.0], ["mite", 19.8, -4.4], ["mite", 20.4, -2.6], ["mite", -19.0, 2.0], ["mite", -20.2, 3.0]]:
		var at: Vector3 = home + Vector3(q[1], 0, q[2]); if ground(at) >= 0 and push_out(at, .8).is_equal_approx(at): spawn(q[0], at, true)
	spawn("beetle", home + Vector3(8.6, 0, -2.6), false, true)

## Practice: open two ways on straight away. Again for two others.
func try_rides() -> void:
	if mode != "practice" or rides.busy() or flight.busy() or world.here.has("pieces") or world.look == world.RELIC: return
	for f in foes: _bury(f)
	foes.clear(); comebacks.clear(); shots.clear(); if rides.on.is_empty(): world.enter(world.here); world.only(world.here); rides.open()

## A run without the trip from home. jump: straight into the fight on that island. For checks.
func start_fight(jump := -1) -> void:
	_wipe(); clear_t = 0; run_.fresh(); styles = [style]; kit.flasks = purse.flasks(); run_.prepare(); world.work(9999.0); run_.enter()
	if jump >= 0: run_.jump(jump); cards.deal(deck.offer(), "Choose your super")
	else: run_._begin_level()
func fighting() -> bool: return not between
func down() -> void: sfx.play("fall", 1.0, .6); slow_t = .4; hold = false; run_.over()
## Down, and ready to go on: home, with empty hands.
func wake() -> void: flight.wake(roost.enter.bind(true), roost.landed)
## Off a path: a few gems, not a heart.
func fell() -> void:
	var n := mini(4, purse.gems); purse.gems -= n
	for i in n: var a := randf() * TAU; fx.bits.append([kit.pos + Vector3(0, 1, 0), Vector3(cos(a) * 5, 8, sin(a) * 5), Fx.GOLD, 0.0, .6, .10, 0, randf()])
	if n: hud.say("%d gems lost" % n if n > 1 else "A gem lost")

## Something you picked up has reached you.
func _picked(kind: int) -> void:
	match kind:
		0: sfx.play("gem", .35, 1.0, .1, .04); score(T.v.gem); got("gem")
		1: sfx.play("mark", .8, 1.5, .1, .02); got("light")
		2: kit.heal(1)
		3: kit.flasks = mini(purse.flasks(), kit.flasks + 1)
func got(what: String) -> void:
	if mode != "fight" or kit.state == kit.DOWN: return
	if what == "gem": purse.gems += 1
	else: purse.light += 1; purse.changed.emit()
	hud.bump_(what)

var _wave_size := 6
## The ride is over, and this is the next island.
func arrive(what: String, node := -1) -> void:
	between = false; promise = what if deck.GROUPS.has(what) else ""
	if mode == "fight": run_.arrive(node)
	elif mode == "practice": _dummies()

func set_style(s: String) -> void:
	if s == style: return
	style = s; echo.reset(); sfx.play("swap", .8)
	for f in foes: f.marks = 0; f.tangled = 0; f.ball = {}

## A new gun for Kit (0) or for Echo (1).
func arm(who: int, id: String) -> void: armory.clear(); guns[who] = id; sfx.play("swap", .8, 1.3); cards.show_held()
## The ways to fight you can change between: on a run the ones Echo has learnt, in practice all of them.
func ways_to_fight() -> Array: return Echo.STYLES if mode == "practice" or styles.is_empty() else styles

## Practice only. On a run you find your guns.
func next_gun(who := 0) -> void:
	if mode != "practice": return
	var all: Array = Armory.LIST.keys(); arm(who, all[(all.find(guns[who]) + 1) % all.size()]); hud.say(("Kit: " if who == 0 else "Echo: ") + armory.name_(guns[who]), Armory.LIST[guns[who]][1])

# --- time

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and purse: purse.tick(9.0)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT: _wait_for_me()
## The game is closing. What the scripts keep for good has to go before the part that draws does, or the program ends with an error.
func _exit_tree() -> void:
	if not auto: return
	Craft._balls.clear(); Dock._light.clear(); Family._poses.clear(); Isle._parts.clear(); Isle._paint = null; Lay._files.clear(); Lay._skins.clear(); Lay._falls.clear(); Lay._beams.clear(); Lay._sign = null; Lay._square = null
	Rig._mesh.clear(); Rig._paper = null; Sfx.takes.clear(); Sfx.fetch.clear(); Throne._made.clear(); Works._skins.clear(); World._square.clear(); World._tuft = null
const Craft := preload("res://craft.gd"); const Dock := preload("res://dock.gd"); const Isle := preload("res://isle.gd"); const Lay := preload("res://lay.gd"); const Throne := preload("res://throne.gd"); const Works := preload("res://works.gd")
## You are looking at something else, or your gamepad has gone to sleep: a fight waits for you.
func _wait_for_me() -> void:
	if auto and menu and mode == "fight" and not hud.menu and not hud.panel.visible and not cards.open and not flight.busy() and kit.state != kit.DOWN: menu.open("pause")

func _process(d: float) -> void:
	if not auto: return
	sfx.volume = T.v.sound
	purse.tick(d)
	if _warm < 14: _warm_up(); hud.queue_redraw(); return
	if paused:
		tapped.clear()
		if menu.scenic() and not hud.panel.visible: var it := nothing(); it.aim = Vector3(.34, 0, .94); it.aim_at = kit.pos + it.aim * 5.0; run(minf(d, .05), it); _ease(d)
		else: hud.queue_redraw(); music.tick(d)
		return
	run(minf(d, .05), read_input())
	_ease(d)

## A slow machine gives up looks before it gives up smoothness: first the glow, the lens and the fine work on the floor and the rock, then, if that was not enough, some sharpness. Text stays sharp.
func _ease(d: float) -> void:
	_lag = lerpf(_lag, minf(d, .1), .02); _slow = _slow + minf(d, .1) if _lag > 1.0 / 42 else 0.0
	if _slow > 2 and not simple: simple = true; _slow = 0
	elif _slow > 3 and T.v.fancy == 2: get_viewport().scaling_3d_scale = .75

func run(d: float, it: Dictionary) -> void:
	var n := maxi(1, ceili(d * 120.0 - .01))
	for i in n:
		step(d / n, it); it.fire_p = false; it.blade_p = false; it.dash_p = false; it.swap_p = false; it.twin_p = false; it.nova_p = false; it.flask_p = false; it.use_p = false
	show_all(d); music.tick(d)

func step(rt: float, it: Dictionary) -> void:
	real += rt
	if cards.open: cards.step(rt, it); return
	stain = maxf(0, stain - rt * 1.6); chain_t = maxf(0, chain_t - rt); kit.listen(it, rt, frozen > 0 or twin_t >= 0)
	if frozen > 0: frozen -= rt; return
	if twin_t >= 0: _twin(rt); fx.step(rt, kit.pos); return
	var dt := rt
	if slow_t > 0: slow_t -= rt; dt = rt * .25
	if slip_t > 0: slip_t -= rt
	if crit_t > 0: crit_t = maxf(0, crit_t - dt)
	var fdt := dt * foe_time()
	clock += dt; stick = it.move; path.step(dt); if is_instance_valid(sections): sections.step(dt)
	kit.step(dt, it); echo.step(dt); rides.step(dt); flight.step(dt); loot.step(dt)
	if fdt > 0:
		for f: Node3D in foes.duplicate(): if not f.gone: f.step(fdt)
	shots.step(dt, fdt); armory.step(dt); power.step(dt); deck.step(dt); fam.step(dt); fx.step(dt, kit.pos)
	for i in range(foes.size() - 1, -1, -1): if foes[i].gone: _bury(foes[i]); foes.remove_at(i)
	while graves.size() and real - float(graves[0][1]) > 4: graves.pop_front()[0].queue_free()
	if mode == "fight":
		run_.step(dt)
		if kit.state == kit.DOWN and not flight.busy() and kit.st > .9 and (it.fire_p or it.dash_p): wake()
		elif kit.state == kit.DOWN: kit.st += dt
	elif mode == "home": roost.step(dt, it)
	else:
		lesson.step(dt)
		if mode == "practice" and twin_t < 0 and kit.state != kit.NOVA and not lesson.on: meter = minf(T.v.twin_need, meter + dt * T.v.twin_need / 9.0)   # in practice the bar fills by itself
		if world.look == world.RELIC: _isle_step(dt)
		for i in range(comebacks.size() - 1, -1, -1):
			comebacks[i][3] -= dt
			if comebacks[i][3] <= 0: var c: Array = comebacks[i]; comebacks.remove_at(i); spawn(c[0], c[1], not c[2] and not c[4], c[2]).live = c[4]

func show_all(d: float) -> void:
	if not auto: cards.tick(d)
	frame = d if frozen <= 0 and not cards.open else 0.0; var dt := frame if twin_t < 0 else 0.0
	kit.show_body(dt); echo.show_body(dt); var fdt := dt * foe_time()
	for f in foes: f.show_body(fdt)
	shots.show_all(dt); armory.show_all(); fam.show_all(); _camera(d); power.show_all(); rides.breathe(frame); flight.show_all(); roost.show_body(frame); hud.queue_redraw(); var up_there: bool = kit.state == kit.NOVA and not kit.thrown
	var want := 1.0 if twin_t >= 0 and not twin_hit else .85 if echo.dancing else .72 if up_there else .40 if slip_t > 0 else 0.0
	dim = move_toward(dim, want, d * (7.0 if want > dim else 12.0)); world.breathe(d); sun.light_energy = lerpf(world.tint.sun_k, .06, dim); sun2.light_energy = lerpf(world.second(), minf(world.second(), .05), dim)
	env.ambient_light_energy = lerpf(world.tint.sky_k, .14, dim); (sky.material_override as ShaderMaterial).set_shader_parameter("dim", dim)
	post.visible = T.v.fancy == 1 or (T.v.fancy == 2 and not simple); env.glow_enabled = post.visible; var pm := post.material as ShaderMaterial; pm.set_shader_parameter("punch", clampf(punch * .55, 0, 1)); pm.set_shader_parameter("hurt", stain); pm.set_shader_parameter("dim", dim)
	ink -= d; lines = move_toward(lines, .62 if up_there and kit.st > .12 else 0.0, d * 4.0); if up_there: line_at = kit.palms() + Vector3(0, .9, 0)
	if lines > 0 or ink > 0: pm.set_shader_parameter("at", cam.unproject_position(line_at) / get_viewport().get_visible_rect().size)
	pm.set_shader_parameter("ink", 1.0 if ink > 0 else 0.0); pm.set_shader_parameter("ink_tint", ink_tint); pm.set_shader_parameter("lines", lines * float(T.v.frames)); pm.set_shader_parameter("beat", floorf(real * 24)); fx.gore = T.v.blood

## The lens. A wide one stands closer: Kit stays as big as before, but near and far spread apart, and you look between things instead of at a flat picture.
var _lens := 15.0
func nearer() -> float: return tan(deg_to_rad(7.5)) / tan(deg_to_rad(_lens * .5))
func _look_through(d: float, now: bool) -> void:
	var want: float = T.v.lens if quick() else 15.0; if absf(want - _lens) < .01 and not now: return
	_lens = want if now else lerpf(_lens, want, 1.0 - exp(-d * 4.0)); if absf(want - _lens) < .05: _lens = want
	cam.fov = _lens; cam.near = clampf(5.0 * nearer(), 1.5, 5.0); world.fit_sky()

## Leads the way you aim, snaps in on a big hit, and leans a little with every blow.
func _camera(d: float, now := false) -> void:
	_look_through(d, now); kicked = kicked.lerp(Vector3.ZERO, minf(1, d * 15)); punch = move_toward(punch, 0, d * (5.0 + punch * 4)); roll = lerpf(roll, 0, minf(1, d * 9))
	var want: Vector3 = Vector3(kit.pos.x, 0, kit.pos.z) + kit.aim * 1.7 + Vector3(kit.vel.x, 0, kit.vel.z) * (.07 if not quick() else .15)
	var deep: bool = world.look == world.RELIC; var calm: bool = foes.is_empty() and (deep or mode != "practice"); if mode == "practice" and not deep: want.x -= 1.3
	var open_: float = (1.0 if calm else .42) if deep else (.58 if calm else .20) if world.SITES.has(world.look) and not is_instance_valid(boss) else .58 if is_instance_valid(boss) and boss.act == "arrive" and world.SITES.has(world.look) else 0.0   # back and lower where there is something behind the fight to see; closer while there is one
	_open = lerpf(_open, open_, 1.0 - exp(-d * (.7 if calm else 1.8))) if not now else open_
	want = want.lerp(home + Vector3(.4, 0, -5.4), (.55 if deep else .22) * _open) + Vector3(0, 1.7, 0) * _open
	if mode == "home": want = want.lerp(home, .30) + Vector3(0, 0, -2.2)
	if lesson.on: want = lesson.look(want)
	_titled = lerpf(_titled, 1.0 if auto and menu.scenic() else 0.0, 1.0 - exp(-d * 2.6)) if not now else 1.0 if auto and menu and menu.scenic() else 0.0; want += Vector3(-7.5, 0, 1.2) * _titled   # the start screen has its words on the left, so the two of you stand on the right
	_calm_ = lerpf(_calm_, 1.0 if mode == "home" else 0.0, 1.0 - exp(-d * 3.0)) if not now else 1.0 if mode == "home" else 0.0
	if flight.busy(): want = Vector3(kit.pos.x, 0, kit.pos.z)
	var big: bool = is_instance_valid(boss) and not boss.gone and not boss.idle; if big: _den = boss.seat; _view = boss.view()
	big = big or is_instance_valid(sections) and (not sections.whole or sections.rest < 1.2)   # stay back while the floor finds itself again
	_far = lerpf(_far, 1.0 if big else 0.0, 1.0 - exp(-d * (2.2 if big else 1.0))) if not now else float(big); want += ((_den - want) * (_view[2] as Vector3) + (_view[3] as Vector3)) * _far   # room for the big one
	var riding: bool = rides.busy() or flight.busy(); _wide = lerpf(_wide, 1.0 if riding else 0.0, 1.0 - exp(-d * (2.6 if riding else 3.4))); _up = lerpf(_up, kit.pos.y * .72 if riding else 0.0, 1.0 - exp(-d * 7)); if riding and rides.busy(): want += rides.on.dir * 3.5
	if _far > .01: want = _keep(want, d, now)
	focus = want if now else focus.lerp(want, 1.0 - exp(-(7.5 + 6.0 * _wide) * d)); cam.rotation = Vector3(deg_to_rad(-30 - 40 * flight.tilt + float(_view[1]) * _far + 8.0 * _open * (1.0 - flight.tilt)), 0, roll + kicked.x * .012)
	_rise = lerpf(_rise, 1.0 if kit.state == kit.NOVA and not kit.diving and (not kit.thrown or kit.st < .2) else 0.0, 1.0 - exp(-d * 11))   # makes room above while Kit is up there
	var in_: float = punch * 1.7 - _rise * 5.0 - _wide * 25.0 - _far * (float(_view[0]) + _away_) + (5.0 * smoothstep(0, .26, twin_t) if twin_t >= 0 and not twin_hit else 0.0) - flight.tilt * 6.0 - _calm_ * 21.0 - _open * 33.0 - (9.0 if lesson.on else 0.0) + (2.5 if echo.dancing else 0.0); _in = lerpf(_in, in_, minf(1, d * 26)) if not now else -21.0 * _calm_ - 33.0 * _open
	var back := cam.global_basis.z; cam.position = focus + Vector3(0, .5 + _rise * 2.3 + _up, 0) + back * (float(T.v.zoom) - _in) * lerpf(nearer(), 1.0, flight.tilt) + cam.global_basis.x * kicked.x + cam.global_basis.y * -kicked.z; (sky.material_override as ShaderMaterial).set_shader_parameter("at", Vector2(cam.position.x, cam.position.z))
## Against somebody big the picture is about the two of you, so near the edge of the floor you could walk out of it. Before that happens the camera steps back, and then comes along.
func _keep(want: Vector3, d: float, now: bool) -> Vector3:
	var B := Basis.from_euler(Vector3(deg_to_rad(-30 + float(_view[1])), 0, 0)); var t := tan(deg_to_rad(cam.fov) * .5); var a := get_viewport().get_visible_rect().size.aspect(); var need := 0.0; var to := want
	for i in 2:
		var far := (float(T.v.zoom) + float(_view[0]) + (need if i else 0.0)) * nearer(); var r := Vector3(kit.pos.x, 0, kit.pos.z) - (want + Vector3(0, .5, 0) + B.z * far); var deep := -r.dot(B.z)
		var low := -.70 * t; var dz := maxf(0.0, (low * deep - r.dot(B.y)) / -(B.y.z + low * B.z.z)) if r.dot(B.y) < low * deep else 0.0; deep += dz * B.z.z; var side := .80 * t * a * deep; var dx := r.x - clampf(r.x, -side, side)
		to = want + Vector3(dx, 0, dz); if i == 0: need = minf(9.0, (dz + absf(dx) * .8) * .9)
	_away_ = lerpf(_away_, need, 1.0 - exp(-d * 3.4)) if not now else need; return want.lerp(to, _far)
var _away_ := 0.0; var _titled := 0.0; var _far := 0.0; var _den := Vector3.ZERO; var _view: Array = [18.5, 0.0, Vector3(.5, .5, .5), Vector3(0, 0, -3.0)]; var _calm_ := 0.0; var _open := 0.0; var _lag := .016; var _slow := 0.0; var simple := false; var _in := 0.0; var _rise := 0.0; var _wide := 0.0; var _up := 0.0; var outline: Array = []

# --- what the player wants

func _input(e: InputEvent) -> void:
	if not auto: return
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > .4: pad = true
	elif e is InputEventKey or e is InputEventMouseButton or e is InputEventMouseMotion and e.relative.length() > 2: pad = false
	if hud.panel.visible:
		if e is InputEventKey and e.pressed and not e.echo and Keys.code(e) in [KEY_ESCAPE, KEY_TAB] or e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_BACK, JOY_BUTTON_START, JOY_BUTTON_B]: hud.toggle_panel()
		return
	if hud.menu: menu.handle(e); return
	if e is InputEventKey and e.pressed and not e.echo: _key(Keys.code(e))
	elif e is InputEventMouseButton and e.pressed: _act(Keys.does(Keys.code(e), false))
	elif e is InputEventJoypadButton and e.pressed: _button(e.button_index)
	elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		if e.axis_value > .35 and not trig.get(e.axis, false): trig[e.axis] = true; _act(Keys.does(Keys.TRIG + e.axis, true))
		elif e.axis_value < .2: trig[e.axis] = false

## The things the player does, whatever key they are on. Says whether there was one.
func _act(ids: Array) -> bool:
	for id: String in ids:
		match id:
			"fire": tapped.fire_p = true
			"blade": tapped.blade_p = true; if pad and Keys.held("swap", true): tapped.twin_p = true   # the two bumpers together
			"swap": tapped.swap_p = true; if pad and Keys.held("blade", true): tapped.twin_p = true
			"dash": tapped.dash_p = true
			"twin": tapped.twin_p = true
			"super": tapped.nova_p = true
			"use": tapped.use_p = true
			"flask": tapped.flask_p = true
	return ids.size() > 0

func _key(k: int) -> void:
	match k:
		KEY_ESCAPE: menu.toggle(); return
		KEY_TAB: hud.toggle_panel(); return
		KEY_F11: full_screen(); return
	if cards.open:
		if k >= KEY_1 and k <= KEY_4: cards.pick(k - KEY_1); return
		if k == KEY_ENTER: cards.pick(cards.sel); return
	if _act(Keys.does(k, false)): return
	match k:
		KEY_P: menu.toggle(); return
		KEY_O: full_screen(); return
	if cards.open or lesson.on: return
	if k >= KEY_1 and k <= KEY_6: if k - KEY_1 < ways_to_fight().size(): set_style(ways_to_fight()[k - KEY_1])
	match k:   # practice, and trying things out
		KEY_V: next_super()
		KEY_G: next_gun(0)
		KEY_H: next_gun(1)
		KEY_C: try_rides()
		KEY_B: next_foe()
		KEY_T: _switch()
		KEY_N: to_isle()

func _button(b: int) -> void:
	match b:
		JOY_BUTTON_START: menu.toggle(); return
		JOY_BUTTON_BACK: hud.toggle_panel(); return
	if cards.open and b == JOY_BUTTON_A: cards.pick(cards.sel); return
	var ids := Keys.does(b, true)
	if mode == "practice" and not lesson.on and "flask" in ids: next_foe(); return   # nobody needs a flask in practice
	if _act(ids) or cards.open or lesson.on: return
	match b:
		JOY_BUTTON_DPAD_RIGHT: _cycle(1)
		JOY_BUTTON_DPAD_LEFT: _cycle(-1)
		JOY_BUTTON_DPAD_UP: next_gun(1 if Keys.held("swap", true) else 0)
		JOY_BUTTON_DPAD_DOWN: (to_isle if Keys.held("swap", true) else _switch).call()

func full_screen() -> void: prefs.set_("full", 0.0 if prefs.value("full") > .5 else 1.0)
func says_nothing() -> void: hud.says.clear()

func _cycle(n: int) -> void: var all := ways_to_fight(); if not paused and not cards.open: set_style(all[posmod(all.find(style) + n, all.size())])
## To the practice ground and back. On a run it asks first, because leaving ends the run.
func _switch() -> void:
	if flight.busy() or cards.open: return
	if mode == "practice": flight.wake(roost.enter.bind(false), roost.landed)
	elif mode == "home": roost.to_practice()
	elif real - _asked < 2.5: _asked = -9.0; run_.give_up(); kit.state = kit.DOWN; wake()
	else: _asked = real; hud.say("Again to give up this run")
var _asked := -9.0

static func nothing() -> Dictionary: return {"move": Vector3.ZERO, "aim": Vector3.ZERO, "aim_at": Vector3.ZERO, "fire": false, "blade": false, "fire_p": false, "blade_p": false, "dash_p": false, "swap_p": false, "twin_p": false, "nova_p": false, "flask_p": false, "use_p": false, "use": false, "dash": false}

func read_input() -> Dictionary:
	var it := nothing(); var walk := func(id: String) -> float: return float(Keys.held(id, false))
	var mv := Vector3(walk.call("right") - walk.call("left"), 0, walk.call("down") - walk.call("up"))
	if pad:
		var ls := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)); var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if ls.length() > .2: mv = Vector3(ls.x, 0, ls.y) * clampf((ls.length() - .2) / .7, 0, 1) / maxf(ls.length(), .01)
		var a: Vector3 = Vector3(rs.x, 0, rs.y) if rs.length() > .3 else mv if mv.length() > .3 else kit.aim
		it.aim = _help(a.normalized()); it.aim_at = kit.pos + it.aim * _reach(it.aim); it.aim_at.y = .6
	else:
		var m := get_viewport().get_mouse_position(); it.aim_at = mouse_at(m); var a: Vector3 = it.aim_at - kit.pos; a.y = 0; it.aim = a.normalized() if a.length() > .2 else kit.aim
	for id: String in ["use", "dash", "fire", "blade"]: it[id] = Keys.held(id, pad)
	it.move = mv.limit_length(1)
	for k: String in tapped: it[k] = true
	tapped.clear(); return it

## Where the mouse points at gun height. Pointing at an enemy in the air counts as pointing at it, not at the floor far behind.
func mouse_at(m: Vector2) -> Vector3:
	var o := cam.project_ray_origin(m); var n := cam.project_ray_normal(m)
	for f in foes:
		if f.gone or f.pos.y < .5: continue
		var c: Vector3 = f.center(); if (c - o - n * (c - o).dot(n)).length() < f.r + .5: return Vector3(f.pos.x, .6, f.pos.z)
	return o + n * ((.6 - o.y) / n.y)

func _help(a: Vector3) -> Vector3:
	var out := a; var close_: float = deg_to_rad(T.v.aim_help)
	for f in foes:
		if f.gone or f.waiting(): continue
		var d: Vector3 = f.pos - kit.pos; d.y = 0; var ang := a.angle_to(d.normalized())
		if d.length() < 15 and ang < close_: close_ = ang; out = d.normalized()
	return out

func _reach(a: Vector3) -> float:
	var out := 8.0; var score_ := .94
	for f in foes:
		if f.gone or f.waiting(): continue
		var d: Vector3 = f.pos - kit.pos; d.y = 0
		if d.length() < 15 and a.dot(d.normalized()) > score_: score_ = a.dot(d.normalized()); out = d.length()
	return out
