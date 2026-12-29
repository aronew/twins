"""Where Tempest waits: the cradle it was held in. Six great ribs of bronze bent over a bed of stone, and chains as thick as a leg ran from them to four posts round the floor.
Then something pulled from above. The ribs on the right are snapped or bent outwards, and the ends of the chains hang in the air and point to where it pulled.
The ribs have the same spines, collars and claws as the beast: whoever built the one built the other.
Metres: x to the right, y up, z towards you. cradle.gd puts the pieces together (with rock from land.glb, cut blocks from works.glb and columns from relic.glb).
    python cradle.py            everything
    python cradle.py rib post   only what begins like that (the rest is taken from the last time)"""
import sys, os
from sculpt import *
from relic import rough, hashf, courses, masonry
IRON, STONE = F(.5), F(0)

# --- the ribs ----------------------------------------------------------------------------------------------------------------------
MID = np.array([4.05, 2.75], F); RAD = 4.75; ROOT = 214.0   # a rib is a piece of a circle in the x-y plane. It starts at 0, 0 and leans over to the right
def rib(P, end, start=ROOT, tip=True, broken=0):
    """From start to end, in degrees round MID. Rectangular, thinner towards the top, a collar every step and a spine on the back of every collar."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; r = np.hypot(x - MID[0], y - MID[1]); a = np.degrees(np.arctan2(y - MID[1], x - MID[0])); a = np.where(a < -90, a + 360, a); go = np.radians(ROOT - a) * RAD; last = np.radians(ROOT - end) * RAD; first = np.radians(ROOT - start) * RAD; k = np.clip(go / 9.6, 0, 1)
    w = .56 - .24 * k; t = .50 - .20 * k; q = np.abs(r - RAD); over = np.maximum(first - go, go - last)
    if broken: over = over + .34 * noise(P, 2.6, 5) + .30 * np.sin((r - RAD) * 9 + z * 5) * .5
    d = smax(smax(q - w, np.abs(z) - t, .12), over, .05); d = cut(d, np.maximum(np.abs(q - w * .02) - w * .42, .0) - .0 + np.where(np.abs(z) > t - .10, 0, 9), .03)   # a sunken field along both sides
    step = 1.38; c = np.abs(((go - .55) / step) % 1 - .5) * step; col = smax(smax(q - w - .13, np.abs(z) - t - .11, .10), np.maximum((step * .5 - c) - .20, over + .06), .04); d = np.minimum(d, col)
    n = np.floor((go - .55) / step + .5); m = go - n * step - .55; h = np.where(n % 2 == 0, .95, .62) * (1 - .45 * k); s = (r - RAD - w) / h; lean = m - .42 * np.clip(s, 0, 1) ** 1.5; spine = np.maximum(np.maximum(np.abs(lean) - .30 * np.clip(1 - s, 0, 1), np.abs(z) - .13 - .10 * np.clip(1 - s, 0, 1)), np.maximum(-.1 - s * h, (s - 1) * h)); spine = np.maximum(spine, over + .25); d = np.minimum(d, spine * .75)
    for side in (-1, 1): bolt = np.sqrt((step * .5 - c) ** 2 + (r - RAD) ** 2 + (z - side * (t + .13)) ** 2) - .10; d = np.minimum(d, np.maximum(bolt, over + .2))
    if tip:   # it ends in three claws that held the beast down
        e = np.radians(end); p = np.array([MID[0] + np.cos(e) * RAD, MID[1] + np.sin(e) * RAD, 0], F); f = np.array([np.sin(e), -np.cos(e), 0], F); inn = np.array([-np.cos(e), -np.sin(e), 0], F); d = np.minimum(d, box(P, p + f * .10, [.95, .95, 1.10], rot(0, 0, end), .12))
        for side in (-1, 0, 1): o = np.array([0, 0, side * .42], F); a0 = p + o + f * .3; b0 = p + o * 1.35 + f * 1.05 + inn * .25; c0 = p + o * 1.15 + f * 1.30 + inn * 1.15; d = np.minimum(d, path(P, [a0, b0, c0], [.24, .19, .03], 1, .05))
    return d + chisel(P, .8, .035, 7) + chisel(P, .24, .012, 8), 0.0, .5 + .30 * noise(P, [.55, .55, .55], 3), IRON

# --- the bed -----------------------------------------------------------------------------------------------------------------------
def bed(P):
    """Three broad steps up to a stone bed, worn hollow by what lay in it, with three sockets for the ribs on each side. The back is a low wall, cracked down the middle."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; d = np.full(len(P), 9.0, F); num = np.full(len(P), .5, F); stuff = np.zeros(len(P), F)
    def add(b, n, m=0.0):
        nonlocal d, num, stuff; w = b < d; num = np.where(w, n, num); stuff = np.where(w, m, stuff); d = np.minimum(d, b)
    for k in range(3):
        top = .36 * (k + 1); fz = .55 - .82 * k; half = 4.35 - .12 * k + .10 * hashf(k, 2.0); j, n = courses(x + k * 1.3, x * 0 + .5, 1.0, 2.6, 9.0 + k); add(np.maximum(np.maximum(np.abs(x) - half, np.maximum(z - fz - (n - .5) * .16, -7.0 - z)), np.maximum(y - top - (n - .5) * .07, -.9 - y)) + np.exp(-(j / .08) ** 2) * .12, n)
    d = cut(d, ball(P, [0, 2.15, -3.9], [3.3, 1.55, 2.5]) + chisel(P, .6, .12, 6), .10)
    for s in (-1, 1):
        for i, (pz, h) in enumerate([(-.95, 1.55), (-3.15, 1.85), (-5.35, 2.2)]):
            c = [s * 5.15, h * .5 - .35, pz]; b, n = masonry(P, box(P, c, [2.1, h + .7, 1.95], rot(0, s * (4 - 3 * i), 0), .11), z + 9 * s, y + 2, 1.15, 2.6, 40.0 + i + 5 * s, .11, .13, .16); add(b, n); add(box(P, [s * 5.15, h + .06, pz], [1.72, .34, 1.62], rot(0, s * (4 - 3 * i), 0), .09), F(.5), IRON)
    b, n = masonry(P, box(P, [0, 1.35, -6.75], [8.3, 3.5, 1.3], None, .08), x + .7, y + 1.2, 1.25, 2.4, 60.0, .12, .16, .24); b = cut(b, np.abs(x - .55 - .35 * noise(P, [0, 1.1, 0], 4) - .10 * y) - .10 - .10 * np.clip(y, 0, 3), .04); b = cut(b, ball(P, [2.3, 3.4, -6.7], [2.2, 1.0, 1.9]) + chisel(P, .6, .4, 9), .05); add(b, n)
    r = np.hypot(x, z + 3.9); add(np.maximum(np.abs(r - 1.55) - .20, np.abs(y - .74) - .13), F(.6), IRON); add(np.maximum(r - .55, np.abs(y - .72) - .16), F(.4), IRON)   # what its core sat over
    return rough(P, d, .07, .012, 29, 1.2) if False else d + chisel(P, 1.2, .07, 29) * (stuff < .2) + chisel(P, .45, .012, 38), 0.0, num, stuff

