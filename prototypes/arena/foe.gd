extends Node3D
## One enemy: what they all share, and the first three kinds. mite (small, bites), beetle (fans of bullets), shell (armoured front, charges).
## The others have a file each, built on this one: foe_pop, foe_mole, foe_reed, foe_bell, foe_kite, foe_jelly, foe_hound, foe_fist, foe_prism.
## A guard is a huge one of the first three, with moves of its own. It cannot be thrown about or knocked off the edge.

const T := preload("res://tune.gd"); const Rig := preload("res://rig.gd"); const Fx := preload("res://fx.gd")
## health, size, speed, how easily it is pushed
const KINDS := {"mite": [60.0, .42, 4.6, 1.0], "beetle": [180.0, .75, 2.6, .75], "shell": [500.0, 1.15, 1.7, .16], "pop": [28.0, .50, 3.5, 1.2], "mole": [170.0, .62, 5.0, .6], "reed": [100.0, .46, 2.4, 1.0], "bell": [190.0, .60, 2.5, .8], "kite": [110.0, .60, 5.0, .9], "jelly": [150.0, .62, 3.0, 1.0], "hound": [130.0, .56, 5.6, .9], "fist": [340.0, 1.0, 5.4, .22], "prism": [180.0, .62, 2.2, .8]}
const FLIERS := ["kite", "fist"]; const METAL := ["hound", "fist", "prism"]   # no edge stops these; no blood in those
## how high the middle of the body is, gems, colour of the bits it breaks into, how many, how high its voice is
const LOOKS := {"mite": [.38, 2, Color(.34, .30, .52), 5, 1.3], "beetle": [.68, 5, Color(.52, .24, .42), 10, 1.0], "shell": [1.03, 12, Color(.34, .40, .60), 22, .7], "pop": [.62, 2, Color(.80, .74, .96), 9, 1.4], "mole": [.62, 6, Color(.66, .46, .30), 12, .9], "reed": [1.05, 5, Color(.20, .48, .50), 8, 1.2], "bell": [1.0, 8, Color(.88, .84, .76), 14, .85], "kite": [.12, 6, Color(.94, .90, .80), 12, 1.25], "jelly": [1.20, 7, Color(.72, .46, .96), 14, 1.45], "hound": [.62, 4, Color(.80, .58, .30), 10, 1.05], "fist": [.50, 12, Color(.80, .78, .84), 20, .6], "prism": [1.10, 8, Color(.62, .80, 1.0), 16, 1.15]}
const HINTS := {"pop": "Cut it into its friends", "mole": "Keep moving. A slam digs it out", "reed": "Step off its line, or cut the shot back", "bell": "Dash through its thread", "kite": "Shoot it down", "jelly": "Cut the diamond that leads its chain", "hound": "Dash out, and they crash into each other", "fist": "Dodge the slam. Then it is stuck", "prism": "Lead its beam across its friends"}
const NAMES := {"mite": "Mite", "beetle": "Bristle Beetle", "shell": "Shellback", "pop": "Pop Spore", "mole": "Burrower", "reed": "Reed Sniper", "bell": "Bell Monk", "kite": "Paper Kite", "jelly": "Lantern Jelly", "hound": "Cog Hound", "fist": "Gauntlet", "prism": "Prism Eye", "tempest": "Tempest", "vesper": "Vesper", "aurelion": "Aurelion"}; const BOSSES := ["tempest", "vesper", "aurelion"]
const GUARDS := {"mite": [900.0, .95, 5.2, .05], "beetle": [1000.0, 1.40, 2.4, .04], "shell": [1150.0, 1.85, 2.0, .02]}; const BIG := {"mite": 2.25, "beetle": 1.85, "shell": 1.60}
const TITLES := {"mite": "The Leaper", "beetle": "The Lantern", "shell": "The Ram", "tempest": "Tempest, the Skybreaker", "vesper": "Vesper, the Stormbell", "aurelion": "Aurelion, the Prism Sovereign"}
enum {ARRIVE, MOVE, WARN, STRIKE, REST, FALLING}
var A   # dry, below: made of metal, so it gives sparks and no blood
var rig: Node3D; var kind := "mite"; var pos := Vector3.ZERO; var vel := Vector3.ZERO; var vy := 0.0
var hp := 60.0; var full := 60.0; var r := .42; var give := 1.0
var state := ARRIVE; var st := 0.0; var wait := 1.0; var facing := Vector3.LEFT; var aim := Vector3.LEFT; var turn := 0; var shots_left := 0; var orbit := 1.0
var dry := false; var gone := false; var idle := false; var turret := false; var home := Vector3.ZERO; var armour := false
var live := false        # it fights back, in practice
var gun_in := 0.0; var dazed := 0.0; var stunned := 0.0; var air_t := 0.0; var air_hits := 0; var spiked := false; var spike_dmg := 80.0
var seen := {}          # who hit it last, when, and from where: this is how a Crossfire is spotted
var soaked := 0.0; var charged := 0.0; var tied := 0.0; var sprout := 0.0   # what the card families leave on it
var marks := 0; var mark_t := 0.0; var tangled := 0.0; var ball := {}; var bump := 0.0; var popped := false; var warned: Array = []
var stunt := 0.0; var fizz := 0.0; var gripped := 0.0; var grip_t := 0.0; var gripped_by := "kit"; var gripped_look := 0; var aura: MeshInstance3D

