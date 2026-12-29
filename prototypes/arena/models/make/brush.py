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

class Part:
    """name: which mesh of the file it goes to. line: how thick the ink line round it is, 0 to 1."""
    def __init__(self, mesh, line=1.0, dense=1.0): self.mesh, self.line, self.dense = mesh, line, dense; self.V = []; self.F = []; self.stuff = []; self.group = []; self.flow = []; self.lw = []; self.seams = set(); self.tone = []
    def add(self, pts, line=None): i = len(self.V); self.V += [np.asarray(p, float) for p in pts]; self.lw += list(np.broadcast_to(self.line if line is None else line, len(pts))); return list(range(i, i + len(pts)))
    def face(self, ids, stuff, flow, group=None, tone=0.0): self.F.append(list(ids)); self.stuff.append(stuff); self.flow.append(np.asarray(flow, float)); self.group.append(group); self.tone.append(tone)
    def seam(self, a, b, w=1.0): self.seams.add((min(a, b), max(a, b), w))
    def loft(self, rings, stuff, flow=None, caps=True, lines=None, soft=False, tones=None):
        """Rings of the same number of points, one after another, become a closed body. soft: planes along the length belong together."""
        ids = [self.add(r, None if lines is None else lines[i]) for i, r in enumerate(rings)]; n = len(rings[0]); tag = object()
        for i in range(len(rings) - 1):
            f = np.mean(rings[i + 1], 0) - np.mean(rings[i], 0) if flow is None else flow
            for k in range(n):
                q = [ids[i][k], ids[i][(k + 1) % n], ids[i + 1][(k + 1) % n], ids[i + 1][k]]; s = stuff(i, k) if callable(stuff) else stuff; self.face(self._tidy(q), s, f, (id(tag), k) if soft else None, 0 if tones is None else tones(i, k))
        if caps:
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
    def __init__(self, seed=1): self.parts = []; self.rng = np.random.default_rng(seed)
    def part(self, mesh, line=1.0, dense=1.0): p = Part(mesh, line, dense); self.parts.append(p); return p

    # --- laying it out flat --------------------------------------------------------------------------------------------------------
    def _collect(self):
        V = []; F = []; g = []; self.lw = []; self.partof = []; off = 0; gi = {}; self.stuff = []; self.flow = []; self.tone = []; self.meshof = []; self.seams = {}; dens = []
        for pi, p in enumerate(self.parts):
            C = np.mean(p.V, 0)
            for k, f in enumerate(p.F):
                if len(f) < 3: continue
                n = _normal([p.V[i] for i in f])
                F.append([i + off for i in f]); key = (pi, p.group[k]) if p.group[k] is not None else (pi, "f", k); g.append(gi.setdefault(key, len(gi))); self.stuff.append(p.stuff[k]); self.flow.append(p.flow[k]); self.tone.append(p.tone[k]); self.meshof.append(p.mesh); self.partof.append(pi); dens.append(p.dense)
            for a, b, w in p.seams: self.seams[(a + off, b + off)] = w
            V += p.V; self.lw += p.lw; off += len(p.V)
        self.V = np.array(V); self.F = F; self.g = np.array(g); self.dens = np.array(dens); self.partof = np.array(self.partof)
        # make sure every part is turned the right way out
        for pi, p in enumerate(self.parts):
            fs = [k for k in range(len(F)) if self.partof[k] == pi]; vol = sum(np.dot(self.V[F[k][0]], np.cross(self.V[F[k][i]], self.V[F[k][i + 1]])) for k in fs for i in range(1, len(F[k]) - 1))
            if vol < 0:
                for k in fs: F[k] = F[k][::-1]
        self.N = np.array([_normal(self.V[f]) for f in F])

    def _unwrap(self, margin):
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
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=np.radians(38), island_margin=margin, area_weight=.4, correct_aspect=False, scale_to_bounds=False); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=margin, rotate=True); bpy.ops.object.mode_set(mode="OBJECT")
        uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2); assert len(me.polygons) == len(self.F); self.UV = []; n = 0
        for f in self.F: self.UV.append(uv[n:n + len(f)].astype(float)); n += len(f)

    # --- painting ------------------------------------------------------------------------------------------------------------------
    def finish(self, name, ramps, size=1024, seed=5, line=1.0):
        """ramps: stuff -> dict(ramp=[colours from deep shade to the brightest dab], ink=colour, width=, light=(up, front, by chance))"""
        self._collect(); self._unwrap(.006); R = size * 2; T = []; Tf = []
        for k, f in enumerate(self.F):
            for i in range(1, len(f) - 1): T.append([0, i, i + 1]); Tf.append(k)
        Tf = np.array(Tf); tuv = np.array([self.UV[k][t] for k, t in zip(Tf, T)]) * R; tpos = np.array([self.V[np.array(self.F[k])[t]] for k, t in zip(Tf, T)])
        fid = np.full((R, R), -1, np.int32); P = np.zeros((R, R, 3), np.float32); _raster(tuv, tpos, Tf.astype(np.int32), fid, P); have = fid >= 0; print("  used", round(have.mean() * 100), "% of the picture;", len(T), "triangles")
        gid = np.where(have, self.g[fid], -1).astype(np.int32); rng = np.random.default_rng(seed); img = np.zeros((R, R, 3), np.float32); grain = np.full((R, R), .5, np.float32); lo, hi = self.V.min(0), self.V.max(0)
        faces_of = {}; 
        for k, g in enumerate(self.g): faces_of.setdefault(int(g), []).append(k)
        edges = self._edges(faces_of); ys, xs = np.nonzero(have); order = np.argsort(gid[ys, xs], kind="stable"); ys = ys[order]; xs = xs[order]; cut = np.searchsorted(gid[ys, xs], np.arange(len(faces_of) + 1)); jobs = []; val = np.zeros((R, R), np.float32)
        ink = np.zeros((R, R), np.float32); inkc = np.zeros((R, R, 3), np.float32); strokes = []
        for g, fs in faces_of.items():
            y, x = ys[cut[g]:cut[g + 1]], xs[cut[g]:cut[g + 1]]
            if len(y) < 4: continue
            st = ramps[self.stuff[fs[0]]]; ramp = np.array([_lin(c) for c in st["ramp"]], np.float32); p = P[y, x].astype(float); n = self.N[fid[y, x]]; Nm = unit(self.N[fs].mean(0)); up, front, chance = st.get("light", (.34, .06, .10)); c = p.mean(0)
            # how light the spot is meant to be: what looks up is light, and each plane a little different
            v = st.get("base", .42) + up * n[:, 1] - front * n[:, 2] + chance * rng.uniform(-1, 1) + self.tone[fs[0]]; tall = np.ptp(p[:, 1]); v = v + .16 * ((p[:, 1] - c[1]) / max(tall, .08)) * min(1, tall / .15)
            v = v + .07 * _fbm(p * 7 + g * 3.1); val[y, x] = v
            # where a stroke runs in the picture: from the direction on the body to the direction on the paper
            uvw = []; 
            for k in fs: uvw += [(self.V[i], q * R) for i, q in zip(self.F[k], self.UV[k])]
            X = np.array([q[0] for q in uvw]); U = np.array([q[1] for q in uvw]); X0 = X.mean(0); U0 = U.mean(0); t1 = unit(self.flow[fs[0]] - Nm * (self.flow[fs[0]] @ Nm)) if np.linalg.norm(np.cross(self.flow[fs[0]], Nm)) > .05 else unit(np.cross(Nm, A(.3, .2, 1))); t2 = np.cross(Nm, t1)
            M = np.linalg.lstsq(np.stack([(X - X0) @ t1, (X - X0) @ t2], 1), U - U0, rcond=None)[0]; px = np.linalg.norm(M[0]); ang = np.arctan2(M[0][1], M[0][0]); a1 = (p - X0) @ t1; a2 = (p - X0) @ t2; long, wide = np.ptp(a1), np.ptp(a2)
            img[y, x] = _ramp(ramp, v); grain[y, x] = .5 + .5 * np.clip(.7 * _fbm(np.stack([a1 * 3.0, a2 * 46, a2 * 0 + g], 1)) + .5 * _fbm(np.stack([a1 * 7.0, a2 * 95, a2 * 0 + g + 40], 1)), -1, 1)
            area = len(y) / px ** 2
            for w, L, much, dv, op in [(.13, .40, 3.4, .09, .88), (.065, .26, 2.0, .13, .80), (.030, .16, .5, .20, .75)]:
                w = min(w, wide * .8 + .02); L = min(L, long * 1.1 + .03); many = int(np.ceil(area / (w * L) * much)); 
                for i in rng.integers(0, len(y), many): strokes.append((w > .05, g, x[i], y[i], ang + rng.normal(0, .16), L * px * rng.uniform(.7, 1.3), w * px * rng.uniform(.7, 1.25), _ramp(ramp, np.array([v[i] + rng.normal(0, dv * .55)]))[0], op * rng.uniform(.7, 1), rng.integers(1 << 30), rng.uniform(.1, .75)))
            # the light catches the upper edges: pale strokes just inside them, and a few wet dabs
            E = edges.get(g, []); d_best = np.full(len(y), 9.0)
            for (a, b, w, kind, lit, s0, part) in E:
                ab = b - a; l = np.linalg.norm(ab); t = np.clip(((p - a) @ ab) / (l * l), 0, 1); d = np.linalg.norm(p - a - ab * t[:, None], axis=1); s = t * l; e = unit(ab)
                if lit > .25 and l > .07 and st.get("shine", 1) > 0:
                    a2d = np.array([e @ t1, e @ t2]) @ M; an = np.arctan2(a2d[1], a2d[0]); near = np.nonzero((d > w * 1.6) & (d < w * 1.6 + .035))[0]
                    if len(near):
                        for i in rng.choice(near, int(l / .10 * lit * 1.1 * st.get("shine", 1) + rng.random())): strokes.append((False, g, x[i], y[i], an + rng.normal(0, .05), px * rng.uniform(.10, .26), px * rng.uniform(.014, .032), ramp[-2] if rng.random() < .75 else ramp[-1], .5 + .4 * lit, rng.integers(1 << 30), .55))
                # ink: a line that swells and thins, runs dry, and sometimes stops
                n1 = _fbm(np.stack([s * 5.5 + s0, s * 0, s * 0], 1)); n2 = _fbm(np.stack([s * 13 + s0 * 2, s * 0 + 3, s * 0], 1)); end = np.minimum(s, l - s); swell = np.clip(.62 + .75 * n1 + .25 * n2, .0 if kind == "crease" else .45, 1.5); swell = swell * (np.clip(.45 + end / .06, 0, 1) if kind == "crease" else 1)
                W = w * swell * line; dry = _fbm(np.stack([s * 9 + s0, d * 260, d * 0 + 7], 1)); k = np.clip((W - d) * px / 1.5 + .5, 0, 1) * np.where((dry > .55) & (d > W * .35), .25, 1); k = np.where(W * px < .7, 0, k) * np.clip((part[1] * l - s) / .02, 0, 1) * np.clip((s - part[0] * l) / .02, 0, 1)
                old = ink[y, x]; ink[y, x] = np.maximum(old, k); inkc[y, x] = _lin(st["ink"])
            if st.get("scratch", 1) > 0 and area > .012:   # a few loose marks of a nearly dry brush
                for i in rng.integers(0, len(y), int(area * 22 * st.get("scratch", 1)) + (rng.random() < .25)):
                    if v[i] < .62: strokes.append((False, g, x[i], y[i], ang + rng.normal(0, .25), px * rng.uniform(.05, .13), px * rng.uniform(.005, .013), _lin(st["ink"]) * 1.4, .75, rng.integers(1 << 30), .8))
        big = [s for s in strokes if s[0]]; small = [s for s in strokes if not s[0]]; rng.shuffle(big)
        for s in big + small: _stroke(img, grain, gid, int(s[1]), float(s[2]), float(s[3]), float(s[4]), float(max(s[5], 3)), float(max(s[6], 1.6)), np.asarray(s[7], np.float32), float(s[8]), int(s[9]), float(s[10]))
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
            pa, pb = self.V[a], self.V[b]; l = np.linalg.norm(pb - pa)
            if l < 1e-4: continue
            n0, n1 = self.N[ks[0]], self.N[ks[-1]]; ang = np.degrees(np.arccos(np.clip(n0 @ n1, -1, 1))); m = (pa + pb) / 2; mid1 = self.V[self.F[ks[-1]]].mean(0); hollow = (mid1 - m) @ n0 > .004; s0 = self.rng.uniform(0, 90); up = unit(n0 + n1)[1]
            if w0 is not None: w = .013 * w0; kind = "seam"
            elif self.stuff[ks[0]] != self.stuff[ks[-1]] or hollow: w = .014; kind = "seam"
            elif ang < 9: continue
            else: w = np.interp(ang, [9, 30, 80], [.005, .009, .013]) * self.rng.uniform(.75, 1.3); kind = "crease"
            lit = np.clip(up * 1.1 - .05, 0, 1) if not hollow else 0.0; r = self.rng.random(); part = (-9, 9) if kind == "seam" or r < .30 else (-9, self.rng.uniform(.3, .6)) if r < .55 else (self.rng.uniform(.4, .7), 9) if r < .75 else (0, 0)   # some edges are only a change of colour
            for g in gs: out.setdefault(g, []).append((pa, pb, w, kind, lit, s0, part))
        return out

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
        lw = np.array(self.lw); soft = {}
        for k, f in enumerate(self.F):
            for i in f: soft.setdefault((int(self.g[k]), i), []).append(self.N[k])
        out = []
        for m in dict.fromkeys(self.meshof):
            v = []; n = []; c = []; uv = []; t = []
            for k, f in enumerate(self.F):
                if self.meshof[k] != m: continue
                b = len(v)
                for j, i in enumerate(f): v.append(self.V[i]); n.append(unit(np.sum(soft[(int(self.g[k]), i)], 0))); c.append([*(S[i] * .5 + .5), lw[i]]); q = self.UV[k][j]; uv.append([q[0], q[1]])
                for j in range(1, len(f) - 1): t.append([b, b + j, b + j + 1])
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
