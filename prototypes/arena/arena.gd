extends Node3D
## The feel test. Plain shapes, real timing. Holds the world, the camera, time itself, the waves, and the rules everyone shares.

const T := preload("res://tune.gd"); const Rig := preload("res://rig.gd"); const Fx := preload("res://fx.gd"); const Sfx := preload("res://sfx.gd")
const Kit := preload("res://kit.gd"); const Echo := preload("res://echo.gd"); const Foe := preload("res://foe.gd"); const Shots := preload("res://shots.gd"); const Hud := preload("res://hud.gd")
const GUNS := [["spark", "spark"], ["spark", "clap"], ["clap", "spark"], ["clap", "clap"]]
const GUN_NAMES := {"spark": "Twin Sparks", "clap": "Thunderclap"}

var islands: Array[PackedVector2Array] = []; var blocks: Array = [[Vector3(-4.6, 0, -4.2), .95], [Vector3(5.4, 0, 3.6), .95], [Vector3(4.2, 0, -5.6), .7]]
var kit: Node3D; var echo: Node3D; var shots: Node3D; var fx: Node3D; var sfx: Node; var hud: Control; var cam: Camera3D; var sun: DirectionalLight3D; var env: Environment; var ground_mat: ShaderMaterial
var foes: Array[Node3D] = []; var comebacks: Array = []
var mode := "practice"; var style := "cross"; var guns: Array = GUNS[0]; var gun_set := 0
var auto := true; var paused := true; var pad := false
var clock := 0.0; var real := 0.0; var frozen := 0.0; var last_freeze := -9.0; var slow_t := 0.0; var slip_t := 0.0; var hold := false; var stain := 0.0; var dim := 0.0
var meter := 0.0; var twin_t := -1.0; var twin_hit := false
var fight := 0; var wave := 0; var wave_wait := 0.0; var kills := 0; var best := 0; var clear_t := 0.0
var counts := {}; var dealt := {"gun": 0.0, "blade": 0.0, "echo": 0.0, "other": 0.0}; var dashes := 0; var dashes_in := 0; var last_cross := -9.0
var focus := Vector3.ZERO; var kicked := Vector3.ZERO; var punch := 0.0
var tapped := {}; var trig := [false, false]

func _ready() -> void:
	T.load_saved(); process_priority = -1
	_light(); _land(); cam = Camera3D.new(); cam.fov = 15; cam.near = 5; cam.far = 140; cam.rotation_degrees.x = -30; add_child(cam); cam.current = true
	sfx = Sfx.new(); add_child(sfx); fx = Fx.new(); fx.cam = cam; add_child(fx); fx.gem_got.connect(func() -> void: sfx.play("gem", .35, 1.0, .1, .04))
	shots = Shots.new(); shots.A = self; add_child(shots); kit = Kit.new(); add_child(kit); kit.setup(self); echo = Echo.new(); add_child(echo); echo.setup(self)
	var layer := CanvasLayer.new(); add_child(layer); hud = Hud.new(); hud.A = self; layer.add_child(hud)
	practice(); _camera(0, true)
	# draw one of everything behind the start screen, so nothing stutters the first time it appears
	for m in 8: fx._shape(m, Transform3D(Basis().scaled(Vector3.ONE * .01), Vector3(0, -3, 0)), .3, Color.WHITE)

# --- the place

func _light() -> void:
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-52, -38, 0); sun.light_color = Color(1, .97, .92); sun.light_energy = .78; sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 90; sun.shadow_opacity = .55; add_child(sun)
	var w := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(.2, .17, .33); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.72, .68, .95); env.ambient_light_energy = .46; w.environment = env; add_child(w)
	ground_mat = ShaderMaterial.new(); ground_mat.shader = preload("res://ground.gdshader")

