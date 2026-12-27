extends Node
## Performs the moves for a clip. godot --path . --fixed-fps 60 --write-movie out.avi res://demo.tscn
## -- --part combos      only one part        -- --stills folder 12      a picture every 12 frames

const Arena := preload("res://arena.gd"); const T := preload("res://tune.gd")
var A; var folder := ""; var every := 12; var n := 0; var only := ""

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--stills": folder = a[i + 1]; every = int(a[i + 2])
		if a[i] == "--part": only = a[i + 1]
	T.v = T.fresh(); A = Arena.new(); A.auto = false; add_child(A); T.v = T.fresh(); A.paused = false; A.hud.menu = false; A.hud.plain = true; A.sfx.volume = .8
	for p: String in ["combos", "slam", "meteor", "dance", "bounce", "thread", "tag", "twin"]:
		if only == "" or only == p: seed(5); await call("_" + p)
	get_tree().quit()

func stage(style: String, at := Vector3.ZERO) -> void:
	A._wipe(); A.mode = "test"; A.style = style; A.kit.reset(at); A.kit.safe = 0; A.kit.aim = Vector3.RIGHT; A._camera(0, true); A.hud.says.clear()

func foe(kind: String, x: float, z := 0.0, more := 1.0) -> Node3D:
	var f: Node3D = A.spawn(kind, Vector3(x, 0, z), true); f.state = f.MOVE; f.visible = true; f.full *= more; f.hp = f.full; return f

func go(sec: float, what := {}) -> void:
	for i in maxi(1, roundi(sec * 60)):
		var it: Dictionary = Arena.nothing(); var t: Variant = what.get("at", null); var at: Vector3 = A.kit.pos + A.kit.aim * 5
		if t is Node3D and is_instance_valid(t): at = t.pos
		elif t is Vector3: at = t
		it.aim_at = Vector3(at.x, .6, at.z); var a: Vector3 = at - A.kit.pos; a.y = 0; it.aim = a.normalized() if a.length() > .3 else A.kit.aim
		it.move = what.get("move", Vector3.ZERO); it.fire = what.get("fire", false); it.blade = what.get("blade", false)
		if i == 0: for k: String in ["fire_p", "blade_p", "dash_p", "swap_p", "twin_p"]: it[k] = what.has(k)
		A.run(1.0 / 60, it); await get_tree().process_frame
		if folder != "" and n % every == 0: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [folder, n], .9)
		n += 1

func cut(at: Variant, k := 1) -> void:
	for i in k: await go(.10, {"blade_p": 1, "blade": true, "at": at}); await go(.12, {"at": at})

func _combos() -> void:
	stage("cross", Vector3(-6, 0, .8)); var f := foe("beetle", -.6, .2, 2.4); foe("beetle", 3.2, -.6); foe("mite", 3.8, 1.0); foe("mite", 2.6, 1.2); foe("mite", 4.8, -.2)
	await go(.75, {"at": f}); await go(1.35, {"fire": true, "at": f, "move": Vector3(-.1, 0, .12)}); await go(.18, {"dash_p": 1, "move": Vector3(1, 0, -.12), "at": f}); await go(.17, {"at": f}); await cut(f, 3); await go(.15, {"at": f}); await go(.9, {"fire": true, "at": f}); await go(.12, {"dash_p": 1, "blade_p": 1, "move": Vector3.RIGHT, "at": Vector3(9, 0, 0)}); await go(1.0)

func _slam() -> void:
	stage("cross", Vector3(-3, 0, 0)); var m: Array = []
	for q: Array in [[1.4, -1.0], [2.4, .6], [3.2, -.8], [2.2, -2.0], [4.0, .8], [1.2, 1.4]]: m.append(foe("mite", q[0], q[1], 2.4))
	await go(.35, {"move": Vector3.RIGHT}); await go(.75, {"blade_p": 1, "blade": true, "at": Vector3(2.2, 0, -.2)}); await go(.7, {"fire": true, "at": Vector3(6, 0, -.5)}); await go(.4)
	var f := foe("beetle", 8.9, -.3, 1.6); await go(.55, {"move": Vector3(1, 0, 0), "at": f}); await go(.12, {"dash_p": 1, "move": Vector3.RIGHT, "at": f}); await go(.16, {"at": f}); await cut(f, 2); await go(1.1, {"fire_p": 1, "at": f})

