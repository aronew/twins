"""The Mite in brush and ink.
    python mite.py
Writes models/mite.glb (body, head, eyes, thigh, shin) and models/mite.png. It is small and there are many of it: few planes, one big shape, pale pincers."""
from brush import *
Y = A(0, 1, 0); Z = A(0, 0, 1)
SHELL = dict(ramp=["0b0a2c", "161c4c", "24387a", "3658a4", "5a86c4", "94bcdc", "e6f4f4"], ink="080716", light=(.22, .05, .08), base=.42, scratch=.45)
UNDER = dict(ramp=["0a0822", "12123a", "1c2456", "2a3c78", "42609a", "7094b8"], ink="080716", light=(.18, .05, .05), shine=.3, base=.34)
LEG = dict(ramp=["0b0a2c", "161c4c", "22346e", "324e92", "5076b0", "8cb2d2", "e6f4f4"], ink="080716", light=(.12, .03, .05), shine=.6, scratch=.3, base=.44)
BONE = dict(ramp=["3c2a4c", "6a5868", "a08c82", "cdb898", "ecdcb8", "fff6dc"], ink="150a14", light=(.18, .06, .05), scratch=.25, base=.56)
FIN = dict(ramp=["1c1650", "343a8a", "5468ba", "86a4de", "c0dcf2", "f2fbfa"], ink="080716", light=(.10, .08, .08), base=.46)
FACE = dict(ramp=["080516", "0e0a26", "16123a", "221e52", "343272"], ink="06040e", light=(.12, .05, .04), shine=0, base=.34)
EYE = dict(ramp=["e06408", "ff8c0c", "ffae1c", "ffd860", "fff8d8"], ink="4a1a08", light=(.05, .1, .05), shine=0, scratch=0, base=.5)
RAMPS = dict(shell=SHELL, under=UNDER, leg=LEG, bone=BONE, fin=FIN, face=FACE, eye=EYE)
b = Body(3, .62); ring = ringer(5, .006)

# --- the belly, then the hind shell, then the hood that lies over it. The hood has a pale rim
p = b.part("body", .62); p.loft([ring(z, [(0, t, 0), (w, .30, 0), (.66 * w, d, 0), (0, d, 0)]) for z, w, t, d in [(-.30, .16, .42, .20), (-.05, .24, .44, .15), (.26, .20, .42, .18), (.40, .08, .38, .26)]], "under", Z)
p = b.part("body", .80); ids = p.loft([ring(z, [(0, t, dz), (.60 * w, t - .05, dz * .5), (w, r + .34 * (t - r), 0), (.88 * w, r, 0), (0, r + .02, 0)]) for z, w, t, r, dz in [(-.10, .29, .60, .25, 0), (.16, .32, .62, .24, .02), (.36, .24, .52, .26, .02), (.50, .09, .38, .31, .0)]], lambda i, k: "under" if k in (3, 4) else "shell", Z, tones=lambda i, k: {0: .08, 7: .02, 1: -.03, 6: -.08, 2: -.18, 5: -.22}.get(k, 0) + (-.08 if i == 2 else 0))
for k in (0, 1, 2, 5, 6, 7): p.seam(ids[1][k], ids[1][(k + 1) % 8], .8)
p = b.part("body", 1.0); ids = p.loft([ring(z, [(0, t, dz), (.56 * w, t - .035, dz * .6), (w, r + .38 * (t - r), 0), (1.02 * w, r + .055, .0), (.90 * w, r - .01, .01), (0, r + .02, 0)]) for z, w, t, r, dz in [(-.40, .20, .50, .37, -.05), (-.27, .34, .63, .28, -.03), (-.04, .37, .71, .25, .05), (.02, .31, .66, .30, .05)]], lambda i, k: "under" if k in (4, 5) else "bone" if k in (3, 6) else "shell", Z, tones=lambda i, k: {0: .14, 9: .08, 1: .02, 8: -.03, 2: -.14, 7: -.18, 3: .0, 6: -.06}.get(k, 0) + (-.14 if i == 2 else .06 if i == 0 else 0))
for k in (0, 1, 2, 3, 6, 7, 8, 9): p.seam(ids[2][k], ids[2][(k + 1) % 10], 1.2)
# --- three fins, bent back like a wave
def fin(z, y, h, l, lean):
    q = b.part("body", .75, 1.1); q.loft([[A(0, yy, zz - ll * .5), A(t, yy, zz - ll * .08), A(0, yy - .01, zz + ll * .5), A(-t, yy, zz - ll * .08)] for yy, zz, ll, t in [(y - .06, z, l, .045), (y + h * .42, z + lean * .30, l * .74, .034), (y + h * .80, z + lean * .72, l * .36, .018), (y + h, z + lean * 1.12, .004, .001)]], "fin", None, lines=[.8, .75, .6, .3], soft=True, tones=lambda i, k: [.10, -.10, -.16, .04][k])
