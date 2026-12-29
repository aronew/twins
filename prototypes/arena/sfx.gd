extends Node
## Every sound in the game, who may speak when, and from where.
## The files in sounds/ are the real thing: several takes of each, so that nothing repeats itself exactly (sounds/make builds them).

const T := preload("res://tune.gd")
const REAL := ["aurelion", "beam", "bell", "bloom", "bolt", "boom", "bounce", "bramble", "bramble2", "catch", "charge", "clang", "clap", "crack", "cross", "cut", "dash", "daze", "dig", "disc", "draw", "echo", "fall", "finish", "foe", "full", "gem", "growl", "hard", "hit", "hitbig", "hum", "hurl", "hurt", "kasa", "kick", "land", "laser", "launch", "leap", "loaded", "lob", "long", "mark", "meteor", "near", "nova", "pop", "popbig", "ray", "shot", "shot2", "slam", "slice", "slip", "snap", "splash", "splat", "step", "stepstone", "stepwood", "stone", "strike", "swap", "sweep", "swing", "swing3", "tatsu", "tatsu2", "tempest", "tick", "tock", "toll", "twin", "vesper", "warn", "wave", "zap", "zip"]
static var takes := {}; static var fetch: Array = []   # fetched one per frame behind the start screen, or the moment one is needed

const SMALL := ["shot", "shot2", "hit", "hard", "foe", "splat", "pop", "boom", "cross", "tick", "gem", "near", "step", "stepstone", "stepwood", "hum", "stone", "tock", "beam"]   # heard all the time: these step back for anything that matters
const HEAVY := ["loaded", "hitbig", "strike", "launch"]   # one is a blow, but five a second would be a wall: each gets softer when it follows another
const FIRST := ["warn", "hurt", "nova", "twin", "finish", "slip", "snap", "crack", "bramble", "kasa", "tatsu", "tempest", "vesper", "aurelion", "charge", "hurl", "meteor", "full"]                            # these always get a voice
const MOST := {"shot": 4, "shot2": 3, "hit": 4, "pop": 4, "splat": 2, "gem": 3, "step": 2, "stepstone": 2, "stepwood": 2, "boom": 3, "hum": 4, "beam": 4}                                                      # how many of one kind at once; 3 for the others
const TUNED := ["gem", "mark", "tick", "full"]                                                                                                          # these play tunes, so their pitch is kept exactly
# how far the music steps back for a big moment, for how long, and how slowly it returns. The ball in the air is the quiet before the blow
const DIP := {"hurt": [.55, .10, .50], "charge": [.45, .55, .5], "hurl": [.88, .40, .30], "nova": [.60, .45, 1.3], "twin": [.65, .45, 1.2], "finish": [.35, .15, .60], "meteor": [.35, .12, .60], "slam": [.18, .05, .30], "crack": [.22, .06, .35], "snap": [.35, .12, .50], "popbig": [.28, .08, .40], "launch": [.15, .04, .25], "warn": [.14, .12, .30], "bramble": [.30, .60, .60], "kasa": [.30, .60, .60], "tatsu": [.30, .60, .60], "tempest": [.35, .80, .70], "vesper": [.35, .80, .70], "aurelion": [.40, .80, .70], "strike": [.25, .10, .40], "laser": [.22, .40, .40]}
const HUSH := {"hurt": [.30, .30], "nova": [.40, .50], "twin": [.40, .50], "charge": [.55, .70], "finish": [.55, .30], "meteor": [.60, .25], "slip": [.65, .40], "warn": [.62, .28], "snap": [.6, .3], "bramble": [.6, .5], "kasa": [.6, .5], "tatsu": [.6, .5], "tempest": [.55, .6], "vesper": [.55, .6], "aurelion": [.55, .6]}   # how quiet the small ones are after it, for how long

var A; var middle: Array[AudioStreamPlayer] = []; var around: Array[AudioStreamPlayer2D] = []; var talk := {}   # talk: who is speaking: player -> [name, how much it matters, when it began]
var last := {}; var heat := {}; var before := {}; var volume := .8; var dip := 0.0; var dip_hold := 0.0; var dip_back := .5; var hush := 1.0; var hush_t := 0.0; var clock := 0.0; var dice := RandomNumberGenerator.new(); var said: Array = []; var note := false   # note: write down what is said, for the checks

func _ready() -> void:
	# a limiter keeps the biggest moments from crackling. In a browser the page does the same (web/shell.html)
	if AudioServer.get_bus_effect_count(0) == 0: var l := AudioEffectHardLimiter.new(); l.ceiling_db = -.8; l.pre_gain_db = 0.0; AudioServer.add_bus_effect(0, l)
	for i in 16: var p := AudioStreamPlayer.new(); add_child(p); middle.append(p)
	for i in 20: var p := AudioStreamPlayer2D.new(); p.max_distance = 1000000; p.panning_strength = 2.0; add_child(p); around.append(p)
	if takes.size(): return
	fetch = REAL.duplicate()

func _process(d: float) -> void:
	clock += d
	if fetch.size(): _fetch(fetch[0])
	if dip_hold > 0: dip_hold -= d
	else: dip = move_toward(dip, 0.0, d / dip_back)
	hush_t -= d