var guard := 0.0; var hop := 0.0; var hop_from := Vector3.ZERO; var hop_to := Vector3.ZERO; var row := 0; var split := false; var pace := 1.0; var again := 0
func setup(arena, kind_: String, at: Vector3, guard_ := 0.0) -> void:
	A = arena; kind = kind_; guard = guard_; pos = at; home = at; mid = LOOKS[kind][0] if guard <= 0 else GUARDS[kind][1] * .9; var k: Array = KINDS[kind] if guard <= 0 else GUARDS[kind]; var hard: int = A.run_.hard(); full = k[0] * T.v.foe_hp * (1.0 + (.10 if guard <= 0 else .28) * hard) * (1.0 if guard <= 0 else guard); pace = k[2] * (1.0 + .04 * hard); hp = full; r = k[1]; give = k[3]; armour = kind == "shell"; dry = kind in METAL
	rig = Rig.new(); add_child(rig); if A.world.look >= A.world.COURT: rig.rim = Color(.66, .80, 1.0); rig.rim_power = 1.25   # brighter edges where the floor is dark
	rig.build(kind); wait = randf_range(.5, 1.6); orbit = 1.0 if randf() < .5 else -1.0; visible = false; position = pos
	A.fx.ring(pos, r * 2.4, Fx.VIOLET, .6)

func waiting() -> bool: return state == ARRIVE
## Whatever it was doing out of reach, it is here now.
func waiting_no_more() -> void: if state == ARRIVE: state = MOVE; visible = true
func up() -> bool: return pos.y > .3
func small() -> bool: return guard <= 0 and (kind == "mite" or kind == "pop")
func airborne() -> bool: return up()      # thrown up, so it can do nothing. A kite is up there on purpose
func light() -> bool: return guard <= 0 and (kind != "shell" or dazed > 0)
func attacking() -> bool: return state == WARN or state == STRIKE
func center() -> Vector3: return pos + Vector3(0, mid, 0)
## Where Echo stands to hit it from the other side. swing: -1 to 1, so it never stands still.
func flank(from: Vector3, swing: float) -> Vector3:
	var away := pos - from; away.y = 0; away = away.normalized() if away.length() > .1 else A.kit.aim; return pos + away.rotated(Vector3.UP, swing * .75) * (r + 2.9)
var mid := .4; var hung := 0.0   # hung: it hangs this high, so shots fly up to it
## A blast on the floor near by. The one that lives under it has to come up.
func tremor(_p: Vector3, _reach: float) -> void: pass
## A Bell Monk's thread is on it: nothing you do from one side gets through.
var ward: Node3D; var bubble: MeshInstance3D; var ping := 0.0
func warded() -> bool: return is_instance_valid(ward) and not ward.gone
const QUIET := ["thread", "after", "tie", "petal", "splash", "zap"]; const ALONE := ["twincut", "nova", "after", "thread", "tie", "petal", "splash", "zap", "chain"]   # these happen by themselves: they are never a Crossfire
const HEAVY := ["slam", "nova", "twin", "mark", "bowl", "kick"]   # these go through a thread, and break it

# --- being hit

