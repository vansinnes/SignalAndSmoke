"""Oil portraits of the generals and rulers: heads sculpted from soft shapes, the game's own coats, painted over.
python3 portraits.py fr 0 1 2   or   python3 portraits.py all"""
import sys, os, math, numpy as np, cv2; sys.path.insert(0, "../models")
from studio import *; import studio, people as P, nations as N
from skimage.measure import marching_cubes
from scipy import ndimage as nd
OUT = "../../game/art/portraits/"; os.makedirs(OUT, exist_ok=True)
EXTRA = {  # the smaller states
 "dk": dict(Coat="#a8262b", Facing="#e0c94a", Trousers="#dcd8cc", Lace="#d8a93e"), "pt": dict(Coat="#23345f", Facing="#b2322f", Trousers="#dcd8cc", Lace="#d8a93e"),
 "na": dict(Coat="#dcd6c6", Facing="#3f6ea5", Trousers="#dcd6c6", Lace="#d8a93e"), "ot": dict(Coat="#7a2430", Facing="#2f5a46", Trousers="#c9b27a", Lace="#d8a93e"), "ch": dict(Coat="#2f3f38", Facing="#a92c2f", Trousers="#8a8c8e", Lace="#cfd0d2")}
def cols(nat):
    p = dict(BASE); 
    if nat in EXTRA: p.update(N.BASE); p.update(EXTRA[nat])
    elif nat == "fr": p.update(palette(0, "general"))
    else: p.update(N.colours(nat, "general"))
    p["Coat"] = {"gb": "#7d1c19", "dk": "#83201f"}.get(nat, p["Coat"]); p["Lace"] = "#cf9f35" if p["Lace"] != "#cfd0d2" else "#c4c6c9"; return p
# ------------------------------------------------ soft shapes
def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def smax(a, b, k): return -smin(-a, -b, k)
def ell(p, c, r): q = (p - np.array(c)) / np.array(r); l = np.linalg.norm(q, axis=-1); return (l - 1) * min(r) * (.6 + .4 * np.clip(l, 0, 1))
def cap(p, a, b, ra, rb=None):
    a, b = np.array(a, float), np.array(b, float); rb = ra if rb is None else rb; ab = b - a; t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)
def grid(lo, hi, h): ax = [np.arange(l, u, h) for l, u in zip(lo, hi)]; return np.stack(np.meshgrid(*ax, indexing="ij"), -1), np.array(lo)
def surf(d, lo, h): v, f, _, _ = marching_cubes(d.astype(np.float32), 0, spacing=(h, h, h)); return v + lo, f[:, ::-1]
def man(seed, age=None, **k):
    r = np.random.default_rng(seed); g = dict(age=r.uniform(.15, .95) if age is None else age, jaw=r.uniform(-.03, .045), chin=r.uniform(-.02, .035), nose=r.uniform(-.02, .05), nw=r.uniform(-.008, .014), fat=r.uniform(-.03, .06), brow=r.uniform(-.01, .02), long=r.uniform(-.03, .05),
        hair=int(r.integers(0, 4)), whisk=int(r.integers(0, 3)), mo=int(r.random() < .22), hat=int(r.random() < .30), tone=r.uniform(-1, 1), hue=int(r.integers(0, 4)), sash=int(r.random() < .5), turn=r.choice([-1, 1]) * r.uniform(.28, .55), stars=int(r.integers(1, 4)))
    if g["age"] > .7 and r.random() < .6: g["hair"] = 3
    g.update(k); return g
