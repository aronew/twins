extends Node
## Every sound, made from maths when the game starts. Stand-ins, so hits have a voice while we tune.

const RATE := 22050
static var bank := {}; static var todo := {}   # made one per frame behind the start screen, or the moment one is needed
var players: Array[AudioStreamPlayer] = []; var next := 0; var last := {}
var volume := .8

func _ready() -> void:
	# a limiter keeps the biggest moments from crackling. Browsers play sounds without it, so the levels leave room too
	if AudioServer.get_bus_effect_count(0) == 0: var l := AudioEffectHardLimiter.new(); l.ceiling_db = -.8; l.pre_gain_db = 2.0; AudioServer.add_bus_effect(0, l)
	for i in 20: var p := AudioStreamPlayer.new(); add_child(p); players.append(p)
	if bank.size() or todo.size(): return
	# length, then layers of [kind, start Hz, end Hz, loudness, fade-out speed, delay]
	# kind: s sine, q square, n noise with the highs cut (Hz = where), h noise with the lows cut, m metal (a stack of clashing tones)
	_make("shot", .20, [["h", 2400, 1500, .38, 58, 0], ["s", 300, 62, .85, 26, 0], ["n", 4200, 520, .50, 26, 0]])
	_make("shot2", .13, [["h", 3200, 2000, .28, 60, 0], ["s", 460, 130, .45, 40, 0], ["n", 4600, 900, .24, 36, 0]])
	_make("loaded", .34, [["n", 6500, 500, .55, 16, 0], ["s", 190, 48, .95, 13, 0], ["h", 3000, 1500, .30, 40, 0]])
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
	_make("tick", .07, [["n", 3200, 900, .45, 62, 0], ["s", 300, 120, .35, 55, 0]])
	_make("dash", .28, [["w", 700, 3600, .75, 9, 0], ["s", 120, 60, .35, 16, 0]])
	_make("ray", 1.1, [["s", 170, 300, .55, 3.0, 0], ["s", 256, 452, .35, 3.4, .05], ["s", 340, 210, .22, 3.0, .32]])
	_make("zip", .50, [["w", 1500, 3300, .50, 5, 0], ["m", 1900, 2500, .05, 7, 0]])
	_make("leap", .42, [["w", 500, 2600, .70, 6, 0], ["s", 110, 70, .30, 10, 0]])
	_make("swing", .17, [["w", 1400, 5200, .80, 12, 0]])
	_make("swing3", .26, [["w", 900, 4400, 1.0, 9, 0], ["s", 130, 60, .30, 14, 0]])
	_make("cut", .30, [["h", 3600, 2200, .55, 30, 0], ["n", 2600, 300, .70, 22, 0], ["s", 170, 46, .95, 17, 0], ["m", 2600, 2560, .13, 20, .008]])
	_make("slice", .26, [["w", 2600, 7600, .60, 14, 0], ["m", 3300, 3260, .11, 16, .01]])
	_make("launch", .40, [["n", 4200, 400, .65, 17, 0], ["s", 150, 44, 1.0, 11, 0], ["w", 700, 3400, .50, 8, .03], ["m", 2100, 2070, .10, 14, .01]])
	_make("boom", .80, [["s", 105, 30, 1.0, 6, 0], ["n", 3000, 130, 1.0, 6.5, 0], ["h", 2400, 1000, .40, 24, 0], ["n", 900, 300, .35, 4, .06]])
	_make("splat", .26, [["n", 1500, 340, .75, 20, 0], ["w", 900, 260, .60, 14, .01], ["h", 2600, 1500, .18, 40, .015]])
	_make("slam", .75, [["s", 98, 30, 1.0, 6, 0], ["n", 1900, 120, .85, 8, 0], ["h", 1800, 900, .30, 26, 0], ["n", 700, 200, .35, 4, .08]])
	_make("meteor", 1.2, [["s", 88, 24, 1.0, 3.2, 0], ["n", 2600, 90, 1.0, 4, 0], ["h", 2000, 900, .40, 18, 0], ["n", 800, 160, .45, 2.5, .10]])
	_make("cross", .34, [["m", 1760, 1750, .14, 11, 0], ["h", 5000, 3000, .22, 30, 0], ["s", 210, 80, .45, 18, 0]])
	_make("daze", .42, [["n", 5200, 900, .35, 12, 0], ["q", 92, 74, .16, 7, 0], ["h", 4200, 2600, .22, 10, .04]])
	_make("crack", .65, [["h", 2600, 1300, .60, 13, 0], ["n", 3800, 240, .85, 10, 0], ["s", 150, 40, .95, 9, 0], ["m", 1480, 1400, .18, 9, .01]])
	_make("clang", .42, [["m", 1180, 1172, .30, 9, 0], ["h", 4000, 3000, .30, 44, 0], ["s", 260, 180, .25, 24, 0]])
	_make("pop", .46, [["n", 2600, 180, .85, 11, 0], ["s", 130, 36, .95, 10, 0], ["h", 3000, 1400, .28, 22, .02]])
	_make("gem", .10, [["s", 1760, 1760, .10, 34, 0], ["s", 2637, 2637, .06, 38, 0]])
	_make("echo", .34, [["w", 3200, 900, .40, 9, 0], ["s", 392, 392, .10, 9, 0], ["s", 587, 587, .08, 9, 0]])
	_make("swap", .30, [["w", 4800, 900, .75, 11, 0], ["s", 180, 70, .50, 14, .03]])
	_make("warn", .30, [["q", 146, 146, .11, 7, 0], ["s", 293, 311, .28, 8, 0], ["h", 3600, 3600, .08, 14, 0]])
	_make("foe", .22, [["s", 230, 90, .55, 18, 0], ["n", 1800, 500, .35, 22, 0]])
	_make("bolt", .40, [["w", 6200, 900, .80, 10, 0], ["s", 520, 90, .60, 16, 0], ["h", 4600, 2600, .35, 30, 0]])
	_make("bell", 1.3, [["s", 523, 522, .22, 3.0, 0], ["s", 1318, 1316, .13, 4.5, 0], ["s", 2110, 2106, .07, 7, 0], ["s", 784, 783, .10, 3.4, .01], ["h", 5200, 4000, .12, 40, 0]])
	_make("growl", .42, [["q", 104, 78, .13, 7, 0], ["q", 157, 112, .09, 7, .02], ["h", 3000, 1800, .24, 26, .02], ["h", 3200, 2000, .22, 26, .10], ["h", 3400, 2200, .20, 26, .17]])
	_make("dig", .34, [["n", 520, 150, .80, 11, 0], ["s", 74, 40, .55, 12, 0], ["n", 1400, 500, .25, 20, .05]])
	_make("hurt", .60, [["n", 2200, 160, .85, 9, 0], ["s", 110, 34, 1.0, 7, 0], ["m", 620, 560, .14, 8, 0]])
	_make("mark", .16, [["m", 3100, 3090, .10, 20, 0], ["h", 5200, 4200, .16, 34, 0]])
	_make("draw", .80, [["m", 2350, 2380, .13, 4, 0], ["w", 1600, 6800, .45, 6, 0]])
	_make("finish", 1.1, [["n", 5600, 160, 1.0, 5, 0], ["s", 120, 28, 1.0, 4, 0], ["h", 3000, 1500, .55, 14, 0], ["m", 1960, 1950, .16, 5, .01]])
	_make("bounce", .24, [["m", 1900, 1890, .16, 15, 0], ["h", 4600, 3400, .24, 40, 0], ["w", 2200, 5400, .35, 16, 0]])
	_make("snap", .42, [["w", 1400, 7000, .85, 14, 0], ["s", 160, 50, .85, 12, .04], ["m", 2800, 2760, .14, 11, .04]])
	_make("kick", .32, [["s", 150, 42, 1.0, 13, 0], ["n", 2600, 260, .60, 18, 0]])
	_make("slip", .80, [["s", 98, 55, .60, 3, 0], ["w", 2600, 400, .50, 4, 0]])
	_make("twin", 1.6, [["s", 84, 23, 1.0, 2.4, 0], ["n", 6200, 100, 1.0, 3, 0], ["h", 2800, 1200, .60, 9, 0], ["m", 1470, 1460, .18, 3, .02]])
	_make("charge", .66, [["w", 260, 2600, 1.0, .6, 0], ["n", 420, 1500, .40, .4, .05], ["s", 62, 150, .45, .6, 0]])
	_make("hurl", .30, [["w", 4200, 700, 1.0, 7, 0], ["s", 170, 60, .7, 12, 0]])
	_make("nova", 1.7, [["s", 82, 22, 1.0, 2.2, 0], ["n", 5600, 140, .85, 5.0, 0], ["h", 2900, 1300, .55, 11, 0], ["m", 1568, 1560, .20, 2.6, .02], ["m", 2349, 2340, .13, 2.2, .08], ["s", 392, 196, .22, 4.0, .03]])
	_make("near", .18, [["w", 3000, 1200, .45, 13, 0]])
	_make("wave", .90, [["s", 294, 294, .20, 4, 0], ["s", 440, 440, .20, 4, .08], ["s", 587, 587, .18, 3.5, .16], ["w", 900, 2800, .20, 4, 0]])
	_make("roar", 1.7, [["n", 1100, 260, 1.0, 1.5, 0], ["q", 82, 50, .30, 1.3, 0], ["q", 123, 71, .20, 1.6, .02], ["s", 118, 52, .85, 1.4, 0], ["m", 240, 150, .16, 2.0, .03], ["w", 420, 1500, .55, 1.4, .04]])
	_make("fall", .70, [["w", 2600, 300, .60, 4, 0], ["s", 190, 60, .30, 5, 0]])
	_make("land", .24, [["s", 120, 46, .70, 17, 0], ["n", 1500, 260, .45, 20, 0]])
	_make("full", .80, [["s", 440, 440, .16, 4, 0], ["s", 660, 660, .16, 4, .05], ["w", 1400, 5200, .30, 5, 0]])

func _make(name_: String, sec: float, layers: Array) -> void: todo[name_] = [sec, layers]

func _process(_d: float) -> void: if todo.size(): _build(todo.keys()[0])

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

## vary: how much the pitch wanders. gap: ignore repeats sooner than this.
func play(name_: String, loud := 1.0, pitch := 1.0, vary := .06, gap := .03) -> void:
	var now := Time.get_ticks_msec() * .001
	if volume <= 0 or now - float(last.get(name_, -9.0)) < gap: return
	if todo.has(name_): _build(name_)
	last[name_] = now; var p := players[next]; next = (next + 1) % players.size()
	p.stream = bank[name_]; p.volume_db = linear_to_db(maxf(loud * volume * .36, .0001)); p.pitch_scale = maxf(.1, pitch * randf_range(1 - vary, 1 + vary)); p.play()