## how: shot, loaded, cut, slash, slam, mark, bowl, thread, kick, twin, twincut (Echo fighting alone), nova (the super), after (what it leaves). from: where the blow came from. who: kit or echo.
func hurt(dmg: float, how: String, from: Vector3, who: String) -> bool:
	if gone or waiting() or state == FALLING: return false
	var to_it := from - pos; to_it.y = 0
	var alone := how in ALONE
	if warded():
		if how in HEAVY or not alone and _cross(who, to_it): ward.snap(self)
		else:
			if ping <= 0 and not alone: ping = .14; A.sfx.play("clang", .45, 1.7, .05, .06); A.fx.star(center() + (from - pos).normalized() * (r + .4), .7, AMBER, .08)
			return false
	if armour and how in ["shot", "loaded", "cut", "twincut"] and dazed <= 0 and to_it.length() > .01 and facing.dot(to_it.normalized()) > .30:
		A.sfx.play("clang", .7, 1.0, .08, .05); A.fx.burst(center() + facing * (r + .3), 5, Fx.GOLD, 12, facing, .05); A.fx.star(center() + facing * (r + .4), .7, Fx.WHITE, .08); rig.jolt(-facing, 2)
		if how != "twincut": _cross(who, to_it)   # the shield still takes the crossfire: that is what cracks it
		return false
	var blade := how in ["cut", "slash", "mark"]; if who == "kit" or who == "echo": dmg *= A.deck.harder(how, who)
	if blade and dazed > 0: dmg *= T.v.daze_cut; A.score(.3)
	if not alone and _cross(who, to_it): dmg *= T.v.cross_dmg   # only what you set up counts as a Crossfire
	A.count(how, who, minf(dmg, hp)); hp -= dmg; A.fam.hit(self, dmg, how, who); var quiet := how in QUIET; var heavy := how != "shot" and not quiet; var away := (-to_it).normalized() if to_it.length() > .01 else facing
	if not quiet: rig.flash(.40 if heavy else .22, Color(.75, .93, 1.0)); rig.jolt(away, (15.0 if heavy else 2.4) * clampf(give, .3, 1.0)); rig.squash(.5 if heavy else .0); A.landed()
	if hp <= 0: die(away, how, who); return true
	if guard > 0 and kind == "mite" and not split and hp < full * .5: _split()
	if how == "shot" or how == "loaded":
		gun_in += dmg
		if gun_in >= T.v.daze_at * full and dazed <= 0: daze(T.v.daze_time); A.did("daze", pos)
	return true

func _cross(who: String, to_it: Vector3) -> bool:
	if who != "kit" and who != "echo" or to_it.length() < .01: return false
	var now: float = A.clock; seen[who] = [now, to_it.normalized()]; var other: Array = seen.get("echo" if who == "kit" else "kit", [])
	if other.is_empty() or now - other[0] > .3: return false
	if A.style != "encore" and rad_to_deg(to_it.normalized().angle_to(other[1])) < T.v.cross_angle: return false
	A.crossed(self)
	if armour: crack()
	return true

func crack() -> void:
	armour = false; rig.plate.visible = false; A.fx.chips(center() + facing * (r + .4), 22, Color(.62, .67, .82), 9, facing, .30); A.fx.burst(center() + facing * r, 18, Fx.GOLD, 18, facing, .07); A.fx.light(pos + facing * 2, Fx.GOLD, 5, .16); A.sfx.play("crack"); daze(T.v.daze_time); A.freeze(.06); A.punch = maxf(A.punch, .5)

func grip(t: float, who := "kit", l := 0) -> void:
	if gone or waiting() or state == FALLING: return
	gripped = maxf(gripped, t); gripped_by = who; gripped_look = l
	if not aura: aura = A.power._node(7); add_child(aura)
	aura.material_override.set_shader_parameter("hue", 1.0 if who == "echo" else 0.0); aura.material_override.set_shader_parameter("look", l)

func daze(t: float) -> void:
	dazed = maxf(dazed, t); gun_in = 0; _calm(); A.sfx.play("daze", .8, 1.0, .02, .08)

func _calm() -> void:
	A.fx.drop(warned); warned = []; shots_left = 0
	if state == WARN or state == STRIKE: state = REST; st = 0; wait = .5
const AMBER := Color(1.0, .56, .16)

## Whether a blow from above can smash it down now.
func ripe() -> bool: return true

func stun(t: float) -> void:
	stunned = maxf(stunned, t)
	if kind in ["mite", "reed", "kite", "hound"]: _calm()   # a blow makes these lose their aim

func push(v: Vector3) -> void: vel += v * give * (1.6 if soaked > 0 else 1.0) * (1.6 if up() else 1.0) * (2.2 if kind == "shell" and dazed > 0 else 1.0)

## A charged shot: a shove on the ground, a pinball in the air.
func fling(v: Vector3) -> void:
	if up() and popped and light(): vel = _toward_a_friend(v.normalized()) * maxf(v.length() * 1.7, 15); vy = maxf(vy, 1.0)
	elif up(): push(v * .12)
	else: push(v)

## If a friend is roughly that way, go straight for it.
func _toward_a_friend(d: Vector3) -> Vector3:
	var best := d; var near_ := 7.0
	for f: Node3D in A.foes:
		if f == self or f.gone or f.waiting(): continue
		var to: Vector3 = f.pos - pos; to.y = 0
		if to.length() < near_ and d.dot(to.normalized()) > .25: near_ = to.length(); best = to.normalized()
	return best

func launch(v: float) -> bool:
	if gone or not light(): return false
	_calm(); vy = v * (.8 if kind == "shell" else 1.0); pos.y = maxf(pos.y, .05); air_t = 0; air_hits = 0; return true

func hang(t: float) -> void:
	if spiked: return   # on its way down already: nothing stops that
	vy = maxf(vy, 1.5 if pos.y < 2.0 else .2); stunned = maxf(stunned, t)

