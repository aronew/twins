"""Crimson Ruins: the hall the guardians kept. The stroke that cut the one on the test island went through all of it: every straight, clean cut here lies in the same plane.
A head as big as a house lies in the grass with its sword beside it; the gate at the end lost half its ring; and in one niche stands a small guardian that nobody touched.
Metres: x to the right, y up, z towards you. Every piece stands on 0, 0, 0 with its front near z = 0. ruins.gd puts them together (with rock from land.glb and stones, columns and the fallen head from relic.glb).
    python ruins.py             everything
    python ruins.py gate hall   only what begins like that (the rest is taken from the last time)"""
import sys, os
from sculpt import *
from relic import rough, hashf, courses, masonry, guardian, CUT_N, SLIDE, Ivy
IRON, STONE = F(.5), F(0)

def slip(f, P, p, by=.30, gap=.05):
    """Everything over the cut through p has slid down along it a little. f(P) gives distance and block number. The third number is where the stone is freshly cut."""
    d1, n1 = f(P); d2, n2 = f(P - SLIDE * F(by)); s = plane(P, p, CUT_N); lo = smax(d1, s + gap, .012); hi = smax(d2, -s + gap, .012); m = lo < hi
    return np.where(m, lo, hi), np.clip(1 - np.abs(np.abs(s) - gap) / .06, 0, 1), np.where(m, n1, n2)

# --- the great things --------------------------------------------------------------------------------------------------------------

def gate(P):
    """Four broad steps, two heavy piers and a ring of wedges as wide as a street. The right pier is cut through, and with it went the right half of the ring."""
    def body(P):
        x, y, z = P[:, 0], P[:, 1], P[:, 2]; d = np.full(len(P), 9.0, F); num = np.full(len(P), .5, F); Z = z + 3.9; spring = 5.0; ri, ro = 2.75, 4.35
        def add(b, n):
            nonlocal d, num; num = np.where(b < d, n, num); d = np.minimum(d, b)
        for s in (-1, 1):
            w = 1.72 + .12 * np.clip(2.2 - y, 0, 1.5); b = np.maximum(np.maximum(np.abs(x - s * 3.55) - w * .5, np.abs(Z) - w * .60), np.maximum(y - spring, -y - 1)); u = np.where(np.abs(x - s * 3.55) > np.abs(Z), Z, x); b, n = masonry(P, b, u + 9 * s, y - 1.1 + 3 * 1.30, 1.30, 3.4, 31 + s, .12, .17, .24); add(b, n)
            add(box(P, [s * 3.55, 1.25, -3.9], [2.45, .95, 2.75], None, .12), F(.3)); add(box(P, [s * 3.55, spring + .06, -3.9], [2.40, .62, 2.65], None, .11), F(.72))
        r = np.hypot(x, y - spring); a = np.degrees(np.arctan2(y - spring, x)); k = np.floor(a / 16.364); n = hashf(k, 7.0); tooth = (k % 2 == 0); outer = ro + .10 + np.where(tooth, .60, 0) + (n - .5) * .22; thick = .82 + np.where(tooth, .24, 0) + (n - .5) * .12
        f = (a / 16.364) % 1; j = np.minimum(f, 1 - f) * np.radians(16.364) * r; ring = np.maximum(np.maximum(ri + (n - .5) * .14 - r, r - outer), np.abs(Z) - thick); ring = np.maximum(ring, spring + .1 - y) + np.exp(-(j / .12) ** 2) * .26; add(np.where(np.isin(k, [1, 2, 3, 4]), np.maximum(ring, .4), ring), n); return d, num
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; d, fresh, num = slip(body, P, [3.55, 3.9, -3.9], .34); cutx = np.clip((x - 1.6) * 3, 0, 1); d0, n0 = body(P); d = np.where(x > 1.4, d, d0); num = np.where(x > 1.4, num, n0); fresh = fresh * cutx
    for k in range(4):   # the steps, each of a few long stones
        top = .34 * (k + 1); fz = .55 - .80 * k; half = 3.30 - .10 * k + .10 * hashf(k, 2.0); j, n = courses(x + k * 1.3, x * 0 + .5, 1.0, 2.5, 9.0 + k); b = np.maximum(np.maximum(np.abs(x) - half, np.maximum(z - fz - (n - .5) * .16, -5.6 - z)), np.maximum(y - top - (n - .5) * .07, -.9 - y)) + np.exp(-(j / .08) ** 2) * .12; num = np.where(b < d, n, num); fresh = np.where(b < d, 0, fresh); d = np.minimum(d, b)
    for s in (-1, 1): b, n = masonry(P, box(P, [s * 4.15, .45, -1.9], [1.7, 1.9, 4.6], None, .09), z, y + 2.2, 1.25, 2.4, 60.0 + s); num = np.where(b < d, n, num); fresh = np.where(b < d, 0, fresh); d = np.minimum(d, b)
    d = cut(d, ball(P, [2.5, 9.2, -3.9], [2.6, 1.9, 2.2]) + chisel(P, .7, .5, 4), .06); return rough(P, d, .08, .013, 29, 1.2), fresh, num

