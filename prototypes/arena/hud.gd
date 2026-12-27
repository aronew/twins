extends Control
## Hearts, pips by the hero, the move list, callouts, the Twin Strike panel, the start screen and the sliders.

const T := preload("res://tune.gd"); const Fx := preload("res://fx.gd"); const Echo := preload("res://echo.gd")
const INK := Color(.09, .06, .16); const PAPER := Color(1, .98, .95); const HEART := Color(1.0, .36, .42)
const MOVES := [["daze", "Daze", "Shoot one enemy until it sees stars"], ["launch", "Launch", "Blade, Blade, Blade"], ["juggle", "Juggle", "Launch, then hold Fire on it"], ["spike", "Spike", "Launch, then Dash and Blade"], ["guncut", "Gun-cut", "Blade, Blade, then tap Fire"], ["slash", "Dash slash", "Dash, and Blade during it"], ["slam", "Slam", "Hold Blade"], ["pinball", "Pinball", "Slam, then Fire at what flew up"], ["meteor", "Meteor", "Dash off an edge to another island, Blade in the air"], ["return", "Bullet cut", "Blade a pink diamond as it arrives"], ["cross", "Crossfire", "Dash past an enemy and keep firing"], ["slip", "Slipstream", "Dash through a bullet at the last moment"], ["ring", "Ring-out", "Knock one off the edge"], ["style", "", ""], ["twin", "Twin Strike", "Fill the gold bar, then use it"]]
var A
var font: FontVariation; var slant: FontVariation; var says: Array = []; var ticks := {}
var menu := true; var plain := false; var panel: PanelContainer; var note: Label; var sliders := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = FontVariation.new(); font.base_font = ThemeDB.fallback_font; font.variation_embolden = .7
	slant = FontVariation.new(); slant.base_font = ThemeDB.fallback_font; slant.variation_embolden = 1.25; slant.variation_transform = Transform2D(Vector2(1, 0), Vector2(.22, 1), Vector2.ZERO)
	_build_panel()

func tick(id: String) -> void: ticks[id] = A.real
func say(text: String, p: Vector3, c: Color) -> void:
	for s: Array in says: if s[0] == text and A.real - s[3] < .5: return
	var q := p + Vector3(0, 2.2, 0)
	for s: Array in says: if A.real - s[3] < .7 and absf(s[1].x - q.x) < 3.6 and absf((s[1].y - q.y) * .87 - (s[1].z - q.z) * .5) < .75: q.y += .95
	says.append([text, q, c, A.real]); if says.size() > 6: says.pop_front()

func text(p: Vector2, s: String, size_: int, c := PAPER, f: Font = null, line := 6, align := 0) -> void:
	if not f: f = font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x; if align == 1: p.x -= w * .5
	if align == 2: p.x -= w
	if line > 0: draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, line, Color(INK, c.a))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, c)

func _heart(c: Vector2, r: float, full: bool) -> void:
	var p := PackedVector2Array(); for i in 28: var a := TAU * i / 28; p.append(c + Vector2(16 * pow(sin(a), 3), -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a))) * r / 16)
	draw_colored_polygon(p, HEART if full else Color(.3, .26, .42)); p.append(p[0]); draw_polyline(p, INK, 4, true)

func at(p: Vector3) -> Vector2: return A.cam.unproject_position(p)

