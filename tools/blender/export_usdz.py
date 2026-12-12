import bpy

scene = bpy.context.scene
scene.frame_start = 1
scene.frame_end = 300
scene.render.fps = 30

out = r"D:\live3d\app\Live3D\Resources\Character.usdz"
bpy.ops.wm.usd_export(
    filepath=out,
    selected_objects_only=False,
    visible_objects_only=True,
    export_animation=True,
    export_armatures=True,
    only_deform_bones=False,
    export_shapekeys=True,
    export_meshes=True,
    export_materials=True,
    export_textures=True,
    export_textures_mode='NEW',
    usdz_downscale_size='KEEP',
    generate_preview_surface=True,
    convert_orientation=True,
    export_lights=False,
    export_cameras=False,
    allow_unicode=True,
)
print("USDZ_DONE", out)
