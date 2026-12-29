extends Control
## Hearts, pips by the hero, the move list, the hit count, the lesson and the sliders. The start screen and the options are in menu.gd. Quiet on purpose: the fight does the talking.

const T := preload("res://tune.gd"); const Fx := preload("res://fx.gd"); const Echo := preload("res://echo.gd"); const Keys := preload("res://keys.gd"); const Menu := preload("res://menu.gd"); const POTTA := preload("res://fonts/potta.ttf")
const INK := Color(.02, .04, .10); const PAPER := Color(1, .98, .95); const HEART := Color(1.0, .36, .42)
const MOVES := [["sprint", "Sprint", "Dash, then keep moving"], ["daze", "Daze", "Shoot one enemy until it sparks"], ["launch", "Launch", "Blade, Blade, Blade"], ["air", "Air combo", "Launch, then keep pressing Blade"], ["juggle", "Juggle", "Launch, then keep shooting it"], ["spike", "Spike", "Launch, then Dash and Blade"], ["guncut", "Gun-cut", "Blade, Blade, then shoot"], ["slash", "Dash slash", "Dash, and Blade during it"], ["slam", "Slam", "Hold Blade"], ["pinball", "Pinball", "Slam, then shoot what flew up"], ["meteor", "Meteor", "Dash off an edge to another island, Blade in the air"], ["return", "Bullet cut", "Blade a pink diamond as it arrives"], ["cross", "Crossfire", "Dash past an enemy and keep firing"], ["slip", "Slipstream", "Dash out of any blow at the last moment"], ["ring", "Ring-out", "Knock one off the edge"], ["nova", "Super", "Half a gold bar, then {super}"], ["dive", "Super dive", "Blade, right after you throw it"], ["style", "", ""], ["ride", "Ride", "Clear an island, then pick a way on"], ["twin", "Twin Strike", "A full gold bar, then {twin}"]]
var A
var font: FontVariation; var slant: FontVariation; var says: Array = []; var shown := 0; var bump := 0.0; var ticks := {}
var menu := true; var had := 0; var cover := false; var plain := false; var caption := ""; var panel: PanelContainer; var note: Label; var sliders := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = FontVariation.new(); font.base_font = ThemeDB.fallback_font; font.variation_embolden = .7
	slant = FontVariation.new(); slant.base_font = ThemeDB.fallback_font; slant.variation_embolden = 1.0; slant.spacing_glyph = 1
	_build_panel()

## What the key for this is called, on what you play with.
func key(id: String) -> String: return Keys.say(id, A.pad)
func tick(id: String) -> void: ticks[id] = A.real
## One quiet line at the top, for things you must know. Never for moves.
func say(words: String, under := "") -> void: says = [[words, A.real, under]]
func quiet() -> bool: return says.is_empty() or A.real - says[0][1] > 1.2 and says[0][2] == ""

func text(p: Vector2, s: String, size_: int, c := PAPER, f: Font = null, line := 4, align := 0) -> void:
	if not f: f = font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x; if align == 1: p.x -= w * .5
	if align == 2: p.x -= w
	if line > 0: draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, line, Color(INK, c.a * .75))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, c)

func _heart(c: Vector2, r: float, full: bool) -> void:
	var p := PackedVector2Array(); for i in 28: var a := TAU * i / 28; p.append(c + Vector2(16 * pow(sin(a), 3), -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a))) * r / 16)
	draw_colored_polygon(p, HEART if full else Color(.3, .26, .42)); p.append(p[0]); draw_polyline(p, INK, 4, true)

func _plate(p: Vector2, w: float, h: float, c: float) -> PackedVector2Array: return PackedVector2Array([p + Vector2(-w, -h), p + Vector2(w - c, -h), p + Vector2(w, -h + c), p + Vector2(w, h), p + Vector2(-w + c, h), p + Vector2(-w, h - c)])
func at(p: Vector3) -> Vector2: return A.cam.unproject_position(p)