func _draw() -> void:
	var z := size; var kit = A.kit
	if not A.stain <= 0: draw_rect(Rect2(Vector2.ZERO, z), Color(1, .3, .3, .28 * A.stain))
	if menu: _menu(z); return
	# marks, health
	for f: Node3D in A.foes:
		if f.gone or f.waiting(): continue
		var p := at(f.pos + Vector3(0, f.r * 2.1 + .35, 0)); var w: float = 30.0 + f.r * 34
		if f.hp < f.full: draw_rect(Rect2(p.x - w * .5 - 2, p.y - 2, w + 4, 9), INK); draw_rect(Rect2(p.x - w * .5, p.y, w * clampf(f.hp / f.full, 0, 1), 5), Fx.GOLD if f.dazed > 0 else PAPER)
		for i in f.marks: var q := p + Vector2((i - (f.marks - 1) * .5) * 15, -15); draw_line(q + Vector2(-6, 9), q + Vector2(6, -9), INK, 9); draw_line(q + Vector2(-5, 8), q + Vector2(5, -8), Fx.CYAN, 5)
	# by the hero: dashes and charged shots, where your eyes already are
	if kit.state != kit.DOWN:
		var p := at(Vector3(kit.pos.x, 0, kit.pos.z)) + Vector2(0, 26); var n := int(T.v.dash_charges)
		for i in n: var q := p + Vector2((i - (n - 1) * .5) * 24, 0); var k := clampf(kit.charges - i, 0, 1); draw_rect(Rect2(q - Vector2(11, 4), Vector2(22, 8)), INK); draw_rect(Rect2(q - Vector2(9, 2), Vector2(18 * k, 4)), Fx.CYAN if k >= 1 else Color(.5, .6, .75))
		for i in kit.loaded: var q := p + Vector2((i - (kit.loaded - 1) * .5) * 13, 14); draw_circle(q, 6, INK); draw_circle(q, 4, Fx.GOLD)
	# top left
	if A.mode == "fight":
		for i in 3: _heart(Vector2(52 + i * 52, 50), 19, i < kit.hearts)
		text(Vector2(34, 112), "Island %d, wave %d of 3" % [A.fight, maxi(A.wave, 1)], 24)
	elif not plain: text(Vector2(34, 58), "Practice", 40, PAPER, slant, 10); text(Vector2(34, 92), "Nothing here can hurt you. Enemies come back.", 19)
	if A.mode == "practice" and not plain: _moves(z)
	# style and meter
	var need: float = T.v.twin_need; var bw := 360.0; var b := Vector2(z.x * .5 - bw * .5, z.y - 50); var full: bool = A.meter >= need
	draw_style_box(_box(), Rect2(z.x * .5 - 490, b.y - 82, 980, 146 if not plain else 112)); draw_rect(Rect2(b - Vector2(3, 3), Vector2(bw + 6, 16)), INK); draw_rect(Rect2(b, Vector2(bw * A.meter / need, 10)), Fx.GOLD if not full or fmod(A.real, .3) < .2 else Color.WHITE)
	text(Vector2(z.x * .5, b.y - 44), Echo.NAMES[A.style], 34, Fx.CYAN, slant, 9, 1); text(Vector2(z.x * .5, b.y - 14), Echo.HOW[A.style], 19, PAPER, font, 6, 1)
	if not plain: text(Vector2(z.x * .5, b.y + 36), _keys(), 17, Color(.88, .86, .96), font, 5, 1)
	if full: text(Vector2(b.x + bw + 18, b.y + 11), "Twin Strike: " + ("both bumpers" if A.pad else "R"), 20, Fx.GOLD)
	# callouts pop in, hang, and slide away
	for i in range(says.size() - 1, -1, -1):
		var s: Array = says[i]; var t: float = A.real - s[3]
		if t > 1.0: says.remove_at(i); continue
		var pop := 1.0 + .8 * pow(maxf(0, 1 - t * 9), 2.0); var c: Color = s[2]; c.a = 1.0 - smoothstep(.7, 1.0, t); var p := at(s[1]) + Vector2(0, -t * 34); p.x = clampf(p.x, 190, z.x - 190); p.y = clampf(p.y, 150, z.y - 210)
		draw_set_transform(p, -.05, Vector2.ONE * pop); text(Vector2.ZERO, s[0], 38, c, slant, 13, 1); draw_set_transform(Vector2.ZERO)
	if A.twin_t >= 0 and A.twin_t < .86: _twin(z)
	if kit.state == kit.DOWN: text(z * .5 - Vector2(0, 30), "DOWN", 92, HEART, slant, 18, 1); text(z * .5 + Vector2(0, 26), "Fire or Dash to go again", 28, PAPER, font, 8, 1)

func _keys() -> String:
	return "D-pad: left and right change style, up changes guns, down starts or stops the fight.  Start: help.  Back: sliders" if A.pad else "1 to 6: style     G: guns     T: %s     Tab: sliders     Esc: help" % ("start the fight" if A.mode == "practice" else "back to practice")

## Practice shows the next few moves to learn. The whole list is on the help screen.
func _moves(_z: Vector2) -> void:
	var rows: Array = []; var known := 0; var left := 0
	for m: Array in MOVES:
		if ticks.has(m[0]):
			known += 1
			if A.real - ticks[m[0]] < 1.6: rows.append([m, true])
		elif left < 4: left += 1; rows.append([m, false])
	if rows.is_empty(): text(Vector2(34, 128), "You know every move. Press T and fight.", 21, Fx.GOLD); return
	draw_style_box(_box(), Rect2(20, 112, 420, 46 + rows.size() * 56)); text(Vector2(38, 142), "Moves to try, %d of %d done" % [known, MOVES.size()], 18, Color(.80, .77, .95), font, 4); var y := 174.0
	for q: Array in rows: var m := _move(q[0]); text(Vector2(38, y), m[0], 23, Color(.45, 1, .8) if q[1] else PAPER, font, 5); text(Vector2(38, y + 23), m[1] if not q[1] else "Done", 18, Fx.GOLD if not q[1] else Color(.45, 1, .8), font, 4); y += 56

func _move(m: Array) -> Array:
	if m[0] != "style": return [m[1], m[2]]
	return [Echo.FINISH[A.style], {"cross": "Swap while Echo is out", "dance": "Mark a few with cuts, then Swap", "bounce": "Fire at Echo", "thread": "Tangle a few, then Swap", "encore": "Swap", "tag": "Keep cutting it back to Echo, then Swap"}[A.style]]

func _box() -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = Color(.10, .07, .19, .62); s.set_corner_radius_all(14); return s

