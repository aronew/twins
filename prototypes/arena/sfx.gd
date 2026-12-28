extends Node
## Every sound in the game, who may speak when, and from where.
## The files in sounds/ are the real thing: several takes of each, so that nothing repeats itself exactly (sounds/make builds them).
## What has no file yet, the guns, bosses and islands of later levels, is still made from maths when the game starts.

const RATE := 22050; const T := preload("res://tune.gd")
const REAL := ["boom", "charge", "clang", "crack", "cross", "cut", "dash", "daze", "dig", "draw", "echo", "fall", "finish", "foe", "full", "gem", "hard", "hit", "hitbig", "hurl", "hurt", "kick", "land", "launch", "leap", "loaded", "mark", "meteor", "near", "nova", "pop", "popbig", "shot", "shot2", "slam", "slice", "slip", "snap", "splat", "step", "stepstone", "stepwood", "swap", "swing", "swing3", "tick", "twin", "warn", "wave"]
static var takes := {}; static var bank := {}; static var todo := {}; static var fetch: Array = []   # fetched and made one per frame behind the start screen, or the moment one is needed

const SMALL := ["shot", "shot2", "hit", "hard", "foe", "splat", "pop", "boom", "cross", "tick", "gem", "near", "step", "stepstone", "stepwood", "hum", "stone", "tock", "beam"]   # heard all the time: these step back for anything that matters
const FIRST := ["warn", "hurt", "nova", "twin", "finish", "slip", "snap", "crack", "roar", "charge", "hurl", "meteor", "full"]                            # these always get a voice
const MOST := {"shot": 4, "shot2": 3, "hit": 4, "pop": 4, "splat": 2, "gem": 3, "step": 2, "stepstone": 2, "stepwood": 2, "boom": 3}                                                      # how many of one kind at once; 3 for the others
const TUNED := ["gem", "mark", "tick", "full"]                                                                                                          # these play tunes, so their pitch is kept exactly
# how far the music steps back for a big moment, for how long, and how slowly it returns. The ball in the air is the quiet before the blow
const DIP := {"hurt": [.55, .10, .50], "charge": [.45, .55, .5], "hurl": [.88, .40, .30], "nova": [.60, .45, 1.3], "twin": [.65, .45, 1.2], "finish": [.35, .15, .60], "meteor": [.35, .12, .60], "slam": [.18, .05, .30], "crack": [.22, .06, .35], "snap": [.35, .12, .50], "popbig": [.28, .08, .40], "launch": [.15, .04, .25], "warn": [.14, .12, .30]}
const HUSH := {"hurt": [.30, .30], "nova": [.40, .50], "twin": [.40, .50], "charge": [.55, .70], "finish": [.55, .30], "meteor": [.60, .25], "slip": [.65, .40], "warn": [.62, .28], "snap": [.6, .3]}   # how quiet the small ones are after it, for how long

var A; var middle: Array[AudioStreamPlayer] = []; var around: Array[AudioStreamPlayer2D] = []; var talk := {}   # talk: who is speaking: player -> [name, how much it matters, when it began]
var last := {}; var heat := {}; var before := {}; var volume := .8; var dip := 0.0; var dip_hold := 0.0; var dip_back := .5; var hush := 1.0; var hush_t := 0.0; var clock := 0.0; var dice := RandomNumberGenerator.new(); var said: Array = []; var note := false   # note: write down what is said, for the checks

