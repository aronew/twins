"""The Kettle Toad in brush and ink.
    python toad.py
Writes models/toad.glb (body, head, eyes, throat, hind_l, hind_r, pot, bomb) and models/toad.png. Round, warty, in a bad mood, with a striped pot of bombs tied to its back."""
from brush import *
Y = A(0, 1, 0); Z = A(0, 0, 1); X = A(1, 0, 0)
SKIN = dict(ramp=["0c1a26", "173430", "2a5436", "497a38", "78a042", "b2ca62", "ecf4b4"], ink="08100f", light=(.21, .04, .15), base=.41, scratch=.35)
BELLY = dict(ramp=["4a3a4a", "7a6460", "b09a78", "dcc694", "f4e6ba", "fffbe4"], ink="140e10", light=(.17, .04, .07), base=.50, scratch=.2)
CREAM = dict(ramp=["4a3444", "7c5c56", "b4926e", "dcc08e", "f2e0b4", "fffae2"], ink="140a0e", light=(.12, .05, .06), base=.52, scratch=.5)
RUST = dict(ramp=["200c22", "3c1829", "60292e", "843e36", "a85c44", "d2946a"], ink="140a0e", light=(.12, .05, .06), base=.44, scratch=.5)
WOOD = dict(ramp=["2c1828", "523036", "80543f", "b0834e", "d8b472", "f6e2ac"], ink="140a0e", light=(.16, .04, .07), base=.50, scratch=1.0)
DARK = dict(ramp=["0a0612", "140a1c", "201028", "321a34", "4a2a42"], ink="0a0612", light=(.1, .03, .04), base=.30, shine=0, scratch=0)
ROPE = dict(ramp=["341c26", "603c34", "946640", "c6985a", "ecd090", "fff2c8"], ink="140a0e", light=(.18, .03, .08), base=.48, scratch=0)
EYE = dict(ramp=["b43c04", "ec7004", "ff960e", "ffc438", "fff2b4"], ink="2a0c08", light=(.12, .05, .04), shine=0, scratch=0, base=.5)
BLACK = dict(ramp=["080310", "0b0414", "140822", "1e0e30"], ink="080310", light=(.1, .05, .05), shine=0, scratch=0, base=.3)
BLUE = dict(ramp=["14205a", "20488e", "2f76bc", "4ca4de", "90d4f4", "f0fcff"], ink="080c1e", light=(.22, .05, .13), base=.38, scratch=0, shine=.8)
BAND = dict(ramp=["4c1a10", "92360c", "d4600c", "f88c1c", "ffc060", "fff0c4"], ink="1a0808", light=(.20, .05, .06), base=.46, scratch=0)
RAMPS = dict(skin=SKIN, belly=BELLY, cream=CREAM, rust=RUST, wood=WOOD, dark=DARK, rope=ROPE, eye=EYE, black=BLACK, blue=BLUE, band=BAND)
b = Body(21, 1.05)

# --- the body: low, wide, sagging. Green above, cream below
N = 14
p = b.part("body", 1.15); p.loft(egg([(-.62, .16, .50, .26, .38), (-.52, .36, .66, .16, .38), (-.30, .55, .88, .08, .38), (.02, .67, 1.00, .06, .38), (.32, .68, .94, .07, .38), (.56, .54, .76, .11, .37), (.74, .30, .56, .20, .37), (.80, .10, .44, .30, .37)], N, .92), lambda i, k: "belly" if k in (5, 6, 7, 8) else "skin", Z, round=True)
# --- the arms: thick, elbows out, hands turned in, four pale fingers
def fingers(m, at, spots, r=.050, line=.85):
    for x, z in spots: q = b.part(m, line, 1.0); e = A(at[0] + x, .045, at[2] + z); q.loft(tube([at, (at + e) / 2 + Y * .02, e, e + (e - at) * A(1, 0, 1) * .22], [r * 1.05, r * .80, r * 1.25, r * .5], 6, (0, 1, 0), .8), lambda i, k: "belly" if i != 0 else "skin", None, round=True)
