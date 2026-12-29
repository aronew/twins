"""Where Vesper waits: the tower people built to catch the storm in a bell of glass. The hole in the wall has exactly its shape, three crystals and all, and it is empty. The yoke it hung from is still there, and the wheel, and the rope.
What it used to swing against its glass lies on the steps. It does not need it any more: it has a heart now.
Beside it the house of those who watched the sky, with its rings; and small bells everywhere, to say when it comes.
Metres: x to the right, y up, z towards you. belfry.gd puts the pieces together.
    python bells.py            everything
    python bells.py belfry     only what begins like that (the rest is taken from the last time)"""
import sys, os
from sculpt import *
from relic import rough, hashf, courses, masonry
IRON, STONE, WOOD = F(.5), F(0), F(1)

class Heap:
    """Things put together: each with its own stuff and its own shade."""
    def __init__(self, P): self.P = P; self.d = np.full(len(P), 9.0, F); self.n = np.full(len(P), .5, F); self.s = np.zeros(len(P), F)
    def add(self, b, stuff=STONE, n=.5): w = b < self.d; self.n = np.where(w, n, self.n).astype(F); self.s = np.where(w, stuff, self.s).astype(F); self.d = np.minimum(self.d, b).astype(F)
    def cut(self, b, k=.04): self.d = cut(self.d, b, k)
    def out(self, extra=0): return self.d + extra, 0.0, self.n, self.s

def grain(P, axis=0, s=0): q = P.copy(); q[:, axis] *= .18; return .016 * noise(q, 5.5, s) + chisel(P, .35, .022, s)
def beam(P, p, size, R=None, s=0, axis=0, r=.06): q = local(P, p, R); return box(q, [0, 0, 0], size, None, r) + grain(q, axis, s)

# --- the tower ---------------------------------------------------------------------------------------------------------------------
LOW = 2.5; BELL = [(1.10, 0), (1.12, .16), (.99, .47), (.86, .74), (.62, .96), (.34, 1.07), (.16, 1.10)]; SIZE = 3.05   # its outline, as in vesper_body.gd
def body_(x, y):
    side = [(k * SIZE, LOW + h * SIZE) for k, h in BELL]; X = np.stack([x, y], 1); d = outline(X, side + [(-a, b) for a, b in reversed(side)])
    hem = np.maximum(np.abs(x) - 1.02 * SIZE, np.maximum(y - LOW - .3, LOW - .42 * np.abs(np.cos(x * np.pi / 1.24)) - y)); return np.minimum(d, hem)
def spikes(x, y):
    d = np.full(len(x), 9.0, F)
    for k, a, l in ((0, 0, 1.75), (-1, 27, 1.45), (1, -27, 1.45)):
        t = np.radians(a); o = np.array([k * 1.75, LOW + (.86 if k else 1.02) * SIZE]); u = (x - o[0]) * np.cos(t) + (y - o[1]) * np.sin(t); v = -(x - o[0]) * np.sin(t) + (y - o[1]) * np.cos(t); w = np.where(v < l * .45, .16 + .20 * np.clip(v / (l * .45), 0, 1), .36 * np.clip((l - v) / (l * .55), 0, 1)); d = np.minimum(d, np.maximum((np.abs(u) - w) * .9, np.maximum(-.1 - v, v - l)))
    return d
def shape(x, y):
    """How far from the edge of the hole: the bell, the three crystals on top of it, and the wavy hem below."""
    return np.minimum(body_(x, y), spikes(x, y))