func lift() -> void:
	if not up() or spiked: return
	air_hits += 1
	if air_t < 3.2 and T.v.juggle > 0: vy = maxf(vy, T.v.juggle * clampf(2.6 - pos.y, 0, 1))   # the higher it is, the less a shot lifts: it hovers near 2 m
	if air_hits == 4: A.did("juggle", pos)

func spike(land: Vector3, dmg := 80.0) -> void:
	spiked = true; spike_dmg = dmg; vy = -26; var d := land - pos; d.y = 0; vel = d / maxf(pos.y / 26.0, .06); vel = vel.limit_length(45); ball = {}

func mark() -> void:
	if A.style == "dance" and not gone: marks = mini(3, marks + 1); mark_t = 8.0; A.sfx.play("mark", .7, 1.0 + marks * .12)

func tangle() -> void:
	if gone or waiting() or tangled > 0 and tangled > 2.0 or up(): return
	if tangled <= 0: A.sfx.play("mark", .7, .8); A.fx.burst(center(), 6, Fx.CYAN, 8, Vector3.ZERO, .05)
	tangled = 2.6; stunned = maxf(stunned, .15)

## A blade leaves two halves. Anything else blows it away whole.
func die(dir: Vector3, how: String, who := "kit") -> void:
	if gone: return
	gone = true; _calm(); visible = false; var c: Color = LOOKS[kind][2]; var n: int = LOOKS[kind][3]
	if how == "burst": A.fx.chips(center(), n, c, 11, Vector3.ZERO, .2)   # nothing left of it but bits
	elif how != "ring":
		var blade := how in ["cut", "slash", "mark", "twin", "kick", "twincut"]; rig.show(); rig.flash(0); visible = true; A.fx.wreck(rig, dir, A.cut_plane if blade else Vector3.ZERO, A.echo.HUE if who == "echo" else Fx.CYAN); visible = false
		var kc: Color = A.echo.HUE if who == "echo" else Fx.CYAN; A.fx.burst(center(), n * 2, kc, 13 + r * 5, dir, .07); A.fx.burst(center(), n, Fx.WHITE, 8, Vector3.ZERO, .06, 6); A.fx.chips(center(), n if not blade else int(n * .4), c, 5, dir, .12 + r * .10); A.fx.light(pos, kc, 3 + r * 2, .16)
		var nova: bool = how == "nova" or how == "after"; var at := center(); var floor_ := Vector3(pos.x, 0, pos.z); var size := r * 1.9 + .35; var hue := 1.0 if who == "echo" else 2.0
		if dry: A.fx.burst(at, 10 + int(r * 16), Fx.GOLD, 12 + r * 5, dir if blade else Vector3.ZERO, .07, 7); A.fx.chips(at, 6 + int(r * 8), Color(.42, .42, .54), 8, dir, .14 + r * .08); A.sfx.play("clang", .7, .9 - r * .2)
		elif not nova: A.fx.stain(floor_ + dir * r * .6, .7 + r * 1.5); A.fx.bleed(at, 8 + r * 14, dir if blade else Vector3.ZERO, 9 + r * 4, .07 + r * .035); A.sfx.play("splat", .9, 1.2 - r * .35, .1, .03)
		if blade:   # comes apart first, bursts after
			var side: Vector3 = dir.cross(Vector3.UP); for s: float in [-1.0, 1.0]: A.fx.gush(at, dir + side * s * .8 + Vector3(0, .5, 0), (1.0 + r * 1.3) if not dry else .01, .42)
			if not small(): A.fx.later(.24, func() -> void: A.power.boom(at + dir * .5, size, hue, .8))
		else: A.fx.ring(pos, 1.0 + r * 1.8, kc, .26); A.power.boom(at, size, hue)
		if kind == "shell": A.impact(at, Color(.16, .50, 1.0))
		if guard > 0: _fall_apart()
		if blade and who == "kit" and how != "mark": A.kit.flow()
	if how != "ring" or kind in FLIERS: A.fx.pay(Vector3(pos.x, 0, pos.z), 40 if guard > 0 else LOOKS[kind][1])
	A.sfx.play("pop", .9, LOOKS[kind][4], .08, .02); A.freeze(.05 if not small() else .03); A.kick(dir * .12); A.fam.fell(self, how, who); A.killed(self)

# --- moving

