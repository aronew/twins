"""The test island: a guardian with long ears, cut in two by one stroke of a sword. The same straight cut goes through the gate, the stairs and the floor.
Metres, seen from the camera: x to the right, y up, z towards you. The middle of the floor is 0, 0, 0.
    python relic.py            everything
    python relic.py bust gate  only these (the rest is taken from the last time)"""
from scipy.interpolate import CubicSpline
import sys, os, pickle, time
from sculpt import *

CUT = np.array([.36, .90, .25], F); CUT_N = CUT / np.linalg.norm(CUT); FOOT = np.array([-8.2, 2.4, -12.0], F); THROUGH = FOOT + np.array([0, 5.0, .4], F)   # the stroke: a plane
SLIDE = np.cross(np.cross(CUT_N, [0, 1, 0]), CUT_N).astype(F); SLIDE = -SLIDE / np.linalg.norm(SLIDE)                                                       # downhill along it
stroke = lambda P: plane(P, THROUGH, CUT_N)

def rough(P, d, big=.07, small=.03, s=0, cell=.8):
    """Weather: wide flat planes knocked into it, a few small ones, and a little unevenness."""
    return d + chisel(P, cell, big, s) + chisel(P, cell * .38, small, s + 9) + noise(P, 1.1, s + 4) * F(big * .35)

def hashf(*a):
    n = np.zeros(np.broadcast(*a).shape, np.float64)
    for i, x in enumerate(a): n = n + np.asarray(x, np.float64) * [12.9898, 78.233, 37.719, 9.131][i]
    return np.modf(np.abs(np.sin(n) * 43758.5453))[0].astype(F)

def courses(u, v, tall=.62, wide=1.15, s=0):
    """Rows of cut blocks on a wall. Gives how far the next joint is, and a number per block."""
    row = np.floor(v / tall); fv = v / tall - row; w = wide * (.75 + .6 * hashf(row, s)); x = u / w + hashf(row, s + 3.0) * 5; col = np.floor(x); fx = x - col
    j = np.minimum(np.minimum(fx, 1 - fx) * w, np.minimum(fv, 1 - fv) * tall); return j.astype(F), hashf(row, col, s + .5)

def masonry(P, d, u, v, tall=1.4, wide=2.8, s=0, gap=.13, deep=.17, wild=.24):
    """Few big blocks: wide soft joints, some stand out, and each one is set a little askew."""
    row = np.floor(v / tall); fv = v / tall - row; w = wide * (.75 + .6 * hashf(row, s)); x = u / w + hashf(row, s + 3.0) * 5; col = np.floor(x); fx = x - col; n = hashf(row, col, s + .5); lean = (fx - .5) * (hashf(row, col, s + 7.5) - .5) * F(.26) + (fv - .5) * (hashf(col, row, s + 9.5) - .5) * F(.20)
    j, _ = courses(u, v, tall, wide, s); return (d + np.exp(-(j / gap) ** 2) * F(deep) + (n - .5) * F(wild) + lean * np.clip(j / .3, 0, 1)).astype(F), n

# --- the guardian -----------------------------------------------------------------------------------------------------------------

