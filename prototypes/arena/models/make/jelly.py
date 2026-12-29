"""The Lantern Jelly in brush and ink.
    python jelly.py
Writes models/jelly.glb (body, cap, light, head, eyes, arm0, arm1, arm2) and models/jelly.png. A jellyfish that is a paper lantern: silk on hoops, lit from inside, a band of light above its rim, a torn frill, one big eye like a ship's lamp, and arms like strings of beads."""
from brush import *
Y = A(0, 1, 0); Z = A(0, 0, 1); X = A(1, 0, 0)
SILK = dict(ramp=["16083c", "34187c", "6428bc", "a044dc", "dc6cec", "fca8ec", "ffe4f8"], ink="0a0420", light=(.10, .03, .14), base=.44, scratch=.6, shine=.5)
FRILL = dict(ramp=["34145c", "7430a0", "c060cc", "f498dc", "ffd4ec", "fffaff"], ink="100624", light=(.10, .04, .08), base=.56, scratch=.3)
GOLD = dict(ramp=["3a1830", "743824", "b8701c", "eaa82c", "ffdc6c", "fff8cc"], ink="1a0a10", light=(.22, .05, .06), base=.46, scratch=.3)
BEAD = dict(ramp=["062850", "085480", "0c94b4", "30d0dc", "90f4ec", "f0fffc"], ink="041428", light=(.16, .04, .10), base=.48, scratch=.2, shine=.9)
DARK = dict(ramp=["060420", "0e0836", "1c1254", "302074", "4a349c"], ink="060418", light=(.12, .04, .05), base=.34, scratch=.2, shine=.2)
EYE = dict(ramp=["d84c04", "ff840c", "ffae1c", "ffd860", "fff8d8"], ink="3a1408", light=(.05, .1, .05), shine=0, scratch=0, base=.5)
IRON = dict(ramp=["080524", "150c40", "2a1c68", "4c389c", "8a74cc", "d0c4f0"], ink="060418", light=(.26, .05, .06), base=.36, scratch=.3)
RAMPS = dict(iron=IRON, silk=SILK, frill=FRILL, gold=GOLD, bead=BEAD, dark=DARK, eye=EYE)
b = Body(31, 1.05); r = np.random.default_rng(6); N = 16
circ = lambda rad, y, n=N, wob=None: [A(np.cos(a) * rad, y + (0 if wob is None else wob[k]), np.sin(a) * rad) for k in range(n) for a in [2 * np.pi * (k + .5) / n]]
def hoop(m, rad, y, th, stuff="gold", line=.9, n=N, tall=1.0): q = b.part(m, line, 1.0); q.loft([[A(np.cos(a) * (rad + th * np.cos(t)), y + th * tall * np.sin(t), np.sin(a) * (rad + th * np.cos(t))) for t in np.radians(np.arange(5) * 72 + 18)] for a in 2 * np.pi * (np.arange(n) + .5) / n], stuff, None, loop=True, soft=True, tones=lambda i, k: [.04, .14, -.04, -.22, -.16][k])

# --- the bell, about its joint (0, .06, 0): silk on hoops, a fold at each one. It is brightest low down, where the light is
H = [(.790, .135), (.745, .285), (.650, .425), (.500, .545), (.300, .635), (.095, .680)]; rows = []; 
for i, ((r0, y0), (r1, y1)) in enumerate(zip(H, H[1:])):
    d = unit(A(y1 - y0, -(r1 - r0), 0)); m = ((r0 + r1) / 2 + d[0] * .042, (y0 + y1) / 2 + d[1] * .042); rows += [(r0, y0), (r0 * .72 + r1 * .28 + d[0] * .034, y0 * .72 + y1 * .28 + d[1] * .034), (r0 * .28 + r1 * .72 + d[0] * .034, y0 * .28 + y1 * .72 + d[1] * .034)]