func step(dt: float) -> void:
	st += dt; stunned -= dt; mark_t -= dt; bump -= dt; ping -= dt; if state != STRIKE and hop > 0: hop = maxf(0, hop - dt * 14)
	tangled = maxf(0, tangled - dt)
	if mark_t <= 0: marks = 0
	if gripped > 0:
		gripped -= dt; grip_t -= dt
		if grip_t <= 0: grip_t = .2; hurt(T.v.nova_hurt * .2, "after", pos - facing, gripped_by); if gone: return
	if state == ARRIVE:
		if st > .6: state = MOVE; st = 0; visible = true; rig.squash(1); A.fx.puff(pos, 4); A.fx.ring(pos, r * 2.2, Fx.VIOLET, .22); A.fx.light(pos, Fx.VIOLET, 2.5, .14)
		return
	if state == FALLING:
		vy -= 34 * dt; pos.y += vy * dt; pos += vel * dt * .5
		if st > .55: die(Vector3.UP, "ring")
		return
	if ball.size(): A.echo.carry(self, dt); return
	if dazed > 0: dazed -= dt
	_physics(dt)
	if state == FALLING or gone: return
	if airborne() or stunned > 0 or dazed > 0: return
	if idle: _stand(dt)
	else: _think(dt)

func _physics(dt: float) -> void:
	if pos.y > 0 or vy > 0:
		air_t += dt; vy -= (17.0 if not spiked else 0.0) * dt; pos.y += vy * dt
		if pos.y <= 0:
			pos.y = 0; vy = 0; popped = false
			if spiked:
				spiked = false; A.shock(pos, 3.0, spike_dmg, "slam", 5.0, false, self); vel *= .15; A.fx.cracks(pos, 2.4, Fx.GOLD)
				if A.ground(pos) >= 0: hurt(spike_dmg, "slam", pos, "kit")
			elif A.ground(pos) >= 0: A.fx.puff(pos, 4); stunned = maxf(stunned, .35); rig.squash(.8)
			if gone: return
	vel = vel.move_toward(Vector3.ZERO, vel.length() * dt * (1.2 if up() else 7.0) + dt * 1.0)
	if vel.length_squared() < .01: vel = Vector3.ZERO
	var to := pos + vel * dt; var out: bool = A.ground(to) < 0
	if vel.length() > 7 and bump <= 0:   # hit hard enough, it bowls into its friends
		for f: Node3D in A.foes:
			if f == self or f.gone or f.waiting() or f.ball.size() or absf(f.pos.y - pos.y) > 1.6: continue
			var d: Vector3 = f.pos - pos; d.y = 0
			if d.length() < r + f.r + .1:
				bump = .22; f.bump = .22; var v := vel; vel *= .45
				if popped and up(): A.did("pinball", pos)
				f.push(v * .8 / maxf(f.give, .3)); A.fx.star((center() + f.center()) * .5, 1.1, Fx.GOLD, .10); A.fx.burst((center() + f.center()) * .5, 12, Fx.GOLD, 16, v.normalized()); A.sfx.play("kick", .9, 1.2)
				if f.up() or f.small(): f.launch(4.5); f.popped = popped
				f.hurt(40, "bowl", pos, "bowl"); hurt(20, "bowl", f.pos, "bowl"); break
		if gone: return
	if out and guard <= 0 and (pos.y > 0 or vel.length() > 2.2 or kind in FLIERS) and T.v.ringouts > 0 and (kind != "shell" or not armour):
		pos = Vector3(to.x, pos.y, to.z)
		if pos.y <= 0: state = FALLING; st = 0; vy = 1.0; _calm(); A.sfx.play("fall"); A.did("ring", pos)
		return
	pos = Vector3(to.x, pos.y, to.z) if not out else A.keep_on(pos, to, .1, false)
	var clear: Vector3 = A.push_out(pos, r * .8)
	if clear.distance_squared_to(pos) > .00001 and vel.length() > 5: vel *= -.4; A.fx.puff(pos, 3)
	pos = Vector3(clear.x, pos.y, clear.z)

func _go(want: Vector3, dt: float) -> void:
	var push_ := Vector3.ZERO
	for f: Node3D in A.foes:
		if f == self or f.gone: continue
		var d: Vector3 = pos - f.pos; d.y = 0; var gap: float = d.length() - (r + f.r + (.35 if f.kind != kind or kind != "reed" else 2.4))   # snipers spread out
		if gap < 0 and d.length() > .01: push_ += d.normalized() * -gap * 3.0
	var v: Vector3 = (want + push_).limit_length(1.4) * pace * T.v.foe_speed * (.22 if tangled > 0 else A.fam.drag(self))
	pos = A.push_out(A.keep_on(pos, pos + v * dt, .3, false), r * .8); _shown = v
var _shown := Vector3.ZERO

func _turn(to: Vector3, dt: float, rate: float) -> void:
	to.y = 0
	if to.length() < .01: return
	var a := atan2(facing.x, facing.z); a = rotate_toward(a, atan2(to.x, to.z), rate * dt); facing = Vector3(sin(a), 0, cos(a))

func _stand(dt: float) -> void:
	var d: Vector3 = home - pos; d.y = 0; _go(d.limit_length(1) * (.6 if d.length() > .3 else 0.0), dt); _turn(A.kit.pos - pos, dt, 3.0 if kind != "shell" else 1.3)

