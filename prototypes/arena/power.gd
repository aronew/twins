extends Node3D
## The super: the ball Kit holds up, the throw, the blast, and what it leaves on the floor. It has three looks to choose from.
## Also every other burst of energy: muzzle flashes, and what is left when an enemy goes.

const T := preload("res://tune.gd"); const Fx := preload("res://fx.gd"); const Rig := preload("res://rig.gd"); const SH := preload("res://power.gdshader")
const NAMES := ["Twinstar", "Cyclone", "Crystalfall"]; const WIND := Color(.36, .92, .88); const ICE := Color(.55, .92, 1.0)
const FLIGHT := .11
enum {STAR, WIND_, ICE_}
var A
var held: MeshInstance3D; var held_mat: ShaderMaterial; var gem: Node3D; var lamp: OmniLight3D; var charge := 0.0
var balls: Array = []     # [node, material, from, to, age, size, who, crystal or null]
var patches: Array = []   # [middle, reach, time left, who, look]
var follow: Array = []    # [time to wait, where, look]: the other supers you hold
var spikes: Array = []    # [node, age, delay, life, full size]
var _ice: Array = []      # crystal meshes, made once
var _solid: ShaderMaterial; var _dark: ShaderMaterial

func setup(arena) -> void:
	A = arena; var kit := Rig.new(); _solid = kit.mat(Color(.42, .88, 1.0), 0.0).duplicate(); _dark = kit.mat(Color(.30, .50, .95), 0.0); kit.free()
	for q: Array in [[.34, 2.0, 5], [.26, 1.6, 6], [.42, 1.5, 5]]: _ice.append(Rig.lathe([[0, 0], [q[0] * .7, 0], [q[0], q[1] * .38], [0, q[1]]], q[2], true))
	held = _node(0); held_mat = held.material_override; held.visible = false; add_child(held); gem = _cluster(true); gem.visible = false; add_child(gem)
	lamp = OmniLight3D.new(); lamp.omni_range = 11; lamp.omni_attenuation = 1.2; lamp.visible = false; add_child(lamp)

## The super you hold. If you hold more, the others follow it.
func look() -> int: return A.deck.supers[0] if A.deck.supers.size() else 0
func title() -> String: return NAMES[look()] + ("" if A.deck.supers.size() < 2 else " + " + NAMES[A.deck.supers[1]] if A.deck.supers.size() == 2 else " + 2")
## The colour of the sparks and light that go with it.
func tone(who := "kit", l := -1) -> Color: return A.echo.HUE if who == "echo" else [Fx.CYAN, WIND, ICE][look() if l < 0 else l]
func other(who := "kit", l := -1) -> Color: return Fx.VIOLET if who == "kit" and (look() if l < 0 else l) == STAR else Fx.WHITE

func _node(mode: int, hue := 0.0, l := -1) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = A.fx._quad; var m := ShaderMaterial.new(); m.shader = SH; m.render_priority = 2
	for k: Array in [["mode", mode], ["seed", randf()], ["hue", hue], ["look", look() if l < 0 else l]]: m.set_shader_parameter(k[0], k[1])
	n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return n

