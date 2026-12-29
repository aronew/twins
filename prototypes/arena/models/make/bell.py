"""The Bell Monk in brush and ink.
    python bell.py
Writes models/bell.glb (body, head, eyes, halo, sleeve, bell, clapper) and models/bell.png. A robe with nobody in it: deep pleats, a cowl with two eyes in the dark, a rope of white paper round the middle. Its halo is the circle a monk paints with a single stroke, open where the brush ran dry."""
from brush import *
Y = A(0, 1, 0); Z = A(0, 0, 1); X = A(1, 0, 0)
ROBE = dict(ramp=["2e1a40", "5c3c58", "9c7468", "d4aa80", "f0d6a8", "fdf2d6", "fffdf4"], ink="140a1a", light=(.16, .05, .09), base=.48, scratch=.9)
HOOD = dict(ramp=["0a0628", "1a1248", "322270", "523a9c", "7e64c0", "b6a0e0", "f0e8fa"], ink="080414", light=(.26, .05, .10), base=.36, scratch=.5, shine=.35)
HEM = dict(ramp=["0a0628", "1c1450", "38267a", "5c44a8", "8c74cc", "ccbcec"], ink="080414", light=(.14, .04, .06), base=.44, scratch=.4)
GOLD = dict(ramp=["3a1830", "743824", "b8701c", "eaa82c", "ffdc6c", "fff8cc"], ink="1a0a10", light=(.20, .05, .06), base=.46, scratch=.3)
ROPE = dict(ramp=["3a2030", "704434", "a87840", "d8ac5c", "f4dc98", "fff6d0"], ink="1a0c14", light=(.18, .03, .06), base=.50, scratch=0)
PAPER = dict(ramp=["6a5c8c", "a49cc0", "dcd8e6", "fbf8f4", "ffffff"], ink="140a1a", light=(.08, .05, .04), base=.68, scratch=.1, shine=.3)
BEAD = dict(ramp=["1a0818", "3c1024", "701e30", "a83c40", "dc7c68"], ink="0e0410", light=(.26, .05, .05), base=.42, scratch=0, shine=.6)
DARK = dict(ramp=["040212", "08041c", "100828", "1c1038"], ink="040212", light=(.1, .04, .04), shine=0, scratch=0, base=.25)
EYE = dict(ramp=["d84c04", "ff840c", "ffae1c", "ffd860", "fff8d8"], ink="3a1408", light=(.05, .1, .05), shine=0, scratch=0, base=.5)
RAMPS = dict(robe=ROBE, hood=HOOD, hem=HEM, gold=GOLD, rope=ROPE, paper=PAPER, bead=BEAD, dark=DARK, eye=EYE)
b = Body(17, .95); r = np.random.default_rng(8)

# --- the robe: twelve pleats, deep at the hem, gone at the shoulders. The hem is torn into points. Dark inside
P = 12; N = P * 2; off = np.pi / N; jag = r.uniform(-.035, .035, N)
def robe(rad, y, deep, tear=0.0): return [A(np.cos(a) * rad * (1 + (deep if k % 2 else -deep)), y + (jag[k] + (-.045 if k % 2 else .035)) * tear, np.sin(a) * rad * .94 * (1 + (deep if k % 2 else -deep))) for k in range(N) for a in [2 * np.pi * k / N + off]]
rows = [robe(.655, .0, .075, 1.0), robe(.600, .125, .075, .8), robe(.455, .40, .070), robe(.345, .66, .050), robe(.375, .86, .030), robe(.340, 1.04, .015), robe(.200, 1.16, 0)]
p = b.part("body", 1.15); ids = p.loft(rows, lambda i, k: "hem" if i == 0 else "robe", Y, caps=False, soft=False, tones=lambda i, k: (.10 if k % 2 else -.17) + [.0, .02, .0, -.05, .04, .02][i])
for k in range(N):
    for i in (1, 2, 3): p.seam(ids[i][k], ids[i + 1][k], .95 if k % 2 == 0 else .5) if (k + i) % 5 else None
    p.seam(ids[1][k], ids[1][(k + 1) % N], .9)
