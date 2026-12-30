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
## Three games side by side, each with its own Light, upgrades and run. Your settings are the same in all of them.
const SLOTS := 3
var games: Array = [Game.new(), Game.new(), Game.new()]; var now := 0   # now: the one you play
var gems := 0; var bought := {}; var keep := true; var prefs := {}   # prefs: your settings (prefs.gd)
var light: int:
	get: return games[now].light
	set(x): games[now].light = x
var paid: Dictionary:
	get: return games[now].paid
	set(x): games[now].paid = x
var owned: Dictionary:
	get: return games[now].owned
	set(x): games[now].owned = x
var run: Dictionary:   # the run you were in when the game was closed (run.gd fills it)
	get: return games[now].run
	set(x): games[now].run = x
var runs: int:
	get: return games[now].runs
	set(x): games[now].runs = x
var wins: int:
	get: return games[now].wins
	set(x): games[now].wins = x
var best: int:
	get: return games[now].best
	set(x): games[now].best = x
var learnt: bool:   # the lesson
	get: return games[now].learnt
	set(x): games[now].learnt = x
var stamp: int:
	get: return games[now].stamp
	set(x): games[now].stamp = x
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

## There can be two saves: one in this browser, and one the page keeps for you, which may take a while to answer. Each game is brought together on its own.
class Game extends RefCounted:
	## stamp: when this one was last changed. base: how the page's save stood when the two last agreed, so Light found since then is added, never lost or counted twice.
	## gen: how often this slot has been emptied. A game from before that is gone, wherever it still turns up.
	var light := 0; var paid := {}; var owned := {}; var runs := 0; var wins := 0; var best := 0; var run := {}; var learnt := false; var stamp := 0; var base := [0, 0]; var gen := 0; var told := ""
	static func num(x: Variant, most := 99999) -> int: return clampi(int(x), 0, most) if x is float or x is int else 0
	func used() -> bool: return learnt or runs > 0 or light > 0 or best > 0 or paid.size() > 0 or owned.size() > 0
	func pack() -> Dictionary: return {"at": stamp, "base": base.duplicate(), "gen": gen, "light": light, "paid": paid.duplicate(), "owned": owned.keys(), "runs": runs, "wins": wins, "best": best, "learnt": int(learnt), "run": run.duplicate(true)}
	func content() -> String: var d := pack(); d.erase("at"); d.erase("base"); return JSON.stringify(d)
	## Two saves of the same game become one: whatever is further along wins, so nothing that was paid for is ever lost.
	func take_in(d: Dictionary, far: bool) -> void:
		var g := num(d.get("gen")); if g < gen: return
		if g > gen:
			if gen > 0 or base[0] > 0: light = 0; paid = {}; owned = {}; runs = 0; wins = 0; best = 0; run = {}; learnt = false; stamp = 0; base = [0, 0]   # this one was emptied somewhere else. If the two have never agreed, it is only a game begun before the page answered: that counts
			gen = g
		var o: Variant = d.get("owned"); if o is Array: for id: Variant in o: if id is String and GOODS.has(id): owned[id] = true
		var p: Variant = d.get("paid")
		if p is Dictionary: for id: Variant in p: if id is String and GOODS.has(id): paid[id] = maxi(int(paid.get(id, 0)), num(p[id], GOODS[id][2]))
		for id: String in GOODS: if int(paid.get(id, 0)) >= int(GOODS[id][2]): owned[id] = true
		var at := num(d.get("at"), 1 << 40); var has_ := num(d.get("light")); var r: Variant = d.get("run"); if not r is Dictionary: r = {}
		if not far:
			if at > stamp: stamp = at; light = has_; var q: Variant = d.get("base"); base = [num(q[0], 1 << 40), num(q[1])] if q is Array and q.size() == 2 else [0, 0]; run = r
		elif at > base[0]:
			if at > stamp: run = r   # a run cannot be added up. The newer one counts
			light = maxi(0, has_ + light - int(base[1])); stamp = maxi(stamp, at); base = [at, has_]
		runs = maxi(runs, num(d.get("runs"))); wins = maxi(wins, num(d.get("wins"))); best = maxi(best, num(d.get("best"))); learnt = learnt or num(d.get("learnt")) > 0

var set_at := 0; var agreed := false; var dirty := false; var rest := 0.0; var told := ""; var set_told := ""; var settled := false   # set_at: when the settings, or the slot, were last changed. settled: you have picked a slot, so an answer that comes late does not take you to another
func _init() -> void:
	changed.connect(func() -> void: dirty = true); told = _content(); set_told = _settings(); for g: Game in games: g.told = g.content()

