"""Sculpting by numbers. A thing is described as a distance field (how far is this point from the surface?), so soft edges, chips, cuts and carved
grooves are all just small changes to that distance. What comes out is a smooth, light mesh with three masks painted into its corners:
  red    how open the spot is (0 deep in a corner, 1 out in the open)
  green  edges: 0.5 flat, above it an edge that sticks out, below it a groove
  blue   0 weathered stone, 1 a fresh cut
  alpha  how close it is under a ledge, where moss and rust run down from
and beside the colour (as texture coordinates) a number per block, so neighbours can differ in tone, and which kind of stuff it is
"""
import json, struct, numpy as np, numba as nb
from skimage.measure import marching_cubes
import fast_simplification

F = np.float32

# --- noise -------------------------------------------------------------------------------------------------------------------------

@nb.njit(inline="always")
def _h(x, y, z, s):
    n = (x * 374761393 + y * 668265263 + z * 2147483647 + s * 1274126177) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    n = ((n ^ (n >> 16)) * 668265263) & 0xFFFFFFFF
    return ((n ^ (n >> 15)) & 0xFFFFFF) / 16777215.0

@nb.njit(parallel=True, fastmath=True, cache=True)
def _noise(P, f, s):
    out = np.empty(P.shape[0], np.float32)
    for i in nb.prange(P.shape[0]):
        x = P[i, 0] * f[0] + 500.0; y = P[i, 1] * f[1] + 500.0; z = P[i, 2] * f[2] + 500.0
        ix = int(np.floor(x)); iy = int(np.floor(y)); iz = int(np.floor(z)); u = x - ix; v = y - iy; w = z - iz
        u = u * u * u * (u * (u * 6 - 15) + 10); v = v * v * v * (v * (v * 6 - 15) + 10); w = w * w * w * (w * (w * 6 - 15) + 10); r = 0.0
        for a in range(2):
            for b in range(2):
                for c in range(2):
                    r += (u if a else 1 - u) * (v if b else 1 - v) * (w if c else 1 - w) * _h(ix + a, iy + b, iz + c, s)
        out[i] = r * 2 - 1
    return out

def noise(P, f=1.0, s=0):
    """Smooth random hills between -1 and 1. f: how many to the metre, one number or three."""
    return _noise(np.ascontiguousarray(P, F), np.broadcast_to(np.asarray(f, np.float32), 3).copy(), int(s))

@nb.njit(parallel=True, fastmath=True, cache=True)
def _chisel(P, cell, tilt, s):
    out = np.empty(P.shape[0], np.float32)
    for i in nb.prange(P.shape[0]):
        x = P[i, 0] / cell + 500.0; y = P[i, 1] / cell + 500.0; z = P[i, 2] / cell + 500.0
        ix = int(np.floor(x)); iy = int(np.floor(y)); iz = int(np.floor(z)); best = -1e9
        for a in range(-1, 2):
            for b in range(-1, 2):
                for c in range(-1, 2):
                    jx = ix + a; jy = iy + b; jz = iz + c
                    dx = x - (jx + _h(jx, jy, jz, s)); dy = y - (jy + _h(jx, jy, jz, s + 1)); dz = z - (jz + _h(jx, jy, jz, s + 2))
                    v = (_h(jx, jy, jz, s + 3) - .5) * .5 + tilt * ((_h(jx, jy, jz, s + 4) - .5) * dx + (_h(jx, jy, jz, s + 5) - .5) * dy + (_h(jx, jy, jz, s + 6) - .5) * dz) - .55 * (dx * dx + dy * dy + dz * dz)
                    if v > best: best = v
        out[i] = best
    return out

def chisel(P, cell, amp, s=0, tilt=1.6):
    """Flat planes, as if somebody had knocked the stone into shape. cell: how big they are. amp: how deep."""
    return _chisel(np.ascontiguousarray(P, F), float(cell), float(tilt), int(s)) * F(amp)

# --- shapes ------------------------------------------------------------------------------------------------------------------------

