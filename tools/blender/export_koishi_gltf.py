import bpy, os

scene = bpy.context.scene
scene.frame_set(1)  # 静止第一帧

# ── 修复材质：不透明为主，真正透明的单独 BLEND，全部双面 ──
# 透明部件（按材质名判断，Koishi 兔女郎：网袜/丝袜/眼泪/线带/半透明 morph）
TRANSPARENT_KEYWORDS = ['網', 'タイツ', '涙', 'コード', 'コード先', 'モーフ', 'ハイライト']

for mat in bpy.data.materials:
    if not mat.use_nodes:
        continue
    nt = mat.node_tree
    bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is None:
        continue

    name = mat.name
    is_transparent = any(k in name for k in TRANSPARENT_KEYWORDS)

    if is_transparent:
        mat.blend_method = 'BLEND'
    else:
        mat.blend_method = 'OPAQUE'
        # 断开 Alpha 输入，设回 1.0
        for link in list(nt.links):
            if link.to_socket == bsdf.inputs['Alpha']:
                nt.links.remove(link)
        bsdf.inputs['Alpha'].default_value = 1.0

    # 全部双面，避免头发/裙子/兔耳背面被剔除
    mat.use_backface_culling = False

bpy.ops.wm.save_as_mainfile(filepath=r"D:\live3d\work\koishi-usd.blend")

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
