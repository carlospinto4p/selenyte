"""Makes the Blender file behind `model.glb`. `make_model.sh` runs it in Blender.

A figure 2 m tall that faces the front view (-Y), with a red nose that moves. It
has one arm, and a modifier makes the other. A camera and a light are there to
see that they are not exported.
"""

import sys

import bpy


def material(name, color):
    result = bpy.data.materials.new(name)
    result.use_nodes = True
    result.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = color
    return result


def box(name, size, location, paint):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
    result = bpy.context.object
    result.name = name
    result.scale = size
    bpy.ops.object.transform_apply(location=True, scale=True, rotation=True)
    result.data.materials.append(paint)
    return result


bpy.ops.wm.read_factory_settings(use_empty=True)
skin = material("Skin", (0.8, 0.6, 0.2, 1.0))
box("Body", (0.6, 0.4, 2.0), (0.0, 0.0, 1.0), skin)
arm = box("Arms", (0.2, 0.2, 0.8), (0.4, 0.0, 1.2), skin)
arm.modifiers.new("Mirror", "MIRROR")
nose = box(
    "Nose", (0.2, 0.2, 0.2), (0.0, -0.3, 1.6), material("Red", (1.0, 0.0, 0.0, 1.0))
)
for frame, height in [(1, 0.0), (13, 0.1), (25, 0.0)]:
    nose.location.z = height
    nose.keyframe_insert("location", frame=frame)
nose.animation_data.action.name = "Nod"
bpy.context.scene.frame_end = 25
bpy.ops.object.camera_add(location=(0.0, -5.0, 1.0))
bpy.ops.object.light_add(location=(0.0, -5.0, 5.0))
bpy.ops.wm.save_as_mainfile(filepath=sys.argv[sys.argv.index("--") + 1])