for s in (-1, 1):
    p = b.part("body", 1.0); p.loft(tube([(.44 * s, .52, -.30), (.62 * s, .44, -.36), (.71 * s, .27, -.42), (.64 * s, .11, -.60), (.61 * s, .06, -.66)], [.14, .185, .155, .105, .07], 8, Y), "skin", None, round=True)
    fingers("body", A(.62 * s, .07, -.63), [(-.13 * s, -.12), (-.02 * s, -.19), (.10 * s, -.15), (.17 * s, -.04)])
    for at, r in (((.72 * s, .42, -.44), .034), ((.76 * s, .28, -.40), .026), ((.70 * s, .30, -.55), .024)): b.wart("body", at, r)

# --- the head, about its joint (0, .72, -.20): as wide as the body, a long mouth that hangs down at the ends
p = b.part("head", 1.1); ids = p.loft(egg([(.24, .30, .20, -.24, -.06), (.10, .50, .27, -.26, -.06), (-.12, .58, .28, -.25, -.06), (-.33, .54, .20, -.22, -.055), (-.49, .40, .10, -.17, -.045), (-.58, .20, .02, -.11, -.035), (-.605, .06, -.02, -.06, -.035)], N, .90), lambda i, k: "belly" if k in (4, 5, 6, 7, 8, 9) else "skin", Z, round=lambda i, k: k in (4, 5, 6, 7, 8, 9))
for s in (-1, 1):
    b.mark("head", [(.585 * s, -.16, -.02), (.575 * s, -.09, -.12), (.545 * s, -.065, -.30), (.40 * s, -.055, -.49), (.20 * s, -.045, -.58), (.0, -.04, -.61)], .020, far=.2)   # the mouth
    b.mark("head", [(.600 * s, -.20, .02), (.56 * s, -.13, .01)], .014, far=.2); b.mark("head", [(.085 * s, .055, -.58), (.115 * s, .075, -.55)], .012, far=.2)   # its corner; a nostril
    # an eye like a ball on top, a heavy lid pulled down to the middle
    c = A(.335 * s, .235, -.17); q = b.part("head", 1.05, 1.1); s0 = len(q.V); q.loft(egg([(-.185, .05, .03, -.03, 0), (-.15, .125, .10, -.10, 0), (-.05, .19, .17, -.17, 0), (.07, .19, .165, -.17, 0), (.17, .11, .09, -.10, 0), (.20, .03, .02, -.02, 0)], 10), "skin", Z, round=True); q.move(s0, turn(-6, 0, 0), c)
    o = unit(A(.50 * s, .16, -.85)); u = unit(np.cross(Y, o)) * -s; w = unit(np.cross(o, u)); w = w * np.sign(w[1]); m = c + o * .165; u = u * np.sign(u[0] * -s) if abs(u[0]) > 1e-6 else u   # u: to the middle of the face
    lens = lambda f, h, up, dx=0, dy=0: [m + u * (np.cos(k) * .128 * f + dx) + w * (min(np.sin(k) * .118 * f, (.048 - np.cos(k) * .040) * up) + dy) + o * h for k in np.radians(np.arange(12) * 30)]
    q = b.part("head", .7, .9); q.loft([lens(1.28, -.09, 1.6), lens(1.24, .000, 1.6), lens(1.0, .010, 1.0)], "black", u)
    q = b.part("eyes", .3, 1.8); q.loft([lens(.98, -.03, 1.0), lens(.98, .016, 1.0), lens(.62, .034, 1.0)], "eye", u, round=lambda i, k: i > 0)
    q = b.part("head", .0, 1.3); q.loft([[m + u * (np.cos(k) * .072 * f + .006) + w * (np.sin(k) * .026 * f - .012) + o * h for k in np.radians(np.arange(8) * 45)] for f, h in [(1, .0), (1, .044), (.6, .046)]], "black", u)   # a pupil lying down
    q = b.part("head", .0, 1.0); g = m + u * .030 + w * .020; q.loft([[g + u * np.cos(k) * .018 + w * np.sin(k) * .016 + o * h for k in np.radians(np.arange(5) * 72)] for h in (.02, .049)], "belly", u)   # a spark of light in it
    q = b.part("head", .95, 1.1); q.loft(tube([m + u * -.175 + w * .075 - o * .06, m + u * -.09 + w * .098 + o * .020, m + u * .03 + w * .062 + o * .036, m + u * .15 + w * -.005 + o * -.01], [.030, .060, .062, .024], 7, w, .85), "skin", None, round=True)   # the lid
    for at, r in (((.50 * s, .10, .0), .036), ((.55 * s, .02, -.16), .026), ((.36 * s, .10, -.42), .022), ((.16 * s, .22, -.12), .030), ((.12 * s, .27, .06), .036), ((.28 * s, .14, -.42), .018), ((.44 * s, .18, .08), .026)): b.wart("head", at, r, .14)