def guardian(P):
    """The whole figure, standing on 0, 0, 0 and looking at you. About 9.5 high with the ears. Returns distance and stuff (.5: metal)."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; ax = np.abs(x); M = P.copy(); M[:, 0] = ax   # both sides are the same
    # a long heavy coat, wider at the hem, with deep folds that open towards the ground
    t = np.clip(y / 4.0, 0, 1); hem = 1.62 - .72 * t ** .8; deep_ = 1.12 - .40 * t; a = np.arctan2(z / deep_, x / hem); r = np.sqrt((x / hem) ** 2 + (z / deep_) ** 2)
    fold = (np.abs(np.sin(a * 4.5 + .6 * np.sin(y * .8) + .35)) ** .7 - .5) * .27 * (1 - t) ** .5; coat = (r - 1 - fold) * np.minimum(hem, deep_) * .82; coat = smax(coat, np.maximum(-y, y - 4.0), .12)
    d = coat
    for s in (-1, 1): d = smin(d, box(P, [s * .62, .28, 1.12], [.74, .62, 1.0], rot(0, s * 9), .2), .06)                     # boots
    d = smin(d, smax(box(P, [0, 2.2, .80], [.95, 4.0, .34], rot(-5), .07), -box(P, [0, 2.2, .98], [.68, 3.6, .16], rot(-5), .03), .03), .05)   # a panel down the front, with a sunken field
    d = smin(d, drum(P, [0, 3.98, .02], 1.02, .42, None, .10) * .9, .05); d = smin(d, box(P, [0, 3.98, .92], [.62, .60, .30], None, .08), .03)  # belt and clasp
    chest = smin(ball(P, [0, 5.15, 0], [1.28, 1.25, .88]), box(P, [0, 5.35, .22], [1.75, 1.35, 1.15], rot(-8), .34), .25); d = smin(d, chest, .14)
    d = d + .07 * np.exp(-((ax - .05 - (6.1 - y) * .42) / .045) ** 2) * (z > .2) * np.clip((y - 4.3) * 4, 0, 1) * np.clip((6.2 - y) * 6, 0, 1)   # two carved lines meeting on the chest
    wave = -.92 - .30 * np.sin(x * 1.5 + y * .55) - .12 * np.sin(x * 3.6 - y * .9); cape = outline(P[:, :2] - np.stack([.28 * noise(P, .6, 5), .22 * noise(P, .9, 6)], 1), [(-1.35, 5.75), (1.35, 5.75), (1.95, 4.1), (3.0, 2.5), (3.7, 1.7), (2.9, 1.55), (2.6, .75), (1.7, 1.15), (.9, .35), (-.1, .75), (-1.1, .30), (-1.75, 2.6)]); d = np.minimum(d, smax(cape, (np.abs(z - wave) - .11) * .7, .05))   # a cape, blown to one side
    d = smin(d, drum(P, [0, 6.12, .02], .86, .50, rot(-6), .16, .15), .10)                                                      # collar
    pad = smax(ball(M, [1.52, 5.72, 0], [.86, .74, .86]), -(M[:, 1] - 5.18), .10); pad2 = smax(ball(M, [1.62, 5.38, .02], [.92, .62, .84]), -(M[:, 1] - 4.92), .08); d = smin(np.minimum(d, pad), pad2, .03)   # two plates on each shoulder
    d = smin(d, path(M, [[1.50, 5.2, .05], [1.68, 4.28, .50], [.34, 4.18, 1.32]], [.44, .40, .34]), .08); d = smin(d, stick(M, [1.50, 4.30, .62], [.72, 4.22, 1.12], .47, .43), .04)   # arms, with heavy cuffs
    # hands folded over the hilt
    d = smin(d, ball(M, [.24, 4.22, 1.38], [.36, .28, .32]), .05)
    for k in range(4): d = smin(d, stick(M, [.10 + .13 * k, 4.32 - .02 * k, 1.62], [.13 + .13 * k, 4.06, 1.64], .085), .025)
    # the head: a hood drawn far forward, a mask that runs down to a point, two slanted eyes, and two long ears swept back
    X = np.stack([ax, y], 1); shield = outline(X, [(-.2, 7.62), (.0, 7.62), (.33, 7.50), (.53, 7.16), (.47, 6.76), (.24, 6.34), (0, 6.12), (-.2, 6.12)]); front = .74 - .62 * (ax / .55) ** 2 - .20 * np.maximum(0, y - 7.05) + .22 * np.exp(-((y - 6.52) / .24) ** 2 - (ax / .20) ** 2) + .09 * np.exp(-(ax / .07) ** 2)
    hood = smin(ball(P, [0, 7.06, -.10], [.84, .92, .88]), ball(P, [0, 6.55, .0], [.76, .52, .78]), .2); peak = smax(smax(shield - .19, -(shield - .035), .03), np.maximum(z - .74 + .30 * ax + .25 * np.maximum(0, 6.8 - y), -z - .1), .05); hood = cut(hood, smax(shield - .06, -(z - .16), .05), .05); hood = smin(hood, peak, .07)
    face = smax(shield, np.maximum(z - front, -.35 - z) * .8, .07); eye = np.hypot(*(X - np.array([.14, 6.90], F) - np.clip(((X - np.array([.14, 6.90], F)) @ np.array([.31, .13], F)) / .113, 0, 1)[:, None] * np.array([.31, .13], F)).T) - .035 - .05 * np.clip((ax - .14) / .31, 0, 1); face = cut(face, np.maximum(eye, front - .30 - z), .03); mouth = np.maximum(np.maximum(np.abs(y - 6.36 + ax * .5) - .022, ax - .19), front - .12 - z); face = cut(face, mouth, .02)
    d = smin(np.minimum(d, hood), face, .03)
    pts = np.array([[.32, 7.66, -.12], [.48, 8.35, -.16], [.62, 9.05, -.34], [.69, 9.75, -.68], [.66, 10.45, -1.20]]); k = np.linspace(0, 4, 17); fine = lambda v: CubicSpline(np.arange(5), np.array(v), axis=0)(k); pts = fine(pts); ear = path(M, pts, np.maximum(fine([.15, .26, .30, .22, .02]), .01), .42, .06); inner = path(M, pts + [0, .0, .13], np.maximum(fine([.02, .13, .17, .11, .01]), .005), .5, .16); d = smin(d, cut(ear, inner, .05), .08)
    # the sword, point down between the feet
    blade = np.maximum(np.maximum(ax - .30 + np.maximum(0, .55 - y) * .55, np.abs(z - 1.66) * 2.4 + ax * .62 - .30) * .72, np.maximum(-y, y - 3.55)); blade = cut(blade, np.maximum(ax - .045, np.maximum(.9 - y, y - 3.2)), .03)
    guard = np.minimum(box(P, [0, 3.62, 1.66], [1.75, .24, .34], None, .07), box(M, [.86, 3.70, 1.66], [.26, .46, .40], rot(0, 0, -12), .07)); grip = drum(P, [0, 4.0, 1.64], .15, .7); knob = ball(P, [0, 4.55, 1.62], [.26, .24, .26])
    steel = np.minimum(np.minimum(blade, guard), np.minimum(grip, knob)); stuff = np.where(steel < d, F(.5), F(0)); return np.minimum(d, steel).astype(F), stuff

def low_part(P):
    q = P - FOOT; d, stuff = guardian(q); d = rough(P, d, .045, .018, 3, .55); d = cut(d, np.abs(noise(P, [.9, .5, .9], 31)) - .012 + np.maximum(0, .1 - noise(P, .7, 32)) * .5, .03)   # a few long cracks
    s = stroke(P); flat = s < -.035; d = smax(d, s, .02); return d, np.clip(1 - np.abs(s) / .05, 0, 1), .5 + .1 * noise(P, .4, 8), stuff

def bust(P):
    """What was above the cut. Its own middle is where the neck was."""
    q = P + np.array([0, 5.6, .1], F); d, stuff = guardian(q); d = rough(q + FOOT, d, .045, .018, 3, .55); s = stroke(q + FOOT)
    off = plane(q, [-.60, 9.35, -.5], [-.35, .9, .1]); d = smax(d, off, .03)   # the tip of one ear is gone
    d = cut(d, np.abs(noise(q, [.8, .6, .8], 77)) - .014 + np.maximum(0, .05 - noise(q, .7, 12)) * .5, .03); d = smax(d, -s, .02); return d, np.clip(1 - np.abs(s) / .05, 0, 1), .5 + .1 * noise(q, .4, 8), stuff

def ear_piece(P):
    q = P + np.array([-.66, 9.85, -.75], F) ; d, _ = guardian(q); off = plane(q, [-.60, 9.35, -.5], [-.35, .9, .1]); return rough(q, smax(smax(d, -off, .03), q[:, 0] + .1, .05), .03, .015, 5, .4)

# --- what was built ---------------------------------------------------------------------------------------------------------------

def plinth(P):
    c = FOOT * np.array([1, 0, 1], F); q = P - c; u = np.where(np.abs(q[:, 0]) / 2.6 > np.abs(q[:, 2]) / 2.1, q[:, 2], q[:, 0]); d = box(q, [0, 1.62, 0], [4.9, .62, 4.0], None, .07); d2 = box(q, [0, 2.06, 0], [4.3, .62, 3.5], None, .07)
    a, n = masonry(P, d, u, q[:, 1] - 1.32, .62, 2.6, 2, .09, .12, .12); b, m = masonry(P, d2, u + .5, q[:, 1] - 1.95, .9, 2.9, 7, .09, .12, .08); d = np.minimum(a, b); d = rough(P, d, .06, .012, 6, 1.0); return d, 0.0, np.where(a < b, n, m)

def terrace(P, x0, x1, back, top, s):
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; front = -9.75 + .22 * noise(P * [1, 0, 0], .35, s); d = np.maximum(np.maximum(x0 - x, x - x1), np.maximum(z - front, back - z)); d = np.maximum(d, np.maximum(y - top, -2.0 - y))
    side = np.maximum(x0 - x, x - x1) > (z - front); u = np.where(side, z, x); tall = 1.75 if top < 2 else 1.42; d1, n = masonry(P, d, u, y - top + .30 + tall * 4, tall, 3.3, s); lid = np.abs(y - top) < .12; j2, n2 = courses(x, z, 2.2, 3.0, s + 5); d2 = d + np.exp(-(j2 / .09) ** 2) * .10 + (n2 - .5) * .10
    d = np.where(lid, d2, d1); n = np.where(lid, n2, n); return d, n, x, y, z

def left_wall(P):
    d, n, x, y, z = terrace(P, -16.8, 1.9, -15.6, 1.50, 11.0)
    crown = box(P, [0, 1.5, -9.9], [40, .46, 1.0], None, .09); j, m = courses(x, y, 9, 2.7, 21.0); crown = np.maximum(crown + np.exp(-(j / .09) ** 2) * .14 + (m - .5) * .14, np.maximum(-16.8 - x, x - 1.9)); gone = hashf(np.floor(x / 1.5 + hashf(0.0 * x, 24.0) * 5), 4.0) ; d = np.minimum(d, np.where(m > .22, crown, 9.0)); n = np.where(crown < d + .01, m, n)
    bite = ball(P, [-15.6, 2.0, -9.6], [2.6, 1.7, 1.8]) + chisel(P, .9, .5, 3); d = cut(d, bite, .08); s = stroke(P); gap = np.abs(s) - .045; d = cut(rough(P, d, .08, .012, 13, 1.2), gap, .012); return d, np.clip(1 - np.abs(gap) / .05, 0, 1) * .8, n

def right_wall(P):
    d, n, x, y, z = terrace(P, 7.9, 17.5, -15.8, 2.75, 17.0); bite = ball(P, [17.2, 3.2, -10.0], [2.4, 2.2, 2.2]) + chisel(P, 1.0, .6, 8); d = cut(d, bite, .08)
    lip = box(P, [12.6, 2.10, -9.45], [2.5, .40, 1.5], None, .08); trough = box(P, [12.6, 2.55, -10.0], [1.7, .8, 3.4], None, .10); frame = box(P, [12.6, 2.62, -9.75], [3.0, 1.35, .7], None, .10); d = np.minimum(np.minimum(d, frame), lip); d = cut(d, trough, .05); return rough(P, d, .08, .012, 19, 1.2), 0.0, n

def stairs(P):
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; run, rise = .98, .5425; q = -(z + 9.9); k = np.clip(np.floor(q / run), 0, 7); d = None   # eight big steps
    for o in (0, 1, -1):   # this step, the one above and the one below
        kk = np.clip(k + o, 0, 7); top = (kk + 1) * rise; wob = hashf(kk, 3.0) - .5; f = -9.9 - kk * run + .14 * wob; b = np.maximum(np.maximum(np.abs(x - 4.85) - 2.55 - .10 * wob, z - f), np.maximum(y - top, -19.0 - z)); j, n = courses(x, kk * 0 + .5, 1.0, 1.5, 7.0); long = 2.7; j = np.abs(((x + kk * 1.37) / long) % 1 - .5) * long; j = long / 2 - j; n_ = hashf(np.floor((x + kk * 1.37) / long), kk)
        b = b + np.exp(-(j / .08) ** 2) * .15 + (n_ - .5) * .15; num = n_ if d is None else np.where(b < d, n_, num); d = b if d is None else np.minimum(d, b)
    d = np.maximum(d, -1.0 - y); bite = ball(P, [7.2, 2.2, -13.2], [1.3, 1.0, 1.4]) + chisel(P, .6, .35, 4); d = cut(d, bite, .05); bite = ball(P, [2.6, 3.4, -15.6], [1.2, .9, 1.3]) + chisel(P, .6, .35, 6); d = cut(d, bite, .05)
    d = rough(P, d, .06, .012, 23, 1.0); s = stroke(P); gap = np.abs(s) - .05; d = cut(d, gap, .012); return d, np.clip(1 - np.abs(gap) / .05, 0, 1) * .8, num

GATE = np.array([4.85, 0, -10.35], F)
def gate(P, part=0):
    q = P - GATE; x, y, z = q[:, 0], q[:, 1], q[:, 2]; ax = np.abs(x); spring = 3.55; ri, ro = 2.30, 3.55; d = np.full(len(P), 9.0, F); num = np.zeros(len(P), F)
    # two heavy piers, a little wider at the foot
    for s in (-1, 1):
        w = 1.42 + .10 * np.clip(1.2 - y, 0, 1); b = np.maximum(np.maximum(np.abs(x - s * 2.93) - w * .5, np.abs(z) - w * .56), np.maximum(y - spring, -1.0 - y)); u = np.where(np.abs(x - s * 2.93) > np.abs(z), z, x); b, n = masonry(q, b, u + 9 * s, y - .5 + 3 * 1.52, 1.52, 3.4, 31 + s, .12, .17, .22); num = np.where(b < d, n, num); d = np.minimum(d, b)
        base = box(q, [s * 2.93, .20, 0], [2.20, .84, 2.20], None, .12); num = np.where(base < d, .3, num); d = np.minimum(d, base); cap = box(q, [s * 2.93, spring + .05, 0], [2.10, .56, 2.05], None, .11); num = np.where(cap < d, .7, num); d = np.minimum(d, cap)
    # the ring: nine heavy wedges, every other one standing out like a tooth
    r = np.hypot(x, y - spring); a = np.degrees(np.arctan2(y - spring, x)); k = np.floor(a / 20.0); n = hashf(k, 5.0); tooth = (k % 2 == 0); outer = ro + .08 + np.where(tooth, .52, 0) + (n - .5) * .18; thick = .70 + np.where(tooth, .20, 0) + (n - .5) * .10
    f = (a / 20.0) % 1; j = np.minimum(f, 1 - f) * np.radians(20.0) * r; ring = np.maximum(np.maximum(ri + (n - .5) * .10 - r, r - outer), np.abs(z) - thick); ring = np.maximum(ring, spring - .1 - y) + np.exp(-(j / .11) ** 2) * .24
    broken = np.isin(k, [2]); ring = np.where(broken | (y < spring - .1), np.maximum(ring, .25), ring)   # one of them has come loose
    num = np.where(ring < d, n, num); d = np.minimum(d, ring); d = rough(P, d, .08, .012, 29, 1.2)
    if part == 0:   # the left pier is cut through, and everything over the cut has slipped a little
        s = stroke(P); d = cut(d, np.maximum(np.abs(s) - .06, x + 1.4), .012); return d, np.where(x < -1.4, np.clip(1 - np.abs(np.abs(s) - .06) / .05, 0, 1), 0), num
    return d, 0.0, num

def wedge(P, s):
    d = box(P, [0, 0, 0], [1.5, 1.12, 1.6], None, .10); d = smax(d, np.abs(P[:, 1]) - (.52 + P[:, 0] * .14), .08); return rough(P + s * 7, d, .10, .012, 40 + s, 1.0), 0.0, .4 + .2 * s

def column(P, h, s):
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; k = np.floor(y / 1.75 + .28); f = (y / 1.75 + .28) % 1; n = hashf(k, s); a = np.arctan2(z, x) + (n - .5) * .5; r = np.hypot(x, z) * np.cos((a + np.pi / 8) % (np.pi / 4) - np.pi / 8); d = np.maximum(r - .60 + (n - .5) * .12 + y * .012,   # eight flat sides, each drum turned a little
         np.maximum(-y - .5, y - h - .28 * (x * .8 + z * .4))) ; d = d + np.exp(-(np.minimum(f, 1 - f) * 1.75 / .10) ** 2) * .15
    b = box(P, [0, .10, 0], [1.75, .56, 1.75], None, .08); b2 = drum(P, [0, .46, 0], .80, .24, None, .08); n = np.where(np.minimum(b, b2) < d, .4, n); d = np.minimum(np.minimum(d, b), b2); return rough(P + s * 3.1, d, .06, .012, 50 + int(s), .9), 0.0, n

def fallen_drums(P):
    d = np.full(len(P), 9.0, F); n = np.zeros(len(P), F)
    for i, (p, R, h) in enumerate([([-.55, .52, .1], rot(88, 18), 1.25), ([.95, .50, -.35], rot(84, -38), 1.05), ([.30, 1.22, -.1], rot(72, 60), .8), ([1.15, .30, .95], rot(20, 0, 25), .55)]):
        q = local(P, p, R); r = np.hypot(q[:, 0], q[:, 2]); a = np.arctan2(q[:, 2], q[:, 0]); b = smax(r * np.cos((a + np.pi / 8) % (np.pi / 4) - np.pi / 8) - .54, np.abs(q[:, 1]) - h * .5, .10); n = np.where(b < d, .2 + .2 * i, n); d = np.minimum(d, b)
    return rough(P, d, .06, .012, 61, .9), 0.0, n

def rock(P, s, k=(1.0, .7, .85)): d = ball(P, [0, 0, 0], k); return rough(P + s * 11.3, d, .46 * min(k), .02, 70 + s, .95 * max(k)), 0.0, .3 + .1 * s
def cut_stone(P, s, size): return rough(P + s * 5.7, box(P, [0, 0, 0], size, None, .11), .10, .010, 80 + s, .9), 0.0, hashf(s, 3.3)

# --- the island itself, and what floats far away ----------------------------------------------------------------------------------

FLOOR = [(-14.6, -9.2), (-15.6, -5.0), (-14.9, .5), (-15.4, 4.6), (-12.9, 8.2), (-8.6, 10.5), (-3.8, 10.1), (.6, 11.4), (5.4, 10.5), (9.6, 9.1), (12.6, 6.8), (13.5, 3.0), (12.9, -.4), (11.3, -3.6), (10.8, -7.0), (9.6, -9.2)]   # where you can walk: the same in isle.gd
LAND = [(-17.2, -9.0), (-16.6, -5.0), (-15.4, .5), (-15.9, 4.8), (-13.3, 8.6), (-8.8, 10.95), (-3.8, 10.55), (.6, 11.9), (5.6, 10.95), (9.9, 9.5), (13.2, 8.3), (17.4, 7.7), (18.9, 4.4), (19.0, -1.0), (19.6, -7.0), (19.2, -13.0), (14.0, -17.0), (9.0, -20.5), (1.0, -20.8), (-5.0, -17.2), (-12.0, -17.0), (-17.4, -14.0)]
def island(P):
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; o = outline(P[:, [0, 2]], LAND); down = np.clip(-y / 15.0, 0, 1); grow = 9.8 * down ** 1.35 - .55 * np.exp(-((y + 1.4) / 1.1) ** 2)   # narrower and narrower, with a lip under the turf
    d = smax((o + grow) * .80, np.maximum(y + .05 + .10 * noise(P, .5, 21) * (outline(P[:, [0, 2]], FLOOR) > .3), -17 - y), .28); shelf = np.abs(((y + .9 * noise(P, [.08, 0, .08], 4)) / 5.2) % 1 - .5) * 5.2; d = d + .42 * np.exp(-((2.6 - shelf) / .40) ** 2)   # layers in the rock
    col = chisel(P * np.array([1, .28, 1], F), 3.4, 1.7, 3, 1.3); d = d + (col + .25) * np.clip(-y * 2.2, 0, 1) + (chisel(P, 1.5, .20, 8) + noise(P, .35, 6) * .22) * np.clip(-y * 3, 0, 1)   # few big faces
    basin = np.maximum(outline(P[:, [0, 2]], POOL), -1.1 - y); d = cut(d, basin, .15); return d, 0.0, .5 + .25 * noise(P, [.15, .5, .15], 9)
POOL = [(11.2, -9.6), (11.4, -6.9), (11.9, -3.7), (13.5, -.4), (14.2, 3.0), (13.8, 6.2), (13.9, 9.9), (16.3, 9.9), (16.6, 6.4), (17.0, 3.0), (17.0, .2), (18.2, -2.5), (18.6, -6.0), (17.6, -9.6)]   # the pool under the spout, and the stream to the front edge: the same in isle.gd

def landing(P):
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; o = outline(P[:, [0, 2]], [(.6, -17.0), (9.2, -17.2), (10.4, -20.6), (8.0, -23.4), (2.0, -23.6), (-.8, -20.4)]); d = np.maximum(o + np.clip(3.4 - y, 0, 9) * .10, np.maximum(y - 4.34, -4 - y)); u = np.where(z > -17.6, x, z); d, n = masonry(P, d, u, y + 1.4, 2.2, 4.2, 41.0, .14, .2, .35); return rough(P, d, .12, .02, 43, 1.3), 0.0, n

def spire(P, s, h, cutting=False):
    """A tall rock with something built on it, for the distance."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; t = np.clip(y / h, 0, 1); r = np.hypot(x, z); w = (1.9 - 1.0 * np.abs(t - .55) ** 1.2 * 1.6) * (1 + .22 * noise(P, [.3, .22, .3], 90 + s)); d = np.maximum((r - w) * .75, np.maximum(-y, y - h)); d = d + chisel(P * np.array([1, .35, 1], F), 1.4, .9, 91 + s) + chisel(P, .6, .25, 95 + s) + .2
    top = box(P, [0, h - .2, 0], [3.2, .8, 2.9], rot(0, 20 * s), .1); d = np.minimum(d, rough(P, top, .15, .05, 97 + s, .7)); fresh = 0.0
    if cutting: q = plane(P, [0, h * .60, 0], CUT_N); d = cut(d, np.abs(q) - .20, .02); fresh = np.clip(1 - np.abs(np.abs(q) - .2) / .06, 0, 1)
    return d, fresh, .5 + .2 * noise(P, .3, 5)

