extends Node3D
## Every bullet in the air. Yours: [pos, vel, life, kind, damage, who, from, charged, bounced]. Theirs: [pos, vel, life, kind, health, passed close, who fired, a bolt, how big it is drawn].

const T := preload("res://tune.gd"); const Fx := preload("res://fx.gd")
var A
var mine: Array = []; var theirs: Array = []
var _mm := MultiMeshInstance3D.new(); var _sh := MultiMeshInstance3D.new()

func _ready() -> void:
	for q: Array in [[_mm, 700], [_sh, 900]]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = q[0] == _mm; mm.instance_count = 0
		if q[0] == _mm: var m := QuadMesh.new(); m.size = Vector2(2, 2); mm.mesh = m
		else: var m := PlaneMesh.new(); m.size = Vector2(2, 2); mm.mesh = m
		mm.instance_count = q[1]; mm.visible_instance_count = 0
		var mat := ShaderMaterial.new(); mat.shader = preload("res://shot.gdshader") if q[0] == _mm else preload("res://fx.gdshader")
		if q[0] == _sh: mat.set_shader_parameter("mode", 6); mat.set_shader_parameter("tint", Color(.01, .02, .07, .55))
		var n: MultiMeshInstance3D = q[0]; n.multimesh = mm; mat.render_priority = 2 if q[0] == _mm else 0; n.material_override = mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-900, -60, -900), Vector3(1800, 160, 1800)); add_child(n)

func fire(p: Vector3, v: Vector3, dmg: float, who: String, from: Vector3, hot: bool) -> void:
	mine.append([p, v, .62, 3 if hot else 2, dmg, who, from, hot, false, false])   # the last two: sent on by Echo, and jumped to a second enemy

func foe_fire(p: Vector3, d: Vector3, diamond: bool, fast := 1.0, who: Node3D = null) -> void:
	if theirs.size() < 600: theirs.append([Vector3(p.x, .6, p.z), d * T.v.bullet * (1.2 if diamond else 1.0) * fast, 7.0, 1 if diamond else 0, 2, false, who, fast > 1.5])

## From high up: it comes down as it flies, and only hits you once it is low.
func rain(p: Vector3, d: Vector3, fast := 1.0, who: Node3D = null) -> void:
	if theirs.size() < 600: theirs.append([p, d * T.v.bullet * fast, 7.0, 0, 2, false, who, false, 1.22])