# --- chains and posts --------------------------------------------------------------------------------------------------------------
def link(P):
    """One link, 1.15 long, lying along x."""
    q = P.copy(); q[:, 0] = q[:, 0] - np.clip(q[:, 0], -.30, .30); r = np.hypot(q[:, 0], q[:, 1]); d = np.hypot(r - .245, P[:, 2] * .95) - .105; return d + chisel(P, .3, .012, 3), 0.0, .5, IRON
def open_link(P):
    """The last one: torn open."""
    d = link(P)[0]; return cut(d, ball(P, [.36, .30, 0], [.27, .24, .4]) + chisel(P, .15, .08, 5), .02), 0.0, .5, IRON

def post(P, gone=False):
    """A stone foot, two bars of bronze and a hook bent over them like a horn. A crystal hangs in between; the game draws it."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; b, n = masonry(P, box(P, [0, .32, 0], [2.35, 1.30, 1.70], None, .10), x + z * .3, y + 1.0, .80, 1.7, 21.0, .09, .10, .14); d = b; num = n; stuff = np.zeros(len(P), F)
    def add(b, m=.5, s=IRON):
        nonlocal d, num, stuff; w = b < d; num = np.where(w, F(m), num); stuff = np.where(w, s, stuff); d = np.minimum(d, b)
    M = P.copy(); M[:, 0] = np.abs(x)
    add(box(M, [.74, 1.18, 0], [.62, .60, .92], None, .08), .7); add(box(M, [.74, 2.25, 0], [.40, 2.5, .62], None, .07), .4); add(cut(box(M, [.74, 2.25, 0], [.52, 1.5, .70], None, .05), box(M, [.74, 2.25, .36], [.24, 1.1, .3], None, .04), .02), .5); add(box(M, [.74, 3.28, 0], [.62, .46, .92], None, .08), .7)
    c = np.array([.0, 3.30], F); r = np.hypot(x - c[0], y - c[1]); a = np.degrees(np.arctan2(y - c[1], x - c[0])); w = .22 + .05 * np.cos(np.radians(a - 90)); add(np.maximum(np.maximum(np.abs(r - .76) - w, np.abs(z) - .34), 3.2 - y), .5)   # the arch
    add(path(P, [[.70, 3.75, 0], [.98, 4.62, 0], [.62, 5.45, 0], [-.10, 5.80, 0]], [.36, .33, .24, .05], .82, .10), .45); add(path(P, [[-.80, 3.7, 0], [-1.22, 4.15, 0], [-1.18, 4.62, 0]], [.27, .20, .04], .8, .08), .45)   # the horn and a short one
    add(box(P, [0, 4.02, 0], [.66, .62, .86], rot(0, 0, 45), .08), .75); add(ball(P, [0, 4.02, .42], .17), .8)
    if gone: d = smax(d, plane(P, [0, 2.7, 0], [.55, .80, .2]) + chisel(P, .5, .35, 8), .04)
    return d + chisel(P, .9, .055, 5) * (stuff < .2) + chisel(P, .30, .012, 6), 0.0, num, stuff

def cap(P):
    """What broke off a post: the hook, on its own."""
    d, f, n, s = post(P + np.array([0, 4.1, 0], F)); return smax(d, -(plane(P, [0, -1.35, 0], [.55, .80, .2]) + chisel(P, .5, .35, 8)), .04), f, n, s

def clawed(P):
    """A block of the rim it held on to: four grooves, deep where they begin."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; d = box(P, [0, .10, 0], [2.3, .95, 1.25], rot(0, 3, 0), .12); d = rough(P, d, .10, .012, 61, .9)
    for i in range(4): u = x + .62 - i * .40 + .10 * z; w = .125 * np.clip((z + .95) / .7, 0, 1); d = cut(d, np.maximum(np.hypot(u, (y - .60) * .75) - w, -.72 - z), .04)
    return d, 0.0, .55, STONE

