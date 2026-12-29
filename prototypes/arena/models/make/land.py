"""Rock that the places share: cliffs under the edge, ground for what stands behind it, and the stepping stones. Colours, grass and snow come from the paint (relic.gdshaderinc), so the same rock can be warm, purple or frozen.
Metres: x to the right, y up, z towards you.
    python land.py              everything
    python land.py cliff        only what begins like that (the rest is taken from the last time)"""
import sys, os
from sculpt import *
from relic import rough
from works import STONES

def cliff(P, i):
    """What you see under the edge: tall split rock with a lip of turf, narrower and narrower. 4.6 wide."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; down = np.clip(-y, 0, 12); long = 6.6 + 1.5 * noise(P * [1, 0, 0], .55, 40 + i) + (1.4 if i == 1 else 0) - .55 * np.abs(x)
    front = .30 - .20 * down - .012 * down ** 2 - .42 * np.exp(-((y + 1.05) / .50) ** 2) + .16 * np.exp(-((y + .32) / .30) ** 2); d = np.maximum(np.maximum(np.abs(x) - 2.28 + .10 * down, z - front), np.maximum(-3.6 - z, np.maximum(y + .06, -y - long)))
    col = chisel(P * np.array([1, .20, 1], F) + i * 7.7, 1.55, .95, 50 + i, 1.5); body = np.clip(down * 1.6 - .5, 0, 1); d = d + (col + .10) * body + chisel(P * np.array([1, .5, 1], F) + i, .62, .16, 60 + i) * body + chisel(P + i * 3, .8, .10, 70 + i) * (1 - body)
    shelf = np.abs(((y + .5 * noise(P, [.3, 0, .3], 4 + i)) / 2.7) % 1 - .5) * 2.7; return d + .13 * np.exp(-((1.35 - shelf) / .20) ** 2) * body, 0.0, .5 + .20 * noise(P, [.45, .16, .45], 9 + i) * np.clip(-1.2 * P[:, 1] - .3, 0, 1)

def ledge(P, i):
    """Ground for what stands behind the edge, 5.2 wide and 5.8 deep: flat on top, split rock below."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; down = np.clip(-y, 0, 9); X = np.stack([x + .25 * noise(P, .5, 5 + i), z + .25 * noise(P, .5, 6 + i)], 1); o = outline(X, [(-2.5, .3), (2.5, .3), (2.75, -1.4), (2.6, -4.2), (1.7, -5.3), (-1.8, -5.3), (-2.7, -4.0), (-2.7, -1.2)])
    d = np.maximum(o + .20 * down + .02 * down ** 2 - .10 * np.exp(-((y + .35) / .3) ** 2), np.maximum(y + .03 + .06 * noise(P, .9, 21 + i), -7.2 - y + .8 * noise(P, .5, 3 + i))); body = np.clip(down * 1.5 - .4, 0, 1)
    d = d + (chisel(P * np.array([1, .22, 1], F) + i * 5.1, 1.7, 1.0, 80 + i, 1.4) + .1) * body + chisel(P, .6, .13, 84 + i) * body; return d, 0.0, .5 + .20 * noise(P, [.4, .15, .4], 19 + i) * np.clip(-1.2 * P[:, 1] - .3, 0, 1)

def isle(P, i):
    """A stepping stone: a flat top the walkable outline fits on, and torn rock under it that runs out into a few teeth."""
    a, b, t = STONES[i]; pts = [(np.cos(2 * np.pi * (k + .5) / 8 + t * .3) * a, np.sin(2 * np.pi * (k + .5) / 8 + t * .3) * b) for k in range(8)]; o = outline(P[:, [0, 2]], pts); y = P[:, 1]; r = min(a, b); down = np.clip(-y, 0, 99) / r
    grow = r * (.10 * down + .62 * down ** 2.0); tooth = noise(P, [.9 / r, .0, .9 / r], 30 + i) * r * .75; d = np.maximum((o - .22 + grow) * .72, np.maximum(y + .02, -y - r * 1.45 - tooth)); body = np.clip(-y * 3 - .5, 0, 1)
    d = d + (chisel(P * np.array([1, .30, 1], F) + i * 3.3, .62 * r, .36 * r, 95 + i, 1.4) + .04 * r) * body + chisel(P, .5, .08, 97 + i) * body; d = d - .10 * np.exp(-((y + .30) / .20) ** 2); return smax(d, y + .02, .03), 0.0, .5 + .20 * noise(P, [.5, .2, .5], 29 + i) * np.clip(-1.2 * P[:, 1] - .3, 0, 1)

T = lambda *a, **k: Thing(*a, **k)
def everything():
    out = []
    for i in range(3): out.append(T(f"cliff{i}", lambda P, i=i: cliff(P, i), [-3.0, -9.6, -3.9], [3.0, .3, 1.4], .085, 1700))
    for i in range(2): out.append(T(f"ledge{i}", lambda P, i=i: ledge(P, i), [-3.4, -8.4, -6.0], [3.4, .3, 1.0], .085, 1900))
    for i, q in enumerate(STONES): r = max(q[0], q[1]) + .8; out.append(T(f"isle{i}", lambda P, i=i: isle(P, i), [-r, -min(q[0], q[1]) * 2.4, -r], [r, .25, r], .055 if i < 5 else .09, 1300 if i < 5 else 2300))
    return out
if __name__ == "__main__": make(everything(), "land", os.environ.get("KEEP", "/tmp/land_keep"), sys.argv[1:])