func _draw() -> void:
	var z := size; var kit = A.kit
	if menu: return
	# health and marks, over whoever has been hit
	if A.twin_t < 0 and not A.echo.dancing:
		for f: Node3D in A.foes:
			if f.gone or f.waiting(): continue
			var p := at(f.pos + Vector3(0, f.r * 2.1 + .45, 0)); var w: float = 26.0 + f.r * 30
			if f.hp < f.full and f != A.boss: draw_rect(Rect2(p.x - w * .5 - 1, p.y - 1, w + 2, 5), Color(INK, .75)); draw_rect(Rect2(p.x - w * .5, p.y, w * clampf(f.hp / f.full, 0, 1), 3), Fx.CYAN if f.dazed > 0 else PAPER)
			for i in f.marks: var q := p + Vector2((i - (f.marks - 1) * .5) * 11, -13); draw_line(q + Vector2(-5, 7), q + Vector2(5, -7), Color(INK, .8), 5, true); draw_line(q + Vector2(-5, 7), q + Vector2(5, -7), Echo.HUE.lightened(.35), 2.5, true)
	# by the hero: dashes and charged shots, where your eyes already are
	if kit.state != kit.DOWN and A.twin_t < 0:
		var p := at(Vector3(kit.pos.x, 0, kit.pos.z)) + Vector2(0, 26); var n := int(A.dashes_max())
		for i in n: var q := p + Vector2((i - (n - 1) * .5) * 20, 0); var k := clampf(kit.charges - i, 0, 1); draw_rect(Rect2(q - Vector2(9, 2.5), Vector2(18, 5)), Color(INK, .7)); draw_rect(Rect2(q - Vector2(8, 1.5), Vector2(16 * k, 3)), Fx.CYAN if k >= 1 else Color(.5, .6, .75))
		if A.crit_t > 0: var c := at(Vector3(kit.pos.x, 0, kit.pos.z)); var k: float = clampf(A.crit_t / maxf(.1, float(A.T.v.crit_time)), 0, 1); draw_set_transform(c, 0, Vector2(1, .5)); draw_arc(Vector2.ZERO, 40, -PI * .5, -PI * .5 + TAU * k, 40, Color(INK, .6), 8, true); draw_arc(Vector2.ZERO, 40, -PI * .5, -PI * .5 + TAU * k, 40, Fx.GOLD, 4.5, true); draw_set_transform(Vector2.ZERO)
		for i in kit.loaded: var q := p + Vector2((i - (kit.loaded - 1) * .5) * 9, 11); draw_colored_polygon(PackedVector2Array([q + Vector2(0, -4), q + Vector2(3, 0), q + Vector2(0, 4), q + Vector2(-3, 0)]), Fx.GOLD)
	# the ways on: a sign over each, or at the edge of the screen when it is out of sight
	if A.rides.on.is_empty() and not A.cards.open:
		for e: Dictionary in A.rides.list:
			if e.kind == "stones" and A.path.stone_at(A.ground(A.kit.pos)).size(): continue   # you are on it
			var a := clampf((e.t - .2) * 4, 0, 1); var p := at(e.at + Vector3(0, 5.0 if e.kind == "zip" else 3.6, 0)); var box := Rect2(Vector2(190, 120), z - Vector2(380, 300)); var out := not box.has_point(p); var q := p.clamp(box.position, box.end); var tint: Color = TINTS[e.group]
			var name_: String = A.rides.NAMES[e.kind]; var under: String = WORDS[e.group]; if A.mode != "fight" or (e.at - A.kit.pos).length() < 6.5: under = A.rides.HOW[e.kind]
			var w := maxf(slant.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x, font.get_string_size(under, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 22) * .5 + 20
			draw_colored_polygon(_plate(q, w + 3, 35, 14), Color(tint, a)); draw_colored_polygon(_plate(q, w, 32, 12), Color(.055, .065, .155, a)); text(q + Vector2(0, -3), name_, 26, Color(PAPER, a), slant, 0, 1); text(q + Vector2(11, 20), under, 17, Color(tint.lightened(.35), a), font, 0, 1); var g := q + Vector2(11 - font.get_string_size(under, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x * .5 - 15, 14); draw_colored_polygon(PackedVector2Array([g + Vector2(0, -8), g + Vector2(6, 0), g + Vector2(0, 8), g + Vector2(-6, 0)]), Color(tint, a))
			var d := (p - q).normalized() if out else Vector2.DOWN; var r := minf((w + 16) / maxf(absf(d.x), .01), 50 / maxf(absf(d.y), .01)) + 4 + sin(A.real * 6) * 4; var m := q + d * r; draw_colored_polygon(PackedVector2Array([m + d * 13, m + d.orthogonal() * 11, m - d.orthogonal() * 11]), Color(tint, a))
	if A.rides.busy() and A.rides.t < 1.6: text(Vector2(z.x * .5, z.y - 130), {"stones": "", "pad": "Steer to catch the gems", "zip": "Dash to hop to the other cable", "ray": "Walk about, and get off at the other end"}[A.rides.on.kind], 24, Color(PAPER, minf(1, (1.6 - A.rides.t) * 3)), font, 6, 1)
	# how long the chain is
	if A.chain != shown: bump = 1.0 if A.chain > shown else 0.0; shown = A.chain
	bump = move_toward(bump, 0, .12)
	if A.chain >= 5 and A.chain_t > 0: var a := minf(1, A.chain_t * 3); var p := Vector2(z.x - 60, z.y * .36); text(p, str(A.chain), int(64 + bump * 12), Color(PAPER, a), slant, 6, 2); text(p + Vector2(0, 28), "hits", 20, Color(Fx.CYAN, a), font, 3, 2); draw_rect(Rect2(p.x - 90 * A.chain_t / 1.4, p.y + 40, 90 * A.chain_t / 1.4, 2), Color(Fx.CYAN, a))
	# top left
	if A.mode == "fight":
		_mine(); if not A.flight.busy(): _map(z)
	elif A.mode == "home":
		if not A.flight.busy(): _shop(z)
		_mine(); if not A.flight.busy(): _back(12, 116, 300, 40); text(Vector2(32, 143), "%s: visit the test island" % ("%s + D-pad down" % key("swap") if A.pad else "N"), 18, SOFT)
	elif A.lesson.on: _teach(z)
	elif not plain and A.world.look == A.world.RELIC: _back(12, 12, 440, 80); text(Vector2(32, 52), "Test island", 32, PAPER, slant); text(Vector2(32, 80), "Nothing here can hurt you. %s: back home" % ("D-pad down" if A.pad else "T"), 17, SOFT)
	elif not plain: _back(12, 12, 440, 80 if A.rides.list.size() else 146 + _to_try() * 50); text(Vector2(32, 52), "Practice", 32, PAPER, slant); text(Vector2(32, 80), "Nothing here can hurt you. Enemies come back.", 17, SOFT)
	if A.mode == "practice" and not plain and not A.lesson.on and A.rides.list.is_empty() and A.world.look != A.world.RELIC: _moves(z)
	if A.mode in ["fight", "practice", "test"] and is_instance_valid(A.boss) and not A.boss.idle: _boss(z)
	if caption != "": text(Vector2(40 if A.cards.hands.is_empty() else 100, z.y - 36), caption, 30, PAPER, slant, 5)
	if plain: return
	if A.mode == "home" or A.lesson.on and A.lesson.i < 8: _say(z); _title(z); return
	# style and meter
	var need: float = T.v.twin_need; var bw := 320.0; var b := Vector2(z.x * .5 - bw * .5, z.y - 42); var full: bool = A.meter >= need; var cost: float = T.v.nova_cost; var lit: bool = A.meter >= need * cost and cost > 0
	var teach: bool = A.mode == "practice" and not A.lesson.on; if teach: var wide := maxf(font.get_string_size(Echo.HOW[A.style], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, font.get_string_size(_keys(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x) + 52; _back(z.x * .5 - wide * .5, z.y - 118, wide, 112)
	draw_rect(Rect2(b - Vector2(1, 1), Vector2(bw + 2, 6)), Color(INK, .75)); draw_rect(Rect2(b, Vector2(bw * A.meter / need, 4)), Fx.GOLD if lit else Color(.66, .52, .40)); if full and fmod(A.real, .3) > .2: draw_rect(Rect2(b, Vector2(bw, 4)), Color.WHITE)
	if cost > .02 and cost < .98: draw_rect(Rect2(b + Vector2(bw * cost - 1.5, -4), Vector2(3, 12)), PAPER if lit else Color(.6, .6, .7))
	if not A.lesson.on: _arms(); _styles(Vector2(z.x * .5, b.y - (45 if teach else 16)))
	if teach: text(Vector2(z.x * .5, b.y - 20), Echo.HOW[A.style], 17, SOFT, font, 4, 1)
	if teach: text(Vector2(z.x * .5, b.y + 28), _keys(), 15, SOFT, font, 4, 1)
	if lit: text(Vector2(b.x - 16, b.y + 7), A.power.title() + ": " + key("super"), 18, Fx.GOLD, font, 4, 2)
	if full: text(Vector2(b.x + bw + 16, b.y + 7), "Twin Strike: " + key("twin"), 18, Fx.GOLD)
	_say(z)
	if kit.state == kit.DOWN: text(z * .5 - Vector2(0, 20), "Down", 72, PAPER, slant, 8, 1); if kit.st > .9: text(z * .5 + Vector2(0, 26), "Shoot or dash to wake up at home", 24, SOFT, font, 5, 1)
	_title(z)

## The two guns, next to their pictures.
func _arms() -> void:
	if A.cards.hands.is_empty(): return
	for i in 2: var p: Vector2 = A.cards.hand_at(i); var c: Color = [Fx.CYAN, Fx.VIOLET][i]; draw_colored_polygon(_plate(p + Vector2(26, 26), 30, 30, 8), Color(INK, .8)); draw_colored_polygon(_plate(p + Vector2(26, 26), 28, 28, 7), c); text(p + Vector2(66, 20), ["Kit", "Echo"][i], 16, c.lightened(.35), font, 4); text(p + Vector2(66, 43), Armory.LIST[A.guns[i]][0], 21, PAPER, slant, 5)
## How Echo fights. Once there are two ways, both are here, with their number.
func _styles(p: Vector2) -> void:
	var all: Array = A.ways_to_fight(); if A.mode == "practice" or A.styles.size() < 2: text(p, Echo.NAMES[A.style], 26, PAPER, slant, 5, 1); return
	var wide := -30.0; for i in all.size(): wide += slant.get_string_size("%d  %s" % [i + 1, Echo.NAMES[all[i]]], HORIZONTAL_ALIGNMENT_LEFT, -1, 26 if all[i] == A.style else 19).x + 30
	var x := p.x - wide * .5
	for i in all.size(): var on: bool = all[i] == A.style; var s := "%d  %s" % [i + 1, Echo.NAMES[all[i]]]; text(Vector2(x, p.y), s, 26 if on else 19, PAPER if on else Color(SOFT, .75), slant, 5); x += slant.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26 if on else 19).x + 30

func _say(z: Vector2) -> void:
	if says.is_empty(): return
	var long_: float = 1.8 if says[0][2] == "" else 3.6; var t: float = A.real - says[0][1]; if t > long_: says.clear(); return
	var p := Vector2(z.x * .5, (132.0 if A.boss.view()[0] < 30 else z.y * .775) if is_instance_valid(A.boss) else 84 if A.run_.guards.is_empty() or A.mode != "fight" else 122); var a := minf(1, t * 8) * (1 - smoothstep(long_ - .5, long_, t)); text(p, says[0][0], 36, Color(PAPER, a), slant, 6, 1)
	if says[0][2] != "": text(p + Vector2(0, 33), says[0][2], 24, Color(1, 1, 1, a), font, 8, 1)

const SOFT := Color(.78, .85, .95); const LIGHT := Color(.62, .95, 1.0); const MINT := Color(.30, .95, .62)
const TINTS := {"Super": Fx.CYAN, "Echo": Fx.VIOLET, "Blade": Fx.GOLD, "Moves": Color(.62, .90, 1.0), "Body": HEART, "Gems": Fx.GOLD, "Light": LIGHT, "Heal": MINT, "Gate": Color(1.0, .62, .30), "Gun": Color(.80, .90, 1.0), "Volt": Family.COLOR.Volt, "Tide": Family.COLOR.Tide, "Bloom": Family.COLOR.Bloom, "Nova": Family.COLOR.Nova, "Swift": Family.COLOR.Swift, "Twin": Family.COLOR.Twin}
const Family := preload("res://family.gd"); const Armory := preload("res://armory.gd")
const WORDS := {"Super": "Super card", "Echo": "Echo card", "Blade": "Blade card", "Gun": "A new gun", "Volt": "Volt card: lightning", "Tide": "Tide card: water", "Bloom": "Bloom card: flowers", "Nova": "Nova card: blasts", "Swift": "Swift card: speed", "Twin": "Twin card: more Echo", "Moves": "Dash, blade or gun card", "Body": "Heart or gold card", "Gems": "Chest of gems", "Light": "Chest with Light", "Heal": "Hearts and a flask", "Gate": "The way out, guarded"}
var pops := {"gem": 0.0, "light": 0.0}; var shake := 0.0
func bump_(what: String) -> void: pops[what] = 1.0

func _icon(what: String, c: Vector2, r: float, a := 1.0) -> void:
	match what:
		"gem": var p := PackedVector2Array([c + Vector2(0, -r * 1.25), c + Vector2(r * .85, -r * .2), c + Vector2(0, r * 1.25), c + Vector2(-r * .85, -r * .2)]); draw_colored_polygon(p, Color(Fx.GOLD, a)); draw_colored_polygon(PackedVector2Array([p[0], p[1], c + Vector2(0, -r * .1)]), Color(1, .95, .72, a)); p.append(p[0]); draw_polyline(p, Color(INK, a), 2.5, true)
		"light":
			var p := PackedVector2Array(); for i in 8: p.append(c + Vector2.from_angle(TAU * i / 8 - PI * .5) * (r * 1.35 if i % 2 == 0 else r * .48))
			draw_colored_polygon(p, Color(LIGHT, a)); p.append(p[0]); draw_polyline(p, Color(INK, a), 2.5, true); draw_circle(c, r * .34, Color(1, 1, 1, a))
## A flask. k: how full it is.
func _bottle(c: Vector2, r: float, k: float) -> void:
	var body := PackedVector2Array([c + Vector2(-r * .32, -r * .45), c + Vector2(-r * .78, r * .25), c + Vector2(-r * .62, r * .95), c + Vector2(r * .62, r * .95), c + Vector2(r * .78, r * .25), c + Vector2(r * .32, -r * .45)]); draw_colored_polygon(body, MINT if k > .5 else Color(.24, .28, .44))
	if k > .5: draw_colored_polygon(PackedVector2Array([c + Vector2(-r * .50, r * .15), c + Vector2(-r * .20, -r * .25), c + Vector2(-r * .10, r * .7), c + Vector2(-r * .46, r * .7)]), Color(.80, 1, .90))
	var l := body.duplicate(); l.append(body[0]); draw_polyline(l, INK, 3, true); draw_rect(Rect2(c + Vector2(-r * .34, -r * 1.02), Vector2(r * .68, r * .56)), INK); draw_rect(Rect2(c + Vector2(-r * .24, -r * .92), Vector2(r * .48, r * .36)), Color(1, .72, .24) if k > .5 else Color(.5, .45, .5))

## Many hearts move closer together. _corner: where the plate in the corner ends.
func _gap() -> float: return clampf(300.0 / A.hearts_max(), 28, 44)
func _corner() -> float: return 12 + maxf(276, 44 + A.hearts_max() * _gap() + A.purse.flasks() * 36)
## Top left: hearts, flasks, and what you carry.
func _mine() -> void:
	if A.flight.quick and A.flight.phase == "up": return   # on the way from one place to the other: neither the old numbers nor the new
	var kit = A.kit; var many: int = A.hearts_max(); var flasks: int = A.purse.flasks(); var gap := _gap(); var x := 52.0 + many * gap; _back(12, 12, _corner() - 12, 96)
	for i in many: _heart(Vector2(26 + gap * .5 + i * gap, 46), minf(16, gap * .37), i < kit.hearts)
	for i in flasks: _bottle(Vector2(x + i * 36, 44), 17, 1.0 if i < kit.flasks else 0.0)
	for q: String in pops: pops[q] = move_toward(pops[q], 0, .09)
	_icon("gem", Vector2(44, 88), 9.0 + 4 * pops.gem); text(Vector2(62, 96), str(A.purse.gems), 22, PAPER); _icon("light", Vector2(146, 88), 9.0 + 4 * pops.light); text(Vector2(166, 96), str(A.purse.light), 22, LIGHT.lightened(.4))
	if kit.drink > 0: var p := at(kit.pos + Vector3(0, 2.6, 0)); draw_arc(p, 17, -PI * .5, -PI * .5 + TAU, 32, Color(INK, .7), 8, true); draw_arc(p, 17, -PI * .5, -PI * .5 + TAU * (1.0 - kit.drink / kit.DRINK), 32, MINT, 5, true)

## Top right: the level, from where you landed to the way out.
func _map(z: Vector2) -> void:
	if A.run_.plan.is_empty(): return
	var r = A.run_; var w := 232.0; var h := 176.0; var o := Vector2(z.x - 12 - w, 12); _back(o.x, o.y, w, h); text(o + Vector2(w - 20, 32), A.world.LOOKS[A.world.look].name, 22, PAPER, slant, 4, 2); text(o + Vector2(w - 20, 54), "Level %d of 6" % r.n, 16, SOFT, font, 4, 2); var spot := func(q: Dictionary) -> Vector2: return o + Vector2(w * .5 + q.at.x * 2.0, h - 20 - q.row * 23.0)
	for l: Dictionary in r.plan.links: var used: bool = l.a in r.seen and l.b in r.seen; draw_line(spot.call(r.plan.nodes[l.a]), spot.call(r.plan.nodes[l.b]), Color(PAPER, .85) if used else Color(.55, .60, .80, .45), 3 if used else 2, true)
	for q: Dictionary in r.plan.nodes:
		var p: Vector2 = spot.call(q); var been: bool = q.i in r.seen; var here: bool = q.i == r.at
		if here: draw_circle(p, 9 + sin(A.real * 5) * 1.5, Color(Fx.CYAN, .45))
		match "gate" if q.kind == "gate" else "start" if q.kind == "start" else String(q.prize):
			"gate": draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(8, 5), p + Vector2(-8, 5)]), Color(1.0, .62, .30) if not been else PAPER)
			"gems": _icon("gem", p, 5.5, .45 if been and not here else 1.0)
			"light": _icon("light", p, 6.0, .45 if been and not here else 1.0)
			"heal": draw_rect(Rect2(p - Vector2(6, 2.2), Vector2(12, 4.4)), Color(MINT, .45 if been and not here else 1.0)); draw_rect(Rect2(p - Vector2(2.2, 6), Vector2(4.4, 12)), Color(MINT, .45 if been and not here else 1.0))
			"gun": var c := Color(.80, .90, 1.0, .45 if been and not here else 1.0); draw_rect(Rect2(p + Vector2(-7, -5), Vector2(14, 5)), c); draw_rect(Rect2(p + Vector2(-6, -1), Vector2(4.5, 8)), c)
			"card": draw_rect(Rect2(p - Vector2(4.5, 6.5), Vector2(9, 13)), Color(Fx.CYAN, .45 if been and not here else 1.0)); draw_rect(Rect2(p - Vector2(2.5, 4.5), Vector2(5, 5)), Color(INK, .6))
			_: draw_circle(p, 4, Color(PAPER, .6))
	if r.phase == "fight" and A.wave > 0 and r.guards.is_empty(): text(o + Vector2(20, h - 14), "Wave %d of %d" % [mini(A.wave, r.node().waves.size()), r.node().waves.size()], 16, SOFT)

## The boss: its name, and one long bar in a gold frame that fills up when it roars.
## Is the beast between you and the camera?
func covered() -> bool:
	var b: Node3D = A.boss; if not is_instance_valid(b) or b.gone or not b.visible or b.pos.y > 1.5 or b.act == "dying" or A.twin_t >= 0: return false
	var p: Vector3 = A.kit.pos + Vector3(0, .8, 0); var to: Vector3 = A.cam.global_basis.z
	for q: Array in b.covers():
		var d: Vector3 = q[0] - p; var t := d.dot(to); if t > .3 and (d - to * t).length() < float(q[1]): return true
	return false
var _seen := 0.0
## Then a mark shows where you are.
func _find_me() -> void:
	_seen = move_toward(_seen, 1.0 if covered() and A.kit.state != A.kit.DOWN else 0.0, .12); if _seen <= 0: return
	var p := at(A.kit.pos + Vector3(0, .85, 0)); var r := 25.0 + 9.0 * (1 - _seen); var c := Color(.25, .88, 1.0, _seen); var ink_ := Color(INK, _seen * .9); var a: Vector3 = A.kit.aim; var e := (at(A.kit.pos + a * 2.0 + Vector3(0, .85, 0)) - p).normalized()
	draw_circle(p, r, Color(INK, _seen * .62)); draw_arc(p, r, 0, TAU, 36, ink_, 11, true); draw_arc(p, r, 0, TAU, 36, c, 5.0, true); draw_circle(p, 5.5, Color(1, 1, 1, _seen)); var tip := PackedVector2Array([p + e * (r + 17), p + e * (r + 3) + e.orthogonal() * 10, p + e * (r + 3) - e.orthogonal() * 10]); var big := PackedVector2Array([p + e * (r + 24), p + e * r + e.orthogonal() * 15, p + e * r - e.orthogonal() * 15]); draw_colored_polygon(big, ink_); draw_colored_polygon(tip, c)

func _boss(z: Vector2) -> void:
	_find_me()
	var b: Node3D = A.boss; var k: float = b.shown; if k <= 0 or A.cards.open: return
	var w := minf(760, z.x - 2 * maxf(310 if A.mode != "practice" else 490, _corner() + 12)); var c := Vector2(z.x * .5, 78); var gold := Color(1.0, .74, .34, k); var deep := Color(.52, .28, .13, k); var hp_: float = clampf(b.hp / b.full, 0, 1) * smoothstep(.2, 1, k); b.bar = lerpf(b.bar, hp_, .06) if b.bar > hp_ else hp_; var h := 11.0; var x := c.x - w * .5
	text(Vector2(c.x, 48), b.TITLES[b.kind].to_upper(), 33, Color(PAPER, k), slant, 9, 1); var tw := slant.get_string_size(b.TITLES[b.kind].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 33).x * .5 + 26
	for s: float in [-1, 1]: _gem_(Vector2(c.x + s * tw, 37), 8, Color(INK, k)); _gem_(Vector2(c.x + s * tw, 37), 5.5, gold); draw_line(Vector2(c.x + s * (tw + 14), 37), Vector2(c.x + s * (tw + 58), 37), Color(INK, k * .8), 5); draw_line(Vector2(c.x + s * (tw + 14), 37), Vector2(c.x + s * (tw + 56), 37), gold, 2)
	var bar := func(l: float, r: float, up: float, tip: float) -> PackedVector2Array: return PackedVector2Array([Vector2(l - tip, c.y), Vector2(l, c.y - up), Vector2(r, c.y - up), Vector2(r + tip, c.y), Vector2(r, c.y + up), Vector2(l, c.y + up)])
	draw_colored_polygon(bar.call(x - 4, x + w + 4, h + 7, 26), Color(INK, k * .92)); draw_colored_polygon(bar.call(x - 3, x + w + 3, h + 4.5, 21), deep); draw_colored_polygon(bar.call(x - 3, x + w + 3, h + 2.5, 18), gold); draw_colored_polygon(bar.call(x, x + w, h - .5, 12), Color(.13, .04, .15, k))
	var fill := func(f: float, col: Color, up: float) -> void: if f > .002: draw_colored_polygon(PackedVector2Array([Vector2(x - 9, c.y), Vector2(x, c.y - up), Vector2(x + maxf(w * f, 6) - 3, c.y - up), Vector2(x + maxf(w * f, 6) + 3, c.y + up), Vector2(x, c.y + up)]), col)
	fill.call(b.bar, Color(1, .93, .82, k * .9), h - 2); fill.call(hp_, Color(.93, .13, .44, k), h - 2); if hp_ > .02: draw_rect(Rect2(x + 2, c.y - h + 3.5, w * hp_ - 8, 4), Color(1, .62, .76, k * .8))
	for q in range(1, 10): if q != 5: draw_rect(Rect2(x + w * q / 10 - 1, c.y - h + 2, 2, h * 2 - 4), Color(INK, k * .28))
	_gem_(c, 23, Color(INK, k)); _gem_(c, 20, gold); _gem_(c, 14, Color(.13, .04, .15, k)); _gem_(c, 11, Color(.93, .13, .44, k) if not b.angry else Color(.62, .88, 1.0, k)); _gem_(c + Vector2(-2.5, -3), 4, Color(1, 1, 1, k * .8))
func _gem_(p: Vector2, r: float, c: Color) -> void: draw_colored_polygon(PackedVector2Array([p + Vector2(-r, 0), p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r)]), c)

