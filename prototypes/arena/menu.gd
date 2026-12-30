extends Control
## The start screen, the pause, the options and the keys. Mouse, keyboard and gamepad all work on every page.
## Everything is drawn here, on top of the game: the start screen has home behind it, awake; a pause has the stopped fight.

const Keys := preload("res://keys.gd"); const Prefs := preload("res://prefs.gd"); const Fx := preload("res://fx.gd"); const Deck := preload("res://deck.gd"); const BRUSH := preload("res://brush.gdshader"); const POTTA := preload("res://fonts/potta.ttf"); const Purse := preload("res://purse.gd")
const INK := Color(.045, .035, .12); const PAPER := Color(1, .98, .95); const SOFT := Color(.80, .84, .96)
var A; var font: Font; var page := "title"; var trail: Array = []; var sel := 0; var t := 0.0; var since := 0.0; var grab := ""; var grab_pad := false; var col := 0; var drag := -1; var told := ""; var told_t := 0.0; var veil := 0.0; var ask := {}; var pushed := Vector2.ZERO; var rest := 0.0; var list: Array = []; var lit := 0.0
var dark: ColorRect; var logo: Array[ColorRect] = []; var mark: ColorRect; var board: Control
const PLACES := {0: preload("res://places/meadow.webp"), 1: preload("res://places/ruins.webp"), 2: preload("res://places/home.webp"), 3: preload("res://places/court.webp"), 4: preload("res://places/wharf.webp")}

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; font = A.hud.font
	dark = ColorRect.new(); dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT); var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = "shader_type canvas_item; uniform float deep = .5; uniform float flat_ = 0.0; void fragment() { float k = mix(1.0 - smoothstep(.10, .78, UV.x), 1.0, flat_); COLOR = vec4(.045, .035, .12, deep * k); }"; dark.material = m; _under(dark)
	for c: Array in [[Color(.10, .80, 1.0), Color(.35, .95, 1.0)], [Color(.42, .30, 1.0), Color(.66, .52, 1.0)]]: logo.append(_stroke(c[0], c[1], logo.size() * 5.0 + 2.0))
	board = Control.new(); board.set_anchors_and_offsets_preset(PRESET_FULL_RECT); board.draw.connect(_boards); _under(board)
	mark = _stroke(Color(.16, .84, 1.0), Color(.55, .97, 1.0), 9.0)
func _under(c: Control) -> void: c.show_behind_parent = true; c.mouse_filter = MOUSE_FILTER_IGNORE; add_child(c)
func _stroke(a: Color, b: Color, seed_: float) -> ColorRect:
	var r := ColorRect.new(); var m := ShaderMaterial.new(); m.shader = BRUSH; m.set_shader_parameter("tint", a); m.set_shader_parameter("tint2", b); m.set_shader_parameter("seed", seed_); r.material = m; _under(r); return r
func _lay(r: ColorRect, box: Rect2, k: float) -> void: r.visible = k > .01; r.position = box.position; r.size = box.size; var m := r.material as ShaderMaterial; m.set_shader_parameter("size", box.size); m.set_shader_parameter("k", clampf(k, 0, 1))

## The start screen over a living home: the world keeps moving behind it.
func scenic() -> bool: return A.hud.menu and page in ["title", "slots", "options", "keys", "ask"] and A.mode == "home" and (page == "title" or trail.has("title"))

# --- opening and closing

func open(what: String) -> void: trail.clear(); _go(what); A.hud.menu = true; A.paused = true; A.tapped.clear()
func shut() -> void: A.hud.menu = false; A.paused = false; A.tapped.clear(); grab = ""
func _go(what: String) -> void: page = what; sel = 0; t = 0; lit = 0; grab = ""; col = 0; list = _items(); told = ""; sel = _first(); if what == "slots": col = A.purse.now; sel = col
func deeper(what: String) -> void: trail.append(page); trail.append(sel); _go(what)
func back() -> void:
	if grab != "": grab = ""; return
	if trail.size() < 2:
		if page != "title": shut()
		return
	var s: int = trail.pop_back(); var p: String = trail.pop_back(); _go(p); sel = clampi(s, 0, list.size() - 1); A.sfx.play("tick", .6, .8)
func toggle() -> void:
	if A._warm < 14 and A.auto: return
	if not A.hud.menu: open("pause")
	else: back()
## The game came back from somewhere: the save has a run in it after all, or the window is in front again.
func fresh_() -> void: if A.hud.menu: list = _items(); sel = clampi(sel, 0, list.size() - 1)

func to_title() -> void:
	A.run_.leave(); A.lesson.stop(); A.flight.stop(); A.roost.enter(false); A.roost.landed(); A.flight.title = ""; A.flight.shown = 0; A.says_nothing(); A._camera(0, true); veil = 1.0; open("title")

