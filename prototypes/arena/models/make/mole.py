"""The Burrower in brush and ink.
    python mole.py
Writes models/mole.glb (body, head, eyes, drill, arm_l, arm_r, thigh, shin, mound, glow) and models/mole.png. A mole built like a miner: roof tiles of armour down its back, shovels for hands, a drill with a deep thread for a nose. Under the floor only the drill sticks out, like a fin."""
from brush import *
Y = A(0, 1, 0); Z = A(0, 0, 1); X = A(1, 0, 0)
FUR = dict(ramp=["1c0a24", "421630", "76282e", "a8442e", "d4703a", "f0ac6c", "ffeac4"], ink="12060e", light=(.20, .05, .16), base=.37, scratch=1.1)
TUFT = dict(ramp=["1c0a24", "421630", "6e242e", "983c2e", "c05e36", "e08c50"], ink="12060e", light=(.16, .04, .10), base=.36, shine=0, scratch=.2)
BELLY = dict(ramp=["3c1c30", "6c3c40", "a87058", "dca880", "f6d8ac", "fff4d8"], ink="12060e", light=(.16, .05, .08), base=.48, scratch=.5)
PLATE = dict(ramp=["0a0620", "181038", "2c2058", "4a3a80", "7462a4", "ac9ccc", "ece4f4"], ink="08040f", light=(.26, .05, .08), base=.38, scratch=.6)
RIM = dict(ramp=["4a2a3c", "84504a", "bc845a", "e4b878", "fae4b4", "fffbe8"], ink="12060e", light=(.12, .04, .05), base=.50, scratch=.2)
CLAW = dict(ramp=["3c2a4c", "74606c", "b4a08e", "e2d0ac", "f8ecc8", "fffdf0"], ink="140a14", light=(.18, .06, .05), scratch=.25, base=.58)
STEEL = dict(ramp=["14163c", "2c3a70", "5474a4", "8cb4d0", "c4e4ec", "ffffff"], ink="080818", light=(.20, .05, .05), base=.50, scratch=.3)
EARTH = dict(ramp=["120a28", "281c44", "44345e", "6a5880", "9a88a6", "d2c4d2"], ink="0a0616", light=(.26, .04, .12), base=.42, scratch=.8)
FACE = dict(ramp=["080516", "120a20", "1e1430", "302044", "483060"], ink="06040e", light=(.12, .05, .04), shine=0, base=.32)
EYE = dict(ramp=["d84c04", "ff840c", "ffae1c", "ffd860", "fff8d8"], ink="3a1408", light=(.05, .1, .05), shine=0, scratch=0, base=.5)
RAMPS = dict(fur=FUR, tuft=TUFT, belly=BELLY, plate=PLATE, rim=RIM, claw=CLAW, steel=STEEL, earth=EARTH, face=FACE, eye=EYE)
b = Body(13, .95)

# --- the body: a wedge, all shoulders. Fur, one skin
N = 14
p = b.part("body", 1.05); p.loft(egg([(-.62, .20, .72, .34, .54), (-.50, .40, .92, .22, .54), (-.22, .56, 1.04, .12, .53), (.10, .57, 1.02, .10, .51), (.42, .47, .84, .13, .47), (.66, .28, .62, .22, .43), (.76, .08, .48, .34, .41)], N, .92), lambda i, k: "belly" if k in (6, 7, 8) else "fur", Z, round=True)
def tuft(m, at, d, l, w=.075, stuff="tuft", flat=(0, 1, 0)):
    """A lock of fur that stands off, so its outline is not smooth."""
    at = np.asarray(at, float); d = unit(np.asarray(d, float)); q = b.part(m, .8, 1.0); q.loft(tube([at - d * .05, at + d * l * .35, at + d * l], [w, w * .85, .004], 4, flat, .55), stuff, None, lines=[.4, .8, .3], soft=True, tones=lambda i, k: [.05, -.08, -.10, .02][k])
