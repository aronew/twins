"""Builds the sounds in the folder above from the raw takes in takes/ (see CREDITS.md).

    python make.py takes ..

A sound is built the way a film would do it: something sharp to start it, a body that carries the weight, and a tail. Every take is cut
so that it begins the moment you act, and is brought to a loudness that suits its place in the mix. LOUD holds those places.
"""
import subprocess, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt

SR = 44100
SRC, OUT = (sys.argv + ["takes", ".."])[1:3]
_got = {}; used = set()

# how loud each one is (loudness as an ear weighs it, over its loudest 50 ms). Small things that repeat all the time stay low;
# danger, blades and the biggest blows stand out. The game then plays most of them at .5 to 1 of this.
LOUD = dict(shot=.30, shot2=.22, loaded=.40, hit=.24, hitbig=.36, hard=.27, cross=.21, swing=.24, swing3=.34, cut=.44, launch=.62, dash=.28, echo=.22, swap=.28,
            step=.09, land=.20, leap=.20, warn=.50, foe=.21, pop=.42, popbig=.62, splat=.17, daze=.20, crack=.62, clang=.44, hurt=.80, near=.22, slam=.72, boom=.44,
            kick=.44, gem=.13, draw=.24, finish=.92, charge=.42, hurl=.55, nova=1.05, meteor=.90, wave=.62, full=.26, fall=.24, slice=.34, mark=.15, twin=1.05,
            slip=.42, dig=.24, tick=.16, snap=.50, stepstone=.10, stepwood=.10,
            clap=.42, long=.46, hum=.21, stone=.25, tock=.20, lob=.28, beam=.16, disc=.25, catch=.22, zap=.24, splash=.30, bloom=.20, ray=.30, zip=.26, bounce=.26, bolt=.32,
            bramble=.60, bramble2=.36, kasa=.46, tatsu=.56, tatsu2=.32, tempest=.56, vesper=.46, aurelion=.60, growl=.28, bell=.32, toll=.46, strike=.60, laser=.56, sweep=.50)


def raw(name):
    if name not in _got:
        b = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{SRC}/{name}.flac", "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
        x = np.frombuffer(b, np.float32).astype(float); _got[name] = x / np.abs(x).max()
    used.add(name); return _got[name]


def level(x, n=132): return np.sqrt(np.convolve(x ** 2, np.ones(n) / n, "same") + 1e-20)


def take(name, semis=0.0, before=None, at=.10, long=None):
    """A take from the moment it starts. before: start this many ms ahead of its loudest moment instead, for sounds that swell up first."""
    x = raw(name); e = level(x); top = int(e.argmax())
    start = max(0, int(np.argmax(e > e.max() * at)) - 60) if before is None else max(0, top - int(before * SR / 1000))
    x = x[start:].copy(); n = min(40 if before is None else int(before * SR / 1000 * .7) + 40, len(x)); x[:n] *= np.linspace(0, 1, n) ** 1.5
    if semis: x = np.interp(np.arange(0, len(x) - 1, 2 ** (semis / 12)), np.arange(len(x)), x)
    if long: x = fade(x, long * .45, long * .55)
    return x


def fade(x, hold, out):
    """Full for hold ms, then gone after another out ms."""
    h, o = int(hold * SR / 1000), int(out * SR / 1000); x = np.pad(x, (0, max(0, h + o - len(x))))[:h + o].copy()
    x[h:] *= np.cos(np.linspace(0, np.pi / 2, o)) ** 2; return x


def low(x, hz, n=2): return sosfilt(butter(n, hz, "low", fs=SR, output="sos"), x)
def high(x, hz, n=2): return sosfilt(butter(n, hz, "high", fs=SR, output="sos"), x)
def crisp(x, k=.6, hz=2200): return x + k * high(x, hz, 1)   # a bit more edge on top
def lean(x, k=.5, hz=105): return x - k * low(x, hz, 1)   # less of the very deep end: that belongs to the biggest blows
def warm(x, k=2.0): return np.tanh(x * k) / np.tanh(k)   # overtones, so that a deep thump is also heard on small speakers


