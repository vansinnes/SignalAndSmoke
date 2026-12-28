"""Ground surfaces that tile, 3 by 3 metres: built in Blender from single blades, stones, clods and leaves, seen from above.
Run with python3 (bpy). Writes /tmp/bk/<name>_c.png (colour with soft shade) and _n.png (direction of the surface)."""
import bpy, numpy as np, sys
T = 3.0; rng = np.random.default_rng(3)
def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'; s.cycles.samples = 40; s.cycles.use_denoising = True; s.cycles.max_bounces = 3
    s.render.resolution_x = s.render.resolution_y = 1024; s.view_settings.view_transform = 'Standard'; s.render.image_settings.file_format = 'PNG'
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (1, 1, 1, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.15
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = T; o = bpy.data.objects.new('c', c); o.location = (T / 2, T / 2, 5); s.collection.objects.link(o); s.camera = o
def material(normal):
    m = bpy.data.materials.new('m'); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); out = t.nodes.new('ShaderNodeOutputMaterial')
    if normal:
        g = t.nodes.new('ShaderNodeNewGeometry'); a = t.nodes.new('ShaderNodeVectorMath'); a.operation = 'MULTIPLY_ADD'; a.inputs[1].default_value = (.5,) * 3; a.inputs[2].default_value = (.5,) * 3; e = t.nodes.new('ShaderNodeEmission')
        t.links.new(g.outputs['Normal'], a.inputs[0]); t.links.new(a.outputs[0], e.inputs[0]); t.links.new(e.outputs[0], out.inputs[0])
    else:
        c = t.nodes.new('ShaderNodeVertexColor'); c.layer_name = 'c'; b = t.nodes.new('ShaderNodeBsdfDiffuse'); t.links.new(c.outputs[0], b.inputs[0]); t.links.new(b.outputs[0], out.inputs[0])
    return m
def add(v, f, c, smooth=True):
    me = bpy.data.meshes.new('x'); me.vertices.add(len(v)); me.vertices.foreach_set('co', v.astype(np.float32).ravel()); k = f.shape[1]; me.loops.add(f.size); me.loops.foreach_set('vertex_index', f.astype(np.int32).ravel())
    me.polygons.add(len(f)); me.polygons.foreach_set('loop_start', np.arange(0, f.size, k, dtype=np.int32)); me.update(calc_edges=True); me.validate()
    a = me.color_attributes.new('c', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.c_[c, np.ones(len(c))].astype(np.float32).ravel())
    if smooth: me.polygons.foreach_set('use_smooth', np.ones(len(f), bool))
    o = bpy.data.objects.new('x', me); bpy.context.scene.collection.objects.link(o); return o
def wrap(p, ext):  # copies over the edge so that it tiles
    out = [np.arange(len(p))]; off = [np.zeros((len(p), 2))]
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            if i or j:
                q = p + np.array([i, j]) * T; k = np.where((q > -ext).all(1) & (q < T + ext).all(1))[0]; out.append(k); off.append(np.tile(np.array([i, j]) * T, (len(k), 1)))
    return np.concatenate(out), np.concatenate(off)
def tile_noise(x, y, f, s, o=4):
    r = np.zeros_like(x); a = .5; g = np.random.default_rng(s)
    for k in range(o):
        n = int(f); t = g.random((n, n)); u = x / T * n; v = y / T * n; X = np.floor(u).astype(int); Y = np.floor(v).astype(int); u = u - X; v = v - Y; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
        r += a * ((t[X % n, Y % n] * (1 - u) + t[(X + 1) % n, Y % n] * u) * (1 - v) + (t[X % n, (Y + 1) % n] * (1 - u) + t[(X + 1) % n, (Y + 1) % n] * u) * v); f *= 2; a *= .5
    return r / (1 - .5 ** o)
def soil(h, c0, c1, n=900, seed=1):
    g = np.linspace(-.05, T + .05, n); x, y = np.meshgrid(g, g, indexing='ij'); z = h(x, y); k = np.clip(tile_noise(x, y, 14, seed + 5) * .7 + (z - z.min()) / (np.ptp(z) + 1e-6) * .5 - .1, 0, 1)[..., None]
    v = np.stack([x, y, z], -1).reshape(-1, 3); c = (np.array(c0) * (1 - k) + np.array(c1) * k).reshape(-1, 3); i = np.arange(n * n).reshape(n, n); f = np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4); add(v, f, c)
