"""The sounds a bullet makes when it hits, cut together from public-domain recordings (see CREDITS.md).

    python make.py <folder with the Sonic Pi samples> <folder to write into>

Every sound comes in several takes that differ a little, so fast fire never repeats itself exactly.
Nothing here rings, hisses or clashes: those are what make a hit sound tiring at fifteen a second.
"""
import subprocess, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
SRC, OUT = (sys.argv + ["", ""])[1:3]
_got = {}


def rec(name, semis=0.0, skip=0.0):
    """A recording from the moment it starts, played higher or lower."""
    if name not in _got:
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{SRC}/{name}.flac", "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
        x = np.frombuffer(raw, np.float32).astype(float)
        x = x / np.abs(x).max()
        _got[name] = x[max(0, int(np.argmax(np.abs(x) > .06)) - 20):]
    x = _got[name][int(skip * SR):]
    step = 2 ** (semis / 12)
    return np.interp(np.arange(0, len(x) - 1, step), np.arange(len(x)), x)


def cut(x, low=None, high=None):
    """Keep what lies between two pitches (Hz)."""
    if low: x = sosfilt(butter(2, low, "high", fs=SR, output="sos"), x)
    if high: x = sosfilt(butter(3, high, "low", fs=SR, output="sos"), x)
    return x


def fade(x, speed, sec):
    """Die away at a speed, and be over after so many seconds."""
    n = int(sec * SR); x = np.pad(x, (0, max(0, n - len(x))))[:n]; t = np.arange(n) / SR
    return x * np.exp(-speed * t) * np.minimum(1, (n - np.arange(n)) / (.012 * SR)) * np.minimum(1, t / .0012)


def thump(f0, f1, sec, speed):
    """A round low knock that drops in pitch: the weight under a hit."""
    n = int(sec * SR); t = np.arange(n) / SR; f = f1 + (f0 - f1) * np.exp(-t * 60)
    return np.sin(np.cumsum(f) / SR * 2 * np.pi) * np.exp(-speed * t)


def mix(*parts):
    out = np.zeros(max(len(p) + int(at * SR) for p, _, at in parts))
    for p, loud, at in parts:
        i = int(at * SR); m = np.abs(p).max() or 1; out[i:i + len(p)] += p / m * loud
    return out


def ear(x):
    """How loud it seems, roughly: the ear hears lows less and 2 to 5 kHz more."""
    X = np.fft.rfft(x, 2 * SR); f = np.fft.rfftfreq(2 * SR, 1 / SR); f2 = np.maximum(f, 1) ** 2
    a = 12194 ** 2 * f2 ** 2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2)) * 1.2589
    return np.sqrt((np.abs(X * a) ** 2).sum() / len(X) / SR) * 10


def soft(i):   # a padded glove on a drum
    skin = ["tabla_te1", "tabla_te2", "tabla_te_m", "tabla_tas1", "tabla_ke2"][i]; up = [0, 1.5, -1.5, -3, 3][i]
    return mix((fade(cut(rec("drum_tom_hi_soft", 4 + up * .6), 70, 1500), 38, .11), .85, 0), (fade(cut(rec(skin, up), 250, 3200), 45, .06), .85, 0), (thump(260, 118 + 6 * up, .08, 48), .45, 0))


def pop(i):   # a ripe berry: round, a little wet, bouncing up at the end
    up = [0, 2, -2, 3.5, -3.5][i]
    wet = cut(np.random.default_rng(i).normal(size=int(.05 * SR)), 500, 2200)
    return mix((fade(cut(rec("elec_pop", up - 4, .016), 90, 2600), 34, .09), .80, 0), (fade(rec("elec_flip", up + 3), 30, .05), .55, 0), (fade(wet, 95, .05), .30, 0), (thump(210, 105, .08, 42), .55, 0))


def snap(i):   # a quick dry smack, the sharpest of them, with the hiss taken off
    a, b = [("perc_snap2", 0), ("perc_snap", -5), ("perc_snap2", -2.5), ("perc_snap", -7), ("perc_snap2", 2)][i]
    return mix((fade(cut(rec(a, b), 500, 5200), 60, .06), .95, 0), (fade(cut(rec(["tabla_te1", "tabla_te2", "tabla_te_m"][i % 3], 2), 150, 3500), 60, .04), .45, 0), (thump(300, 130, .07, 55), .80, 0))


def hush(i):   # only the weight: you feel it more than you hear it
    up = [0, 1.5, -1.5, 3, -3][i]
    return mix((fade(cut(rec("elec_soft_kick", up + 4), 60, 900), 34, .09), .8, 0), (fade(cut(rec("tabla_ke3", up + 5), 60, 1100), 40, .07), .5, 0))


def hard(i):   # off a shield, armour or a shell: a dull knock on wood, so you hear it does little
    up = [0, 2, -2, 1][i]
    return mix((fade(cut(rec(["tabla_na_s", "tabla_tas3", "tabla_na_s", "tabla_tas2"][i], up - 2), 250, 2600), 46, .08), .70, 0), (fade(cut(rec("elec_wood", up + 7), 150, 2200), 50, .06), .45, 0), (thump(420, 260, .05, 70), .40, 0))


def big(i):   # a gold, loaded shot: the same family, with a real punch under it
    up = [0, 1.5, -1.5][i]
    return mix((fade(cut(rec("drum_tom_mid_hard", up + 2), 50, 2400), 14, .24), .90, 0), (fade(cut(rec("perc_impact2", up - 4), 120, 3000), 26, .14), .55, 0), (thump(230, 62, .20, 17), .80, 0), (fade(cut(rec("perc_snap2", up - 3), 500, 4000), 60, .06), .25, 0))


def both(i):   # both twins on one enemy: two warm notes a fifth apart, close together
    up = [0, 2, -2][i]
    return mix((fade(cut(rec("tabla_na_o", up), 200, 2400), 20, .16), .60, 0), (fade(cut(rec("tabla_na_o", up + 7), 200, 2800), 22, .18), .60, .045), (thump(200, 96, .10, 34), .50, 0))


# name: how to make it, how many takes, how loud it seems next to the others
ALL = {"soft": (soft, 5, 1.0), "pop": (pop, 5, 1.0), "snap": (snap, 5, 1.0), "hush": (hush, 5, .42), "hard": (hard, 4, .80), "big": (big, 3, 1.7), "both": (both, 3, 1.0)}

if __name__ == "__main__":
    made = {}
    for name, (how, takes, loud) in ALL.items():
        for i in range(takes): x = how(i); made[name, i] = x / ear(x) * loud
    top = max(np.abs(x).max() for x in made.values())
    for (name, i), x in made.items():
        with wave.open(f"{OUT}/{name}{i}.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x / top * .92 * 32767).astype("<i2").tobytes())
        print(f"{name}{i}  {len(x) / SR * 1000:4.0f} ms  peak {np.abs(x).max() / top * .92:.2f}")