def body(x, top=2600, k=.6, ease=3.0):
    """Less click, more weight: the first spike is pressed down, so that what follows is what you hear, and the edge on top goes."""
    e = np.sqrt(np.convolve(x ** 2, np.ones(220) / 220, "same") + 1e-9); y = x / (e + e.max() * .02) ** k; n = int(ease * SR / 1000); y[:n] *= np.linspace(0, 1, n) ** 1.2; return low(y, top, 3)


def thump(hz=150, to=52, ms=90, k=1.6):
    """A deep push under a hit, like a soft drum."""
    n = int(ms * SR / 1000 * 1.6); t = np.arange(n) / SR; to = max(to, 58); f = to + (hz - to) * np.exp(-t * 1000 / (ms * .22))
    return warm(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 1000 / (ms * .42)) * np.minimum(1, t / .0008), k)


def mix(*layers):
    """layers: (sound, how loud, how many ms later)"""
    parts = [(np.asarray(l[0]) / (np.abs(l[0]).max() + 1e-9) * l[1], int((l[2] if len(l) > 2 else 0) * SR / 1000)) for l in layers]
    out = np.zeros(max(len(x) + d for x, d in parts))
    for x, d in parts: out[d:d + len(x)] += x
    return out


def wide(l, r, mono=220):
    """Two takes side by side: the low end stays in the middle, the rest opens up left and right."""
    n = max(len(l), len(r)); l, r = np.pad(l, (0, n - len(l))), np.pad(r, (0, n - len(r)))
    m = (l + r) / 2; deep = sosfiltfilt(butter(2, mono, "low", fs=SR, output="sos"), m); hl, hr = l - sosfiltfilt(butter(2, mono, "low", fs=SR, output="sos"), l), r - sosfiltfilt(butter(2, mono, "low", fs=SR, output="sos"), r)
    return np.stack([deep + hl * .85 + hr * .35, deep + hr * .85 + hl * .35], 1)


def ear(x):
    """Loudness as an ear weighs it: deep and very high tones count for less. Over the loudest 50 ms."""
    if x.ndim == 2: return np.sqrt((ear(x[:, 0]) ** 2 + ear(x[:, 1]) ** 2) / 2)
    x = np.pad(x, (400, 2600)); f = np.fft.rfftfreq(len(x), 1 / SR); q = f ** 2
    a = 1.2589 * 12194 ** 2 * q ** 2 / ((q + 20.6 ** 2) * np.sqrt((q + 107.7 ** 2) * (q + 737.9 ** 2)) * (q + 12194 ** 2))
    y = np.fft.irfft(np.fft.rfft(x) * a, len(x)); return level(y, 2205).max()


def save(name, i, x):
    kind = name; want = LOUD[kind]; x = x - x.mean(0); g = want / ear(x) * .5
    for _ in range(12):   # what sticks out is rounded off, so a sound can be loud without crackling
        y = x * g; p = np.abs(y); y = np.where(p > .7, np.sign(y) * (.7 + .27 * np.tanh((p - .7) / .27)), y); got = ear(y)
        if abs(got / (want * .5) - 1) < .01: break
        g *= min(1.5, want * .5 / got)
    n = min(60, len(y)); y[-n:] *= np.linspace(1, 0, n)[:, None] if y.ndim == 2 else np.linspace(1, 0, n)
    w = wave.open(f"{OUT}/{name}_{i}.wav", "wb"); w.setnchannels(1 if y.ndim == 1 else 2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y.clip(-1, 1) * 32767).astype(np.int16).tobytes()); w.close()
    return y


S = {}
T, F = take, fade

# --- the gun. A quick falling chirp with a small drum under it. Heard more than anything else, so it is short, round and has no hiss
S["shot"] = [low(mix((F(T(a, p), 34, 74), .85), (F(T(b, q), 20, 60), .55), (thump(230, 78, 52), .28)), 7500) for a, p, b, q in
             (("shotd0", 0, "shotb3", 0), ("shotd1", 1, "shot3", 0), ("shotd0", -1, "shotb0", 1), ("shotd2", 1, "shotb3", -2), ("shotd1", 0, "shotb0", -1), ("shotd3", 0, "shotb3", 2))]
S["shot2"] = [high(low(mix((F(T(a, p), 22, 58), .80), (F(T(b, q), 14, 46), .50), (thump(330, 130, 36), .16)), 8500), 160) for a, p, b, q in
              (("shotd0", 5, "shotb1", 3), ("shotd1", 6, "shotb2", 3), ("shotd2", 5, "shotb1", 5), ("shotd0", 7, "shotb2", 1), ("shotd1", 4, "shotb3", 6))]
