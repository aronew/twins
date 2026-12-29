"""The Shellback in brush and ink.
    python shell.py
Writes models/shell.glb (body, head, eyes, core, plate, lamp, thigh, shin) and models/shell.png. A heavy tortoise that pushes half of a broken castle gate in front of it. The hot core on its back is open."""
from brush import *
X = A(1, 0, 0); Y = A(0, 1, 0); Z = A(0, 0, 1)
SHELL = dict(ramp=["0a0d24", "122444", "1c3f5c", "2e6278", "508c9a", "8cc0bc", "e2f4e6"], ink="060814", light=(.26, .05, .06), base=.40, scratch=.6)
DEEPSHELL = dict(ramp=["070818", "0c1430", "122444", "1a3654", "2a5066"], ink="060814", light=(.12, .04, .05), base=.30, scratch=0, shine=0)
RIM = dict(ramp=["100c26", "22203c", "3c3a54", "5c5e70", "8a8e94", "bcc0b4", "f0eedc"], ink="060814", light=(.20, .05, .06), base=.44)
SKIN = dict(ramp=["0e0a24", "1a1638", "2a264e", "3e3c68", "5a5c88", "8c94b0", "dce0e4"], ink="070612", light=(.14, .04, .05), shine=.6, scratch=.4, base=.44)
HIDE = dict(ramp=["16142e", "302e58", "50507e", "7a7ca6", "a8aeca", "d6dce6", "fafaf6"], ink="070612", light=(.18, .06, .05), shine=.8, scratch=.3, base=.52)
BONE = dict(ramp=["3c2a4c", "6a5868", "a08c82", "cdb898", "ecdcb8", "fff6dc"], ink="150a14", light=(.18, .06, .05), scratch=.25, base=.56)
STONE = dict(ramp=["241c40", "443a5e", "6e6282", "9a8e9c", "c2b8b0", "e2d8c8", "fbf4e4"], ink="100a1c", light=(.14, .10, .07), base=.46, scratch=1.3)
DEEP = dict(ramp=["1e1638", "382c54", "584a70", "7c7088", "a49aa4", "ccc4c0"], ink="100a1c", light=(.12, .08, .05), base=.42, shine=.5)
GEM = dict(ramp=["8a2a08", "c24c04", "ee7a06", "ff9c14", "ffc640", "fff0b0"], ink="4a1a08", light=(.05, .04, .16), shine=.7, scratch=0, base=.46)
EYE = dict(ramp=["e06408", "ff8c0c", "ffae1c", "ffd860", "fff8d8"], ink="4a1a08", light=(.05, .1, .05), shine=0, scratch=0, base=.5)
BLACK = dict(ramp=["080310", "0b0414", "140822", "1e0e30"], ink="080310", light=(.1, .05, .05), shine=0, scratch=0)
RAMPS = dict(hide=HIDE, shell=SHELL, deepshell=DEEPSHELL, rim=RIM, skin=SKIN, bone=BONE, stone=STONE, deep=DEEP, gem=GEM, eye=EYE, black=BLACK)
b = Body(9, 1.35); ring = ringer(3, .014)

