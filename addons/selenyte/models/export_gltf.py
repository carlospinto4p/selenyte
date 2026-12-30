"""Exports the open Blender file as glTF. `blend_to_gltf.sh` runs it in Blender."""

import sys

import bpy

output = sys.argv[sys.argv.index("--") + 1]
bpy.ops.export_scene.gltf(
    filepath=output,
    export_format="GLB",
    # Modifiers become real geometry. A mesh with shape keys loses them.
    export_apply=True,
    export_cameras=False,
    export_lights=False,
)
