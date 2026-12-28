"""The painted surface that every sculpted stone wears. One square picture that repeats without a seam; each colour of it is a different layer:
  red    carved lines, like the rings in cut wood (1: on the line)
  green  brush strokes: broad dabs, lighter and darker
  blue   patches: where moss, rust and wear begin
  alpha  small chips and scratches
    python paint.py            writes ../paint.png
A picture painted by hand, or by a generator, can take its place: same size, same four layers."""
import os, numpy as np, numba as nb
from PIL import Image
N = 1024; rng = np.random.default_rng(7)

def hills(cells, seed):
    """Smooth random hills that repeat."""
    g = np.random.default_rng(seed).random((cells, cells)); t = np.arange(N) / N * cells; i = t.astype(int); f = t - i; f = f * f * f * (f * (f * 6 - 15) + 10); a = g[np.ix_(i % cells, i % cells)]; b = g[np.ix_(i % cells, (i + 1) % cells)]; c = g[np.ix_((i + 1) % cells, i % cells)]; d = g[np.ix_((i + 1) % cells, (i + 1) % cells)]; fx = f[None]; fy = f[:, None]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy
def layered(cells, seed, n=4):
    v = 0; w = 0
    for k in range(n): v = v + hills(cells * 2 ** k, seed + k) * .5 ** k; w += .5 ** k
    return v / w
def look(img, x, y): return img[(y.astype(int)) % N, (x.astype(int)) % N]
norm = lambda a: (a - a.min()) / (a.max() - a.min())
X, Y = np.meshgrid(np.arange(N), np.arange(N))

# carved lines: the same height all along each line, thick in one place and thin in another, and gone where nobody carved
h = hills(3, 1) * .72 + hills(6, 2) * .28; wx = (hills(5, 3) - .5) * 90; wy = (hills(5, 4) - .5) * 90; h = look(h, X + wx, Y + wy); from scipy.ndimage import gaussian_filter as gf
h = gf(h, 3, mode="wrap"); gy, gx = np.gradient(np.pad(h, 1, mode="wrap")); g = np.hypot(gx, gy)[1:-1, 1:-1]; k = 15; d = np.abs((h * k) % 1 - .5); d = (.5 - d) / np.maximum(g * k, 1e-4); wide = 1.2 + 3.4 * layered(6, 40, 2) ** 2 * 2; line = np.clip(wide - d + .8, 0, 1) * np.clip((g * k - .012) * 90, 0, 1)
line *= np.clip((layered(4, 50, 3) - .43) * 9, 0, 1)

@nb.njit(cache=True)
def dabs(img, x, y, ang, lng, wid, val, amt, tex):
    n = img.shape[0]
    for i in range(len(x)):
        c = np.cos(ang[i]); s = np.sin(ang[i]); r = int(lng[i] + wid[i] + 2)
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                u = dx * c + dy * s; v = -dx * s + dy * c; u += v * v / (wid[i] * 5); q = max(abs(u) / lng[i], 0.0); e = abs(v) / wid[i]; hair = tex[int((v / wid[i] + 1) * 31) % 64, (i * 7) % 64]
                if q < 1 and e < 1:
                    m = min(1.0, (1 - q ** 3) * 5 * (0.45 + hair)) * min(1.0, (1 - e) * 4) * amt[i] * (0.55 + 0.45 * hair); a = (int(y[i]) + dy) % n; b = (int(x[i]) + dx) % n; img[a, b] += (val[i] - img[a, b]) * m
flow = hills(3, 60) * 3.2 + .5; brush = np.full((N, N), .5)
for size, count in [(1.0, 2600), (.55, 5200), (.28, 7000)]:
    x = rng.random(count) * N; y = rng.random(count) * N; dabs(brush, x, y, look(flow, x, y) + rng.normal(0, .28, count), (50 * size * rng.uniform(.6, 1.4, count)), (17 * size * rng.uniform(.6, 1.4, count)), np.clip(look(layered(5, 70, 2), x, y) * 1.1 - .05 + rng.normal(0, .17, count), 0, 1), rng.uniform(.35, .85, count), rng.random((64, 64)))
brush = norm(gf(brush, .7, mode="wrap")); lo, hi = np.quantile(brush, [.01, .99]); brush = np.clip((brush - lo) / (hi - lo), 0, 1)

patch = norm(look(layered(6, 80, 5), X + (hills(20, 90) - .5) * 30, Y + (hills(20, 91) - .5) * 30)); lo, hi = np.quantile(patch, [.01, .99]); patch = np.clip((patch - lo) / (hi - lo), 0, 1)
chip = np.zeros((N, N)); count = 900; x = rng.random(count) * N; y = rng.random(count) * N; dabs(chip, x, y, look(flow, x, y) + rng.normal(0, .9, count), rng.uniform(3, 16, count), rng.uniform(1.0, 3.2, count), np.ones(count), np.full(count, .95), np.ones((64, 64)) * .8); chip = np.clip(chip, 0, 1)
out = np.stack([line, brush, patch, chip], -1); Image.fromarray((np.clip(out, 0, 1) * 255 + .5).astype("u1"), "RGBA").save(os.path.dirname(os.path.abspath(__file__)) + "/../paint.png", optimize=True); print("ok")
