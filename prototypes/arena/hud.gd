extends Control
## Hearts, pips by the hero, the move list, the hit count, the start screen and the sliders. Quiet on purpose: the fight does the talking.

const T := preload("res://tune.gd"); const Fx := preload("res://fx.gd"); const Echo := preload("res://echo.gd")
const INK := Color(.02, .04, .10); const PAPER := Color(1, .98, .95); const HEART := Color(1.0, .36, .42)
const MOVES := [["daze", "Daze", "Shoot one enemy until it sparks"], ["launch", "Launch", "Blade, Blade, Blade"], ["air", "Air combo", "Launch, then keep pressing Blade"], ["juggle", "Juggle", "Launch, then hold Fire on it"], ["spike", "Spike", "Launch, then Dash and Blade"], ["guncut", "Gun-cut", "Blade, Blade, then tap Fire"], ["slash", "Dash slash", "Dash, and Blade during it"], ["slam", "Slam", "Hold Blade"], ["pinball", "Pinball", "Slam, then Fire at what flew up"], ["meteor", "Meteor", "Dash off an edge to another island, Blade in the air"], ["return", "Bullet cut", "Blade a pink diamond as it arrives"], ["cross", "Crossfire", "Dash past an enemy and keep firing"], ["slip", "Slipstream", "Dash through a bullet at the last moment"], ["ring", "Ring-out", "Knock one off the edge"], ["nova", "Super", "Half a gold bar, then E or click the right stick"], ["dive", "Super dive", "Blade, right after you throw it"], ["style", "", ""], ["ride", "Ride", "Clear an island, then pick a way on"], ["twin", "Twin Strike", "A full gold bar, then R or both bumpers"]]
var A
var font: FontVariation; var slant: FontVariation; var says: Array = []; var shown := 0; var bump := 0.0; var ticks := {}
var menu := true; var cover := false; var plain := false; var caption := ""; var panel: PanelContainer; var note: Label; var sliders := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = FontVariation.new(); font.base_font = ThemeDB.fallback_font; font.variation_embolden = .7
	slant = FontVariation.new(); slant.base_font = ThemeDB.fallback_font; slant.variation_embolden = 1.0; slant.spacing_glyph = 1
	_build_panel()

