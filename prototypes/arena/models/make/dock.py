"""Lantern Wharf: a ship came in on the last night, when the water froze in the middle of a wave. It never got off again. The lanterns on it still burn,
and at the end of the way the lighthouse is still looking for all the others.
Metres: x to the right, y up, z towards you. Every piece stands on 0, 0, 0 with its front near z = 0. dock.gd puts them together (with rock from land.glb).
    python dock.py             everything
    python dock.py ship ice    only what begins like that (the rest is taken from the last time)"""
import sys, os
from sculpt import *
from relic import rough, hashf, courses, masonry
from meadow import bark
WOOD, IRON, STONE = F(1), F(.5), F(0)

class Heap:
    """Adds shapes one after another and remembers what each is made of."""
    def __init__(self, P): self.P = P; self.d = np.full(len(P), 9.0, F); self.n = np.full(len(P), .5, F); self.k = np.zeros(len(P), F)
    def add(self, d, stuff, n=.5, soft=0): w = d < self.d; self.n = np.where(w, n, self.n); self.k = np.where(w, stuff, self.k); self.d = smin(self.d, d, soft) if soft else np.minimum(self.d, d); return self
    def cut(self, d, k=.03): self.d = cut(self.d, d, k); return self
    def out(self, d=0): return self.d + d, 0.0, self.n, self.k

def grain(P, axis=0, s=0): q = P.copy(); q[:, axis] *= .18; return .016 * noise(q, 5.5, s) + chisel(P, .35, .022, s)
def beam(P, a, b, w, t=None):
    """A squared timber from a to b."""
    a = np.asarray(a, F); b = np.asarray(b, F); x = (b - a) / np.linalg.norm(b - a); up = np.array([0, 1, 0], F) if abs(x[1]) < .9 else np.array([0, 0, 1], F); z = np.cross(x, up); z /= np.linalg.norm(z); y = np.cross(z, x); return box(P, (a + b) / 2, [np.linalg.norm(b - a), t or w, w], np.stack([x, y, z], 1).astype(F), .035)

# --- the great things --------------------------------------------------------------------------------------------------------------

SHIP = ([.2, .55, -3.3], rot(15, -13, 9))
def hull(q, clink=.075):
    """The shape of a ship. u along it (the bow at +5.4), h up, w across. Planks lie over each other like tiles."""
    u, h, w = q[:, 0], q[:, 1], np.abs(q[:, 2]); keel = 2.3 * np.clip((u - 1.8) / 3.7, 0, 1) ** 2.4; top = 2.75 + 1.15 * np.clip((u - .5) / 5, 0, 1) ** 2 + .55 * np.clip((-u - 2.5) / 3, 0, 1) ** 2
    W = 2.0 * np.sqrt(np.clip(1 - (np.clip(u - .2, 0, 9) / 5.3) ** 2, 0, 1)) - .3 * np.clip((-u - 1) / 5, 0, 1); s = np.clip((h - keel) / (top - keel), 0, 1); half = W * s ** .46; k = s * 9.0; return u, h, w, keel, top, W, s, half, k, half - clink * (k % 1)

