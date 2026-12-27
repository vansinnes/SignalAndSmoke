import bpy, bmesh, math, numpy as np
from mathutils import Vector
from kit import *
def srgb(h):
    h = h.lstrip('#'); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x < .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]
BASE = dict(Skin="#c99a78", Black="#1c1b1d", Wood="#6b4023", Steel="#a9adb3", White="#ded8c8", Horse="#5a3420", Brass="#c39a45", Boot="#1d1814", Hair="#2a1b12", Lace="#d8a93e", Plume="#b3262a", Leather="#7a4a2a", Canvas="#9a8d72")
def palette(nat, kind="line"):
    p = dict(BASE)
    if nat == 0: p.update(Coat="#30458c", Facing="#b02e31", Trousers="#d9d2c0", Lace="#d8cfb6")
    else: p.update(Coat="#a3231f", Facing="#c9a03a", Trousers="#6e7075", Lace="#e6dfcc", Plume="#e8e2d2", Leather="#4a3324")
    if kind == "light": p.update(Plume="#3d7a3a", Facing="#30458c" if nat == 0 else "#2f5a35", Trousers="#30458c" if nat == 0 else "#55585c")
    if kind == "reserve": p.update(Coat="#7d7566" if nat == 0 else "#6b6a66", Trousers="#b9b09a" if nat == 0 else "#6e7075")
    if kind == "gunner": p.update(Coat="#2a3b74" if nat == 0 else "#2b3560", Trousers="#2a3b74" if nat == 0 else "#6e7075", Facing="#a92c2f")
    if kind == "officer": p.update(Lace="#d8a93e", Plume="#b3262a" if nat == 0 else "#8c1d35")
    if kind == "signalman": p.update(Lace="#d8a93e")
    if kind == "hussar": p.update(Coat="#2f5a3c" if nat == 0 else "#27356b", Facing="#a92c2f", Trousers="#a92c2f" if nat == 0 else "#6e7075", Lace="#e0b24a" if nat == 0 else "#e6dfcc", Horse="#8a5433" if nat == 0 else "#5c3e2c")
    if kind == "dragoon": p.update(Coat="#2f5a3c" if nat == 0 else "#a3231f", Facing="#a92c2f" if nat == 0 else "#27356b", Trousers="#d9d2c0" if nat == 0 else "#6e7075", Lace="#ded8c8", Horse="#5e3c28" if nat == 0 else "#3f3029")
    if kind == "general": p.update(Lace="#d8a93e", Trousers="#e2dccb", Facing="#a92c2f" if nat == 0 else "#27356b", Horse="#cfcac0" if nat == 0 else "#8a5530", Plume="#b3262a", Hair="#4a3a2e" if nat else "#8d8a84")
    if kind == "aide": p.update(Coat="#3b5f9a" if nat == 0 else "#a3231f", Facing="#a92c2f" if nat == 0 else "#c9a03a", Lace="#d8a93e", Horse="#85552f")
    if kind == "farm": p.update(Coat="#847f70", Trousers="#9c9583", Wood="#9b8a74", Canvas="#b89a50", White="#d8ccae", Facing="#874a33")
    if kind == "tree": p.update(Coat="#4c6a2c", Wood="#5b4431")
    return p
_mats = {}
def mat(name, hexc):
    k = (name, hexc)
    if k in _mats: return _mats[k]
    m = bpy.data.materials.new(name + "_" + hexc[1:]); m.use_nodes = True
    t = m.node_tree; b = t.nodes["Principled BSDF"]
    col = srgb(hexc)
    n = t.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = 60 if name in ("Horse", "Leather", "Wood") else 24; n.inputs["Detail"].default_value = 6
    tc = t.nodes.new("ShaderNodeTexCoord"); t.links.new(tc.outputs["Object"], n.inputs["Vector"])
    r = t.nodes.new("ShaderNodeMapRange"); r.inputs["To Min"].default_value = .72; r.inputs["To Max"].default_value = 1.22; t.links.new(n.outputs[0], r.inputs["Value"])
    ao = t.nodes.new("ShaderNodeVertexColor"); ao.layer_name = "AO"
    mul = t.nodes.new("ShaderNodeMath"); mul.operation = "MULTIPLY"; t.links.new(r.outputs[0], mul.inputs[0]); t.links.new(ao.outputs[0], mul.inputs[1])
    vm = t.nodes.new("ShaderNodeVectorMath"); vm.operation = "SCALE"; vm.inputs[0].default_value = col; t.links.new(mul.outputs[0], vm.inputs["Scale"])
    t.links.new(vm.outputs[0], b.inputs["Base Color"])
    metal = name in ("Steel", "Brass"); b.inputs["Metallic"].default_value = .9 if metal else 0
    b.inputs["Roughness"].default_value = {"Steel": .32, "Brass": .3, "Black": .55, "Boot": .4, "Skin": .55, "Horse": .66, "Leather": .5, "Wood": .45}.get(name, .88)
    if name in ("Coat", "Trousers", "Facing", "White", "Canvas", "Plume", "Hair"):
        w = t.nodes.new("ShaderNodeTexNoise"); w.inputs["Scale"].default_value = 420 if name != "Hair" else 160; t.links.new(tc.outputs["Object"], w.inputs["Vector"])
        bp = t.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = .25; bp.inputs["Distance"].default_value = .004; t.links.new(w.outputs[0], bp.inputs["Height"]); t.links.new(bp.outputs[0], b.inputs["Normal"])
    _mats[k] = m; return m