func _think(dt: float) -> void:
	var d: Vector3 = A.fam.prey(self) - pos; d.y = 0; var far := d.length(); var to := d.normalized() if far > .01 else facing; var same: bool = A.ground(pos) == A.ground(A.kit.last_safe); wait -= dt; _shown = Vector3.ZERO
	if guard > 0: _guard(dt, to, far, same); return
	match state:
		MOVE:
			if kind == "beetle":
				_turn(to, dt, 6); var side := to.cross(Vector3.UP) * orbit
				if not turret: _go(to * clampf((far - 6.5) * .5, -1, 1) + side * .55, dt)
				if wait <= 0 and far < 13 and A.may_attack(self): _begin(.55)
			elif kind == "mite":
				_turn(to, dt, 10)
				if same: _go(to + to.cross(Vector3.UP) * orbit * clampf(far * .12, 0, .8), dt)
				if wait <= 0 and far < 2.3 and A.may_attack(self): _begin(.42)
			else:
				_turn(to, dt, 1.5)
				if same: _go(facing * (1.0 if far > 3 else .2), dt)
				if wait <= 0 and far < 9 and facing.dot(to) > .95 and same and A.may_attack(self): _begin(.90); warned = A.fx.warn_lane(pos, facing, 8.5, 2.2, .90 * T.v.warn)
		WARN:
			if kind != "shell" and st < wait_for * .7: _turn(to, dt, 8); aim = facing
			if st >= wait_for: state = STRIKE; st = 0; warned = []; _strike(to)
		STRIKE:
			if kind == "mite":
				pos = A.keep_on(pos, pos + aim * 10 * dt, .2, false); _touch(.35)
				if st > .26:
					if A.run_.hard() >= 2 and again < 1 and far < 3.2: again += 1; _begin(.26)   # later on they bite twice
					else: again = 0; _rest(randf_range(.7, 1.2))
			elif kind == "shell":
				var was := pos; pos = A.keep_on(pos, pos + aim * 10.5 * dt, .8, false); _shown = aim * 10; var clear: Vector3 = A.push_out(pos, r * .85)
				if clear.distance_to(pos) > .02: pos = clear; A.kick(aim * .3); A.sfx.play("slam", .8, 1.3); A.fx.puff(pos, 10); _rest(1.0); daze(2.0); return
				_touch(.3)
				if st > .8 or was.distance_to(pos) < .02:
					if A.run_.hard() >= 3 and again < 1 and same: again += 1; facing = to; _begin(.50); warned = A.fx.warn_lane(pos, facing, 8.5, 2.2, .50 * T.v.warn)   # and these come back once more
					else: again = 0; _rest(1.3)
			else:
				if shots_left > 0 and st > .16: st = 0; shots_left -= 1; _spit(aim, true)
				if shots_left <= 0 and st > .15: _rest(randf_range(1.7, 2.7))
		REST:
			_turn(to, dt, 2)
			if st > .35: state = MOVE; st = 0
var wait_for := .5

# --- guards