func step(dt: float, foe_dt: float) -> void:
	var kit = A.kit; var echo = A.echo
	var i := mine.size() - 1
	while i >= 0:
		var b: Array = mine[i]; b[0] += b[1] * dt; b[2] -= dt; var dead: bool = b[2] <= 0
		if not dead:
			for w: Array in A.blocks:
				if w.size() == 2 and Vector2(b[0].x - w[0].x, b[0].z - w[0].z).length() < w[1] + .05: dead = true; A.fx.burst(b[0], 4, Fx.CYAN, 9, -b[1].normalized(), .05); break
		if not dead and echo.on and A.style == "bounce" and b[5] == "kit" and not b[8] and Vector2(b[0].x - echo.pos.x, b[0].z - echo.pos.z).length() < 1.0:
			var f: Node3D = A.closest(echo.pos, 16.0)
			if f:
				var d: Vector3 = f.pos - echo.pos; d.y = 0; b[0] = echo.pos + Vector3(0, .8, 0) + d.normalized() * .5; b[1] = d.normalized() * b[1].length() * 1.15; b[2] = .7; b[4] *= T.v.bounce_dmg; b[8] = true; b[3] = 3; b[5] = "echo"; b[6] = echo.pos; echo.ping(d.normalized())
		if not dead:
			for f: Node3D in A.foes:
				if f.gone or f.waiting() or f.ball.size() and f.ball.to == "kit" and false: continue
				var dx: float = b[0].x - f.pos.x; var dz: float = b[0].z - f.pos.z; var rr: float = f.r + .18
				if dx * dx + dz * dz < rr * rr:
					dead = true; var d: Vector3 = b[1].normalized(); d.y = 0
					var how := "loaded" if b[7] else "shot"
					if f.hurt(b[4], how, b[6], b[5]):
						A.fx.burst(b[0], 9 if b[7] else 4, Fx.GOLD if b[7] else Fx.CYAN, 15 if b[7] else 11, d, .06 if b[7] else .045); A.fx.bleed(b[0], 0.0 if f.dry else 1.6 if not b[7] else 5.0, d, 7.5, .055); if b[7]: A.power.boom(b[0], .85, 3.0, .5)
						else: A.fx.star(b[0], .8, Fx.CYAN if b[5] == "kit" else A.echo.HUE, .07)
						A.sfx.play("tick", .55, 1.0, .12, .03)
						if b[7]: f.fling(d * T.v.load_push); A.sfx.play("kick", .5, 1.3)
						else: f.push(d * (.9 if A.guns.has("clap") else .45))
						f.lift()
						if b[8]: A.score(1); A.did("style", f.pos)
						A.deck.shot_hit(b, f)
					break
				# bend up toward an enemy in the air, so juggling looks right
				elif f.pos.y > .4 and dx * dx + dz * dz < 9: b[0].y = lerpf(b[0].y, f.pos.y + f.r * .8, minf(1, dt * 24))
		if not dead:
			for e: Array in theirs:
				if e[3] == 1 and b[0].distance_squared_to(Vector3(e[0].x, b[0].y, e[0].z)) < .30: dead = true; e[4] -= 1; A.fx.burst(e[0], 3, Fx.WHITE, 4); A.sfx.play("clang", .3, 1.4); break
		if dead: mine[i] = mine[-1]; mine.pop_back()
		i -= 1
	i = theirs.size() - 1
	while i >= 0:
		var e: Array = theirs[i]; e[0] += e[1] * foe_dt; e[2] -= foe_dt; var dead: bool = e[2] <= 0 or e[4] <= 0
		if e[4] <= 0: A.fx.burst(e[0], 6, Fx.WHITE, 5)
		if e[0].y > .6: e[0].y = maxf(.6, e[0].y - foe_dt * 9.5)
		for w: Array in A.blocks:
			if w.size() == 2 and e[0].y < 1.6 and Vector2(e[0].x - w[0].x, e[0].z - w[0].z).length() < w[1] + .08: dead = true; A.fx.burst(e[0], 3, Fx.PINK, 3)
		if e[3] == 4:
			for f: Node3D in A.foes:
				if not f.gone and not f.waiting() and Vector2(e[0].x - f.pos.x, e[0].z - f.pos.z).length() < f.r + .3: dead = true; f.hurt(70 if not e[7] else 160, "slam", e[0] - e[1], "kit"); f.push(e[1].normalized() * 8); A.fx.star(e[0], 1.4, Fx.WHITE); A.fx.burst(e[0], 14, Fx.CYAN, 17, e[1].normalized()); A.sfx.play("cut", .8, 1.3); break
		elif not dead:
			var d := Vector2(e[0].x - kit.pos.x, e[0].z - kit.pos.z).length()
			if echo.on and A.style == "bounce" and e[3] == 1 and Vector2(e[0].x - echo.pos.x, e[0].z - echo.pos.z).length() < 1.0: _send_back(e, echo.pos); echo.ping(e[1].normalized())
			elif d < .50 and e[0].y < 1.5:
				if kit.can_be_hit(): dead = true; kit.hurt(e[0])
				elif kit.state == kit.DASH and not kit.slip_done: kit.slip_done = true; A.slipstream(e[0])
			elif d < 1.0 and not e[5] and kit.state != kit.DASH: e[5] = true; A.sfx.play("near", .5)
		if i >= theirs.size(): break   # the last guard fell to this one, and every bullet went with it
		if dead: theirs[i] = theirs[-1]; theirs.pop_back()
		i -= 1