func _shard(i: int, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = _ice[i % 3]; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return n
## A bunch of crystals. For throwing it is one long point with smaller ones round it, otherwise it stands on the floor.
func _cluster(spear: bool) -> Node3D:
	var o := Node3D.new(); var big := _shard(0, _solid); big.scale = Vector3(1.5, 1.25, 1.5) if spear else Vector3.ONE; o.add_child(big)
	for i in 4: var s := _shard(i + 1, _solid if i % 2 else _dark); var a := TAU * i / 4 + .4; s.position = Vector3(cos(a), .15, sin(a)) * .16; s.rotation = Vector3(sin(a) * .55, a, -cos(a) * .55); s.scale = Vector3.ONE * (.55 + .12 * (i % 3)); o.add_child(s)
	return o

## A piece that lives for a while. Effects keeps its time and clears it away.
func put(mode: int, xf: Transform3D, life: float, hue := 0.0, flat := false, l := -1) -> Array:
	var n := _node(mode, hue, l); if flat: n.mesh = A.fx._flat
	A.fx.add_child(n); n.global_transform = xf; var a := [n, n.material_override, 0.0, life]; A.fx.live.append(a); return a

func _facing(size: float) -> Basis: return A.cam.global_basis.scaled(Vector3.ONE * size)

func hurl(from: Vector3, to: Vector3, size: float, who: String) -> void:
	var n := _node(0, 1.0 if who == "echo" else 0.0); add_child(n); var g: Node3D = null; if look() == ICE_: g = _cluster(true); g.visible = false; add_child(g)
	balls.append([n, n.material_override, from, to, 0.0, size, who, g]); n.visible = false
	if who == "kit": held.visible = false; gem.visible = false

func step(dt: float) -> void:
	for i in range(balls.size() - 1, -1, -1):
		var b: Array = balls[i]; b[4] += dt; var k: float = b[4] / FLIGHT; var p: Vector3 = (b[2] as Vector3).lerp(b[3], minf(k, 1) * minf(k, 1) * .4 + minf(k, 1) * .6); var v: Vector3 = (b[3] - b[2]).normalized()
		A.fx.burst(p, 2, tone(b[6]) if randf() < .6 else other(b[6]), 5, -v, .10, 2)
		if k >= 1:
			b[0].queue_free(); if b[7]: b[7].queue_free()
			balls.remove_at(i); blast(b[3], b[5], b[6], look()); if b[6] == "kit": for j in range(1, A.deck.supers.size()): follow.append([.42 * j, b[3], A.deck.supers[j]])
	for i in range(follow.size() - 1, -1, -1):
		var q: Array = follow[i]; q[0] -= dt
		if q[0] <= 0: follow.remove_at(i); blast(q[1], .9, "kit", q[2], .6)
	for i in range(patches.size() - 1, -1, -1):
		var q: Array = patches[i]; q[2] -= dt
		if q[2] <= 0:
			patches.remove_at(i); if q[4] == ICE_ and A.deck.n("shatter"): _shatter(q[0], q[1], q[3])
			continue
		if q[4] == WIND_ and A.deck.n("hunt"): _hunt(q, dt)
		if randf() < dt * 26: var a := randf() * TAU; var l: float = sqrt(randf()) * q[1]; A.fx.bits.append([q[0] + Vector3(cos(a) * l, .2, sin(a) * l), Vector3(-sin(a) * 6, randf_range(2, 5), cos(a) * 6) if q[4] == WIND_ else Vector3(randf() - .5, randf_range(3, 6), randf() - .5), tone(q[3], q[4]) if randf() < .6 else other(q[3], q[4]), 0.0, randf_range(.4, .8), .045, 1.5, randf()])
		for f: Node3D in A.near(q[0], q[1] * (1.35 if q[4] == WIND_ else 1.0)):
			if not f.up(): f.grip(.5, q[3], q[4])
			var d: Vector3 = q[0] - f.pos; d.y = 0
			if q[4] == WIND_ and f.kind != "shell": var l := d.length(); var to := d / maxf(l, .1); f.vel = f.vel.lerp(to * minf(maxf(l - .8, 0) * 5.0, 9.0) + to.cross(Vector3.UP) * minf(l * 2.5, 4.0), 1.0 - exp(-dt * 12)); f.stun(.06)   # drawn in and round, slower near the middle
			if q[4] == ICE_ and not f.up(): f.stun(.15)                                                       # held where it stands
	for i in range(spikes.size() - 1, -1, -1):
		var s: Array = spikes[i]; s[1] += dt; var t: float = s[1] - s[2]; s[0].visible = t > 0; var k := clampf(t / .09, 0, 1); s[0].scale = (s[4] as Vector3) * Vector3(k, k * (1.0 + .22 * sin(minf(t / .20, 1) * PI)), k).max(Vector3.ONE * .01)
		if t > s[3]: A.fx.chips(s[0].global_position + Vector3(0, .5, 0), 5, Color(.50, .90, 1.0), 5, Vector3.ZERO, .24); A.fx.burst(s[0].global_position + Vector3(0, .6, 0), 3, ICE, 6, Vector3.ZERO, .05); s[5].queue_free(); spikes.remove_at(i)

## Everything near is thrown, and goes on being hurt. Shields split.
func blast(at: Vector3, size: float, who: String, l: int, strong := 1.0) -> void:
	var r: float = T.v.nova_size * size; var hue := 1.0 if who == "echo" else 0.0; var c := tone(who, l); var c2 := other(who, l); var z: Vector3 = A.cam.global_basis.z; var up: Vector3 = A.cam.global_basis.y; at.y = 0; A.cut_plane = Vector3.ZERO
	var near := 7.0 * size; var shrink: float = 1.0 - near / maxf(near * 1.6, float(T.v.zoom) * A.nearer()); put(6, Transform3D(_facing(r * shrink * (1.30 if l != ICE_ else 1.05)), at + up * r * .34 * shrink + z * near), .62 if l != ICE_ else .40, hue, false, l)
	put(4, Transform3D(Basis().scaled(Vector3(r * 1.8, 1, r * 1.8)), at + Vector3(0, .09, 0)), .46, hue, true, l); A.fx.ring(at, r * 1.9, Fx.WHITE, .34)
	var s := put(2, Transform3D(Basis().scaled(Vector3(r * 1.0, 1, r * 1.0)), at + Vector3(0, .05, 0)), T.v.nova_last + .5, hue, true, l); var parts: Array = [s[0]]
	for q: Array in A.outline: if ((Vector2(at.x, at.z) - (q[0] as Vector2)) / Vector2(q[1], q[2])).length() < 1.05: s[1].set_shader_parameter("isle", Vector4(q[0].x, q[0].y, q[1], q[2])); s[1].set_shader_parameter("turn", q[3] * .3)
	if l == WIND_: parts.append(put(3, Transform3D(A.cam.global_basis.scaled(Vector3(r * .62, r * .60, 1)), at + up * r * .54 + z * .2), T.v.nova_last + .3, hue, false, l)[0])
	elif l == STAR:
		for i in int(9 * size * (.6 if A.simple else 1.0)): var a := randf() * TAU; var q := sqrt(randf_range(.05, 1.0)) * r * .75; var p := at + Vector3(cos(a) * q, 0, sin(a) * q); if A.ground(p) >= 0: put(3, Transform3D(A.cam.global_basis.scaled(Vector3(.7, 1.3, 1)), p + up * 1.2 + z * .1), T.v.nova_last * randf_range(.7, 1.05), hue, false, l)
	else: _burst_ice(at, r, size)
	A.fx.star(at + Vector3(0, 1, 0), r * .9, Fx.WHITE, .14); A.fx.burst(at + Vector3(0, .4, 0), int(44 * size), c, r * 6.5, Vector3.ZERO, .10, 9); A.fx.burst(at + Vector3(0, .4, 0), int(30 * size), c2, r * 4.5, Vector3.ZERO, .11, 12); A.fx.chips(at, int(24 * size), Color(.26, .26, .38) if l != ICE_ else Color(.45, .85, 1.0), r * 2.4, Vector3.ZERO, .26)
	A.fx.light(at + Vector3(0, 1.5, 0), c, 10 * size, .5, r * 4.0)
	A.sfx.play("nova" if who == "kit" else "meteor", 1.25 if who == "kit" else .8); if l == ICE_: A.sfx.play("crack", 1.0, .7)
	if who == "kit": A.impact(at + Vector3(0, 1, 0), [Color(.30, .26, 1.0), Color(.06, .56, .60), Color(.10, .55, 1.0)][l])
	A.freeze(.10 if who == "kit" else .05, true); A.kick(Vector3(0, 0, .6 * size)); A.punch = maxf(A.punch, 2.3 * size); A.roll = .03 * size; A.rumble(1, .4); A.shots.clear_near(at, r * 1.5)
	patches.append([at, r * .80, T.v.nova_last, who, l, parts]); if who == "kit": A.deck.super_hit(at, l)
	for f: Node3D in A.near(at, r):
		if f.ball.size(): continue
		var d: Vector3 = f.pos - at; d.y = 0; var q := d.length(); d = d / q if q > .1 else Vector3.RIGHT
		if f.armour: f.crack()
		f.hurt(T.v.nova_dmg * size * strong * lerpf(1.0, .6, clampf(q / r, 0, 1)), "nova", f.pos - d, who)
		if f.gone: continue
		f.grip(T.v.nova_last + .6, who, l); f.stun(.4); f.popped = l == STAR
		if l == ICE_: f.stun(T.v.nova_last * .6)
		else: f.push(d * (8 if l == STAR else 0)); f.launch(7.0 if f.small() else 5.6)

## The twister leaves for the nearest one it has not caught, and never leaves the island.
func _hunt(q: Array, dt: float) -> void:
	var to: Node3D; var best := 99.0
	for f: Node3D in A.foes: var l: float = Vector2(f.pos.x - q[0].x, f.pos.z - q[0].z).length(); if not f.gone and not f.waiting() and f.kind != "shell" and l > 1.6 and l < best: best = l; to = f
	if not to: return
	var d: Vector3 = to.pos - q[0]; d.y = 0; var next: Vector3 = A.back_on(q[0] + d.normalized() * minf(5.5 * dt, best)); next.y = 0
	for p in q[5]: if is_instance_valid(p): p.global_position += next - q[0]
	q[0] = next

func _shatter(at: Vector3, r: float, who: String) -> void:
	for s: Array in spikes: if s[0].global_position.distance_to(at) < r * 1.4: s[3] = 0.0
	put(6, Transform3D(_facing(r * 1.1), at + A.cam.global_basis.y * r * .3 + A.cam.global_basis.z * 5), .40, 0.0, false, ICE_); put(4, Transform3D(Basis().scaled(Vector3(r * 2.0, 1, r * 2.0)), at + Vector3(0, .09, 0)), .4, 0.0, true, ICE_)
	A.fx.chips(at + Vector3(0, .6, 0), 34, Color(.50, .90, 1.0), r * 4.0, Vector3.ZERO, .34); A.fx.burst(at + Vector3(0, .6, 0), 40, ICE, r * 6, Vector3.ZERO, .09, 8); A.fx.light(at + Vector3(0, 1, 0), ICE, 7, .25, r * 4); A.sfx.play("crack", 1.1, .8); A.sfx.play("boom", .9, 1.2); A.freeze(.07, true); A.kick(Vector3(0, 0, .4)); A.punch = maxf(A.punch, 1.3); A.cut_plane = Vector3.ZERO
	for f: Node3D in A.near(at, r * 1.2):
		var d: Vector3 = f.pos - at; d.y = 0; d = d.normalized() if d.length() > .1 else Vector3.RIGHT; f.hurt(T.v.nova_dmg * .7, "nova", f.pos - d, who)
		if not f.gone: f.push(d * 7); f.stun(.4); f.launch(6.5 if f.small() else 5.0); f.popped = true

## Crystals break out of the floor from the middle outwards, leaning away from it.
func _burst_ice(at: Vector3, r: float, size: float) -> void:
	for i in int((22 if not A.simple else 13) * sqrt(size)):
		var k := sqrt((i + .5) / (22.0 * sqrt(size))); var a := i * 2.39996 + randf() * .3; var p := at + Vector3(cos(a), 0, sin(a)) * r * .86 * k
		if A.ground(p) < 0: continue
		var h := Node3D.new(); add_child(h); h.global_transform = Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), -.62 * k) * Basis(Vector3.UP, randf() * TAU), p - Vector3(0, .1, 0)); var n := _shard(i, _solid if i % 3 else _dark); n.visible = false; h.add_child(n)
		spikes.append([n, 0.0, k * .10, T.v.nova_last + randf() * .25, Vector3.ONE * lerpf(1.55, .75, k) * randf_range(.8, 1.15) * (.6 + .4 * size), h])