def far_gate(P):
    """Broken arches on a rock, for the distance."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; d = np.full(len(P), 9.0, F)
    for i in range(3):
        c = -4.4 + 4.4 * i; q = np.maximum(np.maximum(np.abs(x - c) - 2.2, np.abs(z) - .75), np.maximum(-y, y - 6.6 + .5 * i)); hole = np.where(y < 3.4, np.abs(x - c) - 1.45, np.hypot(x - c, y - 3.4) - 1.45); d = np.minimum(d, np.maximum(q, -hole))
    bite = ball(P, [5.4, 6.6, 0], [3.2, 2.4, 2]) + chisel(P, 1.0, .7, 3); d = cut(d, bite, .1); d, n = masonry(P, d, x, y, 2.0, 3.4, 51.0, .15, .24, .26); rockd = ball(P, [0, -3.4, 0], [7.6, 3.9, 3.4]) + chisel(P, 1.6, 1.2, 14) + .3; return np.minimum(rough(P, d, .12, .05, 15, .7), rockd), 0.0, n

# --- trees ------------------------------------------------------------------------------------------------------------------------

def trunk(P, s):
    """Old and bent, everything pulled the same way: up and to the right."""
    rng = np.random.default_rng(s); y = P[:, 1]; w = P + np.stack([noise(P, .7, s) * .10, 0 * y, noise(P, .7, s + 1) * .10], 1); d = path(w, [[0, -.6, 0], [-.28, .9, .05], [.05, 2.2, .0], [.95, 3.4, -.05], [2.1, 4.3, 0]], [.62, .40, .33, .27, .15], 1, .25)
    for a, b, r in [([.0, 2.0, 0], [-1.25, 3.5, .35], .19), ([.5, 2.9, 0], [.35, 4.4, -.5], .17), ([1.2, 3.6, 0], [2.7, 3.7, .7], .13), ([1.6, 4.0, 0], [3.3, 4.9, -.3], .12)]: d = smin(d, path(w, [a, (np.array(a) + b) / 2 + [0, -.10, 0], b], [r, r * .7, r * .3], 1, .1), .16)
    for i in range(6): a = i * 1.05 + s; d = smin(d, path(w, [[0, .35, 0], [np.cos(a) * .75, .02, np.sin(a) * .75], [np.cos(a + .3) * 1.5, -.35, np.sin(a + .3) * 1.5]], [.26, .17, .05], 1, .1), .2)
    a = np.arctan2(P[:, 2], P[:, 0]); return d + .035 * np.sin(a * 7 + y * 2.2 + 2 * noise(P, .9, s)) + chisel(P, .35, .04, s), 0.0, .5, 1.0

class Ivy:
    """Creepers: they start on a ledge, crawl down over the stone, and where the stone ends they hang. Leaves only, each one folded along the middle.
    The colour is the leaf's own; its last number is how much the wind moves it."""
    def __init__(self, name, starts, s): self.name, self.starts, self.s = name, starts, s
    def grow(self, things):
        rng = np.random.default_rng(self.s); V = []; N_ = []; C = []; T_ = []; dark = np.array([.30, .05, .14]); mid = np.array([.60, .10, .17]); hot = np.array([.86, .28, .18])
        for who, lo, hi, many, long in self.starts:
            th = things[who]; ok = np.where((th.n[:, 1] > .45) & (th.v >= np.array(lo)).all(1) & (th.v <= np.array(hi)).all(1))[0]
            for i in rng.choice(ok, many):
                p = th.v[i].astype(np.float64); steps = int(rng.uniform(.5, 1) * long / .11); hang = 0.0; tint = rng.random(); drift = rng.normal(0, .02)
                for k in range(steps):
                    d = float(th.d(p[None])[0]); g = th.grad(p[None].astype(F), .04)[0] if abs(d) < .5 else np.array([0, 0, 1.0])
                    if d < .02: p = p + g * (.03 - d); hang = max(0.0, hang - .5)
                    elif d < .30 and hang < 2: p = p - g * (d - .03)
                    else: hang += 1
                    side = np.array([rng.normal(drift, .03), 0, 0]); down = np.array([0, -.11, 0]); w = down + side; w = w - g * min(0, w @ g) if hang == 0 else w; p = p + w * (.11 / max(np.linalg.norm(w), 1e-3)); 
                    if p[1] < -.4: break
                    for _ in range(3 if hang == 0 else 2):
                        out = g * .9 + rng.normal(0, .35, 3) + np.array([0, .25, .25]); out /= np.linalg.norm(out); c = p + rng.normal(0, .085, 3) * (1 if hang == 0 else .6) + g * .05; way = np.array([rng.normal(.15, .45), -1, rng.normal(0, .3)]); way -= out * (way @ out); way /= np.linalg.norm(way); wide = np.cross(out, way); z = rng.uniform(.11, .21) * (1 - .35 * k / steps)
                        q = [c - way * z * .55, c + wide * z * .42 - out * z * .12, c + way * z, c - wide * z * .42 - out * z * .12]; o = len(V); V += q; N_ += [out + wide * s_ for s_ in (0, .35, 0, -.35)]; f = np.clip(tint * .5 + rng.normal(.25, .22), 0, 1); col = dark + (mid - dark) * min(1, f * 2) if f < .5 else mid + (hot - mid) * (f * 2 - 1); sway = min(1.0, hang / 8)
                        C += [np.r_[col * .72, sway], np.r_[col, sway], np.r_[col * 1.15, sway], np.r_[col * .88, sway]]; T_ += [[o, o + 1, o + 2], [o, o + 2, o + 3]]
        self.v = np.array(V, F); n = np.array(N_, F); self.n = n / np.linalg.norm(n, axis=1, keepdims=True); self.c = np.clip(np.array(C, F), 0, 1); self.t = np.array(T_, np.int64); self.uv = np.tile(np.array([[.5, 0], [1, .5], [.5, 1], [0, .5]], F), (len(V) // 4, 1)); print(f"  {self.name}: {len(T_) // 2} leaves", flush=True)

T = lambda *a, **k: Thing(*a, **k)
IVY = Ivy("ivy", [("gate", [1.0, 6.2, -12], [9, 8, -8], 16, 3.2), ("gate", [.6, 3.2, -12], [3, 4.4, -8], 9, 3.6), ("gate", [6.6, 3.2, -12], [9.2, 4.4, -8], 7, 3.0), ("left_wall", [-17, 1.3, -10.6], [1.6, 2.0, -9.2], 30, 1.9), ("right_wall", [8, 2.5, -10.8], [11, 3.2, -9.2], 12, 3.0), ("right_wall", [14.2, 2.0, -10.8], [18, 3.6, -9.2], 14, 3.2), ("landing", [-1, 3.9, -21], [11, 4.6, -16.6], 14, 3.2), ("plinth", [-11, 1.6, -11], [-5, 2.6, -9.4], 7, 1.0)], 4)
def everything():
    f = FOOT; out = [
        T("guardian", low_part, f + [-2.7, -.2, -1.9], f + [4.0, 6.3, 2.5], .045, 24000), T("bust", bust, [-2.7, -1.6, -2.0], [2.7, 5.1, 1.7], .036, 22000), T("ear", ear_piece, [-.9, -.6, -.9], [.7, .9, .7], .03, 1400),
        T("plinth", plinth, [-11.2, 1.1, -14.4], [-5.2, 2.6, -9.4], .05, 7000), T("left_wall", left_wall, [-17.4, -1.0, -16], [2.3, 2.2, -8.9], .065, 20000), T("right_wall", right_wall, [7.3, -1.0, -16.4], [18, 3.8, -8.4], .065, 14000),
        T("stairs", stairs, [1.9, -.4, -18.4], [7.9, 4.8, -9.4], .05, 13000), T("gate", gate, [.4, -.5, -11.9], [9.4, 7.9, -8.9], .05, 26000), T("landing", landing, [-1.4, -1.0, -24], [11, 4.8, -16.4], .08, 7000),
        T("island", island, [-19.6, -17.2, -22], [20, .2, 13.4], .15, 30000)]
    for i in range(2): out.append(T(f"wedge{i}", lambda P, i=i: wedge(P, i), [-.9, -.8, -1.0], [.9, .8, 1.0], .04, 700))
    for i, h in enumerate([4.6, 2.5, 1.3]): out.append(T(f"column{i}", lambda P, i=i, h=h: column(P, h, i + 1.0), [-1.1, -.3, -1.1], [1.1, h + .6, 1.1], .045, [4200, 2800, 1900][i]))
    out.append(T("drums", fallen_drums, [-1.6, -.2, -1.6], [2.0, 2.0, 1.8], .04, 3600))
    for i, k in enumerate([(1.0, .7, .85), (.8, .9, .7), (1.2, .55, .9), (.7, .6, .75)]): out.append(T(f"rock{i}", lambda P, i=i, k=k: rock(P, i, k), [-1.7, -1.4, -1.5], [1.7, 1.4, 1.5], .05, 900))
    for i, k in enumerate([(1.5, .42, .95), (1.1, .62, .9), (.95, .85, .8), (1.9, .34, 1.2)]): out.append(T(f"stone{i}", lambda P, i=i, k=k: cut_stone(P, i, k), [-1.2, -.6, -.8], [1.2, .6, .8], .035, 800))
    for i, h in enumerate([15.0, 11.0]): out.append(T(f"spire{i}", lambda P, i=i, h=h: spire(P, i, h, i == 0), [-3.4, -.2, -3.4], [3.4, h + .9, 3.4], .11, 5000))
    out.append(T("far_gate", far_gate, [-8.4, -7.6, -4], [8.4, 7.2, 4], .11, 7000))
    for i in range(2): out.append(T(f"trunk{i}", lambda P, i=i: trunk(P, 5 + i * 8), [-2.0, -.8, -2.0], [3.8, 5.3, 2.0], .05, 4500))
    return out

if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__)); keep = os.environ.get("KEEP", "/tmp/relic_keep"); os.makedirs(keep, exist_ok=True); only = sys.argv[1:]; out = []; t0 = time.time()
    for t in everything():
        p = f"{keep}/{t.name}.pkl"
        if os.path.exists(p) and only and not any(t.name.startswith(o) for o in only): t.v, t.t, t.n, t.c, t.uv = pickle.load(open(p, "rb"))
        elif not only or any(t.name.startswith(o) for o in only): t.mesh(); pickle.dump((t.v, t.t, t.n, t.c, t.uv), open(p, "wb"))
        else: continue
        out.append(t)
    have = {t.name: t for t in out}; IVY.grow(have); out.append(IVY); glb(out, here + "/../relic.glb"); print(sum(len(t.t) for t in out), "faces,", round(time.time() - t0), "s,", os.path.getsize(here + "/../relic.glb") // 1024, "KB")
