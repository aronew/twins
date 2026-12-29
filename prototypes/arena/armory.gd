extends Node3D
## The guns: what each one is, how it shoots, and everything in the air that is more than a plain bullet: lanterns, discs and beams.
## The first gun is Kit's and the second is Echo's. Kit fires both while Echo is away. Nobody ever reloads.

const T := preload("res://tune.gd"); const Fx := preload("res://fx.gd")
## id: name, what it does
const LIST := {
	"spark": ["Twin Sparks", "Quick, straight shots. Good at everything."],
	"clap": ["Thunderclap", "Six shots at once. Get close."],
	"long": ["Longwing", "One heavy shot through everyone in a row, harder each time."],
	"hum": ["Hummer", "Keep shooting, and it sprays faster and faster."],
	"stone": ["Skipstone", "Shots bounce off walls, enemies and the island's edge."],
	"lob": ["Lantern Lobber", "Throws lanterns that burst where they land."],
	"beam": ["Threadneedle", "A beam. With Echo out, it runs between the two of you."],
	"disc": ["Boomerang Sun", "Cuts on the way out and on the way back. Catch it to hit harder."],
}
## how hard a hit pushes, how far off it can start, how long the barrel is
const PUSH := {"spark": .45, "clap": .9, "long": 3.2, "hum": .20, "stone": 1.0, "lob": 2.6, "beam": .12, "disc": 1.0}
const BARREL := {"spark": .36, "clap": .34, "long": .74, "hum": .40, "stone": .40, "lob": .44, "beam": .66, "disc": .30}
const REACH := 7.5; const OUT := 8.6   # how far a beam goes on its own, and a disc
var A
var discs: Array = []   # {pos, dir, back, dmg, who, hand, hot, hit, t, streak, home}
var lamps: Array = []   # {from, to, t, sec, dmg, who, hot, high}
var beams := {}         # who and hand: {a, b, left, who, hot, linked, seed}
var weak := 1.0         # how hard it hits in other hands: a flower, a shade
var heat := {}          # how fast a Hummer is going by now
var streak := {}        # discs caught in a row: {n, t}
var _mm := MultiMeshInstance3D.new(); var _light: OmniLight3D

func _ready() -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2, 2); mm.mesh = q; mm.instance_count = 90; mm.visible_instance_count = 0
	var m := ShaderMaterial.new(); m.shader = preload("res://gun.gdshader"); m.render_priority = 2; _mm.multimesh = mm; _mm.material_override = m; _mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _mm.custom_aabb = AABB(Vector3(-900, -60, -900), Vector3(1800, 160, 1800)); add_child(_mm)

func name_(id: String) -> String: return LIST[id][0]
func clear() -> void: discs.clear(); lamps.clear(); beams.clear(); heat.clear(); streak.clear()

## Shots a second, right now.
func rate(gun: String, who: String, hand := 0) -> float:
	var r: float = T.v[gun + "_rate"]
	if gun == "hum": r *= lerpf(.45, 1.35, heat.get(who + str(hand), 0.0))
	return r * (T.v.echo_rate if who == "echo" or A.echo.on else 1.0) * A.deck.haste(who)
## A disc has to come back first.
func ready_(gun: String, who: String, hand := 0) -> bool: return gun != "disc" or not discs.any(func(o: Dictionary) -> bool: return o.who == who and o.hand == hand)

