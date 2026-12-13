import bpy, os

scene = bpy.context.scene
scene.frame_set(1)  # 静止第一帧

# ── 删除 MMD 刚体网格（碰撞体，不是可见模型，会遮挡身体）──
for obj in list(bpy.data.objects):
    if obj.type != 'MESH':
        continue
    mats = obj.data.materials
    if mats and all(m and ('rigid' in m.name.lower()) for m in mats):
        bpy.data.objects.remove(obj, do_unlink=True)

rigid = bpy.data.objects.get('rigidbodies')
if rigid is not None:
    bpy.data.objects.remove(rigid, do_unlink=True)

# ── 材质：不透明为主，真正透明的单独 BLEND，全部双面 ──
TRANSPARENT_KEYWORDS = ['網', 'タイツ', '涙', 'コード', 'コード先', 'モーフ', 'ハイライト']

for mat in bpy.data.materials:
    if not mat.use_nodes:
        continue
    nt = mat.node_tree
    bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is None:
        continue
    name = mat.name
    if any(k in name for k in TRANSPARENT_KEYWORDS):
        mat.blend_method = 'BLEND'
    else:
        mat.blend_method = 'OPAQUE'
        for link in list(nt.links):
            if link.to_socket == bsdf.inputs['Alpha']:
                nt.links.remove(link)
        bsdf.inputs['Alpha'].default_value = 1.0
    mat.use_backface_culling = False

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
