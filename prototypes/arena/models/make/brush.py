"""Brush and ink. Gives a sculpted body the look the player sees in the whole game: every flat plane of it is painted with real strokes,
big and wet first, small and dry on top, and its edges are drawn in ink, thick where shapes meet and broken where the light falls.
What comes out next to the mesh is one picture. Its alpha is the grain of the brush: ink.gdshader uses it to let the shadow end in bristles.

A body is built from parts. A part is closed, so the ink line round it can also run across what lies behind it:
    b = Body(); p = b.part("body"); p.loft(rings, stuff); ...; b.finish("beetle", RAMPS)
Metres: x to the right, y up, he looks along -z."""
import os, sys, numpy as np, numba as nb
from types import SimpleNamespace as NS
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.dirname(HERE)
A = lambda *v: np.array(v, float)
unit = lambda v: v / max(np.linalg.norm(v), 1e-9)

# --- shapes ------------------------------------------------------------------------------------------------------------------------

def _cut(p, n):
    """A plane in triangles. One with notches in it (a broken stone) is cut ear by ear."""
    m = len(p); fan = [[0, i, i + 1] for i in range(1, m - 1)]
    if m < 5: return fan
    cr = lambda a, b, c: float(np.dot(np.cross(p[b] - p[a], p[c] - p[b]), n))
    if all(cr(i, (i + 1) % m, (i + 2) % m) > -.15 * np.linalg.norm(p[(i + 1) % m] - p[i]) * np.linalg.norm(p[(i + 2) % m] - p[(i + 1) % m]) - 1e-9 for i in range(m)): return fan
    left = list(range(m)); out = []
    while len(left) > 3:
        best = None
        for j in range(len(left)):
            a, b, c = left[j - 1], left[j], left[(j + 1) % len(left)]; k = cr(a, b, c)
            if k <= 1e-9 or any(min(cr(a, b, q), cr(b, c, q), cr(c, a, q)) >= -1e-9 for q in left if q not in (a, b, c)): continue
            thin = k / max(np.linalg.norm(p[a] - p[c]) ** 2, 1e-9)
            if best is None or thin > best[0]: best = (thin, j, [a, b, c])
        if best is None: return fan
        out.append(best[2]); left.pop(best[1])
    return out + [left]

class Part:
    """name: which mesh of the file it goes to. line: how thick the ink line round it is, 0 to 1."""
    def __init__(self, mesh, line=1.0, dense=1.0): self.mesh, self.line, self.dense = mesh, line, dense; self.V = []; self.F = []; self.stuff = []; self.group = []; self.flow = []; self.lw = []; self.seams = set(); self.tone = []; self.round = []
    def add(self, pts, line=None): i = len(self.V); self.V += [np.asarray(p, float) for p in pts]; self.lw += list(np.broadcast_to(self.line if line is None else line, len(pts))); return list(range(i, i + len(pts)))
    def face(self, ids, stuff, flow, group=None, tone=0.0, round=None): self.F.append(list(ids)); self.stuff.append(stuff); self.flow.append(np.asarray(flow, float)); self.group.append(group); self.tone.append(tone); self.round.append(round)
    def seam(self, a, b, w=1.0): self.seams.add((min(a, b), max(a, b), w))
    def loft(self, rings, stuff, flow=None, caps=True, lines=None, soft=False, tones=None, round=False, loop=False):
        """Rings of the same number of points, one after another, become a closed body. soft: planes along the length belong together. round: one smooth skin without any edges.
        round can also be a function: planes with the same answer are one skin. loop: the last ring meets the first (a hoop). flow: which way the strokes run; "round" is round it instead of along it."""
        ids = [self.add(r, None if lines is None else lines[i]) for i, r in enumerate(rings)]; n = len(rings[0]); tag = len(self.F)
        for i in range(len(rings) - (0 if loop else 1)):
            j = (i + 1) % len(rings); f = np.mean(rings[j], 0) - np.mean(rings[i], 0) if flow is None or isinstance(flow, str) else flow
            for k in range(n):
                q = [ids[i][k], ids[i][(k + 1) % n], ids[j][(k + 1) % n], ids[j][k]]; s = stuff(i, k) if callable(stuff) else stuff; rd = round(i, k) if callable(round) else (0 if round else None)
                fl = np.cross(np.mean([self.V[a] for a in q], 0) - np.mean(rings[i], 0), f if np.linalg.norm(f) > 1e-6 else A(0, 1, 0)) if isinstance(flow, str) else f
                self.face(self._tidy(q), s, fl, (tag, k) if soft else None, 0 if tones is None else tones(i, k), None if rd is None else (tag, rd))
        if caps and not loop:
            for q, f in ((ids[0][::-1], rings[0]), (ids[-1], rings[-1])):
                if np.ptp(np.asarray(f), 0).max() > 1e-4: self.face(q, stuff(-1, 0) if callable(stuff) else stuff, A(0, 1, 0))
        return ids
    def _tidy(self, q):
        out = []
        for i in q:
            if not any(np.linalg.norm(self.V[i] - self.V[j]) < 1e-5 for j in out): out.append(i)
        return out
    def move(self, start, R=None, at=(0, 0, 0)):
        for i in range(start, len(self.V)): self.V[i] = (self.V[i] if R is None else R @ self.V[i]) + np.asarray(at, float)