for s in (-1, 1):
    for x, y, z, dx, dy, dz, l in ((.53, .42, -.02, .8, -.5, .5, .24), (.54, .40, .20, .7, -.5, .7, .24), (.47, .36, .40, .6, -.4, .9, .24), (.33, .34, .60, .5, -.3, 1.0, .24), (.14, .36, .72, .2, -.25, 1.0, .24)): tuft("body", (x * s, y, z), (dx * s, dy, dz), l, .085)
tuft("body", (0, .50, .72), (0, .25, 1), .30, .07)

# --- five plates down its back, like roof tiles. Each has a pale, worn edge that comes to a point behind
ring = ringer(5, .008)
def plate(m, z0, z1, w0, w1, t0, t1, side0, side1, point=.10, thick=.055):
    """From z0 (tucked under the one before it) to z1 (standing off the back). w: half as wide; t: its ridge; side: how low its edges hang."""
    def half(w, t, s, dz, o): return [(0, t + o, dz * 1.0), (.46 * w, t - .16 * (t - s) + o, dz * .62), (.86 * w, t - .55 * (t - s) + o * .8, dz * .18), (w, s, -dz * .15)]
    def shell(z, w, t, s, dz, o): return ring(z, half(w + o * .5, t, s, dz, o) + [(x * .90, y - thick, d) for x, y, d in half(w, t, s, dz, 0)[::-1]])
    q = b.part(m, 1.1, 1.0); rows = [shell(z0, w0, t0, side0, 0, 0), shell(z0 + (z1 - z0) * .87, w0 + (w1 - w0) * .9, t0 + (t1 - t0) * .9, side0 + (side1 - side0) * .9, point * .88, .010), shell(z1, w1, t1, side1, point, .016), shell(z1 + .012, w1 * .97, t1 - .045, side1 + .02, point * .95, 0)]
    n = len(rows[0]); top = lambda k: k < 3 or k > n - 4
    ids = q.loft(rows, lambda i, k: ("rim" if i >= 1 else "plate") if top(k) else "face", Z, tones=lambda i, k: ({0: .10, 1: -.02, 2: -.16}.get(min(k, n - 1 - k), -.1) - (.05 if k > n // 2 and i < 1 else 0)) if top(k) else -.2)
    for k in range(n):
        if top(k): q.seam(ids[1][k], ids[1][(k + 1) % n], .9)
plate("body", .44, .80, .24, .30, .76, .72, .40, .34, .12)
plate("body", .22, .56, .36, .43, .92, .90, .46, .40, .12)
plate("body", .00, .34, .44, .52, 1.02, 1.05, .52, .46, .12)
plate("body", -.24, .12, .44, .56, 1.03, 1.15, .58, .52, .13)
plate("body", -.52, -.12, .30, .52, .88, 1.18, .62, .60, .14)

# --- the head, about its joint (0, .58, -.58): a hood of armour, a dark brow in front of it with two slits for eyes, a collar where the drill sits
p = b.part("head", .95); p.loft(egg([(.16, .31, .20, -.24, 0), (.0, .33, .235, -.26, -.01), (-.13, .30, .20, -.24, -.03), (-.23, .22, .10, -.17, -.03), (-.28, .13, .05, -.12, -.03)], 12), lambda i, k: "belly" if k in (5, 6, 7) else "face" if i > 0 else "fur", Z, round=lambda i, k: 1 if k in (5, 6, 7) else 2 if i > 0 else 3)
plate("head", .24, -.03, .29, .33, .27, .33, .06, .04, -.09, .05)
for s in (-1, 1):
    o = unit(A(.56 * s, .66, -.50)); u = unit(np.cross(Y, o)) * s; w = np.cross(o, u); w = w * np.sign(w[1]); u = u * np.sign(u[0] * s); c = A(.178 * s, .140, -.150); lens = [(-.125, -.052), (-.06, .030), (.09, .080), (.135, .040), (.07, -.048), (-.045, -.074)]
    for f, m, stuff, h0, h1, line in ((1.30, "head", "face", -.07, .012, .8), (1.0, "eyes", "eye", -.02, .034, .35)): q = b.part(m, line, 1.4); q.loft([[c + u * x * f * g + w * y * f * g + o * h for x, y in lens] for g, h in ((1, h0), (1, h1), (.6, h1 + .012))], stuff, u)
    for y, z, dx, l in ((-.02, .02, 1.0, .22), (-.11, -.04, .9, .20), (-.17, -.12, .6, .16)): tuft("head", (.29 * s, y, z), (dx * s, -.35, .45), l, .070)
p = b.part("head", 1.0, 1.1); ids = p.loft([[A(np.cos(a) * r, np.sin(a) * r - .02, z) for a in np.radians(np.arange(10) * 36 + 18)] for r, z in ((.17, -.20), (.225, -.225), (.235, -.285), (.16, -.305))], "rim", "round", tones=lambda i, k: [-.1, .05, -.12][i] - .10 * (k in (5, 6, 7, 8)))

# --- the drill, along +y from its foot: a deep thread that winds up to the point. The game turns it
T = 8; p = b.part("drill", 1.05, 1.15); R = []; steps = 6; H = .60
for j in range(steps):
    h = H * j / steps; r0 = .215 * (1 - .92 * (j / steps) ** 1.15); r1 = .215 * (1 - .92 * ((j + 1) / steps) ** 1.15) * .80
    for r, y in ((r0, h), (r0 * .94, h + H / steps * .30), (r1, h + H / steps * 1.02)): R.append([A(np.cos(a) * r, y + r * .42 * np.cos(a + .4 * j), np.sin(a) * r) for a in 2 * np.pi * (np.arange(T) + .5 * j) / T])
R.append([A(0, H + .055, 0) + A(np.cos(a), 0, np.sin(a)) * .003 for a in 2 * np.pi * np.arange(T) / T])
ids = p.loft(R, "steel", "round", tones=lambda i, k: [.14, -.02, -.34][i % 3], lines=[max(.3, 1 - .7 * i / len(R)) for i in range(len(R))])
for i in range(0, len(R) - 1, 3):
    for k in range(T): p.seam(ids[i][k], ids[i][(k + 1) % T], 1.0)

# --- the arms, about their joints (±.48, .62, -.28): a fat shoulder, a short forearm, a hand like a shovel with four long claws
for s, m in ((-1, "arm_l"), (1, "arm_r")):
    p = b.part(m, 1.1); p.loft(tube([(-.04 * s, .02, .06), (.08 * s, .04, .0), (.20 * s, -.06, -.06), (.27 * s, -.22, -.15), (.25 * s, -.36, -.26), (.23 * s, -.43, -.36)], [.10, .205, .215, .165, .140, .10], 8, Y), "fur", None, round=True)
    for x, y, z, dx, dy, dz, l in ((.36, -.10, -.02, 1, -.25, .5, .20), (.36, -.24, -.08, .9, -.35, .7, .20), (.20, -.26, .06, .3, -.7, .8, .20)): tuft(m, (x * s, y, z), (dx * s, dy, dz), l, .080)
    p = b.part(m, 1.0); p.loft([[c + A(x * w, y * h, 0) for x, y in ((-1, -.3), (-.6, .8), (.6, .8), (1, -.3), (.6, -1), (-.6, -1))] for c, w, h in ((A(.24 * s, -.41, -.28), .11, .08), (A(.235 * s, -.45, -.40), .185, .085), (A(.225 * s, -.48, -.50), .175, .060))], "belly", Z, tones=lambda i, k: [.0, .12, .0, -.1, -.2, -.1][k])
    for k in range(4):
        x = (k - 1.5) * .092; a = A((.228 + x * s * s) * 1, 0, 0); at = A(.228 * s + x, -.46, -.47); d = A(x * 1.1, 0, -1.0); l = [.36, .42, .42, .36][k]
        q = b.part(m, .9, 1.15); q.loft([[at + unit(d) * l * t + A(e * w, h + dy, 0) for e, h in ((-1, 0), (0, w * 1.15), (1, 0), (0, -w * .55))] for t, w, dy in ((-.10, .040, .0), (.18, .052, .045), (.62, .040, .020), (1.0, .003, -.115))], "claw", d, lines=[.6, .95, .85, .3], soft=True, tones=lambda i, k: [.06, .0, -.30, -.30][k])
    # a tile of armour on the shoulder
    q = b.part(m, 1.05); o = unit(A(.62 * s, .72, .05)); u = unit(np.cross(o, Z)) ; w = np.cross(o, u); c = A(.13 * s, .075, -.02); shape = [(-.17, -.10), (-.10, -.19), (.09, -.18), (.17, -.06), (.13, .17), (.0, .25), (-.13, .15)]
    q.loft([[c + u * x * f + w * y * f + o * h for x, y in shape] for f, h in ((.95, .06), (1.0, .125), (.80, .165), (.35, .185))], lambda i, k: "rim" if i in (0, 1) else "plate", w, tones=lambda i, k: [-.2, .05, .0][i] if i >= 0 else .1)

# --- the hind legs: short, along +y from the joint, +z is the outside. A flat foot with three claws
def bar(mesh, rows, stuff, line=.9): q = b.part(mesh, line, 1.0); q.loft([[A(np.sin(a) * w, y, np.cos(a) * d + o) for a in np.radians(np.arange(7) * 360 / 7)] for y, w, d, o in rows], stuff, Y, round=True)
bar("thigh", [(-.05, .08, .08, 0), (.03, .130, .130, 0), (.18, .125, .125, .01), (.30, .07, .07, 0)], "fur")
bar("shin", [(-.05, .06, .06, 0), (.03, .105, .105, .0), (.20, .080, .085, .0), (.33, .075, .080, .01), (.40, .06, .07, .02)], "fur")
for k in (-1, 0, 1): q = b.part("shin", .8, 1.1); q.loft(tube([(.045 * k, .345, .03), (.085 * k, .375, .13), (.115 * k, .425, .24)], [.040, .042, .003], 5, Y, .8), "claw", None, lines=[.6, .85, .3], soft=True)

# --- what you see of it when it digs: a ring of broken slabs that heave, and a glow between them
r = np.random.default_rng(3)
for k in range(8):
    a = 2 * np.pi * (k + r.uniform(-.15, .15)) / 8; d = A(np.cos(a), 0, np.sin(a)); w = np.cross(Y, d); s = r.uniform(.85, 1.2); lean = r.uniform(.35, .75); c = d * .50 + Y * -.10; up = unit(Y + d * lean); o = unit(np.cross(w, up))
    q = b.part("mound", .95, .8); base = [(-.20, 0), (.19, .02), (.23, .28), (.05, .48 + r.uniform(-.1, .1)), (-.18, .30)]; q.loft([[c + w * x * s * f + up * y * s * f + o * h for x, y in base] for f, h in ((.86, -.09), (1.0, .0), (.90, .07))], "earth", up, tones=lambda i, k: [-.16, .04][i] if i >= 0 else .1)
for k in range(7): a = 2 * np.pi * (k + .5) / 7 + r.uniform(-.2, .2); c = A(np.cos(a) * .74, .03, np.sin(a) * .74); q = b.part("mound", .8, .8); s = r.uniform(.07, .12); q.loft([[c + A(np.cos(t) * s * f, y * s, np.sin(t) * s * f) for t in np.radians(np.arange(5) * 72 + k * 20)] for f, y in ((.8, -.9), (1.1, .1), (.55, .9))], "earth", Y)
p = b.part("glow", .0, .5); p.loft(turned([(0, -.06), (.44, -.02), (.34, .10), (0, .13)], 9), "eye", "round")

for q in b.parts: q.V = [v * .92 for v in q.V]   # a touch smaller, all of it

if __name__ == "__main__": b.finish("mole", RAMPS, 1024, bend=62)
