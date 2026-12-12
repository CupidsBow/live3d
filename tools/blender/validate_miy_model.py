import bpy, glob, os, struct, mathutils

FOLDER = r"D:\live3d\work\miy-koishi"
VMD = r"D:\live3d\assets\motions\wavefile\wavefile_v2.vmd"

models = sorted(glob.glob(os.path.join(FOLDER, "*.pmx")))
print("PMX_FILES", [os.path.basename(m) for m in models])
path = models[0]
data = open(path, "rb").read()
print("HEADER", data[:4].decode("ascii", "replace"), struct.unpack("<f", data[4:8])[0], "size", len(data))

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
bpy.ops.mmd_tools.import_model(filepath=path, scale=1.0, types={"MESH", "ARMATURE", "PHYSICS", "MORPHS"})

objs = list(bpy.context.scene.objects)
print("OBJECTS", len(objs), [(o.name, o.type) for o in objs[:10]])
arms = [o for o in objs if o.type == 'ARMATURE']
if not arms:
    print("NO_ARMATURE"); raise SystemExit
arm = max(arms, key=lambda o: len(o.data.bones))
print("BONES", len(arm.data.bones))
print("BONE_NAMES", [b.name for b in arm.data.bones][:60])
meshes = [o for o in objs if o.type == 'MESH' and len(o.data.vertices) > 500]
for m in meshes[:3]:
    sk = len(m.data.shape_keys.key_blocks) if m.data.shape_keys else 0
    print("MESH", m.name, "verts", len(m.data.vertices), "materials", len(m.data.materials), "shapekeys", sk)
print("MATERIALS", len(bpy.data.materials))

# Try applying the WAVEFILE dance VMD
bpy.context.view_layer.objects.active = arm
for o in bpy.context.selected_objects: o.select_set(False)
arm.select_set(True)
try:
    bpy.ops.mmd_tools.import_vmd(filepath=VMD, scale=1.0, margin=0)
except Exception as e:
    print("VMD_ERROR", repr(e))
if arm.animation_data and arm.animation_data.action:
    a = arm.animation_data.action
    print("VMD_ACTION", a.name, "range", tuple(a.frame_range), "fcurves", len(a.fcurves))
    bone_paths = set(fc.data_path.split('"')[1] for fc in a.fcurves if '"' in fc.data_path)
    print("VMD_BONES", len(bone_paths), sorted(bone_paths)[:30])
else:
    print("NO_VMD_ACTION")

bb = []
for o in objs:
    if o.type == 'MESH':
        bb += [o.matrix_world @ mathutils.Vector(c) for c in o.bound_box]
if bb:
    print("BBOX", round(min(v.x for v in bb),2), round(max(v.x for v in bb),2),
          round(min(v.y for v in bb),2), round(max(v.y for v in bb),2),
          round(min(v.z for v in bb),2), round(max(v.z for v in bb),2))
print("VALIDATE_DONE")