## at: the spot that is meant, for what is thrown.
func fire(m: Vector3, d: Vector3, gun: String, who: String, hot: bool, hand := 0, at := Vector3.INF) -> void:
	var me: bool = who == "kit"; var from: Vector3 = A.kit.pos if me else A.echo.pos; var k: float = T.v.load_dmg if hot else 1.0; var sp: float = T.v.shot_speed; m.y = maxf(m.y, .5); var hue := 3.0 if hot else 2.0 if me else 1.0; var c: Color = Fx.GOLD if hot else Fx.CYAN if me else A.echo.HUE; var dmg: float = T.v[gun + "_dmg"] * k * weak; var back: float = T.v.kick
	match gun:
		"spark":
			A.shots.fire(m, d * sp, dmg, who, from, hot); A.power.muzzle(m, d, (1.9 if not hot else 3.0) * randf_range(.85, 1.15), hue); if me: A.fx.chips(m - d * .2, 1, Color(1.0, .70, .25), 2.6, d.cross(Vector3.UP) * .5, .075)
			A.sfx.play("loaded" if hot else "shot" if me else "shot2", .55 if me else .35); A.kick(-d * back * (1.0 if me else .3)); if me: A.fx.light(m + d * .6, c, 2.2, .06, 4.5)
		"clap":
			for i in 6: var b: Array = A.shots.fire(m, d.rotated(Vector3.UP, deg_to_rad(randf_range(-13, 13))) * sp * randf_range(.85, 1.1), dmg, who, from, hot, "clap"); b[2] = .26
			A.power.muzzle(m, d, 4.2 if not hot else 5.2, hue); A.fx.puff(m + d * .8, 3, Color(.60, .66, .86), 2.5); if me: A.fx.chips(m - d * .2, 2, Color(1.0, .74, .30), 3.2, d.cross(Vector3.UP) * .5, .11)
			A.fx.light(m + d, c, 3, .08); A.sfx.play("clap", .9 if me else .6, 1.2 if hot else 1.0); A.kick(-d * back * (5.0 if me else 1.5)); if me and A.kit.state == A.kit.FREE: A.kit.vel -= d * 4
		"long":
			var b: Array = A.shots.fire(m, d * sp * 2.3, dmg, who, from, hot, "long"); b[2] = .30; A.power.muzzle(m, d, 5.0, hue); A.fx.line(m, m + d * 9.0, .30, c, .20, 1, 1.1); A.fx.light(m + d, c, 4, .10); A.sfx.play("long", .95 if me else .6, 1.15 if hot else 1.0, .04); A.kick(-d * back * (5.5 if me else 1.5)); A.punch = maxf(A.punch, .22 if me else 0.0); if me: A.fx.chips(m - d * .3, 1, Color(1.0, .74, .30), 4.0, d.cross(Vector3.UP) * .6, .15)
			if me and A.kit.state == A.kit.FREE: A.kit.vel -= d * 3
		"hum":
			var id := who + str(hand); heat[id] = minf(1.0, heat.get(id, 0.0) + .055); heat[id + "t"] = .22; var h: float = heat[id]
			var b: Array = A.shots.fire(m, d.rotated(Vector3.UP, deg_to_rad(randfn(0, 3.0 + 4.0 * h))) * sp * randf_range(.86, 1.0), dmg * (2.0 if hot else 1.0), who, from, hot, "hum"); b[2] = .34; A.power.muzzle(m, d, randf_range(1.2, 1.7), hue); A.sfx.play("hum", .42 if me else .24, .85 + .35 * h, .05); A.kick(-d * back * (.55 if me else .15)); if me and randf() < .4: A.fx.chips(m - d * .2, 1, Color(1.0, .70, .25), 2.6, d.cross(Vector3.UP) * .5, .06)
		"stone":
			var b: Array = A.shots.fire(m, d * sp * .72, dmg, who, from, hot, "stone"); b[2] = 1.7; b[12] = int(T.v.stone_hops); A.power.muzzle(m, d, 2.1, hue); A.sfx.play("stone", .7 if me else .4, 1.0, .06); A.kick(-d * back * (1.6 if me else .4))
		"lob":
			var to: Vector3 = at if at != Vector3.INF else m + d * 7.0; var way := Vector3(to.x - m.x, 0, to.z - m.z); var far := clampf(way.length(), 2.2, 11.5); to = Vector3(m.x, 0, m.z) + (way.normalized() if way.length() > .3 else d) * far
			lamps.append({"from": m + d * .2, "to": to, "t": 0.0, "sec": .26 + far * .030, "dmg": dmg, "who": who, "hot": hot, "high": 1.3 + far * .16}); A.power.muzzle(m, (d + Vector3(0, .35, 0)).normalized(), 2.3, hue); A.sfx.play("lob", .8 if me else .5, 1.0, .06); A.kick(-d * back * (2.4 if me else .6))
		"beam": _beam(m, d, who, hot, hand, dmg)
		"disc":
			var s: Dictionary = streak.get(who, {"n": 0, "t": 0.0}); if A.clock - s.t > 1.2: s = {"n": 0, "t": 0.0}
			if discs.size() > 7: return
			discs.append({"pos": Vector3(m.x, .75, m.z), "dir": d, "back": false, "dmg": dmg * (1.0 + .15 * s.n), "who": who, "hand": hand, "hot": hot, "hit": [], "t": 0.0, "n": s.n, "tail": []}); A.power.muzzle(m, d, 1.8, hue); A.sfx.play("disc", .7 if me else .45, 1.0 + .05 * s.n, .03); A.kick(-d * back * (1.8 if me else .4))