p = b.part("body", .0, .6); p.loft([[v * A(.94, 1, .94) + Y * .015 for v in rows[0]], [A(v[0] * .55, .34, v[2] * .55) for v in rows[0]]], "dark", Y)
# --- a stole over it, front and back, with a gold sign and a fringe
def around(a, y, out=0.0):
    """A place in front of the robe: a in degrees from straight ahead."""
    ys = [0, .125, .40, .66, .86, 1.04]; R = np.interp(y, ys, [.71, .65, .492, .366, .392, .35]) + out; a = np.radians(a - 90); return A(np.cos(a) * R, y, np.sin(a) * R * .94)
for turn_ in (0, 180):
    y0 = .10 if turn_ == 0 else .20; W = lambda y: np.interp(y, [.1, .66, .98], [13.5, 15, 15]); ys = [y0, .30, .50, .68, .90]; g = [[around(turn_ - W(y), y, .012), around(turn_, y, .022), around(turn_ + W(y), y, .012), around(turn_ + W(y), y, -.05), around(turn_ - W(y), y, -.05)] for y in ys]
    q = b.part("body", 1.0); q.loft(g, "hem", Y, tones=lambda i, k: [.02, -.10, -.2, -.2, -.2][k] if i >= 0 else 0)
    for k in range(5): a = turn_ + W(y0) * (k - 2) / 2.3; q = b.part("body", .6, 1.1); q.loft(tube([around(a, y0 + .02, .0), around(a, y0 - .05, .012), around(a, y0 - .115, .010)], [.018, .026, .012], 4), "gold", None, soft=True)
    c = around(turn_, .33, .030); o = unit(c * A(1, 0, 1) + Y * .25); u = unit(np.cross(Y, o)); w = np.cross(o, u); q = b.part("body", .75, 1.3); q.loft([[c + u * x * f + w * y * f + o * h for x, y in ((-.062, 0), (0, -.085), (.062, 0), (0, .085))] for f, h in ((1, -.02), (1, .014), (.45, .030))], "gold", w)

# --- a fat rope round the middle, and folded white paper hanging from it, the kind that marks a holy place
q_ = np.arange(22) / 22 * 2 * np.pi; hoop = [A(np.cos(a) * .392, .655 + .012 * np.sin(2 * a), np.sin(a) * .372) for a in q_]
p = b.part("body", 1.1, 1.2); p.loft([[c + (unit(c * A(1, 0, 1)) * np.cos(t) + Y * np.sin(t)) * .060 for t in np.radians(np.arange(6) * 60)] for c in hoop], "rope", None, loop=True, round=True)
for k in range(18):
    t = 2 * np.pi * k / 18; f = lambda t, y, rr: A(np.cos(t) * rr, .655 + .012 * np.sin(2 * t) + y, np.sin(t) * rr * .95); b.mark("body", [f(t, -.058, .43), f(t + .11, 0, .455), f(t + .22, .058, .43)], .011, far=.07)
def paper(a, y, l):
    """A strip folded in a zigzag."""
    w = .046
    for i in range(4):
        x = (-1) ** i * .026; y0 = y - l * i / 4; y1 = y - l * (i + 1) / 4 - .012; f = lambda dx, yy, out: around(a + np.degrees((x + dx) / .45), yy, out); h = .055 + .012 * (i % 2)
        q = b.part("body", .7, 1.1); q.loft([[f(-w, y0, h), f(w, y0 - .02, h), f(w, y1 - .02, h + .02), f(-w, y1, h + .02)], [f(-w, y0, h + .014), f(w, y0 - .02, h + .014), f(w, y1 - .02, h + .034), f(-w, y1, h + .034)]], "paper", Y, tones=lambda i2, k, i=i: .08 if i % 2 else -.12)
for a in (-52, 52, -128, 128): paper(a, .62, .30)

