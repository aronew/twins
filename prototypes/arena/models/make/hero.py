"""The hero: from the raw Higgsfield model to the one in the game.
    python models/make/hero.py [triangles]
Reads art/hero/street_ninja_raw.glb, writes models/hero.glb, models/hero.png and models/hero_joints.json.
Turns him the game's way round, makes head and hands bigger so he reads from far up, closes his hands,
gives him bones (all of them loose: hero.gd places each one itself), and repaints him flat in the game's colours."""
import bpy, bmesh, sys, os, json, math, numpy as np
from mathutils import Vector, Matrix
from PIL import Image
from scipy import ndimage
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.dirname(HERE); RAW = os.path.join(OUT, '..', '..', '..', 'art', 'hero', 'street_ninja_raw.glb')
TRIS = int(sys.argv[1]) if len(sys.argv) > 1 else 9500
SIZE, HEAD, HAND, FOOT = 2.0, 1.30, 1.28, 1.10

bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=RAW)
ob = [o for o in bpy.data.objects if o.type == 'MESH'][0]; me = ob.data
img = [i for i in bpy.data.images if i.size[0]][0]; W, H = img.size; px = np.empty(W * H * 4, np.float32); img.pixels.foreach_get(px); px = px.reshape(H, W, 4)[:, :, :3]   # row 0 is at the bottom, like v

# --- one body: weld the seams, throw away the stiff scarf end (the game has a cloth one)
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6); uv = bm.loops.layers.uv.active
seen = {}; isles = []
for v in bm.verts:
    if v in seen: continue
    st = [v]; seen[v] = len(isles); c = []
    while st:
        x = st.pop(); c.append(x)
        for e in x.link_edges:
            y = e.other_vert(x)
            if y not in seen: seen[y] = len(isles); st.append(y)
    isles.append(c)
def box(c): p = np.array([v.co for v in c]); return p.min(0), p.max(0)
cloth = [c for c in isles if len(c) < 600 and box(c)[0][2] < 0 and box(c)[1][2] > .15]; assert len(cloth) == 1; bmesh.ops.delete(bm, geom=cloth[0], context='VERTS')
bm.verts.ensure_lookup_table(); bm.verts.index_update(); sizes = sorted(range(len(isles)), key=lambda i: -len(isles[i])); part = np.array([seen[v] for v in bm.verts]); upper = part == sizes[0]; lower = part == sizes[1]   # head, jacket and arms; trousers, tail and shoes

# --- what is painted where, to tell the head from the collar round it
def paint(v):
    q = [l[uv].uv for l in v.link_loops]; c = [px[min(H - 1, max(0, int(u.y * H))), min(W - 1, max(0, int(u.x * W)))] for u in q]; return np.median(np.array(c), 0) if c else np.zeros(3)
P = np.array([v.co for v in bm.verts]); C = np.array([paint(v) for v in bm.verts]); n = len(P)
P = np.stack([-P[:, 0], P[:, 2] + .4758, P[:, 1] + .105], 1) * SIZE          # the game's way round: right is +x, up is +y, he looks along -z
white = (C.min(1) > .55); warm = (C[:, 0] > .6) & (C[:, 2] < .45) & (C[:, 1] > .4); dark = C.max(1) < .35
sat_teal = (C[:, 1] > C[:, 0] + .15) & (C[:, 2] > C[:, 0] + .15); red = (C[:, 0] > .55) & (C[:, 1] < .32)

# --- folds: how hollow the full model is round each point, small folds and big ones. Painted in later, so cloth looks like cloth
bm.normal_update(); N0 = np.array([v.normal for v in bm.verts]); E0 = np.array([(e.verts[0].index, e.verts[1].index) for e in bm.edges]); deg = np.bincount(E0.ravel(), minlength=n).astype(float)[:, None]
def spread(x, k):
    for _ in range(k): y = np.zeros_like(x); np.add.at(y, E0[:, 0], x[E0[:, 1]]); np.add.at(y, E0[:, 1], x[E0[:, 0]]); x = .5 * x + .5 * y / np.maximum(deg, 1)
    return x
Q0 = np.array([v.co for v in bm.verts]) * SIZE; hollow = lambda k: ((spread(Q0.copy(), k) - Q0) * N0).sum(1)
fold = spread((hollow(5) / .0026 + hollow(22) / .011)[:, None], 1)[:, 0]; print('folds', np.percentile(fold, [2, 10, 50, 90, 98]).round(2))
FT = []   # every triangle: where it lies in the paint, and how hollow it is there
for f in bm.faces:
    l = f.loops
    for k in range(1, len(l) - 1): FT.append([(q[uv].uv.x, q[uv].uv.y, q.vert.index) for q in (l[0], l[k], l[k + 1])])
