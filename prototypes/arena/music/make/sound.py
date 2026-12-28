"""Instruments, effects and mixing for the music. Everything is an array of a loop's exact length, and whatever rings past the end
comes in again at the start, so every loop is seamless.  Needs numpy, scipy, pyfluidsynth, ffmpeg and two free sound libraries."""
import zlib, subprocess, numpy as np, scipy.signal as sg, fluidsynth
from scipy.fft import rfft, irfft, next_fast_len

SR = 44100
FONTS = {"ms": "/usr/share/sounds/sf3/MuseScore_General_Full.sf3", "fr": "/usr/share/sounds/sf2/FluidR3_GM.sf2"}
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
SHAPES = {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "M7": [0, 4, 7, 11], "9": [0, 4, 7, 14], "m9": [0, 3, 7, 10, 14], "M9": [0, 4, 7, 11, 14], "sus": [0, 5, 7], "sus2": [0, 2, 7], "6": [0, 4, 7, 9], "5": [0, 7], "dim": [0, 3, 6], "m6": [0, 3, 7, 9]}

def pitch(s):
    n = NAMES[s[0]]; s = s[1:]
    while s and s[0] in "#b": n += 1 if s[0] == "#" else -1; s = s[1:]
    return n + 12 * (int(s) + 1) if s else n
def chord(s):
    """'F#m7' -> (root, its notes above the root)"""
    k = 2 if len(s) > 1 and s[1] in "#b" else 1; return pitch(s[:k]) % 12, SHAPES[s[k:]]
def mel(s, up=0, beats=4):
    """'A4:.5 E5:1.5 r:2 | ...' -> [(when, how long, note, how hard)]. '!' at the end is an accent, '~' a soft one. Each bar has to add up."""
    out = []; t = 0.0
    for i, bar in enumerate(s.split("|")):
        t0 = t
        for w in bar.split():
            n, d = w.split(":"); v = .80
            if d[-1] == "!": d = d[:-1]; v = 1.0
            elif d[-1] == "~": d = d[:-1]; v = .55
            if n != "r": out.append((t, float(d), pitch(n) + up, v))
            t += float(d)
        assert abs(t - t0 - beats) < 1e-6, f"bar {i + 1} has {t - t0} beats: {bar}"
    return out
def shift(notes, t=0.0, up=0, k=1.0, long_=1.0): return [(a + t, d * long_, n + up, v * k) for a, d, n, v in notes]
def voiced(name, near=60, many=4, last=None):
    """A chord as close as possible to the one before it, so nothing jumps."""
    r, ns = chord(name); pcs = [(r + n) % 12 for n in ns][-many:] if len(ns) > many else [(r + n) % 12 for n in ns]; best = None
    for base in range(near - 9, near + 4):
        v = []; p = base
        for q in sorted(pcs, key=lambda x: (x - base) % 12): p = base + (q - base) % 12; v.append(p)
        cost = abs(np.mean(v) - near) if last is None else sum(min(abs(a - b) for b in last) for a in v) + .3 * abs(np.mean(v) - near)
        if best is None or cost < best[0]: best = (cost, v)
    return best[1]