## Where you have come to, large, as the clouds part.
func _title(z: Vector2) -> void:
	var f = A.flight; if f.title == "" or A.cards.open or not (f.phase in ["hidden", "down"] or f.phase == "" and f.shown > 0): return
	var a := clampf(f.shown * 1.2, 0, 1) if f.phase == "" else clampf(f.t * 4, 0, 1) if f.phase == "hidden" else 1.0; var y := z.y * .30
	text(Vector2(z.x * .5, y), f.title, 84, Color(PAPER, a), slant, 14, 1); text(Vector2(z.x * .5, y + 44), f.under, 26, Color(PAPER, a), font, 7, 1)

## Home: prices over everything, what people say, and what the thing in front of you does.
func _shop(z: Vector2) -> void:
	var h = A.roost; var use := key("use"); shake = move_toward(shake, 0, .05); var wob := Vector2(sin(A.real * 60) * 7 * shake, 0)
	for g: Dictionary in h.goods:
		var p := at(g.at + Vector3(0, 2.75, 0)); if not _free(p, 40): continue
		if g.done: if g.pay == "light": text(p, "Yours", 18, MINT, font, 5, 1)
		if g.done: continue
		var left: int = A.purse.left(g.id) if g.pay == "light" else A.purse.price(g.id); var s := str(left); var can: bool = g.pay == "light" or A.purse.gems >= left; var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x; _icon("light" if g.pay == "light" else "gem", p + Vector2(-w * .5 - 4, -8), 9); text(p + Vector2(-w * .5 + 12, 0), s, 24, PAPER if can else Color(.72, .70, .82), font, 6)
		if g.pay == "light": var full: float = h.info(g)[2]; var k := 1.0 - left / full; if k > 0: draw_rect(Rect2(p + Vector2(-32, 7), Vector2(64, 7)), Color(INK, .85)); draw_rect(Rect2(p + Vector2(-30, 9), Vector2(60 * k, 3)), LIGHT)
	_next_level(at(Vector3(0, 6.6, 0)))
	if h.talk.size(): var p := at(h.talk.at + Vector3(0, 3.5, 0)); _bubble(p, h.talk.name, h.talk.line.replace("Press E", "Press " + use))
	if h.focus.size():
		var g: Dictionary = h.focus; var name_: String; var what: String; var how := ""; var tint := LIGHT
		var q: Array = h.info(g); name_ = q[0]; what = q[1]; tint = LIGHT if g.pay == "light" else Fx.GOLD
		if g.done: how = "Yours for good" if g.pay == "light" else "Sold out"
		elif g.pay == "light": how = "Hold %s to put Light in. What you put in stays, even if you go down." % use if A.purse.light > 0 else "You carry no Light. Guards drop it."
		else: how = "Press %s to buy, for this run" % use if A.purse.gems >= A.purse.price(g.id) else "You need %d more gems" % (A.purse.price(g.id) - A.purse.gems)
		var w := 0.0
		for s: Array in [[slant, name_, 30], [font, what, 21], [font, how, 18]]: w = maxf(w, (s[0] as Font).get_string_size(s[1], HORIZONTAL_ALIGNMENT_LEFT, -1, s[2]).x)
		w += 72; var o := Vector2(z.x * .5, z.y - 150) + wob; draw_colored_polygon(_plate(o, w * .5 + 3, 61, 18), tint); draw_colored_polygon(_plate(o, w * .5, 58, 16), Color(.055, .065, .155)); text(o + Vector2(0, -20), name_, 30, PAPER, slant, 0, 1); text(o + Vector2(0, 11), what, 21, Color(.86, .90, .98), font, 0, 1); text(o + Vector2(0, 40), how, 18, tint.lightened(.2), font, 0, 1)