func _ready() -> void:
	# a limiter keeps the biggest moments from crackling. In a browser the page does the same (web/shell.html)
	if AudioServer.get_bus_effect_count(0) == 0: var l := AudioEffectHardLimiter.new(); l.ceiling_db = -.8; l.pre_gain_db = 0.0; AudioServer.add_bus_effect(0, l)
	for i in 16: var p := AudioStreamPlayer.new(); add_child(p); middle.append(p)
	for i in 20: var p := AudioStreamPlayer2D.new(); p.max_distance = 1000000; p.panning_strength = 2.0; add_child(p); around.append(p)
	if takes.size() or todo.size(): return
	fetch = REAL.duplicate()
	# length, then layers of [kind, start Hz, end Hz, loudness, fade-out speed, delay]
	# kind: s sine, q square, n noise with the highs cut (Hz = where), h noise with the lows cut, m metal (a stack of clashing tones)
	_make("clap", .42, [["n", 5600, 300, .85, 13, 0], ["s", 150, 42, 1.0, 11, 0], ["h", 2500, 1200, .35, 34, 0]])
	_make("zap", .30, [["h", 6800, 2600, .55, 20, 0], ["q", 180, 70, .16, 18, 0], ["n", 5200, 900, .40, 24, 0]])
	_make("splash", .40, [["n", 2400, 500, .50, 10, 0], ["w", 900, 2600, .40, 9, 0], ["s", 320, 140, .20, 16, 0]])
	_make("bloom", .50, [["s", 784, 784, .12, 8, 0], ["s", 1175, 1175, .10, 8, .05], ["w", 2600, 5200, .20, 8, 0]])
	_make("long", .55, [["h", 5200, 1800, .60, 22, 0], ["s", 240, 46, 1.0, 12, 0], ["w", 6200, 1200, .55, 7, .01], ["m", 1320, 1310, .10, 8, .01]])
	_make("hum", .09, [["h", 3800, 2600, .26, 60, 0], ["s", 620, 240, .40, 52, 0]])
	_make("stone", .20, [["s", 520, 200, .60, 28, 0], ["h", 2600, 1400, .26, 50, 0], ["m", 1500, 1490, .06, 24, 0]])
	_make("tock", .16, [["m", 2100, 2090, .12, 22, 0], ["s", 900, 620, .30, 32, 0]])
	_make("lob", .30, [["s", 210, 430, .75, 13, 0], ["n", 900, 300, .45, 18, 0]])
	_make("beam", .22, [["s", 420, 424, .16, 7, 0], ["s", 632, 628, .09, 8, 0], ["h", 6000, 5000, .08, 9, 0]])
	_make("disc", .42, [["w", 1700, 3900, .60, 6, 0], ["m", 880, 900, .05, 6, 0]])
	_make("catch", .18, [["m", 1760, 1755, .12, 20, 0], ["h", 4200, 3000, .22, 44, 0]])
	_make("ray", 1.1, [["s", 170, 300, .55, 3.0, 0], ["s", 256, 452, .35, 3.4, .05], ["s", 340, 210, .22, 3.0, .32]])
	_make("zip", .50, [["w", 1500, 3300, .50, 5, 0], ["m", 1900, 2500, .05, 7, 0]])
	_make("bolt", .40, [["w", 6200, 900, .80, 10, 0], ["s", 520, 90, .60, 16, 0], ["h", 4600, 2600, .35, 30, 0]])
	_make("bell", 1.3, [["s", 523, 522, .22, 3.0, 0], ["s", 1318, 1316, .13, 4.5, 0], ["s", 2110, 2106, .07, 7, 0], ["s", 784, 783, .10, 3.4, .01], ["h", 5200, 4000, .12, 40, 0]])
	_make("growl", .42, [["q", 104, 78, .13, 7, 0], ["q", 157, 112, .09, 7, .02], ["h", 3000, 1800, .24, 26, .02], ["h", 3200, 2000, .22, 26, .10], ["h", 3400, 2200, .20, 26, .17]])
	_make("bounce", .24, [["m", 1900, 1890, .16, 15, 0], ["h", 4600, 3400, .24, 40, 0], ["w", 2200, 5400, .35, 16, 0]])
	_make("roar", 1.7, [["n", 1100, 260, 1.0, 1.5, 0], ["q", 82, 50, .30, 1.3, 0], ["q", 123, 71, .20, 1.6, .02], ["s", 118, 52, .85, 1.4, 0], ["m", 240, 150, .16, 2.0, .03], ["w", 420, 1500, .55, 1.4, .04]])

func _make(name_: String, sec: float, layers: Array) -> void: todo[name_] = [sec, layers]

