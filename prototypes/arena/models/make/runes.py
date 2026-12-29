"""The eight signs of Runestone Court, as distances: bright on the line, darker the farther away, so they stay sharp at any size and can have a glow.
    python runes.py            writes ../runes.png (four across, two down)"""
import os, numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt as edt
B = 8; C = 128; big = C * B; out = np.zeros((C * 2, C * 4)); arc = lambda x, y, r, a, b, n=40: [(x + r * np.cos(np.radians(t)), y + r * np.sin(np.radians(t))) for t in np.linspace(a, b, n)]
def teeth(x, y, r, a, b, n): return [[(x + r * np.cos(t), y + r * np.sin(t)), (x + (r + .17) * np.cos(t), y + (r + .17) * np.sin(t))] for t in np.radians(np.linspace(a, b, n))]
SIGNS = [   # x to the right, y up, from -1 to 1. Lines, and dots as (x, y, r)
    ([arc(0, -.28, .52, 0, 180), [(-.78, -.28), (.78, -.28)], arc(0, -.28, .18, 0, 180), [(0, -.28), (0, -.72)]] + teeth(0, -.28, .52, 18, 162, 5), []),                      # half a gear: the sun of the ones who built it
    ([[(-.34, -.70), (-.34, .22)], [(.34, -.70), (.34, .22)], [(-.34, -.18), (.34, -.18)], [(-.62, -.70), (.62, -.70)]], [(-.34, .56, .13), (.34, .56, .13)]),                      # two who belong together
    ([[(.62, -.62), (-.62, -.62), (-.62, .62), (.62, .62), (.62, -.26), (-.26, -.26), (-.26, .26), (.22, .26), (.22, .06)]], []),                                                    # the way in
    ([[(0, .74), (.46, .20), (0, -.34), (-.46, .20), (0, .74)], [(0, -.34), (0, -.76)], [(-.30, -.60), (.30, -.60)]], [(0, .20, .11)]),                                              # the core
    ([[(-.72, -.62), (-.72, -.20), (-.24, -.20), (-.24, .22), (.24, .22), (.24, .62), (.72, .62)], [(.10, -.62), (.72, -.62)], [(.72, -.62), (.72, .10)]], [(-.52, .46, .12)]),          # steps
    ([arc(0, .26, .40, -50, 230), [(-.26, -.05), (-.26, -.72), (.0, -.72)], [(.26, -.05), (.26, -.40)]], [(0, .26, .12)]),                                                       # the keeper
    ([[(-.60, .56), (.60, .56)], [(-.60, .10), (.10, .10)], [(-.60, -.36), (.60, -.36)], [(.60, .56), (.60, .10)], [(-.60, -.36), (-.60, -.74)]], [(.42, -.02, .10), (.20, -.72, .10)]),  # a sentence
    ([[(0, -.76), (0, .72)], [(-.34, .36), (0, .72), (.34, .36)], arc(0, -.16, .46, 25, 155), arc(0, -.16, .46, 205, 335)], []),                                                   # what rises
]
for i, (lines, dots) in enumerate(SIGNS):
    im = Image.new("L", (big, big), 255); d = ImageDraw.Draw(im); P = lambda q: (big / 2 + q[0] * big * .40, big / 2 - q[1] * big * .40)
    for l in lines: d.line([P(q) for q in l], fill=0, width=3 * B // 2)
    for x, y, r in dots: a, b = P((x, y)); r *= big * .40; d.ellipse([a - r, b - r, a + r, b + r], fill=0)
    e = edt(np.asarray(im) > 128)[B // 2::B, B // 2::B] / big; y, x = divmod(i, 4); out[y * C:(y + 1) * C, x * C:(x + 1) * C] = np.clip(1 - e / .20, 0, 1)
p = os.path.dirname(os.path.abspath(__file__)) + "/../runes.png"; Image.fromarray((out * 255 + .5).astype("u1"), "L").save(p, optimize=True); print(os.path.getsize(p) // 1024, "KB")
