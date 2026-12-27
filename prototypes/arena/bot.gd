extends RefCounted
## Plays the fight on purpose: closes in, cuts, marks, swaps, and spends the gold bar. Used by the showreel and by the long-play checks.

var A; var next := 0.0; var way := 1.0; var press := 0.0; var save := false

func think(dt: float) -> Dictionary:
	var f: Node3D = A.closest(A.kit.pos, 99); var w := {"fire": false}; next -= dt; press -= dt
	if not f: return w
	var d: Vector3 = f.pos - A.kit.pos; d.y = 0; w.at = f.pos; var marks := 0
	for o: Node3D in A.foes: if o.marks > 0 and not o.gone: marks += 1
	w.move = (d.normalized() + d.normalized().cross(Vector3.UP) * way * (.4 if d.length() > 4 else 1.4)).normalized() * (1.0 if d.length() > 1.5 else .3)
	if A.twin_ready() and A.foes.size() > 4: w.twin_p = 1; save = false
	elif not save and A.blaze_ready() and A.near(f.pos, 4).size() >= 3: w.blaze_p = 1; save = true   # one Foxfire, then save up for a Twin Strike
	elif A.kit.state == A.kit.BLAZE and A.kit.thrown and way > 0: w.blade_p = 1
	elif marks >= mini(4, A.foes.size()) and not A.echo.dancing: w.swap_p = 1
	elif next <= 0 and (d.length() > 3.5 or f.attacking()): next = randf_range(.45, .8); way = -way; w.dash_p = 1; w.blade_p = 1; w.move = d.normalized()
	elif d.length() < 4.6 and press <= 0: press = .15; w.blade_p = 1
	elif d.length() >= 4.0: w.fire = true
	return w
