"""Turns one finished track into the layers the game mixes.

    python layers.py <track.wav> <folder with drums.wav, bass.wav, other.wav, vocals.wav> <name> <beats a minute> <bars> <folder to write into>

The four parts come from Demucs, a free tool that takes a track apart (python -m demucs track.wav).
a  between fights: the chords and the melody, with a softer bass and no drums
b  everything that is missing from a. With both at full level you hear the track itself, untouched
e  while Echo is out: the melody again, a moment later, left and right in turn, like an echo
"""
import subprocess, sys
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, sosfiltfilt

SR = 44100
track, parts, name, bpm, bars, out = sys.argv[1:7]
bpm = float(bpm); bars = int(bars)
full, sr = sf.read(track, always_2d=True); assert sr == SR
drums, bass, other, vocals = (sf.read(f"{parts}/{k}.wav", always_2d=True)[0][:len(full)] for k in ("drums", "bass", "other", "vocals"))


def low(x, hz, n=2): return sosfiltfilt(butter(n, hz, "low", fs=SR, output="sos"), x, axis=0)
def high(x, hz, n=2): return sosfiltfilt(butter(n, hz, "high", fs=SR, output="sos"), x, axis=0)


# the deepest notes a little softer over the whole track: that room belongs to the hits and the explosions
full = full - .22 * low(full, 85); bass = bass - .22 * low(bass, 85)
long = round(bars * 240 / bpm * SR)

# the calm version. Taking a track apart leaves a little grit at the very top, so that goes too
calm = low(other + vocals, 7500) * .72 + low(bass, 900) * .26


def loop(x):
    """The end runs into the start: what rings on after the last bar is laid over the first moments."""
    y = x[:long].copy(); n = int(.012 * SR); k = np.linspace(0, 1, n)[:, None]
    y[:n] = x[:n] * np.sqrt(k) + x[long:long + n] * np.sqrt(1 - k); return y


a = loop(calm); b = loop(full) - a
# Echo's voice: three sixteenths later, then again softer on the other side. It wraps round, so it needs no seam of its own
lead = high(low(other + vocals, 6500), 700)[:long].mean(1); step = 60 / bpm / 4; e = np.zeros((long, 2))
for i, g in enumerate((.62, .42, .27, .16)): e[:, i % 2] += np.roll(lead, round((i + 1) * 3 * step * SR)) * g; e[:, 1 - i % 2] += np.roll(lead, round((i + 1) * 3 * step * SR)) * g * .25

peak = np.abs(a + b).max(); gain = float(sys.argv[7]) if len(sys.argv) > 7 else .80 / peak
db = lambda x: 10 * np.log10((x ** 2).mean() + 1e-12)
print(f"{name}: {long} samples; whole {db(a + b) + 20 * np.log10(gain):.1f} dB, calm {db(a) + 20 * np.log10(gain):.1f}, echo {db(e) + 20 * np.log10(gain):.1f}; peak {peak * gain:.2f}")
for k, x in (("a", a), ("b", b), ("e", e)):
    x = x * gain; print(k, "peak %.2f" % np.abs(x).max(), "seam %.4f, usual step %.4f" % (np.abs(x[0] - x[-1]).max(), np.abs(np.diff(x, axis=0)).mean() * 4))
    sf.write(f"{out}/{name}_{k}.wav", x.clip(-1, 1), SR, subtype="FLOAT")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f"{out}/{name}_{k}.wav", "-c:a", "libvorbis", "-q:a", "3" if k != "e" else "1", f"{out}/{name}_{k}.ogg"], check=True)