S["loaded"] = [crisp(low(mix((F(T(a), 90, 210), .9), (thump(190, 48, 120, 2.2), .37), (F(T(b), 30, 60), .4)), 10000)) for a, b in (("loaded2", "hitb3"), ("loaded3", "hitc1"), ("loaded0", "hitb2"))]

# --- bullets landing. A soft, round thud with some flesh in it: no static, no metal, nothing that rings, and hardly any click
S["hit"] = [body(mix((F(T(a, p + 2), 26, 50), .80), (F(T(b, q + 2), 20, 44), .55), (thump(h * 1.25, 150, 44), .45), (F(T(c, 5, before=4), 26, 46), .38, 3)), t) for a, p, b, q, h, c, t in
            (("hitc0", -1, "hitb1", 0, 260, "pop3", 1700), ("hitc1", -1, "hit3", 2, 285, "popb1", 2100), ("hitc2", -2, "hitb2", 0, 245, "pop1", 2600), ("hitc3", 0, "hitb1", -2, 270, "popb0", 2200),
             ("hitc1", -3, "hitb3", -1, 255, "pop3", 1500), ("hitc3", -4, "hit0", 3, 300, "popb2", 2000), ("hitc0", -3, "hitb2", -2, 265, "pop1", 2300), ("hitc2", 1, "hit3", 0, 250, "popb1", 2400))]
S["hitbig"] = [crisp(low(mix((F(T(a), 60, 110), .9), (F(T(b), 25, 50), .5), (thump(170, 46, 110, 2.0), .37)), 7000)) for a, b in (("big0", "hitc3"), ("big1", "hitc1"), ("big2", "hitc0"), ("big3", "hitc2"))]
S["hard"] = [low(mix((F(T(a), 40, 70), .8), (F(T(b, -4), 14, 40), .5)), 4200) for a, b in (("hard0", "hitc1"), ("hard1", "hitc3"), ("hard2", "hitc0"), ("hard3", "hitc2"))]
S["cross"] = [low(mix((F(T(a), 24, 50), .8), (F(T(b, p), 40, 90), .30, 4), (thump(210, 80, 50), .23)), 6000) for a, b, p in (("hitc3", "both0", 0), ("hitc1", "both1", 0), ("both3", "both0", 2))]

# --- the sword
S["swing"] = [mix((low(F(T(a, p), 70, 110), 7000), .75), (F(T(b, 5), 60, 90), .55)) for a, p, b in (("swing0", 0, "swingb0"), ("swing1", -1, "swingb1"), ("swing2", 0, "swingb0"), ("swing3", 1, "swingb1"))]
S["swing3"] = [mix((F(T(a, p), 110, 150), .9), (low(F(T(b, -3), 80, 140), 6500), .5)) for a, p, b in (("swingb0", 0, "swing1"), ("swingb1", 1, "swing3"), ("swingb3", 0, "swing0"))]
S["cut"] = [crisp(low(mix((F(T(a), 70, 130), .72), (F(T(b), 50, 100), .85), (thump(175, 50, 95, 2.0), .35)), 9500)) for a, b in
            (("cut2", "big0"), ("cut3", "hitb2"), ("cutb0", "big3"), ("cut1", "hitb3"), ("cutb3", "big1"), ("cut0", "hitc3"))]
S["launch"] = [crisp(low(mix((F(T(a), 120, 260), .8), (F(T(b), 60, 120), .8), (thump(180, 46, 130, 2.2), .39), (F(T("swingb3", 4), 90, 160), .4, 40)), 10000)) for a, b in (("launch0", "big0"), ("launch2", "big1"), ("launch3", "big3"))]
S["slice"] = [mix((low(F(T(a, before=45), 120, 170), 8000), .8), (F(T("swingb1", p), 60, 100), .5, 10)) for a, p in (("slice0", 3), ("slice1", 4), ("slice2", 2), ("slice3", 5))]
S["clang"] = [low(mix((F(T(a), 50, 190), .7), (F(T(b, 3), 40, 80), .6), (thump(200, 60, 80), .21)), 6500) for a, b in (("clang0", "hard0"), ("clang1", "hard2"), ("clang2", "hard1"))]

