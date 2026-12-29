"""Runestone Court: what is left of the machine that once held the islands in place. Everything is stacked from big cut cubes; what turned was cast in copper.
A gear has broken loose and rolled through a wall, the wheel in the mill still turns, blocks have begun to rise, and the door behind which the builders went is not quite shut.
Metres: x to the right, y up, z towards you. Every piece stands on 0, 0, 0 with its front near z = 0. works.gd puts them together and knows where the runes go.
    python works.py              everything
    python works.py door gear    only what begins like that (the rest is taken from the last time)"""
import sys, os, pickle, time
from sculpt import *
from relic import rough, hashf, trunk

RUST, STONE = F(.5), F(0)

class Heap:
    """Cubes on top of each other. Each one sits a little askew and has its own number, so neighbours differ in tone."""
    def __init__(self, P, s=0): self.P, self.s, self.n = P, s, 0; self.d = np.full(len(P), 9.0, F); self.num = np.full(len(P), .5, F); self.kind = np.zeros(len(P), F)
    def add(self, d, num=None, kind=0.0):
        self.n += 1; num = float(hashf(self.n * 1.0, self.s + .5)) if num is None else num; m = d < self.d; self.d = np.minimum(self.d, d); self.num = np.where(m, F(num), self.num); self.kind = np.where(m, F(kind), self.kind); return self
    def cube(self, p, size, r=.09, wild=1.0, num=None, turn=0.0):
        k = self.s * 13.7 + self.n * 3.1; a, b, c = [float(hashf(k, i * 1.0)) - .5 for i in (1, 2, 3)]; p = np.array(p, F) + np.array([a * .05, 0, b * .16], F) * wild
        return self.add(box(self.P, p, np.array(size, F) - F(.03), rot(c * 1.6 * wild, a * 3.0 * wild + turn, b * 1.4 * wild), r), num)
    def out(self, big=.06, small=.014, cell=1.0): return rough(self.P + self.s * 5.1, self.d, big, small, 100 + self.s, cell), 0.0, self.num, self.kind

def panel(h, d, p, w, tall=None, deep=.07, R=None):
    """A smooth sunken field for a rune, with a raised frame round it. On the side that looks along z. h: distance before the weather, d: after."""
    tall = tall or w; q = local(h.P, p, R); f = np.maximum(np.abs(q[:, 0]) - w * .5, np.abs(q[:, 1]) - tall * .5); near = np.abs(q[:, 2]) < .35
    d = np.where(near & (f < .12), smax(h.d, d - .02, .02), d); return cut(d, np.maximum(f, np.abs(q[:, 2]) - deep), .03)

# --- cubes that stand about -------------------------------------------------------------------------------------------------------

def block(P, i):
    """0 a great cube, 1 a smaller one, 2 smaller still, 3 a tall stone, 4 a broken one, 5 a little one."""
    size = [(1.9, 1.9, 1.9), (1.46, 1.46, 1.46), (1.12, 1.12, 1.12), (1.5, 2.7, 1.1), (1.7, 1.7, 1.7), (.66, .66, .66)][i]; h = Heap(P, 40 + i); h.add(box(P, [0, size[1] * .5 - .06, 0], size, rot([0, 1.5, -1, 1.5, 0, 0][i], 0, [1.0, -1.5, 2, -2.0, 0, 0][i]), .10 if i < 5 else .06), .35 + .12 * i)
    d, a, n, k = h.out(.07 if i < 5 else .035, .014, .8 if i < 5 else .4); z = size[2] * .5
    if i in (0, 1, 2): d = panel(h, d, [0, size[1] * .5 - .06, z], size[0] * .66)
    if i == 3: d = panel(h, d, [0, 1.62, z], .92, 1.35)
    if i == 4: d = cut(d, ball(P, [.75, 1.55, .5], [1.0, .95, .9]) + chisel(P, .55, .45, 7), .04); d = cut(d, np.abs(plane(P, [-.1, .8, 0], [.8, .5, .1])) - .025, .03)
    for x, y, zz, s in [(-1, 1, 1, .26), (1, 1, -1, .30), (1, 0, 1, .20)]: d = cut(d, ball(P, [x * size[0] * .52, y * size[1] - .06, zz * z * 1.04], s * size[0] * .5) + chisel(P, .3, .10, 3 + i), .03)   # knocked corners
    return d, a, n, k

# --- walls ------------------------------------------------------------------------------------------------------------------------

