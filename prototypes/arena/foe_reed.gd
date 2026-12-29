extends "res://foe.gd"
## Reed Sniper. It keeps its distance and draws a thin line at you. The line follows you, then stops: that is when to step aside. One fast bolt comes down it. A blade sends the bolt straight back.

var beam: MeshInstance3D; var back := 0.0; var hopped := 0.0; var line_to := Vector3.FORWARD
const FOLLOW := .62      # how much of the warning it still follows you

func _think(dt: float) -> void:
	var d: Vector3 = A.fam.prey(self) - pos; d.y = 0; var far := d.length(); var to := d.normalized() if far > .01 else facing; wait -= dt; hopped -= dt; _shown = Vector3.ZERO
	if back > 0:   # a long hop away from you
		back -= dt; hop = 1.1 * sin(clampf(back / .32, 0, 1) * PI); pos = A.push_out(A.keep_on(pos, pos - line_to * 13.0 * dt, .5, false), r); if back <= 0: hop = 0; rig.squash(.7); A.fx.puff(pos, 4)
		return
	match state:
		MOVE:
			_turn(to, dt, 8); _go(to * (clampf((far - 9.0) * .4, -1, 1) if A.on_screen(pos) else 1.0) + to.cross(Vector3.UP) * orbit * .4, dt)
			if far < 3.8 and hopped <= 0: hopped = 4.0; back = .32; line_to = to; A.sfx.at(pos, "leap", .4, 1.5); A.fx.puff(pos, 4); return
			if wait <= 0 and far < 17 and A.may_attack(self): _begin(1.20)
		WARN:
			if st < wait_for * FOLLOW: var a: Vector3 = ahead(.35) - pos; _turn(a, dt, 14)   # a little ahead of you, if you run
			aim = facing
			if st >= wait_for: state = STRIKE; st = 0; _spit(aim, true, 3.0); A.sfx.at(pos, "bolt", .9); A.fx.line(pos + aim * .8 + Vector3(0, .75, 0), pos + aim * 5.0 + Vector3(0, .75, 0), .6, Fx.PINK, .16, 7, 1.4); rig.jolt(-aim, 9)
		STRIKE:
			if st > .22:
				if A.run_.hard() >= 3 and again < 1: again += 1; _begin(.62)   # later on, a second one
				else: again = 0; _rest(randf_range(2.0, 2.9))
		REST:
			_turn(to, dt, 3)
			if st > .35: state = MOVE; st = 0

## How far the bolt will get: to the first block in the way.
func _sight(d: Vector3) -> float:
	var out := 19.0
	for w: Array in A.blocks:
		var o := Vector3(w[0].x - pos.x, 0, w[0].z - pos.z); var along := o.dot(d); if along < 0 or along > out: continue
		var off := (o - d * along).length(); if off < w[1]: out = minf(out, along - sqrt(w[1] * w[1] - off * off))
	return out

func show_body(dt: float) -> void:
	var on: bool = state == WARN and not gone and stunned <= 0 and dazed <= 0; rig.sink = .42 * minf(1, st * 5) if on and again == 0 else rig.sink if on or state == STRIKE else move_toward(rig.sink, 0, dt * 2.4)   # it crouches to aim, on feet that stay where they are, and stays down until the shot is out
	super(dt)
	if on and not beam:
		beam = MeshInstance3D.new(); beam.mesh = A.fx._quad; var m := ShaderMaterial.new(); m.shader = Fx.SH; m.set_shader_parameter("mode", 11); m.set_shader_parameter("tint", Fx.PINK); m.render_priority = 2; beam.material_override = m; beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; beam.top_level = true; add_child(beam)
	if not beam: return
	beam.visible = on
	if not on: return
	var l := _sight(facing); var a: Vector3 = rig.head.global_transform * Vector3(0, -.045, -1.08); var b: Vector3 = pos + facing * l + Vector3(0, .66, 0); var x: Vector3 = b - a; l = maxf(x.length(), .1); x /= l; var y: Vector3 = x.cross(A.cam.global_basis.z).normalized()   # from the mouth of its pipe
	beam.global_transform = Transform3D(Basis(x * l * .5, y * .16, x.cross(y)), (a + b) * .5); beam.material_override.set_shader_parameter("t", clampf(st / wait_for, 0, 1)); beam.material_override.set_shader_parameter("power", l)
