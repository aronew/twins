extends Node
## Every sound, made from maths when the game starts. Stand-ins, so hits have a voice while we tune.

const RATE := 22050
var bank := {}; var players: Array[AudioStreamPlayer] = []; var next := 0; var last := {}
var volume := .8

func _ready() -> void:
	for i in 20: var p := AudioStreamPlayer.new(); add_child(p); players.append(p)
	# length, then layers of [kind, start Hz, end Hz, loudness, fade-out speed, delay]. kind: s sine, q square, n noise (Hz = brightness)
	_make("shot", .11, [["q", 900, 260, .30, 38, 0], ["n", 6000, 1500, .30, 55, 0]])
	_make("shot2", .13, [["q", 1250, 420, .26, 30, 0], ["s", 620, 210, .3, 26, 0]])
	_make("loaded", .24, [["q", 520, 110, .40, 16, 0], ["n", 7000, 900, .40, 24, 0], ["s", 150, 55, .7, 14, 0]])
	_make("clap", .34, [["n", 5200, 500, .75, 15, 0], ["s", 170, 48, .85, 13, 0]])
	_make("tick", .06, [["n", 5000, 2500, .35, 70, 0], ["s", 420, 260, .3, 60, 0]])
	_make("dash", .24, [["n", 1500, 5200, .42, 13, 0], ["s", 260, 620, .14, 14, 0]])
	_make("leap", .40, [["n", 900, 3800, .40, 8, 0], ["s", 220, 700, .20, 8, 0]])
	_make("swing", .17, [["n", 2600, 7000, .42, 19, 0]])
	_make("swing3", .24, [["n", 1600, 6800, .55, 14, 0], ["s", 300, 900, .14, 14, 0]])
	_make("cut", .20, [["n", 8000, 1800, .55, 28, 0], ["s", 230, 70, .75, 20, 0], ["q", 1900, 1500, .10, 40, 0]])
	_make("launch", .32, [["n", 7000, 1200, .5, 20, 0], ["s", 140, 480, .6, 11, 0]])
	_make("slam", .55, [["s", 120, 34, 1.0, 7, 0], ["n", 2400, 220, .65, 10, 0]])
	_make("meteor", .95, [["s", 105, 26, 1.0, 4, 0], ["n", 3200, 140, .8, 5, 0], ["q", 70, 30, .22, 6, 0]])
	_make("cross", .42, [["s", 1318, 1318, .34, 11, 0], ["s", 1976, 1976, .38, 9, .07], ["q", 1976, 1976, .05, 12, .07]])
	_make("daze", .40, [["s", 880, 1180, .30, 9, 0], ["s", 1320, 1760, .20, 9, .05]])
	_make("crack", .50, [["n", 9000, 1200, .7, 12, 0], ["q", 2100, 700, .16, 14, 0], ["s", 180, 60, .7, 12, 0]])
	_make("clang", .22, [["q", 1720, 1660, .14, 18, 0], ["s", 2710, 2690, .24, 16, 0], ["n", 8000, 5000, .22, 50, 0]])
	_make("pop", .30, [["n", 3800, 500, .6, 17, 0], ["s", 420, 60, .7, 15, 0]])
	_make("gem", .10, [["s", 1568, 2093, .22, 28, 0]])
	_make("echo", .30, [["s", 520, 1040, .22, 11, 0], ["s", 780, 1560, .14, 11, .04]])
	_make("swap", .22, [["s", 1500, 520, .28, 14, 0], ["n", 6500, 2500, .25, 20, 0]])
	_make("warn", .26, [["q", 330, 440, .10, 8, 0], ["s", 660, 880, .20, 8, 0]])
	_make("foe", .18, [["s", 520, 240, .34, 16, 0], ["q", 260, 130, .10, 18, 0]])
	_make("hurt", .50, [["q", 240, 60, .40, 8, 0], ["n", 2600, 300, .60, 12, 0], ["s", 90, 40, .9, 8, 0]])
	_make("mark", .12, [["s", 2350, 2350, .22, 24, 0]])
	_make("draw", .60, [["n", 9000, 7000, .22, 7, 0], ["s", 1180, 2360, .20, 6, 0]])
	_make("finish", .80, [["n", 9000, 500, .85, 7, 0], ["s", 130, 32, 1.0, 5, 0], ["s", 1760, 1760, .22, 5, 0]])
	_make("bounce", .20, [["s", 1046, 1568, .32, 16, 0], ["q", 2093, 2093, .06, 24, 0]])
	_make("snap", .30, [["q", 300, 1500, .20, 16, 0], ["n", 4000, 9000, .4, 18, 0]])
	_make("kick", .24, [["s", 260, 70, .9, 15, 0], ["n", 3400, 900, .45, 26, 0]])
	_make("slip", .70, [["s", 220, 880, .22, 4, 0], ["s", 330, 1320, .16, 4, .05]])
	_make("twin", 1.2, [["s", 80, 28, 1.0, 3, 0], ["n", 9000, 300, .8, 4, 0], ["q", 440, 880, .10, 3, 0], ["s", 1318, 2637, .20, 3, .1]])
	_make("near", .16, [["n", 2200, 900, .30, 14, 0]])
	_make("wave", .70, [["s", 659, 659, .24, 6, 0], ["s", 988, 988, .24, 5, .12], ["s", 1318, 1318, .24, 5, .24]])
	_make("fall", .60, [["s", 700, 120, .26, 5, 0]])
	_make("full", .60, [["s", 784, 784, .2, 6, 0], ["s", 1175, 1175, .2, 6, .08], ["s", 1568, 1568, .24, 5, .16]])

func _make(name_: String, sec: float, layers: Array) -> void:
	var n := int(sec * RATE); var data := PackedByteArray(); data.resize(n * 2); var mix := PackedFloat32Array(); mix.resize(n)
	for l: Array in layers:
		var phase := 0.0; var lp := 0.0; var kind: String = l[0]; var f0: float = l[1]; var f1: float = l[2]; var loud: float = l[3]; var fade: float = l[4]; var skip := int(float(l[5]) * RATE)
		for i in range(skip, n):
			var t := float(i - skip) / RATE; var u := float(i - skip) / maxf(n - skip, 1); var f := f0 * pow(f1 / f0, u); var s := 0.0
			if kind == "n": lp += (randf() * 2 - 1 - lp) * (1.0 - exp(-TAU * f / RATE)); s = lp * 1.3
			else:
				phase += f / RATE; s = sin(phase * TAU)
				if kind == "q": s = signf(s) * .7
			mix[i] += s * loud * exp(-fade * t) * minf(1.0, t * 900.0)
	for i in n: data.encode_s16(i * 2, int(clampf(tanh(mix[i] * 1.15) * minf(1.0, float(n - i) / 200.0), -1, 1) * 30000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.data = data; bank[name_] = w

## vary: how much the pitch wanders. gap: ignore repeats sooner than this.
func play(name_: String, loud := 1.0, pitch := 1.0, vary := .06, gap := .03) -> void:
	var now := Time.get_ticks_msec() * .001
	if volume <= 0 or now - float(last.get(name_, -9.0)) < gap: return
	last[name_] = now; var p := players[next]; next = (next + 1) % players.size()
	p.stream = bank[name_]; p.volume_db = linear_to_db(maxf(loud * volume * .5, .0001)); p.pitch_scale = maxf(.1, pitch * randf_range(1 - vary, 1 + vary)); p.play()
