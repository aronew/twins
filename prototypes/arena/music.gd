extends Node
## Which music plays when. Every piece has layers of the same length that run side by side: a always, b in a fight or once a boss is
## angry, and e, Echo's own voice, only while Echo is out. All of them are finished tracks, cut into layers by
## music/make/layers.py.
## In a browser the game's own mixer would crackle, so there the page plays the music (web/shell.html) and this only says what and how loud.

const PLACES := {0: "meadow", 1: "ruins", 2: "home", 3: "court", 4: "wharf", 7: "ruins", 8: "ruins"}      # by the look of the level
const FIGHTS := {"bramble": "guard", "kasa": "guard", "tatsu": "guard", "tempest": "tempest", "vesper": "vesper", "aurelion": "aurelion"}
const AIR := {0: "air0", 1: "air1", 2: "air2", 3: "air3", 4: "air4", 5: "air5", 6: "air6", 7: "air1", 8: "air1"}       # the place itself: wind, birds, water, rain. Under the music, also by the look of the level
const LAYERS := {"home": "ae", "won": "a", "lost": "a", "air0": "a", "air1": "a", "air2": "a", "air3": "a", "air4": "a", "air5": "a", "air6": "a"}                             # all the others have a, b and e
const LONG := {"home": 3763200, "meadow": 3984565, "ruins": 3892966, "court": 3386880, "wharf": 3938233, "air0": 1146600, "air1": 1146600, "air2": 1146600, "air3": 1146600, "air4": 1146600, "air5": 1146600, "air6": 1146600, "guard": 3870720, "tempest": 3892966, "vesper": 3628800, "aurelion": 3848727}   # samples, 44100 a second
const LOUD := {"a": 1.0, "b": 1.0, "e": .95}; const UNDER := 0.70; const BOSS := 1.25; const BREEZE := .5                      # so that in a fight the hits are louder than the music
var A; var web: JavaScriptObject; var bus := -1; var cur := ""; var on := {}; var wait := 0.0; var was_down := false; var said := {}; var soft: AudioEffectLowPassFilter; var hush := 0.0; var under := 0.0; var air := ""

func setup(arena) -> void:
	A = arena
	if OS.has_feature("web"): web = JavaScriptBridge.get_interface("TwinsMusic"); return
	bus = AudioServer.get_bus_index("Music")
	if bus < 0: bus = AudioServer.bus_count; AudioServer.add_bus(bus); AudioServer.set_bus_name(bus, "Music"); AudioServer.set_bus_send(bus, "Master"); AudioServer.add_bus_effect(bus, AudioEffectLowPassFilter.new())
	soft = AudioServer.get_bus_effect(bus, 0); soft.cutoff_hz = 20000

func layers(id: String) -> String: return LAYERS.get(id, "abe")
## What should be playing now. "" is silence.
func pick() -> String:
	if A.mode == "test" and not A.has_meta("music") or A.kit.state == A.kit.DOWN: return ""
	var b = A.boss
	if is_instance_valid(b) and not b.idle and b.kind in FIGHTS: return "" if b.gone or b.act == "dying" else FIGHTS[b.kind]
	return PLACES.get(A.world.look, "")
func in_fight() -> bool:
	var b = A.boss; if is_instance_valid(b) and not b.idle and b.kind in FIGHTS: return b.angry
	return A.run_.phase == "fight" if A.run_.on else A.foes.any(func(f: Node3D) -> bool: return not f.gone and f.live)

## A guard or a boss is beaten.
func beaten() -> void: _once("won"); wait = 4.2