def wall(P, i):
    """4.4 wide, 2.2 deep. 0 low, 1 as high as two men, 2 the ragged end of something higher, 3 with a round window for a gear."""
    h = Heap(P, 10 + i); W = 4.4; g = np.random.default_rng(30 + i)
    h.add(box(P, [0, [.60, 1.2, 1.7, 1.75][i] - .4, -1.25], [W - .3, [1.5, 2.8, 3.8, 3.9][i], 1.7], None, .05), .5)
    rows = [[1.5], [1.45, 1.30], [1.45, 1.35, 1.3], [1.45, 1.35, 1.25]][i]; y = 0.0
    for j, tall in enumerate(rows):
        cuts = [-W / 2] + sorted((g.uniform(-.25, .25) + np.array([-.75, .75] if (j + i) % 2 else [0.0])).tolist()) + [W / 2]
        for a, b in zip(cuts[:-1], cuts[1:]):
            if i == 2 and j == 2 and a > -.6: continue
            if i == 2 and j == 1 and a > .5: tall_ = tall * .55
            else: tall_ = tall
            h.cube([(a + b) / 2, y + tall_ / 2 - (.12 if j == 0 else 0), -1.05 + g.uniform(-.08, .10)], [b - a, tall_ + (.24 if j == 0 else 0), 2.1])
        y += tall
    if i in (1, 3):   # a course of flat stones on top, with one gone
        for k in range(3):
            if k == (2 if i == 1 else 0): continue
            h.cube([-1.45 + 1.45 * k, y + .17, -.95], [1.42, .38, 2.4], .08)
    if i == 3: r = np.hypot(P[:, 0], P[:, 1] - 2.05); h.add(np.maximum(np.abs(r - 1.22) - .22, np.abs(P[:, 2] - .02) - .20) - .02, .6, RUST)
    d, a, n, k = h.out(.07, .014, 1.1)
    if i == 3: d = cut(d, drum(P, [0, 2.05, .2], 1.06, 1.7, rot(90), .05), .04)
    if i == 0: d = panel(h, d, [-1.15, .66, .02], .92)
    if i == 1: d = panel(h, d, [.0, 2.05, .02], 1.0)
    return d, a, n, k

def pier(P, i):
    """Two of them stand where a way leaves. 0 whole, 1 broken off."""
    h = Heap(P, 20 + i); h.cube([0, .30, 0], [2.0, .90, 2.0], .11, .4); h.cube([0, 1.45, 0], [1.42, 1.50, 1.42], .09, .8); h.cube([0, 2.72, 0], [1.40, 1.12, 1.40], .09, .9)
    if i == 0: h.cube([0, 3.52, 0], [1.38, .60, 1.38], .08, .9); h.cube([0, 4.00, 0], [1.90, .46, 1.90], .10, .5); h.cube([0, 4.42, 0], [1.1, .44, 1.1], .08, .6)
    h.add(np.maximum(box(P, [0, .84, 0], [1.66, .20, 1.66], None, .04), -9.0), .5, RUST); d, a, n, k = h.out(.06, .014, .9)
    if i: d = smax(d, plane(P, [0, 2.75, 0], [.45, .9, .2]) + chisel(P, .5, .3, 4), .05)
    d = panel(h, d, [0, 1.62, .71], .86, 1.12); return d, a, n, k

def kerb(P, i):
    """The low stones along the edge. 2 has a copper cramp let into it."""
    L = [1.9, 1.5, 2.2][i]; h = Heap(P, 60 + i); h.add(box(P, [0, .02, 0], [L, .66, .74], rot([1.5, -2, 1][i], 0, [1, -1.5, 0][i]), .10), .3 + .2 * i)
    d, a, n, k = h.out(.06, .012, .7);
    if i == 2: c = np.minimum(box(P, [0, .36, 0], [.9, .10, .16], None, .03), np.minimum(box(P, [-.42, .34, 0], [.18, .16, .42], None, .03), box(P, [.42, .34, 0], [.18, .16, .42], None, .03))); k = np.where(c < d, RUST, k); d = np.minimum(d, c)
    return d, a, n, k

# --- copper -----------------------------------------------------------------------------------------------------------------------