# --- under the shell
p = b.part("body", .85); p.loft([ring(z, [(0, t, 0), (w, .84, 0), (.74 * w, d, 0), (0, d, 0)]) for z, w, t, d in [(-.60, .40, 1.0, .62), (-.20, .68, 1.0, .48), (.46, .66, 1.0, .48), (.86, .38, .98, .62)]], "skin", Z, tones=lambda i, k: -.10)
# --- the shell: a high dome, a heavy rim round its foot, big plates lying on it. Its back is open
n = 10; a = 2 * np.pi * np.arange(n) / n; wob = np.random.default_rng(4); MID = .12
def hoop(r, y, bump=0.0, lift=.0): return [A(np.sin(q) * r * (1 + bump * wob.uniform(-1, 1)), y + bump * wob.uniform(-1, 1) * .5 + lift * -np.cos(q), MID + np.cos(q) * r * 1.04) for q in a]
p = b.part("body", 1.15); ids = p.loft([hoop(.88, .80, 0, .05), hoop(1.03, .84, 0, .05), hoop(1.02, .98, 0, .07), hoop(.90, 1.05, 0, .07)], "rim", "round", tones=lambda i, k: [-.25, -.08, .16][i], lines=[1, 1.0, 1.0, .9])
for k in range(n): p.seam(ids[1][k], ids[2][k], 1.0); p.seam(ids[2][k], ids[2][(k + 1) % n], 1.0); p.seam(ids[3][k], ids[2][k], .9)
dome = [hoop(.91, 1.00, 0, .07), hoop(.86, 1.22, .012, .05), hoop(.66, 1.52, .02, .02), hoop(.34, 1.72, .02)]
p = b.part("body", 1.2); p.loft(dome + [[A(0, 1.78, MID)] * n], "deepshell", Y, round=True)
C = A(0, .95, MID)
def scute(corners, high, tone, rings=2):
    """One plate of the shell: a thick slab with slanted edges, a little hollow line or two inside it, as a tortoise has."""
    c = np.mean(corners, 0); o = [unit(v - C) for v in corners]; oc = unit(c - C); inn = lambda f, h: [c + (v - c) * f + u * h + oc * (1 - f) * .10 for v, u in zip(corners, o)]
    q = b.part("body", 1.05, 1.0); q.loft([inn(.93, -.03), inn(.93, high * .55), inn(.80, high), [c + oc * (high + .085)] * len(corners)], "shell", -Y, round=lambda i, k: 0 if i == 2 else None, tones=lambda i, k: [-.24, .12, 0][i] + tone, caps=False)
    for f, w in ((.58, .010), (.34, .008))[:rings]:
        l = inn(f, high + .02); l = l + l[:1]; s = wob.integers(0, 3); b.mark("body", l[s:s + 4], w, far=.12, wild=.012); b.mark("body", l[s + 3:] + l[1:s], w * .8, far=.12, wild=.012) if len(l[s + 3:] + l[1:s]) > 1 else None
for j in range(5):
    k = 2 * j + 1; i0, i1, i2 = k % n, (k + 1) % n, (k + 2) % n
    if j != 4: scute([dome[0][i0] * .15 + dome[1][i0] * .85, dome[1][i1], dome[0][i2] * .15 + dome[1][i2] * .85, dome[2][i2] * .92 + dome[3][i2] * .08, dome[2][i1], dome[2][i0] * .92 + dome[3][i0] * .08], .075, [.02, -.05, .06, -.03, .04][j])
    scute([dome[2][i0] * .85 + dome[3][i0] * .15, dome[2][i1] * .9 + dome[3][i1] * .1, dome[2][i2] * .85 + dome[3][i2] * .15, dome[3][i2], dome[3][i0]], .07, [.10, .03, .08, .0, .06][j], 1)
scute([dome[3][k % n] + A(0, .02, 0) for k in range(1, 11, 2)], .07, .14, 1)
# --- the hot core, sitting in a ring of broken shell at its back
R = turn(-18, 0, 0); at = A(0, 1.10, 1.00)
p = b.part("body", 1.0); s = len(p.V); p.loft([[A(np.cos(k) * r, np.sin(k) * r * .92, z) for k in np.radians(np.arange(8) * 45 + 22)] for r, z in [(.42, -.24), (.54, -.06), (.50, .10), (.40, .13), (.36, .0)]], lambda i, k: "black" if i > 2 else "rim", "round", tones=lambda i, k: [0, -.05, .12, .1][min(max(i, 0), 3)]); p.move(s, R, at)
p = b.part("core", .75, 1.1); s = len(p.V); p.loft([[A(np.cos(k) * r + dx, np.sin(k) * r * .92, z) for k in np.radians(np.arange(7) * 51.4 + 8)] for r, z, dx in [(.38, -.12, 0), (.40, .08, 0), (.27, .27, .02), (.002, .34, .03)]], "gem", Z, tones=lambda i, k: [-.05, .12, -.18, .20, -.08, .08, -.22][k] + (.18 if i == 2 else 0)); p.move(s, R, at)