def turned(profile, n, spin=0.0, at=(0, 0, 0), flat=1.0):
    """Rings for something turned on a wheel: points of (radius, height) from the bottom up. flat squeezes it from front to back."""
    return [[A(r * np.cos(a) + at[0], y + at[1], r * np.sin(a) * flat + at[2]) for a in 2 * np.pi * (np.arange(n) + spin) / n] for r, y in profile]

def egg(rows, n, power=1.0):
    """Rings for a round body along z. A row: z, half as wide as it is, its top, its belly, the height where it is widest."""
    out = []
    for z, w, top, low, mid in rows:
        a = 2 * np.pi * np.arange(n) / n; c, s = np.cos(a), np.sin(a); s = np.sign(s) * np.abs(s) ** power; out.append([A(w * s[k], mid + (top - mid if c[k] > 0 else mid - low) * c[k], z) for k in range(n)])
    return out

def ringer(seed, much=.010):
    """Slices through a hard body: the points of the right half from the ridge on top down to the middle below, as (x, y, dz). Mirrored, and never quite even."""
    r = np.random.default_rng(seed)
    def ring(z, half):
        q = [A(x, y, z + dz) for x, y, dz in half]; q += [A(-x, y, z + dz) for x, y, dz in half[::-1] if x > 1e-6]; return [p + r.uniform(-much, much, 3) * [0 if abs(p[0]) < 1e-6 else 1, 1, 1] for p in q]
    return ring

def turn(x=0, y=0, z=0):
    x, y, z = np.radians([x, y, z]); c, s = np.cos, np.sin
    return A([c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]) @ A([1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]) @ A([c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1])

def tube(pts, rads, n=6, up=(1, 0, 0), flat=1.0, spin=.5):
    """Rings round a bent line. flat squeezes them along `up`."""
    pts = [np.asarray(p, float) for p in pts]; out = []
    for i, p in enumerate(pts):
        d = unit(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]); u = np.asarray(up, float); u = unit(u - d * (u @ d)); w = np.cross(d, u); r = rads[i]
        out.append([p + (u * np.cos(2 * np.pi * (k + spin) / n) * flat + w * np.sin(2 * np.pi * (k + spin) / n)) * r for k in range(n)])
    return out

