"""Builds the Coral Canopy look-test kit and exports kit/coral_kit.glb.
Run:  python build_kit.py   (needs `pip install bpy`)  or  blender -b -P build_kit.py
Conventions: Z up, metres, characters face +X. Colour lives in the vertex colour layer "Col";
the material NAME picks the Godot shader (toon / leaf / crystal / cloud / water / glow_*)."""
import bpy, bmesh, math, random, os
from mathutils import Vector, Matrix, Euler, noise

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "kit", "coral_kit.glb")
bpy.ops.wm.read_factory_settings(use_empty=True)
MATS = ["toon", "leaf", "crystal", "cloud", "water", "glow_pink", "glow_cyan", "glow_gold"]
for m in MATS:
    bpy.data.materials.new(m)
M = {m: i for i, m in enumerate(MATS)}

def lin(h):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return Vector([x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4 for x in c])
def mix(a, b, t): return a.lerp(b, max(0, min(1, t)))
PLUM = lin('#4a2350')
def c4(v): return (max(0, v.x), max(0, v.y), max(0, v.z), 1)

class Mesh:
    """bmesh + colour layer + optional 'soft normal' layer (used for foliage)."""
    def __init__(s, name=None):
        s.name = name; s.bm = bmesh.new()
        s.col = s.bm.loops.layers.float_color.new('Col')
        s.nrm = s.bm.verts.layers.float_vector.new('N')
    def paint(s, fn, mat='toon', smooth=False, faces=None):
        for f in (faces or s.bm.faces):
            f.material_index = M[mat]; f.smooth = smooth
            for l in f.loops: l[s.col] = c4(fn(l.vert.co, f))
        return s
    def xf(s, loc=(0,0,0), rot=(0,0,0), scale=(1,1,1)):
        s.bm.transform(Matrix.LocRotScale(Vector(loc), Euler(rot), Vector(scale if hasattr(scale,'__len__') else (scale,)*3)))
        return s
    def add(s, o):
        me = bpy.data.meshes.new('t'); o.bm.to_mesh(me); s.bm.from_mesh(me); bpy.data.meshes.remove(me); o.bm.free()
        return s
    def finish(s):
        me = bpy.data.meshes.new(s.name or 'tmp'); s.bm.normal_update()
        s.bm.verts.ensure_lookup_table()
        bmesh.ops.triangulate(s.bm, faces=[f for f in s.bm.faces if len(f.verts) > 4])
        ns = []
        for f in s.bm.faces:
            for l in f.loops:
                if f.material_index == M['leaf']: ns.append(tuple(l.vert[s.nrm].normalized() if l.vert[s.nrm].length > 0 else f.normal))
                else: ns.append(tuple(l.vert.normal if f.smooth else f.normal))
        s.bm.to_mesh(me); s.bm.free()
        for m in MATS: me.materials.append(bpy.data.materials[m])
        me.normals_split_custom_set(ns)
        me.color_attributes.active_color = me.color_attributes['Col']; me.color_attributes.render_color_index = me.color_attributes.find('Col')
        ob = bpy.data.objects.new(s.name or 'tmp', me); bpy.context.collection.objects.link(ob)
        return ob

# ---------- primitives ----------
def stone(center, size, rot=(0,0,0), base='#ecca9f', seed=0, bevel=.05, jit=.035, mat='toon'):
    """Chunky block: jittered cube, single-segment bevel painted LIGHTER = hand-painted edge wear."""
    r = random.Random(seed); m = Mesh(); b = lin(base)
    bmesh.ops.create_cube(m.bm, size=1); m.xf(scale=size)
    j = min(size)*jit*2.2
    for v in m.bm.verts: v.co += Vector([r.uniform(-j, j) for _ in range(3)])
    res = bmesh.ops.bevel(m.bm, geom=m.bm.edges[:], offset=min(bevel, min(size)*.22), segments=1, affect='EDGES', profile=.5)
    edge = set(res['faces']); hue = r.uniform(-.06, .06)
    tone = {f: r.uniform(.9, 1.06) for f in m.bm.faces}
    def fn(p, f):
        k = p.z/size[2] + .5
        c = b*tone[f] + Vector((hue*.5, 0, -hue*.6))*.35
        if f in edge: c = mix(c, lin('#fff3dc'), .55)
        return mix(c, lin('#a5688f'), .34*max(0,1-k)**1.5)
    m.paint(fn, mat)
    return m.xf(center, rot)