## The Leaper jumps on you, then three times in a row. The Lantern fills the air with rings and sweeps. The Ram charges again and again.
func _guard(dt: float, to: Vector3, far: float, same: bool) -> void:
	match state:
		MOVE:
			if kind == "mite":
				_turn(to, dt, 9); _go((to * clampf((far - 5.0) * .5, -1, 1) + to.cross(Vector3.UP) * orbit) * .8, dt)
				if wait <= 0 and A.may_attack(self): _leap_at(.62)
			elif kind == "beetle":
				_turn(to, dt, 5); _go(to * clampf((far - 7.5) * .5, -1, 1) + to.cross(Vector3.UP) * orbit * .6, dt)
				if wait <= 0 and far < 17 and A.may_attack(self): turn += 1; row = 0; _begin(.75)
			else:
				_turn(to, dt, 2.6); if same: _go(facing * (1.0 if far > 4 else .2), dt)
				if wait <= 0 and facing.dot(to) > .93 and A.may_attack(self): row = 0; _ram(.85)
		WARN:
			if kind == "mite":
				if st < wait_for * .45: hop_to = _near_kit(); if warned.size() and is_instance_valid(warned[0]): warned[0].position = Vector3(hop_to.x, .05, hop_to.z)
				_turn(hop_to - pos, dt, 12)
			elif kind == "beetle": _turn(to, dt, 7); aim = facing
			if st >= wait_for:
				state = STRIKE; st = 0; warned = []; aim = facing
				if kind == "mite": hop_from = pos; A.sfx.play("leap", .9, .7); A.fx.puff(pos, 8)
				elif kind == "beetle": shots_left = [2, 11, 4][turn % 3]
				else: A.sfx.play("dash", 1.0, .5)
		STRIKE:
			if kind == "mite":
				var k := clampf(st / .46, 0, 1); pos = hop_from.lerp(hop_to, k); hop = 4.6 * 4 * k * (1 - k)
				if k >= 1:
					hop = 0; rig.squash(1); A.fx.cracks(pos, 3.0, Fx.CORAL, 1.2); A.fx.ring(pos, 3.8, Fx.PINK, .3); A.fx.puff(pos, 14, Color(.93, .92, 1.0), 7); A.sfx.play("slam", 1.0, .9); A.kick(Vector3(0, 0, .35)); A.rumble(.6, .15); _touch(2.1); row += 1
					if row < 3 and turn % 2 == 1: _leap_at(.34)
					else: row = 0; turn += 1; _rest(randf_range(1.1, 1.6))
			elif kind == "beetle":
				if shots_left <= 0 and st > .3: _rest(randf_range(1.3, 1.9))
				elif shots_left > 0 and st > [.42, .075, .20][turn % 3]:
					st = 0; shots_left -= 1; row += 1
					match turn % 3:
						0: for i in 14: _spit(aim.rotated(Vector3.UP, TAU * (i + .5 * (row % 2)) / 14), false)
						1: _spit(aim.rotated(Vector3.UP, deg_to_rad((-60 + 12 * (row - 1)) * orbit)), false); _spit(aim.rotated(Vector3.UP, deg_to_rad((-60 + 12 * (row - 1)) * orbit + 180)), false)
						2: aim = to; for a: float in [-9.0, 9.0]: _spit(aim.rotated(Vector3.UP, deg_to_rad(a)), true)
			else:
				var was := pos; pos = A.keep_on(pos, pos + aim * 15.0 * dt, 1.2, false); _shown = aim * 12; var clear: Vector3 = A.push_out(pos, r * .8); if fmod(st, .06) < dt: A.fx.puff(pos - aim, 2)
				if clear.distance_to(pos) > .02: pos = clear; A.kick(aim * .4); A.sfx.play("slam", 1.0, 1.1); A.fx.puff(pos, 14); row = 0; _rest(.8); daze(2.2); return   # into a block: that hurts it
				_touch(.35)
				if st > .85 or was.distance_to(pos) < .02:
					row += 1
					if row < 3: facing = to; _ram(.42)
					else: row = 0; _rest(1.9)
		REST:
			_turn(to, dt, 2)
			if st > .35: state = MOVE; st = 0

func _near_kit() -> Vector3: var p: Vector3 = Vector3(A.kit.pos.x, 0, A.kit.pos.z) + Vector3(A.kit.vel.x, 0, A.kit.vel.z) * .12; return A.back_on(A.push_out(pos + (p - pos).limit_length(12), r * .8), .8)
func _leap_at(t: float) -> void: hop_to = _near_kit(); _begin(t); warned = A.fx.warn_circle(hop_to, r + 2.3, (t + .40 / T.v.warn) * T.v.warn)
func _ram(t: float) -> void: _begin(t); warned = A.fx.warn_lane(pos, facing, 13.5, r * 2.1, t * T.v.warn)
func _split() -> void:
	split = true; A.sfx.play("crack", 1.0, .8); A.fx.burst(center(), 26, Fx.CORAL, 16); A.fx.bleed(center(), 24, Vector3.ZERO, 12)
	for i in 4: var a := TAU * i / 4 + .4; var p: Vector3 = A.back_on(A.push_out(pos + Vector3(cos(a), 0, sin(a)) * 2.4, .5)); A.spawn("mite", p)
func _fall_apart() -> void:
	var at := center(); A.impact(at, Color(.16, .50, 1.0)); A.slow_t = .6; A.punch = 2.0; A.kick(Vector3(.3, 0, .4)); A.rumble(1, .5); A.sfx.play("finish"); A.shots.theirs.clear(); A.fx.cracks(pos, 5.5, Fx.GOLD, 2.0); A.fx.ring(pos, 9.0, Fx.WHITE, .5)
	for i in 5: A.fx.later(.10 + i * .09, func() -> void: A.power.boom(at + Vector3(randf_range(-1.6, 1.6), randf_range(0, 1.4), randf_range(-1.2, 1.2)), 2.4, 2.0, .7))

func _begin(t: float) -> void: state = WARN; st = 0; wait_for = t * T.v.warn; aim = facing; A.sfx.play("warn", .8, LOOKS[kind][4])
func _rest(t: float) -> void: state = REST; st = 0; wait = t