# --- moving
S["dash"] = [low(mix((F(T(a), 110, 210), .8), (T(b, before=16, long=130), .45), (F(T("leap2", -4), 60, 90), .30)), 9000) for a, b in (("dash0", "dashb1"), ("dash2", "dashb0"), ("dash3", "dashb2"), ("dash1", "dashb1"))]
S["step"] = [low(F(T(a, p, before=14), 40, 90), 5000) for a, p in (("step3", 0), ("step0", 0), ("step1", 0), ("stepb1", 0), ("stepb0", 0), ("step3", -2), ("step0", 2))]
S["stepstone"] = [low(F(T(a, p, before=6), 45, 80), 4200) for a, p in (("stepstone1", 0), ("stepstone2", 0), ("stepstone3", 0), ("stepstone0", 0), ("stepstone2", 2), ("stepstone1", -2))]
S["stepwood"] = [low(F(T(a, p, before=8), 60, 90), 4200) for a, p in (("stepwood0", 0), ("stepwood1", 0), ("stepwood2", 0), ("stepwood3", 0), ("stepwood1", 2), ("stepwood3", -2))]
S["land"] = [low(mix((T(a, before=12, long=170), .8), (thump(150, 55, 80), .25), (T("step0", before=6, long=160), .25)), 6000) for a in ("land1", "land2", "land0")]
S["leap"] = [low(mix((T(a, before=30, long=230), .8), (thump(170, 80, 50), .16)), 8000) for a in ("leap0", "leap2", "leap3")]
S["fall"] = [low(F(T(a, before=110), 260, 380), 6000) for a in ("falling1", "falling2")]
S["near"] = [T(a, p, before=22, long=150) for a, p in (("whoosh2", 5), ("leap1", 2), ("whoosh2", 8))]
S["slip"] = [mix((F(T(a, -5, before=60), 300, 700), .75), (F(T(b), 420, 500), .65), (thump(120, 40, 160), .23)) for a, b in (("falling2", "slip0"), ("falling1", "slip1"))]

# --- Echo
S["echo"] = [low(F(T(a, p, before=70), 170, 300), 7000) for a, p in (("echo1", 0), ("echo2", 2), ("echo0", 2))]
S["swap"] = [mix((T(a, before=45, long=230), .85), (T("snap3", 2, long=90), .45, 38), (thump(190, 70, 70), .23, 40)) for a in ("swap0", "swap3", "swap1")]
S["mark"] = [mix((F(T(a, 0), 40, 200), .8), (T("ui1", 0, before=3, long=40), .35)) for a in ("chime0", "chime0")]

# --- enemies
S["warn"] = [low(mix((F(T("warnb2"), 150, 210), .85), (F(T("warnb1"), 60, 160), .45), (F(T("warn0", -12), 60, 160), .22)), 6500), low(mix((F(T("warnb2"), 150, 210), .85), (F(T("warnb0"), 60, 160), .45), (F(T("warn0", -12), 60, 160), .22)), 6500)]
S["foe"] = [low(T(a, p, before=26, long=170), 5000) for a, p in (("foe0", 0), ("foe1", -2), ("foe2", 0), ("foe3", 0))]
S["pop"] = [crisp(low(mix((T(a, p, before=4, long=110), .8), (F(T(b), 60, 150), .6), (thump(190, 50, 100, 1.8), .32)), 8000)) for a, p, b in (("popb0", 0, "pop3"), ("popb1", -2, "pop1"), ("popb2", 0, "pop3"), ("popb1", 1, "hitb2"), ("popb0", -2, "pop1"))]
S["popbig"] = [crisp(low(mix((F(T(a), 260, 700), .75), (F(T(b), 70, 130), .85), (T(c, before=5, long=110), .35), (thump(165, 38, 200, 2.4), .41)), 9500)) for a, b, c in (("popbig0", "big0", "crack1"), ("popbig1", "big3", "crack3"), ("popbig3", "big1", "crack2"))]
S["splat"] = [low(mix((T(a, before=20, long=260), .5), (F(T("pop3", p), 60, 120), .7)), 4800) for a, p in (("splat1", 0), ("splat3", -3), ("splat1", 3))]
S["daze"] = [low(mix((F(T(a), 120, 260), .55), (F(T("daze1", 5), 140, 260), .7)), 6000) for a in ("dazeb2", "dazeb0")]
S["crack"] = [crisp(low(mix((T(a, before=5, long=330), .85), (F(T("big0"), 60, 140), .7), (F(T(b), 160, 420), .4), (thump(170, 44, 140, 2.2), .37)), 10000)) for a, b in (("crack1", "slam2"), ("crack2", "slam1"), ("crack3", "slam2"))]
S["snap"] = [mix((T("snap0", before=6, long=130), .85), (thump(200, 46, 120, 2.2), .37), (F(T("hurt3"), 60, 200), .5)), mix((T("snap3", before=3, long=130), .85), (thump(190, 46, 120, 2.2), .32), (F(T("hurt2"), 60, 200), .5))]
S["dig"] = [low(T(a, before=60, long=320), 4500) for a in ("dig0", "dig1", "dig2")]
S["hurt"] = [crisp(low(mix((F(T(a), 120, 240), .8), (F(T(b), 50, 110), .8), (T("crack2", -5, before=4, long=90), .35), (thump(200, 42, 170, 2.6), .41)), 8000)) for a, b in (("hurt3", "big0"), ("hurt2", "big3"), ("hurt1", "big1"))]

