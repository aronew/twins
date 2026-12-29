"""Where Aurelion waits: the seat he got up from. It is as high as a house of six floors, and it is empty; half of its back has gone the way of everything else here, up into the storm.
Round the floor: stones with a band of gold let into them, and clasps where the seams of crystal reach the edge. For the distance: his castle, on its own rock.
Metres: x to the right, y up, z towards you. throne.gd puts the pieces together.
    python sovereign.py            everything
    python sovereign.py seat       only what begins like that (the rest is taken from the last time)"""
import sys, os
from sculpt import *
from relic import rough, hashf, courses, masonry
from bells import Heap, IRON, STONE, WOOD

HOLE = (0.0, 12.3); SPIKES = [(0.0, 21.0, 1.55), (-2.7, 18.2, 1.25), (2.7, 18.2, 1.25), (-4.9, 15.3, 1.10), (4.9, 15.3, 1.10)]   # where the round window is; the points of the crown: x, how high, half width
def crownline(x, y):
    """Flat: the outline of the back, with a crown of five points on it."""
    X = np.stack([x, y], 1); d = outline(X, [(-5.2, 0), (5.2, 0), (5.9, 7.0), (6.1, 11.2), (5.6, 12.6), (-5.6, 12.6), (-6.1, 11.2), (-5.9, 7.0)])
    for a, h, w in SPIKES: d = np.minimum(d, outline(X, [(a - w, 10.5), (a + w, 10.5), (a + w * 1.12, h - 3.4), (a + .06, h), (a - .06, h), (a - w * 1.12, h - 3.4)]))
    return d
def split(x, y): return (x - 1.5) * .80 + (y - 10.4) * .52 + .55 * np.sin(y * 1.1 + .6) + .25 * np.sin(y * 2.9)   # where it broke: above 0 is what has gone
def back(P, gone):
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; Z = z + 3.2; H = Heap(P); f = crownline(x, y); r = np.hypot(x - HOLE[0], y - HOLE[1]); a = np.arctan2(y - HOLE[1], x - HOLE[0]); th = .95 - .022 * np.clip(y, 0, 21)
    wall = np.maximum(f, np.abs(Z) - th); b, n = masonry(P, wall, x + .2, y + .4, 1.9, 3.3, 41.0, .10, .15, .22); b = np.maximum(b, 2.35 - r); b = b + .20 * np.exp(-((f + .95) / .10) ** 2) * (Z > 0)   # a groove along the edge
    H.add(b, STONE, n); H.add(np.maximum(np.maximum(np.abs(f + .42) - .27, np.abs(Z) - th - .20), .6 - y) + .04 * (np.abs(((y * .55 + x * .2) % 1) - .5) < .04), IRON, .7)   # gold along the edge, over the front and the back
    H.add(np.maximum(np.abs(r - 2.72) - .42, np.abs(Z) - th - .34) + .05 * (np.abs(((a / (2 * np.pi) * 16) % 1) - .5) < .05), IRON, .85); H.add(np.maximum(np.abs(r - 3.62) - .13, np.abs(Z) - th - .16), IRON, .5)
    k = (a / (2 * np.pi) * 12 + .5) % 1 - .5; ray = np.maximum(np.maximum(np.abs(k) * 2 * np.pi / 12 * r - .30 * np.clip((5.2 - r) / 1.5, 0, 1), np.maximum(3.7 - r, r - 5.1)), np.abs(Z) - th - .13) * .8; H.add(np.maximum(ray, f + .8), IRON, .6)   # a sun, where his head was
    s = split(x, y) + .30 * chisel(P, .9, .8, 7); H.d = np.maximum(H.d, -s + .06) if gone else np.maximum(H.d, s + .06); return H, np.clip(1 - np.abs(s) / .30, 0, 1)
