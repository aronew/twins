"""The Pop Spore in brush and ink.
    python pop.py
Writes models/pop.glb (body, eyes, leaf, root) and models/pop.png. A ripe seed pod in a very bad mood: fat ribs, long thorns, and slits all round it that glow, so you see from any side when it is about to go."""
from brush import *
Y = A(0, 1, 0)
SKIN = dict(ramp=["06122c", "0a2c4c", "0f5a72", "1a8a90", "46bca4", "9ce4bc", "f0fbdc"], ink="050f1e", light=(.24, .05, .12), base=.40, scratch=.35)
THORN = dict(ramp=["3a2460", "6a4c94", "a88cc4", "e0cce0", "f8f0e4", "ffffff"], ink="0e0a22", light=(.16, .05, .05), base=.62, scratch=.2)
LEAF = dict(ramp=["12302a", "20582c", "468a30", "8abc3c", "cee468", "faffc8"], ink="08160f", light=(.14, .03, .08), base=.50, scratch=.5)
ROOT = dict(ramp=["06122c", "0a2440", "104058", "1c6070", "3c8c8c", "7cc0ac"], ink="050f1e", light=(.10, .03, .05), base=.42, shine=.4, scratch=.3)
BLACK = dict(ramp=["040a18", "060f22", "0a1a30", "123048"], ink="040a18", light=(.1, .05, .05), shine=0, scratch=0, base=.3)
EYE = dict(ramp=["d84c04", "ff840c", "ffae1c", "ffd860", "fff8d8"], ink="3a1408", light=(.05, .1, .05), shine=0, scratch=0, base=.5)
RAMPS = dict(skin=SKIN, thorn=THORN, leaf=LEAF, root=ROOT, black=BLACK, eye=EYE)
b = Body(7, .74)

# --- the pod: eight fat ribs, one skin. The deep lines between them are inked. It looks along -z, so a rib faces that way
RIBS = 8; N = RIBS * 4; PROFILE = [(.0, -.445), (.13, -.43), (.29, -.345), (.405, -.19), (.455, .0), (.435, .17), (.345, .315), (.20, .405), (.07, .40), (0, .385)]
def swell(a, much): return 1 - much * (1 - abs(np.sin(RIBS / 2 * (a + np.pi / 8))) ** .7)
def skin(a, y, out=0.0):
    """A place on it: a in degrees from the face, to its right."""
    a = np.radians(a - 90); rs = [q[0] for q in PROFILE]; ys = [q[1] for q in PROFILE]; r = np.interp(y, ys, rs) * swell(a, .15) + out; return A(r * np.cos(a), y, r * np.sin(a))
p = b.part("body", 1.05); ids = p.loft([[A(r * swell(a, .15 * min(1, r / .2)) * np.cos(a), y, r * swell(a, .15 * min(1, r / .2)) * np.sin(a)) for a in 2 * np.pi * np.arange(N) / N - np.pi / 8] for r, y in PROFILE], "skin", Y, round=True)
for i in range(1, len(PROFILE) - 2):
    for k in range(0, N, 4): p.seam(ids[i][k], ids[i + 1][k], [0, .6, .9, 1.1, 1.1, 1.0, .8, .6][i])

# --- thorns: a long bent cone each, violet where it grows out, white at the tip
def thorn(a, y, up, l, r=.080):
    o = skin(a, y, -.05); h = np.radians(a - 90); d = unit(A(np.cos(h), np.tan(np.radians(up)), np.sin(h))); side = unit(np.cross(d, Y)); c = np.cross(side, d); q = b.part("body", .85, 1.1)
    q.loft([[o + d * l * t + c * bend * l + (side * np.cos(k) + c * np.sin(k)) * r * w for k in np.radians(np.arange(5) * 72 + 90)] for t, w, bend in [(0, 1.25, 0), (.20, 1.0, 0), (.62, .52, .03), (1.0, .02, .12)]], "thorn", None, lines=[.6, .9, .7, .25], soft=True, tones=lambda i, k: [.06, -.10, -.24, -.20, -.02][k] + [-.24, .04, .12][i])
for s in (-1, 1): thorn(53 * s, .02, 3, .44); thorn(91 * s, .05, 6, .44); thorn(135 * s, .03, 4, .44); thorn(42 * s, .27, 46, .38, .072); thorn(112 * s, .29, 50, .40, .074); thorn(68 * s, -.27, -28, .28, .060); thorn(30 * s, -.28, -32, .22, .052); thorn(113 * s, -.27, -28, .28, .060)
thorn(180, .03, 4, .44); thorn(180, .28, 48, .40, .074); thorn(158, -.27, -28, .28, .060); thorn(-158, -.27, -28, .28, .060)