fin(-.20, .66, .30, .27, .20); fin(.08, .62, .23, .20, .17); fin(.28, .54, .17, .15, .13)

# --- the head, about its own joint (0, .36, -.34): a dark face under the hood, two angry eyes, two big pincers
p = b.part("head", .7, 1.2); p.loft([ring(z, [(0, t, 0), (.62 * w, t, 0), (w, m, 0), (.60 * w, d, 0), (0, d, 0)]) for z, w, t, m, d in [(.16, .22, .12, .0, -.13), (-.055, .285, .135, .015, -.15), (-.225, .205, -.030, -.075, -.145)]], "face", Z)
for s in (-1, 1):
    P0, P1, P2 = A(.02 * s, .10, -.105), A(.25 * s, .10, -.050), A(.13 * s, -.02, -.215); o = np.cross(P1 - P0, P2 - P0); o = unit(o * -np.sign(o[2])); u = unit(P0 - P1); u = unit(u - o * (u @ o)); w = np.cross(o, u); w = w * np.sign(w[1]); c = A(.122 * s, .058, -.140)
    e = b.part("eyes", .45, 1.6); pts = [(-.118, .070), (-.03, .052), (.084, -.004), (.094, -.030), (.02, -.060), (-.090, -.044)]
    e.loft([[c + u * x * f + w * y * f + o * h for x, y in pts] for f, h in [(1.0, -.03), (1.0, .022), (.55, .036)]], "eye", u)
    j = b.part("head", .9, 1.2); j.loft(tube([(.15 * s, -.09, -.06), (.27 * s, -.11, -.20), (.29 * s, -.14, -.37), (.18 * s, -.16, -.50), (.035 * s, -.17, -.53)], [.050, .078, .070, .044, .003], 6, (0, 1, 0), .82), "bone", None, lines=[.8, .95, .9, .7, .25], soft=True, tones=lambda i, k: [.10, -.06, -.20, -.16, .0, .14][k])
    t = b.part("head", .6, 1.2); t.loft(tube([(.235 * s, -.12, -.31), (.13 * s, -.135, -.365)], [.040, .002], 4, (0, 1, 0), .9), "bone", None, lines=[.6, .25], soft=True)   # a tooth on the inside

# --- a leg, along +y from the joint, +z is the outside. The claw is pale, so you see its feet on every floor
def bar(mesh, rows, stuff, line=.72):
    q = b.part(mesh, line, 1.1); q.loft([[A(np.sin(a) * w, y, np.cos(a) * d + o) for a in np.radians(np.arange(5) * 72 + 36)] for y, w, d, o in rows], stuff, Y, tones=lambda i, k: [.12, -.14, -.22, -.10, .06][k])
bar("thigh", [(-.03, .040, .040, 0), (.04, .062, .062, 0), (.24, .070, .072, .006), (.30, .040, .040, 0)], "leg")
bar("shin", [(-.04, .040, .040, 0), (.02, .066, .068, .006), (.20, .056, .060, .006), (.255, .074, .078, .006)], "leg")
bar("shin", [(.235, .056, .058, .004), (.30, .054, .058, .006), (.40, .030, .032, .006), (.48, .002, .002, 0)], "bone", .7)

if __name__ == "__main__": b.finish("mite", RAMPS, 512)