def seat(P):
    """All of it but the upper right of the back."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; H, fresh = back(P, False)
    b, n = masonry(P, box(P, [0, 2.9, -.4], [8.6, 3.4, 5.4], None, .10), np.where(np.abs(x) > 4.2, z + 9, x), y + .3, 1.62, 2.8, 51.0, .10, .15, .22); H.add(b, STONE, n); H.add(box(P, [0, 4.66, -.2], [9.0, .46, 5.9], None, .10), STONE, .85); H.add(box(P, [0, 4.42, 2.72], [9.1, .30, .22], None, .05), IRON, .7)
    q = np.stack([x, y - 2.55], 1); st = np.minimum(np.abs(q[:, 0]) * 2.6 + np.abs(q[:, 1]) * .9 - 1.10, np.abs(q[:, 0]) * .9 + np.abs(q[:, 1]) * 2.6 - 1.10) * .36; H.add(np.maximum(st, np.abs(z - 2.38) - .16), IRON, .9); rr = np.hypot(q[:, 0], q[:, 1]); H.add(np.maximum(np.abs(rr - 1.42) - .10, np.abs(z - 2.35) - .12), IRON, .6)
    for s in (-1, 1):   # the arms: heavy piers, a cap of gold, and horns that point forward
        if s > 0: cutoff = .30 * (x - 5) + y - 5.4 + .5 * chisel(P, .9, .8, 9)
        b, n = masonry(P, box(P, [s * 5.55, 3.4, -.1], [2.5, 6.8, 5.6], None, .10), np.where(np.abs(np.abs(x) - 5.55) > 1.2, z + 5, x), y + .1, 1.55, 2.6, 60.0 + s, .10, .15, .22); b = np.maximum(b, cutoff) if s > 0 else b; H.add(b, STONE, n)
        for h in (1.6, 6.1): v = box(P, [s * 5.55, h, -.1], [2.86, .52, 5.96], None, .08); H.add(np.maximum(v, cutoff) if s > 0 else v, IRON, .7)
        if s < 0: H.add(box(P, [-5.55, 7.15, -.1], [2.9, .72, 6.2], None, .14), STONE, .9); H.add(path(P, [[-5.55, 7.4, 2.0], [-5.6, 8.4, 3.1], [-5.6, 9.9, 3.4], [-5.45, 11.0, 3.0]], [.78, .62, .38, .05], 1, .1), IRON, .8)
    for k in range(4):   # and the way up to it, for somebody much larger than you
        t = .32 + .34 * k; fz = 6.2 - 1.05 * k; half = 8.6 - .40 * k; j, n = courses(x + k * 2.1, x * 0 + .5, 1.0, 3.2, 70.0 + k); H.add(np.maximum(np.maximum(np.abs(x) - half + (n - .5) * .15, np.maximum(z - fz - (n - .5) * .22, -5.2 - z)), np.maximum(y - t - (n - .5) * .08, -1.2 - y)) + np.exp(-(j / .10) ** 2) * .16, STONE, n)
    o = H.out((chisel(P, 1.6, .10, 29) + chisel(P, .55, .016, 38)) * (H.s < .2)); return o[0], fresh * (H.s < .2), o[2], o[3]
def torn(P):
    """The upper right of the back. It has not gone far yet."""
    H, fresh = back(P, True); o = H.out((chisel(P, 1.6, .10, 29) + chisel(P, .55, .016, 38)) * (H.s < .2)); return o[0], fresh * (H.s < .2), o[2], o[3]

# --- round the floor ---------------------------------------------------------------------------------------------------------------
def frame(P, i):
    """An edge stone, 2.9 long: x runs along the edge, z points out. A band of gold is let into the top. 1: a corner is gone, and some of the band."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; H = Heap(P); j, n = courses(x + .4 + i * .5, x * 0 + .5, 1.0, 1.45, 34.0 + i); d = box(P, [0, -.30, 0], [2.92, .80, 1.10], None, .08) + np.exp(-(j / .07) ** 2) * .12 + (n - .5) * .06; d = rough(P, d, .08, .012, 41 + i, .9)
    if i: d = cut(d, ball(P, [1.2, .15, .62], [.75, .42, .50]) + chisel(P, .5, .3, 5), .04)
    H.add(d, STONE, n); g = np.maximum(box(P, [0, .08, .12], [2.94, .20, .34], None, .03), -np.abs(x - .9) + .28 if i else -9.0); H.add(g, IRON, .7); H.add(box(P, [0, -.34, .52], [2.94, .20, .16], None, .03) if not i else np.maximum(box(P, [0, -.34, .52], [2.94, .20, .16], None, .03), x - .5), IRON, .5); return H.out()
def clasp(P):
    """Where a seam of crystal reaches the edge, gold holds it: one half on each side, so that they can part. This is the half to the right."""
    H = Heap(P); H.add(box(P, [.72, -.10, 0], [1.36, .78, 1.42], None, .10), IRON, .7); H.add(box(P, [.76, .32, 0], [.92, .16, 1.0], None, .05), IRON, .9); H.add(np.maximum(box(P, [.50, -1.35, .52], [.86, 2.7, .52], None, .08), (P[:, 0] - .30 - .24 * (P[:, 1] + 2.8)) * .9), IRON, .6); H.add(box(P, [1.05, -.95, .50], [.46, 1.1, .40], None, .06), IRON, .4)
    H.cut(box(P, [.16, .0, 0], [.10, 9, 9], None, .01) + .06, .02); return H.out(chisel(P, .5, .02, 3))