# --- what is on each page

func _item(id: String, name_: String, sub := "", kind := "go") -> Dictionary: return {"id": id, "name": name_, "sub": sub, "kind": kind}
func _items() -> Array:
	var out: Array = []; var web := OS.has_feature("web"); var P = A.purse
	match page:
		"title":
			var run: String = A.run_.told(); var here: Purse.Game = P.games[P.now]; var any: bool = P.games.any(func(g: Purse.Game) -> bool: return g.used()); var slot := "Slot %d.  " % (P.now + 1) if any else ""
			if run != "": out = [_item("continue", "Continue", slot + run), _item("drop", "Give up that run")]
			elif here.used(): out = [_item("play", "Continue", slot + _story(here))]
			else: out = [_item("play", "Play", slot + "It begins with a short lesson")]
			if any: out.append(_item("slots", "Save slots"))
			if run == "" and here.used(): out.append(_item("lesson", "Learn the moves", "The lesson from the beginning, about three minutes"))
			out.append(_item("options", "Options")); if not web: out.append(_item("quit", "Quit"))
		"slots":
			for i in Purse.SLOTS: out.append(_item("slot%d" % i, "Slot %d" % (i + 1), "", "slot"))
			for i in Purse.SLOTS: if P.games[i].used(): out.append(_item("del%d" % i, "Delete", "", "del"))
			out.append(_item("back", "Back"))
		"pause":
			out = [_item("on", "Carry on"), _item("options", "Options"), _item("moves", "Moves")]
			if A.lesson.on: out.append(_item("skip", "Skip the lesson"))
			elif A.mode == "practice": out.append(_item("home", "Go home"))
			if A.run_.on and not A.lesson.on: out.append(_item("give", "Give up this run")); out.append(_item("leave", "Save and leave", "In a fight, you start that fight again" if A.run_.phase == "fight" else "You carry on from here next time"))
			elif not A.lesson.on: out.append(_item("leave", "To the start screen"))
		"options":
			for g: String in Prefs.LIST:
				out.append(_item("", g, "", "head"))
				for r: Array in Prefs.LIST[g]: if r[0] != "frames" or true: out.append(_item(r[0], r[1], r[2], "bar" if r[3].is_empty() else "pick"))
			out.append(_item("", "", "", "head")); out.append(_item("keys", "Keys and buttons")); out.append(_item("back", "Back"))
		"keys":
			for id: String in Keys.LIST: out.append(_item(id, Keys.LIST[id][0], "", "key"))
			out.append(_item("normal", "All as they were")); out.append(_item("back", "Back"))
		"ask": out = [_item("no", ask.no), _item("yes", ask.yes)]
		"moves": out = [_item("back", "Back")]
	return out
func _first() -> int:
	for i in list.size(): if list[i].kind != "head": return i
	return 0

func pick(i := sel) -> void:
	if i < 0 or i >= list.size() or list[i].kind == "head": return
	sel = i; var q: Dictionary = list[i]
	match q.kind:
		"bar": return
		"pick": _turn(1); return
		"key": _listen(q.id); return
	A.sfx.play("draw", .6, 1.4)
	match q.id:
		"continue", "play": play(A.purse.now)
		"slot0", "slot1", "slot2": play(int(q.id.right(1)))
		"del0", "del1", "del2":
			var n := int(q.id.right(1)); var g: Purse.Game = A.purse.games[n]; var gone: Array = ([] if g.run.is_empty() else ["the run that is waiting"]) + (["your upgrades"] if g.owned.size() else ["the Light you paid in"] if g.paid.size() else []) + ([] if g.light <= 0 else ["%d Light" % g.light]) + ["everything you have done"]
			_ask("Delete slot %d?" % (n + 1), "Gone for good: %s.\nThe other slots and your settings stay as they are." % " and ".join([", ".join(gone.slice(0, -1)), gone[-1]].filter(func(s: String) -> bool: return s != "")), "Delete it", "Keep it", _emptied.bind(n))
		"lesson": shut(); A.lesson.start()
		"slots", "options", "keys", "moves": deeper(q.id)
		"on": shut()
		"back": back()
		"skip": shut(); A.lesson.leave()
		"home": shut(); A._switch()
		"leave": to_title()
		"quit": A.purse.tick(9.0); get_tree().quit()
		"drop": _ask("Give up that run?", "Its cards, guns and gems are gone, and the Light you carried.\nWhat you paid for at home stays yours.", "Give it up", "Keep it", func() -> void: A.run_.give_up(); back())
		"give": _ask("Give up this run?", "Your cards, guns and gems are gone, and the Light you carry.\nWhat you paid for at home stays yours.", "Give it up", "Keep going", func() -> void: shut(); A.run_.give_up(); A.kit.state = A.kit.DOWN; A.wake())
		"no": back()
		"yes": (ask.then as Callable).call()
		"normal": Keys.restore({}); A.prefs.keep_keys(); _tell("Every key is where it was at the start.")