# --- the face: two angry eyes and a mouth like a torn seam, each in its own dark hollow
def patch(mesh, pts, stuff, h0, h1, line, dense=1.4, back=.03):
    """A flat shape laid on the skin: pts are (degrees, height)."""
    q = b.part(mesh, line, dense); c = np.mean([skin(a, y) for a, y in pts], 0); o = unit(c * A(1, .4, 1)); base = [skin(a, y) for a, y in pts]; q.loft([[v + o * (h0 - back) for v in base], [v + o * h0 for v in base], [v + (c - v) * .16 + o * h1 for v in base]], stuff, np.cross(o, Y))
for s in (-1, 1):
    eye = [(5, .035), (17, .085), (32, .150), (40, .130), (37, .040), (25, -.020), (11, -.022)]; m = np.mean(eye, 0); big = [tuple(m + (np.array(q) - m) * A(1.32, 1.42)) for q in eye]
    patch("body", [(a * s, y) for a, y in big], "black", .012, .020, .75, 1.0); patch("eyes", [(a * s, y) for a, y in eye], "eye", .030, .046, .3)
def torn(pts, w0, w1): return [(a, y + w0) for a, y in pts] + [(a, y - w1) for a, y in pts[::-1]]
teeth = [(-36, -.085), (-25, -.150), (-16, -.105), (-6, -.165), (5, -.110), (15, -.165), (25, -.110), (36, -.085)]
for (a0, y0), (a1, y1), n in zip(teeth, teeth[1:], range(9)):   # short pieces, so it follows the round body
    w = [.004, .026, .030, .030, .030, .030, .026, .004]; f = lambda k: [(a0, y0 + w[n] * k), (a1, y1 + w[n + 1] * k), (a1, y1 - w[n + 1] * k), (a0, y0 - w[n] * k)]
    patch("body", f(2.0), "black", .006, .012, .55, 1.0); patch("eyes", f(1.0), "eye", .022, .034, .15)

# --- the slits between its ribs, at the sides and behind
for a in (67.5, 112.5, 157.5, -67.5, -112.5, -157.5):
    for f, mesh, stuff, h0, h1, line in ((1.0, "body", "black", .010, .018, .7), (.58, "eyes", "eye", .026, .040, .2)):
        up = [(-.20, 0), (-.12, 4.6), (.0, 7.4), (.12, 5.0), (.20, 0)]; top = .5 + .5 * f; pts = [(a + w * f, -.01 + y * top) for y, w in up] + [(a - w * f, -.01 + y * top) for y, w in up[-2:0:-1]]; patch(mesh, pts, stuff, h0, h1, line, 1.2, .02)

# --- on top: a collar of small leaves and a bent stalk
for k in range(6):
    a = np.radians(60 * k + 12); d = A(np.cos(a), 0, np.sin(a)); w = np.cross(d, Y); l = .25 + .05 * (k % 2); q = b.part("body", .8, 1.1)
    q.loft([[o + d * 0 + w * x, o + Y * (.028 + .5 * abs(x)) * (1 if abs(x) > .001 else .3), o - w * x, o - Y * .018] for o, x in [(A(0, .415, 0) + d * .02, .05), (A(0, .438, 0) + d * l * .5, .088), (A(0, .415, 0) + d * l * .85, .052), (A(0, .372, 0) + d * l * 1.14, .003)]], "leaf", d, lines=[.6, .8, .75, .3], soft=True, tones=lambda i, k: [.12, -.02, -.2, -.2][k])
q = b.part("body", .85, 1.1); q.loft(tube([(0, .40, 0), (.01, .50, .01), (.05, .575, .02), (.10, .60, .02)], [.055, .040, .042, .034], 5), "leaf", None, soft=True, tones=lambda i, k: -.12)

# --- one leaf it flutters with, along +y from its joint, folded down the middle; and one root, hanging down
rows = [(0, .018, 0), (.10, .075, .012), (.25, .125, .020), (.38, .092, .004), (.50, .040, -.030), (.60, .003, -.065)]
p = b.part("leaf", 1.0, 1.0); ids = p.loft([[A(-w, y, z - w * .55), A(0, y, z + .016), A(w, y, z - w * .55), A(0, y, z - .014)] for y, w, z in rows], "leaf", Y, lines=[.6, .85, .95, .9, .75, .3], soft=True, tones=lambda i, k: [.05, -.12, -.24, -.20][k])
for i in range(1, 4):
    for s in (-1, 1): b.mark("leaf", [(0, rows[i][0], rows[i][2] + .016), (rows[i][1] * .80 * s, rows[i][0] + .055, rows[i][2] - rows[i][1] * .40)], .006, far=.03)
p = b.part("root", .85, 1.1); p.loft(tube([(0, .05, 0), (.0, -.06, .0), (.022, -.18, .01), (-.012, -.30, .0), (.020, -.40, -.012), (.052, -.45, -.02)], [.070, .062, .046, .034, .020, .003], 5), "root", None, lines=[.6, .8, .8, .7, .5, .2], soft=True, tones=lambda i, k: [.08, -.06, -.14, -.10, .02][k])

if __name__ == "__main__": b.finish("pop", RAMPS, 512, bend=60)