## The first game stands where the only one used to be, so a save from before there were slots is simply slot 1.
func pack() -> Dictionary: var d: Dictionary = games[0].pack(); d.merge({"v": 1, "set": prefs.duplicate(true), "set_at": set_at, "slot": now, "more": [games[1].pack(), games[2].pack()]}); return d
func _settings() -> String: return JSON.stringify([prefs, now])
func _content() -> String: return _settings() + "".join(games.map(func(g: Game) -> String: return g.content()))
static func num(x: Variant, most := 99999) -> int: return Game.num(x, most)
func take_in(d: Dictionary, far := false) -> void:
	if num(d.get("v")) != 1: return
	var s: Variant = d.get("set"); if s is Dictionary and num(s.get("learnt")) and not d.has("gen"): d = d.duplicate(); d.learnt = 1   # that is where it was before there were slots
	games[0].take_in(d, far); var m: Variant = d.get("more"); if m is Array: for i in mini(m.size(), SLOTS - 1): if m[i] is Dictionary: games[i + 1].take_in(m[i], far)
	var at := num(d.get("set_at", d.get("at")), 1 << 40); if at <= set_at: return
	set_at = at; if s is Dictionary and s.size(): prefs = s; prefs.erase("learnt")
	if not settled: now = clampi(num(d.get("slot")), 0, SLOTS - 1)

## Play another one of the three. What belongs to a run goes with the run (run.gd writes it down before).
func choose(i: int) -> void:
	settled = true; if i == now: return
	now = i; gems = 0; bought = {}; changed.emit()
## Empty a slot. It stays empty wherever this save is. Only as long as the page has not said what it keeps, nobody can know what would be lost there: then it is emptied here alone.
func empty(i: int) -> void:
	var g := Game.new(); if agreed or not OS.has_feature("web"): g.gen = games[i].gen + 1
	else: g.gen = games[i].gen; g.told = g.content()
	games[i] = g
	if i == now: gems = 0; bought = {}; now = latest()
	changed.emit(); tick(9.0)
## The slot you played last. If all are empty, the first.
func latest() -> int:
	var out := 0
	for i in SLOTS: if games[i].used() and (not games[out].used() or games[i].stamp > games[out].stamp): out = i
	return out

## Called all the time. Writes at most once a second, and only when something changed.
func tick(dt: float) -> void:
	if not keep: return
	rest += dt; if rest < 1.0: return
	rest = 0.0; ask(); if dirty: dirty = false; if _content() != told: save()
## What has changed since the last time gets the time of today, slot by slot.
func written() -> String:
	dirty = false; var t := int(Time.get_unix_time_from_system()); told = _content(); if _settings() != set_told: set_told = _settings(); set_at = maxi(set_at + 1, t)
	for g: Game in games:
		if g.content() != g.told: g.told = g.content(); g.stamp = maxi(g.stamp + 1, t)
		if agreed: g.base = [g.stamp, g.light]
	return JSON.stringify(pack())
func save() -> void:
	if not keep: return
	var words := written(); var f := FileAccess.open(FILE + ".new", FileAccess.WRITE)   # beside the old one first: if the power goes in this moment, one of the two is whole
	if f:
		f.store_string(words); f.close()
		if DirAccess.rename_absolute(FILE + ".new", FILE) != OK: f = FileAccess.open(FILE, FileAccess.WRITE); if f: f.store_string(words); f.close()
	if OS.has_feature("web"): JavaScriptBridge.get_interface("window").keepSave(words)
func load_saved() -> void:
	if not keep: return
	var none := told
	for name_: String in [FILE, FILE + ".new"]:
		if told == none and FileAccess.file_exists(name_): _read(FileAccess.get_file_as_string(name_))
	ask()
## In the browser the page looks after the save. It hands over each answer once: L and the save in this browser, or F and the one the page keeps.
func ask() -> void:
	if not OS.has_feature("web"): return
	var s: Variant = JavaScriptBridge.get_interface("window").giveSave(); if s is String and s != "": _read(s.substr(1), s[0] == "F")   # not eval: pages often forbid it
func _read(s: String, far := false) -> void:
	var was := _content(); var j := JSON.new(); var d: Dictionary = j.data if s != "" and j.parse(s) == OK and j.data is Dictionary else {}
	take_in(d, far); if far: agreed = true
	var q = get_script().new(); q.take_in(d); for i in SLOTS: games[i].told = games[i].content() if not far or games[i].content() == q.games[i].content() else ""   # whatever the page does not have yet is new
	set_told = _settings() if not far or _settings() == q._settings() else ""
	if far: told = ""; dirty = _content() != q._content() and _content() != get_script().new()._content()   # the page's save is behind: tell it
	else: told = _content(); dirty = false
	if _content() != was: came.emit()