func tick(id: String) -> void: ticks[id] = A.real
## One quiet line at the top, for things you must know. Never for moves.
func say(words: String) -> void: says = [[words, A.real]]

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
	if menu: _menu(z); return
	# health and marks, over whoever has been hit
	if A.twin_t < 0 and not A.echo.dancing:
		for f: Node3D in A.foes:
			if f.gone or f.waiting(): continue
			var p := at(f.pos + Vector3(0, f.r * 2.1 + .45, 0)); var w: float = 26.0 + f.r * 30
			if f.hp < f.full: draw_rect(Rect2(p.x - w * .5 - 1, p.y - 1, w + 2, 5), Color(INK, .75)); draw_rect(Rect2(p.x - w * .5, p.y, w * clampf(f.hp / f.full, 0, 1), 3), Fx.CYAN if f.dazed > 0 else PAPER)
			for i in f.marks: var q := p + Vector2((i - (f.marks - 1) * .5) * 11, -13); draw_line(q + Vector2(-5, 7), q + Vector2(5, -7), Color(INK, .8), 5, true); draw_line(q + Vector2(-5, 7), q + Vector2(5, -7), Echo.HUE.lightened(.35), 2.5, true)
	# by the hero: dashes and charged shots, where your eyes already are
	if kit.state != kit.DOWN and A.twin_t < 0:
		var p := at(Vector3(kit.pos.x, 0, kit.pos.z)) + Vector2(0, 26); var n := int(A.dashes_max())
		for i in n: var q := p + Vector2((i - (n - 1) * .5) * 20, 0); var k := clampf(kit.charges - i, 0, 1); draw_rect(Rect2(q - Vector2(9, 2.5), Vector2(18, 5)), Color(INK, .7)); draw_rect(Rect2(q - Vector2(8, 1.5), Vector2(16 * k, 3)), Fx.CYAN if k >= 1 else Color(.5, .6, .75))
		for i in kit.loaded: var q := p + Vector2((i - (kit.loaded - 1) * .5) * 9, 11); draw_colored_polygon(PackedVector2Array([q + Vector2(0, -4), q + Vector2(3, 0), q + Vector2(0, 4), q + Vector2(-3, 0)]), Fx.GOLD)
	# the ways on: a sign over each, or at the edge of the screen when it is out of sight
	if A.rides.on.is_empty() and not A.cards.open:
		for e: Dictionary in A.rides.list:
			var a := clampf((e.t - .2) * 4, 0, 1); var p := at(e.at + Vector3(0, 5.0 if e.kind == "zip" else 3.6, 0)); var box := Rect2(Vector2(190, 120), z - Vector2(380, 300)); var out := not box.has_point(p); var q := p.clamp(box.position, box.end); var tint: Color = {"Super": Fx.CYAN, "Echo": Fx.VIOLET, "Blade": Fx.GOLD, "Moves": A.power.ICE, "Body": HEART}[e.group]
			var name_: String = A.rides.NAMES[e.kind]; var under: String = {"Super": "Super card", "Echo": "Echo card", "Blade": "Blade card", "Moves": "Dash or gun card", "Body": "Heart or gold card"}[e.group]; if A.mode != "fight" or (e.at - A.kit.pos).length() < 6.5: under = A.rides.HOW[e.kind]
			var w := maxf(slant.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x, font.get_string_size(under, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 22) * .5 + 20
			draw_colored_polygon(_plate(q, w + 3, 35, 14), Color(tint, a)); draw_colored_polygon(_plate(q, w, 32, 12), Color(.055, .065, .155, a)); text(q + Vector2(0, -3), name_, 26, Color(PAPER, a), slant, 0, 1); text(q + Vector2(11, 20), under, 17, Color(tint.lightened(.35), a), font, 0, 1); var g := q + Vector2(11 - font.get_string_size(under, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x * .5 - 15, 14); draw_colored_polygon(PackedVector2Array([g + Vector2(0, -8), g + Vector2(6, 0), g + Vector2(0, 8), g + Vector2(-6, 0)]), Color(tint, a))
			var d := (p - q).normalized() if out else Vector2.DOWN; var r := minf((w + 16) / maxf(absf(d.x), .01), 50 / maxf(absf(d.y), .01)) + 4 + sin(A.real * 6) * 4; var m := q + d * r; draw_colored_polygon(PackedVector2Array([m + d * 13, m + d.orthogonal() * 11, m - d.orthogonal() * 11]), Color(tint, a))
	if A.rides.busy() and A.rides.t < 1.6: text(Vector2(z.x * .5, z.y - 130), {"pad": "Steer to catch the gems", "zip": "Dash to hop to the other cable", "ray": "Walk about, and get off at the other end"}[A.rides.on.kind], 24, Color(PAPER, minf(1, (1.6 - A.rides.t) * 3)), font, 6, 1)
	# how long the chain is
	if A.chain != shown: bump = 1.0 if A.chain > shown else 0.0; shown = A.chain
	bump = move_toward(bump, 0, .12)
	if A.chain >= 5 and A.chain_t > 0: var a := minf(1, A.chain_t * 3); var p := Vector2(z.x - 60, z.y * .36); text(p, str(A.chain), int(64 + bump * 12), Color(PAPER, a), slant, 6, 2); text(p + Vector2(0, 28), "hits", 20, Color(Fx.CYAN, a), font, 3, 2); draw_rect(Rect2(p.x - 90 * A.chain_t / 1.4, p.y + 40, 90 * A.chain_t / 1.4, 2), Color(Fx.CYAN, a))
	# top left
	if A.mode == "fight":
		_back(12, 12, maxf(250, A.hearts_max() * 44 + 40), 96)
		for i in A.hearts_max(): _heart(Vector2(48 + i * 44, 46), 16, i < kit.hearts)
		text(Vector2(32, 96), "Island %d   Wave %d of 3" % [A.fight, maxi(A.wave, 1)], 20)
	elif not plain: _back(12, 12, 440, 80 if A.rides.list.size() else 146 + _to_try() * 50); text(Vector2(32, 52), "Practice", 32, PAPER, slant); text(Vector2(32, 80), "Nothing here can hurt you. Enemies come back.", 17, SOFT)
	if A.mode == "practice" and not plain and A.rides.list.is_empty(): _moves(z)
	if caption != "": text(Vector2(40, z.y - 36), caption, 30, PAPER, slant, 5)
	if plain: return
	# style and meter
	var need: float = T.v.twin_need; var bw := 320.0; var b := Vector2(z.x * .5 - bw * .5, z.y - 42); var full: bool = A.meter >= need; var cost: float = T.v.nova_cost; var lit: bool = A.meter >= need * cost and cost > 0
	var teach: bool = A.mode == "practice"; if teach: var wide := maxf(font.get_string_size(Echo.HOW[A.style], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, font.get_string_size(_keys(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x) + 52; _back(z.x * .5 - wide * .5, z.y - 118, wide, 112)
	draw_rect(Rect2(b - Vector2(1, 1), Vector2(bw + 2, 6)), Color(INK, .75)); draw_rect(Rect2(b, Vector2(bw * A.meter / need, 4)), Fx.GOLD if lit else Color(.66, .52, .40)); if full and fmod(A.real, .3) > .2: draw_rect(Rect2(b, Vector2(bw, 4)), Color.WHITE)
	if cost > .02 and cost < .98: draw_rect(Rect2(b + Vector2(bw * cost - 1.5, -4), Vector2(3, 12)), PAPER if lit else Color(.6, .6, .7))
	text(Vector2(z.x * .5, b.y - (45 if teach else 16)), Echo.NAMES[A.style], 26, PAPER, slant, 5, 1)
	if teach: text(Vector2(z.x * .5, b.y - 20), Echo.HOW[A.style], 17, SOFT, font, 4, 1)
	if teach: text(Vector2(z.x * .5, b.y + 28), _keys(), 15, SOFT, font, 4, 1)
	if lit: text(Vector2(b.x - 16, b.y + 7), A.power.title() + ": " + ("click right stick" if A.pad else "E"), 18, Fx.GOLD, font, 4, 2)
	if full: text(Vector2(b.x + bw + 16, b.y + 7), "Twin Strike: " + ("both bumpers" if A.pad else "R"), 18, Fx.GOLD)
	if says.size():
		var t: float = A.real - says[0][1]
		if t > 1.8: says.clear()
		else: text(Vector2(z.x * .5, 84), says[0][0], 36, Color(PAPER, minf(1, t * 8) * (1 - smoothstep(1.3, 1.8, t))), slant, 6, 1)
	if kit.state == kit.DOWN: text(z * .5 - Vector2(0, 20), "Down", 72, PAPER, slant, 8, 1); text(z * .5 + Vector2(0, 26), "Fire or Dash to go again", 24, SOFT, font, 5, 1)

const SOFT := Color(.78, .85, .95)
## A dark cut-corner plate, so words can be read on any ground.
func _back(x: float, y: float, w: float, h: float) -> void: draw_colored_polygon(_plate(Vector2(x + w * .5, y + h * .5), w * .5, h * .5, 16), Color(.055, .065, .155, .66))

## How many rows the list of moves has now.
func _to_try() -> int: var fresh_ := MOVES.filter(func(m: Array) -> bool: return ticks.has(m[0]) and A.real - ticks[m[0]] < 1.6).size(); return maxi(0, mini(4, MOVES.size() - ticks.size())) + fresh_

func _keys() -> String:
	return "D-pad: left and right change style, up changes guns, down starts or stops a run.  Start: help.  Back: sliders" if A.pad else "1 to 6: style     G: guns     " + ("V: super     C: rides     T: start a run" if A.mode == "practice" else "T: back to practice") + "     Tab: sliders     Esc: help"

## Practice shows the next few moves to learn. The whole list is on the help screen.
func _moves(_z: Vector2) -> void:
	var rows: Array = []; var known := 0; var left := 0
	for m: Array in MOVES:
		if ticks.has(m[0]):
			known += 1
			if A.real - ticks[m[0]] < 1.6: rows.append([m, true])
		elif left < 4: left += 1; rows.append([m, false])
	if rows.is_empty(): text(Vector2(32, 116), "You know every move. Press T and start a run.", 19, Fx.GOLD); return
	text(Vector2(32, 122), "Moves to try, %d of %d done" % [known, MOVES.size()], 16, SOFT); var y := 154.0
	for q: Array in rows: var m := _move(q[0]); text(Vector2(32, y), m[0], 20, Color(.45, 1, .8) if q[1] else PAPER); text(Vector2(32, y + 21), m[1] if not q[1] else "Done", 16, Fx.CYAN.lightened(.4) if not q[1] else Color(.45, 1, .8)); y += 50

func _move(m: Array) -> Array:
	if m[0] != "style": return [m[1], m[2]]
	return [Echo.FINISH[A.style], {"cross": "Swap while Echo is out", "dance": "Mark a few with cuts, then Swap", "bounce": "Fire at Echo", "thread": "Catch a few in the wire, then Swap", "encore": "Swap", "tag": "Cut the lifted enemy on your turn, then Swap"}[A.style]]

func _menu(z: Vector2) -> void:
	if cover: draw_line(Vector2(2, 2), Vector2(9, 9), INK, 5, true); draw_colored_polygon(PackedVector2Array([Vector2(9, 2), Vector2(16, 2), Vector2(9, 9)]), INK)   # part of the warm-up
	draw_rect(Rect2(Vector2.ZERO, z), Color(.03, .05, .12, 1.0 if cover else .86)); var x := z.x * .5; var top := z.y * .5 - 430; var soft := Color(.86, .84, .97)
	text(Vector2(x, top + 84), "TWINS", 92, PAPER, slant, 16, 1); text(Vector2(x, top + 124), "Feel test", 25, Fx.CYAN, font, 6, 1)
	var rows := [["Move", "W A S D", "Left stick"], ["Aim", "Mouse", "Right stick"], ["Fire", "Left mouse", "Right trigger"], ["Blade", "Right mouse", "Right bumper"], ["Dash", "Space", "Left trigger"], ["Swap", "Q or Left Shift", "Left bumper"], ["Super", "E", "Click right stick"], ["Try another super", "V, in practice", ""], ["Try the rides", "C, in practice", ""], ["Twin Strike", "R", "Both bumpers"], ["Fighting style", "1 to 6", "D-pad left, right"], ["Guns", "G", "D-pad up"], ["Run or practice", "T", "D-pad down"], ["Sliders", "Tab", "Back"], ["Fullscreen", "F", ""]]
	var a := x - 700; var y := top + 186; text(Vector2(a, y), "Controls", 26, Fx.GOLD); text(Vector2(a + 190, y), "Keyboard", 19, soft, font, 4); text(Vector2(a + 370, y), "Gamepad", 19, soft, font, 4)
	for r: Array in rows: y += 33; text(Vector2(a, y), r[0], 21); text(Vector2(a + 190, y), r[1], 19, soft, font, 4); text(Vector2(a + 370, y), r[2], 19, soft, font, 4)
	var b := x - 60; y = top + 186; text(Vector2(b, y), "Moves", 26, Fx.GOLD)
	for m: Array in MOVES: y += 27; var q := _move(m); var done: bool = ticks.has(m[0]); text(Vector2(b, y), q[0], 20, Color(.45, 1, .8) if done else PAPER); text(Vector2(b + 190, y), q[1], 18, soft, font, 4)
	var d: Dictionary = A.dealt; var sum: float = d.gun + d.blade + d.echo + d.other; y = top + 778
	text(Vector2(x, y), "Getting ready" if cover else "Click to play" if not A.pad else "Press A to play", 42, Color.WHITE if fmod(Time.get_ticks_msec() * .001, 1.0) < .6 else Fx.CYAN, slant, 10, 1)
	if sum > 500: text(Vector2(x, y + 44), "Your damage: guns %d%%, blade %d%%, Echo %d%%.   Dashes toward an enemy: %d%%" % [roundi(d.gun / sum * 100), roundi(d.blade / sum * 100), roundi(d.echo / sum * 100), roundi(100.0 * A.dashes_in / maxi(A.dashes, 1))], 20, PAPER, font, 5, 1)

func _unhandled_input(e: InputEvent) -> void:
	if menu and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: toggle_menu(); get_viewport().set_input_as_handled()
	elif menu and e is InputEventKey and e.pressed and e.physical_keycode in [KEY_ENTER, KEY_SPACE]: toggle_menu()

func toggle_menu() -> void:
	if panel.visible: toggle_panel(); return
	menu = not menu; A.paused = menu; A.tapped.clear()

func toggle_panel() -> void:
	menu = false; panel.visible = not panel.visible; A.paused = panel.visible; A.tapped.clear()
	if not panel.visible: T.save(); return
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

func _reset() -> void:
	var f := T.fresh()
	for k: String in sliders: sliders[k].value = f[k]
	note.text = "Everything is back to its start value."
## In a browser the page shows the text in a box, because a browser can refuse a copy without telling the game.
func _copy() -> void:
	if OS.has_feature("web"): JavaScriptBridge.get_interface("window").giveText(T.changed()); return
	DisplayServer.clipboard_set(T.changed()); note.text = "Copied. Paste it in the chat to make these the new defaults.\n" + T.changed()
