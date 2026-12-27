extends RefCounted
## Plays the fight on purpose: closes in, cuts, marks, swaps, and spends the gold bar. Used by the showreel and by the long-play checks.

var A; var next := 0.0; var way := 1.0; var press := 0.0; var save := false

## Nobody left: walk to a way on, and use it.
func _travel(w: Dictionary) -> Dictionary:
	var R = A.rides; var k = A.kit; var to := Vector3.ZERO
	if R.list.is_empty(): return w
	if R.on.is_empty():
		var e: Dictionary = R.list[0] if pick < 0 else R.list[mini(pick, R.list.size() - 1)]; to = e.at - k.pos; to.y = 0
		if e.kind == "ray":
			var d: Vector3 = e.pos + e.v * .30 - k.pos; d.y = 0
			if to.length() < 1.2 and d.length() < 8.2 and e.t > 2.4 and k.charges >= 1 and k.state == k.FREE and next <= 0: next = .6; w.dash_p = 1; w.move = d.normalized(); w.at = k.pos + d; return w
			if to.length() < .7: return w
	elif R.on.kind == "ray":
		if R.on.phase != "dock": w.move = R.side * sin(A.real * 2.1) * .5; return w
		to = R.on.dir
	else:   # after the gems
		for g: Array in R.gems:
			var d: Vector3 = g[1] - k.pos
			if d.dot(R.on.dir) > 2.0: w.move = R.side * clampf(d.dot(R.side) * .9, -1, 1); break
		return w
	w.move = to.normalized(); w.at = k.pos + to; return w
var pick := -1

func think(dt: float) -> Dictionary:
	var f: Node3D = A.closest(A.kit.pos, 99); var w := {"fire": false}; next -= dt; press -= dt
	if A.cards.open: if A.cards.t > .9: w.fire_p = 1
	if A.cards.open: return w
	if not f: return _travel(w)
	var d: Vector3 = f.pos - A.kit.pos; d.y = 0; w.at = f.pos; var marks := 0
	for o: Node3D in A.foes: if o.marks > 0 and not o.gone: marks += 1
	w.move = (d.normalized() + d.normalized().cross(Vector3.UP) * way * (.4 if d.length() > 4 else 1.4)).normalized() * (1.0 if d.length() > 1.5 else .3)
	if A.twin_ready() and A.foes.size() > 4: w.twin_p = 1; save = false
	elif not save and A.nova_ready() and A.near(f.pos, 4).size() >= 3: w.nova_p = 1; save = true   # one super, then save up for a Twin Strike
	elif A.kit.state == A.kit.NOVA and A.kit.thrown and way > 0: w.blade_p = 1
	elif marks >= mini(4, A.foes.size()) and not A.echo.dancing: w.swap_p = 1
	elif next <= 0 and (d.length() > 3.5 or f.attacking()): next = randf_range(.45, .8); way = -way; w.dash_p = 1; w.blade_p = 1; w.move = d.normalized()
	elif d.length() < 4.6 and press <= 0: press = .15; w.blade_p = 1
	elif d.length() >= 4.0: w.fire = true
	return w
