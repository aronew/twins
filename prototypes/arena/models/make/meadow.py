"""Amber Meadow: somebody kept watch here, and never stopped. A tree has grown up through the watchtower, carried its roof away and holds what is left of the walls together. The lantern still hangs from it.
The path ends at the hollow stump of an even older one; somebody cut a door into it.
Metres: x to the right, y up, z towards you. Every piece stands on 0, 0, 0 with its front near z = 0. meadow.gd puts them together (with rock from land.glb and stones from relic.glb).
    python meadow.py             everything
    python meadow.py tower oak   only what begins like that (the rest is taken from the last time)"""
import sys, os
from sculpt import *
from relic import rough, hashf, courses, masonry
WOOD, IRON, STONE = F(1), F(.5), F(0)

def bark(P, d, s, deep=.05, turns=6.0, at=(0, 0)):
    """Long grooves that wind up a trunk, and a few flat knocks."""
    a = np.arctan2(P[:, 2] - at[1], P[:, 0] - at[0]); return d + deep * np.sin(a * turns + P[:, 1] * 1.6 + 2.2 * noise(P, .7, s)) * (.6 + .4 * noise(P, .5, s + 3)) + chisel(P, .42, .05, s + 1)

def limbs(P, list_, k=.28):
    out = None
    for pts, rads in list_: d = path(P, pts, rads, 1, .3); out = d if out is None else smin(out, d, k)
    return out

# --- the great things --------------------------------------------------------------------------------------------------------------