# --- heavy blows
S["kick"] = [crisp(low(mix((F(T(a), 70, 130), .8), (F(T(b), 25, 50), .5), (thump(190, 48, 110, 2.2), .39)), 7500)) for a, b in (("kick3", "hitc3"), ("hurt2", "hitc1"), ("big3", "hitc2"))]
S["slam"] = [crisp(low(mix((F(T(a), 220, 420), .8), (F(T(b), 60, 120), .8), (thump(160, 38, 190, 2.4), .44)), 9000)) for a, b in (("slam1", "big0"), ("slam2", "kick3"), ("slam3", "big3"))]
S["boom"] = [crisp(low(mix((F(T(a, before=60), 160, 380), .75), (F(T(b), 50, 100), .7), (thump(170, 44, 150, 2.2), .37)), 8500)) for a, b in (("boom0", "big1"), ("boom1", "hitb2"), ("boom3", "big0"), ("boom2", "hitb3"))]
S["meteor"] = [crisp(low(mix((F(T(a), 380, 800), .8), (F(T("slam2"), 160, 340), .6), (F(T(b), 60, 130), .8), (thump(170, 34, 260, 2.6), .46)), 9500)) for a, b in (("meteor1", "big0"), ("meteor3", "kick3"), ("meteor0", "big3"))]


def ending(l, r, hit, slash=None, tail=1.0):
    """The biggest moments: a crack, a slash if there is one, a deep push, and a long wide tail."""
    front = mix((T("crack1", before=4, long=120), .75), (F(T(hit), 70, 140), .9), (thump(190, 32, 340, 3.0), .46), *([(F(T(slash), 140, 260), .55)] if slash else []))
    x = wide(low(l, 9500), low(r, 9500)) * tail; x = x / np.abs(x).max() * .75; n = max(len(x), len(front)); y = np.zeros((n, 2)); y[:len(x)] += x; y[:len(front)] += (low(front, 11000) / np.abs(front).max() * .85)[:, None]; return y


S["finish"] = [ending(F(T("finish0"), 420, 900), F(T("popbig0"), 300, 900), "big0", "launch2"), ending(F(T("finish3"), 420, 900), F(T("popbig1"), 300, 900), "big3", "launch3")]
S["nova"] = [ending(F(T("nova0"), 1100, 1500), F(T("nova2"), 1100, 1500), "big0"), ending(F(T("nova2", -1), 1100, 1500), F(T("nova1"), 1100, 1500), "big1")]
S["twin"] = [ending(F(T("twin3"), 900, 1100), F(T("nova0", 1), 900, 1200), "big3", "launch2"), ending(F(T("twin0"), 900, 1100), F(T("nova2", 1), 900, 1200), "big0", "launch0")]
S["charge"] = [wide(low(F(T(a, at=.05), 640, 60), 9000), low(F(T(b, at=.05), 640, 60), 9000)) for a, b in (("charge2", "charge3"),)]
S["hurl"] = [mix((T(a, before=40, long=520), .8), (F(T("swingb3", -2), 120, 220), .8), (thump(180, 44, 160, 2.2), .28)) for a in ("hurl0", "hurl2")]
S["wave"] = [ending(F(T("wave0"), 500, 700), F(T("wave2"), 500, 700), "kick3") * .9]