def gear(P, r, teeth, thick, spokes=6, gone=(), tooth=None):
    """Lies in the plane you look at, its middle in 0, 0, 0. The teeth are as wide as the gaps, so gears with the same tooth fit into each other. gone: teeth and spokes that broke off."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; R = np.hypot(x, y); a = np.arctan2(y, x); t = tooth or 2 * np.pi * r / teeth; hi = t * .36
    f = (a / (2 * np.pi) * teeth) % 1; num = np.floor(a / (2 * np.pi) * teeth) % teeth; wide = np.abs(f - .5) * 2 * np.pi * R / teeth; tw = t * .25 - (R - r) * .28; flank = np.maximum(np.abs(f - .5) * 2 * np.pi * np.maximum(R, .1) / teeth - tw, R - r - hi)
    flank = np.where(np.isin(num, gone), np.maximum(flank, R - r + hi * .9 + .12 * np.sin(a * 60)), flank); body = smin(R - (r - hi * .95), flank, .05); inner = r * .70; rim = np.maximum(body, inner - R); half = thick * .5
    d = slab(rim, z, -half, half, .06); d = np.minimum(d, slab(np.abs(R - (r - hi * 1.3 + inner) * .5) - r * .035, z, -half - .07, half + .07, .03))   # a raised ring on the rim
    sp = np.full(len(P), 9.0, F)
    for i in range(spokes):
        b = 2 * np.pi * (i + .25) / spokes; u = x * np.cos(b) + y * np.sin(b); v = -x * np.sin(b) + y * np.cos(b); w = r * (.085 + .05 * np.abs(u / inner - .5)); s = np.maximum(np.abs(v) - w, np.maximum(-u, u - inner * 1.04)); s = np.maximum(s, u - inner * .52 + .1 * noise(P, 3 / r, 5)) if i in [g - 100 for g in gone if g >= 100] else s; sp = np.minimum(sp, s)
    d = smin(d, slab(sp, z, -half * .62, half * .62, .05), .06); d = np.minimum(d, slab(R - r * .24, z, -half - .05, half + .05, .06)); d = np.minimum(d, slab(R - r * .13, z, -half - .20, half + .20, .05))
    for i in range(6): b = np.pi * (i + .5) / 3; d = np.minimum(d, ball(P, [np.cos(b) * r * .185, np.sin(b) * r * .185, half + .05], r * .024))
    d = d + chisel(P, .5 * r / 2, .022 * r / 2, 3) + chisel(P, .16 * r / 2, .010, 7); return d, 0.0, .5 + .22 * noise(P, 1.4 / r, 8), STONE
PITCH = .942

# --- the great things ---------------------------------------------------------------------------------------------------------------

def engine(P):
    """The heart of it: two towers, a round bed between them for the biggest gear, and a crest shaped like half a gear, broken on the right."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; h = Heap(P, 1); g = np.random.default_rng(2)
    for k in range(6): h.cube([-3.95 + 1.58 * k, .62, -1.9], [1.55, 1.48 + g.uniform(-.06, .10), 3.7])                             # the foot
    for k in range(4): h.cube([-2.4 + 1.6 * k, .22, .32], [1.58, .62, 1.0], .08, .6)                                                 # a step in front
    for s in (-1, 1):
        yy = 1.30
        for j, tall in enumerate([1.55, 1.42, 1.38, 1.30][: 4 if s < 0 else 3]):
            w = 2.3 - .12 * j
            if j % 2: h.cube([s * 3.35 - .28 * w, yy + tall / 2, -1.7], [w * .46, tall, 2.8]); h.cube([s * 3.35 + .24 * w, yy + tall / 2, -1.7], [w * .54, tall, 2.8])
            else: h.cube([s * 3.35, yy + tall / 2, -1.7], [w, tall, 2.9])
            yy += tall
        if s < 0: h.cube([s * 3.35, yy + .2, -1.7], [2.7, .48, 3.3], .10)
    h.add(box(P, [0, 3.6, -2.2], [5.2, 5.2, 1.7], None, .06), .42)                                                                    # the wall behind the gear
    for k in range(5): h.cube([-2.0 + 1.02 * k, 6.05 - (.10 if k == 4 else 0), -1.75], [1.0, .98, 2.3 if k < 4 else 1.7])           # the beam
    c = np.array([-.35, 6.5], F); R = np.hypot(x - c[0], y - c[1]); a = np.degrees(np.arctan2(y - c[1], x - c[0])); f = (a / 22.5) % 1; tooth = np.where((f > .24) & (f < .76), .46, 0.0); crest = slab(np.maximum(np.maximum(R - 1.72 - tooth, .95 - R), c[1] - .1 - y), z, -2.2, -1.25, .07); crest = np.where((a < 34) & (a > -20), 9.0, crest); h.add(crest, .7)
    ring = slab(np.abs(np.hypot(x, y - 3.45) - 2.42) - .20, z, -1.5, -.95, .06); h.add(ring, .5, RUST)
    for i in range(8): b = np.pi * (i + .5) / 4; h.add(ball(P, [np.cos(b) * 2.42, 3.45 + np.sin(b) * 2.42, -.93], .12), .6, RUST)
    pipe = path(P, [[-4.7, 1.2, -.6], [-4.95, 2.6, -.7], [-4.95, 4.7, -.9], [-4.2, 5.5, -.6], [-3.1, 5.45, -.05]], [.24] * 5, 1, .1); h.add(pipe, .5, RUST)
    for p, R_ in [([-4.95, 2.6, -.7], None), ([-4.95, 4.3, -.85], None), ([-3.2, 5.45, -.08], rot(0, 0, 90))]: h.add(drum(P, p, .33, .26, R_, .05), .7, RUST)
    d, a_, n, k = h.out(.07, .014, 1.2)
    d = cut(d, np.maximum(np.hypot(x, y - 3.45) - 2.24, np.abs(z + .9) - .75), .05); d = cut(d, ball(P, [4.6, 5.9, -.8], [1.5, 1.3, 1.6]) + chisel(P, .7, .5, 5), .06)
    d = panel(h, d, [-3.35, 2.08, -.25], 1.15); d = panel(h, d, [3.35, 2.08, -.25], 1.15); d = panel(h, d, [-3.35, 4.98, -.34], .95); return d, a_, n, k

