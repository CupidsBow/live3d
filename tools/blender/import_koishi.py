import bpy, glob, os

FOLDER = r"D:\live3d\work\miy-koishi"
VMD = r"D:\live3d\assets\motions\wavefile\wavefile_v2.vmd"
OUT = r"D:\live3d\work\koishi-dance.blend"

models = [m for m in glob.glob(os.path.join(FOLDER, "*.pmx")) if "(" not in os.path.basename(m)]
path = models[0]
print("USING", os.path.basename(path))

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
bpy.ops.mmd_tools.import_model(filepath=path, scale=1.0, types={"MESH", "ARMATURE", "PHYSICS", "MORPHS"})
arms = [o for o in bpy.context.scene.objects if o.type == 'ARMATURE']
arm = max(arms, key=lambda o: len(o.data.bones))
bpy.context.view_layer.objects.active = arm
for o in bpy.context.selected_objects: o.select_set(False)
arm.select_set(True)
bpy.ops.mmd_tools.import_vmd(filepath=VMD, scale=1.0, margin=0)
scene = bpy.context.scene
scene.frame_start = 1
scene.frame_end = 150
scene.render.fps = 30
scene.frame_set(1)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=OUT)
print("SAVED", OUT)

for mat in bpy.data.materials:
    if not mat.use_nodes: continue
    imgs = [n.image.name for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image]
    if imgs:
        print("MAT", repr(mat.name), imgs)
print("IMAGES", [i.name for i in bpy.data.images if i.name!='Render Result'])
print("DONE")