def head_mesh(g, H=.0125):
    p, lo = grid((-.52, -.55, -.62), (.52, 1.12, .66), H); a, f = g["age"], g["fat"]; m = p.copy(); m[..., 0] = np.abs(m[..., 0]); L = g["long"]
    d = ell(p, (0, .62, -.06), (.345, .37, .43)); d = smin(d, ell(p, (0, .30, .09), (.265 + f * .5, .43, .295)), .09)
    d = smin(d, ell(p, (0, .055 - L * .5, .10), (.205 + g["jaw"] + f * .6, .150, .225)), .10); d = smin(d, ell(p, (0, -.035 - L, .265 + g["chin"]), (.082, .070, .075)), .075)
    d = smin(d, ell(m, (.185 + f * .4, .315, .235), (.095, .085, .085)), .09)                                       # cheekbones
    d = smin(d, cap(m, (.03, .500, .362), (.185, .505, .300), .040 + g["brow"]), .055)
    d = smax(d, -ell(m, (.137, .428, .425), (.098, .066, .105)), .050)                                            # eye sockets
    n = g["nose"]; d = smin(d, cap(p, (0, .475, .365), (0, .305 - n * .3, .475 + n), .030 + g["nw"], .043 + g["nw"]), .040)
    d = smin(d, ell(p, (0, .280 - n * .5, .487 + n), (.050 + g["nw"], .043, .046)), .028); d = smin(d, ell(m, (.052 + g["nw"], .268, .435 + n * .6), (.032, .030, .040)), .022)
    d = smin(d, ell(p, (0, .145, .325), (.115, .080, .075)), .06)                                                 # around the mouth
    d = smin(d, cap(m, (.0, .147, .395), (.088, .118, .352), .0195, .006), .016); d = smin(d, cap(m, (.0, .096, .387), (.072, .112, .356), .0240, .007), .018)
    d = smax(d, -cap(m, (0, .1205, .418), (.094, .1165, .362), .0062), .012)
    d = smax(d, -cap(m, (.088, .285, .405), (.140 + f * .3, .13, .335), .010 + .010 * a), .045)                       # lines from nose to mouth
    if a > .5: d = smin(d, ell(m, (.17 + f, .02, .16), (.075, .07, .09)), .10); d += .0035 * a * np.sin(p[..., 1] * 95) * np.clip((p[..., 1] - .60) * 12, 0, 1) * np.clip((.73 - p[..., 1]) * 12, 0, 1) * (p[..., 2] > .15)
    # eyelids: a shell round the eye, open along a slit
    e = np.array((.137, .428, .305)); s = np.linalg.norm(m - e, axis=-1); y = m[..., 1] - e[1]; x = m[..., 0] - e[0]
    slit = np.maximum(y - (.036 - .010 * a - 4.2 * x * x), -(y + .028 - 3.2 * x * x)); lid = np.maximum(s - .0935, -(s - .060)); d = smin(d, lid, .012); d = smax(d, -np.maximum(slit, s - .125), .006)
    ear = ell(m, (.352, .385, -.045), (.030, .115, .070)); ear = smax(ear, -ell(m, (.395, .400, -.030), (.030, .075, .042)), .02); d = smin(d, ear, .025)
    d = smin(d, cap(p, (0, -.70, -.12), (0, .10, -.11), .172 + f * .5), .045)
    v, fc = surf(d, lo, H); return v, fc
