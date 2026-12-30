extends RefCounted
## Your settings: how loud, how much shaking, which keys. They are kept in the same save as everything else, so they are there again wherever the save is.
## Most of them turn a number from tune.gd, so the sliders behind Tab and this page can never disagree.

const T := preload("res://tune.gd"); const Keys := preload("res://keys.gd")
## id, name, what it does, and its steps: [value, what is written there]. Without steps it is a bar from 0 to 1.
const LIST := {
	"Sound": [["sound", "Sounds", "Shots, hits, steps, and the air of each place.", []], ["music", "Music", "", []]],
	"Picture": [["full", "Full screen", "F11 does the same.", [[0.0, "Off"], [1.0, "On"]]], ["fancy", "Detail", "Automatic gives up some glow when the computer cannot keep up.", [[0.0, "Light"], [2.0, "Automatic"], [1.0, "Full"]]]],
	"Comfort": [["shake", "Camera shake", "How much the picture jumps when something lands.", []], ["frames", "Flashes", "The drawn frames and speed lines on the biggest hits. Off if flashing bothers you.", [[0.0, "Off"], [1.0, "On"]]], ["blood", "Blood", "", [[0.0, "None"], [1.0, "Normal"], [2.0, "A lot"]]], ["rumble", "Gamepad rumble", "", [[0.0, "Off"], [1.0, "On"]]], ["aim_help", "Aim help", "With a gamepad: how much your aim bends toward an enemy.", [[0.0, "None"], [8.0, "Some"], [16.0, "A lot"]]]],
}
var A; var purse; var rumble := 1.0

func setup(arena) -> void: A = arena; purse = A.purse; purse.came.connect(apply); apply()
static func row(id: String) -> Array:
	for g: String in LIST: for r: Array in LIST[g]: if r[0] == id: return r
	return []
func value(id: String) -> float:
	match id:
		"full": return float(DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN])
		"rumble": return rumble
	return T.v[id]
func set_(id: String, x: float) -> void:
	_put(id, x); if id != "full" or not OS.has_feature("web"): purse.prefs[id] = x   # a browser only lets you go full screen with a click, never by itself
	purse.changed.emit()
func _put(id: String, x: float) -> void:
	match id:
		"full": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if x > .5 else DisplayServer.WINDOW_MODE_WINDOWED)
		"rumble": rumble = x
		_: T.v[id] = x; if A.hud and A.hud.sliders.has(id): A.hud.sliders[id].set_value(x)
## The save has been read. Whatever makes no sense in it is left out.
func apply() -> void:
	for g: String in LIST:
		for r: Array in LIST[g]:
			var x: Variant = purse.prefs.get(r[0]); if not (x is float or x is int): continue
			if r[0] == "full" and (not A.auto or OS.has_feature("web") or value("full") == float(x)): continue
			_put(r[0], clampf(float(x), 0, 1) if r[3].is_empty() else (r[3] as Array).map(func(q: Array) -> float: return q[0]).reduce(func(a: float, b: float) -> float: return a if absf(a - float(x)) <= absf(b - float(x)) else b))
	Keys.restore(purse.prefs)
	if A.auto and OS.has_feature("template") and not OS.has_feature("web") and not purse.prefs.has("full"): _put("full", 1)   # the game you download begins in full screen
## The sliders behind Tab were moved.
func from_sliders() -> void:
	var was := T.fresh()
	for g: String in LIST: for r: Array in LIST[g]: if T.v.has(r[0]) and (purse.prefs.has(r[0]) or not is_equal_approx(T.v[r[0]], was[r[0]])): purse.prefs[r[0]] = T.v[r[0]]
	purse.changed.emit()
func keep_keys() -> void:
	for k: String in purse.prefs.keys(): if k.begins_with("k_") or k.begins_with("p_"): purse.prefs.erase(k)
	purse.prefs.merge(Keys.changed()); purse.changed.emit()
func learnt() -> bool: return purse.learnt   # this one belongs to the slot: every new game begins with the lesson
func learn() -> void: purse.learnt = true; purse.changed.emit()