def ship(P):
    """She lies on her side a little, bow up, and her stern is gone: there you see into the hold and what is left of the ribs."""
    p, R = SHIP; q = local(P, p, R); u, h, w, keel, top, W, s, half, k, skin = hull(q); H = Heap(P); row = np.floor(k); far = -3.1 - 1.5 * hashf(row, 3.7) - .3 * np.sin(q[:, 2] * 3)
    d = np.maximum(np.maximum((w - skin) * .72, np.maximum(keel - h, h - top)), far - u); seam = np.abs(((u + 1.7 * hashf(row, 9.1)) / 2.1) % 1 - .5) * 2.1; d = d + .05 * np.exp(-((1.05 - seam) / .035) ** 2); deck = 1.95 + .7 * np.clip((u - .5) / 5, 0, 1) ** 2
    d = cut(d, np.maximum(w - half + .24, deck - h), .03); d = cut(d, np.maximum(np.maximum(w - half + .20, h - deck + .20), np.maximum(keel + .25 - h, u + 1.6)), .03); H.add(d + grain(q, 0, 3), WOOD, .35 + .5 * hashf(row, 5.5))
    H.add(np.maximum(np.maximum(np.maximum(np.abs(w - W) - .15, np.abs(h - top) - .11), -2.9 - u), u - 5.42) * .8, WOOD, .9); H.add(np.maximum(np.maximum(np.maximum(np.abs(w - W * .93) - .12, np.abs(h - top * .74) - .10), -2.6 - u), u - 5.1) * .7, WOOD, .15)
    for i, (at, r) in enumerate([(-3.5, .98), (-4.3, .72), (-5.0, .86), (-5.7, .42)]): H.add(np.maximum(np.maximum(np.abs(w - half + .10) - .13, np.abs(u - at) - .12), np.maximum(s - r, -h - .05)) * .62, WOOD, .2)
    H.add(stick(q, [-6.3, .0, 0], [2.4, .02, 0], .20), WOOD, .1); H.add(path(q, [[2.2, .08, 0], [4.2, 1.1, 0], [5.35, 2.7, 0], [5.75, 4.2, 0]], [.20, .20, .18, .14], 1, .1), WOOD, .1)
    for i in range(7): x = -2.3 + i * 1.05; hh = 2.75 + 1.15 * np.clip((x - .5) / 5, 0, 1) ** 2; H.add(beam(q, [x, hh, 1.95 * np.sqrt(max(0, 1 - (max(x - .2, 0) / 5.3) ** 2)) - .02], [x, hh + .62, 1.95 * np.sqrt(max(0, 1 - (max(x - .2, 0) / 5.3) ** 2)) - .02], .13), WOOD, .3)
    H.add(np.maximum(np.maximum(np.abs(w - W + .02) - .06, np.abs(h - top - .60) - .06), np.maximum(-2.5 - u, u - 4.3)) * .8, WOOD, .6)
    H.add(box(q, [-1.2, 2.55, -.35], [2.1, 1.25, 1.9], rot(0, 0, 0), .06) + .03 * (np.abs((q[:, 0] / .34) % 1 - .5) < .07), WOOD, .5); H.add(box(q, [-1.2, 3.28, -.35], [2.5, .16, 2.3], rot(0, 0, -3), .05), WOOD, .8); H.cut(box(q, [-1.2, 2.55, .75], [.62, .95, .9], None, .05))
    H.add(stick(q, [.75, 1.6, 0], [.55, 7.0, -.05], .27, .19) + .05 * chisel(P, .4, .8, 4), WOOD, .4); H.add(stick(q, [-1.75, 5.35, .22], [2.75, 5.75, .22], .11, .08), WOOD, .3); H.add(stick(q, [.55, 6.7, 0], [-2.9, 3.6, .75], .16, .09), WOOD, .3)
    nest = local(q, [.6, 6.25, 0]); r = np.hypot(nest[:, 0], nest[:, 2]); H.add(np.maximum(np.maximum(r - .56 - .10 * nest[:, 1], np.abs(nest[:, 1]) - .27), -np.maximum(r - .44, -.14 - nest[:, 1])) + .02 * (np.abs((np.arctan2(nest[:, 2], nest[:, 0]) * 1.9) % 1 - .5) < .1), WOOD, .75)
    H.add(stick(q, [5.2, 3.7, 0], [7.4, 4.9, 0], .17, .08), WOOD, .3); H.add(ball(q, [6.05, 3.55, 0], [.42, .36, .30], rot(0, 0, 25)), WOOD, .95, .1)
    for z in (-.13, .13): H.add(path(q, [[5.9, 3.8, z], [5.55, 4.3, z * 2.2], [5.05, 4.55, z * 3]], [.12, .13, .04], .8), WOOD, .95, .06)
    for x in (-1.9, -.55, .8, 2.1): z = np.interp(1.25, [0, 2.75], [0, 1]) ** .46 * 1.96; c = local(q, [x, 1.32, 0]); r = np.hypot(c[:, 0], c[:, 1]); H.add(np.maximum(np.abs(r - .25) - .07, np.abs(w - half + .02) - .10), IRON, .5); H.cut(np.maximum(r - .19, half - .34 - w))
    return H.out(chisel(P, .5, .02, 5))

def ice(P, list_, s=0, k=.12):
    d = None
    for i, (p, r, lean) in enumerate(list_): b = box(P, p, [r[0] * 2, r[1] * 2, r[2] * 2], rot(*lean), .10) + chisel(P + i * 5.3, 1.05 * min(r[0], r[1]) + .15, .30 * min(r), 20 + i + s, 1.7); d = b if d is None else smin(d, b, k)
    return d + chisel(P, .45, .05, 3 + s), 0.0, .5 + .25 * noise(P, .8, s)
