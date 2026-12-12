import bpy, os

scene = bpy.context.scene
scene.frame_set(1)  # 静止第一帧

out = r"D:\live3d\localtest\models\koishi.glb"
os.makedirs(os.path.dirname(out), exist_ok=True)

bpy.ops.export_scene.gltf(
    filepath=out,
    export_format='GLB',
    use_selection=False,
    export_animations=False,
    export_yup=True,
    export_apply=True,
)
print("GLTF_DONE", out)