def hall(P):
    """What is left of the great hall: three arches with water running along the top, until the wall ends. The cut comes down through the second one."""
    X = (-4.75, -1.58, 1.58, 4.75)
    def body(P):
        x, y, z = P[:, 0], P[:, 1], P[:, 2]; Z = z + 1.7; wall = box(P, [0, 2.9, -1.7], [11.3, 7.4, 1.9], None, .06); near = np.min([np.abs(x - (a + b) * .5) for a, b in zip(X[:-1], X[1:])], axis=0); hole = np.where(y < 3.05, near - 1.02, np.hypot(near, y - 3.05) - 1.02); d, n = masonry(P, wall, x + .4, y + 2.0, 1.33, 2.5, 11.0, .12, .16, .26); d = np.maximum(d, .02 - hole)
        r = np.hypot(near, y - 3.05); side = np.where(np.abs(x) < 1.58, 0, np.sign(x)); a = np.degrees(np.arctan2(y - 3.05, x - side * 3.165)); k = np.floor(a / 25.714); f = (a / 25.714) % 1; m = hashf(k, side + 3.0); j = np.minimum(f, 1 - f) * np.radians(25.714) * r; ring = np.maximum(np.maximum(1.0 + (m - .5) * .08 - r, r - 1.62 - np.where(k == 3, .18, 0) - (m - .5) * .14), np.maximum(3.0 - y, np.abs(Z) - 1.10 - np.where(k == 3, .12, 0) - (m - .5) * .10)) + np.exp(-(j / .09) ** 2) * .16; n = np.where(ring < d, m, n); d = np.minimum(d, ring)
        for p in X:
            b = box(P, [p, .18, -1.7], [1.75, .95, 2.75], None, .10); n = np.where(b < d, .35, n); d = np.minimum(d, b); b = box(P, [p, 2.95, -1.7], [1.45, .34, 2.45], None, .08); n = np.where(b < d, .7, n); d = np.minimum(d, b); b = np.maximum(drum(P, [p, 1.75, -.62], .40, 2.2, None, .06), -9.0); n = np.where(b < d, .55, n); d = np.minimum(d, b)
        j, m = courses(x, y * 0 + .5, 1.0, 2.1, 5.0); lid = box(P, [0, 5.08, -1.7], [11.7, .50, 2.8], None, .09) + np.exp(-(j / .09) ** 2) * .14 + (m - .5) * .12; n = np.where(lid < d, m, n); d = np.minimum(d, lid); return d, n
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; d0, n0 = body(P); d1, fresh, n1 = slip(body, P, [.45, 3.3, -1.7], .26); m = np.abs(x - .4) < 4.0; d = np.where(m, d1, d0); n = np.where(m, n1, n0); fresh = fresh * np.clip((4.0 - np.abs(x - .4)) * 2, 0, 1)
    d = cut(d, np.maximum(np.abs(z + 1.7) - .55, 6.02 - y), .05); d = cut(d, np.maximum(ball(P, [5.9, 6.4, -1.7], [3.1, 2.5, 3.2]) + chisel(P, .8, .5, 9), 0 * y - 9), .06); d = cut(d, ball(P, [-5.9, 6.9, -1.5], [1.6, 1.2, 2.4]) + chisel(P, .6, .4, 6), .05)
    return rough(P, d, .08, .013, 33, 1.15), fresh, n