func _ask(title: String, words: String, yes: String, no: String, then: Callable) -> void: ask = {"title": title, "words": words, "yes": yes, "no": no, "then": then}; deeper("ask")

## Into one of the three games: back into its run, home, or into the lesson if it is new.
func play(i: int) -> void:
	var other: bool = i != A.purse.now; A.purse.choose(i); if other: _other()
	shut(); var g: Purse.Game = A.purse.games[i]
	if A.run_.told() != "": A.run_.carry_on()
	elif not g.learnt and g.runs == 0: A.lesson.start()
func _emptied(i: int) -> void:
	A.purse.empty(i); _other(); back(); col = i
	for k in list.size(): if list[k].id == "slot%d" % i: sel = k
## Home as it is in the slot you are in now, with nothing left over from the one before.
func _other() -> void:
	var R = A.run_; R.on = false; R.phase = ""; R.bag = []; R.last_look = -1; if A.purse.runs == 0: R.first = 0
	A.roost.kept = {}; A.roost.visits = 0; A.met = {}; A.hud.ticks.clear(); A.roost.enter(false); A.roost.landed(); A.flight.title = ""; A.flight.shown = 0; A.says_nothing(); A._camera(0, true); veil = 1.0
## How far one of the games has come, in a line.
func _story(g: Purse.Game) -> String: return "Runs: %d.  Furthest: level %d of 6.%s" % [g.runs, maxi(1, g.best), "  Won: %d." % g.wins if g.wins else ""] if g.runs else "No run yet"
func _tell(s: String) -> void: told = s; told_t = 3.5

## Left and right on a setting.
func _turn(way: int) -> void:
	if page == "slots": _walk(way, 0); return
	var q: Dictionary = list[sel]
	if q.kind == "key": if (col == 1) != (way > 0): col = 1 - col; A.sfx.play("tick", .5, 1.6)
	if not q.kind in ["bar", "pick"]: return
	var x: float = A.prefs.value(q.id); var steps: Array = Prefs.row(q.id)[3]
	if q.kind == "bar": A.prefs.set_(q.id, clampf(snappedf(x + way * .1, .1), 0, 1))
	else:
		var i := 0; for k in steps.size(): if is_equal_approx(steps[k][0], x): i = k
		A.prefs.set_(q.id, steps[posmod(i + way, steps.size())][0])
	_heard(q.id)
func _heard(id: String) -> void: A.sfx.volume = Prefs.T.v.sound; A.sfx.play("hit" if id == "sound" else "tick", .9, 1.0, .0, .08); if id == "rumble": A.rumble(.8, .2)
func _listen(id: String) -> void:
	if col == 1 and id in Keys.WALK: _tell("With a gamepad you walk with the left stick and aim with the right one."); return
	grab = id; grab_pad = col == 1; A.sfx.play("tick", .8, 1.2)
func _caught(c: int) -> void:
	if c in (Keys.TAKEN_PAD if grab_pad else Keys.TAKEN): _tell("That one is always the menu or the sliders. Try another."); return
	var was := Keys.bind(grab, c, grab_pad); _tell("%s: %s" % [Keys.LIST[grab][0], Keys.word(c, grab_pad)] + (".  %s: now %s." % [" and ".join(was.map(func(o: String) -> String: return Keys.LIST[o][0])), Keys.say(was[0], grab_pad)] if was.size() else ".")); grab = ""; A.prefs.keep_keys(); A.sfx.play("full", .7, 1.3)

# --- mouse, keys, gamepad

func _move(way: int) -> void:
	if list.is_empty(): return
	if page == "slots": _walk(0, way); return
	var i := sel
	for k in list.size(): i = posmod(i + way, list.size()); if list[i].kind != "head": break
	if i != sel: sel = i; lit = 0; A.sfx.play("tick", .5, 1.6)

func _find(id: String) -> int:
	for i in list.size(): if list[i].id == id: return i
	return -1
## Three slots side by side, with Delete under each that has something in it, and Back at the bottom.
func _walk(x: int, y: int) -> void:
	var q: Dictionary = list[sel]; var to := sel
	if x and q.kind != "go":
		for k in Purse.SLOTS:
			col = posmod(col + x, Purse.SLOTS); to = _find(q.kind + str(col))
			if to >= 0: break
	elif y: var way: Array = ["slot%d" % col, "del%d" % col, "back"].filter(func(id: String) -> bool: return _find(id) >= 0); to = _find(way[posmod(way.find(q.id) + y, way.size())])
	if to != sel: sel = to; lit = 0; A.sfx.play("tick", .5, 1.6)

