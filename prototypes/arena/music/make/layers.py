"""Turns one finished track into the layers the game mixes.

    python layers.py <track.wav> <folder with drums.wav, bass.wav, other.wav, vocals.wav> <name> <beats a minute> <bars> <folder to write into> [kind]

bars: how many to loop from the start (64), or which ones to keep (8-32,40-56 leaves out a quiet start and a quiet middle).
kind: calm (the default, for places), boss, or whole (home: nothing to fight, so a is the track itself and there is no b).

The four parts come from Demucs, a free tool that takes a track apart (python -m demucs track.wav).
a  between fights: the chords and the melody, with a softer bass and no drums
b  everything that is missing from a. With both at full level you hear the track itself, untouched
   For a boss the fight is on from the start. So a has the drums, the bass and a darker, softer melody, and b brings the rest when it gets angry
e  while Echo is out: the melody again, a moment later, left and right in turn, like an echo
"""
import os, subprocess, sys
import numpy as np
import soundfile as sf
from scipy.ndimage import minimum_filter1d, uniform_filter1d
from scipy.signal import butter, sosfilt, sosfiltfilt

SR = 44100
track, parts, name, bpm, bars, out = sys.argv[1:7]; kind = (sys.argv + ["calm"])[7]
bpm = float(bpm); keep = [[int(v) for v in r.split("-")] for r in (bars if "-" in bars else "0-" + bars).split(",")]; bars = sum(b - a for a, b in keep)
full, sr = sf.read(track, always_2d=True); assert sr == SR
drums, bass, other, vocals = (sf.read(f"{parts}/{k}.wav", always_2d=True)[0][:len(full)] for k in ("drums", "bass", "other", "vocals"))


def low(x, hz, n=2): return sosfiltfilt(butter(n, hz, "low", fs=SR, output="sos"), x, axis=0)
def high(x, hz, n=2): return sosfiltfilt(butter(n, hz, "high", fs=SR, output="sos"), x, axis=0)


# some tracks come out darker or narrower than the meadow: [depth below 110 Hz, brightness above 2 kHz, both in dB, and how wide]
TONE = {"home": [-3.5, 9, 1.8], "wharf": [0, 4, 1.15]}
if name in TONE:
    lo, hi, wide = TONE[name]
    def tone(x):
        x = x + (10 ** (lo / 20) - 1) * low(x, 110, 1) + (10 ** (hi / 20) - 1) * high(x, 2000, 1); m = x.mean(1, keepdims=True); return m + (x - m) * wide
    full, drums, bass, other, vocals = [tone(x) for x in (full, drums, bass, other, vocals)]

# the deepest notes a little softer over the whole track: that room belongs to the hits and the explosions
full = full - .22 * low(full, 85); bass = bass - .22 * low(bass, 85)
long = round(bars * 240 / bpm * SR)

BASS = {"vesper": .45}   # its bass does nearly all the work, so while it is calm it holds back
# the calm version. Taking a track apart leaves a little grit at the very top, so that goes too
calm = low(other + vocals, 7500) * .72 + low(bass, 900) * .26
if kind == "boss": calm = drums * .92 + bass * BASS.get(name, .95) + low(other + vocals, 2600) * .50
if kind == "whole": calm = full
at = lambda bar: round(bar * 240 / bpm * SR)


def loop(x):
    """The end runs into the start: what rings on after the last bar is laid over the first moments."""
    n = int(.012 * SR); k = np.linspace(0, 1, n)[:, None]; y = []
    for i, (f, t) in enumerate(keep):   # every piece starts with a trace of what would have followed the piece before it
        p = x[at(f):at(t)].copy(); end = at(keep[i - 1][1]); p[:n] = p[:n] * np.sqrt(k) + x[end:end + n] * np.sqrt(1 - k); y.append(p)
    y = np.concatenate(y); y = np.pad(y, ((0, max(0, long - len(y))), (0, 0)), "edge")[:long]; return y


a = loop(calm); b = loop(full) - a
# Echo's voice: three sixteenths later, then again softer on the other side. It wraps round, so it needs no seam of its own
lead = loop(high(low(other + vocals, 6500), 700)).mean(1); step = 60 / bpm / 4; e = np.zeros((long, 2))
for i, g in enumerate((.62, .42, .27, .16)): e[:, i % 2] += np.roll(lead, round((i + 1) * 3 * step * SR)) * g; e[:, 1 - i % 2] += np.roll(lead, round((i + 1) * 3 * step * SR)) * g * .25


def heard(x):
    """How loud it is to the ear (LUFS)."""
    sf.write(f"{out}/{name}_.wav", x, SR, subtype="FLOAT")
    said = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", f"{out}/{name}_.wav", "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr; os.remove(f"{out}/{name}_.wav")
    return float(said.split("Integrated loudness:")[1].split("I:")[1].split("LUFS")[0])


# every piece as loud as the others. Where a drum would stick out too far, all layers step back together for a moment, so that they still add up to the track
WANT = -16.5 if kind == "whole" else -13.4; MOST = .84
gain = 10 ** ((WANT - heard(a + b)) / 20); near = round(.004 * SR); top = np.abs((a + b) * gain).max(1)
duck = np.minimum(1, MOST / np.maximum(top, 1e-9)); duck = uniform_filter1d(minimum_filter1d(duck, 2 * near + 1, mode="wrap"), 2 * near + 1, mode="wrap")[:, None]
a, b = a * duck, b * duck; db = lambda x: 10 * np.log10((x ** 2).mean() + 1e-12) + 20 * np.log10(gain)
e *= 10 ** ((db(a + b) - 18 - db(e)) / 20)   # Echo's voice always the same distance below the track
print(f"{name}: {long} samples; {heard((a + b) * gain):.1f} LUFS; whole {db(a + b):.1f} dB, calm {db(a):.1f}, echo {db(e):.1f}; peak {np.abs(a + b).max() * gain:.2f}; held back {100 * (duck < .99).mean():.1f}% of the time, most {20 * np.log10(duck.min()):.1f} dB")
for k, x in (("a", a), ("b", b), ("e", e)):
    if k == "b" and kind == "whole": continue
    x = x * gain; print(k, "peak %.2f" % np.abs(x).max(), "seam %.4f, usual step %.4f" % (np.abs(x[0] - x[-1]).max(), np.abs(np.diff(x, axis=0)).mean() * 4))
    sf.write(f"{out}/{name}_{k}.wav", x.clip(-1, 1), SR, subtype="FLOAT")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f"{out}/{name}_{k}.wav", "-c:a", "libvorbis", "-q:a", "3" if k != "e" else "1", f"{out}/{name}_{k}.ogg"], check=True)