def door(P):
    """Four big steps, two leaves with a gap between them, and half a gear above. It was made for two."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; ax = np.abs(x); h = Heap(P, 2); g = np.random.default_rng(5)
    for k in range(4):   # steps, each of three long stones
        for i, (a, b) in enumerate([(-1, -.30), (-.30, .36), (.36, 1)]): w = 3.55 - .22 * k; off = .10 * w * (-1) ** k; h.cube([(a + b) / 2 * w + (off if i == 1 else off / 2), .21 + .42 * k - .2, .10 - .72 * k - .9], [(b - a) * w - abs(off) * .2, .84, 1.9], .08, .5)
    h.add(np.maximum(np.maximum(ax - 3.9, np.abs(z + 2.6) - 2.0), y - (.12 - .72 * np.clip(z + .9, -9, 9) * .58)), .3); h.add(box(P, [0, .3, -3.6], [9.4, 1.8, 2.2], None, .1), .45)   # what the steps lie on
    for s in (-1, 1):
        for k in range(2): h.cube([s * (4.25 + .1 * k), .62 + .55 * k, -2.5 - .5 * k], [1.5 - .2 * k, 1.44 + .5 * k, 3.0], .10)                 # cheeks beside the steps
        yy = 1.55
        for j, tall in enumerate([1.75, 1.55, 1.50]): h.cube([s * 2.72, yy + tall / 2, -4.1], [1.75 - .08 * j, tall, 2.1]); yy += tall
        h.cube([s * 2.72, yy + .22, -4.05], [2.15, .52, 2.5], .10)
    h.add(box(P, [0, 4.0, -4.75], [5.0, 5.4, 1.0], None, .05), .4)
    for k in range(4): h.cube([-2.35 + 1.57 * k, 7.35, -4.1], [1.55, 1.15, 2.2])                                                       # the beam
    R = np.hypot(x, y - 7.9); a = np.degrees(np.arctan2(y - 7.9, x)); f = (a / 20.0) % 1; tooth = np.where((f > .22) & (f < .78), .52, 0.0); h.add(slab(np.maximum(np.maximum(R - 2.35 - tooth, 1.62 - R), 7.8 - y), z, -4.75, -3.45, .08), .72); h.add(slab(np.maximum(R - 1.20, 7.8 - y), z, -4.6, -3.55, .08), .3); h.add(slab(np.maximum(np.abs(R - 1.40) - .10, 7.8 - y), z, -4.5, -3.30, .04), .5, RUST)
    d, a_, n, k = h.out(.07, .014, 1.2); way = np.maximum(np.maximum(ax - 1.86, y - 6.72), 1.70 - y); d = cut(d, np.maximum(way, -(z + 5.0)), .05)
    frame = np.maximum(np.maximum(ax - 2.06, y - 6.92), np.maximum(-(np.maximum(ax - 1.84, y - 6.70)), np.maximum(1.6 - y, np.abs(z + 3.02) - .10))) - .02; k = np.where(frame < d, RUST, k); d = np.minimum(d, frame)
    for s, turn in ((-1, 9), (1, -15)):   # the leaves, hung at the sides
        q = local(P, [s * 1.80, 1.62, -3.55], rot(0, turn if s < 0 else turn)); u = -s * q[:, 0]; leaf = np.maximum(np.maximum(-u, u - 1.72), np.maximum(np.maximum(-q[:, 1], q[:, 1] - 5.0), np.abs(q[:, 2]) - .20)) - .02; leaf = rough(P + 3, leaf, .03, .010, 9, .9); f = np.maximum(np.abs(u - .87) - .60, np.abs(q[:, 1] - 3.25) - .98); leaf = cut(leaf, np.maximum(f, np.abs(q[:, 2] - .22) - .07), .03); f = np.maximum(np.abs(u - .87) - .60, np.abs(q[:, 1] - 1.15) - .62); leaf = cut(leaf, np.maximum(f, np.abs(q[:, 2] - .22) - .07), .03); n = np.where(leaf < d, .62, n); k = np.where(leaf < d, STONE, k); d = np.minimum(d, leaf)
        band = np.maximum(np.maximum(-u, u - 1.74), np.maximum(np.minimum(np.abs(q[:, 1] - 2.02), np.abs(q[:, 1] - 4.55)) - .10, np.abs(q[:, 2]) - .27)) - .015; k = np.where(band < d, RUST, k); d = np.minimum(d, band)
    d = panel(h, d, [-2.72, 4.05, -3.05], .95); d = panel(h, d, [2.72, 4.05, -3.05], .95); return d, a_, n, k

def breach(P):
    """The wall a gear went through: high on both sides, and between them a gap with everything knocked out of it."""
    h = Heap(P, 3); g = np.random.default_rng(8)
    for s in (-1, 1):
        for j, (tall, widths) in enumerate([(1.5, [1.55, 1.7]), (1.42, [1.9, 1.35]), (1.35, [1.45, 1.4]), (1.25, [1.3])]):
            if s > 0 and j == 3: continue
            e = 5.35; y = [0, 1.5, 2.92, 4.27][j]
            for w in widths: e_ = e - w; h.cube([s * (e + e_) / 2, y + tall / 2 - (.1 if j == 0 else 0), -1.4], [w - .02, tall + (.2 if j == 0 else 0), 2.5], .10, 1.4 + (.6 if e_ < 2.8 else 0)); e = e_
        h.cube([s * 4.75, [4.35, 5.65][s < 0], -1.35], [1.9, .42, 2.9], .09)
    for p, z, t in [([-1.2, .15, .55], 1.15, 25), ([1.45, .10, .75], 1.0, -30), ([.2, .0, 1.2], .75, 50), ([-2.1, .1, 1.25], .7, 10), ([2.45, .1, 1.5], .62, 70), ([.6, -.1, -.6], 1.3, 15), ([-1.0, -.1, -1.2], 1.4, -20)]: h.add(box(P, p, [z, z * .85, z], rot(t * .5, t, t * .6), .09))
    d, a, n, k = h.out(.08, .016, 1.1); d = cut(d, np.maximum(ball(P, [0, 4.2, -1.2], [3.05, 4.1, 3.0]) + chisel(P, .8, .55, 9), -(y_(P) - .5)), .06)
    for s in (-1, 1): d = cut(d, np.maximum(np.abs(plane(P, [s * 3.6, 1.9, 0], [s * .55, .62, .1])) - .03 * np.clip(1.6 - np.abs(P[:, 0] - s * 3.8), 0, 1), np.abs(P[:, 0]) - 5.0), .02)
    d = panel(h, d, [-4.4, 2.2, -.14], .95); d = panel(h, d, [4.3, .75, -.14], .85); return d, a, n, k
def y_(P): return P[:, 1]

def mill(P):
    """Water comes along the top of two arches and falls over a wheel."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; h = Heap(P, 4)
    for p in (-4.3, -.75, 2.8):
        yy = -.2
        for tall, w in ((1.35, 1.65), (1.25, 1.42), (1.15, 1.40)): h.cube([p, yy + tall / 2, -1.6], [w, tall, 2.1], .10); yy += tall
        h.cube([p, 3.70, -1.6], [1.8, .36, 2.5], .08)
    for c in (-2.52, 1.02):   # two rings of wedges
        R = np.hypot(x - c, y - 3.75); a = np.degrees(np.arctan2(y - 3.75, x - c)); m = np.floor(a / 25.72); f = (a / 25.72) % 1; j = np.minimum(f, 1 - f) * np.radians(25.72) * R; nn = hashf(m, c); ring = np.maximum(np.maximum(1.12 - R, R - 1.98 - (nn - .5) * .16), np.maximum(3.72 - y, np.abs(z + 1.6) - .95 - (nn - .5) * .12)) + np.exp(-(j / .08) ** 2) * .14; h.d, h.num, h.kind = np.minimum(h.d, ring), np.where(ring < h.d, nn, h.num), np.where(ring < h.d, 0, h.kind)
    for k in range(6): h.cube([-4.45 + 1.55 * k, 6.02, -1.6], [1.53, .95 if k < 5 else .8, 2.3], .10)
    d, a_, n, k = h.out(.07, .014, 1.1); d = cut(d, np.maximum(np.abs(z + 1.6) - .62, 5.95 - y), .06); lip = np.maximum(np.maximum(np.abs(z + 1.6) - .80, -(np.maximum(np.abs(z + 1.6) - .64, 5.98 - y))), np.maximum(np.maximum(3.9 - x, x - 4.75), np.maximum(5.85 - y, y - 6.62))) - .02; k = np.where(lip < d, RUST, k); d = np.minimum(d, lip)
    d = panel(h, d, [-.75, 1.75, -.89], .85); d = panel(h, d, [-4.3, 1.75, -.89], .85); return d, a_, n, k