func tick(dt: float) -> void:
	if bus < 0 and web == null: return
	var down: bool = A.kit.state == A.kit.DOWN; if down and not was_down and A.mode != "test": _once("lost"); wait = 2.0
	was_down = down; wait -= dt; var to := pick() if wait <= 0 or is_instance_valid(A.boss) else ""
	if to != cur:
		if cur in on: on[cur].to = 0.0; on[cur].sec = 1.4 if to != "" and not to in FIGHTS.values() else .35
		if to != "": if not to in on: _start(to)
		if to in on: on[to].to = 1.0; on[to].sec = .05 if to in FIGHTS.values() else 1.2
		cur = to
	var fight := in_fight()
	for id: String in on.keys():
		if id == air: continue
		var p: Dictionary = on[id]; p.gain = move_toward(p.gain, p.to, dt / p.sec)
		for k: String in p.vol:
			var want := 1.0
			if k == "b": want = 1.0 if fight and id == cur else 0.0
			elif k == "e": want = 1.0 if A.echo.on and id == cur else 0.0
			p.vol[k] = move_toward(p.vol[k], want, dt / ((.07 if k == "e" else .30) if want > p.vol[k] else (.55 if k == "e" else 1.8))); _level(id, k, p.vol[k] * p.gain * LOUD[k] * (BOSS if id in FIGHTS.values() else 1.0))
		if p.gain <= 0 and p.to <= 0: _stop(id)
	# a card to choose, or a pause: as if from under water. And everything makes room for Twin Strike
	hush = move_toward(hush, 1.0 if A.paused and not (A.auto and A.menu.scenic()) or A.cards.open else 0.0, dt * 5)
	# a super charging, a perfect dodge, a hit you took: the music sinks away for a moment, and a big blow pushes it down (Sfx.DIP)
	var want := .62 if A.kit.state == A.kit.NOVA and not A.kit.thrown else .5 if A.slip_t > 0 else .45 if A.sfx.last.get("hurt", -9.0) > A.sfx.clock - .25 else 0.0
	under = move_toward(under, want, dt * (9.0 if want > under else 2.2))
	_master(UNDER * pow(float(T.v.music), 1.6) * (1.0 - .35 * hush) * (1.0 - A.sfx.dip) * (.55 if A.twin_t >= 0 and not A.twin_hit else 1.0), maxf(hush, under)); _breeze(dt, fight)

## The island itself: louder when nothing else is going on.
func _breeze(dt: float, fight: bool) -> void:
	var to: String = AIR.get(A.world.look, "") if A.mode != "test" or A.has_meta("music") else ""
	if to != air:
		if air in on: _stop(air)
		air = to; if to != "": _start(to); on[to].to = 1.0
	if air == "" or not air in on: return
	var p: Dictionary = on[air]; p.gain = move_toward(p.gain, (.45 if fight else 1.0) * (1.0 - .5 * hush), dt / 1.5); _level(air, "a", p.gain * BREEZE * float(T.v.sound) * (1.0 - .6 * A.sfx.dip))

func _stream(id: String, k: String) -> AudioStreamOggVorbis: var s: AudioStreamOggVorbis = load("res://music/%s_%s.ogg" % [id, k]); return s
func _start(id: String) -> void:
	var p := {"gain": 0.0, "to": 1.0, "sec": 1.0, "vol": {}}; for k in layers(id): p.vol[k] = 1.0 if k == "a" else 0.0
	on[id] = p
	if web: web.start(id, layers(id), float(LONG[id]) / 44100.0); return
	var all := AudioStreamSynchronized.new(); all.stream_count = p.vol.size(); var i := 0
	for k: String in p.vol: var s := _stream(id, k); s.loop = true; all.set_sync_stream(i, s); all.set_sync_stream_volume(i, -60.0); i += 1
	p.all = all; p.player = AudioStreamPlayer.new(); add_child(p.player); p.player.bus = "Music" if not id.begins_with("air") else "Master"; p.player.stream = all; p.player.play()
func _stop(id: String) -> void:
	if web: web.stop(id)
	else: on[id].player.queue_free()
	on.erase(id); for q: String in said.keys(): if q.begins_with(id): said.erase(q)
## Say it only when it changes.
func _level(id: String, k: String, v: float) -> void:
	if absf(said.get(id + k, -1.0) - v) < .004 and (v > 0 or said.get(id + k, -1.0) == 0): return
	said[id + k] = v
	if web: web.level(id, k, v)
	else: on[id].all.set_sync_stream_volume(layers(id).find(k), linear_to_db(maxf(v, .001)))
func _master(v: float, under: float) -> void:
	if absf(said.get("*", -1.0) - v) < .004 and absf(said.get("~", -1.0) - under) < .01: return
	said["*"] = v; said["~"] = under
	if web: web.master(v, under)
	else: AudioServer.set_bus_volume_linear(bus, v); soft.cutoff_hz = 20000.0 * pow(.045, under)
func _once(id: String) -> void:
	if web: web.once(id); return
	if bus < 0: return
	var p := AudioStreamPlayer.new(); add_child(p); p.bus = "Music"; p.stream = _stream(id, "a"); p.finished.connect(p.queue_free); p.play()

const T := preload("res://tune.gd")
