extends "res://foe.gd"
## What every boss shares: pieces you can hit, a heart or core that opens, rings on the floor, and bits that fly off.
## foe_tempest.gd and foe_vesper.gd are built on this. The rule is the same for all of them: gold means hit me now, and from both sides at once is best.

const Part := preload("res://foe_part.gd"); const GOLD_ := Color(1.0, .70, .20); const ICY := Color(.62, .88, 1.0)
var act := "arrive"; var leg := 0; var now := 0.0; var cool := 1.0; var order := 0; var angry := false; var seat := Vector3.ZERO; var block: Array = []; var part := "body"; var n := 0; var place: Array = []
var core: Node3D; var stones: Array = []    # what you want to hit, and the pieces that can be broken
var waves: Array = []                       # rings on the floor: [middle, how far out, speed, has it hit you, the picture of it]
var open_t := 0.0; var both := 0; var both_t := -9.0; var took := 0.0; var beaten := false                # this opening: how long still, how often hit from both sides, how much it took
var enough := .11                           # or this much of its health in one opening
var need := 5                               # this many hits on the open core from both sides at once, and it is beaten for a while
var goal := Vector3.ZERO; var tick := 0.0; var quiet := 0.0; var lost := 0.0; var darts: Array = []; var bitsof: Array = []; var blow := {}; var shown := 0.0; var glint := 0.0; var shake := 0.0; var bar := 0.0

func alive_stones() -> Array: return stones.filter(func(c: Node3D) -> bool: return c.on)
func pieces() -> Array: return stones + [core]
## What it can hide you behind: [middle, how wide]. And the circles on the floor: [middle, how wide, seconds left]
## How the camera looks at it: how far back it goes, how much it tips up, how far it leans toward the boss, and how far beyond that.
func view() -> Array: return [20.5, 4.0, Vector3(.5, .5, .5), Vector3(0, 0, -3.8)]
func covers() -> Array: return []
func circles() -> Array: return []
func walls() -> Array: return []          # lightning between two mines, or a body that sweeps through: [from, to]
func lanes() -> Array: return []          # stripes on the floor: [from, to, half as wide, seconds left]
func _soft(_p: Node3D) -> float: return 1.0
func _smash(_c: Node3D, _away: Vector3, _fly := true) -> void: pass
func _shut() -> void: open_t = 0
func _die_now() -> void: pass
func stirred() -> bool: return hp < full * .78

func _piece(what: String, n: int, r_: float, mid_: float) -> Node3D: var p := Part.new(); A.add_child(p); p.setup_part(A, self, what, n, r_, mid_); A.foes.append(p); return p

## A flat picture of its own: a ring on the floor, or lightning.
func _flat(mode: int, floor_: bool) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = A.fx._flat if floor_ else A.fx._quad; var m := ShaderMaterial.new(); m.shader = Fx.SH; m.set_shader_parameter("mode", mode); m.set_shader_parameter("tint", Fx.PINK); m.set_shader_parameter("seed", randf() * 50); m.set_shader_parameter("grain", A.fx.grain); m.render_priority = 2
	n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.top_level = true; n.visible = false; add_child(n); return n
func waiting() -> bool: return gone or act == "arrive" and st < .8 or act == "dying" or pos.y > 1.5
func waiting_no_more() -> void: pass
## Behind the loading cover: show everything it has at once, or the first time each part turns up the game stands still for a moment.
func warm() -> void:
	visible = true; rig.show(); for p: Node3D in pieces(): p.visible = true; p.global_position = pos + Vector3(0, 1, 0)
	for n: Node in get_children(): if n is MeshInstance3D: n.visible = true; n.global_position = pos + Vector3(0, 1, 0)
	if rig.has_method("warm"): rig.warm()
func light() -> bool: return false
func up() -> bool: return false
func right() -> Vector3: return facing.cross(Vector3.UP)
func hot_core() -> bool: return open_t > 0 or act == "fallen"

# --- being hit

func hurt(dmg: float, how: String, from: Vector3, who: String) -> bool: return struck(self, dmg, how, from, who)