def stump(P):
    """The foot of a tower whose upper half has begun to rise."""
    h = Heap(P, 5);
    for p, s in [([-1.05, .62, -1.6], (2.0, 1.44, 2.2)), ([1.05, .58, -1.55], (1.95, 1.36, 2.1)), ([0, .55, .05], (1.7, 1.3, 1.3)), ([-1.75, .42, -.15], (1.2, 1.0, 1.2)), ([-.55, 2.0, -1.6], (1.75, 1.35, 1.9)), ([1.15, 1.75, -1.65], (1.4, 1.0, 1.7)), ([-.7, 3.2, -1.65], (1.45, 1.1, 1.5))]: h.cube(p, s, .10, 1.5)
    d, a, n, k = h.out(.08, .015, 1.0); d = cut(d, ball(P, [.9, 2.9, -1.0], [1.1, .8, 1.3]) + chisel(P, .6, .4, 11), .05); d = panel(h, d, [0, .62, .70], .95); d = panel(h, d, [-.6, 2.0, -.65], .95); return d, a, n, k

# --- below ------------------------------------------------------------------------------------------------------------------------

def cliff(P, i):
    """What you see under the edge: the same cubes, grown together, narrower and narrower. 4.6 wide."""
    h = Heap(P, 70 + i); g = np.random.default_rng(80 + i); x, y, z = P[:, 0], P[:, 1], P[:, 2]
    h.add(np.maximum(box(P, [0, -4.4, -2.2], [4.4, 8.2, 2.6], None, .1), z + 1.0 - y * .22), .5)
    for k in range(7):
        w = g.uniform(1.0, 1.75); top = [-.28, -.35, -.22, -1.5, -1.9, -3.2, -2.7][k] + g.uniform(-.1, .1); long = g.uniform(2.4, 5.0) * (1 if k < 3 else .9); xx = [-1.55, 0.05, 1.6, -.9, 1.0, .1, -1.8][k] + g.uniform(-.12, .12); h.cube([xx, top - long / 2, [-.62, -.5, -.66, .12, .02, -.5, -.6][k]], [w if k > 2 else 1.6, long, w], .11, 1.2)
    d = h.d + np.clip(-y - 2.0, 0, 9) * .10; d = rough(P * np.array([1, .6, 1], F) + i * 9, d, .15, .02, 70 + i, 1.3); return d, 0.0, h.num