def belfry(P):
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; Z = z + 1.5; H = Heap(P); top = 9.7 - .30 * np.floor(np.abs(x) / .95) * (np.abs(x) > 1.4) + .10 * hashf(np.floor(x / .95), 4.0); wall = np.maximum(np.maximum(np.abs(x) - 5.0 - .10 * np.clip(2.5 - y, 0, 2), np.abs(Z) - .85), np.maximum(y - top, -1 - y)); b, n = masonry(P, wall, x + .3 + 9 * (np.abs(Z) > np.abs(x) * .2), y + 1.0, 1.22, 2.35, 71.0, .12, .17, .26); hole = shape(x, y); b = cut(b, hole, .05)
    crack = np.abs(x - 1.9 - .55 * (LOW - y) * .5 - .28 * noise(P, [0, 1.3, 0], 6)) - .16 - .20 * np.clip(y - .8, 0, 2); b = cut(b, np.maximum(crack, y - LOW - .3), .05); b = cut(b, ball(P, [5.0, 9.4, -1.5], [2.3, 2.3, 2]) + chisel(P, .7, .5, 4), .06); H.add(b, STONE, n)
    # a band of bronze round the hole: this was for something precious
    round_ = body_(x, y); band = np.maximum(np.maximum(np.maximum(round_ - .32, .02 - round_), .02 - hole), np.abs(Z) - 1.0); a = np.arctan2(y - LOW - 1.5, x); j = np.abs(((a * 3.2) % 1) - .5); H.add(cut(np.maximum(band + .10 * np.exp(-(j / .05) ** 2), LOW + .1 - y), np.maximum(crack - .3, y - LOW - .7)), IRON, .6)
    for s in (-1, 1):   # buttresses
        b, n = masonry(P, np.maximum(box(P, [s * 4.75, 2.0, -.75], [1.5, 6.4, 2.5], None, .07), (z - 0.75) * .8 + (y - 1.6) * .22), z + 7 * s, y + 1.3, 1.15, 2.2, 80.0 + s, .11, .15, .22); H.add(b, STONE, n)
    H.add(box(P, [0, LOW - .36, -1.5], [8.0, .36, 2.3], None, .09) + np.where(np.abs(x - 1.7) < .7, .9, 0), STONE, .75)
    # the yoke, the straps that burst, and the wheel at its side
    H.add(beam(P, [-.1, 8.05, -.42], [7.6, .62, .62], rot(0, 0, 3), 3), WOOD, .5)
    for k, u in enumerate((-2.2, -.75, .75, 2.2)): v = local(P, [u, 8.05 + .05 * u, -.42], rot(0, 0, 3)); H.add(cut(box(v, [0, 0, 0], [.32, .80, .80], None, .03), box(v, [0, 0, 0], [.4, .60, .60], None, .02)), IRON, .5); H.add(path(P, [[u, 7.75 + .05 * u, -.15], [u + .05, 7.25, -.10], [u + (-.34 if k % 2 else .36), 6.85, .08], [u + (-.26 if k % 2 else .24), 6.55, .42]], [.12, .12, .10, .05], 1, .03), IRON, .5)
    w = P - np.array([-4.35, 7.75, .30], F); r = np.hypot(w[:, 0], w[:, 1]); a = np.arctan2(w[:, 1], w[:, 0]); H.add(np.maximum(np.abs(r - 1.42) - .10, np.abs(w[:, 2]) - .12) + .02 * noise(P, 4, 2), WOOD, .3)
    for i in range(3): t = np.pi * i / 3 + .35; v = -w[:, 0] * np.sin(t) + w[:, 1] * np.cos(t); H.add(np.maximum(np.maximum(np.abs(v) - .07, np.abs(w[:, 2]) - .07), r - 1.4), WOOD, .6)
    H.add(np.maximum(r - .22, np.abs(w[:, 2]) - .22), IRON); H.add(stick(P, [-4.35, 7.75, .3], [-3.6, 7.85, -.4], .13), IRON)
    for k in range(3):   # three broad steps
        t = .30 * (k + 1); fz = 2.30 - .72 * k; j, n = courses(x + k * 1.7, x * 0 + .5, 1.0, 2.5, 19.0 + k); H.add(np.maximum(np.maximum(np.abs(x) - 5.3 + .25 * k, np.maximum(z - fz - (n - .5) * .16, -2.6 - z)), np.maximum(y - t - (n - .5) * .07, -.9 - y)) + np.exp(-(j / .08) ** 2) * .12, STONE, n)
    return H.out((chisel(P, 1.1, .07, 29) + chisel(P, .40, .012, 38)) * (H.s < .2))