def tower(P):
    """The watchtower, 4.8 wide, and the tree inside it. The wall is as high as the tree lets it be: more at the back on the left, less in front on the right."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; Z = z + 3.0; w = 2.42 - .035 * np.clip(y, 0, 7); top = 5.3 - .52 * x - .34 * Z + .75 * chisel(P * np.array([1, 0, 1], F), 1.2, .9, 4)
    d = np.maximum(np.maximum(np.abs(x), np.abs(Z)) - w, np.maximum(y - top, -1 - y)); u = np.where(np.abs(x) > np.abs(Z), Z + 20, x); d, n = masonry(P, d, u, y + 1.9, 1.06, 2.15, 21.0, .11, .16, .26)
    b = np.maximum(np.maximum(np.abs(x), np.abs(Z)) - 2.78, np.maximum(y - .62, -1 - y)); jj, nn = courses(u, y * 0 + .5, 1.0, 1.8, 24.0); b = b + np.exp(-(jj / .09) ** 2) * .13 + (nn - .5) * .10; n = np.where(b < d, nn, n); d = np.minimum(d, b)
    ledge = np.maximum(np.maximum(np.abs(x), np.abs(Z)) - 2.72, np.maximum(np.abs(y - 3.55) - .20, y - top + .15)); jj, nn = courses(u, y * 0 + .5, 1.0, 1.5, 25.0); ledge = ledge + np.exp(-(jj / .08) ** 2) * .12; n = np.where(ledge < d, nn, n); d = np.minimum(d, ledge)
    r = np.hypot(x + .2, y - 1.75); a = np.degrees(np.arctan2(y - 1.75, x + .2)); k = np.floor(a / 25.714); f = (a / 25.714) % 1; m = hashf(k, 5.0); j = np.minimum(f, 1 - f) * np.radians(25.714) * r; ring = np.maximum(np.maximum(.86 - r, r - 1.42 - np.where(k == 3, .18, 0) - (m - .5) * .12), np.maximum(1.7 - y, np.abs(Z - 2.2) - .52)) + np.exp(-(j / .08) ** 2) * .13; n = np.where(ring < d, m, n); d = np.minimum(d, ring)
    door = np.where(y < 1.75, np.abs(x + .2) - .86, r - .86); d = cut(d, np.maximum(door, np.maximum(1.0 - Z, .05 - y)), .04); win = np.where(y < 4.65, np.abs(x + 1.15) - .36, np.hypot(x + 1.15, y - 4.65) - .36); d = cut(d, np.maximum(win, np.maximum(4.05 - y, 1.0 - Z)), .04); d = cut(d, np.maximum(np.maximum(np.abs(x), np.abs(Z)) - 1.75, 3.0 - y), .05); d = rough(P, d, .07, .013, 27, 1.05)
    T = limbs(P, [([[0, -.6, -3.0], [.15, 3.0, -3.0], [.55, 6.0, -2.8], [1.5, 8.5, -2.9]], [1.65, 1.42, 1.22, .86]), ([[.5, 5.7, -2.8], [-1.7, 7.2, -2.2], [-4.1, 8.0, -1.9]], [.80, .52, .24]), ([[1.2, 7.7, -2.9], [3.2, 8.8, -2.6], [5.0, 9.1, -2.3]], [.66, .44, .20]), ([[1.3, 8.2, -2.9], [.9, 9.8, -3.9], [.4, 11.1, -4.3]], [.70, .46, .22]), ([[1.45, 8.2, -2.9], [2.1, 9.5, -1.5], [2.3, 10.2, -.3]], [.56, .38, .18]), ([[.3, 2.7, -3.0], [2.7, 3.5, -2.1], [4.2, 5.0, -1.6]], [.74, .50, .22])], .5)
    R = limbs(P, [([[1.0, 5.6, -2.3], [2.45, 4.3, -.75], [2.75, 1.9, -.35], [3.5, -.05, .45]], [.42, .34, .27, .15]), ([[-.8, 6.9, -2.4], [-2.1, 6.9, -.95], [-2.65, 4.1, -.45], [-2.85, 1.4, -.30], [-3.9, -.05, .6]], [.44, .36, .29, .24, .13]), ([[0, 1.3, -2.4], [.05, .62, -.7], [.85, .12, .75]], [.46, .32, .15]), ([[-.3, 1.1, -2.4], [-.65, .45, -.5], [-1.7, .05, .55]], [.40, .27, .13]), ([[.9, 5.0, -2.6], [2.7, 4.4, -2.2], [2.95, 2.2, -2.9], [3.7, 0, -3.3]], [.44, .33, .27, .15]), ([[-.9, 5.6, -3.2], [-2.6, 5.2, -3.4], [-2.95, 2.4, -3.2], [-3.9, 0, -2.6]], [.44, .33, .27, .15]), ([[1.7, 4.6, -1.1], [1.25, 3.0, -.42], [1.55, 1.0, -.25], [1.3, .05, .35]], [.24, .20, .16, .09])], .16)
    T = smin(bark(P, T, 3, .075, 7.0, (.3, -2.95)), bark(P, R, 5, .03, 5.0), .22); return np.minimum(d, T), 0.0, np.where(T < d, .5 + .2 * noise(P, .5, 6), n), np.where(T < d, WOOD, STONE)

def stump(P):
    """What is left of the oldest tree, hollow, as wide as a house, with a door cut into it, three steps and a round window."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; Z = z + 3.4; a = np.arctan2(Z, x); r = np.hypot(x, Z); wide = 2.95 + 1.05 * np.exp(-np.clip(y + .1, 0, 9) / .85) * (.62 + .38 * np.sin(a * 5 + .6)) + .10 * np.sin(a * 5 + .6); top = 4.7 + 1.5 * np.sin(a + 2.6) + .55 * np.sin(a * 5 + 1) + .5 * chisel(P * np.array([1, 0, 1], F), .8, .8, 6)
    d = np.maximum((r - wide) * .86, np.maximum((y - top) * .75, -1 - y)); d = bark(P, d, 11, .10, 15.0, (0, -3.4)); d = cut(d, np.maximum(r - 2.30 + .10 * np.sin(a * 9), .72 - y), .08)
    for i, (b, long) in enumerate([(.25, 2.2), (2.95, 2.3), (.85, 1.5), (2.25, 1.6), (-.6, 1.6), (3.9, 1.7)]): c, s = np.cos(b), np.sin(b); d = smin(d, path(P, [[c * 2.6, 1.1, -3.4 + s * 2.6], [c * 3.6, .38, -3.4 + s * 3.5], [c * (3.4 + long), -.10, -3.4 + s * (3.4 + long * .8)]], [.62, .42, .16], 1, .2) + .03 * np.sin(b * 9 + x * 5), .3)
    hole = np.where(y < 2.35, np.abs(x) - .98, np.hypot(x, y - 2.35) - .98); d = cut(d, np.maximum(hole, np.maximum(-Z, .70 - y)), .05); win = np.hypot(P @ np.array([.80, 0, -.60], F) - 1.98 * 0 - (1.72 * .80 + 1.2 * .60 * 0 + 2.04), y - 3.0) - .36; d = cut(d, np.maximum(win, -Z + .2), .04)
    frame = np.maximum(np.maximum(np.where(y < 2.35, np.abs(x) - 1.26, np.hypot(x, y - 2.35) - 1.26), .02 - hole), np.maximum(np.abs(Z - 2.95) - .34, .5 - y)); frame = frame + chisel(P, .5, .06, 14); num = np.where(frame < d, .75, .5 + .2 * noise(P, .6, 15)); stuff = np.where(frame < d, STONE, WOOD); d = np.minimum(d, frame)
    for k in range(3): j, m = courses(x + k, y * 0 + .5, 1.0, 1.5, 30.0 + k); b = box(P, [0, .24 * (k + 1) - .42, .42 - .52 * k], [2.9 - .26 * k, .84, 1.5], None, .08) + np.exp(-(j / .07) ** 2) * .10; num = np.where(b < d, m, num); stuff = np.where(b < d, STONE, stuff); d = np.minimum(d, b)
    for p, rr in [((-2.95, 2.3, -2.2), .80), ((-3.05, 3.05, -2.7), .62), ((-2.55, 1.65, -1.55), .55)]: q = local(P, p, rot(0, 0, 8)); m = np.maximum(np.linalg.norm(q * np.array([1, 2.6, 1], F), axis=1) - rr, -.06 - q[:, 1]) * .5; stuff = np.where(m < d, STONE, stuff); num = np.where(m < d, .9, num); d = np.minimum(d, m)
    return d + chisel(P, .30, .03, 17), 0.0, num, stuff

