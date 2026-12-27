"""Builds signal_and_smoke_models.blend: one collection per model, one object per moving part."""
import os, sys; from studio import *; import people as P, horse as H, props as A, nations as N
GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game")
BLEND = os.path.join(GAME, "blender", "signal_and_smoke_models.blend")
ONLY = sys.argv[1:]   # names of models to add or remake in the existing .blend; nothing = build everything from scratch
if ONLY: bpy.ops.wm.open_mainfile(filepath=os.path.abspath(BLEND))
else: clean()
sc = bpy.context.scene
INF = ["line", "grenadier", "light", "reserve", "gunner", "officer", "signalman"]; CAV = ["hussar", "dragoon", "general", "aide"]
ROLE = {"officer": 1, "gunner": 2, "signalman": 3}
jobs = []
for n, s in enumerate(("fr",)):
    for i, k in enumerate(INF): jobs.append((f"{k}_{s}", k, n, lambda k=k, n=n: P.infantry(k, n, 0), (i * 1.6, n * 3, 0)))
    for i, k in enumerate(CAV): jobs.append((f"{k}_{s}", k, n, lambda k=k, n=n: H.mounted(k, n, 0), (13 + i * 2.6, n * 5, 0)))
    jobs.append((f"finial_{s}", "general", n, lambda n=n: A.finial(0, n), (-2.0 - n, 0, 0)))
jobs.append(("finial_gb", "general", 1, lambda: A.finial(0, 1), (-3.0, 0, 0)))
for r, (s, kinds) in enumerate(N.SPEC.items()):
    for i, k in enumerate(kinds):
        if s == "xx" and k in CAV or k in ("hussar", "dragoon"): jobs.append((f"{k}_{s}", k, s, lambda k=k, s=s: N.mounted(k, s, 0), (30 + i * 2.6, r * 5, 0)))
        else: jobs.append((f"{k}_{s}", k, s, lambda k=k, s=s: N.infantry(k, s, 0), (30 + i * 1.6, r * 5, 0)))
jobs += [("cannon", "gunner", 0, lambda: A.cannon(0), (2, 9, 0)), ("cannonball", "gunner", 0, lambda: A.cannonball(0), (4.2, 9, 0)), ("ball_pile", "gunner", 0, lambda: A.ball_pile(0), (5, 9, 0)), ("tower", "signalman", 0, lambda: A.tower(0), (9, 11, 0))]
jobs += [(f"tree_{k}", "tree", 0, lambda k=k: A.tree(k, 0), (15 + k * 6, 14, 0)) for k in range(3)]
jobs += [("fence", "farm", 0, lambda: A.fence(0), (2, 17, 0)), ("wall", "farm", 0, lambda: A.wall(0), (6.5, 17, 0)), ("haystack", "farm", 0, lambda: A.haystack(0), (12, 19, 0)), ("farmhouse", "farm", 0, lambda: A.farmhouse(0), (22, 24, 0))]
if ONLY:
    jobs = [j for j in jobs if j[0] in ONLY or j[0].split("_")[-1] in ONLY]
    ONLY = [j[0] for j in jobs]
    for c in [c for c in bpy.data.collections if c.name in ONLY or c.name.endswith("_co")]:
        for o in list(c.objects): bpy.data.objects.remove(o)
        bpy.data.collections.remove(c)
for name, kind, nat, make, at in jobs:
    m = make(); fix_normals(m); ao = ambient(m.v, m.f, m.part)
    coll = bpy.data.collections.new(name); sc.collection.children.link(coll)
    for part in sorted(set(m.part)):
        fi = [i for i, p in enumerate(m.part) if p == part]; used = sorted({v for i in fi for v in m.f[i]}); ix = {v: j for j, v in enumerate(used)}
        pn, piv = PARTS[part]
        ob = mesh_obj(f"{name}.{pn}", [m.v[v] - V(*piv) for v in used], [[ix[v] for v in m.f[i]] for i in fi], [m.pal[i] for i in fi], (palette(nat, kind) if type(nat) is int else N.colours("pr" if nat == "xx" else nat, kind)), coll, [ao[v] for v in used])
        ob["part"] = part; ob["pivot"] = [float(x) for x in piv]; ob.location = Vector(bl(piv)) + Vector(at)
        if name.startswith("tree"): ob.data.shade_smooth()
    coll["at"] = list(at)
    print(name, len(m.f), flush=True)
# colours for the game
out = ["class_name Palettes", "## Uniform colours (linear RGB). Made by blender/make_blend.py", "const NAMES := %s" % str(PAL_NAMES).replace("'", '"'), "const DATA := {"]
for kind in INF + CAV + ["tree", "farm"]:
    for s in ["fr"] + (list(N.COL) if kind not in ("tree", "farm") else []):
        p = palette(0, kind) if s == "fr" else N.colours(s, kind); out.append('\t"%s_%s": [%s],' % (kind, s, ", ".join("Vector3(%.4f, %.4f, %.4f)" % tuple(srgb(p[c])) for c in PAL_NAMES)))
open(os.path.join(GAME, "scripts", "palettes.gd"), "w").write("\n".join(out + ["}", ""]))
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(BLEND), compress=True)