def rot(x=0, y=0, z=0):
    """Degrees, turned round z first, then x, then y."""
    x, y, z = np.radians([x, y, z]); c, s = np.cos, np.sin
    return (np.array([[c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]]) @ np.array([[1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]]) @ np.array([[c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1]])).astype(F)

def local(P, p, R=None):
    q = P - np.asarray(p, F)
    return q if R is None else q @ R          # the inverse turn

def box(P, p, size, R=None, r=.06):
    q = np.abs(local(P, p, R)) - (np.asarray(size, F) * .5 - r)
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r

def ball(P, p, rad, R=None):
    k = np.asarray(np.broadcast_to(rad, 3), F); q = local(P, p, R); a = np.linalg.norm(q / k, axis=1); b = np.linalg.norm(q / (k * k), axis=1)
    return np.where(a < 1e-4, -k.min(), a * (a - 1) / np.maximum(b, 1e-6)).astype(F)

def stick(P, a, b, ra, rb=None, flat=1.0, R=None):
    """A round bar from a to b, thicker at one end if you like. flat squeezes it front to back."""
    rb = ra if rb is None else rb; a = np.asarray(a, F); b = np.asarray(b, F); d = b - a; q = P - a
    t = np.clip((q @ d) / (d @ d), 0, 1)[:, None]; o = q - d * t
    if flat != 1.0: o = o * np.array([1, 1, 1 / flat], F)
    return (np.linalg.norm(o, axis=1) - (ra + (rb - ra) * t[:, 0])) * (flat if flat < 1 else 1)

def path(P, pts, rads, flat=1.0, k=.1):
    out = None
    for i in range(len(pts) - 1): d = stick(P, pts[i], pts[i + 1], rads[i], rads[i + 1], flat); out = d if out is None else smin(out, d, k)
    return out

def drum(P, p, rad, h, R=None, r=.05, taper=0.0):
    q = local(P, p, R); a = np.linalg.norm(q[:, [0, 2]], axis=1) - (rad * (1 - taper * q[:, 1] / h) - r); b = np.abs(q[:, 1]) - (h * .5 - r)
    return (np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - r).astype(F)

def plane(P, p, n):
    """Below 0 on the side that n points away from."""
    n = np.asarray(n, F); n = n / np.linalg.norm(n); return (P - np.asarray(p, F)) @ n

def outline(X, pts):
    """Flat: how far from the edge of a shape drawn with corner points; below 0 inside."""
    pts = np.asarray(pts, F); return _poly(X.astype(F), pts)
@nb.njit(parallel=True, fastmath=True, cache=True)
def _poly(X, V):
    n = V.shape[0]; out = np.empty(X.shape[0], np.float32)
    for i in nb.prange(X.shape[0]):
        px = X[i, 0]; py = X[i, 1]; d = 1e18; s = 1.0; j = n - 1
        for k in range(n):
            ex = V[j, 0] - V[k, 0]; ey = V[j, 1] - V[k, 1]; wx = px - V[k, 0]; wy = py - V[k, 1]; t = min(max((wx * ex + wy * ey) / (ex * ex + ey * ey), 0.0), 1.0); bx = wx - ex * t; by = wy - ey * t; d = min(d, bx * bx + by * by)
            a = py >= V[k, 1]; b = py < V[j, 1]; c = ex * wy > ey * wx
            if (a and b and c) or (not a and not b and not c): s = -s
            j = k
        out[i] = s * np.sqrt(d)
    return out

def slab(X_dist, y, lo, hi, r=.05):
    """A flat shape given a thickness."""
    a = X_dist + r; b = np.maximum(lo - y, y - hi) + r
    return (np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - r).astype(F)

def smin(a, b, k): h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k * .25
def smax(a, b, k): return -smin(-a, -b, k)
def cut(a, b, k=.03): return smax(a, -b, k)

# --- from distance to mesh --------------------------------------------------------------------------------------------------------