func handle(e: InputEvent) -> void:
	if A.hud.cover: return
	if grab != "": _catch(e); return
	if e is InputEventMouseMotion:
		var p: Vector2 = e.position
		if drag >= 0: _slide(p); return
		for i in list.size(): if list[i].kind != "head" and _box(i).has_point(p):
			if i != sel: sel = i; lit = 0; A.sfx.play("tick", .4, 1.6)
			if list[i].kind in ["slot", "del"]: col = int(list[i].id.right(1))
			if page == "keys" and list[i].kind == "key": col = int(p.x > _col(1) - 20)
	elif e is InputEventMouseButton:
		if not e.pressed: drag = -1; return
		if e.button_index == MOUSE_BUTTON_RIGHT: back(); return
		if e.button_index != MOUSE_BUTTON_LEFT: return
		var p: Vector2 = e.position
		for i in list.size(): if list[i].kind != "head" and _box(i).has_point(p):
			sel = i
			if page == "keys" and list[i].kind == "key": col = int(p.x > _col(1) - 20)
			if list[i].kind == "bar": drag = i; _slide(p)
			elif list[i].kind == "pick": _turn(-1 if p.x < _value().x + 36 and p.x > _value().x - 40 else 1)
			else: pick(i)
			return
	elif e is InputEventKey and e.pressed:
		match Keys.code(e):
			KEY_UP, KEY_W: _move(-1)
			KEY_DOWN, KEY_S: _move(1)
			KEY_LEFT, KEY_A: _turn(-1)
			KEY_RIGHT, KEY_D: _turn(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E: if not e.echo: pick()
			KEY_ESCAPE, KEY_P, KEY_BACKSPACE: if not e.echo: back()
			KEY_TAB: if not e.echo and page != "title": A.hud.toggle_panel()
			KEY_F11, KEY_O: if not e.echo: A.full_screen()
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_UP: _move(-1)
			JOY_BUTTON_DPAD_DOWN: _move(1)
			JOY_BUTTON_DPAD_LEFT: _turn(-1)
			JOY_BUTTON_DPAD_RIGHT: _turn(1)
			JOY_BUTTON_A: pick()
			JOY_BUTTON_B: back()
			JOY_BUTTON_START: if page != "title": shut()

func _catch(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and Keys.code(e) == KEY_ESCAPE or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START: grab = ""; A.sfx.play("tick", .6, .8); return
	if not grab_pad and (e is InputEventKey or e is InputEventMouseButton) and e.pressed and not e.is_echo() and Keys.code(e) != Keys.NONE: _caught(Keys.code(e))
	elif grab_pad and e is InputEventJoypadButton and e.pressed: _caught(e.button_index)
	elif grab_pad and e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and e.axis_value > .6: _caught(Keys.TRIG + e.axis)
func _slide(p: Vector2) -> void:
	var b := _bar(drag); var x := snappedf(clampf((p.x - b.position.x) / b.size.x, 0, 1), .05)
	if not is_equal_approx(x, A.prefs.value(list[drag].id)): A.prefs.set_(list[drag].id, x); _heard(list[drag].id)

## The stick, held: one step, a short wait, then steady steps.
func _stick(d: float) -> void:
	if not A.pad or grab != "": return
	var s := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)); var w := Vector2.ZERO
	if s.length() > .55: w = Vector2(0, signf(s.y)) if absf(s.y) > absf(s.x) else Vector2(signf(s.x), 0)
	rest -= d; if w == Vector2.ZERO: pushed = w; return
	if w == pushed and rest > 0: return
	rest = .13 if w == pushed else .38; pushed = w
	if w.y: _move(int(w.y))
	else: _turn(int(w.x))

## On the start screen the two of them stand together.
var _both := false
func _pose() -> void:
	if scenic():
		if not A.echo.on and A.kit.state == A.kit.FREE: A.echo.appear(A.push_out(A.kit.pos + Vector3(1.9, 0, .5), .5)); _both = A.echo.on
		if _both: A.echo.left = 9.0; A.echo.facing = Vector3(-.30, 0, .95)
	elif _both: _both = false; A.echo.leave()

func _process(d: float) -> void:
	if A._warm >= 14: _pose()
	visible = A.hud.menu and not A.hud.panel.visible; if not visible: return
	if list.is_empty(): _go(page)
	t += d; since += d; lit = minf(1, lit + d * 7.0); told_t = maxf(0, told_t - d); veil = move_toward(veil, 0, d * 2.2); _stick(d); _place(); queue_redraw()

# --- where things are