func _send_back(e: Array, from: Vector3) -> void:
	var f: Node3D = A.closest(from, 20.0); if e[7] and is_instance_valid(e[6]) and not e[6].gone: f = e[6]   # a bolt goes back to the one who fired it
	var d: Vector3 = f.pos - e[0] if f else -e[1]; d.y = 0; e[1] = d.normalized() * (20.0 if not e[7] else 34.0); e[3] = 4; e[2] = 1.4

## A blade meets a diamond: back it goes. Round ones ignore the blade.
func cut_back(p: Vector3, dir: Vector3, reach: float) -> bool:
	var any := false
	for e: Array in theirs:
		if e[3] != 1: continue
		var d: Vector3 = e[0] - p; d.y = 0
		if d.length() < reach and (d.length() < .9 or dir.dot(d.normalized()) > .2): _send_back(e, p); any = true; A.fx.star(e[0], 1.5, Fx.WHITE, .12); A.fx.burst(e[0], 12, Fx.CYAN, 18, e[1].normalized()); A.fx.light(e[0], Fx.CYAN, 3, .1); A.sfx.play("clang", 1.0, 1.25); A.kick(dir * .15)
	return any

func cut_line(a: Vector3, b: Vector3) -> void:
	for e: Array in theirs:
		if e[3] == 1 and A.off_line(e[0], a, b) < 1.1: _send_back(e, a); A.sfx.play("clang", .8, 1.25); A.did("return", e[0])

func clear_near(p: Vector3, r: float) -> void:
	for e: Array in theirs:   # only marked here: this can be called while the list is being walked
		if e[3] != 4 and e[2] > 0 and e[0].distance_to(p) < r: A.fx.burst(e[0], 2, Fx.WHITE, 3); e[2] = -1.0

func show_all() -> void:
	var cam: Camera3D = A.cam; var b := cam.global_basis; var n := 0; var mm := _mm.multimesh; var sm := _sh.multimesh; var s := 0
	for e: Array in theirs:
		var r: float = (.56 if e[3] == 0 else .70 if not e[7] else .84) * (1.0 if e.size() < 9 else float(e[8]))
		if e[7]: for j in 5: mm.set_instance_transform(n, Transform3D(b.scaled_local(Vector3.ONE * r * (.80 - j * .13)), e[0] - e[1] * (.012 + .011 * j))); mm.set_instance_custom_data(n, Color(e[3], 0, 0, 0)); n += 1   # a bolt has a tail
		mm.set_instance_transform(n, Transform3D(b.scaled_local(Vector3.ONE * r), e[0])); mm.set_instance_custom_data(n, Color(e[3], 0, 0, 0)); n += 1
		if A.ground(e[0]) >= 0: sm.set_instance_transform(s, Transform3D(Basis().scaled(Vector3(.24, 1, .24)), Vector3(e[0].x, .03, e[0].z))); s += 1
	for m: Array in mine:
		var x: Vector3 = m[1].normalized(); var y := x.cross(b.z).normalized(); var l := 1.45 if m[7] else 1.05; var w := .42 if m[7] else .25
		mm.set_instance_transform(n, Transform3D(Basis(x * l, y * w, b.z), m[0] - x * l * .4)); mm.set_instance_custom_data(n, Color(m[3], 1.0 if m[5] == "echo" else 0.0, 0, 0)); n += 1
		if n > 690: break
	mm.visible_instance_count = n
	for f: Node3D in A.foes:
		if not f.gone and not f.waiting() and A.ground(f.pos) >= 0: sm.set_instance_transform(s, Transform3D(Basis().scaled(Vector3.ONE * f.r * 1.25), Vector3(f.pos.x, .035, f.pos.z))); s += 1
	if A.ground(A.kit.pos) >= 0: sm.set_instance_transform(s, Transform3D(Basis().scaled(Vector3.ONE * .55), Vector3(A.kit.pos.x, .04, A.kit.pos.z))); s += 1
	sm.visible_instance_count = s

func clear() -> void: mine.clear(); theirs.clear()