def ship_ice(P):
    """The wave that broke on her and stopped."""
    return ice(P, [((-4.6, .1, -2.6), (1.7, .75, 1.7), (8, 20, 10)), ((-2.2, .05, -1.5), (1.7, .70, 1.0), (14, -8, -6)), ((.4, .1, -1.2), (1.6, .72, .95), (16, 10, 5)), ((2.9, .25, -1.1), (1.5, .95, 1.0), (10, -14, -9)), ((4.7, .55, -1.7), (1.1, 1.3, 1.0), (4, 30, -16)), ((5.6, .2, -3.0), (1.2, 1.1, 1.3), (-6, 12, -20)), ((3.7, 1.35, -1.0), (.42, 1.25, .40), (14, 20, -24)), ((-3.5, 1.05, -1.3), (.42, 1.0, .40), (18, 0, 16)), ((-5.5, .9, -1.9), (.45, 1.2, .45), (10, 0, 24)), ((1.6, .95, -.75), (.32, .75, .30), (24, 0, -8)), ((0, -.2, -3.6), (5.2, .5, 2.0), (0, 0, 0))])

def beacon(P):
    """The lighthouse, and the keeper's shed beside it. High up, eight openings and a roof like a hat."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; X = x + .55; Z = z + 2.4; r = np.hypot(X, Z); a = np.arctan2(Z, X); H = Heap(P); w = 1.72 - .085 * np.clip(y, 0, 7) + .10 * (np.abs(y - 3.4) < .16); d = np.maximum(r - w, np.maximum(y - 6.7, -1 - y)); d, n = masonry(P, d, a * 1.5 + 8, y + 1.5, .84, 1.57, 61.0, .09, .14, .25); d = np.minimum(d, np.maximum(r - 2.05, np.maximum(y - .5, -1 - y)))
    door = np.where(y < 1.65, np.abs(X) - .52, np.hypot(X, y - 1.65) - .52); d = cut(d, np.maximum(door, np.maximum(.9 - Z, .45 - y)), .04)
    for h, t in ((2.9, .55), (4.7, -.35), (5.6, 1.1)): c, s = np.cos(1.571 - t), np.sin(1.571 - t); v = X * s - Z * c; g = np.where(y < h + .3, np.abs(v) - .20, np.hypot(v, y - h - .3) - .20); d = cut(d, np.maximum(np.maximum(g, h - .25 - y), .7 - (X * c + Z * s)), .03)
    H.add(rough(P, d, .05, .012, 63, .8), STONE, n); H.add(np.maximum(door - .16, np.maximum(-door + .02, np.maximum(np.abs(Z - 1.70) - .12, .4 - y))), WOOD, .5); H.add(box(P, [-.55, .95, -.92], [1.0, 1.4, .10], None, .02) + .03 * (np.abs((x / .25) % 1 - .5) < .08), WOOD, .8)
    H.add(np.maximum(r - 1.62 - .25 * np.clip(y - 6.5, 0, .4), np.abs(y - 6.78) - .20) + .03 * np.sin(a * 16), STONE, .8); ring = np.minimum(np.abs(y - 7.55), np.abs(y - 7.25)); H.add(np.maximum(np.abs(r - 1.60) - .045, ring - .045), IRON); f = (a / (2 * np.pi) * 12) % 1; H.add(np.maximum(np.maximum(np.abs(r - 1.60) - .05, np.abs(f - .5) * 2 * np.pi / 12 * r - .05), np.abs(y - 7.25) - .36), IRON)
    room = np.maximum(np.abs(r - .92) - .09, np.abs(y - 7.75) - .85); g = (a / (2 * np.pi) * 8) % 1; gap = np.maximum(np.abs(g - .5) * 2 * np.pi / 8 * r - .27, np.abs(y - 7.80) - .58); H.add(cut(room, np.maximum(gap, .5 - r), .02), IRON); H.add(np.maximum(r - 1.0, np.abs(y - 7.02) - .10), STONE)
    H.add(np.maximum(r - 1.42 + 1.02 * np.clip((y - 8.5) / 1.35, 0, 1) ** .8, np.maximum(8.5 - y, y - 9.95)) * .75 + .025 * np.sin(a * 16), WOOD, .6); H.add(ball(P, [-.55, 10.05, -2.4], .20), IRON); H.add(stick(P, [-.55, 10.1, -2.4], [-.55, 10.9, -2.4], .045, .02), IRON)
    s = local(P, [2.15, 0, -1.9], rot(0, -10)); H.add(box(s, [0, .95, 0], [2.3, 2.1, 2.0], None, .06) + .035 * (np.abs((s[:, 0] / .30) % 1 - .5) < .07), WOOD, .3); H.cut(box(s, [.35, 1.05, 1.1], [.62, .62, .6], None, .03)); ro = np.maximum(np.maximum((np.abs(s[:, 0]) * .66 + s[:, 1] - 3.05) * .83, 1.70 - s[:, 1] - 0 * s[:, 0]), np.maximum(np.abs(s[:, 0]) - 1.62, np.abs(s[:, 2]) - 1.28)); ro = np.maximum(ro, -((np.abs(s[:, 0]) * .66 + s[:, 1] - 2.78) * .83)); H.add(ro + .03 * (np.abs((s[:, 2] / .36) % 1 - .5) < .08), WOOD, .85); H.add(box(s, [-.75, 2.85, -.3], [.42, 1.1, .42], None, .05), STONE, .4)
    for i, (p, k) in enumerate([((-2.35, .15, -.7), .62), ((-2.7, .1, -2.0), .75), ((1.0, .05, .1), .45), ((3.3, .1, -.5), .5)]): H.add(ball(P, p, [k, k * .7, k * .85]) + chisel(P + i, .5, .16 * k, 70 + i), STONE, .3 + .1 * i)
    return H.out(chisel(P, .4, .018, 66))

def fall_rock(P):
    """The cliff the water came over."""
    H = Heap(P)
    for i, (p, r, lean) in enumerate([((-3.3, 2.2, -2.8), (1.5, 3.1, 1.5), (4, 14, 3)), ((3.35, 1.9, -2.7), (1.5, 2.8, 1.45), (3, -20, -4)), ((-2.0, 3.4, -4.0), (1.4, 3.5, 1.3), (0, 40, 0)), ((2.0, 3.3, -4.0), (1.4, 3.4, 1.3), (0, 10, 0)), ((0, 2.9, -4.7), (2.6, 3.6, 1.1), (0, 0, 0)), ((-4.7, .8, -1.7), (.95, 1.35, .95), (0, 30, 8)), ((4.75, .7, -1.6), (.95, 1.2, .9), (0, 12, -8)), ((-2.9, .4, -1.0), (.7, .65, .55), (6, 50, 0)), ((2.7, .35, -.9), (.75, .60, .55), (0, 20, 5))]):
        H.add(box(P, p, [r[0] * 1.8, r[1] * 1.9, r[2] * 1.8], rot(*lean), .12) + chisel(P * np.array([1, .55, 1], F) + i * 3.1, 1.25, .62 * min(r[0], 1.3), 40 + i, 1.6) + .12, STONE, hashf(i, 4.0), .12)
    return H.out(chisel(P, .5, .06, 49) + .05 * noise(P, 1.2, 4))
def fall_ice(P):
    """And the water itself: it stopped in one night, from the outside in."""
    d = None; rng = np.random.default_rng(4)
    for i in range(15):
        x = -2.05 + i * .293; r = rng.uniform(.17, .34); t = 6.45 - .28 * abs(x) + rng.uniform(-.1, .1); foot = 0.0 if rng.random() < .72 else rng.uniform(1.2, 3.2); z = -2.75 + .22 * np.cos(x * 1.5) + rng.uniform(-.12, .12)
        c = path(P, [[x * .92, t, z - .75], [x * .97, t - .55, z - .12], [x, (t + foot) * .5, z + .10], [x * 1.05, foot, z + .30]], [r * .8, r * 1.15, r, r * (.85 if foot == 0 else .10)], 1, .1); d = c if d is None else smin(d, c, .16)
    for i in range(9): x = [-4.3, -3.9, -3.4, -2.9, -2.6, 2.7, 3.1, 3.7, 4.2][i]; t = [4.3, 4.7, 4.9, 4.6, 4.2, 4.0, 4.5, 4.3, 3.8][i]; L = rng.uniform(.8, 2.1); d = smin(d, path(P, [[x, t, -1.55], [x, t - L * .5, -1.40], [x + .02, t - L, -1.36]], [.24, .13, .02]), .1)
    base = ice(P, [((-1.3, .1, -1.9), (1.0, .62, .8), (0, 20, 5)), ((.1, .15, -1.7), (1.0, .70, .85), (6, 0, -4)), ((1.4, .1, -1.9), (1.0, .60, .8), (0, 30, -7)), ((-.5, .0, -.9), (.8, .35, .55), (0, 10, 0)), ((.9, .0, -1.0), (.7, .32, .5), (0, 44, 0))], 5)[0]; d = smin(d, base, .25)
    return d + .035 * np.sin(P[:, 1] * 3.1 + 5 * noise(P, .7, 7)) + chisel(P * np.array([1, .4, 1], F), .4, .05, 8), 0.0, .5 + .3 * noise(P, [.9, .25, .9], 9)

def crane(P):
    """It has a crate on the hook. Nobody has said where it goes."""
    H = Heap(P); H.add(box(P, [0, .16, -1.2], [2.5, .5, 2.1], None, .06) + .04 * (np.abs((P[:, 0] / .42) % 1 - .5) < .06), WOOD, .3); H.add(beam(P, [0, .1, -1.2], [0, 5.7, -1.2], .46), WOOD, .4); H.add(beam(P, [-1.9, 4.85, -1.2], [3.7, 6.25, -.75], .32), WOOD, .5); H.add(beam(P, [.05, 3.3, -1.2], [2.0, 5.65, -.95], .22), WOOD, .3)
    for s in (-1, 1): H.add(beam(P, [s * 1.05, .35, -1.2], [0, 2.0, -1.2], .20), WOOD, .6)
    q = local(P, [0, 1.45, -.72]); r = np.hypot(q[:, 0], q[:, 1]); a = np.arctan2(q[:, 1], q[:, 0]); H.add(np.maximum(np.abs(r - .72) - .08, np.abs(q[:, 2]) - .09), WOOD, .9); H.add(np.maximum(np.maximum(r - .74, np.abs(np.sin(a * 3)) * r - .07), np.abs(q[:, 2]) - .05), WOOD, .7); H.add(np.maximum(r - .20, np.abs(q[:, 2] + .15) - .35), IRON)
    H.add(box(P, [-1.75, 4.55, -1.2], [.95, .95, .85], rot(0, 0, 14), .06), STONE, .5); H.add(np.maximum(np.hypot(P[:, 0] - 3.55, P[:, 1] - 6.0) - .27, np.abs(P[:, 2] + .55) - .10), IRON); H.add(stick(P, [3.72, 6.0, -.55], [3.72, 3.1, -.55], .045), IRON); H.add(stick(P, [.2, 1.5, -.60], [3.45, 6.2, -.55], .035), IRON)
    c = local(P, [3.72, 2.35, -.55], rot(0, 24, 5)); H.add(crate(c, 1.15), WOOD, .55); H.add(np.minimum(stick(P, [3.72, 3.3, -.55], [3.2, 2.85, -.35], .04), stick(P, [3.72, 3.3, -.55], [4.25, 2.95, -.75], .04)), IRON); return H.out(grain(P, 1, 6))

# --- smaller things ----------------------------------------------------------------------------------------------------------------

def crate(q, s):
    """A box with corner posts and a slanting board on every side. q: from its middle."""
    a = np.abs(q); d = box(q, [0, 0, 0], [s * .90] * 3, None, .03); e = s * .5; bar = np.minimum(np.minimum(np.maximum(np.abs(a[:, 0] - e * .88), np.abs(a[:, 1] - e * .88)), np.maximum(np.abs(a[:, 1] - e * .88), np.abs(a[:, 2] - e * .88))), np.maximum(np.abs(a[:, 0] - e * .88), np.abs(a[:, 2] - e * .88))) - e * .135; d = np.minimum(d, np.maximum(bar, a.max(1) - e - .01))
    for i, j, k in ((0, 1, 2), (2, 1, 0)): d = np.minimum(d, np.maximum(np.maximum(np.abs(q[:, i] - q[:, j]) * .707 - e * .15, np.abs(a[:, k] - e * .92) - e * .06), np.maximum(a[:, i], a[:, j]) - e))
    return d
def barrel(q, s, H):
    """Stands on 0. Staves and two iron hoops, as high as s."""
    r = np.hypot(q[:, 0], q[:, 2]); a = np.arctan2(q[:, 2], q[:, 0]); y = q[:, 1] / s; w = s * (.36 + .10 * np.clip(1 - (2 * y - 1) ** 2, 0, 1)); d = np.maximum(r - w, np.abs(q[:, 1] - s * .5) - s * .5) + .018 * np.exp(-(((a * 2.07) % 1 - .5) / .08) ** 2); d = cut(d, np.maximum(r - w + .08, s * .93 - q[:, 1]), .02); H.add(d, WOOD, .3 + .5 * hashf(np.floor(a * 2.07), 3.0)); H.add(np.maximum(np.abs(r - w) - .035, np.minimum(np.abs(y - .22), np.abs(y - .78)) * s - .055), IRON)

def stock(P, s):
    """Cargo that nobody came for. The first is as wide as a big thing to hide behind, the second as a small one."""
    H = Heap(P)
    if s == 0: barrel(local(P, [-.32, -.03, -.22]), 1.28, H); H.add(crate(local(P, [.50, .36, .30], rot(0, 28)), .78), WOOD, .6); barrel(local(P, [.42, -.03, -.55]), .92, H); coil = local(P, [-.42, .14, .62]); r = np.hypot(coil[:, 0], coil[:, 2]); H.add(np.minimum(np.hypot(r - .30, coil[:, 1]) - .12, np.hypot(r - .25, coil[:, 1] - .20) - .11) + .02 * np.sin(np.arctan2(coil[:, 2], coil[:, 0]) * 18), STONE, .1)
    elif s == 1: H.add(crate(local(P, [-.12, .44, -.06], rot(0, 14)), .96), WOOD, .5); H.add(crate(local(P, [.0, 1.14, -.10], rot(0, 47)), .50), WOOD, .8); barrel(local(P, [.58, -.03, .30]), .62, H)
    elif s == 2: H.add(crate(local(P, [-.75, .50, 0], rot(0, 8)), 1.05), WOOD, .5); H.add(crate(local(P, [.42, .44, .12], rot(0, -12)), .92), WOOD, .7); H.add(crate(local(P, [-.25, 1.38, .0], rot(0, 24)), .82), WOOD, .3); barrel(local(P, [1.35, -.03, .05]), 1.05, H); q = local(P, [-1.65, .42, .15], rot(90, 0, 0)); q = q + np.array([0, .5, 0], F); barrel(q, 1.0, H)
    return H.out(grain(P, 1, 8 + s))
def boat(P):
    """Turned over for the winter."""
    q = local(P, [0, .92, 0], rot(180 - 10, 0, 3)); u, h, w = q[:, 0], q[:, 1], np.abs(q[:, 2]); W = .82 * np.sqrt(np.clip(1 - (u / 2.05) ** 2, 0, 1)); keel = .30 * (u / 2.05) ** 4; s = np.clip((h - keel) / (.98 - keel), 0, 1); half = W * s ** .5; k = s * 5; d = np.maximum((w - half + .05 * (k % 1)) * .7, np.maximum(keel - h, h - .98)); d = cut(d, np.maximum(w - half + .17, .16 - h), .02); H = Heap(P).add(d, WOOD, .3 + .5 * hashf(np.floor(k), 2.0)); H.add(np.maximum(np.abs(w - W) - .06, np.abs(h - .95) - .06) * .8, WOOD, .9); H.add(stick(q, [-1.9, .02, 0], [1.9, .02, 0], .07), WOOD, .1); return H.out(grain(P, 0, 12))
def anchor(P):
    """Too heavy to steal."""
    R = rot(-9, 0, 17); q = local(P, [0, .0, 0], R); H = Heap(P); H.add(beam(q, [0, .1, 0], [0, 2.5, 0], .19), IRON); H.add(np.maximum(np.hypot(np.abs(np.hypot(q[:, 0], q[:, 1] - 1.12) - 1.02), q[:, 2]) - .13, q[:, 1] - .62), IRON)
    for s in (-1, 1): H.add(np.maximum(np.maximum(np.abs(q[:, 2]) - .27 + .5 * np.clip(q[:, 1] - .55, 0, 1), np.abs((q[:, 0] - s * .92) * .85 + s * (q[:, 1] - .65) * .5) - .07), np.abs(q[:, 1] - .72) - .36), IRON)
    H.add(beam(q, [0, 2.12, -.75], [0, 2.12, .75], .15), WOOD); H.add(np.hypot(np.abs(np.hypot(q[:, 0], q[:, 1] - 2.72) - .22), q[:, 2]) - .06, IRON)
    for i in range(5): c = local(P, [.75 + .30 * i, .10 + .02 * i, .35 + .10 * np.sin(i * 2)], rot(90 * (i % 2), 20)); H.add(np.hypot(np.abs(np.hypot(np.clip(np.abs(c[:, 0]) - .10, 0, 9), c[:, 1]) - .11), c[:, 2]) - .045, IRON)
    return H.out(chisel(P, .25, .02, 14))
def pile(P):
    """Three posts bound together, with a cap of snow: one stands on each side where a way leaves."""
    H = Heap(P)
    for i, (x, z, h) in enumerate([(-.20, -.06, 2.05), (.22, -.14, 1.80), (.03, .20, 1.45)]): H.add(np.maximum(stick(P, [x * 1.35, -1.6, z * 1.35], [x, h, z], .23, .20), P[:, 1] - h) + .02 * np.sin(np.arctan2(P[:, 2] - z, P[:, 0] - x) * 9), WOOD, .3 + .2 * i)
    r = np.hypot(P[:, 0], P[:, 2] - .0); y = P[:, 1]; H.add(np.hypot(np.clip(np.abs(r - .43) - .02, 0, 9), np.minimum(np.abs(y - .92), np.abs(y - 1.08)) * 1.0) - .085, STONE, .1); return H.out(grain(P, 1, 21))
def icicles(P, s):
    """What hangs from an edge. 2.6 wide, its top at 0."""
    rng = np.random.default_rng(11 + s); d = np.maximum(stick(P, [-1.25, -.02, 0], [1.25, -.02, 0], .10, .10, .9), P[:, 1] - .04)
    for i in range(10): x = -1.2 + i * .267 + rng.uniform(-.06, .06); L = rng.uniform(.25, .75) + (.65 if i % 4 == s + 1 else 0); d = smin(d, path(P, [[x, 0, 0], [x, -L * .45, .02], [x + .01, -L, .02]], [.125, .075, .012]), .07)
    return d, 0.0, .5
def berg(P, s): return ice(P, [[((0, .2, 0), (.95, .75, .8), (6, 20, 12)), ((.65, .55, .1), (.42, 1.05, .40), (4, 0, -22)), ((-.75, .1, .2), (.55, .45, .5), (0, 40, 10))], [((0, .1, 0), (1.15, .45, .75), (4, 10, -6)), ((-.45, .45, -.1), (.45, .70, .42), (0, 30, 18))]][s], 7 + s)
def lamp(P):
    """Iron and glass. The light is drawn by the game. Hangs from 0."""
    y = P[:, 1]; r = np.hypot(P[:, 0], P[:, 2]); a = np.arctan2(P[:, 2], P[:, 0]); g = (a / (2 * np.pi) * 6) % 1; cage = cut(np.maximum(np.abs(r - .21) - .025, np.abs(y + .55) - .25), np.maximum(np.abs(g - .5) * 1.047 * r - .08, np.abs(y + .55) - .20), .01); d = np.minimum(cage, np.maximum(np.maximum(r - .30 + .9 * np.clip(y + .32, 0, 1), np.abs(y + .22) - .11), -9 - y) * .75); d = np.minimum(d, np.maximum(r - .25, np.abs(y + .83) - .045)); return np.minimum(d, np.minimum(stick(P, [0, -.13, 0], [0, 0, 0], .03), np.hypot(np.abs(np.hypot(P[:, 0], y - .07) - .07), P[:, 2]) - .024)), 0.0, .5, IRON

# --- for the distance --------------------------------------------------------------------------------------------------------------

def floe(P, s=0): d = np.maximum(ball(P, [0, -2.2, 0], [5.6, 2.9, 4.2]) + chisel(P * np.array([1, .6, 1], F), 1.6, 1.15, 14 + s) + .3, P[:, 1] - .10 - .25 * chisel(P, 1.8, .6, 3 + s)); return d
def far_ship(P):
    """One of the others."""
    q = local(P, [0, -.35, 0], rot(8, -28, -7)); u, h, w, keel, top, W, s, half, k, skin = hull(q, .0); H = Heap(P); H.add(np.maximum(np.maximum((w - half) * .72, np.maximum(keel - h, h - top)), -4.6 - u), WOOD, .5); H.add(box(q, [-3.6, 3.6, 0], [2.0, 1.7, 3.0], None, .1), WOOD, .4)
    for x, t in ((.9, 8.6), (-2.1, 7.2), (3.4, 6.6)): H.add(stick(q, [x, 2, 0], [x - .15, t, 0], .24, .14), WOOD, .3); H.add(stick(q, [x - .1, t * .78, -1.7], [x - .1, t * .78, 1.7], .13), WOOD, .3); H.add(box(q, [x + .25, t * .60, 0], [.22, t * .30, 2.9 - .4 * abs(x)], rot(0, 0, 4), .1) + chisel(P, .9, .3, 9), IRON, .8)
    H.add(floe(P), STONE, .6); return H.out()
def far_light(P):
    """Another lighthouse. This one is dark."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; r = np.hypot(x, z); w = (2.4 + .28 * np.clip(-y, 0, 5) - .022 * np.clip(-y, 0, 14) ** 2) * (1 + .2 * noise(P, [.3, .2, .3], 91)); H = Heap(P); H.add(np.maximum((r - w) * .7, np.maximum(y - .1, -12.5 - y)) + (chisel(P * np.array([1, .35, 1], F), 1.5, 1.0, 92) + .2) * np.clip(-y * 2, 0, 1), STONE, .4)
    H.add(np.maximum(r - 1.35 + .07 * y, np.maximum(-.5 - y, y - 6.0)), STONE, .8); H.add(np.maximum(r - 1.5, np.abs(y - 6.0) - .2), STONE, .3); H.add(np.maximum(r - .75, np.abs(y - 6.8) - .7), IRON); H.add(np.maximum(r - 1.2 + .9 * np.clip((y - 7.4) / 1.2, 0, 1), np.maximum(7.4 - y, y - 8.7)), WOOD, .4); return H.out()