def sign(P):
    """The sign of the place, for the front: a diamond in a frame like two wings. The stone in it is not here."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; X = np.abs(x); H = Heap(P); m = X * .72 + np.abs(y + .62) * .72; H.add(np.maximum(np.abs(m - .82) - .15, np.abs(z) - .26), IRON, .8); w = np.maximum(np.abs((y - .10) - (X - 1.2) * .16 + .10 * np.clip(X - 2.4, 0, 2)) - .24 + .05 * np.clip(X - 1, 0, 3), np.maximum(X - 3.7, .85 - X)); H.add(np.maximum(w, np.abs(z + .06) - .24), IRON, .5); w2 = np.maximum(np.abs(y + .62 + (X - .8) * -.42) - .13, np.maximum(X - 2.5, 1.0 - X)); H.add(np.maximum(w2, np.abs(z + .08) - .18), IRON, .6); return H.out(chisel(P, .5, .02, 3))

# --- for the distance --------------------------------------------------------------------------------------------------------------
def far_castle(P):
    """His castle: a wall with a gate, and many towers with pointed roofs, on a rock of its own."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; d = np.maximum(box(P, [0, 1.4, -.2], [6.4, 3.6, 3.8], None, .05), -np.maximum(np.where(y < 1.2, np.abs(x) - .62, np.hypot(x, y - 1.2) - .62), 1.0 - z)); d = np.minimum(d, box(P, [.2, 3.6, -.9], [3.4, 3.8, 2.4], None, .05)); st = np.zeros(len(P), F)
    d = np.minimum(d, np.maximum(box(P, [0, 3.35, 1.55], [6.5, .5, .36], None, .03), .22 - np.abs((x / .9) % 1 - .5) * .9))
    for a, c, w, h, k in ((-3.1, 1.5, .72, 4.6, 1.0), (3.1, 1.5, .72, 4.1, 1.0), (-1.9, -.7, .66, 7.2, 1.1), (2.0, -.8, .74, 8.6, 1.2), (.2, -1.3, .95, 11.0, 1.3), (-3.3, -1.6, .60, 5.6, 1.0), (3.4, -1.6, .62, 6.3, 1.0), (1.0, .5, .46, 6.4, 1.1)):
        r = np.hypot(x - a, z - c); t = np.maximum(r - w + .02 * y, np.maximum(y - h, -.6 - y)); t = np.minimum(t, np.maximum(r - w * 1.22, np.abs(y - h) - w * .34)); roof = np.maximum((r - w * 1.30 * np.clip(1 - (y - h - w * .3) / (w * 3.6 * k), 0, 1)) * .92, np.maximum(h + w * .3 - y, y - h - w * 4.0 * k)); st = np.where(roof < np.minimum(d, t), 1.0, np.where(t < d, 0.0, st)); d = np.minimum(d, np.minimum(t, roof))
    down = np.clip(-y, 0, 16); rock = np.maximum(np.hypot(x * .72, z) - 3.9 + .26 * down + 1.0 * chisel(P * np.array([1, .22, 1], F), 1.9, .9, 5, 1.5), np.maximum(y + .10, -14.0 - y)); st = np.where(rock < d, 0.0, st); d = np.minimum(d, rock); return d + chisel(P, .9, .07, 6), 0.0, .5 + .2 * noise(P, [.45, .2, .45], 9), st.astype(F)

def lend(which, *names):
    """What he has taken from the places you came through: the same shapes, but in this file, so that nobody has to load all of those for it."""
    import importlib
    return [t for t in importlib.import_module(which).everything() if t.name in names]

T = lambda *a, **k: Thing(*a, **k)
def everything():
    return [T("seat", seat, [-9.2, -1.2, -5.8], [9.2, 21.4, 6.9], .10, 34000), T("torn", torn, [-2.0, 4.0, -5.4], [7.2, 21.6, -1.0], .09, 11000), T("frame0", lambda P: frame(P, 0), [-1.7, -.9, -.8], [1.7, .4, .8], .035, 800), T("frame1", lambda P: frame(P, 1), [-1.7, -.9, -.8], [1.7, .4, .8], .035, 900),
        T("clasp0", clasp, [-.2, -3.0, -.9], [1.6, .6, 1.0], .04, 700), T("clasp1", lambda P: clasp(P * np.array([-1, 1, 1], F)), [-1.6, -3.0, -.9], [.2, .6, 1.0], .04, 700), T("sign", sign, [-4.0, -2.1, -.5], [4.0, .9, .5], .04, 1500), T("far_castle", far_castle, [-5.8, -14.4, -5.0], [5.8, 17.0, 5.0], .10, 8500),
        *lend("meadow", "far_tree", "far_tower"), *lend("relic", "far_gate"), *lend("works", "gear1"), *lend("dock", "far_ship", "far_light"), *lend("cradle", "rib2"), *lend("bells", "far_bell")]
if __name__ == "__main__": make(everything(), "sovereign", os.environ.get("KEEP", "/tmp/sovereign_keep"), sys.argv[1:])
