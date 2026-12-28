"""The two short pieces that play once: winning and losing. Cuts them out of longer takes.

    python ends.py <folder with the takes> <folder to write into>
"""
import subprocess, sys
import numpy as np
import soundfile as sf

SR = 44100
# from which second to which, over how many it fades at the end, and how loud (LUFS). The winning one starts on a bar and lands on its last chord
CUT = {"won": [5.895, 12.0, 1.6, -13.5], "lost": [0.0, 9.6, 2.4, -18.0]}
for name, (a, b, out, want) in CUT.items():
    x = sf.read(f"{sys.argv[1]}/{name}.ogg", always_2d=True)[0][round(a * SR):round(b * SR)]; n = round(out * SR)
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n))[:, None] ** 2; k = 130 if a else 1; x[:k] *= np.linspace(0, 1, k)[:, None]
    sf.write("/tmp/end.wav", x, SR, subtype="FLOAT"); t = subprocess.run("ffmpeg -hide_banner -i /tmp/end.wav -af ebur128 -f null - 2>&1 | grep -E '^ +I:' | tail -1", shell=True, capture_output=True, text=True).stdout
    x *= 10 ** ((want - float(t.split()[1])) / 20); p = np.abs(x); x = np.where(p > .7, np.sign(x) * (.7 + .18 * np.tanh((p - .7) / .18)), x); sf.write(f"{sys.argv[2]}/{name}_a.ogg", x, SR, format="OGG", subtype="VORBIS"); print(name, "%.2f s" % (len(x) / SR), "peak %.2f" % np.abs(x).max(), t.strip())