class Song:
    def __init__(s, name, bpm, bars, beats=4, swing=0.0):
        s.name = name; s.beat = 60 / bpm; s.bars = bars; s.beats = beats; s.total = bars * beats; s.n = next_fast_len(int(round(s.total * s.beat * SR))); s.beat = s.n / SR / s.total; s.swing = swing; s.rng = np.random.default_rng(zlib.crc32(name.encode())); s.layers = {}
    def zero(s): return np.zeros((s.n, 2))
    def at(s, t):
        k = t * 4; i = int(np.floor(k + 1e-6))
        if s.swing and i % 2 and abs(k - i) < 1e-3: t += s.swing * .25
        return t * s.beat
    def put(s, out, x, t, gain=1.0, pan=0.0):
        """Lay a sound in the loop. What hangs over the end goes round to the start."""
        i = int(t * SR) % s.n
        if x.ndim == 1: a = (pan + 1) * np.pi / 4; x = np.stack([x * np.cos(a), x * np.sin(a)], 1) * 1.2
        x = x * gain
        while len(x): k = min(len(x), s.n - i); out[i:i + k] += x[:k]; x = x[k:]; i = 0
    def add(s, layer, x, gain=1.0): s.layers[layer] = s.layers.get(layer, 0) + x * gain

    # --- instruments from the sound libraries
    def play(s, notes, program, font="ms", bank=0, loose=.006, tail=3.0, pan=0.0, vib=0):
        fs = synth(font); fs.system_reset(); fs.program_select(0, IDS[font], bank, program) if bank < 128 else fs.program_select(9, IDS[font], 128, program); c = 9 if bank == 128 else 0
        ev = []
        for t, d, n, v in notes:
            a = s.at(t) + s.rng.normal(0, loose); b = a + max(.05, d * s.beat - .012); vel = int(np.clip(v * 112 + s.rng.normal(0, 4), 8, 127)); ev += [(max(0, a), 1, n, vel), (max(.03, b), 0, n, 0)]
        ev.sort(key=lambda e: (e[0], e[1])); out = []; now = 0; end = s.n + int(tail * SR)
        for t, on, n, v in ev:
            k = min(int(t * SR), end) - now
            if k > 0: out.append(fs.get_samples(k)); now += k
            fs.noteon(c, int(n), v) if on else fs.noteoff(c, int(n))
        if end > now: out.append(fs.get_samples(end - now))
        x = np.concatenate(out).astype(np.float64).reshape(-1, 2) / 32768; o = s.zero(); s.put(o, x, 0)
        if pan: o = o * [1 - max(0, pan), 1 + min(0, pan)]
        return o

    # --- synthesizers
    def lead(s, notes, voices=5, wide=10, hollow=.35, bright=1.0, attack=.008, release=.09, vib=.16, glide=.018, sub=0.0):
        o = s.zero(); last = None
        for t, d, n, v in notes:
            f = 440 * 2 ** ((n - 69) / 12); long_ = d * s.beat; m = int((long_ + release) * SR); x = np.arange(m) / SR; bend = np.zeros(m)
            if last and abs(last[0] - t) < .02: bend += (last[1] - n) * np.exp(-x / glide)
            bend += vib * np.sin(2 * np.pi * 5.6 * x) * np.clip((x - .18) / .25, 0, 1); fr = f * 2 ** (bend / 12); last = (t + d, n)
            env = np.clip(x / attack, 0, 1) * (.72 + .28 * np.exp(-x / .16)) * np.clip((long_ + release - x) / release, 0, 1) ** 1.5; cut = .35 + .65 * np.exp(-x / .22); hi, lo = saw(f, 14000 * bright), saw(f, max(1400, f * 3)); y = np.zeros((m, 2))
            for i in range(voices):
                c = (i - (voices - 1) / 2) / max(1, (voices - 1) / 2) if voices > 1 else 0.0; ph = np.cumsum(fr * 2 ** (c * wide / 1200)) / SR + s.rng.random(); w = read(hi, ph) * cut + read(lo, ph) * (1 - cut); a = (c * .8 + 1) * np.pi / 4; y += np.stack([w * np.cos(a), w * np.sin(a)], 1) / voices ** .6
            if hollow: ph = np.cumsum(fr) / SR; y += hollow * (read(saw(f, 6000), ph) - read(saw(f, 6000), ph + .5))[:, None] * .6
            if sub: y += sub * np.sin(np.pi * np.cumsum(fr) / SR)[:, None]
            s.put(o, y * env[:, None] * v * .3, s.at(t))
        return o
    def pluck(s, notes, bright=1.0, decay=.35, pan=0.0, wide=6, square=False):
        o = s.zero(); made = {}
        for t, d, n, v in notes:
            if n not in made:
                f = 440 * 2 ** ((n - 69) / 12); m = int(min(2.2, decay * 6) * SR); x = np.arange(m) / SR; y = np.zeros((m, 2)); ks = np.arange(1, min(36, int(15000 / f)) + 1); ks = ks[::2] if square else ks
                for side, c in ((0, -wide), (1, wide)):
                    g = f * 2 ** (c / 1200); y[:, side] = sum(np.sin(2 * np.pi * g * k * x + k * 1.3) / k ** (1.25 - .25 * bright) * np.exp(-x / decay * (1 + k * .55 / bright)) for k in ks)
                made[n] = y * np.clip(x / .002, 0, 1)[:, None] * .3
            y = made[n] * v; p = pan if np.isscalar(pan) else pan[int(round(t * 4)) % len(pan)]; s.put(o, y * [1 - max(0, p), 1 + min(0, p)], s.at(t))
        return o
    def pad(s, notes, dark=1400, attack=.5, release=.9, wide=14): return lp(s.lead(notes, 7, wide, 0, .5, attack, release, .05, .001), dark, 2)
    def bass(s, notes, cut=700, growl=0.0, sub=.9, release=.05, decay=0.0):
        o = s.zero(); low = s.zero()
        for t, d, n, v in notes:
            f = 440 * 2 ** ((n - 69) / 12); long_ = d * s.beat; m = int((long_ + release) * SR); x = np.arange(m) / SR; env = np.clip(x / .004, 0, 1) * np.clip((long_ + release - x) / release, 0, 1); env = env * (np.exp(-x / decay) * .8 + .2) if decay else env; w = saw(f, 5000)
            y = sum(read(w, f * 2 ** (c / 1200) * x + p) for c, p in ((-9, .1), (0, .5), (9, .8))) / 3; y = y * (1 + growl * np.sin(2 * np.pi * (1 / s.beat) * 2 * x)) / (1 + growl); s.put(o, y * env * v * .45, s.at(t)); s.put(low, np.sin(2 * np.pi * f * x) * env * v * .45 * sub, s.at(t))
        o = lp(o, cut, 2); return np.tanh(o * 1.8) / 1.5 + low
    def beat_(s, kit, rows, gains=None, loose=.0025):
        """rows: {'kick': 'X...x...', ...}, sixteen steps a bar. X hard, x normal, - soft. A row repeats until the end of the loop."""
        o = s.zero(); per = 4
        for name, row in rows.items():
            row = row.replace("|", "").replace(" ", ""); steps = int(s.total * per); assert steps % len(row) == 0, (name, len(row), steps)
            for i in range(steps):
                c = row[i % len(row)]; v = {"X": 1.0, "x": .72, "-": .34, ".": 0}[c]
                if v: s.put(o, s.hit(kit, name, v), max(0, s.at(i / per) + s.rng.normal(0, loose)), (gains or {}).get(name, 1.0) * (.94 + .12 * s.rng.random()) * v, PAN.get(name, 0.0))
        return o
    def hit(s, kit, name, v):
        k = (kit, name, s.rng.integers(3))
        if k not in HITS: HITS[k] = drum(name, kit, np.random.default_rng(zlib.crc32(repr(k).encode())))
        return HITS[k]
    def kicks(s, row): row = row.replace("|", "").replace(" ", ""); return [s.at(i / 4) for i in range(int(s.total * 4)) if row[i % len(row)] in "Xx"]
    def duck(s, x, row, depth=.6, back=.16):
        """Everything breathes with the kick."""
        g = np.ones(s.n); m = int(back * 2.2 * SR); e = 1 - depth * np.exp(-np.arange(m) / SR / back) * np.clip(1.6 - np.arange(m) / m * 1.6, 0, 1)
        for t in s.kicks(row): i = int(t * SR) % s.n; k = min(m, s.n - i); g[i:i + k] = np.minimum(g[i:i + k], e[:k]); g[:m - k] = np.minimum(g[:m - k], e[k:])
        return x * g[:, None]
    def shape(s, x, points):
        """Volume over the loop: [(bar, how loud), ...]"""
        b, g = zip(*points); return x * np.interp(np.arange(s.n) / SR / s.beat / s.beats, b, g)[:, None]

    # --- effects, all of them going round with the loop
    def room(s, x, long_=1.8, wet=.25, dark=5500, pre=.02, low=220):
        m = min(s.n, int(long_ * 1.3 * SR)); r = np.random.default_rng(5); t = np.arange(m) / SR; ir = r.normal(size=(m, 2)) * np.exp(-6.9 * t / long_)[:, None] * np.clip(t / .012, 0, 1)[:, None]; soft = sg.sosfilt(sg.butter(1, dark, "low", fs=SR, output="sos"), ir, axis=0); softer = sg.sosfilt(sg.butter(1, dark * .35, "low", fs=SR, output="sos"), ir, axis=0); k = np.clip(t / long_ * 1.6, 0, 1)[:, None]
        ir = soft * (1 - k) + softer * k; ir = sg.sosfilt(sg.butter(2, low, "high", fs=SR, output="sos"), ir, axis=0); ir /= np.sqrt((ir ** 2).sum(0)); return x + wet * around(x, ir, int(pre * SR))
    def echo(s, x, beats=.75, back=.35, wet=.3, dark=3500):
        d = int(beats * s.beat * SR); out = np.zeros_like(x); y = lp(hp(x, 300), dark); g = 1.0
        for i in range(1, 7): y = lp(y, dark)[:, ::-1]; out += np.roll(y, d * i, 0) * g; g *= back
        return x + wet * out
    def wide(s, x, ms=11, k=.35): y = hp(x, 250); return x + k * np.stack([np.roll(y[:, 1], int(ms * SR / 1000)), -np.roll(y[:, 0], int(ms * 1.3 * SR / 1000))], 1)

