import bpy, os, mathutils

MODEL = r"D:\live3d\assets\models\tda-miku-append\Tda式初音ミク・アペンド_Ver1.10.pmx"
VMD = r"D:\live3d\assets\_incoming\vmd-wavefile\wavefile_v2.vmd"
OUT = r"D:\live3d\work\miku-dance.blend"
os.makedirs(os.path.dirname(OUT), exist_ok=True)

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()

bpy.ops.mmd_tools.import_model(filepath=MODEL, scale=1.0, types={"MESH", "ARMATURE", "PHYSICS", "MORPHS"})

arms = [o for o in bpy.context.scene.objects if o.type == 'ARMATURE']
arm = max(arms, key=lambda o: len(o.data.bones))
bpy.context.view_layer.objects.active = arm
for o in bpy.context.selected_objects:
    o.select_set(False)
arm.select_set(True)

bpy.ops.mmd_tools.import_vmd(filepath=VMD, scale=1.0, margin=0)

act = arm.animation_data.action if arm.animation_data else None
print("ACTION", act.name if act else None)
if act:
    fs, fe = act.frame_range
    print("FRAME_RANGE", fs, fe, "FCURVES", len(act.fcurves))
    bpy.context.scene.frame_start = int(fs)
    bpy.context.scene.frame_end = int(fe)

bpy.context.scene.render.fps = 30
bpy.context.scene.frame_set(int(bpy.context.scene.frame_start))

bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=OUT)
print("SAVED", OUT)

for o in bpy.context.scene.objects:
    if o.type == 'MESH' and len(o.data.vertices) > 1000:
        bb = [o.matrix_world @ mathutils.Vector(c) for c in o.bound_box]
        xs = [v.x for v in bb]; ys = [v.y for v in bb]; zs = [v.z for v in bb]
        print("BBOX", o.name, round(min(xs),3), round(max(xs),3), round(min(ys),3), round(max(ys),3), round(min(zs),3), round(max(zs),3))
print("DONE")