# --- a short cape on the shoulders, in points, and beads round the neck
M = 14; cape = lambda rad, y, z, tear=0: [A(np.cos(a) * rad, y - (.075 if k % 2 else -.02) * tear, np.sin(a) * rad * .92 + z) for k in range(M) for a in [2 * np.pi * (k + .5) / M]]
p = b.part("body", 1.05); ids = p.loft([cape(.36, .86, .0, 1), cape(.425, .85, .0, 1), cape(.375, 1.02, .01), cape(.21, 1.20, .02), cape(.10, 1.22, .02)], "hood", Y, tones=lambda i, k: (.04 if k % 2 else -.08) + [-.3, -.02, .06, .0][i] if i >= 0 else 0)
for k in range(9): a = np.radians(-90 + (k - 4) * 21); s = .062 - .004 * abs(k - 4) + (.014 if k == 4 else 0); c = A(np.cos(a) * .375, 1.045 - .10 * np.cos(np.radians((k - 4) * 21)) ** 2, np.sin(a) * .355 - .02); q = b.part("body", .8, 1.1); q.loft(egg([(-s, .004, .004, -.004, 0), (-s * .6, s * .8, s * .8, -s * .8, 0), (0, s, s, -s, 0), (s * .6, s * .8, s * .8, -s * .8, 0), (s, .004, .004, -.004, 0)], 7), "gold" if k == 4 else "bead", Z, round=True); q.move(0, None, c)

# --- the head, about its joint (0, 1.16, -.04): a deep cowl, its point fallen back; nothing in it but two eyes
K = 12
def cowl(w, d, y, z, lean=0.0, dip=0.0): return [A(np.cos(a) * w, y + np.sin(a) * lean, np.sin(a) * d + z) for k in range(K) for a in [2 * np.pi * (k + .5) / K]]
p = b.part("head", 1.1); ids = p.loft([cowl(.19, .19, -.10, .03), cowl(.285, .27, -.02, .02), cowl(.315, .30, .13, .01, -.02), cowl(.265, .27, .30, .03, -.05), cowl(.165, .19, .445, .08, -.07), cowl(.075, .09, .555, .15, -.05), cowl(.030, .035, .615, .235, -.03), cowl(.004, .004, .61, .30)], "hood", Y, lines=[.8, 1, 1.1, 1.1, 1, .9, .7, .3], tones=lambda i, k: (.05 if k % 2 else -.05) + [-.2, -.08, .02, .06, .02, -.04, -.1][i] if i >= 0 else 0)
f = A(0, .105, -.245); up = unit(A(0, .94, .34)); o = unit(np.cross(X, up)); o = o * -np.sign(o[2])
oval = lambda rx, ry, h: [f + X * np.cos(a) * rx + up * (np.sin(a) * ry + (.022 if np.sin(a) > .9 else 0)) + o * h for a in np.radians(np.arange(14) * 360 / 14 + 90)]
p = b.part("head", .0, .8); p.loft([oval(.20, .205, -.10), oval(.190, .200, .035), oval(.10, .11, .045)], "dark", up)
p = b.part("head", 1.05, 1.1); p.loft([[c + (unit(c - f) * np.cos(t) + o * np.sin(t)) * (.052 if k < 14 else .05) for t in np.radians(np.arange(5) * 72)] for k, c in enumerate(oval(.215, .222, .030))], "hem", None, loop=True, soft=True, tones=lambda i, k: [.05, .12, -.05, -.2, -.1][k])
for s in (-1, 1): q = b.part("eyes", .25, 1.8); lens = [(.014, -.040), (.036, .012), (.132, .074), (.162, .044), (.128, -.028), (.064, -.056)]; m = np.mean(lens, 0); q.loft([[f + X * (m[0] + (x - m[0]) * g) * s + up * (m[1] + (y - m[1]) * g + .012) + o * h for x, y in lens] for g, h in ((1, .02), (1, .060), (.6, .074))], "eye", X)

# --- the halo, about its own middle, lying flat (y is up): one stroke, fat where the brush came down, thin and split where it ran dry
def stroke(a0, a1, rad, wide, n, wob=0.0):
    out = []
    for i in range(n):
        t = i / (n - 1); a = np.radians(a0 + (a1 - a0) * t); c = rad(t) + wob * np.sin(9 * t); w = wide(t); d = A(np.cos(a), 0, np.sin(a)); out.append([d * (c + w), d * c + Y * (.012 + w * .30), d * (c - w), d * c - Y * (.012 + w * .30)])
    return out