def clapper(P):
    """What hung inside: a club of bronze, longer than a man. Lies along x."""
    r = np.hypot(P[:, 1], P[:, 2]); x = P[:, 0]; w = .13 + .42 * np.exp(-((x - 1.25) / .42) ** 2) + .05 * (np.abs(x + 1.3) < .12) + .10 * np.clip(x - 1.75, 0, .3); d = np.maximum(r - w, np.maximum(-1.75 - x, x - 2.05)) * .8; return np.minimum(d, np.hypot(np.hypot(x + 1.95, P[:, 1]) - .26, P[:, 2]) - .09) + chisel(P, .3, .02, 3), 0.0, .5, IRON

# --- the house of the watchers -----------------------------------------------------------------------------------------------------
def dome(P):
    """Six piers with arches, a ring of bronze, and the ribs of a roof that is gone. 6 wide. What turned in it, the game puts there."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; Z = z + 3.0; r = np.hypot(x, Z); a = np.arctan2(Z, x); H = Heap(P); f = ((a / (2 * np.pi) * 6 + .25) % 1 - .5); arc = f * 2 * np.pi / 6 * 2.55; wall = np.maximum(np.abs(r - 2.55) - .42, np.maximum(y - 4.05, -.9 - y)); b, n = masonry(P, wall, a * 2.55 + 9, y + .9, 1.02, 1.55, 91.0, .10, .14, .22); gap = np.where(y < 2.35, np.abs(arc) - .84, np.hypot(arc, y - 2.35) - .84); b = cut(b, np.maximum(gap, .55 - y), .05); H.add(b, STONE, n)
    H.add(np.maximum(np.maximum(r - 3.10, 1.9 - r), np.maximum(y - .52, -.9 - y)) + .05 * np.exp(-((((a * 2.6) % 1) - .5) / .06) ** 2), STONE, .4); H.add(np.maximum(np.abs(r - 2.58) - .55, np.abs(y - 2.30 * 0 - 4.18) - .15), STONE, .8); H.add(np.maximum(np.abs(r - 2.58) - .50, np.abs(y - 4.50) - .20) + .035 * (np.abs(((a / (2 * np.pi) * 24) % 1) - .5) < .10), IRON, .6)
    R = np.sqrt(r * r + (np.maximum(y - 4.6, 0) * 1.02) ** 2); half = np.abs(f) * 2 * np.pi / 6 * np.maximum(r, .05); rib = np.maximum(np.maximum(np.abs(R - 2.55) - .13, half - .13), 4.5 - y); num = np.floor((a / (2 * np.pi) * 6 + .25) % 6); rib = np.where(num == 1, np.maximum(rib, y - 5.7 + .3 * noise(P, 3, 1)), rib); H.add(rib, IRON); H.add(np.maximum(np.maximum(np.abs(R - 2.55) - .10, np.abs(y - 6.05) - .09), 4.5 - y), IRON); H.add(np.maximum(r - .55, np.abs(y - 7.10) - .16), IRON); H.add(ball(P, [0, 7.45, -3.0], .26), IRON); H.add(stick(P, [0, 7.4, -3], [0, 8.5, -3], .07, .02), IRON)
    return H.out((chisel(P, .9, .06, 9) + chisel(P, .35, .012, 18)) * (H.s < .2))
def hoop(P):
    """A ring with a small world on it. Lies in the plane you look at, so it can turn."""
    r = np.hypot(P[:, 0], P[:, 1]); d = np.maximum(np.abs(r - 1.55) - .075, np.abs(P[:, 2]) - .10); a = np.arctan2(P[:, 1], P[:, 0]); d = np.minimum(d, np.maximum(np.abs(r - 1.55) - .12, np.maximum(np.abs(P[:, 2]) - .13, np.abs(((a / (2 * np.pi) * 8) % 1) - .5) * 1.2 - .06))); return np.minimum(d, np.minimum(ball(P, [1.55, 0, 0], .28), ball(P, [-1.10, 1.10, 0], .17))) + chisel(P, .2, .01, 2), 0.0, .5, IRON

# --- round the edge ----------------------------------------------------------------------------------------------------------------
def rail(P, i):
    """A balustrade, 3.0 long: posts, balusters like small bells, a rail on top. 1: the middle has come down."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; H = Heap(P); j, n = courses(x + .4, x * 0 + .5, 1.0, 1.5, 14.0 + i); H.add(box(P, [0, .10, 0], [3.02, .52, .98], None, .07) + np.exp(-(j / .06) ** 2) * .10, STONE, n)
    for u in (-1.5, 0): H.add(box(P, [u, .72, 0], [.66, 1.10, .68], None, .06), STONE, .6 + .2 * u); H.add(box(P, [u, 1.30, 0], [.84, .20, .86], None, .06), STONE, .9)
    H.add(box(P, [-1.5, .62, 0], [.76, .18, .78], None, .03), IRON); rr = lambda c: np.hypot(x - c, z)
    top = box(P, [0, 1.04, 0], [3.0, .22, .50], None, .07); top = np.maximum(top, -(np.maximum(.30 - x, .8 - y) + chisel(P, .4, .2, 5))) if i else top; H.add(top, STONE, .75)
    for c in (-1.05, -.45, .45, 1.05):
        if i and c > 0: continue
        w = .10 + .085 * np.exp(-((y - .48) / .16) ** 2) + .04 * (y > .86); H.add(np.maximum(rr(c) - w, np.maximum(y - .98, .3 - y)) * .9, STONE, .5)
    if i: H.add(box(P, [.85, .42, .62], [.85, .24, .46], rot(12, 30, 8), .06), STONE, .8)
    return H.out(chisel(P, .7, .06, 3 + i) + chisel(P, .3, .012, 8))