def ball(center, scale, col, col2=None, seg=20, rot=(0,0,0), mat='toon'):
    m = Mesh(); bmesh.ops.create_uvsphere(m.bm, u_segments=seg, v_segments=max(6, seg//2), radius=1)
    a, b = lin(col), lin(col2 or col)
    m.paint(lambda p, f: mix(b, a, p.z*.5+.5), mat, True)
    return m.xf(center, rot, scale)

def tube(pts, radii, col, col2=None, seg=10, mat='toon', smooth=True, cap=True):
    """Loft a circle along a point list; colour blends col -> col2 along it."""
    m = Mesh(); a, b = lin(col), lin(col2 or col); rings = []; pts = [Vector(p) for p in pts]
    up = Vector((0, 0, 1))
    for i, p in enumerate(pts):
        d = (pts[min(i+1, len(pts)-1)] - pts[max(i-1, 0)]).normalized()
        x = d.cross(up if abs(d.dot(up)) < .95 else Vector((0, 1, 0))).normalized(); y = d.cross(x)
        rings.append([m.bm.verts.new(p + (x*math.cos(t) + y*math.sin(t))*radii[i]) for t in [2*math.pi*k/seg for k in range(seg)]])
    owner = {v: i for i, r in enumerate(rings) for v in r}
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(seg): m.bm.faces.new((r0[k], r0[(k+1) % seg], r1[(k+1) % seg], r1[k]))
    if cap: m.bm.faces.new(rings[0][::-1]); m.bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(m.bm, faces=m.bm.faces[:])
    for f in m.bm.faces:
        f.material_index = M[mat]; f.smooth = smooth and len(f.verts) == 4
        for l in f.loops: l[m.col] = c4(mix(a, b, owner[l.vert]/(len(pts)-1)))
    return m

def crystal(h, r, seed, cols=('#0c93b8', '#35d3e6', '#b8fbff'), mat='crystal'):
    R = random.Random(seed); m = Mesh(); n = 6; bot = []; mid = []
    for k in range(n):
        t = 2*math.pi*k/n + R.uniform(-.18, .18); q = r*R.uniform(.82, 1.12)
        bot.append(m.bm.verts.new((math.cos(t)*q*.72, math.sin(t)*q*.72, 0)))
        mid.append(m.bm.verts.new((math.cos(t)*q, math.sin(t)*q, h*R.uniform(.6, .72))))
    tip = m.bm.verts.new((r*R.uniform(-.3, .3), r*R.uniform(-.3, .3), h))
    for k in range(n):
        j = (k+1) % n
        m.bm.faces.new((bot[k], bot[j], mid[j], mid[k])); m.bm.faces.new((mid[k], mid[j], tip))
    m.bm.faces.new(bot[::-1])
    e = bmesh.ops.bevel(m.bm, geom=[x for x in m.bm.edges if x.verts[0].co.z+x.verts[1].co.z > .01], offset=r*.07, segments=1, affect='EDGES', profile=.5)
    ed = set(e['faces']); tone = {f: R.random() for f in m.bm.faces}; a, b, c = map(lin, cols)
    m.paint(lambda p, f: c*1.0 if f in ed else mix(mix(a, b, p.z/h*1.0 + (tone[f]-.45)*.7), c, max(0, p.z/h-.55)*tone[f]*1.3), mat)
    return m

def crystals(name, spec, cols=None):
    m = Mesh(name)
    for i, (x, y, h, r, tx, ty) in enumerate(spec):
        m.add(crystal(h, r, i*7+3, *([cols] if cols else [])).xf((x, y, -.1), (tx, ty, i)))
    return m.finish()

def leaf(size, col, tip, bend=.25):
    m = Mesh(); L = size; w = size*.36
    p = [(0,0,0), (L*.4,-w,0), (L*.4,w,0), (L*.4,0,L*.10), (L*.78,-w*.62,-L*bend*.4), (L*.78,w*.62,-L*bend*.4), (L*.78,0,-L*bend*.2), (L*1.1,0,-L*bend)]
    v = [m.bm.verts.new(q) for q in p]
    for f in ((0,1,3),(0,3,2),(1,4,6,3),(3,6,5,2),(4,7,6),(6,7,5)): m.bm.faces.new([v[i] for i in f])
    a, b = lin(col), lin(tip)
    return m.paint(lambda q, f: mix(a, b, q.x/L), 'leaf', True)

def bush(m, center, rad, n, size, cols, seed, squash=.8, full=False):
    """Leaves on a dome with normals copied from the dome: this is what stops foliage looking noisy."""
    R = random.Random(seed); c = Vector(center); lo, mid, hi = cols
    core = Mesh(); bmesh.ops.create_icosphere(core.bm, subdivisions=2, radius=rad*.8)
    core.paint(lambda p, f: lin(lo)*.6, 'leaf', True)
    for v in core.bm.verts: v[core.nrm] = v.co.normalized()
    m.add(core.xf(center, scale=(1, 1, squash)))
    for i in range(n):
        z = 1 - (i+.5)/n*(1.7 if full else 1.05); t = i*2.39996 + R.uniform(-.3, .3); q = math.sqrt(max(0, 1-z*z))
        d = Vector((math.cos(t)*q, math.sin(t)*q, z)); pos = Vector((d.x, d.y, d.z*squash))*rad*R.uniform(.82, 1.05)
        k = z*.5+.5+R.uniform(-.22, .22); a = lo if k < .45 else mid if k < .8 else hi; b = mid if k < .55 else hi
        l = leaf(size*R.uniform(.75, 1.25), a, b)
        out = (d*.75 + Vector((R.uniform(-.6,.6), R.uniform(-.6,.6), R.uniform(-.2,.5)))).normalized()
        l.bm.transform(Matrix.Translation(c+pos) @ out.to_track_quat('X', 'Z').to_matrix().to_4x4() @ Matrix.Rotation(R.uniform(-.8,.8), 4, 'X'))
        nd = (d + Vector((0,0,.35)) + Vector((R.uniform(-.25,.25), R.uniform(-.25,.25), 0))).normalized()
        for v in l.bm.verts: v[l.nrm] = nd
        m.add(l)

# ---------- ruins ----------
SAND = '#f0cda2'
def banner(m, x, y, z, w, h, facing=0, seed=0):
    b = Mesh(); nx, nz = 6, 10; g = {}
    for i in range(nx+1):
        for j in range(nz+1):
            u = i/nx-.5; v = j/nz; zz = -v*h - (max(0, v-.75)/.25)*(.5-abs(u))*w*.8
            g[i, j] = b.bm.verts.new((u*w, -.05-.05*math.sin(u*7+v*4)*v, zz))
    for i in range(nx):
        for j in range(nz): b.bm.faces.new((g[i,j], g[i,j+1], g[i+1,j+1], g[i+1,j]))
    red, dk, pale = lin('#d2255f'), lin('#8d1650'), lin('#ffd9c9')
    def fn(p, f):
        q = f.calc_center_median(); return mix(red, dk, -p.z/h*.75) if abs(q.x) < w*.36 else pale*.55 + red*.35
    b.paint(fn, 'toon', True); b.xf((0,0,0))
    for s, c in ((.30, '#ffd9c9'), (.20, '#c51f59'), (.11, '#ffd9c9')):
        d = Mesh(); q = s*w
        d.bm.faces.new([d.bm.verts.new(p) for p in ((0,0,q*1.5), (-q,0,0), (0,0,-q*1.5), (q,0,0))])
        d.paint(lambda p, f, c=c: lin(c)); b.add(d.xf((0, -.115-.012*(.3-s)*30, -h*.45)))
    m.add(b.xf((x, y, z), (0, 0, facing)))
    m.add(tube([(-w*.65,0,0),(w*.65,0,0)], [.035]*2, '#c98634', '#e0a24a', 8).xf((x+math.sin(facing)*.06, y-math.cos(facing)*.06, z), (0,0,facing)))

def pillar(name, h, with_banner=True, seed=0, vines=True):
    m = Mesh(name); R = random.Random(seed); z = 0
    m.add(stone((0,0,.2), (1.5,1.5,.45), base=SAND, seed=seed)); z = .42
    while z < h-.4:
        b = R.uniform(.5, .78)
        if R.random() < .5:
            k = R.uniform(-.15, .15)
            m.add(stone((-.29+k*.5,0,z+b/2), (.6+k,1.12,b), base=SAND, seed=seed+int(z*99)))
            m.add(stone((.30+k*.5,0,z+b/2), (.6-k,1.12,b), base=SAND, seed=seed+int(z*77)))
        else: m.add(stone((0,0,z+b/2), (1.2,1.15,b), base=SAND, seed=seed+int(z*55)))
        z += b
    m.add(stone((0,0,z+.14), (1.5,1.45,.3), base='#f6d9b2', seed=seed+5))
    m.add(stone((-.2,.1,z+.45), (.8,.9,.36), (0,0,.2), base=SAND, seed=seed+6))
    if with_banner: banner(m, 0, -.62, z-.15, .85, 1.75)
    if vines:
        for i in range(5):
            bush(m, (R.uniform(.1,.7), R.uniform(-.6,-.2), z+.5-i*.42), R.uniform(.26,.4)*(1-i*.1), 34, .26, ('#8c1748','#e02d63','#ff7384'), seed+i*3)
    return m.finish()

def ring(m, R0, R1, depth, n, a0, a1, base, seed, bevel=.05, mat='toon', cz=0, y=0):
    for i in range(n):
        t = a0 + (a1-a0)*(i+.5)/n; rm = (R0+R1)/2; w = (a1-a0)/n*rm*1.0*(R1/rm)*.97
        s = stone((0,0,0), (R1-R0, depth, w), base=base, seed=seed+i, bevel=bevel, jit=.02, mat=mat)
        m.add(s.xf((math.cos(t)*rm, y, math.sin(t)*rm+cz), (0, -t, 0)))

def gate():
    m = Mesh('gate'); cz = 1.55
    ring(m, 1.75, 2.35, .95, 13, -.42, math.pi+.42, SAND, 11, .06, cz=cz)
    n = 11
    for i in range(n):
        t = -.3+(math.pi+.6)*(i+.5)/n; k = i/n
        s = stone((0,0,0), (.3,.7,.62), base='#38cfe2' if i % 2 else '#74ecf2', seed=70+i, bevel=.04, jit=.05, mat='crystal')
        m.add(s.xf((math.cos(t)*1.62, -.02, math.sin(t)*1.62+cz), (0,-t,0)))
    for k in range(4):
        w = 4.3-k*.0; 
        for i in range(5): m.add(stone((-1.72+i*.86, -1.55+k*.42, .10+k*.17), (.84,.5,.2+k*.1), base='#f3d3ae', seed=200+k*9+i, bevel=.035))
    for x in (-2.35, 2.35):
        m.add(stone((x,0,.35), (1.0,1.3,.8), base=SAND, seed=int(x*10)+90)); m.add(stone((x*1.05,-.1,.95), (.8,1.05,.55), base=SAND, seed=int(x*10)+95))
    m.add(stone((0,-.05,cz+2.45), (.75,1.15,.62), base='#f7deba', seed=33))
    return m.finish()

def small_arch():
    m = Mesh('arch')
    for x in (-1.05, 1.05):
        for i, h in enumerate((.42,.62,.6)): m.add(stone((x,0,[.2,.7,1.3][i]), (.95 if i==0 else .72,.95 if i==0 else .75,h), base=SAND, seed=int(x*20)+i+300))
    ring(m, .74, 1.22, .75, 7, .05, math.pi-.05, SAND, 320, .04, cz=1.6)
    for i in range(4): m.add(stone((-1.35+i*.9,0,3.0), (.86,.9,.34), base='#f6d9b2', seed=340+i))
    bush(m, (1.1,-.35,2.9), .42, 44, .26, ('#8c1748','#e02d63','#ff7384'), 5); bush(m, (1.25,-.45,2.35), .28, 26, .22, ('#8c1748','#e02d63','#ff7384'), 6)
    return m.finish()

def wall(name, n, seed):
    m = Mesh(name); R = random.Random(seed); x = 0
    for i in range(n):
        w = R.uniform(.8,1.25); h = R.uniform(.5,.75)
        m.add(stone((x+w/2, R.uniform(-.06,.06), h/2-.05), (w,.85,h), (0,0,R.uniform(-.07,.07)), SAND, seed*50+i))
        if R.random() < .62: h2 = R.uniform(.35,.6); m.add(stone((x+w/2+R.uniform(-.15,.15), 0, h+h2/2-.06), (w*.8,.72,h2), (0,0,R.uniform(-.2,.2)), '#f6d9b2', seed*70+i))
        x += w
    return m.finish()

def flagstones():
    m = Mesh('flagstones'); R = random.Random(4)
    for x, y, r in ((0,0,.62),(1.0,.18,.5),(.55,-.72,.48),(-.75,-.4,.4),(1.7,-.35,.34)):
        s = Mesh(); n = R.choice((5,6)); v = [s.bm.verts.new((math.cos(t)*r*1.15, math.sin(t)*r*.95, 0)) for t in [2*math.pi*(k+R.uniform(-.18,.18))/n for k in range(n)]]
        f = s.bm.faces.new(v); e = bmesh.ops.extrude_face_region(s.bm, geom=[f]); up = [g for g in e['geom'] if isinstance(g, bmesh.types.BMVert)]
        for q in up: q.co.z += .09
        bmesh.ops.recalc_face_normals(s.bm, faces=s.bm.faces[:])
        b = set(bmesh.ops.bevel(s.bm, geom=[q for q in s.bm.edges if q.verts[0].co.z > .05 and q.verts[1].co.z > .05], offset=.045, segments=1, affect='EDGES')['faces']); k = R.uniform(.92,1.04)
        s.paint(lambda p, f: mix(lin('#f5cfa9')*k, lin('#fff0d8'), .5 if f in b else 0) if p.z > .02 else lin('#a8607a')); m.add(s.xf((x,y,0)))
    return m.finish()

# ---------- nature ----------
def coral_tubes(name, seed, n=9, h=1.0):
    m = Mesh(name); R = random.Random(seed)
    for i in range(n):
        t = i*2.4; q = .13*math.sqrt(i)*1.25; x, y = math.cos(t)*q, math.sin(t)*q; hh = h*R.uniform(.55,1.1)*(1-q*.5); r = R.uniform(.075,.115)
        top = (x*2.0+R.uniform(-.05,.05), y*2.0, hh)
        m.add(tube([(x,y,-.05),(x*1.3,y*1.3,hh*.5),top], [r*.95,r*.8,r*1.0], '#c81f57', '#ff7d86', 9))
        d = (Vector(top)-Vector((x*1.3,y*1.3,hh*.5))).normalized()
        rot = d.to_track_quat('Z','Y').to_euler()
        rim = Mesh(); prof = [(1.0,0),(1.32,.05),(1.4,.10),(1.2,.14),(.8,.14),(.7,.02)]; rg = [[rim.bm.verts.new((math.cos(a)*r*p,math.sin(a)*r*p,z)) for a in [2*math.pi*k/10 for k in range(10)]] for p, z in prof]
        for a, b in zip(rg, rg[1:]):
            for k in range(10): rim.bm.faces.new((a[k],a[(k+1)%10],b[(k+1)%10],b[k]))
        rim.bm.faces.new(rg[-1]); hole = lin('#a01b4e')
        rim.paint(lambda p, f: hole if len(f.verts) > 4 else lin('#fff1e2') if p.z > .04 else lin('#ffc3b4'), 'toon', True); m.add(rim.xf(top, rot))
    return m.finish()

def fern(name, seed, cols=('#0b5d7a','#139aa6','#59dccb')):
    m = Mesh(name); R = random.Random(seed)
    for i in range(19):
        l = leaf(R.uniform(.34,.6), cols[0], cols[2] if i % 2 else cols[1], .45); t = i*2.4
        l.xf((0,0,.05), (0,-R.uniform(.35,1.0),t))
        for v in l.bm.verts: v[l.nrm] = (Vector((math.cos(t),math.sin(t),0))*.45+Vector((0,0,1))).normalized()
        m.add(l)
    return m.finish()

def tuft(name, seed, cols):
    m = Mesh(name); R = random.Random(seed)
    for i in range(9):
        t = R.uniform(0, 6.28); h = R.uniform(.16,.34); w = R.uniform(.045,.075); b = Mesh(); lean = R.uniform(.05,.2); o = Vector((R.uniform(-.13,.13),R.uniform(-.13,.13),0))
        v = [b.bm.verts.new(p) for p in ((-w,0,-.02),(w,0,-.02),(w*.7,lean*.4,h*.55),(-w*.7,lean*.4,h*.55),(0,lean,h))]
        b.bm.faces.new((v[0],v[1],v[2],v[3])); b.bm.faces.new((v[3],v[2],v[4])); a, c = lin(cols[0]), lin(cols[1+i%(len(cols)-1)])
        b.paint(lambda p, f: mix(a, c, p.z/h*1.15), 'leaf', True); b.xf(o, (0,0,t))
        for q in b.bm.verts: q[b.nrm] = Vector((0,0,1))
        m.add(b)
    return m.finish()

def rock_facets(rad, seed, amp, sub=3):
    m = Mesh(); bmesh.ops.create_icosphere(m.bm, subdivisions=sub, radius=rad)
    for v in m.bm.verts: v.co *= 1 + amp*noise.noise(v.co*1.3/rad + Vector((seed*3.1,seed,0)))
    return m

def tree(name, seed, scale=1):
    m = Mesh(name); R = random.Random(seed)
    trunk = [(0,0,-.3),(.12,0,.7),(-.15,.1,1.6),(.2,.05,2.6),(.55,.1,3.5)]
    m.add(tube(trunk, [.85,.52,.42,.38,.25], '#5b2445', '#b4583f', 9, smooth=False))
    for i in range(6):
        t = i*1.05+.3; m.add(tube([(math.cos(t)*.35,math.sin(t)*.35,.45),(math.cos(t)*.9,math.sin(t)*.9,.1),(math.cos(t)*1.5,math.sin(t)*1.5,-.15)], [.3,.2,.07], '#8a3a48','#5b2445', 7, smooth=False))
    for a, b in (((.1,.05,2.2),(-1.7,-.2,3.4)),((.3,.05,2.8),(1.9,-.3,3.9)),((0,0,2.0),(.6,-1.4,3.2))):
        a, b = Vector(a), Vector(b); m.add(tube([a, a.lerp(b,.5)+Vector((0,0,-.15)), b], [.27,.19,.1], '#a04a42','#8a3a48', 7, smooth=False))
    dk, md, hi = lin('#0b6f86'), lin('#1fb8ab'), lin('#7ff0cf')
    for x, y, z, r in ((0,.2,4.6,1.65),(-1.9,-.1,3.9,1.25),(2.0,-.2,4.4,1.3),(.7,-1.5,3.7,1.1),(-1.0,-1.0,4.7,1.1),(1.1,.9,5.2,1.2),(-.9,1.0,5.3,1.1)):
        c = rock_facets(r, R.random()*9, .3, 3); tone = {f: R.uniform(-.2,.2) for f in c.bm.faces}
        nrm = {f: f.calc_center_median().normalized() for f in c.bm.faces}
        c.paint(lambda p, f: mix(dk, md, nrm[f].z*.8+.62+tone[f]) if nrm[f].z+tone[f] < .5 else mix(md, hi, (nrm[f].z+tone[f]-.45)*1.4))
        m.add(c.xf((x,y,z), scale=(1.1,1.1,.78)))
        for k in range(26):  # loose leaf plates break up the silhouette
            t = R.uniform(0,6.28); q = R.uniform(-.35,.9); s = math.sqrt(1-q*q); d = Vector((math.cos(t)*s*1.1, math.sin(t)*s*1.1, q*.78))
            l = leaf(.42, '#0f8b94', '#52dcc0' if q > .1 else '#1fb8ab', .2); l.bm.transform(Matrix.Translation(Vector((x,y,z))+d*r*.98) @ (d+Vector((0,0,-.35))).to_track_quat('X','Z').to_matrix().to_4x4())
            for v in l.bm.verts: v[l.nrm] = d.normalized()
            m.add(l)
    ob = m.finish(); return ob

def island(name, ax, ay, seed, depth, rings=5, n=72, top='#ff5a63'):
    """Flat play surface + faceted cliff skirt."""
    m = Mesh(name); R = random.Random(seed); prev = None; g = lin(top)
    def rad(t): return 1 + .10*noise.noise(Vector((math.cos(t)*1.6+seed, math.sin(t)*1.6, 0))) + .035*noise.noise(Vector((math.cos(t)*6, math.sin(t)*6+seed, 2)))
    def loop(k, z, jit=0): return [m.bm.verts.new((math.cos(t)*ax*rad(t)*k*(1+R.uniform(-jit,jit)), math.sin(t)*ay*rad(t)*k*(1+R.uniform(-jit,jit)), z+R.uniform(-jit,jit)*2)) for t in [2*math.pi*i/n for i in range(n)]]
    prev = [loop(0.02, 0)]
    for k in (.3,.6,.85,1.0): prev.append(loop(k, 0))
    tops = []
    for a, b in zip(prev, prev[1:]):
        for i in range(n): tops.append(m.bm.faces.new((a[i], b[i], b[(i+1)%n], a[(i+1)%n])))
    tops.append(m.bm.faces.new(prev[0])); m.paint(lambda p, f: g, 'toon', False, tops)
    side = []; last = prev[-1]
    for i in range(1, rings+1):
        k = i/rings; cur = loop(1.0*(1-k**1.6*.72)+(.02 if i == 1 else 0), -depth*k**.9, .045)
        for q in range(n): side.append(m.bm.faces.new((last[q], cur[q], cur[(q+1)%n], last[(q+1)%n])))
        last = cur
    side.append(m.bm.faces.new(last)); tone = {f: R.uniform(0,1) for f in side}
    a, b, c = lin('#a8556a'), lin('#6a3a78'), lin('#4d3a86')
    m.paint(lambda p, f: mix(mix(a, b, -p.z/depth*1.7), c, -p.z/depth*1.4-.5)*(.75+tone[f]*.5), 'toon', False, side)
    bmesh.ops.recalc_face_normals(m.bm, faces=m.bm.faces[:])
    return m.finish()

def cloud(name, seed):
    m = Mesh(name); R = random.Random(seed)
    for i in range(13):
        t = i*2.4; q = .62*math.sqrt(i); r = R.uniform(.75,1.35)*(1-q*.17)
        m.add(ball((math.cos(t)*q*1.55, math.sin(t)*q, r*.35), (r*1.15,r,r*.85), '#ffffff', seg=22, mat='cloud'))
    return m.finish()

def waterfall():
    m = Mesh('waterfall'); n = 26; rows = []
    prof = [(-1.2,.03),(-.6,.04),(0,.05),(.28,0),(.45,-.2),(.52,-.6)] + [(.55+.02*i,-1.0-i*.55) for i in range(16)]
    for j, (y, z) in enumerate(prof): rows.append([m.bm.verts.new(((i/8-.5)*1.5*(1+.10*math.sin(j*.9)), -y, z+.05*math.sin(i*2.1+j)*(j>3))) for i in range(9)])
    for j in range(len(rows)-1):
        for i in range(8): m.bm.faces.new((rows[j][i], rows[j+1][i], rows[j+1][i+1], rows[j][i+1]))
    bmesh.ops.recalc_face_normals(m.bm, faces=m.bm.faces[:])
    L = len(prof); idx = {v: (i/8, j/L) for j, r in enumerate(rows) for i, v in enumerate(r)}
    for f in m.bm.faces:
        f.material_index = M['water']; f.smooth = True
        for l in f.loops: u, v = idx[l.vert]; l[m.col] = (u, v, 0, 1)   # r,g = flow UV
    return m.finish()

# ---------- actors ----------
def remesh(m, voxel, smooth=6):
    ob = Mesh.finish(m); md = ob.modifiers.new('r','REMESH'); md.mode='VOXEL'; md.voxel_size=voxel
    s = ob.modifiers.new('s','SMOOTH'); s.iterations=smooth; s.factor=.5
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(ob)
    o = Mesh(); o.bm.free(); o.bm = bmesh.new(); o.bm.from_mesh(me)
    o.col = o.bm.loops.layers.float_color.get('Col') or o.bm.loops.layers.float_color.new('Col'); o.nrm = o.bm.verts.layers.float_vector.get('N') or o.bm.verts.layers.float_vector.new('N')
    return o

def ear(side):
    m = Mesh(); n = 12; H = .74; rows = []
    for j in range(n+1):
        t = j/n; w = .185*math.sin(math.pi*min(1,(t*.80+.20)))**.85*(1-t*.25)+.004; z = t*H
        rows.append([m.bm.verts.new((.075*math.cos(a)*(1-t*.6) - (.055*(1-t) if math.cos(a) > .3 else 0), w*math.sin(a), z)) for a in [2*math.pi*k/16 for k in range(16)]])
    fr = set()
    for a, b in zip(rows, rows[1:]):
        for k in range(16):
            f = m.bm.faces.new((a[k],a[(k+1)%16],b[(k+1)%16],b[k]))
            if k in (0,1,2,13,14,15): fr.add(f)
    m.bm.faces.new(rows[-1]); m.bm.faces.new(rows[0][::-1]); bmesh.ops.recalc_face_normals(m.bm, faces=m.bm.faces[:])
    cream, pink, pd, tip = lin('#f8dcae'), lin('#ff9fa0'), lin('#c9566f'), lin('#5a2f33')
    m.paint(lambda p, f: tip if p.z > H*.84 else (mix(pd, pink, p.z/H*1.5) if f in fr and p.z < H*.8 else cream), 'toon', True)
    return m.xf((-.05, side*.17, 1.16), (side*-.33, -.30, side*.35))

def pistol():
    m = Mesh(); s = lambda c, z, col, r=(0,0,0): m.add(stone(c, z, r, col, 1, .014, .004))
    s((.20,0,.05),(.44,.085,.10),'#bcd8ea'); s((.16,0,.0),(.34,.07,.05),'#5d7f9f'); s((.0,0,-.09),(.09,.075,.18),'#8a4a35',(0,.25,0))
    m.add(tube([(.38,0,.055),(.46,0,.055)],[.045,.05],'#41597a','#41597a',10))
    m.add(ball((.465,0,.055),(.03,.034,.034),'#ffffff',seg=10,mat='glow_cyan')); s((.2,0,.105),(.3,.03,.02),'#5ff0ff')
    return m

def fennec():
    m = Mesh('fennec'); cream, white = '#fbe2b8', '#fff6e6'
    h = Mesh()
    for c, s in (((.10,0,1.0),(.30,.31,.265)),((.30,0,.93),(.17,.15,.115)),((.43,0,.925),(.085,.07,.065)),((.14,.19,.92),(.16,.13,.14)),((.14,-.19,.92),(.16,.13,.14))): h.add(ball(c, s, cream, seg=24))
    for sd in (1,-1): h.add(tube([(.12,sd*.27,.9),(.02,sd*.42,.80)],[.09,.012],cream,seg=10))  # cheek fluff
    h = remesh(h, .02, 7); cw, cc, cs = lin(white), lin(cream), lin('#f3b98d')
    h.paint(lambda p, f: cw if (p.z < .905+.06*max(0,p.x-.2) and p.x > .0) else mix(cc, cs, (p.z-1.1)*2.2), 'toon', True); m.add(h)
    m.add(ear(1)); m.add(ear(-1))
    for sd in (1,-1):
        m.add(ball((.345,sd*.165,1.035),(.035,.050,.078),'#1c0f24',seg=16,rot=(0,-.25,sd*.62))); m.add(ball((.375,sd*.150,1.068),(.014,.018,.024),'#ffffff',seg=10,mat='toon'))
        m.add(tube([(.36,sd*.10,1.125),(.325,sd*.22,1.155)],[.017,.010],'#4a2430',seg=6)); m.add(ball((.30,sd*.235,.955),(.02,.04,.022),'#ff8f8f',seg=10,rot=(0,0,sd*.6)))
    m.add(ball((.515,0,.95),(.032,.036,.027),'#2a1522',seg=12))
    # body, poncho
    p = Mesh(); n = 28; prof = [(.13,.80),(.22,.72),(.30,.58),(.365,.44),(.385,.37)]
    rg = [[p.bm.verts.new((math.cos(a)*r*.95-.05+(.80-z)*-.18, math.sin(a)*r*(1+.0*z), z+(.035*math.cos(a*7) if z < .4 else 0))) for a in [2*math.pi*k/n for k in range(n)]] for r, z in prof]
    for a, b in zip(rg, rg[1:]):
        for k in range(n): p.bm.faces.new((a[k],b[k],b[(k+1)%n],a[(k+1)%n]))
    p.bm.faces.new(rg[-1]); teal, td, trim = lin('#1f9f9c'), lin('#0f6a7c'), lin('#ffe9bf'); fl = {f: i for i, f in enumerate(p.bm.faces)}
    p.paint(lambda q, f: trim if fl[f]//n == 3 and fl[f] % 2 == 0 else (td if fl[f]//n == 3 else mix(td, teal, (q.z-.4)*3)), 'toon', True); m.add(p)
    # scarf
    t = Mesh(); q = [Vector((math.cos(a)*.215+.05, math.sin(a)*.215, .775+.02*math.cos(a*2))) for a in [2*math.pi*k/22 for k in range(23)]]
    t.add(tube(q,[.082]*23,'#f0384f','#ff6a66',10)); m.add(t)
    for sd, L in ((.07,1.05),(-.06,.78)):
        rb = Mesh(); N = 14; R0 = []
        for i in range(N+1):
            u = i/N; w = .085+.055*u; c = Vector((-.16-L*u, sd*(1+2.4*u)+.07*math.sin(u*7), .80+.20*u+.10*math.sin(u*6.5+sd*9)))
            R0.append([rb.bm.verts.new(c+Vector((0,y,z))) for y, z in ((-.018,w),(.018,w),(.018,-w),(-.018,-w))])
        for a, b in zip(R0, R0[1:]):
            for k in range(4): rb.bm.faces.new((a[k],a[(k+1)%4],b[(k+1)%4],b[k]))
        rb.bm.faces.new(R0[-1]); rb.bm.faces.new(R0[0][::-1]); bmesh.ops.recalc_face_normals(rb.bm, faces=rb.bm.faces[:])
        rb.paint(lambda v, f: mix(lin('#e0304c'), lin('#ff7a70'), -v.x*.9), 'toon', False); m.add(rb)
    # backpack + bedroll
    m.add(stone((-.36,0,.60),(.27,.44,.42),(0,-.18,0),'#ee8426',7,.06,.01)); m.add(stone((-.40,0,.76),(.30,.47,.15),(0,-.18,0),'#ffa63d',8,.05,.01))
    m.add(stone((-.52,0,.53),(.10,.26,.20),(0,-.18,0),'#d9661f',9,.03,.01)); m.add(stone((-.545,0,.665),(.03,.07,.08),(0,-.18,0),'#ffe08a',9,.012,.0))
    m.add(tube([(-.33,-.27,.90),(-.33,.27,.90)],[.085,.085],'#3a6fb0','#3a6fb0',12))
    # legs: mid-run pose
    for pts in (((-.04,.12,.40),(.16,.14,.27),(.24,.14,.12),(.36,.14,.07)), ((-.12,-.12,.40),(-.30,-.13,.30),(-.47,-.13,.32),(-.55,-.13,.22))):
        m.add(tube(pts[:2],[.105,.085],'#7b4433','#8d5038',10)); m.add(tube(pts[1:],[.072,.062,.068],cream,white,10)); m.add(ball(pts[-1],(.095,.068,.055),white,cream,seg=14))
    # tail
    m.add(tube([(-.28,.02,.42),(-.48,.06,.36),(-.68,.10,.42),(-.86,.12,.56),(-.97,.12,.70)],[.05,.12,.15,.11,.02],cream,'#8a4a3a',12))
    # arms + guns
    for sd, z in ((.19,.70),(-.19,.62)):
        m.add(tube([(.02,sd,.66),(.26,sd*1.12,z-.06),(.47,sd,z)],[.066,.058,.055],'#177f86',cream,10)); m.add(ball((.50,sd,z),(.066,.062,.06),'#5b3040',seg=12)); m.add(pistol().xf((.52,sd,z+.05)))
    return m.finish()

def beetle(name='beetle'):
    m = Mesh(name); a, b = '#9c2f7c', '#4e1a55'
    body = Mesh(); body.add(ball((-.10,0,.86),(.80,.60,.54),a,b,seg=28)); hue = lin('#c04a96')
    def fn(p, f):
        band = abs(((p.x+.10)/.36) % 1 - .5) > .44
        return lin('#3a1444') if band and p.z > .45 else mix(mix(lin(b), lin(a), (p.z-.4)*1.5), hue, (p.z-1.05)*2.2)
    body.paint(fn,'toon',True); m.add(body)
    m.add(ball((.50,0,.84),(.40,.45,.43),'#84286c','#421549',seg=24))
    d = Vector((.88,0,.90)); m.add(tube([d-Vector((.12,0,0)),d],[.235,.225],'#3a1444','#3a1444',22)); m.add(tube([d-Vector((.06,0,0)),d+Vector((.025,0,0))],[.20,.185],'#ffd98a','#ffe9b0',22))
    m.add(tube([d,d+Vector((.04,0,0))],[.10,.09],'#4a1a50','#6a2560',16)); m.add(ball((.82,0,.55),(.10,.10,.09),'#3a1444',seg=12)); m.add(ball((.90,0,.55),(.05,.06,.055),'#ff4fa8',seg=12,mat='glow_pink'))
    pc = ('#c21f7e','#ff62b5','#ffd3ee')
    for i,(x,y,h,r,rx,ry) in enumerate(((-.05,.05,.80,.17,0,-.35),(-.35,-.18,.62,.13,.35,-.55),(-.42,.24,.52,.12,-.4,-.6),(-.66,0,.42,.10,0,-.95))): m.add(crystal(h,r,i+40,pc).xf((x,y,1.25-abs(x)*.22),(rx,ry,0)))
    for sd in (1,-1):
        for k, x in enumerate((.36,-.12,-.60)):
            fw = (.32,.0,-.30)[k]; hip = Vector((x,sd*.46,.70)); kn = Vector((x+fw*.7,sd*.92,.88)); ft = Vector((x+fw*1.25,sd*1.14,.0))
            m.add(tube([hip,kn],[.075,.10],'#5a1f4e','#8f3f55',7,smooth=False)); m.add(ball(kn,(.115,.115,.115),'#e08a5a','#8f3f55',seg=10)); m.add(tube([kn,kn.lerp(ft,.45),ft],[.095,.11,.018],'#9b3f62','#3a1444',6,smooth=False))
    return m.finish()

def gem():
    m = Mesh('gem'); v = [m.bm.verts.new(p) for p in ((0,0,.34),(0,0,-.34),(.2,0,0),(0,.2,0),(-.2,0,0),(0,-.2,0))]
    for i in range(4): a, b = v[2+i], v[2+(i+1)%4]; m.bm.faces.new((a,b,v[0])); m.bm.faces.new((b,a,v[1]))
    t = {f: i for i, f in enumerate(m.bm.faces)}; m.paint(lambda p, f: lin(('#ffe25a','#ffb21f','#fff3a8','#f08c12')[t[f]%4]), 'glow_gold'); return m.finish()

RED = ('#8c1748','#e02d63','#ff7384'); ORG = ('#b03a3c','#ff7a3d','#ffb35c')
gate(); small_arch(); wall('wall_a',4,3); wall('wall_b',3,8); flagstones()
pillar('pillar_tall',4.6,seed=2); pillar('pillar_mid',3.2,seed=5); pillar('pillar_broken',1.9,False,seed=9)
crystals('crystals_big',[(0,0,3.2,.55,.05,.12),(.75,-.15,2.0,.40,-.1,.35),(-.7,-.1,1.6,.36,.1,-.35),(.2,-.65,1.2,.28,.35,.05),(1.2,-.4,1.0,.24,.2,.55)])
crystals('crystals_small',[(0,0,1.4,.28,.05,-.1),(.42,-.05,.95,.2,-.1,.35),(-.38,-.1,.8,.18,.1,-.4),(.1,-.35,.6,.15,.4,.1)])
coral_tubes('tubes_a',1,11,1.05); coral_tubes('tubes_b',2,7,.8); fern('fern',3)
for nm, sd, cols, r, n, s in (('bush_red',1,RED,.72,120,.34),('bush_orange',2,ORG,.55,90,.32),('bush_low',3,ORG,.42,60,.28)):
    b = Mesh(nm); bush(b,(0,0,.2),r,n,s,cols,sd); 
    if nm != 'bush_low': bush(b,(r*.85,-.15,.08),r*.62,n//2,s*.9,cols,sd+9); bush(b,(-r*.8,.1,.1),r*.7,n//2,s*.95,cols,sd+19)
    b.finish()
tuft('grass_a',1,('#ea5763','#ff7f5e','#ff925c')); tuft('grass_b',2,('#e24f66','#f7646c','#ff7a72')); tuft('grass_c',3,('#ee6a5c','#ffa055','#ffb765'))
tree('tree',4); island('island_main',12.5,8.6,3,6.5); island('island_far',3.2,2.4,8,3.6,4,34)
cloud('cloud_a',1); cloud('cloud_b',5); waterfall(); fennec(); beetle(); gem()
tris = sum(len(p.vertices)-2 for o in bpy.data.objects for p in o.data.polygons)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_yup=True, export_normals=True, export_vertex_color='NAME', export_vertex_color_name='Col', export_all_vertex_colors=False, export_materials='EXPORT', export_apply=False)
print('objects', len(bpy.data.objects), 'tris', tris)
for o in bpy.data.objects: print('  ', o.name, sum(len(p.vertices)-2 for p in o.data.polygons))
