"""The Prism Eye in brush and ink.
    python prism.py
Writes models/prism.glb (body, head, eyes, lid_u, lid_d, ring, gems, shards) and models/prism.png. A cut stone somebody has set in gold and given an eye. It looks bored, its lid half down, until it opens for its beam. Round it a hoop like that of an old star globe."""
from brush import *
Y = A(0, 1, 0); Z = A(0, 0, 1); X = A(1, 0, 0)
BLUE = dict(ramp=["081448", "10308c", "1c64cc", "48a8ec", "a4e0fc", "ffffff"], ink="060a28", light=(.20, .05, .10), base=.42, scratch=.7, shine=1.4)
VIOLET = dict(ramp=["1a0a50", "3c2090", "7044d0", "a888f0", "dcccfc", "ffffff"], ink="0a0628", light=(.20, .05, .10), base=.42, scratch=.7, shine=1.4)
CYAN = dict(ramp=["063058", "0c6898", "1cb0cc", "74e4e8", "d8fcf8", "ffffff"], ink="04142c", light=(.18, .05, .10), base=.50, scratch=.6, shine=1.4)
ROSE = dict(ramp=["34105c", "7830a8", "c45cd8", "f4a4f0", "ffe0fc", "ffffff"], ink="0e0628", light=(.18, .05, .10), base=.46, scratch=.6, shine=1.4)
GOLD = dict(ramp=["3a1830", "743824", "b8701c", "eaa82c", "ffdc6c", "fff8cc"], ink="1a0a10", light=(.22, .05, .07), base=.46, scratch=.4)
LID = dict(ramp=["080424", "160c48", "301c80", "5438b4", "8c78dc", "dcd4fa"], ink="060318", light=(.26, .05, .06), base=.34, scratch=.6)
DARK = dict(ramp=["050418", "0c0830", "18124a", "2a206a"], ink="050414", light=(.1, .04, .04), shine=0, scratch=0, base=.3)
EYE = dict(ramp=["d84c04", "ff840c", "ffae1c", "ffd860", "fff8d8"], ink="3a1408", light=(.05, .1, .05), shine=0, scratch=0, base=.5)
RAMPS = dict(blue=BLUE, violet=VIOLET, cyan=CYAN, rose=ROSE, gold=GOLD, lid=LID, dark=DARK, eye=EYE)
b = Body(37, 1.0); r = np.random.default_rng(14)

# --- the stone: thirty-six facets, each with a colour of its own
def stone(m, rings, tips, n, stuffs, at=(0, 0, 0), R=None, line=1.05, wob=.018, seed=0):
    """rings: (radius, height); every second one is turned by half a facet, so all planes are triangles. tips: the height of the lower and the upper point."""
    q = b.part(m, line, 1.0); rr = np.random.default_rng(seed + 3); ids = [q.add([A(np.cos(a) * (w + rr.uniform(-wob, wob)), y + rr.uniform(-wob, wob), np.sin(a) * (w + rr.uniform(-wob, wob))) for a in 2 * np.pi * (np.arange(n) + .5 * (i % 2)) / n]) for i, (w, y) in enumerate(rings)]; lo, hi = q.add([A(0, tips[0], 0), A(.02, tips[1], 0)], line * .7); f = 0
    def face(t):
        nonlocal f; v = np.mean([q.V[i] for i in t], 0); q.face(t, stuffs[f % len(stuffs)], Y + unit(v * A(1, 0, 1)) * .4, tone=[-.10, .12, .0, -.16, .08][f % 5]); f += 1
    for k in range(n): face([lo, ids[0][(k + 1) % n], ids[0][k]])
    for i, (a, c) in enumerate(zip(ids, ids[1:])):
        for k in range(n):
            j = (k + 1) % n
            if i % 2 == 0: face([a[k], a[j], c[k]]); face([a[j], c[j], c[k]])
            else: face([a[k], a[j], c[j]]); face([a[k], c[j], c[k]])
    for k in range(n): face([ids[-1][k], ids[-1][(k + 1) % n], hi])
    q.move(0, R, at); return q
stone("body", [(.405, -.16), (.495, .12), (.305, .54)], (-.82, .92), 6, ["blue", "violet", "cyan", "blue", "rose", "violet", "blue"])
b.mark("body", [(.30, .52, .10), (.36, .38, .12), (.40, .30, .05), (.46, .16, .08)], .010, far=.12, wild=.012); b.mark("body", [(-.44, .10, .16), (-.38, -.05, .20), (-.36, -.20, .14)], .010, far=.12, wild=.012); b.mark("body", [(.10, .70, .16), (.05, .56, .28), (.10, .44, .30)], .009, far=.12, wild=.012)
def claw(pts, w): q = b.part("body", .95, 1.1); q.loft(tube(pts, [w, w * 1.15, w * .95, w * .5], 5, Y), "gold", None, soft=True, tones=lambda i, k: [.10, -.06, -.2, -.16, .06][k])
claw([(0, .40, -.44), (0, .52, -.385), (0, .62, -.285), (0, .68, -.19)], .050); claw([(0, -.28, -.40), (0, -.38, -.33), (0, -.48, -.235), (0, -.54, -.16)], .046)
for s in (-1, 1): claw([(.34 * s, .08, -.42), (.46 * s, .10, -.28), (.525 * s, .11, -.10), (.51 * s, .12, .06)], .050)