def blades(n, len0, len1, wid, lean, ca, cb, z=0., flat=False, dens=None):
    p = rng.random((n, 2)) * T
    if dens is not None: p = p[rng.random(n) < dens(p[:, 0], p[:, 1])]; n = len(p)
    L = rng.uniform(len0, len1, n); a = rng.random(n) * 2 * np.pi; le = rng.uniform(*lean, n); w = wid * rng.uniform(.7, 1.3, n); k = rng.random(n)[:, None]; col = np.array(ca) * (1 - k) + np.array(cb) * k; col *= rng.uniform(.75, 1.25, n)[:, None]
    ix, of = wrap(p, len1); p = p[ix] + of; L = L[ix]; a = a[ix]; le = le[ix]; w = w[ix]; col = col[ix]; n = len(p); S = 4; d = np.stack([np.cos(a), np.sin(a)], -1); s = np.stack([-np.sin(a), np.cos(a)], -1); V = []; C = []
    z0 = z + (rng.random(n) * .03 if flat else 0)
    for i in range(S):
        t = i / (S - 1); r = L * np.sin(le * t) / np.maximum(le, .05) * (1 if not flat else 1); h = L * (1 - np.cos(le * t)) / np.maximum(le, .05); up = L * t * np.cos(le * t * .8) if not flat else 0 * L; q = p + d * (L * t * np.sin(le * (t * .7 + .3)) if not flat else L * t)[:, None]
        hw = (w * (1 - t ** 1.7) + .0004 if not flat else w)[:, None]
        for e in (-1, 1): V.append(np.c_[q + s * hw * e, z0 + up + (e * hw[:, 0] * .5 if not flat else 0)]); C.append(col * (.45 + .75 * t if not flat else 1))
    V = np.stack(V, 1).reshape(-1, 3); C = np.stack(C, 1).reshape(-1, 3); b = np.arange(n)[:, None] * S * 2; f = np.concatenate([b + np.array([[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2]]) for i in range(S - 1)], 0); add(V, f, C)
def stones(n, r0, r1, ca, cb, sink=.4, z=0.):
    import math; u = []; m = 7
    for i in range(m + 1):
        for j in range(m * 2): th = math.pi * i / m; ph = math.pi * j / m; u.append((math.sin(th) * math.cos(ph), math.sin(th) * math.sin(ph), math.cos(th)))
    u = np.array(u); f0 = np.array([[i * 2 * m + j, (i + 1) * 2 * m + j, (i + 1) * 2 * m + (j + 1) % (2 * m), i * 2 * m + (j + 1) % (2 * m)] for i in range(m) for j in range(2 * m)])
    p = rng.random((n, 2)) * T; R = r0 + (r1 - r0) * rng.random(n) ** 3; k = rng.random(n)[:, None]; col = np.array(ca) * (1 - k) + np.array(cb) * k; jit = 1 + rng.normal(0, .10, (n, len(u), 1)); sc = np.c_[rng.uniform(.8, 1.3, n), rng.uniform(.7, 1.1, n), rng.uniform(.45, .8, n)]; an = rng.random(n) * 6.28
    ix, of = wrap(p, r1); V = u[None] * jit[ix] * (sc[ix] * R[ix, None])[:, None]; ca_, sa = np.cos(an[ix])[:, None], np.sin(an[ix])[:, None]; V = np.stack([V[..., 0] * ca_ - V[..., 1] * sa, V[..., 0] * sa + V[..., 1] * ca_, V[..., 2]], -1); V[..., :2] += (p[ix] + of)[:, None]; V[..., 2] += (R[ix] * (.5 - sink) + z)[:, None]
    C = np.repeat(col[ix][:, None], len(u), 1); f = (np.arange(len(ix))[:, None, None] * len(u) + f0[None]).reshape(-1, 4); add(V.reshape(-1, 3), f, C.reshape(-1, 3))