b.wart("head", (0, .27, -.10), .024, .14)
for s in (-1, 1):
    for x, y, z, r in ((.58, .72, .06, .050), (.62, .62, .22, .040), (.50, .84, .18, .034), (.66, .56, .06, .030), (.44, .86, .02, .040), (.60, .66, .40, .042), (.42, .78, .52, .034), (.28, .72, .64, .030), (.52, .80, -.12, .030)): b.wart("body", (x * s, y, z), r, .16)

# --- the throat, about its joint (0, .60, -.46). It swells before it throws
p = b.part("throat", 1.0); p.loft(egg([(-.235, .10, -.04, -.13, -.08), (-.19, .24, .01, -.20, -.10), (-.06, .38, .035, -.26, -.11), (.10, .42, .04, -.27, -.11), (.22, .30, .02, -.20, -.09), (.28, .10, -.02, -.10, -.06)], 12), "belly", Z, round=True)
for y, w in ((-.12, .30), (-.18, .22)): b.mark("throat", [(-w, y, -.10), (-w * .4, y - .035, -.19), (w * .3, y - .03, -.19), (w * .9, y + .005, -.12)], .008, far=.2)

# --- the hind legs, about their joints (±.58, .42, .30): folded, knees up, long feet
for s, m in ((-1, "hind_l"), (1, "hind_r")):
    p = b.part(m, 1.1); s0 = len(p.V); p.loft(egg([(-.36, .07, .07, -.07, 0), (-.29, .16, .17, -.16, 0), (-.10, .235, .27, -.26, 0), (.12, .25, .28, -.27, 0), (.28, .17, .19, -.18, 0), (.35, .06, .07, -.07, 0)], 10), "skin", Z, round=True); p.move(s0, turn(-24, 14 * s, 0), (.10 * s, .02, .02))
    p = b.part(m, 1.0); p.loft(tube([(.20 * s, .06, -.24), (.24 * s, -.10, -.02), (.22 * s, -.27, .20), (.18 * s, -.345, .23), (.20 * s, -.36, .08), (.24 * s, -.375, -.14)], [.09, .125, .100, .075, .070, .062], 8, X), "skin", None, round=True)
    for x, z in ((-.10, -.24), (.02, -.31), (.15, -.26), (.22, -.12)):
        a = A(.23 * s, -.37, -.10); e = A((.23 + x) * s, -.385, -.10 + z); q = b.part(m, .85); q.loft(tube([a, (a + e) / 2 + Y * .015, e, e + (e - a) * .16], [.052, .042, .060, .024], 6, Y, .75), lambda i, k: "belly" if i != 0 else "skin", None, round=True)
    for x, y, z, r in ((.33, .14, .04, .044), (.34, .02, .14, .034), (.32, .10, -.12, .030), (.24, .24, .06, .034), (.35, -.02, .0, .026), (.28, -.16, .10, .024)): b.wart(m, (x * s, y, z), r, .16)

# --- the pot, about its joint (0, .86, .40): fat, striped, a wooden rim, tied on with rope. Dark inside
M = 16
p = b.part("pot", 1.2, 1.0); ids = p.loft(turned([(.0, -.30), (.26, -.29), (.46, -.15), (.555, .04), (.52, .20), (.43, .32)], M), lambda i, k: "wood" if i < 1 else "cream" if k % 2 else "rust", Y, round=lambda i, k: (i > 0) * (1 + k), tones=lambda i, k: [-.3, -.16, -.02, .06, -.12][i])
for i in range(1, 5):
    for k in range(M): p.seam(ids[i][k], ids[i + 1][k], .55) if k % 2 else p.seam(ids[i][k], ids[i + 1][k], .8)
