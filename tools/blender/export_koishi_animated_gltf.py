import bpy

scene = bpy.context.scene
scene.frame_start = 0
scene.frame_end = 4935
scene.render.fps = 30

# 删除 MMD 刚体网格
for obj in list(bpy.data.objects):
    if obj.type == 'MESH':
        mats = obj.data.materials
        if mats and all(m and 'rigid' in m.name.lower() for m in mats):
            bpy.data.objects.remove(obj, do_unlink=True)
rigid = bpy.data.objects.get('rigidbodies')
if rigid is not None:
    bpy.data.objects.remove(rigid, do_unlink=True)

# 找 armature，清掉旧动作
arm = max((o for o in bpy.context.scene.objects if o.type == 'ARMATURE'),
          key=lambda o: len(o.data.bones))
if arm.animation_data:
    arm.animation_data.action = None
for a in list(bpy.data.actions):
    bpy.data.actions.remove(a)

# 导入转换后的 VMD 动作
bpy.context.view_layer.objects.active = arm
for o in bpy.context.selected_objects: o.select_set(False)
arm.select_set(True)
bpy.ops.mmd_tools.import_vmd(filepath=r"D:\live3d\work\yoursmile_converted.vmd", scale=1.0, margin=0)

# 材质：不透明为主，透明单独 BLEND，双面
TRANSPARENT = ['網', 'タイツ', '涙', 'コード', 'コード先', 'モーフ', 'ハイライト']
for mat in bpy.data.materials:
    if not mat.use_nodes: continue
    nt = mat.node_tree
    bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is None: continue
    if any(k in mat.name for k in TRANSPARENT):
        mat.blend_method = 'BLEND'
    else:
        mat.blend_method = 'OPAQUE'
        for link in list(nt.links):
            if link.to_socket == bsdf.inputs['Alpha']:
                nt.links.remove(link)
        bsdf.inputs['Alpha'].default_value = 1.0
    mat.use_backface_culling = False

# 导出带骨骼动画的 glb
bpy.ops.export_scene.gltf(
    filepath=r"D:\live3d\localtest\models\koishi_animated.glb",
    export_format='GLB',
    use_selection=False,
    export_animations=True,
    export_yup=True,
    export_apply=False,
)
print("ANIMATED_GLTF_DONE")