T = lambda *a, **k: Thing(*a, **k)
def everything():
    out = [T("ship", ship, [-7.2, -.8, -6.6], [8.4, 8.8, 1.0], .058, 30000), T("ship_ice", ship_ice, [-7.2, -1.0, -6.0], [7.6, 3.2, .8], .07, 5200), T("beacon", beacon, [-3.7, -.8, -4.7], [4.1, 11.1, .9], .052, 17000), T("fall_rock", fall_rock, [-6.2, -.8, -6.3], [6.2, 7.4, .4], .065, 6500), T("fall_ice", fall_ice, [-4.8, -.6, -4.2], [4.8, 6.9, .3], .055, 8500), T("crane", crane, [-2.6, -.3, -2.5], [4.7, 6.8, .3], .042, 6500),
        T("stock0", lambda P: stock(P, 0), [-1.1, -.15, -1.2], [1.2, 1.4, 1.1], .028, 3600), T("stock1", lambda P: stock(P, 1), [-.8, -.15, -.8], [1.1, 1.5, .8], .026, 2400), T("stock2", lambda P: stock(P, 2), [-2.3, -.15, -.9], [2.0, 2.0, 1.0], .034, 4200), T("boat", boat, [-2.4, -.3, -1.2], [2.4, 1.4, 1.2], .034, 2200), T("anchor", anchor, [-1.8, -.3, -1.0], [2.4, 3.2, 1.0], .034, 2200), T("pile", pile, [-.8, -1.7, -.8], [.8, 2.4, .8], .032, 1300),
        T("icicles0", lambda P: icicles(P, 0), [-1.5, -1.6, -.3], [1.5, .15, .3], .026, 750), T("icicles1", lambda P: icicles(P, 1), [-1.5, -1.6, -.3], [1.5, .15, .3], .026, 750), T("berg0", lambda P: berg(P, 0), [-1.8, -.8, -1.3], [1.9, 2.1, 1.3], .045, 800), T("berg1", lambda P: berg(P, 1), [-1.7, -.7, -1.2], [1.7, 1.6, 1.2], .045, 700), T("lamp", lamp, [-.36, -1.0, -.36], [.36, .2, .36], .018, 700),
        T("far_ship", far_ship, [-7.0, -6.2, -5.4], [7.4, 9.4, 5.4], .12, 5600), T("far_light", far_light, [-4.2, -13.2, -4.2], [4.2, 9.2, 4.2], .13, 3800)]
    return out
if __name__ == "__main__": make(everything(), "dock", os.environ.get("KEEP", "/tmp/dock_keep"), sys.argv[1:])