# --- the eye, about its joint (0, .06, -.40): a gold socket, the eye itself, a slit for a pupil
o = unit(A(0, .42, -.91)); up = unit(A(0, .91, .42)); E = A(0, .02, -.05); c = E + o * .02; ro = lambda rad, h, n=12: [c + (X * np.cos(a) + up * np.sin(a)) * rad + o * h for a in 2 * np.pi * (np.arange(n) + .5) / n]
p = b.part("head", 1.1, 1.1); ids = p.loft([ro(.24, -.20), ro(.385, -.12), ro(.425, -.02), ro(.400, .060), ro(.315, .085), ro(.272, .040)], "gold", "round", caps=False, tones=lambda i, k: [-.24, -.14, .02, .14, -.14][i] + .06 * np.sin(2 * np.pi * (k + 1) / 12))
for k in range(12): p.seam(ids[3][k], ids[3][(k + 1) % 12], .9); p.seam(ids[4][k], ids[4][(k + 1) % 12], .8)
for k in range(8): a = 2 * np.pi * (k + .5) / 8; g = c + (X * np.cos(a) + up * np.sin(a)) * .362 + o * .066; b.mark("head", [g - (X * np.cos(a) + up * np.sin(a)) * .030, g + (X * np.cos(a) + up * np.sin(a)) * .030], .011, far=.06)
ball = lambda R, th, la: E + (X * np.sin(la) + (o * np.cos(th) + up * np.sin(th)) * np.cos(la)) * R   # a place on the eyeball: th up from the middle, la to the side
p = b.part("eyes", .3, 1.3); p.loft([[E + (X * np.cos(a) + up * np.sin(a)) * .245 * np.sin(t) + o * .245 * np.cos(t) for a in 2 * np.pi * (np.arange(12) + .5) / 12] for t in np.radians((95, 72, 48, 24, 6))], "eye", "round", round=True, tones=lambda i, k: [-.14, -.06, .04, .12][i] if i >= 0 else .12)
p = b.part("head", .0, 1.4); p.loft([[E + (X * x * f + up * y * f) + o * np.sqrt(max(.245 ** 2 - (x * f) ** 2 - (y * f) ** 2, 0)) * g for x, y in ((0, -.165), (.036, -.07), (.044, 0), (.036, .07), (0, .165), (-.036, .07), (-.044, 0), (-.036, -.07))] for f, g in ((1, .90), (1, 1.035), (.6, 1.05))], "dark", up)
# --- its lids, about the middle of the eye, drawn shut: a quarter of a gold ball each. The game lifts the one and drops the other
def lid(m, t0, t1, R=.268, th=.028):
    ts = np.radians(np.linspace(t0, t1, 5)); la = np.radians(np.linspace(-82, 82, 9)); f = lambda t, a, rad: ball(rad, t, a) - E; q = b.part(m, 1.0, 1.1)
    ids = q.loft([[*[f(t, a, R + (.012 if i == 0 else 0)) for a in la], *[f(t, a, R - th) for a in la[::-1]]] for i, t in enumerate(ts)], lambda i, k: "dark" if k > 8 and k < 17 else "gold" if i <= 0 else "lid", up, tones=lambda i, k: [.16, .10, .02, -.08][i] if 0 <= i and k < 8 else .1 if i < 0 else -.2)
    for k in range(8): q.seam(ids[1][k], ids[1][k + 1], .9)
    for a in (-46, -23, 0, 23, 46): a = np.radians(a); s = np.sign(t1 - t0); b.mark(m, [f(ts[0] + s * np.radians(26), a, R), f(ts[0] + s * np.radians(42), a * .92, R), f(ts[0] + s * np.radians(56), a * .8, R)], .010, far=.06)
lid("lid_u", 0, 78); lid("lid_d", 0, -78)

# --- the hoop, about its own middle, lying flat (y is up): four hands like those of a compass, a light at the foot of each
n = 28; q = b.part("ring", 1.0, .9); q.loft([[A(np.cos(a) * (.860 + x), y, np.sin(a) * (.860 + x)) for x, y in ((-.052, -.012), (-.040, .030), (.040, .030), (.052, -.012), (0, -.036))] for a in 2 * np.pi * np.arange(n) / n], "gold", None, loop=True, soft=True, tones=lambda i, k: [-.02, .12, -.04, -.2, -.2][k])
for k in range(n): a = 2 * np.pi * (k + .5) / n; d = A(np.cos(a), 0, np.sin(a)); b.mark("ring", [d * (.835 if k % 7 else .82) + Y * .03, d * (.875 if k % 7 else .90) + Y * .03], .009, far=.05)
for k in range(4):
    a = np.pi / 2 * k; d = A(np.cos(a), 0, np.sin(a)); w = np.cross(Y, d); q = b.part("ring", 1.0, 1.0); q.loft([[d * x + w * e * g + Y * y * (.4 + .6 * g / .135) for e, y in ((-1, 0), (0, .050), (1, 0), (0, -.050))] for x, g in ((.86, .050), (.93, .135), (1.02, .080), (1.24, .004))], "gold", d, lines=[.8, 1, .9, .4], soft=True, tones=lambda i, k: [.10, -.10, -.2, -.1][k])
    q = b.part("gems", .35, 1.4); q.loft([[d * .865 + (d * np.cos(t) + w * np.sin(t)) * g + Y * y for t in np.radians(np.arange(6) * 60)] for g, y in ((.062, .02), (.062, .052), (.030, .078))], "eye", d)
# --- four splinters that circle it the other way
for i in range(4): a = 2 * np.pi * (i + .5) / 4; stone("shards", [(.105, -.02), (.085, .10)], (-.30, .32), 4, [["blue", "cyan", "violet"], ["rose", "violet", "cyan"], ["cyan", "blue", "rose"], ["violet", "blue", "cyan"]][i], (np.cos(a) * .74, .46 if i % 2 else -.42, np.sin(a) * .74), turn(0, i * 40, 14), .95, .008, i)

if __name__ == "__main__": b.finish("prism", RAMPS, 1024, bend=40)
