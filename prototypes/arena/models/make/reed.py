"""The Reed Sniper in brush and ink.
    python reed.py
Writes models/reed.glb (body, head, eyes, leaf, thigh, shin) and models/reed.png. A grasshopper grown from bamboo, the oldest thing ever painted with brush and ink: legs like canes, wings like bamboo leaves, and a long blowpipe with one eye behind it."""
from brush import *
Y = A(0, 1, 0); Z = A(0, 0, 1); X = A(1, 0, 0)
JADE = dict(ramp=["04142c", "082c44", "0c4e5c", "18786c", "44a87c", "98d89c", "eefad0"], ink="040e1c", light=(.28, .05, .08), base=.38, scratch=.6)
UNDER = dict(ramp=["04102a", "0a2040", "123a56", "205a68", "3e8480", "80b8a0"], ink="040e1c", light=(.14, .05, .05), base=.34, shine=.3, scratch=.3)
CANE = dict(ramp=["3a2440", "705054", "ac8c58", "dcc46c", "f6e8a4", "fffce0"], ink="120a18", light=(.20, .04, .06), base=.56, scratch=.7)
NODE = dict(ramp=["341c38", "644048", "986c48", "c89c54", "ecd084", "fff4c4"], ink="120a18", light=(.16, .04, .05), base=.50, scratch=.1)
LEAF = dict(ramp=["082430", "104a40", "24784a", "5cac54", "aad870", "f0f8b8"], ink="06101a", light=(.12, .03, .06), base=.52, scratch=.7)
LEG = dict(ramp=["04142c", "082a44", "0e4658", "1c6c6c", "409a80", "88cca0", "e8f8d0"], ink="040e1c", light=(.12, .03, .06), base=.44, scratch=.4)
BLACK = dict(ramp=["040a18", "060f20", "0a1a2c", "122c40"], ink="040a18", light=(.1, .05, .05), shine=0, scratch=0, base=.3)
EYE = dict(ramp=["d84c04", "ff840c", "ffae1c", "ffd860", "fff8d8"], ink="3a1408", light=(.05, .1, .05), shine=0, scratch=0, base=.5)
RAMPS = dict(jade=JADE, under=UNDER, cane=CANE, node=NODE, leaf=LEAF, leg=LEG, black=BLACK, eye=EYE)
b = Body(11, .72); ring = ringer(3, .005)

# --- the body: five cases, one growing out of the other, like a shoot of bamboo. Each has a pale lip
half = lambda w, t, d: [(0, t, 0), (.62 * w, t - .05 * (t - d), 0), (w, d + .52 * (t - d), 0), (.66 * w, d + .06 * (t - d), 0), (0, d, 0)]
ROWS = [(-.24, .09, 1.30, 1.10), (-.02, .195, 1.41, 1.00), (.20, .20, 1.38, .96), (.38, .165, 1.29, .97), (.54, .115, 1.20, .98), (.76, .012, 1.10, 1.06)]
for i, (q0, q1) in enumerate(zip(ROWS, ROWS[1:])):
    k0 = 1.0 if i == 0 else .80; mid = (q0[2] + q0[3]) / 2; z0 = q0[0] - (.02 if i else 0); m1 = (q1[2] + q1[3]) / 2; g = 1.10 if i < 4 else 1.0; e = lambda f, q, m, z: ring(z, half(q[1] * f, m + (q[2] - m) * f, m + (q[3] - m) * f)); rows = [e(k0, q0, mid, z0), e(g, q1, m1, q1[0] - .035)] + ([e(g * 1.04, q1, m1, q1[0] - .030), e(g * 1.02, q1, m1, q1[0] + .004), e(.78, q1, m1, q1[0] + .004)] if i < 4 else [e(1, q1, m1, q1[0])])
    p = b.part("body", .95); p.loft(rows, lambda i2, k: ("under" if k in (3, 4) else "jade") if i2 < 1 else "node", Z, tones=lambda i2, k: ({0: .10, 7: .04, 1: -.06, 6: -.14, 2: -.20, 5: -.26}.get(k, 0)) * (1 if i2 < 1 else .6))