def ledge(P, i):
    """Ground for what stands behind the edge: big cubes side by side, 5.2 wide and 5.8 deep, and what they stand on."""
    h = Heap(P, 30 + i); g = np.random.default_rng(140 + i)
    for r in range(3):
        cuts = [-2.6] + sorted((np.array([-.85, .9]) + g.uniform(-.3, .3, 2)).tolist()) + [2.6]
        for a, b in zip(cuts[:-1], cuts[1:]): top = [-.05, -.02, -.06][r] - (0 if r < 2 else g.uniform(0, .35)); long = [g.uniform(2.6, 5.2), g.uniform(4.5, 7.5), g.uniform(3.5, 6)][r]; h.cube([(a + b) / 2, top - long / 2, -.55 - 1.95 * r], [b - a, long, 1.92], .11, .55)
    d = h.d + np.clip(-P[:, 1] - 1.6, 0, 9) * .11; return rough(P + i * 11, d, .10, .018, 145 + i, 1.2), 0.0, h.num

STONES = [[1.85, 1.65, .2], [2.05, 1.75, .9], [1.70, 1.80, 1.6], [2.30, 1.90, .5], [2.00, 2.05, 2.1], [4.3, 3.7, .3], [3.8, 4.1, 1.2], [4.7, 3.6, 2.0]]   # the same as in level.gd
def isle(P, i):
    """A stepping stone: a slab the walkable outline fits on, and torn cubes under it."""
    a, b, t = STONES[i]; pts = [(np.cos(2 * np.pi * (k + .5) / 8 + t * .3) * a, np.sin(2 * np.pi * (k + .5) / 8 + t * .3) * b) for k in range(8)]; big = i > 4; o = outline(P[:, [0, 2]], pts); y = P[:, 1]; h = Heap(P, 90 + i); g = np.random.default_rng(90 + i); r = min(a, b)
    h.add(slab(o - .16, y, -.62, -.02, .09), .62)
    for k in range(9 if big else 6): an = k * 2.4 + i; q = r * (.62 if k % 2 else .30) * (.55 + .5 * g.random()); w = r * g.uniform(.42, .70); long = r * g.uniform(.7, 1.5) * (1.3 if k % 2 == 0 else .8); h.cube([np.cos(an) * q * a / r, -.45 - long / 2, np.sin(an) * q * b / r], [w, long, w], .09, 2.0)
    d = h.d + np.clip(-y - .8, 0, 9) * .06; d2 = rough(P + i * 7, d, .13, .02, 95 + i, .9); up = np.clip((-y - .05) * 8, 0, 1); d = d2 * up + smax(d, y + .02, .03) * (1 - up); return d, 0.0, h.num