## A smaller burst: charged shots, and enemies that go.
func boom(p: Vector3, size: float, hue := 0.0, loud := 1.0) -> void:
	var z: Vector3 = A.cam.global_basis.z; var c: Color = [tone(), A.echo.HUE, Fx.CYAN, Fx.GOLD][int(hue)]
	put(1, Transform3D(_facing(size * 1.25), p + z * size * 1.6), .24 + size * .06, hue)   # near enough to the camera that the floor does not cut it off
	A.fx.star(p, size * .8, Fx.WHITE, .08); A.fx.burst(p, int(10 + size * 8), c, 10 + size * 6, Vector3.ZERO, .07, 7); A.fx.light(p, c, 2.5 + size * 2, .18, 5 + size * 3); A.kick(Vector3(randf() - .5, 0, .8) * .10 * size); A.sfx.at(p, "boom", .55 * loud + size * loud * .15, 1.35 - size * .18, .08, .05)
	if size > 1.2: A.fx.ring(Vector3(p.x, 0, p.z), size * 1.7, c, .28)

func muzzle(m: Vector3, d: Vector3, size: float, hue: float) -> void:
	var z: Vector3 = A.cam.global_basis.z; var y := d.cross(z).normalized(); put(5, Transform3D(Basis(d * size * .5, y * size * .46, z), m + d * size * .40 + z * .4), .075, hue)