class Body:
    def __init__(self, seed=1, scale=1.0): self.parts = []; self.rng = np.random.default_rng(seed); self.scale = scale; self.marks = []; self.warts = []   # scale: how big its brush is
    def mark(self, mesh, pts, w=.012, stuff=None, far=.08, wild=.0):
        """A line drawn in ink on the body itself, through these places (or the nearest ones on its skin): a mouth, a crack, the plates of a shell."""
        self.marks.append((mesh, [np.asarray(p, float) for p in pts], w, stuff, far, wild))
    def wart(self, mesh, at, r, far=.10):
        """A bump, drawn the way ink does it: a dark bow on the side away from the light, a pale dab on top."""
        self.warts.append((mesh, np.asarray(at, float), r, far))
    def part(self, mesh, line=1.0, dense=1.0): p = Part(mesh, line, dense); self.parts.append(p); return p

    # --- laying it out flat --------------------------------------------------------------------------------------------------------
    def _collect(self):
        V = []; F = []; g = []; self.lw = []; self.partof = []; off = 0; gi = {}; rd = []; ri = {}; self.stuff = []; self.flow = []; self.tone = []; self.meshof = []; self.seams = {}; dens = []
        for pi, p in enumerate(self.parts):
            C = np.mean(p.V, 0)
            for k, f in enumerate(p.F):
                if len(f) < 3: continue
                n = _normal([p.V[i] for i in f])
                F.append([i + off for i in f]); key = (pi, p.group[k]) if p.group[k] is not None else (pi, "f", k); g.append(gi.setdefault(key, len(gi))); self.stuff.append(p.stuff[k]); self.flow.append(p.flow[k]); self.tone.append(p.tone[k]); rd.append(-1 if p.round[k] is None else ri.setdefault((pi, p.round[k]), len(ri))); self.meshof.append(p.mesh); self.partof.append(pi); dens.append(p.dense)
            for a, b, w in p.seams: self.seams[(a + off, b + off)] = w
            V += p.V; self.lw += p.lw; off += len(p.V)
        self.V = np.array(V); self.F = F; self.g = np.array(g); self.dens = np.array(dens); self.partof = np.array(self.partof)
        # make sure every part is turned the right way out
        for pi, p in enumerate(self.parts):
            fs = [k for k in range(len(F)) if self.partof[k] == pi]; vol = sum(np.dot(self.V[F[k][0]], np.cross(self.V[F[k][i]], self.V[F[k][i + 1]])) for k in fs for i in range(1, len(F[k]) - 1))
            if vol < 0:
                for k in fs: F[k] = F[k][::-1]
        self.N = np.array([_normal(self.V[f]) for f in F]); self.round = np.array(rd); s = {}
        for k, f in enumerate(F):
            for i in f if rd[k] >= 0 else (): s[(rd[k], i)] = s.get((rd[k], i), 0) + self.N[k]
        self.soft = {q: unit(v) for q, v in s.items()}   # which way a round skin looks at each corner
    def _sheets(self):
        """Planes of one round skin that also lie side by side on the paper: a stroke may run on from one to the next."""
        up = list(range(len(self.F))); by = {}
        def top(k):
            while up[k] != k: k = up[k]
            return k
        for k, f in enumerate(self.F):
            for i in range(len(f)) if self.round[k] >= 0 else ():
                j = (i + 1) % len(f); a, b = (i, j) if f[i] < f[j] else (j, i); key = (f[a], f[b]); uv = np.r_[self.UV[k][a], self.UV[k][b]]
                for k2, uv2 in by.get(key, []):
                    if self.round[k2] == self.round[k] and self.stuff[k2] == self.stuff[k] and np.abs(uv - uv2).max() < 1e-5: up[top(k)] = top(k2)
                by.setdefault(key, []).append((k, uv))
        n = int(self.g.max()) + 1; return np.array([n + top(k) if self.round[k] >= 0 else self.g[k] for k in range(len(self.F))], np.int32)

    def _unwrap(self, margin, bend):
        import bpy
        bpy.ops.wm.read_factory_settings(use_empty=True); V = []; F = []
        for k, f in enumerate(self.F): F.append(list(range(len(V), len(V) + len(f)))); V += [self.V[i] * self.dens[k] for i in f]
        # faces of one part share their corners again, so neighbours can stay together
        key = {}; ids = []; W = []; n = 0
        for k, f in enumerate(self.F):
            for i in f:
                q = (i, self.dens[k])
                if q not in key: key[q] = len(W); W.append(self.V[i] * self.dens[k])
                ids.append(key[q])
        F2 = []; n = 0
        for f in self.F: F2.append(ids[n:n + len(f)]); n += len(f)
        me = bpy.data.meshes.new("m"); me.from_pydata([tuple(v) for v in W], [], F2); me.update(); ob = bpy.data.objects.new("m", me); bpy.context.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob; ob.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=np.radians(bend), island_margin=margin, area_weight=.4, correct_aspect=False, scale_to_bounds=False); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=margin, rotate=True); bpy.ops.object.mode_set(mode="OBJECT")
        uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2); assert len(me.polygons) == len(self.F); self.UV = []; n = 0
        for f in self.F: self.UV.append(uv[n:n + len(f)].astype(float)); n += len(f)

    # --- painting ------------------------------------------------------------------------------------------------------------------
    def finish(self, name, ramps, size=1024, seed=5, line=1.0, bend=38):
        """ramps: stuff -> dict(ramp=[colours from deep shade to the brightest dab], ink=colour, width=, light=(up, front, by chance)). bend: how far a skin may curve before it is cut into pieces"""
        self._collect(); self._unwrap(.006, bend); R = size * 2; T = []; Tf = []
        for k, f in enumerate(self.F):
            for q in _cut([self.V[a] for a in f], self.N[k]): T.append(q); Tf.append(k)
        Tf = np.array(Tf); tuv = np.array([self.UV[k][t] for k, t in zip(Tf, T)]) * R; tpos = np.array([self.V[np.array(self.F[k])[t]] for k, t in zip(Tf, T)])
        fid = np.full((R, R), -1, np.int32); P = np.zeros((R, R, 3), np.float32); _raster(tuv, tpos, Tf.astype(np.int32), fid, P); have = fid >= 0; print("  used", round(have.mean() * 100), "% of the picture;", len(T), "triangles")
        gid = np.where(have, self.g[fid], -1).astype(np.int32); sheet = self._sheets(); sid = np.where(have, sheet[fid], -1).astype(np.int32); NM = None; bs = self.scale; rng = np.random.default_rng(seed); img = np.zeros((R, R, 3), np.float32); grain = np.full((R, R), .5, np.float32); lo, hi = self.V.min(0), self.V.max(0)
        if (self.round >= 0).any():
            NM = np.zeros((R, R, 3), np.float32); _raster(tuv, np.array([[self.soft.get((self.round[k], i), self.N[k]) for i in np.array(self.F[k])[t]] for k, t in zip(Tf, T)]), Tf.astype(np.int32), np.zeros((R, R), np.int32), NM); NM /= np.maximum(np.linalg.norm(NM, axis=2, keepdims=True), 1e-6)
            box = {pi: (min(q[1] for q in p.V), max(q[1] for q in p.V)) for pi, p in enumerate(self.parts)}
        faces_of = {}; 
        for k, g in enumerate(self.g): faces_of.setdefault(int(g), []).append(k)
        edges = self._edges(faces_of); ys, xs = np.nonzero(have); order = np.argsort(gid[ys, xs], kind="stable"); ys = ys[order]; xs = xs[order]; cut = np.searchsorted(gid[ys, xs], np.arange(len(faces_of) + 1)); jobs = []; val = np.zeros((R, R), np.float32)
        ink = np.zeros((R, R), np.float32); inkc = np.zeros((R, R, 3), np.float32); strokes = []
        for g, fs in faces_of.items():
            y, x = ys[cut[g]:cut[g + 1]], xs[cut[g]:cut[g + 1]]
            if len(y) < 4: continue
            st = ramps[self.stuff[fs[0]]]; ramp = np.array([_lin(c) for c in st["ramp"]], np.float32); p = P[y, x].astype(float); rnd = self.round[fs[0]] >= 0; n = NM[y, x].astype(float) if rnd else self.N[fid[y, x]]; Nm = unit(self.N[fs].mean(0)); up, front, chance = st.get("light", (.34, .06, .10)); c = p.mean(0)
            # how light the spot is meant to be: what looks up is light, and each plane a little different
            v = st.get("base", .42) + up * n[:, 1] - front * n[:, 2] + chance * rng.uniform(-1, 1) + self.tone[fs[0]]; tall = np.ptp(p[:, 1]); v = v + .16 * ((p[:, 1] - c[1]) / max(tall, .08)) * min(1, tall / .15)
            if rnd: b0, b1 = box[self.partof[fs[0]]]; v = st.get("base", .42) + up * n[:, 1] - front * n[:, 2] + self.tone[fs[0]] + .14 * np.clip((p[:, 1] - (b0 + b1) / 2) / max(b1 - b0, .08), -.5, .5) + chance * .9 * _fbm(p * 3.3 / bs + 17)   # one skin: no plane has a light of its own, but it is blotchy
            v = v + .07 * _fbm(p * 7 + (0 if rnd else g * 3.1)); val[y, x] = v
            # where a stroke runs in the picture: from the direction on the body to the direction on the paper
            uvw = []; 
            for k in fs: uvw += [(self.V[i], q * R) for i, q in zip(self.F[k], self.UV[k])]
            X = np.array([q[0] for q in uvw]); U = np.array([q[1] for q in uvw]); X0 = X.mean(0); U0 = U.mean(0); t1 = unit(self.flow[fs[0]] - Nm * (self.flow[fs[0]] @ Nm)) if np.linalg.norm(np.cross(self.flow[fs[0]], Nm)) > .05 else unit(np.cross(Nm, A(.3, .2, 1))); t2 = np.cross(Nm, t1)
            M = np.linalg.lstsq(np.stack([(X - X0) @ t1, (X - X0) @ t2], 1), U - U0, rcond=None)[0]; px = np.linalg.norm(M[0]); ang = np.arctan2(M[0][1], M[0][0]); a1 = (p - X0) @ t1; a2 = (p - X0) @ t2; long, wide = np.ptp(a1), np.ptp(a2)
            img[y, x] = _ramp(ramp, v); grain[y, x] = .5 + .5 * np.clip(.7 * _fbm(np.stack([a1 * 3.0, a2 * 46, a2 * 0 + g], 1)) + .5 * _fbm(np.stack([a1 * 7.0, a2 * 95, a2 * 0 + g + 40], 1)), -1, 1)
            area = len(y) / px ** 2
            for w, L, much, dv, op in [(.13, .40, 3.4, .09, .88), (.065, .26, 2.0, .13, .80), (.030, .16, .5, .20, .75)]:
                w *= bs; L *= bs; w, L = (w, L * .7) if rnd else (min(w, wide * .8 + .02), min(L, long * 1.1 + .03)); many = int(np.ceil(area / (w * L) * much)); 
                for i in rng.integers(0, len(y), many): strokes.append((w > .05 * bs, int(sheet[fs[0]]), x[i], y[i], ang + rng.normal(0, .30 if rnd else .16), L * px * rng.uniform(.7, 1.3), w * px * rng.uniform(.7, 1.25), _ramp(ramp, np.array([v[i] + rng.normal(0, dv * .55)]))[0], op * rng.uniform(.7, 1), rng.integers(1 << 30), rng.uniform(.1, .75)))
            # the light catches the upper edges: pale strokes just inside them, and a few wet dabs
            E = edges.get(g, []); d_best = np.full(len(y), 9.0)
            for (a, b, w, kind, lit, s0, part) in E:
                ab = b - a; l = np.linalg.norm(ab); t = np.clip(((p - a) @ ab) / (l * l), 0, 1); d = np.linalg.norm(p - a - ab * t[:, None], axis=1); s = t * l; e = unit(ab)
                if lit > .25 and l > .07 and st.get("shine", 1) > 0:
                    a2d = np.array([e @ t1, e @ t2]) @ M; an = np.arctan2(a2d[1], a2d[0]); near = np.nonzero((d > w * 1.6) & (d < w * 1.6 + .035))[0]
                    if len(near):
                        for i in rng.choice(near, int(l / .10 * lit * 1.1 * st.get("shine", 1) + rng.random())): strokes.append((False, int(sheet[fs[0]]), x[i], y[i], an + rng.normal(0, .05), px * bs * rng.uniform(.10, .26), px * bs * rng.uniform(.014, .032), ramp[-2] if rng.random() < .75 else ramp[-1], .5 + .4 * lit, rng.integers(1 << 30), .55))
                # ink: a line that swells and thins, runs dry, and sometimes stops
                n1 = _fbm(np.stack([s * 5.5 + s0, s * 0, s * 0], 1)); n2 = _fbm(np.stack([s * 13 + s0 * 2, s * 0 + 3, s * 0], 1)); end = np.minimum(s, l - s); swell = np.clip(.62 + .75 * n1 + .25 * n2, .0 if kind == "crease" else .45, 1.5); swell = swell * (np.clip(.45 + end / .06, 0, 1) if kind == "crease" else 1)
                W = w * swell * line; dry = _fbm(np.stack([s * 9 + s0, d * 260, d * 0 + 7], 1)); k = np.clip((W - d) * px / 1.5 + .5, 0, 1) * np.where((dry > .55) & (d > W * .35), .25, 1); k = np.where(W * px < .7, 0, k) * np.clip((part[1] * l - s) / .02, 0, 1) * np.clip((s - part[0] * l) / .02, 0, 1)
                old = ink[y, x]; ink[y, x] = np.maximum(old, k); inkc[y, x] = _lin(st["ink"])
            if rnd and st.get("shine", 1) > 0:   # nothing to catch the light but its highest places: a few wet dabs there
                high = np.nonzero(v > np.quantile(v, .7))[0] if n[:, 1].mean() > .55 else []
                if len(high):
                    for i in rng.choice(high, rng.poisson(area * 26 * st.get("shine", 1))): strokes.append((False, int(sheet[fs[0]]), x[i], y[i], ang + rng.normal(0, .4), px * bs * rng.uniform(.05, .13), px * bs * rng.uniform(.018, .036), ramp[-2], .55, rng.integers(1 << 30), .5))
            if st.get("scratch", 1) > 0 and area > .012 * bs * bs:   # a few loose marks of a nearly dry brush
                for i in rng.integers(0, len(y), int(area * 22 / bs ** 2 * st.get("scratch", 1)) + (rng.random() < .25)):
                    if v[i] < .62: strokes.append((False, int(sheet[fs[0]]), x[i], y[i], ang + rng.normal(0, .25), px * bs * rng.uniform(.05, .13), px * bs * rng.uniform(.005, .013), _lin(st["ink"]) * 1.4, .75, rng.integers(1 << 30), .8))
        big = [s for s in strokes if s[0]]; small = [s for s in strokes if not s[0]]; rng.shuffle(big)
        for s in big + small: _stroke(img, grain, sid, int(s[1]), float(s[2]), float(s[3]), float(s[4]), float(max(s[5], 3)), float(max(s[6], 1.6)), np.asarray(s[7], np.float32), float(s[8]), int(s[9]), float(s[10]))
        self._drawn(img, ink, inkc, P, fid, ramps, val, rng)
        img = img * (1 - ink[..., None]) + inkc * ink[..., None]; grain = np.clip(grain, 0, 1)
        self._save(name, img, grain, have, size); self._mesh(name); print("  %d strokes" % len(strokes)); return self

    def _edges(self, faces_of):
        """The edges of every plane, how thick each is inked, and how much light it catches."""
        by = {}
        for k, f in enumerate(self.F):
            for i in range(len(f)): a, b = f[i], f[(i + 1) % len(f)]; by.setdefault((min(a, b), max(a, b)), []).append(k)
        out = {}
        for (a, b), ks in by.items():
            gs = {int(self.g[k]) for k in ks}; w0 = self.seams.get((a, b))
            if len(gs) < 2 and w0 is None: continue
            one = len({int(self.round[k]) for k in ks}) == 1 and self.round[ks[0]] >= 0
            if one and w0 is None and self.stuff[ks[0]] == self.stuff[ks[-1]]: continue
            pa, pb = self.V[a], self.V[b]; l = np.linalg.norm(pb - pa)
            if l < 1e-4: continue
            n0, n1 = self.N[ks[0]], self.N[ks[-1]]; ang = np.degrees(np.arccos(np.clip(n0 @ n1, -1, 1))); m = (pa + pb) / 2; mid1 = self.V[self.F[ks[-1]]].mean(0); hollow = (mid1 - m) @ n0 > .004; s0 = self.rng.uniform(0, 90); up = unit(n0 + n1)[1]
            if w0 is not None: w = .013 * w0; kind = "seam"
            elif one: w = .007; kind = "crease"
            elif self.stuff[ks[0]] != self.stuff[ks[-1]] or hollow: w = .014; kind = "seam"
            elif ang < 9: continue
            else: w = np.interp(ang, [9, 30, 80], [.005, .009, .013]) * self.rng.uniform(.75, 1.3); kind = "crease"
            lit = np.clip(up * 1.1 - .05, 0, 1) if not hollow else 0.0; r = self.rng.random(); part = (-9, 9) if kind == "seam" or r < .30 else (-9, self.rng.uniform(.3, .6)) if r < .55 else (self.rng.uniform(.4, .7), 9) if r < .75 else (0, 0)   # some edges are only a change of colour
            for g in gs: out.setdefault(g, []).append((pa, pb, w, kind, lit, s0, part))
        return out

    def _drawn(self, img, ink, inkc, P, fid, ramps, val, rng):
        """The marks and warts: straight onto the paint."""
        names = list(dict.fromkeys(self.meshof)); of = np.array([names.index(m) for m in self.meshof], np.int32); where = {}
        for m in {q[0] for q in self.marks} | {q[0] for q in self.warts}: ys, xs = np.nonzero((fid >= 0) & (of[fid] == names.index(m))); where[m] = (ys, xs, P[ys, xs].astype(np.float32))
        for m, at, r, far in self.warts:
            ys, xs, p = where[m]; d = np.linalg.norm(p - at.astype(np.float32), axis=1); i = int(np.argmin(d))
            if d[i] > far: print("  a wart lies off the skin:", at, round(float(d[i]), 3)); continue
            c = p[i]; q = p - c; d = np.linalg.norm(q, axis=1); near = d < r * 1.5; y, x, q, d = ys[near], xs[near], q[near], d[near] / r; k = self.N[fid[ys[i], xs[i]]]; ramp = np.array([_lin(c) for c in ramps[self.stuff[fid[ys[i], xs[i]]]]["ramp"]], np.float32)
            low = unit(A(.35, -1, .25) - k * (A(.35, -1, .25) @ k)); s = q @ low / np.maximum(d * r, 1e-5); v = val[ys[i], xs[i]]
            fill = np.clip((1 - d) * 6, 0, 1) * .8; img[y, x] = img[y, x] * (1 - fill[:, None]) + _ramp(ramp, np.clip(v + .16 - .22 * s * np.minimum(d, 1), 0, .99)) * fill[:, None]
            dab = np.clip((.36 - np.linalg.norm(q + low * r * .42, axis=1) / r) * 8, 0, 1) * .85; img[y, x] = img[y, x] * (1 - dab[:, None]) + ramp[-1] * dab[:, None]
            bow = np.clip((.20 * np.clip(s + .25, 0, 1) - np.abs(d - 1)) * 14 + .5, 0, 1) * (s > -.2); ink[y, x] = np.maximum(ink[y, x], bow); inkc[y, x] = _lin(ramps[self.stuff[fid[ys[i], xs[i]]]]["ink"])
        for m, pts, w, stuff, far, wild in self.marks:
            ys, xs, p = where[m]; l = np.r_[0, np.cumsum([np.linalg.norm(b - a) for a, b in zip(pts, pts[1:])])]; n = max(int(l[-1] / .03), 2); t = np.linspace(0, l[-1], n + 1); line = []
            for s in t:
                j = min(np.searchsorted(l, s, "right") - 1, len(pts) - 2); q = pts[j] + (pts[j + 1] - pts[j]) * ((s - l[j]) / max(l[j + 1] - l[j], 1e-9)) + (rng.uniform(-wild, wild, 3) if 0 < s < l[-1] else 0); d = np.linalg.norm(p - q.astype(np.float32), axis=1); i = int(np.argmin(d))
                if d[i] < far: line.append(p[i])
            if len(line) < 2: print("  a mark lies off the skin:", m, pts[0]); continue
            d, s = _near(p, np.array(line, np.float32), w * 2.2); k = d < w * 2.2; y, x, d, s = ys[k], xs[k], d[k], s[k]; s0 = rng.uniform(0, 90); full = s.max(); e = np.minimum(s, full - s)
            W = w * np.clip(.80 + .8 * _fbm(np.stack([s * 7 + s0, s * 0, s * 0], 1)), .35, 1.6) * np.clip(.25 + e / max(full * .22, .02), 0, 1); a = np.clip((W - d) / max(w * .22, .0015) + .5, 0, 1); a = np.where(a > ink[y, x], a, ink[y, x]); c = _lin(ramps[stuff]["ramp"][-2] if stuff else ramps[self.stuff[fid[y[0], x[0]]]]["ink"]); new = a > ink[y, x]
            ink[y, x] = a; inkc[y[new], x[new]] = c

    def _save(self, name, img, grain, have, size):
        import cv2
        from scipy.ndimage import distance_transform_edt
        far, idx = distance_transform_edt(~have, return_indices=True); img = img[idx[0], idx[1]]; grain = cv2.GaussianBlur(grain[idx[0], idx[1]], (0, 0), 1.6); img[far > 24] = img[have].mean(0); grain[far > 24] = .5   # paint runs on past the edge, so no seam ever shows
        a = np.dstack([img, grain]).astype(np.float32); a = cv2.resize(a, (size, size), interpolation=cv2.INTER_AREA); s = np.clip(a[..., :3], 0, 1); a[..., 3] = np.round(a[..., 3] * 15) / 15; s = np.where(s < .0031308, s * 12.92, 1.055 * s ** (1 / 2.4) - .055)
        o = np.dstack([s[..., ::-1], a[..., 3]]); cv2.imwrite(os.path.join(OUT, name + ".png"), (np.clip(o, 0, 1) * 255 + .5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])

    def _mesh(self, name):
        """Corners are doubled so every plane stays flat. Beside its own direction each corner carries the way out of the whole body (as a colour), which is the way its ink line grows, and how thick that is."""
        from sculpt import glb
        S = np.zeros_like(self.V)
        for k, f in enumerate(self.F):
            q = self.V[f]
            for i in range(len(f)): u = unit(q[i - 1] - q[i]); w = unit(q[(i + 1) % len(f)] - q[i]); S[f[i]] += self.N[k] * np.arccos(np.clip(u @ w, -1, 1))
        S /= np.maximum(np.linalg.norm(S, axis=1, keepdims=True), 1e-9)
        lw = np.array(self.lw); soft = {}; skin = [int(self.g[k]) if self.round[k] < 0 else -1 - int(self.round[k]) for k in range(len(self.F))]
        for k, f in enumerate(self.F):
            for i in f: soft.setdefault((skin[k], i), []).append(self.N[k])
        out = []
        for m in dict.fromkeys(self.meshof):
            v = []; n = []; c = []; uv = []; t = []
            for k, f in enumerate(self.F):
                if self.meshof[k] != m: continue
                b = len(v)
                for j, i in enumerate(f): v.append(self.V[i]); n.append(unit(np.sum(soft[(skin[k], i)], 0))); c.append([*(S[i] * .5 + .5), lw[i]]); q = self.UV[k][j]; uv.append([q[0], q[1]])
                for q in _cut([self.V[a] for a in f], self.N[k]): t.append([b + a for a in q])
            out.append(NS(name=m, v=np.array(v, np.float32), n=np.array(n, np.float32), c=np.clip(np.array(c, np.float32), 0, 1), uv=np.array(uv, np.float32), t=np.array(t, np.int64)))
        glb(out, os.path.join(OUT, name + ".glb")); print("  " + ", ".join("%s %d" % (o.name, len(o.t)) for o in out))