func _land() -> void:
	islands = [_isle(Vector2(0, 0), 11.5, 10.5, .0), _isle(Vector2(19.5, -3.5), 4.2, 4.4, .3), _isle(Vector2(-19.5, 2.5), 4.4, 4.2, .1), _isle(Vector2(3.5, -18.2), 4.8, 4.0, .2), _isle(Vector2(-6.0, 18.6), 4.6, 4.2, .4)]
	for p in islands:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := p.size(); var mid := Vector2.ZERO
		for q in p: mid += q / n
		for i in n:
			var a := p[i]; var b := p[(i + 1) % n]; var out := Vector3(b.y - a.y, 0, a.x - b.x).normalized()
			if out.dot(Vector3(a.x - mid.x, 0, a.y - mid.y)) < 0: out = -out
			for v: Vector2 in [mid, a, b]: st.set_normal(Vector3.UP); st.add_vertex(Vector3(v.x, 0, v.y))
			for v: Array in [[a, 0], [a, -7], [b, 0], [b, 0], [a, -7], [b, -7]]: st.set_normal(out); st.add_vertex(Vector3(v[0].x, v[1], v[0].y))
		var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = ground_mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	for b: Array in blocks:
		var m := MeshInstance3D.new(); m.mesh = Rig.cone(b[1], 1.3, b[1] * .92, 8); m.material_override = Rig.paint(Color(.55, .50, .70)); m.position = b[0] + Vector3(0, .62, 0); add_child(m)

