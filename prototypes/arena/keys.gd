extends RefCounted
## Which key or button does what. One table, so that every key can be changed and every text on the screen names the right one.
## A key is its place on the keyboard, not its letter. Mouse buttons and the two triggers get numbers of their own.

const NONE := -1; const MOUSE := -100; const TRIG := 100   # mouse button n is MOUSE - n, trigger axis n is TRIG + n
const LT := TRIG + JOY_AXIS_TRIGGER_LEFT; const RT := TRIG + JOY_AXIS_TRIGGER_RIGHT
## What it is called in the options, its keys, its gamepad buttons
const LIST := {
	"up": ["Walk up", [KEY_W, KEY_UP], []], "down": ["Walk down", [KEY_S, KEY_DOWN], []], "left": ["Walk left", [KEY_A, KEY_LEFT], []], "right": ["Walk right", [KEY_D, KEY_RIGHT], []],
	"fire": ["Shoot", [MOUSE - MOUSE_BUTTON_LEFT], [RT]], "blade": ["Blade", [MOUSE - MOUSE_BUTTON_RIGHT], [JOY_BUTTON_RIGHT_SHOULDER]], "dash": ["Dash", [KEY_SPACE], [LT]], "swap": ["Swap with Echo", [KEY_Q, KEY_SHIFT], [JOY_BUTTON_LEFT_SHOULDER]],
	"flask": ["Drink the flask", [KEY_F], [JOY_BUTTON_X]], "super": ["Super", [KEY_E], [JOY_BUTTON_Y, JOY_BUTTON_RIGHT_STICK]], "twin": ["Twin Strike", [KEY_R], []], "use": ["Buy, talk, pay in", [KEY_E], [JOY_BUTTON_A]],
}
const WALK := ["up", "down", "left", "right"]
const PAIR := ["super", "use"]   # never needed at the same time, so they may share a key
const TAKEN := [KEY_ESCAPE, KEY_TAB, KEY_F11, KEY_ENTER]; const TAKEN_PAD := [JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_GUIDE]
static var key: Dictionary = fresh(1); static var pad: Dictionary = fresh(2)
static func fresh(i: int) -> Dictionary:
	var d := {}
	for id: String in LIST: d[id] = (LIST[id][i] as Array).duplicate()
	return d

## The number of what was just pressed.
static func code(e: InputEvent) -> int:
	if e is InputEventKey: return e.physical_keycode if e.physical_keycode else e.keycode if e.keycode else NONE
	if e is InputEventMouseButton: return MOUSE - e.button_index if not e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT] else NONE
	return NONE
static func does(c: int, gamepad: bool) -> Array: var d := pad if gamepad else key; return d.keys().filter(func(id: String) -> bool: return c in d[id])
static func held(id: String, gamepad: bool) -> bool:
	for c: int in (pad if gamepad else key)[id]:
		if gamepad and (Input.get_joy_axis(0, c - TRIG) > .33 if c >= TRIG else Input.is_joy_button_pressed(0, c)): return true
		if not gamepad and (Input.is_mouse_button_pressed(MOUSE - c) if c <= MOUSE else Input.is_physical_key_pressed(c)): return true
	return false

## Give it another key. Whoever had that key gets the old one, so nothing is ever left without. Says who that was.
static func bind(id: String, c: int, gamepad: bool) -> Array:
	var d := pad if gamepad else key; var out: Array = []; if c in (TAKEN_PAD if gamepad else TAKEN) or d[id].size() and d[id][0] == c: return out
	var had: int = d[id][0] if d[id].size() else NONE
	if id in PAIR and had != NONE and d.keys().any(func(o: String) -> bool: return not o in PAIR and d[o] == [c]):   # the two of them share the old key, and somebody else needs it now: they move together
		for o: String in PAIR: if o != id and d[o].size() and d[o][0] == had: d[o][0] = c
	for o: String in d:
		if o == id or not c in d[o] or o in PAIR and id in PAIR: continue
		d[o].erase(c); out.append(o)
		if d[o].is_empty() and had != NONE: d[o].append(had)
	d[id].erase(c)
	if d[id].size(): d[id][0] = c
	else: d[id].append(c)
	return out

## What was changed, to keep it, and back.
static func changed() -> Dictionary:
	var out := {}
	for g: int in [1, 2]:
		var now := key if g == 1 else pad; var was := fresh(g)
		for id: String in now: if now[id] != was[id]: out[("k_" if g == 1 else "p_") + id] = now[id].duplicate()
	return out
static func restore(d: Dictionary) -> void:
	key = fresh(1); pad = fresh(2)
	for id: String in LIST:
		for g: int in [1, 2]:
			var v: Variant = d.get(("k_" if g == 1 else "p_") + id); if not v is Array: continue
			(key if g == 1 else pad)[id] = v.filter(func(x: Variant) -> bool: return (x is float or x is int) and int(x) != NONE and (g == 2 or int(x) != 0)).map(func(x: Variant) -> int: return int(x)).slice(0, 2)
			if g == 1 and key[id].is_empty(): key[id] = fresh(1)[id]

# --- what they are called

const XBOX := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "Left bumper", JOY_BUTTON_RIGHT_SHOULDER: "Right bumper", LT: "Left trigger", RT: "Right trigger", JOY_BUTTON_LEFT_STICK: "Click left stick", JOY_BUTTON_RIGHT_STICK: "Click right stick", JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down", JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right", JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Back"}
const SONY := {JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle", JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1", LT: "L2", RT: "R2", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_START: "Options", JOY_BUTTON_BACK: "Share"}
static func sony() -> bool: var n := Input.get_joy_name(0).to_lower(); return ["sony", "dualsense", "dualshock", "ps3", "ps4", "ps5", "playstation"].any(func(w: String) -> bool: return n.contains(w))
static func word(c: int, gamepad: bool) -> String:
	if gamepad: return (SONY.get(c, XBOX.get(c, "Button %d" % c)) if sony() else XBOX.get(c, "Button %d" % c))
	if c <= MOUSE: return {1: "Left mouse", 2: "Right mouse", 3: "Middle mouse"}.get(MOUSE - c, "Mouse %d" % (MOUSE - c - 3))   # the side buttons are 8 and 9 for Godot
	var k: int = DisplayServer.keyboard_get_keycode_from_physical(c) if c < KEY_SPECIAL and DisplayServer.get_name() != "headless" and not OS.has_feature("web") else c; var s := OS.get_keycode_string(k if k else c)
	return {"Up": "Arrow up", "Down": "Arrow down", "Left": "Arrow left", "Right": "Arrow right"}.get(s, s) if s != "" else "Key %d" % c
## The name to put into a sentence: "Press E".
static func say(id: String, gamepad: bool) -> String:
	var d: Array = (pad if gamepad else key)[id]
	if d.is_empty(): return "Left stick" if id in WALK else "%s + %s" % [word(pad.blade[0], true), word(pad.swap[0], true)] if id == "twin" and pad.blade.size() and pad.swap.size() else "nothing"
	return word(d[0], gamepad)
static func all(id: String, gamepad: bool) -> String: var d: Array = (pad if gamepad else key)[id]; return say(id, gamepad) if d.size() < 2 else " or ".join(d.map(func(c: int) -> String: return word(c, gamepad)))
static func walk(gamepad: bool) -> String: return "Left stick" if gamepad else " ".join(["up", "left", "down", "right"].map(func(id: String) -> String: return say(id, false)))
