import bpy, os, math
import mathutils

PMX = r"C:\Users\11439\Downloads\猫猫葱\miku.pmx"
OUT = r"D:\live3d\app\Live3D\Resources\CharacterPreview.png"

# 清空
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
for c in list(bpy.data.meshes): bpy.data.meshes.remove(c)
for c in list(bpy.data.materials): bpy.data.materials.remove(c)
for c in list(bpy.data.armatures): bpy.data.armatures.remove(c)
for c in list(bpy.data.images): bpy.data.images.remove(c)

bpy.ops.mmd_tools.import_model(
    filepath=PMX, scale=1.0,
    types={"MESH", "ARMATURE", "PHYSICS", "MORPHS"})

# 找主 mesh 的包围盒，确定人物朝向和高度
scene = bpy.context.scene
import mathutils as mu
objs = [o for o in scene.objects if o.type == 'MESH' and len(o.data.vertices) > 500]
box_min = mu.Vector((1e9,1e9,1e9)); box_max = mu.Vector((-1e9,-1e9,-1e9))
for o in objs:
    for v in o.bound_box:
        w = o.matrix_world @ mu.Vector(v)
        box_min.x = min(box_min.x, w.x); box_min.y = min(box_min.y, w.y); box_min.z = min(box_min.z, w.z)
        box_max.x = max(box_max.x, w.x); box_max.y = max(box_max.y, w.y); box_max.z = max(box_max.z, w.z)
cx = (box_min.x + box_max.x)/2
cy = (box_min.y + box_max.y)/2
cz = (box_min.z + box_max.z)/2
height = box_max.z - box_min.z
print("BBOX", round(box_min.x,2), round(box_max.x,2), round(box_min.y,2), round(box_max.y,2), round(box_min.z,2), round(box_max.z,2))

# 正视相机：从 -Y 方向（MMD 模型通常朝 -Y），高度 = 人物眼睛（约 82% 高度）
eye_y = box_max.z - height * 0.18  # 面部高度（Z-up，z 是高度）
cam_data = bpy.data.cameras.new("FrontCam")
cam = bpy.data.objects.new("FrontCam", cam_data)
scene.collection.objects.link(cam)
cam.location = (cx, box_min.y - 40, eye_y)
look = mu.Vector((cx, cy, eye_y))
dirv = look - cam.location
cam.rotation_euler = dirv.to_track_quat('-Z', 'Y').to_euler()
cam_data.lens = 65
scene.camera = cam

# 灯光
sun_data = bpy.data.lights.new("Sun", 'SUN'); sun_data.energy = 4.0
sun = bpy.data.objects.new("Sun", sun_data); scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(55), 0, math.radians(15))
fill_data = bpy.data.lights.new("Fill", 'AREA'); fill_data.energy = 1200; fill_data.size = 25
fill = bpy.data.objects.new("Fill", fill_data); scene.collection.objects.link(fill)
fill.location = (-18, -22, 16); fill.rotation_euler = (math.radians(65), 0, math.radians(-25))

# 黑背景
world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes.get("Background")
if bg:
    bg.inputs[0].default_value = (0,0,0,1)

scene.render.engine = 'BLENDER_EEVEE_NEXT'
scene.eevee.taa_render_samples = 32
scene.render.resolution_x = 1080
scene.render.resolution_y = 2346
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print("MAMAMA_PORTRAIT_DONE", OUT)