IDS = {}; SYNTHS = {}; TABLES = {}; HITS = {}
PAN = {"hat": .22, "open": .22, "shaker": -.35, "rim": -.25, "ride": .3, "tomlo": -.3, "tomhi": .3, "wood": .4, "bell": .35}
def synth(font):
    if font not in SYNTHS:
        fs = fluidsynth.Synth(gain=.55, samplerate=SR); fs.setting("synth.reverb.active", 0); fs.setting("synth.chorus.active", 0); fs.setting("synth.polyphony", 256); IDS[font] = fs.sfload(FONTS[font]); SYNTHS[font] = fs
    return SYNTHS[font]
def saw(f, top):
    k = int(np.clip(top / f, 1, 200)); k = k if k < 24 else k // 8 * 8
    if k not in TABLES: x = np.arange(4096) / 4096; h = np.arange(1, k + 1); TABLES[k] = np.append(*[(lambda w: (w, w[:1]))((np.sin(2 * np.pi * np.outer(x, h)) / h * np.sinc(h / (k + 1))).sum(1) * .6)][0])
    return TABLES[k]
def read(table, ph): p = (ph % 1.0) * 4096; i = p.astype(int); f = p - i; return table[i] * (1 - f) + table[i + 1] * f
def around(x, ir, off=0):
    n = len(x); h = np.zeros((n, 2)); k = min(len(ir), n); h[:k] = ir[:k]; h = np.roll(h, off, 0); return irfft(rfft(x, axis=0) * rfft(h, axis=0), n, axis=0)