func _twin(z: Vector2) -> void:
	var t: float = A.twin_t; var a := smoothstep(0, .16, t) * (1 - smoothstep(.72, .85, t)); var h := z.y * .42 * a; var mid := z.y * .46; var lean := 90.0
	draw_colored_polygon(PackedVector2Array([Vector2(0, mid - h * .5 + lean), Vector2(z.x, mid - h * .5 - lean), Vector2(z.x, mid + h * .5 - lean), Vector2(0, mid + h * .5 + lean)]), INK)
	if a < .3: return
	for i in 26: var y := mid - h * .46 + h * .92 * fmod(i * .618, 1.0); var x := fmod(i * 317.0 + t * 5200, z.x + 700) - 500; var l := 160.0 + fmod(i * 97.0, 340); draw_line(Vector2(x, y + lean * (1 - 2 * x / z.x)), Vector2(x + l, y + lean * (1 - 2 * (x + l) / z.x)), Color(1, 1, 1, .5) if i % 3 else Color(Fx.CYAN, .9), 2.0 + i % 4)
	for s: float in [-1.0, 1.0]: _face(Vector2(z.x * (.5 + .27 * s) - s * (1 - a) * 300 + s * t * 30, mid - s * lean * .5 + 26), h * .36, s, Color(1, .89, .68) if s < 0 else Color(.45, .97, .97))
	draw_set_transform(Vector2(z.x * .5, mid + 26), -.11, Vector2.ONE * (1 + .1 * t)); text(Vector2.ZERO, "TWIN STRIKE", 84, PAPER, slant, 20, 1); draw_set_transform(Vector2.ZERO)

## A stand-in fox face for the panel.
func _face(c: Vector2, r: float, s: float, col: Color) -> void:
	for e: float in [-1.0, 1.0]: var ear := PackedVector2Array([c + Vector2(e * r * .20, -r * .62), c + Vector2(e * r * 1.02, -r * 1.75), c + Vector2(e * r * .92, -r * .2)]); draw_colored_polygon(ear, col)
	draw_circle(c, r, col); draw_circle(c + Vector2(0, r * .42), r * .5, col.lightened(.5)); draw_circle(c + Vector2(0, r * .2), r * .1, INK)
	for e: float in [-1.0, 1.0]: draw_colored_polygon(PackedVector2Array([c + Vector2(e * r * .20, -r * .02), c + Vector2(e * r * .74, -r * .34), c + Vector2(e * r * .66, r * .10)]), INK)
	draw_circle(c + Vector2(s * -r * .46, -r * .1), r * .05, Color.WHITE)

func _menu(z: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, z), Color(.09, .06, .18, .86)); var x := z.x * .5; var top := z.y * .5 - 420; var soft := Color(.86, .84, .97)
	text(Vector2(x, top + 84), "TWINS", 92, PAPER, slant, 16, 1); text(Vector2(x, top + 124), "Feel test: plain shapes, real timing", 25, Fx.CYAN, font, 6, 1)
	var rows := [["Move", "W A S D", "Left stick"], ["Aim", "Mouse", "Right stick"], ["Fire", "Left mouse", "Right trigger"], ["Blade", "Right mouse", "Right bumper"], ["Dash", "Space", "Left trigger"], ["Swap", "Q or Left Shift", "Left bumper"], ["Twin Strike", "R", "Both bumpers"], ["Fighting style", "1 to 6", "D-pad left, right"], ["Guns", "G", "D-pad up"], ["Fight or practice", "T", "D-pad down"], ["Sliders", "Tab", "Back"], ["Fullscreen", "F", ""]]
	var a := x - 700; var y := top + 186; text(Vector2(a, y), "Controls", 26, Fx.GOLD); text(Vector2(a + 190, y), "Keyboard", 19, soft, font, 4); text(Vector2(a + 370, y), "Gamepad", 19, soft, font, 4)
	for r: Array in rows: y += 36; text(Vector2(a, y), r[0], 21); text(Vector2(a + 190, y), r[1], 19, soft, font, 4); text(Vector2(a + 370, y), r[2], 19, soft, font, 4)
	var b := x - 60; y = top + 186; text(Vector2(b, y), "Moves", 26, Fx.GOLD)
	for m: Array in MOVES: y += 32; var q := _move(m); var done: bool = ticks.has(m[0]); text(Vector2(b, y), q[0], 20, Color(.45, 1, .8) if done else PAPER); text(Vector2(b + 190, y), q[1], 18, soft, font, 4)
	var d: Dictionary = A.dealt; var sum: float = d.gun + d.blade + d.echo + d.other; y = top + 760
	text(Vector2(x, y), "Click to play" if not A.pad else "Press A to play", 42, Color.WHITE if fmod(Time.get_ticks_msec() * .001, 1.0) < .6 else Fx.CYAN, slant, 10, 1)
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
	var s := StyleBoxFlat.new(); s.bg_color = Color(.12, .09, .22, .97); s.set_corner_radius_all(14); s.set_content_margin_all(20); panel.add_theme_stylebox_override("panel", s)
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
