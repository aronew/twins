extends "res://foe.gd"
## Bell Monk. It stays behind the others and ties a thread to one of them. As long as the thread holds, shots and cuts do nothing to that one.
## Dash through the thread to cut it. A Crossfire, a slam or a super breaks it too, and so does getting to the monk.

const FAR := 12.0
var links: Array = []; var cool := 1.2; var cast := 0.0; var friend: Node3D; var was := Vector3.ZERO

func _max() -> int: return 1 if A.run_.hard() < 4 else 2
func _free(f: Node3D) -> bool: return f != self and not f.gone and not f.waiting() and f.guard <= 0 and not f.kind in ["bell", "pop"] and not f.warded() and f.pos.distance_to(pos) < FAR
func _friend() -> Node3D:
	var best: Node3D; var far := 99.0
	for f: Node3D in A.foes: if _free(f): var d: float = f.pos.distance_to(A.kit.pos) - f.full * .01; if d < far: far = d; best = f   # whoever is closest to you, the big ones first
	return best

func _tie(f: Node3D) -> void:
	var n := MeshInstance3D.new(); n.mesh = A.fx._quad; var m := ShaderMaterial.new(); m.shader = Fx.SH; m.set_shader_parameter("mode", 13); m.set_shader_parameter("tint", AMBER); m.render_priority = 2; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.top_level = true; add_child(n)
	f.ward = self; f.ping = .2; links.append([f, n]); A.sfx.at(pos, "bell", .9); A.fx.ring(f.pos, f.r * 2.4, AMBER, .4); A.fx.ring(pos, 1.6, AMBER, .4)

func _untie(i: int) -> void: var q: Array = links[i]; q[1].queue_free(); links.remove_at(i); cool = 3.2; if is_instance_valid(q[0]) and q[0].ward == self: q[0].ward = null
## Cut, or broken by something heavy.
func snap(f: Node3D) -> void:
	for i in range(links.size() - 1, -1, -1):
		if links[i][0] != f: continue
		_untie(i); var a := center(); var b: Vector3 = f.center(); A.sfx.at(pos, "snap", .9, 1.2); A.fx.line(a, b, .5, Fx.WHITE, .16); A.fx.star(b, 1.4, AMBER, .12); for k in 7: A.fx.burst(a.lerp(b, k / 6.0), 3, AMBER, 8, Vector3.ZERO, .06)
		f.stun(.35); daze(1.2); A.score(2); A.freeze(.03)

func die(dir: Vector3, how: String, who := "kit") -> void: _all_off(); super(dir, how, who)
func _all_off() -> void: for i in range(links.size() - 1, -1, -1): _untie(i)

func step(dt: float) -> void:
	super(dt); if gone: _all_off(); return
	cool -= dt; var k := Vector2(A.kit.pos.x, A.kit.pos.z); var w := Vector2(was.x, was.z); var fast: bool = A.kit.state in [A.kit.DASH, A.kit.LEAP, A.kit.SPIKE]
	for i in range(links.size() - 1, -1, -1):
		if i >= links.size(): continue
		var f: Variant = links[i][0]
		if not is_instance_valid(f) or f.gone or f.waiting() or f.pos.distance_to(pos) > FAR + 4: _untie(i); continue
		if fast and Geometry2D.segment_intersects_segment(w, k, Vector2(pos.x, pos.z), Vector2(f.pos.x, f.pos.z)) != null: A.did("thread_cut", A.kit.pos); snap(f)
	was = A.kit.pos

func _think(dt: float) -> void:
	var d: Vector3 = A.fam.prey(self) - pos; d.y = 0; var far := d.length(); var to := d.normalized() if far > .01 else facing; wait -= dt; _shown = Vector3.ZERO
	match state:
		MOVE:
			_turn(to, dt, 6); var goal := pos - to * (7.5 - far)
			if links.size(): goal = links[0][0].pos - to * 3.6
			elif is_instance_valid(friend) and not friend.gone: goal = friend.pos - to * 4.0
			var go := goal - pos; go.y = 0; go = go.limit_length(1) + (-to if far < 4.5 else Vector3.ZERO); if not A.on_screen(pos): go = to   # never out of sight
			_go(go.limit_length(1) + to.cross(Vector3.UP) * orbit * .25, dt)
			if cast > 0:
				cast -= dt
				if cast <= 0 and is_instance_valid(friend) and _free(friend): _tie(friend)
				return
			if cool <= 0 and links.size() < _max():
				friend = _friend(); cool = .5
				if friend: cast = .55; A.fx.star(center() + Vector3(0, .9, 0), .9, AMBER, .3); return
			if wait <= 0 and far < 12 and A.may_attack(self): _begin(.95)
		WARN:
			_turn(to, dt, 4); aim = facing
			if st >= wait_for:
				state = STRIKE; st = 0; turn += 1; A.sfx.at(pos, "bell", 1.0, .75); A.fx.ring(pos, 2.4, Fx.PINK, .3); var n := 10 if A.run_.hard() < 3 else 14; for i in n: _spit(aim.rotated(Vector3.UP, TAU * (i + .5 * (turn % 2)) / n), false, .72)
		STRIKE: if st > .4: _rest(randf_range(3.2, 4.4))
		REST: if st > .3: state = MOVE; st = 0

func show_body(dt: float) -> void:
	var k := clampf(st / maxf(wait_for, .01), 0, 1) if state == WARN else .5 if cast > 0 else 0.0; rig.haste = lerpf(rig.haste, 0.0 if dazed > 0 else 1.0 + 14.0 * k, 1.0 - exp(-dt * 8.0)); super(dt)   # its halo spins up before the bells ring
	if gone: return
	for q: Array in links:
		if not is_instance_valid(q[0]): continue
		var a := center() + Vector3(0, .35, 0); var b: Vector3 = q[0].center(); var x := b - a; var l := x.length(); x /= maxf(l, .01); var y: Vector3 = x.cross(A.cam.global_basis.z).normalized(); q[1].global_transform = Transform3D(Basis(x * l * .5, y * .13, x.cross(y)), (a + b) * .5); q[1].material_override.set_shader_parameter("power", l)
