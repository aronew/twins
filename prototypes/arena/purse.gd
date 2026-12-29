extends RefCounted
## What you own. Gems are for this run and are gone when it ends. Light is rare: put it into things at home and they are yours for good.
## What you have paid in is safe. What you carry is lost when you go down.

const FILE := "user://twins.save"
## id: name, what it does, price in Light, what you need first
const GOODS := {
	"start": ["Head start", "Every run begins with a card.", 40, ""],
	"flask": ["Second flask", "Two healing flasks on every run.", 50, ""],
	"choice": ["Fourth card", "Four cards to choose from, not three.", 60, ""],
	"heart": ["Extra heart", "One more heart on every run.", 90, ""],
	"flask2": ["Third flask", "Three healing flasks on every run.", 120, "flask"],
}
## For this run only, paid in gems: name, what it does, price, how much the price goes up each time, how many times
const WARES := {
	"card": ["A card", "Three to choose from, right now.", 140, 70, 3],
	"gun": ["A gun", "Three to choose from, for Kit or for Echo.", 100, 60, 3],
	"style": ["A lesson", "Echo learns one more way to fight.", 90, 60, 2],
	"blade": ["Whetstone", "Your blade hits 20% harder.", 90, 60, 3],
	"guns": ["Bright powder", "Your guns hit 20% harder.", 90, 60, 3],
	"speed": ["Quick feet", "You run 8% faster.", 70, 60, 2],
	"heart": ["Spare heart", "One more heart.", 120, 70, 2],
}
var run := {}; var prefs := {}   # the run you were in when the game was closed (run.gd fills it), and your settings (prefs.gd)
var gems := 0; var light := 0; var paid := {}; var owned := {}; var bought := {}; var runs := 0; var wins := 0; var best := 0; var keep := true
signal changed
signal came   # a save was read

func has(id: String) -> bool: return owned.has(id)
func flasks() -> int: return 1 + int(has("flask")) + int(has("flask2"))
func left(id: String) -> int: return 0 if has(id) else int(GOODS[id][2]) - int(paid.get(id, 0))
func on_sale(id: String) -> bool: return not has(id) and (GOODS[id][3] == "" or has(GOODS[id][3]))

## Put some Light into something. It counts from the first drop, and it stays there. Returns how much went in.
func pour(id: String, n: int) -> int:
	if not on_sale(id): return 0
	n = mini(n, mini(light, left(id))); if n <= 0: return 0
	light -= n; paid[id] = int(paid.get(id, 0)) + n
	if left(id) <= 0: owned[id] = true
	changed.emit(); return n

func price(id: String) -> int: return int(WARES[id][2]) + int(WARES[id][3]) * int(bought.get(id, 0))
func can_buy(id: String) -> bool: return int(bought.get(id, 0)) < int(WARES[id][4])
func buy(id: String) -> bool:
	if not can_buy(id) or gems < price(id): return false
	gems -= price(id); bought[id] = int(bought.get(id, 0)) + 1; return true

## A new run: this run's money and what it bought are gone. Light you still carry comes with you.
func new_run() -> void: gems = 0; bought.clear(); run = {}; runs += 1; changed.emit()
## Going down costs what you carry. What you paid in stays.
func lost() -> void: gems = 0; light = 0; bought.clear(); run = {}; changed.emit(); tick(9.0)   # written at once: closing the game cannot undo it

# --- keeping it

## There can be two saves: one in this browser, and one the page keeps for you, which may take a while to answer.
## stamp: when this one was last changed. base: how the page's save stood when the two last agreed, so Light found since then is added, never lost or counted twice.
var stamp := 0; var base := [0, 0]; var agreed := false; var dirty := false; var rest := 0.0; var told := ""
func _init() -> void: changed.connect(func() -> void: dirty = true); told = _content()