def kerb(P, i):
    """The edge in front: long pale blocks under the knee, and a bracket of bronze that holds them."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; j, n = courses(x + .3 + i * .7, x * 0 + .5, 1.0, 1.55, 24.0 + i); d = box(P, [0, 0, 0], [3.02, .72, 1.05], None, .10) + np.exp(-(j / .07) ** 2) * .13 + (n - .5) * .08; H = Heap(P); H.add(rough(P, d, .09, .012, 31 + i, .9), STONE, n)
    if i == 0: H.add(cut(box(P, [.35, .04, 0], [.52, .86, 1.22], None, .05), box(P, [.35, -.1, 0], [.6, .7, 1.0], None, .03)), IRON); H.add(ball(P, [.35, .47, .3], .08), IRON); H.add(ball(P, [.35, .47, -.3], .08), IRON)
    return H.out()
def mast(P):
    """A post of wood on a stone foot, with an arm to both sides: a banner goes on one, a lantern on the other."""
    H = Heap(P); H.add(rough(P, box(P, [0, .22, 0], [1.15, .95, 1.15], rot(0, 8, 0), .10), .10, .012, 41, .8), STONE, .5); H.add(box(P, [0, .74, 0], [.66, .22, .66], None, .03), IRON); H.add(beam(P, [0, 2.8, 0], [.36, 5.2, .36], rot(0, 0, 1), 5, 1), WOOD, .4); H.add(beam(P, [.12, 4.95, 0], [3.4, .30, .34], rot(0, 0, -2), 6), WOOD, .7); H.add(beam(P, [.1, 5.42, 0], [2.3, .22, .26], rot(0, 0, 3), 7), WOOD, .5)
    for s in (-1, 1): H.add(stick(P, [s * .10, 4.05, 0], [s * .95, 4.85, 0], .10), WOOD, .3); H.add(box(P, [.12 + s * 1.62, 4.95 - s * .06, 0], [.14, .40, .44], None, .03), IRON)
    H.add(box(P, [0, 4.95, 0], [.48, .42, .48], None, .03), IRON); return H.out()
def bell(P):
    """A small one, one metre high. Hangs from 0."""
    y = P[:, 1]; r = np.hypot(P[:, 0], P[:, 2]); v = -y; w = .12 + .30 * np.clip(v - .16, 0, .7) ** .8 + .10 * np.clip(v - .72, 0, .3); d = np.maximum(r - w, np.maximum(.12 - v, v - .86)) * .8; d = np.minimum(d, np.maximum(np.abs(r - .335) - .055, np.abs(v - .82) - .05)); return np.minimum(np.minimum(d, ball(P, [0, -.92, 0], .085)), np.hypot(np.hypot(P[:, 0], y + .06) - .08, P[:, 2]) - .032), 0.0, .5, IRON

def big_bell(P): d, a, n, s = bell(P / 4); return d * 4, a, n, s   # four times the size: thinning out the corners goes wrong on very small things

# --- for the distance --------------------------------------------------------------------------------------------------------------
def far_bell(P):
    """A tower on its own rock, open at the top. The wheel for the wind stands on the roof."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]; q = np.maximum(np.abs(x), np.abs(z)); w = 1.55 - .05 * np.clip(y, 0, 7); d = np.maximum(q - w, np.maximum(y - 6.6, -1 - y)); n = np.maximum(q - w - .24, np.minimum(np.abs(y - 3.0) - .16, np.minimum(np.abs(y - 6.5) - .22, np.abs(y - .3) - .35))); d = np.minimum(d, n)
    gap = np.minimum(np.where(y < 5.1, np.abs(x) - .70, np.hypot(x, y - 5.1) - .70), np.where(y < 5.1, np.abs(z) - .70, np.hypot(z, y - 5.1) - .70)); d = cut(d, np.maximum(gap, 3.8 - y), .05); d = np.minimum(d, np.maximum((q - 1.75 + (y - 6.7) * .85) * .75, 6.6 - y)); W = P - np.array([0, 9.6, 0], F); r = np.hypot(W[:, 0], W[:, 1]); d = np.minimum(d, np.maximum(np.abs(r - 1.25) - .11, np.abs(W[:, 2]) - .11)); a = np.arctan2(W[:, 1], W[:, 0])
    for i in range(3): t = np.pi * i / 3 + .2; v = -W[:, 0] * np.sin(t) + W[:, 1] * np.cos(t); d = np.minimum(d, np.maximum(np.maximum(np.abs(v) - .07, np.abs(W[:, 2]) - .07), r - 1.6))
    d = np.minimum(d, stick(P, [0, 7.5, 0], [0, 9.6, 0], .12)); down = np.clip(-y, 0, 14); rock = np.maximum(np.hypot(x * .9, z) - 3.3 + .22 * down + .9 * chisel(P * np.array([1, .22, 1], F), 1.7, .9, 5, 1.5), np.maximum(y + .15, -12.5 - y)); d = np.minimum(d, rock); return d + chisel(P, .9, .10, 6), 0.0, .5 + .2 * noise(P, [.45, .2, .45], 9), STONE