func struck(p: Node3D, dmg: float, how: String, from: Vector3, who: String) -> bool:
	if waiting(): return false
	if p in stones: return _chip(p, dmg, how, from, who)
	var k := _soft(p); var to_it: Vector3 = from - p.pos; to_it.y = 0; var away: Vector3 = (-to_it).normalized() if to_it.length() > .01 else -facing; var blade := how in ["cut", "slash", "mark"]
	if who == "kit" or who == "echo": dmg *= A.deck.harder(how, who) * A.crits(p, how, who)
	if not how in ALONE and p._cross(who, to_it):
		dmg *= T.v.cross_dmg
		if p == core and now - both_t > .16 and open_t > 0: both_t = now; both += 1; A.fx.burst(rig.core_at(), 10, Fx.GOLD, 15, facing, .07); A.sfx.at(pos, "mark", .7, .8 + both * .12, 0.0, .02); if both >= need: beaten = true
	dmg *= k
	if not how in ["shot", "loaded", "thread"]:   # one swing or one blast can reach several pieces of it: only the best of them counts
		var key := how + who; var was: Array = blow.get(key, [-9.0, 0.0]); if A.real - float(was[0]) < .07: var more := maxf(0, dmg - float(was[1])); blow[key] = [was[0], maxf(dmg, was[1])]; dmg = more
		else: blow[key] = [A.real, dmg]
	A.count(how, who, minf(dmg, maxf(hp, 0))); hp -= dmg; if p == core and open_t > 0: took += dmg
	if hp <= 0: hp = 0; _die_now(); return true
	if took > full * enough and act != "fallen": beaten = true
	A.fam.hit(p, dmg, how, who)
	if how in QUIET: return true
	var at: Vector3 = p.center() if p != core else rig.core_at()
	if k < .5 and not blade and how != "slam" and how != "nova" and how != "twin":   # off the armour
		if ping <= 0: ping = .07; A.sfx.at(pos, "hard", .9, 1.1, .10, .05); A.fx.burst(at - away * (p.r * .8), 3, Color(.75, .85, .95), 11, -away, .045); A.fx.star(at - away * p.r, .55, Fx.WHITE, .06)
		return false
	rig.flash((.16 if how == "shot" else .30) if k >= 1 else .10, Color(1.0, .93, .72) if p == core else Color(.75, .93, 1.0)); rig.jolt(away, 1.2 if how == "shot" else 4.0); A.landed()
	if p == core: A.fx.burst(at, 4 if how == "shot" else 12, Fx.GOLD, 14, -away, .06); A.sfx.at(pos, "daze" if how != "shot" else "hit", .6, 1.2, .1, .05)
	elif k < .5: A.sfx.at(pos, "clang", .7, .8, .08, .05); A.fx.burst(at - away * p.r * .7, 6, Fx.GOLD, 12, -away, .05)
	return true

## A crystal takes whatever you give it. Broken, its pieces fly into the beast.
func _chip(c: Node3D, dmg: float, how: String, from: Vector3, who: String) -> bool:
	if who == "kit" or who == "echo": dmg *= A.deck.harder(how, who)
	var away: Vector3 = c.pos - from; away.y = 0; away = away.normalized() if away.length() > .01 else facing; c.hp -= dmg; A.count(how, who, dmg); c.rig.flash(.4); c.rig.squash(.4); A.fx.chips(c.center(), 2 if how == "shot" else 6, ICY, 6, away, .13); if how != "after": A.landed()
	if ping <= 0: ping = .05; A.sfx.at(pos, "mark", .8, .7, .1, .03)
	if c.hp <= 0: _smash(c, away)
	return true
func daze(_t: float) -> void: pass
func crack() -> void: pass
func stun(_t: float) -> void: pass
func push(_v: Vector3) -> void: pass
func fling(_v: Vector3) -> void: pass
func launch(_v: float) -> bool: return false
func hang(_t: float) -> void: pass
func lift() -> void: pass
func spike(_land: Vector3, _dmg := 80.0) -> void: pass
func grip(t: float, who := "kit", _l := 0) -> void: gripped = maxf(gripped, t); gripped_by = who

# --- its mind

## The clocks every boss has.
func _tick(dt: float) -> void:
	st += dt; now += dt; ping -= dt; mark_t -= dt; quiet = maxf(0, quiet - dt); lost += dt; shake = maxf(0, shake - dt); tangled = maxf(0, tangled - dt); open_t = maxf(0, open_t - dt); if mark_t <= 0: marks = 0
	if gripped > 0:
		gripped -= dt; grip_t -= dt
		if grip_t <= 0: grip_t = .2; struck(core if core.on else self, T.v.nova_hurt * .2, "after", pos + facing * 5, gripped_by)