## From the hand to the other twin if they are both out, otherwise a short way ahead. A wall stops it.
func _beam(m: Vector3, d: Vector3, who: String, hot: bool, hand: int, dmg: float) -> void:
	var far: Vector3 = (A.echo.pos if who == "kit" else A.kit.pos) + Vector3(0, .85, 0); far.y = clampf(far.y, .6, 1.4); var linked: bool = A.echo.on and Vector2(far.x - m.x, far.z - m.z).length() > 1.3; var b := far if linked else m + d * REACH; b = _wall(m, b)
	if linked: dmg *= T.v.beam_link
	var id := who + str(hand); if not beams.has(id): A.sfx.play("beam", .5, .8, .02); beams[id] = {"seed": randf()}
	beams[id].merge({"a": m, "b": b, "left": .15, "who": who, "hot": hot, "linked": linked, "dir": d}, true); var way := b - m; way.y = 0; way = way.normalized(); var n := 0
	for f: Node3D in A.foes.duplicate():
		if f.gone or f.waiting() or A.off_line(f.pos, m, b) > f.r + .20 or f.pos.y > 2.6 and not f.kind in f.FLIERS: continue
		var p := Geometry3D.get_closest_point_to_segment(f.center(), m, b); n += 1; A.shots.strike(f, p, way, dmg, m, who, hot, "beam")
	A.sfx.play("beam", .34 if who == "kit" else .22, (1.25 if linked else 1.0) + .1 * minf(n, 3), .02, .09)
	if n and who == "kit": A.kick(-way * float(T.v.kick) * .3)

func _wall(a: Vector3, b: Vector3) -> Vector3:
	var d := b - a; var best := 1.0; var p := Vector2(a.x, a.z); var v := Vector2(d.x, d.z)
	for w: Array in A.blocks:
		if w.size() != 2: continue
		var k := Geometry2D.segment_intersects_circle(p, p + v, Vector2(w[0].x, w[0].z), w[1]); if k >= 0 and k < best: best = k
	if best < 1.0 and randf() < .5: A.fx.burst(a + d * best, 1, Fx.CYAN, 6, -d.normalized(), .05)
	return a + d * best

func step(dt: float) -> void:
	for id: String in beams.keys(): beams[id].left -= dt; if beams[id].left <= 0: beams.erase(id)
	for id: String in heat.keys():
		if id.ends_with("t"): heat[id] -= dt
		elif heat.get(id + "t", 0.0) <= 0: heat[id] = maxf(0, heat[id] - dt * 2.2)
	for i in range(lamps.size() - 1, -1, -1):
		var o: Dictionary = lamps[i]; o.t += dt
		if o.t >= o.sec: lamps.remove_at(i); _burst(o)
		elif fmod(o.t, .05) < dt: A.fx.bits.append([_at(o), Vector3(randf() - .5, .6, randf() - .5), Fx.GOLD if o.hot else Fx.CYAN if o.who == "kit" else A.echo.HUE, 0.0, .28, .06, 1.5, randf()])
	for i in range(discs.size() - 1, -1, -1): if not _fly(discs[i], dt): discs.remove_at(i)

func _at(o: Dictionary) -> Vector3: var k: float = o.t / o.sec; var p: Vector3 = (o.from as Vector3).lerp(o.to + Vector3(0, .3, 0), k); p.y += o.high * 4.0 * k * (1.0 - k); return p