## Is this spot clear of the plate in the corner, and on the screen?
func _free(p: Vector2, w: float) -> bool: return p.x > w * .5 and p.x < size.x - w * .5 and not (p.y < 130 and p.x - w * .5 < _corner() + 22)

## Over the compass: where it takes you, and how far along you are. The big dots are the big fights.
func _next_level(c: Vector2) -> void:
	var next: int = A.run_.n + 1 if A.run_.on else 1
	if not _free(c, 190): return
	text(c, "Level %d" % next, 30, PAPER, slant, 7, 1); text(c + Vector2(0, 24), "Stand here to jump" if next > 1 else "Stand here to begin a run", 18, SOFT, font, 5, 1)
	for i in 6: var q := c + Vector2((i - 2.5) * 26 + (-8 if i < 3 else 8 if i > 4 else 0), 42); var big: bool = i in [2, 4, 5]; draw_circle(q, 8 if big else 6, INK); draw_circle(q, 6 if big else 4, Fx.CYAN if i < next - 1 else PAPER if i == next - 1 else Color(.45, .48, .66))
	if A.purse.runs > 0 and next == 1: text(c + Vector2(0, 72), "Runs: %d.  Furthest: level %d of 6.%s" % [A.purse.runs, A.purse.best, "  Won: %d." % A.purse.wins if A.purse.wins else ""], 16, SOFT, font, 5, 1)