def _f(x, sos):   # twice round, and keep the second time: no seam
    m = min(len(x), SR); return sg.sosfilt(sos, np.concatenate([x[-m:], x]), axis=0)[m:]
def lp(x, f, order=1): return _f(x, sg.butter(order, min(f, SR * .45), "low", fs=SR, output="sos"))
def hp(x, f, order=2): return _f(x, sg.butter(order, f, "high", fs=SR, output="sos"))
def bell(x, f, db, q=.9):
    a = 10 ** (db / 40); w = 2 * np.pi * f / SR; al = np.sin(w) / 2 / q; b = [1 + al * a, -2 * np.cos(w), 1 - al * a]; c = [1 + al / a, -2 * np.cos(w), 1 - al / a]; return _f(x, np.array([[b[0] / c[0], b[1] / c[0], b[2] / c[0], 1, c[1] / c[0], c[2] / c[0]]]))
def warm(x, k=1.5): return np.tanh(x * k) / np.tanh(k)

def drum(name, kit, r):
    def t_(sec): return np.arange(int(sec * SR)) / SR
    def noise(m, lo, hi): return sg.sosfilt(sg.butter(2, [lo, min(hi, 20000)], "band", fs=SR, output="sos"), r.normal(size=m))
    j = 1 + r.normal(0, .012)
    if name == "kick":
        lo, hi, dec = {"soft": (47, 120, .15), "deep": (44, 190, .24)}.get(kit, (49, 210, .15)); t = t_(.5); f = (lo + (hi - lo) * np.exp(-t / .024)) * j; y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / dec); y += noise(len(t), 2500, 9000) * np.exp(-t / .003) * (.12 if kit == "soft" else .35); return np.tanh(y * (1.2 if kit == "soft" else 2.2)) * .9 * np.clip((.5 - t) / .05, 0, 1)
    if name == "snare":
        t = t_(.4); y = (np.sin(2 * np.pi * np.cumsum(188 * j + 90 * np.exp(-t / .012)) / SR) * np.exp(-t / .075) * .8 + np.sin(2 * np.pi * 331 * j * t) * np.exp(-t / .05) * .35); y += noise(len(t), 1200, 11000) * (np.exp(-t / (.07 if kit != "deep" else .13)) * .75 + np.exp(-t / .008) * .5); return np.tanh(y * 1.5) * .62
    if name == "rim": t = t_(.12); return (np.sin(2 * np.pi * 1650 * j * t) * np.exp(-t / .012) + noise(len(t), 1500, 6000) * np.exp(-t / .008) * .5) * .5
    if name == "clap":
        t = t_(.35); e = sum(np.where(t >= d, np.exp(-(t - d) / .009), 0) for d in (0, .011, .023)) * .5 + np.where(t >= .03, np.exp(-(t - .03) / .09), 0) * .7; return noise(len(t), 900, 7500) * e * .6
    if name in ("hat", "open"): t = t_(.06 if name == "hat" else .34); y = noise(len(t), 7200, 17000) + .4 * sum(np.sign(np.sin(2 * np.pi * f * j * t)) for f in (3107, 4430, 5229, 6121)) * .12; y = sg.sosfilt(sg.butter(2, 6500, "high", fs=SR, output="sos"), y); return y * np.exp(-t / (.018 if name == "hat" else .11)) * .42
    if name == "shaker": t = t_(.11); return noise(len(t), 5000, 13000) * np.clip(t / .025, 0, 1) * np.exp(-np.clip(t - .025, 0, 1) / .022) * .32
    if name in ("taiko", "tomlo", "tomhi"):
        f0, dec = {"taiko": (58, .42), "tomlo": (84, .30), "tomhi": (128, .22)}[name]; t = t_(1.2); f = f0 * j * (1 + .55 * np.exp(-t / .03)); ph = 2 * np.pi * np.cumsum(f) / SR; y = np.sin(ph) * np.exp(-t / dec) + .45 * np.sin(ph * 1.59) * np.exp(-t / (dec * .4)) + .25 * np.sin(ph * 2.14) * np.exp(-t / (dec * .25)); y += noise(len(t), 300, 3200) * np.exp(-t / .014) * .9; return np.tanh(y * 1.3) * .75 * np.clip((1.2 - t) / .2, 0, 1)
    if name == "wood": t = t_(.14); return (np.sin(2 * np.pi * 980 * j * t) + .5 * np.sin(2 * np.pi * 2240 * j * t)) * np.exp(-t / .022) * .4
    if name in ("crash", "ride"):
        t = t_(2.6 if name == "crash" else .9); y = noise(len(t), 3000, 16000) * (np.exp(-t / (.55 if name == "crash" else .16)) + .8 * np.exp(-t / .03)); y += sum(np.sin(2 * np.pi * f * j * t + f) for f in (3413, 4271, 5563, 6907, 8311)) * .08 * np.exp(-t / .5); return y * (.30 if name == "crash" else .22) * np.clip((t[-1] - t) / .3, 0, 1)
    if name == "rise": t = t_(1.6); return noise(len(t), 2500, 14000) * (t / 1.6) ** 2.5 * .3
    raise KeyError(name)