func _begin_(what: String) -> void: act = what; st = 0; leg = 0; tick = 0
func _kit() -> Vector3: return Vector3(A.kit.pos.x, 0, A.kit.pos.z)

var turn_max := 1.15
## It never turns its back on the camera: whoever wants to stand behind it has to go round.
func _look(to: Vector3, dt: float, rate := 1.5) -> void:
	var d := to - pos; var a := clampf(atan2(d.x, d.z), -turn_max, turn_max); var was := atan2(facing.x, facing.z); var next := rotate_toward(was, a, rate * dt); facing = Vector3(sin(next), 0, cos(next))

func _inside(p: Vector3, room: float) -> Vector3:   # a spot with all of it on the island
	var d := Vector2(p.x - A.home.x, p.z - A.home.z); var size := Vector2(11, 10) if place.is_empty() else Vector2(place[1], place[2])
	var q := d / (size - Vector2(room, room)); if q.length() > 1: d /= q.length()
	return Vector3(A.home.x + d.x, 0, A.home.z + d.y)
func _over(t: float) -> void: cool = t * (1.0 if not angry else .7) * (float(T.v.boss_rest) if A.quick() else 1.0); _begin_("walk")
## A hint, once. It waits until the last one is gone, unless it is about right now.
func _say(id: String, what: String, how: String, now_ := false) -> void: if A.mode in ["fight", "practice"] and not A.met.has(kind + "_" + id) and (now_ or A.hud.quiet()): A.met[kind + "_" + id] = true; A.hud.say(what, how)

# --- the floor

## Something very heavy hits the floor.
func _thump(p: Vector3, size: float, loud: float, ring := true) -> void:
	A.fx.cracks(p, size * 1.35, Fx.PINK, 2.4); A.fx.ring(p, size * 1.5, Fx.WHITE, .30); A.fx.puff(p, int(16 * loud), Color(.80, .72, .92), 7); A.fx.chips(p, int(22 * loud), Color(.45, .36, .55), 9, Vector3.ZERO, .30); A.fx.burst(p + Vector3(0, .1, 0), int(26 * loud), Fx.PINK, 17, Vector3.ZERO, .08, 7); A.fx.light(p, Fx.PINK, 6, .25, 10)
	A.sfx.at(pos, "meteor", .95 * loud, .85); A.sfx.at(pos, "slam", .8, .7); A.kick(Vector3(0, 0, .55 * loud)); A.freeze(.05, true); A.rumble(1, .25); A.punch = maxf(A.punch, .9 * loud); rig.jolt(Vector3.BACK, 5)
	A.kit.struck(p, size + .15, .7, p)
	if ring and waves.size() < 6: var m := _flat(14, true); waves.append([p, size * .75, (9.0 if not angry else 10.0) * (1.15 if A.quick() else 1.0), false, m]); m.visible = true; if place.size(): var q: Array = place; m.material_override.set_shader_parameter("isle", Vector4(q[0].x, q[0].y, q[1], q[2])); m.material_override.set_shader_parameter("turn", q[3] * .3)
	elif waves.size() and waves[-1][4].visible: _on_land(waves[-1][4])

## An ordinary island is made of several rounds: a ring is drawn on all of them, and nowhere else.
func _on_land(m: MeshInstance3D) -> void:
	var at_ := PackedVector4Array(); var turns := PackedFloat32Array(); for q: Array in A.outline.slice(0, 6): at_.append(Vector4(q[0].x, q[0].y, q[1], q[2])); turns.append(q[3] * .3)
	while at_.size() < 6: at_.append(Vector4.ZERO); turns.append(0.0)
	m.material_override.set_shader_parameter("isles", at_); m.material_override.set_shader_parameter("turns", turns); m.material_override.set_shader_parameter("lands", mini(6, A.outline.size()))