FT = np.array(FT); FI = FT[:, :, 2].astype(int); rest = P.copy()   # rest: before head and hands grow

J = {'hip': [0, .80, 0], 'chest': [0, .90, 0], 'head': [0, 1.33, .0],
     'arm': [.160, 1.215, .035], 'elbow': [.335, 1.045, .045], 'hand': [.480, .885, .030], 'leg': [.110, .775, .0], 'knee': [.168, .475, -.01], 'ankle': [.206, .150, .015]}
J = {k: np.array(v, float) for k, v in J.items()}
smooth = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

# --- the head: white, orange or dark paint above the collar
top = np.zeros(n, bool); own = set(np.nonzero((P[:, 1] > 1.52))[0]); st = list(own)
ok = (P[:, 1] > 1.33) & ~sat_teal & ~red
while st:
    v = bm.verts[st.pop()]
    for e in v.link_edges:
        i = e.other_vert(v).index
        if i not in own and ok[i]: own.add(i); st.append(i)
top[list(own)] = True
for c in isles:   # the eyes and lids are pieces of their own
    if len(c) < 120 and c is not cloth[0]: top[[v.index for v in c if v.is_valid]] = True
print('head', top.sum(), 'lowest', P[top][:, 1].min())
near = top.astype(float)
P0 = P.copy(); piv = J['head'] + [0, .0, -.0]; P[top] = piv + (P[top] - piv) * HEAD

# --- the hands: bigger, and closed round a grip
for s in (1, -1):
    m = lambda v: np.array(v) * [s, 1, 1]
    a, w, k = m(J['elbow']), m([.448, .925, .035]), m(J['hand'])
    d = m([.60, -.80, 0]); d /= np.linalg.norm(d); inn = m([-.80, -.60, 0]); inn /= np.linalg.norm(inn); side = np.array([0, 0, 1.])
    own = (P[:, 0] * s > .36) & (P[:, 1] > .70); q = P - w; u = q @ d; v = q @ inn; z = q @ side; far = own & (u > -.02)
    g = 1 + (HAND - 1) * smooth(u, -.02, .05); u2 = np.where(u > 0, u * g, u); v2 = v * g; z2 = z * g
    knuckle, r = .085, .030                                                 # fingers roll up from here
    a_ = np.clip(u2 - knuckle, 0, None); th = np.minimum(a_ / r, 3.5); rho = r - np.clip(v2, -.05, r * .7); z2 = z2 * (1 - .22 * smooth(a_, 0, .05))
    un = np.where(a_ > 0, knuckle + rho * np.sin(th), u2); vn = np.where(a_ > 0, r - rho * np.cos(th), v2)
    P[far] = (w + np.outer(un, d) + np.outer(vn, inn) + np.outer(z2, side))[far]; print('hand', s, far.sum(), 'length', u[far].max())

# --- the feet
for s in (1, -1):
    c = J['ankle'] * [s, 0, 1]; own = (P[:, 0] * s > .08) & (P[:, 1] < .22) & (np.abs(P[:, 2]) < .4); g = 1 + (FOOT - 1) * (1 - smooth(P[:, 1], .12, .20)); P[own] = (c + (P - c) * g[:, None] * [1, 1, 1])[own]
P[:, 1] -= P[:, 1].min()

# --- the tail: its middle line, cut in four
tail = np.zeros(n, bool); own = set(np.nonzero((P[:, 2] > .30) & (P[:, 1] < 1.1))[0]); st = list(own); ok = (white | warm) & (P[:, 2] > .12) & (P[:, 1] > .55) & (P[:, 1] < 1.0) & (np.abs(P[:, 0]) < .30)
while st:
    v = bm.verts[st.pop()]
    for e in v.link_edges:
        i = e.other_vert(v).index
        if i not in own and ok[i]: own.add(i); st.append(i)
tail[list(own)] = True; T = P[tail]; zs = np.linspace(T[:, 2].min() + .01, T[:, 2].max() - .02, 14); line = np.array([T[np.abs(T[:, 2] - z) < .035].mean(0) for z in zs]); print('tail', tail.sum(), line.round(3).tolist())
L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]; tj = [np.array([np.interp(L[-1] * f, L, line[:, k]) for k in range(3)]) for f in (0, .27, .52, .76, 1)]

