"""The Paper Kite in brush and ink.
    python kite.py
Writes models/kite.glb (body, head, eyes, wing_l, wing_r, knot) and models/kite.png. A swallow folded and glued from paper, on sticks of split bamboo: cream paper, feathers painted on with a broad brush, torn along the edge, patched once. Bows of paper on a string for a tail."""
from brush import *
Y = A(0, 1, 0); Z = A(0, 0, 1); X = A(1, 0, 0)
PAPER = dict(ramp=["6a4458", "a07864", "cca878", "e8cc98", "f4e2b8", "fff8e0"], ink="140a1a", light=(.08, .03, .10), base=.52, scratch=1.2)
WET = dict(ramp=["0a1038", "122060", "1a3a88", "2c5cac"], ink="060a22")   # the wide brush the feathers were painted with
INDIGO = dict(ramp=["080c30", "101c58", "1e3a86", "3a68b0", "7ca4d0", "d8e8f0"], ink="060a22", light=(.12, .04, .12), base=.36, scratch=.9, shine=.5)
TEAL = dict(ramp=["062438", "0a4656", "0e7478", "22a898", "7cdcc0", "e0fce8"], ink="04121e", light=(.14, .04, .10), base=.46, scratch=.8, shine=.6)
ROSE = dict(ramp=["4a1030", "8c2044", "cc4458", "f0806c", "fcc4a0"], ink="1a0614", light=(.14, .04, .08), base=.44, scratch=.4)
CANE = dict(ramp=["3a1c2c", "704030", "ac7440", "dcb064", "f8e4a4"], ink="140810", light=(.24, .04, .06), base=.46, scratch=.3)
BEAK = dict(ramp=["34142c", "74302c", "bc6424", "f0a038", "fcdc80", "fffad8"], ink="180a10", light=(.24, .05, .06), base=.46, scratch=.3)
EYE = dict(ramp=["d84c04", "ff840c", "ffae1c", "ffd860", "fff8d8"], ink="3a1408", light=(.05, .1, .05), shine=0, scratch=0, base=.5)
RAMPS = dict(wet=WET, paper=PAPER, indigo=INDIGO, teal=TEAL, rose=ROSE, cane=CANE, beak=BEAK, eye=EYE)
b = Body(29, 1.0); r = np.random.default_rng(12); T = .012

def cane(m, pts, r0, r1, line=.7, nodes=()):
    """A split stick, with a knot here and there."""
    pts = [np.asarray(p, float) for p in pts]; n = len(pts); rad = [r0 + (r1 - r0) * i / (n - 1) for i in range(n)]; q = b.part(m, line, .9); q.loft(tube(pts, rad, 5, Y), "cane", None, soft=True, tones=lambda i, k: [.10, .0, -.2, -.2, .02][k])
    for f in nodes: i = min(int(f * (n - 1)), n - 2); g = f * (n - 1) - i; c = pts[i] + (pts[i + 1] - pts[i]) * g; d = unit(pts[i + 1] - pts[i]); w = r0 + (r1 - r0) * f; q = b.part(m, line, .9); q.loft(tube([c - d * .016, c - d * .008, c + d * .008, c + d * .016], [w * 1.05, w * 1.5, w * 1.5, w * 1.05], 6, Y), "cane", None, tones=lambda i, k: .12)

# --- the body: a long diamond of paper folded along its back, a fan of three folds behind
def sheet(m, rows, stuff, line=1.0, tones=None, flow=None):
    """Rows of places on top, front to back, become a thin sheet of paper."""
    n = len(rows[0]); q = b.part(m, line, .9); R = [[*row, *[p - Y * T for p in row[::-1]]] for row in rows]
    return q.loft(R, lambda i, k: (stuff(i, k if k < n - 1 else 2 * n - 2 - k) if callable(stuff) else stuff), flow, tones=lambda i, k: (tones(i, k) if tones and k < n - 1 else -.16) if k != n - 1 and k != 2 * n - 1 else 0), q
