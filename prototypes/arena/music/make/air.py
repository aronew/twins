"""The meadow itself: wind through the grass, and birds. Makes the loop music/air0_a.ogg from raw takes (sounds/make/takes).

    python air.py <folder with wind0, wind1, birds0 and birds1.ogg> <folder to write into>
"""
import subprocess, sys
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfiltfilt

SR = 44100; LONG = 26 * SR; OVER = SR   # the last second runs into the first


def get(name): return sf.read(f"{sys.argv[1]}/{name}.ogg", always_2d=True)[0]
def band(x, lo, hi): return sosfiltfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x, axis=0)
def loop(x):
    y = x[:LONG].copy(); k = np.linspace(0, np.pi / 2, OVER)[:, None]; y[:OVER] = x[:OVER] * np.sin(k) + x[LONG:LONG + OVER] * np.cos(k); return y
def even(x, k=.6):
    """Quiet stretches a little louder, loud ones a little softer."""
    e = np.sqrt(np.convolve((x ** 2).mean(1), np.ones(SR) / SR, "same") + 1e-12); return x * ((e / e.mean()) ** -k)[:, None]


wind = even(loop(band(get("wind1"), 160, 7000))); far = np.roll(even(loop(band(get("wind0"), 200, 5000))), 11 * SR, 0)[:, ::-1]
birds = loop(band(get("birds0"), 1800, 12000)) + np.roll(loop(band(get("birds1"), 1800, 12000)), 13 * SR, 0)
rms = lambda x: np.sqrt((x ** 2).mean()); y = wind / rms(wind) + far / rms(far) * .5 + birds / rms(birds) * .55
y *= 10 ** (-27 / 20) / rms(y); y = np.tanh(y * 1.2) / 1.2
print("seam %.4f, usual step %.4f, peak %.2f" % (np.abs(y[0] - y[-1]).max(), np.abs(np.diff(y, axis=0)).mean(), np.abs(y).max()))
sf.write(f"{sys.argv[2]}/air0_a.wav", y, SR); subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f"{sys.argv[2]}/air0_a.wav", "-c:a", "libvorbis", "-q:a", "2", f"{sys.argv[2]}/air0_a.ogg"], check=True)
