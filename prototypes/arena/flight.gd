extends Node3D
## The giant jump pad: a stone compass. Stand still on it and it throws you so high that the whole level shrinks away under you. Clouds close over the screen,
## and while they do, the next place is put where the last one was. Then you come down on it, hard.

const Craft := preload("res://craft.gd"); const Fx := preload("res://fx.gd"); const CLOUD := preload("res://cloud.gdshader"); const Echo := preload("res://echo.gd")
const HOLD := .62; const UP := 1.35; const TOP := 78.0; const DOWN := .92; const DROP := 44.0; const LEAST := .85   # seconds standing on it, going up, metres up; seconds down, from how high, and the least time in the clouds
var A; var mesh: Mesh; var compass: Mesh; var pads: Array = []; var phase := ""; var t := 0.0; var hold := 0.0; var from := Vector3.ZERO; var to := Vector3.ZERO; var swap := Callable(); var land := Callable(); var sky: ColorRect; var cover := 0.0; var gone := 0.0; var tilt := 0.0; var quick := false; var title := ""; var under := ""; var shown := 0.0; var colours := {}

func setup(arena) -> void:
	A = arena; var c := Craft.new(41); _compass(c, 4.5); compass = c.done(); c = Craft.new(42); _compass(c, 3.0); var st := Color("a3949a")
	for i in 4: var a := TAU * (i + .5) / 4; var p := Vector3(cos(a), 0, sin(a)) * 3.5; c.slab(p + Vector3(0, .1, 0), Vector3(1.0, .4, 1.0), Basis(Vector3.UP, -a), st.darkened(.1), .0, .1); c.slab(p + Vector3(0, .55, 0), Vector3(.70, .7, .70), Basis(Vector3.UP, -a), st, .0, .1); c.slab(p + Vector3(0, .95, 0), Vector3(.88, .16, .88), Basis(Vector3.UP, -a), Color("f0a53c"), .0, .15, .1); c.crystal(p + Vector3(0, 1.05, 0), .26, 1.0, Vector3.ZERO, Color("6fe9ff"), 6, .6)
	mesh = c.done()
	var layer := CanvasLayer.new(); layer.layer = 1; add_child(layer); sky = ColorRect.new(); sky.set_anchors_preset(Control.PRESET_FULL_RECT); sky.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = CLOUD; sky.material = m; sky.visible = false; layer.add_child(sky)

## Rings of stone and gold, and an eight-pointed star.
func _compass(c: RefCounted, r: float) -> void:
	var gold := Color("cf8f3c"); var hot := Color("f0bd58"); var pale := Color("a89aa0"); var dark := Color("7b6d7c"); var low := Color("6f5f72")
	c.turned(Vector3.ZERO, [[r * 1.02, -.2, low], [r * 1.02, .07, gold, .08], [r * .955, .09, gold, .08], [r * .955, .045, dark], [r * .80, .045, dark], [r * .80, .09, gold, .08], [r * .755, .09, gold, .08], [r * .755, .045, pale], [r * .47, .045, pale], [r * .47, .09, gold, .08], [r * .435, .09, gold, .08], [r * .435, .045, dark], [0, .045, dark]], 40)
	for i in 24: var a := TAU * i / 24; c.slab(Vector3(cos(a), 0, sin(a)) * r * .61 + Vector3(0, .046, 0), Vector3(r * .29, .012, .035), Basis(Vector3.UP, -a), low.lightened(.15), .0, .0)
	for i in 8:
		var a := TAU * i / 8 - PI * .5; var far := r * (.74 if i % 2 == 0 else .50); var near := r * (.17 if i % 2 == 0 else .13); var tip := Vector3(cos(a) * far, .10, sin(a) * far); var up := Vector3(0, .17, 0)
		for s: float in [-1.0, 1.0]: var b := a + s * PI / 8; c.tri(up, tip, Vector3(cos(b) * near, .10, sin(b) * near), hot if s > 0 else gold.darkened(.16), Vector3.UP, .12 if s > 0 else .0)
	for i in 4: var a := TAU * (i + .5) / 4; c.slab(Vector3(cos(a), 0, sin(a)) * r * .885 + Vector3(0, .09, 0), Vector3(r * .20, .10, r * .16), Basis(Vector3.UP, -a), hot, .0, .12, .1)
	for i in 4: var a := TAU * i / 4; c.slab(Vector3(cos(a), 0, sin(a)) * r * .885 + Vector3(0, .07, 0), Vector3(r * .10, .08, r * .07), Basis(Vector3.UP, -a), Color("6fe9ff"), .0, .12, .8)