zz = [-.80, -.52, -.20, .16, .50, .86]; ww = [.10, .28, .44, .44, .25, .05]; hh = [.17, .215, .24, .235, .20, .16]
sheet("body", [[A(-w, h - .115 * w / .44 - .02, z + .02), A(-w * .5, h - .02, z), A(0, h, z), A(w * .5, h - .02, z), A(w, h - .115 * w / .44 - .02, z + .02)] for z, w, h in zip(zz, ww, hh)], lambda i, k: "teal" if i in (1, 2, 3) and k in (1, 2) else "indigo" if i == 4 else "paper", tones=lambda i, k: [-.02, .10, -.06, -.12][k], flow=Z)
sheet("body", [[A(x * w, h, z) for x, h in ((-1, .20), (-.45, .245), (0, .262), (.45, .245), (1, .20))] for z, w in ((-.34, .02), (-.06, .15), (.22, .12), (.46, .015))], "rose", .8, tones=lambda i, k: [.0, .12, -.04, -.14][k], flow=Z)   # a lozenge glued on its back
for s in (-1, 1): sheet("body", [[A(.03 * s, .17 - .005, z0), A(x * s, y, z1)] for z0, x, y, z1 in ((.34, .20, .150, .42), (.62, .42, .10, .86), (.70, .34, .10, 1.02))], "indigo", .9, tones=lambda i, k: -.05, flow=A(.4 * s, 0, 1)); sheet("body", [[A(.02 * s, .178, z0), A(x * s, y, z1)] for z0, x, y, z1 in ((.60, .16, .165, .74), (.74, .28, .13, 1.04), (.80, .14, .14, 1.10))], "paper", .9, tones=lambda i, k: .04, flow=A(.3 * s, 0, 1))
cane("body", [(0, .200, -.98), (0, .262, -.50), (0, .285, .0), (0, .262, .50), (0, .195, .98)], .026, .018, .8, (.12, .30, .56, .80))
cane("body", [(-.47, .115, .00), (-.24, .235, -.02), (0, .275, -.03), (.24, .235, -.02), (.47, .115, .00)], .020, .020, .7)
for k in range(3): p = b.part("body", .7, 1.1); p.loft([[A(np.cos(a) * (.042 + .010 * np.cos(t)), .272 + np.sin(a) * (.042 + .010 * np.cos(t)), -.055 + .022 * k + .010 * np.sin(t) + .014 * np.cos(a + k)) for t in np.radians(np.arange(4) * 90)] for a in np.radians(np.arange(8) * 45)], "rose", None, loop=True)   # tied with red thread
sheet("body", [[A(x, y + .008, z) for x, y, z in row] for row in (((-.36, .150, .10), (-.20, .205, .06)), ((-.38, .138, .24), (-.18, .208, .22)))], "paper", .7, tones=lambda i, k: .16)   # a patch

# --- a wing, about its joint: a sail on five sticks that fan out from the shoulder, scooped between them and torn
RIBS = [(1.20, -.16, .05), (1.34, .10, .02), (1.06, .50, -.01), (.66, .74, -.02), (.24, .64, -.02)]   # the tip of each stick: out, back, up
F = [.10, .36, .60, .80, 1.0]
def wing(s, m):
    lines = []
    for i, tip in enumerate(RIBS):
        lines.append((A(*tip[::2], tip[1])[[0, 1, 2]], 0.0, 1.0))
        if i < 4: a, c = np.array(tip), np.array(RIBS[i + 1]); mid = (a + c) / 2; lines.append((A(mid[0], mid[2], mid[1]), .035, [.93, .86, .84, .84][i]))
    def at(j, f):
        e, up, cut = lines[j]; g = f if f < .75 else .75 + (f - .75) * ((cut - .75) / .25); lead = .16 * np.sin(np.pi * min(f, 1)) * (1 if j == 0 else 0)   # the front stick is bent like a bow
        v = A(e[0] * g, e[1] * g + up * np.sin(np.pi * f * .9) + .10 * np.sin(np.pi * f * .8) - .02, e[2] * g - lead); return A(v[0] * s, v[1], v[2])
    n = len(lines); rag = r.uniform(-.018, .018, (len(F), n)); rows = [[at(j, f + (rag[i][j] if i == len(F) - 1 and j % 2 else 0)) for j in range(n)][::s] for i, f in enumerate(F)]
    tn = lambda i, k: (lambda j: (.10 if j % 2 == 0 else -.08) - (.10 if j > 5 else 0))(k if s > 0 else n - 2 - k)
    ids, q = sheet(m, rows, lambda i, k: ["teal", "paper", "paper", "indigo"][min(max(i, 0), 3)], 1.0, tones=tn)
    for j in range(1, n - 1): q.seam(ids[3][j], ids[4][j], .6)
    for j in range(n - 1): q.seam(ids[3][j], ids[3][j + 1], .8); q.seam(ids[1][j], ids[1][j + 1], .8)
    for i in range(5):   # the sticks lie on top
        j = i * 2; ps = [at(j, f) + Y * .018 for f in (.02, .3, .55, .8, 1.04)]; cane(m, ps, .036 if i == 0 else .018, .018 if i == 0 else .010, .8 if i == 0 else .35, (.30, .52, .74) if i == 0 else (.62,))
    for i, stuff in ((0, "indigo"), (1, "indigo"), (2, "indigo"), (3, "indigo")):   # one feather between two sticks, one pull of a wide brush on the pale paper, and a pale one on the dark
        h = lambda f, g=.5: (lambda j: (lambda k: at(k, f) * (1 - j + k) + at(k + 1, f) * (j - k))(min(int(j), 2 * i + 1)))(i * 2 + g * 2)
        b.mark(m, [h(.80), h(.70), h(.56), h(.42)], .062, "wet", far=.06, wild=.006); b.mark(m, [h(.37), h(.33)], .014, "wet", far=.05); b.mark(m, [h(.97), h(.90), h(.84)], .018, "paper", far=.05)
    sheet(m, [[A(x * s, y, z) for x, y, z in row][::s] for row in (((-.03, .05, -.10), (.16, .075, -.13)), ((-.04, .055, .10), (.20, .085, .06)), ((-.02, .04, .30), (.10, .06, .34)))], "rose", .9, tones=lambda i, k: .0, flow=Z)   # a patch of red where it is glued to the body
    c = at(0, 1.0); q = b.part(m, .8, 1.1); q.loft([[c + A(np.cos(a) * w * s, np.sin(a) * w, z) for a in np.radians(np.arange(5) * 72)] for z, w in ((-.045, .012), (-.012, .034), (.022, .034), (.05, .012))], "rose", Z)