p = b.part("pot", 1.15, 1.0); ids = p.loft(turned([(.40, .27), (.555, .29), (.575, .42), (.54, .455), (.42, .455), (.40, .40)], M, 0), "wood", "round", loop=True, tones=lambda i, k: [-.25, -.02 + .05 * (k % 3 - 1), .10, .16, -.20, -.30][i])
for i in (1, 2, 3, 4):
    for k in range(M): p.seam(ids[i][k], ids[i][(k + 1) % M], [0, .9, .7, .8, 1.1][i])
for k in range(0, M, 1): x, z = np.cos(2 * np.pi * (k + .3) / M), np.sin(2 * np.pi * (k + .3) / M); b.mark("pot", [(x * .56, .30, z * .56), (x * .575, .41, z * .575)], .008, far=.1)
p = b.part("pot", .0, .7); p.loft(turned([(0, .22), (.42, .24), (.425, .36), (.40, .37), (0, .32)], M), "dark", "round")
q = np.arange(20) / 20 * 2 * np.pi; hoop = [A(np.cos(k) * .565, -.075 + .022 * np.sin(3 * k + 1), np.sin(k) * .565) for k in q]
p = b.part("pot", .9, 1.2); p.loft([[c + (unit(c * A(1, 0, 1)) * np.cos(t) + Y * np.sin(t)) * .050 for t in np.radians(np.arange(6) * 60)] for c in hoop], "rope", None, loop=True, round=True)
for k in range(30):
    t = 2 * np.pi * k / 30; t2 = t + .13; f = lambda t, y, r: A(np.cos(t) * r, -.075 + .022 * np.sin(3 * t + 1) + y, np.sin(t) * r); b.mark("pot", [f(t, -.048, .590), f(t + .065, .0, .615), f(t2, .048, .590)], .009, far=.06)
for s in (-1, 1):   # what holds it on
    p = b.part("pot", .9, 1.1); g = [A(.46 * s, .16, -.24), A(.56 * s, .04, -.33), A(.645 * s, -.15, -.38), A(.66 * s, -.34, -.38)]; p.loft(tube(g, [.050, .056, .056, .045], 6, X), "wood", None, round=True, tones=lambda i, k: -.10)
    for a0, a1 in zip(g, g[1:]):
        for f in (.15, .45, .75): m = a0 + (a1 - a0) * f; b.mark("pot", [m + A(-.055 * s, .02, -.03), m + A(0, .055, -.05), m + A(.055 * s, .01, .0)], .009, far=.08)

# --- a bomb, one metre wide from the middle: the game makes it small. Blue, an orange band, a cap, a bit of cord
p = b.part("bomb", 1.0, .30); pr = [(0, -1), (.45, -.89), (.80, -.60), (.985, -.17), (.985, .17), (.80, .60), (.45, .89), (0, 1)]; ids = p.loft(turned(pr, 14), lambda i, k: "band" if i == 3 else "blue", "round", round=lambda i, k: 1 if i < 3 else 2 if i == 3 else 3)
for i in (3, 4):
    for k in range(14): p.seam(ids[i][k], ids[i][(k + 1) % 14], 4.0)
p = b.part("bomb", .9, .30); p.loft(turned([(0, .86), (.36, .88), (.36, 1.14), (.29, 1.20), (0, 1.20)], 8), "blue", "round", tones=lambda i, k: [-.2, -.12, .1, .16][i])
p = b.part("bomb", .7, .34); p.loft(tube([(0, 1.15, 0), (.04, 1.36, 0), (.20, 1.54, .04), (.42, 1.56, .06), (.58, 1.68, .04)], [.085, .080, .075, .07, .05], 5, Z), "rope", None, round=True)

if __name__ == "__main__": b.finish("toad", RAMPS, 1024, bend=66)