def spring(P):
    """Where the stream begins: rocks as big as carts, grown over, and a cleft that the water has worn."""
    d = np.full(len(P), 9.0, F); n = np.zeros(len(P), F)
    for i, (p, k) in enumerate([((-2.7, 1.1, -2.2), (2.1, 1.9, 1.7)), ((2.75, .9, -2.0), (2.0, 1.6, 1.5)), ((-1.5, 3.0, -3.3), (1.9, 1.8, 1.6)), ((1.75, 2.7, -3.2), (1.7, 1.7, 1.5)), ((.1, 3.7, -4.1), (2.3, 1.7, 1.3)), ((-4.3, .3, -1.1), (1.0, .85, .9)), ((4.35, .3, -.9), (.95, .8, .85)), ((-1.55, .25, -.35), (.85, .60, .65)), ((1.75, .2, -.25), (.80, .55, .62))]):
        q = P + i * 7.7; m = min(k); b = np.maximum(ball(P, p, [k[0] * 1.12, k[1] * 1.12, k[2] * 1.12]), box(P, p, [k[0] * 1.75, k[1] * 1.62, k[2] * 1.75], rot(9 * np.sin(i * 2.1), 37 * i, 8 * np.cos(i * 3.3)), .10 * m)); b = b + chisel(q, 1.15 * m, .34 * m, 60 + i, 1.5) + .05 * noise(q, 1.1, 5); n = np.where(b < d, hashf(i, 8.0), n); d = smin(d, b, .10)
    d = cut(d, np.maximum(np.abs(P[:, 0] - .15 - .12 * noise(P, .8, 3)) - .62, np.maximum(4.45 - P[:, 1], -3.6 - P[:, 2]) * 1.0), .12); return d + chisel(P, .5, .05, 71), 0.0, n