## Drawn once behind the start screen.
func warm(on: bool) -> void: sky.visible = on; (sky.material as ShaderMaterial).set_shader_parameter("cover", .02 if on else 0.0)
func busy() -> bool: return phase != ""
func covered() -> bool: return phase == "hidden"
## Never mind.
func stop() -> void: phase = ""; cover = 0; tilt = 0; hold = 0; shown = 0; title = ""; clear(); A.echo.riding = false; A.echo.high = 0

## A pad at p. what: what happens behind the clouds. then: what happens when you are down again.
func pad(p: Vector3, what: Callable, then: Callable, rises := true, big := false) -> void:
	var n := Node3D.new(); add_child(n); n.position = p; var m := MeshInstance3D.new(); m.mesh = compass if big else mesh; m.material_override = A.rides.metal; n.add_child(m); var e := {"nodes": []}
	A.rides._sign(0, Vector2(3.0, 3.0), Vector3.ZERO, Basis(Vector3.RIGHT, -PI * .5), e); A.rides._sign(1, Vector2(3.4, 5.4), Vector3.ZERO, Basis(), e); for q in e.nodes: q.reparent(n, false)
	e.nodes[0].transform = Transform3D(Basis(Vector3.RIGHT, -PI * .5), Vector3(0, .20, 0)); e.nodes[1].transform = Transform3D(Basis(Vector3.RIGHT, -PI / 6), Vector3(0, 3.4, 0)); n.scale = Vector3.ONE * (.01 if rises else 1.0); pads.append({"node": n, "at": p, "swap": what, "then": then, "t": 0.0, "arrows": e.nodes, "off": false})
	if rises: A.fx.ring(p, 6.0, Fx.CYAN, .6); A.fx.cracks(p, 4.0, Fx.CYAN, 1.4); A.fx.puff(p, 22, Color(.93, .92, 1.0), 8); A.sfx.play("nova", .6, 1.3); A.kick(Vector3(0, 0, .3))

func clear() -> void:
	for p: Dictionary in pads: p.node.queue_free()
	pads.clear(); hold = 0

func step(dt: float) -> void:
	if phase != "": t += dt; call("_" + phase, dt); return
	shown = maxf(0, shown - dt)
	for p: Dictionary in pads:
		p.t += dt; var u := clampf(p.t * 2.2, 0, 1); p.node.scale = Vector3.ONE * maxf(p.node.scale.x, 1.0 - pow(1.0 - u, 3.0) + .10 * sin(u * PI)) if u < 1 else Vector3.ONE
		if p.t < .8: continue
		var k = A.kit; var on: bool = k.state == k.FREE and Vector2(k.pos.x - p.at.x, k.pos.z - p.at.z).length() < 1.9 and k.vel.length() < 3.0 and not A.rides.busy() and not A.cards.open
		if p.off: p.off = on; continue   # you came down on it. Step off once before it goes again
		if not on: hold = maxf(0, hold - dt * 3) if hold > 0 else 0.0; continue
		var was := hold; hold += dt; if was <= 0: A.sfx.play("charge", .9, 1.1)
		var o := Vector3(randfn(0, 1), 0, randfn(0, 1)).normalized() * 3.4; A.fx.bits.append([p.at + o + Vector3(0, .2, 0), -o * 3.2 + Vector3(0, 2, 0), Fx.CYAN if randf() < .7 else Fx.WHITE, 0.0, .24, .07, 0, randf()])
		if hold >= HOLD: hold = 0; go(p.at, p.swap, p.then); return

## Up, from here.
func go(at: Vector3, what: Callable, then: Callable) -> void:
	from = at; swap = what; land = then; phase = "up"; t = 0; quick = false; gone = 0; _seat(); A.kit.rig.squash(1); A.sfx.play("meteor", 1.0, 1.2); A.sfx.play("hurl", 1.1, .7); A.sfx.play("launch", 1.0, .7); A.fx.cracks(from, 6.0, Fx.CYAN, 1.6); A.fx.ring(from, 9.0, Fx.WHITE, .5); A.fx.ring(from, 5.0, Fx.CYAN, .35); A.fx.puff(from, 34, Color(.93, .92, 1.0), 14); A.fx.burst(from + Vector3(0, .4, 0), 50, Fx.CYAN, 20, Vector3.UP, .09, 16); A.fx.light(from, Fx.CYAN, 9, .35, 14); A.kick(Vector3(0, 0, -.6)); A.punch = maxf(A.punch, 1.8); A.rumble(1, .4)
	A.impact(from + Vector3(0, 1, 0), Color(.16, .55, 1.0))
## You went down. The clouds take you home without the trip up.
func wake(what: Callable, then: Callable) -> void: swap = what; land = then; phase = "up"; t = 0; quick = true; from = Vector3(A.kit.pos.x, 0, A.kit.pos.z); _seat(); A.kit.visible = false