wing(-1, "wing_l"); wing(1, "wing_r")

# --- the head, about its joint (0, .12, -.74): folded paper, a hood of dark blue, a beak
f6 = lambda w, t, m_, d: [A(0, t, 0), A(w * .62, t - .25 * (t - m_), 0), A(w, m_, 0), A(0, d, 0), A(-w, m_, 0), A(-w * .62, t - .25 * (t - m_), 0)]
p = b.part("head", 1.05, 1.2); p.loft([[v + Z * z for v in f6(*q)] for z, q in ((.20, (.09, .15, .06, .0)), (.05, (.185, .235, .08, -.05)), (-.12, (.180, .225, .07, -.06)), (-.26, (.10, .13, .045, -.03)))], lambda i, k: "paper" if k in (2, 3) else "indigo", Z, tones=lambda i, k: [-.02, .02, -.1, -.2, .10, .12][k])
p = b.part("head", 1.0, 1.2); ids = p.loft([[v + Z * z for v in f6(*q)] for z, q in ((-.20, (.120, .150, .045, -.035)), (-.34, (.075, .085, .015, -.025)), (-.56, (.022, .015, -.035, -.045)), (-.64, (.004, -.030, -.036, -.040)))], "beak", Z, lines=[.9, .9, .6, .3], tones=lambda i, k: [-.06, -.12, -.24, -.2, .02, .10][k])
sheet("head", [[A(-.03, .235, .02), A(0, .262, .02), A(.03, .235, .02)], [A(-.075, .30, .20), A(0, .325, .20), A(.075, .30, .20)], [A(-.02, .35, .40), A(0, .355, .42), A(.02, .35, .40)]], "rose", .9, tones=lambda i, k: [.10, -.1][min(k, 1)], flow=Z)   # a crest
for s in (-1, 1):
    o = unit(A(.62 * s, .74, -.26)); u = unit(A(.10 * s, -.10, -1.0) - o * (A(.10 * s, -.10, -1.0) @ o)); w = np.cross(o, u); w = w * np.sign(w[1]); c = A(.128 * s, .176, -.085); lens = [(-.125, .050), (-.02, .064), (.10, .010), (.13, -.024), (.03, -.050), (-.08, -.028)]
    for g0, m, stuff, h0, h1, line in ((1.35, "head", "paper", -.06, .014, .8), (1.0, "eyes", "eye", -.02, .032, .4)): q = b.part(m, line, 1.5); q.loft([[c + u * x * g0 * g + w * y * g0 * g + o * h for x, y in lens] for g, h in ((1, h0), (1, h1), (.6, h1 + .010))], stuff, u, tones=lambda i, k: .15 if stuff == "paper" else 0)

# --- a piece of the tail, along +z from its joint: string, and a bow of folded paper
p = b.part("knot", .7, .9); p.loft(tube([(0, 0, -.02), (.008, .006, .10), (-.006, 0, .22), (0, 0, .36)], [.014] * 4, 4, Y), "rose", None)
for s in (-1, 1):
    for x, z, w, st, tn in ((.20, .33, .085, "teal", .04), (.155, .22, .055, "paper", .0)): sheet("knot", [[A(x * f * s, .012 + h - d, z + e * w * g) for e, d in ((-1, .012), (0, 0), (1, .012))][::s] for f, g, h in ((.05, .18, .0), (.55, .75, .022), (1.0, 1.0, .010))], st, .95, tones=lambda i, k, tn=tn: tn + [.08, -.08][min(k, 1)], flow=X)
q = b.part("knot", .8, 1.1); q.loft(egg([(-.045, .004, .004, -.004, .012), (-.02, .032, .042, -.018, .012), (.02, .032, .042, -.018, .012), (.045, .004, .004, -.004, .012)], 6), "rose", Z, round=True); q.move(0, None, (0, 0, .30))

if __name__ == "__main__": b.finish("kite", RAMPS, 1024, bend=60)