# --- the leaves on its back: three that stand still, two it moves (mesh "leaf", along +y from the joint)
def blade(mesh, at, R, l, w, bend, stuff="leaf", line=1.0, dense=1.0):
    """A bamboo leaf: narrow foot, widest low down, a long point. Folded along the middle."""
    q = b.part(mesh, line, dense); s0 = len(q.V); rows = [(0, .10, 0), (.10, .55, .01), (.30, 1.0, .10), (.62, .62, .42), (.88, .22, .82), (1.0, .02, 1.05)]
    ids = q.loft([[A(-w * f, l * t, bend * c - w * f * .5), A(0, l * t, bend * c + .012), A(w * f, l * t, bend * c - w * f * .5), A(0, l * t, bend * c - .012)] for t, f, c in rows], stuff, Y, lines=[.6, .8, 1, .9, .6, .25], soft=True, tones=lambda i, k: [.06, -.12, -.24, -.18][k]); q.move(s0, R, at)
    for k in range(1, 5): q.seam(ids[k][1], ids[k + 1][1], .6) if k < 5 else None
blade("body", (0, 1.38, .16), turn(34, 0, 0), .60, .062, .10, "cane"); blade("body", (.07, 1.35, .24), turn(52, 0, -20), .46, .060, .08); blade("body", (-.07, 1.35, .24), turn(50, 0, 22), .42, .060, .08)
blade("leaf", (0, -.02, 0), np.eye(3), .90, .105, .16); blade("leaf", (.02, .06, .015), turn(16, 0, -22), .56, .072, .10)

# --- the head, about its joint (0, 1.24, -.26): small, a single eye on top, and the pipe it looks along
p = b.part("head", .95, 1.1); p.loft([ring(z, half(w, t, d)) for z, w, t, d in ((.15, .10, .08, -.10), (.02, .165, .155, -.15), (-.12, .15, .13, -.15), (-.22, .085, .055, -.105))], lambda i, k: "under" if k in (3, 4) else "jade", Z, tones=lambda i, k: {0: .08, 7: .02, 2: -.18, 5: -.22}.get(k, 0))
def round_(c, r, d, u, n): w = np.cross(d, u); return [c + (u * np.cos(a) + w * np.sin(a)) * r for a in 2 * np.pi * np.arange(n) / n]
o = unit(A(0, .62, -.78)); c = A(0, .150, -.075); u = X
q = b.part("head", 1.0, 1.1); q.loft([round_(c + o * h, r, o, u, 10) for h, r in ((-.10, .10), (-.02, .150), (.040, .150), (.055, .112))], "black", "round")
q = b.part("eyes", .3, 1.6); q.loft([round_(c + o * h, r, o, u, 10) for h, r in ((-.02, .116), (.055, .116), (.100, .080), (.115, .030))], "eye", "round", round=lambda i, k: i > 0)
q = b.part("head", .0, 1.4); q.loft([[c + o * h + u * x * f + np.cross(o, u) * y * f for x, y in ((0, -.085), (.020, 0), (0, .085), (-.020, 0))] for h, f in ((.05, 1), (.122, 1), (.126, .7))], "black", o)   # a slit of a pupil
q = b.part("head", 1.0, 1.1); lid = [c + A(np.cos(a) * .158, 0, 0) + np.cross(u, o) * -np.sin(a) * .150 * np.sign(np.cross(u, o)[1]) * -1 + o * (.045 + .035 * np.sin(a)) for a in np.radians((-8, 28, 62, 90, 118, 152, 188))]; q.loft(tube(lid, [.020, .040, .050, .054, .050, .040, .020], 5, o, .8), "jade", None, soft=True, tones=lambda i, k: [.10, .0, -.14, -.16, .04][k])   # a heavy lid over it
# the pipe: a cane with four joints, tied on under its chin
def cane(mesh, z0, z1, r0, r1, n, at, stuff="cane"):
    rows = [(z0, r0 * .92)]; cut = [z0 + (z1 - z0) * f for f in n]
    for z in cut: r = np.interp(z, sorted((z0, z1)), (r0, r1) if z0 < z1 else (r1, r0)); rows += [(z + .030, r * .94), (z + .014, r * 1.30), (z - .014, r * 1.30), (z - .030, r * .94)]
    rows += [(z1, r1)]; p = b.part(mesh, .95, 1.1); ids = p.loft([[A(np.cos(a) * r + at[0], np.sin(a) * r + at[1], z) for a in np.radians(np.arange(8) * 45 + 22.5)] for z, r in rows], lambda i, k: stuff if i % 4 == 0 else "node", Z, tones=lambda i, k: [.0, .10, .10, .0, -.16, -.26, -.26, -.16][k]); return ids
