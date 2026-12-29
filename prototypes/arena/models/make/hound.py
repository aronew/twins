"""The Cog Hound in brush and ink.
    python hound.py
Writes models/hound.glb (body, gems, head, eyes, jaw, gear, key, link, tip, thigh_f, shin_f, thigh_h, shin_h) and models/hound.png. An old clockwork watchdog: forged plates over a chest like a barrel, a coiled spring where its waist should be, a trap for a jaw. The key in its back turns, and turns faster before it leaps."""
from brush import *
Y = A(0, 1, 0); Z = A(0, 0, 1); X = A(1, 0, 0)
IRON = dict(ramp=["080c26", "141e48", "263a72", "42609c", "6c90c0", "acc8e0", "f0f8fc"], ink="060818", light=(.30, .05, .10), base=.36, scratch=.8)
PLATE = dict(ramp=["0a0c2a", "1a2250", "30407c", "5070a4", "80a4c8", "c0d8e8", "f8fcfc"], ink="060818", light=(.30, .05, .08), base=.42, scratch=.7)
BRASS = dict(ramp=["34142c", "6e3024", "ac6420", "e0a030", "f8d468", "fff8c8"], ink="180a10", light=(.22, .05, .08), base=.48, scratch=.5)
JADE = dict(ramp=["04142c", "083048", "0e5c64", "249484", "68cca0", "c4f4c8"], ink="040e1c", light=(.16, .04, .08), base=.50, scratch=.5)
STEEL = dict(ramp=["282c50", "545c84", "98a4b8", "d4dcdc", "f8fbf4", "ffffff"], ink="0a0a1a", light=(.18, .06, .06), base=.56, scratch=.4)
TOOTH = dict(ramp=["4c4868", "9c98a8", "e0dccc", "fbf8e8", "ffffff"], ink="0a0a1a", light=(.10, .06, .05), base=.62, scratch=0)
DARK = dict(ramp=["060618", "0c0c26", "161838", "242a50", "3a4470"], ink="050514", light=(.14, .05, .05), base=.34, scratch=.2, shine=.3)
EYE = dict(ramp=["d84c04", "ff840c", "ffae1c", "ffd860", "fff8d8"], ink="3a1408", light=(.05, .1, .05), shine=0, scratch=0, base=.5)
RAMPS = dict(iron=IRON, plate=PLATE, brass=BRASS, jade=JADE, steel=STEEL, tooth=TOOTH, dark=DARK, eye=EYE)
b = Body(23, .85); ring = ringer(4, .007)

half = lambda w, t, d: [(0, t, 0), (.58 * w, t - .13 * (t - d), 0), (w, d + .58 * (t - d), 0), (.74 * w, d + .20 * (t - d), 0), (0, d, 0)]
side = lambda k: {0: .08, 7: .02, 1: -.02, 6: -.08, 2: -.18, 5: -.22}.get(k, -.26)
# --- a chest like a barrel, a waist that is a spring, hips
p = b.part("body", 1.1); p.loft([ring(z, half(w, t, d)) for z, w, t, d in ((-.52, .16, .98, .66), (-.40, .27, 1.02, .46), (-.14, .315, 1.01, .36), (.08, .26, .96, .42), (.15, .16, .90, .54))], lambda i, k: "dark" if i < 0 else "iron", Z, tones=lambda i, k: side(k))
p = b.part("body", 1.1); p.loft([ring(z, half(w, t, d)) for z, w, t, d in ((.38, .15, .90, .56), (.45, .235, .955, .46), (.62, .24, .94, .46), (.76, .15, .87, .56), (.83, .05, .79, .68))], lambda i, k: "dark" if i < 0 else "iron", Z, tones=lambda i, k: side(k))
p = b.part("body", .0, .6); p.loft([[A(np.cos(a) * .115, .725 + np.sin(a) * .13, z) for a in np.radians(np.arange(8) * 45)] for z in (.10, .42)], "dark", Z)
for i in range(5):   # the coils lean, like those of a real spring
    c = lambda a, i=i: A(np.cos(a) * .158, .725 + np.sin(a) * .175, .155 + i * .054 + .024 * np.sin(a + .6)); p = b.part("body", .75, 1.1); p.loft([[c(a) + (A(np.cos(a), np.sin(a), 0) * np.cos(t) + Z * np.sin(t)) * .026 for t in np.radians(np.arange(4) * 90)] for a in 2 * np.pi * np.arange(12) / 12], "brass", None, loop=True, soft=True, tones=lambda i, k: [.10, -.12, -.2, -.02][k])

