"""The Bristle Beetle in brush and ink.
    python beetle.py
Writes models/beetle.glb (body, gems, head, eyes, thigh, shin) and models/beetle.png. The legs are one thigh and one shin; rig.gd uses each six times and bends them itself."""
from brush import *
Z = A(0, 0, 1); Y = A(0, 1, 0)
SHELL = dict(ramp=["12082c", "240f3c", "3e1444", "5e1b4a", "7e2a56", "ae5a70", "e6b8ac"], ink="0b0410", light=(.20, .05, .075), base=.40)
UNDER = dict(ramp=["0e0726", "190d34", "281142", "3a164a", "542252", "845068"], ink="0b0410", light=(.18, .05, .06), shine=.3, base=.38)
LEG = dict(ramp=["12082c", "240f3c", "3a1444", "561a4a", "742a56", "a65a70", "e4b6ac"], ink="0b0410", light=(.12, .03, .05), shine=.8, scratch=.4, base=.44)
HORN = dict(ramp=["3a2444", "5e5058", "8a726a", "b8a080", "dccaa2", "f8ecd0"], ink="150a14", light=(.20, .05, .05), scratch=.3, base=.50)
GEM = dict(ramp=["8a2a08", "c24c04", "ee7a06", "ff9c14", "ffc640", "fff0b0"], ink="4a1a08", light=(.05, .06, .16), shine=.7, scratch=0, base=.42)
EYE = dict(ramp=["e06408", "ff8c0c", "ffae1c", "ffd860", "fff8d8"], ink="4a1a08", light=(.05, .1, .05), shine=0, scratch=0, base=.5)
BLACK = dict(ramp=["080310", "0b0414", "140822", "1e0e30"], ink="080310", light=(.1, .05, .05), shine=0, scratch=0)
RAMPS = dict(shell=SHELL, under=UNDER, leg=LEG, horn=HORN, gem=GEM, eye=EYE, black=BLACK)
b = Body(7); wob = np.random.default_rng(11); W = lambda k=.010: wob.uniform(-k, k, 3)
def ring(z, half):
    """A slice through the body: the points of its right half from the ridge on top down to the middle below. Mirrored, and never quite even."""
    r = [A(x, y, z + dz) for x, y, dz in half]; l = [A(-x, y, z + dz) for x, y, dz in half[::-1] if x > 1e-6]; return [p + W() * [0 if abs(p[0]) < 1e-6 else 1, 1, 1] for p in r + l]

# --- the belly: dark, low, a little narrower than what covers it
p = b.part("body", .75); p.loft([ring(z, [(0, t, 0), (.62 * w, t, 0), (w, .52, 0), (.72 * w, d + .03, 0), (0, d, 0)]) for z, w, t, d in [(-.52, .20, .60, .42), (-.30, .36, .62, .34), (.06, .44, .62, .29), (.40, .42, .62, .31), (.66, .28, .62, .42), (.76, .12, .60, .50)]], "under", Z)
# --- two wing covers with a seam down the back. They hang over the belly
p = b.part("body", 1.0); st = [(-.22, .40, .95, .56), (.08, .60, 1.12, .47), (.52, .56, 1.06, .48), (.86, .24, .76, .60)]
ids = p.loft([ring(z, [(0, t, -.05 if i == 0 else 0), (.52 * w, t - .05, 0), (w, r + .42 * (t - r), .01), (.90 * w, r, 0), (0, r + .05, 0)]) for i, (z, w, t, r) in enumerate(st)], lambda i, k: "under" if k in (3, 4) else "shell", Z, tones=lambda i, k: {0: .12, 7: .06, 1: .02, 6: -.03, 2: -.17, 5: -.20}.get(k, 0) + (-.09 if i == 2 else 0))
for i in range(len(ids) - 1): p.seam(ids[i][0], ids[i + 1][0], .9)
# --- the shield over its neck: a raised middle, corners drawn out to the sides, a peak that lies on the wing covers
p = b.part("body", 1.15); ids = p.loft([ring(z, [(0, t, dz), (.46 * w, t - .03, dz * .5), (w, r + .36 * (t - r), .02), (.86 * w, r - .03, .03), (0, r, 0)]) for z, w, t, r, dz in [(-.70, .26, .70, .50, .02), (-.44, .52, 1.00, .44, .0), (-.10, .62, 1.17, .50, .15), (-.07, .54, 1.10, .55, .12)]], lambda i, k: "under" if k in (3, 4) else "shell", Z, tones=lambda i, k: {0: .13, 7: .06, 1: .0, 6: -.04, 2: -.16, 5: -.18}.get(k, 0) + (.05 if i == 1 else -.16 if i == 2 else -.04))
for r, w in ((0, 1.5), (2, 1.7)):
    for k in (0, 1, 2, 5, 6, 7): p.seam(ids[r][k], ids[r][(k + 1) % 8], w)   # heavy ink where it lies on the wing covers, and where the head comes out