func _bubble(p: Vector2, name_: String, line: String) -> void:
	var w := maxf(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x, slant.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x) + 44; p.x = clampf(p.x, w * .5 + 16, size.x - w * .5 - 16); p.y = maxf(p.y, 150)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-11, 26), p + Vector2(11, 26), p + Vector2(0, 44)]), PAPER); draw_colored_polygon(_plate(p, w * .5, 31, 12), PAPER); text(p + Vector2(-w * .5 + 20, -7), name_, 18, Color(.75, .22, .38), slant, 0); text(p + Vector2(-w * .5 + 20, 18), line, 19, Color(.12, .11, .24), font, 0)

## A dark cut-corner plate, so words can be read on any ground.
func _back(x: float, y: float, w: float, h: float) -> void: draw_colored_polygon(_plate(Vector2(x + w * .5, y + h * .5), w * .5, h * .5, 16), Color(.055, .065, .155, .66))

## How many rows the list of moves has now.
func _to_try() -> int: var fresh_ := MOVES.filter(func(m: Array) -> bool: return ticks.has(m[0]) and A.real - ticks[m[0]] < 1.6).size(); return maxi(0, mini(4, MOVES.size() - ticks.size())) + fresh_

func _keys() -> String:
	if A.world.look == A.world.RELIC: return "D-pad: left and right change style, up changes guns, down goes home.  Start: menu.  Back: sliders" if A.pad else "1 to 6: style     G: guns     V: super     T: go home     Tab: sliders     Esc: menu"
	return "D-pad: left and right change style, up changes guns, down goes home.  %s: next enemy.  Start: menu.  Back: sliders" % key("flask") if A.pad else "1 to 6: style     G: guns     " + "V: super     C: rides     B: next enemy     T: go home" + "     Tab: sliders     Esc: menu"