def watch(P):
    """A small round lookout. Half of it has slid down the hill long ago."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; Z = z + 2.1; a = np.arctan2(Z, x); r = np.hypot(x, Z); top = 4.6 - 1.05 * x + .8 * chisel(P * np.array([1, 0, 1], F), .9, .8, 3); w = 1.75 - .04 * np.clip(y, 0, 8) + .16 * (np.abs(y - 3.7) < .20); d = np.maximum(r - w, np.maximum((y - top) * .8, -1 - y)); d, n = masonry(P, d, a * 1.75 + 8, y + 1.7, .98, 1.7, 41.0, .10, .15, .26); d = cut(d, np.maximum(r - 1.12, 1.9 - y), .05)
    door = np.where(y < 1.5, np.abs(x + .1) - .62, np.hypot(x + .1, y - 1.5) - .62); d = cut(d, np.maximum(door, np.maximum(.2 - Z, .02 - y)), .04); win = np.where(y < 4.0, np.abs(x + .75) - .26, np.hypot(x + .75, y - 4.0) - .26); d = cut(d, np.maximum(win, np.maximum(3.3 - y, .2 - Z)), .04); b = np.maximum(r - 2.05, np.maximum(y - .42, -1 - y)); b = b + .05 * np.sign(np.sin(a * 9)); n = np.where(b < d, .4, n); d = np.minimum(d, b); d = rough(P, d, .06, .012, 45, .95)
    B = np.minimum(stick(P, [-1.9, 3.1, -2.4], [1.5, 3.3, -1.2], .12), stick(P, [-1.2, 5.0, -3.0], [-1.5, 5.6, -.3], .12)); R = limbs(P, [([[1.2, 3.2, -2.0], [1.75, 2.2, -.95], [1.5, .9, -.45], [2.2, 0, .1]], [.22, .19, .15, .08]), ([[-1.6, 4.4, -1.8], [-1.75, 2.6, -1.0], [-1.95, 1.0, -.7], [-2.6, 0, -.1]], [.20, .17, .14, .08])], .1); T = np.minimum(B + .02 * np.sin(P[:, 0] * 9), bark(P, R, 9, .02, 4.0)); return np.minimum(d, T), 0.0, n, np.where(T < d, WOOD, STONE)

# --- smaller things ----------------------------------------------------------------------------------------------------------------

def oak(P, s):
    """Old, thick and gnarled: it had all the time in the world."""
    m = [[([[0, -.7, 0], [-.10, 1.4, 0], [.20, 3.0, .05], [.05, 4.2, 0]], [.85, .58, .48, .32]), ([[.1, 2.7, 0], [-1.3, 3.7, .3], [-2.3, 4.2, .4]], [.36, .24, .12]), ([[.1, 3.0, 0], [1.5, 3.8, -.1], [2.4, 4.6, -.2]], [.36, .25, .12]), ([[.0, 3.6, 0], [-.2, 4.9, -.7]], [.28, .13])], [([[0, -.7, 0], [.25, 1.2, .1], [-.15, 2.6, .05], [.35, 4.1, 0]], [.90, .60, .46, .30]), ([[-.1, 2.3, 0], [1.2, 3.1, .5], [2.2, 3.7, .7]], [.34, .22, .11]), ([[-.1, 2.8, 0], [-1.5, 3.6, -.2], [-2.3, 4.5, -.2]], [.34, .24, .12]), ([[.2, 3.6, 0], [.7, 5.0, -.5]], [.26, .12])]][s]; d = limbs(P, m, .3)
    for i in range(7): a = i * .9 + s; d = smin(d, path(P, [[0, .45, 0], [np.cos(a) * .95, .06, np.sin(a) * .95], [np.cos(a + .35) * (1.7 + .2 * (i % 2)), -.38, np.sin(a + .35) * (1.7 + .2 * (i % 2))]], [.36, .22, .06], 1, .1), .24)
    return bark(P, d, 20 + s, .05, 6.0), 0.0, .5, WOOD

def stool(P, s):
    """A tree somebody cut: rings on top, roots all round. As high as your belt."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; a = np.arctan2(z, x); r = np.hypot(x, z); w = [.74, .60][s] + .30 * np.exp(-np.clip(y, 0, 9) / .28) * (.6 + .4 * np.sin(a * 5 + s)); h = [1.05, .80][s] + .08 * x; d = np.maximum((r - w) * .85, np.maximum(y - h, -.5 - y)); d = d + .03 * np.sin(a * 13 + y * 2) * (y < h - .08); d = d + .018 * np.sin(r * 30) * (y > h - .12); m = np.linalg.norm(local(P, [w.mean() * .86, .48, .42]) * np.array([1, 2.2, 1], F), axis=1) - .26; m = np.maximum(m, .44 - y) * .6
    return np.minimum(d, m) + chisel(P, .35, .035, 31 + s), 0.0, .5, np.where(m < d, STONE, WOOD)