func _run_waves(dt: float) -> void:
	for i in range(waves.size() - 1, -1, -1):
		var w: Array = waves[i]; w[1] += w[2] * dt; var d: float = _kit().distance_to(w[0]) - w[1]
		if not w[3] and absf(d) < .42 and A.ground(_kit()) >= 0:
			if A.kit.state == A.kit.LEAP: A.dodged(w[0])   # over it
			elif A.kit.pos.y < .5 and A.kit.hurt(w[0]): w[3] = true
		if w[1] > 27 or act == "dying": w[4].queue_free(); waves.remove_at(i)

## Is one about to reach you? Then a dash is a leap.
func wave_near(p: Vector3) -> bool:
	for w: Array in waves: var d := Vector2(p.x - w[0].x, p.z - w[0].z).length() - float(w[1]); if d > -.7 and d < 4.6: return true
	return false

## Air, and only air: it clears a space round itself.
func _blow_back(k: float) -> void:
	var d := _kit() - pos; d.y = 0; if d.length() < 8.0 and A.kit.state == A.kit.FREE: A.kit.vel = d.normalized() * k; A.kit.slid = .22

# --- what flies off it

func _throw_plates() -> void:
	for h: Node3D in rig.plates:
		for m: Node in h.get_children():
			if not m is MeshInstance3D or bitsof.size() > 60: continue
			var p := MeshInstance3D.new(); p.mesh = m.mesh; p.material_override = m.material_override; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.top_level = true; add_child(p); var t := (m as Node3D).global_transform; p.global_transform = t; var out: Vector3 = t * (m.mesh.get_aabb().get_center()) - center(); out.y = absf(out.y) * .4; bitsof.append([p, out.normalized() * randf_range(9, 17) + Vector3(0, randf_range(5, 11), 0), Vector3(randf() - .5, randf() - .5, randf() - .5).normalized(), 0.0, m.mesh.get_aabb().get_center()])

func _fly(dt: float) -> void:
	for i in range(darts.size() - 1, -1, -1):   # pieces of a crystal, on their way into the beast
		var q: Array = darts[i]; q[3] += dt / .34; var k: float = clampf(q[3], 0, 1); var to: Vector3 = rig.core_at(); var p: Vector3 = (q[1] as Vector3).lerp(q[2], minf(1, k * 3)).lerp(to, k * k); var d: Vector3 = to - p; q[0].global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) if d.length() > .1 else Basis(), p)
		if k >= 1: q[0].queue_free(); darts.remove_at(i); A.fx.star(to, 1.5, ICY, .10); A.fx.chips(to, 4, ICY, 7, facing, .16); A.fx.burst(to, 6, ICY, 14, facing); rig.flash(.3); rig.jolt(-facing, 3); A.sfx.at(pos, "cut", .6, 1.3, .1, .03); if act != "dying": hp = maxf(1, hp - full * .008)
	for i in range(bitsof.size() - 1, -1, -1):
		var q: Array = bitsof[i]; q[3] += dt; q[1] += Vector3(0, -26 * dt, 0); var t: Transform3D = q[0].global_transform; var c: Vector3 = t * (q[4] as Vector3); var b := Basis(q[2], dt * 7) * t.basis; if q[3] > .7: b = b.scaled(Vector3.ONE * maxf(.05, 1 - dt * 7))
		c += (q[1] as Vector3) * dt; q[0].global_transform = Transform3D(b, c - b * (q[4] as Vector3)); if q[3] > 1.3: q[0].queue_free(); bitsof.remove_at(i)

## Gold light pours out of it, so nobody can miss it.
func _shine(dt: float) -> void:
	glint -= dt; if glint > 0 or dt <= 0: return
	glint = .10; var at: Vector3 = rig.core_at(); var a := randf() * TAU; A.fx.light(core.pos + facing * .8, Fx.GOLD, 3.2, .16, 8); A.fx.bits.append([at + facing.cross(Vector3.UP) * cos(a) * .8 + Vector3(0, sin(a) * .8, 0), facing * randf_range(3, 7) + Vector3(0, randf_range(1, 5), 0), Fx.GOLD, 0.0, .4, .07, 0, randf()]); if randf() < .4: A.fx.star(at, 2.2, GOLD_, .16)

## Its pieces go when it goes.
func leave() -> void:
	gone = true; for p: Node3D in pieces(): p.on = false; p.gone = true; p.visible = false
	for w: Array in waves: w[4].queue_free()
	waves.clear(); A.blocks.erase(block); if A.boss == self: A.boss = null