def bl(v): return (v[0], -v[2], v[1])
def ambient(vs, fs, parts):
    """soft shadow per vertex, from the body and hat but not the moving limbs"""
    from mathutils.bvhtree import BVHTree
    still = [f for f, p in zip(fs, parts) if p in (0, 1, 2, 6, 7, 20, 21, 22, 23, 24, 25, 26)]
    if not still: return np.ones(len(vs))
    t = BVHTree.FromPolygons([bl(v) for v in vs], still)
    N = np.zeros((len(vs), 3)); P = np.array([bl(v) for v in vs])
    for f in fs:
        a, b, c = P[f[0]], P[f[1]], P[f[2]]; n = np.cross(b - a, c - a)
        for i in f: N[i] += n
    rng = np.random.default_rng(1); D = rng.normal(size=(20, 3)); D /= np.linalg.norm(D, axis=1)[:, None]
    out = np.ones(len(vs))
    for i in range(len(vs)):
        n = unit(N[i]); hit = 0; tot = 0
        o = P[i] + n * .006
        for d in D:
            k = d.dot(n)
            if k < 0: d = -d; k = -k
            w = k * (1.25 if d[2] > 0 else .6); tot += w
            if t.ray_cast(Vector(o), Vector(d), .28)[0] is not None: hit += w
        out[i] = 1 - .72 * hit / tot
    return out
def mesh_obj(name, vs, fs, pal, cols, coll, ao=None, pals=None, smooth=True):
    me = bpy.data.meshes.new(name); me.from_pydata([bl(v) for v in vs], [], fs)
    used = sorted(set(pal))
    for k in used: me.materials.append(mat(PAL_NAMES[k], cols[PAL_NAMES[k]]))
    for poly, k in zip(me.polygons, pal): poly.material_index = used.index(k)
    if ao is not None:
        a = me.color_attributes.new("AO", "FLOAT_COLOR", "POINT")
        for i, x in enumerate(ao): a.data[i].color = (x, x, x, 1)
    me.validate(); me.update()
    if smooth: me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(48))
    ob = bpy.data.objects.new(name, me); coll.objects.link(ob); return ob
def fix_normals(m):
    """turn every closed piece the right way out"""
    bm = bmesh.new(); vs = [bm.verts.new(v) for v in m.v]
    for i, f in enumerate(m.f):
        try: q = bm.faces.new([vs[k] for k in f]); q.material_index = 0; q.index = i
        except ValueError: pass
    ly = bm.faces.layers.int.new("i"); bm.faces.ensure_lookup_table()
    faces = {}
    k = 0; seen = set()
    for i, f in enumerate(m.f):
        key = frozenset(f)
        if key in seen: continue
        seen.add(key); bm.faces[k][ly] = i; k += 1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for q in bm.faces: m.f[q[ly]] = [v.index for v in q.verts] if False else [vs.index(v) for v in q.verts] if len(vs) < 0 else [v.index for v in q.verts]
    bm.free()
def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True); _mats.clear()
def stage(cam, look, size=(1600, 900), lens=50, samples=40, ground="#8f8a7c", sky="#b9c3cc"):
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = samples; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4
    sc.cycles.use_adaptive_sampling = True; sc.cycles.adaptive_threshold = .04; sc.render.threads_mode = "FIXED"; sc.render.threads = 2
    sc.render.resolution_x, sc.render.resolution_y = size; sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"; sc.view_settings.exposure = .25
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (*srgb(sky), 1); w.node_tree.nodes["Background"].inputs[1].default_value = .75
    def light(loc, e, s, c, tgt):
        l = bpy.data.lights.new("l", "AREA"); l.energy = e; l.size = s; l.color = srgb(c); o = bpy.data.objects.new("l", l); o.location = loc
        o.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(o)
    L = Vector(look); d = (Vector(cam) - L); k = d.length
    s = Vector((-d.y, d.x, 0)).normalized()
    light(L + d * .7 - s * k * .7 + Vector((0, 0, k * .75)), 62 * k * k, k * .22, "#fff0d6", L)
    light(L - d * .7 + s * k * .6 + Vector((0, 0, k * .6)), 55 * k * k, k * .25, "#cfe0ff", L)
    me = bpy.data.meshes.new("g"); r = 400; me.from_pydata([(-r, -r, 0), (r, -r, 0), (r, r, 0), (-r, r, 0)], [], [(0, 1, 2, 3)]); me.materials.append(mat("Ground", ground))
    a = me.color_attributes.new("AO", "FLOAT_COLOR", "POINT")
    for x in a.data: x.color = (1, 1, 1, 1)
    sc.collection.objects.link(bpy.data.objects.new("g", me))
    c = bpy.data.cameras.new("c"); c.lens = lens; o = bpy.data.objects.new("c", c); o.location = cam; o.rotation_euler = (L - Vector(cam)).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(o); sc.camera = o
def shoot(path):
    sc = bpy.context.scene; sc.render.filepath = path; sc.render.image_settings.file_format = "JPEG" ; sc.render.image_settings.quality = 90; bpy.ops.render.render(write_still=True)
def put(m, name, kind, nat, pos=(0, 0, 0), turn=0.0, vs=None):
    fix_normals(m) if not getattr(m, "fixed", 0) else None; m.fixed = 1
    if not hasattr(m, "ao"): m.ao = ambient(m.v, m.f, m.part)
    ob = mesh_obj(name, vs if vs is not None else m.v, m.f, m.pal, palette(nat, kind), bpy.context.scene.collection, m.ao)
    ob.location = pos; ob.rotation_euler = (0, 0, turn); return ob