def log(P):
    """It came down in a storm and has been lying here since. Hollow at one end."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; q = local(P, [0, .48, 0], rot(0, 0, 3)); r = np.hypot(q[:, 1], q[:, 2]); w = .56 - .05 * q[:, 0] * .5; a = np.arctan2(q[:, 2], q[:, 1]); d = np.maximum(r - w, np.abs(q[:, 0]) - 1.75 + .16 * np.sin(a * 4)) + .035 * np.sin(a * 11 + q[:, 0]) ; d = cut(d, np.maximum(r - .36, q[:, 0] + .7), .04); d = smin(d, stick(P, [.5, .7, 0], [.95, 1.45, .25], .17, .11), .12); stuff = np.full(len(P), 1.0, F)
    for p, k in [((-.5, 1.02, .05), .24), ((-.1, 1.02, .18), .17), ((-.85, .96, -.1), .16)]: m = np.linalg.norm(local(P, p) * np.array([1, 1.9, 1], F), axis=1) - k; m = np.maximum(m, p[1] - .02 - y) * .6; stuff = np.where(m < d, STONE, stuff); d = np.minimum(d, m)
    return d + chisel(P, .4, .04, 37), 0.0, .5, stuff

def fence(P, s):
    """Two posts and two rails, bound with rope. One of them has had enough."""
    d = np.minimum(stick(P, [-1.45, -.4, 0], [-1.52, 1.25, .03], .12, .10), stick(P, [1.45, -.4, 0], [1.40 + .16 * s, 1.15, -.05], .12, .10)); a = [[-1.95, .92, .10], [1.95, .86, .08]]; b = [[-1.9, .48, .12], [1.9, .42, .10]] if s == 0 else [[-1.6, .50, .12], [.75, -.02, .35]]; d = np.minimum(d, np.minimum(stick(P, *a, .085, .07), stick(P, *b, .08, .07)))
    d = d + .015 * np.sin(P[:, 0] * 7 + P[:, 1] * 9) + chisel(P, .3, .03, 33 + s); rope = np.minimum(ball(P, [-1.50, .90, .05], [.20, .11, .19]), ball(P, [1.44, .86, .03], [.20, .11, .19])); return np.minimum(d, rope), 0.0, .5, np.where(rope < d, STONE, WOOD)

def drywall(P, s):
    """Field stones, laid without mortar by somebody with patience. 3.8 wide."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; top = [1.05, .95][s] + .10 * np.sin(x * 1.7 + s) - ([0, .9][s] * np.clip((x - .2) / 1.6, 0, 1)); d = np.maximum(np.maximum(np.abs(x) - 1.92, np.abs(z) - .46 + .10 * np.clip(y, 0, 2)), np.maximum(y - top, -.5 - y)); u = np.where(np.abs(x) > 1.85, z + 9, x); d, n = masonry(P + np.stack([0 * x, .10 * noise(P, 1.1, s), 0 * x], 1), d, u, y + 2.0, .37, .86, 51.0 + s, .08, .13, .24)
    for i in range(5): px = -1.5 + i * .74; b = box(P, [px, float(np.interp(px, [-2, .2, 1.8], [1.1, 1.1, 1.05 if s == 0 else .15])), 0], [.62, .22, .88], rot(4 * np.sin(i * 3), 10 * np.sin(i * 5), 6 * np.sin(i * 2)), .07); n = np.where(b < d, hashf(i, 6.0 + s), n); d = np.minimum(d, b)
    return rough(P, d, .05, .012, 53 + s, .5), 0.0, n