def plate(m, z0, z1, w0, w1, t0, t1, side0, side1, point=.10, thick=.050):
    """A bent plate over the back, from z0 (tucked under the one before it) to z1. Its edge is worn down to the brass."""
    def h(w, t, s, dz, o): return [(0, t + o, dz), (.50 * w, t - .14 * (t - s) + o, dz * .60), (.92 * w, t - .55 * (t - s) + o * .8, dz * .12), (w, s, -dz * .15)]
    def shell(z, w, t, s, dz, o): return ring(z, h(w + o * .5, t, s, dz, o) + [(x * .90, y - thick, d) for x, y, d in h(w, t, s, dz, 0)[::-1]])
    q = b.part(m, 1.05, 1.0); f = lambda a, e, t: a + (e - a) * t; rows = [shell(z0, w0, t0, side0, 0, 0), shell(f(z0, z1, .84), f(w0, w1, .9), f(t0, t1, .9), f(side0, side1, .9), point * .85, .010), shell(z1, w1, t1, side1, point, .014), shell(z1 + .010, w1 * .97, t1 - .040, side1 + .02, point * .95, 0)]
    n = len(rows[0]); top = lambda k: k < 3 or k > n - 4
    ids = q.loft(rows, lambda i, k: ("brass" if i >= 1 else "plate") if top(k) else "dark", Z, tones=lambda i, k: ({0: .10, 1: .0, 2: -.16}.get(min(k, n - 1 - k), -.1) - (.05 if k > n // 2 and i < 1 else 0)) if top(k) else -.2)
    for k in range(n):
        if top(k): q.seam(ids[1][k], ids[1][(k + 1) % n], .9)
plate("body", .42, .78, .20, .27, .95, 1.00, .68, .60, .09)
plate("body", -.20, .16, .30, .335, 1.03, 1.06, .74, .66, .10)
plate("body", -.54, -.12, .19, .345, 1.02, 1.12, .78, .70, .10)

def blade(m, at, d, l, w, face=(0, 0, 1), stuff="jade", thick=.022, bend=.0, line=.9):
    """A blade: narrow foot, widest low down, a long point. face: which way its flat side looks."""
    at = np.asarray(at, float); d = unit(np.asarray(d, float)); f = np.asarray(face, float); f = unit(f - d * (f @ d)); s = np.cross(d, f); q = b.part(m, line, 1.1)
    ids = q.loft([[at + d * l * t + f * (bend * l * t * t) + s * w * x * e + f * thick * y * min(1, e + .3) for x, y in ((-1, 0), (0, 1), (1, 0), (0, -1))] for t, e in ((-.12, .55), (.0, .80), (.26, 1.0), (.66, .58), (1.0, .02))], stuff, d, lines=[.6, .9, .95, .8, .3], soft=True, tones=lambda i, k: [.10, -.08, -.20, -.02][k])
    for i in range(1, 4): q.seam(ids[i][1], ids[i + 1][1], .5)
for z, y, l, a in ((-.28, 1.09, .34, 40), (-.08, 1.08, .30, 46), (.10, 1.03, .25, 52)): blade("body", (0, y, z), (0, np.cos(np.radians(a)), np.sin(np.radians(a))), l, .095, (1, 0, 0))   # along its back
for s in (-1, 1):   # and a ruff behind its head
    for x, y, z, dx, dy, dz, l, w in ((.13, 1.04, -.44, .35, .75, .75, .34, .085), (.21, .93, -.42, .85, .35, .80, .33, .085), (.21, .78, -.42, .95, -.20, .75, .28, .080)): blade("body", (x * s, y, z), (dx * s, dy, dz), l, w, (dx * .4 * s, .5, -.8))
# --- the neck, and a collar
p = b.part("body", .9); p.loft(tube([(0, .82, -.34), (0, .90, -.52), (0, .94, -.62)], [.18, .165, .14], 8), "dark", None)
p = b.part("body", .9, 1.1); cc = A(0, .885, -.50); cu = unit(A(0, .92, .35)); p.loft([[cc + e * .175 + (e * np.cos(t) + np.cross(X, cu) * np.sin(t)) * .040 for t in np.radians(np.arange(5) * 72)] for a in 2 * np.pi * np.arange(12) / 12 for e in [X * np.cos(a) + cu * np.sin(a)]], "brass", None, loop=True, soft=True, tones=lambda i, k: [.10, .02, -.18, -.18, .0][k])
for s in (-1, 1):   # what the gears turn on, and the light in the middle of each
    p = b.part("body", .6, .8); p.loft([[A(x * s, .70 + np.cos(a) * r, -.26 + np.sin(a) * r) for a in np.radians(np.arange(8) * 45)] for x, r in ((.24, .13), (.37, .11), (.52, .09))], "dark", X)
    p = b.part("gems", .35, 1.5); p.loft([[A(x * s, .70 + np.cos(a) * r, -.26 + np.sin(a) * r) for a in np.radians(np.arange(8) * 45 + 22)] for x, r in ((.50, .082), (.535, .082), (.565, .050), (.572, .006))], "eye", Y, round=lambda i, k: i > 0)

# --- a gear for each shoulder, about its middle; +y is the outside. Worn bright where the teeth bite
def gear(m, r, t, n):
    out = []
    for i in range(n):
        for f, g in ((-.36, .75), (-.22, 1.0), (.10, 1.0), (.24, .75)): a = 2 * np.pi * (i + f) / n; out.append((np.cos(a) * r * g, np.sin(a) * r * g))
    f = lambda y, g=1.0: [A(x * g, y, z * g) for x, z in out]; q = b.part(m, 1.0, 1.0); q.loft([f(-t, .97), f(-t * .7), f(t * .55), f(t, .955)], "brass", Y, tones=lambda i, k: [-.1, -.10 + .16 * (k % 4 == 1), .12][i] if i >= 0 else .02)
    c = lambda r_, y, k=16: [A(np.cos(a) * r_, y, np.sin(a) * r_) for a in 2 * np.pi * np.arange(k) / k]
    for i in range(5):   # you can see through it
        a0, a1 = 2 * np.pi * (i + .13) / 5, 2 * np.pi * (i + .87) / 5; am = (a0 + a1) / 2; pt = lambda a, r_: A(np.cos(a) * r_, 0, np.sin(a) * r_); sh = [pt(a0 + .10, r * .34), pt(a0, r * .60), pt(am, r * .64), pt(a1, r * .60), pt(a1 - .10, r * .34)]; mid = np.mean(sh, 0)
        for g, y0, y1, st in ((1.0, t * .3, t + .004, "dark"),): q = b.part(m, .0, 1.0); q.loft([[mid + (v - mid) * g + Y * y for v in sh] for y in (y0, y1)], st, mid)
    q = b.part(m, .7, 1.1); q.loft([c(r * .33, 0, 10), c(r * .33, t + .025, 10), c(r * .27, t + .040, 10)], "brass", "round", tones=lambda i, k: [-.15, .12][i] if i >= 0 else .10)
gear("gear", .385, .062, 8)

# --- the key in its back, along +y: a stem and two loops
p = b.part("key", .8, 1.1); p.loft(turned([(.040, -.10), (.040, .04), (.062, .05), (.062, .085), (.034, .10), (.030, .20)], 7), "brass", Y)
for s in (-1, 1):
    c = A(.105 * s, .275, 0); p = b.part("key", .95, 1.15); p.loft([[c + A(np.cos(a) * 1.02, np.sin(a) * .92, 0) * (.078 + .034 * np.cos(t)) + Z * .026 * np.sin(t) for t in np.radians(np.arange(4) * 90)] for a in 2 * np.pi * np.arange(10) / 10], "brass", None, loop=True, soft=True, tones=lambda i, k: [.06, .02, -.2, -.08][k])
p = b.part("key", .7, 1.1); p.loft(turned([(.004, .175), (.048, .21), (.052, .25), (.030, .30), (.004, .31)], 6), "brass", Y)

# --- the head, about its joint (0, .94, -.56): a wedge, a heavy brow, a nose plate, long ears like blades
hh = lambda w, t, d: [(0, t, 0), (.52 * w, t - .04 * (t - d), 0), (w, d + .55 * (t - d), 0), (.92 * w, d + .10 * (t - d), 0), (0, d, 0)]
p = b.part("head", 1.05); p.loft([ring(z, hh(w, t, d)) for z, w, t, d in ((.17, .13, .17, -.10), (.05, .245, .275, -.15), (-.12, .255, .285, -.12), (-.25, .185, .175, -.085), (-.52, .135, .110, -.075), (-.66, .105, .060, -.065))], lambda i, k: "dark" if k in (3, 4) else "iron", Z, tones=lambda i, k: {0: .08, 7: .02, 1: -.04, 6: -.10, 2: -.18, 5: -.24}.get(k, -.2) + (.06 if i == 2 else 0))
q = b.part("head", .9, 1.1); T0 = [(-.02, .285, .075), (-.13, .305, .105), (-.265, .185, .078), (-.50, .125, .070), (-.60, .098, .040)]; q.loft([[A(0, y + .030, z), A(w, y + .006, z + .02), A(w * .8, y - .06, z + .02), A(-w * .8, y - .06, z + .02), A(-w, y + .006, z + .02)] for z, y, w in T0], "brass", Z, tones=lambda i, k: [.06, -.2, -.3, -.3, .10][k])   # a strip of brass from the brow to the nose
q = b.part("head", .9, 1.1); q.loft([[A(x * w, .015 + y * h, z) for x, y in ((-1, .3), (-.5, 1), (.5, 1), (1, .3), (.6, -1), (-.6, -1))] for z, w, h in ((-.60, .090, .050), (-.70, .080, .045), (-.725, .045, .025))], "dark", X, tones=lambda i, k: .15 if k in (0, 1, 2) else 0)   # its nose
for s in (-1, 1):
    o = unit(A(.78 * s, .56, -.32)); u = unit(A(.30 * s, -.22, -1.0) - o * (A(.30 * s, -.22, -1.0) @ o)); w = np.cross(o, u); w = w * np.sign(w[1]); c = A(.205 * s, .125, -.185); lens = [(-.125, .066), (.02, .046), (.135, -.034), (.07, -.064), (-.06, -.044), (-.135, .006)]
    for f, m, stuff, h0, h1, line in ((1.32, "head", "dark", -.09, .010, .7), (1.0, "eyes", "eye", -.02, .030, .35)): q = b.part(m, line, 1.5); q.loft([[c + u * x * f * g + w * y * f * g + o * h for x, y in lens] for g, h in ((1, h0), (1, h1), (.6, h1 + .012))], stuff, u)
    q = b.part("head", 1.0, 1.1); q.loft([[c + u * x + w * (y + .088) + o * h for y, h in ((-.018, -.05), (-.018, .046), (.026, .056), (.056, .0))] for x in (-.17, .0, .14)], "plate", u, tones=lambda i, k: [-.3, -.1, .10, -.1][k])   # the brow
    blade("head", (.150 * s, .235, .03), (.26 * s, .92, .42), .50, .100, (.35 * s, .30, -1), "jade", .030, -.05, 1.0); blade("head", (.158 * s, .262, .012), (.26 * s, .92, .42), .33, .050, (.35 * s, .30, -1), "dark", .038, -.05, .0)
    blade("head", (.225 * s, .02, .06), (.70 * s, -.10, .95), .26, .070, (.6 * s, .5, -.3), "jade")   # a tuft on the cheek
    q = b.part("head", .85, 1.1); q.loft([[A(x * s, -.055 + np.cos(a) * r, -.03 + np.sin(a) * r) for a in np.radians(np.arange(9) * 40)] for x, r in ((.17, .095), (.255, .095), (.268, .070), (.262, .030))], "brass", Y, tones=lambda i, k: [-.05, .08, -.25][i] if i >= 0 else -.1)   # the hinge
def tooth(m, at, d, l, w): blade(m, at, d, l, w, (0, 0, 1), "tooth", w * .8, 0, .55)
for s in (-1, 1):
    for z, x, l, w in ((-.30, .165, .105, .034), (-.40, .150, .115, .034), (-.50, .135, .120, .034), (-.61, .100, .185, .040)): tooth("head", (x * s, -.055, z), (.06 * s, -1, -.10), l, w)
# --- the jaw, about its hinge (0, -.09, -.02) under the head: half a trap
jaw = [(.03, .205, .0), (-.16, .190, -.02), (-.36, .160, -.02), (-.53, .125, -.005), (-.62, .070, .012)]
q = b.part("jaw", 1.05); q.loft([[A(w, y + .030, z), A(w * .82, y + .034, z), A(-w * .82, y + .034, z), A(-w, y + .030, z), A(-w * .86, y - .050, z), A(0, y - .080, z), A(w * .86, y - .050, z)] for z, w, y in jaw], lambda i, k: "dark" if k == 1 else "steel", Z, tones=lambda i, k: [.10, -.1, .10, .02, -.12, -.12, -.04][k])
for s in (-1, 1):
    for z, x, y, l, w in ((-.22, .172, .01, .130, .046), (-.33, .156, .01, .140, .046), (-.44, .138, .015, .140, .044), (-.565, .088, .03, .200, .042)): tooth("jaw", (x * s, y, z), (.10 * s, 1, -.12), l, w)

# --- the tail, two links and a blade, each along +z from its joint
def links(m, l, r0, r1): q = b.part(m, .85, 1.0); q.loft([[A(np.cos(a) * r, np.sin(a) * r, z) for a in np.radians(np.arange(6) * 60 + 30)] for z, r in ((-.03, r0 * .6), (.02, r0), (l * .55, r1), (l * .60, r0 * .95), (l * .82, r0 * .95), (l * .95, r1 * .7))], lambda i, k: "brass" if i in (3, 2, 4) else "dark", Z, tones=lambda i, k: [-.04, .12, -.02, -.16, -.24, -.16][k])
links("link", .22, .058, .040); blade("tip", (0, 0, .02), (0, .10, 1), .40, .080, (0, 1, 0)); links("tip", .10, .044, .030)

# --- the legs, along +y from the joint; +z is the front, and the knees go back. A forged thigh, a thin shank, a paw with claws
def bar(m, rows, stuff, line=.95, n=7): q = b.part(m, line, 1.0); q.loft([[A(np.sin(a) * w, y, np.cos(a) * d + o) for a in np.radians(np.arange(n) * 360 / n)] for y, w, d, o in rows], lambda i, k: stuff if isinstance(stuff, str) else stuff[max(i, 0)], Y, tones=lambda i, k: [.06, -.02, -.10, -.18, -.18, -.10, -.02][k] if n == 7 else 0)
bar("thigh_f", [(-.07, .070, .090, .0), (.02, .110, .140, .0), (.16, .095, .110, .02), (.27, .060, .065, .0), (.32, .040, .045, .0)], "iron")
bar("thigh_h", [(-.10, .070, .100, .02), (-.01, .125, .185, .02), (.12, .118, .175, .055), (.22, .070, .095, .030), (.32, .040, .045, .0)], "iron")
for m, l, o in (("thigh_f", .14, .10), ("thigh_h", .20, .11)):   # an oval of armour on the outside of each, the same for left and right: one on both faces
    for s in (-1, 1): q = b.part(m, .9, 1.0); q.loft([[A(x * s, .05 + np.cos(a) * l * f, (.02 if m == "thigh_f" else .04) + np.sin(a) * o * f) for a in np.radians(np.arange(8) * 45)] for x, f in ((.085, 1.0), (.130 if m == "thigh_f" else .145, 1.0), (.150 if m == "thigh_f" else .168, .80), (.158 if m == "thigh_f" else .176, .35))], lambda i, k: "brass" if i < 2 else "plate", Y, tones=lambda i, k: [-.1, .06, .05][i] if i >= 0 else .05)
for m, w in (("shin_f", 1.0), ("shin_h", 1.0)):
    bar(m, [(-.045, .040, .045, 0), (.0, .068, .075, 0), (.05, .062, .068, 0), (.07, .046, .055, .0), (.22, .040, .050, .005), (.33, .050, .058, .012)], ["brass", "brass", "iron", "iron", "iron", "iron"], .9)
    if m == "shin_h": blade(m, (0, .02, -.03), (0, -.55, -1), .17, .050, (1, 0, 0))   # a spur at the heel
    q = b.part(m, .95, 1.1); q.loft([[c + X * x * w_ + f * y * h for x, y in ((-1, -.2), (-.6, .8), (.6, .8), (1, -.2), (.7, -1), (-.7, -1))] for c, w_, h, f in ((A(0, .345, -.035), .055, .050, A(0, -.84, .54)), (A(0, .375, .03), .090, .060, A(0, -.86, .50)), (A(0, .420, .110), .080, .045, A(0, -.87, .48)))], "iron", Z, tones=lambda i, k: [.0, .12, .02, -.1, -.2, -.1][k])
    for x in (-1, 0, 1): q = b.part(m, .7, 1.2); q.loft(tube([(.056 * x, .395, .085), (.066 * x, .420, .155), (.072 * x, .475, .215)], [.030, .029, .003], 5, Y, .9), "tooth", None, lines=[.5, .8, .3], soft=True)

if __name__ == "__main__": b.finish("hound", RAMPS, 1024, bend=52)