P0 = (0, -.045); cane("head", .06, -1.00, .070, .066, (.18, .44, .72), P0)
p = b.part("head", 1.0, 1.1); p.loft([[A(np.cos(a) * r, np.sin(a) * r + P0[1], z) for a in np.radians(np.arange(8) * 45 + 22.5)] for r, z in ((.070, -.985), (.112, -1.045), (.112, -1.075), (.070, -1.08), (.062, -1.02))], lambda i, k: "node" if i < 3 else "black", "round", caps=False)
p = b.part("head", .0, .8); p.loft([[A(np.cos(a) * .066, np.sin(a) * .066 + P0[1], z) for a in np.radians(np.arange(8) * 45 + 22.5)] for z in (-1.00, -1.045)], "black", Z)
p = b.part("eyes", .3, 1.2); p.loft([[A(np.cos(a) * r, np.sin(a) * r + P0[1], z) for a in np.radians(np.arange(8) * 45 + 22.5)] for r, z in ((.066, -.585), (.098, -.600), (.098, -.665), (.066, -.680))], "eye", "round")   # the ring that glows
for k, z in enumerate((-.13, -.165, -.20)): p = b.part("head", .7, 1.2); p.loft([[A(np.cos(a) * (.082 + .016 * np.cos(t)), np.sin(a) * (.082 + .016 * np.cos(t)) + P0[1], z + .018 * np.sin(t) + .012 * np.cos(a + k)) for t in np.radians(np.arange(4) * 90)] for a in np.radians(np.arange(10) * 36)], "node", None, loop=True)
blade("head", (.055, .02, -.36), turn(-62, -26, -30), .26, .036, .05); blade("head", (.05, .0, -.38), turn(-30, 0, -74), .20, .030, .04)   # a sprig that still grows on it
for s in (-1, 1): blade("head", (.055 * s, -.13, -.12), turn(-152, 0, 16 * s), .30, .040, -.05, "cane", .85)   # and an old man's beard

# --- a leg: canes too, along +y from the joint, +z is the outside. Pale joints, and a pale foot you can see on any floor
def bar(mesh, rows, line=.85): q = b.part(mesh, line, 1.0); q.loft([[A(np.sin(a) * r, y, np.cos(a) * r) for a in np.radians(np.arange(6) * 60 + 30)] for y, r, st in rows], lambda i, k: rows[max(i, 0)][2], Y, tones=lambda i, k: [-.02, -.16, -.20, -.12, .04, .12][k])
bar("thigh", [(-.05, .030, "leg"), (.02, .062, "leg"), (.24, .050, "node"), (.255, .064, "node"), (.285, .064, "node"), (.30, .048, "leg"), (.53, .042, "node"), (.60, .030, "node")])
bar("shin", [(-.055, .034, "node"), (-.03, .062, "node"), (.03, .062, "node"), (.055, .044, "leg"), (.40, .037, "node"), (.415, .055, "node"), (.445, .055, "node"), (.46, .036, "leg"), (.80, .030, "node"), (.815, .047, "node"), (.845, .047, "node"), (.86, .030, "cane"), (1.10, .021, "cane"), (1.30, .003, "cane")])

if __name__ == "__main__": b.finish("reed", RAMPS, 512, bend=50)
