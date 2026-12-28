extends "res://foe.gd"
## Prism Eye. It hangs back, opens, and holds a beam that turns after you. Run ahead of it or dash through. It cuts whoever is in the way, so lead it across its friends. A rock stops it.

const LONG := 21.0; const RATE := .80; const HOLD := 2.4; const SIDE := .66
var ray: MeshInstance3D; var done := {}; var hiss := 0.0; var way := 1.0; var end := Vector3.ZERO

func setup(arena, kind_: String, at: Vector3, guard_ := 0.0) -> void:
	super(arena, kind_, at, guard_); ray = MeshInstance3D.new(); ray.mesh = A.fx._quad; var m := ShaderMaterial.new(); m.shader = Fx.SH; m.set_shader_parameter("mode", 16); m.set_shader_parameter("tint", Fx.PINK); m.set_shader_parameter("seed", randf() * 50); m.set_shader_parameter("grain", A.fx.grain); m.render_priority = 2; ray.material_override = m
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ray.top_level = true; ray.visible = false; add_child(ray)
func _calm() -> void: super(); if ray: ray.visible = false
func beam() -> bool: return state == STRIKE and not gone

## Where the light ends: at the first rock, or far away.
func _far(d: Vector3) -> Vector3:
	var l := LONG
	for b: Array in A.blocks:
		if b.size() != 2: continue
		var to: Vector3 = b[0] - pos; to.y = 0; var along := to.dot(d); if along < .5: continue
		var off := (to - d * along).length(); if off < b[1]: l = minf(l, along - sqrt(b[1] * b[1] - off * off))
	return pos + d * l

func _think(dt: float) -> void:
	var prey: Vector3 = A.fam.prey(self); var d := prey - pos; d.y = 0; var far := d.length(); var to := d.normalized() if far > .01 else facing; wait -= dt; _shown = Vector3.ZERO
	match state:
		MOVE:
			_turn(to, dt, 4); var go := to * clampf((far - 8.5) * .4, -1, 1) + to.cross(Vector3.UP) * orbit * .5; if not A.on_screen(pos): go = to
			_go(go.limit_length(1), dt)
			if wait <= 0 and far < 13 and A.may_attack(self): way = 1.0 if randf() < .5 else -1.0; done = {}; _begin(1.0); A.sfx.at(pos, "charge", .5, 1.5)
		WARN:
			if st < wait_for * .6: _turn(to.rotated(Vector3.UP, SIDE * way), dt, 7)   # it starts beside you, never on you
			aim = facing; end = _far(facing)
			if st >= wait_for: state = STRIKE; st = 0; A.sfx.at(pos, "laser", .5, 1.6); A.kick(-facing * .12)
		STRIKE:
			_turn(to, dt, RATE * clampf(st * 3.0, 0, 1)); aim = facing; end = _far(facing); hiss -= dt; if hiss <= 0: hiss = .13; A.sfx.at(pos, "beam", .7, .8, .03); A.fx.burst(end + Vector3(0, .3, 0), 5, Fx.PINK, 9, -facing, .06)
			if A.kit.can_be_hit() and A.kit.pos.y < 1.2 and A.off_line(A.kit.pos, pos + facing * r, end) < .38: A.kit.hurt(A.kit.pos - facing)
			for f: Node3D in A.foes.duplicate():
				if f == self or f.gone or f.waiting() or f.up() or done.has(f.get_instance_id()) or A.off_line(f.pos, pos + facing * r, end) > f.r + .20: continue
				done[f.get_instance_id()] = true; f.hurt(110, "bowl", pos, "bowl"); A.fx.star(f.center(), 1.5, Fx.GOLD, .12); A.fx.burst(f.center(), 10, Fx.GOLD, 13, facing); A.sfx.at(pos, "cut", .8, 1.2); A.did("beamed", f.pos); A.score(1); if f.gone: continue
				f.push(facing * 6); f.stun(.3)
			if state == STRIKE and st > HOLD: _rest(randf_range(2.4, 3.4)); ray.visible = false
		REST: _turn(to, dt, 3); if st > .4: state = MOVE; st = 0

func show_body(dt: float) -> void:
	super(dt); if gone: return
	var on := state == WARN and st > .12 or state == STRIKE; ray.visible = on; var k := clampf(st / maxf(wait_for, .01), 0, 1) if state == WARN else 1.0 if state == STRIKE else 0.0; rig.haste = 1.0 + 6.0 * k; rig.open_ = k
	if not on: return
	var a: Vector3 = rig.head.global_transform * Vector3(0, 0, -.12); var b := end + Vector3(0, .35, 0); var x := b - a; var l := x.length(); x /= maxf(l, .01); var y: Vector3 = x.cross(A.cam.global_basis.z).normalized(); var w := .36 if state == WARN else .44 * clampf(st * 12, .3, 1) * clampf((HOLD - st) * 8, .2, 1)
	ray.global_transform = Transform3D(Basis(x * l * .5, y * w, x.cross(y)), (a + b) * .5); ray.material_override.set_shader_parameter("power", 1.0 if state == STRIKE else .16 + .10 * k); ray.material_override.set_shader_parameter("ring", Vector4(l, 0, 0, 0))