# --- far away -----------------------------------------------------------------------------------------------------------------------

def far(P, i):
    """0 a cliff with a tower of cubes, 1 a gate, 2 half a gear as big as a house, 3 a tower that comes apart. All about 12 high, standing in the haze."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; h = Heap(P, 50 + i); g = np.random.default_rng(60 + i)
    for k in range(9): w = g.uniform(2.2, 3.8); a = k * .7 + i; q = 0 if k == 0 else g.uniform(1.6, 3.4); top = 0.0 if k == 0 else g.uniform(-3.8, -.5); h.cube([np.cos(a) * q, top - 13, np.sin(a) * q], [w, 26, w], .15, 1.0)
    if i == 0:
        for p, s in [([0, 1.4, 0], 2.9), ([.2, 3.9, 0], 2.3), ([-.1, 6.0, .1], 1.9), ([2.1, .8, .6], 1.7), ([-2.2, .9, .3], 1.9), ([-2.0, 2.4, .2], 1.2)]: h.cube(p, [s, s, s], .14, 1.6)
    elif i == 1:
        for s in (-1, 1):
            for j in range(3): h.cube([s * 2.2, .9 + 1.75 * j, 0], [1.8, 1.75, 1.8], .14, 1.2)
        for k in range(4): h.cube([-2.6 + 1.75 * k, 6.1, 0], [1.72, 1.6, 1.9], .14, 1.2) if k < 3 else None
    elif i == 2:
        c = .6; R = np.hypot(x, y - c); a = np.degrees(np.arctan2(y - c, x)); f = (a / 18.0) % 1; tooth = np.where((f > .24) & (f < .76), .75, 0.0); h.add(slab(np.maximum(R - 4.5 - tooth, 3.2 - R), z, -.8, .8, .1), .6); u = [np.abs(-x * np.sin(b) + (y - c) * np.cos(b)) - .38 for b in np.radians([25, 85, 145])]; h.add(slab(np.maximum(np.minimum.reduce(u), R - 3.4), z, -.45, .45, .1), .4); h.add(slab(R - 1.2, z, -1, 1, .1), .8)
    else:
        for p, s in [([0, 1.2, 0], 2.6), ([.5, 4.1, .1], 2.0), ([-.6, 6.5, 0], 1.6), ([.8, 8.4, .2], 1.2), ([2.4, 5.2, 0], .9), ([-2.2, 3.4, .3], 1.0), ([-.4, 10.2, 0], .8)]: h.add(box(P, p, [s, s, s], rot(g.uniform(-14, 14), g.uniform(-30, 30), g.uniform(-14, 14)), .12))
    return rough(P, h.d, .22, .05, 55 + i, 1.5), 0.0, h.num

T = lambda *a, **k: Thing(*a, **k)
def everything():
    out = []
    for i, (w, t) in enumerate([(1.9, 1500), (1.46, 1200), (1.12, 1000), (2.7, 1600), (1.7, 1800), (.66, 300)]): k = max(w, 1.5) * .5 + .25 if i == 3 else w * .5 + .25; out.append(T(f"block{i}", lambda P, i=i: block(P, i), [-k, -.3, -k], [k, w + .25, k], [.035, .03, .026, .035, .035, .025][i], t))
    for i, (top, t) in enumerate([(1.9, 2200), (3.5, 3600), (4.5, 3800), (4.7, 4600)]): out.append(T(f"wall{i}", lambda P, i=i: wall(P, i), [-2.6, -.5, -2.6], [2.6, top, .7], .045, t))
    for i, (top, t) in enumerate([(4.9, 3400), (3.6, 2400)]): out.append(T(f"pier{i}", lambda P, i=i: pier(P, i), [-1.3, -.4, -1.3], [1.3, top, 1.3], .04, t))
    for i in range(3): out.append(T(f"kerb{i}", lambda P, i=i: kerb(P, i), [-1.4, -.5, -.6], [1.4, .7, .6], .032, [420, 380, 700][i]))
    for i, (z, t, th, gone) in enumerate([(14, 5200, .62, (3, 101)), (9, 3000, .50, ()), (6, 1800, .42, ())]): r = PITCH * z / 2 / np.pi; out.append(T(f"gear{i}", lambda P, r=r, z=z, th=th, gone=gone, i=i: gear(P, r, z, th, [6, 5, 4][i], gone), [-r - .6, -r - .6, -.8], [r + .6, r + .6, .8], [.036, .03, .024][i], t))
    out.append(T("gear3", lambda P: gear(P, 4.4, 18, 1.05, 6, (4, 5, 102)), [-5.4, -5.4, -1.1], [5.4, 5.4, 1.1], .06, 9000))
    out += [T("engine", engine, [-5.8, -.5, -4.2], [5.2, 9.2, 1.3], .055, 22000), T("door", door, [-5.6, -.5, -5.8], [5.6, 11.2, .7], .055, 26000), T("breach", breach, [-6.3, -.6, -3.3], [6.3, 6.4, 2.4], .055, 17000), T("mill", mill, [-5.6, -.5, -3.2], [5.2, 7.1, -.1], .055, 18000), T("stump", stump, [-2.8, -.5, -3.1], [2.6, 4.3, 1.1], .045, 5000)]
    for i in range(2): out.append(T(f"ledge{i}", lambda P, i=i: ledge(P, i), [-3.0, -7.9, -6.0], [3.0, .3, .8], .075, 2600))
    for i in range(2): out.append(T(f"trunk{i}", lambda P, i=i: trunk(P, 5 + i * 8), [-2.0, -.8, -2.0], [3.8, 5.3, 2.0], .05, 2600))
    for i in range(3): out.append(T(f"cliff{i}", lambda P, i=i: cliff(P, i), [-3.0, -9.4, -3.9], [3.0, .3, 1.6], .085, 1900))
    for i, q in enumerate(STONES): r = max(q[0], q[1]) + .7; out.append(T(f"isle{i}", lambda P, i=i: isle(P, i), [-r, -r * 1.5 - 1.2, -r], [r, .25, r], .05 if i < 5 else .08, 1900 if i < 5 else 3200))
    for i in range(4): out.append(T(f"far{i}", lambda P, i=i: far(P, i), [-6.2, -14, -6.2], [6.2, [9, 9, 7.4, 12][i], 6.2], .16, 4200))
    return out

if __name__ == "__main__":
    from multiprocessing import Pool
    here = os.path.dirname(os.path.abspath(__file__)); keep = os.environ.get("KEEP", "/tmp/works_keep"); os.makedirs(keep, exist_ok=True); only = sys.argv[1:]; out = []; t0 = time.time()
    for t in everything():
        p = f"{keep}/{t.name}.pkl"; mine = not only or any(t.name.startswith(o) for o in only)
        if mine: t.mesh(); pickle.dump((t.v, t.t, t.n, t.c, t.uv), open(p, "wb"))
        elif os.path.exists(p): t.v, t.t, t.n, t.c, t.uv = pickle.load(open(p, "rb"))
        else: continue
        out.append(t)
    glb(out, here + "/../works.glb"); print(sum(len(t.t) for t in out), "faces,", round(time.time() - t0), "s,", os.path.getsize(here + "/../works.glb") // 1024, "KB")