def sword(P):
    """The sword of the one whose head lies here. It stands in the ground where it fell, twice as high as a gate, with a chip out of its edge."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; ax = np.abs(x); w = .74 + .035 * np.clip(y, 0, 7); blade = np.maximum((np.abs(z) * 2.6 + np.maximum(ax - w * .55, 0) * 1.55 - .34) * .36, np.maximum(ax - w, np.maximum(-1.4 - y, y - 7.5))); blade = cut(blade, np.maximum(ax - .13, np.maximum(np.abs(np.abs(z) - .16) - .05, y - 6.3)), .03)
    blade = cut(blade, ball(P, [.92, 3.7, 0], [.34, .42, .6]) + chisel(P, .3, .22, 3), .02); blade = cut(blade, ball(P, [-.92, 5.3, 0], [.20, .26, .6]) + chisel(P, .25, .15, 5), .02)
    M = P.copy(); M[:, 0] = ax; guard = smin(box(P, [0, 7.60, 0], [3.3, .52, .72], None, .10), box(M, [1.62, 7.78, 0], [.52, 1.05, .82], rot(0, 0, -14), .10), .06); guard = np.minimum(guard, ball(P, [0, 7.62, .22], [.42, .42, .34])); grip = drum(P, [0, 8.75, 0], .29, 2.0) + .03 * np.sin(y * 22 + np.arctan2(z, x)); knob = ball(P, [0, 9.95, 0], [.50, .46, .50])
    d = np.minimum(np.minimum(blade, guard), np.minimum(grip, knob)); stuff = np.where((guard < blade) | (knob < blade), IRON, IRON); return d + chisel(P, .7, .035, 7) + chisel(P, .22, .012, 8), 0.0, .5 + .3 * noise(P, [.6, .35, .6], 3) - .25 * (grip < blade), stuff

def hand(P):
    """Open, palm up, out of the ground: what held the sword."""
    d = stick(P, [0, -1.0, -.55], [0, .28, -.30], .62, .50, .8); d = smin(d, box(P, [0, .10, -.42], [1.35, .46, 1.20], rot(-20), .12), .06); d = smin(d, box(P, [0, .62, .34], [1.22, .46, 1.30], rot(-14), .20), .12)
    for i, (x, long) in enumerate([(-.46, .92), (-.15, 1.06), (.16, 1.0), (.46, .80)]): a = [x, .74, .92]; b = [x * 1.14, .98 + .06 * i, .92 + long * .50]; c = [x * 1.12, 1.42 + .10 * (i % 2), .92 + long * .62]; d = smin(d, path(P, [a, b, c], [.185, .165, .12], 1, .03), .05)
    d = smin(d, path(P, [[.58, .55, .0], [1.02, .82, .30], [1.06, 1.24, .48]], [.21, .18, .13], 1, .03), .06); d = cut(d, np.abs(noise(P, [1.4, 1.0, 1.4], 17)) - .02 + np.maximum(0, .1 - noise(P, 1.1, 12)) * .5, .02); return rough(P, d, .035, .012, 5, .5), 0.0, .5 + .1 * noise(P, .9, 8)

def spared(P):
    """A small guardian, whole. 3.6 high here; the same one stands far away in the haze, as tall as a mountain."""
    d, stuff = guardian(P / F(.36)); return rough(P, d * F(.36), .012, .006, 3, .25), 0.0, .5 + .1 * noise(P, 1.1, 8), stuff

# --- walls -------------------------------------------------------------------------------------------------------------------------

def wall(P, i):
    """4.4 wide, 2 deep. 0 low and worn, 1 with an arched window, 2 the ragged end of something higher, 3 with a niche, 4 low and cut."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; top = [1.35, 3.55, 4.5, 3.75, 1.75][i]; W = 4.4; d = box(P, [0, top * .5 - .4, -.95], [W, top + .8, 1.75], None, .07)
    d, n = masonry(P, d, x + i * 1.7, y + 2 * [1.35, 1.18, 1.22, 1.25, 1.2][i], [1.35, 1.18, 1.22, 1.25, 1.2][i], 2.3, 70.0 + i, .11, .15, .26); fresh = 0.0
    b = box(P, [0, .10, -.95], [W + .1, .72, 2.15], None, .10); jj, nn = courses(x, y * 0 + .5, 1.0, 1.9, 80.0 + i); b = b + np.exp(-(jj / .09) ** 2) * .13 + (nn - .5) * .10; n = np.where(b < d, nn, n); d = np.minimum(d, b)
    if i in (1, 3):
        lid = box(P, [0, top + .12, -.95], [W + .1, .42, 2.2], None, .09); jj, nn = courses(x, y * 0 + .5, 1.0, 1.7, 90.0 + i); lid = lid + np.exp(-(jj / .09) ** 2) * .14 + (nn - .5) * .12; n = np.where(lid < d, nn, n); d = np.minimum(d, lid)
        c = 0.0; r = np.hypot(x - c, y - 1.95); rad = [0, .82, 0, .92][i]; a = np.degrees(np.arctan2(y - 1.95, x - c)); k = np.floor(a / 25.714); f = (a / 25.714) % 1; m = hashf(k, 4.0 + i); j = np.minimum(f, 1 - f) * np.radians(25.714) * r
        ring = np.maximum(np.maximum(rad - r, r - rad - .46 - (m - .5) * .12 - np.where(k == 3, .16, 0)), np.maximum(1.9 - y, np.abs(z + .95) - 1.08 - (m - .5) * .08)) + np.exp(-(j / .08) ** 2) * .13; n = np.where(ring < d, m, n); d = np.minimum(d, ring); hole = np.where(y < 1.95, np.abs(x - c) - rad, r - rad); hole = np.maximum(hole, [0, .85, 0, .30][i] - y); hole = np.maximum(hole, -(z + [0, 9, 0, 1.45][i])); d = cut(d, hole, .04)
    if i == 0: d = cut(d, ball(P, [1.9, 1.7, -.6], [1.7, .85, 1.6]) + chisel(P, .5, .35, 3), .05)
    if i == 1: d = cut(d, ball(P, [2.3, 4.1, -.9], [1.2, .9, 1.8]) + chisel(P, .5, .35, 5), .05)
    if i == 2: d = smax(d, plane(P, [-.5, 3.1, 0], [.72, .70, .1]) + chisel(P, .75, .62, 8), .06); d = np.minimum(d, box(P, [-1.75, 1.35, .05], [.85, 3.2, 1.0], rot(-6), .09))
    if i == 4: s = plane(P, [.3, 1.05, -.6], CUT_N); d = smax(d, s, .012); fresh = np.clip(1 - np.abs(s) / .06, 0, 1)
    return rough(P + i * 9.1, d, .07, .013, 20 + i, 1.1), fresh, n