# --- the head, about its joint (.12, 1.32, -.68): stretched up, so that it looks over the broken edge of the gate
p = b.part("head", .9, 1.0); p.loft(tube([(-.14, -.46, .36), (-.08, -.20, .20), (0, .06, -.02)], [.27, .24, .21], 8, Y), "hide", None, round=True, tones=lambda i, k: -.12)
b.mark("head", [(-.24, .06, .10), (-.05, .17, .06), (.15, .06, .06)], .010, far=.15); b.mark("head", [(-.27, .0, .18), (-.08, .13, .16), (.13, .0, .16)], .009, far=.15)
p = b.part("head", 1.05, 1.1); p.loft([ring(z, [(0, t, 0), (.60 * w, t - .015, 0), (w, m, 0), (.74 * w, d, 0), (0, d, 0)]) for z, w, t, m, d in [(.14, .22, .24, .12, -.05), (-.08, .31, .36, .17, -.08), (-.26, .29, .30, .12, -.08), (-.44, .14, .09, .01, -.06)]], "hide", Z, tones=lambda i, k: {0: .16, 7: .12, 1: .02, 6: -.02, 2: -.12, 5: -.14, 3: -.2, 4: -.2}.get(k, 0))
p = b.part("head", .9, 1.0); p.loft([[A(-w, y0, z), A(0, y1, z - .03), A(w, y0, z), A(w * .8, y0 - .10, z + .02), A(-w * .8, y0 - .10, z + .02)] for z, w, y0, y1 in [(-.38, .155, .10, .17), (-.47, .10, .05, .10), (-.53, .02, -.03, -.02)]], "bone", Z)   # its beak
for s in (-1, 1):
    P0, P1, P2 = A(.05 * s, .26, -.34), A(.27 * s, .28, -.20), A(.17 * s, .10, -.42); o = np.cross(P1 - P0, P2 - P0); o = unit(o * -np.sign(o[2])); u = unit(P0 - P1); u = unit(u - o * (u @ o)); w = np.cross(o, u); w = w * np.sign(w[1]); c = A(.180 * s, .205, -.318)
    pts = [(-.125, .074), (-.02, .054), (.096, -.008), (.104, -.034), (.02, -.060), (-.094, -.040)]; e = b.part("eyes", .5, 1.3); e.loft([[c + u * x * f + w * y * f + o * h for x, y in pts] for f, h in [(1.0, -.03), (1.0, .030), (.55, .046)]], "eye", u)
    so = b.part("head", .8, .8); so.loft([[c + u * (x * f + .01) + w * y * f * 1.1 + o * h for x, y in pts] for f, h in [(1.45, -.07), (1.36, .012), (1.0, .018)]], "black", u)
    br = b.part("head", 1.0, 1.0); br.loft(tube([c - u * .19 + w * .13 - o * .05, c - u * .06 + w * .105 + o * .03, c + u * .10 + w * .035 + o * .05, c + u * .17 - w * .02 + o * .03], [.03, .062, .058, .012], 5, w, .8), "hide", None, tones=lambda i, k: .10)   # a heavy brow

for q in b.parts:
    if q.mesh in ('head', 'eyes'): q.V = [A(*v) * 1.16 for v in q.V]
for q in b.marks:
    if q[0] == 'head': q[1][:] = [v * 1.16 for v in q[1]]
# --- the gate, about its joint (0, .95, -1.24): a tall stone with a broken peak, a wing with battlements on each side, a strip of light in it
def slab(m, corners, thick, stuff, at=(0, 0, 0), R=None, line=1.1, bevel=.045, flow=Y, dense=.9):
    """A flat stone with slanted edges: corners seen from the front (x, y), turning one way round."""
    q = b.part(m, line, dense); s = len(q.V); C2 = np.asarray(corners, float); d = np.roll(C2, -1, 0) - C2; d /= np.linalg.norm(d, axis=1)[:, None]; turnw = np.sign(np.sum(C2[:, 0] * np.roll(C2[:, 1], -1) - np.roll(C2[:, 0], -1) * C2[:, 1])); nin = np.stack([-d[:, 1], d[:, 0]], 1) * turnw; pn = np.roll(nin, 1, 0)
    inn = C2 + (nin + pn) / np.maximum(1 + np.sum(nin * pn, 1), .45)[:, None] * bevel   # every edge moves in by as much
    q.loft([[A(x, y, thick / 2) for x, y in inn], [A(x, y, thick / 2 - bevel * .7) for x, y in C2], [A(x, y, -thick / 2 + bevel) for x, y in C2], [A(x, y, -thick / 2) for x, y in inn]], stuff, flow, tones=lambda i, k: [0, -.14, .16][i]); q.move(s, R, at); return q