# --- small things that tell you something
S["gem"] = [F(T("chime1", 0), 30, 170)]
S["full"] = [wide(F(T("full3", at=.05), 420, 480), F(T("full2", -3.6, at=.05), 420, 480))]
S["draw"] = [T(a, before=70, long=330) for a in ("draw1", "draw3", "draw0")]
S["tick"] = [mix((T(a, before=3, long=60), .8), (thump(260, 140, 24), .12)) for a in ("ui3", "ui1")]

# --- the special guns
S["clap"] = [crisp(low(mix((F(T(a), 120, 300), .85), (F(T(b), 50, 110), .75), (F(T("hitc1", p), 26, 60), .45), (thump(210, 48, 130, 2.2), .36)), 7000), .4) for a, b, p in (("clap0", "big0", 0), ("clap1", "big1", 2), ("clap2", "big3", -1), ("clap3", "big2", 1))]
S["long"] = [crisp(low(mix((F(T(a), 260, 520), .70), (F(T(b), 40, 90), .85), (F(T(c, before=5), 50, 160), .40), (thump(260, 50, 110, 2.4), .34)), 8500), .5) for a, b, c in (("long0", "loaded2", "crack1"), ("long1", "loaded3", "crack3"), ("long2", "loaded0", "crack2"))]
S["hum"] = [high(low(mix((F(T(a, p), 9, 30), .85), (F(T(b, 6), 8, 24), .35), (thump(420, 210, 26, 1.3), .30)), 5200), 190) for a, p, b in (("shotd0", 8, "hitc1"), ("shotd1", 9, "hitc3"), ("shotd2", 8, "hitc0"), ("shotd3", 10, "hitc2"), ("shotd0", 11, "hitc1"), ("shotd2", 11, "hitc3"))]
S["stone"] = [low(mix((T(a, before=4, long=80), .80), (F(T(b, 0), 28, 60), .55), (thump(240, 95, 46), .30)), 5200) for a, b in (("stone0", "shotd1"), ("stone1", "shotd3"), ("stone3", "shotd2"), ("stone1", "shotd0"))]
S["tock"] = [low(mix((T(a, p, before=3, long=80), .85), (thump(300, 150, 34), .22)), 5200) for a, p in (("tock1", 0), ("tock2", 1), ("tock3", -1), ("tock2", -1))]
S["lob"] = [low(mix((F(T(a), 110, 200), .85), (F(T("leap2", -2), 60, 130), .35), (thump(240, 90, 80, 1.8), .25)), 5500) for a in ("lob0", "lob1", "lob2", "lob3")]


def hum(parts, sec=.30, rise=.09):
    """One breath of a sound that goes on: it swells and fades, and the next one begins before it is gone."""
    n = int(sec * SR); out = np.zeros(n); r = int(rise * SR)
    for name, semis, at, loud in parts:
        x = raw(name); y = np.interp(at * SR + np.arange(n) * 2 ** (semis / 12), np.arange(len(x)), x); out += y / (np.abs(y).max() + 1e-9) * loud
    out[:r] *= np.sin(np.linspace(0, np.pi / 2, r)) ** 2; out[r:] *= np.cos(np.linspace(0, np.pi / 2, n - r)) ** 2; return out


S["beam"] = [low(hum((("beam0", -36, at, .60), ("beam2", -31 + p, at, .45), ("beam3", 14, at, .50), ("beam0", -29, at + .02, .22))), 2600) for at, p in ((.12, 0), (.15, 0), (.18, 0), (.14, .1))]
S["disc"] = [mix((low(high(F(T(a, 3, before=90), 130, 230), 90), 7000), .60), (low(F(T(b, 2), 70, 150), 7500), .75), (F(T(c, 5), 40, 90), .22)) for a, b, c in (("disc0", "swing0", "chime1"), ("disc2", "swing2", "chime1"), ("disc3", "swing3", "chime1"))]
S["catch"] = [low(mix((T(a, before=5, long=110), .60), (F(T(b, 2), 14, 40), .70), (thump(320, 130, 40), .28)), 6000) for a, b in (("catch0", "hitc0"), ("catch1", "hitc2"), ("catch2", "hitc1"))]