T = lambda *a, **k: Thing(*a, **k)
def everything():
    out = [T("gate", gate, [-5.6, -.6, -6.0], [5.6, 10.3, .9], .055, 23000), T("hall", hall, [-6.2, -.6, -3.5], [6.2, 6.8, -.1], .055, 19000), T("sword", sword, [-2.4, -1.5, -.9], [2.4, 10.6, .9], .05, 3600), T("hand", hand, [-1.1, -1.0, -1.5], [1.5, 1.9, 1.9], .035, 2400), T("spared", spared, [-1.7, -.1, -1.0], [1.7, 4.0, 1.0], .028, 5200)]
    for i, (top, t) in enumerate([(1.9, 1900), (4.1, 3400), (5.0, 3300), (4.3, 3300), (2.3, 1900)]): out.append(T(f"rwall{i}", lambda P, i=i: wall(P, i), [-2.6, -.5, -2.4], [2.6, top, .8], .045, t))
    red = ([.30, .05, .14], [.60, .10, .17], [.86, .28, .18])
    out += [Ivy("ivy_gate", [("gate", [-5, 5.0, -5.5], [1.5, 10, -2], 14, 3.4), ("gate", [-5, 1.2, -5.4], [-3.4, 1.8, -1], 6, 1.4), ("gate", [2.2, 5.0, -5.5], [5, 5.8, -2], 8, 3.0)], 5), Ivy("ivy_hall", [("hall", [-5.8, 5.0, -3.2], [3.4, 5.7, -.3], 22, 3.0)], 6), Ivy("ivy_wall1", [("rwall1", [-2.3, 3.4, -2.2], [1.2, 4.2, .4], 8, 2.2)], 7), Ivy("ivy_wall3", [("rwall3", [-2.3, 3.6, -2.2], [2.3, 4.4, .4], 8, 1.6)], 8)]; return out
if __name__ == "__main__": make(everything(), "ruins", os.environ.get("KEEP", "/tmp/ruins_keep"), sys.argv[1:])