def hair_mesh(g, H=.0125):
    p, lo = grid((-.58, -.35, -.68), (.58, 1.22, .62), H); m = p.copy(); m[..., 0] = np.abs(m[..., 0]); st = g["hair"]; r = np.random.default_rng(int(g["tone"] * 1e4) + 20000)
    q = p + np.stack([.055 * np.sin(p[..., 1] * 7 + p[..., 2] * 5 + 1), .04 * np.sin(p[..., 0] * 9), .05 * np.sin(p[..., 1] * 6 + p[..., 0] * 7)], -1)
    lock = .5 * np.sin(q[..., 0] * 62 + 9 * np.sin(q[..., 2] * 7 + q[..., 1] * 4)) + .5 * np.sin(q[..., 0] * 31 + q[..., 1] * 24 + 6 * np.sin(q[..., 2] * 9)); no = nd.gaussian_filter(r.standard_normal(p.shape[:3]), 3) * 9
    thick = (.050, .070, .045, .062)[st]; d = ell(p, (0, .635, -.075), (.352 + thick, .375 + thick, .430 + thick)) - lock * .014 - no * .008
    line = (.70, .66, .80, .74)[st]                                                    # hairline: height in front, falling back to the ears
    front = p[..., 2] - .10; temple = np.clip((m[..., 0] - .12) / .22, 0, 1); cut = line - .05 * np.sin(p[..., 0] * 8 + g["tone"] * 5) * (st == 1) + (.10 * temple * (1 - temple) * 4 if st in (2, 3) else 0) - .34 * np.clip((.24 - p[..., 2]) / .42, 0, 1) - .22 * np.clip((-.02 - p[..., 2]) / .2, 0, 1)
    d = smax(d, cut - p[..., 1], .035)
    if st == 2: d = smax(d, -(ell(p, (0, 1.02, .10), (.20, .16, .36))), .05)                 # bald on top
    if st == 1:                                                                       # combed forward over the brow
        for k in range(7): a = (k - 3) * .085; d = smin(d, cap(p, (a * 1.1, .86, .26), (a * .9 + .03 * math.sin(k * 2.1), .635 - .03 * math.cos(k * 1.7), .395 - abs(a) * .35), .045, .010) - lock * .006, .03)
    if st == 3:                                                                       # old fashioned curls over the ears, and a queue
        for k in range(2): d = smin(d, cap(m, (.400, .43 - k * .11, -.17), (.395, .43 - k * .11, .05), .058) - lock * .008, .015)
        d = smin(d, cap(p, (0, .25, -.50), (0, -.30, -.40), .06), .05)
    w = g["whisk"]
    if w: d = smin(d, ell(m, (.283 + g["fat"] * .4, .30 - .06 * w, .085), (.045, .16 + .05 * w, .055 + .025 * w)) - lock * .010 - no * .006, .03)
    if g["mo"]:
        for q1, q2, r1, r2 in (((.0, .178, .425), (.075, .160, .400), .024, .024), ((.075, .160, .400), (.150, .170, .330), .024, .006)): d = np.minimum(d, cap(m, q1, q2, r1, r2) - lock * .004)
    d = np.minimum(d, cap(m, (.050, .508 + g["brow"], .412), (.195, .515 + g["brow"], .330), .0165, .008) - lock * .004)    # eyebrows
    return surf(d, lo, H)