def cap(P, s):
    """Mushrooms, in families."""
    d = np.full(len(P), 9.0, F); n = np.zeros(len(P), F)
    for p, h, r in [[((0, 0, 0), 1.25, .74), ((.85, 0, .25), .72, .44), ((-.62, 0, .45), .48, .32)], [((0, 0, 0), .80, .56), ((-.62, 0, .12), 1.05, .50), ((.45, 0, .42), .42, .28)]][s]:
        q = local(P, [p[0] + .06, h, p[2]], rot(5, 0, -6)); c = np.linalg.norm(q * np.array([1, 1.65, 1], F), axis=1) - r; c = np.maximum(c, -.05 - q[:, 1] - .10 * np.hypot(q[:, 0], q[:, 2]) / r) * .62; st = stick(P, [p[0], -.2, p[2]], [p[0] + .04, h, p[2]], r * .30, r * .20); n = np.where(np.minimum(c, st) < d, np.where(c < st, .1, .95), n); d = np.minimum(d, np.minimum(c, st))
    return d + chisel(P, .3, .015, 61 + s), 0.0, n, np.where(n > .9, IRON, STONE)

def lantern(P):
    """Iron, with a roof. The light inside is drawn by the game."""
    q = P.copy(); d = np.maximum(np.abs(np.maximum(np.abs(q[:, 0]), np.abs(q[:, 2])) - .20) - .035, np.abs(q[:, 1] + .62) - .26); d = np.maximum(d, -(np.maximum(np.minimum(np.abs(q[:, 0]), np.abs(q[:, 2])) - .13, np.abs(q[:, 1] + .62) - .20))); r = np.maximum(np.abs(q[:, 0]), np.abs(q[:, 2])); roof = np.maximum(r - .30 - (q[:, 1] + .30) * -.0 + np.clip(q[:, 1] + .36, 0, 1) * 1.1, np.abs(q[:, 1] + .24) - .12) * .7; base = box(P, [0, -.90, 0], [.52, .08, .52], None, .02); hook = np.minimum(stick(P, [0, -.14, 0], [0, .0, 0], .03), np.abs(np.hypot(q[:, 0], q[:, 1] - .07) - .07) * 1.0 + np.abs(q[:, 2]) * .9 - .028); return np.minimum(np.minimum(d, roof), np.minimum(base, hook)), 0.0, .5, IRON

# --- for the distance --------------------------------------------------------------------------------------------------------------

def far_tree(P):
    """An island with one tree on it, as big as a village."""
    base = ball(P, [0, -3.6, 0], [5.2, 3.9, 4.0]) + chisel(P * np.array([1, .5, 1], F), 1.7, 1.25, 14) + .35; base = np.maximum(base, P[:, 1] - .15 * noise(P, .5, 2)); T = limbs(P, [([[0, -.5, 0], [.1, 2.6, 0], [.8, 5.0, 0]], [1.15, .80, .5]), ([[.2, 3.0, 0], [-1.7, 4.8, .2]], [.5, .25]), ([[.6, 4.0, 0], [2.6, 5.3, 0]], [.45, .22])], .4)
    c = None
    for i, (p, k) in enumerate([((-2.3, 5.6, .2), (2.1, 1.3, 1.8)), ((.9, 7.0, -.2), (2.7, 1.7, 2.2)), ((3.2, 5.9, .3), (2.0, 1.25, 1.7)), ((.2, 5.4, 1.4), (1.7, 1.0, 1.3))]): b = np.maximum(ball(P, p, k) + chisel(P + i, .75, .34, 70 + i), p[1] - .55 - P[:, 1]); c = b if c is None else np.minimum(c, b)
    d = np.minimum(np.minimum(base, T), c); return d, 0.0, np.where(c < np.minimum(base, T), .95, .4), np.where(T < np.minimum(base, c), WOOD, STONE)