# --- the last step: loudness, and nothing over the top
def loud(x):
    """How loud it seems, in LUFS. Quiet stretches do not count, so an instrument with long rests is not taken for a soft one."""
    k = sg.sosfilt([[1.53512485958697, -2.69169618940638, 1.19839281085285, 1, -1.69065929318241, .73248077421585], [1, -2, 1, 1, -1.99004745483398, .99007225036621]], x, axis=0); m = SR // 5; e = np.array([(k[i:i + 2 * m] ** 2).mean(0).sum() for i in range(0, max(1, len(k) - 2 * m), m)]) + 1e-12
    e = e[e > e.mean() * .1]; return -.691 + 10 * np.log10(e.mean())
def mix(*parts):
    """(sound, how loud it should be), ..."""
    return sum(x * 10 ** ((db - loud(x)) / 20) for x, db in parts)
BANDS = [30, 45, 90, 180, 350, 700, 1400, 2800, 5600, 11000, 16000]; WANT = np.array([-14, -8.5, -5.5, -7, -8.5, -10, -12, -14.5, -17.5, -22, -29.])
def even(x, k=.6, most=6.0, tilt=0.0):
    """Part of the way toward the balance of a good record: how much is in each octave."""
    n = len(x); f = np.fft.rfftfreq(n, 1 / SR); p = (np.abs(rfft(x, axis=0)) ** 2).sum(1); have = np.array([10 * np.log10(p[(f >= b / 1.41) & (f < b * 1.41)].sum() + 1e-9) for b in BANDS]); want = WANT + tilt * (np.arange(len(BANDS)) - 5); d = want - have; w = 10 ** (WANT / 10); d -= (d * w).sum() / w.sum(); d = np.clip(d * k, -most, most)
    g = 10 ** (np.interp(np.log(np.maximum(f, 10)), np.log(BANDS), d) / 20); return irfft(rfft(x, axis=0) * g[:, None], n, axis=0)