rows.append(H[-1])
p = b.part("cap", 1.1); ids = p.loft([circ(a, y) for a, y in rows], "silk", Y, round=lambda i, k: i // 3, tones=lambda i, k: [.24, .10, -.03, -.14, -.22][min(i // 3, 4)] + (.03 if i % 3 == 1 else -.03) if i >= 0 else 0)
for i in range(1, 5):
    for k in range(N): p.seam(ids[i * 3][k], ids[i * 3][(k + 1) % N], 1.15)
for a in np.radians((45, 135, 225, 315)):   # the four pale rings that every moon jelly wears
    c = A(np.cos(a) * .36, .60, np.sin(a) * .36); u = A(-np.sin(a), 0, np.cos(a)); w = A(np.cos(a), -.55, np.sin(a)); b.mark("cap", [c + u * np.cos(t) * .125 + w * np.sin(t) * .105 for t in np.linspace(np.radians(-235), np.radians(55), 17)], .030, "frill", far=.14)
for a in np.radians(np.arange(8) * 45 + 11): b.mark("cap", [(np.cos(a) * .80, .16, np.sin(a) * .80), (np.cos(a + .03) * .79, .22, np.sin(a + .03) * .79), (np.cos(a) * .76, .28, np.sin(a) * .76)], .012, "frill", far=.08)
# the band of light, in an iron frame
p = b.part("light", .2, 1.0); p.loft([circ(a, y) for a, y in ((.775, -.03), (.800, .02), (.803, .08), (.780, .135))], "eye", "round", round=True, caps=False, tones=lambda i, k: [-.02, .06, .0][i])
p = b.part("cap", .0, .5); p.loft([circ(.70, -.03), circ(.50, .30), circ(.10, .42)], "dark", Y)
for k in range(8): a = 2 * np.pi * (k + .5) / 8; d = A(np.cos(a), 0, np.sin(a)); w = np.cross(Y, d); q = b.part("cap", .75, 1.0); q.loft([[d * (rad + e) + w * s * .024 + Y * y for s, e in ((-1, 0), (0, .022), (1, 0), (0, -.03))] for rad, y in ((.785, -.05), (.812, .02), (.815, .08), (.795, .15))], "iron", Y, tones=lambda i, k: [.02, .10, -.1, -.1][k])
hoop("cap", .800, -.048, .038, "iron", tall=.9); hoop("cap", .790, .146, .024, "iron")
# the frill under it, torn
M = 32; tear = r.uniform(-.03, .03, M); fr = lambda rad, y, t, wave: [A(np.cos(a) * rad * (1 + wave * np.cos(np.pi * k)), y - (.050 if k % 2 == 0 else -.040) * t + tear[k] * t, np.sin(a) * rad * (1 + wave * np.cos(np.pi * k))) for k in range(M) for a in [2 * np.pi * k / M]]
p = b.part("cap", .95); ids = p.loft([fr(.70, -.05, 0, 0), fr(.800, -.07, 0, .01), fr(.825, -.155, .7, .035), fr(.800, -.225, 1, .045), fr(.780, -.215, 1, .040), fr(.72, -.08, 0, 0)], "frill", Y, loop=True, tones=lambda i, k: [.0, -.06, .06, -.2, -.25, -.2][i] + (.06 if k % 2 else -.08))
# a gold knob on top, and the ring it once hung by
p = b.part("cap", 1.0, 1.1); p.loft(turned([(.125, .665), (.140, .690), (.120, .715), (.060, .730), (.045, .760), (.062, .780), (.030, .805)], 9), "gold", "round", tones=lambda i, k: [-.1, .12, .06, -.15, .0, .10][i] if i >= 0 else .1)
q = b.part("cap", .8, 1.1); q.loft([[A(np.cos(a) * (.062 + .016 * np.cos(t)), .855 + np.sin(a) * (.062 + .016 * np.cos(t)), .016 * np.sin(t)) for t in np.radians(np.arange(4) * 90)] for a in np.radians(np.arange(9) * 40)], "gold", None, loop=True, soft=True)

# --- what is under the bell: a dark bowl the arms hang from
p = b.part("body", .9, .7); p.loft(turned([(.004, -.33), (.16, -.30), (.32, -.18), (.42, -.02), (.44, .10)], 10), "dark", Y, round=True); hoop("body", .345, -.150, .030, n=12)

# --- the eye, about its joint (0, -.03, -.56): a ship's lamp
o = unit(A(0, .40, -.92)); up = unit(A(0, .92, .40)); c = A(0, .03, -.17); ro = lambda rad, h, n=12: [c + (X * np.cos(a) + up * np.sin(a)) * rad + o * h for a in 2 * np.pi * (np.arange(n) + .5) / n]
p = b.part("head", 1.05, 1.1); ids = p.loft([ro(.20, -.16), ro(.315, -.08), ro(.345, .0), ro(.330, .062), ro(.270, .080), ro(.225, .045)], "gold", "round", caps=False, tones=lambda i, k: [-.24, -.12, .02, .14, -.12][i] + .05 * np.sin(2 * np.pi * (k + 1) / 12))
for k in range(12): p.seam(ids[3][k], ids[3][(k + 1) % 12], .9)
for k in range(6): a = 2 * np.pi * (k + .25) / 6; q = b.part("head", .5, 1.2); g = c + (X * np.cos(a) + up * np.sin(a)) * .304 + o * .068; q.loft([[g + (X * np.cos(t) + up * np.sin(t)) * w + o * h for t in np.radians(np.arange(5) * 72)] for w, h in ((.028, 0), (.028, .018), (.012, .030))], "gold", X, tones=lambda i, k: .1)
p = b.part("eyes", .3, 1.4); p.loft([ro(.232, .0), ro(.228, .050), ro(.185, .105), ro(.110, .140), ro(.030, .150)], "eye", "round", round=True, tones=lambda i, k: [-.10, -.04, .04, .10][i] if i >= 0 else .1)
p = b.part("head", .0, 1.4); p.loft([[c + (X * np.cos(a) * w + up * (np.sin(a) * h_ + .012)) + o * h for a in 2 * np.pi * np.arange(8) / 8] for w, h_, h in ((.072, .098, .10), (.070, .095, .148), (.045, .06, .158))], "dark", up)
q = b.part("head", .9, 1.1); q.loft([[c + X * np.sin(a) * rad + up * np.cos(a) * rad + o * (h if h < .09 else .09 + (h - .09) * np.cos(a * 1.05)) for rad, h in ((.350, -.05), (.372, .10), (.290, .190), (.268, .165), (.33, .08))] for a in np.radians((-82, -56, -28, 0, 28, 56, 82))], "gold", None, soft=True, tones=lambda i, k: [-.1, .12, -.02, -.2, -.2][k])   # a hood over the lamp

# --- the arms, down along -y from the joint: glass beads on a string, the last one a drop
def bead(m, rows, n=7): q = b.part(m, .9, 1.0); q.loft([[A(np.cos(a) * w, -y, np.sin(a) * w) for a in 2 * np.pi * (np.arange(n) + .5) / n] for y, w in rows], "bead", Y, round=lambda i, k: 0, tones=lambda i, k: .10 - .22 * (i / len(rows)) if i >= 0 else 0)
bead("arm0", [(-.04, .050), (.0, .098), (.12, .108), (.22, .090), (.285, .050)]); bead("arm0", [(.275, .040), (.30, .058), (.33, .040)], 6)
bead("arm1", [(.0, .040), (.03, .078), (.13, .086), (.23, .068), (.285, .036)]); bead("arm1", [(.275, .030), (.30, .046), (.33, .030)], 6)
bead("arm2", [(.0, .030), (.03, .056), (.10, .064), (.20, .046), (.34, .003)], 6)

if __name__ == "__main__": b.finish("jelly", RAMPS, 1024, bend=60)