T = lambda *a, **k: Thing(*a, **k)
def everything():
    return [T("belfry", belfry, [-6.0, -.9, -3.0], [6.0, 10.2, 2.7], .055, 26000), T("clapper", clapper, [-2.4, -.7, -.7], [2.2, .7, .7], .035, 1300), T("dome", dome, [-3.4, -.9, -6.4], [3.4, 8.6, .4], .05, 16000), T("hoop", hoop, [-1.9, -1.9, -.35], [1.95, 1.9, .35], .03, 1300),
        T("rail0", lambda P: rail(P, 0), [-2.0, -.3, -.6], [1.7, 1.5, .6], .035, 2300), T("rail1", lambda P: rail(P, 1), [-2.0, -.3, -.6], [1.7, 1.5, 1.1], .035, 2100), T("kerb0", lambda P: kerb(P, 0), [-1.7, -.5, -.75], [1.7, .6, .75], .035, 900), T("kerb1", lambda P: kerb(P, 1), [-1.7, -.5, -.75], [1.7, .6, .75], .035, 700),
        T("mast", mast, [-1.8, -.4, -.8], [2.1, 5.8, .8], .035, 2600), T("bell", big_bell, [-1.8, -4.4, -1.8], [1.8, .5, 1.8], .09, 520), T("far_bell", far_bell, [-4.6, -13.0, -4.4], [4.6, 11.4, 4.4], .09, 5200)]
if __name__ == "__main__": make(everything(), "bells", os.environ.get("KEEP", "/tmp/bells_keep"), sys.argv[1:])
