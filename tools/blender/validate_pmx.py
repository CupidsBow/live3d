import bpy

path = r"D:\live3d\assets\models\tda-miku-append\Tda式初音ミク・アペンド_Ver1.10.pmx"
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
try:
    bpy.ops.mmd_tools.import_model(filepath=path, scale=1.0, types={"MESH", "ARMATURE", "PHYSICS", "MORPHS"})
except Exception as e:
    print("IMPORT_ERROR", repr(e))
    raise

objs = list(bpy.context.scene.objects)
print("OBJECTS", len(objs), [(o.name, o.type) for o in objs][:12])

arms = [o for o in objs if o.type == 'ARMATURE']
if arms:
    print("BONES", len(arms[0].data.bones))

meshes = [o for o in objs if o.type == 'MESH']
for m in meshes[:3]:
    sk = len(m.data.shape_keys.key_blocks) if m.data.shape_keys else 0
    print("MESH", m.name, "verts", len(m.data.vertices), "materials", len(m.data.materials), "shapekeys", sk)

print("VALIDATE_OK")
