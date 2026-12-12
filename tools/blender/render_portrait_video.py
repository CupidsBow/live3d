import bpy, os, math

FRAME_DIR = r"D:\live3d\work\character_portrait_frames"
os.makedirs(FRAME_DIR, exist_ok=True)

scene = bpy.context.scene
scene.frame_start = 1
scene.frame_end = 150
scene.render.fps = 30

# 去掉脚踝 CRYPTON logo
alt_path = r"D:\live3d\assets\models\tda-miku-append\ロゴ違いテクスチャ\body00_MikuAp.tga"
alt = bpy.data.images.load(alt_path, check_existing=False)
for mat in bpy.data.materials:
    if not mat.use_nodes:
        continue
    for node in mat.node_tree.nodes:
        if node.type == 'TEX_IMAGE' and node.image and node.image.name.startswith("body00_MikuAp"):
            node.image = alt

# Camera
cam_data = bpy.data.cameras.new("PortraitCam")
cam = bpy.data.objects.new("PortraitCam", cam_data)
scene.collection.objects.link(cam)
cam.location = (0.0, -45.0, 10.0)
cam.rotation_euler = (math.radians(90), 0, 0)
cam_data.lens = 65
scene.camera = cam

# Lights
sun_data = bpy.data.lights.new("Sun", 'SUN'); sun_data.energy = 4.0
sun = bpy.data.objects.new("Sun", sun_data); scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(55), 0, math.radians(15))

fill_data = bpy.data.lights.new("Fill", 'AREA'); fill_data.energy = 1200; fill_data.size = 25
fill = bpy.data.objects.new("Fill", fill_data); scene.collection.objects.link(fill)
fill.location = (-18, -22, 16); fill.rotation_euler = (math.radians(65), 0, math.radians(-25))

rim_data = bpy.data.lights.new("Rim", 'AREA'); rim_data.energy = 1500; rim_data.size = 20
rim = bpy.data.objects.new("Rim", rim_data); scene.collection.objects.link(rim)
rim.location = (12, 18, 14); rim.rotation_euler = (math.radians(110), 0, math.radians(160))

# World
world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes.get("Background")
if bg:
    bg.inputs[0].default_value = (0.025, 0.045, 0.065, 1)
    bg.inputs[1].default_value = 1.0

scene.render.engine = 'BLENDER_EEVEE_NEXT'
scene.eevee.taa_render_samples = 16
scene.render.resolution_x = 1080
scene.render.resolution_y = 2346
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = os.path.join(FRAME_DIR, "frame_")
scene.render.film_transparent = False

bpy.ops.render.render(animation=True)
print("VIDEO_FRAMES_DONE", FRAME_DIR)