func pack() -> Dictionary: return {"v": 1, "at": stamp, "base": base.duplicate(), "light": light, "paid": paid.duplicate(), "owned": owned.keys(), "runs": runs, "wins": wins, "best": best, "run": run.duplicate(true), "set": prefs.duplicate(true)}
func _content() -> String: var d := pack(); d.erase("at"); d.erase("base"); return JSON.stringify(d)
static func num(x: Variant, most := 99999) -> int: return clampi(int(x), 0, most) if x is float or x is int else 0
## Two saves of the same game become one: whatever is further along wins, so nothing that was paid for is ever lost.
func take_in(d: Dictionary, far := false) -> void:
	if num(d.get("v")) != 1: return
	var o: Variant = d.get("owned"); if o is Array: for id: Variant in o: if id is String and GOODS.has(id): owned[id] = true
	var p: Variant = d.get("paid")
	if p is Dictionary: for id: Variant in p: if id is String and GOODS.has(id): paid[id] = maxi(int(paid.get(id, 0)), num(p[id], GOODS[id][2]))
	for id: String in GOODS: if int(paid.get(id, 0)) >= int(GOODS[id][2]): owned[id] = true
	var at := num(d.get("at"), 1 << 40); var has_ := num(d.get("light"))
	if not far:
		if at > stamp: stamp = at; light = has_; var q: Variant = d.get("base"); base = [num(q[0], 1 << 40), num(q[1])] if q is Array and q.size() == 2 else [0, 0]; _latest(d)
	elif at > base[0]:
		if at > stamp: _latest(d)   # the run and the settings cannot be added up. The newer ones count
		light = maxi(0, has_ + light - int(base[1])); stamp = maxi(stamp, at); base = [at, has_]
	runs = maxi(runs, num(d.get("runs"))); wins = maxi(wins, num(d.get("wins"))); best = maxi(best, num(d.get("best")))

func _latest(d: Dictionary) -> void:
	var r: Variant = d.get("run"); run = r if r is Dictionary else {}; var s: Variant = d.get("set"); if s is Dictionary and s.size(): prefs = s

## Called all the time. Writes at most once a second, and only when something changed.
func tick(dt: float) -> void:
	if not keep: return
	rest += dt; if rest < 1.0: return
	rest = 0.0; ask(); if dirty: dirty = false; if _content() != told: save()
func save() -> void:
	if not keep: return
	dirty = false; stamp = maxi(stamp + 1, int(Time.get_unix_time_from_system())); told = _content(); if agreed: base = [stamp, light]
	var words := JSON.stringify(pack()); var f := FileAccess.open(FILE + ".new", FileAccess.WRITE)   # beside the old one first: if the power goes in this moment, one of the two is whole
	if f:
		f.store_string(words); f.close()
		if DirAccess.rename_absolute(FILE + ".new", FILE) != OK: f = FileAccess.open(FILE, FileAccess.WRITE); if f: f.store_string(words); f.close()
	if OS.has_feature("web"): JavaScriptBridge.get_interface("window").keepSave(words)
func load_saved() -> void:
	if not keep: return
	for name_: String in [FILE, FILE + ".new"]:
		if stamp == 0 and FileAccess.file_exists(name_): _read(FileAccess.get_file_as_string(name_))
	ask()
## In the browser the page looks after the save. It hands over each answer once: L and the save in this browser, or F and the one the page keeps.
func ask() -> void:
	if not OS.has_feature("web"): return
	var s: Variant = JavaScriptBridge.get_interface("window").giveSave(); if s is String and s != "": _read(s.substr(1), s[0] == "F")   # not eval: pages often forbid it
func _read(s: String, far := false) -> void:
	var was := _content(); var j := JSON.new(); var d: Dictionary = j.data if s != "" and j.parse(s) == OK and j.data is Dictionary else {}
	take_in(d, far); if far: agreed = true
	if far: told = ""; dirty = _content() != _as_content(d) and _content() != _as_content({})   # the page's save is behind: tell it
	else: told = _content(); dirty = false
	if _content() != was: came.emit()
func _as_content(d: Dictionary) -> String: var q = get_script().new(); q.take_in(d); return q._content()
