import bpy, os, math

OUTDIR = r"D:\live3d\work\preview"
os.makedirs(OUTDIR, exist_ok=True)
scene = bpy.context.scene

cam_data = bpy.data.cameras.new("PreviewCam")
cam = bpy.data.objects.new("PreviewCam", cam_data)
scene.collection.objects.link(cam)
cam.location = (0.0, -38.0, 10.5)
cam.rotation_euler = (math.radians(90), 0, 0)
cam_data.lens = 50
scene.camera = cam

sun_data = bpy.data.lights.new("Sun", 'SUN'); sun_data.energy = 4.0
sun = bpy.data.objects.new("Sun", sun_data); scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(50), 0, math.radians(20))

area_data = bpy.data.lights.new("Fill", 'AREA'); area_data.energy = 800; area_data.size = 20
area = bpy.data.objects.new("Fill", area_data); scene.collection.objects.link(area)
area.location = (-15, -20, 15); area.rotation_euler = (math.radians(60), 0, math.radians(-30))

world = bpy.data.worlds.get("World") or bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes.get("Background")
if bg:
    bg.inputs[0].default_value = (0.04, 0.045, 0.06, 1)
    bg.inputs[1].default_value = 1.0

scene.render.resolution_x = 512
scene.render.resolution_y = 512
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.film_transparent = False
scene.render.fps = 30

engine = os.environ.get("PREVIEW_ENGINE", "BLENDER_EEVEE_NEXT")
scene.render.engine = engine
if engine == 'CYCLES':
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 16
    scene.cycles.use_denoising = True
elif engine == 'BLENDER_EEVEE_NEXT':
    scene.eevee.taa_render_samples = 16
elif engine == 'BLENDER_WORKBENCH':
    scene.display.shading.light = 'STUDIO'
    scene.display.shading.color_type = 'TEXTURE'
    scene.display.shading.show_shadows = True

for f in [1, 120, 300, 600]:
    scene.frame_set(f)
    scene.render.filepath = os.path.join(OUTDIR, f"frame_{f:04d}.png")
    bpy.ops.render.render(write_still=True)
    print("RENDERED", f)
print("RENDER_DONE")