# --- small helpers -----------------------------------------------------------------------------------------------------------------

def _normal(q):
    q = np.asarray(q); n = np.zeros(3)
    for i in range(len(q)): n += np.cross(q[i], q[(i + 1) % len(q)])
    return unit(n)
def _lin(c):
    if isinstance(c, str): c = [int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    c = np.asarray(c, float); return np.where(c < .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def _ramp(r, v):
    """Paint, not a gradient: between two colours the change is quick, inside each it is slow."""
    x = np.clip(v, 0, .999) * (len(r) - 1); i = np.minimum(x.astype(int), len(r) - 2); f = x - i; f = np.clip((f - .5) * 1.9 + .5, 0, 1)[:, None]; return r[i] * (1 - f) + r[i + 1] * f
def _fbm(p):
    from sculpt import _noise
    return _noise(np.ascontiguousarray(p, np.float32), np.ones(3, np.float32), 3)

@nb.njit(cache=True)
def _raster(T, P, F, fid, out):
    H = fid.shape[0]
    for k in range(T.shape[0]):
        a = T[k, 0]; b = T[k, 1]; c = T[k, 2]; x0 = max(int(min(a[0], b[0], c[0])) - 1, 0); x1 = min(int(max(a[0], b[0], c[0])) + 2, H); y0 = max(int(min(a[1], b[1], c[1])) - 1, 0); y1 = min(int(max(a[1], b[1], c[1])) + 2, H); D = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(D) < 1e-9: continue
        for y in range(y0, y1):
            for x in range(x0, x1):
                px = x + .5; py = y + .5; u = ((px - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (py - a[1])) / D; v = ((b[0] - a[0]) * (py - a[1]) - (px - a[0]) * (b[1] - a[1])) / D
                if u >= -1e-4 and v >= -1e-4 and u + v <= 1.0001:
                    fid[y, x] = F[k]
                    for i in range(3): out[y, x, i] = P[k, 0, i] * (1 - u - v) + P[k, 1, i] * u + P[k, 2, i] * v

@nb.njit(cache=True, fastmath=True)
def _near(p, line, far):
    """How far each spot is from a bent line, and how far along it."""
    d = np.full(len(p), 9.0, np.float32); s = np.zeros(len(p), np.float32); lo = np.empty(3, np.float32); hi = np.empty(3, np.float32)
    for i in range(3): lo[i] = line[:, i].min() - far; hi[i] = line[:, i].max() + far
    for k in range(len(p)):
        x = p[k, 0]; y = p[k, 1]; z = p[k, 2]
        if x < lo[0] or x > hi[0] or y < lo[1] or y > hi[1] or z < lo[2] or z > hi[2]: continue
        l = 0.0
        for j in range(len(line) - 1):
            ax = line[j + 1, 0] - line[j, 0]; ay = line[j + 1, 1] - line[j, 1]; az = line[j + 1, 2] - line[j, 2]; L = ax * ax + ay * ay + az * az + 1e-12; t = min(max(((x - line[j, 0]) * ax + (y - line[j, 1]) * ay + (z - line[j, 2]) * az) / L, 0.0), 1.0)
            e = ((x - line[j, 0] - ax * t) ** 2 + (y - line[j, 1] - ay * t) ** 2 + (z - line[j, 2] - az * t) ** 2) ** .5
            if e < d[k]: d[k] = e; s[k] = l + t * L ** .5
            l += L ** .5
    return d, s

@nb.njit(cache=True)
def _r(i, s): n = (i * 374761393 + s * 668265263) & 0xFFFFFFFF; n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF; return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0
@nb.njit(cache=True)
def _n1(x, s): i = int(np.floor(x)); f = x - i; f = f * f * (3 - 2 * f); return _r(i, s) * (1 - f) + _r(i + 1, s) * f

@nb.njit(cache=True, fastmath=True)
def _stroke(img, grain, gid, g, cx, cy, ang, L, W, col, op, s, dry):
    """One stroke of a flat, bristly brush. It only colours the plane it belongs to. dry: how soon the bristles let go."""
    H = img.shape[0]; ca = np.cos(ang); sa = np.sin(ang); R = int((L + W) * .6) + 2; bend = (_r(1, s) - .5) * .5
    for y in range(max(int(cy) - R, 0), min(int(cy) + R + 1, H)):
        for x in range(max(int(cx) - R, 0), min(int(cx) + R + 1, H)):
            if gid[y, x] != g: continue
            dx = x - cx; dy = y - cy; u = (dx * ca + dy * sa) / L; v = (-dx * sa + dy * ca) / W + bend * u * u * L / W * .25
            if abs(u) > .56 or abs(v) > .56: continue
            b = .6 * _n1(v * 11 + 50, s) + .4 * _n1(v * 27 + 90, s + 1); e = .5 - .20 * b - .04 * _n1(v * 40, s + 2); a = min(max((e - abs(u)) * L * .5, 0.0), 1.0) * min(max((.5 - .10 * _n1(u * 5 + 9, s + 3) - abs(v)) * W * .8, 0.0), 1.0)
            if a <= 0: continue
            gone = dry * (u + .5) - b * .9; a *= min(max(1.0 - gone * 5.0, 0.0), 1.0) * op; t = .92 + .16 * b
            for i in range(3): img[y, x, i] = img[y, x, i] * (1 - a) + col[i] * t * a
            grain[y, x] = grain[y, x] * (1 - .35 * a) + b * .35 * a