## Practice shows the next few moves to learn. The whole list is in the menu.
func _moves(_z: Vector2) -> void:
	var rows: Array = []; var known := 0; var left := 0
	for m: Array in MOVES:
		if ticks.has(m[0]):
			known += 1
			if A.real - ticks[m[0]] < 1.6: rows.append([m, true])
		elif left < 4: left += 1; rows.append([m, false])
	if rows.is_empty(): text(Vector2(32, 116), "You know every move. Press T and go home.", 19, Fx.GOLD); return
	text(Vector2(32, 122), "Moves to try, %d of %d done" % [known, MOVES.size()], 16, SOFT); var y := 154.0
	for q: Array in rows: var m := _move(q[0]); text(Vector2(32, y), m[0], 20, Color(.45, 1, .8) if q[1] else PAPER); text(Vector2(32, y + 21), m[1] if not q[1] else "Done", 16, Fx.CYAN.lightened(.4) if not q[1] else Color(.45, 1, .8)); y += 50

func _move(m: Array) -> Array:
	if m[0] != "style": return [m[1], (m[2] as String).replace("{super}", key("super")).replace("{twin}", key("twin"))]
	return [Echo.FINISH[A.style], {"cross": "Swap while Echo is out", "dance": "Mark a few with cuts, then Swap", "bounce": "Shoot Echo", "thread": "Catch a few in the wire, then Swap", "encore": "Swap", "tag": "Cut the lifted enemy on your turn, then Swap"}[A.style]]