func _wide() -> bool: return page in ["options", "keys", "moves"]
func _left() -> float: return maxf(80, size.x * .5 - 720)
func _high() -> float: return {"options": 50.0, "keys": 45.0}.get(page, 66.0)
func _top() -> float: return size.y * .5 + {"title": 40.0, "pause": -120.0, "options": -290.0, "keys": -270.0, "ask": 20.0, "moves": 350.0, "slots": 0.0}[page]
func _y(i: int) -> float:
	if page == "slots": return _cell(i).get_center().y
	var y := _top()
	for k in i: y += _high() * (.86 if list[k].kind == "head" and list[k].name != "" else .3 if list[k].kind == "head" else 1.0) + (22.0 if list[k].sub != "" and not _wide() else 0.0)
	return y
const PIC := 196.0; const CARD := 402.0   # how high the picture on a slot is, and the whole slot
func _slot(i: int) -> Rect2: var w := (minf(size.x - _left() * 2, 1500) - 60) / 3.0; return Rect2(_left() + (w + 30) * i, size.y * .5 - 292, w, CARD)
func _cell(i: int) -> Rect2:
	var q: Dictionary = list[i]; if q.kind == "go": return Rect2(_left() - 30, size.y * .5 + 246, 300, 66)
	var r := _slot(int(q.id.right(1))); return r if q.kind == "slot" else Rect2(r.position.x + 8, r.end.y + 12, 210, 46)
func _box(i: int) -> Rect2: return _cell(i) if page == "slots" else Rect2(_left() - 30, _y(i) - _high() * .5, (520.0 if not _wide() else 1090.0 if page == "keys" else 900.0 if list[i].kind != "go" else 520.0), _high() + (22.0 if list[i].sub != "" and not _wide() else 0.0))
func _value() -> Vector2: return Vector2(_left() + 400, 0)
func _bar(i: int) -> Rect2: return Rect2(_left() + 420, _y(i) - 8, 330, 16)
func _col(i: int) -> float: return _left() + 340 + 360 * i

func _place() -> void:
	var warm: bool = A.hud.cover; var m := dark.material as ShaderMaterial; m.set_shader_parameter("deep", 1.0 if warm else .90 if _wide() or page in ["ask", "slots"] else .80); m.set_shader_parameter("flat_", 1.0 if warm else .82 if _wide() or page == "slots" else .55 if page == "ask" else .0 if page == "title" else .45)
	var L := _left(); var y := size.y * .5 - 190; var on: bool = page == "title" and not warm
	_lay(logo[1], Rect2(L - 70, y - 118, 700, 128), clampf((t - .05) * 3.4, 0, 1) if on else 0.0); _lay(logo[0], Rect2(L - 44, y - 34, 760, 104), clampf((t - .20) * 3.4, 0, 1) if on else 0.0)
	if list.is_empty() or list[sel].kind == "head" or warm: mark.visible = false; board.visible = false; return
	board.visible = page == "slots" and not warm; if board.visible: board.queue_redraw()
	var b := _box(sel); var w: float = _width(sel); var in_ := 1.0 - pow(1.0 - lit, 3.0)
	if page == "slots" and list[sel].kind == "slot": _lay(mark, Rect2(b.position.x + 4, b.position.y + PIC + 10 - 6 * lit, 200, 54), in_); return
	if page == "slots" and list[sel].kind == "del": _lay(mark, Rect2(b.position.x - 6, b.position.y, 170, b.size.y), in_); return
	_lay(mark, Rect2(b.position.x - 16, _y(sel) - _high() * .52, w, _high() * 1.04), 1.0 - pow(1.0 - lit, 3.0))
func _width(i: int) -> float: return POTTA.get_string_size(list[i].name, HORIZONTAL_ALIGNMENT_LEFT, -1, _size()).x * 1.25 + 120 if list[i].kind == "go" else 390.0 if list[i].kind != "key" else 340.0
func _size() -> int: return 40 if not _wide() else 27

# --- drawing

func say(p: Vector2, s: String, size_: int, c := PAPER, f: Font = null, line := 0, align := 0) -> float:
	if not f: f = font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x; if align == 1: p.x -= w * .5
	if align == 2: p.x -= w
	if line > 0: draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, line, Color(INK, c.a * .85))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, c); return w