T = lambda *a, **k: Thing(*a, **k)
def everything():
    return [T("rib0", lambda P: rib(P, 82), [-2.6, -.6, -1.0], [7.2, 9.4, 1.0], .05, 5200), T("rib1", lambda P: rib(P, 141, tip=False, broken=1), [-2.6, -.6, -1.0], [3.4, 7.0, 1.0], .05, 3000), T("rib2", lambda P: rib(P, 82, 136, True, 1), [-1.6, 4.4, -1.0], [7.2, 9.4, 1.0], .05, 3000),
        T("bed", bed, [-6.8, -.8, -7.8], [6.8, 3.6, 1.2], .055, 15000), T("link", link, [-.75, -.5, -.25], [.75, .5, .25], .03, 300), T("open_link", open_link, [-.75, -.5, -.25], [.75, .5, .25], .03, 300),
        T("post0", post, [-1.6, -.6, -1.2], [1.6, 6.1, 1.2], .04, 4200), T("post1", lambda P: post(P, True), [-1.6, -.6, -1.2], [1.6, 4.4, 1.2], .04, 2600), T("clawed", clawed, [-1.5, -.6, -1.0], [1.5, .9, 1.0], .035, 1200), T("cap", cap, [-1.6, -2.2, -1.2], [1.6, 2.0, 1.2], .04, 2200)]
if __name__ == "__main__": make(everything(), "cradle", os.environ.get("KEEP", "/tmp/cradle_keep"), sys.argv[1:])