func toggle_panel() -> void:
	menu = false; panel.visible = not panel.visible; A.paused = panel.visible; A.tapped.clear()
	if panel.visible: had = A.hearts_max()
	elif A.kit.state != A.kit.DOWN: A.kit.hearts = clampi(A.kit.hearts + A.hearts_max() - had, 1, A.hearts_max())   # moved the hearts slider: you feel it at once
	if not panel.visible: T.save(); A.prefs.from_sliders(); return
	note.text = "The game waits while this is open. " + ("Changes are kept." if OS.is_userfs_persistent() else "Changes last until you close the page, so copy the ones you like.")
	if A.pad: (sliders.values()[0] as HSlider).grab_focus()

func _build_panel() -> void:
	panel = PanelContainer.new(); panel.visible = false; add_child(panel); panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE); panel.offset_left = -560; panel.offset_top = 16; panel.offset_bottom = -16; panel.offset_right = -16
	var s := StyleBoxFlat.new(); s.bg_color = Color(.05, .08, .16, .97); s.set_corner_radius_all(14); s.set_content_margin_all(20); panel.add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new(); panel.add_child(v); var head := HBoxContainer.new(); v.add_child(head); var title := Label.new(); title.text = "Feel"; title.add_theme_font_override("font", font); title.add_theme_font_size_override("font_size", 34); title.size_flags_horizontal = SIZE_EXPAND_FILL; head.add_child(title)
	for b: Array in [["Copy changes", _copy], ["Reset all", _reset], ["Close", toggle_panel]]: var n := Button.new(); n.text = b[0]; n.add_theme_font_size_override("font_size", 19); n.custom_minimum_size = Vector2(0, 44); n.pressed.connect(b[1]); head.add_child(n)
	note = Label.new(); note.add_theme_font_size_override("font_size", 17); note.modulate = Color(.8, .78, .95); note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(note)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = SIZE_EXPAND_FILL; sc.follow_focus = true; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc); var list := VBoxContainer.new(); list.size_flags_horizontal = SIZE_EXPAND_FILL; sc.add_child(list)
	for g: String in T.GROUPS:
		var h := Label.new(); h.text = g; h.add_theme_font_override("font", font); h.add_theme_font_size_override("font_size", 24); h.modulate = Color(.5, .95, 1); list.add_child(h)
		for r: Array in T.GROUPS[g]:
			var row := HBoxContainer.new(); list.add_child(row); var l := Label.new(); l.text = r[1]; l.add_theme_font_size_override("font_size", 18); l.custom_minimum_size.x = 262; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; row.add_child(l)
			var n := HSlider.new(); n.min_value = r[3]; n.max_value = r[4]; n.step = r[5]; n.value = T.v[r[0]]; n.size_flags_horizontal = SIZE_EXPAND_FILL; n.size_flags_vertical = SIZE_SHRINK_CENTER; n.custom_minimum_size.y = 30; row.add_child(n); sliders[r[0]] = n
			var num := Label.new(); num.add_theme_font_size_override("font_size", 18); num.custom_minimum_size.x = 58; num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; row.add_child(num); var key: String = r[0]; var first := float(r[2])
			var show_ := func(x: float) -> void: T.v[key] = x; num.text = String.num(x, 2); num.modulate = Color(1, .8, .35) if not is_equal_approx(x, first) else Color.WHITE
			n.value_changed.connect(show_); show_.call(n.value)