# --- the cards
S["zap"] = [low(mix((F(T(a, p), 60, 170), .75), (F(T(b, 3), 18, 44), .60), (thump(250, 90, 50), .22)), 5200) for a, p, b in (("zap0", -4, "hitc1"), ("zap1", -3, "hitc2"), ("zap3", -5, "hitc3"), ("zap1", -6, "hitc0"))]
S["splash"] = [low(mix((F(T(a, p), 170, 330), .85), (thump(180, 70, 90), .26)), 6500) for a, p in (("splash0", 0), ("splash1", -2), ("splash2", -1), ("splash3", 0))]
S["bloom"] = [low(mix((F(T(a, p), 200, 380), .60), (F(T("chime0", q), 40, 260), .55), (F(T("pop3", 3), 20, 60), .35)), 6000) for a, p, q in (("bloom0", -10, -10), ("bloom2", -10, -8), ("bloom0", -12, -5))]

# --- the ways from island to island
S["ray"] = [low(mix((F(high(T(a), 70), 900, 420), .85), (F(high(T(a, 7), 120), 600, 400), .22, 90), (F(T("falling1", -5, before=200), 400, 500), .18)), 5000) for a in ("ray0", "ray2", "ray3")]
S["zip"] = [low(mix((F(T(a, 0, before=130), 340, 380), .85), (F(T("dash0", -2), 90, 220), .35)), 6500) for a in ("zip0", "zip1", "zip3")]
S["bounce"] = [low(mix((F(T(a, p), 24, 110), .60), (F(T(b, 2), 26, 50), .55), (F(T("swing2", 6), 50, 90), .30), (thump(260, 110, 50), .22)), 6000) for a, p, b in (("clang0", 4, "hard0"), ("clang1", 5, "hard2"), ("clang2", 4, "hard3"))]

# --- a reed lets an arrow go: a string, and air
S["bolt"] = [low(mix((T(a, before=6, long=130), .90), (high(F(T("swingb0", p), 80, 170), 260), .40), (thump(220, 90, 60), .11)), 6200) for a, p in (("bolt0", 2), ("bolt1", 0), ("bolt2", 3), ("bolt3", 1))]

# --- voices. Every guard and every boss has its own: you know who it is with your eyes shut
S["bramble"] = [crisp(low(mix((F(T(a, p), 1150, 800), .90), (F(T(b, -4), 200, 500), .28), (thump(120, 44, 220, 2.2), .20)), 6500), .5, 1200) for a, p, b in (("bramble1", 0, "slam2"), ("bramble3", 0, "slam1"), ("bramble2", -2, "slam3"))]
S["bramble2"] = [crisp(low(F(T(a, p), 330, 330), 5500), .5, 1200) for a, p in (("bramblegrunt0", -2), ("bramblegrunt1", -1), ("bramblegrunt3", -1), ("bramblegrunt2", -5))]
S["kasa"] = [low(mix((F(T(a, 0, before=760), 720, 420), .75), (F(T(a, -12, before=1200), 1080, 420), .38), (F(T("hurl0", 2, before=200), 260, 500), .32, 420)), 5200) for a in ("kasa0", "kasa1", "kasa2", "kasa3")]
S["tatsu"] = [crisp(low(mix((F(T(a, p), 950, 750), .90), (F(T("hurl2", -3), 260, 420), .20)), 6500), .6, 1400) for a, p in (("tatsu0", 0), ("tatsu1", -1), ("tatsu2", 0), ("tatsu3", 1))]
S["tatsu2"] = [low(F(T(a, p), 260, 340), 3600) for a, p in (("tatsusnarl0", -4), ("tatsusnarl1", -2), ("tatsusnarl2", -3), ("tatsusnarl3", -3))]
S["tempest"] = [low(mix((F(T(a, p), 1250, 800), .90), (F(T(b, -5), 300, 800), .30), (thump(110, 40, 260, 2.4), .20)), 6500) for a, p, b in (("tempest0", -1, "strike0"), ("tempest1", 0, "strike2"), ("tempest3", 0, "strike3"), ("tempest2", -2, "strike0"))]
S["vesper"] = [low(mix((F(T(a, p), 1050, 800), .85), (F(T(a, p + 12), 900, 600), .42, 60), (F(T(b, 0, before=8), 300, 1400), .42)), 6000) for a, p, b in (("vesper0", 0, "toll2"), ("vesper1", -2, "toll3"), ("vesper2", 2, "toll1"), ("vesper3", 3, "toll2"))]
S["aurelion"] = [crisp(low(mix((F(T(a, p), 900, 800), .90), (F(T(b, -7, before=8), 400, 1500), .30), (thump(105, 38, 300, 2.6), .20)), 6500), .5, 1200) for a, p, b in (("aurelion0", 0, "toll2"), ("aurelion2", 0, "toll3"), ("aurelion3", 0, "toll1"), ("aurelion1", 2, "toll2"))]
S["growl"] = [low(F(T(a, p), 380, 320), 4500) for a, p in (("growl0", -1), ("growl1", -2), ("growl2", -1), ("growl3", 0))]