# --- crystals: six sides, a slanted point, no two alike
def gem(at, h, r, lean, spin):
    p = b.part("gems", .60, 1.25); s = len(p.V); c = [A(np.cos(a) * r * f, y * h, np.sin(a) * r * f) for y, f in [(0, .80), (.52, 1.0)] for a in np.radians(spin + np.arange(6) * 60)]; lift = [0, .07, .02, -.05, .03, .09]; tip = A(r * .22, h, -r * .15)
    low, mid = c[:6], [q + Y * h * lift[k] for k, q in enumerate(c[6:])]; p.loft([low, mid, [tip] * 6], "gem", Y, tones=lambda i, k: [.04, -.20, -.02, -.28, .16, -.08][k] + (.30 if i == 1 else -.02), lines=[.6, .6, .3]); p.move(s, turn(*lean), at)
gem((0.0, .98, .15), .68, .125, (-7, 0, 3), 10); gem((-.24, .93, .30), .47, .095, (6, 0, 20), 35); gem((.24, .92, .38), .43, .092, (10, 0, -20), 5); gem((.03, .93, .58), .38, .085, (28, 0, -4), 50); gem((.21, .95, .06), .27, .066, (-10, 0, -16), 20)

# --- the head, about its own joint
p = b.part("head", 1.0, 1.3); p.loft([ring(z, [(0, t, 0), (.52 * w, t - .02, 0), (w, m, 0), (.72 * w, d, 0), (0, d, 0)]) for z, w, t, m, d in [(.14, .21, .15, .02, -.12), (-.10, .33, .24, .02, -.20), (-.36, .25, .11, -.05, -.21), (-.50, .11, -.06, -.12, -.19)]], lambda i, k: "under" if k in (3, 4) else "shell", Z, tones=lambda i, k: {0: .12, 7: .06, 2: -.12, 5: -.14}.get(k, 0))
for s in (-1, 1):
    q = b.part("head", .8, 1.3); q.loft(tube([(.13 * s, -.12, -.40), (.21 * s, -.19, -.54), (.17 * s, -.27, -.67), (.05 * s, -.30, -.73)], [.066, .070, .046, .004], 5), "shell", None, lines=[.8, .8, .7, .3], soft=True)   # jaws
    e = b.part("eyes", .5, 1.6); so = b.part("head", .9, .8); P0, P1, P2 = A(.13 * s, .092, -.36), A(.172 * s, .222, -.10), A(.33 * s, .02, -.10); P3 = A(.25 * s, -.05, -.36); o = np.cross(P1 - P0, P2 - P0); o = unit(o * np.sign(o[0] * s)); c = (P0 + P1 + P2 + P3) / 4 + A(0, -.012, -.025); u = unit(P0 - P2 + (P0 - P1) * .15); u = unit(u - o * (u @ o)); w = np.cross(o, u); w = w * np.sign(w[1])
    pts = [(-.150, .062), (-.05, .072), (.085, .024), (.155, -.044), (.03, -.068), (-.10, -.036)]   # slanted down to the middle: it always looks angry
    e.loft([[c + u * x * f + w * y * f + o * h for x, y in pts] for f, h in [(.98, -.02), (.98, .030), (.55, .048)]], "eye", u, soft=False)
    so.loft([[c + u * (x * f + .012) + w * y * f * 1.12 + o * h for x, y in pts] for f, h in [(1.5, -.06), (1.42, .010), (1.0, .018)]], "black", u)   # the eye glows out of a black hollow
h = b.part("head", 1.0, 1.3); h.loft(tube([(0, .02, -.26), (0, .13, -.50), (0, .30, -.66), (0, .52, -.72), (0, .76, -.66)], [.128, .118, .090, .055, .003], 6, (1, 0, 0), .86, 0), "horn", None, tones=lambda i, k: [-.02, .10, .06, .0, -.18, -.12][k], lines=[1, 1, .9, .7, .25], soft=True)

# --- a leg. Along +y from the joint; it bends towards -z... the outside is +z
def bar(mesh, rows, line=.95):
    q = b.part(mesh, line, 1.15); q.loft([[A(np.sin(a) * w, y, np.cos(a) * d + o) for a in np.radians(np.arange(6) * 60 + 30)] for y, w, d, o in rows], "leg", Y, tones=lambda i, k: [.20, -.02, -.20, -.26, -.12, .10][k] if k < 6 else 0)
bar("thigh", [(-.03, .050, .050, 0), (.05, .078, .080, 0), (.38, .088, .094, .010), (.50, .108, .116, .016), (.565, .090, .094, .010), (.60, .045, .045, 0)])
bar("shin", [(-.05, .050, .050, 0), (.02, .092, .094, .010), (.14, .098, .102, .012), (.52, .066, .070, .006), (.60, .098, .102, .008), (.67, .092, .096, .006)])
bar("shin", [(.63, .055, .057, 0), (.78, .050, .053, .004), (.92, .026, .028, .002), (1.07, .002, .002, 0)], .6)

if __name__ == "__main__": b.finish("beetle", RAMPS, 1024)