func _seat() -> void:
	var k = A.kit; k.state = k.RIDE; k.st = 0; k.vel = Vector3.ZERO; k.cut_t = -1; k.cut_i = -1; k.rig.swing = ""; k.b_dash = 0; k.b_blade = 0; k.safe = 9; A.shots.clear(); A.echo.reset(); if not quick: A.echo.on = true; A.echo.riding = true; A.echo.age = 9; A.echo.left = 9; A.echo.act = ""; A.echo.facing = Vector3.FORWARD
	for i in 2: A.rides.tails[i][1].clear()

func _up(dt: float) -> void:
	var u := clampf(t / (UP if not quick else .55), 0, 1); cover = smoothstep(.50, .96, u) if not quick else smoothstep(0, .9, u); gone += dt * (.3 + 2.6 * u); tilt = smoothstep(.02, .55, u) if not quick else 0.0
	if not quick: var y := TOP * (.30 * (1.0 - pow(1.0 - minf(u * 2.6, 1.0), 2.0)) + .70 * u * u); _fly(from, y, u)
	if u >= 1: phase = "hidden"; t = 0; cover = 1; A._wipe(); swap.call(); to = A.kit.pos; _seat_again(); shown = 3.4

func _seat_again() -> void: var q := quick; quick = false; _seat(); quick = q

func _hidden(dt: float) -> void:
	gone += dt * 2.9; A.kit.pos = to + Vector3(0, DROP, 0); A.echo.pos = to; A.echo.high = DROP + 6
	if A.world.work(200.0 if not A.auto else 14.0) and t > LEAST: phase = "down"; t = 0; A._camera(0, true); A.sfx.play("fall", .9, .8)

func _down(dt: float) -> void:
	var u := clampf(t / DOWN, 0, 1); cover = 1.0 - smoothstep(.0, .55, u); gone += dt * 2.6 * (1 - u); tilt = 1.0 - smoothstep(.10, .92, u); _fly(to, DROP * (1.0 - pow(u, 1.55)), u)
	if u < 1: return
	phase = ""; cover = 0; tilt = 0; var k = A.kit; k.pos = to; k.state = k.FREE; k.st = 0; k.since_dash = 9; k.safe = 1.2; k.land_t = .30; k.rig.squash(1); k.last_safe = to; k.vel = Vector3.ZERO; A.echo.riding = false; A.echo.high = 0; A.echo.left = .5; A.echo.age = 1; A.echo.pos = A.back_on(to + Vector3(1.4, 0, .4)); A.echo._last = A.echo.pos
	A.fx.cracks(to, 5.5, Fx.CYAN, 1.6); A.fx.ring(to, 8.0, Fx.WHITE, .5); A.fx.ring(to, 4.5, Fx.CYAN, .32); A.fx.puff(to, 28, Color(.93, .92, 1.0), 12); A.fx.chips(to, 14, Color(.5, .4, .6), 8, Vector3.ZERO, .18); A.fx.light(to, Fx.CYAN, 9, .3, 13); A.sfx.play("meteor", 1.0, 1.1); A.kick(Vector3(0, 0, .7)); A.punch = maxf(A.punch, 1.6); A.rumble(1, .35); A.did("flight"); land.call()

func _fly(p: Vector3, y: float, u: float) -> void:
	var k = A.kit; k.pos = Vector3(p.x, y, p.z); k.ride_k = u; k.look = Vector3(0, 0, 1) if phase == "down" else Vector3(sin(t * 3.0), 0, cos(t * 3.0)); var a := t * 7.5; var o := Vector3(cos(a), 0, sin(a)) * 1.7 * smoothstep(0, .2, u) * (1.0 - smoothstep(.85, 1.0, u) * .3); A.echo.pos = Vector3(p.x, 0, p.z) + o; A.echo.high = y + .3 * sin(t * 5); A.echo.facing = o.cross(Vector3.UP).normalized() if o.length() > .1 else Vector3.FORWARD
	A.rides._tail(0, k.pos + Vector3(0, .8, 0)); A.rides._tail(1, A.echo.pos + Vector3(0, A.echo.high + .8, 0))

func show_all() -> void:
	sky.visible = cover > .001
	if not sky.visible: return
	var m := sky.material as ShaderMaterial; var L: Dictionary = A.world.tint; m.set_shader_parameter("cover", cover); m.set_shader_parameter("run", gone if phase != "down" else gone); m.set_shader_parameter("size", A.get_viewport().get_visible_rect().size); m.set_shader_parameter("light", (L.cloud as Color).lerp(Color.WHITE, .35)); m.set_shader_parameter("shade", (L.shade as Color).lerp(L.cloud, .25)); m.set_shader_parameter("deep", (L.shade as Color).lerp(L.top, .45))