func _strike(to: Vector3) -> void:
	if kind == "beetle":
		aim = to; turn += 1
		if turn % 2 == 0: shots_left = 2
		else:
			for a: float in ([-21.0, -7.0, 7.0, 21.0] if A.run_.hard() < 2 else [-28.0, -14.0, 0.0, 14.0, 28.0] if A.run_.hard() < 4 else [-35.0, -21.0, -7.0, 7.0, 21.0, 35.0]): _spit(aim.rotated(Vector3.UP, deg_to_rad(a)), false)
		vel -= aim * 1.5
	elif kind == "mite": aim = to; A.sfx.play("swing", .4, 1.5)
	else: A.sfx.play("dash", .9, .6)

func _spit(d: Vector3, diamond: bool, fast := 1.0) -> void: A.shots.foe_fire(pos + d * (r + .25), d, diamond, fast, self); A.sfx.play("foe", .8, 1.25 if diamond else 1.0, .05, .05); A.fx.star(pos + d * (r + .1) + Vector3(0, .6, 0), .55, Fx.PINK, .08); rig.jolt(-d, 1.5)

func _touch(extra: float) -> void:
	var d: Vector3 = A.kit.pos - pos; d.y = 0
	if d.length() < r + extra + .2 and A.kit.pos.y < .7: A.kit.hurt(pos)

func show_body(dt: float) -> void:
	if gone: return
	if waiting():   # drops in from above, fast
		visible = st > .44; position = pos + Vector3(0, maxf(0, 1 - (st - .44) / .16) * 9, 0)
		if visible: rig.pose(dt, Vector3.ZERO, 0, 0); if guard > 0: rig.scale = Vector3.ONE * float(BIG[kind])
		return
	position = pos + Vector3(0, hop, 0); var warn := clampf(st / maxf(wait_for, .01), 0, 1) if state == WARN else 0.0; rig.face(facing, dt, 18)
	# tumbles when thrown into the air, leans into being carried
	var tumble := 0.0
	if ball.size(): stunt += dt * float(ball.get("spin", 4.0)); tumble = stunt
	elif airborne() and light(): stunt += dt * (3.0 if vy > 0 else 5.0) * (0.0 if stunned > 0 and air_hits == 0 and vy < 2 else 1.0); tumble = stunt
	else: stunt = 0
	if spiked: tumble = 1.2
	rig.pose(dt, _shown if not airborne() else Vector3.ZERO, warn if state == WARN else .35 if dazed > 0 or tangled > 0 else 0.0, tumble)
	var c := Color.BLACK
	if state == WARN: c = Fx.PINK * (.25 + .9 * warn * warn) if fmod(st, .10) < .06 or warn < .6 else Color.BLACK
	elif state == STRIKE and not kind in ["beetle", "reed", "bell"]: c = Fx.PINK * .8
	elif dazed > 0: c = Fx.CYAN * (.35 + .35 * absf(sin(A.clock * 13 + orbit)))
	elif tangled > 0: c = Fx.CYAN * .30
	if gripped > 0 and state != WARN: c = A.power.tone(gripped_by, gripped_look) * (.35 + .20 * sin(A.clock * 21 + orbit))
	if aura:
		aura.visible = gripped > 0 and gripped_look != A.power.ICE_; var h := (r + .55) * minf(1, gripped * 3)
		if aura.visible: aura.global_transform = Transform3D(A.cam.global_basis.scaled(Vector3(h * 1.35, h * 1.35, h)), center() + A.cam.global_basis.z * (r * 1.1))
	c.a = 1; rig.tell("pulse", c); rig.eye.set_shader_parameter("color", Fx.PINK if attacking() else Color(1, .42, .10) if dazed <= 0 else Color(.2, .3, .4))
	if dazed > 0:   # its nerves are sparking
		rig.head.rotation = Vector3(.35, sin(A.clock * 5) * .35, 0); fizz -= dt
		if fizz <= 0: fizz = randf_range(.05, .14); A.fx.burst(center() + Vector3(randf() - .5, .5, randf() - .5) * r, 2, Fx.CYAN, 6, Vector3.ZERO, .045, 5)
	else: rig.head.rotation = rig.head.rotation.lerp(Vector3.ZERO, minf(1, dt * 12))
	if warded() and not bubble: bubble = MeshInstance3D.new(); bubble.mesh = A.fx._quad; var m := ShaderMaterial.new(); m.shader = Fx.SH; m.set_shader_parameter("mode", 12); m.set_shader_parameter("tint", AMBER); m.render_priority = 2; bubble.material_override = m; bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bubble)
	if bubble:
		bubble.visible = warded()
		if bubble.visible: bubble.global_transform = Transform3D(A.cam.global_basis.scaled(Vector3.ONE * (maxf(r, mid) + .45) * (1.0 + maxf(0, ping) * .8)), center() + A.cam.global_basis.z * (r + .5)); bubble.material_override.set_shader_parameter("power", 1.0 + maxf(0, ping) * 9)
	if turret: rig.scale = Vector3.ONE * 1.1
	if guard > 0: rig.scale = Vector3.ONE * float(BIG[kind])