func _process(d: float) -> void:
	clock += d
	if fetch.size(): _fetch(fetch[0])
	elif todo.size(): _build(todo.keys()[0])
	if dip_hold > 0: dip_hold -= d
	else: dip = move_toward(dip, 0.0, d / dip_back)
	hush_t -= d

func ready_() -> bool: return fetch.is_empty() and todo.is_empty()

func _fetch(name_: String) -> void:
	fetch.erase(name_); var all: Array = []
	while ResourceLoader.exists("res://sounds/%s_%d.wav" % [name_, all.size()]):
		var s: AudioStream = load("res://sounds/%s_%d.wav" % [name_, all.size()]); all.append(s)
		if OS.has_feature("web") and not AudioServer.is_stream_registered_as_sample(s): AudioServer.register_stream_as_sample(s)   # so that the first time one is heard costs nothing
	takes[name_] = all

func _build(name_: String) -> void:
	var sec: float = todo[name_][0]; var layers: Array = todo[name_][1]; todo.erase(name_)
	var n := int(sec * RATE); var data := PackedByteArray(); data.resize(n * 2); var mix := PackedFloat32Array(); mix.resize(n)
	for l: Array in layers:
		var phase := 0.0; var lp := 0.0; var lp2 := 0.0; var band := 0.0; var kind: String = l[0]; var f0: float = l[1]; var f1: float = l[2]; var loud: float = l[3]; var fade: float = l[4]; var skip := int(float(l[5]) * RATE); var tone: Array[float] = [0.0, 0.0, 0.0, 0.0]
		for i in range(skip, n):
			var t := float(i - skip) / RATE; var u := float(i - skip) / maxf(n - skip, 1); var f := f0 * pow(f1 / f0, u); var s := 0.0
			match kind:
				"n": var k := 1.0 - exp(-TAU * f / RATE); lp += (randf() * 2 - 1 - lp) * k; lp2 += (lp - lp2) * k; s = lp2 * 1.9
				"h": var x := randf() * 2 - 1; lp += (x - lp) * (1.0 - exp(-TAU * f / RATE)); s = (x - lp) * .8
				"w": var x := randf() * 2 - 1; var g := 2 * sin(PI * minf(f, 6500) / RATE); lp += g * band; var hi := x - lp - .32 * band; band += g * hi; s = band * .75 * sin(PI * minf(1, u * 1.15 + .12))   # air moving: a narrow band that slides, swells, then fades
				"m":
					for q in 4: tone[q] += f * [1.0, 1.483, 2.117, 2.791][q] / RATE; s += sin(tone[q] * TAU) * [1.0, .8, .55, .35][q] * exp(-t * q * 9.0)
				_:
					phase += f / RATE; s = sin(phase * TAU)
					if kind == "q": s = signf(s) * .7
			mix[i] += s * loud * exp(-fade * t) * minf(1.0, t * (900.0 if kind != "w" else 160.0))
	for i in n: data.encode_s16(i * 2, int(clampf(tanh(mix[i] * 1.25) * minf(1.0, float(n - i) / 200.0), -1, 1) * 30000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.data = data; bank[name_] = w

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
	else: at(f.pos, "hard" if f.dry else "hit", k, up, .07, .05)

func _say(name_: String, loud: float, pitch: float, vary: float, gap: float, where: Vector3) -> void:
	var now := clock
	if volume <= 0 or now - float(last.get(name_, -9.0)) < gap: return
	last[name_] = now; var s := _take(name_); if not s: return
	var small := name_ in SMALL; var h: Array = heat.get(name_, [0.0, now]); var warm: float = h[0] * exp(-(now - float(h[1])) / .35); heat[name_] = [warm + 1.0, now]
	var v := loud * volume * (.56 if name_ in takes else .25)
	if small: v *= (hush if hush_t > 0 else 1.0) / sqrt(1.0 + warm * .30)
	if name_ in takes and not name_ in TUNED: pitch = pow(pitch, .6)   # a real sound pulled too far up or down stops sounding real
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
	if todo.has(name_): _build(name_)
	if not takes.has(name_): return bank.get(name_)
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