slab("plate", [(-.60, -.82), (.56, -.84), (.64, -.70), (.64, .28), (.50, .20), (.36, .32), (.20, .24), (.04, .36), (-.08, .62), (-.20, .78), (-.31, 1.30), (-.39, 1.28), (-.55, .92), (-.63, .62), (-.63, -.70)], .22, "stone", line=1.2)
slab("plate", [(-.67, -.74), (.67, -.76), (.67, -.54), (-.67, -.52)], .31, "deep", line=.9, bevel=.028, flow=X)
slab("plate", [(-.67, .40), (-.02, .38), (.02, .48), (-.06, .57), (-.67, .60)], .31, "deep", line=.9, bevel=.028, flow=X)
WR = lambda s: turn(0, -33 * s, 0); WA = lambda s: A(.60 * s, 0, .03)
for s, pts in ((1, [(.0, -.80), (.78, -.76), (.86, -.62), (.86, .36), (.66, .38), (.65, .20), (.46, .22), (.44, .08), (.24, .06), (.20, .20), (.0, .26)]), (-1, [(.0, -.80), (.78, -.78), (.84, -.62), (.83, .18), (.70, .30), (.58, .26), (.52, .46), (.40, .50), (.38, .66), (.18, .68), (.16, .52), (.0, .54)])):
    slab("plate", [(x * s, y) for x, y in pts], .19, "stone", WA(s), WR(s), 1.1); slab("plate", [(.02 * s, -.66), (.88 * s, -.62), (.88 * s, -.44), (.02 * s, -.46)], .27, "deep", WA(s), WR(s), .85, .024, X)
    t = b.part("lamp", .6, 1.0); s0 = len(t.V); t.loft([[A(x * s, y, z) for x, y in [(.16, -.16), (.70, -.18), (.70, -.04), (.16, -.03)]] for z in (-.05, -.125)], "gem", X, tones=lambda i, k: .15); t.move(s0, WR(s), WA(s))
t = b.part("lamp", .7, 1.0); t.loft([[A((x * f) - .06, (y + .06) * (1 - (1 - f) * .2) - .06, z) for x, y in [(0, -.48), (.095, -.36), (.095, .16), (0, .30), (-.095, .16), (-.095, -.36)]] for f, z in [(1, -.06), (1, -.150), (.5, -.175)]], "gem", Y, tones=lambda i, k: [.05, .16, .1, .2, .0, -.1][k])
# cracks
for q, w in (([(.38, .28, -.11), (.31, .16, -.11), (.38, .04, -.11), (.26, -.12, -.11), (.30, -.24, -.11)], .017), ([(.38, .04, -.11), (.54, -.04, -.11)], .011), ([(-.60, -.30, -.11), (-.44, -.22, -.11), (-.36, -.38, -.11), (-.24, -.42, -.11)], .015), ([(-.36, 1.14, -.11), (-.30, .96, -.11), (-.40, .76, -.11)], .015), ([(-.54, .22, -.11), (-.38, .29, -.11), (-.32, .18, -.11)], .011), ([(.50, .16, -.11), (.56, .02, -.11)], .010)): b.mark("plate", q, w, far=.10, wild=.012)
for s in (-1, 1):
    for q, w in (([(.84, .02, -.095), (.62, -.24, -.095), (.52, -.34, -.095)], .014), ([(.30, .18, -.095), (.36, .06, -.095), (.28, -.0, -.095)], .012), ([(.76, .18, -.095), (.70, .04, -.095)], .010)): b.mark("plate", [WR(s) @ A(x * s, y, z) + WA(s) for x, y, z in q], w, far=.12, wild=.012)

# --- a leg like a pillar, along +y from the joint, +z is the outside
def bar(mesh, rows, stuff, line=1.0, n=6):
    q = b.part(mesh, line, 1.0); q.loft([[A(np.sin(k) * w, y, np.cos(k) * d + o) for k in np.radians(np.arange(n) * 360 / n + 30)] for y, w, d, o in rows], stuff, Y, tones=lambda i, k: [.18, -.02, -.18, -.24, -.12, .08][k % 6])
bar("thigh", [(-.05, .10, .10, 0), (.06, .155, .16, 0), (.40, .165, .18, .015), (.56, .185, .20, .02), (.66, .10, .10, 0)], "skin")
bar("shin", [(-.08, .10, .10, 0), (.03, .175, .18, .015), (.40, .135, .145, .012), (.62, .125, .135, .01), (.70, .175, .185, .012), (.80, .165, .175, .01)], "skin")
bar("shin", [(.76, .125, .13, .008), (.88, .11, .115, .012), (1.02, .06, .062, .01), (1.10, .004, .004, 0)], "bone", .9)

if __name__ == "__main__": b.finish("shell", RAMPS, 1024)