def far_tower(P):
    """Another watchtower, on a needle of rock."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; r = np.hypot(x, z); w = (2.5 + .30 * np.clip(-y, 0, 5) - .022 * np.clip(-y, 0, 14) ** 2) * (1 + .20 * noise(P, [.3, .2, .3], 91)); d = np.maximum((r - w) * .7, np.maximum(y - .1, -13 - y)) + (chisel(P * np.array([1, .35, 1], F), 1.5, 1.0, 92) + .2) * np.clip(-y * 2, 0, 1); q = np.maximum(np.maximum(np.abs(x), np.abs(z)) - 1.45 + .03 * y - .22 * (np.abs(y - 4.2) < .25), np.maximum(-.5 - y, y - 6.2 + .5 * x - .8 * chisel(P * np.array([1, 0, 1], F), .9, .8, 5)))
    q, n = masonry(P, q, np.where(np.abs(x) > np.abs(z), z, x), y, 1.3, 1.9, 95.0, .12, .2, .26); q = cut(q, np.maximum(np.maximum(np.abs(x) - .4, np.abs(y - 3.0) - .6), .3 - z), .05); return np.minimum(d, q), 0.0, np.where(q < d, n, .4)

T = lambda *a, **k: Thing(*a, **k)
def everything():
    out = [T("tower", tower, [-4.7, -.8, -5.4], [5.6, 11.8, 1.3], .058, 25000), T("hollow", stump, [-6.2, -.7, -7.2], [6.2, 7.6, 1.6], .058, 17000), T("spring", spring, [-5.6, -.8, -5.7], [5.6, 5.8, .8], .06, 6500), T("watch", watch, [-3.0, -.6, -4.4], [2.7, 7.6, .6], .05, 9000),
        T("oak0", lambda P: oak(P, 0), [-2.9, -.8, -2.3], [2.9, 5.3, 2.3], .05, 3000), T("oak1", lambda P: oak(P, 1), [-2.9, -.8, -2.3], [2.9, 5.4, 2.3], .05, 3000), T("stool0", lambda P: stool(P, 0), [-1.3, -.3, -1.3], [1.3, 1.4, 1.3], .036, 1700), T("stool1", lambda P: stool(P, 1), [-1.2, -.3, -1.2], [1.2, 1.2, 1.2], .034, 1400), T("log", log, [-2.1, -.3, -.9], [2.1, 1.7, .9], .04, 2200),
        T("fence0", lambda P: fence(P, 0), [-2.2, -.3, -.4], [2.2, 1.5, .5], .03, 900), T("fence1", lambda P: fence(P, 1), [-2.2, -.3, -.4], [2.2, 1.5, .6], .03, 900), T("dry0", lambda P: drywall(P, 0), [-2.2, -.4, -.8], [2.2, 1.5, .8], .035, 2300), T("dry1", lambda P: drywall(P, 1), [-2.2, -.4, -.8], [2.2, 1.5, .8], .035, 2100),
        T("cap0", lambda P: cap(P, 0), [-1.2, -.1, -.9], [1.5, 1.9, 1.0], .034, 1100), T("cap1", lambda P: cap(P, 1), [-1.3, -.1, -.7], [.9, 1.6, .9], .034, 1000), T("lantern", lantern, [-.36, -1.0, -.36], [.36, .2, .36], .018, 700), T("far_tree", far_tree, [-6.2, -8.4, -5.2], [6.2, 9.2, 5.2], .12, 5200), T("far_tower", far_tower, [-4.2, -13.4, -4.2], [4.2, 8.0, 4.2], .13, 4200)]
    return out
if __name__ == "__main__": make(everything(), "meadow", os.environ.get("KEEP", "/tmp/meadow_keep"), sys.argv[1:])