fat = lambda t: np.interp(t, [0, .03, .10, .30, .55, .80, 1], [.010, .055, .072, .058, .044, .030, .022])
p = b.part("halo", .5, 1.1); p.loft(stroke(0, 268, lambda t: .425 + .012 * np.sin(5 * t), fat, 26), "eye", None, soft=True, tones=lambda i, k: [.05, .1, -.15, -.1][k])
for r0, r1, w, a1 in ((.440, .462, .012, 322), (.418, .420, .011, 338), (.402, .388, .009, 306)): p = b.part("halo", .4, 1.1); p.loft(stroke(262, a1, lambda t: r0 + (r1 - r0) * t, lambda t: w * (1 - t) ** .6 + .0015, 8), "eye", None, soft=True)

# --- a sleeve, down along -y from the shoulder, wide and torn at the end; the same from both sides
S = 10; cuff = r.uniform(-.03, .03, S)
sl = lambda w, d, y, t=0.0: [A(np.cos(a) * w * (1.05 if k % 2 else .95), y + (cuff[k] + (-.03 if k % 2 else .02)) * t - .10 * t * abs(np.sin(a)), np.sin(a) * d * (1.05 if k % 2 else .95)) for k in range(S) for a in [2 * np.pi * k / S]]
p = b.part("sleeve", 1.05); p.loft([sl(.075, .085, .05), sl(.105, .115, -.08), sl(.125, .155, -.26), sl(.165, .215, -.40, .7), sl(.175, .230, -.47, 1.0)], lambda i, k: "hem" if i == 3 else "robe", Y, caps=False, tones=lambda i, k: (.08 if k % 2 else -.12) + [-.05, .04, .02, .0][i])
p = b.part("sleeve", .0, .7); p.loft([sl(.160, .212, -.455, 1.0), sl(.07, .09, -.28)], "dark", Y)

# --- a bell, about the loop it hangs by: bronze gone gold where hands have rubbed it, and a clapper that glows
p = b.part("bell", .9, 1.1); p.loft([[A(np.cos(a) * .046, -.030 + np.sin(a) * .050, 0) + (A(np.cos(a), np.sin(a), 0) * np.cos(t) + Z * np.sin(t)) * .018 for t in np.radians(np.arange(4) * 90)] for a in np.radians(np.arange(8) * 45)], "gold", None, loop=True)
G = 12; prof = [(.0, -.055), (.055, -.060), (.115, -.095), (.140, -.16), (.150, -.21), (.166, -.215), (.170, -.245), (.158, -.250), (.172, -.315), (.232, -.385), (.236, -.415), (.205, -.420), (.13, -.33), (0, -.30)]
p = b.part("bell", 1.05, 1.1); ids = p.loft(turned(prof[::-1], G), lambda i, k: "dark" if i in (0, 1) else "gold", "round", round=lambda i, k: {0: 1, 1: 1, 2: 2, 3: 3, 4: 4, 5: 4, 6: 5, 7: 5, 8: 6, 9: 7, 10: 7, 11: 7, 12: 7}.get(i, 8), tones=lambda i, k: {2: -.2, 3: .0, 4: -.08, 6: .12, 9: .04}.get(i, 0))
for i in (3, 4, 6, 7, 8): 
    for k in range(G): p.seam(ids[i][k], ids[i][(k + 1) % G], .7)
for k in range(4): a = np.pi / 2 * k + .4; b.mark("bell", [(np.cos(a) * .15, -.11, np.sin(a) * .15), (np.cos(a) * .16, -.20, np.sin(a) * .16)], .008, far=.05)
p = b.part("clapper", .35, 1.2); p.loft(turned([(0, -.50), (.055, -.485), (.074, -.435), (.050, -.385), (.016, -.35), (0, -.31)], 8), "eye", "round", round=True)

if __name__ == "__main__": b.finish("bell", RAMPS, 1024, bend=56)