class Thing:
    """f(P) gives the distance, or (distance, fresh cut 0..1, block number 0..1, kind of stuff 0..1)."""
    def __init__(self, name, f, lo, hi, step=.06, tris=4000, air=1.0, ground=None):
        self.name, self.f, self.lo, self.hi, self.step, self.tris, self.air, self.ground = name, f, np.array(lo, F), np.array(hi, F), step, tris, air, ground
    def d(self, P):
        r = self.f(P.astype(F)); return (r[0] if isinstance(r, tuple) else r).astype(F)
    def many(self, P, n=1500000): return np.concatenate([self.d(P[i:i + n]) for i in range(0, len(P), n)])

    def mesh(self):
        s = self.step; big = 4; n = np.ceil((self.hi - self.lo) / (s * big)).astype(int) + 1; ax = [self.lo[i] + np.arange(n[i]) * s * big for i in range(3)]
        G = np.stack(np.meshgrid(*ax, indexing="ij"), -1).reshape(-1, 3).astype(F); c = self.many(G).reshape(n); near = np.abs(c) < s * big * 1.9
        from scipy.ndimage import binary_dilation, zoom
        near = binary_dilation(near, iterations=1); m = (n - 1) * big + 1; V = np.empty(m, F); idx = [np.arange(m[i]) for i in range(3)]
        cx, cy, cz = [np.minimum((idx[i] + big // 2) // big, n[i] - 1) for i in range(3)]; mask = near[np.ix_(cx, cy, cz)]; V[:] = c[np.ix_(cx, cy, cz)]
        where = np.argwhere(mask); P = (self.lo + where * s).astype(F); V[mask] = self.many(P)
        V[[0, -1], :, :] = np.maximum(V[[0, -1], :, :], s); V[:, [0, -1], :] = np.maximum(V[:, [0, -1], :], s); V[:, :, [0, -1]] = np.maximum(V[:, :, [0, -1]], s)
        v, t, _, _ = marching_cubes(V, 0.0); v = (v * s + self.lo).astype(F); full = len(t)
        for agg in (3, 5, 7, 9, 11):
            if len(t) > self.tris * 1.15: v, t = fast_simplification.simplify(np.asarray(v, F), np.asarray(t, np.int32), target_count=self.tris, agg=agg)
        v = v.astype(F); t = t.astype(np.int64)
        for _ in range(2): g = self.grad(v, s * .5); v = v - g * np.clip(self.many(v), -s, s)[:, None] * .9
        g = self.grad(v, s * .6); fn = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); flip = (fn * g[t[:, 0]]).sum(1).sum() < 0
        if flip: t = t[:, [0, 2, 1]]; fn = -fn
        # what the distance says is the smooth way out; where the mesh is coarser than the detail, the faces decide
        acc = np.zeros_like(v); 
        for k in range(3): np.add.at(acc, t[:, k], fn)
        acc /= np.maximum(np.linalg.norm(acc, axis=1, keepdims=True), 1e-9); nrm = g * .65 + acc * .35; nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-9)
        self.v, self.t, self.n = v, t, nrm.astype(F); self.c = self.masks(); print(f"  {self.name}: {full} -> {len(t)} faces, {len(v)} corners", flush=True); return self

    def grad(self, P, h):
        g = np.stack([self.many(P + np.eye(3, dtype=F)[i] * h) - self.many(P - np.eye(3, dtype=F)[i] * h) for i in range(3)], 1); return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)

    def masks(self):
        v, n = self.v, self.n; occ = np.zeros(len(v), F); w = 0
        rng = np.random.default_rng(3); dirs = [np.zeros(3)] + [rng.normal(size=3) for _ in range(5)]; dirs = [d / max(np.linalg.norm(d), 1) for d in dirs]
        for o in dirs:   # look out along the way the surface faces, and a little to all sides
            q = n + (np.asarray(o, F) * .8); q /= np.linalg.norm(q, axis=1, keepdims=True)
            for h, k in [(.10, 1.0), (.25, .9), (.55, .8), (1.1, .6), (2.0, .4)]:
                h = h * self.air; d = self.many(v + q * F(h))
                if self.ground is not None: d = np.minimum(d, v[:, 1] + q[:, 1] * h - self.ground)
                occ += k * np.clip(d / h, 0, 1); w += k
        ao = np.clip(occ / w, 0, 1)
        h = max(self.step * 1.7, .08); lap = -6 * self.many(v)
        for i in range(3): e = np.eye(3, dtype=F)[i] * F(h); lap = lap + self.many(v + e) + self.many(v - e)
        edge = np.clip(.5 + lap / h * .20, 0, 1); r = self.f((v - n * .01).astype(F)); r = r if isinstance(r, tuple) else (r,); more = [np.broadcast_to(np.asarray(r[i], F) if len(r) > i else F(z), len(v)) for i, z in [(1, 0), (2, .5), (3, 0)]]
        drip = np.zeros(len(v), F); inner = v - n * .07   # just under the skin: how far up until there is nothing above?
        for k in range(8): up = inner.copy(); up[:, 1] += .09 * (k + 1); drip = np.maximum(drip, np.where(self.many(up) > 0, 1 - k / 8, 0))
        self.uv = np.stack([np.clip(more[1], 0, 1), np.clip(more[2], 0, 1)], 1).astype(F)
        return np.stack([ao, edge, np.clip(more[0], 0, 1), drip], 1).astype(F)