def glue(x, ratio=2.0, over=-18, quick=.012, back=.14):
    p = np.concatenate([x, x]); e = np.abs(p).max(1); hop = 64; e = e[:len(e) // hop * hop].reshape(-1, hop).max(1); g = np.zeros(len(e)); s_ = 0.0; a, b = np.exp(-hop / SR / quick), np.exp(-hop / SR / back)
    for i, v in enumerate(20 * np.log10(e + 1e-9)): w = max(0, v - over) * (1 - 1 / ratio); s_ = w + (s_ - w) * (a if w > s_ else b); g[i] = s_
    return x * 10 ** (-np.interp(np.arange(len(x)) + len(x), np.arange(len(g)) * hop, g) / 20)[:, None]
def lid(x, top=-1.0, ahead=.004, back=.09):
    t = 10 ** (top / 20); need = np.maximum(1, np.abs(x).max(1) / t); m = int(ahead * SR) | 1; n = np.concatenate([need[-SR:], need, need[:SR]]); from scipy.ndimage import maximum_filter1d, uniform_filter1d; n = maximum_filter1d(n, m * 2 + 1); a = np.exp(-1 / SR / back); g = np.log(n); hop = 32; h = g[:len(g) // hop * hop].reshape(-1, hop).max(1); a = np.exp(-hop / SR / back); s_ = 0.0
    for i, v in enumerate(h): s_ = max(v, s_ * a); h[i] = s_
    g = np.maximum(np.interp(np.arange(len(g)), np.arange(len(h)) * hop, h), g); g = uniform_filter1d(g, m); return x * np.exp(-g[SR:-SR])[:, None]
def finish(x, lufs, top=-1.0, k=.6):
    x = hp(x, 30); x = even(x, k) if k else x; x = glue(x * 10 ** ((lufs + 1 - loud(x)) / 20)); x = x * 10 ** ((lufs - loud(x)) / 20); return lid(x, top)
def save(x, path, quality=5):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(x.shape[1] if x.ndim > 1 else 1), "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), path], input=x.astype(np.float32).tobytes(), check=True)