func _isle(c: Vector2, rx: float, rz: float, turn: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 8: var a := TAU * (i + .5) / 8 + turn * .3; p.append(c + Vector2(cos(a) * rx, sin(a) * rz))
	return p

func ground(p: Vector3) -> int:
	var q := Vector2(p.x, p.z)
	for i in islands.size():
		if Geometry2D.is_point_in_polygon(q, islands[i]): return i
	return -1

func _edge(p: Vector3, i: int) -> Vector3:
	var q := Vector2(p.x, p.z); var best_ := q; var d := INF; var poly := islands[i]; var mid := Vector2.ZERO
	for k in poly.size():
		mid += poly[k] / poly.size(); var c := Geometry2D.get_closest_point_to_segment(q, poly[k], poly[(k + 1) % poly.size()])
		if c.distance_squared_to(q) < d: d = c.distance_squared_to(q); best_ = c
	best_ += (mid - best_).normalized() * .03; return Vector3(best_.x, p.y, best_.y)

## The nearest solid ground to p.
func back_on(p: Vector3, inside := .4) -> Vector3:
	if ground(p) >= 0: return p
	var out := p; var d := INF
	for i in islands.size(): var e := _edge(p, i); if e.distance_squared_to(p) < d: d = e.distance_squared_to(p); out = e + (Vector3(0, 0, 0) - e).normalized() * 0.0
	var i2 := ground(out); var mid := Vector2.ZERO
	for q in islands[maxi(i2, 0)]: mid += q / 8.0
	return out + (Vector3(mid.x, out.y, mid.y) - out).normalized() * inside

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
		var e := d.rotated(Vector3.UP, deg_to_rad(turn)); var s := off + .4
		while s <= T.v.leap_len:
			if ground(p + e * s) >= 0 and (ground(p + e * s) != ground(p) or s > off + 1.0):
				var far := minf(s + 1.1, T.v.leap_len + .8); var at := p + e * (far if ground(p + e * far) >= 0 else s + .2)
				return {"dir": e, "to": push_out(at, .4), "leap": true, "missed": false}
			s += .2
	var tip: Vector3 = p + d * float(T.v.leap_len); var near_ := back_on(tip)
	if near_.distance_to(tip) < 1.6 and ground(near_) != ground(p): return {"dir": (near_ - p).normalized(), "to": near_, "leap": true, "missed": false}
	if len_ - off < 1.4 or T.v.falling < 1: out.to = p + d * maxf(off - .25, .05); return out   # only just over: stop at the edge
	out.to = p + d * maxf(len_, off + 1.8); out.leap = true; out.missed = true; return out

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

func shoot(m: Vector3, d: Vector3, gun: String, who: String, hot: bool) -> void:
	var from: Vector3 = kit.pos if who == "kit" else echo.pos; var k: float = T.v.load_dmg if hot else 1.0; var sp: float = T.v.shot_speed; m.y = maxf(m.y, .5)
	if gun == "spark":
		shots.fire(m, d * sp, T.v.spark_dmg * k, who, from, hot); fx.star(m + d * .25, .34 if not hot else .6, Fx.GOLD if hot else Fx.CYAN, .05)
		sfx.play("loaded" if hot else "shot" if who == "kit" else "shot2", .55 if who == "kit" else .35); kick(-d * float(T.v.kick) * (1.0 if who == "kit" else .3))
	else:
		for i in 6: shots.fire(m, d.rotated(Vector3.UP, deg_to_rad(randf_range(-13, 13))) * sp * randf_range(.85, 1.1), T.v.clap_dmg * k, who, from, hot); shots.mine[-1][2] = .26
		fx.star(m + d * .4, .9, Fx.GOLD if hot else Fx.CYAN, .07); sfx.play("clap", .9 if who == "kit" else .6, 1.2 if hot else 1.0); kick(-d * float(T.v.kick) * (5.0 if who == "kit" else 1.5))
		if who == "kit" and kit.state == kit.FREE: kit.vel -= d * 4

## A blast on the floor: slam, meteor, or a spiked enemy landing. Returns how many it hit.
func shock(p: Vector3, r: float, dmg: float, how: String, pop: float, big: bool, not_me: Node3D = null, who := "kit") -> int:
	fx.ring(p, r * 1.1, Fx.GOLD if big else Fx.WHITE, .42); fx.ring(p, r * .7, Fx.CORAL if big else Fx.CYAN, .30); fx.puff(p, 12 if not big else 24, Color(.93, .90, .97), r * 2.2); fx.burst(p, 10 if not big else 22, Color(.72, .68, .84), r * 2.4, Vector3.ZERO, .16 if not big else .24, 8)
	sfx.play("meteor" if big else "slam", 1.0, 1.0, .05, .05); kick(Vector3(0, 0, .28 if not big else .5)); freeze(.05 if not big else .08, big); rumble(.7 if not big else 1.0, .15); punch = .5 if not big else 1.0; shots.clear_near(p, r); var n := 0
	for f: Node3D in near(p, r):
		if f == not_me or f.ball.size() or f.spiked: continue
		var d: Vector3 = f.pos - p; d.y = 0; d = d.normalized() if d.length() > .1 else Vector3.RIGHT
		if f.hurt(dmg, how, p, who): n += 1
		if f.gone: continue
		f.push(d * 3.5); f.stun(.3)
		f.popped = true
		if f.kind == "mite": f.launch(pop)
		elif f.light(): f.launch(pop * .78)
	return n

func kick(v: Vector3) -> void: kicked = (kicked + v * float(T.v.shake)).limit_length(.6)
func rumble(k: float, t: float) -> void: if pad: Input.start_joy_vibration(0, k * .6, k, t)

func freeze(t: float, force := false) -> void:
	if not force and real - last_freeze < .25: return
	frozen = maxf(frozen, minf(t, .1) * float(T.v.freeze)); last_freeze = real

func score(n: float) -> void:
	if twin_t >= 0: return
	var need: float = T.v.twin_need; var was := meter; meter = minf(need, meter + n)
	if was < need and meter >= need: sfx.play("full"); call_out("TWIN STRIKE READY", kit.pos, Fx.GOLD)

func crossed(f: Node3D) -> void:
	if clock - last_cross < .22: return
	last_cross = clock; score(1); sfx.play("cross", .6, 1.0, .0, .12); fx.star(f.center(), 1.0, Fx.CYAN, .12); did("cross", f.pos)
	if echo.on: fx.line(Vector3(kit.pos.x, .7, kit.pos.z), Vector3(echo.pos.x, .7, echo.pos.z), .34, Fx.CYAN, .22)
	freeze(.04)

func count(how: String, who: String, dmg: float) -> void:
	if who == "echo": dealt.echo += dmg
	elif how in ["shot", "loaded"]: dealt.gun += dmg
	elif how in ["cut", "slash", "mark", "slam"]: dealt.blade += dmg
	else: dealt.other += dmg

func note_dash(p: Vector3, d: Vector3) -> void:
	dashes += 1; var f := closest(p, 12)
	if f and d.dot((f.pos - p).normalized()) > .4: dashes_in += 1

const SAY := {"launch": "LAUNCH", "daze": "DAZED", "slash": "DASH SLASH", "slam": "SLAM", "meteor": "METEOR!", "guncut": "GUN-CUT!", "juggle": "JUGGLE", "spike": "SPIKE!", "pinball": "PINBALL!", "return": "RETURN TO SENDER", "cross": "CROSSFIRE", "ring": "RING OUT!", "slip": "SLIPSTREAM", "twin": "", "style": ""}
func did(id: String, p: Vector3, text := "-") -> void:
	var n: int = counts.get(id, 0) + 1; counts[id] = n
	if n == 1: hud.tick(id)
	if text == "-": text = SAY.get(id, "") if n <= 2 or not id in ["launch", "daze", "slash", "slam", "cross"] else ""
	if text != "": call_out(text, p, Fx.GOLD if id in ["meteor", "guncut", "spike", "pinball", "ring"] else Fx.CYAN)

func call_out(text: String, p: Vector3, c: Color) -> void: hud.say(text, p, c)

func slipstream(p: Vector3) -> void:
	if T.v.slip < 1 or slip_t > 0: return
	slip_t = T.v.slip_time; echo.left += echo.life(); sfx.play("slip"); fx.ring(kit.pos, 2.4, Fx.VIOLET, .4); fx.star(p, .8, Fx.VIOLET); score(1); did("slip", kit.pos)

func twin_ready() -> bool: return meter >= T.v.twin_need and twin_t < 0 and not echo.dancing
func twin_strike() -> void: twin_t = 0; twin_hit = false; meter = 0; hold = true; kit.safe = 3; sfx.play("draw", 1.1, .7)
func _twin(rt: float) -> void:
	twin_t += rt
	if twin_t > .80 and not twin_hit:
		twin_hit = true; sfx.play("twin", 1.2); freeze(.1, true); punch = 1.6; kick(Vector3(.5, 0, .3)); rumble(1, .4); var c: Vector3 = Vector3(focus.x, 1, focus.z)
		for s: float in [-1.0, 1.0]: fx.line(c + Vector3(-11 * s, 0, 8), c + Vector3(11 * s, 0, -8), 2.6, Fx.CYAN if s > 0 else Fx.GOLD, .6)
		shots.theirs.clear()
		for f: Node3D in foes.duplicate():
			if f.gone or not on_screen(f.pos, 0): continue
			if f.armour: f.crack()
			fx.line(f.center() - Vector3(1.8, 0, 1.2), f.center() + Vector3(1.8, 0, -1.2), .5, Color.WHITE, .4); f.hurt(T.v.twin_dmg, "twin", kit.pos, "twin")
			if not f.gone: f.launch(8); f.push((f.pos - kit.pos).normalized() * 6)
		did("twin", kit.pos)
	if twin_t > 1.0: twin_t = -1; hold = false; kit.safe = .6

func on_screen(p: Vector3, margin := 30.0) -> bool:
	var q := cam.unproject_position(p); var s := Vector2(get_viewport().get_visible_rect().size); return q.x > margin and q.y > margin and q.x < s.x - margin and q.y < s.y - margin

func may_attack(f: Node3D) -> bool:
	if mode == "practice" and not f.turret or kit.state == kit.DOWN: return false
	var n := 0
	for o in foes: if not o.gone and o.attacking(): n += 1
	return n < 3 and on_screen(f.pos)

func killed(f: Node3D) -> void:
	kills += 1
	if mode == "practice": comebacks.append([f.kind, f.home, f.turret, 1.8])
	elif foes.filter(func(o: Node3D) -> bool: return not o.gone).is_empty() and wave >= 3: slow_t = .35; punch = 1.2

# --- practice and fights

func spawn(kind: String, at: Vector3, idle := false, turret := false) -> Node3D:
	var f := Foe.new(); add_child(f); f.setup(self, kind, at); f.idle = idle; f.turret = turret; foes.append(f); return f

func _wipe() -> void:
	for f in foes: f.queue_free()
	foes.clear(); comebacks.clear(); shots.clear(); fx.clear(); echo.reset(); hold = false; twin_t = -1; slip_t = 0; slow_t = 0; frozen = 0; stain = 0

func practice() -> void:
	mode = "practice"; _wipe(); kit.reset(Vector3(-5, 0, 2.5))
	for q: Array in [["beetle", 1.2, .2], ["beetle", 3.4, 1.6], ["beetle", 3.0, -1.6], ["mite", -1.0, -4.8], ["mite", .2, -5.8], ["mite", 1.2, -4.6], ["mite", -8.8, -1.2], ["shell", -1.6, 6.4], ["mite", 18.6, -3.0], ["mite", 19.8, -4.4], ["mite", 20.4, -2.6], ["mite", -19.0, 2.0], ["mite", -20.2, 3.0]]: spawn(q[0], Vector3(q[1], 0, q[2]), true)
	spawn("beetle", Vector3(8.6, 0, -2.6), false, true)

func start_fight() -> void: mode = "fight"; _wipe(); kit.reset(Vector3(0, 0, 3)); fight = 1; wave = 0; wave_wait = .8; kills = 0; clear_t = 0
func fighting() -> bool: return clear_t <= 0
func down() -> void: best = maxi(best, fight * 10 + wave); sfx.play("fall", 1.0, .6); slow_t = .4; hold = false

func _waves(dt: float) -> void:
	if kit.state == kit.DOWN: return
	if clear_t > 0:
		clear_t -= dt
		if clear_t <= 0: fight += 1; wave = 0; wave_wait = .1
		return
	var alive := foes.filter(func(o: Node3D) -> bool: return not o.gone).size()
	if wave_wait > 0:
		wave_wait -= dt
		if wave_wait <= 0: _next_wave()
	elif wave >= 3 and alive == 0: clear_t = 2.6; kit.hearts = 3; sfx.play("wave"); call_out("ISLAND CLEAR", kit.pos, Fx.GOLD); shots.theirs.clear()
	elif wave < 3 and alive <= maxi(1, int(_wave_size * .2)): wave_wait = .5
var _wave_size := 6

func _next_wave() -> void:
	wave += 1; var hard := fight - 1; var list: Array = []
	var plan: Array = [[5, 1, 0], [3, 3, 0], [4, 2, 1]][wave - 1]
	for i in plan[0] + hard * 2: list.append("mite")
	for i in plan[1] + (hard + 1) / 2: list.append("beetle")
	for i in plan[2] + hard / 2: list.append("shell")
	_wave_size = list.size(); sfx.play("warn", 1.0, .6)
	for k: String in list:
		var at := Vector3.ZERO
		for tries in 30:
			var i := 0 if randf() < .88 or k == "shell" or fight == 1 and wave == 1 else randi_range(1, 4); var c := Vector2.ZERO; for q in islands[i]: c += q / 8.0
			var a := randf() * TAU; var rr := sqrt(randf()) * (9.4 if i == 0 else 2.8); at = Vector3(c.x + cos(a) * rr, 0, c.y + sin(a) * rr)
			if at.distance_to(kit.pos) > 5.0 and ground(at) >= 0 and push_out(at, 1.2).distance_to(at) < .01: break
		spawn(k, back_on(at))

func set_style(s: String) -> void:
	if s == style: return
	style = s; echo.reset(); sfx.play("swap", .8)
	for f in foes: f.marks = 0; f.tangled = 0; f.ball = {}
	call_out(Echo.NAMES[s].to_upper(), kit.pos, Fx.CYAN)

func next_guns() -> void: gun_set = (gun_set + 1) % GUNS.size(); guns = GUNS[gun_set]; sfx.play("tick"); call_out("%s + %s" % [GUN_NAMES[guns[0]], GUN_NAMES[guns[1]]], kit.pos, Fx.CYAN)

# --- time

func _process(d: float) -> void:
	if not auto: return
	sfx.volume = T.v.sound
	if paused: tapped.clear(); hud.queue_redraw(); return
	run(minf(d, .05), read_input())

func run(d: float, it: Dictionary) -> void:
	var n := maxi(1, ceili(d * 120.0 - .01))
	for i in n:
		step(d / n, it); it.fire_p = false; it.blade_p = false; it.dash_p = false; it.swap_p = false; it.twin_p = false
	show_all(d)

func step(rt: float, it: Dictionary) -> void:
	real += rt; stain = maxf(0, stain - rt * 1.2); kit.listen(it, rt, frozen > 0 or twin_t >= 0)
	if frozen > 0: frozen -= rt; return
	if twin_t >= 0: _twin(rt); fx.step(rt, kit.pos); return
	var dt := rt
	if slow_t > 0: slow_t -= rt; dt = rt * .25
	var fdt := dt
	if slip_t > 0: slip_t -= rt; fdt = dt * T.v.slip_slow
	if hold: fdt = 0
	clock += dt; kit.step(dt, it); echo.step(dt)
	if fdt > 0:
		for f: Node3D in foes.duplicate(): if not f.gone: f.step(fdt)
	shots.step(dt, fdt); fx.step(dt, kit.pos)
	for i in range(foes.size() - 1, -1, -1): if foes[i].gone: foes[i].queue_free(); foes.remove_at(i)
	if mode == "fight":
		_waves(dt)
		if kit.state == kit.DOWN and kit.st > .5 and (it.fire_p or it.dash_p): start_fight()
		elif kit.state == kit.DOWN: kit.st += dt
	else:
		for i in range(comebacks.size() - 1, -1, -1):
			comebacks[i][3] -= dt
			if comebacks[i][3] <= 0: var c: Array = comebacks[i]; comebacks.remove_at(i); spawn(c[0], c[1], not c[2], c[2])

func show_all(d: float) -> void:
	var dt := d if frozen <= 0 and twin_t < 0 else 0.0
	kit.show_body(dt); echo.show_body(dt); var fdt := dt * (0.0 if hold else 1.0) * (float(T.v.slip_slow) if slip_t > 0 else 1.0)
	for f in foes: f.show_body(fdt)
	shots.show_all(); _camera(d); hud.queue_redraw()
	dim = move_toward(dim, 1.0 if echo.dancing or twin_t >= 0 else .45 if slip_t > 0 else 0.0, d * 9); sun.light_energy = lerpf(.78, .08, dim); env.ambient_light_energy = lerpf(.46, .16, dim); env.background_color = Color(.2, .17, .33).lerp(Color(.05, .04, .12), dim)

func _camera(d: float, now := false) -> void:
	kicked = kicked.lerp(Vector3.ZERO, minf(1, d * 14)); punch = move_toward(punch, 0, d * 6)
	var want: Vector3 = Vector3(kit.pos.x, 0, kit.pos.z) + kit.aim * 1.5
	if mode != "fight": want.x -= 1.3
	focus = want if now else focus.lerp(want, 1.0 - exp(-7.0 * d))
	var back := cam.global_basis.z; cam.position = focus + Vector3(0, .5, 0) + back * (float(T.v.zoom) - punch * 1.4) + cam.global_basis.x * kicked.x + cam.global_basis.y * -kicked.z

# --- what the player wants

func _input(e: InputEvent) -> void:
	if not auto: return
	if e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > .4: pad = true
	elif e is InputEventKey or e is InputEventMouseButton or e is InputEventMouseMotion and e.relative.length() > 2: pad = false
	if e is InputEventKey and e.pressed and not e.echo: _tap(e.physical_keycode)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT: tapped.fire_p = true
		elif e.button_index == MOUSE_BUTTON_RIGHT: tapped.blade_p = true
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_RIGHT_SHOULDER:
				tapped.blade_p = true
				if Input.is_joy_button_pressed(e.device, JOY_BUTTON_LEFT_SHOULDER): tapped.twin_p = true
			JOY_BUTTON_LEFT_SHOULDER:
				tapped.swap_p = true
				if Input.is_joy_button_pressed(e.device, JOY_BUTTON_RIGHT_SHOULDER): tapped.twin_p = true
			JOY_BUTTON_START: hud.toggle_menu()
			JOY_BUTTON_BACK: hud.toggle_panel()
			JOY_BUTTON_DPAD_RIGHT: _cycle(1)
			JOY_BUTTON_DPAD_LEFT: _cycle(-1)
			JOY_BUTTON_DPAD_UP: if not paused: next_guns()
			JOY_BUTTON_DPAD_DOWN: if not paused: _switch()
			JOY_BUTTON_A: if hud.menu: hud.toggle_menu()
	elif e is InputEventJoypadMotion:
		var i := 0 if e.axis == JOY_AXIS_TRIGGER_LEFT else 1 if e.axis == JOY_AXIS_TRIGGER_RIGHT else -1
		if i >= 0:
			if e.axis_value > .35 and not trig[i]: trig[i] = true; tapped["dash_p" if i == 0 else "fire_p"] = true
			elif e.axis_value < .2: trig[i] = false

func _tap(k: Key) -> void:
	match k:
		KEY_SPACE: tapped.dash_p = true
		KEY_SHIFT, KEY_Q: tapped.swap_p = true
		KEY_R: tapped.twin_p = true
		KEY_ESCAPE, KEY_P: hud.toggle_menu()
		KEY_TAB: hud.toggle_panel()
		KEY_G: if not paused: next_guns()
		KEY_T: if not paused: _switch()
		KEY_F: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if k >= KEY_1 and k <= KEY_6 and not paused: set_style(Echo.STYLES[k - KEY_1])

func _cycle(n: int) -> void: if not paused: set_style(Echo.STYLES[posmod(Echo.STYLES.find(style) + n, 6)])
func _switch() -> void:
	if mode == "practice": start_fight()
	else: practice()

static func nothing() -> Dictionary: return {"move": Vector3.ZERO, "aim": Vector3.ZERO, "aim_at": Vector3.ZERO, "fire": false, "blade": false, "fire_p": false, "blade_p": false, "dash_p": false, "swap_p": false, "twin_p": false}

func read_input() -> Dictionary:
	var it := nothing(); var key := func(a: Key, b: Key) -> float: return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0
	var mv := Vector3(key.call(KEY_D, KEY_RIGHT) - key.call(KEY_A, KEY_LEFT), 0, key.call(KEY_S, KEY_DOWN) - key.call(KEY_W, KEY_UP))
	if pad:
		var ls := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)); var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if ls.length() > .2: mv = Vector3(ls.x, 0, ls.y) * clampf((ls.length() - .2) / .7, 0, 1) / maxf(ls.length(), .01)
		var a: Vector3 = Vector3(rs.x, 0, rs.y) if rs.length() > .3 else mv if mv.length() > .3 else kit.aim
		it.aim = _help(a.normalized()); it.aim_at = kit.pos + it.aim * _reach(it.aim); it.aim_at.y = .6
		it.fire = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > .3; it.blade = Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER)
	else:
		var m := get_viewport().get_mouse_position(); it.aim_at = mouse_at(m); var a: Vector3 = it.aim_at - kit.pos; a.y = 0; it.aim = a.normalized() if a.length() > .2 else kit.aim
		it.fire = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT); it.blade = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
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
