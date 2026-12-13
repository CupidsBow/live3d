import bpy, os

PMX = r"C:\Users\11439\Downloads\猫猫葱\miku.pmx"
OUT = r"D:\live3d\app\Live3D\Resources\Character.usdz"

# 清空场景
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
for c in list(bpy.data.meshes): bpy.data.meshes.remove(c)
for c in list(bpy.data.materials): bpy.data.materials.remove(c)
for c in list(bpy.data.armatures): bpy.data.armatures.remove(c)
for c in list(bpy.data.images): bpy.data.images.remove(c)

# 导入 PMX
bpy.ops.mmd_tools.import_model(
    filepath=PMX, scale=1.0,
    types={"MESH", "ARMATURE", "PHYSICS", "MORPHS"})

# 删刚体网格
for obj in list(bpy.data.objects):
    if obj.type == 'MESH':
        mats = obj.data.materials
        if mats and all(m and 'rigid' in m.name.lower() for m in mats):
            bpy.data.objects.remove(obj, do_unlink=True)

# 转材质：主贴图 → Principled，默认不透明 + 双面
def base_image(mat):
    if not mat.use_nodes:
        return None
    cands = []
    for node in mat.node_tree.nodes:
        if node.type == 'TEX_IMAGE' and node.image:
            name = node.image.name.lower()
            if any(k in name for k in ['toon', 'spa', 'sphere', 'shadow']):
                continue
            if name.endswith('.sph'):
                continue
            cands.append(node.image)
    if not cands:
        return None
    return max(cands, key=lambda img: img.size[0] * img.size[1])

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
    mat.blend_method = 'OPAQUE'
    mat.use_backface_culling = False

# 导出 USDZ（静态，无动画）
os.makedirs(os.path.dirname(OUT), exist_ok=True)
bpy.ops.wm.usd_export(
    filepath=OUT,
    selected_objects_only=False,
    visible_objects_only=True,
    export_animation=False,
    export_armatures=True,
    only_deform_bones=False,
    export_shapekeys=True,
    export_meshes=True,
    export_materials=True,
    export_textures=True,
    export_textures_mode='NEW',
    usdz_downscale_size='1024',
    generate_preview_surface=True,
    convert_orientation=True,
    export_lights=False,
    export_cameras=False,
    allow_unicode=True,
)
print("MAMAMA_USDZ_DONE", OUT)