## The lantern breaks open. A shield only helps against what comes from the front.
func _burst(o: Dictionary) -> void:
	var r: float = T.v.lob_size; var p: Vector3 = o.to; A.power.boom(p + Vector3(0, .5, 0), r * .52, 3.0 if o.hot else 2.0 if o.who == "kit" else 1.0, .7); var c: Color = Fx.GOLD if o.hot else Fx.CYAN if o.who == "kit" else A.echo.HUE
	if A.ground(p) >= 0: A.fx.ring(p, r * 1.15, c, .26); A.fx.puff(p, 5, Color(.62, .70, .92), 5)
	A.fx.chips(p + Vector3(0, .4, 0), 5, Color(.75, .88, 1.0), 6, Vector3.ZERO, .13)
	for f: Node3D in A.near(p, r):
		var d: Vector3 = f.pos - p; d.y = 0; var near_: bool = d.length() < .9; var way: Vector3 = d.normalized() if not near_ else ((p - o.from) * Vector3(1, 0, 1)).normalized()
		A.shots.strike(f, f.center(), way, o.dmg * lerpf(1.0, .65, clampf((d.length() - f.r) / r, 0, 1)), p if not near_ else (o.from as Vector3), o.who, o.hot, "lob"); if not f.gone: f.stun(.12)

## Out, a breath, and home to whichever twin is nearer. If that is the other one, they throw it straight on.
func _fly(o: Dictionary, dt: float) -> bool:
	o.t += dt; var was: Vector3 = o.pos; var out := .34
	if not o.back:
		o.pos += o.dir * (OUT / out * 1.75) * maxf(.06, 1.0 - o.t / out) * dt
		for w: Array in A.blocks: if w.size() == 2 and Vector2(o.pos.x - w[0].x, o.pos.z - w[0].z).length() < w[1] + .25: o.t = 9.0; A.fx.burst(o.pos, 6, Fx.CYAN, 10, -o.dir, .05); A.sfx.play("tock", .5)
		if o.t > out + .04: o.back = true; o.t = 0.0; o.hit = []
	else:
		var kit = A.kit; var to: Vector3 = kit.pos; var twin: bool = A.echo.on and A.echo.pos.distance_to(o.pos) < kit.pos.distance_to(o.pos); if twin: to = A.echo.pos
		var d: Vector3 = to - o.pos; d.y = 0; var v := minf(34.0, 6.0 + o.t * 130.0); o.dir = d.normalized() if d.length() > .05 else o.dir
		if d.length() < v * dt + .45: _catch(o, twin); return false
		o.pos += o.dir * v * dt
		if o.t > 3.0: return false
	o.tail.push_front(was); if o.tail.size() > 22: o.tail.pop_back()
	for f: Node3D in A.foes.duplicate():
		if f.gone or f.waiting() or o.hit.has(f) or Vector2(f.pos.x - o.pos.x, f.pos.z - o.pos.z).length() > f.r + .62 or f.pos.y > 2.8 and not f.kind in f.FLIERS: continue
		o.hit.append(f); var d: Vector3 = o.pos - was; d.y = 0; d = d.normalized(); A.cut_plane = Vector3(.1, 1, .1).normalized(); A.shots.strike(f, Vector3(o.pos.x, f.center().y, o.pos.z), d, o.dmg, f.pos - d * 2.0, o.who, o.hot, "disc")
		A.fx.slit(f.center(), d.cross(Vector3.UP) + Vector3(0, .3, 0), .8 + f.r, Fx.WHITE, .12)
	return true

func _catch(o: Dictionary, twin: bool) -> void:
	var who := "echo" if twin else "kit"; var at: Vector3 = (A.echo.pos if twin else A.kit.pos) + Vector3(0, .8, 0); var n := mini(4, int(o.n) + 1); A.sfx.play("catch", .6, .9 + .1 * n, .0, .03); A.fx.star(at + Vector3(0, .1, 0), .5 + .08 * n, Fx.WHITE, .08); streak[o.who] = {"n": n, "t": A.clock}
	if not twin: A.kit.gun_wait[o.hand] = minf(A.kit.gun_wait[o.hand], .05); return
	if who == o.who: A.echo.wait = minf(A.echo.wait, .05); return
	var f: Node3D = A.closest(A.echo.pos, 12.0); if not f: return
	var d: Vector3 = f.pos - A.echo.pos; d.y = 0; d = d.normalized(); A.echo.rig.kick(1); A.sfx.play("disc", .6, 1.2); discs.append({"pos": Vector3(A.echo.pos.x, .75, A.echo.pos.z) + d * .5, "dir": d, "back": false, "dmg": o.dmg / (1.0 + .15 * o.n) * (1.0 + .15 * n), "who": o.who, "hand": o.hand, "hot": o.hot, "hit": [], "t": 0.0, "n": n, "tail": []})