def glb(things, where):
    """All of them in one file, each under its own name."""
    blob = bytearray(); views = []; acc = []; meshes = []; nodes = []
    def put(a, kind, typ, target, **kw):
        while len(blob) % 4: blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": target}); blob.extend(a.tobytes())
        acc.append({"bufferView": len(views) - 1, "componentType": kind, "count": len(a) if typ != "SCALAR" else a.size, "type": typ, **kw}); return len(acc) - 1
    for th in things:
        v = th.v.astype("<f4"); p = put(v, 5126, "VEC3", 34962, min=v.min(0).tolist(), max=v.max(0).tolist()); n = put(th.n.astype("<f4"), 5126, "VEC3", 34962); c = put((th.c * 255 + .5).astype("u1"), 5121, "VEC4", 34962, normalized=True); u = put(th.uv.astype("<f4"), 5126, "VEC2", 34962)
        i = th.t.ravel(); i = put(i.astype("<u4") if len(v) > 65535 else i.astype("<u2"), 5125 if len(v) > 65535 else 5123, "SCALAR", 34963)
        meshes.append({"name": th.name, "primitives": [{"attributes": {"POSITION": p, "NORMAL": n, "COLOR_0": c, "TEXCOORD_0": u}, "indices": i}]}); nodes.append({"name": th.name, "mesh": len(meshes) - 1})
    while len(blob) % 4: blob.append(0)
    j = json.dumps({"asset": {"version": "2.0", "generator": "sculpt.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    with open(where, "wb") as f: f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(j) + 8 + len(blob)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))

def make(things, name, keep, only=()):
    """Sculpt these (or only those whose name begins like that; the rest is taken from the last time) and write models/<name>.glb. Something that grows on other things (Ivy) comes last and is given all of them."""
    import os, pickle, time
    os.makedirs(keep, exist_ok=True); out = []; t0 = time.time(); have = {}
    for t in things:
        p = f"{keep}/{t.name}.pkl"; mine = not only or any(t.name.startswith(o) for o in only)
        if hasattr(t, "grow"):
            if all(s[0] in have for s in t.starts): t.grow(have)
            else: continue
        elif mine: t.mesh(); pickle.dump((t.v, t.t, t.n, t.c, t.uv), open(p, "wb"))
        elif os.path.exists(p): t.v, t.t, t.n, t.c, t.uv = pickle.load(open(p, "rb"))
        else: continue
        out.append(t); have[t.name] = t
    where = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", name + ".glb"); glb(out, where); print(sum(len(t.t) for t in out), "faces,", round(time.time() - t0), "s,", os.path.getsize(where) // 1024, "KB")