ears = {}
for s in (1, -1):
    e = top & (P[:, 0] * s > .02) & (P[:, 1] > 1.80); q = P[e]; tip = q[q[:, 1].argmax()]; base = P[top & (P[:, 0] * s > .04) & (np.abs(P[:, 1] - 1.72) < .03) & (np.abs(P[:, 0] * s - .13) < .07)].mean(0); ears[s] = (base, tip); print('ear', s, base.round(3), tip.round(3))

# --- weights. Every limb has a line; near a joint two bones share, and the shares run smoothly over.
names = ['hip', 'chest', 'head', 'ear_r', 'ear_l', 'tail0', 'tail1', 'tail2', 'tail3', 'arm_r', 'low_r', 'hand_r', 'arm_l', 'low_l', 'hand_l', 'leg_r', 'shin_r', 'foot_r', 'leg_l', 'shin_l', 'foot_l', 'puff_r', 'puff_l', 'cuff_r', 'cuff_l']; I = {k: i for i, k in enumerate(names)}
wt = np.zeros((n, len(names)))
def along(p, a, b): d = b - a; l = np.linalg.norm(d); return (p - a) @ (d / l)
wt[:, I['hip']] = 1 - smooth(P[:, 1], .86, .98); wt[:, I['chest']] = smooth(P[:, 1], .86, .98)
def give(own, k):   # take a share k of everything there and hand it to other bones: k is {name: share}
    tot = sum(k.values()); wt[own] *= (1 - tot)[own][:, None]
    for q, v in k.items(): wt[own, I[q]] += v[own]
for s, t in ((1, 'r'), (-1, 'l')):
    m = np.array([s, 1, 1]); a, e, w = J['arm'] * m, J['elbow'] * m, np.array([.448, .925, .035]) * m
    q = along(P, a, e); own = (P[:, 0] * s > .10) & (P[:, 1] > .70) & ~top & upper
    arm = own & ((P[:, 0] * s > .20) | (P[:, 1] > 1.0)); take = smooth(q, -.045, .075); take = np.where(arm, take, 0)
    b = smooth(along(P, e, w), -.045, .045); h = smooth(along(P, e, w), .165, .215)
    give(arm, {'arm_' + t: take * (1 - b), 'low_' + t: take * b * (1 - h), 'hand_' + t: take * h})
    # legs: the crotch shares with the hips, and with the other leg
    a, e, w = J['leg'] * m, J['knee'] * m, J['ankle'] * m; own = lower & ~tail & (P[:, 1] < .90) & (np.abs(P[:, 0]) < .42)
    sd = smooth(P[:, 0] * s, -.035, .035); down = 1 - smooth(P[:, 1], .60, .86); b = 1 - smooth(P[:, 1], .41, .55); h = 1 - smooth(P[:, 1], .13, .19)
    k = down * sd / np.maximum(1e-6, 1 - (down * smooth(-P[:, 0] * s, -.035, .035) if s < 0 else 0)); k = np.clip(k, 0, 1)
    give(own, {'leg_' + t: k * (1 - b), 'shin_' + t: k * b * (1 - h), 'foot_' + t: k * h})