## Follows the hands after the body has moved, so the ball never slips off them.
func show_all() -> void:
	var kit = A.kit; var on: bool = kit.state == kit.NOVA and not kit.thrown and kit.st > .05; held.visible = on; gem.visible = on and look() == ICE_; var z: Vector3 = A.cam.global_basis.z; lamp.light_color = tone()
	if on:
		charge = clampf((kit.st - .05) / (kit.HURL - .05), 0, 1); var s := lerpf(.25, 2.35, 1.0 - pow(1.0 - charge, 2.2)) * (1.0 + .05 * sin(kit.st * 55)); held.global_transform = Transform3D(_facing(s), kit.palms() + Vector3(0, s * .46, 0) + z * .3); held_mat.set_shader_parameter("tail", 0.0); held_mat.set_shader_parameter("look", look()); lamp.position = held.position + Vector3(0, -.4, 1.0)
		if gem.visible: gem.global_transform = Transform3D(Basis(Vector3.UP, kit.st * 9.0) * Basis(Vector3.RIGHT, PI) * Basis().scaled(Vector3.ONE * s * .50), kit.palms() + Vector3(0, s * 1.05, 0))
	for b: Array in balls:
		var k := clampf(b[4] / FLIGHT, 0, 1); var p: Vector3 = (b[2] as Vector3).lerp(b[3], k * k * .4 + k * .6); var v: Vector3 = b[2] - b[3]; var y := (v - z * v.dot(z)).normalized(); var s: float = 2.35 * b[5]
		b[0].visible = true; b[0].global_transform = Transform3D(Basis(y.cross(z) * s, y * s * 1.45, z * s), p + z * 1.0); b[1].set_shader_parameter("tail", 1.0); lamp.position = p + Vector3(0, .5, 1)
		if b[7]: b[7].visible = true; var u := v.normalized(); var side := u.cross(Vector3.FORWARD).normalized(); b[7].global_transform = Transform3D(Basis(side, u, side.cross(u)).scaled(Vector3.ONE * s * .72), p - u * s * .55 + z * 2.0) * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 1.6, 0))
	lamp.visible = on or balls.size() > 0; lamp.light_energy = 6.0 * (charge if on else 1.0)

func clear() -> void:
	for b: Array in balls:
		b[0].queue_free()
		if b[7]: b[7].queue_free()
	for s: Array in spikes: s[5].queue_free()
	balls.clear(); follow.clear(); patches.clear(); spikes.clear(); held.visible = false; gem.visible = false; lamp.visible = false
