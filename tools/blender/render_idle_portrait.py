import bpy, os, math
import mathutils

OUT = r"D:\live3d\app\Live3D\Resources\CharacterPreview.png"
os.makedirs(os.path.dirname(OUT), exist_ok=True)

scene = bpy.context.scene
scene.frame_set(1)  # 静止第一帧

# 正视相机：人物正前方、平视（高度 = 眼睛），看不到脚下地面点阵
cam_data = bpy.data.cameras.new("FrontCam")
cam = bpy.data.objects.new("FrontCam", cam_data)
scene.collection.objects.link(cam)
cam.location = (0.0, -30.0, 16.0)  # 前方 -Y，高度 z=16（人物眼睛附近）
look_dir = mathutils.Vector((0.0, 16.0, 0.0)) - mathutils.Vector((0.0, -30.0, 16.0))
cam.rotation_euler = look_dir.to_track_quat('-Z', 'Y').to_euler()
cam_data.lens = 65
scene.camera = cam

# 灯光
sun_data = bpy.data.lights.new("Sun", 'SUN'); sun_data.energy = 4.0
sun = bpy.data.objects.new("Sun", sun_data); scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(55), 0, math.radians(15))

fill_data = bpy.data.lights.new("Fill", 'AREA'); fill_data.energy = 1200; fill_data.size = 25
fill = bpy.data.objects.new("Fill", fill_data); scene.collection.objects.link(fill)
fill.location = (-18, -22, 16); fill.rotation_euler = (math.radians(65), 0, math.radians(-25))

rim_data = bpy.data.lights.new("Rim", 'AREA'); rim_data.energy = 1500; rim_data.size = 20
rim = bpy.data.objects.new("Rim", rim_data); scene.collection.objects.link(rim)
rim.location = (12, 18, 14); rim.rotation_euler = (math.radians(110), 0, math.radians(160))

# 纯黑背景
world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes.get("Background")
if bg:
    bg.inputs[0].default_value = (0.0, 0.0, 0.0, 1)
    bg.inputs[1].default_value = 1.0

scene.render.engine = 'BLENDER_EEVEE_NEXT'
scene.eevee.taa_render_samples = 32
scene.render.resolution_x = 1080
scene.render.resolution_y = 2346
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = OUT
scene.render.film_transparent = False
bpy.ops.render.render(write_still=True)
print("FRONT_IDLE_DONE", OUT)
