"""Exports the .blend to game/models without opening Blender's window."""
import bpy, os
B = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "blender")
bpy.ops.wm.open_mainfile(filepath=os.path.abspath(os.path.join(B, "signal_and_smoke_models.blend")))
exec(compile(open(os.path.join(B, "export_to_godot.py")).read(), "export_to_godot.py", "exec"), {"__name__": "__main__"})