SC = .262; UP = 1.560
def place(v, turn): v = v * SC; c, s = math.cos(turn), math.sin(turn); return np.stack([v[:, 0] * c + v[:, 2] * s, v[:, 1] + UP, (v[:, 0] * s - v[:, 2] * c)], 1) + np.array([0, 0, .006])
def bmesh_(name, v, f, mat_, turn=0, colour=None):
    w = place(v, turn); me = bpy.data.meshes.new(name); me.from_pydata([(a[0], -a[2], a[1]) for a in w], [], f.tolist()); me.materials.append(mat_)
    if colour is not None:
        a = me.color_attributes.new("C", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.concatenate([colour, np.ones((len(v), 1))], 1).astype(np.float32).ravel())
    me.shade_smooth(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o
def simple(name, rough=.5, sss=0, attr=1, hexc=None, metal=0):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    if attr: n = m.node_tree.nodes.new("ShaderNodeVertexColor"); n.layer_name = "C"; m.node_tree.links.new(n.outputs[0], b.inputs["Base Color"])
    else: b.inputs["Base Color"].default_value = (*srgb(hexc), 1)
    if sss: b.inputs["Subsurface Weight"].default_value = sss; b.inputs["Subsurface Radius"].default_value = (.012, .004, .002)
    return m
HAIR_ = ["#3a2618", "#6b4626", "#1f1712", "#8a6034"]; EYES = ["#4a3320", "#55708a", "#5a6a4a", "#3d5a78"]
def paint(nat, k, g, path):
    clean(); C = cols(nat); C["Horse"] = {"se": "#7fa6cc", "pr": "#d98a2c", "by": "#9db8d8"}.get(nat, "#888888"); studio.palette = lambda n, kind="line": C; a = g["age"]
    v, f = head_mesh(g); x, y, z = np.abs(v[:, 0]), v[:, 1], v[:, 2]; base = np.array(srgb("#d6a27e")) * (1 + g["tone"] * .10); 
    if nat in ("ot", "es", "pt", "na"): base = base * np.array([.90, .82, .74])
    c = np.tile(base, (len(v), 1)); red = np.array(srgb("#b9553f"))
    def mix(w, col): c[:] = c * (1 - w[:, None]) + np.array(col) * w[:, None]
    blob = lambda cx, cy, cz, r: np.exp(-((x - cx) ** 2 + (y - cy) ** 2 + (z - cz) ** 2) / r ** 2)
    mix(blob(.20, .27, .28, .10) * .42, red); mix(blob(0, .28, .49, .07) * .40, red); mix(blob(.36, .38, -.04, .1) * .35, red); mix(blob(.137, .43, .37, .075) * .30, srgb("#8a4f3c"))
    mix(np.clip(blob(0, .095, .39, .050) + blob(.05, .125, .385, .045), 0, 1) * (z > .335) * (y < .168) * (y > .062) * .80, srgb("#a24b40"))
    mix(np.clip(1 - np.abs(y - .02) / .17, 0, 1) * (z > .05) * .20, srgb("#7a6a5e"))                                   # shaved chin
    bmesh_("head", v, f, simple("skin", .52, .12), g["turn"], c)
    hc = np.array(srgb(HAIR_[g["hue"]])); hc = hc * (1 - np.clip(a * 1.5 - .75, 0, .85)) + np.array(srgb("#b9b2a6")) * np.clip(a * 1.5 - .75, 0, .85)
    if not g["hat"] or 1:
        hv, hf = hair_mesh(g); n = np.sin(hv[:, 0] * 90 + hv[:, 1] * 40 + 5 * np.sin(hv[:, 2] * 12)); bmesh_("hair", hv, hf, simple("hair", .62), g["turn"], np.clip(hc[None] * (1 + .30 * n[:, None]), 0, 1))
    p, lo = grid((-.1, -.1, -.1), (.1, .1, .1), .008); ev, ef = surf(np.linalg.norm(p, axis=-1) - .0835, lo, .008)
    for sx in (-1, 1):
        look = np.array([-math.sin(g["turn"]) * .55, -.04, 1.0]); look /= np.linalg.norm(look); ang = ev @ look / np.linalg.norm(ev, axis=1)
        ec = np.tile(np.array(srgb("#cfc4b4")), (len(ev), 1)); ec[ang > math.cos(.47)] = srgb(EYES[g["hue"]]); ec[ang > math.cos(.22)] = (.004, .004, .004)
        bmesh_("eye", ev + np.array((sx * .137, .428, .305)), ef, simple("eye", .08), g["turn"], ec)
    m = Model(0)
    # chest, sloping shoulders and arms in one piece; braid and buttons are laid on its front
    q, lo = grid((-.36, .92, -.24), (.36, 1.56, .26), .008); n_ = q.copy(); n_[..., 0] = np.abs(n_[..., 0]); wd = 1 + g["fat"] * 1.2
    b = ell(q, (0, 1.20, .0), (.178 * wd, .30, .125 * wd)); b = smin(b, ell(q, (0, 1.33, .030), (.155 * wd, .13, .100 * wd)), .05); b = smin(b, cap(n_, (0, 1.408, -.026), (.176, 1.362, -.022), .058, .062), .05); b = smin(b, cap(n_, (.196, 1.350, -.022), (.254, 1.08, -.005), .063, .054), .02); b = smin(b, cap(q, (0, 1.36, -.012), (0, 1.425, -.012), .080), .02)
    b += .0030 * np.sin(q[..., 1] * 70 + 18 * n_[..., 0]) * np.clip((n_[..., 0] - .17) * 16, 0, 1)
    bv, bf = surf(b, lo, .008); me = bpy.data.meshes.new("coat"); me.from_pydata([(a_[0], -a_[2], a_[1]) for a_ in bv], [], bf.tolist()); me.materials.append(mat("Coat", C["Coat"])); aa = me.color_attributes.new("AO", "FLOAT_COLOR", "POINT"); aa.data.foreach_set("color", np.ones(len(bv) * 4, np.float32)); me.shade_smooth(); bpy.context.scene.collection.objects.link(bpy.data.objects.new("coat", me))
    hit = np.where((b < 0).any(-1), b.shape[2] - 1 - np.argmax((b < 0)[:, :, ::-1], -1), 0) * .008 + lo[2]; hit = nd.gaussian_filter(hit, 1.5)
    def F(x_, y_, o_=.004): i_, j_ = (x_ - lo[0]) / .008, (y_ - lo[1]) / .008; return V(x_, y_, -(float(nd.map_coordinates(hit, [[i_], [j_]], order=1)[0]) + o_))
    top = lambda x_: float(lo[1] + .008 * max(np.nonzero(b[int((x_ - lo[0]) / .008), :, int((-.02 - lo[2]) / .008)] < 0)[0]))
    col_ = Surface([(1.43, .086, .088, .012), (1.49, .079, .084, .010), (1.555, .077, .084, .006)])
    m.stack(0, FACING, [(1.405, .090, .094, .012), (1.49, .079, .084, .010), (1.552, .077, .084, .006)], n=30, sub=3, caps=(0, 0))
    m.stack(0, WHITE, [(1.49, .072, .078, .006), (1.552, .071, .078, .003), (1.578, .066, .074, .003)], n=30, sub=3, caps=(0, 0))
    for yy in (1.440, 1.545): m.tube(0, LACE, [col_.at(yy, a_, .003) for a_ in range(-180, 181, 12)], .0032, n=6)
    for k_ in range(-170, 171, 13):
        m.tube(0, LACE, [col_.at(1.468, k_, .003), col_.at(1.500, k_ + 5, .005), col_.at(1.535, k_ + 1, .003)], .0030, n=5); m.ball(0, LACE, col_.at(1.500, k_ - 3, .003), (.006, .008, .004), n=8)
    for sx in (-1, 1):
        m.tube(0, LACE, [F(sx * (.016 + .055 * t_ ** 1.4), 1.00 + .41 * t_, .004) for t_ in np.linspace(0, 1, 12)], .0045, n=6); m.tube(0, FACING, [F(sx * (.007 + .052 * t_ ** 1.4), 1.00 + .41 * t_, .003) for t_ in np.linspace(0, 1, 12)], .0040, n=6)
        for i in range(7): t_ = i / 6.5; m.ball(0, BRASS, F(sx * (.040 + .062 * t_ ** 1.2), 1.03 + .36 * t_, .004), (.0095, .0095, .005), n=10)
        for i in range(9):                                                               # oak leaves down the breast
            t_ = i / 8; m.ball(0, LACE, F(sx * (.027 + .062 * t_ ** 1.4), 1.02 + .38 * t_, .003), (.0085, .0050, .0028), n=8)
        # epaulettes: a strap, a crescent and a fall of bullion
        ys = [top(sx * (.092 + .125 * q_)) + .007 for q_ in np.linspace(0, 1, 6)]; ey = ys[-1] - .004; sh = lambda t_, w_: V(sx * (.092 + .125 * t_), np.interp(t_, np.linspace(0, 1, 6), ys), .018 + w_)
        m.sheet(0, LACE, [[sh(t_, w_) for w_ in (-.026, 0, .026)] for t_ in np.linspace(0, 1, 6)], .010); m.ball(0, LACE, V(sx * .226, ey, .018), (.040, .015, .046), n=16, n1=8); m.tube(0, LACE, [V(sx * (.222 + .046 * cos(a_)), ey - .002, .018 + .052 * sin(a_)) for a_ in np.linspace(-2.4, 2.4, 16)], .0085, n=7)
        for k_ in range(19): a_ = -2.3 + 4.6 * k_ / 18; o_ = V(sx * (.222 + .046 * cos(a_)), ey - .006, .018 + .052 * sin(a_)); m.tube(0, LACE, [o_, o_ + V(sx * .010 * cos(a_), -.030, .008 * sin(a_)), o_ + V(sx * .012 * cos(a_), -.062, .010 * sin(a_))], .0055, n=5, sub=1)
    if g["sash"]:
        rows = []
        for t_ in np.linspace(0, 1, 18):
            cx_, cy_ = -.105 + .27 * t_, 1.445 - .50 * t_; rows.append([F(cx_ + w_ * .60, cy_ + w_ * .55, .007 + .004 * math.cos(w_ * 60)) for w_ in (-.042, -.021, 0, .021, .042)])
        m.sheet(0, PLUME if nat not in ("se", "pr", "by") else HORSE, rows, .005)
    for s_ in range(g["stars"]):
        o_ = F(.118 - .012 * (s_ == 1), 1.275 - .058 * s_, .010 if not g["sash"] else .016); big_ = .024 if s_ == 0 else .016
        for t_ in range(16): e_ = V(math.cos(t_ * math.pi / 8), math.sin(t_ * math.pi / 8), 0) * big_ * (1 if t_ % 2 == 0 else .62); m.tube(0, STEEL if s_ % 2 == 0 else LACE, [o_, o_ + e_], .0030, n=5, sub=1)
        m.ball(0, LACE if s_ % 2 == 0 else PLUME, o_ + V(0, 0, -.003), (.008, .008, .005), n=10)
    if g["hat"]:
        m.xf = lambda w: np.array([(w[0]) * 1.22 * math.cos(-g["turn"]) + (w[2]) * 1.30 * math.sin(-g["turn"]), (w[1] - 1.70) * 1.35 + 1.768, -(w[0]) * 1.22 * math.sin(-g["turn"]) + w[2] * 1.30 * math.cos(-g["turn"])])
        if nat == "ot":
            m.stack(0, WHITE, [(1.640, .086, .100), (1.668, .108, .120), (1.710, .112, .124), (1.75, .088, .100)], n=24, sub=4, jitter=.03); m.stack(0, PLUME, [(1.73, .080, .088), (1.79, .062, .070), (1.81, .02, .02)], n=20, sub=3)
        else: P.bicorne(m, 0, gold=1)
        m.xf = None
    fix_normals(m); body = mesh_obj("body", m.v, m.f, m.pal, C, bpy.context.scene.collection, np.ones(len(m.v)))
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 40; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4; sc.render.threads_mode = "FIXED"; sc.render.threads = 2
    sc.render.resolution_x, sc.render.resolution_y = 400, 500; sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"; sc.view_settings.exposure = .1
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.10, .075, .055, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    def light(loc, e, s, col):
        l = bpy.data.lights.new("l", "AREA"); l.energy = e; l.size = s; l.color = srgb(col); o = bpy.data.objects.new("l", l); o.location = loc; o.rotation_euler = (Vector((0, 0, 1.6)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(o)
    sd = 1 if g["turn"] > 0 else -1
    light((sd * 1.3, 1.5, 2.6), 62, .8, "#ffe6c0"); light((-sd * 1.8, 1.2, 1.7), 7, 1.6, "#c9d6ea"); light((-sd * 1.0, -1.2, 2.3), 26, .6, "#ffd9a8")
    wall = bpy.data.meshes.new("wall"); wall.from_pydata([(-3, -1.3, -1), (3, -1.3, -1), (3, -1.3, 4), (-3, -1.3, 4)], [], [(0, 1, 2, 3)]); wall.materials.append(simple("wall", .9, attr=0, hexc=["#4d3b2a", "#3f3a2e", "#4a2f26", "#37383a"][k % 4])); sc.collection.objects.link(bpy.data.objects.new("wall", wall))
    c_ = bpy.data.cameras.new("c"); c_.lens = 95; o = bpy.data.objects.new("c", c_); o.location = (0, 2.02, 1.60); o.rotation_euler = (Vector((0, 0, 1.525)) - o.location).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(o); sc.camera = o
    tmp = "/tmp/geo/p_raw.png"; sc.render.filepath = tmp; sc.render.image_settings.file_format = "PNG"; bpy.ops.render.render(write_still=True); oil(cv2.imread(tmp), path, k)
def oil(im, path, seed):
    """brush strokes that follow the forms, old varnish, a weave of canvas"""
    r = np.random.default_rng(seed); I = im.astype(np.float32); h, w = I.shape[:2]
    best = None; bv = None                                                             # smoothest neighbour wins: a Kuwahara filter with eight sectors
    for k in range(8):
        a = k * math.pi / 4; K = np.zeros((11, 11), np.float32); yy, xx = np.mgrid[-5:6, -5:6]; an = np.arctan2(yy, xx); dd = np.abs((an - a + math.pi) % (2 * math.pi) - math.pi); K[(dd < math.pi / 5) & (np.hypot(xx, yy) < 5.4)] = 1; K[5, 5] = 1; K /= K.sum()
        m = cv2.filter2D(I, -1, K); v = (cv2.filter2D(I * I, -1, K) - m * m).sum(-1)
        if best is None: best, bv = m, v
        else: s = v < bv; best = np.where(s[..., None], m, best); bv = np.minimum(v, bv)
    I = best * .72 + I * .28
    g = cv2.GaussianBlur(cv2.cvtColor(I.astype(np.uint8), cv2.COLOR_BGR2GRAY).astype(np.float32), (0, 0), 3); gx, gy = cv2.Sobel(g, 5, 1, 0), cv2.Sobel(g, 5, 0, 1); th = np.arctan2(gy, gx) + math.pi / 2; n = r.standard_normal((h, w)).astype(np.float32); st = np.zeros_like(n)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    for t in np.linspace(-6, 6, 9): st += cv2.remap(n, (xx + np.cos(th) * t).astype(np.float32), (yy + np.sin(th) * t).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    I *= (1 + st / 9 * .16)[..., None]; I *= (1 + .018 * np.sin(xx * 2.1) * np.sin(yy * 2.1))[..., None]
    q = np.hypot((xx / w - .5) * 1.5, (yy / h - .46) * 1.25); I *= np.clip(1.10 - q ** 2 * 1.0, .25, 1.1)[..., None]; I = I * np.array([.80, .97, 1.05]) + np.array([4, 8, 12])
    cv2.imwrite(path, cv2.resize(np.clip(I, 0, 255).astype(np.uint8), (240, 300), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_WEBP_QUALITY, 90])
NATS = ["fr", "gb", "at", "pr", "ru", "es", "se", "by", "dk", "pt", "na", "ot", "ch"]
def who(nat, k):
    s = NATS.index(nat) * 100 + k * 7 + 3; e = {}
    if nat == "ot": e = dict(hat=1, mo=1, whisk=2)
    if nat == "ru" and k % 2: e = dict(whisk=2)
    if nat == "fr" and k == 0: e = dict(hair=1, whisk=0, mo=0, age=.35, hat=0, fat=.02, hue=0, nose=.02)
    return man(s, **e)
if __name__ == "__main__":
    a = sys.argv[1:]; jobs = [(n, k) for n in NATS for k in range(6)] if a[0] == "all" else [(a[0], int(k)) for k in a[1:]]
    for n, k in jobs:
        if a[0] == "all" and os.path.exists(OUT + f"{n}_{k}.webp"): continue
        paint(n, k, who(n, k), OUT + f"{n}_{k}.webp"); print(n, k, flush=True)