## The lesson: one thing to do, with the keys drawn as keys. It stands where the eye goes first, and never over the fight.
var _on := 0.0; var _step := -1
func _teach(z: Vector2) -> void:
	var L = A.lesson; if A.flight.busy() or A.flight.shown > .15 and A.flight.title != "": _on = 0; return   # first where you are, then what to do
	if _step != L.i: _step = L.i; _on = 0
	_on = minf(1, _on + .05); var q: Array = L.STEPS[L.i]; var k := 1.0 - pow(1.0 - _on, 3); var gold: Color = Fx.GOLD if not L.done else Color(.45, 1, .8); var parts: Array = []; var w := 0.0
	for s: String in (q[2] as String).split("{"):
		var cut := s.find("}")
		if cut >= 0:
			var id := s.left(cut); var names: Array = [key(id)] if not id in ["walk", "aim"] else ["Right stick" if A.pad else "Mouse"] if id == "aim" else ["Left stick"] if A.pad else ["up", "left", "down", "right"].map(func(d: String) -> String: return key(d))
			for n: String in names: var c := maxf(38, font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 38 * .62) + 8; parts.append([true, n, c]); w += c
			s = s.substr(cut + 1)
		if s != "": var c := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x + 4; parts.append([false, s, c]); w += c
	var wide := maxf(maxf(w, font.get_string_size(q[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x), 360) + 76; var o := Vector2(z.x * .5, 96 - 24 * (1 - k)); draw_colored_polygon(_plate(o, wide * .5, 74, 20), Color(.055, .045, .15, .88 * k))
	text(o + Vector2(0, -32), q[1] if not L.done else q[1] + "!", 32, Color(gold, k), POTTA, 7, 1); var x := o.x - w * .5 + 4
	for p: Array in parts:
		if p[0]: Menu.cap(self, font, Vector2(x, o.y - 16), p[1], 38, PAPER, INK, k)
		else: text(Vector2(x, o.y + 12), p[1], 27, Color(PAPER, k), font, 5)
		x += p[2]
	if q[3] != "": text(o + Vector2(0, 47), q[3], 19, Color(SOFT, k), font, 5, 1)
	for i in L.STEPS.size(): var c := o + Vector2((i - (L.STEPS.size() - 1) * .5) * 20, 74); _gem_(c, 8, Color(INK, k)); _gem_(c, 5.5, Color(Fx.CYAN if i < L.i or i == L.i and L.done else PAPER if i == L.i else Color(.42, .42, .62), k))
	if not L.done and L.far() > 0: var bar := wide * .5 - 40; draw_rect(Rect2(o.x - bar, o.y + 58, bar * 2 * clampf(L.far(), 0, 1), 4), Color(Fx.CYAN, k))
	if L.now() in ["flask", "super", "twin"]: _mine()
	if L.now() == "leap": var p := at(L.goal + Vector3(0, 2.6, 0)).clamp(Vector2(70, 230), z - Vector2(70, 90)); var d := (at(L.goal) - p).normalized(); var m := p + d * sin(A.real * 6) * 5; draw_colored_polygon(PackedVector2Array([m + d * 26, m + d.orthogonal() * 22, m - d.orthogonal() * 22]), INK); draw_colored_polygon(PackedVector2Array([m + d * 19, m + d.orthogonal() * 15 + d * 3, m - d.orthogonal() * 15 + d * 3]), Fx.CYAN)
	if not plain: var skip := "Start" if A.pad else "Esc"; var at_ := Vector2(28, z.y - 52); text(at_ + Vector2(Menu.cap(self, font, at_, skip, 28, Color(.80, .82, .92), INK, .9 * k) + 12, 21), "Skip the lesson", 18, Color(SOFT, k), font, 5)

func _reset() -> void:
	var f := T.fresh()
	for k: String in sliders: sliders[k].value = f[k]
	note.text = "Everything is back to its start value."
## In a browser the page shows the text in a box, because a browser can refuse a copy without telling the game.
func _copy() -> void:
	if OS.has_feature("web"): JavaScriptBridge.get_interface("window").giveText(T.changed()); return
	DisplayServer.clipboard_set(T.changed()); note.text = "Copied. Paste it in the chat to make these the new defaults.\n" + T.changed()
