import bpy, os

# 模型清单：PMX 路径 → 输出 GLB
MODELS = [
    {
        'pmx': r"C:\Users\11439\Downloads\YYB miku_Bubbly Voyage\YYB miku_Bubbly Voyage.pmx",
        'out': r"D:\live3d\localtest\models\yyb-miku.glb",
    },
    {
        'pmx': r"C:\Users\11439\Downloads\REM's Hatsune Miku 10th\REM's Hatsune Miku 10th.pmx",
        'out': r"D:\live3d\localtest\models\rem-miku.glb",
    },
]

def clear_scene():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for coll in list(bpy.data.meshes): bpy.data.meshes.remove(coll)
    for coll in list(bpy.data.materials): bpy.data.materials.remove(coll)
    for coll in list(bpy.data.armatures): bpy.data.armatures.remove(coll)
    for coll in list(bpy.data.images): bpy.data.images.remove(coll)

def base_image(mat):
    """挑出主贴图：跳过 toon / spa / sphere / shadow / fx，取面积最大的。"""
    if not mat.use_nodes:
        return None
    candidates = []
    for node in mat.node_tree.nodes:
        if node.type == 'TEX_IMAGE' and node.image:
            name = node.image.name.lower()
            if any(k in name for k in ['toon', 'spa', 'sphere', 'shadow', 'fx']):
                continue
            if name.endswith('.sph'):
                continue
            candidates.append(node.image)
    if not candidates:
        return None
    return max(candidates, key=lambda img: img.size[0] * img.size[1])

def fix_materials():
    for mat in bpy.data.materials:
        img = base_image(mat)
        if img is None:
            continue
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        out = nt.nodes.new('ShaderNodeOutputMaterial'); out.location = (300, 0)
        bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled'); bsdf.location = (0, 0)
        bsdf.inputs['Roughness'].default_value = 0.65
        bsdf.inputs['Metallic'].default_value = 0.0
        tex = nt.nodes.new('ShaderNodeTexImage'); tex.location = (-350, 0)
        tex.image = img
        nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
        nt.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])
        # 默认不透明 + 双面（透明部件后续再细化）
        mat.blend_method = 'OPAQUE'
        mat.use_backface_culling = False

for spec in MODELS:
    print('=== 处理', os.path.basename(spec['pmx']), '===')
    clear_scene()
    try:
        bpy.ops.mmd_tools.import_model(
            filepath=spec['pmx'], scale=1.0,
            types={"MESH", "ARMATURE", "PHYSICS", "MORPHS"})
    except Exception as e:
        print('导入失败:', repr(e))
        continue

    # 删刚体网格
    for obj in list(bpy.data.objects):
        if obj.type == 'MESH':
            mats = obj.data.materials
            if mats and all(m and 'rigid' in m.name.lower() for m in mats):
                bpy.data.objects.remove(obj, do_unlink=True)

    fix_materials()

    os.makedirs(os.path.dirname(spec['out']), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=spec['out'],
        export_format='GLB',
        use_selection=False,
        export_animations=False,
        export_yup=True,
        export_apply=True,
    )
    print('GLTF_DONE', spec['out'])

print('ALL_DONE')