func ready_() -> bool: return fetch.is_empty()

func _fetch(name_: String) -> void:
	fetch.erase(name_); var all: Array = []
	while ResourceLoader.exists("res://sounds/%s_%d.wav" % [name_, all.size()]):
		var s: AudioStream = load("res://sounds/%s_%d.wav" % [name_, all.size()]); all.append(s)
		if OS.has_feature("web") and not AudioServer.is_stream_registered_as_sample(s): AudioServer.register_stream_as_sample(s)   # so that the first time one is heard costs nothing
	takes[name_] = all

## Something Kit does, or something for you alone: from the middle.
## vary: how much the pitch wanders. gap: ignore repeats sooner than this.
func play(name_: String, loud := 1.0, pitch := 1.0, vary := .06, gap := .03) -> void: _say(name_, loud, pitch, vary, gap, Vector3.INF)
## Something that happens in the world: from where it is on screen, and softer from far away.
func at(where: Vector3, name_: String, loud := 1.0, pitch := 1.0, vary := .06, gap := .03) -> void: _say(name_, loud, pitch, vary, gap, where)

## A bullet of yours lands. Small enemies answer higher and big ones lower, metal and stone knock. The first ones are the loudest:
## a long burst sinks into a soft patter that leaves room for everything else. small: guns that hit without a pause.
func hit(f: Node3D, small: bool, hot: bool, who: String) -> void:
	var size: float = clampf(f.r, .3, 1.6); var up: float = lerpf(1.22, .82, (size - .3) / 1.3); var k: float = (.55 if small else 1.0) * (1.0 if who == "kit" else .55) * float(T.v.hits)
	if hot: at(f.pos, "hitbig", .95 * k, up)
	else: at(f.pos, "hard" if f.dry and not f.paper else "hit", k, up, .07, .05)

func _say(name_: String, loud: float, pitch: float, vary: float, gap: float, where: Vector3) -> void:
	var now := clock
	if volume <= 0 or now - float(last.get(name_, -9.0)) < gap: return
	last[name_] = now; var s := _take(name_); if not s: return
	var small := name_ in SMALL; var h: Array = heat.get(name_, [0.0, now]); var warm: float = h[0] * exp(-(now - float(h[1])) / .35); heat[name_] = [warm + 1.0, now]
	var v := loud * volume * .56
	if small: v *= (hush if hush_t > 0 else 1.0) / sqrt(1.0 + warm * .30)
	elif name_ in HEAVY: v /= sqrt(1.0 + warm * .60)
	if not name_ in TUNED: pitch = pow(pitch, .6)   # a real sound pulled too far up or down stops sounding real
	var flat: bool = where == Vector3.INF or not A or not A.cam.is_inside_tree()
	if not flat:
		var far: float = Vector2(where.x - A.focus.x, where.z - A.focus.z).length(); v *= 1.0 - (.55 if small else .30) * smoothstep(7.0, 20.0, far)
		if A.slip_t > 0: pitch *= .82   # the world is slow, and it sounds slow
	var p: Node = _voice(middle if flat else around, name_, 0 if small else 2 if name_ in FIRST else 1, now); if not p: return
	if not flat: p.global_position = A.cam.unproject_position(where)
	p.stream = s; p.volume_db = linear_to_db(maxf(v * (1.0 if flat else 2.0), .0001)); p.pitch_scale = maxf(.1, pitch * dice.randf_range(1 - vary, 1 + vary)); p.play()
	if note: said.append([name_, now, v, where])
	if DIP.has(name_) and loud >= .5:
		var q: Array = DIP[name_]; var deep: float = q[0] * minf(1.0, loud)
		if deep >= dip or name_ in ["nova", "twin"]: dip = deep; dip_hold = q[1]; dip_back = q[2]
	if HUSH.has(name_) and loud >= .5 and (hush_t <= 0 or HUSH[name_][0] <= hush): hush = HUSH[name_][0]; hush_t = HUSH[name_][1]

## Never the same take twice in a row.
func _take(name_: String) -> AudioStream:
	if name_ in fetch: _fetch(name_)
	if not takes.has(name_): return null
	var all: Array = takes[name_]; if all.is_empty(): return null
	var i := dice.randi() % all.size(); if all.size() > 1 and i == int(before.get(name_, -1)): i = (i + 1 + dice.randi() % (all.size() - 1)) % all.size()
	before[name_] = i; return all[i]

## A free voice. If its kind already speaks often enough, the oldest of them; if all are busy, the least important, the oldest first.
func _voice(from: Array, name_: String, matters: int, now: float) -> Node:
	var free_: Node; var same := 0; var oldest: Node; var least: Node
	for p: Node in from:
		if p.playing:
			var t: Array = talk[p]
			if t[0] == name_: same += 1; if not oldest or t[2] < talk[oldest][2]: oldest = p
			if t[1] <= matters and (not least or t[1] < talk[least][1] or t[1] == talk[least][1] and t[2] < talk[least][2]): least = p
		elif not free_: free_ = p
	var p: Node = oldest if same >= int(MOST.get(name_, 3)) else free_ if free_ else least
	if p: talk[p] = [name_, matters, now]
	return p