# --- bells, lightning and light
S["bell"] = [low(mix((F(T(a, p, before=4), 90, 1000), .85), (F(T(b, -9), 20, 260), .16)), 7000) for a, p, b in (("toll1", 8, "bell0"), ("toll3", 8, "bell2"), ("toll2", 6, "bell0"))]
S["toll"] = [low(mix((F(T(a, p, before=6), 260, 2100), .85), (F(T(a, p - 12, before=12), 200, 1500), .30), (thump(150, 70, 80), .12)), 5500) for a, p in (("toll2", -5), ("toll3", -3), ("toll1", -3))]
S["strike"] = [low(mix((F(T(a), 230, 700), .85), (T(b, before=4, long=120), .40), (thump(170, 44, 160, 2.4), .30)), 8000) for a, b in (("strike0", "crack1"), ("strike2", "crack2"), ("strike3", "crack3"), ("strike1", "crack1"))]
S["laser"] = [low(mix((F(T(a), 1000, 620), .85), (thump(140, 40, 260, 2.4), .26)), 6500) for a in ("laser0", "laser1", "laser3")]
S["sweep"] = [low(mix((T(a, before=b, long=760), .85), (F(T("hurl0", -5, before=120), 260, 420), .45)), 6500) for a, b in (("sweep1", 260), ("sweep2", 220), ("sweep3", 300), ("sweep0", 220))]

# what is heard all the time leaves the deepest notes to the big moments
for k in ("shot", "hard", "cross", "step", "splat", "near", "stone", "tock", "beam", "disc", "zap", "bounce", "catch"): S[k] = [high(x, 115) for x in S[k]]
S["hit"] = [high(x, 150) for x in S["hit"]]
for k in ("cut", "launch", "slice"): S[k] = [low(x, 6000, 1) for x in S[k]]   # a blade has an edge, but it does not hiss
for k in ("pop", "boom", "kick", "hurt", "snap", "cut", "clang", "land", "daze", "hitbig", "loaded", "slam", "popbig", "sweep", "strike", "clap", "long", "lob", "bolt", "splash"): S[k] = [lean(x, .62) for x in S[k]]


def one(job):
    name, i, x = job; y = save(name, i, x); m = y.mean(1) if y.ndim == 2 else y; e = level(m); X = np.abs(np.fft.rfft(m, 1 << 17)) ** 2; f = np.fft.rfftfreq(1 << 17, 1 / SR); X /= X.sum()
    return (f"{name} {i}", len(m) / SR, e.argmax() / SR * 1000, np.abs(y).max(), ear(y), *(100 * X[(f >= a) & (f < b)].sum() for a, b in ((0, 120), (120, 500), (500, 2000), (2000, 6000), (6000, 22050)))), y.size * 2


if __name__ == "__main__":
    from multiprocessing import Pool
    only = sys.argv[3:]
    with Pool(4) as pool: rows = pool.map(one, [(n, i, x) for n, all_ in S.items() for i, x in enumerate(all_) if not only or n in only])
    for r, _ in rows: print("%-10s %.2f s  peak after %4.0f ms  top %.2f  ear %.2f | %2.0f %2.0f %2.0f %2.0f %2.0f" % r)
    print(len(rows), "takes of", len(S), "sounds,", round(sum(b for _, b in rows) / 1e6, 1), "MB;", len(used), "raw takes used:", *sorted(used))