func _meteor() -> void:
	stage("cross", Vector3(6, 0, -1)); for q: Array in [[18.2, -3.4], [19.6, -4.6], [20.4, -2.8], [19.0, -2.0], [21.2, -4.0]]: foe("mite", q[0], q[1])
	await go(.45, {"move": Vector3(1, 0, -.1)}); await go(.12, {"dash_p": 1, "move": Vector3(1, 0, -.22)}); await go(1.5, {"blade_p": 1})

func _dance() -> void:
	stage("dance", Vector3(-6, 0, 1)); for q: Array in [[-2.2, .6, "beetle"], [-.6, .2, "mite"], [.6, 1.2, "beetle"], [2.2, -1.4, "beetle"], [1.0, -2.6, "mite"], [-.8, -3.0, "beetle"]]: foe(q[2], q[0], q[1], 1.15)
	await go(.35, {"move": Vector3.RIGHT}); await go(.2, {"dash_p": 1, "blade_p": 1, "move": Vector3(1, 0, -.02)}); await go(.12); await go(.22, {"dash_p": 1, "blade_p": 1, "move": Vector3(.55, 0, -1)}); await go(.25); await go(.72, {"dash_p": 1, "blade_p": 1, "move": Vector3(-1, 0, -.12)}); await go(2.0, {"swap_p": 1})

func _bounce() -> void:
	stage("bounce", Vector3(-2, 0, 3)); foe("beetle", -5, -2.5); foe("beetle", 3.5, -3); foe("mite", 0, -4.6); await go(.3); await go(.2, {"dash_p": 1, "move": Vector3(1, 0, .1)}); var e: Vector3 = A.echo.pos; await go(2.4, {"fire": true, "at": e, "move": Vector3(.2, 0, .25)}); await go(.4)

func _thread() -> void:
	stage("thread", Vector3(-5, 0, 2)); for q: Array in [[-1.6, .2, "beetle"], [0, -1.6, "mite"], [1.6, 0, "beetle"], [.4, 1.2, "mite"], [2.4, -1.8, "mite"]]: foe(q[2], q[0], q[1], 1.6)
	await go(.2); await go(.2, {"dash_p": 1, "move": Vector3(1, 0, .42)}); await go(.75, {"move": Vector3(1, 0, -.35)}); await go(.55, {"move": Vector3(.1, 0, -1)}); await go(.6, {"swap_p": 1}); await go(.8, {"blade_p": 1, "blade": true, "at": Vector3(.5, 0, -.4)}); await go(.5)

func _tag() -> void:
	stage("tag", Vector3(-4, 0, 1)); var f := foe("beetle", 2.6, .4, 4); foe("mite", -1.2, 1.4); foe("mite", -.6, -.6); await go(.25); await go(.2, {"dash_p": 1, "move": Vector3(1, 0, -.05)}); await go(.18, {"at": f}); await cut(f)
	for i in 400:
		if not is_instance_valid(f) or A.echo.rally >= 7 and f.ball.get("to", "") == "kit" and f.ball.t > .4: break
		if f.ball.get("to", "") == "kit" and f.ball.t > .62 and A.kit.cut_t < 0: await go(.017, {"blade_p": 1, "at": f})
		else: await go(.017, {"at": f})
	await go(1.3, {"swap_p": 1})

func _twin() -> void:
	stage("cross", Vector3(0, 0, 1)); for q: Array in [[-4, -2.6, "beetle"], [3.6, -2.2, "beetle"], [-3.4, 3.0, "mite"], [4.4, 2.0, "shell"], [0, -4, "mite"], [-6, 0, "mite"], [6.4, -.4, "mite"]]: foe(q[2], q[0], q[1])
	A.meter = T.v.twin_need; await go(.5, {"fire": true, "at": Vector3(4, 0, 2)}); await go(2.6, {"twin_p": 1})