# loose cloth: the wide part of each trouser leg and of each sleeve hangs from a bone of its own that lags behind
for s, t in ((1, 'r'), (-1, 'l')):
    m = np.array([s, 1, 1]); ln = lambda a, b: np.linalg.norm((P - a) - np.outer(np.clip((P - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1), b - a), axis=1)
    own = (P[:, 0] * s > .02) & ~tail & lower; far = smooth(ln(J['leg'] * m, J['knee'] * m), .045, .125) * smooth(P[:, 1], .30, .40) * (1 - smooth(P[:, 1], .52, .72)) * own * (P[:, 0] * s < .36)
    k = .85 * far; wt[:, :] *= (1 - k)[:, None]; wt[:, I['puff_' + t]] += k
    q = along(P, J['elbow'] * m, np.array(J['hand']) * m); k = .8 * smooth(q, -.03, .05) * (1 - smooth(q, .10, .16)) * smooth(ln(J['elbow'] * m, np.array(J['hand']) * m), .035, .075) * (P[:, 0] * s > .24) * (P[:, 1] > .7) * upper * ~top
    wt[:, :] *= (1 - k)[:, None]; wt[:, I['cuff_' + t]] += k
wt[top] = 0; wt[top, I['head']] = 1
for s, t in ((1, 'r'), (-1, 'l')):
    b, tip = ears[s]; e = top & (P[:, 0] * s > .02); k = smooth(along(P, b, tip), .02, .13) * e * smooth(P[:, 1], 1.66, 1.76); wt[:, I['head']] -= np.where(e, k, 0); wt[:, I['ear_' + t]] += np.where(e, k, 0)
wt[tail] = 0
if tail.any():
    seg = np.array([[along(P[tail], tj[i], tj[i + 1])] for i in range(4)])[:, 0].T; best = np.zeros((tail.sum(), 4)); best[:, 0] = 1
    for i in range(1, 4): k = smooth(seg[:, i], -.05, .05); best *= (1 - k)[:, None]; best[:, i] += k
    root = smooth(seg[:, 0], -.03, .03); wt[tail, I['hip']] = 1 - root
    for i in range(4): wt[np.nonzero(tail)[0], I['tail%d' % i]] = best[:, i] * root
pad = [c for c in isles if 200 < len([v for v in c if v.is_valid]) < 600 and c is not cloth[0]]; assert len(pad) == 1
pi = [v.index for v in pad[0]]; wt[pi] = 0; wt[pi, I['chest']] = .45; wt[pi, I['arm_r']] = .55; print('pad at', P[pi].mean(0).round(2))
wt = np.clip(wt, 0, None); order = np.argsort(-wt, 1); 
for i in range(n): wt[i, order[i, 4:]] = 0
wt /= wt.sum(1, keepdims=True)

# --- back into Blender: the game's x, y, z is Blender's x, -z, y
for v, p in zip(bm.verts, P): v.co = (p[0], -p[2], p[1])
for f in bm.faces: f.smooth = True
bm.to_mesh(me); bm.free(); ob.matrix_world = Matrix(); me.update()
if me.has_custom_normals: bpy.context.view_layer.objects.active = ob; bpy.ops.mesh.customdata_custom_splitnormals_clear()
for a in list(me.attributes):
    if a.name.startswith('sharp'): me.attributes.remove(a)
for i, k in enumerate(names):
    g = ob.vertex_groups.new(name=k)
    for j in np.nonzero(wt[:, i] > .004)[0]: g.add([int(j)], float(wt[j, i]), 'REPLACE')
keep = ob.vertex_groups.new(name='keep'); [keep.add([int(j)], 1.0, 'REPLACE') for j in np.nonzero(~(top & (P[:, 1] < 1.72) & (P[:, 2] < .0)))[0]]
d = ob.modifiers.new('d', 'DECIMATE'); have = sum(len(p.vertices) - 2 for p in me.polygons); d.ratio = min(1, TRIS / have); d.vertex_group = 'keep'; d.use_collapse_triangulate = True
bpy.context.view_layer.objects.active = ob; ob.select_set(True); bpy.ops.object.modifier_apply(modifier='d'); ob.vertex_groups.remove(ob.vertex_groups['keep']); print('triangles', have, '->', sum(len(p.vertices) - 2 for p in ob.data.polygons))

arm = bpy.data.armatures.new('bones'); ao = bpy.data.objects.new('bones', arm); bpy.context.scene.collection.objects.link(ao); bpy.context.view_layer.objects.active = ao; bpy.ops.object.mode_set(mode='EDIT')
for k in names: b = arm.edit_bones.new(k); b.head = (0, 0, 0); b.tail = (0, 0, .1)   # where a bone sits is hero.gd's business
bpy.ops.object.mode_set(mode='OBJECT'); mod = ob.modifiers.new('a', 'ARMATURE'); mod.object = ao; ob.parent = ao; ob.name = 'hero'

# --- the paint: every spot becomes one of the game's colours. Glow sits in the alpha
PAL = [  # what Higgsfield painted, what the game wants, how much it glows
    ((.955, .955, .965), (.80, .78, .84), 0), ((.075, .075, .180), (.155, .185, .360), 0), ((.150, .435, .460), (.045, .40, .46), 0), ((.250, .900, .890), (.25, .90, 1.0), 1),
    ((.860, .620, .290), (.98, .56, .16), 0), ((.860, .145, .200), (.95, .16, .20), 0), ((.790, .790, .810), (.62, .65, .76), 0), ((.02, .02, .03), (.05, .05, .10), 0)]
src = np.array([p[0] for p in PAL]); lab = lambda c: np.stack([c.mean(-1) * 1.0, (c[..., 0] - c[..., 1]) * 1.5, (c[..., 2] - (c[..., 0] + c[..., 1]) / 2) * 1.3], -1)
dist = ((lab(px)[:, :, None, :] - lab(src)[None, None]) ** 2).sum(-1); idx = dist.argmin(2)
soft = np.stack([ndimage.uniform_filter((idx == i).astype(np.float32), 11) for i in range(len(PAL))], 2); soft[:, :, 6] *= .72; soft[:, :, 7] *= .9; soft[:, :, 3] *= 1.15; idx = soft.argmax(2)   # what most of its neighbours are: no crumbs, no grey seams
rgb = np.array([p[1] for p in PAL], np.float32)[idx]; glow = np.array([p[2] for p in PAL], np.float32)[idx]
import numba
@numba.njit
def stamp(t, val, w, h):   # val: some numbers for every corner of every triangle, spread over the paint
    o = np.zeros((h, w, val.shape[2]), np.float32); c = np.zeros((h, w), np.float32)
    for i in range(len(t)):
        a, b, d = t[i, 0], t[i, 1], t[i, 2]; ax, ay, bx, by, dx, dy = a[0] * w, a[1] * h, b[0] * w, b[1] * h, d[0] * w, d[1] * h; den = (by - dy) * (ax - dx) + (dx - bx) * (ay - dy)
        if abs(den) < 1e-9: continue
        for y in range(max(0, int(min(ay, by, dy)) - 1), min(h, int(max(ay, by, dy)) + 2)):
            for x in range(max(0, int(min(ax, bx, dx)) - 1), min(w, int(max(ax, bx, dx)) + 2)):
                u = ((by - dy) * (x + .5 - dx) + (dx - bx) * (y + .5 - dy)) / den; v = ((dy - ay) * (x + .5 - dx) + (ax - dx) * (y + .5 - dy)) / den; q = 1 - u - v
                if u > -.02 and v > -.02 and q > -.02: o[y, x] = u * val[i, 0] + v * val[i, 1] + q * val[i, 2]; c[y, x] = 1
    return o, c
what = np.concatenate([fold[FI][:, :, None], rest[FI], (lower & ~tail)[FI][:, :, None], (upper & ~top)[FI][:, :, None]], 2).astype(np.float32)
sheet, hit = stamp(FT, what, W, H); far = ndimage.distance_transform_edt(hit < .5, return_distances=False, return_indices=True); sheet = sheet[far[0], far[1]]; deep = ndimage.gaussian_filter(sheet[:, :, 0], 2.0); X, Y, Z = sheet[:, :, 1], sheet[:, :, 2], sheet[:, :, 3]
# folds drawn by hand, the way anime draws loose cloth: dark wedges that start where the cloth is gathered and run out to a point, each with a light edge
def pleats(own, turn, up, start, folds):   # turn: angle round the limb; up: distance along it. folds: (angle, half width, length, lean)
    d = np.zeros((H, W), np.float32); l = np.zeros((H, W), np.float32)
    for a, w, n_, lean in folds:
        t = (up - start) / n_; mid = a + lean * t; g = (turn - mid + np.pi) % (2 * np.pi) - np.pi; wide = w * np.clip(1 - np.clip(t, 0, 1), 0, 1) ** .8 * (t > -.25) * (t < 1)
        d = np.maximum(d, np.clip((wide - np.abs(g)) / .05 + .5, 0, 1) * (wide > .02)); l = np.maximum(l, np.clip((wide * .55 - np.abs(g - wide * 1.45)) / .05 + .5, 0, 1) * (wide > .05))
    return d * own, l * own * (1 - d)
dark_ = np.zeros((H, W), np.float32); lite_ = np.zeros((H, W), np.float32); trouser = (sheet[:, :, 4] > .5) & (Y > .33) & (Y < .90); sleeve = (sheet[:, :, 5] > .5) & (np.abs(X) > .24)
for s in (1, -1):
    k = np.clip((Y - .345) / .43, 0, 1); ax = (.172 - .062 * k) * s; tn = np.arctan2((X - ax) * s, -(Z - .0)); own = trouser & (X * s > 0)      # 0 is his front, a quarter turn is outward
    for up, st, f in ((Y, .355, [(-.75, .20, .13, .25), (-.10, .24, .20, .22), (.55, .19, .12, -.15), (1.15, .25, .21, .20), (1.85, .20, .13, -.20), (2.60, .24, .19, .15), (-2.70, .18, .12, 0), (-1.50, .20, .12, .1)]), (-Y, -.865, [(-.35, .15, .24, .35), (.30, .17, .30, .22), (1.05, .16, .20, .30), (1.75, .18, .30, .15), (2.45, .16, .24, -.25), (-2.80, .15, .22, .2)])):
        d, l = pleats(own, tn, up, st, f); dark_ = np.maximum(dark_, d); lite_ = np.maximum(lite_, l)
    a = J['elbow'] * [s, 1, 1]; b = J['hand'] * [s, 1, 1]; ln = np.linalg.norm(b - a); e1 = (b - a) / ln; e2 = np.array([0, 0, -1.]); e3 = np.cross(e1, e2); dx, dy, dz = X - a[0], Y - a[1], Z - a[2]; q = dx * e1[0] + dy * e1[1] + dz * e1[2]; tn = np.arctan2(dx * e3[0] + dy * e3[1] + dz * e3[2], dx * e2[0] + dy * e2[1] + dz * e2[2]); own = sleeve & (X * s > 0) & (q < .155) & (q > -.06)
    d, l = pleats(own, tn, -q, -.145, [(-2.4, .30, .10, .3), (-1.2, .34, .14, -.2), (.0, .30, .10, .3), (1.1, .34, .13, .2), (2.2, .30, .10, -.3)]); dark_ = np.maximum(dark_, d); lite_ = np.maximum(lite_, l)
edge = lambda x, a: np.clip((x - a) / .10 + .5, 0, 1)[:, :, None]                       # a crisp edge, as drawn with ink
cloth_ = np.isin(idx, (1, 2, 5)); fur_ = idx == 0
SH = np.array([(.66, .64, .78), (.075, .080, .200), (.020, .275, .360), (0, 0, 0), (.86, .40, .12), (.70, .07, .20), (.45, .48, .62), (.03, .03, .07)], np.float32)[idx]; HI = np.array([(.80, .78, .84), (.240, .290, .500), (.075, .490, .545), (0, 0, 0), (1.0, .66, .27), (1.0, .27, .27), (.74, .77, .87), (.05, .05, .10)], np.float32)[idx]
soft_ = (idx != 3)[:, :, None]; k = edge(deep, .62) * soft_ * np.where(cloth_, 1, .8)[:, :, None]; k = np.maximum(k, (dark_ * (idx == 1))[:, :, None]); rgb = rgb * (1 - k) + SH * k; k = (lite_ * (idx == 1))[:, :, None] * (1 - k); rgb = rgb * (1 - k) + HI * k
def eye(cx, cy, r):   # the eyes keep every line that was drawn
    global rgb, glow
    y, x = np.mgrid[0:H, 0:W]; m = np.clip((r - np.hypot((x - cx) * .8, y - (H - cy))) / 12, 0, 1)[:, :, None]; e = px.copy(); w = np.clip((e.min(2) - .80) / .12, 0, 1)[:, :, None]; e = e * (1 - w) + np.array(PAL[0][1]) * w; rgb = rgb * (1 - m) + e * m
    iris = ndimage.binary_dilation((px[:, :, 0] - px[:, :, 2] > .25) & (m[:, :, 0] > .9), iterations=9) & (px.max(2) > .3); glow = np.maximum(glow, iris * .5)
eye(860, 200, 74); eye(1845, 358, 74)
out = np.dstack([rgb, 0 * glow + glow]); k = 2; out = out.reshape(H // k, k, W // k, k, 4).mean((1, 3)); Image.fromarray((np.clip(out[::-1], 0, 1) * 255 + .5).astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'hero.png'), optimize=True)

ob.data.materials.clear(); bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'hero.glb'), export_format='GLB', export_yup=True, export_materials='NONE', export_animations=False, export_skins=True, export_all_influences=False, export_def_bones=False, use_selection=True)
low = min(P[:, 1]); J2 = {k: v.round(4).tolist() for k, v in J.items()}; J2['wrist'] = [.448, .925, .035]; J2['tail'] = [t.round(4).tolist() for t in tj]; J2['ear'] = [ears[1][0].round(4).tolist(), ears[-1][0].round(4).tolist()]; J2['bones'] = names; J2['puff'] = [.150, .50, -.01]; J2['cuff'] = [.385, .990, .040]
json.dump(J2, open(os.path.join(OUT, 'hero_joints.json'), 'w'), indent=1); print('box', P.min(0).round(3), P.max(0).round(3), os.path.getsize(os.path.join(OUT, 'hero.glb')) // 1024, 'KB', os.path.getsize(os.path.join(OUT, 'hero.png')) // 1024, 'KB')