## A key, as it looks on a keyboard. Says how wide it is.
static func cap(ci: CanvasItem, f: Font, p: Vector2, s: String, h := 34.0, face := PAPER, words := Color(.10, .08, .22), a := 1.0) -> float:
	var fs := int(h * .56); var w := maxf(h, f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + h * .62); var c := h * .22
	var shape := func(o: Vector2, g: float) -> PackedVector2Array: return PackedVector2Array([o + Vector2(c - g, -g), o + Vector2(w - c + g, -g), o + Vector2(w + g, c - g), o + Vector2(w + g, h - c + g), o + Vector2(w - c + g, h + g), o + Vector2(c - g, h + g), o + Vector2(-g, h - c + g), o + Vector2(-g, c - g)])
	ci.draw_colored_polygon(shape.call(p + Vector2(0, 4), 2.5), Color(INK, .9 * a)); ci.draw_colored_polygon(shape.call(p + Vector2(0, 3.5), 0.0), Color(face.darkened(.32), a)); ci.draw_colored_polygon(shape.call(p, 0.0), Color(face, a))
	ci.draw_string(f, p + Vector2((w - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) * .5, h * .5 + fs * .36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(words, a)); return w

func _draw() -> void:
	var L := _left(); var z := size
	if A.hud.cover:
		draw_line(Vector2(2, 2), Vector2(9, 9), INK, 5, true); draw_colored_polygon(PackedVector2Array([Vector2(9, 2), Vector2(16, 2), Vector2(9, 9)]), INK)   # part of the warm-up
		say(z * .5 + Vector2(0, 10), "Getting ready", 38, PAPER, POTTA, 0, 1); return
	match page:
		"title": _title(L)
		"pause": say(Vector2(L, z.y * .5 - 210), "Pause", 76, PAPER, POTTA, 12); _carry(z)
		"slots": say(Vector2(L, z.y * .5 - 332), "Save slots", 54, PAPER, POTTA, 10)
		"options": say(Vector2(L, 104), "Options", 54, PAPER, POTTA, 10)
		"keys": _keys_head(L)
		"moves": _moves(L)
		"ask":
			say(Vector2(L, z.y * .5 - 150), ask.title, 58, PAPER, POTTA, 12); var y := z.y * .5 - 92
			for w: String in (ask.words as String).split("\n"): say(Vector2(L, y), w, 24, SOFT, font, 6); y += 34
	for i in list.size(): _row(i, clampf((t - i * .025) * 6.0, 0, 1))
	var foot := _foot(); if foot != "": say(Vector2(L, z.y - 44), foot, 20, SOFT, font, 6)
	if veil > 0: draw_rect(Rect2(Vector2.ZERO, z), Color(INK, veil))

func _foot() -> String:
	if grab != "": return "Press the %s for: %s.   %s: leave it as it is" % ["button" if grab_pad else "key or mouse button", Keys.LIST[grab][0], "Start" if grab_pad else "Esc"]
	if told_t > 0: return told
	if page in ["options", "keys"] and sel < list.size() and list[sel].sub != "": return list[sel].sub
	return ""

func _title(L: float) -> void:
	var y := size.y * .5 - 190; var a := clampf((t - .12) * 4, 0, 1); var push := 26.0 * pow(1.0 - a, 3)
	for o: Array in [[Vector2(-7, 5), Color(.12, .86, 1.0)], [Vector2(7, -4), Color(.52, .40, 1.0)]]: say(Vector2(L - 10 - push, y + 44) + o[0], "Twins", 190, Color(o[1], a * .9), POTTA, 0)
	draw_string_outline(POTTA, Vector2(L - 10 - push, y + 44), "Twins", HORIZONTAL_ALIGNMENT_LEFT, -1, 190, 16, Color(INK, a)); say(Vector2(L - 10 - push, y + 44), "Twins", 190, Color(PAPER, a), POTTA)

## The slots themselves: the place where each of them waits for you.
func _boards() -> void:
	for i in Purse.SLOTS:
		var g: Purse.Game = A.purse.games[i]; var on: bool = sel == _find("slot%d" % i); var a := clampf((t - i * .05) * 6.0, 0, 1); var r := _slot(i); r.position.y += 22.0 * pow(1.0 - a, 3) - (6.0 * lit if on else 0.0); var c := 16.0
		var edge := func(b: Rect2, deep: float) -> PackedVector2Array: return PackedVector2Array([b.position + Vector2(c, 0), Vector2(b.end.x, b.position.y), Vector2(b.end.x, b.position.y + deep), Vector2(b.position.x, b.position.y + deep), b.position + Vector2(0, c)])
		var all := PackedVector2Array([r.position + Vector2(c, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(0, c), r.end - Vector2(c, 0), Vector2(r.position.x, r.end.y), r.position + Vector2(0, c)])
		if on: board.draw_colored_polygon(Transform2D(0, Vector2(7, 9)) * all, Color(Fx.CYAN, .30 * a * lit))
		board.draw_colored_polygon(all, Color(.10, .08, .24, .94 * a)); var q: Dictionary = A.run_.saved(g.run) if g.used() else {}; var look: int = 2 if q.is_empty() or q.stage == "home" else q.look
		var pic: PackedVector2Array = edge.call(r, PIC); var uv := PackedVector2Array(); var tex: Texture2D = PLACES.get(look, PLACES[2]); var tall := r.size.x * 392.0 / 920.0
		for p: Vector2 in pic: uv.append(Vector2((p.x - r.position.x) / r.size.x, (p.y - r.position.y + (tall - PIC) * .5) / tall))
		board.draw_colored_polygon(pic, Color(.16, .15, .34, a) if not g.used() else Color(1, 1, 1, a) if on else Color(.62, .62, .74, a), uv, tex)
		all.append(all[0]); board.draw_polyline(all, Color(Fx.CYAN if on else Color(.42, .40, .66), a), 4.0 if on else 2.0, true)
## What is in one of them, in words.
func _told(i: int, a: float) -> void:
	var g: Purse.Game = A.purse.games[i]; var r := _slot(i); var on: bool = sel == _find("slot%d" % i); var up := 22.0 * pow(1.0 - a, 3) - (6.0 * lit if on else 0.0); var p := Vector2(r.position.x + 24, r.position.y + PIC + up); var wide := r.size.x - 48
	say(p + Vector2(0, 50), "Slot %d" % (i + 1), 36, Color(INK if on else PAPER, a), POTTA, 0 if on else 8)
	if not g.used():
		say(Vector2(r.get_center().x, r.position.y + PIC * .5 + 38 + up), "+", 110, Color(Fx.CYAN if on else Color(.62, .62, .86), a), POTTA, 10, 1)
		say(p + Vector2(0, 98), "New game", 24, Color(PAPER, a), font, 6); say(p + Vector2(0, 128), "It begins with a short lesson.", 19, Color(SOFT, a), font, 6); return
	if i == A.purse.now and A.purse.games.filter(func(o: Purse.Game) -> bool: return o.used()).size() > 1: say(Vector2(r.end.x - 24, p.y + 46), "Played last", 19, Color(Fx.GOLD, a), POTTA, 5, 2)
	var run: String = A.run_.told(g.run); say(p + Vector2(0, 98), run if run != "" else "At home", 24, Color(PAPER, a), font, 6); say(p + Vector2(0, 128), _story(g), 19, Color(SOFT, a), font, 6)
	var own: Array = Purse.GOODS.keys().filter(func(id: String) -> bool: return g.owned.has(id) and not (id == "flask" and g.owned.has("flask2"))).map(func(id: String) -> String: return Purse.GOODS[id][0]); var words: Array = (["%d Light" % g.light] if g.light else []) + (own if own.size() else ["No upgrades yet"]); var line := ""; var y := 162.0
	for k in words.size():
		var w: String = words[k] + ("," if k < words.size() - 1 else "")
		if font.get_string_size(line + w, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x > wide: say(p + Vector2(0, y), line, 19, Color(.62, .95, 1.0, a), font, 6); y += 25; line = ""
		line += w + "  "
	say(p + Vector2(0, y), line, 19, Color(.62, .95, 1.0, a), font, 6)

func _row(i: int, a: float) -> void:
	if list[i].kind == "slot": _told(int(list[i].id.right(1)), a); return
	if list[i].kind == "del": var b := _box(i); say(b.position + Vector2(16, 32), "Delete", 25, Color(INK if i == sel else SOFT, a), POTTA, 0 if i == sel else 6); return
	var q: Dictionary = list[i]; var on := i == sel; var p := Vector2(_left() - 14 * (1.0 - a), _y(i)); var fs := _size()
	if q.kind == "head": if q.name != "": say(p + Vector2(0, 16), q.name, 21, Color(Fx.GOLD, a), POTTA, 5)
	if q.kind == "head": return
	var c := INK if on else PAPER; c.a = a; say(p + Vector2(0, fs * .36), q.name, fs, c, POTTA, 0 if on else 8)
	if q.sub != "" and not _wide(): say(p + Vector2(2, fs * .36 + 34), q.sub, 19, Color(SOFT, a), font, 6)
	match q.kind:
		"bar":
			var b := _bar(i); var x: float = A.prefs.value(q.id); draw_rect(b.grow(3), Color(INK, .9 * a)); draw_rect(b, Color(.30, .28, .48, a)); draw_rect(Rect2(b.position, Vector2(b.size.x * clampf(x, 0, 1), b.size.y)), Color(Fx.CYAN if on else PAPER, a))
			var k := b.position + Vector2(b.size.x * clampf(x, 0, 1), 8); draw_colored_polygon(PackedVector2Array([k + Vector2(0, -17), k + Vector2(11, 0), k + Vector2(0, 17), k + Vector2(-11, 0)]), Color(INK, a)); draw_colored_polygon(PackedVector2Array([k + Vector2(0, -13), k + Vector2(8, 0), k + Vector2(0, 13), k + Vector2(-8, 0)]), Color(PAPER, a)); say(Vector2(b.end.x + 26, p.y + 8), "%d%%" % roundi(x * 100), 22, Color(SOFT, a))
		"pick":
			var x: float = A.prefs.value(q.id); var steps: Array = Prefs.row(q.id)[3]; var s := ""; var best := 9e9
			for w: Array in steps: if absf(w[0] - x) < best: best = absf(w[0] - x); s = w[1]
			var v := Vector2(_value().x + 185, p.y); say(v + Vector2(0, 9), s, 25, Color(PAPER, a), font, 0, 1)
			for w: float in [-1, 1]: var m := v + Vector2(w * (150 + (3 * sin(since * 6) if on else 0.0)), 0); draw_colored_polygon(PackedVector2Array([m + Vector2(w * 9, 0), m + Vector2(-w * 6, -10), m + Vector2(-w * 6, 10)]), Color(Fx.CYAN if on else Color(.55, .55, .75), a))
		"key":
			for g in 2:
				var at := Vector2(_col(g), p.y - 16); var here: bool = on and col == g; var held_: bool = here and grab != ""
				if g == 1 and q.id in Keys.WALK: say(at + Vector2(0, 24), "Left stick", 19, Color(SOFT, .6 * a)); continue
				if held_: cap(self, font, at, "...", 32, Fx.GOLD if fmod(since, .5) < .3 else PAPER, INK, a); continue
				var d: Array = (Keys.pad if g else Keys.key)[q.id]; var x := at.x
				if d.is_empty(): say(Vector2(x, at.y + 24), Keys.say(q.id, true), 19, Color(PAPER if here else SOFT, a)); continue
				for c_: int in d: x += cap(self, font, Vector2(x, at.y), Keys.word(c_, g == 1), 32, Color(.62, .95, 1.0) if here else PAPER, INK, a) + 12

func _keys_head(L: float) -> void:
	say(Vector2(L, 104), "Keys and buttons", 54, PAPER, POTTA, 10); say(Vector2(_col(0), _top() - 38), "Keyboard and mouse", 21, Fx.GOLD, POTTA, 5); say(Vector2(_col(1), _top() - 38), "Gamepad", 21, Fx.GOLD, POTTA, 5)

## Every move there is, and which ones you have done.
func _moves(L: float) -> void:
	say(Vector2(L, 104), "Moves", 54, PAPER, POTTA, 10); var all: Array = A.hud.MOVES; var half := ceili(all.size() / 2.0); var done := 0
	for i in all.size():
		var q: Array = A.hud._move(all[i]); var did: bool = A.hud.ticks.has(all[i][0]); done += int(did); var p := Vector2(L + 730 * (i / half), 176 + 62 * (i % half)); say(p, q[0], 25, Color(.45, 1, .8) if did else PAPER, POTTA, 6); say(p + Vector2(0, 26), q[1], 18, SOFT, font, 5)
	say(Vector2(L + 220, 104), "%d of %d done since you opened the game" % [done, all.size()], 19, SOFT, font, 5)

## On a run: what you hold, and what it does.
func _carry(z: Vector2) -> void:
	if not A.run_.on or A.lesson.on: return
	var x := maxf(_left() + 660, z.x * .5 - 20); var w := z.x - x - 70; var all: Array = []; for id: String in A.deck.all(): if not id in all: all.append(id)
	var cols := 2 if all.size() > 7 and w > 700 else 1; var y := z.y * .5 - 236; say(Vector2(x, y), "What you carry", 30, Fx.GOLD, POTTA, 7); say(Vector2(x, y + 30), "Level %d of 6.   %d gems, %d Light" % [A.run_.n, A.purse.gems, A.purse.light], 19, SOFT, font, 5); y += 78
	if all.is_empty(): say(Vector2(x, y), "No cards yet", 20, SOFT, font, 5); return
	var rows := ceili(all.size() / float(cols)); var step := minf(66, (z.y - y - 60) / maxf(1, rows)); var wide := w / cols - 24
	for i in all.size():
		var id: String = all[i]; var p := Vector2(x + (i / rows) * (w / cols), y + step * (i % rows)); var tint: Color = A.deck.tint(id); draw_colored_polygon(PackedVector2Array([p + Vector2(-16, -7), p + Vector2(-9, -16), p + Vector2(-2, -7), p + Vector2(-9, 2)]), tint)
		var many: int = A.deck.n(id); say(p + Vector2(8, 0), Deck.LIST[id][1] + ("  x%d" % many if many > 1 else ""), 22, PAPER, POTTA, 6); var fs := 17; var s: String = Deck.LIST[id][2]
		while fs > 12 and font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > wide: fs -= 1
		say(p + Vector2(8, 23), s, fs, SOFT, font, 4)
