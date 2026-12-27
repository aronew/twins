extends Node3D
## Foxfire: the ball Kit holds up, the throw, the blast, and what goes on burning.

const T := preload("res://tune.gd"); const Fx := preload("res://fx.gd"); const SH := preload("res://fire.gdshader")
const FLIGHT := .11
var A
var held: MeshInstance3D; var held_mat: ShaderMaterial; var lamp: OmniLight3D; var charge := 0.0
var balls: Array = []     # [node, material, from, to, age, size, who]
var patches: Array = []   # [middle, reach, time left, who]

func setup(arena) -> void:
	A = arena; held = _node(0); held_mat = held.material_override; held.visible = false; add_child(held)
	lamp = OmniLight3D.new(); lamp.light_color = Color(1.0, .50, .16); lamp.omni_range = 11; lamp.omni_attenuation = 1.2; lamp.visible = false; add_child(lamp)

func _node(mode: int, hue := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = A.fx._quad; var m := ShaderMaterial.new(); m.shader = SH; m.render_priority = 2
	for k: Array in [["mode", mode], ["seed", randf()], ["grain", A.fx.grain], ["hue", hue]]: m.set_shader_parameter(k[0], k[1])
	n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return n

## A piece of fire that lives for a while. Effects keeps its time and clears it away.
func put(mode: int, xf: Transform3D, life: float, hue := 0.0, flat := false) -> Array:
	var n := _node(mode, hue); if flat: n.mesh = A.fx._flat
	A.fx.add_child(n); n.global_transform = xf; var a := [n, n.material_override, 0.0, life]; A.fx.live.append(a); return a

func _facing(size: float) -> Basis: return A.cam.global_basis.scaled(Vector3.ONE * size)

func hurl(from: Vector3, to: Vector3, size: float, who: String) -> void:
	var n := _node(0, 1.0 if who == "echo" else 0.0); add_child(n); balls.append([n, n.material_override, from, to, 0.0, size, who]); n.visible = false
	if who == "kit": held.visible = false

func step(dt: float) -> void:
	for i in range(balls.size() - 1, -1, -1):
		var b: Array = balls[i]; b[4] += dt; var k: float = b[4] / FLIGHT; var p: Vector3 = (b[2] as Vector3).lerp(b[3], minf(k, 1) * minf(k, 1) * .4 + minf(k, 1) * .6); var v: Vector3 = (b[3] - b[2]).normalized()
		A.fx.burst(p, 2, Fx.GOLD if b[6] == "kit" else A.echo.HUE, 5, -v, .10, 2)
		if k >= 1: b[0].queue_free(); balls.remove_at(i); blast(b[3], b[5], b[6])
	for i in range(patches.size() - 1, -1, -1):
		var q: Array = patches[i]; q[2] -= dt
		if q[2] <= 0: patches.remove_at(i); continue
		if randf() < dt * 26: var a := randf() * TAU; var l: float = sqrt(randf()) * q[1]; A.fx.bits.append([q[0] + Vector3(cos(a) * l, .2, sin(a) * l), Vector3(randf() - .5, randf_range(3, 6), randf() - .5), Fx.GOLD if q[3] == "kit" else A.echo.HUE, 0.0, randf_range(.4, .8), .045, 1.5, randf()])
		for f: Node3D in A.near(q[0], q[1]): if not f.up(): f.ignite(.5, q[3])

## Everything near is thrown, and catches fire. Shields split.
func blast(at: Vector3, size: float, who: String) -> void:
	var r: float = T.v.blaze_size * size; var hue := 1.0 if who == "echo" else 0.0; var c: Color = Fx.GOLD if who == "kit" else A.echo.HUE; var z: Vector3 = A.cam.global_basis.z; var up: Vector3 = A.cam.global_basis.y; at.y = 0; A.cut_plane = Vector3.ZERO
	put(1, Transform3D(_facing(r * 1.25), at + up * r * .42 + z * 3.0), .62, hue)
	for i in 5: var a := TAU * (i + randf() * .6) / 5; var o := Vector3(cos(a), 0, sin(a)) * r * randf_range(.45, .75); put(1, Transform3D(_facing(r * randf_range(.45, .65)), at + o + up * r * .22 + z * (2.0 + randf())), randf_range(.42, .70), hue)
	put(4, Transform3D(Basis().scaled(Vector3(r * 1.55, 1, r * 1.55)), at + Vector3(0, .09, 0)), .42, hue, true); A.fx.ring(at, r * 1.8, Fx.WHITE, .34); A.fx.cracks(at, r * 1.05, c, 2.4)
	var s := put(2, Transform3D(Basis().scaled(Vector3(r * 1.0, 1, r * 1.0)), at + Vector3(0, .05, 0)), T.v.blaze_last + .9, hue, true)
	for q: Array in A.outline: if ((Vector2(at.x, at.z) - (q[0] as Vector2)) / Vector2(q[1], q[2])).length() < 1.05: s[1].set_shader_parameter("isle", Vector4(q[0].x, q[0].y, q[1], q[2])); s[1].set_shader_parameter("turn", q[3] * .3)
	for i in int(13 * size * (.5 if A.simple else 1.0)):
		var a := randf() * TAU; var l := sqrt(randf_range(.05, 1.0)) * r * .78; var p := at + Vector3(cos(a) * l, 0, sin(a) * l); var h := randf_range(.55, 1.15) * (1.25 - l / r * .5)
		if A.ground(p) >= 0: put(3, Transform3D(A.cam.global_basis.scaled(Vector3(h * .62, h, h)), p + up * h * .92 + z * .1), T.v.blaze_last * randf_range(.55, 1.05), hue)
	A.fx.star(at + Vector3(0, 1, 0), r * .9, Fx.WHITE, .14); A.fx.burst(at + Vector3(0, .4, 0), int(54 * size), c, r * 6.5, Vector3.ZERO, .10, 9); A.fx.burst(at + Vector3(0, .4, 0), int(26 * size), Fx.EMBER if who == "kit" else c, r * 3.5, Vector3.ZERO, .13, 14); A.fx.chips(at, int(26 * size), Color(.26, .26, .38), r * 2.4, Vector3.ZERO, .26); A.fx.puff(at, int(16 * size), Color(.20, .15, .24), r * 2.4)
	A.fx.light(at + Vector3(0, 1.5, 0), Color(1.0, .55, .20) if who == "kit" else c, 11 * size, .5, r * 4.0)
	A.sfx.play("blaze" if who == "kit" else "meteor", 1.25 if who == "kit" else .8); if who == "kit": A.impact(at + Vector3(0, 1, 0), Color(1.0, .30, .03))
	A.freeze(.10 if who == "kit" else .05, true); A.kick(Vector3(0, 0, .6 * size)); A.punch = maxf(A.punch, 2.3 * size); A.roll = .03 * size; A.rumble(1, .4); A.shots.clear_near(at, r * 1.5)
	patches.append([at, r * .80, T.v.blaze_last, who])
	for f: Node3D in A.near(at, r):
		if f.ball.size(): continue
		var d: Vector3 = f.pos - at; d.y = 0; var l := d.length(); d = d / l if l > .1 else Vector3.RIGHT
		if f.armour: f.crack()
		f.hurt(T.v.blaze_dmg * size * lerpf(1.0, .6, clampf(l / r, 0, 1)), "fire", f.pos - d, who)
		if not f.gone: f.ignite(T.v.blaze_last + .6, who); f.push(d * 8); f.stun(.4); f.popped = true; f.launch(7.0 if f.kind == "mite" else 5.6)

## A smaller explosion: charged shots, and enemies that burst.
func boom(p: Vector3, size: float, hue := 0.0, loud := 1.0) -> void:
	var z: Vector3 = A.cam.global_basis.z; var up: Vector3 = A.cam.global_basis.y; var c: Color = [Fx.EMBER, A.echo.HUE, Fx.CYAN][int(hue)]
	put(1, Transform3D(_facing(size), p + up * size * .12 - z * .2), .30 + size * .07, hue)
	if size > 1.2: for i in 2: var a := randf() * TAU; put(1, Transform3D(_facing(size * randf_range(.45, .6)), p + Vector3(cos(a), .1, sin(a)) * size * .55), .26 + size * .06, hue)
	A.fx.star(p, size * .8, Fx.WHITE, .08); A.fx.burst(p, int(8 + size * 7), Fx.GOLD if hue == 0 else c, 9 + size * 5, Vector3.ZERO, .07, 7); A.fx.light(p, c, 2.5 + size * 2, .18, 5 + size * 3); A.kick(Vector3(randf() - .5, 0, .8) * .10 * size); A.sfx.play("boom", .55 * loud + size * .15, 1.35 - size * .18, .08, .05)
	if size > 1.2: A.fx.ring(Vector3(p.x, 0, p.z), size * 1.7, c, .28); A.fx.puff(p, 5, Color(.22, .17, .26), size * 2.2)

func muzzle(m: Vector3, d: Vector3, size: float, hue: float) -> void:
	var z: Vector3 = A.cam.global_basis.z; var y := d.cross(z).normalized(); put(5, Transform3D(Basis(d * size * .5, y * size * .46, z), m + d * size * .44 + z * .4), .085, hue)

## Follows the hands after the body has moved, so the ball never slips off them.
func show_all() -> void:
	var kit = A.kit; var on: bool = kit.state == kit.BLAZE and not kit.thrown; held.visible = on and kit.st > .05; var z: Vector3 = A.cam.global_basis.z
	if on:
		charge = clampf((kit.st - .05) / (kit.HURL - .05), 0, 1); var s := lerpf(.25, 2.35, 1.0 - pow(1.0 - charge, 2.2)) * (1.0 + .05 * sin(kit.st * 55)); held.global_transform = Transform3D(_facing(s), kit.palms() + Vector3(0, s * .40, 0) + z * .3); held_mat.set_shader_parameter("tail", 0.0); lamp.position = held.position + Vector3(0, -.4, 1.0)
	for b: Array in balls:
		var k := clampf(b[4] / FLIGHT, 0, 1); var p: Vector3 = (b[2] as Vector3).lerp(b[3], k * k * .4 + k * .6); var v: Vector3 = b[2] - b[3]; var y := (v - z * v.dot(z)).normalized(); var s: float = 2.35 * b[5]
		b[0].visible = true; b[0].global_transform = Transform3D(Basis(y.cross(z) * s, y * s * 1.45, z * s), p + z * 1.0); b[1].set_shader_parameter("tail", 1.0); lamp.position = p + Vector3(0, .5, 1)
	lamp.visible = on or balls.size() > 0; lamp.light_energy = 7.0 * (charge if on else 1.0)

func clear() -> void:
	for b: Array in balls: b[0].queue_free()
	balls.clear(); patches.clear(); held.visible = false; lamp.visible = false
