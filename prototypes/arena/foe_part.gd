extends "res://foe.gd"
## One piece of a boss you can hit: a claw, its hips, the core, a crystal. It has no mind of its own. What it takes, the boss hears about.

var boss: Node3D; var part := ""; var on := false; var n := 0; var age := 0.0

func setup_part(arena, boss_: Node3D, part_: String, n_: int, r_: float, mid_: float) -> void:
	A = arena; boss = boss_; part = part_; n = n_; kind = "part"; guard = 1.0; r = r_; mid = mid_; give = 0.0; dry = true; state = MOVE; pos = boss.pos; home = pos; rig = Rig.new(); rig.body = rig; add_child(rig)

func waiting() -> bool: return not on
func waiting_no_more() -> void: pass
func attacking() -> bool: return false
func light() -> bool: return false
func up() -> bool: return false
func hurt(dmg: float, how: String, from: Vector3, who: String) -> bool: return boss.struck(self, dmg, how, from, who) if on and not gone else false
## Where Echo stands to hit it from the other side. The beast is behind it, so that is off to one side, never straight through.
func flank(from: Vector3, swing: float) -> Vector3:
	if part != "core": return super(from, swing)
	var f: Vector3 = boss.facing; var d := from - pos; d.y = 0; var a := f.signed_angle_to(d.normalized(), Vector3.UP) if d.length() > .1 else 0.0
	return pos + f.rotated(Vector3.UP, clampf(a - deg_to_rad(100) * (1.0 if a >= 0 else -1.0) + swing * .12, -1.1, 1.1)) * (r + 2.6)
func step(dt: float) -> void:
	age += dt; mark_t -= dt; tangled = maxf(0, tangled - dt); stunned = 0; vel = Vector3.ZERO; if mark_t <= 0: marks = 0
func show_body(_dt: float) -> void: pass
func push(_v: Vector3) -> void: pass
func fling(_v: Vector3) -> void: pass
func launch(_v: float) -> bool: return false
func hang(_t: float) -> void: pass
func lift() -> void: pass
func spike(_land: Vector3, _dmg := 80.0) -> void: pass
func stun(_t: float) -> void: pass
func daze(_t: float) -> void: pass
func crack() -> void: pass
func die(_dir: Vector3, _how: String, _who := "kit") -> void: pass
func grip(t: float, who := "kit", l := 0) -> void: boss.grip(t, who, l)