## Behind the loading cover: one of each, so nothing is new to the graphics card later.
func warm(at: Vector3) -> void:
	discs = [{"pos": at, "dir": Vector3.RIGHT, "who": "kit", "hand": 0, "hot": false, "n": 0, "tail": [at, at, at, at, at]}]; lamps = [{"from": at, "to": at, "t": .1, "sec": 1.0, "dmg": 0.0, "who": "echo", "hot": false, "high": 1.0}]; beams = {"kit0": {"a": at, "b": at + Vector3.RIGHT * 3, "left": 9.0, "who": "kit", "hot": false, "linked": false, "seed": .5}}; show_all()

## A disc of this gun is in the air, so the hand is empty.
func away(who: String, hand: int) -> bool: return not ready_("disc", who, hand)

func show_all() -> void:
	var mm := _mm.multimesh; var n := 0; var b: Basis = A.cam.global_basis; var z := b.z
	for o: Dictionary in discs:
		var hue := 2.0 if o.hot else 1.0 if o.who == "echo" else 0.0; var flat := Basis(Vector3.RIGHT, -PI * .5)
		for j in range(mini(18, o.tail.size() - 1), 0, -3): mm.set_instance_transform(n, Transform3D(flat.scaled(Vector3.ONE * .78), o.tail[j])); mm.set_instance_custom_data(n, Color(1, hue, 1.0 - j / 21.0, 0)); n += 1
		mm.set_instance_transform(n, Transform3D(flat.scaled(Vector3.ONE * (.92 + .05 * o.n)), o.pos)); mm.set_instance_custom_data(n, Color(0, hue, 1, 0)); n += 1
	for o: Dictionary in lamps:
		if n > 80: break
		var k: float = o.t / o.sec; var hue := 2.0 if o.hot else 1.0 if o.who == "echo" else 0.0; var r: float = T.v.lob_size
		if A.ground(o.to) >= 0: mm.set_instance_transform(n, Transform3D(Basis(Vector3.RIGHT, -PI * .5).scaled(Vector3.ONE * r), o.to + Vector3(0, .07, 0))); mm.set_instance_custom_data(n, Color(3, hue, k, 0)); n += 1
		mm.set_instance_transform(n, Transform3D((b * Basis(Vector3.BACK, -k * 5.0)).scaled(Vector3.ONE * .46), _at(o))); mm.set_instance_custom_data(n, Color(2, hue, k, 0)); n += 1
	for id: String in beams:
		var q: Dictionary = beams[id]; var a: Vector3 = q.a; var e: Vector3 = q.b; var me: bool = q.who == "kit"; var rig: Node3D = A.kit.rig if me else A.echo.rig   # drawn from where the hand is now
		a = rig.muzzle(int(id.right(1))) if rig.is_inside_tree() else a; if q.linked: e = (A.echo.rig.global_position if me else A.kit.pos) + Vector3(0, .85, 0); e = _wall(a, e)
		var d := e - a; var l := d.length(); if l < .1: continue
		var x := d / l; var y := x.cross(z).normalized(); var w := .38 if not q.linked else .58; mm.set_instance_transform(n, Transform3D(Basis(x * l * .5, y * w, z), (a + e) * .5 + z * .3)); mm.set_instance_custom_data(n, Color(4, 2.0 if q.hot else 1.0 if not me else 0.0, l / (w * 2.0), q.seed)); n += 1
		if randf() < .5: A.fx.star(e, .5, Fx.CYAN if me else A.echo.HUE, .05)
		if n > 84: break
	mm.visible_instance_count = n