def leaves(n, size, cols, z):
    p = rng.random((n, 2)) * T; a = rng.random(n) * 6.28; s = size * rng.uniform(.6, 1.3, n); c = np.array(cols)[rng.integers(0, len(cols), n)] * rng.uniform(.6, 1.3, n)[:, None]; til = rng.normal(0, .35, (n, 2)); zz = rng.random(n) * z
    o = np.array([[-1, 0], [-.45, .42], [.3, .45], [1, 0], [.3, -.45], [-.45, -.42]]); ix, of = wrap(p, size * 1.5); ca, sa = np.cos(a[ix])[:, None], np.sin(a[ix])[:, None]; x = o[None, :, 0] * s[ix, None]; y = o[None, :, 1] * s[ix, None]
    V = np.stack([x * ca - y * sa, x * sa + y * ca, x * til[ix, :1] + np.abs(y) * .5 + y * til[ix, 1:] + zz[ix, None] + .01], -1); V[..., :2] += (p[ix] + of)[:, None]; b = np.arange(len(ix))[:, None] * 6; f = np.concatenate([b + np.array([[0, 3, 2, 1]]), b + np.array([[0, 5, 4, 3]])]); add(V.reshape(-1, 3), f, np.repeat(c[ix], 6, 0), False)
def shoot(name):
    s = bpy.context.scene
    for tag, nrm in (('c', False), ('n', True)):
        m = material(nrm)
        for o in s.collection.objects:
            if o.type == 'MESH': o.data.materials.clear(); o.data.materials.append(m)
        if nrm: s.cycles.samples = 8; s.view_settings.view_transform = 'Raw'
        s.render.filepath = f'/tmp/bk/{name}_{tag}.png'; bpy.ops.render.render(write_still=True)
N = tile_noise
def grass():
    soil(lambda x, y: N(x, y, 9, 1) * .05, (.055, .040, .024), (.12, .088, .052)); d = lambda x, y: .45 + .75 * N(x, y, 4, 9, 2)
    blades(24000, .03, .08, .0016, (.2, 1.3), (.20, .17, .075), (.30, .25, .12), dens=d); blades(62000, .05, .13, .0021, (.25, 1.35), (.055, .098, .022), (.135, .175, .045), dens=d); blades(9000, .06, .15, .0024, (.6, 1.5), (.17, .19, .065), (.27, .25, .10)); leaves(1500, .012, [(.06, .12, .03), (.09, .15, .04)], .05)
def dirt():
    soil(lambda x, y: N(x, y, 6, 2, 6) * .07 + N(x, y, 60, 3, 3) * .012, (.085, .060, .038), (.215, .160, .105)); stones(5200, .003, .022, (.17, .135, .095), (.30, .26, .20), .4, .040); stones(9000, .002, .009, (.10, .075, .048), (.24, .19, .13), .3, .043); blades(1500, .02, .07, .0014, (.8, 1.5), (.20, .17, .08), (.30, .26, .13), z=.04)
def plough():
    soil(lambda x, y: .075 * np.abs(np.sin(x / T * np.pi * 4 + 1.2 * (N(x, y, 5, 4) - .5))) ** .8 + N(x, y, 22, 5, 5) * .075, (.045, .030, .019), (.150, .102, .064)); stones(5200, .006, .042, (.075, .050, .031), (.150, .104, .066), .25, .085); stones(9000, .004, .018, (.055, .037, .023), (.13, .09, .056), .3, .06)
def straw():
    soil(lambda x, y: N(x, y, 8, 6) * .04, (.075, .054, .033), (.16, .12, .075)); r = lambda x, y: (np.abs(((x / T * 20) % 1) - .5) < .22) * .95 + .05
    blades(17000, .06, .13, .0024, (.05, .5), (.42, .32, .14), (.60, .48, .24), dens=r); blades(9000, .08, .30, .0019, (1.4, 1.5), (.44, .34, .16), (.62, .52, .28), z=.012, flat=True); blades(2500, .03, .07, .002, (.3, 1.2), (.09, .13, .035), (.15, .17, .06))
def forest():
    soil(lambda x, y: N(x, y, 7, 7) * .07, (.030, .022, .014), (.080, .056, .034)); leaves(17000, .030, [(.16, .085, .032), (.22, .13, .05), (.105, .060, .028), (.19, .15, .06), (.08, .085, .03)], .035); blades(7000, .04, .12, .002, (.3, 1.3), (.045, .080, .020), (.09, .12, .035), dens=lambda x, y: (N(x, y, 5, 8, 2) > .55) * .9); blades(420, .10, .35, .0035, (1.4, 1.5), (.07, .05, .03), (.13, .095, .06), z=.03, flat=True)
if __name__ == '__main__':
    for n in sys.argv[1:] or ['grass', 'dirt', 'plough', 'straw', 'forest']: clear(); globals()[n](); shoot(n); print('INFO', n, flush=True)
