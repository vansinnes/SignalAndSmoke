"""Exports every model collection in the open .blend to ../models/*.glb for the game.
In Blender: Scripting tab, open this file, press Run. Then return to Godot.

Rules the game relies on
  * each object has a custom property "part" (which limb it is); keep it when you edit
  * material names start with a colour slot: Coat, Trousers, Facing, Brass, Skin ...
    The game picks the actual colour per army from scripts/palettes.gd
"""
import bpy, os, sys
SLOTS = ["Skin", "Coat", "Trousers", "Black", "Wood", "Steel", "Facing", "White", "Horse", "Brass", "Boot", "Hair", "Lace", "Plume", "Leather", "Canvas"]
DETAIL = [1.0, 0.30, 0.11, 0.045]   # share of triangles kept: close, medium, far, very far
OUT = os.path.join(os.path.dirname(bpy.data.filepath), "..", "models"); os.makedirs(OUT, exist_ok=True)
from mathutils import Vector
sc = bpy.context.scene
only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for coll in list(sc.collection.children):
    parts = [o for o in coll.objects if o.type == "MESH" and "part" in o]
    if not parts or (only and coll.name not in only): continue
    at = Vector(coll.get("at", (0, 0, 0))); made = []
    for lod, ratio in enumerate(DETAIL):
        pieces = []
        for src in parts:
            ob = src.copy(); ob.data = src.data.copy(); sc.collection.objects.link(ob)
            if ratio < 1:
                w = ob.modifiers.new("weld", "WELD"); w.merge_threshold = .0004
                d = ob.modifiers.new("less", "DECIMATE"); d.ratio = min(1, max(ratio, 24 / max(1, len(ob.data.polygons))))
            dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); ob.modifiers.clear(); ob.data = me
            slot = [SLOTS.index(m.name.split("_")[0].split(".")[0]) if m else 0 for m in me.materials] or [0]
            for l in list(me.uv_layers): me.uv_layers.remove(l)
            a = me.uv_layers.new(name="Slot"); b = me.uv_layers.new(name="Part"); part = float(src["part"])
            ao = me.color_attributes.get("AO")   # soft shadow, stored in the unused half of the first UV
            shade = [c.color[0] for c in ao.data] if ao and ao.domain == "POINT" else [1.0] * len(me.vertices)
            for p in me.polygons:
                for li in p.loop_indices: a.data[li].uv = (slot[min(p.material_index, len(slot) - 1)], 1 - shade[me.loops[li].vertex_index]); b.data[li].uv = (part, 0)
            if lod > 1: me.shade_smooth()
            for c in list(me.color_attributes): me.color_attributes.remove(c)
            me.materials.clear(); me.transform(src.matrix_world); me.transform(__import__("mathutils").Matrix.Translation(-at)); ob.matrix_world.identity(); pieces.append(ob)
        bpy.ops.object.select_all(action="DESELECT")
        for o in pieces: o.select_set(True)
        bpy.context.view_layer.objects.active = pieces[0]
        if len(pieces) > 1: bpy.ops.object.join()
        j = bpy.context.view_layer.objects.active; j.name = "L%d" % lod; j.data.name = "L%d" % lod; j.data.validate(); made.append(j)
    bpy.ops.object.select_all(action="DESELECT")
    for o in made: o.select_set(True)
    tris = [sum(len(p.vertices) - 2 for p in o.data.polygons) for o in made]
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, coll.name + ".glb"), use_selection=True, export_format="GLB", export_yup=True, export_materials="NONE", export_vertex_color="NONE", export_animations=False, export_extras=False)
    print("exported", coll.name, tris, flush=True)
    for o in made: bpy.data.objects.remove(o)
