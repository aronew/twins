"""The places themselves, heard under the music: wind and birds in the meadow, water under the wharf, rain on Vesper's court.
Makes the loops music/air<look>_a.ogg from raw takes (sounds/make/takes).

    python air.py <folder with the takes> <folder to write into> [looks]
"""
import glob, subprocess, sys
import numpy as np
import soundfile as sf
from scipy.ndimage import uniform_filter1d
from scipy.signal import butter, sosfiltfilt

SR = 44100; LONG = 26 * SR; OVER = SR   # the last second runs into the first


def get(name): return sf.read(glob.glob(f"{sys.argv[1]}/{name}.*")[0], always_2d=True)[0]
def band(x, lo, hi): return sosfiltfilt(butter(2, [lo, hi], "band", fs=SR, output="sos"), x, axis=0)
def loop(x):
    y = x[:LONG].copy(); k = np.linspace(0, np.pi / 2, OVER)[:, None]; y[:OVER] = x[:OVER] * np.sin(k) + x[LONG:LONG + OVER] * np.cos(k); return y
def even(x, k=.6):
    """Quiet stretches a little louder, loud ones a little softer."""
    e = np.sqrt(np.maximum(uniform_filter1d((x ** 2).mean(1), SR, mode="wrap"), 0) + 1e-12); return x * ((e / e.mean()) ** -k)[:, None]
def rms(x): return np.sqrt((x ** 2).mean())
def later(x, sec, flip=True): y = np.roll(x, sec * SR, 0); return y[:, ::-1] if flip else y


# look: [take, lowest and highest Hz, how loud, how much of it is evened out, seconds later]. The numbers are the game's: 0 meadow, 1 ruins, 2 home, 3 court, 4 wharf, 5 Vesper's court, 6 the throne
PLACES = {
    0: [["wind1", 160, 7000, 1.0, .6, 0], ["wind0", 200, 5000, .5, .6, 11], ["birds0", 1800, 12000, .39, 0, 0], ["birds1", 1800, 12000, .39, 0, 13]],
    1: [["airruins0", 170, 9000, 1.0, .5, 0], ["airruins1", 200, 9000, .6, .5, 12], ["wind0", 500, 5000, .25, .6, 5]],
    2: [["airhome0", 250, 10000, 1.0, .5, 0], ["airhome1", 300, 9000, .7, .5, 12], ["birds1", 1800, 11000, .22, 0, 7]],
    3: [["airruins1", 200, 2500, 1.0, .7, 4], ["aircourt1", 180, 2600, .55, .5, 0], ["aircourt0", 2000, 8000, .20, .7, 0], ["aircourt1", 2000, 8000, .16, .7, 13]],
    4: [["airwharf0", 150, 9000, 1.0, .4, 0], ["airwharf1", 180, 9000, .8, .4, 13]],
    5: [["airrain0", 300, 11000, 1.0, .4, 0], ["airbell0", 45, 900, .70, .5, 0], ["airbell1", 45, 900, .45, .5, 13]],
    6: [["airthrone0", 120, 9000, 1.0, .5, 0], ["airthrone1", 120, 9000, .8, .5, 13], ["aircourt1", 2000, 7000, .08, .7, 4]],
}
LOUD = -23.0   # as loud to the ear as the meadow (LUFS)


def heard(file):
    said = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", file, "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
    return float(said.split("Integrated loudness:")[1].split("I:")[1].split("LUFS")[0])


for look, parts in PLACES.items():
    if len(sys.argv) > 3 and str(look) not in sys.argv[3:]: continue
    y = np.zeros((LONG, 2))
    for take, lo, hi, loud, calm, sec in parts: x = loop(band(get(take), lo, hi)); x = even(x, calm) if calm else x; y += later(x / rms(x) * loud, sec, sec % 2 == 1)
    y *= 10 ** (-27 / 20) / rms(y); w = f"{sys.argv[2]}/air{look}_a.wav"; sf.write(w, y, SR, subtype="FLOAT"); y *= 10 ** ((LOUD - heard(w)) / 20); y = np.tanh(y * 1.2) / 1.2; sf.write(w, y, SR, subtype="FLOAT")
    print("air%d: %.1f LUFS, seam %.4f, usual step %.4f, peak %.2f" % (look, heard(w), np.abs(y[0] - y[-1]).max(), np.abs(np.diff(y, axis=0)).mean(), np.abs(y).max()))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-c:a", "libvorbis", "-q:a", "2", w[:-3] + "ogg"], check=True)
